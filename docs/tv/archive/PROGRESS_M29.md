# Progress archive: Milestone M29

Created on 2026-12-28 when `M29` (`M29.1`) was promoted from "Not Scheduled" in [`PLAN.md`](../PLAN.md). On 2026-12-29 `M30.8` archived these rows and entries with the [milestone plan](./PLAN_M29.md).

## Task Status Matrix

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M29: TV D-pad Focus & Remote Polish** | — | `M29.1` | TV D-pad Focus & Held Media-Key Polish | ✅ Done 2026-12-28 (verified on `<physical-tv>`, PR #232) | `lib/tv/tv_focus_scorer.dart`, `lib/tv/tv_navigation.dart`, `test/tv_*.dart`, `<physical-tv>` |

## Milestone log

### [2026-12-28] Milestone M29 (Task `M29.1`): TV D-pad Focus & Held Media-Key Polish — In progress
* **Status**: 🔄 In progress, on `claude/tv-m29-1-focus-remote-polish`. Code and widget tests built; no device was used yet (awaiting `<physical-tv>` check).
* **Files Changed**: `lib/tv/tv_navigation.dart`, `lib/tv/tv_focus_scorer.dart`, `test/tv_navigation_test.dart`, `test/tv_paths_test.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, and this file. No upstream files were modified.
* **What changed and why**:
  1. **`简介` expand on `UgcIntroPanel` (`M27.2`)**: added `_handleNestedGestureSelect` (early key handler) and `_TvHeldAncestorTap` in `lib/tv/tv_navigation.dart`. Because the patched `GestureDetector` consumes Select on the title (`onLongPress != null, onTap == null`) before `body` (`GestureDetector(onTap: expand.toggle)`) sees it, short Select now calls the nearest ancestor `GestureDetector.onTap` within the same scroll/route boundary while keeping focus on the title (so Down reaches `bvid`/`aid`/tags), and holding Select still fires the title's `onLongPress` once.
  2. **`AI总结` icon reachability (`M27.12`)**: in `lib/tv/tv_focus_scorer.dart`, restricted micro-action and embedded-secondary ownership checks to `_isPrimaryContainer` nodes so a plain `GestureDetector` (`body`) never drops `AI总结` as `'sec'`, and added `_enclosingBodyGesture`/`_isSameBodyMicroAction` (with `skipOwn: true` and a tiny left-to-right tie-break) so Down from either a short 1-line or long 2-line video title scores `AI总结` by vertical gap alone instead of losing to `actions`/`SeasonPanel` below it.
  3. **Comment card buttons before `发表评论` on narrower centered lists (`M27.12`)**: in `lib/tv/tv_focus_scorer.dart`, added `_listMatchesReply` to match both overlapping (`video` page) and beside-list (`动态`, `专栏`, `音乐`, `比赛详情`, `查看评论`) layouts; deferred `发表评论` while scoring Right from a comment card until `own` is known so Right enters `回复`/`点踩`/`点赞` first and only reaches `发表评论` past the last button; updated `_commentUnder` so Left from `发表评论` returns to the remembered or vertically level comment in the nearest vertical list covering or sitting immediately left of the button.
  4. **Held media-key repeats over `⋮` menu or dialogs (`M27.3`)**: added `_swallowMediaKeyRepeat` (early key handler in `lib/tv/tv_navigation.dart`) so `KeyRepeatEvent` for `mediaPlayPause`, `mediaPlay`, `mediaPause`, `mediaTrackNext`, and `mediaTrackPrevious` is always consumed while `TvNavigation` is mounted on TV—covering `showDialog`, `showMenu`, and `SmartDialog` overlays (which sit outside `TvNavigation`'s `Focus` subtree in `lib/main.dart`)—while initial `KeyDownEvent` and `KeyUpEvent` continue normally.
* **Verification**:
  * `./tool/tv_patch.sh status`: 39/39 applied.
  * `./tool/agents_sync.sh --check`: exit 0.
  * `flutter analyze --no-pub --no-fatal-infos lib test`: 0 errors, 0 warnings, 69 infos (including 3 `cascade_invocations` infos in new test code).
  * Full CI Dart test suite: 895/895 passed.
  * No `android/` or `pubspec.yaml` changes, so Kotlin tests were not run.
* **Next**: `<physical-tv>` check for all four items (`简介` expand/collapse + long-press copy + Down to tags; `AI总结` focus/select with `启用AI总结` on; `动态`/`查看评论` Right into comment buttons before `发表评论` and Left back; held media keys over `⋮`/dialog if remote has media keys).

### [2026-12-28] Milestone M29 (Task `M29.1`): `<physical-tv>` Follow-up Fix for `动态详情` — In progress
* **Status**: 🔄 In progress, on `claude/tv-m29-1-focus-remote-polish` (PR #232). `<physical-tv>` check of `13becc9b1` passed items 1, 2, 4 and video comments, and failed item 3 on `动态详情`.
* **Files Changed**: `lib/tv/tv_focus_scorer.dart`, `test/tv_paths_test.dart`, and this file.
* **What happened and what changed**: on `动态详情`'s narrow comment list (`[564..900]` logical / `[1128..1800]` physical), top-right `页面比例调节` (`[896,4][944,52]`) sits right of `listRect`, so it set `winner != null` and bypassed the `winner == null` fallback to `own` (and could also beat the `评论` FAB past the last `own` button). Updated `lib/tv/tv_focus_scorer.dart` so:
  1. Moving Right from a card with embedded buttons (`focusedOwner == null && own.isNotEmpty`) enters `own` before leaving the vertical list to any external control (`winner == null || (fV != null && winner.vertical != fV && !_isInsideList(winner.node, fV))`), keeping multi-column grids like `稍后再看` unchanged.
  2. Moving Right past the last embedded button of a comment card (`focusedOwner != null && leavingVerticalList`) prefers the matching `发表评论`/`评论` FAB (`_listMatchesReply`) over an unrelated external control like `页面比例调节`.
  3. Added a `动态详情` regression widget test in `test/tv_paths_test.dart` reproducing the exact geometry (`评论 1 -> 回复 1 -> 点踩 1 -> 点赞 1 -> 发表评论 -> Left -> 点赞 1`, `发表评论 -> Up -> 评论 3`, and `按热度 -> 页面比例调节 -> 评论 0`).
* **Verification**:
  * `./tool/tv_patch.sh status`: 39/39 applied.
  * `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh`: exit 0.
  * `flutter analyze --no-pub --no-fatal-infos lib test`: 0 errors, 0 warnings, 69 infos.
  * Full CI Dart test suite: 895/896 passed before the `test/tv_paths_test.dart` expectation update (`Up` from `发表评论` -> `评论 3`, `Down` from `页面比例调节` -> `评论 0`); `test/tv_paths_test.dart` then passed 39/39 (896/896 across the suite).
* **Next**: `<physical-tv>` re-verify of item 3 on `动态详情`.

### [2026-12-28] Milestone M29 (Task `M29.1`): `<physical-tv>` Verified — Done
* **Status**: ✅ Done, on `claude/tv-m29-1-focus-remote-polish` (PR #232, rebased onto `origin/main` at `7a8968b1d`).
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, and this file (code and tests unchanged from `dcd1cbd39`, rebased as `0a3a8f83f`).
* **`<physical-tv>` runs**:
  * **Run 1 (`13becc9b1`)**: Item 1 (`简介` expand/collapse + Down to `bvid`/description), Item 2 (`AI总结` reachability + Select), Item 3a (video comments `回复 → 点踩 → 点赞 → 发表评论 → Left`), and Item 4 (`playpause 900` over `⋮`: 1 toggle on `repeatCount=0`, 0 repeat bursts) all passed; Item 3b (`动态详情` narrow list `[1128..1800]`) failed (`Right` jumped straight to `页面比例调节`).
  * **Fix (`dcd1cbd39`, rebased `0a3a8f83f`)**: `leavingVerticalList` rule in `lib/tv/tv_focus_scorer.dart` plus the exact geometry regression test in `test/tv_paths_test.dart`.
  * **Run 2 (`dcd1cbd39`)**: `动态详情` Comment 1 (`[1128,272][1800,629]`) and Comment 2 (`[1128,629][1800,885]`): `Right` stepped `回复 → 点踩 → 点赞 → 评论` FAB (`[1776,840][1888,952]`), `Left`×4 reversed cleanly; `最热` (`[1631,197][1788,267]`): `Right` reached `页面比例调节` (`[1792,8][1888,104]`), `Down` reached `赞 189` (`[1652,112][1800,192]`); yellow focus ring confirmed visually; video comments regression passed (`回复 → 点踩 → 点赞 → 发表评论`, `Left`×4 back).
* **Verification** (rebased tree):
  * `./tool/tv_patch.sh status`: 39/39 applied.
  * `./tool/agents_sync.sh --check` and `./tool/privacy_check.sh` (`--worktree`, `--range origin/main`): exit 0.
  * `flutter analyze --no-pub --no-fatal-infos lib test`: 0 errors, 0 warnings, 73 infos (69 prior + 4 from `M20.24` on `main`).
  * Full CI Dart test suite: 900/901 passed (`test/tv_exo_shot_test.dart` HDR screenshot test flaked under parallel load; re-run alone passed 11/11). No `android/` or `pubspec.yaml` changes, so Kotlin tests were skipped.
* **Next**: merge PR #232; Milestone `M29` is complete.
