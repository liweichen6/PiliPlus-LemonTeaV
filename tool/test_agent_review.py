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

    def test_required_review_scope(self):
        rules = (ROOT / "AGENTS.md").read_text().split("3. **Push,", 1)[1].split("\n4. ", 1)[0]
        coordinator = (ROOT / ".agents/agents/coordinator/agent.md").read_text()
        for text in (rules, coordinator):
            self.assertIn("playback, concurrency, privacy, hooks, CI or releases", text)
            self.assertIn("advisory elsewhere", text)
            self.assertIn("Missing, incomplete or stale required review", text)
            self.assertIn("High", text)
            self.assertIn("Medium", text)
            self.assertIn("Low", text)
            self.assertIn("REVIEWS.md", text)
            self.assertIn("two substantive review rounds", text.lower().replace("round 2", "two substantive review rounds"))
        self.assertIn("--match-head-commit <verified-head-sha>", coordinator)

    def test_reviewer_severity_definitions(self):
        body = (ROOT / ".agents/agents/tv-reviewer/agent.md").read_text()
        for level in ("- `high`:", "- `medium`:", "- `low`:"):
            self.assertIn(level, body)
        self.assertIn("non-blocking", body)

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

            check = notes.split("# Check reviewed revisions\n", 1)[1].split("```", 1)[0]
            ids = dict(base=base, head=head, reviewed_base=base,
                       reviewed_ancestor=ancestor, reviewed_head=head)

            def verify(values):
                return subprocess.run(["bash", "-c", check], cwd=folder,
                                      env=values, capture_output=True).returncode

            self.assertEqual(verify(ids), 0)
            for key in ids:
                with self.subTest(key=key):
                    missing = ids.copy()
                    del missing[key]
                    self.assertNotEqual(verify(missing), 0)
                    stale = dict(ids, **{key: head if ids[key] != head else base})
                    self.assertNotEqual(verify(stale), 0)
