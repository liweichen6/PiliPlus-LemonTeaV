"""Real Git revisions with disposable check commands."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPT = Path(__file__).with_name("tv_checks.py").resolve()


class LocalChecksTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        self.env["PATH"] = str(self.root) + os.pathsep + self.env["PATH"]
        self.git("init")
        self.record = self.root / ".git/tv-checks.json"
        for name in ("tool/tv_patch.sh", "tool/privacy_check.sh", "tool/agents_sync.sh",
                     "flutter", "android/gradlew"):
            script = self.root / name
            script.parent.mkdir(exist_ok=True)
            script.write_text('#!/bin/sh\necho "$0 $@"\ntest "$FAIL" != "$0"\n')
            script.chmod(0o755)
        # Recent unittest versions return 5 on empty discovery.
        (self.root / "tool/test_agent_fixture.py").write_text(
            "from pathlib import Path\nimport unittest\nclass Check(unittest.TestCase):\n"
            "    def test_checkout(self):\n        self.assertTrue(Path('tool/tv_patch.sh').is_file())\n")
        self.git("add", ".")
        self.git("commit", "-m", "fixture")
        self.git("branch", "origin/main")
        self.base = self.git("rev-parse", "HEAD")

    def git(self, *args):
        return subprocess.check_output(
            ["git", "-c", "user.name=test", "-c", "user.email=test@example.org",
             "-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null", *args],
            cwd=self.root, env=self.env, text=True).strip()

    def call(self, *args, **env):
        return subprocess.run([sys.executable, SCRIPT, *args], cwd=self.root,
                              env={**self.env, **env}, text=True,
                              capture_output=True, timeout=15)

    def test_dirty_wrong_head_and_rewritten_commit(self):
        self.git("commit", "--allow-empty", "-m", "original")
        head = self.git("rev-parse", "HEAD")
        result = self.call("run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Ran 1 test", result.stderr)
        self.assertNotIn("gradlew", result.stdout)
        self.assertEqual(self.record.stat().st_mode & 0o777, 0o600)
        self.assertEqual(self.call("verify", self.base, head).returncode, 0)
        self.assertNotEqual(self.call("verify", self.base, self.base).returncode, 0)
        self.assertNotEqual(self.call("verify", self.base, head,
                                      FAIL="./tool/tv_patch.sh").returncode, 0)
        (self.root / "new").touch()
        self.assertNotEqual(self.call("verify", self.base, head).returncode, 0)
        (self.root / "new").unlink()
        self.git("commit", "--amend", "--allow-empty", "-m", "rewritten")
        self.assertNotEqual(self.call("verify", self.base, self.git("rev-parse", "HEAD")).returncode, 0)

    def test_required_kotlin_and_failed_rerun(self):
        (self.root / "pubspec.yaml").touch()
        self.git("add", ".")
        self.git("commit", "-m", "dependency")
        head = self.git("rev-parse", "HEAD")
        result = self.call("run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("gradlew :app:testDebugUnitTest", result.stdout)
        data = json.loads(self.record.read_text())
        del data["results"]["kotlin"]
        self.record.write_text(json.dumps(data))
        self.assertNotEqual(self.call("verify", self.base, head).returncode, 0)
        self.assertNotEqual(self.call("run", FAIL=str(self.root / "flutter")).returncode, 0)
        self.assertFalse(self.record.exists())
