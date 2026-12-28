# PiliPlus-LemonTeaV: TV Porting & Optimization Progress Log

This document tracks the task-by-task execution progress of [`docs/tv/PLAN.md`](./PLAN.md). Every completed task updates this file and is committed atomically.

> **Privacy & Sanitization Rule**: Never record LAN IP addresses/ports, local filesystem absolute paths, file-scheme URLs, local usernames, or device serials in this log or commit messages. Use relative paths and generic placeholders (`<vm-tv>`, `<physical-tv>`).

---

## Task Status Matrix

* Phases 1–4 (M0–M10), with their task logs, the metrics summary and the device log (done): [archive/PROGRESS_M1-M10.md](./archive/PROGRESS_M1-M10.md)

### Phase 5: Playback Stability, CI Checks, Focus Engine & Player HUD (Milestones M11–M19) — Done

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M11: TV Checks in CI** | Epic M11.1 | `M11.1` | TV Checks Workflow (`tv-checks.yml`: Patches, TV Analyze, TV Tests) | ✅ Done | `.github/workflows/tv-checks.yml` (`169a7434a`, `5b1168331`) |
| **M11: TV Checks in CI** | Epic M11.1 | `M11.2` | Release Gate in `tv-sync-build.yml` | ✅ Done | `.github/workflows/tv-sync-build.yml` (`169a7434a`) |
| **M11: TV Checks in CI** | Epic M11.1 | `M11.3` | Verification (a Failing Test Blocks Merge and Release) & Docs | ✅ Done (ruleset on `main` active 2026-12-17) | `docs/tv/*` (`4e4284b05`, `64c0b6983`); ruleset on `main` (active 2026-12-17) |
| **M12: Playback Freeze on the Physical TV** | Epic M12.1 | `M12.1` | Device Profile (Model, SoC, RAM, Android, Decoder Capabilities) | ✅ Done | `<physical-tv>`, `tool/tv_codecs.sh` |
| **M12: Playback Freeze on the Physical TV** | Epic M12.1 | `M12.2` | Reproduction Matrix (Quality × Codec × Hardware Decoding × Thread Ripper; Upstream APK) | ✅ Done (two device sessions; thread ripper and software decoding not run, see the session 2 entry) | `<physical-tv>` |
| **M12: Playback Freeze on the Physical TV** | Epic M12.2 | `M12.3` | Root Cause & Fix Decision (Discussion Gate) | ✅ Decided: option A now, option G in M16, option F in M17 | `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/M12_CRASH_DEBUG.md` |
| **M12: Playback Freeze on the Physical TV** | Epic M12.2 | `M12.4` | Fix & Regression Tests | ✅ Done | `lib/tv/tv_platform.dart`, `test/tv_navigation_test.dart` (`25d0fa1e0`, `6004fa425`), `README.md`, `README.en.md` (`ed9bfea4d`) |
| **M12: Playback Freeze on the Physical TV** | Epic M12.3 | `M12.5` | Device Verification & Docs | ✅ Done (on `v2.1.6.2-fork.5870`) | `<physical-tv>`, `<vm-tv>`, `docs/tv/*` |
| **M16: 4K on the Video Plane** | Epic M16.1 | `M16.1` | Spike (Go/No-Go) | ✅ Done (go) | `-Pdev` build, `<physical-tv>`, `docs/tv/PLAN.md` (`b2c806ab1`) |
| **M16: 4K on the Video Plane** | Epic M16.2 | `M16.2` | Setting, `SurfaceView`, Hooks & Tests | ✅ Done | `lib/tv/tv_video_plane.dart`, `TvVideoPlane.kt`, `test/tv_video_plane_test.dart` (`04c52812b`) |
| **M16: 4K on the Video Plane** | Epic M16.2 | `M16.3` | Device Pass & Docs | ✅ Done (the media service hang stays an open risk) | `<physical-tv>`, `docs/tv/*` (`0744f0078`, `549916e58`) |
| **M16: 4K on the Video Plane** | Epic M16.3 | `M16.4` | Split Into the PiliPlus TVP Variant | ✅ Done on `variant/4k-passthrough` (the first CI build passed; that APK isn't checked on the TV yet) | `docs/tv/4K_VARIANT.md`, `docs/tv/PLAYBACK_PARAMETERS.md`, `.github/workflows/tv-variant-build.yml` (`c5097d7e1`, `fa35edb2f`) |
| **M13: Focus Engine** | Epic M13.0 | `M13.0` | Baseline on the TV (Step Time, Frame Times) & Focus-Bug Inventory | ✅ Done (released in `v2.1.6.2-fork.5889`; the inventory stays open for more bugs) | `<vm-tv>`, `<physical-tv>`, `docs/tv/M13_BASELINE.md`, `tool/tv_m13/` |
| **M13: Focus Engine** | Epic M13.0 | `M13.0a` | Fix Bug 1: Scroll Every List Level | ✅ Done | `lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart`, `<vm-tv>` |
| **M13: Focus Engine** | Epic M13.0 | `M13.0b` | Fix Bug 5: Reveal Cut-Off Cards in Rows | ✅ Done | `lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart`, `<vm-tv>` |
| **M13: Focus Engine** | Epic M13.1 | `M13.1` | Adapters for Upstream-Specific Knowledge (No Behavior Change) | ✅ Done | `lib/tv/adapters/`, `lib/tv/tv_navigation.dart`, `lib/tv/tv_focus_layers.dart`, `tool/tv_m13/logging.patch` |
| **M13: Focus Engine** | Epic M13.1 | `M13.1a` | Tests for What the Adapters Carry | ✅ Done | `test/tv_navigation_test.dart` |
| **M13: Focus Engine** | Epic M13.1 | `M13.2` | One Event-Driven Reconcile Loop; Inline Sheets on the Layer Stack | ✅ Done | `lib/tv/tv_navigation.dart`, `lib/tv/tv_focus_layers.dart`, `lib/tv/adapters/tv_sheet_adapter.dart`, `lib/tv/adapters/tv_focus_adapter.dart`, `tool/tv_m13/logging.patch` |
| **M13: Focus Engine** | Epic M13.2 | `M13.3` | Recorded D-Pad Paths for Key Screens | ✅ Done (13 known failures, for bugs 2–4 and 6–10, until M13.4) | `test/tv_paths_test.dart`, `test/tv_path_harness.dart`, `test/tv_player_hud_test.dart`, `.github/workflows/tv-checks.yml`, `docs/tv/M13_BASELINE.md` |
| **M13: Focus Engine** | Epic M13.2 | `M13.4` | Scoring Function & Column Memory Behind a Flag | ✅ Done (bugs 2–4 and 6–10 fixed under the flag; `decide` p90 on `<physical-tv>` 4.28 ms on home, 2.95 ms in settings, a little slower than the rule chain and inside the 6 ms limit) | `lib/tv/tv_focus_scorer.dart`, `lib/tv/tv_navigation.dart`, `test/tv_paths_test.dart`, `test/tv_path_harness.dart`, `.github/workflows/tv-checks.yml` |
| **M13: Focus Engine** | Epic M13.3 | `M13.5` | Switch, with the Old Rules Behind a Hidden Switch for One Release | ✅ Done (the scorer is the default; its extra cost is gone on settings and on like-for-like home steps on `<physical-tv>`; the bench meets four of six budget limits and misses `decide` on comments, for `M13.5a`) | `lib/tv/tv_focus_scorer.dart`, `lib/tv/tv_navigation.dart`, `lib/tv/tv_platform.dart`, `test/tv_paths_test.dart`, `test/tv_navigation_test.dart`, `.github/workflows/tv-checks.yml`, `docs/tv/*` |
| **M13: Focus Engine** | Epic M13.3 | `M13.5a` | Make the Shared Candidate Walk Cheaper on the Comments List | ✅ Done (closed after one attempt by the user's decision; memoizing render-object work was 20 % slower on `<physical-tv>` and was reverted; `decide` on comments still misses the budget) | `lib/tv/tv_navigation.dart`, `<physical-tv>` |
| **M13: Focus Engine** | Epic M13.3 | `M13.6` | Remove the Old Rules | ✅ Done (rule chain, hidden switch and CI's second run removed; every remaining decision unchanged; 153 TV tests pass; released in `v2.2.0.2-fork.5962`) | `lib/tv/tv_navigation.dart`, `lib/tv/tv_focus_scorer.dart`, `lib/tv/tv_platform.dart`, `test/tv_*.dart`, `.github/workflows/tv-checks.yml` |
| **M14: Player HUD, Video** | Epic M14.1 | `M14.1` | Button List (Discussion Gate) | ✅ Done (approach 1; the editor's layout is agreed separately, before `M14.3`) | `docs/tv/PLAN.md` |
| **M14: Player HUD, Video** | Epic M14.2 | `M14.2` | Actions & Upstream's Panels | ✅ Done (merging the pull request publishes a release) | `lib/tv/tv_hud_actions.dart`, `lib/tv/tv_player_hud.dart`, `lib/tv/tv_platform.dart`, `test/tv_player_hud_test.dart` (`1c9cf8f12`) |
| **M14: Player HUD, Video** | Epic M14.2 | `M14.3` | Layout, Editable Groups & Editor | ✅ Done (the editor's design agreed 2026-11-07; released in `v2.2.0.2-fork.5998`; the changes after the first device try land by their own pull request, and merging it publishes a release) | `lib/tv/tv_player_hud.dart`, `lib/tv/tv_hud_actions.dart`, `lib/tv/tv_hud_groups.dart`, `lib/tv/tv_hud_menu.dart`, `test/tv_player_hud_test.dart` |
| **M14: Player HUD, Video** | Epic M14.3 | `M14.4` | Tests, Device Pass & Docs | ✅ Done (M14 closed 2026-11-07; merging the pull request publishes a release) | `test/tv_player_hud_test.dart`, `lib/tv/tv_player_hud.dart`, `<vm-tv>`, `<physical-tv>`, `docs/tv/*` |
| **M15: Player HUD, Live** | Epic M15.1 | `M15.1` | Button List & Tasks (Discussion Gate) | ✅ Done (agreed 2026-11-08) | `docs/tv/PLAN.md` |
| **M15: Player HUD, Live** | Epic M15.2 | `M15.2` | Close a SuperChat | ✅ Done (the user's try on `<physical-tv>` 2026-11-08; merged) | `lib/tv/tv_player_hud.dart`, `LiveRoomController.fsSC`, `test/tv_player_hud_test.dart` |
| **M15: Player HUD, Live** | Epic M15.2 | `M15.3` | Live Entries & Groups | ✅ Done (merged) | `lib/tv/tv_hud_actions.dart`, `lib/tv/tv_hud_groups.dart`, `lib/tv/tv_hud_menu.dart`, `lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart` |
| **M15: Player HUD, Live** | Epic M15.3 | `M15.4` | Tests, Device Pass & Docs | ✅ Done (M15 closed 2026-11-08; merging the pull request publishes a release) | `test/tv_player_hud_test.dart`, `<vm-tv>`, `<physical-tv>`, `docs/tv/*` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.1 | `M17.1` | Study: the PiliPlus Media3 Forks as They Are Now | ✅ Done (2026-11-12) | `docs/tv/M17_MEDIA3_STUDY.md` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.1 | `M17.2` | Study: Media3 Outside PiliPlus | ✅ Done (2026-11-12) | `docs/tv/M17_MEDIA3_STUDY.md` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.1 | `M17.3` | Study: This App's Player Seam and the Containment Design | ✅ Done (2026-11-13) | `docs/tv/M17_MEDIA3_STUDY.md`; a compile-only skeleton, not committed |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.2 | `M17.4` | Spike A: SDR and 4K on the Video Plane (Go/No-Go) | ✅ Done (2026-11-14; go) | Uncommitted `-Pdev` build, `<vm-tv>`, `<physical-tv>` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.2 | `M17.5` | Spike B: HDR, Dolby Vision and Audio | ✅ Done (2026-11-14) | The same uncommitted `-Pdev` build, `<physical-tv>` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.2 | `M17.5a` | The Thread Ripper on the TV's CPU (Device Session) | ✅ Done (2026-11-15) | The same uncommitted `-Pdev` build, `<physical-tv>` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.2 | `M17.6` | Decision Gate (Discussion) | ✅ Done (2026-11-15; go: ExoPlayer for every video and live room on TV, no setting, lands on `main` after `M17.12`) | `docs/tv/PLAN.md` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.3 | `M17.7` | Kotlin Media3 Bridge (Live Sources, Buffer from the App's Settings, Normalization Processors) | ✅ Done (2026-11-15; FLV with HEVC can't be read, so it plays as HLS fMP4) | `TvExoPlayer.kt`, `TvExoRules.kt`, `TvExoLoadControl.kt`, `TvExoAudio.kt`, `lib/tv/tv_exo_test_page.dart`, `<vm-tv>`, `<physical-tv>` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.3 | `M17.8` | Dart Player and View | ✅ Done (2026-11-16; hooks applied by hand for the runs, committed in `M17.9`) | `lib/tv/tv_exo_player.dart`, `tv_exo_view.dart`, `tv_exo_subtitles.dart`, `tv_exo_live_source.dart`, `TvExoPlayer.kt`, `<vm-tv>`, `<physical-tv>` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.3 | `M17.9` | Hooks, Player Rule, TV Defaults and Fail-Closed Rules (No Setting) | ✅ Done (2026-11-16; `<vm-tv>` and `<physical-tv>`; 音量均衡 as 关闭 / 标准 / 高动态 / 动态压缩 / 自定义; 4K by the decoder's declared ranges) | `lib/plugin/pl_player/controller.dart`, `view/view.dart`, `lib/pages/video/controller.dart`, `lib/pages/live_room/controller.dart`, `lib/pages/setting/models/video_settings.dart`, `play_settings.dart`, `lib/tv/tv_exo_qualities.dart`, `tv_exo_settings.dart`, `tv_exo_player.dart`, `tv_platform.dart`, `TvExoPlayer.kt`, `test/tv_exo_hooks_test.dart`, `<vm-tv>` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.3 | `M17.10` | HUD Capabilities and 播放信息; Why a Quality Can't Play | ✅ Done (2026-11-16; `<vm-tv>` and `<physical-tv>`; 仍要尝试 on after its guarded run: 4K120 HEVC 5.2 and 8K AV1 and HEVC each failed cleanly) | `lib/tv/tv_hud_exo.dart`, `tv_exo_support.dart`, `tv_exo_hud_text.dart`, `tv_hud_actions.dart`, `tv_player_hud.dart`, `tv_exo_qualities.dart`, `tv_exo_player.dart`, `tv_exo_view.dart`, `TvExoPlayer.kt`, `TvExoRules.kt`, `header_control.dart`, `lib/http/video.dart`, `<vm-tv>` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.3 | `M17.11` | Tests and CI | ✅ Done (2026-11-17; 327 TV tests, the hooked upstream files analyzed in CI; JVM tests of the Kotlin's pure parts run locally) | `test/tv_exo_player_test.dart`, `test/tv_player_hud_test.dart`, `.github/workflows/tv-checks.yml`, `android/app/src/test/` |
| **M17: ExoPlayer for HDR and Dolby Vision** | Epic M17.3 | `M17.12` | Device Pass, Soak and Docs; the Variant's Future | ✅ Done 2026-11-19 (device pass done 2026-11-18 on both devices, with a fix for live rooms' start; the long pause recovered (`R40`, `M19.4`: about 2 minutes still); the soak done 2026-11-19 with no hang; the variant retired 2026-11-19; landed on `main` by PR 42) | `<physical-tv>`, `<vm-tv>`, `tool/tv_m17/` (`05d83ba06`, `de6e08f1c`), `a7d52061d`, `bdd34f034`, `docs/tv/*` |
| **M19: After M17: Fixes Before M18** | — | `M19.1` | Non-Wide Video on the TV's 图像比例 自动 | ✅ Done 2026-12-03 (found in `M17.12`; the review's `N4` added 2026-11-23; option A, the user's pick, and `N4` in code 2026-11-29; the TV's line measured and set 2026-11-30; 画面比例 kept in the TV's middle 3/4, and every fit right by the user's eye, 2026-12-03) | `lib/tv/tv_exo_view.dart`, `TvExoPlayer.kt` |
| **M19: After M17: Fixes Before M18** | — | `M19.2` | Live Acceleration (BTR's Live Module) and the Upstream Question | ✅ Done 2026-12-02 (found in `M17.12`; the user chose `bggRGjQaUbCoE/PiliPlus` 2026-11-29 and the switch is in; the live module in code 2026-11-29; on `<physical-tv>` a 1080p 原画 room plays 10 minutes in one open with it, a 1440p one fell out either way while a glitch in the TV's Wi-Fi held it to about 6 Mbit/s; with the Wi-Fi fixed the same day, a 1440p60 room plays 10 minutes in one open with it and without it) | `lib/services/thread_ripper/` or the bridge; the sync workflow |
| **M19: After M17: Fixes Before M18** | — | `M19.3` | Chinese Text Input in Search | ✅ Done 2026-11-30 (reported 2026-11-18; the review's `F1` and `N19` added 2026-11-23; on `<physical-tv>` one Select opens a box's keyboard, and pinyin commits 你好 into the search bar and a 回复 box; the user's own typing with the remote passed 2026-12-03) | `TvBridge.kt`, `lib/tv/tv_platform.dart`, `lib/tv/tv_navigation.dart` |
| **M19: After M17: Fixes Before M18** | — | `M19.4` | A Fresh Link Without the 2-Minute Stall | ✅ Done 2026-12-04 (found in `M17.12`'s long pause; `REVIEW.md` `R40`; in code with tests, a fresh link by the link's `deadline`; the long pause on `<physical-tv>` 2026-11-30 fetched it at once, but the picture stood still 36 s on a slow network, and the direct link couldn't play there; at full speed 2026-12-02 it was ready 6.8 s after Play through the ripper, and the direct link failed when the fresh link named akamai; fixes 1 and 2 in code 2026-12-02, the user's pick; on the TV 2026-12-03 fix 1 and the long pause with the ripper off pass, and with the ripper on the picture froze after Play once; it didn't freeze in 15 short runs; fix 2's hold taken out and fix 1 landed 2026-12-03, the user's pick; for the freeze, decoder logs only, the user's pick 2026-12-04; after a 3 h 40 min pause through the ripper the paused picture came back 10.5 s after the wake, and Play played at once, 2026-12-04; closed by the user 2026-12-04, the black screen after a wake left to `M18.3`) | `lib/tv/tv_exo_player.dart`, `lib/tv/tv_hud_exo.dart`, `lib/tv/tv_player_hud.dart` |
| **M19: After M17: Fixes Before M18** | — | `M19.5` | mpv-Only Settings on TV | ✅ Done 2026-11-30 (reported 2026-11-19; the review's `N12`, `N15` and `N21` added 2026-11-23; checked on `<physical-tv>`) | `lib/pages/setting/models/video_settings.dart`, `play_settings.dart` (播放器设置), the player's settings sheet (`header_control.dart`), `lib/tv/tv_exo_settings.dart`, `lib/tv/tv_hud_actions.dart`, `lib/plugin/pl_player/controller.dart` |
| **M19: After M17: Fixes Before M18** | — | `M19.6` | The Media Service Hang on ExoPlayer | ✅ Done 2026-11-30 (found 2026-11-19; the review's `F6` added 2026-11-23; decoder queries off the main thread, `F6` and the exit lead in code; 解码能力, 退出应用 and 不保留活动 checked on `<physical-tv>`; the reproduction's 5 cycles passed 2026-11-30 with no hang) | `<physical-tv>`, `TvExoPlayer.kt`, `TvBridge.kt`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_view.dart`, `lib/tv/tv_exo_capabilities.dart`, `tool/tv_m17/` |
| **M19: After M17: Fixes Before M18** | — | `M19.7` | Settings Values That Break Playback | ✅ Done 2026-12-04 (from the 2026-11-23 review; checked on `<physical-tv>`; landed by PR 52; 动态压缩 passed by the user's ear 2026-12-04, which the user took as enough) | `TvExoLoadControl.kt`, `TvExoAudio.kt`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_settings.dart`, `lib/tv/tv_hud_exo.dart`; `lib/plugin/pl_player/controller.dart` (a hook) |
| **M19: After M17: Fixes Before M18** | — | `M19.8` | Playback State on ExoPlayer | ✅ Done 2026-11-29 (from the 2026-11-23 review; checked on `<physical-tv>`) | `lib/tv/tv_exo_player.dart`, `TvExoPlayer.kt`, `TvExoRules.kt` |
| **M19: After M17: Fixes Before M18** | — | `M19.9` | The Fresh-Link Path | ✅ Done 2026-11-29 (from the 2026-11-23 review; with `M19.4`; checked on `<physical-tv>`) | `lib/tv/tv_exo_player.dart`; `lib/pages/video/controller.dart` (three hooks) |
| **M19: After M17: Fixes Before M18** | — | `M19.10` | Danmaku and Subtitles Between Position Ticks | ✅ Done 2026-11-28 (from the 2026-11-23 review; first, the user's pick; checked on `<physical-tv>`) | `TvExoPlayer.kt`, `lib/tv/tv_exo_player.dart`; `lib/pages/danmaku/view.dart` (a hook) |
| **M19: After M17: Fixes Before M18** | — | `M19.11` | Player HUD | ✅ Done 2026-11-28 (from the 2026-11-23 review; checked on `<physical-tv>`; landed by PR 51) | `lib/tv/tv_player_hud.dart`, `tv_hud_actions.dart`, `tv_hud_menu.dart`, `tv_hud_exo.dart`; `lib/main.dart` (a hook) |
| **M19: After M17: Fixes Before M18** | — | `M19.12` | Focus Engine and SDK Patches | ✅ Done 2026-11-30 (from the 2026-11-23 review; checked on `<physical-tv>`, the ring after a reflow only partly, as no focused card moved) | `lib/tv/tv_navigation.dart`, `lib/tv/tv_focus_layers.dart`, `lib/scripts/tv_gesture_detector.patch`, both `tv_ink_well.patch` files, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md` |
| **M19: After M17: Fixes Before M18** | — | `M19.13` | Live Rooms and Plain-HTTP Streams | ✅ Done 2026-12-04 (from the 2026-11-23 review; `N2` and `V5` in code with tests; `N2` and `V29` checked on `<physical-tv>` 2026-11-30; `V24` blocked by upstream's 粉丝团 error, and `V5`'s reconnects not seen on the TV; closed by the user 2026-12-04, `V24` left for upstream's fix and `V5` checked in code only) | `lib/tv/tv_hud_actions.dart`, `lib/tv/tv_exo_player.dart`, the WebView's composition on TV, `network_security_config.xml` |
| **M19: After M17: Fixes Before M18** | — | `M19.14` | Quality Checks and Labels | ✅ Done 2026-12-04 (from the 2026-11-23 review; `R39`; in code with tests, with the AAC fallback the user chose for `V10`; `V20` checked on `<physical-tv>` 2026-11-30; `V16` and `V22` checked on `<physical-tv>` 2026-12-04, above 1080p with the user's go-ahead; a stale decoder name after a player's release found and fixed) | `lib/tv/tv_exo_qualities.dart`, `tv_exo_player.dart`, `tv_exo_support.dart`, `TvExoPlayer.kt` |
| **M19: After M17: Fixes Before M18** | — | `M19.15` | CI and Tooling | ✅ Done 2026-11-29 (from the 2026-11-23 review; `R34` partly resolved; CI compiles the app's Kotlin and runs its tests, green on its first run) | `.github/workflows/tv-checks.yml`, `tv-release.yml`, `tv-sync-build.yml`, `tool/tv_patch.sh`, `docs/tv/REVIEW.md`, `CLAUDE.md` |
| **M19: After M17: Fixes Before M18** | — | `M19.16` | Smaller Cleanups and the Review's Leads | ✅ Done 2026-11-30 (from the 2026-11-23 review; each cleanup and lead done, dropped with its reason or moved; `N27` by the user's decision; the FLAC fix and the tail seek checked on `<physical-tv>`) | `lib/tv/*`, `TvBridge.kt`, `TvExoPlayer.kt`, `TvExoAudio.kt`, `lib/utils/connectivity_utils.dart` (one hook) |
| **M18: Playback Performance on ExoPlayer** | Epic M18.1 | `M18.1` | Baseline and What Feels Slow (on the M17 Build) | ✅ Done 2026-12-11 (retargeted to `main` 2026-11-15; after M17 lands and M19, and after M20, the user's order; next since 2026-12-10, when the user moved M21 after M22; started 2026-12-10, the session's runs in the plan; measured on `<physical-tv>` 2026-12-11; the user's concern, the TV's CPU, answered from the runs; the `<phone>` run moved to `M18.2`'s session) | `<physical-tv>`, the M17 build, `tool/tv_m17/`, `tool/tv_m13/` |
| **M18: Playback Performance on ExoPlayer** | Epic M18.1 | `M18.2` | Where the Time Goes, and the Bar (Discussion Gate) | ✅ Done 2026-12-12 (traces, a Dart CPU profile and the Dart-against-JVM benchmark on `<physical-tv>`; the gate, where the ripper lives, the bar, `M18.3` and `M18.4`, is the user's; the ripper moves to Kotlin, the user's choice 2026-12-12; the bar confirmed, `M18.3` only if, `M18.4` dropped, the same day) | `<physical-tv>`, `docs/tv/PLAN.md` |
| **M18: Playback Performance on ExoPlayer** | Epic M18.2 | `M18.3` | Start-Up and Seeking on ExoPlayer | ✅ Done 2026-12-18 (the user's call; starts met `M18.2`'s bar at the median on 2026-12-17; PR #152 `ef9d348e9` Phase 1 ripper start tails and PR #153 `e95076399` Phase 2 seek open-load unblock / paused wake recovery / `health.sh` fix verified on `<physical-tv>` & merged 2026-12-18; `M18.6` next) | `TvExoPlayer.kt`, `TvExoEngine.kt`, `TvExoRules.kt`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_view.dart`, `TvRipper*.kt`, `tool/tv_m17/health.sh` |
| **M18: Playback Performance on ExoPlayer** | Epic M18.2 | `M18.4` | Fewer UI Frames While a Video Plays | ⛔ Dropped 2026-12-12 (`M18.2`'s gate, the user's call) | `lib/tv/*` |
| **M18: Playback Performance on ExoPlayer** | Epic M18.2 | `M18.5` | The Thread Ripper's Load (the Proxy in Its Own Isolate; One Kotlin Service Since 2026-12-12) | ✅ Done 2026-12-13, the user's call, with UI p90 and 4K's D-pad at the line (in Kotlin since 2026-12-12, the user's choice at `M18.2`'s gate; step 1 done in `M17.5a`; M18's main piece since 2026-12-08, the user's yes; the spike measured on `<physical-tv>` 2026-12-09; step 2 decided by the user 2026-12-09, levels unchanged; the build started 2026-12-12: hosts, automatic concurrency, the engine, the loopback server and the Dart side done; the device check measured 2026-12-12: the UI's thread back, the downloads slower than the Dart's; the connections, pieces and queue fixed the same day; the device check again the same day: the bar met on frames, the main thread, rebuffers, 4K60, 4K's start and 1080p, missed narrowly on the ripper's CPU, UI p90 and 4K's D-pad while the buffer fills, and on the pipeline and the start at a resume position; the user chose to tune the fill first, built the same day; the third check: the ripper under 0.3 of a core, UI p90 and 4K's D-pad each under the bar in one of two runs; the user chose to cut the ripper's cost per MiB first (2026-12-13), built the same day; the fourth check: 10–14 % less CPU per MiB on the TV, the bar as in the third; the user closed it 2026-12-13) | `TvRipper*.kt`, `lib/services/thread_ripper/`, `pl_player/controller.dart` (the hooks), `video_settings.dart` (one line) |
| **M18: Playback Performance on ExoPlayer** | Epic M18.2 | `M18.6` | Live Acceleration in the Shared Ripper | ✅ Done 2026-12-21 (PR #158 on `claude/tv-m18-6-live-accel`; Option 1 + Option A; analyst-verified `<physical-tv>` 1080p benchmark & real-app UI check + `<phone-2>` mpv check; >1080p live room check carried to `M18.7`) | `TvRipperLive.kt`, `TvLiveAccel.kt`, `TvRipperProxy.kt`, `TvRipperBridge.kt`, `TvExoEngine.kt`, `TvExoPlayer.kt`, `lib/services/thread_ripper/ripper_{player,settings}.dart`, `lib/tv/tv_exo_live_source.dart`, `lib/pages/live_room/controller.dart`, `lib/plugin/pl_player/controller.dart` |
| **M18: Playback Performance on ExoPlayer** | Epic M18.3 | `M18.7` | Device Pass, Soak and Docs (`M18.6` until 2026-12-08) | ✅ Done 2026-12-23 (the user's call, "Okay close it", two days after `v2.2.1-fork.6453`, the first release with only the Kotlin ripper, so without a soak of several days; the two gaps in the bar accepted by the user, "Keep it closed"; Option A PR #159 merged at `ff2a931dc`, final `<physical-tv>` + `<phone-2>` passes analyst-verified PASS, docs updated 2026-12-21) | `<physical-tv>`, `<phone-2>`, `docs/tv/*`, `main` |

---

### Phase 6: Phones and Tablets, Player Rules, mpv Picture Quality, Docs & Hygiene (Milestones M20–M28) — In Progress

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.1 | `M20.1` | What a Phone Needs, on Paper and on `<phone>` | ✅ Done (2026-12-04) | `docs/tv/M20_PHONE_STUDY.md`, `tool/tv_m20/phone_facts.sh`, `<phone>`, `tool/tv_codecs.sh` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.1 | `M20.2` | Spike on `<phone>` | ✅ Done (2026-12-05; an uncommitted `-Pdev` build; HDR 真彩 and 杜比视界 play in HDR; no window HDR calls, the user's call; pages, 画中画, 后台播放 and split screen work with stale-frame flaws; pinch zoom lags) | `<phone>`, `lib/plugin/pl_player/controller.dart` (uncommitted) |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.1 | `M20.3` | Decision Gate | ✅ Done (2026-12-05; ExoPlayer the default on phones; the rest as proposed; pinch zoom fixed per frame) | `docs/tv/PLAN.md` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.2 | `M20.4` | ExoPlayer by Choice, Not by TV | ✅ Done 2026-12-06 (in code 2026-12-05; 播放器内核, ExoPlayer by default on phones; a phone's fresh link and 降低画质 added 2026-12-06; checked on `<phone-2>` and `<physical-tv>` 2026-12-06) | `lib/tv/tv_exo_*.dart`, `lib/tv/tv_platform.dart`, hooks in `pl_player/controller.dart`, `header_control.dart`, `http/video.dart`, `video_settings.dart` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.2 | `M20.5` | The Video Layer on a Phone's Pages | ✅ Done (2026-12-06, in code; the stale frame covered, the layer let go under a page, the decoder kept on phones; merged with PR #80 after the pass on `<physical-tv>` and `<phone-2>`, checked on `<phone>` 2026-12-08) | `lib/tv/tv_exo_view.dart`, `lib/tv/tv_exo_player.dart`, `TvExoPlayer.kt` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.2 | `M20.6` | HDR on a Phone's Display, and the Words for It | ✅ Done (2026-12-06, in code; 本机 off the TV, the failure screen's taps, ExoPlayer's touch 画质, 解码格式 and 播放信息; the brightness boost studied, the user's call; merged with PR #80, checked on `<phone>` 2026-12-08) | `lib/tv/tv_exo_touch.dart`, `lib/tv/tv_exo_picks.dart`, `lib/tv/tv_exo_view.dart`, `lib/tv/tv_platform.dart`, a hook in `header_control.dart` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.2 | `M20.7` | What ExoPlayer Doesn't Do, on a Phone | ✅ Done (2026-12-06, in code; pinch zoom moves the layer every frame without resizing it, touch 画面比例, 截图's tap, mpv's entries marked; merged with PR #80 after the pass on `<physical-tv>` and `<phone-2>`, checked on `<phone>` 2026-12-08) | `lib/tv/tv_exo_view.dart`, `TvExoPlayer.kt`, `lib/tv/tv_exo_settings.dart`, hooks in `view.dart`, `bottom_control.dart`, `pl_player/controller.dart` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.3 | `M20.8` | Tests, Device Pass and Docs | 🔄 In progress (the cloud parts done 2026-12-06: CI checks every changed upstream file, the docs for phones; a device pass on `<physical-tv>` and `<phone-2>` and the user's pinch zoom passed the same day, with black behind the video; the pass on `<phone>` 2026-12-08, with the picture back at once after Home and the fullscreen 画质 on ExoPlayer's sheet fixed and checked there; the user's use for some days remains; two items of the bar that no pass had run on a phone, a pause past the link's deadline and a refused host recovering, found 2026-12-16 and moved into `M18.7`'s phone run the same day, the user's pick, with `S19`'s tablet dropped; both passed on `<phone-2>` in `M18.7` on 2026-12-21) | `test/tv_exo_*_test.dart`, `.github/workflows/tv-checks.yml`, `<phone>`, `<physical-tv>`, `docs/tv/*` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.4 | `M20.9` | The App's Name and Package | ✅ Done (2026-12-05; the user's pick: keep `PiliPlus TV` and `com.lemontea.piliplus.tv`; nothing renamed) | `android/app/build.gradle.kts`, `string.xml`, the workflows, `tool/tv_m17/`, docs |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.5 | `M20.10` | A Paused Video Jumps Ahead After Another App | ✅ Done 2026-12-24 (PR #185; the position never moved, only the picture did: the next keyframe on `<phone>` and the TV, the next frame on `<phone-2>`. A paused video now comes back at its exact position, its picture a few frames off at most, however often, and Play goes on at once; checked on all three the same day, and the user, told of one frame: "Yes, it's fine"; at 60 fps it's 2 to 4 frames on the TV, measured 2026-12-25; recorded 2026-12-17 from the user's phone use) | `TvExoEngine.kt`, `TvExoRules.kt`, `TvExoSurfaceState.kt`, `TvExoLoadControl.kt`, `lib/tv/tv_exo_player.dart`, `pl_player/view/view.dart` (a line), `<phone>`, `<phone-2>`, `<physical-tv>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.5 | `M20.11` | 音量均衡's 标准 and 高动态, Heard on a Phone | ✅ Done 2026-12-24 (PR #186; they work where the video has loudness data, the user on `<phone-2>`, 2026-12-23: "it is working, it's just some videos don't have loudness info"; on `<phone-2>` the same day 标准 added 3.6 dB, and 高动态 took 6.4 and 4.6 dB off, on videos at −17.6 and −19.4; 播放信息 says when a video has none, and else the gain sent, checked on `<physical-tv>` and `<phone-2>` on 2026-12-24; recorded 2026-12-17 from the user's phone use) | `lib/tv/tv_exo_hud_text.dart`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_touch.dart`, `lib/tv/tv_hud_exo.dart` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.5 | `M20.12` | Seek / Playback Speed Triggers `ERROR_CODE_DECODING_FAILED` | ✅ Done 2026-12-24 (PR #189; at 4K the TV refuses a decoder rate of 89.91 and more, so a higher speed now asks for no more than the decoder declares, and a new decoder is made with the rate; checked on `<physical-tv>` and `<phone-2>` the same day: no speed failure in any case run; it's about the TV, not a phone, the user, 2026-12-23; recorded 2026-12-22) | `TvExoEngine.kt`, `TvExoRules.kt`, `TvExoCodecProbe.kt`, `TvExoDecoderRateTest.kt`, `<physical-tv>`, `<phone-2>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.5 | `M20.13` | Leaving Fullscreen After Pinch Zoom Keeps Inline Player Zoomed/Shifted | ✅ Done 2026-12-23 (PR #175; the user's check on `<phone-2>` passed, all five steps, 画中画 included: "All working correctly"; from `M23.2`, triaged in `M24.1` 2026-12-22) | `lib/tv/tv_player_zoom.dart`, `lib/plugin/pl_player/view/view.dart` (a hook), `test/tv_exo_player_test.dart`, `<phone-2>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.5 | `M20.17` | A 倍速 Pick With 杜比全景声 直通 Is Undone | ✅ Done 2026-12-24 (PR #190; found in `M20.12`'s run the same day: 3 of 3 picks undone by Media3, with a still picture of 6.5 to 9.5 s. On `<physical-tv>` the pick now holds, 1.500x at 1.5x, in stereo while the speed isn't 1x; where nothing decodes the sound it's refused with a reason, which has only run in tests) | `TvExoEngine.kt`, `TvExoAudio.kt`, `<physical-tv>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.5 | `M20.18` | Leaving a 4K Video Can Close Its Page | ✅ Done 2026-12-24 (PR #192; the user: "Fix it next"; found in `M20.12`'s run on the TV: 11 of 31 leaves at 4K closed the page, with the app's Java heap over 3/4 of its limit. The app now asks for Android's large heap, and the buffer's defaults stay as they were. On `<physical-tv>` 35 of 35 leaves at 4K kept the page, 14 of them as full as the ones that closed it before; `<phone-2>` plays as before) | `AndroidManifest.xml`, `TvExoHeapLog.kt`, `TvExoPlayer.kt`, `lib/tv/tv_exo_settings.dart`, `<physical-tv>`, `<phone-2>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.5 | `M20.19` | A Shorter Sound Gap When 杜比全景声 直通 and 倍速 Change Places | ✅ Done 2026-12-24 (PR #194, checked on `<physical-tv>`): about 0.2 s less silence when 1.5x or 2x is picked (0.38 s against 0.57, 0.42 against 0.67; a thin "before" of 3 switches), 0 underruns up to 2x. 3x and the way back to 直通 as before. An ear at the TV is left to the user | `TvExoOutputs.kt`, `TvExoAudio.kt`, `<physical-tv>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.6 | `M20.14` | What the TV's HUD Has and the Phone's Player Lacks | ✅ Done 2026-12-26 (all 5 of 5 picks complete, checked on `<phone-2>`: picks 1, 3, 4 and 5 done 2026-12-24, PR #193; pick 2, the live room's 画质, done 2026-12-26, PR #214; 下个视频 left out; added 2026-12-24, the user's "Add it" of 2026-12-23) | `lib/tv/tv_touch_player.dart`, `tv_exo_touch.dart`, `tv_exo_picks.dart`, hooks in both `header_control.dart`, `live_room/widgets/bottom_control.dart`, `introduction/local/controller.dart` and `pl_player/view/view.dart`, `<phone-2>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.6 | `M20.15` | 截图 in ExoPlayer | ✅ Done 2026-12-27 (PR #200; checked on `<phone-2>` 2026-12-25 and `<phone>` 2026-12-27, 2 analysts agree): SDR `1080P60` matches mpv (`Δ=[-0.022,-0.042,-0.038]`, `PSNR 35.88 dB`, `MAD 1.002`), 4K60 SDR 5/5 shots `dropped = 0`, DV Profile 8 & Profile 5 refused with `杜比视界画面的颜色会截不准…` and `0` files saved, `0` crashes/FATAL/ANRs | `exo/TvExoShot.kt`, `exo/TvExoEngine.kt`, `lib/tv/tv_exo_shot.dart`, `tv_exo_player.dart` and their tests, `<phone-2>`, `<phone>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.6 | `M20.20` | 截图 in HDR 真彩 and 杜比视界 | ✅ Done 2026-12-27 (PR #205; checked on `<phone-2>` 2026-12-25 and `<phone>` 2026-12-27 on `1328f154f`, 2 analysts agree): `Knee(0.75)` + `MOST = 4f` cap (`ratioMax = peak`), HDR `K/R` med `0.9977–0.9985`, `<= 152 nits` `g > 0` `0.60–1.66%`, SDR base lifted `+7.73–9.80%` RGB, 4K60 SDR `dropped=0`, DV P5 refused, `0` crashes/ANRs; HLG and DV P5/P8 remain as follow-up | `exo/TvExoShotHdr.kt`, `exo/TvExoShot.kt`, `exo/TvExoEngine.kt`, `lib/tv/tv_exo_shot.dart`, `tv_exo_player.dart` and their tests, five lines in `pl_player/controller.dart`, `<phone-2>`, `<phone>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.6 | `M20.16` | 动态截图 in MP4 | ✅ Done 2026-12-27 (PR #206; decoupled from `M20.20` onto `origin/main` via `TvClipHdr.Light`; checked on `<phone-2>` 2026-12-25/26 and `<phone>` 2026-12-27, 2 analysts agree; landscape dialog clipping fixed at `height < 500`, widget test at `880×400`) | `tv/clip/TvClip*.kt`, `TvBridge.kt`, `TvExoEngine.kt`, `TvExoPlayer.kt`, `lib/tv/tv_clip*.dart`, `tv_exo_player.dart`, `pl_player/view/view.dart`, `test/tv_clip_test.dart`, `test/fixtures/clip_*.m4s`, `<phone-2>`, `<phone>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.6 | `M20.21` | 动态照片 (Motion Photo) in 动态截图 | ✅ Done 2026-12-28 (PR #222; checked on `<phone>` on `063b70b96`, 2 analysts agree; `<phone-2>` unplugged/not run): SDR/HDR `MVIMG_*.jpg` byte-exact Motion Photo v2, `ffprobe`/`ffmpeg` `rc=0`, 4/4 MIUI Gallery & Google Photos decoded video + audio, cover vs `f0` PSNR `47.78 dB` (HDR plain SDR cover `-16.1%` vs `#205` `Knee(0.75)`), DV5 landscape dialog clean, `0` crashes/ANRs | `tv/clip/TvClipMotion.kt`, `TvClipJob.kt`, `TvClipKit.kt`, `TvClipBridge.kt`, `lib/tv/tv_clip*.dart`, `test/tv_clip_test.dart`, `TvClipMotionTest.kt`, `<phone>` (`<phone-2>` unplugged) |
| **M21: Player Rules** | — | `M21.1` | Where Upstream Assumes One Player | ✅ Done 2026-12-06, on paper ([`M21_PLAYER_STUDY.md`](./M21_PLAYER_STUDY.md)) | `docs/tv/M21_PLAYER_STUDY.md`, `docs/tv/PLAN.md` |
| **M21: Player Rules** | — | `M21.2` | Decision Gate | ⏳ Planned (M21 moved after M22 by the user, 2026-12-10; seven questions in the study's §9 and the heap's; question 4 and the heap decided 2026-12-10, built as `M21.6` and `M21.7`; the rest, with rules the user sets, in `PLAN.md`'s notes; the stable player has the user's yes since 2026-12-08, to confirm here) | `docs/tv/PLAN.md` |
| **M21: Player Rules** | — | `M21.3` | The Swap | 🔄 In progress (`TvExoPlayer.kt` split by concern, with no change in behaviour, done 2026-12-09 with its device check on `<physical-tv>` and `<phone-2>`; the swap only after `M21.2`) | `lib/tv/`, `pl_player/controller.dart` (a hook), `TvExoPlayer.kt` and the new `TvExoEngine.kt`, `TvExoSurfaceHost.kt`, `TvExoCodecProbe.kt` |
| **M21: Player Rules** | — | `M21.4` | Presets, Try Once and the Quality List | ⏳ Planned (only after `M21.2`) | `lib/tv/`, `lib/tv/tv_exo_qualities.dart`, `video_settings.dart`, `header_control.dart` |
| **M21: Player Rules** | — | `M21.5` | Device Pass, M22's Preset on the TV, and Docs | ⏳ Planned (the TV's preset from `M22.4` since 2026-12-10) | `<physical-tv>`, `<phone>`, `docs/tv/*` |
| **M21: Player Rules** | — | `M21.6` | 仍要尝试 for Every Refused Stream | ✅ Done 2026-12-10, in code (ahead of M21's place, the user's ask) | `TvExoRules.kt`, `lib/tv/tv_exo_support.dart`, `lib/tv/tv_exo_picks.dart` |
| **M21: Player Rules** | — | `M21.7` | ExoPlayer's Buffer Defaults From the Heap | ✅ Done 2026-12-10, in code (ahead of M21's place, the user's ask) | `lib/tv/tv_exo_settings.dart`, `lib/tv/tv_platform.dart` |
| **M22: mpv Picture Quality** | — | `M22.1` | The Render Size, and What libmpv Has | ✅ Done 2026-12-26 (`gpu-next` enabled, no LittleCMS 2 / scripting; `S25` confirmed `setSize` throws `UnsupportedError`, so `M22.3` needs a `media_kit` patch; baseline & screen-size spike measured on `<phone-2>` SM8750, optional `<phone>` sanity run later) | `<phone-2>` (SM8750), `libmpv.so`, `media_kit`, uncommitted spike (reverted) |
| **M22: mpv Picture Quality** | — | `M22.2` | The User's Research and the Presets (Discussion Gate) | ⏳ Planned (the user's research and decisions) | `docs/tv/PLAN.md` |
| **M22: mpv Picture Quality** | — | `M22.3` | Build | ⏳ Planned (only after `M22.2`) | `lib/scripts/` (a media_kit patch), `pl_player/controller.dart`, `assets/shaders/`, `video_settings.dart` |
| **M22: mpv Picture Quality** | — | `M22.4` | Docs | ⏳ Planned (the TV's preset moved into `M21.5` on 2026-12-10) | `docs/tv/*` |
| **M23: Dead Links Answered at Once, and the Impeller Check** | — | `M23.1` | A Dead Link Answered at Once | ✅ Done 2026-12-09 (in code with tests; on `<physical-tv>` a dead link through the ripper stops the picture 6–7 s when the buffer runs out, from about 2 min 10 s; on `<phone-2>` 5.7 s under ExoPlayer, and under mpv the picture freezes for good, as upstream leaves it) | `lib/services/thread_ripper/range_proxy.dart`, `test/thread_ripper*_test.dart`, `<physical-tv>` |
| **M23: Dead Links Answered at Once, and the Impeller Check** | — | `M23.2` | The App Under Impeller (Spike and Decision Gate) | ✅ Done 2026-12-09 (Impeller on Vulkan on `<physical-tv>`, `<phone-2>` and `<phone>`, nothing broken; HDR 真彩 and 杜比视界 unchanged on `<phone>`; on the TV faster and at about half the memory, up to 4K 杜比视界; the user chose Impeller, `EnableImpeller=true` since 2026-12-09) | `AndroidManifest.xml`, `CLAUDE.md`, `<physical-tv>`, `<phone>`, `<phone-2>` |
| **M24: The Docs Brought Up to Date** | — | `M24.1` | What No Longer Holds (Discussion Gate) | ✅ Done (2026-12-22; gate decisions & triage approved) | `docs/tv/*`, `README*.md`, `AGENTS.md`, `.agents/skills/` |
| **M24: The Docs Brought Up to Date** | — | `M24.2` | Archive and Reorganize | ✅ Done 2026-12-17 (`S18`; moved ahead of M18's close by the user, 2026-12-17) | `docs/tv/archive/`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` |
| **M24: The Docs Brought Up to Date** | — | `M24.3` | The Live Docs Brought Up to Date | ✅ Done (2026-12-22; README rewrites, archives/splits, live-doc updates) | `docs/tv/*`, `README*.md`, `AGENTS.md`, `.agents/`, `.claude/CLAUDE.local.example.md` |
| **M25: Upstream's New `main` and Flutter 3.50** | — | `M25.1` | The Gate for Flutter 3.50 (on Paper) | ✅ Done 2026-12-21 (user approved Option 1 against Flutter `3.50.3` and upstream `72422c23d`) | `docs/tv/PLAN.md` |
| **M25: Upstream's New `main` and Flutter 3.50** | — | `M25.2` | The Merge and the Patches on 3.50 | ✅ Done 2026-12-21 (PR #162) | `pubspec.yaml`, `.fvmrc`, upstream hooks, `lib/scripts/patch.ps1`, `tool/tv_patch.sh`, `.github/workflows/tv-*.yml`, `lib/tv/` |
| **M25: Upstream's New `main` and Flutter 3.50** | — | `M25.3` | Device Pass on the TV and the Phones | ✅ Done 2026-12-21 (PR #162; `关于` `SliverList` fix `2ae35939a`) | `<physical-tv>`, `<phone>`, `lib/pages/about/view.dart`, `test/tv_exo_hooks_test.dart` |
| **M25: Upstream's New `main` and Flutter 3.50** | — | `M25.4` | Docs | ✅ Done (2026-12-21) | `AGENTS.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/README.en.md`, `docs/tv/README.md` |
| **M25: Upstream's New `main` and Flutter 3.50** | — | `M25.5` | The Workflows Made Manual | ✅ Done (2026-12-21, Option (a)) | `.github/workflows/tv-*.yml`, `AGENTS.md`, `README.md`, `README.en.md`, `docs/tv/DEV_NOTES.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/README*.md` |
| **M26: Post-Detachment Repo & License Hygiene** | — | `M26.1` | Upstream Leftovers, `.lemontea` Suffix & Apache-2.0 Licenses | ✅ Done 2026-12-22 (`<physical-tv>` smoke check **PASS** on `dc38108c9`) | `.github/workflows/build.yml`, `ios/Runner.xcodeproj/project.pbxproj`, `android/app/build.gradle.kts`, `lib/scripts/build.ps1`, `docs/licenses/apache-2.0.txt`, `pubspec.yaml`, `lib/main.dart`, `docs/tv/README*.md`, `test/tv_exo_hooks_test.dart` |
| **M26: Post-Detachment Repo & License Hygiene** | — | `M26.2` | Reorganize Fork Kotlin into `.tv` / `.tv.exo` / `.tv.ripper` Packages | ✅ Done 2026-12-22 (in code with tests; `<physical-tv>` smoke check pending) | `android/app/src/{main,test}/kotlin/com/example/piliplus/tv/`, `MainActivity.kt`, `test/tv_exo_player_test.dart`, `tool/tv_m18/*.patch`, live docs |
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
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.14` | Each Milestone's Log in Its Own File | ⏳ Planned (added 2026-12-22; M18's part too, closed since 2026-12-23) | `docs/tv/`, `AGENTS.md`, `.agents/` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.15` | The Longest Files Split | ✅ Done 2026-12-28 (`888`/`888` Dart tests match before and after; `tv_exo_shot_test.dart` async delete flake fixed; no device check) | `test/tv_exo_*.dart`, `test/tv_hud_*.dart`, `test/tv_player_hud_test.dart` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.16` | The Privacy Hook and `AGENTS.md` | 🔄 Draft PR (2026-12-26, awaiting user review & manual merge; both parts drafted on `claude/tv-m27-16-privacy-agents`) | `.claude/hooks/privacy_check.sh`, `AGENTS.md`, `.agents/agents/coordinator/` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.17` | When That Code Is Next Touched | ⏳ Planned (added 2026-12-22; only with other work, never keeps M27 open) | `TvRipperLive.kt`, `TvRipperProxy.kt`, `TvExoCodecProbe.kt`, `tv_exo_player.dart` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.18` | Rapid or Held Seeks That Reach 0:00 or the End Stop Playback | ✅ Done 2026-12-23 (added the same day from `M27.3`'s TV check; the cause proven on the JVM and seen on the TV; the fix in before M18 closes, as the user chose, its TV check passed; the phones not checked) | `TvExoEngine.kt`, `TvExoRules.kt`, `TvExoSeekRetry.kt`, `TvExoSeekRetryTest.kt`, `<physical-tv>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.19` | 相关视频 Can Turn Into a Grey Box After Back | ✅ Done 2026-12-26 (PR #208; checked on `<physical-tv>`; pre-fix repro 2/2, post-fix 3/3 live-over-fullscreen and 1/1 stacked video passed with 0 errors) | `lib/pages/video/related/{controller,view}.dart` (upstream's), `test/tv_related_controller_test.dart`, `<physical-tv>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.20` | A 番剧 Has 超分辨率 Again Under mpv | ✅ Done 2026-12-24 (added the same day from `M20.14`'s phone check, ahead of `M27.9` with the user's yes; checked on `<phone-2>`) | `lib/utils/page_utils.dart` (upstream's), `test/tv_exo_hooks_test.dart`, `<phone-2>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.21` | The Review of 2026-12-24 in Merged Code, First `F1` to `F4` | ✅ Done 2026-12-25 (PR #197; checked on all three; on `<phone>` a return to a playing video has its picture back in at most 0.41 s at 1080p60 and 1.22 s at 4K60, and its sound stops for 0.3 to 1.4 s, which the user took; added 2026-12-24, ahead of `M20.15`, the user's order) | `TvExoRules.kt`, `TvExoAudio.kt`, `TvExoLoadControl.kt`, `TvExoEngine.kt`, `tv_exo_player.dart` and their tests, `<physical-tv>`, `<phone-2>`, `<phone>` |
| **M27: Fixes From the 2026-12-22 Review** | — | `M27.22` | The Review of 2026-12-24, `F5` to `F13` | ✅ Done 2026-12-25 (PRs #198 and #199; `F5`, `F7`, `F9` and `F12` not real; checked on `<physical-tv>` and `<phone-2>`, but for `F11`'s pinches, which need a hand; added 2026-12-24, ahead of `M20.15`, the user's order) | `tv/exo/`, `lib/tv/tv_exo_settings.dart`, `tv_player_zoom.dart`, `tv_touch_player.dart` and their tests, `<physical-tv>`, `<phone-2>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.1` | What the HUD Does, Apart From How It Looks | ✅ Done 2026-12-26 (PR #207; `<physical-tv>` 9/9 panels crisp, paired `F4` ABBA passed, guarded 4K DV seek passed; includes `M27.4` seek-rebuild item and `M27.15` widget-split item) | `tv_player_hud.dart`, `tv_hud_*.dart`, `test/tv_player_hud_test.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.2` | A 无界 | ✅ Done 2026-12-26 (PR #215; `F4`/`F8` TV gate passed; approved by user as base 2026-12-28) | `tv_hud_style_cinema.dart`, `tv_navigation.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.3` | `播控样式` and `播控配色` | ✅ Done 2026-12-28 (PR #216; `ea93474a4` TV check + `f9c4ea220` plain `画质` captures verified; user approved `A 无界` as base; `M28.4+` & `HUD_STYLES.md` §4.1 deferred) | `tv_hud_style_picker.dart`, `tv_hud_color_tile.dart`, `color_select.dart` (a hook) |
| **M28: New Looks for the TV Player's HUD** | — | `M28.4` | C 监看 | ⏳ Planned (added 2026-12-25) | `tv_hud_style_timeline.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.5` | D 浮岛 | ⏳ Planned (added 2026-12-25) | `tv_hud_style_islands.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.6` | B 质感 | ⏳ Planned (added 2026-12-25) | `tv_hud_style_dock.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.7` | J 波普 | ⏳ Planned (added 2026-12-25) | `tv_hud_style_stickers.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.8` | A Preview Picture While Seeking | ⏳ Planned (added 2026-12-25; measured first, then the user's yes) | `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.9` | The End | ⏳ Planned (added 2026-12-25; ask the user before `经典` goes) | `lib/tv/`, `docs/tv/`, the READMEs |

---

## Detailed Task Log (Phase 5: Playback Stability, CI Checks, Focus Engine & Player HUD)

* M11–M13 (done): [archive/PROGRESS_M11-M13.md](./archive/PROGRESS_M11-M13.md)
* M14–M16 (done): [archive/PROGRESS_M14-M16.md](./archive/PROGRESS_M14-M16.md)
* M17 (done): [archive/PROGRESS_M17.md](./archive/PROGRESS_M17.md)
* M19 (done): [archive/PROGRESS_M19.md](./archive/PROGRESS_M19.md)

### [2026-11-11] Milestone M18 Added: Video Plane Performance (PiliPlus TVP)
* **Status**: ⏳ Planned, not started. No code.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, the ordering note, a cross-reference in M17, new M18), `docs/tv/PROGRESS.md`.
* **Asked** (the user, 2026-11-11): another milestone plan, for performance on the 4K passthrough variant, which may happen beside M17 or before it.
* **Method**: read the variant's `lib/tv/tv_video_plane.dart`, `TvVideoPlane.kt` and `tool/tv_m16/` from the branch, M16's frame-time tables, [`PLAYBACK_PARAMETERS.md`](./PLAYBACK_PARAMETERS.md), [`M13_BASELINE.md`](./archive/M13_BASELINE.md), the thread ripper's proxy and `canvas_danmaku`'s screen. Nothing was built, run or traced.
* **Found**:
  * M16's own note on the UI loss: raster is only 1–2 ms slower on the plane, and the other 5–14 ms "looks like frames waiting their turn", which was never traced. So the first job is a trace, not a guess.
  * The variant's comment on its platform view: only Hybrid Composition keeps the GPU out of the path, so no other platform-view mode can replace it. Leaving platform views altogether is the only way past its cost.
  * AVC at 4K costs the UI more than AV1 (45–48 fps against 54–55 in M16's runs), unexplained.
  * `canvas_danmaku` drives itself from a ticker, so danmaku means a UI frame on every vsync; with danmaku off and the HUD hidden, how many frames Flutter still draws was never counted.
  * Start, seek and quality-switch times on the plane were never measured.
* **Proposed** (in `PLAN.md`, M18; not agreed yet):
  * **Order**: measure (`M18.1` baseline and the user's list of what feels slow, `M18.2` a trace and the bar, as a gate), then the transparent view (`M18.3` spike, `M18.4` build), then only what the numbers call for (`M18.5` the thread ripper, `M18.6` fewer UI frames, `M18.7` mpv start-up and options), then `M18.8` device pass, soak and docs.
  * **The bar**: 1080p with heavy danmaku and the ripper on at a frame p50 under 16.7 ms and within 2 fps of the texture path; 4K60 at 0.3 % dropped or under with the UI at 55 fps or over; D-pad steps in the player no slower than on the texture; the device check passing.
  * **With M17**: `M17.1`–`M17.3` can run beside it. `M17.4` and `M18.3` settle the same view question, so the second one takes the first one's result.
  * **Size**: about 7–9 working days for the measuring, the view and the close, and 2–6 more if the ripper, frame and mpv tasks are needed.
* **Open input** (owner: user): what feels slow on PiliPlus TVP today (the start of `M18.1`); whether M18 goes before M17's spike, as proposed; agree or change the bar.
* **Next**: `M18.1`, or `M17.1` beside it.

### [2026-11-15] Milestone M18 (Planning): Retargeted to `main` on ExoPlayer; the Variant Frozen
* **Status**: ✅ Done (planning only), by the user's decision after `M17.6` ("Yes, rewrite here"). M18 now works on `main` after M17 lands, and `variant/4k-passthrough` (PiliPlus TVP) is frozen. Nothing in M18 has started.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap rows for M16 and M18, the ordering, M17's relation to M16 and `M17.12`, M18 rewritten), `docs/tv/4K_VARIANT.md` (a frozen note), `docs/tv/PROGRESS.md`. Markdown only.
* **The user's question**: M18 was meant to optimize the variant, but ExoPlayer replaces mpv, so does the variant have reasons to stay, and should M18 optimize `main` instead?
* **Why the variant is frozen**: it was separate because 4K on mpv's video plane rests on media_kit's internals, so an upstream change that still compiles could put 4K60 back on the GPU and shut `<physical-tv>` down. ExoPlayer doesn't rest on them. After M17, `main` plays 4K and 2K+ live on the plane, adds real HDR and Dolby Vision, and has the transparent view (10.3 ms UI p50 with heavy danmaku, against 18–24 ms under Hybrid Composition). The variant keeps only volume above 100 %, custom ffmpeg normalization, and a known-good 4K route. So it gets no new work, stays installed as the fallback through `M17.12`'s soak, and `M17.12` decides with the user whether it retires (proposed) or stays frozen.
* **What changed in M18**:
  * Kept, on ExoPlayer: the baseline and the user's list (`M18.1`), the trace and the bar (`M18.2`), fewer UI frames (`M18.4`, was `M18.6`), the thread ripper (`M18.5`, now a spike of the proxy in its own isolate, then the user's go; `M17.6` left 4K's 22.5 ms UI p50 to it), and the close (`M18.6`, was `M18.8`).
  * New: start-up and seeking on ExoPlayer (`M18.3`), from `M17.4`'s and `M17.5a`'s times (first frame 4.4–5.7 s at a resume position at 1080p, 7.2–10.1 s at 4K with the ripper against 2.9 s direct; seeks 3–15 s).
  * Dropped: the transparent view's spike and build (old `M18.3`–`M18.4`; `M17.8` builds it), Hybrid Composition and its hidden switch, and mpv's options and start-up (old `M18.7`), since no TV video plays on mpv after M17.
  * The bar now aims at 4K: UI p50 under 16.7 ms at 4K 杜比视界 with heavy danmaku and the ripper on, with the rest against `M18.1`'s baseline. The user confirms it in `M18.2`.
  * Size: about 3.5–4 days for measuring and the close, plus 4–8 if the candidates go ahead.
* **Next**: M17's build, `M17.7`. M18 starts after M17 lands; `M18.1` can use the build of `M17.12`'s soak, and what the user notices during the soak is its list.

---

## Detailed Task Log (Phase 6: Phones and Tablets)

* M23 (done): [archive/PROGRESS_M23.md](./archive/PROGRESS_M23.md)

### [2026-11-30] Milestone M20 Added: ExoPlayer on Phones and Tablets
* **Status**: ⏳ Planned, not started. No code changed.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (a Phase 6 roadmap table and the M20 section), `docs/tv/PROGRESS.md` (the Phase 6 status table and this entry).
* **Asked** (the user, 2026-11-30): whether the ExoPlayer build supports Android phones and tablets, since lemonteaau's PiliPlus on the user's phone has no HDR or 杜比视界; then a milestone for it. The user also said the app may need a new name or package name, since it would no longer be for TV only, and hasn't decided.
* **Method**: read the code at `c10c09a`: where `PlPlayerController` picks its player, `TvPlatform`'s detection, every `TvPlatform.isTv` check in `lib/tv/tv_exo_*.dart` and the upstream hooks, the play-URL request, `TvExoView`'s layer, `TvExoPlayer.kt`'s surface and HDR code, the app's package and label, and the updater. Read M17's study and plan for what the Media3 forks found on phones. Nothing was built, installed or run, and no phone was used.
* **Found**:
  * ExoPlayer plays only on TV: `_initPlayer` makes a `TvExoPlayer` only when `TvPlatform.isTv`, so a phone plays on mpv, as upstream does (`C25`). The Kotlin player is in every APK and registered on every device; only Dart gates it.
  * A phone is already offered HDR 真彩 and 杜比视界 with 大会员 (`fnval` 4048). mpv shows them in SDR through Flutter's texture, and Profile 5 can come out green or purple through mpv's hardware decoding.
  * 22 checks read `TvPlatform.isTv` where they mean "ExoPlayer": 14 in `lib/tv/` and 8 in upstream hooks.
  * Opening the gate alone would be wrong in three places: 适配电视的图像比例「自动」 defaults on for any MediaTek SoC, phones included; upstream's 4 MB buffer default is under 2 s of 4K HDR on Media3; and the failure screen asks for a remote's key.
  * The transparent view never met the inline player, rotation, the back gesture, pinch zoom, 画中画 or split screen on the TV.
  * The app is `com.lemontea.piliplus.tv` (`PiliPlus TV`). It installs beside lemonteaau's `com.lemontea.piliplus`. A new package would be a second app on every device, with the login and settings moved by 导入/导出.
* **Proposed** (in `PLAN.md`, M20; the user decides in `M20.3`):
  * **Order**: a study (`M20.1`) and a spike on the user's phone (`M20.2`), a decision gate (`M20.3`), then the build (`M20.4`–`M20.7`) and the close (`M20.8`). `M20.9`, the name, can be decided at any time.
  * **Shape**: every video and live room on ExoPlayer while a new phone setting says so, mpv the default until the device pass; fail closed as on TV; ExoPlayer's buffer on keys of its own; what ExoPlayer lacks hidden, with no parity work.
  * **Size**: about 6–10 working days, of which the build is about 4–7. Parity with mpv would be 1–2 weeks more and isn't proposed.
* **Open input** (owner: user): where M20 goes in the order; the decisions in `M20.3`; the app's name and package (`M20.9`); the phone over wireless debugging for `M20.1`–`M20.2`, and whether there is a tablet.
* **Next**: M19's held device checks, unless the user moves M20 ahead.

### [2026-11-30] Milestones M21 and M22 Added: Player Rules, and mpv Picture Quality
* **Status**: ⏳ Planned, not started. No code changed.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (the Phase 6 table and heading, the order in Phases 5 and 6, M18's status, two notes in M20, the new M21 and M22), `docs/tv/PROGRESS.md` (the status rows and this entry).
* **Asked** (the user, 2026-11-30), as initial thoughts that need refining:
  * The app may still need to switch players, "or even better, switch conditionally": mpv for some formats, resolutions or sources, and ExoPlayer for others.
  * mpv could use other shaders and scripts besides Anime4K. On desktop the user used Anime4K, FSRCNNX, SSimSuperRes and SSimDownscaler, KrigBilateral and adaptive-sharpen. They are researching what's newer.
  * Which milestones these fit in, and their order beside M19, M18 and M20.
* **Method**: read where `PlPlayerController` makes its player, how upstream's 超分辨率 sets Anime4K, the shader files' conditions in `assets/shaders/`, and media_kit's Android video controller at the fork and ref upstream pins (`My-Responsitories/media-kit`, `native`). Nothing was built or run.
* **Found**:
  * A player is made once for a page and kept. Rules mean swapping players between opens, which is the hard part; PR 2145 needed fixes for crashes and a lost speed when it did that.
  * media_kit sizes mpv's output on Android to the video's own size, and Flutter scales it. Anime4K's Upscale passes only run when the output is more than 1.2 times the source, so today's 超分辨率 likely runs only its Restore and Clamp passes. Any upscaler needs mpv to render at the size on screen first.
  * Whether the bundled libmpv has libplacebo (`gpu-next`) or Lua isn't known.
* **Decided** (the user, 2026-11-30):
  * The order after M19 is M20, M21, M18, then M22. M18 moves after the phone work, from where the user put it on 2026-11-18.
  * No hard limits in the rules: "I don't want to limit user's ability to use x player with y formats, even though it means the video might not play. And those freeze my specific tv may play fine on others." Trying once and catching the failure, as the app does today, is the way. The first draft's safety layer for the TV and its limits on mpv options there are dropped.
* **Proposed** (in `PLAN.md`; the user decides in `M21.2` and `M22.2`):
  * **M21**: swap players only when a video opens; presets first (播放器内核 自动 / ExoPlayer / mpv, and a one-off override), a rule editor only if needed; no hard limits, so the user's rules always win, a stream the player can't play is tried once and ends on the failure screen, and `M21.1` checks a stall watchdog for mpv's 4K hang on `<physical-tv>`; the quality list checked per player. About 5–8 working days.
  * **M22**: the render size first, then `gpu-next` if it's there, then presets on phones (通用, 动画, 省电), frame blending, and the user's own shaders and options. The 自动 preset keeps ExoPlayer on the TV; the user's rules decide the rest, and their own options apply on every device. About 5–7 working days after the user's research.
  * M20.4's rule takes the stream from the start, so M21 adds rules without redoing it.
* **Open input** (owner: user): the user's research for `M22.2`; the decisions in `M20.3`, `M21.2` and `M22.2`; the app's name and package (`M20.9`).
* **Next**: M19's held device checks and the FLAC fix (PR 56), then `M20.1`.

### [2026-12-04] Milestone M20 (Task `M20.1`): The Code Read Again, and Each Check Marked — In Progress
* **Status**: 🔄 In progress, on `claude/project-thread-5t2s8z`. Parts 1 and 2 are done from the code at `dcf38c2`; part 3 waits for `<phone>` over wireless debugging. No device was used.
* **Files Changed**: `[NEW] docs/tv/M20_PHONE_STUDY.md` (the study), `[NEW] tool/tv_m20/phone_facts.sh` (part 3, read only), `[MODIFY] docs/tv/PLAN.md` (M20's row and status, what the code does today, `M20.1`, `M20.4`, `M20.7`, decision 5 and the note on predictive back), `docs/tv/PROGRESS.md` (the Phase 6 heading, `M20.1`'s row and this entry).
* **Asked** (the user, 2026-12-04): after M19 and the sync of both upstreams (PR #73), wait for the usage reset, then start preparing the next milestone. That is M20, by the user's order of 2026-11-30.
* **Method**: compared `c10c09a`, which the plan read, with `dcf38c2`; read every `TvPlatform.isTv` and every hook in an upstream file; followed each of upstream's phone features from its entry to the player's call. Checked `bggRGjQaUbCoE/PiliPlus` (`main` and `dev`), `lemonteaau/PiliPlus` and the thread ripper with `git ls-remote` and shallow fetches.
* **Found** (details and tables in [`M20_PHONE_STUDY.md`](./archive/M20_PHONE_STUDY.md)):
  * **Upstream**: nothing new. `bggRGjQaUbCoE/PiliPlus` is still at 2.2.1 (`217fb54`), lemonteaau still at `769e1d6`, PR 2145 still closed, and the ripper's sync changed `TvLiveAccel.kt` only.
  * **The checks**: 39 lines read `TvPlatform.isTv`. 22 are ExoPlayer's business, as the plan counted: 20 move to M20.4's rule as they are, and two, `TvExoSettings.shown` and `entries`, split. `shown` hides mpv's entries (the TV's, since mpv never plays a video there; on a phone they stay) and adds 直播加速 (ExoPlayer's). `entries` holds 解码能力 (ExoPlayer's) and 适配电视的图像比例「自动」 (the TV's). The other 17 are the focus engine, the HUD and the TV's own entries.
  * **适配电视的图像比例「自动」 has no TV check of its own.** Its default comes from the SoC's maker, read only by `TvExoSettings.load`, which only the TV calls. Once `load` runs on a phone, a MediaTek phone would get the TV's narrow fit and wider layer. M20.4 adds the check.
  * **Features on `TvExoPlayer`**: 听视频, the touch gestures (seek, the system's volume, brightness, long-press speed) and the WebP capture work as they are; the WebP capture makes its own mpv from the stream's URL. 后台播放, 画中画 and downloads likely work, to be seen in `M20.2`. The screenshot's tap toasts 截图中 and then does nothing. Pinch zoom misplaces the layer, since the hole sends its origin through the zoom but not its size; transforming the whole rect is a few lines. 超分辨率 and the flips do nothing and are hidden by the checks. 旋转 is offered on desktop only. The manifest turns the predictive back gesture off, as upstream's does.
* **Verification**: reading only. `bash -n` on the new script. No Dart or Kotlin changed, so the TV checks are left to CI on the pull request.
* **Next**: part 3 on `<phone>` (`ANDROID_SERIAL=<phone> ./tool/tv_m20/phone_facts.sh`), then `M20.2`'s spike: a `-Pdev` arm64 build with `--dart-define=PILI_EXO_PHONE=true`, which moves the 20 checks and the split parts to ExoPlayer and tries the window's HDR modes by a launch extra. Its patch is prepared and kept outside the repository, as the plan says.
* **Open input** (owner: user): the phone over wireless debugging, and whether there is a tablet; the app's name and package (`M20.9`).

### [2026-12-04] Milestone M20 (Tasks `M20.1`, `M20.2`): `<phone>`'s Facts, and ExoPlayer Plays There Signed Out — `M20.1` Done, `M20.2` In Progress
* **Status**: `M20.1` ✅ done; `M20.2` 🔄 in progress, on `claude/project-thread-5t2s8z`. Run on `<phone>` over USB, through the user's Mac (Remote Control). `<physical-tv>` wasn't used.
* **Files Changed**: `[MODIFY] docs/tv/M20_PHONE_STUDY.md` (part 3 and the first run), `docs/tv/PLAN.md` (M20's row and status, `M20.1`, `M20.2`), `docs/tv/PROGRESS.md` (the two rows and this entry). The spike stays outside the repository.
* **`<phone>`'s facts** (`tool/tv_m20/phone_facts.sh`; details in the study): Xiaomi `25010PN30G`, Snapdragon 8 Elite (SM8750), HyperOS on Android 17 (SDK 37), arm64 only, a 256 MB heap. 1440×3200, up to 120 Hz. The display reports Dolby Vision, HDR10, HLG and HDR10+, peaks at 3,200 nits, and has an HDR/SDR ratio (1.0 on SDR, up to 8.0). `c2.qti.hevc.decoder` (Main 10, HDR10, HDR10+, level 6.2), `c2.qti.dv.decoder` (Profiles 5 and 8, 8K60), `c2.qti.av1.decoder` (10-bit), and Dolby's E-AC-3, JOC and AC-4 decoders. By the TV's rules, HDR 真彩 and 杜比视界 should play in their real mode here.
* **The spike** (`M20.2`): `--dart-define=PILI_EXO_PHONE=true` gives `TvPlatform.isExo`, which the 20 ExoPlayer checks read, with the split parts as `M20.1` marked them; the bridge takes a launch extra `tv_exo_hdr` (`none`, `mode`, `headroom`) for the window's HDR calls and logs the HDR/SDR ratio. Built `-Pdev` for arm64 on the Mac, debug-signed; its Kotlin compiled the first time. For this run it also seeded 自动播放 on. HyperOS needed 开发者选项 → USB 安装 to install over adb and USB 调试（安全设置） for taps, both turned on by the user; taps only worked about 8 minutes after.
* **The signed-out run** (`tv_exo_hdr=none`):
  * A 1080p AVC video (免登录1080P) played on ExoPlayer in the inline player: `c2.qti.avc.decoder`, first frame at 652 ms, no dropped frames in about 60 s. `hdrSdrRatio=1.0`.
  * The layer filled the portrait inline box with no gap, at 1440×810 under the status bar, as a hardware overlay (`DEVICE`), BT.709.
  * After Home and back (10 s away): sound at 0.23 s, the decoder in 38 ms, but the picture black for 4.4 s, likely until the next keyframe. For `M20.5`: try a seek to the current position when a surface binds again.
  * Back to an earlier video page showed the first video's last frame under 加载中 for 3.1 s, until the new first frame. For `M20.5`.
  * Errors: only the ripper proxy's at a handover, from a video that opened by mistake and was replaced, and one timeout that didn't stop playback.
* **Verification**: the run above; logs, screenshots and SurfaceFlinger dumps in the Mac clone's `.scratch/m20/`. In the cloud, the spike's Dart passes CI's analyze list; the TV tests pass but three that check the TV-only guard and the MediaTek default, which the spike changes on purpose.
* **Next**: `M20.2`'s HDR part with the user signed in on the dev app (无痕模式 on): HDR 真彩, 杜比视界 and HDR Vivid in each of the three HDR modes, with SurfaceFlinger's dataspace and the user's look at danmaku and the controls; then rotation, a live room, 画中画, a download and pinch zoom.
* **Open input** (owner: user): a time for the signed-in HDR run; whether there's a tablet; the app's name and package (`M20.9`).

### [2026-12-04] Milestone M20 (Task `M20.2`): HDR 真彩 and 杜比视界 Play in HDR on `<phone>`; No Window HDR Calls — In Progress
* **Status**: 🔄 in progress, on `claude/project-thread-5t2s8z`. `<phone>` over USB through the user's Mac, signed in with the user's 大会员 account, 永久无痕模式 on (checked after each restart), 自动全屏 on. `<physical-tv>` wasn't used. The Mac's session stopped at its usage limit after its report.
* **Files Changed**: `[MODIFY] docs/tv/M20_PHONE_STUDY.md` (the HDR run), `docs/tv/PLAN.md` (M20's row and status, `M20.2`, `M20.6`), `docs/tv/PROGRESS.md` (`M20.2`'s row and this entry).
* **What played** (the spike, each of the three `tv_exo_hdr` modes after a fresh start; every layer a hardware overlay; no dropped frames but 2 in one whole play):
  * HDR 真彩 (`BV1uV4y1d7K2`): HEVC 3840×2160 HDR10 on `c2.qti.hevc.decoder`, layer `BT2020_ITU_PQ`; the display in its high brightness mode at an HDR/SDR ratio of 8.0, the video's white at 557 nits.
  * 杜比视界 (`BV1kX4y197P4` p1): Profile 5 (`dvhe.05.07`, 3996×2160) on `c2.qti.dv.decoder`, real Dolby Vision, the 1.85:1 frame placed right. `BV1NGZtBwELa`: Profile 8 (`dvhe.08.07`) through the same decoder as its HLG base (`BT2020_ITU_HLG`), and 杜比全景声 on Dolby's E-AC-3 JOC decoder.
  * Nothing greyed in the quality panel or 解码能力; no video offered HDR Vivid. 自动全屏 turned the player to landscape with the layer in place.
* **The window's HDR calls**: Flutter's surface (danmaku, controls) stays sRGB at about 70 nits, dimmed to 1/8 beside HDR, in every mode. `COLOR_MODE_HDR` only changes the window's own surface, which is empty behind Flutter. The headroom (1.0 on the window, 4.0 on the layer) caps the display at 4.0 and halves the video's white to 279 nits, so the UI looks closer to the video only because the video is dimmer.
* **The user's look**: "HDR active, danmaku and controls okay" (HDR 真彩, no calls). 杜比视界: video, audio and danmaku fine, no drops seen; on mostly bright frames danmaku and the controls are visibly not HDR, slightly dimmer, "but acceptable"; `COLOR_MODE_HDR` changes nothing. With the headroom the danmaku look closer to the video.
* **Decided** (the user, 2026-12-04): "limiting the capability is a terrible solution." No headroom. Keep no window calls, or let the user boost the UI's brightness beside HDR, with a setting to turn it on and off and change the ratio. `M20.6` now says so; whether Android lets an app brighten Flutter's SDR surface without capping the video is to be found out first.
* **Verification**: the run's logs, SurfaceFlinger and display dumps and screenshots are in the Mac clone's `.scratch/m20/hdr/`. A tap meant for a menu opened a danmaku's 点赞/复制/举报 popup once; it was closed with nothing pressed.
* **Next**: the rest of `M20.2` (rotation by hand, a live room, 画中画, 后台播放, a download, pinch zoom, split screen), then the size, then `M20.3`.
* **Open input** (owner: user): when to run the rest of `M20.2`; whether there's a tablet; the app's name and package (`M20.9`).

### [2026-12-05] Milestone M20 (Task `M20.9`): The App Keeps Its Name and Package — Done
* **Status**: ✅ Done. Decided by the user on 2026-12-05. No code changed and no device was used.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M20's row, the name and package, `M20.9`), `docs/tv/PROGRESS.md` (`M20.9`'s row and this entry).
* **Decided** (the user, 2026-12-05), from the four options (keep both; a new name with the same package; a new name and package; decide before the phone soak): keep both. The app stays `PiliPlus TV`, `com.lemontea.piliplus.tv`, on phones as on the TV, and the dev build stays `PiliPlus TV dev`, `.dev`. Every install keeps updating in place, and it installs beside lemonteaau's `com.lemontea.piliplus` and upstream's `com.example.piliplus`.
* **Next**: the rest of `M20.2`.

### [2026-12-05] Milestone M20 (Task `M20.2`): Pages, 画中画, 后台播放 and Split Screen Work on `<phone>`; Pinch Zoom Lags — Done
* **Status**: ✅ Done. `<phone>` over USB through the user's Mac, signed in, 无痕模式 on for the whole run (one process), `tv_exo_hdr=none`. The Mac ran items 1–6 by adb, with screen recordings and `dumpsys SurfaceFlinger` samples; the user did pinch zoom and split screen. 后台播放 and 听视频 were turned back off after, and the downloaded video deleted. `<physical-tv>` wasn't used. No app code changed on `main`.
* **Files Changed**: `[MODIFY] docs/tv/M20_PHONE_STUDY.md` (the last run, what it changes, the size), `docs/tv/PLAN.md` (M20's row and status, `M20.2`'s result, decision 5, `M20.5`, `M20.7`, the size), `docs/tv/PROGRESS.md` (`M20.2`'s row and this entry).
* **What works**:
  * Fullscreen in and out with a 4K AVC 16:9 video: the layer goes from 1440×810 to 2560×1440; during the system's 0.3 s rotation the picture sits in the new box, then every frame is in place, with no new surface.
  * A vertical video (1080×1920): inline, portrait fullscreen and landscape with bars, all placed right.
  * A live room (720p AVC, HLS, 直播加速 on): first frame at 679 ms, about 3 s behind live, 4910 of 4938 frames drawn and none dropped in 2 min 44 s.
  * 画中画: a 819×461 window filled at 16:9, with danmaku; its play button replays at the end.
  * 后台播放 (38 s at Home): the sound plays on with a media notification; the first frame comes 253 ms after the surface returns.
  * 听视频 and a 离线缓存 video (360P, first frame at 64 ms). Split screen, by the user: "playing in split screen works".
* **The flaws** (`M20.5` unless named):
  * A stale frame, or no new one: Back from a vertical video to a 16:9 page showed the vertical frame squeezed into the box for 3.3 s and 7.4 s; Back from the live room, its last frame for 3.0 s; on entering split screen, no new picture for 4.9 s with 43.9 s buffered.
  * 听视频: the last frame stays frozen under moving danmaku. Turned off a minute later, the picture took 7.8 s, the sound was silent about 9.5 s, then 333 frames were dropped in 0.4 s (`M20.7`).
  * 画中画 returns to the portrait page, not the fullscreen it came from. Once, a Back from portrait fullscreen closed the page; not seen again in two tries.
  * Not M20's: a download's first try came from the Akamai mirror, which refuses the user's network with 403 (`M19.4`); the retry used another host. mpv's downloads take the same path.
* **Pinch zoom** (`M20.7`): the user found it "not so intuitive": the box zooms with the fingers but the video window lags badly. The recording and SurfaceFlinger show why. The layer stays at 2560×1440, its 1× size, because the hole sends the zoomed corner with its layout size; and it moves only on an exact 500 ms grid, up to 800–2000 px a step, because the hole is under a `RepaintBoundary` and a pinch's `Transform` doesn't repaint it, so only the 500 ms timer sends. With mpv, upstream's video is a Flutter texture, scaled by Flutter in the same frame, which is why it never drifts; a texture can't carry HDR. Three ways, the user's pick at `M20.3`: send the transformed rect every frame and move the view without a relayout (half a day to a day, about one frame behind; a `<physical-tv>` check); the same with the surface resized (a few hours, may hitch); or pinch zoom off under ExoPlayer (minutes).
* **Size**: revised to about 7–10 working days in all, 5–8 left after the gate (`M20.5` down to 1–2, `M20.6` up to 1–2, `M20.7` 0.5–1.5).
* **Verification**: the Mac's recordings, about 45 SurfaceFlinger samples during the pinch and the logs, in the Mac clone's `.scratch/m20/rest/`; the player's log for the pinch minutes had rolled out of the phone's buffer. The pinch's cause was read in `lib/tv/tv_exo_view.dart` (`_send`, `_HoleBox`) and `lib/plugin/pl_player/view/view.dart` (the `RepaintBoundary` under `MouseInteractiveViewer`).
* **Next**: `M20.3`, the user's decisions, with pinch zoom's way in decision 5.
* **Open input** (owner: user): the decisions in `M20.3`; whether there's a tablet.

### [2026-12-05] Milestone M20 (Task `M20.3`): ExoPlayer Is the Phone's Default; Pinch Zoom Gets the Per-Frame Fix — Done
* **Status**: ✅ Done. Decided by the user on 2026-12-05, in this order: pinch zoom on a card, then the rest in a message. No code changed and no device was used.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M20's row and status, the decisions, `M20.3`, `M20.4`, `M20.7`, `M20.8`), `docs/tv/PROGRESS.md` (`M20.3`'s row and this entry).
* **Decided** (the user, 2026-12-05):
  1. **Which videos play on ExoPlayer**: the phone setting 播放器内核, with ExoPlayer as the default on Android phones and tablets from the start ("use exo as default"), not mpv until the device pass as proposed. mpv stays a choice in it. `M20.4`'s tests change to match, and `M20.8` no longer picks a default.
  2. **Live rooms** follow the setting, as proposed.
  3. **A failure** fails closed, with the failure screen's retry and 降低画质 on a tap, as proposed.
  4. **ExoPlayer's buffer** on a phone has keys of its own, as proposed.
  5. **What ExoPlayer lacks** is hidden under ExoPlayer, as proposed, but pinch zoom is fixed: the hole sends its transformed rect after every frame Flutter draws, and the layer is moved and scaled without a relayout or a new surface size, so the picture zooms with the box about a frame behind (`M20.7`; a `<physical-tv>` check before it merges). Not taken: the same with the surface resized each frame, or pinch zoom off.
  6. **The bar**, as proposed.
* **The screenshot, explained** (the user asked why ExoPlayer can't take one): upstream's tap asks mpv for the frame it just drew, since mpv draws every frame in the app. ExoPlayer's decoder writes straight to the video layer, which the display composes in hardware, so the app never holds the pixels, and `TvExoPlayer.screenshot` returns nothing. `PixelCopy` could copy the layer's frame (about half a day), but an HDR frame may come out flat or off in color as 8-bit. Not taken unless the user asks. The long press (动态截图) works, since it opens its own mpv.
* **Next**: `M20.4`, ExoPlayer by choice, not by TV.
* **Open input** (owner: user): whether there's a tablet; whether the screenshot's tap should use `PixelCopy`.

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

### [2026-12-05] Milestone M20 (Task `M20.4`): 播放器内核 on Phones, ExoPlayer by Default — Done
* **Status**: ✅ Done in code, on the thread's branch after the `M20.2` and `M20.3` docs. No device was used: a look on `<phone>` and a check on `<physical-tv>` come before it merges.
* **Files Changed**: `[NEW] lib/tv/tv_exo_choice.dart`; `[MODIFY] lib/tv/tv_exo_settings.dart`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_qualities.dart`, `lib/tv/tv_exo_live_source.dart`, `lib/tv/tv_platform.dart`; the hooks in `lib/plugin/pl_player/controller.dart`, `lib/pages/video/widgets/header_control.dart`, `lib/http/video.dart`, `lib/pages/setting/models/video_settings.dart`; `test/tv_exo_hooks_test.dart`; `docs/tv/ARCHITECTURE.md` (`C25`), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The rule** (`TvExoChoice`): `forOpening` decides each new player, read once as it's made, from a `TvExoOpening` (live, file, and the stream and HDR type that `M21`'s rules will read; M20 reads only the device and the setting). `setting` is what 播放器内核 says: always ExoPlayer on the TV, never off Android, and ExoPlayer by default on a phone or tablet (the user, 2026-12-05). `active` is the current player where there is one, else the setting: the header's checks run before a player exists (`M20.1`), and the checks inside a video follow the player it has, even after 播放器内核 changes.
* **The checks** (`M20.1`'s 22): the settings' descriptions and lists (1–10) read `setting`; `_initPlayer` (16) asks `forOpening`; the quality and live-source checks, the loudness, mpv's filter, 超分辨率, the header's four entries and the loudness request (11–15, 17–22) read `active`. Split as `M20.1` marked them: `shown` hides mpv's six entries on the TV only, and adds 直播加速 under ExoPlayer; `entries` gives a phone 播放器内核, and 解码能力 while ExoPlayer is picked, and only the TV 适配电视的图像比例「自动」. `widenNonWide` is off on a phone. `TvExoSettings.load` (the heap limit) runs on a phone too.
* **播放器内核**: at the top of 音视频设置 on an Android phone or tablet, with upstream's select dialog: ExoPlayer or mpv. Its description says what each gives (HDR 真彩 and 杜比视界; 超分辨率, flips and screenshots) and that it takes effect with the next video or live room. 音频输出设备 says 系统 on a phone, 电视 on the TV.
* **ExoPlayer's buffer** (decision 4): on a phone, keys of its own (`tvExoBufferSize`, `tvExoBufferSec`, `tvExoLiveBufferSize`, `tvExoLiveBufferSec`), with the TV's 100 MB, 180 s and 64 MB and no limit as defaults, so going back to mpv keeps upstream's 4 MB. One line at the top of upstream's decimal dialog (`TvExoSettings.decimalKey`) sends 缓冲大小 and the others to them while ExoPlayer is picked. The TV reads upstream's keys, which its defaults seed, as before.
* **Verification**: CI's analyze list, no issues. CI's test list: 519 pass. The 7 new tests: no choice off Android; ExoPlayer the default; ExoPlayer's hooks and lists on a phone, with mpv's entries kept; the buffer keys, and upstream's untouched; a phone on mpv is upstream's but for the entry; the TV unchanged; the dialog stores the choice. The structure test reads the new one-line hooks. The first full run had 4 failures, from tests that read the old hook lines and the widening off TV; fixed and re-run singly.
* **Next**: on `<phone>`, a build from this branch: 播放器内核 shows ExoPlayer by default, a video plays on it, mpv plays after the switch, and the buffer entries edit their own keys. Then a short check on `<physical-tv>` (a video, a live room, 音视频设置 unchanged), then the merge, then `M20.5`.
* **Open input** (owner: user): when the phone and the TV are free for those checks; whether there's a tablet.

### [2026-12-06] Milestone M20 (Task `M20.4`): A Phone Gets a Fresh Link and 降低画质 Under ExoPlayer — Done
* **Status**: ✅ Done in code, on the thread's branch after `M20.4`'s first commit. The architecture review found it (`S21`), and the user picked folding it into `M20.4` before its checks (2026-12-06). No device was used.
* **Files Changed**: `[NEW] lib/tv/tv_exo_recovery.dart`; `[MODIFY] lib/tv/tv_exo_player.dart` (`hooks` falls back on a phone), `lib/tv/tv_player_hud.dart` and `lib/tv/tv_hud_exo.dart` (the HUD builds its hooks from `TvExoRecovery`; its three functions moved out), `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What was wrong**: `TvExoHudHooks` (a fresh play link after a direct 403, an expired link or spent retries; the link's deadline for a long pause, `M19.4`; 降低画质 on the failure screen) was registered only by the TV's HUD, which mounts only on the TV. On a phone under ExoPlayer, `TvExoPlayer.hooks` was null, so a 403 or an expired link ended on the failure screen with no fresh link. That matters on the user's network, where the Akamai mirror refuses with 403 (`M19.4`, `M20.2`).
* **The fix**: the three functions move from the HUD to `TvExoRecovery`, which takes the page's player, video and live-room controllers, and whether 降低画质 can be offered now. The TV's HUD builds its hooks from it with its own lookups and offers 降低画质 only in fullscreen, as before. On a phone or tablet, where no HUD mounts, `TvExoPlayer.hooks` falls back to `TvExoRecovery.page`, which finds the page by the player's owner's tag, as the HUD does, each time it's asked; its 降低画质 isn't limited to fullscreen. The failure screen's words and taps on a phone stay `M20.6`'s.
* **Verification**: CI's analyze list, no issues; CI's test list, 521 pass. New: on a stand-in phone with no HUD, a direct 403 fetches a fresh link through the page's hooks and plays it; only a phone falls back (not the TV, not off Android), and with no page the fallback offers nothing.
* **Next**: the same as `M20.4`'s: a look on `<phone>` (now also a fresh link after a 403), a check on `<physical-tv>`, then the merge.

### [2026-12-06] Milestone M20 (Task `M20.4`): The Architecture Review's Changes to M20 — Plan Updated
* **Status**: ✅ for `M20.4`'s two small items, in code. The rest is the plan. The architecture review (`docs/tv/TV_PHONE_REVIEW.md`, its `S` findings) proposed them, and the user let it adjust the plan on its call (2026-12-06). It writes M21, M18, M22 and the Phase 6 notes itself. No device was used.
* **Files Changed**: `[MODIFY] lib/tv/tv_exo_settings.dart` (播放器内核's description), `test/tv_exo_hooks_test.dart`, `docs/tv/PLAN.md` (`M20.4`–`M20.8`, the size), `docs/tv/PROGRESS.md`.
* **`M20.4`, done**: a test fails if `TvPlatform.isTv` appears in `lib/tv/tv_exo_*.dart` beyond the TV's own uses: the rule in `tv_exo_choice.dart`, mpv's entries hiding on the TV, 音频输出设备's words and 适配电视的图像比例「自动」 (`S3`). 播放器内核's description now says it applies after every video and live page is closed, since `PlPlayerController` keeps its player while `_playerCount` is above 0 (`S4`).
* **`M20.4`, before it merges**: a release of `main` as it is, started by the user, as the TV's baseline (`S1`). The TV's buffer keys (`S2`) moved to `M21`.
* **Later tasks**: `M20.5` covers the stale frame from Dart (black from an open until its first frame, the `SurfaceView` kept), a seek on rebind, Media3's detached surface on phones (`S7`), and Flutter opaque while another route covers the page (`S23`). `M20.6` adds 仍要尝试 and 播放信息 on touch and the rest of the 电视 texts (`S22`). `M20.7` adds the touch 画面比例 list, a widget test of the hole under a `Transform` (`S8`) and, optional, downloads skipping refused hosts (`S24`). `M20.8`'s bar adds a pause past the link's deadline and a refused host on the phone; CI analyzes the 7 skipped upstream files and checks against the merge base (`S9`); docs fixes (`S10`); an emulator tablet if the user has none (`S19`). Size +1.5–2 days, to about 8.5–12 in all.
* **Verification**: CI's analyze list, no issues; CI's test list, 522 pass, with the new `S3` test and the description's check.
* **Next**: PR 78's checks, then the phone look, the user's baseline release and the TV check, then the merge.

### [2026-12-06] Milestone M20 (Task `M20.4`): 播放器内核 Checked on a Second Phone and on `<physical-tv>` — Done
* **Status**: ✅ Done. PR 78's dev builds ran on `<phone-2>` (`arm64-v8a`, from `df23487`; the head `7c77b6a` differs only in docs) and on `<physical-tv>` (`armeabi-v7a`, from `7c77b6a`), both debug-signed, through the user's Mac. Before the merge, the user released `main` as it was (`v2.2.1-fork.6247`, from `37fee09`), as the TV's baseline (`S1`).
* **`<phone-2>`**: the user's second phone, plugged in for this check (2026-12-06). nubia NX789J, Qualcomm SM8750, RedMagic OS on Android 16, `arm64-v8a` only, Java heap 256 MB, 1216×2688 up to 144 Hz. Its display takes HDR10 and HLG, not 杜比视界 or HDR10+ (HDR/SDR ratio 8.0, 668 nits at most), and it has no 杜比视界 decoder, so Profile 5 should be greyed there and Profile 8 play as its HLG base. Its system silences every app's log unless `log.tag.*` is set, and the Mac's permission check refused setting it, so this check read the screen, 播放信息, SurfaceFlinger and the app's heap, with no first-frame times. Signed out, with 免登录1080P.
* **Checks on `<phone-2>`**:
  1. 播放器内核, on a fresh install: 当前：ExoPlayer, the description ending 关闭所有视频和直播页后，下次打开时生效, 解码能力 under it, no 适配电视的图像比例, and 缓冲大小 当前：100MB with ExoPlayer's words (本机上限 256 MB).
  2. ExoPlayer plays: `BV1fiHN6zEfx` at 1080P 高清. 播放信息 reads VideoTrack(exo, avc1.640032, 1920×1080, `c2.qti.avc.decoder`) and AudioTrack(exo, `c2.android.aac.decoder`). The layer is exactly the inline 16:9 box, BT.709, composed in hardware, with danmaku over it. 更多设置 has no 超分辨率, flips or 播放器音量.
  3. ExoPlayer's 缓冲大小 reaches the player. 50 saves as 当前：50MB. Without logs, the heap shows it: at 100 MB, about 45 MB of heap and 100 s ahead after 2 minutes (at this bitrate the 180 s cap binds first, so 50 MB looks the same); at 10 MB, about 17 MB and 49 s ahead. Set back to 100.
  4. mpv: 缓冲大小 shows upstream's 当前：4.0MB with mpv's words, 缓冲时长 16.0s, and 音频输出设备 loses ExoPlayer's note. After every page closed, the video plays on mpv (no separate layer; `hwdec` mediacodec), and 超分辨率, the flips and 播放器音量 are back. On ExoPlayer again, 缓冲大小 still reads its own 50 MB, since the keys are separate. Set back to ExoPlayer and 100.
  5. A fresh link after a 403 (`S21`): with CDN 设置 on Akamai and 线程撕裂者 off, the player tried for about 25 s and ended on 视频链接打开失败（HTTP 403），已重试 3 次 / 按确认键重试 · 按下键降低画质（720P 准高清）. The link in use at the end had a deadline of Play + 3 s + 2 h, so it was fetched after the 403; a control run on cosov, with no 403, kept the page's own link (page open + 2 h; both runs waited 60 s on the page before Play). It still fails because CDN 设置 forces every link onto Akamai.
  6. Restored: ExoPlayer, 100 MB, CDN 设置 备用URL, 线程撕裂者 on. The dev app stays installed, signed out.
* **Checks on `<physical-tv>`**, at 1080p and below, with 无痕模式 on before anything played and off again at the end, as found. One app process throughout, no crash; the media service answered in 0.15 s before and after.
  * A video: `BV1fiHN6zEfx` at 1080p on ExoPlayer. `c2.mtk.avc.decoder` started in 147 ms (`hwRender:1, gdec:0`), first frame at 1052 ms; after 59 s, 3573 frames in, 3564 drawn, 0 dropped. The layer fills the screen.
  * A live room from the public list: 1280×720 AVC over FLV under 无痕模式, so 直播加速 didn't apply. First frame at 1374 ms; 0 dropped in 70 s.
  * Settings: no 播放器内核; 解码能力 first and 适配电视的图像比例「自动」 on; 缓冲大小 100MB, 缓冲时长 180s, 直播缓冲大小 64MB, 直播缓冲时长 不限制, from upstream's keys as before.
  * The HUD's hooks, now built from `TvExoRecovery`: with Akamai and the ripper off, a 403, a fresh link, 3 retries, then 按确认键重试 · 按下键降低画质（1080P 高清） at full screen and only 按确认键重试 inline (`M19.16`). Down wasn't pressed, since it saves a lower 默认画质. Settings restored, and the TV put to sleep.
* **Found, for later tasks**:
  * On a phone, the failure screen says 按确认键重试 · 按下键降低画质, but nothing there takes a tap. `M20.6`, as planned.
  * Under ExoPlayer, a phone's 音视频设置 still shows mpv's 开启硬解, 硬解模式, 自动同步 and 视频同步, which do nothing there. Three say 此项即mpv的…; 开启硬解 doesn't. They stayed on a phone by design (`M20.1`), since mpv can be picked; `M20.7`'s bar (no entry under ExoPlayer does nothing) takes them up.
  * A release build has the app's player log off, and `<phone-2>` silences app logs, so `M20.8`'s pass needs a build with the player log on and, on `<phone-2>`, the two log tags set by the user.
* **Files Changed**: `docs/tv/PLAN.md` (M20's row and status, `M20.4`), `docs/tv/PROGRESS.md` (`M20.4`'s row and this entry).
* **Next**: the merge, then `M20.5`.

### [2026-12-06] Milestone M20 (Task `M20.5`): The Stale Frame Covered, and the Layer Let Go Under a Page — Done
* **Status**: ✅ Done in code, on `claude/project-thread-s6rfki`, built on `M20.4` (PR 78) while it waits for its checks. The user asked for the night's work to go as far as it can without them (2026-12-06). No device was used: a look on `<phone>` and a check on `<physical-tv>` come before it merges, since the view's changes reach the TV.
* **Files Changed**: `[MODIFY] lib/tv/tv_exo_view.dart` (the cover, holes on stage), `lib/tv/tv_exo_player.dart` (`covered`, the page's content at each open, `keepDecoder`), `android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt` (`keepDecoder`, the detached surface), `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The stale frame** (`M20.2`'s family, the review's `S7`): the layer kept the last frame it was given until the decoder's next first frame, 3.0–7.4 s after Back to an earlier page or from a live room, squeezed when its shape differed, and a minute-old frame after 听视频. Now `TvExoPlayer.covered` is set by an open of other content (the page's `cid` at each open, or a live room) and by 听视频's end, and cleared by that open's first frame. While it's set, the hole isn't cut, so the view's own black shows over the layer. The layer stays placed, and its surface and decoder stay. A quality change, a fresh link and a retry keep the video, so they keep its frame and don't blink. 听视频's switch covers only when the video comes back: Media3 draws a first frame again only then.
* **A page over the player** (`S23`): a hole counts while it's on stage, which it reads from `TickerMode`: the navigator turns tickers off under an opaque route once its push is done, and a dialog or a sheet leaves them on. With no hole on stage the layer goes (after the bridge's 500 ms, as when the last view goes) and Flutter's surface turns opaque, so the page on top, a WebView among them, is Flutter's alone (`M19.13`'s `V24`). Back brings the layer and the see-through surface back as the page starts to leave. Fullscreen is a layout, not a route, so it's unchanged.
* **Phones keep the decoder** (`S7`): Dart sends `keepDecoder` with `create`, true where 播放器内核 is offered, and the renderer then takes Media3's detached surface where the codec has it (API 35 and up). The TV's answer stays false (`M17.6`, decision 3).
* **Not done, and why**: the seek on rebind. With no back buffer, the keyframe before the position has been dropped, so the seek downloads again from it (3–15 s through the ripper on the TV, `M17.5a`); the detached surface covers phones on API 35 and up. For the device pass, with 画中画's return, the Back that once closed the page, and the WebView case.
* **Verification**: CI's analyze list, no issues. CI's test list: 527 pass after one fix. The first run's only failure was the Kotlin shape test, which read the old `shouldUseDetachedSurface = false`; updated to read the new override and the `create` argument, then re-run singly. The 5 new tests: the cover through opens of other content, a quality change, a fresh link, a late first frame, a live room and back; 听视频's end only; `keepDecoder` on a stand-in phone and off on the TV and off Android; the hole left unpainted while covered and still placed; a page over the player lets the layer go and turns Flutter opaque, a dialog doesn't, and Back brings both back. The Kotlin compiles in CI.
* **Next**: `M20.6`. On a device: Back to an earlier page and from a live room (black, then the new picture, no old frame), Home and split screen on `<phone>` (the picture back at once), 听视频 off, a page over the player and Back; on `<physical-tv>` a video, a live room over it and Back, and the uploader's page over the player and Back.

### [2026-12-06] Milestone M20 (Task `M20.6`): Phone Words, Touch Panels and the Failure Screen's Taps — Done
* **Status**: ✅ Done in code, on `claude/project-thread-s6rfki` on top of `M20.5`, during the night's unattended work the user asked for (2026-12-06). No device. A look on `<phone>` comes before it merges. The UI's brightness boost beside HDR is studied on paper only; whether it's built is the user's call.
* **Files Changed**: `[NEW] lib/tv/tv_exo_touch.dart` (the touch panels), `lib/tv/tv_exo_picks.dart` (the picks and rows' words, out of the HUD); `[MODIFY] lib/tv/tv_hud_exo.dart`, `lib/tv/tv_player_hud.dart` (use `TvExoPicks`), `lib/tv/tv_exo_view.dart` (the failure screen's taps), `lib/tv/tv_platform.dart` (`deviceWord`), `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_hud_text.dart`, `lib/tv/tv_exo_capabilities.dart`, `lib/tv/tv_exo_settings.dart` (the words), `lib/tv/tv_exo_recovery.dart` (`originHost`), `lib/pages/video/widgets/header_control.dart` (three one-line hooks), `test/tv_exo_player_test.dart`, `test/tv_player_hud_test.dart`, `test/tv_exo_hooks_test.dart`; `docs/tv/M20_PHONE_STUDY.md` (the study), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The words**: every text a phone sees under ExoPlayer that said 电视 now takes `TvPlatform.deviceWord`, 本机 off the TV. The TV's texts are unchanged. 适配电视的图像比例 shows on the TV only, so it keeps its name.
* **The failure screen**: `<phone-2>`'s check found it says 按确认键重试 and takes no tap (`M20.4`'s device checks). Off the TV it now has 重试 and 降低画质（…） buttons. Upstream's player puts its own tap and double-tap recognizers around the video box, and a button's `GestureDetector` would compete with them in the gesture arena, so the buttons read the pointer instead: a press that ends within the touch slop of where it began. A swipe that starts on one doesn't press it. On the TV the text is as before.
* **Touch panels** (`S22`): upstream's 选择画质 disables a greyed row, so a phone saw no reason and had no 仍要尝试; its 播放信息 read mpv's properties through `TvExoPlayer`'s stand-ins (`<phone-2>` showed VideoTrack(exo, …)). Under ExoPlayer, `TvExoTouch` now opens the TV's rows in upstream's sheet and dialog: greyed rows with the reason and a detail line that take a tap, 仍要尝试's question over the sheet, and Media3's facts in 播放信息. On mpv the hooks return `false` and upstream's panels open. The panels use `material_ui`, as upstream does, so they take the app's theme; `package:flutter/material.dart` is a separate library in this Flutter and would draw them in its fallback theme.
* **The brightness study**: in `M20_PHONE_STUDY.md`. Flutter draws 8-bit sRGB on Android with no extended range ([flutter/engine#51748](https://github.com/flutter/engine/pull/51748): wide gamut is iOS only), so nothing can lift its UI above SDR white; Android's advice is the headroom, which the user ruled out. The window's brightness while HDR plays, aimed at a ratio through `Display.getHdrSdrRatio` (API 34), would raise the UI without lowering the panel's peak. About a day, with unknowns for the device (whether HyperOS and RedMagic OS honour it during HDR; whether PQ mid-tones hold).
* **Checks**: `flutter analyze` on CI's list, no issues. `flutter test` on CI's list, 531 pass, 4 of them new: the hung service's words on and off the TV; the failure screen's 重试 and 降低画质 taps, a swipe that isn't a tap, and the TV's text; touch 选择画质 (greyed with its reason, 取消 keeps the sheet, 仍要尝试一次 tries once, then a pick); touch 选择解码格式 and 播放信息 under ExoPlayer, and upstream's on mpv. Three existing tests now check the words on and off the TV.
* **For the device pass** (`<phone>`): the failure screen's buttons under upstream's gestures; the touch panels in portrait and landscape; the bar's HDR items.

### [2026-12-06] Milestone M20 (Task `M20.7`): Pinch Zoom Follows the Fingers, and What ExoPlayer Can't Do Says So — Done
* **Status**: ✅ Done in code, on `claude/project-thread-s6rfki` on top of `M20.6`, during the night's unattended work (2026-12-06). No device. A look on `<phone>` and a check on `<physical-tv>` come before it merges: the layer's placement changed on the TV too.
* **Files Changed**: `[MODIFY] lib/tv/tv_exo_view.dart` (the hole's rect through transforms, sent after every frame; `fitsFor`, `fitShown`), `android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt` (`layerRect` by translation and scale), `lib/tv/tv_exo_player.dart` (`refuseScreenshot`), `lib/tv/tv_exo_settings.dart` (mpv's entries marked on a phone), `lib/plugin/pl_player/view/view.dart` and `lib/pages/live_room/widgets/bottom_control.dart` (画面比例's lists), `lib/plugin/pl_player/controller.dart` (`takeScreenshot`), `.github/workflows/tv-checks.yml` (`bottom_control.dart` analyzed), `test/tv_exo_player_test.dart`, `test/tv_exo_hooks_test.dart`; `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Pinch zoom** (decision 5, the user's pick on 2026-12-05): `M20.2` found two faults. The hole sent its unzoomed size, and it sat under a `RepaintBoundary` that a zoom doesn't repaint, so only the 500 ms timer sent. Now the hole sends `MatrixUtils.transformRect` of its box through every transform above it, from a persistent frame callback after each frame, and only when the rect changed. A transformed hole adds its own size (`lw`, `lh`). The bridge keeps the view at that layout size and sets `pivot` 0, `translation` and `scale` to reach the rect, which Android applies to a `SurfaceView`'s surface in step with the frame since Android 7, with no layout pass and no new surface size. A plain move is a translation too. Below Android 7 the old margins stay.
* **Design note**: the TV's layer is now placed by translation instead of margins, at the same place. The picture logic reads the layer where it is on screen, so `M19.1`'s widening should hold, but that is for `<physical-tv>` to show.
* **画面比例 on touch** (`S22`): upstream's menus listed all nine fits; under ExoPlayer the ones a `SurfaceView` can't show were drawn as 自动 under another name. They now list `TvExoView.supportedFits` and show a stored 裁剪 as 自动, as the HUD does since `M17.10`. `bottom_control.dart` now imports `lib/tv`, so it joins CI's analyze list (the hooks test checks that).
* **截图**: the tap said 截图中, then 截图失败. It now says ExoPlayer's picture can't be captured, and a long press makes a 动态截图 (which runs its own mpv and works).
* **mpv's entries on a phone** (`<phone-2>`'s check): kept, as `M20.1` decided, and under ExoPlayer each ends 仅 mpv 内核生效. The list is read when the settings page opens, so after a change of 播放器内核 the marks follow on the next visit.
* **听视频's slow return**: looked at, not changed. With the video track off nothing of the video loads; turning it on restarts both renderers at the position, so the sound waits for the video from its keyframe, and frames decoded late while catching up count as dropped. Loading the video meanwhile would undo what 听视频 saves. `M20.5`'s cover hides the old frame.
* **Checks**: `flutter analyze` on CI's list (now 30 entries), no issues. `flutter test` on CI's list, 538 pass, 7 of them new. The Kotlin compiles in CI.
* **For the device pass**: pinch zoom on `<phone>` (does the picture keep up, and does a fast pinch tear at the edges); 还原屏幕; a route's slide; on `<physical-tv>`, a video, the HUD, a live room and Back, and 图像比例 自动 with a 4:3 video (`M19.1`'s widening), since the layer is placed by translation now.

### [2026-12-06] Milestone M20 (Task `M20.8`): CI Checks Every Changed Upstream File, and the Docs Say What Phones Do — Cloud Parts Done
* **Status**: 🔄 In progress. The parts that need no device are done, on `claude/project-thread-s6rfki` on top of `M20.7`, during the night's unattended work (2026-12-06). The device pass on `<phone>`, `<phone-2>` and `<physical-tv>`, and the user's use for some days, remain.
* **Files Changed**: `[NEW] tool/tv_upstream_hooks.sh`; `[MODIFY] .github/workflows/tv-checks.yml` (the seven files, the step, the full checkout), `test/tv_exo_hooks_test.dart`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/TV_PHONE_REVIEW.md`, `README.md`, `README.en.md`, `CLAUDE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **CI** (`S9`): the review found CI analyzed 18 of the 25 upstream files the fork changed. The list now has all 26 (with `M20.7`'s `bottom_control.dart`). The seven new ones add two infos in `update.dart` (`avoid_slow_async_io`), which don't fail the step. `tool/tv_upstream_hooks.sh` fetches upstream's `main`, takes the merge base with `HEAD`, and fails when a Dart file under `lib/` differs from it but isn't on the analyze list, by name or under a listed folder (`lib/tv`, the thread ripper). It needs the history, so the checkout now fetches it all. Run on this branch before the seven were added, it named exactly them; it passes now. The hooks test checks that the step and the full checkout stay.
* **Design note**: the script compares against the merge base, not upstream's tip, so a new upstream commit that isn't merged yet doesn't count as the fork's change. `tv-sync-build.yml` calls this workflow after its merge, where the merge base is upstream's new tip.
* **Docs** (`S10`): `ARCHITECTURE.md` gains §1.1, the device-and-player table, and §1.2, the 26 upstream files by kind and owner (lemonteaau's Android start-up, fullscreen and audio session hunks kept as they wrote them; the updater the fork's). §2.16 covers phones, `C28` reads "on stage", and `C29` and `C30` are new. The READMEs and `CLAUDE.md`'s opening say phones play on ExoPlayer by default, with 播放器内核 to go back to mpv. `REVIEW.md` keeps its old footprint with a dated follow-up, and the review's §9 says what is built.
* **Checks**: `flutter analyze` on CI's list (37 entries), no errors or warnings, two infos. The hooks test's CI check passes. The full test list passed at `M20.7` (538); only this test changed since.
* **For the device pass**: everything `M20.5`–`M20.7` list, then `<physical-tv>` at 1080p, with 无痕模式 on the user's account.

### [2026-12-06] Task `M21.1`: Where Upstream Assumes One Player

* **Files Changed**: `[NEW] docs/tv/M21_PLAYER_STUDY.md`; `[MODIFY] docs/tv/PLAN.md` (the roadmap row, M21's status, `M21.1`'s result, the size), `docs/tv/PROGRESS.md` (the status rows and this entry).
* **Why now**: the user asked for the night's unattended work in the order M20, M21, M18, M22. M20's last step is its device pass, which needs the user's devices, so `M21.1`, a reading task, came next.
* **What was read**: upstream's controller, view, play button, live room and the pages that read the player, at `9fb0d22`; media_kit's `NativePlayer` and media_kit_video's `SubtitleView` and `SimpleVideo` at the pinned commits; upstream PR 2145 at `d37d0a766`, fetched again; `M12.2`'s record of mpv's freeze.
* **Findings**:
  * Only `PlayOrPauseButton` and `PLVideoPlayer`'s `SubtitleView` keep the player. The live room's size listener, which the review counted, subscribes again after every open. The 25 other reads in 10 upstream files read it at each use.
  * The controller makes a player whenever it has none, so the swap is one hook in `_createVideoController` and upstream's code sets up the new player. Two values need the swap's help: `superResolutionType` and `TvExoPlayer.tryAnywayNext`. The `late final` buffer values are mpv's only and need nothing for a swap.
  * One by one is about 15 upstream lines in 3 files and 1–1.5 days; the stable player (S12) 1.5–2.5 days. Recommended: one by one, with a guard test.
  * The plan per open (S11) works best with the rule run for each stream at the play link and again at the open.
  * The watchdog (S13) can run on a Dart timer, but must never call the stuck mpv again; mpv has no failure screen yet.
* **Size**: about 6–8.5 working days left, from 6.5–11.
* **Checks**: docs only. Line numbers in the study were checked against the code.
* **For `M21.2`** (the user's): the seven questions in the study's §9.

### [2026-12-06] Task `M20.8`: Device Pass for `M20.5`–`M20.7` on `<physical-tv>` and `<phone-2>`

* **Status**: the checks below passed. Pinch zoom by hand, `<phone>` and the user's use for some days remain.
* **How**: the user asked for the pass on 2026-12-06. Dev builds of `fb12bb0` (PR #80), `android-arm` for the TV and `android-arm64` for the phone, built on the user's Mac with the patches applied and reverted after, and installed over the dev app. 1080p and below. On the TV, 无痕模式 was on for the runs and off again after, as found; 适配电视的图像比例「自动」 was on. `<phone-2>` stayed signed out, as found.
* **`<physical-tv>`**:
  * **The layer's place** (`M20.7` places it by translation and scale instead of margins): the same on `M20.4`'s build and this one. A 4:3 video (`BV1gLfYBtES6`): a 1440 × 1080 buffer scaled 1.3333 × 1 to the whole screen, on a hardware overlay. A 16:9 video (`BV1fiHN6zEfx`): 1920 × 1080, no scaling, the whole screen. Fullscreen and the inline box both start at the screen's corner, so the move itself only acts during a page's slide, which wasn't measured.
  * **Back from a live room** (`M20.5`; room at 720p AVC, first frame 1244 ms): the video played again where it paused, on `c2.mtk.avc.decoder` with `hwRender:1, gdec:0`, first frame in 5092 ms.
  * **The uploader's page over the player** (`M20.5`, `S23`): while it covered the player, the video's layer was gone (surface destroyed, decoder released). After Back, a new layer in the inline box, and the video played on from where it was, first frame in 4007 ms.
  * **The failure screen** (`M20.6`): with Akamai and 线程撕裂者 off, a 403, a fresh link, 3 retries in about 30 s, then 视频链接打开失败（HTTP 403），已重试 3 次 / 按确认键重试 · 按下键降低画质（1080P 高清） at fullscreen and only 按确认键重试 inline, as before. Down wasn't pressed. Settings restored.
  * One app process, no crash or ANR; the media service answered in 0.23 s before and 0.14 s after. The TV was put to sleep.
* **`<phone-2>`**:
  * **Back to an earlier video** (`M20.5`): 18 captures over 3 s. Black with the loading icon from 36 ms to 2290 ms, then the video's own picture at 2464 ms; the later video's frame never showed. **Home and back**: the picture was there and moving at the first capture (169 ms), so the decoder was kept.
  * **Touch panels** (`M20.6`): 选择画质 is ExoPlayer's, with 4K and 1080P 60帧 greyed for a signed-out user and the member toast on a tap. 解码格式 lists AVC, HEVC and AV1 with their `c2.qti` decoders, none greyed. 播放信息 is ExoPlayer's (`c2.qti.avc.decoder`, 实测 29.8 fps, 丢帧 0, 首帧 2164 ms). 解码能力 says 本机, never 电视. The failure screen shows 重试 and 降低画质（720P 准高清）; a tap on 重试 retries at once. Settings restored.
  * **ExoPlayer's limits** (`M20.7`): 画面比例 lists 拉伸, 自动, 限制, 4:3 and 16:9 only; 截图's tap shows ExoPlayer 的画面无法截图，长按截图按钮可动态截图; 开启硬解, 硬解模式, 自动同步 and 视频同步 end （仅 mpv 内核生效）; 更多 has no 超分辨率 or flips.
* **Noticed**:
  * On the TV, after a live room and Back, the video page came back inline, not in fullscreen: the room's own Back left fullscreen on the controller the pages share. None of PR #80's files touch fullscreen, so it is most likely as before; not checked on the older build. It belongs with `M21.1`'s list of what the shared controller carries.
  * On the phone, a tap on 重试 also shows the player's controls for a moment (upstream's tap on the player). Minor.
* **Files Changed**: `docs/tv/PLAN.md` (`M20.8`), `docs/tv/PROGRESS.md` (`M20.8`'s row and this entry).

### [2026-12-06] Task `M20.8`: Black Behind the Video, for Pinch Zoom's Trailing Edge

* **Status**: ✅ done, and the user's look passed on 2026-12-06 ("Looks good") on a dev build of `4a432fd` on `<phone-2>`.
* **Why**: the user pinched a fullscreen video on `<phone-2>` (the device pass's build): "It's pretty smooth, though I can see the white borders trailing behind. Maybe make it black would be harder to notice."
* **Cause**: the hole moves with Flutter's frame, and the layer follows a frame later (`C30`). Where the hole already is and the layer isn't, Flutter's see-through surface shows the window under it, whose background is the theme's: `?android:colorBackground`, white on a phone in light mode.
* **What changed**: while Flutter's surface is see-through (a player view is mounted), the activity's content view is black (`behindHole` in `TvExoPlayer.kt`, called from `applyTransparent`); its own background comes back when Flutter is opaque again. A re-created activity starts over. Flutter's UI covers everything outside the hole, so nothing else on screen changes. The same holds for a route's slide, and on the TV.
* **Checks**: a source test in `tv_exo_player_test.dart` keeps the black and its restore in place (views need Android; the user's look is the record). CI compiled the Kotlin and passed. On `<phone-2>`, the same two-finger pinch recorded at about 120 fps showed white bands in 4 and 8 frames on `fb12bb0` (about 6,700 white pixels at worst), and none on `4a432fd`; the picture scales over the same frames. Then the user pinched it by hand.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt`, `test/tv_exo_player_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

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

### [2026-12-08] Task `M20.8`: The Pass on `<phone>`, and Two Fixes From It

* **Status**: ✅ the pass and fixes 1 and 2 are done, and the fixes passed on `<phone>` the same day. M20.8 stays 🔄 for the user's use.
* **The pass** (the user asked for it on 2026-12-08: "Xiaomi connected"; `main`'s phone build at `75fbd46` on `<phone>`, through the user's Mac, signed in with 无痕模式): HDR 真彩 and 杜比视界 still play with 0 dropped frames. No stale frame after Back, a live room, the uploader's page or 听视频. The touch panels, the failure screen's taps, 画面比例, 截图, mpv's notes and an injected pinch (0 bright frames) all as on `<phone-2>`. The Mac opened one 4K video for about 20 s, because the user's saved 默认画质 was 8K 超高清; it set 1080P 60帧 for the run.
* **Gaps**:
  1. Home and back: black for up to 4.2 s, with the sound back at once. `<phone>`'s decoders report `feature-detached-surface` 0, so Media3 doesn't keep them on a detached surface (`M20.5`'s path for phones), the decoder goes with the surface, and the new one waits for the next keyframe. `<phone-2>`'s decoders keep running, which is why its pass showed the picture at once.
  2. The fullscreen bar's 画质 opened upstream's popup: no reasons, no 仍要尝试.
  3. 播放信息 in landscape shows about three rows, and the Mac's swipe didn't scroll it.
  4. Back from 听音频 restarted the video at 0:00.
* **What changed**:
  * **Fix 1** (`TvExoPlayer.kt`, `TvExoRules.kt`, `TvExoLoadControl.kt`): the video renderer records whether its codec took the detached surface. When the last surface goes on a phone whose codec didn't, for a video that is buffering or ready, the next bind seeks to the current position. On phones the load control keeps the frames back to the keyframe before the playing position (`retainBackBufferFromKeyframe`, with the back buffer still 0 and inside the byte cap), so the seek decodes from memory, not from the network. A new open clears the flag, since it starts from its own keyframe. The TV keeps its wait (`M17.6` decision 3, `M19.4`), and so do live rooms. The rule is `TvExoRules.seekOnRebind`.
  * **Fix 2** (`lib/tv/tv_exo_touch.dart`, one `if` in `lib/plugin/pl_player/view/view.dart`): under ExoPlayer the bar's 画质 is a button with the quality's short name that opens the header's 选择画质 sheet, with its reasons and 仍要尝试 (`TvExoTouch.qualityButton`). mpv keeps upstream's popup.
  * **Gap 3**: not a bug. The dialog has upstream's shape (an `AlertDialog` over a scroll view), and a widget test at `<phone>`'s landscape size (3200×1440 at 3.5) shows about 3.5 rows and scrolls to the last one. On the phone, a 120 ms fling and a step-by-step drag (`input motionevent`) scroll it to 服务器; only `adb`'s slow `input swipe` (900–1500 ms) doesn't.
  * **Gap 4**: not ExoPlayer's. The 听音频 page plays on its own mpv whichever player the video page uses, writes its time into the video page's `playedTime`, and on Back the video reopens there through `Media.start`. The page plays the one 备用URL audio link it's given, with no fallback to another host. On `<phone>` it stayed at 00:00 with no sound in four of six tries, under ExoPlayer and mpv alike; in a failing mpv try its 播放信息 showed the link on an Akamai mirror with nothing loaded. The page shows no error, and Back reopens the video at its 0:00. When the link loaded (a cos mirror), Back resumed where the audio was under both players (4:35 → 4:34 on ExoPlayer, about 4:43 on mpv). A fix would change upstream's audio page; not taken.
* **Checks**: `TvExoRulesTest` gains `seekOnRebindOnlyForAPhoneVideoWhoseDecoderWent` (runs in CI, which compiles the Kotlin). `tv_exo_player_test.dart` keeps the seek's wiring; `tv_exo_hooks_test.dart` keeps the `view.dart` hook ahead of upstream's popup; `tv_player_hud_test.dart` checks the button is there only under ExoPlayer, and scrolls 播放信息 at `<phone>`'s landscape size. The TV test lists pass, and CI passed on PR #82.
* **On `<phone>`** (the user asked: "Check the fixes"; a dev build of `c07266a`, 默认画质 at 1080P 60帧 for the run, through the user's Mac):
  * Home and back, playing at 2:11: first frame 226 ms after the return (4.2 s before), sound after 0.73 s. At 3:24: 114 ms, sound 0.33 s. Paused at 3:50: the paused frame at 112 ms, still paused. Each logged `surfaceBound player=true seek=true`, and the position didn't jump (131,451 → 131,456 ms).
  * A live room (720p) logged `seek=false` and showed black until its first frame at 2,447 ms, as before.
  * The fullscreen bar's 画质 opens ExoPlayer's 选择画质 sheet (✓, ⓘ and its toast). A pick of 1080P 高清 reopened at it (first frame 2,075 ms) and saved it as 默认画质, as upstream's popup does; 蜂窝网络画质 didn't change.
* **The user's pinch zoom on `<phone>`** (2026-12-08): "works okay".
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt`, `TvExoRules.kt`, `TvExoLoadControl.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvExoRulesTest.kt`, `lib/tv/tv_exo_touch.dart`, `lib/plugin/pl_player/view/view.dart`, `test/tv_exo_player_test.dart`, `test/tv_exo_hooks_test.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md` (`M20.8`), `docs/tv/PROGRESS.md` (`M20.8`'s row and this entry).

### [2026-12-09] Task `M21.3`: `TvExoPlayer.kt` Split by Concern — In Code

* **Status**: 🔄 The split is in code, on `claude/project-thread-cudlpi`. No device was used yet: a 1080p video and live room on `<physical-tv>` and a phone check it next. The swap waits for `M21.2`. Started the night of 2026-12-09, at the user's ask to go on past M23 while they were away; the split needs none of `M21.2`'s answers.
* **Files Changed**: `[MODIFY] android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt` (1,848 lines to 227), `[NEW] TvExoEngine.kt`, `[NEW] TvExoSurfaceHost.kt`, `[NEW] TvExoCodecProbe.kt` (same folder), `[NEW] android/app/src/test/kotlin/com/example/piliplus/TvExoLayerPlaceTest.kt`, `test/tv_exo_player_test.dart` (the tests that read the bridge's source), `lib/tv/tv_exo_support.dart` (a comment), `docs/tv/ARCHITECTURE.md` (the bridge's entry), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The split** (`S5`; the user's yes on 2026-12-08):
  * `TvExoPlayer.kt` keeps the method channel, each open's generation, `register` and `releaseAll`. It reads an open's arguments into `TvExoEngine.Open` and passes the rest on.
  * `TvExoEngine.kt` has the Media3 player, its renderers (`PlaneVideoRenderer`, `SizedAudioRenderer`), its data sources (`RangeZeroDataSource`, `LiveAccelDataSource`, the live playlist parser), the events, `stats` and the surface it draws into. The generation still changes at the same point of an open, once its media is built and before the player takes it, through a callback.
  * `TvExoSurfaceHost.kt` has the layer: placing, the transform, transparency, `behindHole` and `attach`. It hands each surface to the engine through a small interface, `TvExoSurfaceSink` (`bind`, `lose`, `drop`). The rect-to-transform math is `TvExoLayerPlace.of`, with no Android classes, under JVM tests.
  * `TvExoCodecProbe.kt` has the capability queries: decoders, `supports` and `refusal`, the audio's and the display's capabilities, `socMaker`, and `offMain` with its guard for a hung media service (`R41`).
* **No change in behaviour**: every line of the old file is in one of the four, apart from the plumbing between them (checked line by line). The log keeps one tag, `TvExoPlayer`, so `log.tag.TvExoPlayer` and the tools that read it work as before. The only difference is in calls Dart never makes: a call with a missing argument now fails before it changes anything, where it failed halfway before.
* **Verification**: the app's Kotlin compiles (in the cloud, for the first time: the Android SDK installs there now), with the same warnings as before. The Kotlin tests: 73 pass, the 67 from before and `TvExoLayerPlaceTest`'s 6 (a plain rect, a pinch zoom, Dart's doubles, one axis without its layout size, before Android 7, a hole with no size). The TV list's Dart tests pass, the 6 that read the bridge's source now reading the new files. `flutter analyze` as CI runs it: no errors or warnings.
* **Next**: the device check (a 1080p video and live room on `<physical-tv>` and a phone), then the swap after `M21.2`.

### [2026-12-09] Task `M21.3`: The Split's Device Check — Done

* **Status**: ✅ The split of `TvExoPlayer.kt` (merged as PR 85, `fb25017`) behaves as before on `<physical-tv>` and `<phone-2>`, through a session on the user's computer. `-Pdev` release builds of `fb25017`, 1080p and below. No `TvExoPlayer` error or warning line and no crash on either.
* **Files Changed**: `docs/tv/PLAN.md` (M21's row and status, `M21.3`'s result), `docs/tv/PROGRESS.md` (the row and this entry).
* **`<physical-tv>`** (无痕模式 on for the runs and off again, as found; the media service answered in 0.14–0.27 s before, between and after the runs):
  * `BV1NGZtBwELa`, 1080P+ AVC: `hwRender:1, gdec:0`, first frame 6.9 s (4.2–7.2 s in the night's Impeller runs), played to its end (3:38) under the guard, which stayed quiet; the video layer at 29.9 fps, worst gap 67 ms.
  * A seek with Right on the HUD's time bar, 01:22 to 01:36: the picture back 0.48 s later.
  * 播放信息: AVC High 5, 1920×1080, 实测 29.7, SDR, `c2.mtk.avc.decoder`. 设置 → 解码能力: 视频 13 · 音频 8, the display at 3840×2160 @ 60 Hz with 杜比视界 · HDR10 · HLG · HDR10+, the 直通 list, and the decoders.
  * Back to Home: no black rectangle, and the video layer gone.
  * A live room (720p AVC): `hwRender:1, gdec:0`, first frame 2.2 s, 25.0 fps, worst gap 50 ms; Back to Home clean.
  * The TV was put to sleep afterwards.
* **`<phone-2>`** (signed out): `BV1ytCazxEon` at 1080p AVC on `c2.qti.avc.decoder`, first frame 273 ms; a seek by tap, the picture back 0.12 s later; the same injected pinch zoom as the night before, following the hole and back to 0.75× centred over black, with no bright frame; Home and back, the video moving again by the second capture (178 ms) at the same position; 播放信息 with 丢帧 0; a live room (720p AVC), first frame 1.2 s, 24.9 fps with one 324 ms gap at its start. Back from the live room reopened the video at 4:30, its first frame 2.0 s after the open. Settings as found.
* **Seen again, not new**: on the TV, a first Right with the HUD hidden didn't seek; Right on the time bar did.
* **Next**: the swap, after `M21.2`.

### [2026-12-09] Task `M18.5`: The Spike, the Proxy in Its Own Isolate — Measured

* **Status**: 🔬 Measured on `<physical-tv>`, through a session on the user's computer, and not merged. The spike's code was draft PR 87 (`df41417`, `a441d77`), closed when this entry merged and kept for step 3. It ran ahead of M18's place in the order, while M21 waits for `M21.2`, at the user's ask to push on overnight. The 4K runs had the user's go-ahead (2026-12-09).
* **Files Changed**: `docs/tv/PLAN.md` (M18's row and status, `M18.5`'s result so far), `docs/tv/PROGRESS.md` (the row and this entry). Markdown only.
* **The spike**: `lib/services/thread_ripper/ripper_isolate.dart` runs `RipperRangeProxy`'s loopback server in one long-lived isolate. The players fetch from it directly, so no media bytes cross between isolates. Automatic concurrency stays in the main isolate: the proxy's signals (bytes delivered, activity at most every 100 ms, demand when it changes, slow, pushback, a new session) come back as messages, and the level goes out. The hook in `pl_player/controller.dart` opens a session for each play, falls back to the direct links on an error, and closes it on dispose. `RIPPER_ISOLATE=false` builds the old path for the comparison, and `RIPPER_LOG=true` logs the level. Six tests in `test/thread_ripper_isolate_test.dart` cover the bytes, a closed session, a failed open, the signals both ways, a stale close and a dead isolate.
* **Method**: builds A (`RIPPER_ISOLATE=false`, the proxy on the main isolate) and B (its own isolate) at `a441d77` for `android-arm`, with the M13 frame probe. `BV1NGZtBwELa` with heavy danmaku, two runs of each build at 1080p AVC and at 4K 杜比视界 (`dvhe.08.07` 3840×2160 on `c2.mtk.dvhe.st.decoder`, on the TV's Dolby Vision layer). Every run went through `tool/tv_m17/run.sh`'s guard, which never fired; the media service answered before and after each run, and each start logged `hwRender:1, gdec:0`. 线程撕裂者 as the user has it: on, 自动并发数 on, 海外节点 off. CPU is % of one core over about 56 s, from 15–18 s after the first frame. UI p50 / p90 is `M17.5a`'s measure (the frame's `totalSpan`, the median of the 10 s windows), here over the whole run, about 110 s, since the runs are shorter than `M17.5a`'s. This build has no separate UI thread: Flutter's UI runs on Android's main thread, with the proxy in A.
* **1080p** (from 0:12; no rebuffer in any run):

  | Run | Flutter fps | UI p50 / p90 | Main thread | Dart workers | Raster | App total | First frame | Ripper level |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | A1 | 50.9 | 17.6 / 33.1 ms | 48.3 % | 35.9 % | 23.8 % | 143.9 % | 8.3 s | 16, then 24 and held |
  | A2 | 54.7 | 12.9 / 28.2 ms | 43.2 % | 25.2 % | 26.2 % | 130.5 % | 5.2 s | 16, 12, 8 |
  | B1 | 56.6 | 14.1 / 29.0 ms | 15.4 % | 46.9 % | 28.0 % | 124.3 % | 4.8 s | 16, 12, 8 |
  | B2 | 54.6 | 11.9 / 31.5 ms | 15.2 % | 52.1 % | 26.9 % | 128.4 % | 4.7 s | 16, 12, 8 |

* **4K 杜比视界** (automatic mode climbed 16, 24, 32, 48, 64 in every run and stayed at 64):

  | Run | Start | Flutter fps | UI p50 / p90 | Main thread | Dart workers | Raster | App total | First frame / playing | Rebuffers | Received | Dropped frames |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | A1 | 0:12 | 37.3 | 18.2 / 46.1 ms | 49.7 % | 28.1 % | 20.1 % | 132.3 % | 10.7 / 10.8 s | 6, 15.6 s | not recorded | 0 of 3,272 |
  | A2 | 0:00 | 34.6 | 20.3 / 48.3 ms | 53.6 % | 30.5 % | 18.1 % | 136.8 % | 1.5 / 5.7 s | 4, 13.1 s, all in the video's first 10 s | 17.4 Mbit/s | 0 of 3,547 |
  | B1 | 0:12 | 49.9 | 20.1 / 43.1 ms | 19.5 % | 76.6 % | 29.2 % | 162.5 % | 7.8 / 7.9 s | 7, 13.9 s | 15.5 Mbit/s | 0 of 3,268 |
  | B2 | 0:00 | 51.4 | 14.8 / 40.1 ms | 18.4 % | 60.4 % | 28.7 % | 141.7 % | 1.6 / 7.0 s | 10, 33.1 s | 12.5 Mbit/s | 0 of 2,903 |

  Only A2 and B2 are like for like (both from 0:00, both with 无痕模式 on). 1080p A1 started slowly and held 24 connections, and 4K B1 ran with 无痕模式 off (below).
* **What the numbers say**:
  * **The main thread**: the isolate takes 28–35 points of a core off it, at both resolutions (A 43–54 %, B 15–20 %). That matches `M17.5a`, where the main thread used 50–61 % at 4K with the ripper on and 12 % with it off. A's main thread was never near a full core: its median over 2 s steps was 44–56 %, its highest 64 %.
  * **4K's frame rate**: Flutter draws about 50 frames a second in B against about 35 in A, and B is ahead in all 22 paired 10 s windows. Over the same stretch of video in A2 and B2, B drew 51–53 fps against A's 26–31. Temperature (59 °C), CPU clock, system load, run order and 无痕模式 don't explain the gap; B2 did receive a little less data than A2. At 1080p the difference is small.
  * **UI p50 doesn't show it**: at 4K it is 18.2 and 20.3 ms in A and 20.1 and 14.8 ms in B, so neither build clearly meets the bar of 16.7 ms. `totalSpan` times only the frames that get drawn, and A skips about 15 vsyncs a second, so the same time per frame in B means about 40 % more frames. Every 4K run is under `M17.5a`'s 22.5 ms, partly from M17.6's 100 MB buffer and the shorter runs. Frames over 16 ms measure latency, not drops, and are high at 1080p once Media3's buffer is full and Flutter draws about 60 fps.
  * **The video plays the same**: no dropped frame by the player's count at 4K, 0–4 frames missing on the video plane per run (stalls aside), and the decoder on the plane in every run.
  * **Total CPU isn't lower**: at 4K B's app total is 5 and 30 points higher, most of it raster for the extra frames (9–11 points). At 1080p it isn't higher. The Dart workers' row also holds the garbage collector and the other isolates; A's 25–36 % is that baseline.
  * **Fewer connections don't keep up**: automatic mode reached 64 at 4K in both builds, 15–30 s after the first frame, and never came down. The app received 12.5–17.4 Mbit/s for a stream of about 17, so both builds rebuffered, and A2 and B2 stalled at the same four places in the first 10 s. The TV's Wi-Fi isn't the limit: with the app stopped it measured 116 Mbit/s on one connection, 374 on four and 426 on eight (Cloudflare's speed test). So 4K's limit sits between the app and Bilibili's CDN, not on the main thread, which `M17.5a` blamed. The CDN path alone wasn't measured: the play-link call without an account returned no usable answer.
* **Seen during the runs**:
  * **Two 4K runs played with 无痕模式 off**: 4K B1 and a first A2, which doesn't count, played on the user's account. The run script's tap on 无痕 didn't take, and the script logged the state instead of refusing to play. `BV1NGZtBwELa` is probably in the account's 历史记录 with its position at the end; nothing else changed (no like, coin or favourite). The user was told the same day, and their history was left alone. The script now sets 无痕 with the D-pad, reads it back, and refuses to open a video unless it's on; that stopped one attempt, and the redone A2 and B2 had it on.
  * On 2026-12-09, adb taps on 我的's header icons (无痕, 设置) stopped working on the TV; the D-pad works. Not looked into.
  * Build A logs one `loadError` from the loopback host ("unexpected end of stream") 0.3–0.4 s after Back, because the proxy shuts down before the player. Build B doesn't. Harmless.
  * 无线调试 went off overnight with no TV restart; the user turned it back on.
  * The TV was put to sleep afterwards, with 默认画质 and 无痕模式 as found.
* **Next**: step 2, the user's: whether automatic mode's levels change. Proposed: no change, since B still needs 64 connections at 4K. Then step 3, the build, in M18's place in the order. For `M18.2`: a frame-rate term in the 4K bar, and where between the app and the CDN 4K's throughput is lost.

### [2026-12-09] Task `M18.5`: Step 2, Automatic Mode's Levels — Decided

* **Status**: ✅ Step 2 decided by the user on 2026-12-09: automatic mode's levels stay as they are. No device was used.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.5`'s step 2 and result so far), `docs/tv/PROGRESS.md` (the row and this entry). Markdown only.
* **Why**: in the spike's runs the isolate still needed 64 connections at 4K, the same as the main isolate, and the main thread wasn't what limited the speed (above). So lower levels would only rebuffer more. The other choice put to the user was to find 4K's speed limit first.
* **Next**: step 3, the build, in M18's place in the order, after M21.

### [2026-12-10] Phase 6: M21 Moved After M22 — Decided

* **Status**: ✅ The user's decision, on 2026-12-10. The order is now M20 (its last step the user's own use), M18, M24, M22, then M21. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (the Roadmap's rows for M18, M21 and M22, Phase 6's order, M21's status, `M21.2`'s notes and `M21.5`, M22's status, `M22.4` and its size, M18's status), `docs/tv/PROGRESS.md`.
* **Why** (weighed with the user, 2026-12-10): until M22 makes mpv's upscalers run, rules gain little. mpv draws at the video's own size on Android, so Anime4K's Upscale passes don't run, and sending 番剧 to mpv buys little. A phone already picks its player in 播放器内核 (`M20.4`). The TV plays everything on ExoPlayer and needs nothing from mpv, and mpv on the TV brings back its 4K freeze (M12) and needs the watchdog. M21 is about 7–10.5 working days and about 15 more upstream lines. M18 needs no rules, nor does M22's phone work, since a phone can pick mpv. The one thing that would bring M21 sooner: switching 播放器内核 by hand often on a phone.
* **What moved**: M22's preset on the TV, which needs a rule, joins `M21.5`; `M22.4` keeps the docs. `M21.3`'s first step, the split of `TvExoPlayer.kt`, was already done (PR 85, 2026-12-09), so nothing moves into M18.
* **`M21.2` so far** (2026-12-09 to 2026-12-10), kept in `PLAN.md` so nothing is asked twice: the eight questions (the study's seven and the heap); question 4 and the heap decided, built as `M21.6` and `M21.7`; the user's ask for rules users set, answered with an ordered rule list prefilled with 自动's rules (not decided); and the first question's two designs explained, one by one still recommended against the user's 2026-12-08 yes for the stable player (not decided).
* **Next**: M18. When M21 resumes, `M21.1`'s study is read again against the code of then.

### [2026-12-10] Task `M21.6`: 仍要尝试 for Every Refused Stream — In Code

* **Status**: ✅ In code, ahead of M21's place, at the user's ask on 2026-12-10 (`M21.2`'s question 4, their yes). No device was used.
* **Files Changed**: `[MODIFY] android/app/src/main/kotlin/com/example/piliplus/TvExoRules.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvExoRulesTest.kt`, `lib/tv/tv_exo_support.dart`, `lib/tv/tv_exo_picks.dart`, `test/tv_exo_hooks_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What changes for the user**: Select (or a tap) on any greyed row of 画质 or 解码格式 asks 仍要尝试, where it said only why before for 杜比视界 with no decoder for its profile, a codec with no decoder at all, and an HDR stream the display doesn't report. The question says what a try is likely to do: 没有解码器声明支持，多半无法播放 for a stream no decoder declares, 画面可能不正常 for HDR the display doesn't report, nothing more for a stream only past what its decoder declares. Only the dev test page's cap (`limit`) is never tried.
* **Design notes**:
  * Under a try, `TvExoRules.videoFormatSupport` takes any video stream the renderer would refuse: Media3's "exceeds" as before, its "no decoder" (`FORMAT_UNSUPPORTED_SUBTYPE`), and 杜比视界 with no decoder declaring its profile, Profile 8's base layer past its decoder included. Media3's other answers stand (not a video format, DRM), so the video renderer never claims an audio track. With no decoder, Media3 fails as it starts one, and the open ends on the failure screen as `仍要尝试失败：…`, as any failed try does (`M17.10`).
  * The bridge's `tryable` keeps its meaning, a stream a decoder takes but finds past what it declares. Dart's new `TvExoRefusal.canTry` says whether a try is offered; `TvExoPicks.toTry` still tries a quality's likely codec first, so AV1 with no decoder doesn't go before HEVC past its level (`M19.16`, lead 7).
  * Live rooms are as before: a try is for a video's stream only.
* **Verification**: the Kotlin rule tests, compiled against small stand-ins for Media3 in the cloud: 38 pass, with `tryAnywayLetsEveryVideoRefusalThrough` new and the base-layer test told a try now plays it. CI runs them against Media3. Dart: a new test for which refusals are offered and the question's words; the TV list's tests pass; `flutter analyze` as CI runs it has no errors or warnings.
* **Next**: the user's own use. On `<phone-2>`, which has no 杜比视界 decoder, 杜比视界's 仍要尝试 should end on the failure screen.

### [2026-12-10] Task `M21.7`: ExoPlayer's Buffer Defaults From the Heap — In Code

* **Status**: ✅ In code, ahead of M21's place, at the user's ask on 2026-12-10 (the fresh-start designs' point for `M21.2`, their yes). No device was used: nothing changes on the user's.
* **Files Changed**: `[MODIFY] lib/tv/tv_exo_settings.dart`, `lib/tv/tv_platform.dart`, `test/tv_exo_hooks_test.dart`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAYBACK_PARAMETERS.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What changes**: 缓冲大小's and 直播缓冲大小's defaults are the Java heap less 64 MB where that's under 100 MB and 64 MB, and at least 16 MB. A 128 MB heap gets 64 MB for both, a 96 MB heap 32 MB. Every heap of 164 MB or more keeps 100 and 64, so `<physical-tv>` (192 MB) and `<phone-2>` (256 MB) are unchanged, and a TV that has its values stored keeps them.
* **Design notes**:
  * 64 MB of headroom: about 20 MB of the heap was in use besides the buffer on `<physical-tv>`, whose 192 MB ran out at about 170 MB (`M17.5a`). 16 MB is `M17.7`'s floor.
  * Only defaults. A value the user sets is never clamped, as `M17.6`'s decision 10 has it, and the descriptions still show the heap's limit.
  * On the TV the defaults are seeded into upstream's keys (`C1`), so the heap is now read from the bridge before the seed at start, where it was read just after it. 重置所有设置 and 导入设置 seed again with the same sizes. On a phone, ExoPlayer's own keys default to the same sizes; mpv's keys are upstream's, as before.
* **Verification**: new tests for the sizes from the heap, the TV's seed on a 96 MB and a 192 MB heap, and a phone's defaults with the user's own value kept. The TV list's tests pass; `flutter analyze` as CI runs it has no errors or warnings.
* **Next**: nothing on the user's devices.

### [2026-12-10] Before M18: Both Upstreams Checked, and a Release

* **Status**: ✅ Done. The user asked for an upstream sync and a release before the next task (2026-12-10). Markdown only.
* **PiliPlus**: `bggRGjQaUbCoE/PiliPlus`'s `main` is still `217fb54f5` (Release 2.2.1, 2026-11-14), already in the fork's `main`. Nothing to merge. Its `dev` branch is still `15eed2d` (2026-11-02). `M19.13`'s `V24` still waits for upstream's fix of the 粉丝团 cast.
* **The thread ripper**: MrTangLuyao/Bilibili-thread-ripper went from 2026.12.1.1 to 2026.12.9.1 (`4509919`, with canary 2026.12.7.1). Nothing to port.
  * The release changes how the full takeover (`native-mse-player.js`) switches quality on the web page: only the video track is swapped, at the next segment, keeping the audio track and the position. `range-core.js` only gained that switch's setting, `smoothQualitySwitch`. Here PiliPlus switches quality itself, and the Dart proxy opens a session for each quality, so nothing applies.
  * `cdn-resolver.js`, `idm-downloader.js`, `live-core.js` and `live-hook.js` didn't change. The rest (the settings panel, the diagnostic report, the page hook) is for the web page only.
* **How it was checked**: `git diff 8e7e7e6..4509919` on the ripper's `src/`; the fixtures generated again from `4509919` with `tool/generate_ripper_resolver_fixture.cjs` are byte-for-byte the same as `test/fixtures/ripper_*.json`. No code changed.
* **Release**: `tv-release.yml` run on `main` after this merge, the first since `v2.2.1-fork.6247` (2026-12-06). It is the first release with `M20.4` (ExoPlayer by default on phones, 播放器内核), and it also carries `M20.5`–`M20.8`, `M23` (the dead links and Impeller), the split of `TvExoPlayer.kt`, `M21.6` and `M21.7`.
* **Files Changed**: `docs/thread-ripper.md`, `docs/tv/PROGRESS.md`.

### [2026-12-10] Task `M18.1`: The Session's Runs — Planned

* **Status**: 🔄 Started 2026-12-10, on the user's ask to start the next task after the upstream sync and release. No device was used. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (M18's status, `M18.1`'s marker and the session's runs), `docs/tv/PROGRESS.md` (the row and this entry).
* **The baseline's build**: `main` as released on 2026-12-10, after the upstream check above (nothing came in), the build the user watches, not M17's. Since M17 the app moved to Impeller (`M23.2`), the buffer's defaults come from the heap (`M21.7`, unchanged on `<physical-tv>`), the ripper answers dead links at once (`M23.1`), and `TvExoPlayer.kt` was split (`M21.3`). The plan's "M17 build" reads as this one.
* **The runs**: eleven frame runs (1080p and 4K 杜比视界 with danmaku off and heavy, the ripper on and off, the HUD shown with D-pad steps, HDR 真彩, and 10 minutes each of 4K60 AVC and AV1) and seven waits (a start from 0:00 and at a resume position, 4K's start, a seek outside the buffer, a quality switch, a live room, and a wake after a short sleep), each three times. One run on `<phone>` when it's plugged in. Moderate danmaku isn't a run of its own, since off and heavy bracket it and `M18.4` measures each setting.
* **Already measured on this code**: `M23.2`'s two Impeller runs of 4K 杜比视界 with heavy danmaku and the ripper on (2026-12-09: 27.6–28.6 fps, UI p50 19.3–19.7 ms, main thread 55–57 %, first frame 1.4 s, three rebuffers in the first 10 s). F6 repeats them like for like on the released build.
* **Next**: the user's list of what feels slow, turned into steps in the plan; the user's go-ahead for the runs above 1080p; then the session on the user's computer once that release is out.

### [2026-12-11] Task `M18.1`: The Baseline on `<physical-tv>` — Measured

* **Status**: 🔬 Measured on `<physical-tv>`, signed in with 无痕模式 on, through a session on the user's computer, from 14:55 to 17:12 local time. The user's go-ahead covered the runs above 1080p ("TV's free, go ahead", answering an ask that named them). `<phone>` wasn't plugged in, so its run waits. The user's list of what feels slow hasn't come yet. No code changed.
* **Files Changed**: `docs/tv/PLAN.md` (M18's row and status, the "what is known" table's `M18.1` column, `M18.1`'s marker and result), `docs/tv/PROGRESS.md` (the row and this entry).
* **Method**: a `-Pdev` `android-arm` build of `main` at `4628315` (the code of the 2026-12-10 release, `fae84be`) with M13's probe (`tool/tv_m13/logging.patch`), installed over the signed-in dev app. 无痕模式 set with the D-pad and read back before every video. Every run but W7 through `tool/tv_m17/run.sh`'s guard, which never fired; every decoder start `hwRender:1, secure:0, gdec:0`; the media service answered in 0.13–0.21 s between runs. The TV ran at 54–62 °C. 线程撕裂者 as the user has it (on, 自动并发数 on) unless the run says off. Flutter fps and UI p50 / p90 are the probe's, over the whole run, with the fps of the 60 s CPU window in brackets. CPU is % of one core over that window; "ExoPlayer" is all its threads, "Codec" includes binder and audio.
* **Frames** (`BV1NGZtBwELa` for 1080p and 杜比视界; the HUD hidden unless it says shown):

  | Run | Flutter fps | UI p50 / p90 | Over 16 ms | Main | Raster | Dart workers | ExoPlayer | Codec | App total |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | F1 1080p, danmaku off | 2.6 (2.6) | 9.0 / 17.9 ms | 14 % | 35.7 % | 0.5 % | 23.1 % | 12.3 % | 11.9 % | 87.7 % |
  | F2 1080p, heavy | 43.8 (43.5) | 13.5 / 29.5 ms | 36 % | 51.5 % | 14.4 % | 38.3 % | 13.4 % | 13.9 % | 140.7 % |
  | F3 1080p, heavy, ripper off | 59.1 (59.6) | 11.0 / 26.5 ms | 30 % | 13.3 % | 18.4 % | 0.0 % | 12.4 % | 12.5 % | 64.1 % |
  | F4 1080p, heavy, HUD shown, D-pad | 40.9 (37.4) | 18.7 / 39.5 ms | 48 % | 50.8 % | 16.8 % | 34.9 % | 13.3 % | 14.0 % | 138.4 % |
  | F5 4K 杜比视界, danmaku off | 3.7 (2.5) | 11.0 / 30.4 ms | 25 % | 54.7 % | 0.9 % | 34.1 % | 13.1 % | 11.9 % | 120.1 % |
  | F6 4K 杜比视界, heavy, run 1 | 29.0 (26.9) | 20.9 / 57.0 ms | 52 % | 55.5 % | 10.3 % | 30.3 % | 14.1 % | 14.6 % | 133.5 % |
  | F6 run 2 | 33.6 (31.3) | 12.4 / 43.6 ms | 40 % | 51.4 % | 11.5 % | 29.2 % | 13.0 % | 12.9 % | 126.5 % |
  | F7 4K 杜比视界, heavy, ripper off | 59.2 (59.7) | 10.8 / 15.3 ms | 12 % | 15.9 % | 18.7 % | 0.0 % | 19.2 % | 14.2 % | 76.2 % |
  | F8 4K 杜比视界, heavy, HUD shown, D-pad | 22.9 (22.3) | 26.5 / 68.2 ms | 68 % | 55.3 % | 11.0 % | 28.0 % | 13.7 % | 12.5 % | 128.8 % |
  | F9 4K HDR 真彩 (`BV1uV4y1d7K2`), heavy | 46.1 (45.6) | 15.2 / 38.0 ms | 39 % | 36.6 % | 13.9 % | 22.9 % | 20.1 % | 30.4 % | 131.6 % |
  | F10 4K60 AVC (`BV1kMxM6FECM`), 10 minutes | 29.9 (12.6) | 17.0 / 69.2 ms | 37 % | 49.0 % | 6.4 % | 21.3 % | 21.3 % | 31.6 % | 136.4 % |
  | F11 4K60 AV1, the same video, 10 minutes | 48.7 (44.8) | 10.2 / 23.0 ms | 17 % | 32.6 % | 14.2 % | 14.2 % | 16.7 % | 29.7 % | 114.2 % |

  | Run | First frame / playing | Rebuffers | Dropped by the player | Video layer | Java heap / GPU / PSS | Received |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | F1 | 2.2 / 2.4 s | 1, 0.8 s | 0 of 2,316 | 30.0 fps | 107 / 76 / 253 MB | 17.6 Mbit/s |
  | F2 | 2.5 / 2.7 s | 1, 8.0 s | 0 of 2,178 | 29.9 fps | 92 / 101 / 255 MB | 18.3 Mbit/s |
  | F3 | 2.2 / 2.3 s | 0 | 0 of 2,391 | 30.0 fps | 116 / 102 / 261 MB | 7.8 Mbit/s |
  | F4 | 2.4 / 2.6 s | 0 | 0 of 2,676 | 29.9 fps | 98 / 103 / 259 MB | 16.8 Mbit/s |
  | F5 | 2.8 / 3.4 s | 3, 8.6 s | 0 of 2,218 | 30.1 fps | 67 / 76 / 235 MB | 23.2 Mbit/s |
  | F6 run 1 | 2.8 / 6.1 s | 3, 7.2 s | 0 of 2,171 | 28.8 fps | 32 / 101 / 203 MB | 19.2 Mbit/s |
  | F6 run 2 | 3.0 / 6.3 s | 3, 9.6 s | 0 of 2,120 | 25.4 fps | 32 / 102 / 201 MB | 17.0 Mbit/s |
  | F7 | 5.7 / 6.3 s | 0 | 0 of 2,424 | 30.1 fps | 117 / 101 / 263 MB | 22.9 Mbit/s |
  | F8 | 2.7 / 14.1 s | 4, 8.4 s | 0 of 2,275 | 26.5 fps | 37 / 99 / 213 MB | 19.0 Mbit/s |
  | F9 | 5.5 / 5.5 s | 4, 11.6 s | 2 of 4,188 | 42.1 fps, 8.5 % long | 38 / 98 / 187 MB | 10.8 Mbit/s |
  | F10 | 2.6 / 3.2 s | 3, 11.0 s | 188 of 35,331 | 57.1 fps, 4.5 % long | 40 / 96 / 225 MB | 15.3 Mbit/s |
  | F11 (its AV1 part) | 2.5 / 3.0 s | 3, 21.5 s | 7 of 36,814 | 56.3 fps, 4.7 % long | 72 / 100 / 253 MB | 8.5 Mbit/s |

  * The video layer stayed composed by the hardware (`DEVICE`) in every sample: `V0_BT709`, `0x10860000` for 杜比视界, `BT2020_ITU_PQ` for HDR 真彩. "Long" intervals mean something only at 60 fps.
  * F1 and F5's few frames are an idle UI: Flutter draws only when something changes.
  * With the buffer full (the second CPU window, from about 9 minutes): F10 57.1 fps, UI 12.4 / 21.0 ms, main 20.5 %, total 97.9 %; F11 58.0 fps, UI 10.2 / 19.0 ms, main 17.0 %, total 82.8 %. `M17.12` had AVC at 56.6 fps on the layer with 5.7 % long, AV1 at 58.1 fps with 3.3 %.
  * F11 opened in AVC, which 首选解码格式 lists first, and was switched to AV1 in the HUD's 解码格式 at 83.5 s (not saved). Its rebuffers: 11.5 s at the AVC start, 3.2 s at 13 s, 6.8 s at the switch.
  * D-pad steps (`tool/tv_m13/steps.py`; total is from Android's key event to the raster of the frame with the ring):

    | Run | Steps | Work p50 / p90 / p99 | Total p50 / p90 / p99 / max | Input |
    | :--- | :--- | :--- | :--- | :--- |
    | F4 | 90 | 17.2 / 26.7 / 34.7 ms | 64.3 / 110.8 / 148.3 / 152.0 ms | 26.9 ms |
    | F8 | 84 | 16.2 / 27.5 / 42.8 ms | 96.4 / 167.0 / 231.2 / 233.5 ms | 47.4 ms |

* **Waits** (three each, the median and the range; timed from the TV's shell clock just before the `am start` or the key, which reaches the app in about 0.04 s):

  | Wait | Ripper on: first frame / playing | Ripper off: first frame / playing |
  | :--- | :--- | :--- |
  | W1 1080p from 0:00 | 2.40 (2.25–2.54) / 2.60 (2.47–2.69) s | 1.95 (1.87–6.09) / 2.15 (1.97–6.44) s |
  | W2 1080p at a resume position, 1:30 | 7.86 (7.29–7.88) / 8.00 (7.45–8.13) s | 2.84 (2.81–6.86) / 3.15 (3.05–7.14) s |
  | W3 4K 杜比视界 from 0:00 | 2.64 (2.45–2.71) / 6.19 (5.91–6.71) s | 2.05 (1.96–5.89) / 2.74 (2.50–6.43) s |
  | W4 a seek of −10 s, 1080p | 1.87 (1.03–3.62) / 2.81 (2.04–3.79) s | — |
  | W4 a seek of −10 s, 4K 杜比视界 | 4.41 (2.56–5.76) / 4.64 (3.33–7.14) s | — |
  | W5 1080p to 杜比视界 | 5.89 (5.52–8.67) / 8.14 (6.37–10.30) s | — |
  | W5 杜比视界 to 1080p | 4.77 (4.38–5.89) / 5.10 (4.70–6.96) s | — |
  | W6 live room 7734200 | 1.62 (1.18–2.28) / 1.69 (0.93–2.33) s | — |
  | W7 the wake, to the picture | 4.18 (4.09–4.21) s | — |
  | W7 Play to playing | 0.07 (0.07–0.14) s; the picture moving after 4.42 (0.07–4.96) s | — |

  * The high end of each ripper-off range is the first open in a fresh process (below).
  * W4: the player saw each key in 0.07–0.30 s. Media3 keeps no back buffer, so every −10 s seek is outside it.
  * W5: this video has no 1080P 60帧, so 1080p was 1080P 高码率. Its first open was AVC; every switch back came as HEVC.
  * W6 measured 720p: with 无痕模式 on, a live room's play URL is asked for anonymously and gets only 超清 720p AVC FLV, not 原画.
* **What the numbers say**:
  * **The ripper is most of the UI's cost.** With heavy danmaku it takes the main thread from 13–16 % to 51–56 % of a core, and Flutter from about 59 frames a second to 23–44. At 4K 杜比视界, UI p90 goes from 15.3 ms with it off to 44–57 ms with it on. Dart's worker threads, which M17 couldn't explain, are the ripper's: 0 % with it off. `M18.5`'s isolate took 28–35 points of a core off the main thread in its spike.
  * **On this network the ripper is slower than direct.** At 4K 杜比视界 it received 17–19 Mbit/s and rebuffered 3–4 times a run (7–12 s), so the buffer never filled (the Java heap stayed at 32–40 MB); direct received 22.9 Mbit/s and didn't rebuffer. With it, a start at a resume position takes 7.9 s against 2.8 s direct, and 4K plays 6.2 s after Select against 2.7 s. In `M17.5a` direct stalled at 4K; why it doesn't now isn't known.
  * **4K60 AVC against AV1**: AVC costs the UI more only while the buffer fills, when the ripper fetches its larger stream (15.3 against 8.5 Mbit/s). Full, both draw 57–58 frames a second. AVC dropped 0.53 % of its frames, AV1 0.02 % (`M17.12`: 0.18 % and 0.06 %).
  * **Idle frames are few**: 2.6–3.7 a second with danmaku off and the HUD hidden. Danmaku is what makes frames.
  * **D-pad steps in the player** take 64 ms to the ring at 1080p and 96 ms at 4K 杜比视界 (p50), up to 231 ms, with the ripper on.
* **Seen during the runs**:
  1. **After a wake, the picture stood still after Play**: 2 of 3 times, the sound started at Play and the picture stayed for 4.4 s and 5.0 s, logged by the player as no frame, then frames again. The wake's recording shows it. In one wake the ripper's loopback load timed out just as the TV woke.
  2. **Direct's first open meets 403s**: every first ripper-off open in a fresh process (W1–W3 off and F7, not F3) got 4–7 refusals from `upos-hz-mirrorakam` and reopened on another host, about 3.5–4 s. Later opens went straight to a working host (`TvExoHosts`, `M19.4`).
  3. **Ripper on**: F8 played 11 s after its first frame, and F2 rebuffered 8 s at 3.6 s after a `SocketTimeoutException` on the loopback.
  4. Google TV's launcher was on top for a moment after each adb wake, and the app came back by itself.
* **Deviations**: W7 ran without `tool/tv_m17/run.sh`, whose sampler sends a wake key every 30 s; its decoders were checked by hand, the media service answered before and after, and the TV read as asleep 5 of 5 times in each run. The first F4 is void (the HUD hid before the key loop, so Left and Right seeked; the driver was fixed and F4 run again). A first F11 is void (the launcher was on top, so the 无痕 check refused to play).
* **Left as found**: 弹幕开关 on; 默认画质 back to 1080P 60帧 (W5's picks had saved 1080P 高码率); 线程撕裂者 on; 首选解码格式 unchanged, all read back. The clean build of the same commit reinstalled over the probe build; 无痕模式 off at the app's start, as found; the TV asleep. Logs and drivers stay on the user's computer.
* **Next**: the user's list, each item timed; the `<phone>` run when it's plugged in. Then `M18.2`: the traces, and with the user the bar and the order of `M18.3`–`M18.5`. A question it brings: with the ripper slower than direct on this network and most of the UI's cost, whether 线程撕裂者 should stay on by default (it is on every device), or on for some streams only, which is the user's call. *(Answered the same day, below: it stays on.)*

### [2026-12-11] Task `M18.1`: 线程撕裂者 Stays On — Decided

* **Status**: ✅ The user's decision, on 2026-12-11. Markdown only. No device was used.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.1`'s result), `docs/tv/PROGRESS.md` (this entry).
* **The decision**: 线程撕裂者 stays on. The user: "Ripper has to be on, it's the only possible method to prevent vids from buffering every second." The direct runs of 2026-12-11 (14:55–17:12 local time) didn't rebuffer, so the network the user meets varies by time of day, and the afternoon's numbers don't speak for the evenings.
* **What it changes for M18**: the ripper's cost is fixed in the ripper, not by turning it off. `M18.5`'s isolate takes its work off the main thread, and `M18.3` looks at its slow starts (7.9 s at a resume position, 6.2 s before 4K plays). Turning it off by default, or for some streams, isn't a candidate for `M18.2`. Direct's runs stay in `M18.1`'s table as the measure of what the ripper costs.
* **Next**: as before: the user's list, the `<phone>` run, then `M18.2`.

### [2026-12-11] Task `M18.1`: The User's Concern, the TV's CPU — Done

* **Status**: ✅ Done, on 2026-12-11. Markdown only. No device was used beyond the session above.
* **Files Changed**: `docs/tv/PLAN.md` (M18's row and status, `M18.1`'s marker, the user's list, the `<phone>` run, a note on the Kotlin ripper), `docs/tv/PROGRESS.md` (the row and this entry).
* **The user's list**: one concern, the TV's CPU. "My main concern is on the TV, since the CPU is relatively weak. Both the ripper, the heavy danmaku, and the decode, all compete for the CPU resource and making everything essentially slow." Phones and tablets with weaker CPUs can see the same, usually less.
* **What the session says about it** (`<physical-tv>`: 4 × Cortex-A73, 32-bit; CPU as % of one core, from the runs above):

  | Share | How it's read | At 4K 杜比视界, heavy danmaku |
  | :--- | :--- | :--- |
  | The app in all | F6 | 127–134 %, about 1.3 of 4 cores |
  | The ripper | the main thread and Dart's workers, ripper on (F5, F6) against off (F7) | about 60–80 %: the main thread 51–56 % against 16 %, and Dart's workers 28–34 % against 0 % |
  | Danmaku | raster with danmaku off (F5, 0.9 %) and heavy (F6, 10–12 %; F7 at 59 fps, 19 %), and the UI's share of the main thread | about 10 % at the 29–34 fps it gets with the ripper on; 20–30 % at full frame rate |
  | The player | ExoPlayer's threads and the codec, binder and audio threads (the decoder itself is hardware) | 27–29 %; 50–53 % for HDR 真彩 and 4K60 AVC (F9, F10) |

  * Where they collide is one thread: the ripper's proxy and danmaku's frame building both run on Flutter's UI thread, which is Android's main thread on this build. So the frame rate falls to 23–44 fps while the app is far from using all four cores.
  * `M18.5`'s spike moved the ripper off that thread and gave back the frames, but didn't lower the app's total. So for the CPU itself, `M18.2` adds two questions: where the ripper's cycles go (the trace), and whether the ripper in Kotlin would cost less on this TV. The second waits for `M18.6`'s benchmark of Dart's HTTP against the JVM's, and is the user's call; the plan had set it aside.
* **The `<phone>` run** (S15) moves to `M18.2`'s session: `<phone>` wasn't plugged in on 2026-12-11, and the user's concern is the TV.
* **Next**: `M18.2`, the traces and the bar, with the user. It needs a session on `<physical-tv>` when the TV is free.

### [2026-12-11] Task `M18.2`: The Trace Session — Planned

* **Status**: ⏳ Planned, after `M18.1` closed. Markdown only. No device was used. The session waits for a free TV and the user's go.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.2`'s session), `docs/tv/PROGRESS.md` (this entry).
* **The runs**: system traces of 4K 杜比视界 with heavy danmaku with the ripper on and off (T1, T2), of 4K60 AVC and AV1 (T3, T4), and a profile build's Dart CPU profile of the ripper on the main isolate (P1). The `<phone>` run from `M18.1`, if it's plugged in.
* **Why the Dart profile**: `M18.5`'s isolate gave back the frames but not the CPU, and the user's concern is the TV's CPU. So `M18.2` attributes the ripper's 0.6–0.8 of a core to its functions and to native code, where a system trace on a release build can't see past `libapp.so`.
* **A question for the user**: whether `M18.6`'s benchmark (Dart's HTTP client against the JVM's on the TV) runs in this session, ahead of `M18.5`'s build, since its answer could change where the ripper lives (B1).
* **Next**: the user's answer on B1, and their go for the session.

### [2026-12-11] Task `M18.2`: Where the Time Goes — Measured

* **Status**: 🔬 Measured on `<physical-tv>` through a session on the user's computer, on the user's go ("TV is free"), from about 19:30 local time; the session stopped once on a usage limit and went on at the user's "continue". The gate is the user's. `<phone>` wasn't plugged in, so its run waits again. 线程撕裂者 stayed on except in T2, a measure.
* **Files Changed**: `[NEW] tool/tv_m18/bench.patch`, `tool/tv_m18/bench.py`; `[MODIFY] docs/tv/PLAN.md` (M18's row, `M18.2`'s marker, result and proposals, `M18.5`'s result corrected, the note on a Kotlin ripper), `docs/tv/PROGRESS.md` (the row and this entry).
* **Method**: the release `-Pdev` `android-arm` build of `main` at `71aecb5` (the code of the 2026-12-10 release) with M13's probe for T1–T4; a `-Pdev` profile build of the same commit for P1; the release build with `tool/tv_m18/bench.patch` and `--dart-define=M18_BENCH=true` for B1 (it built with no fix). Every playback run through `tool/tv_m17/run.sh`'s guard, which never fired; `hwRender:1, gdec:0` at each start; the media service answered between runs. 无痕模式 on and read back before every video. T1–T4 are `perfetto` traces of 30 s from 15 s after the first frame (scheduling, frequency, `atrace` gfx, view, dalvik, binder, sched); call-stack sampling was accepted but every sample skipped, since the release app isn't profileable. P1 is 30 s of Dart CPU samples of the main isolate on T1's run. B1 fetches 48 MB of `BV1NGZtBwELa`'s 杜比视界 stream per run from the four hosts that answered (of eight tried), twice each way, before the player opens; CPU is the process's, less an idle baseline (0.02 s in 10 s).
* **T1–T4** (main and raster: % of a core running / waiting for a core / sleeping; the whole TV out of 400 %, the session's own tools included, 33–52 %):

  | Trace | Whole TV | App | Main | Raster run / wait | Dart workers | Flutter fps | surfaceflinger |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | T1 4K 杜比视界, heavy danmaku, ripper on | 316 % | 144 % | 56 / 32 / 12 | 11 / 14 | 33 % | 25 | 38 % |
  | T2 the same, ripper off | 290 % | 100 % | 17 / 11 / 72 | 24 / 24 | 0 % | 60 | 50 % |
  | T3 4K60 AVC, stalling | 352 % | 142 % | 45 / 43 / 12 | 9 / 15 | 18 % | 18 | 38 % |
  | T3 4K60 AVC, buffer full | 351 % | 141 % | 40 / 41 / 20 | 10 / 19 | 16 % | 24 | 42 % |
  | T4 4K60 AV1, filling | 344 % | 142 % | 44 / 38 / 18 | 10 / 17 | 20 % | 22 | 38 % |
  | T4 4K60 AV1, about full | 325 % | 129 % | 32 / 28 / 40 | 15 / 24 | 16 % | 44 | 45 % |

  * The main thread and the Dart workers, which do the TLS work, run at nice −10; the raster thread at −5; surfaceflinger, its RenderEngine, the decoder's queue thread and the hardware composer are real-time. What takes the main thread's core while it waits: the Dart workers (about 46 ms a second), surfaceflinger and RenderEngine (about 60 ms a second), then the decoder, the composer, the TV's picture processing and audio.
  * From Java, the main thread spends 4–7 ms a second in the player's channel calls and 2–9 ms in frame callbacks; the rest is Dart. The app's decoder plumbing (codec loops, binder, audio) takes 35–41 % of a core at 60 fps.
  * No frequency change in any trace: 1.8 GHz throughout.
  * In T3 the Wi-Fi carried 7–17 Mbit/s. Flutter went from about 12 fps to 31–39 whenever the buffer filled and the ripper went idle; T4 the same, 10–19 fps filling and 46–55 full.
* **P1, the main isolate's Dart time** (40 % of a core):

  | Group | Self time |
  | :--- | :--- |
  | dart:io HTTP, sockets and TLS | 32.3 % |
  | Async machinery (futures, streams, timers) | 26.0 % |
  | VM and native code with no Dart caller | 17.6 % |
  | Flutter building frames | 12.7 % |
  | The ripper's own code (`range_proxy`, `cdn_resolver`, `auto_concurrency`) | 6.3 % |
  | Danmaku | 0.7 % |
  | Other | 4.3 % |

  * By what is on the stack: about 84 % network, 12.8 % frames, 2.7 % danmaku.
  * Largest by self time: `SendPort._sendInternal` 13.9 % (each step of the TLS filter is a message to the IO service), socket reads 8.1 %, socket writes 3.5 %, opening connections about 6 % (new connections 2.7 %, TLS handshakes 2.0 %, `SecureFilter.connect` 1.3 %). By inclusive time: `_RawSecureSocket._tryFilter` 28.1 %, the microtask loop's future chains about 55 %, stream adds 17 %, `drawFrame` 11 %. The ripper's largest are `_serve` 6.1 % and `_attempt` 5.9 %.
* **B1** (`tool/tv_m18/bench.py`; medians of two runs; "cores" is CPU less the idle baseline over the run's time):

  | Mode | Connections | Mbit/s | CPU s per MB | Cores | Main thread | JVM threads | Failures |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | Dart's `HttpClient`, main isolate | 16 | 51.5 | 0.175 | 1.08 | 0.60 | 0 | 0 |
  | the same | 64 | 61.5 | 0.164 | 1.20 | 0.71 | 0 | 1 |
  | The JVM's `HttpURLConnection` | 16 | 55.9 | 0.040 | 0.26 | 0.00 | 0.23 | 0 |
  | the same | 64 | 96.2 | 0.041 | 0.47 | 0.01 | 0.41 | 0 |
  | The ripper, read over loopback by the JVM | 16 | 19.1 | 0.249 | 0.56 | 0.33 | 0.02 | 0 |
  | the same | 64 | 18.5 | 0.330 | 0.73 | 0.45 | 0.02 | 0 |

  * The runs (Mbit/s, CPU s per MB): Dart 16: 46.7 and 56.3, 0.171 and 0.179; Dart 64: 66.1 and 57.0, 0.164 and 0.163; JVM 16: 50.6 and 61.2, 0.043 and 0.037; JVM 64: 102.6 and 89.7, 0.041 and 0.040; ripper 16: 22.9 and 15.4, 0.225 and 0.273; ripper 64: 18.0 and 19.0, 0.350 and 0.310.
  * The hosts that answered were the `bos`, `08c`, `bd` and `cos` nodes; four others timed out at 6 s.
* **What the numbers say**:
  * **The ripper's cost is Dart's HTTPS, on the main thread**: about 84 % of the main isolate's Dart time is the network, and the thread waits for a core a third of the time. Danmaku and decoding cost little next to it.
  * **The JVM is about four times cheaper per MB** for the same bytes, and puts none of it on Flutter's thread.
  * **The ripper's pipeline is capped near 20 Mbit/s on this TV**, though the CDN gives plain fetches 50–100, and plain Dart fetches 47–66. This corrects `M18.5`'s spike, which put 4K's limit between the app and the CDN. It's why 4K rebuffers while the buffer fills; where in the pipeline the cap comes from isn't measured.
  * **The whole TV**: its home screen alone keeps about 1.4 of the 4 cores busy. With 4K 杜比视界 and the ripper on the TV runs at about 3.0–3.2 cores, 4K60 at 3.4–3.5; the ripper costs 0.7–1.1 cores across the system.
* **Seen during the runs**: with the ripper on, 3–4 rebuffers of 2.7–3.9 s in T1's first 30 s and 8 (18 s in all) in T3's first 100 s, then none; T2, ripper off, none in 70 s (one run each). surfaceflinger's RenderEngine used 7–8 % in every run, so some layer is composed by the GPU; the guard shows it isn't the video's. Another app ran in the background at about 3 %. The TV's own log output costs about 10 % of a core while the guard records. T4 and P1 took three tries each (the HUD hid during a focus check; the profiler's service line rotated out of the log); no stray Select.
* **Left as found**: the clean release build reinstalled; 默认画质 1080P 60帧; 线程撕裂者 on, 首选解码格式 and the rest of 音视频设置 as found, read back; 弹幕开关 on; 无痕模式 off at the app's start; the TV asleep. Traces and logs stay on the user's computer.
* **Next**: the gate, with the user (`PLAN.md`, `M18.2`'s proposals): where the ripper lives (a Kotlin service recommended), the bar, `M18.3` only if, `M18.4` dropped.

### [2026-12-12] Task `M18.2`: The Ripper Moves to Kotlin — Decided

* **Status**: ✅ The user's choice at `M18.2`'s gate, on 2026-12-12 (a card): one ripper service in Kotlin. The bar, `M18.3` and `M18.4` are still to confirm. Markdown only. No device was used.
* **Files Changed**: `docs/tv/PLAN.md` (M18's row, status and size, `M18.2`'s marker and proposals, `M18.5` rewritten for Kotlin, a note in `M18.6`), `docs/tv/PROGRESS.md` (the rows and this entry).
* **Why**: the user's concern is the TV's CPU. `M18.2` found the ripper's cost is Dart's HTTPS on Flutter's thread, and the JVM fetched the same stream for a quarter of the CPU per MB, off that thread and with no cap near 20 Mbit/s. A Dart isolate would have given back the frames and kept the CPU and the cap.
* **What changes**: `M18.5` builds the ripper as one Kotlin service with a loopback server for ExoPlayer and mpv: its hosts, automatic concurrency (levels unchanged), the range engine on the JVM's HTTP client, the server, the Dart hooks behind one object (`S14`), and the Dart tests' cases as Kotlin tests. The Dart ripper stays until the Kotlin one passes its device check, then goes by the user's call. `M18.6` moves `TvLiveAccel.kt` into the same service, with no Dart port. About 6–9 days for `M18.5` and 1–2 for `M18.6`.
* **Next**: the user confirms the bar, `M18.3` (only if) and `M18.4` (dropped); then `M18.5`'s build, which needs no TV until its device check.

### [2026-12-12] Task `M18.2`: The Bar, `M18.3` and `M18.4` — Done

* **Status**: ✅ Done, on 2026-12-12: the user confirmed the rest of the gate as proposed (a card). Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (M18's row, the bar, `M18.2`'s marker and gate, `M18.3`'s and `M18.4`'s markers), `docs/tv/PROGRESS.md` (the rows and this entry).
* **Decided**:
  * **The bar**, on `<physical-tv>` with the ripper on: at 4K 杜比视界 with heavy danmaku, Flutter at 50 fps or more, UI p90 under 25 ms, the main thread under 25 % of a core, the ripper under 0.3 of a core, and no rebuffer after the first 10 s; the ripper at 50 Mbit/s or more; 4K60 AVC and AV1 with no rebuffer after the first 10 s; a start at a resume position within 1 s of direct, and 4K playing within 1 s of direct; D-pad steps at 4K no slower than 1080p's today (64 ms p50); 1080p no worse than `M18.1`.
  * **`M18.3`** runs only if the starts still miss the bar when measured again after `M18.5`.
  * **`M18.4`** is dropped: idle frames are 2.6–3.7 a second, and danmaku costs a few ms a frame.
* **Next**: `M18.5`, the ripper as one Kotlin service.

### [2026-12-12] Task `M18.5`: The Build, Hosts and Automatic Concurrency in Kotlin — Done

* **Status**: 🔄 In progress: the first of the build's four parts (`PLAN.md`, `M18.5` step 4's order). No device was used.
* **Files Changed**: `[NEW] android/app/src/main/kotlin/com/example/piliplus/TvRipperHosts.kt`, `TvRipperAuto.kt`; `[NEW] android/app/src/test/kotlin/com/example/piliplus/TvRipperHostsTest.kt`, `TvRipperAutoTest.kt`, `TvRipperFixtures.kt`; `docs/tv/PLAN.md` (M18's status, `M18.5`'s marker and order), `docs/tv/PROGRESS.md` (the row and this entry), `docs/thread-ripper.md` (a dated note).
* **What**: ports of `cdn_resolver.dart` (the candidates, the node lists, relays, custom nodes, the resolver's orders, health and speeds, upstream's weighted assignments and the ban list) and `auto_concurrency.dart` (its levels unchanged, the user's on 2026-12-09). `TvRipperUrl` keeps an address as Dart's `Uri` does (scheme and host in lower case, the default port dropped, path and query as written), so the candidates print the same strings. Pure JVM. Nothing calls them yet: the engine in the next part does, from one thread, so they aren't thread-safe.
* **How it was checked**: 14 JVM tests, run in the cloud with kotlinc 2.4.0 and JUnit 4.13.2, all passing. Ten are the Dart tests' cases one for one, among them the three upstream traces in `test/fixtures/ripper_*.json`, which both languages now read (a small JSON reader in the test, so no new test library). Four are new: addresses read as Dart reads them, a failed node's growing block, `usable()`, and the level change that wakes the engine. Three small changes to the port (the speed's smoothing, the assignments' turn, a level's 2.5 s hold) each make a trace test fail. CI compiles and runs them with the other Kotlin tests.
* **Design notes**:
  * The Dart's `$` in the host and media patterns is `\z` here: Java's `$` also matches before a final line break, and Dart's doesn't.
  * `assign` reads each speed once a call, so a speed that expires halfway can't leave the weighted list empty. The Dart reads them several times; the results are otherwise the same.
  * `TvExoHosts`' refused hosts are Dart's (`lib/tv/tv_exo_hosts.dart`), so they reach the service when a session opens, in the Dart part.
  * Until the Dart ripper goes (the user's call after the device check), an upstream sync changes both. The shared traces catch a side that wasn't changed.
* **Next**: the range engine and the loopback server, with tests against a local server.

### [2026-12-12] Task `M18.5`: The Build, the Range Engine and Loopback Server in Kotlin — Done

* **Status**: 🔄 In progress: the second of the build's four parts. No device was used.
* **Files Changed**: `[NEW] android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`; `[NEW] android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`; `TvRipperAuto.kt` (`activity()` safe from any thread; the class open for the tests' counting subclass); `android/app/build.gradle.kts` (kotlinx-coroutines named); `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/thread-ripper.md`.
* **What**: a port of `range_proxy.dart`: the connection slots with their rescue reserve, pieces and their budget, hedged copies, resumes from a copy's verified prefix, the probe that doubles as the head, the feed that passes a piece on as it arrives, `M23.1`'s fast answer for a dead link and its deadline, and the loopback server (a token path per track, `Range` over HTTP/1.1, a newer request for a track ending the older, the player's close ending its downloads). HTTP is the JVM's `HttpURLConnection`, as in `M18.2`'s benchmark. Nothing opens a session yet: the Dart side does, in the next part.
* **How it was checked**: 28 JVM tests, the Dart test's loopback cases one for one (its six bad-answer cases in one test), against a local CDN on plain sockets that answers by path as the Dart test's server does: good, refused, slow, hanging, reset, short, long, wrong, changed, interrupted, paced and trickling. With the 14 from the first part, all 42 pass, three runs in a row, about 20 s each, in the cloud with kotlinc 2.4.0, JUnit 4.13.2 and kotlinx-coroutines 1.11.0. Three changes to the engine each make tests fail: no hedged copies (2 tests), no resumes (2), no rescue reserve (1).
* **Design notes**:
  * **Threads**: the engine's state lives on one thread, as the Dart's lived on its event loop, so the code between suspensions is as atomic as the Dart's between awaits, and the port follows the Dart line by line. Connecting, reading a body and writing to the player run on a pool of I/O threads. A body's bytes go straight into its piece's buffer there, and the loop only hears that more arrived. The Dart copied each piece into a builder; here the player's bytes come from that buffer.
  * **kotlinx-coroutines** (1.11.0) carries the port's `async`/`await`. The app already ships it through `share_plus`, so naming it adds no code.
  * **Timeouts**: one watch per request: the first byte within 5.5 s of the slot, no gap of 4 s in a body, and 15 s from connecting, as the Dart's. A request is stopped by disconnecting it from an I/O thread.
  * **Crashes**: a failure on the ripper's threads is logged and costs the stream, never the app (Android's default handler would end the process).
  * **For the device check**: Android's `HttpURLConnection` keeps 5 idle connections by default (`http.maxConnections`). `M18.2`'s benchmark ran with that and got 90–103 Mbit/s on 64 connections, so it stays unless the device check shows new handshakes costing CPU.
* **Next**: the Dart side: the bridge's session calls, the hooks in `pl_player/controller.dart` behind one object (`S14`), the settings in one list, and `TvExoHosts`' refused hosts passed in.

### [2026-12-12] Task `M18.5`: The Build, the Dart Side — Done

* **Status**: 🔄 In progress: the third of the build's four parts. No device was used. The device check on `<physical-tv>` is next, when the TV is free.
* **Files Changed**: `[NEW] lib/services/thread_ripper/ripper_player.dart`, `[NEW] lib/services/thread_ripper/ripper_settings.dart`, `[NEW] android/app/src/main/kotlin/com/example/piliplus/TvRipperBridge.kt`, `[NEW] test/thread_ripper_player_test.dart`; `TvBridge.kt` (registers the ripper's channel); `lib/plugin/pl_player/controller.dart` and `lib/pages/setting/models/video_settings.dart` (the hooks); `lib/tv/tv_exo_test_page.dart`; `.github/workflows/tv-checks.yml` (the new test, on both lists); `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/ARCHITECTURE.md`, `docs/thread-ripper.md`.
* **What**: the player now opens a ripper session through one object, `RipperPlayer`, with five calls: `open` (a session per open of the player, which returns the addresses to play), `restart` (an open or a seek), `position` (the buffer ahead, for automatic mode), `buffering` (stalls) and `close`. On every Android device, phones too, the session runs in Kotlin (`TvRipperProxy.kt`, through `TvRipperBridge.kt` on the channel `com.example.piliplus/ripper`), for ExoPlayer and mpv alike. Off Android the Dart proxy serves as before. The six 线程撕裂者 settings moved, unchanged, into `RipperSettings.entries`, which `video_settings.dart` spreads with one line, as `TvExoSettings.entries` is. The test page in `lib/tv/` uses the same object.
* **How it was checked**: 9 new Dart tests: the Kotlin path through a stand-in for the channel (what an open sends, an open that's off, a session that fails, an open overtaken by another or by a close, ten buffer reports a second at most, stalls only when the player didn't restart, nothing sent without a session, the player dropped in Kotlin when it closes), and the Dart path off Android against the real Dart proxy. Three changes to `RipperPlayer` each make one fail: no limit on buffer reports, stalls reported after a seek, an overtaken open not dropped. The TV checks as CI runs them pass: 560 tests, and analyze with no errors or warnings. The bridge's Kotlin isn't compiled in the cloud; CI's Kotlin step compiles it.
* **Design notes**:
  * **Signals over the bridge for both players**: the plan had ExoPlayer's state read in Kotlin. What counts as a stall (not after a seek or an open) and mpv's full cache are known only to the Dart controller, so one path serves both: at most ten small messages a second, and the cache read only below 15 s ahead, where automatic mode may ask. Reading ExoPlayer's state in Kotlin stays an option if the device check finds the messages cost anything.
  * **Automatic mode per player**: Kotlin keeps one `TvRipperAuto` for each player, across its sessions, as the Dart's lived in the player's controller, so what it learned survives a change of video. It's dropped when the player closes.
  * **A failed session plays the direct links**, as when the Dart proxy failed. An open overtaken by another, or by a close, is dropped on both sides.
  * **`TvExoHosts` isn't passed in** (found here): with the ripper on, ExoPlayer reads only `127.0.0.1`, which `TvExoHosts` never records, so its list fills only from direct plays and live rooms. The ripper's own bans, per video as upstream's, steer each session.
  * **`--dart-define=M18_DART_RIPPER=true`** builds the app with the Dart proxy on Android too, for the device check's comparison. It goes with the Dart ripper, the user's call after the check.
  * **Upstream files**: the ripper's hooks in `pl_player/controller.dart` and `video_settings.dart` are about 160 lines shorter. Against upstream's `217fb54`, the 26 changed upstream Dart files went from +705 / −57 to +541 / −58.
* **Next**: the device check on `<physical-tv>` against `M18.1` and `M18.2`'s numbers, at 1080p first and at 4K with the user's go-ahead, and a phone on mpv.

### [2026-12-12] Task `M18.5`: The Device Check — Measured, Misses the Bar

* **Status**: 🔄 In progress: the build's fourth part ran on `<physical-tv>` the same night, with the user's go for 4K (their message, 2026-12-12). The Kotlin ripper gives Flutter's thread back, but downloads slower than the Dart ripper, so it misses the bar. Its connections and the window both rippers share are next.
* **Files Changed**: `tool/tv_m18/bench.patch` (applies to `main` again, and a `kproxy` mode: a `TvRipperProxy` session at a fixed concurrency on the same hosts, read over loopback as the Dart `proxy` mode is), `tool/tv_m18/bench.py` (the mode's name); `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code.
* **How it ran**: through Remote Control on the user's Mac. Builds at `main` `aea7847`: K (`tool/tv_m13/logging.patch`, the Kotlin ripper), D (the same with `--dart-define=M18_DART_RIPPER=true`, the Dart ripper), B (`bench.patch`, `M18_BENCH=true`), and the clean build put back at the end. K and D interleaved: K, D at 1080p, then K, D, K, D at 4K. 无痕模式 read on before every open. The media service's health was fine between runs (0.13–0.51 s). No `FATAL`, no "ripper session failed to open", nothing uncaught on the ripper's threads. Every decoder start in the logs (32) shows `hwRender:1, gdec:0`. One gap: during `B1` the Mac's adb lost the TV at the network level, the guard stopped with it, and the benchmark's 4K playback (about 4 minutes) ran unguarded; health right after was fine, and restarting adb's server brought it back. No phone was plugged in, so the phone on mpv waits. The TV was put to sleep at the end, with 默认画质 1080P 60帧 and 线程撕裂者 on, read back.
* **Against the bar** (4K 杜比视界 with heavy danmaku, ripper on, unless noted):

  | Bar | K (Kotlin) | D (Dart), the same night | `M18.1` / `M18.2` | |
  | :--- | :--- | :--- | :--- | :--- |
  | Flutter ≥ 50 fps | 54.0, 53.8 | 39.9, 34.8 | 29.0, 33.6 | ✓ |
  | UI p90 < 25 ms | 17.5, 25.0 | 31.7, 40.2 | 57.0, 43.6 | ✓, at the line once |
  | Main thread < 25 % of a core | 12.7, 13.2 % | 46.3, 48.5 % | 55.5, 51.4 % | ✓ |
  | The ripper < 0.3 of a core | 0.31, 0.37 (its threads 0.27, 0.32); 0.09 once the buffer is full | about 0.62–0.65 | | ✗ |
  | No rebuffer after the first 10 s | 4 (32.3 s), 5 (34.3 s) | 4 (19.6 s), 3 (10.6 s) | 2 (4.4 s), 2 (6.4 s) | ✗, worse than D |
  | The pipeline ≥ 50 Mbit/s (`B1`) | `kproxy` 10.6 at 16 connections, 6.7 at 64 | `proxy` 19.3, 16.0 | `proxy` 19.1, 18.5 | ✗ |
  | 4K60 AVC, no rebuffer after 10 s | 8 in about 5 min (30.2 s); 8 in 166 s (28.9 s) | | 2 in 10 min | ✗ |
  | 4K60 AV1, no rebuffer after 10 s | 0 in 334 s; 0 in about 150 s | | 0 in 614 s | ✓ |
  | Start at a resume position ≤ direct + 1 s (direct 3.10 s) | 10.22 s | 8.21 s | on 8.00, off 3.15 | ✗ |
  | 4K start ≤ direct + 1 s (direct 2.84 s) | 11.04 s | 15.37 s | on 6.19, off 2.7 | ✗ |
  | 4K D-pad step p50 ≤ 64 ms | 51.7 ms | | 4K 96.4, 1080p 64.3 | ✓ |
  | 1080p no worse than `M18.1` | 58.8 fps against 43.8; 2 rebuffers after 10 s | 41.7 fps; none after 10 s | 0 after 10 s | ✗ on rebuffers |

* **More from the runs**: Mbit/s received at 4K 杜比视界: K 7.8 and 9.8, D 12.8 and 15.3. The whole app at 4K: K 0.82–0.95 of a core, D 1.18–1.21. In a 30 s perfetto trace beside `M18.2`'s, the whole TV used 275 % of 400 with K (308 with the Dart ripper in `M18.2`, 290 with it off), and the main thread waited for a core 9 % of the time against 30 %; about 16 s of that trace was rebuffering. PSS at about +80 s was the same (189–206 MB at 4K). K's Java heap was larger (34–50 MB at 4K against 17–24 MB, since the pieces now live there), and grew to 87 MB over 5 minutes of 4K60 AVC and 134 MB after the AV1 reopen; whether it levels off isn't known yet. Live room 7734200 still plays (FLV, no ripper in its path).
* **`B1` again** (the 4K 杜比视界 stream, 48 MiB a fetch, four hosts, medians of two):

  | Mode | Connections | Mbit/s | CPU s per MB | Main thread s/s |
  | :--- | :--- | :--- | :--- | :--- |
  | `dart` | 16 / 64 | 45.5 / 46.5 | 0.191 / 0.183 | 0.58 / 0.59 |
  | `jvm` | 16 / 64 | 35.8 / 47.0 | 0.043 / 0.048 | 0.00 / 0.01 |
  | `proxy` (the Dart ripper) | 16 / 64 | 19.3 / 16.0 | 0.250 / 0.346 | 0.33 / 0.40 |
  | `kproxy` (the Kotlin ripper) | 16 / 64 | 10.6 / 6.7 | 0.137 / 0.375 | 0.00 / 0.00 |

  `kproxy` didn't finish its 48 MiB within the 45 s limit (40.8 and 36.4 MiB). One `kproxy:64` line was lost when adb dropped. The CDN gave plain fetches less than in `M18.2` (`dart` 12–24 % slower, `jvm` at 64 half), with a different first host.
* **Why it's slower** (likely, read from the runs and the code, not yet proven):
  1. **New connections for most pieces.** With K, the TV's sockets in `TIME_WAIT` to port 443 grew 6–10 a second, against 1–2 with D, and fewer stayed open (15–49 against 45–129): the TV closed K's connections and opened new ones, each with a TLS handshake. Android's `HttpURLConnection` keeps at most 5 idle connections for the whole app, and the pool's class is loaded before the app starts (`preloaded-classes`), so `http.maxConnections` can't raise it. Dart's client keeps every idle connection for 15 s. `B1`'s `jvm` mode, with the same client and 1 MiB pieces taken back to back, gets by; the ripper's pieces are smaller, so a handshake per piece costs more of each. Hedged copies that lose are also disconnected.
  2. **Small pieces, and a queue that waits on its first piece** (both rippers): a piece is sized to about 0.6 s of one connection's measured speed, and that speed is measured over the whole request, round trips and handshakes included, so on this route the pieces stay small (64 KiB is the floor) and each costs a round trip. A track keeps at most its piece budget in flight, and queues the next piece only when the first in line finishes, so the slowest piece in flight holds the rest, and more connections make that tail longer. Together these would hold either ripper near 20 Mbit/s whatever the connection count, which is `M18.2`'s cap.
* **Next**: a connection pool of the ripper's own, which keeps its connections open; then the pieces' size and the queue; each measured locally against a CDN with a round trip and a per-connection limit, then this check again on `<physical-tv>`, and the phone on mpv.

### [2026-12-12] Task `M18.5`: The Kotlin Ripper's Connections, Pieces and Queue — Built

* **Status**: 🔄 In progress: the fixes for what the device check found, built and checked locally. The device check runs again on `<physical-tv>` with the user's go.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt` (3 tests and a CDN that keeps its connections open); `android/app/build.gradle.kts` (OkHttp); `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/thread-ripper.md`.
* **What changed**, in the Kotlin ripper only (the Dart ripper stays as it was, for the comparison and until the user's call):
  1. **A connection pool of its own.** HTTP goes through OkHttp 5.5.1, one client for every session, HTTP/1.1 only, whose pool keeps up to 256 idle connections for 30 s (Dart kept every one for 15 s). A finished piece's connection goes back to the pool; a cancelled copy's is closed, as before.
  2. **Pieces that pay for their round trip.** A connection's pace is measured from the head on, without the wait for it, and a piece is sized to about 0.6 s of that pace or four waits for a head, whichever is longer (still 64 KiB to 1 MiB). Counted in, a 200 ms wait kept every piece at the 64 KiB floor at 64 connections.
  3. **A queue that doesn't wait on its first piece.** A track keeps its piece budget in flight, refilled as any piece finishes, up to 16 MiB past what the player has taken. The Dart's queue refilled only as its first piece was passed on. The bytes held are no more than before: the budget's pieces could reach 19 MiB.
  4. **One copy at a time tries a node not measured yet.** Every piece in flight tried it at once, and their copies were cancelled as the first copies finished.
* **How it was checked**:
  * The 45 JVM tests pass, three runs in a row. The 3 new ones run against a CDN that keeps its connections open: connections stay open for the next pieces and the next session (fails with an empty pool: 15 connections for 15 requests), a slow piece doesn't hold the ones behind it (fails with the old queue: requests stopped at 3.5 MiB while one piece waited), and pieces grow on a long route (fails with the old pace and size: a median of 64 KiB). The paced test's limit on copies failed under OkHttp until item 4, since the old client's slower cancel had let a startup copy measure the second node.
  * A local CDN with a 200 ms round trip, three more before a new connection's first answer (its handshakes), four hosts, 312 KiB/s on each connection and 100 Mbit/s in all, read 48 MiB through the ripper. The old engine ran with the desktop JVM's `HttpURLConnection` keeping one idle connection a host, near Android's five for the app:

    | Connections | Old engine | New engine | New connections (old → new) |
    | :--- | :--- | :--- | :--- |
    | 16 | 16.5, 17.5 Mbit/s | 22.9, 23.4, 23.4 | 101–105 of about 310 requests → 0–21 of 165–202 |
    | 64 | 32.6, 32.5 | 54.5, 60.4, 62.9 | 451–468 of 821 → 15–104 of 173–217 |

    With a 40 ms round trip the new engine gave 27–28 Mbit/s at 16 and 90–93 at 64, against the old one's 27 and 82–83. The simulation has no TLS, so it doesn't show the handshakes' CPU, which on the TV is most of what item 1 saves.
* **Design notes**:
  * **OkHttp** is new in the app (about 1.3 MB of jars before R8). The JVM's `HttpURLConnection` on Android is OkHttp 2 inside, behind a pool whose limit is set before the app starts; this is the same client with a pool the ripper owns. Its licence (Apache 2.0) isn't on the app's licence page, nor is Media3's: a note for `M24`'s docs.
  * **HTTP/1.1 only**: the ripper's speed comes from many connections, each paced by the CDN; HTTP/2 would fold a host's into one.
  * **Not ported back to Dart**: the Dart ripper is the comparison, and it goes after the device check if the user decides so. Until then a sync with Bilibili-thread-ripper changes both, and these four stay the Kotlin's.
* **Next**: the device check again on `<physical-tv>` (4K 杜比视界 with heavy danmaku, `B1`'s `kproxy`, the starts, 4K60), and the phone on mpv.

### [2026-12-12] Task `M18.5`: A Response Closed During a Read, and Less Look-Ahead — Fixed

* **Status**: 🔄 In progress: found in the first minute of the second device check on `<physical-tv>`, fixed while that check ran the Dart side.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt` (1 test); `docs/tv/PROGRESS.md`.
* **What**: 11 s into the first 1080p run on main `1fa9314`, a ripper I/O thread threw an uncaught `AssertionError` from Okio's timeouts. The ripper's handler caught it: the app lived and the video played on with one rebuffer of 2.2 s. The cause was ours. Aborting a copy cancelled its call and then closed its response on another thread while the body's reader was still in `read()`, and the close's discard of the rest of the body read the same source. Now only `call.cancel()` crosses threads. The reading thread closes its own response, and any other close waits until no read holds the call.
* **Look-ahead**: in the same run, the app's Java heap was 147 MB at +80 s (PSS 307 MB), against 77 MB in the first check. Most of that is Media3's buffer, which now fills: the ripper fetched about 62 Mbit/s until it was full. But Media3 takes the heap's room except 64 MB on this TV (`M21.7`), so the ripper's share now stops sooner: 12 MiB past what the player has taken for video (it was 16), and 2 MiB for audio (about a minute).
* **How it was checked**: a new test closes four sessions in turn while 16 bodies are each mid-read at 64 KiB/s, and counts failures that reached the ripper threads' handler (now counted). It found 2 and 3 on `1fa9314` in two runs, and none since the fix. The 46 JVM tests pass, three runs in a row.

### [2026-12-12] Task `M18.5`: The Device Check Again, on the Fixed Build — Measured

* **Status**: 🔄 In progress: the fixed Kotlin ripper meets the bar on Flutter's frames, the main thread, rebuffers, 4K60, 4K's start and 1080p. It misses narrowly on the ripper's CPU, UI p90 and 4K's D-pad, all measured while the buffer fills, and it misses on the pipeline and the start at a resume position. Closing `M18.5` with those costs, or tuning the fill first, is the user's call (the task's "done when").
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code.
* **How it ran**: through Remote Control on the user's Mac, on `<physical-tv>`, in two parts on 2026-12-12, with a pause the user asked for between them. Builds: K at `main` `f8b81d6` (PR 105; `main` `89beef2` has the same tree) with `tool/tv_m13/logging.patch`; D, the Dart ripper (`--dart-define=M18_DART_RIPPER=true`), built at `1fa9314`, whose Dart code is the same (`libapp.so` matches K's byte for byte); B, `tool/tv_m18/bench.patch` at `f8b81d6`. The first 1080p run, on PR 104's build `1fa9314`, found the error the previous entry fixed, and stands only as "first fix" below. 无痕模式 was read on before every open. The media service's health was fine before, between and after every run (0.13–0.40 s). Every decoder start read shows `hwRender:1, secure:0, gdec:0`. Every 4K run, `B1` included, ran under `tool/tv_m17/run.sh`'s guard, and the guard never stopped one. adb had lost the TV over the pause and came back with a restart of its server, before anything played. No phone was plugged in, so the phone on mpv still waits. At the end: the clean build of `main` `89beef2` installed, 默认画质 1080P 60帧 and 线程撕裂者 on, read back with the rest of 音视频设置 as found, and the TV asleep.
* **Against the bar** (4K 杜比视界 with heavy danmaku, ripper on, unless noted; two runs each, K and D interleaved):

  | Bar | K, fixed | D, the same day | K, first check | `M18.1` / `M18.2` | |
  | :--- | :--- | :--- | :--- | :--- | :--- |
  | Flutter ≥ 50 fps | 54.6, 53.9 | 40.7, 42.2 | 54.0, 53.8 | 29.0, 33.6 | ✓ |
  | UI p90 < 25 ms | 26.8, 27.8 | 29.5, 30.2 | 17.5, 25.0 | 57.0, 43.6 | ✗, by 2–3 ms |
  | Main thread < 25 % of a core | 15.8, 17.0 % | 46.3, 45.3 % | 12.7, 13.2 % | 55.5, 51.4 % | ✓ |
  | The ripper < 0.3 of a core | 0.32, 0.31 (its threads 0.27, 0.26; GC, JIT and OkHttp 0.05); 0.07 once the buffer is full | Dart's worker 0.26, 0.26, plus `dart:io` and its share of the main thread | 0.31, 0.37 | | ✗, by 0.01–0.02 |
  | No rebuffer after the first 10 s | 0, 0 (stalls only in the first 7 s: 2 for 4.0 s, 1 for 4.7 s) | 5 (19.1 s), 6 (21.7 s) | 4 (32.3 s), 5 (34.3 s) | 2, 2 | ✓ |
  | The pipeline ≥ 50 Mbit/s (`B1`) | `kproxy` 27.0 at 16 connections, 32.2 at 64 | `proxy` 13.3, 17.4 | 10.6, 6.7 | `proxy` 19.1, 18.5 | ✗ (plain JVM fetches got 35.3 and 31.6 that day) |
  | 4K60 AVC, no rebuffer after 10 s | 0 in 291 s (one stall at 2.9 s); 0 in 148 s | | 8 (30.2 s) | 2 in 10 min | ✓ |
  | 4K60 AV1, no rebuffer after 10 s | 0 in 354 s | | 0 in 334 s | 0 in 614 s | ✓ |
  | Start at a resume position ≤ direct + 1 s (direct 3.36 s) | 8.94 s | 7.85 s | 10.22 s | on 8.00, off 3.15 | ✗ |
  | 4K start ≤ direct + 1 s (direct 2.60 s) | 2.42 s | 16.38 s | 11.04 s | on 6.19, off 2.7 | ✓ |
  | 4K D-pad step p50 ≤ 64 ms | 72.4, 64.5 ms | | 51.7 ms | 4K 96.4, 1080p 64.3 | ✗ once, at the line once |
  | 1080p no worse than `M18.1` | 56.6 fps, none after 10 s (one stall, 1.5 s at 8.8 s) | 40.4 fps, 1 after 10 s | 58.8 fps, 2 after 10 s (first fix) | 43.8 fps, none after 10 s | ✓ |

* **Reading it**:
  * **The narrow misses come with the buffer's fill.** Each CPU window is 62–77 s from 11–12 s after the first frame, and in the 4K runs that is when Media3's buffer fills: the TV's Wi-Fi took 45–70 Mbit/s in 10 s buckets (63.6 in the first 4K run, 69.5 at 1080p). The ripper's CPU per MiB was about 0.10 s, against 0.32–0.33 in the first check, so it moved about three times the bytes for the same share of a core. With the buffer full (the AV1 part of the 4K60 run) the ripper took 0.07 of a core and UI p90 was 24.8 ms. The first check's D-pad and UI p90 were measured while it rebuffered instead, with little to fetch.
  * **The pipeline isn't the cap any more.** `kproxy` got 76 % and 102 % of plain JVM fetches from the same hosts that day, and fetched its 48 MiB every time (in the first check it fell short twice). The CDN gave less than in `M18.2`: plain JVM fetches 35.3 and 31.6 Mbit/s, the best single run 49.9; Dart's 64 lost 12 fetches.
  * **The start at a resume position waits in the ripper, either one.** From the open to the first frame: 4.30–8.05 s through K, 6.38–7.77 s through D, 1.69–14.02 s direct (14.02 s a first open that met 403s from `upos-hz-mirrorakam` and reopened, as in `M18.1`). 4K's start now matches direct. So `M18.3`'s condition (the gate, 2026-12-12) holds for the start at a resume position only.
* **`B1` again** (the 4K 杜比视界 stream, 48 MiB a fetch, hosts ali, bos, 08c and cos, medians of two):

  | Mode | Connections | Mbit/s | CPU s per MiB | Cores | Main thread s/s | Failed fetches |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | `dart` | 16 / 64 | 40.4 / 17.7 | 0.180 / 0.171 | 0.86 / 0.36 | 0.49 / 0.21 | 0 / 12 |
  | `jvm` | 16 / 64 | 35.3 / 31.6 | 0.040 / 0.045 | 0.16 / 0.17 | 0.00 / 0.00 | 0 / 4 |
  | `proxy` (the Dart ripper) | 16 / 64 | 13.3 / 17.4 | 0.288 / 0.340 | 0.46 / 0.70 | 0.29 / 0.43 | 0 / 0 |
  | `kproxy` (the Kotlin ripper) | 16 / 64 | 27.0 / 32.2 | 0.109 / 0.100 | 0.34 / 0.39 | 0.00 / 0.00 | 0 / 0 |

* **The trace** (`T1k`, 30 s of 4K 杜比视界 with heavy danmaku, from about 19 s after the open): the whole TV used 335 % of 400 (the first check's 275 % rebuffered for about 16 s of its 30; `M18.2`'s Dart ripper 308 %, the ripper off 290 %). The app 142 %, the ripper 43 %, the main thread running 18 %, waiting for a core 15 % (30 % with the Dart ripper) and asleep 67 %; Flutter 56.7 fps. The busier TV is the fill running beside playback.
* **Connections, GC and memory**:
  * Sockets in `TIME_WAIT` to port 443 stay flat with K (−0.1 to +0.4 a second, against 5.6–9.8 in the first check, and 0.9–1.3 with D). K's open connections start at 41–66 and fall to 0–23 as the buffer fills; D's climb to 108–111.
  * GC took 2.2–3.0 % of a core with K while filling at 4K, 0.5 % with the buffer full, against 0.1–0.5 % with D.
  * **The Java heap**: with K at 4K, 135–142 MiB allocated in a heap of 159–166 MiB; with D, about 21 in about 41. Read every 60 s, it levels off at 150–155 MiB over 5 minutes of 4K60 AVC and about 150 over 6 minutes of AV1. The TV's growth limit is 192 MiB (no `largeHeap`). PSS is 290–320 MB with K, about 190 with D. Most of it is likely Media3's video buffer (100 MB at most on this TV, `M21.7`), which now fills while D's never did; Media3's own allocation isn't logged, so that isn't checked. The headroom is 26–33 MiB; in `M17.5a` the heap ran out at 190–192 MB with Media3 holding about 170. `M18.7`'s soak watches it.
  * 32–40 ripper threads in each run, 66 after the AV1 switch's reopen.
* **Errors**: none on the fixed build, in any run: nothing uncaught on the ripper's threads, no "ripper session failed to open", no `FATAL`, no OkHttp or Okio exception. The D runs had none either.
* **Odd things**: twice the app wasn't on top after `am start`, and the tool started it again and read 无痕模式 on before playing. The first AV1 run stopped at the user's pause before its switch to AV1, and is left out; the second replaces it.
* **Next**: the user's call on the remaining cost: close `M18.5` with it written down, or tune the fill first. Then `M18.3` for the start at a resume position, by the gate's rule; it would change the Kotlin ripper's start, which is the user's call too. The phone on mpv waits for a phone on USB. Whether the Dart ripper goes is the user's call after that.

### [2026-12-12] Task `M18.5`: A Gentler Fill — Built

* **Status**: 🔄 In progress: the user's pick on 2026-12-12, after the second device check: tune the fill before closing `M18.5`. Built and checked locally; the device check runs again on `<physical-tv>`.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperPace.kt` (new), `TvRipperProxy.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperPaceTest.kt` (new, 6 tests), `TvRipperProxyTest.kt` (1 test); `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/thread-ripper.md`.
* **Why**: the second check's narrow misses (the ripper at 0.31–0.32 of a core, UI p90 26.8–27.8 ms, 4K's D-pad p50 72.4 ms) all fell in Media3's fill, when the ripper fetched 45–70 Mbit/s for a 4K 杜比视界 stream of about 17, for about a minute and a half. With the buffer full it took 0.07 of a core. A buffer far ahead only guards against a long drop in the network, so past 20 s the fill needn't hurry.
* **What changed**, in the Kotlin ripper only:
  1. Until the player holds 20 s, a video's pieces go at full speed, as before.
  2. From 20 s on, they're requested at 1.25 times the rate the player takes the video. The buffer still grows, by a quarter of a second each second.
  3. The rate is read from the player's signals, which already come for automatic concurrency: the video bytes passed to the player, over the time it played plus what its buffer gained, in a window of 4–12 s. No bitrate comes from the play API, and a signal gap of more than 1.5 s (a pause or a stall) isn't counted as playing time.
  4. A seek or a reopen (a new request for the video) gives full speed back until the player's next signal, and so does a buffer below 20 s. At another speed, a pace below what the player takes runs the buffer down to 20 s, where the fill speeds up.
  5. Audio isn't paced. Media3's loader takes audio and video in step, so audio follows the video.
  6. Saved-up turns are capped at a second's worth, so a gap in requests doesn't become a burst.
* **How it was checked**: 53 JVM tests pass, with 7 new ones:
  * `TvRipperPaceTest` (6): the rate from the bytes and the buffer's gain, with a full buffer too; full speed below 20 s; pieces at 1.25 times the rate; a pause not counted as playing time; a seek at full speed until the player says it holds enough; saved-up turns capped.
  * `aVideoIsFilledAtThePlayersPaceOnceItHoldsEnough`: a player reading a video of 256 KiB a second through the ripper, from a CDN of 8 × 256 KiB/s, with the pace from 2 s. The ripper requested 331 KiB a second once paced (1.29 times), and 1.39–1.46 MB a second once the player said its buffer was low.
  * A first build re-armed its 250 ms timer only when a piece finished, which held the pace at 1.13 times. The test's bound now catches the other kind of fault, a pace that isn't applied at all.
* **Design notes**:
  * `B1`'s `kproxy` sends no buffer signals, so it still measures the ripper at full speed.
  * The levels of automatic concurrency are unchanged (the user, 2026-12-09). A paced video leaves connections idle and its buffer well ahead, so the pace itself never raises a level.
  * The Dart ripper isn't paced.
* **Next**: the device check again on `<physical-tv>`: 4K 杜比视界 with heavy danmaku against the bar (the ripper's CPU, UI p90, the D-pad, and rebuffers above all), 4K60, 1080p, and the starts.

### [2026-12-12] Task `M18.5`: Fewer, Larger Writes Once the Player Holds 10 s — Fixed

* **Status**: 🔄 In progress: found in the first two runs of the third device check on `<physical-tv>` (`main` `839f97a`), fixed while the check carries on.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperPace.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt` (the pace's test checks write sizes and bytes too); `docs/tv/PROGRESS.md`.
* **What the check found** (two 4K 杜比视界 heavy-danmaku runs): the pace works. The TV's Wi-Fi took 47–49 Mbit/s up to about 22 s, then 17–26. The Java heap at +85 s was 107–111 MiB, against 146–149 in the second check. Flutter drew 56.2 and 56.5 fps, UI p90 was 27.8 and 25.6 ms, and nothing rebuffered after 10 s. But the ripper took 0.35 and 0.37 of a core, against 0.31 and 0.32, for fewer bytes (20.4 and 21.7 Mbit/s against 27.7 and 26.4). Its loop thread went from 5 % to 11 % of a core, and its CPU per MiB from about 0.10 s to 0.15.
* **Why**: the ripper writes the piece at the head of the line to the player as each read arrives, 8–16 KiB at a time, and each write is a hop from the loop thread to an io thread and back. At full speed most bytes reach the player in pieces already finished, in one write each. Paced, few pieces are in flight, so the head piece is most of the bytes, and nearly every read became a write.
* **The fix**: once the player holds 10 s, a video's bytes go to it 256 KiB at a time, or at the piece's end, and a copy wakes the loop only when it reaches that much. Below 10 s, and after a seek, every read goes out at once, as before, so the start and a stall get the bytes at once. In the pace's local test the player's reads went from about 18 KiB a write to about 165 KiB, with every byte checked against the source.
* **How it was checked**: 53 JVM tests pass. With the threshold out of reach, the pace's test fails on its write size (18,116 bytes a write).
* **Next**: the third check's CPU runs again on this build (4K 杜比视界 ×2, the D-pad ×2, the trace).

### [2026-12-12] Task `M18.5`: A Paced Response Ended Short — Fixed

* **Status**: 🔄 In progress: found in the third device check's 5-minute 4K60 AVC run on `<physical-tv>` (`main` `839f97a`), fixed while the check carries on.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt` (1 test); `docs/tv/PROGRESS.md`.
* **What**: the player logged 5 load errors from the loopback, `ProtocolException: unexpected end of stream`, at +75 s to +266 s, all once the pace had started. ExoPlayer retried each and none stalled playback. The 130 s runs had none, and the second check had none.
* **Why**: since the pace (`M18.5`, 2026-12-12), every piece in flight can be passed on before the next one's turn. The serve loop then found no pieces and ended the response, short of its length. Each retry was a new request, which also put the pace back to full speed.
* **The fix**: with no piece in flight and bytes left, the loop waits for the next piece's turn.
* **How it was checked**: a new test reads a paced video whose pieces finish long before the next turn (about 340 KiB in 0.7 s, then a turn every 2 s). The response ended at 13 MB of 40 MiB on the old code. With the fix it ran on, paced at 165 KiB a second for a video of 128. The 54 JVM tests pass.
* **Next**: the third check's CPU runs and one 4K60 AVC run again on this build.

### [2026-12-12] Task `M18.5`: The Third Device Check, on the Paced Build — Measured

* **Status**: 🔄 In progress: the paced Kotlin ripper meets the bar on Flutter's frames, the main thread, the ripper's CPU, rebuffers at 4K 杜比视界, AV1 and 1080p. UI p90 and 4K's D-pad each meet it in one of two runs. Whether `M18.5` closes with them at the line is the user's call.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code.
* **How it ran**: through Remote Control on the user's Mac, on `<physical-tv>`, on 2026-12-12. Builds:
  * k3: `main` `839f97a` (the pace) with `tool/tv_m13/logging.patch`, through the whole run list. Its load errors and CPU led to the two fixes above.
  * k5: `main` `c144887` (both fixes) with the same patch, for the 4K 杜比视界, D-pad, trace, 4K60 AVC and AV1 runs. The Dart code is the same in k3 and k5 (`libapp.so` matches).
  * At the end, the clean build of `c144887` was installed, with 音视频设置 read back as found (默认画质 1080P 60帧, 线程撕裂者 on), and the TV was put to sleep.

  The other checks:
  * 无痕模式 was read on before every open.
  * Health was fine throughout (0.13–0.35 s).
  * All 18 decoder starts show `hwRender:1, secure:0, gdec:0`.
  * Every run went under `tool/tv_m17/run.sh`'s guard, and no guard stop fired.
  * No phone was plugged in, so the phone on mpv still waits.
* **Against the bar** (4K 杜比视界 with heavy danmaku, ripper on, unless noted):

  | Bar | k5, paced with both fixes | k3, paced | K, second check | |
  | :--- | :--- | :--- | :--- | :--- |
  | Flutter ≥ 50 fps | 57.1, 56.7 | 56.2, 56.5 | 54.6, 53.9 | ✓ |
  | UI p90 < 25 ms | 27.0, 22.9 | 27.8, 25.6 | 26.8, 27.8 | one of two |
  | Main thread < 25 % of a core | 15.2, 16.5 % | 16.1, 16.7 % | 15.8, 17.0 % | ✓ |
  | The ripper < 0.3 of a core (its threads, GC, JIT, OkHttp, Okio) | 0.29, 0.27 (its loop thread 6 %) | 0.35, 0.37 (its loop thread 11 %) | 0.32, 0.31 (its loop thread 5 %) | ✓, just under |
  | The ripper's CPU per MiB | 0.104 s | 0.14 s | 0.096–0.100 s | |
  | No rebuffer after the first 10 s | 0, 0 (stalls only at the start: 2 for 6.3 s, 1 for 6.4 s) | 0, 0 | 0, 0 | ✓ |
  | 4K60 AVC, no rebuffer after 10 s | one 3.3 s stall at 11.6 s, 4.6 s into the video, right after a 6.0 s start stall (Wi-Fi 9–15 Mbit/s); 0 in the next run's 147 s | 0 | 0 | ✗ by the rule, at the start |
  | 4K60 AV1, no rebuffer after 10 s | 0 in 350 s | 0 in 355 s | 0 in 354 s | ✓ |
  | 4K D-pad step p50 ≤ 64 ms | 60.9, 71.5 ms | 67.6, 70.6 ms | 72.4, 64.5 ms | one of two |
  | 1080p no worse than `M18.1` | | 58.8 fps, main 14.9 %, none after 10 s | 56.6 fps, none after 10 s | ✓ (k3) |
  | The pipeline; the starts | not run again: the pace doesn't change them | | `B1` 27 and 32 Mbit/s; resume 8.94 s, 4K 2.42 s | ✗, ✗, ✓ (second check) |

* **Reading it**:
  * **The pace works.** At 4K 杜比视界 the start's fill runs at 28–49 Mbit/s for 20–30 s, then the TV's Wi-Fi holds 16–26 until Back. The second check's fill ran at 45–64 Mbit/s for the same time, then fell to 10–33 as the buffer filled. At 1080p the pace holds about 6 Mbit/s where the second check filled at 69.5 and then idled. In `W4` (k3, three seeks outside the buffer), each seek got full speed back (46–58 Mbit/s) and nothing rebuffered after.
  * **A byte costs the same.** The ripper takes less because it fetches less at a time in the window (22–24 Mbit/s against 26–28), not because a MiB is cheaper (0.104 s against 0.096–0.100). k3's one write per read cost about 0.14 s per MiB, and the larger writes took that back.
  * **The whole TV is lighter.** In the 30 s trace from about 19 s after the first frame, the TV used 314 % of 400 (335 in the second check), the app 117 % (142), and the ripper 24 % (43). The main thread waited for a core 12 % of the time (15 %), and Flutter drew 58.8 fps (56.7).
  * **UI p90 and the D-pad are at the line.** Each meets the bar in one of two runs, where the second check met neither (its D-pad 64.5 ms was at the line). In the D-pad runs the ripper took 0.27–0.28 of a core, against 0.37.
  * **4K60 AVC's stall** came 11.6 s after the first frame by the wall clock, but only 4.6 s into the video, right after a 6.0 s start stall while the Wi-Fi ran 9–15 Mbit/s. The pace starts only once the player holds 20 s, so this was the start on a slow network, as the start stalls `M18.3` takes.
* **More from the runs**:
  * **The Java heap** fills more slowly: 107–121 MiB at the first read in the 130 s 4K runs, against 137–152. Over 5 minutes of 4K60 AVC it reaches the same level, 158 MiB at +3 minutes, 34 MiB short of the TV's 192 MiB growth limit. In AV1 it stays 16–20 MiB lower than in the second check. `M18.7`'s soak watches it.
  * **W4**, a seek 10 s back outside the buffer (k3): it plays 5.54 s after the key at the median (3.92–6.78), against `M18.1`'s 4.64 s with the Dart ripper.
  * **Sockets**: those in `TIME_WAIT` stay flat at 4K and grow 0.6–0.7 a second at 1080p and in AV1, against 0.3–0.4. The open connections fall from 44–65 to 7–13 as the pace holds.
* **Errors**: nothing uncaught, no session failures, no `FATAL` and no OkHttp or Okio exceptions on k3 or k5. The player's load errors (`unexpected end of stream` from the loopback) were k3's: 5, 146 and 19 in its 4K60 AVC, AV1 and 1080p runs, fixed by the paced response's fix. k5 had none, except one at the AV1 switch, 0.26 s after the key, as the old session closed; k3 had one at the same moment. None started a stall.
* **Next**: the user's call: close `M18.5` with UI p90 and 4K's D-pad at the line, then `M18.3` for the start at a resume position and the start stalls; or cut the ripper's cost per MiB (about 2.5 times `B1`'s plain JVM fetch) first. The phone on mpv waits for a phone on USB. Whether the Dart ripper goes is the user's call after that.

### [2026-12-13] Task `M18.5`: A Cheaper MiB Once the Player Holds 10 s — Built

* **Status**: 🔄 In progress: the user's pick on 2026-12-13, after the third check ("Cut the cost per MiB first"). Built and measured locally; the TV check comes next.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt` (1 new test, 1 more check in the pace's test, and the local CDN can stall every request from a point on); `docs/thread-ripper.md`; `docs/tv/PLAN.md`; `docs/tv/PROGRESS.md`.
* **Where a MiB's CPU went**: measured locally, on the JVM in the cloud. The setup was a local CDN with a 40 ms round trip and 64 connections. The player read at 2.2 MB/s and sent buffer signals, like 4K 杜比视界 once the pace holds.
  * The ripper took 0.010–0.014 s of CPU a MiB. Plain OkHttp fetches of the same file took 0.002, at full speed.
  * A profile (async-profiler) put about half of the io threads' time in opening each request (OkHttp's chain for each call). The loop thread's time went to each piece's own work: its coroutines, its slot and watchdog, the race, and a timer for each other node's copy, every 50 ms.
  * Pieces were about 115 KiB, one request each: about 1,400 in a minute.
* **The change**: once the player holds 10 s (the level of the larger writes):
  * A video's pieces are about 2 s of a connection's transfer, 256 KiB to 1 MiB, four to a batch. Before, a 2 MiB window was split over the connection budget, about 0.6 s of transfer a piece.
    * A fixed 1 MiB was tried first. On a 256 KiB/s connection, the piece at the head of the line took 4 s. When the buffer fell, the player then got its bytes at under three times the pace, and the pace's test failed.
  * One timer checks all of a piece's copies, every 250 ms. Before, there was one timer per node, every 50 ms.
  * Below 10 s, after a seek, and for audio, nothing changes.
* **Locally** (the same setup, runs of 30 s after 30 s of warm-up):
  * Requests fell from about 1,400 a run to 538.
  * The ripper's CPU per MiB fell from 0.0120 s to 0.0087 at the median, about 27 % less. `main` ran 0.0102–0.0135 in 6 runs; this build ran 0.0076–0.0090 in 3.
  * Its loop thread fell from 0.004–0.005 s a MiB to 0.003.
  * The timer change alone was within the runs' noise. Its gain is fewer wakeups on the loop thread, which matters more on the TV's cores than in the cloud.
* **How it was checked**: the 55 JVM tests pass.
  * New test: a node that stops sending from 6 MiB on still has each of its pieces copied from the other node within 2.5 s. Without the copy it fails: the piece is fetched again only once the stalled call times out, 5.5 s in.
  * The pace's test now also checks the size of the held pieces. With the change off it fails: 338,603 bytes, against at least 512 KiB.
* **Next**: the device check again on this build: 4K 杜比视界 ×2, the D-pad ×2, the trace, 4K60 AVC, AV1 and 1080p. It measures the ripper's CPU per MiB, UI p90 and 4K's D-pad.

### [2026-12-13] Task `M18.5`: The Fourth Device Check, on Larger Held Pieces — Measured

* **Status**: 🔄 In progress: on `<physical-tv>` the ripper's CPU per MiB fell 10–14 %, less than the 27 % measured locally, and its loop thread's share halved. The bar's results are as in the third check: UI p90 and 4K's D-pad each meet it in one of two runs. Whether `M18.5` closes is the user's call.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code.
* **How it ran**: through Remote Control on the user's Mac, on `<physical-tv>`, on 2026-12-13 (UTC).
  * k6: `main` `6af4d2f` (the larger held pieces) with `tool/tv_m13/logging.patch`. Its `libapp.so` matches k5's, so only the Kotlin changed.
  * The runs were those of the third check: 4K 杜比视界 ×2, the D-pad ×2, the trace, 4K60 AVC, AV1 and 1080p.
  * At the end, the clean build of `6af4d2f` was installed, with 音视频设置 read back as found (默认画质 1080P 60帧, 线程撕裂者 on), and the TV was put to sleep.
  * The other checks: 无痕模式 was read on before every open, health was fine throughout (0.13–0.23 s), all 9 decoder starts show `hwRender:1, secure:0, gdec:0`, and no guard stop fired.
* **Against the third check** (4K 杜比视界 with heavy danmaku, ripper on):

  | | k6, larger held pieces | k5, third check | |
  | :--- | :--- | :--- | :--- |
  | Flutter ≥ 50 fps | 56.9, 57.1 | 57.1, 56.7 | ✓ |
  | UI p90 < 25 ms | 25.9, 24.9 | 27.0, 22.9 | one of two |
  | Main thread < 25 % of a core | 16.7, 16.5 % | 15.2, 16.5 % | ✓ |
  | The ripper < 0.3 of a core | 0.27, 0.26 | 0.29, 0.27 | ✓ |
  | Its loop thread | 3.1, 3.5 % | 6.1, 5.8 % | |
  | Its io threads | 19.2, 18.1 % | 18.8, 17.1 % | |
  | Received | 24.1, 24.5 Mbit/s | 23.7, 22.0 Mbit/s | |
  | The ripper's CPU per MiB | 0.093, 0.089 s | 0.104, 0.104 s | |
  | Of that, the loop / io | 0.011, 0.012 / 0.067, 0.062 s | 0.022, 0.022 / 0.067, 0.065 s | |
  | No rebuffer after the first 10 s | 0; 2 (0.8 and 0.7 s, at 12.9 and 16.1 s) | 0, 0 | one of two |
  | 4K60 AVC, no rebuffer after 10 s | 0 in 295 s | one 3.3 s stall at 11.6 s | ✓ |
  | 4K60 AV1, no rebuffer after 10 s | 0 in 358 s, apart from the switch's reopen | 0 | ✓ |
  | 4K D-pad step p50 ≤ 64 ms | 68.7, 57.8 ms | 60.9, 71.5 ms | one of two |
  | 1080p no worse than `M18.1` | 59.4 fps, main 14.7 %, none after 10 s; UI p90 26.7 ms | (k3) 58.8 fps, 14.9 %; UI p90 13.0 ms | ✓ on frames and the main thread; UI p90 worse, one run each |

* **Reading it**:
  * **A MiB costs less, mostly on the loop thread.** Its CPU per MiB halved (0.011–0.016 s, against 0.021–0.027), and it carries about 70 % of the saving. In the D-pad runs the ripper took 0.095 and 0.099 s per MiB (0.111 and 0.115), and in 4K60 AVC 0.102 (0.116). In the 30 s trace the ripper took 18.6 % of a core at 18.9 Mbit/s, against 23.9 % at 17.9: 0.083 s per MiB against 0.112, about 26 % less.
  * **The io threads now carry about 70 % of the cost**, and their CPU per MiB fell only 6–9 %. Reading the bodies and writing them to the player costs about the same per byte whatever the piece size. The local profile showed the same: once pieces were larger, most io time was in the socket's reads and writes. `B1`'s plain JVM fetch took about 0.04 s per MiB with no player to write to, so the ripper is now about 2.1–2.3 times it, against 2.5.
  * **The whole TV is a little lighter**: in the trace it used 304 % of 400 (314 in the third check), the app 109 % (117), and Flutter drew 59.0 fps (58.8).
  * **The two short stalls** (0.8 and 0.7 s, in one 4K 杜比视界 run) came 12.9 and 16.1 s after the first frame, in a start that stalled four times in its first 16 s while the TV's Wi-Fi ran 13 Mbit/s. The player held less than 10 s throughout, so the larger pieces weren't in use. Below 10 s the change only checks a piece's copies with one timer instead of one per node, at the same 50 ms. These are start stalls on a slow network, as `M18.3` takes.
  * **UI p90 and the D-pad stay at the line**: each meets the bar in one of two runs, as in the third check.
  * **1080p's UI p90** was 26.7 ms, against 13.0 in the third check's one run, with its p50 9.9 ms (9.5) and 59.4 fps (58.8). The ripper took less there (0.11 of a core, against 0.16), so this one run doesn't point at it; a second run would tell whether it holds.
* **More from the runs**:
  * **The Java heap** peaked at 148.9 MiB in 4K60 AVC (158.2 in the third check), of the TV's 192 MiB growth limit.
  * **The AV1 switch** played 6.7 s after the key (4.4 s in the third check, 5.4–5.5 s in the first two). It logged two load errors as the old session closed: `unexpected end of stream`, as before, and a `ConnectException` to the loopback 2 ms later. The first check had the same pair at that moment. A quality switch's wait is `M18.1`'s `W5`, for `M18.3`.
  * **Sockets**: those in `TIME_WAIT` grow 0.2–0.5 a second, and the open connections fall from 47–61 to 6–14 as the pace holds.
  * The ripper logs no line per request, so the TV's requests per MiB weren't read.
* **Errors**: no load errors in any run, apart from the AV1 switch's two. Nothing uncaught, no session failures, no `FATAL` and no OkHttp or Okio exceptions.
* **Next**: the user's call. Either close `M18.5`, with UI p90 and 4K's D-pad at the line, and go on to `M18.3` for the start at a resume position, the start stalls and the quality switch; or cut the io threads' cost first, which would mean reading and writing past OkHttp's 8 KiB segments, with a smaller gain likely. The phone on mpv waits for a phone on USB. Whether the Dart ripper goes is the user's call after that.

### [2026-12-13] Task `M18.5`: The Thread Ripper's Load, as One Kotlin Service — Done

* **Status**: ✅ Done 2026-12-13, the user's call after the fourth device check ("Close M18.5, then M18.3").
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code.
* **Where it closed**, on `<physical-tv>` at 4K 杜比视界 with heavy danmaku and the ripper on, against the bar the user confirmed at `M18.2`'s gate:
  * Met: Flutter at 57 fps; the main thread at 16–17 % of a core (46–56 % with the Dart ripper); the ripper at 0.26–0.27 of a core; 4K60 AVC and AV1 without a rebuffer after 10 s; 4K playing 2.4 s after the open; 1080p's frames and main thread.
  * At the line, accepted by the user: UI p90 (24.9 and 25.9 ms) and 4K's D-pad p50 (57.8 and 68.7 ms), each under the bar in one of two runs.
  * Missed, and left to `M18.3`: the start at a resume position (8.9 s against 3.4 s direct, in the second check), and the start stalls on a slow network (one 4K 杜比视界 run in the fourth check stalled twice briefly at 13 and 16 s).
  * `B1`'s pipeline (27–32 Mbit/s in the second check) was the network that day: plain JVM fetches got 32–35.
* **Left from it**:
  * The run on `<phone>` on mpv waits for a phone on USB and moves to `M18.7`'s device pass.
  * The Dart ripper stays for platforms other than Android and behind `--dart-define=M18_DART_RIPPER=true`. Whether it goes is the user's call.
  * The ripper's CPU per MiB is now about 2.1–2.3 times `B1`'s plain JVM fetch, most of it in reading the bodies and writing them to the player.
* **Next**: `M18.3`, which starts by timing the waits again on `main` with the Kotlin ripper: the start at 0:00 and at a resume position, 4K's start, a seek outside the buffer, and a quality switch.

### [2026-12-13] Task `M18.3`: Start-Up and Seeking, the Trace Session — Planned

* **Status**: 🔄 In progress: started 2026-12-13, the user's call as `M18.5` closed.
* **Files Changed**: `tool/tv_m18/start_trace.patch` (new, a logging patch for device sessions, never shipped); `docs/tv/PLAN.md` (`M18.3`: where the start at a resume position waits, and the session's runs); `docs/tv/PROGRESS.md`.
* **Why a trace first**: the start at a resume position missed the bar in `M18.5`'s second check (8.9 s against 3.4 s direct), and the wait was in the ripper's start. A local replay of it doesn't show the wait. It used a local CDN with a 40 ms round trip, read both tracks from byte 0 for the index, then from the position. The ripper passed 2 MiB of each track 1.5–2.6 s after the open, and direct took 3.7 s. So the TV's network or Media3 adds it, and the session logs every request to find which.
* **The patch**: Media3's loads, state changes and first frame, from the open (`TvExoTrace`); the ripper's requests, probe, heads, pieces (host, slot wait, head, time, outcome) and automatic mode's levels (`TvRipperTrace`). The ripper's half compiles with the JVM stand-ins; the Mac's build compiles the rest.
* **Next**: the session on `<physical-tv>` (`W1`–`W5`, three each, `W2` direct too), then the biggest wait first.

### [2026-12-13] Task `M18.3`: Start-Up and Seeking, the Trace Session — Measured

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: what the session found), `docs/tv/PROGRESS.md`.
* **The session**: `main` `2787f75` with `tool/tv_m18/start_trace.patch`, `W1`–`W5` three times each, and `W2` direct three times. It ended on the clean build of `2787f75`, and the TV was put to sleep.
* **The waits** (medians, timed as in `M18.1`):
  * `W1` 1080p from 0:00: 2.3 s.
  * `W2` 1080p at a resume position (1:30): 5.9 s through the ripper, 3.4 s direct.
  * `W3` 4K 杜比视界 from 0:00: 2.4 s to the first frame, then stalls of 0.5–7.3 s in its first seconds.
  * `W4` a seek of −10 s: 6.0 s at 1080p, 5.5 s at 4K. At 4K the bytes from the keyframe to the position run to 13–16 MiB.
  * `W5` the quality switch: 4.0 and 3.0 s, quicker than in `M18.1`.
* **Where `W2` waits**:
  * The app's part before the player opens takes 1.1–1.5 s either way.
  * Media3 reads the index first: 0.8–1.2 s through the ripper, 0.3–0.6 s direct.
  * From the request at 1:30 to the first frame: 3.1–5.8 s through the ripper, 1.45 s direct. The first frame needs about 3.3 MiB in order from the keyframe, ten pieces of 338,603 bytes, so each slow piece holds the player.
* **Why the pieces are slow**:
  * **A piece and its one rescue both silent.** 29 copies timed out in the session, all without a byte, at the 5.5 s first-byte watchdog: `estgoss` 10, `mirrorali` 10, `mirrorhw` 5, `mirror14b` 3, `mirrorbd` 1. When a piece's first copy and its rescue both stayed silent, the player waited for both timeouts. The next copy then finished in 0.35–1.1 s on `mirrorcos` or `mirror08c`. These were `W3`'s stalls too. One rescue trickled 180 KB over 15.5 s.
  * **Rescues went to slow nodes.** A piece's other copies are ordered by speed, so rescues often went to mirrors that are slow to answer. Heads per host (median / p90, and the share of copies that waited over 1 s): `mirror08c` 320 / 1087 ms, 11 %; `mirrorhw` 926 / 2559 ms, 62 %; `estgoss` 37 %; `mirrorbd` 43 %; `mirror14b` 61 %. `mirrorakam` and `mirrorcosov` answered quickly, but only early in a stream. `mirrorali`'s first copies had slow heads too (1.1–2.1 s).
  * **The rescues came late.** They started 0.28–3.1 s after a piece's first copy (median 0.92 s), and 12 of 33 waited for a free connection, up to 1.18 s.
  * **Sometimes every node was slow at once**, which looks like the TV's link, and no choice of node helps there.
* **Next**: a third copy for a piece whose copies are all silent, and rescues on nodes that answer quickly, measured locally first (below).

### [2026-12-13] Task `M18.3`: A Third Copy for a Silent Piece — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Under the user's pick on 2026-12-13 ("Close M18.5, then M18.3"), which gave `M18.3` the start at a resume position and the start stalls. Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperHosts.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What changes**, the first two only while the player holds under 10 s, as at a start and after a seek, when it waits on each piece in line:
  * **A third copy.** Once a piece's first copy and its rescue are both silent (no byte yet, or none for a check's interval, and the latest past one and a half usual heads), a third copy goes out to the next node. It takes the place of the copy silent longest, which is cancelled, so the piece keeps the connections it had and 线程数 still bounds them all.
  * **Rescues on nodes quick to answer.** The ripper keeps each node's usual wait for a head (a moving average, silent waits counted too). A piece's rescues go to the nodes quickest to answer, and its first copy stays where upstream puts it. Nodes not measured yet count as the ripper's usual head.
  * **Silent nodes avoided for a while**, at any time: a copy that lost its piece to another copy after sending nothing for three usual heads (at least 1 s) blocks its node for the next pieces as a failure does (6 s, doubling), without counting toward a ban.
  * At a start the head race is as before, and once the player holds 10 s a piece has two copies as `M18.5` left it.
* **How it was checked**:
  * A new test, `aPieceWhoseTwoCopiesAreSilentGetsAThirdAtAStart`: a 3 MiB read where two of three local nodes stall every request for 10 s after its first MiB, and the third runs at 256 KiB/s. It took 12.7 s with two copies, 8.2 s when the third copy waited for a free connection, and about 3.9 s with the third copy taking a silent one's place. The bytes match, and the test asks for under 6 s.
  * All 56 of the ripper's Kotlin tests pass, among them the one that keeps eight connections at most under eight threads.
  * The local replay of a resume start (eight local nodes, three slow to answer, one often silent, several seeds) is no slower than `main`, and a little quicker from the resume's head. It doesn't reproduce the TV's link-wide slow spells.
* **Design notes**:
  * Sending the third copy on top of the two, past 线程数, was tried first and broke the test that keeps the connections within 线程数, so it takes a silent copy's place instead.
  * `pieceCandidates` stays as upstream's, since the resolver's fixtures check it against upstream; the rescues' order is changed after it, in the proxy.
  * A trickling copy (bytes, but slowly) isn't silent, so it keeps its place; the pace and the watchdog's gaps cover it as before.
* **The trace patch**: `tool/tv_m18/start_trace.patch` applies to the new code, and also logs each third copy (`copy … after 2 silent`). Its ripper half compiles with the JVM stand-ins.
* **Next**: the session's runs again on `<physical-tv>`, with the patch.

### [2026-12-13] Task `M18.3`: The Third Copy on the TV — Checked

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check), `docs/tv/PROGRESS.md`.
* **The session** (t2): `main` `7bbd882` with `tool/tv_m18/start_trace.patch`, the runs of the trace session (t1) again, three each, and one 3-minute 4K 杜比视界 heavy-danmaku run. The TV refused the Mac's adb key first, and the user paired it again. It ended on the clean build of `7bbd882`, with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep. 无痕模式 was on for every run, health never hung, every decoder start was `hwRender:1, secure:0, gdec:0`, and no guard stop fired.
* **Stalls fell**: after a start or a seek, 9 stalls of 37.2 s in all became 7 of 14.7 s. In `W3`'s first 10 s of play, 4 stalls of 12.0 s became 4 of 8.1 s, and no open stalled after 10 s. The 5.5 s timeouts fell from 29 to 11, and none reached the 15 s limit (t1: 1).
* **The opens didn't get quicker** (playing, median and range, in s; direct the same day 3.14 against t1's 3.35):

  | Wait | t1 | t2 |
  | :--- | :--- | :--- |
  | `W1` 1080p from 0:00 | 2.33 (2.30–2.59) | 2.33 (2.07–3.52) |
  | `W2` 1080p at 1:30 | 5.94 (5.35–8.62) | 6.78 (4.19–6.79) |
  | `W3` 4K 杜比视界 from 0:00 | 2.38 (2.36–3.22) | 3.32 (3.12–3.38) |
  | `W4` −10 s at 1080p | 6.00 (3.55–6.38) | 5.52 (5.32–8.78) |
  | `W4` −10 s at 4K | 5.48 (3.82–7.50) | 5.22 (4.07–6.43) |
  | `W5` to 杜比视界 | 4.04 (3.90–4.46) | 4.97 (4.02–6.50) |
  | `W5` back to 1080p | 3.03 (2.70–3.13) | 4.00 (3.09–4.17) |

  Three runs each don't separate `W2` from the network's noise, but `W3`'s three opens and `W5`'s switches were all at or past t1's slowest.
* **The third copies**: 96, a median 1.9 s after the piece's first copy (t1's next copy came only after a 5.5 s timeout). The third finished its piece in 53, the first rescue in 36, the first copy in 2, and the next round, after all three failed, in 4 (6.2 s median). A piece was done a median 0.91 s after its third copy went out. In 83 the third replaced a silent first copy or rescue, which had run 0.78–4.61 s.
* **Where long waits remained**: pieces whose copies were all on slow or silent nodes, the third included. `mirrorhw` was slowest again (second copies' head 2.2 s at the median) and took 16 of the 96 third copies, with a 2.8 s head when it answered. Its cancelled copies took 0.4–3.7 s to end, and 3 failed on `UnknownHostException`, which suggests a slow name lookup, though the trace can't tell it from the connect.
* **Once the player holds 10 s nothing regressed**: in the heavy run, no rebuffer after the first 10 s, Flutter at 58.1 fps, UI p90 21.8 ms, the main thread at 15.1 % of a core, and the ripper at 0.17 of a core (0.078 s per MiB, over a longer window than the fourth check's, so not a saving).
* **Errors**: none uncaught, no `FATAL`, no ANR, no ripper errors. Load errors as in t1: `W2` direct's 403s from `mirrorakam`, and `W5`'s pairs as an old session closes (`unexpected end of stream`, then a `ConnectException` to the loopback proxy).
* **Reading it**: the change does what it was for, the stalls in a start and after a seek, but a start's first seconds were slower in `W3` and `W5`. One likely cause, from the code: each replaced copy also took its node out for 6 s or more, as a failure does, and a node taken out is left out of the rescues and of the next request's nodes. With 83 replacements, that left the rescues to fewer nodes, `mirrorhw` among them.
* **Next**: the third copy without taking a silent node out, compared on the TV with t1 and t2 in turn.

### [2026-12-13] Task `M18.3`: Three Builds in Turn on the TV — Measured

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the comparison, and what the start at a resume position still waits for), `docs/tv/PROGRESS.md`.
* **Why**: the first check of the third copy (above) found the opens slower than t1's. A build whose silent copies only count toward their node's answer time, without taking the node out for a while (t3, PR 115 as a draft), was compared with t1 (`2787f75`) and t2 (`7bbd882`), each with the trace patch.
* **The session**: four rounds, the build order turned each round (t1, t2, t3 / t2, t3, t1 / t3, t1, t2 / t1, t2, t3). Each build ran `W2`, `W3` and `W5` once a round, each in a fresh app process, and `W2` direct ran at the start and the end. It ended on the clean build of `7bbd882`, with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep. 无痕模式 was on for all 38 runs, health never hung, all 62 decoder starts were `hwRender:1, secure:0, gdec:0`, and no guard stop fired.
* **The waits** (playing, median and range, in s):

  | Wait | t1 | t2 | t3 |
  | :--- | :--- | :--- | :--- |
  | `W2` 1080p at 1:30 | 7.65 (6.19–17.56) | 8.72 (7.96–9.72) | 8.06 (6.81–9.94) |
  | `W3` 4K 杜比视界 from 0:00 | 3.42 (3.27–3.59) | 3.68 (3.17–3.83) | 3.55 (3.37–9.31) |
  | `W5` to 杜比视界 | 6.52 (4.18–9.35) | 4.80 (3.87–6.31) | 5.34 (4.70–7.99) |
  | `W5` back to 1080p | 2.94 (2.62–6.09) | 4.05 (2.69–4.58) | 2.92 (2.72–3.84) |

  `W2` direct took 3.48 s at the end (7.27 s at the start, an open that hit 403s on `mirrorakam` and reopened). With four runs each, the rounds vary more than the builds, and no build is clearly quicker to open.
* **Stalls and timeouts**: in all runs, t1 stalled 8 times (22.1 s), t2 7 times (18.2 s) and t3 4 times (11.2 s), though one t3 open of `W3` waited 6.2 s between its first frame and playing, which isn't counted as a stall. The 5.5 s timeouts were 30, 9 and 21, 13 of t3's in one `W5` run where `mirrorali` and `mirrorhw` were silent at once. In t1, 13 pieces had their first copy and their rescue both time out and started over 5.8–11.0 s after the first copy, the old behaviour the third copy replaced.
* **The third copies**: t2 115, t3 106. The third finished its piece in 60 (a median 1.01 s after it went out) and 45 (1.79 s); the next round, after all three failed, in 3 and 8.
* **Taking a silent node out didn't narrow the rescues**: in an open's first 10 s, the rescues went to a median of 10 nodes in each build. Without it (t3), `mirrorhw` got more copies (224 against 181) and more timeouts (8 against 2); its heads were about 1.7 s at the median in every build.
* **Errors**: none uncaught, no `FATAL`, no ANR, no ripper errors. `W5`'s usual pairs as an old session closes, and in one t2 `W5` a `SocketTimeoutException` during 杜比视界's playback with no stall.
* **Reading it**: t2, the third copy as on `main`, keeps its place: fewer timeouts than t3, and its third copies won sooner. PR 115 was closed unmerged. The first check's slower opens were the network's variation, not the change.
* **What the start at a resume position still waits for**: from the request at 1:30, the head race takes 1.2–1.8 s before any piece starts, about as long as direct's whole 1.4–1.6 s to the first frame. Then about 3.2 MiB comes in pieces of about 330 KiB, each its own request on its own node, and the first frame waits for the slowest. Direct reads the same bytes on one connection in about a second.
* **Next**: pieces that start with the head instead of after it, and the first bytes streamed from the head's node as direct does, while the pieces work ahead. Measured locally first, then on the TV.

### [2026-12-14] Task `M18.3`: What the Start at a Resume Position Waits For — Measured

* **Status**: 🔬 Measured, from the traces of the two sessions above (t2 and t3, 64 opens). No device was used. Markdown only, in the same commit as the change below.
* **Per connection** (ok video copies, bytes over the time after their head): 16.2 Mbit/s at the median. A new connection's copies ran at 5.2 Mbit/s with a 1,021 ms head, and a reused one's at 17.7 with a 297 ms head; a 1 MiB piece on a reused connection ran at 18.6. 66 % of all ok copies spent less time transferring than waiting for their head.
* **Silence is on new connections**: 741 of the 773 video copies silent for 1.5 s or more were on new connections. On reused ones, `estgoss`, `mirrorali`, `mirror14b` and `mirror08c` finished 92–96 % of their copies.
* **`W2` from a fresh app process** (9 opens): the head's race sent 8 copies to 8 nodes, all on new connections. The winner's head took 0.97–1.56 s, and the head was sent 1.16–1.84 s after the request. The race's other copies were cancelled, closing their connections. The first 12 pieces (331 KiB each) then went out together, all to the winner's node in 9 of 11 opens: one took the head's connection, and the others opened 10–11 new ones (heads 0.95–1.24 s at the median per open). The 13th waited for one of the 16 slots. The first frame came 0.07–0.56 s after the 14th piece.
* **Warm**: in the same process 26 s later, with the connections still open, the same start had its head in 0.43 s and its first frame 1.97 s after the request, against 3.5 s direct that evening.
* **The slowest pieces**: in 6 of the 9 fresh starts the last of the first 13 pieces came 2.5–3.8 s after the median one, in 5 of them because first copies on new connections never answered. When `estgoss` won the race, 3–8 of its first copies never answered.
* **The index read** used `mirrorakam` (an original), whose new connections answered in 236 ms; the head's race never tries the originals.

### [2026-12-14] Task `M18.3`: Connections Opened While the Index Is Read — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What changes**:
  * **Connections opened ahead**: as the player opens a track, the ripper opens two connections to each node a start races (up to 9), each with a one-byte request, once per node in a session. They run while the player reads the index, about a second, and take no slot: in a slot they waited behind the index read's pieces until too late. A node's answer time is recorded for the rescues' order.
  * **The race's answered copies finish**: a start's race no longer cancels the copies that have their response head; they read their 64 KiB, so their connections stay open and their nodes are measured. The first pieces after the head wait up to 0.3 s for them, then spread over those nodes by speed and reuse their connections, instead of all going to the winner's node on new ones.
* **How it was checked**:
  * A new test, `aStartAtAResumePositionUsesConnectionsOpenedWhileTheIndexIsRead`: three local nodes where a new connection's first answer takes 500 ms more; the player reads 4 KiB from byte 0, waits 0.7 s, then asks for 2 MiB at 8 MiB. 1.04 s and 4 new connections without the warm-up, 0.20–0.21 s and 0–1 with it, in three runs.
  * Two tests adjusted for the warm-ups' one-byte requests: `aRequestFromTheFileStartNeedsNoSeparateProbe` runs without them (a separate probe would also be one byte), and `unknownPathsCannotTurnTheListenerIntoAnArbitraryUrlProxy` checks that only the registered node's warm-ups reached the CDN.
  * All 57 of the ripper's Kotlin tests pass.
  * The local replay of a resume start, with nine nodes, new connections 0.6 s slower than reused ones and one new connection in ten silent: the head 2.09 → 1.48 s from the open, the 4 MiB after the position 4.19 → 2.57 s (8 seeds each), about a third fewer new connections in all. With the warm-up alone, the 4 MiB came as soon, but the first MiB 0.6 s later, and with more new connections.
* **Design notes**:
  * Warm-ups outside the slots raise the session's connections above 线程数 for about a second at an open, by up to 18. They download a byte each.
  * A node that ignores the range would send the whole file to a warm-up, so only a one-byte 206 answer is read; anything else is closed.
  * A start from 0:00 doesn't wait for the warm-ups: its probe doubles as the head, as before.
* **Next**: `tool/tv_m18/start_trace.patch` for the new code (it logs each warm-up and the kept copies), then `W2`, `W3` and `W5` on `<physical-tv>`, the new build against `main`, in turn.

### [2026-12-14] Task `M18.3`: Connections Opened Ahead, on the TV — Checked

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only, in the same commit as the change below.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check), `docs/tv/PROGRESS.md`.
* **The session**: m = the build before the change (t2, the same code as `main` before PR 117) and n = `93ced41` (PR 117), each with `tool/tv_m18/start_trace.patch`. Four rounds, the order turned each round (m, n / n, m / m, n / n, m); in each, each build ran `W2` (1080p at 1:30), `W3` (4K 杜比视界 from 0:00) and `W5` (1080p to 杜比视界 and back), each in a fresh app process. `W2` direct ran at the start and the end. All 26 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, secure:0, gdec:0`, no guard stop, health quick after each, and no uncaught error, `FATAL`, ANR or ripper warning. It ended on the clean build of `93ced41`, with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep.
* **The waits** (first frame, median and range, in s, from `am start` for `W2` and `W3`, from the key for `W5`):

  | Wait | m | n |
  | :--- | :--- | :--- |
  | `W2` 1080p at 1:30 | 8.98 (7.22–10.46) | 8.59 (7.47–24.01) |
  | `W2`, from the request at 1:30 | 6.69 (4.96–8.08) | 6.10 (4.96–21.58) |
  | `W3` 4K 杜比视界 from 0:00 | 2.93 (2.67–3.23) | 3.16 (2.96–3.32) |
  | `W5` to 杜比视界 | 5.85 (2.27–6.03) | 6.59 (1.65–11.79) |
  | `W5` back to 1080p | 2.67 (2.08–3.38) | 2.24 (1.91–2.99) |

  `W2` direct: 3.34 and 3.94 s to the first frame, without a stall.
* **`W2`, from the request at 1:30** (medians, m against n): the head sent 1.35 against 1.16 s; the first piece done 2.01 against 2.10, since n waits up to 0.3 s for kept copies first; all 13 first pieces done 6.35 against 5.75. The index read took 0.2 s longer on n (1.13 against 0.93 s), so from the app's start the head left at the same time. Four opens each, so a hint only.
* **The warm-ups miss a fresh app's head race**: they start as the player opens, 1.18–1.27 s before the request at 1:30, and their new connections answered after 2.3–2.9 s at the median per open, while the race's own new connections answered 1.04–1.28 s after the request. None had answered when the race went out, every race copy in all 8 opens was on a new connection, and 0–2 of the first 13 pieces used a warm-up's connection. A warm-up's new connection took 1.6–2.3 times as long as a piece copy's to the same node; they start 18 at once, which may be why (not measured).
* **Where they help**: on `W5`'s switches 3–13 of the 18 had answered before the request, most on pooled connections (head 374 ms at the median); 153 piece copies over the evening used a warm-up's connection (head 332 ms). The first copy to each mirror in a process answered in 1,161 ms at the median against 2,054.
* **Kept copies**: 12 kept lines with 16 copies, 12 of them done within the 0.3 s. When they finished in time (two opens) the first 13 pieces spread over two or three nodes and were all done 4.61 and 5.40 s after the request, against m's 4.86–7.78 s. When they didn't, all 13 went to the winner's node, as on m.
* **The slow open** (n, round 2, 21.6 s from the request): two pieces' first copies never answered, their rescues timed out at 5.5 s, and their third copies on `mirrorali` answered and then trickled 257 and 294 KB until the deadline. m's watchdog treats a trickle the same.
* **Stalls and errors**: m 6 stalls (16.2 s), n 5 (10.1 s), nearly all in `W3`'s first seconds. 5.5 s timeouts: m 1, n 7, in five races of two runs. Silent copies: m 7.2 %, n 5.9 %. No piece got anything but 206 or no answer; no 4xx, 429 or 5xx. `W5`'s usual loopback pairs at the switches, alike in both. 28 of 357 warm-ups failed: `estgoss` hung until 15.4–16.7 s in one of its two warm-ups in 9 of 20 opens, holding a connection and an io thread; `mirrorhw` had 6 `UnknownHostException`s, as on evenings without warm-ups.
* **Reading it**: the warm-ups and kept copies make `W2` a little sooner and switches back quicker, without CDN trouble, but don't reach a fresh app's head race, and `W2` still takes about 8.6 s against direct's 3.3–3.9. They stay as they are on `main`. `W3` from 0:00 starts in about 3 s: its probe doubles as the head and comes from the play API's own node, and the first pieces follow it. The start at a resume position only races the mirrors. The change below lets it race that node too.

### [2026-12-14] Task `M18.3`: The Play API's Own Node in a Resume Start's Race — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperHosts.kt`, `TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperHostsTest.kt`, `TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What changes**:
  * A track remembers the node that served its probe, the first bytes the player read. When that node isn't one of the mode's mirrors (the play API's own node, `mirrorakam` on `<physical-tv>`), a start at a resume position or a seek races it with the mirrors for the head.
  * While the player holds under 10 s, it stays among the nodes each batch of pieces is spread over, weighted by its measured speed like the mirrors. Once the player holds 10 s, the pieces go to the mirrors only, as before.
  * A start's first pieces always include the head's node, with the measured nodes beside it. Before, a node outside the mirrors could only be there when nothing else was measured.
  * Nothing changes when the probe came from a mirror, or while that node rests after a failure or is banned.
* **How it was checked**:
  * New tests: `aStartAtAResumePositionRacesTheNodeThatServedTheIndex` (two mirrors whose answers take 600 ms and the original at once; the head at 8 MiB comes from the original and 2 MiB arrive in under 600 ms; it fails on `main`) and `aStartLeadsWithTheProbesNodeWhenTheMirrorsLeaveItOut` (the order, and not while the node rests).
  * `parallelChunksArriveInExactFileOrderWithSharedConnectionLimit` now runs without warm-ups. Since PR 117 a node's two warm-ups, which take no slot, could lift its peak past the limit for a moment, failing it about one run in four on `main` too.
  * All 59 of the ripper's Kotlin tests pass.
  * The local replay of a resume start (nine mirrors at a 300 ms round trip, one new connection in ten silent, and the original at 80 ms; 7 seeds each), from the open: the head 1.43 → 0.75 s, the 4 MiB after the position 2.32 → 1.46 s, 16 MiB 4.09 → 2.62 s. Keeping the node only for the first batch gave 0.76, 1.89 and 3.84 s. With the original near but at an eighth of the mirrors' rate per connection, the 4 MiB came 0.7 s later (3.20 s against 2.54, 4 seeds), as a start from 0:00 already does on such a node. With no original, the times matched `main`'s (the 4 MiB 2.55 s against 2.57, 6 seeds).
* **Design notes**:
  * A start from 0:00 already took its head and first pieces from this node through the probe. This makes a start at a resume position, a seek and a quality switch's reopen do the same.
  * Its weight follows its measured speed, so a slow original gets fewer pieces once the mirrors are measured. Its first pieces still go to it while nothing else is measured, which is the slow case above.
  * The dead-link verdict still counts the mirrors only: a refusal from the original doesn't make a link dead.
* **Next**: `W2`, `W3`, `W4` and `W5` on `<physical-tv>`, this build against `main`, in turn, with `W2` direct at both ends to tell the evening's network, and the original's rate per connection read from the trace.

### [2026-12-14] Task `M18.3`: The Play API's Own Node, on the TV — Checked

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check, and what's left after it), `docs/tv/PROGRESS.md`.
* **The session**: m = `93ced41` and o = `0056d76` (PR 118), each with its own `tool/tv_m18/start_trace.patch`. Four rounds, the order turned each round (m, o / o, m / m, o / o, m); in each, each build ran `W2` (1080p at 1:30), `W3` (4K 杜比视界 from 0:00), `W4` (1080p at 1:30, about 15 s of play, then a seek of −10 s) and `W5` (1080p to 杜比视界 and back), each in a fresh app process. `W2` direct ran at the start and the end. All 34 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, secure:0, gdec:0`, no guard stop, health quick after each, and no uncaught error, `FATAL`, ANR or ripper warning. It ended on the clean build of `0056d76` (the tree of `main`'s merge `77e09e8`), with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep.
* **The waits** (median and range, in s, from `am start` for `W2`, `W3` and `W4`'s open, from the key for the seek and `W5`):

  | Wait | m | o |
  | :--- | :--- | :--- |
  | `W2` 1080p at 1:30, first frame | 6.20 (5.97–12.26) | 4.96 (4.76–5.45) |
  | `W2`, from the request at 1:30 | 3.79 (3.61–9.67) | 2.42 (2.36–3.06) |
  | `W3` 4K 杜比视界 from 0:00, first frame | 3.14 (2.74–3.41) | 2.97 (2.78–3.17) |
  | `W3`, playing | 3.83 (3.57–4.01) | 4.64 (4.05–10.28) |
  | `W4` open at 1:30, first frame | 10.14 (8.21–12.37) | 4.70 (4.44–5.31) |
  | `W4` seek −10 s, first frame | 2.91 (1.97–3.34) | 1.05 (0.82–1.60) |
  | `W5` to 杜比视界, first frame | 4.57 (4.33–5.18) | 2.53 (1.64–3.56) |
  | `W5` back to 1080p, first frame | 2.68 (2.35–4.79) | 2.65 (2.07–3.12) |

* **The play API's node** was `mirrorakam` in every run, for video and audio. On o it won 19 of the 20 head races it joined (heads of 49–112 ms at the median by wait, against 254–1,080 ms for m's winning mirrors) and finished nearly all of the first 13 pieces. In `W2` and `W4`'s opens those were in 0.83–2.15 s after the request, against 3.35–9.84 s on m. Per connection, against the mirrors in the same runs: a head in 217 ms on a new connection (1,060) and 67 ms on a reused one (289); 1,312 KiB/s a copy on a new connection (953) and 2,197 on a reused one (2,069).
* **Until the player holds 10 s, then the mirrors**: before that point the node finished 799 of o's 870 video pieces in `W2` and `W4`; after it, the mirrors got 260 of the next 276 first copies. The other 16 came where the player's buffer fell back under 10 s, or where it asked again after a mirror's piece trickled and the node won the new race. o reached the 10 s sooner: 3.4–5.7 s after the request against 4.9–11.9.
* **What m's slow opens waited on**: in `W2`'s slowest open and all four of `W4`'s, a mirror's piece whose first copy, on a new connection, sent nothing or a few KB and was cancelled; a rescue or third copy finished it 5.7–9.8 s after the request. On o, 11 of 12 opens and seeks let the first frame through on a piece the node finished on a reused connection.
* **Stalls**: m 5 (8.0 s), o none. Four of m's were `W3`'s, 1.2–3.8 s after it started playing: m's `W3` takes its first 15 pieces from the node through the probe, then every piece from the mirrors, and each stall waited on one of pieces 16–31 whose first copy, on a mirror's new connection, never answered. On o the node served 54–56 of `W3`'s first 60 pieces.
* **`W3` played later on o** (4.64 s against 3.83). Its first frame came as soon, but with the same bytes held (3.94 MiB of video, 2.06 MiB of audio, the amount m started on) the player became ready 1.22–1.65 s later, against 0.38–1.10 s on m, and o held those bytes at about the same time (0.22 s later, 0.75 s sooner, 0.16 s later in rounds 1–3). The trace logs the ripper's pieces, not the player's reads, so where that time went isn't known. The TV's CPU, shared by a busier ripper and the 4K decoder's start, is one candidate, not tested.
* **One long wait on o** (round 4, `W3`, 7.38 s between the first frame and playing): the node's copy of piece 5 ended short of its range (`ProtocolException`, after 170 KB); its rescue on `mirrorali` went out, and when both counted as silent a third copy went to `mirrorhw` in place of the rescue. `mirrorhw`'s DNS was failing in that process, and its copy hung alone 6.7 s until its timeout. Another mirror then finished the piece.
* **Errors**: no copy got a status but 206, and none a 403. Silent copies: m 5.2 %, o 2.7 %. 5.5 s timeouts: m 12, o 16 (`mirrorhw`'s DNS in two). 4 of the node's 3,003 copies on o ended short (`ProtocolException`), each covered by a rescue. `W5`'s usual loopback pairs at the switches, alike in both, and on o one player read timeout while a mirror's piece trickled, after which the player asked again from that byte. Warm-ups failed 30 of 427 (m) and 25 of 428 (o), mostly `estgoss` timeouts and `mirrorhw`'s DNS.
* **`W2` direct** took 6.69 and 6.79 s that night: the play API put one track on `mirrorakam`, and the player's own request to it got 403 four times before it opened the backup on `mirrorcosov`, 3.5–3.7 s in all. Without that, about 3.0–3.3 s, as the night before. The ripper's requests to the same node got 206 throughout.
* **Reading it**: the node stays as PR 118 left it. The start at a resume position is now 4.96 s against about 3.0–3.3 s direct, still 1.7–2 s over against the bar's 1 s: the first 13 pieces are in 1.1 s after the request, the first frame 1.3 s later, and the index read before the request takes about 1.1 s against 0.3–0.6 s direct. `W3` playing 0.8 s later is a regression to find. And a third copy shouldn't replace a silent copy when the piece's other copy has already ended.

### [2026-12-14] Task `M18.3`: A Third Copy Beside a Piece's Only Running Copy — Fixed

* **Status**: 🔨 Built, in the Kotlin ripper only. Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch` (it logs how many copies are running when a further one goes out, and more, below), `tool/tv_m18/no_opener.patch` (new), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in the check above, a piece's first copy ended short and its rescue was still silent. Both counted as silent, so a third copy went out and took the place of the copy silent longest, which was the rescue, the only one still running. The third hung on a node whose DNS was failing, alone, for 6.7 s.
* **What changes**: a further copy takes the place of a silent copy only while two are running. When one has already ended, it runs beside the other.
* **How it was checked**: a new test, `aFurtherCopyKeepsTheRescueWhenTheFirstCopyHasEnded` (from 1 MiB on, the fastest node ends every body halfway, the next answers after 1.5 s and the slowest after 10 s): 3 MiB under 4.5 s, against about 16 s on `main`, where it fails. Its local CDN gained a node that cuts its bodies short. All 60 of the ripper's Kotlin tests pass.
* **Next**: on the TV with the next check, which looks for why `W3` plays later with the play API's node. For it, `tool/tv_m18/start_trace.patch` also logs what the player holds every 100 ms after an open (until a second after it plays) and when each of a request's first 16 MiB was passed to the player, and `tool/tv_m18/no_opener.patch`, applied after it, builds the same code with a start racing the mirrors only, as before PR 118.

### [2026-12-15] Task `M18.3`: A Track's First Bytes Passed On as They Arrive — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperHosts.kt` (a comment), `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch` (it logs when the length is known and when the probe is done), `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: a track's first request from the player, from byte 0, got nothing until the probe's whole 64 KiB were in, though the player reads the index from the first few KiB. On `<physical-tv>` (`M18.3`'s checks) the probe took 0.42–0.61 s from the play API's node, which answered a new connection in about 0.22 s, and through the ripper the index read ended 0.5–0.8 s later than direct.
* **What changes**:
  * The response head goes to the player as soon as a copy of the probe answers, since the file's length comes with that answer, and the probe's bytes follow as they arrive, from whichever copy has the most.
  * The probe finishes its 64 KiB on work of its own even after the player moves on, so its connection stays open for the next request instead of closing mid-body. Before, the player only moved on once the 64 KiB were in.
  * The node whose copy answered first is the one a start at a resume position races (PR 118 took the race's winner, nearly always the same node).
  * A probe that fails before any copy answers still gets the player a 502 (or a 403 for a dead link). One that fails after its answer cuts the response, as a piece failing later does, and the player asks again.
  * A request from byte 0 with a probe already done, a `HEAD`, and the one-byte probe of a first request at a resume position are as before.
* **How it was checked**:
  * A new test, `theFirstBytesFromTheFileStartReachThePlayerAsTheyArrive` (a node that sends 64 KiB in a second): the first 4 KiB in under 0.5 s, against 0.94 s on `main`, where it fails; the rest of the 64 KiB the same bytes.
  * `connectionsStayOpenForTheNextPieces` now runs without warm-ups. They take no slot, so how many connections a session holds at its peak, and so how many the next finds idle, depended on their timing; it failed once in a full run.
  * All 61 of the ripper's Kotlin tests pass.
* **Next**: on the TV with the next check, after the report on why `W3` plays later.

### [2026-12-15] Task `M18.3`: Why 4K Plays Later With the Play API's Node — Measured

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: why 4K plays later), `docs/tv/PROGRESS.md`.
* **The session** (2026-12-14): p = `f433fb6` (PR 119's head, the start racing the play API's node) and q = the same with `tool/tv_m18/no_opener.patch` (the start racing the mirrors only, as before PR 118), both with `tool/tv_m18/start_trace.patch`, so they differ in that patch alone. Six rounds, the order turned each round; in each, each build ran `W3` (4K 杜比视界 from 0:00), then `W2` (1080p at 1:30), each in a fresh app process. `W2` direct ran at the start and the end. A sampler on the TV read every app thread's CPU, the TV's media processes and the cores every 0.23–0.41 s (asked for every 200 ms; each sample read over 100 files), and from round 3 or 4 on each thread's run-queue wait (`schedstat`) and every process. All 26 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, secure:0, gdec:0`, no guard stop, health quick after each, no uncaught error, `FATAL` or ANR. All four cores stayed at 1.8 GHz, 49–55 °C. It ended on the clean build of `main` (`be94839`), with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep.
* **The waits** (median and range, in s):

  | Wait | p | q |
  | :--- | :--- | :--- |
  | `W3` first frame, from the player's open | 1.97 (1.70–2.19) | 2.14 (1.96–2.40) |
  | `W3` ready and playing, from the open | 3.76 (2.67–3.91) | 2.90 (2.69–3.21) |
  | `W3` 5 s of video played, from `am start`, stalls added | 10.04 | 10.94 |
  | `W3` stalls in the first 20 s of play | 1 in 6 runs (1.19 s) | 7 in 6 runs (1.48 s a run) |
  | `W2` first frame, from the request at 1:30 | 2.52 (2.10–3.81) | 4.27 (3.33–11.70) |
  | `W2` playing, from the request at 1:30 | 2.67 (2.22–3.94) | 4.51 (3.44–11.87) |

* **The TV is full during a start.** From the open to playing in `W3`, 3.8 of the TV's 4 cores were busy on both builds, all four over 90 % in most of the samples. The app took about 1.4–1.7 cores: the ripper 0.54 (p) and 0.45 (q), Dart's workers 0.3, the main thread 0.2, garbage collection and the JIT 0.13, ExoPlayer 0.13, raster 0.11. The rest: `hwcomposer` 0.3, `surfaceflinger` 0.2, audio 0.1, the decoder's HAL 0.06, and the test's own tools (`adbd`, `logcat`, `logd`, the sampler) about 0.6. On average 6.4 of the app's threads waited for a core at any moment.
* **The ripper held video it hadn't passed on.** It held the first 4 MiB of `W3`'s video in order 2.74–3.38 s after `am start` on p, sooner than q (2.88–3.85 s), but wrote them to the player at 3.70–5.11 s, later than q (3.78–4.07 s). From the head sent to ready, video it held but hadn't written added up to 2.23 s on p and 1.12 s on q (a lower bound: a piece counts as held when a copy finishes, its bytes flow earlier). Meanwhile the player's video loader was asleep, waiting for bytes (ready to run 11 % of the time on p, 19 % on q).
* **The loop thread waited for a core.** Every write to the player, every piece's start and end and every check of a piece's copies runs on the ripper's one loop thread, and each write is a hop to an io thread and back. In those holds the loop was ready to run 89 % of the time on p and 97 % on q, and ran for only 12–15 % of that. It runs at the same priority (nice 0) as the 31–46 io threads reading the bodies, Dart's workers and ExoPlayer's loaders, all of which waited 75–85 % of the time they were ready. The main thread waited 4–5 % (Android runs it in real time for about the first 5 s), ExoPlayer's playback thread (nice −16) 40 %, raster (nice −5) 64–68 %.
* **Why p's loop had more to do.** The play API's node is fast, so p filled the 12 MiB a track may fetch ahead of the player at once: by the time it wrote video's MiB 4, p had ended 55 copies and fetched 13.7 MiB, q 29.5 copies and 6.4 MiB, at about 8–10 ms of the loop's CPU a copy. At the same 15 % of the time it was ready, p's loop wrote MiB 4 about 0.6 s later (1.0 s over all six runs), and p was ready 0.8 s later. p's quickest run fetched the least before ready.
* **After the start, p plays better.** q took the head and the next 15 pieces from the probe's node, then sent first copies to the mirrors; in 5 of 6 runs the piece that completed MiB 5 had its first copy on `mirrorali` or `mirrorhw`, which sent nothing for 2.0–3.2 s, and the player stalled. p's first copies all went to the play API's node until it held 10 s.
* **`W2`: from the 13 pieces to the first frame**, 0.88 s on p (0.23–1.30) and 0.35 s on q: the ripper wrote the pieces 0.56 s (p) and 0.10 s (q) after it held them, the same wait for the loop, and the player took 0.2–0.6 s to read them and decode 75 frames from the keyframe to 1:30.
* **The index read through the ripper still ends 0.6–0.7 s after direct's.** The player cancelled its later byte-0 load 1.29 s (p) and 1.20 s (q) after the open, direct 0.57–0.59 s.
  * 0.43–0.56 s is the probe's race, before the player has both headers. Its three copies start 0, 0.12–0.20 and 0.30–0.38 s after the request, and the second won 19 of 24 races. 16–18 warm-ups started 0.09–0.21 s before it, and those that answered took about 2 s to their heads.
  * 0.15–0.24 s comes after the headers: in 7 of 12 runs the video loader had read past the probe's 64 KiB (up to 114,623 bytes) and let go of its byte-0 load only when the second piece came in. That piece's copy starts only once the probe is in, and took 0.17–0.79 s.
* **The decoders** started 1.04–1.09 s (`W3`) and 1.35–1.39 s (`W2`) after the open, and took 0.15–0.20 s; the first frame came 0.9–1.1 s after, waiting for bytes. They aren't on the critical path.
* **Errors**: no status but 206 and no load error on any ripper run. Silent copies: p 2.0–2.4 %, q 3.3–3.5 %. 5.5 s timeouts on pieces: p none, q 8. **`W2` direct** got 403s from `mirrorakam` again at both ends and played after 7.3 s; the ripper's requests to it got 206.
* **Reading it**: the play API's node stays. 4K's later start is the ripper's loop thread waiting for a core on a full TV, with p giving it twice the work before the start. Next: the loop and the writes to the player ahead of the reads, then the index read's two waits.

### [2026-12-15] Task `M18.3`: The Ripper's Loop and Its Writes Ahead of Its Reads — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in the check above, a start kept `<physical-tv>`'s four cores busy, and the ripper's loop thread waited for a core 84 % of the time it was ready to run, at nice 0 beside its 30–46 io threads. Video it held reached the player 1–1.5 s late, and 4K was ready 0.8 s later with the play API's node, which gives the loop more to do. The loop needs about a tenth of a core.
* **What changes**:
  * The loop thread runs at Java's priority 7, which Android maps to nice −4 (`ANDROID_PRIORITY_NORMAL - 4`): under the UI's threads (the main thread at −10, raster at −5) and ExoPlayer's playback thread (−16), ahead of the reads.
  * The writes to the player, and their closes, run on threads of their own (`tv-ripper-out-*`) at the same priority, so a write waits neither for a core behind the reads nor for an io thread.
  * The io threads, which connect and read the CDNs' bodies, are set to the normal priority (nice 0, as before). A new thread takes its creator's priority, often the loop's, so each one sets it.
* **How it was checked**: a new test, `theLoopAndTheWritesToThePlayerRunAheadOfTheReads`, reads the threads' priorities after a fetch. A desktop JVM doesn't schedule by them, so the timing can only be measured on the TV. All 62 of the ripper's Kotlin tests pass. `tool/tv_m18/start_trace.patch` and `no_opener.patch` still apply.
* **Next**: the index read's two waits, then both on the TV against the check's build.

### [2026-12-15] Task `M18.3`: The Probe's Copies at Once — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in `M18.3`'s fourth check the index read through the ripper ended 0.6–0.7 s after direct's. 0.43–0.56 s of it was the probe's race: its three copies went out 0, 0.12–0.20 and 0.30–0.38 s after the request, as upstream staggers them, and the second won 19 of 24 races.
* **What changes**: the probe's copies all go out with the request, as a start's head race already does. The first copy to answer still sends the response head, and the bytes follow from whichever copy has the most (PR 120).
* **How it was checked**:
  * A new test, `theProbesCopiesRaceAtOnce` (the first two nodes answer after a second, the third at once): the first 4 KiB in under 0.25 s, against 0.31 s on `main`, where it fails.
  * `aStartAtAResumePositionUsesConnectionsOpenedWhileTheIndexIsRead` compared a start with and without the warm-ups and wanted 0.4 s between them. The probe's copies now leave a connection open to each node they try, so the start without the warm-ups took 0.42 s instead of 0.5–0.7 s, and the margin no longer held (it already failed now and then on `main`, at 0.51 s). It now checks the start with the warm-ups alone: under 0.4 s, with no new connection. Both timed tests make a first fetch before they time anything, so a test run alone doesn't time the JVM's class loading.
  * All 63 of the ripper's Kotlin tests pass. `tool/tv_m18/start_trace.patch` and `no_opener.patch` still apply.
  * `aLinkThatDiesMidResponseIsCutAndTheRetryGetsA403` failed once in CI, and 2 of 80 runs on `main` locally: the pieces after the head go out together, and the local CDN sometimes logged the second piece's request, sent before the link was found dead, after the player had seen the cut and the test had counted the requests. The test now counts once no request has come for 200 ms, before and after the retry (80 of 80 runs pass).
* **Tried and dropped**: the pieces after the probe started with its answer instead of after its 64 KiB, so the bytes the player reads past 64 KiB before it lets go of its first request come sooner (0.15–0.24 s on the TV). The next piece was asked for at once instead of a second in, but `aFurtherCopyKeepsTheRescueWhenTheFirstCopyHasEnded` took 3.3 s against 1.75 s, five runs each, because the first pieces were sized before any piece was measured; and when the player moved on right after the index, the cancelled pieces closed the connections the warm-ups had opened (a resume start 0.21 → 0.42 s). That wait stays for now.
* **Next**: on the TV with the loop's priority (PR 121) and the first bytes passed on as they arrive (PR 120), against PR 119's build.

### [2026-12-15] Task `M18.3`: The Loop's Priority and the Index Read, on the TV — Checked

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check of PRs 120–122), `docs/tv/PROGRESS.md`.
* **The session**: r = `1c73176` (PRs 120–122) and p = `f433fb6` (PR 119's head, the fourth check's p), each with its own `tool/tv_m18/start_trace.patch`. Six rounds, the order turned each round; in each, each build ran `W3` (4K 杜比视界 from 0:00), then `W2` (1080p at 1:30), each in a fresh app process, with every thread's CPU and run-queue wait sampled. `W2` direct ran on r at the start and the end. All 26 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, secure:0, gdec:0`, no guard stop, health quick after each, no uncaught error, `FATAL` or ANR; all four cores at 1.8 GHz, 49–55 °C. It ended on the clean build of `1c73176`, with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep.
* **The priorities**: on r, `tv-ripper` and its 2–3 `tv-ripper-out` threads ran at nice −4 in every run, and the 33–44 `tv-ripper-io` threads, OkHttp's and ExoPlayer's loaders at 0. The main thread ran in real time (`SCHED_FIFO`) for most of each start on both builds, then at −10.
* **The waits** (median and range, in s):

  | Wait | p | r |
  | :--- | :--- | :--- |
  | `W3` first frame, from the player's open | 1.95 (1.75–2.78) | 1.90 (1.69–2.00) |
  | `W3` ready and playing, from the open | 3.69 (3.36–4.10) | 3.07 (2.92–3.23) |
  | `W3` 5 s of video played, from `am start`, stalls added | 10.19 | 9.50 |
  | `W3` stalls in the first 20 s of play | 1 in 6 runs (4.74 s) | 1 in 6 runs (1.10 s) |
  | `W2` first frame, from the request at 1:30 | 2.43 (2.18–2.60) | 2.16 (1.97–2.40) |
  | `W2` playing, from the request at 1:30 | 2.65 (2.40–2.97) | 2.34 (2.09–2.84) |
  | `W2`'s request at 1:30, from the open | 1.24 | 1.05 |

  In the fourth check the mirrors-only build was ready 2.90 s after the open in `W3` and stalled in all six runs.
* **Held, not yet written**: the video the ripper held but hadn't passed to the player, summed from the head to ready, fell from 2.45 s to 1.76 s in `W3` (1.12 s with the mirrors only), and from 1.78 s to 1.31 s in `W2`. Per MiB in `W3`, 1.5–1.9 s fell to 1.1–1.4 s. MiB 1 was held at the same time from the open on both builds and written 0.45 s sooner on r.
* **The loop**: in those holds it was ready to run 88–91 % of the time on both builds and got a core for 16 % (p) and 19 % (r) of that. It woke about 350 times a second, ran 0.43 ms a wake, and waited 1.83 ms a wake on p and 1.62 on r. Before `W3` was ready it waited 1.72 s in all on r and 2.36 on p; the mirrors-only build's loop waited 1.93 s, more than r's, yet held less unwritten, with less work (0.33 s of the loop's CPU, against 0.47, and 30 copies ended by ready, against 55). So the writes wait behind the loop's other work, and the run-queue wait only stretches it. The writer threads cost 18–30 ms in all.
* **The UI**: the main thread waited 5 % of its runnable time on r and 10–11 % on p, above the loop either way. Raster (nice −5) waited 67 % against 64 %, 0.63 against 0.59 ms a wake, with the same 0.11 of a core. The main thread's 100 ms `buf` lines had a gap over 0.2 s before playing in 3 of 12 runs on r (at most 0.29 s) and 2 of 12 on p (0.21 s). The waits moved to the threads at nice 0: the io threads waited 27–28 % longer a wake, Dart's workers 8–62 %.
* **The index read** (`W2`, s from the open, r against p): the byte-0 requests reached the ripper at 0.07–0.09 s; the probe's three copies now start within 0.07 s of each other, against 0, 0.12–0.16 and 0.30–0.35 s, and the play API's node (`mirrorakam`) won all 24 races on both builds. The response heads went at 0.53 and 0.59 s (0.70, 0.68), about 0.4 s of it the node's HTTP head; the node sends the 64 KiB right after it, so passing the probe on as it arrives gained about 0.03 s here. Video was enabled at 0.72 s (0.81) and the later byte-0 load cancelled at 0.94 s (1.16): 0.24 s after, against 0.12–0.14 s direct. In 4 of 6 r runs the video loader had read 3,412 bytes into the second piece and let go only once that piece was done, 0.21–0.38 s after its head; in the other two it let go 0.11 s after, as direct does.
* **From the request at 1:30** (`W2`, r): the 15 pieces the first 4 MiB needs were in after 1.32 s on both builds; the 4 MiB were written at least 0.61 s later (0.96 on p); the first frame came 0.29 s after (0.15), with 75 frames decoded from the keyframe. From the player's request, direct reached its first frame 0.66–0.73 s sooner, about the write's wait.
* **CPU** (`W3`, the open to playing): 3.89 of 4 cores busy on r, 3.85 on p. The app 1.54 and 1.51 cores, the ripper 0.64 and 0.61, over a shorter start on r (about 2.0 core-seconds a start, against 2.3). 7.7 app threads waited for a core at any moment on r, 6.1 on p.
* **Stalls**: each waited on one piece whose first copy went to a node that sent nothing. In p's, its two rescues sent nothing either, each until its 5.5 s timeout, before more copies went out. In r's, the rescue answered 1.1 s before the stall but sent its 0.28 MiB slowly.
* **Errors**: no status but 206, no load error. Silent copies 2.6–3.5 % on both. 5.5 s timeouts on pieces: p 6, r 4. Warm-ups failed 18 of 214 (p) and 23 of 209 (r), mostly `estgoss` timeouts and `mirrorhw`'s DNS. **`W2` direct** got 403s from `mirrorakam` at the start (7.1 s) and played from `mirrorcosov` at the end (4.0 s from `am start`).
* **Reading it**: PRs 120–122 stay. 4K is ready as soon as with the mirrors only, without their stalls, and the resume start is 0.3 s quicker. What's left is mostly the ripper's writes waiting behind its loop's other work: at least 0.6 s of `W2`'s gap to direct, and 1.1–1.4 s a MiB in `W3`'s start. Next: the writes to the player off the loop thread. Then a further copy for a piece whose rescue is silent too, and the byte-0 load's wait for the second piece.

### [2026-12-15] Task `M18.3`: The Writes to the Player Off the Loop — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperPace.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in `M18.3`'s fifth check, with the loop at nice −4, the video the ripper held but hadn't written still came to 1.76 s in all before `W3` was ready (1.1–1.4 s a MiB), and at least 0.61 s in `W2`, about the gap left to direct. The loop was ready to run 88 % of the time and got a core for a fifth of it, and the mirrors-only build's loop waited longer yet held less unwritten, with less work. Every write was one of the loop's turns, so the writes waited behind the copies' races and timers.
* **What changes**:
  * Each response has a writer, on a thread of the `out` pool (nice −4, as since PR 121). It waits for the piece at the head of the response's line, writes its bytes to the player as a copy receives them, and moves to the next piece once the player has the whole piece. The copy's io thread wakes it directly; the loop isn't involved.
  * The loop still requests the pieces in order and adds each to the line. When the writer finishes a piece, it posts the loop a refill, so the 12 MiB window ahead (2 MiB for audio) stays full. A piece whose download fails, or ends without all its bytes in a copy, returns to the loop, which reads its result as before: an error ends the response.
  * The probe's first bytes (PR 120) go through the same writer, the response head with them in one hop. A start at a resume position writes its head and its first 64 KiB in one hop too, instead of two.
  * Once the player holds 10 s, video still goes out 256 KiB at a time (`M18.5`); the writer waits for that much, or the piece's end.
  * For the writer to read the copies from its own thread: a copy publishes its array and length as one value (so a probe clipped to a short file can't pair one with the other), a piece's copies are in a copy-on-write list, and the pace counts the bytes passed on atomically and keeps the player's buffer level in a volatile field.
* **How it was checked**:
  * A new test, `bytesThatHaveArrivedReachThePlayerWhileTheLoopIsBusy`: the loop is held for 1.5 s while the first piece after the head arrives at 256 KiB/s. The player gets 256 KiB in the next second (four runs), against none on `main`, where the test fails.
  * All 64 of the ripper's Kotlin tests pass. The timed tests ran five times each with the change: `theFirstBytesFromTheFileStartReachThePlayerAsTheyArrive`, `theProbesCopiesRaceAtOnce`, `aStartAtAResumePositionUsesConnectionsOpenedWhileTheIndexIsRead`, the closing and seeking tests and `aLinkThatDiesMidResponseIsCutAndTheRetryGetsA403`, with no failure.
  * `tool/tv_m18/start_trace.patch` is regenerated for the writer: its `wrote` lines now come from the writer's thread. It applies with `no_opener.patch` on top, and the ripper's tests pass with it applied.
* **Next**: on the TV against `1c73176`, as in the fifth check: the video held but not written, `W3`'s ready, `W2` from the request, and the byte-0 load's wait for the second piece.

### [2026-12-16] Task `M18.3`: A Piece Whose Copies Are All Silent — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in `M18.3`'s fifth check, one 4K run stalled 4.74 s. Its piece's first copy sent nothing for 2.0 s and was replaced. Its two rescues then sent nothing either, each until its 5.5 s timeout. Only then did the piece go to other nodes, one of which brought it in 1.5 s. While the player holds under 10 s, a piece's race has three nodes, and once each has had a copy, nothing more was sent until the copies failed.
* **What changes**:
  * While the player holds under 10 s, the race's timer keeps checking once each node has had a copy, four times a second.
  * When every copy has sent nothing for 2 s, or for three usual heads if that is longer, the race ends, and the piece goes to the next nodes at once (a new race, as after the copies' failures).
  * The silent copies are cancelled. Their nodes are avoided for a while, as for any copy silent past three heads (since 2026-12-13).
  * A copy that sends slowly still counts as sending, so a piece that trickles, like the other 4K stall's rescue, still waits.
  * Once the player holds 10 s, the timeouts stay as they were.
* **How it was checked**:
  * A new test, `aPieceWhoseCopiesAreAllSilentGoesToTheNextNodes`: three fast nodes answer every request from 1 MiB on and then send nothing, and a fourth, slower node works. 2 MiB took 3.5–4.0 s (four runs), against 7.0–7.2 s on `main`.
  * All 65 of the ripper's Kotlin tests pass. The rescue and timeout tests ran four times each without a failure.
  * `tool/tv_m18/start_trace.patch` gains a `silent` line, for when a piece moves on this way. It applies with `no_opener.patch` on top, and the new test passes with it applied.
* **Next**: on the TV, with `M18.3`'s sixth check's report (the writes off the loop, PR 124).

### [2026-12-16] Task `M18.3`: The Writes Off the Loop, on the TV — Checked

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check of PR 124), `docs/tv/PROGRESS.md`.
* **The session** (`M18.3`'s sixth check, 2026-12-15): h = `c93c02d` (PR 124) and r = `1c73176` (the fifth check's r, the same APK), each with its own `tool/tv_m18/start_trace.patch`. Six rounds, with the order turned each round. In each round, each build ran `W3` (4K 杜比视界 from 0:00), then `W2` (1080p at 1:30), each in a fresh app process, with every thread's CPU and run-queue wait sampled. There was no direct run; the comparison with direct uses the fourth and fifth checks' four.
  * All 24 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, secure:0, gdec:0`, no guard stop, health quick after each, and no uncaught error, `FATAL`, ANR or load error.
  * The streamed trace logs lost 18 of about 9,000 lines; each run's was rebuilt from its full logcat. The fifth check's sums, rechecked the same way, don't change.
  * It ended on the clean build of `228d308`, with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep.
* **The waits** (median and range, in s):

  | Wait | r | h |
  | :--- | :--- | :--- |
  | `W3` first frame, from the player's open | 2.05 (1.78–2.37) | 1.61 (1.45–1.76) |
  | `W3` ready and playing, from the open | 3.30 (3.02–3.58) | 2.53 (2.13–3.30) |
  | `W3` 5 s of video played, from `am start` | 9.60 | 8.96 |
  | `W3` stalls in the first 20 s of play | none | none |
  | `W2` first frame, from the request at 1:30 | 2.23 (1.97–2.49) | 2.25 (1.77–6.37) |
  | `W2` playing, from the request at 1:30 | 2.46 (2.10–2.76) | 2.47 (1.91–6.53) |
  | `W2`'s request at 1:30, from the open | 1.20 | 0.95 |

  r was a little slower than in the fifth check (`W3` ready 3.07 s then). The mirrors-only build was ready 2.90 s after the open in the fourth check.
* **Held, not yet written**: summed from the head to ready, 0.04 s (0–0.94) in `W3` against 1.61 s, and 0.07 s (0–0.28) in `W2` against 1.22 s. On h, MiB 1–4 reached the player before the copy that held them had finished. In h's one high run, the player's video loader was waiting for a core.
* **`W2`**:
  * The write's lag, from the pieces 4 MiB needs to its write, went from 0.66 s to none (−0.08 s). The first frame needs a little over 5 MiB at 1:30. r's came 0.71 s after the pieces to 5 MiB were in, as they were written, and h's 0.26 s after.
  * But on h, those pieces were in later: 1.94 s from the request, against 1.36. In 3 of 6 h runs, the play API's node (`mirrorakam`) left some copies silent for 0.7–1.1 s, after nothing or about 7 KB, before they were cancelled. In one of those runs, the rescue's node took 4 s to answer. No earlier `W2` run had any (0 of 18), yet PR 124 changes nothing in how copies are requested; the logs don't show why.
  * Without those three runs, h's first frame came 1.77–2.14 s after the request, against 1.97–2.49 on r.
  * PR 125, which moves a piece on once all its copies are silent for 2 s, would have cut the slowest run's wait.
* **The index read** (`W2`, from the open, h against r):
  * Video was enabled at 0.57 s (0.70), and the later byte-0 load was cancelled at 0.86 s (1.10).
  * The player reads 3,412 bytes past the probe's 64 KiB before it lets go of its byte-0 video load. Those bytes are in the second piece, so in 5 of 6 h runs it let go only as that piece came in, 0.14–0.26 s after its head. Direct lets go 0.12–0.14 s after video is enabled.
* **The loop and the writers**:
  * From the open to `W3`'s ready, the loop ran 0.32 s and waited 1.18 s on h, against 0.51 s and 1.93 s on r. It ended 37.5 copies against 58.5, and woke 294 times a second against 376.
  * Each h run had two `tv-ripper-out` threads at nice −4, one per track's response, using 0.02 of a core and waking 130–180 times a second.
  * ExoPlayer's loaders woke 275 times a second in `W3` (183 on r), as the writes are smaller.
* **The UI**: the main thread's wait was unchanged in `W3` (4.6 % of its runnable time, against 4.1 %). In `W2` it waited more only in the three slow runs. Raster (nice −5) waited 69 % against 65 % in `W3`, and less in `W2`. The main thread's `buf` lines had a gap over 0.2 s before playing in 4 of 12 h runs and 2 of 12 r runs; the largest were 0.30 s on h and 0.40 s on r.
* **CPU** (`W3`, the open to playing): 3.86 of 4 cores busy (3.88). The app used 1.48 cores (1.57), and the ripper 0.59 (0.66), about 1.5 core-seconds a start against 2.2.
* **Errors**: none reached the player (no load error, retry or IOException). The copies: 4 timeouts on h and 6 on r, and one cut by the node on r, finished by another. Silent copies were 1.9–2.6 % on both builds.
* **The fifth check's missing lines**: in two h runs and one r run, the byte-0 audio race logged no `probe`, `head` or `sent` line. The player had read its 5,101 bytes and let go before the request's code got past the probe. It cost nothing.
* **Reading it**: PR 124 stays. 4K is ready sooner than with the mirrors only, without their stalls, and the ripper no longer holds what the player waits for. The resume start now waits on the CDN. Next:
  * PR 125 on the TV, with more `W2` rounds and whether the node's silent copies used new or reused connections;
  * the byte-0 load's wait for the second piece.

### [2026-12-16] Task `M18.3`: A Probe of 128 KiB — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in `M18.3`'s sixth check, at a resume start, the player read 68,948 bytes of its byte-0 video load before it let go of it: 3,412 bytes past the probe's 64 KiB. Those bytes were in the next piece, a request of its own. In 5 of 6 runs the player let go only as that piece came in, 0.14–0.26 s after its head. Direct lets go 0.12–0.14 s after enabling video, having read 57,344 bytes; the player reads a little past what it needs when more is there.
* **What changes**:
  * A track opened from byte 0 is probed with its first 128 KiB instead of 64 KiB (`PROBE`). The probe still doubles as the head, and its bytes still go to the player as they arrive (PR 120).
  * The pieces after the probe start once its 128 KiB are in. In the fifth check the probe's 64 KiB came 0.02–0.03 s after its head from the play API's node, so they should start about that much later.
  * A start at a resume position keeps its 64 KiB head.
* **How it was checked**:
  * A new test, `theFewBytesThePlayerReadsPastTheIndexComeWithTheProbe`: with every head taking 400 ms, the first 68,948 bytes from byte 0 took 0.40 s, against 0.81 s on `main`, where it fails.
  * `aRequestFromTheFileStartNeedsNoSeparateProbe` now expects the first request to be the 128 KiB probe. `bytesThatHaveArrivedReachThePlayerWhileTheLoopIsBusy` holds the loop once the player is past the probe, in the first piece.
  * All 66 of the ripper's Kotlin tests pass.
* **The trace**: `tool/tv_m18/start_trace.patch` now ends each `piece` line with how the copy got its connection: `conn=new` with the time to connect, `conn=reused`, or `conn=none`, and the node's address. This is for the play API's node, whose copies sat silent in 3 of the sixth check's 6 resume starts. It applies with `no_opener.patch` on top.
* **Next**: on the TV with PR 125, with more `W2` rounds than `W3`.

### [2026-12-16] Task `M18.3`: The Check of PRs 125 and 127 — Measured

* **Status**: 🔬 Measured on `<physical-tv>`.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check of PRs 125 and 127), `docs/tv/PROGRESS.md`.
* **The session** (`M18.3`'s seventh check, the night of 2026-12-15): h = `61d1e1c` (PR 127, with PR 125) and r = `b592787` (PR 125 alone), both with `61d1e1c`'s `tool/tv_m18/start_trace.patch`, so the trace tells new connections from reused ones on both. Six rounds of `W3` (4K 杜比视界 from 0:00) and `W2` (1080p at 1:30), then four more rounds of `W2`, the order turned each round, each run in a fresh app process.
  * All 32 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, gdec:0`, no guard stop, health quick 0.13–0.21 s, no uncaught error, `FATAL`, ANR or load error, and no stall.
  * It ended on the clean build of `c7a89d3`, with the TV asleep.
  * The figures are the report's, after two rounds of cross-checks (written 2026-12-16; an earlier draft of this entry had the run's first figures).
* **The waits** (median and range, in s; `W2` 10 runs and `W3` 6 per build):

  | Wait | r | h |
  | :--- | :--- | :--- |
  | `W3` first frame, from the open | 1.63 (1.27–1.72) | 1.60 (1.33–1.78) |
  | `W3` ready and playing, from the open | 2.44 (2.12–2.95) | 2.19 (2.02–2.65) |
  | `W3` stalls in the first 20 s | none | none |
  | `W2` first frame, from the open | 2.97 (2.71–4.49) | 3.02 (2.76–4.56) |
  | `W2` playing, from the open | 3.22 (2.96–4.61) | 3.21 (2.91–4.71) |
  | `W2` first frame, from the request at 1:30 | 1.87 (1.66–3.09) | 2.05 (1.80–3.58) |
  | `W2` playing, from the request at 1:30 | 2.15 (1.81–3.21) | 2.24 (1.95–3.73) |
  | `W2`'s request at 1:30, from the open | 1.15 (0.83–1.40) | 1.00 (0.83–1.14) |
  | `W2` video enabled to the byte-0 load let go | 0.23 (0.10–0.55) | 0.11 (0.10–0.15) |

* **The probe**: the player let go of its byte-0 video load as soon as direct does (0.12–0.14 s), so it asked for 1:30 0.15 s sooner. The extra 64 KiB cost about 0.03–0.04 s at the median on three tracks, and none on `W2`'s audio.
* **Where h's `W2` time goes after the request**: both builds skip the same 75 frames, and from the buffer passing 1:30 to the first frame takes the same time (0.13 s against 0.14). The difference comes before that: from the first 5 MiB written to the buffer passing 1:30, 0.19 s on h against 0.06 s (from 4 MiB written, 0.30 against 0.15). That time is on the player's side: every run asks for the same offset, the bytes it needs are in the first 5 MiB, and they are written and flushed by then. The buffer's times come from a 100 ms tick, so the gap is about one tick at the median.
* **The play API's node at the resume start** (`mirrorakam`, in the 3 s burst):
  * 16 of h's 577 copies there were silent, in 6 of 10 runs, against 4 of 569 on r (all in one run).
  * 15 of h's 16 were on new connections: 15 of 126 copies on new connections (12 %), against 4 of 85 on r (5 %). 12 of the 15 took 0.5–0.86 s to connect, against about 0.14 s usually. They came in clusters at +0.36–0.53 s, when 7–11 connections were opening at once, though two runs with as many had none. The 13 copies on reused connections started in the same moments all answered, in 32–193 ms.
  * In the first second after the request, h opened 13 new connections to that node (8–14) and reused 7 (3–10); r opened 9 (0–13) and reused 9.
  * Other nodes: 50 silent copies on h and 56 on r in all; `mirrorhw` answered none of its 25 connected copies in the burst.
* **PR 125**: its `silent` line never fired. R6h's longest all-silent stretch was 1.31 s from the copy's start, under its 2 s.
* **Reading it**: PR 127 stays (the player's first load is let go as soon as direct's, and 4K is ready sooner). The resume start's copies on new connections to the play API's node are silent far more often than on reused ones. Next: connections to that node opened while the index is read, and a trace of the player's side after the first 5 MiB.

### [2026-12-16] Task `M18.3`: Connections to the Index's Node While the Index Is Read — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in the seventh check the resume start's silent copies on the play API's node were nearly all on new connections (15 of 16), and copies on reused ones almost never went silent (12 % of copies on new connections, one on a reused one). The warm-ups at register (2026-12-14) open two connections to each mirror but none to that node, which a start at a resume position sends its head's race and most of its first pieces: about 20 copies in the first second after the request.
* **What changes**:
  * Once a track's probe first answers, the ripper opens 8 connections (`WARM_OPENER`) to the node that answered, a one-byte request each, outside the slots, as the other warm-ups. The player is reading the index then, and asks for its resume position about a second later.
  * Once a session for each node: the video's and the audio's probes most often answer from the same node, and both tracks share the connections.
* **How it was checked**:
  * A new test, `aStartAtAResumePositionUsesConnectionsToTheIndexsNodeOpenedWhileTheIndexIsRead`: two mirrors answer after 600 ms; the index's node answers at once but takes 500 ms for a new connection. After a 4 KiB index read and 1.2 s, the 2 MiB at 8 MiB came in 141–154 ms with no new connection to that node, against 613–623 ms and 3 new ones on `main`, where it fails.
  * `twoMibOfMediaDoesNotBecomeDozensOfTinyRoundTrips` and `audioIsNotFetchedAs64KibRoundTrips` now count the media requests without the one-byte warm-ups.
  * All 67 of the ripper's Kotlin tests pass, and eight of the timing and closing tests passed four runs each.
  * `tool/tv_m18/start_trace.patch` applies as it is.
* **Next**: `W2` on the TV against `61d1e1c`, counting new and reused connections to that node at the start, and `W3` for any cost of the extra connections.

### [2026-12-16] Task `M18.3`: The Code Review's Ripper Fixes — Built

* **Status**: 🔨 Built, in the Kotlin ripper only. Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperPace.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `TvRipperPaceTest.kt`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: the user asked for the findings of a read-only review of M18's ripper code (on `c7a89d3`, 2026-12-16) to be addressed in this thread. Four are fixed here; the fifth, a lead on the loopback `ConnectException` at a quality switch, is the next fix.
* **What changes**:
  * **A link that dies mid-response** (high, reproduced): a piece of a link already found dead fails before its first suspension, inside the request for it. Its end ran the fill inline, before the cursor moved past the piece, so the fill asked for the same piece again, recursing until the stack overflowed. The overflow was swallowed and the cursor went backward as the frames unwound. The review's run on a 40 MiB file made 6,374 piece requests over 13 starts in about 1.5 s of the loop's time. A piece's end now asks for the next pieces on the loop's next turn (`TvRipperThreads.later`), and the fill asks for none once the link is dead: the piece that found it ends the response, as before.
  * **Failures in work posted to the loop**: the scheduled executor kept them in futures no one read, so a throw in a posted fill would have left a response waiting without a trace. They now reach the handler the ripper's other threads use, and count as uncaught.
  * **A warm-up's read**: it read its one byte without holding the call, so a cancel's close could cross threads mid-read, the Okio close PR 105 fixed for pieces. It now holds the call, as a piece's read does.
  * **A stale buffer signal after a seek**: a signal the player sent before its new request could land after it, and for that one signal the seek looked held (bigger pieces, no move past silent copies, gathered writes). The pace now ignores the player's signals for 0.5 s after a new request (`SETTLE_MS`); the player sends ten a second at most, and its buffer after a seek is near 0 for longer than that.
* **How it was checked**:
  * A new test, `aLinkThatDiesOnALongFileRequestsNoPieceAgain`: on a 40 MiB file whose link dies after the probe, 2 piece requests and no uncaught failure, against 794 piece requests with the old fill.
  * A new pace test, `aSignalSentBeforeASeekDoesNotMakeItLookHeld`; `aSeekIsAtFullSpeedUntilThePlayerSaysItHoldsEnough` now sends its signals after the 0.5 s.
  * All 69 of the ripper's Kotlin tests pass, none with an uncaught failure from posted work. `tool/tv_m18/start_trace.patch` and `no_opener.patch` apply as they are.
* **Next**: the quality switch's loopback `ConnectException`.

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

### [2026-12-16] Task `M18.3`: A Switch of Quality Without Load Errors — Built

* **Status**: 🔨 Built, for the Kotlin ripper (the Dart ripper off Android still ends its session first). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperBridge.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `lib/services/thread_ripper/ripper_player.dart`, `test/thread_ripper_player_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: the last finding of the M18 code review (2026-12-16), a lead. At every `W5` switch since `M18.5`'s first check the player logged two load errors as the old session closed: `unexpected end of stream`, then a `ConnectException` to the loopback 2 ms later. `RipperPlayer.open` closed the old session, and the bridge's open closed it again, before `player.open` swapped the media; until then the player still read the old media from it.
* **What changes**:
  * `RipperPlayer.open` no longer closes the old session when the next one opens in Kotlin. The bridge hands it to the new session (`TvRipperProxy.takeOver`), which ends it on its own first request from the player, after 10 s (`REPLACED_MS`), or when it closes itself, whichever comes first.
  * The player's automatic concurrency reports to the newest session only: a replaced session no longer clears its listener or reports its demand when it ends after the new one has started.
  * An open that isn't through the ripper, or a player's close, ends the session at once, as before.
* **How it was checked**:
  * A new test, `aSessionThatReplacesAnotherKeepsItServingUntilThePlayerAsksTheNewOne`: after the new session opened, the old one still answered a read with the right bytes; once the new one was asked, the old one's port refused within 2 s, and the automatic mode still had the new session's listener (it was lost when the old session's close cleared it).
  * `thread_ripper_player_test.dart`'s overtaken opens now expect one `close`, the player's own, after the three opens.
  * All 70 of the ripper's Kotlin tests and the Dart player's 9 tests pass; the Dart files analyze clean. The bridge is compiled in CI only.
* **Next**: `W5` on the TV, with its load errors counted.

### [2026-12-16] Task `M18.3`: The Check of PRs 129, 132 and 133 — Measured

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check of PRs 129, 132 and 133), `docs/tv/PROGRESS.md`.
* **The session** (`M18.3`'s eighth check, 2026-12-16; the report was recomputed from the raw logs by four independent checkers):
  * j = `6299404` (PR 129) against h = `61d1e1c` (the seventh check's build), each with `tool/tv_m18/start_trace.patch`: six rounds of `W3` and `W2`, then four more of `W2`, the order turned each round, each run in a fresh app process.
  * k = `4f5b6e6` (PRs 132 and 133) against j, with the trace: four rounds of `W5` (1080P to 杜比视界 4K and back) and of the AV1 switch on the 4K60 video, then two `W2` on k.
  * All 50 runs ended cleanly: 无痕模式 read back on, every decoder start `hwRender:1, gdec:0`, health quick after each, no guard stop, no uncaught error, `FATAL` or ANR.
  * It ended on the clean build of `8ed3bf9`, with 默认画质 1080P 60帧 and 线程撕裂者 read back on, and the TV asleep. The TV stayed awake from the last run to the end steps, about five hours, as the run chain didn't end with them; for about 20 minutes of that the Mac couldn't reach it, for a reason not found.
* **The switch** (medians from the HUD key, 4 switches a cell, in s):

  | Switch | Build | First frame | Playing | Load errors | Stalls in 20 s |
  | :--- | :--- | :--- | :--- | :--- | :--- |
  | Up, 1080P to 杜比视界 4K | j | 1.46 (1.42–1.80) | 1.80 | 8, in 4 of 4 | none |
  | | k | 1.81 (1.66–4.01) | 2.20 | none | none |
  | Down, to 1080P | j | 2.11 (1.67–2.78) | 2.27 | 7, in 4 of 4 | one, 2.68 s |
  | | k | 1.85 (1.72–2.57) | 2.09 | none | none |
  | AV1 | j | 3.53 (2.10–4.44) | 3.56 | 8, in 4 of 4 | one, 0.63 s |
  | | k | 3.58 (2.14–3.96) | 3.60 | none | none |

  * On j, every switch had one `unexpected end of stream`, and the player retried the old load in all 12; the old port refused 11 of those retries (`ConnectException`). On k the player made no retry and logged no load error.
  * The times are the same within four switches a side: the open comes 0.19–0.21 s after the key on both. k's slowest up switch (4.01 s) waited on silent pieces at the byte-0 read and at MiB 3. Both of j's stalls were silent pieces, not the switch's errors.
  * The AV1 switch's data is in by about 1.8 s; its decoder then takes 2.3 s at the median to the first frame. `M18.5`'s fourth check took 6.70 and 4.41 s.
* **The warm-ups to the index's node** (j against h, median and range; `W2` 10 runs, `W3` 6):

  | Measure | h | j |
  | :--- | :--- | :--- |
  | `W2` first frame, from the request at 1:30 | 1.97 (1.81–3.38) | 1.97 (1.36–2.57) |
  | `W2` first frame and playing, from the open | 2.97 and 3.14 | 3.15 and 3.47 |
  | `W2`'s request at 1:30, from the open | 0.99 | 1.12 |
  | New and reused copies to `mirrorakam` in the first second | 12.5 and 4.5 | 5 and 10.5 |
  | A new connection's connect, median and slowest a run (ms) | 165 and 588 | 103 and 263 |
  | `mirrorakam`'s silent copies in the 3 s burst | 15 | 5 |
  | Silent copies in the burst, all nodes | 68 of 844 | 89 of 912 |
  | Opener warm-ups | none | 160, all `206` |
  | Warm-ups answered before the request at 1:30 | — | 7 a run (3–11) |
  | `W3` first frame and ready, from the open | 1.63 and 2.41 | 1.62 and 2.44 |
  | `W3` loop and io threads' run time, the open to ready (ms) | 290 and 1,477 | 282 and 1,582 |

  * The warm-ups do what they were for: the copies at the burst found open connections, new ones connected sooner, and the node's silent copies fell by two thirds. They cost `W3` nothing; its 40 warm-ups mostly replaced connections its copies would have opened.
  * The first frame came no sooner at the median. The slow tail went, and j was sooner in 7 of 10 paired rounds, but the time saved went into a later head, from other nodes' races, slot waits and slow answers. j's extra silent copies were mirrors' head-race copies that held up no data.
  * The request at 1:30 came 0.13 s later on j, spread over every step before it, a third of it before any of PR 129's code runs; it isn't shown to be PR 129's.
  * Possibly a cost, not shown: in 3 of 8 `W2` runs on j, `mirrorakam` lost the second track's probe race while the warm-ups ran, against 1 of 9 on h.
* **PR 132 at the resume start** (k's two `W2`): the first frame 2.01 and 2.17 s from the request (j 1.97), 2.87 and 3.19 s from the open (j 3.15), playing 4.55 and 4.76 s from `am start` (j 4.84): within j's range or better.
* **Stalls**: three of the 34 starts (the ninth check's recount; 28 here at first), each on pieces sent only to mirrors that stayed silent. Two `W2` runs (R5j and R11k) stalled on the same piece, 5.6 MiB past 1:30 about 2.5 s into play, its mirrors silent until PR 125 moved it on (R11k: 1.93 s). In R11k the same mirrors had failed the warm-ups at register. One `W3` run on j (R4j) stalled on pieces sent only to mirrors.
* **Reading it**: PRs 129, 132 and 133 stay. Next: the start's pieces sent only to mirrors that stay silent, the stalls left at a start.

### [2026-12-16] Task `M18.3`: Mirrors That Haven't Answered — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperHosts.kt`, `TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperHostsTest.kt`, `TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why** (the eighth check's logs, read again on the Mac and checked independently):
  * Three of 34 starts stalled (28 here at first; the ninth check's recount), each on pieces whose copies went to mirrors that never answered, while the play API's node (`mirrorakam`) sat idle for 2.6–7.4 s.
  * The node was in each piece's list and never avoided. A piece's other copies are sorted by each node's usual head, and a node with no answer yet counted as the session's average (about 300 ms), ahead of the node's own average (about 320 ms, raised by a few heads of 0.44–0.88 s on new connections). The margins were 16–24 ms.
  * Those mirrors' warm-ups had been waiting 2.3–3.9 s without an answer when the pieces were handed out. Some failed 4–13 s after the pieces' copies started: connects that timed out (8 s) or lookups that failed (9 s), or a connection with no head in 15 s. A failed warm-up was dropped without a trace.
  * The piece that stalled two `W2` runs (R5j and R11k) is the first batch's one piece for a mirror not yet measured (`estgoss` in 19 of 22 runs). Where `mirrorakam` was its first rescue (10 of 22 runs), it was done by 2.4–3.0 s after the request with no stall; where the rescue went to another silent mirror, the player stalled 1.5–1.9 s.
  * In the 4K stall (R4j, 11 s from 5 s into play), the rescues went to mirrors that never connected, and the copies that did answer trickled at about 50 KB/s, which no rule moves on.
* **What changes**:
  * The resolver records each request sent to a node until it answers or ends (`asked`, `settled`): the warm-ups and every copy. A node's answer time (`answerMs`) is at least as long as its oldest unanswered request has waited, so a mirror that hasn't answered in 2 s ranks behind a node that answers in 320 ms.
  * Nodes are told apart by host and port (they were by host), which changes nothing on the CDNs' port 443 and lets the local tests' nodes differ.
  * A warm-up that fails without an answer counts its wait as the node's answer, so it keeps ranking as slow as it was. It is neither avoided nor banned: bans are the session's, and two empty failures would ban a node for both tracks.
  * While the player holds under 10 s, a start's pieces leave out a node with a request waiting over 1.5 s (or three usual heads, if longer). The node stays among each piece's last copies.
  * A trickling copy still holds its piece (R4j's first hole); left for later.
* **How it was checked**:
  * A new test, `aStartsPiecesSkipMirrorsThatHaveNotAnsweredTheirWarmUps`: two mirrors that take connections and never answer, and an index's node whose new connections cost 400 ms. After the index read, the 8 MiB from 8 MiB took 1.04 s (three runs), against 1.66–1.72 s on `main`, where it fails. The ranking alone gives 1.71 s there, as the test's few nodes put every node in each piece's race; the pieces leaving the late nodes out does it.
  * A new resolver test, `aNodeStillWaitingOnAnAnswerRanksAsSlowAsItsWait`.
  * All 72 of the ripper's Kotlin tests pass.
  * `tool/tv_m18/start_trace.patch` is regenerated for the new warm-up code, and its `warm` lines now end with the connection, as the `piece` lines do. It applies with `no_opener.patch` on top, and the traced ripper compiles.
* **Next**: `W2` and `W3` on the TV against `2a0b4a6`, counting the stalls and where the first batch's pieces and rescues went.

### [2026-12-16] Task `M18.3`: The Ninth Check, and a Start's Pieces' Size — Built

* **Status**: 🔨 Built, in the Kotlin ripper only. PR 136 was checked on `<physical-tv>`; the size change isn't on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperHosts.kt` (a comment), `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The check** (`<physical-tv>`, run and read on the Mac, its figures re-derived by three independent checks):
  * `F` = `2f42013` (PR 136) against `B` = `2a0b4a6`, each with `tool/tv_m18/start_trace.patch` (`B` with its own copy, as `F`'s doesn't apply there; `B`'s APK is byte for byte the eighth check's `k`). Eight rounds of `W3` then `W2` on each, the builds' order alternating, all at 1080P 60帧, so this `W3` isn't the eighth check's 4K 杜比视界.
  * All 32 runs ended cleanly: 无痕模式 read back on before each video, hardware decoding, health quick after each round. The TV ended on a clean `114da2d` (默认画质 1080P 60帧 and 线程撕裂者 read back) and asleep.
  * **Stalls**: none in 32 starts (16 on each). The eighth check's count was three in 34 starts, not 28; it is corrected above. The piece that stalled its R5j and R11k came within 2 s on all eight `B` runs, so this check doesn't show that PR 136 prevents those stalls.
  * **The rule**: `F`'s start batches kept off mirrors waiting past 1.5 s, but for one batch in 16 starts, where the bar (three usual heads) sat higher. `B` would have broken it about 170 times. Rescues sent to waiting mirrors fell too: in `W2`, 13 of 71 on `F` against 63 of 130 on `B`.
  * **`W3`**: the same. First frame 1.48 s on both, READY 1.67 s against 1.65 s.
  * **`W2`**: `B` had three slow starts, 5.1–6.0 s from the request to the first frame; `F`'s slowest was 2.69 s. Only one of the three fits the rule; the other two began with `estgoss` winning the head race, which `F` never drew, so the difference may be partly chance (p 0.20). `F` held 10 s sooner (3.68 s against 4.50 s), and none of its pieces before then took over 2 s (`B`: 10).
  * **A possible cost**: in the five rounds where `B` started normally, `F`'s first frame came later every time, by 0.02–0.95 s (median 0.42 s, sign test p 0.06). The gap comes before the buffer passes 1:30.
  * **A likely cause, not shown**: a start's pieces are sized by the number of nodes (`minChunk`: the 2 MiB window over at least four nodes, up to the piece budget), and PR 136 counted only the nodes it left in. `F` cut the window into 4–6 pieces of 0.33–0.5 MB, `B` into 7 of 0.29 MB. PR 136's write-up didn't mention it.
  * **Warm-ups**: `estgoss`'s timed out after about 15.5 s in 15 of 16 `F` starts; `mirrorhw`'s lookups failed after 7.8–9.3 s; `mirror14b` often answered only after 16–33 s. A warm-up has no watchdog, so when one of a node's two hangs, `F` keeps the node out of the start even after the other answered. It cost nothing here.
* **What changes**: a start's pieces are sized by all the nodes again, the late ones too. They are still handed only to the nodes that aren't late.
* **How it was checked**:
  * A new test, `aStartsPiecesKeepTheirSizeWhenMirrorsAreLeftOut`: six mirrors, two that never answer, and the index's node. After the index read, the request from 8 MiB is cut into 7 pieces of 290,231 bytes after its head, as before PR 136. On `main` it fails, with 5 of 406,324.
  * All 73 of the ripper's Kotlin tests pass. `tool/tv_m18/start_trace.patch` and `no_opener.patch` still apply, and the traced ripper compiles.
* **Next**: `W2` only, more rounds, this change against `2f42013` and `2a0b4a6`, to tell whether the pieces' size was the cost and whether the slow starts stay away.

### [2026-12-17] Task `M18.3`: The Tenth Check, PR 137 at a Resume Position — Checked

* **Status**: ✅ Checked on `<physical-tv>`. No code changed.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The check** (`<physical-tv>`, run and read on the Mac, its figures re-derived from the raw logs by three independent checks, which corrected four details and refuted one of its readings):
  * `W2` only, at 1080P 60帧: `G` = `5398f11` (PR 137), `F` = `2f42013` (PR 136) and `B` = `2a0b4a6`, each with `tool/tv_m18/start_trace.patch`, eight rounds in a balanced order. 24 runs.
  * All ended cleanly: 无痕模式 read back on before each video, hardware decoding, health quick after each round. The TV ended on a clean `19fbb51` (默认画质 1080P 60帧, 线程撕裂者 and 无痕模式 read back) and asleep.
  * 无痕模式 turned on by a tap lasts for that launch only (仅本次), so each force-stop leaves the app with it off. The runs don't press 保存为永久, a lasting setting of the user's account.
* **PR 137's shape**: every `G` start batch was 7 pieces of 290,231 bytes, `B`'s shape. `G` kept PR 136's rule: no late node given a start piece (`B`: 52), and 15 of 78 rescues to waiting mirrors (`B`: 58 of 110). `G` held 10 s 0.76 s sooner than `B` (median of the pairs).
* **First frame from the request at 1:30** (medians): `G` 1.96 s, `F` 1.81 s, `B` 1.75 s.
  * Paired by round: `G` − `B` +0.16 s (later in 6 of 8, sign test p 0.29); `G` − `F` +0.05 s (4 of 8). `G` isn't shown back to `B`'s.
  * The whole gap comes before the first MiB. There `G` and `B` made the same choices: the same pieces and the same node for the first two batches, and rescues that delivered nothing.
  * `G`'s first batch reused fewer open connections (40 % against 63 %). How many it can reuse depends on how much of the index read from 0 finished before the request at 1:30, which runs the same code on every build. So it looks like chance, but with eight rounds a cost of 0.1–0.2 s can't be ruled out.
  * The ninth check's lead, the pieces' size, isn't borne out: `G` has `B`'s pieces and is no faster than `F`. A model of each copy's rate shows the TV's link (about 8–9 MB/s) shared between the pieces, not a limit per piece.
* **Slow starts**: none on any build by the first frame; `B` had three of eight in the ninth check. So this check can't show whether PR 137 keeps PR 136's lack of them. Timed to playing, one `F` run took 4.06 s, held by an audio piece on a silent `estgoss`.
* **Stalls**: `G` 0, `F` 0, `B` 1.
  * `B`'s R1 stalled for 0.77 s on the same piece as the eighth check's R5j and R11k: the video at 92.43 s.
  * That piece is always the third batch's trial piece. `B` gives it to the first node without a measured speed: `estgoss` in 7 of 8 runs, `mirrorbd` in R1. `G` finished it by 3.02 s in all eight runs.
  * For R1, PR 136's rule wouldn't have helped, as `mirrorbd` wasn't late. Its ranking of rescues would have, putting `mirrorakam` ahead of `estgoss` and `mirrorali`, which never answered.
  * Pooled, `B`'s build stalled in 2 of 18 `W2` starts, both on that piece. PRs 136 and 137 stalled in none of 24 (the ninth and tenth checks).
* **Side notes**: 12 warm-ups never logged an end (each run ends with a force-stop; a warm-up has no watchdog of its own, its connect and read have the client's 5.5 s and 15 s). In one run two Back presses left the video playing until the next run's force-stop. The full logcat lost two of one run's piece lines.
* **Design notes**: PRs 136 and 137 stay. They keep the trial piece's stall and the slow starts away, and the first frame's 0.05–0.16 s isn't shown to be theirs.
* **Next**: where the starts stand against `M18.2`'s bar on clean `main`.

### [2026-12-17] Task `M18.3`: The Starts Against the Bar — Measured

* **Status**: 🔬 Measured on `<physical-tv>`. No code changed. At the median the starts meet `M18.2`'s bar; closing `M18.3` is the user's call.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The runs** (run and read on the Mac; four independent checks recomputed every figure from the raw logs, and their corrections are applied):
  * Build: `main` `9cbbbe3` with `tool/tv_m18/start_trace.patch`, 04:40–05:46 ET. 26 runs, all clean, in blocks: through the ripper (7), direct with 线程撕裂者 off and read back (13), through the ripper again (6), with health quick between blocks.
  * 4K inside `tool/tv_m17/run.sh`'s guard: no stops, `hwRender:1, gdec:0` on every run. 无痕模式 read back on before each run.
  * The end, in the same chain: a clean `49db545` (byte for byte `9cbbbe3`'s clean build), 默认画质 1080P 60帧, 线程撕裂者 on and 无痕模式 on read back, and the TV asleep.
* **Against the bar** (seconds from `am start`, median and range; direct as its first opens whose host answered / all direct runs timed from their working open, since timing from a reopen flatters direct by about 0.1 s):

  | Workload | Ripper | Direct | Ripper − direct | Over 1 s |
  | :- | :- | :- | :- | :- |
  | Resume at 1:30, 1080P 60帧, first frame (`W2` 6 + `W4`'s open 3) | 4.20 (3.84–5.32) | 3.56 (3.39–3.62, n 3) / 3.45 (3.33–3.62, n 9) | +0.64 / +0.74 | 2 of 9 (5.32, 5.07); 3 of 9 by playing |
  | 4K 杜比视界 from 0:00, playing (`W3` 4 / 4) | 3.79 (3.49–4.73) | 3.10 (n 1) / 2.98 (2.66–3.10) | +0.69 / +0.81 | 1 of 4 (4.73); none by first frame |
  | Seek −10 s, key to first frame (`W4` 3 / 3) | 1.12 (0.83–1.48) | 0.52 (0.50–0.53) | +0.60 | no target in the bar |

  * `W2` alone: 4.22 s against 3.62 / 3.48 s. 4K's first frame: 3.11 s against 2.40 / 2.28 s.
  * Against 2026-12-14's build: `W2` 4.96 → 4.22 s, `W4`'s open 4.70 → 3.97 s, `W3` playing 4.64 → 3.79 s. `W3`'s first frame 2.97 → 3.11 s and the seek 1.05 → 1.12 s, a little later.
* **Direct as the app does it** is about 3 s slower than the ripper:
  * In 9 of 13 direct opens a stream's link named `mirrorakam`: the video's in 5, the audio's in 3, both in 1.
  * `mirrorakam` answered 403 four times; the player failed and the app reopened on `mirrorcosov` 3.74–3.88 s later. So direct took 7.19 s to the first frame at 1:30 and 6.60 s to 4K playing.
  * Each refused request was the player's open-ended read from byte 0, with no `Range` header; the logs can't tell whether the link or the missing `Range` was refused. The ripper's ranged requests got 206 from `mirrorakam` throughout.
* **Where the resume start's extra 0.6–0.75 s goes**, in small parts at every step:
  * 0.14 s before the open, 0.08 s of it the ripper's session set-up;
  * 0.14 s in the index read (0.08 s against direct's first opens; 0.6–0.7 s on 2026-12-15);
  * 0.20 s from the player's load at 1:30 to the ripper's request, and its first bytes 0.23 s after that;
  * 0.24 s for the 5 s of video from the keyframe at 85.1 s;
  * the decoder's start, 222 ms against 92 ms.
* **CPU** (`W2`): with the ripper the TV's four cores sit at 93–98 % from just before the open until past the first frame, against 54–79 % direct. The app takes 1.0–1.3 cores more (the ripper's threads 0.7–0.8). The app's threads at nice 0 queue 6–8 thread-seconds a second against 0.3–1.5, and the ripper's loop thread waited 2–5 times its run time for a core while the request at 1:30 was pending. The player's high-priority threads didn't wait more. This is the user's concern from `M18.1`, the TV's weak CPU shared at the start.
* **4K**: 0.65 s more before the first media. The head takes 0.48–0.70 s, and the first MiB comes 1.16–1.54 s after the request, against 0.75–0.86 s to direct's first media.
* **The seek**: the player's load from 1:30 was still open on the ripper at the key (direct had read the whole file in about 11 s; the ripper's pace sent 1 MiB every 1.1–1.4 s). The player took 0.25–0.75 s to end it before it asked again, and the ripper sent its first bytes 0.05–0.09 s after the new request.
* **The runs over 1 s**:
  * A4 (`W4`'s open): the first MiB took 2.5 s, on a piece whose new connection to `mirrorakam` stalled (7 KB in 0.9 s); a third copy on `mirrorcos` delivered it.
  * B1 (`W2`): the second MiB waited on a `mirrorakam` `ProtocolException` and a rescue.
  * A6 (`W3`): the third MiB waited on two `mirrorakam` pieces, a head of 1.3 s and then a stall; playing waits for about 1 s of buffer.
  * The third batch's trial piece (the tenth check's) went to a node not yet measured in 6 of 9 opens (`mirrorcos` or `mirrorali`). It held the sixth MiB 0.3–1.3 s, and twice needed a `mirrorakam` rescue. In 6 of 9 opens it comes after the first frame's data, so it costs the buffer just after the start, not the start.
* **Design notes**: `M18.3`'s done-when is each wait meeting its target, or measured and left with its reason. At the median both of the bar's starts are within 1 s of direct, and well ahead of direct as the app does it on this network. The tails over 1 s are new connections to `mirrorakam` that stall or fail at the start. The seek has no target in the bar.
* **Next**: the user's call: close `M18.3` with the tails left and their reasons, or first work one of them: the new connections to `mirrorakam` at a start, the trial piece, the start's CPU (the ripper's 0.7–0.8 of a core while the TV is full), or the seek's open load.

### [2026-12-17] Tasks `M20.10` and `M20.11`: Two Bugs From the User's Phone Use — Recorded

* **Status**: ⏳ Planned. The user asked to record two bugs they found on their phone; nothing is fixed. Plan text only; no code changed and no device was used.
* **The reports** (the user, 2026-12-17):
  1. "On phone, pause a vid, switch to another app, switch back, it forwards for a few seconds every time." → `M20.10`.
  2. "音量平衡 标准/高动态 doesn't sound like making the adjustment." The app's entry is 音量均衡 in 播放设置, and only ExoPlayer's dialog offers 标准 and 高动态, so it is ExoPlayer. → `M20.11`.
* **Where they went**: M20, a new Epic M20.5, since both are ExoPlayer on a phone and M20 closes on the user's phone use. M18 is about speed, and neither is.
* **A quick look** (the code at `19fbb51`, and Media3 1.11.1's source):
  * `M20.10`: `M20.8`'s fix for Home and back seeks to `currentPosition` when a phone's decoder comes back on a new surface. Media3 drops a seek to the millisecond the player is at while it's buffering or ready (`ExoPlayerImplInternal.seekToInternal`). A playing video's app-side position runs a few ms ahead, so its seek goes through; a paused one's doesn't. The new decoder then skips to the next keyframe (`MediaCodecRenderer`), a few seconds on. `M20.8`'s paused check read the position and the first frame's time, which don't show that. Proposed: a seek Media3 runs (the position less 1 ms), or a placeholder surface for a phone's decoder.
  * `M20.11`: the setting reaches ExoPlayer at each open, as one gain (target less Bilibili's `measured_i`) under a limiter. On a phone nothing applies a change at once, as the TV's HUD does (`applyNormalization`), so a change made while a video page is open does nothing until another video opens. 标准's −14 LUFS is often near a video's own loudness. 播放信息 on a phone shows the setting's name, not the gain sent. The task checks these in order on `<phone>`.
* **Files Changed**: `docs/tv/PLAN.md` (the Roadmap's M20 row, M20's status, a pointer in `M20.8`'s check of the fixes, Epic M20.5 with `M20.10` and `M20.11`, M20's done-when), `docs/tv/PROGRESS.md` (two rows and this entry).
* **Next**: the user's call on when the two run; M18 goes on meanwhile.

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

### [2026-12-17] Task `M24.2`: Archive and Reorganize — Done

* **Status**: ✅ Done, on `claude/tv-m24-archive`. Docs only: no app code changed, no device was used.
* **Files Changed**: `docs/tv/PLAN.md` and `docs/tv/PROGRESS.md` (finished milestones moved out, a one-line pointer left where each was; `M24.2`'s marker, **Result** and status row; this entry), new `docs/tv/archive/` (`PLAN_M1-M10.md`, `PLAN_M11-M16.md`, `PLAN_M17.md`, `PLAN_M19.md`, `PLAN_M23.md`, `PROGRESS_M1-M10.md`, `PROGRESS_M11-M13.md`, `PROGRESS_M14-M16.md`, `PROGRESS_M17.md`, `PROGRESS_M19.md`, `PROGRESS_M23.md`), new `docs/tv/INDEX.md`, `docs/tv/HANDOFF.md` (M24's line), `AGENTS.md` ("The plan and the log": the sizes, the archive, `grep -rn`), `.agents/skills/tv-task/SKILL.md` (step 1 greps `docs/tv/` recursively).
* **Why**: `PLAN.md` (600 KB) and `PROGRESS.md` (1 MB) were mostly finished milestones (`S18`). The user moved this task ahead of M18's close on 2026-12-17 (setup plan decision D4), before `M24.1`, and had it started on 2026-12-17. So it archives only: no text was rewritten, the studies stay where they are, and `M24.1` may still revise the layout.
* **What moved**: from `PLAN.md`, the Feature Inventory, the Phase 2–4 breakdowns (M1–M10) and the sections of M11–M17, M19 and M23, each byte for byte; the title, the Execution Rules, the whole Roadmap, "Not Scheduled", the Phase 5 and 6 intros and the open milestones (M18, M20, M21, M22, M24, M25) stay. From `PROGRESS.md`, the Phase 1–4 status tables, the metrics summary, the device log, the Phase 2–4 logs, and every Phase 5 and 6 entry whose heading names only finished milestones, in their original order. Entries naming an open milestone stay, as do Phase 6 entries with no milestone ID. A Phase 5 entry with no ID goes with the entry before it; an M11–M16 entry goes by the first milestone its heading names. Relative links in the moved text were rewritten to resolve from `docs/tv/archive/` (`./X` to `../X`: 29 in the plan's archive, 15 in the log's). The plan's Phase 5 intro now links its "Phase 5 planning" to `archive/PROGRESS_M11-M13.md`.
* **Sizes**: live `PLAN.md` about 215 KB and `PROGRESS.md` about 340 KB. Archive: `PLAN_M1-M10.md` 118 KB, `PLAN_M11-M16.md` 71 KB, `PLAN_M17.md` 103 KB, `PLAN_M19.md` 82 KB, `PLAN_M23.md` 13 KB, `PROGRESS_M1-M10.md` 119 KB, `PROGRESS_M11-M13.md` 138 KB, `PROGRESS_M14-M16.md` 88 KB, `PROGRESS_M17.md` 131 KB, `PROGRESS_M19.md` 182 KB, `PROGRESS_M23.md` 25 KB.
* **Verification** (scripts against `origin/main`, before this entry and the status edits):
  * all 250 `### [` entry headings of the old `PROGRESS.md` appear exactly once across the live file and the archive;
  * all 25 `### Milestone` headings and all 146 `Task M<id>` IDs of the old `PLAN.md` appear in the live plan or its archive;
  * bytes: the plan's live and archive files total 1,509 B more than the old 599,868 B (archive titles 1,000 B, 29 rewritten links, six pointer lines, one relinked line), and the log's 2,000 B more than the old 1,017,834 B (titles 1,465 B, 15 links, six pointer lines, one `---`); every non-blank line of the old files is in the new ones, the relinked one aside;
  * 123 relative links in the changed and new files, none broken;
  * `./tool/privacy_check.sh --range origin/main` passes.
* **Next**: M18, in the plan's order. `M24.1` reads every doc and decides the layout of the studies and of `rearchitecture/`.

### [2026-12-17] Task `M24.2`: The Archive's Date Corrected — Fixed

* **Status**: ✅ Fixed. Docs only.
* **Files Changed**: `AGENTS.md`, `docs/tv/HANDOFF.md`, `docs/tv/INDEX.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` and the eleven files in `docs/tv/archive/`.
* **Why**: `M24.2` landed on 2026-12-17 (America/New_York), but its docs gave the next day's date: the coordinator gave the worker the wrong date. Each date `M24.2` wrote now reads 2026-12-17.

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

### [2026-12-18] Milestone M18 (Task `M18.3`): Phase 1 Ripper Start Tails — ✅ Verified on `<physical-tv>` & Merged (`ef9d348e9`)

* **Status**: ✅ Verified on `<physical-tv>` & Merged (`ef9d348e9`, PR #152, `claude/tv-m18-ripper-start-tails`). Local analyze, Flutter tests, Kotlin unit tests, and analyst-verified `<physical-tv>` A/B check passed.
* **Files Changed**:
  * `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`
  * `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`
  * `tool/tv_m18/start_trace.patch`
  * `docs/tv/PROGRESS.md` (this entry)
* **What Changed**:
  * **Warm the play API's own node at registration**: `warm(track)` calls `warmOpener` for the first non-relay `originals` URL outside `track.resolver.urls` right at `registerCandidates()` (~300–500 ms ahead of the byte-0 probe); `attempt()` keeps `warmOpener` as a fallback if another node wins the probe (`warmed` deduplicates).
  * **Fewer start warm-ups and a 3 s warm-up watchdog**: cut `WARM_NODES` from `9` to `3` (6 mirror warm-ups instead of 18), added `WARM_TIMEOUT_MS = 3_000L` in `warmOne()` so hanging warm-ups abort at 3 s and record ~3,000 ms latency when `headAt == 0L`, and switched `enqueue()` from `waitingMs(it) < late` to `answerMs(it, 0.0) < late` so mirrors whose warm-up timed out stay excluded from start pieces even after `settled()` clears `asking`.
  * **Longer idle connection pool**: raised OkHttp `ConnectionPool` keep-alive from `30` s to `120` s (`ConnectionPool(256, 120, TimeUnit.SECONDS)`).
  * **Defer unmeasured trial pieces until `GATHER_AHEAD`**: `enqueue()` gates `proven` on `startupBatch || !pace.holds(GATHER_AHEAD)` (keeping `hurry`, `priority`, and `nodes = all.size` unchanged) so batches 3+ stop sending trial pieces to unmeasured mirrors before the player holds 10 s.
  * **Catch trickling copies at start**: `allSilent()` treats copies slower than `min(TRICKLE_MAX_BPS, connectionBps * TRICKLE_SHARE)` (`96 KiB/s`, `0.15`) past `max(delayMs, 750)` as trickling rather than making healthy progress, and replacement when `copies.size > 1` falls back from the oldest silent copy (`received == 0L`) to the slowest copy by transfer rate when all copies are trickling.
  * **Tests & trace patch**: added 4 unit tests in `TvRipperProxyTest.kt` (`warmUpTimesOutHangingMirrorsAndExcludesThemAtStart`, `aStartWarmsThePlayApisOwnNodeAtRegistration`, `aStartSendsNoTrialPieceToUnmeasuredMirrorsBeforeHoldingEnough`, `aPieceWhoseCopiesTrickleGetsAThirdCopyAndEscapesAtAStart`) plus `trickleFrom`/`trickleBps` support in `KeepAliveCdn`; updated `tool/tv_m18/start_trace.patch` to apply cleanly with zero offset.
* **Verification**: `./tool/tv_patch.sh status` (39 `[APPLIED]`, exit 0), `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`, `./tool/privacy_check.sh --worktree`, `git apply --check -C3 --verbose tool/tv_m18/start_trace.patch`, CI `flutter analyze --no-pub --no-fatal-infos` (0 errors/warnings, 2 pre-existing infos in `lib/utils/update.dart`), CI `flutter test --no-pub` (565/565 passed), and Kotlin `:app:testDebugUnitTest` (151/151 passed across 11 files, including the 4 new `TvRipperProxyTest` cases).
* **`<physical-tv>` A/B Verification (`2026-12-18`, analyst-verified, ABBA, 20 runs all `hwRender:1, gdec:0`)**:

  | Workload / Metric | Baseline (A) | PR #152 (B) | Paired `B−A` / Notes |
  | :--- | :--- | :--- | :--- |
  | `W2` (`1080P 60帧` @ `1:30`, n=6/build) `am->firstFrame` | 3.914 s (3.855–7.488) | **3.736 s** (3.640–4.090) | med −0.213 s (5/6 faster, 0 slow tails vs 1) |
  | `W2` `open->firstFrame` | 2.883 s | **2.737 s** | — |
  | `W2` `req->firstFrame` | 1.926 s | **1.812 s** | — |
  | `W2` `am->playing` | 4.124 s | **4.091 s** | 0 stalls on both |
  | `W2` 6th-MiB wait | 570 ms | **33 ms** | 0/6 slow vs 4/6 |
  | `W2` `mirrorakam` new connections (`req+1s`) | 65 (med 11.5/run) | **33** (med 5.5/run) | — |
  | `W2` ripper `TIME+` | 5.62 s (loop 1.06 s) | **5.33 s** (loop 0.96 s) | — |
  | `W3` (`4K 杜比视界` @ `0:00`, n=4/build, guarded) `am->firstFrame` | 2.793 s | **2.573 s** | med −0.220 s (3/4 faster); all 8 `Detile 44` + `DEVICE 3840x2160` |
  | `W3` `open->firstFrame` | 1.781 s | **1.688 s** | — |
  | `W3` `am->playing` | 3.666 s | **3.387 s** | med −0.149 s (0 stalls on both) |

### [2026-12-18] Milestone M18 (Task `M18.3`): Phase 2 Seek Open-Load Unblock, Long-Pause Wake Recovery & `health.sh` Fix — ✅ Verified on `<physical-tv>` & Merged (`e95076399`)

* **Status**: ✅ Verified on `<physical-tv>` & Merged (`e95076399`, PR #153, `claude/tv-m18-seek-and-wake`; `M18.3` stays open pending the user's closeout decision). Local analyze, Flutter tests, Kotlin unit tests, and analyst-verified `<physical-tv>` check passed.
* **Files Changed**:
  * `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`
  * `android/app/src/main/kotlin/com/example/piliplus/TvRipperBridge.kt`
  * `android/app/src/main/kotlin/com/example/piliplus/TvExoEngine.kt`
  * `android/app/src/main/kotlin/com/example/piliplus/TvExoRules.kt`
  * `lib/tv/tv_exo_player.dart`
  * `lib/tv/tv_exo_view.dart`
  * `tool/tv_m17/health.sh`
  * `tool/tv_m18/start_trace.patch`
  * `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`
  * `android/app/src/test/kotlin/com/example/piliplus/TvExoRulesTest.kt`
  * `test/tv_exo_player_test.dart`
  * `docs/tv/PROGRESS.md` (this entry)
* **What Changed**:
  * **`W4` seek open-load unblock**: added `nudgeForSeek()` and `abortStaleLoad(beforeNanos, videoOnly)` on `TvRipperProxy` and `TvRipperBridge` (with `Track.requestStartedAt`, `Track.line`, `Track.paceTimer`, and `Line.flush` in `TvRipperProxy.kt`), plus `TvExoRules.shouldAbortStaleLoad(live, usingRipper, state, totalBufferedMs)` (`totalBufferedMs <= 0L`); `TvExoEngine.seek()` calls `nudgeForSeek()` before `player?.seekTo(ms)` when playing via the loopback ripper so gathered bytes flush without waiting for `GATHER`, and `onPositionDiscontinuity(DISCONTINUITY_REASON_SEEK)` cancels pre-seek GETs only when `TvExoRules.shouldAbortStaleLoad(..., p.playbackState, p.totalBufferedDuration)` is true (skipping in-buffer seeks where `totalBufferedDuration > 0`; `videoOnly = true` on forward seeks or phones with `keepDecoder`, both tracks on TV backward out-of-buffer seeks).
  * **Long-pause wake expired-link refetch & paused recovery overlay (`M19.4` candidate)**: `TvExoEngine` tracks `lostWhileOpen` across `lose()`/`drop()` and sends `surfaceBound` with `afterLoss` on `bind()`; `TvExoPlayer` immediately triggers `_refetch(_expired)` on `surfaceBound(afterLoss: true)` while paused past `linkDeadline` and exposes `recovering` (`'正在刷新链接…'` while refetching, `'正在恢复画面…'` while waiting for retry or `firstFrame`, cleared on `firstFrame`, `play()`, `stop()`, or `_fail()`); `TvExoView` shows a centered translucent `_RecoveringOverlay` pill above the video hole when `failed == null && recovering != null`.
  * **`tool/tv_m17/health.sh` Bash 3.2 hang & `SIGPIPE` fix**: replaced `${out//[[:space:]]/}` (and intermediate `printf ... | grep -aq` which triggered `SIGPIPE` 141 under `set -uo pipefail`) with `[[ "${adb_rc}" -ne 0 || ! "${out}" =~ [^[:space:]] ]]`.
  * **Trace patch & unit tests**: refreshed `tool/tv_m18/start_trace.patch` to apply cleanly with zero offset; added 2 tests in `TvRipperProxyTest.kt` (`nudgeForSeekFlushesGatheredBytesImmediatelyWithoutBreakingDelivery`, `abortStaleLoadCancelsPreSeekGetImmediatelyAndRespectsBeforeNanosAndVideoOnly`), 1 test in `TvExoRulesTest.kt` (`shouldAbortStaleLoadOnlyForOutOfBufferRipperVideoSeeks`), and 4 tests in `test/tv_exo_player_test.dart` covering `surfaceBound`, `recovering`, and `_RecoveringOverlay`.
* **Verification**: `./tool/tv_patch.sh status` (39 `[APPLIED]`, exit 0), `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`, `./tool/privacy_check.sh --range origin/main`, `bash -n tool/tv_m17/health.sh` (plus `/bin/bash` `set -uo pipefail` `=~ [^[:space:]]` smoke test on 100 KB nonempty, 90 KB whitespace, and empty strings, 0.007 s), `git apply --check -C3 --verbose tool/tv_m18/start_trace.patch`, CI `flutter analyze --no-pub --no-fatal-infos` (0 errors/warnings, 2 pre-existing infos in `lib/utils/update.dart`), CI `flutter test --no-pub` (569/569 passed, including 4 new tests in `test/tv_exo_player_test.dart`), and Kotlin `:app:testDebugUnitTest` (154/154 passed across 11 files, including 2 new tests in `TvRipperProxyTest.kt` and 1 new test in `TvExoRulesTest.kt`).
* **`<physical-tv>` Verification (`2026-12-18`, analyst-verified)**:

  | Check / Metric | Baseline (A) | PR #153 (B) | Paired `B−A` / Notes |
  | :--- | :--- | :--- | :--- |
  | `W4` (−10 s, n=4/build, `A,B,B,A`×2) `state 2` → video `load canceled` | 314.5 ms (123–1067) | **53.5 ms** (37–90) | med −271.5 ms (4/4 faster, p=0.125); `hwRender:1, gdec:0`, 0 `loadError` |
  | `W4` key → video `load canceled` | 395.5 ms (203–1138) | **139.5 ms** (126–190) | med −262.5 ms (4/4 faster, p=0.125) |
  | `W4` key → `req video` | 436.0 ms (232–1181) | **145.0 ms** (116–156) | med −300.0 ms (4/4 faster, p=0.125) |
  | `W4` key → `firstFrame` | 1480.5 ms (1185–2260) | 1467.0 ms (1423–1792) | med +95.5 ms (2/4 faster, p=1.0); CDN variance: B hit `mirrorcosov` 3/4 with `active=0` vs A `mirrorakam` 4/4 (+391 ms med `req_v→firstFrame`) |
  | Check 2: in-buffer forward seeks (`+10 s`, n=3 on B) | v1: 2 `loadError`s | v2: **0 `loadError`**, **0 `retry=1`**, **0 `load canceled`** | `key->firstFrame` 160, 443, 383 ms; v1 caught Media3 entering `STATE_BUFFERING` on in-buffer seeks, so v2 gated `TvExoRules.shouldAbortStaleLoad` on `totalBufferedMs <= 0L` |
  | Check 3: paused sleep/wake (`M19.4` candidate, n=1 on B) | — | `surfaceBound player=true seek=false afterLoss=true`, clean screenshot (no stuck overlay), 0 post-Play errors | Pre-existing TV keyframe wait on wake: `noFrame for 3035ms`, `frames again after 4847ms`, `inits=2 releases=1` (per `M17.6` decision 3) |
  | Check 4: guarded `W3` 4K DV smoke (n=1 on B) | — | `run.sh rc=0` (41.64 s), `media.player: ok, 0.14 s` | Confirms `health.sh:28` Bash 3.2/no-`SIGPIPE` fix; `hwRender:1, gdec:0`, `Detile 44`, `DEVICE 3840x2160`, 0 guard stops, `am->firstFrame` 2.525 s, `am->playing` 4.977 s (`state 3` 4.975 s; one `mirrorakam` `ProtocolException` rescued by `mirror08c` in 2.33 s) |

### [2026-12-18] Milestone M18 (Task `M18.3`): Closed

* **Status**: ✅ Done 2026-12-18 (the user's call).
* **Summary**: Starts met `M18.2`'s bar at the median on 2026-12-17, and the remaining tails landed and passed analyst-verified `<physical-tv>` checks on 2026-12-18 in PR #152 (`ef9d348e9`, Phase 1 ripper start tails) and PR #153 (`e95076399`, Phase 2 seek open-load unblock, paused wake recovery & `health.sh` fix). Verified results were recorded in PR #154 (`9e73a7c08`).
* **Next**: `M18.6` (live acceleration in the shared Kotlin ripper).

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

### [2026-12-21] Task M18.6: Live Acceleration in the Shared Kotlin Ripper — Done

* **Status**: ✅ Done 2026-12-21, on `claude/tv-m18-6-live-accel` (PR #158: `8b57407eb`, Option 1 `30085d0e9`, Option A `a5e223dd4`). Verified on `<physical-tv>` (guarded benchmark + real-app UI check, two independent `run-analyst` passes `d9e53f27` and `250d7553`) and `<phone-2>` (mpv).
* **Files Changed**:
  * Kotlin: `TvLiveAccel.kt`, `TvRipperLive.kt` (new), `TvRipperProxy.kt`, `TvRipperBridge.kt`, `TvExoEngine.kt`, `TvExoPlayer.kt`
  * Dart: `lib/services/thread_ripper/ripper_settings.dart`, `lib/services/thread_ripper/ripper_player.dart`, `lib/tv/tv_exo_settings.dart`, `lib/tv/tv_exo_live_source.dart`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_test_page.dart`, `lib/plugin/pl_player/controller.dart`, `lib/pages/live_room/controller.dart`
  * Tests: `android/app/src/test/kotlin/com/example/piliplus/TvLiveAccelTest.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperLiveTest.kt` (new, added with `git add -f`), `test/thread_ripper_player_test.dart`, `test/tv_exo_hooks_test.dart`, `test/tv_exo_player_test.dart`, `test/tv_player_hud_test.dart`
  * Docs: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`
* **What Changed**:
  * **Shared Kotlin live session (`TvRipperLive.kt`, `TvRipperProxy.kt`, `TvRipperBridge.kt`)**: moved live HLS fMP4 acceleration into a pure-JVM loopback HTTP server (loopback `.../live/index.m3u8`, `/live/p/<id>.m3u8`, `/live/seg/<id>.m4s`) sharing `TvRipperThreads.io`, `TvRipperThreads.out`, and `TvRipperProxy.liveClient` (reusing the OkHttp `ConnectionPool`). Replaced `TvLiveHttp` (`HttpURLConnection`, capped at 5 idle connections) with `TvLiveOkHttp`, preserving HTTP 200/206 + full-segment `Content-Range` + length + cancel checks.
  * **Playlist rewriting and cache handling (`TvLiveAccel.kt`)**: added `TvLiveRules.rewritePlaylist` (fMP4 live acceleration preserving tags and `#EXT-X-MAP` attributes such as `BYTERANGE`; VOD, TS, and multivariant passthrough with resolved absolute upstream URIs; relay unwrapping). Bounded segment ID bi-maps to 256 FIFO entries while always retaining the current `mapUrl` (deferring eviction until after playlist rewrite pins the new `mapUrl`). Added `consume: Boolean = true` to `TvLiveAccel.fetch` so `HEAD` and partial `Range` requests keep cached segments for follow-up full `GET`s. Added `detachAccel` + `TvRipperSession`/`takeOver` handoff on stream reopen (closing replaced sessions on first request or after 10 s), and clean peer-disconnect interrupt cleanup (`Thread.interrupted()` cleared in `finally`).
  * **ExoPlayer cleanup (`TvExoEngine.kt`, `TvExoPlayer.kt`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_test_page.dart`)**: removed `LiveAccelDataSource`, `liveAccel`, and `liveHosts` from ExoPlayer's `open` payload while keeping `LiveEdgePlaylistParserFactory()` stripping `#EXT-X-START`. `TvExoEngine.stats()` now reports live stats/hosts from `TvRipperBridge.liveStats()`/`liveHosts()`, and `TvExoTestPage._pickLive` routes HLS live specs through `RipperPlayer.open(live: true, ...)`.
  * **Shared settings, Option 1 & Option A (`ripper_settings.dart`, `ripper_player.dart`, `tv_exo_live_source.dart`, `live_room/controller.dart`)**: moved `线程撕裂者：直播加速` (preserving Hive key `tvExoLiveAccel`) into `RipperSettings.entries` right after `线程撕裂者：自定义节点` for both ExoPlayer and mpv. `RipperPlayer.open(enabled:, live: true, ...)` invokes `openLive` for HTTPS `.m3u8` and leaves `_kotlinAuto = false` so VOD buffer/stall messages are not sent during live sessions. Per the user's Option 1 (`30085d0e9`), `TvExoLiveSource.onTv` applies `resolveForLiveAccel()` to **both ExoPlayer and mpv** when `preferLiveAccel && RipperPlayer.liveAccelActive`. Per the user's Option A (`a5e223dd4`), `LiveRoomController.queryLiveUrl()` passes `preferLiveAccel: true` so an already-persisted FLV `SettingBoxKey.liveStream` no longer silently skips `直播加速` on room open; manual in-room `切换路线` picks (`header_control.dart` and `tv_hud_actions.dart`) still call `initLiveUrl()` directly with `preferLiveAccel: false`, and turning `直播加速` off reverts to `Pref.liveStream`.
* **Verification (tests)**:
  * `flutter analyze --no-pub --no-fatal-infos`: 0 errors, 0 warnings, 2 pre-existing infos in `lib/utils/update.dart`.
  * `flutter test --no-pub`: 574/574 passed (on `a5e223dd4`).
  * Kotlin `:app:testDebugUnitTest -x compileFlutterBuildDebug --no-daemon`: 167/167 passed across 12 files (CI verified on `8b57407eb`; Option 1 and Option A touched only Dart files; CI re-runs on push).
  * `./tool/tv_patch.sh status`: 39 `[APPLIED]`, exit 0; `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`, and `./tool/privacy_check.sh --range origin/main` passed.
* **Verification (`<physical-tv>` benchmark, 2026-12-19, room `1970745768`, 1920x1080 AVC HLS fMP4 via guarded `TvExoTestPage`, `n=1`/config)**:
  * `base-1080p-on` (`62853246a`, 130 s): `3213/0` rendered/dropped, `liveAccel {hit:53, joined:59, served:112, hedge:58}`, `firstFrame 2282 ms`, `behindLive 2992 ms`, CPU (first→last, top-19 lower bound) `31.71 s / 115 s (27.6%)`, app GCs `3`, RSS `285→295M`, heap `14.85 / 1.50 MiB`, `health.sh 0.09 s`.
  * `pr158-1080p-on` (`8b57407eb`, 130 s): `3255/0`, identical `liveAccel {hit:53, joined:59, served:112, hedge:60}` (same 5 hosts, 0 fallbacks, 0 cancelled probes vs 2 on base), `firstFrame 2712 ms (+430 ms)`, `behindLive 3000 ms`, CPU `32.81 s / 115 s (28.5%)` (`+1.10 s` / `+0.96 pp` first→last; `+1.0..+2.5 pp` with late-entering threads; `Exo:Playb −0.21 s`, `TvLiveAccel +1.11 s`, `tv-ripper +0.03 s`), app GCs `2`, RSS `292→300M`, heap `24.85 / 1.62 MiB`, `health.sh 0.12 s`.
  * `pr158-1080p-off` (`8b57407eb`, 100 s): `2373/0`, `liveAccel: null`, `firstFrame 2108 ms`, `behindLive 3000 ms`, CPU `21.23 s / 77 s (27.6%)`, app GCs `1`, RSS `296→304M`, heap `13.37 / 1.38 MiB`, `health.sh 0.09 s`.
  * `probe-7734200` (720p, 35 s): `418/0`, `liveAccel {hit:8, joined:14, served:21, hedge:3}`, `firstFrame 2230 ms`, `health.sh 0.09 s`.
  * All 4 runs: `hwRender:1, gdec:0`, `DEVICE` (`CLIENT=0`), `Detile=40`, `C2BqBuffer=0`, `30.00 fps` (`max_dt 33.4–41.9 ms`), 0 stalls, 0 non-gralloc app errors.
* **Verification (`<physical-tv>` real-app UI check, 2026-12-21, `a5e223dd4`, room `30579108`, 1920x1080 AVC; saved FLV `Pref.liveStream` untouched)**:
  * Note: the initial `30085d0e9` UI run (`m186-ui`, 2026-12-19) stayed on FLV (`hls=false liveAccel=false`) because `<physical-tv>` had a persisted `['http_stream','flv','avc']` route, motivating Option A.
  * ON (`直播加速` `checked=true`, `退出无痕模式`): `TvExoPlayer: open gen=1 live=true hls=true audio=false maxPixels=0 tryAnyway=false liveAccel=true`; `TvRipper: live stream 5 nodes, origin d1--ov-gotcha207.bilivideo.com` (2 cancelled probes: `d1--cn-gotcha204`, `d1--cn-gotcha208`); `TvRipper: live closed {hit=10, joined=22, served=32, hedge=20}` on Back; `0` `TvLiveAccel` lines; `hwRender:1, gdec:0` (`c2.mtk.avc.decoder`, `avc1.4D402A 1920x1080`); video layer `#43543 DEVICE` (`V0_BT709`, video plane `CLIENT=0`); `in=1612 rendered=1604 dropped=0 inits=1 releases=0`, `firstFrame 2635ms`, `audioPlayout 2875ms`, `behind=2975ms window=6000ms`; latency deltas (`n=16`, 2 windows 8.05 s apart): median `16.667 ms` (`min 16.243`, `p90 16.690`, `max 17.104 ms`); `Detile=44` (39 `getMmMetadata` + 5 from one screencap `detileYUV` readback); 4 app GCs; 0 non-gralloc app errors; clean `released`.
  * OFF (`直播加速` `checked=false`, `退出无痕模式`): `TvExoPlayer: open gen=1 live=true hls=false audio=false maxPixels=0 tryAnyway=false liveAccel=false` (reverted to saved FLV); `0` `TvRipper` / `TvLiveAccel` lines; `hwRender:1, gdec:0`; `in=1048 rendered=1040 dropped=0 inits=1 releases=0`, `firstFrame 1991ms`, `audioPlayout 2329ms`; `Detile=40`; 2 app GCs; 0 non-gralloc app errors; clean `released`.
* **Verification (`<phone-2>` mpv check, 2026-12-19, room `1970745768`, verified via UI dumps + screenshots since RedMagic OS sets `log.tag=S`)**:
  * `线程撕裂者：直播加速` shown directly after `线程撕裂者：自定义节点` (`checked=true`) under mpv.
  * ON: `1920x1080` (`mediacodec`), loopback `.../live/index.m3u8`, `切换路线` `http_hls/fmp4/avc (原画)`.
  * OFF: `1920x1080`, direct `https://d1--ov-gotcha07.bilivideo.com/...flv`, `切换路线` `http_stream/flv/avc (原画)`.
* **Carried to `M18.7`**: >1080p live room check (no >1080p room was broadcasting on 2026-12-19; 78 gaming rooms / 17 `qn=10000` rooms checked, `1952677380` and `53428` offline; `tool/tv_m17/run.sh` guard verified to cover live rooms).
* **Next**: Merge PR #158 once CI is green, then start `M18.7` (device pass, soak and docs).

### [2026-12-21] Task M18.7: Remove Dart Thread Ripper Engine (Option A) — Built

* **Status**: 🔄 In progress, on `claude/tv-m18-7-remove-dart-ripper`. No device was used.
* **Files Changed**:
  * Deleted: `lib/services/thread_ripper/cdn_resolver.dart`, `lib/services/thread_ripper/auto_concurrency.dart`, `lib/services/thread_ripper/range_proxy.dart`, `test/thread_ripper_test.dart`, `test/thread_ripper_auto_test.dart`
  * Modified: `lib/services/thread_ripper/ripper_settings.dart`, `lib/services/thread_ripper/ripper_player.dart`, `test/thread_ripper_player_test.dart`, `.github/workflows/tv-checks.yml`, `docs/thread-ripper.md`, `AGENTS.md`, `docs/tv/PROGRESS.md`
  * Kept: `test/fixtures/ripper_resolver.json`, `test/fixtures/ripper_assignments.json`, `test/fixtures/ripper_auto.json`, `tool/generate_ripper_resolver_fixture.cjs` (still read by Kotlin's `TvRipperHostsTest.kt` and `TvRipperAutoTest.kt`), and `tool/tv_m18/bench.patch` (historical artifact).
* **What Changed**:
  * Implemented Option A of `M18.7` (the user's decision): removed the Dart thread ripper engine and its `M18_DART_RIPPER` switch so Kotlin (`TvRipper*.kt`) is the single ripper implementation on Android.
  * Inlined `_hosts` and `normalizeHost(String value)` verbatim into `RipperSettings` (matching `TvRipperHosts.normalizeHost`) and removed the `cdn_resolver.dart` import.
  * Simplified `RipperPlayer` by dropping `_dartOnAndroid`, `_dart`, `_dartAuto`, and the `RipperRangeProxy` branch; `_kotlin` is now `kotlinForTesting ?? Platform.isAndroid`, and off Android both VOD and live `open()` return direct links without calling Kotlin.
  * Replaced the off-Android Dart proxy test in `test/thread_ripper_player_test.dart` with a direct-link test covering VOD and live, and added unit tests for `RipperSettings.normalizeHost`.
  * Dropped the two deleted test files from both `Analyze TV code` and `Run TV tests` in `.github/workflows/tv-checks.yml`; updated `docs/thread-ripper.md` and `AGENTS.md`.
* **Verification**:
  * `./tool/tv_patch.sh status`: 39 `[APPLIED]`, exit 0.
  * `./tool/agents_sync.sh --check`: passed.
  * `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`: passed (`Every upstream Dart file changed since 217fb54f5 is analyzed.`).
  * `flutter analyze --no-pub --no-fatal-infos` (36 items): 0 errors, 0 warnings, 2 pre-existing infos in `lib/utils/update.dart`.
  * `flutter test --no-pub`: 527/527 passed.
  * Kotlin `:app:testDebugUnitTest -x compileFlutterBuildDebug` (JDK 25): 167/167 passed across 12 files (`failures=0 errors=0 skipped=0`), confirming the retained fixtures still pass.
* **Next**: Merge once CI is green, then continue `M18.7` (device pass, docs and soak, including the >1080p live room check carried from `M18.6` and the two phone checks moved from `M20.8`).

### [2026-12-21] Task M18.7: Final Device Pass & Docs — Ready for Soak

* **Status**: 🔄 In progress, on `claude/tv-m18-7-docs` (docs-only PR against `main` `ff2a931dc`). Option A PR #159 merged (`ff2a931dc`, code head `ceb709d00`). Final `<physical-tv>` and `<phone-2>` passes are analyst-verified PASS (2 independent `run-analyst` passes each agreed). Awaiting soak release and multi-day user soak.
* **Files Changed**: `docs/tv/PLAYBACK_PARAMETERS.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Option A (PR #159, `ff2a931dc`, code head `ceb709d00`)**: `+130 / -2710` across 12 files (deleted `cdn_resolver.dart`, `auto_concurrency.dart`, `range_proxy.dart`, `test/thread_ripper_test.dart`, `test/thread_ripper_auto_test.dart`, and `M18_DART_RIPPER`). CI passed in 8m57s (`0` analyze errors/warnings, `2` pre-existing infos in `lib/utils/update.dart`, `527/527` Dart tests, `167/167` Kotlin JVM tests across 12 files).
* **Verification (`<physical-tv>`, `ceb709d00`, 2026-12-21, 2 independent `run-analyst` passes agreed)**:
  * **Guard & health**: `0` guard stops, `101/101` >1080p polls `DEVICE` (`0 CLIENT`), `hwRender:1, secure:0, gdec:0` on all 22 `C2MtkVdecTv` starts (`24` T1–T8 + `2` `t8-sleep`), `0` FATAL/ANR/kernel panics, `health.sh quick` `0.08–0.20 s` (final `0.09 s`). Routine vendor `gHwRenderPixelCopyBufferState` / `not support gdec` lines appear across all decoder starts (`t1–t8`).
  * **`T1` (`BV1NGZtBwELa`, 1080p heavy danmaku, 131 s, `n=1`)**: Flutter `59.4 fps` (`M18.1`: `43.8 fps`), UI p50/p90 `9.2 / 13.3 ms` (`M18.1`: `13.5 / 29.5 ms`), main `14.6%` (`M18.1`: `51.5%`), ripper+OkHttp+Okio `7.3%` (`8.0%` w/ GC/JIT), `0` rebuffers/drops, `SF 29.9 fps`, Java heap end `66.4 MiB` (series peak `81.0 MiB`), `Detile 62` (`52` start + `10` screencap).
  * **`T2` (`BV1NGZtBwELa`, 4K DV P8 heavy danmaku, 132 s × 2, guarded; `M18.2` bar)**: Flutter **`58.3 / 58.2 fps`** (bar ≥ `50`; `M18.1`: `29.0 / 33.6`), UI p50/p90 **`10.8 / 20.0 ms`** & **`11.2 / 19.3 ms`** (bar p90 < `25 ms`; `M18.1`: p90 `44–57 ms`), main **`16.5% / 15.1%`** (bar < `25%`; `M18.1`: `51–56%`; `t2-dv-1` clean `105 s` span), ripper+OkHttp+Okio **`0.168 / 0.160` core** (`0.188 / 0.180` w/ GC/JIT; bar < `0.30`; `M18.1`: `0.6–0.8` core), **`0 / 0` rebuffers >10 s** (bar `0`; `t2-dv-2` 1 brief `1.22 s` stall at `rel_open=3.24 s`), `0x10860000`, `DEVICE`, `firstFrame 1597 / 1327 ms`, Java heap end `144.8 / 139.9 MiB` (peaks `147.5 / 144.3 MiB`).
  * **`T2` D-pad (`t2-dv-dpad`, `n=51`, `0` no-move)**: p50 **`50.6 ms`** (bar ≤ `64 ms`; `M18.1`: `96 ms`), p90 `79.8 ms`, p99 `144.5 ms` linear / `163.4 ms` NR, max `163.4 ms`, `decide` p50 `1.07 ms` (1 transient `C2BqBuffer` warning `88.7 ms` / 9 fails `183 ms` after `screencap`).
  * **`T3` (`BV1kMxM6FECM`, 4K60 AVC, 653 s, guarded)**: `32/32 DEVICE`, layer **`58.3 fps`** (min `55.5`), `present >25 ms` **`2.56%`** (worst `83.6 ms`; `desired/ready 2.83%`, max `50.0 ms`), `150` startup drops in first `6.7 s` post-`firstFrame` (`0` after), `0` rebuffers/ANR/shutdown, Flutter `56.7 fps`, UI `12.9 / 27.4 ms`, main `16.1%`, ripper+OkHttp+Okio `6.8%` (`7.5%` w/ GC/JIT), heap end `140.0 MiB` (peak `154.1 MiB`).
  * **`T4` (`BV1kMxM6FECM`, 4K60 AV1, 651 s, guarded)**: `32/32 DEVICE`, layer **`58.7 fps` mean** (`58.6` med, min `57.3`), `present >25 ms` **`2.04%`** (worst `66.6 ms`; `desired/ready 2.13%`, max `50.0 ms`), `0` drop logs, `0` rebuffers/ANR/shutdown, `Detile 90` (`80` start + `10` screencap), Flutter `58.4 fps`, UI `12.0 / 23.5 ms`, main `15.8%`, ripper+OkHttp+Okio `3.2%` (`3.5%` w/ GC/JIT), heap end `126.2 MiB` (peak `132.0 MiB`).
  * **`T5`**: HDR10 (`BV1uV4y1d7K2`, `BT2020_ITU_PQ`, `3/3 DEVICE`, 75 s, `54.5 fps`, UI `14.4 / 32.5 ms`, `0` drops/rebuffers, clean `50 s` `top` span `main 13.0%`, ripper+OkHttp+Okio `18.0–18.3%`, heap `90.1` / `94.1–95.3 MiB`, `firstFrame 1628 ms`); DV P5 (`BV1kX4y197P4` p1, `3996x2160`, `0x10860000`, `4/4 DEVICE`, 78 s, `59.4 fps`, UI `9.2 / 25.0 ms`, layer `24.0 fps`, `0` drops/rebuffers, `main 13.1%`, ripper+OkHttp+Okio `13.2%`, heap `74.9` / peak `103.2 MiB`, `firstFrame 1502 ms`).
  * **`T6`**: `BV1beNcz2ECq` p1 HEVC 5.2 / 4K120 rows greyed with reasons (`HDR 真彩（HEVC 5.2 超出解码器 5.1）`, `4K 超高清（解码器在此分辨率最高 64 帧）`); HUD entries confirmed; `线程撕裂者：自定义节点` rejected `127.0.0.1` & `bilivideo.com.evil.com` (`请输入有效的 B站媒体服务器地址`) and stayed `未启用` after cancel; 16 benign `C2BqBuffer` retry warnings while paused at `21.8 s`.
  * **`T7` (live rooms, `直播加速` ON, `无痕模式` ON)**: probed 44 rooms across areas 0/1/2/3/6/9; carried >1080p room **`1950882354`** (`1920x1440` AVC fMP4, `tkhd` verified, 91 s guarded): `3/3 DEVICE`, `4193/0` rendered/dropped, `{hit=36, joined=40, served=75, hedge=42}`, layer `59.4 fps` mean (`59.1` med), `TvLiveAccel 3.8%` (total ripper+OkHttp+Okio `5.8%`, `7.3%` w/ GC/JIT), main `1.4%`, heap `27.9 MiB` (`extra-mem`, series end `22.5` / max `31.1 MiB`), `firstFrame 2757 ms` (raw API probe output was not saved in the run folder). 1080p room `1961605007` (86 s): `30.0 fps`, `0` drops, `TvLiveAccel 3.5%` (total `5.1%`), main `1.3%`, heap `22.5 MiB`, `firstFrame 3835 ms`. Transitions (`t7c-transitions`): `5/5 hwRender:1, gdec:0`, `3/3 DEVICE`, `live closed {hit=5, joined=8, served=13, hedge=13, hedgeWon=3}`, clean handoff (1 brief `0.42 s` stall on reopen).
  * **`T8`**: `5/5 hwRender:1, gdec:0`, `7/7 DEVICE`, `4096x2160` AVC `192/3` (`DEVICE`), `102` drops on 4K SDR HEVC / `26` on 1080p; `t8-sleep` (10 s sleep): `surfaceBound afterLoss=true`, `noFrame 3055 ms`, `frames again 4877 ms`, `surfaceBound→firstFrame +4.91 s` (`Waking up from Asleep→firstFrame +5.70 s`, `dropped=0`).
  * **Cleanup**: clean `ceb709d00` build installed, settings read back, `health.sh quick 0.09 s`, `<physical-tv>` asleep (`mWakefulness=Asleep`).
* **Verification (`<phone-2>`, `ceb709d00`, 2026-12-21, 2 independent `run-analyst` passes agreed; no DV required)**:
  * **P1 (`M18.5` carried, mpv on Kotlin ripper)**: PASS — `BV1fiHN6zEfx`, `3840x2160`, `mediacodec`, loopback `http://127.0.0.1:.../{0,1}` (Dart ripper deleted in `ceb709d00`), `00:17→01:13` (~56 s); `p1-mpv.log` stopped at `WaitUntilFirstFrameRenderedNotify` (0 ripper errors; playback progression/exit verified via UI/screenshots).
  * **P2 (`M20.8` carried, refused-host / dead-link recovery, ExoPlayer + Kotlin ripper, `10 s` buffer)**: PASS — `open id=1` → `upsig` corrupt (`+15.087 s`) → `23` 403s across `8` unique hosts (`m187-dead` at `+11.818 s`, `refused=8 usable=3`) → truncated stream → 4 instant `403` replies → fatal `403` (`01:39:32.111`) → refetch **`+2 ms`** (`61123 ms`) → `open id=2` (**`+776 ms`**, `gen=3`, new port/token) → `firstFrame 2826ms` (**`+3.627 s`**) → `isPlaying=true at 61123ms` (**`+3.907 s`**) → `audioPlayout` (**`+4.032 s`**); `实测 59.8`, `丢帧 0`, `c2.qti.avc.decoder`, no failure screen.
  * **P3 (`M20.8` carried, ~2 h link-deadline pause recovery, `180 s` buffer)**: PASS — `pid 17502` stayed alive `2.052 h` (`7387.095 s` after logged pause at `58508 ms`; `0` log lines during pause). On Play (`+242.230 s` past `fetch_ts+7200`, `+237.230 s` past `open_ts+7200`): `link is past its deadline` → refetch at `58512 ms` → `open gen=3` (**`+772 ms`**, new port/token) → `firstFrame 1932ms` (**`+2.711 s`**) → `isPlaying=true at 58517ms` (**`+2.715 s`**) → `audioPlayout` (**`+2.862 s`**); `实测 59.7`, `丢帧 0`, `c2.qti.avc.decoder`, no `403`/stall/failure screen. Clean build omits `deadline=` in log; new link evidenced by deadline message + refetch + new loopback port/token.
  * **Cleanup**: clean `ceb709d00` build installed, settings read back, media volume `0`, all 3 log tags unset.
* **Doc alignment**: updated live docs (`PLAYBACK_PARAMETERS.md`, `ARCHITECTURE.md`, `REVIEW.md`, `PLAN.md`) to describe the shared Kotlin thread ripper (`TvRipper*.kt`, `TvRipperLive.kt`, `TvLiveAccel.kt`), removal of the Dart engine (`M18.7`, PR #159), and current CI test counts (`527` Dart, `167` Kotlin JVM across 12 files). Cross-referenced `M18.3` (PRs #152/#153) and `M18.6` (PR #158) verified figures.
* **Next**: Merge docs PR once CI is green, dispatch soak release with the Kotlin ripper, complete multi-day user soak, then close `M18.7` and Milestone M18.

* M25 (`M25.1`–`M25.5`, done 2026-12-21): archived in [archive/PROGRESS_M25.md](./archive/PROGRESS_M25.md)

### [2026-12-22] Task `M20.12` & Unscheduled SponsorBlock Todo — Added

* **Status**: ⏳ Planned (recorded at the user's request; no code or device changes).
* **Files Changed**: `docs/tv/PLAN.md` (Roadmap M20 row, new "Not Scheduled" row for SponsorBlock replacement, M20 status line, Epic M20.5 `M20.12`, M20 done-when), `docs/tv/PROGRESS.md` (`M20.12` status row and this entry).
* **Added**:
  * **`M20.12`**: backward/forward seeks or playback speed changes triggering `ERROR_CODE_DECODING_FAILED` (retry plays a few seconds then triggers again; more likely on higher-resolution videos including HDR and 杜比视界). Initial read at `655075db1` points to `TvExoRules.errorKind` / `isRecoverable` sending all `4000..4999` errors straight to the failure screen, plus uncapped `getCodecOperatingRateV23` on `PlaneVideoRenderer`, `MediaCodec.flush()`/seek errors, or ripper boundary responses to verify in logcat on `<phone>`.
  * **Not Scheduled todo — SponsorBlock (小电视空降助手) replacement**: SponsorBlock is no longer alive; candidates noted by the user are `std-microblock/SponsorSkipperNet` (on-device audio recognition model; heavy on CPU/RAM, especially on 32-bit `<physical-tv>`) and `HSSkyBoy/BiliFlashDrop` (multi-node servers, closer to current SponsorBlock). Also check upstream `bggRGjQaUbCoE/PiliPlus` and `lemonteaau/PiliPlus` before growing fork diffs in `lib/http/sponsor_block*.dart`.

### [2026-12-22] Milestone M24 (Task `M24.1`): What No Longer Holds (Discussion Gate) — Done

* **Status**: ✅ Done, on `claude/tv-m24-docs-rewrite` (docs only). No device was used.
* **Decisions & Triage Approved**:
  * **Root `README.md` / `README.en.md`**: rewrite from the ground up for end users with full ZH/EN parity; remove wish-coding disclaimer, internal class/milestone names, stale counts, obsolete pre-M17 mpv crash warnings, and wrong BTR claims (`海外节点` default is **Off**, live fMP4 accelerated).
  * **`docs/tv/README.md` / `docs/tv/README.en.md`**: rewrite for contributors/builders preserving §3–§5 anchors; delegate full inventory to `INDEX.md`, upstream-file diff table to `ARCHITECTURE.md` §1.2, and CI file lists to `tv-checks.yml`.
  * **Archiving**: move 6 completed studies (`M12_CRASH_DEBUG.md`, `M13_BASELINE.md`, `M17_MEDIA3_STUDY.md`, `4K_VARIANT.md`, `M20_PHONE_STUDY.md`, `TV_PHONE_REVIEW.md`) and `rearchitecture/` into `docs/tv/archive/` (keeping `M21_PLAYER_STUDY.md` live until `M21` resumes); extract `PLAN_M25.md`, `PROGRESS_M25.md`, `M16_MPV_PARAMETERS.md`, and `THREAD_RIPPER_HISTORY.md`.
  * **Untracked findings triaged**: pinch-zoom fullscreen exit bug (`M23.2`) → **`M20.13`**; `lemonteaau` leftovers, `.lemontea` suffix, Apache-2.0 licenses (`Media3`, `OkHttp`) → **`M26.1`**; Kotlin package reorg + `TvApkInstaller.kt` → **`M26.2`**; 5 minor findings (`搜索历史` held Select, `听音频` single host, `发评论`/`发送弹幕` D-pad focus, frozen danmaku on failure, `R38` HUD after TV settings) → `PLAN.md` **Not Scheduled**.

### [2026-12-22] Milestone M24 (Task `M24.3`): The Live Docs Brought Up to Date — Done

* **Status**: ✅ Done, on `claude/tv-m24-docs-rewrite` (docs only). No device was used.
* **Files Changed**:
  * Ground-up rewrites: `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/INDEX.md`, `docs/tv/PLAYBACK_PARAMETERS.md`, `docs/thread-ripper.md`.
  * Archived/extracted: `docs/tv/archive/{M12_CRASH_DEBUG,M13_BASELINE,M17_MEDIA3_STUDY,4K_VARIANT,M20_PHONE_STUDY,TV_PHONE_REVIEW,PLAN_M25,PROGRESS_M25,M16_MPV_PARAMETERS,THREAD_RIPPER_HISTORY}.md` and `docs/tv/archive/rearchitecture/{REARCHITECTURE,WAY_A_PLAN,WAY_B_PLAN,WAY_C_PLAN}.md` (premise `P5` superseded note added).
  * Updated live docs: `docs/tv/ARCHITECTURE.md` (Mermaid, §1.1 `S20` naming rule, §1.2 Media3 attribution, §2.16, `C27`, §4 `529` Dart / `167` Kotlin tests), `docs/tv/REVIEW.md` (Current Open Findings summary table, M8 snapshot headers, `R32`/`R36`/`R37`/`R41` resolved, `R33`/`R40` locations, §2.5 & §4 refreshed), `docs/tv/DEVICES.md`, `docs/tv/DEV_NOTES.md`, `docs/tv/PLAN.md` (title, `M18.7` release note, `M20.13`, `M26`, Not Scheduled, `M24` done), `docs/tv/PROGRESS.md`, `AGENTS.md`, `.claude/CLAUDE.local.example.md`, `.agents/agents/tv-device-runner/agent.md`, and synced `.claude/agents/tv-device-runner.md`.
* **Verification**: relative-link checker (0 broken relative links), `grep -rn 'M19.4\|M25.2\|M16.3' docs/tv/` greppable, `./tool/agents_sync.sh --check` exit 0, `./tool/privacy_check.sh --range origin/main` exit 0.
* **Next**: Milestone `M24` is complete. Next planned work follows the roadmap (`M26` before `M22`, while `M18.7` completes user soak on `v2.2.1-fork.6453`).

### [2026-12-22] Milestone M26 (Task `M26.1`): Upstream Leftovers, `.lemontea` Suffix & Apache-2.0 Licenses — Done

* **Status**: ✅ Done in code with tests, on `claude/tv-m26-1-repo-license-hygiene`. No device was used (`<physical-tv>` smoke check pending for `关于 → 开源许可` and `versionName`).
* **Files Changed**:
  * Reverted to exact upstream `72422c23d`: `.github/workflows/build.yml` (`default: true` restored for unused platform inputs) and `ios/Runner.xcodeproj/project.pbxproj` (`PRODUCT_BUNDLE_IDENTIFIER = com.example.piliplus`).
  * Dropped `.lemontea` `versionName` suffix: `android/app/build.gradle.kts` (removed `versionNameSuffix = ".lemontea"`), `lib/scripts/build.ps1` (removed `$customVersionName`, passes `pili.name = $versionName` and `version=$versionName+$versionCode`), `docs/tv/README.md` §4, `docs/tv/README.en.md` §4. Kept `applicationId = "com.lemontea.piliplus.tv"` and `-Pdev`'s `.dev` suffix.
  * Bundled Apache-2.0 license notices: added verbatim `docs/licenses/apache-2.0.txt` (11,358 bytes), listed it under `flutter.assets` in `pubspec.yaml`, and updated `lib/main.dart`'s `LicenseRegistry.addLicense` block to load it once and register `AndroidX Media3` (`Copyright The Android Open Source Project`) and `OkHttp` (`Copyright Square, Inc.`) alongside `Bilibili-thread-ripper`.
  * Regression tests: added `repo and license hygiene (M26.1)` group in `test/tv_exo_hooks_test.dart` (2 tests verifying the bundled Apache-2.0 asset/registrations and absence of `.lemontea` suffix in Gradle/PowerShell build scripts).
* **Verification**:
  * `git diff 72422c23d816e7d0b227f43f8917b04a1e2c2dd2 -- .github/workflows/build.yml ios/` empty.
  * `./tool/tv_patch.sh status`: 39/39 `[APPLIED]`.
  * `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`, `./tool/privacy_check.sh --worktree`: all exit 0.
  * `flutter analyze --no-pub --no-fatal-infos` (exact `tv-checks.yml` list, 36 items): 0 errors, 0 warnings, 2 pre-existing infos in `lib/utils/update.dart`.
  * `flutter test --no-pub` (exact `tv-checks.yml` list): `531/531` passed (+2 from `529`).
  * `JAVA_HOME=.../openjdk@25/... ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug --no-daemon`: `167/167` passed across 12 XML test files (0 failed, 0 skipped).
* **Next**: Run `<physical-tv>` smoke check for `关于 → 开源许可` (`AndroidX Media3`, `OkHttp`) and release `versionName` (without `.lemontea`), then proceed to `M26.2`.

### [2026-12-22] Milestone M26 (Task `M26.2`): Reorganize Fork Kotlin into `.tv` / `.tv.exo` / `.tv.ripper` Packages & Extract `TvApkInstaller.kt` — Done

* **Status**: ✅ Done in code with tests, on `claude/tv-m26-2-kotlin-packages`. No device was used (`<physical-tv>` smoke check pending for `M26.2`). Milestone `M26` is complete in code.
* **Prior task smoke check (`M26.1`, 2026-12-22)**: `<physical-tv>` **PASS** on `dc38108c9` (`com.lemontea.piliplus.tv.dev`, `versionName=2.2.1` without `.lemontea`, `apache-2.0.txt` (11358 B) & `bilibili-thread-ripper.txt` (1092 B) bundled & registered — noting upstream `lib/pages/about/view.dart` currently has no `showLicensePage` UI button; cold launch `1638 ms`, `退出无痕模式` ON, 1080p `BV1NGZtBwELa` `hwRender:1, secure:0, gdec:0`, `DEVICE`, `firstFrame 1489ms`, `0` drops/errors, Kotlin ripper loopback active, `health.sh quick` `media.player: ok, 0.10 s`, TV asleep).
* **Files Changed**:
  * Extracted APK updater channel: new `android/app/src/main/kotlin/com/example/piliplus/tv/TvApkInstaller.kt` (`package com.example.piliplus.tv`) holding `com.example.piliplus/apk_installer`, `waitingForInstallPermission`/`returningFromInstaller`, `updatePrefs`, `onResume()`, `launchApkInstaller`, `currentVersionCode`, `cleanupInstalledApk`, and `clearPendingApk`; shrunk `android/app/src/main/kotlin/com/example/piliplus/MainActivity.kt` to 49 lines while keeping upstream lifecycle overrides intact.
  * Moved all 17 fork Kotlin main files and all 13 Kotlin test files (`git add -f` past upstream's `test*` ignore rule) into subpackages with updated `package` declarations and cross-package imports (`TvBridge.kt` → `tv.exo.TvExoPlayer`, `tv.ripper.TvRipperBridge`; `TvExoEngine.kt` → `tv.ripper.TvRipperBridge`):
    * `com.example.piliplus.tv`: `TvApkInstaller.kt`, `TvBridge.kt`, `TvImeRules.kt` + `TvBridgeRulesTest.kt`, `TvImeRulesTest.kt`.
    * `com.example.piliplus.tv.exo`: `TvExoAudio.kt`, `TvExoCodecProbe.kt`, `TvExoEngine.kt`, `TvExoFrameWatch.kt`, `TvExoLoadControl.kt`, `TvExoPlayer.kt`, `TvExoRules.kt`, `TvExoSurfaceHost.kt` + `TvExoAudioTest.kt`, `TvExoFrameWatchTest.kt`, `TvExoLayerPlaceTest.kt`, `TvExoRulesTest.kt`.
    * `com.example.piliplus.tv.ripper`: `TvLiveAccel.kt`, `TvRipperAuto.kt`, `TvRipperBridge.kt`, `TvRipperHosts.kt`, `TvRipperLive.kt`, `TvRipperPace.kt`, `TvRipperProxy.kt` + `TvLiveAccelTest.kt`, `TvRipperAutoTest.kt`, `TvRipperFixtures.kt`, `TvRipperHostsTest.kt`, `TvRipperLiveTest.kt`, `TvRipperPaceTest.kt`, `TvRipperProxyTest.kt`.
  * Updated hardcoded Kotlin paths: all 9 paths in `test/tv_exo_player_test.dart`; patch headers (and `TvNetBench.kt` package/imports in `bench.patch`) in `tool/tv_m18/{no_opener,start_trace,bench}.patch`.
  * Updated live docs: `AGENTS.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/REVIEW.md`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, and `docs/tv/PROGRESS.md` (paths and `531` Dart / `167` Kotlin counts).
* **Newly logged bug (2026-12-22, `PLAN.md` Not Scheduled)**: clicking a link to another video in comments delays a few seconds and shows toast `Wi-Fi网络异常 ... corrupted Huffman code` (`AccountManager.dioError` on `DioExceptionType.unknown` via upstream `Request` / `Http2Adapter` / `RetryInterceptor` / `gzip`+`brotli` decoder), while the new video still opens and plays cleanly on ExoPlayer + Kotlin ripper.
* **Verification**:
  * `./tool/tv_patch.sh status`: 39/39 `[APPLIED]`.
  * `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`: exit 0.
  * `flutter analyze --no-pub --no-fatal-infos` (exact `tv-checks.yml` list, 36 items): 0 errors, 0 warnings, 2 pre-existing infos in `lib/utils/update.dart`.
  * `flutter test --no-pub` (exact `tv-checks.yml` list): `531/531` passed.
  * `JAVA_HOME=.../openjdk@25/... ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug`: `167/167` passed across 12 XML files (`tv`: 2 files / 3 tests; `tv.exo`: 4 files / 51 tests; `tv.ripper`: 6 files / 113 tests; `TvRipperFixtures` loaded fixtures cleanly; 0 failed, 0 errors, 0 skipped).
  * `git apply --check`: `no_opener.patch` OK, `start_trace.patch` OK, `bench.patch` Kotlin hunks (`--include='android/*'`) OK (its upstream `lib/plugin/pl_player/controller.dart` hunk drifted in `M25`, outside `M26.2`).
* **Next**: Run `<physical-tv>` smoke check for `M26.2` (cold launch, `TvBridge` / `TvExoPlayer` / `TvRipperBridge`, 1080p playback with `退出无痕模式` ON, `health.sh quick`, sleep TV), then merge. Next milestone follows the roadmap (`M22` waits on the user's research).

### [2026-12-22] Task M20.10: More Phone Reproduction Details — Recorded

* **Status**: ⏳ Planned (docs only; no code or device run). Kept local on `claude/tv-m20-10-details` while the user does further testing, until they asked on 2026-12-23 to bring it into pull request 176.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **User observations** (`2026-12-22`, the user; more testing to follow):
  1. **`<phone>` (Xiaomi HyperOS)**: the forward jump appears to happen only when switching to another app, waiting until PiliPlus shows up in the HyperOS Dynamic Island, and then switching back. Switching back fast enough — before PiliPlus's progress displays on the Dynamic Island — leaves the progress bar unmoved.
  2. **`<phone-2>` (RedMagic)**: in portrait (vertical) mode with the video inline (not fullscreen), so the bottom navigation bar sits over comments or recommended videos. Swiping up to enter Recents, switching to another app, then returning via Recents does not move the progress bar. Using the bottom bar swipe left/right gesture to switch between the previous and current app moves the progress bar a little (smaller jump than on HyperOS).
  3. **Switching to Recents while playing**: also shows the loading animation, and the time below the animation advances rapidly (jumping forward 3–4 seconds every time), while the actual time on the progress bar stays stable and at the correct time.
  4. **Release vs dev build**: (3) appears to happen only in the release build; (1) happens in both, though not as badly in the dev build. The user plans to do more testing and add more details.
* **Code-check leads** (`2026-12-22`, at `42e9adec5`; nothing run on a device): one for each observation, in `PLAN.md` (`M20.10`, "Code-check update"; taken out on 2026-12-24, when the task was done), with what the code has said about them since.
* **Verification**: `./tool/agents_sync.sh --check` exit 0; `./tool/privacy_check.sh --worktree` exit 0; `./tool/privacy_check.sh --range origin/main` exit 0 (after commit).
* **Next**: the user does further testing and adds more details.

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

### [2026-12-22] The Order of the Open Work — Recorded in the Plan

* **Status**: ✅ Recorded. Markdown only, on `claude/tv-m27-order`. No code changed, and no device was used.
* **Asked** (the user, 2026-12-22): "record the order in the plan". They accepted an order for M20's bugs, M27, M22 and M21, in five groups.
* **Where it is**: `PLAN.md`, M27's section, "Order of the open work". The Roadmap's M20 and M27 rows, M20's status and Phase 6's order note point there.
* **Taken into tasks**: four Not Scheduled rows moved, each as an "Also" line with what done looks like: the held Select on a 搜索历史 chip (`M27.2`), `R38` (`M27.3`), the danmaku frozen over the failure screen (`M27.9`), and 发评论's button with the 发送弹幕 bar (`M27.12`). Three open findings of `REVIEW.md` have a task now: `R2` part 1 and `R5` items 1–3 (`M27.12`), and `R33` (`M27.13`).
* **Corrected on the way**: the Not Scheduled row for the 搜索历史 chip said that its delete button still works. The chip has none: with the D-pad only 清空 removes history (`M19.10`'s pass, and the code today).
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (ten status rows and this entry), `docs/tv/REVIEW.md` (`R2`, `R5`, `R33`, `R38`).
* **Next**: group 1: `M27.1`, `M27.2` and `M27.3`, then the user's release.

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

### [2026-12-22] The Order of the Open Work — Two Corrections

* **Status**: ✅ Done. Markdown only, on `claude/tv-m27-updater`. No device was used.
* **M22**: its Roadmap row, its Status and `M22.1`'s row still said that all of it waits on the user's research. Only `M22.2` does, and what follows it, as the order says.
* **Group 2**: it named two phone sessions only. By their own text, `M20.11` (its Steps), `M20.12` (its proposed fix) and `M27.9` (its device check) also need the TV, and the list says so now.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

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

### [2026-12-23] Milestone M20 (Tasks `M20.10`, `M20.11`, `M20.12`): The Log Before the Fixes — Prepared, the Bugs Are Open

* **Status**: 🔄 In progress, on `claude/tv-m20-10-surface-state`. **None of the three bugs is fixed**, and nothing changes for the user. The code was read, built and tested on the Mac, then run on `<phone-2>` the same day, where none of the three showed. The user approved this preparation on 2026-12-23.
* **Files Changed**: `[NEW] exo/TvExoSurfaceState.kt`, `[NEW] exo/TvExoNotes.kt`, `[NEW] TvExoSurfaceStateTest.kt`, `[NEW] TvExoNotesTest.kt`, `exo/TvExoEngine.kt`, `exo/TvExoAudio.kt`, `exo/TvExoRules.kt` (two of Media3's state numbers), `[NEW] lib/tv/tv_exo_notes.dart`, `[NEW] lib/tv/tv_exo_session.dart`, `lib/tv/tv_exo_player.dart`, `lib/services/audio_handler.dart` (upstream's: an import and one line), `test/tv_exo_player_test.dart`, and `PLAN.md`, `PROGRESS.md`, `ARCHITECTURE.md`, `DEVICES.md`, `README.md`, `README.en.md` in `docs/tv/`.
* **The surface's flags** (the first commit, no change in behaviour): `bound`, `detached` (`detachedSurface` before; still volatile, written on the playback thread), `surfaceLost` and `lostWhileOpen` moved from `TvExoEngine` to `TvExoSurfaceState`. The engine makes every call to the player as before, in the same order. `lastSeekAt` stays in the engine. Old and new were compared line by line, and by a throwaway test that ran the old code beside the new one through 800,000 random steps: the same answer at each, 800 seeks among them.
* **The log** (the second commit): `m2010`, `m2011` and `m2012` lines, one group a task, listed with how to read them in `PLAN.md` (Epic M20.5). They're on in a `.dev` or `.debug` app only, and made for events, never per frame. The new overrides in the video renderer return what Media3's return.
* **Design notes**:
  * The dev app that runs on devices is built in release mode, where Dart's own player log is off (`kDebugMode`), and Kotlin's is on in the release app too. So the new lines have a switch of their own, the package's name.
  * `fastForward` isn't in upstream's `audio_handler.dart`, but in `audio_service`. A subclass of upstream's handler logs it and the rest, and the hook stays at one line and an import.
* **Found by reading** (Media3 1.11.1's class files; all in `PLAN.md`): a seek Media3 drops still reports a jump of the position, so the log has the renderer's own reset beside it. `DefaultAudioSink` turns every PCM format into 16-bit before 音量均衡's processors, so 24-bit audio should be balanced too, against what `M20.11` says. The system's position of a paused video that buffers stands still, so that guess alone moves no bar.
* **The user's phone notes came in** (docs only, the user's ask on 2026-12-23): the entry "Task M20.10: More Phone Reproduction Details" of 2026-12-22 and its part of `PLAN.md`. The user's jump moves the progress bar, so the dropped seek can't explain it alone.
* **Verification**: the patches applied (39), `agents_sync.sh --check`, `privacy_check.sh`; `tool/tv_m18/start_trace.patch` still applies.
  * At `50e25d32e`: CI's lists of then, with `tool/tv_upstream_hooks.sh`, which `M27.7` has since replaced by analyzing all of `lib` and `test`: no error or warning, 536 Dart tests (5 new) and 184 Kotlin tests (17 new).
  * After the review's corrections, with `M27.7` and `M27.18` merged in: analyze of `lib` and `test` with no error or warning (65 infos); 608 of 608 Dart tests; 186 Kotlin tests, 185 passed and `M27.18`'s ignored one skipped.
* **Reviewed** (2026-12-23): two readers read the pull request at `affba65fc`. They found no change in playback, and five things to correct, all done the same day:
  * No test covered `fastForward` and `rewind` in `TvExoSessionHandler`: with either broken, all passed. The test of the system's controls now has both, 10 s on and 10 s back, and fails with either broken.
  * The release app logged nothing, but made a little of the text first (`seek to=`, `open gen=`, the player's position). It makes none now, and a test holds the session's half to it.
  * A `session` line gave the paused video's position also when 听音频's page had taken the call for mpv. The line now says where it went: `for=page` or `for=video`.
  * `decoder reset` isn't a seek's alone: Media3 also logs one whenever the video renderer is enabled. `PLAN.md` and the comment in `TvExoEngine.kt` say when it tells something.
  * This entry and `ARCHITECTURE.md` had figures and a script from before `main` was merged in.
* **The run on `<phone-2>`** (2026-12-23, 03:44–04:17 ET, the dev build at `50e25d32e`, 无痕模式 on; the results and what's still open are in `PLAN.md`, under each task):
  * `M20.12`: no decoder error on 4K60 AVC, HEVC and HDR10 at up to 3x. All 8 decoder starts at 2x began with no operating rate, and 7 never got one while the video stayed at 2x. 13 of 13 speed changes on a kept decoder sent it, and 0 of 18 seeks did. A link to dropped frames isn't shown.
  * `M20.11`: the gain is applied to 16-bit AAC: 标准 +3.6 dB, 高动态 −6.4 dB, on a video measured at −17.6.
  * `M20.10`: 9 paused returns, inline at 1080p: the position never moved, and nothing asked for a seek.
  * **How the figures were checked**: two analysts worked from the logs, apart from the runner's report and from each other. Both did `M20.12`; one did `M20.11` and `M20.10`. They agree. Two of the 9 returns aren't in the runner's step list, so their way back isn't known.
  * **Also seen**: one read from the loopback server timed out while paused, and playback went on.
  * **Corrected by it**: `videoDecoder release` reads 0 for every counter; the dropped frames are in the lines of each pause.
* **Not run**: `<phone>`, and `<physical-tv>` until later the same day ("The Log's TV Check" below); 重试, since nothing failed; 杜比视界, AV1, HLG, Hi-Res and E-AC-3; a change of 音量均衡 with a video open; fullscreen and the bottom-bar swipe for `M20.10`.
* **Next**: the same on `<phone>`, where the user saw the bigger jump, with what is left on `<phone-2>` (`PLAN.md`, group 2); then the fixes, `M20.10` first.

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

### [2026-12-23] The Order of the Open Work, and 空降助手's Server

* **Files Changed**: `docs/tv/PLAN.md` ("Order of the open work" in M27's section, the Not Scheduled row for SponsorBlock), this file.
* **The order** (the user, 2026-12-23: "The order works"): PR #176, `M27.12`, a release the user starts, one session on `<phone-2>`, the fixes of `M20.10`, `M20.12` and `M20.11`, `M27.9`, group 3 once the user closes M18, then upkeep, M22 and M21. So `M27.12` moved up from group 4.
* **空降助手** (the user, the same day: "Check it, put the switch to not scheduled for now."): it works on `<physical-tv>` with the default server upstream moved to on 2026-12-15, `https://bsb.prts.cc`. 服务器状态 read 正常, and 3 of 3 videos skipped their marked part by themselves. Not tried: Select on a 手动跳过 prompt. What is still wanted is in the row.

### [2026-12-23] Milestone M20 (Tasks `M20.10`, `M20.11`, `M20.12`): The Log's TV Check, With `M27.18`'s Fix Merged In

* **Status**: 🔄 In progress, on `claude/tv-m20-10-surface-state` (PR #176). The three bugs are open, and nothing changes for the user.
* **Files Changed**: `exo/TvExoEngine.kt`, `exo/TvExoNotes.kt`, `TvExoNotesTest.kt` (a comment), `PLAN.md`, `ARCHITECTURE.md`, `DEVICES.md` and this file; the rest came with the merge of `claude/tv-m27-18-seek-fix` (PR #181).
* **The merge**: `TvExoEngine.kt` keeps both sides, and the seek fix does what it did. `M27.18`'s two `m2718` lines go through `TvExoNotes` now, with the same words and in a dev build only.
* **The check** (`<physical-tv>`, 17:05–17:26 EST, 1080p, at `affba65fc`, before the merge, against `main`'s code): all of it played as on `main`; the list and the times of the returns from Home are in `PLAN.md` (`M20.10`).
* **The merged build's short check** (`<physical-tv>`, the same day, 22:18–22:37 EST, 1080p): passed.
  * Rewind held 7 s to 0:00 failed 0 of 5 times, three Rewinds from about 0:07 0 of 5, Fast Forward held to the end 0 of 3, and no wrong cut in 145. Four jumps out of the buffer each had their cut, and the picture 0.4 to 1.5 s after the key.
  * Home and back, a quality change, 2x, a second video and a live room at 720p all played. The `m2718`, `m2010`, `m2011` and `m2012` lines are all written, with no URL or account data in them.
  * For `M20.10`: after one paused return from Home a later keyframe showed, and after Play the picture stood still for 3.4 s, once. One return wasn't timed on `main`, where three gave 14.6 s.
* **Two faults found, both on `main` too**:
  * After three paused returns from Home, Play leaves the picture still while the sound runs: 14.2 s, and 14.6 s on `main`, once each. It fits `M20.10`'s quick look, and the user agreed the same day to take it with that task: its Check and Done when have the case now.
  * Right after a cold start with a video opened by an intent, Rewind can miss the HUD: 3 of 3 tries, and 2 of 4 on `main`; later 2 of 4 and 2 of 3 on the seek fix's build. Cause not known; a row in Not Scheduled.
* **Read in the code, not run**: on the TV the app asks for no seek on the new surface, so there is none for Media3 to drop, as the quick look has it for a phone. A fix by that seek has to turn it on there, and to keep the frames back to the last keyframe.
* **`M27.18`'s jump times** were derived again by two analysts, who agree with the run; its entries say so.
* **Verification** (the merged tree): analyze of `lib` and `test` with no error or warning (65 infos); 608 of 608 Dart tests; 193 of 193 Kotlin tests, none skipped; `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0; `tool/tv_m18/start_trace.patch` still applies.
* **Next**: nothing for the log: the merged build's check passed, and PR #176 is in `main` (2026-12-23). The fixes come after the phone session (`PLAN.md`, group 2).

### [2026-12-23] Milestone M20 (Task `M20.13`): Leaving Fullscreen Takes the Pinch Zoom Off the Small Player — Code Done

* **Status**: 🔄 Code done, on `claude/tv-m20-13-zoom-reset`. **No device has checked it.** The check needs a real pinch, so it is the user's: five steps in `PLAN.md`, under `M20.13`.
* **Files Changed**: `[NEW] lib/tv/tv_player_zoom.dart`; `[MODIFY] lib/plugin/pl_player/view/view.dart` (one import, and the controller made in `initState`), `test/tv_exo_player_test.dart` (5 tests, and 4 for 画中画), `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What was wrong**: as the review said. Upstream's player view lives on when fullscreen ends, and its zoom with it. Only 还原屏幕 took the zoom back. The offset was measured on the whole screen, so the small player was shifted too.
* **What changed**: `TvPlayerZoom` takes the place of upstream's `TransformationController`. It listens to `isFullScreen`: when fullscreen ends, the zoom goes back to none and 还原屏幕 goes. Entering fullscreen changes nothing. On a TV it listens to nothing.
* **Late writes**: a reset alone wasn't enough. Three things from before the exit could still write a zoom: 还原屏幕's animation (255 ms), the fling after a pinch, and a pinch still going while the phone turns. So after the exit nothing is written until the next touch, wheel or trackpad gesture. With the reset but without this, two of the tests fail.
* **The ways out of fullscreen** (from the code): 退出全屏, Back, the swipe in the middle, turning the phone, the end of a video with 自动退出全屏 on, and a video that can't be opened all end in `isFullScreen` going false, which is what the zoom follows. Another episode opened in fullscreen stays in fullscreen, and keeps its zoom as upstream has it. Another page gets a player view of its own, with no zoom. 画中画 doesn't end fullscreen; it has its own rule, next.
* **画中画** (added the same day): asked whether the zoom should go there too, the user agreed.
  * **How its start is caught**: nothing in Dart is told of it. `MainActivity` sets `AndroidHelper.isPipMode`, which the page and the player controller only read. The button and, before Android 12, Home go through `enterPip`; since Android 12 the system starts it on Home by itself. So `TvPlayerZoom` reads the controller's `isPipMode` whenever the window gets a new size.
  * **The order**: Android's code (API 37) tells the activity of 画中画 before it lays the window out at the small size, and Flutter tells its listeners of the new size before it draws a frame of that size. So the small window's first frame has no zoom. While the system shrinks the window it may still show the last frame of before, zoomed; no device has shown it.
  * The reset is the one for fullscreen's end, with the same hold on late writes. It also covers a zoomed small player going into 画中画. Without a zoom nothing changes, and another size alone, as in split screen, keeps the zoom. On a TV it listens to nothing.
* **Verification**:
  * The tests pump upstream's real player view over ExoPlayer's adapter and pinch it with two fingers. With upstream's controller, three of the five fail: the small player keeps the zoom and an offset. With the change all five pass.
  * CI's analyze list: 0 errors, 0 warnings, the 2 known infos in `lib/utils/update.dart`. CI's test list: `536/536` (+5). `tv_patch.sh status` 39/39, `agents_sync.sh --check` and `tv_upstream_hooks.sh` pass. No Kotlin changed, so its tests weren't run here; CI runs them.
  * Not checked: mpv in a test (its view needs the native player). It sits under the same zoom.
  * 画中画, on the branch with `main` in it: 4 tests more, on the same view. A flag and a new window size stand for Android's 画中画. Without the rule all four fail; without the hold, two; with the rule on a TV too, or a listener left behind, the TV's. Analyze of `lib` and `test`: 0 errors, 0 warnings, 65 infos. `638/638` Dart tests. `tv_patch.sh status` 39/39, `agents_sync.sh --check` and `privacy_check.sh` pass. No Kotlin changed.
* **Next**: the user's phone check, then the merge.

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

### [2026-12-23] Milestone M18 (Task `M18.7`): Playback Performance on ExoPlayer — Closed by the User

* **Status**: ✅ Done, `M18.7` and M18 with it, on `claude/tv-m18-close`. Docs only; no device was used.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/INDEX.md` and this file.
* **The user's words** (2026-12-23, about 23:09 EST): "Okay close it". They had been told that only their own normal viewing was left, with the advice to wait a few days on the next release, since no release has `M27.18`'s fix yet.
* **What that means**: M18 closed two days after `v2.2.1-fork.6453` (2026-12-21), the first release with only the Kotlin ripper. `v2.2.1-fork.6444` (2026-12-18) already used it on Android, with the Dart one still in the build. The soak of several days didn't take place, so nothing here says that one passed. Whatever normal viewing still turns up becomes a task of its own.
* **What M18 brought** (`<physical-tv>`, 线程撕裂者 on, `M18.1` against the final build unless noted):
  * 线程撕裂者 is one Kotlin service for ExoPlayer and mpv, for videos and live rooms, off Flutter's thread. The Dart one is gone.
  * 4K 杜比视界 with heavy danmaku: 58 fps, from 29–34; UI p90 19–20 ms, from 44–57; the main thread at 15–17 % of a core, from 51–56; a D-pad step 51 ms at p50, from 96. 1080p: 59 fps, from 44.
  * Starts (`M18.3`'s build, 2026-12-18): the first frame at 1:30 after 3.74 s, from 7.86; 4K 杜比视界 plays after 3.39 s, from 6.19.
* **The bar**: read part by part against the record, under "Done when" in M18's section. Two gaps are written there as they are: the pipeline's 50 Mbit/s was never met and no decision of the user's names it, and two items of M17's device bar weren't in `M18.7`'s run.
* **What stays open, and where**:
  * The ripper's own wait between two pieces, which can outlast the player's 8 s read timeout: `M27.5`.
  * The picture that stands still at Play after paused returns from Home: `M20.10`.
  * The picture that freezes while the position and 弹幕 go on: its row in `PLAN.md`'s Not Scheduled.
* **What no longer waits**: `M27.4`, `M27.5`, `M27.6`, `M27.11`, and M18's part of `M27.14`. Their place in the order is the user's and hasn't changed.
* **Verification**: `agents_sync.sh --check` and `privacy_check.sh` exit 0; the tables' columns and the links checked by a script.
* **Next**: a release, which the user starts, then the phone session on `<phone-2>` (`PLAN.md`, "Order of the open work").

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

### [2026-12-24] Milestone M20 (Task `M20.11`): 播放信息 Says When a Video Has No Loudness Data — Done

* **Status**: ✅ Done, PR #186 (`claude/tv-m20-11-loudness-note`). **The device check passed** on `<physical-tv>` and `<phone-2>`.
* **Files Changed**: `lib/tv/tv_exo_hud_text.dart`, `tv_exo_player.dart`, `tv_exo_touch.dart` and `tv_hud_exo.dart`; `test/tv_exo_hooks_test.dart` and `test/tv_player_hud_test.dart`; `docs/tv/PLAN.md`, `ARCHITECTURE.md` (§2.16 and the count of Dart tests) and this file. No upstream file.
* **Why**: 标准 and 高动态 do nothing for a video Bilibili sent no loudness for, and 播放信息's 音量均衡 row still showed the setting's name. So the setting looked broken (the user, 2026-12-17 and 2026-12-23).
* **What the row says now**, on ExoPlayer, on the TV and on a phone alike:
  * on, and applied: `标准 (-14 LUFS) · 调整 +5.4 dB`, the gain really sent; `调整 0 dB` for a video already at the target; `动态压缩 · 随播放调整`;
  * on, with no loudness data: `标准 (-14 LUFS) · 本视频无响度数据，不调整`;
  * on, for a video measured below the floor: `标准 (-14 LUFS) · 本视频响度低于 -28 LUFS，不调整`;
  * 关闭: `关闭`; a live room: `直播不做均衡`; audio passed through: `直通，不调整`. These three are as before;
  * just after an open, before the audio format is known: only the setting's name, `标准 (-14 LUFS)`, unless a reason is already certain, such as no loudness data.
* **Design notes**:
  * One source: `TvExoHudText.normalization` makes the text, and both 播放信息 take it from `infoRows`. The two copies of the old line are gone. The reasons are those of the HUD's toast (`TvExoNormalization.whyOff`), so the two can't give different ones.
  * The row reads what was sent, kept in `TvExoFacts.normalization` at each open and at a change from the TV's HUD, and not the setting of now. On a phone a change in 播放设置 waits for the next open, and a gain worked out from the new setting would have been one nobody hears.
  * What is applied didn't change, no setting was added, and mpv's 播放信息 is still upstream's.
  * An independent review the same day found that the row claimed a gain before the audio format was known, when the sound may still turn out to be passed through (`直通，不调整`). It now waits for the format (`TvExoFacts.audioMime`).
* **Verification**: `flutter analyze` on `lib` and `test`, 0 errors, 0 warnings, 65 infos; 642 of 642 Dart tests, 4 of them new: every case of the row; no gain before the audio format is known (it fails without that fix); the row after a change of the setting that wasn't sent; and both 播放信息 by widget, with the TV's row on one line and not cut off. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0. No Kotlin changed, so its tests are left to CI.
* **The device check** (2026-12-24, 03:30 to 03:45 EST, the dev build of `e4889569d`): **passed**.
  * `<physical-tv>`, through the HUD: `BV1fiHN6zEfx` read `标准 (-14 LUFS) · 调整 +5.4 dB` (after the change and after a fresh open), `高动态 (-24 LUFS) · 调整 -4.6 dB` and `关闭`; `BV1xx411c7XZ`, without loudness data, `标准 (-14 LUFS) · 本视频无响度数据，不调整`. One line each, not cut off, and each matched its `m2011` line.
  * `<phone-2>`, 更多设置 → 播放信息: the two 标准 rows read the same, one line each; the second ends close to the right edge. Its app log is silent, so there was no line to compare with.
  * Not seen: a literal `measured=none`, in about 20 videos. `BV1xx411c7XZ` logs `measured=0.001`, which counts as no data and gives the same text; the unit tests cover a video with no measurement at all.
  * 音量均衡 is back at 关闭 on both, as found.
* **Next**: `M20.10`'s fix, then `M20.12` (the order in `PLAN.md`'s M27 section). 音量均衡 during playback on a phone is on `M20.14`'s list.

### [2026-12-24] A New Look for the TV Player's HUD Joins Not Scheduled

* **Status**: recorded, not scheduled. Docs only; no app code changed.
* **Files Changed**: `docs/tv/PLAN.md` (a new last row in the Roadmap's "Not Scheduled") and this file.
* **Why**: the user, 2026-12-24: "The TV HUD works but it looks too basic. Add a task to not scheduled to revamp it." The row says what a style has to respect and what was seen on today's HUD.
* **Checked**: `privacy_check.sh` and `agents_sync.sh --check` exit 0. No Flutter tests, since only docs changed.
* **Next**: concept images of a few styles for the user to pick from. The work starts when they have picked one and given it a place in the order.

### [2026-12-24] The User's Decisions: `M20.17` Added, `M20.14`'s Picks, and a Yes to `M27.16`

* **Status**: docs only, on `claude/tv-decisions-1224`; no app code changed. The decisions are the user's, of about 06:00 EST.
* **Files Changed**: `docs/tv/PLAN.md` (M20's and M27's rows, status and tasks, and "Order of the open work") and this file.
* **`M20.17` is new, right after `M20.12`**: a 倍速 pick with 杜比全景声 直通 is undone. It was found in `M20.12`'s run on `<physical-tv>` that morning, and a second reader of the log confirmed it. The figures and the ways to weigh are in the task.
* **`M20.14`**: the comparison is done and the user picked five parts, listed in the task in their order. "Leave 下个视频 out".
* **`M27.16`**: yes to both parts. It runs with group 4, and the user merges the hook's change themselves, as with any oversight rule the move touches.
* **`M20.10`** (PR #185) waits for its check on `<phone>`, which the user doesn't have at hand now.
* **Verification**: `privacy_check.sh` and `agents_sync.sh --check` exit 0. No Flutter tests, since only docs changed.
* **Next**: group 2 as it stands: `M20.10`'s check on `<phone>`, `M20.12`, `M20.17`, `M27.9`, then `M20.14`.

### [2026-12-24] Milestone M20 (Task `M20.12`): A Higher 倍速 No Longer Asks a 4K Decoder for More Than It Declares — in Code

* **Status**: in code, on `claude/tv-m20-12-rate-cap`. The device check came later the same day: the next entry.
* **Files Changed**: `exo/TvExoRules.kt`, `exo/TvExoCodecProbe.kt` and `exo/TvExoEngine.kt`; `TvExoRulesTest.kt` and the new `TvExoDecoderRateTest.kt`; `docs/tv/PLAN.md`, `PLAYBACK_PARAMETERS.md` (§1), `ARCHITECTURE.md` (the count of Kotlin tests), `DEVICES.md` (§2, §8) and this file. No Dart and no upstream file.
* **Reproduced on `<physical-tv>`** the same morning (03:45 to 04:51 EST, `main`'s player): 23 failures, all from Media3's request for a decoder rate, the frame rate times the speed. At 4K the TV took everything up to 75 and refused everything from 89.91. The table and the rest of the figures are in the task.
* **What changes**, in two parts so that each can be tried on the TV: `d2b18cf92` is the cap alone, `d49034e0f` both parts.
  * A higher speed never asks a decoder for more than it declares for the video's size. At 4K60 on the TV that is 60 at every speed from 1x up.
  * A new decoder (another app, the next video) is made with the rate. It was never told one.
* **Changed after PR 189's review** (the same day; an independent reader found three things, and all three held up in the code and the saved logs):
  * **A decoder made with a rate has never run on a device**, and if one refused it, 重试 would have asked for the same again. After a decoder failure the next decoder is now told nothing, as on `main`. The device check names the cases, and a failure at a decoder's start sends the second part back.
  * **3840 × 1600 got a cap of 81**, and 2560 × 1440 one of 135, since the decoder's 60 at 4K was scaled by pixels. The TV was never seen to take more than 75 above 1080p, so 60 stays 60 above 1080p. 1080p keeps its 120.
  * **仍要尝试 on a 4K120 stream lost the refusal that ended it** (the log of 2026-12-04: asked for 120, "not enough", `NO_MEMORY`, twice). The cap now holds the speed's part only, and a video's own measured frame rate is asked for as before.
  * The second part was reverted and put back on top of the corrected cap, so that the cap alone can be built from a commit.
* **Design notes**:
  * Media3 has one method for the rate, `getCodecOperatingRateV23`. It is asked when a decoder is made and when the speed, the stream or the measured frame rate changes, so an override there covers every path (Media3 1.11.1's classes read).
  * A kept decoder is asked for the next stream's rate while it is still at the old size. So the cap is the lower of the two sizes', and the rate is asked for again at the new size's first frame.
  * Android's frame-rate range alone isn't safe as a cap: it has no levels for 杜比视界 to narrow it by. The decoder's performance point at 4K bounds it.
  * Media3's measure is the last stream's until the new one's first frame is out. It doesn't count as the new video's own until then, or 1080p at 120 fps would take the next 4K video over its cap.
  * Asking again just after a decoder is made isn't enough: after a paused return Media3 has measured nothing. The renderer keeps the last frame rate it knew. A video of another frame rate starts with the last one's, up to the cap, for about 16 frames.
  * Left as they were: the speeds offered, `4006`, and no automatic retry after a decoder error.
* **Verification**: 207 of 207 Kotlin tests, 14 of them new (202 of 202 at the cap alone). `TvExoDecoderRateTest` runs the app's own renderer on Media3's, with a decoder that gives back each frame it's fed: without the cap it is told 62.5 to 150 at 4K, and without the second part a new decoder is told nothing. Each of the changes after the review was taken out in turn, and a test failed each time. `flutter analyze` on `lib` and `test`, 0 errors, 0 warnings, 65 infos; 642 of 642 Dart tests. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Next**: the device check on `<physical-tv>`, then `<phone-2>`, as listed in the task: first the cap alone, then both parts.

### [2026-12-24] Milestone M20 (Task `M20.12`): The Device Check Passed, and Both Parts Stay — Done

* **Status**: ✅ Done, PR #189. This entry's commit changes docs only.
* **Files Changed**: `docs/tv/PLAN.md` (the task shortened, M20's row and status, the order, a row in Not Scheduled), `DEVICES.md` (§2, §8), `PLAYBACK_PARAMETERS.md` (§1) and this file.
* **The run**: 08:03 to 09:41 EST on `<physical-tv>`, through the guard (0 stops), then on `<phone-2>`. A is the cap alone (`d2b18cf92`), B both parts (`d49034e0f`). Two analysts worked from the raw log, apart from the runner and from each other; where they differ from the runner's report, their figures are the ones here.
* **Failures**: none from a speed pick, 重载视频 or a change of 画质, on either build, and none after 485 seeks. The one `NO_MEMORY` (4003) was 仍要尝试's on the 4K120 video, on B: made with 60, asked for the video's own 120, and on the failure screen 3.3 s in.
* **Decoders made with a rate** (B): 43, at 1x to 3x, and none failed at its start. So 重试 after such a failure never came up.
* **Dropped frames**, stretches of about 22 s from about the same place, 6 to 9 s after a new decoder was made by going to 设置 and back; one figure for each stretch:

  | | A | B |
  | :--- | :--- | :--- |
  | 杜比视界, 2x | 26.5 %, 29.6 % | 7.7 %, 6.9 % |
  | 1080P60 AVC, 2x | 17.4 %, 10.7 % | 2.4 %, 0.2 % |
  | 4K60 HDR10, 1.5x | 25.6 %, 47.1 %, 33.3 % | 43.9 %, 42.0 % |
  | 4K60 AVC, 1.5x | 30.0 %, 27.4 %, 26.3 % | 37.8 %, 12.8 % |
  | 4K60 HDR10, 2x | 92.5 % | 92.5 % |
  | 4K60 AVC, 2x | 81.0 % | 78.7 % |
  | 4K60 HDR10, 1.25x, the decoder kept | 0.8 % | 2.6 % |
  | 4K60 AVC, 1.25x, the decoder kept | 4.3 % | 2.1 % |

  * A always ran before B, and two stretches against two can't pass a test. Over all of 杜比视界's play at 2x, the first seconds and the play after jumps included, A dropped 29 % and B 18 %.
  * At 4K60 1.5x the stretches start at different places, and HDR10's share follows the place whatever the build. So no gain, and a small loss can't be ruled out.
  * In stretches of 12 s on B, 1080P60 at 3x dropped 52 to 78 %, and 4K60 HEVC at 2x 56 %.
  * At 1x on B, 4K60 AVC dropped 0 of 6717 frames in 110 s, and 32 in the 12 s before. `main` dropped 55 in the first 22 s of the same video that morning.
* **The page closed after a leave at 4K** (11 of 31): found in this run, very likely older than this change. It's in `PLAN.md`'s Not Scheduled, without a task ID or a place in the order: both are the user's.
* **`M20.17` seen again**: with 杜比全景声 passed through, a 2x left over from before went back to 1.0 at the open.
* **Not run**: a 4K video wider than 16:9 (none turned up), and the panel by eye. On `<phone-2>` the app's log was off, so what 3x asked for there isn't known, nor a new AVC decoder at 2x.
* **At the end**: B is the dev app on both devices, the user's settings were read back, and the TV is asleep.
* **Verification**: `privacy_check.sh` and `agents_sync.sh --check` exit 0. No Flutter or Kotlin tests, since only docs changed after the code's checks (the entry above).
* **Next**: `M20.17`; `M20.10` still waits for `<phone>`.

### [2026-12-24] Milestone M20 (Task `M20.17`): 倍速 With 杜比全景声 Holds, or Says Why It Can't

* **Status**: done, PR #190. On `<physical-tv>` the pick holds.
* **Files Changed**: `exo/TvExoAudio.kt`, `exo/TvExoRules.kt`, `exo/TvExoCodecProbe.kt`, `exo/TvExoNotes.kt` and `exo/TvExoEngine.kt`; `lib/tv/tv_exo_player.dart`; the new `TvExoSpeedSinkTest.kt`, `TvExoRulesTest.kt` and `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`, `ARCHITECTURE.md`, `PLAYBACK_PARAMETERS.md` (§1), `DEVICES.md` (§2) and this file. No upstream file.
* **The cause**, from Media3 1.11.1's classes and the log of `M20.12`'s run: Media3 puts the speed of a sound that isn't PCM back to 1x, and the app never heard of it. Media3's clock also kept the 1.5x of the video before, so the picture ran ahead of the sound, and at the next pick it waited for the sound to catch up. The waits worked out that way come to 7.6, 9.7 and 6.6 s; the log has 7.4, 9.5 and 6.5 s.
* **What changes**:
  * A pick of another speed holds with 杜比全景声: the sound is decoded while the speed isn't 1x, and 直通 comes back at 1x. A speed left over from the last video is treated the same.
  * Where nothing decodes the sound, or its decoder fails, the speed stays 1x, a message says why, and the HUD's 倍速 shows 1.0x. 长按倍速 ends too.
  * The clock goes with the sound at 1x while it isn't decoded.
* **Design notes**:
  * The switch is Media3's own change of format, asked for again with the same format. It needs no seek, no load and no new video decoder.
  * The speed is given to Media3's sink only once PCM is set up in it. Given at the pick, it would be undone with the next undecoded sample.
  * A seek between the pick and the switch makes Media3 forget the switch, so it is asked for again.
  * A decoder that fails while it's only there for the speed doesn't end the video, also when 1x was picked just before. If it failed with the output full, that sound is dropped (about 0.4 s) and the picture skips as far: Media3's sink waits for the rest of a buffer that went with the decoder, and takes no other until it's flushed. That kind of sound goes out undecoded, and other speeds are refused, until the player is made again.
  * The message names 192K instead of changing 音质 by itself: 音质 is the user's pick, and a change of it loads the video again.
* **After the review of PR #190** (the same day). Each was seen in `TvExoSpeedSinkTest` before it was fixed:
  * Two picks in the last second or so (2x, 1x, 2x) left the video without an end, so the next episode didn't start. Once the sound has been read to its end, it now stays on the path it's on.
  * A decoder that failed just after a pick back to 1x ended the video with an error.
  * Found on the way: a decoder that failed once it had played, with the output full, ended the video too, at any speed.
  * The test of a pick just before the end now starts each of its runs at 0. Only the first one did, so the others made their pick once the video was over.
  * The docs said 播放信息 shows the speed; only the HUD's 倍速 does.
* **The device check** (2026-12-24, 11:32 to 12:15 EST, `<physical-tv>` and `<phone-2>`, build `bc05e7f72`; one pass each, and no analyst derived the figures again). The task in `PLAN.md` has it in full:
  * 1.5x measured at 1.500x over 15.2 s, with no refusal and no still picture for seconds. The speed also held when left over at an open, after a seek, with Select held for 3x, and across 音质 changes and 听视频.
  * While the speed isn't 1x the sound on `<physical-tv>` is stereo: `c2.mtk.ac3.decoder` gives 2 channels at most. `PLAN.md` had said surround sound, and is corrected.
  * A change costs 0.46 to 0.63 s of silence to PCM and at most 0.96 to 1.20 s back to 直通; the picture stops for 0.27 to 0.37 s.
  * After 听视频 off at 1.5x there was no picture for 4.0 s, once; nothing in the log ties it to this change.
  * **Not run on a device**: 2x, 1x, 2x from the list just before the end (three Select holds in the last 2.9 s ran instead, and the video ended normally); the refusal with its message (`<phone-2>` isn't offered 杜比全景声); clicks and lip sync, which need an ear at the TV.
  * **Found on the way**: 相关视频 can turn into a grey box after Back, in the build before too. It has a row in Not Scheduled.
* **Verification**: 223 of 223 Kotlin tests, 16 of them new. `TvExoSpeedSinkTest` runs Media3's own audio renderer and sink over an output and a decoder made for the test. One of its tests has Media3 alone, and shows the clock running away and the still picture. Parts of the fix were taken out in turn, and a test failed for each. `flutter analyze` on `lib` and `test`, 0 errors, 0 warnings, 65 infos; 643 of 643 Dart tests. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Next**: `M27.9`; `M20.10` still waits for `<phone>`.

### [2026-12-24] Milestones M20 and M27 (Tasks `M20.18`, `M20.19`, `M27.19`): Added After the User's Answers

* **Status**: planned. Docs only, no device. The user answered in the afternoon (about 15:03 to 15:20 EST).
* **Files Changed**: `docs/tv/PLAN.md` and this file.
* **`M20.18`**, first in the order ("Fix it next"): on the TV, leaving a 4K video can close its page. It was a row in Not Scheduled.
* **`M20.19`**, right after it and before `M27.9`: a shorter sound gap when 杜比全景声 直通 and 倍速 change places. The user picked faster switching over sound that stays decoded after a return to 1x. The gap back to 直通 is nearer 0.4 to 0.6 s than the 0.96 to 1.20 s of `M20.17`'s entry above, which is an upper bound.
* **`M27.19`**, at the end of group 3 ("Plan these"): 相关视频 can turn into a grey box after Back. It was a row in Not Scheduled. Its place in the group is a proposal, the user's to move.
* **`M20.12`**: the user accepts the dropped frames. The speed itself is real at 4K: 1.25, 1.50 and 2.00 measured at 1.25x, 1.5x and 2x. 3x was 2.8 to 2.9 over its first 8 to 10 s, with the switch in it, and 3.00 once settled at 1080p.
* **Verification**: `privacy_check.sh` and `agents_sync.sh --check` exit 0.
* **Next**: `M20.18`.

### [2026-12-24] Milestone M20 (Task `M20.10`): A Paused Video Comes Back to Its Picture — Done

* **Status**: done, PR #185. Checked on `<physical-tv>`, `<phone-2>` and `<phone>`.
* **Files Changed**: `exo/TvExoEngine.kt`, `exo/TvExoRules.kt`, `exo/TvExoSurfaceState.kt`, `exo/TvExoLoadControl.kt` and `exo/TvExoPlayer.kt`; `lib/tv/tv_exo_player.dart` and `tv_exo_test_page.dart`; one line and its import in upstream's `lib/plugin/pl_player/view/view.dart`; the new `TvExoPausedPictureTest.kt`, `TvExoSurfaceStateTest.kt`, `TvExoRulesTest.kt` and `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md` (the task shortened), `ARCHITECTURE.md` (§1.2) and this file.
* **What changes**: pause a video, go to another app and come back, any number of times. The position is exact, the picture is a few frames at most from the one it was paused on, and at Play the picture and the sound go on at once. (*Corrected 2026-12-25*: this said "within one frame", which doesn't hold at 60 fps on the TV and `<phone-2>`.) Before, each return showed a later picture, 5 s further each time on `<phone>`.
* **Design notes**:
  * Media3 drops a seek to the millisecond the player is at, so a paused video steps 1 ms on and back. Dart hears of one state, not of the step.
  * The seeks come before the surface, or the decoder could draw on from where it had read to.
  * With 后台播放 off the app pauses the video itself as it goes. Only the app knows which pause that is, so it tells the player. Otherwise the TV would load all it has buffered again (found in the review, seen in two logged returns).
* **The checks on the TV and `<phone-2>`** (02:44 to 03:24 EST, `589c4d148`; two analysts, one on the TV's log and one on the pictures):
  * `<physical-tv>`: 16 of 16 paused returns kept the position. At 30 fps the picture came back one frame earlier and stayed there, 10 returns alike; at 60 fps it was the same one. Its picture takes 1.0 to 1.9 s, since the TV loads again from the last keyframe. After Play the picture moved at 0.20 and 0.12 s, the sound at 0.215 and 0.25 s.
  * `<physical-tv>`, playing: 11 of 11 returns with no seek and nothing loaded again, three of them with the app's play after the new surface.
  * `<phone-2>`: 19 of 19 paused returns kept the position. The first showed the frame after the paused one, every later one the frame before it. Five returns while playing had their first frame 0.08 to 0.09 s after the launch.
  * One correction by the analysts: the first single return on the TV was one frame off too, so "the same picture every time" would be wrong.
* **The check on `<phone>`** (15:41 to 15:42 EST, the same code; the user did it, the coordinator read the log): 6 of 6 returns with the position at 10,601 ms and the same picture, 94 to 104 ms after the surface was back. After Play the picture moved at 0.13 s, the sound at 0.23 s. No frame dropped, no error. The user, told that one frame off is expected: "Yes, it's fine".
* **Not run**: above 1080p; the bottom-bar swipe on `<phone-2>` with the fix; fullscreen and a return while playing on `<phone>`.
* **Found on the way**: a live room after Home came back about 15 s behind the live edge, once. It's in `M27.6`.
* **Verification**: `main` is merged in, without conflicts. `privacy_check.sh` and `agents_sync.sh --check` exit 0. The tests and analyze of the merged code are CI's.
* **Next**: `M20.18`'s device check.

### [2026-12-24] Milestone M20 (Task `M20.18`): Leaving a 4K Video No Longer Closes Its Page — Done

* **Status**: done, PR #192. Checked on `<physical-tv>` and `<phone-2>`.
* **Files Changed**: `AndroidManifest.xml` (upstream's, one attribute); the new `exo/TvExoHeapLog.kt` and `TvExoHeapLogTest.kt`; `exo/TvExoRules.kt`, `exo/TvExoPlayer.kt`, `exo/TvExoEngine.kt`, `exo/TvExoNotes.kt`; `lib/tv/tv_exo_settings.dart`, `test/tv_exo_hooks_test.dart`; `docs/tv/PLAN.md` (the task shortened), `ARCHITECTURE.md` (§1, §1.2, the settings, the tests), `PLAYBACK_PARAMETERS.md` (§1), `DEVICES.md` (§2, §4) and this file.
* **What changes**: leave a 4K video on the TV for 设置 or the home screen and come back: the video is there, where it was. Before, 11 of 31 returns in one run landed on the app's home page instead.
* **How**: Android closes an app's stopped pages when over 3/4 of its Java heap is in use. The app now asks for the large heap, 512 MB on `<physical-tv>` in place of 192, so that is 384 MB in place of 144. The player isn't touched: the 100 MB buffer stays, and a return while playing goes on from it.
* **Design notes**:
  * Giving memory back at the leave wouldn't have been enough: most of what is in use is the buffer that a return plays from, and Media3 can't let go of a part of it.
  * The buffer's defaults now follow the heap an app gets without asking (`getMemoryClass`), so they are what they were on every device.
* **The check on `<physical-tv>`** (15:45 to 16:29 EST, all at 4K and 1x; an analyst derived the figures again from the raw log, and where the two differ, the analyst's are here):
  * 35 of 35 leaves kept the page and the position, in one process: 20 in a row, 10 more, and 5 in 杜比视界. 28 went to 设置, 7 Home.
  * **The 20 in a row decide nothing by themselves.** The run's seek landed at 7:51, not 3:00, and the heap stayed at 82 to 129 MB, where 1 of 19 closed before. The 10 were added for that reason, with `M20.12`'s own steps. They and 杜比视界 have 14 leaves at 136 MB or more (177 at most), and none closed the page, against 10 of 12 before (p = 0.00001).
  * 33 returns while playing came back 25 to 335 ms further on and loaded nothing again. The 2 paused ones kept the position and loaded again from the last keyframe; their picture took 1.9 and 3.3 s, `M20.10`'s first figures at 4K on the TV.
  * Addresses: 2,546 MB at most of 4,096. The longest GC pause was 90 ms, against 72 in `M20.12`'s run. 4K60 at 1x for 369 s: 1 picture dropped, 22,079 shown.
* **The check on `<phone-2>`** (16:32 to 16:46 EST, 4K60; one reader): 7 of 7 Home returns while playing and a paused one kept the page and the position, with nothing loaded again. 6 of about 10,240 pictures dropped. Its heap was never full enough for the old fault (181 MB, with the old check at 192), so this shows no harm there, not a cure.
* **What the analyst corrected** in the run's report: both paused returns did load again; 10 of 33 returns while playing had their picture after more than 3 s, up to 5.33, not 8 up to 4.9; and one of those had just missed a keyframe, so it isn't only the wait for the next one. The late picture is older than this change.
* **Not run**: `main` the same day, as a control; `main`'s addresses; five changes of 画质; 10 minutes away; and about 4 of the 10 minutes at 1x.
* **`v2.2.1-fork.6617`** (`8042eaf8f`, three APKs) was published on 2026-12-24 at 16:27 EST. It is the first release with `M20.10`, `M20.11`, `M20.12` and `M20.17`. `M20.18` isn't in it.
* **At the end**: this build is the dev app on both devices, the user's settings were read back, and the TV is asleep.
* **Verification**: `main` is merged in, `M20.10` with it; the merged code is the code that was checked on the devices. 244 of 244 Kotlin tests, 4 of them new; 646 of 646 Dart tests; `flutter analyze` on `lib` and `test`, 0 errors, 0 warnings, 66 infos. Without the attribute, and with the defaults following the large heap, a test fails for each. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Next**: `M20.19`, then `M27.9`.

### [2026-12-24] Milestone M20 (Task `M20.14`): Four of the TV HUD's Things on the Phone's Player — Done, One Pick Left

* **Status**: picks 1, 3, 4 and 5 are done, PR #193. Checked on `<phone-2>`. The task stays open only for pick 2, the live room's real size and frame rate on 画质, which waits for `M27.10`.
* **Files Changed**: the new `lib/tv/tv_touch_player.dart` and `test/tv_touch_player_test.dart`; `lib/tv/tv_exo_touch.dart`, `tv_exo_picks.dart`, `tv_exo_settings.dart`, `tv_exo_hud_text.dart`, `tv_hud_exo.dart` and `tv_player_hud.dart`; hooks in upstream's `lib/pages/video/widgets/header_control.dart`, `lib/pages/live_room/widgets/header_control.dart` and `lib/pages/video/introduction/local/controller.dart` (both new to the list) and `lib/plugin/pl_player/view/view.dart`; `test/tv_exo_hooks_test.dart`; `docs/tv/PLAN.md` (the task shortened), `ARCHITECTURE.md` (§1, §1.2, the phone's part of the ExoPlayer section) and this file.
* **What changes on a phone**:
  * 更多设置 has 音量均衡 while a video plays on ExoPlayer, with the TV's five options, applied at once.
  * In fullscreen the title is the video's name with the part, or the 番剧's with the episode.
  * 更多设置 says `已在稍后再看` for a video that's already added.
  * Under ExoPlayer, 播放器音量 is gone from a live room's ⋮, and stays under mpv. 超分辨率 is hidden in a 番剧's bottom bar the same way, but nothing changes there today: it's missing under mpv too (below).
* **Design notes**:
  * The HUD's 音量均衡 is shared, not copied: its rows, its words and what a pick does moved out of `tv_hud_exo.dart`, and the HUD's title into `TvTouchPlayer.fullTitle`. The TV shows what it did, by its own tests, none of them changed.
  * 音量均衡's list is a sheet like 选择画质's, not 设置's dialog: that one doesn't show 自定义's filter, and a tap on the row that's already picked does nothing there, so a filter couldn't be changed.
  * The TV's 完整设置 opens the same 更多设置. Each new row asks for a phone, so the TV's stays as it was.
  * An episode outside a 番剧's own list, such as a PV, has no name in the HUD's title, only the show's. The phone takes upstream's name for it, so nothing is lost there. The TV's title is left alone.
  * 自定义's text box had too little room above a keyboard with the phone held sideways: a test found its content 78 px too tall. It scrolls on a phone now.
* **Found in review, and fixed the same day**: a downloaded video read `已在稍后再看` because of the one played before it, and a tap asked Bilibili to take the wrong video out. Upstream's `LocalIntroController.playIndex` changes the video in place and never reset `hasLater`, as its two online controllers do, and its list is every finished download, not one video's parts. The wrong request is upstream's older bug, on the TV's 完整设置 too; the wrong words were new here. One line there now resets it when the `aid` changes, on every device, so parts of the same video keep it.
* **The check on `<phone-2>`** (17:06 to 17:43 EST, build `f65f106fa`, which has `main` merged in; one pass of each of the eight cases, one reader). `PLAN.md` has it case by case:
  * **音量均衡**: on a video at −19.4 LUFS, 播放信息 read `调整 +5.4 dB`, `调整 -4.6 dB` and `关闭` after the three picks. 274.9 s of video took 275.0 s of clock over them, in one stretch, with 0 pictures dropped. A video with no loudness data said so, in the toast and in 播放信息. 自定义's 取消 and 确定 can be reached sideways with the keyboard up. A pick made while paused left the video paused.
  * **The titles** were right with four parts, with one, and on a 番剧, after 下一集 too. Under mpv they read the same with four parts and on the 番剧.
  * **稍后再看** read right on a video opened from the list and on one that wasn't. The row wasn't tapped.
  * **The live room's ⋮** has no 播放器音量 under ExoPlayer, and has it under mpv, where 更多设置 has no 音量均衡.
* **The one miss**: under mpv a 番剧's bar has no 超分辨率 either, so the 番剧 half of pick 5 has no effect the user can see today.
  * The button needs the page's `pgcType` (`isAnim`), and nothing in the app passes one. `PageUtils.toVideoPage` takes it, and none of the 36 calls to it gives it. `PageUtils.viewPgc`, which opens a 番剧 to play online, has it as `response.type`. Upstream's `628290b5c` (2026-10-28, `feat: pgc section`) dropped the line that passed it.
  * It's the same in `main`'s code, which wasn't run. It's upstream's own gap: not fixed here, and not reported to upstream, which needs the user. The hook is harmless, and stays for the day upstream passes it.
* **Not tried**: adding or removing in 稍后再看 on the user's account; downloaded videos, since the phone has none, so the fix found in review has run only in tests; 动态压缩; 下一集 to a different video, only to another part or episode; and `<phone>`.
* **Seen on the way**:
  * With a long video name, the part's name stays off screen for the 3 s that the controls show.
  * 自定义 held sideways: the phone's floating keyboard covers the left half of the text box. In fullscreen, the second line of the list's last option is cut at the edge until the list is scrolled.
  * 线程撕裂者's local server timed out twice in the first case, and the video played on.
* **Slips in the run**: a live room played above 1080p for 19 s before it was left, since 直播默认画质 was at 蓝光 (超清 after that); and a tap opened a danmaku's 点赞 popup, where nothing was pressed.
* **At the end**: the user's settings were put back and read back, nothing of the account changed, and this build is the dev app on `<phone-2>`. The TV wasn't used.
* **Verification**: before `main` was merged in, 659 of 659 Dart tests, 13 of them new: they open upstream's own header and 更多设置 over fakes of the page. The one for downloads runs upstream's own `LocalIntroController` and reads the requests it sends; it failed before the fix, and fails too when every change of part resets the state. With each hook taken out in turn, and each check for the TV, a test failed. The two of pick 5 are read in the source, since the tests' computer isn't a phone to the app. 240 of 240 Kotlin tests, unchanged. `flutter analyze` on `lib` and `test`, 0 errors, 0 warnings, 66 infos. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0. **TV analyze and tests** passed on the merged code that was checked on the phone (`f65f106fa`); only docs changed after it.
* **Next**: `M20.19`, then `M27.9`. Pick 2 comes after `M27.10`.

### [2026-12-24] Milestone M20 (Task `M20.19`): A Shorter Silence When a 倍速 Pick Ends 直通 — Done

* **Status**: done, PR #194. Checked on `<physical-tv>`.
* **Files Changed**: the new `exo/TvExoOutputs.kt`; `exo/TvExoAudio.kt`, `exo/TvExoRules.kt`, `exo/TvExoEngine.kt` and `exo/TvExoNotes.kt`; `TvExoSpeedSinkTest.kt`; `docs/tv/PLAN.md`, `ARCHITECTURE.md`, `PLAYBACK_PARAMETERS.md` (§1), `DEVICES.md` (what the TV does with 杜比全景声) and this file. No upstream file.
* **Where the silence went**, from 9 switches in the log of `M20.17`'s run:
  * **To PCM**: 0.50 s at 1.5x, 0.59 at 2x, 0.73 at 3x. Of that 0.18 to 0.46 s is the app's: Android plays a new output only once its 0.5 s buffer is full, and the TV decodes 2.9 s of sound a second. About 0.25 s is the TV's own start.
  * **To 直通**: 0.35 to 0.54 s, all but 0.03 s of it the TV's.
  * What the TV does past its audio driver can't be read from a log.
* **What changes**: on the TV, picking 1.5x or 2x with 杜比全景声 is silent for about 0.2 s less. 3x, and the way back to 1x, are as before.
* **Design notes**:
  * The new output plays once it holds 0.1 s (`AudioTrack.setStartThresholdInFrames`, Android 12). The buffer is as big as before, so it still guards against a stutter once it has filled up.
  * Not above 2x: there the decoder is about as fast as the sound plays, so what the output holds at the start is all it ever has.
  * The level is asked for as each buffer goes to the sink, not at the pick, since the output is made later and the speed can change in between.
  * Only for the first output after 直通. A seek or an open at another speed fills up first, as before.
  * A seek within about 0.5 s of the pick, or at any time while paused, comes before the new output is made. The first version started the output after such a seek early too (found in the pull request's review). It did no harm up to 2x, but a seek is no move, and the sound before it is already cut off. The sink now goes by what went out last, and a seek or the end of an open clears that.
  * Media3 takes an output provider of the app's own for this. It's the one Media3 makes for itself, in a thin wrapper. In a release build the outputs aren't wrapped.
* **A dev build logs** each part under `m2019`. The last line's two figures (`heard …ms ago, silent for …ms`) added up are the silence.
* **The check on `<physical-tv>`** (17:46 to 18:20 EST, build `c6ba72d9a`, `BV1NGZtBwELa` unless said; one run, its log read twice, the second time independently):
  * **To PCM**, from the old sound's end to the app's playout line, the one end point both runs' logs have: 0.38 s at 1.5x (0.34 to 0.44, 7 switches) against 0.57 (2), and 0.42 s at 2x (0.34 to 0.44, 7) against 0.67 (1). All 14 are shorter than all 3 before, but three switches from one run are a thin "before". By the `m2019` lines, 0.30 s (0.27 to 0.36) and 0.34 s (0.26 to 0.37): 1.5x is what was expected (0.31), 2x a little over (0.29). The spread is Android's own play call, 17 to 28 ms or 59 to 68.
  * **The TV's own mute** at a PCM start is no longer than before, and ends before the new sound is heard, by 0.015 to 0.086 s. So the gain is real by the TV's own lines. If more of the delay comes after the mute than they say, up to about 0.06 s of the first sound could be muted at worst, and the gain would still be 0.13 s or more.
  * **After the early start**: 0 `audioUnderrun` in all 14, and the speed holds: 1.499x and 2.000x at 1080p; at 4K (AVC, 30 fps, through the guard) 1.500x over 104 s and 2.000x over 72 s and 35 s.
  * **3x held for 2.5 s**, 3 times: 0.82 to 0.88 s against 0.81 (1), the output full first, 0 underruns.
  * **Back to 直通**, 21 of 21: 0.36 s from the new output being asked for to the playout line, against 0.38. The TV mutes its eARC output until 0.42 to 0.48 s after that, before and after the change: its own.
  * **A seek**, while paused or 150 ms after the pick: the output fills up first, and the speed is right. **An open with 1.5x left over**: PCM from the start, 1.504x. **192K** (`BV1kMxM6FECM`) and **a live room**: no `m2019` line, no error.
* **3x held for 6 s stutters with 杜比全景声**: 57 underruns, the first 2.5 s after the sound began. The TV decodes about 2.9 s of this sound a second, so 3x can't be kept up. The change doesn't touch 3x, but no build without it was held that long, so there is no comparison. A known limit, no task.
* **Not tried**: an ear at the TV (a click, a clipped first word, lips and sound together), left to the user; a long 3x hold without the change; HDR and 杜比视界 at 4K.
* **Seen on the way**: 4K at 2x dropped 99 frames in the 13 s after a seek back, and 40 in the next 35 s. That start isn't the early one, and `M20.17`'s run had no 4K, so there is nothing to compare it with.
* **At the end**: 无痕模式 read on before the first video and at the end, the settings changed for the run were put back and read back, and the TV was put to sleep. This build is the dev app on it.
* **Verification**: before `main` was merged in, 246 of 246 Kotlin tests, 6 of them new. Two of four whole runs on the Mac had one failure each, in two of `TvRipperProxyTest`'s tests that go by the real clock (`aVideoIsFilledAtThePlayersPaceOnceItHoldsEnough`, `warmUpTimesOutHangingMirrorsAndExcludesThemAtStart`); this task doesn't touch the ripper. The new ones run Media3's own renderer and sink over an output that starts when it's full enough and a decoder at the TV's pace: at most 0.05 s of silence at 1.5x and 2x with no gap after it, against more than 0.3 s at 3x (the TV's own 0.25 s comes on top). The rule was taken out, used at every speed, and never cleared, in turn, and a test failed for each. The test of a seek 0 to 0.3 s after a pick, playing and paused, fails on the first version. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos; 646 of 646 Dart tests. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **After the check** only docs changed here, and `main` was merged in with `M20.14` (PR #193), whose code is the phone's and the HUD's Dart. The merged code wasn't run on the TV, and its tests are CI's to run: 659 Dart and 250 Kotlin.
* **Next**: `M27.9`.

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

### [2026-12-24] The Last 10% of the 5-Hour Limit

* **Asked** (the user, 2026-12-24, 20:09 EST): "the 90% limit is meant for you to have enough usage to wrap up existing tasks, hence the "start nothing new". You can estimate if 10% is enough and start tasks." Then: "Also leave a note for other agents like Antigravity for follow this usage rule".
* **What changes**: past 90% of the 5-hour limit the coordinator, in every harness, may start a task when it and the running work, with the check, docs and merge, fit in what's left before the reset. Otherwise, or when it can't tell, it waits. Both limits, and the full handoff at them, stay. At 95% of the weekly limit it still starts nothing new: the words were about the 5-hour limit.
* **Files Changed**: `AGENTS.md` ("Checkpoint / Switch Provider"), which Antigravity and Codex read too; `.agents/agents/coordinator/agent.md` and its copy in `.claude/agents/`; this file.
* **Verification**: `agents_sync.sh --check` and `privacy_check.sh` exit 0. Docs only, no device.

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

### [2026-12-25] Milestone M20 (Task `M20.15`): 截图 in ExoPlayer — in Code

* **Status**: 🔄 In progress (`claude/tv-m20-15-screenshot`, on top of PRs #197 to #199, which land first). No device was used before the check on `<phone-2>` below.
* **Files Changed**: the new `exo/TvExoShot.kt` and `lib/tv/tv_exo_shot.dart`; `exo/TvExoEngine.kt` (`shown`), `exo/TvExoPlayer.kt` (one line on the channel), `lib/tv/tv_exo_player.dart` (`screenshot`), `lib/tv/tv_exo_settings.dart`; `lib/plugin/pl_player/controller.dart` (upstream's: `M20.7`'s two lines are gone); the new `TvExoShotTest.kt` and `test/tv_exo_shot_test.dart`, with `TvExoDecoderRateTest.kt`, `test/tv_exo_player_test.dart` and `test/tv_exo_hooks_test.dart`; the READMEs' line on what ExoPlayer can't do; `docs/tv/PLAN.md` (`M20.15`), `ARCHITECTURE.md`, both `docs/tv/README` files and this file.
* **What changes for the user**, on a phone or tablet under ExoPlayer:
  * A tap on 截图 shows the video's picture and saves it, as under mpv, in a normal video and in a live room. So does 视频截图 in the comment box, which did nothing.
  * In HDR 真彩, HDR Vivid and 杜比视界 the tap says the colors wouldn't be right, and that 1080P or another SDR 画质 can be captured. It named the long press before; that works as it did.
  * With no picture to take it says which: 画面还没出来, 听视频时没有画面, 正在刷新链接, 播放已停止, 截图超时 and so on. The next tap works.
  * 播放器内核 no longer names 截图 as mpv's.
* **Design notes**:
  * **`PixelCopy` reads the decoder's frame, not the screen** (Android's own source: the buffer last queued in the surface). So the pinch zoom, 画面比例 and the small player don't matter, and danmaku, subtitles and the controls can't be in it. The bitmap has the size Media3 gives for the last frame drawn, the rotation in it, and the pixel ratio stretches one side as mpv's screenshot does.
  * **HDR counts in the stream being read or in the last frame drawn**: for a moment after a 画质 change they differ.
  * **The PNG goes through a file, not over the channel.** Flutter's codec copies the bytes more than once in the Java heap. An 8K picture may be 40 to 70 MB as a PNG (an estimate), and the heap is 256 MB. The bitmap itself is outside the Java heap, and it's freed before Dart reads the file.
  * **One at a time.** Android can't be told to drop a copy, so after 3 s the user gets 截图超时, and the bitmap is freed when the copy does end. A shot meanwhile is refused.
  * **Upstream's file has no hook now.** Its own 截图失败 comes right after ours would, so the toast waits for the next frame and has the last word. The wait is needed anyway: a toast that takes the place of one not yet drawn is lost (`flutter_smart_dialog`'s `onlyRefresh`), and an answer can come before 截图中 is drawn.
* **What only a device can tell** (cases are written for `<phone-2>`, then `<phone>`): HDR's colors; whether dark tones of a normal video match mpv's; how long a 4K and an 8K picture take; whether a copy drops frames.
* **Each test fails without its code**: 21 parts of the Kotlin and 14 of the Dart were taken out one at a time, and a test failed for each.
* **An independent reading** (2026-12-25) found one thing, and it isn't so; no code changed for it:
  * **The finding**: on the TV, a keyboard's S key in fullscreen shows 截图中 and then nothing, where `M20.7` said at once why there's no picture.
  * **Why it isn't so**: S asks for 截图 only in upstream's own key handler, and on the TV `PlayerFocus` puts the HUD there instead (since 2026-10-21). The HUD doesn't take S. So the key did nothing on the TV before this task, and does nothing now.
  * **Run, not only read**, in a widget test through the real `PlayerFocus`, not kept: on a phone S asks the bridge for the picture, once, and shows its answer. On the TV, with the HUD hidden and shown, no toast comes and the bridge isn't asked. The reader had called `takeScreenshot` itself, which shows a lone 截图中 on the TV, but no key gets there.
  * **What does get there on the TV** is upstream's touch button. By the code it needs a mouse or a touchscreen, and 全屏显示截图按钮 on, which the TV starts with off and doesn't list: an imported backup could turn it on. A click there would show the lone 截图中. Left as it is.
* **Verification**: 792 of 792 Dart tests, 9 of them new, and `M20.7`'s one gone; 275 of 275 Kotlin tests, 14 of them new. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0. All of it was run again after the reading, with the same counts.
* **The check on `<phone-2>`** (2026-12-25, Android 16) found one fault, fixed in code the same day:
  * **The fault**: a normal video's 截图 was too light in its dark tones, against mpv's file of the same frame. The channel means were 6 to 14 of 255 higher at 4 of 4 places. The darkest tenth was 9 and 14 higher at the two places where it isn't pure black. The whites were equal.
  * **Why**: `PixelCopy` converts from the video's BT.709 curve into the bitmap's color space, which was sRGB. Players and the screen show the video's numbers as they are.
  * **The fix**: the bitmap is in BT.709's color space, so the numbers stay, and it's marked sRGB before the PNG is written, which changes the label only. A copy made that way had mpv's numbers at 3 of 3 places: the mean within 0.02 of 255, the darkest tenth equal. Before Android 10 a bitmap can't be marked anew, so it stays as it was there.
  * **Cases 2 to 8 passed.** No danmaku, subtitles or controls are in the file, and vertical and 4:3 videos come out right. Five shots at 4K60 while playing dropped 1 frame under AVC and 2 under AV1, against 0 and 1 without. The copy took 21 to 60 ms and the PNG 0.6 to 2.2 s.
  * **HDR 真彩 keeps its message**: the copy is too dark, by 45 to 68%.
  * **Tests**: no new one. The JVM tests have no real `Bitmap` or `ColorSpace`, so only a device shows the colors. The exo Kotlin tests pass, 159 of 159, and `test/tv_exo_shot_test.dart`, 9 of 9.
* **Next**: a second check of the dark tones on `<phone-2>`, with the fix in the app; then `<phone>` for 杜比视界.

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

### [2026-12-25] Milestone M28 Added: Five New Looks for the TV Player's HUD

* **Status**: ⏳ Planned, nothing built.
* **Files Changed**: `docs/tv/HUD_STYLES.md` (new), `docs/tv/PLAN.md`, `docs/tv/INDEX.md`, `AGENTS.md` (the list of live docs) and this file. No app code.
* **Asked**: the user picked five of ten drawn styles (影院, 时间轴, 小岛, 底座, 贴纸): "Plan all five, put into a new milestone. As you suggested, start with A and the switching first. Probably need another setting in 应用主题 for HUD's color: use style's default, use theme color, choose from the list".
* **In the plan**: `M28.1` to `M28.9`. The row in Not Scheduled went. `M27.4`'s second item (the rebuild on each seek step) and `M27.15`'s second item (the HUD's widgets in a file of their own) are in `M28.1`.
* **Checked against the code** at `6576bcd7c`: what the design said about today's HUD. `HUD_STYLES.md` has the corrected text. Three of them change the work: upstream's thin bar is drawn under the open HUD too (a TV screenshot shows it), so it would show with three of the styles; a video's `⋮` can have 28 entries, not 22; and the ring's place has to stay known when the ring isn't drawn. The last two are from reading the code.
* **Verification**: docs only. The contrast figure was worked out again with the app's own colour code. `privacy_check.sh`, `git diff --check` and `agents_sync.sh --check` pass.
* **Next**: the user says when building starts (asked 2026-12-25). Then `M28.1` to `M28.3`, and a stop for their look at A.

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

### [2026-12-25] The User's Decisions: 截图 in HDR, 动态截图 in MP4, and When `M28` Starts

* **Status**: written into `PLAN.md`; no code.
* **截图 in HDR 真彩 and 杜比视界**: "It likely needs tone mapping, or use a format that supports brightness info, like jpg with Ultra HDR, or jxr or some others." It's the new `M20.20`, right after `M20.15`. A copy into a PQ bitmap has the frame's real light, at 3 of 3 places of one HDR 真彩 video on `<phone-2>`; Android's own conversion to sRGB is 45 to 68% too dark. So the plan is our own tone mapping and an Ultra HDR JPEG. 杜比视界 hasn't been tried.
* **动态截图 in MP4** (`M20.16`): "Do the re-encode way for now". The exploration's findings are in its section. Cutting the stream can't start where the user picks, only at a keyframe up to 5 s before. Hiding those seconds failed in Google Photos on `<phone-2>`: the hidden part showed at both openings.
* **The HUD's new looks** (`M28`): "Start after.", so after 截图 (`M20.15`, `M20.20`) and 动态截图 (`M20.16`).
* **`M27.5`**: "Merge". **`M27.21` and `M27.22`**: "Merge it, and leave a task in not-scheduled to investigate the sound later". Both are in the entry above.
* **Files Changed**: `docs/tv/PLAN.md` and this file. `HUD_STYLES.md` doesn't say when `M28` starts, so it stays as it is.
* **Next**: `M20.15`.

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

### [2026-12-26] Milestone M28 (Task `M28.1`): What the HUD Does, Apart From How It Looks — In Code

* **Status**: 🔄 In code, on `claude/tv-m28-1-hud-split`. No device was used: the `<physical-tv>` check (`M18.1`'s `F4` before and after, plus a look at every panel) is still to come.
* **Files Changed**: `lib/tv/tv_player_hud.dart`, `lib/tv/tv_hud_actions.dart`, `lib/tv/tv_hud_exo.dart`, `lib/tv/tv_hud_menu.dart`, `lib/tv/tv_hud_style.dart` (new), `lib/tv/tv_hud_style_classic.dart` (new), `lib/tv/tv_hud_widgets.dart` (new), `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md` and this file.
* **The split**:
  * `tv_hud_style.dart` defines `TvHudStyle`, `TvHudColors`, `TvHudButtonLook`, `TvHudBarLook`, `TvHudOverlayData`, `TvHudSeekState`, `TvHudArrangement` (`allAtBottom`, `splitTopBottom`) and `TvHudMenuForm` (`fiveColumns`, `rightList`).
  * `tv_hud_style_classic.dart` holds today's look verbatim as `经典` (`TvHudStyle.classic`), with the pill helpers (`_pillDecoration`, `_pillPadding`, `_pillLabel`).
  * `tv_hud_widgets.dart` holds the standalone HUD widgets moved out after `_TvPlayerHudState` (completing `M27.15`'s second item): `_TvDmChart`, `_TvSegmentMarks`, `_TvChapterMarks`, `_TvTimeBar`, `_TvFocusLabelHost`, `_TvFocusLabelLayout`, `_TvHudPillButton`, `_TvTripleLikePill`, `_TvDialogOptionItem` and `_TvOptionListDialog`.
  * `tv_hud_menu.dart` delegates panel, option header, editor panel, editor item and reset dialog rendering to `TvHudStyle`, while keeping all focus, carry/move and reset behavior.
  * `TvHudAction` gains `name`, `value` and `labelFormat` (`TvHudLabelFormat.nameOnly`, `colon`, `parens`), with `label` computed identically so every existing string and test key stays unchanged.
  * `_TvPlayerHudState` holds virtual seek preview updates in a `ValueNotifier<TvHudSeekState?>` (`_seekState`) instead of calling `setState` in `_seekRelative` and its 1400 ms timeout (completing `M27.4`'s second item). `_TvTimeBar` and the seek display listen to `_seekState` independently; the title, buttons, episode count, danmaku chart, segment marks and chapter marks are not rebuilt on seek steps.
* **Verification**: 159 of 159 existing `test/tv_player_hud_test.dart` tests passed unchanged, plus 2 new `M28.1` tests (label formatting and seek-step rebuild isolation: 18 HUD widgets stay `identical` while the bar container and seek display rebuild). Full CI suite: 787 of 787 Dart tests passed; `flutter analyze --no-pub --no-fatal-infos lib test` reported 0 errors, 0 warnings, 66 infos (0 issues in `lib/tv`). `tv_patch.sh status` 39 of 39 applied; `agents_sync.sh --check` and `privacy_check.sh` pass. Kotlin tests not run (no Kotlin/Gradle changes).
* **Next**: `<physical-tv>` check (`F4` before and after, plus every panel: HUD, `⋮` menu, choice lists, 播放信息, 编辑按钮, reset dialog, live room), then `M28.2` (A 影院).

### [2026-12-26] Milestone M28 (Task `M28.1`): The Device Check — Done

* **Status**: ✅ Done 2026-12-26, on `claude/tv-m28-1-hud-split` (PR #207). Used: `<physical-tv>` (1080p panel + paired `F4` ABBA runs, and guarded 4K DV seek). Not in a release yet.
* **Files Changed**: docs only: `docs/tv/PLAN.md` and this file. What the code changes is in the "In Code" entry above.
* **Panels (`P.apk`, `7a5fcc028`)**: 9/9 screenshots crisp, zero overflow, matching `经典` (`panel-hud`, `panel-seek`, `panel-menu`, `panel-choice`, `panel-info`, `panel-edit`, `panel-reset`, `panel-live-split`, `panel-live`). In `panel-live-split`, the top-left quick strip overlaps the upstream live header — verified identical on `origin/main` (`71ad15816`, pre-existing, not caused by `M28.1`).
* **Paired `F4` ABBA (`fm-1r/bm-1r/bm-2r/fm-2r`, 1080p `BV1NGZtBwELa`, heavy danmaku ON, HUD open, `logging.patch`; both independent analysts agree PASS)**:
  * Wall-clock span FPS: `Fm` **59.31** vs `Bm` **59.40** (Δ `−0.09 fps`; per-window median `58.43` vs `58.38`, gate `≥ −2.0`).
  * Step `total p90`: `Fm` **57.14 ms** vs `Bm` **56.62 ms** (`+0.9%`, pure L/R `+0.1%`; gate `≤ +10%`).
  * Step `work p90`: `Fm` **28.00 ms** vs `Bm` **27.20 ms** (`+2.9%`, pure L/R `+0.3%`; gate `≤ +10%`).
  * `engine p50`: `Fm` `0.088 ms` vs `Bm` `0.086–0.087 ms`.
  * `over16ms` (noise): `Fm` `17.50%` vs `Bm` `14.72%` (`*-r`, MW `p=0.386`; vs all `Bm` `17.00%`, MW `p=0.627`).
  * `Skipped frames` bursts (HUD / `⋮` / `画质` open): **0** across all clean runs.
  * Dropped video frames: `Bm` `0/2638`, `0/2623` (med `0.0`) vs `Fm` `0/2605`, `1/2626` (med `0.5`, `maxDroppedRun=1`).
  * Note: v1 `fm-1`/`fm-2` excluded (lost the 5 s HUD timeout race during screencap/wake before first key; cleared by clean ABBA `*-r`). Consistent small `n=2` shifts in `decide p50` (+0.20 ms) and `build p50` (+0.085/+0.204 ms, `p ≥ 0.50`) noted to watch in `M28.2+`.
* **Guarded 4K DV seek (`2026-12-26` gap check, `P.apk` `7a5fcc028`, `BV1NGZtBwELa`, 75 s guard)**: `dvhe.08.07 3840x2160`, `c2.mtk.dvhe.st.decoder`, `hwRender:1, secure:0, gdec:0`, `DEVICE` `0x10860000`, `15` seeks (`m2010 seek asked`/`by=dart`), `rendered=1080 dropped=3` (`0.28%`, `maxDroppedRun=1`, `droppedIn=0`), `0` guard stops/stalls/errors/`MediaCodec::reclaim`/`cannot dequeue -19`; `media.player: ok, 0.09 s`.
* **Verification**: docs only; no code changed since `7a5fcc028`. `agents_sync.sh --check` and `privacy_check.sh` pass.
* **Next**: merge PR #207 once checks are green, then `M28.2` (A 影院).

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

### [2026-12-26] Milestone M20 (Task `M20.14`, pick 2): Live Room 画质 Button Shows Real Size and Frame Rate — In Code

* **Status**: 🔄 In code 2026-12-26, on `claude/tv-m20-14-live-quality`. No device was used: `<phone-2>` check pending (before marking `M20.14` `✅ Done`).
* **Files Changed**: `lib/tv/tv_exo_touch.dart`, `lib/pages/live_room/widgets/bottom_control.dart`, `test/tv_live_quality_label_test.dart`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, and this file.
* **What changed and why**:
  * Added `TvExoTouch.liveQualityLabel(PlPlayerController pl, String name, TextStyle style)`. Under `TvExoPlayer`, it returns a `ListenableBuilder` listening to `exo.facts` that renders `TvExoHudText.qualityLabel(name, exo.facts)` (inheriting `M27.10`'s smaller-side rule for vertical live rooms). Under mpv or a null player, it returns plain `Text(name, style: style)` unchanged.
  * Wired `lib/pages/live_room/widgets/bottom_control.dart`'s `PopupMenuButton<LiveQuality>` child to call `TvExoTouch.liveQualityLabel`.
  * Updated `docs/tv/ARCHITECTURE.md` §1.2 with the `live_room/widgets/bottom_control.dart` hook.
  * Added `test/tv_live_quality_label_test.dart` (separate from `test/tv_exo_hooks_test.dart` to avoid stacked PR conflicts), covering before/after `firstFrameMs`, live updates to `1080P60`, `clear()`, vertical `1080×1920@30` → `1080P30`, non-ExoPlayer and `null` players, and the `bottom_control.dart` call site.
* **Verification**: `/tv-checks` run on this branch (see PR checks).
* **Next**: check on `<phone-2>` (live room under ExoPlayer shows decoded size and frame rate on the `画质` button, including vertical if available, and mpv shows plain quality name unchanged), then mark `M20.14` `✅ Done`.

### [2026-12-26] Milestone M20 (Task `M20.14`, pick 2): Live Room 画质 Check Passed on `<phone-2>` — Done

* **Status**: ✅ Done 2026-12-26, on `claude/tv-m20-14-live-quality` (PR #214). All 5 of 5 picks of `M20.14` are now complete (picks 1, 3, 4 and 5 done 2026-12-24, PR #193; pick 2 done 2026-12-26, PR #214). Checked on `<phone-2>`.
* **Files Changed**: `docs/tv/PLAN.md` and this file (recording the `<phone-2>` check for `a3cd6638e`).
* **Verification** (2026-12-26, `<phone-2>`, `android-arm64` dev build `a3cd6638e`, Awake, media volume `0`, 无痕模式 read back ON before both ExoPlayer and mpv opens):
  * **ExoPlayer (`5050`, inline & fullscreen)**: `画质` button showed `超清 · 720P30`, matching `播放信息 · ExoPlayer` (`AVC High 4`, `1280×720`, `实测 30.2`) and `TvExoPlayer` logs (`1280x720`, `algo.rate.value = 30`).
  * **ExoPlayer quality switch (`5050`, 无痕模式 signed-out)**: popup offered `原画`, `蓝光`, `超清`; switching to `蓝光` and `原画` re-opened `gen=2`/`gen=3` on `avc` at `1280x720@30` (API returns `qn=250` signed-out on AVC/HEVC; `av1` `400` was not selected), so the button truthfully stayed `超清 · 720P30`.
  * **ExoPlayer live-update proof (`4795936`)**: label updated live as `exo.facts` settled — `超清 · 720P14` on open → `超清 · 720P30` 3 s later.
  * **mpv (`5050`, inline & fullscreen)**: `画质` button showed plain `超清` with no ` · <size>P<fps>` suffix.
  * **Restore**: `播放器内核` restored to `ExoPlayer` and read back.
  * **Logcat**: `0` Dart/Kotlin exceptions, `0` `TvExoPlayer` errors, `0` `AndroidRuntime` errors. Two bursts of pre-existing Impeller validation `Frame bounds are not present in the atlas` occurred at fullscreen rotation.
* **Next**: merge PR #214 once checks are green. Group 2 continues with `M20.15`, `M20.20` and `M20.16`.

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

### [2026-12-26] Milestone M22 (Task `M22.1`): libmpv Capabilities, `S25`, and Render-Size Spike — Done

* **Status**: ✅ Done 2026-12-26, on `claude/tv-m22-1-mpv-study`. Measured on `<phone-2>` (SM8750), with an optional `<phone>` sanity run later. Docs only on this branch; the spike and `media_kit` edits were uncommitted and reverted clean afterwards.
* **Files Changed**: `docs/tv/PLAN.md` (`M22` Roadmap row, `M22` Status line, `M22.1` heading and Result) and this file (status row and this entry).
* **Static `libmpv.so` (`arm64-v8a` 14 MB & `armeabi-v7a` 13 MB — identical features)**:
  * `mpv v0.41.0-dirty`, `FFmpeg n9.0.1`.
  * Meson flags: `-Dstrip=true -Dprefer_static=true -Ddefault_library=shared -Dgpl=false -Dlibmpv=true -Dbuild-date=false -Dlua=disabled -Dcplayer=false -Diconv=disabled -Dvulkan=disabled -Dmanpage-build=disabled`.
  * Enabled features: `aaudio android android-media-ndk audiotrack cplugins egl-android ffmpeg gl glibc-thread-name libass libdl libplacebo linux-fstatfs memrchr opensles posix ppoll pthread-condattr-setclock vector vt.h zlib`.
  * `libplacebo v7.360.1`, OpenGL symbols (`pl_opengl_*`), **`gpu-next` enabled**, **no LittleCMS 2** (`libplacebo compiled without LittleCMS 2 support!`).
  * **No scripting** (Lua disabled; 0 hits for `luaL_`, `liblua`, `mujs`, `quickjs`, `js-script`).
* **`S25` (`AndroidVideoController.setSize`)**:
  * Confirmed in both `media-kit` caches (`85f0a69` active and `73771ec`): throws `UnsupportedError('[AndroidVideoController.setSize] is not available on Android')`, so `M22.3` needs a `media_kit` patch.
* **Baseline vs uncommitted screen-size spike (`<phone-2>`, `2688×1216` landscape, `BV1kMxM6FECM`, `hwdec=mediacodec`, `delayed=0`)**:
  * `vo=gpu` baseline 4K60 (`3840×2160`, off): 3 passes (`0` Upscale), GPU `1.03–1.11 / 1.14–1.21 ms`, `0` drops.
  * `vo=gpu` baseline 1080p60 (`1920×1080`): off = 3 passes (`0` Upscale), `0.28–0.29 / 0.32–0.33 ms`, `0` drops; `效率` = 22 passes (`0` Upscale), `16.07–16.84 / 17.30–18.08 ms`, `84→221` drops; `画质` = 27 passes (`0` Upscale), `44.53–45.10 / 95.34 ms`, `450→862` drops.
  * `vo=gpu` screen size (`2162×1216`) 1080p60: off = 3 passes (`0` Upscale), `0.34–0.35 / 0.37–0.38 ms` (`+62 µs`), `0` drops; `效率` = 22 passes (`0` Upscale), `16.09–16.63 / 17.33–18.11 ms`, `82→219` drops; `画质` = 27 passes (`0` Upscale), `44.45–44.49 / 48.31–49.26 ms`, `497→913` drops.
  * `vo=gpu` screen size (`2162×1216`) 720p30: off = 3 passes (`0` Upscale), `0.32 / 0.36 ms`, `0` drops; `效率` = 32 passes (**`9` Upscale**), `20.20–20.38 / 23.10 ms` (`42.45 ms` 1st), `11→11` drops (`0` steady); `画质` = 46 passes (**`18` Upscale**), `43.12–43.95 / 95.63–95.66 ms`, `11→77→140` drops.
  * `vo=gpu-next` screen size (`2162×1216`) 720p30: off/`效率`/`画质` = 1/3/3 passes (`0` Upscale), `0` drops, no `vo-passes` GPU timings reported on GLES; **4K60 HDR10 (`BV1uV4y1d7K2`)** tone-mapped cleanly (`spline tone map (10000 -> 203), gamut map (perceptual)`), `4` startup drops (`aimagereader: acquireLatestImage failed: -30001` once at start).
* **Key findings for `M22.2` (discussion gate)**:
  * `Anime4K_Upscale_CNN_x2_*.glsl` gates on `OUTPUT.w MAIN.w / 1.200 > OUTPUT.h MAIN.h / 1.200 > *`: on `<phone-2>` (`2162×1216`), 1080p is `1.126×` (skipped), while 720p is `1.689×` and runs 9 (`效率`) / 18 (`画质`) Upscale passes. Even without Upscale, 1080p60 `画质` is `44.5 ms` avg (2.7× over a 16.7 ms frame budget) and `效率` is right at `16.1–16.8 ms`.
  * `vo=gpu-next` works over GLES and tone-maps HDR10 without LittleCMS 2, but (a) reports no GLES `vo-passes` timings and (b) `Anime4K_Clamp_Highlights.glsl:42` fails to compile under `gpu-next` (`'MAINPRESUB_texOff' : no matching overloaded function found`) and gets silently disabled.
  * `media_kit` caches and worktree were reverted clean after the spike; `<phone-2>` restored to clean `origin/main` with `播放器内核 = ExoPlayer`.
* **Verification**: `./tool/agents_sync.sh --check`, `./tool/privacy_check.sh --worktree`, and `./tool/privacy_check.sh --range origin/main` (plus PR text check via `--text`). Docs-only task; `flutter pub get` / `flutter build apk --config-only` skipped per `tv-worker` instructions.
* **Next**: `M22.2` discussion gate once the user brings their shader/super-resolution/frame-interpolation research (optional `<phone>` sanity run if wanted).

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

### [2026-12-27] Milestone M20 (Task `M20.15`): 截图 in ExoPlayer Check Passed on `<phone>` — Done

* **Status**: ✅ Done 2026-12-27, on `claude/tv-m20-15-screenshot` (PR #200). Merged `origin/main` (including PRs #207–#221 and #210) and recorded `<phone>`'s independently audited pass (2 analysts agree).
* **Files Changed**: docs only in this merge commit (`docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/README.md`, `docs/tv/README.en.md`); `M20.15`'s code is unchanged.
* **Device check (`2026-12-27`, `<phone>`, `android-arm64`, 2 independent analysts agree)**:
  * **Dolby Vision refusal**: Profile 8 (`BV1NGZtBwELa`) and Profile 5 (`BV1kX4y197P4`) both showed the refusal toast (`杜比视界画面的颜色会截不准…`), `0` files saved.
  * **SDR `1080P60` (`BV1kMxM6FECM`) Exo vs mpv**: both `1920x1080` `rgba`/`sRGB`/`bt709`; mean RGB `54.764/64.573/63.934` vs `54.786/64.615/63.972` (`Δ=[-0.022,-0.042,-0.038]`), darkest 10% luma `3.871` vs `3.723` (`+0.148` on mpv mask; `3.712` vs `3.723`, `-0.011` independent), `PSNR 35.88 dB`, `MAD 1.002`.
  * **4K60 SDR playing (5/5 shots)**: `copy` median `26 ms` (`24–36`), `png` median `679 ms` (`555–1346`), `dropped = 0`, PSS `407.2 → peak 526.8 → 10 s after 474.2 MB` (`+66.9 MB`: Java `+42.6`, Graphics `+31.6`).
  * **Stability**: `0` `AndroidRuntime` crashes / FATAL / ANRs.
* **Next**: merge PR #200 once CI is green. Group 2 continues with `M20.20` and `M20.16`.

### [2026-12-27] Milestone M20 (Task `M20.16`): 动态截图 in MP4 — Decoupled, Landscape Fix, and Done

* **Status**: ✅ Done 2026-12-27, on `claude/tv-m20-16-mp4-clip` (PR #206). Decoupled cleanly onto `origin/main` (`e355eba99`, after PR #200 `M20.15` merged) with `M20.20` (`#205`) left completely out. Checked on `<phone-2>` (2026-12-25/26) and `<phone>` (2026-12-27, independently audited, 2 analysts agree).
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/tv/clip/TvClip*.kt`, `TvBridge.kt`, `exo/TvExoEngine.kt` (`drawnUs` / `shownMs()` only), `exo/TvExoPlayer.kt` (`"shownMs"`), `android/app/src/test/kotlin/android/util/FakeUtil.kt`, `android/app/src/test/kotlin/com/example/piliplus/tv/clip/*Test.kt` and `TvClipFixtures.kt`, `lib/tv/tv_clip.dart`, `lib/tv/tv_clip_dialog.dart`, `lib/tv/tv_exo_player.dart` (`codecQuery(..., on)`), `lib/plugin/pl_player/view/view.dart`, `test/tv_clip_test.dart`, `test/fixtures/clip_*.m4s`, `README.md`, `README.en.md`, `docs/thread-ripper.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, and this file. No `TvExoShotHdr.kt`, `drawnLight`, or `M20.20` save hook is included.
* **Decoupling from `#205` (`M20.20`)**: defined `enum class Light { SDR, PQ, HLG }` inside `TvClipHdr.kt` (`TvClipHdr.Light`) and switched the `tv/clip/` main and test imports off `TvExoShot.Light`. Kept `origin/main`'s `M20.15` wording across `README*.md`, `docs/tv/README*.md`, and `docs/tv/ARCHITECTURE.md`, adding only `tv/clip/` and `动态截图` notes.
* **Landscape dialog clipping fix (`lib/tv/tv_clip_dialog.dart`)**: computed `compact = MediaQuery.sizeOf(context).height < 500`, tightened `AlertDialog` `insetPadding` (`24×8`), `titlePadding` (`24, 14, 24, 6`), `contentPadding` (`24, 6, 24, 6`), `actionsPadding` (`24, 0, 24, 8`), and `Column(spacing: compact ? 6 : 12)`. Added a widget test at `880×400` with a refused watched quality (`杜比视界`, `_instead != null`) verifying `杜比视界不能存为 MP4：颜色会转错`, `*按所选画质重新编码…`, `取消`, and `确定` are all visible without scrolling or clipping.
* **Device check — `<phone-2>` (2026-12-25 to 2026-12-26, 2 analysts agree)**: 21 clips whole (both tracks from `0.000`, H.264 High L42/L52 and H.265 Main 10 PQ, first frame 34.2–46.9 dB against 截图, sound delta under 0.1 ms, Google Photos clean across 3 loops, memory 512 → 562 → 515 MB), Case 7 (12/12 Home as save ends + 1 notification shade, 0 `isPlaying=true` behind the launcher, single `动态截图已完成，请在相册里查看` toast on return, 14/14 kept clips clean in `ffmpeg`/`ffprobe`), and Case 8 (`2688×1216` landscape dialog).
* **Device check — `<phone>` (2026-12-27, Cases 15–16 and Case 9, 2 analysts agree)**:
  * **Clips (`5/5`)**: `rc=0`, `start_time=0.000`, `drew=encoded=nb_frames`, motion `f1=36.034 dB`.
  * **Case 9 (4K60)**: `isPlaying=true +105 ms`, `picture +113 ms`, `c2.qti.avc.decoder` reused, `dropped=0`.
  * **杜比视界**: Profile 8 HLG snow frame neutral (`0.00%` cast); Profile 5 greyed out.
  * **HDR metadata note (`clip-hdr.mp4`)**: `min_luminance=100 nits`, `max_luminance=1400 nits`, `CLL=0/0` (left as-is in `M20.16`, matching `<phone-2>`'s note).
* **Plan follow-up**: added Task `M20.21` (`⏳ Planned`, added 2026-12-27, the user: "Add this") for 动态照片 (Motion Photo) in 动态截图, appending the MP4 after a JPEG still with Google Motion Photo v2 XMP (`GCamera:MotionPhoto=1` + `Container:Directory`).
* **Verification**: `./tool/tv_patch.sh status` 39/39 applied; `flutter analyze --no-pub --no-fatal-infos lib test`: 0 errors, 0 warnings, 66 infos; full CI Dart test command: 849/849 passed (including the new `880×400` landscape test); Kotlin unit tests (`:app:testDebugUnitTest`): 379/379 passed across 27 test files (0 failures, 0 errors, 0 skipped).
* **Next**: PR #206 is ready to merge once CI is green. Group 2 continues with `M20.20` (still open on `#205`) and `M20.21` (`⏳ Planned`).

### [2026-12-25] Milestone M20 (Task `M20.20`): 截图 in HDR 真彩 — in Code

* **Status**: 🔄 In progress (`claude/tv-m20-20-hdr-shot`, on top of PR #200, which lands first). No device was used: the check is still to come. 杜比视界 keeps its message until it has been tried on `<phone>`.
* **Files Changed**: the new `exo/TvExoShotHdr.kt` and its `TvExoShotHdrTest.kt`; `exo/TvExoShot.kt`, `exo/TvExoEngine.kt`, `lib/tv/tv_exo_shot.dart`, `lib/tv/tv_exo_player.dart`; `lib/plugin/pl_player/controller.dart` (upstream's, five lines); `TvExoShotTest.kt`, `TvExoDecoderRateTest.kt` and `test/tv_exo_shot_test.dart`; both READMEs' line on what ExoPlayer can't do; `docs/tv/PLAN.md`, `ARCHITECTURE.md`, both `docs/tv/README` files and this file.
* **What changes for the user**, on a phone or tablet with Android 14 or later, under ExoPlayer: a tap on 截图 in HDR 真彩 or HDR Vivid shows the picture and saves it as `screenshot_….jpg`. A gallery that knows Ultra HDR shows its light; every other app shows an SDR picture. A normal video's PNG is made as before, by the same code. Before Android 14, and in 杜比视界, the message stays.
* **Design notes**:
  * **The curve was picked by the saved files** of the run on `<phone-2>` (three frames of `BV1uV4y1d7K2` at 41, 67 and 169 s): each frame's PQ copy, the screen's own picture and mpv's. The screen turns out to use Reinhard's curve with the frame's peak as white, on the strongest color, with 203 nits as 1. With it the SDR picture's median luma is −1%, +2% and +2% off the screen's, and the mean difference is 1.9 to 3.8 of 255. BT.2390's was +1%, +7% and +8% off. mpv's own picture is brighter: ours is 12 to 31% darker in luma at two places, and 47% at the darkest.
  * **The peak is higher than was written before**: 13,250 nits in Display P3's red, since the earlier 2,693 to 6,168 came from a grid of 576 points. So one highlight at PQ's end makes nearly all of the picture a little darker, as on the screen.
  * **The gain map was one point for four pixels at first.** Put together again on the Mac, small highlights over 4,000 nits then had half to 84% of their light. With a point for each pixel they have 98 to 100% in the median. It costs 25 MB more at 4K for a second.
  * **A few very bright points no longer make the picture dim in the gallery** (found by a reader of the pull request, the same day). The gain map told a gallery to show all of its light only from a screen of 65 times SDR's white on, the frame's one strongest pixel. A phone gives up to 8, so the light between 203 and 1,000 nits came out at about half. Now the ratio is the light that 3 in 100 pixels are over, and at least 2: Android raises a screen's light from 1 up when a picture opens, and near 1 the picture would jump. On the three frames it's 2.0, 7.6 and 13.5.
    * **It was picked by figures, not by eye on a phone**: the table is in `PLAN.md`. ΔE ITP against the video's light, by Android's own curve, falls from 20.7 to 10.1 in the mean. The 99th to 99.9th percentiles, the first idea, left 13.4 to 18.3, since two of the frames have 1% of their pixels over 4,000 nits. With `<phone-2>`'s own 668 nits as the display's most, the 97th is nearer than the peak too, but not at H = 2 (21.9 against 19.0).
    * **What's left**: at H = 5, 1,000 nits still show as 507 at 169 s (694 at 67 s, 1,000 at 41 s), where the video would show 794. The screen captures of `<phone-2>` have a gain map too, but it's all or nothing, so it can't say how bright the video was.
    * **The pictures don't change**: the SDR picture and the gain map of the three frames are the same byte for byte. The count is part of the first look and takes 7 KB, with no difference in time that could be measured on the Mac.
  * **The reader's result**, over this task and `M20.15`: no fault that a user would certainly meet, one test that raced with the disk (fixed: it waits for the picture's file to go), and the dim gallery above.
  * **HLG** goes through BT.2100's system gamma for 1,000 nits. On an SDR frame copied both ways, it gives the light of the PQ copy within 1%. (*Out again the same day*: a phone's screen shows HLG otherwise, see "The Check on `<phone-2>`" below.)
  * **A frame of the last 画质 is never taken for the new one's**: the light of the frame on the layer counts, and between an SDR frame and the first HDR one the tap says 画面还没出来.
  * **`saver_gallery` makes a JPEG anew** when it's handed bytes, which would lose the gain map. It copies a file, so the file it is.
* **What only a device can tell**: whether a strip drawn from the 10-bit bitmap keeps its numbers, how the file looks in the gallery, the time, and dropped frames at 4K. By estimate, not measured, a 4K shot takes 0.5 to 0.9 s in all.
* **Each test fails without its code**: 35 parts of the Kotlin and 8 of the Dart were changed one at a time. A test failed for all but one, a bound that only spares work. Three others weren't caught at first, and got their tests: HLG colors outside P3, HLG's dark tones, and a grey gain map.
* **Verification**: 794 of 794 Dart tests, 2 of them new; 300 of 300 Kotlin tests, 16 of them new. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0.
* **Next**: `M20.15`'s merge, then this task's check on `<phone-2>`, and 杜比视界 on `<phone>` with a try patch.

### [2026-12-25] Milestone M20 (Task `M20.20`): The Check on `<phone-2>`, and HLG Keeps Its Message

* **Status**: 🔄 In progress, on `claude/tv-m20-20-hdr-shot` (PR #205, on top of PR #200). `<phone-2>` ran the cases on 2026-12-25, 22:14 to 23:29 EST, with the code of `50d4b5021`. An analyst counted the figures again. They're in `M20.20`'s section of `PLAN.md`.
* **Files Changed**: `exo/TvExoShot.kt`, `exo/TvExoShotHdr.kt`, `TvExoShotTest.kt`, `TvExoShotHdrTest.kt`; a comment each in `lib/tv/tv_exo_player.dart` and `test/tv_exo_shot_test.dart`; both READMEs' line on what ExoPlayer can't do; `docs/tv/PLAN.md`, `ARCHITECTURE.md` and this file.
* **HDR 真彩 passed**: the picture is within 2.3% of the screen's in median luma at 5 places of two videos, the file holds the frame's light, and at 4K60 the picture is there 1.16 to 1.31 s after the tap, with no more dropped frames than without a shot. A normal video's PNG is the same as before, byte for byte.
* **HLG failed, so a tap there says again that the colors wouldn't be right**, on every Android version. It came out 33 to 55% too dark at 3 places of one video, which had to be a 杜比视界 one of Profile 8.4 that plays as HLG there, let through by a patch. A gamma of 1.04 in place of 1.2 fits all three. One video at one brightness of the screen is too little to change the number by.
* **HLG's maths is out of the code**, not kept behind the message: it was the one part known to be wrong, with tables and tests of its own and a branch in the loop over every pixel. A right one starts from a new measurement. `50d4b5021` has the old one.
* **PQ is as it was**: on 41 made-up frames, with the gain at a point for each pixel and at one for four, the SDR picture, the gain and both ratios are byte for byte the same before and after.
* **Google Photos shows less light than the app**: at the screen's lowest brightness it gives 5 times SDR's white and the paused video 8. By calculation, at 169 s 500 nits show as 311. Whether that looks right is the user's to say; `TvExoShotHdr`'s `CUT` is the number to change.
* **Found on the way**: after a 画质 pick in fullscreen the old picture is stretched to the screen's full width until the new one comes (a row in Not Scheduled). And 8 trips to 画中画 and back in a live room, on PR #200's build without `M27.6`, had no stall. With it, 1 of 4 had one, so whether that stall is new is still open.
* **Verification**: 324 of 324 Kotlin tests (one new, the one for HLG's dark tones gone with its code) and 795 of 795 Dart tests. `flutter analyze` on `lib` and `test`: 0 errors, 0 warnings, 66 infos. `tv_patch.sh status` 39 of 39; `agents_sync.sh --check` and `privacy_check.sh` exit 0. The new test fails when HLG is let through again from Android 14 on.
* **Next**: the user's look at a picture in the gallery, 169 s first; `<phone>`, for 杜比视界 too; then `M20.15`'s merge and this one's.

### [2026-12-27] Milestone M20 (Task `M20.20`): Rebase, Gallery Diagnosis, `Knee(0.75)` Curve, and 4x `full` Cap — In Progress

* **Status**: 🔄 In progress, on `claude/tv-m20-20-hdr-shot` (PR #205), rebased onto `origin/main` (`768701e35`, containing merged `#200` `M20.15` and `#206` `M20.16`). No `adb` run in this turn; awaiting final `<phone>` check before marking done.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoShotHdr.kt`, `android/app/src/test/kotlin/com/example/piliplus/tv/exo/TvExoShotHdrTest.kt`, `README.md`, `README.en.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, and this file (plus rebase conflict resolutions in `TvExoEngine.kt` keeping both `drawnLight` and `drawnUs`, and in `docs/tv/README.md` / `docs/tv/README.en.md` during `04a13bbc0`).
* **Gallery diagnosis (`2026-12-27`, `<phone>` and `<phone-2>`)**:
  * Galleries displayed the Ultra HDR JPEG onto 8-bit `RGBA_8888_UBWC` surfaces with lower headroom than the player (`desiredHdrSdrRatio=5`).
  * A negative `ratioMax=2.0/4.0` experiment on `<phone>` showed that capping `ratioMax` did not reduce black clipping: `R==0` stayed `13.2–14.3%` in MIUI Gallery and `26.0–27.0%` in Google Photos, versus `11.99%` and `24.07%` baseline at `desiredHdrSdrRatio=5`.
  * `setRatioMax(peak, peak, peak)` in `TvExoShot.Phone.jpeg()` therefore stays unchanged.
* **What changed (`TvExoShotHdr.kt`)**:
  * Replaced Reinhard (`x (1 + x / peak²) / (1 + x)`) with the C¹-smooth `Knee(0.75)` rational curve (`KNEE = 0.75f`, `SPAN = 1f - KNEE`): 1:1 up to 152 nits (`<= 0.75`) with exact gain code `0` whenever `ratio <= 1f`, then `KNEE + SPAN * t * (1f + t * white) / (SPAN + t)` (`t = strongest - KNEE`, `white = SPAN / ((peak - KNEE)²)`) up to `1.0` at `peak`.
  * Capped `full` (`Gainmap.displayRatioForFullHdr`) at `MOST = 4f`, so `full = min(peak, min(MOST, max(LEAST, value(step).toFloat())))`.
* **Dolby Vision note**: a `2026-12-27` `dv-try.patch` check on `<phone>` showed clean hues on both Profile 5 and Profile 8; DV capture is NOT enabled in PR #205 and stays noted for a future follow-up.
* **Verification**: `./tool/tv_patch.sh status` 39/39 applied; `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh` passed; `flutter analyze --no-pub --no-fatal-infos lib test`: 0 errors, 0 warnings, 66 infos; full CI Dart test command: 851/851 passed; Kotlin unit tests (`:app:testDebugUnitTest`): 395/395 passed across 28 suites (0 failures, 0 errors, 0 skipped).
* **Next**: build and verify `M20.20` on `<phone>` with `Knee(0.75)` and `MOST = 4f`, then merge PR #205 once CI and device check pass.

### [2026-12-27] Milestone M20 (Task `M20.20`): `<phone>` `Knee(0.75)` + `MOST = 4f` Check — Done

* **Status**: ✅ Done 2026-12-27, on `claude/tv-m20-20-hdr-shot` (PR #205, commit `1328f154f`). Checked on `<phone-2>` (2026-12-25) and `<phone>` (2026-12-27; 2 independent `run-analyst` passes return **PASS**).
* **Files Changed**: docs only (`docs/tv/PLAN.md` and this file).
* **Audited `<phone>` results (`1328f154f`)**:
  * **3 `3840x2160` Ultra HDR JPEGs (`BV1uV4y1d7K2`)**: `00-40.738` (`972,307 B`), `01-06.894` (`1,826,342 B`), `02-49.354` (`2,857,940 B`), `-6.3%` to `-9.1%` vs Reinhard; `Display P3`, grey gainmap (`max|max-min|=0`), XMP & ISO 21496-1 aligned (`ratioMax = 65.22 / 65.26 / 65.33` = `13,241 / 13,247 / 13,262 nits`; `full = 2.00 / 4.00 / 2.00` = `406 / 812 / 406 nits`, `01-06.894` capped from `p97 = 7.50` / `1,523 nits` vs Reinhard `7.59`).
  * **Zero-gain & reconstruction**: `<= 152 nits` pixels with `g > 0` dropped `8.99→0.61%`, `24.39→0.60%`, `47.10→1.66%` (`99.0–99.3%` in same hot 8×8 JPEG block; curve residual med `0.00000`); reconstructed HDR `K/R` med `0.9977–0.9985` (`94.3–96.7%` within 10% on `R > 10 nits`); 256/256 unique gain codes.
  * **Paired SDR base lift vs Reinhard**: RGB mean `+7.90% / +9.80% / +7.73%`, BT.709 8-bit luma mean `+8.01% / +10.12% / +7.88%`, linear `50–100 nits` med `+35.0%`, `100–152 nits` med `+59.7%` (`any ch==255`: `0.026→0.079%`, `0.521→2.177%`, `0.266→0.948%`, mostly neon red; `all ch==255` `<= 0.0001%`).
  * **Caveat**: `run-logcat.txt` started at `23:48:42.611`, so `00-40.738`'s shot logs and `01-06.894`'s `full=812nits` log line rolled off (`02-49.354` complete: `copy=0 in 28ms`, `peak=13261nits full=406nits mapped in 161ms`, `jpg=2790KB in 270ms`; `01-06.894` `full=4.00` verified from JPEG XMP/ISO); `.scratch/m2020/apart.py` still checks uncapped `p97` and Reinhard formula.
  * **Galleries, SDR smoke, DV & stability**: MIUI Gallery (`currentHdrSdrRatio=3.866714`, `212.4/53.0 nits`) and Google Photos (`4.855241`, `257.3/53.0 nits`) both allocate 8-bit `RGBA_8888_UBWC` at `desiredHdrSdrRatio=5` and render cleanly. 4K60 SDR playing smoke (`avc1.640034`): `copy=0 in 32ms`, `png=3586KB in 1350ms`, `rendered=732 dropped=0 skipped=0 maxDroppedRun=0`. DV Profile 5 (`dvhe.05.07`) refused with toast and `0` new files saved. `0` crashes/ANRs. The 3 fresh `.jpg`s stay temporarily on `<phone>` for the user's eyeball check (incl. neon red saturation on `01-06.894`).
* **Verification**: docs only; `./tool/privacy_check.sh --worktree`, `--range origin/main`, and `./tool/agents_sync.sh --check` passed (code checks remain from `1328f154f`: 851/851 Dart, 395/395 Kotlin, 0 analyze errors/warnings).
* **Next**: merge PR #205 once CI is green. Group 2 has only `M20.21` left (plus DV P5/P8 + HLG follow-up).

### [2026-12-27] Milestone M20 (Task `M20.21`): 动态照片 (Motion Photo) in 动态截图 — Code Built (Awaiting Device Check)

* **Status**: 🔄 In progress (awaiting device check), on `claude/tv-m20-21-motion-photo`. No device was used.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/tv/clip/TvClipMotion.kt`, `TvClipJob.kt`, `TvClipKit.kt`, `TvClipBridge.kt`, `android/app/src/test/kotlin/com/example/piliplus/tv/clip/TvClipMotionTest.kt`, `TvClipJobTest.kt`, `lib/tv/tv_clip.dart`, `lib/tv/tv_clip_dialog.dart`, `test/tv_clip_test.dart`, `docs/tv/PLAN.md`, `docs/tv/ARCHITECTURE.md`, and this file. Upstream `lib/plugin/pl_player/view/view.dart` is untouched.
* **Motion Photo v2 packing (`TvClipMotion.kt`, `TvClipBridge.kt`, `TvClipJob.kt`, `TvClipKit.kt`)**:
  * Builds Google Motion Photo v2 XMP (`GCamera:MotionPhoto="1"`, `GCamera:MotionPhotoVersion="1"`, `GCamera:MotionPhotoPresentationTimestampUs`, `Container:Directory` Primary + MotionPhoto `Item:Length`), wraps it in a length-checked APP1 segment, inserts after APP0 when JFIF comes first (else after SOI), and streams the MP4 in 64 KB chunks with per-chunk `onChunk()` callbacks and delete-on-failure cleanup.
  * `fromMp4` extracts the opening frame with `MediaMetadataRetriever` (using `BitmapParams` `ARGB_8888` on API 30+, since `getFrameAtTime(..., BitmapParams)` was added in API 30, and falling back to the 2-arg call below), compresses JPEG at quality 97, recycles the bitmap and releases the retriever before packing, and logs JPEG/MP4/output sizes and pack time.
  * `TvClipJob` adds `pulse()` and `checkCancelled()`, and only sets `stop(TvClipRules.FAILED)` in `finally` when `run()` did not finish normally so post-run Motion Photo packing stays cancellable and watchdog-monitored. `TvClipFiles.next(ext = "mp4")` names `.jpg` outputs in the same cache directory; `TvClipBridge` deletes the intermediate MP4 in `finally` and maps `IOException` to `notWritten`.
* **Dialog and channel (`lib/tv/tv_clip.dart`, `lib/tv/tv_clip_dialog.dart`)**:
  * Added `TvClipKind` (`WebP`, `MP4`, `动态照片`) and `bool motion = false` on `TvClip.make(...)`, sending `'motion'` over `com.example.piliplus/tv_clip`.
  * `TvClipFormat` now presents all three formats with zero edits to upstream `view.dart`. Switching `MP4 <-> 动态照片` updates `_kind` in place without re-querying codecs or resetting the selected segment; switching to `WebP` pops and invokes upstream's dialog.
  * `动态照片` opens at `shownMs` with `3 秒` / `5 秒` chips (default `3 秒`), saves as `MVIMG_<cid>-<start>_<end>.jpg`, and updates the DRM toast, refused-quality warning (`杜比视界不能存为动态照片：颜色会转错`), and footnote (`*封面取起始帧，嵌入 MP4；期间视频暂停，切到后台也会继续`).
* **Verification**: rebased onto `origin/main` (`842dbecc5`); `./tool/tv_patch.sh status` 39/39 applied; `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh --range origin/main` passed; `flutter analyze --no-pub --no-fatal-infos lib test`: 0 errors, 0 warnings, 66 infos; full CI Dart test command: 854/854 passed (+3 new tests in `test/tv_clip_test.dart`); Kotlin unit tests (`:app:testDebugUnitTest`): 403/403 passed across 29 test files (+7 in `TvClipMotionTest.kt`, +1 in `TvClipJobTest.kt`; 0 failures, 0 errors, 0 skipped).
* **Next**: push draft PR, then verify on `<phone-2>` and `<phone>` (MIUI Gallery / Google Photos playback with sound, cover frame, cancellation during pack, and landscape dialog layout).

### [2026-12-28] Milestone M20 (Task `M20.21`): `<phone>` Motion Photo Check — Done

* **Status**: ✅ Done 2026-12-28, on `claude/tv-m20-21-motion-photo` (PR #222, commit `063b70b96`). Checked on `<phone>` (2 independent `run-analyst` passes return **PASS**); `<phone-2>` was unplugged over USB and not run.
* **Files Changed**: docs only (`docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`).
* **Audited `<phone>` results (`063b70b96`)**:
  * **Containers (byte-exact to 0 B)**: SDR `MVIMG_43107221723-6.539_9.539.jpg` (`4,993,753 B`: JPEG `SOI`/`APP0`/`APP1` XMP 1,137 B/`APP2` sRGB ICC/`EOI` `380,103 B` + `ftypmp42` `4,613,650 B` == `Item:Length`); HDR `MVIMG_26587431116-66.905_69.905.jpg` (`11,420,954 B`: JPEG `1,224,408 B` w/ `APP1` XMP 1,138 B + `ftypmp42` `10,196,546 B` == `Item:Length`). Both match Google Motion Photo 1.0 v2 (`GCamera:MotionPhoto="1"`, `MotionPhotoVersion="1"`, `MotionPhotoPresentationTimestampUs="0"`, Primary `image/jpeg` + MotionPhoto `video/mp4`).
  * **`ffprobe`/`ffmpeg -v error -f null -` (`rc=0`)**: SDR H.264 High `1920x1080` `bt709` `180` f (`3.015 s`, `12.07 Mb/s`) + AAC-LC `48 kHz` 2ch `142` f (`3.029 s`, `start_time=0.000`); HDR HEVC Main 10 `3840x2160` `yuv420p10le` `bt2020nc`/`smpte2084`/`bt2020` `180` f (`3.009 s`, `26.89 Mb/s`, mastering `100/1400 nits`, `CLL 0/0`, same as `M20.16`) + AAC-LC `44.1 kHz` 2ch `130` f (`3.019 s`, `start_time=0.000`).
  * **Pack logs & covers**: SDR `jpeg=370KB mp4=4505KB out=4876KB in 98ms` (`clip whole: 896 ms`), cover vs `f0` PSNR `47.78 dB` (luma `93.50` vs `92.87`); HDR `jpeg=1194KB mp4=9957KB out=11153KB in 239ms` (`clip whole: 1991 ms`), plain SDR `MediaMetadataRetriever` cover luma `14.59` (`p90=45, p99=192, max=251`, `0.00% >= 250`) vs `#205` `Knee(0.75)` `01-06.894.jpg` `17.38` (`-16.1%`, no clipping).
  * **Gallery playback (4/4 decoded video + audio)**: MIUI Gallery SDR (`offset:380103`, `HyperMediaPlayerVLC`, `c2.qti.avc.decoder`, `AudioTrack`, `03→04` PSNR `22.98 dB`), Google Photos SDR (`c2.qti.avc.decoder` + `aac` + `AudioTrack`, `05→06b` PSNR `23.31 dB`), MIUI Gallery HDR (`offset:1224408`, `c2.qti.hevc.decoder` ST2084 `Render:180/Drop:2`, `AudioTrack`, `07→08b` PSNR `26.34 dB`, `video_play_hdr:1`), Google Photos HDR (`c2.qti.hevc.decoder` ST2084 + `aac` + `AudioTrack`, `09→10` PSNR `25.01 dB`, `video_play_hdr:1`).
  * **UI, cancel, stability**: DV5 landscape dialog (`01-dialog-dv5-motion.png`) shows `杜比视界不能存为动态照片：颜色会转错` and footnote without clipping; format dropdown shows `WebP`/`MP4`/`动态照片`. `0` `FATAL EXCEPTION`/ANRs/`TvExoPlayer`/`TvClip` errors. Test `MVIMG_*.jpg` deleted; `#205`'s 3 HDR `.jpg`s left intact.
  * **Caveats**: `<phone-2>` unplugged over USB (not run); `10b-gphotos-hdr-playing.png` was captured post-EOS (`10` captured the moving frame at `25.01 dB`); cancel mid-transcode UI verified (`cancel-mid.png` `6%`, `cancel-toast.png` `已取消动态截图`), though the raw `why=cancelled` log line fell between saved log captures (`sdr-logcat.txt` and `hdr-logcat.txt`).
* **Verification**: docs only; `./tool/privacy_check.sh --worktree`, `--range origin/main`, and `./tool/agents_sync.sh --check` passed (code checks remain from `063b70b96`: 854/854 Dart, 403/403 Kotlin, 0 analyze errors/warnings).
* **Next**: mark PR #222 ready and merge once CI is green. Group 2 (`M20.15`, `M20.16`, `M20.20`, `M20.21`) is complete (DV P5/P8 + HLG screenshot follow-up remains separate).

### [2026-12-26] Milestone M28 (Task `M28.2`): A 无界 — In Code (renamed from A 影院)

* **Status**: 🔄 In code 2026-12-26, on `claude/tv-m28-2-cinema-hud`. No device was used; `<physical-tv>` gate and visual review on bright, dark, HDR, and 杜比视界 pictures are pending.
* **Files Changed**: `lib/tv/tv_hud_style_cinema.dart` (new), `lib/tv/tv_hud_style.dart`, `lib/tv/tv_hud_style_classic.dart`, `lib/tv/tv_hud_widgets.dart`, `lib/tv/tv_hud_menu.dart`, `lib/tv/tv_hud_actions.dart`, `lib/tv/tv_hud_exo.dart`, `lib/tv/tv_player_hud.dart`, `lib/tv/tv_navigation.dart`, `test/tv_hud_cinema_test.dart` (new), `test/tv_navigation_test.dart`, `docs/tv/PLAN.md`, and this file.
* **What changed and why**:
  * **One highlight, not two (`lib/tv/tv_navigation.dart`)**: added `TvOwnFocusHighlight` (`InheritedWidget` with O(1) `isEnabledFor(context)` using `getInheritedWidgetOfExactType`). `_TvNavigationState` keeps `_rectNotifier` updated identically (preserving `_onFrame`'s stationary fast path, focus recovery `previousRect`, and step-timing probes) and adds `_ringVisibleNotifier`, passed to `_TvFocusRingPainter` via `Listenable.merge` so `paint()` returns early when disabled. The HUD overlay, quick strip, `⋮` menu route, option list route, button editor route, and reset dialog route wrap in `TvOwnFocusHighlight(enabled: style.showsOwnFocus)`; upstream dialogs remain unwrapped and keep the yellow ring.
  * **Style persistence & `M28.2` gate switcher**: added `TvHudStyle.cinema`, `TvHudStyle.styleKey = 'tvHudStyle'`, `TvHudStyle.byId` (falling back to `classic` in `M28.2`; `M28.3` switches default to `无界`), `TvHudStyle.load()`, and `@visibleForTesting debugStyle`. Added `LogicalKeyboardKey.f9` (`KEYCODE_F9`) in `_TvPlayerHudState._handleRootKeyEvent` to toggle `classic` ↔ `cinema`, persist to `GStorage.setting`, rebuild the HUD, and toast `样式：无界` / `样式：经典` (to be removed in `M28.3`).
  * **A 无界 (`lib/tv/tv_hud_style_cinema.dart`)**: bottom `allAtBottom` arrangement on a `320 px` gradient scrim (`#04060A` 97%→93%→62%→0%, expanding for multi-line titles / multiple icon rows), `48 px` side / `27 px` vertical safe zone, solid `#FFFFFF` focus pill (`#0B0D12` ink), `#AFC6FF` accent, no blur shadows, and no repeating animations. Time bar renders `3 px` resting / `8 px` focused with `20 px` white knob, SponsorBlock segments and chapter divider ticks directly on the track, and a custom smooth cubic-bezier 高能进度条 curve above it. Resting-focused (`A13`) keeps the title visible and buttons full strength; seeking fades the title to `0`, dims buttons to `0.5`, shows a clamped white seek pill with cumulative delta (`+10 秒`, `+20 秒`, ...) and active chapter name under the bar (center banner suppressed while the bar is visible, styled in cinema white pill when HUD is hidden).
  * **Panels**: `⋮` menu renders five columns (four in live rooms without `互动`) on a `480 px` bottom scrim (`48 px` side, `27 px` bottom) with independent per-column `SingleChildScrollView`s so 6-entry columns stay static while an 11-entry `播放` column scrolls smoothly via D-pad. Option lists and `播放信息` (12 compact two-column rows fitting on one screen) dock on a right-edge fade scrim while preserving lazy `ListView.builder` for `选集`. `编辑按钮` renders full-screen `#04060A` (98.5%) with carried buttons scaled `1.12×` and no blur shadow. All `TvPlayerHud.*Key` widget keys are preserved, and every `_TvOptionListDialog` call site in `tv_hud_actions.dart` / `tv_hud_exo.dart` passes `style: _style`.
  * **Pre-existing focus fix caught by tests**: `_returnToMenuButton()` in `lib/tv/tv_player_hud.dart` now calls `WidgetsBinding.instance.ensureVisualUpdate()` after `addPostFrameCallback` so closing `⋮` over a still screen reliably returns focus to `⋮`.
* **Verification**: `./tool/tv_patch.sh status` 39/39 applied; `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh --worktree` passed; `flutter analyze --no-pub --no-fatal-infos lib test` reported 0 errors, 0 warnings, 67 infos (0 issues in `lib/tv`; the single unused-import info in `test/tv_hud_cinema_test.dart` was removed afterwards); full CI Dart test suite passed (820/820, including 169/169 existing `test/tv_player_hud_test.dart`, 3 new `TvOwnFocusHighlight` tests in `test/tv_navigation_test.dart`, and 18 new tests in `test/tv_hud_cinema_test.dart`). Kotlin tests not run (no Kotlin/Gradle changes).
* **Next**: run the `<physical-tv>` gate (`HUD_STYLES.md` §7: paired `classic` vs `cinema` via `KEYCODE_F9` on 1080p and guarded 4K 杜比视界 with heavy 弹幕, plus visual inspection on bright, dark, HDR, and 杜比视界 pictures).

### [2026-12-26] Milestone M28 (Task `M28.2`): `<physical-tv>` Performance Gate Passed — Done

* **Status**: ✅ Done 2026-12-26, on `claude/tv-m28-2-cinema-hud` (PR #215, `985a618ec`; approved by the user as base on 2026-12-28). Both independent `run-analyst` passes agree down to the decimal: **passed `HUD_STYLES.md` §7** on both `F4` (1080p) and `F8` (4K DV), with narrow margin on `F8` FPS / GPU raster cost from the large scrim.
* **Files Changed**: docs only in this commit (`docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`).
* **`F4` (1080p, `BV1NGZtBwELa`, 3 interleaved `classic`/`cinema` pairs, `hwRender:1, gdec:0`, `DEVICE`, `no_move=0`, `seeks=0`, `Skipped frames=0`)**:
  * App FPS (span `win[1:]`): `classic` `59.21` vs `cinema` `58.78` (`−0.43 fps`, pairs `−0.85, −0.43, −0.58`; nom10 `−0.52 fps`) — pass (`≥ −2.0`).
  * Step p90: `work` `25.88 → 26.56 ms` (`+2.6%`), `total` `57.65 → 59.77 ms` (`+3.7%`) — pass (`≤ +10%`).
  * Dropped video frames: `0` vs `0`. `over16ms` all: `18.99% → 21.98%` (`+2.99 pp`).
* **`F8` (4K DV, `BV1NGZtBwELa`, 3 interleaved pairs under `tool/tv_m17/run.sh`, `hwRender:1, gdec:0`, `DEVICE` `0x10860000` `3840x2160`, `0` guard stops, `no_move=0`, `seeks=0`, `Skipped frames=0`)**:
  * App FPS (span `win[1:]`): `classic` `57.30` vs `cinema` `56.02` (`−1.28 fps`, pairs `−0.99, −1.58, −1.98`); nom10 `57.52 → 55.73` (`−1.80 fps`, `0.20 fps` margin; pairs `−2.60, −1.70, −2.14`) — pass by median.
  * Step p90: `work` `31.09 → 33.40 ms` (`+7.4%`), `total` `81.89 → 85.71 ms` (`+4.7%`) — pass (`≤ +10%`).
  * Dropped video frames: median `0` vs `0` (`classic [0, 0, 0]`, `cinema [0, 1, 0]`; 1 frame at `cinema-2` inter-block boundary).
  * Scrim/raster finding (`HUD_STYLES.md` §10): `step build p50` is **17.8% faster** in A 无界, while active `raster p50` rose `8.72 → 9.95 ms` (`+14.1%`) and active `over16ms` rose `32.65% → 48.12%` (`+15.48 pp`, 3/3 pairs). If more headroom is desired, a shorter fade over a solid bottom strip is the lever.
* **Panel opens**: `0` `Choreographer: Skipped frames` bursts; cinema menu+choice `total max=85.74 ms` vs classic `102.58 ms`.
* **Non-gate screenshots (14 PNGs captured)**: bright, dark, HDR 真彩, 4K DV, `A13`, seeking (hidden & open), 5-col menu, choice list, 12-row `播放信息`, `编辑按钮` (resting & carried), live room `5050` + 4-col menu.
  * Visual polish notes for follow-up: (1) resting HUD title/buttons show faintly behind the `⋮` menu scrim (`07-menu-5col`, `11b-live-menu-4col`); (2) upstream's thin bottom curve peeks slightly at the bottom-left edge of `08-choice-list-quality` and `09-playback-info`; (3) `hdr-guard` (non-gate screenshot run) logged `121` dropped frames during HDR 真彩 seek/playback (`c2.mtk.hevc.decoder`) plus `47` on releasing the prior AVC decoder (`live-guard` clean).
* **Naming update (2026-12-26)**: user adopted the final Chinese HUD style and setting labels (`无界`/`监看`/`浮岛`/`质感`/`波普`, `经典`, `播控样式`, `播控配色`, `跟随样式`/`跟随应用主题`/`自定义颜色`, `仅用于播放控制栏`) while keeping all internal IDs (`cinema`, `timeline`, `islands`, `dock`, `stickers`, `classic`) and storage keys unchanged.
* **Verification**: `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh --range origin/main`.
* **Next**: merge PR #215 and PR #216 (`M28.3`).

### [2026-12-26] Milestone M28 (Task `M28.3`): `播控样式` and `播控配色` — In Code

* **Status**: 🔄 In code 2026-12-26, on `claude/tv-m28-3-style-color` (stacked on PR #215 / `M28.2`). No device was used; `<physical-tv>` check and the user's visual look are pending.
* **Files Changed**: `lib/tv/tv_hud_color_tile.dart` (new), `lib/tv/tv_hud_style_picker.dart` (new), `lib/tv/tv_hud_style.dart`, `lib/tv/tv_hud_style_cinema.dart`, `lib/tv/tv_hud_style_classic.dart`, `lib/tv/tv_hud_widgets.dart`, `lib/tv/tv_hud_actions.dart`, `lib/tv/tv_player_hud.dart`, `lib/pages/setting/pages/color_select.dart` (1-line TV-only hook + import), `docs/tv/ARCHITECTURE.md` (§1.2), `docs/tv/PLAN.md`, `test/tv_hud_cinema_test.dart`, `test/tv_player_hud_test.dart`, and this file.
* **What changed and why**:
  * **`播控样式` live-preview switcher (`lib/tv/tv_hud_style_picker.dart`)**: added `TvHudActionId.hudStyle` in `其他` (pinnable, videos + live rooms, title `播控样式`, value = active style's name, not added to `TvHudGroups.defaults` / `liveDefaults`). The picker strip sits `93 px` from the top (`48 px` horizontal safe margins) with a `Colors.transparent` barrier so the HUD underneath is never darkened during preview, showing shared vector mini-drawings (`TvHudStyleMiniDrawing`, no blur shadows or repeating animations). `◀ ▶` previews live without altering playback or button groups, `OK` persists `tvHudStyle` and closes, `Back` restores the original style, auto-hide stays paused via `_showOverHud`, and `TvOwnFocusHighlight` tracks the previewed style. Removed `M28.2`'s temporary `KEYCODE_F9` dev switcher, and switched the default style (and unknown/null fallback) from `经典` to **`无界`**.
  * **`播控配色` (`lib/tv/tv_hud_color_tile.dart`)**: standalone library imported by `color_select.dart` (renders `SizedBox.shrink()` off TV) and by `tv_player_hud.dart`. Exposes `TvHudColorMode` (`跟随样式`, `跟随应用主题`, `自定义颜色`), persistence keys (`tvHudColorMode`, `tvHudCustomColor`), unknown-value fallbacks (`styleDefault` / preset index `0`), and `TvHudColorResolver` (caches the computed `ColorScheme` for `自定义颜色` keyed by `(customColor, variant)`; `跟随应用主题` returns `ThemeUtils.darkTheme.colorScheme` directly with zero computation even when the app is in `浅色` mode). `SelectDialog` matches `主题模式`; `自定义颜色` reveals the 19 `colorThemeTypes` + `自定义` (`ColorPalette`, `SlideColorPicker`, `asColorSchemeSeed` with `调色板风格`) plus a mini preview of the active HUD style. In `无界`, focus pills stay white (`#FFFFFF`, `#0B0D12` ink) while bar, curve, subtitle accent, and "on" marks follow the chosen `primary`; in `经典`, `colors.primary` and `_TvDmChart` follow the resolved scheme.
  * **Option dialog initial-focus fix (`lib/tv/tv_hud_widgets.dart`)**: switching the default to `无界` exposed a pre-existing focus ordering bug in `cinema` option dialogs (`仍要尝试？`, `选择分支`) where the top-right header `取消` action took focus ahead of the lazy list's `autofocusIndex` row. `_TvOptionListDialogState` now attaches a dedicated `_initialFocusNode` to `autofocusIndex` and requests focus post-frame so option rows always receive initial focus across both styles.
  * **Tests**: existing `test/tv_player_hud_test.dart` tests that assert `经典`'s legacy appearance/ring/paths pass `debugStyle: TvHudStyle.classic` (with pinnable count `25`, live-scope list updated for `hudStyle`, and recorded paths stepping over `播控样式: 经典`); `test/tv_hud_cinema_test.dart` covers `无界` default/fallback, `F9` removal, `播控样式` live preview/barrier/position/persist/Back/live-room/auto-hide, `播控配色` off-TV & all 3 modes (including app `浅色` mode keeping HUD dark), caching, `无界` white focus pill, and contrast ratio across all 19 `colorThemeTypes` × 21 `FlexSchemeVariant` dark schemes (minimum `7.66:1`, `青色 / neutral`).
* **Verification**: `./tool/tv_patch.sh status` (39/39 applied), `./tool/agents_sync.sh --check`, `./tool/privacy_check.sh --range origin/claude/tv-m28-2-cinema-hud`, `flutter analyze --no-pub --no-fatal-infos lib test` (0 errors, 0 warnings, 66 infos — 0 in `lib/tv`), and full CI Dart test suite (`834/834` passed, exact command from `.github/workflows/tv-checks.yml`). Kotlin tests not run (no Kotlin/Gradle changes).
* **Next**: run the `<physical-tv>` check (switch styles during 1080p and guarded 4K videos with no dropped frame or pause; check each `播控配色` mode with `无界` and `经典`, including app `浅色` mode), then stop for the user's look.

### [2026-12-26] Milestone M28 (Task `M28.3`): `<physical-tv>` Check Passed + Picker UX Polish + Display Renames

* **Status**: 🔄 TV check passed 2026-12-26, on `claude/tv-m28-3-style-color` (PR #216, stacked on PR #215 / `M28.2`). Device check ran on `ea93474a4`; 2 small picker UX polish fixes and the 2026-12-26 Chinese display renames pushed afterwards, awaiting quick `<physical-tv>` visual re-check and the user's look (not merged).
* **Files Changed**: `lib/tv/tv_hud_style_picker.dart`, `lib/tv/tv_hud_color_tile.dart`, `lib/tv/tv_hud_actions.dart`, `lib/tv/tv_hud_style.dart`, `lib/tv/tv_player_hud.dart`, `test/tv_hud_cinema_test.dart`, `test/tv_player_hud_test.dart`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, and this file.
* **`<physical-tv>` check results (`ea93474a4`)**:
  * **1080p (`BV1NGZtBwELa`, `c2.mtk.avc.decoder`, `hwRender:1, gdec:0`)**: transparent barrier at `93 px`; live `经典 ↔ 无界 ↔ 经典 ↔ 无界` had no pause and `0` dropped frames during switching; `Back` restored `经典`; `OK` saved `无界` and persisted across cold restart (`无痕模式` ON); `KEYCODE_F9` (139) confirmed removed.
  * **Guarded 4K DV (`BV1NGZtBwELa`, `tool/tv_m17/run.sh`, `dvhe.08.07`, `hwRender:1, secure:0, gdec:0`, `DEVICE` `0x10860000` `3840x2160`)**: live `无界 ↔ 经典 ↔ 无界` had no pause and `0` dropped frames across `1,541` rendered frames.
  * **Live room (`5050`, `1280x720`, `hwRender:1, gdec:0`)**: `播控样式` appeared in `其他` of the 4-column `⋮` menu; live switching had `0` dropped frames across `3,122` rendered frames.
  * **`播控配色` (`设置 → 应用主题`)**: all 3 modes verified (`跟随样式`, `跟随应用主题`, `自定义颜色`); `粉红色` mini preview rendered cleanly; `无界` kept its white focus pill with pink accents while `经典` followed pink; app `主题模式 = 浅色` + `跟随应用主题` kept `无界` HUD dark across cold restart (`无痕模式` ON).
  * **Health**: zero launcher `MediaCodec::reclaim`, zero `cannot dequeue buffer -19`, zero Flutter exceptions or overflows, `health.sh quick` `ok 0.09 s`.
* **Picker UX polish fixes (`lib/tv/tv_hud_style_picker.dart`)**:
  * **Initial focus when `经典` is saved**: opening `播控样式` while `经典` was active landed on index `0` (`无界`, showing `无界 预览` and `经典 使用中`) in 2/2 opens. Now uses `_initialIndex` with a post-frame `requestFocus()` and an `_initialFocusSettled` guard in `onFocusChange` so opening on `经典` keeps focus and HUD on `经典` until `◀`/`▶` is pressed (regression test added in `test/tv_hud_cinema_test.dart`).
  * **Hint arrows & single highlight**: replaced Unicode `◀ ▶` text (which Android TV renders as orange square emoji) with Material `Icons.arrow_left_rounded` / `Icons.arrow_right_rounded`, and wrapped the picker route in `TvOwnFocusHighlight(enabled: true)` unconditionally so previewing `经典` no longer double-highlights the active card with the global yellow ring.
* **Display renames (2026-12-26)**: updated `M28.3` UI labels to `播控样式`, `播控配色`, `无界`, `跟随样式`, `自定义颜色` (`仅用于播放控制栏`), keeping all internal English IDs and storage keys unchanged. `TvHudColorTile._subtitleText()` now renders `当前：自定义颜色` (instead of `当前：自定义颜色 · 自定义`) for custom ARGB colours; presets keep `当前：自定义颜色 · 粉红色`.
* **Copy & arrow polish (2026-12-27, Piece B)**: renamed `'Color Picker'` → `'选择颜色'` (`tv_hud_color_tile.dart`), `'分段信息'` → `'章节'`, `'片段信息'` → `'空降助手'`, `'重载视频'` → `'重新加载'` (live stays `'刷新'`), `'完整设置'` → `'更多选项'` (`tv_hud_actions.dart`), `'按钮在时间条上方'` → `'按钮在进度条上方'` (`tv_hud_menu.dart`), and `'音质已变为'` → `'音质已切换为'` (`tv_hud_exo.dart`), keeping all enum identifiers and storage keys unchanged. Replaced Unicode `◀ ▶ ▲ ▼` in `编辑按钮`'s carried hint (`tv_hud_menu.dart`) with Material arrow `Icon`s inside a `Wrap` while keeping `TvPlayerHud.editorHintKey` on the leading `Text`.
* **`A 无界` & `M28.3` HUD polish + revisit notes (2026-12-27)**:
  * **Lighter & lower scrim (`lib/tv/tv_hud_style_cinema.dart`)**: softened `_hudScrimGradient` (`80% → 66% → 40% → 0%`, stops `[0.0, 0.45, 0.75, 1.0]`), lowered `minHeight` (`210 px` video / `170 px` live), reduced top feather padding (`min(48, 0.09 × height)`), and softened `_menuScrimGradient` (`92% → 86% → 45% → 0%`).
  * **Hide resting HUD behind `⋮` and `编辑按钮` (`lib/tv/tv_player_hud.dart`)**: `_showOverHud` accepts `hideHudWhileOpen` (true for `_openMenu()` / `_openEditor()`, false for `_openStylePicker()` live preview), keeping the HUD mounted inside `Opacity(0.0)` so paint is skipped with zero `saveLayer` and without replaying entrance motion or losing `_menuButtonFocusNode`.
  * **Plain `画质` button label (2026-12-27)**: per the user's decision (since `播放信息` already covers decoded resolution and frame rate), removed `TvExoHudText.qualityLabel`, `_TvHudExo._qualityLabel`, and `TvExoTouch.liveQualityLabel`, reverted the `M20.14` pick 2 hook in `lib/pages/live_room/widgets/bottom_control.dart` back to plain `Text(quality.desc, ...)`, and removed `test/tv_live_quality_label_test.dart` so TV video, TV live, and phone live all display only the selected quality name without any `· <res/fps>` suffix.
  * **Hide upstream thin bottom bar (`lib/tv/tv_player_hud.dart`, `lib/plugin/pl_player/view/view.dart`, `docs/tv/ARCHITECTURE.md`)**: added `TvPlayerHud.hidesBottomBar` (`TvPlatform.isTv && _overlayOpen.value`, tracking `_hudVisible || _tvDialogOpen > 0`) and hooked `|| TvPlayerHud.hidesBottomBar` into `pl_player/view/view.dart`'s thin bar `Obx`.
  * **Lift soft subtitles (`lib/tv/tv_hud_style.dart`, `lib/tv/tv_hud_style_cinema.dart`, `lib/tv/tv_player_hud.dart`)**: added `subtitleLiftPadding` (`236` for `无界`, raised from `190` after `<physical-tv>` check on `ba559f000` showed slight overlap/dimming at the title row's scrim feather; `140` for `经典`), temporarily raising `subtitlePaddingB` while the fullscreen HUD is open with soft subtitles on (`vttSubtitlesIndex != 0`) without lowering a higher user value, updating live on style preview/commit, and restoring on HUD hide, exit fullscreen, or dispose.
  * **Revisit notes (`docs/tv/HUD_STYLES.md` §4.1, `docs/tv/PLAN.md`)**: saved tweaks for `C 监看`, `B 质感`, `D 浮岛`, and `J 波普`, updated-drawing prerequisite, and proposed moving `B 质感` ahead of `D 浮岛`.
* **Verification**: `./tool/tv_patch.sh status` (39/39 applied), `./tool/agents_sync.sh --check`, `./tool/privacy_check.sh --range origin/claude/tv-m28-2-cinema-hud`, `flutter analyze --no-pub --no-fatal-infos lib test` (0 errors, 0 warnings, 66 infos — 0 in `lib/tv`), and full CI Dart test suite (`837/837` passed). Kotlin tests not run (no Kotlin/Gradle changes).
* **Next**: quick `<physical-tv>` visual re-check of the lighter scrim, hidden HUD behind menu/editor, hidden thin bar, lifted subtitles, quality text, and picker polish, then stop for the user's look on PR #215 / PR #216 before `M28.4` or release.

### [2026-12-28] Milestone M28 (Task `M28.3`): Approved & Merged `origin/main` (PR #216)

* **Status**: ✅ Done 2026-12-28 (PR #216, retargeted to `main` after PR #215 merged at `c97364dd0`).
* **Visual Verification & Approval**:
  * The 3 saved `f9c4ea220` `<physical-tv>` captures (`01-video-hud.png`, `02-video-info.png`, `03-live-hud.png`) were visually verified clean (`画质 1080P60` / `画质 超清` without `· res/fps`, lighter `无界` scrim, crisp `播放信息 · ExoPlayer`).
  * The user approved merging PR #215 and PR #216 with the current `A 无界` look as the base; `M28.4+` and the revisit ideas recorded in [`HUD_STYLES.md`](./HUD_STYLES.md) §4.1 (including bottom-anchored option dialogs, build order tweak, and `C`/`B`/`D`/`J` notes) remain deferred.
* **Merge**: merged `origin/main` (`c97364dd0`), preserving `M20.15`/`M20.16`/`M20.20`/`M20.21` and all `M28.3` changes (resolving doc-only conflicts in `docs/tv/ARCHITECTURE.md` and `docs/tv/PROGRESS.md`).
* **Next**: merge PR #216; `M28.4+` waits for the user's go-ahead and updated concept drawings.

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
