"""Exercise hook JSON contracts and shared parser parity. No sample command is executed."""
import importlib.util
import json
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


def run_hook(name, event, *, hooks_dir=HOOKS, cwd=ROOT):
    result = subprocess.run(
        [str(hooks_dir / name)], cwd=cwd, input=json.dumps(event),
        text=True, capture_output=True, check=True, timeout=20,
    )
    return json.loads(result.stdout)


def run_claude_hook(event, *, hook_path=CLAUDE_HOOK, cwd=ROOT):
    payload = event if isinstance(event, str) else json.dumps(event)
    return subprocess.run(
        [str(hook_path)], cwd=cwd, input=payload,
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


class AgentGuard(unittest.TestCase):
    def codex(self, tool, *, hooks_dir=HOOKS, cwd=ROOT, event_cwd=None, **args):
        payload = {"tool_name": tool, "tool_input": args}
        if event_cwd is not None:
            payload["cwd"] = event_cwd
        result = run_hook("codex_guard.sh", payload, hooks_dir=hooks_dir, cwd=cwd)
        if not result:
            return None
        output = result["hookSpecificOutput"]
        self.assertEqual(output["hookEventName"], "PreToolUse")
        self.assertEqual(output["permissionDecision"], "deny")
        return output["permissionDecisionReason"]

    def command(self, cmd, expected, *, cwd=None):
        event_cwd = str(cwd) if cwd is not None else None
        ag_event = {"toolCall": {"name": "run_command", "args": {"CommandLine": cmd}}}
        if event_cwd is not None:
            ag_event["cwd"] = event_cwd
        result = run_hook("pre_tool_use.sh", ag_event)
        self.assertEqual(result.get("decision"), expected)
        reason = self.codex("Bash", command=cmd, event_cwd=event_cwd)
        if expected:
            self.assertTrue(reason)
            self.assertEqual("manually" in reason, expected == "force_ask")
        else:
            self.assertIsNone(reason)

    def assert_all_three_privacy(self, cmd, *, expect_block, cwd=None):
        """Assert identical allow/block decision across Antigravity, Codex, and Claude hooks."""
        event_cwd = str(cwd) if cwd is not None else str(ROOT)
        ag = run_hook("pre_tool_use.sh", {
            "cwd": event_cwd,
            "toolCall": {"name": "run_command", "args": {"CommandLine": cmd}},
        })
        codex_reason = self.codex("Bash", command=cmd, event_cwd=event_cwd)
        claude = run_claude_hook({"cwd": event_cwd, "tool_input": {"command": cmd}})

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

        # Valid 5-value outcome enum checks.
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

        # Nested bash -c position-aware masking preserves repeated path in -m.
        nested_leak = f"bash -c 'git -C {LOCAL_REPO} commit -m \"leaks {LOCAL_REPO}\"'"
        res_nested = policy.classify_command(nested_leak)
        self.assertEqual(res_nested["outcome"], "SCAN_COMMIT")
        self.assertEqual(
            res_nested["masked_command"],
            f"bash -c 'git -C <dir> commit -m \"leaks {LOCAL_REPO}\"'",
        )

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

        # Command substitution extraction (unquoted, double-quoted, backticks) vs single-quoted literal.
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

        # Strict hook JSON validation.
        for bad_json in (
            "{bad",
            "[]",
            '"text"',
            "{}",
            '{"tool_input": "not-a-dict"}',
            '{"tool_input": {"command": 123}}',
            '{"tool_input": {"command": null}}',
            '{"tool_input": {"command": "ls"}, "cwd": 42}',
        ):
            with self.subTest(bad_json=bad_json):
                out = policy.classify_hook_payload(bad_json)
                self.assertEqual(out["outcome"], "ERROR")
                self.assertTrue(out["reason"])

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

        # Clean multiline heredoc body (with apostrophe and parens) must pass all three hooks.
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

            # Run with cwd OUTSIDE any git repository to verify cwd independence.
            for cmd in (
                f"gh -R example/project pr create --title ok --body-file {secret.name}",
                f"gh -R example/project pr create --title ok --body-file={secret}",
                f"gh -R example/project pr comment 1 -F {secret.name}",
                f"gh -R example/project release create v1 --notes-file {secret.name}",
                f"gh -R example/project api --input {secret.name} repos/o/r/issues",
                f"gh -R example/project api -X POST repos/o/r/issues -F body=@{secret.name}",
                f"gh -R example/project api -X POST repos/o/r/issues -f body=@{secret.name}",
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

            # Non-existent local path must NOT be masked.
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

            # Position-aware masking: clean passes, repeated path in -m still blocks.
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

            # Compound command with both git commit and gh pr create --body-file <secret>.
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

            # Dirty worktree leak caught via git -C <repo> commit.
            repo = base / "dirty-repo"
            repo.mkdir()
            subprocess.run(["git", "init", "-q"], cwd=repo, check=True)
            subprocess.run(["git", "config", "user.email", "test@example.com"], cwd=repo, check=True)
            subprocess.run(["git", "config", "user.name", "Test"], cwd=repo, check=True)
            (repo / "README.md").write_text("init\n", encoding="utf-8")
            subprocess.run(["git", "add", "README.md"], cwd=repo, check=True)
            subprocess.run(["git", "commit", "-q", "-m", "init"], cwd=repo, check=True)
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
            main_repo = base / "main-repo"
            main_repo.mkdir()
            subprocess.run(["git", "init", "-q"], cwd=main_repo, check=True)
            subprocess.run(["git", "config", "user.email", "test@example.com"], cwd=main_repo, check=True)
            subprocess.run(["git", "config", "user.name", "Test"], cwd=main_repo, check=True)
            (main_repo / "README.md").write_text("init\n", encoding="utf-8")
            (main_repo / "tool").mkdir()
            script = shutil.copy2(ROOT / "tool/privacy_check.sh", main_repo / "tool/privacy_check.sh")
            subprocess.run(["git", "add", "README.md", "tool/privacy_check.sh"], cwd=main_repo, check=True)
            subprocess.run(["git", "commit", "-q", "-m", "init"], cwd=main_repo, check=True)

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
