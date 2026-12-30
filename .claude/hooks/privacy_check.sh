#!/usr/bin/env bash
# ==============================================================================
# PiliPlus-LemonTeaV: Keep Private Details Out of the Repository (Claude Code)
# ==============================================================================
# A PreToolUse hook for Bash (.claude/settings.json), delegating shell parsing
# to .agents/hooks/command_policy.py and running tool/privacy_check.sh on what
# a command is about to make public:
#
# * `git commit`: the changes it could add (--worktree) in each target repo
#   when HEAD exists, any existing -F/--file/-t/--template files, and the
#   position-masked command text (--message).
# * `gh pr|issue create|edit|comment|review|merge|close|reopen`,
#   `gh release create|edit`, and write `gh api` calls (method other than
#   GET/HEAD, or any -f/-F/--raw-field/--field/--input flag): the position-
#   masked command text and any existing --body-file/--notes-file/--input/-F/-f
#   files (--text), even when cwd is outside the git repository.
# * Compound commands with both commit and post run BOTH checks.
# * Fails closed (exit 2) on missing/broken classifier, malformed hook JSON,
#   unsupported sensitive syntax, or missing tool/privacy_check.sh.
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

if ! policy_json="$(python3 -B "${policy}" --hook-json)"; then
  echo "Blocked by .claude/hooks/privacy_check.sh: command classifier failed." >&2
  exit 2
fi

if [[ -z "${policy_json}" ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh: empty classifier output." >&2
  exit 2
fi

tmpdir="$(mktemp -d)"
trap 'rm -rf "${tmpdir}"' EXIT

printf '%s' "${policy_json}" > "${tmpdir}/policy.json"

if ! python3 -B - "${tmpdir}" <<'PY'
import json
import os
import sys

out_dir = sys.argv[1]
VALID_OUTCOMES = {"NO_SCAN", "SCAN_COMMIT", "SCAN_POST", "UNSUPPORTED", "ERROR"}

try:
    with open(os.path.join(out_dir, "policy.json"), "r", encoding="utf-8") as fh:
        data = json.load(fh)
except Exception:
    sys.exit(1)

if not isinstance(data, dict):
    sys.exit(1)

outcome = data.get("outcome")
needs_commit = data.get("needs_commit")
needs_post = data.get("needs_post")
reason = data.get("reason", "")
masked_command = data.get("masked_command", "")
commit_targets = data.get("commit_targets", [])
commit_files = data.get("commit_files", [])
post_files = data.get("post_files", [])

if outcome not in VALID_OUTCOMES:
    sys.exit(1)
if not isinstance(needs_commit, bool) or not isinstance(needs_post, bool):
    sys.exit(1)
if not isinstance(reason, str) or not isinstance(masked_command, str):
    sys.exit(1)
if not isinstance(commit_targets, list) or not isinstance(commit_files, list) or not isinstance(post_files, list):
    sys.exit(1)
if outcome == "NO_SCAN" and (needs_commit or needs_post):
    sys.exit(1)
if outcome in ("SCAN_COMMIT", "SCAN_POST") and not (needs_commit or needs_post):
    sys.exit(1)

with open(os.path.join(out_dir, "outcome"), "w", encoding="utf-8") as fh:
    fh.write(outcome)
with open(os.path.join(out_dir, "needs_commit"), "w", encoding="utf-8") as fh:
    fh.write("1" if needs_commit else "0")
with open(os.path.join(out_dir, "needs_post"), "w", encoding="utf-8") as fh:
    fh.write("1" if needs_post else "0")
with open(os.path.join(out_dir, "reason"), "w", encoding="utf-8") as fh:
    fh.write(reason)
with open(os.path.join(out_dir, "masked_command"), "w", encoding="utf-8") as fh:
    fh.write(masked_command)

with open(os.path.join(out_dir, "commit_targets"), "wb") as fh:
    for item in commit_targets:
        if not isinstance(item, dict):
            sys.exit(1)
        for key in ("dir", "git_dir", "work_tree"):
            val = item.get(key, "")
            if not isinstance(val, str):
                sys.exit(1)
            fh.write(val.encode("utf-8") + b"\0")

for name, paths in (("commit_files", commit_files), ("post_files", post_files)):
    with open(os.path.join(out_dir, name), "wb") as fh:
        for p in paths:
            if not isinstance(p, str):
                sys.exit(1)
            fh.write(p.encode("utf-8") + b"\0")
PY
then
  echo "Blocked by .claude/hooks/privacy_check.sh: invalid classifier JSON output." >&2
  exit 2
fi

outcome="$(cat "${tmpdir}/outcome")"
needs_commit="$(cat "${tmpdir}/needs_commit")"
needs_post="$(cat "${tmpdir}/needs_post")"
reason="$(cat "${tmpdir}/reason")"

case "${outcome}" in
  NO_SCAN)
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

status=0

if [[ "${needs_commit}" == "1" ]]; then
  while IFS= read -r -d '' t_dir && IFS= read -r -d '' t_git && IFS= read -r -d '' t_wt; do
    (
      if [[ -n "${t_git}" ]]; then
        export GIT_DIR="${t_git}"
      fi
      if [[ -n "${t_wt}" ]]; then
        export GIT_WORK_TREE="${t_wt}"
      fi
      workdir="${t_wt:-${t_dir}}"
      if [[ -n "${workdir}" ]] && cd "${workdir}" 2>/dev/null; then
        if git rev-parse --verify -q HEAD >/dev/null 2>&1; then
          "${check}" --worktree
        fi
      elif [[ -n "${t_git}" ]]; then
        if git rev-parse --verify -q HEAD >/dev/null 2>&1; then
          "${check}" --worktree
        fi
      fi
    ) || status=1
  done < "${tmpdir}/commit_targets"

  cp "${tmpdir}/masked_command" "${tmpdir}/commit_payload"
  printf '\n' >> "${tmpdir}/commit_payload"
  while IFS= read -r -d '' f; do
    if [[ -f "${f}" ]]; then
      cat "${f}" >> "${tmpdir}/commit_payload"
      printf '\n' >> "${tmpdir}/commit_payload"
    fi
  done < "${tmpdir}/commit_files"

  "${check}" --message "${tmpdir}/commit_payload" || status=1
fi

if [[ "${needs_post}" == "1" ]]; then
  cp "${tmpdir}/masked_command" "${tmpdir}/post_payload"
  printf '\n' >> "${tmpdir}/post_payload"
  while IFS= read -r -d '' f; do
    if [[ -f "${f}" ]]; then
      cat "${f}" >> "${tmpdir}/post_payload"
      printf '\n' >> "${tmpdir}/post_payload"
    fi
  done < "${tmpdir}/post_files"

  "${check}" --text "${tmpdir}/post_payload" || status=1
fi

if [[ "${status}" -ne 0 ]]; then
  echo "Blocked by .claude/hooks/privacy_check.sh. If a match is harmless, tell the user and let them run it themselves." >&2
  exit 2
fi
exit 0
