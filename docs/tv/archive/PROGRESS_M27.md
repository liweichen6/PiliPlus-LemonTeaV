# Progress archive: Milestone M27

Split from [`PROGRESS.md`](../PROGRESS.md) on 2026-12-28 by `M27.14`. Cross-milestone decisions appear in the [M20 log](./PROGRESS_M20.md) and [general log](../progress/GENERAL.md). On 2026-12-29 `M30.8` archived these rows and entries with the [milestone plan](./PLAN_M27.md).

## Task Status Matrix

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.1` | 检查更新 Offers Each Fork Release at Startup | ✅ Done 2026-12-23 (code 2026-12-22, TV check passed 2026-12-23; added 2026-12-22 at the user's request; group 1 of the order in `PLAN.md`'s M27 section). Follow-up: 取消 focused first, done 2026-12-23, TV check passed | `lib/tv/tv_update.dart`, `lib/utils/update.dart` (the hook), `test/tv_update_test.dart` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.2` | Holding Select Presses Once, and Not Through 资源获取中 | ✅ Done 2026-12-23 (TV check passed the same day; with the held Select on a 搜索历史 chip; group 1 of the order in `PLAN.md`'s M27 section) | `tv_navigation.dart`, `adapters/tv_popup_adapter.dart`, `adapters/tv_chip_adapter.dart` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.3` | The HUD Hides When It Should, and Held Keys Act Once | ✅ Done 2026-12-23 (TV check passed the same day; `R38` closed as no longer reproducible; group 1 of the order in `PLAN.md`'s M27 section) | `tv_player_hud.dart` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.4` | A Held Seek Costs Less | ✅ Done 2026-12-26 (PR #211; `<physical-tv>` ABBA passed: seeks/resets `−79.3%`/`−80.4%`, hold CPU `−12.6%`, `p=0.0215`, zero extra release lag, `0` dropped frames on 4K60 holds, edge cases and 4K60 safety passed; seek-rebuild item already done in `M28.1`) | `tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `<physical-tv>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.5` | 线程撕裂者 Passes On What It Already Has | ✅ Done 2026-12-25 (PR #201; all three parts real and fixed; on `<physical-tv>` the player gave up in 8 of 9 plays of the still stretch before and 0 of 9 after; two marks missed, the seeks and one short rebuffer, probably by chance, and merged on the user's "Merge"; the still picture after a return from Home isn't linked to it; added 2026-12-22, the ripper's own wait since 2026-12-23) | `TvRipperProxy.kt`, `TvRipperPace.kt` and their tests, `<physical-tv>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.6` | A Paused Live Room Stops Downloading | ✅ Done 2026-12-25 (PR #203; all three parts real and fixed; on `<physical-tv>` the last 3 of 10 paused minutes went from 45.6 to 0.00 MB/min, and the resume is as quick; a pause under about a minute and a half saves nothing; with 直播缓冲时长 at 2 s the reopening may be slower, too few runs to settle; checked on `<phone-2>` too; added 2026-12-22) | `TvLiveAccel.kt`, `TvRipperLive.kt`, `TvRipperBridge.kt`, `TvRipperProxy.kt`, `TvExoEngine.kt` and their tests, `<physical-tv>`, `<phone-2>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.7` | CI Checks `main` After Each Merge, and Every Test Runs | ✅ Done 2026-12-24 (merged 2026-12-23 in PR #179, after `v2.2.1-fork.6533`; its run on `main` was green, and `v2.2.1-fork.6586` was released with the narrower permissions) | `tv-checks.yml`, `tv-release.yml`, `test/tv_exo_hooks_test.dart`, `tool/tv_upstream_hooks.sh` (deleted) |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.8` | Run Reports That Don't Mix Two Runs, and Docs That Match the Tools | ✅ Done 2026-12-26 (PR #212; `SIGPIPE` fix in `052cd84ae`; live `<physical-tv>` `health.sh` check passed: `quick` `0.12 s`, full `0.28 s`, exit `0`, zero `SIGPIPE`/`WARN`; added 2026-12-22; since 2026-12-24 also `health.sh`, which can't see a media service hang coming) | `tool/tv_m13/`, `tool/tv_m17/`, `tool/tv_m18/`, docs |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.9` | The Player Comes Back as You Left It After a Fresh Link or a Retry | ✅ Done 2026-12-25 (PR #196): all six bugs, the four real findings of a review (`P0-1` to `P0-4`) and a second reader's five, each with a test; checked twice on `<phone-2>` and `<physical-tv>`. One mark not met: coming back to the page during the fetch shows the loading sign on black, not on the last picture | `tv_exo_player.dart`, `tv_exo_recovery.dart`, `tv_exo_qualities.dart`, `TvExoEngine.kt`, `lib/pages/video/controller.dart`, `lib/pages/live_room/controller.dart` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.10` | A Vertical 1080P Video Isn't Called 1920P, and a Closing Live Room Leaves the Video Under It Alone | ✅ Done 2026-12-26 (PR #213; checked on `<physical-tv>` and `<phone-2>`; added 2026-12-22) | `tv_exo_hud_text.dart`, `live_room/view.dart` (a hook), `tv_exo_recovery.dart`, `tv_hud_actions.dart`, `tv_hud_exo.dart`, `tv_exo_touch.dart`, `tv_player_hud.dart`, `test/tv_exo_hooks_test.dart`, `<physical-tv>`, `<phone-2>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.11` | 线程撕裂者's Smaller Faults | ✅ Done 2026-12-26 (PR #209; paired 4K `<physical-tv>` check passed with no regressions, lower Native Heap PSS, 0 rebuffers/warnings; all 5 sub-changes kept; added 2026-12-22) | `TvRipperProxy.kt`, `TvRipperHosts.kt`, `TvRipperBridge.kt`, `TvBridge.kt`, `<physical-tv>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.12` | The Focus Engine Does Less per Frame and Says Each Rule Once | ✅ Done 2026-12-23 (added 2026-12-22; with 发评论's button, the 发送弹幕 bar, `R2` part 1 and `R5` items 1–3; ahead of its group at the user's word; measured on the TV before and after, both bars met, and its check passed; AI总结's sheet not checked) | `tv_navigation.dart`, `tv_focus_layers.dart`, `tv_focus_scorer.dart`, `adapters/`, `tv_platform.dart`, `tool/tv_m13/`, `<physical-tv>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.13` | Player Starts, Seeks and Exit, Measured First | ✅ Done 2026-12-28 (PR `#223`; `decodeOnly` dropped, sequential codec queries kept, release/exit timing logging kept with 500 ms default, `R33` closed) | `TvExoEngine.kt`, `TvExoRules.kt`, `TvBridge.kt`, `tv_exo_live_source.dart`, `tv_exo_qualities.dart`, `tv_hud_exo.dart`, `<physical-tv>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.14` | Each Milestone's Log in Its Own File | ✅ Done 2026-12-28 (PR #225; `AGENTS.md` rule 5 approved by the user; `PLAN.md` & `PROGRESS.md` split/archived, `198` → `199` headings zero-loss; Milestone `M27` closed 2026-12-28 with 21/22 done + `M27.17` piggyback-only) | `docs/tv/`, `AGENTS.md`, `.agents/`, `.claude/agents/` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.15` | The Longest Files Split | ✅ Done 2026-12-28 (`888`/`888` Dart tests match before and after; `tv_exo_shot_test.dart` async delete flake fixed; no device check) | `test/tv_exo_*.dart`, `test/tv_hud_*.dart`, `test/tv_player_hud_test.dart` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.16` | The Privacy Hook and `AGENTS.md` | ✅ Done 2026-12-27 (PR #210, merged by the user at `bcfb1e2f4`; drafted 2026-12-26 on `claude/tv-m27-16-privacy-agents`, plus 90% weekly notification rule `d7b95dccd`) | `.claude/hooks/privacy_check.sh`, `AGENTS.md`, `.agents/agents/coordinator/` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.17` | When That Code Is Next Touched | ⏳ Planned (added 2026-12-22; only with other work, never keeps M27 open) | `TvRipperLive.kt`, `TvRipperProxy.kt`, `TvExoCodecProbe.kt`, `tv_exo_player.dart` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.18` | Rapid or Held Seeks That Reach 0:00 or the End Stop Playback | ✅ Done 2026-12-23 (added the same day from `M27.3`'s TV check; the cause proven on the JVM and seen on the TV; the fix in before M18 closes, as the user chose, its TV check passed; the phones not checked) | `TvExoEngine.kt`, `TvExoRules.kt`, `TvExoSeekRetry.kt`, `TvExoSeekRetryTest.kt`, `<physical-tv>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.19` | 相关视频 Can Turn Into a Grey Box After Back | ✅ Done 2026-12-26 (PR #208; checked on `<physical-tv>`; pre-fix repro 2/2, post-fix 3/3 live-over-fullscreen and 1/1 stacked video passed with 0 errors) | `lib/pages/video/related/{controller,view}.dart` (upstream's), `test/tv_related_controller_test.dart`, `<physical-tv>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.20` | A 番剧 Has 超分辨率 Again Under mpv | ✅ Done 2026-12-24 (added the same day from `M20.14`'s phone check, ahead of `M27.9` with the user's yes; checked on `<phone-2>`) | `lib/utils/page_utils.dart` (upstream's), `test/tv_exo_hooks_test.dart`, `<phone-2>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.21` | The Review of 2026-12-24 in Merged Code, First `F1` to `F4` | ✅ Done 2026-12-25 (PR #197; checked on all three; on `<phone>` a return to a playing video has its picture back in at most 0.41 s at 1080p60 and 1.22 s at 4K60, and its sound stops for 0.3 to 1.4 s, which the user took; added 2026-12-24, ahead of `M20.15`, the user's order) | `TvExoRules.kt`, `TvExoAudio.kt`, `TvExoLoadControl.kt`, `TvExoEngine.kt`, `tv_exo_player.dart` and their tests, `<physical-tv>`, `<phone-2>`, `<phone>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.22` | The Review of 2026-12-24, `F5` to `F13` | ✅ Done 2026-12-25 (PRs #198 and #199; `F5`, `F7`, `F9` and `F12` not real; checked on `<physical-tv>` and `<phone-2>`, but for `F11`'s pinches, which need a hand; added 2026-12-24, ahead of `M20.15`, the user's order) | `tv/exo/`, `lib/tv/tv_exo_settings.dart`, `tv_player_zoom.dart`, `tv_touch_player.dart` and their tests, `<physical-tv>`, `<phone-2>` |

## Milestone log

### [2026-12-22] Milestone M27 (Task `M27.1`): 检查更新 Offers Each Fork Release at Startup — Added to the Plan

* **Status**: ⏳ Planned, not started. Markdown only, on `claude/tv-m27-plan-updater`. No device was used.
* **Files Changed**: `docs/tv/PLAN.md` (M27's Roadmap row and section, the Phase 6 heading), `docs/tv/PROGRESS.md` (the status row, the heading and this entry), `docs/tv/INDEX.md` (`M27` among the open milestones).
* **Why**: the user has 检查更新 on and never gets a prompt when the app starts, while tapping 当前版本 in 关于 finds the new release. They asked for the fix in the plan (2026-12-22). The automatic check compares only `x.y.z`, and every fork release since 2026-11-19 is 2.2.1. The cause is from reading the code and the release list; nothing was measured or run.
* **Next**: `M27.1` when the user sets its place in the order. More tasks may join M27 when the user picks from the rest of the review.

### [2026-12-22] Milestone M27 (Tasks `M27.2`–`M27.17`): The Review's Findings — Added to the Plan

* **Status**: ⏳ Planned, not started. Markdown only, on `claude/tv-m27-review-tasks`. Nothing was measured, built or run, and no device was used.
* **Files Changed**: `docs/tv/PLAN.md` (M27's Roadmap row and section; notes in `M20.10`, `M20.12` and `M20.13`; a line in `M21.3`), `docs/tv/PROGRESS.md` (16 status rows, the rows of `M20.12` and `M20.13`, and this entry).
* **Why**: a review read the whole repository on 2026-12-22: the code, the tools, CI and the docs. The user asked for everything that held up to go into the plan ("All", the same day).
* **How the findings were checked**: by reading only. Each finding in the app's code had a second reader who tried to disprove it, and their corrections are taken in. The repository's items had no second reader: the coordinator checked the bugs among them, and nobody the proposals. The cited lines were opened again at `489308ca8` before they were written down. Two media-key items in `M27.3` are marked "unchecked: confirm first".
* **Left out**: one finding that was refuted, one that reading can't settle, and two pieces of advice to change nothing (one line in M27's section).
* **Also recorded**: the user's new finding for `M20.12`: after 重试 the video looks clearly lagged. By the code and saved logs, the new decoder after 重试 is never told its operating rate. That this causes the lag isn't proven. The first look at `M20.12` in `PLAN.md` is corrected: 重试 doesn't send the rate again, so the rate doesn't explain a second failure.
* **Compared**: two more readers compared the entries with the review and the code, and their corrections are in. `M21.3` also takes the split of `tv_exo_player.dart` that `M27.15` leaves to it.
* **Next**: the user sets M27's place in the order, and may change the order inside it. `M27.16` waits for their yes.

### [2026-12-23] Milestone M27 (Task `M27.1`): 检查更新 Offers Each Fork Release at Startup — Done

* **Status**: ✅ Done, on `claude/tv-m27-updater`. Code on 2026-12-22, TV check on `<physical-tv>` on 2026-12-23.
* **What changes for the user**: with 检查更新 on, 🎉 发现新版本 comes at each start while a newer release is out, until the app is updated. 取消, 不再提醒, the TV's default (off) and the check by hand are as before.
* **The cause, checked in the code**: as `PLAN.md` has it. The check at startup compared only `x.y.z`, and all the releases since 2026-11-19 are 2.2.1.
* **Files Changed**: new `lib/tv/tv_update.dart` and `test/tv_update_test.dart`; `lib/utils/update.dart` (the decision moved out, which leaves a smaller difference from upstream); `.github/workflows/tv-checks.yml` (the test in both lists); `docs/tv/ARCHITECTURE.md` (§1.2's updater row), `docs/tv/PLAN.md` and this file.
* **Design notes**:
  * At startup (`TvUpdate.offersAtStartup`) only the build number decides: the tag's `-fork.<n>` against `pili.code`. `x.y.z` no longer counts there. Every release raises the number, and a build newer than the last release used to be offered an older version whenever `x.y.z` differed.
  * A tag without `-fork.<n>` is never offered at startup. `tv-release.yml` always writes one, and a test fails if the workflow's tag or `build.ps1`'s `pili.code` stops being the commit count.
  * Per-ABI version codes don't reach the comparison: `pili.code` is one dart-define for all three APKs. Android's own code is the same number, since `build.gradle.kts` overrides Flutter's per-ABI ones.
  * A build without the dart-defines has build number 1 and stays quiet. The `.dev` package plays no part, so a dev build with them prompts.
  * The check by hand (`TvUpdate.isLatest`) moved with it so that tests can reach it: `Update.checkUpdate` returns at once in a debug build, which every test is.
* **Verification**:
  * `test/tv_update_test.dart`: 10 tests, one or more for each "Done when" case but the device's.
  * The moved manual check gave the old code's answer on 51,840 made-up combinations of release and build (a throwaway test, not committed).
  * The same throwaway test, run with dart-defines from a file: `pili.code` 6453 is offered `v2.2.1-fork.6506`, 6506 isn't, and no dart-defines isn't.
  * `flutter analyze --no-pub --no-fatal-infos` (the exact `tv-checks.yml` list, 37 items): 0 errors, 0 warnings, the 2 known infos in `lib/utils/update.dart`.
  * `flutter test --no-pub` (the exact list): 541 of 541 passed (+10). No Kotlin changed, so its tests run in CI only.
  * `./tool/tv_patch.sh status`: 39 of 39 applied. `agents_sync.sh --check`, `tv_upstream_hooks.sh` and `privacy_check.sh`: exit 0.
* **TV check** (`<physical-tv>`, 2026-12-23, 03:02–03:43 EST): passed, on dev builds of a local merge of `M27.1`, `M27.2` and `M27.3`.
  * A build standing in for `fork.6453`: no prompt at a cold start with 检查更新 off. With it on, 🎉 发现新版本 (PiliPlus 2.2.1-fork.6506) at 2 of 2 cold starts, closed with 取消.
  * A build with `fork.6506`'s number and commit: nothing with the switch on, and 当前版本 in 关于 said 已是最新版本.
  * A plain dev build, with no dart-defines: nothing with the switch on.
  * 检查更新 was put back to off, as found.
* **Found on the way** (`PLAN.md`, Not Scheduled): the prompt opens with its focus on 不再提醒, so on the TV a Select pressed as it appears turns 检查更新 off. The user asked for the fix the same day: see the entry "Task `M27.1`, follow-up".
* **Next**: `M27.2` and `M27.3` merge, then the user's release. It must be installed by hand from 关于; the releases after it are offered at startup.

### [2026-12-23] Milestone M27 (Task `M27.2`): Holding Select Presses Once, and Not Through 资源获取中 — Done

* **Status**: ✅ Done, on `claude/tv-m27-held-select`. Code and TV check on `<physical-tv>` on 2026-12-23.
* **Files Changed**: `lib/tv/tv_navigation.dart`, `lib/tv/adapters/tv_chip_adapter.dart` (new), `lib/tv/adapters/tv_popup_adapter.dart`, `lib/tv/adapters/tv_adapters.dart`, `test/tv_navigation_test.dart`, `docs/tv/ARCHITECTURE.md` (§2.15), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, and a note on the chip's finding in `docs/tv/archive/PLAN_M19.md` and `PROGRESS_M19.md`.
* **The causes hold**: with the old `tv_navigation.dart`, 14 of the first 16 new tests fail. In them a Select held for a second flips a switch 21 times, presses the first button of the page it opened 20 times, and opens a card again under the loading dialog.
* **A held Select presses once**: the engine takes the repeats of Select, Enter, numpad Enter, gamepad A and Space at the top of the focus tree, except in a text field. What keeps a hold of its own is below it and sees every key first: the HUD's 3x and 点赞's hold, and the patched `GestureDetector` and `InkWell`.
* **Under 资源获取中, or any loading dialog**: Select does nothing, and the arrows and Back work as before. This is an early key handler, before the focus tree, and not in the engine's own as the plan had it: 私信's 番剧 cards are built on the patched `GestureDetector`, which takes Select before the engine sees it. It takes a press whole, from key-down to release, so the HUD never sees half of one. It asks `flutter_smart_dialog` whether the dialog is up at each press and keeps no state of its own, so nothing stays blocked: tested for `dismiss()` (what the app calls with an answer and in its `catch`), Back, and a route that pops. A dialog that never closes blocks Select until Back closes it, as it blocks touches.
* **A 搜索历史 chip**: Select held for 0.5 s removes it and searches nothing. A shorter press searches, now as the key comes up. After a removal focus is on the next chip, or on the control the user came from. Nothing outside `lib/tv/` changed for it, neither the `InkWell` patch nor `search_text.dart`.
* **The last chip** (added the same day, from the review of PR 173): with 大家都在搜 and 搜索发现 off, removing the last entry takes 清空 away too, and focus falls back to the search field. That came within 2 s of the Select going down, so the field took it for the Select that opened it, and the keyboard came up under the held key. The long press now uses that Select up first. The new test fails without this.
* **What else has that chip with a long press**: an ordinary video's tags under its title (hold copies the tag, a press opens its search, topic or music page), a 番剧's tags in its details (hold copies, a press searches) and the local 黑名单 (hold asks 确定移除该用户？, a press opens the user's page). They now follow the same rule. The other widgets with both a tap and a long press, such as the video cards, are as they were: Select taps as it goes down.
* **Verification**: `flutter analyze` (CI's list): 0 errors, 0 warnings, the 2 infos in `lib/utils/update.dart` that were there before. `flutter test` (CI's list): `548/548` passed, 17 of them new. `tv_patch.sh status`: every patch applied. `agents_sync.sh --check` and `tv_upstream_hooks.sh`: pass. No Kotlin changed, so its tests weren't run here.
* **TV check** (`<physical-tv>`, 2026-12-23, 03:02–03:43 EST): passed, on a local merge of `M27.1`, `M27.2` and `M27.3`. A `uinput` keyboard gave real key repeats: the same hold on Up ran down a whole list.
  * A switch in 设置, held 2.0 s: flipped once. It was put back.
  * A 番剧 card, held 2.0 s twice and 3.5 s once, and one second Select while 资源获取中 showed: one page each time, with nothing on it pressed. The page goes fullscreen by itself, as is the TV's default, so it takes one Back out of fullscreen and one more to the list.
  * 搜索历史: a short press searched. Holds of 1.0 s removed only the run's own two chips, with no search and no keyboard. The user's own chips were unchanged.
  * An ordinary video's tag: a 1.0 s hold said 已复制 and opened nothing, and a short press opened its page.
* **Found on the way** (`PLAN.md`, Not Scheduled): the run found no way to expand a video's 简介 with the D-pad (Select on the title did nothing), so it used a tap to reach the tags.
* **Merged with `M27.1`'s branch** (2026-12-23) for the pull request: only `PLAN.md` and `PROGRESS.md` conflicted, and the code is as in the two branches. The checks on both together: analyze 0 errors, 0 warnings and the 2 known infos, `558/558` tests passed.
* **Next**: `M27.3` merges, then the user's release.

### [2026-12-23] Milestone M27 (Task `M27.3`): The HUD Hides When It Should, and Held Keys Act Once — Done

* **Status**: ✅ Done, on `claude/tv-m27-hud`. Code and TV check on `<physical-tv>` on 2026-12-23.
* **Files Changed**: `lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart` (12 tests), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/REVIEW.md` (`R38`), `docs/tv/ARCHITECTURE.md`.
* **The HUD after a 3x hold**: the end of the hold, by a release or by losing focus, starts the 5 s again. `_keepsHudOpen` holds the three reasons to wait: a dialog over the HUD, a 点赞 hold, a 3x hold. Select on the time bar starts the 5 s when it goes down, not only when it comes up, so a hold begun in the last quarter second isn't cut off.
* **Held fast-forward and rewind**: any key that reaches the HUD now starts the 5 s again, before anything else looks at it.
* **Focus in the bottom row and the top right**: each button has its own focus node, kept by its id. When a focused button goes, 下个视频 hands the focus to 下集, and any other to the time bar; in a live room, which has none, to the first button. Before, the row's first button kept one node whatever it was, so 上集 got the focus that 下个视频 had, without drawing itself focused.
* **Held media keys**: the HUD takes the repeats of Play/Pause, Play, Pause, Next and Previous. The first press is as it was: the HUD's own for the first three, Android's media session for Next and Previous (`audio_service` turns each key-down into a skip, repeats included, and calls `skipToNext` in `lib/services/audio_handler.dart`). In a dialog over the player, the `⋮` menu included, the HUD sees no key, so a held media key still repeats there.
* **Dropped**: the media key during a 点赞 hold. The button ends its own hold on any other key, which starts the 5 s; a test shows it on the old code too.
* **`R38`, closed as no longer reproducible**, its cause never found: a test drives `inactive` and `resumed`, and Flutter's view-focus events, with the HUD open and hidden, for 1 s and 7 s. The next key opens the HUD on the time bar each time, on the old code too. Android's engine sends no view-focus event, so for the app a menu's window and a menu's activity look the same. Nothing was changed for it. It didn't happen on the TV either (below). It's to be reopened if it's seen again; the task's block says what to read then.
* **Verification**: `flutter analyze` on the workflow's list: no errors or warnings, 2 infos that were there. `flutter test` on the workflow's list: 543 of 543. With the old `tv_player_hud.dart`, 7 of the 12 new tests fail. The others are the 点赞 hold, the live room's first button, the two of `R38`, and the key released before the HUD is gone, a fault of this task's first commit. No Kotlin changed.
* **After the pull request's review** (2026-12-23), three findings, each confirmed by a test before the fix:
  * Back or Menu on the time bar, released before the next frame, started a 5 s timer over the hidden HUD. When it ran out it dropped a press of Select, or sent a held seek back to the player's position. It didn't cut a running 3x hold. `_resetAutoHideTimer` does nothing now with the HUD hidden.
  * A focused top-right button that changed rows (高能进度条 coming or going) kept the focus but lost its highlight and label: it's made again there, and its focus node, which stays, reports no change. It starts from its node's focus now.
  * The test for the focus going to the time bar passed without the code it covers. It fails without it now.
* **TV check** (`<physical-tv>`, 2026-12-23, 03:02–03:43 EST): passed, on a local merge of `M27.1`, `M27.2` and `M27.3`. The holds came from a `uinput` keyboard. The times are read from recordings, once each.
  * A 3x hold of 7.0 s on the time bar, three times: the HUD went 5.16, 5.11 and 5.10 s after the release.
  * Fast-forward held 7.0 s, twice: the HUD was up throughout and went 5.07 and 5.08 s after the release. Rewind, twice: 5.06 and 5.13 s.
  * Play/Pause held 2.0 s: one toggle, with the HUD hidden and with it open. Next held 2.0 s: P1 to P2, and a single press then went from P2 to P3.
  * 下个视频 into a 合集 of 54, once: focus and highlight on 下集, and the next Select opened the following item.
  * `R38`: not reproduced, 6 of 6. Google TV's quick settings (`KEYCODE_SETTINGS`) opened over the player twice with the HUD hidden and twice with it open, and the full system settings once each way. After Back no ring was left, and after Up the HUD had its focus on the time bar. The quick settings only pause the activity (`wm_on_paused`, then `wm_on_resume`); the full settings also stop and restart it.
  * Not checked: the top-right button that changes rows. The user's layout has at most four buttons there; a test covers it.
* **Found on the way** (`PLAN.md`, Not Scheduled): rapid or held seeks that reach 0:00 or the end stop playback with `ERROR_CODE_PARSING_CONTAINER_UNSUPPORTED`, 4 of 4 in this run. The cause is unknown, `main` without group 1 wasn't tested, and the user decides where it goes. The held media key under the `⋮` menu or a dialog has a row there too.
* **Merged with `M27.2`'s branch**, which holds `M27.1`'s (2026-12-23), for the pull request: only `PLAN.md` and `PROGRESS.md` conflicted, and the code is as in the branches. The checks on the three together: analyze 0 errors, 0 warnings and the 2 known infos, `570/570` tests passed.
* **Next**: the user's release, which ends group 1. It must be installed by hand from 关于.

### [2026-12-23] Milestone M27 (Task `M27.1`, follow-up): 🎉 发现新版本 Opens on 取消 — Done

* **Status**: ✅ Done, on `claude/tv-m27-prompt-focus`. The TV check passed on 2026-12-23. The user asked for it on 2026-12-23, before the release: "Yes, fix it first".
* **What changes for the user**: on the TV, 🎉 发现新版本 opens with 取消 focused, at startup and from 当前版本 in 关于. A Select pressed as it appears only closes it. 不再提醒 is one Left away and 更新 one Right. Phones, tablets and desktop are as they were.
* **Files Changed**: `lib/utils/update.dart` (three lines), `lib/tv/tv_update.dart`, `test/tv_update_test.dart` (10 tests), `docs/tv/ARCHITECTURE.md` (§1.2's updater row), `docs/tv/PLAN.md` and this file.
* **Design notes**:
  * The fix is `autofocus: TvPlatform.isTv` on 取消. The focus engine picks an overlay dialog's first focus itself and takes a visible `autofocus` control before the first in order. Upstream's button order stays.
  * What had the focus before depended on the release's notes. With notes that scroll it was 不再提醒, as the TV check saw. With short ones it was the link 点此查看完整更新, in the check by hand too, so a stray Select there would have opened the browser. Both now open on 取消.
  * `Update.checkUpdate` returns at once in a debug build, so no test could open the prompt. `TvUpdate.buildForTesting` now lets a test through and stands in for its build number. Nothing in the app sets it, so a debug build still returns at once.
* **Verification**:
  * The new tests run the real `Update.checkUpdate`; only GitHub's answer and the build number are made up. They open the prompt over a focused card and over a page with nothing to focus yet, each with short and long notes, and over a page that asks for focus late. They cover Left, Right, one Select, the check by hand, a Select held for 1 s since before the prompt, and the app off the TV.
  * Without the fix, 9 of the 10 fail; the tenth is the one off the TV, which fails with a plain `autofocus: true`. Without `M27.2`'s rule for a held Select, the two held ones fail.
  * The button after 取消 is 更新 on Android only. The tests run on the computer's own system, whose button (下载 on a Mac, rpm on CI's Linux) stands in the same place.
  * `flutter analyze` (CI's list): 0 errors, 0 warnings, the 2 known infos. `flutter test` (CI's list): `580/580` passed. `tv_patch.sh status`: 39 of 39 applied. `agents_sync.sh --check` and `tv_upstream_hooks.sh`: pass. No Kotlin changed, so its tests run in CI only.
* **TV check** (`<physical-tv>`, 2026-12-23, 07:53–08:12 EST): this branch's code, built to stand in for `fork.6453`, so the published `fork.6506` was offered. Focus was read from screenshots and the accessibility tree.
  * The prompt opened on 取消 at every cold start, when 检查更新 was turned on, and from 当前版本 in 关于. Left reached 不再提醒 and Right 更新. Neither was pressed.
  * One Select on 取消 closed it, and the focus went back to the page.
  * A stray Select, 0.2–0.3 s after the prompt's first visible frame, only closed it, 3 of 3. No browser or download started, and 检查更新 was still on after each.
  * A Select held for 4 s from 0.43–0.65 s before the prompt left it open on 取消, 3 of 3. That press opened 我的 underneath, which had the focus when it began.
  * Three more holds began too close to the prompt to count: 0.17 s and 0.02 s before its first visible frame, and 0.1 s after. Each closed it as a normal press does, and the rest of the hold opened nothing. At 0.17 s the prompt only flashed, and it comes back at the next start. The likely reason, not measured, is that 取消 takes the focus just before the prompt is drawn.
  * The focus ring stays where 取消 was for up to about 0.15 s after the prompt has gone. Left as it is.
  * The TV was left asleep, with a plain dev build of the same code. 检查更新 off, 1080P 60帧, 线程撕裂者 on and 无痕模式 on were read back.
* **Next**: the user's release, which ends group 1. It must be installed by hand from 关于.

### [2026-12-23] Milestone M27 (Task `M27.18`): Rapid or Held Seeks That Reach 0:00 or the End Stop Playback — Added to the Plan

* **Status**: ⏳ Planned. Docs only; nothing was built or run.
* **Files Changed**: `docs/tv/PLAN.md` (`M27.18` and the order in M27's section, the Roadmap row, M18's status and `M18.7`; the Not Scheduled row moved into the task), `docs/tv/PROGRESS.md`.
* **Asked** (the user, 2026-12-23): "Yes, plan it", to planning it as `M27.18` with the investigation first.
* **Its place**: the investigation runs next, before or beside group 2. The fix is first in group 3, before `M27.5`, which changes the same file. On M18, recommended by the coordinator, 2026-12-23: weigh this error before closing M18; when M18 closes is the user's call.
* **What is known**: `M27.3`'s TV check saw it 4 of 4 at the edges. The cause isn't known, and the ripper is a lead only.
* **Next**: the investigation.

### [2026-12-23] Milestone M27 (Task `M27.7`): CI Checks `main` After Each Merge, and Every Test Runs — Built

* **Status**: 🔄 Built on `claude/tv-m27-7-ci`, and merged the same day. No device was used, and nothing changes in the app. The pull request waited for the user's release, since it changes `tv-release.yml`.
* **Files Changed**: `.github/workflows/tv-checks.yml`, `.github/workflows/tv-release.yml`, `test/tv_exo_hooks_test.dart`, `tool/tv_upstream_hooks.sh` (deleted), `AGENTS.md` ("Checks", "Fork-only and upstream files"), `.agents/skills/tv-checks/SKILL.md`, `docs/tv/DEV_NOTES.md`, `ARCHITECTURE.md`, `REVIEW.md`, `README.md`, `README.en.md`, `PLAN.md` and this file.
* **`main` after a merge**: each push to `main` runs **TV analyze and tests**, in a group of its own, so merges close together are all checked. The job's name and what a pull request runs are as before.
* **Docs only**: a push is compared with `main` before it, so a merge of docs finishes in seconds too. If that commit is missing, everything runs. A release always runs everything.
* **A fault in the docs-only step, fixed**: it piped the file list into `grep -q`, and past the pipe's 64 KB a list with code in it counted as docs only, so nothing would have been checked. The biggest upstream merge so far was 17 KB, so it never happened.
* **The lists are gone**: analyze takes all of `lib` and `test`, and the tests are every `*_test.dart` under `test/` but two. With them went `tool/tv_upstream_hooks.sh` and the list half of its test. The test now checks the two commands, and still that CI runs the Kotlin tests.
* **The five tests**: `cdn_url_test.dart`, `audio_quality_select_test.dart`, `video_quality_select_test.dart` and `captcha_config_test.dart` pass and run in CI now. `dlna_utils_test.dart` stays out, against the plan: 2 of its 4 tests fail. The test, `lib/utils/dlna_utils.dart` and `pubspec.lock` are upstream's own, unchanged. The test expects `dlna_dart` to reject the addresses of older Lebo receivers, and since 0.1.3 it accepts them. Casting isn't affected: the address the app then calls is the right one. `deleted_account_test.dart` still fails 2 tests, on a settings box it never opens.
* **The release's permissions**: read-only by default; `release` and `untag` get `contents: write`, which is what the last release's publish job had. The other jobs' steps, one by one: `prepare` checks out and looks up a release, which GitHub answers even without a token; the checks job already ran read-only in the last release and saved its caches; the build job checks out, sets up Java and Flutter, patches, builds and uploads the APKs, and `upload-artifact` takes no token at all.
* **The pinned action**: `subosito/flutter-action` at `65e5822761c45b7f5db6a348c78e39e77e3ff2dc` in both workflows. In its own repository both `v2.24.0` and `v2` point there, and CI's latest runs used it, so nothing changes today. Inside, it still calls `actions/cache@v5` by tag, which is GitHub's own.
* **Verification**:
  * Analyze, whole: 0 errors, 0 warnings, 65 infos (the list gave 2). From an empty cache on the Mac, four runs each: 10.4 s, against 9.4–11.9 s for the list. In CI it took 25–34 s in its first six runs, against 19–28 s for the list in 13 runs the same day (counted again later on 2026-12-23): the ranges overlap, so no clear difference.
  * It can fail: an error in a new file of `lib/utils/` and a warning in a new file of `test/` each ended it with exit 1.
  * The tests' pattern gives 12 files: all 8 of the old list and the four new ones, the same in bash and zsh. A new `test/tv_*_test.dart` was picked up, in a new folder too.
  * The docs-only step's own script, run on ten merges of `main`: as pull requests, the same answer as the old one ten times; as pushes, docs only for the three docs merges alone. A first push, an unknown commit and a run by hand check everything.
  * The changed workflow's own commands: analyze as above; 593 of 593 Dart tests passed (the old list gives 570, and the four new files 23); 167 of 167 Kotlin tests passed. With `main` merged in after PR #178 (no Kotlin in it): analyze the same, 603 of 603 Dart tests.
  * `tv_patch.sh status`: 39 of 39 applied. `agents_sync.sh --check` and `privacy_check.sh`: exit 0.
* **Left as it was**: `.claude/settings.json` still allows `./tool/tv_upstream_hooks.sh`, which no longer exists. It does no harm, and permissions change only at the user's own ask.
* **Merged** (2026-12-23, 08:54 EST): PR #179, `23189ea21`, right after `v2.2.1-fork.6533` was out. The merge's own run on `main` was green.
* **Next**: the next release passing with the narrower permissions.

### [2026-12-23] Milestone M27 (Task `M27.18`): Rapid or Held Seeks That Reach 0:00 or the End Stop Playback — the Cause

* **Status**: 🔄 The investigation is done, on `claude/tv-m27-18-seek-edge` (PR #180), with a run on `<physical-tv>`. No fix: whether it goes in before M18 closes is the user's choice.
* **Files Changed**: `exo/TvExoEngine.kt` (two log lines), `TvExoSeekRetryTest.kt` and `android/net/FakeUri.kt` (new, JVM tests), `docs/tv/PLAN.md`, this file.
* **The cause**: at 0:00 or the end, each further press seeks to the same millisecond. Media3 ignores it, but the app has the ripper cut its older requests, and the only one is the live one. Media3 1.11.1 then tries again from the byte where the load before the seek stopped, so its parser reads the middle of the video's data as a box header. The trigger is `M18.3`'s rule in the player's code (`c372e4ab2`), not the ripper: `TvRipperProxy.kt` needs no change.
* **How it was found**: three readers of the TV's log and the code, each on their own, then a fourth who tried to disprove them and reproduced the chain on the JVM. That proved it on the JVM; the TV run below then showed it on the TV.
* **Corrected in the plan**: "two load errors, then about 1.1 s later" was one case of four (two or three errors; 1.15 to 3.32 s). A long 加载中 is the same failure without the failure screen, and counts as one.
* **The two log lines**, in a dev build only, both with the prefix `m2718`: which byte each load of a video asks for, and which seek cuts older requests, from where to where. No link or address in them, and a release build makes no text. `open` also carries a mark for its track, which the plan of the run didn't ask for: without it the video's and the audio's requests look alike.
* **The JVM test**: the app's own engine, bridge and ripper, with Media3's own loader. No new dependency.
  * Two presses, run active: `expected:<[asks for byte 1050, 206, parser starts at byte 1050]> but was:<[asks for byte 1050, closed before the head, asks for byte 700000, 206, parser starts at byte 700000]>`, 10 of 10 runs. It is committed `@Ignore`d.
  * One press: passes in the same 10 runs, and runs in CI. It also tells when a new Media3 has renamed what the test reaches by reflection.
  * With the first way to fix it tried in the engine and taken out again, both passed 8 of 8. So the fix only has to remove the `@Ignore`.
  * Left out: the real MP4 parser, which needs more stand-ins for Android's classes. The parse error is therefore not in the test; it was reproduced outside the project.
* **Verification**: Kotlin 169 tests, 168 passed and the ignored one skipped; analyze 0 errors, 0 warnings, 65 infos; 603 of 603 Dart tests; `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Also in this pull request**: `.gitattributes` keeps this fork's `README.md` and `README.en.md` on a merge, and without a leading slash that covered `docs/tv/`'s two as well, so a local merge dropped `main`'s changes to them with no conflict (seen on PR #176). `git check-attr merge` now names the two at the root only. `M27.7`'s "about 6 s longer" for the analyze in CI is taken back in its entries.
* **The TV run** (`<physical-tv>`, 2026-12-23, 09:33–09:49 EST, a dev build of `c719d0f71`, one 1080p video of 5:31; the table is in `PLAN.md`):
  * One press to 0:00 is safe, 2 of 2. Three presses at once failed in 1 of 3 tries, and about 30 quick ones down to 0:00 failed too. Both times the log shows the cut from 0 to 0 ms, then the video opening at a far byte (23432301 and 86780465, where 0:00 is at 1776). So the trigger and the wrong retry are proven on the TV.
  * Both failures ended as `network`, not `format`. The app opened the video again by itself, from 0:00, where the presses had gone: 27 s and 8 s from the cut to the picture, with 加载中 and the toast 视频链接打开失败，重试中. The failure screen of `M27.3`'s run, 4 of 4 there, didn't come.
  * At the end, eight wrong opens in one 2 s hold, and the video still finished: the last press opened at the right byte.
  * Not covered: a second video, the phones, a release build, 重试.
* **Seen on the way, not explained**: after the video had opened again by itself, the picture froze while the position and 弹幕 went on. It has a row in `PLAN.md`'s Not Scheduled.
* **Next**: the user's choice about the fix, before M18 closes or first in group 3. Its device check now counts a long 加载中 and a video that opens again by itself as failures too.

### [2026-12-23] Milestone M27 (Task `M27.18`): Rapid or Held Seeks That Reach 0:00 or the End Stop Playback — the Fix Written

* **Status**: 🔄 The fix is written, on `claude/tv-m27-18-seek-fix`. No device was used: its TV check is pending.
* **Asked** (the user, 2026-12-23): the fix goes in before M18 closes. The rest of group 3 still waits for M18's close.
* **Files Changed**: `exo/TvExoRules.kt`, `exo/TvExoEngine.kt`, `exo/TvExoSeekRetry.kt` (new), `TvExoRulesTest.kt`, `TvExoSeekRetryTest.kt`, `docs/tv/PLAN.md`, this file. Nothing in `ripper/`.
* **No cut for a seek on which Media3 keeps its load**: `shouldAbortStaleLoad` also gets the old and the new position, and says no when they are the same millisecond. That is the check Media3 1.11.1 makes itself, read in its bytecode. Two more cases came from the review (below). Any other seek that leaves the buffer still cuts, so `M18.3`'s quicker seeks stay.
* **A failed open is tried again at the byte it asked for**: Media3 1.11.1 takes a retry's byte from the parser adapter, which until the new answer comes still counts the load before the seek. `TvExoSeekRetry` wraps each track's source and adapter: an open clears the adapter's position, and the parser getting its answer brings it back.
  * Cleared at the open and not when the position is read: a load cancelled while its parser asks for another byte never reads it.
  * Media3 1.12.0 does the same inside its loader (its commit `9cd61d9`, read on its web page), so the class goes with that version.
  * Every video's tracks have it, through the ripper or not. Live rooms keep Media3's own loading. The choice of parser, its sniffing and its output are Media3's as before.
* **After the review of PR #181** (two reviewers, the same day), the rule says no in two more cases, each checked in Media3's bytecode:
  * **A seek back by less than 1 s.** A held Rewind at 0:00 lets the video play for a moment between two presses, so the next one goes from 42 ms to 0. Media3 still has that frame queued and keeps the video's load, and the first version cut it. The TV run's own log shows it (42, 38 and 20 ms to 0, and about 10 ms at the end), read again for this. In a reviewer's JVM runs with Media3's own player, 7 s holds on a video with B-frames ended in a player error in 15 of 33; with both new cases, in none of 33. That harness isn't in the project.
  * **A seek before the player knows the tracks.** While a video opens, a seek only moves the start, and the index is still being read. `M18.3`'s rule cut that read from the start. It is the same fault, so it is fixed here.
  * The price: a seek of under 1 s back on which Media3 does start a new load may wait for the old request, as before `M18.3`.
* **The tests**, all through the engine's own `progressive()`. That `open()` calls it is by reading only: no test runs `open()`, so one that stopped calling it would still pass them all.
  * Two presses at 0:00: the `@Ignore` is gone, and it passes. With the first part undone it fails ("closed before the head"), and so does the rule's test.
  * A request the ripper cuts right after a seek, and a 502 after a load cancelled while its parser asked for another byte: both ask again for byte 1050. With the second part undone they ask for 700000 and 1000.
  * A press at 0:00 after 42 ms of playback, and a seek while the video opens: the load goes on. Each fails without its case in the rule, and so does the rule's own test.
  * The test of a request cut right after a seek pressed its key at any request to the CDN, so a late one of the load before could set it off too early: 1 of 100 runs failed. It now waits for the seek's own request: 300 of 300 passed. A press that fails now fails its test too.
  * A load that breaks off after 3000 bytes goes on from there. It passes without the fix too; it fails if the adapter never gives its position.
  * A live room gets Media3's own adapter.
* **Verification** (after the review's changes): Kotlin 176 of 176, none skipped, and the seek tests 30 of 30 more runs; analyze 0 errors, 0 warnings, 65 infos; 603 of 603 Dart tests; `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Not checked yet**: anything on a device. The phones share this code, and the planned check is on the TV only. The parse error itself isn't in the JVM tests, whose parser is a stand-in.
* **Next**: the device check in `PLAN.md` on `<physical-tv>`. The two `m2718` log lines stay, since PR #176 among its dev-only notes.

### [2026-12-23] Milestone M27 (Task `M27.18`): Rapid or Held Seeks That Reach 0:00 or the End Stop Playback — the Fix's TV Check, Done

* **Status**: ✅ Done with PR #181. The fix is in before M18 closes, as the user chose; closing M18 stays the user's.
* **Files Changed**: `docs/tv/PLAN.md`, this file. The code is as in the entry above.
* **The check** (`<physical-tv>`, 17:28–18:21 EST, 1080p AVC, two videos; `main` ran on one of them; every count confirmed by two analysts from the raw log):
  * Rewind held 7 s to 0:00 failed 5 of 5 times on `main` and 0 of 21 with the fix. Three Rewinds from about 0:07: 5 of 5, and 0 of 21. `main`'s ten failures: 2 parse errors, 8 network errors.
  * With the fix only: Fast Forward held 7 s to the end, 0 of 21; three Fast Forwards while a video opens, 0 of 5, three of them started near the end, so weak.
  * No wrong cut in 746, and no video open at a wrong byte. One `loadError` from the loopback, on a real seek's own cut, did no harm.
  * The price: one wait of 6.9 s at 0:00, for the audio (the reason inferred). The next longest was 3.9 s, at the end.
* **Seeks out of the buffer** (`M18.3`): 30 jumps with each build, in turns, all with a cut: a median of 1.47 s with the fix, 1.49 s on `main`. An earlier run, not in turns, had made the fix look slower (1.11 and 0.94 s against 0.60 s). Two analysts derived the 60 times again from the raw log and agree with the run (`PLAN.md`): not slower with the fix, though about 0.1 s, by the blocks' medians up to about 0.3 s, can't be ruled out.
* **The same fault away from the edges**: presses that ask for the same spot, right after a cold start, held the picture still for 15.8 s while the sound ran, 1 of 2 on `main` and 0 of 4 with the fix. So the freeze in `PLAN.md`'s Not Scheduled has one cause found and fixed. Its row stays until normal viewing shows no freeze.
* **Not checked**: the phones, which share the code, and a release build. Why the keys miss the HUD after such a start isn't known.
* **Next**: nothing for this task. PR #176 put the two `m2718` log lines behind its dev-only notes the same day.

### [2026-12-23] Milestone M27 (Task `M27.12`): The Focus Engine Does Less per Frame and Says Each Rule Once — in Code

* **Status**: 🔄 In code on `claude/tv-m27-12-focus-engine`. No device was used: the measurement and the check on `<physical-tv>` are pending, and its numbers decide whether the first two parts stay. Group 4's task, started now because the user said so (2026-12-23), beside `M27.18`'s fix.
* **Files Changed**: `lib/tv/tv_navigation.dart`, `tv_focus_layers.dart`, `tv_focus_scorer.dart`, `tv_platform.dart`, `adapters/tv_card_adapter.dart`, `adapters/tv_reply_adapter.dart` (new), `adapters/tv_adapters.dart`, `lib/main.dart` (one argument less), `test/tv_navigation_test.dart`, `tv_paths_test.dart`, `tv_player_hud_test.dart`, `tool/tv_m13/` (all three files), `docs/tv/PLAN.md`, `ARCHITECTURE.md` (§2.11, §2.15), `REVIEW.md` (`R2`, `R5`) and this file.
* **A Select walks the page only for a sheet** (to be measured):
  * It looks only while the page's route says that it handles a Back itself. Checked for every inline sheet the app opens: all go through `MiniScaffold`'s one builder, which adds the entry for Back to the route on top in the same call. A menu's item and the player's settings panel close themselves first, so the entry lands on the page.
  * The old walks did one more thing: they noted where a page's sheets open, before any was. Without them, a sheet that opens late would have taken the last Select's control for its trigger. It now takes the focused one.
* **A fault found by the test of a sheet opened from a menu, fixed on its own**: 查看笔记 in the ⋮ menu left focus on ⋮ when ⋮ was the first thing pressed on the page. The menu's item was taken for the sheet's trigger. It stays fixed if the walk's change is reverted.
* **Fullscreen with the HUD hidden** (to be measured): the frame check remembers a control that it found focusable and that has no ring only because it fills the screen. Focus moving, the HUD, a dialog, a page, a sheet, going off stage, no longer being focusable, or another size: each drops it. Seven tests cover these, but for a sheet opened over a control of that size. A control without a ring for another reason is still checked at every frame. As with a ringed control today, one that something starts to block without any of these is found at the next key, not at the next frame.
* **One function per rule**: the test before focus goes back to a saved control (three copies), and one step of the rule for a hidden control (two copies). The branches for a saved control that is gone are as they were. `TvPlatform.findEditableTextState` is deleted; nothing called it.
* **`R2` and `R5`**: `TvNavigation.onBack` and its argument are gone. The ring's painter listens to the ring itself (`R5`, item 1). Items 2 and 3 are dropped, with why in `REVIEW.md`.
* **发表评论** (the plan's 发评论): Right reaches it past a comment's last button, or past the sort button, and Left goes back. Down can't: the list loads more before it ends. Other floating buttons, such as 播放全部, are as before.
  * This is the video page only. 动态, 专栏, 音乐, 比赛详情 and 查看评论 build the same button, but nothing changes there: at the TV's 960 px their list ends at 900 px (792 px on the last two), short of the button's centre at 916, so the button is an ordinary control beside the list. On the first three that's with 列表宽度's 其他 at its default, 240dp; from 310dp the list reaches under the button and the rule applies. Right from a comment goes straight to it, past the card's own 回复, 点踩 and 点赞, and Left goes to the comment level with it. `main` does the same.
  * The first version of this entry, and the commit that added the rule, said that it works on those pages too. A review found that it doesn't; a throwaway test with the real `DynLayout` and `constraintWidth` showed the paths above, on the branch and on `main`. Only the texts are corrected. Covering these pages has a row in `PLAN.md`'s Not Scheduled.
* **The 发送弹幕 bar**: one stop, as a comment is, with the 弹幕 switch, 👍 and 😀 inside it. Reaching those takes one press more. Both parts come from `lib/tv/`: no upstream file changes and no build-time patch.
* **Tests**: 21 new. Each new behavior's test was seen to fail with its change taken out:
  * the walk after a Select: 4 visits of the page's tree instead of 0; the menu's sheet, the nested one and the late one, each with the line behind it undone;
  * fullscreen: with no memory, still measured at every frame; with a memory that nothing drops, 5 of the 7 fail;
  * 发表评论 and the bar: the paths stop where they did before. One test reads upstream's pages and fails when the button's icon or the bar's label changes there;
  * three for the hidden control pass before and after: they pin what mustn't change.
  * A recorded path in `tv_player_hud_test.dart` had the gap in it (Right at 点赞 stays), and now goes on to 发表评论. The tests that compared two ring painters look at the ring's rect instead, since the painter is now one object.
* **The probe**: `tool/tv_m13/logging.patch` no longer applied after `M27.2`'s rename. It applies to `main` and to this branch again, and times the work after a Select, which runs once the frame is built and so was in none of its numbers. `run.sh` takes `select` with `ALLOW_SELECT=1`, and `steps.py` has a second table for the engine's work. The new parts were tried on made-up logs and in the tests, not on a TV.
* **Verification**: analyze 0 errors, 0 warnings, 65 infos; 624 of 624 Dart tests; `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0. No Kotlin changed, so its tests are left to CI.
* **Next**: the TV run in `PLAN.md`'s section: two builds, the two numbers, then the check by eye. What gains too little is reverted.

### [2026-12-23] Milestone M27 (Task `M27.12`): The Focus Engine Does Less per Frame and Says Each Rule Once — Measured and Checked on the TV, Done

* **Status**: ✅ Done with PR #182. Both commits for less work stay.
* **Files Changed**: `docs/tv/PLAN.md`, `ARCHITECTURE.md` (§1.2's figures and the test counts) and this file, after a merge of `main` with PR #176. The code is as in the entry above.
* **The measurement** (`<physical-tv>`, 21:10–22:15 EST, 1080p AVC; dev builds of `53a68853a`, before, and `04ce27d26`, after, each with the probe, run before, after, after, before; the table is in `PLAN.md`). Two analysts derived every figure again from the raw log and agree. Medians:
  * **Select on the showing 评论 tab**: the longest single frame of the engine's work went from 4.11 to 0.90 ms (the bar was 1 ms less), and the sum over a press from 17.87 to 3.64 ms. On a 设置 category: 1.29 to 0.33 ms, and 5.39 to 2.65 ms.
  * **Fullscreen with the HUD hidden**: `engine p50` went from 0.272 to 0.060 ms (the bar was 0.1 ms less).
* **What it isn't**: smoother video or fewer late frames. In fullscreen the share of frames over 16.7 ms is no lower (6.5% before, 7.7% after), and the build time shows no gain: one block alone was lower. It saves the engine's own time. Which commit gave which gain is read from the code, not measured apart.
* **By eye** (the build after): all as it should be. 评论详情 and 对话列表, 选集, and 查看笔记 as the first press took focus, and Back gave it back. The HUD and 画质's dialog opened and closed, and the D-pad worked after each. Right past 点赞 reached 发表评论, the live room's 发送弹幕 bar took focus, and Select opened each one's box. Play and seeks were as before. Nothing was sent.
* **Not checked**: AI总结's sheet, which answers 账号未登录 while 无痕模式 is on; and this branch on the TV with PRs #181 and #176 merged in, neither of which touches the focus engine.
* **Found in the run**:
  * AI总结's icon on the video page can't be reached with the D-pad, on `main` too: a new row in `PLAN.md`'s Not Scheduled.
  * A lead for `M27.5`: seven read timeouts on the loopback, on both builds. The ripper's pace holds the next piece back for more than the player's 8 s where a video's bitrate is very low. ExoPlayer asked again at once with over a minute buffered, so nobody saw it. The cause and the smallest fix are in the task.
* **Verification** (the merged tree): analyze 0 errors, 0 warnings, 65 infos; 629 of 629 Dart tests; `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0. The Kotlin code is `main`'s, so its 193 tests are left to CI.
* **Next**: a release, which the user starts, then the phone session on `<phone-2>` (`PLAN.md`, "Order of the open work").

### [2026-12-24] Milestone M27 (Task `M27.20`): A 番剧 Has 超分辨率 Again Under mpv — Done

* **Status**: ✅ Done, PR #195 (`claude/tv-m27-20-pgc-type`). Checked on `<phone-2>`.
* **Files Changed**: `lib/utils/page_utils.dart` (upstream's, one line); `test/tv_exo_hooks_test.dart`; `docs/tv/PLAN.md`, `ARCHITECTURE.md` (§1.2's count of upstream files and the count of Dart tests) and this file.
* **Asked** (the user, 2026-12-24): whether anything else was small enough to bring in right now. This was, and it started at 20:09 EST with their yes, ahead of `M27.9`.
* **What changes**: under mpv a 番剧 has 超分辨率 in its bar again. By the code, the stored default applies to it on opening again, and the heartbeat has its `sub_type`.
* **Design notes**: `viewPgc` passes `pgcType: response.type` again, as before upstream's `628290b5c`. Nothing else in the app needed a change.
* **The check on `<phone-2>`** (20:12 to 20:25 EST, a dev build of `3f246b2f6`, one run of each case):
  1. ExoPlayer: a 番剧 plays, with no 超分辨率 in the fullscreen bar. So `M20.14`'s hook for pick 5 works.
  2. mpv, the same episode: the button is there, at 禁用. With 效率 picked, the bar says so and the picture moves. Back on 禁用 it plays on.
  3. mpv, 下一集: it plays, and the button is still there.
  4. mpv, an ordinary video from 热门 after that: no 超分辨率.
* **That 效率 does something**: mpv logs no line for the shader, so one paused frame was compared. 效率 against 禁用 differs by 1.99 of 255 on average, and by more than 8 in 7.7% of the pixels. Two shots with 效率 are identical.
* **Not covered**: a 番剧 opened with 效率 or 画质 already stored, since it was 禁用 at every open; the heartbeat's `sub_type` on a device, since 无痕模式 stops the heartbeat; and a 番剧 opened from inside an ordinary video's page, which by the code can still lack the button (`isAnim` is `late final` in a player that lives on, upstream's design).
* **At the end**: the settings were read back as they were found, 播放器内核 on ExoPlayer and 超分辨率 on 禁用. The TV wasn't used.
* **Verification**: the new test opens a 番剧 of type 4 (国创) through `viewPgc` with a faked answer and reads what the video page is given. Without the line it fails (`Expected: <4>`, `Actual: <null>`). `test/tv_exo_hooks_test.dart`, 77 of 77; `flutter analyze` on `lib` and `test`, 0 errors, 0 warnings, 66 infos. The whole list of Dart tests, 660 with this one, and the Kotlin tests ran in CI only: **TV analyze and tests** passed on `3f246b2f6`, the code the phone ran. No Kotlin changed.
* **Next**: `M27.9`.

### [2026-12-24] Milestone M27 (Task `M27.9`): The Player Comes Back as You Left It After a Fresh Link or a Retry — In Code

* **Status**: 🔄 In progress, PR #196 (`claude/tv-m27-9-comes-back`). The device check and what a review changed after it are in the next entry.
* **Files Changed**: `tv_exo_player.dart`, `tv_exo_recovery.dart`; `exo/TvExoPlayer.kt`, `exo/TvExoEngine.kt`; one line in `lib/pages/video/controller.dart` (upstream's); `test/tv_exo_player_test.dart`, `test/tv_exo_hooks_test.dart`; `docs/tv/PLAN.md`, `ARCHITECTURE.md`, `PLAYBACK_PARAMETERS.md` and this file.
* **Each bug was still there**, and each has a test that failed before its fix:
  1. **A seek while 正在刷新链接… shows** was lost. The fresh link now opens where the seek went, also when the page had read the old position already, and also in the few milliseconds of the open's own round trips, a retry's included. It never follows the page to another episode.
  2. **听视频** came back as a picture after a network retry. A retry, 重试 and upstream's own retry now keep it off; the page's own open turns it on, as before. Paused, 正在恢复画面… goes once what opened has no picture to wait for.
  3. **A video paused during a fresh link** counted as playing once the link was there or had failed, and took the sound from other apps. `play()` no longer waits for the fetch, so a later pause is the last word: after 重试, and after Play on a link that expired during a long pause.
  4. **The 解码格式 picked for this video** goes first in the fresh link's query, with the setting's order behind it. That one query only: another episode, a later 重载视频 and the lists that show the order have the setting's. One picked while the link is fetched counts too.
  5. **缓冲时长** isn't scaled by the speed in Dart any more. The bridge counts it in playing time, and follows a new speed at once. `M19.16`'s test of the scaling is gone, and a new one opens at 2x, 0.5x and 1x.
  6. **The danmaku** are taken off as the failure screen comes, by the code in a live room too, and run again once the video plays.
* **The table**: play, pause and seek in each state (open, retrying, fetching a link, failed, ended), 24 cases with the video playing or paused before. Two failed before, both a seek during the fetch. It also checks that the app counts the video as playing, and holds the sound, only when it plays.
* **Design notes**:
  * The tests run the app's own `PlPlayerController` over a page that asks for its links as upstream's does. The bugs were between the two, where a test of the player alone can't see them.
  * The danmaku are paused first and then cleared. The other way round, the canvas keeps its last picture: it draws the clearing with its next frame, and the pause takes that frame away.
  * No rewrite of the player's states was needed (Not Scheduled's "one state").
* **After two independent readers** (the same day), three more fixes, each with a test that failed before it:
  * **下集 during a fetch that then fails, and 重试**: the next episode opened in the last one's 解码格式 and 画质. A fresh link now keeps them only while the page is still at the video the player had open. The 画质's half is older than this task.
  * **A 解码格式 picked while 正在刷新链接… shows** was undone by the fresh link, right after its toast. The page's codec is now read again once the link is there (`TvExoPlayer.isStaleQuery`, which the page asks right before it picks a stream).
  * **下集 during a fetch after 降低画质**: the next episode opened in the lowered quality, and now opens in the saved one. Older than this task.
* **Left as they are**, all rare and older than this task but the third, which the seek's fix leaves:
  * Another video's page opened over one that is fetching a link starts as that one was, playing or paused.
  * A pause in the last moment of a fetch, while the page hands its new link to the player, can be missed.
  * A paused video, and a seek in that same moment: the picture is at the new place, and the bar shows the old one until Play or the next seek. Upstream writes the bar after the open, and saying the position again doesn't help, since the player's streams drop a repeat (tried). It would take one more hook in upstream's `pl_player/controller.dart`.
  * 听视频 turned off on a video that is paused and was opened as sound alone, by a fresh link or as the next episode: the picture comes back and plays. Upstream's own line in `header_control.dart`, the same under mpv.
  * Such a stream counts as having a picture when the app comes back (`bind` in `TvExoEngine.kt`), so the player seeks for one. By reading, a short break in the sound at most. A change there needs a check of its own on the way back from Home (`M20.10`).
* **For the check**: neither device's network is cut. The run applies a patch to its own build that sends the player a network error, a 403 or a decoder error over adb, and holds, answers or refuses the page's next play link. It's in no commit. What to look for:
  * `retry 1/3`, or `refetch the play link after http`, then `open gen=… start=…`: the position. The play state is the `playing=…` line after it: the page's own open always says `play=false`, and plays right after.
  * `buffer=…B/180000ms` at 2x, as at 1x.
  * No `videoDecoder start` and no `video enabled` after a retry in 听视频.
  * `videoFormat …`: the picked codec after a fresh link, also one picked during the fetch; the setting's after 下集, also when the fetch it came into failed and 重试 followed.
  * The audio focus in `dumpsys audio`, after a pause during the fetch.
* **Verification**: `flutter analyze` on `lib` and `test`, 0 errors, 0 warnings, 66 infos; 704 of 704 Dart tests, CI's own list; 250 of 250 Kotlin tests on the second whole run (before the readers' fixes, which touch no Kotlin). The first had one failure, `TvRipperProxyTest`'s `aVideoIsFilledAtThePlayersPaceOnceItHoldsEnough`, which goes by the real clock and failed on the Mac before (`M20.19`); alone it passed 3 of 3. A dev build with the check's patch compiled, also before those fixes. Each fix was also taken out or turned round in turn, and a test failed for each. `tv_patch.sh status` 39 of 39.
* **Next**: the device check, then `M20.15`.

### [2026-12-24] Milestone M27 (Task `M27.9`): Its First Device Check, and a Review's Fixes

* **Status**: 🔄 In progress, PR #196, still a draft. The cases these fixes touch are to run again on a phone and `<physical-tv>` before it merges.
* **The first device check**, on `0cadacfb9`, with a build whose errors and play links are forced:
  * **`<phone-2>`** (22:06–22:45 EST): cases 1 to 9, 6b and 8b, all passed. 1080p in the small upright player, media volume 0, 无痕模式 read back on.
  * **`<physical-tv>`** (22:46–23:09 EST): cases 1 to 5, all passed. An episode change at 2x opened with `180000ms`, as at 1x; the 4K60 AVC video came back from Home at its place with `hwRender:1, gdec:0`. `health.sh quick` was ok 8 times, and the TV was asleep at the end.
  * **Odd**: in the first of two 4K runs that played, the sound went on at once and the first picture came 3.7 s after the return. The second took 1.2 s. The decoder was catching up with the clock (254 pictures skipped). No build without this change was tried, so whose it is isn't known.
  * **Not this change, now rows of Not Scheduled**: the control bar covers 重试 and 降低画质 on the phone's small upright player, and the loading sign draws over 正在刷新链接….
* **What the review found** (Antigravity's, on the user's word before the merge: six findings, `P0-1` to `P0-6`). Each was traced in the code first, then given a test on the code as it was:
  1. **`P0-1`, real, and wider than it said**: any pick that ends in upstream's `updatePlayer` while 正在刷新链接… shows opened the old link again: 画质, 解码格式, 音质, 仍要尝试, and 听视频 turned off. So did a tap on the loading sign, and 画质 or 切换路线 in a live room while 重试 fetches. From then on the player no longer counted as fetching: a fetch that failed showed no failure screen, a later seek went to the dead link, and that link's retries ran beside the fetch.
  2. **`P0-2`, real**: 重试 after 下集 and a failed fetch asked for the new episode as a reload of the old one. It opened at the old one's place (1:30 instead of 0:07 in the test), without its SponsorBlock and a 番剧's skips. The phone's case 8b had seen it start from 0 and let it pass.
  3. **`P0-3`, partly**: the player didn't look at 正在恢复画面… again when the tracks came in. Paused in 听视频, the text stays if they come after the ready state. Media3 sends them before it, so this couldn't be seen on a device. One line all the same.
  4. **`P0-4`, real**: the toast on a stream that can't play here went by the 解码格式 from before a pick made during the fetch, and after 下集 the old episode had a toast too.
  5. **`P0-5`, not real**: the place an open starts at does outlast a failed open, but nothing reads it then. A failed player keeps every seek for its reopen anyway, and each open sets the place anew. Only `stop()` leaves it with no failure, and the app never calls that. No change.
  6. **`P0-6`, real, a comment**: "Nothing off TV." is "Nothing under mpv." now, on every hook of the fresh link's path.
* **What changed**:
  * **While a link is fetched, nothing else opens.** Upstream's `playerInit` asks `TvExoRecovery.holdsOpen` first, before it has set anything, so an open that waits leaves nothing half done. The fresh link then opens with what the page has by then: the pick, the place, playing or paused as the user left it. A fetch that fails always ends on the failure screen, and 重试 still has the pick.
  * **What tells the fresh link's own open from a pick's**: whether its query has answered. That holds in a live room too, whose query can't be stale by its episode. A 画质 picked there during the fetch is asked for once the answer is in, as another episode is on a video page.
  * **A pick in the moment the fresh link opens** (upstream pauses first and waits for it) opens right after it. It used to lose to the old stream, or come up paused.
  * **仍要尝试 picked during the fetch** is tried on the fresh link, once, and not on another episode.
  * **The settings are read late**: the 画质, 解码格式 and 音质 that the toasts and upstream's choice go by are read after the last wait, not before the bridge is asked.
  * **重试 on another episode** is that episode's first query (`fromReset: false`).
* **Files Changed**: `tv_exo_recovery.dart`, `tv_exo_player.dart`, `tv_exo_qualities.dart`; `lib/pages/video/controller.dart` and `lib/pages/live_room/controller.dart` (upstream's, hooks only: the video page's take nine lines fewer than before, the live room has three new ones, 13 lines); `test/tv_exo_fresh_link_test.dart` (new), `test/tv_exo_player_test.dart`, `test/tv_exo_hooks_test.dart`; `docs/tv/PLAN.md`, `ARCHITECTURE.md` and this file. No Kotlin.
* **Design notes**:
  * The new tests run upstream's own video page and live room, with only their requests and the bridge faked. The fake page of the older tests had the bug written into it: it expected the pick to open the old link first.
  * The player alone ignores upstream's `refreshPlayer` during a fetch, since no page is asked there.
  * No state was added to the player. What a fresh link keeps is one record (`_FreshLink`), for a video page or a live room.
* **Left as they are**, besides the list in the entry above:
  * 降低画质, or a pick, on the failure screen after 下集 and a failed fetch opens the old episode's stream under the new one's name, since the page still has the old one's links. 重试 is right. Found by reading and confirmed by a test; older than this task (`M19.9`). Fixed in the next entry.
  * 下集 in the moment any link opens (about 100 ms) is lost: upstream's page is still busy with its query. For a fresh link, fixed in the next entry.
  * A 解码格式 picked from the old episode's list after 下集 doesn't reach the new one, as in upstream. A 画质 or 音质 that is saved does.
* **Verification**: on `0cadacfb9` 26 of the 29 new tests fail; the other three hold what already worked. With the fixes `flutter analyze` on `lib` and `test` gives 0 errors, 0 warnings and 66 infos, and 749 of 749 Dart tests pass, CI's own list. The new file also passes with the branch that only phones and CI's Linux take. Parts of the fix were taken out in turn, and a test failed for each. The Kotlin is as it was at `0cadacfb9` (250 of 250). `tv_patch.sh status` 39 of 39.
* **Next**: the touched cases on a phone and `<physical-tv>`, the merge, then the review's findings on merged code.

### [2026-12-25] Milestone M27 (Task `M27.9`): What a Second Reader Found in the Review's Fixes

* **Status**: in code, PR #196. No device was used here. The cases these fixes and the last entry's touch ran later the same day: the next entry.
* **What was found**: five points, each traced in the code first and then shown by a test on the code as it was. All five were real; the first was new with the last entry's fix, the others are as old as `M19.9` or older.
  1. **Coming back to the page during the fetch**: upstream takes the player away as another page opens, and shows it again only once the page's own open is done. That open waits for the fresh link now, so the area stayed black, and a fetch that then failed left it so: no failure screen and no 重试.
  2. **The same return came up paused**: leaving the page pauses the video, and the wish to play on came with the open that waits.
  3. **An answer for a page that's gone or covered**: Back out of a video during its fetch, and its answer opened it over the video under it. The same for a video or a live room opened over the page. And a video opened over the page during the fetch came up paused, since the play state kept for the fresh link was taken by any page's open.
  4. **The failure screen after 下集 and a failed fetch**: 降低画质, or a pick in 画质, 解码格式, 音质 or 仍要尝试, opened the old episode's link as the new one's. Leaving that screen for another page and coming back ended in an error and a black area.
  5. **下集 in the moment the fresh link opens** was lost: the page was at the new episode, and the old one played on under its name.
* **What changed** (`tv_exo_recovery.dart`; the two hooks in upstream's `playerInit` changed, none was added):
  * An open that waits shows the player, and plays if the page the user came back to had played.
  * A fresh link opens only while its page is there and no other page has the player. If the page is only covered, the link opens when the user comes back.
  * The play state kept for the fresh link is for its own page. What a page says itself as the user comes back goes before it.
  * Each play link is kept with the episode it was asked for. On the failure screen of an episode the page has no link of, 降低画质 isn't offered, a pick is a 重试 (or waits for the query under way), and coming back changes nothing.
  * 下集 while the fresh link opens pauses the old episode and asks for the new one's link once the page's query is done, as upstream does at any other time.
* **Files Changed**: `tv_exo_recovery.dart`, `tv_exo_player.dart` (a comment), `lib/pages/video/controller.dart` (upstream's, hooks only, four lines fewer), `test/tv_exo_fresh_link_test.dart`, `test/tv_exo_player_test.dart`, `test/tv_exo_hooks_test.dart`; `docs/tv/PLAN.md`, `ARCHITECTURE.md` and this file. No Kotlin.
* **Design notes**:
  * The last entry's tests had no part of `view.dart`, which is why the first point got past them. They have its leaving and coming back now, for a page over another one too.
  * With no page named as the player's owner the fresh link still opens: a live room that was over the page clears the owner as it closes (`M27.10`).
* **Left as they are**:
  * 下集 in the moment any other link opens, and a pick from the old episode's list while 下集 asks for its link and nothing has failed: as in upstream.
  * A video opened over the page during the fetch opens in the 画质 the page below plays in, not the saved one, if they differ. Found by reading; the fetch keeps its 画质 where upstream keeps the saved one.
* **Verification**: of the 15 new tests 13 fail on the code before; the other two hold what already worked. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. 764 of 764 Dart tests, CI's own list; the new file also with the branch that only phones and CI's Linux take. Each part of the fix was taken out in turn, and a test failed for each but one: the check that keeps point 4's hold to the failure screen. `tv_patch.sh status` 39 of 39.
* **Next**: the touched cases on a phone and `<physical-tv>`, the merge, then the review's findings on merged code.

### [2026-12-25] Milestone M27 (Task `M27.9`): Its Second Device Check — Done

* **Status**: ✅ Done, PR #196 (`claude/tv-m27-9-comes-back`). `<phone-2>`'s cases 1 to 15 and `<physical-tv>`'s 1 to 4 ran, and one mark of the phone's case 11 was **not met** (below).
* **Files Changed**: `docs/tv/PLAN.md`, `ARCHITECTURE.md` (the count of Dart tests) and this file. The code is as it was at `d64df0d57`.
* **How**: a dev build of `d64df0d57` with the patch that forces a player's error and holds, answers or refuses the page's next play links. It's in no commit. 23 forced 403s and 3 dead live links on the phone, 7 forced 403s on the TV: no page opened while its link was held, and none opened twice after the answer or 重试. A second reading of both logs, by itself, came to the same verdict on every case.
* **`<phone-2>`** (02:14 to 03:12 EST, 720p and 1080p in the small upright player, and a few seconds of 4K for case 10's toast):
  * **Picks during the fetch** (cases 1 to 5 and 8): a seek, playing and paused; 解码格式 AVC to HEVC; 720P picked while paused and 132K while playing, each with a seek after it; HEVC picked and the fetch refused, where nothing opened for over 30 s and 重试 opened in HEVC; HEVC picked, then 下集, which came in the setting's AVC; a tap on the loading sign, which opens nothing.
  * **下集 into a refused fetch** (6 and 15): the failure screen has 重试 and no 降低画质. 重试, a pick of 解码格式 and one of 画质 each opened the new part at its start. The UP主's page and back left the screen as it was.
  * **Paused in 听视频** (7): it stays paused, and Play works. Neither 正在刷新链接… nor 正在恢复画面… was on the screen about 4 s after the open. The text was never seen up, so the run can't show it going.
  * **A live room** (9, room 5050, since 7734200 wasn't live): 画质 and 切换路线 each opened once, with sound, and so did 重试 after a refused fetch.
  * **Nothing forced** (10): one open for each pick, 下一集 and a live room's 画质. The toast on a 画质 that can't play here came once.
  * **Another page during the fetch** (11 to 14): the UP主's page opened and closed, with the link answered (11, below) and refused (12: the failure screen, and 重试 at its place). Another video opened over the page (13): only that one opened, and Back opened the first at its place, playing. Back out of a video during its fetch (14): the one below played on from its place, and the late answer opened nothing.
* **Case 11's mark was not met.** It was "the last picture, never black" after coming back during the fetch. In 4 of 4 runs, 2 playing and 2 paused, the sign (正在刷新链接… when paused) stood on plain black until the fresh link's first picture. The rest of the case passed: nothing opened before the answer, then one open at its place, playing or paused as before.
  * **How long**: as long as the fetch and the first picture take. 7 fetches of a video's link in this run weren't held and ended in a picture, all of them 重试's: the link came after 0.6 to 0.8 s, and the picture 0.9 to 1.5 s after the fetch began.
  * **Why**: the video's surface goes as the other page covers it, and coming back makes a new one. The player is stopped during the fetch, so it has nothing to draw there. Without leaving the page the last picture stays, and with nothing forced the same page and Back show the picture at once.
  * **The coordinator judged it no reason to hold the merge**: a stopped player has nothing to draw on a new surface on `main` either. That was read in the code, not compared on a device. By the code `main` opens the old link again at that moment, so its black may last a different time.
* **`<physical-tv>`** (03:13 to 03:41 EST, from the HUD with the remote):
  1. A pick, then Right three times, the link answered: HEVC, and 720P, each opened once at the place sought and played.
  2. The same with the link refused: the failure screen, no open for 14 s, and 重试 opened with the pick (1080P 60, and AV1) at the place sought.
  3. 4K60 through the guard, AV1 to AVC and back: `hwRender:1, gdec:0`, no stop by the guard, `health.sh quick` ok after each.
  4. 下集 into a refused fetch: no 降低画质, Down opened the controls and nothing played, and 重试 opened the new part at its start.
* **Not tried, or not shown**:
  * An episode whose own place isn't 0. Every new part started at 0, so the runs show that it doesn't take the old part's place, not that a part left halfway comes back there. A test covers that (`P0-2`).
  * On the phone, 画质 picked while playing (the TV's case 1 has it). After the refused fetch in the live room, whether 重试 asked for the picked 原画: the server gives 超清 for it either way.
  * On the TV, a paused video, a live room, and Select while the controls are open over case 4's failure screen.
  * 下集 within about 100 ms of the fresh link's open, which can't be timed by hand. The tests have it.
* **Seen on the way**:
  * **The media controls can say paused while the video plays**, after Back from another video (13 and 14). The cause is upstream's and older than this task: a row in Not Scheduled.
  * On the TV the sign stands on black during any held fetch. The first check's build did the same with nothing picked, so the later fixes didn't bring it.
  * On the TV, case 4's failure screen has the new part's title with the old one's time on the bar until 重试.
  * With 杜比视界 and 杜比全景声 both refused on the phone, only the toast on 音质 shows. That order in the code is older than this task.
  * One load on the TV failed unforced, a timeout from `127.0.0.1` 150 ms before a forced 403, and was opened again 4 ms later. The first check on the phone had two. The cause wasn't traced.
* **At the end**: the plain build of `d64df0d57` is on both devices, 无痕模式 was read on, and the settings changed for the runs were put back and read back. The TV was put to sleep.
* **Verification**: CI passed on `d64df0d57`, the code both devices ran: 764 Dart tests and the 250 Kotlin ones, analyze with 0 errors, 0 warnings and 66 infos. Only docs changed since; `privacy_check.sh` exits 0.
* **Next**: the merge, then `M27.21` and `M27.22` with their device check, then `M20.15`.

### [2026-12-24] Milestone M27 (Task `M27.21`): The Review of 2026-12-24, `F1` to `F3` — in Code

* **Status**: 🔄 In progress (`claude/tv-m27-21-review-high`). No device has run it yet. `F4` joins once PR #196 is merged.
* **Files Changed**: `exo/TvExoRules.kt`, `exo/TvExoAudio.kt`; `TvExoRulesTest.kt`, `TvExoPausedPictureTest.kt`, `TvExoSpeedSinkTest.kt`; `docs/tv/PLAN.md` (`M27.21`, `M27.22`), `PLAYBACK_PARAMETERS.md`, `ARCHITECTURE.md` (the count of Kotlin tests) and this file.
* **Asked** (the user, 2026-12-24): "work through the merged-code fixes (F1–F13, starting with High/Medium-High F1–F4)". Each finding was traced through the app and Media3 1.11.1, and had to fail in a test before anything changed.
* **What changes**: on a phone whose decoder goes with the surface (`<phone>`), with 后台播放 on, the picture is there after Home and back as soon as the decoder has caught up from the last keyframe, instead of after up to about 4 s, and the sound waits for it. A 倍速 refused in a video's last second goes back to 1x and says so, if there is sound left to play. The third changes nothing on the user's devices.
* **My verdicts**:

  | Finding | Verdict | Why |
  | :--- | :--- | :--- |
  | `F1`, a decoder's rate held at 60 | Partly | The rule was wrong for a decoder with a 4K point and no frame-rate range, and Android's 960 is right (`MediaCodecInfo.java`). But no decoder of the user's is one: the phones' name 480 fps, and the TV's logged caps are 120 and 60 |
  | `F2`, a phone's return while the video plays on | Real | Media3 moves its position once every 10 ms and drops a seek to the same millisecond. The seek came within 1 ms of the reading in all 6 of `<phone>`'s logged returns. No log has a return that fits, so that about 9 in 10 were dropped is inferred. The review's case with 后台播放 off isn't borne out: all 4 logged ones ran |
  | `F3`, a 倍速 that stays after its decoder failed | Real | Only when the decoder fails in about the last 0.4 to 1 s. The video did end; Dart wasn't told |

* **Design notes**:
  * `F1`: the 4K point is scaled up to 1080p by its pixels, and no further: a smaller size gets what 1080p does (2026-12-25). The review's `range ?: Double.MAX_VALUE` would have the TV asked for more than 60 on a portrait video longer than its decoders take, which is what `M20.12` stopped.
  * `F2`: always two seeks, 1 ms on and back. Asking Media3 where it is just before would leave the same gap. On `<phone>` a paused return's pair took about 0.1 s to its picture (`M20.10`). `TvExoEngine.kt` still hands `moving` in, since PR #196 changes that file.
  * `F3`: `refuse` now goes through `setPlaybackParameters`, which hands 1x on when the sink holds PCM. Media3's clock reads it there only while some is left to play.
* **The tests were part of the fault**: `TvExoPausedPictureTest` had the app's position 5 ms ahead of the player's, which Media3 never does. It's now 0 to 30 ms behind. `TvExoSpeedSinkTest`'s output kept only its first listener, so Media3's own sink heard nothing. It keeps all now, and that alone changed no result: 250 of 250 passed before any other change.
* **Failed before the fix**: `expected:<240.0> but was:<60.0>` (`F1`); `expected:<[seek 4588, seek 4587, surface]> but was:<[surface]>`, and `0 ms on: [surface]` (`F2`); `4, 48, 1.5 expected:<1.0> but was:<1.5>` (`F3`).
* **Verification**: 252 of 252 Kotlin tests, 2 of them new and 2 rewritten. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. No Dart changed, so the Dart tests are CI's to run. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Next**: the entry below.

### [2026-12-25] Milestone M27 (Task `M27.21`): A Second Reading of `F1` to `F3` — in Code

* **Status**: 🔄 In progress (`claude/tv-m27-21-review-high`, PR #197). No device has run it yet.
* **Files Changed**: `exo/TvExoRules.kt`, `exo/TvExoLoadControl.kt`; `TvExoRulesTest.kt`, `TvExoPausedPictureTest.kt`, `TvExoSpeedSinkTest.kt` (a comment); `docs/tv/PLAN.md`, `PLAYBACK_PARAMETERS.md`, `ARCHITECTURE.md` (the count of Kotlin tests) and this file, the entry above included.
* **An independent reader's four points on PR #197**, each traced first:

  | Point | Verdict | What was done |
  | :--- | :--- | :--- |
  | `F1`: beside Android's 960, a decoder of 4K at 60 gets 240 at 1080p and 60 at 480p | Real, in the rule. None of the user's devices has such a decoder: the TV logged 120 and the phones 480 at 1080p and at the smaller sizes they played | The 4K point is never scaled past 1080p |
  | `F3`: with the sink dry, Dart isn't told | Real | Written down, with its fix due with `F4`: it needs `TvExoEngine.kt`, which PR #196 changes. The test's comment said more than the test shows, and is put right |
  | `F2`: a playing return can still load its sound again | Real, and as before: the old single seek had it too | The buffer keeps 40 ms behind the position, where it kept 1 |
  | `F2`: "a seek's short gap" says too little | Real | `PLAN.md` says how long the sound waits, and the device check on `<phone>` times it |

* **How `F3`'s was found real**: a throwaway test put Media3's own `DefaultMediaClock` around its renderer and sink, and let the decoder fail at each 10 ms of the last 1.4 s. With a decoder that keeps up, Dart was told of all 71 refusals at 1.5x, all 51 at 2x and all 11 at 3x. At 3x with 2.9 s of sound a second, not told in 12 of 133 (4 packets held) and 50 of 133 (16 held); there the next video was handed 3x. At 1.5x, after a decoder that gave nothing for 0.6 s, not told in 11 of 68 and 48 of 68. The flush in `giveUp` isn't a second cause: once all is read, a decoder is only asked for more when the sink has taken its last buffer whole.
* **Failed before the fix**: `4K30, 921600 expected:<120.0> but was:<270.0>` (`F1`; at 4K60 the earlier test held 480p at 60, now 240); `1 ms on expected:<[]> but was:<[0, 100, 200, 300]>` (the buffer).
* **Verification**: 253 of 253 Kotlin tests, 1 of them new. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. No Dart changed, so the Dart tests are CI's to run. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Next**: `M27.9`'s merge, then `F4` and `F3`'s dry sink here and the device check, then `M27.22`.

### [2026-12-25] Milestone M27 (Task `M27.21`): `F4`, and a Refusal That Is Always Told — in Code

* **Status**: 🔄 In progress (`claude/tv-m27-21-review-high`, PR #197). No device has run it yet. PR #196's branch is merged in, and lands on `main` first.
* **Files Changed**: `exo/TvExoAudio.kt` (`TvExoSpeedSink`, the new `TvExoSpeedPick`), `exo/TvExoEngine.kt`, `exo/TvExoPlayer.kt`, `exo/TvExoRules.kt`; `lib/tv/tv_exo_player.dart` (one argument of the open); `TvExoSpeedSinkTest.kt`, `TvExoPausedPictureTest.kt`, `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`, `ARCHITECTURE.md`, `PLAYBACK_PARAMETERS.md` and this file.
* **What changes**: after 下集, 画质, 音质, a retry or a fresh link, the video plays at the 倍速 shown. If its sound can't be sped up, the toast says so and 倍速 goes to 1.0x, once for each open. Before, a refusal that came as the next video opened was lost: 1x played, 1.5x was shown, the danmaku ran at 1.5x, and picking 1.5x again did nothing.
* **My verdicts**:

  | Finding | Verdict | Why |
  | :--- | :--- | :--- |
  | `F4`, a refused speed that Dart misses | Real | Dart drops a word about an open that is over, and a refusal was said once. The review's fix alone isn't enough: Media3's player drops a speed it takes for its own |
  | `F3`'s second half, a sink that has run dry | Real | Media3's clock doesn't read such a sink. The entry above has the figures |

* **Tried on Media3's own player** in a throwaway test, with its two threads run by hand and stalled at random:

  | What | Before | After |
  | :--- | :--- | :--- |
  | The next open 0 to 6 ms after a pick that's refused, 112 cases: the two sides disagree | 52 | 0 |
  | 4,500 random runs of picks, 长按倍速, opens and seeks, with a decoder, without one, and with one that fails: the two sides disagree, or a refusal is told twice | 126 | 0 |
  | The decoder fails in the last 1.4 s, 1,092 refusals: Dart isn't told | 250 | 0 |

* **Design notes**:
  * The speed goes with the open, not after it: Dart's `setRate` would come one round trip later, and drops a speed it has already.
  * The sink learns the open's number on the playback thread, in order with the media, so a refusal says whose it is.
  * `rate` may be missing: the dev build's test page opens without one, at 1x.
* **Failed before the fix**: `told, audio/mp4a-latm expected:<1.5> but was:<1.0>` (`F4`); `false, 4, 5 expected:<[3.0 to 1.0 in open 1]> but was:<[]>` (`F3`); and 10 of the 12 new Dart tests, the other two being guards. Each part of the fix was then taken out by itself, 7 in all, and a test failed each time.
* **Verification**: 776 of 776 Dart tests, 12 of them new; 257 of 257 Kotlin tests, 4 of them new. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Next**: `M27.9`'s merge, then this one's device check and merge, then `M27.22`.

### [2026-12-25] Milestone M27 (Task `M27.22`): The Review of 2026-12-24, `F11` to `F13` — in Code

* **Status**: 🔄 In progress (`claude/tv-m27-22-review-touch`, on top of PR #197, which lands first). No device was used. `F5` to `F10` come later.
* **Files Changed**: `lib/tv/tv_player_zoom.dart`, `lib/tv/tv_touch_player.dart`; the new `test/tv_player_zoom_test.dart`, `test/tv_touch_player_test.dart`; `docs/tv/PLAN.md` (`M27.22`) and this file.
* **My verdicts**:

  | Finding | Verdict | Why |
  | :--- | :--- | :--- |
  | `F11`, a tap that brings the zoom back | Real | On upstream's own player view, a tap on the page or the player, or a finger that stays, let 还原屏幕's animation and a pinch's fling write again. The fling left the zoom and 还原屏幕 there |
  | `F12`, a gain named for 24-bit and 32-bit sound | Not real | `DefaultAudioSink.configure` (Media3 1.11.1's class files) puts `ToInt16PcmAudioProcessor` before the app's processors unless float output is on, and the app leaves it off. The branch the review read is never reached |
  | `F13`, a title with a stray `·` or `P` | Partly | The fault is there, but the parts come in the same reply as the video's name, and no known part lacks its number |

* **What changes for the user**: a tap right after leaving fullscreen can't zoom the small player again. The rest looks as before.
* **Design notes**: the review's reading of `F11` is right, and it names no fix. A count of two fingers wouldn't do: they can be on the page, and the fling still writes. So `TvPlayerZoom` goes by the scheduler's phase: tickers run in `transientCallbacks`, gestures don't. A new pinch stops the old fling as the second finger lands. 还原屏幕's animation isn't stopped by one, as before, and is over within 255 ms.
* **`F12`'s proof**: a throwaway Kotlin test gave Media3's sink, with the app's processors, 1 s of each PCM. Each was `pcm=16bit/48000Hz/2ch active=true`. Under 标准 at +5.4 dB a sample of 8192 came out as 15253, and under 动态压缩 as 13958. 24-bit and 32-bit gave the same 96,000 samples as 16-bit, and float ended within 2 of them. The test isn't kept, since no Kotlin changes here.
* **Failed before the fix**: the small player at 1.19x in the first frame after the tap (还原屏幕's animation) and at 1.43x (the fling), where 1x was expected; `Expected: 'P2 下'`, `Actual: ' · P2 下'`. A pinch that starts with the animation still going failed too, since the first finger let the animation write.
* **Verification**: all 668 Dart tests, 8 of them new; `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. No Kotlin changed. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Next**: PR #197's merge, this one's check on `<phone-2>`, then `F5` to `F10`.

### [2026-12-25] Milestone M27 (Task `M27.22`): The Review of 2026-12-24, `F5` to `F10` — in Code

* **Status**: 🔄 In progress (`claude/tv-m27-22-review-player`, on top of PRs #196, #197 and #198, which land first). No device was used.
* **Files Changed**: `exo/TvExoAudio.kt`, `exo/TvExoEngine.kt`, `exo/TvExoSurfaceState.kt`, `lib/tv/tv_exo_settings.dart`; `TvExoSpeedSinkTest.kt`, `TvExoDecoderRateTest.kt`, `test/tv_exo_hooks_test.dart`; `docs/tv/PLAN.md` (`M27.21`, `M27.22`, group 3), `ARCHITECTURE.md`, `PLAYBACK_PARAMETERS.md` and this file.
* **My verdicts**:

  | Finding | Verdict | Why |
  | :--- | :--- | :--- |
  | `F5`, a decoder held at 60 when the file names the rate | Not real | No DASH or live stream names one, the review's own example included. Only old single files do, at 1080p60 at most, under every cap |
  | `F6`, what the last decoder left behind | Partly | `drawnStill` could be stale, only on `<phone-2>`, and cost a needless seek. `detached` never is when it counts |
  | `F7`, a return's seek in a Hi-Res video's last 2 s | Not real any more | `M19.16` gave the decoder room for the frames that very likely failed in `M17.5` |
  | `F8`, one failed decoder ends 倍速 for that sound | Real | It lasted as long as the player, through every 下集 |
  | `F9`, the start threshold and the sink's capabilities | Not real | The call can't fail there, and nothing the app plays reads the capabilities |
  | `F10`, the large heap | Partly | The text misled. The two small faults can't happen, and the addresses are group 3's to measure |

* **What changes for the user**:
  * After 杜比全景声's decoder failed once, 倍速 can be picked again in the next video or after 下集 or 画质. Before, it was refused until the player went.
  * 缓冲大小, 缓冲时长, 直播缓冲大小 and 直播缓冲时长 say what a large buffer does: above about 300 MB here, the video's page may be closed after a leave.
  * On `<phone-2>`, a return to a paused video before its picture was there no longer loads it again.
* **Design notes**:
  * **`F8`'s scope is one open**, not a time or a count. A broken decoder is tried once for each open, and only when a speed is picked. The open's number reaches the sink on the playback thread before the open's sound (`M27.21`), so that's where the list is cleared.
  * **`F6`**: `onPositionReset` runs at each open and at each seek that Media3 doesn't drop, in order with the frames drawn. Clearing the flag at the open on the main thread could come too early: the old video may still draw.
  * **`F10`**: the room is 3/4 of the limit less 80 MB, rounded down to tens.
* **Tried in throwaway tests** on Media3 1.11.1's own renderers: `F5`'s formats with and without a rate; `F6`'s 6,000 random runs, 3,000 with a decoder that can outlive its surface. `F7`'s is kept.
* **Failed before the fix**: `open 2, 1.5 expected:<2> but was:<1>` and `expected:<1.5> but was:<1.0>` (`F8`); `open true expected:<false> but was:<true>` (`F6`); the settings' text said 本机上限 512 MB (`F10`). `F7`'s test fails on Media3's own renderer and passes on the app's.
* **Verification**: 784 of 784 Dart tests; 261 of 261 Kotlin tests, 4 of them new. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Next**: the merges of PRs #196 to #198, and one device check of this build for all of them.

### [2026-12-25] Milestone M27 (Task `M27.5`): 线程撕裂者 Passes On What It Already Has — In Code

* **Status**: 🔄 In code, on `claude/tv-m27-5-ripper-passes-on`. No device was used: the check on `<physical-tv>` is still to come.
* **Files Changed**: `TvRipperProxy.kt`, `TvRipperPace.kt`, `TvRipperProxyTest.kt`, `TvRipperPaceTest.kt`; `docs/tv/PLAN.md`, `PLAYBACK_PARAMETERS.md`, `ARCHITECTURE.md`, `docs/thread-ripper.md` and this file.
* **The timeout, traced**: `TvExoEngine` sets none, and Media3 1.11.1's `DefaultHttpDataSource.Factory` then takes 8,000 ms, which `setReadTimeout` puts on each read of the loopback. Any byte starts it again. A player whose buffer is full reads nothing, so it can't run out then.
* **Bytes held back**: real.
  * **The cause**: with 10 s held, the writer waited for 256 KiB or the piece's end, with no limit. That rule is `M18.5`'s: a piece arrives in reads of 8 to 16 KiB, and a write for each doubled the writes' CPU.
  * **In the saved logs**: both traces of 2026-12-18 are this. One piece brought 147,456 bytes in 9 s and none was sent. The other brought 409,600 in 11 s, and 262,144 were. The player then asked for the byte after the last one sent.
  * **The fix**: 2.5 s after the last write, what is there goes out. The writer looks every 250 ms, so that is within 3 s. The time starts again with each write, so a slow piece costs one write each 2.5 s. In the pace's own test (2 Mbit/s) the writes are as they were: 10 for 2.5 MiB.
  * **No byte is sent that wasn't before**: only the bytes of a copy whose 206, range and length were checked, as every write does while the player holds under 10 s. A later copy is read from where the player is. One exception is as old as those writes: a node that sends more than it said is found out at the piece's end, after its bytes went out.
* **The rescue that stopped**: real, by reading, and now in a test.
  * **The cause**: with a copy on both nodes and 10 s held, the loop that moves a silent piece on ended for good.
  * **The fix**: it goes on every 250 ms, and moves nothing while the player holds 10 s.
  * **No storm**: a move takes the place of the copies before it, 2 s after the latest at the soonest. In the test no piece had more than 3 copies and no more than 8 connections were open, of 8. Where every node is only slow (128 KiB/s), none of the 16 to 18 pieces was copied. The 12 MiB ahead of the player is counted as before.
* **The ripper's own wait**: real.
  * **The cause**: as the plan says. It is worse where a still picture begins: the last piece's bytes are owed at the new, lower rate. With 2 Mbit/s and two minutes at 0.1, the test had 60 s without a byte.
  * **The fix**: no piece waits longer than 4 s after the last was asked for, and a paced piece holds at most 4 s' worth, 64 KiB at least.
  * **Why both**: with the cap alone, 1 MiB every 4 s, a video of 0.12 Mbit/s would be filled at 17 times its rate. With the size alone, the wait after a fall of the rate was still 24 s.

| Video | Between two pieces before | Now | Pace now |
| :--- | :--- | :--- | :--- |
| 0.12 Mbit/s | 55.9 s | 4.0 s | 1.25 times |
| 0.4 Mbit/s | 16.8 s | 4.0 s | 1.25 times |
| 0.8 Mbit/s | 8.4 s | 4.0 s | 1.25 times |
| 1.6 Mbit/s | 4.2 s | 4.0 s | 1.25 times |
| 1.7, 2, 3, 6, 12, 25 and 40 Mbit/s | 3.9 s and less | The same, piece for piece, over five minutes | 1.25 times |

* **Design notes**:
  * The line is 1.68 Mbit/s with pieces of 1 MiB, the most from 8 connections on. With 并发数 4 a piece is up to 2 MiB and the line 3.36: there the old wait passed 8 s under about 1.7 Mbit/s.
  * Under about 0.1 Mbit/s the 64 KiB are more than the pace, 16 KB a second at most.
  * **Not shared**: a live room's segments are sent whole, with no pace. A segment may take 9 s there, longer than the player waits (`M27.6` has that file). A start, a seek and the pieces after them hold under 10 s, and the warm-ups are one byte each: none of this acts on them.
  * What is left of the 8 s: 4 s for the wait, then the next piece's first bytes. If its first nodes are all silent, the player can still give up.
* **Verification**:
  * 9 new tests, 7 of them on a clock of their own or the test's; the rescue's two run in real time, since the race's timers do. Each fix was taken out by itself, and its test failed: `aSlowPiecesBytesGoOutOnceThePlayerWaitedLongEnough`, `aPieceSilentAsTheBufferFallsGoesToTheNextNodes`, `aRateThatFallsDoesNotStretchTheLastPiecesTurn` for the cap, `aVeryLowBitrateWaitsFourSecondsAtMostAndKeepsItsPace` for the size.
  * The new proxy tests passed 6 of 6 times with the Mac's cores kept busy.
  * 259 of 259 Kotlin tests and 764 of 764 Dart tests, CI's own list. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` pass.
  * **Seen once**: `aVideoIsFilledAtThePlayersPaceOnceItHoldsEnough` failed in one run with the rescue's fix taken out, which its single node never reaches. Its 8 s hold 4 or 5 pieces, by where the first falls. It passed in 16 other runs.
* **Next**: the check on `<physical-tv>`, before and after: the player's read timeouts, the bytes fetched twice, `BV1fiHN6zEfx` from 1:00, starts and seeks, and 4K through the guard. Then `M27.6`.

### [2026-12-25] Milestone M27 (Task `M27.6`): A Paused Live Room Stops Downloading — In Code

* **Status**: 🔄 In code, on `claude/tv-m27-6-live-pause`, which holds `M27.5` (PR 201). No device was used: the check is still to come.
* **Files Changed**: `TvLiveAccel.kt`, `TvRipperLive.kt`, `TvRipperBridge.kt`, `TvRipperProxy.kt` (the handler, shared), `TvExoEngine.kt`, `TvLiveAccelTest.kt`, `TvRipperLiveTest.kt`, `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`, `PLAYBACK_PARAMETERS.md`, `ARCHITECTURE.md`, `docs/thread-ripper.md` and this file.
* **The pause**: real.
  * **The cause**: Media3 1.11.1 loads a room's playlist again each segment's length, and has no notion of a pause there. The player goes on asking for segments until it holds 直播缓冲大小 (64 MB by default), then for none. 直播加速 went on fetching each one announced, and held up to 32 MiB of them.
  * **Under mpv there's nothing to fix**, by reading: it stops reading once its cache is full, and ffmpeg loads the playlist only as it reads.
  * **The fix**: the player says when it's paused, and the ripper fetches nothing ahead once a paused player has also asked for nothing new in 10 s and its next segment has left the playlist. What was fetched for it, or waits to be, goes, and none of it counts as known. A resume fetches the last 4 segments at once, as a stream's first playlist does; asked for again in the pause, the next playlist brings them.
  * **The mark of 10 s**: counted from the last request's start, or its end if it was served. In a pause the player asks about each second while its buffer fills, and 5 s after a failure at most. A wrong guess can only happen in a pause: the next segment is then fetched as it's asked for, not ahead.
  * **Why the pause is told**: mpv with 直播缓冲时长 reads nothing for a third of that time while it plays. By the time alone, it would lose what is fetched ahead for it. A room in 画中画, or with only its sound, plays.
  * **A room opened again** counts as playing until its player says otherwise, and as having just asked, since the ripper's part goes over to the next player, which may be mpv.
* **The resume**, by reading: the picture comes at once from the player's own buffer, as before. After a long pause that buffer ends where the room was paused, and the next segment has left the playlist. Media3 then reports it, and the player opens the room again at the live edge. The ripper fetches ahead again from the key press on, so that opening finds its segments there, as before, unless the buffer held only a second or two (below).
* **A second reader's four points** (the same day; nothing that blocks): all real, each fixed and with a test.
  * **A resume waited for the next playlist**, up to 1 s, before it fetched ahead again. Now it starts with the key press, from the playlist it has. That one must be no older than 3 s: a room starts about three segments of 1 s before the end, so of an older one the player would ask for nothing.
  * **In a room whose playlist reaches back over about 10 s**, the rest came while the player's next segment was still listed. Now it waits until that one has left. Of the reader's two ways this is the simpler: the segments' numbers are read already. The other, the longer of 10 s and the playlist's length, needs the lengths too, and would end a segment too early for a player at the live edge. Most rooms list 6 to 9 s, and rest after 10 s as before.
  * **A paused player stuck on one segment** asked for it every 5 s, and never came to rest. Asking again for the one that just failed, or that it gave up on, no longer counts; the first one served does. It took a few lines.
  * **A stream opened while paused** had no test. The same open with the ripper's part handed over from the last player was at fault too: it rested on its first playlist. Such a room now counts as having just asked.
  * **By a model of the player** (real time, over the real server; not in the repository), on `main` at `5daf5ec7d`, the first version and now:
    * A 15 s playlist, a stream faster than one connection, paused 20 to 23 s: opened again at the live edge in 0, 12 and 0 of 12 runs.
    * 直播缓冲时长 2 s, two pauses of 11 to 12 s with 1.5 s of play between: from the end of the buffer until 2 s are there again, 75–85, 396–828 and 369–454 ms, 6 runs each. On a faster line 70–82, 73–330 and 66–76 ms.
    * So one case is still slower than `main`, by about 0.3 s: with half a second of buffer left, four segments don't come in time. Holding them through the pause would be the whole download again.
* **The video mirror**: real, by reading. With only a `upos-` host in 自定义节点, a room had its own node and the mirror, and each second copy went to the mirror. What a mirror answers for a live segment wasn't tried.
* **Out of memory**: real. The live path caught exceptions, not errors: the thread ended the app, and the segment's request waited 8 to 9 s.
  * **Fixed on each thread of the live path**: a copy, a segment's own thread, a thread that can't be had, the node probe's timer, the loopback server's loop and the watcher of each request. The timer that closes a replaced session keeps its failures to itself.
  * No node is blamed for it.
  * **Not covered**: OkHttp's own threads, the same for videos; and a memory so full that the server can't even take a connection, which ends that room's server but not the app.
* **The live room 15 s behind after Home**: explained, not from this fault and not touched. In the log of 2026-12-24 the room began 5.0 s behind, was paused for 10.5 s, and came back 15.1 s behind; 21 s later it was 14.7 s behind. It goes on where it was paused, and Media3's settings here never make it catch up. Whether a return should go to the live edge is the user's to decide.
* **From `M27.5`, a segment that takes over 8 s**: real and left. The ripper sends a live segment whole, so the player's 8 s can run out first, and the segment starts again. It needs sending in parts, not a small fix. A segment that failed is now always reported by 8 s.
* **Verification**:
  * 24 new Kotlin tests and one in Dart, which reads the player's source. The pause's run on a clock of their own. Each fix was taken out by itself, and a test failed each time; for the second reader's points, 15 parts.
  * The live tests passed 10 of 10 times with the Mac's cores kept busy.
  * 294 of 294 Kotlin tests and 785 of 785 Dart tests, CI's own list, with `main` at `5daf5ec7d` in. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` pass.
* **Next**: the device check, before and after: the bytes of a room paused for 10 minutes, the resume, 15 minutes of ordinary play, and Home and back. Then `M27.11`.

### [2026-12-25] Milestone M27 (Tasks `M27.5`, `M27.21`, `M27.22`): The Device Checks and the Merges — Done

* **Status**: ✅ Done, all three. PR #201 (`M27.5`) merged at 15:58 EST, and PRs #197 (`M27.21`), #198 and #199 (`M27.22`) at 16:16 EST. Used: `<physical-tv>`, `<phone-2>` and `<phone>`. None of it is in a release yet.
* **Files Changed**: docs only: `docs/tv/PLAN.md`, `PLAYBACK_PARAMETERS.md`, `docs/thread-ripper.md` and this file. What the code changes is in the entries above.
* **`F2` on `<phone>`** (15:46 to 16:12 EST; `BV1kMxM6FECM`, 后台播放 on for the run, Home and back after about 3 s while playing). "Without" is PR #196's build, and "with" is PR #200's, which holds #197 to #199:

  | | Returns | Picture moves again | Over 1.5 s | Sound |
  | :--- | :--- | :--- | :--- | :--- |
  | Without, 1080p60 | 10 | 0.16 to 3.25 s, median 0.43 | 3 | goes on in 9; stops for 0.13 s in 1 |
  | Without, 4K60 | 4 | 0.36, 0.60, 0.74 and 3.18 s | 1 | goes on in 2; stops for 0.32 and 0.68 s in 2 |
  | With, 1080p60 | 8 | 0.15 to 0.41 s, median 0.26 | 0 | stops in all: 0.31 to 0.61 s from the pause to the first sound |
  | With, 4K60 | 6 | 0.26 to 1.22 s, median 0.63 | 0 | stops in all: 0.46 to 1.41 s |

  * No return with the fix loaded anything again. Paused, 5 of 5 kept the position, with the picture 14 to 18 ms after the last one shown.
  * **The user took the trade**, at 16:15 EST: "Merge it, and leave a task in not-scheduled to investigate the sound later".
  * The run was cut short, since the user needed the phone.
* **`M27.21` and `M27.22` on `<physical-tv>`** (03:48 to 04:44 EST, one plain build and two with patches that aren't in the repository) and **`<phone-2>`** (07:14 to 08:29 EST, a plain build): nothing worse, and the fixes hold. `PLAN.md` has each finding's result.
  * **Thin places**: `F4`'s and `F8`'s cases ran once each, and no build without those fixes ran beside them. `F6`'s real test counts 6 of 20 tries: in the other 14 the picture was there before the leave. `F11`'s pinches weren't run: they need a hand, and are the user's to try.
  * **A paused video's picture** isn't within one frame, as `M20.10` said. At 60 fps the TV drew one 2 to 4 frames (33 to 67 ms) early in 6 of 6 returns, with the position exact. `<phone-2>`'s first return is a frame or two late and the next ones 1 to 3 early, once 4 or 5. By the code a paused return on the TV hasn't changed since `M20.10`, though the one older return at 60 fps that can be counted was on the same picture. `M20.10`'s text is corrected, and the rest is a row in Not Scheduled.
  * **A return while playing on the TV** still has sound over a still picture until the next keyframe (`M17.6`, decision 3): at 4K60 the sound came 0.49 s and the picture 2.91 s after the return, once.
  * **Seen, and not looked into**: on the TV Android's media session says 1.5x while a live room plays at 1x. On `<phone-2>`, once in about 8 opens by link, it stayed empty while the video played, so the lock screen's controls did nothing until the video was opened again.
* **`M27.5` on `<physical-tv>`** (about 13:00 to 14:46 EST; `main` before it against PR #201, both with a patch that only counts):

  | What | Mark | Before | After | |
  | :--- | :--- | :--- | :--- | :--- |
  | The still stretch of `BV1fiHN6zEfx`: plays where the player gave up | none after | 4 of 4, and 8 of 9 with the returns' plays | 0 of 4, and 0 of 9 | Met |
  | An ordinary 1080p video | no rebuffer, no more timeouts, bytes within 10% | 0 rebuffers in 2 runs | 1 of 0.13 s, then 0 | **Missed**; the rest met |
  | 10 starts each, median | at most 100 ms slower | 823 ms from 0:00, 2,302 from 1:00 | 922 and 2,286 ms | Met by start place; one median of all ten is 1,498 to 1,752 ms |
  | 10 seeks out of the buffer each, median | at most 100 ms slower | 944 ms | 1,090 ms | **Missed**; all 33 and 32: 1,084 to 894 ms, undecided |
  | 5 returns from Home each | none | still for over 2 s in 5, a timeout in 4 | still in 5, a timeout in 0 | They don't go together |
  | 4K60 AVC for 186 s | no drop to the GPU, no rebuffer, no timeout | not run | 0 of 11,156 frames dropped | Met, at a light load |

  * **What it shows** is the shorter wait between two pieces. Nothing was held back in any of the 8 timeouts, so the 2.5 s write and the rescue weren't met on the TV, only in the JVM tests. No saving in the bytes from the CDN can be seen.
  * **The misses are probably chance**: the change does nothing while the player holds under 10 s. A loss of 100 ms isn't ruled out.
  * **The user merged it all the same**, told of the misses: "Merge".
  * **From the two readers of the code**, both older than the change: a slow piece whose first two nodes are silent still outlasts the player's 8 s (a row in Not Scheduled), and silent copies keep their memory (`M27.11`).
* **Verification**: docs only. The figures are from the runs' own reports, each read again by an analyst but for `<phone>`'s. `agents_sync.sh --check` and `privacy_check.sh` pass, and the docs' links lead somewhere.
* **Next**: `M20.15`, then `M20.20` and `M20.16`; and `M27.6`.

### [2026-12-25] Milestone M27 (Task `M27.6`): The Device Check — Done

* **Status**: ✅ Done, on `claude/tv-m27-6-live-pause` (PR #203). Used: `<physical-tv>` and `<phone-2>`, 18:12 to 20:51 EST. Not in a release yet.
* **Files Changed**: docs only: `docs/tv/PLAN.md` and this file. What the code changes is in the "In Code" entry above.
* **How**: `main` at `5daf5ec7d` (before) against the branch at `fd37f4969` (after), both with a patch that only counts, on one 1080p AVC room of about 6 Mbit/s. `<phone-2>` ran only the after build. An analyst counted every figure again from the logs.

  | On `<physical-tv>` | Before | After |
  | :--- | :--- | :--- |
  | A pause of 10 min, once each: its last 3 min | 45.6 MB/min | 0.00 MB/min |
  | The whole of that pause | 444 MB | 67 MB |
  | What the ripper holds at its end | 22.8 MB | 0.001 MB |
  | The app's memory (PSS), from play to 9 min of pause | 163 to 267 MB | 158 to 238 MB |
  | Resume after 10 min, 160 s and 160 s: from the key to play | 0.04 to 0.05 s | 0.04 to 0.05 s |
  | The room opens again 87 to 89 s later: until its picture | 0.45, 0.47 and 0.42 s | 0.73, 0.44 and 0.43 s |
  | 10 pauses of 5 s | no error, 0.04 to 0.05 s to play | the same, and the ripper never rested |
  | 15 min of play, once each: bytes from the CDN for each one passed to the player | 1.001, no rebuffer | 1.001, no rebuffer, and the ripper never rested |
  | Home and back while paused, 5 times | no error, no rebuffer | the same; the fifth time the player's buffer was full and the ripper rested, and the resume was as quick |
  | 直播缓冲时长 at 2 s, two pauses close together, 5 rounds: the reopening, median | 0.48 s of 7 | 0.72 s of 6, one of 2.17 s |

* **A pause under about a minute and a half saves nothing.** The player fills its own buffer first: 87 to 88 s here, with 直播缓冲大小 at 64 MB. The ripper rests about 95 s into the pause, once, and lets go of what it held.
* **Too few to settle**: whether the reopening is slower with 直播缓冲时长 at 2 s. It leans 0.24 s that way, and the model of the player had said about 0.3 s. The user's setting is 不限制. One run of 15 minutes each can't rule out a rare rebuffer either.
* **On `<phone-2>`**: 3 minutes each of 画中画, only the sound behind Home (后台播放 on), and mpv: the stream went on to the player all through, with no rest. One pause of 10 minutes: nothing fetched in its last 3, play 0.04 s after the resume, and one reopening of 0.11 s.
  * **A stall of 1.9 s**, on the first of four returns from 画中画. The ripper wasn't resting anywhere near it, so the rest didn't cause it. No before build ran there to compare.
  * **Under mpv** the ripper held 21 to 23 MB all through ordinary play. Whether that is new isn't known, for the same reason.
* **Home and back**: each trip leaves the room 18 to 20 s further behind, on both builds, since it goes on where it was paused.
* **Not run**: the sound with the screen off (the phone locks with a PIN), a room whose playlist reaches back over 10 s, and a network outage in a pause. Running out of memory and the video mirror stand on their JVM tests.
* **Found on the way**: after a long pause's resume, both builds fetch at the full rate until the room opens again, 61 to 69 MB each time, and the player takes none of it. A row in Not Scheduled has the reason, from reading the code. It isn't in `M27.11`, which is about videos and other files.
* **Verification**: docs only; no code changed since the entry above, but for `main` coming in with docs. `agents_sync.sh --check` and `privacy_check.sh` pass.
* **Next**: `M27.11`, next in group 3; and `M20.15`.

### [2026-12-26] Milestone M27 (Task `M27.11`): 线程撕裂者's Smaller Faults — In Code

* **Status**: 🔄 In code, on `claude/tv-m27-11-ripper-faults`. No device was used: before-and-after 4K measurement on `<physical-tv>` is still pending.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/tv/ripper/TvRipperProxy.kt`, `TvRipperHosts.kt`, `TvRipperBridge.kt`, `android/app/src/main/kotlin/com/example/piliplus/tv/TvBridge.kt` (one-line context pass), `android/app/src/test/kotlin/com/example/piliplus/tv/ripper/TvRipperHostsTest.kt`, `TvRipperProxyTest.kt`, `docs/tv/PLAN.md` and this file.
* **What changed and why** (each kept self-contained so any performance sub-change that gains nothing on the TV can be reverted while keeping the ban fix):
  * **DNS lookup stall (`TvRipperProxy.kt`)**: added `TvRipperDns` with a 2.5 s timeout (`LOOKUP_TIMEOUT_MS`), coalesced concurrent lookups per host, and a 60 s negative cache (`FAIL_CACHE_MS`) cleared on network change (`clearDnsCache()`). Timed-out lookups rest the node without adding a ban strike; cached hits call `TvRipperResolver.rest(url)` and skip `warmOne`'s `answered(url, ...)` update so a sub-millisecond hit never looks fast. Non-timeout `UnknownHostException` failures are cached for 60 s and remain normal failure strikes.
  * **Ban strikes (`TvRipperHosts.kt`)**: `TvRipperBans.success(url)` clears non-refusal strikes for `url.host` and re-judges, lifting non-refusal bans after a later success while keeping refusal strikes (4xx) unchanged. Differs from upstream's ripper on purpose.
  * **Fast-path ban check (`TvRipperHosts.kt`)**: `allowsNode` and `allows` return immediately when `banned.isEmpty()`, and `allows` computes `address(url)` once when anything is banned.
  * **Cross-open node timings (`TvRipperHosts.kt`, `TvRipperProxy.kt`, `TvRipperBridge.kt`, `TvBridge.kt`)**: added `TvRipperNodeTimings` (10-minute TTL, cleared on network change), shared through `TvRipperBridge` across opens. `TvRipperResolver.warmCandidates()` ranks known-fast nodes (`<= 1,500 ms`) first, then unmeasured nodes, then known-slow nodes (`> 1,500 ms`), and `TvRipperProxy.warm()` uses it. `TvBridge.kt` passes `activity.applicationContext` to `TvRipperBridge.register` so a `ConnectivityManager.NetworkCallback` (API 24+) calls `onNetworkChanged()` when the active network changes or drops (including offline-to-new-network recovery).
  * **Free losing replica buffers (`TvRipperProxy.kt`)**: `Feed.finish()` keeps only the single longest replica with bytes (removing losers first so the winner stays visible to the writer thread; releasing all if none received bytes), and calls `Receiving.release()` to drop `data`, `visible` and `onData` under a leaf lock so late reads on a cancelled copy cannot throw or repopulate `visible`.
* **Verification**:
  * 9 new Kotlin unit tests (5 in `TvRipperHostsTest`, 4 in `TvRipperProxyTest`), including a race check that caught a shadowed recursive `lookup()` call in `TvRipperDns` (fixed by renaming the lambda parameter to `resolver`) and a post-`putIfAbsent` negative-cache re-check.
  * Full Kotlin suite (`:app:testDebugUnitTest -x compileFlutterBuildDebug`): 302 of 303 passed on the run; `TvRipperProxyTest.aVideoIsFilledAtThePlayersPaceOnceItHoldsEnough` hit the known wall-clock boundary flake (`paced at 270336.0 B/s`, just under `275251.2`) and passed on re-run without changing the test.
  * `flutter analyze --no-pub --no-fatal-infos lib test`: 0 errors, 0 warnings, 66 infos.
  * Dart tests (CI's list): 785 of 785 passed.
  * `tv_patch.sh status`: 39 of 39 applied; `agents_sync.sh --check` and `privacy_check.sh` pass.
* **Next**: guarded 4K before-and-after measurement on `<physical-tv>` (start times, warm-up node choice on reopen, DNS stall recovery if seen, and 4K start heap peaks with `M27.11` on vs `main`), then keep what pays off and drop what gains nothing except the ban fix.

### [2026-12-26] Milestone M27 (Task `M27.11`): The Device Check — Done

* **Status**: ✅ Done, on `claude/tv-m27-11-ripper-faults` (PR #209). Used: `<physical-tv>` (4K guarded runs). Not in a release yet.
* **Files Changed**: docs only: `docs/tv/PLAN.md` and this file. What the code changes is in the "In Code" entry above.
* **How**: paired interleaved `B1c, F1, F2, B2` comparing `origin/main` (`71ad15816`, `B`) vs PR #209 (`429fd942e`, `F`), independently verified by two analysts. (`B1` dry run was excluded: the dev app self-reclaimed `c2.android.aac.decoder` after a single Back left the player stacked, and `B1c` reused that PID.)
* **Safety & Guard**: 24/24 valid opens `hwRender:1, gdec:0`, 24/24 `DEVICE` 3840x2160 (`V0_BT709` AVC, `0x10860000` DV), 0 `loadError`, 0 `PlaybackException`, 0 `TvRipper` warnings, 0 `cannot dequeue -19`, and 0 non-app `MediaCodec::reclaim`. Saved guard logs show `media.player: ok, 0.08 s` across `B1c, F1, F2, B2`.
* **Rebuffers & `C2BqBuffer`**: `B` had 1 mid-play rebuffer (`B2/dv1`: 1,886 ms) and 2 `C2BqBuffer` consecutive-failure warnings (`B1c/dv2`, `B2/dv1`); `F` had 0 of both.
* **Metrics**:

  | On `<physical-tv>` | `B` (`origin/main`) | `F` (PR #209) | Paired `F − B` |
  | :--- | :--- | :--- | :--- |
  | 4K60 AVC `firstFrame` (`avc1`–`avc3`, n=6 each) | med 928 ms (713–1,708) | med 1,034 ms (658–1,426) | med 0.0 ms (+3/−3, `p=1.00`, variance not slowdown) |
  | 4K60 AVC `firstFrame` incl. `reopen1` (n=8 each) | med 993.0 ms | med 991.0 ms | med −57.0 ms (`p=0.73`) |
  | 4K60 AVC `reopen1` (n=2 each) | 1,326, 1,042 ms (med 1,184) | 943, 966 ms (med 954.5) | `p=0.50` |
  | 4K Dolby Vision `firstFrame` (n=4 each) | med 3,958.5 ms (2,747–5,407) | med 2,571.0 ms (2,230–4,202) | med −1,727.5 ms (`p=0.625`); 0 dropped frames on all 8 DV opens |
  | Java heap (n=12 each) | med 69.6 MiB (43.6–90.6) | med 68.7 MiB (50.5–82.7) | `p=0.39` |
  | Native Heap PSS (paired, n=12) | — | — | med −3.95 MiB (0/12, `p=0.0005`); fresh-PID `F2 − B2` −3.33 MiB (0/6, `p=0.031`) |
  | Fresh-PID max `VmPeak` (`/proc/<pid>/status`) | `B2` 2,363.5 MiB | `F1` 2,366.6 MiB, `F2` 2,361.1 MiB | flat (`B1c` reused `B1` PID: 2,427.2 MiB, elevating `VmHWM` and RSS) |

* **Caveats**:
  * Plain dev builds omit per-request `TvRipper` DNS, warm-up, and replica-free logs, so those behaviors stand on their JVM unit tests.
  * `AVC` dropped frames totaled `B1c` 86, `F1` 175, `F2` 210, `B2` 266 (`F` inside `B2` range).
  * `m2018`'s `space=` line (`VmSize` on Home leave) was not triggered to avoid Home bounces.
* **Verdict**: no regressions; all 5 sub-changes kept.
* **Verification**: docs only; no code changed since `429fd942e`. `agents_sync.sh --check` and `privacy_check.sh` pass.
* **Next**: `M27.4` (held seeks) and `M20.15` (截图 in ExoPlayer).

### [2026-12-26] Milestone M27 (Task `M27.19`): 相关视频 Can Turn Into a Grey Box After Back — Done

* **Status**: ✅ Done 2026-12-26, on `claude/tv-m27-19-related-back` (PR #208). Checked on `<physical-tv>`.
* **Files Changed**: `lib/pages/video/related/controller.dart`, `lib/pages/video/related/view.dart` (+7 / −3 lines total, upstream's), `test/tv_related_controller_test.dart`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, and this file.
* **Root cause**: when a video opens in fullscreen, `VideoLayout` skips laying out `body` (`if (!isFullScreen)`), so `RelatedVideoPanel` is not mounted yet. Both recorded crashes (`m2012-fix` and `m2017-tv`, 2026-12-24) opened a video, then opened live room `5050` (`/liveRoom`, which pushes `int` `5050` as `Get.arguments` in `PageUtils.toLiveRoom`). Pressing Back on `/liveRoom` ran `PlPlayerController.onPopInvokedWithResult(false, null)` → `triggerFullScreen(status: false)` on the shared singleton `PlPlayerController` *before* `/liveRoom` popped. The covered `VideoDetailPage` rebuilt with `isFullScreen == false` while `Get.arguments` was still `5050`, inflated `RelatedVideoPanel`, and `RelatedController` threw `NoSuchMethodError: Class 'int' has no instance method '[]'. Receiver: 5050. Tried calling: []("bvid")`. Stacked video pages also read the top video's `bvid` instead of their own.
* **Fix**: `RelatedController` now accepts an optional `String? bvid` (falling back to `Get.arguments['bvid']` only when omitted), and `RelatedVideoPanel` passes `Get.find<VideoDetailController>(tag: widget.heroTag).bvid`, matching `VideoReplyController`. `VideoDetailController.bvid` is read from the page's own `heroTag` and also stays current across episode switches.
* **Verification**: `test/tv_related_controller_test.dart` covers both `/liveRoom` (`int` `5050`) and stacked video pages (`BV1videoB0002` over `BV1videoA0001`). Pre-fix it failed with `NoSuchMethodError: Class 'int' has no instance method '[]'. Receiver: 5050. Tried calling: []("bvid")` and `Actual: 'BV1videoB0002'`; post-fix both pass and request `Api.relatedList` with `BV1videoA0001`.
* **TV check** (2026-12-26, `<physical-tv>`, 无痕模式 ON, `默认画质 1080P 60帧`, `线程撕裂者` ON, run through `tool/tv_m17/run.sh`):
  * **Pre-fix repro (`origin/main` `71ad15816`)**: single video → live room `24158116` didn't throw (Video 1 mounted `RelatedVideoPanel` before fullscreen); stacked (`BV1fiHN6zEfx` → `BV1kMxM6FECM` → live room `5050` → Back) reproduced 2/2 (`NoSuchMethodError: Class 'int' has no instance method '[]'. Receiver: 5050. Tried calling: []("bvid")` at `RelatedController`, solid grey box).
  * **Post-fix (PR #208 `916122a0d`)**: 3/3 live-room-over-fullscreen-video flows (live `5050` ×2, `24158116` ×1) + 1/1 stacked video (`BV1fiHN6zEfx` → `BV1kMxM6FECM` → `BV1uV4y1d7K2` → Back ×2 showing `BV1kMxM6FECM`'s own 相关视频) passed. 0 `NoSuchMethodError`, 0 `RelatedController`, 0 `ErrorWidget` / Flutter error lines.
  * **Guard & health**: decoder starts read `hwRender:1, gdec:0` (5/5 before, 11/11 after); 1 `MediaCodec::reclaim` from the dev app PID (not launcher), 0 `cannot dequeue buffer -19`; `media.player: ok, 0.13 s`.
* **Next**: merge PR #208 once checks are green (docs update only; no code changed since `916122a0d`).

### [2026-12-26] Milestone M27 (Task `M27.4`): A Held Seek Costs Less — In Code

* **Status**: 🔄 In code 2026-12-26, on `claude/tv-m27-4-held-seek`. No device was used: before/after held-seek measurements on `<physical-tv>` (1080p and guarded 4K) are pending.
* **Files Changed**: `lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, and this file.
* **What changed and why**:
  * Every rapid repeat during a held seek previously triggered a full `_pl.seekTo(target)` and `.whenComplete(() => _pl.play())`, clearing danmaku and cancelling out-of-buffer ripper requests on intermediate positions. (`M28.1` / PR #207 already completed the second item by isolating seek preview updates to `_seekState`.)
  * `_seekRelative` now dispatches the first seek immediately and starts a 280 ms coalesce timer (`_kSeekCoalesceInterval`). Subsequent presses inside the window still update `_virtualSeekTarget`, `_virtualSeekSource`, and `_seekState.value` immediately, while recording `_pendingSeekTarget` / `_pendingSeekSource` to flush on the next 280 ms tick. The timer reschedules after flushing a pending target so long holds keep at most one seek per 280 ms.
  * Pending targets always flush on key release (`KeyUpEvent` of `Left`, `Right`, `FastForward`, `Rewind`, both HUD open and hidden), on play or pause (`_pause`, `_play`, `_togglePlayPause`, and media Play/Pause/PlayPause keys), and when `_hideHud` runs (auto-hide timer, Back/Escape, menu key).
  * A pause or playing-to-paused toggle bumps `_seekPlayGeneration` and flushes with `playAfter: false`, preventing either the flushed seek or an already in-flight seek's `.whenComplete` from calling `_pl.play()` and undoing the pause.
  * Pending seeks are dropped when `_currentSource` changes (checked on tick, release, and next repeat), when `plPlayerController` swaps, or in `dispose()`. In-flight seeks also check source identity and `mounted` before calling `_pl.play()`.
  * Preserved the `M19.16` Hi-Res FLAC completed-end guard: non-pause seeks only call `_pl.play()` when `state.completed != true`.
* **Verification**: updated `N14: held FF and REW repeat, as the arrows do` to reflect coalescing (3 rapid events flush `[first, last]`) and added 8 `M27.4` tests covering immediate first seek + 280 ms coalescing, key release flush (HUD hidden and open), pause staying paused (including in-flight seek), PlayPause toggle pausing without playing after, Play flushing and playing, HUD hide flush (Back and menu key), source/episode change drop + `dispose()` cleanup, and Hi-Res FLAC completed-end guard on flushed seek. Full CI checks pending below.
* **Next**: `<physical-tv>` before/after held-seek measurement (1080p, then 4K through `tool/tv_m17/run.sh`): CPU, dropped frames, and release-to-picture latency.

### [2026-12-26] Milestone M27 (Task `M27.8`): Run Reports That Don't Mix Two Runs, and Docs That Match the Tools — In Code

* **Status**: 🔄 In code, on `claude/tv-m27-8-run-tools-docs`. Offline tool and log verification done; one live `health.sh quick` check on `<physical-tv>` is pending before marking `✅ Done`.
* **Files Changed**: `tool/tv_m17/{report.sh,cadence.py,layer.py,health.sh}`, `tool/tv_m13/steps.py`, `tool/tv_m12/{lib.sh,variants.sh}`, `tool/tv_m13/run.sh`, `tool/tv_m18/{bench.patch,bench.py}` (deleted), `test/tv_path_harness.dart`, comment-only edits in `android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoEngine.kt`, `android/app/src/main/kotlin/com/example/piliplus/tv/ripper/{TvRipperAuto.kt,TvRipperHosts.kt,TvRipperProxy.kt}`, and `android/app/src/test/kotlin/com/example/piliplus/tv/ripper/{TvRipperAutoTest.kt,TvRipperHostsTest.kt,TvRipperProxyTest.kt}`, plus `docs/tv/{DEV_NOTES.md,PLAYBACK_PARAMETERS.md,README.md,README.en.md,PLAN.md,PROGRESS.md}`.
* **What changed and why**:
  * **Exact run-folder matching**: `tool/tv_m17/report.sh` and `tool/tv_m13/steps.py` now match `^[0-9]{8}-[0-9]{6}-<name>$` (with literal name equality and directory check) so asking for `accel0` never reads `b-accel0`.
  * **Relative cadence threshold**: `tool/tv_m17/cadence.py` uses `limit = 1.5 * median` (keeps `25.0 ms` at 60 fps and uses `50.0 ms` at 30 fps) and prints `over <limit> ms`; `tool/tv_m17/layer.py` parses that text and prints the limit alongside the layer's fps.
  * **Early hang signs in `health.sh`**: both `quick` and full modes check logcat for launcher `MediaCodec::reclaim(` (matching launcher PID from `pidof` or launcher log lines, never the dev app's `keep callback message for reclaim`) and `cannot dequeue buffer -19` spanning more than 5 s per `(pid, tid)`. An optional `--log-file <path>` (or `HEALTH_LOG_FILE`) runs the log check offline without `adb` or `ANDROID_SERIAL`. Full mode now exits with the check's status code.
  * **Deleted obsolete bench tool and updated stale docs/comments**: removed `tool/tv_m18/{bench.patch,bench.py}` and their references in `DEV_NOTES.md`, `PLAYBACK_PARAMETERS.md`, and `docs/tv/README*.md`; fixed `report.sh`'s documented invocation in `PLAYBACK_PARAMETERS.md` and `tv-pr-privacy.yml`'s trigger (`edited` only) in `docs/tv/README*.md`; updated the 5 pre-archive study paths to `docs/tv/archive/` and the ripper Kotlin comments that named deleted Dart files (`auto_concurrency.dart`, `cdn_resolver.dart`, `range_proxy.dart`, `thread_ripper_auto_test.dart`, `thread_ripper_test.dart`).
* **Verification**:
  * `report.sh` and `steps.py` tested in a temp dir containing `20261226-010000-accel0` and `20261226-020000-b-accel0`: each reads only its own folder.
  * `cadence.py` and `layer.py` tested on synthetic 30 fps (33.3 ms -> `over 50.0 ms 0 (0.0%)`, `limit 50.0 ms`) and 60 fps (16.7 ms -> `over 25.0 ms`, `limit 25.0 ms`) samples.
  * `health.sh quick --log-file` warned and exited 1 on the 2026-12-23 hang logcat (launcher `MediaCodec::reclaim` and `cannot dequeue buffer -19` > 5 s), and printed `ok` and exited 0 on a clean logcat containing only dev app `keep callback message for reclaim`.
  * Full `/tv-checks` (Flutter analyze, Dart tests, Kotlin Gradle unit tests), `tv_patch.sh status`, `agents_sync.sh --check`, and `privacy_check.sh` — see PR checks / worker report.
* **Next**: run one live `./tool/tv_m17/health.sh quick` on `<physical-tv>`, then mark `M27.8` `✅ Done` and merge.

### [2026-12-26] Milestone M27 (Task `M27.8`): Live `health.sh` Check — Done

* **Status**: ✅ Done, on `claude/tv-m27-8-run-tools-docs` (PR #212). Live check ran on `<physical-tv>`.
* **Files Changed**: `tool/tv_m17/health.sh` (`052cd84ae`), `docs/tv/{PLAN.md,PROGRESS.md}`.
* **Fix from first live run**: the first live TV run caught a `SIGPIPE` (`rc=141`) in `tool/tv_m17/health.sh` where the `python3` heredoc shadowed `sys.stdin` on the `"-"` pipe. Fixed in `052cd84ae` by streaming `logcat -d -v threadtime` to a `mktemp` file cleaned up via `trap ... EXIT` and removing the dead `"-"` stdin path.
* **Verification**:
  * Offline stub-`adb` checks on `052cd84ae`: clean log, empty log, and 27 MB 2026-12-23 hang log all passed with zero `SIGPIPE`.
  * Live `<physical-tv>` re-check (`2026-12-26`, `052cd84ae`): **PASS** — `quick`: `media.player: ok, 0.12 s` (exit `0`, zero `SIGPIPE`/`WARN`); full: `media.player: ok, 0.28 s` (exit `0`, zero `SIGPIPE`/`WARN`).
  * Docs checks: `./tool/agents_sync.sh --check`, `./tool/privacy_check.sh --worktree`, and `./tool/privacy_check.sh --range origin/main`.
* **Next**: merge PR #212 once checks are green.

### [2026-12-26] Milestone M27 (Task `M27.4`): A Held Seek Costs Less — Done

* **Status**: ✅ Done 2026-12-26, on `claude/tv-m27-4-held-seek` (PR #211). ABBA held-seek check passed on `<physical-tv>`; group 3 is closed (`M27.11`, `M27.19`, `M27.4` all done).
* **Files Changed**: docs only in this merge commit (`docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`). Code changes are in `db3691d2f` (see the "In Code" entry above).
* **TV ABBA held-seek check (`2026-12-26`, `B1, F1, F2, B2`, 20 non-clamped 5 s holds, `BV1kMxM6FECM`, `eefc8d385` vs `db3691d2f`; both independent analysts PASS)**:
  * **Seeks & decoder resets** (`n=10` pairs): 1080p `B` med `92 [91, 93]` → `F` med `18 [18, 19]` (`−80.4%`); 4K60 `B` med `92 [92, 93]` → `F` med `19 [18, 19]` (`−79.3%`); paired `F − B` med `−73.0 [−75, −73]` (`0/10/0`, `p=0.0020`).
  * **Hold CPU** (`n=10` pairs): 1080p `171.0 → 156.5 ticks/s` (`−8.5%`), 4K60 `152.7 → 126.8 ticks/s` (`−17.0%`, raw hold ticks `1419.5 → 1081`); paired raw ticks `−141.0 [−468, +39]`, hold ticks/s `−21.56 [−30.34, +1.16]` (`−12.6%`), adjusted hold-only `−118.4 t` — all `9/1`, **`p=0.0215`**, consistent in both block orders (`F1−B1` `−21.52`, `F2−B2` `−21.60`; negative control `cpu_settle_tps` `−0.77/s`, `p=1.00`).
  * **Release-to-picture latency** (`uinput` created + 5.400 s proxy): `B` med `1440.0 [563, 3121]` vs `F` med `1377.5 [515, 2461]` ms (paired `−152.0 ms`, `6/10`, `p=0.7539`); `ls−dr` paired med `−3.0 ms` (`p=1.0000`) — zero extra coalesce lag on release.
  * **Dropped frames**: `0` on all 4K60 holds (`F2`/`B2` drops `+91`/`+24` occurred between holds during normal playback); `0` on `F` 1080p holds (`0–1` on `B`).
  * **Edge cases (`F1`/`F2`, 1080p)**: mid-video 2.5 s hold + Pause (and clamped 3 s edge) flushed final target (`1461696`/`1460666`) and stayed `PAUSED(2)` with no `play()`; HUD hidden and HUD open both flushed final target on release and resumed playing.
  * **Safety (4K60 guarded)**: `hwRender:1, gdec:0`, `DEVICE 3840x2160` (`4,3,3,3`), `0` `CLIENT`/`guard stops`/`launcher reclaim`/`cannot dequeue -19`/errors.
* **Verification**: `./tool/agents_sync.sh --check`, `./tool/privacy_check.sh --worktree`, and `./tool/privacy_check.sh --range origin/main`.
* **Next**: merge PR #211 once checks are green; group 3 is closed.

### [2026-12-26] Milestone M27 (Task `M27.10`): A Vertical 1080P Video Isn't Called 1920P, and a Closing Live Room Leaves the Video Under It Alone — In Code

* **Status**: 🔄 In code 2026-12-26, on `claude/tv-m27-10-vertical-live-owner`. No device was used: `<physical-tv>` (vertical video 画质 label) and `<phone-2>` (live room opened from a link in a video, Back, then play from notification) checks are pending.
* **Files Changed**: `lib/tv/tv_exo_hud_text.dart`, `lib/pages/live_room/view.dart`, `lib/tv/tv_exo_recovery.dart`, `lib/tv/tv_hud_actions.dart`, `lib/tv/tv_hud_exo.dart`, `lib/tv/tv_exo_touch.dart`, `lib/tv/tv_player_hud.dart`, `test/tv_exo_hooks_test.dart`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, and this file.
* **What changed and why**:
  * **Vertical 画质 label**: `TvExoHudText.qualityLabel` now picks the smaller side when `width` is positive (`(w != null && w > 0 && w < h) ? w : h`), so vertical `1080×1920@30` reads `原画 · 1080P30` (and deduplicates `'1080P30'`), ultra-wide `1920×800@24` reads `原画 · 800P24`, landscape `1920×1080@60` stays `1080P60`, and a missing width falls back to `height`.
  * **Closing live room `playOwner` guard**: `lib/pages/live_room/view.dart`'s `dispose()` now clears `PlPlayerController.setPlayCallBack(null)` only when `PlPlayerController.playOwner == _playOwner`, matching line 146. Documented in `docs/tv/ARCHITECTURE.md` §1.2.
  * **Shared page lookups**: exposed `TvExoRecovery.playUrlOf(VideoDetailController)` (replacing private `_playUrlOf` in `tv_exo_recovery.dart` and `tv_hud_actions.dart`, and `_dataOf` in `tv_exo_touch.dart`) and `TvExoRecovery.firstVideoOf(VideoDetailController)` (replacing private `_firstVideoOf` in `tv_hud_exo.dart` and `tv_exo_touch.dart`, and inline `try { ctr.firstVideo } catch` in `tv_exo_recovery.dart`). `TvPlayerHud` keeps its `TvExoRecovery` as `_recovery` (declared on `_TvHudActionTable`), and `_TvHudExo` reuses `_recovery.originHost()` in place of `_originHost`.
* **Verification**: added unit tests in `test/tv_exo_hooks_test.dart` beside the existing `TvExoHudText.qualityLabel` test for vertical, vertical dedup, ultra-wide, null width, and the `live_room/view.dart` `dispose()` `playOwner` guard. Full `/tv-checks` run pending below.
* **Next**: check on `<physical-tv>` (vertical video 画质 label) and `<phone-2>` (live room opened from a link in a video, Back, then play from notification), then mark `M27.10` `✅ Done` and unlock `M20.14` pick 2.

### [2026-12-26] Milestone M27 (Task `M27.10`): Device Checks on `<physical-tv>` and `<phone-2>` — Done

* **Status**: ✅ Done 2026-12-26, on `claude/tv-m27-10-vertical-live-owner` (PR #213). Checked on `<physical-tv>` and `<phone-2>`.
* **Files Changed**: docs only in this commit (`docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`). Code changes are in `79bbd7e4d` (see the "In Code" entry above).
* **Device checks (`2026-12-26`, `79bbd7e4d`)**:
  * **`<physical-tv>`** (`android-arm`, 1 run, 无痕模式 ON, 默认画质 `1080P 60帧`, 线程撕裂者 ON):
    * Vertical video `BV1GB1LzaEQn` (`hwRender:1, gdec:0`, `c2.mtk.avc.decoder`, `firstFrame 1544ms`): `播放信息 · ExoPlayer` showed `分辨率 1080×1920`, `帧率 实测 30.1`.
    * HUD & `⋮` menu label read `画质: 1080P+ · 1080P30` (not `1920P30`).
    * Dialog smoke (`TvExoRecovery` dedup): `选择画质` (5 tiers), `选择音质` (192K/64K/132K), `选择解码格式` (`AVC High 5.1 1080×1920@30`), and `播放信息` all opened cleanly with 0 errors / `MediaCodec::reclaim` / `cannot dequeue buffer -19`.
    * `health.sh quick`: pre `0.10 s`, post `0.11 s` (`media.player: ok`). TV returned to Asleep.
  * **`<phone-2>`** (`android-arm64`, 1 run, 无痕模式 ON, media volume `0`, screen kept Awake):
    * Opened `BV1kMxM6FECM` (`c2.qti.avc.decoder`, `3840x2160@59.94`, `firstFrame 346ms`), then opened online live room `5050` over it (`metadata` switched to live room, `PLAYING(3)`, `1280x720`). (Also tried `7734200`, currently offline; both restored `playOwner` cleanly on Back.)
    * After Back: `media_session` restored the video with `[Rewind, Fast Forward]`; 3 media key events (`KEYCODE_MEDIA_PAUSE`/`PLAY`/`PAUSE`) routed `for=video` cleanly (`m2010 session play` `14574ms` → `pause` `16765ms` → `play` `16765ms`). Note: on `<phone-2>`, `KEYCODE_MEDIA_PAUSE`/`PLAY` acted as toggle in `audio_service`.
    * Dialog smoke after Back: `选择画质` (6 tiers), `选择音质` (192K/64K/132K), `选择解码格式` (AVC/HEVC/AV1), and `播放信息 · ExoPlayer` (`3840×2160`, `实测 59.8`, `c2.qti.avc.decoder`) all worked; 0 `flutter`/`TvExoPlayer`/`TvRipper` exceptions.
* **Verification**: `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh --range origin/main`.
* **Next**: merge PR #213 once checks are green; `M20.14` pick 2 is now unblocked.

### [2026-12-26] Milestone M27 (Task `M27.16`): The Privacy Hook and `AGENTS.md` — Drafted (Awaiting User Merge)

* **Status**: 🔄 Draft PR, on `claude/tv-m27-16-privacy-agents`. Awaiting user review and manual merge (`AGENTS.md`, `DEV_NOTES.md` §7: a harness never merges its own oversight-rule changes). No device was used.
* **Files Changed**: `.claude/hooks/privacy_check.sh` (Antigravity's `.agents/hooks/pre_tool_use.sh` delegates to it too), `AGENTS.md`, `.agents/agents/coordinator/agent.md`, `.claude/agents/coordinator.md` (regenerated by `tool/agents_sync.sh`), `docs/tv/PLAN.md` and this file.
* **Part 1 — Privacy hook (`.claude/hooks/privacy_check.sh`)**:
  * Narrowed `gh api` matching so read-only queries (default `GET`, or explicit `GET`/`HEAD` case-insensitively with no field/body/input flag) are no longer treated as posts, while any write `gh api` (`-X`/`--method` other than `GET`/`HEAD`, including attached/combined forms like `-XDELETE` and `-iXPOST`, or any `-f`/`-F`/`--raw-field`/`--field`/`--input` flag, failing closed on missing values or unparseable quotes) still enters `mode=post`. Command substitutions (`$(...)` and backticks) inside double quotes are inspected as sub-segments. All other `gh pr|issue|release` post commands (`create|edit|comment|review|merge`) are unchanged.
  * Updated the `cd <dir>` target extractor `sed` pattern so `cd <dir>;` strips the local directory from `msg_text` just like `cd <dir> &&`.
* **Part 2 — Coordinator protocol (`AGENTS.md` → `.agents/agents/coordinator/agent.md`)**:
  * Moved "2. Delegation" and "3. Checkpoint / Switch Provider" out of `AGENTS.md` into `.agents/agents/coordinator/agent.md` with zero rules lost (90% 5-hour estimate rule, 95% weekly limit, `TASKS.md`-first same-batch checkpoint order, Antigravity `SessionStart`/`Stop` hooks, parallel PR rebase rules, `gh pr checks <n> --watch`, persistent device worktree, and `MEMORY.md` promotion).
  * Added `.agents/agents/coordinator/agent.md` to "1. Session Boot" in `AGENTS.md` (so Antigravity and Codex read it when coordinating) and left a concise pointer replacing sections 2 and 3. Kept `AGENTS.md`'s "Rules" and "The User's Standing Rules" intact.
  * Regenerated `.claude/agents/coordinator.md` with `./tool/agents_sync.sh`.
* **Verification**:
  * `bash -n .claude/hooks/privacy_check.sh` passed.
  * Local hook test matrix (temporary Python script in `/tmp`, deleted after running): 34 block cases (exit 2: `git commit`, all `gh pr|issue|release` post subcommands, write `gh api` variants including `-X POST`, `--method PATCH`, `-XDELETE`, `--method=put`, `-X GET` with `-f`, `-f`/`-fbody=`/`--raw-field`/`-F`/`--field`/`--input`, `--input` file content, `-iXPOST`, `-X GET -X POST`, chained write, `$(...)` command substitution, missing `-X`/`--method`, unclosed quote, `cd <dir>; gh pr comment`, `cd <dir>; gh api -X POST`) and 16 pass cases (exit 0: `cd &&`/`cd ;` read-only `gh api`, `GET`/`get`/`HEAD`/`head`/`-iXGET`, `--jq` containing `-f`, `--jq` with `$(date)`, `-H` containing `POST`, `cd ; gh pr merge` clean, `cd ; gh api -X POST` clean, quoted `echo`), 0 failures.
  * `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh --worktree` passed.
  * Dart/Kotlin build and tests skipped (no Dart or Kotlin changes).
* **Next**: the user reviews and merges this PR manually.

### [2026-12-28] Milestone M27 (Task `M27.13`): Player Starts, Seeks and Exit, Measured First, and `R33` — Done

* **Status**: ✅ Done 2026-12-28, on `claude/tv-m27-13-measure-r33` (PR `#223`). Measured on `<physical-tv>` (`561205fe2`), audited independently by two analysts. Temporary `TV_EXO_DECODE_ONLY` plumbing and `m2713` instrumentation removed before merge.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/tv/TvBridge.kt`, `android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoEngine.kt`, `android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoRules.kt`, `android/app/src/test/kotlin/com/example/piliplus/tv/exo/TvExoRulesTest.kt`, `lib/tv/tv_exo_live_source.dart`, `lib/tv/tv_exo_qualities.dart`, `lib/tv/tv_hud_exo.dart`, `test/tv_exo_hooks_test.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, and `docs/tv/REVIEW.md`.
* **`<physical-tv>` measurements (`561205fe2`)**:
  * **Item 1 (`experimentalSetEnableMediaCodecBufferDecodeOnlyFlag`) — dropped**: 0 wrong first frames (`ptsErr` 0–15 ms at 1080P60, 0–33 ms at 4K DV), 0 errors/re-inits, `skipped` 68.0→0 / 75.5→0 (suppressed in `MediaCodec`). Unadjusted 1080P60 (`n=23/23`, `seekToPic>0`): `resetToPic` 770.0→906.0 ms (+17.7%, MWU `p=0.85`), `seekToPic` 796.0→935.0 ms (+17.5%; HIT +87.0 ms, MISS +118.5 ms). Unadjusted 4K DV (`n=22/24`): `resetToPic` 1603.5→1339.0 ms (−16.5%, `p=0.099`), `seekToPic` 1668.5→1395.5 ms (−16.4%, `p=0.086`) — confounded by 5.0 s GOP phase + 2 `off` network stalls (3589/3475 ms). Controlling for GOP phase & direction: pooled OLS (`n=41`, excl. 2 spikes) `isOn` +32.1 ms (SE 42.9, `t=+0.75`); HIT-only `gopOff` residual median +70.2 ms (10+/2−, sign `p=0.039`; excl. #21 +43.4 ms, `p=0.039`). `on-4kdv` also showed cumulative `dropped=21, skipped=10` during playback (vs `off-4kdv` 0).
  * **Item 2 (`onTv` codec queries) — kept sequential**: cold (`n=2`) 77 ms (`off`, `audio=52`, `supports=21`, `hdr=2`) and 103 ms (`on`, `audio=82`, `supports=19`, `hdr=0`); warm (`n=12`) `totalMs` 11–62 ms, median 22.5 ms (`displayHdrMs=0` on every warm open).
  * **Item 3 (`release()` / `exitApp` / `restartApp`) — permanent logging kept, 500 ms default kept**: active-player `released in` (`n=14`): 1080P60 (`n=6`) 36–62 ms (med 51.0 ms), 4K DV (`n=6` off, `n=1` on) 33–47 ms (med 44.5 ms off, 36 ms on), live (`n=1`) 48 ms; overall 33–62 ms (med 47.0 ms), 0 timeouts. `restartApp releaseAll in 0ms` (pid changed cleanly) and `exitApp releaseAll in 1ms`, both triggered idle (no active player).
  * **Safety & smoke checks**: 0 guard stops (`off-4kdv`, `on-4kdv`, `on-live7734200`), all decoder starts `hwRender:1, gdec:0`, 4K DV `DEVICE` `0x10860000`, `health.sh quick` ok (0.15 s), 0 FATAL/ANR/app crashes, 0 launcher `MediaCodec::reclaim` (1 launcher `AdVideoPlayerImpl` timeout with 0.78 s of `-19` before app open). `R33c` `选择音质` opened cleanly (0 `audioSupport` errors). `R33b` (`7734200` offline) live room `26815357` played cleanly via HLS fMP4 AVC `1280x720` (`firstFrame 2058ms`, `DEVICE`). Note: clean `origin/main` reinstall on `<physical-tv>` follows merge (`DEVICES.md` §9).
* **What stayed in code**:
  * **Permanent release/exit logging**: `TvExoEngine.release()` attaches a temporary `ERROR_CODE_TIMEOUT` listener and logs `TvExoRules.releaseLogLine(dtMs, timedOut)` (`released in <dt>ms` at info, or `release timed out after <dt>ms` at warn when `timedOut || dt >= 500`); `TvBridge.kt` logs `exitApp releaseAll in <dt>ms` and `restartApp releaseAll in <dt>ms`. Media3's 500 ms default timeout is unchanged.
  * **`R33` closed**: `R33a` left as-is in `TvExoCodecProbe.kt` (Bilibili omits PQ/HLG transfer metadata; guessing PQ risks rejecting HLG `125` streams on `Main10`-only decoders). `R33b` (`lib/tv/tv_exo_live_source.dart`) falls back from FLV HEVC to playable AVC when no HLS fMP4 HEVC exists (preferring same quality; preferring HLS fMP4 AVC when `preferLiveAccel && liveAccelActive`), keeping fail-closed when none exist. `R33c` removes `_displayHdr` static caching in `lib/tv/tv_exo_qualities.dart` and calls `audioSupport(..., fresh: true)` in `lib/tv/tv_hud_exo.dart`.
* **Verification**: `./tool/tv_patch.sh status`, `./tool/agents_sync.sh --check`, `./tool/privacy_check.sh --range origin/main`, `flutter analyze --no-pub --no-fatal-infos lib test`, full CI Dart test suite, and Kotlin `:app:testDebugUnitTest` (JDK 25).
* **Next**: merge PR `#223` and reinstall clean `origin/main` on `<physical-tv>` (`DEVICES.md` §9), then continue group 4 (`M27.15`, `M27.14`).

### [2026-12-28] Milestone M27 (Task `M27.15`): The Longest Files Split — Done

* **Status**: ✅ Done 2026-12-28, on `claude/tv-m27-15-split-tests`. No device was used (`Device check: none`).
* **Files Changed**:
  * Split `test/tv_exo_player_test.dart` (`6288` → `1440` lines) into `test/tv_exo_test_harness.dart` (`173`), `test/tv_exo_player_test.dart` (`1440`), `test/tv_exo_recovery_test.dart` (`2586`), `test/tv_exo_view_test.dart` (`1511`), and `test/tv_exo_media_test.dart` (`667`).
  * Split `test/tv_player_hud_test.dart` (`7963` → `2325` lines) into `test/tv_hud_test_harness.dart` (`1309`), `test/tv_player_hud_test.dart` (`2325`), `test/tv_hud_layout_test.dart` (`2882`), `test/tv_hud_live_test.dart` (`651`), and `test/tv_hud_exo_test.dart` (`952`).
  * Fixed the async delete flake in `test/tv_exo_shot_test.dart` (`521` → `519` lines) by replacing two `await pumpEventQueue(); expect(...existsSync(), isFalse);` checks with `await expectGone(...)`.
  * Updated `docs/tv/PLAN.md` and `docs/tv/PROGRESS.md`.
* **What changed and why**:
  * Moved every `test/tv_exo_player_test.dart` group (`26` total, `182` `test()` calls) and every `test/tv_player_hud_test.dart` group (`19` total, `168` `test()` calls) verbatim by topic, leaving `test/tv_navigation_test.dart` whole and keeping `setUp`/`tearDown` isolation identical via `setUpExoTestEnvironment` and `setUpHudTestEnvironment`.
  * Shared fakes, helpers, and constants live in non-`*_test.dart` harnesses (`tv_exo_test_harness.dart`, `tv_hud_test_harness.dart`) with unused imports removed from each file and leading underscores dropped only on exported shared symbols (`_Bridge` → `ExoBridge`, `_gen` → `gen`, etc.).
  * Checked `lib/`, `test/`, `tool/`, and `.github/` for imports or source-file checks referencing `tv_exo_player_test.dart` or `tv_player_hud_test.dart`; none needed changing (only doc comments mention them).
  * In `test/tv_exo_shot_test.dart`, replaced the two bare `existsSync()` assertions after `pumpEventQueue()` in the HDR JPEG save test with the existing `expectGone` helper; no other bare `existsSync()` remained.
* **Verification**: `./tool/tv_patch.sh status` (`39/39` applied), `./tool/agents_sync.sh --check`, `./tool/privacy_check.sh --worktree`, `flutter analyze --no-pub --no-fatal-infos lib test` (`0` errors, `0` warnings, `66` infos — upstream's `65` plus the verbatim `overridden_fields` info in `test/tv_exo_view_test.dart`), and the exact CI Dart test command (`888` passed before, `888` passed after; `0` failed). Kotlin tests not run (no Kotlin/Gradle changes).
* **Next**: continue group 4 with `M27.14` once no other branch is open.

### [2026-12-28] Milestone M27 (Task `M27.14`): Each Milestone's Log in Its Own File — Done
* **Status**: ✅ Done 2026-12-28, on `claude/tv-m27-14-split-progress` (PR `#225`, docs only; `AGENTS.md` rule 5 approved by the user; Milestone `M27` closed `2026-12-28` at `21/22` done + `M27.17` piggyback-only; rebased onto `origin/main` `e79ba15b8`). Device check: none.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/INDEX.md`, new `docs/tv/progress/{M20,M21,M22,M27,M28,GENERAL}.md`, new `docs/tv/archive/{PLAN_M18,PLAN_M24,PLAN_M26,PROGRESS_PHASE5_MATRIX,PROGRESS_M18,PROGRESS_M24,PROGRESS_M26}.md`, updated `docs/tv/archive/PROGRESS_{M23,M25}.md`, `AGENTS.md`, `.agents/skills/tv-task/SKILL.md`, `.agents/agents/{coordinator,tv-worker}/agent.md`, `.claude/agents/{coordinator,tv-worker}.md` (via `./tool/agents_sync.sh`).
* **What changed and why**:
  * Archived closed milestone plans (`M18`, `M24`, `M26`) out of `docs/tv/PLAN.md` into `docs/tv/archive/PLAN_M{18,24,26}.md`, trimmed verbose `M20.1`–`M20.9` results into concise summaries pointing to `docs/tv/progress/M20.md` and `archive/M20_PHONE_STUDY.md`, and shrunk `docs/tv/PLAN.md` from `440,501` B to `312,362` B.
  * Archived Phase 5's status matrix (`M11`–`M19`) to `docs/tv/archive/PROGRESS_PHASE5_MATRIX.md`, moved closed Phase 6 milestone rows (`M23`–`M26`) into their respective `archive/PROGRESS_M*.md` files, moved `M18`/`M24`/`M26` dated entries to `archive/PROGRESS_M{18,24,26}.md`, split the 130 open dated entries verbatim into `docs/tv/progress/{M20,M21,M22,M27,M28,GENERAL}.md`, and turned `docs/tv/PROGRESS.md` into a compact open-milestone index (`713,581` B → `28,508` B).
  * Fixed stale `M27.16` status (`🔄 Draft PR` → `✅ Done 2026-12-27`, PR `#210`, merged by the user at `bcfb1e2f4`; drafted `2026-12-26`) in both `PLAN.md` and `PROGRESS.md`, updating `M27` to `21 of 22 done` (`M27.14` `✅ Done 2026-12-28`, `M27.17` piggyback-only) and closing Milestone `M27` at the user's request (`2026-12-28`).
  * Promoted two `M27`-era notes into live docs: Flutter `3.50.3` `_updateSemanticsNodeGeometry` / `flushSemantics` (`flutter/flutter#195316`) in `docs/tv/DEVICES.md` §1, and `.gitattributes`' leading-slash `merge=ours` fix (`c719d0f71`, `2026-12-23`) in `docs/tv/DEV_NOTES.md` §4.
  * Updated `AGENTS.md` rule 5 (and "The plan and the log"), `PLAN.md` Execution Rules pointer, `INDEX.md`, `tv-task` skill, and coordinator/worker agent files so new entries go in `docs/tv/progress/M<n>.md` (or `GENERAL.md`) while status rows stay in `PROGRESS.md`.
* **Verification**:
  * Multiset check of `### [` dated log headings across `PROGRESS.md` + `progress/*.md` + `archive/PROGRESS_M{18,24,26}.md` matches the pre-split baseline (`198`) plus exactly `1` (this `M27.14` entry) = `199`, with zero lost and zero duplicated headings.
  * `grep -rn` finds every task ID across `docs/tv/` (`M18.1`–`M18.7`, `M20.1`–`M20.21`, `M24.1`–`M24.3`, `M26.1`–`M26.2`, `M27.1`–`M27.22`, `M28.1`–`M28.9`).
  * `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh --range origin/main` run after all doc edits.
* **Next**: merge PR `#225` (docs-only checks green). Milestone `M27` is closed (`21/22` done + `M27.17` piggyback-only); `PLAN.md` keeps `M27`'s section live for "Order of the open work".
