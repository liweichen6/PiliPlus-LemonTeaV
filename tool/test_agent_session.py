"""Exercise all lifecycle entry points with an isolated coordinator checkout."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
HOOKS = {
    "claude": (".claude/hooks/session_start.sh", ".claude/hooks/handoff_reminder.sh"),
    "antigravity": (".agents/hooks/session_start.sh", ".agents/hooks/stop.sh"),
    "codex": (".agents/hooks/codex_session.sh",) * 2,
}


class SessionTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.state = self.root / ".agents" / "state"
        self.state.mkdir(parents=True)
        self.handoff = self.state / "HANDOFF.md"
        self.handoff.write_text("Keep this\n")
        self.tasks = self.state / "TASKS.md"
        self.tasks.write_text("Dispatch\n| worker |\n")
        (self.state / "DEVICE_LOCK").write_text("Busy")
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        subprocess.run(["git", "init", "-q", "-b", "main"], cwd=self.root, env=self.env, check=True)
        os.utime(self.handoff, (10, 10))
        os.utime(self.tasks, (13, 13))

    def hook(self, provider, event, cwd=None, **extra):
        script = HOOKS[provider][0 if event == "SessionStart" else 1]
        data = {
            "cwd": str(cwd or self.root), "hook_event_name": event,
            "workspacePaths": [str(self.root)], **extra,
        }
        result = subprocess.run(
            [ROOT / script], input=json.dumps(data), cwd=self.root,
            env=dict(self.env, CLAUDE_PROJECT_DIR=str(self.root)), capture_output=True, text=True,
        )
        if provider == "claude":
            self.assertIn(result.returncode, (0, 2))
            if result.returncode == 2:
                self.assertIn("HANDOFF.md", result.stderr)
                return "reminder"
            return result.stdout
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_startup(self):
        claude = self.hook("claude", "SessionStart")
        ag = self.hook("antigravity", "SessionStart")["injectSteps"][0]["systemMessage"]["systemMessage"]
        codex = self.hook("codex", "SessionStart")["hookSpecificOutput"]
        self.assertEqual(codex["hookEventName"], "SessionStart")
        self.assertEqual(ag, codex["additionalContext"])
        self.assertEqual(claude.strip(), ag.strip())
        for value in ("Keep this", "Dispatch", "Busy"):
            self.assertIn(value, ag)
        self.handoff.unlink()
        for provider in HOOKS:
            self.assertFalse(self.hook(provider, "SessionStart"))

    def test_remind_once(self):
        normal = {"terminationReason": "NO_TOOL_CALL"}
        self.assertEqual(self.hook("claude", "Stop"), "reminder")
        self.assertEqual(self.hook("antigravity", "Stop", **normal)["decision"], "continue")
        self.assertEqual(self.hook("codex", "Stop")["decision"], "block")
        for provider in HOOKS:
            active = "continuationActive" if provider == "antigravity" else "stop_hook_active"
            self.assertFalse(self.hook(provider, "Stop", **normal, **{active: True}))
        os.utime(self.tasks, (12, 12))
        for provider in HOOKS:
            self.assertFalse(self.hook(provider, "Stop", **normal))

    def test_snapshot_preserves_handoff_and_replaces_previous_snapshot(self):
        self.assertFalse(self.hook("antigravity", "Stop", terminationReason="ERROR", error="Quota"))
        first = self.handoff.read_text()
        self.assertIn("Quota", first)
        self.assertIn("**TASKS.md newer**: yes", first)
        self.assertFalse(self.hook("codex", "Interrupt"))
        second = self.handoff.read_text()
        self.assertTrue(second.startswith("Keep this\n"))
        self.assertEqual(second.count("auto-cutoff-snapshot"), 1)
        self.assertNotIn("Quota", second)
        for value in ("Interrupt", "Busy", "| worker |"):
            self.assertIn(value, second)
        self.assertFalse(self.hook("antigravity", "Stop", terminationReason="USER_CANCELED"))
        self.assertEqual(self.handoff.read_text(), second)

    def test_nested_worker_cannot_update_coordinator(self):
        worker = self.root / "worker"
        (worker / "lib").mkdir(parents=True)
        (worker / ".git").touch()
        self.assertFalse(self.hook("codex", "SessionStart", cwd=worker / "lib"))
        (worker / ".agents").symlink_to(self.state.parent)
        self.assertFalse(self.hook("codex", "Interrupt", cwd=worker / "lib"))
        self.assertEqual(self.handoff.read_text(), "Keep this\n")


if __name__ == "__main__":
    unittest.main()
