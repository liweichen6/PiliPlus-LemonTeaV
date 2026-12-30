"""Shared coordinator state. Only the event and response formats vary by host."""
from datetime import datetime
import json
import os
from pathlib import Path
import subprocess
import sys
from zoneinfo import ZoneInfo


ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "tool"))
from tv_checkpoint import END, MARKER, atomic, checkpoint, without_snapshot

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
    return startup_message(provider, "\n---\n".join(parts))


def startup_message(provider, message):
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
    existing = read(handoff)
    base = without_snapshot(existing).rstrip()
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
        "", *rows, END,
    ])
    # A cutoff during the write must leave the previous handoff readable.
    if read(handoff) == existing:
        atomic(handoff, "\n".join(lines) + "\n")


def run(provider, event, data):
    root = project(provider, data)
    state = root / ".agents" / "state"
    # Recover a split publication before reading either file or taking
    # a cutoff snapshot. Workers never publish the coordinator's views.
    if state.is_dir() and (root / ".git").is_dir():
        branch = git(root, "branch", "--show-current")
        if not branch and event == "SessionStart":
            return startup_message(provider, "Could not verify the current branch. "
                                   "Retry startup on main to recover the checkpoint before reading state.")
        if branch == "main":
            with checkpoint(state):
                return handle(provider, event, data, root, state, True)
    return handle(provider, event, data, root, state, False)


def handle(provider, event, data, root, state, coordinator):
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
            if coordinator and reason and reason != "USER_CANCELED":
                snapshot(root, handoff, tasks, lock, reason, data.get("error"), stale)
            return
        if stale and not data.get("continuationActive"):
            return {"decision": "continue", "reason": REMINDER}
    elif provider == "codex" and event == "Interrupt":
        if coordinator:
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
    except (OSError, ValueError, TypeError, IndexError, KeyError) as exc:
        result = None
        if provider == "codex":
            result = {"systemMessage": f"Could not process the project handoff ({type(exc).__name__}). Check .agents/state manually."}
        else:
            print("Could not process the project handoff.", file=sys.stderr)
    if provider != "claude":
        print(json.dumps(result or {}))
