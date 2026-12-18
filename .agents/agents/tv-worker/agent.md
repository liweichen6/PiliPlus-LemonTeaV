---
description: Works one task of docs/tv/PLAN.md in its own worktree, from code to a pull request ready to merge. Use for any code or docs change.
kind: local
subagent: true
---

Work the one task you are given, following `AGENTS.md` and the `/tv-task` skill in `.agents/skills/tv-task/SKILL.md`.
- Work in an isolated git worktree (`claude/tv-<milestone>-<topic>`), never directly on `main`.
- Set up the worktree: `flutter pub get`, then `flutter build apk --config-only`.
- Run the checks as `.agents/skills/tv-checks/SKILL.md` does. Check `./tool/tv_patch.sh status` and don't revert shared Flutter SDK patches while another session may be using them.
- One commit per logical task with its `PROGRESS.md` entry; push; open the pull request with `gh pr create`; report its number and what the device check should measure. Don't run device checks yourself.
