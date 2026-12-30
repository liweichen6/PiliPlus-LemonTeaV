#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Keep Private Details Out of the Repository (Claude Code)
# ==============================================================================
# A PreToolUse hook for Bash (.claude/settings.json), delegating shell parsing
# to .agents/hooks/command_policy.py (single Python invocation) and running
# tool/privacy_check.sh on what a command is about to make public:
#
# * `git commit`: the changes it could add (--worktree) in each target repo
#   when HEAD exists, any existing -F/--file/-t/--template files, and the
#   position-masked command text (--message), checked against both the target
#   repo's and hook repo's privacy denylists.
# * `gh pr|issue create|edit|comment|review|merge|close|reopen`,
#   `gh release create|edit`, and write `gh api` calls (method other than
#   GET/HEAD, or any -f/-F/--raw-field/--field/--input flag): the position-
#   masked command text and any existing --body-file/--notes-file/--input/-F
#   files (--text), even when cwd is outside the git repository.
# * Compound commands with both commit and post run BOTH checks.
# * Fails closed (exit 2) on missing/broken classifier, malformed hook JSON,
#   unsupported sensitive syntax, payload-construction I/O failures, or missing
#   tool/privacy_check.sh.
# ==============================================================================

set -u

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="$(cd -- "${script_dir}/../.." && pwd -P)"
policy="${repo_root}/.agents/hooks/command_policy.py"
check="${repo_root}/tool/privacy_check.sh"

if [[ ! -f "${policy}" ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh: missing .agents/hooks/command_policy.py." >&2
  exit 2
fi

if ! tmpdir="$(mktemp -d)"; then
  echo "Blocked by .claude/hooks/privacy_check.sh: failed to create temp directory." >&2
  exit 2
fi
trap 'rm -rf "${tmpdir}"' EXIT

if ! python3 -B "${policy}" --hook-json --emit-dir "${tmpdir}" >/dev/null; then
  echo "Blocked by .claude/hooks/privacy_check.sh: command classifier failed." >&2
  exit 2
fi

for req in outcome needs_commit needs_post reason masked_command event_cwd commit_targets commit_files post_files; do
  if [[ ! -r "${tmpdir}/${req}" ]]; then
    echo "Blocked by .claude/hooks/privacy_check.sh: incomplete classifier output (${req})." >&2
    exit 2
  fi
done

if ! outcome="$(cat "${tmpdir}/outcome")" || \
   ! needs_commit="$(cat "${tmpdir}/needs_commit")" || \
   ! needs_post="$(cat "${tmpdir}/needs_post")" || \
   ! reason="$(cat "${tmpdir}/reason")" || \
   ! event_cwd="$(cat "${tmpdir}/event_cwd")"; then
  echo "Blocked by .claude/hooks/privacy_check.sh: failed to read classifier output." >&2
  exit 2
fi

if [[ "${needs_commit}" != "0" && "${needs_commit}" != "1" ]] || \
   [[ "${needs_post}" != "0" && "${needs_post}" != "1" ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh: invalid classifier flags." >&2
  exit 2
fi

case "${outcome}" in
  NO_SCAN)
    if [[ "${needs_commit}" != "0" || "${needs_post}" != "0" ]]; then
      echo "Blocked by .claude/hooks/privacy_check.sh: inconsistent NO_SCAN flags." >&2
      exit 2
    fi
    exit 0
    ;;
  UNSUPPORTED|ERROR)
    if [[ -n "${reason}" ]]; then
      echo "Blocked by .claude/hooks/privacy_check.sh: ${reason}" >&2
    else
      echo "Blocked by .claude/hooks/privacy_check.sh: command could not be safely classified (${outcome})." >&2
    fi
    exit 2
    ;;
  SCAN_COMMIT|SCAN_POST)
    if [[ "${needs_commit}" == "0" && "${needs_post}" == "0" ]]; then
      echo "Blocked by .claude/hooks/privacy_check.sh: inconsistent ${outcome} flags." >&2
      exit 2
    fi
    ;;
  *)
    echo "Blocked by .claude/hooks/privacy_check.sh: unknown classifier outcome '${outcome}'." >&2
    exit 2
    ;;
esac

if [[ ! -x "${check}" ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh: missing or non-executable tool/privacy_check.sh." >&2
  exit 2
fi

build_payload() {
  local dest="$1"
  local files_list="$2"
  if ! cp "${tmpdir}/masked_command" "${dest}"; then
    echo "Blocked by .claude/hooks/privacy_check.sh: failed to prepare scan payload." >&2
    return 1
  fi
  if ! printf '\n' >> "${dest}"; then
    echo "Blocked by .claude/hooks/privacy_check.sh: failed to write scan payload." >&2
    return 1
  fi
  while IFS= read -r -d '' f; do
    if [[ ! -r "${f}" ]]; then
      echo "Blocked by .claude/hooks/privacy_check.sh: unreadable referenced file." >&2
      return 1
    fi
    if ! cat "${f}" >> "${dest}"; then
      echo "Blocked by .claude/hooks/privacy_check.sh: failed to read referenced file." >&2
      return 1
    fi
    if ! printf '\n' >> "${dest}"; then
      echo "Blocked by .claude/hooks/privacy_check.sh: failed to append scan payload." >&2
      return 1
    fi
  done < "${files_list}"
  return 0
}

status=0

if [[ "${needs_commit}" == "1" ]]; then
  if ! build_payload "${tmpdir}/commit_payload" "${tmpdir}/commit_files"; then
    exit 2
  fi

  while IFS= read -r -d '' t_dir && IFS= read -r -d '' t_git && IFS= read -r -d '' t_wt; do
    workdir="${t_wt:-${t_dir}}"
    if [[ -n "${workdir}" && -d "${workdir}" ]]; then
      (
        if [[ -n "${t_git}" ]]; then
          export GIT_DIR="${t_git}"
        fi
        if [[ -n "${t_wt}" ]]; then
          export GIT_WORK_TREE="${t_wt}"
        fi
        cd "${workdir}" || exit 1
        rc=0
        if git rev-parse --verify -q HEAD >/dev/null 2>&1; then
          "${check}" --worktree || rc=1
        fi
        "${check}" --message "${tmpdir}/commit_payload" || rc=1
        exit "${rc}"
      ) || status=1
    elif [[ -n "${t_git}" && -e "${t_git}" ]]; then
      (
        export GIT_DIR="${t_git}"
        if [[ -n "${t_wt}" ]]; then
          export GIT_WORK_TREE="${t_wt}"
        fi
        rc=0
        if git rev-parse --verify -q HEAD >/dev/null 2>&1; then
          "${check}" --worktree || rc=1
        fi
        "${check}" --message "${tmpdir}/commit_payload" || rc=1
        exit "${rc}"
      ) || status=1
    fi
  done < "${tmpdir}/commit_targets"

  # Also scan once in caller's cwd (tool/privacy_check.sh checks both cwd and repo_root denylists).
  "${check}" --message "${tmpdir}/commit_payload" || status=1
fi

if [[ "${needs_post}" == "1" ]]; then
  if ! build_payload "${tmpdir}/post_payload" "${tmpdir}/post_files"; then
    exit 2
  fi
  if [[ -n "${event_cwd}" && -d "${event_cwd}" ]]; then
    (
      cd "${event_cwd}" || exit 1
      "${check}" --text "${tmpdir}/post_payload"
    ) || status=1
  else
    (
      cd "${repo_root}" 2>/dev/null || true
      "${check}" --text "${tmpdir}/post_payload"
    ) || status=1
  fi
fi

if [[ "${status}" -ne 0 ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh. If a match is harmless, tell the user and let them run it themselves." >&2
  exit 2
fi
exit 0
