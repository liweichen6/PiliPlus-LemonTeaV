#!/usr/bin/env bash
# Antigravity Stop hook for PiliPlus-LemonTeaV.
# - On error/quota cutoffs, writes (or replaces) a zero-token snapshot in HANDOFF.md.
# - On normal stops (NO_TOOL_CALL), reminds once if TASKS.md is > 2.0 s newer than HANDOFF.md.
set -u

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "${script_dir}/../.." && pwd)"

exec python3 -c '
from datetime import datetime
import json
import os
import subprocess
import sys
from zoneinfo import ZoneInfo

REPO_ROOT = sys.argv[1]
MARKER = "<!-- auto-cutoff-snapshot -->"


def emit(obj):
    sys.stdout.write(json.dumps(obj) + "\n")


def git_out(root, *args):
    try:
        proc = subprocess.run(
            ["git", "-C", root, *args],
            capture_output=True,
            text=True,
            timeout=3,
        )
        if proc.returncode == 0:
            return proc.stdout.strip()
    except Exception:
        pass
    return ""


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
    tasks = os.path.join(state, "TASKS.md")
    if not (os.path.isfile(handoff) and os.path.isfile(tasks)):
        emit({})
        return

    stale_handoff = (os.path.getmtime(tasks) - os.path.getmtime(handoff)) > 2.0
    termination_reason = str(data.get("terminationReason") or "")
    continuation_active = bool(data.get("continuationActive", False))

    if termination_reason and termination_reason not in ("NO_TOOL_CALL", "USER_CANCELED"):
        ts = datetime.now(ZoneInfo("America/New_York")).strftime("%Y-%m-%d %H:%M:%S %Z")
        err_val = data.get("error")
        err_text = str(err_val)[:160].replace("\n", " ").strip() if err_val else ""

        branch = git_out(root, "branch", "--show-current") or "detached"
        head = git_out(root, "rev-parse", "--short", "HEAD") or "unknown"

        lock_path = os.path.join(state, "DEVICE_LOCK")
        lock_text = "none"
        if os.path.isfile(lock_path):
            with open(lock_path, "r", encoding="utf-8", errors="replace") as f:
                content = f.read().strip()
                if content:
                    lock_text = content

        with open(tasks, "r", encoding="utf-8", errors="replace") as f:
            table_lines = [ln for ln in f.read().splitlines() if ln.startswith("|")]
        table_block = "\n".join(table_lines) if table_lines else "(empty)"

        lines = [
            MARKER,
            f"## Auto Cutoff Snapshot ({ts})",
            f"- **Termination reason**: `{termination_reason}`",
        ]
        if err_text:
            lines.append(f"- **Error**: {err_text}")
        newer_label = "yes" if stale_handoff else "no"
        lines.extend([
            f"- **Git**: `{branch}` @ `{head}`",
            f"- **DEVICE_LOCK**: {lock_text}",
            f"- **TASKS.md newer**: {newer_label}",
            "",
            table_block,
        ])
        snapshot = "\n".join(lines)

        with open(handoff, "r", encoding="utf-8", errors="replace") as f:
            existing = f.read()
        base = existing.split(MARKER, 1)[0].rstrip()
        updated = f"{base}\n\n{snapshot}\n" if base else f"{snapshot}\n"
        with open(handoff, "w", encoding="utf-8") as f:
            f.write(updated)

        emit({})
        return

    if termination_reason == "NO_TOOL_CALL" and not continuation_active and stale_handoff:
        emit({
            "decision": "continue",
            "reason": ".agents/state/TASKS.md changed after HANDOFF.md: update HANDOFF.md (what just happened, TV state, blockers, the exact next step) before ending the turn.",
        })
        return

    emit({})


try:
    main()
except Exception:
    emit({})
' "${repo_root}"
exit 0
