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
# "$(git rev-parse --path-format=absolute --git-common-dir)/info/privacy-denylist",
# loading both cwd's repo and the script repo's denylists when distinct (one a
# line, # for comments). That file lives in .git/, so no commit ever carries it,
# and every worktree of the clone shares it. CI has none and checks the patterns.
#
# Prints the matches and exits 1 when there are any, or on any I/O error.
# ==============================================================================

set -uo pipefail

octet='[0-9]{1,3}'
private_ip="(10\.${octet}|192\.168|172\.(1[6-9]|2[0-9]|3[01])|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7]))\.${octet}\.${octet}"
local_path="(^|[^A-Za-z0-9._/-])/(Users|Volumes|home)/[A-Za-z0-9._-]+"
pattern="(^|[^0-9.])${private_ip}([^0-9]|$)|${local_path}|[A-Za-z]:\\\\Users\\\\|file:/{3}"

cwd_common="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
script_common="$(env -u GIT_DIR -u GIT_WORK_TREE git -C "$(dirname "$0")/.." rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"

deny="$(mktemp)" || { echo "privacy_check.sh: mktemp failed" >&2; exit 1; }
deny_raw="$(mktemp)" || { rm -f "${deny}"; echo "privacy_check.sh: mktemp failed" >&2; exit 1; }
trap 'rm -f "${deny}" "${deny_raw}"' EXIT

load_denylist() {
  local dl="$1"
  local rc=0
  if [[ -e "${dl}" ]]; then
    if [[ ! -r "${dl}" ]]; then
      echo "privacy_check.sh: unreadable privacy-denylist" >&2
      return 1
    fi
    grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "${dl}" || rc=$?
    if [[ "${rc}" -gt 1 ]]; then
      echo "privacy_check.sh: failed reading privacy-denylist" >&2
      return 1
    fi
  fi
  return 0
}

if [[ -n "${cwd_common}" ]]; then
  load_denylist "${cwd_common}/info/privacy-denylist" >>"${deny_raw}" || exit 1
fi
if [[ -n "${script_common}" && "${script_common}" != "${cwd_common}" ]]; then
  load_denylist "${script_common}/info/privacy-denylist" >>"${deny_raw}" || exit 1
fi
awk '!seen[$0]++' "${deny_raw}" >"${deny}" || { echo "privacy_check.sh: failed preparing denylist" >&2; exit 1; }

# The lines of stdin that match a pattern or a denied string. Fail closed on I/O errors.
scan() {
  local t out rc
  t="$(mktemp)" || { echo "privacy_check.sh: mktemp failed" >&2; return 2; }
  out="$(mktemp)" || { rm -f "${t}"; echo "privacy_check.sh: mktemp failed" >&2; return 2; }
  if ! cat >"${t}"; then
    rm -f "${t}" "${out}"
    echo "privacy_check.sh: failed reading scan input" >&2
    return 2
  fi
  rc=0
  grep -E -- "${pattern}" "${t}" >"${out}" || rc=$?
  if [[ "${rc}" -gt 1 ]]; then
    rm -f "${t}" "${out}"
    echo "privacy_check.sh: pattern grep failed" >&2
    return 2
  fi
  if [[ -s "${deny}" ]]; then
    rc=0
    grep -i -F -f "${deny}" "${t}" >>"${out}" || rc=$?
    if [[ "${rc}" -gt 1 ]]; then
      rm -f "${t}" "${out}"
      echo "privacy_check.sh: denylist grep failed" >&2
      return 2
    fi
  fi
  if ! awk '!seen[$0]++' "${out}"; then
    rm -f "${t}" "${out}"
    echo "privacy_check.sh: awk failed" >&2
    return 2
  fi
  rm -f "${t}" "${out}"
  return 0
}

added_lines() {
  awk '/^\+\+\+ /{ f = substr($0, 7); next } /^\+/{ print f ": " substr($0, 2) }' | scan
}

hits=""
case "${1:-}" in
  --staged)
    hits="$(git diff --cached -U0 --no-color | added_lines)" || exit 1 ;;
  --message)
    msg_file="${2:?message file}"
    if [[ ! -r "${msg_file}" ]]; then
      echo "privacy_check.sh: unreadable message file" >&2
      exit 1
    fi
    msg_body="$(awk '/^# Please enter the commit message|^# -+ >8 -+/{exit} {print}' "${msg_file}")" || exit 1
    scan_out="$(printf '%s\n' "${msg_body}" | scan)" || exit 1
    hits="$(printf '%s' "${scan_out}" | sed '/^$/d; s/^/message: /')" || exit 1 ;;
  --text)
    txt_file="${2:?text file}"
    if [[ ! -r "${txt_file}" ]]; then
      echo "privacy_check.sh: unreadable text file" >&2
      exit 1
    fi
    scan_out="$(scan < "${txt_file}")" || exit 1
    hits="$(printf '%s' "${scan_out}" | sed '/^$/d; s/^/text: /')" || exit 1 ;;
  --worktree)
    wt_diff="$(git diff HEAD -U0 --no-color | added_lines)" || exit 1
    wt_untracked="$(
      git ls-files --others --exclude-standard -z |
        while IFS= read -r -d '' f; do
          [[ -f "${f}" ]] || continue
          [[ -r "${f}" ]] || { echo "privacy_check.sh: unreadable untracked file" >&2; exit 1; }
          grep -Iq . "${f}" 2>/dev/null || continue
          awk -v f="${f}" '{ print f ":" FNR ": " $0 }' "${f}" | scan || exit 1
        done
    )" || exit 1
    hits="${wt_diff}${wt_diff:+$'\n'}${wt_untracked}"
    hits="$(printf '%s' "${hits}" | sed '/^$/d')" || exit 1 ;;
  --range)
    base="${2:?base commit}"
    if ! git rev-parse --verify "${base}^{commit}" >/dev/null 2>&1; then
      echo "privacy_check.sh: invalid or missing base commit '${base}'" >&2
      exit 1
    fi
    r_diff="$(git diff "${base}...HEAD" -U0 --no-color | added_lines)" || exit 1
    r_log_raw="$(git log --format='%B' "${base}..HEAD" | scan)" || exit 1
    r_log="$(printf '%s' "${r_log_raw}" | sed '/^$/d; s/^/commit message: /')" || exit 1
    hits="${r_diff}${r_diff:+$'\n'}${r_log}"
    hits="$(printf '%s' "${hits}" | sed '/^$/d')" || exit 1 ;;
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
