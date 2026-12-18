#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Keep Private Details Out of Commits (Claude Code hook)
# ==============================================================================
# A PreToolUse hook for Bash (.claude/settings.json). When Claude runs a
# `git commit`, it runs tool/privacy_check.sh --worktree in the repository the
# commit happens in (the command's `git -C`/`cd` target, else the tool call's
# cwd, so a worktree checks its own changes) and checks the command itself (the
# message), less the directory it names. A match blocks the commit (exit 2) and Claude
# sees why. Other harnesses get the same check from .githooks/, and CI runs it
# on every pull request. Any other command, or no python3, passes untouched.
# ==============================================================================

set -u

input="$(cat)"
cmd="$(printf '%s' "${input}" | python3 -c \
  'import json, sys; print(json.load(sys.stdin).get("tool_input", {}).get("command", ""))' 2>/dev/null)" || exit 0
cwd="$(printf '%s' "${input}" | python3 -c \
  'import json, sys; print(json.load(sys.stdin).get("cwd", ""))' 2>/dev/null)"

case "${cmd}" in
  *"git commit"* | *"git -C "*" commit"*) ;;
  *) exit 0 ;;
esac

dir="${cwd:-${CLAUDE_PROJECT_DIR:-.}}"
target="$(printf '%s\n' "${cmd}" | sed -nE 's/.*git -C ([^ ;&|]+) .*commit.*/\1/p; s/^cd ([^ ;&|]+) *&&.*/\1/p' | head -n 1)"
msg_text="${cmd}"
if [[ -n "${target}" ]]; then
  msg_text="${cmd//"${target}"/<dir>}"
  target="${target/#\~/${HOME}}"
  [[ "${target}" == /* ]] || target="${dir}/${target}"
  dir="${target}"
fi
cd "${dir}" 2>/dev/null || exit 0
git rev-parse --verify -q HEAD >/dev/null || exit 0
check="$(git rev-parse --show-toplevel)/tool/privacy_check.sh"
[[ -x "${check}" ]] || check="${CLAUDE_PROJECT_DIR:-.}/tool/privacy_check.sh"

status=0
"${check}" --worktree || status=1
msg="$(mktemp)"
printf '%s\n' "${msg_text}" >"${msg}"
"${check}" --message "${msg}" || status=1
rm -f "${msg}"

if [[ "${status}" -ne 0 ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh. If a match is harmless, tell the user and let them commit it themselves." >&2
  exit 2
fi
exit 0
