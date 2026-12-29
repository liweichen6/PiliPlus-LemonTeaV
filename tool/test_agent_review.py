"""Exercise the coordinator's documented review packet in a disposable repo."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class ReviewPacket(unittest.TestCase):
    def test_reviewer_role(self):
        source = (ROOT / ".agents/agents/tv-reviewer/agent.md").read_text()
        header, body = source.split("\n---\n", 1)
        self.assertIn("subagent: true", header)
        claude = (ROOT / ".claude/agents/tv-reviewer.md").read_text()
        options, instructions = claude.split("\n---\n", 1)
        self.assertEqual([s for s in options.splitlines() if s.startswith("tools:")],
                         ["tools: Read"])
        self.assertEqual(instructions, body)
        self.assertTrue((ROOT / ".codex/agents/tv-reviewer.toml").is_file())

    def test_packet_after_target_moves(self):
        notes = (ROOT / "docs/tv/DEV_NOTES.md").read_text()
        script = notes.split("# Review packet revisions and diff\n", 1)[1].split("```", 1)[0]
        with tempfile.TemporaryDirectory() as folder:
            def git(*args):
                return subprocess.check_output(["git", *args], cwd=folder, text=True).strip()

            def commit(name):
                (Path(folder) / name).write_text(name + "\n")
                git("add", name)
                git("commit", "-qm", name)
                return git("rev-parse", "HEAD")

            def packet(base, head):
                return subprocess.run(["bash", "-c", script], cwd=folder,
                                      env=dict(os.environ, base=base, head=head),
                                      capture_output=True, text=True)

            git("init", "-q")
            git("config", "user.name", "Test")
            git("config", "user.email", "test@example.invalid")
            git("config", "commit.gpgSign", "false")
            ancestor = commit("shared")
            head = commit("reviewed")
            git("checkout", "-q", "--detach", ancestor)
            base = commit("unrelated")
            (Path(folder) / "shared").write_text("dirty")
            result = packet(base, head)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue(result.stdout.startswith(
                f"Base tip {base}\nMerge base {ancestor}\nHead {head}\n"))
            self.assertIn("+reviewed", result.stdout)
            self.assertNotIn("unrelated", result.stdout)
            self.assertNotIn("dirty", result.stdout)
            self.assertNotEqual(packet(base, "0" * 40).returncode, 0)
