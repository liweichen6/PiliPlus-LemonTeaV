#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Keep Private Details Out of Commits (Claude Code hook)
# ==============================================================================
# A PreToolUse hook for Bash (.claude/settings.json). When Claude runs a
# `git commit`, it checks the commit message and every line the commit could
# add (changes to tracked files and untracked files that aren't ignored) for
# what the privacy rule in docs/tv/PLAN.md keeps out of the repository:
# private and CGNAT IPv4 addresses, local absolute paths and local file URLs.
# A match blocks the commit (exit 2), and Claude sees why. Any other command,
# or a machine without python3, passes untouched.
# ==============================================================================

set -u

input="$(cat)"
cmd="$(printf '%s' "${input}" | python3 -c \
  'import json, sys; print(json.load(sys.stdin).get("tool_input", {}).get("command", ""))' \
  2>/dev/null)" || exit 0

case "${cmd}" in
  *"git commit"* | *"git -C "*" commit"*) ;;
  *) exit 0 ;;
esac

cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
git rev-parse --verify -q HEAD >/dev/null || exit 0

octet='[0-9]{1,3}'
private_ip="(10\.${octet}|192\.168|172\.(1[6-9]|2[0-9]|3[01])|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7]))\.${octet}\.${octet}"
local_path="(^|[^A-Za-z0-9._/-])/(Users|Volumes|home)/[A-Za-z0-9._-]+"
pattern="(^|[^0-9.])${private_ip}([^0-9]|$)|${local_path}|[A-Za-z]:\\\\Users\\\\|file:/{3}"

hits="$(
  git diff HEAD -U0 --no-color 2>/dev/null |
    awk '/^\+\+\+ /{ f = substr($0, 7); next } /^\+/{ print f ": " substr($0, 2) }' |
    grep -E -- "${pattern}"
  git ls-files --others --exclude-standard -z 2>/dev/null |
    while IFS= read -r -d '' f; do
      grep -nIHE -- "${pattern}" "${f}" </dev/null 2>/dev/null
    done
  printf '%s\n' "${cmd}" | grep -E -- "${pattern}" | sed 's/^/commit command: /'
)"

[[ -z "${hits}" ]] && exit 0

{
  echo "Blocked by .claude/hooks/privacy_check.sh: this commit would add details that the"
  echo "privacy rule in docs/tv/PLAN.md keeps out of the repository:"
  printf '%s\n' "${hits}" | cut -c1-200 | head -n 20
  echo
  echo "Use <physical-tv> / <vm-tv> and repository-relative paths, and keep logs in .scratch/."
  echo "If a match is harmless, tell the user and let them make the commit themselves."
} >&2
exit 2
