"""Exercise hook JSON contracts only. No sample command is executed."""
import importlib.util
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
HOOKS = ROOT / ".agents" / "hooks"
PRIVATE = "file:" + "/" * 3 + "example"
GITHUB = "mcp__codex_apps__github_"


def load_module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def run_hook(name, event, *, hooks_dir=HOOKS, cwd=ROOT, env=None):
    result = subprocess.run(
        [str(Path(hooks_dir) / name)], cwd=cwd, input=json.dumps(event),
        text=True, capture_output=True, check=True, timeout=20, env=env,
    )
    return json.loads(result.stdout)


def run_claude_hook(raw_input, *, root=ROOT, env=None):
    hook = Path(root) / ".claude" / "hooks" / "privacy_check.sh"
    return subprocess.run(
        [str(hook)], cwd=root, input=raw_input,
        text=True, capture_output=True, timeout=20, env=env,
    )


def init_git_repo(path, *, branch="feature"):
    path = Path(path)
    path.mkdir(parents=True, exist_ok=True)
    subprocess.run(["git", "init", "-q", "-b", branch], cwd=path, check=True)
    subprocess.run(["git", "config", "user.email", "test@example.com"], cwd=path, check=True)
    subprocess.run(["git", "config", "user.name", "Test"], cwd=path, check=True)
    (path / "README.md").write_text("clean\n", encoding="utf-8")
    subprocess.run(["git", "add", "README.md"], cwd=path, check=True)
    subprocess.run(["git", "commit", "-q", "-m", "init"], cwd=path, check=True)
    return path


def make_hook_sandbox(repo_root):
    repo_root = Path(repo_root)
    for rel in (
        ".agents/hooks/command_policy.py",
        ".agents/hooks/guard.py",
        ".agents/hooks/pre_tool_use.sh",
        ".agents/hooks/codex_guard.sh",
        ".claude/hooks/privacy_check.sh",
        "tool/privacy_check.sh",
    ):
        dst = repo_root / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / rel, dst)
    return repo_root


def make_stub_bin(folder, name, body):
    stub = Path(folder) / name
    stub.write_text("#!/usr/bin/env bash\n" + body + "\n", encoding="utf-8")
    stub.chmod(0o755)
    return stub


class AgentGuard(unittest.TestCase):
    def codex(self, tool, **args):
        result = run_hook("codex_guard.sh", {"tool_name": tool, "tool_input": args})
        if not result:
            return None
        output = result["hookSpecificOutput"]
        self.assertEqual(output["hookEventName"], "PreToolUse")
        self.assertEqual(output["permissionDecision"], "deny")
        return output["permissionDecisionReason"]

    def command(self, cmd, expected, *, cwd=None, root=ROOT):
        hooks_dir = Path(root) / ".agents" / "hooks"
        ev_ag = {"toolCall": {"name": "run_command", "args": {"CommandLine": cmd}}}
        ev_cx = {"tool_name": "Bash", "tool_input": {"command": cmd}}
        if cwd is not None:
            ev_ag["cwd"] = str(cwd)
            ev_cx["cwd"] = str(cwd)
        result = run_hook("pre_tool_use.sh", ev_ag, hooks_dir=hooks_dir, cwd=root)
        self.assertEqual(result.get("decision"), expected, f"Antigravity mismatch for: {cmd}")
        cx_res = run_hook("codex_guard.sh", ev_cx, hooks_dir=hooks_dir, cwd=root)
        if expected:
            self.assertTrue(cx_res, f"Codex allowed: {cmd}")
            out = cx_res["hookSpecificOutput"]
            self.assertEqual(out["permissionDecision"], "deny")
            self.assertEqual("manually" in out["permissionDecisionReason"], expected == "force_ask")
        else:
            self.assertEqual(cx_res, {}, f"Codex blocked: {cmd}")

    def assert_all_three(self, cmd, *, expect_block, cwd=ROOT, root=ROOT):
        self.command(cmd, "deny" if expect_block else None, cwd=cwd, root=root)
        cl = run_claude_hook(json.dumps({"tool_input": {"command": cmd}, "cwd": str(cwd)}), root=root)
        if expect_block:
            self.assertEqual(cl.returncode, 2, f"Claude hook allowed: {cmd}")
        else:
            self.assertEqual(cl.returncode, 0, f"Claude hook blocked ({cl.stderr}): {cmd}")

    # --- Original main tests (kept verbatim) ---

    def test_shared_policy(self):
        for cmd in (
            "git push origin main", "git -C . push origin +HEAD:refs/heads/main",
            "git push --mirror", "git push --repo=origin main",
            "env git push origin main", "gh pr create --body-file sample.keystore", "cat android/key.properties",
            "adb shell settings put system example 1",
            "export ANDROID_SERIAL=example:port; adb shell input touchscreen swipe 1 2 3 4",
            "adb reboot && git push origin HEAD:main",
            "gh pr create --body " + PRIVATE, "gh api issues -f body=" + PRIVATE,
        ):
            with self.subTest(cmd=cmd):
                self.command(cmd, "deny")
        for cmd in ("adb reboot", "adb shell pm clear sample", "gh workflow run sample", "gh release create sample"):
            with self.subTest(cmd=cmd):
                self.command(cmd, "force_ask")
        for cmd in ("git push origin feature", "gh pr list", "adb -d shell getprop"):
            with self.subTest(cmd=cmd):
                self.command(cmd, None)

    def test_gh_options(self):
        for cmd in (
            "gh -R example/project workflow run tv-release.yml --ref main",
            "gh workflow --repo=example/project run tv-checks.yml",
            "gh workflow --ref main run sample",
            "gh -Rexample/project release create sample",
            "gh release --repo example/project edit sample",
            "gh release -R=example/project delete sample",
            "gh --repo example/project release delete-asset sample asset",
            "gh release -R example/project upload sample asset",
            "gh release -p create sample",
            "gh release -p '*.apk' download sample",
            "gh release --pattern '*.apk' download sample",
        ):
            with self.subTest(cmd=cmd):
                self.command(cmd, "force_ask")
        for cmd in ("gh -R example/project workflow list", "gh release --repo example/project view run"):
            with self.subTest(cmd=cmd):
                self.command(cmd, None)

    def test_release_archive_options(self):
        for cmd in (
            "gh release --archive zip download sample",
            "gh release -A tar.gz download sample",
        ):
            with self.subTest(cmd=cmd):
                self.command(cmd, "force_ask")

    def test_codex_dispatch(self):
        spec = importlib.util.spec_from_file_location("guard", HOOKS / "guard.py")
        guard = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(guard)
        slug = "example/PiliPlus-LemonTeaV"
        origin = "https://github.com/" + slug + ".git"
        release = "gh workflow run tv-release.yml --ref main --repo github.com/" + slug

        def decision(command, cwd=str(ROOT)):
            return guard.evaluate("codex", {
                "cwd": cwd, "tool_name": "Bash", "tool_input": {"command": command},
            }).get("decision")

        with mock.patch.object(guard.subprocess, "check_output", return_value=origin):
            self.assertIsNone(decision(release))
            self.assertIsNone(decision(release.replace("tv-release", "tv-checks")))
            for cmd in (
                release.replace("workflow run", "--repo " + slug + " workflow run"),
                "gh workflow --repo github.com/" + slug + " run tv-checks.yml --ref main",
                release.replace("main", "topic"), release.replace("example/", "other/"),
                release.replace("tv-release", "other"), release.split(" --repo")[0],
                release + " -f input=value", "env " + release, "true && " + release,
                release + " && true", "GH_REPO=other/repo " + release,
            ):
                with self.subTest(cmd=cmd):
                    self.assertEqual(decision(cmd), "force_ask")
            self.assertEqual(decision(release, str(ROOT / "docs")), "force_ask")
            self.assertEqual(decision(release, None), "force_ask")
            self.assertEqual(guard.evaluate("antigravity", {
                "cwd": str(ROOT), "toolCall": {
                    "name": "run_command", "args": {"CommandLine": release},
                },
            })["decision"], "force_ask")
            with mock.patch.object(guard, "check_privacy", return_value="blocked"):
                self.assertEqual(decision(release), "deny")
        with mock.patch.object(guard.subprocess, "check_output", side_effect=OSError):
            self.assertEqual(decision(release), "force_ask")

    def test_signing_files(self):
        result = run_hook("pre_tool_use.sh", {
            "toolCall": {"name": "view_file", "args": {"AbsolutePath": "sample.jks"}},
        })
        self.assertEqual(result["decision"], "deny")
        self.assertTrue(self.codex("apply_patch", command="*** Move to: sample.keystore"))
        self.assertIsNone(self.codex("apply_patch", command="*** Update File: README.md"))

    def test_github(self):
        self.assertIsNone(self.codex(GITHUB + "fetch_pr", repository_full_name="org/repo"))
        self.assertIsNone(self.codex(GITHUB + "create_pull_request", title="ok", base="main"))
        self.assertTrue(self.codex(GITHUB + "add_review_to_pr", comments=[{"body": PRIVATE}]))
        self.assertTrue(self.codex("mcp__github__create_issue", body=PRIVATE))
        path = "/".join(("", "Users", "example", "log"))
        self.assertTrue(self.codex(GITHUB + "create_pull_request", body="details\n" + path))
        self.assertTrue(self.codex(GITHUB + "update_ref", branch_name="main"))
        self.assertIn("manually", self.codex(GITHUB + "rerun_workflow_job"))

    # --- Shared command_policy & parity tests ---

    def test_policy_classifier_and_hook_json(self):
        cp = load_module("command_policy", HOOKS / "command_policy.py")
        self.assertEqual(cp.OUTCOMES, ("NO_SCAN", "SCAN_COMMIT", "SCAN_POST", "UNSUPPORTED", "ERROR"))
        self.assertEqual(cp.analyze_hook_json(json.dumps({"tool_input": {"command": ""}})).outcome, cp.NO_SCAN)
        for bad in (
            "{bad json", "[]", "{}", '{"tool_input": "x"}', '{"tool_input": {}}',
            '{"tool_input": {"command": null}}', '{"tool_input": {"command": 123}}',
            '{"tool_input": {"command": "git status"}, "cwd": 99}',
        ):
            with self.subTest(bad=bad):
                self.assertEqual(cp.analyze_hook_json(bad).outcome, cp.ERROR)

    def test_gh_global_subcommand_and_api_parity(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            secret = base / "secret.md"
            secret.write_text("leak: " + PRIVATE + "\n", encoding="utf-8")
            clean = base / "clean.md"
            clean.write_text("clean note\n", encoding="utf-8")
            # Global/mid/subcommand flags & non-API literal -F
            for cmd in (
                f"gh -R example/repo pr create --body {PRIVATE}",
                f"gh -Rexample/repo pr edit 1 --body {PRIVATE}",
                f"gh --hostname example.com pr comment 1 --body {PRIVATE}",
                f"gh pr -f create --body {PRIVATE}",
                f"gh pr -r review 1 --body {PRIVATE}",
                f"gh pr -r merge 1 --body {PRIVATE}",
                f"gh pr --comment review 1 --body {PRIVATE}",
                f"gh pr close 1 --comment {PRIVATE}",
                f"gh pr reopen 1 -c {PRIVATE}",
                f"gh issue close 1 --comment {PRIVATE}",
                f"gh pr comment 1 -F {secret.name}",
                f"gh pr comment 1 -F{secret.name}",
                "gh --unknown pr create --body ok",
                "gh -R",
                "gh pr comment 1 -F $BODY_FILE",
                "gh pr comment 1 --body-file *.md",
                'gh pr comment 1 "$OPT" secret.md',
                # gh api: -f raw vs -F @file vs --input vs -X
                f"gh api /repos/o/r/issues -X post -f body={PRIVATE}",
                f"gh api /repos/o/r/issues -f body=@{clean.name} -f note={PRIVATE}",
                f"gh api /repos/o/r/issues -F body=@{secret.name}",
                f"gh api /repos/o/r/issues --input {secret.name}",
                f"gh api /repos/o/r/issues --input - < {secret.name}",
                'gh api /repos/o/r/issues -F body="$VAL"',
                "gh api /repos/o/r/issues --unknown-flag",
                "gh api /repos/o/r/issues -X",
                'gh api /repos/o/r/issues "$OPT"',
            ):
                with self.subTest(block=cmd):
                    self.assert_all_three(cmd, expect_block=True, cwd=base)
            # Non-API -F must NOT strip key=@, and -f must NOT mask @path
            cp = load_module("command_policy", HOOKS / "command_policy.py")
            r_nonapi = cp.analyze_command(f"gh pr comment 1 -F body=@{secret.name}", str(base))
            self.assertEqual(r_nonapi.post_files, [])
            r_rawf = cp.analyze_command(f"gh api /repos/o/r/issues -f body=@{clean}", str(base))
            self.assertEqual(r_rawf.post_files, [])
            self.assertIn(str(clean), r_rawf.masked_command)
            for cmd in (
                "gh api /repos/o/r/issues -X GET",
                "gh api /repos/o/r/issues -X head",
                f"gh api /repos/o/r/issues -F body=@{clean.name}",
                'gh pr comment "$NUM" --body "$MSG"',
                "gh pr close 1 -c '-F not-a-file.md'",
                "gh pr create -l -F --body clean",
            ):
                with self.subTest(allow=cmd):
                    self.assert_all_three(cmd, expect_block=False, cwd=base)

    def test_git_flags_work_tree_and_symlink(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            repo_main = init_git_repo(base / "on-main", branch="main")
            repo_feat = init_git_repo(base / "on-feat", branch="feature")
            child = repo_main / "child"
            init_git_repo(child, branch="feature")
            # Symlink whose logical '..' differs from real '..': base/sub/link -> repo_main/child
            sub = base / "sub"
            sub.mkdir()
            link = sub / "link"
            link.symlink_to(child)
            # git -C link/.. resolves to repo_main (on branch main), NOT base!
            self.command("git -C link/.. push origin HEAD", "deny", cwd=sub)
            # Standalone --work-tree=child must NOT switch push check away from parent repo_main!
            self.command("git --work-tree=child push origin HEAD", "deny", cwd=repo_main)
            # Standalone --work-tree=child on commit must still scan parent's staged index!
            (repo_main / "staged.txt").write_text("leak " + PRIVATE + "\n", encoding="utf-8")
            subprocess.run(["git", "add", "staged.txt"], cwd=repo_main, check=True)
            self.assert_all_three("git --work-tree=child commit -m clean", expect_block=True, cwd=repo_main)
            self.assert_all_three("git -C link/.. commit -m clean", expect_block=True, cwd=sub)
            # Relative --git-dir resolved AFTER -C, plus --untracked-files -F, plus export GIT_DIR
            msg = repo_feat / "msg.txt"
            msg.write_text("leak " + PRIVATE + "\n", encoding="utf-8")
            for cmd in (
                f"git -c core.autocrlf=false -C {repo_feat.name} commit --untracked-files -F {msg.name}",
                f"git -C {repo_feat.name} --git-dir=../{repo_main.name}/.git commit -m clean",
                f"git --git-dir=../{repo_main.name}/.git -C {repo_feat.name} commit -m clean",
                f"export GIT_DIR={repo_main}/.git; git commit -m clean",
                f"export GIT_DIR={repo_main}/.git; GIT_DIR=$DYN; git commit -m clean",
                "git --unknown-flag commit -m clean",
                "git --unknown-flag push origin feature",
            ):
                with self.subTest(cmd=cmd):
                    self.assert_all_three(cmd, expect_block=True, cwd=base)
            # Unconditional unset GIT_DIR restores clean repo_feat (remove untracked msg first)
            msg.unlink()
            self.assert_all_three(
                f"export GIT_DIR={repo_main}/.git; unset GIT_DIR; git commit -m clean",
                expect_block=False, cwd=repo_feat,
            )

    def test_masking_decoded_literals_and_redirections(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            repo = make_hook_sandbox(init_git_repo(base / "repo"))
            (repo / ".git/info/privacy-denylist").write_text("CANARY42\n", encoding="utf-8")
            # Path containing denylist word masked ONLY in -C, NOT in -m
            cdir = base / "CANARY42"
            init_git_repo(cdir)
            self.assert_all_three(f"git -C {cdir} commit -m clean", expect_block=False, cwd=base, root=repo)
            self.assert_all_three(f"git -C {cdir} commit -m 'leaked {cdir}'", expect_block=True, cwd=base, root=repo)
            # Quote-split literal caught via decoded extras
            self.assert_all_three("gh pr comment 1 --body 'CANA''RY42'", expect_block=True, cwd=repo, root=repo)
            self.assert_all_three("git commit -m 'CANA''RY42'", expect_block=True, cwd=repo, root=repo)
            # Attached redirections, stdin < file, piped -, heredocs
            secret = repo / "secret.md"
            secret.write_text("CANARY42\n", encoding="utf-8")
            for cmd in (
                "git commit>/dev/null -m CANARY42",
                "gh>/dev/null pr create --body CANARY42",
                f"gh pr create --body-file {secret.name}>/dev/null",
                f"git commit -F - < {secret.name}",
                "echo ok | git commit -F -",
                "gh pr create --body-file - <<'EOF'\nunterminated",
            ):
                with self.subTest(block=cmd):
                    self.assert_all_three(cmd, expect_block=True, cwd=repo, root=repo)
            self.assert_all_three("gh pr create --body-file - <<'EOF'\nclean\nEOF", expect_block=False, cwd=repo, root=repo)

    def test_compound_commit_post_and_cd_denylists(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            repo_a = make_hook_sandbox(init_git_repo(base / "repo-a"))
            repo_b = init_git_repo(base / "repo-b")
            (repo_a / ".git/info/privacy-denylist").write_text("MARK-A\n", encoding="utf-8")
            (repo_b / ".git/info/privacy-denylist").write_text("MARK-B\n", encoding="utf-8")
            # Compound commit + post runs both checks
            self.assert_all_three(
                "git commit -m clean && gh pr comment 1 --body MARK-A",
                expect_block=True, cwd=repo_a, root=repo_a,
            )
            # cd ../repo-b && gh pr comment checks BOTH repo-b AND hook repo-a denylists
            self.assert_all_three(
                "cd ../repo-b && gh pr comment 1 --body MARK-B",
                expect_block=True, cwd=repo_a, root=repo_a,
            )
            self.assert_all_three(
                "cd ../repo-b && gh pr comment 1 --body MARK-A",
                expect_block=True, cwd=repo_a, root=repo_a,
            )
            # git -C ../repo-b commit checks repo-b denylist
            (repo_b / "f.txt").write_text("MARK-B\n", encoding="utf-8")
            subprocess.run(["git", "add", "f.txt"], cwd=repo_b, check=True)
            self.assert_all_three("git -C ../repo-b commit -m clean", expect_block=True, cwd=repo_a, root=repo_a)
            # Dynamic / conditional cd fails closed on sensitive commands; chained mkdir && cd works
            self.assert_all_three("cd $DIR && git commit -m clean", expect_block=True, cwd=repo_a, root=repo_a)
            self.assert_all_three("false && cd ../repo-b; git commit -m clean", expect_block=True, cwd=repo_a, root=repo_a)
            self.assert_all_three("true && cd ../repo-a && git commit -m clean", expect_block=False, cwd=repo_b, root=repo_a)

    def test_wrappers_shells_and_serial_isolation(self):
        for cmd in (
            'env "FOO=bar" git push origin main',
            'env -- "FOO=bar" git push origin main',
            'env -S "git push origin main"',
            'env -iS "git push origin main"',
            'eval "git push origin main"',
            'sh -$F "git commit -m ok"',
            'sh <<< "git push origin main"',
            'printf "git push origin main\\n" | sh',
            'exec -a g git push origin main',
            # Subshell, pipeline, background, sh -c, and conditional { ... } must NOT clear TV serial
            "export ANDROID_SERIAL=example:port; (unset ANDROID_SERIAL); adb shell input swipe 0 0 1 1",
            "export ANDROID_SERIAL=example:port; unset ANDROID_SERIAL & adb shell input swipe 0 0 1 1",
            "export ANDROID_SERIAL=example:port; echo hi | unset ANDROID_SERIAL; adb shell input swipe 0 0 1 1",
            "export ANDROID_SERIAL=example:port; sh -c 'unset ANDROID_SERIAL'; adb shell input swipe 0 0 1 1",
            "export ANDROID_SERIAL=example:port; if true; then unset ANDROID_SERIAL; fi; adb shell input swipe 0 0 1 1",
            "export ANDROID_SERIAL=example:port; false && { echo hi; unset ANDROID_SERIAL; }; adb shell input swipe 0 0 1 1",
            "ANDROID_SERIAL=example:port sh -c 'adb shell input swipe 0 0 1 1'",
        ):
            with self.subTest(deny=cmd):
                self.command(cmd, "deny")
        self.command("sh <<'EOF'\ngh workflow run tv-release.yml\nEOF", "force_ask")
        for cmd in ("command -v git", "command -V gh", "export ANDROID_SERIAL=example:port; unset ANDROID_SERIAL; adb shell input swipe 0 0 1 1"):
            with self.subTest(allow=cmd):
                self.command(cmd, None)

    def test_signing_symlink_blocked_before_privacy(self):
        guard = load_module("guard_sym", HOOKS / "guard.py")
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            (base / "android").mkdir()
            kp = base / "android" / "key.properties"
            kp.write_text("storePassword=dummy\n", encoding="utf-8")
            link = base / "notes.txt"
            link.symlink_to(kp)
            with mock.patch.object(guard, "check_privacy", side_effect=AssertionError("privacy ran")):
                for cmd in (
                    f"cat {link.name}",
                    f"git commit -F {link.name}",
                    f"gh pr create --body-file {link.name}",
                    f"gh pr comment 1 -F{link.name}",
                ):
                    with self.subTest(cmd=cmd):
                        self.assertEqual(guard.check_tool("run_command", {"CommandLine": cmd}, str(base))["decision"], "deny")
                self.assertEqual(guard.check_tool("read_file", {"Path": link.name}, str(base))["decision"], "deny")
                self.assertEqual(guard.check_tool("apply_patch", {"command": f"*** Update File: {link.name}"}, str(base))["decision"], "deny")

    def test_tool_privacy_denylist_and_error_handling(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            repo = make_hook_sandbox(init_git_repo(base / "repo"))
            wt = base / "wt"
            subprocess.run(["git", "worktree", "add", "-q", "-b", "wt-br", str(wt)], cwd=repo, check=True)
            nested = wt / "a" / "b"
            nested.mkdir(parents=True)
            outside = base / "outside"
            outside.mkdir()
            (repo / ".git/info/privacy-denylist").write_text("HOOK-MARK\n", encoding="utf-8")
            msg = base / "msg.txt"
            msg.write_text("contains HOOK-MARK\n", encoding="utf-8")
            script = str(repo / "tool" / "privacy_check.sh")
            # Denylist applies from worktree, nested subdir, and outside any repo
            for d in (wt, nested, outside):
                with self.subTest(dir=d.name):
                    r = subprocess.run([script, "--text", str(msg)], cwd=d, capture_output=True, text=True)
                    self.assertEqual(r.returncode, 1)
            # Binary untracked file cleanly skipped in --worktree
            (wt / "bin.dat").write_bytes(b"\x00\x01\x02")
            self.assertEqual(subprocess.run([script, "--worktree"], cwd=wt, capture_output=True).returncode, 0)
            # Unreadable denylist fails closed
            dl = repo / ".git/info/privacy-denylist"
            dl.chmod(0)
            try:
                if not os.access(dl, os.R_OK):
                    self.assertNotEqual(subprocess.run([script, "--text", str(msg)], cwd=wt, capture_output=True).returncode, 0)
            finally:
                dl.chmod(0o644)
            # Downstream tool failures (cat, grep exit 2 in scan & --worktree grep -Iq, git rev-parse error) fail closed
            (wt / "untracked.txt").write_text("clean\n", encoding="utf-8")
            clean_msg = base / "clean.txt"
            clean_msg.write_text("clean\n", encoding="utf-8")
            for name, body, args in (
                ("cat", "exit 1", ["--text", str(clean_msg)]),
                ("grep", "exit 2", ["--text", str(clean_msg)]),
                ("grep", 'if [ "$1" = "-Iq" ]; then exit 2; fi; exec /usr/bin/grep "$@"', ["--worktree"]),
                ("git", 'echo "corrupt repo" >&2; exit 128', ["--text", str(clean_msg)]),
            ):
                with self.subTest(broken=name, args=args):
                    stub_dir = base / f"bin_{name}_{len(args)}"
                    stub_dir.mkdir(exist_ok=True)
                    make_stub_bin(stub_dir, name, body)
                    env = dict(os.environ, PATH=f"{stub_dir}:{os.environ['PATH']}")
                    self.assertNotEqual(subprocess.run([script] + args, cwd=wt, env=env, capture_output=True).returncode, 0)

    def test_fail_closed_all_three_hosts(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            repo = make_hook_sandbox(init_git_repo(base / "repo"))
            hooks_dir = repo / ".agents" / "hooks"
            # Malformed JSON & missing/null command across all 3 real entry points
            for raw in ("{bad", json.dumps({"tool_name": "Bash", "tool_input": {"command": None}})):
                cl = run_claude_hook(raw, root=repo)
                self.assertEqual(cl.returncode, 2)
                ag = subprocess.run([str(hooks_dir / "pre_tool_use.sh")], cwd=repo, input=raw, text=True, capture_output=True)
                self.assertEqual(json.loads(ag.stdout)["decision"], "deny")
                cx = subprocess.run([str(hooks_dir / "codex_guard.sh")], cwd=repo, input=raw, text=True, capture_output=True)
                self.assertEqual(json.loads(cx.stdout)["hookSpecificOutput"]["permissionDecision"], "deny")
            # Unreadable referenced file fails payload construction closed
            unr = repo / "unreadable.md"
            unr.write_text("clean\n", encoding="utf-8")
            unr.chmod(0)
            try:
                if not os.access(unr, os.R_OK):
                    self.assert_all_three(f"gh pr comment 1 --body-file {unr.name}", expect_block=True, cwd=repo, root=repo)
            finally:
                unr.chmod(stat.S_IRUSR | stat.S_IWUSR)
            # Broken & missing command_policy.py fail closed across all 3 hosts
            cp_file = hooks_dir / "command_policy.py"
            for mode in ("broken", "missing"):
                if mode == "broken":
                    cp_file.write_text("def broken(:\n", encoding="utf-8")
                else:
                    cp_file.unlink()
                with self.subTest(mode=mode):
                    self.assert_all_three("gh pr list", expect_block=True, cwd=repo, root=repo)

    def test_readonly_controls_allowed(self):
        for cmd in (
            'grep OPEN <<<"$(gh pr list --json state)"',
            'bash -n "$script" && gh pr list',
            'bash -ec "flutter test test/tv_focus_test.dart"',
            'echo "${msg:-it\'s ready}" && gh pr list',
            "((n = 1 << 2)); gh pr list",
            "if (( 1 << 2 )); then gh pr list; fi",
            "git status>/dev/null",
        ):
            with self.subTest(cmd=cmd):
                self.assert_all_three(cmd, expect_block=False)


if __name__ == "__main__":
    unittest.main()
