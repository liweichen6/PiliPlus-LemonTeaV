# PiliPlus-LemonTeaV: TV Porting & Optimization Progress Log

This document holds the task status matrix for the unarchived milestones in [`docs/tv/PLAN.md`](./PLAN.md) and links to each milestone's progress log. Split on 2026-12-28 by `M27.14` so parallel tasks stop colliding at one file's tail: new dated entries go in [`docs/tv/progress/`](./progress/) (`M<n>.md`, or `GENERAL.md` for Not Scheduled work), and closed milestones move to [`docs/tv/archive/`](./archive/).

> **Privacy & Sanitization Rule**: Never record LAN IP addresses/ports, local filesystem absolute paths, file-scheme URLs, local usernames, or device serials in this log or commit messages. Use relative paths and generic placeholders (`<vm-tv>`, `<physical-tv>`, `<phone>`, `<phone-2>`).

---

## Task Status Matrix

* Phases 1–4 (`M0`–`M10`, done), with their task logs, the metrics summary and the device log: [`archive/PROGRESS_M1-M10.md`](./archive/PROGRESS_M1-M10.md)
* Phase 5 (`M11`–`M19`, done): [`archive/PROGRESS_PHASE5_MATRIX.md`](./archive/PROGRESS_PHASE5_MATRIX.md)

### Repository maintenance

| Task | Status | Log |
| :--- | :--- | :--- |
| `Hook follow-up` | ✅ Done 2026-12-30. Check quoted prose, file arguments and signing paths. | [General](progress/GENERAL.md) |
| `Antigravity roles` | ✅ Done 2027-01-02. Desktop discovery and explicit `tools:` verified (caveat: platform-injected MCP/`manage_task`/`send_message` tools and `SessionStart` injection on `Workspace: "inherit"`). | [General](progress/GENERAL.md) |
| `Review workflow` | ✅ Done 2026-12-30; refined 2027-01-02. High/Medium block, Low disposition in `REVIEWS.md`, 2-round cap, dynamic sizing, and handoff note pruning. | [General](progress/GENERAL.md) |
| `Post privacy` | ✅ Done 2026-12-30. Check explicit repository flags and posts outside Git. | [General](progress/GENERAL.md) |
| `Codex dispatch` | Checks on demand and releases on explicit request only. | [General](progress/GENERAL.md) |
| `Codex port` | ✅ Done 2026-12-28. Review the hooks locally to activate them. | [General](progress/GENERAL.md) |

### Phase 6: Unarchived Milestones (`M21`, `M22`, `M28`, `M30`)

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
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
| **M28: New Looks for the TV Player's HUD** | — | `M28.1` | What the HUD Does, Apart From How It Looks | ✅ Done 2026-12-26 (PR #207; `<physical-tv>` 9/9 panels crisp, paired `F4` ABBA passed, guarded 4K DV seek passed; includes `M27.4` seek-rebuild item and `M27.15` widget-split item) | `tv_player_hud.dart`, `tv_hud_*.dart`, `test/tv_player_hud_test.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.2` | A 无界 | ✅ Done 2026-12-26 (PR #215; `F4`/`F8` TV gate passed; approved by user as base 2026-12-28) | `tv_hud_style_cinema.dart`, `tv_navigation.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.3` | `播控样式` and `播控配色` | ✅ Done 2026-12-28 (PR #216; `ea93474a4` TV check + `f9c4ea220` plain `画质` captures verified; user approved `A 无界` as base; §4.1 option dialogs tracked in `M28.11`) | `tv_hud_style_picker.dart`, `tv_hud_color_tile.dart`, `color_select.dart` (a hook) |
| **M28: New Looks for the TV Player's HUD** | — | `M28.11` | Bottom option dialogs for A 无界 | ✅ Done 2026-12-31 (PR #263, `17da9c6ad` TV check passed) | `HUD_STYLES.md` §4.1, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.4` | C 监看 | ✅ Done 2027-01-02 (PR #264, revised 监看 passed on `<physical-tv>` and the user approved it) | `tv_hud_style_timeline.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.5` | D 浮岛 | ✅ Done 2027-01-01 (PR #265). The user approved D1. Performance and the 1080p curve recheck passed. | `tv_hud_style_islands.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.6` | B 质感 | ✅ Done 2027-01-01. TV comparison, visual approval and curve and buffer recheck passed. PR #266. | `tv_hud_style_dock.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.7` | J 波普 | ✅ Done 2027-01-02 (PR #267, TV check passed 2027-01-01 and the user approved 波普) | `tv_hud_style_stickers.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.12` | Polish TV option lists | ✅ Done 2027-01-02 (PR #269, D-pad check passed in 质感 and 无界) | `lib/tv/`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.8` | A Preview Picture While Seeking | ✅ Done 2027-01-02 (PR #271; `<physical-tv>` passed across all 6 styles, 0 dropped / 0 skipped on 34 4K60 seeks, `RssFile +50.3 MiB` multi-seek / `−65.8 MiB` toggle off; R1 review fixes applied) | `lib/tv/tv_hud_seek_preview.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.13` | Aesthetic upgrade across the 5 new styles + `M28.8` follow-ups | ✅ Done 2027-01-02 (PR #272; `<physical-tv>` verified at `6b9b5057c`: 32/32 1080p captures clean with 0 errors, guarded 4K60 24-seek sanity passed with 0 guard stops / 0 skipped frames; `经典` untouched pending `M28.9`) | `lib/tv/tv_hud_*.dart`, `test/tv_hud_*_aesthetics_test.dart`, `<physical-tv>` |
| **M28: New Looks for the TV Player's HUD** | — | `M28.10` | 云视听小电视 HUD | Dropped by the user 2027-01-02 as redundant | — |
| **M28: New Looks for the TV Player's HUD** | — | `M28.9` | The End | ⏳ Planned (added 2026-12-25; ask the user before `经典` goes) | `lib/tv/`, `docs/tv/`, the READMEs |
| **M30: Agent Quality, Review and Repository Automation** | — | `M30.1` | Pin releases and check workflow commands | ✅ Done 2026-12-28. Archive options fixed 2026-12-29. | [Queued release rehearsal and hook tests](progress/M30.md) |
| **M30: Agent Quality, Review and Repository Automation** | — | `M30.2` | Independent code review | ✅ Done 2026-12-29 | [Required review scope and revision checks](progress/M30.md) |
| **M30: Agent Quality, Review and Repository Automation** | — | `M30.3` | Role discovery and generation | ✅ Done 2026-12-29 | [CLI discovery and sync tests](progress/M30.md) |
| **M30: Agent Quality, Review and Repository Automation** | — | `M30.4` | Model selection and quota-aware delegation | Routing corrected 2026-12-29 | [File and shell denials confirmed. Delegation remains open.](progress/M30.md) |
| **M30: Agent Quality, Review and Repository Automation** | — | `M30.5` | Device locking and blind analysis | ✅ Done 2026-12-29 | [Owner-only release and independent raw log analysis](progress/M30.md) |
| **M30: Agent Quality, Review and Repository Automation** | — | `M30.6` | Local verification records | ✅ Done 2026-12-29 | [Private check results and stale revisions](progress/M30.md) |
| **M30: Agent Quality, Review and Repository Automation** | — | `M30.7` | Checkpoint updates | ✅ Done 2026-12-29 | [Checkpoint recovery and board format](progress/M30.md) |
| **M30: Agent Quality, Review and Repository Automation** | — | `M30.8` | Archive closed milestones and check links and task IDs | ✅ Done 2026-12-29 | [Roadmap checks](./INDEX.md#roadmap-checks) |
| **M30: Agent Quality, Review and Repository Automation** | — | `M30.9` | Blind reviewer benchmark | ✅ Done 2026-12-29 | [Blind review results and usage](progress/M30.md) |
| **M30: Agent Quality, Review and Repository Automation** | — | `M30.10` | Focused handoff rehearsal | ✅ Done 2026-12-29. Milestone closed. | [Interrupted checkpoint recovery](progress/M30.md) |

Archived Phase 6 milestones (status rows and logs moved together under `M27.14` and `M30.8`):

* `M20` (`M20.1`–`M20.25`, closed 2026-12-28): [`archive/PROGRESS_M20.md`](./archive/PROGRESS_M20.md)
* `M23` (`M23.1`–`M23.2`, done 2026-12-09): [`archive/PROGRESS_M23.md`](./archive/PROGRESS_M23.md)
* `M24` (`M24.1`–`M24.3`, done 2026-12-22): [`archive/PROGRESS_M24.md`](./archive/PROGRESS_M24.md)
* `M25` (`M25.1`–`M25.5`, done 2026-12-21): [`archive/PROGRESS_M25.md`](./archive/PROGRESS_M25.md)
* `M26` (`M26.1`–`M26.2`, done 2026-12-22): [`archive/PROGRESS_M26.md`](./archive/PROGRESS_M26.md)
* `M27` (`M27.1`–`M27.22`, closed 2026-12-28): [`archive/PROGRESS_M27.md`](./archive/PROGRESS_M27.md)
* `M29` (`M29.1`, closed 2026-12-28): [`archive/PROGRESS_M29.md`](./archive/PROGRESS_M29.md)

---

### Not Scheduled

| Task | Status | Log |
| :--- | :--- | :--- |
| `NS-6` | ✅ Done by user decision 2026-12-30 (PR #255). All eight 动态照片 exports matched the standalone MP4 video and AAC tracks. Six HDR gain maps decoded. | [General](progress/GENERAL.md) |
| `NS-7` | Paused 2026-12-31 for `M28` while the phones are unavailable. All 2,142 decoded 动态照片 video frames match standalone MP4. PQ covers differ. Source comparison remains open. | [General](progress/GENERAL.md) |
| `NS-8` | Reported 2027-01-01. On a phone, video and audio lag briefly behind 弹幕 on long press to 3× and on release to 1×. TV behavior is unknown. | [General](progress/GENERAL.md) |

## Milestone Logs

* `M21` (Player Rules): [`progress/M21.md`](./progress/M21.md)
* `M22` (mpv Picture Quality): [`progress/M22.md`](./progress/M22.md)
* `M28` (New Looks for the TV Player's HUD): [`progress/M28.md`](./progress/M28.md)
* `M30` (Agent Quality, Review and Repository Automation): [`progress/M30.md`](./progress/M30.md)
* Cross-milestone Phase 6 planning, Not Scheduled (`NS-*`), copy polish & maintenance: [`progress/GENERAL.md`](./progress/GENERAL.md)

## Archived Logs

* Phases 1–4 (`M0`–`M10`): [`archive/PROGRESS_M1-M10.md`](./archive/PROGRESS_M1-M10.md)
* Phase 5 status matrix (`M11`–`M19`): [`archive/PROGRESS_PHASE5_MATRIX.md`](./archive/PROGRESS_PHASE5_MATRIX.md)
* `M11`–`M13`: [`archive/PROGRESS_M11-M13.md`](./archive/PROGRESS_M11-M13.md)
* `M14`–`M16`: [`archive/PROGRESS_M14-M16.md`](./archive/PROGRESS_M14-M16.md)
* `M17`: [`archive/PROGRESS_M17.md`](./archive/PROGRESS_M17.md)
* `M18`: [`archive/PROGRESS_M18.md`](./archive/PROGRESS_M18.md)
* `M19`: [`archive/PROGRESS_M19.md`](./archive/PROGRESS_M19.md)
* `M20`: [`archive/PROGRESS_M20.md`](./archive/PROGRESS_M20.md)
* `M23`: [`archive/PROGRESS_M23.md`](./archive/PROGRESS_M23.md)
* `M24`: [`archive/PROGRESS_M24.md`](./archive/PROGRESS_M24.md)
* `M25`: [`archive/PROGRESS_M25.md`](./archive/PROGRESS_M25.md)
* `M26`: [`archive/PROGRESS_M26.md`](./archive/PROGRESS_M26.md)
* `M27`: [`archive/PROGRESS_M27.md`](./archive/PROGRESS_M27.md)
* `M29`: [`archive/PROGRESS_M29.md`](./archive/PROGRESS_M29.md)
