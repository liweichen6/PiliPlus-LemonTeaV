#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Keep Private Details Out of the Repository
# ==============================================================================
# The privacy rule (AGENTS.md rule 1): no private or CGNAT IPv4 addresses,
# local absolute paths or local file URLs in a committed file or a commit
# message. One check, used by every harness:
#
#   --staged          the lines a commit adds (.githooks/pre-commit)
#   --message FILE    a commit message (.githooks/commit-msg)
#   --text FILE       arbitrary text such as PR title/body (no # stripping)
#   --worktree        changes to tracked files and untracked files that aren't
#                     ignored (Claude Code's hook, before `git add && commit`)
#   --range BASE      every line and commit message from BASE to HEAD (CI)
#
# Besides the patterns, it looks for the literal strings in
# "$(git rev-parse --git-common-dir)/info/privacy-denylist", one a line (#
# for comments): device serials, account names and UIDs, the Mac's user and
# disk names. That file lives in .git/, so no commit ever carries it, and
# every worktree of the clone shares it. CI has none and checks the patterns.
#
# Prints the matches and exits 1 when there are any.
# ==============================================================================

set -u

octet='[0-9]{1,3}'
private_ip="(10\.${octet}|192\.168|172\.(1[6-9]|2[0-9]|3[01])|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7]))\.${octet}\.${octet}"
local_path="(^|[^A-Za-z0-9._/-])/(Users|Volumes|home)/[A-Za-z0-9._-]+"
pattern="(^|[^0-9.])${private_ip}([^0-9]|$)|${local_path}|[A-Za-z]:\\\\Users\\\\|file:/{3}"

cwd_common="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
script_common="$(git -C "$(dirname "$0")/.." rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
deny="$(mktemp)" || exit 1
trap 'rm -f "${deny}"' EXIT
{
  if [[ -n "${cwd_common}" && -f "${cwd_common}/info/privacy-denylist" ]]; then
    grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "${cwd_common}/info/privacy-denylist" || true
  fi
  if [[ -n "${script_common}" && "${script_common}" != "${cwd_common}" && -f "${script_common}/info/privacy-denylist" ]]; then
    grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "${script_common}/info/privacy-denylist" || true
  fi
} | awk '!seen[$0]++' >"${deny}"

# The lines of stdin that match a pattern or a denied string.
scan() {
  local t
  t="$(mktemp)"
  cat >"${t}"
  {
    grep -E -- "${pattern}" "${t}"
    [[ -s "${deny}" ]] && grep -i -F -f "${deny}" "${t}"
  } | awk '!seen[$0]++'
  rm -f "${t}"
}

added_lines() {
  awk '/^\+\+\+ /{ f = substr($0, 7); next } /^\+/{ print f ": " substr($0, 2) }' | scan
}

case "${1:-}" in
  --staged)
    hits="$(git diff --cached -U0 --no-color | added_lines)" ;;
  --message)
    hits="$(awk '/^# Please enter the commit message|^# -+ >8 -+/{exit} {print}' "${2:?message file}" | scan | sed 's/^/message: /')" ;;
  --text)
    hits="$(scan < "${2:?text file}" | sed 's/^/text: /')" ;;
  --worktree)
    hits="$(
      git diff HEAD -U0 --no-color 2>/dev/null | added_lines
      git ls-files --others --exclude-standard -z 2>/dev/null |
        while IFS= read -r -d '' f; do
          grep -Iq . "${f}" 2>/dev/null || continue
          awk -v f="${f}" '{ print f ":" FNR ": " $0 }' "${f}" | scan
        done
    )" ;;
  --range)
    base="${2:?base commit}"
    if ! git rev-parse --verify "${base}^{commit}" >/dev/null 2>&1; then
      echo "privacy_check.sh: invalid or missing base commit '${base}'" >&2
      exit 1
    fi
    hits="$(
      git diff "${base}...HEAD" -U0 --no-color | added_lines
      git log --format='%B' "${base}..HEAD" | scan | sed 's/^/commit message: /'
    )" ;;
  *)
    echo "usage: $0 --staged | --message FILE | --text FILE | --worktree | --range BASE" >&2
    exit 2 ;;
esac

[[ -z "${hits}" ]] && exit 0

{
  echo "The privacy rule (AGENTS.md rule 1) keeps these out of the repository:"
  printf '%s\n' "${hits}" | cut -c1-200 | head -n 20
  echo
  echo "Use <physical-tv> / <vm-tv> / <phone> and repository-relative paths; logs go in .scratch/."
} >&2
exit 1
