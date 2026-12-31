"""Exercise hook JSON contracts only. No sample command is executed."""
import importlib.util
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
HOOKS = ROOT / ".agents" / "hooks"
PRIVATE = "file:" + "/" * 3 + "example"
GITHUB = "mcp__codex_apps__github_"


def run_hook(name, event):
    result = subprocess.run(
        [str(HOOKS / name)], cwd=ROOT, input=json.dumps(event),
        text=True, capture_output=True, check=True, timeout=20,
    )
    return json.loads(result.stdout)


class AgentGuard(unittest.TestCase):
    def codex(self, tool, **args):
        result = run_hook("codex_guard.sh", {"tool_name": tool, "tool_input": args})
        if not result:
            return None
        output = result["hookSpecificOutput"]
        self.assertEqual(output["hookEventName"], "PreToolUse")
        self.assertEqual(output["permissionDecision"], "deny")
        return output["permissionDecisionReason"]

    def command(self, cmd, expected):
        result = run_hook("pre_tool_use.sh", {
            "toolCall": {"name": "run_command", "args": {"CommandLine": cmd}},
        })
        self.assertEqual(result.get("decision"), expected)
        reason = self.codex("Bash", command=cmd)
        if expected:
            self.assertTrue(reason)
            self.assertEqual("manually" in reason, expected == "force_ask")
        else:
            self.assertIsNone(reason)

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

    def test_post_repo_options(self):
        for cmd in (
            "gh -R example/project pr create --body ",
            "gh --repo=example/project issue comment 1 --body ",
            "gh pr --repo   example/project review 1 --body ",
            "gh -Rexample/project api issues -f body=",
            "gh --repo example/project api issues -X POST -H ",
        ):
            with self.subTest(cmd=cmd):
                self.command(cmd + PRIVATE, "deny")
        self.command("gh -R example/project api issues --jq " + PRIVATE, None)

    def test_post_outside_checkout(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp) / "repo"
            subprocess.run(["git", "init", "-q", repo], check=True)
            hook = repo / ".claude/hooks/privacy_check.sh"
            scanner = repo / "tool/privacy_check.sh"
            for script in (hook, scanner):
                script.parent.mkdir(parents=True)
                shutil.copy(ROOT / script.relative_to(repo), script)
            (repo / ".git/info/privacy-denylist").write_text("private-marker")
            body = Path(tmp) / "review.md"
            body.write_text("private-marker")
            (Path(tmp) / "my review.md").write_text("private-marker")
            (Path(tmp) / "private-marker").write_text("safe")
            (repo / "inside.md").write_text("private-marker")
            (Path(tmp) / "android").mkdir()
            (Path(tmp) / "android/key.properties").write_text("private-marker")
            (Path(tmp) / "sample keys.JKS").write_text("private-marker")
            (Path(tmp) / "alias.md").symlink_to("sample keys.JKS")
            self.assertEqual(subprocess.run([scanner, "--text", body], cwd=tmp,
                                            capture_output=True).returncode, 1)
            def event(cmd, cwd=tmp):
                return json.dumps({"cwd": cwd, "tool_input": {"command": cmd}})

            for payload, code in (
                ("{", 2), ("{}", 2),
                (event("git status\n# don't skip checks\ngit commit -m " + PRIVATE), 2),
                (event("git status # don't skip checks\ngit commit -m " + PRIVATE), 2),
                (event("gh -R example/project pr review 1 -a -F review.md"), 2),
                (event("gh -R example/project pr comment 1 --body-file  review.md"), 2),
                (event("gh api issues --field body=@review.md"), 2),
                (event("gh pr comment 1 -Freview.md"), 2),
                (event("gh pr review 1 -a -Freview.md"), 2),
                (event('gh pr comment 1 --body "Use -Fandroid/key.properties here"'), 0),
                (event("gh pr comment 1 -Fandroid/key.properties"), 2),
                (event('gh api issues -F body=@"sample keys.JKS"'), 2),
                (event('gh api issues --field body=@"sample keys.JKS"'), 2),
                (event("gh api issues --field body=@alias.md"), 2),
                (event('gh pr comment 1 --body "Use -Freview.md here"'), 0),
                (event("gh api issues -Fbody=@review.md"), 2),
                (event('gh api issues -F body=@"my review.md"'), 2),
                (event('gh pr create --title "fix\ncd repo; done" --body-file review.md'), 2),
                (event('gh pr create --body "Steps:\ncd missing; ls"'), 0),
                (event('gh pr create --body "See git -C missing commit example"'), 0),
                (event('gh pr create --body "Steps:\ngit -C missing commit"'), 0),
                (event('cd repo && gh pr create --body-file ../review.md'), 2),
                (event('\n  \ncd repo && gh pr comment 1 -F inside.md'), 2),
                (event('# publish review\ncd repo && gh pr comment 1 --body-file inside.md'), 2),
                (event('git status\ncd repo && gh pr comment 1 --body-file inside.md'), 2),
                (event('gh api user\ncd repo && gh api repos/example/project/issues/1/comments -F body=@inside.md'), 2),
                (event('cd repo && \\\n  gh pr comment 1 --body-file inside.md'), 2),
                (event('gh pr comment 1 --body-file review.md && cd repo'), 2),
                (event('gh pr create --title private-marker --body "Use -Fprivate-marker here"'), 2),
                (event('gh pr create --title ok --body "Use -Fprivate-marker here"'), 2),
                (event(f'gh pr create --title ok --body "Use -F{tmp}/private-marker here"'), 2),
                (event(f'gh pr create --title ok --body-file {tmp}/private-marker'), 0),
                (event("gh pr comment 1 --body ok", cwd=str(repo / "missing")), 2),
                (event("echo hi", cwd=None), 0),
                (event("gh -R example/project pr comment 1 --body ok"), 0),
            ):
                result = subprocess.run([hook], cwd=tmp, input=payload, text=True,
                                        capture_output=True)
                self.assertEqual(result.returncode, code, payload)
                if any(name in payload for name in ("android/key.properties", "sample keys.JKS", "alias.md")):
                    self.assertNotIn("private-marker", result.stderr + result.stdout)

    def test_quoted_commit_directory(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp) / "test repo"
            subprocess.run(["git", "init", "-q", repo], check=True)
            subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.org",
                            "commit", "--allow-empty", "--no-gpg-sign", "-qm", "fixture"],
                           cwd=repo, check=True)
            payload = json.dumps({"cwd": tmp, "tool_input": {
                "command": '# don\'t skip checks\ngit -C "test repo" commit -m "See git -C missing commit"'}})
            for body, code in (("safe", 0), (PRIVATE, 2)):
                (repo / "file").write_text(body)
                result = subprocess.run([ROOT / ".claude/hooks/privacy_check.sh"],
                                        input=payload, text=True, capture_output=True)
                self.assertEqual(result.returncode, code, result.stderr)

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
        self.assertTrue(self.codex("apply_patch", command="*** Update File: sample keys.jks"))
        self.assertTrue(self.codex(GITHUB + "get_file_contents", path="sample keys.jks"))
        for cmd in ('cat "sample keys.jks"', 'gh pr create --body-file "sample keys.keystore"',
                    'git commit -F "sample keys.jks"', 'gh pr comment 1 -Fandroid/key.properties'):
            self.command(cmd, "deny")
        self.assertIsNone(self.codex("apply_patch", command="*** Update File: README.md"))

    def test_antigravity_file_guard(self):
        groups = json.loads((ROOT / ".agents/hooks.json").read_text())
        rules = groups["piliplus-tv-guardrails"]["PreToolUse"]
        for tool, key in (("edit_file", "Path"), ("write_file", "Path"),
                          ("edit_file", "TargetFile"), ("write_file", "TargetFile"),
                          ("read_file", "Path"), ("view_file", "AbsolutePath")):
            self.assertTrue(any(tool in rule["matcher"].split("|") and
                                rule["hooks"][0]["command"] == "./hooks/pre_tool_use.sh"
                                for rule in rules))
            for path in ("android/tmp/../key.properties", "sample keys.jks", "sample.keystore",
                         "README.md"):
                with self.subTest(tool=tool, path=path):
                    result = run_hook("pre_tool_use.sh", {
                        "toolCall": {"name": tool, "args": {key: path}},
                    })
                    self.assertEqual(result.get("decision"), None if path == "README.md" else "deny")
        for tool in ("edit_file", "write_file"):
            for args in ({}, {"TargetFile": ""}, {"TargetFile": None}, {"target_file": "sample.jks"}):
                result = run_hook("pre_tool_use.sh", {"toolCall": {"name": tool, "args": args}})
                self.assertEqual(result["decision"], "deny")

    def test_antigravity_linked_signing_file(self):
        with tempfile.TemporaryDirectory() as folder:
            alias = Path(folder) / "alias"
            alias.symlink_to("signing.jks")
            result = run_hook("pre_tool_use.sh", {
                "cwd": folder,
                "toolCall": {"name": "edit_file", "args": {"TargetFile": "alias"}},
            })
            self.assertEqual(result["decision"], "deny")

    def test_github(self):
        self.assertIsNone(self.codex(GITHUB + "fetch_pr", repository_full_name="org/repo"))
        self.assertIsNone(self.codex(GITHUB + "create_pull_request", title="ok", base="main"))
        self.assertTrue(self.codex(GITHUB + "add_review_to_pr", comments=[{"body": PRIVATE}]))
        self.assertTrue(self.codex("mcp__github__create_issue", body=PRIVATE))
        path = "/".join(("", "Users", "example", "log"))
        self.assertTrue(self.codex(GITHUB + "create_pull_request", body="details\n" + path))
        self.assertTrue(self.codex(GITHUB + "update_ref", branch_name="main"))
        self.assertIn("manually", self.codex(GITHUB + "rerun_workflow_job"))


if __name__ == "__main__":
    unittest.main()
