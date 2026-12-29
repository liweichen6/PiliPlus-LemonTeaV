"""Run local TV checks and compare their private record with a live PR."""
import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from zoneinfo import ZoneInfo


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def snapshot(base, head):
    if git("status", "--porcelain", "--untracked-files=all", "--ignore-submodules=none"):
        raise ValueError("dirty worktree")
    if git("rev-parse", "HEAD") != head:
        raise ValueError("wrong PR head")
    ancestor = git("merge-base", "--all", base, head)
    if len(ancestor.splitlines()) != 1:
        raise ValueError("ambiguous merge base")
    kotlin = bool(git("diff", "--name-only", "--no-renames", ancestor, head,
                      "--", "android/", "pubspec.yaml"))
    subprocess.run(["./tool/tv_patch.sh", "status"], check=True)
    return dict(head=head, tree=git("rev-parse", "HEAD^{tree}"),
                ancestor=ancestor, kotlin=kotlin, patches="applied")


def commands(kotlin):
    checks = {
        "sync": ["./tool/agents_sync.sh", "--check"],
        "hooks": ["python3", "-B", "-m", "unittest", "discover", "-s", "tool",
                  "-p", "test_agent_*.py"],
        "privacy": ["./tool/privacy_check.sh", "--worktree"],
        "range": ["./tool/privacy_check.sh", "--range", "origin/main"],
        "analyze": ["flutter", "analyze", "--no-pub", "--no-fatal-infos", "lib", "test"],
        "dart": ["bash", "-ec", """flutter test --no-pub $(find test -name '*_test.dart' \
            ! -path test/utils/accounts/deleted_account_test.dart \
            ! -path test/utils/dlna_utils_test.dart | sort)"""],
    }
    if kotlin:
        checks["kotlin"] = ["./gradlew", ":app:testDebugUnitTest", "-x",
                            "compileFlutterBuildDebug"]
    return checks


def run(path):
    path.unlink(missing_ok=True)
    head = git("rev-parse", "HEAD")
    state = snapshot("origin/main", head)
    results = {}
    for name, command in commands(state["kotlin"]).items():
        print(f"Running {name}", flush=True)
        subprocess.run(command, check=True, cwd="android" if name == "kotlin" else ".")
        results[name] = "passed"
    if snapshot("origin/main", head) != state:
        raise ValueError("worktree changed during checks")
    now = datetime.now(timezone.utc)
    record = dict(state, results=results, utc=now.isoformat(),
                  eastern=now.astimezone(ZoneInfo("America/New_York")).isoformat())
    with tempfile.NamedTemporaryFile("w", dir=path.parent, delete=False) as out:
        json.dump(record, out)
    Path(out.name).replace(path)
    print(json.dumps(record))


def verify(path, base, head):
    state = snapshot(base, head)
    expected = dict(state, results=dict.fromkeys(commands(state["kotlin"]), "passed"))
    record = json.loads(path.read_text())
    if not isinstance(record, dict) or not {"utc", "eastern"} <= record.keys():
        raise ValueError("missing check time")
    completed = datetime.fromisoformat(record["utc"])
    if (completed.tzinfo != timezone.utc or
            completed.astimezone(ZoneInfo("America/New_York")).isoformat() != record["eastern"]
            or any(record.get(k) != v for k, v in expected.items())):
        raise ValueError("stale or incomplete check record")
    print(json.dumps(record))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_subparsers(dest="action", required=True)
    modes.add_parser("run")
    check = modes.add_parser("verify")
    check.add_argument("base", help="live PR base commit")
    check.add_argument("head", help="live PR head commit")
    args = parser.parse_args()
    if git("rev-parse", "--show-prefix"):
        raise ValueError("run from worktree root")
    path = Path(git("rev-parse", "--git-path", "tv-checks.json"))
    if args.action == "run":
        run(path)
    else:
        verify(path, args.base, args.head)


if __name__ == "__main__":
    try:
        main()
    except (TypeError, ValueError, OSError, subprocess.CalledProcessError) as exc:
        sys.exit(f"Local verification failed: {exc}")
