"""Exercise the real CLI only in disposable repositories."""
import concurrent.futures
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import threading
import unittest


SCRIPT = Path(__file__).resolve().with_name("tv_device_lock.py")


class DeviceLockTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.linked = self.root / "linked"
        self.lock = self.root / ".agents/state/DEVICE_LOCK"
        # Git hooks can export the calling repository's index and common dir.
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}

        def git(*args):
            subprocess.run(["git", "-c", "user.name=test", "-c", "user.email=test@example.org",
                            "-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null", *args],
                           cwd=self.root, env=self.env, check=True, capture_output=True)

        git("init")
        git("commit", "--allow-empty", "-m", "fixture")
        git("worktree", "add", "--detach", str(self.linked))

    def call(self, cwd, *args, token=""):
        return subprocess.run([sys.executable, SCRIPT, *args], cwd=cwd, env=self.env,
                              text=True, input=token, capture_output=True, timeout=10)

    def test_contenders_and_owner_only_release(self):
        start = threading.Barrier(2)

        def contend(pair):
            start.wait(timeout=5)
            return self.call(pair[0], "acquire", pair[1], "M30.5", "fixture")

        contenders = [(self.root, "codex"), (self.linked, "claude")]
        with concurrent.futures.ThreadPoolExecutor(2) as pool:
            results = list(pool.map(contend, contenders))
        self.assertEqual(sorted(r.returncode for r in results), [0, 1])
        winner = next(i for i, r in enumerate(results) if not r.returncode)
        self.assertIn("Devices locked", results[1 - winner].stderr)
        self.assertFalse(results[1 - winner].stdout)
        token = results[winner].stdout.strip()
        self.assertEqual(len(token), 64)
        record = self.lock.read_text()
        self.assertNotIn(token, record)
        self.assertEqual(json.loads(record)["harness"], contenders[winner][1])
        self.assertEqual(json.loads(record)["fingerprint"], hashlib.sha256(token.encode()).hexdigest())
        for bad in ("", "a" * 64):
            self.assertNotEqual(self.call(self.linked, "release", token=bad).returncode, 0)
            self.assertEqual(self.lock.read_text(), record)
        self.assertEqual(self.call(self.linked, "release", token=token).returncode, 0)
        self.assertFalse(self.lock.exists())
        successor = self.call(self.root, "acquire", "agy", "next", "fixture")
        self.assertEqual(successor.returncode, 0)
        self.assertNotEqual(self.call(self.root, "release", token=token).returncode, 0)
        self.assertEqual(self.call(self.root, "release", token=successor.stdout).returncode, 0)

    def test_existing_legacy_or_incomplete_lock_survives(self):
        self.lock.parent.mkdir(parents=True)
        for old in ("Busy", "", "{}"):
            self.lock.write_text(old)
            result = self.call(self.linked, "acquire", "agy", "test", "fixture")
            self.assertIn("Devices locked", result.stderr)
            self.assertNotEqual(self.call(self.root, "release", token="wrong").returncode, 0)
            self.assertEqual(self.lock.read_text(), old)
