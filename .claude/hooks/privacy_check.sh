#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Keep Private Details Out of the Repository (Claude Code)
# ==============================================================================
# A PreToolUse hook for Bash (.claude/settings.json), running
# tool/privacy_check.sh on what a command is about to make public:
#
# * `git commit`: the changes it could add (--worktree), in the repository
#   the commit happens in (the command's `git -C`/`cd` target, else the tool
#   call's cwd, so a worktree checks its own), and the command's text (the
#   message), less the directory it names.
# * `gh pr|issue create|edit|comment|review`, `gh release create|edit` and
#   `gh api`: the command's text and any --body-file/--notes-file/--input
#   file it names, since these post straight to the public repository.
#
# A match blocks the command (exit 2) and Claude sees why. Other harnesses get
# the commit check from .githooks/, and CI checks every pull request's lines,
# commit messages, title and description. Anything else passes untouched.
# ==============================================================================

set -u

input="$(cat)"
field() {
  printf '%s' "${input}" | python3 -c "import json, sys; d = json.load(sys.stdin); print($1)" 2>/dev/null
}
cmd="$(field 'd.get("tool_input", {}).get("command", "")')" || exit 0
cwd="$(field 'd.get("cwd", "")')"

# Only where a command starts (a line's start, or after ; & && | || or (),
# not where the words sit inside other text, such as a file being written.
start='(^|[;&|(]|&&|\|\|)[[:space:]]*'
if printf '%s\n' "${cmd}" | grep -Eq -- "${start}git( -C [^ ;&|]+)? commit"; then
  mode=commit
elif printf '%s\n' "${cmd}" | grep -Eq -- \
  "${start}gh (pr (create|edit|comment|review)|issue (create|edit|comment)|release (create|edit)|api)( |$)"; then
  mode=post
else
  exit 0
fi

dir="${cwd:-${CLAUDE_PROJECT_DIR:-.}}"
msg_text="${cmd}"
target="$(printf '%s\n' "${cmd}" | sed -nE 's/.*git -C ([^ ;&|]+) .*commit.*/\1/p; s/^cd ([^ ;&|]+) *&&.*/\1/p' | head -n 1)"
if [[ -n "${target}" ]]; then
  msg_text="${cmd//"${target}"/<dir>}"
  target="${target/#\~/${HOME}}"
  [[ "${target}" == /* ]] || target="${dir}/${target}"
  dir="${target}"
fi
cd "${dir}" 2>/dev/null || cd "${cwd:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null || exit 0
top="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
check="${top}/tool/privacy_check.sh"
[[ -x "${check}" ]] || check="${CLAUDE_PROJECT_DIR:-.}/tool/privacy_check.sh"
[[ -x "${check}" ]] || exit 0

msg="$(mktemp)"
trap 'rm -f "${msg}"' EXIT
printf '%s\n' "${msg_text}" >"${msg}"

status=0
if [[ "${mode}" == commit ]]; then
  git rev-parse --verify -q HEAD >/dev/null && { "${check}" --worktree || status=1; }
else
  # Files a gh command posts from: --body-file X, --notes-file X, --input X, -F X.
  printf '%s\n' "${cmd}" | grep -oE -- '(--body-file|--notes-file|--input|-F)[ =][^ ;&|]+' |
    sed -E 's/^[^ =]+[ =]//' | while IFS= read -r f; do
      f="${f%\"}"; f="${f#\"}"; f="${f%\'}"; f="${f#\'}"
      [[ "${f}" == /* ]] || f="${dir}/${f}"
      [[ -f "${f}" ]] && cat "${f}"
    done >>"${msg}"
fi
"${check}" --message "${msg}" || status=1

if [[ "${status}" -ne 0 ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh. If a match is harmless, tell the user and let them run it themselves." >&2
  exit 2
fi
exit 0
