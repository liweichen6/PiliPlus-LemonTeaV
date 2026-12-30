"""Exercise hook JSON contracts and shared parser parity. No sample command is executed."""
import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
HOOKS = ROOT / ".agents" / "hooks"
CLAUDE_HOOK = ROOT / ".claude" / "hooks" / "privacy_check.sh"
PRIVATE = "file:" + "/" * 3 + "example"
LOCAL_REPO = "/".join(("", "Users", "example", "repo"))
LOCAL_FILE = "/".join(("", "Users", "example", "body.md"))
GITHUB = "mcp__codex_apps__github_"


def load_module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    sys.modules[name] = mod
    try:
        spec.loader.exec_module(mod)
    finally:
        sys.modules.pop(name, None)
    return mod


def run_hook(name, event, *, hooks_dir=HOOKS, cwd=ROOT, env=None):
    payload = event if isinstance(event, str) else json.dumps(event)
    result = subprocess.run(
        [str(hooks_dir / name)], cwd=cwd, input=payload, env=env,
        text=True, capture_output=True, check=True, timeout=20,
    )
    return json.loads(result.stdout)


def run_claude_hook(event, *, hook_path=CLAUDE_HOOK, cwd=ROOT, env=None):
    payload = event if isinstance(event, str) else json.dumps(event)
    return subprocess.run(
        [str(hook_path)], cwd=cwd, input=payload, env=env,
        text=True, capture_output=True, timeout=20,
    )


def make_hook_sandbox(dest):
    for rel in (
        ".agents/hooks/pre_tool_use.sh",
        ".agents/hooks/codex_guard.sh",
        ".agents/hooks/guard.py",
        ".agents/hooks/command_policy.py",
        ".claude/hooks/privacy_check.sh",
        "tool/privacy_check.sh",
    ):
        target = dest / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / rel, target)
    return dest


def init_git_repo(repo_dir, *, branch="main"):
    repo_dir.mkdir(parents=True, exist_ok=True)
    subprocess.run(["git", "init", "-q", "-b", branch], cwd=repo_dir, check=True)
    subprocess.run(["git", "config", "user.email", "test@example.com"], cwd=repo_dir, check=True)
    subprocess.run(["git", "config", "user.name", "Test"], cwd=repo_dir, check=True)
    (repo_dir / "README.md").write_text("init\n", encoding="utf-8")
    subprocess.run(["git", "add", "README.md"], cwd=repo_dir, check=True)
    subprocess.run(["git", "commit", "-q", "-m", "init"], cwd=repo_dir, check=True)
    return repo_dir


class AgentGuard(unittest.TestCase):
    def codex(self, tool, *, hooks_dir=HOOKS, cwd=ROOT, event_cwd=None, env=None, **args):
        payload = {"tool_name": tool, "tool_input": args}
        if event_cwd is not None:
            payload["cwd"] = event_cwd
        result = run_hook("codex_guard.sh", payload, hooks_dir=hooks_dir, cwd=cwd, env=env)
        if not result:
            return None
        output = result["hookSpecificOutput"]
        self.assertEqual(output["hookEventName"], "PreToolUse")
        self.assertEqual(output["permissionDecision"], "deny")
        return output["permissionDecisionReason"]

    def command(self, cmd, expected, *, cwd=None, hooks_dir=HOOKS, os_cwd=ROOT, env=None):
        event_cwd = str(cwd) if cwd is not None else None
        ag_event = {"toolCall": {"name": "run_command", "args": {"CommandLine": cmd}}}
        if event_cwd is not None:
            ag_event["cwd"] = event_cwd
        result = run_hook("pre_tool_use.sh", ag_event, hooks_dir=hooks_dir, cwd=os_cwd, env=env)
        self.assertEqual(result.get("decision"), expected)
        reason = self.codex("Bash", command=cmd, hooks_dir=hooks_dir, cwd=os_cwd, event_cwd=event_cwd, env=env)
        if expected:
            self.assertTrue(reason)
            self.assertEqual("manually" in reason, expected == "force_ask")
        else:
            self.assertIsNone(reason)

    def assert_all_three_privacy(
        self, cmd, *, expect_block, cwd=None, sandbox=None, os_cwd=None, env=None,
    ):
        """Assert identical allow/block decision across Antigravity, Codex, and Claude hooks."""
        hooks_dir = (sandbox / ".agents" / "hooks") if sandbox is not None else HOOKS
        claude_hook = (sandbox / ".claude" / "hooks" / "privacy_check.sh") if sandbox is not None else CLAUDE_HOOK
        proc_cwd = os_cwd if os_cwd is not None else (sandbox if sandbox is not None else ROOT)
        event_cwd = str(cwd) if cwd is not None else str(proc_cwd)

        ag = run_hook("pre_tool_use.sh", {
            "cwd": event_cwd,
            "toolCall": {"name": "run_command", "args": {"CommandLine": cmd}},
        }, hooks_dir=hooks_dir, cwd=proc_cwd, env=env)
        codex_reason = self.codex(
            "Bash", command=cmd, hooks_dir=hooks_dir, cwd=proc_cwd, event_cwd=event_cwd, env=env,
        )
        claude = run_claude_hook(
            {"cwd": event_cwd, "tool_input": {"command": cmd}},
            hook_path=claude_hook, cwd=proc_cwd, env=env,
        )

        if expect_block:
            self.assertEqual(ag.get("decision"), "deny", f"Antigravity did not deny: {cmd}")
            self.assertTrue(ag.get("reason"))
            self.assertTrue(codex_reason, f"Codex did not deny: {cmd}")
            self.assertNotIn("manually", codex_reason)
            self.assertEqual(claude.returncode, 2, f"Claude did not block: {cmd}\nstderr={claude.stderr}")
            self.assertTrue(claude.stderr.strip())
        else:
            self.assertIsNone(ag.get("decision"), f"Antigravity unexpectedly blocked: {cmd} -> {ag}")
            self.assertIsNone(codex_reason, f"Codex unexpectedly blocked: {cmd} -> {codex_reason}")
            self.assertEqual(claude.returncode, 0, f"Claude unexpectedly blocked: {cmd}\nstderr={claude.stderr}")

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
        guard = load_module("guard", HOOKS / "guard.py")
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

    def test_command_policy_direct(self):
        policy = load_module("command_policy", HOOKS / "command_policy.py")

        self.assertEqual(
            policy.OUTCOMES,
            ("NO_SCAN", "SCAN_COMMIT", "SCAN_POST", "UNSUPPORTED", "ERROR"),
        )
        self.assertEqual(policy.classify_command("ls -la")["outcome"], "NO_SCAN")
        self.assertEqual(policy.classify_command("command -v gh")["outcome"], "NO_SCAN")
        self.assertEqual(policy.classify_command("command -V git")["outcome"], "NO_SCAN")
        self.assertEqual(policy.classify_command('bash -ec "flutter test --no-pub $(find test)"')["outcome"], "NO_SCAN")
        self.assertEqual(policy.classify_command("python3 -c 'print(\"git commit && gh pr create\")'")["outcome"], "NO_SCAN")
        self.assertEqual(policy.classify_command("gh -R example/project api -X GET repos/o/r")["outcome"], "NO_SCAN")
        self.assertEqual(policy.classify_command("gh -R example/project api -X head repos/o/r")["outcome"], "NO_SCAN")

        # Position-aware masking: mask ONLY the flag argument, never repeated paths in -m/--body.
        leak_cmd = f'git -C {LOCAL_REPO} commit -m "leaks {LOCAL_REPO}"'
        res = policy.classify_command(leak_cmd)
        self.assertEqual(res["outcome"], "SCAN_COMMIT")
        self.assertTrue(res["needs_commit"])
        self.assertFalse(res["needs_post"])
        self.assertEqual(res["masked_command"], f'git -C <dir> commit -m "leaks {LOCAL_REPO}"')

        clean_cmd = f'git -C {LOCAL_REPO} commit -m "clean"'
        res_clean = policy.classify_command(clean_cmd)
        self.assertEqual(res_clean["masked_command"], 'git -C <dir> commit -m "clean"')

        # Attached -C, --git-dir, --work-tree masking.
        wt_cmd = f'git --git-dir={LOCAL_REPO}/.git --work-tree={LOCAL_REPO} commit -m "in {LOCAL_REPO}"'
        res_wt = policy.classify_command(wt_cmd)
        self.assertEqual(res_wt["outcome"], "SCAN_COMMIT")
        self.assertEqual(
            res_wt["masked_command"],
            f'git --git-dir=<dir> --work-tree=<dir> commit -m "in {LOCAL_REPO}"',
        )

        # Masking safety rule: nested bash -c (depth > 0) MUST NOT emit outer MaskSpans.
        nested_leak = f"bash -c 'git -C {LOCAL_REPO} commit -m \"leaks {LOCAL_REPO}\"'"
        res_nested = policy.classify_command(nested_leak)
        self.assertEqual(res_nested["outcome"], "SCAN_COMMIT")
        self.assertEqual(res_nested["masked_command"], nested_leak)

        # Existing file-flag path is masked ONLY at the flag argument position.
        with tempfile.TemporaryDirectory() as folder:
            real_file = Path(folder) / "body.md"
            real_file.write_text("clean\n", encoding="utf-8")
            dup_cmd = f'gh -R o/r pr create --body-file "{real_file}" --title "see {real_file}"'
            res_dup = policy.classify_command(dup_cmd, cwd=folder)
            self.assertEqual(res_dup["outcome"], "SCAN_POST")
            self.assertEqual(res_dup["post_files"], [str(real_file)])
            self.assertEqual(
                res_dup["masked_command"],
                f'gh -R o/r pr create --body-file <file> --title "see {real_file}"',
            )

        # Compound command with BOTH git commit and gh post sets both booleans.
        compound = "git commit -m 'clean' && gh -R example/project pr create --body 'clean'"
        res_both = policy.classify_command(compound)
        self.assertEqual(res_both["outcome"], "SCAN_POST")
        self.assertTrue(res_both["needs_commit"])
        self.assertTrue(res_both["needs_post"])

        # Command substitution extraction vs single-quoted literal.
        for cmd in (
            "echo $(gh -R o/r pr create --body " + PRIVATE + ")",
            'echo "$(gh -R o/r pr create --body ' + PRIVATE + ')"',
            "echo `gh -R o/r pr create --body " + PRIVATE + "`",
            'echo "`gh -R o/r pr create --body ' + PRIVATE + '`"',
            "sh -c 'gh -R o/r pr create --body " + PRIVATE + "'",
            "eval 'gh -R o/r pr create --body " + PRIVATE + "'",
            "env -i -u FOO gh -R o/r api -iXPOST repos/o/r -if body=" + PRIVATE,
        ):
            with self.subTest(cmd=cmd):
                self.assertEqual(policy.classify_command(cmd)["outcome"], "SCAN_POST")
        self.assertEqual(
            policy.classify_command("echo '$(gh -R o/r pr create --body hi)'")["outcome"],
            "NO_SCAN",
        )

        # Stdin `-` file flags excluded.
        stdin_res = policy.classify_command("git commit -F - && gh api --input - -F body=@- repos/o/r")
        self.assertEqual(stdin_res["commit_files"], [])
        self.assertEqual(stdin_res["post_files"], [])

        # Strict hook JSON validation (including missing/null command).
        for bad_json in (
            "{bad",
            "[]",
            '"text"',
            "{}",
            '{"tool_input": "not-a-dict"}',
            '{"tool_input": {}}',
            '{"tool_input": {"command": 123}}',
            '{"tool_input": {"command": null}}',
            '{"tool_input": {"command": "ls"}, "cwd": 42}',
        ):
            with self.subTest(bad_json=bad_json):
                out = policy.classify_hook_payload(bad_json)
                self.assertEqual(out["outcome"], "ERROR")
                self.assertTrue(out["reason"])

        # Empty string command remains NO_SCAN.
        self.assertEqual(policy.classify_hook_payload('{"tool_input": {"command": ""}}')["outcome"], "NO_SCAN")

    def test_defect_1_unmappable_child_masks_do_not_corrupt_outer_command(self):
        policy = load_module("command_policy", HOOKS / "command_policy.py")
        cases = (
            f'gh pr create --body "{PRIVATE}" && eval cd relative_dir_padding_12345678901234567',
            f"gh pr comment 1 --body {PRIVATE}; eval git -C aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa status",
            f'gh pr create --body "{PRIVATE}" && env -S"cd relative_dir_padding_12345678901234567" true',
        )
        for cmd in cases:
            with self.subTest(cmd=cmd):
                res = policy.classify_command(cmd)
                self.assertEqual(res["outcome"], "SCAN_POST")
                self.assertIn(PRIVATE, res["masked_command"])
                self.assert_all_three_privacy(cmd, expect_block=True)

        # Also check with a synthetic denylist mark in a sandboxed repo.
        with tempfile.TemporaryDirectory() as folder:
            sb = init_git_repo(Path(folder) / "repo")
            make_hook_sandbox(sb)
            mark = "SYNTHETIC-EVAL-MARK-4A91"
            (sb / ".git/info/privacy-denylist").write_text(mark + "\n", encoding="utf-8")
            cmd = f"gh pr comment 1 --body {mark}; eval git -C aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa status"
            self.assert_all_three_privacy(cmd, expect_block=True, sandbox=sb)

    def test_defect_2_redirections_and_herestrings(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            secret = base / "secret.md"
            secret.write_text("body: " + PRIVATE + "\n", encoding="utf-8")

            for cmd in (
                f"git commit>/dev/null -m {PRIVATE}",
                f"gh>/dev/null pr create --body {PRIVATE}",
                f"gh&>/dev/null pr create --body {PRIVATE}",
                f"git 2>/dev/null commit -m {PRIVATE}",
                f"gh 2>/dev/null pr create --body {PRIVATE}",
                f"gh pr 2>/dev/null create --body {PRIVATE}",
                f"gh pr create --title ok --body-file {secret.name}>/dev/null",
                f'grep OPEN <<<"$(gh pr create --body {PRIVATE})"',
                "gh pr create --body-file - <<'EOF'\nunterminated heredoc",
            ):
                with self.subTest(blocked_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=base)

            for cmd in ("git>/dev/null push origin main", "git 2>/dev/null push origin main"):
                with self.subTest(push_cmd=cmd):
                    self.command(cmd, "deny", cwd=base)
            self.command("gh workflow 2>/dev/null run tv-release.yml", "force_ask", cwd=base)

            for cmd in (
                "git status>/dev/null",
                'grep OPEN <<<"$(gh pr list --json state)"',
            ):
                with self.subTest(allow_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=False, cwd=base)

    def test_defect_3_and_16_target_vs_hook_denylist_and_outside_cwd(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            repo_a = init_git_repo(base / "repo-a")
            make_hook_sandbox(repo_a)
            repo_b = init_git_repo(base / "repo-b")
            other_repo = init_git_repo(base / "other-repo")
            outside = base / "outside"
            outside.mkdir()

            mark_b = "SYNTHETIC-REPO-B-MARK-7E21"
            mark_a = "SYNTHETIC-REPO-A-MARK-4C19"
            (repo_b / ".git/info/privacy-denylist").write_text(mark_b + "\n", encoding="utf-8")
            (repo_a / ".git/info/privacy-denylist").write_text(mark_a + "\n", encoding="utf-8")

            # (a) Repo A commits into Repo B via -C ../repo-b: B's denylist blocks MARK_B, clean passes.
            self.assert_all_three_privacy(
                f"git -C ../repo-b commit -m {mark_b}",
                expect_block=True, cwd=repo_a, sandbox=repo_a, os_cwd=repo_a,
            )
            self.assert_all_three_privacy(
                'git -C ../repo-b commit -m "clean commit"',
                expect_block=False, cwd=repo_a, sandbox=repo_a, os_cwd=repo_a,
            )

            # (b) tool/privacy_check.sh --text and all 3 hooks invoked with OS cwd=other_repo and outside:
            # repo_a's denylist STILL applies.
            payload_a = base / "payload_a.txt"
            payload_a.write_text("leaks " + mark_a + "\n", encoding="utf-8")
            for label, proc_cwd in (("other-git-repo", other_repo), ("outside-dir", outside)):
                with self.subTest(location=label):
                    res = subprocess.run(
                        [str(repo_a / "tool/privacy_check.sh"), "--text", str(payload_a)],
                        cwd=proc_cwd, text=True, capture_output=True, timeout=15,
                    )
                    self.assertEqual(res.returncode, 1, f"Hook-repo denylist missed in {label}")
                    self.assert_all_three_privacy(
                        f"gh -R example/project pr create --body {mark_a}",
                        expect_block=True, cwd=proc_cwd, sandbox=repo_a, os_cwd=proc_cwd,
                    )
                    self.assert_all_three_privacy(
                        f"gh -R example/project pr create --body {PRIVATE}",
                        expect_block=True, cwd=proc_cwd, sandbox=repo_a, os_cwd=proc_cwd,
                    )
                    self.assert_all_three_privacy(
                        "gh -R example/project pr create --body clean",
                        expect_block=False, cwd=proc_cwd, sandbox=repo_a, os_cwd=proc_cwd,
                    )

    def test_defect_4_fail_closed_payload_construction_and_single_python_call(self):
        # Verify .claude/hooks/privacy_check.sh invokes python3 only once.
        hook_text = CLAUDE_HOOK.read_text(encoding="utf-8")
        python_calls = [
            line for line in hook_text.splitlines()
            if not line.lstrip().startswith("#") and "python3" in line
        ]
        self.assertEqual(len(python_calls), 1, f"Expected single python3 call, found: {python_calls}")

        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            sb = make_hook_sandbox(base / "sb")
            fake_bin = base / "fake_bin"
            fake_bin.mkdir()
            bad_cp = fake_bin / "cp"
            bad_cp.write_text("#!/usr/bin/env bash\nexit 1\n", encoding="utf-8")
            bad_cp.chmod(0o755)
            bad_env = os.environ.copy()
            bad_env["PATH"] = f"{fake_bin}:{bad_env.get('PATH', '')}"

            for cmd in (
                'git commit -m "clean"',
                f'git commit -m "{PRIVATE}"',
                'gh -R example/project pr create --body "clean"',
                f'gh -R example/project pr create --body "{PRIVATE}"',
            ):
                with self.subTest(failing_cp_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=True, sandbox=sb, env=bad_env)

            # Unreadable referenced file must also fail closed across all three hooks.
            unreadable = base / "unreadable.md"
            unreadable.write_text("clean\n", encoding="utf-8")
            unreadable.chmod(0o000)
            try:
                self.assert_all_three_privacy(
                    f"gh -R example/project pr create --body-file {unreadable}",
                    expect_block=True, cwd=base, sandbox=sb,
                )
            finally:
                unreadable.chmod(0o600)

    def test_defect_5_git_commit_untracked_files_does_not_swallow_file_flag(self):
        policy = load_module("command_policy", HOOKS / "command_policy.py")
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            secret = base / "secret.txt"
            secret.write_text("leak " + PRIVATE + "\n", encoding="utf-8")
            for cmd in (
                f"git commit --untracked-files -F {secret.name}",
                f"git commit --untracked-files --file={secret.name}",
            ):
                with self.subTest(cmd=cmd):
                    res = policy.classify_command(cmd, cwd=str(base))
                    self.assertEqual(res["outcome"], "SCAN_COMMIT")
                    self.assertEqual(res["commit_files"], [str(secret)])
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=base)

    def test_defect_6_gh_api_raw_field_does_not_mask_at_path(self):
        policy = load_module("command_policy", HOOKS / "command_policy.py")
        with tempfile.TemporaryDirectory() as folder:
            sb = init_git_repo(Path(folder) / "repo")
            make_hook_sandbox(sb)
            mark = "SYNTHETIC-RAW-MARK-8B10"
            (sb / ".git/info/privacy-denylist").write_text(mark + "\n", encoding="utf-8")
            # Existing clean file whose name itself is denylisted.
            (sb / mark).write_text("clean content\n", encoding="utf-8")
            secret = sb / "secret.md"
            secret.write_text("secret: " + PRIVATE + "\n", encoding="utf-8")

            for cmd in (
                f"gh api repos/o/r/issues/1/comments --raw-field body=@{mark}",
                f"gh api repos/o/r/issues/1/comments -f body=@{mark}",
            ):
                with self.subTest(raw_cmd=cmd):
                    res = policy.classify_command(cmd, cwd=str(sb))
                    self.assertEqual(res["outcome"], "SCAN_POST")
                    self.assertEqual(res["post_files"], [])
                    self.assertIn(f"@{mark}", res["masked_command"])
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=sb, sandbox=sb)

            for cmd in (
                f"gh api repos/o/r/issues/1/comments --field body=@{secret.name}",
                f"gh api repos/o/r/issues/1/comments -F body=@{secret.name}",
            ):
                with self.subTest(typed_field_cmd=cmd):
                    res = policy.classify_command(cmd, cwd=str(sb))
                    self.assertEqual(res["outcome"], "SCAN_POST")
                    self.assertEqual(res["post_files"], [str(secret)])
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=sb, sandbox=sb)

    def test_defect_7_subshell_unset_android_serial_does_not_leak_to_parent(self):
        env = os.environ.copy()
        env["ANDROID_SERIAL"] = "example:5555"
        for cmd in (
            "sh -c 'unset ANDROID_SERIAL'; adb shell input swipe 0 0 1 1",
            "(unset ANDROID_SERIAL); adb shell input swipe 0 0 1 1",
            'echo "$(unset ANDROID_SERIAL)"; adb shell input swipe 0 0 1 1',
        ):
            with self.subTest(subshell_cmd=cmd):
                self.command(cmd, "deny", env=env)
        self.command("unset ANDROID_SERIAL; adb shell input swipe 0 0 1 1", None, env=env)

    def test_defect_8_relative_git_dir_before_dash_C_and_inline_env(self):
        policy = load_module("command_policy", HOOKS / "command_policy.py")
        with tempfile.TemporaryDirectory() as folder:
            parent = init_git_repo(Path(folder) / "parent", branch="feature")
            child = init_git_repo(parent / "child", branch="main")
            expected_git_dir = str(child / ".git")

            for cmd in (
                "git --git-dir=.git -C child push origin HEAD",
                "GIT_DIR=child/.git git push origin HEAD",
            ):
                with self.subTest(cmd=cmd):
                    analysis = policy.analyze_command(cmd, cwd=str(parent))
                    git_cmds = [c.git_info for c in analysis.commands if c.git_info is not None]
                    self.assertEqual(len(git_cmds), 1)
                    self.assertEqual(git_cmds[0].git_dir, expected_git_dir)
                    self.command(cmd, "deny", cwd=parent, os_cwd=parent)

            # Control: parent checkout is on `feature`, so pushing HEAD there is allowed.
            self.command("git push origin HEAD", None, cwd=parent, os_cwd=parent)

    def test_defect_9_gh_post_files_flag_parsing(self):
        policy = load_module("command_policy", HOOKS / "command_policy.py")
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            secret = base / "secret.md"
            clean = base / "clean.md"
            secret.write_text("leaks " + PRIVATE + "\n", encoding="utf-8")
            clean.write_text("clean\n", encoding="utf-8")

            # -lR consumes R as label value, then -F extracts secret.md.
            self.assert_all_three_privacy(
                f"gh pr create --title ok -lR -F {secret.name}",
                expect_block=True, cwd=base,
            )

            # Value-taking flags must NOT treat embedded --body-file= / F<clean> as post files.
            for cmd in (
                f'gh pr close 1 --comment "--body-file={clean.name}"',
                f"gh pr close 1 -cF{clean.name}",
                f"gh pr create --title ok --body ok -lF{clean.name}",
            ):
                with self.subTest(unmasked_cmd=cmd):
                    res = policy.classify_command(cmd, cwd=str(base))
                    self.assertEqual(res["outcome"], "SCAN_POST")
                    self.assertEqual(res["post_files"], [])
                    self.assertIn(clean.name, res["masked_command"])

            # Attached values ending in F or arbitrary letters remain SCAN_POST (not UNSUPPORTED).
            for cmd in (
                "gh pr close 1 -cWTF",
                "gh pr create --title ok --body ok -lF",
            ):
                with self.subTest(scan_post_cmd=cmd):
                    self.assertEqual(policy.classify_command(cmd, cwd=str(base))["outcome"], "SCAN_POST")
                    self.assert_all_three_privacy(cmd, expect_block=False, cwd=base)

    def test_defect_10_env_split_string_and_combined_flags(self):
        for cmd in (
            f'env -S "gh -R example/project" pr create --body {PRIVATE}',
            f'env -S "git" commit -m {PRIVATE}',
            f'env -iS "gh pr create --body {PRIVATE}"',
        ):
            with self.subTest(privacy_cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=True)

        for cmd in (
            'env -S "git" push origin main',
            'env -iS "git push origin main"',
        ):
            with self.subTest(push_cmd=cmd):
                self.command(cmd, "deny")

    def test_defect_11_signing_credentials_attached_and_dir_resolved(self):
        guard = load_module("guard", HOOKS / "guard.py")
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            (base / "android").mkdir()
            # Clean content (no privacy patterns) so ONLY signing-credential guard denies it.
            (base / "android/key.properties").write_text("storePassword=clean\n", encoding="utf-8")

            cases = (
                "gh pr create --title ok -Fandroid/key.properties",
                "git commit -tandroid/key.properties",
                "cd android && gh pr create --title ok -F key.properties",
                "git -C android commit -F key.properties",
            )
            for cmd in cases:
                with self.subTest(cmd=cmd):
                    ag = run_hook("pre_tool_use.sh", {
                        "cwd": str(base),
                        "toolCall": {"name": "run_command", "args": {"CommandLine": cmd}},
                    })
                    self.assertEqual(ag.get("decision"), "deny")
                    self.assertEqual(ag.get("reason"), "Using signing credentials is blocked.")

                    codex_reason = self.codex("Bash", command=cmd, event_cwd=str(base))
                    self.assertEqual(codex_reason, "Using signing credentials is blocked.")

                    # Confirm check_privacy is never invoked for these commands.
                    with mock.patch.object(guard, "check_privacy", side_effect=AssertionError("check_privacy called")):
                        dec = guard.evaluate("antigravity", {
                            "cwd": str(base),
                            "toolCall": {"name": "run_command", "args": {"CommandLine": cmd}},
                        })
                        self.assertEqual(dec["decision"], "deny")
                        self.assertEqual(dec["reason"], "Using signing credentials is blocked.")

    def test_defect_12_dynamic_file_arguments_fail_closed(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            clean = base / "clean.md"
            clean.write_text("all clear\n", encoding="utf-8")

            for cmd in (
                'gh pr comment 1 --body-file "$BODY_FILE"',
                'git commit -F "$MSG"',
                'gh api repos/o/r/issues --field body=@"$BODY_FILE"',
            ):
                with self.subTest(dynamic_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=base)

            for cmd in (
                f"gh pr comment 1 --body-file {clean.name}",
                f"git commit -F {clean.name}",
                f"gh api repos/o/r/issues --field body=@{clean.name}",
            ):
                with self.subTest(literal_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=False, cwd=base)

    def test_defect_13_missing_and_null_command_fields_deny_all_three_hosts(self):
        for ag_args in ({}, {"CommandLine": None}):
            with self.subTest(ag_args=ag_args):
                res = run_hook("pre_tool_use.sh", {"toolCall": {"name": "run_command", "args": ag_args}})
                self.assertEqual(res.get("decision"), "deny")
                self.assertTrue(res.get("reason"))

        for codex_input in ({}, {"command": None}):
            with self.subTest(codex_input=codex_input):
                res = run_hook("codex_guard.sh", {"tool_name": "Bash", "tool_input": codex_input})
                out = res["hookSpecificOutput"]
                self.assertEqual(out["hookEventName"], "PreToolUse")
                self.assertEqual(out["permissionDecision"], "deny")
                self.assertTrue(out["permissionDecisionReason"])

        for claude_input in ({"tool_input": {}}, {"tool_input": {"command": None}}):
            with self.subTest(claude_input=claude_input):
                proc = run_claude_hook(claude_input)
                self.assertEqual(proc.returncode, 2)
                self.assertTrue(proc.stderr.strip())

        self.assert_all_three_privacy("ls -la", expect_block=False)

    def test_defect_14_posix_reserved_word_prefixes(self):
        for cmd in (
            f'{{ git commit -m "{PRIVATE}"; }}',
            f"! gh -R example/project pr create --body {PRIVATE}",
            f"if true; then gh pr create --body {PRIVATE}; fi",
            f"time gh pr create --body {PRIVATE}",
        ):
            with self.subTest(blocked_cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=True)

        self.command("for _ in 1; do git push origin main; done", "deny")

        for cmd in (
            "{ git status; }",
            "if true; then gh pr list; fi",
        ):
            with self.subTest(allow_cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=False)

    def test_defect_15_arithmetic_case_and_nested_param_expansion(self):
        for cmd in (
            f'''echo "$(case x in a) echo "'"; gh pr create --body {PRIVATE}; echo "'";; esac)"''',
            f'''echo "${{x:-"'"}} $(gh pr create --body {PRIVATE}) ${{y:-"'"}}"''',
        ):
            with self.subTest(bypass_cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=True)

        for cmd in (
            "n=$((1 << 2)); gh pr list",
            'case "$x" in a) gh pr list;; esac',
        ):
            with self.subTest(allow_cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=False)

    def test_r2_1_double_quoted_param_expansion_single_quotes(self):
        for cmd in (
            f"""echo "${{x:-'}}$(gh pr create --body {PRIVATE})${{y:-'}}" """,
            f"""echo "${{x:-'$(gh pr create --body {PRIVATE})'}}" """,
            f"""echo ${{x:-$'foo\\'bar'}}$(gh pr create --body {PRIVATE})""",
        ):
            with self.subTest(post_cmd=cmd):
                self.assert_all_three_privacy(cmd.strip(), expect_block=True)
        self.command("""echo "${x:-'}$(git push origin main)${y:-'}" """.strip(), "deny")
        self.assert_all_three_privacy('echo "${msg:-it\'s ready}" && gh pr list', expect_block=False)

    def test_r2_2_shell_interpreters_heredoc_and_herestring(self):
        for cmd in (
            f"sh <<'EOF'\ngh pr create --body {PRIVATE}\nEOF",
            f"sh <<EOF\ngit commit -m {PRIVATE}\nEOF",
            f"bash <<< 'gh pr create --body {PRIVATE}'",
        ):
            with self.subTest(privacy_cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=True)
        for cmd in (
            "sh <<'EOF'\ngit push origin main\nEOF",
            "sh <<'EOF'\ncat android/key.properties\nEOF",
            "bash <<< 'git push origin main'",
        ):
            with self.subTest(deny_cmd=cmd):
                self.command(cmd, "deny")
        self.command("sh <<'EOF'\ngh workflow run tv-release.yml\nEOF", "force_ask")

    def test_r2_3_quoted_env_assignments_after_env(self):
        self.command('env "LABEL=two words" gh workflow run sample', "force_ask")
        with tempfile.TemporaryDirectory() as folder:
            sb = init_git_repo(Path(folder) / "repo")
            make_hook_sandbox(sb)
            mark = "SYNTHETIC-ENV-MARK-2C81"
            (sb / ".git/info/privacy-denylist").write_text(mark + "\n", encoding="utf-8")
            self.assert_all_three_privacy(
                f'env "LABEL=two words" gh pr comment 1 --body {mark}',
                expect_block=True, cwd=sb, sandbox=sb,
            )

    def test_r2_4_git_work_tree_and_unexported_git_dir_push(self):
        with tempfile.TemporaryDirectory() as folder:
            parent = init_git_repo(Path(folder) / "parent", branch="main")
            init_git_repo(parent / "child", branch="feature")
            for cmd in (
                "git --work-tree=child push origin HEAD",
                "GIT_DIR=child/.git; git push origin HEAD",
            ):
                with self.subTest(deny_cmd=cmd):
                    self.command(cmd, "deny", cwd=parent, os_cwd=parent)
            self.command("GIT_DIR=child/.git git push origin HEAD", None, cwd=parent, os_cwd=parent)

    def test_r2_5_conditional_commands_do_not_weaken_guard_state(self):
        env = os.environ.copy()
        env["ANDROID_SERIAL"] = "example:5555"
        for cmd in (
            "if false; then unset ANDROID_SERIAL; fi; adb shell input swipe 0 0 1 1",
            "for _ in 1; do unset ANDROID_SERIAL; done; adb shell input swipe 0 0 1 1",
            "false && { echo hi; unset ANDROID_SERIAL; }; adb shell input swipe 0 0 1 1",
        ):
            with self.subTest(cond_cmd=cmd):
                self.command(cmd, "deny", env=env)
        self.command("unset ANDROID_SERIAL; adb shell input swipe 0 0 1 1", None, env=env)

        with tempfile.TemporaryDirectory() as folder:
            sb = init_git_repo(Path(folder) / "repo")
            make_hook_sandbox(sb)
            mark = "SYNTHETIC-COND-MARK-6D14"
            (sb / ".git/info/privacy-denylist").write_text(mark + "\n", encoding="utf-8")
            (sb / "body.md").write_text("secret " + mark + "\n", encoding="utf-8")
            child = sb / "child"
            child.mkdir()
            (child / "body.md").write_text("clean\n", encoding="utf-8")
            self.assert_all_three_privacy(
                "if false; then cd child; fi; gh pr comment 1 --body-file body.md",
                expect_block=True, cwd=sb, sandbox=sb,
            )

    def test_r2_6_github_post_uses_event_cwd_denylist(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            repo_a = init_git_repo(base / "repo-a")
            make_hook_sandbox(repo_a)
            repo_b = init_git_repo(base / "repo-b")
            mark_b = "SYNTHETIC-EVENT-CWD-MARK-5E12"
            (repo_b / ".git/info/privacy-denylist").write_text(mark_b + "\n", encoding="utf-8")

            self.assert_all_three_privacy(
                f"gh pr comment 1 --body {mark_b}",
                expect_block=True, cwd=repo_b, sandbox=repo_a, os_cwd=repo_a,
            )
            self.assert_all_three_privacy(
                "gh pr comment 1 --body clean",
                expect_block=False, cwd=repo_b, sandbox=repo_a, os_cwd=repo_a,
            )

    def test_r2_7_exported_git_dir_does_not_hijack_hook_denylist(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            repo_a = init_git_repo(base / "repo-a")
            make_hook_sandbox(repo_a)
            repo_b = init_git_repo(base / "repo-b")
            mark_a = "SYNTHETIC-HOOK-MARK-9A44"
            (repo_a / ".git/info/privacy-denylist").write_text(mark_a + "\n", encoding="utf-8")

            # Clean tracked change in repo-b passes.
            (repo_b / "README.md").write_text("clean change\n", encoding="utf-8")
            self.assert_all_three_privacy(
                "git -C ../repo-b commit -am clean",
                expect_block=False, cwd=repo_a, sandbox=repo_a, os_cwd=repo_a,
            )

            # Tracked change adding repo-a's denylisted mark blocks under both --git-dir and -C.
            (repo_b / "README.md").write_text("leaks " + mark_a + "\n", encoding="utf-8")
            for cmd in (
                "git --git-dir=../repo-b/.git --work-tree=../repo-b commit -am clean",
                "git -C ../repo-b commit -am clean",
            ):
                with self.subTest(cmd=cmd):
                    self.assert_all_three_privacy(
                        cmd, expect_block=True, cwd=repo_a, sandbox=repo_a, os_cwd=repo_a,
                    )

            # Direct tool/privacy_check.sh with exported GIT_DIR pointing at repo-b still enforces repo-a's denylist.
            payload = base / "payload.txt"
            payload.write_text(mark_a + "\n", encoding="utf-8")
            env = os.environ.copy()
            env["GIT_DIR"] = str(repo_b / ".git")
            proc = subprocess.run(
                [str(repo_a / "tool/privacy_check.sh"), "--text", str(payload)],
                cwd=repo_a, env=env, text=True, capture_output=True, timeout=15,
            )
            self.assertEqual(proc.returncode, 1)

    def test_r2_8_param_expansion_dir_not_masked(self):
        policy = load_module("command_policy", HOOKS / "command_policy.py")
        with tempfile.TemporaryDirectory() as folder:
            sb = init_git_repo(Path(folder) / "repo")
            make_hook_sandbox(sb)
            mark = "SYNTHETIC-NESTED-POST-MARK-3B77"
            (sb / ".git/info/privacy-denylist").write_text(mark + "\n", encoding="utf-8")
            cmd = f'git -C "${{target:-$(gh pr comment 1 --body {mark} >/dev/null && pwd)}}" status'
            res = policy.classify_command(cmd, cwd=str(sb))
            self.assertTrue(res["outcome"] == "UNSUPPORTED" or mark in res["masked_command"])
            self.assert_all_three_privacy(cmd, expect_block=True, cwd=sb, sandbox=sb)

            # Clean literal -C control still passes.
            self.assert_all_three_privacy(
                f'git -C {LOCAL_REPO} commit -m "clean"',
                expect_block=False, cwd=sb, sandbox=sb,
            )

    def test_r2_9_dynamic_dirs_globs_and_dynamic_api_field(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            repo = init_git_repo(base / "repo", branch="main")
            make_hook_sandbox(repo)
            (repo / "dirty.txt").write_text(PRIVATE + "\n", encoding="utf-8")
            (repo / "secret.txt").write_text(PRIVATE + "\n", encoding="utf-8")
            (repo / "secret.md").write_text(PRIVATE + "\n", encoding="utf-8")
            (repo / "body1.md").write_text(PRIVATE + "\n", encoding="utf-8")
            (repo / "clean.md").write_text("all clear\n", encoding="utf-8")

            for cmd in (
                'DIR=.; git -C "$DIR" commit -m clean',
                'DIR=.; git -C "$DIR" commit -F secret.txt',
                'DIR=.; cd "$DIR" && gh pr create --title ok -F secret.md',
                "gh pr comment 1 --body-file body*.md",
                'VAL=@secret.md; gh api repos/o/r/issues --field "body=$VAL"',
                'VAL=@secret.md; gh api repos/o/r/issues -F "body=$VAL"',
            ):
                with self.subTest(blocked_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=repo, sandbox=repo)

            self.command('DIR=.; git -C "$DIR" push origin HEAD', "deny", cwd=repo, os_cwd=repo)

            for cmd in (
                'cd "$TMPDIR" && ls -la',
                "gh pr comment 1 --body-file clean.md",
                'gh api repos/o/r/issues --raw-field "body=$VAL"',
                'gh api repos/o/r/issues --field "body=count:$N"',
            ):
                with self.subTest(allow_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=False, cwd=repo, sandbox=repo)

    def test_r2_10_stdin_redirection_and_piped_stdin_for_dash_file_flags(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            sb = init_git_repo(base / "repo")
            make_hook_sandbox(sb)
            ext = base / "ext"
            ext.mkdir()
            mark = "SYNTHETIC-STDIN-MARK-8F02"
            (sb / ".git/info/privacy-denylist").write_text(mark + "\n", encoding="utf-8")

            for name in ("body.md", "msg.txt", "body.json"):
                (ext / name).write_text("secret " + mark + "\n", encoding="utf-8")
            for name in ("clean.md", "clean.txt", "clean.json"):
                (ext / name).write_text("clean content\n", encoding="utf-8")

            for cmd in (
                "gh pr comment 1 --body-file - < body.md",
                "git commit -F - < msg.txt",
                "gh api repos/o/r/issues --input - < body.json",
                "cat body.md | gh pr create --body-file -",
                "exec < body.md; gh pr comment 1 --body-file -",
            ):
                with self.subTest(blocked_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=ext, sandbox=sb, os_cwd=ext)

            for cmd in (
                "gh pr comment 1 --body-file - < clean.md",
                "git commit -F - < clean.txt",
                "gh api repos/o/r/issues --input - < clean.json",
                "git commit -F - <<'EOF'\nclean heredoc message\nEOF",
            ):
                with self.subTest(allow_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=False, cwd=ext, sandbox=sb, os_cwd=ext)

    def test_r2_11_symlink_signing_credentials_blocked_before_privacy(self):
        guard = load_module("guard", HOOKS / "guard.py")
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            (base / "android").mkdir()
            kp = base / "android/key.properties"
            kp.write_text("storePassword=harmless\n", encoding="utf-8")
            link = base / "clean_body.md"
            link.symlink_to(kp)
            cmd = "gh pr comment 1 --body-file clean_body.md"

            with mock.patch.object(guard, "check_privacy", side_effect=AssertionError("check_privacy called")):
                ag = guard.evaluate("antigravity", {
                    "cwd": str(base),
                    "toolCall": {"name": "run_command", "args": {"CommandLine": cmd}},
                })
                self.assertEqual(ag["decision"], "deny")
                self.assertEqual(ag["reason"], "Using signing credentials is blocked.")

                codex = guard.evaluate("codex", {
                    "cwd": str(base),
                    "tool_name": "Bash",
                    "tool_input": {"command": cmd},
                })
                self.assertEqual(codex["decision"], "deny")
                self.assertEqual(codex["reason"], "Using signing credentials is blocked.")

    def test_r2_12_tool_privacy_check_downstream_io_errors_fail_closed(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            sb = init_git_repo(base / "repo")
            make_hook_sandbox(sb)
            mark = "SYNTHETIC-IO-MARK-1C99"
            dl = sb / ".git/info/privacy-denylist"
            dl.write_text(mark + "\n", encoding="utf-8")

            # (a) Fake cat that fails ONLY when copying stdin (zero file args, as in scan()).
            fake_bin = base / "fake_bin"
            fake_bin.mkdir()
            fake_cat = fake_bin / "cat"
            fake_cat.write_text(
                "#!/usr/bin/env bash\n"
                'if [[ "$#" -eq 0 ]]; then exit 1; fi\n'
                'exec /bin/cat "$@"\n',
                encoding="utf-8",
            )
            fake_cat.chmod(0o755)
            bad_env = os.environ.copy()
            bad_env["PATH"] = f"{fake_bin}:{bad_env.get('PATH', '')}"
            self.assert_all_three_privacy(
                f"gh -R example/project pr create --body {mark}",
                expect_block=True, cwd=sb, sandbox=sb, env=bad_env,
            )

            # (b) Unreadable privacy-denylist fails closed even on clean text.
            clean_txt = base / "clean.txt"
            clean_txt.write_text("clean text\n", encoding="utf-8")
            dl.chmod(0o000)
            try:
                proc = subprocess.run(
                    [str(sb / "tool/privacy_check.sh"), "--text", str(clean_txt)],
                    cwd=sb, text=True, capture_output=True, timeout=15,
                )
                self.assertNotEqual(proc.returncode, 0)
            finally:
                dl.chmod(0o600)

    def test_r2_13_gh_pr_mid_options_do_not_swallow_write_verbs(self):
        for cmd in (
            f"gh pr -f create --body {PRIVATE}",
            f"gh pr -r review 1 --body {PRIVATE}",
            f"gh pr -r merge 1 --body {PRIVATE}",
            f"gh pr --comment review 1 --body {PRIVATE}",
        ):
            with self.subTest(cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=True)

    def test_r2_14_locale_quotes_and_ansi_c_escapes(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            (base / "secret.md").write_text("leaks " + PRIVATE + "\n", encoding="utf-8")
            for cmd in (
                f'$"gh" pr create --body {PRIVATE}',
                'gh pr create --title ok --body-file $"secret.md"',
                f"gh pr $'\\x63reate' --body {PRIVATE}",
                "gh pr create --title ok --body-file $'\\x73ecret.md'",
            ):
                with self.subTest(privacy_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=base)

            for cmd in (
                '$"git" push origin main',
                "git $'\\x70ush' origin main",
                'cat $"android/key.properties"',
                "cat $'\\x61ndroid/key.properties'",
            ):
                with self.subTest(deny_cmd=cmd):
                    self.command(cmd, "deny", cwd=base)

    def test_r2_15_non_api_gh_dash_F_is_literal_filename(self):
        with tempfile.TemporaryDirectory() as folder:
            sb = init_git_repo(Path(folder) / "repo")
            make_hook_sandbox(sb)
            mark = "SYNTHETIC-LITERAL-F-MARK-7A01"
            (sb / ".git/info/privacy-denylist").write_text(mark + "\n", encoding="utf-8")
            (sb / "clean.md").write_text("clean\n", encoding="utf-8")
            (sb / "body=@clean.md").write_text("secret " + mark + "\n", encoding="utf-8")
            (sb / "secret.md").write_text("secret " + mark + "\n", encoding="utf-8")

            self.assert_all_three_privacy(
                "gh pr comment 1 -F body=@clean.md",
                expect_block=True, cwd=sb, sandbox=sb,
            )
            # Control: gh api -F still treats key=@file as a typed file field.
            self.assert_all_three_privacy(
                "gh api repos/o/r/issues -F body=@secret.md",
                expect_block=True, cwd=sb, sandbox=sb,
            )

    def test_r2_16_quoted_numeric_filenames_and_quoted_esac(self):
        with tempfile.TemporaryDirectory() as folder:
            sb = init_git_repo(Path(folder) / "repo")
            make_hook_sandbox(sb)
            mark = "SYNTHETIC-NUM-FILE-MARK-4E88"
            (sb / ".git/info/privacy-denylist").write_text(mark + "\n", encoding="utf-8")
            (sb / "123").write_text("secret " + mark + "\n", encoding="utf-8")
            (sb / "1").write_text("secret " + mark + "\n", encoding="utf-8")

            for cmd in (
                "gh pr create -F 123''>/dev/null --title ok",
                "gh pr create -F \\123>/dev/null --title ok",
                "git commit -F \\1>/dev/null -m clean",
            ):
                with self.subTest(blocked_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=sb, sandbox=sb)

            self.assert_all_three_privacy(
                "case \"$x\" in e's'ac) gh pr list;; esac",
                expect_block=False, cwd=sb, sandbox=sb,
            )

    def test_r2_17_standalone_bash_arithmetic(self):
        policy = load_module("command_policy", HOOKS / "command_policy.py")
        self.assertEqual(policy.classify_command("((n = 1 << 2)); gh pr list")["outcome"], "NO_SCAN")
        self.assert_all_three_privacy("((n = 1 << 2)); gh pr list", expect_block=False)
        self.command("((cat android/key.properties); echo ok)", "deny")
        self.assert_all_three_privacy(f"((gh pr create --body {PRIVATE}); echo ok)", expect_block=True)

    def test_r2_18_dynamic_shell_options_and_nested_command_paths(self):
        for cmd in (
            f"F=c; sh -$F 'gh pr create --body {PRIVATE}'",
            f"sh -c 'CMD=gh; /usr/bin/$CMD pr create --body {PRIVATE}'",
        ):
            with self.subTest(privacy_cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=True)
        self.command("F=c; sh -$F 'git push origin main'", "deny")

    def test_gh_bypass_parity_all_three_hooks(self):
        bypasses = (
            f"gh -R example/project pr create --body {PRIVATE}",
            f"gh --repo example/project pr comment 1 --body {PRIVATE}",
            f"gh --repo=example/project pr edit 1 --body {PRIVATE}",
            f"gh pr --repo example/project review 1 --body {PRIVATE}",
            f"gh -R example/project issue create --body {PRIVATE}",
            f"gh -R example/project issue edit 1 --body {PRIVATE}",
            f"gh -R example/project issue comment 1 --body {PRIVATE}",
            f"gh -R example/project issue close 1 --comment {PRIVATE}",
            f"gh -R example/project issue reopen 1 --comment {PRIVATE}",
            f"gh -R example/project pr close 1 --comment {PRIVATE}",
            f"gh -R example/project pr reopen 1 --comment {PRIVATE}",
            f"gh -R example/project release create v1 --notes {PRIVATE}",
            f"gh -R example/project release edit v1 --notes {PRIVATE}",
            f"gh -R example/project api -X POST repos/o/r/issues -f body={PRIVATE}",
            f"gh -R example/project api -iXPOST repos/o/r/issues -if body={PRIVATE}",
            f"gh -R example/project pr merge 1 --body {PRIVATE}",
            f'gh -R example/project pr create --title "ok" --body "line 1\n{PRIVATE}"',
            f'gh -R example/project pr create --title "ok" --body "$(cat <<\'EOF\'\nline 1\n{PRIVATE}\nEOF\n)"',
            f'echo "$(gh -R example/project pr create --body {PRIVATE})"',
            f"sh -c 'gh -R example/project pr create --body {PRIVATE}'",
        )
        for cmd in bypasses:
            with self.subTest(cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=True)

        clean_heredoc = (
            'gh -R example/project pr create --title "ok" --body "$(cat <<\'EOF\'\n'
            "It's a clean summary (with parens).\n"
            'EOF\n)"'
        )
        self.assert_all_three_privacy(clean_heredoc, expect_block=False)

    def test_post_files_and_non_repo_cwd_all_three_hooks(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            secret = base / "secret.md"
            clean = base / "clean.md"
            secret.write_text("details: " + PRIVATE + "\n", encoding="utf-8")
            clean.write_text("all clear\n", encoding="utf-8")

            for cmd in (
                f"gh -R example/project pr create --title ok --body-file {secret.name}",
                f"gh -R example/project pr create --title ok --body-file={secret}",
                f"gh -R example/project pr comment 1 -F {secret.name}",
                f"gh -R example/project release create v1 --notes-file {secret.name}",
                f"gh -R example/project api --input {secret.name} repos/o/r/issues",
                f"gh -R example/project api -X POST repos/o/r/issues -F body=@{secret.name}",
                f"gh -R example/project api -iFbody=@{secret.name} repos/o/r/issues",
            ):
                with self.subTest(cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=base)

            for cmd in (
                f"gh -R example/project pr create --title ok --body-file {clean.name}",
                f"gh -R example/project api --input {clean.name} repos/o/r/issues",
                f"gh -R example/project api -X POST repos/o/r/issues -F body=@{clean.name}",
            ):
                with self.subTest(clean_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=False, cwd=base)

            self.assert_all_three_privacy(
                f"gh -R example/project pr create --body-file {LOCAL_FILE}",
                expect_block=True,
                cwd=base,
            )

    def test_git_commit_and_position_masking_all_three_hooks(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            secret_msg = base / "msg_secret.txt"
            clean_msg = base / "msg_clean.txt"
            secret_msg.write_text("commit msg: " + PRIVATE + "\n", encoding="utf-8")
            clean_msg.write_text("feat(tv): clean commit message\n", encoding="utf-8")

            for cmd in (
                f'git -C {LOCAL_REPO} commit -m "clean"',
                f'git -C{LOCAL_REPO} commit -m "clean"',
                f'cd {LOCAL_REPO} && git commit -m "clean"',
                f'git --git-dir={LOCAL_REPO}/.git --work-tree={LOCAL_REPO} commit -m "clean"',
                'git -c user.name=bot commit -m "clean"',
                f"git commit -F {clean_msg.name}",
            ):
                with self.subTest(clean_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=False, cwd=base)

            for cmd in (
                f'git -C {LOCAL_REPO} commit -m "leaks {LOCAL_REPO}"',
                f'git -C{LOCAL_REPO} commit -m "leaks {LOCAL_REPO}"',
                f'cd {LOCAL_REPO} && git commit -m "leaks {LOCAL_REPO}"',
                f'git --git-dir={LOCAL_REPO}/.git --work-tree={LOCAL_REPO} commit -m "in {LOCAL_REPO}"',
                f'git -c user.name=bot commit -m "{PRIVATE}"',
                f"git commit -F {secret_msg.name}",
                f"git commit --file={secret_msg.name}",
                f"git commit -t {secret_msg.name}",
            ):
                with self.subTest(blocked_cmd=cmd):
                    self.assert_all_three_privacy(cmd, expect_block=True, cwd=base)

            pr_secret = base / "pr_secret.md"
            pr_clean = base / "pr_clean.md"
            pr_secret.write_text("PR body: " + PRIVATE + "\n", encoding="utf-8")
            pr_clean.write_text("PR body clean\n", encoding="utf-8")

            self.assert_all_three_privacy(
                f"git commit -m 'clean' && gh -R example/project pr create --body-file {pr_secret.name}",
                expect_block=True,
                cwd=base,
            )
            self.assert_all_three_privacy(
                f"git commit -F {secret_msg.name} && gh -R example/project pr create --body-file {pr_clean.name}",
                expect_block=True,
                cwd=base,
            )
            self.assert_all_three_privacy(
                f"git commit -F {clean_msg.name} && gh -R example/project pr create --body-file {pr_clean.name}",
                expect_block=False,
                cwd=base,
            )

            repo = init_git_repo(base / "dirty-repo")
            (repo / "leak.txt").write_text(PRIVATE + "\n", encoding="utf-8")
            self.assert_all_three_privacy(
                f'git -C "{repo}" commit -m "clean"',
                expect_block=True,
                cwd=base,
            )

    def test_readonly_commands_pass_all_three_hooks(self):
        for cmd in (
            "ls -la",
            "git status",
            "gh pr list",
            "gh -R example/project pr list",
            "gh api repos/o/r/pulls",
            "gh -R example/project api -X GET repos/o/r",
            "gh -R example/project api -X head repos/o/r",
            'bash -ec "flutter test"',
            "python3 -c 'print(\"hello\")'",
            "command -v gh",
        ):
            with self.subTest(cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=False)

    def test_unsupported_sensitive_syntax_denies_all_three_hooks(self):
        for cmd in (
            'gh -R o/r pr create --body "oops',
            'gh -R o/r pr create --body "$(echo hi',
            "gh --unknown-flag pr create --body ok",
            "gh pr --unknown-flag create --body ok",
            "gh api repos/o/r --method",
            "gh -R",
            "git -C",
            "git --unknown-flag commit -m ok",
        ):
            with self.subTest(cmd=cmd):
                self.assert_all_three_privacy(cmd, expect_block=True)

    def test_fail_closed_negative_contracts_in_sandbox(self):
        def assert_sandbox_denies(sandbox, *, ag_input, codex_input, claude_input):
            hooks_dir = sandbox / ".agents" / "hooks"
            claude_hook = sandbox / ".claude" / "hooks" / "privacy_check.sh"

            ag_proc = subprocess.run(
                [str(hooks_dir / "pre_tool_use.sh")], cwd=sandbox,
                input=ag_input, text=True, capture_output=True, timeout=20,
            )
            self.assertEqual(ag_proc.returncode, 0, ag_proc.stderr)
            ag_data = json.loads(ag_proc.stdout)
            self.assertEqual(ag_data.get("decision"), "deny")
            self.assertTrue(ag_data.get("reason"))

            codex_proc = subprocess.run(
                [str(hooks_dir / "codex_guard.sh")], cwd=sandbox,
                input=codex_input, text=True, capture_output=True, timeout=20,
            )
            self.assertEqual(codex_proc.returncode, 0, codex_proc.stderr)
            codex_data = json.loads(codex_proc.stdout)
            out = codex_data["hookSpecificOutput"]
            self.assertEqual(out["hookEventName"], "PreToolUse")
            self.assertEqual(out["permissionDecision"], "deny")
            self.assertTrue(out["permissionDecisionReason"])

            claude_proc = subprocess.run(
                [str(claude_hook)], cwd=sandbox,
                input=claude_input, text=True, capture_output=True, timeout=20,
            )
            self.assertEqual(claude_proc.returncode, 2)
            self.assertTrue(claude_proc.stderr.strip())

        benign_ag = json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "ls -la"}}})
        benign_codex = json.dumps({"tool_name": "Bash", "tool_input": {"command": "ls -la"}})
        benign_claude = json.dumps({"tool_input": {"command": "ls -la"}})

        # 1. Missing command_policy.py
        with tempfile.TemporaryDirectory() as folder:
            sb = make_hook_sandbox(Path(folder))
            (sb / ".agents/hooks/command_policy.py").unlink()
            assert_sandbox_denies(sb, ag_input=benign_ag, codex_input=benign_codex, claude_input=benign_claude)

        # 2. Broken / ImportError command_policy.py
        with tempfile.TemporaryDirectory() as folder:
            sb = make_hook_sandbox(Path(folder))
            (sb / ".agents/hooks/command_policy.py").write_text(
                "raise ImportError('broken policy')\n", encoding="utf-8",
            )
            assert_sandbox_denies(sb, ag_input=benign_ag, codex_input=benign_codex, claude_input=benign_claude)

        # 3. Malformed JSON stdin
        with tempfile.TemporaryDirectory() as folder:
            sb = make_hook_sandbox(Path(folder))
            assert_sandbox_denies(sb, ag_input="{bad", codex_input="{bad", claude_input="{bad")

        # 4. Unexpected exception inside classifier
        with tempfile.TemporaryDirectory() as folder:
            sb = make_hook_sandbox(Path(folder))
            (sb / ".agents/hooks/command_policy.py").write_text(
                "def analyze_command(*a, **kw):\n"
                "    raise RuntimeError('boom')\n"
                "def classify_hook_payload(*a, **kw):\n"
                "    raise RuntimeError('boom')\n"
                "if __name__ == '__main__':\n"
                "    raise RuntimeError('boom')\n",
                encoding="utf-8",
            )
            assert_sandbox_denies(sb, ag_input=benign_ag, codex_input=benign_codex, claude_input=benign_claude)

        # 5. Missing tool/privacy_check.sh when scanning is required
        with tempfile.TemporaryDirectory() as folder:
            sb = make_hook_sandbox(Path(folder))
            (sb / "tool/privacy_check.sh").unlink()
            post_cmd = "gh -R example/project pr create --body clean"
            assert_sandbox_denies(
                sb,
                ag_input=json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": post_cmd}}}),
                codex_input=json.dumps({"tool_name": "Bash", "tool_input": {"command": post_cmd}}),
                claude_input=json.dumps({"tool_input": {"command": post_cmd}}),
            )

    def test_privacy_check_denylist_resolution_worktree_and_subdirs(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            main_repo = init_git_repo(base / "main-repo")
            (main_repo / "tool").mkdir()
            script = shutil.copy2(ROOT / "tool/privacy_check.sh", main_repo / "tool/privacy_check.sh")
            subprocess.run(["git", "add", "tool/privacy_check.sh"], cwd=main_repo, check=True)
            subprocess.run(["git", "commit", "-q", "-m", "add script"], cwd=main_repo, check=True)

            secret_token = "SYNTHETIC-DENY-TOKEN-9F3A"
            denylist = main_repo / ".git" / "info" / "privacy-denylist"
            denylist.parent.mkdir(parents=True, exist_ok=True)
            denylist.write_text("# comment\n\n" + secret_token + "\n", encoding="utf-8")

            main_sub = main_repo / "nested" / "sub"
            main_sub.mkdir(parents=True)

            linked_wt = base / "linked-wt"
            subprocess.run(["git", "worktree", "add", "-q", "-b", "feat", str(linked_wt)], cwd=main_repo, check=True)
            wt_sub = linked_wt / "nested" / "sub"
            wt_sub.mkdir(parents=True)

            outside = base / "outside"
            outside.mkdir()

            bad_file = base / "bad.txt"
            good_file = base / "good.txt"
            bad_file.write_text("contains " + secret_token + "\n", encoding="utf-8")
            good_file.write_text("completely clean text\n", encoding="utf-8")

            for label, workdir in (
                ("repo-root", main_repo),
                ("repo-subdir", main_sub),
                ("worktree-root", linked_wt),
                ("worktree-subdir", wt_sub),
                ("outside-repo-fallback", outside),
            ):
                with self.subTest(location=label):
                    blocked = subprocess.run(
                        [str(script), "--text", str(bad_file)],
                        cwd=workdir, text=True, capture_output=True, timeout=15,
                    )
                    self.assertEqual(blocked.returncode, 1, f"Denylist missed in {label}")
                    allowed = subprocess.run(
                        [str(script), "--text", str(good_file)],
                        cwd=workdir, text=True, capture_output=True, timeout=15,
                    )
                    self.assertEqual(allowed.returncode, 0, f"False positive in {label}: {allowed.stderr}")


if __name__ == "__main__":
    unittest.main()
