#!/usr/bin/env bash
# Render Claude and Codex roles from Antigravity's shared agent.md sources.
# Run with --check in CI to report drift without writing anything.
set -euo pipefail
cd "$(dirname "$0")/.."

exec python3 - "$@" <<'PY'
import argparse
import json
from pathlib import Path
import sys

parser = argparse.ArgumentParser(prog="tool/agents_sync.sh")
parser.add_argument("--check", action="store_true")
check = parser.parse_args().check
sources = Path(".agents/agents")
claude = Path(".claude/agents")
codex = Path(".codex/agents")
expected = set()
errors = []


def quote(value):
    # JSON escapes are valid in TOML basic strings. Keep non-BMP characters
    # intact rather than emitting JSON surrogate pairs. TOML also forbids DEL.
    return json.dumps(value, ensure_ascii=False).replace("\x7f", "\\u007f")


def output(path, content):
    expected.add(path)
    if check:
        if not path.is_file() or path.read_bytes() != content.encode("utf-8"):
            errors.append(f"{path} is missing or stale. Run ./tool/agents_sync.sh")
    else:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")


for source in sorted(sources.glob("*/agent.md")):
    name = source.parent.name
    front, separator, body = source.read_text(encoding="utf-8").partition("\n---\n")
    descriptions = [s for s in front.splitlines() if s.startswith("description: ")]
    if not front.startswith("---\n") or not separator or len(descriptions) != 1 or not body.strip():
        sys.exit(f"{source} needs frontmatter with one description line and a role body")
    description = descriptions[0].split(": ", 1)[1]
    header = ["---", f"name: {name}", descriptions[0]]
    options = source.with_name("claude.yml")
    if options.is_file():
        header.extend(s for s in options.read_text(encoding="utf-8").splitlines() if s.strip())
    output(claude / f"{name}.md", "\n".join(header) + "\n---\n" + body)

    # Escape each line separately so literal backslash-n remains literal.
    instructions = "\n".join(quote(line)[1:-1] for line in body.split("\n"))
    output(codex / f"{name}.toml",
           f"name = {quote(name)}\ndescription = {quote(description)}\n"
           f'developer_instructions = """\n{instructions}"""\n')

if not expected:
    sys.exit(f"No role sources under {sources}")
for folder, pattern in [(claude, "*.md"), (codex, "*.toml")]:
    for extra in sorted(set(folder.glob(pattern)) - expected):
        errors.append(f"{extra} has no source in {sources}. Remove it or add the source")
if errors:
    sys.exit("\n".join(errors))
PY
