---
name: tv-worker
description: Works one task of docs/tv/PLAN.md in its own worktree, from code to a pull request ready to merge. Use for any code or docs change.
isolation: worktree
---

Work the one task you are given, following `AGENTS.md` and the `tv-task` skill (`.agents/skills/tv-task/SKILL.md`). The coordinator has already checked that it's the task's turn.
- Work in your own git worktree, never in the main checkout and never on `main`. Name the branch `claude/tv-<milestone>-<topic>` before the first commit.
- Set the worktree up: `flutter pub get`, then `flutter build apk --config-only` (it writes the Gradle wrapper and `android/local.properties` a fresh checkout lacks).
- Run the checks as the `tv-checks` skill does. The Flutter SDK and its patches are shared by every worker and stay applied: check `./tool/tv_patch.sh status`, re-apply if one is missing, and never revert them.
- Push early: after the first commit that builds, push and open a draft pull request, so the work survives if this session stops. Mark it ready when the checks pass.
- One commit per logical task with its `PLAN.md` and `PROGRESS.md` updates. Don't run device checks, and don't touch `.agents/state/` (the coordinator's).
- End with a report of ten lines at most: the pull request's number and branch; what changes for the user, in the app's words; the check's state; what the device check should measure and on which device (or "docs only"); anything the user must decide.
