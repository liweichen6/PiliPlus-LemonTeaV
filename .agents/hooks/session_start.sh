#!/usr/bin/env bash
# Antigravity SessionStart hook for PiliPlus-LemonTeaV.
# Injects .agents/state/HANDOFF.md, TASKS.md, and DEVICE_LOCK when present.
set -u

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "${script_dir}/../.." && pwd)"

exec python3 -c '
import json
import os
import sys

REPO_ROOT = sys.argv[1]


def emit(obj):
    sys.stdout.write(json.dumps(obj) + "\n")


def main():
    raw = sys.stdin.read()
    data = {}
    if raw.strip():
        try:
            parsed = json.loads(raw)
            if isinstance(parsed, dict):
                data = parsed
        except Exception:
            data = {}

    root = REPO_ROOT
    ws = data.get("workspacePaths")
    if isinstance(ws, list) and ws and isinstance(ws[0], str) and os.path.isdir(ws[0]):
        root = ws[0]

    state = os.path.join(root, ".agents", "state")
    handoff = os.path.join(state, "HANDOFF.md")
    if not os.path.isfile(handoff):
        emit({})
        return

    with open(handoff, "r", encoding="utf-8", errors="replace") as f:
        parts = [
            "Live handoff from .agents/state/HANDOFF.md (run AGENTS.md'\''s Session Boot for the rest):\n"
            + f.read()
        ]

    tasks = os.path.join(state, "TASKS.md")
    if os.path.isfile(tasks):
        with open(tasks, "r", encoding="utf-8", errors="replace") as f:
            parts.append("\n---\nCurrent .agents/state/TASKS.md:\n" + f.read())

    lock = os.path.join(state, "DEVICE_LOCK")
    if os.path.isfile(lock):
        with open(lock, "r", encoding="utf-8", errors="replace") as f:
            parts.append("\n---\nThe devices are locked (.agents/state/DEVICE_LOCK):\n" + f.read())

    msg = "\n".join(parts)
    emit({"injectSteps": [{"systemMessage": {"systemMessage": msg}}]})


try:
    main()
except Exception:
    emit({})
' "${repo_root}"
exit 0
