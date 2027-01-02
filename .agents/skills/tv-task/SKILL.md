---
name: tv-task
description: Work one task of docs/tv/PLAN.md (an ID such as M19.6) by the plan's Execution Rules - find it, branch, build, check, then update PLAN.md, PROGRESS.md, and docs/tv/progress/M<n>.md and commit. Use when the user names a task ID or asks for the next task.
argument-hint: "[task ID, e.g. M19.6]"
---

# A task from the TV plan

Task: $ARGUMENTS

> **`tv-worker` mode**: when running as a `tv-worker` subagent, skip all `adb` device steps (the coordinator dispatches `tv-device-runner`), skip `flutter pub get` and `flutter build apk --config-only` on docs-only tasks, and do not merge the pull request (the coordinator merges after all applicable gates in `AGENTS.md` rule 3, including independent review).

## Before any code

1. **Read the task, not the whole plan.** `grep -rn 'Task <ID>' docs/tv/` and read that task's block, plus its milestone's **Goal** and **Status** lines: an open milestone is in `docs/tv/PLAN.md`, a finished one in `docs/tv/archive/PLAN_*.md`. Grep `docs/tv/PROGRESS.md`, `docs/tv/progress/` (`M<n>.md` or `GENERAL.md`), and `docs/tv/archive/PROGRESS_*.md` for the ID: its row in the status table and any dated entries. Grep `docs/tv/REVIEW.md` for `R…` findings, and `docs/tv/archive/PLAN_M19.md` for review IDs (`F…`, `V…`, `N…`) it cites.
2. **Check that it's this task's turn.** The order inside a milestone is the user's. Up to three tasks may run at once when they touch different files (the user, 2026-12-17). If the user or the coordinator didn't name this task, ask.
3. **Decisions first.** If the task lists options (A, B, C), says it starts with a discussion, or its **Done when** says "the user has picked", lay out the options with a recommendation and wait for the user's choice before building.
4. **Branch** from an up-to-date `main`: `git fetch origin main && git switch -c claude/tv-<milestone>-<topic> origin/main`. A session that was given a branch (a cloud thread's `claude/project-thread-<id>`) uses that one, started from `origin/main`.

## The work

* Keep changes in fork-only files where possible, and hooks in upstream files to a few lines (`AGENTS.md`, "Fork-only and upstream files").
* Device steps follow `AGENTS.md`'s "Device sessions": runs above 1080p go through `tool/tv_m17/run.sh`'s guard, ask before anything meant to stress the TV, use 无痕模式 on the user's account and read it back before a video opens, keep logs in `.scratch/`, and put the TV to sleep when the run ends.

## Finishing

1. Run `/tv-checks`.
2. `docs/tv/PLAN.md`: set the task's marker (`⏳ Planned` → `✅ Done`, with the date) and add a short **Result** line. Update the milestone's **Status** line, and its row in the Roadmap table if the milestone's status changed.
3. `docs/tv/PROGRESS.md` and `docs/tv/progress/M<n>.md` (or `docs/tv/progress/GENERAL.md` for Not Scheduled work): update the task's status row in `docs/tv/PROGRESS.md`, and append a dated entry to that milestone's log file in the same form as the others:

   ```
   ### [YYYY-MM-DD] Milestone M19 (Task `M19.6`): <title> — Done
   * **Status**: ✅ Done, on `<branch>`. <which devices were used, or "No device was used.">
   * **Files Changed**: …
   * **<what changed and why>**: …
   * **Verification**: the checks and device runs, with their results.
   * **Next**: …
   ```
4. Re-read the diff for the privacy rule: placeholders for devices, repository-relative paths, no addresses or serials, and run `./tool/privacy_check.sh --range origin/main` plus `./tool/privacy_check.sh --text <file>` on the pull request title and body before creating the pull request.
5. One commit with the work and both docs: `fix(tv): …` (or `feat`, `test`, `docs`, `ci`), the task ID and the why in the body.
6. Push the branch: in `tv-worker` mode, push a draft pull request early on the first building commit (or push the single logical commit when ready), mark it ready once checks pass, and stop without merging; in a single-session run, open a pull request and act as coordinator. Apply `AGENTS.md` rule 3 independent review using the coordinator role and `docs/tv/DEV_NOTES.md`. Hold the merge if required review is missing, incomplete, stale, has unresolved confirmed High/Medium findings, or has undispositioned Low findings (after two substantive rounds with High/Medium findings remaining, stop looping and reassess design/scope or ask the user). With review satisfied, merge once app code passes local `/tv-checks`, the fast GitHub PR check (**TV analyze and tests**: role sync, hook tests and privacy checks), and its device check (test-only: local `/tv-checks` + fast PR check; docs-only: fast PR check; `AGENTS.md` rule 3). Tell the user what landed, what to check on `<physical-tv>`, and anything left for them to decide.
