#!/usr/bin/env bash
# SessionStart hook: put the live handoff in a new session's context, so a
# coordinator picks up where the last one (in any harness) stopped. Prints
# nothing where .agents/state/ is absent, as in a worker's worktree.
state="${CLAUDE_PROJECT_DIR:-.}/.agents/state"
[[ -f "${state}/HANDOFF.md" ]] || exit 0
echo "Live handoff from .agents/state/HANDOFF.md (run AGENTS.md's Session Boot for the rest):"
echo
cat "${state}/HANDOFF.md"
if [[ -f "${state}/DEVICE_LOCK" ]]; then
  echo
  echo "The devices are locked (.agents/state/DEVICE_LOCK):"
  cat "${state}/DEVICE_LOCK"
fi
exit 0
