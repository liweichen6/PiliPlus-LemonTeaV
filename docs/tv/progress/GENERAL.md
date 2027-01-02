# Progress log: General, Phase 6 Planning, Not Scheduled & Repo Maintenance

Split from [`PROGRESS.md`](../PROGRESS.md) on 2026-12-28 by `M27.14`. Holds cross-milestone Phase 6 notes, Not Scheduled (`NS-*`) work, app-wide copy polish, and harness/hook maintenance entries. Status tables live in [`PROGRESS.md`](../PROGRESS.md).

### [2026-12-05] Phase 6: Architecture Review for the TV and Phone App — Done
* **Status**: ✅ Done. Asked for by the user on 2026-12-05. A review only: no code changed and no device was used. Its suggestions are proposals; none is decided.
* **Files Changed**: `[NEW] docs/tv/TV_PHONE_REVIEW.md`; `[MODIFY] docs/tv/PLAN.md` (a pointer under Phase 6), `docs/tv/PROGRESS.md` (this entry).
* **Read**: `main` at `297bf52`, PR #77's docs (`f16876c`), `M20.4`'s held code (`e8a1d30`, `TvExoChoice`), upstream `217fb54` (the merge base) and `lemonteaau/PiliPlus` `main` for where each hunk in an upstream file came from.
* **Found**:
  * The cut between the TV's UI (`TvPlatform.isTv`) and the player (`TvExoChoice`, `M20.4`) is the right one, and the `Player` seam held for the phone.
  * The fork touches 25 upstream Dart files, +664 / −53: about 35 lines of TV UI hooks, 150 of ExoPlayer's, 270 of the thread ripper's and 210 inherited from lemonteaau that act on every Android device. `REVIEW.md`'s "5 files, under 30 lines" and `CLAUDE.md`'s "phones behave as upstream does" are out of date. CI analyzes 18 of the 25.
  * Risks, ranked: Flutter's move off Skia on Android (the Impeller opt-out deprecated in 3.38; Skia's removal on Android 10 and up on Flutter's 2026 roadmap), which the see-through surface and M12's limits were never tested without; the player chosen once per controller and the quality filter run before upstream's pick, where `M21` needs a choice per open; upstream's buffer keys meaning Media3's caps on the TV and mpv's cache on a phone; the see-through surface beside other Android views; 36 code commits unreleased since `v2.2.1-fork.6139` (2026-11-19).
* **Suggested first** (each the user's call): a release of `main` before `M20.4` merges (S1); ExoPlayer's own buffer keys on the TV too, inside `M20.4` (S2); a test that keeps `TvPlatform.isTv` out of ExoPlayer's files (S3); one plan per open for `M21` (S11); a gate before the Flutter bump that drops Skia (S17).
* **The architecture to grow into** (§7, the user asked the same day): one app on upstream, as now, with three seams built inside the tasks that change that code: a device profile, a playback plan per open with a player factory (`M21.1`, `M21.3`), and settings by owner (`M20.4`, `M21.4`, the ripper as a service in `M18.5`). Not Way B (two codebases now that the phone matters), and Way A only if `M18.1` finds the D-pad's feel is what the user notices most.
* **Next**: the user picks which suggestions to take; `M20.4`'s checks on `<phone>` and `<physical-tv>` go on as planned.

### [2026-12-06] Phase 6: The Architecture Review Takes In a Second Review — Done
* **Status**: ✅ Done. The user shared a second review on 2026-12-06 and asked what was worth keeping. Each claim was read against `main` at `32c9057`; no code changed and no device was used.
* **Files Changed**: `[MODIFY] docs/tv/TV_PHONE_REVIEW.md` (§1, §2.2, a new §4.1, S7, S12, S21–S26, §7.2, a new §8), `docs/tv/PLAN.md` (the pointer under Phase 6), `docs/tv/PROGRESS.md` (this entry).
* **Kept, checked in the code**:
  * **A gap for `M20.4`** (§4.1, S21): `TvExoHudHooks` (a fresh play link after a 403, an expired link or spent retries; the link's deadline after a long pause; 降低画质) is registered only by `_TvPlayerHudState.initState`, and the HUD mounts only on TV. Under ExoPlayer a phone would get none of them. `M20.4`'s held code doesn't change this. Proposed: register them from the ExoPlayer view, which every device mounts, before `M20.4` merges.
  * **For `M21`** (S12): `_PLVideoPlayerState`, `PlayOrPauseButton` and the live room's size mixin keep the first player or controller they find, and the controller's `buffer`, `liveBuffer`, `isAnim` and `superResolutionType` are `late final`. So one stable player with ExoPlayer or mpv inside, swapped at an open, replaces the earlier "dispose and make a new one" (S12); `M21.1` sizes it.
  * **For `M20.5`–`M20.7`**: the stale frame covered by the hole painting black until the open's first frame, the surface left attached (S7); Flutter opaque while another route covers the video page (S23); the touch 画面比例 menu lists all nine fits, though ExoPlayer plays four (S22); greyed rows, 播放信息 and texts that say 电视 on touch (S22); downloads skipping the hosts `TvExoHosts` saw refuse (S24).
  * **For `M22.1`**: try media_kit's `VideoController.setSize` before a new pub-cache patch (S25). If the sync workflow is turned back on, it opens a pull request (S26).
* **Not kept** (§8): the sync workflow doesn't publish on merge (it's off); a zoomed layer can't show over the comments, since Flutter's opaque page covers it; the quality report already keeps the streams it took out. The shared file links to paths on the user's Mac, so it isn't committed.
* **Next**: S21 goes to the thread working on `M20.4`, as it affects that code before it merges; the rest wait for the user's picks.

### [2026-12-06] Phase 6: The Later Milestones Adjusted From the Review — Done
* **Status**: ✅ Done. The user, 2026-12-06: "propose and adjust the plan on your call". Plan text only; no code changed and no device was used.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 6 notes; M21's notes, `M21.1`–`M21.4` and size; M18's notes, `M18.1`, `M18.5` and size; `M22.1`, `M22.3`), `docs/tv/TV_PHONE_REVIEW.md` (§9), `docs/tv/PROGRESS.md` (this entry). M20's tasks are changed by the thread working on M20, on its branch.
* **What changed**:
  * **Phase 6 notes**: a gate on any Flutter bump past the 3.47 line, for Impeller and Skia on Android (S17); the finished milestones archived after M20 closes (S18); the sync by pull request if it's turned back on (S26).
  * **M21**: upstream's widgets that keep the first player, and the proposed stable player with ExoPlayer or mpv inside (S12); one plan per open before the quality filter (S11); a device profile; ExoPlayer's buffer keys on the TV too, moved here from `M20.4` (S2); the stall watchdog on a Dart timer (S13). The design is the user's at `M21.2`. Size 6.5–11 days, from 5–8.
  * **M18**: a run on `<phone>` in `M18.1` (S15); the ripper's hooks and settings behind one object with `M18.5`'s isolate, which serves both players (S14). About half a day more.
  * **M22**: `M22.1` tries media_kit's `VideoController.setSize` before a new patch (S25); a patch, if needed, goes into `tool/tv_patch.sh` and `patch.ps1` (S16).
  * **M20** (on the M20 thread's branch): `M20.4` takes S1, S3, S4 and S21 (built); `M20.5` S7 and S23; `M20.6` and `M20.7` S22, S8 and S24; `M20.8` S9, S10, S19 and two bar items (a pause past the link's deadline, and a refused host, both recovering on the phone). About 1.5–2 days more.
* **Next**: `M20.4`'s checks and merge on the M20 thread; the review's branch waits for the user's push ask.

### [2026-12-08] Phase 6: Lessons From Two Fresh-Start Designs Taken Into the Plan — Done
* **Status**: ✅ Done. The user compared two studies of how the fork would be built if it started again from upstream (one written for them on 2026-12-07, one they brought on 2026-12-08). On 2026-12-08 they said yes to seven of their points, to recording the rest with when to revisit them, and to a milestone that cleans up the docs after M18. Plan text only; no code changed and no device was used.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (the Roadmap: M18's and M21's rows, Phase 6's title, new rows for M23 and M24, and a new "Not Scheduled" section; Phase 6's notes; M18's goal, status, notes, `M18.2`, `M18.5`, a new `M18.6`, the close renumbered `M18.7`, and its size; M21's status, notes, `M21.2`, `M21.3` and its size; new sections for M23 and M24), `docs/tv/TV_PHONE_REVIEW.md` (§9.1), `docs/tv/REVIEW.md` (`R40`), `docs/tv/PROGRESS.md` (the status rows and this entry).
* **Checked first** (on `main` at `0392fd2`): M20 waits for `<phone>` and the user's use; `M21.2` waits for the user; M18 hasn't started. The proxy still retries a failed piece for up to about 25 s and then answers 502 (`range_proxy.dart`), so `R40`'s second half is open. `TvLiveAccel.kt` is wired only into `TvExoPlayer.kt`'s data source, and mpv keeps upstream's live line (`TvExoLiveSource.onTv`). `TvExoPlayer.kt` is 1,814 lines. Upstream's `main` is still `217fb54` (2.2.1). Flutter 3.50 is out, and Flutter's Impeller page still documents Android's opt-out.
* **Taken into the plan** (the user's yes):
  1. Live acceleration in the shared ripper: a new `M18.6`, with a benchmark of Dart's `HttpClient` against the JVM's on the TV first. Whether mpv takes the HLS fMP4 line for it is the user's call there.
  2. A fast answer for dead links: `M23.1` (`R40`'s second half).
  3. One stable player and a plan per open: M21's notes, `M21.2` and `M21.3` (`S12`, `S11`). `M21.1` had recommended the places one by one, which also swaps at each open and costs about a day less, so `M21.2` confirms the user's yes with the study's sizes beside it.
  4. The Impeller spike: `M23.2` (`S17`), ahead of any bump, with a decision gate.
  5. `TvExoPlayer.kt` split by concern: `M21.3`'s first commit (`S5`).
  6. ExoPlayer's own buffer keys on the TV: confirmed in `M21.3` (`S2`). Defaults from the heap are for `M21.2`.
  7. The ripper's isolate as M18's main piece: `M18.5`, no longer only if `M18.2` says go. It keeps its place in the order.
* **Recorded, not scheduled** (the Roadmap's new "Not Scheduled", each with when to revisit it): upstream syncs as pull requests, with a hook audit; a test APK for each pull request; one table of refused hosts, with cooldowns that end; dedicated TV screens (left to `M18.2`, if `M18.1` finds the D-pad's feel is what the user notices most); a DASH manifest made in memory, for quality switches without a reopen.
* **New milestones**: M23, the two small tasks above, soon and before `M21.3`; and M24, the docs brought up to date, after M18 and before M22 (the user: "maybe after M18 is done"). `S18`'s archive moved from "after M20 closes" into `M24.2`, so the docs are reorganized once.
* **Sizes**: M18 about 8.5–12.5 days with the isolate and live acceleration going ahead, plus 2–4 if the numbers call for the start-up and frame work; M21 about 7–10.5 left, from 6–8.5; M23 about 1.5–2; M24 about 2–4.
* **Not committed**: the second design links to files on the user's computer by path (the privacy rule), so the plan's notes stand in for it.
* **Next**: `M23.1` or `M23.2` whenever a gap opens; `M21.2` waits for the user.

### [2026-12-10] Phase 6: M21 Moved After M22 — Decided

* **Status**: ✅ The user's decision, on 2026-12-10. The order is now M20 (its last step the user's own use), M18, M24, M22, then M21. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (the Roadmap's rows for M18, M21 and M22, Phase 6's order, M21's status, `M21.2`'s notes and `M21.5`, M22's status, `M22.4` and its size, M18's status), `docs/tv/PROGRESS.md`.
* **Why** (weighed with the user, 2026-12-10): until M22 makes mpv's upscalers run, rules gain little. mpv draws at the video's own size on Android, so Anime4K's Upscale passes don't run, and sending 番剧 to mpv buys little. A phone already picks its player in 播放器内核 (`M20.4`). The TV plays everything on ExoPlayer and needs nothing from mpv, and mpv on the TV brings back its 4K freeze (M12) and needs the watchdog. M21 is about 7–10.5 working days and about 15 more upstream lines. M18 needs no rules, nor does M22's phone work, since a phone can pick mpv. The one thing that would bring M21 sooner: switching 播放器内核 by hand often on a phone.
* **What moved**: M22's preset on the TV, which needs a rule, joins `M21.5`; `M22.4` keeps the docs. `M21.3`'s first step, the split of `TvExoPlayer.kt`, was already done (PR 85, 2026-12-09), so nothing moves into M18.
* **`M21.2` so far** (2026-12-09 to 2026-12-10), kept in `PLAN.md` so nothing is asked twice: the eight questions (the study's seven and the heap); question 4 and the heap decided, built as `M21.6` and `M21.7`; the user's ask for rules users set, answered with an ordered rule list prefilled with 自动's rules (not decided); and the first question's two designs explained, one by one still recommended against the user's 2026-12-08 yes for the stable player (not decided).
* **Next**: M18. When M21 resumes, `M21.1`'s study is read again against the code of then.

### [2026-12-10] Before M18: Both Upstreams Checked, and a Release

* **Status**: ✅ Done. The user asked for an upstream sync and a release before the next task (2026-12-10). Markdown only.
* **PiliPlus**: `bggRGjQaUbCoE/PiliPlus`'s `main` is still `217fb54f5` (Release 2.2.1, 2026-11-14), already in the fork's `main`. Nothing to merge. Its `dev` branch is still `15eed2d` (2026-11-02). `M19.13`'s `V24` still waits for upstream's fix of the 粉丝团 cast.
* **The thread ripper**: MrTangLuyao/Bilibili-thread-ripper went from 2026.12.1.1 to 2026.12.9.1 (`4509919`, with canary 2026.12.7.1). Nothing to port.
  * The release changes how the full takeover (`native-mse-player.js`) switches quality on the web page: only the video track is swapped, at the next segment, keeping the audio track and the position. `range-core.js` only gained that switch's setting, `smoothQualitySwitch`. Here PiliPlus switches quality itself, and the Dart proxy opens a session for each quality, so nothing applies.
  * `cdn-resolver.js`, `idm-downloader.js`, `live-core.js` and `live-hook.js` didn't change. The rest (the settings panel, the diagnostic report, the page hook) is for the web page only.
* **How it was checked**: `git diff 8e7e7e6..4509919` on the ripper's `src/`; the fixtures generated again from `4509919` with `tool/generate_ripper_resolver_fixture.cjs` are byte-for-byte the same as `test/fixtures/ripper_*.json`. No code changed.
* **Release**: `tv-release.yml` run on `main` after this merge, the first since `v2.2.1-fork.6247` (2026-12-06). It is the first release with `M20.4` (ExoPlayer by default on phones, 播放器内核), and it also carries `M20.5`–`M20.8`, `M23` (the dead links and Impeller), the split of `TvExoPlayer.kt`, `M21.6` and `M21.7`.
* **Files Changed**: `docs/thread-ripper.md`, `docs/tv/PROGRESS.md`.

### [2026-12-16] Phase 6: The Planned Milestones Read Against What Was Built — Plan Updated
* **Status**: ✅ Done. The user asked for a look at the milestones and tasks not started yet, for any that need updating, and made two calls from it. Plan text only; no code changed and no device was used.
* **Checked** (on `main` at `c7a89d3`): M20's, M21's, M22's and M24's sections and the Roadmap's "Not Scheduled", against the code, the merged pull requests and this log; upstream's `main` fetched and merged on trial. M18's sections are left to M18's thread, which is editing them.
* **Facts fixed in the plan**:
  1. M20: `M20.5`–`M20.7` still said they waited for a device pass before they merged. They merged with PR #80 on 2026-12-06, after the pass on `<physical-tv>` and `<phone-2>`, and were checked on `<phone>` on 2026-12-08. M20's status, its Roadmap row and the rows above say so, and that all of M20 is in `v2.2.1-fork.6294`.
  2. M20: two items of `M20.8`'s bar have no run on a phone: a pause past the link's deadline, and a refused host recovering (the one run, on `<phone-2>` on 2026-12-06, had CDN 设置 forcing every link onto the refusing mirror, so it couldn't recover). `S19`'s emulator tablet hasn't run either. M20's status had said only the user's use was left.
  3. M21: what changed since `M21.1`'s study (the ripper is the controller's since `M18.5`, the app renders with Impeller, upstream changed the files the swap touches); a live room on mpv gets 直播加速 once `M18.6` lands; `M21.2`'s heap question is decided (`M21.7`).
  4. M22: it is measured under Impeller; mpv played under it on `<phone-2>` in `M23.2`.
  5. M24: `M24.1` reads `docs/thread-ripper.md` too; `M24.3` names the ripper's Kotlin service, not its isolate; "Known so far" has the docs' sizes of today and four more findings with no task (two focus stops from `M19.3`, frozen danmaku over the failure screen, and Media3 and OkHttp missing from 开源许可).
  6. "Not Scheduled": upstream's `main` moved, 33 commits to `b361d3e` on 2026-12-16 with no release: Flutter 3.50.3, Dart 3.14, AGP 9.3.1, Java 21 and a UI refactor of 385 files. A trial merge conflicts in 4 files, and 16 of the 26 upstream Dart files the fork changes changed there. `M18.5` kept `TvExoHosts` and the ripper's bans apart. `M18.1` didn't find the D-pad's feel was the user's concern, so the TV screens stay there.
* **The user's calls** (2026-12-16, on two cards, both as recommended):
  1. Upstream's new `main` becomes M25, after M18 and before M24, so M24 documents the synced app once. The order is M20 (the user's use), M18, M25, M24, M22, then M21. M25 has four tasks: the gate for Flutter 3.50 on paper (`S17`), the merge with the patches on 3.50, a device pass on the TV and the phones, and docs; about 3–5 days.
  2. `M20.8`'s two phone checks run in `M18.7`'s phone run, on M18's final build and the Kotlin ripper; `S19`'s emulator tablet is dropped; M20 closes when the user says their phone use is fine. `M18.7`'s text is M18's thread's to change.
* **Files Changed**: `docs/tv/PLAN.md` (the Roadmap's M20 row and "Not Scheduled"; M20's status and `M20.5`–`M20.8`; M21's status, proposal 4 and `M21.2`; M22's "What exists"; M24's "Known so far", `M24.1` and `M24.3`; M25's row and section; the order in Phase 6's notes and M21's, M22's and M24's statuses), `docs/tv/PROGRESS.md` (Phase 6's heading, the rows of `M20.5`–`M20.8`, M25's rows and this entry).
* **Next**: M18 as planned, with the two phone checks in `M18.7`; then M25.

### [2026-12-17] The Handoff to Claude Code on the Mac — Written

* **Status**: ✅ Written. No code changed.
* **Files Changed**: `docs/tv/HANDOFF.md` (new), `CLAUDE.md` (a pointer to it), `docs/tv/PROGRESS.md` (this entry).
* **Why**: the user moved the work from the cloud project (a coordinator and one thread per task, with device runs sent to the Mac) to Claude Code on the Mac itself, on 2026-12-17. The cloud sessions kept notes outside the repository: the user's standing rules with their dates, where each milestone stood, the device facts and the housekeeping left undone.
* **What it holds**: the standing rules; where M18 stands (`M18.3`'s changes and checks, and its next step, the user's call after the starts met the bar at the median), and M25, M24, M22, M21 and M20 in the user's order, with `M20.10` and `M20.11` open; the devices, without their addresses, which go in `CLAUDE.local.md`; the network; branches, workflows and upstreams; and the eleventh check's result.
* **Next**: the user's call on `M18.3`.

### [2026-12-17] One Coordinator for Every Harness — Set Up

* **Status**: ✅ Set up. No app code changed; no device was used.
* **Files Changed**: `AGENTS.md` (new: the rules for Claude Code, Antigravity and Codex, with the Coordinator Protocol), `CLAUDE.md` (now imports `AGENTS.md`), `.agents/skills/` (the skills, moved from `.claude/skills/`, which links to them), `.agents/agents/` (the coordinator, `tv-worker`, `tv-device-runner` and `run-analyst`, written once), `.claude/agents/` (written from them), `tool/agents_sync.sh`, `tool/privacy_check.sh`, `.githooks/`, `.claude/hooks/` (`privacy_check.sh` rewritten, `session_start.sh`, `handoff_reminder.sh`), `.claude/settings.json`, `.github/workflows/tv-checks.yml`, `docs/tv/PLAN.md` (Execution Rule 1), `docs/tv/HANDOFF.md`, `.gitignore`, `docs/tv/PROGRESS.md` (this entry).
* **Why**: the work moved from the cloud project to the Mac on 2026-12-17, where the user works in three harnesses that can each run out of usage. The user wants to talk only to a coordinator that hands tasks to workers, keeping its context small, and to continue in another harness where one stops.
* **The user's decisions** (2026-12-17):
  * Runs above 1080p, video or live, need no ask; they stay behind `tool/tv_m17/run.sh`'s guard, and the first live one checks that the guard covers live.
  * A pull request with app code merges after its check is green and its device check passed; docs only, after the check.
  * Up to three workers at once on tasks that touch different files, started in plan order, merged one at a time.
  * Workers are background subagents; a visible session only for a big task the user steers.
  * Pushing a task branch, opening and merging its pull request no longer prompt (`.claude/settings.json`).
  * At 90% of a usage limit the coordinator writes the full handoff and starts nothing new.
  * The agents have one source in `.agents/agents/`.
* **What changed for the harnesses**:
  * The coordinator checkpoints `.agents/state/` after every step that changes state, and `tv-device-runner` holds `.agents/state/DEVICE_LOCK`.
  * Workers push early as draft pull requests and report in ten lines or fewer.
  * Phone runs build `android-arm64`.
  * The privacy check runs from one script in three places: Claude Code's hook (now in the repository a commit happens in, so a worktree's commits are checked), git hooks for any harness, and CI on every pull request. CI also fails when the agent files drift.
* **Verification**:
  * `./tool/agents_sync.sh --check` passes.
  * `./tool/privacy_check.sh --range origin/main` passes on this branch.
  * Claude Code's hook blocks a planted private address in a worktree and passes a clean commit run with `git -C`.
  * The `SessionStart` hook prints the handoff where `.agents/state/` exists and nothing in a worktree.
* **Next**: the rest of the setup plan, in order. A docs-only pull request moves the device facts, build notes and standing rules out of `docs/tv/HANDOFF.md` and the harnesses' private memories into `AGENTS.md`, `docs/tv/DEVICES.md` and `docs/tv/DEV_NOTES.md`. Then `M24.2`, moved up by the user on 2026-12-17.

### [2026-12-17] The Privacy Check Covers Posts and Private Strings — Set Up

* **Status**: ✅ Set up. No app code changed; no device was used.
* **Files Changed**: `tool/privacy_check.sh`, `.claude/hooks/privacy_check.sh`, `.github/workflows/tv-checks.yml`, `AGENTS.md` ("Local files", "Toolchain and patches"), `.agents/skills/tv-checks/SKILL.md`, `.agents/agents/tv-worker/agent.md`, `.claude/agents/tv-worker.md`, `docs/tv/PROGRESS.md` (this entry).
* **Why**: the user asked whether the new setup could leak anything private. The repository is public. Three gaps remained in the check:
  * The patterns knew addresses, local paths and file URLs, but not the serials, account names and UIDs the rule also names.
  * Pull request descriptions, comments and release notes went to GitHub unchecked.
  * Only commits were checked in CI.
* **What changed**:
  * `tool/privacy_check.sh` also looks for the literal strings in `.git/info/privacy-denylist`. That file is local to the clone, shared by its worktrees, and never committed.
  * Claude Code's hook checks `gh pr|issue create|edit|comment|review`, `gh release create|edit` and `gh api` before they run, including the files they post from.
  * CI checks each pull request's title and description too.
* **Verification**:
  * A denied string and a private address in a message are both caught.
  * The hook blocks a `gh pr create` with a private address in its body, and one whose `--body-file` names a local path. It passes a clean one, `gh pr view`, and a clean `git -C` commit.
  * `--range origin/main` passes on this branch.
* **The patches stay applied** (the user, 2026-12-17): this repository is the only Flutter project on the Mac, so the SDK on `PATH` is its own and the 39 patches stay on. Parallel workers no longer revert them under each other. `AGENTS.md`, the `tv-checks` skill and `tv-worker` say so; another machine whose SDK other projects share still applies and reverts.
* **Next**: the rest of the setup plan's step 3, on this Mac only.

### [2026-12-17] The Privacy Hook Matches Commands, Not Text — Fixed

* **Status**: ✅ Fixed. No app code changed; no device was used.
* **Files Changed**: `.claude/hooks/privacy_check.sh`, `docs/tv/PROGRESS.md` (this entry).
* **What was wrong**: PR #142's hook looked for its trigger words anywhere in a command. A script that only wrote a local notes file, and named the GitHub CLI's api command in its text, was checked as a post and blocked for the local path it held.
* **What changed**: the hook now acts only where a commit or a post starts a command: at a line's start, or after `;`, `&`, `&&`, `|`, `||` or `(`. A `cd` to a folder that doesn't exist falls back to the tool call's folder instead of passing.
* **Verification**: seven cases. A post with a private address inline, or after a `cd … &&`, is blocked, and so is a commit message with one. Text that only names the commands passes, as do a pull request view and a clean `git -C` commit.

### [2026-12-17] One Home for Each Fact — Done

* **Status**: ✅ Done. Docs only: no app code changed, no device was used.
* **Files Changed**: new `docs/tv/DEVICES.md` and `docs/tv/DEV_NOTES.md`; `AGENTS.md` (new "The User's Standing Rules"; Session Boot step 2, Checkpoint step 4, "Device sessions" and "The plan and the log" point to the new homes); `docs/tv/HANDOFF.md` (removed); `docs/tv/PLAN.md` (M18's and M24's **Status** lines, `M18.3`'s **Next**, `M18.6`'s note, `M18.7`'s carried items); `docs/tv/INDEX.md`; `.agents/agents/coordinator/agent.md` and `.agents/agents/tv-device-runner/agent.md`, with their copies in `.claude/agents/`; `.agents/skills/tv-task/SKILL.md` (the milestone's **Status** line); `docs/tv/PROGRESS.md` (this entry).
* **Why**: step 4 of the user's setup plan (2026-12-17). The same rules and device facts sat in `docs/tv/HANDOFF.md`, in `AGENTS.md`, and in notes only one harness could read (Claude's memory files and `.agents/state/MEMORY.md`). Now each fact has one committed home that every harness reads.
* **What moved where**:
  * The user's standing rules, with their dates: `AGENTS.md`, "The User's Standing Rules". Rules `AGENTS.md` already stated are pointed to, not repeated.
  * Device facts and quirks, adb's trouble on the Mac, the run traps, the network, the CDN, test content and the end of a run: `docs/tv/DEVICES.md`, by device, then by topic.
  * Build and test gotchas, the SDK, pull requests, releases, the upstream sync, upstreams, permissions and housekeeping: `docs/tv/DEV_NOTES.md`.
  * `docs/tv/HANDOFF.md` §1 to `AGENTS.md`; §2 to the milestones' **Status** and **Next** lines in `PLAN.md` (what they didn't already say: M18's current status, `M18.3`'s smaller tails, `M18.6`'s note, `M18.7`'s carried items, M24's status), its tools note to `DEV_NOTES.md`; §3–4 to `DEVICES.md`; §5 to `DEV_NOTES.md`; §6 was already this log's entry "The Starts Against the Bar".
  * Where a memory disagreed with `AGENTS.md`, `AGENTS.md`'s decisions of 2026-12-17 won: no ask above 1080p (guarded), app-code pull requests merge after their device check, up to three workers at once.
* **Verification**: each source note and where it went.
  * `tv-device-test-rules`: `AGENTS.md`'s standing rules ("The user's TV and accounts"). Dropped: "the user sends the new port", stale since `adb mdns services` (`DEVICES.md` §2).
  * `tv-free-until-user-says`: `AGENTS.md`. Dropped: "ask before anything above 1080p", replaced by the user's decision of 2026-12-17.
  * `sole-user-no-staged-rollout`, `official-tv-app-no-patch-resign`, `ripper-must-stay-on`: `AGENTS.md`.
  * `tv-crash-needs-power-on-ping-user`: `AGENTS.md` ("A TV that shuts down"). Dropped: sending the port, as above.
  * `merge-when-green`: already `AGENTS.md` rule 3; its devices half in the standing rules. Dropped: "this overrides CLAUDE.md's rule 3", stale since rule 3 says it.
  * `live-above-1080p-panics-gpu-path`: `AGENTS.md`'s "Device sessions" already holds the guard and the 2026-10-31 event; `DEVICES.md` §2 the history. Dropped: the ask, as above, and the notes about `variant/4k-passthrough`'s exemptions (retired).
  * `tv-device-run-notes`: `DEVICES.md` §1–5, §7–8. Dropped: `tool/tv_m16/run.sh`'s package (the tool is gone), the guard's whole-run `Detile` count (`tool/tv_m17/run.sh` counts per 5 s window), `<vm-tv>`'s old QR login, the spike build's `incognito=1` file, and the 5–6 Mbit/s cap's diagnosis (kept only as the Wi-Fi glitch it turned out to be).
  * `tv-adb-server-outside-sandbox`: `DEVICES.md` §2 and §6.
  * `phone-xiaomi-device-notes`: `DEVICES.md` §3. `phone2-device-notes`: `DEVICES.md` §4. `physical-tv-ime-needs-text-editor-view`: `DEVICES.md` §2, "The Keyboard".
  * `bilibili-cdn-567-needs-range`: `DEVICES.md` §7.
  * `official-tv-app-btr-lan-proxy`: `DEVICES.md` §2, "The Official TV App", without the local folder, the repository's owner and the gateway's details.
  * `flutter-sdk-location`: `DEV_NOTES.md` §1, without the path (`CLAUDE.local.md` has it).
  * `tv-release-includes-upstream-sync`: `DEV_NOTES.md` §5, as things stand: the sync off since 2026-11-16, releases by hand, `M25.5` planned. Dropped: the second run behind the sync's bot push and `variant/4k-passthrough` falling a merge behind (the sync is off and the variant retired).
  * `tv-docs-update-status-tables`: `DEV_NOTES.md` §4.
  * `claude-permission-prompts`: `DEV_NOTES.md` §7. Dropped: PR 70's state (merged on 2026-12-04; `.claude/settings.json` is the source).
  * `m17-spike-stash`: not read; dropped as stale (its stashes are gone).
  * `.agents/state/MEMORY.md`'s "Build, Test & Code Gotchas": `DEV_NOTES.md` §2–4. Its "Device & Media Quirks": `DEVICES.md` §2–3.
  * `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh --worktree` pass. No reference to `docs/tv/HANDOFF.md` is left outside `docs/tv/archive/`, this log's older entries and this entry. `.claude/hooks/*.sh` name `.agents/state/HANDOFF.md`, which stays.
* **Next**: the coordinator prunes the memory files and `.agents/state/MEMORY.md`'s moved sections after the merge. New facts go to their home here, not to a harness's memory.

### [2026-12-18] Antigravity Subagent Discovery Note in `AGENTS.md` — Done

* **Status**: ✅ Done. Docs only: no app code changed, no device was used.
* **Files Changed**: `AGENTS.md` ("Local files"), `docs/tv/PROGRESS.md` (this entry).
* **Why**: setup plan step 6 checked `resume` in Antigravity on 2026-12-18. Antigravity loads `AGENTS.md` and `.agents/skills/` automatically, but does not auto-load `.agents/agents/`; it registers each role from its `agent.md` with `define_subagent` when needed.
* **Verification**: `./tool/agents_sync.sh --check`, `./tool/privacy_check.sh --range origin/main`, and CI's **TV analyze and tests** check.

### [2026-12-18] Tooling, Privacy Hooks, CI Workflows & `TvRipperProxyTest` Maintenance — Done

* **Status**: ✅ Done, on `claude/tv-maintenance-tooling-ci`. Tooling, CI, test-helper and docs changes only; no app code changed and no device was used.
* **Files Changed**:
  * Device and patch scripts: `tool/tv_m17/run.sh`, `tool/tv_m17/health.sh`, `tool/tv_m17/layer.py`, `tool/tv_m17/report.sh`, `tool/tv_m12/run.sh`, `tool/tv_m12/postpanic.sh`, `tool/tv_patch.sh`.
  * Privacy checks and agent sync comments: `tool/privacy_check.sh`, `.claude/hooks/privacy_check.sh`, `tool/agents_sync.sh`.
  * CI workflows: `.github/workflows/tv-checks.yml`, new `.github/workflows/tv-pr-privacy.yml`, `.github/workflows/tv-release.yml`, `.github/workflows/tv-sync-build.yml`, `.github/workflows/tv-variant-build.yml`.
  * Kotlin tests and log: `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/tv/PROGRESS.md` (this entry).
* **What Changed**:
  * `tool/tv_m17/run.sh` adds `-a` to its `grep` calls, replaces `date +%s` with `$SECONDS` in the `Detile` window, tracks a `.guard_active` sentinel to report unexpected `adb logcat` drops, logs `dumpsys SurfaceFlinger` adb outages once per outage, resets `w`/`h` per line and catches any `w * h > 1920 * 1080` layer on `CLIENT`, accepts optional hex prefixes in `--list`, and guards `health.sh quick` in `cleanup()`.
  * `tool/tv_m17/health.sh` captures `dumpsys -t 6 media.player` output and `adb_rc` separately and exits `0` on `ok` or `1` on `no answer over adb` or `HANG` in `quick` mode.
  * `tool/tv_m17/layer.py` opens each latency sample with `with open(f)` and guards an empty `fps` list before `min()`. `tool/tv_m17/report.sh` skips reading `summary.txt` and `logcat.txt` when no run folder matches. `tool/tv_m12/run.sh` and `postpanic.sh` add `-a` to `grep`, and `postpanic.sh` handles zero matches under `set -euo pipefail`. `tool/tv_patch.sh` updates its `PLAN_M19.md` reference and exits `1` from `status` when any patch is not applied or conflicts.
  * `tool/privacy_check.sh` adds `--text FILE` (no `#` stripping) and limits `--message FILE` stripping to git's `# Please enter the commit message` / `# --- >8 ---` scissors onward. `.claude/hooks/privacy_check.sh` allows leading env assignments and global git flags before `commit`, adds `gh pr merge`, checks `-F`/`--file` in `commit` mode (`--message`), and checks `--body-file`/`--notes-file`/`--input`/`-F`/`-f` (including `key=@path`) in `post` mode (`--text`) while stripping file path tokens from the command string. `tool/agents_sync.sh` updates its header comment for Antigravity and `coordinator.md`.
  * `.github/workflows/tv-checks.yml` runs `--text` on PR title/body, gates Flutter/Android build-and-test steps on `Detect docs-only pull request` (`scope.outputs.docs_only != 'true'`), updates its Kotlin test comment, and uses `android/**/*.gradle*` across `tv-checks.yml`, `tv-release.yml`, `tv-sync-build.yml` and `tv-variant-build.yml`. New `.github/workflows/tv-pr-privacy.yml` re-checks PR title/body on `edited` without cancelling active `TV analyze and tests` runs.
  * `TvRipperProxyTest` replaces open-loop `Thread.sleep` in `KeepAliveCdn.handle()` with cumulative-deadline pacing, and sets `connectionBps = 280 * 1024` in `aVideoIsFilledAtThePlayersPaceOnceItHoldsEnough` to stay clear of the `floor(256 KiB/s * 2.0 / 64 KiB)` boundary.
* **Verification**: `./tool/tv_patch.sh status` (39 `[APPLIED]`, exit 0); `./tool/agents_sync.sh --check`; `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`; `bash -n` on all modified `.sh` files; `py_compile` and empty-dir smoke test on `tool/tv_m17/layer.py`; privacy self-tests on `--text`, `--message` and `.claude/hooks/privacy_check.sh`; CI `flutter analyze --no-pub --no-fatal-infos` (0 errors/warnings) and `flutter test --no-pub` (560/560 passed); `:app:testDebugUnitTest` (146/146 passed across 10 files) plus two `--rerun-tasks` runs of `TvRipperProxyTest.aVideoIsFilledAtThePlayersPaceOnceItHoldsEnough`; `./tool/privacy_check.sh --range origin/main`.

### [2026-12-18] Agents, Skills & Live-Rule Docs Maintenance — Done

* **Status**: ✅ Done, on `claude/tv-maintenance-agents-docs`. Docs and agent-definition Markdown only; no code or script changed and no device was used.
* **Files Changed**:
  * `AGENTS.md`, `.agents/agents/{tv-worker,coordinator,tv-device-runner}/agent.md`, `.claude/agents/{tv-worker,coordinator,tv-device-runner}.md`, `.agents/skills/{tv-checks,tv-task}/SKILL.md`.
  * `README.md`, `README.en.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (status rows and this entry), `docs/tv/DEV_NOTES.md`, `docs/tv/DEVICES.md`, `docs/tv/PLAYBACK_PARAMETERS.md`.
* **What Changed**:
  * `AGENTS.md` adds parallel `tv-worker` rebase delegation on `PLAN.md`/`PROGRESS.md` conflicts, swaps Checkpoint steps (`TASKS.md` before `HANDOFF.md`), inverts rule precedence so `AGENTS.md` is the single source of truth, names all three `tool/privacy_check.sh` checks, expands the fork-only list (`.agents/`, `.claude/`, `.githooks/`, `AGENTS.md`, `CLAUDE.md`, `.worktreeinclude`, `tool/agents_sync.sh`, `tool/privacy_check.sh`), adds `tool/tv_m20/phone_facts.sh`, updates `M24` timing (`after M18 and M25; M24.2 is done`), and documents `.claude/settings.json`'s three hooks.
  * Agent definitions clarify Antigravity vs Claude Code worktree invocation, docs-only fast path vs Kotlin `JAVA_HOME` <= 25 setup, `/tv-task` carve-outs, parallel rebase retention, `MEMORY.md` promotion at milestone close, TV vs phone cleanup, intermediate vs chain-final runs, and stale `DEVICE_LOCK` reporting; synced to `.claude/agents/` via `./tool/agents_sync.sh`.
  * `.agents/skills/tv-checks/SKILL.md` adds `agents_sync --check`, `privacy_check`, `tv_upstream_hooks`, `./tool/tv_patch.sh status` non-zero exit, and Kotlin test triggers/JDK <= 25; `.agents/skills/tv-task/SKILL.md` adds `tv-worker` mode rules, `PLAN_M19.md` review ID location, draft-early vs ready PR push, and `--text` PR privacy checks.
  * `README.md` / `README.en.md` fix the `Releases` relative link to `https://github.com/liweichen6/PiliPlus-LemonTeaV/releases/latest`; `PLAN.md`, `PROGRESS.md`, `DEV_NOTES.md`, `DEVICES.md`, and `PLAYBACK_PARAMETERS.md` align live rules (active `main` ruleset since 2026-12-17, guarded >1080p runs, `M24` status and `AGENTS.md`/`.agents/skills/` refs, Homebrew JDK 27 / `merge.ours.driver`, `run.sh` outage logs under `${M12_RUNS}/m17-guard-NAME.txt`, and user-set `保存为永久` on `<phone>`/`<phone-2>`).
* **Verification**: `./tool/agents_sync.sh --check`, `./tool/privacy_check.sh --worktree`, `./tool/privacy_check.sh --range origin/main`, and `./tool/privacy_check.sh --text` on the PR title and body (exercising CI's `Detect docs-only pull request` fast path).

### [2026-12-18] Dev Builds Default to In-Memory 无痕模式 on Cold Launch — In Progress (Local Checks Passed; `<physical-tv>` Check Before Merge)

* **Status**: 🔄 In code on `claude/tv-dev-default-incognito`. Local analyze, Flutter tests, and Kotlin unit tests passed; `<physical-tv>` device check runs before merge.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvBridge.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvBridgeRulesTest.kt`, `lib/tv/tv_platform.dart`, `lib/main.dart`, `test/tv_navigation_test.dart`, `docs/tv/DEVICES.md`, `docs/tv/PROGRESS.md` (this entry).
* **What Changed**:
  * `TvBridge` adds `isDevPackage` (`.dev` or `.debug` suffix) and reports `isDevBuild` in `getTvEnvironment`.
  * `TvPlatform.initialize` records `_isDevBuild` even when `PILI_FORCE_TV` is set, and `TvPlatform.applyDevDefaults()` (called from `lib/main.dart` right after `Request.setCookie()`) puts signed-in `.dev`/`.debug` builds into in-memory 无痕模式 (`AnonymousAccount` on `AccountType.heartbeat`, `MineController.anonymity.value = true`, `Request.buvidActive`) without touching Hive storage, so tapping `退出无痕模式` restores `Accounts.main` for the rest of the session and release builds stay untouched.
  * `docs/tv/DEVICES.md` notes the dev-build default under §2 `无痕模式`, §3 `<phone>`, and §4 `<phone-2>`.
* **Verification**: `./tool/tv_patch.sh status` (39 `[APPLIED]`, exit 0), `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`, `./tool/privacy_check.sh`, CI `flutter analyze --no-pub --no-fatal-infos` (0 errors/warnings, 2 pre-existing infos in `lib/utils/update.dart`), CI `flutter test --no-pub` (565/565 passed, including 5 new `TvPlatform` tests), and Kotlin `:app:testDebugUnitTest` (147/147 passed across 11 files, including `TvBridgeRulesTest`); `<physical-tv>` verification pending before merge.

### [2026-12-18] Antigravity Hooks & Handoff Hardening — Done

* **Status**: ✅ Done, on `claude/tv-antigravity-hooks`. No device was used.
* **Files Changed**:
  * `.agents/hooks.json`
  * `.agents/hooks/pre_tool_use.sh`
  * `.agents/hooks/session_start.sh`
  * `.agents/hooks/stop.sh`
  * `.claude/hooks/handoff_reminder.sh`
  * `AGENTS.md`
  * `docs/tv/PROGRESS.md` (this entry)
* **What Changed**:
  * **Antigravity hook config and guardrails**: added `.agents/hooks.json` wiring `SessionStart`, `PreToolUse` (`run_command`, `read_file|view_file`), and `Stop` to three executable scripts under `.agents/hooks/`.
  * **`pre_tool_use.sh`**: always exits `0` with strict JSON (`deny`, `force_ask`, or `{}`). Denies reading `android/key.properties`, `*.jks`, or `*.keystore` via `read_file`/`view_file` or shell readers (`cat|head|tail|less|more|sed|awk|cp|mv|base64|xxd|od|strings|pbcopy|tee`), denies `git push` targeting `main` or `refs/heads/main` (including flag parsing, `-C`, `cd`, refspecs, and bare push on `main`), and denies `adb ... shell ... settings put`. Prompts with `force_ask` on `adb uninstall`, `adb shell pm (uninstall|clear)`, `adb reboot`, `adb shell reboot`, `gh workflow run`, and `gh release (create|edit|delete|delete-asset|upload|download)`. Delegates `run_command` privacy checks to `.claude/hooks/privacy_check.sh` and lets `deny` win over `force_ask`. Per the user's confirmation, `tool/tv_m17/run.sh`, `tool/tv_m12/run.sh`, and `gh pr merge` stay unprompted.
  * **`session_start.sh` and `stop.sh`**: `session_start.sh` injects `HANDOFF.md`, `TASKS.md`, and `DEVICE_LOCK` when `.agents/state/HANDOFF.md` exists (otherwise returns `{}`). `stop.sh` reminds on `NO_TOOL_CALL` when `TASKS.md` is more than 2 s newer than `HANDOFF.md` (unless `continuationActive` is true), and writes or replaces a zero-token `<!-- auto-cutoff-snapshot -->` block in `HANDOFF.md` on non-normal, non-canceled termination reasons.
  * **`handoff_reminder.sh` and `AGENTS.md`**: added the same 2-second grace window to `.claude/hooks/handoff_reminder.sh` and updated `AGENTS.md` to document `.agents/hooks.json` / `.agents/hooks/`, same-batch `TASKS.md` + `HANDOFF.md` updates, and the Antigravity privacy gate.
* **Verification**:
  * `python3 -m json.tool .agents/hooks.json`, `bash -n`, and executable checks passed on all four scripts.
  * Functional temp-directory smoke tests passed: 28 `deny`, 13 `force_ask`, and 15 `{}` cases on `pre_tool_use.sh` (including a dynamically constructed private IP check), `session_start.sh` empty vs populated workspace, `stop.sh` 1 s grace / 5 s `continue` / `continuationActive` / `USER_CANCELED` / double `ERROR` replacement, and `handoff_reminder.sh` exit `0` at 1 s vs exit `2` at 5 s.
  * `./tool/tv_patch.sh status` (`39` `[APPLIED]`), `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`, and `./tool/privacy_check.sh --worktree` passed.
  * CI `flutter analyze --no-pub --no-fatal-infos`: 0 errors, 0 warnings, 2 pre-existing infos in `lib/utils/update.dart`.
  * CI `flutter test --no-pub`: 569/569 passed.
  * Kotlin `:app:testDebugUnitTest -x compileFlutterBuildDebug`: 154/154 passed across 11 files.
* **Next**: Coordinator watches CI and merges PR.

### [2026-12-18] Claude Code Permission Rules Updated — Done

* **Status**: ✅ Done, on `claude/tv-claude-settings-permissions`. No device was used.
* **Files Changed**:
  * `.claude/settings.json`
  * `docs/tv/PROGRESS.md` (this entry)
* **What Changed**:
  * Applied the user-approved `.claude/settings.json` permission update (drafted `2026-12-18`, aligned with the `2026-12-17` standing rules and background subagent commands); `hooks` and all other keys remain unchanged.
  * **`permissions.allow`**: allowed guarded `./tool/tv_m12/run.sh` and `./tool/tv_m17/run.sh` (with and without `ANDROID_SERIAL=*`), safe `-s`/`ANDROID_SERIAL=` `adb` forms (`install -r`, `logcat`, `exec-out screencap`, `shell input keyevent`, `shell input tap`, `shell getprop`, `shell dumpsys`, `shell pidof`, `shell am start`, `shell am force-stop`, `shell uiautomator`), `adb mdns services`, `JAVA_HOME=*` Gradle unit tests, git/gh workflow commands (`branch`, `switch`, `checkout`, `rebase`, `pull`, `merge`, `worktree`, `gh pr ready`, `gh pr edit`, `gh pr comment`), local helper scripts (`./tool/agents_sync.sh`, `./tool/privacy_check.sh`, `./tool/tv_upstream_hooks.sh`), `python3`, and `awk`.
  * **`permissions.ask`**: removed `./tool/tv_m12/run.sh *` and `./tool/tv_m17/run.sh *`, and expanded `-s`/`ANDROID_SERIAL=` variants for `adb uninstall`, `adb reboot`, `adb shell pm clear`, `adb shell reboot`, and `adb shell pm uninstall`.
  * **`permissions.deny`**: expanded `-s`/`ANDROID_SERIAL=` variants for `adb shell settings put`, and added `Bash(adb * input swipe *)` and `Bash(* adb * input swipe *)` to enforce the no-swipe rule.
  * **Local cleanup**: the user also removed blanket `Bash(adb *)` from the gitignored local `.claude/settings.local.json`.
* **Verification**:
  * `python3 -m json.tool .claude/settings.json > /dev/null` passed.
  * `./tool/agents_sync.sh --check` passed.
  * `./tool/privacy_check.sh --worktree` passed.
  * `./tool/tv_patch.sh status`: 39 `[APPLIED]`, exit 0.
* **Next**: Coordinator watches CI and merges PR (no app code changed; no device check needed).

### [2026-12-22] The Order of the Open Work — Recorded in the Plan

* **Status**: ✅ Recorded. Markdown only, on `claude/tv-m27-order`. No code changed, and no device was used.
* **Asked** (the user, 2026-12-22): "record the order in the plan". They accepted an order for M20's bugs, M27, M22 and M21, in five groups.
* **Where it is**: `PLAN.md`, M27's section, "Order of the open work". The Roadmap's M20 and M27 rows, M20's status and Phase 6's order note point there.
* **Taken into tasks**: four Not Scheduled rows moved, each as an "Also" line with what done looks like: the held Select on a 搜索历史 chip (`M27.2`), `R38` (`M27.3`), the danmaku frozen over the failure screen (`M27.9`), and 发评论's button with the 发送弹幕 bar (`M27.12`). Three open findings of `REVIEW.md` have a task now: `R2` part 1 and `R5` items 1–3 (`M27.12`), and `R33` (`M27.13`).
* **Corrected on the way**: the Not Scheduled row for the 搜索历史 chip said that its delete button still works. The chip has none: with the D-pad only 清空 removes history (`M19.10`'s pass, and the code today).
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (ten status rows and this entry), `docs/tv/REVIEW.md` (`R2`, `R5`, `R33`, `R38`).
* **Next**: group 1: `M27.1`, `M27.2` and `M27.3`, then the user's release.

### [2026-12-22] The Order of the Open Work — Two Corrections

* **Status**: ✅ Done. Markdown only, on `claude/tv-m27-updater`. No device was used.
* **M22**: its Roadmap row, its Status and `M22.1`'s row still said that all of it waits on the user's research. Only `M22.2` does, and what follows it, as the order says.
* **Group 2**: it named two phone sessions only. By their own text, `M20.11` (its Steps), `M20.12` (its proposed fix) and `M27.9` (its device check) also need the TV, and the list says so now.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

### [2026-12-23] The Order of the Open Work, and 空降助手's Server

* **Files Changed**: `docs/tv/PLAN.md` ("Order of the open work" in M27's section, the Not Scheduled row for SponsorBlock), this file.
* **The order** (the user, 2026-12-23: "The order works"): PR #176, `M27.12`, a release the user starts, one session on `<phone-2>`, the fixes of `M20.10`, `M20.12` and `M20.11`, `M27.9`, group 3 once the user closes M18, then upkeep, M22 and M21. So `M27.12` moved up from group 4.
* **空降助手** (the user, the same day: "Check it, put the switch to not scheduled for now."): it works on `<physical-tv>` with the default server upstream moved to on 2026-12-15, `https://bsb.prts.cc`. 服务器状态 read 正常, and 3 of 3 videos skipped their marked part by themselves. Not tried: Select on a 手动跳过 prompt. What is still wanted is in the row.

### [2026-12-24] Final `main` Checked on the TV, the User's Phone Session, `v2.2.1-fork.6586`, and Three New Tasks

* **Status**: docs only, on `claude/tv-m20-14-docs`. It records what happened from the evening of 2026-12-23 to 2026-12-24, 01:30 EST. The device work had its own runs; none was made for this entry.
* **Files Changed**: `docs/tv/PLAN.md`, `DEVICES.md`, `REVIEW.md` (`R41`) and this file; `AGENTS.md`, `.agents/agents/coordinator/agent.md` and its copy in `.claude/agents/`.
* **Final `main`** (`567adc574`: PRs #181, #176 and #182 together) **passed its check on `<physical-tv>`** (2026-12-23, 22:53–23:47 EST, 1080p), in two parts with a restart of the TV between them:
  * After the restart, Rewind held 7 s to 0:00 and three quick Rewinds from about 0:07, three times each, and Fast Forward held to the end once: none stopped the video. Three jumps ahead had their picture 0.6 to 0.9 s after the key. No crash or ANR in either part.
  * One start of the app never came up (23:08 EST), before any of its code ran. The next was fine.
  * At 23:16 EST the TV's media service hung. The user restarted the TV at about 23:30 EST. **The cause is found, and it isn't the app**: the preview on Google TV's home screen. Both are in `DEVICES.md` §2, with the hang's early signs and the rules for a run; `R41` points there.
  * A lead for `M27.5`: 3.9 s of still picture after a return from Home, with the loopback's timeout in the log. No link is shown.
* **M18's two gaps**: the user, 23:16 EST: "Keep it closed". That accepts the pipeline's 50 Mbit/s that was never met and the two items of M17's device bar that `M18.7`'s run left out. The ripper's speed is measured again with group 3.
* **The user's phone session** (`<phone-2>`, 2026-12-23, 23:33–23:57 EST; then `<phone>`, 2026-12-24, about 00:07 EST; a dev build of PR #175):
  * `M20.13`: **done**. All five steps passed, 画中画 included: "All working correctly". PR #175 merged at 23:49 EST.
  * `M20.10`: **the cause is found on both phones**. The position never moves; each paused return draws a later picture. On `<phone-2>` it is one frame a return. On `<phone>` it is the next keyframe, 5 s further each time: 10.0 to 55.0 s over ten returns, with the position at 4.6 s. Play then left the picture still for the 12 s it ran. The user on the progress bar: "I seemed to be wrong about the bar". The figures are in the task, and the fix is in progress.
  * `M20.11`: **标准 and 高动态 work.** The videos on which the user heard nothing had no loudness data. "it is working, it's just some videos don't have loudness info". What is left is 播放信息 saying so.
* **`M20.12` corrected**: "M20.12 is about the TV, not phone" (the user, 2026-12-23, 23:20 EST). The task, M20's rows and the order said phone, and don't any more. The older entries in this log stay as they were written.
* **`v2.2.1-fork.6586`** (`b19726948`, three APKs) was published on 2026-12-24 at 00:26 EST, at the user's word. Its code is the checked `567adc574` with PR #175, which the user checked on `<phone-2>`. It is the first release with `M27.18`'s fix, `M27.12` and `M20.13`. It also passed with the narrower permissions of `M27.7`, which is done with it.
* **Three new tasks**, each the user's ask, at the end of group 2:
  * `M20.14`: what the TV's HUD has and the phone's player lacks. A list first; the user picks from it.
  * `M20.15`: 截图 in ExoPlayer. It takes back decision 5 of 2026-12-05 for the screenshot only.
  * `M20.16`: 动态截图 in MP4. An exploration first: cutting the stream without encoding it is the user's idea, and transcoding stays an open option.
* **The order**: `M20.10`, `M20.12`, `M20.11`, `M27.9`, `M20.14`, `M20.15`, `M20.16`, then group 3 and upkeep as they stood (`PLAN.md`, M27's section).
* **The usage limits** (the user, 2026-12-24: "Make it permanent"): the coordinator stops at 90% of the 5-hour limit and 95% of the weekly one. It was 90% for both since 2026-12-17.
* **Figures**: from the coordinator's notes of the night. The counts of paused returns, the times around the still picture and the release's run were read again in the logs and on GitHub for this entry. No analyst has derived `M20.10`'s figures a second time.
* **Verification**: `agents_sync.sh --check` and `privacy_check.sh` exit 0; the tables' columns and the links checked by a script.
* **Next**: `M20.10`'s fix, then its checks on the TV and both phones.

### [2026-12-24] A New Look for the TV Player's HUD Joins Not Scheduled

* **Status**: recorded, not scheduled. Docs only; no app code changed.
* **Files Changed**: `docs/tv/PLAN.md` (a new last row in the Roadmap's "Not Scheduled") and this file.
* **Why**: the user, 2026-12-24: "The TV HUD works but it looks too basic. Add a task to not scheduled to revamp it." The row says what a style has to respect and what was seen on today's HUD.
* **Checked**: `privacy_check.sh` and `agents_sync.sh --check` exit 0. No Flutter tests, since only docs changed.
* **Next**: concept images of a few styles for the user to pick from. The work starts when they have picked one and given it a place in the order.

### [2026-12-24] The Last 10% of the 5-Hour Limit

* **Asked** (the user, 2026-12-24, 20:09 EST): "the 90% limit is meant for you to have enough usage to wrap up existing tasks, hence the "start nothing new". You can estimate if 10% is enough and start tasks." Then: "Also leave a note for other agents like Antigravity for follow this usage rule".
* **What changes**: past 90% of the 5-hour limit the coordinator, in every harness, may start a task when it and the running work, with the check, docs and merge, fit in what's left before the reset. Otherwise, or when it can't tell, it waits. Both limits, and the full handoff at them, stay. At 95% of the weekly limit it still starts nothing new: the words were about the 5-hour limit.
* **Files Changed**: `AGENTS.md` ("Checkpoint / Switch Provider"), which Antigravity and Codex read too; `.agents/agents/coordinator/agent.md` and its copy in `.claude/agents/`; this file.
* **Verification**: `agents_sync.sh --check` and `privacy_check.sh` exit 0. Docs only, no device.

### [2026-12-25] The User's Decisions: 截图 in HDR, 动态截图 in MP4, and When `M28` Starts

* **Status**: written into `PLAN.md`; no code.
* **截图 in HDR 真彩 and 杜比视界**: "It likely needs tone mapping, or use a format that supports brightness info, like jpg with Ultra HDR, or jxr or some others." It's the new `M20.20`, right after `M20.15`. A copy into a PQ bitmap has the frame's real light, at 3 of 3 places of one HDR 真彩 video on `<phone-2>`; Android's own conversion to sRGB is 45 to 68% too dark. So the plan is our own tone mapping and an Ultra HDR JPEG. 杜比视界 hasn't been tried.
* **动态截图 in MP4** (`M20.16`): "Do the re-encode way for now". The exploration's findings are in its section. Cutting the stream can't start where the user picks, only at a keyframe up to 5 s before. Hiding those seconds failed in Google Photos on `<phone-2>`: the hidden part showed at both openings.
* **The HUD's new looks** (`M28`): "Start after.", so after 截图 (`M20.15`, `M20.20`) and 动态截图 (`M20.16`).
* **`M27.5`**: "Merge". **`M27.21` and `M27.22`**: "Merge it, and leave a task in not-scheduled to investigate the sound later". Both are in the entry above.
* **Files Changed**: `docs/tv/PLAN.md` and this file. `HUD_STYLES.md` doesn't say when `M28` starts, so it stays as it is.
* **Next**: `M20.15`.

### [2026-12-26] Not Scheduled Bundle `NS-5`: Tools, CI, Docs Hygiene & `TvExoHeapLog` Lifecycle Tests — In Progress (PR Open)

* **Status**: 🔄 In code 2026-12-26, on `claude/tv-ns-hygiene` (draft PR pending). No device was used (JVM/host tests and docs/CI/tool hygiene only). Skipped `AGENTS.md` (PR #210) and `test/tv_navigation_test.dart` (PR #215) to avoid merge conflicts.
* **Files Changed**: `tool/privacy_check.sh`, `.github/workflows/tv-release.yml`, `android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoHeapLog.kt`, `android/app/src/test/kotlin/com/example/piliplus/tv/exo/TvExoHeapLogTest.kt`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/PLAN.md`, and this file.
* **What changed and why**:
  * **`tool/privacy_check.sh`**: `--range BASE` now validates `git rev-parse --verify "${base}^{commit}"` before running `git diff`/`git log`, exiting 1 with a stderr message on missing or invalid refs instead of silently exiting 0.
  * **`.github/workflows/tv-release.yml`**: added `timeout-minutes` to `prepare` (10), `android` (45), `release` (15), and `untag` (10) (`checks` is a reusable workflow call, where GitHub Actions disallows `timeout-minutes`). Pinned `actions/checkout` (`3d3c42e5aac5ba805825da76410c181273ba90b1 # v7`), `actions/setup-java` (`b6effb05e454b25005698d916606bdc6ffcbf961 # v5`), `actions/upload-artifact` (`cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7`), and `actions/download-artifact` (`9000827ccba6bdab643e8b6fd33ac0654aef8333 # v8`); left `subosito/flutter-action` untouched.
  * **`TvExoHeapLog` lifecycle tests**: added an `internal constructor` seam to `TvExoHeapLog.kt` (public constructor unchanged, `TvExoPlayer.kt` untouched) because `Activity.getApplication()` and `Handler.postDelayed`/`removeCallbacks` are `final` in the Android stub jar. Added 4 unit tests in `TvExoHeapLogTest.kt` covering release-mode `start()` no-op, `stop()` unregistration + timer cancellation + idempotence, `onActivityStopped`/`away 3s`/`away 10s`/`onActivityStarted` buffer readings and cancellation, and ignoring other activities plus `onActivityDestroyed` `by=app`/`by=android`.
  * **Docs drift fixes**: updated `docs/tv/ARCHITECTURE.md` §1.2 (`32` upstream Dart files `+551 / −69` and a row for `utils/page_utils.dart`) and §2.1 (`_TvFocusRingPainter(this._ring) : super(repaint: _ring)`); added a 2026-12-26 follow-up to `docs/tv/REVIEW.md` (`803` Dart tests, `307` Kotlin tests, `32` upstream Dart files) and corrected `R6` for `tv_navigation.dart`'s `_isPressKey` Space handling; updated `docs/tv/README.md` and `docs/tv/README.en.md` to list all 13 files in `tv/exo/` (root `README.md` and `README.en.md` do not list `tv/exo/`).
* **Verification**:
  * `bash -n tool/privacy_check.sh` passed; `--range origin/main` exited 0; `--range does-not-exist-ref` printed `privacy_check.sh: invalid or missing base commit 'does-not-exist-ref'` and exited 1.
  * `yaml.safe_load` validated `.github/workflows/tv-release.yml` (`prepare: 10`, `android: 45`, `release: 15`, `untag: 10`).
  * `./tool/tv_patch.sh status`: 39/39 applied. `./tool/agents_sync.sh --check`: clean.
  * `flutter analyze --no-pub --no-fatal-infos lib test`: exit 0 (0 errors, 0 warnings, 66 infos).
  * CI Dart test suite: **803/803 passed** across 17 test files.
  * Kotlin JVM unit tests (JDK 25): 307 total across 19 classes, all 8 `TvExoHeapLogTest` passed. During parallel execution with `flutter test`, `TvRipperProxyTest.aVideoIsFilledAtThePlayersPaceOnceItHoldsEnough` hit a timing assertion (`paced at 270336.0 B/s`); re-running it alone passed cleanly (`BUILD SUCCESSFUL`).
* **Next**: review/merge once CI is green. No device run required for this bundle.

### [2026-12-26] Not Scheduled (`NS-1`): Keep Media Controls Playing After Back From a Stacked Video — In Code

* **Status**: 🔄 In code 2026-12-26, on `claude/tv-ns-media-session-playing`. No device was used: `<phone-2>` check pending.
* **Files Changed**: `lib/services/audio_handler.dart`, `test/tv_audio_handler_dispose_test.dart`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, and this file.
* **What changed and why**:
  * In `VideoPlayerServiceHandler.onVideoDetailDispose`, guarded the `playbackState.add(playbackState.value.copyWith(processingState: .ready, playing: false))` call behind `if (isPlaying?.call() != true && PlPlayerController.getPlayerStatusIfExists() != .playing)`.
  * Previously, popping a stacked video page unconditionally wrote `playing: false` over the underlying video's active media session state even when it was still playing. It still restores `_item.last` and sets `playing: false` when paused or when no player is playing.
  * Documented the upstream hook in `docs/tv/ARCHITECTURE.md` §1.2 and added unit tests in `test/tv_audio_handler_dispose_test.dart`.
* **Verification**: `/tv-checks` run on this branch (see PR checks).
* **Next**: check on `<phone-2>` (open a video, open a stacked video over it, press Back while playing, and verify `dumpsys media_session` stays `PLAYING(3)` with the first video's metadata restored), then mark `NS-1` done.

### [2026-12-26] Not Scheduled (`NS-1`): Media Controls Check Passed on `<phone-2>` — Done

* **Status**: ✅ Done 2026-12-26, on `claude/tv-ns-media-session-playing` (PR #217). Checked on `<phone-2>`.
* **Files Changed**: `docs/tv/PLAN.md` and this file (recording the `<phone-2>` check for `b51759030`).
* **Device check (`2026-12-26`, `<phone-2>`, `android-arm64`, Awake, volume `0`, 无痕模式 ON)**:
  * **后台播放**: initially OFF, turned ON for the test, restored OFF and read back at the end.
  * **Try 1/2** (`BV1kMxM6FECM` V1 `PLAYING(3)` → `BV1NGZtBwELa` V2 `PLAYING(3)` → `KEYCODE_BACK`): `+0.4 s` `BUFFERING(6)` with V1 metadata restored (never flashed `PAUSED(2)`); `+2.4 s` `PLAYING(3)` (`position=9136`, Pause action present); `KEYCODE_MEDIA_PAUSE` paused cleanly (`PAUSED(2)` at `13770`).
  * **Try 2/2**: `+0.5 s` `BUFFERING(6)` with V1 metadata restored and identical `updated=4983800655` (`playbackState` untouched); `+2.5 s` `PLAYING(3)` (`position=17258`); `KEYCODE_MEDIA_PAUSE` paused cleanly (`PAUSED(2)` at `19135`).
  * **Paused negative control (1/1)**: V1 `PAUSED(2)` (`13770`) → V2 `PLAYING(3)` → Back: `+0.4 s` and `+2.9 s` both `PAUSED(2)` (`13770`) with V1 metadata.
  * **Logcat**: `0` app errors/exceptions/crashes (single PID).
* **Verification**: `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh --range origin/main`.
* **Next**: merge PR #217 once checks are green.

### [2026-12-26] Not Scheduled (`NS-2`): 线程撕裂者 Rescues Silent Head-of-Line Piece Before 8 s Timeout — In Code

* **Status**: 🔄 In code 2026-12-26, on `claude/tv-ns-ripper-head-rescue`. No device was used: `<physical-tv>` check pending.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/tv/ripper/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/tv/ripper/TvRipperProxyTest.kt`, `docs/tv/PLAN.md`, and this file.
* **What changed and why**:
  * Previously, while `pace.holds(GATHER_AHEAD)` (10 s) was true, `race()` never triggered `Silent()` rescue even for the piece at `line.first()` that the player's HTTP socket is waiting on, letting silent copies run into `watch()` timeouts (8.3–9.8 s when combined with pacing; `M27.5` reader note).
  * Added `HEAD_SILENT_MS = 5000.0` ms, `allowTrickling: Boolean = true` on `allSilent(...)`, and `hasUntried: Boolean = false` on `race(...)` (passed as `tried.size < limit` from `download()`).
  * In `race()`'s `waiting.isEmpty()` check (running on `TvRipperThreads.loop`, where `track.line` is owned and `Line.first()` reads a `ConcurrentLinkedQueue`):
    * When `!pace.holds(GATHER_AHEAD)`: unchanged (`max(SILENT_MS, headMs * 3)`, `allowTrickling = true`).
    * When `pace.holds(GATHER_AHEAD)` and non-head (`feed == null || track.line?.first() !== feed`): no rescue (keeps zero extra CDN churn and keeps looping every 250 ms for `M27.5`).
    * When `pace.holds(GATHER_AHEAD)` and head-of-line with untried nodes left (`hasUntried`): rescue with `Silent()` after `max(HEAD_SILENT_MS, headMs * 3)` with `allowTrickling = false`, so bytes arriving within 5 s never trigger a rescue and silent heads move to untried nodes before `watch()`'s 5.5 s first-byte timeout and Media3's 8 s read timeout.
    * When no untried nodes remain (`!hasUntried`): no `Silent()` churn.
* **Verification**:
  * Added `headStallAt`/`headStallMs`/`headStallEvery` to `KeepAliveCdn` and 3 deterministic JVM tests in `TvRipperProxyTest`:
    * `aPacedHeadPieceSilentOnItsFirstTwoNodesRescuesWhileANonHeadPieceStaysPaced`: head piece rescued from latest silent copy in `4_750..5_499 ms` (before `watch()`'s 5.5 s timeout) and completed in `< 7_000 ms` (`6.825 s` test wall time), while the non-head piece behind it stayed un-rescued.
    * `aPacedHeadPieceReceivingBytesWithinHeadSilentWindowDoesNotRescue`: steady `40 KiB/s` head piece (~6.4 s total, below `TRICKLE_MAX_BPS`, never silent for 5 s) completed with `0` requests to `c` or `d` (`7.503 s` test wall time).
    * `aPacedHeadPieceWithNoUntriedNodesDoesNotRescueEarly`: 2-node pool waited for `watch()`'s `>= 5_500 ms` timeout before round 1 retry (`6.488 s` test wall time).
  * Full Kotlin unit test suite (`./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug`, JDK 25): `306/306` passed, `0` failed, `0` skipped. `./tool/tv_patch.sh status` (`39/39` applied), `./tool/agents_sync.sh --check`, and `./tool/privacy_check.sh --range origin/main` passed.
* **Next**: check on `<physical-tv>` (normal 1080p/4K playback with 线程撕裂者 on: verify no extra CDN churn on non-head paced pieces and clean recovery without Media3 8 s loopback read timeouts when mirrors stall).

### [2026-12-26] Not Scheduled (`NS-2`): Guarded 4K DV and 4K60 AVC Checks Passed on `<physical-tv>` — Done

* **Status**: ✅ Done 2026-12-26, on `claude/tv-ns-ripper-head-rescue` (PR #219). Checked on `<physical-tv>`.
* **Files Changed**: docs only in this merge commit (`docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`). Code changes are in `21b1a887a` (see the "In Code" entry above).
* **Device check (`2026-12-26`, `<physical-tv>`, `android-arm` dev build `21b1a887a`)**:
  * **4K DV (`BV1NGZtBwELa`, 91 s guarded)**: `c2.mtk.dvhe.st.decoder`, `hwRender:1, gdec:0`, `DEVICE` (`0x10860000`, `3840x2160`), `0` guard stops, `firstFrame 4826 ms`, 3 seeks (`+10/+10/-10 s`) `1022–2128 ms`, `dropped=0`, `loadError 0`, `TvRipper` warn/err `0`, `0` read/HTTP timeouts, `0` rebuffers, `0` `MediaCodec::reclaim` / `cannot dequeue buffer -19`, `health.sh quick` `ok 0.08 s`.
  * **4K60 AVC (`BV1kMxM6FECM`, 90 s guarded)**: `c2.mtk.avc.decoder`, `hwRender:1, gdec:0`, `DEVICE` (`V0_BT709`, `3840x2160`), `0` guard stops, `firstFrame 945 ms`, 2 forward seeks (`+10/+10 s`) `1623 ms` and `615 ms` (`0` drops after either), `loadError 0`, `TvRipper` warn/err `0`, `0` timeouts, `0` rebuffers, `0` `MediaCodec::reclaim` / `-19`, `health.sh quick` `ok 0.08 s` (`75` drops total: `55` during initial `20x LEFT` runway loop seeking to `0`, `+20` during 30 s steady 4K60 play).
  * **Caveat**: plain dev build logs no synthetic stall test, so the silent-head rescue path itself rests on the 3 deterministic JVM tests (`TvRipperProxyTest`).
  * **Restore**: restored `M28.3` (`ecda6f1f7`) back on `PiliPlus TV dev`, `health.sh quick` `ok 0.15 s`, TV `Asleep`.
* **Verification**: `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh --range origin/main`.
* **Next**: merge PR #219 once checks are green.

### [2026-12-26] App-Wide Non-HUD Copy & Naming Polish (Piece A) — Done

* **Status**: ✅ Done 2026-12-26, on `claude/tv-copy-polish`. No device was used.
* **Files Changed**: `lib/services/thread_ripper/ripper_settings.dart`, `lib/tv/tv_exo_settings.dart`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_capabilities.dart`, `lib/tv/tv_exo_support.dart`, `lib/tv/tv_exo_hud_text.dart`, `lib/tv/tv_exo_picks.dart`, `lib/tv/tv_exo_view.dart`, `test/tv_exo_hooks_test.dart`, `test/tv_exo_player_test.dart`, `test/tv_player_hud_test.dart`, `docs/tv/ARCHITECTURE.md`, and this file. No persisted keys changed, and `docs/tv/PLAN.md` and `docs/tv/HUD_STYLES.md` were left untouched.
* **What changed and why** (the user's wording polish):
  * `线程撕裂者` subtitle drops the internal version number (`多节点并发下载音视频，减少缓冲卡顿；下次加载视频生效`). `线程撕裂者：自动并发数` (moved above manual, `（推荐）` moved into the subtitle) and `线程撕裂者：手动并发数` (renamed from `并发数`) read clearly as a pair. Custom host prompts spell `B 站媒体节点` / `B 站媒体服务器地址`.
  * `适配电视的图像比例「自动」` is shortened to `适配电视自动比例` (key `tvExoWidenNonWide` unchanged).
  * `显示器` is unified to `屏幕` in `解码能力` (`屏幕 HDR`, `屏幕` section) and refusal strings (`屏幕未报告…`).
  * `此播放器只…` is replaced with `ExoPlayer 仅…` in `音量均衡` help, custom dialog, and `whyOff`.
  * `播放信息` row 5 changes `视频解码器` to `视频解码` to match `音频解码`; `解码能力`'s `视频解码器` / `音频解码器` sections stay unchanged.
  * Quality and codec switch toasts change `已变为` to `已切换为`.
  * Failure screen remote hint changes `按确认键重试` to `按 OK 重试`.
* **Verification**: `./tool/tv_patch.sh status` (`39/39` applied), `./tool/agents_sync.sh --check`, `./tool/privacy_check.sh --worktree`, `flutter analyze --no-pub --no-fatal-infos lib test` (`0` errors, `0` warnings, `66` infos), and CI `flutter test` (`806/806` passed).
* **Next**: merge once CI is green.

### [2026-12-28] CI & Workflow: Local `/tv-checks` PR Gate + Fast GitHub Hygiene Check — Done

* **Status**: ✅ Done 2026-12-28, on `claude/tv-ci-local-pr-gate` (PR `#227`; `AGENTS.md` rules 2–3 approved by the user). Docs and workflow only; no app code changed and no device was used.
* **Files Changed**: `.github/workflows/tv-checks.yml`, `AGENTS.md`, `.agents/skills/tv-checks/SKILL.md`, `.agents/skills/tv-task/SKILL.md`, `.agents/agents/{coordinator,tv-worker}/agent.md`, `.claude/agents/{coordinator,tv-worker}.md`, `docs/tv/PLAN.md`, `docs/tv/DEV_NOTES.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, and this file.
* **What changed and why**:
  * **`.github/workflows/tv-checks.yml`**: kept job ID `tv-checks` and name `TV analyze and tests` so the existing `main: PR and TV checks` ruleset stays satisfied in ~10 s with zero GitHub Settings changes. Removed `Detect a docs-only change` and gated the 7 Flutter/Dart/Kotlin steps on `if: github.event_name != 'pull_request'`, so PRs run only `agents_sync` and `privacy_check`, while `workflow_call` (`tv-release.yml`) and `workflow_dispatch` keep the full clean-room Linux analyze, Dart tests, and Kotlin tests (blocking releases on failure).
  * **Oversight rules and agent docs**: updated `AGENTS.md` (rules 2–3, standing rules summary, "Checks"), `.agents/skills/{tv-checks,tv-task}/SKILL.md`, `.agents/agents/{coordinator,tv-worker}/agent.md` (synced to `.claude/agents/` via `./tool/agents_sync.sh`), `docs/tv/PLAN.md`, `docs/tv/DEV_NOTES.md`, `docs/tv/README.md`, and `docs/tv/README.en.md` so code/test PRs require local `/tv-checks` (with Kotlin `testDebugUnitTest` without `--no-daemon` whenever `android/` or `pubspec.yaml` changes) plus the fast GitHub PR check (and device check for app code).
* **Verification**: YAML parsed with both Ruby and Python; `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh --range origin/main` passed; PR title and body checked with `./tool/privacy_check.sh --text`; GitHub `TV checks/TV analyze and tests` passed in 11 s on the draft PR.
* **Next**: merge PR `#227` once the amended commit's fast GitHub PR check is green.

### [2026-12-28] Repo, CI & Agent Harness Hygiene — Done

* **Status**: ✅ Done 2026-12-28, on `claude/tv-repo-agent-hygiene`. Edits oversight files (`.claude/settings.json`, `.agents/hooks/pre_tool_use.sh`, `AGENTS.md`), so submitted for user review before merge. No app code changed and no device was used.
* **Files Changed**: `.gitignore`, `.github/workflows/tv-pr-privacy.yml`, `.github/workflows/tv-checks.yml`, `.claude/settings.json`, `.agents/hooks/pre_tool_use.sh`, `.agents/agents/tv-worker/agent.md`, `.agents/agents/coordinator/agent.md`, `.claude/agents/tv-worker.md`, `.claude/agents/coordinator.md`, `.agents/skills/tv-task/SKILL.md`, `tool/tv_vk.py`, `tool/tv_uhdr_apart.py`, `AGENTS.md`, `docs/tv/DEV_NOTES.md`, `docs/tv/README.en.md`, `docs/tv/README.md`, and this file.
* **What changed and why**:
  * **`.gitignore`**: added `!/android/app/src/test/` and `!/android/app/src/test/**` after `!/test/**` so new Kotlin tests no longer need `git add -f`.
  * **`.github/workflows/tv-pr-privacy.yml` & `tv-checks.yml`**: pinned `actions/checkout` and `actions/setup-java` to the exact SHAs used in `tv-release.yml`; split `Setup Java` and `Run TV Kotlin tests` out of `tv-checks` into a parallel sibling job `tv-kotlin-tests` (skipped on `pull_request`), keeping job ID `tv-checks` and name `TV analyze and tests` unchanged so the `main: PR and TV checks` ruleset stays satisfied in ~10 s.
  * **`.claude/settings.json`**: removed obsolete `Bash(./tool/tv_upstream_hooks.sh *)` (deleted in `M27.7`) and unsafe `Bash(./tool/tv_patch.sh revert)` (standing rule: patches stay applied on the Mac); replaced broad `input swipe` denies with TV-only (`ip:port`, `*:*`) deny rules and added USB-targeted (`-d`, `-s`, `ANDROID_SERIAL=`) `input swipe` allow rules.
  * **`.agents/hooks/pre_tool_use.sh`**: added TV-only (`ip:port`) `adb shell input swipe` `"deny"` parity (including input-source variants, quoted wrappers, `-d`/`-s` flag handling, and `ANDROID_SERIAL` tracking across segments/env), leaving USB phone swipes allowed while keeping `settings put`, `pm uninstall/clear`, and `reboot` unconditional.
  * **Agent definitions & sync**: changed Antigravity worker workspace mode from `Workspace: "share"` to `Workspace: "branch"` in `.agents/agents/tv-worker/agent.md`; added standalone `gh pr merge` and post-merge worktree/branch cleanup guidance to `.agents/agents/coordinator/agent.md`; ran `./tool/agents_sync.sh` to update `.claude/agents/`.
  * **Helper scripts**: promoted `tool/tv_vk.py` (`uinput` held-key helper) and `tool/tv_uhdr_apart.py` (Ultra HDR JPEG gain-map inspector) from `.scratch/`, updating only the script names in their top usage docstrings.
  * **Docs & `AGENTS.md`**: removed stale `git add -f` guidance, documented parallel `tv-kotlin-tests`, SHA-pinning, and `adb shell input swipe` deny parity, and conservatively trimmed historical milestone parentheticals and duplicate archive lists in `AGENTS.md` without altering any rule, standing rule, decision date, active file path, or hook instruction.
* **Verification**: `git check-ignore`, Ruby and Python YAML parsing, `python3 -m json.tool`, `python3 -m py_compile`, `bash -n`, synthetic JSON payload tests for `.agents/hooks/pre_tool_use.sh`, `./tool/agents_sync.sh --check`, and `./tool/privacy_check.sh`.
* **Next**: user review of the oversight file changes before merging.

### [2026-12-28] Plan Update: Promoted `M20.22`–`M20.25` and `M29.1`

* **Status**: ⏳ Planned. Docs only: no app code changed and no device was used.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/progress/M29.md` (new), `docs/tv/INDEX.md`, and this file.
* **What changed**: at the user's request, promoted `M20.22` (DV Profile 5/8 and HLG `截图`), `M20.23` (route WebP `动态截图` through `线程撕裂者`), `M20.24` (failure-screen controls, `正在刷新链接…` spinner overlap, and fullscreen `画质` switch stretch), `M20.25` (`<phone>` `后台播放` return audio gap, `F2`), and new Milestone `M29` (`M29.1`, four TV D-pad focus and held media-key polish items) from "Not Scheduled" / follow-ups into `PLAN.md`.
* **Next**: both `<phone>` and `<phone-2>` are currently unplugged, so phone-gated PRs (`M20.22`–`M20.25`) will hold after local `/tv-checks` and fast CI until plugged in; `M29.1` checks on `<physical-tv>`.

### [2026-12-28] Repository maintenance (`Codex port`) — Done

* The user asked for Codex support with as much shared across providers as possible. The same four role sources now produce Claude and Codex files. Codex workers verify an explicitly assigned worktree and branch.
* Shared the session logic across all three providers and the command policy between Antigravity and Codex. Kept Claude permissions intact. Added Codex GitHub payload checks, an interruption snapshot and [setup instructions](../DEV_NOTES.md#agent-setup). The user reviews the project hooks in Codex before activation.
* The sync and privacy checks passed. All 10 agent tests passed, including simulated blocked operations, drift, startup and recovery. All 39 patches were applied. Flutter analysis found 73 infos, no warnings or errors. All 906 Dart tests passed. No app or Android changes. No device was used.

### [2026-12-28] Repository maintenance (`Codex dispatch`)

* The user requested two Codex shell exceptions for checks and releases on `main`. Each release needs its own explicit request. The guard checks the command, working directory and origin.
* The regression tests simulate dispatches and refusals with a mock remote. No workflow or device is needed.

### [2026-12-29] Not Scheduled (`NS-6`) — Dim 动态照片 saves in 动态截图

* The user reports low brightness and loss of HDR 真彩 or 杜比视界 in 动态照片. Standalone MP4 looks right. Added the fix to the plan and status matrix. It remains unscheduled.
* The [`M20.21` phone check](../archive/PROGRESS_M20.md#2026-12-28-milestone-m20-task-m2021-phone-motion-photo-check--done) found an SDR cover and HDR video in one file. The dialog refused 杜比视界 Profile 5. Check the cover and moving picture separately against the same scene, with standalone MP4 and SDR as controls.
* Docs only. Checked the earlier results and task ID. No device was used and the cause remains unverified.

### [2026-12-29] Not Scheduled (`NS-6`) — 动态截图 opening format and durations

* The user added two requests to the brightness fix. Open 动态截图 in MP4 each time and offer `3 秒`, `5 秒` and `10 秒` in both MP4 and 动态照片.
* Checked `lib/tv/tv_clip_dialog.dart`. MP4 offers 5 and 10 seconds, and 动态照片 offers 3 and 5. The first preset sets the initial duration. Keep MP4 at 5 seconds and 动态照片 at 3 when adding the missing presets.
* Docs only. The task remains unscheduled. No device was used.

### [2026-12-29] Not Scheduled (`NS-6`) — Preserve HDR in 动态照片

* The user wants HDR preserved in both the cover and the moving picture. The cover can use JPEG Ultra HDR and the video can use a different encoding from the standalone MP4. A silent switch to SDR fails the check.
* Updated the plan and status row. Check the gain map if used and compare the extracted video with the standalone MP4. The cause of the dim picture remains open.
* Docs only. Roadmap tests and privacy checks passed. No device was used. The task remains unscheduled.

### [2026-12-29] Not Scheduled (`NS-6`) — MP4 on long press and an Ultra HDR 动态照片 cover

* **Status**. Local candidate on `claude/tv-ns6-sol`. No device was used.
* **Changes**. 动态截图 opens in MP4 on Android phones and tablets. MP4 starts at 5 秒 and 动态照片 at 3 秒. Both offer 3, 5 and 10 秒. A format switch keeps a segment the user has edited. WebP retains its settings and the original playback state.
* **Cover**. The previous path requested an 8-bit JPEG cover for every clip. The earlier `M20.21` run extracted a BT.2020 Main 10 PQ movie beside a plain JPEG. The new path uses Media3 to extract the opening frame of the completed HDR clip on Android 14 or later. The JPEG and movie share one XMP directory with the gain map between them. The packer fixes the MPF image size and offset. Android must decode a gain map from the finished file before saving.
* **Video**. The same MP4 writer still supplies the movie. Before packing an HDR clip, check the output track for BT.2020, the requested transfer and HEVC Main 10 with 10-bit samples. Refuse a missing HDR picture or cover explicitly. The existing 杜比视界 Profile 5 refusal and Profile 8 HDR base-layer checks still apply.
* **Local checks**. The focused dialog tests covered all six format and duration pairs, a refused HDR cover, WebP, cancel and resume. JVM tests checked MPF offsets on each side of XMP, both byte orders, the gain map payload and the complete movie. In host tests the compiled packer combined a synthetic Display P3 JPEG and a 64×64 gain map with each HEVC fixture. `tool/tv_uhdr_apart.py` decoded the gain map. XMP listed Primary, GainMap, MotionPhoto in order. Both extracted movies matched the input bytes. Both decoded with ffmpeg. ffprobe showed HEVC Main 10, BT.2020 primaries, BT.2020 non-constant matrix and the source transfer in each. The HLG fixture signals HLG through SEI.
* **Pending**. On `<phone>`, check all six saves, gain map decoding after the album copy, and profile, colour, transfer, brightness and playback against matching MP4 frames. Check SDR, HDR 真彩 and 杜比视界 by profile. Separate cover and motion in MIUI Gallery and Google Photos. The effect of each gallery on moving-picture brightness remains unknown.

### [2026-12-29] Not Scheduled (`NS-6`) — ISO gain maps in 动态照片

* The user chose the MP4-first implementation on `claude/tv-ns6-sol`. This follow-up changes only tests and documentation.
* All 10 `TvClipMotionTest` tests passed. A synthetic JPEG with ISO 21496-1 and ICC segments and no primary XMP exercises insertion of the motion photo directory. The test checks both MPF image sizes, the gain map offset and the directory lengths. It compares the metadata, gain map and HDR movie byte for byte.
* Phone and gallery checks remain open. The JVM test checks packing only.

### [2026-12-30] Not Scheduled (`NS-6`) — Restore playback when WebP has no video track

* Switching to WebP could leave playback paused if the DASH data or video list was missing or empty. Check the available qualities before opening WebP. Resume once if 动态截图 paused playback. A direct WebP request leaves playback alone when no video is available.
* All 58 focused Dart tests passed. Widget tests selected WebP with missing DASH data, a missing video list and an empty list, both playing and paused. They checked for exceptions, unwanted exports and extra play calls. Phone checks remain open.

### [2026-12-30] Not Scheduled (`NS-6`) — 动态截图 exports and gallery playback on `<phone>`

* **Exports**. On the Xiaomi phone, `9c65eaaf4` saved 4K PQ in MP4 and 动态照片 at 3 秒, 5 秒 and 10 秒. On `960ab40fc`, cancelling WebP resumed playback at 9,633 ms from 9,632 ms. The second run added one 5 秒 PQ pair, two 5 秒 SDR pairs and two 3 秒 HLG pairs.
* **杜比视界**. One HLG pair used the base layer of Profile 8 (`dvh1.08.06`). The other reported `hvc1`, which did not establish a Dolby Vision profile. Profile 5 remained disabled for 动态照片.
* **Saved files**. Two independent analyses agreed on all eight pairs. The embedded movie and standalone MP4 had identical video and AAC track hashes in each pair. The complete MP4 files differed. All six HDR gain maps decoded from the saved 动态照片.
* **Covers**. MIUI Gallery and Google Photos both requested an HDR ratio of 5 for isolated PQ and HLG covers. This measures the display request. It does not establish the brightness of the moving picture.
* **Playback**. Two independent readings of 24 captures confirmed that the SDR cover settled and both galleries played the 1080p moving picture. Google Photos also played the standalone MP4. MIUI Gallery offered no handler for standalone MP4 on this phone.
* **Open**. Compare brightness and colour during actual 4K HDR motion playback against the matching standalone MP4. The Xiaomi phone lacks the video-plane signals used by the TV playback guard. The 1080p captures leave 4K HDR playback unverified.

### [2026-12-30] Not Scheduled (`NS-6`, `NS-7`) — 动态照片 picture quality

* The user closed `NS-6` with PR #255 and requested a separate follow-up. The appearance of 4K HDR motion remains unverified.
* `NS-7` will compare the cover and moving picture separately with both the standalone MP4 and the original video at matching timestamps. It will distinguish file differences from how each gallery displays them.
* Only the plan and progress records changed. No device was used.

### [2026-12-30] Repository maintenance (`Post privacy`)

* The shell hook recognizes `gh -R` and `gh --repo` on posts and API writes. It rejects malformed input. Posts use the hook checkout’s scanner and denylist while relative body files resolve from the command directory.
* Tests exercise both provider wrappers and the shell hook with synthetic text, including a review file outside Git and a read-only API call. No commands in the test payloads run. No device was used.
* Regression tests cover spaces before a post file, API fields that reference a file and quoted Git working directories. Both clean and marked files are checked in a disposable repository.

### [2026-12-30] Repository maintenance (`Review workflow`)

* The user chose one fresh native reviewer for covered changes. A stronger reviewer can help on difficult work. The coordinator reassesses scope after two substantive rounds. Rule 3 still applies.
* Removed the model routing helper and its tests. Cross-family review remains a manual option subject to isolation checks. Smoke checks use one runner. Blind analysis is reserved for consequential or disputed performance figures.
* Updated the coordinator and generated roles. Verification covers role sync, the remaining hook and repository tests, privacy, analyze and Dart tests. No device was used.

### [2026-12-30] Repository maintenance (`Antigravity roles`)

* Four subagents declare their tools. The worker can edit files and run commands in its assigned linked worktree. The reviewer requests only file reads. The analyst and device runner request reads and shell access.
* The file hook checks signing paths on reads, views, edits and writes. Tests cover ordinary files, missing paths, normalized paths and a symbolic link. Role sync and local TV checks cover the remaining changes. No device was used.
* Antigravity CLI 1.6.6 listed only the coordinator. A disposable copy without `mainAgent: false` listed all five roles. The user applies the grants. Desktop discovery, actual tool access and hook enforcement still need verification.

### [2026-12-30] Repository maintenance (`Hook follow-up`)

* The privacy hook uses the existing command splitter to distinguish Git prefixes from quoted prose. The hook looks for a `cd` command before the post, including after a status check or a comment. It handles attached `-F` arguments and quoted API field filenames.
* Signing file checks now cover spaces in filenames across shell and file tools. Tests use synthetic markers and exercise Antigravity’s `Path` key. Local TV checks cover the full change. No device was used.
* Moved three status rows to repository maintenance and aligned the worker setup instructions with the linked worktree procedure.
* Regression tests also cover blank lines and comments before a directory change and post text that repeats a filename. Attached `-F` arguments are checked as shell tokens so examples within prose do not cause file reads. The hook checks both the named path and its resolved target before reading a message or post file.

### [2026-12-31] Not Scheduled (`NS-7`) — 动态照片 covers and embedded video

* **Motion.** Across eight saved pairs, FFmpeg `framemd5` matched all 2,142 decoded YUV frames to standalone MP4. FFprobe matched timing, color and HDR metadata in four 4K PQ, two 4K HLG and two 1080p SDR pairs. One HLG pair came from a 杜比视界 Profile 8 base layer. The exports carried no dynamic Dolby Vision metadata. The app refused Profile 5 for 动态照片.
* **Covers.** All eight XMP timestamps pointed to frame zero, also the best image match. The six HDR covers used an sRGB base and a grayscale gain map with 0–2.30 stops, gamma 1 and zero offsets. The comparisons below estimate linear luminance from the files at full gain with 203-nit SDR white. Actual screen brightness depends on the player and display.
* **PQ.** Independent conversions using raw 10-bit samples and FFmpeg scaling agreed at both distinct starts. Mean cover and video luminance was about 3.6 vs 5.7–5.8 nits and 20 vs 57–59 nits. Even clipping the brighter video frame to 1,000 nits gave a mean near 35. Pixels in its 10–203 nit band averaged 57 nits in the video and 36 on the cover. The difference varies by scene and tone.
* **Controls.** With a 1,000-nit HLG peak and gamma 1.2, the bright cover and video averaged about 101 and 100 nits. The dark Profile 8 base layer pair averaged 0.51 and 0.58. Both SDR pairs had close means under sRGB.
* **Galleries.** The user approved a 4K exception only for these local clips on `<phone>`. MIUI Gallery and Google Photos played moving 3840×2160 video in all three HDR pairs. The video layers reported PQ or HLG, matching standalone playback in Google Photos. MIUI Gallery had no standalone MP4 handler. Both galleries requested an HDR ratio of 5 for settled HDR covers. Google Photos autoplayed on open. The PQ cover looked darker after the video layer disappeared. Layer metadata cannot establish displayed brightness or color parity.
* **SDR and cleanup.** Google Photos played the standalone SDR video. Its 动态照片 briefly showed a video layer. MIUI Gallery's SDR result was inconclusive this time. The run kept media muted, removed all eight test entries and restored the phone afterward.
* **Open.** Public playback data confirmed the source IDs but offered only lower resolutions. No segments were downloaded through the public API. An authenticated comparison of the same renditions at matching times remains open. Keep standalone MP4 unchanged.

### [2027-01-01] Not Scheduled (`NS-8`) — Phone playback briefly lags behind 弹幕 on speed changes

* **User report.** While playing at 1×, long-press the screen. The 3× indicator appears at the top and 弹幕 speeds up right away. Video and audio take a moment to reach 3×. Release the screen and 弹幕 returns to 1× immediately. Video and audio stay fast for a split second before returning to 1×.
* **Open.** The phone model, player backend and cause are unknown. The delay is unmeasured. TV behavior is unverified.
* **Next.** Compare when the speed indicator, 弹幕, audio and video change on both press and release. Check TV separately if it offers an equivalent control.

### [2027-01-02] Repository maintenance (`Antigravity roles`) — Desktop verification — Done

* **Status**: ✅ Done 2027-01-02 on `main` @ `89f101ed8`. No device was used.
* **Canary findings (`Workspace: "inherit"`)**:
  * Auto-discovered `tv-worker` declared `read_file`, `edit_file`, `write_file`, and `run_command`, plus platform-injected `send_message`, `call_mcp_tool`, `list_resources`, `read_resource`, `manage_task` (and lazy `rea` MCP tools). Confirmed `read_file`, `write_file`, `edit_file`, and `run_command` all worked on a disposable `.scratch/agy-canary/` folder (verified on disk, then deleted).
  * Auto-discovered `tv-reviewer` declared only `read_file`, plus platform-injected `send_message`, `call_mcp_tool`, `list_resources`, `read_resource`, `manage_task` (and lazy `rea` MCP tools). `edit_file`, `write_file`, `run_command`, `search_web`, `schedule`, `generate_image`, and `invoke_subagent` were NOT declared. `read_file` succeeded on a normal disposable file and `.agents/hooks/pre_tool_use.sh` denied `read_file` on a synthetic `*.keystore` file (`Access to signing credentials is blocked.`).
  * `SessionStart` still injected `HANDOFF.md` and `TASKS.md` into both subagents on `Workspace: "inherit"`, so review verdicts and raw run figures must remain out of `HANDOFF.md`.
* **Docs updated**: `AGENTS.md`, `.agents/agents/coordinator/agent.md`, `docs/tv/DEV_NOTES.md`, `docs/tv/PLAN.md`, and `docs/tv/PROGRESS.md`.

### [2027-01-02] Repository maintenance (`Review workflow`) — Severity gate, dynamic sizing, and handoff pruning — Done

* **Status**: ✅ Done 2027-01-02, on `claude/tv-review-gate-and-prune`. No device was used.
* **Files Changed**: `AGENTS.md`, `.agents/agents/coordinator/agent.md`, `.agents/agents/tv-reviewer/agent.md`, generated `.claude/agents/*.md` and `.codex/agents/*.toml`, `.agents/skills/tv-task/SKILL.md`, `tool/tv_checkpoint.py`, `tool/test_agent_checkpoint.py`, `tool/test_agent_review.py`, `docs/tv/DEV_NOTES.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/progress/GENERAL.md`.
* **What changed and why**:
  * **Rule 3 severity gate** (the user, 2027-01-02): confirmed **High** and **Medium** findings block merge (requiring fix, regression test, renewed checks, and fresh `tv-reviewer` pass on updated revisions). **Low** findings do not block merge on their own, but require an explicit verified coordinator disposition (`fixed`, `deferred to Not Scheduled`, or `accepted risk` with rationale) in `.agents/state/REVIEWS.md`; reclassifying severity requires concrete code/test evidence in `REVIEWS.md`. After two substantive review rounds with confirmed High/Medium findings remaining, stop mechanical patch-and-rereview loops and reassess design/scope or escalate to the user. Added explicit `high`, `medium`, and `low` definitions to `.agents/agents/tv-reviewer/agent.md`.
  * **Dynamic subagent model and effort selection** (the user, 2027-01-02): pick model and reasoning effort matching task difficulty/risk via active harness runtime options (keeping required `tv-reviewer` reviews at full strength), falling back to inherit when unavailable.
  * **Checkpoint note pruning**: added mutually exclusive `--clear-notes` and `--keep-notes N` (non-negative integer; rejects `--keep-notes 0 --note`) to `tool/tv_checkpoint.py update` to prune only live `- Note:` lines above `## Historical cutoff evidence (not current state)` while preserving managed fields, evidence tables, and history.
* **Verification**: `./tool/agents_sync.sh --check`, `python3 -B -m unittest discover -s tool -p 'test_agent_*.py'`, `./tool/privacy_check.sh --worktree`, and `python3 -B tool/tv_checks.py run` (full counts recorded in the PR description).
* **Next**: Resume `M28` (`M28.8` preview picture while seeking, then `M28.9` closeout).
