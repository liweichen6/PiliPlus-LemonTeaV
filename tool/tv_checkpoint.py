"""Update the coordinator's private board and handoff from one checkpoint."""
import argparse
from contextlib import contextmanager
from datetime import datetime
import fcntl
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
from tempfile import NamedTemporaryFile
from zoneinfo import ZoneInfo


MARKER = "<!-- auto-cutoff-snapshot -->"
END = "<!-- end-cutoff-snapshot -->"
HISTORY = "## Historical cutoff evidence (not current state)"
SEPARATOR = re.compile(r"\s*\|(?:\s*:?-+:?\s*\|)+\s*")
NOTE_LINE = re.compile(r"^- Note:(?: |$)")
BOARD_HEADER = ("", "Task", "Agent / session", "Harness", "Branch", "Worktree", "PR",
                "State", "Updated (ET)", "")
FILES = ("TASKS.md", "HANDOFF.md")
RECORD = "checkpoint.json"


def without_snapshot(text):
    before, found, after = text.partition(MARKER)
    if not found and END not in text:
        return text
    if MARKER in after or END in before or after.count(END) > 1:
        raise ValueError("Check ambiguous cutoff snapshot markers manually")
    if END not in after:
        # Legacy snapshots lack an end marker. Even a contiguous table
        # may be later evidence, so retain everything as history.
        return before + HISTORY + after
    _, end, tail = after.partition("\n" + END + "\n")
    if not end or (before and not before.endswith("\n")) or not after.startswith("\n"):
        raise ValueError("Check cutoff snapshot marker lines manually")
    # The hook adds one newline. Preserve a line boundary before later notes.
    if not tail or before.endswith("\n\n"):
        before = before[:-1]
    return before + tail


def atomic(path, text):
    with NamedTemporaryFile("w", encoding="utf-8", dir=path.parent, delete=False) as tmp:
        try:
            tmp.write(text)
            tmp.close()
            Path(tmp.name).replace(path)
        finally:
            Path(tmp.name).unlink(missing_ok=True)


def current(state):
    return [(state / name).read_text(encoding="utf-8") if (state / name).exists() else None
            for name in FILES]


def digest(text):
    return hashlib.sha256(text.encode()).hexdigest() if text is not None else None


def publish(state, record):
    rows = "".join(record["rows"])
    views = [prefix + rows + suffix for prefix, suffix in record["views"]]
    old = current(state)
    for i, text in enumerate(old):
        if text != views[i] and digest(text) != record["previous"][i]:
            raise ValueError("Manual edits during recovery. Compare both files with checkpoint.json")
    for name, text in zip(FILES, views):
        atomic(state / name, text)
    del record["previous"]
    atomic(state / RECORD, json.dumps(record, ensure_ascii=False))


@contextmanager
def checkpoint(state):
    if state.resolve() != state or any((state / name).is_symlink()
                                       for name in (*FILES, RECORD, "checkpoint.guard")):
        raise ValueError("Refusing linked checkpoint state")
    with (state / "checkpoint.guard").open("a") as guard:
        fcntl.flock(guard, fcntl.LOCK_EX)
        path = state / RECORD
        if path.exists():
            record = json.loads(path.read_text(encoding="utf-8"))
            if "previous" in record:
                publish(state, record)
        yield


def key(value):
    return value.strip().strip("`")


def task_id(line):
    cells = line.rstrip().split("|")
    if len(cells) != 10 or cells[0] or cells[-1] or not key(cells[1]):
        raise ValueError("Expected an eight-column row with a task ID")
    return key(cells[1])


def task_rows(lines, start):
    rows = {}
    end = start
    while end < len(lines):
        candidate = end
        while candidate < len(lines) and not lines[candidate].strip():
            candidate += 1
        if candidate == len(lines) or not lines[candidate].lstrip().startswith("|"):
            break
        # A table with its own separator belongs to the surrounding evidence.
        if candidate + 1 < len(lines) and SEPARATOR.fullmatch(lines[candidate+1]):
            break
        if candidate != end:
            raise ValueError("Reconcile headerless rows after a blank line before updating")
        task = task_id(lines[end])
        if task in rows:
            raise ValueError("Duplicate task ID")
        rows[task] = lines[end].rstrip("\n") + "\n"
        end += 1
    return end, rows


def board(text):
    lines = text.splitlines(keepends=True)
    headers = [i for i, line in enumerate(lines[:-1])
               if tuple(cell.strip() for cell in line.split("|")) == BOARD_HEADER
               and lines[i+1].count("|") == 9 and SEPARATOR.fullmatch(lines[i+1])]
    if len(headers) != 1:
        raise ValueError("Expected one eight-column task board with the documented header and separator")
    start = headers[0] + 2
    end, rows = task_rows(lines, start)
    return ("".join(lines[:start]).rstrip("\n") + "\n", "".join(lines[end:])), rows


def nonneg_int(value):
    try:
        parsed = int(value)
    except ValueError as exc:
        raise argparse.ArgumentTypeError("Expected a non-negative integer") from exc
    if parsed < 0:
        raise argparse.ArgumentTypeError("Expected a non-negative integer")
    return parsed


def handoff(text, now, args, active):
    live, heading, history = without_snapshot(text).partition(HISTORY)
    lines = live.splitlines(keepends=True)
    stamps = [i for i, line in enumerate(lines) if line.startswith("Updated ")]
    if len(stamps) != 1:
        raise ValueError("Expected one Updated line")
    start = stamps[0] + 1
    prefix = "".join(lines[:start-1]) + f"Updated {now}\n\n"
    while start < len(lines) and not lines[start].strip():
        start += 1
    start, rows = task_rows(lines, start)
    if rows.keys() != active.keys():
        raise ValueError("Task IDs differ. Reconcile the board and handoff")
    suffix = "\n" + "".join(lines[start:]).lstrip("\n")
    for label, value in (("Next step", args.next), ("Devices", args.devices)):
        if not value:
            continue
        # Older handoffs omitted the colon only on the Next step line.
        delimiter = r"(?::(?= |$)| )" if label == "Next step" else r":(?= |$)"
        pattern = rf"(?m)^- \*\*{label}\*\*{delimiter}.*$"
        if len(re.findall(pattern, suffix)) > 1:
            raise ValueError(f"Multiple {label} lines")
        line = f"- **{label}**: {value}"
        suffix, count = re.subn(pattern, lambda _: line, suffix)
        if not count:
            suffix = suffix.rstrip() + "\n" + line + "\n"
    clear_notes = getattr(args, "clear_notes", False)
    keep_notes = getattr(args, "keep_notes", None)
    if clear_notes:
        suffix = "".join(line for line in suffix.splitlines(keepends=True) if not NOTE_LINE.match(line))
    if args.note:
        suffix = suffix.rstrip() + "\n- Note: " + args.note + "\n"
    if keep_notes is not None:
        note_lines = suffix.splitlines(keepends=True)
        indices = [i for i, line in enumerate(note_lines) if NOTE_LINE.match(line)]
        if keep_notes == 0:
            drop = set(indices)
        elif len(indices) > keep_notes:
            drop = set(indices[:-keep_notes])
        else:
            drop = set()
        if drop:
            suffix = "".join(line for i, line in enumerate(note_lines) if i not in drop)
    if suffix and not suffix.endswith("\n"):
        suffix += "\n"
    return prefix, suffix + heading + history


def update(state, args):
    now = datetime.now(ZoneInfo("America/New_York")).strftime("%Y-%m-%d %H:%M %Z")
    old = current(state)
    tasks, summary = old
    if tasks is None or summary is None:
        raise ValueError("Expected an existing board and handoff")
    table, rows = board(tasks)
    summary_view = handoff(summary, now, args, rows)
    if args.row:
        task = key(args.row[0])
        if not task or any("|" in cell or not cell.strip() for cell in args.row):
            raise ValueError("Provide seven nonempty cells without pipes")
        rows[task] = "| " + " | ".join([*args.row, now]) + " |\n"
    if args.remove:
        del rows[key(args.remove)]
    record = dict(rows=list(rows.values()), views=[table, summary_view],
                  previous=list(map(digest, old)))
    atomic(state / RECORD, json.dumps(record, ensure_ascii=False))
    publish(state, record)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_subparsers(dest="mode", required=True)
    modes.add_parser("recover")
    edit = modes.add_parser("update")
    action = edit.add_mutually_exclusive_group()
    action.add_argument("--row", nargs=7, metavar=("TASK", "AGENT", "HARNESS", "BRANCH",
                                                  "WORKTREE", "PR", "STATE"))
    action.add_argument("--remove")
    edit.add_argument("--devices")
    edit.add_argument("--next")
    edit.add_argument("--note")
    notes = edit.add_mutually_exclusive_group()
    notes.add_argument("--clear-notes", action="store_true")
    notes.add_argument("--keep-notes", type=nonneg_int, metavar="N")
    args = parser.parse_args()
    if args.mode == "update" and args.keep_notes == 0 and args.note:
        parser.error("Cannot combine --keep-notes 0 with --note; use --clear-notes --note")
    root = Path.cwd()
    if not (root / ".git").is_dir() or subprocess.check_output(
            ["git", "branch", "--show-current"], text=True).strip() != "main":
        parser.error("Run from the coordinator checkout on main")
    if any(len(x.splitlines()) != 1 or x != x.strip()
           or any(marker in x for marker in (MARKER, END, HISTORY)) for x in sys.argv[2:]):
        parser.error("Use single-line values without whitespace at either end or snapshot markers")
    state = root / ".agents" / "state"
    with checkpoint(state):
        if args.mode == "update":
            update(state, args)


if __name__ == "__main__":
    try:
        main()
    except (IndexError, KeyError, TypeError, ValueError, OSError, subprocess.CalledProcessError) as exc:
        sys.exit(f"Checkpoint failed: {exc}")
