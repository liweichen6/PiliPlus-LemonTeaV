part of 'tv_player_hud.dart';

// The TV player HUD's action table (M14.2, docs/tv/PLAN.md, Milestone M14).
//
// Every function the HUD offers is one entry here: a fixed id, an icon, a
// label (with the current value where it matters), when it's available and
// what it does. An entry that isn't available resolves to no buttons, so the
// HUD hides it rather than showing it disabled. The `⋮` menu and the editable
// groups (M14.3) are drawn from this table.

/// The `⋮` menu's groups, in menu order (agreed with the user, 2026-11-07).
enum TvHudMenuGroup {
  play('播放'),
  danmaku('弹幕'),
  interact('互动'),
  pictureAndSound('画面与声音'),
  other('其他');

  const TvHudMenuGroup(this.label);

  final String label;
}

/// Where an entry can show: in videos, in live rooms, or in both. An entry
/// is never resolved, offered in the editor or kept in a saved group where it
/// can't show (M15.1, docs/tv/PLAN.md, Milestone M15).
enum TvHudScope {
  both,
  video,
  live;

  bool allows({required bool live}) => switch (this) {
    TvHudScope.both => true,
    TvHudScope.video => !live,
    TvHudScope.live => live,
  };
}

/// One entry of the action table.
///
/// The names are the ids saved in the settings box for the editable groups
/// ([TvHudGroups]), so an entry is never renamed; an id that's no longer
/// known is skipped when the saved lists are read. Within a group the order
/// is the `⋮` menu's order.
enum TvHudActionId {
  quality(TvHudMenuGroup.play, '画质', Icons.hd_rounded),

  /// 切换路线: upstream's live route picker (protocol, format, codec and CDN),
  /// rebuilt as a TV list.
  liveRoute(
    TvHudMenuGroup.play,
    '切换路线',
    Icons.alt_route_rounded,
    scope: TvHudScope.live,
  ),
  speed(
    TvHudMenuGroup.play,
    '倍速',
    Icons.speed_rounded,
    scope: TvHudScope.video,
  ),
  videoFit(TvHudMenuGroup.play, '画面比例', Icons.aspect_ratio_rounded),
  subtitle(
    TvHudMenuGroup.play,
    '字幕',
    Icons.closed_caption_rounded,
    scope: TvHudScope.video,
  ),

  /// Upstream's 翻译 bar button: the video in another language, where
  /// Bilibili offers one (likely AI dubbing; it reloads the streams).
  aiTranslate(
    TvHudMenuGroup.play,
    '翻译',
    Icons.translate_rounded,
    scope: TvHudScope.video,
  ),

  /// 上集 / 下集 / 选集 while the video is in a list (an episode list, parts or
  /// a collection), otherwise 下个视频; nothing when there's nothing to play
  /// next.
  episodes(
    TvHudMenuGroup.play,
    '选集',
    Icons.playlist_play_rounded,
    scope: TvHudScope.video,
  ),

  /// 章节: the uploader's chapters.
  viewPoints(
    TvHudMenuGroup.play,
    '章节',
    Icons.view_list_rounded,
    scope: TvHudScope.video,
  ),

  /// 空降助手: SponsorBlock's segments (and Bilibili's 片头 / 片尾 for PGC),
  /// upstream's `showSBDetail`, where each can be skipped or jumped to.
  segments(
    TvHudMenuGroup.play,
    '空降助手',
    Icons.fast_forward_outlined,
    scope: TvHudScope.video,
  ),
  playOrder(
    TvHudMenuGroup.play,
    '播放顺序',
    Icons.repeat_rounded,
    scope: TvHudScope.video,
  ),
  danmakuToggle(TvHudMenuGroup.danmaku, '弹幕开关', Icons.subtitles_rounded),
  danmakuSettings(TvHudMenuGroup.danmaku, '弹幕设置', Icons.tune_rounded),

  /// 发弹幕: upstream's live send sheet (`LiveRoomController.onSendDanmaku`).
  sendDanmaku(
    TvHudMenuGroup.danmaku,
    '发弹幕',
    Icons.comment_outlined,
    scope: TvHudScope.live,
  ),

  /// 屏蔽词: upstream's live block page (`/liveDmBlockPage`), signed in only.
  liveDmBlock(
    TvHudMenuGroup.danmaku,
    '屏蔽词',
    Icons.block_rounded,
    scope: TvHudScope.live,
  ),

  /// 醒目留言: switches the split view's chat area between the chat and the
  /// SuperChat list.
  superChat(
    TvHudMenuGroup.danmaku,
    '醒目留言',
    Icons.paid_outlined,
    scope: TvHudScope.live,
  ),
  dmChart(
    TvHudMenuGroup.danmaku,
    '高能进度条',
    Icons.show_chart_rounded,
    scope: TvHudScope.video,
  ),
  danmakuPool(
    TvHudMenuGroup.danmaku,
    '弹幕列表',
    Icons.format_list_bulleted_rounded,
    scope: TvHudScope.video,
  ),
  like(
    TvHudMenuGroup.interact,
    '点赞',
    Icons.thumb_up_off_alt_rounded,
    scope: TvHudScope.video,
  ),
  coin(
    TvHudMenuGroup.interact,
    '投币',
    Icons.monetization_on_rounded,
    scope: TvHudScope.video,
  ),
  favorite(
    TvHudMenuGroup.interact,
    '收藏',
    Icons.star_border_rounded,
    scope: TvHudScope.video,
  ),
  watchLater(
    TvHudMenuGroup.interact,
    '稍后再看',
    Icons.watch_later_outlined,
    scope: TvHudScope.video,
  ),
  audioQuality(
    TvHudMenuGroup.pictureAndSound,
    '音质',
    Icons.album_outlined,
    scope: TvHudScope.video,
  ),
  decodeFormat(
    TvHudMenuGroup.pictureAndSound,
    '解码格式',
    Icons.av_timer_outlined,
    scope: TvHudScope.video,
  ),
  // mpv's: never shown on ExoPlayer, which plays everything on TV, so the
  // button editor doesn't offer them, and a saved pin is dropped (M19.5,
  // N15).
  superResolution(
    TvHudMenuGroup.pictureAndSound,
    '超分辨率',
    Icons.auto_awesome_rounded,
    pinnable: false,
    scope: TvHudScope.video,
  ),
  playerVolume(
    TvHudMenuGroup.pictureAndSound,
    '播放器音量',
    Icons.volume_up_rounded,
    pinnable: false,
  ),

  /// 音量均衡 on ExoPlayer (M17.10, the user, 2026-11-16): the setting's TV
  /// options, applied at once.
  audioNormalization(
    TvHudMenuGroup.pictureAndSound,
    '音量均衡',
    Icons.equalizer_rounded,
    scope: TvHudScope.video,
  ),
  shutdownTimer(
    TvHudMenuGroup.pictureAndSound,
    '定时关闭',
    Icons.hourglass_top_rounded,
  ),
  reload(TvHudMenuGroup.other, '重新加载', Icons.refresh_rounded),
  playerInfo(TvHudMenuGroup.other, '播放信息', Icons.info_outline_rounded),
  fullSettings(
    TvHudMenuGroup.other,
    '更多选项',
    Icons.settings_rounded,
    scope: TvHudScope.video,
  ),

  /// Opens the live-preview `播控样式` picker (`M28.3`).
  hudStyle(
    TvHudMenuGroup.other,
    '播控样式',
    Icons.style_rounded,
  ),

  /// Toggles seek-preview thumbnails on the TV HUD (`M28.8`).
  seekPreview(
    TvHudMenuGroup.other,
    '缩略图预览',
    Icons.preview_outlined,
    scope: TvHudScope.video,
  ),

  /// Opens the button editor (M14.3).
  editButtons(
    TvHudMenuGroup.other,
    '编辑按钮',
    Icons.edit_rounded,
    pinnable: false,
  );

  const TvHudActionId(
    this.group,
    this.title,
    this.icon, {
    this.pinnable = true,
    this.scope = TvHudScope.both,
  });

  final TvHudMenuGroup group;

  /// The entry's name in the editor, without the current value that its HUD
  /// button shows.
  final String title;

  /// The entry's icon in the editor.
  final IconData icon;

  /// Whether the entry can be pinned to the top-right or bottom group.
  final bool pinnable;

  /// Whether the entry shows in videos, live rooms or both.
  final TvHudScope scope;

  /// The entry's name in the editor of a video ([live] false) or a live room:
  /// 重新加载 is 刷新 in a live room.
  String titleFor({required bool live}) =>
      live && this == TvHudActionId.reload ? '刷新' : title;
}

/// How a [TvHudAction]'s [name] and [value] join into its plain [label].
enum TvHudLabelFormat {
  /// Only [name] (e.g. `切换路线`, `章节`).
  nameOnly,

  /// `name: value` (e.g. `画质: 4K`, `画面: 自动`).
  colon,

  /// `name (value)` (e.g. `选集 (12)`, `醒目留言 (3)`, `点赞 (长按三连)`).
  parens;

  String join(String name, String? value) {
    if (value == null || value.isEmpty || this == nameOnly) return name;
    return switch (this) {
      TvHudLabelFormat.nameOnly => name,
      TvHudLabelFormat.colon => '$name: $value',
      TvHudLabelFormat.parens => '$name ($value)',
    };
  }
}

/// A button that an available entry resolves to.
@immutable
class TvHudAction {
  const TvHudAction({
    required this.id,
    required this.buttonId,
    required this.icon,
    required this.name,
    this.value,
    this.labelFormat = TvHudLabelFormat.nameOnly,
    required this.onPressed,
    this.active = false,
    this.dimmed = false,
    this.onHoldStart,
    this.onHoldEnd,
  });

  /// The entry this button belongs to.
  final TvHudActionId id;

  /// Unique per button: the entry's name, or `episodes.prev`, `episodes.next`,
  /// `episodes.list` and `episodes.nextVideo` for the episode entry.
  final String buttonId;
  final IconData icon;

  /// The button's short name without its current value (e.g. `画质`, `画面`).
  final String name;

  /// The button's current value, when it shows one (e.g. `4K`, `开`).
  final String? value;

  /// How [name] and [value] join into [label].
  final TvHudLabelFormat labelFormat;

  /// The full label as classic and text-only surfaces show it.
  String get label => labelFormat.join(name, value);

  /// Drawn highlighted: a switch that's on, a liked or favourited video.
  final bool active;

  /// Drawn greyed: shown, but it can't act now; Select says why (音量均衡 on
  /// a passthrough track, M17.10).
  final bool dimmed;

  /// Select (or a tap) on the button.
  final VoidCallback onPressed;

  /// For 点赞: holding Select starts 三连, releasing ends it; `isTapUp` is
  /// true for a release, false when focus left while held.
  final VoidCallback? onHoldStart;
  final ValueChanged<bool>? onHoldEnd;

  Key get key => keyOf(buttonId);

  /// The widget key of the HUD button for [buttonId].
  static Key keyOf(String buttonId) =>
      ValueKey<String>('tvHudAction:$buttonId');
}

/// Implemented by the HUD's state: resolves an entry of the action table
/// against the current player, video and page.
abstract interface class TvHudActionSource {
  /// The buttons [id] resolves to now; empty when it isn't available.
  List<TvHudAction> resolveAction(TvHudActionId id);
}

/// Upstream's panels on `HeaderControlState`, reached through
/// `TvExoTouch.headerOf` (upstream removed `headerCtrKey` in M25.2).
abstract interface class TvHudHeaderPanels {
  void showSetVideoQa();
  void showSetAudioQa();
  void showSetDecodeFormats();
  void showSetSubtitle();
  void showDanmakuPool();
  void showSettingSheet();
}

/// Every upstream entry point the action table opens apart from the danmaku
/// panel, which comes from `HeaderMixin` on the HUD itself. Tests replace it
/// with [TvPlayerHud.debugUpstream].
abstract interface class TvHudUpstream {
  /// The mounted `HeaderControlState` of [ctr], or `null` while upstream's
  /// header isn't mounted.
  TvHudHeaderPanels? headerOf(VideoDetailController ctr);

  void showPlayerInfo(BuildContext context, Player player);

  Future<void> showPlayerVolume(BuildContext context, Player player);

  void showShutdownTimer(
    BuildContext context, {
    required bool isFullScreen,
    required bool isLive,
  });

  /// Upstream's chapter panel (`ViewPointsPage`), as its player opens it in
  /// fullscreen.
  void showViewPoints(BuildContext context, VideoDetailController ctr);

  /// Upstream's live block page (`/liveDmBlockPage`), as its live bottom
  /// bar's `屏蔽` button opens it.
  void openLiveDmBlock(LiveRoomController ctr);
}

class _HeaderControlPanels implements TvHudHeaderPanels {
  const _HeaderControlPanels(this._state);

  final HeaderControlState _state;

  @override
  void showSetVideoQa() => _state.showSetVideoQa();

  @override
  void showSetAudioQa() => _state.showSetAudioQa();

  @override
  void showSetDecodeFormats() => _state.showSetDecodeFormats();

  @override
  void showSetSubtitle() => _state.showSetSubtitle();

  @override
  void showDanmakuPool() => _state.showDanmakuPool();

  @override
  void showSettingSheet() => _state.showSettingSheet();
}

class _DefaultTvHudUpstream implements TvHudUpstream {
  const _DefaultTvHudUpstream();

  @override
  TvHudHeaderPanels? headerOf(VideoDetailController ctr) {
    final HeaderControlState? state = TvExoTouch.headerOf(ctr);
    if (state != null) {
      return _HeaderControlPanels(state);
    }
    return null;
  }

  @override
  void showPlayerInfo(BuildContext context, Player player) =>
      HeaderControlState.showPlayerInfo(context, player: player);

  @override
  Future<void> showPlayerVolume(BuildContext context, Player player) =>
      showPlayerVolumeDialog(context, () {}, onChanged: player.setVolume);

  @override
  void showShutdownTimer(
    BuildContext context, {
    required bool isFullScreen,
    required bool isLive,
  }) => shutdownTimerService.showScheduleExitDialog(
    context,
    isLive: isLive,
  );

  @override
  void showViewPoints(BuildContext context, VideoDetailController ctr) {
    final PlPlayerController pl = ctr.plPlayerController;
    final Widget child = ViewPointsPage(
      enableSlide: false,
      videoDetailController: ctr,
      plPlayerController: pl,
    );
    PageUtils.showVideoBottomSheet(
      context,
      child: pl.darkVideoPage
          ? Theme(data: ThemeUtils.darkTheme, child: child)
          : child,
    );
  }

  @override
  void openLiveDmBlock(LiveRoomController ctr) => Get.toNamed(
    '/liveDmBlockPage',
    parameters: {'roomId': ctr.roomId.toString()},
    arguments: ctr,
  );
}

/// One row of 切换路线: a CDN host of one codec of one format of one
/// protocol.
@immutable
class _TvLiveRoute {
  const _TvLiveRoute({
    required this.streamIndex,
    required this.formatIndex,
    required this.codecIndex,
    required this.urlIndex,
    required this.label,
    required this.current,
    this.protocolName,
    this.formatName,
    this.codecName,
  });

  final int streamIndex;
  final int formatIndex;
  final int codecIndex;
  final int urlIndex;
  final String label;
  final bool current;
  final String? protocolName;
  final String? formatName;
  final String? codecName;
}

/// The action table, mixed into the HUD's state.
mixin _TvHudActionTable on State<TvPlayerHud>, HeaderMixin<TvPlayerHud>
    implements TvHudActionSource {
  PlPlayerController get _pl;
  bool get _hasPlayer;
  bool get _isFullScreen;
  VideoDetailController? get _videoDetailCtr;
  LiveRoomController? get _liveRoomCtr;
  TvExoRecovery get _recovery;
  TvHudStyle get _style;
  bool get _seekPreviewEnabled;
  void _toggleSeekPreview();
  List<({String label, BaseEpisodeItem item, bool isCurrent})>
  _collectEpisodes();
  Future<T?> _showTvDialog<T>(Widget Function(BuildContext) builder, {bool options = true});
  Future<void> _openEditor();
  Future<void> _openStylePicker();
  void _hideHud({bool restoreFocus = true});
  void _resetAutoHideTimer();
  void _cancelAutoHideTimer();
  void _syncFocusForMode(
    bool isFullScreen, {
    bool forceSplitScreenQuickFocus = false,
  });

  TvHudUpstream get _upstream =>
      widget.debugUpstream ?? const _DefaultTvHudUpstream();

  bool get _isVideo => !_pl.isLive;

  /// A downloaded video. From the page, which knows at init; the player's
  /// own `isFileSource` reads its `late dataSource`, which only
  /// `setDataSource` sets, so the HUD threw before playback (`F13`).
  bool get _isFileSource {
    try {
      return _videoDetailCtr?.isFileSource ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Upstream's header panels for the current video, or `null` where they
  /// can't open: no video page, upstream's header not mounted, or
  /// picture-in-picture.
  TvHudHeaderPanels? get _headerPanels {
    if (!_isVideo || _pl.isPipMode) return null;
    final VideoDetailController? ctr = _videoDetailCtr;
    if (ctr == null) return null;
    return _upstream.headerOf(ctr);
  }

  /// The navigator that upstream's panels (`PageUtils.showVideoBottomSheet`,
  /// on `Get.key`) and dialogs (`showDialog`, on the root navigator) open on.
  NavigatorState? get _panelNavigator =>
      Get.key.currentState ?? Navigator.maybeOf(context, rootNavigator: true);

  Route<dynamic>? _topRoute(NavigatorState navigator) {
    Route<dynamic>? top;
    // Doesn't pop anything: the predicate accepts the first route it sees.
    navigator.popUntil((Route<dynamic> route) {
      top = route;
      return true;
    });
    return top;
  }

  /// Hides the HUD, runs [open] (which pushes one of upstream's panels or
  /// dialogs), and puts focus back on the player once that route is popped.
  Future<void> _openUpstreamPanel(VoidCallback open) async {
    _hideHud(restoreFocus: false);
    final NavigatorState? navigator = _panelNavigator;
    final Route<dynamic>? before = navigator == null
        ? null
        : _topRoute(navigator);
    open();
    // A panel can close itself and open another in its place (a 更多选项
    // item's `Get.back()` and then its own panel): wait for each until the
    // route from before is on top again (`N7`).
    Route<dynamic>? waiting = navigator == null ? null : _topRoute(navigator);
    while (waiting != null && !identical(waiting, before)) {
      await waiting.popped;
      if (!mounted) return;
      waiting = _topRoute(navigator!);
    }
    if (mounted) {
      _syncFocusForMode(_isFullScreen, forceSplitScreenQuickFocus: true);
    }
  }

  Future<void> _openUpstreamDialog(Future<void> Function() open) async {
    _hideHud(restoreFocus: false);
    await open();
    if (mounted) {
      _syncFocusForMode(_isFullScreen, forceSplitScreenQuickFocus: true);
    }
  }

  TvHudAction _single(
    TvHudActionId id, {
    required IconData icon,
    required String name,
    String? value,
    TvHudLabelFormat labelFormat = TvHudLabelFormat.nameOnly,
    required VoidCallback onPressed,
    bool active = false,
    bool dimmed = false,
  }) => TvHudAction(
    id: id,
    buttonId: id.name,
    icon: icon,
    name: name,
    value: value,
    labelFormat: labelFormat,
    active: active,
    dimmed: dimmed,
    onPressed: onPressed,
  );

  @override
  List<TvHudAction> resolveAction(TvHudActionId id) {
    if (!id.scope.allows(live: !_isVideo)) return const [];
    final TvHudAction? single = switch (id) {
      TvHudActionId.episodes => null,
      TvHudActionId.quality => _qualityAction(),
      TvHudActionId.liveRoute => _liveRouteAction(),
      TvHudActionId.sendDanmaku => _sendDanmakuAction(),
      TvHudActionId.liveDmBlock => _liveDmBlockAction(),
      TvHudActionId.superChat => _superChatAction(),
      TvHudActionId.speed => _speedAction(),
      TvHudActionId.videoFit => _videoFitAction(),
      TvHudActionId.subtitle => _subtitleAction(),
      TvHudActionId.aiTranslate => _aiTranslateAction(),
      TvHudActionId.viewPoints => _viewPointsAction(),
      TvHudActionId.segments => _segmentsAction(),
      TvHudActionId.playOrder => _playOrderAction(),
      TvHudActionId.danmakuToggle => _danmakuToggleAction(),
      TvHudActionId.danmakuSettings => _danmakuSettingsAction(),
      TvHudActionId.dmChart => _dmChartAction(),
      TvHudActionId.danmakuPool => _danmakuPoolAction(),
      TvHudActionId.like => _likeAction(),
      TvHudActionId.coin => _coinAction(),
      TvHudActionId.favorite => _favoriteAction(),
      TvHudActionId.watchLater => _watchLaterAction(),
      TvHudActionId.audioQuality => _audioQualityAction(),
      TvHudActionId.decodeFormat => _decodeFormatAction(),
      TvHudActionId.superResolution => _superResolutionAction(),
      TvHudActionId.playerVolume => _playerVolumeAction(),
      TvHudActionId.audioNormalization => _audioNormalizationAction(),
      TvHudActionId.shutdownTimer => _shutdownTimerAction(),
      TvHudActionId.reload => _reloadAction(),
      TvHudActionId.playerInfo => _playerInfoAction(),
      TvHudActionId.fullSettings => _fullSettingsAction(),
      TvHudActionId.hudStyle => _hudStyleAction(),
      TvHudActionId.seekPreview => _seekPreviewAction(),
      TvHudActionId.editButtons => _editButtonsAction(),
    };
    if (id == TvHudActionId.episodes) return _episodeActions();
    return [?single];
  }

  // ---------------------------------------------------------------------------
  // 播放

  TvHudAction? _qualityAction() {
    if (!_isVideo) {
      final LiveRoomController? liveCtr = _liveRoomCtr;
      if (liveCtr == null || liveCtr.acceptQnList.isEmpty) return null;
      return _single(
        TvHudActionId.quality,
        icon: Icons.hd_rounded,
        name: '画质',
        value: liveCtr.currentQn.value?.desc ?? '默认',
        labelFormat: TvHudLabelFormat.colon,
        onPressed: () => _showLiveQualityDialog(liveCtr),
      );
    }
    final VideoDetailController? ctr = _videoDetailCtr;
    final TvHudHeaderPanels? panels = _headerPanels;
    final VideoQuality? current = ctr?.currentVideoQa.value;
    if (ctr == null ||
        panels == null ||
        ctr.isFileSource ||
        TvExoRecovery.playUrlOf(ctr)?.dash == null ||
        current == null) {
      return null;
    }
    return _single(
      TvHudActionId.quality,
      icon: Icons.hd_rounded,
      name: '画质',
      value: current.shortDesc,
      labelFormat: TvHudLabelFormat.colon,
      onPressed: _onExo
          ? () => _showExoQualityDialog(ctr)
          : () => _openUpstreamPanel(panels.showSetVideoQa),
    );
  }

  Future<void> _showLiveQualityDialog(LiveRoomController liveCtr) async {
    final LiveQuality? currentQn = liveCtr.currentQn.value;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        style: _style,
        title: '选择直播画质',
        items: [
          for (final LiveQuality qn in liveCtr.acceptQnList)
            _TvDialogOptionItem(
              title: qn.desc,
              selected: currentQn?.code == qn.code,
              onSelect: () {
                Navigator.of(dialogContext).pop();
                liveCtr.changeQn(qn);
                SmartDialog.showToast('画质已切换为：${qn.desc}');
              },
            ),
        ],
      );
    });
  }

  /// The routes of the current live room, one row per CDN host, grouped
  /// under `协议 · 格式` headers; `null` before the room has loaded.
  ///
  /// On ExoPlayer, FLV with HEVC is left out: `initLiveUrl` plays it as HLS
  /// fMP4 with HEVC, whose hosts are listed under their own header, and an
  /// FLV host's index would pick another HLS host (`N2`, M19.13).
  List<({String header, List<_TvLiveRoute> routes})>? _liveRoutes(
    LiveRoomController liveCtr,
  ) {
    final List<live_stream.Stream> streams;
    try {
      streams = liveCtr.stream;
    } catch (_) {
      return null; // `stream` is `late`, set once the room's URLs load.
    }
    final groups = <({String header, List<_TvLiveRoute> routes})>[];
    for (final (int si, live_stream.Stream stream) in streams.indexed) {
      for (final (int fi, live_format.Format format) in stream.format.indexed) {
        final List<_TvLiveRoute> routes = [
          for (final (int ci, CodecItem codec) in format.codec.indexed)
            if (!_onExo ||
                !TvExoLiveSource.unreadable(format.formatName, codec.codecName))
              for (final (int ui, UrlInfo url) in codec.urlInfo.indexed)
                _TvLiveRoute(
                  streamIndex: si,
                  formatIndex: fi,
                  codecIndex: ci,
                  urlIndex: ui,
                  label: _onExo
                      ? TvExoHudText.routeLabel(
                          codecName: codec.codecName,
                          quality: codec.currentQn.desc,
                          host: _hostOf(url.host),
                        )
                      : '${codec.codecName ?? ci} (${codec.currentQn.desc}) · '
                            '${_hostOf(url.host)}',
                  current:
                      si == liveCtr.streamIndex &&
                      fi == liveCtr.formatIndex &&
                      ci == liveCtr.codecIndex &&
                      ui == liveCtr.liveUrlIndex,
                  protocolName: stream.protocolName,
                  formatName: format.formatName,
                  codecName: codec.codecName,
                ),
        ];
        if (routes.isEmpty) continue;
        groups.add((
          header: _onExo
              ? TvExoHudText.routeHeader(stream.protocolName, format.formatName)
              : '${stream.protocolName ?? si} · ${format.formatName ?? fi}',
          routes: routes,
        ));
      }
    }
    return groups.isEmpty ? null : groups;
  }

  static String _hostOf(String host) =>
      host.replaceFirst(RegExp(r'^[a-z]+://'), '');

  TvHudAction? _liveRouteAction() {
    final LiveRoomController? liveCtr = _liveRoomCtr;
    if (liveCtr == null || _liveRoutes(liveCtr) == null) return null;
    return _single(
      TvHudActionId.liveRoute,
      icon: Icons.alt_route_rounded,
      name: '切换路线',
      onPressed: () => _showLiveRouteDialog(liveCtr),
    );
  }

  /// As upstream's `_showLiveStreamDialog`: choosing a route reloads the
  /// stream from it and saves its protocol, format and codec.
  Future<void> _showLiveRouteDialog(LiveRoomController liveCtr) async {
    final groups = _liveRoutes(liveCtr);
    if (groups == null) return;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        style: _style,
        title: '切换路线',
        items: [
          for (final group in groups) ...[
            _TvDialogOptionItem.header(group.header),
            for (final _TvLiveRoute route in group.routes)
              _TvDialogOptionItem(
                title: _style.usesOptionGrid
                      ? route.label.substring(0, route.label.lastIndexOf(' · '))
                      : route.label,
                  subtitle: _style.usesOptionGrid
                      ? route.label.split(' · ').last
                      : null,
                selected: route.current,
                onSelect: () {
                  Navigator.of(dialogContext).pop();
                  if (route.current) return;
                  liveCtr.initLiveUrl(
                    streamIndex: route.streamIndex,
                    formatIndex: route.formatIndex,
                    codecIndex: route.codecIndex,
                    liveUrlIndex: route.urlIndex,
                  );
                  if (route.protocolName case final String protocol?) {
                    if (route.formatName case final String format?) {
                      if (route.codecName case final String codec?) {
                        GStorage.setting.put(SettingBoxKey.liveStream, [
                          protocol,
                          format,
                          codec,
                        ]);
                      }
                    }
                  }
                },
              ),
          ],
        ],
      );
    });
  }

  TvHudAction? _speedAction() {
    if (!_isVideo) return null;
    return _single(
      TvHudActionId.speed,
      icon: Icons.speed_rounded,
      name: '倍速',
      value: '${_pl.playbackSpeed}x',
      labelFormat: TvHudLabelFormat.colon,
      onPressed: _showSpeedDialog,
    );
  }

  Future<void> _showSpeedDialog() async {
    final List<double> speeds = _pl.speedList;
    final double currentSpeed = _pl.playbackSpeed;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        style: _style,
        layout: _OptionLayout.speed,
        title: '选择播放倍速',
        items: [
          for (final s in speeds)
            _TvDialogOptionItem(
              title: '${s}x',
              selected: (s - currentSpeed).abs() < 0.01,
              onSelect: () {
                Navigator.of(dialogContext).pop();
                _pl.setPlaybackSpeed(s);
                SmartDialog.showToast('播放倍速：${s}x');
              },
            ),
        ],
      );
    });
  }

  TvHudAction _videoFitAction() => _single(
    TvHudActionId.videoFit,
    icon: Icons.aspect_ratio_rounded,
    name: '画面',
    value: _shownFit.desc,
    labelFormat: TvHudLabelFormat.colon,
    onPressed: _showVideoFitDialog,
  );

  /// On ExoPlayer, only the fits a `SurfaceView` can show (M17.10); one it
  /// can't is drawn as 自动, so the label says so.
  List<VideoFitType> get _fits =>
      _onExo ? TvExoView.supportedFits : VideoFitType.values;

  VideoFitType get _shownFit {
    final VideoFitType fit = _pl.videoFit.value;
    return _fits.contains(fit) ? fit : VideoFitType.contain;
  }

  Future<void> _showVideoFitDialog() async {
    final VideoFitType currentFit = _shownFit;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        style: _style,
        title: '选择画面比例',
        items: [
          for (final fit in _fits)
            _TvDialogOptionItem(
              title: fit.desc,
              selected: fit == currentFit,
              onSelect: () {
                Navigator.of(dialogContext).pop();
                _pl.toggleVideoFit(fit);
                SmartDialog.showToast('画面比例：${fit.desc}');
              },
            ),
        ],
      );
    });
  }

  /// Shown under upstream's condition for its subtitle button: the video has
  /// subtitle tracks.
  TvHudAction? _subtitleAction() {
    if (!_isVideo) return null;
    final VideoDetailController? ctr = _videoDetailCtr;
    if (ctr == null || ctr.subtitles.isEmpty) return null;
    final int index = ctr.vttSubtitlesIndex.value;
    final String current = index > 0 && index <= ctr.subtitles.length
        ? _subtitleName(ctr.subtitles[index - 1])
        : '关闭';
    return _single(
      TvHudActionId.subtitle,
      icon: index > 0
          ? Icons.closed_caption_rounded
          : Icons.closed_caption_off_outlined,
      name: '字幕',
      value: current,
      labelFormat: TvHudLabelFormat.colon,
      active: index > 0,
      onPressed: () => _showSubtitleDialog(ctr),
    );
  }

  static String _subtitleName(Subtitle subtitle) =>
      subtitle.lanDoc ?? subtitle.lan;

  /// The track list, with upstream's `字幕设置` panel at its end.
  Future<void> _showSubtitleDialog(VideoDetailController ctr) async {
    final int current = ctr.vttSubtitlesIndex.value;
    final TvHudHeaderPanels? panels = _headerPanels;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        style: _style,
        title: '字幕',
        items: [
          _TvDialogOptionItem(
            title: '关闭字幕',
            selected: current <= 0,
            onSelect: () {
              Navigator.of(dialogContext).pop();
              ctr.setSubtitle(0);
            },
          ),
          for (int i = 0; i < ctr.subtitles.length; i++)
            _TvDialogOptionItem(
              title: _subtitleName(ctr.subtitles[i]),
              selected: current == i + 1,
              onSelect: () {
                Navigator.of(dialogContext).pop();
                ctr.setSubtitle(i + 1);
              },
            ),
          if (panels != null)
            _TvDialogOptionItem(
              title: '字幕设置',
              icon: Icons.tune_rounded,
              selected: false,
              onSelect: () {
                Navigator.of(dialogContext).pop();
                _openUpstreamPanel(panels.showSetSubtitle);
              },
            ),
        ],
      );
    });
  }

  /// Shown under upstream's condition: not an offline file, and the video
  /// offers other languages.
  TvHudAction? _aiTranslateAction() {
    if (!_isVideo || _isFileSource) return null;
    final VideoDetailController? ctr = _videoDetailCtr;
    final List<LanguageItem>? languages = ctr?.languages.value;
    if (ctr == null || languages == null || languages.isEmpty) return null;
    final String current = ctr.currLang.value ?? '';
    final String? title = current.isEmpty
        ? null
        : languages.firstWhereOrNull((e) => e.lang == current)?.title;
    return _single(
      TvHudActionId.aiTranslate,
      icon: Icons.translate_rounded,
      name: '翻译',
      value: title ?? '关闭',
      labelFormat: TvHudLabelFormat.colon,
      active: title != null,
      onPressed: () => _showAiTranslateDialog(ctr, languages, current),
    );
  }

  Future<void> _showAiTranslateDialog(
    VideoDetailController ctr,
    List<LanguageItem> languages,
    String current,
  ) async {
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        style: _style,
        title: '翻译',
        items: [
          _TvDialogOptionItem(
            title: '关闭翻译',
            selected: current.isEmpty,
            onSelect: () {
              Navigator.of(dialogContext).pop();
              ctr.setLanguage('');
            },
          ),
          for (final LanguageItem item in languages)
            if (item.lang != null)
              _TvDialogOptionItem(
                title: item.title ?? item.lang!,
                selected: item.lang == current,
                onSelect: () {
                  Navigator.of(dialogContext).pop();
                  ctr.setLanguage(item.lang!);
                },
              ),
        ],
      );
    });
  }

  /// Shown under upstream's condition: its `showViewPoints` setting is on and
  /// the video has chapters. Opens upstream's chapter panel, where Select on
  /// a chapter jumps to it and the switch shows or hides the marks on the bar.
  TvHudAction? _viewPointsAction() {
    if (!_isVideo ||
        _isFileSource ||
        _pl.isPipMode ||
        !_pl.showViewPoints ||
        Get.key.currentState == null) {
      return null;
    }
    final VideoDetailController? ctr = _videoDetailCtr;
    if (ctr == null || ctr.viewPointList.isEmpty) return null;
    return _single(
      TvHudActionId.viewPoints,
      icon: Icons.view_list_rounded,
      name: '章节',
      active: ctr.showVP.value,
      onPressed: () =>
          _openUpstreamPanel(() => _upstream.showViewPoints(context, ctr)),
    );
  }

  /// Shown under upstream's condition for its header button: blocking on and
  /// the video's segments loaded.
  TvHudAction? _segmentsAction() {
    if (!_isVideo ||
        _isFileSource ||
        _pl.isPipMode ||
        !_pl.enableBlock ||
        Get.key.currentState == null) {
      return null;
    }
    final VideoDetailController? ctr = _videoDetailCtr;
    if (ctr == null || ctr.segmentProgressList.isEmpty) return null;
    return _single(
      TvHudActionId.segments,
      icon: Icons.fast_forward_outlined,
      name: '空降助手',
      onPressed: () => _openUpstreamPanel(ctr.showSBDetail),
    );
  }

  /// 播放全部 from 稍后再看, a 收藏夹 or the like: a list upstream plays in
  /// order. Set at the page's init.
  bool get _isPlayAll {
    try {
      return _videoDetailCtr?.isPlayAll ?? false;
    } catch (_) {
      return false;
    }
  }

  List<TvHudAction> _episodeActions() {
    final CommonIntroController? intro = widget.introController;
    if (intro == null || !_isVideo || _isFileSource) return const [];
    final episodes = _collectEpisodes();
    // In 播放全部 the buttons follow the list even for a single-part entry,
    // as upstream's `nextPlay` does, never 下个视频's related video (`F14`).
    final bool list =
        _isPlayAll &&
        (episodes.isEmpty || episodes.first.item is MediaListItemModel);
    if (episodes.length > 1 || _isPlayAll) {
      return [
        TvHudAction(
          id: TvHudActionId.episodes,
          buttonId: 'episodes.prev',
          icon: Icons.skip_previous_rounded,
          name: list ? '上一个' : '上集',
          onPressed: () {
            if (!intro.prevPlay()) {
              SmartDialog.showToast(list ? '已经是第一个了' : '已经是第一集了');
            }
          },
        ),
        TvHudAction(
          id: TvHudActionId.episodes,
          buttonId: 'episodes.next',
          icon: Icons.skip_next_rounded,
          name: list ? '下一个' : '下集',
          onPressed: () {
            if (!intro.nextPlay()) {
              SmartDialog.showToast(list ? '已经是最后一个了' : '已经是最后一集了');
            }
          },
        ),
        TvHudAction(
          id: TvHudActionId.episodes,
          buttonId: 'episodes.list',
          icon: Icons.playlist_play_rounded,
          name: list ? '播放列表' : '选集',
          value: '${episodes.length}',
          labelFormat: TvHudLabelFormat.parens,
          onPressed: _showEpisodeDialog,
        ),
      ];
    }
    // Not in a list: the first related video, like upstream's 自动连播. A PGC
    // without a list has nothing to play next.
    if (intro case final UgcIntroController ugcCtr) {
      return [
        TvHudAction(
          id: TvHudActionId.episodes,
          buttonId: 'episodes.nextVideo',
          icon: Icons.skip_next_rounded,
          name: '下个视频',
          onPressed: ugcCtr.playRelated,
        ),
      ];
    }
    return const [];
  }

  Future<void> _showEpisodeDialog() async {
    final episodes = _collectEpisodes();
    if (episodes.isEmpty) {
      SmartDialog.showToast('当前视频无分P或剧集');
      return;
    }
    final bool list = episodes.first.item is MediaListItemModel;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        style: _style,
        layout: _OptionLayout.episodes,
        title: '${list ? '播放列表' : '选集'} (${episodes.length})',
        items: [
          for (final ep in episodes)
            _TvDialogOptionItem(
              title: ep.label,
              selected: ep.isCurrent,
              onSelect: () {
                Navigator.of(dialogContext).pop();
                if (widget.introController
                    case final PgcIntroController pgcCtr) {
                  // The list holds the main episodes, so a pick from a PV
                  // or 花絮 goes back to them, as upstream's 选集 does
                  // (`M19.16`, lead 3).
                  pgcCtr.onChangeEpisode(ep.item, episodeType: .episode);
                } else if (widget.introController
                    case final UgcIntroController ugcCtr) {
                  ugcCtr.onChangeEpisode(ep.item);
                }
              },
            ),
        ],
      );
    });
  }

  TvHudAction? _playOrderAction() {
    if (!_isVideo) return null;
    return _single(
      TvHudActionId.playOrder,
      icon: Icons.repeat_rounded,
      name: '播放顺序',
      value: _pl.playRepeat.label,
      labelFormat: TvHudLabelFormat.colon,
      onPressed: _showPlayOrderDialog,
    );
  }

  Future<void> _showPlayOrderDialog() async {
    final PlayRepeat current = _pl.playRepeat;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        style: _style,
        title: '播放顺序',
        items: [
          for (final PlayRepeat type in PlayRepeat.values)
            _TvDialogOptionItem(
              title: type.label,
              selected: type == current,
              onSelect: () {
                Navigator.of(dialogContext).pop();
                _pl.setPlayRepeat(type);
                SmartDialog.showToast('播放顺序：${type.label}');
              },
            ),
        ],
      );
    });
  }

  // ---------------------------------------------------------------------------
  // 弹幕

  TvHudAction _danmakuToggleAction() {
    final bool on = _pl.enableShowDanmakuAdaptive.value;
    return _single(
      TvHudActionId.danmakuToggle,
      icon: on ? Icons.subtitles_rounded : Icons.subtitles_off_rounded,
      name: '弹幕',
      value: on ? '开' : '关',
      labelFormat: TvHudLabelFormat.colon,
      active: on,
      onPressed: _toggleDanmaku,
    );
  }

  void _toggleDanmaku() {
    final bool newVal = !_pl.enableShowDanmakuAdaptive.value;
    _pl.enableShowDanmakuAdaptive.value = newVal;
    if (!_pl.tempPlayerConf) {
      GStorage.setting.put(
        _pl.isLive
            ? SettingBoxKey.enableShowLiveDanmaku
            : SettingBoxKey.enableShowDanmaku,
        newVal,
      );
    }
    SmartDialog.showToast(newVal ? '已开启弹幕' : '已关闭弹幕');
  }

  /// Upstream's live send sheet. It's a route on `Get.key`, so the HUD hides
  /// first and focus comes back once the sheet closes.
  TvHudAction? _sendDanmakuAction() {
    if (_pl.isPipMode || Get.key.currentState == null) return null;
    return _single(
      TvHudActionId.sendDanmaku,
      icon: Icons.comment_outlined,
      name: '发弹幕',
      onPressed: () => _openUpstreamPanel(widget.onSendDanmaku),
    );
  }

  /// Upstream's live block page, as its `屏蔽` button opens it.
  TvHudAction? _liveDmBlockAction() {
    final LiveRoomController? liveCtr = _liveRoomCtr;
    if (liveCtr == null || _pl.isPipMode || Get.key.currentState == null) {
      return null;
    }
    return _single(
      TvHudActionId.liveDmBlock,
      icon: Icons.block_rounded,
      name: '屏蔽词',
      onPressed: () {
        if (!liveCtr.isMainLogin) {
          SmartDialog.showToast('账号未登录');
          return;
        }
        _openUpstreamPanel(
          () => _upstream.openLiveDmBlock(liveCtr),
        );
      },
    );
  }

  /// Switches the split view's chat area between the chat and the SuperChat
  /// list (upstream's `PageView`, swiped on a phone). Only in split view,
  /// where that area shows, and only with SuperChat on.
  TvHudAction? _superChatAction() {
    final LiveRoomController? liveCtr = _liveRoomCtr;
    final PageController? pages = liveCtr?.pageController;
    if (liveCtr == null ||
        !liveCtr.showSuperChat ||
        pages == null ||
        !pages.hasClients ||
        _isFullScreen) {
      return null;
    }
    final bool onList = liveCtr.pageIndex.value == 1;
    final int count = liveCtr.superChatMsg.length;
    return _single(
      TvHudActionId.superChat,
      icon: onList ? Icons.chat_outlined : Icons.paid_outlined,
      name: onList ? '返回聊天' : '醒目留言',
      value: !onList && count > 0 ? '$count' : null,
      labelFormat: TvHudLabelFormat.parens,
      active: onList,
      onPressed: () {
        final int target = onList ? 0 : 1;
        liveCtr.pageIndex.value = target;
        pages.animateToPage(
          target,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
        );
      },
    );
  }

  /// Upstream's own danmaku panel (`HeaderMixin.showSetDanmaku`), for videos
  /// and live rooms alike.
  TvHudAction? _danmakuSettingsAction() {
    if (_pl.isPipMode || Get.key.currentState == null) return null;
    return _single(
      TvHudActionId.danmakuSettings,
      icon: Icons.tune_rounded,
      name: '弹幕设置',
      onPressed: () =>
          _openUpstreamPanel(() => showSetDanmaku(isLive: _pl.isLive)),
    );
  }

  /// Upstream shows its 高能进度条 button once the chart's data has loaded,
  /// which happens only with its `showDmChart` setting on (on by default on
  /// TV). The chart is drawn over the time bar (`_TvDmChart`).
  TvHudAction? _dmChartAction() {
    if (!_isVideo || _isFileSource || !_pl.showDmChart) return null;
    final VideoDetailController? ctr = _videoDetailCtr;
    if (ctr == null) return null;
    final List<double>? data = ctr.dmTrend.value?.dataOrNull;
    if (data == null || data.isEmpty) return null;
    final bool show = ctr.showDmTrendChart.value;
    return _single(
      TvHudActionId.dmChart,
      icon: Icons.show_chart_rounded,
      name: '高能进度条',
      active: show,
      onPressed: () {
        ctr.showDmTrendChart.value = !show;
        SmartDialog.showToast(show ? '已关闭高能进度条' : '已开启高能进度条');
      },
    );
  }

  TvHudAction? _danmakuPoolAction() {
    final TvHudHeaderPanels? panels = _headerPanels;
    if (panels == null || _pl.danmakuController == null) return null;
    return _single(
      TvHudActionId.danmakuPool,
      icon: Icons.format_list_bulleted_rounded,
      name: '弹幕列表',
      onPressed: () => _openUpstreamPanel(panels.showDanmakuPool),
    );
  }

  // ---------------------------------------------------------------------------
  // 互动

  CommonIntroController? get _interactIntro {
    if (!_isVideo || _isFileSource) return null;
    return widget.introController;
  }

  TvHudAction? _likeAction() {
    final CommonIntroController? intro = _interactIntro;
    if (intro == null) return null;
    final bool hasLike = intro.hasLike.value;
    return TvHudAction(
      id: TvHudActionId.like,
      buttonId: TvHudActionId.like.name,
      icon: hasLike
          ? Icons.thumb_up_alt_rounded
          : Icons.thumb_up_off_alt_rounded,
      name: hasLike ? '已赞' : '点赞',
      value: '长按三连',
      labelFormat: TvHudLabelFormat.parens,
      active: hasLike,
      onPressed: intro.actionLikeVideo,
      onHoldStart: () {
        _cancelAutoHideTimer();
        _pl.tripling = true;
        intro.onStartTriple();
      },
      onHoldEnd: (bool isTapUp) {
        // Once per hold: the pill's focus loss, its release and its dispose
        // can each end it, as can [_cancelTripleHold].
        if (!_pl.tripling) return;
        _pl.tripling = false;
        intro.onCancelTriple(isTapUp);
        _resetAutoHideTimer();
      },
    );
  }

  /// Ends a 点赞 hold that's under way without a like (`F5`): the HUD hides
  /// (Back, Menu, a dialog), or another key goes down. Upstream's timer would
  /// otherwise finish 三连, spending coins, with `tripling` left set.
  void _cancelTripleHold() {
    if (!_pl.tripling) return;
    _pl.tripling = false;
    _interactIntro?.onCancelTriple(false);
  }

  TvHudAction? _coinAction() {
    final CommonIntroController? intro = _interactIntro;
    if (intro == null) return null;
    final bool hasCoin = intro.hasCoin;
    return _single(
      TvHudActionId.coin,
      icon: Icons.monetization_on_rounded,
      name: hasCoin ? '已投币' : '投币',
      active: hasCoin,
      // Through [_openUpstreamPanel], so focus comes back to the player once
      // the panel closes (`N7`).
      onPressed: () => _openUpstreamPanel(intro.actionCoinVideo),
    );
  }

  TvHudAction? _favoriteAction() {
    final CommonIntroController? intro = _interactIntro;
    if (intro == null) return null;
    final bool hasFav = intro.hasFav.value;
    return _single(
      TvHudActionId.favorite,
      icon: hasFav ? Icons.star_rounded : Icons.star_border_rounded,
      name: hasFav ? '已收藏' : '收藏',
      active: hasFav,
      onPressed: () =>
          _openUpstreamPanel(() => intro.showFavBottomSheet(context)),
    );
  }

  TvHudAction? _watchLaterAction() {
    final CommonIntroController? intro = _interactIntro;
    if (intro == null) return null;
    final bool hasLater = intro.hasLater.value;
    return _single(
      TvHudActionId.watchLater,
      icon: hasLater ? Icons.watch_later_rounded : Icons.watch_later_outlined,
      name: hasLater ? '已在稍后再看' : '稍后再看',
      active: hasLater,
      onPressed: intro.viewLater,
    );
  }

  // ---------------------------------------------------------------------------
  // 画面与声音

  TvHudAction? _audioQualityAction() {
    final TvHudHeaderPanels? panels = _headerPanels;
    final VideoDetailController? ctr = _videoDetailCtr;
    final AudioQuality? current = ctr?.currentAudioQa;
    if (panels == null ||
        ctr == null ||
        ctr.isFileSource ||
        current == null ||
        (TvExoRecovery.playUrlOf(ctr)?.dash?.audio?.isEmpty ?? true)) {
      return null;
    }
    return _single(
      TvHudActionId.audioQuality,
      icon: Icons.album_outlined,
      name: '音质',
      value: current.desc,
      labelFormat: TvHudLabelFormat.colon,
      onPressed: _onExo
          ? () => _showExoAudioDialog(ctr)
          : () => _openUpstreamPanel(panels.showSetAudioQa),
    );
  }

  TvHudAction? _decodeFormatAction() {
    final TvHudHeaderPanels? panels = _headerPanels;
    final VideoDetailController? ctr = _videoDetailCtr;
    if (panels == null ||
        ctr == null ||
        ctr.isFileSource ||
        TvExoRecovery.playUrlOf(ctr)?.dash == null ||
        TvExoRecovery.playUrlOf(ctr)?.supportFormats == null) {
      return null;
    }
    final String? decoding = _onExo ? _decodingName(ctr) : null;
    return _single(
      TvHudActionId.decodeFormat,
      icon: Icons.av_timer_outlined,
      name: '解码格式',
      value: decoding,
      labelFormat: decoding == null
          ? TvHudLabelFormat.nameOnly
          : TvHudLabelFormat.colon,
      onPressed: _onExo
          ? () => _showExoDecodeDialog(ctr)
          : () => _openUpstreamPanel(panels.showSetDecodeFormats),
    );
  }

  /// Animation only, as upstream (`PlPlayerController.isAnim`). mpv's
  /// shaders aren't on ExoPlayer's path (M17.6, decision 12).
  TvHudAction? _superResolutionAction() {
    if (!_isVideo || !_pl.isAnim || !_hasPlayer || _onExo) return null;
    return _single(
      TvHudActionId.superResolution,
      icon: Icons.auto_awesome_rounded,
      name: '超分辨率',
      value: _pl.superResolutionType.value.label,
      labelFormat: TvHudLabelFormat.colon,
      onPressed: _showSuperResolutionDialog,
    );
  }

  Future<void> _showSuperResolutionDialog() async {
    final SuperResolutionType current = _pl.superResolutionType.value;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        style: _style,
        title: '超分辨率',
        items: [
          for (final SuperResolutionType type in SuperResolutionType.values)
            _TvDialogOptionItem(
              title: type.label,
              selected: type == current,
              onSelect: () {
                Navigator.of(dialogContext).pop();
                _pl.setShader(type);
                SmartDialog.showToast('超分辨率：${type.label}');
              },
            ),
        ],
      );
    });
  }

  /// Upstream's 100–300 % boost. ExoPlayer stops at 100 % (M17.6, decision
  /// 12), so the entry hides there.
  TvHudAction? _playerVolumeAction() {
    final Player? player = _pl.videoPlayerController;
    if (player == null || _pl.isPipMode || _onExo) return null;
    return _single(
      TvHudActionId.playerVolume,
      icon: Icons.volume_up_rounded,
      name: '播放器音量',
      value: '${Pref.playerVolume.toStringAsFixed(0)}%',
      labelFormat: TvHudLabelFormat.colon,
      onPressed: () => _openUpstreamDialog(
        () => _upstream.showPlayerVolume(context, player),
      ),
    );
  }

  TvHudAction? _shutdownTimerAction() {
    if (_pl.isPipMode || Get.key.currentState == null) return null;
    return _single(
      TvHudActionId.shutdownTimer,
      icon: Icons.hourglass_top_rounded,
      name: '定时关闭',
      active: shutdownTimerService.isActive,
      onPressed: () => _openUpstreamPanel(
        () => _upstream.showShutdownTimer(
          context,
          isFullScreen: _isFullScreen,
          isLive: _pl.isLive,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 其他

  TvHudAction? _reloadAction() {
    final VoidCallback? reload;
    if (_isVideo) {
      final VideoDetailController? ctr = _videoDetailCtr;
      reload = ctr == null || ctr.isFileSource
          ? null
          : () => ctr.queryVideoUrl(fromReset: true);
    } else {
      reload = widget.onRefresh;
    }
    if (reload == null) return null;
    return _single(
      TvHudActionId.reload,
      icon: Icons.refresh_rounded,
      name: TvHudActionId.reload.titleFor(live: !_isVideo),
      onPressed: () {
        _hideHud();
        reload!();
      },
    );
  }

  TvHudAction? _playerInfoAction() {
    final Player? player = _pl.videoPlayerController;
    if (player == null || _pl.isPipMode) return null;
    return _single(
      TvHudActionId.playerInfo,
      icon: Icons.info_outline_rounded,
      name: '播放信息',
      onPressed: player is TvExoPlayer
          ? () => _showExoPlayerInfo(player)
          : () => _openUpstreamPanel(
              () => _upstream.showPlayerInfo(context, player),
            ),
    );
  }

  TvHudAction _hudStyleAction() => _single(
    TvHudActionId.hudStyle,
    icon: Icons.style_rounded,
    name: '播控样式',
    value: _style.name,
    labelFormat: TvHudLabelFormat.colon,
    onPressed: _openStylePicker,
  );

  TvHudAction? _seekPreviewAction() {
    if (!_isVideo || _isFileSource) return null;
    final bool enabled = _seekPreviewEnabled;
    return _single(
      TvHudActionId.seekPreview,
      icon: Icons.preview_outlined,
      name: '缩略图预览',
      value: enabled ? '开' : '关',
      labelFormat: TvHudLabelFormat.colon,
      active: enabled,
      onPressed: _toggleSeekPreview,
    );
  }

  TvHudAction _editButtonsAction() => _single(
    TvHudActionId.editButtons,
    icon: Icons.edit_rounded,
    name: '编辑按钮',
    onPressed: _openEditor,
  );

  /// Upstream's whole `⋮` sheet, for anything the table leaves out (CDN 设置
  /// and the like).
  TvHudAction? _fullSettingsAction() {
    final TvHudHeaderPanels? panels = _headerPanels;
    if (panels == null) return null;
    return _single(
      TvHudActionId.fullSettings,
      icon: Icons.settings_rounded,
      name: '更多选项',
      onPressed: () => _openUpstreamPanel(panels.showSettingSheet),
    );
  }
}
