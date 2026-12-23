# Progress archive: Milestone M19

Archived from [`PROGRESS.md`](../PROGRESS.md) on 2026-12-17 by `M24.2`: the Phase 5 task log's entries for M19, in their original order.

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
  * Found, not fixed: a held Select on a 搜索历史 chip runs its search instead of removing it. The chip's `InkWell` has both a tap and a long press, and on TV the InkWell patch gives Select to the tap when there is one. So with the D-pad alone, 清空 is the only way to remove history (fixed in code by `M27.2`, 2026-12-23). For the user to place, with 发评论's floating button and the 发送弹幕 bar (the earlier 2026-11-30 entry).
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
