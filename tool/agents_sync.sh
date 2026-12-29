#!/usr/bin/env bash
# Render Claude and Codex roles from Antigravity's shared agent.md sources.
# Run with --check in CI to report drift without writing anything.
set -euo pipefail
cd "$(dirname "$0")/.."

exec python3 - "$@" <<'PY'
import argparse
import json
from pathlib import Path
import re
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


def fields(lines, path):
    # Role metadata uses flat, single-line YAML entries with plain keys.
    seen = {}
    for line in lines:
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        key, sep, value = line.partition(": ")
        if not sep or not re.fullmatch(r"[a-zA-Z][a-zA-Z0-9_-]*", key) or not value.strip():
            sys.exit(f"{path} needs one plain key and value per line")
        if key in seen:
            sys.exit(f"{path} repeats {key}")
        seen[key] = value
    return seen


for source in sorted(sources.glob("*/agent.md")):
    name = source.parent.name
    front, separator, body = source.read_text(encoding="utf-8").partition("\n---\n")
    if not front.startswith("---\n") or not separator or not body.strip():
        sys.exit(f"{source} needs frontmatter and a role body")
    metadata = fields(front.splitlines()[1:], source)
    if metadata.get("name") != name:
        sys.exit(f"{source} needs one name matching its directory ({name})")
    if "description" not in metadata:
        sys.exit(f"{source} needs a description")
    description = metadata["description"]
    header = ["---", f"name: {name}", f"description: {description}"]
    options = source.with_name("claude.yml")
    if options.is_file():
        lines = options.read_text(encoding="utf-8").splitlines()
        if fields(lines, options).keys() & {"name", "description"}:
            sys.exit(f"{options} cannot override name or description")
        header.extend(s for s in lines if s.strip())
    output(claude / f"{name}.md", "\n".join(header) + "\n---\n" + body)

    settings = ""
    options = source.with_name("codex.json")
    if options.is_file():
        data = json.loads(options.read_text(encoding="utf-8"))
        if not isinstance(data, dict) or data.keys() - {"model", "model_reasoning_effort"}:
            sys.exit(f"{options} accepts only model and model_reasoning_effort")
        for key, value in sorted(data.items()):
            if not isinstance(value, str) or not value.strip():
                sys.exit(f"{options} needs a nonempty string for {key}")
            settings += f"{key} = {quote(value)}\n"

    # Escape each line separately so literal backslash-n remains literal.
    instructions = "\n".join(quote(line)[1:-1] for line in body.split("\n"))
    output(codex / f"{name}.toml",
           f"name = {quote(name)}\ndescription = {quote(description)}\n{settings}"
           f'developer_instructions = """\n{instructions}"""\n')

if not expected:
    sys.exit(f"No role sources under {sources}")
for folder, pattern in [(claude, "*.md"), (codex, "*.toml")]:
    for extra in sorted(set(folder.glob(pattern)) - expected):
        errors.append(f"{extra} has no source in {sources}. Remove it or add the source")
if errors:
    sys.exit("\n".join(errors))
PY
