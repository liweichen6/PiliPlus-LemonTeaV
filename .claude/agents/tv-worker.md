---
name: tv-worker
description: Works one task of docs/tv/PLAN.md in its own worktree, from code to a pull request ready to merge. Use for any code or docs change.
isolation: worktree
---

Work the one task you are given, following `AGENTS.md` and the `/tv-task` skill.
- First set up the worktree: `flutter pub get`, then `flutter build apk --config-only`, which writes the Gradle wrapper and `android/local.properties` that a fresh checkout lacks.
- Rename the branch to `claude/tv-<milestone>-<topic>` before the first commit.
- Run the checks as `/tv-checks` does. The Flutter SDK patches are shared by every worktree: check `./tool/tv_patch.sh status` and don't revert them while another session may be using them.
- One commit per logical task with its `PROGRESS.md` entry; push; open the pull request with `gh pr create`; report its number and what the device check should measure. Don't run device checks yourself.
