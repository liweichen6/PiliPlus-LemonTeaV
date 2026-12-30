#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Keep Private Details Out of the Repository (Claude Code)
# ==============================================================================
# PreToolUse hook for Bash (.claude/settings.json). Delegates shell parsing to
# .agents/hooks/command_policy.py (single Python invocation) and runs
# tool/privacy_check.sh on git commit worktrees/messages and public gh posts.
# Fails closed (exit 2) on missing/broken classifier, malformed hook JSON,
# unsupported sensitive syntax, payload I/O errors, or missing scanner.
# ==============================================================================

set -u

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="$(cd -- "${script_dir}/../.." && pwd -P)"
policy="${repo_root}/.agents/hooks/command_policy.py"
check="${repo_root}/tool/privacy_check.sh"

block() { echo "Blocked by .claude/hooks/privacy_check.sh: $1" >&2; exit 2; }

[[ -f "${policy}" ]] || block "missing .agents/hooks/command_policy.py."
tmpdir="$(mktemp -d)" || block "failed to create temp directory."
trap 'rm -rf "${tmpdir}"' EXIT

python3 -B "${policy}" --hook-json --emit-dir "${tmpdir}" >/dev/null || block "command classifier failed."

for req in outcome needs_commit needs_post reason masked_command event_cwd commit_targets commit_files post_files post_dirs; do
  [[ -r "${tmpdir}/${req}" ]] || block "incomplete classifier output (${req})."
done

outcome="$(cat "${tmpdir}/outcome")" || block "failed to read outcome."
needs_commit="$(cat "${tmpdir}/needs_commit")" || block "failed to read needs_commit."
needs_post="$(cat "${tmpdir}/needs_post")" || block "failed to read needs_post."
reason="$(cat "${tmpdir}/reason")" || block "failed to read reason."

[[ "${needs_commit}" == "0" || "${needs_commit}" == "1" ]] || block "invalid needs_commit flag."
[[ "${needs_post}" == "0" || "${needs_post}" == "1" ]] || block "invalid needs_post flag."

case "${outcome}" in
  NO_SCAN)
    [[ "${needs_commit}" == "0" && "${needs_post}" == "0" ]] || block "inconsistent NO_SCAN flags."
    exit 0 ;;
  UNSUPPORTED|ERROR)
    block "${reason:-command could not be safely classified (${outcome}).}" ;;
  SCAN_COMMIT|SCAN_POST)
    [[ "${needs_commit}" == "1" || "${needs_post}" == "1" ]] || block "inconsistent ${outcome} flags." ;;
  *)
    block "unknown classifier outcome '${outcome}'." ;;
esac

[[ -x "${check}" ]] || block "missing or non-executable tool/privacy_check.sh."

build_payload() {
  local dest="$1" files_list="$2" f
  cp "${tmpdir}/masked_command" "${dest}" || { echo "Blocked by .claude/hooks/privacy_check.sh: failed to prepare scan payload." >&2; return 1; }
  printf '\n' >> "${dest}" || { echo "Blocked by .claude/hooks/privacy_check.sh: failed to write scan payload." >&2; return 1; }
  while IFS= read -r -d '' f; do
    [[ -r "${f}" ]] || { echo "Blocked by .claude/hooks/privacy_check.sh: unreadable referenced file." >&2; return 1; }
    cat "${f}" >> "${dest}" || { echo "Blocked by .claude/hooks/privacy_check.sh: failed to read referenced file." >&2; return 1; }
    printf '\n' >> "${dest}" || { echo "Blocked by .claude/hooks/privacy_check.sh: failed to append scan payload." >&2; return 1; }
  done < "${files_list}"
  return 0
}

run_commit_target() {
  local t_dir="$1" t_git="$2" t_wt="$3" workdir="" rc=0
  if [[ -n "${t_git}" ]]; then
    export GIT_DIR="${t_git}"
    if [[ -n "${t_wt}" ]]; then
      export GIT_WORK_TREE="${t_wt}"
      [[ -d "${t_wt}" ]] && workdir="${t_wt}"
    fi
    [[ -z "${workdir}" && -n "${t_dir}" && -d "${t_dir}" ]] && workdir="${t_dir}"
  else
    # Never cd into or export standalone --work-tree without GIT_DIR; keep parent repo's .git index.
    [[ -n "${t_dir}" && -d "${t_dir}" ]] && workdir="${t_dir}"
  fi
  if [[ -n "${workdir}" ]]; then
    cd -P -- "${workdir}" || return 1
  fi
  if git rev-parse --git-dir >/dev/null 2>&1; then
    "${check}" --staged || rc=1
  fi
  if [[ "$(git rev-parse --is-inside-work-tree 2>/dev/null)" == "true" ]] && git rev-parse --verify -q HEAD >/dev/null 2>&1; then
    "${check}" --worktree || rc=1
  fi
  "${check}" --message "${tmpdir}/commit_payload" || rc=1
  return "${rc}"
}

status=0

if [[ "${needs_commit}" == "1" ]]; then
  build_payload "${tmpdir}/commit_payload" "${tmpdir}/commit_files" || exit 2
  ran_target=0
  while IFS= read -r -d '' t_dir && IFS= read -r -d '' t_git && IFS= read -r -d '' t_wt; do
    if [[ -n "${t_git}" || ( -n "${t_dir}" && -d "${t_dir}" ) ]]; then
      ran_target=1
      ( run_commit_target "${t_dir}" "${t_git}" "${t_wt}" ) || status=1
    fi
  done < "${tmpdir}/commit_targets"
  if [[ "${ran_target}" -eq 0 ]]; then
    ( cd "${repo_root}" 2>/dev/null || true; "${check}" --message "${tmpdir}/commit_payload" ) || status=1
  fi
fi

if [[ "${needs_post}" == "1" ]]; then
  build_payload "${tmpdir}/post_payload" "${tmpdir}/post_files" || exit 2
  ran_post=0
  while IFS= read -r -d '' p_dir; do
    if [[ -n "${p_dir}" && -d "${p_dir}" ]]; then
      ran_post=1
      ( cd -P -- "${p_dir}" || exit 1; "${check}" --text "${tmpdir}/post_payload" ) || status=1
    fi
  done < "${tmpdir}/post_dirs"
  if [[ "${ran_post}" -eq 0 ]]; then
    ( cd "${repo_root}" 2>/dev/null || true; "${check}" --text "${tmpdir}/post_payload" ) || status=1
  fi
fi

if [[ "${status}" -ne 0 ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh. If a match is harmless, tell the user and let them run it themselves." >&2
  exit 2
fi
exit 0
