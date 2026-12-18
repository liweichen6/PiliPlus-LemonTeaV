# PiliPlus-LemonTeaV: TV Porting & Optimization Progress Log

This document tracks the task-by-task execution progress of [`docs/tv/PLAN.md`](./PLAN.md). Every completed task updates this file and is committed atomically.

> **Privacy & Sanitization Rule**: Never record LAN IP addresses/ports, local filesystem absolute paths, file-scheme URLs, local usernames, or device serials in this log or commit messages. Use relative paths and generic placeholders (`<vm-tv>`, `<physical-tv>`).

---

## Task Status Matrix

### Phase 1: Foundation & Initial TV Port (Milestones 0–6) — Completed

| Milestone | Epic | Task ID | Task Title | Status | Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M0: Docs** | Epic 0.1 | `0.1.1` | Create `docs/tv/` Planning Suite | ✅ Done | `da93d93b2` |
| **M1: Platform** | Epic 1.1 | `1.1.1` | Implement `TvBridge.kt` & Leanback Manifest | ✅ Done | `198612d11` |
| **M1: Platform** | Epic 1.2 | `1.2.1` | Create `lib/tv/tv_platform.dart` (Hive seeding + Soft-keyboard gate) | ✅ Done | `c6d8e2c16` |
| **M1: Platform** | Epic 1.2 | `1.2.2` | Support Wired Ethernet in `ConnectivityUtils.isWiFi` | ✅ Done | `35ceaa5c3` |
| **M2: Focus** | Epic 2.1 | `2.1.1` | Implement `lib/tv/tv_navigation.dart` (`TvFocusTraversalPolicy` + `RenderBox` introspection) | ✅ Done | `2b51b7b32` |
| **M2: Focus** | Epic 2.2 | `2.2.1` | Add `TvNavigationObserver` (Focus restore + Login QR auto-tab) | ✅ Done | `540aaa9f5` |
| **M2: Focus** | Epic 2.2 | `2.2.2` | Wire `TvPlatform` & `TvNavigation` into `lib/main.dart` | ✅ Done | `d053ad2e5` |
| **M3: Patches** | Epic 3.1 | `3.1.1` | Create `lib/scripts/tv_gesture_detector.patch` | ✅ Done | `643893b9c` |
| **M3: Patches** | Epic 3.1 | `3.1.2` | Create `lib/scripts/tv_radio_group.patch` | ✅ Done | `e6990d48e` |
| **M3: Patches** | Epic 3.1 | `3.1.3` | Create `lib/scripts/material/tv_ink_well.patch` & `lib/scripts/tv_ink_well.patch` | ✅ Done | `fffaee51a` |
| **M3: Patches** | Epic 3.2 | `3.2.1` | Register TV patches in `patch.ps1` and add `tool/tv_patch.sh` | ✅ Done | `142f5ae6d` |
| **M4: Player HUD** | Epic 4.1 | `4.1.1` | Implement `lib/tv/tv_player_hud.dart` with controller auto-discovery | ✅ Done | `cbf030b75` |
| **M4: Player HUD** | Epic 4.1 | `4.1.2` | Add 4-line `TvPlayerHud` hook in `player_focus.dart` | ✅ Done | `e65f57eb4` |
| **M5: CI & Verify** | Epic 5.1 | `5.1.1` | Update `.github/workflows/` to sync `lemonteaau/PiliPlus` & build Android APKs | ✅ Done | `758b6fa5b` |
| **M5: CI & Verify** | Epic 5.2 | `5.2.1` | Add TV widget tests (`test/tv_navigation_test.dart`) & verify full build | ✅ Done | `9da6200ed` |
| **M6: D-Pad Perf** | Epic 6.1 | `6.1.1` | Document Milestone 6 D-pad performance hardening plan in `docs/tv/` | ✅ Done | `42592887e` |
| **M6: D-Pad Perf** | Epic 6.1 | `6.1.2` | Harden `TvFocusTraversalPolicy` & `TvNavigation` for high-frequency D-pad input | ✅ Done | `f5cf58d8e` |
| **M6: D-Pad Perf** | Epic 6.1 | `6.1.3` | Add rapid D-pad stress & zero-rebuild tests and verify on dual TV devices | ✅ Done | `5cf4d5713` |

---

### Phase 2: TV Control Layer Optimization & Verification (Milestones M1–M5) — Completed

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M1: Nav Opt** | Epic M1.1 | `M1.1` | Opposite Half-Plane Spatial Candidate Pre-Filtering (F2) | ✅ Done | `lib/tv/tv_navigation.dart` |
| **M1: Nav Opt** | Epic M1.1 | `M1.2` | Bounded Micro-Action Candidate Filtering (F3) | ✅ Done | `lib/tv/tv_navigation.dart` |
| **M1: Nav Opt** | Epic M1.1 | `M1.3` | Single-Pass Reading-Order Min-Element Search (F4) | ✅ Done | `lib/tv/tv_navigation.dart` |
| **M1: Nav Opt** | Epic M1.2 | `M1.4` | Idle Frame Callback Stationary Caching & Painter Connection (F1) | ✅ Done | `lib/tv/tv_navigation.dart` |
| **M1: Nav Opt** | Epic M1.2 | `M1.5` | Static Patch Key Handler in `tv_gesture_detector.patch` (F5) | ✅ Done | `lib/scripts/tv_gesture_detector.patch` |
| **M2: HUD & Bridge** | Epic M2.1 | `M2.1` | Root `Obx` Elimination & Modern `PopScope` Migration (F6) | ✅ Done | `lib/tv/tv_player_hud.dart` |
| **M2: HUD & Bridge** | Epic M2.2 | `M2.2` | Virtual Seek Target Accumulator with Multipliers (F7) | ✅ Done | `lib/tv/tv_player_hud.dart` |
| **M2: HUD & Bridge** | Epic M2.3 | `M2.3` | TV Modal Dialog Consolidation & Key Handler Deduplication (F8) | ✅ Done | `lib/tv/tv_player_hud.dart` |
| **M2: HUD & Bridge** | Epic M2.3 | `M2.4` | Memory-Safe `TvBridge.kt` using `WeakReference<Activity>` (F9) | ✅ Done | `android/.../TvBridge.kt` |
| **M4: Test & Bench** | Epic M4.1 | `M4.1` | Deterministic Traversal Latency Benchmark (<50ms/step) & Single-Pass RenderBox (F13) | ✅ Done | `test/tv_navigation_test.dart` |
| **M4: Test & Bench** | Epic M4.1 | `M4.2` | Idle Frame Callback Post-Frame Skip & Immediate Repaint Invariants (F14) | ✅ Done | `test/tv_navigation_test.dart` |
| **M4: Test & Bench** | Epic M4.2 | `M4.3` | 10-Foot Player HUD Automated Test Suite (F15) | ✅ Done | `test/tv_player_hud_test.dart` |
| **M3: Docs & Hygiene** | Epic M3.1 | `M3.1` | Living Documentation Update (`PLAN.md`, `ARCHITECTURE.md`, `PROGRESS.md`) (F11) | ✅ Done | `docs/tv/*` |
| **M3: Docs & Hygiene** | Epic M3.2 | `M3.2` | Patch Revert Discipline, Atomic Git Commits & Sanitization (F12) | ✅ Done | Git history on `main` |
| **M5: Dual Device** | Epic M5.1 | `M5.1` | Dual-Device Release APK Build & Live Verification (`<vm-tv>`, `<physical-tv>`) (F16) | ✅ Done | Android APK / Devices |
| **M5: Dual Device** | Epic M5.2 | `M5.2` | Privacy Sanitization Verification Audit (F17) | ✅ Done | Repository |
| **Release & Docs** | Epic M5.3 | `M5.3` | Point In-App Update Check & `sourceCodeUrl` to `liweichen6/PiliPlus-LemonTeaV` | ✅ Done | `bf0f3af54` |
| **Release & Docs** | Epic M5.3 | `M5.4` | Set `applicationId` to `com.lemontea.piliplus.tv` & Launcher Label to `PiliPlus TV` | ✅ Done | `f00bddcc7` |
| **Release & Docs** | Epic M5.3 | `M5.5` | Add Upstream Sync & Local Build Guide to `docs/tv/` and Update Bilingual Root READMEs | ✅ Done | `docs/tv/*`, `README*.md` |

---

### Phase 3: Post-Release Regression Investigation, Remediation & Audit (Milestones M6–M9) — Completed

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M6: Focus & Popup Remediation** | Epic M6.1 | `M6.1` | Root-Cause Investigation, Commit Provenance & Collateral Impact Analysis (`switchAccountDialog`, `Slider`, `SelectDialog`, `PopupListTile`) | ✅ Done | `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (`20ff9e72d`) |
| **M6: Focus & Popup Remediation** | Epic M6.2 | `M6.2` | Fix `MediaQuery` Wrapping Order in `TvNavigation` (`lib/tv/tv_navigation.dart`, Zero Diff in `lib/main.dart`) | ✅ Done | `lib/tv/tv_navigation.dart` (`20ff9e72d`) |
| **M6: Focus & Popup Remediation** | Epic M6.2 | `M6.3` | Self-Contained `showMenu(..., requestFocus: false)` Focus Promotion & Popup Focus-Ring Tracking in `TvNavigation` (`lib/tv/tv_navigation.dart`, Zero Diff in `popup_menu.patch`) | ✅ Done | `lib/tv/tv_navigation.dart` (`20ff9e72d`) |
| **M6: Focus & Popup Remediation** | Epic M6.3 | `M6.4` | Strengthen Automated Regression Tests (`MyApp._builder` Hierarchy, `switchAccountDialog`, `SliderDialog` & `showMenu`) | ✅ Done | `test/tv_navigation_test.dart` (`20ff9e72d`) |
| **M6: Focus & Popup Remediation** | Epic M6.4 | `M6.5` | Patch Verification, Live TV Validation (`<vm-tv>`) & Revert Discipline | ✅ Done | Android APK / `<vm-tv>` (`20ff9e72d`) |
| **M7: Offscreen Focus, Rapid D-Pad & Hold 3x Speed** | Epic M7.1 | `M7.1` | Root-Cause Analysis & Milestone Planning (`MinePage` Offscreen Focus, Rapid D-Pad Freeze, Hold-Select 3x Speed) | ✅ Done | `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (`1658c011e`) |
| **M7: Offscreen Focus, Rapid D-Pad & Hold 3x Speed** | Epic M7.2 | `M7.2` | Offscreen `PageView` / `TabBarView` / `KeepAlive` Focus Isolation & User-Scrollable-Only `ensureVisible` | ✅ Done | `lib/tv/tv_navigation.dart` (`1658c011e`) |
| **M7: Offscreen Focus, Rapid D-Pad & Hold 3x Speed** | Epic M7.2 | `M7.3` | Frame-Guaranteed Traversal Unlock & Immediate Focus-Ring Sync for Rapid Discrete D-Pad Presses | ✅ Done | `lib/tv/tv_navigation.dart` (`1658c011e`) |
| **M7: Offscreen Focus, Rapid D-Pad & Hold 3x Speed** | Epic M7.3 | `M7.4` | Hold D-Pad Enter/Select for 3x Temporary Playback Speed in `TvPlayerHud` | ✅ Done | `lib/tv/tv_player_hud.dart` (`1658c011e`) |
| **M7: Offscreen Focus, Rapid D-Pad & Hold 3x Speed** | Epic M7.4 | `M7.5` | Automated Regression Tests, Live `<vm-tv>` Verification & Patch Revert Discipline | ✅ Done | `test/tv_navigation_test.dart`, `test/tv_player_hud_test.dart` (`1658c011e`) |
| **M8: TV Layer Review & Doc Sync** | Epic M8.1 | `M8.1` | Comprehensive Code & Architectural Audit of Tier 1–3 TV Layer (`docs/tv/REVIEW.md`) | ✅ Done | `docs/tv/REVIEW.md` (`05fb31da1`) |
| **M8: TV Layer Review & Doc Sync** | Epic M8.2 | `M8.2` | Remediate Documentation Drift Across `docs/tv/*` & Bilingual Root `README*.md` | ✅ Done | `docs/tv/*`, `README*.md` (`05fb31da1`) |
| **M9: Second-Layer Comment & `MiniScaffold` Focus** | Epic M9.1 | `M9.1` | Root-Cause Analysis & Collateral `MiniScaffold` Impact Plan (`评论详情`, `对话列表`, Inline Panels) | ✅ Done | `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (`e47b32395`) |
| **M9: Second-Layer Comment & `MiniScaffold` Focus** | Epic M9.2 | `M9.2` | Self-Contained `BottomSheetLayout` Occlusion Isolation, Opening Promotion & Focus Restoration (`lib/tv/tv_navigation.dart`) | ✅ Done | `lib/tv/tv_navigation.dart` (`eb746dd8f`) |
| **M9: Second-Layer Comment & `MiniScaffold` Focus** | Epic M9.3 | `M9.3` | Automated Regression Tests for Multi-Layer `MiniScaffold` Sheets (`test/tv_navigation_test.dart`) | ✅ Done | `test/tv_navigation_test.dart` (`eb746dd8f`) |
| **M9: Second-Layer Comment & `MiniScaffold` Focus** | Epic M9.4 | `M9.4` | Live `<vm-tv>` Verification, Documentation Sync (`C22`) & Patch Revert Discipline | ✅ Done | `docs/tv/*`, `README*.md`, `<vm-tv>` |
| **M9: Second-Layer Comment & `MiniScaffold` Focus** | Epic M9.5 | `M9.5` | Embedded Comment Actions (`R7`), Async/Delayed Sheets, Zero-Focusable Sheets & Route PopScope Tracking | ✅ Done | `lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart` |
| **M9: Second-Layer Comment & `MiniScaffold` Focus** | Epic M9.5 | `M9.6` | Restore F2 Dual-Target Opposite Half-Plane Candidate Culling & Target Viewport Clamping Refinement | ✅ Done | `lib/tv/tv_navigation.dart` (`c663e8ff8`) |

---

### Phase 4: Unified Modal Focus Layer Model & Code Review Remediation (Milestone M10) — Completed

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.1 | `M10.1` | Root-Cause Analysis (`🎉 发现新版本` `SmartDialog` outside `Navigator`) & Unified `_TvFocusLayerStack` Design | ✅ Done | `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (`d12e992e0`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.1 | `M10.2` | TV Layer Code Review & Findings Triage (`R8`–`R20`) | ✅ Done | `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (`d12e992e0`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.2 | `M10.3` | Player HUD Fixes: Nested Pill Focus, Long Episode List Autofocus, Stale Play/Pause Label, Separate Play/Pause Keys (`R8`, `R10`–`R12`) | ✅ Done | `lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart` (`d3faa0f0c`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.2 | `M10.4` | Use the Scaled Root View Size in the Viewport Check (`R9`) | ✅ Done | `lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart` (`ffae2ef3f`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.3 | `M10.5` | Focus-Layer Core + Generic `_OverlayFocusLayer` Provider (Promotion, Occlusion, Restoration; O(1) No-Layer Path) | ✅ Done | `lib/tv/tv_focus_layers.dart`, `lib/tv/tv_navigation.dart` (`eef4f1f7e`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.3 | `M10.6` | `SmartDialog` Regression Tests with Real `FlutterSmartDialog` Harness | ✅ Done | `test/tv_navigation_test.dart` (`eef4f1f7e`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.3 | `M10.7` | Live `<vm-tv>` Verification (`设置 → 关于 → 版本`, Review Fixes at `uiScale` `1.0` / `0.8`) | ✅ Done | Android APK / `<vm-tv>` (`3c940cf95`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.4 | `M10.8` | Consolidation I: Migrate M6 Popup-Route Promotion → `_RouteFocusLayer` | ✅ Done | `lib/tv/tv_focus_layers.dart`, `lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart` (`dcf925548`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.4 | `M10.9` | Consolidation II: Per-Frame Sheet Cost (`R13`) and Typed Sheet Check (`R15`) — **migration of M9 onto the stack deferred** | ✅ Done (`R13`, `R15`) | `lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart` (`3f894408b`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.5 | `M10.10` | Smaller Cleanups (`R14`, `R16`–`R20`, open `R2` / `R3` / `R5` item 4) | ✅ Done | `lib/tv/tv_navigation.dart`, `lib/tv/tv_player_hud.dart`, `lib/tv/tv_platform.dart`, `test/tv_navigation_test.dart`, `test/tv_player_hud_test.dart`, `docs/tv/*`, `README*.md` (`bad5fddc4`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.5 | `M10.11` | Documentation Sync (`C23`, `R8`–`R20`, `ARCHITECTURE.md` Corrections) & Release Hygiene | ✅ Done (one `M10.8` regression found on the device and fixed) | `docs/tv/*`, `README*.md`, `lib/tv/tv_focus_layers.dart`, `test/tv_navigation_test.dart` (`9bb027680`, `75edded59`, `3a169e16a`) |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.5 | `M10.12` | Post-Implementation Review Fixes (`R21`–`R24`) | ✅ Done | `lib/tv/tv_focus_layers.dart`, `lib/tv/tv_player_hud.dart`, `test/tv_navigation_test.dart`, `test/tv_player_hud_test.dart` |
| **M10: Focus Layers, `SmartDialog` & Review Fixes** | Epic M10.5 | `M10.13` | Fewer Upstream Merge Conflicts (Fork-Only `tv-sync-build.yml`, One-Line Connectivity Hook) | ✅ Done | `.github/workflows/`, `lib/utils/connectivity_utils.dart`, `lib/tv/tv_platform.dart`, `test/tv_navigation_test.dart`, `docs/tv/*` |

---

### Phase 5: Playback Stability, CI Checks, Focus Engine & Player HUD (Milestones M11–M19) — In Progress

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M11: TV Checks in CI** | Epic M11.1 | `M11.1` | TV Checks Workflow (`tv-checks.yml`: Patches, TV Analyze, TV Tests) | ✅ Done | `.github/workflows/tv-checks.yml` (`169a7434a`, `5b1168331`) |
| **M11: TV Checks in CI** | Epic M11.1 | `M11.2` | Release Gate in `tv-sync-build.yml` | ✅ Done | `.github/workflows/tv-sync-build.yml` (`169a7434a`) |
| **M11: TV Checks in CI** | Epic M11.1 | `M11.3` | Verification (a Failing Test Blocks Merge and Release) & Docs | ✅ Done (branch protection on `main` is a user action) | `docs/tv/*` (`4e4284b05`, `64c0b6983`); branch protection on `main` (user) |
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
| **M18: Playback Performance on ExoPlayer** | Epic M18.2 | `M18.3` | Start-Up and Seeking on ExoPlayer | 🔄 In progress (since 2026-12-13, the user's call as `M18.5` closed; only if from `M18.2`'s gate, 2026-12-12: if the starts still miss the bar after `M18.5`; the start at a resume position missed it in `M18.5`'s second check; the trace session 2026-12-13 put the waits in the ripper's pieces, and a third copy for silent pieces was built the same day; connections opened ahead at a resume start built and checked 2026-12-14, a little sooner; the play API's own node in a resume start's race built the same day, and on the TV every start away from 0:00 came sooner and the stalls fell to none, while 4K played 0.8 s later; the first 64 KiB passed on as they arrive built 2026-12-15; 4K's later start traced the same day to the ripper's loop thread waiting for a core on a full TV, and the loop and the writes to the player put ahead of the reads; the probe's copies sent at once the same day; on the TV the same day 4K was ready 0.6 s sooner and the resume start 0.3 s quicker, with the ripper's writes still waiting behind its loop; the writes to the player taken off the loop the same day; a piece whose copies are all silent moved on after 2 s, 2026-12-16; on the TV the writes off the loop made 4K ready 0.8 s sooner and left almost nothing held unwritten, while the resume start waited on the CDN instead; a probe of 128 KiB the same day; on the TV the player let go of its first load as soon as direct, while the resume start's new connections to the play API's node sat silent; connections to that node opened while the index is read, the same day; the code review's ripper fixes the same day, and a switch of quality whose old session serves until the player moves; on the TV the switch's load errors went to none, and the warm-ups halved the new connections at a resume start without bringing its first frame sooner; nodes waiting on an answer left out of a start's pieces the same day; on the TV the same day neither build stalled and the resume start's slow tail went, but its usual first frame came about 0.4 s later, which a start's pieces grown with fewer nodes may explain; their size put back the same day; on the TV 2026-12-17 the size was back and the rule kept, the first frame still 0.16 s later than before PR 136 and not shown to be its cost, and the stalls on the trial piece gone; on the TV 2026-12-17 the starts met `M18.2`'s bar at the median, the resume start +0.64–0.74 s and 4K playing +0.69–0.81 s against direct, with 2 of 9 resume starts and 1 of 4 4K starts over 1 s; closing it is the user's call) | `TvExoPlayer.kt`, `lib/tv/tv_exo_player.dart`, `TvRipperProxy.kt`, `TvRipperHosts.kt` |
| **M18: Playback Performance on ExoPlayer** | Epic M18.2 | `M18.4` | Fewer UI Frames While a Video Plays | ⛔ Dropped 2026-12-12 (`M18.2`'s gate, the user's call) | `lib/tv/*` |
| **M18: Playback Performance on ExoPlayer** | Epic M18.2 | `M18.5` | The Thread Ripper's Load (the Proxy in Its Own Isolate; One Kotlin Service Since 2026-12-12) | ✅ Done 2026-12-13, the user's call, with UI p90 and 4K's D-pad at the line (in Kotlin since 2026-12-12, the user's choice at `M18.2`'s gate; step 1 done in `M17.5a`; M18's main piece since 2026-12-08, the user's yes; the spike measured on `<physical-tv>` 2026-12-09; step 2 decided by the user 2026-12-09, levels unchanged; the build started 2026-12-12: hosts, automatic concurrency, the engine, the loopback server and the Dart side done; the device check measured 2026-12-12: the UI's thread back, the downloads slower than the Dart's; the connections, pieces and queue fixed the same day; the device check again the same day: the bar met on frames, the main thread, rebuffers, 4K60, 4K's start and 1080p, missed narrowly on the ripper's CPU, UI p90 and 4K's D-pad while the buffer fills, and on the pipeline and the start at a resume position; the user chose to tune the fill first, built the same day; the third check: the ripper under 0.3 of a core, UI p90 and 4K's D-pad each under the bar in one of two runs; the user chose to cut the ripper's cost per MiB first (2026-12-13), built the same day; the fourth check: 10–14 % less CPU per MiB on the TV, the bar as in the third; the user closed it 2026-12-13) | `TvRipper*.kt`, `lib/services/thread_ripper/`, `pl_player/controller.dart` (the hooks), `video_settings.dart` (one line) |
| **M18: Playback Performance on ExoPlayer** | Epic M18.2 | `M18.6` | Live Acceleration in the Shared Ripper | ⏳ Planned (added 2026-12-08, the user's yes; after `M18.5`; a benchmark on `<physical-tv>` first) | `lib/services/thread_ripper/`, `TvLiveAccel.kt`, `TvExoPlayer.kt`, `lib/tv/tv_exo_live_source.dart` |
| **M18: Playback Performance on ExoPlayer** | Epic M18.3 | `M18.7` | Device Pass, Soak and Docs (`M18.6` until 2026-12-08) | ⏳ Planned | `<physical-tv>`, `docs/tv/*`, `main` |

---

### Phase 6: Phones and Tablets, Player Rules, mpv Picture Quality and the Docs (Milestones M20–M25) — In Progress

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.1 | `M20.1` | What a Phone Needs, on Paper and on `<phone>` | ✅ Done (2026-12-04) | `docs/tv/M20_PHONE_STUDY.md`, `tool/tv_m20/phone_facts.sh`, `<phone>`, `tool/tv_codecs.sh` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.1 | `M20.2` | Spike on `<phone>` | ✅ Done (2026-12-05; an uncommitted `-Pdev` build; HDR 真彩 and 杜比视界 play in HDR; no window HDR calls, the user's call; pages, 画中画, 后台播放 and split screen work with stale-frame flaws; pinch zoom lags) | `<phone>`, `lib/plugin/pl_player/controller.dart` (uncommitted) |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.1 | `M20.3` | Decision Gate | ✅ Done (2026-12-05; ExoPlayer the default on phones; the rest as proposed; pinch zoom fixed per frame) | `docs/tv/PLAN.md` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.2 | `M20.4` | ExoPlayer by Choice, Not by TV | ✅ Done 2026-12-06 (in code 2026-12-05; 播放器内核, ExoPlayer by default on phones; a phone's fresh link and 降低画质 added 2026-12-06; checked on `<phone-2>` and `<physical-tv>` 2026-12-06) | `lib/tv/tv_exo_*.dart`, `lib/tv/tv_platform.dart`, hooks in `pl_player/controller.dart`, `header_control.dart`, `http/video.dart`, `video_settings.dart` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.2 | `M20.5` | The Video Layer on a Phone's Pages | ✅ Done (2026-12-06, in code; the stale frame covered, the layer let go under a page, the decoder kept on phones; merged with PR #80 after the pass on `<physical-tv>` and `<phone-2>`, checked on `<phone>` 2026-12-08) | `lib/tv/tv_exo_view.dart`, `lib/tv/tv_exo_player.dart`, `TvExoPlayer.kt` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.2 | `M20.6` | HDR on a Phone's Display, and the Words for It | ✅ Done (2026-12-06, in code; 本机 off the TV, the failure screen's taps, ExoPlayer's touch 画质, 解码格式 and 播放信息; the brightness boost studied, the user's call; merged with PR #80, checked on `<phone>` 2026-12-08) | `lib/tv/tv_exo_touch.dart`, `lib/tv/tv_exo_picks.dart`, `lib/tv/tv_exo_view.dart`, `lib/tv/tv_platform.dart`, a hook in `header_control.dart` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.2 | `M20.7` | What ExoPlayer Doesn't Do, on a Phone | ✅ Done (2026-12-06, in code; pinch zoom moves the layer every frame without resizing it, touch 画面比例, 截图's tap, mpv's entries marked; merged with PR #80 after the pass on `<physical-tv>` and `<phone-2>`, checked on `<phone>` 2026-12-08) | `lib/tv/tv_exo_view.dart`, `TvExoPlayer.kt`, `lib/tv/tv_exo_settings.dart`, hooks in `view.dart`, `bottom_control.dart`, `pl_player/controller.dart` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.3 | `M20.8` | Tests, Device Pass and Docs | 🔄 In progress (the cloud parts done 2026-12-06: CI checks every changed upstream file, the docs for phones; a device pass on `<physical-tv>` and `<phone-2>` and the user's pinch zoom passed the same day, with black behind the video; the pass on `<phone>` 2026-12-08, with the picture back at once after Home and the fullscreen 画质 on ExoPlayer's sheet fixed and checked there; the user's use for some days remains; two items of the bar that no pass had run on a phone, a pause past the link's deadline and a refused host recovering, found 2026-12-16 and moved into `M18.7`'s phone run the same day, the user's pick, with `S19`'s tablet dropped) | `test/tv_exo_*_test.dart`, `.github/workflows/tv-checks.yml`, `<phone>`, `<physical-tv>`, `docs/tv/*` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.4 | `M20.9` | The App's Name and Package | ✅ Done (2026-12-05; the user's pick: keep `PiliPlus TV` and `com.lemontea.piliplus.tv`; nothing renamed) | `android/app/build.gradle.kts`, `string.xml`, the workflows, `tool/tv_m17/`, docs |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.5 | `M20.10` | A Paused Video Jumps Ahead After Another App | ⏳ Planned (recorded 2026-12-17 from the user's phone use; likely Media3 dropping `M20.8`'s seek on a new surface while paused; when it runs is the user's call) | `TvExoEngine.kt` (`bind`), `TvExoRules.kt`, `<phone>` |
| **M20: ExoPlayer on Phones and Tablets** | Epic M20.5 | `M20.11` | 音量均衡's 标准 and 高动态, Heard on a Phone | ⏳ Planned (recorded 2026-12-17 from the user's phone use; a change reaches only the next open on a phone, among three causes to check; when it runs is the user's call) | `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_touch.dart`, `TvExoAudio.kt`, `<phone>` |
| **M21: Player Rules** | — | `M21.1` | Where Upstream Assumes One Player | ✅ Done 2026-12-06, on paper ([`M21_PLAYER_STUDY.md`](./M21_PLAYER_STUDY.md)) | `docs/tv/M21_PLAYER_STUDY.md`, `docs/tv/PLAN.md` |
| **M21: Player Rules** | — | `M21.2` | Decision Gate | ⏳ Planned (M21 moved after M22 by the user, 2026-12-10; seven questions in the study's §9 and the heap's; question 4 and the heap decided 2026-12-10, built as `M21.6` and `M21.7`; the rest, with rules the user sets, in `PLAN.md`'s notes; the stable player has the user's yes since 2026-12-08, to confirm here) | `docs/tv/PLAN.md` |
| **M21: Player Rules** | — | `M21.3` | The Swap | 🔄 In progress (`TvExoPlayer.kt` split by concern, with no change in behaviour, done 2026-12-09 with its device check on `<physical-tv>` and `<phone-2>`; the swap only after `M21.2`) | `lib/tv/`, `pl_player/controller.dart` (a hook), `TvExoPlayer.kt` and the new `TvExoEngine.kt`, `TvExoSurfaceHost.kt`, `TvExoCodecProbe.kt` |
| **M21: Player Rules** | — | `M21.4` | Presets, Try Once and the Quality List | ⏳ Planned (only after `M21.2`) | `lib/tv/`, `lib/tv/tv_exo_qualities.dart`, `video_settings.dart`, `header_control.dart` |
| **M21: Player Rules** | — | `M21.5` | Device Pass, M22's Preset on the TV, and Docs | ⏳ Planned (the TV's preset from `M22.4` since 2026-12-10) | `<physical-tv>`, `<phone>`, `docs/tv/*` |
| **M21: Player Rules** | — | `M21.6` | 仍要尝试 for Every Refused Stream | ✅ Done 2026-12-10, in code (ahead of M21's place, the user's ask) | `TvExoRules.kt`, `lib/tv/tv_exo_support.dart`, `lib/tv/tv_exo_picks.dart` |
| **M21: Player Rules** | — | `M21.7` | ExoPlayer's Buffer Defaults From the Heap | ✅ Done 2026-12-10, in code (ahead of M21's place, the user's ask) | `lib/tv/tv_exo_settings.dart`, `lib/tv/tv_platform.dart` |
| **M22: mpv Picture Quality** | — | `M22.1` | The Render Size, and What libmpv Has | ⏳ Planned (added 2026-11-30; after M18 and M24, and since 2026-12-10 before M21, the user's order; waits on the user's research) | `<phone>`, media_kit (read), an uncommitted spike |
| **M22: mpv Picture Quality** | — | `M22.2` | The User's Research and the Presets (Discussion Gate) | ⏳ Planned (the user's research and decisions) | `docs/tv/PLAN.md` |
| **M22: mpv Picture Quality** | — | `M22.3` | Build | ⏳ Planned (only after `M22.2`) | `lib/scripts/` (a media_kit patch), `pl_player/controller.dart`, `assets/shaders/`, `video_settings.dart` |
| **M22: mpv Picture Quality** | — | `M22.4` | Docs | ⏳ Planned (the TV's preset moved into `M21.5` on 2026-12-10) | `docs/tv/*` |
| **M23: Dead Links Answered at Once, and the Impeller Check** | — | `M23.1` | A Dead Link Answered at Once | ✅ Done 2026-12-09 (in code with tests; on `<physical-tv>` a dead link through the ripper stops the picture 6–7 s when the buffer runs out, from about 2 min 10 s; on `<phone-2>` 5.7 s under ExoPlayer, and under mpv the picture freezes for good, as upstream leaves it) | `lib/services/thread_ripper/range_proxy.dart`, `test/thread_ripper*_test.dart`, `<physical-tv>` |
| **M23: Dead Links Answered at Once, and the Impeller Check** | — | `M23.2` | The App Under Impeller (Spike and Decision Gate) | ✅ Done 2026-12-09 (Impeller on Vulkan on `<physical-tv>`, `<phone-2>` and `<phone>`, nothing broken; HDR 真彩 and 杜比视界 unchanged on `<phone>`; on the TV faster and at about half the memory, up to 4K 杜比视界; the user chose Impeller, `EnableImpeller=true` since 2026-12-09) | `AndroidManifest.xml`, `CLAUDE.md`, `<physical-tv>`, `<phone>`, `<phone-2>` |
| **M24: The Docs Brought Up to Date** | — | `M24.1` | What No Longer Holds (Discussion Gate) | ⏳ Planned (added 2026-12-08; after M18, the user's ask) | `docs/tv/*`, `README*.md`, `CLAUDE.md`, `.claude/skills/` |
| **M24: The Docs Brought Up to Date** | — | `M24.2` | Archive and Reorganize | ⏳ Planned (`S18`, moved here 2026-12-08) | `docs/tv/archive/`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` |
| **M24: The Docs Brought Up to Date** | — | `M24.3` | The Live Docs Brought Up to Date | ⏳ Planned | `docs/tv/*`, `README*.md`, `CLAUDE.md`, `.claude/skills/` |
| **M25: Upstream's New `main` and Flutter 3.50** | — | `M25.1` | The Gate for Flutter 3.50 (on Paper) | ⏳ Planned (added 2026-12-16, the user's pick: after M18 and before M24) | `docs/tv/PLAN.md` |
| **M25: Upstream's New `main` and Flutter 3.50** | — | `M25.2` | The Merge and the Patches on 3.50 | ⏳ Planned | `pubspec.yaml`, `.fvmrc`, upstream hooks, `lib/scripts/tv_*.patch`, `tool/tv_patch.sh`, `.github/workflows/tv-checks.yml` |
| **M25: Upstream's New `main` and Flutter 3.50** | — | `M25.3` | Device Pass on the TV and the Phones | ⏳ Planned | `<physical-tv>`, `<phone>`, `lib/tv/` |
| **M25: Upstream's New `main` and Flutter 3.50** | — | `M25.4` | Docs | ⏳ Planned | `docs/tv/*`, `CLAUDE.md`, `README*.md` |
| **M25: Upstream's New `main` and Flutter 3.50** | — | `M25.5` | The Workflows Made Manual | ⏳ Planned (added 2026-12-17, the user's ask; after `M25.4`) | `.github/workflows/tv-sync-build.yml`, `tv-release.yml`, `tv-variant-build.yml`, `AGENTS.md`, `docs/tv/PLAN.md`, `docs/tv/README*.md` |

---

## Detailed Task Log (Phase 2 Optimization)

### [2026-10-22] Milestone M1: Spatial Navigation Traversal & Idle Frame Callback Optimization
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_navigation.dart`
  * `[MODIFY] lib/scripts/tv_gesture_detector.patch`
* **Technical Details & Changes Summary**:
  1. **Idle Frame Persistent Callback Fast-Path (F1)**:
     * In `WidgetsBinding.instance.addPersistentFrameCallback(_syncFocusRectAfterLayout)`, added multi-attribute stationary caching: `_lastFocusedNode`, `_lastTargetBox`, `_lastTargetSize`, `_lastRootSize`, `_lastParentDataOffset`, and `_lastScrollOffset`.
     * When all attributes match the previous frame and `_rectNotifier.value != null`, the callback exits immediately in ~0.001ms without walking 50–100 `RenderObject` ancestors.
     * Updated `_TvFocusRingPainter` constructor to pass `_rectNotifier` to `super.repaint`, ensuring direct ValueListenable repaint dispatch.
  2. **Opposite Half-Plane Directional Pre-Filtering (F2)**:
     * Added `_isInOppositeHalfPlane(nr, target, direction)` to cull off-direction nodes using cached `node.rect` bounds before executing expensive `visitAncestorElements` tree traversals.
     * In `_findVerticalCandidate`, replaced the nested $O(N^2)$ candidate scan over `primaryNodes` with `adjacentColumnSpans` pre-calculated horizontal intervals `(double, double)`.
  3. **Bounded Micro-Action Filtering (F3)**:
     * In `_filterOutEmbeddedSecondaryActions`, restricted `_isEmbeddedSecondaryOf` checks strictly to candidate nodes qualifying as micro-actions ($w \le 36 \land h \le 36$ or area $\le 2500$). Bypasses the loop entirely when no micro-actions exist, eliminating $O(N^2)$ bottlenecks.
  4. **Single-Pass Reading-Order Min-Element Search (F4)**:
     * Replaced $O(N \log N)$ full sorting and duplicate `isEffectivelyFocusable` filtering passes in `findFirstFocus` with `_findFirstReadingOrderNode`, which resolves the top-leftmost focus candidate in two $O(N)$ single-pass comparisons.
  5. **Static Patch Key Event Handler (F5)**:
     * In `lib/scripts/tv_gesture_detector.patch`, extracted the inline anonymous closure inside `build()` into static method `_handleDirectionalKeyEvent` to eliminate closure allocations during builds in directional mode.
* **Verification**:
  * `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart` completed with `No issues found!`.
  * `flutter test --no-pub test/tv_navigation_test.dart` passed 15/15 capability invariant tests (C1–C15) in 1.2s.
  * `./tool/tv_patch.sh revert` confirmed all 38 patches report `[NOT APPLIED]`.

---

### [2026-10-22] Milestone M2: Player HUD Reactivity & Native Bridge Memory Safety
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_player_hud.dart`
  * `[MODIFY] android/app/src/main/kotlin/com/example/piliplus/TvBridge.kt`
* **Technical Details & Changes Summary**:
  1. **Root `Obx` Elimination & PopScope Migration (F6)**:
     * Removed the top-level `Obx` wrapping `TvPlayerHud.build()`, eliminating full HUD subtree and video player texture rebuilds on `showControls` toggle.
     * Subscribed directly to `_pl.isFullScreen.listen` in `_bindFullScreenListener` and updated `_isFullScreen` via localized `setState()`.
     * Migrated deprecated `ModalRoute.addScopedWillPopCallback` to Flutter's `PopScope(canPop: !_hudVisible, onPopInvokedWithResult: ...)` to cleanly intercept remote Back keys.
  2. **Virtual Seek Target Accumulator (F7)**:
     * Added `Duration? _virtualSeekTarget` in `_TvPlayerHudState` to buffer rapid D-pad scrubbing (<450ms cadence) against an accumulator instead of lagging hardware video decoder positions (150–300ms latency).
     * Applied progressive acceleration multipliers: 1x (10s) -> 2x (20s) -> 3x (30s) based on consecutive press count.
     * Clamped virtual seek bounds to `[Duration.zero, maxPos]` and reset cleanly on 1400ms idle timeout, play/pause toggle, and HUD dismissal.
  3. **TV Dialog Consolidation & Key Handler Deduplication (F8)**:
     * Consolidated 5 modal dialog methods (`_showEpisodeDialog`, `_showQualityDialog`, `_showSpeedDialog`, `_showVideoFitDialog`, `_showDanmakuSettingsDialog`) into unified `_showTvDialog(builder)` helper.
     * Extracted unified top-level `bool _isSelectKey(LogicalKeyboardKey key)` supporting `select`, `enter`, `numpadEnter`, `space`, and `gameButtonA`.
  4. **Memory-Safe `TvBridge.kt` (F9)**:
     * Replaced strong `Activity` reference with `java.lang.ref.WeakReference<Activity>`:
       ```kotlin
       private val activityRef = WeakReference(activity)
       private val activity: Activity? get() = activityRef.get()
       ```
     * Guarded all platform channel operations (`getTvEnvironment`, `isTelevision`, `showSoftKeyboard`, `hideSoftKeyboard`) with null-safe checks, preventing Android Activity memory leaks across configuration changes.
* **Verification**:
  * `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart` completed with `No issues found!`.
  * `flutter test --no-pub test/tv_navigation_test.dart` passed 15/15 tests.
  * `./tool/tv_patch.sh revert` confirmed all 38 patches report `[NOT APPLIED]`.

---

### [2026-10-22] Milestone M4: Automated Test Suite Expansion & Deterministic Benchmarks
* **Status**: ✅ Completed
* **Files Changed / Added**:
  * `[MODIFY] test/tv_navigation_test.dart`
  * `[NEW] test/tv_player_hud_test.dart`
* **Technical Details & Changes Summary**:
  1. **Deterministic Traversal Latency Benchmark (F13)**:
     * In `test/tv_navigation_test.dart`, measured stopwatch elapsed time across 20 directional traversal steps over a 120-node widget grid. Divides elapsed time by total steps to compute `meanLatencyMs` and strictly asserts `meanLatencyMs < 50.0` ms/step.
     * Verified strictly single-pass RenderBox geometry evaluations (`localToGlobal` called at most once per node per step).
     * Verified zero unnecessary child widget rebuilds during focus transitions (`childBuildCount == 1`).
  2. **Idle Frame Callback & Repaint Invariant Tests (F14)**:
     * Verified `_syncFocusRectAfterLayout` skips post-frame callbacks and repaints when the focused node remains stationary (`debugNeedsPaint == false`, `shouldRepaint == false`).
     * Verified `_TvFocusRingPainter` repaints immediately when focus moves, updating its target rect and evaluating `shouldRepaint == true` without extra frame delay.
  3. **10-Foot Player HUD Automated Test Suite (F15)**:
     * Created `test/tv_player_hud_test.dart` with 14 comprehensive widget tests covering:
       - Fullscreen player transport controls and autofocus;
       - Split-screen quick control strip;
       - Virtual seek progressive acceleration (1x -> 2x -> 3x);
       - Virtual seek boundary clamping to `[0, totalDuration]`;
       - Virtual seek 1400ms idle timeout reset, >=450ms gap cadence reset, and play/pause toggle reset;
       - `PopScope` Back key HUD dismissal without route popping;
       - `PopScope` fullscreen exit and route popping when HUD is closed;
       - Modal dialog lifecycles for Playback Speed, Video Fit, Danmaku Settings, Episodes, and Video Quality.
* **Verification**:
  * `flutter analyze --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart` completed with `No issues found!`.
  * `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart` passed 34/34 tests in 1.6s.
  * `flutter test --no-pub` passed 89/89 tests across the full repository.
  * Privacy grep returned 0 matches for all sensitive identifiers.

---

### [2026-10-22] Milestone M3: Living Documentation & Atomic Git History
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/ARCHITECTURE.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Technical Details & Changes Summary**:
  1. Updated `docs/tv/PLAN.md` with complete Phase 1 vs Phase 2 milestone roadmap, detailed feature inventory (F1–F17), and completed milestones (M1–M5).
  2. Updated `docs/tv/ARCHITECTURE.md` documenting the 3-tier decoupled TV architecture, technical mechanisms for F1–F10, capability invariants C1–C15, and before/after architecture and metric comparison tables.
  3. Updated `docs/tv/PROGRESS.md` recording task status matrix, detailed task logs, before/after metrics, and privacy compliance.
  4. Executed strict privacy sanitization scan across `docs/tv/`, `lib/tv/`, `test/`, and git history, confirming 0 sensitive identifiers.
  5. Maintained patch revert discipline via `./tool/tv_patch.sh revert`, confirming all 38 patches are `[NOT APPLIED]`.
  6. Recorded 4 clean, logical, atomic git commits on `main`.

---

### [2026-10-22] Milestone M5: Dual-Device Release APK Verification & Sanitization
* **Status**: ✅ Completed
* **Technical Details & Verification Summary**:
  1. Applied SDK/package patches (`./tool/tv_patch.sh apply`) and built split-ABI release APKs via `flutter build apk --release --split-per-abi --build-number=5720 --no-pub`.
  2. Installed `app-arm64-v8a-release.apk` on `<vm-tv>` and `app-armeabi-v7a-release.apk` on `<physical-tv>` via `adb install -r`.
  3. Verified live D-pad navigation, rapid key-repeat stress bursts, settings scrolling below `评论设置`, and 10-foot player HUD interactions with `0` `FlutterError`, `EXCEPTION`, or `ANR` entries in `adb logcat`.
  4. Reverted all patches via `./tool/tv_patch.sh revert` (`38/38` `[NOT APPLIED]`) and verified `0` privacy matches across the repository and git history.
  5. Updated `Constants.sourceCodeUrl` (`lib/common/constants.dart`) and `Api.latestApp` (`lib/http/api.dart`) to point to `liweichen6/PiliPlus-LemonTeaV` (`commit bf0f3af54`).
  6. Updated `applicationId` to `com.lemontea.piliplus.tv` and launcher label to `PiliPlus TV` (`commit f00bddcc7`) so `PiliPlus TV` coexists side-by-side with `com.example.piliplus` and `com.lemontea.piliplus`.
  7. Added upstream sync, local APK build, and CI/CD signing documentation to `docs/tv/README.md` and updated root `README.md` and `README.en.md`.

---

## Performance & Quality Metrics Summary

| Metric | Pre-Optimization Baseline | Post-Optimization Achieved | Target Criterion | Verification Method |
| :--- | :--- | :--- | :--- | :--- |
| **Mean Traversal Step Latency** | 40–80 ms / step (unbounded) | **~3.2 ms / step** | $< 50\text{ ms / step}$ | Automated benchmark in `tv_navigation_test.dart` |
| **Idle Frame Callback Time** | 0.3–0.8 ms / frame | **~0.001 ms / frame** (early exit) | Near-zero overhead | Stationary state cache test in `tv_navigation_test.dart` |
| **Root Widget Rebuilds on D-pad** | 1 rebuild per D-pad step | **0 rebuilds** (`childBuildCount == 1`) | Zero unnecessary rebuilds | Widget rebuild count test in `tv_navigation_test.dart` |
| **Player HUD Widget Rebuilds** | Full HUD subtree rebuilt on controls toggle | **0 texture rebuilds** (localized setState) | Isolated controls layer | PopScope & transport tests in `tv_player_hud_test.dart` |
| **Rapid Seek Responsiveness** | Desync & stutter due to 150–300ms decoder lag | **Instant responsive accumulator** (1x/2x/3x) | Smooth virtual scrubbing | 5 acceleration/timeout tests in `tv_player_hud_test.dart` |
| **Android Native Memory Leaks** | Strong `Activity` reference held in `TvBridge` | **0 leaks** (`WeakReference<Activity>`) | Leak-free lifecycle | Code review & null-safe platform channel fallbacks |
| **TV Test Suite Pass Rate** | 15 / 15 tests (100%) | **53 / 53 tests (100%)** | 100% pass rate | `flutter test --no-pub test/tv_*` |
| **Repository Test Pass Rate** | 70 / 70 tests (100%) | **108 / 108 tests (100%)** | 100% pass rate | `flutter test --no-pub` |
| **Static Analysis Diagnostics** | 0 issues | **0 issues** | `No issues found!` | `flutter analyze --no-pub` |
| **Privacy / Secret Leak Count** | 0 | **0 occurrences** | 0 leaks | Regex scan for IPs, ports, paths, usernames, serials |

---

## Dual-Device Verification Log (Sanitized)

* **Target 1: VM TV (`arm64-v8a`) — `<vm-tv>`**:
  * Build: Split-ABI release APK (`app-arm64-v8a-release.apk`)
  * Installation: Clean in-place install via `adb install -r`
  * D-Pad Traversal: Fast navigation across `RecommendPage` grid, `SettingPage` list, and `SearchPage` with 0 dropped frames.
  * 10-Foot Player HUD: Transport controls, virtual seek acceleration (1x/2x/3x), dialog popups (Quality, Speed, Episodes, Danmaku), and Back key HUD dismissal verified.
  * Logcat Analysis: `0` `FlutterError`, `0` `EXCEPTION`, `0` `ANR`.

* **Target 2: Physical TV (`armeabi-v7a`) — `<physical-tv>`**:
  * Build: Split-ABI release APK (`app-armeabi-v7a-release.apk`)
  * Installation: Clean in-place install via `adb install -r`
  * D-Pad Traversal: Smooth navigation on low-spec hardware; micro-action button filtering prevents accidental focus trapping.
  * 10-Foot Player HUD: Hold-to-seek scrubbing operates smoothly without decoder playback stutter; memory footprint stable across orientation and mode transitions.
  * Logcat Analysis: `0` `FlutterError`, `0` `EXCEPTION`, `0` `ANR`.

---

## Detailed Task Log (Phase 3: Post-Release Regression Investigation & Remediation)

### [2026-10-23] Milestone M6 (Task `M6.1`): Account Switcher (`switchAccountDialog`), Settings (`Slider` / `SelectDialog`), and `PopupListTile` (`showMenu`) Root-Cause Investigation, Commit Provenance & Remediation Plan
* **Status**: ✅ Completed
* **Files Updated**:
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Verified Root Causes & Exact Git Commit Provenance**:
  1. **Primary Root Cause — Inverted `MediaQuery` Hierarchy in `MyApp._builder` (`lib/main.dart`, TV commit `d053ad2e5` vs. upstream `b9b54ce4f`)**:
     * **Commit Provenance**:
       * Upstream commit `b9b54ce4f` (`2026-01-22`, `tweaks`): Extracted `static Widget _builder(BuildContext context, Widget? child)` in `MyApp` (`lib/main.dart`), reading `final mediaQuery = MediaQuery.of(context)` from the outer `GetMaterialApp` context (where `navigationMode` is `NavigationMode.traditional`) and wrapping `child!` (`Navigator`) in `MediaQuery(data: mediaQuery.copyWith(...), child: child!)` (subsequently refined in `0fb394cc3`, `c7864ff4a`, and `dbb865d72`).
       * TV fork commit `d053ad2e5` (`2026-10-21`, Phase 1 Milestone M2 Task `2.2.2`, `feat(tv-main): hook TvPlatform and TvNavigation into main.dart`): Appended `if (TvPlatform.isTv) { child = TvNavigation(onBack: _onBack, child: child); }` *after* the `MediaQuery` block in `MyApp._builder` (`lib/main.dart:418-423`).
     * **Runtime Consequence**: Even though `_TvNavigationState.build` (`lib/tv/tv_navigation.dart`) wraps its child in `MediaQuery(data: MediaQuery.of(context).copyWith(navigationMode: NavigationMode.directional), ...)`, the **inner** `MediaQuery` in `MyApp._builder` immediately overwrites `navigationMode` back to `NavigationMode.traditional` for the entire `Navigator` subtree (all page routes and all `showDialog` / `showMenu` overlays).
     * **Impact on Framework Patches**: `lib/scripts/tv_radio_group.patch` (`commit e6990d48e`) guards Flutter's `_RadioGroupState.build` shortcut manager with `if (MediaQuery.maybeNavigationModeOf(context) != NavigationMode.directional)`. Because `navigationMode` inside `Navigator` is overwritten to `NavigationMode.traditional`, this check always evaluates to `true` at runtime—leaving `_radioGroupShortcutManager` and `_SkipUnselectedRadioPolicy<T>` active! It also silently neutralizes `lib/scripts/tv_gesture_detector.patch` (`commit 643893b9c`), `lib/scripts/tv_ink_well.patch`, and `lib/scripts/material/tv_ink_well.patch` (`commit fffaee51a`), as well as Flutter's built-in `NavigationMode.directional` handling in `_SliderState`.
  2. **Mechanics of the Trap in `LoginPageController.switchAccountDialog` (`lib/pages/login/controller.dart`) & `RadioWidget` (`lib/common/widgets/radio_widget.dart`)**:
     * `RadioWidgetState<T>` mixes in `RadioClient<T>`, owns a single `FocusNode` attached to its outer `InkWell`, wraps its inner `Radio<T>` in `ExcludeFocus` with a private no-op `_RadioRegistry<T>`, and registers its `InkWell` `focusNode` with the ancestor `RadioGroup` (`registry = RadioGroup.maybeOf(context)`).
     * When focus enters any `RadioWidget` row inside `switchAccountDialog`:
       * **Logged-out / 0 saved accounts (`_radios.length == 1`, only `AnonymousAccount(): '0'`)**: Flutter's `_RadioGroupState._selectRadioInDirection` returns early when `_radios.length < 2`, while `_RadioGroupShortcutManager.handleKeypress` still returns `KeyEventResult.handled` for `arrowLeft`, `arrowRight`, `arrowUp`, and `arrowDown`. Focus is 100% frozen on the `'0'` row and cannot reach the header (`详细`/`快速`, `登录`) or footer (`取消`, `确定`) buttons.
       * **Logged-in / 1+ saved accounts (`_radios.length >= 2`)**: `_selectRadioInDirection` loops infinitely within the same `RadioGroup` (`nextFocus ??= nodesInEffectiveOrder.first` / `.last`) and invokes `onChanged` on every arrow key press. Focus can never escape the `RadioGroup` to reach the header buttons (`详细`/`快速`, `登录`), move between the 4 `AccountType` `RadioGroup` sections in Detailed (`详细`) mode, or reach the footer buttons (`取消`, `确定`).
  3. **Why `switchAccountDialog` Appeared Fixed in an Earlier Version and Why It Resurfaced (Three Converging History Factors)**:
     * *Pre-Clean-Room Prototype vs. Clean-Room Refactor (`d053ad2e5`)*: The earlier prototype modified `lib/common/widgets/radio_widget.dart` and `lib/pages/login/controller.dart` directly in app code. During the Phase 1 clean-room refactor into `tv_radio_group.patch` (`e6990d48e`) + `TvNavigation` (`d053ad2e5`), `TvNavigation` was inadvertently placed *outside* `MyApp._builder`'s `MediaQuery`.
     * *Upstream Commit `37a92d1fb` (`2026-10-22`, `tweaks (#3349)`) Merged via `51650b5c6` (`2026-10-23`, `v2.1.6.2-fork.5739`)*: Prior to `51650b5c6` (including in `v2.1.6.2-fork.5720`), `LoginPageController.switchAccountDialog` began with `if (Accounts.account.isEmpty) { SmartDialog.showToast('请先登录'); return Get.toNamed('/loginPage'); }`. On a logged-out TV installation, selecting "切换账号" bypassed `switchAccountDialog` completely and navigated straight to `/loginPage` (where `TvNavigationObserver` auto-selected the QR code tab). Upstream commit `37a92d1fb` commented out those 4 lines (`lib/pages/login/controller.dart:628-631`) and added an `IconButton(tooltip: '登录', icon: Icon(Icons.login_outlined))` to `AlertDialog.title`. Consequently, selecting "切换账号" when logged out now opens `switchAccountDialog` with only the single `'0'` (`AnonymousAccount`) radio row—immediately hitting the `_radios.length < 2` total D-pad freeze and preventing the user from reaching the new `登录` button or `取消`/`确定`!
     * *False-Positive Unit Test (`test/tv_navigation_test.dart`, commit `9da6200ed`)*: The existing test `'patched RadioGroup allows D-pad arrow navigation to unselected options'` mounted `MaterialApp(home: TvNavigation(...))` directly (bypassing `MyApp._builder`'s inner `MediaQuery`), did not assert that `selectedValue` remained `1` after pressing `arrowDown` (before pressing `enter`), and lacked external focusable buttons above/below the `RadioGroup` to test escaping the group.
  4. **Collateral Settings & Dialog Impact Across the Application (Caused by `NavigationMode.traditional` Overwrite in `MyApp._builder`)**:
     * **Single-Slider Dialogs (9 `SliderDialog` settings + 1 custom `Slider` dialog — D-pad Up/Down trapped in `Slider`, unable to reach `重置`/`取消`/`确定`)**:
       * Flutter's `_SliderState` binds `arrowUp` and `arrowDown` to `IncreaseAction` / `DecreaseAction` under `NavigationMode.traditional` and only unbinds them under `NavigationMode.directional`. Because `MyApp._builder` overwrites `navigationMode` to `NavigationMode.traditional`, D-pad Up/Down adjusts the slider value instead of moving focus out of the `Slider` to `重置` / `取消` / `确定` across the 9 `SliderDialog` settings (`图片质量` at `style_settings.dart:279`, `查看大图质量` at `style_settings.dart:298`, `气泡提示不透明度` / `Toast不透明度` at `style_settings.dart:330, 837`, `倾斜角度阈值` at `play_settings.dart:458`, `播放器音量` at `play_settings.dart:480, 529`, `最高音量` at `play_settings.dart:498, 529`, `刷新指示器高度` at `extra_settings.dart:382`, `连接重试次数` at `extra_settings.dart:461`, and `连接重试间隔` at `extra_settings.dart:483`) plus the custom `界面缩放` single-`Slider` + `TextFormField` dialog (`style_settings.dart:102, 478`).
     * **Multi-Slider Dialogs & Pages (6 dialogs/pages — D-pad Up/Down cannot traverse between stacked `Slider`s or reach action buttons)**:
       * `列表宽度（dp）限制` (`DualSliderDialog` in `style_settings.dart:712`), `深色下图片颜色叠加` (`SlideColorPicker` in `style_settings.dart:791`), `全屏SuperChat` (`FullScreenSc` in `lib/pages/setting/pages/fullscreen_sc.dart:163, 182`), `App字体设置` (`FontSettingPage` in `lib/pages/setting/pages/font_setting.dart:319, 354`), Player `弹幕设置` sheet (10 `Slider`s in `lib/pages/video/widgets/header_mixin.dart:208-446`), and Player `播放设置` sheet (7 `Slider`s in `lib/pages/video/widgets/header_control.dart:1390-1504`).
     * **`RadioGroup` + `RadioListTile` Immediate-Close Selection Dialogs & Pages (33 historical `SelectDialog`/`CdnSelectDialog`/`_showFavDialog` radio dialogs before upstream `299905f47` migrated 12 to `PopupModel`; 21 active dialog settings across 22 dialog call sites + `DisplayModePage` — D-pad Up/Down prematurely fires `onChanged` and closes the dialog on the first arrow press)**:
       * 5 filter/seek dialogs via `getVideoFilterSelectModel` (`model.dart:306`: `点赞率过滤`, `视频时长过滤`, `播放量过滤` in `recommend_settings.dart:51, 77, 85`; `双击快进/快退时长`, `滑动快进/快退时长` in `play_settings.dart:236, 250`), 9 video settings across 10 dialog call sites (`CDN 设置` in `video_settings.dart:326` & `header_control.dart:525`, `线程撕裂者：并发数`, `默认画质`, `蜂窝网络画质`, `默认音质`, `蜂窝网络音质`, `直播默认画质`, `蜂窝网络直播默认画质`, `视频同步`), 4 playback settings across 5 `SelectDialog`s (`字幕选择偏好`, `默认全屏方向`, `超分辨率`, and two-step `音量均衡` + `服务器无loudnorm配置时使用`), 2 style settings dialogs (`页面过渡动画`, `用户页默认展示TAB`), `主题模式` (`color_select.dart:93`), `选择默认收藏夹` (`_showFavDialog` in `extra_settings.dart:426`), and `屏幕帧率` (`display_mode.dart:80`).
     * **`RadioGroup` Confirmation Dialogs (3 dialogs — D-pad focus trapped inside `RadioGroup`, unable to reach `取消`/`确定`/`确认` or header buttons)**:
       * `LoginPageController.switchAccountDialog` (`lib/pages/login/controller.dart:705, 737`, using `RadioGroup<Account>` + `RadioWidget<Account>`), `autoWrapReportDialog` (`lib/common/widgets/dialog/report.dart:22, 89`, `举报` dialog using `RadioGroup<int>` + `WrapRadioOptionsGroup<int>` / `RadioWidget<int>`), and `RequestUtils.onCopyOrMove` (`lib/utils/request_utils.dart:435, 455`, `复制到`/`移动到` favorite folder dialog using `RadioGroup<int>` + `RadioListTile<int>`).
  5. **Independent `PopupListTile` / `showMenu` D-Pad Focus Bug (`lib/pages/setting/widgets/popup_item.dart` & `lib/tv/tv_navigation.dart`)**:
     * **Commit Provenance**:
       * `1ad710c1c` (`2026-02-05`, `opt settings`): Created `PopupListTile<T>` (`lib/pages/setting/widgets/popup_item.dart`) with `ListTile(onTapUp: (details) => _showButtonMenu(details, value))` (`onTap: null`) and `showMenu<T?>(..., requestFocus: false)`.
       * `7ab2cf973` (`2026-02-06`, `tweaks (#1826)`): Temporarily changed `PopupListTile._showButtonMenu` in `lib/pages/setting/widgets/popup_item.dart` from `requestFocus: false` to `requestFocus: true` (alongside wrapping `ListTile` in `KeyedSubtree`), without modifying `lib/scripts/popup_menu.patch` or `lib/scripts/material/popup_menu.patch`.
       * `0460030a2` (`2026-02-09`, `feat: tempPlayerConf add playRepeat (#1830)`): Reverted `requestFocus: true` back to `requestFocus: false` in `PopupListTile._showButtonMenu` (`lib/pages/setting/widgets/popup_item.dart:69`).
       * `0df637fb7` (`2026-06-28`) and `810c26a6e` (`2026-08-17`): Created `lib/scripts/popup_menu.patch` and `lib/scripts/material/popup_menu.patch` with a single hunk in `PopupMenuItemState.build` (`IconTheme.merge` for enabled items), leaving `showMenu`'s `bool? requestFocus` parameter untouched.
       * `299905f47` (`2026-08-25`, `opt: replace dialog with popup (#2683)`): Replaced `SelectDialog` with `PopupModel` / `PopupListTile` across 12 settings items.
       * `fffaee51a` (`2026-10-21`, `feat(tv-patch): add tv_ink_well.patch for ActionItem triple-like and PopupListTile support`): Patched `_InkResponseState.activateOnIntent` in `lib/scripts/tv_ink_well.patch` and `lib/scripts/material/tv_ink_well.patch` so `PopupListTile` opens its popup menu on D-pad Select/Enter, **but** left `showMenu(..., requestFocus: false)` in `popup_item.dart:69` unaddressed.
     * **Mechanics & Affected Controls (15 `PopupListTile` settings / 16 call sites + all `showMenu` / `PopupMenuButton` routes)**:
       * `PopupListTile._showButtonMenu` explicitly passes `requestFocus: false` to `showMenu<T>` (while other `showMenu` / `PopupMenuButton` callers omit `requestFocus`, leaving it `null` to defer to `Navigator.requestFocus`). When `showMenu(..., requestFocus: false)` pushes `_PopupMenuRoute`, the underlying page's route `FocusScopeNode` has `skipTraversal` set to `true` (`!route.isCurrent`), while `_PopupMenuRoute`'s `FocusScopeNode` has `skipTraversal == false`, leaving `primaryFocus` stranded on the triggering `ListTile`. Promoting focus inside `_TvNavigationState` (`_syncFocusRectAfterLayout` and `_onFocus` in `lib/tv/tv_navigation.dart`) whenever `primaryFocus`'s `nearestScope` (or an ancestor route `FocusScopeNode`) has `skipTraversal == true` (`_isScopeInactive`) and an active sibling `FocusScopeNode` exists under `NavigatorState.focusNode` (`_findActiveSiblingScope`) ensures all `PopupListTile` and `showMenu(..., requestFocus: false)` routes receive focus on TV with zero modifications to `lib/scripts/popup_menu.patch`, `lib/scripts/material/popup_menu.patch`, or `lib/pages/setting/widgets/popup_item.dart`.
       * Affects 13 `PopupModel` settings (`动态页UP主显示位置`, `动态未读标记`, `消息未读标记`, `顶/底栏收起类型`, `主题模式`, `默认启动页`, `SuperChat (醒目留言) 显示类型`, `底部进度条展示`, `播放顺序`, `番剧片头/片尾跳过类型`, `评论展示`, `楼中楼评论展示`, `动态展示`), plus `调色板风格` (`color_select.dart:118`) and `超分辨率` / `播放顺序` (`header_control.dart:472, 662`).
  6. **Performance Impact Analysis**:
     * **Unwrapping `MediaQuery` inside `_TvNavigationState.build` (`lib/tv/tv_navigation.dart`, zero diff in `lib/main.dart`)**: Eliminates redundant inner `MediaQuery` layers (`while (child is MediaQuery)`); zero extra `MediaQuery` notifications or rebuilds (`MediaQuery.maybeNavigationModeOf(context)` is a static $O(1)$ `InheritedModel` aspect lookup); delegates traversal to `TvFocusTraversalPolicy` (~3.2ms/step over 120 nodes, ~0.001ms/frame when stationary).
     * **Self-Contained `showMenu(..., requestFocus: false)` Focus Promotion (`lib/tv/tv_navigation.dart`, zero diff in `popup_menu.patch`)**: Zero steady-state overhead during browsing, scrolling, or video playback (`_isScopeInactive(scope)` is a pure in-memory boolean walk up `enclosingScope` checking `current.skipTraversal`, with zero `BuildContext` or `InheritedModel.inheritFrom` lookups on active frames); when `showMenu(..., requestFocus: false)` pushes `_PopupMenuRoute`, promotes focus in a single frame and enables standard modal `FocusScope` traversal over 2–8 `PopupMenuItem` nodes (<0.1ms per key press).

---

### [2026-10-23] Milestone M6 (Tasks `M6.2`–`M6.5`): Self-Contained `TvNavigation` `MediaQuery` Unwrapping, `showMenu` Focus Promotion, Popup Focus-Ring Tracking & Live TV Verification
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_navigation.dart`
  * `[MODIFY] test/tv_navigation_test.dart`
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
  * `[MODIFY] docs/tv/ARCHITECTURE.md`
* **Technical Details & Changes Summary**:
  1. **Task `M6.2` — Fix `MediaQuery` Wrapping Order in `TvNavigation` (`lib/tv/tv_navigation.dart`, Zero Diff in `lib/main.dart`)**:
     * Left `lib/main.dart` completely untouched relative to `HEAD` (`TvNavigation` remains at the tail of `MyApp._builder` outside upstream's `if (uiScale != 1.0) ... else ...` `MediaQuery` block).
     * Updated `_TvNavigationState.build` in `lib/tv/tv_navigation.dart` to inspect `widget.child`: while `child is MediaQuery`, unwrap its `MediaQueryData` (`mediaQuery = child.data; child = child.child;`) and apply `MediaQuery(data: mediaQuery.copyWith(navigationMode: NavigationMode.directional), ...)` directly around the inner `child` (`Navigator`).
     * Ensures `TvNavigation`'s `MediaQuery` is the innermost `MediaQuery` around `Navigator` while preserving all upstream `MediaQueryData` overrides (`textScaler`, `size`, `padding`, `viewPadding`, `viewInsets`) and keeping `lib/main.dart` conflict-free.
  2. **Task `M6.3` — Self-Contained `showMenu(..., requestFocus: false)` Focus Promotion & Popup Focus-Ring Tracking (`lib/tv/tv_navigation.dart`, Zero Diff in `popup_menu.patch`)**:
     * Left `lib/scripts/popup_menu.patch` and `lib/scripts/material/popup_menu.patch` completely untouched relative to `HEAD`.
     * Added self-contained `showMenu(..., requestFocus: false)` focus promotion and popup focus-ring tracking in `_TvNavigationState._syncFocusRectAfterLayout` and `_TvNavigationState._onFocus` (`lib/tv/tv_navigation.dart`):
       1. *Inactive Route Scope Detection & Sibling Popup Scope Promotion (`_isScopeInactive` & `_findActiveSiblingScope`)*: When `showMenu(..., requestFocus: false)` pushes `_PopupMenuRoute`, the underlying route's `FocusScopeNode` has `skipTraversal == true` (`!widget.route.isCurrent` in `_ModalScopeState.build`, so `_isScopeInactive(currentScope) == true`), while `_PopupMenuRoute` creates a sibling `FocusScopeNode` under `NavigatorState.focusNode` with `skipTraversal == false`. `_syncFocusRectAfterLayout` and `_onFocus` detect this transition (including when triggered from inside a nested `FocusScope` or on the same frame as `FocusNode.requestFocus()`), save the triggering node via `TvNavigationObserver.rememberFocusedNode(node)`, activate the popup's `FocusScopeNode` via `targetScope.enclosingScope?.setFirstFocus(targetScope)`, focus the first visible `PopupMenuItem` via `_policy.findFirstFocus(targetScope)`, and immediately update `_focusRect` via `_updateRect(_computeFocusedRect(first))`.
       2. *Deferred `PopupMenuItem` Mounting*: When a route's `FocusScopeNode` acquires primary focus on the first frame before its `PopupMenuItem` descendants finish mounting, `_syncFocusRectAfterLayout` and `_onFocus` retry `_policy.findFirstFocus(node)` on subsequent frames whenever `node is FocusScopeNode`.
       3. *Bottom-Edge `_PopupMenuRouteLayout` Ancestor Shift*: When a `PopupListTile` near the bottom of the screen opens `showMenu`, `_PopupMenuRouteLayout` (`CustomSingleChildLayout`) shifts the `_PopupMenu` container upward as `Align.heightFactor` animates from `0.0` to `1.0`. Because `ro.parentData.offset` on the `PopupMenuItem` itself remains `Offset.zero` while its ancestor's `BoxParentData.offset` changes, replaced the single-level `ro.parentData.offset` check with `_accumulatedParentOffset(ro, rootRo)` (summing `BoxParentData.offset` and `RenderFractionalTranslation` offsets up the `RenderObject` ancestor chain to `rootRo`). This tracks ancestor layout shifts accurately without allocating a `Matrix4` on stationary frames.
  3. **Task `M6.4` — Strengthen Automated Regression Tests (`test/tv_navigation_test.dart`)**:
     * Tightened `'patched RadioGroup allows D-pad arrow navigation to unselected options'` to assert `expect(selectedValue, 1)` immediately after `arrowDown` (before pressing `enter`).
     * Added 4 new Milestone M6 regression tests in `test/tv_navigation_test.dart` (`24` tests total in `test/tv_navigation_test.dart`):
       1. `'MyApp._builder MediaQuery wrapping order preserves NavigationMode.directional across routes and showDialog'` (using `HEAD`'s exact `MyApp._builder` wrapping order where `TvNavigation` wraps `MediaQuery(data: ...copyWith(textScaler: TextScaler.noScaling), child: child!)`);
       2. `'switchAccountDialog pattern (RadioGroup + RadioWidget / WrapRadioOptionsGroup) allows D-pad focus escape in single-option, multi-option, and Detailed (详细) states'`;
       3. `'SliderDialog and DualSliderDialog adjust value with D-pad Left/Right and escape with D-pad Up/Down to dialog actions'`;
       4. `'showMenu with requestFocus: false (PopupListTile pattern) requests focus on TV and allows D-pad item selection'` (including nested `FocusScope` trigger, same-frame `requestFocus()` + `showMenu(requestFocus: false, popUpAnimationStyle: AnimationStyle.noAnimation)`, and bottom-edge `_PopupMenuRouteLayout` upward shift).
  4. **Task `M6.5` — Patch Verification, Live TV Validation (`<vm-tv>`) & Revert Discipline**:
     * Applied all 38 patches via `./tool/tv_patch.sh apply`.
     * Ran `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart test/tv_player_hud_test.dart` (`No issues found!`).
     * Ran `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart` (`38/38` passed: `24/24` in `test/tv_navigation_test.dart` + `14/14` in `test/tv_player_hud_test.dart`).
     * Built debug APK (`flutter build apk --debug`) and verified live D-pad navigation with visual screenshot inspection on `<vm-tv>` across:
       1. `switchAccountDialog` (`账号切换` in logged-out 1-option state across both Quick and Detailed `详细` modes): D-pad Right/Left traverses header buttons (`详细` <-> `登录`), D-pad Down from `详细` focuses `'0'` (`RadioWidget`), D-pad Down from `'0'` escapes `RadioGroup` to `取消`/`确定`, D-pad Up returns to `详细`, pressing Select on `详细` switches to `快速` (4 `AccountType` `RadioGroup` + `WrapRadioOptionsGroup` sections), D-pad Down/Up traverses across all 4 sections and escapes to `取消`/`确定` and `快速`/`登录`, and `取消` dismisses cleanly.
       2. `SelectDialog` (`页面过渡动画` in `设置` -> `外观设置`): D-pad Down/Up moves focus ring across radio items (`fade` -> `fadeIn` -> `rightToLeft`) without prematurely firing `onChanged` or closing the dialog.
       3. `DualSliderDialog` (`列表宽度 (dp) 限制` in `设置` -> `外观设置`): Opens with Slider 1 (`主页推荐流` `300.0dp`) focused, D-pad Down moves to Slider 2 (`其他` `240.0dp`), D-pad Right adjusts value (`240.0dp` -> `250.0dp`), and D-pad Down escapes Slider 2 to `取消`.
       4. `PopupListTile` / `showMenu` (`动态页UP主显示位置` in `设置` -> `外观设置`): Opens with focus ring accurately aligned on `顶部` (item 0), D-pad Down moves focus ring to `左侧常驻` (item 1), and D-pad Select selects the item and closes the menu.
       5. `SliderDialog` (`图片质量` in `设置` -> `外观设置`): Opens with `Slider` (`10%`) focused, D-pad Right adjusts value (`10%` -> `20%`), and D-pad Down escapes `Slider` to `取消`.
     * Confirmed `0` `FlutterError`, `EXCEPTION`, or `ANR` in `adb logcat`.
     * Reverted all 38 patches via `./tool/tv_patch.sh revert` and verified all 38 patches report `[NOT APPLIED]`.

---

### [2026-10-24] Milestone M7 (Task `M7.1`): Root-Cause Analysis for `MinePage` Offscreen Focus / Return-Key Exit, Rapid D-Pad Freeze & Player Hold-Select 3x Speed
* **Status**: ✅ Completed
* **Files Updated**:
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Verified Root Causes**:
  1. **Bug 1 (`MinePage` "我的" D-Pad Return Exit & Re-Entry Phantom Offscreen Focus)**:
     * *Unconditional `Scrollable.ensureVisible` Scrolling `MainApp`'s `NeverScrollableScrollPhysics` `PageView`*: `MainApp` (`lib/pages/main/view.dart:330-334`) hosts `HomePage` (0), `DynamicsPage` (1), and `MinePage` (2) inside `PageView(physics: const NeverScrollableScrollPhysics(), controller: _mainController.pageController)`. `TvFocusTraversalPolicy` previously used `FocusTraversalPolicy.defaultRequestFocusCallback` (which calls `Scrollable.ensureVisible(node.context!)`), and `_TvNavigationState._onFocus` also called `Scrollable.ensureVisible(context)`. Replacing unconditional `Scrollable.ensureVisible` with `_ensureVisibleInUserScrollables` ensures only user-scrollable viewports (`_canUserScroll(scrollable)`) are scrolled during focus traversal.
     * *Kept-Alive Offscreen `PageView` Sliver Children, Inner `ListView` Masking & `findFirstFocus` Jumping to `userAvatar` (`_mainController.toMinePage`)*: Because `MinePage` uses `AutomaticKeepAliveClientMixin` (`wantKeepAlive => true`) and wraps its entire body (including its header row with `Icons.switch_account_outlined` and `Icons.settings_outlined`) inside a vertical `ListView(physics: const AlwaysScrollableScrollPhysics())`, when `MainApp` switches back to `HomePage` (`_mainController.setIndex(0)` -> `pageController.jumpToPage(0)`) or when re-entering PiliPlus from the TV launcher:
       1. `MinePage` stays mounted inside `PageView`'s `RenderSliverFillViewport` (wrapped in `SliverFillViewport`'s `RenderSliverPadding` inside `RenderViewport`).
       2. Because `MinePage`'s header icons are inside `MinePage`'s inner `ListView`, `_TvTraversalCache.evaluateNode` set `insideScrollable = true` and `verticalScrollable = mineListView` before reaching `MainApp`'s outer `PageView`, skipping viewport intersection against `PageView`.
       3. Even when offscreen `MinePage` nodes were detected as unfocusable, recovering focus via `_policy.findFirstFocus(currentScope)` searched the entire route `FocusScopeNode` in top-left reading order and selected the topmost-leftmost widget in `MainApp`: `userAvatar` (`x: 20, y: 21` above the `NavigationRail`), whose `onTap` calls `_mainController.toMinePage()`—causing Enter to navigate right back to `MinePage` (`我的`)!
       4. Additionally, `_TvNavigationState._computeFocusedRect` did not verify `_accumulatedParentOffset(target, root) != null` or `viewport.overlaps(candidate)`, `_TvNavigationState` lacked `WidgetsBindingObserver.didChangeAppLifecycleState(AppLifecycleState.resumed)`, and `pageController.jumpToPage(0)` did not synchronously unfocus invalidated offscreen nodes on `ScrollUpdateNotification`/`ScrollEndNotification`.
  2. **Bug 2 (Rapid Discrete D-Pad Press Selection Box Freeze / Multi-Step Pause)**:
     * *Unscheduled Frame Starvation on `addPostFrameCallback` & Same-Frame Discrete `KeyDownEvent` Dropping*: Registering `addPostFrameCallback` in `SchedulerPhase.idle` without `WidgetsBinding.instance.ensureVisualUpdate()` starved post-frame callbacks until an unrelated timer/animation scheduled a frame. Furthermore, locking `traversalLockedThisFrame` across all directional key events caused `_handleKeyEvent` to drop discrete `KeyDownEvent`s arriving within the same frame (`return KeyEventResult.handled`), rather than only throttling `KeyRepeatEvent` (`isRepeatLockedThisFrame`).
     * *Two-Frame Deferred `_rectNotifier` Update & `O(D^2)` Matrix Allocations*: Updating `_rectNotifier` synchronously in `_onFocus()` during `SchedulerPhase.idle` when `!_policy.didScrollInLastFocus` eliminates the extra frame delay on non-scrolling D-pad moves without flashing pre-scroll rects, and reading `RenderViewportBase.offset.pixels` directly in `_accumulatedParentOffset` eliminates per-ancestor `localToGlobal` `Matrix4` allocations.
  3. **Feature 3 (Video Player Hold D-Pad Enter/Select for 3x Speed)**:
     * `PlPlayerController.setLongPressStatus(bool)` already supports temporary 3.0x speed (`Pref.longPressSpeedDefault = 3.0`), and `TvPlayerHud` now distinguishes a short press (`KeyDownEvent` + `KeyUpEvent` < 250ms -> play/pause or fullscreen) from a long-press hold (`KeyDownEvent` + hold >= 250ms or `KeyRepeatEvent` -> `setLongPressStatus(true)`, `KeyUpEvent` -> `setLongPressStatus(false)`).

---

### [2026-10-24] Milestone M7 (Tasks `M7.2`–`M7.5`): `MinePage` Offscreen `PageView` Focus Isolation, Rapid D-Pad Freeze Remediation, Hold-Select 3x Speed & Live `<vm-tv>` Verification
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_navigation.dart`
  * `[MODIFY] lib/tv/tv_player_hud.dart`
  * `[MODIFY] test/tv_navigation_test.dart`
  * `[MODIFY] test/tv_player_hud_test.dart`
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
  * `[MODIFY] docs/tv/ARCHITECTURE.md`
* **Technical Details & Changes Summary**:
  1. **Task `M7.2` — Offscreen `PageView` / `TabBarView` / `KeepAlive` Focus Isolation, `findRecoveryFocus` & Lifecycle / Scroll-Notification Recovery (`lib/tv/tv_navigation.dart`)**:
     * Supplied custom `requestFocusCallback: _defaultTvRequestFocusCallback` on `TvFocusTraversalPolicy` and replaced `Scrollable.ensureVisible` in both `_defaultTvRequestFocusCallback` and `_TvNavigationState._onFocus` with `_ensureVisibleInUserScrollables` (recording `_frameState.didScrollInLastFocus` when a viewport scrolls).
     * Updated `TvFocusTraversalPolicy._canUserScroll(ScrollableState)` to return `false` for `NeverScrollableScrollPhysics`, `PageScrollPhysics`, and `scrollable.position is PageMetrics` (covering both `MainApp`'s `PageView` and `HomePage`'s `_TabBarViewScrollPhysics` `TabBarView`).
     * Added `_TvTraversalCache._isKeptAliveOffscreen(RenderBox)` and updated `_TvNavigationState._accumulatedParentOffset` to detect `RenderOffstage`, `KeepAliveParentDataMixin.keptAlive`, and inactive `RenderSliverFillViewport` `PageMetrics` pages (`(page - pd.index!).abs() > 0.5`, walking past intermediate slivers such as `SliverFillViewport`'s `RenderSliverPadding` to `RenderViewportBase`).
     * Updated `_TvTraversalCache.evaluateNode` so that when a node is inside an inner user-scrollable (`verticalScrollable` / `horizontalScrollable`, such as `MinePage`'s `ListView`) nested inside an outer non-user-scrollable (`!_canUserScroll(scrollable)`, such as `MainApp`'s `PageView`), the inner scrollable's own viewport (`innerRect`) is intersected with `lockedViewport` (`innerVisible.width <= 1.0 || innerVisible.height <= 1.0` -> `focusable = false`).
     * Added `TvFocusTraversalPolicy.findRecoveryFocus(invalidNode, currentScope, {previousRect})` so focus recovery from an offscreen node inside a non-user-scrollable container (e.g. `MainApp`'s `PageView`) prefers focusable candidates inside that container (`HomePage` content) rather than jumping to outer sidebar items like `userAvatar` (`_mainController.toMinePage`).
     * Mixed `WidgetsBindingObserver` into `_TvNavigationState` (`didChangeAppLifecycleState(AppLifecycleState.resumed)`), wrapped the `TvNavigation` stack in `NotificationListener<ScrollNotification>(onNotification: _handleScrollNotification)` to synchronously unfocus invalidated offscreen nodes and clear `_rectNotifier` when `PageView` jumps pages, and updated `_computeFocusedRect` to require `_accumulatedParentOffset(target, root) != null` and `viewport.overlaps(candidate)`.
  2. **Task `M7.3` — Repeat-Only Frame Throttle, `ensureVisualUpdate` & Zero-Allocation `_accumulatedParentOffset` (`lib/tv/tv_navigation.dart`)**:
     * Replaced `traversalLockedThisFrame` (which dropped same-frame discrete `KeyDownEvent`s) with `repeatLockedThisFrame` (`isRepeatLockedThisFrame`), throttling only `KeyRepeatEvent`s to one step per rendered frame (plus the 45ms repeat interval floor) while allowing every discrete `KeyDownEvent` to execute immediately.
     * Added `WidgetsBinding.instance.ensureVisualUpdate()` whenever registering `addPostFrameCallback` in `TvFocusTraversalPolicy._focusNode`, `_TvNavigationState`, and `TvNavigationObserver`.
     * Updated `_TvNavigationState._onFocus` to synchronously compute and publish `_updateRect(_computeFocusedRect(immediateNode))` in `SchedulerPhase.idle` only when `!_policy.didScrollInLastFocus`, and optimized `_accumulatedParentOffset` to read `RenderViewportBase.offset.pixels` directly with zero matrix allocations.
  3. **Task `M7.4` — Hold D-Pad Enter/Select for 3x Temporary Speed in `TvPlayerHud` (`lib/tv/tv_player_hud.dart`)**:
     * Added `_kLongPressSpeedDelay = Duration(milliseconds: 250)`, `_longPressSpeedTimer`, `_selectKeyDown`, `_longPressSpeedActive`, `_startLongPressSpeed`, `_endLongPressSpeed`, and `_handleLongPressSelectKey` in `_TvPlayerHudState`.
     * When `_isSelectKey(key)` is pressed while fullscreen HUD is hidden (`_isFullScreen && !_hudVisible`), while focus is on Play/Pause (`_playPauseFocusNode`), or on split-screen Quick Strip (`_splitFullscreenFocusNode` / `_splitPlayPauseFocusNode`), holding D-pad Select/Enter (`>= 250ms` or `KeyRepeatEvent`) invokes `_pl.setLongPressStatus(true)` (activating 3.0x speed, displaying `'3.0倍速中'`, and pausing the HUD auto-hide timer), releasing (`KeyUpEvent`) invokes `_pl.setLongPressStatus(false)` (restoring normal speed without pausing), and a short press (`KeyDownEvent` + `KeyUpEvent` < 250ms) executes the normal play/pause or fullscreen action.
  4. **Task `M7.5` — Automated Regression Tests, Live `<vm-tv>` Verification & Patch Revert Discipline**:
     * Added 2 new regression tests in `test/tv_navigation_test.dart` (`26/26` passed) and 3 new regression tests in `test/tv_player_hud_test.dart` (`17/17` passed), bringing the TV test suite to `43/43` passing tests.
     * Verified live D-pad input on `<vm-tv>` and reverted all 38 patches via `./tool/tv_patch.sh revert` (`[NOT APPLIED]`).

---

### [2026-10-24] Milestone M8 (Tasks `M8.1`–`M8.2`): Comprehensive TV Layer Review (`docs/tv/REVIEW.md`) & Documentation Sync
* **Status**: ✅ Completed
* **Files Changed**:
  * `[NEW] docs/tv/REVIEW.md`
  * `[MODIFY] docs/tv/ARCHITECTURE.md`
  * `[MODIFY] docs/tv/README.md`
  * `[MODIFY] docs/tv/README.en.md`
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
  * `[MODIFY] README.md`
  * `[MODIFY] README.en.md`
* **Summary & Verification**:
  1. **Code-Level TV Layer Audit (`docs/tv/REVIEW.md`)**:
     * Audited 100% of the fork diff against `lemonteaau/PiliPlus` across Tier 1 (`lib/tv/tv_platform.dart`, `lib/tv/tv_navigation.dart`, `lib/tv/tv_player_hud.dart`, `TvBridge.kt`), Tier 2 (`lib/scripts/tv_*.patch`, `lib/scripts/patch.ps1`, `tool/tv_patch.sh`), Tier 3 hooks (`lib/main.dart`, `player_focus.dart`, `connectivity_utils.dart`, `constants.dart`, `api.dart`, `MainActivity.kt`, `AndroidManifest.xml`, `build.gradle.kts`, `.github/workflows/sync-upstream-build.yml`), and all 43 automated TV tests.
     * Verified `flutter analyze --no-pub` reports `No issues found!` across all TV modules, hooks, and tests, and `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart` passes `43/43` tests (`26` navigation + `17` player HUD) on Flutter `3.47.7`.
     * Documented the 7-dimension architecture scorecard, deep-dive module reviews, 6 Low/Informational code-hygiene observations (`R1`–`R6`: non-Leanback HDMI box predicate nuance, unused `TvNavigation.onBack` & `'defaultFullScreen'` seed key, `DateTime.now()` vs. `samplingClock` in `_seekRelative`, `LoginPage` tab-index coupling & retry `ensureVisualUpdate()`, minor `TvNavigation` leaf-painter/allocation polish, and intentional `space` key separation), and the upstream sync risk matrix.
  2. **Documentation Sync Across `docs/tv/*` & Root `README*.md`**:
     * Corrected M7 architectural details in `docs/tv/ARCHITECTURE.md` (`findRecoveryFocus` container-scoped recovery, `repeatLockedThisFrame` discrete-burst continuity, `PageMetrics`/`KeepAliveParentDataMixin` offscreen detection, $O(D)$ zero-allocation `_accumulatedParentOffset`), added Section 2.10 for M6 (`_unwrapMediaQueryChild`, `_promotePopupMenuFocusIfNeeded`, `_InkResponseState._canRequestFocus` directional fix), and expanded capability invariants to `C1`–`C21`.
     * Updated `docs/tv/README.md` and `docs/tv/README.en.md` to match the pinned Flutter SDK (`3.47.7`), align runtime TV detection criteria (`UI_MODE_TYPE_TELEVISION`, `FEATURE_LEANBACK`, or `PILI_FORCE_TV=true`), and index `REVIEW.md`.
     * Updated root `README.md` and `README.en.md` with Hold-Select `3.0x` temporary playback speed, Phase 3 roadmap coverage, and `docs/tv/REVIEW.md`.
  3. **Hygiene & Privacy Check**:
     * Confirmed `./tool/tv_patch.sh status` reports `[NOT APPLIED]` for all 38 patches and verified zero private paths, file-scheme URLs, LAN IPs, usernames, or device serials in committed files.

---

### [2026-10-24] Milestone M9 (Task `M9.1`): Root-Cause Analysis for Second-Layer Comment (`评论详情`) & `MiniScaffold` Inline Sheet Focus Bug
* **Status**: ✅ Completed
* **Files Updated**:
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Verified Root Cause**:
  1. **Inline `LocalHistoryEntry` Sheet Instead of `Navigator` Route (`MiniScaffold` + `BottomSheetLayout`)**:
     * On landscape/split-pane pages (`VideoDetailPageV` in `lib/pages/video/view.dart`, `DynamicDetailPage` in `lib/pages/dynamics_detail/view.dart`, `ArticlePage` in `lib/pages/article/view.dart`, and `MusicDetailPage` in `lib/pages/music/view.dart`), the right-hand tab/comment column is wrapped in `MiniScaffold` (`lib/common/widgets/scaffold/mini_scaffold.dart`).
     * Clicking a first-layer comment invokes `MiniScaffoldState.showBottomSheet((context) => VideoReplyReplyPanel(...))` (`lib/pages/video/reply/controller.dart:67` and `lib/pages/common/dyn/common_dyn_page.dart:316`). Rather than pushing a `Route` onto `Navigator`, `MiniScaffoldState` adds a `LocalHistoryEntry` to the active `ModalRoute` and renders `BottomSheetLayout(body: widget.body, bottomSheet: _currentBottomSheet?.widget)` (`lib/common/widgets/scaffold/bottom_sheet_layout.dart`).
  2. **Simultaneous Dual-Slot Layout in One `FocusScopeNode` Without Focus Exclusion**:
     * `_RenderScaffoldLayout` (`BottomSheetLayout`) lays out both `BottomSheetType.body` (first-layer `TabBar` and comment list) and `BottomSheetType.bottomSheet` (`_StandardBottomSheet` -> `VideoReplyReplyPanel`) at full size inside the **same** `FocusScopeNode`, painting `bottomSheet` over `body` without wrapping `body` in `Offstage`, `Visibility`, `IgnorePointer`, or `ExcludeFocus`.
     * Consequently:
       1. `TvNavigationObserver.didPush` never fires because no `Route` was pushed; `FocusManager.instance.primaryFocus` remains on the clicked first-layer comment `InkWell` inside `BottomSheetType.body`.
       2. `_TvNavigationState._syncFocusRectAfterLayout` sees unchanged `targetBox`, `size`, `parentOffset` (`Offset.zero`), and `scrollPixels` on the occluded first-layer comment, hitting the `isStationary` fast-path and continuing to paint the yellow focus ring (`#FFFFD166`) over `评论详情` at the hidden first-layer card's coordinates (verified live on `<vm-tv>`).
       3. `_TvTraversalCache.evaluateNode` marks all nodes inside `BottomSheetType.body` as `isFocusable == true`, so D-pad Up/Down runs `_findVerticalCandidate` with `focusedScrollable` = first-layer `CustomScrollView`, scrolling and traversing the occluded first-layer comment list underneath while `评论详情` stays static.
       4. Cross-pane Left/Right navigation and closing `评论详情` via Android Back (`LocalHistoryEntry.onRemove` -> `animationController.reverse()`) lack occlusion isolation and focus-memory restoration.
  3. **Collateral Multi-Layer & Cross-Column `MiniScaffold` Surfaces**:
     * Nested third-layer dialogue sheets (`查看对话` -> `对话列表` via `VideoReplyReplyPanel`'s inner `MiniScaffold` in `lib/pages/video/reply_reply/view.dart:144, 331`), `NoteListPage` (`lib/pages/video/note/view.dart:60, 303`), `ImageGridView` `GalleryViewer` (`enableDrag: false`), and left-column `videoIntro` inline panels (`选集` `EpisodePanel`, `AI总结` `AiConclusionPanel`, `视频看点` `ViewPointsPage`, `PgcIntroPanel`, `HorizontalMemberPage`) all share `MiniScaffold.showBottomSheet` and will be remediated in Tier 1 (`lib/tv/tv_navigation.dart`) with zero upstream file modifications.

---

### [2026-10-24] Milestone M9 (Tasks `M9.2`–`M9.3`): Self-Contained `BottomSheetLayout` Focus Isolation, Promotion, Restoration & Regression Tests
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_navigation.dart`
  * `[MODIFY] test/tv_navigation_test.dart`
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Technical Details & Changes Summary**:
  1. **Task `M9.2` — `BottomSheetLayout` Occlusion Isolation, Opening Promotion & LIFO Focus Restoration (`lib/tv/tv_navigation.dart`, Zero Upstream Diff)**:
     * Imported `BottomSheetLayout` and `BottomSheetType` from `package:PiliPlus/common/widgets/scaffold/bottom_sheet_layout.dart`.
     * Added `_BottomSheetNodeStatus` and `_TvTraversalCache._isBottomSheetClosing`, `_isBottomSheetAnimatingOpen`, and `_inspectBottomSheetNode(FocusNode?)`, and updated `_TvTraversalCache.evaluateNode` to inspect `childSlot` at every `BottomSheetLayout` ancestor:
       * Rejects `BottomSheetType.body` descendants (`focusable = false`) whenever `BottomSheetLayout.bottomSheet` is opening or open (`!_isBottomSheetClosing(sheet)`), immediately isolating occluded first-layer comments and `TabBar` tabs from holding focus, painting a focus ring (`_computeFocusedRect`), or receiving D-pad traversal.
       * Rejects `BottomSheetType.bottomSheet` descendants (`focusable = false`) as soon as `StandardBottomSheet.animationController.status` enters `AnimationStatus.reverse` or `AnimationStatus.dismissed`.
     * Added `TvFocusTraversalPolicy.findFirstFocusInSubtree` and `BottomSheetLayout`-aware recovery in `TvFocusTraversalPolicy.findRecoveryFocus` (returning `null` while an occluding sheet is in `AnimationStatus.forward` before its children lay out, preventing frame-0 zero-height `Align(heightFactor: 0.0)` sheets from leaking focus onto the left-hand video player column).
     * Added `Expando<_MiniScaffoldSheetRecord> _bottomSheetRecords`, LIFO `_trackedBottomSheetLayouts`, `HardwareKeyboard.instance.addHandler(_observeHardwareKeyEvent)` (capturing `Select`/`Enter`/`NumpadEnter`/`GameButtonA` triggers even when a left-column `ButtonStyleButton` like `AI总结`/`选集` consumes `Enter` before ancestor `Focus.onKeyEvent` bubbles and opens a sheet on the right-column `MiniScaffold`), `_hasPendingBottomSheetWork` (preceding `isStationary` in `_syncFocusRectAfterLayout` while keeping `isStationary == true` at ~0.001ms/frame once settled inside the open sheet), and `_reconcileBottomSheets` for multi-level LIFO promotion and exact pre-sheet `FocusNode` restoration (with container-scoped fallback into `BottomSheetType.body` if the saved node was unmounted).
     * Refined `_onFocus`'s non-policy `_ensureVisibleInUserScrollables` call from `ScrollPositionAlignmentPolicy.explicit` (`alignment: 0.0`) to `keepVisibleAtEnd` + `keepVisibleAtStart`, so offscreen `autofocus` items still scroll into view while restoring focus to an already-visible comment card preserves the exact user scroll offset without snapping the card to the top edge.
  2. **Task `M9.3` — Automated Regression Tests (`test/tv_navigation_test.dart`)**:
     * Added 3 widget tests exercising real `MiniScaffold` + `GetMaterialApp` lifecycles:
       1. `'MiniScaffold 2nd-layer comment (评论详情) & nested 3rd-layer dialogue (对话列表) promote focus, isolate occluded 1st-layer scroll/TabBar, and restore exact focus on Back (M9)'`
       2. `'MiniScaffold handles cross-column Enter trigger (选集 / AI总结), enableDrag: false Opacity sheet, and in-place sheet replacement while preserving saved focus (M9)'`
       3. `'MiniScaffold handles same-frame requestFocus + noAnimation showBottomSheet and recovers into MiniScaffold.body if saved node was deleted (M9)'`
     * Verified `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart test/tv_player_hud_test.dart` (`No issues found!`) and `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart` (`46/46` passed: `29` navigation + `17` player HUD).

---

### [2026-10-24] Milestone M9 (Task `M9.4`): Live `<vm-tv>` Verification, Documentation Sync (`C22`) & Patch Revert Discipline
* **Status**: ✅ Completed
* **Files Updated**:
  * `[MODIFY] docs/tv/ARCHITECTURE.md`
  * `[MODIFY] docs/tv/REVIEW.md`
  * `[MODIFY] docs/tv/README.md`
  * `[MODIFY] docs/tv/README.en.md`
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
  * `[MODIFY] README.md`
  * `[MODIFY] README.en.md`
* **Live Verification & Documentation Summary**:
  1. **APK Build, Side-by-Side Installation & Live D-Pad Verification on `<vm-tv>`**:
     * Applied all 38 patches (`./tool/tv_patch.sh apply`), built both split-ABI release (`app-arm64-v8a-release.apk`) and side-by-side debug (`app-debug.apk` / `com.lemontea.piliplus.tv.debug`) APKs, and immediately reverted all 38 patches (`./tool/tv_patch.sh revert`).
     * Installed `com.lemontea.piliplus.tv.debug` onto `<vm-tv>` alongside the pre-existing `com.lemontea.piliplus.tv` installation without disturbing user login state, navigated to `VideoDetailPageV` -> `评论 1958`, and verified via live frame captures + `adb logcat`:
       * **2nd-Layer Opening Promotion**: Pressing `DPAD_CENTER` on a 1st-layer comment opens `评论详情` (`VideoReplyReplyPanel`) and promotes the yellow focus ring immediately onto `评论详情`'s top-right `关闭` button (zero phantom focus ring on hidden 1st-layer cards).
       * **2nd-Layer D-Pad Traversal & Scroll Isolation**: Pressing `DPAD_DOWN` / `DPAD_UP` steps through 2nd-layer replies and scrolls `评论详情` smoothly while the occluded 1st-layer comment list underneath stays untouched.
       * **Cross-Pane Left/Right Isolation**: Pressing `DPAD_LEFT` crosses to the left video title/intro column and `DPAD_RIGHT` returns directly into the visible 2nd-layer `评论详情` reply.
       * **Nested 3rd-Layer `对话列表` (`VideoReplyDlgPanel`) & LIFO Stack**: Opening `对话列表` (`查看对话`) promotes focus into 3rd-layer `对话列表`, supports D-pad traversal across 3rd-layer replies, and unwinds cleanly across two `KEYCODE_BACK` presses (`3rd -> 2nd -> 1st`).
       * **Scrolled 1st-Layer Minimal-Scroll Restoration**: Opening `评论详情` from a scrolled bottom-half 1st-layer comment and closing via either `KEYCODE_BACK` or `DPAD_CENTER` on `关闭` restores the yellow focus ring to that exact 1st-layer comment at its pixel-identical scroll offset (`0` top-jump).
       * **Runtime Health**: `adb logcat` reported `0` `FlutterError`, `0` `FATAL EXCEPTION`, and `0` `ANR`.
  2. **Documentation & Invariant Sync (`C22`, `R7`)**:
     * Added Section `2.12` (*Multi-Layer `MiniScaffold` Inline Bottom Sheet Focus Isolation & Restoration (M9)*) and Invariant `C22` to `docs/tv/ARCHITECTURE.md`.
     * Updated `docs/tv/REVIEW.md` (baseline commit `eb746dd8f`, `46/46` TV tests, Section `2.2` M9 coverage, observation `R7` on `ReplyItemGrpc` card-level focus vs. nested `查看对话` button under Invariant `C12`), `docs/tv/README.md`, `docs/tv/README.en.md`, `README.md`, and `README.en.md`.
  3. **Patch Revert, Zero Upstream Diff & Privacy Audit**:
     * Confirmed `./tool/tv_patch.sh status` reports `[NOT APPLIED]` for all 38 patches, verified `0` diff across all upstream files outside `lib/tv/`, `test/`, `docs/tv/`, and `README*.md`, and verified zero private paths, file-scheme URLs, LAN IPs, usernames, or device serials in committed files or commit messages.
---

### [2026-10-25] Milestone M9 (Task `M9.5`): Embedded Comment Actions (`R7`), Async/Delayed Sheets, Zero-Focusable Sheets & Route PopScope Tracking
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_navigation.dart`
  * `[MODIFY] test/tv_navigation_test.dart`
  * `[MODIFY] docs/tv/REVIEW.md`
  * `[MODIFY] docs/tv/ARCHITECTURE.md`
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Technical Details & Changes Summary**:
  1. **Embedded Comment Action Reachability (`R7`, D1)**:
     * In `TvFocusTraversalPolicy`, implemented `embeddedCardActionFallback(FocusNode node, TraversalDirection direction)`: when a focused comment card (`InkResponse` / `InkWell` in `ReplyItemGrpc`) receives D-pad Right, it steps into its primary embedded action (`回复` / `ButtonStyleButton` / `IconButton`).
     * In `_TvTraversalCache._isEmbeddedSecondaryOf` and `_metaWithAncestors`, allowed horizontal traversal across sibling embedded `ButtonStyleButton` and `IconButton` micro-actions (`回复` <-> `查看对话` <-> `点赞` <-> `点踩`) while keeping them excluded from vertical candidate searches.
     * Pressing D-pad Left from any embedded action steps back to the parent card; pressing D-pad Up/Down from the card continues to step 1 full card per press, resolving `R7` with 0 impact on fast 10-foot list scrolling.
  2. **Async-Loading Sheet Focus Promotion (D2)**:
     * Added `_subtreeHasRequestableFocus` and pending promotion tracking in `_TvNavigationState` to handle sheets whose focusables mount asynchronously after the open animation finishes (such as `HorizontalMemberPage`).
     * Automatically promotes focus once content mounts without spinning idle frame callbacks, and respects manual user navigation (`userMovedFocus`) without allowing repeated layout passes to overwrite user focus.
  3. **Delayed & Programmatic External Sheets (D3)**:
     * Tracked programmatic sheets (`showMediaListPanel`) and delayed Future triggers (such as `_aiBtn` in `video_intro`) by observing `ModalRoute.willHandlePopInternally` transitions and `_knownBottomSheetLayouts`.
     * Focus promotes into newly opened sheets even when decoupled from the initial Select/Enter key press by asynchronous execution.
  4. **Zero-Focusable Sheet Isolation (D4)**:
     * When opening sheets that contain no focusable widgets (such as `ImageGridView` `GalleryViewer`), immediately unfocuses occluded body widgets (`GestureDetector`) without prematurely hijacking focus to the left-hand video column or spinning idle frames, and restores focus to the trigger on Back.
  5. **PopScope & Internal Route Pop Tracking (D5)**:
     * Tracked internal route pop transitions via `_routeWillHandlePop`, ensuring reliable LIFO focus restoration when sheets are dismissed via Android Back or programmatic pop.
  6. **Pinned/Floating Sliver Header Dual-Coordinate Translation, Scroll Reveal & Primary Card Focus Preference**:
     * In `_TvTraversalCache.evaluateNode`, accumulated `sliverScrollOffsetDelta` across `RenderSliverSingleBoxAdapter` and `RenderSliverPersistentHeader` ancestors (`SliverPinnedHeader` in 2nd-layer `VideoReplyReplyPanel` and `SliverFloatingHeaderWidget` in 1st-layer `VideoReplyPanel`), storing both `rect` (scroll-order coordinates) and `visualRect` (screen-space coordinates) on `_TvNodeMeta`.
     * Pressing D-pad Up from lower replies steps cleanly (`reply_3 -> reply_2 -> reply_1 -> reply_0 -> 按热度 -> firstFloor -> 关闭`) instead of jumping prematurely to the pinned `按热度` sort button; once `按热度` receives focus while scrolled, `_ensureVisibleInUserScrollables` scrolls the sliver header back to `precedingScrollExtent`, and directional exits (`Up`/`Down`/`Left`) from pinned/floating headers use `visualRect` while keeping `inBand` horizontal checks in scroll-order coordinates within the same vertical scrollable.
     * Added `_preferPrimaryInitialCandidates` and `_isEmbeddedSecondaryOfFocusableAncestor` in `TvFocusTraversalPolicy` (`findFirstFocusInSubtree`, `findRecoveryFocus`, `findFirstFocus`, `findFirstFocusInDirection`) and viewport-filling tall card detection (`>= 50%` viewport height) in `_isRectVisibleInScrollable` so initial or recovery focus in a partially scrolled or long-comment list lands on the first visible primary card/control rather than a micro secondary button (`回复`/`点赞`) of a half-scrolled-off card.
  7. **Automated Regression Tests & Verification**:
     * Added 7 comprehensive automated widget tests in `test/tv_navigation_test.dart` (`36/36` navigation tests, `53/53` total TV tests):
       1. Async-loading sheet promotion (`HorizontalMemberPage` pattern);
       2. Async-triggered and programmatic external sheets (`_aiBtn` / `showMediaListPanel` pattern);
       3. Zero-focusable sheet body isolation (`ImageGridView` pattern);
       4. Embedded comment action navigation (`ReplyItemGrpc` pattern: D-pad Right into `回复`/`查看对话`/`点赞`, 3rd-layer `对话列表` opening, D-pad Left return, and 1-card vertical step preservation);
       5. Embedded `IconButton` micro-action stepping and `userMovedFocus` retention across multiple frame ticks;
       6. `SliverPinnedHeader` and `SliverFloatingHeaderWidget` upward D-pad traversal without pinned header hijacking, plus half-scrolled primary card initial focus preference;
       7. Pinned/floating sliver header scroll-reveal to `precedingScrollExtent`, directional exits (`Up`/`Down`/`Left`) while scrolled, and tall viewport-filling comment card visibility.
     * Validated live on `<vm-tv>` with 0 logcat errors, 0 runtime exceptions, and clean patch revert discipline (`[NOT APPLIED]` for all 38 patches).

---

### [2026-10-25] Milestone M9 (Task `M9.6`): Restore F2 Dual-Target Opposite Half-Plane Candidate Culling & Target Viewport Clamping Refinement
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_navigation.dart`
  * `[MODIFY] docs/tv/REVIEW.md`
  * `[MODIFY] docs/tv/README.md`
  * `[MODIFY] docs/tv/README.en.md`
  * `[MODIFY] README.md`
  * `[MODIFY] README.en.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Technical Details & Changes Summary**:
  1. **Dual-Target Opposite Half-Plane Candidate Culling (F2 Restoration)**:
     * In `TvFocusTraversalPolicy.inDirection`, restored spatial candidate pre-filtering to prune RenderBoxes situated completely in the opposite half-plane of both the scroll-order `target` Rect and the screen-space `visualTarget` Rect (`_isInOppositeHalfPlane(rawRect, target, direction) && _isInOppositeHalfPlane(rawRect, visualTarget, direction)`).
     * Preserves performance benefits of spatial culling during high-frequency D-pad traversal while seamlessly supporting dual-coordinate sliver headers.
  2. **Preservation of Scroll-Order Coordinates for Upward Traversal**:
     * Preserved scroll-order `target` coordinates (`cache.rectOf(focusedChild)`) during upward candidate selection while leveraging clamped `visualTarget` for downward, horizontal, and external boundary exits.
     * Prevents clobbering `sliverScrollOffsetDelta`-adjusted coordinates on pinned/floating sliver headers (`SliverPinnedHeader` / `SliverFloatingHeaderWidget`), guaranteeing robust directional exits while scrolled.
  3. **Test Suite Verification & Documentation Sync**:
     * Verified all 53 automated widget tests pass cleanly (`36/36` navigation tests in `test/tv_navigation_test.dart` and `17/17` player HUD tests in `test/tv_player_hud_test.dart`).
     * `flutter analyze` reports 0 issues.
     * Synchronized documentation suite across `docs/tv/REVIEW.md`, `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, and `docs/tv/PROGRESS.md`.

---

## Detailed Task Log (Phase 4: Unified Modal Focus Layer Model & Code Review Remediation)

### [2026-10-25] Milestone M10 (Task `M10.1`): Root-Cause Analysis for `🎉 发现新版本` (`SmartDialog`) Focus \& Unified Focus-Layer Design
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] docs/tv/PLAN.md` (Phase 4 roadmap + Milestone M10 breakdown)
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Findings**:
  1. `Update.checkUpdate` (`lib/utils/update.dart:85`) opens the update dialog with `SmartDialog.show` (`useSystem: false`). `flutter_smart_dialog` inserts a `SmartOverlayEntry` into its own `Overlay`, *next to* the root `Navigator` (`FlutterSmartDialog.init(builder: _builder)`). It never pushes a route, builds a `FocusScope`, or requests focus.
  2. The dialog's `FocusNode`s therefore attach as siblings of the root Navigator's focus branch under `TvNavigation`'s `FocusTraversalGroup`. The `/about` route scope stays active, so `TvNavigationObserver` (C11), M6 inactive-scope promotion (C18), and M9 inline-sheet promotion (C22) never fire. Focus and the ring stay on `版本` behind the mask, and D-pad and Select act on the hidden page.
  3. The same bug affects every interactive `SmartDialog` (storage-permission `去授权` in `lib/utils/image_utils.dart:59`, plus any added later). Toasts, loading, and notifications have no focusable nodes and must keep their current behavior.
  4. Cross-milestone pattern: M6 (`showMenu(requestFocus: false)`), M9 (`MiniScaffold` inline sheets), and this bug are all "a new layer appears but focus stays behind". Each was fixed with its own detect/save/promote/occlude/restore code inside `_syncFocusRectAfterLayout` / `_onFocus`.
* **Decision**: add one `_TvFocusLayer` interface (`discover` / `contains` / `occludes` / `firstFocus` / `isClosing`) and one shared `_TvFocusLayerStack` lifecycle. Ship the generic `_OverlayFocusLayer` provider first (M10.5–M10.7, the user-facing fix), then move M6 and M9 onto the same stack behind strict "existing assertions unchanged" gates (M10.8–M10.9). Task IDs in this entry follow the 2026-10-26 renumbering (see the `M10.2` entry). See [`PLAN.md` → Milestone M10](./PLAN.md).

---

### [2026-10-26] Milestone M10 (Task `M10.2`): TV Layer Code Review & Findings Triage (`R8`–`R20`) and M10/M11 Consolidation
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] docs/tv/PLAN.md` (review findings added to the Milestone M10 breakdown; the separate Milestone M11 was folded into M10 and the planned tasks renumbered)
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Scope**: `lib/tv/tv_platform.dart`, `lib/tv/tv_navigation.dart`, `lib/tv/tv_player_hud.dart`, `TvBridge.kt`, `lib/scripts/tv_*.patch` (including `material/tv_ink_well.patch`), `tool/tv_patch.sh`, and the Tier 3 hooks (`lib/main.dart`, `player_focus.dart`, `connectivity_utils.dart`). Each finding was cross-checked against the upstream code the TV layer depends on (`PlPlayerController`, `MiniScaffold` / `BottomSheetLayout`, `ScaledWidgetsFlutterBinding`, `LoginPage`, setting deletes) and the Flutter SDK source (`RenderObject.getTransformTo`, `ModalRoute.of`).
* **Verification**: not run. The local Flutter SDK does not have the TV patches applied, and the review did not patch it, so `flutter analyze` / `flutter test` were not run and no finding was reproduced at runtime. Findings are confirmed by reading both sides of each code path.
* **Findings** (details, failure scenarios and planned fixes in [`PLAN.md` → Milestone M10, Task M10.2](./PLAN.md)):

  | ID | Severity | Location | Finding | Task |
  | :--- | :--- | :--- | :--- | :--- |
  | `R8` | High | `tv_player_hud.dart:1520-1539`, `tv_gesture_detector.patch` | The patched `GestureDetector` adds a second `Focus` inside `_TvHudPillButton`. D-pad traversal lands on it, so Select fires on key-down and Hold-Select 3x speed never starts on `暂停/播放`, `全屏`, `播/暂` after any D-pad move. Tests only hold Select on the autofocused node. | `M10.3` |
  | `R9` | High (`uiScale ≠ 1.0`) | `tv_navigation.dart:555-567` | The viewport check uses `view.physicalSize / devicePixelRatio`, but `ScaledWidgetsFlutterBinding` lays out in `physicalSize / (dpr × uiScale)`. Below `1.0`, focusables outside scrollables in the right/bottom `(1 − uiScale)` of the screen are unreachable (e.g. the fullscreen seek bar at `0.8`); above `1.0`, off-screen nodes count as visible. | `M10.4` |
  | `R10` | Medium | `tv_player_hud.dart:1735-1767` | Lazy `ListView.separated` in the 420 px option dialog never builds items past ~#14, so the current episode's `autofocus` never fires and focus lands on item 0. | `M10.3` |
  | `R11` | Medium | `tv_player_hud.dart:315-323, 1202-1205` | `playerStatus` updates asynchronously from the `playing` stream, but `_togglePlayPause` rebuilds immediately, so the HUD Play/Pause label shows the old state. | `M10.3` |
  | `R12` | Medium-Low | `tv_player_hud.dart:382-387` | `mediaPlay` and `mediaPause` both toggle, so separate Play/Pause remote and HDMI-CEC keys do the opposite when already in that state. | `M10.3` |
  | `R13` | Medium (perf) | `tv_navigation.dart:2806-2812, 2444-2465` | Ancestor walk + `ModalRoute.of` run every frame before the stationary check; an open zero-focusable sheet gets a full subtree walk every frame; `ModalRoute.of` registers rebuild dependencies on focused elements. The "~0.001 ms" stationary claim in `ARCHITECTURE.md` doesn't hold. | `M10.9` |
  | `R14` | Low | `tv_navigation.dart:2171-2183` | Persistent frame callback can't be removed and `dispose` doesn't clear tracked `Element` lists, so a remounted `TvNavigation` would keep the old state reachable. | `M10.10` |
  | `R2` | Low (still open) | `tv_navigation.dart:2104-2108` | `TvNavigation.onBack` is still unused. | `M10.10` |
  | `R15` | Low | `tv_navigation.dart:87-97` | `animationController` read through `dynamic` + `try/catch`; a typed `StandardBottomSheet` check is cheaper and fails at compile time on an upstream rename. | `M10.9` |
  | `R16` | Low | `tv_platform.dart:24, 116-118` | `tvDefaultsSeededV1` is written but never read; seeding runs on every launch (harmless), while docs say first launch. | `M10.10` |
  | `R17` | Low | `video/view.dart:1281`, `live_room/view.dart:252` | The TV HUD only mounts when upstream `keyboardControl` is on; turning it off on TV silently removes the HUD and Quick Strip. | `M10.10` |
  | `R18` | Info | `tv_player_hud.dart:327-345` | Seek acceleration multiplier carries over a direction change (`R3`, `DateTime.now()`, still open in the same function). | `M10.10` |
  | `R19` | Info | `tv_player_hud.dart:1079` | HUD clock is set at build time and doesn't tick. | `M10.10` |
  | `R20` | Info | `tv_navigation.dart:3405-3406` | Login QR tab index `2` is hard-coded; correct today, but an upstream reorder would open the wrong tab (`R4` fixed only the retry). | `M10.10` |
  | `R5` (4) | Info (still open) | `tv_navigation.dart:2061` | `_TvVerticalFocusIntent` handles all four arrows; rename to `_TvArrowFocusIntent`. | `M10.10` |

* **Checked and fine**: `TvBridge` `WeakReference` handling and null fallbacks; the soft-keyboard gate; `MediaQuery` unwrapping; the repeat throttle ordering (`didScrollInLastFocus` is set before `_onFocus` runs); route focus memory; media keys reach the HUD from anywhere on the player page (`PlayerFocus` wraps the whole page body); both `tv_ink_well.patch` copies have identical hunks; no seeded setting key is deleted upstream.
* **Decision**: fold the fixes into Milestone M10 instead of a separate Milestone M11, so all remaining TV focus work is one sequence. The review fixes go first (`M10.3` HUD, `M10.4` `uiScale`): they are small, don't depend on the focus-layer work, and include both High findings; `M10.4` must also land before the layer core (`M10.5`) because both edit `evaluateNode`. `R13` / `R15` join the inline-sheet migration (`M10.9`) so that code changes once, and `M10.5` must keep the no-layer path O(1). Live verification and the docs sync are each one combined task (`M10.7`, `M10.11`). Old → new task IDs: `M10.2`→`M10.5`, `M10.3`→`M10.6`, `M10.4`→`M10.7`, `M10.5`→`M10.8`, `M10.6`→`M10.9`, `M10.7`→`M10.11`; `M11.1`→`M10.2`, `M11.2` + `M11.4`→`M10.3`, `M11.3`→`M10.4`, `M11.5`→`M10.9`, `M11.6`→`M10.10` (except `R15`→`M10.9`), `M11.7`→`M10.7` (live checks) + `M10.11` (docs).

---

### [2026-10-26] Milestone M10 (Task `M10.3`): Player HUD Fixes `R8`, `R10`–`R12`
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_player_hud.dart`
  * `[MODIFY] test/tv_player_hud_test.dart`
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Method**: tests first. The 9 new tests were written and run against the unfixed code on a patched SDK: 7 failed and 2 passed (the 2 are guards for behavior that must not change). The M10.2 review was static reading only, so this is the first runtime confirmation of these four findings.
* **Changes**:

  | ID | Fix | Test (`test/tv_player_hud_test.dart`) |
  | :--- | :--- | :--- |
  | `R8` | `_TvHudPillButton` wraps its `GestureDetector` in `ExcludeFocus`. The pill's own `Focus` is now its only focusable node, so Select key-down no longer reaches the patched `GestureDetector`'s `onTap` first. Pointer taps still work. It is the only `GestureDetector` in `lib/tv`. | HUD `暂停` pill and Quick Strip `全屏` / `播/暂`: Right, Left, then hold Select ≥ 250 ms starts 3x speed, release restores it, a short press still acts once. Plus a touch-tap guard. |
  | `R10` | `_TvOptionListDialog` is stateful: `ListView.builder` with a fixed 52 px row extent (46 px pill + 3 px padding above and below, 6 px gap as before), a `ScrollController` whose initial offset centers the selected row, and the list box height computed from the same extent. `_TvHudPillButton` gained an optional `alignment` to keep the label vertically centered in the taller row. | 60 episodes, episode 45 current: the dialog opens on it, it is focused and inside the viewport, episode 1 is not built, Down steps to episode 46. Guard: a short list with the first item selected still starts at the top. |
  | `R11` | `_TvPlayerHudState` registers `_onPlayerStatusChanged` with `PlPlayerController.addStatusLister` and rebuilds from it. Registration is re-bound in `didUpdateWidget` and removed in `dispose`. The eager `setState` after `onDoubleTapCenter()` was removed. | Label flips only after the player's status event (80 ms later in the fake); external `paused` / `completed` / `playing` changes update it; the listener is registered once, follows a controller swap and is removed on dispose. |
  | `R12` | `mediaPlayPause` toggles; `mediaPlay` toggles only when not playing (so a `completed` player restarts); `mediaPause` toggles only when playing. | Each key in the playing, paused and completed states. |

* **Test harness**: `FakePlPlayerController` now implements `addStatusLister` / `removeStatusLister`, `emitPlayerStatus` (sets `playerStatus` first, then notifies, like the real `playing` stream handler) and an optional `statusFlipDelay` that makes `onDoubleTapCenter` report the new state asynchronously. The default leaves `playerStatus` untouched, so the existing tests are unchanged.
* **Design notes**:
  * `R11`: `addStatusLister` silently ignores registrations while the controller's internal player count is `0`. `PlPlayerController.getInstance()` raises it before a page builds the HUD, and `lib/pages/video/view.dart` and `lib/pages/live_room/view.dart` register status listeners the same way.
  * `R12` reads `_pl.playerStatus`, like the existing `_canTriggerLongPressSpeed`. A second Play or Pause key arriving before the player reports the first change can still toggle twice; the window is the player's event latency.
  * `R10`: the pill is 46 px tall in option lists (it was content-sized at about 40 px). Short lists no longer reserve the old `56 px × n + 16 px` box.
* **Verification** (patches applied, then reverted):
  * `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `No issues found!`. A whole-repo `flutter analyze --no-pub` reports 43 `info` items, all in upstream files this task does not touch.
  * `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `62/62` passed (`36` navigation + `26` player HUD, up from `17`).
  * `./tool/tv_patch.sh status`: `[NOT APPLIED]` for all 38 patches after the revert.
  * Not run on a TV device: live verification of the review fixes is part of `M10.7`.

---

### [2026-10-26] Milestone M10 (Task `M10.4`): `uiScale` Viewport Fix `R9`
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_navigation.dart`
  * `[MODIFY] test/tv_navigation_test.dart`
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Method**: tests first. The 4 new tests ran against the unfixed code on a patched SDK: 3 failed (the three `uiScale ≠ 1.0` cases, on the predicted assertions) and 1 passed (the `uiScale == 1.0` guard). This is the first runtime confirmation of `R9`; the M10.2 review was static reading only.
* **Root cause**: `_TvTraversalCache.evaluateNode` clipped nodes outside user-scrollables to `View.physicalSize / View.devicePixelRatio`. `ScaledWidgetsFlutterBinding` lays the tree out in `physicalSize / (devicePixelRatio × uiScale)`, and `localToGlobal` reports in that space, so the viewport and the node rects were in different spaces whenever `uiScale ≠ 1.0`. At `0.8`, focusables outside scrollables in the right and bottom ~20% (the fullscreen HUD seek bar, non-scrolling right-column tabs, app-bar actions) were unfocusable, and focus recovery could move focus off them. At `1.25`, off-screen nodes outside scrollables counted as visible.
* **Fix**: `_TvTraversalCache.viewportRectOf(RenderBox)` returns `Offset.zero & RenderView.size` of the box's pipeline owner root, memoized per cache and per root. `evaluateNode` uses it in place of the `View` lookup. No `BuildContext` lookup, no inherited dependency, no per-node cost beyond an identity comparison. `_computeFocusedRect` already used the `TvNavigation` root box size, so the focus ring needed no change.
* **Tests** (`test/tv_navigation_test.dart`, group `viewport follows the scaled root view (M10, R9)`): the harness keeps `View.physicalSize` at `1920×1080` and `devicePixelRatio` at `1.0` while `tester.binding.setSurfaceSize` sets the root layout size.
  * `uiScale 0.8` (`2400×1350`): a control in the right band and one in the bottom band are reachable by D-pad in both directions.
  * `uiScale 0.8`: autofocus on a right-band control is kept through the first frames (no recovery away from it).
  * `uiScale 1.25` (`1536×864`): a control at `x = 1700` (beyond the layout width, inside `1920`) is not reachable.
  * `uiScale 1.0` guard: a control beyond the right edge stays unreachable.
* **Verification** (patches applied, then reverted):
  * `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `No issues found!`.
  * `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `66/66` passed (`40` navigation, up from `36`, and `26` player HUD).
  * `./tool/tv_patch.sh status`: `[NOT APPLIED]` for all 38 patches after the revert.
  * Not run on a TV device: the live check at `uiScale 1.0` and `0.8` is part of `M10.7`.

---

### [2026-10-26] Milestone M10 (Tasks `M10.5`–`M10.6`): Unified Focus-Layer Core, Overlay (`SmartDialog`) Focus & Regression Tests
* **Status**: ✅ Completed (both tasks in one commit, as `M9.2`–`M9.3` were)
* **Files Changed**:
  * `[NEW] lib/tv/tv_focus_layers.dart` (`part of 'tv_navigation.dart'`)
  * `[MODIFY] lib/tv/tv_navigation.dart`
  * `[MODIFY] test/tv_navigation_test.dart`
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Problem**: `设置 → 关于 → 版本 → 🎉 发现新版本` left focus and the focus ring on the `/about` page behind the dialog. `SmartDialog` renders in an `Overlay` entry next to the root `Navigator`: no route, no `FocusScope`, and `flutter_smart_dialog` never requests focus, so D-pad and Select kept acting on the hidden page. The storage-permission dialog (`去授权`) has the same bug.
* **What was built** (details in [`PLAN.md` → M10.5](./PLAN.md)):
  1. `_TvFocusLayer` / `_TvFocusLayerProvider` / `_TvFocusLayerStack`: the shared lifecycle every "new layer, focus stays behind" bug needs: save the trigger, promote into the layer, pull focus back if it escapes, restore the trigger on close, and keep the page behind the layer unfocusable with no focus ring.
  2. `_OverlayFocusLayer`, the first provider: an anchor `Focus` above `TvNavigation`'s child separates the root `Navigator`'s focus branch from overlay content; any other branch with a focusable node is a modal layer over the whole `Navigator`. Generic: nothing in `lib/tv` imports `flutter_smart_dialog`.
  3. Integration: per-frame check before the stationary fast path; occlusion in `evaluateNode` and `_computeFocusedRect`; `_reconcileFocusLayers()` (layers, then M9 sheets) at the five existing reconcile call sites; `TvFocusTraversalPolicy.findFirstFocusAmong`, extracted from `findFirstFocusInSubtree`.
  4. A 500 ms ring-settling window after promotion, because the default `SmartDialog.show` transition is a scale and the stationary fast path ignores transforms (measured: the ring stayed 35 px off the button without it).
* **Tests** (11, group `overlay dialogs outside the Navigator (M10, SmartDialog)`): a `FlutterSmartDialog.init` harness mirroring `MyApp._builder`, the real update and permission dialog shapes, and the real Select, D-pad, `SmartDialog.dismiss()` and system Back paths. Run against the original `lib/tv` code, 9 fail and 2 pass (the non-interactive-overlay guard and the stationary fast path). The first-frame startup test does not pin the "trigger must be effectively focusable" guard (it also passes without it); the guard is kept for correctness.
* **Verification** (patches applied, then reverted):
  * `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `No issues found!`.
  * `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `77/77` passed (`51` navigation, up from `40`, and `26` player HUD). All M6/M7/M9 tests and the F1/F13/F14 benchmarks pass with unchanged assertions.
  * `./tool/tv_patch.sh status`: `[NOT APPLIED]` for all 38 patches after the revert; zero diff in upstream files.
  * Whole-repo `flutter test --no-pub`: `127` passed, `2` failed. Both failures are in `test/utils/accounts/deleted_account_test.dart` (upstream account / Hive `buvid` serialization) and fail identically against the unchanged `lib/` code at `HEAD`, so they predate this change and are not touched here.
  * Not run on a TV device: the live check of `设置 → 关于 → 版本` is `M10.7`.
* **Known limitations** (documented, not addressed): several overlay dialogs open at once are one layer, so a second dialog opened over the first does not take focus from it; an overlay with `usePenetrate: true` that contains focusable widgets would still be modal (the app has none).

---

### [2026-10-26] Milestone M10 (Task `M10.7`): Live `<vm-tv>` Verification
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
  * No source change: the verification found nothing to fix.
* **Device and build**: Android TV image (`arm64-v8a`, API 34, `1920×1080`) on the `<vm-tv>` emulator. Release-mode side-by-side build (`com.lemontea.piliplus.tv.dev`) from the `M10.5`–`M10.6` tree with the TV patches applied during the build and reverted straight after; the user's existing `com.lemontea.piliplus.tv` and `.debug` installs were not modified.
* **Verified live** (details and method in [`PLAN.md` → M10.7](./PLAN.md)):

  | Check | Result |
  | :--- | :--- |
  | `设置 → 关于 → 当前版本` opens the real `🎉 发现新版本` dialog | Focus and ring move to `取消`; page behind is dimmed and ringless; Right / Left move between `取消` and `更新`; Up does not escape to the page |
  | Dialog dismissal | Back (page not popped) and Select on `取消` both return focus and ring to `当前版本` |
  | `R8` Hold-Select after D-pad moves | `3.0倍速中`, 3x playback, no play/pause toggle |
  | `R9` at `uiScale 0.80` | Seek bar (bottom band) reachable with Up from the pills |
  | `R10` 29-part video | `选集` opens on the current episode with the ring on it |
  | `R11` / `R12` media keys | Pause and Play are idempotent, PlayPause toggles, label always follows the player |
  | `M9` comment sheet | Opens with the ring on `关闭`; Back restores the exact comment |
  | App resume, `界面缩放` slider dialog, soft-keyboard gate | Unchanged and working |
  | `adb logcat` | `0` `FlutterError` / `FATAL EXCEPTION` / `ANR` / `E/flutter`; app stayed alive |

* **Not run**: `更新` activation (downloads an APK and starts the installer, so it needs the user's go-ahead), Quick Strip Hold-Select on the device, the M6 popup menu on the device, toast / loading on the device, and a real remote or HDMI-CEC sending separate Play and Pause keys.
* **Method notes for future live checks**: hold a key with `input keycombination -t <ms> KEYCODE_DPAD_CENTER KEYCODE_SHIFT_LEFT`; the emulator console `event send` did not deliver key events, and `input keyevent --longpress` is instantaneous. The HUD auto-hides after 5 s, so send each HUD key sequence in a single command. One mis-counted key press toggled a setting in the test install (the theme mode and a switch); both were cycled back to their original values and the test install is separate from the user's data.

---

### [2026-10-26] Milestone M10 (Task `M10.8`): Consolidation I — M6 Popup-Route Promotion on the Shared Focus-Layer Stack
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_focus_layers.dart` (`_TvFocusLayer` becomes an abstract base class with `opened` / `promote` hooks; new `_RouteFocusLayer` and `_RouteFocusLayerProvider`)
  * `[MODIFY] lib/tv/tv_navigation.dart` (the two `showMenu(requestFocus: false)` promotion branches removed; provider registered below the overlay layer)
  * `[MODIFY] test/tv_navigation_test.dart` (one new test; no existing test touched)
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Result**: `tv_navigation.dart` is `47` lines smaller (`54` removed, `7` added) and the popup-menu promotion is no longer a second copy of the lifecycle the overlay layer uses. Behavior is the same by construction and by test.
* **Gate** (from the plan: all existing M6 tests with unchanged assertions): met. The M6 popup test and every other existing test pass untouched. A mutation check (provider removed from the stack) makes the M6 test fail, so the migrated code is what the test exercises.
* **New test**: a `requestFocus: false` popup inside a dialog restores focus in LIFO order (menu → dialog control → page control). It fails without the provider.
* **Verification** (patches applied, then reverted):
  * `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `No issues found!`.
  * `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `78/78` passed (`52` navigation, up from `51`, and `26` player HUD).
  * Not yet run on a TV device: batched into the final live pass after `M10.9`.

---

### [2026-10-26] Milestone M10 (Task `M10.9`): Per-Frame Sheet Cost (`R13`) and Typed Sheet Check (`R15`)
* **Status**: ✅ Completed for `R13` / `R15`. The migration of the M9 sheet bookkeeping onto the focus-layer stack, which `M10.9` also listed, is deferred (below).
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_navigation.dart`
  * `[MODIFY] test/tv_navigation_test.dart` (one new test, `_VisitCounter` helpers; no existing test touched)
  * `[MODIFY] docs/tv/PLAN.md`
  * `[MODIFY] docs/tv/PROGRESS.md`
* **`R13`, measured**: with a frame scheduled on every pump, a zero-focusable sheet's subtree was walked `60` times in `60` frames before and `4` after. The M10.2 review's static claim holds; it only reproduces when frames are actually produced, as they are during playback.
* **Changes** (details in [`PLAN.md` → M10.9](./PLAN.md)): empty-probe guard (12 frames or a focus-tree size change); per-frame sheet inspection gated on sheet state; route poll from a per-scope cached route with no dependency on the focused widget (also used by `TvNavigationObserver.rememberFocusedNode`); `FocusScope.of` replaced by a no-dependency `_scopeOf` in the sheet code; typed `StandardBottomSheet` read (`R15`).
* **Test finding worth keeping**: `tester.pump` only runs a frame when one is scheduled, so tests of per-frame cost need something that keeps frames coming (a running progress indicator), otherwise they pass for the wrong reason.
* **Deferred, with reasons** (`PLAN.md` → M10.9): the `_InlineSheetFocusLayer` migration. Sheet occlusion is per slot, focus handling is non-modal (`userMovedFocus`), restoration happens when a sheet starts closing, and discovery is event-driven, so it needs `isClosing`, a `userMovedFocus` flag and slot-scoped occlusion on the layer interface and would rewrite the most timing-sensitive code for a structural gain only.
* **Verification** (patches applied, then reverted):
  * `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `No issues found!`.
  * `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `79/79` passed (`53` navigation, up from `52`, and `26` player HUD). All M9 tests pass with unchanged assertions.
  * Not yet run on a TV device: batched into the final live pass.


---

### [2026-10-26] Milestone M10 (Task `M10.10`): Smaller Cleanups (`R14`, `R16`–`R20`, `R2`, `R3`, `R5` item 4)
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_player_hud.dart` (`R3`, `R18`, `R19`)
  * `[MODIFY] lib/tv/tv_navigation.dart` (`R14`, `R2` doc, `R5` rename, `R20` constant)
  * `[MODIFY] lib/tv/tv_platform.dart` (`R16`, `R17`, `R2` dead seed key)
  * `[MODIFY] test/tv_player_hud_test.dart` (two new tests; the cadence test now drives the fake clock)
  * `[MODIFY] test/tv_navigation_test.dart` (five new tests; one existing seeding test edited)
  * `[MODIFY] docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/ARCHITECTURE.md` (seeding wording), `docs/tv/README.md`, `docs/tv/README.en.md`, `README.md`, `README.en.md` (TV defaults and the `keyboardControl` dependency)
* **What changed** (details in [`PLAN.md` → M10.10](./PLAN.md)):
  * `R3` / `R18`: seek cadence on the binding's sampling clock; a direction change restarts the acceleration but keeps the virtual target.
  * `R19`: the HUD clock ticks at minute boundaries while the HUD stays open.
  * `R14`: one static frame callback forwards to the mounted `TvNavigation`; `dispose` releases the sheet-tracking state.
  * `R2` / `R5`: `onBack` documented as unused, the dead `'defaultFullScreen'` seed removed, `_TvVerticalFocusIntent` → `_TvArrowFocusIntent`.
  * `R16` / `R17`: the unread seeding marker is gone ("fills missing keys on every launch"), `keyboardControl: true` is seeded, and the HUD's dependency on that switch is documented.
  * `R20`: `TvNavigationObserver.loginQrTabIndex` plus a test that reads the upstream login page to pin the tab order.
* **Test findings worth keeping**:
  * The first `R19` test passed with the clock stopped, because the HUD auto-hid and reopened in the loop and so re-created the clock. Every new test was mutation-checked (the fix undone, the test must fail); this is the one that needed a second draft.
  * `testWidgets` runs on a fake clock that starts at a UTC instant. Code that builds a local `DateTime` from a UTC one (`DateTime(now.year, ..., now.minute + 1)` against `now`) gets a delay that is off by the machine's UTC offset; computing the delay from the sub-minute part avoids it.
  * The `R14` retention fix has no test of its own (see `PLAN.md`); the two lifecycle tests protect the forwarding logic around it.
* **Verification** (patches applied, then reverted):
  * `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `No issues found!`.
  * `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `86/86` passed (`58` navigation, up from `53`, and `28` player HUD, up from `26`).
  * `./tool/tv_patch.sh status`: all patches `[NOT APPLIED]`.
  * Not yet run on a TV device: batched into the final live pass.

---

### [2026-10-26] Milestone M10 (Task `M10.11`): Documentation Sync, Final Device Pass & One Regression Fix
* **Status**: ✅ Completed. Milestone M10 is done.
* **Commits**: `9bb027680` (`ARCHITECTURE.md`), `75edded59` (`REVIEW.md`, READMEs), `3a169e16a` (regression fix, tests, `ARCHITECTURE.md` note), and the commit that carries this entry.
* **Files Changed**:
  * `[MODIFY] docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `README.md`, `README.en.md`
  * `[MODIFY] lib/tv/tv_focus_layers.dart` (route layers only for `PopupRoute`s)
  * `[MODIFY] test/tv_navigation_test.dart` (two new tests)
  * `[MODIFY] docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`
* **Device and build**: Android TV image (`arm64-v8a`, API 34, `1920×1080`) on the `<vm-tv>` emulator. Release-mode side-by-side builds (`com.lemontea.piliplus.tv.dev`) of the final tree, TV patches applied during each build and reverted straight after. The test install was uninstalled at the end; the existing installs were not modified.
* **The finding the pass was for**: the comment sheet on the video page regressed with `M10.8` (the ring went to the Quick Strip's `全屏` instead of into the sheet). Cause, fix and tests are in [`PLAN.md` → M10.11](./PLAN.md). In short: a page pushed over another page was recorded as a popup-style route layer for its whole lifetime, and the stack pulled focus to the page's first control whenever the sheet code parked focus on the scope node.
* **Verified live** (the checks marked "after the fix" ran on the fixed build; the others ran on the build before it and do not touch the changed code):

  | Check | Result |
  | :--- | :--- |
  | `设置 → 关于 → 当前版本` update dialog (before and after the fix) | Ring on `取消`; Right moves to `更新`; Up stays in the dialog; Back closes it and the ring returns to `当前版本` with the About page still open |
  | Settings popup menu `动态展示` (before and after the fix) | Opens with the ring on `全部`; Down moves to `投稿`; Back closes it, the ring returns to `动态展示` and the value is unchanged |
  | Comment sheet `评论详情` | **Before the fix: ring on `全屏` (regression), also on a second open.** After the fix: ring on `关闭`; Back restores the ring to the exact comment |
  | Fullscreen HUD | Opens on `暂停`; the media Pause key flips the label to `播放` and pauses (`R11` / `R12`) |
  | HUD clock (`R19`) | Stayed open for about 30 s across a minute boundary (D-pad activity every 3.5 s): `12:13` → `12:14` |
  | HUD `选集` dialog, after the fix | Opens with the ring on the current episode (4th of 25), `R10`; Back closes it |
  | App start, home, sidebar, `我的`, settings, route focus memory | Working; Back from settings put the ring on the gear again |
  | `adb logcat` over the fixed-build runs | `0` `FATAL EXCEPTION` / `E/flutter` / `FlutterError` / ANR |

* **Not run**: `更新` activation (it downloads an APK and starts the installer, so it needs the user's go-ahead); Quick Strip Hold-Select and the `R18` direction change on the device (covered by the unit tests); a real remote or HDMI-CEC sending separate Play and Pause keys; toast and loading overlays on the device.
* **Method notes for future live checks**:
  * The HUD auto-hides after 5 s without a key, so send every HUD key sequence in one command. From a hidden HUD, `退出全屏` is Up, Up, Up, Select.
  * `adb shell input keyevent` sends key down and key up together.
  * To trace a focus path on the device, add temporary `print` lines to a throwaway release build and read them with `adb logcat`; revert the sources afterwards. One log line per `requestFocus` call site (a private `FocusNode` extension used inside the cascades) found the culprit in two rebuilds.
  * Unit tests of focus handoff must keep frames coming (a spinner stands in for the video texture) and must put the trigger inside the covered body; `pumpAndSettle` hides this class of bug.
  * Do not run `dart format` on `tv_navigation.dart` or `test/tv_navigation_test.dart`: it rewrites unrelated lines.
* **Verification** (patches applied, then reverted):
  * `flutter analyze --no-pub lib/tv/ test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `No issues found!`.
  * `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `88/88` passed (`60` navigation, up from `58`, and `28` player HUD).
  * `./tool/tv_patch.sh status`: all patches `[NOT APPLIED]`. Privacy scan of the added lines: clean.
  * The rest of the suite (`test/utils`, `video_utils`, `thread_ripper`) has `2` failures, both in `test/utils/accounts/deleted_account_test.dart`, an upstream account-deletion test that imports nothing from the TV layer. `M10` changed no file under `lib/` outside `lib/tv/`.

---

### [2026-10-26] Milestone M10 (Task `M10.12`): Post-Implementation Review Fixes (`R21`–`R24`)
* **Status**: ✅ Completed
* **Files Changed**:
  * `[MODIFY] lib/tv/tv_focus_layers.dart` (`R22`, `R24`)
  * `[MODIFY] lib/tv/tv_player_hud.dart` (`R21`, `R23`)
  * `[MODIFY] test/tv_navigation_test.dart`, `test/tv_player_hud_test.dart`
  * `[MODIFY] docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/REVIEW.md`
* **Findings and fixes** (details in [`PLAN.md` → Task M10.12](./PLAN.md)):
  1. `R21`: option-dialog rows are measured from the label's text style and scale instead of a fixed 52 px, so labels are not clipped at large font sizes.
  2. `R22`: text selection handles, toolbars and context menus (root overlay, under a `TextFieldTapRegion`) are no longer treated as modal overlay layers.
  3. `R23`: `mediaPlay` / `mediaPause` call the idempotent `play()` / `pause()` instead of toggling from a status that lags behind.
  4. `R24`: focus scopes are never overlay promotion targets, so a `FocusScope`-wrapped dialog no longer re-promotes every frame.
* **Verification** (patches applied, then reverted):
  * `flutter analyze --no-pub lib/tv test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `No issues found!`.
  * `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart`: `92/92` passed.
  * With only the `lib/tv` changes reverted, all four new tests fail: `R21` on a clipped label (`23.6` px of `32` px), `R23` on a second toggle, `R24` on focus not reaching the button, and `R22` on the field's selection overlay already being gone (the selection handles share the toolbar's root overlay and `TextFieldTapRegion`).
  * `./tool/tv_patch.sh status`: all patches `[NOT APPLIED]`. Not verified on a device.

---

### [2026-10-26] Milestone M10 (Task `M10.13`): Fewer Upstream Merge Conflicts
* **Status**: ✅ Completed
* **Why**: the sync job's merge of `lemonteaau/PiliPlus` `774871080` conflicted in `.github/workflows/sync-upstream-build.yml` and `lib/utils/connectivity_utils.dart`. It was resolved by hand in `26e8781c8` (merge verified on Flutter `3.47.8`: all 38 patches apply, no analyzer errors in `lib`, TV tests `92/92`).
* **Files Changed**:
  * `[NEW] .github/workflows/tv-sync-build.yml`: the fork's workflow, unchanged except for its header comment, `name` (`Sync upstream and build PiliPlus TV`) and concurrency group (`tv-sync-build`).
  * `[MODIFY] .github/workflows/sync-upstream-build.yml`: restored to upstream's exact content and disabled in Actions (it syncs `bggRGjQaUbCoE/PiliPlus` and builds every platform).
  * `[MODIFY] lib/tv/tv_platform.dart`: `TvPlatform.isOnWifiOrEthernet()`.
  * `[MODIFY] lib/utils/connectivity_utils.dart`: one-line hook plus import; otherwise identical to upstream.
  * `[MODIFY] test/tv_navigation_test.dart`: Ethernet / Wi-Fi / mobile / none cases on TV.
  * `[MODIFY] docs/tv/README.md`, `README.en.md`, `REVIEW.md`, `ARCHITECTURE.md`, `PLAN.md`, `PROGRESS.md`.
* **Not avoidable by this change**: other fork hooks in upstream files (`lib/main.dart`, `player_focus.dart`) can still conflict when upstream rewrites the same lines.

---

## Detailed Task Log (Phase 5: Playback Stability, CI Checks, Focus Engine & Player HUD)

### [2026-10-26] Phase 5 Planning: Objectives Alignment for M11–M15
* **Status**: ✅ Completed (planning only; no code changed)
* **Branch**: `docs/tv-plan-m11-m15`, the first change made under Execution Rule 5.
* **Files Changed**:
  * `[MODIFY] docs/tv/PLAN.md` (Execution Rule 5, Phase 5 roadmap, Milestones M11–M15)
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Inputs**: a review of the TV architecture and the player HUD (summarized below), then a question-and-answer session on four goals: a new focus engine, missing HUD functions with a refined layout, TV checks in CI, and the playback freeze on the physical TV.
* **Architecture review summary**:
  1. The three-tier isolation works (fewer than 30 lines across 5 upstream files under `lib/`), but the focus engine guesses intent from widget types and size ratios, picks targets with a first-match rule chain, and recovers focus from five entry points coordinated by flags. Each new upstream layout has needed new special cases (M6, M7, M9, M10).
  2. CI never ran analyze or the TV tests before releasing.
  3. The player HUD is a separate UI because upstream's player is built for a pointer and a keyboard-shortcut handler. It re-implements several upstream menus (its quality picker has already drifted from upstream's) and lacks subtitles, audio quality, decode format, super-resolution, AI translate, highlights, the danmaku chart and the settings sheet. Upstream's menus are reachable without upstream edits (`HeaderMixin`, `headerCtrKey`).
* **Answers**:

  | Topic | Answer |
  | :--- | :--- |
  | Upstream's own APK on the same TV | Not tried yet |
  | When the freeze started | Unknown: the M5 pass did not play the same videos |
  | Which videos freeze | Some, quality-related |
  | Debugging on the TV | Network adb from the development machine |
  | Most urgent goal | The playback freeze (M12) |
  | Shipping work in progress | Branches, release on merge; no pre-release APKs |
  | A failing CI check | Blocks the release; the checks also run on pull requests |
  | CI scope | TV tests and TV analyze |
  | Focus engine approach | Staged and parity-gated |
  | Returning to a column | Restore the last item focused there |
  | Focus problems seen on the TV | Odd jumps; a lost or missing ring; a laggy D-pad |
  | Where the D-pad lags | Everywhere |
  | HUD look | Upstream's layout and icons at TV size, with the focused button's label shown |
  | HUD menus | Upstream's own panels |
  | Live room | Video first, live later (M15) |
  | Old focus rules after the switch | Kept one release behind a hidden switch |

* **Consequences recorded in the plan**:
  * Device tests use local `-Pdev` release builds over network adb. Debug builds are not used for codec or performance work: they use a different hardware-decoding default and run Dart code much slower.
  * The recorded D-pad paths (M13.3) encode correct behavior, not today's, and M13 starts with an on-device baseline (M13.0) because the existing traversal benchmark was measured on a development Mac.
  * Ordering: M11 → M12 → M13 and M14 → M15. M11 runs while the device is prepared for M12; M14 can run alongside M13.1–M13.2.
* **Open inputs** (owner: user): the M12 device details and test videos; the list of screens with focus problems for M13.0; branch protection on `main` for M11.3; the M14.1 button-list discussion.

---

### [2026-10-26] Milestone M11 (Tasks `M11.1`–`M11.3`): TV Checks in CI
* **Status**: ✅ Completed (branch protection on `main` is a user action, below)
* **Branch**: `ci/tv-checks-m11`
* **Files Changed**:
  * `[NEW] .github/workflows/tv-checks.yml`: job `TV analyze and tests`. Triggers: `pull_request` into `main`, `workflow_call` (input `ref`, the commit to check) and `workflow_dispatch`. Steps: checkout, Flutter from `pubspec.yaml`, `lib/scripts/patch.ps1 android` (which also runs `flutter pub get`), `flutter analyze --no-pub --no-fatal-infos` on `lib/tv`, the three hook files and the two TV tests, then `flutter test --no-pub` on the TV tests. Read-only permissions; a newer push to a pull request cancels its older run, release runs are never cancelled. Before the tests it installs `libgtk-3-dev`, `libx11-dev` and `libxi-dev`: `flutter test` builds native assets for the Linux host, and the `cnativeapi` build hook runs `pkg-config` for `gtk+-3.0`, `x11` and `xi` (the first run on GitHub failed there, before any test ran; analyze had passed).
  * `[MODIFY] .github/workflows/tv-sync-build.yml`: new `checks` job calls `tv-checks.yml` with the sync job's `commit_sha`, alongside `android`; `release` needs `checks` and `android` and runs only when both succeeded. The release notes say the checks passed.
  * `[MODIFY] docs/tv/README.md`, `README.en.md`: the TV checks, the release gate and the branch-protection setting; the local sync guide uses the same analyze command as CI and pushes a branch for a pull request instead of pushing to `main` (Execution Rule 5); Flutter version corrected to `3.47.8`.
  * `[MODIFY] docs/tv/PLAN.md`, `PROGRESS.md`.
* **Design notes**:
  * Docs-only pull requests run the checks too: a required check that is skipped by a path filter would keep the pull request waiting forever.
  * The sync job pushes the version tag before the build (see the comment in `tv-sync-build.yml`), so a red check can leave a tag without a release. The update check reads releases, not tags, and the next run force-moves the tag, so this is harmless.
  * The hook files are the upstream files that import `package:PiliPlus/tv/...`: `lib/main.dart`, `lib/pages/video/widgets/player_focus.dart`, `lib/utils/connectivity_utils.dart`.
* **Verification** (locally, Flutter `3.47.8`, patches applied with `./tool/tv_patch.sh apply`, then reverted):
  * The workflow's analyze command: `No issues found!`.
  * The workflow's test command: `95/95` passed.
  * Both workflow files parse as YAML.
* **Verification on GitHub** (`M11.3`):
  * This branch's pull request: **TV analyze and tests** green (analyze `No issues found!`, `95 tests passed`).
  * A throwaway draft pull request on top of this branch, adding `test('M11.3 deliberate failure', () => expect(1, 2))` to `test/tv_player_hud_test.dart`: the check went red (`95 tests passed, 1 failed`), naming the deliberate test. Closed unmerged and its branch deleted. Without branch protection GitHub still reported it mergeable (`UNSTABLE`), which is why the protection setting below is needed.
  * `./tool/tv_patch.sh status`: all 38 patches `[NOT APPLIED]`.
  * Release run after merging pull request #2 (merge commit `97d87d90b`): `Build Android APKs` and `TV checks / TV analyze and tests` started together; analyze `No issues found!`, `95 tests passed`. The checks took about 11 minutes against the build's 7.5 (cold caches plus the `apt-get` step), and `Publish custom release` started only after both finished. Release `v2.1.6.2-fork.5799` was published with the three APKs, and its notes say `Checks passed: TV analyze and tests.`
* **Remaining (user action)**: GitHub → Settings → Branches → protect `main` and require `TV analyze and tests`; a failing pull request then shows as blocked instead of `UNSTABLE`.

---

### [2026-10-27] Milestone M12 (Tasks `M12.1`–`M12.2`, Device Session 1): Device Profile, Codec List and First Reproduction
* **Status**: `M12.1` ✅ Completed; `M12.2` 🔄 In Progress (the freeze is reproduced and its mechanism located; the remaining matrix needs a `-Pdev` build, below)
* **Branch**: `docs/tv-m12-device-profile` (docs and a device tool only; no app code changed)
* **Files Changed**:
  * `[NEW] tool/tv_codecs.sh`, `tool/tv_codecs/CodecDump.java`: print, over adb, every decoder that `MediaCodecList` reports on a device (the list the app sees) with the sizes, frame rates, performance points and profile/level pairs it claims. A small dex runs through `app_process`, so no app install and no root are needed. Added because third-party apps (AIDA64) don't show what an app's `MediaCodecList` returns.
  * `[MODIFY] docs/tv/README.md`, `README.en.md` (the tool), `docs/tv/PLAN.md`, `PROGRESS.md`.
* **Inputs from the user**: network adb to `<physical-tv>`; the freeze hits every video at 4K and above, 1080P60 is the highest quality that plays; upstream's own APK (`com.lemontea.piliplus`, build 5746) freezes and crashes the same way (driven over scrcpy, since it has no TV controls); two freezing videos, `BV1NGZtBwELa` and `BV1fiHN6zEfx`; `BV1kMxM6FECM` (4K) didn't freeze in this session but was very laggy with many artifacts on the panel. The account has 大会员, so 4K is offered. The TV build's playback settings are the defaults (`硬解模式` `mediacodec,auto-safe`, `视频同步` `display-resample`, codec order AVC then AV1, thread ripper on), checked on the device.
* **Device profile (`M12.1`)**:

  | Item | Value |
  | :--- | :--- |
  | Model | Hisense `SmartTV 4K FFM` (manufacturer HVCL, device `wutaishan`) |
  | SoC | MediaTek MT9690 (`ro.board.platform=merak`), 4 × Cortex-A73 (`CPU part 0xd09`) running a 32-bit userspace: `armeabi-v7a` only, no 64-bit ABI |
  | GPU | Mali (`ro.hardware.egl=mali.mt9690`), OpenGL ES 3.2 |
  | RAM | 3.7 GB, plus 1 GB swap; `dalvik.vm.heapgrowthlimit` 192 MB |
  | Android | 14 (API 34), kernel 5.15 |
  | Panel | 3840 × 2160 at 60 Hz, one display mode; the UI runs at an override of 1920 × 1080 (density 320). HDR types reported: Dolby Vision, HDR10, HLG, HDR10+ |
  | Video decoders (hardware) | `c2.mtk.avc`, `c2.mtk.hevc`, `c2.mtk.av1`, `c2.mtk.vp9`, plus MPEG-2/4, H.263, VP8, VC-1, AVS/AVS2, SHVC, MJPEG, five Dolby Vision decoders and secure variants. AVC, HEVC, AV1 and VP9 each claim up to 4096 × 2304, a `3840x2160@60` performance point and 60 fps at 3840 × 2160; HEVC lists Main, Main10, HDR10 and HDR10+, AV1 lists Main 8-bit and 10-bit with HDR10 and HDR10+ |
  | Video decoders (software) | `c2.android.*` for AVC, HEVC, AV1, VP8, VP9, MPEG-4, H.263 |

  * Consequence: the decoders *claim* every stream bilibili serves up to 4K60, so filtering streams by `MediaCodecList` alone (one of the M12.3 directions) would not have excluded the freezing streams.
* **Evidence already on the device**:
  * The system dropbox holds 14 ANR reports for the app between 2026-10-24 and 2026-10-27: TV builds 5745 (5), 5762 (4) and 5793 (2), and upstream's build 5746 (3). All 14 have the same shape: the Android main thread (which runs Dart since Flutter merged the UI and platform threads) waits on a condition variable inside `libmpv.so` at the same offset (`+0x307c84`, not an exported symbol; the shipped `libmpv.so` has no symbol table), while the decoding thread sits in `MediaCodec.dequeueOutputBuffer`. `ApplicationExitInfo` records these exits as ANR kills (`Input dispatching timed out`, about 5 s after a key or touch event); none was a low-memory kill. So the "crash" is an ANR, the same in upstream's APK and ours.
* **Live reproduction (`M12.2`, session 1)** — installed TV release build 5799, default settings, logcat plus CPU and memory every 3 s:

  | Video | Stream | Result |
  | :--- | :--- | :--- |
  | `BV1kMxM6FECM` | 4K 59.94 fps AVC (`c2.mtk.avc.decoder`, 3840 × 2160; first recorded here as 29.97 fps, corrected in session 2) | Kept playing for 5+ minutes, including seeks and the HUD; about 21.5 of 60 frames per second reached the renderer (2–27 per second). The user saw heavy lag and many artifacts on the panel. CPU 0.7–2 cores of 4, graphics memory about 200 MB |
  | `BV1NGZtBwELa` | 4K 29.97 fps AVC | Opened over the previous video: froze after about 10 s |
  | `BV1fiHN6zEfx` | 4K 59.94 fps AVC | Fresh process: first frame decoded, then frozen about 3 s later; only 2 frames reached the renderer. Same result a second time with `视频同步` set to `audio` (setting restored afterwards) |

  * **What the freeze is**: from the moment the picture stops, the codec HAL logs `C2BqBuffer: last successful dequeue was … us ago, … consecutive failures` every 5 s, and the count only grows (still failing 230 s later). The hardware decoder can no longer get an output buffer back from the surface it decodes into, so no new frame is produced; the app's CPU drops to about 5 %. It never recovers on its own: after leaving the page, the shared player keeps the stalled decoder, and the next video opens with a black player. The main thread stayed responsive in these runs; the ANRs on record come from a later Dart call that needs mpv's core while that core is stuck in the decoder.
  * **The output path that stalls** (`hwdec=mediacodec`, media_kit's default `vo=gpu` on Android): MediaCodec decodes in surface mode into an `AImageReader` (mpv's `hwdec_aimagereader`; the reader thread is named `ImageReader-16x16f22u256m5`, i.e. at most 5 images); mpv's video-output thread imports each frame into GLES, and on this SoC every 4K frame goes through MediaTek's `Detile` step inside our process (`is_tiled_yuv: 1`, logged once per frame); mpv renders into a `SurfaceTexture` that media_kit sizes to the video (`android-surface-size` 3840 × 2160); Flutter then composites that texture into its 1920 × 1080 UI.
  * **Side finding**: opening a video while another is loaded makes Android's `ResourceManagerService` reclaim the app's own hardware decoder (`MediaCodec::reclaim … Released by resource manager`), and short-lived 4K decoders open in ByteBuffer (copy) mode, which the MediaTek driver rejects (`mtk_vcodec_unsupport=1`, `VIDIOC_STREAMON failed`). This is a likely source of the `无法加载解码器 … 可能会切换至软解` toast; not yet confirmed.
* **Hypothesis update** (for `M12.3`):
  * Refuted: "the hardware decoder can't open 4K, mpv falls back to software decoding, and the CPU starves". The hardware decoder opens and decodes 4K AVC; the freeze happens with the CPU nearly idle; free memory stayed around 850 MB during the stalls. (During upstream's ANR at 15:43 the TV was short of memory, 231 MB available and swap full, but the same stall happens without that.)
  * New leading hypothesis: at 4K, the path from decoder output back to the decoder (`AImageReader` → mpv's GLES import with detiling → 4K render target → Flutter) is too slow on this SoC, and at some point every output buffer is held on the consumer side while mpv's core waits inside the decoder for a new frame: a deadlock that only a process restart clears. `video-sync` is not the trigger (same with `audio`).
* **Next (rest of `M12.2`)**, with an uncommitted `-Pdev` build and mpv logging at `v` sent to logcat (the dev build installs next to the normal app, so it needs a QR login for 4K):
  1. mpv's own log around the stall: which frames the decoder and the video output hold.
  2. `vo=mediacodec_embed` (MediaCodec renders straight into Flutter's surface: no `AImageReader`, no GLES import or detiling in our process; mpv then can't draw subtitles or run shaders).
  3. The render target capped at 1920 × 1080 instead of the video's size.
  4. `hwdec=mediacodec-copy` and `no` at 4K, and HEVC and AV1 at 4K (only AVC was tested).
  5. 1080P60 for 10 minutes as the known-good baseline on the same videos.
* **Open inputs** (owner: user): a QR login on the `-Pdev` build when the instrumented runs start.

---

### [2026-10-27] Milestone M12 (Task `M12.2`, Device Session 2): Instrumented Dev Build, the Deadlock Traced, and the 4K Matrix
* **Status**: 🔄 In Progress. The freeze's mechanism is traced to the buffer level and one output path avoids it at every 4K codec, but 4K60 on that path panicked the TV's kernel three times (below).
* **Branch**: `docs/tv-m12-device-profile` (docs only; the instrumentation below is not committed)
* **Build**: a `-Pdev` release build (`ORG_GRADLE_PROJECT_dev=true flutter build apk --release --target-platform android-arm`, TV patches applied for the build and reverted straight after) with uncommitted instrumentation in `lib/plugin/pl_player/controller.dart`: mpv's log is printed to logcat at a chosen level; a text file in the app's external files dir (`Android/data/com.lemontea.piliplus.tv.dev/files/`, writable over adb) overrides `vo`, `hwdec` and any mpv option for the next player, can cap the `vo=gpu` render target, and turns on a readout of mpv's frame counters every 2 s. The user signed the dev app in with the app's own 设置 → 关于 → 导出/导入登录信息; the dev app's default quality was set to 4K and its codec preference changed per run. The user's normal app was not touched in this session.
  * Lesson: marking the dev build type debuggable (to get `run-as` and `debuggerd`) makes Flutter's Gradle plugin build in debug mode: no `libapp.so`, Dart in JIT, and the debug `hwdec` default. The first build did this and was caught before installing; the dev build must stay non-debuggable.
* **The deadlock, from mpv's and FFmpeg's trace log** (`BV1fiHN6zEfx`, 4K60 AVC, default `vo=gpu`):
  1. At 4K the decoder exposes 5 output buffers (indices 0–4). At 1080p no MediaTek `Detile` step runs at all; at 4K every buffer is tiled, and the decoder decodes straight into these buffers, which also serve as its reference frames.
  2. After the resume seek, mpv renders 2 frames (`Releasing output buffer … with render=1`), drops 1, and keeps 2 decoded frames pending while it waits for the next one.
  3. From then on FFmpeg only logs `No output buffer available, try again later`, and 1.5 s later the codec HAL starts logging `C2BqBuffer … consecutive failures`. Only 2 frames are ever rendered.
  4. So it's a circular wait. The decoder needs a free buffer, but 4 of its 5 are held outside it: the 2 rendered ones by the `AImageReader` and mpv's GLES import, the 2 pending ones in mpv's queue. mpv won't render the pending frames before the decoder delivers another one.
  * Not the trigger: `video-latency-hacks=yes` (mpv queues fewer frames) still deadlocks the same way; capping the `vo=gpu` render target at 1920 × 1080 still deadlocks (before the cap even applies); `video-sync=audio` (session 1).
  * With `vo=gpu`, mpv's image-reader path imports every frame anew (one MediaTek `Detile` per frame in our process); with `vo=mediacodec_embed`, `Detile` runs about 8 times per run, once per buffer. That per-frame import is why 4K was laggy even when it didn't deadlock.
* **Matrix** (dev build, about 60 s each; dropped frames from mpv's `frame-drop-count`; "deadlock" means the picture froze within seconds and `C2BqBuffer` failures kept growing):

  | Video | Stream | `vo=gpu` (default) | `vo=mediacodec_embed` |
  | :--- | :--- | :--- | :--- |
  | `BV1fiHN6zEfx` | 4K 59.94 fps AVC | Deadlock (5 runs) | Plays; 115 dropped in about 50 s (3.8 %) |
  | `BV1kMxM6FECM` | 4K 59.94 fps AVC | Deadlock at the resume position (limped along at about 21 fps in session 1) | Plays; 87 dropped in 60 s (2.4 %) |
  | `BV1NGZtBwELa` | 4K 29.97 fps AVC | Deadlock (session 1) | Plays; 0 dropped in 58 s |
  | `BV1fiHN6zEfx` | 4K 59.94 fps HEVC (`c2.mtk.hevc.decoder`) | Deadlock | Plays; 482 dropped in 56 s (14 %) |
  | `BV1fiHN6zEfx` | 4K 59.94 fps AV1 (`c2.mtk.av1.decoder`) | Deadlock | Played 40 s, 189 dropped (7.8 %); then the TV rebooted (below) |
  | `BV1fiHN6zEfx` | 1080P60 AVC | Plays; 69 dropped in 60 s (1.9 %) | Plays; 6 dropped in 54 s (0.2 %) |
  | `BV1fiHN6zEfx` | 1080p 29.97 fps AVC (logged out) | Plays; no `Detile`, no `C2BqBuffer` failures | Plays |

  * `hwdec=mediacodec-copy` at 4K60 AVC: the decoder opens in ByteBuffer mode and never deadlocks, but copying 4K frames through the CPU is far too slow (the picture changed about 3 times in 45 s, at 1–3.5 cores). Not an option.
* **TV reboot**: at about 17:35, after 40 s of 4K60 AV1 with `vo=mediacodec_embed`, the TV rebooted by itself (confirmed by the user). Logcat stops mid-stream at 17:34:59 with no shutdown, sleep or Wi-Fi messages. After reconnecting (wireless debugging gets a new port after a reboot):
  * `sys.boot.reason` is `kernel_panic,miup_hit_panic[cid:0xe000 …]`. The previous boot's kernel log (dropbox `SYSTEM_LAST_KMSG`) shows the memory-protection unit catching hardware client `CID 0xE000` reading a protected address (`[MIUP][HIT][CID:0xE000 read address: 0x1C3C5FD80 - 0x1C3C5FD9F block:24`), then `System Panic`. The panic notifiers that report it include the picture-quality driver (`pq_panic_notify`) and the AI accelerator driver (`[MDLA][MIUP]`). At that moment the decoder held 11 frame buffers of 15.6 MB for the stream (`vdec_fb`, owner `vid234.deque`).
  * The kernel had been up for 542,051 s (about 6.3 days): the TV survived all earlier freezes and ANRs without a reboot, and this was the first kernel panic in that time.
  * An app can't cause a memory-protection hit by itself; this is a fault inside the TV's video or picture-quality pipeline that our output path triggered once.
  * **Repeat** (with the user's go-ahead, accepting another reboot): the same video, 4K60 AV1 with `vo=mediacodec_embed`. The 2-minute measurement window saw 115 s of playback, 706 frames dropped (10.2 %), no `C2BqBuffer` failures and no panic, and was first recorded here as "doesn't reproduce". That was wrong: the run script didn't stop playback when the window ended, the stream kept playing, and the TV panicked again about 3 min 10 s into playback (kernel uptime 788.6 s, about 17:51:10). Same signature: `miup_hit_panic`, client `CID 0xE000`, block 24 (read address `0x1C3EAE200`), the same 11 decoder buffers of 15.6 MB. The run script now force-stops the dev app at the end of every run.
  * So 4K60 AV1 on `vo=mediacodec_embed` panicked the TV in both sessions it was played in, after about 40 s and about 190 s.
  * **10-minute 4K60 AVC run** (with the user's go-ahead, accepting a reboot; `BV1kMxM6FECM`, codec preference AVC only): 141 s of playback with 104 frames dropped (1.2 %) and no `C2BqBuffer` failures, the smoothest 4K run so far. Then the TV panicked about 2.5 minutes in (kernel uptime 435.5 s, about 17:58:45) with the same signature: `miup_hit_panic`, `CID 0xE000`, block 24 (read address `0x1C3BFD500`).
  * Three panics, all at 4K60 on `vo=mediacodec_embed` (AV1 twice, AVC once), after 40 s, 190 s and 150 s of playback. The shorter runs on this path (4K30 AVC, 4K60 HEVC, 1080P60, about a minute each) didn't panic, which doesn't show they're safe. With `vo=gpu`, 4K deadlocks within seconds, so that path never played 4K long enough to compare; the user's normal app ran for 6.3 days without a panic, through all the earlier freezes.
* **What this means for `M12.3`**:
  * The freeze is not a decoder capability problem and not CPU starvation. It's a buffer deadlock between MediaTek's tiled 4K output and mpv's `vo=gpu` image-reader path, which media_kit uses by default on Android, so upstream's APK has it too.
  * Candidate fix: `vo=mediacodec_embed` for TV playback (`VideoControllerConfiguration(vo: 'mediacodec_embed', hwdec: 'mediacodec')`). It removes the deadlock at every 4K codec tested and is also smoother at 1080P60. Costs to check: mpv's GLSL shaders (super-resolution, `超分辨率`) can't run; subtitles should be unaffected because PiliPlus draws them in Flutter (`SubtitleView`), to be verified; screenshots and the `video-rotate` option need checking; but 4K60 on this path panicked the TV's kernel three times (AV1 twice, AVC once) within minutes, so it is not a fix for 4K on this TV.
  * Other options to weigh: a 1080P60 quality cap as the TV default (safe, loses 4K); a stall watchdog that reloads at a lower quality when `time-pos` stops moving while playing; preferring AVC at 4K (fewest drops).
* **Next**: the `M12.3` write-up and decision. 4K is not playable on this TV with either mpv output path: `vo=gpu` deadlocks within seconds, `vo=mediacodec_embed` crashes the TV within minutes. 1080P60 played cleanly on both paths in short runs, so a 1080P60 cap on TV is the leading candidate; a long 1080P60 run on the chosen path belongs in `M12.5`.

---

### [2026-10-27] Milestone M12 (Task `M12.3`): Root-Cause Summary and Fix Options (Proposal)
* **Status**: 🔄 Proposal written; the fix and the "done" bar wait for the user's decision (discussion gate). No code changed.
* **Branch**: `docs/tv-m12-device-profile`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Task M12.3: root cause, options A–E, recommendation, proposed "done" bar), `docs/tv/PROGRESS.md`.
* **`M12.2` closed**: the matrix ran quality (4K60, 4K30, 1080P60, 1080p30) × codec (AVC, HEVC, AV1) × output (`vo=gpu`, `vo=mediacodec_embed`) × hardware decoding (`mediacodec`, `mediacodec-copy`), plus upstream's APK (from the user and the ANR reports). Not run: thread ripper off and software decoding. The stall happens with data already buffered (the demuxer keeps reading), so the download path doesn't matter; and software decoding at 4K would be slower than `mediacodec-copy`, which already manages only a few frames per minute.
* **Summary**: two faults, both only at 4K and above on this MediaTek TV. (1) The reported freeze is a buffer deadlock between MediaTek's tiled 4K decoder output and media_kit's default `vo=gpu` path; the ANR follows when Dart waits on mpv's stuck core. (2) The alternative `vo=mediacodec_embed` path avoids the deadlock but triggers a firmware kernel panic within minutes at 4K60. So 4K can't play on this TV either way, while 1080P60 plays on both paths.
* **Recommendation**: option B in `PLAN.md`: a 1080P60 TV default, plus a hard cap at 1080P60 on MediaTek TV SoCs (detected through `TvBridge`), applied before the stream is picked and in the HUD's quality dialog; other TVs keep 4K. Keep `vo=gpu`.
* **Housekeeping**: the instrumentation stays uncommitted (saved as a patch outside the repository for the `M12.5` runs); the working tree is clean. The `PiliPlus TV dev` app is still installed on `<physical-tv>` and signed in through the app's login import; it should be uninstalled when M12 is done.


---

### [2026-10-29] Milestone M12 (Task `M12.3`): Option F Added, ExoPlayer for HDR and Dolby Vision
* **Status**: 🔄 Still awaiting the user's decision; option F added at the user's request. No code changed.
* **Branch**: `docs/tv-m12-device-profile`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Task M12.3: option F), `docs/tv/PROGRESS.md`.
* **Question**: the user asked how much work a second player, ExoPlayer, would take so that HDR and Dolby Vision can play.
* **Findings from the code**: the app already requests HDR, Dolby Vision, 4K and 8K streams (`fnval` 4048 in `lib/http/video.dart`), and the panel reports Dolby Vision, HDR10, HLG and HDR10+ (M12.1). Today mpv renders into a texture that Flutter composites in SDR, so HDR reaches the panel at best tone-mapped. Only a `SurfaceView`, which gets its own hardware layer, can carry HDR to the panel; ExoPlayer through a Flutter `Texture` would still be SDR and is in effect the `vo=mediacodec_embed` path that panicked the kernel. The player is tied to media_kit in `lib/plugin/pl_player/controller.dart` (player creation, the `edl://` merge of video and audio, mpv options) and about 15 other files use media_kit or the player directly; mpv-only features are the GLSL shaders (`超分辨率`), audio normalization (`lavfi-complex`), `video-rotate` and screenshots.
* **Proposal**: F1, a 1–2 day spike on `<physical-tv>` (go/no-go on the kernel panic, HDR and Dolby Vision), then F2, an opt-in ExoPlayer for videos on TV only (about 9–13 days). Independent of B: B can ship first, and F2 would lift B's cap whenever ExoPlayer plays the video.
* **Open input** (owner: user): the five-minute check with another app on the TV (for example 云视听小电视) at 4K60 and 杜比视界.

---

### [2026-10-29] Milestone M12 (Task `M12.3`): Option F, Prior Work in PiliPlus Forks
* **Status**: 🔄 Still awaiting the user's decision. Research only; no code changed.
* **Branch**: `docs/tv-m12-device-profile`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (option F: prior work, F1 and F2 based on it, costs), `docs/tv/PROGRESS.md`.
* **Method**: read upstream PR 2145 (`gh pr view`, `gh pr diff`); fetched the Android build file of each of the 660 upstream forks pushed to since they were made and looked for Media3 or ExoPlayer (five hits); searched repositories and code for PiliPlus derivatives with HDR, ExoPlayer or TV work; read each hit's player code.
* **Findings** (details in `PLAN.md`, option F):
  * Upstream PR 2145 (an HDR-only Media3 player: `PlayerView` in a platform view, `MergingMediaSource`, `COLOR_MODE_HDR`) was closed unmerged on 2026-07-02 without a comment. Upstream's HDR issues were closed as not fixable.
  * `kkren/PiliPlus` has a Media3 option for every video on the same approach, the same thread-ripper proxy as this fork, and armeabi-v7a APKs: the closest base for F. `AvalonUltra/PiliPlus` keeps PR 2145's Kotlin merged with upstream.
  * `yifgu/PiliPlus` plays Dolby Vision Profile 5 only through a real Dolby Vision decoder; its codec check suggests Bilibili's 杜比视界 is Profile 5, which mpv can't show correctly.
  * `loneshu7/PiliPlusPlus` and `ws2bhhh/PiliPlus-mod` draw Media3 through a Flutter texture (no real HDR); loneshu7's has Media3 versions of audio normalization and super-resolution.
  * `chenx-dust/PiliPlus` keeps mpv and draws `vo=mediacodec_embed` into a `SurfaceView` platform view: HDR10, not Dolby Vision Profile 5.
  * None of them was tested on a TV, and all HDR-capable ones use Hybrid Composition for the `SurfaceView`.
* **Consequences for option F**: F1 adapts kkren's and PR 2145's Kotlin plus yifgu's Dolby Vision decoder rule instead of starting from scratch, and also measures frame times under Hybrid Composition with danmaku on; F2 probably shrinks by 3–4 days, and the transparent-Flutter-view approach becomes the fallback if Hybrid Composition is too slow.
* **Open input** (owner: user): unchanged, the five-minute check with another app on the TV at 4K60 and 杜比视界.

---

### [2026-10-30] Milestone M12 (Task `M12.3`): Crash-Debug Side Track Merged
* **Status**: 🔄 Still awaiting the user's decision on the fix, now with the track's evidence behind the options. No app code changed.
* **Branch**: `debug/tv-m12-crash`
* **Files Changed**: `[NEW] docs/tv/M12_CRASH_DEBUG.md` (plan, findings, run log), `[NEW] tool/tv_m12/*` (run tools, MediaCodec harness, probe app), `[MODIFY] docs/tv/PLAN.md` (M12: findings, root cause, options B, D, F and the new G, "done" bar), `docs/tv/PROGRESS.md`, `docs/tv/README.md`, `docs/tv/README.en.md`.
* **Method**: two device sessions on `<physical-tv>` without the app: a MediaCodec harness over `app_process`, a small probe app on a `SurfaceView` or a `TextureView`, MiXplorer's player, Just Player and mpv-android (the last two installed with the user's approval and removed afterwards). 27 numbered runs and 8 kernel panics in session 2. Everything is in [`M12_CRASH_DEBUG.md`](./M12_CRASH_DEBUG.md).
* **Findings**:
  * The panic needs 4K60 drawn to the screen by the GPU, on a warm TV, in any player. mpv, Flutter and PiliPlus are incidental. 1080p60, 4K30 and offscreen 4K60 each survived one 10-minute run in the same state, and on-screen 4K60 then panicked in about 11 s.
  * Nothing on the video plane panicked: 4K60 AVC four times for 10 minutes, across three players, and AV1 once for 10 minutes and twice for the file's full 5:32.
  * mpv itself can use the video plane: `vo=mediacodec_embed` into a real `SurfaceView`. It panicked in M12.2 because media_kit gives it a Flutter texture.
  * The decoder's log line names the path: `hwRender:1, gdec:0` on the video plane, `hwRender:0, gdec:1` on the 4K GPU path, `gdec:0` with no `Detile` step at 1080p.
  * The freeze is a fixed budget: surface slots are the decoder's buffer count plus 2, whatever the consumer's queue size. mpv-android froze in 5 of 6 runs at its defaults.
  * Not the cause, after testing: a second decoder that the TV refuses, a media session, audio focus. Each looked like the trigger until the unchanged survivor was repeated on a warm TV and panicked too; the earlier runs had been confounded by the TV warming up.
* **Consequences for `M12.3`**: option B stands as the recommendation, with evidence that 1080P60 holds on a warm TV. F's panic question is answered for local AVC and AV1. A new option G keeps mpv on a `SurfaceView`, with `chenx-dust/PiliPlus` as prior work. The `M12.5` bar now runs on a warm TV.
* **Not answered**: which hardware block client `0xE000` is, and whether heat or bandwidth sets the panic off (the TV reports no real temperature). Not tested: HDR, Dolby Vision, tunneled playback, network streams on the video plane, PiliPlus itself on the video plane, the TV's own media app, the TV's picture settings, and bilibili's own 4K30 streams.
* **Housekeeping**: the test apps and files are off the TV. `tool/tv_m12/` stays, for `M12.5` and for F1 or G, and is noted in the READMEs.
* **Open input** (owner: user): the fix decision, and the five-minute check with another app on the TV at 4K60 and 杜比视界.

---

### [2026-10-30] Milestone M12 (Tasks `M12.3`–`M12.4`): Fix Decided, Option A Built, Option G Estimated
* **Status**: `M12.3` ✅ Decided; `M12.4` 🔄 built, awaiting CI. There's no Flutter SDK on the development machine, so analyze and the tests haven't run; `tv-checks.yml` runs them on the pull request.
* **Branch**: `fix/tv-m12-default-quality`
* **Files Changed**: `[MODIFY] lib/tv/tv_platform.dart`, `test/tv_navigation_test.dart`, `README.md`, `README.en.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/README.md`, `docs/tv/README.en.md`.
* **Decision** (the user): option A now, with a README warning; option G as a temporary fix for 4K, estimate first; option F deprioritized to a long-term plan.
* **Option A**: `SettingBoxKey.defaultVideoQa: 116` joins `TvPlatform.defaultTvSettings`, seeded only when the key is missing. Installs that never chose a quality get 1080P60; a stored choice stays. On Android TV the value is read through `Pref.defaultVideoQa` on Wi-Fi and Ethernet. Known gap: picking 4K in the HUD still freezes, and is saved as the new default. The READMEs warn about it and give the way back.
* **Option G estimate** (details in `PLAN.md`): 8 code files, 3 new and 5 edited, 4–7 days after reading media_kit's Android controller and chenx-dust's fork. A design with no package change looks possible, because `vo` can be passed as configuration and `onLoadHooks` run in order. A 1–2 day spike decides. The fallback, a build-time patch of `media_kit_video`, adds 1–2 days.
* **"TV layer only"**: true today (5 upstream Dart files, 27 added lines) and for option A. Option G breaks it by a little: 2 more upstream files, both busy. Option F breaks it outright.
* **Option F**: moved to a new M16. Its place after M15 is proposed, not confirmed.
* **Open input** (owner: user): confirm M16's place; go-ahead for G's spike; the pull request for this branch.

---

### [2026-10-30] Milestone M12 (Task `M12.4`): Option A Merged, M12 Reorganized, Option G Moved to M16
* **Status**: `M12.4` ✅ Done, but option A is on `main` and not released. `M12.5` ⏳ is next and is the only M12 task left.
* **Branch**: `docs/tv-m12-plan`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap and ordering, M12, M14, new M16, M17), `docs/tv/PROGRESS.md`.
* **Verification**: on `6004fa425`, `tv-checks.yml` found no analyze issues and all 95 TV tests passed. The first run failed analyze, because the new test imported `video_quality.dart`, which is a `part` of `base_quality.dart`; `6004fa425` fixed the import. Option A hasn't been checked on a device yet.
* **Landed**: [PR 6](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/6) as one merge commit. It contains the branch of [PR 5](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/5), so both landed together, with one release run instead of one without the fix followed by a second.
* **Release failed**: the run on `95fbbc786` stopped in `Sync upstream main`, so nothing was built and `v2.1.6.2-fork.5799` is still the latest release.
  * Upstream's 28 new commits merged without conflicts, but GitHub refused the push to `main`. Upstream changed `.github/workflows/sync-upstream-build.yml` on 2026-10-27, and a push that changes a workflow file needs a token with workflow permission. `tv-sync-build.yml` asks for the `SYNC_TOKEN` secret, which was never set, so it falls back to `GITHUB_TOKEN`.
  * Option A didn't cause this, and every sync fails the same way until it's fixed, the weekly run included. The last good sync, on 2026-10-26, came before upstream's change.
  * The README on `main` already says TVs default to 1080P 60 fps, which is only true from the next release.
* **Branches**: deleted, after checking each one is on `main`: `fix/tv-m12-default-quality`, `docs/tv-m12-device-profile`, `debug/tv-m12-crash`, and the older merged `ci/tv-checks-m11` and `docs/tv-plan-m11-m15`. The local `docs/tv-m12-device-profile` had one commit under a different hash; `git cherry` showed the same patch on `main`.
* **Plan changes**:
  * Option G is now its own milestone, M16, with three tasks, and `M12.6` is gone. As a task it would have held M12 open, and M13 and M14 wait for M12. A failed spike now ends M16 and leaves M12's result standing.
  * Option F moves from M16 to M17, so G's spike comes before the work that depends on it. Earlier entries in this file that call F M16 stay as written. M13–M15 keep their numbers.
  * M16 is proposed right after M12, and M17 after M15. Neither place is confirmed, and the numbers don't show the order.
  * M12 went from about 80 lines to about 35. Root cause, decision, options, the "done" bar and tasks now sit at one level, and F's and G's details moved to their milestones. The refuted hypothesis, the two session summaries and the answered inputs left the plan; the session details stay in this file.
  * Two corrections. Option G's summary said it needs a change to the media_kit fork, but the estimate's preferred design needs none. Option B's line gave the HUD gap as the reason it wasn't taken, when that gap is the result of not taking it.
  * M14 gets the rule that a button shows by what the current player supports. It was a note under option F; M16 now needs it first.
* **Next**: unblock the release, then `M12.5`, on a warm `<physical-tv>`, with a release build that has option A.
* **Open input** (owner: user): a `SYNC_TOKEN` secret with workflow permission, or a pull request that merges upstream by hand; confirm the places of M16 and M17; go-ahead for M16's spike.

---

### [2026-10-30] Milestone M16 (Planning): Moved Ahead of M13, Plan Checked Against the Code, Release Unblocked
* **Status**: `M16.1` ⏳ is next. Option A is released in `v2.1.6.2-fork.5863`, so `M12.5` can run.
* **Branch**: `docs/tv-m12-plan`; the test fix is on `fix/tv-hud-fake-signatures`.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap and ordering, M16), `docs/tv/PROGRESS.md`; `test/tv_player_hud_test.dart` in [PR 8](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/8).
* **Decision** (the user): M16 moves ahead of M13, because 4K is needed sooner. It gets its own branch and release, because it isn't TV-layer-only. It keeps its number, since earlier entries refer to M13–M15.
* **Release**:
  * The user added `SYNC_TOKEN`, and the re-run pushed upstream's merge to `main` as `766a47ef5`.
  * TV checks then failed analyze on that merge, so the gate from M11 held the release back while the APKs built. Upstream changed `prevPlay` and `nextPlay` to `{bool skipPart = false}`, and the HUD test's fake still used a positional argument. The HUD calls both with no arguments, so app behaviour didn't change, and PR 8 changes only the fake.
  * PR 8 merged as `d34147f38`. Analyze found no issues and all 95 TV tests passed, on the pull request and again in the release run, and `v2.1.6.2-fork.5863` was published with option A and upstream's 28 commits. The README's 1080P 60 fps default is now true of the latest release.
  * The blocked runs left one unused tag, `v2.1.6.2-fork.5861`, with no release behind it.
* **Plan check**: M16 was read against `main` after the sync and `media_kit_video` `85f0a69ea`. Nothing is built.
  * The design holds. `vo` is configurable, Kotlin can create the surface reference, and the load hook can wait for the view without a deadlock.
  * Seven requirements were missing and are now in the plan: fail closed, option order, pinning `hwdec`, the surface lifecycle, sizing, a place for the setting, and what turning it off does.
  * Failing closed matters most. media_kit attaches mpv to Flutter's texture first and swallows hook errors, so a failed G hook would leave playback on the path that panics the TV at 4K60. The spike now starts at 1080p, and no 4K60 run happens until the decoder's log shows `hwRender:1, gdec:0`.
  * The estimate rises to 9 code files, 3 of them upstream, and 5–8 days, or 6–10 with G-b.
* **Correction**: earlier entries in this file say there's no Flutter SDK on the development machine. There is; it just isn't on `PATH`, and `tool/tv_patch.sh` already looks for it where it's installed. The SDK is one patch version behind what `main` now pins.
* **Next**: `M16.1`, and `M12.5` on `v2.1.6.2-fork.5863` or later.
* **Open input** (owner: user): confirm M17's place after M15.

---

### [2026-10-30] Development Setup and a Privacy Check
* **Status**: ✅ Done. No app code changed.
* **Branch**: `docs/tv-m16-prep`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (`M16.1`), `docs/tv/M12_CRASH_DEBUG.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/PROGRESS.md`.
* **Flutter**: the development machine's SDK is on `3.47.9`, channel `stable`, and on `PATH`. With the TV patches applied, analyze found no issues, all 95 TV tests passed and a `-Pdev` APK built, and the patches were reverted afterwards. So analyze, the tests and device builds can run locally as well as on CI.
* **Privacy check**: the docs, every commit unique to this fork, the pull request refs, the text of pull requests, issues and releases, and the latest release run's log were checked against Execution Rule 4. No LAN addresses, ports, serials, local paths, local usernames, tokens or keys turned up. One rule in `M12_CRASH_DEBUG.md` was reworded.
* **Stale facts fixed**: the no-Flutter note in `M12_CRASH_DEBUG.md`, the SDK step in `M16.1`, and the pinned version in `docs/tv/README.md` and `README.en.md`.
* **Next**: `M16.1`, and `M12.5` on `v2.1.6.2-fork.5863` or later.

---

### [2026-10-31] Milestone M16 (Task `M16.1`): Spike Passed, 4K60 Plays on the Video Plane Inside the App
* **Status**: `M16.1` ✅ Done, recommendation **go**. `M16.2` hasn't started and waits for the user's go-ahead.
* **Branch**: `feat/tv-m16-video-plane`. The spike code stays uncommitted, as the plan says: `lib/tv/tv_video_plane.dart`, `TvVideoPlane.kt`, one line in `TvBridge.kt`, and small hooks in `lib/plugin/pl_player/controller.dart` and `view/view.dart`. A copy is kept outside the repository with the run logs.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M16, Phase 5 roadmap, M17), `docs/tv/PROGRESS.md`.
* **Result**: G-a works, with no change to `media_kit_video` (`85f0a69ea`, unchanged in `pubspec.lock`), so G-b isn't needed. mpv's `vo=mediacodec_embed` on a real `SurfaceView` played 4K60 AVC and AV1 inside the app on a warm `<physical-tv>` for about 41 minutes, with no panic, freeze or ANR. TV uptime ran unbroken from 6.1 to 7.8 hours. On the GPU path, 4K60 on a warm TV usually panicked within 5 minutes.
* **Spike list, in the plan's order**:

  | # | Item | Result | Evidence |
  | :--- | :--- | :--- | :--- |
  | 1 | `hwRender:1, gdec:0` at 1080p | ✅ Pass | `C2MtkVdecTv` logs it on the local clip and real streams; mpv reports `vo=mediacodec_embed`, `hwdec=mediacodec` and the plane's `wid`; the layer is `DEVICE` |
  | 2 | Hook fails on purpose | ✅ Pass | A thrown error and a surface timeout, repeated on the final build: `vo=null`, `wid=0`, no decoder opened, no `Detile` lines, position empty. The toast shows in the capture from the timeout run |
  | 3 | Next-video on one `Surface` | ✅ Pass | No `native_window_api_connect … -22`. Quality switches 1080P60 → 720P and 1080P60 → 4K on the same surface; a related video pushed over the page; Back to the first video. Each opened a new decoder with `hwRender:1`. A part switch on a multi-part video isn't run: none of the three test videos has one |
  | 4 | Hybrid Composition frame cost, Impeller off, danmaku on | 📊 Measured | Tables below. The cost is real, and it falls on danmaku and the UI, not on the video |
  | 5 | Above `FittedBox` and `Transform.flip` | ✅ Pass | `自动`: `0 0 3840 2160`. 4:3: `480 0 3360 2160`, centred, and the surface resized to 1440 × 1080 under a running decoder. `Transform.flip` isn't applied on this path, as planned |
  | 6 | D-pad focus stays in Flutter; split-screen to fullscreen keeps the rect | ✅ Pass | HUD, its dialogs, the Quick Strip and the related list all take the D-pad; focus returns to the card on Back; the window keeps Android focus. Rect `2332 × 1312` in split-screen and `3840 × 2160` in fullscreen, both ways |
  | 7 | Home, TV sleep and back | ✅ Pass at 1080P60 | mpv detached 1–2 ms after the surface went; a new surface re-attached in under 5 ms; a new decoder with `hwRender:1`; the position moved on; no ANR. 147 frames dropped catching up after Home, 35 after sleep. adb stayed connected through sleep. Not run at 4K |
  | 8 | 4K60 AVC and AV1, 10+ minutes, warm TV | ✅ Pass | Table below |

* **4K60 runs** (warm TV, danmaku on, `hwRender:1, gdec:0` in every run; 31–32 layer samples per run, all `DEVICE`; no ANR):

  | Run | Stream | Decoder buffers | Played | mpv dropped | UI fps | Frames over 16.7 ms | Frame total, p50 |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | d1 | `M4`, local, AVC | 6 | 610 s | 18 (0.05 %) | 52.8 | 68.0 % | 21.4 ms |
  | d2 | `M2`, local, AV1, looped | 9 | 610 s | About 5 % (433 in the first 138 s of one pass) | 54.5 | 20.7 % | 13.1 ms |
  | d3 | `BV1kMxM6FECM`, real stream, AVC, picked in the HUD | 6 | 628 s | 599 (1.6 %) | 45.4 | 74.5 % | 22.8 ms |
  | d5 | `BV1kMxM6FECM`, real stream, AV1 | 9 | 630 s | 2,483 (6.6 %) | 53.7 | 59.4 % | 18.4 ms |

  * By the verdicts in `M12_CRASH_DEBUG.md`, 10 minutes twice makes a path **safe**: AVC and AV1 each have two passes on this path.
  * `Detile` logged one burst at start (40 lines on AVC, 52 on AV1), the same counts as mpv-android's safe plane runs in M12. The GPU path logged 39,644 in one run.
  * `BV1fiHN6zEfx` opened straight into 4K on the plane too, but it resumed from history at its end, so that attempt isn't counted. Its AV1 stream is `M2`, run d2.
  * One TV, one session. AV1's drops are mpv's counter; nobody judged the panel's smoothness by eye.
* **Frame times at 1080p, plane against texture** (same videos and quality, 90 s each, the first 30 s skipped):

  | Video | Path | UI fps | Frames over 16.7 ms | Raster, p50 | Frame total, p50 | Frame total, p90 |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | `BV1fiHN6zEfx`, moderate danmaku, 1080P60 | Plane | 54.7 | 26.4 % | 6.9 ms | 13.9 ms | 21.5 ms |
  | The same | Texture | 59.3 | 13.5 % | 6.1 ms | 8.6 ms | 15.4 ms |
  | `BV1NGZtBwELa`, heavy danmaku, 1080P | Plane | 42.3 | 85.7 % | 9.6 ms | 24.0 ms | 41.6 ms |
  | The same | Texture | 56.1 | 26.8 % | 7.4 ms | 10.4 ms | 25.6 ms |

  * Hybrid Composition adds 5–14 ms at p50. Raster itself adds only 1–2 ms, so most of it looks like frames waiting their turn. That wasn't traced. The worst case is heavy danmaku at about 42 fps.
  * The video isn't held back: the decoder goes straight to the plane, and at 1080P60 mpv dropped 36 frames in the 90 s run.
  * If this is too slow, the way out is the one F2 names: a transparent Flutter view over a `SurfaceView` behind it, which needs no platform view. Not tried.
* **What the spike changed in the plan**:
  * **The hook can't wait for the surface.** The plan said it could. With a saved speed other than 1x, `_initializePlayer` awaits an mpv reply, mpv events are handled one at a time, and the hook was holding that handler. The view mounted 0.2 s after the 8 s timeout. It failed closed, but the video would never have played. Now the hook never waits: with no surface yet, the file loads with `vid=no` and the surface attaches on arrival, through the same path as Back, Home and sleep. An 8 s timer still fails closed. Normal load, 1.5x speed and both forced failures were re-run on this build.
  * **Failing closed is stronger than planned.** With `vo` other than `gpu` and `androidAttachSurfaceAfterVideoParameters: true`, media_kit never hands mpv the texture at all, so a hook that doesn't run leaves `vo=null`. The hook also reads `vo` and `wid` back before it lets mpv go on.
  * **A stored 4K default is a hazard wherever the plane is off.** Picking 4K in the HUD saved it as the dev app's default, and opening the app without the plane would have put 4K60 on the GPU path. Restored and verified before the session ended. `M16.2` clamps it.
* **Items for `M16.2`**: in `PLAN.md`, under the task. Also, after a failure the page stays on `加载中…`, and AV1's drop rate needs a look.
* **Estimate**: 3.5–5.5 days remain, so 4–6 in all, down from 5–8. G-b's 1–2 days are gone.
* **Not run**: Home and TV sleep at 4K; a part switch on a multi-part video; live rooms, which stay on `vo=gpu`; HDR and Dolby Vision streams. `M16.3` runs the first two.
* **Device notes**:
  * If the first `adb` call of a session runs inside the tool sandbox, it starts the adb server there, and every later `adb connect` fails with `No route to host`, even from outside the sandbox. Restart the server outside it.
  * The launcher's home-screen preview also logs `hwRender:0`. A guard on that line has to check that the dev app is on top: the first version force-stopped the dev app and voided one Home test.
  * After Home, the launcher's preview left a decoder on an abandoned surface that logs `C2BqBuffer … consecutive failures` every 5 s. It isn't the app's, and it was left alone. Its counter started before the runs, and it shows up on the texture path too, so it isn't Fault 1.
  * `screencap` usually shows the picture on the video plane, but one early capture was black behind the danmaku, so a black capture proves nothing. The decoder's log is the evidence.
  * The HUD's quality list differs per video. Check the highlighted row before confirming: `4K` can sit one row above the default.
* **Safety**: the guard for plane runs force-stopped the dev app on `hwRender:0` with the dev app on top, on `Detile` past the start burst, and on a 4K layer on `CLIENT`. It never fired on a real problem. No panic in this session, and no 4K60 before the user's go-ahead.
* **Cleanup**: test clips, the config file and the work folder are off the TV; `READ_MEDIA_VIDEO` is revoked; nothing started by the session is running. `PiliPlus TV dev` stays installed with its login, for `M16.2`, with its default back at 1080P60 and AVC first. The user's normal app and MiXplorer weren't touched.
* **Next** (owner: user): go or no-go on `M16.2`. `M12.5` is still open too.

---

### [2026-10-31] Milestone M16 (Task `M16.2`): Build
* **Status**: `M16.2` ✅ Done. `M16.3` is next. Committed on `feat/tv-m16-video-plane`, not pushed.
* **Files Changed**:
  * `[NEW]` `lib/tv/tv_video_plane.dart`, `android/app/src/main/kotlin/com/example/piliplus/TvVideoPlane.kt`, `test/tv_video_plane_test.dart`.
  * `[MODIFY]` `TvBridge.kt`, `lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `.github/workflows/tv-checks.yml`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
  * `[MODIFY]`, upstream hooks: `lib/plugin/pl_player/controller.dart`, `lib/plugin/pl_player/view/view.dart`, `lib/pages/setting/models/video_settings.dart`.
* **What's built**:
  * **The setting**: `4K 视频平面` in `音视频设置`, off by default, on TVs only. Its key is fork-only, so `storage_key.dart` stays upstream's.
  * **One plane per player**: `TvVideoPlane` owns the surface reference and the fitted rect, behind a small mpv interface so the fail-closed logic is tested without libmpv. All spike logging, overrides and config are gone.
  * **Surfaces**: the plane tracks the surface mpv is on as well as the newest one, so a new surface that arrives before the old one goes is picked up when the old one goes. Writing the tests found that bug in the spike's logic.
  * **Failure**: a black screen with the reason and what to do: `视频平面启动失败，已停止播放`, `按确认键重试，按返回键退出`. Select in the HUD retries. It restarts the video from the beginning, because stopping clears the position. A late surface can't undo a failure; only a new load attaches.
  * **Turning it off**: a stored quality above 1080P60 comes down to 1080P60, on both quality keys.
  * **HUD**: on the plane, the fit dialog offers the five modes that don't crop. A stored cropping mode falls back to `自动`.
* **Found while building**:
  * **The player is shared between pages.** A video opened from a live room reuses that room's `vo=gpu` player, which would put a stored 4K default on the GPU path. While the setting is on, a player not on the plane now refuses a video above 1080P60, with a toast. The page stays black until the user backs out. The other way round, a live room opened from a video runs on the plane, which nobody has tried.
  * **The crop modes can't work.** A `SurfaceView` can't be clipped, so they'd spill over the page in split-screen.
* **Decision**: `PLAN.md`'s note said to clamp a stored 4K default wherever the plane is off. A blanket clamp would break "with the setting off, playback is unchanged" and M12's decision not to take option B, and take 4K from other TVs. So it's capped when the setting goes from on to off, and refused as above while it's on.
* **Verification**:
  * `flutter analyze --no-pub` on `lib/tv`, the hook files and the three test files: no issues. 136 of 136 TV tests pass (95 before, 39 in `test/tv_video_plane_test.dart`, 2 in the HUD file).
  * **Mutation checks**: 18 single changes to `tv_video_plane.dart`, each removing one rule (the read-back, the attach flag, the pinned `hwdec`, each step of failing closed, the timer, surface tracking, the refusal, the cap, the crop filter, `ExcludeFocus`). All 18 now fail a test. The first pass missed 2: one mutation hit a doc comment, and the other was a real gap, a tall video whose width alone passes, which now has a test.
  * **`<physical-tv>`, at 1080p, no 4K60 in this task**:
    * Setting off: `hwRender:0`, the normal texture path, 1080P60, no errors.
    * The setting is found and toggled by D-pad; with it on, `hwRender:1, gdec:0`.
    * Failing the first load on purpose, in a temporary uncommitted build: no decoder opened, the failure screen showed, and `加载中…` no longer covers it. Select retried, and the video came back with `hwRender:1, gdec:0` and danmaku.
    * The fit dialog shows `拉伸`, `自动`, `限制`, `4:3` and `16:9`, with focus on the current mode.
* **Not done**: AV1's dropped frames need 4K60 runs, so they moved to `M16.3`, with the other checks listed there. The refusal and the turn-off cap are covered by unit tests, not yet on the device.
* **Hooks**: 28 added and 5 removed in 3 upstream files, against the 8–14 estimated. 5 of the added lines are re-indented `VideoControllerConfiguration`; the rest are the plane's creation, the refusal and the failure handler.
* **CI**: `tv-checks.yml` now analyzes the new hook files and runs the new test file.
* **Cleanup**: nothing of this session is running on the TV, and the work folder is gone. `PiliPlus TV dev` holds the clean final build with its login, with the setting on and the default at 1080P60. TV patches are reverted.
* **Next** (owner: user): go-ahead for `M16.3`, which needs 4K60 runs.

---

### [2026-10-31] Milestone M16 (Task `M16.3`): Device Pass and Docs
* **Status**: `M16.3` ✅ Done. M16 meets its "done" bar on `<physical-tv>`, with one risk left open, below. Committed on `feat/tv-m16-video-plane`, not pushed: the pull request and release wait for the user.
* **Files Changed**: `[MODIFY]` `lib/tv/tv_video_plane.dart`, `test/tv_video_plane_test.dart`, `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Final runs** (warm TV, real streams, danmaku on, the final code plus a temporary logging patch that was never committed; `hwRender:1, gdec:0` throughout, 31 layer samples per run, all `DEVICE`, no ANR):

  | Stream | Decoder buffers | Played | mpv dropped | UI fps | Frames over 16.7 ms | Frame total, p50 |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | `BV1kMxM6FECM`, AVC, picked in the HUD | 6 | 610 s | 125 (0.3 %) | 48.2 | 65.2 % | 20.6 ms |
  | `BV1kMxM6FECM`, AV1 | 9 | 610 s | 59 (0.16 %) | 54.7 | 53.9 % | 17.5 ms |

* **AV1's dropped frames**: the plan suggested `video-sync`, and it does nothing. Measured on the real 4K60 AV1 stream, 90 s each, by mpv's counter and by SurfaceFlinger's timestamps for the frames reaching the video layer (`dumpsys SurfaceFlinger --latency`):

  | mpv option | mpv dropped | Layer fps | Intervals over 25 ms |
  | :--- | :--- | :--- | :--- |
  | Current (`display-resample`), two runs | 8.0 %, 5.7 % | 52.0, 52.2 | 10.3 %, 9.7 % |
  | `video-sync=audio` | 7.2 % | 52.7 | 9.3 % |
  | `video-latency-hacks=yes` | 7.0 % | 52.0 | 11.0 % |
  | `framedrop=no` | 0 %, which only hides it | 54.4 | 10.3 % |
  | `vd-queue-enable=yes`, 1 frame | 1.1 % | 55.1 | 6.8 % |
  | The same, 2 frames | 0.2 % | 57.1 | 5.1 % |
  | The same, 4 frames | 0.3 % | 58.7 | 2.1 % |

  * 4 frames is adopted, set only on the plane path, with a test that it stays at 4 or below: frames held from this decoder can deadlock it. On AVC, 90 s each, the queue took drops from 1.0 % to 0.4 %, layer fps from 54.9 to 56.2, and long intervals from 7.5 % to 6.1 %, with no deadlock.
  * 8 frames never ran: the hang below began first.
* **Other checks**, all on the plane unless noted:
  * **Home and TV sleep at 4K60**: a new decoder with `hwRender:1`, playing again within about 10 s. mpv drops 300–390 frames once while it catches up to the audio, then about 10 in the next 110 s.
  * **Fullscreen to split-screen at 4K60**: `3840 × 2160` to `2332 × 1312`, source still 4K. The other direction ran at 1080p and 720p only.
  * **Next-video at 4K60**: a related vertical 1080 × 1920 video, fitted correctly, and Back to the 4K video. No `native_window_api_connect` errors in any run.
  * **Part switch**: `下一集` on a 13-part video, on a new decoder. That series tops out at 1080p, so this wasn't at 4K.
  * **D-pad during 4K60**: four presses in about a second landed where they should.
  * **A live room opened from a video**: 1080p at 59 fps on the plane, `DEVICE`; Back returned to the 4K video.
  * **A 4K video opened from a live room**: refused. No new decoder, no `gdec:1`, no 4K frames. The toast explains, the rest of the page works, and Back returns to the live room, which picks up again. The toast's advice was wrong, because reopening from the live room is refused again, so it now says to go back to the home page first.
  * **Turning the setting off with a stored 4K default**: `stored 120` is capped, and a fresh launch opens at 1080p on the texture. Run with a guard that stops the app on `gdec:1`.
* **Open risk, a media service hang** (2026-10-31, 02:04):
  * **Symptom**: every new video stayed on the spinner and no decoder opened. `dumpsys media.player` timed out at 10 s, and `tool/tv_codecs.sh`, with none of the app's code, hung on the codec list. So the fault was in the TV's media service, and any app starting video could have hit it. Normal after `adb reboot`, at about 0.15 s.
  * **When**: after about 9.6 hours of uptime and dozens of runs, between two 4K AV1 runs, right after a force-stop.
  * **Cause: unknown.** The logs and thread list show nothing conclusive. One suspicion was the `DEAD_OBJECT` line `mediaserver` logs at that moment, but it follows every run. Two launcher preview decoders were stuck on abandoned surfaces, retrying about a million times; each force-stop passes through the launcher, which starts its preview.
  * **What was tried**: 8 force-stopped 4K AV1 cycles with the 4-frame queue, checking `media.player` after each, were all clean, and so was about 90 more minutes of testing after the reboot. That's evidence, not proof. Normal use has none of those repeated force-stops, but nothing here shows it can't happen there.
* **Also seen**: `adbd` restarted by itself once during a 4K60 run, on a new port, while the video played on. It looked like a crash until the user confirmed the picture. A `lost` run isn't always a lost TV: check the picture and the boot reason.
* **Verification**: `flutter analyze --no-pub` on `lib/tv`, the hook files and the three test files: no issues. 137 of 137 TV tests pass. Both new mutations to the queue rule fail a test. The clean build, with no logging, plays at 1080P60 on the texture with the setting off.
* **Device notes**:
  * `dumpsys -t 6 media.player` answers in about 0.15 s when healthy, so it's a cheap check for this hang between runs.
  * `dumpsys SurfaceFlinger --latency` on the video layer works on this path and doesn't depend on mpv's counters.
  * `pgrep -f NAME` over `adb shell` matches its own shell. Use `ps` with a bracketed pattern. An earlier "leftover sampler" came from this.
* **Cleanup**: nothing of this session is running on the TV, and its test files are gone. `PiliPlus TV dev` holds the clean build with its login, with the setting off, 1080P60 and AVC first. `READ_MEDIA_VIDEO` is revoked. The user's normal app and MiXplorer weren't touched. TV patches are reverted.
* **Next** (owner: user): the pull request and M16's own release.

---

### [2026-10-31] Milestone M16: Chinese Wording
* **Status**: ✅ Done, not pushed.
* **Files Changed**: `[MODIFY]` `lib/tv/tv_video_plane.dart`, `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PROGRESS.md`.
* **Change** (the user's choice): the setting is now `4K 视频直通`. `视频平面` was a literal translation of "video plane", and `视频层` was a second name for the same thing, so both are gone from the app and the READMEs. The strings are simpler too: the subtitle says `画面由电视直接显示，不经过 GPU`, and the refusal says `当前无法播放 4K，请返回首页后重新打开视频`. Earlier entries in this file keep the old wording, as a record of what shipped in each task.
* **Not changed**: the code names (`TvVideoPlane`, the `tvVideoPlane` setting key) and "video plane" in the English engineering docs. They're for developers, and changing the key would lose the setting.
* **Verification**: analyze and all 137 TV tests pass. Wording only; not checked on the TV.

---

### [2026-10-31] Milestone M16 (Task `M16.4`): Split Into a Variant, Parameter Doc, Decode Queue Setting
* **Status**: ✅ Done locally on `variant/4k-passthrough` (renamed from `feat/tv-m16-video-plane`), not pushed. The first release needs the user's setup, in `4K_VARIANT.md`.
* **Decision** (the user): M16 gets its own branch and release instead of landing on `main`, because `main` follows upstream and publishes automatically with no TV in the loop. The recommendation had been to stay on `main` with a release check; the user chose the split.
* **Files Changed**:
  * `[NEW]` `docs/tv/4K_VARIANT.md`, `docs/tv/PLAYBACK_PARAMETERS.md`, `.github/workflows/tv-variant-release.yml`, `tool/tv_m16/`.
  * `[MODIFY]` `android/app/build.gradle.kts`, `lib/http/api.dart`, `lib/common/constants.dart`, `lib/tv/tv_video_plane.dart`, `lib/pages/setting/models/video_settings.dart`, `test/tv_video_plane_test.dart`, `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Two traps found before building it**:
  * `Update.checkUpdate` takes `releases[0]` of its repository, pre-releases included, and that code is already on users' TVs. A variant release in this repository would be offered to everyone on the normal app, so releases go to `liweichen6/PiliPlus-LemonTeaV-4K`.
  * With the same application ID, a user going back to the normal app would keep a stored 4K default on a build with no video plane, which is the path that panics `<physical-tv>`. The variant is `com.lemontea.piliplus.tv.passthrough`, `PiliPlus TV 4K`, with its own data and its own login. `-Pdev` builds stay `PiliPlus TV dev`.
* **Release flow**: nothing follows upstream by itself. Merge `main`, pass the device check, push, tag `v*-4k`. A push builds and runs the TV checks; only the tag publishes, and a red check publishes nothing. The workflow pushes the commit to the release repository first, because the updater compares the release's commit with the build's.
* **The setting is on by default here**: installing the variant is the opt-in, and with it on 4K can't reach the GPU path.
* **Parameters**: `docs/tv/PLAYBACK_PARAMETERS.md` has every option tried, with results and the method. The scripts and the logging patch moved into `tool/tv_m16/` with their private paths removed, so the runs can be repeated.
* **`视频直通解码队列`**: of everything tried, only the decode queue changed the result, so it's the one new setting: 关闭, 1, 2 or 4 帧, default 4. Only tested sizes are offered, and a stored value that isn't one of them falls back to 4, because frames held from this decoder can deadlock it. `framedrop` and `video-latency-hacks` aren't offered: the first hides drops and the second did nothing. `vo` and `hwdec` are never offered, and there's no free-form mpv box, because either would walk around failing closed.
* **Verification**:
  * Analyze: no issues. 141 of 141 TV tests pass.
  * A release build reports `com.lemontea.piliplus.tv.passthrough`, `PiliPlus TV 4K`; a `-Pdev` build still reports `com.lemontea.piliplus.tv.dev`, `PiliPlus TV dev`.
  * On `<physical-tv>`, no 4K60: both settings render and the new subtitle wraps cleanly; the queue dialog works by D-pad, and `2 帧` saved and showed in the subtitle before going back to `4 帧`. Focus starts on the first row of the dialog, as in upstream's other `SelectDialog`s.
* **Not verified**: the release workflow has never run, because it needs the push, the release repository and the token. The release build hasn't been installed on a TV. The default-on path is covered by unit tests, since the dev app has the setting stored off. Queue sizes through the setting are unit-tested; the sizes themselves were measured by overriding mpv's options in the logging build.
* **Known cost**: `PLAN.md` and `PROGRESS.md` now differ between this branch and `main`, so each merge of `main` conflicts at their ends until M16's docs reach `main`.
* **Next** (owner: user): create the release repository, and decide on pushing this branch and sending the docs to `main`.

---

### [2026-10-31] Milestone M16 (Task `M16.4`): CI-Only Builds, PiliPlus TVP
* **Status**: ✅ Done on `variant/4k-passthrough`. The workflow reaches `main` through its own pull request, from `ci/tv-variant-build`.
* **Decision** (the user): no second repository and no releases. APKs live only in the Actions run, from a real Run button, and the user accepted the one extra normal release that putting the workflow on `main` causes. This replaces the release repository, the `v*-4k` tag and `VARIANT_REPO_TOKEN` from the previous entry.
* **Label**: `PiliPlus TVP`. The application ID stays `com.lemontea.piliplus.tv.passthrough`.
* **Files Changed**:
  * `[NEW]` `.github/workflows/tv-variant-build.yml`, replacing `tv-variant-release.yml`.
  * `[MODIFY]` `android/app/build.gradle.kts`, `lib/utils/update.dart`, `lib/tv/tv_video_plane.dart`, `test/tv_video_plane_test.dart`, `.github/workflows/tv-checks.yml`, `README.md`, `README.en.md`, `docs/tv/4K_VARIANT.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
  * `[RESTORE]` `lib/http/api.dart`, `lib/common/constants.dart`, which match `main` again.
* **Update check**: off in this variant through one line in `Update.checkUpdate`, because the only releases it could find are the normal app's. A manual check shows `此版本需手动更新，请到 GitHub Actions 下载`, and the automatic one stays silent.
* **Workflow**: a run on any branch but the variant's fails at once, because the Run button defaults to `main`. The build waits for the TV checks, so a red check means no APK.
* **Verification**:
  * Analyze: no errors or warnings, and two infos on upstream lines in `update.dart`. 144 of 144 TV tests pass. Removing the hook fails its test.
  * A release build reports `com.lemontea.piliplus.tv.passthrough`, `PiliPlus TVP`.
* **Not verified**: the workflow has never run, because the Run button needs the file on `main`. The release build hasn't been installed on a TV, so neither the label nor the update message has been seen there.
* **Next**: run the first build from the Run button, and check that APK on `<physical-tv>`.

---

### [2026-10-31] Milestone M12 (Task `M12.5`): Device Verification
* **Status**: ✅ Done, so M12 is closed. No app code changed.
* **Branch**: `docs/tv-m12-5-device-check`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/REVIEW.md`.
* **Build**: `v2.1.6.2-fork.5870`, the normal app, on `<physical-tv>`, and the same release on `<vm-tv>`.
* **Method**: each run recorded logcat and the kernel log, with a guard that would stop the app on `gdec:1`. Every 30 s a sidecar read the process, the top activity and a new screenshot. This build has no logging, so there are no dropped-frame or frame-time numbers: these runs show that playback kept going, not how smooth it was.
* **Runs on `<physical-tv>`**:

  | Video | Quality in the HUD | Time | Result |
  | :--- | :--- | :--- | :--- |
  | `BV1fiHN6zEfx` | 1080P60 | 650 s | ✅ Pass |
  | `BV1NGZtBwELa` | 1080P+ | 650 s | ✅ Pass |
  | `BV1kMxM6FECM`, a 4K60 video | 1080P60 | 650 s | ✅ Pass |
  | `BV1fiHN6zEfx` again, after about 30 minutes of playback | 1080P60 | 650 s | ✅ Pass |

  All four used `c2.mtk.av1.decoder` with `hwRender:0, gdec:0`. Each kept one process, and every screenshot differed from the others. No freeze, ANR, crash or kernel panic, and the guard never fired. The TV stayed up throughout, and `media.player` still answered at the end.
* **The "done" bar**:

  | Row | Result |
  | :--- | :--- |
  | Warm TV | ✅ On for about 3.6 hours before the first run. That run was the session's first playback, so `BV1fiHN6zEfx` was repeated once the TV had played for about 30 minutes |
  | No stored quality | ⚠️ Not provable. `默认画质` read 1080P 60帧, the seeded value, but the app can't show whether that value was stored, and its data was left alone |
  | 10+ minutes each | ✅ With D-pad seek-backs on two videos, which are shorter than that (5:31 and 3:38) |
  | A stored 4K choice stays | ✅ On `<vm-tv>`: 4K picked in `默认画质`, and still set after a full app restart. Not tried on `<physical-tv>`, where playing it can shut the TV down |
  | Switching at or below 1080P60 | ✅ 1080P60 → 1080P → 720P → 1080P60 on `<physical-tv>`, each with a new decoder and `gdec:0` |
  | D-pad stays responsive | ✅ Up showed the HUD and Left seeked at once during playback |
  | 4K stays selectable on `<vm-tv>` | ✅ In `默认画质`, which is where it was picked. `<vm-tv>` isn't signed in, so a video's own quality list stops at 1080P there. On `<physical-tv>`, signed in, the HUD list still shows `4K 超高清`, which wasn't picked |

* **Worth knowing**:
  * A HUD pick is saved as the default: after picking 720P, the next video opened at 720P. This is the same path as the known gap, where picking 4K in the HUD freezes and is saved. The test went back to 1080P60, and `默认画质` read 1080P 60帧 afterwards.
  * One attempt at `BV1NGZtBwELa` was thrown away: a Back press with the HUD already hidden left the player, as it should. That was a test mistake, not an app fault.
  * The known gap stays open: picking 4K in the HUD on `<physical-tv>` still leads to the freeze. It wasn't tried, and the README warning covers it. `variant/4k-passthrough` is the way to play 4K.
* **Cleanup**: the test script folder is off the TV, `<vm-tv>` is stopped with its default back at 1080P 60帧, and `PiliPlus TV dev` stays installed for later work. The runs used the signed-in account, so these videos' watch positions changed.
* **Next**: `M13.0`.

---

### [2026-10-31] Docs Synced Between `main` and `variant/4k-passthrough`
* **Status**: ✅ Done. Markdown only, so no app code changed and no release follows.
* **Branch**: `docs/tv-sync-status`
* **Why**: M16's docs were only on the variant and M12.5's only on `main`, so each branch's `PLAN.md` and `PROGRESS.md` were out of date about the other.
* **Now the same on both branches**: `PLAN.md`, `PROGRESS.md`, `4K_VARIANT.md` and `PLAYBACK_PARAMETERS.md`. Change them on `main` first, then merge `main` into the variant. This ends the conflicts at their ends that the first `M16.4` entry listed as a known cost.
* **Still different, because the code is**: `README*`, `docs/tv/README*`, `ARCHITECTURE.md` and `REVIEW.md`. Each describes the code on its own branch and points to the other for M16.
* **Stale facts fixed**:
  * TV test counts: `main` has 95 (65 navigation, 30 HUD), not 88, and the variant has 144 (49 of them for M16), not 137.
  * The variant's hooks now count `lib/utils/update.dart`: 9 Dart files and about 57 lines, 30 of them for M16.
  * The variant's `ARCHITECTURE.md` still gave the normal app's ID and label.
  * The doc index still said the variant has a release method.
* **First CI build**: the run from the Run button, on `a4db595eb`, passed all three jobs. Its `armeabi-v7a` APK, build 5875, reports `PiliPlus TVP` and `com.lemontea.piliplus.tv.passthrough`, and it's installed on `<physical-tv>` beside the normal app. It hasn't been opened.
* **Next**: `M13.0`. The TVP APK still needs its own login and a check on `<physical-tv>`.

---

### [2026-10-31] Milestone M13 (Task `M13.0`, Prep): D-Pad Step Tools and Protocol
* **Status**: 🔄 In progress. The tools and the protocol are ready. Nothing has been measured on `<physical-tv>` yet, and the bug inventory waits for the user's list.
* **Branch**: `feat/tv-m13-baseline`
* **Files Changed**: `[NEW] docs/tv/M13_BASELINE.md`, `tool/tv_m13/logging.patch`, `tool/tv_m13/run.sh`, `tool/tv_m13/steps.py`; `[MODIFY] docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/README.md`, `docs/tv/README.en.md`. No app code changed: the probe exists only inside the patch.
* **Decision**: `-Pdev` release plus a logging patch instead of a profile build. `--profile` inherits the `debug` build type, so it would install as a separate `.debug` app with no login. This is how M16 measured frame times, and a profile build stays available if these numbers can't say where the time goes.
* **What the probe adds to M16's frame windows**:
  * One line per D-pad step, split into `input`, `decide`, `ring`, `wait`, `build`, `raster` and `total`. It times the frame that shows the moved ring, not the focus change, because the ring waits a frame when a step scrolls.
  * `engine`: the time `_onPersistentFrame` takes on every frame. M13.2 replaces that callback, and its cost has never been measured.
* **Verification**:
  * With the patch applied: analyze found no issues, all 95 TV tests passed, so the hooks change no behaviour, and those tests' real key handling printed 235 step lines.
  * A throwaway test fed the probe fake frames: it skipped a frame already building when the ring moved, ignored Enter, and gave up on a key that moved nothing.
  * `steps.py` gave the right figures on a sample log, and `run.sh` refuses Back and Select.
  * The patch applies to `main`, and `variant/4k-passthrough` has the same `tv_navigation.dart`.
  * A `-Pdev` release build compiled with the patch applied: `com.lemontea.piliplus.tv.dev`, `PiliPlus TV dev`, not debuggable, with the probe in the compiled code. It was built for `<vm-tv>`'s arm64, and it hasn't been installed anywhere.
* **Not verified**: the clocks. The probe assumes Android's key time, `Timeline.now` and `FrameTiming` share CLOCK_MONOTONIC, which only a real device can show. Until a run confirms it, `input` and `total` are unproven. `run.sh` hasn't run on a device.
* **Next** (owner: user): the list of screens where focus jumps or the ring disappears, and the TV on for a device session.

---

### [2026-10-31] Milestone M13 (Task `M13.0`, Prep): `<vm-tv>` Only, and the First Bug
* **Status**: 🔄 In progress. No run yet.
* **Branch**: `feat/tv-m13-baseline`
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/README.md`, `docs/tv/README.en.md`.
* **Decision** (the user): M13 runs on `<vm-tv>`. This replaces `<physical-tv>` in `M13.0`, `M13.5` and the "done" bar. The engine is the same code on both, but `<vm-tv>`'s times aren't the TV's, so these targets can't prove the lag seen on `<physical-tv>` is gone.
* **First inventory item** (the user): on 我的 with several sections on, focus stops at the `观看记录` header and nothing below it can be reached. Not reproduced yet: it needs a login on `<vm-tv>`. The lead in `M13_BASELINE.md`, that the page's lazy `ListView` hasn't built those sections, is unconfirmed.
* **Second inventory item** (the user): `播放全部` in 稍后再看 can't be selected. Not reproduced yet. It's a floating button, and the same one is in 收藏, so this may be a class of bugs. The lead is in `M13_BASELINE.md`, unconfirmed.
* **Next**: prove the probe's clocks on `<vm-tv>`, then the runs in `M13_BASELINE.md`.

---

### [2026-11-01] Milestone M13 (Task `M13.0`): Runs, Bug Causes and a Proposed Budget
* **Status**: 🔄 In progress. The six runs and the inventory's causes are done on `<vm-tv>`. The budget waits for the user, and more bugs may follow. `M13.1` hasn't started.
* **Branch**: `feat/tv-m13-baseline`
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `tool/tv_m13/logging.patch`. No app code changed.
* **Probe**:
  * The first `input` read about 66 s, the device's uptime. Android's key time arrives in milliseconds, in a field Dart reads as microseconds, so the patch now multiplies it by 1000. `input` can read up to 1 ms long.
  * A new `[m13] clock` line proves the clocks: `Timeline.now` taken just after a frame's `buildFinish` was always positive, 15 µs to 23 ms after it, over about 9,400 frames.
  * `run.sh` worked on the device, and needs `ANDROID_SERIAL` and `M12_RUNS`.
  * Blind spot: `moved=0 handled=1` means focus moved but the ring's rect didn't. None of the six runs had one, so no step is missing from the times.
* **Decision**: measured without a profile build, because these numbers do say where the time goes.
* **Runs**: the table is in `M13_BASELINE.md`.
  * `decide` is 0.5–6 % of `total` on most runs, and at most about 10 % on the comments run's 29 plain steps. Its worst p90 is 2.27 ms.
  * `_onPersistentFrame` costs 0.02 ms a frame, so M13.2 is justified by correctness, not speed.
  * On steps that scroll, `ring` is 17–21 % of `total`, mostly the one-frame wait by design since M7.
  * `raster` is the emulator's software GPU: 1.2 ms on the first frame after idle, and 33–48 ms on any frame after that.
  * `<vm-tv>`'s software GPU understates the engine's share compared with a real GPU, and it can't show the TV's CPU. `decide` would have to run about 7 times slower than here to fill a frame by itself.
* **Changes to the protocol**: runs 3 and 4 use `down down down up up up`, because `right` moves nothing there and `left` leaves the list. The first attempt at run 3 was thrown away for that reason. `开启硬解` was off for the playing runs, because the emulator's H.264 decoder never outputs a frame, so they used software decoding on a software GPU.
* **Inventory**, all reproduced on `<vm-tv>` after the user's QR login:
  * Bug 1: `_ensureVisibleInUserScrollables` reveals the same leaf in every scrollable, so an outer list never scrolls for a card inside a horizontal list. A throwaway build that passes each level its own child fixed it on the device. The lazy-build lead was wrong.
  * Bug 2: a class. The rules only accept a target outside the focused list, and a floating control sits over it. Reproduced in 稍后再看, on the comments reply button and on WebDAV save, and four layouts failed a 1,500-key test on the real engine. Sixteen more pages share the layout and weren't tested on the device. A throwaway change reached `播放全部`, but only from the end of the list, so it proves the cause and isn't the fix. The `AnimatedSlide` lead was wrong.
  * Bug 3, new: the `⋮` on video cards can't be reached, because it's a `Stack` sibling of the card.
  * Bug 4, new: Up from a right-column `×` in 稍后再看 lands in the left column.
* **Not the engine, so items of their own**: painting on `<physical-tv>`, which `<vm-tv>` can't measure; playback while the D-pad is in use, `total` 108–156 ms here on software decoding; and an ANR, where a stuck player blocked Android's main thread inside `libmpv` when leaving it.
* **Budget**: the proposal is in `M13_BASELINE.md`. The first proposal fails four of the six runs because of `raster`, so it stays the goal for `<physical-tv>`, and M13.5's gate on `<vm-tv>` moves to the parts the engine controls.
* **Verification**:
  * With the patch applied, analyze gives the same 41 `info` lines as without it, none in the TV code, and all 95 TV tests pass. The `analyze found no issues` in the earlier entry left those out.
  * The patch applies to this branch, and `main` and `variant/4k-passthrough` have the same `tv_navigation.dart`.
  * Both diagnostic changes passed the 95 TV tests. They and the scratch tests aren't on any branch.
* **Not verified**: anything on `<physical-tv>`, by the user's decision; the sixteen other floating-control pages and the other pages that share bug 1's path, on the device.
* **Cleanup**: `<vm-tv>` is stopped, with the clean probe build installed, and `开启硬解` and `我的页卡片` are back as they were. `PiliPlus TV dev` stays signed in for M13.3 and M13.5. No video was played while signed in, and nothing in the account's lists was changed.
* **Next** (owner: user): confirm the budget, decide whether bug 1's fix lands ahead of M13.3, and add any more bugs. `M13.1` waits for the go-ahead.

---

### [2026-11-01] Milestone M13 (Task `M13.0`): Bench on `<physical-tv>`, Budget Adjusted
* **Status**: 🔄 In progress. The six runs are done on `<physical-tv>` too. The adjusted budget waits for the user, and `M13.1` hasn't started.
* **Branch**: `feat/tv-m13-baseline`
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code changed.
* **Decision** (the user): bench `<physical-tv>` and adjust the budget. This is one exception to M13 running on `<vm-tv>`, and the work itself stays there.
* **Setup**: the same clean probe, built for `armeabi-v7a` as `-Pdev` and not debuggable. It installed over `PiliPlus TV dev`, and the normal app wasn't touched. `默认画质` read `1080P 60帧` before any video played, and a log guard adapted from `tool/tv_m16/run.sh` watched for `gdec:1` and `Detile`. It never fired. The playing runs used a video with about 1,900 danmaku, on hardware decoding, signed out, so no watch history changed.
* **What this changes**: the earlier entry today said M13's case is the bugs, not speed. That came from `<vm-tv>`, and the TV corrects it.
  * `decide` is 8–18 % of a step, against 0.5–6 %, and 3.4–4.6 times slower idle, or 10–12 times while a video plays. Its worst p99 is 20.59 ms, more than a frame by itself.
  * On the comments list, where every step scrolls, `decide` and the ring path together are 45–53 % of a step. `ring` is 31 ms there.
  * The per-frame callback is still only 0.08 ms, so that part holds: replacing it brings no speed.
  * `raster` isn't the bottleneck `<vm-tv>` suggested, at 4–10 ms against 33–48 ms, but the home grid's 15.3 ms is a real item.
* **Budget**: the goal stays `work` p90 at or under 16.7 ms and `total` p90 at or under 33.3 ms. The gate moves to `<physical-tv>` and to what the engine controls, in `M13_BASELINE.md`. Four of its limits fail today, so they ask for a faster engine. One, `total` p90 at or under 55 ms on scrolling comments, needs the ring to move in the frame that scrolls, and nobody has shown that yet. It falls back to 72 ms if M13.2 can't do it.
* **Consequence**: M13.5 and the "done" bar in `PLAN.md` now check the budget on `<physical-tv>`, so M13.5 needs one more bench. `decide` p90 at or under 1.75 ms on `<vm-tv>` is the stand-in for day-to-day work.
* **Not the engine, so items of their own**: painting the home grid, and video and danmaku on the UI thread. The ANR from `<vm-tv>` didn't happen on `<physical-tv>`.
* **Separate finding**: a thread in the TV's codec service had been retrying since about 13 minutes after the TV started, so `run.sh`'s `C2BqBuffer failures` count isn't from these runs. Its cause is unknown, and it isn't the M16.3 hang.
* **Verification**: the clocks hold on the TV, positive over 20,841 frames. There was no ANR, no guard trip and no `moved=0 handled=1` in the six runs.
* **Not verified**:
  * One bench in one session, so nothing shows how much these numbers vary between days.
  * The playing resolution wasn't read directly. The default was `1080P 60帧`, no `gdec:1` appeared, and no 4K layer was listed.
  * The probe can't split `ring` past `decide` into the wait and that frame's work.
  * Whether the dev app's process had exited: `pidof` still returned a line straight after the force-stop, and the TV stopped answering `adb` once asleep. It was no longer on top.
* **Cleanup**: the dev app is force-stopped, and the test folder is off the TV. `PiliPlus TV dev` stays installed with the probe build. The TV was put to sleep with `KEYCODE_SLEEP` (`mWakefulness=Asleep`), and `adb` is disconnected.
* **Next** (owner: user): confirm the budget, including the extra bench before M13.5, and decide on landing and on bug 1's fix. `M13.1` waits for the go-ahead.

---

### [2026-11-01] Milestone M13 (Task `M13.0`): Done
* **Status**: ✅ Done. The inventory stays open for bugs the user remembers.
* **Branch**: `feat/tv-m13-baseline`, merged in PR 13.
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code changed.
* **Decision** (the user): the adjusted budget in `M13_BASELINE.md` stands. So the gate for M13.5 is on `<physical-tv>`, one more bench comes before M13.5, and the 55 ms limit on scrolling comments falls back to 72 ms only if M13.2 can't move the ring in the frame that scrolls.
* **Next**: landing and bug 1's fix, both in the next entry.

---

### [2026-11-01] Milestone M13: `M13.0` Landed, and `M13.0a` Added for Bug 1
* **Status**: ✅ Done. Markdown only, so no app code changed and no release follows.
* **Branch**: `docs/tv-m13-0a-task`
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Landed**: PR 13 merged, and `v2.1.6.2-fork.5889` is published. The run passed its TV checks. Its first step synced upstream, so the release also carries five upstream commits, none in `lib/tv/` or the TV tests: it ships upstream's app changes, not M13's. The second run, queued by that sync's push, published nothing.
* **Decision** (the user): bug 1's fix gets its own task between `M13.0` and `M13.1`. Until now it was only described, in `M13_BASELINE.md`, so nothing scheduled it. It's `M13.0a` because about 40 lines in these docs name `M13.1`–`M13.6`, and a letter keeps all of them correct.
* **Correction**: `M13_BASELINE.md` said the fix was proven on the device. The device build also carried the diagnostic change for bug 2, so only a widget test and the 95 TV tests cover the fix alone. `M13.0a` has its own device pass, and the change is now written out in that file, because the scratch builds aren't on any branch.
* **Next** (owner: user): the go-ahead for `M13.0a`. `M13.1` follows it.

---

### [2026-11-01] Milestone M13 (Task `M13.0a`): Bug 1 Fixed
* **Status**: ✅ Done. Down reaches every section of 我的 with the ring visible, Up comes back the same way, and all TV tests pass.
* **Branch**: `fix/tv-m13-0a-scroll-levels`
* **Files Changed**: `[MODIFY] lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The Fix**: in `_ensureVisibleInUserScrollables`, each scrollable reveals its own child, with the focused card as the rect inside it, as `Scrollable.ensureVisible` does.
* **Changed From the Written Diff**: `M13_BASELINE.md` recorded `firstTarget` only on levels the user can scroll. A test of a `NeverScrollable` list inside a scrolling one showed that was worse than no fix: the first row went 600 px off screen, where the old code drifts 56 px at the sixth row. `firstTarget` is now recorded on every level, and the diff in that file matches.
* **Tests**: 97 TV tests pass, the 95 plus two new ones, and the TV analyze step finds no issues. Without the change, the section walk fails at `card_2_0` and the `NeverScrollable` test at `row_5`.
* **Device Pass** on `<vm-tv>`, in a `-Pdev` release build with this change alone:
  * 我的, with all four `我的页卡片` sections on: Down went from `观看记录` through `稍后再看` to `我的订阅` with the ring visible, Up came back to the top, and Down left a section correctly after scrolling it sideways. The setting is back to `我的收藏`, and it held after a restart.
  * `live`, `pgc` (`番剧`, `影视` and the timeline row, which has a `NeverScrollable` `TabBarView` between its two lists), `search_panel` and the pgc introduction: Down and Up kept focus on screen with the ring visible, and sideways rows scrolled.
  * The ugc introduction: Down and Up work, but the video used has no staff row and no parts, so its horizontal rows weren't reached.
  * The user page wasn't on the list. It was added because its collapsing header is the riskiest nesting for this change. Down collapses the header correctly.
  * No ANR or crash from the app in the log for the whole run.
* **Compared With `origin/main`** (same keys, same device, on the user page and `影视`):
  * `影视`: Up from `查看更多` into `最近追剧` left that row above the top of the screen, with only a sliver of ring showing. That's bug 1's symptom on `pgc`, and with the fix the row scrolls into view.
  * The user page: going back up, the header stopped a little short of fully open, and with the fix it opens fully.
* **Seen on the Way, on Both Builds and Not Fixed Here**:
  * `pgc`: Up into a row can land on a card cut off by the right edge of the screen, and the row doesn't scroll, so the ring runs off the edge. Right scrolls such a row correctly. It's bug 5, in `M13.0b`.
  * The user page: Up from the first `查看更多` does nothing, however often it's pressed, so the tabs and `编辑资料` can't be reached by going back up. It's bug 6, a `stuck` bug in the rule chain, for M13.3 and M13.4.
  * Up doesn't always return to the card Down left. That's the missing column memory, which is M13.4's.
* **Effect on the Account**: the two playing checks ran with `开启硬解` off, and it's back on. One opened a show from the top instead of its saved position, so that episode's position went from 35:19 to 1:39, and the show moved to the front of `最近追剧`. The other, a video from `观看记录`, may have moved too. The search history was empty, and is empty again after the one entry this run added.
* **Next**: `M13.0b`, in the next entry.

---

### [2026-11-01] Milestone M13: Bugs 5 and 6 Added, and `M13.0b` Planned
* **Status**: ✅ Done. Docs only.
* **Branch**: `fix/tv-m13-0a-scroll-levels`, so `M13.0a` and `M13.0b` land together in one release.
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Decision** (the user): the two bugs seen during `M13.0a` go into the plan. The cut-off card is bug 5, fixed now as `M13.0b`, because its cause is outside the rule chain. The stuck Up on the user page is bug 6, with a recorded path in M13.3 and the fix in M13.4, because it's in the rule chain M13.4 replaces.
* **Next**: `M13.0b`, in the next entry.

---

### [2026-11-02] Milestone M13 (Task `M13.0b`): Bug 5 Fixed
* **Status**: ✅ Done. Up and Down land on a fully visible card in rows, bug 1's walk through 我的 still passes, and all TV tests pass.
* **Branch**: `fix/tv-m13-0a-scroll-levels`
* **Files Changed**: `[MODIFY] lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The Fix**: after a move's reveal, `_focusNode` runs a second one on Up and Down with the policy for the other end, and `_ensureVisibleInUserScrollables` has a new `onlyAxis` argument that limits it to horizontal lists. Vertical lists keep their one policy, so the pinned-header and tall-card handling doesn't change.
* **Tests**: 99 TV tests pass, the 97 plus two new ones, and the TV analyze step finds no issues. Without the change, Up leaves the card 140 px past the right edge, and Down leaves one 100 px past the left edge.
* **Device Pass** on `<vm-tv>`, in a `-Pdev` release build with `M13.0a` and this change:
  * `影视`: Up from `查看更多` lands on a card that used to stay cut off, and the row scrolls to show all of it, with the whole ring on screen.
  * 我的, with all four `我的页卡片` sections on: the same keys as bug 1's walk give the same path both ways. After a row was scrolled sideways, Down onto a card cut off on the left scrolled the row back to show it. The setting is back to `我的收藏`, read back on the settings row.
  * `番剧`, with its timeline row, and `search_panel`, 18 and 30 steps: the ring stayed fully on screen at every step.
  * No ANR or crash from the app in the log. No video was played, and the search history is empty again after the one entry this run added.
* **Seen on the Way and Not Fixed**: the side rail on 我的 can skip two items, so search and the bell can't be reached until the page moves. The user added it to the inventory as bug 7, and `M13_BASELINE.md` has the key run and what's known.
  * The same keys do the same on the `M13.0a` build, so `M13.0b` didn't cause it. With the row not scrolled, the rail walks correctly on that build, and a scrolled row on `影视` doesn't trigger it, so the trigger isn't understood.
  * It hasn't been compared with `origin/main`, because bug 1 stops that build reaching the page position. From the code, neither fix changes which target the rules pick, only how far lists scroll, but that's read from the code and not tested.
* **Decision** (the user): `M13.1` starts now, on top of `M13.0a` and `M13.0b`, before they land.
* **Next**: `M13.1`.

---

### [2026-11-01] Milestone M13 (Task `M13.1`): Adapters
* **Status**: ✅ Done. All 99 TV tests pass unchanged, the TV analyze step finds no issues, and a D-pad step runs no more instructions than before.
* **Branch**: `claude/tv-m13-1-adapters-654465`, on top of `fix/tv-m13-0a-scroll-levels`.
* **Files Changed**: `[NEW] lib/tv/adapters/` (eight files); `[MODIFY] lib/tv/tv_navigation.dart`, `lib/tv/tv_focus_layers.dart`, `tool/tv_m13/logging.patch`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. Nothing in `test/` changed.
* **The Move**: `tv_navigation.dart` and `tv_focus_layers.dart` now import only `tv_adapters.dart` and `tv_platform.dart` from this project, and no code in them names an upstream class. An upstream rename now breaks one adapter, not the engine. The two files went from 4,173 lines to 3,586.

| Adapter | Source | Contributes |
| :--- | :--- | :--- |
| `TvSheetAdapter` | `MiniScaffold` / `BottomSheetLayout` | What to hide (`hides`), and reads of a layout and its sheet for the lifecycle the engine still keeps |
| `TvCardAdapter` | Comment and video cards and their embedded actions | Groups (`isGroup`, `isAction`) and roles (`isSecondaryIn`, `isMicroAction`) |
| `TvListTileAdapter` | `ListTile` trailing controls, in both classes | Groups (`isGroup`) and roles (`isSecondaryIn`) |
| `TvPopupAdapter` | Popup routes and overlay dialogs | Layers (`layerProviders`) |
| `TvPlayerHudAdapter` | Upstream's player bars, which `AppBarAni` slides away | What to hide (`isSlidAway`) |
| `TvLoginAdapter` | The login QR tab | `didPushRoute` |

* **The Contract**: `tv_focus_adapter.dart` holds `TvFocusAdapter`, the layer interfaces and three focus-tree helpers the engine and adapters share. It imports only Flutter, and no adapter imports the engine, so there's no import cycle.
* **Design Note, the Hot Paths**: `hides` and `isGroup` run per ancestor per candidate, and `isSecondaryIn` per pair of candidates, so the engine calls the `const` adapters by name and never loops over a list. They're `final class`es with `vm:prefer-inline` on what the walk calls. Only the cold `layerProviders` and `didPushRoute` go through `tvFocusAdapters`. A new source that fits rows, cards, actions, sheets or layers changes an adapter and not the engine. One that needs a new concept still needs an engine change until M13.4's scorer.
* **Left Where It Is**:
  * The inline sheets' lifecycle stays in `_TvNavigationState` for `M13.2`, reading layouts and sheets through `TvSheetAdapter`.
  * The rule chain stays for `M13.4`. It now reads rows, cards and actions. The engine still tests `InkResponse`, `IconButton` and `TextField` to see whether a control is enabled, which is Flutter and not upstream.
  * `Wrap` as a group, and the pinned sliver header handling, are Flutter types outside the six sources.
  * `tv_player_hud.dart` keeps its calls into upstream's player, because M14 owns that file and the plan keeps `M13.1` off it. So `TvPlayerHudAdapter` is small: the slide check is all the engine knew about the player.
* **Names for M13.5**: `ARCHITECTURE.md` and `REVIEW.md` keep the old names until that task's docs pass. `_TvFocusLayer` and `_TvFocusLayerProvider` lost their underscores and moved to `tv_focus_adapter.dart`. `_OverlayFocusLayer`, `_RouteFocusLayer` and `_RouteFocusLayerProvider` moved to `tv_popup_adapter.dart`. `_inspectBottomSheetNode` is `TvSheetAdapter.inspect`, and `_subtreeHasRequestableFocus` is `hasRequestableFocus`. `enclosingListTile`, `enclosingInkResponse` and `enclosingButton` are `enclosingRow`, `enclosingCard` and `enclosingAction`.
* **`logging.patch`**: regenerated, because its context held the removed imports. It has the same six hooks, and the probe file is byte for byte the same.
* **Tests**: 99 TV tests pass with no change to `test/`, and the TV analyze step finds no issues.
* **What the 99 Tests Don't See**: 29 mutants, each breaking one adapter contribution. 14 fail the tests. The other 15 pass all 99: the tile group in either class, the trailing role, sheets' opening and closing states, the body-slot fallback, micro actions, the slid-away check and the login switch. Passing tests prove little on those paths.
* **Differential Trace**: to cover those, a throwaway test drove seeded keys through tiles, cards, slid-away bars, sheets frame by frame, popups, overlay dialogs and the login tab, and logged focus, ring and scroll offsets at every step. Base and branch match on all 68,759 lines. It catches 11 of the 15 mutants. Of the other four, one is dead code and one only changes cost (see below); `trigger not remembered` changes nothing because `_onFocus` already remembers that node; and `no enclosing active sheet` only matters when a replaced sheet's record has no trigger. That last one wasn't exercised, and its code moved verbatim. The test isn't committed.
* **Speed, Machine Code**: the same `--split-debug-info` build of both, disassembled, instructions and direct calls:

| Function | Instructions | Direct calls | Notes |
| :--- | :--- | :--- | :--- |
| `evaluateNode`'s walk | 1,377 → 1,348 | 43 → 43 | No adapter code left out of line |
| `_findVerticalCandidate` | 927 → 927 | 49 → 49 | |
| `_filterOutEmbeddedSecondaryActions` | 376 → 376 | 30 → 30 | |
| `_isEmbeddedSecondaryOf` | 73 → 71 | 5 → 5 | |
| `inDirection`'s closure | 719 → 788 | 60 → 63 | `_isEmbeddedSecondaryOf` now inlines here: one call fewer on the path, with its body in line |
| `_findHorizontalCandidate` | 475 → 541 | 64 → 67 | The same |

  No new loop and no new call on the path. On the per-frame path `_discover` gains five instructions, for its new argument.
* **Speed, Timing** on `<vm-tv>`, `decide` in ms, with the same keys, alternating builds in A-B-B-A order:
  * Home, 8 runs and 991 steps on the final build: mean 0.945 → 0.938, p50 0.92 → 0.94, p90 1.32 → 1.28 (permutation test on run means, p = 0.77).
  * Settings, 音视频设置, 4 runs and 675 steps: mean 0.80 → 0.80, p50 0.78 → 0.79, p90 1.12 → 1.06.
  * Per frame, `engine` p50 over 20 home runs: 19.4 → 19.9 µs (p = 0.81). It follows the time of the session, not the build.
  * The settings runs and the per-frame comparison used builds from before the last change, which only made a role a `bool` instead of an enum. That first version read 5 % slower on home over 12 runs (0.923 → 0.972, p = 0.25). It wasn't proven, but it added a compare per pair of candidates, so it went.
  * Not timed: comments and the video page, which would need a video playing. They rest on the machine code. `<physical-tv>` wasn't used, so the budget's real check is still M13.5's bench.
* **Seen on the Way and Not Fixed**:
  * `_isPrimaryContainer` carries `w is InkResponse` from two copies of the old code. It can't be true: a focus node's context is a `Focus`, and `InkResponse` sits above it. Removing it changes nothing in the tests or the trace.
  * `TvNavigationObserver.didPush` still calls `ModalRoute.of(current.context!)`, the dependency on the focused widget that `R13` removed elsewhere.
  * Upstream's `MiniScaffold` trips a debug-only assert when a sheet replaces an open one. It doesn't exist in a release build.
* **Device Pass** on `<vm-tv>`: 20 home and 4 settings runs, D-pad keys plus Select on the rail, the gear and a settings pane, with a screenshot before each. No video was played and no setting changed. `PiliPlus TV dev` is left on a build of this branch without the probe.
* **Next**: `M13.2`, on the user's go-ahead. It reworks the sheets' lifecycle, and the 99 tests don't pin those opening and closing states, so the trace's sheet scenes should become real tests first.

---

### [2026-11-01] Milestone M13 (Task `M13.1a`): Tests for What the Adapters Carry
* **Status**: ✅ Done. 119 TV tests pass, the 99 plus 20 new ones, and the TV analyze step finds no issues.
* **Branch**: `claude/tv-m13-1-adapters-654465`.
* **Files Changed**: `[MODIFY] test/tv_navigation_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code changed.
* **Decision** (the user): the paths `M13.1` found the tests couldn't see get real tests before `M13.2`, because that task reworks the sheets' lifecycle.
* **The Tests**, in the group `paths the adapters carry (M13.1a)`, which CI runs with no workflow change:

| Path | Tests |
| :--- | :--- |
| `ListTile` trailing controls, material and upstream | Right onto a button and back, Right onto a switch and back, and Up and Down staying on the tiles: 6 tests |
| A `⋮` over a card | Up and Down land on the card, also from a narrow control right above the `⋮` |
| A player bar slid out of its box | A list inside it stays out of reach until it slides back |
| The login QR tab | Controller registered first, or a frame late, or never, and another route leaves the tab alone |
| Inline sheets | Takes focus while opening, opened late from outside it, gives focus back as it starts closing, takes no keys while closing, closed while still opening, trigger gone with something left in the body, and with nothing left |

* **Checks**:
  * 25 of the 29 mutants from `M13.1` now fail a test, up from 14. The two tests that first missed theirs show why such a check matters. A full-width card hides the `⋮` rule, because the card under it is the nearer centre anyway. And `isAnimatingOpen` turned out to keep a late sheet from waiting out the 12-frame empty probe, about 200 ms, which an ordinary open never shows.
  * All 119 also pass on the engine from before `M13.1`, so they pin existing behavior and not something the refactor introduced.
  * No line of an existing test changed: the diff to the test file only adds lines.
* **Still Invisible**, the same four as in `M13.1`:
  * `no enclosing active sheet`: the guard only matters for a replaced sheet whose record has no trigger, and from the code the node it would save is gone by then.
  * `all subtrees requestable`: only changes cost, because the probe after it finds nothing either.
  * `trigger not remembered`: `_onFocus` already remembers that node, and the layer stack restores it anyway.
  * `drop the InkResponse check`: dead code, listed in `M13.1`.
* **Not Pinned, on Purpose**:
  * Right onto a `⋮`: that's bug 3, so the expected path belongs to M13.3 and the fix to M13.4.
  * One sheet replacing an open one: upstream's `MiniScaffold` trips a debug-only assert there, so a widget test fails on the assert. The trace in `M13.1` covered it and matched. `M13.2` should watch this path, because it has no test.
* **Device Pass**: none needed. No app code changed.
* **Next**: `M13.2`, on the user's go-ahead.

---

### [2026-11-02] Milestone M16 (Task `M16.5`): Live Rooms on the Video Plane
* **Status**: ✅ Done on `variant/4k-passthrough`. Signed-in 2K/4K live soak waits for a signed-in session.
* **Why**: the user tested a 2K live stream in a room opened directly (`vo=gpu`) and hit the kernel panic (`sys.boot.reason=watchdog`), showing that >1080p (`gdec:1`) on the GPU path is unsafe for live streams too (`M12_CRASH_DEBUG.md`, Question 5 & H5 update). In `M16.2`–`M16.4`, `TvVideoPlane.forNewPlayer` and `TvVideoPlane.refusesTexture` both exempted `isLive`, leaving directly opened >1080p live rooms on `vo=gpu` and refusing 4K videos opened from a live room.
* **Files Changed**:
  * `[MODIFY]` `lib/tv/tv_video_plane.dart`, `lib/plugin/pl_player/controller.dart`, `lib/tv/tv_player_hud.dart`, `lib/pages/live_room/controller.dart` (+1/−1), `.github/workflows/tv-checks.yml`, `tool/tv_m16/run.sh`, `test/tv_video_plane_test.dart`, `test/tv_player_hud_test.dart`.
  * `[MODIFY]` `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/4K_VARIANT.md`, `docs/tv/M12_CRASH_DEBUG.md`, `docs/tv/PLAYBACK_PARAMETERS.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Changes**:
  * `TvVideoPlane.forNewPlayer()` drops `{required bool isLive}`: live rooms opened while `4K 视频直通` is on now run on `TvVideoPlane`, and videos opened from a live room reuse that plane player instead of being refused.
  * `TvVideoPlane.refusesTexture` refuses any live stream on a player not on the plane while `4K 视频直通` is on (even with `width == null && height == null`), showing `当前无法启用视频直通，请返回首页后重新打开直播`.
  * `TvVideoPlane.capStoredQuality` clamps stored `liveQuality` and `liveQualityCellular` above `原画` (`10000`, `LiveQuality.origin.code`) back to `10000` when `4K 视频直通` is turned off (`原画` is 1080p in Bilibili's multi-tier live ladder, below `15000` `2K`).
  * `TvPlayerHud._togglePlayPause` retries a plane failure via `(widget.onRefresh ?? _pl.refreshPlayer)()` so `Select` works on live rooms (`LiveRoomController.queryLiveUrl`) as well as videos.
  * `LiveRoomController.queryLiveUrl` marks `isLoaded.value = true` via `whenComplete` on `initLiveUrl` instead of waiting for `_fetchBlockRules` (10 s timeout + 2 retries), keeping live `_PlaneSurface` mount well inside the 8 s `surfaceTimeout`.
  * `tool/tv_m16/run.sh` checks both 2K (`2560 × 1440`) and 4K (`3840 × 2160`) `SurfaceView` layers for `CLIENT` composition.
* **Verification**:
  * Analyze (`tv-checks.yml` list including `lib/pages/live_room/controller.dart`): 0 errors, 0 warnings (2 pre-existing upstream infos in `lib/utils/update.dart`).
  * Automated tests: **146 / 146** TV tests pass (`65` navigation, `31` HUD, `50` video plane).
  * `-Pdev` `armeabi-v7a` release APK built and installed over `PiliPlus TV dev` on `<physical-tv>` (~34 h uptime, warm).
* **Device checks on `<physical-tv>`** (`PiliPlus TV dev` signed out after `M13.0`, under `tool/tv_m16/run.sh` guards):
  * **Direct landscape live room (`plane` guard)**: `c2.mtk.avc.decoder` opened with `hwRender:1, gdec:0` (`Detile 45` start burst only), `DEVICE(MM)` layer at `[0, 536, 2332, 1846]` in split-screen.
  * **Direct portrait live room, split-screen → fullscreen, and Home & back (`plane` guard)**: opened with `hwRender:1, gdec:0` and `DEVICE(MM)` 9:16 pillarbox rect `[622, 224, 1710, 2160]` in split-screen and `[1312, 0, 2526, 2160]` in fullscreen; `KEYCODE_HOME` detached cleanly and resuming `MainActivity` re-attached on a new `hwRender:1, gdec:0` decoder with picture restored (`Detile 71` across both attaches).
  * **Live room → video → Back to live room (`plane` guard)**: opened a live room (`hwRender:1, gdec:0`, `DEVICE(MM)`), opened `BV1kMxM6FECM` on top of it (`1920 × 1080` via `免登录1080P`, `hwRender:1, gdec:0`, `DEVICE(MM)` `[0, 0, 3840, 2160]`, not refused), and pressed Back twice to return to the live room, which resumed on a third `hwRender:1, gdec:0` `DEVICE(MM)` decoder.
  * **Toggling `4K 视频直通` off with `直播默认画质: 4K` + `gpuguard` check**: picked `4K` (`20000`) in `直播默认画质`, turned `4K 视频直通` off, verified `直播默认画质` automatically read `原画`, and ran a 20 s live launch under `gpuguard` (`hwRender:0, gdec:0`, `Detile 0` on Flutter's texture); restored `4K 视频直通` on afterwards.
* **Not verified**:
  * Signed-in `1080p` (`原画`), `2K` (`15000`) and `4K` (`20000` / `25000`) live streams and live → `4K60` video on `<physical-tv>`, because `PiliPlus TV dev` is currently signed out (`mid=0`) and Bilibili clamps unauthenticated live streams to `qn=150` (`854 × 480` / `540 × 960`) and videos to `1080P`.
* **Cleanup**: `PiliPlus TV dev` is force-stopped with `4K 视频直通` back on (`默认画质: 1080P 60帧`, `直播默认画质: 原画`, `免登录1080P` on); temporary `/data/local/tmp/m12` and screenshot files are removed from `<physical-tv>`; `dumpsys -t 6 media.player` answered in `< 1 s`; the user's normal app wasn't touched; all 38 SDK and pub-cache patches are reverted.
* **Next** (owner: user): optional signed-in 2K/4K live check on `<physical-tv>`, and upstream `main` sync when ready.

---

### [2026-11-04] Milestone M13 (Task `M13.2`): One Reconcile Loop, Inline Sheets on the Layer Stack
* **Status**: ✅ Done. All 119 TV tests pass unchanged, the TV analyze step finds no issues, a differential trace matches the engine before `M13.2` line for line, and a D-pad step runs the same machine code as before.
* **Branch**: `claude/tv-m13-2-reconcile-7332fc`, on top of `main` after `v2.2.0-fork.5907`. It lands through its pull request, and landing it publishes a release: the release job merges upstream first.
* **Files Changed**: `[MODIFY] lib/tv/tv_navigation.dart`, `lib/tv/tv_focus_layers.dart`, `lib/tv/adapters/tv_focus_adapter.dart`, `lib/tv/adapters/tv_sheet_adapter.dart`, `tool/tv_m13/logging.patch`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. Nothing in `test/` changed.
* **One Reconcile Pass**: `_reconcile(pass)` in `_TvNavigationState` is now the only place that moves focus or the ring after an event. Its steps always run in one order: layers (modal, then the inline sheets) → whether the focused node is still valid → recovery → reveal → ring. A pass carries its reason, which picks the steps:

| Reason | Trigger | Steps |
| :--- | :--- | :--- |
| `focus` | The focus listener, and app resume | All five |
| `layers` | A frame found a modal layer opening, closing or losing focus | Layers |
| `sheets` | A frame found an inline sheet with work | Layers, then validity and recovery |
| `scope` | A frame found focus resting on a scope | Layers, then validity and recovery |
| `invalid` | A frame found the focused node out of reach | Layers, then validity and recovery |
| `select` | Select with nothing reachable focused | Layers, then recovery, at once |
| `scroll` | A scroll notification | Validity, at once; the focus change it causes brings the rest |
| `ring` | A frame found the ring out of date | Ring |

  These replace seven post-frame closures in `_syncFocusRectAfterLayout`, the closure in `_onFocus`, and the recovery code in `_handleKeyEvent` and `_handleScrollNotification`. `_focusSyncScheduled` and `_rectSyncScheduled` became `_passPending` and `_ringPending`, with the same rules: the first request of a kind wins until it runs. Each recovery keeps the rules its trigger had, as a branch of step 3, for M13.4 to replace with the scorer and column memory.
* **The Frame Check**: layout can move the focused node with no event (a scroll animation, a list that grows, a sheet that slides), so a persistent frame callback stays. It's now `_onFrame`, a check that reads a few cheap signals and asks for a pass when one changed. It never asks for a frame itself, so a still screen costs nothing, and per-frame work happens only while something else animates. This is how "it replaces the per-frame callback" was read, and the user agreed to it in the plan.
* **Inline Sheets as a Non-Modal Layer**: the sheets' lifecycle moved out of `_TvNavigationState` into `_TvSheetLayers`, which `_TvFocusLayerStack` owns next to its modal records. `stack.reconcile()` runs the modal layers, then the sheets, as `_reconcileFocusLayers` did. Each tracked sheet is a `TvSheetLayer` (`tv_sheet_adapter.dart`), a `TvFocusLayer` with the new `isModal` set to `false`: it covers only its layout's body, which the adapter's `hides` keeps out of reach, focus moves in once (also when its content mounts late) unless the user went elsewhere first, nothing pulls focus back, and focus goes back to the trigger as soon as it starts closing. The modal stack's `occludes` still loops over modal records only. The lifecycle code moved with its rules unchanged; `_TvSheetRecord` now holds the layer instead of the sheet widget.
* **The Status Listener**: a `TvSheetLayer` listens to its sheet's `AnimationController` and marks the sheets dirty on each status change. That's what lets a frame skip the sheets' bookkeeping (the walk up the focused node's ancestors, and the loops over tracked and known layouts) while every tracked sheet is settled and nothing changed. A skipped frame still checks, cheaply, that each tracked sheet is still the one in its layout, that no known layout shows a new sheet, and that every sheet layout around the focused node shows the same sheet in the same state. Focus changes, registrations and passes mark the sheets dirty too. Closing still gives focus back on the same frame as before: the listener wakes the bookkeeping, and the pass runs at the end of the frame, as the old per-frame check did.
* **What Stayed the Same**: the rule chain and `inDirection`, `evaluateNode` and the traversal cache, the adapters' hot-path calls, `findRecoveryFocus` and `findFirstFocus`, the 45 ms repeat throttle, `_ensureVisibleInUserScrollables` with the bug 1 and bug 5 fixes, the 12-frame empty probe, the 500 ms settle window, the popup and overlay providers, and `TvNavigationObserver`. M7's one-frame ring wait on steps that scroll stays, so the baseline's 55 ms limit for scrolling steps isn't attempted here. Bugs 2, 3, 4, 6 and 7, the dead `InkResponse` check and `didPush`'s `ModalRoute.of` are untouched.
* **One Assumption**: a skipped frame relies on the focused widget keeping its ancestors. If a `GlobalKey` moved the focused widget into or out of a sheet's slot with no focus change, the bookkeeping would only see it on the next event. Nothing in the app was found to do that.
* **Tests**: 119 TV tests pass with no change to `test/`, including the `paths the adapters carry (M13.1a)` group, and the TV analyze step finds no issues.
* **Differential Trace**: the `M13.1` trace test was lost with its worktree, so a new one was written and not committed. It drives seeded keys, Select, Back, scrolls, page switches, unfocus and app resume through four sets of scenes, and logs the focused node, the ring, every scroll offset and whether a frame is scheduled after every frame:
  * tiles, cards with a `⋮` over them, both `ListTile` classes, a two-page `PageView`, and cards removed by Select (10 seeds);
  * a player bar sliding in and out (4 seeds);
  * inline sheets frame by frame, 18 frames per action (16 seeds): a plain sheet, a second layer with its own `MiniScaffold` and a third layer inside it, content that mounts late, a sheet with nothing focusable, a sheet opened late from the left column, the trigger removed while it's open, a popup menu over the page, and **one sheet replacing an open one**, the path no test covers;
  * routes pushed and popped, a dialog route and a `SmartDialog` overlay (6 seeds);
  * fixed scenes for the frame skip, in four sheet seeds: a second layer opened by code inside an open sheet, around the focused node, a sheet opened over an open one by code while focus is outside it, and focus asked for behind an open sheet.

  Base and branch give the same 27,200 lines, byte for byte, and base gives the same lines on a second run.
* **Mutants**: one break at a time, each run against the 119 tests and the trace (`M13.1`'s script, extended):
  * The 29 from `M13.1` give the same result as in `M13.1a`: 25 fail a test, and the same four change nothing either can see (`no enclosing active sheet`, `all subtrees requestable`, `trigger not remembered`, the dead `InkResponse` check).
  * 29 new ones break the pass, the sheet layer and the frame skip. 12 fail a test or change the trace, among them: no restore to the trigger, no body fallback, a replaced sheet keeping its promotion, the focus pass skipping the reveal, the frame's out-of-reach recovery dropped, select ignoring a pending scroll recovery, the frame skip ignoring its dirty flag, and **the sheet's status listener not reporting**, which the trace catches.
  * Eight change nothing either can see, on paths the old engine had: a scroll's unfocus, remembering the focused node, the scope branch clearing the ring, the sheets pass's own recovery, app resume clearing the pending flags, dropping nested sheets on close, and noting a user who left a sheet waiting for content (twice: the note itself, and the layer's `contains` it uses). The first seven, broken the same way on the engine before `M13.2`, are just as invisible, so these are old blind spots, not new ones. They moved without change.
  * The other nine are in the frame skip and the pass flags. The skip's single checks (tracked sheets, known layouts, the layouts around focus, the focused node, and settling only when every sheet is settled) each change nothing alone, because they cover each other. Tracked, known and around switched off together change the trace at the second-layer scene above. Setting the dirty flag on a focus change or on a pass also duplicates the focused-node check, and turning both off changes nothing either can see. `ring shares the pass flag` and `never skips` change nothing too; the second shouldn't.
* **Speed, Machine Code**: the same `-Pdev` `--split-debug-info` builds of both, with the probe, disassembled. Instructions and direct calls:

| Function | Instructions | Direct calls | Notes |
| :--- | :--- | :--- | :--- |
| `evaluateNode` and its closures | 1,768 → 1,768 | 70 → 70 | |
| `_findVerticalCandidate` | 927 → 927 | 49 → 49 | |
| `_findHorizontalCandidate` | 541 → 541 | 67 → 67 | |
| `_filterOutEmbeddedSecondaryActions` | 376 → 376 | 30 → 30 | |
| `_isEmbeddedSecondaryOf` | 71 → 71 | 5 → 5 | |
| `inDirection` and its closures | 875 → 875 | 71 → 71 | |
| `isEffectivelyFocusable` (both) | 15 → 15, 20 → 20 | 2 → 2, 4 → 4 | |
| `_computeFocusedRect` | 202 → 202 | 17 → 17 | |
| `_TvFocusLayerStack.occludes` | 71 → 81 | 5 → 5 | With no layer open, the path is the same instructions. With a dialog or popup open, each record costs one class-id compare more |
| Per frame: `_syncFocusRectAfterLayout` and its helpers → `_onFrame`, `frameHasWork` and its helpers | 1,308 → 844 | 102 → 63 | Smaller, because the passes left it. With no sheet in play, a frame makes one call more (`frameHasWork`) |
| Per focus change: `_onFocus` and its closure → `_onFocus`, `_requestReconcile`, `_reconcile` | 552 → 611 | 55 → 60 | One call more per focus change |
| `_handleScrollNotification` | 106 → 37 | 12 → 4 | Its body moved into the pass: two calls more per notification |

  The D-pad decision runs the same machine code. `occludes` first came out at 107 instructions with four calls more, because the compiler inlined the sheet layer's `occludes` into the modal loop, where a sheet never is. `TvSheetLayer.occludes` is now `vm:never-inline`, which leaves the one compare.
* **Speed, Timing** on `<vm-tv>`, `decide` in ms and `engine` per frame in µs, with the same keys as `M13.0`, alternating builds in A-B-B-A order, on the final builds:
  * Home, 8 runs and 491 steps each: mean 0.967 → 0.980, p50 0.97 → 0.98, p90 1.27 → 1.28, p99 1.46 → 1.46 (permutation test on run means, p = 0.80). `engine` p50 14.0 → 14.0.
  * Settings, 音视频设置, 4 runs and 334 and 336 steps: mean 0.841 → 0.790, p50 0.87 → 0.80, p90 1.06 → 1.02. `engine` p50 12.5 → 13.0.
  * Both follow the time of the session more than the build: home's base runs went from 0.885 to 1.016 over the session. The `decide` machine code is the same, so neither difference is the change.
  * Not timed: comments and the video page, which need a video playing, and a frame with a sheet open. They rest on the machine code. Timing wasn't repeated on `<physical-tv>`.
* **Device Pass** on `<vm-tv>`: the 12 timing runs, then the clean branch build: the home grid and the side rail with D-pad keys, then 我的 → the gear → 音视频设置 → the right pane, `CDN 设置` opened and closed with Back (focus went into the dialog, moved inside it, and came back to `CDN 设置`; the setting stayed 备用URL). A screenshot came before each Select. No video was played and no setting changed. `PiliPlus TV dev` is left on a build of this branch without the probe, and the emulator is stopped.
* **Device Pass** on `<physical-tv>` (32-bit `-Pdev` builds of the base commit and of this branch, without the probe):
  * Two fixed D-pad walks over the home grid from a fresh start, 23 and 18 keys: into the tabs, down the grid as it scrolls, Left across columns and onto the rail, up the rail to the avatar, back along the tabs, and Down from `影视`. A screenshot after every key, on both builds. The ring lands on the same item at every step in both, although the feed shows other videos on each start.
  * In the free walk before them, Right from a top-row card half under the tab bar went to `影视`, Down from `影视` went to the left column, and one Left went to the rail. The fixed walks give the same moves on base, so they come from the old rules, not from `M13.2`. They're left for M13.3's recorded paths and M13.4.
  * On this branch: 我的 → the gear → 音视频设置 → the right pane, then `CDN 设置` opened with Select, Down and Up inside the dialog, and closed with Back. Focus stayed in the dialog while it was open, came back to `CDN 设置`, and the setting stayed 备用URL.
  * The dev app there is signed in now, so only arrow keys were used away from those Selects, and there was a screenshot before each Select. No video was played and no setting changed. `PiliPlus TV dev` is left on this branch's build and stopped, the TV is on its home screen, and nothing was pushed to it.
* **Next**: `M13.3` (recorded D-pad paths), on the user's go-ahead.

---

### [2026-11-04] Milestone M13 (Task `M13.3`): Recorded D-Pad Paths
* **Status**: ✅ Done. 144 TV tests pass: the 119 from before, unchanged, and 25 recorded paths, 13 of them known failures. The TV analyze step finds no issues.
* **Branch**: `claude/tv-m13-3-paths-36ae14`, on top of `main` after PR 17 (`M13.2`) and the upstream merge after it.
* **Files Changed**: `[NEW] test/tv_path_harness.dart`, `test/tv_paths_test.dart`; `[MODIFY] test/tv_player_hud_test.dart` (lines added only), `.github/workflows/tv-checks.yml` (analyze and test the new files), `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code changed, and nothing in `lib/tv/`.
* **How a Path Works** (`tv_path_harness.dart`): a path is a start node and a list of steps, each a key (the arrows, Select, or Back as the system back button) and the label of the node focus should land on. After each step the replay checks the focused node, that the ring is drawn on it, that all of the ring is on screen, and that the node isn't cut off by any list around it. Where more than one landing is right, a step lists them with `|`; there are four such steps, noted below. The expected path is the correct one, including the inventory's fixes.
* **Known Failures**: a `KnownFailure` names its bug and the step that goes wrong, and either where the old rules land (`landsOn`) or that they land on the right node but leave it cut off (`cutOff`). The replay checks every step before it as usual, then checks that this step goes wrong in exactly that way. If the bug is fixed the test fails with "no longer shows: make it an ordinary step", and if it goes wrong some other way it fails too. So the old scorer keeps passing, and M13.4 drops each `KnownFailure` as its scorer fixes that step. Each test's name starts with `[known failure: bug N]`.
* **The Scenes**: the real pages need GetX controllers, Hive and the network, so each scene copies its page's layout at the TV's logical size, 960×540, with the real containers where they're cheap: `NavigationRail` with the avatar, bell and search above it, the scrollable `TabBar`, `ExtendedNestedScrollView`, `SimpleScaffold`, `MiniScaffold`, upstream's `ListTile`, `SelectDialog`, `SliderDialog`, the home grid's `SliverGridDelegateWithExtentAndRatio` at the TV's card width, and the real `TvPlayerHud` with the HUD tests' fakes. Cards copy `VideoCardV`, `VideoCardH` and `VideoCardHLater`, comments copy `ReplyItemGrpc`. The video page's paths are in `tv_player_hud_test.dart` because the fakes are there.

| Screen | Paths | Known failures |
| :--- | :--- | :--- |
| Home grid with the rail | Columns and rows, Left from the first column onto the rail, Up onto the tabs; the rail from `首页` to the avatar and back | Bug 8: Right and Left from a card cut off by the tab bar land on `直播` and `影视`. Bug 10: Right onto a card cut off at the top and Left onto one cut off at the bottom leave it cut off. Bug 9: Down from a tab lands on the row's first card, after leaving from another card and with no card to return to |
| 我的, four sections | Down and Up through every section as the page scrolls (bug 1), a row walked to its end and back (bug 5) | Bug 7: with 观看记录 scrolled sideways, Up from `首页` skips search |
| User page | A tab's list walked down and up as the header folds away | Bug 6: Up from the first row stays there |
| Settings | The categories end to end; `SelectDialog` and `SliderDialog` opened, walked and closed with Back onto their tiles | Bug 9: Left from a setting lands on the category level with it, not the one it came from |
| 稍后再看 | Columns, and Right onto a card's `×` | Bug 4: Up from a `×` in the right column lands on the left card of its row. Bug 2: Down from the last card doesn't reach `播放全部` |
| Video page, split view | The quick strip, the introduction's actions, Right into the related list, Up onto its tabs | Bug 3: Right from a related card doesn't reach its `⋮` |
| Comments | The first layer and its actions, `评论详情` and `对话列表` opened from it, Back to each trigger | Bug 2: Down from the last comment doesn't reach the reply button |
| Player HUD | `播控` opens it, the D-pad walks its pills and the progress bar, Back closes it | None |

* **The Three Moves From `<physical-tv>`**, decided with the user:
  * Right from a top-row card half under the tab bar went to `影视`: wrong, reproduced in the scene, and it's bug 8. The rule measures the card by its whole rect, and a tab just past the card's edge counts as nearer than the next card.
  * Down from `影视` went to the left column: wrong by the user's decision. Down should return to the card focus left the grid from, and with nothing to return to, go to the card under the tab. It's bug 9, M13.4's column memory, and the same rule makes Left in settings return to the wrong category.
  * One Left from the grid went to the rail: not reproduced. In the scene, Left steps one column at a time, also from a card cut off at either edge, and reaches the rail only from the first column. That path passes.
* **Found While Recording**:
  * **Bug 10**: Left and Right onto a card cut off along its vertical list don't reveal it, the vertical counterpart of bug 5. `M13.0b` deliberately left Left and Right with one policy.
  * **Bug 7's likely cause**: the scene reproduced it. The first card of the row scrolled sideways sits under the rail, at x −114 to 66, over search and the bell, and `_filterOutEmbeddedSecondaryActions` drops a small button inside any candidate's rect before the off-screen card itself is dropped. Not proven on a device.
* **Steps With More Than One Right Landing**: Up from a card that every tab sits over (any tab); Up from the user page's first row (the tab focus left from, or the tab that's showing); Up from a `×` in bug 4 (the `×` or the card above); Back from the HUD (the strip's first pill, as today, or its trigger `播控`).
* **Kept as Today, by Design**: a second-layer sheet puts focus on its close button first, as M9 decided. `SelectDialog` lands on its first option, so the path selects the first value, where the first and the chosen option are the same. Neither is in the inventory.
* **Checks**: `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart test/tv_paths_test.dart` passes 144; no line of an existing test changed, only lines added to `tv_player_hud_test.dart`. The TV analyze step, with the two new files added, finds no issues. CI's `tv-checks.yml` now analyzes and runs them.
* **Limits**: the scenes copy the pages' layout; they aren't the pages. A path can pass in a scene and fail on the device if a page differs, as bug 7's two runs show. No device run was needed or done.
* **Next**: `M13.4` (scoring function and column memory behind a flag), on the user's go-ahead.

---

### [2026-11-04] Milestone M13 (Task `M13.4`): Scoring Function & Column Memory, Behind a Flag
* **Status**: ✅ Done. Under the new scorer all 25 recorded paths pass with no known failures, and all 119 older tests pass unchanged. The rule chain stays the default and still passes with the 13 known failures. 152 TV tests pass under each scorer: the 144 from before and 8 new ones. On `<vm-tv>`, `decide` p90 under the scorer is 1.46 ms on home and 1.12 ms in settings, under the 1.75 ms stand-in for the budget. The TV analyze step finds no issues.
* **Branch**: `claude/tv-m13-4-scorer-3c490b`, on top of `main` after PR 18 (`M13.3`). It lands through its pull request, and landing it publishes a release.
* **Files Changed**: `[NEW] lib/tv/tv_focus_scorer.dart` (a part of `tv_navigation.dart`); `[MODIFY] lib/tv/tv_navigation.dart` (lines added only: the flag, the dispatch in `inDirection`, the bug 10 reveal, the overlay), `test/tv_path_harness.dart` (`walkPath` ignores `known:` under the scorer), `test/tv_paths_test.dart` (lines added only), `.github/workflows/tv-checks.yml`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. `tv_player_hud.dart` isn't touched.
* **The Flag**: `TvFocusTraversalPolicy.scorer`, `TvFocusScorer.rules` or `TvFocusScorer.scored`. It defaults to `rules`, unless a build or test run passes `--dart-define=TV_FOCUS_SCORER=scored`. Tests can set it while the app runs. `inDirection` builds the same candidate list for both and hands it to one or the other, so the timing probe's `decide` covers both. Recovery, first focus and the reconcile loop are unchanged. M13.5 adds the hidden switch.
* **The Snapshot**: built once per decision from the candidates `inDirection` already collects. Each candidate gets:
  * **Its rect.** Along a list it shares with the focused node it keeps its whole rect, because it gets scrolled into view. Along any other list, or with no list, it must show as the rule chain asks (its centre inside, or half the list), and is clipped to that list and the screen. A node that doesn't show is dropped first, before anything else looks at it.
  * **Its lists and its role.** An action belongs to the card or tile it's inside in the focus tree. A small action also belongs to the visible part of a card it's laid over.
  * **The focused node's own measure.** It's measured by its visible part, so a card cut off by its list no longer reaches into the tab bar.
* **The Score** (lower wins), over candidates past the focused node. A candidate sharing more than half its height with the focused node (its width, for Left and Right) is level with it, so it doesn't count as above or below.
  * **The terms**: the gap along the move; the gap across it; how much of the narrower rect misses the other (weight 100 on Up and Down, 600 on Left and Right, where a level node comes first as in the rule chain); 1,000 for each group around the focused node that the candidate isn't in; and a small tie-break. The tie-break is reading order for a candidate wholly under a wider focused node on Up and Down, so a header leads to the start of its row; otherwise it's the offset between centres.
  * **What's left out**: actions of other cards.
  * **A floating control**: one over the focused list (in neither that list nor a list nested in it) counts as lying just past the list's end, so it's reached once nothing in the list is left in that direction.
  * **Up inside the focused list**: measured by scroll order, so a pinned or floating header is placed where it sits in the list, as in the rule chain.
* **Moves Inside a Tile or Card**: kept as the rule chain makes them.
  * Right from a tile reaches its trailing control, and Left comes back.
  * Left and Right move between a card's buttons, and Left from the first returns to the card.
  * Right from a card reaches its own buttons only when nothing lies past it. A `⋮` laid wholly over its card counts as one of them, as in `VideoCardH`.
* **Column Memory**: per group, for lists and tab bars. A group is a list the user can scroll, a `TabBar`, a `NavigationRail` or a `FocusTraversalGroup`. All of them count in the cost of leaving, but only lists and tab bars keep a memory. The plan named lists and `FocusTraversalGroup`. The tab bar was added because the user page's tab bar isn't a list. The rail was added because leaving it has to cost, or Up from `首页` goes to a card up and to the right.
  * **No memory for the rail**: on `<vm-tv>` the rail remembered the avatar, which has focus at start-up. So every Left from the grid went to the avatar, and the timing run parked there, where Left and Up do nothing. The overlay showed it. The rail is a menu, so Left now lands level with the card, as in the rule chain and M13.3's home path. A `FocusTraversalGroup` keeps no memory either.
  * **Saving**: at each scored decision, every group around the focused node remembers it.
  * **Restoring**: when the winner is in groups the focused node isn't in, the outermost of them is checked. If it remembers a node that's still a candidate in this direction and shows on screen, that node wins instead.
  * **What it doesn't see**: memory is written only on D-pad moves, not on Select, touch or recovery.
* **Bug 10**: on Left and Right, under the scorer, `_focusNode` reveals a second time along the vertical list, with the policy for its other end, as `M13.0b` does for rows on Up and Down. It's skipped for a node taller than the list, so tall cards and pinned headers keep the one policy.
* **How Each Bug Is Fixed**:

| Bug | What fixes it |
| :--- | :--- |
| 2 | A floating control counts as just past the end of the list under it |
| 3 | A `⋮` laid wholly over its card counts as the card's own |
| 4 | A candidate level with the `×` isn't above it |
| 6 | No rule asks for a target's list to be above or below the focused one |
| 7 | A card scrolled out of its row is dropped before it can own the rail's buttons, and it owns only by its visible part |
| 8 | The focused card is measured by its visible part, and leaving the grid costs |
| 9 | Column memory, and the centre offset when there's nothing to return to |
| 10 | The second reveal on Left and Right |

* **The Debug Overlay**: `--dart-define=TV_FOCUS_SCORES=true` (or `TvFocusTraversalPolicy.debugRecordScores` in a test) keeps each decision in `debugLastDecision`. A second `CustomPaint`, under the ring so the ring stays the last painter, outlines each candidate with its score, or with why it was dropped: `off` (doesn't show), `dir` (not in the direction) or `sec` (another card's action). The winner is green, and marked `(memory)` when memory chose it. Without the define it isn't built, and the scorer keeps no scores. With it on, all 151 tests still pass under the scorer.
* **Tests**:
  * The given command passes under the rule chain. The same command with `--dart-define=TV_FOCUS_SCORER=scored` passes under the scorer, where `walkPath` drops each `KnownFailure`. CI runs both.
  * Eight new tests in a `scorer and column memory (M13.4)` group in `tv_paths_test.dart`. One checks that the rail keeps no memory, so Left from the grid lands level with the card after focus left the rail from the avatar (it fails without that change). The others are: switching the flag while the app runs; memory kept while moving along the tabs; memory skipped once its card is scrolled out of view; Left back to the category after moving down the page beside it; Up back to the tab in a tab bar that isn't a list; the overlay's data and painter; and a list nested in the focused list, entered in order rather than passed over like a floating button (it fails without that check). No existing test line changed. The harness's `walkPath` changed so it can drop known failures.
* **Mutants**, under the scorer, one at a time, each run against all the TV tests. All 15 fail at least one test: the focused node unclipped; ownership by whole rects; no memory; no floating controls; no level rule; every `⋮` counted as the card's own; no tab bar or rail groups; every group costing; Up not by scroll order; the Left and Right overlap weight at 100; no cost for leaving; no bug 10 reveal; no reading-order tie; no own-button fallback; no moves between a card's buttons.
* **Three Older Tests Shaped the Weights**: none had to change.
  * The account dialog needed the nearest row to beat a far node that overlaps, so the overlap weight on Up and Down is 100.
  * A reply card's header isn't a button, so Right from a card looks only at its buttons, as in the rule chain.
  * A floating sort header in the comments needed scroll order on Up and the level-first weight on Left and Right.
* **Decided While Building, to Check With the User**:
  * **The home grid's `⋮` stays out of reach.** `VideoCardV`'s `⋮` hangs past the card's corner, and M13.3's home path records Right from the last column as staying put, so only a `⋮` wholly over its card counts as the card's own. The related list's `VideoCardH` `⋮` is reached (bug 3).
  * **With no memory, Up from the user page's first row lands on its first tab (`主页`).** It doesn't land on the one that's showing. The path allows either the tab focus came from or the showing one, and with memory it gets the one focus came from.
* **Speed**, measured locally in the widget tests (JIT, on the development Mac), so these are relative only. Each decision was run 20 times in place over every path and older test, with both scorers.
  * The scoring step itself takes 11–17 µs at p50 and 40–54 µs at p90, against 3–9 µs and 15–32 µs for the rule chain.
  * All of `decide` takes 202–463 µs at p50 and 737–857 µs at p90 under either scorer, by test file. The two scorers differ less than runs of the same one.
  * So the scorer adds a few percent to `decide`. Nearly all of `decide` is the walk over the scope's nodes before either scorer runs, which M13.4 didn't change. M13.4 isn't the speed fix the budget asks for: the comments run's `decide` p90 of 7.65 ms on `<physical-tv>` would need that walk made cheaper.
* **Limits**: the weights were tuned on the recorded scenes and the older tests, which copy the pages but aren't the pages. M13.5's device pass is where a page that differs would show.
* **Timing on `<vm-tv>`**: the user's go-ahead came after the commits above. Two `-Pdev` release builds of this branch with `tool/tv_m13/logging.patch`, the same source with and without `--dart-define=TV_FOCUS_SCORER=scored`, installed in turn.
  * Home ran in B-A-A-B order twice, eight runs of 120 s with M13.0's keys. Settings (音视频设置, the right pane) ran B-A-A-B, four runs of 90 s. Each home run started from a fresh launch with the ring on the first card, and each settings run on `CDN 设置`, each checked by screenshot. `decide` in ms:

| Run | Scorer | Steps | Mean | p50 | p90 | p99 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Home | Rule chain | 657 | 1.096 | 1.14 | 1.49 | 1.78 |
| Home | Scorer | 650 | 1.005 | 1.01 | 1.46 | 2.23 |
| Settings | Rule chain | 338 | 0.815 | 0.80 | 1.09 | 1.41 |
| Settings | Scorer | 337 | 0.874 | 0.87 | 1.12 | 1.55 |

  * Run means on home: rule chain 1.138, 0.957, 1.128, 1.165; scorer 1.099, 0.977, 0.955, 0.988 (permutation test, p = 0.14). In settings: rule chain 0.823, 0.808; scorer 0.884, 0.864 (p = 0.33, the smallest possible with two runs each). Neither difference is clear of the noise. M13.2 measured home at p90 1.27–1.28 ms in its session, so the session moves the numbers about as much as the build does. `engine` per frame is 12–26 µs in every run.
  * Both are under the 1.75 ms stand-in for the budget's 6 ms on `<physical-tv>`. Comments and the video page weren't timed, because they need a video open. That's where the budget fails today, and M13.4 doesn't change the shared walk that dominates there.
  * A first scorer run (discarded) found the rail's memory problem above. After the fix the scorer moved on 162–164 of the run's keys, against 163–166 for the rule chain.
  * **On the device**: only arrow keys away from navigation. Select was pressed on the 我的 rail item, the gear and 音视频设置, each after a screenshot. No video was played and no setting changed. The old rules can't go Up from 我的's user card to the header buttons (the gear row), so they were reached from the top of the rail. That's a case like bug 6 that the scorer handles; it isn't in the inventory.
  * `PiliPlus TV dev` is left on a build of this branch without the probe, with the rule chain as default. The emulator was synced and stopped.
* **Timing and Walks on `<physical-tv>`**, at the user's request, on 32-bit `-Pdev` release builds of the same source as on `<vm-tv>`, with the probe. Thermal status was 0 throughout. The same orders, keys, starts and screenshot checks as on `<vm-tv>` were used. `decide` in ms:

| Run | Scorer | Steps | Mean | p50 | p90 | p99 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Home | Rule chain | 619 | 3.285 | 3.33 | 4.07 | 4.79 |
| Home | Scorer | 609 | 3.467 | 3.36 | 4.28 | 6.64 |
| Settings | Rule chain | 316 | 2.316 | 2.28 | 2.86 | 3.20 |
| Settings | Scorer | 316 | 2.458 | 2.44 | 2.95 | 3.52 |

  * **Home run means**: rule chain 3.294, 3.268, 3.289, 3.288; scorer 3.513, 3.427, 3.428, 3.499. Every scorer run is slower than every rule-chain run (permutation test, p = 0.03, the smallest possible with four runs each). So on the TV the scorer costs about 0.18 ms a decision, 5–6 %, which `<vm-tv>`'s noise hid. Settings shows the same direction (+6 % mean). `engine` per frame is 60–83 µs in every run.
  * **Against the budget**: `decide` p90 stays under 6 ms on both screens, and p99 under 16.7 ms. The rule chain's home p90 today is 4.07 ms, against 3.48 ms on the M13.0 bench day, so the TV runs slower today than then. Comments and the video page weren't timed: they need a video open, and the comments run is where `decide` misses the budget today.
  * **Where the extra time likely goes**: the scorer walks the focused node's and the winner's ancestors to the root to find their groups, and looks up group rects per candidate. That's a lead for M13.5, not measured.
  * **Walks** on the scorer build, with a screenshot after every key (28 keys over two walks, from a fresh start on home):
    * Down ×3, Up, Right ×2, Left ×2, Up, Down, Right ×4, Down, Up, across rows partly under the tab bar. Every card the ring landed on was scrolled fully into view (bug 10), and Right or Left never landed on a tab (bug 8).
    * Right to card 0.1, Up to the tabs, then Down back to card 0.1 (bug 9). Up again, Right along the tabs to 分区, and Down still returned to card 0.1. Left ×2 to the rail landed on `search`, the rail item level with the first card, and Right returned to card 0.0. Up from card 0.1 landed on `直播`, the first tab over the card, not the one straight above it. M13.3's path allows any tab over the card.
  * **On the TV**: arrow keys only, apart from Select on the 我的 rail item, the gear and 音视频设置 (twice each), each after a screenshot. No video was played and no setting changed. The `m12` folder the run script made in the TV's temp folder was removed. `PiliPlus TV dev` is left on a build of this branch without the probe, with the rule chain as default, and stopped. The TV is on its home screen, and adb was disconnected.
* **Next**: `M13.5` (switch), on the user's go-ahead. The scorer's extra 0.18 ms on the TV is cut there, by the user's decision.

### [2026-11-05] Milestone M13 (Task `M13.5`): The Scorer Is the Default, the Old Rules Behind a Hidden Switch
* **Status**: ✅ Done. The scorer is the default, the rule chain stays behind a hidden switch, and the scorer's extra cost is cut. 159 TV tests pass under the scorer and again under the old rules, and the TV analyze step finds no issues. On `<vm-tv>` the scorer is level with the rule chain, and the device pass there passed. On `<physical-tv>` it's level in settings and on the home steps both rule sets make alike. The bench meets four of the six budget limits and misses `decide` on the comments list, as the rule chain does by more. By the user's decision M13.5 switches anyway, and `M13.5a` takes on the comments list.
* **Branch**: `claude/tv-m13-5-switch-3deaca`, on top of `main` after PR 19 (`M13.4`). It lands through its pull request, and landing it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_focus_scorer.dart` (the cost cuts, the showing tab, comments), `lib/tv/tv_navigation.dart` (the default, the remote sequence, the focused node's groups in `evaluateNode`'s walk, the fit check in the reveal), `lib/tv/tv_platform.dart` (the stored switch and its toast), `test/tv_paths_test.dart` and `test/tv_navigation_test.dart` (lines added only), `.github/workflows/tv-checks.yml`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. `tv_player_hud.dart` isn't touched.
* **The Switch**:
  * `TvFocusTraversalPolicy.scorer` starts from `resolveScorer`: a build's `--dart-define=TV_FOCUS_SCORER=rules` or `scored` if given; otherwise the setting `tvFocusScorer` (`rules` picks the old rules), which `TvPlatform.initialize` reads on a TV; otherwise the scorer.
  * **The hidden switch**: the remote sequence Up, Up, Down, Down, Left, Right, Left, Right, each press within 1.5 s of the last, flips the rules while the app runs, saves the setting and shows `已切换到旧的焦点规则` or `已切换到新的焦点规则`. Each press still moves focus as usual. The setting can also be set through 关于 → 导入/导出设置. The README says how, and asks anyone who needs the old rules to say why, because M13.6 removes them.
  * It's a setting and a sequence, not a build define alone, so a user of a release can switch back without a new build.
* **The Scorer's Cost**, cut with every pick unchanged. A throwaway probe (never committed) wrote each decision of every TV test to a file, the focused node and the winner by rect and label, with the decision repeated 9 or 15 times in place for its timing. The trace was the same before and after each change, under both scorers, in all three test files. Local times (JIT, on the development Mac) are relative only.
  * **Where it went** (p50 per decision, in µs, in `tv_paths_test.dart`): snapshot 3.7, roles 3.9, the focused node's groups 2.3, scoring 1.1, column memory 2.5. The roles step had the heavy tail: in `tv_navigation_test.dart` a focused button's search for its card took 3,354 of the step's 4,043 µs over the file, because it measured every focusable focus ancestor, and measuring one walks to the root.
  * **Not done as planned**: recording groups in `evaluateNode`'s walk for every node. It would add type checks to the walk over the scope's nodes for both scorers, which is most of `decide`, to save two walks of one node. Only the focused node's walk records them, and only under the scorer.
  * **The cuts**:
    * The focused node's groups come from its own walk in `evaluateNode` (`isFocusableRecordingGroups`), instead of a second walk to the root.
    * The winner's groups walk stops at the first group it shares with the focused node. Every group further out is around both, so the groups it enters are the same.
    * A focused button's card is looked for only among focus ancestors that can be a card or tile: one walk of the focused node's elements finds the outermost tile or card, and an ancestor above it, whose own widget isn't a card, is passed over without measuring it.
    * The cards a small action can lie over are listed once per decision instead of once per action, the group rects are looked up once per decision instead of once per candidate, and the per-decision map of scores is a flag on each candidate.
    * Bug 10's reveal checks whether the node fits in its own walk over the lists, instead of a separate walk first.
  * **After** (p50 / p90 per decision, µs; sum over each file):

| File | Scorer before | Scorer after | Rule chain |
| :--- | :--- | :--- | :--- |
| `tv_navigation_test.dart` | 12 / 52; 7,373 | 7 / 20; 2,926 | 3 / 31; 2,780 |
| `tv_paths_test.dart` | 18 / 42; 4,072 | 12 / 22; 2,251 | 8 / 22; 1,894 |
| `tv_player_hud_test.dart` | 12 / 44; 1,643 | 8 / 22; 993 | 4 / 14; 518 |

  * By part (`tv_paths_test.dart`, p50): the groups step went from 2.3 to 0.3 µs, memory from 2.5 to 1.1 and scoring from 1.1 to 0.5. The roles step lost its tail (3,354 µs over the navigation file to about 1,280 for the whole step).
  * Bug 10's reveal, which runs inside `decide` on every Left and Right under the scorer (7 of the 11 home keys), took 7 µs at p50 and 16 at p90 per step, against 1 µs with no reveal. The fit check was about 2 µs of that. Folding it into the reveal cut its total by 30 %. Skipping the reveal when it would do nothing isn't done: a pinned header scrolls even when wholly on screen, and telling those apart costs the render walk the reveal makes anyway.
  * **Mutants**, each run against all the TV tests: skipping every owner ancestor, the focused node's walk recording no lists, the fit check inverted, and the containers taken at their whole rect each fail. The winner's walk stopping at its first group passed every test at first: no test entered two nested lists at once. A new test covers it, and it fails now.
* **The Showing Tab** (the user's decision): with nothing to return to, focus coming into a tab bar from one of its own pages (a `TabBarView` with the same controller) lands on the tab that's showing, if that tab lies over the focused node. Otherwise it's the tab the score picked. So Up from the user page's first row reaches the showing tab instead of `主页`. Landing on the showing tab from any page would have changed M13.3's home path, where Up from card 0.0 lands on `直播`, the tab straight above it, so the user picked the narrower rule. Down from `编辑资料` into the tabs still lands on the nearest one.
* **Not changed** (the user's decision): the home grid's `VideoCardV` `⋮` stays out of reach, as M13.3's home path records.
* **Tests**: 7 new, 159 in all.
  * In a new `switch and the showing tab (M13.5)` group in `tv_paths_test.dart`: the starting rules from a define and a setting; the remote sequence, counted only whole and in time; the sequence flipping the rules while the app runs, and back; Up from a tab's first row landing on the showing tab; and two nested lists entered at once returning to the outer one's memory.
  * In `tv_navigation_test.dart`: the setting read from a Hive box, and left unset by the TV defaults.
  * No existing test line changed. CI runs the TV tests under the scorer, then again with `--dart-define=TV_FOCUS_SCORER=rules`, where `walkPath` keeps the 13 known failures.
* **Timing on `<vm-tv>`**: two `-Pdev` release builds of this branch with `tool/tv_m13/logging.patch`, the same source with and without `--dart-define=TV_FOCUS_SCORER=rules`, installed in turn. Home ran in B-A-A-B order twice (scorer first), eight runs of 120 s with M13.0's keys, each from a fresh launch with the ring on the first card. Settings (音视频设置, the right pane) ran B-A-A-B, four runs of 90 s, each started on `CDN 设置`. Every start was checked by screenshot. `decide` in ms:

| Run | Rules | Steps | Mean | p50 | p90 | p99 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Home | Rule chain | 659 | 1.012 | 0.99 | 1.49 | 2.01 |
| Home | Scorer | 652 | 0.962 | 0.95 | 1.46 | 2.11 |
| Settings | Rule chain | 339 | 0.811 | 0.76 | 1.20 | 1.87 |
| Settings | Scorer | 338 | 0.820 | 0.78 | 1.21 | 1.72 |

  * Run means on home: rule chain 1.077, 1.030, 0.916, 1.029; scorer 0.964, 0.945, 1.012, 0.928 (permutation test, p = 0.26). In settings: rule chain 0.831, 0.790; scorer 0.831, 0.810 (p = 0.67). `engine` per frame is 17–33 µs in every run. Both are under the 1.75 ms stand-in, and the difference is inside the noise, as in M13.4. Only `<physical-tv>` showed M13.4's cost, so it decides.
* **Device Pass on `<vm-tv>`**, on a clean `-Pdev` release build of this branch (the scorer, no probe), with a screenshot after every key:
  * **Home**: Down ×3, Up, Right ×2 and Left ×2 across rows partly under the tab bar landed on whole cards and never on a tab (bugs 8 and 10). From a fresh start the ring is on the avatar, and Right lands on `直播`, the tab level with it. After a start through `直播`, Up from card 0.1 returned to `直播` (memory), Right ×2 along the tabs reached `热门`, and Down returned to card 0.1 (bug 9). Left ×2 reached the rail's `search`, the item level with the card, Right returned to card 0.0, and Up returned to `热门`. From a start through the rail, with no tab remembered, Up from card 0.1 landed on `推荐`, the showing tab, which lies over that card.
  * **我的**, with all four `我的页卡片` sections on (a setting put back afterwards): Down walked every section. With `观看记录` scrolled five cards sideways, Down returned to the `稍后再看` card focus had left that row from, Left reached the rail, and Up stepped `我的`, `动态`, `首页`, search, the bell one at a time (bug 7). Right from the avatar returned to the page's last card. Up walked the page back to the user card and on to the header buttons, which the old rules couldn't do in M13.4.
  * **The user page** (Select on the user card): Down reached `编辑资料`, then the tab `收藏` and the content; Up came back through the tabs to `编辑资料`, the stats and search (bug 6).
  * **Settings**: the `我的页卡片` dialog, a slider (`查看大图质量`) and a popup (`主题模式`) each took focus when opened, and Back or `确定` returned it to the tile. Nothing was changed apart from the section setting, which is back to `我的收藏` alone.
  * **稍后再看**: Up from a `×` in the right column stayed in that column (bug 4), Down past the last card reached `播放全部`, and Up returned to the card it came from (bug 2). Back returned focus to the shortcut. No Select inside the list, and it still holds 37 videos.
  * **The switch**: the sequence on a settings page showed `已切换到旧的焦点规则`. After a restart the old rules were on (Right from the avatar went to the header row, as the rule chain does), so the setting was kept. The sequence again showed `已切换到新的焦点规则`, and after a restart Right from the avatar went to the user card again.
  * Not walked: the video page and comments (bug 3), which need a video open.
  * **On the device**: arrow keys, Select only on the 我的 rail item, the gear, 外观设置 and 音视频设置, the user card, the `稍后再看` shortcut and the dialog rows named above, each after a screenshot. No video was played. `PiliPlus TV dev` is left on the clean build of this branch, with the scorer on, and the emulator was synced and stopped.
* **Timing on `<physical-tv>`**, on 32-bit builds of the same source as on `<vm-tv>`, with the same orders, keys, starts and screenshot checks. Thermal status was 0 throughout. `decide` in ms:

| Run | Rules | Steps | Mean | p50 | p90 | p99 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Home | Rule chain | 618 | 3.271 | 3.32 | 4.03 | 4.68 |
| Home | Scorer | 608 | 3.361 | 3.27 | 4.13 | 6.07 |
| Settings | Rule chain | 318 | 2.416 | 2.36 | 2.90 | 3.64 |
| Settings | Scorer | 317 | 2.389 | 2.36 | 2.85 | 3.27 |

  * **Settings**, where both rule sets make the same moves (317 and 318 steps): run means 2.379, 2.452 for the rule chain and 2.368, 2.411 for the scorer (p = 0.67). M13.4 measured the scorer 6 % slower there; now it's 1 % faster, inside the noise.
  * **Home**: run means 3.279, 3.273, 3.254, 3.277 for the rule chain and 3.335, 3.372, 3.323, 3.415 for the scorer (p = 0.03), so +0.09 ms, half of M13.4's +0.18 ms. But the two don't make the same moves on home, so the means aren't like for like. On the keys both move alike, the scorer is level: Right 3.501 ms over 228 steps against 3.530 over 234, and Up 3.088 over 152 against 3.105 over 152. The rest differs: under the scorer, Down scrolls the grid under a ring that stays put 133 times (`moved=0 handled=1`, not timed), against 4 under the rule chain, and Left moves 209 times against 84, because the scorer's Left reaches the rail where the rule chain stops (220 presses with nothing to the left). Plain and scrolling steps are both a little slower, so it isn't the scroll inside `decide` either. Bug 10's reveal still runs on every Left and Right; locally it's about as long as the scoring step.
  * **p99 on home**: 6.07 ms under the scorer against 4.68, a tail from a few steps, still well under one frame.
* **Walks on `<physical-tv>`**, on the scorer build, with a screenshot after every key, from a fresh start on home: Down ×3, Up, Right ×2, Left ×2, Up ×2, Right, Down, Left ×2, Right. Every card the ring landed on was whole, with the grid scrolled to show it (bug 10), and no Left or Right landed on a tab (bug 8). Up ×2 walked back to card 0.0, Left ×2 from the second column reached the rail item level with the card, and Right returned to the card. The showing tab and the other pages were walked on `<vm-tv>` only.
* **The Bench on `<physical-tv>`** (the six M13.0 runs, on both builds the same day): written up in `M13_BASELINE.md`. Under the scorer:
  * Holds: `decide` p90 on home (4.13), settings (2.85) and the paused detail page (5.53); `decide` p99 everywhere but playing comments; `engine` (0.07–0.09); `work` p90 on settings, paused detail and paused comments (8.4, 14.1, 15.0, the last of which failed in M13.0 at 17.8); `total` p90 on plain steps (30.3, 34.8); and `total` p90 on scrolling comments at 53.4, under the 55 ms limit that M13.0 missed at 70.3.
  * Misses: `decide` p90 on paused comments, 6.58 ms against 6 (rule chain 6.72, M13.0 7.65), and `decide` p99 on playing comments, 18.22 ms against 16.7 (rule chain 19.04, M13.0 20.59). Both are in the walk over the scope's nodes, which both rule sets share.
  * **Decision** (the user, 2026-11-05): switch anyway, and add `M13.5a` to make that walk cheaper on the comments list, with its own bench, before M13 is done.
  * **How it ran**: `无痕模式` on (for this session only) before the video, `默认画质` read as `1080P 60帧` and not changed, `BV1kMxM6FECM` opened by link. It resumed near its end, so Left in fullscreen seeked back to about 28 minutes. Escape left fullscreen for the split view. Per build: the related list while playing, comments while playing, Select on `播/暂` to pause (checked with two identical screenshots 4 s apart), comments paused, the related list paused, 120 s each with M13.0's keys. The rule-chain build needed 无痕模式 again after it was installed, and it was checked by the avatar's badge.
  * **Seen on the way**: under the rule chain, Down from the `评论` tab lands on the `最热` sort button, and Up from the share button goes straight to `返回` on the player bar; under the scorer Down lands on the first comment and Up goes to the tab. Neither was timed.
* **On the TV**: arrow keys, Escape on the player, and Select only on the 我的 rail item, the gear, 音视频设置, 无痕模式, the two side tabs and `播/暂`, each after a screenshot. About 16 minutes of video played in all, in `无痕模式`, at 1080P60. No setting changed. Afterwards the clean build of this branch (the scorer, no probe) was installed, which closed the video and ended `无痕模式` (the avatar's badge was gone after a fresh start). The `m12` folder in the TV's temp folder was removed, `PiliPlus TV dev` was stopped, the TV is on its home screen, and adb was disconnected.
* **Next**: `M13.5a` (the shared walk on the comments list), then `M13.6` one release after this lands, unless the hidden switch was needed.

### [2026-11-05] Milestone M13 (Task `M13.5a`): A First Attempt at the Shared Walk, Measured Slower and Reverted
* **Status**: ✅ Done, closed after one attempt by the user's decision (2026-11-05). The attempt kept every pick but made `decide` on the comments list about 20 % slower on `<physical-tv>`, so it was reverted, and nothing of it is on `main`. The two comments limits still miss, so that part of M13's "done when" stays open.
* **Branch**: the attempt and its revert were made on top of PR 20 (`M13.5`) and never pushed. Only this entry and the status lines reach `main`, as a docs-only push, which builds no release.
* **Where the time goes**, from a throwaway probe in the widget tests (JIT, on the development Mac, relative only): the walk over the scope's nodes before either rule set runs is 95 % of `decide`, and `evaluateNode` is about 80 %. Of `evaluateNode`, about 15 % is measuring rects (`localToGlobal`). The rest is the walk itself: each candidate walks its elements to the root with about 20 type checks per element, and candidates in one list share nearly all of that walk.
* **What was tried** (one commit, with a debug `assert` that each new answer equals Flutter's own on every call in the widget tests):
  * An ancestor's render object taken from the one carried up the walk, instead of walking down from each ancestor (`Element.renderObject`).
  * Each render object's transform to the root built once per pass from its parent's, in the same order as `getTransformTo(null)`, so rects are equal to the bit.
  * Whether a render object is hidden off screen (offstage, kept alive, a page not showing) kept per render object for the pass.
  * Every decision of the TV tests picked the same node under both rule sets, all 160 tests passed, and the analyze step found no issues. A new test with two buttons on a kept-alive page failed on a broken memo and passed on the old code.
  * The local probe already showed no gain: `decide` summed over the navigation tests went from 99.2 to 102.6 ms. It was taken to the device anyway, since the TV's costs differ.
* **On `<physical-tv>`** (the user's go-ahead): A = PR 20's head, B = the attempt, 32-bit `-Pdev` release builds with the probe, run A, B, B, A. Comments only (the two limits that miss), 120 s per run with M13.0's keys, `BV1kMxM6FECM` from 27:15 in `无痕模式` at `1080P 60帧`, paused runs checked with two identical screenshots. Thermal status was 0 throughout. `decide` in ms:

| Run | Build | Steps | Mean | p50 | p90 | p99 | Run means |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Comments paused | A (PR 20) | 421 | 5.952 | 5.93 | 6.49 | 7.13 | 5.999, 5.906 |
| Comments paused | B (attempt) | 419 | 7.059 | 6.97 | 7.67 | 8.86 | 6.997, 7.122 |
| Comments playing | A (PR 20) | 375 | 9.774 | 9.25 | 13.40 | 18.03 | 9.583, 9.965 |
| Comments playing | B (attempt) | 374 | 11.826 | 11.38 | 15.54 | 21.53 | 11.603, 12.052 |

  * Every B run was slower than every A run: +1.11 ms paused (+19 %) and +2.05 ms playing (+21 %). The A runs after B matched the ones before, so it isn't the TV drifting.
  * **Why**, most likely: on the TV's 32-bit CPU, a hash lookup and insert per render object, and a 16-double matrix copy for each, cost more than the cheap walks and type checks they replaced. The candidates share most of their ancestors, but the first candidate of each pass still paid for every render object up to the root, and the cache lasts only one pass.
  * **Today's A** (PR 20) misses the same two limits as M13.5's bench: `decide` p90 6.49 ms paused (limit 6) and p99 18.03 ms playing (limit 16.7).
* **What's left**, both bigger than this attempt: fewer element visits, not cheaper ones.
  * **Nearest first**: under the scorer, evaluate candidates in order of their raw distance along the move, and stop once the nearest one left can't beat the best score. It has to keep floating controls, column memory and the showing tab exact, and the rule chain would keep the full walk until M13.6.
  * **Summaries per list**: walk above each list once per pass and combine the result with each candidate's walk below it. That's a rewrite of `evaluateNode`'s state machine, the most central code in the engine.
* **On the TV**: arrow keys, Escape on the player, and Select only on the 我的 rail item, 无痕模式, the `评论` tab and `播/暂`, each after a screenshot. About 9 minutes of video played in all, in `无痕模式` at 1080P60. No setting changed. The TV had gone to sleep before the first run and was woken with `KEYCODE_WAKEUP`. Afterwards the clean `M13.5` build (PR 20) was installed, which ended `无痕模式` (checked by the avatar's badge). The `m12` folder was removed, `PiliPlus TV dev` was stopped, the TV is on its home screen, and adb was disconnected.
* **Next**: `M13.6` (remove the old rules), one release after `M13.5`, unless the hidden switch was needed.

### [2026-11-05] Milestone M13 (Task `M13.6`): The Old Rule Chain and Its Hidden Switch, Removed
* **Status**: ✅ Done. The scorer is the only way a D-pad target is picked. The old rule chain, the hidden switch and CI's run under the old rules are gone. Every decision of the remaining TV tests picks the same node as on `main` before, 153 TV tests pass, and the TV analyze step finds no issues.
* **When** (the user's decision): right after `M13.5` shipped as `v2.2.0.2-fork.5950`, the one release that carries the switch. Nobody needed it, so the next release ships the scorer alone.
* **Branch**: `claude/tv-m13-6-remove-rules`, on top of `main` after `M13.5a`'s docs. It lands through its pull request, and landing it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_navigation.dart` (about 740 lines out), `lib/tv/tv_focus_scorer.dart` (the `TvFocusScorer` enum; comments), `lib/tv/tv_platform.dart` (the stored switch and its toast), `test/tv_path_harness.dart`, `test/tv_paths_test.dart`, `test/tv_player_hud_test.dart`, `test/tv_navigation_test.dart`, `.github/workflows/tv-checks.yml`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. `tv_player_hud.dart` isn't touched.
* **Removed**:
  * **The rule chain**: `_findVerticalCandidate`, `_pickFromClosestRow` (with `preferLeadingOnRow` and `adjacentColumnSpans`), `_findHorizontalCandidate` (with `embeddedCardActionFallback`), `_filterOutEmbeddedSecondaryActions`, and the dispatch to them in `inDirection`. `inDirection` now always hands its candidates to `_findScoredCandidate`.
  * **`enclosingWrap`**: only the old horizontal rule read it, so `evaluateNode` no longer checks each ancestor for a `Wrap`.
  * **The switch**: `TvFocusScorer`, `TvFocusTraversalPolicy.scorer` and `resolveScorer`, the remote sequence (`TvSwitchSequence`) and its toast, the `TV_FOCUS_SCORER` define, and `TvPlatform`'s reader and writer for the `tvFocusScorer` setting. A value left in a user's settings is no longer read; it does nothing. Bug 10's second reveal and the focused node's group recording, which ran only under the scorer, now run always.
  * **CI**: the second test run, with `--dart-define=TV_FOCUS_SCORER=rules`.
* **Kept**, because recovery and first focus use them too: `_isEmbeddedSecondaryOf`, `_isPrimaryContainer`, `_isEmbeddedSecondaryOfFocusableAncestor`, `_preferPrimaryInitialCandidates`, `isVisibleInEnclosingScrollables` and the visibility helpers. The scorer's debug overlay (`TV_FOCUS_SCORES`) stays.
* **Proof**: the throwaway probe from M13.5 wrote every decision of the TV tests, the focused node and the winner by rect and label, on `main` and on the branch. All 565 decisions of the remaining tests are the same, in the same order. The 20 missing from the branch are the removed tests' moves: 4 from the flag test and 16 from the remote sequence's.
* **Tests** (the user agreed to change existing test lines for this task):
  * **Removed** (6): the flag picking the rules while the app runs; the starting rules from a define and a setting; the remote sequence counting only whole and in time; the sequence flipping the rules while the app runs; and, in `tv_navigation_test.dart`, the setting read from a Hive box and left unset by the TV defaults.
  * **Known failures**: the 13 recorded paths that the old rules got wrong lose their `KnownFailure` markers and are titled `[bug N]` instead of `[known failure: bug N]`. They pass as before. The harness's `walkPath` drops its `known:` parameter and the `KnownFailure` class.
  * **Kept as they were**: every other test, including the M13.4 and M13.5 scorer tests, minus the lines that pinned the scorer in their groups' setup. The M13.5 group is renamed `the showing tab and nested lists (M13.5)`.
* **Tools**: `tool/tv_m13/logging.patch` still applies, with its hunks at new line offsets.
* **Not done on a device**: the change only deletes code that no build ran by default since M13.5, and every remaining decision is unchanged in the widget tests, so no device run was made.
* **M13 as a whole**: with this, all its tasks are done. One part of its "done when" stays open by the user's decision: `decide` on the comments list is over the budget on `<physical-tv>` (`M13.5a`, closed after one attempt).

### [2026-11-07] Milestone M13: Closed; M14 Prepared
* **Status**: ✅ M13 is done, by the user's decision. `M14.1` is next.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M13 status), `docs/tv/PROGRESS.md`.
* **Landed**: PR 21 (`M13.6`) merged on 2026-11-06 and shipped in `v2.2.0.2-fork.5962`. The run passed its TV checks. Its sync merged upstream, so the release also carries upstream's new commits.
* **Closed with one part of the bar open**: the recorded paths pass and the inventoried lost-ring cases are fixed, but `decide` on the comments list is still over the budget on `<physical-tv>` (`M13.5a`).
* **For `M14.1`** (raised by the user, not yet agreed): let the user choose which buttons sit in the HUD's top-right and bottom-right groups, from the functions in upstream's `⋮` sheet (`showSettingSheet`) and the bar buttons, with a `⋮` button that always stays and holds the rest. To be settled in the button-list discussion before any code.
* **Next** (owner: user): the `M14.1` button-list discussion, including the editable groups.

### [2026-11-07] Milestone M14 (Task `M14.1`): Approach 1, Layout and Defaults Agreed
* **Status**: 🔄 In progress. The approach, the layout and both groups' defaults are agreed. The `⋮` menu's groups and two smaller points wait for the user. No code yet.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M14 rewritten, Phase 5 roadmap), `docs/tv/PROGRESS.md`.
* **Decision** (the user): approach 1, of two compared in this session.
  * **1**: change the TV pill HUD in place, with editable groups and a menu of every option.
  * **2**: M14 as planned (upstream's icon-only layout with focus labels) plus editable groups.
  * Both cost the same at run time, since a D-pad step's cost depends on how many buttons show. 2 adds looks, not features, at about twice the layout work: a rebuild of the HUD's layout, nearly all of the 87 text finders in `test/tv_player_hud_test.dart`, and a new recorded path. 1 keeps a label on every button and the key routing tested since M7; its cost is space, handled by a cap per group.
* **Agreed layout**: top left `退出全屏` and the title; top right (editable) 弹幕开关, 弹幕设置, 高能进度条, then `⋮`; a time bar with a play/pause status icon, where Select plays and pauses and Left and Right seek; bottom (editable) (上集, 下集, 选集), 画质, 字幕, 倍速, 画面, with the episode entry becoming `下个视频` (the first related video) when the video isn't in a list. The `⋮` menu groups its options by importance to a TV player and holds `编辑按钮`. Full details in `PLAN.md`.
* **From the user's review of today's HUD**:
  * The TV's 弹幕设置 dialog has five of upstream's options. Upstream's panel (`HeaderMixin.showSetDanmaku`) replaces it, which also removes the `(遥控器方向键选择)` title. Its sliders already work with the D-pad.
  * The two orange seek icons are the `⏩` / `⏪` emoji in the seek preview, drawn by Android's emoji font. They're replaced with white Material icons.
  * The time bar's `◀ ▶ 快退/快进` hint is removed.
* **Found in the code**: 高能进度条 reads `VideoDetailController.dmTrend`, which loads only with upstream's `showDmChart` setting on (default off), so the TV defaults turn it on. `下个视频` is `UgcIntroController.playRelated()`. Both are public, so neither needs an upstream edit.
* **Next** (owner: user): agree the `⋮` menu's groups and entries, the caps (4 top right, 8 bottom), and where the clock and the viewer count go. `M14.2` starts after that.

### [2026-11-07] Milestone M14 (Task `M14.1`): Second Round of Answers
* **Status**: 🔄 In progress. The `⋮` menu's groups, the label for focused icon-only buttons, and the editor's layout wait for the user. No code yet.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M14), `docs/tv/PROGRESS.md`.
* **Answers** (the user):
  * **Keys with the HUD hidden**: Select plays and pauses, Left and Right seek, and holding Select gives 3x speed, as today. The time bar adds these keys while the HUD shows; they aren't limited to it.
  * **Top left**: the title only, with the viewer count below it. No `退出全屏` button, since Back already does it.
  * **Top right**: icon only, at most 4, then the `⋮` button. No clock.
  * **Bottom**: no limit, scrolling as today, with a `显示按钮文字` option set in the editor.
  * **Split screen**: the Quick Strip becomes two icon-only buttons, 全屏 and 播放/暂停. `播控` and `返回` go; the menu key still opens the full HUD there.
  * **No remote key for danmaku.**
  * **The editor's layout and UI** need their own discussion.
* **Follow-on changes**: the caps of 4 and 8 become 4 top right and none at the bottom; `全屏播放` leaves the `⋮` menu, since the Quick Strip has 全屏.
* **Next** (owner: user): the `⋮` menu's groups, the focused-button label, then the editor's layout.

### [2026-11-07] Milestone M14 (Task `M14.1`): Done
* **Status**: ✅ Done. The button list is agreed. `M14.2` is next.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M14, Phase 5 roadmap), `docs/tv/PROGRESS.md`.
* **Answers** (the user):
  * **The `⋮` menu**: the five groups as proposed (播放, 弹幕, 互动, 画面与声音, 其他).
  * **Icon-only buttons**: the focused one shows its name in a small label under it, drawn over the HUD so the row doesn't re-lay out.
* **Still open**: the editor's layout and UI, a discussion of its own before `M14.3`. `M14.2` doesn't need it, since it builds the actions and panels.
* **Next**: `M14.2` on its own branch, which lands by pull request and publishes a release.

### [2026-11-07] Milestone M14 (Task `M14.2`): Actions & Upstream's Panels
* **Status**: ✅ Done on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[NEW] lib/tv/tv_hud_actions.dart`, `[MODIFY] lib/tv/tv_player_hud.dart`, `lib/tv/tv_platform.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (code in `1c9cf8f12`).
* **The action table** (`tv_hud_actions.dart`, a `part` of the HUD library so it reuses the HUD's pills and option lists):
  * `TvHudActionId` holds every entry of the agreed `⋮` menu in menu order, with its group (`TvHudMenuGroup`) and whether it's pinnable. The names are the ids `M14.3` will save, so they don't change.
  * `resolveAction(id)` returns the buttons an entry stands for now: none when it isn't available (so it's hidden), one for most entries, three for the episode entry in a list. Each button has a key, `TvHudAction.keyOf(buttonId)`, for tests.
  * Upstream's panels: 弹幕设置 is `HeaderMixin.showSetDanmaku`, mixed into the HUD's state; 画质, 音质, 解码格式, 弹幕列表, 完整设置 and 字幕设置 are `HeaderControlState`'s, through `headerCtrKey`. They hide while the header isn't mounted, for offline files where upstream does, and in picture-in-picture. While a panel is open the HUD is hidden; when the panel's route is popped, focus goes back to the player as after the TV's own lists.
  * TV lists over public APIs: 字幕 (the tracks, then upstream's 字幕设置), 翻译 (`setLanguage`, which reloads the streams; shown when the video offers other languages), 倍速, 画面比例, 播放顺序 and 超分辨率 (animation only). Live quality keeps the TV list.
  * 分段信息 opens upstream's chapter panel (`ViewPointsPage`) as upstream's player does in fullscreen: Select on a chapter jumps to it, and its switch shows or hides the marks on the bar. Shown under upstream's condition (its `showViewPoints` setting on and the video has chapters).
  * The episode entry: 上集 / 下集 / 选集 in a list, `下个视频` (`UgcIntroController.playRelated()`) outside one, nothing for a PGC without a list, an offline file or a live room.
  * 高能进度条 shows once the trend data has loaded and switches `showDmTrendChart`; `SettingBoxKey.showDmChart: true` joins the TV defaults so the data loads. Drawing the chart is `M14.3`.
  * 播放器音量, 定时关闭 and 播放信息 open upstream's dialogs; 重载视频 reloads the video, or refreshes a live room.
  * 编辑按钮 is in the table but never available until `M14.3` builds the editor.
* **The HUD now**: the bottom row is still the old one (play/pause, 全屏播放, then the actions), drawn from the table with 字幕 added, until `M14.3` rebuilds the layout. The TV's own danmaku dialog and its `(遥控器方向键选择)` title are gone, and so is its video-quality list. Actions with no button yet (高能进度条, 弹幕列表, 音质 and the rest) are reachable once `M14.3` adds the `⋮` menu.
* **Verification**:
  * TV analyze clean (the CI file list); `test/tv_navigation_test.dart`, `test/tv_player_hud_test.dart` and `test/tv_paths_test.dart`: 183 tests pass, SDK patches applied.
  * 32 new tests in `test/tv_player_hud_test.dart`: one per action (when it's available and what it does), the table's order, the new TV default, and two D-pad tests in the recorded-path scene: 弹幕设置 opens upstream's real panel with focus on its first slider, Down stays inside it, and Back returns focus to the Quick Strip; 画质 does the same through a recorded stand-in for `showSetVideoQa` that opens the same kind of route. The 画质 and old danmaku-dialog tests are replaced; the finders this task touched use keys.
  * No device run: none was needed for the done bar, and `M14.4` has the device pass.
* **Added during the task** (the user): upstream's AI 翻译 and 分段信息 buttons, in the 播放 group as 翻译 and 分段信息. They aren't in the HUD's bottom row; they're reachable once `M14.3` adds the `⋮` menu.
* **Next**: the editor's layout (owner: user), then `M14.3`.

### [2026-11-07] Fix: the D-pad couldn't reach the soft keyboard on `<physical-tv>`
* **Status**: ✅ Fixed on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[MODIFY] android/app/src/main/kotlin/com/example/piliplus/TvBridge.kt`, `docs/tv/PROGRESS.md`.
* **Symptom** (reported by the user): with Gboard open over a text field (Search), the D-pad moved the app's focus behind the keyboard instead of moving between its keys; the first key took focus off the field and closed the keyboard. `<vm-tv>` worked.
* **Cause**: `<physical-tv>` sets `config_preventImeStartupUnlessTextEditor` to `true` (a vendor overlay; `false` on `<vm-tv>`). Android then refuses to start a keyboard session for a focused view that doesn't report itself as a text editor (`InputMethodManagerService.shouldPreventImeStartupLocked`: the start-input returns `NO_EDITOR` and the keyboard service is unbound), and Flutter's `FlutterView` doesn't override `onCheckIsTextEditor()`. The explicit show still draws Gboard, but the app's input-method client is never bound (`mBindSequence=-1`, `Ignoring onBind: cur seq=-1`), so Android can't hand the remote's keys to the keyboard first and they go to the app. Found with `dumpsys input_method` (the TV's start-input history had no entries from this app, only Gboard's `SESSION_CREATED_BY_IME`) and by reading the TV's `framework.jar` and `services.jar`.
* **Fix**: while the keyboard is open, `TvBridge.showSoftKeyboard` gives Android focus to a 1 x 1 proxy view that reports itself as a text editor and passes everything else to the Flutter view: the input connection, Flutter's own input-method calls (`checkInputConnectionProxy`) and any key the keyboard doesn't take. `hideSoftKeyboard` puts focus back on the Flutter view. Nothing changes in Dart.
* **Verification** (2026-11-07, `-Pdev` builds, Search field only, nothing submitted): on `<physical-tv>` the client binds through the proxy, Right and Down move inside Gboard, Select types into the Flutter field, Back closes the keyboard and the D-pad moves the app's focus again, and a second open works the same; on `<vm-tv>` the same, as before the fix. Dart is unchanged, so the TV checks cover the rest.

### [2026-11-07] Milestone M14 (Task `M14.3`): Layout, Editable Groups & Editor
* **Status**: ✅ Done on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[NEW] lib/tv/tv_hud_groups.dart`, `lib/tv/tv_hud_menu.dart`; `[MODIFY] lib/tv/tv_player_hud.dart`, `lib/tv/tv_hud_actions.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The editor's design** (proposed and agreed with the user before any editor code; recorded in PLAN.md, M14, Editor): a panel over the HUD with `[显示按钮文字] [恢复默认] [完成]` and the rows 右上角 n/4 (with the fixed `⋮`), 底部 and 未固定 (grouped as in the menu). Pick up and carry: Select picks a button up, Left and Right move it along its row, Up and Down move it to the end of the row above or below (into 未固定 unpins it; a full 右上角 refuses it with a toast), and Select or Back puts it down. Every change saves at once; Back or `完成` closes it; `恢复默认` asks `恢复默认按钮？` first, with focus on `取消`.
* **The layout** (`tv_player_hud.dart`):
  * Top bar: the title with `N人正在看` under it in a smaller font; the top-right group, icon-only, then `⋮`. No clock, and no `退出全屏` / `关闭面板` button.
  * The time bar is the HUD's first focus (the first bottom button in a live room). It has the play/pause status icon, the position, the bar and the duration. Select plays and pauses, holding it gives 3x and Left and Right seek, through the same handlers as with the HUD hidden; those keys are unchanged. The `◀ ▶ 快退/快进` hint and the play/pause and `全屏播放` pills are gone. The icon shows the action, as upstream's bar button does: pause while playing.
  * 高能进度条: upstream's `buildDmChart` over the bar, in its own `_TvDmChart` behind a `RepaintBoundary` and outside the bar's position `Obx`.
  * Seek preview: white Material `fast_forward_rounded` / `fast_rewind_rounded` in place of the emoji.
  * Quick Strip: icon-only 全屏 and 播放/暂停 (showing the current state), both with Hold-Select 3x as before. `播控` and `返回` are gone; the menu key opens the HUD.
  * Icon-only buttons (the top right, the Quick Strip, and the bottom row with `显示按钮文字` off) draw their name under them through an `OverlayPortal` while focused. Pills now keep their size when focused (the padding gives back the wider border's pixel), so neither the label nor the focus ring moves the row.
* **The groups** (`tv_hud_groups.dart`): `TvHudGroups` holds both lists and `显示按钮文字`, saved in the settings box under the TV-only keys `tvHudTopRight`, `tvHudBottom` and `tvHudShowLabels` and read each time the HUD opens. Ids that are unknown, not pinnable or already pinned are skipped, and the top right keeps its first 4. A missing list falls back to the agreed default; a saved empty list stays empty. The groups are an `Rx`, so a group's `Obx` always has something to listen to (a bottom row of 倍速 alone reads no other `Rx` and made GetX throw).
* **The `⋮` menu and the editor** (`tv_hud_menu.dart`): both open as dialog routes over the HUD, which stays visible behind them with its auto-hide paused. The menu is a panel on the right with every available entry under its group header, 翻译 and 分段信息 included; choosing an entry closes the menu and runs it, and focus returns to `⋮` once the dialog's route has finished closing (before that, the route below restores its own last focus). 编辑按钮 now opens the editor. The editor and its confirmation ask for their first focus explicitly, because the engine's first-focus pick skips buttons in a scroll view that hasn't laid out yet.
* **Verification**:
  * TV analyze is clean over the CI file list. `test/tv_navigation_test.dart`, `test/tv_player_hud_test.dart` and `test/tv_paths_test.dart`: 191 tests pass, with the SDK patches applied. `flutter pub get` was needed first, because upstream's sync bumped `nativeapi`.
  * The tests that relied on the old layout were moved to keys: the time bar, the Quick Strip, the seek preview and its icons, and the top bar (the R19 clock test became the top-bar layout test). New tests: the saved lists (unknown, unpinnable and repeated ids, the cap, empty lists, the defaults); both groups drawn from saved lists with `⋮` last; `显示按钮文字` off with the focus label and a row that doesn't move; the time bar's keys and the chart; the `⋮` menu (groups in order, 翻译 and 分段信息, auto-hide paused, focus back on `⋮`); the editor's carry moves, the top-right cap, Back while carrying and a restart; and `显示按钮文字` and `恢复默认` (取消 first) across a restart.
  * Recorded HUD paths, updated: the split view's Quick Strip; the default layout (menu key → time bar → bottom row → top right → `⋮` menu → Back → Back); and a custom layout (labels off, 点赞 and 收藏 pinned top right). The 弹幕设置 and 画质 D-pad tests now reach their buttons from the time bar.
  * The test settings box is in memory now: the HUD saves from inside widget tests, whose fake clock never lets a file write finish, and a stuck write stalled the next test's set-up.
  * No device run. `M14.4` has the device pass (`<vm-tv>` at both UI scales and text scale 1.6, and upstream's danmaku panel on `<physical-tv>`).
* **Next**: `M14.4`. Some of its tests were done here (saving, unknown ids, the cap, `显示按钮文字`, `恢复默认`, the keys with the HUD hidden, the default and custom recorded paths); the rest of the label-text finders and the device pass remain.

### [2026-11-07] Milestone M14 (Task `M14.3`): Changes After the First Device Try
* **Status**: ✅ Done on the `M14.3` branch. That pull request was merged (released in `v2.2.0.2-fork.5998`) before these commits were pushed, so they land by a pull request of their own. Merging it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_player_hud.dart`, `lib/tv/tv_hud_groups.dart`, `lib/tv/tv_hud_menu.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Device try**: a `-Pdev` build of the branch (`android-arm` and `android-arm64`) was installed over `PiliPlus TV dev` on `<physical-tv>` and `<vm-tv>`, and the user tried the HUD and the editor. On `<vm-tv>` the dev app was missing again after an emulator restart (as in M13.0b), and `install -r` brought it back. Afterwards the emulator was synced and stopped, and adb was disconnected from the TV.
* **The user's requests**, each built as asked:
  * **`按钮在时间条上方`**: a new editor option (key `tvHudButtonsAboveBar`, default off) that puts the bottom row above the time bar. The time bar stays the first focus. `恢复默认` turns it off. The editor's controls now wrap under its title, so four of them fit at text scale 1.6.
  * **The top right in rows**: up to 3 rows of 6 icon-only buttons, aligned right. `⋮` takes the first row's last place, so the group's cap went from 4 to 17. The episode entry stands for up to three buttons, so a full group can spill into a fourth row.
  * **The title**: up to 3 lines, with `…` only when 3 can't hold it.
* **Verification**: TV analyze clean over the CI file list; 194 TV tests pass. New or changed tests: the cap of 17 in the saved lists and in the editor (an 18th is refused); the rows (five buttons and `⋮` in the first, right edges aligned); `按钮在时间条上方` from the settings box and from the editor, with Up and Down between the buttons and the bar; a long title on exactly 3 lines with an ellipsis, and a short one on 1. No device run after these changes.

### [2026-11-07] Milestone M15: Task `M15.2` Added
* **Status**: ⏳ Planned. No code.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M15), `docs/tv/PROGRESS.md`.
* **The request** (the user): a SuperChat can't be closed with the remote. On a phone it's swiped away; on the TV it stays until it expires.
* **Found in upstream's code**:
  * SuperChats exist only in live rooms; normal videos don't have them.
  * In fullscreen with `全屏 SuperChat` on, the card is `LiveRoomController.fsSC`. It shows for up to 10 s, and its only close control is a touch `×`.
  * In split view, the chat and the SuperChat list are two pages of a `PageView`.
* **Next**: settled with the rest of the live HUD in `M15.1`, after M14.

### [2026-11-07] Fix: the TV defaults came back only after a cold start, following a settings reset
* **Status**: ✅ Fixed on the `M14.4` branch; lands with its pull request. Merging it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_platform.dart`, `test/tv_navigation_test.dart`, `docs/tv/PROGRESS.md` (`29aabcee6`).
* **Asked by the user**: whether upstream's 关于 → 重置所有设置 (`重置可导出的设置`, which keeps the login, and `重置所有数据`) loses the TV defaults, and whether a reset should restore the TV defaults or reset everything and then apply them again.
* **Found**: both options clear the `setting` box and don't restart the app. `TvPlatform` only seeds missing TV defaults at a cold start, so until then the running app read upstream's defaults: 8K for `defaultVideoQa` (the TV default is 1080P 60帧, because 4K freezes or panics `<physical-tv>`), `showDmChart` off, `autoUpdate` on, the system theme. Upstream's getters for `horizontalScreen` and `fullScreenMode` also write a phone or tablet value the first time they read a missing key, and the launch seed never overwrites a key that's set, so those two were lost for good.
* **Fix** (reset everything, then apply the TV defaults again at once): `TvPlatform.watchForResets` watches the setting box. Hive's `clear()` sends a delete event for every key, so as soon as a TV default is deleted, the missing TV defaults are filled in, before upstream's getters can write their own. Hive marks a key as present as soon as a write starts, so an import (`导入设置` clears the box, then writes its map) keeps its own values, and only the TV defaults it lacks come back. No upstream file changed.
* **Verification**: two new tests (a reset puts every TV default back, and deleting another key does nothing; an import keeps its values and gets only the missing TV defaults). TV analyze clean; all TV tests pass.

### [2026-11-07] TV: Back on the Home Tab Asks First; 重启应用 in 关于
* **Status**: ✅ Done on the `M14.4` branch; lands with its pull request. Merging it publishes a release.
* **Files Changed**: `[NEW] lib/tv/tv_app_exit.dart`; `[MODIFY] android/app/src/main/kotlin/com/example/piliplus/TvBridge.kt`, `lib/pages/main/view.dart` (one-line hook), `lib/pages/about/view.dart` (one-line hook), `test/tv_navigation_test.dart`, `docs/tv/PROGRESS.md` (`7ac31f326`).
* **The request** (the user): the TV app had no way to exit or restart. Upstream's Back on the home tab only shows the launcher (`AndroidHelper.back()`), the process keeps running, Android TV has no recents screen to close it from, and some settings say `重启生效`. The user chose: Back on the home tab opens `返回桌面` / `退出应用`, and `重启应用` goes into 设置 → 关于.
* **Built**:
  * `TvAppExit.handleHomeBack()`, called first in upstream's `_onBack` (`lib/pages/main/view.dart`). Off a TV it returns `false` and upstream's Back runs. On a TV it opens `退出 PiliPlus？` (`返回桌面时应用继续在后台运行`) with focus on `返回桌面`, so a stray Back does no harm; Back closes it, and a second Back while it's open doesn't stack another.
  * `TvAppExit.restartTile`, the last row of 关于 on a TV (`if (TvPlatform.isTv)` in `lib/pages/about/view.dart`). It asks `重启应用？` with focus on `取消`.
  * `TvBridge`: `goHome` (upstream's HOME intent), `exitApp` (`finishAndRemoveTask()`, then the process ends) and `restartApp` (the launch activity in a new task via `Intent.makeRestartActivityTask`, and the process ends at once, so Android starts it in a fresh process).
* **Verification**: four new tests (off a TV upstream's Back runs; the dialog with focus on `返回桌面`, no second dialog, `goHome`; Back closes it, `退出应用`, and the dialog closing if Android can't end the app; `重启应用` asks with focus on `取消`, then `restartApp`). On `<vm-tv>`: `返回桌面` shows the launcher with the same process alive, and opening the app resumes it; `退出应用` ends the process and leaves no task in recents; `重启应用` comes back on the home page in a new process, with 界面缩放 applied.

### [2026-11-07] Milestone M14 (Task `M14.4`): Tests and the `<vm-tv>` Pass
* **Status**: 🔄 In progress. The tests and the `<vm-tv>` pass are done; upstream's danmaku panel with the D-pad on `<physical-tv>` is left, so M14 stays open.
* **Files Changed**: `[MODIFY] lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (`8dcbc71eb`, `f2124e218`).
* **Tests** (`8dcbc71eb`): the TV option lists (倍速, 画面比例, 选集, 字幕, 翻译, 播放顺序, 超分辨率) got `TvPlayerHud.optionListKey` and `optionItemKey(i)`. The tests now find HUD buttons by `TvHudAction.keyOf` and option rows by index, check focus by key (the `_pill` / `_pillHasPrimaryFocus` label helpers are gone), and check label text only under the button's or row's key. The speed, fit and episode tests now also check the row that starts focused. 37 text finders stay on purpose: absence checks (`播控`, `退出全屏`, `⏩`), upstream's own panels (`智能云屏蔽`, the chapter list), the stand-in routes (`showSetVideoQa 0`), the test app's `GoToPlayer` button and upstream's toast. The rest of M14.4's test list was done in `M14.3`.
* **`<vm-tv>` pass** (1080p, headless, `-Pdev` arm64 build, `开启硬解` off for the run and back on afterwards). `PiliPlus TV dev` there was signed out (`点击登录`), so nothing reached an account and `无痕模式` wasn't needed.
  * At `界面缩放` 1.0 with font size 1.2 (the TV default) and 1.6, and at 0.8 with 1.6: the HUD opens on the time bar; Select pauses and the status icon follows; Down, Right and Up walk the bottom row, the time bar and the top right, with focus labels; `选集` opens on the current part and Back closes it; the `⋮` menu lists its groups and returns focus to `⋮`; upstream's 弹幕设置 opens from the top right with focus on its first slider, Down and Right stay inside it, and Back closes it; the editor carries 倍速 from 底部 to 右上角 (4/17), turns off `显示按钮文字` and turns on `按钮在时间条上方`, and the HUD redraws when it closes; `恢复默认` asks with focus on `取消`, then resets both groups and both options. Nothing in the HUD, the menu or the editor was clipped or unreachable at 1.6, and the editor's controls fit on one row.
  * After the app was reinstalled (a restart), the edited groups and both options were still there.
  * With the HUD hidden: Left shows the white `fast_rewind_rounded` preview and seeks back; Select plays and pauses. Hold-Select (3x) couldn't be checked: `adb` sends no key repeats, and a held `KEY_SELECT` from the emulator console registered as a short press. The tests cover it, as before.
  * **Found and fixed** (`f2124e218`): with `按钮在时间条上方` on and `显示按钮文字` off, the focus label was drawn under the button, over the time bar's position. It's now drawn above the button in that layout. New test: the label sits above the button and clear of the time bar.
  * **Noted, not M14**: at font size 1.6 the home page's video cards cut their title's second line (upstream's card layout).
  * The emulator stalled once after a reinstall: its graphics services ran at 100% and both the launcher and the app hit input ANRs (`Application does not have a focused window`). It was synced, stopped and started again, and the pass ran through after that. As in M13.0b, this looks like the emulator's software GPU, not the app.
  * Afterwards 界面缩放 is back at 1.00, the font size at 1.20, `开启硬解` on, the HUD at its default layout, the files the run put on the emulator are deleted, and the emulator is synced and stopped.
* **Verification**: TV analyze clean over the CI file list (plus `lib/pages/main/view.dart` and `lib/pages/about/view.dart`); 201 TV tests pass, SDK patches applied.
* **Next**: upstream's 弹幕设置 panel with the D-pad on `<physical-tv>` (the user's go-ahead and the TV's address needed); then M14 closes if its "Done when" holds.

### [2026-11-07] Milestone M14 (Task `M14.4`): Done; M14 Closed
* **Status**: ✅ Done. M14 is closed: its "Done when" holds (every agreed action works with the D-pad, pinned or from the menu; the menus open upstream's panels with focus inside; the groups and both editor options survive a restart; the keys with the HUD hidden and on the time bar; the Quick Strip as agreed). Lands with the `M14.4` pull request, and merging it publishes a release.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M14), `docs/tv/PROGRESS.md`.
* **`<physical-tv>` pass** (`-Pdev` `android-arm` build installed over `PiliPlus TV dev`, which is signed in; the user's go-ahead and the TV's address given in chat): `无痕模式` turned on (`仅本次`) before playing and off afterwards. In a video in fullscreen at 1080P+, the HUD opened on the time bar; Up reached the top right and `⋮` (focus label `更多`); the `⋮` menu opened on `画质`, and Down reached `弹幕设置` under `弹幕`. Upstream's 弹幕设置 opened with focus on its first slider (`智能云屏蔽`); Down moved through the `按类型屏蔽` chips and the sliders, with the panel scrolling to keep focus in view; Right and Left moved `显示区域` from 50% to 60% and back; Back closed the panel to the player. Back then left fullscreen to split view, with the two-button Quick Strip, and Back again left the page.
* **Afterwards**: no setting changed on the TV (the danmaku area is back at 50%), `无痕模式` is off, the TV is asleep (`mWakefulness=Asleep`), and adb is disconnected and stopped.
* **Next**: M15 (live HUD), once the user picks it up.

### [2026-11-08] TV: SponsorBlock Segments and Chapters on the Time Bar, 片段信息, and Select on 上次看到第XP
* **Status**: ✅ Done on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_player_hud.dart`, `lib/tv/tv_hud_actions.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md` (M14, `⋮` menu), `docs/tv/PROGRESS.md` (`f8a9a08f5`).
* **Asked by the user**: whether SponsorBlock segments show on the timeline, and how skipping works on the TV. Upstream's skip modes per category: 总是跳过 and 跳过一次 skip on their own; 手动跳过 shows a `跳过: 片头` card at the player's bottom left for about 4 s, which a tap or Enter answers; 仅显示 only marks the bar and lists the segment under 片段信息. The user kept the TV's existing behavior for 手动跳过: Select with the HUD hidden in fullscreen skips while the card shows (`onSkipSegment` before play and pause). They asked for two more things, built here:
* **Built**:
  * **The time bar draws the segments and the chapters**, with upstream's own bars and under upstream's conditions: SponsorBlock's segments (and Bilibili's own PGC 片头 / 片尾, which upstream's `跳过一次` default turns on) in their category colors, 2 px under the bar (`SegmentProgressBar`, when blocking is on and the video's segments loaded); the uploader's chapters (分段信息) as a strip with their titles just over the bar, with dividers across it (`ViewPointSegmentProgressBar`, while `showViewPoints` and the chapter switch are on). Each is its own widget behind a `RepaintBoundary`, like the 高能进度条 chart, so the bar's position updates don't repaint them. Before this, only upstream's thin bottom bar showed segments, and only while the HUD was hidden.
  * **片段信息 in the `⋮` menu** (`TvHudActionId.segments`), in the 播放 group after 分段信息, and pinnable. It opens upstream's `showSBDetail`, the list of every segment (仅显示 ones too) with its skip or jump button, under upstream's condition for its header button (blocking on and segments loaded); hidden offline and in picture-in-picture. Until now 片段信息 was only in upstream's header, which the TV doesn't show.
  * **Select opens `上次看到第XP，点击跳转`** with the HUD hidden. That card shares upstream's prompt list with the 手动跳过 card, but upstream opens it only by touch, and `onSkipSegment` leaves it alone. Select now answers the oldest prompt either way: a segment skips (upstream's `onSkipSegment`, unchanged), a part number plays that part (`onChangeEpisode`, toast `已跳至第XP`); with no prompt, Select plays and pauses as before.
* **Verification**:
  * TV analyze clean over the CI file list; 206 TV tests pass. New tests: 片段信息's availability (blocking off, no segments, offline, picture-in-picture) and that it opens upstream's list with the HUD hidden; its place in the `⋮` menu after 分段信息, opened with the D-pad; Select skipping a 手动跳过 prompt instead of pausing; Select opening 上次看到第3P, then playing and pausing once the prompt is gone; the segments under the bar and the chapters over it, each hidden under upstream's conditions. The two editor tests that pinned every entry now take the first 17, since there are 25 pinnable entries.
  * `<vm-tv>` (headless, signed out, `开启硬解` off and `空降助手` on for the runs, both back afterwards): an older free 番剧 episode with no segment data showed an unchanged time bar and no 片段信息 in the menu. On `BV1uyMG6gE3W` (the user's suggestion; 16:02, three SponsorBlock segments: 音乐:非音乐部分 at 03:32 and two 无偿/自我推广 at 06:21 and 14:11), the time bar showed one orange and two yellow marks under it, at the same places as upstream's thin bottom bar; the `⋮` menu listed 片段信息 after 下个视频, and it opened upstream's list with focus on the first segment; Down and Right reached the second segment's skip button, and Select skipped it (`已跳过推广片段`, playback resumed at 06:46, the played part ending at that mark). The video has no chapters, so the chapter strip and 上次看到第XP (which needs a signed-in watch history) are covered by their tests only.
  * `<physical-tv>` (`-Pdev` `android-arm` build over `PiliPlus TV dev`, signed in, `无痕模式` on (`仅本次`) and `空降助手` on for the run, both off afterwards; the TV slept and adb disconnected at the end): `BV1uyMG6gE3W` showed the same three marks under the time bar, with the user's own layout (buttons above the bar, labels off, three top-right rows). 片段信息 was in the `⋮` menu after 下个视频; it opened upstream's list with focus on the first segment, and the second segment's skip button skipped it (`已跳过推广片段`, resumed at 06:45). Along the way one Select landed on 收藏 by mistake and opened upstream's 添加到收藏夹 sheet; it was closed with Back, nothing ticked. Selecting a row in 片段信息 (rather than its skip button) opens upstream's vote dialog, so only the skip buttons were pressed.

### [2026-11-08] Milestone M15 (Task `M15.1`): Button List & Tasks Agreed
* **Status**: ✅ Done. No code. `M15.2` and `M15.3` are next.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M14's live-room note, M15 rewritten), `docs/tv/PROGRESS.md`.
* **Found** (the live HUD as M14 left it): a live room resolves 画质 (the TV's live list), 画面比例, 弹幕开关, 弹幕设置, 播放器音量, 定时关闭, 重载视频, 播放信息 and 编辑按钮. The HUD is handed `onSendDanmaku` but never uses it, so fullscreen can't send danmaku. With the HUD hidden, Left and Right do nothing in a live room. The shared video defaults leave a live room with two buttons in each group. Upstream's only private live picker is `_showLiveStreamDialog` (切换路线), over public `LiveRoomController` fields and `initLiveUrl`.
* **Proposed and agreed** (the user, 2026-11-08; recorded in PLAN.md, M15):
  * The live `⋮` menu: 画质, 切换路线 (new), 画面比例; 弹幕开关, 弹幕设置, 发弹幕 (new), 屏蔽词 (new), 醒目留言 (new); 播放器音量, 定时关闭; 刷新 (重载视频's live label), 播放信息, 编辑按钮. Left out: 点赞, 仅播放音频, 画中画, 后台播放, 置顶, 完整设置.
  * The title line: the streamer's name and the viewer count under the room title.
  * Live rooms keep their own saved lists (`tvHudLiveTopRight`, `tvHudLiveBottom`); `显示按钮文字` is shared; the editor in a live room edits the live lists and hides `按钮在时间条上方`.
  * Live defaults: top right 弹幕开关, 弹幕设置; bottom 刷新, 画质, 切换路线, 画面比例.
  * 切换路线 as one TV option list grouped by `协议 · 格式`, saving `SettingBoxKey.liveStream` as upstream does.
  * `M15.2`: Back closes a fullscreen SuperChat card while the HUD is hidden (Back unchanged otherwise); no minimizing; in split view a third Quick Strip button and the 醒目留言 entry switch between the chat and the SuperChat list.
* **Changed by the user**: 发弹幕 is not in the live top-right default (proposed: 弹幕开关, 弹幕设置, 发弹幕); the live quality list gets no mark on the rows above 1080p (proposed: a warning such as `可能导致电视关机`).
* **New tasks**: `M15.3` (live entries and groups) and `M15.4` (tests, device pass and docs). `M15.2` is renamed "Close a SuperChat", since minimizing is out.
* **Next**: `M15.2` and `M15.3`, each on its own branch; both touch the HUD files, so one after the other.

### [2026-11-08] Milestone M15 (Task `M15.3`): Live Entries & Groups
* **Status**: ✅ Done on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_hud_actions.dart`, `lib/tv/tv_hud_groups.dart`, `lib/tv/tv_hud_menu.dart`, `lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Built** (as agreed in `M15.1`):
  * **Scopes**: every `TvHudActionId` has a `TvHudScope` (both, video or live). `resolveAction` gives nothing outside an entry's scope, the saved lists skip ids of the other kind, and the editor's `未固定` row only offers entries of its kind. The video-only entries were already hidden in live rooms by their own checks; the scope makes it one rule.
  * **New live entries**, pinnable: 切换路线 (播放), 发弹幕, 屏蔽词 and 醒目留言 (弹幕).
    * 切换路线: a TV option list over `LiveRoomController`'s public `stream` and indices, with `协议 · 格式` header rows (not focusable) and one row per codec and host (`avc (原画) · cn-….bilivideo.com`), focus starting on the current route. Choosing another calls `initLiveUrl(...)` and saves `SettingBoxKey.liveStream`, as upstream's `_showLiveStreamDialog` does; the current one changes nothing. Hidden until the room's URLs have loaded (`stream` is `late`).
    * 发弹幕: hides the HUD and calls the `onSendDanmaku` the HUD was already given (upstream's `PublishRoute` send sheet); focus comes back when it closes. Upstream's own not-signed-in toast applies.
    * 屏蔽词: upstream's `/liveDmBlockPage` (through `TvHudUpstream.openLiveDmBlock`), or the toast `账号未登录` when signed out. Upstream also lets debug builds through; the TV doesn't.
    * 醒目留言: in split view with SuperChat on, switches upstream's chat `PageView` to the SuperChat list (`醒目留言 (n)`) and back (`返回聊天`, shown active). Hidden in fullscreen, where the chat area is hidden too. The Quick Strip button and Back are `M15.2`.
  * **刷新**: 重载视频's label and editor name in a live room (`TvHudActionId.titleFor`).
  * **Title line**: under the room title, the streamer, upstream's viewer text (`N人看过`) and `高能观众(n)`, each once it has loaded, on one line.
  * **Live groups**: `TvHudGroups` has a `live` flag. A live room reads and saves `tvHudLiveTopRight` and `tvHudLiveBottom`, with the defaults top right 弹幕开关, 弹幕设置 and bottom 刷新, 画质, 切换路线, 画面比例; `显示按钮文字` is shared. A live room's groups never write `按钮在时间条上方`, and the editor there hides it; its `恢复默认` resets the live lists and says so.
  * **Long labels in lists**: a pill with an alignment (the option lists and the `⋮` menu rows, which have a bounded width) now ends a label that doesn't fit in `…`, instead of overflowing. 切换路线's hosts overflowed at a large text scale.
* **Tests** (`test/tv_player_hud_test.dart`, a `FakeLiveRoomController` and `TvPlayerHud.debugLiveRoom` for it): the scopes and the live entry list; no live entry in a video and no video entry in a live room; 切换路线's rows, headers, first focus, D-pad over the headers, choosing a route and the saved `liveStream`; hidden before the URLs load, and the current route changing nothing; 发弹幕; 屏蔽词 signed in and out; 醒目留言 switching the page and back, hidden in fullscreen and with SuperChat off; the title line; the live lists' parsing and saving; the live HUD's default groups and first focus with the video lists untouched; the editor in a live room (no `按钮在时间条上方`, live entries only, 刷新, carrying 发弹幕 into 底部 saves the live list only, `恢复默认`). The two tests that counted every pinnable entry now count a video's. The test set-up also clears `按钮在时间条上方`, the live lists and `liveStream`.
* **Verification**: TV analyze clean over the CI file list; 217 TV tests pass, with the SDK patches applied. No device run: `M15.4` has the device pass.
* **Next**: `M15.2` (closing a SuperChat), then `M15.4`.

### [2026-11-08] Milestone M15 (Task `M15.2`): Close a SuperChat, Built
* **Status**: 🔄 Built on its own branch; lands by pull request, and merging it publishes a release. The "Done when" still needs the user's try in a live room on `<physical-tv>`.
* **Files Changed**: `[MODIFY] lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Built** (as agreed in `M15.1`):
  * **Back closes a fullscreen card**: with the HUD hidden in a fullscreen live room and a SuperChat card on screen (`LiveRoomController.fsSC`), Back sets `fsSC` to `null`, as upstream's touch `×` does, and the player stays in fullscreen. Escape does the same, as on a keyboard. With no card, with the HUD shown, in split view and in videos, the keys are left alone.
  * **Why a key, not the `PopScope`**: Flutter calls every pop entry of the route when a Back is refused, and upstream's live page has its own (`PlPlayerController.onPopInvokedWithResult`), which leaves fullscreen. So the HUD takes the Back key itself before Android turns it into a pop. The press that closed a card also swallows its repeats and its release, so a held Back doesn't leave fullscreen afterwards.
  * **Quick Strip**: in split view with SuperChat on, a third icon-only button after 全屏 and 播放/暂停. It's the 醒目留言 entry from `M15.3`: `醒目留言 (n)` switches the chat area to the SuperChat list, and `返回聊天` (shown active) switches back. Not shown with SuperChat off, in videos, or before the chat area's `PageView` is attached.
* **Found while building** (unchanged): with the HUD shown in fullscreen, one Back hides the HUD and, through upstream's pop entry, also leaves fullscreen on the same press, in videos and live rooms alike. `M15.1`'s note "the first Back still closes the HUD" is true, but it isn't the only thing that press does. Not changed here.
* **Tests**: Back and Escape close a card with the HUD hidden and stay in fullscreen, and are not handled with no card; a held Back's repeats and release are swallowed, and the next press is a plain Back; Back leaves a card alone with the HUD shown, in split view and in a video; the Quick Strip's 醒目留言 button, reached with Right, switches the page and back; no button with SuperChat off or in a video. Back is sent as a key here, since that's how a remote's Back reaches the HUD.
* **Verification**: TV analyze clean over the CI file list; 222 TV tests pass, with the SDK patches applied. No device run yet. To check on `<physical-tv>`: that a Back key the HUD handles doesn't also reach Android as a Back (it shouldn't; the embedding only passes on unhandled keys), and that the card closes at once. A SuperChat only comes when someone pays for one, so this needs a busy room and some waiting.
* **Next**: the user's try on `<physical-tv>` (their go-ahead and the TV's address needed), then `M15.4`.

### [2026-11-08] Milestone M15 (Task `M15.2`): Done
* **Status**: ✅ Done. Merged to `main` (the release build runs from there).
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M15), `docs/tv/PROGRESS.md`.
* **Device try** (`<physical-tv>`): a `-Pdev` `android-arm` build of the branch (`a4f6ba937`) was installed over `PiliPlus TV dev` with the user's go-ahead and the TV's address given in chat; nothing else was run on the TV. The user tried it in a live room and reported it works, so the "Done when" holds. Afterwards adb was disconnected and its server stopped.
* **Next**: `M15.4` (the recorded D-pad path for the live HUD, the `<vm-tv>` and `<physical-tv>` passes, docs).

### [2026-11-08] Milestone M15 (Task `M15.4`): Tests, Device Pass & Docs; M15 Closed
* **Status**: ✅ Done. M15 is closed: every agreed live entry works with the D-pad, pinned or from the menu (发弹幕 and 屏蔽词 by their tests only), the live groups are saved apart from the video ones (tests), 切换路线 switches and remembers the route, and `M15.2`'s "Done when" holds. Lands by pull request; it changes a test file, so merging publishes a release.
* **Files Changed**: `[MODIFY] test/tv_player_hud_test.dart`, `docs/tv/PLAN.md` (Phase 5 roadmap, M15), `docs/tv/PROGRESS.md` (`3510c3ec5`).
* **Recorded path** (`3510c3ec5`): a live room in split view on the TV's logical screen: the Quick Strip (全屏, 暂停, `醒目留言 (1)` and back), the menu key opening the HUD on 刷新, Right along 画质, 切换路线 and 画面, Up to 弹幕开关, on to 弹幕设置 and `⋮`, the `⋮` menu (画质, Down to 切换路线), Back to `⋮`, Down to the bottom row, and Back to 全屏. 223 TV tests pass; TV analyze is clean over the CI file list.
* **`<vm-tv>` pass** (`-Pdev` arm64 build of `main`'s app code, headless, signed out, `开启硬解` off for the run and back on afterwards): a busy room (楚钧艾克, 解说BLG T1!) played at 超清, which the server gave a signed-out viewer.
  * Split view: the Quick Strip's third button showed `醒目留言 (1)`; Select switched the chat area to the SuperChat list (with a real ¥100 SuperChat) and `返回聊天` switched back.
  * The menu key opened the HUD on 刷新 with the live defaults (刷新, 画质: 超清, 切换路线, 画面: 自动; 弹幕开关, 弹幕设置 and `⋮` top right) and the title line `楚钧艾克 · 54.3万人看过 · 高能观众(14.2万)`.
  * 切换路线 listed the routes under `http_stream · flv` and `http_hls · ts`, focus on the current one and long hosts ending in `…`. Choosing the second host reloaded the stream, and reopening the list showed it current; the first host was chosen again afterwards. This saved `http_stream / flv / avc` as `liveStream` on `<vm-tv>`, the room's default route.
  * In fullscreen, the `⋮` menu listed every live entry except 醒目留言 (split view only); the live editor had no `按钮在时间条上方`, showed 刷新 by name and offered only live entries in 未固定; closed without changes.
  * Back with a card: a small watcher read the screen once a second and pressed Back as soon as a SuperChat card showed, with the HUD hidden in fullscreen. A ¥500 card closed and the player stayed in fullscreen (screenshots 1.5 s and 4.5 s later). So a Back the HUD handles doesn't also reach Android as a Back. With no card, Back left fullscreen as before.
  * Afterwards the app was stopped, `开启硬解` is on again, and the emulator was synced and stopped.
* **`<physical-tv>` pass** (the `M15.2` build, `a4f6ba937`, the same app code as `main`; the user's go-ahead and the TV's address given in chat; signed in): `无痕模式` turned on before playing; 直播默认画质 was 原画 (no resolution bound) and was set to 蓝光 for the run. 【直播】BLG vs T1 played at 超清.
  * The Quick Strip had the 醒目留言 button; the HUD opened on 刷新 with the live defaults, icon-only (the user's shared `显示按钮文字` is off), with the title line under the room title; 画质 read `画质: 超清`.
  * 切换路线 opened with the same headers and focus on the current route, and was cancelled without a change.
  * Back with a card: the same watcher closed a ¥1000 SuperChat card with Back, and the player stayed in fullscreen (screenshots 1.5 s and 4.5 s later).
  * Along the way the HUD hid itself (5 s) while a screenshot was read, so one Select landed on the Quick Strip's 播放/暂停 and paused the stream; it was resumed at once.
  * Afterwards 直播默认画质 is 原画 again, `无痕模式` is off, the TV is asleep (`mWakefulness=Asleep`), and adb is disconnected and its server stopped. Nothing was sent, liked or saved on the account.
* **Seen, not changed**:
  * With the HUD shown, Back also reaches upstream's pop entry (noted in `M15.2`). In split view that entry calls `Get.back()`, so Back with the HUD shown in a split-view live room may leave the room rather than only close the HUD. Not tried on a device; worth checking. (Confirmed in code and fixed on 2026-11-09, below.)
  * In split view the Quick Strip sits over upstream's header (the streamer's name and viewer counts), as it does on video pages.

### [2026-11-09] Fix: Back with the HUD shown also left fullscreen, or the page in split view
* **Status**: ✅ Fixed on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PROGRESS.md`.
* **Found** (while building `M15.2`, and in the `M15.4` pass): with the HUD shown, the HUD's `PopScope` refuses the pop and hides the HUD, but Flutter's `ModalRoute.onPopInvokedWithResult` calls every pop entry of the route. Upstream's video and live pages register their own (`popScope` in `lib/pages/video/view.dart` and `lib/pages/live_room/view.dart`, calling `PlPlayerController.onPopInvokedWithResult`), which on a refused pop leaves fullscreen, or in split view calls `Get.back()`. So one Back with the HUD shown hid it and also left fullscreen, or left the video or live room from split view. Escape didn't, because the HUD already took it as a key.
* **Fix**: the remote's Back key is now taken by the HUD while it's shown, as Escape was, and as `M15.2` already does for a SuperChat card: it hides the HUD, and the press's repeats and release are swallowed, so Android never turns it into a pop (the `M15.2` and `M15.4` device runs showed a key the HUD handles doesn't also reach Android as a Back). `_handleSuperChatBack` became `_handleBackKey`, which covers both. With the HUD hidden, Back goes on to the route as before; Back in a dialog or panel over the HUD still closes only that, since the dialog's route takes the key. The `PopScope` stays for pops that don't come from a key.
* **Behavior now**: with the HUD shown, Back only hides it, in fullscreen and in split view, in videos and live rooms. The next Back does what it did before (leaves fullscreen, closes a SuperChat card, or leaves the page).
* **Tests**: a pop with the HUD shown reaching an upstream-style pop entry (why a key is needed); the Back key with the HUD shown in split view and fullscreen, in a live room and in a video, hiding only the HUD, never reaching the pop entry, and Back with the HUD hidden going on as before; a held Back that hid the HUD swallowing its repeats and release and leaving a SuperChat card for the next Back; Back in the `⋮` menu closing only the menu. The `M15.2` test that expected a Back key with the HUD shown to go unhandled now expects it to hide the HUD. 227 TV tests pass; TV analyze clean over the CI file list.
* **Not tried on a device yet.**

### [2026-11-11] Milestone M17: Tasks Detailed
* **Status**: ⏳ Planned, not started. No code. The plan had two tasks for M17 (`M17.1` F1 spike, `M17.2` F2 player); it now has twelve, in three epics.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, the ordering note, M17 rewritten), `docs/tv/PROGRESS.md`.
* **Asked** (the user, 2026-11-11): finalize M17's plan with detailed tasks, with study tasks for the existing Media3 implementations beyond what the plan mentioned and for Media3 projects outside PiliPlus where useful; the order and content were left open.
* **Method**: read the M17, M12 and M16 sections, [`4K_VARIANT.md`](./4K_VARIANT.md) and [`PLAYBACK_PARAMETERS.md`](./PLAYBACK_PARAMETERS.md); read the player controller, the player view and the variant's `TvVideoPlane` in this repository, and `media_kit`'s `Player` in the pub cache; read the four Media3 forks' current files and their size against upstream through the GitHub API; listed the relevant files of six projects outside PiliPlus. Nothing was built or run, and no device was used.
* **Found**:
  * The four Media3 forks (`kkren`, `AvalonUltra`, `yifgu`, `loneshu7`) were all pushed to between 2026-11-04 and 2026-11-05 and have changed since the 2026-10-29 survey: yifgu's native screen has its own controls and unit tests, loneshu7 keeps an 1,891-line compatibility record, kkren joins two sources with `MergingMediaSource` as well as building a DASH manifest, and yifgu is on Media3 1.11.1 while the others are on 1.10.
  * Each fork changes `lib/plugin/pl_player/controller.dart` by 270 to 1,030 lines against upstream. None is a model for small hooks.
  * In this fork's `media_kit`, `Player` is a `typedef` for `NativePlayer`, a plain class with a private constructor, so a class in `lib/tv/` can implement it. The app's calls on the player beyond transport are few and are listed in the plan.
  * M16's `TvVideoPlane` on the variant already has the `SurfaceView` platform view, the fitted rect and the hook points F needs.
* **Proposed** (in `PLAN.md`, M17; not agreed yet):
  * **Order**: study (`M17.1` the forks, `M17.2` Media3 outside PiliPlus, `M17.3` this app's player seam), then the spike in two halves (`M17.4` SDR and 4K on the plane, `M17.5` HDR, Dolby Vision and audio), then a decision gate (`M17.6`), then the build (`M17.7`–`M17.12`). F1 of the first plan is `M17.4`–`M17.5`; F2 is `M17.7`–`M17.12`.
  * **Design to prove**: a player-shaped adapter, `TvExoPlayer implements NativePlayer`, so `PlPlayerController` keeps talking to a `Player` and the hooks stay a line or a short branch each. PR 2145's backend interface and yifgu's native screen are the fallbacks.
  * **Rules**: fail closed, never to mpv above 1080P60; Dolby Vision only through a Dolby Vision decoder; 1080p and the video-plane check before any 4K60 run; tunneled playback off; live rooms stay on mpv.
  * **Landing**: Markdown-only pull requests for the study and the gate; the build on `feat/tv-m17-exoplayer`, landing on `main` once after its device pass with the setting off by default. `M17.6` confirms or changes this, and `M17.12` decides the variant's future.
  * **Size**: about 14–19 working days if it goes all the way, the study being 2.5–3 of them (13–18 before the entry below added a day to the spike).
* **Outside projects named for `M17.2`**: `androidx/media`, `flutter/packages` (`video_player_android`), `moneytoo/Player`, `aaa1115910/bv`, `jellyfin/jellyfin-androidtv` (GPL-2.0: read, don't copy) and `yuliskov/SmartTube`.
* **Open input** (owner: user): agree or change the task list and the proposals above; the five-minute check with another app on the TV at 4K60 and 杜比视界 (open since 2026-10-29); before `M17.5`, videos that offer HDR 真彩, 杜比视界 and HDR Vivid to the account on `PiliPlus TV dev`.
* **Next**: `M17.1`, on a Markdown-only branch.

### [2026-11-11] Milestone M17: Brightness Over HDR and Performance Added to the Plan
* **Status**: ⏳ Planned, not started. No code.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M17: two new parts, `M17.2`, `M17.4`, `M17.5`, `M17.6`, the open input and the size), `docs/tv/PROGRESS.md`.
* **Asked** (the user, 2026-11-11): how the brightness of the UI and danmaku over HDR video is handled; and performance, given the loss already seen on `variant/4k-passthrough` and that the thread ripper (BTR) buffers over many connections.
* **Found** (reading only):
  * The variant shows its `SurfaceView` through `initExpensiveAndroidView`, so its UI loss is Hybrid Composition's. That cost belongs to the view, not the player, so ExoPlayer on the same view would lose the same frames.
  * `RipperRangeProxy` runs in the main isolate: a loopback `HttpServer` and an `HttpClient` with up to 64 connections, with no isolate of its own. Its chunk handling shares the thread that builds danmaku frames. Every M16 number was taken with it on, and its share was never measured.
  * The ripper's "caught up" signal reads mpv's `demuxer-cache-idle`.
* **Added to the plan**:
  * **Brightness**: the blend of SDR UI over HDR video is done by Android and the TV, not the app. Five steps, in order: don't make the phone-style HDR window calls unless the TV needs them; measure (`Display.getHdrSdrRatio()`, `dumpsys`); compare with the TV's own app; a style preset over upstream's existing danmaku settings while the video is HDR; and if it's still unreadable, say so in the quality list. Drawing danmaku in HDR isn't possible in Flutter on Android.
  * **Performance**: the transparent-view route (a `SurfaceView` behind a translucent Flutter surface, no platform view) moves from a fallback to a candidate measured beside the platform view in `M17.4`, with the ripper on and off and CPU per thread. A proposed bar for the gate: frame p50 under 16.7 ms at 1080p with heavy danmaku and the ripper on, and 4K60 dropped frames at M16's level or better. If the ripper costs frames: match Media3's buffer first, then move the proxy to its own isolate.
  * `M17.5` gets a run at the highest load: 4K HDR, heavy danmaku, ripper on.
* **Not known until the TV says**: how this panel places SDR graphics in HDR10 and in Dolby Vision; whether the transparent view keeps the video layer `DEVICE`; what the ripper costs the UI thread.
* **Open input** (owner: user): as before, plus whether danmaku is readable over HDR and 杜比视界 in the TV's own app.

### [2026-11-11] Milestone M18 Added: Video Plane Performance (PiliPlus TVP)
* **Status**: ⏳ Planned, not started. No code.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, the ordering note, a cross-reference in M17, new M18), `docs/tv/PROGRESS.md`.
* **Asked** (the user, 2026-11-11): another milestone plan, for performance on the 4K passthrough variant, which may happen beside M17 or before it.
* **Method**: read the variant's `lib/tv/tv_video_plane.dart`, `TvVideoPlane.kt` and `tool/tv_m16/` from the branch, M16's frame-time tables, [`PLAYBACK_PARAMETERS.md`](./PLAYBACK_PARAMETERS.md), [`M13_BASELINE.md`](./M13_BASELINE.md), the thread ripper's proxy and `canvas_danmaku`'s screen. Nothing was built, run or traced.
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

### [2026-11-12] Milestone M17 (Task `M17.1`): The PiliPlus Media3 Forks as They Are Now
* **Status**: ✅ Done. Markdown only. M17 is in progress; `M17.2` is next.
* **Files Changed**: `[NEW] docs/tv/M17_MEDIA3_STUDY.md` (the `M17.1` section), `[MODIFY] docs/tv/PLAN.md` (M17: status, the corrections, one hook, the Dolby Vision rule, `M17.2`, `M17.4`, `M17.5`), `docs/tv/README.md`, `docs/tv/README.en.md` (the documentation index), `docs/tv/PROGRESS.md`.
* **Method**: cloned the four forks and read each at one commit: `kkren/PiliPlus` `b8d0945f4`, `AvalonUltra/PiliPlus` `e3ef0a646`, `yifgu/PiliPlus` `b4d3c7e69`, and `loneshu7/PiliPlusPlus` `5bdf4bfd6` on its sync branch. Read each one's Kotlin player, its Dart side, its difference from the upstream commit it last merged, its own commit messages, and loneshu7's 1,920-line log. Compared AvalonUltra's Kotlin with upstream PR 2145's head (`d37d0a766`): the same file, byte for byte. Checked this app's manifest and thread ripper for what the findings touch. Nothing was built, installed or run, and no device was used.
* **Done when** (from the plan): the table has no empty cell that reading could fill, and each "adapt" entry names its source lines. Both hold. Where a fork has nothing (yifgu has no subtitles, loneshu7 no HDR output), the cell says so.
* **Found** (the study has the table, with file and line for each answer):
  * **Source**: all four join two progressive sources with `MergingMediaSource`. kkren's DASH manifest is only for a `自动` quality it added, so Media3 can switch quality by bandwidth. This fork has no such quality, so the merged form is the one that matters.
  * **The ripper's URLs are plain HTTP, and Media3 can't open them as the app stands.** kkren carries this fork's thread ripper and had to allow cleartext to `127.0.0.1` in a network security config. This app has no such config and targets SDK 37. mpv was never subject to it.
  * **kkren's proxy doesn't cancel a track's earlier request under Media3**; this fork's proxy always does. With two progressive sources it may not matter, and `M17.4` checks.
  * **The Dolby Vision rule exists in one fork, yifgu's**: the display reports Dolby Vision, a `video/dolby-vision` decoder exists, a codec selector that offers video nothing else, and a check that the selected track is Profile 5. AvalonUltra lets 杜比视界 through on any HDR display, and kkren checks nothing.
  * **杜比视界 isn't one profile.** yifgu sends only Profile 5 to Media3 and leaves Profile 8.4 on mpv. Its README says Profile 5 through mpv's hardware decoding comes out green or purple.
  * **HDR window calls**: kkren sets `COLOR_MODE_HDR` and the headroom; PR 2145 and yifgu set the color mode only; loneshu7 none. The plan had kkren and PR 2145 both making headroom calls.
  * **Views**: kkren and AvalonUltra use `initSurfaceAndroidView`; yifgu moved from its own activity to a platform view on 2026-11-04 and uses `initExpensiveAndroidView`; loneshu7 draws into a texture on purpose.
  * **Failures**: AvalonUltra falls back to mpv, loneshu7 to a software decoder, kkren shows nothing, and yifgu stops with a message. Only yifgu's matches M17's fail-closed rule.
  * **What broke for them**: upstream code that assumes a media_kit player (a crash and a lost speed in AvalonUltra); one native view shared by two platform views (a black picture); an audio decoder error ending HDR playback on a phone that can't decode 杜比全景声; a black picture on one Samsung phone after a custom codec selection and load control, cause not confirmed; a 403 from a doubled slash in a CDN URL; a byte budget that stopped loading early.
  * **None was tested on a TV.** The devices named are phones.
* **Out** (in the study): 18 pieces to adapt, each with its file, lines and target task, and a credit line for each fork; 14 things not to copy, each with the reason; loneshu7's compatibility gates cut to a TV checklist for `M17.12`; and the questions left for `M17.2`, `M17.4` and `M17.5`.
* **Changed in the plan**: the corrections above, recorded under the re-check without rewriting it; `AndroidManifest.xml` added to the hook list; a note on the Dolby Vision rule that Profile 8.4 needs its own wording, for `M17.2` to decide; `M17.5` compares three window cases instead of two; `M17.4` runs with Media3's default codec selector and the Dolby Vision selector waits for `M17.5`.
* **Not known until the TV says**: which Dolby Vision profiles Bilibili serves to the account; whether 杜比全景声 and Hi-Res play on this TV; whether the proxy's cancelling hurts Media3; what the `SurfaceView` does during a route change.
* **Open input** (owner: user): as before. Nothing new is needed for `M17.2` or `M17.3`.
* **Next**: `M17.2`, in the same file.

### [2026-11-12] Milestone M17 (Task `M17.2`): Media3 Outside PiliPlus
* **Status**: ✅ Done. Markdown only. `M17.3` is next.
* **Files Changed**: `[MODIFY] docs/tv/M17_MEDIA3_STUDY.md` (the `M17.2` section), `docs/tv/PLAN.md` (M17: status, the decisions, the Dolby Vision rule, the brightness steps, `M17.4`, `M17.5`; a pointer in `M18.3`), `docs/tv/PROGRESS.md`.
* **Method**: read Media3 at tag `1.11.1` and its release notes up to `1.12.0-beta01`; Flutter 3.47.9's engine and framework sources in the local SDK; `video_player_android`, Just Player, `bv` with three of its issues, `jellyfin-androidtv` (for ideas only, as its license is GPL-2.0) and SmartTube, each at a recorded commit; the HDR window calls in Android's SDK sources; and Android's two platform documents on HDR. A code search for a transparent Flutter surface turned up `Hunter-Clipper/OpenIPTV`, which was read too. Nothing was built or run, and no device was used.
* **Done when** (from the plan): each decision is written with its source, and what only a TV can answer is on `M17.4`'s or `M17.5`'s list. Both hold: eleven decisions, and a "For the TV" list at the end of the section.
* **Decided**:
  * **Version**: Media3 1.11.1. 1.12.0 is a beta, and its Dolby Vision fixes are covered by M17's own track check until it's stable.
  * **Dolby Vision**: Media3 itself never offers an HEVC decoder for Profile 5, so no custom codec selector is needed, which removes the one piece `M17.1` tied to a black picture. The rule keeps three checks: the display, a decoder exists, and the selected track is typed Dolby Vision with the promised profile. Profile 8.4 may play as HLG through HEVC where there is no Dolby Vision, labelled as HLG; `M17.6` confirms.
  * **Decoder fallback**: off.
  * **Surface**: a plain `SurfaceView` and a renderer that releases the decoder when the surface is lost.
  * **Audio**: media attributes on the player, focus left with Dart.
  * **Buffer**: the app's two settings, bytes before time, no back buffer.
  * **Window HDR calls**: none to start with.
  * **Frame-rate request and tunneling**: both off for the spike.
* **Found**:
  * **Media3's default on this TV would move a running decoder to a GPU surface** whenever the surface is lost (Home, sleep), because the TV is below API 35. M17's rules forbid that, hence the renderer above. M16 already does the same for mpv.
  * **Media3's default buffer is about 138 MiB on the Java heap**, in a 32-bit app.
  * **An audio track the TV can neither pass through nor decode plays silent, with no error.** The adapter has to report it.
  * **`COLOR_MODE_HDR` on the window doesn't affect a `SurfaceView`**, by Android's own documentation of the call. The three TV players read make no such call.
  * **With Impeller off, no platform-view mode is cheaper than Hybrid Composition** for a `SurfaceView`. The newer mode needs Impeller on Vulkan.
  * **The transparent view is already shipped by one app**, OpenIPTV (GPL-3.0), on Android TV with Media3 1.11.1 and the same activity base class as this app. That gives `M17.4` and `M18.3` an example to adapt.
  * **Media3 loads a progressive source the way mpv does**: one open-ended request for a track, a new one on a seek outside the buffer, and a stalled reader when full. `Player.isLoading` stands in for mpv's `demuxer-cache-idle`.
  * **From `bv`'s issues**: a green screen for every 杜比视界 video on a box with no Dolby Vision decoder, and a TV with a 1080p UI that showed 4K HDR scaled down and without HDR.
  * **From SmartTube**: two overrides to try if frames drop on the `SurfaceView`, one of them written for Sony's MediaTek TVs.
* **`M17.1`'s five questions**: all answered (the section lists them).
* **Out**: five more pieces to adapt (19–23), with their credit lines.
* **Not known until the TV says**: how long the decoder takes to come back after Home; the profiles the TV's Dolby Vision decoders declare; whether the TV reports an HDR to SDR ratio; what its audio route takes directly; whether the transparent surface can be switched without a restart.
* **Open input** (owner: user): as before. Nothing new is needed for `M17.3`.
* **Next**: `M17.3`.

### [2026-11-13] Milestone M17 (Task `M17.3`): This App's Player Seam and the Containment Design; Epic M17.1 Closed
* **Status**: ✅ Done. Markdown only. Epic M17.1 (the study) is closed. `M17.4`, the spike on `<physical-tv>`, is next.
* **Files Changed**: `[MODIFY] docs/tv/M17_MEDIA3_STUDY.md` (the `M17.3` section), `docs/tv/PLAN.md` (M17: status, what `M17.3` found), `docs/tv/PROGRESS.md`. No code is committed.
* **Method**: listed every member `lib/` reads or calls on the player and its video controller, by search and then by reading each place; read `NativePlayer`, `PlatformPlayer`, `PlatformVideoController` and `SubtitleView` in the media_kit fork the app pins (`73771ec38`); read how `PlPlayerController` is shared and how the video and live pages drop and rebuild their player widgets; wrote a compile-only `lib/tv/tv_exo_player.dart` and applied the hooks to a working copy.
* **Verification**: `flutter analyze` on the skeleton and the two hooked upstream files: no issues. The hooks were then reverted and the skeleton removed, as the plan asks. No tests were run, since nothing committed changes code. No device was used.
* **Done when** (from the plan): the skeleton analyzes clean, and the inventory has no "unknown". Both hold.
* **Found**:
  * **The interface is friendlier than the plan assumed.** `NativePlayer` extends an exported abstract class, `PlatformPlayer`, which gives the adapter the state, the streams and their controllers. What's left to write is 22 overrides and 22 further members, two of which carry mpv's own types (an FFI pointer and a lock).
  * **The adapter can own a `VideoController`.** It's an abstract class with one abstract method. Upstream's `SubtitleView` reads only the player's subtitle state and stream through it, so subtitles need no hook and no second drawing path.
  * **The app asks little of the player**: open, play, pause, seek, rate, volume, a subtitle track, the header, `current`, seven mpv properties, and the state and streams. Each has an answer in the inventory: implement, map, ignore, or hide in the HUD.
  * **mpv's volume is a cubic curve**, so the adapter cubes it for ExoPlayer.
  * **Errors need no hook.** The adapter reports a recoverable source error in the text upstream already retries on, and the retry reopens the same media on the same player. It never reports a decoder error in the text that makes upstream promise software decoding.
  * **A player's kind is fixed when it's made**, because one controller and one player serve every page on the stack.
* **Decided, for the spike**: the rule for which player plays what, in three parts (the study has them): a new player is ExoPlayer for videos with the setting on; an mpv player already there plays videos up to 1080P60 and refuses above; an ExoPlayer already there refuses a live room.
* **Hooks, measured**: 20 lines added and 2 changed in upstream's Dart files (`controller.dart` and `view.dart`), plus 3 in the settings file, 1 in `TvBridge.kt`, 1 in the manifest and 3 in the Gradle file. PR 2145's interface costs 529 lines or more in `controller.dart` alone.
* **Open for the gate** (`M17.6`): whether a live room opened from a video page matters enough to build a player swap, which reading alone can't show to be safe; and which shape hooks 2 and 3 take, a wrapped call or an inserted block.
* **Open input** (owner: user): for `M17.4`, a session on `<physical-tv>` with network adb, and the go-ahead for the first 4K60 run of that session. The five-minute check with another app at 4K60 and 杜比视界 is still open, and `M17.5` needs videos that offer HDR 真彩, 杜比视界 and HDR Vivid to the account on `PiliPlus TV dev`.
* **Next**: `M17.4`, or `M18.1` if M18 goes first.

### [2026-11-14] Milestone M17 (Task `M17.4`): Spike A, SDR and 4K on the Video Plane — Go
* **Status**: ✅ Done, and the spike passes: Media3 plays 1080p and 4K60 on the video plane inside the app, behind the adapter from `M17.3`, with the thread ripper and danmaku on. Three items were not judged and are listed under "Not checked". `M17.5` is next.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M17: status, what `M17.4` found, the task; M18: what `M18.3` takes), `docs/tv/M17_MEDIA3_STUDY.md` (the status line), `docs/tv/PROGRESS.md`. No code is committed.
* **The build**: an uncommitted `-Pdev` build from `main`, as the plan asks. It is kept as a git stash on the development machine ("M17.4 spike"), with its run scripts, because `M17.5` runs on the same build.
  * `TvExoPlayer.kt` (617 lines): a Media3 1.11.1 player with `M17.2`'s settings, a platform view, and a `SurfaceView` under Flutter's view for the transparent route.
  * `lib/tv/tv_exo_player.dart` (848 lines, with the spike's logging): `TvExoPlayer extends PlatformPlayer implements NativePlayer`, its own `VideoController`, both views, and subtitle cues.
  * Hooks in upstream's Dart files: 21 lines added and 2 changed (`controller.dart` +12 −2, `view.dart` +9), against 20 and 2 estimated in `M17.3`. Elsewhere: `TvBridge.kt` +1, `AndroidManifest.xml` +1 and an 8-line `network_security_config.xml`, `build.gradle.kts` +4, `MainActivity.kt` +13 for the transparent view.
  * A config file in the dev app's external files folder picks the player, the view and a forced failure for each run. With no file the build behaves as `main` does.
* **Method**: `<vm-tv>` first (signed out), then one session on `<physical-tv>` (warm, up 10 to 13 hours, thermal status 0 throughout). Runs on the TV went under M16's guard, 1080p first; the 4K60 runs had the user's go-ahead. Frame times as in `PLAYBACK_PARAMETERS.md`: 90 s measured after 30 s of settling, danmaku on. `无痕模式` was on for every run on the TV, set from the config file for the process, because the app's own dialog can't be confirmed with the D-pad (below).
* **The bar**:

  | # | Item | Result |
  | :--- | :--- | :--- |
  | 1 | 1080p: layer `DEVICE`, `hwRender:1, gdec:0` | ✅ Both views, every run. `c2.mtk.avc.decoder`, 0 frames dropped in four 130 s runs. Sync was not judged by eye |
  | 2 | Forced failures never reach mpv | ✅ A bad URL and a thrown error in the bridge, on both devices. No mpv player was made and no decoder started |
  | 3 | Seek, quality switch, next-video, 重载视频, Home and back, split view and fullscreen | ✅ On `<physical-tv>`. TV sleep and back only on `<vm-tv>`: adb can't wake the TV |
  | 4 | D-pad focus stays in Flutter, HUD keys work | ✅ Both views: the HUD, its menu, the quality sheet, 播放信息, Select to pause, Left to seek, Back |
  | 5 | UI frame times, both views | ✅ Numbers below. The ripper-off half could not be measured (below) |
  | 6 | 4K60 AVC and AV1, 10+ minutes each | ✅ 11.6 and 11.9 minutes, no freeze, no shutdown, the 4K layer `DEVICE` in all 71 checks |
  | 7 | Whether `<vm-tv>` can play through Media3 | ✅ It can, with its hardware H.264 decoder, which never gives mpv a frame |
  | 8 | Cleartext to `127.0.0.1`; default codec selector; the proxy's cancelling | ✅ The ripper's URLs open. Of 155 requests Media3 made to the proxy, none cut off one it still needed |
  | 9 | Decoder released with the surface; 4K buffer size; the transparent view and switching it; the buffer at 4K | ✅ Back from Home in 0.4 s; the 4K layer's buffer is 3840 × 2160; the view can be switched while the app runs; no stall at 4K |

* **UI frame times at 1080p** (ripper on; `BV1fiHN6zEfx` is 1080P60 with moderate danmaku, `BV1NGZtBwELa` is 1080P at 30 fps with heavy danmaku):

  | Video | Player and view | UI fps | Frames over 16.7 ms | Frame total, p50 | Frame total, p90 | Media3 dropped |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | Moderate danmaku | ExoPlayer, platform view | 44.0 | 47.4 % | 16.5 ms | 29.0 ms | 0 of 7,464 |
  | Moderate danmaku | ExoPlayer, transparent view | 53.1 | 19.4 % | 10.1 ms | 21.0 ms | 0 of 7,521 |
  | Moderate danmaku | mpv, texture | 59.0 | 11.2 % | 8.7 ms | 15.2 ms | |
  | Heavy danmaku | ExoPlayer, platform view | 46.9 | 59.9 % | 18.7 ms | 31.7 ms | 0 of 3,734 |
  | Heavy danmaku | ExoPlayer, transparent view | 55.8 | 16.4 % | 10.3 ms | 24.4 ms | 0 of 4,023 |
  | Heavy danmaku | mpv, texture | 56.5 | 26.7 % | 11.4 ms | 27.0 ms | |

  * **The transparent view meets the proposed bar**: 10.3 ms at p50 with heavy danmaku and the ripper on, against 16.7 ms, and within 1 fps of the texture path. The platform view doesn't: 18.7 ms.
  * On the texture every video frame makes Flutter draw, so 59 fps there is the video's rate. On the transparent view Flutter draws only when danmaku or the HUD changes.
  * The video layer itself was steady on both views: 58.3 to 59.1 fps for the 60 fps stream, with 1.5 to 2.8 % of intervals over 25 ms.
* **CPU by thread** (share of one core, averaged over 6 or 7 samples of `top -H` in the same runs):

  | Run | Main (UI) thread | Raster | Java GC | Android's render thread | Dart workers | Player | Process |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | ExoPlayer, platform view, moderate | 39 % | | 33 % | 16 % | | 14 % | 145 % |
  | ExoPlayer, platform view, heavy | 54 % | | 34 % | 15 % | 6 % | 8 % | 138 % |
  | ExoPlayer, transparent view, moderate | 22 % | 14 % | | | 23 % | 14 % | 116 % |
  | ExoPlayer, transparent view, heavy | 31 % | 21 % | | | 20 % | 8 % | 103 % |
  | mpv, texture, moderate | 16 % | 17 % | | | 10 % | 27 % | 97 % |
  | mpv, texture, heavy | 33 % | 32 % | | | 7 % | 13 % | 106 % |

  * **What Hybrid Composition costs is visible here**: a third of a core in Java garbage collection and another sixth in Android's render thread, neither of which appears on the other two paths, and no separate raster thread in the list while the main thread carries more.
  * **The ripper's share couldn't be separated**, because the ripper-off runs didn't play. With it on, the main thread is at 22 to 31 % on the transparent view and 16 to 33 % for mpv, and the frame times above are inside the bar. So the ripper on the UI thread isn't what decides the view. Dart's worker threads do twice the work under Media3 (20 to 23 % against 7 to 10 %); the reason wasn't looked for.
* **4K60 on ExoPlayer** (transparent view, ripper and danmaku on, `BV1kMxM6FECM`):

  | Stream | Decoder | Played at 4K | Media3 dropped | Layer fps | Long intervals | UI fps | Frame total, p50 | M16 (mpv on the plane, 4-frame queue) |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | AVC (`avc1.640034`) | `c2.mtk.avc.decoder` | 699 s | 76 of 41,983 (0.18 %) | 56.9 | 5.2 % | 49.9 | 11.9 ms | 0.3 %, UI 48.2 fps |
  | AV1 (`av01.0.13M.08`) | `c2.mtk.av1.decoder` | 717 s | 27 of 42,913 (0.06 %) | 58.0 | 3.2 % | 58.0 | 11.0 ms | 0.16 %, UI 54.7 fps |

  * `hwRender:1, gdec:0` on both. The layer's source is 3840 × 2160 and it fills the 3840 × 2160 display, so the 1080p UI doesn't scale the video down (`bv` issue 145 doesn't apply to this TV).
  * At most 9 frames were dropped in a row. No rebuffering after the start. `dumpsys media.player` answered in 0.13 to 0.35 s after each run, and the CPU sensor read 56 °C.
  * SmartTube's two overrides are in the build and weren't needed.
* **The transparent view**:
  * Built as OpenIPTV builds it: `MainActivity` returns the surface render mode and the transparent transparency mode, a `SurfaceView` sits under Flutter's view, and a painter clears a hole where the video goes. The hole worked in fullscreen and in split view; the HUD, its menu, the quality sheet and a dialog's barrier draw and dim over the video.
  * **It can be switched while the app runs**: setting Flutter's surface format and Z order when the first player view mounts, and back when the last one goes, worked on both devices with no restart.
  * **Composition on `<physical-tv>`**: the video layer is `DEVICE`. The window and Flutter's surface are both `CLIENT`. That isn't new: in a normal launch of this app, with no video, the same two layers are `CLIENT` too. On the platform view the window is `DEVICE`, since Flutter draws into the window there.
  * Split view to fullscreen only resizes the surface. The decoder isn't restarted.
* **The adapter**:
  * Upstream's controller ran on the adapter's state and streams with no change beyond the hooks: resume position, play and pause, seek, speed state, the progress bar, danmaku timing, the HUD, 播放信息.
  * The `edl://` string splits back into the two URLs. At a resume position Media3 asks for the head of each track and then the offset, two requests a track, as mpv does.
  * **The proxy's cancel never cut a request Media3 needed.** Media3 closes its own connection before it asks again: of its 155 requests, one arrived while the track's earlier one was still open, and that was the head request it had just abandoned. mpv's offset requests met a live one 4 times in 14, which is what the cancel is for. kkren's switch isn't needed.
  * **Upstream's retry only runs from the start of a video.** It needs a buffered position of 0, so at a resume position a source error leaves the loading spinner on screen with nothing playing. On `<vm-tv>`, from position 0, the retry reopened the media on ExoPlayer 3 s after the error, as designed; the second failure fell inside upstream's 10 s throttle and nothing followed. The adapter needs its own bounded retry and failure screen (`M17.8`, `M17.9`).
  * Seen on the way, for the build: upstream's loading spinner draws over the adapter's failure text; a live room refused on an ExoPlayer shows the earlier video's paused frame, not a message; after Back the video page reopens its media and plays.
  * A track typed `audio/eac3-joc` was selected with no audio decoder started, which is the passthrough route. Whether sound came out wasn't judged; it's `M17.5`'s question.
* **Times on `<physical-tv>`**: first frame 4.4 to 5.7 s after an open at a resume position (nine opens), 1.5 s from the start of a video, 2.9 s after a quality switch at 1080p and 5.2 s into 4K, 4.2 s after 重载视频, about 6 s after a seek outside the buffer, and 0.4 s after the surface returns from Home (decoder start 150 ms). mpv's times weren't measured beside them.
* **The thread ripper off: not measurable here, and a hazard**:
  * With 多线程加速 off, Media3 fetches the CDN's URLs itself. `upos-sz-mirrorcosov.bilivideo.com` answered every request with HTTP 567, so nothing played. `upos-hz-mirrorakam.akamaized.net` served the other video, which rebuffered every few seconds.
  * **Why 567** (found after the session, from the user's earlier report [the1812/Bilibili-Evolved#5857](https://github.com/the1812/Bilibili-Evolved/issues/5857)): that host answers a request with no `Range` header with HTTP 567 and an HTML error page, and the same request with `Range` with 206. The other host answers 200 without `Range`. Media3 sends no `Range` when it reads a whole resource from byte 0 (`HttpUtil.buildRangeRequestHeader` returns null), and a progressive source's first request is exactly that. The session's own log shows it: Media3's first request for each track reached the proxy with `range=null`, mpv's with `bytes=0-`. The ripper puts `Range` on every request it sends upstream, which is why 567 never showed with it on.
  * The second host's rebuffering fits the same report's numbers: one connection to one host gets about 0.3 to 0.55 MB/s on this network, under a 1080p60 stream's rate.
  * After these runs the first host stopped serving the ripper too. From 00:30 to at least 00:46 neither player got video data on the dev app, mpv included, and at 01:31 it played again. The `Range` rule doesn't explain this part, since the ripper's requests all carry `Range`. Three of the four ripper-off runs met this host, with 23 refused requests in all (one open each, 7 or 8 requests within 4 s). That's few for a block, so the host may as well have been down for its own reasons; the logs can't tell.
  * So every number here is with the ripper on, and the ripper's cost on the UI thread is only bounded, not measured.
  * **For the gate**: the adapter must put `Range: bytes=0-` on Media3's request from byte 0 and expect 206, wherever Media3 fetches a CDN URL itself (the ripper off, or fallen back to the direct source). Not tried yet; `M17.5` item 10 tries it on `<vm-tv>`. Until it's shown to work, refusing is still the fail-closed choice, and one connection may be too slow for 1080p60 here even when it does.
* **Not checked**:
  * Sync and smoothness by eye, at 1080p and at 4K60. The numbers show frames arriving on time; nobody watched the panel.
  * TV sleep and back on `<physical-tv>`. On `<vm-tv>` the decoder was released on sleep and the picture returned 1.6 s after wake.
  * `SubtitleView` with real cues: no test video had subtitles. The adapter's parser ran only on empty tracks.
  * The platform view while the video page pops, and an mpv player asked for a video above 1080p (rule 2). Rule 3 was checked on `<vm-tv>`.
* **Found beside the task**:
  * **`无痕模式`'s dialog can't be confirmed with the D-pad.** Its sheet lets keys through to the page behind, so Select on 保存为永久 presses the icon again and turns the mode off. Only the temporary form can be had on a TV, and it ends with the process.
  * M16's guard counts a decoder log line that adds up over several decoder starts, so a session with a quality switch, a next video and a return from Home was stopped though nothing was wrong. The spike's copy counts per 5 s. `tool/tv_m17/` should too (`M17.12`).
  * A quality picked in the HUD is stored. After the 4K runs the stored quality was 4K 超高清, which the same app would hand to mpv once ExoPlayer is off. The session put it back to 1080P 60帧 and checked it; `M17.9`'s reset on turning the setting off is what covers users.
* **Left as found**: on `<physical-tv>`, `默认画质` is 1080P 60帧 again (read back from the app's log), 多线程加速 is on, 首选解码格式 is AVC then AV1 (its default, now stored), `无痕模式` is off, the config file and the sampler script are removed, and the TV is asleep. `PiliPlus TV dev` on both devices is now the spike build, which behaves as `main` without its config file; any dev build from `main` replaces it.
* **Open input** (owner: user): a look at the panel with ExoPlayer at 1080p and 4K60 for sync and smoothness, and a sleep and wake with the remote, both possible at the start of `M17.5`'s session. For `M17.5` as before: videos that offer HDR 真彩, 杜比视界 and HDR Vivid to the account, one with 杜比全景声 or Hi-Res audio, one with subtitles, and the go-ahead for its runs.
* **Decided after the session** (user, 2026-11-14): the `Range` fix isn't tried now. It's `M17.5`'s item 10, on `<vm-tv>` first.
* **Next**: `M17.5` on the same build. What its session needs at the start (the additions to the spike, the order of runs, the user's inputs) is under the task in `PLAN.md`. `M18.3`, if it runs, starts from this result.

### [2026-11-14] Milestone M17 (Task `M17.5`): Spike B, HDR, Dolby Vision and Audio — Done
* **Status**: ✅ Done. Every quality the account gets on `<physical-tv>` has a result: HDR 真彩 and 杜比视界 (Profile 5 and 8) play in their real mode on the video plane, Profile 8.4 without a Dolby Vision decoder plays its HLG base layer, and HDR Vivid isn't offered to this TV at all. Nothing shut the TV down. Two rules need changing for the build (below). `M17.5a`, the thread ripper's load, is next, then the gate, `M17.6`.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M17: status, what `M17.5` found, the task), `docs/tv/PROGRESS.md`. No code is committed.
* **The build**: the same uncommitted `-Pdev` build, one APK for both devices (`android-arm` and `android-arm64`), kept as a git stash on the development machine ("M17.5 spike"). Added to `M17.4`'s spike:
  1. A direct request (not to the ripper on loopback) from byte 0 gets `Range: bytes=0-`; each direct request's host, offset and HTTP status are logged; an HTTP error on one is fatal and isn't retried, by Media3 or by upstream's retry.
  2. `hdrwin=1`: `COLOR_MODE_HDR` on the window while a player exists.
  3. The display's HDR types, `isHdrSdrRatioAvailable()`, `getHdrSdrRatio()`, `isHdr` and the window's colour mode, before any window call and in each stats line.
  4. At start, each Dolby Vision decoder with its profiles; at player creation, each audio output with its encodings.
  5. The Dolby Vision rule (`M17.2`) with `nodv=1|all` to hide the Dolby Vision decoders, and `dvrule=declared` (added during the session, below).
  6. A log line on `onCreate` (recreated or not) and on every configuration change with its `colorMode`.
  7. `aqa=` for `默认音质`; `loop=1` to repeat a video for the 10-minute runs; one log line with the qualities the server offered and the one picked; and, at the user's request, `banner=1`: a line at the video's top left, refreshed each second, with the HDR/SDR ratio, the window's colour mode, the colour transfer and primaries, codec, size, decoders and dropped frames.
* **Method**: `<vm-tv>` first (signed out) for item 10, then one session on `<physical-tv>` (signed in, `无痕模式` from the config file for every run, up 32 hours, thermal status 0 throughout). The user was at the panel for the eye checks and gave the go-ahead for runs above 1080p and the one ripper-off open. Runs above 1080p went under M16's guard, widened during the session to 3996- and 4096-wide layers. Frame times as in `M17.4`: 90 s and more after 30 s of settling, danmaku on.
* **What the TV reports**: API 34. The display declares Dolby Vision, HDR10, HLG and HDR10+ (`isHdr=true`), one colour mode (`NATIVE`), and **no HDR/SDR ratio** (`hdrSdrRatio not_available`), so the banner shows "n/a" there. Five Dolby Vision decoders are offered to apps, one per profile: P4 `c2.mtk.dvhe.dtr`, P5 `c2.mtk.dvhe.stn`, P8 `c2.mtk.dvhe.st`, P9 `c2.mtk.dvav.se`, P10 `c2.mtk.dvav1.10`; the vendor's codec list names more, which apps don't see. Two audio outputs: the speaker (PCM, AC-3, E-AC-3, E-AC-3 JOC) and HDMI eARC, the active one (also TrueHD, AC-4, DTS). The panel shows no HDR or Dolby Vision badge, so the user judged the mode by the picture.
* **Results by quality**:

  | Quality | Video (`<physical-tv>`) | Result |
  | :--- | :--- | :--- |
  | HDR 真彩 (125), `BV1uV4y1d7K2` | 4K HEVC Main10, `hvc1.2.4.L153`, PQ | ✅ **Plays in its real mode**: the layer is `BT2020_ITU_PQ` with HDR10 metadata on `DEVICE`, and the user saw HDR. No window call was needed |
  | 杜比视界 Profile 8 (126), `BV1NGZtBwELa` | `dvhe.08.07`, HLG base | ✅ **Plays in its real mode** on `c2.mtk.dvhe.st`; the user judged it Dolby Vision by eye |
  | 杜比视界 Profile 8.4, `BV1kX4y197P4` p2 | `dvhe.08.06`, HLG base | ✅ Real mode on `c2.mtk.dvhe.st`. With the Dolby Vision decoders hidden, its HLG base layer plays on `c2.mtk.hevc.decoder` (`BT2020_ITU_HLG`), and the user found it fine as HDR |
  | 杜比视界 Profile 5, `BV1kX4y197P4` p1 | `dvhe.05.07`, **3996 × 2160** | ✅ **Plays in its real mode** on `c2.mtk.dvhe.stn` (user: looks right) — but only past Media3's size check. Under the rule as planned it was refused |
  | HDR Vivid (129), `BV1KqfzBqEhT`, `BV1beNcz2ECq` p1 | — | **Not offered**: the server's list tops out at 125 for this TV, and the "HDR Vivid" uploads arrive as 125. Every client labels them HDR 真彩 |
  | 4K HEVC SDR, `BV1kMxM6FECM` | `hvc1.1.6.L153` | ✅ Plays |
  | HDR 真彩 at HEVC level 5.2, `BV1beNcz2ECq` p1 | `hvc1.2.4.L156`, 21 Mbps | ❌ **Refuse**: the TV's decoder declares less; Media3 played it past its check and the decoder failed after 0.4 s (`ERROR_CODE_DECODING_FAILED`). The failure screen caught it; the TV was fine |

* **Item 1, the window call**: the panel enters HDR with no window call. With `COLOR_MODE_HDR` set, every layer kept the same dataspace (video `BT2020_ITU_PQ`, Flutter's surface `V0_SRGB`), the display stayed `NATIVE`, and nothing restarted. This TV doesn't need it.
* **Item 2, the Dolby Vision rule**:
  * Bilibili's Profile 5 stream is 3996 wide. The P5 decoder declares the profile and the vendor's list allows 4096 × 2176, but Android's capabilities say the size isn't covered (`NoSupport [sizeAndRate.cover, 3996x2160]`), so Media3 calls the format "exceeds". The rule as planned ("a Dolby Vision decoder that takes the format") refused it, with `此设备没有可播放该杜比视界视频（Profile 5）的解码器，已停止播放`.
  * With `dvrule=declared` (accept a Dolby Vision decoder that declares the stream's profile), it plays: first frame 2.2 s after the open, 0 dropped, layer on `DEVICE`.
  * The refusal page, forced with `nodv=all`, shows the message on black and stops playback. The decoder still started a moment after the refusal, because `stop()` races the renderer; the build should refuse during track selection.
  * The video layer of every Dolby Vision run carries the vendor's dataspace `0x10860000` (BT.2020, sRGB transfer, limited range) and no HDR metadata, unlike HDR10's `BT2020_ITU_PQ`.
* **Item 4, audio**: 杜比全景声 arrives as `audio/eac3-joc` on `BV1NGZtBwELa` and goes to the eARC output as a direct, offloaded stream with no decoder in the app; it makes sound (user). That closes `M17.4`'s question. `BV1kX4y197P4`'s tracks are typed plain `audio/eac3` and pass through the same way; sound OK. Hi-Res is FLAC, decoded in software (`c2.android.flac.decoder`); its container gives a sample rate of 0, so Media3 marks it unsupported and plays it anyway. **A seek into the last 2 s of the FLAC track stopped playback** (`ERROR_CODE_FAILED_RUNTIME_CHECK`, an `IllegalArgumentException` in Media3's audio renderer); a seek mid-video didn't. Not tried: a track that neither decodes nor passes through.
* **Item 5, the UI over HDR**: danmaku, subtitles and the HUD are readable over HDR 真彩 and Dolby Vision (user), so step 1 of "Danmaku and the HUD over HDR video" (no window calls) is enough on this TV. No HDR/SDR ratio exists to report. 云视听小电视 wasn't compared.
* **Item 6, the load run** (`BV1NGZtBwELa`, 4K Dolby Vision, heavy danmaku, ripper on, 140 s): video 0 dropped of 3,295 at its own 30 fps, one 1.7 s stall. UI frame time p50 18.0 ms, p90 51 ms, 31 UI frames a second. Over the 16.7 ms bar, which was set at 1080p.
* **Item 7, 10 minutes each on the warm TV** (ripper on, looping, guard quiet, no error):

  | Run | Rendered | Dropped | Buffering events | UI p50 / p90 |
  | :--- | :--- | :--- | :--- | :--- |
  | HDR 真彩, 4K60 HEVC | 30,327 | 13 (0.04 %) | 85 | 14.6 / 48.5 ms |
  | 杜比视界 P8, 4K30, heavy danmaku | 15,827 | 0 | 74 | 18.5 / 46.9 ms |
  | 杜比视界 P5, 3996 × 2160 at 24 fps | 14,263 | 0 | 41 | 9.4 / 25.5 ms |

  * **Every run rebuffered often**, a few times for 1–6 s. The likely cause is the spike's buffer, not the network: Media3's buffer is capped at the app's 4 MB (`bufferBytes=4194304`, from `缓冲大小`), which is about 1.6 s at these streams' 20 Mbps, and the logged buffer sat at 0.5–2.4 s. Not confirmed by a run with a larger cap.
* **Items 8 and 9**: no custom codec selector was needed for any profile. No `colorMode` configuration change and no recreate on any HDR or Dolby Vision start. The user's look at 1080p found sync and smoothness fine. **Sleep and wake with the remote** released the decoder and brought the picture back 0.45 s after the surface returned, about 1 s after the button. **Subtitles**: the uploaded and the AI track (1,597 and 1,504 cues) both drew through `SubtitleView` (user).
* **Item 10, the ripper off** (one open each):
  * `<vm-tv>`, signed out, `BV1fiHN6zEfx`: `upos-sz-mirrorcosov` (audio) and the akamai host (video) both answered `206` with `Range: bytes=0-`; two direct requests in 45 s; 1080p played with the buffer 11–26 s ahead.
  * `<physical-tv>`, `BV1NGZtBwELa` at 1080p with heavy danmaku: every request went to `upos-sz-mirrorcosov` and got `206` — four in all, the head and the resume position of each track. No 567. 0 dropped of 4,127, first frame 2.1 s after the open.
  * **UI frame time with the ripper off: p50 9.7 ms, p90 17.8 ms**, against `M17.4`'s 10.3 ms with it on (same video, view and danmaku). So at 1080p the ripper costs about 0.6 ms a frame. Its share of the 18 ms at 4K wasn't measured; that needs a 4K open with the ripper off.
* **For `M17.6`**:
  * The Dolby Vision rule as planned refuses Bilibili's Profile 5 on this TV. Proposed: accept a Dolby Vision decoder that declares the stream's exact profile even when Android says the size isn't covered; refuse when none declares it.
  * Media3 plays a format past the decoder's declared capabilities by default, and one such stream (HEVC level 5.2) failed. Proposed: no other stream goes past the check, and the app's quality choice falls back to a stream the decoder supports.
  * The byte cap on Media3's buffer should follow the stream's bitrate, or 4K HDR rebuffers (`M17.7`).
  * The FLAC crash near the end of a track needs a fix or a guard in `M17.8`.
  * HDR Vivid can't be offered on this TV, since the server doesn't send it.
  * The `Range` fix works on both devices, so ExoPlayer with the ripper off is no longer a case to refuse.
* **Left as found**: on `<physical-tv>`, `默认画质` is 1080P 60帧 again, 首选解码格式 AVC then AV1, 多线程加速 on, `默认音质` never changed (all read back from the app's log with no config file), the config file is removed, no loggers are left running, and the TV is asleep, with adb disconnected. On `<vm-tv>`, the same. `PiliPlus TV dev` on both devices is the M17.5 spike build, which behaves as `main` without its config file.
* **Next**: `M17.5a`, added 2026-11-15 at the user's request: the thread ripper's automatic thread count measured on the TV's CPU. Then `M17.6`, the gate. Its questions and a proposal for each are under "Prepared for the start" in `M17.6` of [`PLAN.md`](./PLAN.md).

### [2026-11-15] Milestone M17 (Task `M17.5a`): The Thread Ripper on the TV's CPU — Done
* **Status**: ✅ Done. Every run has its numbers, and the gate has a proposal (below). The automatic thread count climbs to 64 only because of Media3's 4 MB byte cap. With a cap that follows the bitrate it stays at 8 at 1080p, and at 4K Dolby Vision 64 is what keeps the stream fed, because the TV's CPU, not the network, limits the ripper. Nothing shut the TV down, and the guard never fired.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M17: status, `M17.5a`, the gate's ripper and buffer proposals, `M18.5`), `docs/tv/PROGRESS.md`. No code is committed.
* **The build**: `M17.5`'s spike (the stash "M17.5 spike (final): …") with, uncommitted:
  1. A log line at each change of the automatic level, with its reason (`startup`, `startup-down`, `pressure`, `stall`, `saturated`, `pushback`, `trial-failed`), the buffer ahead, throughput and how busy the connections were.
  2. `threads=auto|N` in the config file, written through the two ripper settings (as `ripper=` does), with the values before and after in the log.
  3. `bytes=` (MB) and `secs=` for Media3's byte cap and seconds.
  4. A short line every 10 s with Media3's allocated bytes (`DefaultAllocator`), the Java heap and its limit, the bytes the ripper delivered, its current and active connections, and a log line at each seek. The stats line from `M17.5` is cut at 1,024 characters on Android, so these went into a line of their own (one rebuild).
  5. Run scripts in the stash's `tool/tv_m17_spike/`: a guarded 4-minute run with CPU per thread and a seek back near its end, the ramp step, and a summary.
* **Method**: one session on `<physical-tv>` (signed in, `无痕模式` from the config file, up two days, thermal status 0 throughout, swap already 76 % used before the first run). `BV1NGZtBwELa` (heavy danmaku) for every run, as 1080p AVC (the server's 112 for this video) and as 杜比视界 Profile 8 4K30, transparent view, `loop=1`. Each run is 4 minutes: numbers from 60 s after the open to 15 s before the seek (about 146 s), UI frame times as the median of the 10 s windows, CPU as the mean of about 13 `top -H` samples from 40 s on. One run per setting. Every 4K open went under M16's guard, with the user's go-ahead for the 4K runs and the ramp.
* **1. Automatic mode with the 4 MB cap** (the app's `缓冲大小`, as in `M17.5`):

  | Run | Level | Delivered | Buffer p50 | Rebuffers | UI p50 / p90 |
  | :--- | :--- | :--- | :--- | :--- | :--- |
  | 1080p | 16 at the open, back to 8 by 9 s; then up one step at a time from 30 s, **64 by 95 s** | 5.0 Mbps | 6.3 s | 0 | 9.8 / 24.1 ms |
  | 1080p, again | the same: **64 by 85 s** | 5.1 Mbps | 6.4 s | 0 | 9.4 / 18.7 ms |
  | 4K 杜比视界 | 16 at the open; **64 by 30 s** | 15.3 Mbps | 1.6 s | 10, 8.3 s | 18.3 / 50.3 ms |

  * Every step up was `pressure` (the buffer ahead under 6 s and not growing) or a `stall`, mostly with the connections idle (`sat=0.00`). The 4 MB cap holds about 6 s of 1080p and 2 s of 4K, so the 6 s rule fires all the time. **That's the climb the user suspected, and the cap causes it.** At 4K, the ripper's Dart worker threads used 144 % of a core and the TV had 74 % idle out of 400 %.
* **2. The cap's ceiling** (4K 杜比视界, paused after the first frame, seconds cap 600 s, binary search from 128 MB):

  | Byte cap | Media3 allocated | Java heap (limit 192 MB) | Result |
  | :--- | :--- | :--- | :--- |
  | 128 MB | 128.8 MB (72 s of video) | 147 MB | ✅ holds |
  | 256 MB | `OutOfMemoryError` at 169.6 MB | 190 MB | ❌ fails |
  | 192 MB | — | — | ❌ counted as failed: the 256 MB run ran out at 170 MB, below it |
  | 160 MB | 160.9 MB | 181 MB | ✅ holds |
  | 176 MB | `OutOfMemoryError` at 171.6 MB | 192 MB | ❌ fails |

  * **The largest cap that held is 160 MB**, with 11 MB of heap left. Media3's loader caught each `OutOfMemoryError` and playback went on after the resume and the seek, but an OOM counts as a fail. No app was killed for memory (`lowmemorykiller` never logged; the one `am_kill` was a frozen cached app, not memory). The TV's available memory fell from about 1.55 GB to 0.78–0.88 GB at each full step; total PSS was 350–400 MB. After every step, playback and the UI held after the resume and a seek back (a fresh fetch, since Media3 keeps no back buffer).
  * **While paused, the ripper delivered about 28 Mbps at 16 connections and 32 Mbps at 24**, twice the 4K stream's average of about 14.3 Mbps (128.8 MB for 72 s). The network has room; see 4.
* **3 and 4. A raised cap** (`bytes=64`, `secs=30`, standing in for a cap that follows the bitrate), automatic and fixed connection counts:

  | Run | Delivered | Buffer p50 | Rebuffers in 146 s | UI p50 / p90 | App CPU (% of a core) | TV idle (of 400 %) |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | 1080p automatic (stays at 8; 16 for a few seconds at each loop) | 5.1 Mbps | 31.0 s | 0 | 10.5 / 26.0 ms | 94 | 138 |
  | 1080p fixed 8 | 5.0 Mbps | 30.5 s | 0 | 9.7 / 18.1 ms | 96 | 151 |
  | 1080p fixed 16 | 4.9 Mbps | 31.4 s | 0 | 10.0 / 25.0 ms | 102 | 152 |
  | 1080p fixed 32 | 4.7 Mbps | 31.5 s | 0 | 10.2 / 25.3 ms | 96 | 150 |
  | 1080p fixed 64 | 4.3 Mbps | 30.8 s | 0 | 12.2 / 26.5 ms | 91 | 161 |
  | 4K automatic (64 by 21 s) | 18.3 Mbps | 14.8 s | 0 | 22.9 / 55.5 ms | 200 | 74 |
  | 4K fixed 8 | 11.6 Mbps | 1.5 s | 17, 47.5 s | 12.5 / 29.9 ms | 307 (an odd sample: binder and Media3's background thread high) | 95 |
  | 4K fixed 16 | 12.8 Mbps | 1.6 s | 12, 33.5 s | 13.8 / 32.0 ms | 162 | 60 |
  | 4K fixed 32 | 13.7 Mbps | 2.6 s | 10, 19.7 s | 15.2 / 37.0 ms | 140 | 67 |
  | 4K fixed 64 | 17.5 Mbps | 14.6 s | 0 | 22.5 / 49.2 ms | 156 | 92 |

  * **At 1080p the count barely matters**: 8 to 32 are within noise of each other, 64 costs about 2 ms at p50, and automatic mode stays at 8 once the buffer can hold 30 s. Media3's allocation was about 20 MB.
  * **At 4K only 64 connections keep up**: under 64 the ripper delivers less than the stream's 14.3 Mbps while it plays, and it rebuffers. Paused, 16 connections delivered 28 Mbps (item 2), so the limit while playing is the CPU: the TV was 60–95 % idle out of 400 % in these runs. With 64 connections the buffer fills to 15 s, and the UI pays: p50 22.5–22.9 ms. The fixed 8–32 runs' lower UI numbers are partly because the video was stalled for a third of the window, with less to decode and draw.
  * **Where the CPU goes**: the app's main thread, which runs both the UI and the ripper's proxy (the proxy runs on the root isolate, and this build has no separate UI thread), used 50–61 % of a core at 4K with the ripper on and 12 % with it off; Dart's worker threads, which do the sockets and TLS, used 38–76 %. With a 64 MB cap Media3's allocation was about 49 MB and the Java heap 66–72 MB.
  * Time to the first frame: 3.8–5.4 s at 1080p and 7.2–10.1 s at 4K with the ripper; 2.1 s and 2.9 s direct. The seek back took 3–15 s to play again, with no pattern by connection count (one seek per run, too few to compare).
* **5. The ripper off** (direct, `Range: bytes=0-`; `64`/`30` cap):
  * Every direct request got `206`, with no 567, from `upos-sz-mirrorcosov` and, for the 1080p video, `upos-hz-mirrorakam`.
  * **One connection per track is too slow on this network now**: the 4K video arrived at about 10.5 Mbps (290 MB in 220 s) against its 14.3 Mbps, and the 1080p video from the Akamai host at about 2.4 Mbps. So the 4K run was stalled for 61 s and the 1080p run for 95 s of 146 s. `M17.5`'s 1080p open with the ripper off came from `mirrorcosov` and played without a stall, so the host the app picks decides it.
  * UI p50 9.8 ms at 4K and 8.7 ms at 1080p, and the app's CPU 63 % and 52 % of a core, with the video stalled much of the time.
* **6. mpv** (optional) wasn't run: at 1080p the count made no difference on ExoPlayer, so there was no winning number to try.
* **Proposal for `M17.6`**:
  * **The thread count on TV: no change.** Automatic mode stays as upstream has it, with no fixed number and no lower start or ceiling. At 1080p it stays at 8 once Media3's buffer can hold 30 s; at 4K a lower ceiling or a fixed 32 rebuffers.
  * **Media3's buffer** (`M17.7`): 30 s, with a byte cap of 1.2 × the stream's bitrate × 30 s, at least 16 MB and at most 64 MB. That's about 64 MB for 4K Dolby Vision and 23 MB for 1080p, with the Java heap at 66–72 MB in the 64 MB runs, against a ceiling of 160 MB and an `OutOfMemoryError` at about 170 MB allocated. This is the change that stops the climb.
  * **The remaining cost is 4K's**: with 64 connections, the UI's p50 is about 22.5 ms with heavy danmaku, over the 16.7 ms bar, and 9.8 ms with the ripper off (which stalls). Most of it is the proxy's work on the UI's thread. `M18.5`'s step 3, the proxy in its own isolate, now has numbers behind it; whether it's done, and where it lands (it changes upstream's `range_proxy.dart`), is the gate's and the user's call. The other choice is to accept 4K's UI cost.
  * **The ripper-off path stays open, but not as a default**: no 567, but direct is too slow for 4K, and for 1080p from some hosts.
* **Correction to `M17.5`** (from the user during this session): the TV does show a Dolby Vision badge, "Dolby Vision Max 2", for about a second as the video starts, so it was missed before. `M17.5`'s note that the panel shows no HDR or Dolby Vision badge is wrong for Dolby Vision; whether HDR10 has a badge isn't known.
* **Limits**: one video, one network, one afternoon (about 15:30–16:55), one run per setting. The 1080p stream is about 5 Mbps, so the 1080p runs say little about a 1080p60 stream at a higher bitrate. The direct speeds are this network's at that time.
* **Left as found**: on `<physical-tv>`, `默认画质` 116, `默认音质` never set, 首选解码格式 AVC then AV1, 多线程加速 on, automatic thread count on with 8 as the fixed number (all read back from the app's log with no config file). The config file and the sampler script are removed, no loggers are left running, and the TV is asleep, with adb disconnected. `PiliPlus TV dev` on `<physical-tv>` is the M17.5a build, which behaves as `main` without its config file.
* **Next**: `M17.6`, the gate, with the proposals above.

### [2026-11-15] Milestone M17 (Task `M17.6`): Decision Gate — Go, Live Rooms Included
* **Status**: ✅ Done. Go. ExoPlayer becomes the TV's player for every video and every live room, with no setting, and lands on `main` after `M17.12`'s device pass. `M17.7` is next, starting with a live room on the TV.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap; M17: status, "Decided in `M17.6`", the bar, the rules, "not on this path", branches, `M17.6`'s result, `M17.7`–`M17.12`, the milestone's "done when" and size; `M18.5` step 3), `docs/tv/PROGRESS.md`. Markdown only: no build, no device.
* **Method**: a discussion. Each question in `M17.6`'s "Prepared for the start" was put to the user one at a time, with its proposal and the evidence from `M17.4`, `M17.5` and `M17.5a`. Every answer below is the user's own.
* **Decisions** (the details are under "Decided in `M17.6`" in [`PLAN.md`](./PLAN.md)):

  | # | Question | Proposed | The user's answer |
  | :--- | :--- | :--- | :--- |
  | 1 | Go or no-go | Go | Go |
  | 2 | Containment | The adapter | The adapter |
  | 3 | Where it lands, and the setting | No setting; `main` after `M17.12` | As proposed |
  | 4 | Which videos, and failures | Every video, no live room; failure screen, Select retries on ExoPlayer, never mpv above 1080P60 | As proposed |
  | 5 | A live room opened from a video page | The user's call: refuse, or build a player swap | First "refuse with a message"; then, after asking why live couldn't use ExoPlayer, **live rooms play on ExoPlayer too**, which makes the refusal and the swap unneeded. Hooks 2 and 3 as inserted blocks, as proposed |
  | 6 | The view | The transparent view | As proposed |
  | 7 | The thread ripper | Automatic mode unchanged; the isolate is the user's call | Automatic mode unchanged. The isolate stays in `M18.5`, decided there; 4K's UI cost is accepted for M17's landing |
  | 8 | HDR qualities | 125 and 126; the declared-profile Dolby Vision rule; Profile 8.4's HLG fallback labelled; fall back below the decoder's limits; no window call | As proposed |
  | 9 | Found in the spikes | Buffer from the bitrate (30 s, 1.2 × bitrate × 30 s, 16–64 MB); FLAC guard; refusal in track selection; own retry | **Buffer from the app's own settings**, with TV defaults 缓冲大小 100 MB and 缓冲时长 180 s, and a description of the limit below each setting's title. Follow-ups: 直播缓冲大小 gets a TV default of **64 MB** (upstream's 0 would mean 200 MB); **no clamp**, the description shows the device's heap limit; the other three fixes as proposed |
  | 10 | "Not on this path" | The first list stands | **Audio normalization comes back**, with **both presets** as Media3 audio processors (follow-up); 自定义参数 is off on ExoPlayer. The rest of the list stands |
  | 11 | Media3 version | Pin 1.11.1; look again at `M17.12` | As proposed |
  | 12 | The estimate | About 10–14 days for the build (after the answers above) | As proposed |

* **Why live rooms changed** (the user's question during the gate, "why can't it use exo as well?"): keeping live on mpv was a scope choice in the first plan, not a limit of Media3. Live streams arrive as FLV (`http_stream`) or HLS (`http_hls`), which the spikes never fed to Media3, and live has behaviour the video adapter doesn't (no seek, reconnecting, 切换路线, `stream.size`). Against that, on `main` a live room above 1080p plays on mpv's GPU path with no guard, where a 2K room panicked `<physical-tv>` (`M12_CRASH_DEBUG.md`, finding 15), and with every TV page on ExoPlayer the shared controller always holds the same kind of player. Unknown until `M17.7`'s first check: whether Media3's FLV reader takes Bilibili's HEVC live streams.
* **The buffer, by the numbers**: at the new defaults the byte cap binds before the seconds for 4K (100 MB is about 55 s of the 14.3 Mbps 杜比视界 stream in `M17.5a`) and the seconds for a 5 Mbps 1080p stream (180 s is about 110 MB, so 100 MB, about 160 s, binds first there too). `M17.5a` held 128 MB allocated with the heap at 147 MB of 192 MB, and ran out at about 170 MB. Media3 keeps no back buffer, so the setting is forward only on ExoPlayer, where mpv used it for both directions.
* **Media3 1.12.0, checked 2026-11-15** on the Media3 release page (developer.android.com/jetpack/androidx/releases/media3): not stable. Stable is 1.11.1 (2026-09-10); the latest pre-release is 1.12.0-beta01 (2026-11-11), after alpha01 (2026-10-21) and alpha02 (2026-10-26). In those notes:
  * Dolby Vision: decoder selection skips primary decoders that don't support the stream's profile; an HEVC fallback for backward-compatible Profile 7, and none to AV1 for some Profile 10 streams; track selection no longer prefers an SDR track over a supported Dolby Vision one; Profile 20 parsed and unsupported profiles rejected.
  * Nothing on MediaTek or `c2.mtk`, on the size check that refuses Bilibili's 3996-wide Profile 5 (so `M17.6`'s rule is still needed), on `Range` in `DefaultHttpDataSource`, or on FLAC near the end of a track.
  * Breaking or changed for this player: `minSdk` 24; `setLoadOnlySelectedTracks(true)` is now the default on `ProgressiveMediaSource`; `DefaultDecoderFactory`'s public constructors removed; the default buffer segment 65,520 bytes instead of 65,536.
* **What changed in the build tasks**: `M17.7` starts with live on the TV, adds the live sources, the load control from the app's settings and the normalization processors; `M17.8` takes the transparent view, the adapter's own retry and failure screen, the FLAC guard and live behaviour; `M17.9` loses the setting and the stored-quality reset and gains the player rule for every TV page, the buffer TV defaults and the settings' descriptions; `M17.10` covers the live HUD; `M17.11` loses the "setting off" tests and gains the live, buffer and normalization tests; `M17.12` adds live rooms and normalization to the device pass. The milestone's last bar item is now "off TV, the app behaves as it does today".
* **Open input** (owner: user): for `M17.7`'s first check, the TV on, its adb address in chat, and a live room or two that offers HEVC; the go-ahead before any live run above 1080p.
* **Next**: `M17.7` on `feat/tv-m17-exoplayer` from `main`, adapting from the stash "M17.5 spike (final): …".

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

### [2026-11-15] Milestone M17 (Task `M17.7`): Kotlin Media3 Bridge — Live Check, FLV HEVC Unreadable
* **Status**: ✅ Done, on `feat/tv-m17-exoplayer` (no pull request: the build lands on `main` once, after `M17.12`). The live check has its answer: Media3 1.11.1 can't read Bilibili's FLV live streams in HEVC, and the user decided those play as HLS fMP4 with HEVC. A test page in the dev build plays a video and a live room through the bridge alone, seeks, and survives Home and back on both devices. Nothing shut the TV down. `M17.8` is next.
* **Files Changed**: `[NEW] android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt` (the bridge), `TvExoRules.kt` (the pure rules, for `M17.11`'s JVM tests), `TvExoLoadControl.kt`, `TvExoAudio.kt` (the two normalization processors), `android/app/src/main/res/xml/network_security_config.xml` (cleartext to the ripper's loopback only), `lib/tv/tv_exo_test_page.dart` (the dev build's test page); `[MODIFY] android/app/build.gradle.kts` (`media3-exoplayer` and `media3-exoplayer-hls` 1.11.1), `AndroidManifest.xml` (the network config), `TvBridge.kt` (one line registering the bridge), `lib/tv/tv_platform.dart` (opens the test page when the dev build is launched for it), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **From the spike**: adapted from the stash "M17.5a spike: …" (applied by its hash, never popped or dropped). Its config file, forced failures, debug banner, extra logging and run scripts aren't committed, and its hooks in upstream files are left for `M17.8`–`M17.9`. `MainActivity.kt` is unchanged: Flutter's surface is made see-through while the app runs, as `M17.4` found possible.
* **The bridge** (`com.example.piliplus/tv_exo`):
  * **Renderer**: Media3's default codec selector, no decoder fallback, no placeholder surface (the decoder goes with the surface), audio focus and the wake lock left with Dart, no frame-rate request, no tunneling.
  * **Formats, decided in track selection**: a Dolby Vision stream is accepted when a Dolby Vision decoder declares its exact profile, even past Android's size check; Profile 8 without one may play its HEVC base layer (reported as HLG); any other Dolby Vision stream, and any stream Media3 calls "exceeds capabilities", is reported unsupported, so no decoder ever starts for it. When no video track is selected the bridge stops and sends an `unsupported` error. `supports` answers the same rule for a list of streams (`yes`, `dolbyVision`, `baseLayer`, `no`), and `decoders` lists each video decoder with what it declares, for the quality list (`M17.9`) and 播放信息 (`M17.10`).
  * **Sources**: a video's two tracks merged; a live room as FLV (progressive) or HLS, starting at the live edge. A direct video request from byte 0 carries `Range: bytes=0-`; the ripper's loopback URLs and live streams go out as Media3 makes them.
  * **Buffer**: `TvExoLoadControl` takes a byte cap and a time cap at each open, so one player can play a video and then a live room with their own settings (`DefaultLoadControl` fixes its sizes when it's built). Bytes before time, forward only, no clamp, zero or less meaning no cap. `heapLimit` returns `Runtime.maxMemory()` (192 MB on both devices).
  * **Audio normalization**: `TvExoLoudnessProcessor` (one gain from Bilibili's measured loudness, a limiter at the true-peak target) and `TvExoDynamicNormalizer` (gain per frame toward a target RMS, smoothed, with a limiter), both adapted from loneshu7/PiliPlusPlus (GPL-3.0, commit `5bdf4bfd6`, `AudioNormalizationProcessor.kt`). They sit in the audio sink for the player's life and pass audio through until Dart sets a preset; passthrough tracks never reach them. The limiter reads sample peaks, not oversampled true peaks.
  * **Events**: `state`, `position` (position, buffered, duration, live; every 250 ms while it changes), `videoSize`, `videoFormat` (codecs, size, frame rate, HDR type, Dolby Vision profile, decoder), `audioFormat`, `firstFrame`, `dropped`, `frameRate` (measured from the decoder's output every 2 s), `tracks`, and `error` with a kind (`http`, `network`, `behindLiveWindow`, `format`, `decoder`, `audio`, `unsupported`, `other`) and whether it's worth a retry. Every event carries the open's generation.
  * **Surface**: a `SurfaceView` under Flutter's view at the rect Dart sends, and `setTransparent` switching Flutter's surface while the app runs. The player outlives a lost surface.
* **The test page**: only in `PiliPlus TV dev`, opened with `--es tv_exo_test '<spec>'` at launch. It fetches the play URLs with the app's own HTTP code and calls the channel directly. It caps every stream at 1920 × 1080 in track selection, and asks as a signed-out viewer unless `signedIn=1`. It never sends a heartbeat or a room entry.
* **The live check** (room 53428, landscape; every stream capped at 1080p, and a guard that stops the dev app on `hwRender:0` or a stream over 1080p, which never fired):

  | Source | `<vm-tv>`, signed out (超清 1280 × 720 30 fps; AV1 蓝光) | `<physical-tv>`, signed in (原画 1920 × 1080 60 fps) |
  | :--- | :--- | :--- |
  | FLV H.264 | Plays (software GPU; first frame 4.2 s) | Plays: `c2.mtk.avc`, 0.8 s at 超清; 原画 measured 60.0 fps, 0 dropped |
  | FLV HEVC | **Fails**: `Video format not supported: 12` | **Fails** the same way, at 超清 and 原画, before any decoder starts |
  | HLS TS H.264 | No result: the CDN host returned 404 or hung on the playlist, from the Mac too | No result: connection timeout on the same host |
  | HLS TS HEVC | Plays (first frame 20 s: a slow host) | Plays at 超清: `c2.mtk.hevc`, 6.4 s. 原画: the host timed out |
  | HLS fMP4 H.264 | Plays, 2.2 s | Plays: `c2.mtk.avc`; 原画 1080p 60.0 fps |
  | HLS fMP4 HEVC | Plays, 0.9 s | Plays: `c2.mtk.hevc`; 原画 1080p 60.0 fps (first frame 2.5 s), 蓝光 1080p 30.0 fps (0.6 s), 超清 720p 30.0 fps |
  | HLS fMP4 AV1 (蓝光) | Plays, 1.9 s | Plays: `c2.mtk.av1`, 1920 × 1080, 2.7 s |

  On `<physical-tv>` every stream that played logged `hwRender:1, secure:0, gdec:0`, and its video layer was composed `DEVICE` (Flutter's see-through layer above it is `CLIENT`). The user's Chrome showed the same room's 原画 as 1920 × 1080 60 fps HEVC fMP4 and 蓝光 as 30 fps, which the measured rates match.
* **Why FLV HEVC fails**: Media3 1.11.1's `VideoTagPayloadReader` accepts only FLV video codec ID 7 (AVC) and throws for anything else; Bilibili's HEVC FLV is codec ID 12. Read from the library's bytecode before the runs, then seen on both devices. **Decided** (the user, 2026-11-15): such a stream plays as HLS fMP4 with HEVC at the same quality, which played every codec on both devices and started fastest.
* **Found**: upstream sends the live play-URL request with the heartbeat account, so with `无痕模式` on (or the test page's anonymous default) a live room only gets signed-out qualities: 超清 for H.264 and HEVC, 蓝光 in AV1. The first `<physical-tv>` runs got 超清 for that reason; the user then allowed signed-in runs. Live FLV and fMP4 carry no frame rate (Media3 reports -1), hence the measured `frameRate` event.
* **The video** (`<physical-tv>`, `BV1fiHN6zEfx` 1080P 高清 H.264, direct with `Range: bytes=0-` and through the ripper): first frame in 0.7 s direct and 0.8 s through the ripper; an automatic seek to 2:00, Left and Right seeks, and Select pause and play all worked. Home took the surface away and paused, and back bound a new surface and resumed from the same position on a new decoder. Three decoder starts per run, each `hwRender:1, gdec:0`, layer `DEVICE`; 4 and 2 frames dropped in all.
* **Fixed during the runs**: `LoadControl`'s default `onPrepared` throws in 1.11.1 unless overridden (the first open failed with `onPrepared not implemented`).
* **Not checked on a device yet**: the Dolby Vision rule and `supports` against HDR streams, the normalization processors by ear, and the buffer caps at the new TV defaults; `M17.8`–`M17.12` exercise them.
* **The user's questions, and what was decided** (2026-11-15):
  * "If the quality served is not the quality asked, how do users know?" Upstream already labels a live room's quality with what the server served. Agreed for `M17.9` and `M17.10`: the label adds the decoded size and frame rate (for example "原画 · 1080P60"), and 播放信息 shows codecs, size and frame rate, audio, decoder, HDR type, container and stream host, as Chrome's panel does.
  * "Beside quality switch, does it make sense to have a format switch, for video and live? Audio as well?" The TV HUD already has all three: 解码格式 and 音质 for videos, 切换路线 (protocol, container, codec and host) for live rooms. Agreed for `M17.10`: no new switches; 解码格式 lists only what the decoders declare and labels 杜比视界's path, 切换路线 shows FLV HEVC as "HEVC (fMP4)" and leads with the codec, and 音质 says which tracks pass through unnormalized. Live rooms have one audio track, so no audio switch there.
* **Device state at the end**: the dev app on both devices is this build; it was stopped, nothing was left in its files folder, `<physical-tv>` was put to sleep and disconnected, and `<vm-tv>` was synced and shut down.
* **Next**: `M17.8`, the Dart player and view, on the same branch.

### [2026-11-16] Milestone M17 (Task `M17.8`): Dart Player and View — Done
* **Status**: ✅ Done, on `feat/tv-m17-exoplayer`. With the hooks applied by hand, a video plays through `PlPlayerController` with danmaku, subtitles, seeking and the time bar right, and a live room plays with its danmaku, on `<physical-tv>` and `<vm-tv>`. Every run was at 1080p or lower, and nothing shut the TV down. `M17.9` is next.
* **Files Changed**: `[NEW] lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_view.dart`, `lib/tv/tv_exo_subtitles.dart`, `lib/tv/tv_exo_live_source.dart`; `[MODIFY] android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt` (a `loading` event, `setVideoEnabled`), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. `MainActivity.kt` is unchanged: Flutter's surface is switched while the app runs (`M17.4`, `M17.7`), so its two overrides aren't needed.
* **From the spike**: the adapter is adapted from the stash "M17.5a spike: …" (read by its hash, never popped or dropped). Its config file, 无痕模式 switch, banner, frame log, forced failures and refusals are left out, and its hooks in upstream files belong to `M17.9`.
* **The adapter** (`TvExoPlayer extends PlatformPlayer implements NativePlayer`, no `noSuchMethod`):
  * `create()` makes it, and a failure throws, so mpv is never made in its place. `videoControllerOf` and `TvExoView.of` are the other two hooks' entry points. One bridge player serves one adapter at a time; open generations are counted across players, so a late event never lands on a later open.
  * `open` splits the `edl://` string, or takes a live room's single URL; live is read from `PlPlayerController.isLive`, HLS from the `.m3u8` path. The buffer comes from 缓冲大小 and 缓冲时长, or 直播缓冲大小 (0 is twice 缓冲大小) and 直播缓冲时长 (0 is no limit), with no clamp. `stream.size`, `videoParams`, `audioParams` and `track` are filled from Media3's events; `demuxer-cache-idle`, `hwdec-current` and `volume` are answered; `file-local-options/vid` turns the video track off and on for 听视频; the other mpv properties, commands and screenshots do nothing.
  * **State as mpv reports it**: play and pause show at once, before the bridge confirms them; a live room has no duration, and when its stream ends it reconnects instead of completing. `TvExoFacts` holds what Media3 reports (codecs, size, measured frame rate, HDR type, decoder, audio, dropped frames, first frame, host) for `M17.10`.
  * **Retries and the failure screen**: a network error (`http`, `network`, `behindLiveWindow`) is retried at the position playback stopped: 3 times for a video (after 4, 6 and 10 s), 5 for a live room (4 s each, 1 s after a stream ends). A stream that reaches READY earns a fresh budget. A video's error also carries upstream's text (`Failed to open …`), so its own retry and toast run, and its reopen counts as one of the tries. A live room's doesn't, since upstream retries those every 3 s with no limit. After the last try, or at once for any other kind, the failure screen shows the reason over a black box with "按确认键重试". The player is then neither playing nor buffering, so upstream's spinner doesn't draw over it, and the error text starts with "Cannot open", which upstream ignores. Select reaches the adapter's `play` through upstream's toggle and reopens on ExoPlayer with a fresh budget.
  * **Hi-Res FLAC**: a seek into the last 3 s of a FLAC track lands 3 s before the end (`M17.5` saw a failure in the last 2 s; the extra second covers an audio track a little shorter than the video).
  * **Normalization**: from `Pref.audioNormalization` and the filter upstream builds for mpv, which carries the video's `Volume`. 预设 loudnorm is one gain, the preset's −16 LUFS minus the measured loudness, under a limiter at its −1.5 dB; with no measurement it follows 备用归一化 (预设 dynaudnorm, or off). 预设 dynaudnorm takes the preset's numbers (frame 250 ms, window 5, target 0.9, peak 0.5, gain up to 10). 禁用 and 自定义参数 are off, and so are live rooms, which mpv doesn't normalize either. Not judged by ear yet (`M17.12`).
  * **Subtitles**: `memory://` text, a file or a URL, parsed as WebVTT (also comma decimals, cue ids and settings, `NOTE`/`STYLE`/`REGION` blocks, tags and entities, overlapping cues), looked up by position with a binary search and fed to `state.subtitle`, so upstream's `SubtitleView` and its settings draw them.
* **The view** (`TvExoView`): Flutter's surface turns see-through when the first view mounts and opaque when the last one goes, the hole is cleared at the fitted rect, and the rect is sent to the bridge after each frame and every 500 ms. 拉伸, 自动, 限制, 4:3 and 16:9 are drawn; 裁剪, 等宽, 等高 and 原始 would need the `SurfaceView` clipped, so they fall back to 自动 here, and `M17.10` hides them in 画面比例. The area around the hole is painted with the player's fill colour.
* **The live source rule** (`TvExoLiveSource.resolve`): a choice of FLV with HEVC becomes HLS fMP4 with HEVC, the same quality first; any other choice is kept; with no HLS fMP4 HEVC stream it returns null and the caller's choice stands, so the failure screen says why. `M17.9` hooks it into `initLiveUrl`.
* **Method**: one `-Pdev` release build, both ABIs, with the hooks applied by hand and not committed: the player and video controller in `_initPlayer`, the view before `Transform.flip`, the live source rule in `initLiveUrl`, plus, for the runs only, 无痕模式 forced for every process, streams capped at 1920 × 1080 in track selection, and a forced failure read from a file in the dev app's files folder. Logcat was streamed to a file from the start of each run.
* **`<vm-tv>`** (signed out):
  * `BV1fiHN6zEfx` 1080p through the ripper: first frame 1.4 s on the emulator's H.264 decoder; danmaku; Left and Right seeks; the time bar at 00:55 of 05:31 with the buffered part; Select pause and play.
  * `BV1kMxM6FECM` with heavy danmaku plays; no subtitles are offered to a signed-out account.
  * Room 53428 opened over the video page plays on the same player: FLV H.264 720p, first frame 3.8 s, buffer 8 MB with no time cap.
  * Forced network failure (the video's URL pointed at a closed port): tries at +3 s (upstream's), +6 s (the adapter's) and +3 s (upstream's again, past its 10 s throttle), then the failure screen with no spinner. Select reopened on ExoPlayer with a fresh budget.
  * Forced refusal (a 1-pixel cap): refused during track selection, no decoder started, the failure screen at once, no retry.
  * Home and back: the surface went and came back, the decoder restarted on it, and the video played on.
* **`<physical-tv>`** (signed in, 无痕模式 forced; awake, media service answering in 0.05 s at the start and 0.06 s at the end):
  * `BV1kMxM6FECM` 1080p H.264: `c2.mtk.avc.decoder`, `hwRender:1, gdec:0`, first frame 3.9 s at the saved position. The video's `SurfaceView` is `DEVICE`; Flutter's surface and the window are `CLIENT` above it, as in `M17.7`.
  * Subtitles: 中文 from the HUD's 字幕 list, 1,597 cues (the count `M17.5` saw), drawn by upstream's `SubtitleView`, and they followed a seek back.
  * A live room over a video page: room 53428 played FLV H.264 720p on `c2.mtk.avc` (first frame 4.3 s), then went offline at midnight (upstream's 当前直播间未开播 dialog); room 545068 then played the same way (first frame 1.5 s) with its danmaku over it. Back went to split view, where the hole followed the smaller box with no decoder restart and the chat was busy, and Back again went to the video page, which reopened its own video at 0:57 on the same player.
* **Found and fixed during the runs**: a live room opened over a playing video got no danmaku until play was toggled by hand. Upstream pauses the old media before the new open; the bridge's "paused" event came back after the open had changed the generation and was dropped, so the adapter never reported "not playing", and the live page, which starts its danmaku on "playing", never heard a change. The adapter now reports play and pause at once and sets the state at each open, as mpv's properties change; afterwards the log shows playing go false and then true at the live open, and danmaku came without a toggle. Also, Media3 reports a first frame after each seek, so `TvExoFacts` keeps only the first one after the open.
* **Not checked yet**: sync by eye; normalization by ear; an HLS live room through `PlPlayerController` (the HEVC rule only runs when FLV HEVC is picked, and with 无痕模式 the rooms offered H.264 first); the bridge's `setVideoEnabled` (听视频) on a device; a stream past 1080p, which waits for the user's go-ahead; and the Dolby Vision refusal text on a real stream.
* **Left as found**: the hooks are reverted; they and the scratch checks are kept outside the repository for `M17.9` and `M17.11`. `PiliPlus TV dev` on both devices is this test build, which forces 无痕模式 and the 1080p cap. It was stopped with nothing left in its files folder; `<physical-tv>` is asleep and disconnected; `<vm-tv>` was synced and shut down. No setting was changed on either device.
* **Next**: `M17.9`, the hooks, the player rule, the TV defaults and the fail-closed rules.

### [2026-11-16] Milestone M17 (Task `M17.9`): Hooks, Player Rule, TV Defaults and Fail-Closed Rules — Done
* **Status**: ✅ Done, on `feat/tv-m17-exoplayer`, checked on `<vm-tv>` at 1080p and below. On TV every player `PlPlayerController` makes is ExoPlayer, for videos and live rooms, and nothing there reaches mpv. **The `<physical-tv>` check waits for the user** (held for later on 2026-11-16). **音量均衡's mapping on ExoPlayer waits for the user's answer** (below). `M17.10` is next.
* **Files Changed**: `[NEW] lib/tv/tv_exo_qualities.dart` (the quality list), `lib/tv/tv_exo_settings.dart` (the settings' descriptions on TV), `test/tv_exo_hooks_test.dart`; `[MODIFY] lib/plugin/pl_player/controller.dart`, `lib/plugin/pl_player/view/view.dart`, `lib/pages/video/controller.dart`, `lib/pages/live_room/controller.dart`, `lib/pages/setting/models/video_settings.dart`, `lib/pages/setting/models/play_settings.dart` (the hooks), `lib/tv/tv_exo_player.dart` (fail-closed creation, dispose, the placeholder loudness), `lib/tv/tv_exo_live_source.dart` (`onTv`), `lib/tv/tv_platform.dart` (the defaults, the heap limit read at start-up), `android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt` (`displayHdr`), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The hooks**: started from `M17.8`'s by-hand patch without its test-only parts (forced 无痕模式, the 1080p cap, `TvExoPlayer.log`, the forced-failure file). Each is an inserted block or line behind `TvPlatform.isTv`, or behind a helper in `lib/tv/` that answers null off TV, with upstream's own lines after it unchanged (`M17.6`, decision 6). `_initPlayer` makes the ExoPlayer, sets its volume, video controller and headers, starts upstream's listeners and returns before mpv's options. The other hooks are the view before `Transform.flip`, the live source rule in `initLiveUrl`, the quality list after the video's play-URL response, and the descriptions.
* **Fail closed**: `TvExoPlayer.create()` never throws now; if the bridge can't make its Media3 player, each open ends on the failure screen and Select tries the bridge again. Retries and the failure screen are `M17.8`'s.
* **The quality list** (videos): the streams go to the bridge's `supports` (the renderer's own rule) and the display's HDR types to `displayHdr`. A stream that can't play is taken out, so upstream's `findTargetVideo` falls back to the next quality, the row is greyed as "…（此设备不支持）", and 解码格式 drops the codec. 杜比视界 needs a display reporting Dolby Vision; Profile 8.4 on its base layer needs HLG and is labelled "杜比视界（HLG）"; HDR 真彩 and HDR Vivid need HDR10, HLG or HDR10+. `<physical-tv>` reports all four (`M12.1`). Live rooms' streams carry no size until they open, so their list stays as served and a stream past its decoder ends on the failure screen.
* **TV defaults**: 缓冲大小 100 MB, 缓冲时长 180 s, 直播缓冲大小 64 MB (doubles, as `Pref` reads them). On TV the buffer descriptions describe ExoPlayer's forward buffer with the device's heap limit, and 音量均衡's says 自定义参数 is off and 杜比全景声 and E-AC-3 pass through unnormalized.
* **Found and fixed**:
  * `M17.8`'s `dispose` never reached the bridge: it stopped being the bridge's owner before sending `dispose`, and only the owner's calls are sent. On `<vm-tv>`, after the video page closed, Media3 kept loading from the closed ripper proxy every 5 s for 77 s, until a live room made a new player. Now the bridge logs `released` as the page closes, with no load error after it.
  * Bilibili sends `measured_i: 0.001` (with LRA and TP the same) for a video it never measured, for example av10000000. Upstream's `Volume.format` turns it into a measurement of 0, so 预设 loudnorm would cut the sound by about 16 dB, on mpv too. The adapter now reads only a negative measurement and otherwise follows 备用归一化. Upstream's mpv path is unchanged.
* **`<vm-tv>`** (signed out; `-Pdev` release, both ABIs, logcat streamed to a file):
  * `BV1fiHN6zEfx` 1080p H.264 through the ripper: plays on ExoPlayer (goldfish, first frame 1.5 s) with danmaku. Nothing was taken out of its quality list (signed out, 1080p and below).
  * 音视频设置: the defaults were seeded into the dev app's unset keys (100 MB, 180 s, 64 MB, 不限制), and each buffer row shows "ExoPlayer 的缓冲占用 Java 堆，本机上限 192 MB". 播放器设置: 音量均衡 shows its note.
  * Room 545068 plays (FLV H.264 720p, first frame 1.4 s) with its chat; opened over a playing video it plays on the same player, and Back reopened the video on it.
  * After the dispose fix: closing the video page releases Media3 at once.
  * At the end the dev app was stopped, the emulator synced and shut down. No setting was changed by hand.
* **音量均衡** (the user's two additions, 2026-11-16):
  * **The name**: the setting is already titled 音量均衡 in the app (upstream's title, `play_settings.dart`), as is its dialog; only `PLAN.md` said 音频归一化, now changed. Two code comments in upstream's `audio_normalization.dart` say 音频归一化; they're upstream's and not shown, so they stay.
  * **What the play-URL carries**: `/x/player/wbi/playurl` sends `volume` only when the request has `voice_balance=1`, which the app sends while 音量均衡 isn't 禁用. Signed out, 48 of 48 videos had it (40 from 热门, the four HDR, Dolby Vision, FLAC and HEVC test videos, and four from 2009–2017), each with `multi_scene_args` = `normal_target_i` −14, `high_dynamic_target_i` −24, `undersized_target_i` −28, and `target_i` −14, `target_tp` −1. One old video carried the 0.001 placeholder. 番剧 wasn't checked.
  * **The official web player** (its script, `core.a3c25289.js`): 标准 is a gain of `normal_target_i − measured_i` dB, 高动态 of `high_dynamic_target_i − measured_i` dB, one Web Audio gain with no limiter or compressor; 关闭 is the default. It offers nothing when `measured_i` is below `undersized_target_i` (−28 LUFS) or `volume` is missing, and a remote rollout flag can turn it off, which explains videos that seemed not to offer it. So 高动态 isn't another algorithm: it aims 10 dB lower, so quiet videos aren't boosted into clipping, and the range inside a video is the same in both.
  * **Proposed, not built**: on TV, 音量均衡 offers 标准 / 高动态 / 关闭 as the official player does, each a single gain toward −14 or −24 LUFS from Bilibili's measurement under the bridge's true-peak limiter, nothing when the measurement is missing, a placeholder or below −28, and no fallback by default. It changes the setting's options, so it waits for the user.
* **Noticed, not changed**:
  * The audio page and other TV pages that make their own mpv player read 缓冲大小 for mpv's forward and back buffer, so they now get 100 MB each way (native memory, not the Java heap; audio is limited forward by 180 s, but the back buffer can grow over a long listen).
  * Other 音视频设置 rows still describe mpv's options on TV (自动同步, 视频同步, 硬件解码 and the like); they do nothing on ExoPlayer. For `M17.10` or later.
* **Next**: the user's answer on 音量均衡, the `<physical-tv>` check of `M17.9` when the user wants it, and `M17.10`.

### [2026-11-16] Milestone M17 (Task `M17.9`): 音量均衡 as 关闭 / 标准 / 高动态 / 动态压缩 / 自定义
* **Status**: ✅ Done on TV, on `feat/tv-m17-exoplayer`, checked on `<vm-tv>`; how it sounds waits for the `<physical-tv>` check (`M17.12` judges by ear).
* **Decided** (the user, 2026-11-16, after the research in the entry above): on TV, 音量均衡 offers 关闭 / 标准 (-14 LUFS) / 高动态 (-24 LUFS) / 动态压缩, and 自定义 stays (the user, while it was being built).
* **Files Changed**: `lib/tv/tv_exo_settings.dart` (the TV dialog and description), `lib/tv/tv_exo_player.dart` (the mapping), `lib/pages/setting/models/play_settings.dart` (the dialog hook; the description hook now returns TV's text whole), `android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt` (logs the normalization it's given), `test/tv_exo_hooks_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **How each maps on ExoPlayer**:
  * **标准 / 高动态**: one gain, −14 or −24 LUFS minus the video's measured loudness, as Bilibili's web player applies it, here under the bridge's limiter at −1 dBTP (Bilibili's `target_tp`; the web player has none). Nothing for a video with no measurement, the 0.001 placeholder, or one measured below −28 LUFS (Bilibili's `undersized_target_i`), and no fallback, as on the web player. Stored as `loudnorm=I=-14:LRA=11:TP=-1` and `loudnorm=I=-24:LRA=11:TP=-1`, which mpv reads as 自定义参数 the same way, so a settings backup restored on a phone still makes sense.
  * **动态压缩**: upstream's 预设 dynaudnorm (stored `'1'`), the dynamic normalizer with the preset's numbers; it needs no measurement.
  * **自定义**: a filter string, as upstream's 自定义参数. On ExoPlayer a `loudnorm=…` string is one gain toward its `I` with `TP` as the ceiling (ffmpeg's defaults, −24 and −2, where it gives none), under the same rules as 标准; a `dynaudnorm=…` string is the dynamic normalizer with its `f`, `g`, `r`, `p` and `m`; anything else plays unbalanced. A bare `loudnorm` gets no measurement from upstream's filter builder (its pattern needs `loudnorm=`), so it does nothing, on mpv as well.
  * **Values stored before**: 预设 loudnorm (`'2'`) plays as before (−16 LUFS, with 备用归一化) and its description says to pick again. Live rooms and passthrough tracks (杜比全景声, E-AC-3) aren't balanced.
* **The dialog on TV**: upstream's `SelectDialog` with each option's effect under it, and for 自定义 a text box that starts from the stored string (or 标准's). No fallback prompt. Off TV, upstream's dialog is unchanged.
* **`<vm-tv>`** (signed out): the dialog opens and moves with the D-pad; 标准 picked, `BV1fiHN6zEfx` played with `normalization {mode=loudness, gainDb=5.4, ceilingDb=-1.0}`, which is −14 − (−19.4), the loudness the play-URL API returned for it; the 自定义 box opened and was cancelled; 音量均衡 was set back to 关闭. A key sequence landed on 自动播放 once and switched it off; it was switched back on at once and checked. The dev app was stopped and the emulator synced and shut down.
* **Found during the build**: a dialog shown with Flutter's own `material.dart` has no localizations in this app, which uses its own `material_ui` package; the TV dialog uses `material_ui`.

### [2026-11-16] Milestone M17 (Task `M17.9`): The `<physical-tv>` Check; 4K by the Decoder's Declared Ranges
* **Status**: ✅ Done. Every path of `M17.9` played on `<physical-tv>`. One false refusal was found and fixed with the user's go-ahead: 4K rows 3996 pixels wide were offered as unsupported. Nothing shut the TV down, and the guard never fired.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt` (`withinDeclared`), `TvExoRules.kt` (`videoFormatSupport` takes it), `docs/tv/PLAN.md` (`M17.9`'s result, two additions to `M17.10`), `docs/tv/PROGRESS.md`.
* **Method**: the user asked for the check (2026-11-16) and chose, when asked: play signed in, with history written to the account; play 4K HDR and Dolby Vision after a 1080p run; switch 音量均衡 themselves and report by ear. `-Pdev` release build of `dbf4b7290`, then of this commit, both ABIs. A scratch guard streamed logcat to a file and would have force-stopped the dev app on `hwRender:0` with the dev app on top, or on 200 `Detile` lines in 5 s. The TV was in its screensaver at the start and was woken with `KEYCODE_WAKEUP`.
* **Runs** (each on the video plane: `hwRender:1, gdec:0`, the video layer `DEVICE`):

  | Run | Stream | Result |
  | :--- | :--- | :--- |
  | `BV1fiHN6zEfx`, 1080P 60帧 | H.264 1920 × 1080 | `c2.mtk.avc.decoder`, first frame 4.2 s |
  | `BV1kX4y197P4` p1, 杜比视界 (the user's pick) | `dvhe.05.07` 3996 × 2160 (Profile 5) | `c2.mtk.dvhe.stn.decoder`, first frame 3.9 s; the user saw "Dolby Vision Max 2". The track logged `media3=3 decided=4`: Media3's "exceeds", accepted by the Dolby Vision rule |
  | Same, 杜比全景声 (the user's pick) | `ec-3` | Passes through; the user saw the Dolby Atmos badge |
  | Same, 4K 超高清, after the fix (the user's pick) | `avc1.640033` 3996 × 2160 @ 24.39 | `c2.mtk.avc.decoder`, first frame 2.9 s, `media3=3 decided=4` |
  | `BV1fiHN6zEfx` with the 4K default | `avc1.640034` 3840 × 2160 | `c2.mtk.avc.decoder`; used for the listening |
  | Room 545068, 原画 | FLV H.264 1920 × 1080 | `c2.mtk.avc.decoder`, first frame 1.3 s; not balanced, as designed |
  | Same, 切换路线 → FLV HEVC (the user's pick) | Opened as HLS fMP4 `hvc1.1.6.L150.90` 1920 × 1080 | `c2.mtk.hevc.decoder`, first frame 1.5 s: the live source rule works through `initLiveUrl` |

* **The quality list on `BV1kX4y197P4` p1** (read by the user): 杜比视界, 4K 超高清（此设备不支持）, 1080P 高码率, 1080P 高清, 720P 准高清, 480P 标清, 360P 流畅. 杜比视界 has no "（HLG）", since a Dolby Vision decoder declares Profile 5 and the display reports Dolby Vision.
* **Why 4K was refused, and the fix**: Media3 logged `NoSupport [sizeAndRate.cover, 3996x2160@24.39]` for `c2.mtk.avc`, `c2.mtk.hevc` and `c2.mtk.av1`. On API 29+ Media3 asks the decoder's performance points, and these decoders list one, 3840 × 2160 @ 60, which can't cover a 3996-wide frame, though they declare sizes up to 4096 × 2304 and 60 fps at 4K (`M12.1`'s dump). The user agreed (2026-11-16) to judge by declared ranges instead: when Media3 says "exceeds", a non-Dolby-Vision stream is accepted if a hardware decoder declares its profile at its level or higher, and Android's declared size (aligned up, as Media3 aligns) and frame-rate ranges take it (`areSizeAndRateSupported`, without performance points). After the fix the bridge logged `declared … 3996x2160@24.39 by c2.mtk.avc.decoder` (and HEVC, AV1), the row was offered, and it played. HEVC level 5.2, which failed on this decoder in `M17.5`, is still refused by the level check.
* **音量均衡 by ear** (the user, on `BV1fiHN6zEfx`, measured −19.4 LUFS): 标准 had `gainDb=5.4` and 高动态 `gainDb=-4.6`, both with the ceiling at −1 dB; 动态压缩 the preset's normalizer. The user: "高动态 sounds much quieter than 标准 on average"; "动态压缩 is somewhat similar to 标准, but bgm seems to be louder, especially when the host is not talking". Both are expected: the two levels are one gain each, 10 dB apart; dynaudnorm lifts what's quiet toward its target, and the preset adapts over about 1.25 s (`g=5` at 250 ms frames). A longer window through 自定义 (for example `g=15`) reacts more slowly. The preset was not changed.
* **Added to `M17.10`** (the user, 2026-11-16): a 音量均衡 entry in the HUD that applies at once (the bridge's `setNormalization` reaches the audio processors on the next buffer); and a heading for 切换路线's first section, the FLV streams, which has none, so FLV HEVC couldn't be told apart.
* **Asked, not decided** (the user, 2026-11-16): whether users could choose to try a stream past what the decoder declares (8K, for example), if a failure can be caught. Answered: Media3 can be made to try, and a decoder or codec-service failure reaches the adapter as an error and ends on the failure screen, as `M17.5`'s level-5.2 stream did; what no app can catch is a kernel or driver hang, which shut this TV down on mpv's GPU path in M12. Proposed: a one-try choice on a greyed row behind a confirmation, with no retry, after a guarded test on this TV with the user's go-ahead (an 8K video and a level-5.2 stream), as its own task.
* **Device state** (the user asked to wrap up): `PiliPlus TV dev` on `<physical-tv>` is this build. 默认画质 read 1080P 60帧 in 音视频设置, so the 4K pick had stayed in memory and needed no reset; 默认音质 reads 杜比全景声 and was left, as the user didn't ask; 音量均衡 is what the user last chose. The dev app was stopped, the TV put to sleep (`mWakefulness=Asleep`), and adb disconnected. The guard and its logcat stream were stopped.

### [2026-11-16] Milestone M17 (Planning): `M17.10` Says Why a Quality Can't Play
* **Status**: 📝 Planned. After `M17.9`'s run the user found "（此设备不支持）" not good enough, asked for ideas, and took all six (2026-11-16). They're in `M17.10` in [`PLAN.md`](./PLAN.md): the reason in the row, a detail line, judging per codec, a toast when the app falls back, "仍要尝试" on a greyed row, and "降低画质" on the failure screen. The bridge's `supports` will return a reason with each refusal.
* **A condition on "仍要尝试"**: a guarded `<physical-tv>` run with the user's go-ahead first tries an 8K video and the HEVC level 5.2 stream that failed in `M17.5`. If either does worse than fail cleanly, the idea is dropped and the result goes to the user.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

### [2026-11-16] Milestone M17 (Task `M17.10`): HUD Capabilities and 播放信息; Why a Quality Can't Play — Done on `<vm-tv>`
* **Status**: ✅ Done, on `feat/tv-m17-exoplayer`, checked on `<vm-tv>`. **The `<physical-tv>` check waits for the user**, and so does the guarded run with an 8K video and `BV1beNcz2ECq` p1 that 仍要尝试 needs before it's turned on; until then it's built and off. `M17.11` is next.
* **Files Changed**: `[NEW] lib/tv/tv_hud_exo.dart` (the HUD's ExoPlayer lists), `lib/tv/tv_exo_support.dart` (the reasons in words), `lib/tv/tv_exo_hud_text.dart` (the HUD's words, for tests); `[MODIFY] lib/tv/tv_hud_actions.dart`, `tv_player_hud.dart`, `tv_hud_menu.dart`, `tv_exo_qualities.dart`, `tv_exo_player.dart`, `tv_exo_view.dart`, `tv_exo_settings.dart`, `android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt`, `TvExoRules.kt`; hooks in `lib/pages/video/widgets/header_control.dart`, `lib/http/video.dart`, `lib/plugin/pl_player/controller.dart` and `lib/pages/video/controller.dart`; `test/tv_exo_hooks_test.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What changed** (details in `M17.10`'s result in [`PLAN.md`](./PLAN.md)): on ExoPlayer 超分辨率 and 播放器音量 hide, 画面比例 offers the five fits a `SurfaceView` shows, and 完整设置 drops 超分辨率, 播放器音量 and the flips. 画质, 解码格式, 音质 and 播放信息 open TV lists that say what plays and why a quality or codec can't, with one set of words from the bridge's reasons; the quality label adds the decoded height and rate; 切换路线 leads with the codec, reads FLV HEVC as "HEVC (fMP4)" and keeps each section's heading in view. 音量均衡 is a HUD entry that applies at once. A toast says when the saved quality falls back, and Down on the failure screen plays the next quality down.
* **Found and fixed during the run**:
  * Switching 音量均衡 on from 关闭 in the HUD sent `mode=off`. Upstream asks Bilibili for the loudness only while 音量均衡 was on when the player was made (`enableAudioNormalization` is read once), and passes it to the player only then. On TV the play-URL request now always asks for it, and `setDataSource` hands the measurement to ExoPlayer beside upstream's filter; afterwards 关闭 → 标准 sent `gainDb=5.4` at once, with no reopen.
  * 播放信息 named the thread ripper's loopback proxy (127.0.0.1) as the server; it now names the CDN host the play-URL gave, "（经多线程加速）".
  * The quality label said "1080P · 1080P20" for a video whose short name is the decoded size; it's said once when they match.
  * The first `-Pdev` build failed in Kotlin (nullable `videoCapabilities`); fixed before any device run.
* **`<vm-tv>`** (signed out; `-Pdev` release, both ABIs; logcat streamed to a file):
  * `BV1fiHN6zEfx` 1080p plays on ExoPlayer (goldfish H.264, first frame 1.0–1.3 s). The HUD's ⋮ menu: 画面与声音 lists 音质, 解码格式: AVC, 音量均衡, 定时关闭, with no 超分辨率 or 播放器音量. 画质: 1080P · 1080P2x (the emulator decodes at about 20–23 fps). 选择画质 greys 4K and 1080P 60帧 for the signed-out account, as upstream does; nothing was refused by the decoders, so no reason rows showed there.
  * 播放信息: AVC High 5, 1920×1080, 实测 23.2, SDR, `c2.goldfish.h264.decoder`, 31 dropped, mp4a.40.2 · 48000 Hz · 2 声道 on `c2.android.aac.decoder`, 首帧 1347 ms, DASH, and (before the fix) 127.0.0.1.
  * 音量均衡: 关闭 → 标准 → 关闭 from the HUD, each logged as `normalization …` with no new open; set back to 关闭.
  * 画面比例: 拉伸, 自动, 限制, 4:3, 16:9. 完整设置: no 超分辨率, 播放器音量 or flips; 听视频 and 后台播放 remain.
  * Room 6154037 over the video page: FLV AVC 720p, first frame 3.0 s; 画质: 超清 · 720P23. 切换路线 shows "FLV（http_stream · flv）" over AVC and "HEVC (fMP4)" rows, then "HLS TS…" and "HLS fMP4…"; after scrolling down and back up the FLV heading is in view. Picking an FLV HEVC row opened HLS fMP4 HEVC 720p (`c2.android.hevc.decoder`, first frame 1.7 s); 刷新 reopened it; the route was set back to FLV AVC, as it was.
  * One stray key sequence, sent after leaving fullscreen, opened the live 发弹幕 sheet; it was closed with Back and nothing was sent (signed out).
  * At the end the dev app was stopped, the emulator synced and shut down. 音量均衡 and the live route are as they were; 默认画质 wasn't touched.
* **Not checked on a device yet** (for the `<physical-tv>` run): the reason rows and detail lines on real refusals (`BV1beNcz2ECq` p1's HEVC 5.2, a 3996-wide 4K that plays, an 8K video), the fallback toast, the failure screen's 降低画质, 音质 with 杜比全景声 passing through and 音量均衡 greyed on it, and 仍要尝试 under a guard with the user's go-ahead.
* **Next**: the `<physical-tv>` check when the user wants it, and `M17.11`.

### [2026-11-16] Milestone M17 (Task `M17.10`): The `<physical-tv>` Check; 仍要尝试 Turned On
* **Status**: ✅ Done. Every refusal path of `M17.10` showed on real streams, and 仍要尝试's guarded run found only clean failures, so it's on. Nothing shut the TV down, and the guard never fired.
* **Method**: the user gave the address and allowed history to be written, playback above 1080p, and the 仍要尝试 tries (an 8K video, `BV1qM4y1w716`, which they named, and `BV1beNcz2ECq` p1). `-Pdev` release builds, both ABIs, with `TV_EXO_TRY_ANYWAY=true` for the run. A scratch guard streamed logcat to a file and would have force-stopped the dev app on `hwRender:0` with it on top, or on 200 `Detile` lines in 5 s. 1080p first: `BV1fiHN6zEfx` on `c2.mtk.avc.decoder`, `hwRender:1, gdec:0`, the video layer `DEVICE`.
* **The reasons on real streams** (from the bridge's log and the 画质 list):

  | Stream | Reason |
  | :--- | :--- |
  | `BV1beNcz2ECq` p1 HDR 真彩, `hvc1.2.4.L156.90` 3840 × 2160 @ 120 | HEVC 5.2 超出解码器 5.1 (`c2.mtk.hevc` 最高 5.1 High) |
  | Same, 4K, `avc1.640034` | 解码器在此分辨率最高 64 帧 (`c2.mtk.avc`) |
  | Same, 4K, `av01.0.00M.10…` | 此分辨率最高 66 帧 (`c2.mtk.av1`) |
  | Same, 4K, `hev1.1.6.L156.90` | HEVC 5.2 超出解码器 5.1 |
  | `BV1qM4y1w716` 8K, `av01.0.16M.08` 8192 × 4320 @ 25 | AV1 6 超出解码器 5.1 (`c2.mtk.av1` 最高 5.1) |
  | Same, 8K, `hev1.1.6.L180.90` | HEVC 6 超出解码器 5.1 |

  The level is checked before the size, so 8K reads as a level. 4K of `BV1qM4y1w716` (`hvc1.1.6.L153.90`, 4096 × 2160) is accepted by the declared ranges and played on `c2.mtk.hevc.decoder` on the video plane.
* **仍要尝试** (each from its row, confirmed past 取消): HDR 真彩 HEVC 5.2 4K120 failed in the decoder 2.6 s after the open (`CodecException 0xfffffff4`); 8K AV1 after 4.5 s; 8K HEVC, tried from 解码格式, after 2.4 s. Each time the decoder was released and the failure screen showed with 降低画质; the media service answered in 0.09–0.14 s; the TV stayed awake with `hwRender:1` on every decoder start (11 in the run, no `hwRender:0`). A Select on the failure screen afterwards retried without the override and was refused in track selection, and the screen said "无法播放：AV1 6 超出解码器 5.1" with its detail line, the row's words. Down played 1080P 60帧 (after HEVC 5.2) and 4K 超高清 (after 8K).
* **Also checked**: 音质 on `BV1NGZtBwELa` lists 杜比全景声 as "ec-3 · 直通电视音频输出，不解码，不做音量均衡" and the AAC tracks as decoded and balanced; with 杜比全景声 playing, 音量均衡 in the ⋮ menu is greyed, "音量均衡: 直通不调整".
* **Fixed from the run** (`M17.10`'s code):
  * The 画质 list cut the reasons off at Material's 560 dp dialog width, and showed one detail line for a quality refused in several codecs; rows with detail lines now widen the list to 720 and give each refused codec its own line.
  * The row's reason didn't always come from the codec the detail lines put first; both follow the codec order now.
  * The short reason dropped a decoder's tier ("超出解码器 5.1"; the detail line keeps "5.1 High").
  * A focused greyed row's title was unreadable on the focus colour.
  * A failed 仍要尝试 now says so: "仍要尝试失败：…".
  * 仍要尝试 is on by default.
* **Device state**: `PiliPlus TV dev` is the final build (仍要尝试 on). 默认画质, 默认音质 and 音量均衡 (动态压缩, the user's) were left as found: the tries and 降低画质 don't save a default, and no quality was picked to save. The dev app was stopped, the guard and its logcat stream stopped, and adb disconnected; the TV was left awake.
* **Next**: `M17.11`.

### [2026-11-16] Milestone M17 (Task `M17.10`): 解码能力 in Settings
* **Status**: ✅ Done, checked on `<vm-tv>`, and installed on `<physical-tv>` for the user to read.
* **Asked** (the user, 2026-11-16, during the physical run): "Is there an option in settings to display all video/audio codec capabilities?" There wasn't; the user asked for it to be added in this task.
* **Files Changed**: `[NEW] lib/tv/tv_exo_capabilities.dart` (the model, its words and the page); `[MODIFY] android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt` (`capabilities`), `lib/tv/tv_exo_settings.dart` (`capabilitiesEntry`), `lib/tv/tv_exo_support.dart` (names for VP9 and Dolby Vision profiles and levels, HDR10 profile variants), `lib/pages/setting/models/video_settings.dart` (one inserted spread at the top of the list), `test/tv_exo_hooks_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The page** (音视频设置 → 解码能力, TV only): 显示器 (current mode, supported modes, HDR types), 音频输出 (formats passed through undecoded, so not balanced; channel count), 视频解码器 (each decoder: codec, name, hardware or software, largest size, frame rate declared at 1080p, 4K and 8K, each profile at its highest level), 音频解码器 (channels and sample rate). Rows take focus for the D-pad, and Select copies a row.
* **`<vm-tv>`**: 解码能力 is the first row of 音视频设置 and opens the page: 3840×2160 @ 60 Hz, no HDR reported, nothing passed through, 2 channels, six video decoders (for example `c2.goldfish.h264.decoder`, hardware, 最大 4096×4096 · 1080P 254 帧 · 4K 64 帧 · 8K 不支持, Baseline to Constrained High at 5.2) and four audio decoders. "60.00 Hz" (Android reports 60.000004) was fixed to "60 Hz". The emulator was synced and shut down.
* **Tests**: the hook inert off TV and its shape in `video_settings.dart`, the words (HEVC, Dolby Vision profiles and levels, HDR types, passthrough, modes), and the page's rows; 277 TV tests pass.
* **`<physical-tv>`**: the final build is installed on `PiliPlus TV dev`; the page wasn't opened there in this session.


### [2026-11-17] Milestone M17 (Task `M17.11`): Tests and CI — Done
* **Status**: ✅ Done, on `feat/tv-m17-exoplayer`. No device was used.
* **Files Changed**: `[NEW] test/tv_exo_player_test.dart`, `android/app/src/test/kotlin/com/example/piliplus/TvExoRulesTest.kt`, `TvExoAudioTest.kt` (force-added: upstream's `.gitignore` ignores `test*` outside `/test/`); `[MODIFY] .github/workflows/tv-checks.yml`, `android/app/build.gradle.kts` (JUnit for the JVM tests, and `Build`'s default values for Media3's `Util`), `lib/tv/tv_exo_player.dart` (two fixes, below), `test/tv_player_hud_test.dart`, `test/tv_exo_hooks_test.dart` (lint infos only), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **`test/tv_exo_player_test.dart`** (48 tests, over a fake bridge that answers the channel and sends events back as Kotlin does): what an open sends (音量均衡 first, then the URLs, buffer, headers, start and `gen`); the bridge's states as mpv's `playing`, `buffering` and `completed`; play and pause reported at once; late events from an earlier open dropped; positions, sizes, formats, HDR and 播放信息's facts; the volume curve, 听视频's video switch, the FLAC seek guard; the `edl://` split; the bounded retry (3 for a video at 4, 6 and 10 s from where it stopped, 5 for a live room at 4 s from the live edge, a fresh budget once a stream plays, upstream's own retry counted, a seek or pause during a wait, Select on the failure screen); the text upstream's error handler retries or ignores; every failure's wording; 仍要尝试 with no retry; live rooms ending and reconnecting; subtitle cues and their sources; the buffer and normalization mappings; audio support's cache; dispose. The player rule (`isExo`, the video controller hook, one player serving a video and then a live room) is here too; the hooks' inert cases off TV, the TV defaults and fail-closed creation stay in `tv_exo_hooks_test.dart`.
* **Recorded D-pad paths** (`tv_player_hud_test.dart`, "recorded D-pad paths"): on ExoPlayer, a video's bottom row reaches 画质, whose list opens on the playing quality below "4K 超高清（仅 AVC）" and "8K 超高清（解码器最高 4096×2304）"; the ⋮ menu walks every entry with 音质, 解码格式 and 音量均衡 and no 播放器音量; a live room's 切换路线 opens on the playing route and walks into "HEVC (fMP4)", and its ⋮ menu has neither 播放器音量 nor 音量均衡. The HUD capability tests from `M17.10` (9) stay as they were.
* **Fixed, found by the tests**:
  * An old multi-part video (`durl`, upstream's fallback for FLV and MP4 in parts) would have played its first part with the second part as the audio track: the `edl://` split took any second URL as audio. Audio is now only what follows `!new_stream`, so such a video plays its first part only on ExoPlayer. Playing every part would need a concatenating source in the bridge; Bilibili no longer serves these, so it's left as a known gap.
  * A local subtitle given as a `file://` URI with non-ASCII characters in its path was never found (the path was read still percent-encoded).
* **CI** (`.github/workflows/tv-checks.yml`): analyze now covers the hooked upstream files (`lib/plugin/pl_player/controller.dart`, `view/view.dart`, `lib/pages/video/controller.dart`, `widgets/header_control.dart`, `lib/pages/live_room/controller.dart`, `lib/pages/setting/models/video_settings.dart`, `play_settings.dart`, `lib/http/video.dart`) and both ExoPlayer test files; the test step runs `tv_exo_hooks_test.dart` and `tv_exo_player_test.dart` beside the other three. The new `lib/tv/tv_exo_*.dart` and `tv_hud_exo.dart` were already in it through `lib/tv`. Locally, with the SDK patches applied, the CI's analyze has no errors or warnings (and no infos left in the TV tests), and its test command passes 327 tests.
* **JVM tests** (run locally, not in CI: they need the Android Gradle build): `TvExoRulesTest` (11: Dolby Vision profiles and the format-support rule, 仍要尝试's `tryable`, support names, HDR types, error kinds and which are retried, the `Range: bytes=0-` rule, the buffer caps) and `TvExoAudioTest` (12: passthrough with nothing set, PCM only, the loudness gain toward its target, the limiter holding the ceiling from the first sample and releasing in 80 ms, float PCM, a new setting applied on the next buffer, the dynamic normalizer's target, smoothing, peak and flush), driven through Media3's own `BaseAudioProcessor` calls. All 23 pass with `./gradlew :app:testDebugUnitTest` in `android/`, which needs `JAVA_HOME` set to Android Studio's JDK (Homebrew's JDK 27 fails in `jlink`) and, the first time, network access for Flutter's debug embedding.
* **Left as found**: the Flutter SDK had lost the project's patches; `tool/tv_patch.sh apply` put them back.
* **Next**: `M17.12`, the device pass, soak and docs.

### [2026-11-17] Milestone M17 (Task `M17.11` follow-up): A Black Rectangle on Back from a Video — Fixed
* **Status**: ✅ Fixed, checked on `<vm-tv>`. The `<physical-tv>` check, where the user saw it, waits for the user.
* **Reported** (the user, 2026-11-17): returning from a video to the main UI, a black rectangle shows for a split second, then goes.
* **Cause**: when the last player view unmounts, Dart sends `layerRect(null)` and then `setTransparent(false)`. The bridge hides the video `SurfaceView` 500 ms later (so a route change can keep it), but made Flutter's surface opaque at once, which also drops it from on top (`setZOrderOnTop(false)`). For those 500 ms Flutter's surface and the video layer both sat at z = -2, and which one draws over the other is the device's choice. On `<vm-tv>` (the old build) Flutter's surface went to z = -2 about 620 ms after Back with the video layer still there; the emulator drew Flutter on top, so nothing showed there. The TV drew the video layer, black once its decoder was released, over the page Back returned to.
* **Fix** (`TvExoPlayer.kt`): `setTransparent(false)` waits while the layer is shown, and the delayed hide makes Flutter's surface opaque right after the layer is gone; a new player view within the delay cancels it. On `<vm-tv>` with the fix, the video layer is gone and Flutter's surface drops to z = -2 in the same sample (about 900 ms after Back), with no time where they share a z.
* **Device state**: `PiliPlus TV dev` on `<vm-tv>` is this build (signed out; two recommended videos opened, no history written). The app was stopped, the test script removed, the emulator synced and shut down.

### [2026-11-17] Milestone M17 (Before `M17.12`): The M17 Review and Its Fixes
* **Status**: ✅ Fixed, on `feat/tv-m17-exoplayer`; tests green. A smoke run on `<vm-tv>` (signed out): a video opened, Back to split view drew it in its box, Back home was clean and the player was released. Not yet on `<physical-tv>`.
* **Asked** (the user, 2026-11-17): review the whole of M17 for bugs and improvements before `M17.12`. The review found six bugs and eight improvements; the user chose the six bugs and improvements 7 and 9.
* **Fixed**:
  1. **The video layer after a live room over a video page** (`tv_exo_view.dart`): each player view remembered the rect it last sent, so after Back from a live room the video page's view never sent its own again, and the layer stayed at the live room's box. The bridge has one layer: now the newest mounted view places it, and when it goes, the one below sends its rect at once.
  2. **A failed 仍要尝试 left its quality looking playable** (`tv_hud_exo.dart`): the try puts the stream back into the list, so the row stopped being greyed, and Select picked it and saved it as the default. A row is now greyed by its reason; 降低画质 skips such a quality too.
  3. **解码格式 before the first play link is in** (`tv_hud_exo.dart`, `tv_hud_actions.dart`): upstream's `firstVideo` is `late` and isn't set while the page waits for the quality list's lookups, so the entry's label threw. It reads "解码格式" until a codec is known, and the list says "视频加载中".
  4. **"杜比视界（HLG）"** (`tv_exo_qualities.dart`) was only added when another stream was taken out of the list; now always.
  5. **降低画质's hint after a live room** (`tv_exo_view.dart`, `tv_player_hud.dart`): the live room's HUD cleared the one shared callback when it closed. Each HUD now adds its hooks to a stack in `TvExoPlayer` (`TvExoHudHooks`), and the page below takes over.
  6. **自定义's dialog** (`tv_exo_settings.dart`) disposed its text controller before its closing animation ended; the dialog now owns it.
  7. **A fresh play link** (`tv_exo_player.dart`, `tv_hud_exo.dart`): a video's signed link expires, and retrying the same link can't help; through the thread ripper an expired link reaches Media3 as the proxy's 502. Now, once a video's three retries are spent, or at once on a direct 403, the player asks the page for a fresh link (重载视频's re-query, which reopens at the position) before the failure screen, once until the stream plays again; Select on a network failure does the same. Live rooms (which reconnect), 仍要尝试 and pages without a HUD keep the old behaviour. Whether Bilibili's links do expire during a long pause on the TV is still to be seen in `M17.12`'s soak.
  9. **Audio the normalizers can't take** (`TvExoAudio.kt`): PCM other than 16-bit or float made them throw, which would fail the whole audio sink; they now let it through unbalanced.
* **Not done** (for later, or `M17.12`): the layer following the box only on a rebuild or every 500 ms (watch the fullscreen switch on `<physical-tv>` first); `supports` checking HDR streams without their colour info; FLV with HEVC falling back to AVC when no fMP4 HEVC is offered; the passthrough and display-HDR answers kept for the run; the JVM tests in CI; the dev test page compiled into release builds. Also for `M17.12`: on `<physical-tv>`, check that 缓冲大小 reads 100 MB, since the TV defaults only fill settings never set.
* **Tests**: `tv_exo_player_test.dart` (+7: the fresh link after retries, at once on a 403, a fetch that opens nothing, Select by failure kind, where no fetch happens, the hooks stack, the layer after a live room), `tv_player_hud_test.dart` (+1, and the 仍要尝试 test now checks the greyed row after the try), `tv_exo_hooks_test.dart` (+1, the HLG label), `TvExoAudioTest.kt` (other PCM passes through). 336 TV tests and 23 JVM tests pass; the CI's analyze has no issues.

### [2026-11-18] Milestone M17 (Task `M17.12`): Device Pass and Soak — Done; a Fix for Live Rooms' Start
* **Status**: ✅ Done (2026-11-19), and with it M17. The milestone's bar holds on `<physical-tv>`, warm (up 4 days 8 hours at the start), and `<vm-tv>` plays what `M17.4` found possible there. The soak is done (2026-11-19) with no media service hang; the docs are updated; the variant retired (the user, 2026-11-19); the build landed on `main` by PR 42.
* **Files Changed**: `[NEW] tool/tv_m17/run.sh`, `health.sh`, `report.sh`, `cadence.py`, `layer.py`; `[MODIFY] android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt`, `TvExoRules.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvExoRulesTest.kt`, `lib/tv/tv_exo_player.dart`, `test/tv_exo_player_test.dart`, `docs/tv/ARCHITECTURE.md`, `REVIEW.md`, `PLAYBACK_PARAMETERS.md`, `README.md`, `README.en.md`, `docs/tv/README.md`, `README.en.md`, `PLAN.md`, `PROGRESS.md`.
* **`tool/tv_m17/`**: `run.sh` records a run through `tool/tv_m12/run.sh`, opened by URL or driven by the user (`-`, attach). Its guard force-stops the dev app, only while it's on top, on Detile lines past a start burst counted per 5 s window (a 2K live room's 30 decoder starts in 7 minutes logged 1,198 lines, about 40 each, which M16's count for the whole run would have stopped at 200), on a decoder start with `hwRender:0` or `gdec:1`, and on a video layer above 1080p, either way up, composed by the GPU. Every 20 s it samples the app's threads, the layer table with each video layer's composition and dataspace, and each layer's frame times; at the end it asks the media service for a dump. `health.sh` reads that answer time and, for the soak, the uptime and the dev app's exit history (`dumpsys activity exit-info`: this TV keeps no dropbox entries). `report.sh` summarises a run.
* **The bar on `<physical-tv>`** (the build of `8d8e8a3bb`, then `a7d52061d` from the live check on; installed over `PiliPlus TV dev`, which kept its login; history written, by the user's choice):

  | Item | Result |
  | :--- | :--- |
  | 4K60 AVC, 10+ minutes, on the plane | ✅ `BV1kMxM6FECM`, `avc1.640034` on `c2.mtk.avc.decoder`, 13.3 minutes at 4K. Video layer 56.6 fps, 5.7 % of intervals over 25 ms, worst 132 ms (`M17.4`: 56.9 and 5.2 %). 45 layer checks `DEVICE`. Smooth by the user's eye |
  | 4K60 AV1, 10+ minutes | ✅ `av01.0.13M.08` on `c2.mtk.av1.decoder`, 10.9 minutes. 58.1 fps, 3.3 %, worst 50 ms (`M17.4`: 58.0 and 3.2 %). 45 checks `DEVICE`. The first frame after switching to AV1 took 10 s (for M18) |
  | Each HDR quality in its real mode | ✅ HDR 真彩 (`BV1uV4y1d7K2`, `hvc1.2.4.L153`): layer `BT2020_ITU_PQ` with HDR metadata, `DEVICE`; no badge, looks HDR (the user). 杜比视界 Profile 8 (`BV1NGZtBwELa`, `dvhe.08.07` on `c2.mtk.dvhe.st.decoder`) and Profile 5 (`BV1kX4y197P4` p1, 3996 × 2160 on `c2.mtk.dvhe.stn.decoder`): layer `0x10860000`, the Dolby Vision badge, colours right. HDR Vivid isn't offered to this TV |
  | Each refused quality says why | ✅ `BV1beNcz2ECq` p1: every 4K stream greyed with its reason (HEVC level 5.2 over the decoder's 5.1; AVC and AV1 at 120 fps over 64 and 66), and the saved quality falling back to 1080p |
  | Live rooms on the plane, 1080p and above | ✅ Room 7734200, 原画 1080p HEVC; room 1703958289, 原画 1440 × 2560 HEVC (no room offered 2K or 4K by name, signed in or out), 30 decoder starts in 7 minutes with no shutdown; both `hwRender:1, gdec:0`, `DEVICE` |
  | A live room over a video page, a video over a live room | ✅ Each plays, and Back draws the one below in its own box (`R25` holds). After Back to a live room, the picture is stretched vertically for a split second (likely `R32`) |
  | Seek, quality switch, next video, Home, sleep; D-pad | ✅ Seeks and a held jump, 4K → 1080p → 4K, two next videos, Home and back (paused, as decided in `M17.2`), sleep and wake (back in about 3 s, the video frozen while danmaku moves: accepted for now, for M18) |
  | Every HUD entry works or is hidden | ✅ In a video and a live room (the user) |
  | Both 音量均衡 presets by ear | ✅ `BV1fiHN6zEfx` on an AAC track: 标准 applied +5.4 dB toward −14 LUFS, 高动态 −4.6 dB toward −24, 动态压缩 the dynamic normalizer; "both work" (the user) |
  | A forced failure ends on the failure screen, never on mpv | ✅ 仍要尝试 on `BV1beNcz2ECq` p1: HDR 真彩 (HEVC 5.2) failed in the decoder 3.6 s in, then the failure screen; 4K AVC at 120 fps failed once the same way. No mpv player was made |
  | Off TV, the app as today | ✅ By the tests (`tv_exo_hooks_test.dart`); no phone emulator image here to show it on |

  `dumpsys media.player` answered in 0.14–0.22 s after every run. No ANR, no crash, no shutdown.
* **Checks carried over from the review**: 缓冲大小, 缓冲时长 and 直播缓冲大小 read 100 MB, 180 s and 64 MB; Back from a video shows no black rectangle (the fix of `d45154a63`, now on `<physical-tv>`); the picture doesn't visibly lag its box on the fullscreen switch (the user), so `R32` stays open but low; a live room over a video page returns the layer to the video's box. A signed play link's `deadline` is 2 hours from the request, so whether the fresh-link fetch recovers from a long pause needs a pause of over 2 hours: it's part of the soak.
* **Fixed: live rooms started at the oldest segment** (`a7d52061d`, `bdd34f034`). Bilibili's live HLS playlists begin with `#EXT-X-START:TIME-OFFSET=0` over a window of about seven one-second segments, and Media3 1.11.1 honours the tag (its default start position and target offset read `startOffsetUs`), so playback started at the oldest segment and fell out of the window (`ERROR_CODE_BEHIND_LIVE_WINDOW`) at the first delay: the 1080p room did so 0.4 s after opening, the 1440 × 2560 room every 5–10 s. mpv never did, since ffmpeg's demuxer starts 3 segments from the edge. Live playlists now pass through a parser that drops the tag (`TvExoRules.withoutStartTag`, with a JVM test), so Media3 starts three target durations from the edge, and a room that still falls behind rejoins at once instead of after 4 s (a test). Afterwards the 1080p room played 5.5 minutes with no error and no rebuffer, the video layer at 59.8 fps. The 1440 × 2560 room still falls behind about every 15 s: its 原画 runs at about 17 Mbit/s, and one connection from this network got about 11 Mbit/s. Live rooms don't go through the thread ripper (`docs/thread-ripper.md`); that's `M19.2`.
* **Found, recorded as their own tasks** (the user, 2026-11-18; `PLAN.md`, M19):
  * **Non-wide video squeezed on 图像比例 自动** (`M19.1`). Every vertical source (1080 × 1920 and 1440 × 2560 live rooms, a 1080 × 1920 video) showed narrower than its box, with bars on both sides, while SurfaceFlinger and `screencap` had it right. The TV's own log says why: its picture-size logic reads the decoded size (`CalcDisplayRatio … height=1920 width=1080 … bIsWideRatio = 0`), takes it as 4:3 and draws it in the middle 75 % of the app's window (`output region x:1250 w:7500`, `Aspect ratio: 4:3`). 16:9 and 放大 are right, 自动 and 4:3 squeeze it the same; every 画面比例 in the HUD keeps the bars, and even stretched to the whole screen it shows as 4:3. The setting isn't readable by an app. The bridge also ignores Media3's pixel aspect ratio, which no Bilibili stream seen so far needed.
  * **Live acceleration** (`M19.2`): BTR's live module (racing each segment over Bilibili's own nodes, prefetching announced segments) isn't in this app; first whether upstream has it, then whether to follow `bggRGjQaUbCoE/PiliPlus` instead of `lemonteaau/PiliPlus` and port BTR ourselves.
  * **Chinese text input** (`M19.3`): in the search bar only English reaches the field, whether the TV's keyboard is English or 简体中文.
* **Noted, not fixed** (by the user's choice, or small): 仍要尝试 on a stream past the decoder's declared rate (4K AVC at 120 fps against 64) can start and then show about 14 fps with the UI at about 12 fps, staying on the plane (note it, for M18: end such a try when most frames drop); after the TV's own settings menu opens over the player, the HUD is gone with an empty focus ring left (windowed and back to fullscreen recovers it; Home and back doesn't do this); when Media3 reuses a decoder across opens, the bridge reports no decoder name.
* **`<vm-tv>`** (`PiliPlus TV dev`, signed out, the build of `a7d52061d` on arm64): `BV1fiHN6zEfx` at 1080p on `c2.goldfish.h264.decoder` with danmaku, first frame 1.6 s; room 7734200 signed out, 720p AVC over FLV, first frame 1.4 s, 90 s with no error. Stopped, synced and shut down.
* **Media3**: 1.12.0 isn't stable yet (Google's Maven lists `1.12.0-beta01` as the latest, 2026-11-11), so 1.11.1 stays pinned and there's nothing to decide.
* **Device state**: `PiliPlus TV dev` on `<physical-tv>` is the build of `a7d52061d`, signed in, for the soak; its saved quality and codec are the user's last picks. The run scripts' sampler was removed from the TV. Run folders stay in the session's scratchpad.
* **The long pause** (2026-11-18): a video paused at about 01:09 with the TV asleep, played again at 11:04, about 10 hours later and long past its link's 2-hour `deadline`. The app was the same process, and the media service answered in 0.15 s on wake. Through the thread ripper, what was buffered played for about 90 s while every load to the proxy timed out; then the player stopped with a network timeout, retried the dead link three times (about 35 s each), fetched a fresh link at 11:07:50 and showed the picture 4 s later, at the same position, with no failure screen. The media service answered in 0.51 s afterwards. The fresh-link fetch (`R30`) works, but the picture stood still for about 2 minutes, because the proxy outlasts Media3's read timeout and the CDN's 403 never reaches the player: recorded as `R40` and moved to `M19.4` by the user's choice, not fixed.
* **Soak checks** (`tool/tv_m17/health.sh`):

  | When | TV up | Media service | Dev app's exits since the last check |
  | :--- | :--- | :--- | :--- |
  | 2026-11-18 11:12 | 4 d 21 h | 0.28 s | None: the same process since the device pass's last run (00:39). The latest exits are that run's force-stops, two installs and one kill (signal 9, 00:23, during the pass); no crash, no ANR |
  | 2026-11-19 14:02 | 6 d 0 h (no reboot; adb's port changed) | 0.30 s | None: still the same process, 1 day 13 hours on |

* **The soak's result**: The soak ran from 2026-11-17 to 2026-11-19, about 2 days of the user's normal viewing on the dev build, and the user called it enough (2026-11-19). The TV stayed up (6 days by the end), the media service answered in 0.28–0.30 s at each check, and the dev app ran as one process throughout, with no crash or ANR. M16's hang never appeared. The long pause in it showed one slow recovery, now `M19.4`.
* **Landing**: [PR 42](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/42), `feat/tv-m17-exoplayer` into `main`. Its TV check, the first on GitHub with the new test files, passed in 4 minutes.
* **The variant retires** (the user, 2026-11-19). `main` now plays 4K and 2K+ live on the video plane through ExoPlayer, which was the variant's reason to exist. The variant's docs on `main` cover how to update, check and build it, plus M16's history; its design (§2.14, `C24`) is only in that branch's own copies, so the docs alone can't recreate it. So its last commit, `528d925e4`, is tagged `archive/4k-passthrough` and pushed, and the branch stays as it is. `main` is no longer merged into it, because since M17 both hook the same files to own the plane. `tv-variant-build.yml` stays on `main`, so a build from the branch remains one Actions run. `4K_VARIANT.md` is marked retired and says how to bring it back. PiliPlus TVP stays on the TV until the user decides otherwise.
* **Landed** (2026-11-19): the user merged PR 42 (merge commit `d925a9cf1`) after its TV check passed on the final commit. `tv-sync-build.yml` has been disabled in Actions since 2026-11-16 (its last run, on 2026-11-14, stopped on an upstream merge conflict in `lib/scripts/patch.ps1`), so no release was built from the merge: the release, and upstream's newer code with it, waits for the user.
* **Next**: M19, then M18 (the user's order).

### [2026-11-23] Milestone M19 (Planning): A Code Review of the Fork's Changes, Planned as `M19.7`–`M19.16`
* **Status**: ⏳ Planned. No code changed.
  * The fixes are `M19.7`–`M19.16` in `PLAN.md`, plus items added to `M19.1`, `M19.3`, `M19.5` and `M19.6`.
  * The review files stayed out of the repository, and were removed once this entry and `PLAN.md` held what they found.
* **Asked** (the user, 2026-11-23): review everything the fork changed on top of upstream, with two reviewers and cross-checks. Then list every issue, plan the fixes in M19, and keep the review files out of the repository.
* **Scope**: `34980a145` (upstream `lemonteaau/PiliPlus` 2.2.1, the merge base) to `f3c848ed2` (`v2.2.1-fork.6139`). That's 113 files and about 45,000 added lines, of which about 21,000 are code outside `docs/` and `test/`.
* **How it ran**:
  1. **Review A** (Claude Opus 5.5, `/code-review` at max effort):
     * Five finders went over the whole diff, each from one angle: line by line; removed or bypassed upstream behaviour; callers and callees; Dart, Flutter, Kotlin, Media3 and shell pitfalls; and wrappers and proxies. A conventions check ran alongside them.
     * Their 46 candidates merged into 32 (`V1`–`V32`). Each was verified by tracing the code, some against Media3 1.11.1's bytecode.
     * A sweep for what they missed found three more (`S1`–`S3`), each reproduced by a probe test.
     * The tool reported the 15 most severe as `F1`–`F15`.
  2. **Review B** (4_Ne at xhigh): an independent review of the same diff.
  3. **Checking B**: claim by claim, against the code, the Flutter SDK, audio_service at its pinned `9f91eb8`, Media3's bytecode, `android.jar` and `gh workflow list`. What A had missed became `N1`–`N28`.
  4. **Checking A**: B checked A and that check in turn, and found every one of A's findings real. Its other points were checked again against `material_ui`'s `AlertDialog`, the Flutter embedding and Android's `SurfaceView` source. What held was folded in: `V24` for live rooms, `N28`, and one correction.
* **IDs**: `F1`–`F15` are A's reported findings (each is also a `V` or `S` candidate), `V` are A's other candidates, and `N` are B's. `PLAN.md`'s M19 tasks carry these IDs; its untagged items are B's smaller notes.
* **Result**: 63 issues, plus 20 leads nobody verified.

  | Kind | Count | Where |
  | :--- | :--- | :--- |
  | Important, confirmed | 20 | `M19.7` (`F9`, `F10`), `M19.8` (`F12`, `V17`, `V26`), `M19.9` (`F4`, `F8`), `M19.10` (`F2`), `M19.11` (`N1`, `F5`, `F7`, `F11`, `F13`, `F14`), `M19.12` (`F3`, `F15`, `V11`), `M19.13` (`N2`), `M19.14` (`V16`), `M19.3` (`F1`) |
  | Important, plausible | 5 | `M19.6` (`F6`), `M19.13` (`V24`, `V29`), `M19.14` (`N3`, `V10`) |
  | Smaller | 36 | Each in its area's task; the hygiene in `M19.16` |
  | Upstream's own | 2 | `M19.7` (`N26`), `M19.16` (`N27`) |
  | Leads | 20 | `M19.16` (19), `M19.6` (1) |

* **Checks run**:
  * **Dart TV tests**: 339 pass in a scratch copy with every Flutter and `material_ui` patch applied.
  * **Analyze**: `flutter analyze --no-pub` on `lib/tv` and the TV tests gives only the 3 expected errors at `tv_sheet_adapter.dart:61`, with `material_ui`'s patches not applied.
  * **Kotlin JVM tests**: `TvExoAudioTest` and `TvExoRulesTest` pass, 24/24. Locally they need two things:
    * `-x compileFlutterBuildDebug`, which skips the Dart build that fails without the `material_ui` patches.
    * A JDK no newer than 25. With Homebrew's JDK 27, Gradle fails on its build scripts ("Unsupported class file major version 71"); Android Studio's JDK 25 works.
* **Refuted** (checked; don't raise these again):
  * **A background AudioService start can't latch TV mode off.** audio_service `9f91eb8` starts Dart only from an Activity, and Flutter's `onAttach` registers the bridge in the same main-thread task.
  * **A WebView over a video page isn't hidden.** The page unmounts its player first, so `V24` holds only over a live room.
  * **A sheet holding only a text field can take focus.** `EditableText` builds its own `Focus`.
  * **Retries from the failure screen work with 自动播放 off.** `handlePlay` sets `autoPlay`, and where upstream clears it, it also unmounts the player.
  * **The refetch's window doesn't cover `initSkip`, `_queryPlayInfo` or `_getDmTrend`.** `playerInit` doesn't await them.
  * **A huge or infinite `loudnorm` `I` doesn't poison the limiter.** Only NaN does (`N18`).
  * **`_navigatorSearched` can't latch before the Navigator mounts.**
  * **The order of `setFormat` and `setZOrderOnTop` doesn't matter.** On an attached `SurfaceView`, each runs `updateSurface()` at once for an app that targets above Q.
  * **`opaquePending` and the delayed hide don't race** beyond the 500 ms case in `M19.16`.
  * **Literal `<BGM>` captions aren't a regression.** mpv's WebVTT path drops unknown tags too.
  * **`_showOverHud` needs no `try/finally`.** `route.popped` never completes with an error.
  * **A fullscreen toggle during a Select hold doesn't stick at 3×.** The key-up lands on the quick strip or the surface node, and both cancel the hold.
  * **重启应用 works on the `singleTask` activity**, as seen on `<vm-tv>` on 2026-11-07.
  * **`setTargetBufferSize(0)` is deliberate.** Media3 trims when a queue resets, not on every release.
  * **The decoders' alignments need no `maxOf(1, …)`.**
  * **`tv-variant-build.yml` stays on `main`** by the decision of 2026-11-19.
  * **An unclosed `Rx` field leaks nothing.**
  * **`MediaQuery.of` in `TvNavigation.build` is right.** The widget re-provides the whole `MediaQueryData`.
* **Checked and clean**:
  * `TvAppExit`'s `_dialogOpen` is reset by `whenComplete` on every close path.
  * The key-repeat throttle swallows only `KeyRepeatEvent`.
  * After 导入设置 or 重置所有设置, `watchForResets` reseeds the TV defaults, and imported values still win.
  * The seeded TV defaults' types and enum indexes match their readers.
  * `RangeZeroDataSource`, `LiveEdgePlaylistParserFactory`, `TvExoLoadControl` and `TvExoVideoController` forward or implement every method; for `TvExoLoadControl` that's every 1.11.1 interface method.
  * `_TvTextInputGateControl` and `ImeProxyView` work as designed. Chinese input is `M19.3`.
  * Forcing `voiceBalance` on TV changes no response shape.
  * `patch.ps1` resets the SDK and removes `material_ui` from the cache before patching, and the sync's merge or push failures fail the job.
  * `useBottomNav = !useSideBar` reverts an upstream regression on purpose.
  * `TvExoView`'s pixel ratio follows 界面缩放.
  * Offline file paths are safe, unless the user's base folder holds `#` or `%`.
  * The Android manifest and the build config.
* **Next**: the user orders M19's tasks. `M19.6` was proposed first, and `PLAN.md` suggests an order for the review's tasks.

### [2026-11-28] Milestone M19 (Task `M19.10`): Danmaku and Subtitles Between Position Ticks — Done
* **Status**: ✅ Done. Landed on `main` by [PR 50](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/50) on 2026-11-28 (merge `ec443cab9`), which the user merged. Checked on `<physical-tv>` (below).
* **Asked** (the user, 2026-11-28): start M19. The user picked `M19.10` first, the review's suggestion; the order of the other tasks is still theirs.
* **Files Changed**: `lib/tv/tv_exo_player.dart`, `lib/pages/danmaku/view.dart` (a hook), `TvExoPlayer.kt`, `test/tv_exo_player_test.dart`, `test/tv_exo_hooks_test.dart`, `.github/workflows/tv-checks.yml`, `docs/tv/ARCHITECTURE.md`, `PLAN.md`.
* **The problem** (`F2`): upstream's feeder (`videoPositionListen` in `lib/pages/danmaku/view.dart`) rounds each position down to 100 ms and adds only that bucket's danmaku. mpv's position came every frame, so no bucket was missed. The bridge sent one every 250 ms, so at 1× six buckets of ten were never added, and more at 2× and in the 3× hold. Subtitles changed only on those ticks too.
* **Danmaku**: `TvExoPlayer.danmakuSkipped(player, lastBucket, position)` gives the buckets after the last one fed and before the position's own, oldest first. A hook of a few lines in the feeder, after its guards and before its rounding, feeds those first by calling the feeder itself.
  * Each of those calls feeds one bucket and asks for none, so the calls go one level deep.
  * None off ExoPlayer, before the first bucket, for a jump back, or for a jump of more than 1 s (`danmakuFillLimit`). Those are seeks, which mpv skips too. 1 s covers a 3× tick on a busy main thread.
  * This doesn't depend on the tick's rate. The ticker runs on Android's main thread, so a tick runs late when that thread is busy; the hook still feeds every bucket.
  * Why in the feeder and not in the position stream: extra positions on the stream would reach every listener. The thread ripper's `buffer()` reads `player.state.buffer` against each position, and a position behind the buffer's would look like more buffer than there is.
* **Subtitles**: the bridge's `POSITION_MS` is 100 ms (it was 250 ms), so a cue changes at most about 100 ms late at any speed. A position is sent only when it changed, so a paused player still sends none. That's 10 small messages a second while playing; the position listeners are cheap (the feeder's lookup, the seconds for the progress bar, SponsorBlock's check once a second, the ripper's sample).
* **Verification**:
  * New tests in `tv_exo_player_test.dart` (`danmaku between position ticks (M19.10)`): over 30 s of the bridge's ticks, each late by 0–60 ms, from an unround start, at 1×, 2× and 3× on 100 ms and on 250 ms ticks, upstream's feeder with the hook adds every 100 ms bucket once. Without the hook it misses some in each case, and more than half on 250 ms ticks at 1×. The helper's edges (off ExoPlayer, no first bucket, back, over 1 s) have their own test.
  * `tv_exo_hooks_test.dart` checks the hook's place in the feeder.
  * The TV checks as CI runs them, with all patches applied: analyze has no errors or warnings, and 342 tests pass (339 before, plus 3).
  * The Kotlin JVM tests pass on the user's Mac, 24/24 (`TvExoRulesTest` 12, `TvExoAudioTest` 12), with Android Studio's JDK 25. The cloud session can't reach Google's Android SDK downloads.
* **On `<physical-tv>`** (2026-11-28, at the user's request and with the TV's address given in chat; driven from the user's Mac):
  * **Build**: this branch plus two temporary log lines, never committed: each position as it reaches Dart, and each bucket the feeder adds with its danmaku count. A `-Pdev` `android-arm` build (the TV is 32-bit only, Android 14), installed over `PiliPlus TV dev`, which is signed in. `无痕模式` was on (仅本次) for every run.
  * **Video**: `BV1Tp1WzyETH` from 热门, 10:31 with 4,814 danmaku, at 1080P+ (AVC 1920 × 1080 on `c2.mtk.avc.decoder`, `hwRender:1, gdec:0`). 默认画质 wasn't touched. Three runs under `tool/tv_m17/run.sh`'s guard, which never fired.
  * **Results**, with each run's bucket lines checked for gaps and repeats:

    | Stretch | Ticks | Interval median / p95 / max | Buckets fed | Filled by the hook |
    | :--- | :--- | :--- | :--- | :--- |
    | 1×, 60 s | 639 | 101 / 111 / 180 ms | 659 of 659, 306 danmaku | 4 % |
    | 2× (倍速), 30 s | 310 | 101 / 104 / 129 ms | 628 of 628, 302 danmaku | 51 % |
    | 3× hold, about 2.6 s | 25 | 104 / 165 / 249 ms | 70 of 70 | 67 % |
    | All three runs | | 101 ms median | 10,638 of 10,638, no gap or repeat | |

  * **Seeks**: two forward and two back with Right and Left, plus five accidental +10 s seeks. The first bucket after each was the seek's target, and a screenshot after a seek showed only new danmaku.
  * **Subtitles**: the video's 中文（AI） track shows English lines, since the speech is English. In two screenshots the line matched the uploader's burned-in Chinese line for the same sentence. Screenshots took about 30 s each over the TV's slow link, so this shows the cues are in step, not their timing to 100 ms. The 101 ms position cadence above is that bound.
  * **The 3× hold**: this TV's `input keyevent` has no `--duration`, and `sendevent` to its IR device is denied. A `uinput` virtual keyboard holding Enter for 10 s worked. 3× ran about 2.6 s before the stream rebuffered. On the second try the TV's network had slowed (63–79 ms to the router), and it rebuffered through the whole hold. The decoder logged `C2BqBuffer` "consecutive failures" warnings during those stalls. The first run played the same build smoothly for 8 minutes, so the stalls were the network, not the change.
  * **Health**: `media.player` answered in 0.14–0.40 s before, between and after the runs, and in 1.60 s once at the end of the slow third run. It never hung. The TV had been up 8 days. There was no crash, ANR or Flutter error, and the app's only exits were force-stops.
  * **Afterwards**: 1×, `无痕模式` off (it ended with the process), no setting changed, the dev app force-stopped, the TV asleep, and adb disconnected with its server stopped. The SDK patches are reverted on the Mac, and its worktree is removed. `PiliPlus TV dev` on the TV is still the instrumented build, until the next dev build replaces it.
  * **Found on the way**: the user's clone has no `android/key.properties`. `PiliPlus TV dev` is signed with the Mac's debug key, so a worktree's dev build installs over it with nothing copied. The Gradle wrapper (`gradlew`, `gradle-wrapper.jar`) isn't tracked, so a worktree needs both copied in from the main checkout for the Kotlin tests.
* **Next**: the next M19 task. The review's suggested order has `M19.11` next.

### [2026-11-28] Milestone M19 (Task `M19.11`): Player HUD — Done
* **Status**: ✅ Done. Every item is in code with tests, and the TV checks pass. Checked on `<physical-tv>` (below), which found one more case of `F5`, now fixed.
* **Asked** (the user, 2026-11-28): go on with M19 after `M19.10`, and treat the repository as theirs, asking only for what needs their hands. `M19.11` is the review's next.
* **Files Changed**: `lib/tv/tv_player_hud.dart`, `tv_hud_actions.dart`, `tv_hud_menu.dart`, `tv_hud_exo.dart`, `tv_navigation.dart`, `lib/main.dart` (a hook), `test/tv_player_hud_test.dart`, `test/tv_navigation_test.dart`, `docs/tv/ARCHITECTURE.md`, `PLAN.md`.
* **Escape is Back** (`N1`):
  * Upstream's `_onKeyEvent` in `lib/main.dart` is an early key handler that took every Escape key-down and popped the route itself with `Navigator.pop`. So the HUD never saw Escape, and a route's `PopScope` (the button editor's) was skipped.
  * A one-line hook at its top returns `ignored` on TV (`TvNavigation.escapeAsBack`). Escape then goes down the focus tree like any key: the HUD hides itself or closes a SuperChat card, and a dialog's `DismissIntent` pops it through `maybePop`, which respects `PopScope`.
  * An Escape that nothing takes reaches a late key handler that `TvNavigation` adds, once per focus manager. It sends the platform's `popRoute` message, which is what Android's Back sends. So SmartDialog, a route's `PopScope` and the home tab's exit prompt see it as they see Back. Repeats and the release are taken too, so nothing acts on them twice.
* **The like hold** (`F5`): a 点赞 hold ends without a like when the HUD hides (Back, Menu, a dialog), when another key goes down, and when the pill is disposed mid-hold. The action's end runs once per hold (`tripling` is its guard). Before, upstream's timer finished 三连 and spent coins, and `tripling` stayed set.
  * The pill also ends its own hold on any other key-down. The HUD's root handler can't do that in the ⋮ menu, where 点赞 sits by default: the menu is a dialog route, so the root never sees its keys. The check on `<physical-tv>` found this (below).
* **Seeks while a video opens** (`F7`): `_seekRelative` keeps its own bound (the player's length, else the page's, else only 0) and calls `seekTo(target)` then `play`. Upstream's `onForwardBackward` clamped to the player's length, which a new media resets to 0, so the seek went to 0:00.
* **互动视频** (`F11`): Select with the HUD hidden at a branch point opens 选择分支, a list of the choices. A pick does what upstream's button does: `onChangeEpisode(choice, isStein: true)` and `getSteinEdgeInfo(choice.id)`.
* **Before playback** (`F13`, `V32`): the HUD reads `VideoDetailController.isFileSource`, set at init, instead of the player's, which reads its `late dataSource`. 画质, 音质, 解码格式 and the failure screen's next quality read the page's play URL through `_playUrlOf`, which is `null` until the first one arrives. Before, Menu while a video loaded drew the rows as error boxes.
* **播放全部** (`F14`): with `isPlayAll`, a single-part entry gets 上一个, 下一个 and 播放列表 (n), bound to upstream's `prevPlay` and `nextPlay`, which follow the list. The list's current entry is found by cid, as upstream's `nextPlay` finds it. A video with parts keeps 上集 and 下集 for its parts, bound to the same two calls.
* **Smaller**:
  * The editor scrolls up as well as down while a button is carried (`N5`).
  * 投币 and 收藏 open through `_openUpstreamPanel`, which now waits until every route opened over the player is gone, so focus comes back after a 完整设置 item that closes its panel and opens another (`N7`).
  * The title is in an `Obx` and reads the page's `cid`, so it follows the episode and a live room's title that arrives late (`N13`).
  * Media FF and REW repeat while held. A Back's release that lands outside the HUD no longer swallows the next Back's release: the HUD forgets it on a new press and when it loses focus (`N14`).
  * Icon-only pills show `dimmed` as labelled ones do. The 点赞 pill takes an air mouse's press and hold, as upstream's button does. The focus label is laid out with `OverlayPortal.overlayChildLayoutBuilder`, so it follows its button and stays 8 dp inside the screen; it's in the overlay only while its button has focus, since it lays out again each frame (`N17`).
  * Option lists measure the viewport the dialog gives them (a `LayoutBuilder`) before scrolling to the current row. On the TV at 界面缩放 1.0 the dialog leaves less than the 420 dp the list asks for (`N28`).
* **Verification**:
  * 19 new tests in `tv_player_hud_test.dart` (`player HUD fixes (M19.11)`) and 4 in `tv_navigation_test.dart` (`Escape as Back (M19.11, N1)`), one or more for each item. The `N5`, `N17` label and `N28` tests were run against the code without their fixes and fail there.
  * The fakes changed with the code: the player's `isFileSource` throws, as upstream's does before `setDataSource`, so a read anywhere in the HUD fails a test; the page's `data` can be unset; `seekTo` is recorded.
  * The hook's place in `lib/main.dart` is checked by a test that reads the file.
  * Escape's `popRoute` arrives through the platform channel, whose handler runs outside the test's fake clock. The tests let it run with `runAsync`.
  * The TV checks as CI runs them, with all patches applied: analyze has no errors or warnings, and 365 tests pass (342 before, plus 23). No Kotlin changed.
* **Design notes**:
  * Escape as Back goes through the platform message, not `Navigator.pop`, so every Back handler sees it in Back's order. `WidgetsBinding.handlePopRoute` would do the same but is for tests only.
  * Off TV nothing changes: the hook and the late handler both check `TvPlatform.isTv`.
* **On `<physical-tv>`** (2026-11-28, at the user's request; driven from the user's Mac):
  * **Build**: the PR's branch at `6338f8c`, a `-Pdev` `android-arm` build installed over `PiliPlus TV dev`, which is signed in. For the 点赞 runs only, a build that logs `onStartTriple`, `onCancelTriple` and `actionTriple` and stubs the like, so no coin could be spent; it was never committed, and the clean build went back on afterwards. `无痕模式` (仅本次) was on throughout. Escape was sent over adb as `KEYCODE_ESCAPE`, and holds came from a `uinput` virtual keyboard, as in `M19.10`.
  * **Results**:

    | Check | Result | What happened |
    | :--- | :--- | :--- |
    | Escape (`N1`) | Pass | Fullscreen, HUD up: the HUD hides, still fullscreen. HUD hidden: split view, focus on 全屏. Split view: the HUD hides, still on the page. ⋮ → 编辑按钮: the first Escape puts down a carried button with the editor open, the second closes the editor. Back did the same at every step. |
    | 点赞 hold in the HUD (`F5`) | Pass | 点赞 pinned to 底部 for the test, then unpinned. Back, Menu and Down 0.5 s into a hold each ended it, with no `actionTriple` in the next 5 s. A 2.2 s hold with nothing else liked once, at 1.43 s. |
    | 点赞 hold in the ⋮ menu (`F5`) | Fail, now fixed | Back (the menu closes) and Down (focus moves to 投币) ended it. Menu did nothing: the ring kept filling and `actionTriple` came 1.42 s in. On a real build that's a full 三连. Fixed in the pill, with a test. |
    | Right while a video opens (`F7`) | Pass | From 历史记录, resume point 04:37 of 08:34. Right 1 s after Select, before the first frame (7.1 s): play started at 04:47, not 0:10. |
    | 互动视频 (`F11`) | Pass | At the first branch point, HUD hidden, Select opened 选择分支 (A, B, 取消). B played its branch. |
    | Menu before playback (`F13`) | Pass | Menu 0.4 s after Select drew the HUD (title, 00:01/23:30, its buttons) with no error boxes, and the full rows 1.5 s later. No Flutter error. |
    | 播放全部 (`F14`) | Pass | 稍后再看, 69 entries: 上一个, 下一个, 播放列表 (20). 下一个 played the list's second entry. 播放列表 opened on the current entry. |
    | The rest (`N7`, `N13`, `N17`, `N28`) | Pass | Focus labels at the screen's edges (更多, 全屏) stay inside it. Option lists open on the current row, entry 19 of 20 too. After 投币 → Back without paying, focus comes back, and the coin balance didn't change. The title changes with the list's entry. |

  * **Not checked**: a live room's SuperChat card. A live room's default 原画 can be above 1080p, which needs the user's go-ahead. A test covers it.
  * **Decoder**: every open showed `C2MtkVdecTv: sideband:0, bufferQueue:1, hwRender:1, secure:0, gdec:0` (`c2.mtk.avc.decoder`, AVC 1920 × 1080). All content was 1080p or below.
  * **Health**: `media.player` answered in 0.14 s before and 0.22 s after. The TV had been up 9 days. No crash, ANR or Flutter error, and the app kept one process all session. `TvExoPlayer` logged 12 load errors on the ripper's local proxy: timeouts while playing, and "unexpected end of stream" when a video was switched or closed. That's the network.
  * **A slip**: a key sequence meant for the player ran on the 稍后再看 page and opened its 即将移除该视频 confirmation, which was closed with Back. Nothing was removed; the list still had 69 entries.
  * **Afterwards**: `PiliPlus TV dev` is the clean `6338f8c` build, force-stopped. `无痕模式` ended with the process, and the watch history didn't change. The HUD layout and settings are as they were. adb is disconnected. On the Mac, the SDK patches are reverted and the worktree is removed.
  * **Seen on the way, outside this task**:
    * 播放列表 in 播放全部 holds only the list's first 20 entries (69 in 稍后再看), and doesn't load more at its end.
    * 上一个 isn't dimmed on the list's first entry.
    * Closing an option list leaves the HUD hidden, by design (`_showTvDialog`).
* **Next**: the next M19 task. The review's suggested order has `M19.7` next; the order is the user's.
* **Landed**: on `main` by [PR 51](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/51) on 2026-11-28 (merge `4c0ce3299`), which the user merged.

### [2026-11-28] Milestone M19 (Task `M19.7`): Settings Values That Break Playback — In Progress
* **Status**: 🔄 In Progress. Every item is in code with tests, and the TV checks pass. Checked on `<physical-tv>` (below), which found that 缓冲时长 0.1 s could still leave the player stuck; fixed and checked again. The user's listening is left.
* **Asked** (2026-11-28): after `M19.11` merged, `M19.7` is the review's next. It was offered to the user as the next task, with the order still theirs.
* **Files Changed**: `TvExoLoadControl.kt`, `TvExoRules.kt`, `TvExoAudio.kt`, `TvExoPlayer.kt` and their tests (`TvExoRulesTest.kt`, `TvExoAudioTest.kt`); `lib/tv/tv_exo_player.dart`, `tv_exo_settings.dart`, `tv_hud_exo.dart`, `tv_hud_actions.dart`, `tv_player_hud.dart`; `lib/plugin/pl_player/controller.dart` (a hook); `test/tv_exo_player_test.dart`, `tv_exo_hooks_test.dart`, `tv_player_hud_test.dart`; `docs/tv/PLAN.md`.
* **A rebuffer that never ends** (`F10`): loading stops at the time cap (缓冲时长, or 直播缓冲时长 in a live room), but playback waited for 2 s after a rebuffer (1 s at the start). With a cap below that, the buffer could never get there, and only a seek recovered.
  * `TvExoRules.startUs` is what playback waits for: `DefaultLoadControl`'s numbers, never more than the time cap. So a 0.1 s cap starts playback at 0.1 s.
  * `capUs` makes a cap too long to count in microseconds no cap; `ms * 1000` overflowed into a negative cap.
  * In Dart, `Infinity` (which threw in `round`) and `NaN` typed for 缓冲大小 or 缓冲时长 are no cap.
  * While the player waits (at the start, after a seek, in a rebuffer), it loads at least 2 s whatever the cap (`TvExoRules.loadUs`), and loads to the cap again once it plays. The bridge sets `TvExoLoadControl.buffering` from the player's state. Media3 only asks whether to start playback once the renderers are ready, and the TV's decoder needs more input than a 0.1 s cap before its next frame; the check on `<physical-tv>` found this (below). The setting still caps the buffer while playing, as decision 10 of `M17.6` has it.
* **dynaudnorm without `r`** (`F9`): a missing `r` was a target RMS of 0, so the gain sank to −40 dB within seconds. The dialog's own example did it. Now, as in ffmpeg, no target RMS means the gain that brings each frame's peak to `p`, from −40 dB up to `m`, smoothed as before. With `r`, nothing changes, so 动态压缩 (`r=0.9`) sounds as it did.
  * An `m` below 0.01 made `coerceIn` throw on the playback thread, which failed the audio sink. The gain's range now can't be empty.
* **Values the user types** (`N18`):
  * `TvExoNormalization` leaves out `NaN` and `Infinity` (both pass `double.tryParse`), and keeps each option it reads within ffmpeg's range: loudnorm's `I` −70 to −5 and `TP` −9 to 0; dynaudnorm's `f` 10 to 8000, `g` 3 to 301, `r` 0 to 1, `p` 0.1 to 1 and `m` 1 to 100. `p` starts at 0.1 rather than ffmpeg's 0, since a ceiling of 0 is silence.
  * Kotlin does the same in `TvExoDynamicNormalizer.Settings.of`, and a loudness gain or ceiling that isn't a number does nothing. So `f` can't overflow a frame's length and no value can fail the sink, whatever Dart sends.
  * 自定义's dialog checks what's typed before it closes (`customError`): loudnorm or dynaudnorm, each option this player reads a number in its range, and in loudnorm every option a number. The message says which option and why, under the text box. Typing `3` stored the dialog's own row value, which showed 「自定义」 and played off; it's refused now.
  * A value stored before this check plays with each option brought into range or set to its default, and the setting's description says so.
* **The HUD's 自定义** (`N16`): the list returns the pick, and the text box opens after it closes, through `_showTvDialog` (now generic, so it returns what the dialog pops). Before, the text box opened from inside the list's callback, while the list's `_showTvDialog` was still finishing. The toast says why 音量均衡 does nothing (`whyOff`): no loudness data, a measurement below −28 LUFS, or a filter this player can't run. Before, it said 本视频无响度数据 for all three.
* **Upstream's `num.parse`** (`N26`): upstream's `AudioNormalization.parse` reads every loudnorm option as a number and throws on `linear=true`, which failed the open. On TV the hook in `setDataSource` skips `audioFilterExtras`: ExoPlayer never read `lavfi-complex`, and it has the measured loudness from `loudnessExtras`. The 听音频 page still plays through mpv on TV and still parses the filter; the check when typed keeps such a value from being stored.
* **Verification**:
  * Dart: 7 new tests. `tv_exo_player_test.dart` has the buffer guard, the clamps and defaults for each option, the check when typed (each message, and that what passes, upstream's parse takes), and the toast's reasons. `tv_exo_hooks_test.dart` has the hook and the setting's description of a stored bad value. `tv_player_hud_test.dart` (`settings values that break playback (M19.7)`) has the HUD's 自定义 flow and the toast for a video below −28 LUFS and one with no data.
  * The toast test fails without the HUD change. The 自定义 flow test passes on the old code too: the text box got focus and focus came back either way in the test's scene, so that half of `N16` is about the order of the dialogs, not a failure seen.
  * Kotlin: 4 new tests in `TvExoRulesTest` and `TvExoAudioTest`. The cloud session can't reach Google's Maven, so they were compiled with kotlinc 2.4.0 against small stand-ins for the Media3 classes they use (`C`, `MimeTypes`, `AudioProcessor`, `BaseAudioProcessor`), kept outside the repository: all 28 pass. With the old start threshold or the old gain for a missing `r`, the new tests for each fail. They still need a run on the user's Mac against the real Media3.
  * The TV checks as CI runs them, with all patches applied: analyze has no errors, warnings or infos in the changed files, and 372 tests pass (365 before, plus 7).
* **On `<physical-tv>`** (2026-11-28, at the user's request; driven from the user's Mac):
  * **Kotlin**: on the Mac against the real Media3, `TvExoRulesTest` 13/13 and `TvExoAudioTest` 15/15 (before the fix below). A worktree needs `flutter pub get` and `android/local.properties` before Gradle builds.
  * **Build**: `cf7ad46` as a `-Pdev` `android-arm` build, with temporary log lines never committed: one per dynaudnorm frame (RMS, peak, gains) and one each time playback starts after a rebuffer. `无痕模式` (仅本次) was on throughout.
  * **Results**:

    | Check | Result | What happened |
    | :--- | :--- | :--- |
    | 缓冲时长 0.1 s | Fail, now fixed | Five rebuffers (20 ms to 1.2 s) ended by themselves. The sixth didn't: buffering at 1.76 s with 370 ms buffered, past the cap, so nothing loaded, and the renderers weren't ready, so playback was never asked to start. About 4 s later Media3 threw "Player stuck buffering and not loading", shown as `ERROR_CODE_FAILED_RUNTIME_CHECK`. A retry did the same. The AVC 1080p30 decoder holds about 350 ms of input. |
    | 缓冲时长 0.5 s | Pass | 37 rebuffers in 3 minutes, all ended by themselves with no seek: median 1.44 s, longest 13.9 s, 89 s in all. Playback started after a rebuffer at the cap, 500 ms, 31 times. |
    | 直播缓冲时长 0.1 s | Pass, no stall | 直播默认画质 set to 超清 first; Bilibili's play info gave quality 250, and the room played 1280 × 720 AVC over FLV. No rebuffer in 4 minutes 15 s: FLV loads continuously, so the cap never bit. HLS wasn't tried, since 切换路线 stores its choice for good. |
    | 自定义 in 设置 | Pass | `3`, `dynaudnorm=f=NaN` and `loudnorm=I=-18:linear=true` were each refused with the message under the text box and the dialog left open. The example was taken, and the setting's description showed it. |
    | 自定义 in the HUD | Pass | The list closed, then the text box opened with the caret in it. The D-pad reached 确定, and focus came back to the player. The example applied at once. |
    | Levels | Pass | The same 65 s of a commentary video (narration over game audio and music, 1080P60). 动态压缩: gain median +19.9 dB, at its 10× ceiling in 154 of 260 frames, output peak 0.5 in 93 % of frames: heavily limited, as before. The example (`dynaudnorm=f=250:g=5:p=0.5`): gain median +7.0 dB (+2.0 to +18.6), output peak median 0.50, at 0.45 or above in 68 % of frames, never near the −40 dB floor. |
    | 标准's toast | Not found | Three videos tried; all had loudness data. The test covers it. |

  * **Decoder**: every open showed `c2.mtk.avc.decoder`, `hwRender:1, gdec:0`. Everything was 1080p or below.
  * **Health**: `media.player` answered in 0.17 s before, 0.16 s midway and 0.23 s after. The TV had been up 9 days. No crash, ANR or Flutter error; the only player errors were the two stuck-buffering ones.
  * **Slips**: on one video two key batches landed after the HUD had hidden, so Right seeked twice and Select paused once (seeks only, `无痕模式` on). The TV's Gboard was switched from pinyin to English for typing and back at the end.
  * **Afterwards**: the clean `cf7ad46` build installed, not running; 缓冲时长 180 s, 直播缓冲时长 不限制, 直播默认画质 原画 and 音量均衡 关闭, as they were, checked on screen; `无痕模式` ended with the process; adb disconnected. On the Mac, the SDK patches are reverted and the worktree is removed.
* **The fix after the run**: the 2 s while waiting, above. `TvExoRulesTest` has a test for it (29 Kotlin tests pass here against the stand-ins), and the load control, compiled against stand-ins for its Media3 classes, keeps loading at 370 ms buffered while waiting and stops at the cap while playing.
* **Run again on the fix** (2026-11-28, the same evening, after the user's "continue"):
  * **Kotlin**: on the Mac against the real Media3 at `9c0b052`: `TvExoRulesTest` 14/14, `TvExoAudioTest` 15/15.
  * **Build**: `9c0b052` with temporary log lines, never committed: each playback state, each change of `buffering`, each start after a rebuffer, and each `configure`. The same 1080p AVC video as before; `无痕模式` on.
  * **缓冲时长 0.1 s**, 317 s from the first frame: never stuck, with no stuck error, failure screen or load error. 176 rebuffers, every one ended by itself: median 0.10 s, p90 1.7 s, longest 5.0 s, 98 s stalled in all (31 %). The buffer when each ended: median 828 ms, from 80 ms to 4 s.
  * Why so many short ones: while waiting it loads toward 2 s, but playback starts at the 0.1 s cap, and once it plays it loads only to the cap. 59 of the playing stretches were under 0.2 s. Waiting for 2 s after a rebuffer, as `DefaultLoadControl` does, would give fewer and longer stalls; it isn't done, since the task was a player that recovers, and a live room with a small 直播缓冲时长 wants to start as soon as it can.
  * **Seeks** at 0.1 s, ±10 s from the HUD, four times: three resumed by themselves after 10 to 14 s, and one forward seek hadn't after 28 s, with two timeouts on the ripper's local proxy in that time and no stuck error. The network was slow that evening (adb pulls at 0.2–0.4 MB/s), so this doesn't separate the fix from the network.
  * **The same video that evening**, from the start each time:

    | 缓冲时长 | Played | Rebuffers | Median / longest | Stalled | Buffer when each ended (median) |
    | :--- | :--- | :--- | :--- | :--- | :--- |
    | 0.1 s, `9c0b052` | 317 s | 176 | 0.10 / 5.0 s | 31 % | 828 ms |
    | 0.5 s, `9c0b052` | 148 s | 26 | 3.2 / 5.7 s | 54 % | 1093 ms |
    | 180 s (the user's), `9c0b052` | 113 s | 15 | 3.1 / 13.6 s | 52 % | 2172 ms |
    | 0.5 s, `cf7ad46` | 185 s | 37 | 1.4 / 13.9 s | 47 % | – |

    The default 180 s stalled about as much as 0.5 s, so the network couldn't keep up with this stream that evening, whatever the cap. No run got stuck.
  * **Decoder**: `c2.mtk.avc.decoder`, `hwRender:1, gdec:0` on every open, all 1080p. **Health**: `media.player` answered in 0.19 s before and 0.21 s after; up 9 days; no crash, ANR or Flutter error.
  * **Afterwards**: the clean `9c0b052` build installed, force-stopped; 缓冲时长 back to 180 s, checked on screen; Gboard back to 拼音 (the first run had left it on English); adb disconnected. On the Mac, the patches are reverted and the worktree is removed.
* **Next**: the user listening to 动态压缩 and `dynaudnorm=f=250:g=5:p=0.5` on `<physical-tv>`, which has the build. Then `M19.7` is done.

### [2026-11-29] Milestone M19 (Task `M19.9`): The Fresh-Link Path — Done
* **Status**: ✅ Done. Every item is in code with tests, the TV checks pass, and the check on `<physical-tv>` passed (below), after the user's "Go" the same evening.
* **Asked** (2026-11-28): after `M19.7` merged, the user wrote: "I'm not at the TV right now, so if possible get a few tasks fixed together and hold the tests forlater in case they need me." `M19.9` is the review's next after `M19.7`, and `M19.8` follows it.
* **Files Changed**: `lib/tv/tv_exo_player.dart`; `lib/pages/video/controller.dart` (three hooks); `test/tv_exo_player_test.dart`, `tv_exo_hooks_test.dart`; `docs/tv/PLAN.md`.
* **A fresh link resumes a paused video** (`F4`):
  * While a refetch's query runs, the player keeps its play intent (`_refetchPlay`). It starts as the state when the link failed. Select on the failure screen counts as play. Each play or pause after that updates it, Home's pause among them (`M17.2`).
  * The hook in upstream's `playerInit` puts `TvExoPlayer.refetchAutoplay` ahead of upstream's `autoplay ?? _autoPlay.value`, which is true once a video has played. It is `null` off this player and outside a refetch, so upstream's choice stands there.
  * `setDataSource` pauses before the reopen and `playIfExists` plays after it, through the same play and pause, so the intent stays as the user left it.
* **下集 during a refetch plays the old episode** (`F8`):
  * `_queryVideoUrl` notes the `cid` it asks for. After the answer, the quality supplement (which asks again with the page's `cid`) and the TV's stream filter, the hook asks `TvExoPlayer.isStaleQuery`. If the page moved on, it queries the page's `cid` as the episode change would have (`fromReset: false`, so the new episode's progress and SponsorBlock), still holding `isQuerying`. So a further 下集 is caught the same way.
  * The refetch under way gives up its play intent, so the new episode plays as upstream's episode change does, its pause before the change notwithstanding. It also gives up its spent fetch, so the new episode may fetch a fresh link of its own.
  * A failed answer for the old `cid` isn't asked again. During a refetch that ends on the failure screen (`V21`), and Select there fetches the page's `cid`.
* **A failed fetch leaves fullscreen** (`V21`): the hook in upstream's error path shows only the toast while this player fetches a fresh link (`TvExoPlayer.isRefetching`). `_autoPlay`, `videoState` and fullscreen stay, and `_refetch` ends on the failure screen, as for a fetch that opens nothing (`M17.6` decision 4).
* **Errors dropped during a refetch** (`V23`): `_onError` no longer returns while `_refetching`. `_refetch` bumps the `gen`, so the failing open's events are already dropped in `_onEvent`, and an error here can only be from the open the refetch made. That open now retries or fails as any open does. `_canRefetch` is false while a refetch runs, so its 403 retries instead of fetching inside the fetch.
* **`_refetches` for a new media** (`V30`): `open()` resets it for a new media, except the refetch's own open (its link differs too). A fresh link that is refused again ends on the failure screen, not in a loop of fetches.
* **Not changed**:
  * `tv_hud_exo.dart`'s `_refetchLink` is as it was. Upstream's `queryVideoUrl` takes no `autoplay`, so the intent goes through the player.
  * `M19.4` (the 2-minute stall) is still its own task. This shares `_refetch` with it but doesn't change when a refetch starts.
  * Upstream's other error path, 视频资源不存在 (an answer with no streams), still leaves fullscreen. The review named only the failed request.
  * A refetch after a direct 403 that ends on the failure screen says 已重试 3 次, though no retry ran. That is `M19.8`'s `N6`, which comes next.
* **Verification**:
  * Dart: 8 new tests in `tv_exo_player_test.dart` (`a fresh play link (M17.11 review)` › `M19.9`), and the three hooks' places in `tv_exo_hooks_test.dart`.
  * The tests drive the page's re-query as the hooks see it: `playerInit` reads `refetchAutoplay` and opens the fresh link with it.
  * With each fix undone in turn, its tests fail: `V23`'s guard, `V30`'s reset, `F4`'s intent (two tests) and `F8`'s hand-over.
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 380 tests pass (372 before, plus 8).
* **On `<physical-tv>`** (2026-11-29, driven from the user's Mac at the user's "Go"):
  * **Build**: `dc9f9b1` as a `-Pdev` `android-arm` build. Two temporary builds, never committed, added log lines and triggers fired over adb: a synthetic 403, opens that fail, a held or failed answer for the refetch's query. Nobody waited 2 hours for a real expiry: the synthetic 403 takes its place, and it reaches `_onError` as a real one does. `无痕模式` (仅本次) was on.
  * **Video**: one with 4 parts, 1080P 高码率 AVC. Every decoder start showed `c2.mtk.avc.decoder`, `hwRender:1, gdec:0`, 1920 × 1080. The network was slow (41 load timeouts on the ripper's proxy, up to 49 s to a reopen's first frame).

    | Check | Result | What happened |
    | :--- | :--- | :--- |
    | A paused video's fresh link | Pass | Paused on P1 at 0:17. The 403 refetched, `refetchAutoplay` gave `autoplay=false`, and the fresh link opened paused at 17,232 ms. It reached READY still paused, on the same frame. |
    | Home during a stall's retries | Pass | P2 playing, then failing opens. Home during retry 1 paused it, retries 2 and 3 opened paused, and the refetch opened with `autoplay=false`. Nothing played over the launcher. |
    | 下集 during a refetch | Pass | The refetch's answer was held 20 s on P1 at 2:39, and 下集 was pressed during the hold. The log showed the query for P1's `cid` as stale, then a query for P2 with `fromReset=false`. P2 played from 0:00 with its own title, length and danmaku. |
    | A failed refetch | Pass | A 403 at 0:23.7 with the answer forced to fail: fullscreen stayed, with 视频链接打开失败（HTTP 403），已停止播放 (so `M19.8`'s `N6` text). Select fetched again and played at 23.7 s. |

  * **Seen, not changed**:
    * On return from Home, the video plays again. Upstream's `didChangeAppLifecycleState` (`lib/plugin/pl_player/view/view.dart`) pauses a playing video on the way out and plays it on the way back. A plain Home and back does the same. So the fix keeps the launcher quiet, but the return plays, as for any Home.
    * After a failed refetch, the danmaku stay frozen over the failure screen.
  * **Health**: `media.player` answered in 0.29 s before and 0.23 s after; no crash, ANR or Flutter error. Afterwards the clean `dc9f9b1` build was installed, no setting had changed, and on the Mac the SDK patches were reverted and the worktree removed.

### [2026-11-29] Milestone M19 (Task `M19.8`): Playback State on ExoPlayer — Done
* **Status**: ✅ Done. Every item is in code with tests, the TV checks pass, the bridge builds and its Kotlin tests pass on the user's Mac, and the check on `<physical-tv>` passed (below).
* **Asked** (2026-11-28): the same request as `M19.9`'s, a few tasks fixed together with the device checks held. `M19.8` is the review's next after `M19.9`.
* **Files Changed**: `lib/tv/tv_exo_player.dart`; `TvExoPlayer.kt`, `TvExoRules.kt` and `TvExoRulesTest.kt`; `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`.
* **Play after the end** (`F12`): mpv pauses at the end of a video (`keep-open`), and media_kit's `play()` seeks to 0 first when it has completed. Media3 keeps `playWhenReady` at the end and ignores it there.
  * When a video reaches the end while playing, the player now pauses the bridge. A seek after the end stays paused, as on mpv. Before, it played on.
  * `play()` at the end seeks to 0 first, so Play and upstream's Play/Pause restart the video.
  * A seek leaves the ended state at once (buffering, as Media3's seek does). So a seek to 0 and then Play (upstream's 循环) seeks once, by the code, and doesn't report the end a second time.
  * A live room that ends still reconnects; nothing above applies to it.
* **No spinner for an open that starts while buffering** (`V17`): upstream's `setDataSource` clears `isBuffering` before each open, and media_kit's streams drop repeated values.
  * So an open with `play: false` (upstream's) while the player buffers now sends "not buffering", then "buffering". The spinner shows, and upstream's own retry check (`isBuffering && buffered == 0`) works again.
  * The open is paused, so upstream's buffering listener counts no stall for the thread ripper. Upstream's `refreshPlayer` (`play: true`) keeps its flag, so it gets neither.
* **听视频 off reloads** (`V26`): the bridge's `tracks` event now fills `state.tracks`, with one entry per track after `auto` and `no`, ids only. Upstream's switch sees more than two video entries and turns the picture back on (`setVideoEnabled`) instead of calling `playerInit`. An audio-only open lists no video track, so turning 听视频 off there still reloads, which fetches the picture. A new media starts from media_kit's default until its tracks come.
* **`_openMedia` races** (`V6`):
  * The open notes its `gen`. After each round trip (making the bridge, `setNormalization`) it sends nothing if a newer open, a failure or a dispose came meanwhile, or if another player took the bridge.
  * It sends the play intent as it is then, so a pause during the round trip opens paused.
  * A failure from a superseded open is dropped, so nothing is added to a disposed player's streams.
* **A stale `_lastError`** (`N10`): each open clears it. Select after an open the bridge refused now reopens that media, and shows its own reason. Before, an earlier media's recoverable error made it fetch a fresh link and show that media's text.
* **Permanent IO errors** (`N6`):
  * Media3's 2005–2008 (file not found, no permission, cleartext not permitted, read position out of range) are now the `io` kind in `TvExoRules.errorKind`. It isn't recoverable, so the failure screen shows at once: 视频链接打开失败（…），已停止播放.
  * The failure text counts the retries that ran: 已重试 N 次 after N retries, 已停止播放 after none. So a 仍要尝试 and a direct 403's fresh link no longer claim 3 retries. That was the note in `M19.9`'s entry.
* **Audio processors shared across players** (`V25`): `create` makes new `TvExoLoudnessProcessor` and `TvExoDynamicNormalizer` for each Media3 player, with the current settings. A release that times out leaves the old playback thread with its own processors.
* **`isLive` at retry time** (`V31`): only `open()`, which upstream calls from the page, reads the global `isLive`. This player's own reopens (a retry, Select, a fresh link's) keep the open's value. So a video's retry after a live room opened over its page reopens it as a video.
* **`shouldUseDetachedSurface`** (`V27`): `PlaneVideoRenderer` returns false, as it already does for the placeholder surface. So on API 35 and up a lost surface still releases the decoder (`M17.6` decision 3). Checked against Media3 1.11.1's source: the method is `protected` and open, and it is `SDK_INT >= 35 && codecInfo.detachedSurfaceSupported` there.
* **The subtitle download** (`N20`): the 15 s limit now covers the request, the headers and the body, and the client always closes with `force`. So a body that stalls, or a status that isn't 200, can't hold a connection open.
* **Verification**:
  * Dart: 11 new tests in `tv_exo_player_test.dart` (`playback state (M19.8)`), and the failure text tests updated for the retry count and `io`.
  * With each fix undone in turn, its test fails: the pause at the end, the seek in `play()`, the buffering pair, the track list, the play intent and the `gen` check in `_openMedia`, the cleared error, the open's `isLive`, and the subtitle's timeout (which then waits out the test's 30 s).
  * The subtitle test runs against a local server through a real `HttpClient`. The test binding answers every request with 400 by itself, which made a first version pass on the old code.
  * `V25` and `V27` need Android and Media3's player, so a source check in the same group keeps the two overrides in place; the device check is the record.
  * Kotlin: `TvExoRulesTest`'s error kinds test has 2003 and 2005–2008, and `io` among the kinds that aren't retried. Compiled with kotlinc 2.4.0 against the stand-ins for Media3 kept outside the repository, as for `M19.7`: all 29 pass, and without the `io` line the test fails at 2005. `TvExoPlayer.kt` can't be compiled here (Google's Maven is blocked), so the bridge's build waits for the Mac.
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 391 tests pass (380 before, plus 11).
* **On the user's Mac** (2026-11-29): `TvExoPlayer.kt` compiles against the real Media3 1.11.1, with the `shouldUseDetachedSurface` override and the processors made in `create`. `TvExoRulesTest` 14/14 and `TvExoAudioTest` 15/15. The TV runs API 34, so `V27`'s override never applies there; `V25` and `V27` are checked by the build only.
* **On `<physical-tv>`** (2026-11-29, the same run and builds as `M19.9`'s, on the same 4-part 1080P video):

  | Check | Result | What happened |
  | :--- | :--- | :--- |
  | Play after the end | Pass | P2 ended under 播完暂停. Play went to 0:00 and played. After another end, a seek through upstream's `seekTo` (which doesn't ask to play) to 2:30 stayed paused. |
  | A quality change during a stall | Pass | The network stalled every few seconds at the user's 180 s, so 缓冲时长 wasn't touched. A change to 1080P 高清 in a stall opened with `play=false`, and the stream sent "not buffering", then "buffering". Upstream set `isBuffering` and the spinner showed. The change back did the same. The changes went through a trigger, so 默认画质 was never saved. |
  | 听视频 on, then off | Pass | On: the picture went and the audio played on. Off: the picture came back after a rebuffer of about 12 s on the video track, with no open, no `playerInit` and the same `gen`. The position ran on. Three tracks were listed. |
  | A failed open's reason | Pass | A network error on P2, then 下集 before its retry. P3's opens were made to fail at the bridge: ExoPlayer 启动失败（java.lang.NullPointerException…）, P3's own text. Upstream's autoplay reopened P3 once (not a refetch), and Select later played it. |

  * **Seen, not changed**: the HUD's Left and Right always play after their seek (`tv_player_hud.dart`, `seekTo(target).whenComplete(_pl.play)`), at the end and mid-video alike. So with the remote, a seek after the end plays on. That's the HUD's choice, not `F12`. Whether a HUD seek should keep a pause is the user's call.
  * **Slips**: a few keys landed after the HUD hid (Right seeked +10 s about four times, Select toggled once or twice), all in `无痕模式`. 点赞, 投币 and 收藏 in 更多 were passed over, not pressed.
  * **Health and afterwards**: as in `M19.9`'s entry.

### [2026-11-29] Milestone M19 (Task `M19.12`): Focus Engine and SDK Patches — In Progress
* **Status**: 🔄 In Progress. Every item is in code with tests, and the TV checks pass. `N9` was checked and needs no change (below). The check on `<physical-tv>` waits for the user.
* **Asked** (2026-11-29): after PR 53 merged, the user wrote "Merge and continue", with the device checks held for later as before. `M19.12` is the review's next after `M19.8`.
* **Files Changed**: `lib/tv/adapters/tv_focus_adapter.dart`, `lib/tv/tv_focus_layers.dart`, `lib/tv/tv_navigation.dart`; `lib/scripts/tv_gesture_detector.patch`, `lib/scripts/tv_ink_well.patch`, `lib/scripts/material/tv_ink_well.patch`; `test/tv_navigation_test.dart`; `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/PLAN.md`.
* **Focus after a popup's item pushes a page** (`F3`, `N8`):
  * A new `tvIsNodeCovered` says whether a node's route is covered or its scope inactive. A route sets `skipTraversal` on its scope only when it next builds, so in the frame a page is pushed only `isCurrent` shows it.
  * The three restorers skip a covered trigger: the modal layers' `_restoreTarget` (and its recovery in the trigger's scope), the inline sheets' give-back, and `TvNavigationObserver.didPop`. Focus then stays on the new page.
  * The paths: a card's ⋮ → 访问：<UP主> (the menu pops itself, then the item pushes), the account dialog's 登录 and the appeal dialog's 申诉 (`Get.back(); Get.toNamed(…)`), and an inline sheet whose button closes it and pushes a page.
* **The ring follows an item that layout moves** (`F15`): the frame check's offset signature now adds a sliver's paint offset in its viewport and a grid item's cross-axis offset. So a header that grows, or a card that a new first card moves one column, gets a new ring in the same frame. The sum is a change signature, not a position, so the cross-axis offset goes on `dx` whatever the axis.
* **Select on a patched GestureDetector** (`V11`):
  * Select, Enter, Space or the game pad's A now fires `onTap` when it comes up. Held for `kLongPressTimeout` (500 ms), it fires `onLongPress` once and drops the tap; the repeats do nothing more. Before, a key-down tapped and every repeat long-pressed, about 20 times a second.
  * So holding Select on a song title on the music page copies it once and doesn't search, and the video title copies and toasts once.
  * A release whose press started elsewhere is no tap: a Select that opens a page no longer taps what gets focus there on key-up. A press is dropped when focus leaves before the timer fires.
  * One press is live at a time, in a static `_DirectionalPress`, so cards still build no per-build closures (`REVIEW.md` §2). With only `onLongPress`, a short Select now does nothing and no longer reaches an ancestor's action. The two upstream detectors with only `onLongPress`, the video title and a 私信 message (`chat_item.dart`), have no tap above them in their pages.
  * `ARCHITECTURE.md` (`C7`, the patch diagram) and `REVIEW.md` §2 described a 650 ms hold timer and a `_GestureDetectorDirectionalFocus` that never existed. Both now describe the patch as it is.
* **The InkWell patch off TV** (`V12`, `N24`), the same change in both copies:
  * The tap down and up and the long press that the patch adds to `activateOnIntent` run only in directional navigation. Off TV, Enter and Space on an InkWell with only tap down and up, or only a long press, do nothing, as in stock Flutter.
  * The key handler goes on the node only in directional navigation, and never over a handler the caller's own `FocusNode` has (`FocusNode.attach` keeps the node's handler only when the widget passes none). A first version broke four path tests: a lazy list hands a card's node to a new InkWell, and the node kept the old one's handler, which then asked a defunct state for its context. The patch now notes the handlers it put on nodes (an `Expando`) and replaces only those, and the handler returns early once its state is unmounted.
  * Space joins the select keys. A held press is dropped when the InkWell leaves the tree (without callbacks, as a pointer's tap is), and cancelled with `onTapCancel` when it is disabled or stops having tap down and up without a tap. `activateOnIntent` checks `mounted` between `onTapDown` and `onTapUp`.
* **A focus change while a narrower pass is pending** (`N9`, plausible): checked, no change.
  * The narrower passes (`layers`, `sheets`, `scope`, `invalid`) are queued only from the persistent frame callback, after layout, and run in the same frame's post-frame callbacks. `select` runs at once from the key handler.
  * `_onFocus` runs from the focus manager's microtask or the app's resume, never inside a frame. So it can't see one of them pending, and a focus change they make reaches `_onFocus` after they ran, which queues a focus pass with the reveal.
  * What `_onFocus` can see pending is a focus pass, which reads the focused node when it runs. If the passes are ever queued from elsewhere, `N9` comes back.
* **Verification**:
  * 16 new tests in `tv_navigation_test.dart`: `focus after a popup that pushes a page (M19.12, F3)` (3), `the ring follows an item that layout moves (M19.12, F15)` (2), `Select on a patched GestureDetector (M19.12, V11)` (5) and `the InkWell patch (M19.12, V12, N24)` (6). The old long-press test now holds Select for `kLongPressTimeout`.
  * Without the fixes, the three `F3` tests fail with focus on the covered page's tile, and both `F15` tests with the ring at the old place. On the old gesture patch, 3 of the 5 `V11` tests fail; the release test and the off-TV test pass on both. On the old InkWell patches, all 6 `V12` tests fail.
  * Each new patch reverts and reapplies cleanly over the others (`git apply -R`, then `git apply`, byte for byte), and `tool/tv_patch.sh status` shows all applied.
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 407 tests pass (391 before, plus 16).
* **Left for `<physical-tv>`**:
  * ⋮ → 访问：<UP主> on a home card, and 登录 in the account dialog: focus on the new page, and Back returns to the card.
  * A held Select on a music page song title (copies once, no search) and on the video title (one toast).
  * A card grid that reflows, and a page whose header grows, with the ring following.
  * 三连 held on 点赞 (`ActionItem`, an InkWell with tap down and up), and Space on a keyboard if one is at hand.

### [2026-11-29] Milestone M19 (Task `M19.13`): Live Rooms and Plain-HTTP Streams — In Progress
* **Status**: 🔄 In Progress. `N2` and `V5` are in code with tests, and the TV checks pass. `V24` and `V29` need the device first, as the plan says, and wait with the check on `<physical-tv>` for the user.
* **Asked** (2026-11-29): the same request as `M19.12`'s ("Merge and continue"), with the device checks held. `M19.13` is the review's next after `M19.12`.
* **Files Changed**: `lib/tv/tv_hud_actions.dart`, `lib/tv/tv_player_hud.dart` (an import), `lib/tv/tv_exo_hud_text.dart`, `lib/tv/tv_exo_player.dart`; `test/tv_player_hud_test.dart`, `tv_exo_hooks_test.dart`, `tv_exo_player_test.dart`; `docs/tv/PLAN.md`.
* **切换路线's FLV HEVC rows** (`N2`): on ExoPlayer, 切换路线 no longer lists FLV with HEVC.
  * `initLiveUrl`'s TV hook plays that choice as HLS fMP4 with HEVC, whose hosts have their own rows under their own header. The FLV row's host index picked another HLS host, or the first, and marked another row or none.
  * So each row now plays the host it names, and after a saved FLV HEVC choice the HLS fMP4 HEVC host that plays is the row marked.
  * A room with FLV HEVC and no HLS fMP4 HEVC keeps upstream's choice, which the failure screen explains, as before. Its row isn't listed either, since ExoPlayer can't play it.
  * `TvExoHudText.routeLabel` loses its `HEVC (fMP4)` form, which no row uses now, and its format argument.
* **A live end spends one try** (`V5`): the bridge reports an end twice (`onPlaybackStateChanged`, then `onIsPlayingChanged`, both through `sendState`). `_onState` now starts a reconnect only when none waits. So a room that keeps ending gets its five reconnects. Before, each end took two tries, and the room failed on its third end, after two reconnects.
* **Plain-HTTP streams** (`V29`, plausible), traced in the code; the device decides:
  * Media3's `DefaultHttpDataSource` goes through the platform's stack, which obeys `network_security_config.xml` (cleartext only to `127.0.0.1`). mpv's sockets didn't. Cross-protocol redirects are allowed, so an https→http redirect reaches the same policy.
  * Upstream's `VideoUtils.getCdnUrl` already makes the known plain-HTTP families https: an mcdn address with a port (`/v1/resource`, through `proxy-tf-all-ws`), a PCDN `szbdyd.com` host, and an mcdn `upgcxcode` path. A `upos` mirror keeps the scheme the API sent. Only CDN 基础URL（不推荐）, 备用URL and URL kinds it doesn't know pass the API's URL through.
  * A live room uses the API's hosts, or the user's 直播CDN.
  * Since `M19.8` (`N6`), Media3's 2007 (cleartext not permitted) is the `io` kind: the failure screen shows at once, not after about 20 s of retries as the plan says.
  * What's left is the device: the `[TvExoPlayer] open` log lines show each URL's scheme and host. If any `http://` host other than `127.0.0.1` shows up, allowing it or rewriting it to https is the next step.
* **A WebView over a live room** (`V24`, plausible): not changed. The plan asks for a check on the device first: 粉丝团 over a live room, to see whether the room's transparent surface hides the WebView.
* **Verification**:
  * 2 new tests: `a live end reported twice still gets five reconnects (V5, M19.13)` in `tv_exo_player_test.dart`, and `on ExoPlayer, 切换路线 has no FLV HEVC rows…` in `tv_player_hud_test.dart`. The M17.10 route label test and the live HUD walk on ExoPlayer now expect no FLV HEVC row.
  * Without the fixes, the `V5` test fails on the third end, and the `N2` test fails with the FLV HEVC rows back.
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 409 tests pass (407 before, plus 2).
* **Left for `<physical-tv>`** (live rooms at 1080p and below, or with the user's go-ahead above it):
  * 切换路线 in a room with FLV and HLS fMP4 HEVC: each row plays its host, and the playing one is marked.
  * 粉丝团 over a live room (`V24`): whether its page shows.
  * The `open` log lines over a session of videos and rooms (`V29`): the schemes and hosts.
  * A live end's five reconnects, if a room can be made to end (a temporary trigger, never committed).

### [2026-11-29] Milestone M19 (Task `M19.14`): Quality Checks and Labels — In Progress
* **Status**: 🔄 In Progress. `N3`, `V16`, the AAC fallback (`V10`) and the four label items (`V20`, `V22`, `N11`, `N22`) are in code with tests, and the TV checks pass. The check on `<physical-tv>` waits for the user.
* **Asked** (2026-11-29): the same request as `M19.12`'s ("Merge and continue"), with the device checks held. `M19.14` is the review's next after `M19.13`.
* **Decided** (2026-11-29): the user chose "Fall back to AAC" for `V10`, against the risk `M17.2` had accepted (a track the TV can neither decode nor pass through plays silent, with a toast).
* **Files Changed**: `lib/tv/tv_exo_qualities.dart`, `tv_exo_player.dart`, `tv_exo_support.dart`, `tv_exo_test_page.dart`; `lib/pages/video/controller.dart` (one hook and one argument); `TvExoPlayer.kt`, `TvExoRules.kt` and `TvExoRulesTest.kt`; `test/tv_exo_hooks_test.dart`, `tv_exo_player_test.dart`; `docs/tv/PLAN.md`, `docs/tv/REVIEW.md` (`R39`).
* **A frame rate sent as a ratio** (`N3`): `TvExoQualities.frameRate` reads `29.970` and `16000/672` alike, and gives `null` for anything else or a zero denominator. The pre-flight check, the quality list's report and 解码能力's test page use it. No sample here has a ratio yet.
* **仍要尝试 survives a reopen** (`V16`):
  * `restore` now also marks the stream as tried, per play link. A new hook in `playerInit`, before `setDataSource`, sets `TvExoPlayer.tryAnywayNext` again when the stream it opens is marked. So Back to the page, an 音质 change and 听视频 off reopen it as a try instead of refusing it with "无法播放".
  * Each open is still one try with no automatic retry. A new play link (a fresh fetch) starts unmarked.
  * The flag is now used up by the page's `open` only. The player's own reopens (a retry, a fresh link) leave it, so a pending retry can't take it. Select on a failed try reopens it as an ordinary open, as before.
* **Labels**:
  * The measured fps (`V20`): the bridge counts frames over a window at one speed and divides by it (`TvExoRules.contentFps`). A speed change starts a new window. At 2×, 播放信息 now reads the video's own rate, not 1080P120.
  * A reused decoder (`V22`, and `R39`'s video half): Media3 keeps a running codec across opens when the next stream fits it, and then sends no decoder-initialized event. The bridge cleared both names at each open, so 播放信息 showed no decoder, decoded E-AC-3 read as passthrough (音量均衡 greyed out), and Dolby Vision read as HDR10 or HLG. Now a name lasts until Media3 releases that decoder (`onVideoDecoderReleased`, `onAudioDecoderReleased`, `TvExoRules.afterRelease`), and the release sends the format again. Dart takes the bridge's name as it comes, so a switch to passthrough, which releases the codec, reads as passthrough.
  * Dolby Vision `8K30` (`N11`): the level table had no `8K30`, so 解码能力 called 1024 `8K60` and showed 2048 raw. `8K30` now comes before `8K60`, as in `CodecProfileLevel`.
  * A bare quality code (`N22`): a quality with a 仍要尝试 suffix and no `new_description` showed its code. It now gets the same name as the report's.
* **An AAC fallback when E-AC-3 can't play** (`V10`, plausible; the user's decision):
  * `TvExoQualities.onTv` now also asks the bridge's `audioSupport` for the page's audio streams, and drops those it answers `no` (neither decoded nor passed through) before upstream's `findTargetAudio` picks. So on such a TV a saved 杜比全景声 gets the next one down that plays, 192K AAC at worst, instead of silence.
  * A stream with no answer stays, and when every stream is `no`, the list stays as served: the old toast still says why it's silent.
  * When the saved 音质 was dropped, a toast says so: "杜比全景声：无法在当前音频输出上播放，本次使用 192K".
  * The ask is fresh at each play link, since a soundbar plugged in later changes the answer. 音质's rows read the same cached answer as before.
  * The hook passes the saved 音质 (`cacheAudioQa`) as `preferAudio`, for the toast.
* **Verification**:
  * New Dart tests: the `N3` frame rate, the `N22` name, an `N11` assertion in `codec strings in words`, `V16` off TV and on TV in `the quality list`, a `V16` assertion and the `V10` argument in the hook places test, the `V10` drop and its toast's words, the fresh ask, and in `tv_exo_player_test.dart` the `V16` flag past a retry, the `V22` names (with the bridge's release listeners read from the source) and the `V20` window (read from the source).
  * New Kotlin tests in `TvExoRulesTest`: `aDecoderNameLastsUntilItsOwnRelease` and `theMeasuredFrameRateIsTheVideosAtAnySpeed`. They ran on the JVM against stand-ins for Media3's constants, 31 tests passing. The Gradle run (`./gradlew :app:testDebugUnitTest`) and a build that compiles the two new listener overrides are left for a machine with the Android SDK.
  * Without the fix, the `V16` player test fails (the retry takes the flag).
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 418 tests pass (409 before, plus 9).
  * The audio answers are cached for the run, so the cache test now clears them first: the new tests ask for the same codecs.
* **Left for `<physical-tv>`** (1080p and below, or with the user's go-ahead above it):
  * 仍要尝试 on a refused stream, then Back and into the page again, and an 音质 change: it plays as a try each time.
  * 播放信息 at 2× (the fps label) and after a reopen that keeps the decoder (a second video in the same codec): the decoder names, passthrough or not, and a Dolby Vision video's HDR type.
  * 解码能力 on a Dolby Vision decoder that declares `8K30`, if the TV has one.
  * The AAC fallback, if an output can be found that neither decodes nor passes through E-AC-3 (the TV's speakers with passthrough off, perhaps): a 杜比全景声 video plays 192K with the toast. On the eARC output, 杜比全景声 still passes through.

### [2026-11-29] Milestone M19 (Task `M19.15`): CI and Tooling — Done
* **Status**: ✅ Done. Everything is in code, and the TV checks pass here and on CI. The Kotlin step's first run, on PR 54, passed (below).
* **Asked** (2026-11-29): the same request as `M19.12`'s ("Merge and continue"). `M19.15` is the review's next after `M19.14`.
* **Files Changed**: `.github/workflows/tv-checks.yml`, `tv-release.yml`, `tv-sync-build.yml`; `tool/tv_patch.sh`; `test/tv_exo_hooks_test.dart`; `docs/tv/PLAN.md`, `docs/tv/REVIEW.md`; `CLAUDE.md` and `.claude/skills/tv-checks/SKILL.md` (the Kotlin test command).
* **CI analyzes every upstream file the fork changes** (`N23`): `lib/common/constants.dart`, `lib/http/api.dart`, `lib/pages/about/view.dart` and `lib/pages/main/view.dart` join the list. They had no issues. The list now holds the 17 upstream Dart files that differ from `34980a145`. A new test fails when an upstream file that imports `lib/tv` is missing from it.
* **CI runs the Kotlin tests** (`R34`): the **TV analyze and tests** job now ends with `flutter build apk --config-only` (it writes the Gradle wrapper and `local.properties`, which the repository ignores) and `./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug` on Java 17. So the app's Kotlin is compiled on every pull request, which nothing did before: `M19.14`'s two listener overrides get their first compile here. The job's timeout goes from 30 to 45 minutes. Being in the same job, it is part of the required check, and of the checks before a release.
* **No tag outlives a failed release** (`tv-release.yml`): the tag is still pushed first, since `GITHUB_TOKEN` may not tag a commit whose workflow files differ from main's. A new `untag` job removes it when the run publishes nothing (a red check, a failed build, a cancel). Before, the tag stayed, and the next run moved it.
* **The sync moves main only after the checks** (`tv-sync-build.yml`, still disabled in Actions):
  * An upstream merge to build now waits on a holding branch, `tv-sync/pending`. The release job pushes it to main as a fast-forward, tags it and publishes, all after the checks and the build pass. If main moved during the run, the push fails and nothing is published. A merge of Markdown alone goes to main at once, as before.
  * So a failed run leaves main as it was. The second review's "pushes run twice on a failure" was this: the `SYNC_TOKEN` push to main started a second run, which built again. Now there's no push on a failure, and after a release the second run finds the release and stops.
  * The version is `pubspec.yaml`'s after the merge, as `tv-release.yml` reads it, not upstream's latest release tag. The tag is still used in the release notes.
  * A `cleanup` job deletes the holding branch, and a tag that names no release.
  * It can't be tried without enabling it, which would push to main. Its first run after `M19.2` should be watched.
* **`tv_patch.sh` patches the locked `material_ui`** (`V28`): it reads the version from `pubspec.lock` and fails if that copy isn't in the pub cache. With a newer copy beside it, it used to patch that one and report success. Checked here: with an empty `material_ui-1.99.0` folder added, `status` still reports all 39 applied, and with no `material_ui` in the lock it stops with an error.
  * `patch.ps1` is upstream's file and stays as it is. It deletes every cached `material_ui` before `flutter pub get`, so CI's only copy is the locked one.
  * The two scripts still keep their own lists. A new test reads `patch.ps1`'s Android set (29 Flutter patches, 10 `material_ui` patches) and fails when `tv_patch.sh`'s lists differ. Dropping `navigator.patch` from `tv_patch.sh` failed it.
* **Docs**: `REVIEW.md`'s patch count is 39 (29 Flutter SDK, 10 `material_ui`). Its "every patch checks directional mode" now says what `V12` found and what `M19.12` changed. `R34` is partly resolved: the test page in release builds is left.
* **Verification**:
  * 2 new tests in `tv_exo_hooks_test.dart`: `CI analyzes every upstream file that calls into lib/tv, and runs the Kotlin tests (M19.15, N23, R34)` and `tv_patch.sh applies the patches CI applies for Android, to the locked material_ui (M19.15, V28)`. Each failed with one file or one patch taken out.
  * The workflows parse as YAML. The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 420 tests pass (418 before, plus 2).
  * The Gradle step runs first on CI.
  * **CI's first run** (PR 54, 2026-11-29): the **TV analyze and tests** job passed, Kotlin step included. Gradle compiled the app's Kotlin (`compileDebugKotlin`, `M19.14`'s two listener overrides with it) and ran `TvExoRulesTest` and `TvExoAudioTest`: `BUILD SUCCESSFUL in 4m 23s`. The whole job took 8.5 minutes, inside the 45-minute timeout. The compile's warnings are deprecations and one always-true condition in `TvBridge.kt`, none new to this task.

### [2026-11-29] Milestone M19 (Task `M19.16`): Smaller Cleanups and the Review's Leads — In Progress
* **Status**: 🔄 In Progress. Every cleanup and lead is done, dropped with its reason, or moved (`PLAN.md`, `M19.16`'s **Outcome**). The fixes are in code with tests, and the TV checks pass here. A short check on `<physical-tv>` waits for the user (below).
* **Asked** (2026-11-29): the same request as `M19.12`'s ("Merge and continue"), with the device checks held. `M19.16` is the review's last.
* **Decided** (2026-11-29): for `N27` the user chose "All but cellular-only": on TV, the cellular quality defaults apply only when the TV reports a mobile connection with no Wi-Fi or Ethernet.
* **Files Changed**: `lib/tv/tv_exo_player.dart`, `tv_exo_view.dart`, `tv_exo_qualities.dart`, `tv_exo_settings.dart`, `tv_exo_subtitles.dart`, `tv_exo_support.dart`, `tv_player_hud.dart`, `tv_hud_actions.dart`, `tv_hud_exo.dart`, `tv_hud_groups.dart`, `tv_navigation.dart`, `tv_focus_layers.dart`, `tv_platform.dart`, `tv_app_exit.dart`, `adapters/tv_login_adapter.dart`; `lib/utils/connectivity_utils.dart` (the hook's one line, for the rename); `TvBridge.kt`, `TvExoPlayer.kt`, `TvExoAudio.kt` and `TvExoAudioTest.kt`; `test/tv_exo_player_test.dart`, `tv_player_hud_test.dart`, `tv_exo_hooks_test.dart`, `tv_navigation_test.dart`; `docs/tv/PLAN.md` (the outcome, and lead 14 under `M19.2`), `docs/tv/ARCHITECTURE.md` (the hook's name).
* **The leads fixed**:
  * **A held seek across an episode end** (lead 1): the HUD keeps the media its virtual seek target belongs to, and a held Right after 播放顺序 starts the next episode seeks it from its own position, not the last episode's target.
  * **A 片尾 skip at a Hi-Res video's end** (lead 2): confirmed by reading upstream's SponsorBlock. With 总是跳过, a segment that ends with the video seeked to its end, the FLAC guard landed 3 s short, inside the segment, and the skip ran again each second, with a toast each time. Now a seek into a Hi-Res FLAC video's last 3 s ends the video, as mpv's seek to the end does: Media3 is paused where it is, the position reads the end, `completed` fires once, and Media3's later states and positions don't undo it. Another seek, Play (which restarts it) or a new open clears it. The guard still sets where a retry opens.
  * **选集 during a 番剧's PV or 花絮** (lead 3): confirmed. The HUD lists the main episodes but kept `episodeType: .section`, so upstream looked the pick up in the PV's section and its 上集 and 下集 followed that list. The pick now passes `.episode`, as upstream's own 选集 does.
  * **A fresh link after 降低画质** (lead 4): confirmed. The refetch re-picked the saved quality. It now asks upstream with the quality that was playing, and puts the saved one back after, unless a 画质 pick saved another meanwhile.
  * **降低画质 off fullscreen** (lead 6): Down only plays it in fullscreen; on the page it moves the focus. The failure screen offers it only in fullscreen now.
  * **仍要尝试 with no decoder for the first codec** (lead 7): confirmed. A quality whose preferred codec has no decoder toasted that and never offered its second codec, which the TV can try. With 仍要尝试 on, the row now tries the first codec it can, in the preferred order.
  * **动态压缩's gain** (lead 8): confirmed against ffmpeg's `get_max_local_gain`, which takes the smaller of the RMS gain and p / the frame's peak. Ours took the RMS gain alone, so upstream's `r=0.9` raised most frames to the 10× cap and left the limiter to catch the peaks, which pumps and lifts the noise. The frame gain is now capped by the peak's. The gain still rises toward `m` in digital silence, as ffmpeg's does.
  * **The view after dispose** (lead 9): confirmed by a test that failed with Flutter's "used after being disposed". The merged listenable is built once and lives with the player.
  * **A moment of playing at an open** (lead 10): confirmed in code. Media3 reports the new media's first state while it still has the last one's playWhenReady, and Dart took that over its own. The bridge now sends no state while an open sets up its media, and one after.
  * **The buffer at 2×** (lead 15): a video's 缓冲时长 is in media time, so it now scales with the speed the video opens at, as upstream scales mpv's `cache-secs`. Live rooms don't scale, as upstream. 缓冲时长's description says so.
  * **A software-only refusal** (lead 19): when no hardware decoder exists for the codec and the software one declares the stream, the reason reads 仅有 … 软件解码器, not 解码器不支持.
* **The cleanups done**: `Listenable.merge` once per player; `asNameMap()` once per parse; the focus ring repainted by its rebuild alone; `queueInput`'s `!=`; `didPush`'s route lookup; `reconcile`'s index after a nested drop; `Get.to(() => …)`; the closed login controller; the exit dialog's flag; `exitApp` and `goHome` answering `false`; `splitEdl`'s bounds; `restore`'s order and `codecs`; the subtitle block words. `PLAN.md` gives each dropped item its reason.
* **`N27`**: `TvPlatform.isUnmetered` (was `isOnWifiOrEthernet`) treats only a mobile connection with no Wi-Fi or Ethernet as metered. Upstream's hook line now calls the new name.
* **Verification**:
  * New tests, each failing without its fix where it can: lead 1 (`tv_player_hud_test.dart`), lead 2, lead 9, the malformed `edl://`, the `NOTE1` cue and the buffer's speed (`tv_exo_player_test.dart`), leads 3, 4, 6 and 7 (`tv_player_hud_test.dart`), `restore`'s order and a stream without codecs, and the software wording (`tv_exo_hooks_test.dart`), `N27`'s cases (`tv_navigation_test.dart`), and in `TvExoAudioTest.kt` the equal settings and the peak cap.
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 429 tests pass. The two Kotlin test classes pass here against stand-ins (33 tests). `TvBridge.kt`'s and `TvExoPlayer.kt`'s changes compile first on CI.
* **Left for the user, on `<physical-tv>`** (about 10 minutes): a Hi-Res FLAC video seeked to its last seconds ends and offers what comes next; a 番剧's PV, then 选集 to an episode, then 下集; 动态压缩 on a quiet video sounds even, without pumping; 退出应用 and 返回桌面 from the home tab.

### [2026-11-29] Milestone M19 (Task `M19.6`): The Media Service Hang on ExoPlayer — In Progress
* **Status**: 🔄 In Progress. Step 3 (a hung service never freezes the app), `F6` and the exit lead are in code with tests, and the TV checks pass. The reproduction (step 1) runs last on `<physical-tv>`, and step 2 waits for what it finds.
* **Asked** (2026-11-29): "Continue the rest of M19". `M19.1`–`M19.6` were left, in the user's order; `M19.6` was proposed first, so it goes first.
* **Decided** (2026-11-29): the user chose to run the reproduction last, unattended, after the other device checks. If the media service hangs, the run stops, and the user restarts the TV when back.
* **Files Changed**: `TvExoPlayer.kt`, `TvBridge.kt`; `lib/tv/tv_exo_player.dart`, `tv_exo_qualities.dart`, `tv_exo_capabilities.dart`; `test/tv_exo_player_test.dart`, `tv_exo_hooks_test.dart`; `docs/tv/PLAN.md`.
* **Decoder queries off the main thread** (step 3):
  * `capabilities`, `supports`, `audioSupport` and `decoders` build Android's codec list, which goes through the TV's `media.player` service. They ran on the main thread, so a hung service froze the app until the ANR killed it (`R41`).
  * They now run on one daemon thread in the bridge (`offMain`), and the answer goes back on the main thread. 解码能力's display part (its mode, modes and HDR types) is still read on the main thread, which doesn't touch the service.
  * One thread, not one per query: a hung service holds it, and a query that finds it still waiting after 5 s is refused at once with `mediaServiceHung`, so a hang never piles up threads.
  * Dart's `TvExoPlayer.codecQuery` gives each query 8 s. A healthy TV answers in well under a second, its first codec list included. A timeout or the bridge's refusal marks `TvExoPlayer.mediaServiceHung` and throws the `PlatformException` the callers already handle. A later answer clears it.
  * What the user sees: the toast 电视的媒体服务没有响应，重启电视后才能播放视频, once when the hang is first seen; the same words on 解码能力 in place of 无法读取解码能力; and on the failure screen of an open made while it lasts. That open sends nothing to the bridge: Media3 would wait on the service for good, with the spinner up.
  * Media3's own queries (track selection on its playback thread) still wait on a hung service, but no longer on the main thread, and an open after a timed-out query fails at once.
* **An activity re-created on the same engine** (`F6`, plausible):
  * `MainActivity` runs on audio_service's cached engine, so Dart, and the player, outlive a re-created activity. Each `configureFlutterEngine` made a new bridge with no player, and the old one kept its decoders.
  * `TvExoPlayer.register` now keeps one player per engine (`WeakHashMap`), and a later activity is attached to it. The old activity's layer went with it, and Dart, which already sent its rect, doesn't send it again, so the bridge places a new layer at the last rect and makes Flutter's new surface see-through again once the new activity has its views.
  * An engine that is destroyed releases its player; a hot restart (debug only) does too.
  * Not reproduced: the trigger is a configuration change missing from `android:configChanges`, or 不保留活动, which a check can turn on in 开发者选项.
* **退出应用 and 重启应用** (the review's lead): both release the player before they end the process (`TvExoPlayer.releaseAll`), since a process killed while it held hardware decoders is the suspected trigger.
* **Design note for step 2**: by design (`M17.6`, decision 3), the decoder goes with the layer's surface, and a stopped activity's `SurfaceView` loses its surface. So on Home or sleep the video decoder is released already; the audio decoder and the audio track stay held while paused. The reproduction checks this in the logs (`surfaceDestroyed` on Home) before step 2 decides whether to release the rest.
* **Verification**:
  * 7 new tests: six in `tv_exo_player_test.dart` (`a hung media service (M19.6)`: a query with no answer gives up and toasts once; the default timeout; the bridge's refusal and a later answer; another error is no hang; 音质's support reads as unknown; an open while it hangs fails with the reason and sends no `open`), and one in `tv_exo_hooks_test.dart` (解码能力 says so instead of spinning).
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 436 tests pass (429 before, plus 7). The Kotlin changes compile first on CI.
* **Left for `<physical-tv>`**:
  * 解码能力 and a video open as before (the queries now off the main thread).
  * 不保留活动 on, then Home and back during a paused video: the picture comes back, and Play plays. Then 不保留活动 off again.
  * 退出应用 during a paused video: the logs show `released` before the process ends.
  * The reproduction, last (the user's decision).

### [2026-11-29] Milestone M19 (Task `M19.5`): mpv-Only Settings on TV — In Progress
* **Status**: 🔄 In Progress. In code with tests, and the TV checks pass. The check on `<physical-tv>` is next.
* **Asked** (2026-11-29): "Continue the rest of M19"; `M19.5` follows `M19.6`.
* **Files Changed**: `lib/tv/tv_exo_settings.dart`, `lib/tv/tv_hud_actions.dart`; upstream hooks in `lib/pages/setting/models/video_settings.dart` and `play_settings.dart` (each list wrapped once, plus one description), `lib/pages/video/widgets/header_control.dart` (the four guards) and `lib/plugin/pl_player/controller.dart` (one condition); `test/tv_exo_hooks_test.dart`, `tv_player_hud_test.dart`; `docs/tv/PLAN.md`.
* **Step 1, what ExoPlayer reads** (every entry of 音视频设置 and 播放器设置, by the keys `lib/` reads on TV):
  * Only mpv reads, for videos and live rooms: 开启硬解 and 硬解模式 (`--hwdec`; also the `webp` export, a touch-only path), 自动同步 (`--autosync`), 视频同步 (`--video-sync`), 超分辨率 (mpv's shaders), 全屏显示截图按钮 (upstream's full-screen bar, which the HUD replaces; ExoPlayer has no screenshot of the video plane). 最高音量 is upstream's desktop entry (`else` of `PlatformUtils.isMobile`), never shown on Android.
  * Read on TV, so kept: 音频输出设备 (`--ao` of upstream's 音频 page, which still plays music and audio items on mpv), 播放器音量 (ExoPlayer's starting volume up to 100 %, and the 音频 page's above it), 提前初始化播放器 (the video page's own logic), 首选解码格式 and its cellular twin, 默认画质, 默认音质 and their cellular and live twins, the buffer entries, 音量均衡, 自动播放, 自动启用字幕, 播放顺序, CDN and 线程撕裂者 entries, and the page and danmaku entries.
* **Step 2, hidden on TV**: `TvExoSettings.shown` wraps both lists, so the pages and the settings search drop `TvExoSettings.mpvOnly` on TV and nothing changes off TV. 音频输出设备 and 播放器音量 say on TV what they do there: 仅对音频页生效 and 视频和直播最高 100%.
* **The sheet** (`N12`): its four guards test `TvPlatform.isTv` instead of `TvExoPlayer.notExo(player)`, which was true before a player existed, so 完整设置 showed 超分辨率 and the flips for a moment.
* **The HUD's button editor** (`N15`): 超分辨率 and 播放器音量 are no longer pinnable. Neither shows on ExoPlayer, so a pinned one showed nowhere. A saved pin is dropped when the groups are read.
* **An imported 超分辨率** (`N21`): on TV `superResolutionType` starts disabled whatever is stored, so 番剧 no longer copy mpv's shaders to storage.
* **Step 3, for the user**: kept on TV, since hiding them is the user's call. Each does nothing with a remote:
  * Touch gestures: 双击快退/快进, 左右侧滑动调节亮度/音量, 调节系统亮度, 中间滑动进入/退出全屏, 全屏手势反向, 启用双指缩小视频, 启用拖拽字幕调整底部边距, 滑动跳转预览视频缩略图, 滑动快进/快退使用相对时长 and 滑动快进/快退时长, 双击快进/快退时长, 滚轮调节音量 (a mouse).
  * Phone and tablet: 全屏显示锁定按钮 and 全屏显示电池电量 (upstream's full-screen bar), 竖屏扩大展示, 默认全屏方向, 后台画中画 and 画中画不加载弹幕, 倾斜角度阈值, B站定向流量支持 and the 蜂窝网络 entries (since `N27`, only for a cellular-only TV).
* **Verification**:
  * New tests: 音视频设置's full list on TV, 播放器设置 on TV against upstream's order, the hidden set's titles all exist, and the hooks' shape (`tv_exo_hooks_test.dart`); the unpinnable pair and a saved pin dropped (`tv_player_hud_test.dart`, with the pinnable count now 24).
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 439 tests pass (436 before, plus 3).
* **Left for `<physical-tv>`**: 音视频设置, 播放器设置 and the player's 完整设置 show none of the six; 音频输出设备 and 播放器音量 show their TV text; the HUD's 编辑按钮 doesn't offer 超分辨率 or 播放器音量.

### [2026-11-29] Milestone M19 (Task `M19.3`): Chinese Text Input in Search — In Progress
* **Status**: 🔄 In Progress. The review's two items (`F1`, `N19`) are in code with tests, and the TV checks pass. The Chinese input needs the device: it is traced in code below, and the logs on `<physical-tv>` decide the fix.
* **Asked** (2026-11-29): "Continue the rest of M19"; `M19.3` follows `M19.5`.
* **Files Changed**: `lib/tv/tv_platform.dart`, `TvBridge.kt`; `test/tv_navigation_test.dart`; `docs/tv/PLAN.md`.
* **The keyboard for `RichTextField`** (`F1`): upstream's 回复, 发评论, a live room's 发弹幕, 私信, 发动态 and 转发 use its own copy of `EditableText` (`lib/common/widgets/flutter/text_field/editable_text.dart`). The gate and the Select handler only knew Flutter's `EditableTextState`, so Select did nothing there. `TvPlatform.findEditable` now finds either, as a small `TvEditable` (its focus node, its input configuration, its `requestKeyboard`), and `isFocusedOnEditableText` and `requestSoftKeyboard` use it.
* **The proxy view** (`N19`): `TvBridge` holds `ImeProxyView` weakly, as it holds the activity, so a destroyed activity isn't kept by it. Each show and hide counts, and a show's posted work returns when a hide came after it, or when the activity is finishing or destroyed.
* **The Chinese input, traced in code** (Flutter 3.47.9's Android embedding, `TextInputPlugin` and `InputConnectionAdaptor`):
  * The proxy hands `onCreateInputConnection` to the Flutter view, and Flutter answers with its configuration's `inputType` (`TYPE_CLASS_TEXT` for the search bar's plain `TextField`), so Gboard can compose pinyin and commit Chinese through `setComposingText` and `commitText`.
  * But with no text client at that moment (`InputTarget.NO_TARGET`), Flutter returns no connection, and the editor is `TYPE_NULL`. Gboard then has only key events, which carry English letters and nothing else. That matches the report: only English, whether the keyboard is English or 简体中文.
  * Two other ways it could go wrong: `showTextInput` calls `view.requestFocus()` on the Flutter view for each `TextInput.show`, which takes Android focus from the proxy, and on this TV (`config_preventImeStartupUnlessTextEditor`) the Flutter view is no text editor; and `setTextInputEditingState` restarts the input method when the framework changes a composing region, which resets a pinyin composition.
  * The gate is not the cause: `TextInput.setInputControl` never removes the platform control from the set that gets `setClient`, so Flutter's plugin always has the client; the gate only turns `show` into a hide.
* **Verification**:
  * 1 new test in `tv_navigation_test.dart`: Select on a `RichTextField` unlocks the gate and sends `TextInput.updateConfig` and `TextInput.show`, and leaving it locks the gate again. It fails without the fix (the gate stays locked).
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 440 tests pass (439 before, plus 1). `TvBridge.kt`'s change compiles first on CI.
* **Left for `<physical-tv>`**:
  * In the search bar with the keyboard open: `adb shell dumpsys input_method` (the served view, `mCurAttribute`'s `inputType`), and `logcat -s TextInputPlugin InputMethodManager` while typing pinyin, on the on-screen keyboard and as key events (`input keyevent` letters, then Space, which Gboard's pinyin takes from a hardware keyboard).
  * Select on 回复 and 发评论 opens the keyboard, and English reaches the box (`F1`). Nothing is sent.
  * Chinese typed with the TV's keyboard reaching the search bar is the user's check, with the remote.

### [2026-11-29] Milestone M19 (Task `M19.4`): A Fresh Link Without the 2-Minute Stall — In Progress
* **Status**: 🔄 In Progress. The plan's first option is in code with tests, and the TV checks pass. A pause of over 2 hours on `<physical-tv>` checks it.
* **Asked** (2026-11-29): "Continue the rest of M19"; `M19.4` follows `M19.3`.
* **Files Changed**: `lib/tv/tv_exo_player.dart`, `lib/tv/tv_hud_exo.dart`, `lib/tv/tv_player_hud.dart`; `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`.
* **Why the first option**: the second, the proxy answering a CDN 403 with a 403 before the player's timeout, is a change in `lib/services/thread_ripper/`, upstream's code until `M19.2`'s switch makes it the fork's. The first needs no proxy change and covers a direct link too.
* **How it works**:
  * Through the thread ripper the player's URL is a loopback one with no `deadline`. So the HUD gives the player a new hook, `TvExoHudHooks.linkDeadline`: the `deadline` query parameter (seconds since the epoch) of the stream the page picked (`firstVideo.baseUrl`). None for a live room, a local file, or before the page has a stream.
  * A link counts as expired from 5 minutes before its deadline (`linkMargin`): Media3 buffers up to 缓冲时长 ahead (180 s by default), and its loads past the deadline fail.
  * Play on an expired link (not after the end) fetches a fresh link at once, through the page's 重载视频 path, at the position, and the reopen plays (`M19.9`'s hook keeps Play's intent). Before, the buffer played on, every load timed out, and three retries on the dead link held the picture about 2 minutes.
  * A recoverable error past the deadline (through the ripper, Media3's timeout) fetches a fresh link at once, as a direct 403 already did. Before the deadline, errors retry as before.
  * If the fetch fails, the failure screen reads 视频链接打开失败（链接已过期），已停止播放, and Select fetches again.
  * One fetch until the stream plays again, as before (`_canRefetch`).
* **Verification**:
  * 6 new tests in `tv_exo_player_test.dart` (`a link past its deadline (M19.4)`): the deadline's parse; Play past it fetches at once and the reopen plays; well before it just plays, within the margin it fetches; a timeout past it fetches at once while one before it retries; a failed fetch ends on the failure screen and Select fetches again; no deadline or a live room changes nothing.
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 446 tests pass (440 before, plus 6).
* **Left for `<physical-tv>`**: a video paused over 2 hours (the TV may sleep), then Play: the logs show `play: the link is past its deadline` and a refetch, and the picture moves within a few seconds. Once with the ripper on and once off.

### [2026-11-29] Milestone M19 (Task `M19.1`): Non-Wide Video on the TV's 图像比例 自动 — In Progress
* **Status**: 🔄 In Progress. Option A and the review's `N4` are in code with tests, and the TV checks pass. The TV's line between wide and not wide is measured on `<physical-tv>` next.
* **Asked** (2026-11-29): "Continue the rest of M19"; `M19.1` follows `M19.4`. The user picked option A, widening the layer, on 2026-11-29.
* **Files Changed**: `lib/tv/tv_exo_view.dart`, `lib/tv/tv_exo_settings.dart`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_test_page.dart`, `TvExoPlayer.kt`; the upstream hook in `lib/pages/setting/models/video_settings.dart` (renamed, still one line); `test/tv_exo_player_test.dart`, `tv_exo_hooks_test.dart`; `docs/tv/PLAN.md`, `ARCHITECTURE.md`.
* **How it works**:
  * On 图像比例 自动, `<physical-tv>` reads the decoded size, and draws a source it doesn't call wide in the middle 3/4 of the layer's width (`output region x:1250 w:7500`, `M17.12`). So for such a source the view gives the layer a rect 4/3 as wide as the hole, centred on it (`TvExoView.layerRect`), and the TV's middle 3/4 is the hole again. A wide source, an unknown size, or the switch off keep the layer at the hole.
  * The line: 16:9 is wide and 9:16 isn't (`M17.12`). Until it's measured, a source wider than 4:3 counts as wide (`TvExoView.tvCallsWide`).
  * Where the layer reaches past the screen (a non-wide source shown wider than 3/4 of it, as with 拉伸 or a forced 16:9), the layer goes off screen; whether the TV still measures the whole layer there is part of the device check.
  * The switch 适配电视的图像比例「自动」 sits under 解码能力 at the top of 音视频设置. It's on by default on a MediaTek SoC (`Build.SOC_MANUFACTURER`, read once at start-up by the new `socMaker` call) and off elsewhere, such as `<vm-tv>`, where a wider layer would stretch the picture. On 16:9 or 放大 the TV fills the whole layer, so the user turns it off there. The view reads it as it builds, so a change applies to the next video page.
  * `N4`: the hole was the `ListenableBuilder`'s child, so a new video size moved it without rebuilding it, and its rect went out at the next 500 ms tick. Now the hole is rebuilt with the video's size, and its render object queues a send after each paint, which follows each layout that moves or sizes it. The 500 ms tick stays for an ancestor that moves it without a repaint.
  * The bridge now sends Media3's `pixelWidthHeightRatio` with the size, and the view fits the video at its shown width (`videoParams`' `dw` and aspect too). No Bilibili stream seen so far had pixels that aren't square. The TV's own check reads the decoded size; for such a stream that may differ from the shown one, which nothing here has needed.
  * The dev build's Media3 test page takes a `url` key, a file played as it is, for the measurement: test clips served from a computer through `adb reverse`.
* **Verification**:
  * 5 new tests in `tv_exo_player_test.dart` (`non-wide video on the TV's 图像比例 自动 (M19.1)`): the widened rect for a 9:16 and a 4:3 source; a wide source, an unknown size and the switch off keep the hole; a new video size places the layer in the same frame (`N4`); on a MediaTek SoC a vertical video's layer is widened, a wide one's isn't, and the switch turns it off; pixels that aren't square.
  * 1 new test in `tv_exo_hooks_test.dart` (the default per SoC), and the settings tests list the switch.
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 452 tests pass (446 before, plus 6). `TvExoPlayer.kt`'s change compiles first on CI.
* **Left for `<physical-tv>`**:
  * The line: test clips at 4:3 (1440 × 1080), 3:2 (1620 × 1080), 16:10 (1728 × 1080) and 5:3 (1800 × 1080) on the test page, with the TV's `CalcDisplayRatio … bIsWideRatio` in logcat for each. `tvCallsWide` takes the result.
  * In the app on 自动: a vertical video, a 4:3 video and a 16:9 one, with the TV's `output region` against the hole's rect in the logs, and a 4:3 one on 拉伸.
  * The user's look at a vertical video on 自动, and that the switch off is right on 16:9.

### [2026-11-29] Milestone M19 (Task `M19.2`): The Upstream Switch — In Progress
* **Status**: 🔄 In Progress. The upstream question is decided and the switch is in. The live module is next.
* **Asked** (2026-11-29): "Continue the rest of M19"; `M19.2` follows `M19.1`.
* **Step 1** (checked 2026-11-29): neither `lemonteaau/PiliPlus` nor `bggRGjQaUbCoE/PiliPlus` has live acceleration. lemonteaau's `docs/thread-ripper.md` says live rooms aren't covered. Only MrTangLuyao/Bilibili-thread-ripper's web userscript has it (直播加速（实验性）, fMP4 HLS only, off by default since its 2026.10.8.1).
* **Step 2, the user's decision** (2026-11-29): follow `bggRGjQaUbCoE/PiliPlus` instead of `lemonteaau/PiliPlus`. The thread ripper becomes the fork's own code, and live acceleration is the fork's to build.
* **Files Changed**: `.github/workflows/tv-sync-build.yml`, `tv-checks.yml`; `.github/workflows/sync-upstream-build.yml` (removed); `CLAUDE.md`, `README.md`, `README.en.md`; `docs/tv/README.md`, `README.en.md`, `PLAN.md`.
* **The switch**:
  * `tv-sync-build.yml` merges `https://github.com/bggRGjQaUbCoE/PiliPlus.git`'s `main`, and its release notes name that repository's release. It stays off in Actions: turning it on pushes to `main` and publishes, so it's the user's step, and its first run should be watched (`M19.15`).
  * `sync-upstream-build.yml` was lemonteaau's own sync workflow (it merged `bggRGjQaUbCoE/PiliPlus` and built every platform), disabled here. It's removed. Upstream's build workflows stay as they are, disabled.
  * The thread ripper (`lib/services/thread_ripper/`, `docs/thread-ripper.md`, its tests and fixtures) is fork-only now (`CLAUDE.md`). CI's **TV analyze and tests** analyzes it and `lib/utils/video_utils.dart`, and runs `test/thread_ripper_test.dart`, `thread_ripper_auto_test.dart` and `video_utils_test.dart` (46 tests, all passing).
  * `CLAUDE.md`, the READMEs and the sync guides in `docs/tv/` name the new upstream. `PLAN.md`'s M18 no longer waits on the user for changes in the ripper.
* **Where the branches stand** (fetched 2026-11-29): `bggRGjQaUbCoE/PiliPlus`'s `main` (`217fb54f5`, Release 2.2.1, 2026-11-14) is already in the fork's `main`, so a merge brings nothing yet. lemonteaau's `main` has three commits the fork doesn't, which the switch leaves out: `b4f03b5` (playurls refreshed before their deadline, for mpv; on TV `M19.4` covers ExoPlayer), `d429289` (the ripper's proxy on iOS) and `6d0b66e` (跳过此版本 in the update prompt). Any of them can be taken by the user's pick.
* **Verification**: the workflows parse as YAML; the ripper's tests and analyze pass here with the patches applied; the TV checks are unchanged by this commit.

### [2026-11-29] Milestone M19 (Task `M19.2`): Live Acceleration — In Progress
* **Status**: 🔄 In Progress. BTR's live module is ported and in code with tests; the TV checks pass here, and the Kotlin is compiled first on CI. Room 1703958289's 原画 on `<physical-tv>` is next.
* **Asked** (2026-11-29): "Continue the rest of M19"; step 3 of `M19.2`, after the upstream switch.
* **Files Changed**: `TvLiveAccel.kt` (new), `TvExoPlayer.kt`, `TvLiveAccelTest.kt` (new); `lib/tv/tv_exo_settings.dart`, `lib/tv/tv_exo_player.dart`; `test/tv_exo_player_test.dart`, `tv_exo_hooks_test.dart`; `docs/thread-ripper.md`; `docs/tv/PLAN.md`.
* **The source**: MrTangLuyao/Bilibili-thread-ripper's `src/live-core.js` and `src/live-hook.js` at its 2026.11.15.1 (MIT; `docs/licenses/bilibili-thread-ripper.txt`), read on 2026-11-29. There it wraps the web player's `fetch`; here the same logic sits in the bridge, under Media3:
  * `TvLiveAccel` gets each live playlist from the parser that already drops `#EXT-X-START` (`M17.12`), and a data source in front of Media3's HTTP one asks it for each whole `.m4s` request. Anything else, and any failure, goes out as before. Nothing goes through the Dart side, so the main isolate does none of it.
  * Taken only for HLS fMP4 on Bilibili's nodes (an `#EXT-X-MAP`, only `.m4s` segments under `/live-bvc/`). FLV and TS rooms are as before. Upstream picks FLV for AVC rooms; HEVC rooms play HLS fMP4 on TV (`M17.8`), as room 1703958289 does.
* **How it works** (BTR's numbers unless said):
  * Nodes: the playlist's own node (left out if it's a P2P or PCDN node), plus the thread ripper's 自定义节点, or BTR's four probed fMP4 nodes (`d1--cn-gotcha204`, `d1--cn-gotcha208`, `d1--ov-gotcha208`, `d1--ov-gotcha208b`) when there are none. Another node gets the same path and query on its host. Unheard-of nodes are probed once with 2 KB.
  * Ranking: answered first, then first-byte time, then speed (each averaged 0.6 old, 0.4 new). A failure blocks a node for 3, 6, then 12 s; two failures with no bytes drop it for the stream. A 404 or a cancelled copy isn't the node's fault.
  * The hedge: a segment starts on the best node; if it isn't done after 400 ms (150 ms while the player waits for it, 1200 ms for one fetched before it's announced), or the first copy fails, a second copy starts on the next node. The first whole, valid copy wins and the other is cancelled. 2.5 s to the first byte, 8 s for the segment.
  * Prefetch: each playlist queues the segments it newly announces, three in flight (one while the player waits), sixteen queued; with nothing new, the next number is fetched ahead (up to six misses in a row). Media3 loads one segment at a time, so this is where a stream faster than one connection gets its speed.
  * Cache: 32 segments, 45 s and 32 MB at most (the bytes cap is new here, for the Java heap); a segment goes once the player has it, the init segment stays.
  * Different from BTR: the first playlist of a stream fetches only its last 4 segments, since Media3 starts near the live edge, not at the window's start. A reopen of the same room (after it falls behind its window) keeps its accelerator, so the ranked nodes and fetched segments stay. Every background task logs a failure instead of throwing, which on Android would end the app.
  * Not ported: the web player's P2P SDK stand-ins (the app has none) and the XHR path.
* **The switch**: 线程撕裂者：直播加速 in 音视频设置 on TV, after the ripper's 自定义节点 (`TvExoSettings.shown` puts it there). On by default, and only with 线程撕裂者 on. BTR has it off by default since its 2026.10.8.1, with no reason given beyond "may feel more stuttery"; on here because the room that falls behind is what this task is for. The user can turn it off. A new room open reads it.
* **Logs**: `liveAccel` lines in logcat (nodes, fallbacks, probes), and the bridge's `stats` now has `liveAccel` (`served`, `hit`, `joined`, `urgent`, `hedge`, `hedgeWon`, `fallback`) and `liveAccelHosts`.
* **Verification**:
  * 17 JVM tests in `TvLiveAccelTest.kt`, run here with kotlinc 2.4.0 and JUnit 4.13.2 (three runs, all passing): the URL rules, P2P and relays, the host swap, the playlist parse, ranking, the 3/6/12 s blocks, the ban, the first playlist's prefetch and the cache hit, later playlists and the next segment ahead, a slow node's second copy, a failed node's copy at once and the fallback, a 404, the prefetch limit, a P2P origin, a reopen of the same room, and requests left alone. CI runs them with the other Kotlin tests.
  * `TvExoPlayer.kt`'s data source and wiring compile first on CI.
  * 1 new test in `tv_exo_player_test.dart` (a live room's open asks for 直播加速 with the 自定义节点; off with either switch off; a video's open doesn't), and the settings tests list the switch on TV only.
  * The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 499 tests pass (498 before, plus 1; the list has held the ripper's 46 since the switch).
* **Left for `<physical-tv>`**: room 1703958289 (or one like it) on 原画 (1440 × 2560 HEVC, above 1080p, so with the user's go-ahead) for 10 minutes: no `behindLiveWindow`, and the `liveAccel` stats; then 直播加速 off for comparison. And a 1080p HLS fMP4 room on `<vm-tv>` for a first look.

### [2026-11-29] Milestone M19 (Task `M19.2`): A Fresh Link on a Live Room's Failure Screen — In Progress
* **Status**: 🔄 In Progress (the task). `M19.16`'s lead 14 is in code with a test.
* **What changed**: Select on a live room's failure screen fetched nothing and reopened the same link, which may have expired; upstream's own retries reuse it too. Now Select fetches a fresh link through upstream's 刷新 (`LiveRoomController.queryLiveUrl`, the same quality and route) and plays it. The room's own reconnects (5, every 4 s) still reuse the link and never fetch, as `M17.11` decided; only the user's Select does. A room that went off air gets upstream's 当前直播间未开播, and the failure screen stays.
* **Files Changed**: `lib/tv/tv_exo_player.dart`, `lib/tv/tv_hud_exo.dart`; `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`.
* **Verification**: 1 new test in `tv_exo_player_test.dart`: after the reconnects spend their budget on the old link, Select fetches once and plays the fresh link; a fetch that opens nothing ends on the failure screen again. The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 500 tests pass (499 before, plus 1).
* **Left for `<physical-tv>`**: a live room's failure screen (for example the network off for half a minute), then Select: the logs show `refetch the play link` and the room plays.

### [2026-11-29] Milestone M19 (Task `M19.16`): A Hi-Res FLAC Video That Failed Partway — In Progress
* **Status**: 🔄 In Progress (the task). Found in PR 54's device pass, fixed in code with tests, and checked on `<physical-tv>` on 2026-11-30.
* **What was found**: on `<physical-tv>`, a Hi-Res FLAC video failed about a minute in, at the same point on each try and on 重试, with "ExoPlayer 播放失败（ERROR_CODE_FAILED_RUNTIME_CHECK）". Media3 logged `MediaCodecAudioRenderer` "Buffer too small (32768 < 33507)" six times, then an `IllegalArgumentException`. The video's FLAC frames there are 32,975 to 34,921 bytes. Media3 sets a decoder's input size from the container, and DASH's fragmented MP4 records none, so the TV's FLAC decoder kept its default 32 KB. Not caused by PR 54. It is probably the failure `M17.5` saw near a FLAC track's end, which the seek guard works around.
* **What changed**: the bridge builds Media3's audio renderer itself, the same one but for FLAC's input size. A FLAC stream with no size from its container gets one from its STREAMINFO block, which Media3 keeps from the MP4's `dfLa`: the larger of the stream's own largest frame and its largest block stored uncompressed (with the stereo side channel's extra bit and 64 bytes for headers), which an encoder never exceeds. With no STREAMINFO it gets 256 KB, and nothing gets more than 4 MB. Other formats are unchanged. The open logs `flac maxInputSize=… by <decoder>`.
* **Files Changed**: `TvExoPlayer.kt`, `TvExoRules.kt`, `TvExoRulesTest.kt`; `docs/tv/PLAN.md`.
* **Verification**: 2 new tests in `TvExoRulesTest` (sizes from STREAMINFO, with and without the `fLaC` marker and after another metadata block; the fallback for a missing, cut-off or empty block; the cap). They pass here against stand-ins for Media3 (18 tests in the class). CI compiles the renderer against Media3 1.11.1, whose `getCodecMaxInputSize` this overrides.
* **Checked on `<physical-tv>`** (2026-11-30, a dev build of this change): the same video plays past the point where it failed, with no "Buffer too small", and the open logs `flac maxInputSize=51264 by c2.android.flac.decoder`. Other audio is unchanged: AAC plays as 48 kHz PCM on the mixer, and 杜比 on the E-AC-3 JOC offload output.

### [2026-11-30] Milestone M19 (Task `M19.1`): The TV's Wide Line, Measured — In Progress
* **Status**: 🔄 In Progress (the task). The line is measured on `<physical-tv>` and set in code; the user's look is left.
* **Measured** (2026-11-30, a dev build of `14e8a2c`, 图像比例 on 自动): clips of ×1080 served through `adb reverse` and opened by the test page's `url` key. Not wide (`bIsWideRatio 0`, `output region x:1250 w:7500`, `Aspect ratio: 4:3`): 1440, 1620, 1650 and 1660 wide, and 1080 × 1920. Wide (`bIsWideRatio 1`, `x:0 w:10000`, 16:9): 1666, 1674, 1700, 1728, 1800 and 1920 wide. So the TV's line lies between 1.537 and 1.543. The geometric mean of 4:3 and 16:9, √(64/27) ≈ 1.5396, lies there. The middle 3/4 for a source that isn't wide is confirmed.
* **What changed**: `TvExoView.tvCallsWide` takes a source as wide when its width over height is above √(64/27) (27 w² > 64 h², with no rounding), not above 4:3. A 3:2 or 14:9 video is now widened like a 4:3 one. Before, the app took it as wide, kept the layer at the hole, and the TV drew it in the middle 3/4.
* **Files Changed**: `lib/tv/tv_exo_view.dart`; `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`.
* **Verification**: 1 new test in `tv_exo_player_test.dart` with each measured clip on its side of the line, and a 3:2 hole widened. It fails on the old line. The TV checks as CI runs them: see the commit's run.
* **Left for the user**: a vertical and a 4:3 video on 自动, by eye.

### [2026-11-30] Milestone M19 (Task `M19.16`): Right Into a Hi-Res Video's Tail Restarted It — In Progress
* **Status**: 🔄 In Progress (the task). Found in the device pass, fixed in code with a test.
* **What was found** (`<physical-tv>`, 2026-11-29 and 11-30, on both the PR 54 build and the FLAC fix's): Right into a Hi-Res FLAC video's last 3 s ended it, as lead 2's fix does, and then it played again from 0:00. The HUD's seek (`_seekRelative`) calls play when its seek completes. Lead 2's seek ends the video at once, so that play came after the end, and play after the end restarts the video (`M19.9`). Other videos end later, inside Media3, so the play comes first and they end as they should.
* **What changed**: the HUD plays after its seek unless the player reports the video completed by then. Play pressed after the end still restarts it.
* **Files Changed**: `lib/tv/tv_player_hud.dart`; `test/tv_player_hud_test.dart`; `docs/tv/PLAN.md`.
* **Verification**: 1 new test in `tv_player_hud_test.dart`: Right into the tail with the player reporting the end plays nothing, and a seek that doesn't end it plays as before. It fails on the old HUD. The TV checks as CI runs them: see the commit's run.
* **Left for `<physical-tv>`**: Right into the Hi-Res FLAC video's last seconds ends it, and it stays ended.

### [2026-11-30] Milestone M19 (Task `M19.2`): 直播加速 on the Media3 Test Page — In Progress
* **Status**: 🔄 In Progress (the task). A dev-build tool for its device run.
* **Why**: with 无痕模式 on, a live room's play URL is asked as the heartbeat account, which is signed out, so 原画 may not be offered; with it off, the run writes a live watch-history entry. The test page asks signed in with `signedIn=1` and never sends a heartbeat or a room entry, but it didn't turn on 直播加速.
* **What changed**: the test page takes `accel=1` or `accel=0` for a live room, and otherwise follows the app's setting. `nocap=1` still lifts the 1080p cap.
* **Files Changed**: `lib/tv/tv_exo_test_page.dart`.
* **Verification**: analyze finds no issues. Only the dev build opens the page.

### [2026-11-30] Milestone M19 (Task `M19.3`): One Select Opens a Box's Keyboard — In Progress
* **Status**: 🔄 In Progress (the task). From the device pass, fixed in code with a test. The Chinese input is the user's to try.
* **What was found** (`<physical-tv>`, a dev build of `14e8a2c`, nothing sent): on 回复 under a comment and on a live room's 发弹幕 (HUD ⋮ → 弹幕 → 发弹幕), Select opened the box with its field focused and no keyboard (`mInputShown=false`, only hide requests). A second Select on the field showed Gboard, served through the proxy (`F1`'s fix works). The gate opens the keyboard only on a Select on the field itself, and the box's field took focus by itself. Also: 发评论's floating button can't be reached with the D-pad (Down and Right move from comment to comment), and a live room's 发送弹幕 bar is never a focus stop (Left and Right go from its 弹幕 button to 👍). Text typed over `adb` reached a field once Gboard was up.
* **What changed**: the focus engine tells `TvPlatform` of each key that goes down. When a text field asks for the keyboard within 2 s of a Select, with no other key between, the Select opened it, and the gate shows the keyboard as a Select on the field does. A field reached with the D-pad, or one that opens later, still waits for its own Select.
* **Files Changed**: `lib/tv/tv_platform.dart`, `lib/tv/tv_navigation.dart` (one line); `test/tv_navigation_test.dart`; `docs/tv/PLAN.md`.
* **Verification**: 1 new test in `tv_navigation_test.dart`: a Select that pushes a box with an autofocused `RichTextField` shows the keyboard; Up to the box's button and back keeps the gate locked; a box opened 3 s after a Select keeps it locked. The file's 117 tests pass.
* **Not fixed here**: the floating button and the 发送弹幕 bar are focus reachability in upstream's pages, outside text input. They're written down for the user to place.
* **Left for `<physical-tv>`**: one Select on 回复 opens the keyboard; the user's Chinese typing in search and in a comment box.

### [2026-11-30] Milestone M19 (Task `M19.3`): Why Only English Reached the Field — In Progress
* **Status**: 🔄 In Progress (the task). The cause is found on `<physical-tv>` and fixed in code; the user's typing decides.
* **What was found**: in `dumpsys input_method` from the device pass (a dev build of `14e8a2c`), Gboard (subtype zh-CN) got `inputType=0x0` (`TYPE_NULL`) from the keyboard proxy on 回复 (`imeOptions=0x2000001`) and on 发弹幕 (`0x2000004`, send). The `imeOptions` are Flutter's own, so Flutter's `createInputConnection` ran with a client and returned a full input connection, only with no text type. In Flutter 3.47.9's code: while a custom `TextInputControl` is installed (the gate), the platform's configuration is sent with `TextInputType.none`; `restorePlatformInputControl` only hides and shows, without sending it again; and Android's engine has no `TextInput.updateConfig` (checked in `flutter.jar`). So a field that took focus behind the gate keeps `none`, which Android's engine maps to `TYPE_NULL`. Given `TYPE_NULL`, Gboard sends key events only: English letters reach the field as keys, and pinyin has no editor to compose in. A search field seen on 2026-11-28 had `0x8001`, a field attached while the platform control was in place. No `TextInputPlugin` lines showed in the release build's log.
* **What changed**: `ImeProxyView` keeps Flutter's input connection and turns a `TYPE_NULL` editor into a text one: multi-line when the action is none (Flutter's action for a new line), else one line (`TvImeRules.editorType`). Any type Flutter set stays. The proxy has Android's focus only while the keyboard is open for a text field. The bridge logs `keyboard: TYPE_NULL editor as text`.
* **Files Changed**: `[NEW] android/app/src/main/kotlin/com/example/piliplus/TvImeRules.kt`, `[NEW] android/app/src/test/kotlin/com/example/piliplus/TvImeRulesTest.kt`; `TvBridge.kt`; `docs/tv/PLAN.md`.
* **Verification**: `TvImeRulesTest` (2 tests: 回复's and 发弹幕's editors from the TV, other actions, and types Flutter set kept) passes here on the JVM. CI compiles `TvBridge.kt` and runs it with the other Kotlin tests.
* **Left for `<physical-tv>`**: the editor reads `TYPE_CLASS_TEXT` in `dumpsys input_method`, and the user types Chinese with Gboard in search and in a comment box (nothing sent).

### [2026-11-30] Milestone M19: The Device Pass on `<physical-tv>` — Results
* **Status**: `M19.3`, `M19.5`, `M19.12` and `M19.16` are ✅ Done. `M19.13` and `M19.14` stay 🔄 In Progress with what the TV couldn't show. `M19.1` waits on the user's look, `M19.2` on room 1703958289 being live for its 原画 run, `M19.4` on the long pause, `M19.6` on the reproduction (last, by the user's decision), and `M19.7` on the user's listening.
* **How it ran**: on `<physical-tv>`, 2026-11-29 and 2026-11-30, from a session on the user's computer, with dev builds of PR 54 (`67acbfe`: a clean build, and one with player logs and 三连 stubbed), PR 55 (`14e8a2c`) and PR 59 (`49febc2`, then `5054561`). 无痕模式 was on for every play, and 观看记录 shows none of the run's videos. Nothing was sent, liked or paid. 切换路线's row, 直播默认画质 and 开发者选项 were set back. Logs, dumps and screenshots stay on that computer, outside the repository.
* **`M19.12`**, pass:
  * ⋮ → 访问：<UP主> on a 热门 card (the 推荐 grid's ⋮ isn't a focus stop, by design), and 登录 in 我的 → 切换账号's dialog: focus lands on the new page, and Back returns it. Nobody was signed out.
  * A held Select (1.5 s) on the video title and on the music page's song title: one 已复制 toast, and no search. A short Select does nothing there.
  * 三连 held on 点赞 (the stubbed build): a 2.2 s hold gives one 三连 at 1.5 s and no like, and a 0.8 s hold gives nothing.
  * The ring after a reflow, only partly: refreshing 推荐 with focus on its first card adds cards in front, and the ring stays with focus, but the grid keeps focus by position, so no focused card moved. No page with a header that grows was found. The probe tests cover both.
* **`M19.13`**, room 545068 at 720p:
  * `N2`, pass: 切换路线 offers no FLV HEVC rows, and each row picked (an fMP4 HEVC host and an FLV host) plays its own host and is marked.
  * `V29`, answered: over a session of videos and rooms, videos go to `http://127.0.0.1` (the ripper's proxy) and live rooms to `https` hosts. No other plain-HTTP URL showed, so the cleartext policy stays as it is.
  * `V24`, not judged: 粉丝团 fails in upstream's code before its WebView opens. `WebviewPage` subscribes with `Get.routing.route as GetPageRoute` (`lib/pages/webview/view.dart:76`), and the live room pushes it in a `PublishRoute`, so Android shows a gray error page (`type 'PublishRoute' is not a subtype of type 'GetPageRoute'`). Back works. This is upstream's own, on any Android device.
  * `V5` on the TV: not run, since no room could be made to end. The test stands.
* **`M19.14`**:
  * `V20`, pass: 播放信息 at 2× on a 1080P60 AVC video reads 实测 61.7, not 120, with both decoder names.
  * `V22`, not reached: each next video changed resolution, so each open made a new decoder. The names and frame rate were right each time.
  * `V16`, not run: nothing at 1080p or below is refused on this TV, so 仍要尝试 needs a stream above 1080p, which waits for the user's go-ahead.
* **`M19.16`**:
  * The Hi-Res FLAC video plays past 1:05 (the 2026-11-29 entry).
  * Right into its last seconds (`5054561`): the log shows `seek into the FLAC tail: ended` and the player completed. More presses log the same, nothing plays, and it stays paused at its end. Pass.
  * 返回桌面 and 退出应用 from the home tab: pass.
  * Not reachable on this TV: a 番剧's PV (every episode, PV included, is area-limited here) and 片尾 on 总是跳过 (the FLAC video has no SponsorBlock segments). Their tests stand.
  * 动态压缩's listening is `M19.7`'s.
* **`M19.5`**, pass, against the list left for the TV (the 2026-11-29 entry). The settings search finds nothing for a hidden entry's words, and still finds 4 items for "CDN".
* **`M19.3`**, pass, on `5054561`:
  * 回复 under a comment, and a live room's 发弹幕 (HUD ⋮ → 弹幕 → 发弹幕): one Select opens the box with Gboard up (`mInputShown=true`, the proxy served and bound). Their editors read `inputType=0x20001` (text, multi-line) and `0x1`, and the bridge logs `keyboard: TYPE_NULL editor as text`.
  * The search page: one Select on the rail's search icon opens it with the keyboard up. Its editor reads `inputType=0x1` with the search action.
  * Pinyin, typed as key events (`input text nihao`, then Space): "ni hao" composes with 你好 first, and Space commits 你好, in the 回复 box and in the search bar. The search for 你好 loads its results. English (`abc`) still reaches the field.
  * Back closes the keyboard, and a second Back the box. Focus returns to 回复, and to the room.
  * The 你好 history entry the check made was removed. Nothing else in 搜索历史 was touched.
  * Found, not fixed: a held Select on a 搜索历史 chip runs its search instead of removing it. The chip's `InkWell` has both a tap and a long press, and on TV the InkWell patch gives Select to the tap when there is one. So with the D-pad alone, 清空 is the only way to remove history. For the user to place, with 发评论's floating button and the 发送弹幕 bar (the earlier 2026-11-30 entry).
  * The user's own typing with the remote is a last look.
* **`M19.6`**:
  * 解码能力 opens, and videos open as before.
  * 退出应用 during a paused video: `released` is logged, then the process ends. Pass.
  * 不保留活动 (the user's go-ahead in the thread, 2026-11-30): `settings put global always_finish_activities 1` stored the value, but the activity manager didn't apply it, so it was turned on in 开发者选项 with key events, and off again the same way afterwards. Home during a playing video destroyed the activity, and the bridge logged `surfaceDestroyed`, then `released`. Back in the app, the same process started a new Flutter engine, and the app opened at 首页, not at the video. No player was left behind, and none was taken over: the engine went with the activity, so `F6`'s take-over never ran. The plan expected the picture back, on the view that the engine outlives its activity; this run doesn't produce that case. 无痕模式 is kept only in memory (upstream's), so it was off after the restart, and the run turned it on again before the next play.
* **Next**: `M19.2`'s 原画 run with 直播加速 on and off when room 1703958289 is live, then `M19.6`'s reproduction, then `M19.4`'s long pause. The user's checks: typing with the remote, 动态压缩 by ear, and a vertical and a 4:3 video on 图像比例 自动.

### [2026-11-30] Milestone M19 (Task `M19.6`): The Reproduction — Done
* **Status**: ✅ Done. The reproduction ran last, unattended, by the user's decision, and found no hang in 5 cycles. Step 3, `F6` and the exit lead are in code, and 解码能力, 退出应用 and 不保留活动 were checked on `<physical-tv>` (the entry above).
* **How it ran** (`<physical-tv>`, 2026-11-30 evening, a dev build of `5054561` with no stubs): the Media3 test page, signed out, through the thread ripper, so nothing reached any history. Each cycle paused a video, then pressed Home and slept the TV for 60 s, then force-stopped the app, then killed it. `./tool/tv_m17/health.sh quick` ran before and after every step.
* **Result**:
  * `media.player` answered in 0.14 to 0.71 s before and after every step of all 5 cycles. Every play decoded in hardware (`hwRender:1, gdec:0`).
  * At Home the video decoder was released with the surface, and only the audio decoder and track stayed held, as `M17.6`'s decision 3 has it.
  * No hang, so the trigger is still unknown. Step 2 (releasing the rest when the app goes to the background) is not taken: nothing here shows it is needed, and it would undo `M17.2`'s pause on Home. If the hang comes back, a kill with live decoders is still the lead, and step 3 keeps the app from freezing meanwhile.
* **Seen on the way**:
  * While the app was in the background or the TV asleep, the paused player kept retrying its loads from the ripper's `127.0.0.1` every 8 to 12 s ("failed to connect"). A paused player still fills its buffer, and the proxy wasn't answering then. It cost nothing visible here; `M19.4`'s long pause is where it matters, and `M18` can look at loads while paused.
  * A first try without the ripper got 403 from one CDN mirror on the signed-out test page and played nothing, so it was discarded.
* **End state**: the TV has a clean `5054561` build, 直播默认画质 is 原画, 不保留活动 is off, nothing is left in the TV's temporary folder, `media.player` answered in 0.24 s, and the TV is asleep. The SDK patches on that computer are reverted.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Next**: `M19.2`'s 原画 run, when room 1703958289 is live (offline at each check on 2026-11-30); `M19.4`'s long pause. The user's checks: typing with the remote, 动态压缩 by ear (`M19.7`), and a vertical and a 4:3 video on 图像比例 自动 (`M19.1`).

### [2026-12-01] Milestone M19 (Task `M19.4`): The Long Pause on `<physical-tv>` — In Progress
* **Status**: 🔄 In Progress. Play after a pause past the link's `deadline` fetches a fresh link at once, with no retries on the old one and no failure screen. The picture stood still about 36 s, not a few seconds, on a network that was slow all day. The direct link (the ripper off) couldn't be checked, because no mirror plays here without the ripper.
* **How it ran**: from a session on the user's computer, a dev build of `5054561` with player logs on, and 无痕模式 on. The user chose to run it at once (2026-11-30).
* **Run A, the ripper on** (2026-11-30): an ordinary 1080P60 AVC video in the app, opened at 17:37:53 EST and paused at 0:32.6. The TV slept from 17:40 to 19:45, and the app stayed alive throughout. The link's `deadline` isn't in the log, since the ripper's `127.0.0.1` URL stands in for the CDN's, so the fetch time + 2 h (19:37:52) was used. After Play, at 19:45:12.705 by the TV's clock:
  * +0.1 s: `play: the link is past its deadline`, then `refetch the play link … at 32589 ms`.
  * +0.8 s: the fresh link opens through the ripper (`open gen=3 … start=32589`).
  * +23.1 s: one `loadError host=127.0.0.1 … SocketTimeoutException`, on the fresh link's first media load.
  * +36.3 s: `firstFrame 35465ms`; the picture moves. A short rebuffer follows, then it plays on from the paused position (34054 ms at 19:46:01).
  * The screen recording agrees: one still picture, from 0.3 s to 35.8 s after Play.
  * So the `R40` path is gone: before, the fresh link came after three retries on the dead one, about 35 s each, about 2 minutes in all. What's left is the fresh link's own start. Ordinary opens through the ripper took 10 to 36 s to a first frame that day, with the same `127.0.0.1` timeouts, so the pause's own share can't be told apart.
* **Run B, the ripper off** (2026-11-30 and 12-01), one try per mirror with pauses between:
  * 备用URL: the link's `upos-sz-mirrorcosov` host redirects to `upos-hz-mirrorakam.akamaized.net`, which answers 403. The 403 path fetched a fresh link at once (`refetch … status=403 at 0 ms`), which got the same, then 3 retries and the failure screen 视频链接打开失败（HTTP 403），已重试 3 次.
  * aliov: 403 straight from `upos-sz-mirroraliov`.
  * hwov and hk_bcache: their hosts don't resolve on this network (`UnknownHostException`; DNS gives hwov a CNAME with no address and cn-hk-eq-bcache-01 no answer).
  * So with 线程撕裂者 off, no video plays on this network. Whether the CDN refuses this network or the player's request differs isn't known: the log names only the host and status, and it cuts the URL before its query, so the same request couldn't be repeated outside the app. The ripper fetches the same links from its own hosts.
* **End state**: CDN 设置 is 备用URL again and 线程撕裂者 is on, 无痕模式 on, and the TV asleep, with `media.player` answering in 0.14 s.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Left**: the long pause again on a day the network gives an ordinary open a few seconds' start, to tell the pause's share from the network's; and the direct link on a network where a mirror plays without the ripper. `M19.2`'s 原画 run still waits for room 1703958289, which was offline at each check (2026-11-30 12:09, 12:16 and 17:10 EST, and 2026-12-01 15:57 EST).

### [2026-12-02] Milestone M19 (Task `M19.2`): 直播加速 at 原画 on `<physical-tv>` — Done
* **Status**: ✅ Done, by the task's second clause. On this TV's link, 直播加速 keeps an ordinary 1080p 原画 room in its live window for 10 minutes in one open, which it can't do without it. A 1440p 原画 room falls out of its window with 直播加速 on or off, because the TV takes in at most about 6 Mbit/s and that stream needs 6 to 11. That limit is measured and written down here.
* **How it ran**: from a session on the user's computer, 2026-12-01 and 12-02. It used a dev build of `708e115` with player logs and the Media3 test page (`signedIn=1`, `qn=10000`, `http_hls`, `fmp4`, `nocap=1`), so no room entry or heartbeat was sent. Rooms were picked through the public live API, without opening them in the app. Room 1703958289 was offline at every check, so the user allowed any live room above 1080p (2026-12-01). Each run lasted about 10 minutes, through `tool/tv_m17/run.sh`'s guard. Since the test page doesn't reconnect, the driver reopened it after each error. Every decoder start had `hwRender:1, gdec:0`, the guard never fired, and `media.player` answered in 0.13 to 0.20 s before and after each run. The TV's Wi-Fi receive counter was read every 5 s. Wi-Fi 6 at RSSI −39 and a 1201 Mbps link, so the radio isn't the limit.
* **The rooms**: both are HLS fMP4 AVC at 30 fps, with 1-second segments and a 6 to 7 s window, from `d1--ov-gotcha207`.
  * 1440p: room 1896160638, 2560 × 1440, 6 to 11 Mbit/s. Room 1952677380, also 1440p AVC, gave the same pattern on 2026-12-01.
  * 1080p: room 23526339, about 3.3 Mbit/s (2.1 to 4.9).
* **Results**, 10 minutes per run:

  | Room | 直播加速 | Opens | No picture | First frame (median) | Stalls | behindLiveWindow | Received (median, max) |
  | :--- | :--- | ---: | ---: | :--- | :--- | ---: | :--- |
  | 1440p | on | 23 | 12 | 11.9 s (5.3–13.8) | 9, 61 s in all | 23 | 5.4, 6.3 Mbit/s |
  | 1440p | off | 26 | 0 | 2.7 s (1.7–4.5) | 39, 94 s in all | 26 | 2.4, 5.2 Mbit/s |
  | 1080p | on | 1 | 0 | 4.5 s | 0 | 0 | 3.8, 5.9 Mbit/s |
  | 1080p | off | 12 | 0 | 2.7 s (1.6–3.9) | 31, 47 s in all | 11 | 3.1, 3.7 Mbit/s |

  * 1080p with 直播加速: 17,828 frames rendered with none dropped, and the buffer held at 4.5 to 5.8 s. The module served 601 segments: 122 already fetched ahead, 479 joined in flight, and none handed back to Media3. It raced five nodes (`ov-gotcha207`, `ov-gotcha208`, `ov-gotcha208b`, `cn-gotcha208`, `cn-gotcha204`).
  * 1080p without it: each open stalled about 1.6 s every 10 to 15 s, and each stall left it further behind, until it passed the window about every 40 s. The TV received just the stream's own rate. Loading one 1-second segment at a time can't hide each request's wait in a 7-second window.
  * 1440p with it: 直播加速 more than doubles what the TV receives, but that's still below the stream's rate. Its second copies compete for the same bandwidth, so half the opens fell out before a picture. Without it, every open shows a picture in under 5 s and falls out 6 to 24 s later.
* **The limit**: from the user's computer on the same network, one connection gets 6 to 10 Mbit/s and four together 28 to 34. The TV never took in more than about 6 Mbit/s in the app. Whether that's the TV (its networking or CPU) or the app's HTTP stack isn't known yet. The TV has no `curl` or `wget`, so a raw download test there needs the user's go-ahead, which has been asked.
  * **Later the same day**: the limit was a glitch in the TV's Wi-Fi. The user turned the TV's Wi-Fi off and on, and it then got over 500 Mbit/s (2026-12-02; the entries below).
* **A lead, not measured on its own**: the hedge (a second copy after 0.4 s) rarely wins on this link. On 1080p, 412 copies started and none won; on 1440p, 17 of 211 won. Its duplicate traffic is likely part of the extra receive with 直播加速 on, and part of 1440p's slow start.
* **End state**: settings as before (直播默认画质 原画, 线程撕裂者：直播加速 on). 无痕模式 was turned on again after the runs' force-stops. Nothing was left in the TV's temporary folder, and the TV is asleep. No coins were spent and nothing was sent.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **For the user to place**: the raw download test on the TV; what the app should do with a room faster than the TV can receive (for example, start such a room one quality lower); and whether the hedge should wait longer or stop when the link is full.

### [2026-12-02] Milestone M19 (Task `M19.2`): The TV's Download Limit Was a Wi-Fi Glitch
* **Status**: ✅ Done (the task). A follow-up to the 原画 runs above, with the user's go-ahead (2026-12-02). The TV took in about 5 Mbit/s every way, outside the app too, so the limit wasn't the app's. It wasn't the TV's hardware either: later that day the user turned the TV's Wi-Fi off and on, and the TV then got over 500 Mbit/s up and down. This entry first read the limit as the TV's own receive path; the reading below is corrected.
* **How it ran**: a small Java tester (about 100 lines) using `java.net.HttpURLConnection`, the API Media3's `DefaultHttpDataSource` uses, run on `<physical-tv>` with `app_process` outside the app. The same class ran on the user's computer, on Wi-Fi on the same network, right after. It sent the app's User-Agent and Referer. The plan was a static `curl`, but pushing a downloaded binary to the TV was refused by that session's permission check, so nothing reached the TV. The tester was removed afterwards.
* **What was fetched**: a live room's 原画 (HEVC 1440 × 2560 fMP4, about 12.5 Mbit/s): 30 consecutive segments from `d1--ov-gotcha207`, 0.9 to 1.85 MB each, 37.9 MB in all. And one 20 MB range of a video from `upos-sz-mirrorcosov`.
* **Results** (Mbit/s):

  | Test | `<physical-tv>` | The user's computer |
  | :--- | ---: | ---: |
  | 30 segments in turn, one connection | 4.31 (time to first byte 380 ms median, 2.2 s per segment) | 75.4 (35 ms, 0.12 s) |
  | 4 at once, 30 s | 5.30, and 4.68 repeated | 353.6 |
  | 8 at once, 20 s | 3.23, with 10 read timeouts | — |
  | One 20 MB range | 5.08, and 5.54 repeated | 286.3 |
  | Plain HTTP from the computer over the home network, no TLS | 4.06 and 4.69 | — |

  * The TV's Wi-Fi receive counter read a median of 5.2 and a maximum of 5.9 Mbit/s throughout, the same ceiling as in the live runs.
  * The TV's TCP buffers allow far more (`tcp_rmem` up to 2 MB, cubic, window scaling on), and its CPU was 60 % idle. It reports Wi-Fi 6 at 5 GHz, RSSI −39, and a 1201 Mbps transmit rate. Pings from the computer took 4 to 107 ms against 3.3 ms to the gateway.
* **Reading** (corrected 2026-12-02): the app, Media3, TLS, the CPU, the CDN and the internet path are ruled out. The same few Mbit/s show up with one connection or eight, on the CDN or the home network, and with or without TLS. The cause was the TV's Wi-Fi in a bad state, which turning it off and on cleared (the user, 2026-12-02). The link's reported rate and RSSI looked fine throughout; the receive counter and the slow pings were the signs. So the 1440p results above measure that glitch, not the TV, and the runs are repeated at full speed below. The slow opens of 2026-11-30 (10 to 36 s, `M19.4`) may have been the same glitch; that isn't known.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **For the user**: if the TV is slow again, turn its Wi-Fi off and on first. The router, Ethernet and power-saving checks this entry first asked for aren't needed.

### [2026-12-02] Milestone M19 (Task `M19.2`): 1440p 原画 at Full Speed on `<physical-tv>`
* **Status**: ✅ Done (the task). With the TV's Wi-Fi fixed, a 1440p 原画 room plays 10 minutes in one open with 直播加速 on and with it off: no stall, no `behindLiveWindow`, no dropped frame. The TV takes the stream in at its own rate, 7 to 9 Mbit/s, above the old ceiling of about 6. So the 1440p failures earlier the same day were the Wi-Fi glitch, as the user found.
* **How it ran**: from a session on the user's computer, 2026-12-02 from 14:31 EST, after the user turned the TV's Wi-Fi off and on and then 无线调试 on again (turning Wi-Fi off turns wireless debugging off too). The same dev build of `708e115` with player logs and the same test page as the runs above (`qn=10000`, `http_hls`, `fmp4`, `codec=avc`, `signedIn=1`, `nocap=1`), each run 10 minutes through `tool/tv_m17/run.sh`'s guard. Every decoder start had `hwRender:1, gdec:0`, the guard never fired, and `media.player` answered in 0.13 to 0.19 s before and after every run. The radio read as it did during the glitch: Wi-Fi 6 at 5 GHz, RSSI −40, a 1201 Mbps link.
* **The room**: 1952677380, now 2560 × 1440 at 60 fps (30 fps on 2026-12-01), AVC, from `d1--ov-gotcha207`, HLS fMP4 with 1-second segments and a 6 to 7 s window, 0.64 to 1.07 MB a segment (5.1 to 8.5 Mbit/s). Room 1896160638 was offline.
* **Results**, 10 minutes per run:

  | 直播加速 | Opens | No picture | First frame | Behind live at start | Stalls | behindLiveWindow | Frames rendered, dropped | Buffer | Received (median, max) |
  | :--- | ---: | ---: | ---: | :--- | ---: | ---: | :--- | :--- | :--- |
  | on | 1 | 0 | 2.3 s | 3.0 s of 6 | 0 | 0 | 35,668, 0 | 1.6–2.6 s | 7.3, 8.9 Mbit/s |
  | off | 1 | 0 | 3.8 s | 5.0 s of 6 | 0 | 0 | 35,648, 0 | 2.5–3.3 s | 7.4, 8.8 Mbit/s |

  * With 直播加速 the picture starts 1.5 s sooner and nearer the live edge, and the buffer runs a little lower. Neither run came close to a stall.
  * 直播加速 served 598 segments: 228 already fetched ahead, 370 joined in flight, none handed back to Media3. It raced the same five nodes as before.
  * The hedge started 317 second copies and none won. So it doesn't win at full speed either, on these nodes.
  * The first run without 直播加速 was cut short at 14:45 when the computer's adb server lost the TV (the TV stayed up, and the test page played on with no frame dropped). Before that, one open fell out of the window after 9 s, with one 6.2 s stall, and the next played on without error. The table has the full rerun.
* **Reading**: at full speed both paths play a 1440p60 room cleanly, so the question of a room faster than the TV can receive only comes back if the TV's link drops again. 直播加速's measured gain is now at the start (sooner, nearer the live edge) and on a link that can't keep up (the 1080p runs above). Its hedge won none of 317 copies here, against 17 of 623 in the slow runs above, which is still a lead for the user to place.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

### [2026-12-02] Milestone M19 (Task `M19.4`): The Long Pause at Full Speed on `<physical-tv>` — In Progress
* **Status**: 🔄 In Progress. With the TV's Wi-Fi fixed, Play past the deadline through the ripper fetches a fresh link at once and is ready in 6.8 s, against 36 s on 2026-11-30, and plays on from the paused position. How long the picture stood still wasn't measured, because the app was behind the TV's home screen at the wake. With the ripper off, the direct link plays now, but Play after the long pause ended on the failure screen: the fresh link named an akamai host, which refuses this network.
* **How it ran**: from a session on the user's computer, 2026-12-02 from 15:00 to 19:56 EST, with the same dev build of `708e115` with player logs as the 1440p runs. 无痕模式 was on throughout (one process from 15:00 to the end). The video was BV1gR1gzLEPs at 1080P60 AVC. The deadline was taken as the fetch time + 2 h, as before.
* **Ordinary opens first**, the reason for the rerun:
  * Through the ripper (线程撕裂者 on, CDN 设置 备用URL), three opens reached a first frame 1.1 to 1.3 s after the player's open, 2.3 to 2.5 s after the page sent the link. On 2026-11-30 such opens took 10 to 36 s.
  * Each of them then stalled once, about 1.5 s after the first frame, for 1.6 to 1.7 s. Run A's own open stalled 10 s.
  * With the ripper off, 备用URL played straight from `upos-sz-mirrorcosov` (first frame 0.68 s, 85 s with no stall). On 2026-11-30 the same setting got 403 through akamai. aliov still answers 403, then 视频链接打开失败（HTTP 403），已重试 3 次 25 s after the open.
  * 备用URL's host changes from link to link, and the play API picks it, not the app. At 17:41:00 a link named `upos-hz-mirrorakam.akamaized.net` for the video and cosov for the audio (403, a fresh link, 3 retries, the failure screen). At 17:41:48 the next named cosov for both and played (first frame 0.67 s).
* **Run A, the ripper on**: opened at 15:06:38, paused at 0:22.2 at 15:07:12, and the TV asleep from 15:07:41 with the app alive. Deadline about 17:06:38. From 16:09 to 17:37 the computer couldn't reach the TV over adb (its own network privacy setting, which the user fixed), so the user woke the TV with the remote at 17:34. That left the TV on its home screen with the app behind it. Play went in at 17:37:41.6, 31 minutes past the deadline:
  * +0.1 s: `play: the link is past its deadline`, and a refetch at 22197 ms at once, with no retries on the old link.
  * +0.6 s: the fresh link opens through the ripper.
  * +6.8 s: ready to play, with no load error. On 2026-11-30 the first frame came at +36 s.
  * Play reached the app's media session with the app in the background, so it played with no picture, and the still picture's length wasn't measured. Brought to the front at 17:38:48, it showed a first frame 1.8 s later and played on from 0:22 with no stall (2:34 at 17:40:03, as the clock says).
* **Run B, the ripper off, 备用URL** (the user chose to run it, 2026-12-02): opened at 17:41:48 on cosov, paused at 0:29.6 at 17:42:19, and the TV asleep from 17:42:44. Deadline about 19:41:48. Woken by adb at 19:52:04, with the app on top:
  * Before Play, the player loaded again on its own when the screen came back, with the expired link: 403 at 19:52:08.0. The 403 path fetched a fresh link at once (19:52:08.1), but its audio named akamai (its video was on cosov): 403, retry 1 of 3.
  * Play at 19:52:15.8 started the attempts again from 0, all 403 from akamai. At 19:52:48.4, 33 s after Play: 视频链接打开失败（HTTP 403），已重试 3 次. The picture stood still throughout, and 21 loads were refused (20 on akamai, 1 on cosov).
  * There was no `past its deadline` line, since the expired link had already been tried and replaced at the wake, before Play.
  * Select on 按确认键重试 at 19:53:43.8 fetched a fresh link at once, on cosov this time. The first frame came 2.7 s later, and it played on from 0:29.6 with no stall.
* **Reading**: through the ripper, the `R40` stall stays gone, and the fresh link's start now takes seconds, not 36 s. So most of 2026-11-30's 36 s was the slow network, perhaps the same Wi-Fi glitch. The still picture needs one more long pause with the app in front at the wake. Without the ripper, Play after a long pause works when the fresh link names a host that serves this network, and fails when it names akamai, which retrying the same host can't fix.
* **End state**: 线程撕裂者 on, CDN 设置 备用URL, 线程撕裂者：直播加速 on, 直播默认画质 原画, 默认画质 1080P 60帧 and 无痕模式 on, all checked on screen. No coins were spent and nothing was sent. Nothing was left in the TV's temporary folder, and no `adb reverse` rule. `media.player` answered in 0.17 s, and the TV went to sleep at 19:56.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **For the user to place**:
  * Whether the player should load again with an expired link when the TV wakes, before Play. In run B that used up a fresh link before Play was pressed.
  * Whether Play should start the retries from 0 again. In run B that made 8 attempts on akamai before the failure screen.
  * Whether a fresh link that lands on akamai should be asked for again, since akamai refuses this network and the next link often names cosov.
  * The short stall about 1.5 s after the first frame through the ripper.
* **Left**: the long pause through the ripper once more, woken by adb with the app in front, to time the still picture.

### [2026-12-02] Milestone M19 (Task `M19.4`): A Refusing Host Goes Last, and a Paused Video's Error Waits for Play — In Progress
* **Status**: 🔄 In Progress. Fixes 1 and 2 for run B, the user's pick (2026-12-02), in code with tests. Next: the long pause with 线程撕裂者 off on `<physical-tv>`.
* **What run B's logs show** (read afterwards): the paused player was still filling its buffer when the TV went to sleep at 17:42:44, and its loads failed at 17:42:49 (`SocketException`, then `UnknownHostException` for cosov). Its retries waited out the sleep and ran at the wake, on the expired link. Nothing redirected: the fresh link named cosov for the video and akamai for the audio, and every 403 after it was the audio's. 17:41:00's failed open was the other way round. So on 备用URL the play API lists akamai first for one stream or the other from time to time.
* **Fix 1, a host that refuses a fresh link**:
  * The bridge now sends the host of the URL that answered with the error (`TvExoPlayer.kt`, the `error` event's `host`).
  * A 403 on a link that isn't past its deadline records its host for the app's run (`lib/tv/tv_exo_hosts.dart`). An expired link's 403, and the thread ripper's loopback proxy, never count.
  * The next link's choice puts a recorded host's URLs after the others: one line in `VideoUtils.getCdnUrl` (`lib/utils/video_utils.dart`, an upstream file). A list with only such URLs keeps its order, and off TV nothing is ever recorded.
  * A 403 from a host not seen refusing before may fetch another fresh link, up to 3 per stream before it plays (`TvExoPlayer.refusedRefetches`). A host already known gets the usual single fetch, then the retries.
* **Fix 2, a paused video's network error**: it's held for Play instead of retried in the background. Play reopens the same link at the position, with the whole retry budget, or fetches a fresh link when the link is past its deadline. A seek while it's held moves the position for that reopen. A paused video's 403 still fetches a fresh link at once, which opens paused (`F4`, M19.9). Live rooms reconnect as before.
* **How it was checked**: new tests in `test/tv_exo_player_test.dart` (an error held while asleep, then Play past the deadline; Play before it reopens where a seek left it; a refusing host fetches again up to 3; an expired link's 403 and the loopback proxy aren't recorded) and `test/video_utils_test.dart` (备用URL skips a refusing host for video and audio; the order otherwise). CI's analyze and the TV test list pass.
* **Files Changed**: `lib/tv/tv_exo_hosts.dart` (new), `lib/tv/tv_exo_player.dart`, `lib/utils/video_utils.dart`, `android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt`, `test/tv_exo_player_test.dart`, `test/video_utils_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

### [2026-12-03] Milestone M19 (Tasks `M19.1`, `M19.3`): The User's Checks, and 画面比例 With the Wider Layer — In Progress
* **Status**: `M19.3`'s last look passed. `M19.1` stays 🔄 In Progress: a vertical video is right, and a 4:3 video and the layer past the screen's edges are left.
* **The user's checks** (2026-12-03, on `<physical-tv>`, by the user):
  * Chinese typed with the remote works (`M19.3`).
  * A vertical video on 图像比例 自动 shows right (`M19.1`).
* **Asked** (the user, 2026-12-03): whether the fix should be a switch; whether 画面比例 still works after it; how it treats vertical and 4:3 videos, and whether it pads black bars.
* **Read in the code** (`lib/tv/tv_exo_view.dart`, `TvExoPlayer.kt` at `5c5ebf8`; nothing run):
  * Nothing pads the picture or touches its frames. Each 画面比例 places the hole as before (`TvExoView.fitRect`). The fix only sends the layer's rect 4/3 as wide as the hole, centred on it, when the TV won't call the source wide (`layerRect`), so the TV's middle 3/4 is the hole. The bars at the sides are the view's own fill around the hole, as on mpv, over the TV's own bars in the layer's outer eighths.
  * Whether to widen follows the video's decoded size, as the TV's choice does, not the hole. So a 16:9 video forced to 4:3 isn't widened and shows squeezed as asked, and a vertical video forced to 4:3 is widened and fills the 4:3 box.
  * A 4:3 video on 自动 (1440 × 1080 on a 1920 × 1080 screen): the layer is the whole screen, and the TV's middle 3/4 is the hole. Before the fix it was drawn 1080 wide.
  * Where a non-wide video is shown wider than 3/4 of the screen, the layer runs past the screen's edges: 拉伸 and 16:9 on a vertical or 4:3 video (2560 wide, from -320), and a 3:2 video on 自动 (2160). The `FrameLayout` places it there with a negative margin. Whether the TV's picture logic then measures the whole layer or only the part on screen hasn't been seen. If only the part on screen, those show as they did before the fix, in the middle 3/4 of the screen. 4:3, and 自动 on vertical and 4:3 videos, stay on screen.
  * It is already a switch: 适配电视的图像比例「自动」 in 音视频设置, under 解码能力, on by default on a MediaTek SoC. It follows the TV's 图像比例 (off when the TV is on 16:9 or 放大), which the app can't read. Proposed to the user: keep it as it is, with nothing added to the HUD, since the TV's mode rarely changes.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Next** (the user's look on `<physical-tv>`, 图像比例 自动): a 4:3 video on 自动; a vertical video on 拉伸 and on 16:9, which should fill the screen. If those show in a 4:3 box in the middle, the TV measures only the part on screen, and that case is written down or taken up with the user.

### [2026-12-03] Milestone M19 (Task `M19.1`): 画面比例 Within the TV's Middle 3/4 — In Progress
* **Status**: 🔄 In Progress (the task). The user's look answered the question about the layer past the screen's edges; the fix for it is in code with tests. The user's look at a dev build is left.
* **The user's look** (2026-12-03, `<physical-tv>` on 图像比例 自动, seven photos; switch on):
  * An IMAX video (`BV19iaM6aE92`) and a 4:3 video (`BV1gLfYBtES6`) keep their shape, in the middle, in every 画面比例.
  * A vertical video (`BV1q94y137ac`): right on 自动 and 限制, and a 4:3 box on 4:3, as asked. On 拉伸 and 16:9 it shows as the same 4:3 box. The photos show the whole frame squeezed into the box, not cropped.
  * So the TV counts only the part of the layer on screen, and draws a source it doesn't call wide in the middle 3/4 of that: never wider than 3/4 of the screen. It was the same before the fix (`M17.12`: "even stretched to the whole screen it shows as 4:3"). The user expected 拉伸 to fill the screen and 16:9 to keep its shape.
* **What changed**: with 适配电视的图像比例「自动」 on, a source the TV doesn't call wide is fitted in the middle 3/4 of the view's box instead of the whole box (`TvExoView.fitRect`, which the view now gives the switch). The layer, 4/3 as wide as the hole, is then at most the box, so it stays on screen. On a 1920 × 1080 screen:
  * 拉伸: 1440 × 1080, as the TV showed it, now with the layer at the screen instead of 2560 wide.
  * 16:9: 1440 × 810, a 16:9 picture, where the TV drew a 4:3 box.
  * 自动 on a 3:2 video: 1440 × 960, where the TV squeezed it to 4:3. The same for an IMAX video at 1.43:1, if that is its shape.
  * 自动 and 限制 on vertical and 4:3 videos, and 4:3: unchanged.
  * A wide source, an unknown size, or the switch off: the whole box, as before.
* **For full screen**: 拉伸 and 16:9 can't fill the screen for such a source while the TV is on 自动. With the TV on 16:9 and the switch off, the TV draws the layer as it is, so every 画面比例 works as on a phone. The READMEs' known issues now say this, in place of "a fix is planned"; their `M19.3` line (Chinese input) is gone, since it works.
* **Files Changed**: `lib/tv/tv_exo_view.dart`; `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`, `ARCHITECTURE.md`; `README.md`, `README.en.md`.
* **Verification**:
  * 2 new tests in `tv_exo_player_test.dart`: every fit of vertical, 4:3, 3:2, 1.43:1 and square videos, with the fitted rects above and the widened layer inside the screen; a wide video and the switch off as before. And on a MediaTek SoC, 拉伸 on a vertical video sends a layer of the screen, not 2560 wide.
  * Both fail on the old view. The TV checks as CI runs them, with all patches applied: analyze finds no issues, and 505 tests pass (503 before, plus 2).
* **Next**: the user's look at a dev build on 图像比例 自动: a vertical video on 16:9 (a 16:9 picture, 3/4 of the screen wide) and on 拉伸, and the IMAX video on 自动.

### [2026-12-03] Milestone M19 (Task `M19.1`): Every 画面比例 by the User's Eye — Done
* **Status**: ✅ Done.
* **Checked** (the user, 2026-12-03, `<physical-tv>` on 图像比例 自动, a dev build of `5d7eddd`, the switch on), each as expected:
  * A 4:3 video (`BV1gLfYBtES6`): 16:9 keeps the 4:3 box's width and is shorter, with bars on all sides; the others show the 4:3 box.
  * An IMAX video (`BV19iaM6aE92`): 自动 has thin bars above and below and the same side bars as the 4:3 video, so it keeps its shape; 拉伸, 4:3 and 16:9 stretch or squeeze it vertically in that width.
  * A vertical video (`BV1q94y137ac`): 自动 right; 拉伸 and 4:3 stretch it to the 4:3 box; 16:9 is shorter than that.
* **Done when** is met: vertical, 4:3 and 16:9 sources show right on 自动, the TV mode it targets, and the layer follows a size change at once (`N4`). Full screen for a narrow video on 拉伸 or 16:9 isn't possible while the TV is on 自动; with the TV on 16:9 and the switch off it is, as the READMEs' known issues say.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

---

### [2026-12-03] Milestone M19 (Task `M19.4`): Fixes 1 and 2 on `<physical-tv>` — In Progress
* **Status**: 🔄 In Progress. Fix 1 works on `<physical-tv>`, and so does Play after a long pause with 线程撕裂者 off. With 线程撕裂者 on, the hold and the fresh link worked, but the picture froze after Play while the sound played on. Not merged: the user picks whether to find the cause first (asked 2026-12-03).
* **How it ran**: from a session on the user's computer, from 2026-12-02 22:00 to 2026-12-03 02:44 EST, with a dev build of `a908cd2` with player logs. 无痕模式 was on throughout, and CDN 设置 on 备用URL.
* **Fix 1** (线程撕裂者 off):
  * At 22:12:26 the audio link named `upos-hz-mirrorakam.akamaized.net`: four 403s in 3.1 s, then the error with its host and a fresh link. The fresh link named cosov for both streams, and the first frame came 4.5 s after the open.
  * The next 7 opens (3 videos) used cosov for both streams, with first frames in 0.6–1.9 s. Over the same minutes the play API, asked from the computer, named akamai first 8 times in 11.
  * After a force-stop, the first open named akamai 5 times in 5. Each time: one round of 403s, the host recorded, one fresh link on cosov, a picture in about 4.5 s, and no failure screen.
  * Not seen: a fresh link after a long pause that names a host not yet recorded, since akamai was recorded in the paused process.
* **Long pause A** (线程撕裂者 off): the link fetched at 22:21:48, paused at 0:29.8, and the TV asleep from 22:23:35. The TV's network stayed up and Media3 had its buffer, so no error came and nothing was held. Woken by adb at 00:27:02 with the app in front, the paused picture came back and nothing loaded. Play at 00:27:21.1 logged `play: the link is past its deadline` and fetched a fresh link at once, on cosov. The first frame came 3.5 s after Play (the paused picture, then black with the loading icon for about 3.3 s), and it played on from 0:29.8 to 1:55.1 with no stall.
* **Long pause B** (线程撕裂者 on): opened at 00:31:11, paused at 0:19.1, and the TV asleep from 00:31:54.
  * While asleep, Media3 kept retrying its loads through the ripper's loopback proxy, and every connect timed out after 8 s: 139 load errors from 00:32:14 to 01:02:00, then quiet. Why the proxy stopped answering while the TV slept isn't known.
  * Woken by adb at 02:36:02 with the app in front. At 02:36:06.5 the connection timeout reached the app: `held for Play: network ERROR_CODE_IO_NETWORK_CONNECTION_TIMEOUT status=null at 19056 ms`, and no retries followed. The screen was black with danmaku: the error took the paused picture.
  * Play at 02:36:21.9: past its deadline, a fresh link, the ripper's open at 02:36:22.6, and a first frame at 02:36:32.8, 10.9 s after Play.
  * Then the picture froze while the position and the sound ran on. SurfaceFlinger's video layer got 7 frames around 02:36:33 and none after, and the decoder logged `C2BqBuffer` dequeue failures every 5 s while playing. The 0:19 picture stood for 77 s while the position went to 1:36, and 13 s more of Play at 02:41 brought no new frame.
  * Leaving the video and opening it again, still through the ripper, played normally. The TV's media service answered throughout.
  * A lead, not a cause: in the stuck state the app had two SurfaceView video layers, and at the wake the decoder was bound to two surfaces 60 ms apart; the fresh link's open used the second. In run A the fresh link's open used a different surface from the wake's as well.
* **Reading**: fix 1 does what it should. Fix 2's hold worked as designed in run B, and Play past the deadline fetched a fresh link at once in both runs. The freeze is one run. Unlike run A, the player had stopped with an error at the wake, which released the decoder after the surface was bound twice. The decoder couldn't get its buffers back from the surface, which points at the surface rather than the stream. Whether the hold, the ripper or the double bind causes it isn't known. Before fixes 1 and 2, the same error at the wake would have been retried at once, also with a new decoder, so the freeze may not be new: the 2026-12-02 run through the ripper had the app behind the home screen at the wake and can't tell.
* **End state**: 线程撕裂者 on, CDN 设置 备用URL, 线程撕裂者：直播加速 on and 无痕模式 on, checked on screen at 02:43. `media.player` answered in 0.22 s, and the TV went to sleep at 02:43:55. The dev build of `a908cd2` stays installed.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Next**: the freeze's cause from the run's logs, then long pause B again with the panel watched. The merge waits on the user's pick.

### [2026-12-03] Milestone M19 (Task `M19.4`): Fix 1 Only; a Paused Video's Error Is Retried Again — In Progress
* **Status**: 🔄 In Progress. Run B's freeze was read in its logs and tried again in 15 short runs, which didn't freeze. Fix 2's hold was taken out, the user's pick (2026-12-03, "Merge fix 1 only"), and fix 1 lands. Left: what to do about the one freeze, for the user to place.
* **The logs, read afterwards**: the picture froze inside the TV's display pipeline. After Play, the new decoder's second frame went into the TV's A/V sync queue and never left it. From then on no buffer came back, and the decoder's 9 slots stayed taken. The surface was bound once, the activity wasn't re-created, and the layer stayed visible: the "second surface" was MediaCodec moving the old decoder to its own queue before releasing it, which run A shows too. The chain before it, none of it in run A:
  * The video was still loading at the sleep, and the ripper's loopback proxy stopped answering while the TV slept (142 connect timeouts from 00:32 to 01:02).
  * At the wake, Media3 made a decoder, and its pending load error released it 91 ms later, before the hold ran.
  * At Play, a slow open: the first frame came 10.1 s after it (2.3 s in run A) and reached the screen about 1 s before the sound clock started.
  * Why the TV kept that frame isn't in the logs.
* **Short runs** (2026-12-03 on `<physical-tv>`, 03:20 to 11:28 EST): BV1gR1gzLEPs at 1080P 60帧 on 备用URL, 无痕模式 on, no screen recording. Each try opened the video, paused it while it was still loading, slept the TV 3 minutes, woke it by adb, then played and watched 54 s. None of 15 tries froze.
  * `a908cd2` (#68), 线程撕裂者 on, 8 tries: the error at the wake came in 2. Both were held, and Play reopened at the position with the first frame 7.0 and 7.6 s after Play. In the other 6 the paused picture came back at the wake, and Play played in 0.1 s.
  * `a908cd2`, 线程撕裂者 off, 2 tries: no error at the wake, and Play played in 0.1 s.
  * `5d7eddd` (`main`, before #68), 线程撕裂者 on, 5 tries: the error at the wake in all 5. It was retried at once and reopened paused 4 s later, with the first frame 0.9 to 2.4 s before Play, and Play played in 0.1 to 0.2 s.
  * Media3 raises the load error at the wake only when its loads had failed several times in a row and the surface comes back within its retry pause (about 5 s) after the last failure. A fresh process met that each time, and #68's, running since the night, 2 times in 8.
* **Reading**: the hold isn't what froze run B, and the freeze didn't come back. A refetch at Play after an error at the wake, run B's path, wasn't reached in the short runs. Where the hold changes anything, after an error at the wake, the picture stays black until about 7 s after Play, while the code before it brings the picture back paused and plays at once.
* **What changed**: the hold is taken out of `lib/tv/tv_exo_player.dart` (`_held`, `_playHeld` and their checks in `seek` and `play`). A paused video's network error is retried as before #68, and the reopen opens paused, so the picture is back before Play. Fix 1 stays as it was. Its two tests of the hold are replaced by one of the wake with fix 1: a paused video woken past its deadline gets 403, fetches a fresh link at once, and gets another when the fresh link's host refuses it, both opening paused (`test/tv_exo_player_test.dart`).
* **How it was checked**: CI's analyze is clean and the TV test list passes (512). On `<physical-tv>`, fix 1 is the code of the 2026-12-03 runs, and the paused retry is `main`'s, seen in the 5 short runs on `5d7eddd`.
* **For the user to place**: the freeze through the ripper, seen once. The ideas from the logs:
  * Stop the player when a paused video loses its surface, and prepare it again at Play. No loads or errors while the TV sleeps, but the picture stays black until Play.
  * A watchdog: while playing, if the position moves and no frame is drawn for 3 s, seek to the position, then reopen. Reopening recovered run B.
  * Log the decoder's counters and its starts and releases, to read the next freeze better.
* **Files Changed**: `lib/tv/tv_exo_player.dart`, `test/tv_exo_player_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

### [2026-12-04] Milestone M19 (Task `M19.4`): Decoder Logs for the Freeze — In Progress
* **Status**: 🔄 In Progress. For the one freeze through 线程撕裂者 (run B, 2026-12-03), the user chose logs over a change in behavior (2026-12-04, the third idea). The bridge now logs the decoder's starts, releases and counters, the surfaces, the sound's clock, and a picture that stands still while the video plays. Nothing else changes.
* **What it logs** (`TvExoPlayer.kt`, tag `TvExoPlayer`, in every build):
  * `videoDecoder start <name> in <ms> surface=#<id>` and `videoDecoder release <name> <counters>`, `audioDecoder start` and `release`, and `video enabled` and `video disabled <counters>`.
  * The counters (`TvExoRules.counters`): buffers queued in, frames sent to the screen (`rendered`), dropped and skipped frames, the longest run of drops, and decoder starts and releases.
  * `surfaceBound` and `surfaceDestroyed` name their surface (`TvExoRules.surfaceId`), and `renderedFirstFrame surface=… bound=…` names the one that took the first frame.
  * `isPlaying=<bool> at <ms> <counters>` at each start and stop.
  * `audioPlayout started <ms> after the open`, when Media3's audio clock starts, to set beside `firstFrame`. In run B the first frame reached the screen about 1 s before the sound's clock started.
  * `audioUnderrun`, `videoCodecError`, `audioCodecError` and `audioSinkError`, which Media3 reports and the bridge didn't log, and each `dropped` notice.
  * `noFrame for <ms> of playing, position +<ms> …` once no frame has reached the screen for 3 s of playing (`TvExoFrameWatch`), with the position, the buffer, the decoder, the surface and the counters. It repeats every 10 s while the picture stays still, and `frames again after <ms> of playing` follows when a frame comes. A pause or a rebuffer doesn't count toward it, and neither does a player with no surface (the app behind the home screen) or no video decoder (听视频).
* **How it was checked**: the Kotlin tests pass on the Mac against Media3 1.11.1 (62, with 6 new in `TvExoFrameWatchTest`: frames that keep coming, a still picture reported and repeated, frames again, a pause or rebuffer, no decoder or no surface, a new decoder; and 2 in `TvExoRulesTest` for the counters and the surface id). CI's analyze is clean and the TV test list passes (512); one of its tests reads `onVideoDecoderReleased`'s body, so the new line goes after the bookkeeping there.
* **On `<physical-tv>`** (2026-12-04, a dev build of the branch, 无痕模式 on): BV1gR1gzLEPs at 1080P 60帧 through 线程撕裂者, about a minute of play with a pause, a seek back, Home and back. Every new line showed, for example `videoDecoder start c2.mtk.avc.decoder in 205ms surface=#…`, `renderedFirstFrame` on the bound surface, `isPlaying=true at 0ms in=8 rendered=1 …`, `audioPlayout started 1819ms after the open` (the first frame at 1409 ms), and at Home `surfaceDestroyed`, then `videoDecoder release … in=2104 rendered=1965 dropped=14 …`. No `noFrame` line came: not in four short rebuffers, the pause, the seek, Home, or the return, where playing started 0.1 s before the surface came back and the first frame 1.7 s after it.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvExoPlayer.kt`, `TvExoRules.kt`, `TvExoFrameWatch.kt` (new), `android/app/src/test/kotlin/com/example/piliplus/TvExoFrameWatchTest.kt` (new), `TvExoRulesTest.kt`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Also**: the two `M19.4` entries of 2026-12-03 had landed under Phase 6's heading in the merge, and are back above it.

### [2026-12-04] Milestone M19 (Task `M19.7`): 动态压缩 by the User's Ear — Done
* **Status**: ✅ Done. The user listened to 动态压缩 on `<physical-tv>`, and it passed (reported 2026-12-04). That was the listening left since PR 52, asked again after `M19.16`'s lead 8 changed 动态压缩's gain (2026-11-29). The done-when also named a 自定义 `dynaudnorm` by ear, such as the dialog's example `dynaudnorm=f=250:g=5:p=0.5`. Asked whether 动态压缩 alone closes the task, the user said yes (2026-12-04). Both run through the same normalizer, `TvExoDynamicNormalizer`, and the dialog's example was measured on the TV on 2026-11-28 (output peak near 0.5, never near −40 dB).
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

### [2026-12-04] Milestone M19 (Task `M19.4`): The Still Picture After a Long Pause Through the Ripper — In Progress
* **Status**: 🔄 In Progress. On `main` after PR 68 (a paused video's error retried at once, no hold), a video paused 3 h 40 min through 线程撕裂者 got its paused picture back 10.5 s after the TV woke, before Play. Play then played in 0.1 s, with no stall and no freeze. The screen stayed black until the picture came back.
* **How it ran**: from a session on the user's computer, a dev build of `972f561` (`main`) with player logs, 无痕模式 on, CDN 设置 备用URL and 线程撕裂者 on. BV1gR1gzLEPs at 1080P 60帧 opened at 00:43:16 EST, paused at 0:01.2 while it was still loading, and the TV asleep from 00:43:28 with the app alive. The link's deadline was about 02:43.
  * While asleep, Media3 kept retrying its loads through the ripper's loopback proxy: 77 connect timeouts from 00:43:58 to 00:59:55, then quiet, as in run B (2026-12-03).
  * The wake planned for 02:54 didn't run: the computer's adb server lost the TV at 02:28, when the session on the computer restarted. Reconnected, the TV was still asleep, with the same app process and the video paused, and it was woken by adb at 04:23:35, 1 h 40 min past the deadline, with the app in front.
* **The wake**, by the TV's clock from `KEYCODE_WAKEUP` at 04:23:35.3:
  * +3.8 s: `surfaceBound`, the screen's surface back. One more connect timeout to the proxy came in at the same moment.
  * +4.5 s: the error reached the app (`ERROR_CODE_IO_NETWORK_CONNECTION_TIMEOUT`). The link was past its deadline, so it fetched a fresh link at once, with no retry on the old one.
  * +5.2 s: the fresh link opened paused through the ripper.
  * +10.5 s: `firstFrame 5328ms`, and the TV's video pipeline flipped its first frame to the panel 0.1 s later. The screen recording agrees: black, then the paused picture, about 0.2 s from the log's time once the recording is lined up by Play.
  * Play at 04:23:52.2, 17 s after the wake: playing 0.08 s later and the audio clock on 0.1 s later. It played 55 s with no stall, from 0:01.2 to 0:55.9. The TV's pipeline flipped a frame about every 5 s with rising frame IDs, and both video layers were still taking frames at the end.
* **Reading**: the picture comes back before Play, so Play itself is quick. The 10.5 s are the surface's return (3.8 s), the dead connection's error, the fresh link's fetch (0.7 s) and the open through the ripper (5.3 s). In the 2026-12-03 short runs on `5d7eddd` the same path, with a link not yet expired, waited 4 s for its retry and showed the picture about 9.4 s after the surface. Run A on 2026-12-03 (the ripper off) had no error at the wake, so the paused picture came back at once, and Play fetched the fresh link and showed a picture 3.5 s later.
* **End state**: the dev build of PR 71's branch installed for its log check (entry above), 无痕模式 on, CDN 设置 and 线程撕裂者 as found, `media.player` answering in 0.14 s, nothing left in the TV's temporary folder and no `adb reverse` rule, and the TV asleep at 04:34.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **For the user to place**: by its done-when, counted from Play, `M19.4` now passes both ways: through the ripper Play plays at once after the paused picture is back, and with the ripper off Play shows a picture 3.5 s later. What's left is the black screen for about 10 s after a wake through the ripper, and whether that closes the task.

### [2026-12-04] Milestone M19 (Task `M19.4`): Closed by the User — Done
* **Status**: ✅ Done. Shown the still-picture timing (the paused picture back 10.5 s after a wake through 线程撕裂者, and Play at once), the user closed the task on 2026-12-04: "Close it." The done-when is met counted from Play, both with the ripper on and off.
* **Left for later**: the user would like the black screen after a wake revisited with the playback performance work, or covered by something on screen, such as a loading animation, that shows the progress. It's in `M18.3` (start-up and seeking) as a candidate: shorten the wait, or show progress while it lasts.
* **The freeze**: seen once (run B, 2026-12-03), not since, with 15 short runs and this long pause clean. PR 71's logs record the decoder's state if it comes back (`noFrame` in the `TvExoPlayer` log).
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

### [2026-12-04] Milestone M19 (Task `M19.13`): Closed by the User — Done
* **Status**: ✅ Done. Told what the task still lacked, the user closed it on 2026-12-04: "Sure close it."
* **Checked on the TV** (2026-11-30): `N2` (each 切换路线 row plays the host it names and is marked) and `V29` (no plain-HTTP stream URL besides the ripper's `127.0.0.1`).
* **`V24`, left for upstream**: 粉丝团 over a live room fails before its WebView, in upstream's own code. `WebviewPage` casts its route to `GetPageRoute`, and the live room pushes it in a `PublishRoute`. Upstream's `main` has no fix yet (still `217fb54f5` on 2026-12-04). Once it has one, whether the WebView shows over the live room can be checked on `<physical-tv>`. On phones `M20.5` already covers the see-through surface beside a WebView.
* **`V5`, in code only**: each live end now spends one reconnect, which the test `a live end reported twice still gets five reconnects (V5, M19.13)` covers. No room ended while watched on the TV. A room that goes offline while it plays would show it: with the `TvExoPlayer` log on, one `retry n/5 after ended` line for each reconnect, up to `retry 5/5`, before `已重试 5 次`.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.

### [2026-12-04] After M19: Both Upstreams Synced
* **Status**: ✅ Done. The user asked for both upstreams to be synced once M19 was done, so the next milestone starts from current versions.
* **PiliPlus**: `bggRGjQaUbCoE/PiliPlus`'s `main` is still `217fb54f5` (Release 2.2.1, 2026-11-14), already in the fork's `main` since PR 44. Nothing to merge. Its `dev` branch (`15eed2d`, 2026-11-02) is older work that never reached its `main`. lemonteaau's `main` has one commit more than on 2026-11-29 (`769e1d6`, its own release notes); like the other three, it stays out unless the user picks it (`M19.2`).
* **The thread ripper**: MrTangLuyao/Bilibili-thread-ripper went from 2026.11.15.1 to 2026.12.1.1 (`8e7e7e6`, 2026-12-01).
  * The download core the Dart proxy follows didn't change: `cdn-resolver.js` and `idm-downloader.js` are the same, and the fixtures generated again from `8e7e7e6` are byte-for-byte the same.
  * `range-core.js` gained `createRangeCache`, which keeps up to 256 MB of delivered bytes per video for the compatibility mode, because Bilibili's web player empties its whole buffer on a seek it hasn't buffered. Not ported: upstream's full takeover doesn't use it either, mpv or ExoPlayer keeps the buffer here, and the TV app is 32-bit, so 256 MB more in the proxy would need a memory check on `<physical-tv>` first.
  * The live module had two fixes, now in `TvLiveAccel.kt`: a finished recording (`#EXT-X-ENDLIST` or `#EXT-X-PLAYLIST-TYPE:VOD`) is left to Media3, and the next segment isn't guessed when the last one's URL has a query, since a signed segment can carry its own signature for each number. Segment numbers were already read from the path, which upstream fixed in the same release.
  * The rest is for the web page only: NC/P2P turned off in the compatibility mode, the Safari Userscripts injection, and replay acceleration on the clip pages (`web-cut`).
* **How it was checked**: `TvLiveAccelTest` on the JVM (kotlinc 2.4.0 and JUnit 4.13.2, without the Android SDK): 21 tests pass, and the 4 new ones fail without the port. CI's **TV analyze and tests** runs the Kotlin tests against Media3 and the Dart checks. No Dart changed.
* **Files Changed**: `TvLiveAccel.kt`, `TvLiveAccelTest.kt`; `docs/thread-ripper.md`, `docs/tv/PROGRESS.md`.

### [2026-12-04] Milestone M19 (Task `M19.14`): The Device Checks, and a Name Left From the Last Player — Done
* **Status**: ✅ Done, and with it M19. `V22` and `V16` pass on `<physical-tv>`. The check found one more stale decoder name, fixed here.
* **Asked** (2026-12-04): the user asked for the checks at 1080p first, then above it ("Yes, do the 1080p tests first, then higher res.").
* **Method**: the dev build of PR 71 (M19.14's code and the decoder logs), then this fix's dev build, both with the player log on. 无痕模式 on. The runs above 1080p ran under `tool/tv_m17/run.sh`'s guard (822 s): it never fired, every decoder start was `hwRender:1, gdec:0`, the 4K layer was `DEVICE`, and the media service answered in 0.14 s at the end.
* **A kept decoder** (`V22`):
  * 1080P, `BV1fiHN6zEfx` (AVC, 192K): 重载视频 opened a fresh link with no decoder start or release (`video disabled … inits=1 releases=0`). 播放信息 still named `c2.mtk.avc.decoder` and `c2.android.aac.decoder`, and 音量均衡 read 关闭, not greyed.
  * 下集 from `BV1beNcz2ECq` p1 to p2, both 1080P 60帧 AVC, kept the decoder the same way.
  * 4K 杜比视界, `BV1NGZtBwELa` (picked in 画质): after 重载视频 the bridge kept `c2.mtk.dvhe.st.decoder`, and 播放信息 read 杜比视界 Profile 8, not HDR10 or HLG.
* **A name left from the last player** (found by this check): on `BV1NGZtBwELa`, whose 杜比全景声 passes through, 播放信息's 音频解码 read `c2.android.aac.decoder`, the previous video's, and 音量均衡 read 关闭 instead of 直通不调整. Leaving a video releases its player, and the bridge takes its listener off before Media3 releases the decoders, so their released events never cleared the names. The next player kept them until it started a decoder of that kind, and a passed-through track never does. `release()` now clears both names. With the fix on the TV, the same steps read 直通电视音频输出（不解码） and 音量均衡 直通，不调整, and 重载视频 still kept the running decoder.
* **仍要尝试 through a reopen** (`V16`), on `BV1beNcz2ECq` p2's HDR 真彩 (HEVC 5.2, 3840×2160 at 120, refused against the decoder's 5.1):
  * The try opened with `tryAnyway=true`, and the decoder failed 3.4 s in: "仍要尝试失败：解码器出错（ERROR_CODE_DECODING_FAILED），已停止播放".
  * An 音质 change (杜比全景声 to 192K) from the failure screen reopened it as a try (`tryAnyway=true`). It opened at the video's last second and ended after one frame.
  * A related video, then Back to the page, reopened it as a try again, and it failed in the decoder as the first time.
  * Each failure released the decoder cleanly. Before `V16`'s fix (2026-11-29), these reopens were refused with "无法播放".
* **Not shown on this TV**: no Dolby Vision decoder here declares `8K30` (`N11`); in 解码能力 each one tops out at UHD60 (Profile 9 at FHD60), in words. The TV passes E-AC-3 through, so the AAC fallback (`V10`) has no output to show on. Their tests stand.
* **Left as found**: 默认画质 1080P 60帧 and 默认音质 Hi-Res无损, both put back after the 画质 and 音质 picks; 音量均衡 关闭; the sampler pushed by the guard was removed. The fix's dev build is on the TV, which was put to sleep.
* **How it was checked**: analyze finds no issues and 512 TV tests pass, with all 39 patches applied (then reverted). The V22 test now also reads `release()` for both names. The Kotlin tests pass on the JVM (66).
* **Files Changed**: `TvExoPlayer.kt`, `test/tv_exo_player_test.dart`; `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/REVIEW.md` (`R39` resolved).

## Detailed Task Log (Phase 6: Phones and Tablets)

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
* **Found** (details and tables in [`M20_PHONE_STUDY.md`](./M20_PHONE_STUDY.md)):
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

### [2026-12-09] Task `M23.1`: A Dead Link Answered at Once — In Code

* **Status**: 🔄 In code with tests, on `claude/project-thread-cudlpi`. The user started M23 on 2026-12-09 ("Start M23"). No device was used yet; the check on `<physical-tv>` and a phone is next.
* **Files Changed**: `lib/services/thread_ripper/range_proxy.dart`, `lib/services/thread_ripper/cdn_resolver.dart` (`usable()`, `RipperBanList.allowsNode`), `test/thread_ripper_test.dart`, `docs/thread-ripper.md`, `docs/tv/REVIEW.md` (`R40`), `docs/tv/PLAN.md` (M23's row and status, `M23.1`), `docs/tv/PROGRESS.md` (`M23.1`'s row and this entry).
* **The verdict**: an attempt that gets 403, 404 or 410 is a refusal, not a failure. The proxy declares a track's link dead when, within one piece's download:
  1. every usable candidate has refused it. Usable means on a node the ban list hasn't marked broken (a node with two empty answers that weren't refusals, such as the hosts that don't resolve on the user's network, or one that refuses addresses other nodes serve, such as the Akamai mirror there). If every node is marked, all candidates count. Or
  2. the link's `deadline` (the latest in its URLs' queries) has passed by the device's clock, and a whole race was refused: every copy of the piece that was tried at once. This is the plan's "the first round is refused". A single refusal isn't enough even past the deadline, so a host that always refuses this network, tried first, doesn't end a link another host still serves.
* **What the player sees**: before the headers, a 403 at once. After them, the connection is cut, as for any failure there. The track remembers the verdict, so the player's next request (Media3's retry, mpv's reconnect, a seek) gets the 403 at once, without asking the CDNs again. A fresh link is a new registration, and the controller makes a new proxy for it. Attempts still waiting for a connection end without a request, and a race that reaches the verdict cancels its other copies.
* **What stays as it was**: a refusal from some hosts while another serves; network errors, a reset connection, timeouts and bad answers (a 200, a wrong range, a short body), with their three rounds of retries and the 502 at the end.
* **ExoPlayer**: no change. The bridge passes the 403's status (`InvalidResponseCodeException`), and `TvExoPlayer._onError` takes a 403 to a fresh link at once (`R30`); the loopback host isn't recorded in `TvExoHosts`. Media3 retries a load that failed, a 403 too, and reports the error only when the player needs the data (the device check below found it does so when the buffer runs out).
* **mpv** (read, not changed): upstream's `stream.error` handler reopens the same media 3 s after an open fails (`Failed to open http://127.0.0.1:…`), at most every 10 s, with the toast 视频链接打开失败，重试中, but only while it's buffering with `buffered` at 0 s, the start of a video. The reopen uses the same proxy and gets the 403 again. A link that dies mid-video gets no automatic retry; 重载视频 (`queryVideoUrl(fromReset: true)`) fetches a fresh link. That was so before too, with a 502 after about 25 s. Making upstream's handler fetch a fresh link on the proxy's 403 is the user's call.
* **Verification**: seven new tests in `thread_ripper_test.dart` (the group "a dead link is answered at once (M23.1)"), against the local fake CDN: five hosts that all refuse get a 403 within 1.5 s, and the next GET, seek and HEAD get it with no CDN request; two refusing hosts and one serving play the whole file past the deadline; past the deadline, three refusals end it within a second, with the fourth host (one that never answers) not tried; before the deadline, that fourth host is still tried; a refusal beside a host that times out is still waiting after 2 s; a refusal beside a reset connection retries and ends in a 502; a link refused after its first 64 KiB is cut within a second, and the player's retry gets a 403 with no CDN request; and the deadline parser. Four of them fail on `main` (502s, and a cut after 1.5 s). The TV analyze (two infos in `update.dart`, as before) and the TV test lists (548 tests) pass.
* **Next**: the device check: a dead link through the ripper on `<physical-tv>` at 1080p, and on a phone under ExoPlayer and mpv. Then `R40` is closed and `M23.2` starts.

### [2026-12-09] Task `M23.1`: The Device Check on `<physical-tv>` — Done

* **Status**: ✅ Done, on `claude/project-thread-cudlpi` ([PR 83](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/83)). `<physical-tv>`, through a session on the user's computer. `<phone>` wasn't connected, so its runs go with `M23.2`'s phone session.
* **Files Changed**: `docs/tv/PLAN.md` (M23's row and status, `M23.1`), `docs/tv/PROGRESS.md` (`M23.1`'s row, a correction in the entry above, and this entry), `docs/tv/REVIEW.md` (`R40` resolved), `docs/thread-ripper.md`.
* **How it ran**: `-Pdev` release builds of the branch for the 32-bit TV, with an uncommitted hook: 40 s after the process's first proxy session started, its requests carried an edited signature (`upsig`), so the real CDNs refused them as a dead link. One build left the link's `deadline` as it was (the every-host rule); the other also read it as passed (the deadline rule). A 21-minute ordinary video at 1080p AVC, from 0:00, with 线程撕裂者 on, CDN 备用URL, 缓冲大小 100 MB and 缓冲时长 180 s as the user had them, and 无痕模式 on for each run. Afterwards the clean build of the branch went back on the TV, and the TV went to sleep. The media service answered in 0.15 s before and 0.28 s after.
* **The every-host rule**: the verdict came 11.2 s after the link died (`allRefused`, 7 hosts refused, 6 usable). Two hosts on the user's network time out rather than refuse, so they count only once the ban list marks them broken, after two failures each. From the verdict on, every request got its 403 at once (32 of them), with no 502 or timeout. The audio track got its own verdict at 25.1 s.
* **The deadline rule**: the verdict came 0.57 s after the link died (one race, two hosts refused). Media3 saw the cut response at 0.9 s and its first 403 at 0.93 s. This is the case of a link that expires while it plays.
* **What the player did**: Media3 kept playing from its buffer and retried the 403 at 1, 2, 3, 4 and then 5 s intervals. It raised the error only when the buffer ran out: 170 s after the link died in the first run and 71 s in the second, whose open had rebuffered twice before the kill. `TvExoPlayer` fetched a fresh link 2 ms after the error, the new proxy session started 0.5–0.6 s later, and the first frame came 6.2 and 6.6 s later. The picture stood still 6.3 and 6.8 s at the same position, with no failure screen; a screenshot 20 s after the link died showed normal playback. `R40`'s stand-still was about 2 min 10 s.
* **Correction**: the entry above expected the fresh link about 3 s after the verdict. Media3 doesn't give up after three retries while it still has data: it reports the error when it needs the data, so the fresh link comes at the buffer's end, up to 缓冲时长 after the link died.
* **The remaining 6–7 s**: mostly the reopen in mid-video through a new proxy session: 5.6–6.0 s to the first frame, against 1.1–1.4 s for the first open at 0:00. `M19.4`'s Play after a long pause took about the same (6.8 s). Fetching the fresh link at the first 403 instead would move the stop earlier, not shorten it; only a reopen that doesn't stop the picture would. For the user to place, with `M18.3`'s start-up work or `M21`'s stable player.
* **Verification**: the logs, frame samples and screenshots are in the user's clone, outside the repository. PR 83's CI.
* **Next**: `M23.2`, the Impeller spike, with `M23.1`'s ExoPlayer and mpv runs on `<phone>` in its phone session.

### [2026-12-09] Task `M23.2`: The App Under Impeller on `<physical-tv>`

* **Status**: 🔄 The TV half is done; `<phone>`'s half waits for the phone to be connected, then the gate is the user's. `<physical-tv>`, through a session on the user's computer, right after `M23.1`'s check.
* **Files Changed**: `CLAUDE.md` (`S17`'s rule in the toolchain section), `tool/tv_m13/logging.patch` (applies again), `docs/tv/PLAN.md` (M23's row and status, `M23.2`), `docs/tv/PROGRESS.md` (`M23.2`'s row and this entry).
* **How it ran**: two `-Pdev` release builds of `ba68e81` (`main`'s code since PR 83) for the 32-bit TV, differing only in `EnableImpeller`, both with `tool/tv_m13/logging.patch` for the step times. The same steps under each: launch; Home D-pad steps for 60 s; the comments' D-pad steps for 60 s with the video playing in the page; a guarded 100 s 1080p video with heavy danmaku (`BV1NGZtBwELa`, AVC 30 fps) from the same spot, twice; a guarded 100 s live room (720p AVC under 无痕模式). 无痕模式 was on for each session and is off again, as found. No setting changed. The media service answered in 0.14–0.30 s at every check, and the clean build of `M23.1` went back on the TV afterwards.
* **Backend**: Impeller on Vulkan. The Skia build logs Flutter's notice that the Impeller opt-out is deprecated.
* **Faults**: none under either build: no crash, ANR or Vulkan error. Only under Impeller, `mali_gralloc` logs "unsupported format 0x38 / 0x3b" and "Invalid base format" at each surface change (launch, each player open and close), 14 pairs in 11 minutes, with nothing visible.
* **The numbers** (Impeller against Skia; one pass each):

  | Check | Impeller | Skia |
  | :--- | :--- | :--- |
  | Home D-pad step, total p50 / p99 / worst | 30.6 / 42.7 / 53.3 ms | 38.3 / 57.7 / 61.5 ms |
  | Home, the app's work p50; frames over 16 ms; raster p50 | 10.7 ms; 11 %; 6.3 ms | 21.2 ms; 50.5 %; 14.4 ms |
  | The comments' D-pad step, p50 / p99 / worst | 68.2 / 101.4 / 103.9 ms | 67.4 / 132.4 / 187.2 ms |
  | The comments, work p50; frames over 16 ms | 20.9 ms; 7.4 % | 22.9 ms; 10.0 % |
  | Heavy danmaku: Flutter frames over 16 ms (two runs) | 26 %, 19 % | 44 %, 38 % |
  | Heavy danmaku: raster p50; total p99 | 5.5 ms; 52–62 ms | 9.2 ms; 70–91 ms |
  | The Flutter layer's frame rate during the video | 42, 48 fps | 50, 47 fps |
  | The video layer | 29.7–29.8 fps, worst gap 67 ms | the same |
  | GPU memory during the video (`dumpsys gpu --gpumem`): the app; the whole TV | 106 MB; 211 MB | 406 MB; 529 MB |
  | Total PSS during the video | 219–264 MB | 604–626 MB |
  | First frame: video; live room | 7.2, 5.5 s; 1.8 s | 4.2, 5.7 s; 1.3 s |

  The first frames differ between runs of the same video under one build as much as between builds, so they say nothing about the renderer. `meminfo`'s Graphics row reads 1.5 MB under Impeller because the tracker misses Vulkan; the GPU memory row is the comparison.
* **What looked the same**: the decoder started with `hwRender:1, gdec:0` every time, the guard stayed quiet, and `Detile` showed only start bursts (52–67 lines) under both. In screenshots the picture shows under the see-through surface (`C28`); danmaku and the HUD draw over the video; the focus ring shows on Home, in the comments and on the HUD; Back to the video page and then to Home leaves no black rectangle. The live room's picture shows in its window under both.
* **Limits**: one pass each. Screenshots compose the layers in software, so the panel itself hasn't been looked at under Impeller; the user can, with the build. No danmaku arrived in the live room under either build, so live danmaku isn't covered.
* **`tool/tv_m13/logging.patch`** no longer applied: a context line moved when `_escapeHandlerOwner` was added to `tv_navigation.dart`. It is regenerated with the same changes; `git apply --check` passes on `main`, and the patched files analyze clean.
* **`CLAUDE.md`**: the toolchain section has `S17`'s rule, as the plan asks.
* **Next**: `<phone>`'s half (HDR 真彩 and 杜比视界 in their real mode under the see-through surface, the cover until the first frame, pinch zoom, a video on mpv) with `M23.1`'s ExoPlayer and mpv runs there, then the user's gate.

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

### [2026-12-09] Tasks `M23.1` and `M23.2`: The Runs on `<phone-2>`

* **Status**: `M23.1`'s phone runs are done; `M23.2`'s checks are done but for HDR 真彩 and 杜比视界, and its gate is the user's. `<phone-2>`, through a session on the user's computer. The user plugged it in for `<phone>` (杜比视界 isn't needed for now, the user, 2026-12-09), and set the two log tags by hand, since the computer's session may not.
* **Files Changed**: `docs/tv/PLAN.md` (M23's row and status, `M23.1`'s and `M23.2`'s results, a note in `M21.4`), `docs/tv/PROGRESS.md` (the rows and this entry).
* **`M23.1` under ExoPlayer**: the hook build of `M23.1`'s device check (the link's signature edited 40 s into the proxy's first session), `BV1ytCazxEon` at 1080p through 线程撕裂者. The fresh link came 0.002 s after Media3's error, which came when the 100 MB / 180 s buffer ran out; the first frame came 5.0 s later, so about 5.7 s with no new frame, by the log.
* **`M23.1` under mpv** (播放器内核 mpv, its own 4 MB / 16 s buffer): the ripper's verdict came 1.2 s after the link died. mpv played on about 37 s from its buffer; then the proxy cut its video connection, and the request after it got the 403 at once. The picture froze 2–13 s after the cut and never moved again in about 3 minutes, while the position bar and new danmaku went on. 19 screenshots, 5–20 s apart, showed no toast, loading icon or failure screen. The audio connection got its 403 at +140 s, and mpv logged "Error decoding audio." at +273 s. mpv asked for no fresh link (one proxy session only), as the TV's reading of upstream's code said: it reopens only at a video's start, so this waits for 重载视频. A fix is the user's call; it's noted at `M21.4`'s watchdog. 播放器内核 is back on ExoPlayer.
* **`M23.2`, Impeller against Skia**: plain `-Pdev` builds of `1dabbce` differing only in `EnableImpeller`, the same steps under each, at the phone's 120 Hz. M13's step probe wasn't used: it lives in `TvNavigation`, which only the TV mounts.
  * Backend: Impeller on Vulkan (its log line, and `dumpsys gpu`'s Vulkan swapchain count going from 0 to 1). Skia logs the opt-out's deprecation notice.
  * Faults: neither build crashed; each kept one process throughout. The phone hides every log tag but the two set by hand, and its drop box is empty, so driver, Vulkan and ANR lines can't be seen; the two visible tags had no error line.
  * Heavy danmaku (`BV1NGZtBwELa`, 1080p AVC), 60 s of Flutter's surface: on ExoPlayer 120 fps under both, 4 missed vsyncs under Impeller and 5 under Skia, the video layer at 29.9 fps under both; on mpv, which Flutter draws itself, 120 fps under both, 28 missed vsyncs under Impeller and 95 under Skia, most of Skia's in one 1.1 s stretch. One run each, so neither is smoother.
  * Picture: on ExoPlayer the video fills its window with danmaku over it, on mpv the same, under both.
  * The cover: a second video opened from the first shows black with 加载中 until its first frame (712 ms under Impeller, 348 ms under Skia), and Back to the first (a reopen in mid-video) the same until its frame (4.6 s and 3.8 s). No frame of the other video under either. The differences are the proxy's loading, not the renderer.
  * Pinch zoom: the same injected pinch zooms to about 2× and back to 0.75×, centred over black, at the same frames under both, as in M20's recording. No bright band or misplaced frame.
  * GPU memory, one sample each: 217 MB under Impeller against 167 MB under Skia on ExoPlayer, 311 against 322 MB on mpv; total memory 463 against 363 MB and 548 against 511 MB. One sample with different histories is no finding; unlike the TV, Impeller saved no GPU memory here.
  * One 5-second rebuffer early in an open under each build; the log doesn't tie it to the renderer.
  * Not checked: HDR 真彩 (signed out, 免登录1080P stops at 1080P) and 杜比视界 (no Dolby Vision display or decoder). Both need `<phone>` signed in.
* **State left**: `<phone-2>` has the clean Skia build, 播放器内核 ExoPlayer and its other settings as found, signed out. The two log tags are still set until the user clears them or the phone restarts.
* **The gate** (the user, 2026-12-09, from three options: stay on Skia, move now, or move later): move later, after HDR 真彩 and 杜比视界 are checked under Impeller on `<phone>`; then the choice comes back to the user. The app stays on Skia until then.
* **Next**: HDR 真彩 and 杜比视界 under Impeller on `<phone>`, signed in, when the user plugs it in; and whether mpv's frozen picture on a dead link gets a fix.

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

### [2026-12-09] Task `M23.2`: HDR 真彩 and 杜比视界 Under Impeller on `<phone>`

* **Status**: 🔄 Each check now has an answer on both devices, and the gate's choice is back with the user. `<phone>`, signed in, through a session on the user's computer. No code changed.
* **Files Changed**: `docs/tv/PLAN.md` (M23's status, `M23.2`'s result), `docs/tv/PROGRESS.md` (the row and this entry).
* **Method**: two `-Pdev` arm64 builds of `main` at `b8fc7ee`, differing only in `EnableImpeller` (false is `main` as it is), each installed over the signed-in dev app. 无痕模式 was turned on after each install and read back before every video. Danmaku on. The phone's brightness was very low throughout (SDR white about 2–3 nits). Screenshots can't show HDR, so the checks read the decoder logs, `dumpsys SurfaceFlinger` (each layer's dataspace and composition), the HDR/SDR ratio and the display's Dolby Vision state.
* **Results** (Skia | Impeller):

  | Check | Skia | Impeller |
  | :--- | :--- | :--- |
  | Backend | OpenGL ES, with Flutter's notice that the Impeller opt-out is deprecated | Vulkan |
  | HDR 真彩, `BV1uV4y1d7K2` | `c2.qti.hevc.decoder`, 3840×2160 HDR10; 播放信息 HEVC Main 10 5.1, 实测 59.9, HDR10 (PQ); the layer `BT2020_ITU_PQ` composed by the hardware; HDR/SDR ratio 8.0, high brightness mode and the display's HDR colour mode on; the UI sRGB, dimmed to 1/8 beside the video | the same |
  | 杜比视界 Profile 5, `BV1kX4y197P4` p1 | `dvhe.05.07` 3996×2160 on `c2.qti.dv.decoder`, E-AC-3; 播放信息 杜比视界 Profile 5; the layer `BT2020_PQ`, ratio 8.0; the display in its Dolby Vision mode | the same |
  | 杜比视界 Profile 8, `BV1NGZtBwELa` | `dvhe.08.07` on `c2.qti.dv.decoder`, E-AC-3 JOC; the layer `BT2020_ITU_HLG` (the HLG base, as on M20); the Dolby Vision mode on | the same |
  | The cover | black with the loading icon until the first frame, no white frame | the same |
  | Home and back | no white; the picture back in 0.8 s, at the next keyframe | the same, 1.3 s |
  | Pinch zoom, fullscreen | no white band or flash; the layer placed right and composed by the hardware | the same |
  | mpv, HDR 真彩 | `c2.qti.hevc.decoder`, drawn into Flutter's sRGB surface, tone-mapped to SDR, 60 fps | the same |
  | 60 s of Profile 8 with heavy danmaku (SurfaceFlinger's timing of Flutter's surface) | 119.8 fps on the 120 Hz panel, p99 8.3 ms, max 25 ms; video 30.0 fps; graphics memory 93 MB | 119.7 fps, p99 8.3 ms, max 16.7 ms; video 30.0 fps; 93 MB |

* **Not checked by eye**: banding, a washed-out picture, how bright the UI looks beside HDR, and how Profile 5 looks. What is shown is that the layers' dataspaces, the HDR/SDR ratio, the brightness mode and the Dolby Vision state are the same under both builds, and Flutter's surface stays sRGB at the same dimming.
* **Seen, not the renderer's**:
  * Under Impeller, Flutter's surface buffer is 3200×1440 in landscape (1440×3200 under Skia), with the same placement and composition. Nothing visible came of it.
  * In both builds, after a pinch zoom, leaving fullscreen keeps the zoom in the small player, shifted right; 还原屏幕 fixes it. Not looked into.
  * The M13 frame probe starts only from the TV's navigation, so it logs nothing on a phone; SurfaceFlinger's timing stood in.
* **The run's slips on the phone, told to the user**: a swipe meant for 更多设置, which hadn't opened, hit the player's volume gesture three times and raised media volume to 122–142 of 150. The script now checks the menu is open before it swipes. Media volume was left at 0, since its level before the run wasn't logged. One tap hit a danmaku's 复制, and one opened the 分享给 sheet, which was closed with nothing sent.
* **Left as found**: the Skia build of `b8fc7ee` installed; 播放器内核 back to ExoPlayer; 默认画质 8K 超高清; 无痕模式 off at the next start, as found.
* **Next**: the gate, the user's: stay on Skia, move to Impeller now, or move after a 4K 杜比视界 run on `<physical-tv>` under Impeller (proposed), since the TV has run Impeller only at 1080p.

### [2026-12-09] Task `M23.2`: 4K 杜比视界 on `<physical-tv>` Under Impeller, and the Move — Done

* **Status**: ✅ Done, on `claude/project-thread-cudlpi`. The user chose "move after a 4K check on the TV" at the gate, and typed the go-ahead for the Impeller runs. `<physical-tv>`, signed in with 无痕模式 on, through a session on the user's computer. `EnableImpeller` is `true` from this commit on.
* **Files Changed**: `android/app/src/main/AndroidManifest.xml` (`EnableImpeller` `true`), `CLAUDE.md` (the toolchain section), `docs/tv/PLAN.md` (M23's row and status, `M23.2`'s marker and result, `S17`'s gate, M18's "not proposed"), `docs/tv/PROGRESS.md` (the row and this entry).
* **Method**: two `-Pdev` builds of `main` at `34dd7a2` for `android-arm`, differing only in `EnableImpeller`, with the M13 frame probe. `BV1NGZtBwELa` (杜比视界 Profile 8, 4K, heavy danmaku) from 0:00, about 2 minutes per run, through `tool/tv_m17/run.sh`'s guard, with the media service checked before and after and `hwRender:1, gdec:0` at each start. Skia once, then Impeller twice. 默认画质 set to 杜比视界 for the runs and back to 1080P 60帧 after.
* **Results**:

  | | Skia | Impeller 1 | Impeller 2 |
  | :--- | :--- | :--- | :--- |
  | Video plane | the Dolby Vision layer, composed by the hardware, in every sample | the same | the same |
  | Guard; media service before / after | quiet; 0.14 / 0.14 s | quiet; 0.14 / 0.14 s | quiet; 0.13 / 0.16 s |
  | Flutter fps, first 60 s | 23.9 | 28.6 | 27.6 |
  | UI p50 / p90 | 26.0 / 58.8 ms | 19.3 / 55.7 ms | 19.7 / 49.6 ms |
  | Frames over 16 ms | 75.9 % | 53.3 % | 54.0 % |
  | Raster p50 | 8.8 ms | 5.4 ms | 5.7 ms |
  | CPU main / raster (% of one core) | 56.7 / 13.9 | 55.3 / 9.7 | 56.6 / 9.6 |
  | App GPU memory (whole TV) | 258 (365) MB | 102 (232) MB | 102 (222) MB |
  | App total memory | 462 MB | 233 MB | 238 MB |
  | Video frames dropped by the player | 0 of 3,357 | 0 of 3,031 | 0 of 3,048 |
  | Frames missing on the video plane, outside rebuffers | 4 | 4 | 4 |
  | Rebuffers | 5, 13.6 s | 3, 8.0 s | 3, 7.1 s |
  | First frame | 1.8 s | 1.4 s | 1.4 s |
  | CPU temperature before / during / after | 49 / 56 / 50 °C | 50 / 57 / 52 °C | 51 / 59 / 52 °C |

  The rebuffers came in the video's first 10 s in every run, from the network, not the renderer.
* **The HUD over the 4K picture under Impeller**: Down showed it with the focus ring on the time bar, and Down, Right and Right moved the ring to 下个视频, 画质 and 倍速, with danmaku drawn over the video. Back left the player and Back again reached Home with no black rectangle, in all three runs.
* **New log lines under Impeller**: the known `mali_gralloc` format warning at each surface change. Once in each Impeller run, near the start, the TV's display service logged one display commit refused as "Device or resource busy" during the Dolby Vision output change, and retried it. It never appeared in the Skia run or in `M18.5`'s four 4K runs, all on Skia. Nothing showed in the player's counters or the guard; whether the panel flickers then hasn't been looked at. Once, in run 2 only, the decoder logged one `isBufferBound, failed` at the first frame.
* **Limits**: one Skia run against two Impeller runs, and screenshots only, so no one has looked at the panel or the Dolby Vision badge under Impeller. Flutter drew fewer frames than in `M18.5`'s 4K runs the same morning under both renderers, so these runs compare only with each other.
* **The move**: every check has an answer on the TV and both phones, nothing broke, HDR 真彩 and 杜比视界 are unchanged on `<phone>`, and the TV is faster at about half the memory up to 4K. So `EnableImpeller` is `true`. Upstream ships it `false`, and `CLAUDE.md` says to keep `true` through upstream merges. The user gets it with their next release.
* **Left as found**: 默认画质 1080P 60帧 (read back with 蜂窝 1080P 高清, Hi-Res无损, 192K and 直播 原画), the dev build that was on the TV reinstalled, 无痕模式 off at the next start, and the TV asleep.
* **Next**: M23 is done. For the user, when they next watch 杜比视界 on the TV: whether the picture flickers as it starts. M21 waits on `M21.2`, the user's.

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

### [2026-12-17] Task `M25.5`: The Workflows Made Manual — Added

* **Status**: ⏳ Planned. Docs only: no workflow changed, no app code changed, no device was used.
* **Files Changed**: `docs/tv/PLAN.md` (the Roadmap's M25 row; the Not Scheduled row "Upstream syncs as pull requests, with a hook audit"; M25's tasks, **Done when** and **Size**), `docs/tv/PROGRESS.md` (the status row and this entry).
* **Why**: the user decided on 2026-12-17 that the cleanup of the sync, release and retired-variant workflows becomes a task in M25, and they expect these actions to stay manual. It goes last in M25, after `M25.4`; the order inside M25 stays the user's. The task:
  * deletes `tv-variant-build.yml`, since the 4K variant is retired;
  * deletes `tv-sync-build.yml` and writes the manual sync down (recommended), or keeps it as a manual-only helper that opens a pull request instead of pushing `main` (`S26`); the user picks at the task's start;
  * makes `tv-release.yml` tag only after its checks pass and remove the tag when they fail (`M19.15`'s finding);
  * leaves every workflow running only by hand, and working with the ruleset on `main` that requires a pull request and the **TV analyze and tests** check, which the user is adding (2026-12-17);
  * updates `AGENTS.md`'s rule 2 and its line on upstream's workflows, the plan's Execution Rule 5, and the READMEs where they describe the workflows.
* **Next**: M25 runs after M18, in the plan's order; `M25.5` runs after `M25.4`.
