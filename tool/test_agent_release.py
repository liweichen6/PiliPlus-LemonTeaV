"""Offline release rehearsal. Run only preparation, with gh stubbed out."""
import os
from pathlib import Path
import re
import subprocess
import tempfile
import textwrap
import unittest

WORKFLOWS = Path(__file__).resolve().parents[1] / ".github/workflows"
RELEASE = (WORKFLOWS / "tv-release.yml").read_text()


class ReleasePin(unittest.TestCase):
    def test_queued_release(self):
        prepare = RELEASE.split("\n  checks:")[0]
        ref, = re.findall(r"^ +ref: (.+)$", prepare, re.M)
        script = textwrap.dedent(prepare.split("id: version")[1].split("run: |\n")[1])
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            output = root / "outputs"
            env = {
                "PATH": os.environ["PATH"], "HOME": directory,
                "GITHUB_REF": "refs/heads/main", "GITHUB_OUTPUT": str(output),
                "GITHUB_REPOSITORY": "example/project",
            }

            def git(*args):
                return subprocess.check_output(
                    ["git", *args], cwd=root, text=True, env=env,
                ).strip()

            def prepare_version():
                return subprocess.run(
                    ["bash", "-ec", "gh() { return 1; }\n" + script],
                    cwd=root, env=env, text=True, capture_output=True,
                )

            git("init", "-q", "-b", "main")
            git("config", "user.email", "test@example.invalid")
            git("config", "user.name", "Test")
            def commit_version(version):
                (root / "pubspec.yaml").write_text(f"version: {version}+1\n")
                git("add", "pubspec.yaml")
                git("commit", "-qm", version)

            commit_version("1.0")
            env["GITHUB_SHA"] = git("rev-parse", "HEAD")
            git("checkout", "-qb", "topic")
            commit_version("2.0")
            git("checkout", "-q", "main")
            git("merge", "-q", "--no-ff", "-m", "Later change", "topic")

            # A merge reached main before the queued job began.
            mismatch = prepare_version()
            self.assertNotEqual(mismatch.returncode, 0)
            self.assertIn("does not match the dispatch commit", mismatch.stdout)
            self.assertFalse(output.exists())
            sha = env["GITHUB_SHA"]
            git("checkout", "-q", "--detach", ref.replace("${{ github.sha }}", sha))
            result = prepare_version()
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(output.read_text().splitlines(), [
                f"commit_sha={sha}", "release_tag=v1.0-fork.1", "release_version=1.0-fork.1",
            ])

    def test_dispatch_sha_consumers(self):
        self.assertIn("commit_sha: ${{ steps.version.outputs.commit_sha }}", RELEASE)
        checks, rest = RELEASE.split("\n  checks:")[1].split("\n  android:")
        android, publish = rest.split("\n  release:")
        for job in (checks, android):
            self.assertIn("ref: ${{ needs.prepare.outputs.commit_sha }}", job)
        checks_workflow = (WORKFLOWS / "tv-checks.yml").read_text()
        self.assertEqual(checks_workflow.count("ref: ${{ inputs.ref }}"), 2)
        self.assertEqual(publish.count("COMMIT_SHA: ${{ needs.prepare.outputs.commit_sha }}"), 2)
        self.assertEqual(publish.count('sha="$COMMIT_SHA"'), 2)
        self.assertIn('--target "$COMMIT_SHA"', publish)
