#!/usr/bin/env bash
# Stop hook: when the coordinator's task board changed after its handoff, ask
# for the handoff once before the turn ends, so another harness can continue
# if this one stops. Silent where .agents/state/ is absent, and on the
# hook's own second pass.
input="$(cat)"
active="$(printf '%s' "${input}" | python3 -c \
  'import json, sys; print(json.load(sys.stdin).get("stop_hook_active", False))' 2>/dev/null)"
[[ "${active}" == "True" ]] && exit 0
state="${CLAUDE_PROJECT_DIR:-.}/.agents/state"
[[ -f "${state}/HANDOFF.md" && -f "${state}/TASKS.md" ]] || exit 0
if [[ "${state}/TASKS.md" -nt "${state}/HANDOFF.md" ]]; then
  echo ".agents/state/TASKS.md changed after HANDOFF.md: update HANDOFF.md (what just happened, TV state, blockers, the exact next step) before ending the turn." >&2
  exit 2
fi
exit 0
