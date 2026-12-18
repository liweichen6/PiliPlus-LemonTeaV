#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Keep Claude Code's Agent Files in Step
# ==============================================================================
# The agents are written once, in .agents/agents/<name>/agent.md (Antigravity
# registers roles from those files via define_subagent). This script writes
# .claude/agents/<name>.md for Claude Code from them (including
# coordinator.md, so Claude Code can run `claude --agent coordinator`):
# Claude's frontmatter is `name`, the source's `description`, and the lines
# of .agents/agents/<name>/claude.yml; the body is the same.
#
#   ./tool/agents_sync.sh          write .claude/agents/
#   ./tool/agents_sync.sh --check  fail if .claude/agents/ differs (CI)
# ==============================================================================

set -euo pipefail
cd "$(dirname "$0")/.."

src=.agents/agents
dst=.claude/agents
check=false
[[ "${1:-}" == "--check" ]] && check=true

render() {
  local dir="$1" name
  name="$(basename "${dir}")"
  printf -- '---\nname: %s\n' "${name}"
  awk 'NR == 1 && /^---$/ { f = 1; next } f && /^---$/ { exit } f && /^description:/' "${dir}/agent.md"
  [[ -f "${dir}/claude.yml" ]] && grep -v '^[[:space:]]*$' "${dir}/claude.yml" || true
  printf -- '---\n'
  awk 'NR == 1 && /^---$/ { f = 1; next } f == 1 && /^---$/ { f = 2; next } f == 2' "${dir}/agent.md"
}

status=0
expected=()
for dir in "${src}"/*/; do
  dir="${dir%/}"
  [[ -f "${dir}/agent.md" ]] || continue
  name="$(basename "${dir}")"
  expected+=("${dst}/${name}.md")
  if ${check}; then
    if ! diff -q <(render "${dir}") "${dst}/${name}.md" >/dev/null 2>&1; then
      echo "${dst}/${name}.md differs from ${dir}/agent.md: run ./tool/agents_sync.sh" >&2
      status=1
    fi
  else
    mkdir -p "${dst}"
    render "${dir}" >"${dst}/${name}.md"
  fi
done

for f in "${dst}"/*.md; do
  [[ -e "${f}" ]] || continue
  if [[ ! " ${expected[*]} " == *" ${f} "* ]]; then
    echo "${f} has no source in ${src}/: remove it or add the source" >&2
    status=1
  fi
done
exit "${status}"
