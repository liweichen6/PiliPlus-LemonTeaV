"""Serialize device runs across linked worktrees of one local clone."""
import argparse
from datetime import datetime
import fcntl
import hashlib
import json
import os
from pathlib import Path
import secrets
import subprocess
import sys
from tempfile import NamedTemporaryFile
from zoneinfo import ZoneInfo


def fingerprint(token):
    return hashlib.sha256(token.encode()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(required=True, dest="action")
    acquire = actions.add_parser("acquire", help="Save stdout privately for release")
    for field in ("harness", "task", "run"):
        acquire.add_argument(field)
    actions.add_parser("release", help="Supply the acquisition token on stdin")
    args = parser.parse_args()
    # Never wait for input while holding the guard.
    if args.action == "release":
        token = sys.stdin.readline().strip()
        if not token:
            raise SystemExit("Missing device lock token")

    common = Path(subprocess.check_output(
        ["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], text=True
    ).rstrip("\n")).resolve()
    if common.name != ".git" or not common.is_dir():
        raise SystemExit("Expected a normal main checkout with a .git directory")
    state = common.parent / ".agents" / "state"
    if state.resolve() != state:
        raise SystemExit("Refusing linked device state")
    state.mkdir(parents=True, exist_ok=True)
    lock = state / "DEVICE_LOCK"
    # Keep one stable guard inode. Serialize comparison and unlink with
    # publication so a repeated release cannot remove a successor's lock.
    with (state / "DEVICE_LOCK.guard").open("a") as guard:
        fcntl.flock(guard, fcntl.LOCK_EX)
        if args.action == "acquire":
            token = secrets.token_hex(32)
            record = dict(harness=args.harness, task=args.task, run=args.run,
                          started=datetime.now(ZoneInfo("America/New_York")).isoformat(),
                          fingerprint=fingerprint(token))
            with NamedTemporaryFile(mode="w", dir=state) as tmp:
                json.dump(record, tmp)
                tmp.flush()
                try:
                    os.link(tmp.name, lock)
                except FileExistsError:
                    raise SystemExit("Devices locked. Stop and notify the coordinator.")
            print(token)
        else:
            if lock.is_symlink() or not lock.is_file():
                raise SystemExit("Missing or invalid device lock")
            try:
                owner = json.loads(lock.read_text())["fingerprint"]
            except (ValueError, KeyError, TypeError):
                raise SystemExit("Unrecognized device lock. Notify the coordinator.")
            if owner != fingerprint(token):
                raise SystemExit("Device lock owner mismatch")
            lock.unlink()


if __name__ == "__main__":
    main()
