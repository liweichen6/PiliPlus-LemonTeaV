#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Keep Private Details Out of the Repository
# ==============================================================================
# Checks private/CGNAT IPv4s, local absolute paths, file:// URLs, and literal
# entries in "<git-common-dir>/info/privacy-denylist" (loading both cwd's repo
# and the script repo's denylists when distinct). Exits 1 on matches or I/O errors.
#
#   --staged | --message FILE | --text FILE | --worktree | --range BASE
# ==============================================================================

set -uo pipefail

octet='[0-9]{1,3}'
private_ip="(10\.${octet}|192\.168|172\.(1[6-9]|2[0-9]|3[01])|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7]))\.${octet}\.${octet}"
local_path="(^|[^A-Za-z0-9._/-])/(Users|Volumes|home)/[A-Za-z0-9._-]+"
pattern="(^|[^0-9.])${private_ip}([^0-9]|$)|${local_path}|[A-Za-z]:\\\\Users\\\\|file:/{3}"

find_common_dir() {
  local err out rc=0
  err="$(mktemp)" || { echo "privacy_check.sh: mktemp failed" >&2; return 1; }
  out="$("$@" rev-parse --path-format=absolute --git-common-dir 2>"${err}")" || rc=$?
  if [[ "${rc}" -ne 0 ]]; then
    if [[ "${rc}" -eq 128 ]] && grep -qi 'not a git repository' "${err}" 2>/dev/null; then
      rm -f "${err}"
      return 0
    fi
    echo "privacy_check.sh: git rev-parse failed" >&2
    rm -f "${err}"
    return 1
  fi
  rm -f "${err}"
  printf '%s\n' "${out}"
}

cwd_common="$(find_common_dir git)" || exit 1
script_common="$(find_common_dir env -u GIT_DIR -u GIT_WORK_TREE git -C "$(dirname "$0")/..")" || exit 1

deny="$(mktemp)" || { echo "privacy_check.sh: mktemp failed" >&2; exit 1; }
deny_raw="$(mktemp)" || { rm -f "${deny}"; echo "privacy_check.sh: mktemp failed" >&2; exit 1; }
trap 'rm -f "${deny}" "${deny_raw}"' EXIT

load_denylist() {
  local dl="$1" rc=0
  if [[ -e "${dl}" ]]; then
    [[ -r "${dl}" ]] || { echo "privacy_check.sh: unreadable privacy-denylist" >&2; return 1; }
    grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "${dl}" || rc=$?
    [[ "${rc}" -le 1 ]] || { echo "privacy_check.sh: failed reading privacy-denylist" >&2; return 1; }
  fi
  return 0
}

[[ -n "${cwd_common}" ]] && { load_denylist "${cwd_common}/info/privacy-denylist" >>"${deny_raw}" || exit 1; }
if [[ -n "${script_common}" && "${script_common}" != "${cwd_common}" ]]; then
  load_denylist "${script_common}/info/privacy-denylist" >>"${deny_raw}" || exit 1
fi
awk '!seen[$0]++' "${deny_raw}" >"${deny}" || { echo "privacy_check.sh: failed preparing denylist" >&2; exit 1; }

scan() {
  local t out rc
  t="$(mktemp)" || { echo "privacy_check.sh: mktemp failed" >&2; return 2; }
  out="$(mktemp)" || { rm -f "${t}"; echo "privacy_check.sh: mktemp failed" >&2; return 2; }
  if ! cat >"${t}"; then
    rm -f "${t}" "${out}"; echo "privacy_check.sh: failed reading scan input" >&2; return 2
  fi
  rc=0; grep -E -- "${pattern}" "${t}" >"${out}" || rc=$?
  if [[ "${rc}" -gt 1 ]]; then
    rm -f "${t}" "${out}"; echo "privacy_check.sh: pattern grep failed" >&2; return 2
  fi
  if [[ -s "${deny}" ]]; then
    rc=0; grep -i -F -f "${deny}" "${t}" >>"${out}" || rc=$?
    if [[ "${rc}" -gt 1 ]]; then
      rm -f "${t}" "${out}"; echo "privacy_check.sh: denylist grep failed" >&2; return 2
    fi
  fi
  if ! awk '!seen[$0]++' "${out}"; then
    rm -f "${t}" "${out}"; echo "privacy_check.sh: awk failed" >&2; return 2
  fi
  rm -f "${t}" "${out}"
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
    [[ -r "${msg_file}" ]] || { echo "privacy_check.sh: unreadable message file" >&2; exit 1; }
    msg_body="$(awk '/^# Please enter the commit message|^# -+ >8 -+/{exit} {print}' "${msg_file}")" || exit 1
    scan_out="$(printf '%s\n' "${msg_body}" | scan)" || exit 1
    hits="$(printf '%s' "${scan_out}" | sed '/^$/d; s/^/message: /')" || exit 1 ;;
  --text)
    txt_file="${2:?text file}"
    [[ -r "${txt_file}" ]] || { echo "privacy_check.sh: unreadable text file" >&2; exit 1; }
    scan_out="$(scan < "${txt_file}")" || exit 1
    hits="$(printf '%s' "${scan_out}" | sed '/^$/d; s/^/text: /')" || exit 1 ;;
  --worktree)
    wt_diff="$(git diff HEAD -U0 --no-color | added_lines)" || exit 1
    wt_untracked="$(
      git ls-files --others --exclude-standard -z |
        while IFS= read -r -d '' f; do
          [[ -f "${f}" ]] || continue
          [[ -r "${f}" ]] || { echo "privacy_check.sh: unreadable untracked file" >&2; exit 1; }
          rc=0; grep -Iq . "${f}" 2>/dev/null || rc=$?
          [[ "${rc}" -le 1 ]] || { echo "privacy_check.sh: failed probing untracked file" >&2; exit 1; }
          [[ "${rc}" -eq 0 ]] || continue
          awk -v f="${f}" '{ print f ":" FNR ": " $0 }' "${f}" | scan || exit 1
        done
    )" || exit 1
    hits="$(printf '%s' "${wt_diff}${wt_diff:+$'\n'}${wt_untracked}" | sed '/^$/d')" || exit 1 ;;
  --range)
    base="${2:?base commit}"
    git rev-parse --verify "${base}^{commit}" >/dev/null 2>&1 || { echo "privacy_check.sh: invalid base '${base}'" >&2; exit 1; }
    r_diff="$(git diff "${base}...HEAD" -U0 --no-color | added_lines)" || exit 1
    r_log_raw="$(git log --format='%B' "${base}..HEAD" | scan)" || exit 1
    r_log="$(printf '%s' "${r_log_raw}" | sed '/^$/d; s/^/commit message: /')" || exit 1
    hits="$(printf '%s' "${r_diff}${r_diff:+$'\n'}${r_log}" | sed '/^$/d')" || exit 1 ;;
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
