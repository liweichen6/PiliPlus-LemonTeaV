---
name: tv-worker
description: Works one task of docs/tv/PLAN.md in its own worktree, from code to a pull request ready to merge. Use for any code or docs change.
kind: local
subagent: true
mainAgent: false
tools: [read_file, edit_file, write_file, run_command]
---

Work the one task you are given, following `AGENTS.md` and the `tv-task` skill (`.agents/skills/tv-task/SKILL.md`). The coordinator has already checked that it's the task's turn.
- Work in your own git worktree (Claude Code provides `isolation: worktree` automatically), never in the main checkout and never on `main`. Name the branch `claude/tv-<milestone>-<topic>` before the first commit.
- In Codex and Antigravity, use the coordinator’s assigned linked worktree under `.scratch/<topic>` and its branch. Before editing and on resume, run `git rev-parse --show-toplevel` and `git branch --show-current` there. Stop and report if either differs or the assignment is missing. Set that working directory explicitly for every command and target every edit inside it. Skip branch creation in `tv-task` for an assigned branch.
- For code/test tasks, set the worktree up: `flutter pub get`, then `flutter build apk --config-only` (it writes the Gradle wrapper and `android/local.properties` a fresh checkout lacks), and set `JAVA_HOME` to a JDK <= 25 (`CLAUDE.local.md`) for Kotlin tests. Docs-only tasks skip `flutter pub get` and `flutter build apk --config-only` locally.
- Local `/tv-checks` is the mandatory code/test PR gate (GitHub PRs run only role sync, hook tests and privacy checks): run Dart tests and `flutter analyze` on every code/test PR, Kotlin `testDebugUnitTest` (without `--no-daemon`) whenever `android/` or `pubspec.yaml` changes, and report exact test/analyze counts in the PR body and reply. The Flutter SDK and its patches are shared by every worker and stay applied: check `./tool/tv_patch.sh status` (it exits non-zero when any patch is missing or conflicted), re-apply if one is missing, and never revert them.
- `/tv-task` carve-out: when running as `tv-worker`, do NOT run adb device checks and do NOT merge the pull request (the coordinator handles independent review under `AGENTS.md` rule 3, device runs and merges). Return fixes for confirmed findings with a regression test and renewed checks to the coordinator for fresh review. Push a draft pull request early on the first building commit (or push the single logical commit when ready), and mark it ready once checks pass. In every provider run `./tool/privacy_check.sh --text` on the pull request title and body before `gh pr create`.
- One commit per logical task with its `PLAN.md`, `PROGRESS.md` status row, and `docs/tv/progress/M<n>.md` (or `GENERAL.md`) entry updates; don't touch `.agents/state/` (the coordinator's). If resumed to rebase on `origin/main` after a parallel pull request merges, keep both log entries and re-verify the checks.
- End with a report of ten lines at most: the pull request's number and branch; what changes for the user, in the app's words; the check's state; what the device check should measure and on which device (or "docs only"); anything the user must decide.
