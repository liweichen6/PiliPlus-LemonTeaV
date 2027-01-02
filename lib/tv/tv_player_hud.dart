import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:PiliPlus/common/constants.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/video.dart';
import 'package:PiliPlus/models/common/super_resolution_type.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/codec.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/format.dart'
    as live_format;
import 'package:PiliPlus/models_new/live/live_room_play_info/stream.dart'
    as live_stream;
import 'package:PiliPlus/models_new/live/live_room_play_info/url_info.dart';
import 'package:PiliPlus/models_new/media_list/media_list.dart';
import 'package:PiliPlus/models_new/pgc/pgc_info_model/episode.dart' as pgc_ep;
import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:PiliPlus/models_new/video/video_detail/episode.dart';
import 'package:PiliPlus/models_new/video/video_detail/page.dart';
import 'package:PiliPlus/models_new/video/video_play_info/subtitle.dart';
import 'package:PiliPlus/models_new/video/video_shot/data.dart';
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/choice.dart';
import 'package:PiliPlus/pages/common/common_intro_controller.dart';
import 'package:PiliPlus/pages/live_room/controller.dart';
import 'package:PiliPlus/pages/setting/models/play_settings.dart'
    show showPlayerVolumeDialog;
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/introduction/pgc/controller.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/controller.dart';
import 'package:PiliPlus/pages/video/view_point/view.dart';
import 'package:PiliPlus/pages/video/widgets/header_control.dart'
    show HeaderControlState;
import 'package:PiliPlus/pages/video/widgets/header_mixin.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_repeat.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_status.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/plugin/pl_player/view/view.dart' show buildDmChart;
import 'package:PiliPlus/tv/tv_exo_hud_text.dart';
import 'package:PiliPlus/tv/tv_exo_live_source.dart';
import 'package:PiliPlus/tv/tv_exo_picks.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_qualities.dart';
import 'package:PiliPlus/tv/tv_exo_recovery.dart';
import 'package:PiliPlus/tv/tv_exo_settings.dart';
import 'package:PiliPlus/tv/tv_exo_support.dart';
import 'package:PiliPlus/tv/tv_exo_touch.dart';
import 'package:PiliPlus/tv/tv_exo_view.dart';
import 'package:PiliPlus/tv/tv_hud_color_tile.dart';
import 'package:PiliPlus/tv/tv_navigation.dart' show TvOwnFocusHighlight;
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_touch_player.dart';
import 'package:PiliPlus/utils/cache_manager.dart';
import 'package:PiliPlus/utils/connectivity_utils.dart';
import 'package:PiliPlus/services/shutdown_timer_service.dart'
    show shutdownTimerService;
import 'package:PiliPlus/utils/duration_utils.dart';
import 'package:PiliPlus/utils/image_utils.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart' show Box;
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' show Player;

part 'tv_hud_actions.dart';
part 'tv_hud_exo.dart';
part 'tv_hud_groups.dart';
part 'tv_hud_menu.dart';
part 'tv_hud_seek_preview.dart';
part 'tv_hud_style.dart';
part 'tv_hud_style_cinema.dart';
part 'tv_hud_style_timeline.dart';
part 'tv_hud_style_islands.dart';
part 'tv_hud_style_dock.dart';
part 'tv_hud_style_stickers.dart';
part 'tv_hud_style_classic.dart';
part 'tv_hud_style_picker.dart';
part 'tv_hud_widgets.dart';

/// Self-contained 10-foot Android TV player HUD & D-pad controller.
///
/// Wraps [child] inside `PlayerFocus` when `TvPlatform.isTv` is true:
/// - In split-screen mode (`!isFullScreen` and `!_hudVisible`), renders a
///   compact top-left **Quick Strip** of two icon-only buttons (全屏, and
///   播放/暂停 showing the current state) and lets D-pad arrow keys pass
///   through to `TvFocusTraversalPolicy` so the user can freely navigate the
///   page. The remote's menu key opens the full HUD.
/// - In fullscreen mode with the HUD hidden, Select plays and pauses (holding
///   it gives 3x speed) and Left / Right seek, with hold acceleration and a
///   centered time preview.
/// - The full HUD (M14.3): the title and viewer count, the editable top-right
///   group (icon-only, at most 4) and its fixed `⋮` menu, the time bar
///   (focused first; Select, Hold-Select and Left / Right as with the HUD
///   hidden) with the 高能进度条 chart, and the editable bottom row. The
///   groups come from [TvHudGroups], the buttons from the action table in
///   `tv_hud_actions.dart`; settings panels are upstream's own (M14.2).
class TvPlayerHud extends StatefulWidget {
  const TvPlayerHud({
    super.key,
    required this.child,
    required this.plPlayerController,
    this.introController,
    required this.onSendDanmaku,
    this.canPlay,
    this.onSkipSegment,
    this.onRefresh,
    @visibleForTesting this.debugUpstream,
    @visibleForTesting this.debugLiveRoom,
    @visibleForTesting this.debugStyle,
  });

  final Widget child;
  final PlPlayerController plPlayerController;
  final CommonIntroController? introController;
  final VoidCallback onSendDanmaku;
  final ValueGetter<bool>? canPlay;
  final ValueGetter<bool>? onSkipSegment;
  final VoidCallback? onRefresh;

  /// Replaces upstream's panels and dialogs in tests.
  @visibleForTesting
  final TvHudUpstream? debugUpstream;

  /// Replaces the live room's controller in tests.
  @visibleForTesting
  final LiveRoomController? debugLiveRoom;

  /// Overrides the persisted HUD style in tests.
  @visibleForTesting
  final TvHudStyle? debugStyle;

  // Widget keys, for tests.
  static const Key timeBarKey = ValueKey<String>('tvHud:timeBar');
  static const Key dmChartKey = ValueKey<String>('tvHud:dmChart');
  static const Key segmentMarksKey = ValueKey<String>('tvHud:segmentMarks');
  static const Key chapterMarksKey = ValueKey<String>('tvHud:chapterMarks');
  static const Key titleKey = ValueKey<String>('tvHud:title');
  static const Key viewersKey = ValueKey<String>('tvHud:viewers');
  static const Key topRightGroupKey = ValueKey<String>('tvHud:topRight');
  static const Key bottomGroupKey = ValueKey<String>('tvHud:bottom');
  static const Key menuButtonKey = ValueKey<String>('tvHud:menuButton');
  static const Key menuPanelKey = ValueKey<String>('tvHud:menuPanel');
  static const Key quickFullscreenKey = ValueKey<String>('tvHud:quickFull');
  static const Key quickPlayPauseKey = ValueKey<String>('tvHud:quickPlay');
  static const Key quickSuperChatKey = ValueKey<String>('tvHud:quickSC');
  static const Key seekPreviewKey = ValueKey<String>('tvHud:seekPreview');
  static const Key seekPreviewImageKey = ValueKey<String>(
    'tvHudSeekPreviewImage',
  );
  static const Key focusLabelKey = ValueKey<String>('tvHud:focusLabel');
  static const Key editorKey = ValueKey<String>('tvHud:editor');
  static const Key editorShowLabelsKey = ValueKey<String>('tvHud:editLabels');
  static const Key editorButtonsAboveBarKey = ValueKey<String>(
    'tvHud:editButtonsAboveBar',
  );
  static const Key editorResetKey = ValueKey<String>('tvHud:editReset');
  static const Key editorResetConfirmKey = ValueKey<String>(
    'tvHud:editResetConfirm',
  );
  static const Key editorDoneKey = ValueKey<String>('tvHud:editDone');
  static const Key editorHintKey = ValueKey<String>('tvHud:editHint');

  /// A TV option list (倍速, 画面比例, 选集, 字幕 and the other HUD lists).
  static const Key optionListKey = ValueKey<String>('tvHud:optionList');

  /// The row at [index] in the open option list.
  static Key optionItemKey(int index) => ValueKey<String>('tvHudOption:$index');

  /// The `⋮` menu's entry for a button ([TvHudAction.buttonId]).
  static Key menuEntryKey(String buttonId) =>
      ValueKey<String>('tvHudMenu:$buttonId');

  /// The `播控样式` live-preview picker strip and its per-style cards (`M28.3`).
  static const Key stylePickerKey = ValueKey<String>('tvHud:stylePicker');
  static Key stylePickerItemKey(String styleId) =>
      ValueKey<String>('tvHudStylePicker:$styleId');

  /// Tracks whether the TV HUD or a TV option/info dialog is open so
  /// upstream's thin bottom bar hides underneath (`HUD_STYLES.md` §2).
  static final RxBool _overlayOpen = false.obs;

  /// Whether upstream's thin bottom progress bar should hide on TV.
  /// Off TV this returns `false` without subscribing to [_overlayOpen].
  static bool get hidesBottomBar => TvPlatform.isTv && _overlayOpen.value;

  /// The editor's button for [id].
  static Key editorItemKey(TvHudActionId id) =>
      ValueKey<String>('tvHudEditor:${id.name}');

  @override
  State<TvPlayerHud> createState() => _TvPlayerHudState();
}

bool _isSelectKey(LogicalKeyboardKey key) {
  return key == LogicalKeyboardKey.select ||
      key == LogicalKeyboardKey.enter ||
      key == LogicalKeyboardKey.numpadEnter ||
      key == LogicalKeyboardKey.space ||
      key == LogicalKeyboardKey.gameButtonA;
}

class _TvPlayerHudState extends State<TvPlayerHud>
    with HeaderMixin<TvPlayerHud>, _TvHudActionTable {
  final FocusNode _surfaceFocusNode = FocusNode(
    debugLabel: 'TvPlayerHudSurface',
  );
  final FocusNode _timeBarFocusNode = FocusNode(debugLabel: 'TvHudTimeBar');
  final FocusNode _menuButtonFocusNode = FocusNode(debugLabel: 'TvHudMenu');

  /// A focus node for each button of the two groups, by its
  /// [TvHudAction.buttonId]: a button that takes another's place gets its own
  /// node, not the focus the other one had (`M27.3`).
  final Map<String, FocusNode> _topRightNodes = {};
  final Map<String, FocusNode> _bottomNodes = {};

  /// The bottom row's first button, focused first where there's no time bar
  /// (live rooms).
  FocusNode? _firstBottomNode;
  final FocusNode _quickFullscreenFocusNode = FocusNode(
    debugLabel: 'TvQuickFullscreen',
  );

  static const Duration _kLongPressSpeedDelay = Duration(milliseconds: 250);
  static const Duration _kSeekCoalesceInterval = Duration(milliseconds: 280);

  StreamSubscription<bool>? _fullScreenSub;
  bool _hudVisible = false;

  /// The editable groups, read when the HUD opens and when the editor closes.
  /// Observable, so each group's `Obx` always has a value to listen to, even
  /// when none of its buttons reads one (a bottom row of 倍速 alone).
  final Rx<TvHudGroups> _groups = Rx<TvHudGroups>(TvHudGroups.defaults);

  /// The `⋮` menu, the editor, and `播控样式` open over the HUD; while any is,
  /// the HUD's auto-hide is paused.
  int _openOverHud = 0;

  /// Overlays (`⋮` menu and `编辑按钮`) that hide the resting HUD underneath
  /// via `Opacity(0.0)` while keeping its focus nodes mounted.
  int _hideHudForOverlay = 0;

  /// Active TV dialogs opened via [_showTvDialog] (option lists, 播放信息).
  int _tvDialogOpen = 0;

  /// Saved bottom subtitle padding while the fullscreen HUD lifts subtitles.
  int? _savedSubtitlePaddingB;
  Timer? _autoHideTimer;
  Timer? _seekPreviewTimer;
  Timer? _seekCoalesceTimer;
  Timer? _longPressSpeedTimer;
  bool _selectKeyDown = false;
  bool _longPressSpeedActive = false;
  Duration? _pendingSeekTarget;
  Object? _pendingSeekSource;

  /// Bumped when pausing, swapping controllers, or disposing so an in-flight
  /// seek's `.whenComplete` cannot call `_pl.play()` and undo a pause
  /// (`M27.4`).
  int _seekPlayGeneration = 0;

  /// Saved HUD style, reloaded when the HUD opens (`HUD_STYLES.md` §6).
  late TvHudStyle _savedStyle = TvHudStyle.load();

  /// Temporary style previewed while `播控样式` is open (`M28.3`).
  TvHudStyle? _previewStyle;

  @override
  TvHudStyle get _style => _previewStyle ?? widget.debugStyle ?? _savedStyle;

  /// Virtual seek target and preview banner, held outside `setState` so each
  /// seek step rebuilds only the time bar and seek display (`M28.1`, from
  /// `M27.4`).
  final ValueNotifier<TvHudSeekState?> _seekState =
      ValueNotifier<TvHudSeekState?>(null);
  Duration? _virtualSeekTarget;
  Duration? _virtualSeekOrigin;

  /// The media [_virtualSeekTarget] is a place in. A held Right that reaches
  /// the end starts the next episode (播放顺序), and the old episode's end
  /// then seeked the new one to its end too, skipping it (`M19.16`, lead 1).
  Object? _virtualSeekSource;

  /// Upstream's `late dataSource`: a new one for each open, so a new
  /// episode or quality. `null` before the first.
  Object? get _currentSource {
    try {
      return _pl.dataSource;
    } catch (_) {
      return null;
    }
  }

  int _consecutiveSeekSteps = 0;
  DateTime? _lastSeekKeyTime;
  bool? _lastSeekForward;

  @override
  PlPlayerController get _pl => widget.plPlayerController;

  /// For upstream's `HeaderMixin` (its danmaku panel).
  @override
  PlPlayerController get plPlayerController => widget.plPlayerController;

  @override
  bool get _hasPlayer => _pl.videoPlayerController != null;

  @override
  bool get _isFullScreen => _pl.isFullScreen.value;

  bool get _canTriggerLongPressSpeed =>
      !_pl.isLive && _hasPlayer && _pl.playerStatus.isPlaying;

  void _startLongPressSpeed() {
    _longPressSpeedTimer?.cancel();
    _longPressSpeedTimer = null;
    if (_longPressSpeedActive || !_canTriggerLongPressSpeed) return;
    _longPressSpeedActive = true;
    _pl.setLongPressStatus(true);
  }

  void _cancelSelectHold() {
    _longPressSpeedTimer?.cancel();
    _longPressSpeedTimer = null;
    _selectKeyDown = false;
    if (_longPressSpeedActive) {
      _longPressSpeedActive = false;
      _pl.setLongPressStatus(false);
      // An open HUD waited for the hold; its 5 s start again now (`M27.3`).
      _resetAutoHideTimer();
    }
  }

  KeyEventResult _handleSelectKeyWithLongPressSpeed(
    KeyEvent event, {
    required VoidCallback onShortPress,
  }) {
    if (!_isSelectKey(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) {
      if (!_selectKeyDown) {
        _selectKeyDown = true;
        _longPressSpeedActive = false;
        _longPressSpeedTimer?.cancel();
        if (_canTriggerLongPressSpeed) {
          _longPressSpeedTimer = Timer(_kLongPressSpeedDelay, () {
            if (mounted && _selectKeyDown) {
              _startLongPressSpeed();
            }
          });
        }
      }
      return KeyEventResult.handled;
    }
    if (event is KeyRepeatEvent) {
      if (_selectKeyDown) {
        _startLongPressSpeed();
      }
      return KeyEventResult.handled;
    }
    if (event is KeyUpEvent) {
      if (!_selectKeyDown) {
        return KeyEventResult.ignored;
      }
      final bool wasLongPress = _longPressSpeedActive;
      _cancelSelectHold();
      if (!wasLongPress) {
        onShortPress();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  VideoDetailController? get _videoDetailCtr {
    if (widget.introController case final intro?) {
      try {
        return intro.videoDetailCtr;
      } catch (_) {}
    }
    final tag = PlPlayerController.playOwner?.tag;
    if (tag != null && Get.isRegistered<VideoDetailController>(tag: tag)) {
      return Get.find<VideoDetailController>(tag: tag);
    }
    return null;
  }

  @override
  LiveRoomController? get _liveRoomCtr {
    if (!_pl.isLive) return null;
    if (widget.debugLiveRoom case final LiveRoomController ctr?) return ctr;
    final tag = PlPlayerController.playOwner?.tag;
    if (tag != null && Get.isRegistered<LiveRoomController>(tag: tag)) {
      return Get.find<LiveRoomController>(tag: tag);
    }
    return null;
  }

  late final TvHudSeekPreview _seekPreview = TvHudSeekPreview()
    ..onMetadataReady = _onSeekPreviewMetadataReady;

  @override
  bool get _seekPreviewEnabled => _seekPreview.enabled;

  TvHudSeekPreview? get _activeSeekPreview =>
      (!_pl.isLive && !_isFileSource && _seekPreview.enabled)
      ? _seekPreview
      : null;

  void _onSeekPreviewMetadataReady() {
    if (mounted && _hudVisible && !_pl.isLive && !_isFileSource) {
      _seekPreview.warmAt(_pl.position.value);
    }
  }

  ({String? bvid, int? cid}) _currentVideoIds() {
    if (_pl.isLive || _isFileSource) return (bvid: null, cid: null);
    String? bvid;
    int? cid;
    try {
      final VideoDetailController? ctr = _videoDetailCtr;
      if (ctr != null) {
        try {
          bvid = ctr.bvid;
        } catch (_) {}
        try {
          cid = ctr.cid.value;
        } catch (_) {}
      }
    } catch (_) {}
    cid ??= _pl.cid;
    return (bvid: bvid, cid: cid);
  }

  void _syncSeekPreviewVideo() {
    final ids = _currentVideoIds();
    _seekPreview.attachVideo(bvid: ids.bvid, cid: ids.cid);
  }

  @override
  void _toggleSeekPreview() {
    final bool next = !_seekPreview.enabled;
    unawaited(TvHudSeekPreview.saveEnabled(next));
    final ids = _currentVideoIds();
    _seekPreview.setEnabled(next, bvid: ids.bvid, cid: ids.cid);
    if (next && _hudVisible) {
      _seekPreview.warmAt(_pl.position.value);
    }
    SmartDialog.showToast(next ? '已开启缩略图预览' : '已关闭缩略图预览');
    if (mounted) setState(() {});
  }

  /// `PlPlayerController.playerStatus` is a plain field that media_kit's
  /// `playing` stream updates after a toggle was requested, so the Play/Pause
  /// label can only be refreshed from this callback.
  void _onPlayerStatusChanged(PlayerStatus status) {
    _syncSeekPreviewVideo();
    if (mounted) setState(() {});
  }

  /// 降低画质 on ExoPlayer's failure screen (M17.10, item 6) and a fresh play
  /// link, for the player while this HUD's page is on top. A phone gets the
  /// same from `TvExoRecovery.page` (M20.4).
  @override
  late final TvExoRecovery _recovery = TvExoRecovery(
    player: () => _pl,
    video: () => _videoDetailCtr,
    live: () => _liveRoomCtr,
    lowerHere: () => _isFullScreen,
  );

  late final TvExoHudHooks _exoHooks = _recovery.hooks;

  @override
  void initState() {
    super.initState();
    TvExoPlayer.addHooks(_exoHooks);
    _bindFullScreenListener();
    _pl.addStatusLister(_onPlayerStatusChanged);
    _syncSeekPreviewVideo();
    // Suppress upstream touch controls when fullscreen or TV HUD is active
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _pl.showControls.value = false;
      _syncFocusForMode(_isFullScreen);
    });
  }

  @override
  void didUpdateWidget(TvPlayerHud oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plPlayerController != widget.plPlayerController) {
      _cancelSelectHold();
      _dropPendingSeek();
      _seekPlayGeneration++;
      _virtualSeekTarget = null;
      _virtualSeekOrigin = null;
      _virtualSeekSource = null;
      _fullScreenSub?.cancel();
      _bindFullScreenListener();
      oldWidget.plPlayerController.removeStatusLister(_onPlayerStatusChanged);
      _pl.addStatusLister(_onPlayerStatusChanged);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncSeekPreviewVideo();
    });
  }

  @override
  void dispose() {
    _resetSubtitleLift();
    TvPlayerHud._overlayOpen.value = false;
    TvExoPlayer.removeHooks(_exoHooks);
    _cancelSelectHold();
    _dropPendingSeek();
    _seekPlayGeneration++;
    _pl.removeStatusLister(_onPlayerStatusChanged);
    _fullScreenSub?.cancel();
    _autoHideTimer?.cancel();
    _seekPreviewTimer?.cancel();
    _virtualSeekTarget = null;
    _virtualSeekOrigin = null;
    _virtualSeekSource = null;
    _seekPreview.dispose();
    _seekState.dispose();
    _surfaceFocusNode.dispose();
    _timeBarFocusNode.dispose();
    _menuButtonFocusNode.dispose();
    for (final FocusNode node in _topRightNodes.values) {
      node.dispose();
    }
    for (final FocusNode node in _bottomNodes.values) {
      node.dispose();
    }
    _quickFullscreenFocusNode.dispose();
    super.dispose();
  }

  void _bindFullScreenListener() {
    _fullScreenSub = _pl.isFullScreen.listen((bool isFullScreen) {
      if (!mounted) return;
      if (isFullScreen) {
        _pl.showControls.value = false;
        _applySubtitleLift();
      } else {
        _resetSubtitleLift();
      }
      setState(() {});
      if (!_hudVisible) {
        _syncFocusForMode(
          isFullScreen,
          forceSplitScreenQuickFocus: !isFullScreen,
        );
      }
    });
  }

  @override
  void _syncFocusForMode(
    bool isFullScreen, {
    bool forceSplitScreenQuickFocus = false,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hudVisible) return;
      final ModalRoute<dynamic>? route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) return;
      if (isFullScreen) {
        if (_surfaceFocusNode.canRequestFocus) {
          _surfaceFocusNode.requestFocus();
        }
      } else {
        final FocusNode? primary = FocusManager.instance.primaryFocus;
        final bool shouldFocusQuickStrip =
            forceSplitScreenQuickFocus ||
            primary == null ||
            primary == _surfaceFocusNode ||
            primary is FocusScopeNode ||
            !(primary.context?.mounted ?? false);
        if (shouldFocusQuickStrip &&
            _quickFullscreenFocusNode.canRequestFocus) {
          _quickFullscreenFocusNode.requestFocus();
        }
      }
    });
  }

  void _syncOverlayOpen() {
    TvPlayerHud._overlayOpen.value = _hudVisible || _tvDialogOpen > 0;
  }

  void _applySubtitleLift() {
    if (!_hudVisible || !_isFullScreen || _pl.isLive) return;
    final VideoDetailController? ctr = _videoDetailCtr;
    if (ctr != null && ctr.vttSubtitlesIndex.value == 0) return;
    _savedSubtitlePaddingB ??= _pl.subtitlePaddingB;
    final int target = math.max(
      _savedSubtitlePaddingB!,
      _style.subtitleLiftPadding,
    );
    if (_pl.subtitlePaddingB != target) {
      _pl.subtitlePaddingB = target;
      _pl.updateSubtitleStyle();
    }
  }

  void _resetSubtitleLift() {
    final int? saved = _savedSubtitlePaddingB;
    if (saved == null) return;
    _savedSubtitlePaddingB = null;
    if (_pl.subtitlePaddingB != saved) {
      _pl.subtitlePaddingB = saved;
      _pl.updateSubtitleStyle();
    }
  }

  void _showHud() {
    _pl.showControls.value = false;
    if (!_hudVisible) {
      setState(() {
        _hudVisible = true;
        _savedStyle = TvHudStyle.load();
        _groups.value = TvHudGroups.load(live: _pl.isLive);
      });
      _syncOverlayOpen();
      _applySubtitleLift();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _hudVisible) _focusFirstControl();
      });
    }
    _syncSeekPreviewVideo();
    if (_hudVisible && !_pl.isLive && !_isFileSource) {
      _seekPreview.warmAt(_pl.position.value);
    }
    _resetAutoHideTimer();
  }

  /// Focus on the time bar; in a live room, which has none, on the bottom
  /// row's first button; with an empty bottom row, on `⋮`.
  void _focusFirstControl() {
    for (final FocusNode? node in [
      _timeBarFocusNode,
      _firstBottomNode,
      _menuButtonFocusNode,
    ]) {
      if (node?.context != null && node!.canRequestFocus) {
        node.requestFocus();
        return;
      }
    }
  }

  /// The focus nodes of the group that shows [actions], kept in [nodes], with
  /// the nodes of the buttons that are gone dropped.
  ///
  /// A button that goes while it has focus passes it on once its widget is
  /// gone: 下个视频 to 下集, when the video it opened has parts or a 合集, and
  /// any other to the control the HUD opens on. The first button of the row
  /// used to take it, which was 上集 there: a second Select went back an
  /// episode (`M27.3`).
  Map<String, FocusNode> _syncFocusNodes(
    Map<String, FocusNode> nodes,
    List<TvHudAction> actions,
  ) {
    final Set<String> ids = {for (final a in actions) a.buttonId};
    final List<String> gone = [
      for (final String id in nodes.keys)
        if (!ids.contains(id)) id,
    ];
    for (final String id in gone) {
      final FocusNode node = nodes.remove(id)!;
      final bool hadFocus = node.hasFocus;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        node.dispose();
        if (!hadFocus || !mounted || !_hudVisible || _openOverHud > 0) return;
        final FocusNode? next = id == 'episodes.nextVideo'
            ? nodes['episodes.next']
            : null;
        if (next?.context != null && next!.canRequestFocus) {
          next.requestFocus();
        } else {
          _focusFirstControl();
        }
      });
    }
    for (final String id in ids) {
      nodes[id] ??= FocusNode(debugLabel: 'TvHud:$id');
    }
    return nodes;
  }

  /// Puts focus back on the `⋮` button once the menu or the editor has closed
  /// over a HUD that's still open.
  void _returnToMenuButton() {
    if (!mounted || !_hudVisible || _openOverHud > 0) return;
    _resetAutoHideTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _hudVisible && _menuButtonFocusNode.canRequestFocus) {
        _menuButtonFocusNode.requestFocus();
      }
    });
    // Ensure a frame is scheduled so the callback runs even on a still screen
    // (or when `route.completed` resolves after the last transition frame).
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Opens a dialog over the HUD (the `⋮` menu, the editor, or `播控样式`) and
  /// pauses the HUD's auto-hide while it's open. [onResult] runs as soon as the
  /// dialog is popped; focus goes back to `⋮` once its route has finished
  /// closing, since the route below restores its own last focus at that point.
  ///
  /// When [hideHudWhileOpen] is true, the resting HUD stays mounted at
  /// `Opacity(0.0)` so painting is skipped cleanly without replaying the
  /// entrance animation on close or losing `_menuButtonFocusNode`.
  Future<void> _showOverHud<T>(
    WidgetBuilder builder, {
    ValueChanged<T?>? onResult,
    Color? barrierColor = const Color(0x55000000),
    bool hideHudWhileOpen = false,
  }) async {
    _openOverHud++;
    _autoHideTimer?.cancel();
    if (hideHudWhileOpen) {
      setState(() => _hideHudForOverlay++);
    }
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    final DialogRoute<T> route = DialogRoute<T>(
      context: context,
      builder: builder,
      barrierColor: barrierColor,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
    );
    final T? result;
    try {
      result = await navigator.push(route);
    } finally {
      _openOverHud--;
      if (hideHudWhileOpen) {
        _hideHudForOverlay--;
        if (mounted) {
          setState(() {});
        }
      }
    }
    if (!mounted) return;
    onResult?.call(result);
    await route.completed;
    _returnToMenuButton();
  }

  Future<void> _openMenu() => _showOverHud<TvHudAction>(
    (_) {
      final TvHudStyle style = _style;
      return TvOwnFocusHighlight(
        enabled: style.showsOwnFocus,
        child: _TvHudMenuPanel(
          style: style,
          source: this,
          tripleAnimation:
              widget.introController?.tripleAnimation ??
              kAlwaysDismissedAnimation,
        ),
      );
    },
    hideHudWhileOpen: true,
    onResult: (TvHudAction? chosen) {
      if (chosen == null) return;
      _resetAutoHideTimer();
      chosen.onPressed();
    },
  );

  @override
  Future<void> _openEditor() => _showOverHud<void>(
    (_) {
      final TvHudStyle style = _style;
      return TvOwnFocusHighlight(
        enabled: style.showsOwnFocus,
        child: _TvHudEditor(
          style: style,
          initial: TvHudGroups.load(live: _pl.isLive),
          onChanged: (TvHudGroups groups) => groups.store(),
        ),
      );
    },
    hideHudWhileOpen: true,
    onResult: (_) =>
        setState(() => _groups.value = TvHudGroups.load(live: _pl.isLive)),
  );

  @override
  Future<void> _openStylePicker() async {
    final TvHudStyle original = _style;
    await _showOverHud<TvHudStyle>(
      barrierColor: Colors.transparent,
      hideHudWhileOpen: false,
      (_) => _TvHudStylePicker(
        initial: original,
        onPreview: (TvHudStyle style) {
          if (!mounted) return;
          setState(() => _previewStyle = style);
          _applySubtitleLift();
        },
      ),
      onResult: (TvHudStyle? chosen) {
        if (chosen != null) {
          try {
            unawaited(GStorage.setting.put(TvHudStyle.styleKey, chosen.id));
          } catch (_) {}
          setState(() {
            _savedStyle = chosen;
            _previewStyle = null;
          });
          _applySubtitleLift();
        } else if (_previewStyle != null) {
          setState(() => _previewStyle = null);
          _applySubtitleLift();
        }
      },
    );
  }

  @override
  void _hideHud({bool restoreFocus = true}) {
    _cancelSelectHold();
    // The 点赞 pill goes with the HUD, still focused, so its own focus loss
    // never runs (`F5`).
    _cancelTripleHold();
    // After the holds: the end of one starts the timer again.
    _autoHideTimer?.cancel();
    _virtualSeekTarget = null;
    _virtualSeekOrigin = null;
    _flushPendingSeek(playAfter: true);
    _resetSubtitleLift();
    if (_hudVisible && mounted) {
      setState(() {
        _hudVisible = false;
      });
      _syncOverlayOpen();
      if (restoreFocus) {
        _syncFocusForMode(_isFullScreen, forceSplitScreenQuickFocus: true);
      }
    }
  }

  @override
  void _cancelAutoHideTimer() => _autoHideTimer?.cancel();

  /// What keeps an open HUD open past its 5 s: the `⋮` menu or the editor
  /// over it, a 点赞 hold, or a 3x hold. The end of each calls
  /// [_resetAutoHideTimer], or the HUD would stay until the next key.
  bool get _keepsHudOpen =>
      _openOverHud > 0 || _pl.tripling || _longPressSpeedActive;

  /// Starts an open HUD's 5 s again, and does nothing with the HUD hidden: a
  /// key's release can still reach a button before the frame that takes it
  /// away, and a timer started then would drop a press or a held seek that
  /// began after it.
  @override
  void _resetAutoHideTimer() {
    _autoHideTimer?.cancel();
    if (!_hudVisible || _keepsHudOpen) return;
    _autoHideTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && !_keepsHudOpen) _hideHud();
    });
  }

  bool _isMenuKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.contextMenu ||
        key == LogicalKeyboardKey.info ||
        key == LogicalKeyboardKey.settings ||
        key == LogicalKeyboardKey.keyM;
  }

  bool _isOncePerPressKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.mediaPlay ||
        key == LogicalKeyboardKey.mediaPause ||
        key == LogicalKeyboardKey.mediaTrackNext ||
        key == LogicalKeyboardKey.mediaTrackPrevious;
  }

  bool _isSeekKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.mediaFastForward ||
        key == LogicalKeyboardKey.mediaRewind;
  }

  void _dropPendingSeek() {
    _seekCoalesceTimer?.cancel();
    _seekCoalesceTimer = null;
    _pendingSeekTarget = null;
    _pendingSeekSource = null;
  }

  void _flushPendingSeek({required bool playAfter}) {
    final Duration? target = _pendingSeekTarget;
    final Object? source = _pendingSeekSource;
    _dropPendingSeek();
    if (target == null) return;
    if (!identical(source, _currentSource)) return;
    if (_pl.isLive || !_hasPlayer) return;
    _dispatchSeek(target, playAfter: playAfter);
  }

  void _onSeekCoalesceTimer() {
    final Duration? target = _pendingSeekTarget;
    final Object? source = _pendingSeekSource;
    _pendingSeekTarget = null;
    _pendingSeekSource = null;
    if (target == null ||
        !identical(source, _currentSource) ||
        _pl.isLive ||
        !_hasPlayer) {
      _seekCoalesceTimer = null;
      return;
    }
    _dispatchSeek(target, playAfter: true);
    _seekCoalesceTimer = Timer(_kSeekCoalesceInterval, _onSeekCoalesceTimer);
  }

  void _dispatchSeek(Duration target, {required bool playAfter}) {
    // Not upstream's `onForwardBackward`: it clamps to the player's length,
    // which a new media resets to 0, so a seek while a video opened went to
    // 0:00 and the resume point was lost (`F7`).
    // It plays after the seek, unless the seek ended the video: one into a
    // Hi-Res FLAC video's last seconds ends it at once (`M19.16`, lead 2),
    // and play after the end starts it again from 0:00.
    final int playGen = _seekPlayGeneration;
    final Object? source = _currentSource;
    _pl.seekTo(target).whenComplete(() {
      if (!playAfter || !mounted) return;
      if (_seekPlayGeneration != playGen) return;
      if (!identical(_currentSource, source)) return;
      if (_pl.videoPlayerController?.state.completed != true) _pl.play();
    });
  }

  void _togglePlayPause() {
    _virtualSeekTarget = null;
    if (_pl.playerStatus.isPlaying) {
      _seekPlayGeneration++;
    }
    // Seek only here: when resuming, onDoubleTapCenter() below starts
    // playback; when pausing, playing after the seek would undo it (`M27.4`).
    _flushPendingSeek(playAfter: false);
    if (_pl.isLive || (widget.canPlay?.call() ?? true)) {
      if (_hasPlayer) {
        // No setState here: the player reports its new state later and
        // _onPlayerStatusChanged rebuilds the label then.
        _pl.onDoubleTapCenter();
      }
    }
  }

  // `playerStatus` only changes once media_kit reports the new state, so a
  // toggle chosen from it is not idempotent: a second Pause inside that gap (or
  // a duplicate HDMI-CEC event) would resume. play() and pause() are.
  void _play() {
    _virtualSeekTarget = null;
    if (!_hasPlayer || !(_pl.isLive || (widget.canPlay?.call() ?? true))) {
      _dropPendingSeek();
      return;
    }
    _flushPendingSeek(playAfter: false);
    if (_pl.playerStatus.isCompleted) {
      // Restarts from the beginning, like the Play/Pause pill does.
      _pl.onDoubleTapCenter();
    } else {
      _pl.play();
    }
  }

  void _pause() {
    _seekPlayGeneration++;
    _virtualSeekTarget = null;
    _flushPendingSeek(playAfter: false);
    if (_hasPlayer) _pl.pause();
  }

  void _seekRelative({required bool forward}) {
    if (_pl.isLive || !_hasPlayer) return;
    final Object? source = _currentSource;
    final bool sourceChanged =
        (_virtualSeekTarget != null &&
            !identical(_virtualSeekSource, source)) ||
        (_pendingSeekTarget != null && !identical(_pendingSeekSource, source));
    if (sourceChanged) {
      _dropPendingSeek();
    }
    // The binding's sampling clock is the real clock in release builds and the
    // fake clock in tests, so key cadence can be driven with pump().
    final now = WidgetsBinding.instance.samplingClock.now();
    if (!sourceChanged &&
        _lastSeekKeyTime != null &&
        now.difference(_lastSeekKeyTime!) < const Duration(milliseconds: 450)) {
      // Reversing direction restarts the acceleration but keeps the virtual
      // target: the next step goes back from where the last one pointed, not
      // from the decoder position, which still lags behind it.
      _consecutiveSeekSteps = _lastSeekForward == forward
          ? math.min(_consecutiveSeekSteps + 1, 12)
          : 1;
    } else {
      _consecutiveSeekSteps = 1;
      _virtualSeekTarget = null;
      _virtualSeekOrigin = null;
    }
    _lastSeekKeyTime = now;
    _lastSeekForward = forward;

    final int baseSec = _pl.fastForBackwardDuration.inSeconds.clamp(5, 30);
    final int multiplier = _consecutiveSeekSteps >= 6
        ? 3
        : _consecutiveSeekSteps >= 3
        ? 2
        : 1;
    final delta = Duration(
      seconds: (forward ? 1 : -1) * baseSec * multiplier,
    );

    final state = _pl.videoPlayerController!.state;
    final totalDuration = state.duration.inSeconds > 0
        ? state.duration
        : Duration(seconds: _pl.duration.value);
    final Duration? activeVirtual = identical(_virtualSeekSource, source)
        ? _virtualSeekTarget
        : null;
    if (activeVirtual == null) {
      _virtualSeekOrigin = state.position;
    }
    final startPos = activeVirtual ?? state.position;
    // With no length known yet (a video still opening), only 0 bounds it:
    // the player keeps a seek past the end for when it knows (`F7`).
    final int endMs = totalDuration.inMilliseconds;
    final int rawMs = (startPos + delta).inMilliseconds;
    final int targetMs = endMs > 0
        ? rawMs.clamp(0, endMs).toInt()
        : math.max(0, rawMs);
    final target = Duration(milliseconds: targetMs);
    _virtualSeekTarget = target;
    _virtualSeekSource = source;
    _syncSeekPreviewVideo();
    _seekPreview.onSeek(target.inSeconds);

    // Send the first seek immediately; repeats inside the 280 ms window only
    // update the preview and coalesce into the next tick or exit flush
    // (`M27.4`).
    if (_seekCoalesceTimer == null) {
      _dispatchSeek(target, playAfter: true);
      _seekCoalesceTimer = Timer(_kSeekCoalesceInterval, _onSeekCoalesceTimer);
    } else {
      _pendingSeekTarget = target;
      _pendingSeekSource = source;
    }

    final posStr = DurationUtils.formatDuration(target.inSeconds);
    final durStr = DurationUtils.formatDuration(totalDuration.inSeconds);
    final Duration? origin = _virtualSeekOrigin;
    _seekState.value = TvHudSeekState(
      target: target,
      duration: totalDuration,
      forward: forward,
      text: '$posStr / $durStr',
      delta: origin == null ? null : target - origin,
    );
    _seekPreviewTimer?.cancel();
    _seekPreviewTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) {
        _virtualSeekTarget = null;
        _virtualSeekOrigin = null;
        _seekState.value = null;
      }
    });
  }

  /// The Back (or Escape) key whose press the HUD took, so its repeats and
  /// its release are swallowed too and Android never turns it into a Back.
  LogicalKeyboardKey? _swallowedBack;

  /// Back (or Escape) handled as a key, before Android turns it into a pop.
  ///
  /// A pop can't do this: Flutter calls every pop entry of the route when one
  /// refuses a pop, and upstream's video and live pages have their own
  /// (`PlPlayerController.onPopInvokedWithResult`), which leaves fullscreen,
  /// or in split view leaves the page (`Get.back()`), on the same press.
  ///
  /// * With the HUD shown, Back only hides it.
  /// * With the HUD hidden in a fullscreen live room, Back closes a SuperChat
  ///   card that's on screen (`LiveRoomController.fsSC`, upstream's touch
  ///   `×`) instead of leaving fullscreen (`M15.2`).
  ///
  /// Otherwise the keys are left alone, and Back reaches the route as before.
  KeyEventResult? _handleBackKey(KeyEvent event) {
    final LogicalKeyboardKey key = event.logicalKey;
    if (key != LogicalKeyboardKey.goBack &&
        key != LogicalKeyboardKey.browserBack &&
        key != LogicalKeyboardKey.escape) {
      return null;
    }
    if (event is KeyUpEvent) {
      if (_swallowedBack == key) {
        _swallowedBack = null;
        return KeyEventResult.handled;
      }
      return null;
    }
    if (event is KeyRepeatEvent) {
      return _swallowedBack == key ? KeyEventResult.handled : null;
    }
    // A new press: one taken earlier whose release landed elsewhere no longer
    // swallows this one's release (`N14`).
    _swallowedBack = null;
    if (_hudVisible) {
      _hideHud();
      _swallowedBack = key;
      return KeyEventResult.handled;
    }
    if (!_isFullScreen) return null;
    final LiveRoomController? liveCtr = _liveRoomCtr;
    if (liveCtr == null || liveCtr.fsSC.value == null) return null;
    liveCtr.fsSC.value = null;
    _swallowedBack = key;
    return KeyEventResult.handled;
  }

  KeyEventResult _handleRootKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;

    // Any other key ends a 点赞 hold (`F5`); Select is the hold itself.
    if (event is KeyDownEvent && !_isSelectKey(key)) _cancelTripleHold();

    if (_handleBackKey(event) case final KeyEventResult result) {
      return result;
    }

    // Any key keeps an open HUD open, a held seek key too (`M27.3`). Back and
    // Escape close it: [_handleBackKey].
    _resetAutoHideTimer();

    // Held, they repeat, as the arrows do in fullscreen (`N14`).
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      if (key == LogicalKeyboardKey.mediaFastForward) {
        _seekRelative(forward: true);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.mediaRewind) {
        _seekRelative(forward: false);
        return KeyEventResult.handled;
      }
    }
    if (event is KeyUpEvent && _isSeekKey(key)) {
      if (key == LogicalKeyboardKey.mediaFastForward ||
          key == LogicalKeyboardKey.mediaRewind) {
        _flushPendingSeek(playAfter: true);
        return KeyEventResult.handled;
      }
      if (_pendingSeekTarget != null || _seekCoalesceTimer != null) {
        _flushPendingSeek(playAfter: true);
      }
      if (!_hudVisible && _isFullScreen) {
        return KeyEventResult.handled;
      }
    }

    // The other media keys act once however long they're held. A repeat left
    // to Android goes to the media session, which toggles playback, or skips
    // an episode, on each one (`M27.3`). The first press is as it was: below,
    // or for Next and Previous the media session's.
    if (event is KeyRepeatEvent && _isOncePerPressKey(key)) {
      return KeyEventResult.handled;
    }

    // Media transport keys work anywhere on the player page
    if (event is KeyDownEvent) {
      // Remotes and HDMI-CEC may send dedicated Play / Pause keys: those must
      // be idempotent, only PlayPause toggles.
      if (key == LogicalKeyboardKey.mediaPlayPause) {
        _togglePlayPause();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.mediaPlay) {
        _play();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.mediaPause) {
        _pause();
        return KeyEventResult.handled;
      }
      if (_isMenuKey(key)) {
        if (_hudVisible) {
          _hideHud();
        } else {
          _showHud();
        }
        return KeyEventResult.handled;
      }
    }

    // A Back the HUD doesn't take ([_handleBackKey]) goes on to Android,
    // which turns it into a pop of the route.
    if (key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      return KeyEventResult.ignored;
    }

    if (_hudVisible) {
      // Let FocusScope inside the HUD handle directional navigation & select
      return KeyEventResult.ignored;
    }

    // In split-screen mode (!isFullScreen) with HUD closed:
    // Do NOT intercept arrow keys or select keys so TvFocusTraversalPolicy
    // can freely navigate the entire VideoDetailPage / LiveRoomPage!
    if (!_isFullScreen) {
      return KeyEventResult.ignored;
    }

    // Fullscreen mode with HUD closed:
    _pl.showControls.value = false;
    if (_isSelectKey(key)) {
      return _handleSelectKeyWithLongPressSpeed(
        event,
        onShortPress: () {
          if (_answerPrompt()) return;
          _togglePlayPause();
          _showHud();
        },
      );
    }

    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      if (key == LogicalKeyboardKey.arrowLeft) {
        _seekRelative(forward: false);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowRight) {
        _seekRelative(forward: true);
        return KeyEventResult.handled;
      }
    }

    if (event is KeyDownEvent) {
      if (key == LogicalKeyboardKey.escape) {
        _pl.triggerFullScreen(status: false);
        return KeyEventResult.handled;
      }
      // ExoPlayer's failure screen: Down plays the next quality that can
      // (M17.10); Select retries, as above.
      if (key == LogicalKeyboardKey.arrowDown) {
        if (_exoHooks.lowerQuality() case final lower?) {
          lower.run();
          return KeyEventResult.handled;
        }
      }
      if (key == LogicalKeyboardKey.arrowUp ||
          key == LogicalKeyboardKey.arrowDown) {
        _showHud();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  /// 互动视频 at a branch point (`F11`): upstream shows the choices as
  /// buttons over the player, which fullscreen keeps out of focus, so Select
  /// there replayed the segment. Select offers them as a list instead, and a
  /// pick does what upstream's button does. Returns whether there were any.
  bool _offerSteinChoices() {
    final VideoDetailController? ctr = _videoDetailCtr;
    final CommonIntroController? intro = widget.introController;
    if (ctr == null ||
        intro is! UgcIntroController ||
        !ctr.showSteinEdgeInfo.value) {
      return false;
    }
    final List<Choice>? choices =
        ctr.steinEdgeInfo?.edges?.questions?.firstOrNull?.choices;
    if (choices == null || choices.isEmpty) return false;
    _showTvDialog((BuildContext dialogContext) {
      return _TvOptionListDialog(
        style: _style,
        title: '选择分支',
        items: [
          for (final Choice choice in choices)
            _TvDialogOptionItem(
              title: choice.option ?? '',
              selected: false,
              onSelect: () {
                Navigator.of(dialogContext).pop();
                intro.onChangeEpisode(choice, isStein: true);
                ctr.getSteinEdgeInfo(choice.id);
              },
            ),
        ],
      );
    });
    return true;
  }

  /// Select with the HUD hidden answers the oldest of upstream's prompts at
  /// the player's bottom left, as Enter does on a keyboard: a 手动跳过 segment
  /// (upstream's `onSkipSegment`), or `上次看到第XP，点击跳转`, which upstream
  /// only opens by touch and `onSkipSegment` leaves alone. Returns whether
  /// there was one.
  bool _answerPrompt() {
    if (_offerSteinChoices()) return true;
    if (widget.onSkipSegment?.call() ?? false) return true;
    final VideoDetailController? ctr = _videoDetailCtr;
    if (ctr == null) return false;
    try {
      if (ctr.listData.lastOrNull case final int index) {
        if (widget.introController case final UgcIntroController intro) {
          final List<Part>? pages = intro.videoDetail.value.pages;
          if (pages != null && index >= 0 && index < pages.length) {
            intro.onChangeEpisode(pages[index]);
            SmartDialog.showToast('已跳至第${index + 1}P');
          }
        }
        ctr.onRemoveItem(ctr.listData.indexOf(index), index);
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// Reads only observables for what can change while the HUD is open (the
  /// episode's cid, the video's detail, a live room's title), so the `Obx`
  /// around the title follows them (`N13`).
  String _resolveTitle() {
    final int? cid = _videoDetailCtr?.cid.value ?? _pl.cid;
    if (_pl.isLive) {
      final liveTitle = _liveRoomCtr?.title.value;
      if (liveTitle != null && liveTitle.isNotEmpty) return liveTitle;
      return '直播间';
    }
    return TvTouchPlayer.fullTitle(widget.introController, cid);
  }

  @override
  List<({String label, BaseEpisodeItem item, bool isCurrent})>
  _collectEpisodes() {
    final result = <({String label, BaseEpisodeItem item, bool isCurrent})>[];
    final currentCid = _videoDetailCtr?.cid.value ?? _pl.cid;
    if (widget.introController case final PgcIntroController pgcCtr) {
      final episodes = pgcCtr.pgcItem.episodes;
      if (episodes != null) {
        for (var i = 0; i < episodes.length; i++) {
          final pgc_ep.EpisodeItem ep = episodes[i];
          final title =
              ep.showTitle ?? ep.longTitle ?? ep.title ?? '第${i + 1}话';
          final badge = (ep.badge != null && ep.badge!.isNotEmpty)
              ? ' [${ep.badge}]'
              : '';
          result.add((
            label: '$title$badge',
            item: ep,
            isCurrent: ep.cid == currentCid,
          ));
        }
      }
    } else if (widget.introController case final UgcIntroController ugcCtr) {
      final detail = ugcCtr.videoDetail.value;
      final pages = detail.pages;
      if (pages != null && pages.length > 1) {
        for (var i = 0; i < pages.length; i++) {
          final Part p = pages[i];
          final pNum = p.page ?? (i + 1);
          result.add((
            label: 'P$pNum  ${p.part ?? ''}',
            item: p,
            isCurrent: p.cid == currentCid,
          ));
        }
      } else if (_isPlayAll) {
        // 播放全部 (`F14`): the list, which upstream's `nextPlay` and
        // `prevPlay` follow after a video's parts and before its season, and
        // where they find the current entry by its cid.
        for (final MediaListItemModel item in _videoDetailCtr!.mediaList) {
          result.add((
            label: item.title ?? item.bvid ?? '视频',
            item: item,
            isCurrent: item.cid == currentCid,
          ));
        }
      } else if (detail.ugcSeason?.sections case final sections?
          when sections.isNotEmpty) {
        for (final section in sections) {
          final eps = section.episodes;
          if (eps == null) continue;
          for (final ep in eps) {
            result.add((
              label: ep.title ?? ep.page?.part ?? '剧集',
              item: ep,
              isCurrent: ep.cid == currentCid || ep.bvid == ugcCtr.bvid,
            ));
          }
        }
      }
    }
    return result;
  }

  /// A dialog over the player, with the HUD hidden and focus put back on
  /// the player after it closes. Returns what the dialog popped with.
  @override
  Future<T?> _showTvDialog<T>(
    Widget Function(BuildContext) builder, {
    bool options = true,
  }) async {
    _hideHud(restoreFocus: false);
    _tvDialogOpen++;
    _syncOverlayOpen();
    final T? result;
    try {
      result = await showDialog<T>(
        context: context,
        barrierColor: options && _style.usesOptionGrid
            ? Colors.transparent
            : null,
        builder: builder,
      );
    } finally {
      _tvDialogOpen--;
      _syncOverlayOpen();
    }
    if (mounted) {
      _syncFocusForMode(_isFullScreen, forceSplitScreenQuickFocus: true);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final isFullScreen = _isFullScreen;
    final TvHudStyle style = _style;
    final TvHudColors colors = style.colorsFor(context);
    return PopScope(
      canPop: !_hudVisible,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _hudVisible) {
          _hideHud();
        }
      },
      child: Focus(
        focusNode: _surfaceFocusNode,
        autofocus: isFullScreen,
        skipTraversal: !isFullScreen || _hudVisible,
        onFocusChange: (hasFocus) {
          if (!hasFocus) {
            _cancelSelectHold();
            // The release of a Back taken here can't arrive here now (`N14`).
            _swallowedBack = null;
          }
        },
        onKeyEvent: _handleRootKeyEvent,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            ExcludeFocus(
              excluding: isFullScreen || _hudVisible,
              child: widget.child,
            ),
            // Split-screen quick control strip so D-pad users can enter
            // fullscreen, play/pause, or navigate down the page.
            if (!isFullScreen && !_hudVisible)
              _buildSplitScreenQuickStrip(style, colors),
            // Centered OSD seek preview banner, driven by `_seekState` so seek
            // steps never rebuild the rest of the HUD (`M28.1`, from `M27.4`).
            // Styles that draw the seek pill on the time bar hide the center
            // banner while the bar is visible (`HUD_STYLES.md` §3.3).
            if (!(_hudVisible && !_pl.isLive && style.showsSeekOnBar))
              ValueListenableBuilder<TvHudSeekState?>(
                valueListenable: _seekState,
                builder: (context, TvHudSeekState? seek, _) => seek == null
                    ? const SizedBox.shrink()
                    : style.buildSeekDisplay(
                        context,
                        colors,
                        seek,
                        seekPreview: _activeSeekPreview,
                      ),
              ),
            // Full 10-foot TV HUD overlay
            if (_hudVisible) _buildFullHudOverlay(style, colors),
          ],
        ),
      ),
    );
  }

  bool get _isPlaying => _pl.playerStatus.isPlaying;

  void _enterFullScreen() {
    if (!_pl.isLive && !(widget.canPlay?.call() ?? true)) {
      return;
    }
    _pl.triggerFullScreen(status: true);
  }

  Widget _buildSplitScreenQuickStrip(TvHudStyle style, TvHudColors colors) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final bool playing = _isPlaying;
    return TvOwnFocusHighlight(
      enabled: style.showsOwnFocus,
      child: style.buildQuickStrip(
        context,
        colors,
        topPadding: topPadding,
        children: [
          _TvHudPillButton(
            key: TvPlayerHud.quickFullscreenKey,
            surface: TvHudButtonSurface.quick,
            style: style,
            focusNode: _quickFullscreenFocusNode,
            autofocus: true,
            compact: true,
            iconOnly: true,
            icon: Icons.fullscreen_rounded,
            label: '全屏',
            onKeyEvent: (_, event) => _handleSelectKeyWithLongPressSpeed(
              event,
              onShortPress: _enterFullScreen,
            ),
            onFocusLost: _cancelSelectHold,
            onPressed: _enterFullScreen,
          ),
          _TvHudPillButton(
            key: TvPlayerHud.quickPlayPauseKey,
            surface: TvHudButtonSurface.quick,
            style: style,
            compact: true,
            iconOnly: true,
            icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            label: playing ? '暂停' : '播放',
            onKeyEvent: (_, event) => _handleSelectKeyWithLongPressSpeed(
              event,
              onShortPress: _togglePlayPause,
            ),
            onFocusLost: _cancelSelectHold,
            onPressed: _togglePlayPause,
          ),
          if (_liveRoomCtr case final LiveRoomController liveCtr?)
            _buildQuickSuperChat(liveCtr, style),
        ],
      ),
    );
  }

  /// The Quick Strip's third button in a live room with SuperChat on: the
  /// 醒目留言 entry, which switches the chat area between the chat and the
  /// SuperChat list (`M15.2`). Nothing where that entry is unavailable.
  Widget _buildQuickSuperChat(LiveRoomController liveCtr, TvHudStyle style) {
    return Obx(() {
      // Read for Obx: the label follows the page and the list's length.
      liveCtr.pageIndex.value;
      liveCtr.superChatMsg.length;
      final TvHudAction? action = resolveAction(
        TvHudActionId.superChat,
      ).firstOrNull;
      if (action == null) return const SizedBox.shrink();
      return _TvHudPillButton(
        key: TvPlayerHud.quickSuperChatKey,
        surface: TvHudButtonSurface.quick,
        style: style,
        compact: true,
        iconOnly: true,
        icon: action.icon,
        label: action.name,
        value: action.value,
        labelFormat: action.labelFormat,
        active: action.active,
        onPressed: action.onPressed,
      );
    });
  }

  Widget _buildActionButton(
    TvHudAction action, {
    required TvHudStyle style,
    required bool iconOnly,
    bool compact = false,
    bool labelAbove = false,
    FocusNode? focusNode,
  }) {
    if (action.onHoldStart != null && action.onHoldEnd != null) {
      final Animation<double>? tripleAnimation =
          widget.introController?.tripleAnimation;
      return _TvTripleLikePill(
        key: action.key,
        style: style,
        focusNode: focusNode,
        compact: compact,
        iconOnly: iconOnly,
        labelAbove: labelAbove,
        icon: action.icon,
        label: action.name,
        value: action.value,
        labelFormat: action.labelFormat,
        active: action.active,
        tripleAnimation: tripleAnimation ?? kAlwaysDismissedAnimation,
        onStartTriple: action.onHoldStart!,
        onCancelTriple: action.onHoldEnd!,
      );
    }
    return _TvHudPillButton(
      key: action.key,
      style: style,
      focusNode: focusNode,
      compact: compact,
      iconOnly: iconOnly,
      labelAbove: labelAbove,
      icon: action.icon,
      label: action.name,
      value: action.value,
      labelFormat: action.labelFormat,
      active: action.active,
      dimmed: action.dimmed,
      onPressed: () {
        _resetAutoHideTimer();
        action.onPressed();
      },
    );
  }

  /// The time bar's keys, as with the HUD hidden: Select plays and pauses,
  /// holding it gives 3x speed, Left and Right seek. Up and Down navigate.
  KeyEventResult _handleTimeBarKey(FocusNode node, KeyEvent event) {
    // The keys taken here never reach [_handleRootKeyEvent].
    _resetAutoHideTimer();
    final key = event.logicalKey;
    if (_isSelectKey(key)) {
      return _handleSelectKeyWithLongPressSpeed(
        event,
        onShortPress: _togglePlayPause,
      );
    }
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      if (key == LogicalKeyboardKey.arrowLeft ||
          key == LogicalKeyboardKey.arrowRight) {
        _seekRelative(forward: key == LogicalKeyboardKey.arrowRight);
        return KeyEventResult.handled;
      }
    }
    if (event is KeyUpEvent &&
        (key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowRight)) {
      _flushPendingSeek(playAfter: true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// The line under a live room's title: the streamer, the viewer count and
  /// the 高能观众 count, as upstream's fullscreen header shows them; `null`
  /// until any of them has loaded.
  static String? _liveInfoLine(LiveRoomController liveCtr) {
    final String? upName =
        liveCtr.roomInfoH5.value?.anchorInfo?.baseInfo?.uname;
    final String? watched = liveCtr.watchedShow.value;
    final String? online = liveCtr.onlineCount.value;
    final List<String> parts = [
      if (upName != null && upName.isNotEmpty) upName,
      if (watched != null && watched.isNotEmpty) watched,
      if (online != null && online.isNotEmpty) '高能观众($online)',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  Widget _buildTitle(TvHudStyle style, TvHudColors colors) =>
      // Up to three lines; `…` only when three can't hold it.
      // `_groups` is always there for the `Obx` to listen to, on a
      // page with nothing else observable.
      Obx(() {
        _groups.value;
        return Text(
          _resolveTitle(),
          key: TvPlayerHud.titleKey,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: style.titleStyle(colors),
        );
      });

  Widget? _buildSubtitle(TvHudStyle style, TvHudColors colors) {
    final intro = widget.introController;
    final bool hasViewers = intro != null && intro.isShowOnlineTotal;
    final LiveRoomController? liveCtr = _liveRoomCtr;
    if (liveCtr != null) {
      return Obx(() {
        final String? line = _liveInfoLine(liveCtr);
        if (line == null) return const SizedBox.shrink();
        return Text(
          line,
          key: TvPlayerHud.viewersKey,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.subtitleStyle(colors),
        );
      });
    }
    if (hasViewers) {
      return Obx(
        () => Text(
          '${intro.total.value}人正在看',
          key: TvPlayerHud.viewersKey,
          style: style.subtitleStyle(colors),
        ),
      );
    }
    return null;
  }

  /// The top-right group: rows of [TvHudGroups.topRightRowSize] buttons,
  /// aligned right, with `⋮` taking the first row's last place (the user,
  /// 2026-11-07). The episode entry stands for up to three buttons, so a
  /// full group can spill into a fourth row.
  Widget _buildTopRightGroup(TvHudStyle style) {
    final List<TvHudAction> actions = [
      for (final TvHudActionId id in _groups.value.topRight)
        ...resolveAction(id),
    ];
    final Map<String, FocusNode> nodes = _syncFocusNodes(
      _topRightNodes,
      actions,
    );
    final List<Widget> buttons = [
      for (final TvHudAction action in actions)
        _buildActionButton(
          action,
          style: style,
          iconOnly: true,
          compact: true,
          focusNode: nodes[action.buttonId],
        ),
    ];
    const int rowSize = TvHudGroups.topRightRowSize;
    final List<List<Widget>> rows = [
      [
        ...buttons.take(rowSize - 1),
        _TvHudPillButton(
          key: TvPlayerHud.menuButtonKey,
          style: style,
          focusNode: _menuButtonFocusNode,
          compact: true,
          iconOnly: true,
          icon: Icons.more_vert_rounded,
          label: '更多',
          onPressed: _openMenu,
        ),
      ],
      for (int i = rowSize - 1; i < buttons.length; i += rowSize)
        buttons.sublist(i, math.min(i + rowSize, buttons.length)),
    ];
    return Column(
      key: TvPlayerHud.topRightGroupKey,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: style.topRightSpacing,
      children: [
        for (final List<Widget> row in rows)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: style.topRightSpacing,
            children: style == TvHudStyle.dock ? _dockGroup(row) : row,
          ),
      ],
    );
  }

  Widget _buildBottomRow(TvHudStyle style) {
    final bool iconOnly = !_groups.value.showLabels;
    // One Obx for the row: the actions' labels and availability read the
    // controllers' Rx values.
    return Obx(() {
      final List<TvHudAction> actions = [
        for (final TvHudActionId id in _groups.value.bottom)
          ...resolveAction(id),
      ];
      final Map<String, FocusNode> nodes = _syncFocusNodes(
        _bottomNodes,
        actions,
      );
      _firstBottomNode = nodes[actions.firstOrNull?.buttonId];
      final width = style.bottomCellWidth(
        MediaQuery.sizeOf(context).width - 96,
        actions.length,
        iconOnly,
      );
      Widget cell(Widget button) =>
          width == null ? button : SizedBox(width: width, child: button);
      final buttons = <Widget>[
        for (final TvHudAction action in actions)
          cell(
            _buildActionButton(
              action,
              style: style,
              iconOnly: style != TvHudStyle.islands && iconOnly,
              // Above the time bar, a label under the button would cover
              // the bar's position; styles whose bottom row sits near the
              // screen edge also place it above (`HUD_STYLES.md` §2).
              labelAbove:
                  _groups.value.buttonsAboveBar || style.bottomFocusLabelAbove,
              focusNode: nodes[action.buttonId],
            ),
          ),
      ];
      final row = Row(
        key: TvPlayerHud.bottomGroupKey,
        spacing: style.bottomRowSpacing(showLabels: !iconOnly),
        children: style == TvHudStyle.dock ? _dockGroup(buttons) : buttons,
      );
      final scroll = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: row,
      );
      if (style != TvHudStyle.islands) return scroll;
      if (actions.isEmpty) return const SizedBox.shrink();
      final idle = iconOnly
          ? const SizedBox.shrink()
          : const _IslandCaption('播放控制', null, muted: true);
      final vdc = _isVideo ? _videoDetailCtr : null;
      return _IslandControls(
        actions: actions,
        nodes: nodes,
        scroll: scroll,
        idle: vdc == null || !_pl.showViewPoints
            ? idle
            : Obx(() {
                if (!vdc.showVP.value || vdc.viewPointList.isEmpty) return idle;
                final chapters = vdc.viewPointList.toList();
                final position = _pl.position.value;
                final duration = math.max(1, _pl.duration.value);
                return ValueListenableBuilder<TvHudSeekState?>(
                  valueListenable: _seekState,
                  builder: (_, seek, _) {
                    final title = _TvHudCinemaStyle._chapterTitleAt(
                      chapters,
                      (seek?.target.inSeconds ?? position) / duration,
                    );
                    return title == null ? idle : _IslandCaption('当前章节', title);
                  },
                );
              }),
      );
    });
  }

  Widget _buildFullHudOverlay(TvHudStyle style, TvHudColors colors) {
    final VideoDetailController? videoDetailCtr = _isVideo
        ? _videoDetailCtr
        : null;
    final Widget? timeBar = _pl.isLive
        ? null
        : _TvTimeBar(
            key: TvPlayerHud.timeBarKey,
            buttonsAboveBar: _groups.value.buttonsAboveBar,
            readout: style == TvHudStyle.timeline
                ? _timelineReadout(_exo?.facts, videoDetailCtr, colors)
                : null,
            style: style,
            focusNode: _timeBarFocusNode,
            plPlayerController: _pl,
            videoDetailController: videoDetailCtr,
            seekListenable: _seekState,
            seekPreview: _activeSeekPreview,
            isPlaying: _isPlaying,
            onKeyEvent: _handleTimeBarKey,
            onFocusLost: _cancelSelectHold,
            chart: videoDetailCtr == null
                ? null
                : _TvDmChart(
                    key: TvPlayerHud.dmChartKey,
                    primary: colors.primary,
                    plPlayerController: _pl,
                    videoDetailController: videoDetailCtr,
                  ),
            segments: videoDetailCtr == null
                ? null
                : _TvSegmentMarks(
                    key: TvPlayerHud.segmentMarksKey,
                    plPlayerController: _pl,
                    videoDetailController: videoDetailCtr,
                  ),
            chapters: videoDetailCtr == null
                ? null
                : _TvChapterMarks(
                    key: TvPlayerHud.chapterMarksKey,
                    plPlayerController: _pl,
                    videoDetailController: videoDetailCtr,
                  ),
          );
    return Positioned.fill(
      child: Opacity(
        opacity: _hideHudForOverlay > 0 ? 0.0 : 1.0,
        child: TvOwnFocusHighlight(
          enabled: style.showsOwnFocus,
          child: FocusScope(
            autofocus: true,
            child: Material(
              color: Colors.transparent,
              child: style.buildHudOverlay(
                context,
                colors,
                TvHudOverlayData(
                  title: _buildTitle(style, colors),
                  subtitle: _pl.isLive && style == TvHudStyle.timeline
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ?_buildSubtitle(style, colors),
                            ?_timelineReadout(_exo?.facts, null, colors),
                          ],
                        )
                      : _buildSubtitle(style, colors),
                  // One Obx for the group: the actions' labels and availability
                  // read the controllers' Rx values.
                  topRightGroup: Obx(() => _buildTopRightGroup(style)),
                  timeBar: timeBar,
                  bottomRow: _buildBottomRow(style),
                  showLabels: _groups.value.showLabels,
                  buttonsAboveBar: _groups.value.buttonsAboveBar,
                  isLive: _pl.isLive,
                  seekListenable: _seekState,
                  seekPreview: _activeSeekPreview,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
