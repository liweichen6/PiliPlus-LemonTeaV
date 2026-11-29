# PiliPlus-LemonTeaV: TV Control Layer Architecture & Optimization Specification

## 1. Architectural Overview & Three-Tier Decoupling

Earlier TV porting attempts scattered inline TV modifications across **50+ upstream business files** (converting `GestureDetector` to `InkWell` in 30+ pages, editing `radio_widget.dart`, `slider_dialog.dart`, `storage_pref.dart`, `login/view.dart`, `video/view.dart`, etc.). Every upstream sync risked massive merge conflicts.

**PiliPlus-LemonTeaV** solves this by isolating all Android TV functionality into a **Three-Tier Decoupled TV Control Layer**:

```mermaid
flowchart TD
    subgraph Tier1["Tier 1: Self-Contained TV Module (lib/tv/* & TvBridge.kt) — 0 Upstream Conflicts"]
        T1A["lib/tv/tv_platform.dart<br/>• Leanback & TV UI mode detection via TvBridge<br/>• Hive TV default seeding (fills missing keys at each launch)<br/>• TextField soft-keyboard gate (open only on OK/Enter)"]
        T1B["lib/tv/tv_navigation.dart<br/>• TvFocusTraversalPolicy (half-plane & offscreen PageView culling, then the scorer, see T1F)<br/>• One reconcile loop: layers → validity → recovery → scroll → ring (M13.2)<br/>• MediaQuery inner-wrapper unwrapping & popup/overlay focus layers (see T1E)<br/>• Zero-allocation O(D) stationary cache & ValueListenable focus ring<br/>• TvNavigationObserver (route focus memory + Login QR auto-tab)"]
        T1C["lib/tv/tv_player_hud.dart<br/>• 10-foot OSD overlay & D-pad transport controls<br/>• GetX controller auto-discovery (VideoDetail / PGC / Live)<br/>• Virtual seek accumulator (1x->2x->3x) & Hold-Select 3.0x speed<br/>• PopScope Android back key route interception"]
        T1D["android/app/.../TvBridge.kt<br/>• WeakReference<Activity> memory safety<br/>• Leanback & touch capability queries<br/>• Soft keyboard show/hide via InputMethodManager"]
        T1E["lib/tv/tv_focus_layers.dart (part of tv_navigation.dart)<br/>• _TvFocusLayerStack: detect → save trigger → promote → occlude → restore<br/>• Layer kinds: overlay dialogs outside the Navigator (SmartDialog), showMenu popup routes, inline sheets"]
        T1F["lib/tv/tv_focus_scorer.dart (part of tv_navigation.dart)<br/>• One snapshot and one score per D-pad move, column memory (M13.4)<br/>• The default since M13.5; the old rule chain it replaced was removed in M13.6"]
        T1G["lib/tv/adapters/ (M13.1)<br/>• One adapter per upstream source: sheets, cards, list tiles, popups, player HUD, login QR tab"]
        T1H["lib/tv/tv_exo_*.dart & TvExoPlayer.kt (M17)<br/>• Media3 ExoPlayer behind media_kit's Player: every TV video and live room<br/>• SurfaceView under a see-through Flutter surface (the video plane)<br/>• Fail closed, quality checks, HUD entries, 音量均衡 (see §2.16)"]
    end

    subgraph Tier2["Tier 2: Build-Time SDK & Package Patches (lib/scripts/) — 0 Upstream Repo Diffs"]
        T2A["lib/scripts/tv_gesture_detector.patch<br/>(Flutter SDK GestureDetector: static key handler _handleDirectionalKeyEvent,<br/>auto-wrap onTap with Focus; Select taps on release, or long-presses once when held, in directional mode)"]
        T2B["lib/scripts/tv_radio_group.patch<br/>(Flutter SDK RadioGroup: disable arrow-key loop trapping in directional mode)"]
        T2C["lib/scripts/material/tv_ink_well.patch & lib/scripts/tv_ink_well.patch<br/>(material_ui & SDK InkResponse: synthesize center TapDown/TapUp details<br/>and respect enabled && widget.canRequestFocus in directional mode)"]
        T2D["tool/tv_patch.sh<br/>(Reversible local developer script for macOS/Linux to apply/revert patches)"]
    end

    subgraph Tier3["Tier 3: Thin Upstream Micro-Hooks & App Identity (a few lines each)"]
        T3A["android/app/.../AndroidManifest.xml, build.gradle.kts, MainActivity.kt, string.xml<br/>(applicationId: com.lemontea.piliplus.tv, label: PiliPlus TV, Leanback launcher + TvBridge)"]
        T3B["lib/main.dart (3 lines, and an Escape hook, M19.11)<br/>(TvPlatform.initialize, TvNavigationObserver, TvNavigation wrapper;<br/>upstream's early Escape handler steps aside on TV)"]
        T3C["lib/utils/connectivity_utils.dart (1-line hook)<br/>(TvPlatform.isUnmetered: only mobile with no Wi-Fi or Ethernet is metered on TV)"]
        T3D["lib/pages/video/widgets/player_focus.dart (4 lines)<br/>(Wrap PlayerFocus with TvPlayerHud on TV)"]
        T3E["lib/common/constants.dart & lib/http/api.dart (2 lines)<br/>(Point sourceCodeUrl & latestApp update check to liweichen6/PiliPlus-LemonTeaV)"]
        T3F["ExoPlayer hooks (M17.9–M17.10, M19.10), inert off TV<br/>(pl_player controller & view, video & live room controllers, header_control,<br/>http/video.dart, play & video settings, the danmaku feeder; TvBridge.kt registers the bridge)"]
    end

    Tier1 --> Tier3
    Tier2 --> Tier1
```

---

## 2. Core Optimization & Hardening Mechanisms (F1–F9, M6–M13)

Names used in §2.1–§2.13 are the ones of their time. M13.1 renamed several of them and M13.2 replaced the per-frame callback; §2.15 lists the current names.

### 2.1 F1: Idle Frame Callback Stationary Caching & Direct ValueListenable Connection
* **Problem**: In Flutter, `WidgetsBinding.instance.addPersistentFrameCallback(_syncFocusRectAfterLayout)` runs after every layout phase. During active video playback, danmaku rendering, or UI animations, the persistent callback fired 60–120 times per second. In the unoptimized baseline, `_syncFocusRectAfterLayout` climbed 50–100 `RenderObject` ancestors on every frame via `target.localToGlobal(Offset.zero, ancestor: root)` even when the focused widget was completely stationary.
* **Solution**:
  1. **Multi-Attribute Stationary Caching ($O(D)$ Zero-Allocation Walk)**: Cache `_lastFocusedNode`, `_lastTargetBox`, `_lastTargetSize`, `_lastRootSize`, `_lastParentDataOffset` (computed via `_accumulatedParentOffset(ro, rootRo)` summing `BoxParentData.offset`, `SliverLogicalParentData.layoutOffset`, `RenderFractionalTranslation`, and `RenderViewportBase.offset.pixels` in a single $O(D)$ pass with zero `Matrix4` allocations while rejecting offscreen `RenderOffstage` / `KeepAliveParentDataMixin.keptAlive` / inactive `PageMetrics` slivers), and enclosing `ScrollPosition.pixels`. If all attributes match the previous frame and `_rectNotifier.value != null`, the callback exits immediately without invoking `localToGlobal`.
  2. **Direct ValueListenable Repaint Connection**: In `_TvFocusRingPainter`, initialize `super.repaint` with `_rectNotifier` (`_TvFocusRingPainter({required this.rect, super.repaint})`). This ensures that the CustomPainter repaints immediately when `_rectNotifier` notifies listeners, while preserving `shouldRepaint(oldDelegate)` to prevent unnecessary repaints on stationary frames.
  3. **Constant-Time Pre-Check Ahead of the Fast Path (M9, M10)**: Before the stationary comparison each frame asks three cheap questions: does the focus-layer stack have work (§2.13: one empty-list check per provider while no layer is open), did the focused route's `willHandlePopInternally` flip (one read of a route cached per focus scope), and is an inline sheet in play (three field checks, §2.12). Only when a sheet is tracked, a Select may have opened one, or a known `BottomSheetLayout` has an open sheet that is not registered yet does the frame walk the focused node's ancestors.
  4. **One Static Frame Callback (M10, `R14`)**: A persistent frame callback cannot be removed, so one static callback is installed per process and forwards to the mounted `TvNavigation` state. `dispose` clears that slot (only if it still points at the disposing state, because a replacement's `initState` runs before the old state is disposed) and releases the sheet-tracking `Element` lists, so a disposed state is no longer reachable from the binding.
* **Since M13.2**: `_syncFocusRectAfterLayout` is `_onFrame`, a cheap check that asks the reconcile loop (§2.15) for a pass when layout moved the focused node. It never asks for a frame itself.
* **Correction (M10.9, `R13`)**: Earlier revisions of this section and of §4 said a stationary frame costs ~0.001 ms. That figure covers the stationary comparison itself and was measured before M9. From M9 until M10.9 every frame also ran `_inspectBottomSheetNode` (an $O(D)$ walk over all ancestor elements of the focused node) and `ModalRoute.of` (which registered an inherited dependency on the focused element) ahead of that comparison, and a sheet with nothing focusable (`ImageGridView`) was re-probed with a full subtree walk on every frame, about 60 per second during playback. M10.9 gates the sheet bookkeeping, reads the route from a per-scope cache without a dependency, and trusts an empty probe for 12 frames unless the focus tree changes; the same scenario now costs 4 subtree walks per 60 frames (test `inline sheet bookkeeping cost`). The cost of a frame on a page with no layer or sheet is the pre-check above plus the stationary comparison; it has not been re-measured in milliseconds.

### 2.2 F2: Opposite Half-Plane Spatial Pre-Filtering
* **Problem**: `TvFocusTraversalPolicy.inDirection` must select the best candidate from all descendants under `nearestScope`. In large views (e.g. grids with 100+ cards), iterating through all nodes and performing deep ancestor element walks (`evaluateNode`) created traversal latency spikes (~40–80ms).
* **Solution**:
  1. **Half-Plane Rejection (`_isInOppositeHalfPlane`)**: Before inspecting ancestor elements or evaluating focusability, candidate bounding boxes (`node.rect`) are checked against the target geometry. When moving `Down`, any candidate whose bottom is above `target.top - 2.0` is strictly behind the current position and is immediately culled.
  2. **Horizontal Span Pre-Computation (`adjacentColumnSpans`)**: In `_findVerticalCandidate`, the nested $O(N^2)$ candidate scan over `primaryNodes` was replaced by pre-calculating horizontal intervals `(double, double)` for adjacent columns, reducing side-by-side candidate checks to interval lookups. This was the old rule chain, which M13.6 removed (§2.15).

### 2.3 F3: Bounded Micro-Action Filtering
* **Problem**: Secondary micro-actions (e.g. card overflow menus, tiny icon buttons) should not trap D-pad focus during primary card-to-card navigation. The baseline `_filterOutEmbeddedSecondaryActions` executed an $O(N^2)$ nested loop comparing every candidate against every other candidate via `_isEmbeddedSecondaryOf`.
* **Solution**:
  Pre-filter candidate nodes to isolate those qualifying as micro-actions:
  $$(width \le 36 \land height \le 36) \lor (width \le 64 \land height \le 64 \land width \times height \le 2500)$$
  If no micro-action candidates exist, the method exits immediately in $O(1)$. When micro-actions are present, only micro-action candidates are tested against container candidates, reducing the loop from $N^2$ comparisons to $M \times N$ (where $M \ll N$ and typically $M = 0$).

### 2.4 F4: Single-Pass Reading-Order Min-Element Search
* **Problem**: `findFirstFocus` previously filtered descendants with `isEffectivelyFocusable`, passed them to `_sortDescendantsWithCache`, filtered them again with `where(cache.isEffectivelyFocusable)`, and performed a full $O(N \log N)$ reading-order sort only to retrieve `.firstOrNull`.
* **Solution**:
  1. Consolidated candidate classification into a single pass, eliminating redundant filtering passes.
  2. Implemented `_findFirstReadingOrderNode` using two $O(N)$ single-pass scans: first finding the topmost candidate, then finding the leftmost candidate within the topmost candidate's vertical band. This achieves $O(N)$ time complexity and zero unnecessary allocations.

### 2.5 F5: Static Patch Key Event Handler
* **Problem**: In `lib/scripts/tv_gesture_detector.patch`, the inline anonymous closure `onKeyEvent: (node, event) { ... }` inside `build()` allocated a new closure object on every widget build in directional navigation mode.
* **Solution**:
  Extracted the key handling logic into a static method `_handleDirectionalKeyEvent(node, event, onTap, onLongPress)` in `GestureDetector`. In touch mode, standard `RawGestureDetector` is returned with zero added widget depth and zero runtime overhead.

### 2.6 F6: Root `Obx` Elimination & Modern `PopScope` Migration
* **Problem**: `TvPlayerHud.build()` was wrapped in a top-level `Obx(() { ... })` listening to `_pl.isFullScreen.value` and resetting `_pl.showControls.value = false`. Any reactive change to `showControls` triggered a complete rebuild of the entire HUD widget hierarchy, including the media player texture. Furthermore, HUD back-button handling relied on deprecated `ModalRoute.addScopedWillPopCallback`.
* **Solution**:
  1. **Direct Listener Subscription**: Removed the root `Obx`. Subscribed to `_pl.isFullScreen.listen(...)` inside `_bindFullScreenListener` and updated `_isFullScreen` via localized `setState()`.
  2. **Modern `PopScope` Migration**: Wrapped the build output in Flutter's `PopScope`:
     ```dart
     PopScope(
       canPop: !_hudVisible,
       onPopInvokedWithResult: (didPop, _) {
         if (!didPop && _hudVisible) {
           _hideHud();
         }
       },
       child: ...
     )
     ```
     This cleanly intercepts the remote Back key to dismiss HUD chrome before allowing route popping, removing deprecated `ModalRoute` callback manipulation.

### 2.7 F7: Virtual Seek Target Accumulator
* **Problem**: During rapid D-pad scrubbing (repeat rate < 450ms), querying `_pl.controller.state.position` directly produced playback stutter because hardware media decoders update playback position asynchronously (150–300ms latency), resetting the seek baseline before the pipeline could complete.
* **Solution**:
  Introduced `Duration? _virtualSeekTarget` in `_TvPlayerHudState`:
  * When consecutive seek key events arrive within 450ms (`now - _lastSeekKeyTime < 450ms`, with `now` read from `WidgetsBinding.instance.samplingClock` so tests drive the cadence with `pump`; M10, `R3`), the target time accumulates against `_virtualSeekTarget` instead of the lagging decoder position.
  * Progressive acceleration multipliers: 1x (10s) -> 2x (20s) -> 3x (30s) based on consecutive press count. A direction change inside the 450ms window restarts the multiplier at 1x but keeps the virtual target, so the first step back starts from where the last step pointed (M10, `R18`).
  * Clamped strictly within `[Duration.zero, maxPos]`.
  * Automatically committed and reset to `null` after a 1400ms idle timeout, on play/pause toggle, on HUD hide, or on widget disposal.

### 2.8 F8: TV Dialog Boilerplate Consolidation
* **Problem**: Five separate dialog invocations (`_showEpisodeDialog`, `_showQualityDialog`, `_showSpeedDialog`, `_showVideoFitDialog`, `_showDanmakuSettingsDialog`) repeated identical sequence logic (`_hideHud(restoreFocus: false)`, `await showDialog(...)`, and `_syncFocusForMode`), and `_isSelectKey` was duplicated in 3 separate classes.
* **Solution**:
  1. Created consolidated helper:
     ```dart
     Future<void> _showTvDialog(Widget Function(BuildContext) builder) async {
       _hideHud(restoreFocus: false);
       await showDialog<void>(
         context: context,
         builder: builder,
       );
       if (mounted) {
         _syncFocusForMode(_isFullScreen, forceSplitScreenQuickFocus: true);
       }
     }
     ```
  2. Extracted unified top-level `bool _isSelectKey(LogicalKeyboardKey key)` supporting `select`, `enter`, `numpadEnter`, `space`, and `gameButtonA`.

### 2.9 F9: Memory-Safe `TvBridge.kt`
* **Problem**: `TvBridge` held a strong reference `private val activity: Activity`, preventing garbage collection of the Android Activity instance across configuration changes (orientation changes or TV UI mode transitions).
* **Solution**:
  Replaced strong constructor assignment with `java.lang.ref.WeakReference`:
  ```kotlin
  private val activityRef = WeakReference(activity)
  private val activity: Activity? get() = activityRef.get()
  ```
  Guarded all platform channel operations (`getTvEnvironment`, `isTelevision`, `showSoftKeyboard`, `hideSoftKeyboard`) with null-safe checks, returning safe fallback values if the Activity was collected.

### 2.10 `MediaQuery` Inner-Wrapper Unwrapping, `showMenu` Focus Promotion & Directional `InkResponse` Guard (M6)
* **Inner `MediaQuery` Unwrapping (`_unwrapMediaQueryChild`)**:
  * Upstream `MyApp._builder` wraps the `Navigator` child in `MediaQuery(data: MediaQuery.fromView(View.of(context)).copyWith(textScaler: TextScaler.noScaling), child: child)` before handing it to `TvNavigation`. Left untouched, that inner `MediaQuery` overrides `TvNavigation`'s outer `NavigationMode.directional` back to `NavigationMode.traditional` across all routes and `showDialog` overlays.
  * `_TvNavigationState._unwrapMediaQueryChild` unwraps any immediate `MediaQuery` ancestor wrapper on `widget.child` and injects `navigationMode: NavigationMode.directional` inside its `MediaQueryData`, preserving upstream `textScaler: TextScaler.noScaling` with **zero diff in `lib/main.dart`**.
* **`showMenu(requestFocus: false)` Modal Promotion (`_RouteFocusLayer`, §2.13)**:
  * Upstream `PopupListTile` settings invoke `showMenu(..., requestFocus: false)`, pushing a modal `_PopupMenuRoute` whose `FocusScopeNode` sits as an unfocused sibling of the underlying route scope.
  * Until M10.8 `_TvNavigationState` carried this logic itself (`_promotePopupMenuFocusIfNeeded`, in two places). `_RouteFocusLayerProvider` now detects the same condition (an active popup scope while primary focus sits in the scope it covers), and the shared focus-layer stack (§2.13) saves the trigger, promotes focus into the popup menu's first reading-order item, pulls it back if it leaves, keeps the ring on the popup's layout animation, and restores the trigger on close—achieving full D-pad menu navigation with **zero diff in `popup_menu.patch`**.
* **Directional `InkResponse._canRequestFocus` Fix**:
  * Stock Flutter Material's `_InkResponseState._canRequestFocus` returned hardcoded `true` for `NavigationMode.directional`, ignoring `enabled && widget.canRequestFocus`. Both `lib/scripts/tv_ink_well.patch` and `lib/scripts/material/tv_ink_well.patch` restore `NavigationMode.directional => enabled && widget.canRequestFocus`.
  * **Off TV the patch is stock** (`M19.12`, `V12`, `N24`): the tap down and up and the long press it adds to `activateOnIntent` run only in directional navigation. Its key handler goes on the node only there too, and never over a handler the caller's own `FocusNode` has; a card's node that a lazy list hands to a new InkWell gets the new one's. Select, Enter, Space and the game pad's A press down and up. A held press is dropped when the InkWell leaves the tree, and cancelled (`onTapCancel`) when it loses focus, is disabled, or stops having tap down and up without a tap.

### 2.11 Offscreen `PageView`/`TabBarView` Focus Isolation, Repeat-Only Frame Throttle & Hold-Select 3x Speed (M7)
* **Offscreen `PageView` / `TabBarView` / `KeepAlive` Isolation & Container-Aware Focus Recovery**:
  1. `TvFocusTraversalPolicy._canUserScroll(ScrollableState)` returns `false` for `NeverScrollableScrollPhysics`, `PageScrollPhysics`, and `scrollable.position is PageMetrics` (covering `MainApp`'s `PageView` and `HomePage`'s `_TabBarViewScrollPhysics` `TabBarView`). Custom `_defaultTvRequestFocusCallback` and `_ensureVisibleInUserScrollables` invoke `scrollable.position.ensureVisible` only on user-scrollable viewports (`ListView`, `GridView`, `CustomScrollView`), preventing focus transitions from scrolling `PageView` or `TabBarView` out of sync with their controller index.
  2. `_TvTraversalCache._isKeptAliveOffscreen(RenderBox)` rejects kept-alive offscreen children (`RenderOffstage`, `KeepAliveParentDataMixin.keptAlive == true`, and inactive `RenderSliverFillViewport` `PageMetrics` pages where `(page - pd.index!).abs() > 0.5`), and `_TvTraversalCache.evaluateNode` intersects inner user-scrollable viewports (e.g. `MinePage`'s `ListView`) against outer locked viewports (`MainApp`'s `PageView`) while preserving vertical `cacheExtent` traversal.
  3. Whenever `primaryFocus` becomes offscreen/unfocusable (including synchronously on `PageView` `ScrollUpdateNotification`/`ScrollEndNotification` or `AppLifecycleState.resumed`), `TvNavigation` relocates focus via `_policy.findRecoveryFocus(invalidNode, currentScope, previousRect: ...)`—preferring visible focusable content inside the same non-user-scrollable container (`HomePage` video cards) rather than falling back to outer top-left sidebar items like `userAvatar` (`_mainController.toMinePage`).
* **Repeat-Only Frame Throttle, `ensureVisualUpdate()` & Immediate Focus-Ring Sync**:
  1. `_frameState.repeatLockedThisFrame` (`isRepeatLockedThisFrame`) gates **only** `KeyRepeatEvent`s to one step per rendered frame (plus the 45ms repeat interval floor) while allowing rapid discrete `KeyDownEvent`s to execute immediately without dropping inputs.
  2. `TvFocusTraversalPolicy._focusNode`, `_TvNavigationState`, and `TvNavigationObserver` invoke `WidgetsBinding.instance.ensureVisualUpdate()` whenever registering `addPostFrameCallback`, preventing frame starvation in `SchedulerPhase.idle`.
  3. `_onFocus` synchronously publishes `_updateRect(_computeFocusedRect(immediateNode))` in `SchedulerPhase.idle` when `!_policy.didScrollInLastFocus`, eliminating the extra-frame focus-ring delay on non-scrolling D-pad steps without flashing stale pre-scroll rects.
* **Hold D-Pad Enter/Select for 3x Temporary Speed**:
  * In `TvPlayerHud`, holding `_isSelectKey(key)` (`>= 250ms` via `_longPressSpeedTimer` or upon `KeyRepeatEvent`) while fullscreen HUD is hidden, while focus is on Play/Pause, or on split-screen Quick Strip pills (`全屏` / `播/暂`) invokes `_pl.setLongPressStatus(true)` (activating 3.0x speed, displaying `'3.0倍速中'`, and pausing HUD auto-hide); releasing (`KeyUpEvent`) invokes `_pl.setLongPressStatus(false)` without pausing; a short press (`< 250ms` without repeat) triggers the standard play/pause or fullscreen action.
  * **Pills keep one focus node (M10, `R8`)**: `_TvHudPillButton` wraps its `GestureDetector` in `ExcludeFocus`. The patched `GestureDetector` (`tv_gesture_detector.patch`) otherwise adds its own `Focus` inside the pill; D-pad traversal lands on that inner node, Select then fires on key-down, and Hold-Select 3x speed never started on `暂停/播放`, `全屏` or `播/暂` after any D-pad move (the tests only held Select on the autofocused node). Pointer taps are unaffected. Tests move focus away and back before holding.

### 2.12 Inline Sheet (`MiniScaffold` / `BottomSheetLayout`) Occlusion Isolation, Promotion & Multi-Level Restoration (M9, M9.5)
* **Dual-Slot `BottomSheetLayout` Occlusion Filtering (`_inspectBottomSheetNode` & `evaluateNode`)**:
  1. Upstream landscape/split-pane pages (`VideoDetailPageV`, `DynamicDetailPage`, `ArticlePage`, `MusicDetailPage`) host their right-hand tab/comment column inside `MiniScaffold`, which opens second-layer comments (`评论详情` / `VideoReplyReplyPanel`), nested third-layer dialogue sheets (`对话列表`), and inline panels (`选集`, `AI总结`, `视频看点`, `简介`, `笔记`, `图片预览`) via `ModalRoute.addLocalHistoryEntry` + `BottomSheetLayout(body: ..., bottomSheet: ...)` inside a single `FocusScopeNode` without pushing a `Route` or wrapping `body` in `ExcludeFocus`/`Offstage`.
  2. `_TvTraversalCache.evaluateNode` and `_inspectBottomSheetNode` track `childElement.slot` across `BottomSheetLayout` ancestors and inspect `StandardBottomSheet.animationController.status`: descendants under `BottomSheetType.body` are marked non-focusable whenever `bottomSheet` is opening or open (`!_isBottomSheetClosing`), and descendants under `BottomSheetType.bottomSheet` are marked non-focusable immediately upon `AnimationStatus.reverse` / `dismissed`. `_computeFocusedRect` likewise suppresses focus-ring painting on invalidated slots.
* **Zero-Leak Opening Promotion, Stationary Fast-Path Preservation & LIFO Focus Restoration**:
  1. `_TvNavigationState` tracks active `BottomSheetLayout` elements in LIFO order (`_trackedBottomSheetLayouts` + `Expando<_MiniScaffoldSheetRecord>`) and observes `Select`/`Enter`/`NumpadEnter`/`GameButtonA` key events via `HardwareKeyboard.instance` so both in-body comment clicks and cross-column triggers (e.g. left-column `选集` / `AI总结` opening right-column `MiniScaffold` sheets) record the pre-sheet `savedFocusNode`.
  2. Preceding `isStationary` in `_syncFocusRectAfterLayout` with `_hasPendingBottomSheetWork` ensures newly mounted/replaced/closing sheets reconcile immediately even when the occluded `body` widget's layout offset is unchanged, while returning `false` once promoted so stationary frames inside an open sheet retain the `~0.001ms` fast-path.
  3. During `AnimationStatus.forward`, `_StandardBottomSheetState` (`enableDrag: true`) starts at `Align(heightFactor: 0.0)`; `_reconcileBottomSheets` and `findRecoveryFocus` wait across zero-height opening frames rather than leaking focus to the left-hand video player column, promote focus to `findFirstFocusInSubtree(sheetSlot, sheetScope)` as soon as the sheet lays out, and restore the exact `savedFocusNode` (using minimal-scroll `keepVisibleAtEnd` + `keepVisibleAtStart` so already-visible comment cards never jump to the top edge, with container-scoped fallback to `BottomSheetType.body` if deleted) when the sheet closes.
* **Embedded Comment Action Traversal (`ReplyItemGrpc` / `embeddedCardActionFallback`) (D1)**:
  * Pressing D-pad Right from an `InkResponse` comment card steps into embedded `ButtonStyleButton`s (`回复`, `查看对话`, `点踩`, `点赞`) via `_isEmbeddedSecondaryOf` and `embeddedCardActionFallback`, stepping horizontally across siblings while preserving 1-card vertical D-pad navigation; pressing D-pad Left from the leftmost action returns to the parent card.
* **Async-Loading, Programmatic & Zero-Focusable Sheets (D2–D5)**:
  * When an inline sheet loads asynchronously (e.g. `HorizontalMemberPage`), `_subtreeHasRequestableFocus` holds off promotion without spinning idle frames, promoting focus as soon as focusables mount—unless the user manually moved focus (`userMovedFocus`).
  * Programmatic sheets (`showMediaListPanel`) and async-delayed triggers (`_aiBtn`) are detected via `ModalRoute.willHandlePopInternally` transitions and `_knownBottomSheetLayouts` tracking.
  * Sheets with no focusable elements (`ImageGridView`) immediately unfocus occluded body widgets without hijacking focus to the left video column or spinning idle frames, and restore focus cleanly on Back.

### 2.13 Unified Modal Focus Layers (`_TvFocusLayerStack`), Overlay Dialogs Outside the `Navigator` (`SmartDialog`) & `uiScale`-Aware Viewport (M10)
* **Problem**: `设置 → 关于 → 当前版本` runs `Update.checkUpdate`, which shows the `🎉 发现新版本` dialog through `SmartDialog.show`. `flutter_smart_dialog` inserts its overlay entries next to the root `Navigator` (`FlutterSmartDialog.init`), outside every route and `FocusScope`, and has no focus handling of its own. Primary focus and the focus ring stayed on the `/about` page behind the dialog, and `取消` / `更新` / `点此查看完整更新` could not be reached with the D-pad. The same shape of bug had already been fixed twice with bespoke code (M6 popup routes, M9 inline sheets): a new layer appears, focus stays on the layer behind it.
* **Shared lifecycle** (`lib/tv/tv_focus_layers.dart`, a `part` of `tv_navigation.dart`): a kind of layer implements `_TvFocusLayer` (`contains`, `occludes`, `firstFocus`, and the optional `opened` / `promote` hooks) plus a `_TvFocusLayerProvider.discover()` that lists the layers open right now. `_TvFocusLayerStack` owns the rest:
  1. **Detect**: the stack asks every provider each frame (`hasPendingWork`); with nothing open this is constant time.
  2. **Save the trigger**: the page control that had focus, its scope and its ring rect are recorded when a layer opens. Only a control that is itself focusable counts: at startup focus can sit on the `Navigator`'s scope node, which is not.
  3. **Promote**: focus moves to the layer's first node in reading order as soon as it has one. While the layer is still loading the stack waits, without requesting frames and without letting focus leak onto the page. If focus leaves the layer later (the focused node was rebuilt away, or the page asked for focus) it is pulled back.
  4. **Occlude**: `_TvTraversalCache.evaluateNode` and the static `TvFocusTraversalPolicy.isEffectivelyFocusable` consult `_TvFocusLayerStack.current`, so nodes behind an open layer are not focusable and get no focus ring.
  5. **Settle**: the ring is re-measured every frame for 500 ms after promotion, because `SmartDialog`'s default animation is a scale transition and the stationary fast path (§2.1) ignores transforms.
  6. **Restore**: when a layer closes, focus (and the ring) returns to the trigger; if the trigger has left the tree, `findRecoveryFocus` picks the best node near the saved ring rect. Layers stack, and the bottom-most layer to close owns the page-level trigger.
* **Providers**:
  * `_OverlayFocusLayer` (content outside the `Navigator`): `TvNavigation` puts an anchor `Focus` (`canRequestFocus: false`, `skipTraversal: true`) above its whole child. The root `Navigator` attaches its own focus branch below the anchor, and so does the focusable content of every overlay entry, since no route or `FocusScope` stands between it and the anchor. Any other focusable branch is an overlay layer, modal over the whole `Navigator`. While only the `Navigator`'s branch is mounted (`anchor.children.length < 2`) discovery returns at once. Toasts, loading indicators and notifications have no focusable node and never form a layer; several dialogs open at once are one layer; a dialog replaced by another in the same frame keeps focus in the overlay.
  * `_RouteFocusLayerProvider` / `_RouteFocusLayer` (the M6 popup routes of §2.10, moved onto the stack in M10.8): the detection condition is unchanged and the stack provides trigger saving, promotion, pull-back and restore. `occludes` is `false` because traversal only looks inside the focused node's scope and the covered scope is inactive. Only `PopupRoute`s (menus, dialogs, sheets) become layers. A page pushed over another page is in the same state until it takes focus, but holding it as a modal layer for its whole lifetime pulled focus to the page's first control whenever the inline-sheet code parked focus on a scope node while a sheet was loading (the comment sheet on the video page; found in the final device pass, test `a page pushed over another is not a focus layer`).
* **Not migrated until M13.2**: the M9 inline sheets (§2.12) kept their own bookkeeping until M13.2, which made each one a `TvSheetLayer`: a non-modal layer that hides only the covered slot and gives focus back as soon as it starts closing (§2.15).
* **Per-frame order until M13.2, in `_syncFocusRectAfterLayout`**: focus layers (pending work or settle window) → route poll and gated sheet bookkeeping → stationary fast path. With no layer open the layer check is one empty-list check per provider (§2.1). Since M13.2 the order is the reconcile loop's (§2.15).
* **`uiScale`-Aware Viewport (`R9`)**: `ScaledWidgetsFlutterBinding` lays the tree out in `physicalSize / (devicePixelRatio × uiScale)`, while `View.physicalSize` and `View.devicePixelRatio` stay the platform values. A viewport derived from them was wrong whenever `uiScale ≠ 1.0`: below `1.0`, controls outside any scrollable in the right and bottom band (the fullscreen seek bar at `0.8`) were culled as off-screen; above `1.0`, off-screen nodes counted as visible. `_TvTraversalCache.viewportRectOf` now takes the size of the root `RenderView`, the space the layout and the focus rects live in.
* **Player HUD fixes landed in the same milestone**: `R8` (Hold-Select after D-pad moves, §2.11); `R10` (the option dialog opens scrolled to the current item: `_TvOptionListDialog` has a fixed item extent and an initial scroll offset, so a lazily built list no longer loses the current episode's `autofocus`); `R11` (the Play/Pause label follows the player status event, not the key press); `R12` (`mediaPlay` and `mediaPause` are idempotent, `mediaPlayPause` toggles); `R3` / `R18` (seek cadence, §2.7); `R19` (the HUD clock ticks at minute boundaries while the HUD stays open).

### 2.14 `TvVideoPlane`: 4K on the Video Plane (M16)

Not on `main`. It lives on `variant/4k-passthrough`, retired on 2026-11-19 and tagged `archive/4k-passthrough`, whose copy of this file has the design and invariant `C24`. ExoPlayer (§2.16) took its place. See [`4K_VARIANT.md`](./4K_VARIANT.md).

### 2.15 The Focus Engine Since M13: Adapters, One Reconcile Loop and the Scorer

* **Adapters (M13.1, `lib/tv/adapters/`)**: every piece of upstream-specific knowledge sits behind one adapter per source: inline sheets (`TvSheetAdapter`), cards and their actions (`tvCards`), list tiles and their trailing controls (`tvListTiles`), popup routes and overlay dialogs (`tv_popup_adapter.dart`), the player HUD and the login QR tab. `tv_navigation.dart` and `tv_focus_layers.dart` import nothing of upstream's. Renamed in M13.1: `_TvFocusLayer` and `_TvFocusLayerProvider` are `TvFocusLayer` and `TvFocusLayerProvider` in `tv_focus_adapter.dart`; `_OverlayFocusLayer`, `_RouteFocusLayer` and `_RouteFocusLayerProvider` moved to `tv_popup_adapter.dart`; `_inspectBottomSheetNode` is `TvSheetAdapter.inspect`; `_subtreeHasRequestableFocus` is `hasRequestableFocus`; `enclosingListTile`, `enclosingInkResponse` and `enclosingButton` are `enclosingRow`, `enclosingCard` and `enclosingAction`.
* **One reconcile loop (M13.2)**: `_reconcile(pass)` runs on key presses, focus changes, route changes, layer and sheet changes, scroll end and app resume, always in the same order: layers → whether the focused node is still valid → recovery → scroll into view → ring. It replaced the post-frame closures, the focus-listener closure and the recovery code in the key and scroll handlers. Per-frame work happens only while something animates. Inline sheets are `TvSheetLayer`s on `_TvFocusLayerStack`, and each listens to its sheet's animation status.
* **The scorer (M13.4; the default since M13.5; `tv_focus_scorer.dart`)**: `inDirection` collects the candidates as before (§2.2's half-plane culling, `evaluateNode` for each), then `_findScoredCandidate` decides:
  1. **Snapshot**: each candidate once, with its rect, its lists and its role. Along a list it shares with the focused node a candidate keeps its whole rect, because it gets scrolled into view; along any other list it must show, and is clipped to that list and the screen. The focused node is measured by its visible part. An action belongs to the card or tile it's inside in the focus tree, and a small one also to the visible part of a card it's laid over.
  2. **Moves inside a tile or card**: Right reaches a tile's trailing control and Left comes back; Left and Right move along a card's buttons.
  3. **One score**, lower wins: the gap along the move, the gap across it, the share of the narrower rect that misses the other (weight 100 on Up and Down, 600 on Left and Right), 1,000 for each group around the focused node that the candidate isn't in, and a small tie-break. A group is a list the user can scroll, a `TabBar`, a `NavigationRail` or a `FocusTraversalGroup`. Actions of other cards are left out. A control floating over the focused list counts as lying just past the list's end. Up inside the focused list goes by scroll order, so pinned headers are placed where they sit in the list.
  4. **Column memory**, for lists and tab bars: when the winner is in groups the focused node isn't in, the outermost of them returns focus to the node it was left from, if that node is still a candidate and shows.
  5. **The showing tab** (M13.5): with nothing to return to, focus coming into a tab bar from one of its own pages lands on the tab that's showing, if that tab lies over the focused node.
  `--dart-define=TV_FOCUS_SCORES=true` paints each candidate's score under the ring. Which bug each part fixes is in `PROGRESS.md` (M13.4).
* **The scorer's own cost (M13.5)**: with picks unchanged at every step of the TV tests, the focused node's groups come from the walk `evaluateNode` already makes for it; the winner's groups walk stops at the first group it shares; a focused button's card is looked for only among focus ancestors that can be a card, instead of measuring each, which walked to the root; the small-action containers and the group rects are listed once per decision; and the bug 10 reveal checks the fit in its own walk over the lists.
* **The old rules, removed (M13.6)**: M13.5 shipped the scorer as the default with the rule chain behind a hidden switch for one release (`v2.2.0.2-fork.5950`). M13.6 removed the rule chain (`_findVerticalCandidate`, `_pickFromClosestRow`, `_findHorizontalCandidate`, `_filterOutEmbeddedSecondaryActions` and `enclosingWrap`), the switch (`TvFocusScorer`, the remote sequence, the `tvFocusScorer` setting's reader and the `TV_FOCUS_SCORER` define) and CI's second run. A `tvFocusScorer` value left in a user's settings is no longer read. Recovery and first focus keep the helpers they shared with the rule chain (`_isEmbeddedSecondaryOf`, `_preferPrimaryInitialCandidates`, `isVisibleInEnclosingScrollables`).

### 2.16 ExoPlayer: The TV's Player (M17)

On TV every player that `PlPlayerController` makes is Media3 ExoPlayer, for videos and live rooms, with no setting (`M17.6`, the user, 2026-11-15). mpv stays for phones and desktop, and for the TV pages that make their own mpv player (the audio page, live photos, the WebP capture). The reasons, the study and the spike are in [`M17_MEDIA3_STUDY.md`](./M17_MEDIA3_STUDY.md) and `PROGRESS.md` (M17).

* **The bridge (`TvExoPlayer.kt`, M17.7)**: Media3 1.11.1, pinned, on the method channel `com.example.piliplus/tv_exo`. One ExoPlayer for the life of the Dart `Player`; it outlives a lost surface, and its decoder is released with the surface (no placeholder surface, so it never runs on an EGL surface). Media3's default codec selector, no decoder fallback, no tunneling, no frame-rate request; audio focus and the wake lock stay with Dart. Events carry the generation of the open they belong to, so late events from an earlier stream are dropped. `TvExoRules.kt` holds the pure parts (the Dolby Vision rule, error kinds, the `Range: bytes=0-` rule, the buffer caps), `TvExoLoadControl.kt` the buffer, `TvExoAudio.kt` the two 音量均衡 processors.
* **The video layer (M17.6, decision 7; `tv_exo_view.dart`)**: a `SurfaceView` under Flutter's view, with Flutter's surface see-through while a player view is mounted, as Hunter-Clipper/OpenIPTV does it. The view clears a hole where the video goes and sends the layer's rect after each paint of the hole (`N4`): the hole's, or 4/3 as wide for a source the TV doesn't call wide while 适配电视的图像比例「自动」 is on (`M19.1`), since its 图像比例 自动 draws such a source in the middle 3/4 of the layer; danmaku, subtitles and the HUD draw over it as they do over mpv's texture. The decoder writes to the video plane (`hwRender:1, gdec:0`), so 4K never goes through the GPU path that shuts `<physical-tv>` down (`M12_CRASH_DEBUG.md`). There is one layer: the newest mounted view places it, and when it goes, the one below sends its rect at once. When the last view unmounts, the layer hides 500 ms later (so a route change can keep it), and only then is Flutter's surface made opaque, so the two never share a z-order.
* **The Dart player (`tv_exo_player.dart`, M17.8)**: `TvExoPlayer implements` media_kit's `Player`, so `PlPlayerController` drives it as it drives mpv: the `edl://` URL split into video and audio, the states as mpv's `playing`, `buffering` and `completed`, positions, sizes, the volume curve, subtitles (`tv_exo_subtitles.dart`: the WebVTT the app already has, parsed in Dart, so upstream's `SubtitleView` works), and live rooms (`tv_exo_live_source.dart`: FLV with HEVC plays as HLS fMP4, since Media3 can't read Bilibili's HEVC FLV; the bridge drops `#EXT-X-START` from live playlists, so a room starts about three segments from the live edge instead of at the oldest of Bilibili's seven, `M17.12`).
* **Failures fail closed (M17.6, decision 4)**: a failure never falls back to mpv. A video retries 3 times (at 4, 6 and 10 s, from where it stopped), a live room 5 times from the live edge; then a video asks the page for a fresh play link once (重载视频's re-query), at once on a direct 403, since a signed link that expired can't be retried; then the failure screen, where Select retries on ExoPlayer.
* **What's offered is what plays (`tv_exo_qualities.dart`, `tv_exo_support.dart`, M17.9–M17.10)**: before upstream picks a quality, each stream is checked against what the TV's decoders declare and what its display reports, through the bridge's `supports`. A stream that can't play is taken out, so upstream's own rules fall back; its row is greyed with the reason ("4K 超高清（HEVC 5.2 超出解码器 5.1）"), and 仍要尝试 tries it anyway on the same player. Dolby Vision plays only through a Dolby Vision decoder. 4K is accepted by the decoder's declared ranges, since Bilibili's 3996-wide 4K fails Media3's performance-point check on this TV's decoders.
* **The HUD (`tv_hud_exo.dart`, M17.10)**: `resolveAction` asks the current player what it supports, so mpv's entries (超分辨率, 播放器音量 above 100 %, shaders, flips) hide on this path; 画面比例 offers only the fits a `SurfaceView` can show; 画质, 解码格式, 音质 and 播放信息 say what plays and why a quality or codec can't; 音量均衡 is an entry that applies at once. Each HUD pushes its hooks onto a stack in `TvExoPlayer` (`TvExoHudHooks`), so the page below takes over when a live room over a video page closes.
* **The TV's own picture size**: the vendor's video path redraws the plane by its 图像比例 setting. On 自动 it treats a source narrower than 16:9 as 4:3 and squeezes it into the middle 75 % of the app's window, whatever rect the app sends (`PLAN.md`, `M19.1`).
* **Settings (`tv_exo_settings.dart`)**: on TV, 缓冲大小, 缓冲时长, 直播缓冲大小 and 直播缓冲时长 are Media3's byte and time caps, with the device's Java heap limit under each; the TV defaults (100 MB, 180 s, 64 MB for live, filled only when unset, `C1`) keep the buffer well under the 192 MB heap of the TV they were measured on. 音量均衡 is 关闭 / 标准 (−14 LUFS) / 高动态 (−24) / 动态压缩 / 自定义, applied by the processors adapted from loneshu7/PiliPlusPlus; Dolby audio passes through to the TV undecoded and isn't balanced. 解码能力 lists what this TV's decoders and display declare.
* **Hooks in upstream files (M17.9–M17.10)**, each inert off TV and tested so (`tv_exo_hooks_test.dart`): `pl_player/controller.dart` (`TvExoPlayer.create()` in place of `Player.create`, and the measured loudness passed along), `pl_player/view/view.dart` (`TvExoView.of` before `SimpleVideo`), `pages/video/controller.dart` (the quality check before upstream picks), `pages/video/widgets/header_control.dart` (mpv-only entries hidden), `pages/live_room/controller.dart` (the live source rule), `http/video.dart` (`voice_balance=1` always on TV), `setting/models/play_settings.dart` and `video_settings.dart` (the settings above). `TvBridge.kt` registers the bridge, and the manifest allows cleartext to `127.0.0.1` only, for the thread ripper's proxy (from kkren/PiliPlus).
* **Dev only**: `tv_exo_test_page.dart` plays a video or live room through the bridge with no Dart player behind it, opened by a launch extra in `PiliPlus TV dev`; `tool/tv_m17/` guards and measures runs on the TV.

---

## 3. Preserved TV Capability Invariants (C1–C23, C25–C28)

The TV control layer maintains 27 verified capability invariants across navigation, widgets, modals, inline sheets, and playback. `C24` is `TvVideoPlane`'s, on the retired `variant/4k-passthrough` only (§2.14), so ExoPlayer's start at `C25` (see [`docs/tv/REVIEW.md`](./REVIEW.md) for a code-level audit):

| Invariant | Capability Description | Architectural Mechanism | Verification Test |
| :--- | :--- | :--- | :--- |
| **C1** | TV Defaults Seeding | Fills TV-optimal settings (`SettingBoxKey.horizontalScreen: true`, `useSideBar: true`, `keyboardControl: true`, `defaultVideoQa: 116`, etc.) for keys that are not set yet, on every TV launch and idempotently, with no marker key and no key without a reader (M10, `R16` / `R17`). | `test/tv_navigation_test.dart` |
| **C2** | User Preference Preservation | Does not overwrite pre-existing user customizations in Hive `GStorage.setting`. | `test/tv_navigation_test.dart` |
| **C3** | 2D Spatial Grid Traversal | Navigates 2D rows and columns accurately with D-pad arrow keys: one scoring function over a snapshot of the candidates, with column memory (§2.15), since M13.5; the old rule chain was removed in M13.6. | `test/tv_navigation_test.dart`, `test/tv_paths_test.dart` |
| **C4** | Zero-Height & Micro-Button Filtering | Skips collapsed subtrees (`AnimatedHeightWidget`, `heightFactor == 0`) and secondary micro-buttons ($\le 36\times 36$). | `test/tv_navigation_test.dart` |
| **C5** | Ancestor Clip-Bounds Introspection | Filters off-screen slide-translated header items in `AppBarAni` via `RenderClipRect` / `RenderClipRRect` / `RenderClipPath`. | `test/tv_navigation_test.dart` |
| **C6** | Scrollable Boundary Escape | Allows D-pad at list edges to escape cleanly to dialog footer/header actions (`取消`/`确定`). | `test/tv_navigation_test.dart` |
| **C7** | Patched `GestureDetector` Activation | Patched `GestureDetector` gains focus in directional mode. Select, Enter or Space fires `onTap` when it comes up, or `onLongPress` once when held for `kLongPressTimeout` (500 ms), without the tap. A release whose press started elsewhere is no tap (`M19.12`, `V11`). | `test/tv_navigation_test.dart` |
| **C8** | Patched `RadioGroup` Traversal | Un-traps arrow keys in `RadioGroup` in directional mode, allowing free navigation across options and to dialog actions. | `test/tv_navigation_test.dart` |
| **C9** | Patched `InkWell` Triple-Like | Synthesizes `onTapDown` and `onTapUp` on Select key press/release for `ActionItem` hold-to-triple-like on TV remote. | `test/tv_navigation_test.dart` |
| **C10** | Coordinate-Dependent `InkResponse` Popups | Synthesizes global and local center `TapUpDetails` for coordinate-dependent popups such as `PopupListTile`. | `test/tv_navigation_test.dart` |
| **C11** | Route Focus Memory & Restoration | `TvNavigationObserver` saves active `FocusNode` before route push and restores it on route/dialog pop. | `test/tv_navigation_test.dart` |
| **C12** | Zero Root Rebuilds Across Focus Movement | `ValueNotifier<Rect?>` + `RepaintBoundary` + `CustomPaint` ensures `childBuildCount == 1` across focus moves and scroll updates. | `test/tv_navigation_test.dart` |
| **C13** | Repeat Pacing & Discrete Burst Continuity | Throttles `KeyRepeatEvent` to at most 1 step per rendered frame (45ms floor) while allowing discrete `KeyDownEvent` bursts. | `test/tv_navigation_test.dart` |
| **C14** | Rapid Diagonal & Boundary Grid Pacing | Handles rapid diagonal bursts across lazy `GridView.builder` rows without dropping frames or skipping cards. | `test/tv_navigation_test.dart` |
| **C15** | Offscreen `cacheExtent` Traversal | Allows D-pad navigation to scroll into offscreen lazy items within `cacheExtent: 1200` without clipping culls. | `test/tv_navigation_test.dart` |
| **C16** | Inner `MediaQuery` Directional Preservation | `_unwrapMediaQueryChild` preserves both `NavigationMode.directional` and `TextScaler.noScaling` across routes and `showDialog`. | `test/tv_navigation_test.dart` |
| **C17** | Complex Dialog `RadioGroup` & `Slider` Escape | Escapes single/multi-option `switchAccountDialog` (Quick & Detailed) and `SliderDialog` / `DualSliderDialog` via Up/Down. | `test/tv_navigation_test.dart` |
| **C18** | `showMenu(requestFocus: false)` Promotion | `_RouteFocusLayer` (§2.13) promotes focus into modal popup menus (`PopupListTile`), tracks animated popup rects and restores the trigger on close. | `test/tv_navigation_test.dart` |
| **C19** | Offscreen `PageView` / `KeepAlive` Recovery | Isolates kept-alive offscreen `PageView` tabs (`MinePage`) and recovers focus onto visible page content without scrolling `PageView`. | `test/tv_navigation_test.dart` |
| **C20** | Idle-Phase Frame Wakeup (`ensureVisualUpdate`) | Schedules frames in `SchedulerPhase.idle` so post-frame focus/unlock callbacks never stall between animations. | `test/tv_navigation_test.dart` |
| **C21** | Player Hold-Select 3.0x Temporary Speed | Holding `Select`/`Enter` ($\ge 250\text{ms}$) activates 3.0x temporary playback speed (`'3.0倍速中'`), also on a HUD or Quick Strip pill that focus has left and come back to (`ExcludeFocus` pill, M10 `R8`); short press toggles play/pause. | `test/tv_player_hud_test.dart` |
| **C22** | Inline Sheet (`MiniScaffold`) Focus Isolation & LIFO Restoration | Isolates occluded `BottomSheetType.body` layers (`评论详情`, `对话列表`, `选集`, `AI总结`), promotes focus into opening/async-loading sheets without left-pane leaks, translates pinned/floating sliver headers (`SliverPinnedHeader` / `SliverFloatingHeaderWidget`) to scroll-order positions so upward D-pad scrolling never jumps prematurely to pinned sort controls, supports embedded comment actions (`回复`/`查看对话`/`点赞`), and restores exact pre-sheet focus & scroll offset on Back. | `test/tv_navigation_test.dart` |
| **C23** | Overlay Dialog (`SmartDialog`) Focus Promotion, Isolation & Restoration | Dialogs inserted outside the root `Navigator` (`🎉 发现新版本`, permission dialogs) take D-pad focus and the focus ring when they open, the page behind them is unfocusable and ringless, a dialog replaced by another keeps focus in the overlay, and Back or `取消` returns focus and the ring to the control that opened it. Popup routes (C18) run on the same `_TvFocusLayerStack`. | `test/tv_navigation_test.dart` (`overlay dialogs outside the Navigator (M10, SmartDialog)`, `route focus layers`) |
| **C25** | ExoPlayer Is the TV's Player, and Nothing Changes Off TV | On TV every player `PlPlayerController` makes is `TvExoPlayer`, for videos and live rooms, with no setting; one player serves a video and then a live room. Every hook in an upstream file returns upstream's value off TV (§2.16). | `test/tv_exo_hooks_test.dart`, `test/tv_exo_player_test.dart` |
| **C26** | Fail Closed, Never to mpv | A failure to create, open or play ends on the player's failure screen after a bounded retry (a video 3, a live room 5) and, for a video, one fresh play link; Select retries on ExoPlayer. No mpv player is made and no decoder runs on an EGL surface. | `test/tv_exo_player_test.dart`, `test/tv_exo_hooks_test.dart` |
| **C27** | Offer What Plays, and Say Why Not | Streams the TV's decoders or display can't play are greyed with their reason before upstream picks a quality; Dolby Vision only through a Dolby Vision decoder; 仍要尝试 tries one on the same player, and a failed try stays greyed. mpv-only HUD entries hide. | `test/tv_exo_hooks_test.dart`, `test/tv_player_hud_test.dart`, `TvExoRulesTest.kt` |
| **C28** | One Video Layer Under a See-Through Flutter | The newest mounted player view places the one `SurfaceView`, and the view below takes it back when it goes; Flutter's surface turns opaque only after the layer is hidden, so nothing shows a black rectangle on Back. | `test/tv_exo_player_test.dart` (the layer after a live room); `<physical-tv>` by eye |

---

## 4. Before vs. After Architectural & Metric Comparison

| Dimension | Baseline Implementation | Optimized Implementation | Impact / Improvement |
| :--- | :--- | :--- | :--- |
| **Idle Frame Callback Overhead** | Unconditionally climbed 50–100 `RenderObject` ancestors via `localToGlobal` every frame (~0.3–0.8ms/frame). | $O(D)$ zero-allocation stationary caching (`node`, `box`, `size`, `rootSize`, `offset`, `scroll`) exits after a constant-time pre-check (focus layers, route poll, sheet gate) instead of an ancestor climb. The ~0.001ms figure is for the comparison alone and predates M9/M10 (§2.1 correction). | **Large CPU overhead reduction** during video playback and animations (original measurement; the constant-time pre-check added since was not re-measured). |
| **Directional Traversal Complexity** | Full ancestor element walk on all scope descendants + $O(N \log N)$ sorting ($40–80\text{ms}$ under large trees). | Opposite half-plane spatial pre-filtering + single-pass $O(N)$ min reading-order search ($<15\text{ms}$ total). | **Deterministic traversal latency bounded <50ms/step** (mean ~3.2ms/step). |
| **Micro-Action Candidate Filtering** | Unbounded $O(N^2)$ cross-comparison of all candidate nodes via `_isEmbeddedSecondaryOf`. | Bounded micro-action evaluation restricted to $(w \le 36 \land h \le 36)$ candidates ($O(M \cdot N)$ where $M \approx 0$). | **Eliminated $N^2$ algorithmic bottlenecks** in complex layouts. |
| **Player HUD Reactivity** | Top-level `Obx` in `TvPlayerHud.build` rebuilt entire widget tree and player texture on controls toggle. | Direct `isFullScreen.listen` subscription with localized `setState()`; zero root rebuilds. | **Zero player texture rebuilds**; smooth 60fps HUD animations. |
| **Remote Scrubbing / Seek Latency** | Direct controller position queries desynced due to 150–300ms hardware video decoder latency. | `_virtualSeekTarget` accumulator with progressive 1x/2x/3x multipliers and 1400ms idle timeout. | **Zero seek stutter or jitter** during rapid remote key repeats. |
| **Back Button Navigation** | Deprecated `ModalRoute.addScopedWillPopCallback` generating warnings. | Modern Flutter `PopScope` integration with `onPopInvokedWithResult`. | **Zero deprecation warnings**; compliant with Flutter 3.22+ navigation standards. |
| **Android Native Memory Safety** | Strong `Activity` reference in `TvBridge` prevented garbage collection on configuration changes. | `WeakReference<Activity>` with null-safe platform channel fallbacks. | **Zero Activity memory leaks** across orientation/display mode transitions. |
| **Patch Closure Overhead** | Anonymous closure allocated per `GestureDetector` build in directional mode. | Static method `_handleDirectionalKeyEvent` in `tv_gesture_detector.patch`. | **Zero closure allocations** during directional widget rebuilds. |
| **Modal Layer Focus** | Bespoke fixes per kind of layer (M6 popup promotion, M9 inline sheets) and none for overlay dialogs outside the `Navigator`: the `🎉 发现新版本` dialog's buttons were unreachable by D-pad. | One `_TvFocusLayerStack` lifecycle (detect → save trigger → promote → occlude → restore) shared by popup routes and overlay dialogs; M9 inline sheets keep their own bookkeeping (§2.13). | **Dialog buttons reachable, page behind unreachable, trigger restored**; one place to fix the next kind of layer. |
| **D-Pad Target Choice (M13)** | A rule chain with a rule per layout, in which 8 of the inventoried bugs lived (`M13_BASELINE.md`). | One snapshot and one score per move, with column memory (§2.15); the rule chain removed in M13.6. | **All 25 recorded D-pad paths pass with no known failure**; bugs 2–4 and 6–10 fixed. |
| **Automated Test Coverage** | 15 TV navigation tests. | 337 TV tests in `tv_navigation_test.dart`, `tv_player_hud_test.dart`, `tv_paths_test.dart`, `tv_exo_player_test.dart` and `tv_exo_hooks_test.dart` (M17.12), and 24 JVM tests of the ExoPlayer bridge's pure parts, run locally. | **100% TV test pass rate** with deterministic latency benchmarks. |
