"""Exercise hook JSON contracts only. No sample command is executed."""
import json
from pathlib import Path
import subprocess
import unittest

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


if __name__ == "__main__":
    unittest.main()
