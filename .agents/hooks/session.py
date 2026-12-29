"""Shared coordinator state. Only the event and response formats vary by host."""
from datetime import datetime
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import NamedTemporaryFile
from zoneinfo import ZoneInfo


ROOT = Path(__file__).resolve().parents[2]
MARKER = "<!-- auto-cutoff-snapshot -->"
REMINDER = (
    ".agents/state/TASKS.md changed after HANDOFF.md. Update HANDOFF.md "
    "with what just happened, TV state, blockers and the exact next step "
    "before ending the turn."
)


def project(provider, data):
    if provider == "claude":
        return Path(os.environ.get("CLAUDE_PROJECT_DIR") or ROOT)
    if provider == "antigravity":
        paths = data.get("workspacePaths")
        if isinstance(paths, list) and paths and isinstance(paths[0], str):
            if Path(paths[0]).is_dir():
                return Path(paths[0])
    if provider == "codex" and data.get("cwd"):
        # A nested linked worktree has a .git file. Never walk through it
        # to the coordinator's state, even when launched in a subdirectory.
        cwd = Path(data["cwd"]).resolve()
        return next((p for p in (cwd, *cwd.parents) if (p / ".git").exists()), cwd)
    return ROOT


def read(path):
    return path.read_text(encoding="utf-8", errors="replace")


def startup(provider, handoff, tasks, lock):
    parts = [
        "Live handoff from .agents/state/HANDOFF.md (run AGENTS.md's Session Boot for the rest):\n"
        + read(handoff)
    ]
    if tasks.is_file():
        parts.append("Current .agents/state/TASKS.md:\n" + read(tasks))
    if lock.is_file():
        parts.append("The devices are locked (.agents/state/DEVICE_LOCK):\n" + read(lock))
    message = "\n---\n".join(parts)
    if provider == "antigravity":
        return {"injectSteps": [{"systemMessage": {"systemMessage": message}}]}
    if provider == "codex":
        return {"hookSpecificOutput": {
            "hookEventName": "SessionStart", "additionalContext": message,
        }}
    print(message)


def git(root, *args):
    try:
        return subprocess.check_output(
            ["git", "-C", root, *args], text=True, timeout=0.5, stderr=subprocess.DEVNULL
        ).strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def snapshot(root, handoff, tasks, lock, reason, error, stale):
    # Only the main checkout owns the live handoff. Never write through a
    # worker's linked state directory or replace a symlink.
    if handoff.resolve() != handoff.absolute() or git(root, "branch", "--show-current") != "main":
        return
    existing = read(handoff)
    base = existing.split(MARKER, 1)[0].rstrip()
    head = git(root, "rev-parse", "--short", "HEAD") or "unknown"
    now = datetime.now(ZoneInfo("America/New_York")).strftime("%Y-%m-%d %H:%M:%S %Z")
    rows = [line for line in read(tasks).splitlines() if line.startswith("|")]
    owner = read(lock).strip() if lock.is_file() else ""
    lines = [
        base, "", MARKER,
        f"## Auto Cutoff Snapshot ({now})",
        f"- **Termination reason**: `{reason}`",
    ]
    if error:
        lines.append("- **Error**: " + str(error)[:160].replace("\n", " ").strip())
    lines.extend([
        f"- **Git**: `main` @ `{head}`",
        f"- **DEVICE_LOCK**: {owner or 'none'}",
        f"- **TASKS.md newer**: {'yes' if stale else 'no'}",
        "", *rows,
    ])
    # A cutoff during the write must leave the previous handoff readable.
    with NamedTemporaryFile(mode="w", encoding="utf-8", dir=handoff.parent, delete=False) as tmp:
        try:
            tmp.write("\n".join(lines) + "\n")
            tmp.close()
            if read(handoff) == existing:
                os.replace(tmp.name, handoff)
        finally:
            Path(tmp.name).unlink(missing_ok=True)


def run(provider, event, data):
    root = project(provider, data)
    state = root / ".agents" / "state"
    handoff, tasks, lock = (state / name for name in ("HANDOFF.md", "TASKS.md", "DEVICE_LOCK"))
    if not handoff.is_file():
        return
    if event == "SessionStart":
        return startup(provider, handoff, tasks, lock)
    if not tasks.is_file():
        return

    stale = tasks.stat().st_mtime - handoff.stat().st_mtime > 2
    if provider == "antigravity":
        reason = data.get("terminationReason")
        if reason != "NO_TOOL_CALL":
            if reason and reason != "USER_CANCELED":
                snapshot(root, handoff, tasks, lock, reason, data.get("error"), stale)
            return
        if stale and not data.get("continuationActive"):
            return {"decision": "continue", "reason": REMINDER}
    elif provider == "codex" and event == "Interrupt":
        snapshot(root, handoff, tasks, lock, "Interrupt", None, stale)
    elif event == "Stop" and stale and not data.get("stop_hook_active"):
        if provider == "codex":
            return {"decision": "block", "reason": REMINDER}
        print(REMINDER, file=sys.stderr)
        sys.exit(2)


if __name__ == "__main__":
    provider = sys.argv[1]
    try:
        data = json.loads(sys.stdin.read() or "{}")
        if not isinstance(data, dict):
            data = {}
        event = data.get("hook_event_name") if provider == "codex" else sys.argv[2]
        result = run(provider, event, data)
    except (OSError, ValueError) as exc:
        result = None
        if provider == "codex":
            result = {"systemMessage": f"Could not process the project handoff ({type(exc).__name__}). Check .agents/state manually."}
        else:
            print("Could not process the project handoff.", file=sys.stderr)
    if provider != "claude":
        print(json.dumps(result or {}))
