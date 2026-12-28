import 'dart:async';
import 'dart:io';
import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart'
    show
        Segment,
        SegmentProgressBar,
        ViewPointSegment,
        ViewPointSegmentProgressBar;
import 'package:PiliPlus/common/widgets/scaffold/mini_scaffold.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/super_resolution_type.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/user/danmaku_rule.dart';
import 'package:PiliPlus/models_new/live/live_room_info_h5/anchor_info.dart';
import 'package:PiliPlus/models_new/live/live_room_info_h5/base_info.dart';
import 'package:PiliPlus/models_new/live/live_room_info_h5/data.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/codec.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/format.dart'
    as live_format;
import 'package:PiliPlus/models_new/live/live_room_play_info/stream.dart'
    as live_stream;
import 'package:PiliPlus/models_new/live/live_room_play_info/url_info.dart';
import 'package:PiliPlus/models_new/live/live_superchat/item.dart';
import 'package:PiliPlus/models/common/pgc_episode_type.dart';
import 'package:PiliPlus/models_new/media_list/media_list.dart';
import 'package:PiliPlus/models_new/pgc/pgc_info_model/episode.dart' as pgc_ep;
import 'package:PiliPlus/models_new/pgc/pgc_info_model/result.dart';
import 'package:PiliPlus/models_new/video/video_detail/data.dart';
import 'package:PiliPlus/models_new/video/video_detail/episode.dart';
import 'package:PiliPlus/models_new/video/video_detail/page.dart';
import 'package:PiliPlus/models/video/play/url.dart' as play_url;
import 'package:PiliPlus/models_new/video/video_play_info/subtitle.dart';
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/choice.dart';
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/data.dart';
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/edges.dart';
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/question.dart';
import 'package:PiliPlus/pages/common/common_intro_controller.dart';
import 'package:PiliPlus/pages/danmaku/danmaku_model.dart';
import 'package:PiliPlus/pages/live_room/controller.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/introduction/pgc/controller.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/controller.dart';
import 'package:PiliPlus/pages/video/widgets/time_battery_mixin.dart'
    show TimeBatteryMixin;
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_source.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_repeat.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_status.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_qualities.dart';
import 'package:PiliPlus/tv/tv_exo_touch.dart';
import 'package:PiliPlus/tv/tv_exo_view.dart';
import 'package:PiliPlus/tv/tv_navigation.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:fl_chart/fl_chart.dart' show LineChart;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide Subtitle;

import 'tv_path_harness.dart';

class FakePlayerState extends Fake implements PlayerState {
  @override
  Duration position = const Duration(seconds: 30);

  @override
  Duration duration = const Duration(seconds: 300);

  @override
  bool completed = false;
}

class FakePlayer extends Fake implements Player {
  final FakePlayerState playerState = FakePlayerState();

  @override
  PlayerState get state => playerState;
}

class FakePlPlayerController extends Fake implements PlPlayerController {
  final FakePlayer fakePlayer = FakePlayer();

  @override
  bool enableBlock = false;

  /// An ExoPlayer for the M17.10 tests; [fakePlayer] (mpv's stand-in)
  /// otherwise.
  Player? exoPlayer;

  @override
  Player? get videoPlayerController =>
      noPlayer ? null : (exoPlayer ?? fakePlayer);

  @override
  final RxBool isFullScreen = false.obs;

  @override
  final RxBool showControls = false.obs;

  @override
  bool isLive = false;

  @override
  Duration fastForBackwardDuration = const Duration(seconds: 10);

  @override
  final RxInt duration = 300.obs;

  @override
  final RxInt position = 30.obs;

  @override
  final RxInt buffered = 100.obs;

  @override
  PlayerStatus playerStatus = PlayerStatus.playing;

  @override
  List<double> speedList = const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  double playbackSpeed = 1.0;

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    playbackSpeed = speed;
  }

  @override
  final Rx<VideoFitType> videoFit = Rx<VideoFitType>(VideoFitType.contain);

  @override
  void toggleVideoFit(VideoFitType fit) {
    videoFit.value = fit;
  }

  @override
  final RxBool enableShowDanmakuAdaptive = true.obs;

  @override
  final RxDouble danmakuOpacity = 1.0.obs;

  @override
  DanmakuController<DanmakuExtra>? danmakuController;

  @override
  bool tempPlayerConf = false;

  @override
  int? cid = 1001;

  final Set<ValueChanged<PlayerStatus>> statusListeners = {};

  @override
  void addStatusLister(ValueChanged<PlayerStatus> listener) {
    statusListeners.add(listener);
  }

  @override
  void removeStatusLister(ValueChanged<PlayerStatus> listener) {
    statusListeners.remove(listener);
  }

  /// Same order as `PlPlayerController`'s `playing` stream handler: the
  /// `playerStatus` field changes first, then the status listeners run.
  void emitPlayerStatus(PlayerStatus status) {
    playerStatus = status;
    for (final listener in statusListeners.toList()) {
      listener(status);
    }
  }

  /// When set, [onDoubleTapCenter] flips [playerStatus] after this delay, like
  /// media_kit reporting the new `playing` state asynchronously. The default
  /// (`null`) keeps the status untouched so counters stay the only side effect.
  Duration? statusFlipDelay;

  int doubleTapCenterCount = 0;
  @override
  Future<void> onDoubleTapCenter() async {
    doubleTapCenterCount++;
    if (statusFlipDelay case final delay?) {
      final next = playerStatus.isPlaying
          ? PlayerStatus.paused
          : PlayerStatus.playing;
      Timer(delay, () => emitPlayerStatus(next));
    }
  }

  /// [play] and [pause] are idempotent in the real controller (media_kit
  /// ignores a play while playing). Like [onDoubleTapCenter], they report the
  /// new status after [statusFlipDelay] when it is set.
  int playCount = 0;
  @override
  Future<void> play({bool repeat = false, bool hideControls = true}) async {
    playCount++;
    if (statusFlipDelay case final delay?) {
      Timer(delay, () => emitPlayerStatus(PlayerStatus.playing));
    }
  }

  int pauseCount = 0;
  @override
  Future<void> pause({bool notify = true, bool isInterrupt = false}) async {
    pauseCount++;
    if (statusFlipDelay case final delay?) {
      Timer(delay, () => emitPlayerStatus(PlayerStatus.paused));
    }
  }

  final List<Duration> seekTargets = [];
  Completer<void>? pendingSeekCompleter;
  @override
  void onForwardBackward(Duration target) {
    seekTargets.add(target);
  }

  @override
  Future<void> seekTo(Duration position) async {
    seekTargets.add(position);
    if (pendingSeekCompleter case final completer?) {
      await completer.future;
    }
  }

  bool? fullScreenTriggerStatus;
  @override
  Future<void> triggerFullScreen({
    bool status = false,
    bool isManualFS = false,
    bool inAppFullScreen = false,
    DeviceOrientation? orientation,
  }) async {
    fullScreenTriggerStatus = status;
    isFullScreen.value = status;
  }

  bool popInvoked = false;
  @override
  void onPopInvokedWithResult(bool didPop, dynamic result) {
    popInvoked = true;
  }

  @override
  bool tripling = false;

  @override
  final RxBool longPressStatus = false.obs;

  @override
  Future<void> setLongPressStatus(bool status) async {
    longPressStatus.value = status;
  }

  @override
  int? cacheVideoQa;

  @override
  bool isPipMode = false;

  /// Upstream's reads its `late dataSource`, which only `setDataSource`
  /// sets; the HUD reads the page's instead (`F13`).
  @override
  bool get isFileSource =>
      throw StateError('PlPlayerController.isFileSource before setDataSource');

  @override
  DataSource dataSource = NetworkSource(videoSource: '', audioSource: null);

  @override
  bool showDmChart = true;

  @override
  bool showViewPoints = true;

  @override
  bool darkVideoPage = false;

  @override
  RuleFilter filters = RuleFilter.empty();

  @override
  PlayRepeat playRepeat = PlayRepeat.pause;

  @override
  void setPlayRepeat(PlayRepeat type) {
    playRepeat = type;
  }

  @override
  int subtitlePaddingB = 30;

  @override
  void updateSubtitleStyle() {}

  @override
  bool isAnim = false;

  @override
  final Rx<SuperResolutionType> superResolutionType =
      SuperResolutionType.disable.obs;

  @override
  Future<void> setShader([SuperResolutionType? type, Player? pp]) async {
    if (type != null) superResolutionType.value = type;
  }

  /// [videoPlayerController] returns `null` while this is set.
  bool noPlayer = false;
}

class FakeVideoDetailController extends Fake implements VideoDetailController {
  FakeVideoDetailController({required this.plPlayerController});

  @override
  final PlPlayerController plPlayerController;

  @override
  final RxInt cid = 1001.obs;

  @override
  bool isFileSource = false;

  @override
  final Rxn<VideoQuality> currentVideoQa = Rxn<VideoQuality>(
    VideoQuality.high1080,
  );

  @override
  List<VideoDecodeFormatType> preferCodecs = const [
    VideoDecodeFormatType.AVC,
  ];

  @override
  late play_url.VideoItem firstVideo;

  @override
  VideoDecodeFormatType currentDecodeFormats = VideoDecodeFormatType.AVC;

  int updatePlayerCount = 0;
  @override
  void updatePlayer() {
    updatePlayerCount++;
  }

  final GlobalKey<TimeBatteryMixin> headerCtrKey =
      GlobalKey<TimeBatteryMixin>();

  @override
  RxList<Subtitle> subtitles = RxList<Subtitle>();

  @override
  final RxInt vttSubtitlesIndex = 0.obs;

  @override
  Future<void> setSubtitle(int index) async {
    vttSubtitlesIndex.value = index;
  }

  @override
  final Rx<LoadingState<List<double>>?> dmTrend =
      Rx<LoadingState<List<double>>?>(null);

  @override
  final RxBool showDmTrendChart = true.obs;

  @override
  AudioQuality? currentAudioQa;

  @override
  final Rxn<List<play_url.LanguageItem>> languages =
      Rxn<List<play_url.LanguageItem>>();

  @override
  final Rxn<String> currLang = Rxn<String>();

  @override
  void setLanguage(String language) {
    currLang.value = language;
  }

  @override
  final RxList<ViewPointSegment> viewPointList = <ViewPointSegment>[].obs;

  @override
  final RxList<Segment> segmentProgressList = <Segment>[].obs;

  @override
  final List<Object> listData = [];

  @override
  void onRemoveItem(int index, Object item) => listData.removeAt(index);

  int showSBDetailCount = 0;
  @override
  void showSBDetail() {
    showSBDetailCount++;
    // As upstream: a dialog on Get's navigator.
    showDialog<void>(
      context: Get.context!,
      builder: (_) => const SimpleDialog(children: [Text('showSBDetail')]),
    );
  }

  @override
  final RxBool showVP = true.obs;

  int reloadCount = 0;

  /// The quality upstream's pick would use, at the reload.
  int? reloadQa;
  @override
  Future<void> queryVideoUrl({
    bool fromReset = false,
    bool autoFullScreenFlag = false,
  }) async {
    if (fromReset) reloadCount++;
    reloadQa = plPlayerController.cacheVideoQa;
  }

  /// Upstream's `late data`: `null` stands for before the first play URL,
  /// when reading it throws (`F13`, `V32`).
  play_url.PlayUrlModel? playUrl = _defaultPlayUrl();

  @override
  play_url.PlayUrlModel get data =>
      playUrl ?? (throw StateError('LateInitializationError: data'));

  @override
  set data(play_url.PlayUrlModel value) => playUrl = value;

  @override
  EdgeInfoData? steinEdgeInfo;

  @override
  final RxBool showSteinEdgeInfo = false.obs;

  final List<int?> steinEdges = [];
  @override
  Future<void> getSteinEdgeInfo([int? edgeId]) async {
    steinEdges.add(edgeId);
  }

  @override
  bool isPlayAll = false;

  @override
  final RxList<MediaListItemModel> mediaList = <MediaListItemModel>[].obs;
}

play_url.PlayUrlModel _defaultPlayUrl() => play_url.PlayUrlModel.fromJson({
  'dash': {
    'duration': 300,
    'video': [
      {'id': VideoQuality.high1080.code},
      {'id': VideoQuality.high720.code},
    ],
  },
  'support_formats': [
    {
      'quality': VideoQuality.high1080.code,
      'new_description': '1080P 高清',
      'format': 'mp4',
    },
    {
      'quality': VideoQuality.high720.code,
      'new_description': '720P 高清',
      'format': 'mp4',
    },
  ],
});

class FakeUgcIntroController extends Fake implements UgcIntroController {
  FakeUgcIntroController({required this.videoDetailCtr});

  @override
  final VideoDetailController videoDetailCtr;

  @override
  bool isShowOnlineTotal = false;

  @override
  final RxString total = '1'.obs;

  @override
  final Rx<VideoDetailData> videoDetail = Rx<VideoDetailData>(
    VideoDetailData(
      title: '测试视频标题',
      pages: [
        Part(cid: 1001, page: 1, part: '第一集：初始篇'),
        Part(cid: 1002, page: 2, part: '第二集：进阶篇'),
        Part(cid: 1003, page: 3, part: '第三集：完结篇'),
      ],
    ),
  );

  BaseEpisodeItem? changedEpisode;
  @override
  Future<bool> onChangeEpisode(
    BaseEpisodeItem item, {
    bool isStein = false,
  }) async {
    changedEpisode = item;
    return true;
  }

  int prevPlayCount = 0;
  @override
  bool prevPlay({bool skipPart = false}) {
    prevPlayCount++;
    return true;
  }

  int nextPlayCount = 0;
  @override
  bool nextPlay({bool skipPart = false}) {
    nextPlayCount++;
    return true;
  }

  @override
  final RxBool hasLike = false.obs;

  @override
  final RxNum coinNum = RxNum(0);
  @override
  bool get hasCoin => coinNum.value != 0;

  @override
  final RxBool hasFav = false.obs;

  @override
  final Animation<double> tripleAnimation = const AlwaysStoppedAnimation(0.0);

  @override
  bool isTripling = false;

  int startTripleCount = 0;
  @override
  void onStartTriple() {
    startTripleCount++;
  }

  /// Each end of a 点赞 hold: `true` for a release, which upstream turns into
  /// a like; `false` cuts it short with none.
  final List<bool> cancelTriples = [];
  @override
  void onCancelTriple([bool isTapUp = false]) {
    cancelTriples.add(isTapUp);
  }

  int coinCount = 0;

  /// Upstream's coin flow pushes `PayCoinsPage` on `Get.key`.
  VoidCallback? onCoin;
  @override
  void actionCoinVideo() {
    coinCount++;
    onCoin?.call();
  }

  int favSheetCount = 0;
  @override
  void showFavBottomSheet(BuildContext context, {bool isLongPress = false}) {
    favSheetCount++;
  }

  int likeCount = 0;
  @override
  Future<void> actionLikeVideo() async {
    likeCount++;
  }

  @override
  final RxBool hasLater = false.obs;

  @override
  Future<void> viewLater() async {
    hasLater.toggle();
  }

  int playRelatedCount = 0;
  @override
  bool playRelated() {
    playRelatedCount++;
    return true;
  }
}

/// A 番剧 playing its PV (`episodeType: .section`), with two main episodes.
class _FakePgcIntroController extends Fake implements PgcIntroController {
  _FakePgcIntroController({required this.videoDetailCtr});

  @override
  final VideoDetailController videoDetailCtr;

  @override
  PgcEpisodeType episodeType = .section;

  @override
  bool isShowOnlineTotal = false;

  @override
  final RxString total = '1'.obs;

  @override
  final Rx<VideoDetailData> videoDetail = VideoDetailData(title: '番剧').obs;

  @override
  final PgcInfoModel pgcItem = PgcInfoModel(
    episodes: [
      pgc_ep.EpisodeItem(cid: 2001, showTitle: '第1话'),
      pgc_ep.EpisodeItem(cid: 2002, showTitle: '第2话'),
    ],
  );

  @override
  final RxBool hasLike = false.obs;

  @override
  final RxNum coinNum = RxNum(0);
  @override
  bool get hasCoin => coinNum.value != 0;

  BaseEpisodeItem? changedEpisode;
  PgcEpisodeType? changedType;
  @override
  Future<bool> onChangeEpisode(
    BaseEpisodeItem episode, {
    PgcEpisodeType? episodeType,
  }) async {
    changedEpisode = episode;
    changedType = episodeType;
    return true;
  }
}

Widget _buildTestApp({
  required FakePlPlayerController plPlayerController,
  CommonIntroController? introController,
  Widget? child,
  VoidCallback? onSendDanmaku,
  NavigatorObserver? observer,
  TvHudUpstream? upstream,
  VoidCallback? onRefresh,
  ValueGetter<bool>? onSkipSegment,
  LiveRoomController? liveRoom,
}) {
  return MaterialApp(
    // Upstream's panels open on `Get.key` (PageUtils.showVideoBottomSheet).
    navigatorKey: Get.key,
    navigatorObservers: [
      ?observer,
      FlutterSmartDialog.observer,
    ],
    builder: FlutterSmartDialog.init(),
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
    ),
    home: Scaffold(
      body: TvNavigation(
        child: TvPlayerHud(
          plPlayerController: plPlayerController,
          introController: introController,
          onSendDanmaku: onSendDanmaku ?? () {},
          onRefresh: onRefresh,
          onSkipSegment: onSkipSegment,
          debugUpstream: upstream,
          debugLiveRoom: liveRoom,
          debugStyle: TvHudStyle.classic,
          child: child ?? Container(color: Colors.black),
        ),
      ),
    ),
  );
}

Future<void> _pumpHud(
  WidgetTester tester, {
  required FakePlPlayerController plPlayerController,
  CommonIntroController? introController,
  Widget? child,
  VoidCallback? onSendDanmaku,
  NavigatorObserver? observer,
  TvHudUpstream? upstream,
  VoidCallback? onRefresh,
  ValueGetter<bool>? onSkipSegment,
  LiveRoomController? liveRoom,
}) async {
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    _buildTestApp(
      plPlayerController: plPlayerController,
      introController: introController,
      child: child,
      onSendDanmaku: onSendDanmaku,
      observer: observer,
      upstream: upstream,
      onRefresh: onRefresh,
      onSkipSegment: onSkipSegment,
      liveRoom: liveRoom,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('tv_hud_test_');
    Hive.init(tempDir.path);
    try {
      // In memory: the HUD saves its groups from inside widget tests, whose
      // fake clock would never let a file write finish.
      GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    } catch (_) {}
    try {
      GStorage.video = await Hive.openBox('video');
    } catch (_) {}
    try {
      GStorage.localCache = await Hive.openBox('localCache');
    } catch (_) {}
  });

  setUp(() async {
    TvPlatform.setTvModeForTesting(true);
    await GStorage.setting.deleteAll(const [
      TvHudGroups.topRightKey,
      TvHudGroups.bottomKey,
      TvHudGroups.showLabelsKey,
      TvHudGroups.buttonsAboveBarKey,
      TvHudGroups.liveTopRightKey,
      TvHudGroups.liveBottomKey,
      SettingBoxKey.liveStream,
    ]);
  });

  tearDown(() {
    TvPlatform.setTvModeForTesting(false);
  });

  group('TvPlayerHud Transport Controls & Focus Traversal (F15)', () {
    testWidgets(
      'fullscreen surface opens HUD via the Up key and focuses the time bar',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = true;

        await tester.pumpWidget(
          _buildTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // Initially in fullscreen, HUD overlay is not visible.
        expect(_timeBar, findsNothing);

        // Press Up arrow on remote -> opens HUD overlay.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        // The time bar has focus; the default bottom row is drawn (画质,
        // 字幕 and the episodes hide without a video page).
        expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
        expect(find.byKey(TvHudAction.keyOf('speed')), findsOneWidget);
        expect(find.byKey(TvHudAction.keyOf('videoFit')), findsOneWidget);
        expect(
          _textIn(TvHudAction.keyOf('speed'), '倍速: 1.0x'),
          findsOneWidget,
        );

        // Down: the bottom row's first button.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(_focusOn(TvHudAction.keyOf('speed')), isTrue);

        // Up: back to the time bar.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
      },
    );

    testWidgets(
      'split-screen mode shows the two-button quick strip; the menu key '
      'opens the HUD',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = false;

        await tester.pumpWidget(
          _buildTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // 全屏 and 播放/暂停, icon-only; 播控 and 返回 are gone.
        expect(find.byKey(TvPlayerHud.quickFullscreenKey), findsOneWidget);
        expect(find.byKey(TvPlayerHud.quickPlayPauseKey), findsOneWidget);
        expect(find.text('播控'), findsNothing);
        expect(find.text('返回'), findsNothing);
        expect(_focusOn(TvPlayerHud.quickFullscreenKey), isTrue);
        // 播放/暂停 shows the current state.
        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.quickPlayPauseKey),
            matching: find.byIcon(Icons.pause_rounded),
          ),
          findsOneWidget,
        );
        pl.emitPlayerStatus(PlayerStatus.paused);
        await tester.pump();
        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.quickPlayPauseKey),
            matching: find.byIcon(Icons.play_arrow_rounded),
          ),
          findsOneWidget,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
        await tester.pumpAndSettle();
        expect(_timeBar, findsOneWidget);
        expect(find.byKey(TvPlayerHud.quickFullscreenKey), findsNothing);
        expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
      },
    );
  });

  group('TvPlayerHud Virtual Seek Target Acceleration & Clamping (F15)', () {
    testWidgets(
      'virtual seek target accelerates across repeat events (<450ms) with 1x -> 2x -> 3x multipliers',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 30)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300
          ..fastForBackwardDuration = const Duration(seconds: 10);

        await tester.pumpWidget(
          _buildTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // Step 1: 1st forward seek (consecutive = 1, multiplier = 1x -> +10s)
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 40));
        expect(_seekText('00:40 / 05:00'), findsOneWidget);
        // White Material icons, not the emoji Android draws as orange squares.
        expect(_seekIcon(Icons.fast_forward_rounded), findsOneWidget);
        expect(find.textContaining('⏩'), findsNothing);

        // Step 2: 2nd forward seek at 100ms (<450ms gap, consecutive = 2, multiplier = 1x -> +10s)
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 50));
        expect(_seekText('00:50 / 05:00'), findsOneWidget);

        // Step 3: 3rd forward seek at 100ms (<450ms gap, consecutive = 3, multiplier = 2x -> +20s)
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 70));
        expect(_seekText('01:10 / 05:00'), findsOneWidget);

        // Step 4: 4th forward seek at 100ms (consecutive = 4, multiplier = 2x -> +20s)
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 90));
        expect(_seekText('01:30 / 05:00'), findsOneWidget);

        // Step 5: 5th forward seek at 100ms (consecutive = 5, multiplier = 2x -> +20s)
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 110));
        expect(_seekText('01:50 / 05:00'), findsOneWidget);

        // Step 6: 6th forward seek at 100ms (consecutive = 6, multiplier = 3x -> +30s)
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 140));
        expect(_seekText('02:20 / 05:00'), findsOneWidget);

        // Verify all 6 targets recorded properly with progressive scaling
        expect(pl.seekTargets, [
          const Duration(seconds: 40),
          const Duration(seconds: 50),
          const Duration(seconds: 70),
          const Duration(seconds: 90),
          const Duration(seconds: 110),
          const Duration(seconds: 140),
        ]);
      },
    );

    testWidgets(
      'virtual seek target clamps to [0, totalDuration]',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 295)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300
          ..fastForBackwardDuration = const Duration(seconds: 10);

        await tester.pumpWidget(
          _buildTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // Forward seek from 295s with +10s delta -> clamped to 300s (totalDuration)
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 300));
        expect(_seekText('05:00 / 05:00'), findsOneWidget);

        // Reset and test backward seek clamping to 0
        await tester.pump(const Duration(milliseconds: 1500));
        pl
          ..fakePlayer.playerState.position = const Duration(seconds: 5)
          ..seekTargets.clear();

        // Backward seek from 5s with -10s delta -> clamped to 0s
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();
        expect(pl.seekTargets.last, Duration.zero);
        expect(_seekText('00:00 / 05:00'), findsOneWidget);
        expect(_seekIcon(Icons.fast_rewind_rounded), findsOneWidget);
        expect(_seekIcon(Icons.fast_forward_rounded), findsNothing);
      },
    );
  });

  group('TvPlayerHud Virtual Seek Target Resets (F15)', () {
    testWidgets(
      'virtual seek target and OSD banner reset after 1400ms idle timeout',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 30)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300;

        await tester.pumpWidget(
          _buildTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(_seekText('00:40 / 05:00'), findsOneWidget);

        // Before 1400ms timer expires, OSD text is still visible
        await tester.pump(const Duration(milliseconds: 1000));
        expect(_seekText('00:40 / 05:00'), findsOneWidget);

        // After 1400ms timer expires (1000ms + 500ms = 1500ms), OSD banner disappears
        await tester.pump(const Duration(milliseconds: 500));
        expect(_seekText('00:40 / 05:00'), findsNothing);

        // Subsequent seek starts fresh from state.position (30s) + 10s = 40s (1x)
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 40));
      },
    );

    testWidgets(
      'a held Right that starts the next episode seeks it from its own place '
      '(M19.16, lead 1)',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..dataSource = NetworkSource(videoSource: 'ep1', audioSource: null)
          ..fakePlayer.playerState.position = const Duration(seconds: 280)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300;

        await tester.pumpWidget(_buildTestApp(plPlayerController: pl));
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 300));
        // The end: 播放顺序 opens the next episode at its start.
        pl
          ..dataSource = NetworkSource(videoSource: 'ep2', audioSource: null)
          ..fakePlayer.playerState.position = Duration.zero;
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, lessThan(const Duration(seconds: 60)));
      },
    );

    testWidgets(
      'virtual seek target resets when key cadence gap is >=450ms',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 30)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300;

        await tester.pumpWidget(
          _buildTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // Step 1
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 40));

        // Let the cadence window (450 ms) pass on the binding's sampling clock.
        await tester.pump(const Duration(milliseconds: 500));

        // Step 2: cadence exceeded -> consecutive steps reset to 1 and virtual target reset
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        // Since virtual seek target was cleared, it recalculates from state.position (30s) + 10s = 40s
        expect(pl.seekTargets.last, const Duration(seconds: 40));
      },
    );

    testWidgets(
      'virtual seek target resets on play/pause toggle and hideHud',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 30)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300;

        await tester.pumpWidget(
          _buildTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // Seek forward
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(_seekText('00:40 / 05:00'), findsOneWidget);

        // Play/Pause toggle resets virtual seek target
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);

        // Open HUD and close via Escape: verify hideHud resets state cleanly
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(_timeBar, findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(_timeBar, findsNothing);
      },
    );
  });

  group('TvPlayerHud PopScope Back Key Handling (F15)', () {
    testWidgets(
      'PopScope intercepts back key when HUD is open to dismiss HUD without popping route',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = true;

        late BuildContext playerContext;

        await tester.pumpWidget(
          MaterialApp(
            navigatorObservers: [FlutterSmartDialog.observer],
            builder: FlutterSmartDialog.init(),
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  playerContext = context;
                  return TvNavigation(
                    child: TvPlayerHud(
                      plPlayerController: pl,
                      onSendDanmaku: () {},
                      child: Container(color: Colors.black),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // PopScope canPop is true when HUD is closed
        PopScope popScope = tester.widget<PopScope>(
          find.byWidgetPredicate((w) => w is PopScope),
        );
        expect(popScope.canPop, isTrue);

        // Open HUD
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(_timeBar, findsOneWidget);

        // PopScope canPop is now false when HUD is open
        popScope = tester.widget<PopScope>(
          find.byWidgetPredicate((w) => w is PopScope),
        );
        expect(popScope.canPop, isFalse);

        // Invoke maybePop() while HUD is open
        final navigator = Navigator.of(playerContext);
        final popResult = await navigator.maybePop();

        // Pop was handled/intercepted by PopScope (canPop was false)
        expect(popResult, isTrue);
        await tester.pumpAndSettle();

        // HUD is now dismissed and canPop is restored to true
        expect(_timeBar, findsNothing);
        popScope = tester.widget<PopScope>(
          find.byWidgetPredicate((w) => w is PopScope),
        );
        expect(popScope.canPop, isTrue);

        // Verify player route is STILL mounted (route was not popped)
        expect(find.byType(TvPlayerHud), findsOneWidget);
      },
    );

    testWidgets(
      'PopScope allows back key to pop route when HUD is closed',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = false;

        late BuildContext playerContext;

        await tester.pumpWidget(
          MaterialApp(
            navigatorObservers: [FlutterSmartDialog.observer],
            builder: FlutterSmartDialog.init(),
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<void>(
                          builder: (pCtx) {
                            playerContext = pCtx;
                            return Scaffold(
                              body: TvPlayerHud(
                                plPlayerController: pl,
                                onSendDanmaku: () {},
                                child: Container(color: Colors.black),
                              ),
                            );
                          },
                        ),
                      );
                    },
                    child: const Text('GoToPlayer'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('GoToPlayer'));
        await tester.pumpAndSettle();
        expect(find.byType(TvPlayerHud), findsOneWidget);

        // With HUD closed (_hudVisible == false), canPop is true, maybePop() pops the route
        final navigator = Navigator.of(playerContext);
        final popResult = await navigator.maybePop();
        expect(popResult, isTrue);
        await tester.pumpAndSettle();

        // Player route is now popped, returning to home screen
        expect(find.byType(TvPlayerHud), findsNothing);
        expect(find.text('GoToPlayer'), findsOneWidget);
      },
    );
  });

  group('TvPlayerHud Modal Dialog Lifecycles & Focus Traps (F15)', () {
    testWidgets(
      'Speed dialog opens, autofocuses current speed, updates speed, dismisses cleanly',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playbackSpeed = 1.0
          ..speedList = const [0.75, 1.0, 1.25, 1.5, 2.0];

        await _pumpHud(tester, plPlayerController: pl);

        // Open HUD
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final speedBtnFinder = find.byKey(TvHudAction.keyOf('speed'));
        expect(speedBtnFinder, findsOneWidget);
        expect(
          find.descendant(of: speedBtnFinder, matching: find.text('倍速: 1.0x')),
          findsOneWidget,
        );
        await tester.tap(speedBtnFinder);
        await tester.pumpAndSettle();

        // Dialog opened, focus on the current speed.
        expect(_textIn(TvPlayerHud.optionListKey, '选择播放倍速'), findsOneWidget);
        _expectOption(1, '1.0x');
        _expectOption(2, '1.25x');
        expect(_focusOn(TvPlayerHud.optionItemKey(1)), isTrue);

        // Select 1.25x
        await tester.tap(_optionRow(2));
        await tester.pumpAndSettle();

        // Dialog dismissed and speed updated
        expect(_optionList, findsNothing);
        expect(pl.playbackSpeed, 1.25);
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Video fit dialog opens, autofocuses current fit, updates fit, dismisses cleanly',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..videoFit.value = VideoFitType.contain;

        await _pumpHud(tester, plPlayerController: pl);

        // Open HUD
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final fitBtnFinder = find.byKey(TvHudAction.keyOf('videoFit'));
        expect(fitBtnFinder, findsOneWidget);
        expect(
          find.descendant(of: fitBtnFinder, matching: find.text('画面: 自动')),
          findsOneWidget,
        );
        await tester.tap(fitBtnFinder);
        await tester.pumpAndSettle();

        // Dialog opened, focus on the current fit.
        expect(_textIn(TvPlayerHud.optionListKey, '选择画面比例'), findsOneWidget);
        final int containRow = VideoFitType.values.indexOf(
          VideoFitType.contain,
        );
        expect(_focusOn(TvPlayerHud.optionItemKey(containRow)), isTrue);

        // Select '拉伸'
        final int fillRow = VideoFitType.values.indexOf(VideoFitType.fill);
        _expectOption(fillRow, '拉伸');
        await tester.tap(_optionRow(fillRow));
        await tester.pumpAndSettle();

        // Dialog dismissed and fit updated
        expect(_optionList, findsNothing);
        expect(pl.videoFit.value, VideoFitType.fill);
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Episodes dialog opens, lists episodes, autofocuses current episode, selects next episode',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..cid = 1001;
        final videoDetailCtr = FakeVideoDetailController(
          plPlayerController: pl,
        );
        final introCtr = FakeUgcIntroController(videoDetailCtr: videoDetailCtr);

        await _pumpHud(
          tester,
          plPlayerController: pl,
          introController: introCtr,
        );

        // Open HUD
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final epBtn = find.byKey(TvHudAction.keyOf('episodes.list'));
        expect(
          find.descendant(of: epBtn, matching: find.text('选集 (3)')),
          findsOneWidget,
        );
        await tester.tap(epBtn);
        await tester.pumpAndSettle();

        // Dialog opened, focus on the current episode.
        expect(_textIn(TvPlayerHud.optionListKey, '选集 (3)'), findsOneWidget);
        _expectOption(0, 'P1  第一集：初始篇');
        _expectOption(1, 'P2  第二集：进阶篇');
        _expectOption(2, 'P3  第三集：完结篇');
        expect(_optionRow(3), findsNothing);
        expect(_focusOn(TvPlayerHud.optionItemKey(0)), isTrue);

        // Select P2
        await tester.tap(_optionRow(1));
        await tester.pumpAndSettle();
        expect(_optionList, findsNothing);

        // Dialog dismissed and episode changed callback fired
        expect(introCtr.changedEpisode, isNotNull);
        expect((introCtr.changedEpisode as Part).cid, 1002);
      },
    );

    testWidgets('选集 during a 番剧\'s PV goes back to the main episodes '
        '(M19.16, lead 3)', (tester) async {
      final pl = FakePlPlayerController()
        ..isFullScreen.value = true
        ..cid = 3001;
      final intro = _FakePgcIntroController(
        videoDetailCtr: FakeVideoDetailController(plPlayerController: pl),
      );
      await _pumpHud(tester, plPlayerController: pl, introController: intro);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvHudAction.keyOf('episodes.list')));
      await tester.pumpAndSettle();
      _expectOption(1, '第2话');
      await tester.tap(_optionRow(1));
      await tester.pumpAndSettle();
      expect((intro.changedEpisode! as pgc_ep.EpisodeItem).cid, 2002);
      // Upstream's next and previous then follow the episodes, not the PV's
      // section, where the pick isn't found.
      expect(intro.changedType, PgcEpisodeType.episode);
    });
  });

  group('TvPlayerHud Long-Press D-pad Select for 3x Playback Speed (M7)', () {
    testWidgets(
      'fullscreen with HUD closed: holding Select activates 3x speed and releasing restores normal speed; short press toggles play/pause',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing;

        await _pumpHud(tester, plPlayerController: pl);

        // 1. Short-press Select (< 250ms) -> toggles play/pause without activating 3x speed.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pl.longPressStatus.value, isFalse);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.doubleTapCenterCount, 1);

        // 2. Hold Select (>= 250ms) -> activates 3x speed (setLongPressStatus(true))
        //    and does not toggle play/pause.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.doubleTapCenterCount, 1);

        // Repeat events while held keep 3x speed active without toggling play/pause.
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 200));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.doubleTapCenterCount, 1);

        // 3. Release Select -> restores normal speed (setLongPressStatus(false))
        //    without toggling play/pause.
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.doubleTapCenterCount, 1);
      },
    );

    testWidgets(
      'fullscreen with HUD open on the time bar: holding Select activates 3x speed and pauses HUD auto-hide timer',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing;

        await _pumpHud(tester, plPlayerController: pl);

        // Open HUD via Up arrow -> the time bar is focused.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);

        // Hold Select on the time bar -> activates 3x speed and keeps HUD
        // alive past the 5-second auto-hide timeout while held.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.doubleTapCenterCount, 0);

        await tester.pump(const Duration(seconds: 6));
        expect(pl.longPressStatus.value, isTrue);
        expect(_timeBar, findsOneWidget);

        // Release Select -> restores normal speed without pausing video.
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.doubleTapCenterCount, 0);

        // Short-press Select on the time bar -> toggles play/pause.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);
        expect(pl.longPressStatus.value, isFalse);
      },
    );

    testWidgets(
      'split-screen Quick Strip: holding Select on 全屏 or 播放/暂停 activates 3x speed; short press triggers pill action',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = false
          ..playerStatus = PlayerStatus.playing;

        await _pumpHud(tester, plPlayerController: pl);
        expect(_focusOn(TvPlayerHud.quickFullscreenKey), isTrue);

        // Hold Select on autofocused '全屏' pill -> activates 3x speed without entering fullscreen.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.isFullScreen.value, isFalse);

        // Release Select -> restores normal speed.
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.isFullScreen.value, isFalse);

        // Short-press Select on '全屏' pill -> enters fullscreen.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(pl.isFullScreen.value, isTrue);
      },
    );
  });

  group('TvPlayerHud code review fixes (M10: R8, R10, R11, R12)', () {
    testWidgets(
      'R8: the time bar keeps Hold-Select 3x speed after D-pad moves away and back',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing;

        await _pumpHud(tester, plPlayerController: pl);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);

        // Leave the bar and come back by D-pad: traversal, not autofocus,
        // now decides which node owns primary focus.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(_focusOn(TvHudAction.keyOf('speed')), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.doubleTapCenterCount, 0);

        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.doubleTapCenterCount, 0);

        // A short press still toggles play/pause, once, on key up.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);
      },
    );

    testWidgets(
      'R8: Quick Strip 全屏 and 播放/暂停 keep Hold-Select 3x speed after D-pad moves away and back',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = false
          ..playerStatus = PlayerStatus.playing;

        await _pumpHud(tester, plPlayerController: pl);
        expect(_focusOn(TvPlayerHud.quickFullscreenKey), isTrue);

        // 全屏 -> 播放/暂停: hold Select on 播放/暂停.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.quickPlayPauseKey), isTrue);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.doubleTapCenterCount, 0);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.doubleTapCenterCount, 0);

        // 播放/暂停 -> 全屏: hold Select on 全屏 without entering fullscreen.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.quickFullscreenKey), isTrue);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.isFullScreen.value, isFalse);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.isFullScreen.value, isFalse);

        // A short press on 全屏 still enters fullscreen.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(pl.isFullScreen.value, isTrue);
      },
    );

    testWidgets(
      'R8: touch taps on a pill still run its action',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = false;

        await _pumpHud(tester, plPlayerController: pl);

        await tester.tap(find.byKey(TvPlayerHud.quickPlayPauseKey));
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);
      },
    );

    testWidgets(
      'R10: episode dialog opens on the current episode even deep in a long list',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..cid = 1045;
        final videoDetailCtr = FakeVideoDetailController(
          plPlayerController: pl,
        )..cid.value = 1045;
        final introCtr = FakeUgcIntroController(videoDetailCtr: videoDetailCtr)
          ..videoDetail.value = VideoDetailData(
            title: '长剧集',
            pages: [
              for (var i = 1; i <= 60; i++)
                Part(cid: 1000 + i, page: i, part: '第$i集'),
            ],
          );

        await _pumpHud(
          tester,
          plPlayerController: pl,
          introController: introCtr,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvHudAction.keyOf('episodes.list')));
        await tester.pumpAndSettle();

        // The list is lazy: item 0 is far outside the viewport, so the current
        // episode is only built (and its autofocus only fires) if the list
        // starts scrolled to it.
        expect(_optionRow(0), findsNothing);
        _expectOption(44, 'P45  第45集');
        expect(_focusOn(TvPlayerHud.optionItemKey(44)), isTrue);
        final Rect viewport = tester.getRect(find.byType(ListView));
        expect(
          viewport.contains(tester.getRect(_optionRow(44)).center),
          isTrue,
        );

        // D-pad stepping continues from the current episode, not from item 0.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.optionItemKey(45)), isTrue);
      },
    );

    testWidgets(
      'R10: at the largest font size, option rows grow so no label is clipped',
      (tester) async {
        // The font size setting goes up to 1.6x. A fixed 52 px row left about
        // 21.6 px inside a focused pill, less than a 14 px label at 1.6x.
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..cid = 1030;
        final videoDetailCtr = FakeVideoDetailController(
          plPlayerController: pl,
        )..cid.value = 1030;
        final introCtr = FakeUgcIntroController(videoDetailCtr: videoDetailCtr)
          ..videoDetail.value = VideoDetailData(
            title: '长剧集',
            pages: [
              for (var i = 1; i <= 40; i++)
                Part(cid: 1000 + i, page: i, part: '第$i集'),
            ],
          );

        await _pumpHud(
          tester,
          plPlayerController: pl,
          introController: introCtr,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvHudAction.keyOf('episodes.list')));
        await tester.pumpAndSettle();

        // Still opens on the current episode, focused (the thicker border).
        _expectOption(29, 'P30  第30集');
        expect(_focusOn(TvPlayerHud.optionItemKey(29)), isTrue);

        final Iterable<RenderParagraph> labels = tester
            .renderObjectList<RenderParagraph>(
              find.descendant(
                of: find.byType(ListView),
                matching: find.byType(RichText),
              ),
            );
        expect(labels, isNotEmpty);
        for (final RenderParagraph label in labels) {
          expect(
            label.size.height,
            greaterThanOrEqualTo(label.textSize.height - 0.01),
            reason: 'label "${label.text.toPlainText()}" is clipped',
          );
        }

        // D-pad stepping still lands on the next episode.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.optionItemKey(30)), isTrue);
      },
    );

    testWidgets(
      'R10: short option lists and a first-item selection still start at the top',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playbackSpeed = 0.5
          ..speedList = const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

        await _pumpHud(tester, plPlayerController: pl);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(
          _textIn(TvHudAction.keyOf('speed'), '倍速: 0.5x'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(TvHudAction.keyOf('speed')));
        await tester.pumpAndSettle();

        expect(_textIn(TvPlayerHud.optionListKey, '选择播放倍速'), findsOneWidget);
        _expectOption(0, '0.5x');
        expect(_focusOn(TvPlayerHud.optionItemKey(0)), isTrue);
        // Six rows fit, so the last is built too: the list starts at the top.
        _expectOption(5, '2.0x');
      },
    );

    testWidgets(
      'R11: the time bar\'s play/pause icon follows the player status event, not the key press',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing
          ..statusFlipDelay = const Duration(milliseconds: 80);

        await _pumpHud(tester, plPlayerController: pl);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(_timeBarIcon(Icons.pause_rounded), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);
        // The player has not reported the new state yet, so the icon must not
        // claim it has.
        expect(_timeBarIcon(Icons.pause_rounded), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 100));
        expect(_timeBarIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(_timeBarIcon(Icons.pause_rounded), findsNothing);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pl.doubleTapCenterCount, 2);
        expect(_timeBarIcon(Icons.pause_rounded), findsOneWidget);
        expect(_timeBarIcon(Icons.play_arrow_rounded), findsNothing);
      },
    );

    testWidgets(
      'R11: status changes that do not come from the HUD also update the icon',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing;

        await _pumpHud(tester, plPlayerController: pl);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(_timeBarIcon(Icons.pause_rounded), findsOneWidget);

        pl.emitPlayerStatus(PlayerStatus.paused);
        await tester.pump();
        expect(_timeBarIcon(Icons.play_arrow_rounded), findsOneWidget);

        pl.emitPlayerStatus(PlayerStatus.completed);
        await tester.pump();
        expect(_timeBarIcon(Icons.play_arrow_rounded), findsOneWidget);

        pl.emitPlayerStatus(PlayerStatus.playing);
        await tester.pump();
        expect(_timeBarIcon(Icons.pause_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'R11: status listener is registered once, moves with the controller, and is removed on dispose',
      (tester) async {
        final first = FakePlPlayerController()..isFullScreen.value = true;
        final second = FakePlPlayerController()..isFullScreen.value = true;

        Widget app(FakePlPlayerController pl) => MaterialApp(
          builder: FlutterSmartDialog.init(),
          home: Scaffold(
            body: TvNavigation(
              child: TvPlayerHud(
                plPlayerController: pl,
                onSendDanmaku: () {},
                child: Container(color: Colors.black),
              ),
            ),
          ),
        );

        await tester.pumpWidget(app(first));
        await tester.pumpAndSettle();
        expect(first.statusListeners, hasLength(1));

        await tester.pumpWidget(app(second));
        await tester.pumpAndSettle();
        expect(first.statusListeners, isEmpty);
        expect(second.statusListeners, hasLength(1));

        await tester.pumpWidget(const SizedBox.shrink());
        expect(second.statusListeners, isEmpty);
      },
    );

    testWidgets(
      'R18: reversing direction restarts the acceleration but keeps the virtual target',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 30)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300
          ..fastForBackwardDuration = const Duration(seconds: 10);

        await tester.pumpWidget(_buildTestApp(plPlayerController: pl));
        await tester.pumpAndSettle();

        // Three quick steps forward: +10, +10, then the 2x step (+20) -> 70 s.
        for (int i = 0; i < 3; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(pl.seekTargets.last, const Duration(seconds: 70));

        // Reversing inside the burst is a 1x step from the virtual target
        // (70 - 10), not a 2x step (50) and not a jump from the decoder (20).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pl.seekTargets.last, const Duration(seconds: 60));

        // The backward burst accelerates on its own: 1x, 1x, then 2x.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pl.seekTargets.last, const Duration(seconds: 50));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pl.seekTargets.last, const Duration(seconds: 30));

        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'M14.3: the top bar has the title with the viewer count under it, and '
      'no clock or 退出全屏 button',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = true;
        final vdc = FakeVideoDetailController(plPlayerController: pl);
        final intro = FakeUgcIntroController(videoDetailCtr: vdc)
          ..isShowOnlineTotal = true
          ..total.value = '123';

        await _pumpHud(tester, plPlayerController: pl, introController: intro);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final Rect title = tester.getRect(find.byKey(TvPlayerHud.titleKey));
        final Rect viewers = tester.getRect(find.byKey(TvPlayerHud.viewersKey));
        expect(
          tester.widget<Text>(find.byKey(TvPlayerHud.viewersKey)).data,
          '123人正在看',
        );
        expect(viewers.top, greaterThanOrEqualTo(title.bottom));
        expect(
          tester
              .widget<Text>(find.byKey(TvPlayerHud.viewersKey))
              .style!
              .fontSize,
          lessThan(
            tester
                .widget<Text>(find.byKey(TvPlayerHud.titleKey))
                .style!
                .fontSize!,
          ),
        );
        expect(
          find.byWidgetPredicate(
            (Widget w) => w.runtimeType.toString() == '_TvHudClock',
          ),
          findsNothing,
        );
        expect(find.text('退出全屏'), findsNothing);
        expect(find.text('关闭面板'), findsNothing);
        expect(find.textContaining('快退'), findsNothing);
      },
    );

    testWidgets(
      'R12: Play and Pause media keys are idempotent while PlayPause toggles',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing;

        await _pumpHud(tester, plPlayerController: pl);

        // Play and Pause go to the idempotent play() / pause(), never to the
        // toggle, whatever the reported status.
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause);
        await tester.pump();
        pl.emitPlayerStatus(PlayerStatus.paused);
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
        await tester.pump();
        expect(pl.playCount, 2);
        expect(pl.pauseCount, 2);
        expect(pl.doubleTapCenterCount, 0);

        // Completed: Play restarts playback through the toggle (which seeks to
        // the start), Pause is still a plain pause.
        pl.emitPlayerStatus(PlayerStatus.completed);
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);
        expect(pl.playCount, 2);

        // PlayPause always toggles.
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 2);
      },
    );

    testWidgets(
      'R12: a second Pause before the player reports its state does not resume',
      (tester) async {
        // media_kit reports the new state after the command; until then
        // playerStatus still says playing.
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing
          ..statusFlipDelay = const Duration(milliseconds: 80);

        await _pumpHud(tester, plPlayerController: pl);

        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause);
        await tester.pump(const Duration(milliseconds: 20));
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause);
        await tester.pump(const Duration(milliseconds: 200));

        expect(pl.playerStatus, PlayerStatus.paused);
        expect(pl.playCount, 0);
        expect(pl.doubleTapCenterCount, 0);

        // Same for a duplicate Play while paused.
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
        await tester.pump(const Duration(milliseconds: 20));
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
        await tester.pump(const Duration(milliseconds: 200));

        expect(pl.playerStatus, PlayerStatus.playing);
        expect(pl.pauseCount, 2);
        expect(pl.doubleTapCenterCount, 0);
      },
    );
  });

  group('action table (M14.2)', _actionTableTests);

  group('recorded D-pad paths (M13.3)', _recordedPaths);

  group('layout, groups and editor (M14.3)', _layoutTests);

  group('live room entries and groups (M15.3)', _liveRoomTests);

  group('closing a SuperChat (M15.2)', _superChatTests);

  group('Back with the HUD shown', _hudBackTests);

  group('ExoPlayer entries (M17.10)', _exoTests);

  group('player HUD fixes (M19.11)', _m1911Tests);

  group('settings values that break playback (M19.7)', _m197Tests);

  group('hiding, held keys and focus (M27.3)', _m273Tests);
  group('HUD split and seek rebuild isolation (M28.1)', _m281Tests);
  group('held seek coalescing (M27.4)', _m274Tests);
}

/// The remote's menu key, which opens and closes the HUD.
const LogicalKeyboardKey menuKey = LogicalKeyboardKey.contextMenu;

/// The HUD's time bar; present while the full HUD is open over a video.
final Finder _timeBar = find.byKey(TvPlayerHud.timeBarKey);

/// The time bar's play/pause status icon.
Finder _timeBarIcon(IconData icon) =>
    find.descendant(of: _timeBar, matching: find.byIcon(icon));

/// The seek preview's time text.
Finder _seekText(String text) => find.descendant(
  of: find.byKey(TvPlayerHud.seekPreviewKey),
  matching: find.text(text),
);

Finder _seekIcon(IconData icon) => find.descendant(
  of: find.byKey(TvPlayerHud.seekPreviewKey),
  matching: find.byIcon(icon),
);

/// Whether the primary focus node lives inside the widget with [key].
bool _focusOn(Key key) {
  final BuildContext? focusContext =
      FocusManager.instance.primaryFocus?.context;
  if (focusContext == null) return false;
  return find
      .descendant(
        of: find.byKey(key),
        matching: find.byElementPredicate((e) => identical(e, focusContext)),
        matchRoot: true,
      )
      .evaluate()
      .isNotEmpty;
}

/// [text] inside the widget with [key].
Finder _textIn(Key key, String text) =>
    find.descendant(of: find.byKey(key), matching: find.text(text));

/// The open TV option list (倍速, 画面比例, 选集, 字幕 and the rest).
final Finder _optionList = find.byKey(TvPlayerHud.optionListKey);

/// The option list's row at [index].
Finder _optionRow(int index) => find.byKey(TvPlayerHud.optionItemKey(index));

/// Expects the option list's row at [index] to be labelled [label].
void _expectOption(int index, String label) => expect(
  find.descendant(of: _optionRow(index), matching: find.text(label)),
  findsOneWidget,
  reason: 'option row $index',
);

// ---------------------------------------------------------------------------
// Recorded D-pad paths (M13.3) for the video page in split view, its
// comments in three layers, and the player HUD. The harness and what a known
// failure is are in `tv_path_harness.dart`; the other screens' paths are in
// `tv_paths_test.dart`.
//
// The scene copies `VideoDetailPage`'s landscape layout at the TV's logical
// size: the real `TvPlayerHud` over the player, the introduction under it,
// and a `MiniScaffold` on the right with the tab bar over the related list
// and the comments. Related cards are `VideoCardH`, with the `⋮` laid beside
// the card's `InkWell` in a `Stack`. Comments are `ReplyItemGrpc`, with their
// actions inside the card's `InkWell`, under a floating reply button. The
// second layer (`评论详情`) and the third (`对话列表`) open as inline sheets.

class _VideoPageScene {
  _VideoPageScene()
    : outer = GlobalKey<MiniScaffoldState>(),
      inner = GlobalKey<MiniScaffoldState>(),
      title = pathNode('title'),
      actions = [
        for (final String a in ['点赞', '投币', '收藏', '稍后', '分享']) pathNode(a),
      ],
      related = List<FocusNode>.generate(8, (i) => pathNode('related $i')),
      relatedMenus = List<FocusNode>.generate(8, (i) => pathNode('⋮ $i')),
      sort = pathNode('sort'),
      comments = List<FocusNode>.generate(8, (i) => pathNode('comment $i')),
      commentReplies = List<FocusNode>.generate(
        8,
        (i) => pathNode('回复 $i'),
      ),
      commentLikes = List<FocusNode>.generate(8, (i) => pathNode('点赞 $i')),
      replyFab = pathNode('发表评论'),
      secondClose = pathNode('close 评论详情'),
      replies = List<FocusNode>.generate(6, (i) => pathNode('reply $i')),
      dialogue = pathNode('查看对话'),
      thirdClose = pathNode('close 对话列表'),
      thirdItems = List<FocusNode>.generate(4, (i) => pathNode('dialogue $i'));

  final GlobalKey<MiniScaffoldState> outer;
  final GlobalKey<MiniScaffoldState> inner;
  final FocusNode title;
  final List<FocusNode> actions;
  final List<FocusNode> related;
  final List<FocusNode> relatedMenus;
  final FocusNode sort;
  final List<FocusNode> comments;
  final List<FocusNode> commentReplies;
  final List<FocusNode> commentLikes;
  final FocusNode replyFab;
  final FocusNode secondClose;
  final List<FocusNode> replies;
  final FocusNode dialogue;
  final FocusNode thirdClose;
  final List<FocusNode> thirdItems;

  Widget _sheetHeader(String text, FocusNode close) => SizedBox(
    height: 45,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(text),
        IconButton(
          focusNode: close,
          tooltip: '关闭',
          icon: const Icon(Icons.close, size: 20),
          onPressed: Get.back,
        ),
      ],
    ),
  );

  void _openThird() {
    inner.currentState!.showBottomSheet(
      constraints: const BoxConstraints(),
      (context) => ColoredBox(
        color: Colors.black,
        child: Column(
          children: [
            _sheetHeader('对话列表', thirdClose),
            Expanded(
              child: ListView(
                children: [
                  for (final FocusNode n in thirdItems)
                    SizedBox(
                      height: 90,
                      child: InkWell(
                        focusNode: n,
                        onTap: () {},
                        child: Text(n.debugLabel!),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSecond() {
    outer.currentState!.showBottomSheet(
      constraints: const BoxConstraints(),
      (context) => ColoredBox(
        color: Colors.black,
        child: MiniScaffold(
          key: inner,
          body: Column(
            children: [
              _sheetHeader('评论详情', secondClose),
              Expanded(
                child: ListView(
                  children: [
                    for (int i = 0; i < replies.length; i++)
                      InkWell(
                        focusNode: replies[i],
                        onTap: () {},
                        child: SizedBox(
                          height: 110,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('reply $i'),
                              const Spacer(),
                              if (i == 1)
                                SizedBox(
                                  height: 32,
                                  child: TextButton(
                                    focusNode: dialogue,
                                    onPressed: _openThird,
                                    child: const Text('查看对话'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _related() => CustomScrollView(
    slivers: [
      SliverList.builder(
        itemCount: related.length,
        itemBuilder: (context, i) => SizedBox(
          height: 100,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              InkWell(
                focusNode: related[i],
                onTap: () {},
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AspectRatio(
                        aspectRatio: 16 / 10,
                        child: Placeholder(),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text('related $i')),
                    ],
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 12,
                width: 29,
                height: 29,
                child: IconButton(
                  focusNode: relatedMenus[i],
                  padding: EdgeInsets.zero,
                  iconSize: 17,
                  onPressed: () {},
                  icon: const Icon(Icons.more_vert_outlined),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _comments() => SimpleScaffold(
    fab: Padding(
      padding: const EdgeInsets.only(
        right: kFloatingActionButtonMargin,
        bottom: kFloatingActionButtonMargin,
      ),
      child: FloatingActionButton(
        focusNode: replyFab,
        heroTag: null,
        onPressed: () {},
        tooltip: '发表评论',
        child: const Icon(Icons.reply),
      ),
    ),
    body: CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              focusNode: sort,
              onPressed: () {},
              child: const Text('按热度'),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.only(bottom: 100),
          sliver: SliverList.builder(
            itemCount: comments.length,
            itemBuilder: (context, i) => InkWell(
              focusNode: comments[i],
              onTap: _openSecond,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 34, child: Text('user  10-09')),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('comment $i'),
                    ),
                    Row(
                      children: [
                        const SizedBox(width: 36),
                        SizedBox(
                          height: 32,
                          child: TextButton(
                            focusNode: commentReplies[i],
                            onPressed: _openSecond,
                            child: const Text('回复'),
                          ),
                        ),
                        const Spacer(),
                        SizedBox(
                          height: 32,
                          child: TextButton(
                            focusNode: commentLikes[i],
                            onPressed: () {},
                            child: const Text('点赞'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget build(
    FakePlPlayerController pl, {
    int tab = 0,
    FakeUgcIntroController? intro,
    TvHudUpstream? upstream,
  }) => GetMaterialApp(
    navigatorObservers: [FlutterSmartDialog.observer],
    builder: FlutterSmartDialog.init(
      builder: (context, child) => TvNavigation(child: child!),
    ),
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
    ),
    home: Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 560,
            child: Column(
              children: [
                SizedBox(
                  width: 560,
                  height: 315,
                  child: TvPlayerHud(
                    plPlayerController: pl,
                    introController: intro,
                    debugUpstream: upstream,
                    debugStyle: TvHudStyle.classic,
                    onSendDanmaku: () {},
                    child: Container(color: Colors.black),
                  ),
                ),
                SizedBox(
                  width: 560,
                  height: 225,
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: InkWell(
                          focusNode: title,
                          onTap: () {},
                          child: const SizedBox(
                            height: 60,
                            child: Text('title'),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            for (final FocusNode a in actions)
                              InkWell(
                                focusNode: a,
                                onTap: () {},
                                child: SizedBox(
                                  width: 80,
                                  height: 60,
                                  child: Text(a.debugLabel!),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 400,
            height: 540,
            child: DefaultTabController(
              length: 2,
              initialIndex: tab,
              child: MiniScaffold(
                key: outer,
                body: Column(
                  children: [
                    const SizedBox(
                      height: 46,
                      child: TabBar(
                        tabs: [
                          Tab(text: '相关视频'),
                          Tab(text: '评论'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(children: [_related(), _comments()]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<_VideoPageScene> _pumpVideoPage(
  WidgetTester tester, {
  bool fullScreen = false,
  int tab = 0,
  FakePlPlayerController? player,
  FakeUgcIntroController? intro,
  TvHudUpstream? upstream,
}) async {
  useTvScreen(tester);
  final _VideoPageScene scene = _VideoPageScene();
  final FakePlPlayerController pl = (player ?? FakePlPlayerController())
    ..isFullScreen.value = fullScreen;
  await tester.pumpWidget(
    scene.build(pl, tab: tab, intro: intro, upstream: upstream),
  );
  await tester.pumpAndSettle();
  return scene;
}

void _recordedPaths() {
  testWidgets('split view: the quick strip, the introduction and the related '
      'list beside them', (tester) async {
    await _pumpVideoPage(tester);
    await walkPath(tester, '全屏', [
      (dpadRight, '暂停'),
      (dpadLeft, '全屏'),
      (dpadDown, 'title'),
      (dpadDown, '点赞'),
      (dpadRight, '投币'),
      (dpadRight, '收藏'),
      (dpadRight, '稍后'),
      (dpadRight, '分享'),
      (dpadRight, 'related 3'),
      (dpadUp, 'related 2'),
      (dpadUp, 'related 1'),
      (dpadUp, 'related 0'),
      (dpadUp, '相关视频'),
      (dpadRight, '评论'),
    ]);
  });

  testWidgets(
    '[bug 3] Right from a related card reaches its ⋮',
    (tester) async {
      final _VideoPageScene s = await _pumpVideoPage(tester);
      await focusForPath(tester, s.related[1]);
      await walkPath(tester, 'related 1', [
        (dpadRight, '⋮ 1'),
        (dpadLeft, 'related 1'),
      ]);
    },
  );

  testWidgets('comments: the first layer, its actions, the second layer '
      '(评论详情) and the third (对话列表), and Back to each trigger', (
    tester,
  ) async {
    final _VideoPageScene s = await _pumpVideoPage(tester, tab: 1);
    await focusForPath(tester, s.comments[0]);
    await walkPath(tester, 'comment 0', [
      (dpadDown, 'comment 1'),
      (dpadUp, 'comment 0'),
      (dpadUp, 'sort'),
      (dpadDown, 'comment 0'),
      (dpadRight, '回复 0'),
      (dpadRight, '点赞 0'),
      (dpadRight, '发表评论'),
      (dpadLeft, '点赞 0'),
      (dpadLeft, '回复 0'),
      (dpadLeft, 'comment 0'),
      (dpadDown, 'comment 1'),
      (dpadSelect, 'close 评论详情'),
      (dpadDown, 'reply 0'),
      (dpadDown, 'reply 1'),
      (dpadRight, '查看对话'),
      (dpadSelect, 'close 对话列表'),
      (dpadDown, 'dialogue 0'),
      (dpadDown, 'dialogue 1'),
      (dpadBack, '查看对话'),
      (dpadUp, 'reply 0'),
      (dpadBack, 'comment 1'),
      (dpadDown, 'comment 2'),
    ]);
  });

  testWidgets('[bug 2] Down from the last comment reaches the '
      'reply button', (tester) async {
    final _VideoPageScene s = await _pumpVideoPage(tester, tab: 1);
    await focusForPath(tester, s.comments[5]);
    await walkPath(tester, 'comment 5', [
      (dpadDown, 'comment 6'),
      (dpadDown, 'comment 7'),
      (dpadDown, '发表评论'),
    ]);
  });

  testWidgets('player HUD: the menu key opens it on the time bar, the D-pad '
      'moves through the default layout and the ⋮ menu, and Back closes it', (
    tester,
  ) async {
    await _pumpVideoPage(tester);
    await walkPath(tester, '全屏', [
      (menuKey, '00:30'),
      (dpadDown, '倍速: 1.0x'),
      (dpadRight, '画面: 自动'),
      (dpadLeft, '倍速: 1.0x'),
      (dpadUp, '00:30'),
      (dpadUp, '弹幕: 开'),
      (dpadRight, '弹幕设置'),
      (dpadRight, '更多'),
      (dpadSelect, '倍速: 1.0x'),
      (dpadDown, '画面: 自动'),
      (dpadBack, '更多'),
      (dpadDown, '00:30'),
      (dpadBack, '全屏'),
    ]);
  });

  testWidgets('live room HUD (M15.4): the Quick Strip with 醒目留言, then the '
      'menu key opens the live defaults on 刷新, the D-pad walks both '
      'groups and the ⋮ menu, and Back closes it', (tester) async {
    final _ActionScene scene = _liveScene(fullScreen: false)..onRefresh = () {};
    final FakeLiveRoomController live = _liveOf(scene);
    live.superChatMsg.add(SuperChatItem.random);
    scene.child = PageView(
      controller: live.pageController,
      children: const [Text('聊天页'), Text('醒目留言页')],
    );
    await scene.pump(tester);
    // The TV's logical screen, as the other recorded paths.
    useTvScreen(tester);
    await tester.pumpAndSettle();
    await walkPath(tester, '全屏', [
      (dpadRight, '暂停'),
      (dpadRight, '醒目留言 (1)'),
      (dpadLeft, '暂停'),
      (dpadLeft, '全屏'),
      (menuKey, '刷新'),
      (dpadRight, '画质: 原画'),
      (dpadRight, '切换路线'),
      (dpadRight, '画面: 自动'),
      (dpadUp, '弹幕: 开'),
      (dpadRight, '弹幕设置'),
      (dpadRight, '更多'),
      (dpadSelect, '画质: 原画'),
      (dpadDown, '切换路线'),
      (dpadBack, '更多'),
      (dpadDown, '刷新|画质: 原画|切换路线|画面: 自动'),
      (dpadBack, '全屏'),
    ]);
  });

  testWidgets('player HUD on ExoPlayer (M17.11): the bottom row\'s 画质 '
      'opens its list on the playing quality, below 4K (AVC only) and 8K '
      '(greyed, with why), '
      'and the ⋮ menu has 音质, 解码格式 and 音量均衡 but not 播放器音量', (
    tester,
  ) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    scene.pl.isFullScreen.value = false;
    final play_url.PlayUrlModel data = _exoData();
    scene.vdc
      ..data = data
      ..currentVideoQa.value = VideoQuality.high108060
      ..firstVideo = data.dash!.video!.firstWhere((v) => v.id == 116)
      ..currentAudioQa = AudioQuality.k192;
    scene.pl.cacheVideoQa = VideoQuality.high108060.code;
    final TvExoPlayer exo = await _exoOn(scene);
    await scene.pump(tester);
    useTvScreen(tester);
    await tester.pumpAndSettle();
    await walkPath(tester, '全屏', [
      (menuKey, '00:30'),
      (dpadDown, '上集'),
      (dpadRight, '下集'),
      (dpadRight, '选集 (3)'),
      (dpadRight, '画质: 1080P60'),
      (dpadSelect, '1080P 60帧'),
      (dpadUp, '4K 超高清（仅 AVC）'),
      (dpadUp, '8K 超高清（解码器最高 4096×2304）'),
      (dpadDown, '4K 超高清（仅 AVC）'),
      (dpadDown, '1080P 60帧'),
      (dpadDown, '1080P 高清'),
      (dpadDown, '取消'),
      (dpadBack, '全屏'),
      (menuKey, '00:30'),
      (dpadUp, '弹幕: 开'),
      (dpadRight, '弹幕设置'),
      (dpadRight, '更多'),
      (dpadSelect, '画质: 1080P60'),
      (dpadDown, '倍速: 1.0x'),
      (dpadDown, '画面: 自动'),
      (dpadDown, '上集'),
      (dpadDown, '下集'),
      (dpadDown, '选集 (3)'),
      (dpadDown, '播放顺序: 播完暂停'),
      (dpadDown, '弹幕: 开'),
      (dpadDown, '弹幕设置'),
      (dpadDown, '点赞 (长按三连)'),
      (dpadDown, '投币'),
      (dpadDown, '收藏'),
      (dpadDown, '稍后再看'),
      (dpadDown, '音质: 192K'),
      (dpadDown, '解码格式: AVC'),
      (dpadDown, '音量均衡: 关闭'),
      (dpadDown, '定时关闭'),
      (dpadDown, '重新加载'),
      (dpadDown, '播放信息'),
      (dpadDown, '更多选项'),
      (dpadDown, '播控样式: 经典'),
      (dpadDown, '编辑按钮'),
      (dpadUp, '播控样式: 经典'),
      (dpadUp, '更多选项'),
      (dpadBack, '更多'),
      (dpadDown, '00:30'),
      (dpadBack, '全屏'),
    ]);
    await exo.dispose();
  });

  testWidgets('live room HUD on ExoPlayer (M17.11): the same live entries, '
      '切换路线 opens on the playing route under its heading, and the ⋮ menu '
      'has no 播放器音量 or 音量均衡', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _liveScene(fullScreen: false)..onRefresh = () {};
    await scene.pump(tester);
    useTvScreen(tester);
    final TvExoPlayer exo = await TvExoPlayer.create(isLive: () => true);
    scene.pl.exoPlayer = exo;
    // The live `画质` button shows only the selected quality name, with no
    // decoded `· <res/fps>` suffix even once a frame is out (2026-12-27).
    exo.facts
      ..setVideo({'width': 1920, 'height': 1080, 'frameRate': 60})
      ..setFirstFrame(420)
      ..setMeasuredFps(59.6);
    await tester.pumpAndSettle();
    await walkPath(tester, '全屏', [
      (dpadRight, '暂停'),
      (dpadLeft, '全屏'),
      (menuKey, '刷新'),
      (dpadRight, '画质: 原画'),
      (dpadRight, '切换路线'),
      (dpadSelect, 'AVC · 原画 · cn-a.bilivideo.com'),
      (dpadDown, 'AVC · 原画 · cn-b.bilivideo.com'),
      // No FLV HEVC row on ExoPlayer (N2, M19.13).
      (dpadDown, 'AVC · 蓝光 · cn-d.bilivideo.com'),
      (dpadBack, '全屏'),
      (menuKey, '刷新'),
      (dpadRight, '画质: 原画'),
      (dpadRight, '切换路线'),
      (dpadRight, '画面: 自动'),
      (dpadUp, '弹幕: 开'),
      (dpadRight, '弹幕设置'),
      (dpadRight, '更多'),
      (dpadSelect, '画质: 原画'),
      (dpadDown, '切换路线'),
      (dpadDown, '画面: 自动'),
      (dpadDown, '弹幕: 开'),
      (dpadDown, '弹幕设置'),
      (dpadDown, '发弹幕'),
      (dpadDown, '屏蔽词'),
      (dpadDown, '定时关闭'),
      (dpadDown, '刷新'),
      (dpadDown, '播放信息'),
      (dpadDown, '播控样式: 经典'),
      (dpadDown, '编辑按钮'),
      (dpadBack, '更多'),
      (dpadDown, '刷新|画质: 原画|切换路线|画面: 自动'),
      (dpadBack, '全屏'),
    ]);
    await exo.dispose();
  });

  testWidgets('player HUD: a custom layout, with labels off and 点赞 and '
      '收藏 pinned top right', (tester) async {
    _saveGroups(
      const TvHudGroups(
        topRight: [TvHudActionId.like, TvHudActionId.favorite],
        bottom: [TvHudActionId.speed, TvHudActionId.danmakuToggle],
        showLabels: false,
      ),
    );
    final FakePlPlayerController pl = FakePlPlayerController();
    final FakeVideoDetailController vdc = FakeVideoDetailController(
      plPlayerController: pl,
    );
    await _pumpVideoPage(
      tester,
      player: pl,
      intro: FakeUgcIntroController(videoDetailCtr: vdc),
    );
    await walkPath(tester, '全屏', [
      (menuKey, '00:30'),
      // Icon-only: the name is the focus label drawn under the button.
      (dpadDown, '倍速: 1.0x'),
      (dpadRight, '弹幕: 开'),
      (dpadUp, '00:30'),
      (dpadUp, '点赞 (长按三连)'),
      (dpadRight, '收藏'),
      (dpadRight, '更多'),
      (dpadLeft, '收藏'),
      (dpadDown, '00:30'),
      (dpadBack, '全屏'),
    ]);
  });
}

// ---------------------------------------------------------------------------
// The action table (M14.2): one test per entry, for when it's available and
// what it does, plus upstream's own panels opened with the D-pad.

/// Upstream's header panels, recorded. Each opens a small `PublishRoute`
/// through upstream's `PageUtils.showVideoBottomSheet`, as the real ones do,
/// so the HUD's focus hand-off around a panel is exercised.
class _FakeHeaderPanels implements TvHudHeaderPanels {
  final List<String> calls = [];

  void _open(String name) {
    calls.add(name);
    PageUtils.showVideoBottomSheet(
      Get.key.currentContext!,
      child: Material(
        child: ListView(
          children: [
            for (int i = 0; i < 3; i++)
              ListTile(title: Text('$name $i'), onTap: () {}),
          ],
        ),
      ),
    );
  }

  @override
  void showSetVideoQa() => _open('showSetVideoQa');

  @override
  void showSetAudioQa() => _open('showSetAudioQa');

  @override
  void showSetDecodeFormats() => _open('showSetDecodeFormats');

  @override
  void showSetSubtitle() => _open('showSetSubtitle');

  @override
  void showDanmakuPool() => _open('showDanmakuPool');

  @override
  void showSettingSheet() => _open('showSettingSheet');
}

class _FakeUpstream implements TvHudUpstream {
  _FakeUpstream({this.header});

  /// `null`: upstream's header isn't mounted.
  _FakeHeaderPanels? header;

  @override
  TvHudHeaderPanels? headerOf(VideoDetailController ctr) => header;

  int playerInfoCount = 0;
  @override
  void showPlayerInfo(BuildContext context, Player player) {
    playerInfoCount++;
  }

  int volumeCount = 0;
  @override
  Future<void> showPlayerVolume(BuildContext context, Player player) async {
    volumeCount++;
  }

  int viewPointsCount = 0;
  @override
  void showViewPoints(BuildContext context, VideoDetailController ctr) {
    viewPointsCount++;
    PageUtils.showVideoBottomSheet(
      context,
      child: Material(
        child: ListView(
          children: [
            for (final ViewPointSegment s in ctr.viewPointList)
              ListTile(title: Text(s.title ?? ''), onTap: () {}),
          ],
        ),
      ),
    );
  }

  int liveDmBlockCount = 0;
  @override
  void openLiveDmBlock(LiveRoomController ctr) {
    liveDmBlockCount++;
  }

  int shutdownCount = 0;
  bool? shutdownIsLive;
  @override
  void showShutdownTimer(
    BuildContext context, {
    required bool isFullScreen,
    required bool isLive,
  }) {
    shutdownCount++;
    shutdownIsLive = isLive;
  }
}

class _FakeDanmakuController extends Fake
    implements DanmakuController<DanmakuExtra> {}

/// A fullscreen HUD over a UGC video in a three-part list, with upstream's
/// header mounted unless [header] is false.
class _ActionScene {
  _ActionScene({bool header = true}) {
    vdc = FakeVideoDetailController(plPlayerController: pl);
    intro = FakeUgcIntroController(videoDetailCtr: vdc);
    upstream = _FakeUpstream(header: header ? _FakeHeaderPanels() : null);
  }

  final FakePlPlayerController pl = FakePlPlayerController()
    ..isFullScreen.value = true;
  late final FakeVideoDetailController vdc;
  late final FakeUgcIntroController intro;
  late final _FakeUpstream upstream;
  bool withIntro = true;
  VoidCallback? onRefresh;
  ValueGetter<bool>? onSkipSegment;
  VoidCallback? onSendDanmaku;
  LiveRoomController? liveRoom;
  Widget? child;

  _FakeHeaderPanels get header => upstream.header!;

  Future<TvHudActionSource> pump(WidgetTester tester) async {
    await _pumpHud(
      tester,
      plPlayerController: pl,
      introController: withIntro ? intro : null,
      upstream: upstream,
      onRefresh: onRefresh,
      onSkipSegment: onSkipSegment,
      onSendDanmaku: onSendDanmaku,
      liveRoom: liveRoom,
      child: child,
    );
    return tester.state(find.byType(TvPlayerHud)) as TvHudActionSource;
  }
}

List<String> _ids(TvHudActionSource source, TvHudActionId id) => [
  for (final TvHudAction a in source.resolveAction(id)) a.buttonId,
];

TvHudAction _one(TvHudActionSource source, TvHudActionId id) {
  final List<TvHudAction> actions = source.resolveAction(id);
  expect(actions, hasLength(1), reason: '$id resolves to one button');
  return actions.single;
}

/// Whether primary focus is on a control (not just a scope) inside the route
/// that shows [text].
bool _focusInsideRouteOf(String text) {
  final FocusNode? node = FocusManager.instance.primaryFocus;
  if (node == null || node is FocusScopeNode) return false;
  final BuildContext? focus = node.context;
  if (focus == null) return false;
  final Element textElement = find.text(text).evaluate().first;
  return ModalRoute.of(focus) == ModalRoute.of(textElement);
}

void _actionTableTests() {
  test('every entry has a menu group, in menu order; 编辑按钮 and mpv\'s '
      'two are not pinnable', () {
    final List<int> groups = [
      for (final TvHudActionId id in TvHudActionId.values) id.group.index,
    ];
    expect(groups, orderedEquals([...groups]..sort()));
    expect(TvHudMenuGroup.values.map((g) => g.label), [
      '播放',
      '弹幕',
      '互动',
      '画面与声音',
      '其他',
    ]);
    // 超分辨率 and 播放器音量 never show on ExoPlayer, which plays
    // everything on TV, so the editor doesn't offer them (M19.5, N15).
    expect(TvHudActionId.values.where((id) => !id.pinnable), [
      TvHudActionId.superResolution,
      TvHudActionId.playerVolume,
      TvHudActionId.editButtons,
    ]);
    expect(
      TvHudGroups.defaults.unpinned,
      isNot(
        anyOf(
          contains(TvHudActionId.superResolution),
          contains(TvHudActionId.playerVolume),
        ),
      ),
    );
    expect(
      TvHudGroups.fromSaved(
        topRight: const ['superResolution', 'playerVolume', 'speed'],
      ).topRight,
      [TvHudActionId.speed],
    );
  });

  test('TV defaults turn on the danmaku trend that 高能进度条 needs', () {
    expect(TvPlatform.defaultTvSettings[SettingBoxKey.showDmChart], isTrue);
  });

  testWidgets('画质 opens upstream\'s quality panel; hidden without the '
      'header, for offline files and in picture-in-picture', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);

    final TvHudAction quality = _one(source, TvHudActionId.quality);
    expect(quality.label, '画质: 1080P');
    quality.onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showSetVideoQa']);
    expect(find.text('showSetVideoQa 0'), findsOneWidget);

    Navigator.of(tester.element(find.text('showSetVideoQa 0'))).pop();
    await tester.pumpAndSettle();

    scene.pl.isPipMode = true;
    expect(_ids(source, TvHudActionId.quality), isEmpty);
    scene.pl.isPipMode = false;
    scene.vdc.isFileSource = true;
    expect(_ids(source, TvHudActionId.quality), isEmpty);
    scene.vdc.isFileSource = false;
    scene.upstream.header = null;
    expect(_ids(source, TvHudActionId.quality), isEmpty);
  });

  testWidgets('the HUD drops its 画质 button while upstream\'s header '
      'isn\'t mounted', (tester) async {
    final _ActionScene scene = _ActionScene(header: false);
    await scene.pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(find.byKey(TvHudAction.keyOf('quality')), findsNothing);
    expect(find.byKey(TvHudAction.keyOf('speed')), findsOneWidget);
  });

  testWidgets('倍速 shows the speed and opens the speed list; not in live '
      'rooms', (tester) async {
    final _ActionScene scene = _ActionScene();
    scene.pl.playbackSpeed = 1.25;
    final TvHudActionSource source = await scene.pump(tester);
    final TvHudAction speed = _one(source, TvHudActionId.speed);
    expect(speed.label, '倍速: 1.25x');
    speed.onPressed();
    await tester.pumpAndSettle();
    _expectOption(4, '1.5x');
    await tester.tap(_optionRow(4));
    await tester.pumpAndSettle();
    expect(scene.pl.playbackSpeed, 1.5);

    scene.pl.isLive = true;
    expect(_ids(source, TvHudActionId.speed), isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('画面比例 is always there and sets the fit', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvHudAction fit = _one(source, TvHudActionId.videoFit);
    expect(fit.label, '画面: ${VideoFitType.contain.desc}');
    fit.onPressed();
    await tester.pumpAndSettle();
    final int fillRow = VideoFitType.values.indexOf(VideoFitType.fill);
    _expectOption(fillRow, VideoFitType.fill.desc);
    await tester.tap(_optionRow(fillRow));
    await tester.pumpAndSettle();
    expect(scene.pl.videoFit.value, VideoFitType.fill);
    scene.pl.isLive = true;
    expect(_ids(source, TvHudActionId.videoFit), ['videoFit']);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('字幕 lists the tracks with upstream\'s 字幕设置 at the end; '
      'hidden without tracks', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.subtitle), isEmpty);

    scene.vdc.subtitles.addAll([
      Subtitle(id: 1, lan: 'zh', lanDoc: '中文'),
      Subtitle(id: 2, lan: 'en', lanDoc: 'English'),
    ]);
    TvHudAction subtitle = _one(source, TvHudActionId.subtitle);
    expect(subtitle.label, '字幕: 关闭');
    expect(subtitle.active, isFalse);

    subtitle.onPressed();
    await tester.pumpAndSettle();
    _expectOption(0, '关闭字幕');
    _expectOption(1, '中文');
    _expectOption(2, 'English');
    _expectOption(3, '字幕设置');
    await tester.tap(_optionRow(2));
    await tester.pumpAndSettle();
    expect(scene.vdc.vttSubtitlesIndex.value, 2);

    subtitle = _one(source, TvHudActionId.subtitle);
    expect(subtitle.label, '字幕: English');
    expect(subtitle.active, isTrue);
    subtitle.onPressed();
    await tester.pumpAndSettle();
    _expectOption(3, '字幕设置');
    await tester.tap(_optionRow(3));
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showSetSubtitle']);
    Navigator.of(tester.element(find.text('showSetSubtitle 0'))).pop();
    await tester.pumpAndSettle();

    // Without upstream's header the list has no 字幕设置 row.
    scene.upstream.header = null;
    _one(source, TvHudActionId.subtitle).onPressed();
    await tester.pumpAndSettle();
    _expectOption(0, '关闭字幕');
    _expectOption(2, 'English');
    expect(_optionRow(3), findsNothing);
    expect(_textIn(TvPlayerHud.optionListKey, '字幕设置'), findsNothing);
  });

  testWidgets('翻译 lists the video\'s languages and switches them; hidden '
      'without languages and for offline files', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.aiTranslate), isEmpty);

    scene.vdc.languages.value = [
      play_url.LanguageItem(lang: 'en', title: '英语'),
      play_url.LanguageItem(lang: 'ja', title: '日语'),
    ];
    TvHudAction translate = _one(source, TvHudActionId.aiTranslate);
    expect((translate.label, translate.active), ('翻译: 关闭', false));
    translate.onPressed();
    await tester.pumpAndSettle();
    _expectOption(0, '关闭翻译');
    _expectOption(1, '英语');
    _expectOption(2, '日语');
    await tester.tap(_optionRow(2));
    await tester.pumpAndSettle();
    expect(scene.vdc.currLang.value, 'ja');

    translate = _one(source, TvHudActionId.aiTranslate);
    expect((translate.label, translate.active), ('翻译: 日语', true));
    translate.onPressed();
    await tester.pumpAndSettle();
    _expectOption(0, '关闭翻译');
    await tester.tap(_optionRow(0));
    await tester.pumpAndSettle();
    expect(scene.vdc.currLang.value, '');

    scene.vdc.isFileSource = true;
    expect(_ids(source, TvHudActionId.aiTranslate), isEmpty);
  });

  testWidgets('章节 opens upstream\'s chapter panel; hidden without '
      'chapters, with the setting off, offline and in picture-in-picture', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.viewPoints), isEmpty);

    scene.vdc.viewPointList.addAll(const [
      ViewPointSegment(end: 0.4, title: '开场', from: 0, to: 120),
      ViewPointSegment(end: 1.0, title: '正片', from: 120, to: 300),
    ]);
    final TvHudAction chapters = _one(source, TvHudActionId.viewPoints);
    expect((chapters.label, chapters.active), ('章节', true));
    chapters.onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.viewPointsCount, 1);
    expect(find.text('正片'), findsOneWidget);
    Navigator.of(tester.element(find.text('正片'))).pop();
    await tester.pumpAndSettle();

    scene.vdc.showVP.value = false;
    expect(_one(source, TvHudActionId.viewPoints).active, isFalse);
    scene.pl.showViewPoints = false;
    expect(_ids(source, TvHudActionId.viewPoints), isEmpty);
    scene.pl.showViewPoints = true;
    scene.vdc.isFileSource = true;
    expect(_ids(source, TvHudActionId.viewPoints), isEmpty);
    scene.vdc.isFileSource = false;
    scene.pl.isPipMode = true;
    expect(_ids(source, TvHudActionId.viewPoints), isEmpty);
  });

  testWidgets('空降助手 opens upstream\'s segment list; hidden with blocking '
      'off, without segments, offline and in picture-in-picture', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.segments), isEmpty);
    scene.vdc.segmentProgressList.add(
      const Segment(start: 0.1, end: 0.2, color: Colors.green),
    );
    expect(_ids(source, TvHudActionId.segments), isEmpty);

    scene.pl.enableBlock = true;
    final TvHudAction segments = _one(source, TvHudActionId.segments);
    expect(segments.label, '空降助手');
    await _press(tester, dpadUp);
    segments.onPressed();
    await tester.pumpAndSettle();
    expect(scene.vdc.showSBDetailCount, 1);
    expect(find.text('showSBDetail'), findsOneWidget);
    expect(_timeBar, findsNothing);
    Navigator.of(tester.element(find.text('showSBDetail'))).pop();
    await tester.pumpAndSettle();

    scene.vdc.isFileSource = true;
    expect(_ids(source, TvHudActionId.segments), isEmpty);
    scene.vdc.isFileSource = false;
    scene.pl.isPipMode = true;
    expect(_ids(source, TvHudActionId.segments), isEmpty);
    scene.pl.isPipMode = false;
    scene.vdc.segmentProgressList.clear();
    expect(_ids(source, TvHudActionId.segments), isEmpty);
  });

  testWidgets('空降助手 sits in the ⋮ menu under 播放, after 章节', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    scene.pl.enableBlock = true;
    scene.vdc.segmentProgressList.add(
      const Segment(start: 0.1, end: 0.2, color: Colors.green),
    );
    scene.vdc.viewPointList.add(
      const ViewPointSegment(end: 1.0, title: '正片', from: 0, to: 300),
    );
    await scene.pump(tester);
    await _press(tester, dpadUp);
    await _press(tester, dpadUp);
    await _focusKey(tester, TvPlayerHud.menuButtonKey);
    await _press(tester, dpadSelect);
    final Finder entry = find.byKey(TvPlayerHud.menuEntryKey('segments'));
    expect(entry, findsOneWidget);
    expect(
      tester.getRect(entry).top,
      greaterThan(
        tester.getRect(find.byKey(TvPlayerHud.menuEntryKey('viewPoints'))).top,
      ),
    );
    await _focusKey(tester, TvPlayerHud.menuEntryKey('segments'));
    await _press(tester, dpadSelect);
    expect(scene.vdc.showSBDetailCount, 1);
    Navigator.of(tester.element(find.text('showSBDetail'))).pop();
    await tester.pumpAndSettle();
  });

  testWidgets('Select with the HUD hidden answers a 手动跳过 prompt first', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    int skips = 0;
    scene.onSkipSegment = () {
      skips++;
      return true;
    };
    await scene.pump(tester);
    await _press(tester, dpadSelect);
    expect(skips, 1);
    expect(scene.pl.doubleTapCenterCount, 0);
    expect(_timeBar, findsNothing);
  });

  testWidgets('Select with the HUD hidden opens 上次看到第XP, which upstream '
      'only opens by touch; with no prompt it plays and pauses', (
    tester,
  ) async {
    // Upstream's onSkipSegment finds no segment prompt.
    final _ActionScene scene = _ActionScene()..onSkipSegment = () => false;
    scene.vdc.listData.add(2); // 上次看到第3P
    await scene.pump(tester);
    await _press(tester, dpadSelect);
    expect((scene.intro.changedEpisode as Part?)?.cid, 1003);
    expect(scene.vdc.listData, isEmpty);
    expect(scene.pl.doubleTapCenterCount, 0);

    await _press(tester, dpadSelect);
    expect(scene.pl.doubleTapCenterCount, 1);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('the time bar shows the segments under it and the chapters '
      'over it, under upstream\'s conditions', (tester) async {
    final _ActionScene scene = _ActionScene();
    scene.vdc.segmentProgressList.add(
      const Segment(start: 0.1, end: 0.2, color: Colors.green),
    );
    scene.vdc.viewPointList.addAll(const [
      ViewPointSegment(end: 0.4, title: '开场', from: 0, to: 120),
      ViewPointSegment(end: 1.0, title: '正片', from: 120, to: 300),
    ]);
    await scene.pump(tester);
    await _press(tester, dpadUp);

    Finder inKey(Key key, Type type) =>
        find.descendant(of: find.byKey(key), matching: find.byType(type));
    // Blocking off: no segments, even with data.
    expect(
      inKey(TvPlayerHud.segmentMarksKey, SegmentProgressBar),
      findsNothing,
    );
    final Finder chapters = inKey(
      TvPlayerHud.chapterMarksKey,
      ViewPointSegmentProgressBar,
    );
    expect(chapters, findsOneWidget);

    // The chapter switch hides them.
    scene.vdc.showVP.value = false;
    await tester.pump();
    expect(chapters, findsNothing);
    scene.vdc.showVP.value = true;
    await tester.pump();

    // Blocking on (read when the HUD opens).
    await _press(tester, dpadBack);
    scene.pl.enableBlock = true;
    await _press(tester, dpadUp);
    final Finder segments = inKey(
      TvPlayerHud.segmentMarksKey,
      SegmentProgressBar,
    );
    expect(segments, findsOneWidget);

    final Rect bar = tester.getRect(_timeBar);
    final Rect segRect = tester.getRect(segments);
    final Rect chapterRect = tester.getRect(chapters);
    expect(segRect.top, greaterThan(chapterRect.bottom));
    // Both inside the time bar's box.
    expect(bar.contains(segRect.center), isTrue);
    expect(bar.contains(chapterRect.center), isTrue);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('选集: 上集 / 下集 / 选集 in a list, 下个视频 outside one, '
      'nothing for offline files or live rooms', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);

    final List<TvHudAction> inList = source.resolveAction(
      TvHudActionId.episodes,
    );
    expect(inList.map((a) => a.buttonId), [
      'episodes.prev',
      'episodes.next',
      'episodes.list',
    ]);
    expect(inList.map((a) => a.label), ['上集', '下集', '选集 (3)']);
    inList[0].onPressed();
    inList[1].onPressed();
    expect(scene.intro.prevPlayCount, 1);
    expect(scene.intro.nextPlayCount, 1);

    scene.intro.videoDetail.value = VideoDetailData(
      title: '单个视频',
      pages: [Part(cid: 1001, page: 1, part: '单P')],
    );
    final TvHudAction next = _one(source, TvHudActionId.episodes);
    expect(next.buttonId, 'episodes.nextVideo');
    expect(next.label, '下个视频');
    next.onPressed();
    expect(scene.intro.playRelatedCount, 1);

    scene.vdc.isFileSource = true;
    expect(_ids(source, TvHudActionId.episodes), isEmpty);
    scene.vdc.isFileSource = false;
    scene.pl.isLive = true;
    expect(_ids(source, TvHudActionId.episodes), isEmpty);
  });

  testWidgets('选集 is hidden without an introduction', (tester) async {
    final _ActionScene scene = _ActionScene()..withIntro = false;
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.episodes), isEmpty);
  });

  testWidgets('播放顺序 shows the order and sets it; not in live rooms', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvHudAction order = _one(source, TvHudActionId.playOrder);
    expect(order.label, '播放顺序: ${PlayRepeat.pause.label}');
    order.onPressed();
    await tester.pumpAndSettle();
    final int cycleRow = PlayRepeat.values.indexOf(PlayRepeat.listCycle);
    _expectOption(cycleRow, PlayRepeat.listCycle.label);
    await tester.tap(_optionRow(cycleRow));
    await tester.pumpAndSettle();
    expect(scene.pl.playRepeat, PlayRepeat.listCycle);
    scene.pl.isLive = true;
    expect(_ids(source, TvHudActionId.playOrder), isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('弹幕开关 switches danmaku and shows its state', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    TvHudAction toggle = _one(source, TvHudActionId.danmakuToggle);
    expect((toggle.label, toggle.active), ('弹幕: 开', true));
    toggle.onPressed();
    expect(scene.pl.enableShowDanmakuAdaptive.value, isFalse);
    toggle = _one(source, TvHudActionId.danmakuToggle);
    expect((toggle.label, toggle.active), ('弹幕: 关', false));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('弹幕设置 opens upstream\'s danmaku panel, not the old TV '
      'dialog; hidden in picture-in-picture', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    _one(source, TvHudActionId.danmakuSettings).onPressed();
    await tester.pumpAndSettle();
    // Upstream's panel: smart blocking, its block types and sliders.
    expect(find.textContaining('智能云屏蔽'), findsOneWidget);
    expect(find.text('高级'), findsOneWidget);
    expect(find.textContaining('遥控器方向键选择'), findsNothing);
    Navigator.of(tester.element(find.textContaining('智能云屏蔽'))).pop();
    await tester.pumpAndSettle();

    scene.pl.isPipMode = true;
    expect(_ids(source, TvHudActionId.danmakuSettings), isEmpty);
  });

  testWidgets('高能进度条 shows once the trend has loaded and switches the '
      'chart; hidden with the setting off and for offline files', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.dmChart), isEmpty);

    scene.vdc.dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3]);
    final TvHudAction chart = _one(source, TvHudActionId.dmChart);
    expect((chart.label, chart.active), ('高能进度条', true));
    chart.onPressed();
    expect(scene.vdc.showDmTrendChart.value, isFalse);
    expect(_one(source, TvHudActionId.dmChart).active, isFalse);

    scene.pl.showDmChart = false;
    expect(_ids(source, TvHudActionId.dmChart), isEmpty);
    scene.pl.showDmChart = true;
    scene.vdc.isFileSource = true;
    expect(_ids(source, TvHudActionId.dmChart), isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('弹幕列表 opens upstream\'s danmaku pool; hidden without '
      'danmaku or the header', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.danmakuPool), isEmpty);
    scene.pl.danmakuController = _FakeDanmakuController();
    _one(source, TvHudActionId.danmakuPool).onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showDanmakuPool']);
    Navigator.of(tester.element(find.text('showDanmakuPool 0'))).pop();
    await tester.pumpAndSettle();
    scene.upstream.header = null;
    expect(_ids(source, TvHudActionId.danmakuPool), isEmpty);
  });

  testWidgets('点赞 likes on a press and starts 三连 on a hold; hidden for '
      'offline files and live rooms', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvHudAction like = _one(source, TvHudActionId.like);
    expect(like.label, '点赞 (长按三连)');
    like.onPressed();
    expect(scene.intro.likeCount, 1);
    like.onHoldStart!();
    expect(scene.pl.tripling, isTrue);
    like.onHoldEnd!(true);
    expect(scene.pl.tripling, isFalse);

    scene.intro.hasLike.value = true;
    expect(_one(source, TvHudActionId.like).label, '已赞 (长按三连)');
    scene.vdc.isFileSource = true;
    expect(_ids(source, TvHudActionId.like), isEmpty);
    scene.vdc.isFileSource = false;
    scene.pl.isLive = true;
    expect(_ids(source, TvHudActionId.like), isEmpty);
  });

  testWidgets('投币 closes the HUD and opens upstream\'s coin flow', (
    tester,
  ) async {
    _saveGroups(
      TvHudGroups.defaults.copyWith(bottom: const [TvHudActionId.coin]),
    );
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(find.byKey(TvHudAction.keyOf('coin')), findsOneWidget);
    _one(source, TvHudActionId.coin).onPressed();
    await tester.pumpAndSettle();
    expect(scene.intro.coinCount, 1);
    expect(find.byKey(TvHudAction.keyOf('coin')), findsNothing);
    scene.intro.coinNum.value = 1;
    expect(_one(source, TvHudActionId.coin).label, '已投币');
  });

  testWidgets('收藏 closes the HUD and opens upstream\'s favourites sheet', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    _one(source, TvHudActionId.favorite).onPressed();
    await tester.pumpAndSettle();
    expect(scene.intro.favSheetCount, 1);
    scene.intro.hasFav.value = true;
    final TvHudAction fav = _one(source, TvHudActionId.favorite);
    expect((fav.label, fav.active), ('已收藏', true));
  });

  testWidgets('稍后再看 adds to and removes from the watch-later list', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(_one(source, TvHudActionId.watchLater).label, '稍后再看');
    _one(source, TvHudActionId.watchLater).onPressed();
    await tester.pump();
    final TvHudAction later = _one(source, TvHudActionId.watchLater);
    expect((later.label, later.active), ('已在稍后再看', true));
    scene.withIntro = false;
    scene.pl.isLive = true;
    expect(_ids(source, TvHudActionId.watchLater), isEmpty);
  });

  testWidgets('音质 opens upstream\'s audio panel once the video has audio '
      'streams', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.audioQuality), isEmpty);

    scene.vdc
      ..currentAudioQa = AudioQuality.k192
      ..data = play_url.PlayUrlModel.fromJson({
        'dash': {
          'duration': 300,
          'video': [
            {'id': VideoQuality.high1080.code},
          ],
          'audio': [
            {'id': AudioQuality.k192.code},
          ],
        },
        'support_formats': [
          {'quality': VideoQuality.high1080.code, 'new_description': '1080P'},
        ],
      });
    final TvHudAction audio = _one(source, TvHudActionId.audioQuality);
    expect(audio.label, '音质: ${AudioQuality.k192.desc}');
    audio.onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showSetAudioQa']);
    Navigator.of(tester.element(find.text('showSetAudioQa 0'))).pop();
    await tester.pumpAndSettle();
    scene.vdc.isFileSource = true;
    expect(_ids(source, TvHudActionId.audioQuality), isEmpty);
  });

  testWidgets('解码格式 opens upstream\'s codec panel; hidden without the '
      'header', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    _one(source, TvHudActionId.decodeFormat).onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showSetDecodeFormats']);
    Navigator.of(tester.element(find.text('showSetDecodeFormats 0'))).pop();
    await tester.pumpAndSettle();
    scene.upstream.header = null;
    expect(_ids(source, TvHudActionId.decodeFormat), isEmpty);
  });

  testWidgets('超分辨率 is for animation only and sets the shader', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.superResolution), isEmpty);
    scene.pl.isAnim = true;
    final TvHudAction sr = _one(source, TvHudActionId.superResolution);
    expect(sr.label, '超分辨率: ${SuperResolutionType.disable.label}');
    sr.onPressed();
    await tester.pumpAndSettle();
    final int qualityRow = SuperResolutionType.values.indexOf(
      SuperResolutionType.quality,
    );
    _expectOption(qualityRow, SuperResolutionType.quality.label);
    await tester.tap(_optionRow(qualityRow));
    await tester.pumpAndSettle();
    expect(scene.pl.superResolutionType.value, SuperResolutionType.quality);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('播放器音量 opens upstream\'s volume dialog; hidden without a '
      'player', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(
      _one(source, TvHudActionId.playerVolume).label,
      startsWith('播放器音量: '),
    );
    _one(source, TvHudActionId.playerVolume).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.volumeCount, 1);
    scene.pl.noPlayer = true;
    expect(_ids(source, TvHudActionId.playerVolume), isEmpty);
  });

  testWidgets('定时关闭 opens upstream\'s timer panel, for live rooms too', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    _one(source, TvHudActionId.shutdownTimer).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.shutdownCount, 1);
    expect(scene.upstream.shutdownIsLive, isFalse);
    scene.pl.isLive = true;
    _one(source, TvHudActionId.shutdownTimer).onPressed();
    expect(scene.upstream.shutdownIsLive, isTrue);
    scene.pl.isPipMode = true;
    expect(_ids(source, TvHudActionId.shutdownTimer), isEmpty);
  });

  testWidgets('重新加载 reloads the video, or refreshes a live room as 刷新', (
    tester,
  ) async {
    int refreshed = 0;
    final _ActionScene scene = _ActionScene()..onRefresh = () => refreshed++;
    final TvHudActionSource source = await scene.pump(tester);
    expect(_one(source, TvHudActionId.reload).label, '重新加载');
    _one(source, TvHudActionId.reload).onPressed();
    expect(scene.vdc.reloadCount, 1);

    scene.vdc.isFileSource = true;
    expect(_ids(source, TvHudActionId.reload), isEmpty);
    scene.pl.isLive = true;
    expect(_one(source, TvHudActionId.reload).label, '刷新');
    _one(source, TvHudActionId.reload).onPressed();
    expect(refreshed, 1);
  });

  testWidgets('重新加载 is hidden in a live room with nothing to refresh', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    scene.pl.isLive = true;
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.reload), isEmpty);
  });

  testWidgets('播放信息 opens upstream\'s player info; hidden without a '
      'player', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    _one(source, TvHudActionId.playerInfo).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.playerInfoCount, 1);
    scene.pl.noPlayer = true;
    expect(_ids(source, TvHudActionId.playerInfo), isEmpty);
  });

  testWidgets('更多选项 opens upstream\'s whole settings sheet; hidden '
      'without the header', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    _one(source, TvHudActionId.fullSettings).onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showSettingSheet']);
    Navigator.of(tester.element(find.text('showSettingSheet 0'))).pop();
    await tester.pumpAndSettle();
    scene.upstream.header = null;
    expect(_ids(source, TvHudActionId.fullSettings), isEmpty);
  });

  testWidgets('编辑按钮 is always there and opens the editor', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    _one(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();
    expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
  });

  testWidgets('D-pad: 弹幕设置 opens upstream\'s danmaku panel with focus '
      'inside it, and Back returns to the player', (tester) async {
    await _pumpVideoPage(tester);
    await walkPath(tester, '全屏', [
      (menuKey, '00:30'),
      (dpadUp, '弹幕: 开'),
      (dpadRight, '弹幕设置'),
    ]);
    await tester.sendKeyEvent(dpadSelect);
    await tester.pumpAndSettle();
    expect(find.textContaining('智能云屏蔽'), findsOneWidget);
    expect(_focusInsideRouteOf('弹幕设置'), isTrue);
    for (int i = 0; i < 3; i++) {
      await tester.sendKeyEvent(dpadDown);
      await tester.pumpAndSettle();
      expect(_focusInsideRouteOf('弹幕设置'), isTrue);
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('智能云屏蔽'), findsNothing);
    expect(focusedLabel(), '全屏');
  });

  testWidgets('D-pad: 画质 opens upstream\'s quality panel with focus inside '
      'it, and Back returns to the player', (tester) async {
    final FakePlPlayerController pl = FakePlPlayerController();
    final FakeVideoDetailController vdc = FakeVideoDetailController(
      plPlayerController: pl,
    );
    final _FakeUpstream upstream = _FakeUpstream(header: _FakeHeaderPanels());
    await _pumpVideoPage(
      tester,
      player: pl,
      intro: FakeUgcIntroController(videoDetailCtr: vdc),
      upstream: upstream,
    );
    await walkPath(tester, '全屏', [
      (menuKey, '00:30'),
      (dpadDown, '上集'),
    ]);
    // Right along the row until 画质.
    for (int i = 0; i < 12 && focusedLabel() != '画质: 1080P'; i++) {
      await tester.sendKeyEvent(dpadRight);
      await tester.pumpAndSettle();
    }
    expect(focusedLabel(), '画质: 1080P');
    await tester.sendKeyEvent(dpadSelect);
    await tester.pumpAndSettle();
    expect(upstream.header!.calls, ['showSetVideoQa']);
    expect(_focusInsideRouteOf('showSetVideoQa 0'), isTrue);
    await tester.sendKeyEvent(dpadDown);
    await tester.pumpAndSettle();
    expect(_focusInsideRouteOf('showSetVideoQa 0'), isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('showSetVideoQa 0'), findsNothing);
    expect(focusedLabel(), '全屏');
  });
}

// ---------------------------------------------------------------------------
// M14.3: the layout, the editable groups, the ⋮ menu and the editor.

/// Saves [groups] as the editor does. The test box is in memory, and Hive
/// updates it at once, so the write needn't be awaited inside the fake clock.
void _saveGroups(TvHudGroups groups) =>
    unawaited(groups.save(GStorage.setting));

/// The saved lists, read straight from the settings box.
List<Object?> _savedIds(String key) =>
    (GStorage.setting.get(key) as List?)?.toList() ?? const ['(nothing)'];

/// Focuses the HUD control with [key] (a pill, or an editor button).
Future<void> _focusKey(WidgetTester tester, Key key) async {
  // The control's own Focus is the outermost one under the key; the pills'
  // `ExcludeFocus` adds another further down.
  final Element focus = find
      .descendant(
        of: find.byKey(key),
        matching: find.byType(Focus),
        matchRoot: true,
      )
      .evaluate()
      .first;
  Element? child;
  focus.visitChildElements((Element e) => child = e);
  Focus.of(child!, createDependency: false).requestFocus();
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  if (key == dpadBack) {
    await tester.binding.handlePopRoute();
  } else {
    await tester.sendKeyEvent(key);
  }
  await tester.pumpAndSettle();
}

/// The ids of the buttons drawn inside [group], left to right.
List<String> _drawn(WidgetTester tester, Key group) {
  final List<(Offset, String)> found = [];
  for (final Element e
      in find
          .descendant(
            of: find.byKey(group),
            matching: find.byWidgetPredicate(
              (Widget w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith('tvHudAction:'),
            ),
          )
          .evaluate()) {
    final String id = (e.widget.key! as ValueKey<String>).value.substring(
      'tvHudAction:'.length,
    );
    found.add((tester.getRect(find.byKey(e.widget.key!)).topLeft, id));
  }
  // Reading order: by row, then left to right.
  found.sort(
    (a, b) => a.$1.dy != b.$1.dy
        ? a.$1.dy.compareTo(b.$1.dy)
        : a.$1.dx.compareTo(b.$1.dx),
  );
  return [for (final (_, String id) in found) id];
}

void _layoutTests() {
  test('saved lists: unknown, unpinnable and repeated ids are skipped, the '
      'top right keeps its first 17, and an empty list stays empty', () {
    // The 25 pinnable entries of a video, in menu order, with noise mixed in.
    final List<String> all = [
      for (final TvHudActionId id in TvHudActionId.values)
        if (id.pinnable && id.scope.allows(live: false)) id.name,
    ];
    expect(all, hasLength(25));
    final TvHudGroups groups = TvHudGroups.fromSaved(
      topRight: ['gone', 'editButtons', all[0], all[0], ...all.skip(1)],
      bottom: [all[0], all[17], 42, all[24]],
      showLabels: false,
      buttonsAboveBar: true,
    );
    // 3 rows of 6, less ⋮.
    expect(TvHudGroups.maxTopRight, 17);
    expect(groups.topRight.map((e) => e.name), all.take(17));
    // all[17] fell off the top right, so the bottom can have it; all[0] is
    // already pinned.
    expect(groups.bottom.map((e) => e.name), [all[17], all[24]]);
    expect(groups.showLabels, isFalse);
    expect(groups.buttonsAboveBar, isTrue);

    expect(TvHudGroups.fromSaved(), TvHudGroups.defaults);
    expect(TvHudGroups.defaults.buttonsAboveBar, isFalse);
    expect(
      TvHudGroups.fromSaved(buttonsAboveBar: 'yes').buttonsAboveBar,
      isFalse,
    );
    expect(
      TvHudGroups.fromSaved(topRight: const [], bottom: 'not a list'),
      TvHudGroups.defaults.copyWith(topRight: const []),
    );
    expect(TvHudGroups.defaults.topRight, [
      TvHudActionId.danmakuToggle,
      TvHudActionId.danmakuSettings,
      TvHudActionId.dmChart,
    ]);
    expect(TvHudGroups.defaults.bottom, [
      TvHudActionId.episodes,
      TvHudActionId.quality,
      TvHudActionId.subtitle,
      TvHudActionId.speed,
      TvHudActionId.videoFit,
    ]);
    expect(
      TvHudGroups.defaults.unpinned,
      isNot(contains(TvHudActionId.editButtons)),
    );
  });

  testWidgets('the HUD draws both groups from the saved lists and skips '
      'unknown ids; the top right is rows of 6, aligned right, with ⋮ last '
      'in the first row', (tester) async {
    unawaited(
      GStorage.setting.putAll(<String, Object>{
        TvHudGroups.topRightKey: [
          'speed',
          'noSuchButton',
          'videoFit',
          'danmakuToggle',
          'playOrder',
          'danmakuSettings',
          'like',
          'coin',
          'favorite',
        ],
        TvHudGroups.bottomKey: ['quality', 'removedLongAgo', 'watchLater'],
      }),
    );
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    await _press(tester, dpadUp);

    expect(_drawn(tester, TvPlayerHud.topRightGroupKey), [
      'speed',
      'videoFit',
      'danmakuToggle',
      'playOrder',
      'danmakuSettings',
      'like',
      'coin',
      'favorite',
    ]);
    expect(_drawn(tester, TvPlayerHud.bottomGroupKey), [
      'quality',
      'watchLater',
    ]);
    Rect rect(Key key) => tester.getRect(find.byKey(key));
    Rect button(String id) => rect(TvHudAction.keyOf(id));
    // First row: five buttons, then ⋮; the second row holds the rest.
    final Rect menu = rect(TvPlayerHud.menuButtonKey);
    for (final String id in [
      'speed',
      'videoFit',
      'danmakuToggle',
      'playOrder',
      'danmakuSettings',
    ]) {
      expect(button(id).center.dy, moreOrLessEquals(menu.center.dy));
      expect(button(id).right, lessThan(menu.left));
    }
    expect(button('like').top, greaterThan(menu.bottom));
    expect(button('favorite').center.dy, button('like').center.dy);
    // Aligned right: both rows end at the same edge.
    expect(button('favorite').right, moreOrLessEquals(menu.right));
    // Icon-only.
    expect(
      find.descendant(
        of: find.byKey(TvPlayerHud.topRightGroupKey),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
    // The bottom row shows its labels by default, under the time bar.
    expect(
      find.descendant(
        of: find.byKey(TvPlayerHud.bottomGroupKey),
        matching: find.text('画质: 1080P'),
      ),
      findsOneWidget,
    );
    expect(
      rect(TvPlayerHud.bottomGroupKey).top,
      greaterThan(rect(TvPlayerHud.timeBarKey).bottom),
    );
  });

  testWidgets('按钮在进度条上方: the bottom row moves above the time bar, '
      'and the D-pad follows', (tester) async {
    _saveGroups(TvHudGroups.defaults.copyWith(buttonsAboveBar: true));
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    await _press(tester, dpadUp);
    Rect rect(Key key) => tester.getRect(find.byKey(key));
    expect(
      rect(TvPlayerHud.bottomGroupKey).bottom,
      lessThan(rect(TvPlayerHud.timeBarKey).top),
    );
    // Still the first focus, with the buttons above it.
    expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
    await _press(tester, dpadUp);
    expect(_focusOn(TvHudAction.keyOf('episodes.prev')), isTrue);
    await _press(tester, dpadDown);
    expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
  });

  testWidgets('按钮在进度条上方 with 显示按钮文字 off: the focus label is '
      'drawn above the button, clear of the time bar', (tester) async {
    _saveGroups(
      TvHudGroups.defaults.copyWith(buttonsAboveBar: true, showLabels: false),
    );
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    await _press(tester, dpadUp);
    await _press(tester, dpadUp);
    final Key prev = TvHudAction.keyOf('episodes.prev');
    expect(_focusOn(prev), isTrue);
    final Rect label = tester.getRect(find.byKey(TvPlayerHud.focusLabelKey));
    expect(
      label.bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(prev)).top),
    );
    expect(
      label.overlaps(tester.getRect(find.byKey(TvPlayerHud.timeBarKey))),
      isFalse,
    );
  });

  testWidgets('a long title wraps to three lines and ends in … only past '
      'them', (tester) async {
    final _ActionScene scene = _ActionScene();
    scene.intro.videoDetail.value = VideoDetailData(
      title: List<String>.filled(40, '很长的视频标题').join(),
    );
    await scene.pump(tester);
    await _press(tester, dpadUp);
    final Text title = tester.widget<Text>(find.byKey(TvPlayerHud.titleKey));
    expect((title.maxLines, title.overflow), (3, TextOverflow.ellipsis));
    final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(TvPlayerHud.titleKey),
        matching: find.byType(RichText),
      ),
    );
    expect(paragraph.didExceedMaxLines, isTrue);
    final double line = paragraph.getFullHeightForCaret(
      const TextPosition(offset: 0),
    );
    expect(paragraph.size.height, moreOrLessEquals(3 * line, epsilon: 2));

    // A short one stays on one line.
    await tester.pumpWidget(const SizedBox.shrink());
    final _ActionScene other = _ActionScene();
    other.intro.videoDetail.value = VideoDetailData(title: '短标题');
    await other.pump(tester);
    await _press(tester, dpadUp);
    expect(tester.widget<Text>(find.byKey(TvPlayerHud.titleKey)).data, '短标题');
    final RenderParagraph short = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(TvPlayerHud.titleKey),
        matching: find.byType(RichText),
      ),
    );
    expect(short.didExceedMaxLines, isFalse);
    expect(short.size.height, moreOrLessEquals(line, epsilon: 2));
  });

  testWidgets('显示按钮文字 off: the bottom row is icon-only, and the focused '
      'button\'s name is drawn under it without moving the row', (
    tester,
  ) async {
    _saveGroups(TvHudGroups.defaults.copyWith(showLabels: false));
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    await _press(tester, dpadUp);

    expect(
      find.descendant(
        of: find.byKey(TvPlayerHud.bottomGroupKey),
        matching: find.text('画质: 1080P'),
      ),
      findsNothing,
    );
    expect(find.byKey(TvPlayerHud.focusLabelKey), findsNothing);

    final Key next = TvHudAction.keyOf('episodes.next');
    final Rect row = tester.getRect(find.byKey(TvPlayerHud.bottomGroupKey));
    final Rect nextBefore = tester.getRect(find.byKey(next));

    await _press(tester, dpadDown);
    expect(_focusOn(TvHudAction.keyOf('episodes.prev')), isTrue);
    expect(find.byKey(TvPlayerHud.focusLabelKey), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(TvPlayerHud.focusLabelKey),
        matching: find.text('上集'),
      ),
      findsOneWidget,
    );

    await _press(tester, dpadRight);
    expect(_focusOn(next), isTrue);
    final Rect label = tester.getRect(find.byKey(TvPlayerHud.focusLabelKey));
    expect(_textIn(TvPlayerHud.focusLabelKey, '下集'), findsOneWidget);
    expect(
      label.top,
      greaterThanOrEqualTo(tester.getRect(find.byKey(next)).bottom),
    );
    expect(label.center.dx, moreOrLessEquals(nextBefore.center.dx, epsilon: 1));
    // Neither the label nor the focused border moves anything.
    expect(tester.getRect(find.byKey(next)), nextBefore);
    expect(tester.getRect(find.byKey(TvPlayerHud.bottomGroupKey)), row);
  });

  testWidgets('the time bar with the HUD open: Left / Right seek, Select '
      'plays and pauses; the 高能进度条 chart is drawn over the bar', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    scene.vdc.dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3]);
    await scene.pump(tester);
    await _press(tester, dpadUp);
    expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);

    await tester.sendKeyEvent(dpadRight);
    await tester.pump();
    expect(scene.pl.seekTargets.last, const Duration(seconds: 40));
    expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
    await tester.pump(const Duration(seconds: 2));
    await tester.sendKeyEvent(dpadLeft);
    await tester.pump();
    expect(scene.pl.seekTargets.last, const Duration(seconds: 20));
    await tester.sendKeyEvent(dpadSelect);
    await tester.pump();
    expect(scene.pl.doubleTapCenterCount, 1);
    expect(_timeBar, findsOneWidget);

    final Finder chart = find.descendant(
      of: find.byKey(TvPlayerHud.dmChartKey),
      matching: find.byType(LineChart),
    );
    expect(chart, findsOneWidget);
    final Rect bar = tester.getRect(_timeBar);
    final Rect chartRect = tester.getRect(chart);
    expect(chartRect.bottom, lessThanOrEqualTo(bar.bottom));
    expect(chartRect.top, greaterThanOrEqualTo(bar.top - 4));
    expect(
      find.ancestor(of: chart, matching: find.byType(RepaintBoundary)),
      findsWidgets,
    );

    scene.vdc.showDmTrendChart.value = false;
    await tester.pumpAndSettle();
    expect(chart, findsNothing);
  });

  testWidgets('the ⋮ menu lists every available entry by group, with 翻译 and '
      '章节 in 播放; the HUD waits while it is open; a choice runs and '
      'focus returns to ⋮', (tester) async {
    final _ActionScene scene = _ActionScene();
    scene.vdc
      ..languages.value = [play_url.LanguageItem(lang: 'en', title: '英语')]
      ..viewPointList.addAll(const [
        ViewPointSegment(end: 0.4, title: '开场', from: 0, to: 120),
        ViewPointSegment(end: 1.0, title: '正片', from: 120, to: 300),
      ]);
    await scene.pump(tester);
    await _press(tester, dpadUp);
    await _focusKey(tester, TvPlayerHud.menuButtonKey);
    await _press(tester, dpadSelect);

    expect(find.byKey(TvPlayerHud.menuPanelKey), findsOneWidget);
    double top(String text) => tester
        .getRect(
          find.descendant(
            of: find.byKey(TvPlayerHud.menuPanelKey),
            matching: find.text(text),
          ),
        )
        .top;
    final List<double> headers = [
      for (final TvHudMenuGroup g in TvHudMenuGroup.values) top(g.label),
    ];
    expect(headers, orderedEquals([...headers]..sort()));
    double entry(String buttonId) =>
        tester.getRect(find.byKey(TvPlayerHud.menuEntryKey(buttonId))).top;
    expect(entry('aiTranslate'), greaterThan(top('播放')));
    expect(entry('viewPoints'), lessThan(top('弹幕')));
    expect(entry('coin'), greaterThan(top('互动')));
    expect(entry('editButtons'), greaterThan(top('其他')));
    // Focus starts on the first entry.
    expect(_focusOn(TvPlayerHud.menuEntryKey('quality')), isTrue);

    // The HUD stays while the menu is open.
    await tester.pump(const Duration(seconds: 6));
    expect(_timeBar, findsOneWidget);

    await _focusKey(tester, TvPlayerHud.menuEntryKey('danmakuToggle'));
    await _press(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.menuPanelKey), findsNothing);
    expect(scene.pl.enableShowDanmakuAdaptive.value, isFalse);
    expect(_timeBar, findsOneWidget);
    expect(_focusOn(TvPlayerHud.menuButtonKey), isTrue);

    // Auto-hide runs again once the menu is closed.
    await tester.pump(const Duration(seconds: 6));
    expect(_timeBar, findsNothing);
  });

  testWidgets('editor: Select picks a button up, Left / Right reorder, Up / '
      'Down move between the rows, Back puts it down, and the result '
      'survives a restart', (tester) async {
    final _ActionScene scene = _ActionScene();
    scene.vdc.dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3]);
    final TvHudActionSource source = await scene.pump(tester);
    await _press(tester, dpadUp);
    _one(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();
    expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
    // The first pinned button has focus.
    expect(
      _focusOn(TvPlayerHud.editorItemKey(TvHudActionId.danmakuToggle)),
      isTrue,
    );

    // Auto-hide is paused while the editor is open.
    await tester.pump(const Duration(seconds: 6));
    expect(_timeBar, findsOneWidget);

    String hint() =>
        tester.widget<Text>(find.byKey(TvPlayerHud.editorHintKey)).data!;

    await _press(tester, dpadSelect);
    expect(hint(), contains('正在移动「弹幕开关」'));
    expect(find.byIcon(Icons.arrow_left_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_right_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_drop_up_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_drop_down_rounded), findsOneWidget);
    expect(find.textContaining('◀'), findsNothing);
    expect(find.textContaining('▶'), findsNothing);
    expect(find.textContaining('▲'), findsNothing);
    expect(find.textContaining('▼'), findsNothing);
    await _press(tester, dpadRight);
    expect(_savedIds(TvHudGroups.topRightKey), [
      'danmakuSettings',
      'danmakuToggle',
      'dmChart',
    ]);
    expect(
      _focusOn(TvPlayerHud.editorItemKey(TvHudActionId.danmakuToggle)),
      isTrue,
    );
    await _press(tester, dpadDown);
    expect(_savedIds(TvHudGroups.topRightKey), ['danmakuSettings', 'dmChart']);
    expect(_savedIds(TvHudGroups.bottomKey), [
      'episodes',
      'quality',
      'subtitle',
      'speed',
      'videoFit',
      'danmakuToggle',
    ]);
    await _press(tester, dpadLeft);
    expect(_savedIds(TvHudGroups.bottomKey).last, 'videoFit');
    // Down from the bottom row unpins it.
    await _press(tester, dpadDown);
    expect(_savedIds(TvHudGroups.bottomKey), isNot(contains('danmakuToggle')));
    expect(
      _focusOn(TvPlayerHud.editorItemKey(TvHudActionId.danmakuToggle)),
      isTrue,
    );

    // Back puts it down; the editor stays.
    await _press(tester, dpadBack);
    expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
    expect(hint(), isNot(contains('正在移动')));
    // Now Left / Right move focus, not the button.
    await _press(tester, dpadRight);
    expect(
      _focusOn(TvPlayerHud.editorItemKey(TvHudActionId.danmakuToggle)),
      isFalse,
    );

    // Pin 弹幕列表 and 点赞 top right.
    for (final TvHudActionId id in [
      TvHudActionId.danmakuPool,
      TvHudActionId.like,
    ]) {
      await _focusKey(tester, TvPlayerHud.editorItemKey(id));
      await _press(tester, dpadSelect);
      await _press(tester, dpadUp);
      await _press(tester, dpadUp);
      await _press(tester, dpadSelect);
    }
    expect(_savedIds(TvHudGroups.topRightKey), [
      'danmakuSettings',
      'dmChart',
      'danmakuPool',
      'like',
    ]);

    // Back closes the editor; the HUD redraws its groups and focus returns
    // to ⋮.
    await _press(tester, dpadBack);
    expect(find.byKey(TvPlayerHud.editorKey), findsNothing);
    expect(_timeBar, findsOneWidget);
    expect(_focusOn(TvPlayerHud.menuButtonKey), isTrue);
    expect(_drawn(tester, TvPlayerHud.topRightGroupKey), [
      'danmakuSettings',
      'dmChart',
      'like',
    ]);
    expect(
      find.byKey(TvHudAction.keyOf('danmakuToggle')),
      findsNothing,
    );

    // A restart reads the same lists.
    await tester.pumpWidget(const SizedBox.shrink());
    final _ActionScene again = _ActionScene();
    again.vdc.dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3]);
    await again.pump(tester);
    await _press(tester, dpadUp);
    expect(_drawn(tester, TvPlayerHud.topRightGroupKey), [
      'danmakuSettings',
      'dmChart',
      'like',
    ]);
    expect(_drawn(tester, TvPlayerHud.bottomGroupKey), [
      'episodes.prev',
      'episodes.next',
      'episodes.list',
      'quality',
      'speed',
      'videoFit',
    ]);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('editor: 显示按钮文字 saves at once and survives a restart; '
      '恢复默认 asks first, and 取消 changes nothing', (tester) async {
    _saveGroups(
      const TvHudGroups(
        topRight: [TvHudActionId.coin],
        bottom: [TvHudActionId.speed],
        showLabels: true,
      ),
    );
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    await _press(tester, dpadUp);
    _one(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();

    await _focusKey(tester, TvPlayerHud.editorShowLabelsKey);
    await _press(tester, dpadSelect);
    expect(GStorage.setting.get(TvHudGroups.showLabelsKey), isFalse);
    expect(
      _textIn(TvPlayerHud.editorShowLabelsKey, '显示按钮文字: 关'),
      findsOneWidget,
    );

    await _focusKey(tester, TvPlayerHud.editorResetKey);
    await _press(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.editorResetConfirmKey), findsOneWidget);
    // Focus starts on 取消.
    expect(focusedLabel(), '取消');
    await _press(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.editorResetConfirmKey), findsNothing);
    expect(_savedIds(TvHudGroups.topRightKey), ['coin']);
    expect(GStorage.setting.get(TvHudGroups.showLabelsKey), isFalse);

    // Back closes the editor; the bottom row is icon-only now.
    await _press(tester, dpadBack);
    expect(
      find.descendant(
        of: find.byKey(TvPlayerHud.bottomGroupKey),
        matching: find.text('倍速: 1.0x'),
      ),
      findsNothing,
    );

    // After a restart, the option still holds; 恢复默认 then resets it all.
    await tester.pumpWidget(const SizedBox.shrink());
    final _ActionScene again = _ActionScene();
    final TvHudActionSource source2 = await again.pump(tester);
    await _press(tester, dpadUp);
    expect(find.byKey(TvHudAction.keyOf('speed')), findsOneWidget);
    expect(_textIn(TvHudAction.keyOf('speed'), '倍速: 1.0x'), findsNothing);
    _one(source2, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();
    expect(
      _textIn(TvPlayerHud.editorShowLabelsKey, '显示按钮文字: 关'),
      findsOneWidget,
    );
    await _focusKey(tester, TvPlayerHud.editorResetKey);
    await _press(tester, dpadSelect);
    await _focusKey(tester, TvPlayerHud.editorResetConfirmKey);
    await _press(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.editorResetConfirmKey), findsNothing);
    expect(TvHudGroups.read(GStorage.setting), TvHudGroups.defaults);
    expect(
      _textIn(TvPlayerHud.editorShowLabelsKey, '显示按钮文字: 开'),
      findsOneWidget,
    );
    await _focusKey(tester, TvPlayerHud.editorDoneKey);
    await _press(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.editorKey), findsNothing);
    expect(_textIn(TvHudAction.keyOf('speed'), '倍速: 1.0x'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('editor: a top right of 17 refuses an 18th; 按钮在进度条上方 '
      'saves at once and flips the HUD when the editor closes', (
    tester,
  ) async {
    const List<TvHudActionId> bottom = [
      TvHudActionId.quality,
      TvHudActionId.speed,
      TvHudActionId.videoFit,
      TvHudActionId.subtitle,
      TvHudActionId.episodes,
      TvHudActionId.playOrder,
      TvHudActionId.fullSettings,
    ];
    // A full top right: the first 17 pinnable video entries not in the
    // bottom row.
    final List<TvHudActionId> top = [
      for (final TvHudActionId id in TvHudActionId.values)
        if (id.pinnable && id.scope.allows(live: false) && !bottom.contains(id))
          id,
    ].take(TvHudGroups.maxTopRight).toList();
    expect(top, hasLength(TvHudGroups.maxTopRight));
    _saveGroups(TvHudGroups(topRight: top, bottom: bottom, showLabels: true));
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    await _press(tester, dpadUp);
    _one(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();
    expect(_textIn(TvPlayerHud.editorKey, '右上角 17/17'), findsOneWidget);

    await _focusKey(tester, TvPlayerHud.editorItemKey(TvHudActionId.speed));
    await _press(tester, dpadSelect);
    await _press(tester, dpadUp);
    expect(_savedIds(TvHudGroups.topRightKey), hasLength(17));
    expect(_savedIds(TvHudGroups.bottomKey), contains('speed'));
    expect(find.textContaining('右上角最多 17 个'), findsOneWidget);
    await _press(tester, dpadSelect);

    await _focusKey(tester, TvPlayerHud.editorButtonsAboveBarKey);
    await _press(tester, dpadSelect);
    expect(GStorage.setting.get(TvHudGroups.buttonsAboveBarKey), isTrue);
    expect(
      _textIn(TvPlayerHud.editorButtonsAboveBarKey, '按钮在进度条上方: 开'),
      findsOneWidget,
    );

    await _press(tester, dpadBack);
    expect(find.byKey(TvPlayerHud.editorKey), findsNothing);
    expect(
      tester.getRect(find.byKey(TvPlayerHud.bottomGroupKey)).bottom,
      lessThan(tester.getRect(_timeBar).top),
    );
    await tester.pump(const Duration(seconds: 6));
  });
}

// -----------------------------------------------------------------------------
// M15.3: the live room's entries and groups.

class FakeLiveRoomController extends Fake implements LiveRoomController {
  /// `null` until the room's URLs load (upstream's `late` field).
  List<live_stream.Stream>? streams;

  @override
  List<live_stream.Stream> get stream =>
      streams ?? (throw StateError('stream not loaded'));

  @override
  int streamIndex = 0;
  @override
  int formatIndex = 0;
  @override
  int codecIndex = 0;
  @override
  int liveUrlIndex = 0;

  final List<(int, int, int, int)> initLiveUrlCalls = [];
  @override
  Future<void>? initLiveUrl({
    int streamIndex = 0,
    int formatIndex = 0,
    int codecIndex = 0,
    int liveUrlIndex = 0,
    bool preferLiveAccel = false,
  }) {
    initLiveUrlCalls.add((streamIndex, formatIndex, codecIndex, liveUrlIndex));
    this.streamIndex = streamIndex;
    this.formatIndex = formatIndex;
    this.codecIndex = codecIndex;
    this.liveUrlIndex = liveUrlIndex;
    return null;
  }

  @override
  List<LiveQuality> acceptQnList = const [LiveQuality.origin];

  @override
  final Rxn<LiveQuality> currentQn = Rxn<LiveQuality>(LiveQuality.origin);

  @override
  bool isMainLogin = true;

  @override
  int roomId = 42;

  @override
  bool showSuperChat = true;

  @override
  PageController? pageController = PageController();

  @override
  final RxInt pageIndex = 0.obs;

  @override
  final RxList<SuperChatItem> superChatMsg = <SuperChatItem>[].obs;

  @override
  final Rxn<SuperChatItem> fsSC = Rxn<SuperChatItem>();

  @override
  final RxString title = '直播间标题'.obs;

  @override
  final Rxn<RoomInfoH5Data> roomInfoH5 = Rxn<RoomInfoH5Data>();

  @override
  final RxnString watchedShow = RxnString();

  @override
  final RxnString onlineCount = RxnString();
}

/// Two protocols: one format with an AVC and an HEVC codec (two hosts on
/// AVC), and one format with one codec and host.
List<live_stream.Stream> _liveStreams() => [
  live_stream.Stream(
    protocolName: 'http_stream',
    format: [
      live_format.Format(
        formatName: 'flv',
        codec: [
          CodecItem(
            codecName: 'avc',
            currentQn: LiveQuality.origin,
            acceptQn: const [LiveQuality.origin],
            baseUrl: '/live',
            urlInfo: [
              UrlInfo(host: 'https://cn-a.bilivideo.com', extra: ''),
              UrlInfo(host: 'https://cn-b.bilivideo.com', extra: ''),
            ],
          ),
          CodecItem(
            codecName: 'hevc',
            currentQn: LiveQuality.origin,
            acceptQn: const [LiveQuality.origin],
            baseUrl: '/live',
            urlInfo: [UrlInfo(host: 'https://cn-c.bilivideo.com', extra: '')],
          ),
        ],
      ),
    ],
  ),
  live_stream.Stream(
    protocolName: 'http_hls',
    format: [
      live_format.Format(
        formatName: 'fmp4',
        codec: [
          CodecItem(
            codecName: 'avc',
            currentQn: LiveQuality.bluRay,
            acceptQn: const [LiveQuality.bluRay],
            baseUrl: '/live',
            urlInfo: [UrlInfo(host: 'https://cn-d.bilivideo.com', extra: '')],
          ),
        ],
      ),
    ],
  ),
];

/// A fullscreen HUD in a live room with [_liveStreams] loaded.
_ActionScene _liveScene({bool fullScreen = true}) {
  final _ActionScene scene = _ActionScene()
    ..withIntro = false
    ..liveRoom = (FakeLiveRoomController()..streams = _liveStreams());
  scene.pl
    ..isLive = true
    ..isFullScreen.value = fullScreen;
  return scene;
}

FakeLiveRoomController _liveOf(_ActionScene scene) =>
    scene.liveRoom! as FakeLiveRoomController;

void _liveRoomTests() {
  test('every entry is scoped: a live room keeps the agreed entries, and the '
      'new ones are live-only', () {
    expect(
      [
        for (final TvHudActionId id in TvHudActionId.values)
          if (id.scope.allows(live: true)) id,
      ],
      [
        TvHudActionId.quality,
        TvHudActionId.liveRoute,
        TvHudActionId.videoFit,
        TvHudActionId.danmakuToggle,
        TvHudActionId.danmakuSettings,
        TvHudActionId.sendDanmaku,
        TvHudActionId.liveDmBlock,
        TvHudActionId.superChat,
        TvHudActionId.playerVolume,
        TvHudActionId.shutdownTimer,
        TvHudActionId.reload,
        TvHudActionId.playerInfo,
        TvHudActionId.hudStyle,
        TvHudActionId.editButtons,
      ],
    );
    for (final TvHudActionId id in [
      TvHudActionId.liveRoute,
      TvHudActionId.sendDanmaku,
      TvHudActionId.liveDmBlock,
      TvHudActionId.superChat,
    ]) {
      expect(id.scope, TvHudScope.live, reason: '$id');
      expect(id.pinnable, isTrue, reason: '$id');
    }
    expect(TvHudActionId.reload.titleFor(live: true), '刷新');
    expect(TvHudActionId.reload.titleFor(live: false), '重新加载');
  });

  testWidgets('a video resolves no live entry, and a live room no video '
      'entry', (tester) async {
    final _ActionScene scene = _liveScene()..onRefresh = () {};
    final TvHudActionSource source = await scene.pump(tester);
    for (final TvHudActionId id in TvHudActionId.values) {
      if (!id.scope.allows(live: true)) {
        expect(_ids(source, id), isEmpty, reason: '$id in a live room');
      }
    }
    expect(_ids(source, TvHudActionId.liveRoute), ['liveRoute']);
    expect(_ids(source, TvHudActionId.sendDanmaku), ['sendDanmaku']);
    expect(_ids(source, TvHudActionId.liveDmBlock), ['liveDmBlock']);

    scene.pl.isLive = false;
    for (final TvHudActionId id in [
      TvHudActionId.liveRoute,
      TvHudActionId.sendDanmaku,
      TvHudActionId.liveDmBlock,
      TvHudActionId.superChat,
    ]) {
      expect(_ids(source, id), isEmpty, reason: '$id in a video');
    }
  });

  testWidgets('切换路线 lists the routes under 协议 · 格式 headers with the '
      'current one marked; choosing one reloads from it and saves it', (
    tester,
  ) async {
    final _ActionScene scene = _liveScene();
    final FakeLiveRoomController live = _liveOf(scene)
      ..codecIndex = 0
      ..liveUrlIndex = 1; // cn-b
    final TvHudActionSource source = await scene.pump(tester);
    await _press(tester, dpadUp);

    _one(source, TvHudActionId.liveRoute).onPressed();
    await tester.pumpAndSettle();
    expect(_optionList, findsOneWidget);
    final List<String> rows = [
      for (int i = 0; i < 6; i++)
        tester
            .widgetList<Text>(
              find.descendant(of: _optionRow(i), matching: find.byType(Text)),
            )
            .first
            .data!,
    ];
    expect(rows, [
      'http_stream · flv',
      'avc (原画) · cn-a.bilivideo.com',
      'avc (原画) · cn-b.bilivideo.com',
      'hevc (原画) · cn-c.bilivideo.com',
      'http_hls · fmp4',
      'avc (蓝光) · cn-d.bilivideo.com',
    ]);
    // Focus starts on the current route; headers can't take focus.
    expect(_focusOn(TvPlayerHud.optionItemKey(2)), isTrue);
    await _press(tester, dpadUp);
    expect(_focusOn(TvPlayerHud.optionItemKey(1)), isTrue);
    await _press(tester, dpadDown);
    await _press(tester, dpadDown);
    await _press(tester, dpadDown);
    expect(_focusOn(TvPlayerHud.optionItemKey(5)), isTrue);
    await _press(tester, dpadSelect);

    expect(_optionList, findsNothing);
    expect(live.initLiveUrlCalls, [(1, 0, 0, 0)]);
    expect(GStorage.setting.get(SettingBoxKey.liveStream), [
      'http_hls',
      'fmp4',
      'avc',
    ]);
  });

  testWidgets('切换路线 is hidden until the room\'s routes have loaded, and '
      'choosing the current route changes nothing', (tester) async {
    final _ActionScene scene = _liveScene();
    final FakeLiveRoomController live = _liveOf(scene)..streams = null;
    final TvHudActionSource source = await scene.pump(tester);
    expect(_ids(source, TvHudActionId.liveRoute), isEmpty);

    live.streams = _liveStreams();
    _one(source, TvHudActionId.liveRoute).onPressed();
    await tester.pumpAndSettle();
    expect(_focusOn(TvPlayerHud.optionItemKey(1)), isTrue);
    await _press(tester, dpadSelect);
    expect(_optionList, findsNothing);
    expect(live.initLiveUrlCalls, isEmpty);
    expect(GStorage.setting.get(SettingBoxKey.liveStream), isNull);
  });

  testWidgets('on ExoPlayer, 切换路线 has no FLV HEVC rows, marks the HLS '
      'fMP4 HEVC host that plays, and each row plays its own host (N2, '
      'M19.13)', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _liveScene();
    final FakeLiveRoomController live = _liveOf(scene)
      ..streams = [
        ..._liveStreams(),
        live_stream.Stream(
          protocolName: 'http_hls',
          format: [
            live_format.Format(
              formatName: 'fmp4',
              codec: [
                CodecItem(
                  codecName: 'hevc',
                  currentQn: LiveQuality.origin,
                  acceptQn: const [LiveQuality.origin],
                  baseUrl: '/live',
                  urlInfo: [
                    UrlInfo(host: 'https://cn-e.bilivideo.com', extra: ''),
                    UrlInfo(host: 'https://cn-f.bilivideo.com', extra: ''),
                  ],
                ),
              ],
            ),
          ],
        ),
      ]
      // What initLiveUrl's TV hook leaves after a saved FLV HEVC choice
      // and the room's second HEVC host.
      ..streamIndex = 2
      ..formatIndex = 0
      ..codecIndex = 0
      ..liveUrlIndex = 1;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await TvExoPlayer.create(isLive: () => true);
    scene.pl.exoPlayer = exo;
    // The live `画质` button shows only the selected quality name, with no
    // decoded `· <res/fps>` suffix even once a frame is out (2026-12-27).
    exo.facts
      ..setVideo({'width': 1920, 'height': 1080, 'frameRate': 60})
      ..setFirstFrame(420)
      ..setMeasuredFps(59.6);
    await tester.pumpAndSettle();
    await _press(tester, dpadUp);

    _one(source, TvHudActionId.liveRoute).onPressed();
    await tester.pumpAndSettle();
    final List<String> rows = [
      for (int i = 0; i < 8; i++)
        if (tester.any(_optionRow(i)))
          tester
              .widgetList<Text>(
                find.descendant(of: _optionRow(i), matching: find.byType(Text)),
              )
              .first
              .data!,
    ];
    expect(rows, [
      'FLV（http_stream · flv）',
      'AVC · 原画 · cn-a.bilivideo.com',
      'AVC · 原画 · cn-b.bilivideo.com',
      'HLS fMP4（http_hls · fmp4）',
      'AVC · 蓝光 · cn-d.bilivideo.com',
      'HLS fMP4（http_hls · fmp4）',
      'HEVC · 原画 · cn-e.bilivideo.com',
      'HEVC · 原画 · cn-f.bilivideo.com',
    ]);
    expect(find.textContaining('cn-c'), findsNothing);
    // The host that plays is the one marked.
    expect(_focusOn(TvPlayerHud.optionItemKey(7)), isTrue);
    await _press(tester, dpadUp);
    expect(_focusOn(TvPlayerHud.optionItemKey(6)), isTrue);
    await _press(tester, dpadSelect);
    expect(live.initLiveUrlCalls, [(2, 0, 0, 0)]);
    await exo.dispose();
  });

  testWidgets('发弹幕 hides the HUD and opens upstream\'s send sheet', (
    tester,
  ) async {
    int sent = 0;
    final _ActionScene scene = _liveScene()..onSendDanmaku = () => sent++;
    final TvHudActionSource source = await scene.pump(tester);
    await _press(tester, dpadUp);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
    _one(source, TvHudActionId.sendDanmaku).onPressed();
    await tester.pumpAndSettle();
    expect(sent, 1);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    scene.pl.isPipMode = true;
    expect(_ids(source, TvHudActionId.sendDanmaku), isEmpty);
  });

  testWidgets('屏蔽词 opens upstream\'s block page when signed in, and only '
      'says so when signed out', (tester) async {
    final _ActionScene scene = _liveScene();
    final TvHudActionSource source = await scene.pump(tester);
    _one(source, TvHudActionId.liveDmBlock).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.liveDmBlockCount, 1);

    _liveOf(scene).isMainLogin = false;
    _one(source, TvHudActionId.liveDmBlock).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.liveDmBlockCount, 1);
    expect(find.text('账号未登录'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('醒目留言 switches the split view\'s chat area to the SuperChat '
      'list and back; hidden in fullscreen and with SuperChat off', (
    tester,
  ) async {
    final _ActionScene scene = _liveScene(fullScreen: false);
    final FakeLiveRoomController live = _liveOf(scene);
    live.superChatMsg.addAll([SuperChatItem.random, SuperChatItem.random]);
    scene.child = PageView(
      controller: live.pageController,
      children: const [Text('聊天页'), Text('醒目留言页')],
    );
    final TvHudActionSource source = await scene.pump(tester);

    TvHudAction sc = _one(source, TvHudActionId.superChat);
    expect((sc.label, sc.active), ('醒目留言 (2)', false));
    sc.onPressed();
    await tester.pumpAndSettle();
    expect(live.pageIndex.value, 1);
    expect(live.pageController!.page, 1.0);

    sc = _one(source, TvHudActionId.superChat);
    expect((sc.label, sc.active), ('返回聊天', true));
    sc.onPressed();
    await tester.pumpAndSettle();
    expect(live.pageIndex.value, 0);
    expect(live.pageController!.page, 0.0);

    scene.pl.isFullScreen.value = true;
    expect(_ids(source, TvHudActionId.superChat), isEmpty);
    scene.pl.isFullScreen.value = false;
    live.showSuperChat = false;
    expect(_ids(source, TvHudActionId.superChat), isEmpty);
  });

  testWidgets('the title line shows the streamer, the viewers and the '
      '高能观众 count once they load', (tester) async {
    final _ActionScene scene = _liveScene();
    final FakeLiveRoomController live = _liveOf(scene);
    await scene.pump(tester);
    await _press(tester, dpadUp);
    expect(tester.widget<Text>(find.byKey(TvPlayerHud.titleKey)).data, '直播间标题');
    expect(find.byKey(TvPlayerHud.viewersKey), findsNothing);

    live.roomInfoH5.value = RoomInfoH5Data(
      anchorInfo: AnchorInfo(baseInfo: BaseInfo(uname: '主播')),
    );
    live.watchedShow.value = '1.2万人看过';
    live.onlineCount.value = '345';
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(TvPlayerHud.viewersKey)).data,
      '主播 · 1.2万人看过 · 高能观众(345)',
    );
    await tester.pump(const Duration(seconds: 6));
  });

  test('a live room\'s saved lists are its own: other kinds\' ids are '
      'skipped, and saving leaves the video lists and 按钮在进度条上方 alone', () {
    expect(TvHudGroups.liveDefaults.topRight, [
      TvHudActionId.danmakuToggle,
      TvHudActionId.danmakuSettings,
    ]);
    expect(TvHudGroups.liveDefaults.bottom, [
      TvHudActionId.reload,
      TvHudActionId.quality,
      TvHudActionId.liveRoute,
      TvHudActionId.videoFit,
    ]);
    expect(TvHudGroups.fromSaved(live: true), TvHudGroups.liveDefaults);

    final TvHudGroups live = TvHudGroups.fromSaved(
      topRight: const ['speed', 'sendDanmaku'],
      bottom: const ['episodes', 'liveRoute', 'superChat'],
      buttonsAboveBar: true,
      live: true,
    );
    expect(live.topRight, [TvHudActionId.sendDanmaku]);
    expect(live.bottom, [TvHudActionId.liveRoute, TvHudActionId.superChat]);
    expect(live.buttonsAboveBar, isFalse);
    expect(live.unpinned, isNot(contains(TvHudActionId.speed)));
    expect(live.unpinned, contains(TvHudActionId.liveDmBlock));

    final TvHudGroups video = TvHudGroups.fromSaved(
      topRight: const ['sendDanmaku', 'speed'],
      bottom: const ['liveRoute'],
    );
    expect(video.topRight, [TvHudActionId.speed]);
    expect(video.bottom, isEmpty);
    expect(video.unpinned, isNot(contains(TvHudActionId.liveRoute)));
  });

  testWidgets('the live HUD draws the live defaults and starts on 刷新; '
      'the video groups stay as saved', (tester) async {
    _saveGroups(
      TvHudGroups.defaults.copyWith(
        topRight: const [TvHudActionId.speed],
        buttonsAboveBar: true,
      ),
    );
    final _ActionScene scene = _liveScene()..onRefresh = () {};
    await scene.pump(tester);
    await _press(tester, dpadUp);

    List<String> idsIn(Key group) => [
      for (final TvHudActionId id in TvHudActionId.values)
        if (find
            .descendant(
              of: find.byKey(group),
              matching: find.byKey(TvHudAction.keyOf(id.name)),
            )
            .evaluate()
            .isNotEmpty)
          id.name,
    ];
    expect(idsIn(TvPlayerHud.topRightGroupKey), [
      'danmakuToggle',
      'danmakuSettings',
    ]);
    // Left to right, in the saved order.
    final List<String> bottom = idsIn(TvPlayerHud.bottomGroupKey)
      ..sort(
        (a, b) => tester
            .getRect(find.byKey(TvHudAction.keyOf(a)))
            .left
            .compareTo(tester.getRect(find.byKey(TvHudAction.keyOf(b))).left),
      );
    expect(bottom, ['reload', 'quality', 'liveRoute', 'videoFit']);
    expect(_focusOn(TvHudAction.keyOf('reload')), isTrue);
    expect(_textIn(TvHudAction.keyOf('reload'), '刷新'), findsOneWidget);
    expect(_savedIds(TvHudGroups.topRightKey), ['speed']);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('the editor in a live room edits the live lists: no '
      '按钮在进度条上方, only live entries in 未固定, 刷新 by name, and '
      '恢复默认 resets the live lists', (tester) async {
    final _ActionScene scene = _liveScene()..onRefresh = () {};
    final TvHudActionSource source = await scene.pump(tester);
    await _press(tester, dpadUp);
    _one(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();

    expect(find.byKey(TvPlayerHud.editorButtonsAboveBarKey), findsNothing);
    expect(
      _textIn(TvPlayerHud.editorItemKey(TvHudActionId.reload), '刷新'),
      findsOneWidget,
    );
    expect(
      find.byKey(TvPlayerHud.editorItemKey(TvHudActionId.sendDanmaku)),
      findsOneWidget,
    );
    expect(
      find.byKey(TvPlayerHud.editorItemKey(TvHudActionId.speed)),
      findsNothing,
    );

    // Carry 发弹幕 from 未固定 up into 底部.
    await _focusKey(
      tester,
      TvPlayerHud.editorItemKey(TvHudActionId.sendDanmaku),
    );
    await _press(tester, dpadSelect);
    await _press(tester, dpadUp);
    await _press(tester, dpadSelect);
    expect(_savedIds(TvHudGroups.liveBottomKey), [
      'reload',
      'quality',
      'liveRoute',
      'videoFit',
      'sendDanmaku',
    ]);
    expect(_savedIds(TvHudGroups.bottomKey), ['(nothing)']);
    expect(GStorage.setting.get(TvHudGroups.buttonsAboveBarKey), isNull);

    await _focusKey(tester, TvPlayerHud.editorResetKey);
    await _press(tester, dpadSelect);
    expect(find.text('直播间的右上角、底部和显示按钮文字都会恢复默认。'), findsOneWidget);
    await _focusKey(tester, TvPlayerHud.editorResetConfirmKey);
    await _press(tester, dpadSelect);
    expect(
      TvHudGroups.read(GStorage.setting, live: true),
      TvHudGroups.liveDefaults,
    );
    await _focusKey(tester, TvPlayerHud.editorDoneKey);
    await _press(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.editorKey), findsNothing);
    await tester.pump(const Duration(seconds: 6));
  });
}

void _superChatTests() {
  testWidgets('Back with the HUD hidden in fullscreen closes a SuperChat '
      'card and stays in fullscreen; with no card it is left alone', (
    tester,
  ) async {
    final _ActionScene scene = _liveScene();
    final FakeLiveRoomController live = _liveOf(scene);
    await scene.pump(tester);
    live.fsSC.value = SuperChatItem.random;

    expect(
      await tester.sendKeyEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(live.fsSC.value, isNull);
    expect(scene.pl.isFullScreen.value, isTrue);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);

    // No card: Back goes on to upstream as before (it leaves fullscreen).
    expect(
      await tester.sendKeyEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isFalse,
    );

    // Escape, as on a keyboard, does the same; without a card it leaves
    // fullscreen, as before.
    live.fsSC.value = SuperChatItem.random;
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.escape), isTrue);
    expect(live.fsSC.value, isNull);
    expect(scene.pl.isFullScreen.value, isTrue);
  });

  testWidgets('a held Back that closed a card swallows its repeats and its '
      'release', (tester) async {
    final _ActionScene scene = _liveScene();
    final FakeLiveRoomController live = _liveOf(scene);
    await scene.pump(tester);
    live.fsSC.value = SuperChatItem.random;

    expect(
      await tester.sendKeyDownEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isTrue,
    );
    expect(
      await tester.sendKeyRepeatEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isTrue,
    );
    expect(
      await tester.sendKeyUpEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isTrue,
    );
    expect(live.fsSC.value, isNull);
    // The next press is a plain Back again.
    expect(
      await tester.sendKeyDownEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isFalse,
    );
    expect(
      await tester.sendKeyUpEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isFalse,
    );
  });

  testWidgets('Back leaves a card alone with the HUD shown, in split view and '
      'in videos', (tester) async {
    final _ActionScene scene = _liveScene();
    final FakeLiveRoomController live = _liveOf(scene);
    await scene.pump(tester);
    live.fsSC.value = SuperChatItem.random;

    // The HUD shown: Back hides the HUD first, and the card stays.
    await _press(tester, dpadUp);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
    expect(
      await tester.sendKeyEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    expect(live.fsSC.value, isNotNull);

    // Split view (upstream clears the card there anyway).
    scene.pl.isFullScreen.value = false;
    await tester.pumpAndSettle();
    expect(
      await tester.sendKeyEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isFalse,
    );
    expect(live.fsSC.value, isNotNull);

    // A video has no SuperChat.
    scene.pl
      ..isFullScreen.value = true
      ..isLive = false;
    await tester.pumpAndSettle();
    expect(
      await tester.sendKeyEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isFalse,
    );
    expect(live.fsSC.value, isNotNull);
  });

  testWidgets('the split view\'s Quick Strip gets a 醒目留言 button that '
      'switches the chat area to the SuperChat list and back', (tester) async {
    final _ActionScene scene = _liveScene(fullScreen: false);
    final FakeLiveRoomController live = _liveOf(scene);
    live.superChatMsg.add(SuperChatItem.random);
    scene.child = PageView(
      controller: live.pageController,
      children: const [Text('聊天页'), Text('醒目留言页')],
    );
    await scene.pump(tester);

    final Finder button = find.byKey(TvPlayerHud.quickSuperChatKey);
    expect(button, findsOneWidget);
    expect(_focusOn(TvPlayerHud.quickFullscreenKey), isTrue);
    await _press(tester, dpadRight);
    await _press(tester, dpadRight);
    expect(_focusOn(TvPlayerHud.quickSuperChatKey), isTrue);
    expect(_textIn(TvPlayerHud.quickSuperChatKey, '醒目留言 (1)'), findsOneWidget);

    await _press(tester, dpadSelect);
    expect(live.pageIndex.value, 1);
    expect(live.pageController!.page, 1.0);
    expect(_focusOn(TvPlayerHud.quickSuperChatKey), isTrue);
    expect(_textIn(TvPlayerHud.quickSuperChatKey, '返回聊天'), findsOneWidget);

    await _press(tester, dpadSelect);
    expect(live.pageIndex.value, 0);
    expect(live.pageController!.page, 0.0);
  });

  testWidgets('no 醒目留言 button with SuperChat off or in a video', (
    tester,
  ) async {
    final _ActionScene scene = _liveScene(fullScreen: false);
    final FakeLiveRoomController live = _liveOf(scene)..showSuperChat = false;
    scene.child = PageView(
      controller: live.pageController,
      children: const [Text('聊天页'), Text('醒目留言页')],
    );
    await scene.pump(tester);
    expect(find.byKey(TvPlayerHud.quickFullscreenKey), findsOneWidget);
    expect(find.byKey(TvPlayerHud.quickSuperChatKey), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    final _ActionScene video = _ActionScene();
    video.pl.isFullScreen.value = false;
    await video.pump(tester);
    expect(find.byKey(TvPlayerHud.quickFullscreenKey), findsOneWidget);
    expect(find.byKey(TvPlayerHud.quickSuperChatKey), findsNothing);
  });
}

/// The test key maps have no physical key for Back; the HUD only reads the
/// logical one.
const PhysicalKeyboardKey _backPhysical = PhysicalKeyboardKey.escape;

/// Upstream's pop entry on the video and live pages, as a [PopScope] under
/// the HUD: it can pop in split view, and on a refused pop it leaves
/// fullscreen, or in split view leaves the page
/// (`PlPlayerController.onPopInvokedWithResult`).
class _UpstreamPopEntry {
  _UpstreamPopEntry(this.pl);

  final FakePlPlayerController pl;
  final List<String> calls = [];

  Widget build() => Obx(
    () => PopScope(
      canPop: !pl.isFullScreen.value,
      onPopInvokedWithResult: (bool didPop, _) {
        if (didPop) return;
        if (pl.isFullScreen.value) {
          calls.add('leave fullscreen');
        } else {
          calls.add('leave page');
        }
      },
      child: Container(color: Colors.black),
    ),
  );
}

Future<bool> _sendBack(WidgetTester tester) => tester.sendKeyEvent(
  LogicalKeyboardKey.goBack,
  physicalKey: _backPhysical,
);

void _hudBackTests() {
  testWidgets('a refused pop with the HUD shown also reaches upstream\'s '
      'pop entry, which would leave the page in split view', (tester) async {
    final _ActionScene scene = _liveScene(fullScreen: false);
    final _UpstreamPopEntry upstream = _UpstreamPopEntry(scene.pl);
    scene.child = upstream.build();
    await scene.pump(tester);
    await _press(tester, menuKey);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);

    // What Android does with a Back key that nothing in the app handled.
    await _press(tester, dpadBack);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    expect(upstream.calls, ['leave page']);
  });

  for (final bool live in [true, false]) {
    final String where = live ? 'a live room' : 'a video';
    testWidgets('in $where, the Back key with the HUD shown only hides it: in '
        'split view and in fullscreen, upstream\'s pop entry isn\'t reached', (
      tester,
    ) async {
      final _ActionScene scene = live
          ? (_liveScene(fullScreen: false)..onRefresh = () {})
          : (_ActionScene()..pl.isFullScreen.value = false);
      final _UpstreamPopEntry upstream = _UpstreamPopEntry(scene.pl);
      scene.child = upstream.build();
      await scene.pump(tester);

      // Split view.
      await _press(tester, menuKey);
      expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
      expect(await _sendBack(tester), isTrue);
      await tester.pumpAndSettle();
      expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
      expect(find.byType(TvPlayerHud), findsOneWidget);
      expect(_focusOn(TvPlayerHud.quickFullscreenKey), isTrue);

      // With the HUD hidden in split view, Back goes on as before.
      expect(await _sendBack(tester), isFalse);

      // Fullscreen.
      scene.pl.isFullScreen.value = true;
      await tester.pumpAndSettle();
      await _press(tester, dpadUp);
      expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
      expect(await _sendBack(tester), isTrue);
      await tester.pumpAndSettle();
      expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
      expect(scene.pl.isFullScreen.value, isTrue);

      // With the HUD hidden in fullscreen, Back goes on as before.
      expect(await _sendBack(tester), isFalse);
      expect(upstream.calls, isEmpty);
    });
  }

  testWidgets('a held Back that hid the HUD swallows its repeats and its '
      'release, and doesn\'t close a SuperChat card under it', (tester) async {
    final _ActionScene scene = _liveScene()..onRefresh = () {};
    final FakeLiveRoomController live = _liveOf(scene);
    await scene.pump(tester);
    live.fsSC.value = SuperChatItem.random;
    await _press(tester, dpadUp);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);

    expect(
      await tester.sendKeyDownEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isTrue,
    );
    expect(
      await tester.sendKeyRepeatEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isTrue,
    );
    expect(
      await tester.sendKeyUpEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    expect(live.fsSC.value, isNotNull);

    // The next Back, with the HUD hidden, closes the card.
    expect(await _sendBack(tester), isTrue);
    expect(live.fsSC.value, isNull);
  });

  testWidgets('Back in a dialog over the HUD still closes only the dialog', (
    tester,
  ) async {
    final _ActionScene scene = _liveScene()..onRefresh = () {};
    await scene.pump(tester);
    await _press(tester, dpadUp);
    await _focusKey(tester, TvPlayerHud.menuButtonKey);
    await _press(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.menuPanelKey), findsOneWidget);

    // The dialog's own route takes the key; the HUD stays shown.
    expect(await _sendBack(tester), isFalse);
    await _press(tester, dpadBack);
    expect(find.byKey(TvPlayerHud.menuPanelKey), findsNothing);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });
}

// ---------------------------------------------------------------------------
// The HUD on ExoPlayer (M17.10): mpv's entries hide, 画面比例 offers only
// the fits a SurfaceView shows, 画质 and 解码格式 say why a stream can't
// play, 音量均衡 applies at once, 播放信息 shows Media3's facts, 切换路线
// leads with the codec under readable headings, and Down on the failure
// screen plays the next quality down.

const MethodChannel _exoChannel = TvExoPlayer.channel;

/// A bridge that answers everything and records what it was sent.
List<MethodCall> _mockExoBridge() {
  final List<MethodCall> calls = [];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_exoChannel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'audioSupport' => [
            for (final c in call.arguments as List)
              c.toString().startsWith('ec-3') ? 'passthrough' : 'decode',
          ],
          _ => null,
        };
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_exoChannel, null),
  );
  return calls;
}

Future<TvExoPlayer> _exoOn(_ActionScene scene) async {
  final TvExoPlayer exo = await TvExoPlayer.create(isLive: () => false);
  scene.pl.exoPlayer = exo;
  return exo;
}

Map<String, Object?> _exoVideo(int id, String codecs, int w, int h) => {
  'id': id,
  'base_url': 'https://cdn/$id-$codecs.m4s',
  'codecs': codecs,
  'width': w,
  'height': h,
  'frame_rate': '60',
};

/// 8K (HEVC past the decoder's size), 4K (HEVC past its level, AVC plays),
/// 1080P60 and 1080P (AVC), with the bridge's answers applied.
play_url.PlayUrlModel _exoData() {
  final play_url.PlayUrlModel data = play_url.PlayUrlModel.fromJson({
    'quality': 116,
    'accept_quality': [127, 120, 116, 80],
    'support_formats': [
      for (final (q, d, c) in [
        (127, '8K 超高清', ['hev1.2.4.L183.90']),
        (120, '4K 超高清', ['hev1.1.6.L156.90', 'avc1.640033']),
        (116, '1080P 60帧', ['avc1.640032']),
        (80, '1080P 高清', ['avc1.640032']),
      ])
        {
          'quality': q,
          'format': 'q$q',
          'new_description': d,
          'display_desc': d,
          'codecs': c,
        },
    ],
    'dash': {
      'duration': 300,
      'video': [
        _exoVideo(127, 'hev1.2.4.L183.90', 7680, 4320),
        _exoVideo(120, 'hev1.1.6.L156.90', 3840, 2160),
        _exoVideo(120, 'avc1.640033', 3840, 2160),
        _exoVideo(116, 'avc1.640032', 1920, 1080),
        _exoVideo(80, 'avc1.640032', 1920, 1080),
      ],
      'audio': [
        {'id': 30280, 'codecs': 'mp4a.40.2'},
        {'id': 30250, 'codecs': 'ec-3'},
      ],
    },
  });
  TvExoQualities.apply(
    data,
    const [
      {
        'support': 'no',
        'reason': {
          'kind': 'size',
          'decoder': 'c2.mtk.hevc.decoder',
          'maxWidth': 4096,
          'maxHeight': 2304,
          'tryable': true,
        },
      },
      {
        'support': 'no',
        'reason': {
          'kind': 'level',
          'decoder': 'c2.mtk.hevc.decoder',
          'level': 0x40000,
          'maxLevel': 0x10000,
          'tryable': true,
        },
      },
      {'support': 'yes', 'decoder': 'c2.mtk.avc.decoder'},
      {'support': 'yes', 'decoder': 'c2.mtk.avc.decoder'},
      {'support': 'yes', 'decoder': 'c2.mtk.avc.decoder'},
    ],
    const {1, 2, 3, 4},
  );
  return data;
}

/// Upstream's bottom sheet as `HeaderMixin.showBottomSheet` opens it: a
/// route on `Get.key` that builds [builder].
TvExoSheet _touchSheet() => (builder) {
  Get.key.currentState!.push(
    PageRouteBuilder<void>(
      opaque: false,
      pageBuilder: (_, _, _) => Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(height: 600, child: StatefulBuilder(builder: builder)),
      ),
    ),
  );
  return null;
};

/// Whether a touch row's title [text] is greyed.
bool _touchGrey(WidgetTester tester, String text) {
  final Text t = tester.widget<Text>(find.text(text));
  final BuildContext context = tester.element(find.text(text));
  return t.style?.color == ColorScheme.of(context).outline;
}

/// Whether the option list's row at [index] is built and wholly inside the
/// list's viewport.
bool _rowInView(WidgetTester tester, int index) {
  if (_optionRow(index).evaluate().isEmpty) return false;
  final Rect list = tester.getRect(
    find.descendant(of: _optionList, matching: find.byType(ListView)),
  );
  final Rect row = tester.getRect(_optionRow(index));
  return row.top >= list.top - 0.5 && row.bottom <= list.bottom + 0.5;
}

/// The texts in the option list's row at [index], title first.
List<String> _rowTexts(WidgetTester tester, int index) => [
  for (final Text t in tester.widgetList<Text>(
    find.descendant(of: _optionRow(index), matching: find.byType(Text)),
  ))
    t.data!,
];

void _exoTests() {
  testWidgets('mpv\'s entries hide on ExoPlayer, and 画面比例 offers only the '
      'fits a SurfaceView shows', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    scene.pl.isAnim = true;
    expect(_ids(source, TvHudActionId.superResolution), isNotEmpty);
    expect(_ids(source, TvHudActionId.playerVolume), isNotEmpty);
    expect(_ids(source, TvHudActionId.audioNormalization), isEmpty);

    final TvExoPlayer exo = await _exoOn(scene);
    expect(_ids(source, TvHudActionId.superResolution), isEmpty);
    expect(_ids(source, TvHudActionId.playerVolume), isEmpty);
    expect(_ids(source, TvHudActionId.audioNormalization), isNotEmpty);

    // 裁剪 isn't shown on the video plane: it's drawn, and named, as 自动.
    scene.pl.videoFit.value = VideoFitType.cover;
    final TvHudAction fit = _one(source, TvHudActionId.videoFit);
    expect(fit.label, '画面: ${VideoFitType.contain.desc}');
    fit.onPressed();
    await tester.pumpAndSettle();
    for (final (int i, VideoFitType f) in TvExoView.supportedFits.indexed) {
      _expectOption(i, f.desc);
    }
    expect(_optionRow(TvExoView.supportedFits.length), findsNothing);
    Navigator.of(tester.element(_optionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('画质 on ExoPlayer greys a quality with its reason and a detail '
      'line, says which codecs play, and Select on a greyed row only '
      'asks first', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    scene.vdc
      ..data = _exoData()
      ..currentVideoQa.value = VideoQuality.high108060;
    // A pick isn't saved as the default (that's upstream's, unchanged).
    scene.pl.tempPlayerConf = true;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);

    // The `画质` button shows only the selected quality name, with no decoded
    // `· <res/fps>` suffix even once a frame is out (2026-12-27).
    expect(_one(source, TvHudActionId.quality).label, '画质: 1080P60');
    exo.facts
      ..setVideo({'width': 1920, 'height': 1080, 'frameRate': 59.94})
      ..setFirstFrame(900);
    expect(_one(source, TvHudActionId.quality).label, '画质: 1080P60');
    exo.facts.setMeasuredFps(30);
    expect(_one(source, TvHudActionId.quality).label, '画质: 1080P60');

    await _press(tester, dpadUp);
    _one(source, TvHudActionId.quality).onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, isEmpty, reason: 'not upstream\'s panel');
    expect(_rowTexts(tester, 0), [
      '8K 超高清（解码器最高 4096×2304）',
      '7680×4320@60 · HEVC Main 10 6.1 · c2.mtk.hevc 最高 4096×2304',
    ]);
    expect(_rowTexts(tester, 1), [
      '4K 超高清（仅 AVC）',
      '3840×2160@60 · HEVC Main 5.2 · c2.mtk.hevc 最高 5.1',
    ]);
    expect(_rowTexts(tester, 2), ['1080P 60帧']);
    expect(_focusOn(TvPlayerHud.optionItemKey(2)), isTrue);

    // Select on the greyed 8K row asks before 仍要尝试, 取消 first.
    await _press(tester, dpadUp);
    await _press(tester, dpadUp);
    expect(_focusOn(TvPlayerHud.optionItemKey(0)), isTrue);
    await _press(tester, dpadSelect);
    expect(find.text('仍要尝试？解码器最高 4096×2304'), findsOneWidget);
    expect(_focusOn(TvPlayerHud.optionItemKey(0)), isTrue);
    await _press(tester, dpadSelect);
    expect(_optionList, findsNothing);
    expect(scene.vdc.updatePlayerCount, 0);
    expect(TvExoPlayer.tryAnywayNext, isFalse);

    await _press(tester, dpadUp);
    _one(source, TvHudActionId.quality).onPressed();
    await tester.pumpAndSettle();
    // 4K plays as AVC: Select picks it.
    await _press(tester, dpadUp);
    await _press(tester, dpadSelect);
    expect(_optionList, findsNothing);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.super4K);
    expect(scene.vdc.updatePlayerCount, 1);
    // Two toasts, one after the other.
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 3));
    }
    await exo.dispose();
  });

  testWidgets('仍要尝试 puts the stream back and asks the player for one '
      'try past its decoder', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    scene.vdc
      ..data = _exoData()
      ..currentVideoQa.value = VideoQuality.high108060;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);
    await _press(tester, dpadUp);
    _one(source, TvHudActionId.quality).onPressed();
    await tester.pumpAndSettle();
    await _press(tester, dpadUp);
    await _press(tester, dpadUp);
    await _press(tester, dpadSelect);
    await _press(tester, dpadDown);
    _expectOption(1, '仍要尝试一次');
    await _press(tester, dpadSelect);
    expect(_optionList, findsNothing);
    expect(TvExoPlayer.tryAnywayNext, isTrue);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.super8k);
    expect(scene.vdc.currentDecodeFormats, VideoDecodeFormatType.HEVC);
    expect(scene.vdc.updatePlayerCount, 1);
    expect(
      scene.vdc.data.dash!.video!.map((v) => v.id),
      contains(VideoQuality.super8k.code),
    );
    TvExoPlayer.tryAnywayNext = false;
    for (int i = 0; i < 2; i++) {
      await tester.pump(const Duration(seconds: 3));
    }

    // The try failed and 降低画质 went back to 1080P60. The stream is back
    // in the list, but its row stays greyed: Select asks again instead of
    // picking it and saving it as the default (M17.11 review).
    scene.vdc.currentVideoQa.value = VideoQuality.high108060;
    await _press(tester, dpadUp);
    _one(source, TvHudActionId.quality).onPressed();
    await tester.pumpAndSettle();
    expect(_rowTexts(tester, 0).first, '8K 超高清（解码器最高 4096×2304）');
    await _press(tester, dpadUp);
    await _press(tester, dpadUp);
    expect(_focusOn(TvPlayerHud.optionItemKey(0)), isTrue);
    await _press(tester, dpadSelect);
    expect(find.text('仍要尝试？解码器最高 4096×2304'), findsOneWidget);
    await _press(tester, dpadSelect);
    expect(_optionList, findsNothing);
    expect(scene.vdc.updatePlayerCount, 1);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.high108060);
    expect(TvExoPlayer.tryAnywayNext, isFalse);
    await exo.dispose();
  });

  testWidgets('仍要尝试 offers a quality\'s second codec when its first has '
      'no decoder (M19.16, lead 7)', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    final play_url.PlayUrlModel data = play_url.PlayUrlModel.fromJson({
      'quality': 80,
      'accept_quality': [120, 80],
      'support_formats': [
        for (final (q, d, c) in [
          (120, '4K 超高清', ['av01.0.13M.08', 'hev1.1.6.L156.90']),
          (80, '1080P 高清', ['avc1.640032']),
        ])
          {
            'quality': q,
            'format': 'q$q',
            'new_description': d,
            'display_desc': d,
            'codecs': c,
          },
      ],
      'dash': {
        'duration': 300,
        'video': [
          _exoVideo(120, 'av01.0.13M.08', 3840, 2160),
          _exoVideo(120, 'hev1.1.6.L156.90', 3840, 2160),
          _exoVideo(80, 'avc1.640032', 1920, 1080),
        ],
        'audio': [
          {'id': 30280, 'codecs': 'mp4a.40.2'},
        ],
      },
    });
    TvExoQualities.apply(
      data,
      const [
        {
          'support': 'no',
          'reason': {'kind': 'noDecoder'},
        },
        {
          'support': 'no',
          'reason': {
            'kind': 'level',
            'decoder': 'c2.mtk.hevc.decoder',
            'level': 0x40000,
            'maxLevel': 0x10000,
            'tryable': true,
          },
        },
        {'support': 'yes', 'decoder': 'c2.mtk.avc.decoder'},
      ],
      const {1, 2, 3, 4},
    );
    scene.vdc
      ..data = data
      ..preferCodecs = const [
        VideoDecodeFormatType.AV1,
        VideoDecodeFormatType.HEVC,
        VideoDecodeFormatType.AVC,
      ]
      ..currentVideoQa.value = VideoQuality.high1080;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);
    await _press(tester, dpadUp);
    _one(source, TvHudActionId.quality).onPressed();
    await tester.pumpAndSettle();
    await _press(tester, dpadUp);
    expect(_focusOn(TvPlayerHud.optionItemKey(0)), isTrue);
    await _press(tester, dpadSelect);
    // HEVC's level, not AV1's missing decoder, which no try would play.
    expect(find.text('仍要尝试？HEVC 5.2 超出解码器 5.1'), findsOneWidget);
    await _press(tester, dpadDown);
    await _press(tester, dpadSelect);
    expect(scene.vdc.currentDecodeFormats, VideoDecodeFormatType.HEVC);
    expect(TvExoPlayer.tryAnywayNext, isTrue);
    TvExoPlayer.tryAnywayNext = false;
    for (int i = 0; i < 2; i++) {
      await tester.pump(const Duration(seconds: 3));
    }
    await exo.dispose();
  });

  testWidgets('解码格式 before the first play link is in names no codec, and '
      'says the video is loading', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    // The play link's response is in, but upstream hasn't set `firstVideo`
    // yet (it waits for the quality list's lookups first).
    scene.vdc
      ..data = _exoData()
      ..currentVideoQa.value = VideoQuality.high108060;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);
    final TvHudAction decode = _one(source, TvHudActionId.decodeFormat);
    expect(decode.label, '解码格式');
    decode.onPressed();
    await tester.pumpAndSettle();
    expect(_optionList, findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await exo.dispose();
  });

  testWidgets('解码格式 on ExoPlayer names the codec playing and greys one '
      'past its decoder with why', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    final play_url.PlayUrlModel data = _exoData();
    scene.vdc
      ..data = data
      ..currentVideoQa.value = VideoQuality.super4K
      ..firstVideo = data.dash!.video!.firstWhere((v) => v.id == 120);
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);
    final TvHudAction decode = _one(source, TvHudActionId.decodeFormat);
    expect(decode.label, '解码格式: AVC');
    await _press(tester, dpadUp);
    decode.onPressed();
    await tester.pumpAndSettle();
    expect(_rowTexts(tester, 0), [
      'HEVC Main 5.2',
      '3840×2160@60 · HEVC Main 5.2 · c2.mtk.hevc 最高 5.1',
    ]);
    expect(_rowTexts(tester, 1), [
      'AVC High 5.1',
      '3840×2160@60 · c2.mtk.avc',
    ]);
    expect(_focusOn(TvPlayerHud.optionItemKey(1)), isTrue);
    Navigator.of(tester.element(_optionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('音质 on ExoPlayer says which track passes through and which is '
      'decoded and balanced', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    scene.vdc
      ..data = _exoData()
      ..currentAudioQa = AudioQuality.k192;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);
    _one(source, TvHudActionId.audioQuality).onPressed();
    await tester.pumpAndSettle();
    expect(_rowTexts(tester, 0)[1], 'mp4a.40.2 · 电视解码，做音量均衡');
    expect(_rowTexts(tester, 1)[1], 'ec-3 · 直通电视音频输出，不解码，不做音量均衡');
    Navigator.of(tester.element(_optionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('音质 on ExoPlayer asks audioSupport afresh on each open (R33c)', (
    tester,
  ) async {
    TvExoPlayer.clearAudioSupportForTesting();
    addTearDown(TvExoPlayer.clearAudioSupportForTesting);
    var eac3 = 'passthrough';
    var audioQueries = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_exoChannel, (call) async {
          if (call.method == 'audioSupport') {
            audioQueries++;
            return [
              for (final c in call.arguments as List)
                c.toString().startsWith('ec-3') ? eac3 : 'decode',
            ];
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_exoChannel, null),
    );
    final _ActionScene scene = _ActionScene();
    scene.vdc
      ..data = _exoData()
      ..currentAudioQa = AudioQuality.k192;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);
    _one(source, TvHudActionId.audioQuality).onPressed();
    await tester.pumpAndSettle();
    expect(audioQueries, 1);
    expect(_rowTexts(tester, 1)[1], 'ec-3 · 直通电视音频输出，不解码，不做音量均衡');
    Navigator.of(tester.element(_optionList)).pop();
    await tester.pumpAndSettle();

    // Output switches from passthrough to decode mid-video.
    eac3 = 'decode';
    _one(source, TvHudActionId.audioQuality).onPressed();
    await tester.pumpAndSettle();
    expect(audioQueries, 2);
    expect(_rowTexts(tester, 1)[1], 'ec-3 · 电视解码，做音量均衡');
    Navigator.of(tester.element(_optionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('音量均衡 in the HUD stores the choice and applies it at once; '
      'greyed on a passthrough track', (tester) async {
    final List<MethodCall> calls = _mockExoBridge();
    await GStorage.setting.put(SettingBoxKey.audioNormalization, '0');
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);
    await exo.open(
      const Media(
        'https://cdn/v.m4s',
        extras: {
          'lavfi-complex':
              '[aid1] loudnorm=I=-16:LRA=11:TP=-1.5:measured_I=-19.4:'
              'measured_LRA=5:measured_TP=-3:measured_thresh=-30:offset=0 [ao]',
        },
      ),
      play: false,
    );
    expect(_one(source, TvHudActionId.audioNormalization).label, '音量均衡: 关闭');
    calls.clear();
    _one(source, TvHudActionId.audioNormalization).onPressed();
    await tester.pumpAndSettle();
    _expectOption(1, '标准 (-14 LUFS)');
    await tester.tap(_optionRow(1));
    await tester.pumpAndSettle();
    expect(
      GStorage.setting.get(SettingBoxKey.audioNormalization),
      TvExoNormalization.standard,
    );
    final MethodCall sent = calls.singleWhere(
      (c) => c.method == 'setNormalization',
    );
    expect((sent.arguments as Map)['mode'], 'loudness');
    expect((sent.arguments as Map)['gainDb'], closeTo(5.4, 1e-9));
    expect(calls.where((c) => c.method == 'open'), isEmpty);

    exo.facts.setAudio({'mime': 'audio/eac3', 'codecs': 'ec-3'});
    final TvHudAction greyed = _one(source, TvHudActionId.audioNormalization);
    expect(greyed.dimmed, isTrue);
    expect(greyed.label, '音量均衡: 直通不调整');
    await GStorage.setting.put(SettingBoxKey.audioNormalization, '0');
    await tester.pump(const Duration(seconds: 3));
    await exo.dispose();
  });

  testWidgets('播放信息 on ExoPlayer lists Media3\'s facts instead of '
      'upstream\'s mpv panel', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);
    exo.facts
      ..setVideo({
        'mime': 'video/hevc',
        'codecs': 'hvc1.2.4.L153.90',
        'decoder': 'c2.mtk.hevc.decoder',
        'width': 3840,
        'height': 2160,
        'frameRate': 59.94,
        'hdr': 'hdr10',
      })
      ..setDropped(3);
    _one(source, TvHudActionId.playerInfo).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.playerInfoCount, 0);
    expect(_rowTexts(tester, 0), ['视频编码', 'HEVC Main 10 5.1']);
    expect(_rowTexts(tester, 3), ['HDR', 'HDR10 (PQ)']);
    expect(_rowTexts(tester, 4), ['视频解码', 'c2.mtk.hevc.decoder']);
    expect(_rowTexts(tester, 5), ['丢帧', '3']);
    Navigator.of(tester.element(_optionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('播放信息\'s 音量均衡 says when a video has no loudness data, on '
      'the TV and on a phone alike (M20.11)', (tester) async {
    _mockExoBridge();
    await GStorage.setting.put(
      SettingBoxKey.audioNormalization,
      TvExoNormalization.standard,
    );
    addTearDown(
      () => GStorage.setting.put(SettingBoxKey.audioNormalization, '0'),
    );
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);

    // The TV's row, one line and not cut off.
    Future<void> expectOnTv(String text) async {
      TvPlatform.setTvModeForTesting(true);
      _one(source, TvHudActionId.playerInfo).onPressed();
      await tester.pumpAndSettle();
      for (var i = 0; i < 8; i++) {
        await _press(tester, dpadDown);
      }
      await tester.pumpAndSettle();
      expect(_rowTexts(tester, 8), ['音量均衡', text]);
      expect(
        tester.renderObject<RenderParagraph>(find.text(text)).didExceedMaxLines,
        isFalse,
      );
      Navigator.of(tester.element(_optionList)).pop();
      await tester.pumpAndSettle();
    }

    Future<void> expectOnPhone(String text) async {
      TvPlatform.setTvModeForTesting(false);
      expect(
        TvExoTouch.playerInfo(tester.element(find.byType(TvPlayerHud)), exo),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, '音量均衡'),
          matching: find.text(text),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
    }

    await exo.open(const Media('https://cdn/v.m4s'), play: false);
    const String none = '标准 (-14 LUFS) · 本视频无响度数据，不调整';
    await expectOnTv(none);
    await expectOnPhone(none);

    await exo.open(
      const Media(
        'https://cdn/w.m4s',
        extras: {TvExoNormalization.loudnessKey: '-19.4'},
      ),
      play: false,
    );
    exo.facts.setAudio({'mime': 'audio/mp4a-latm'});
    const String applied = '标准 (-14 LUFS) · 调整 +5.4 dB';
    await expectOnTv(applied);
    await expectOnPhone(applied);
    await exo.dispose();
  });

  // ---- Upstream's touch panels on a phone (M20.6) ----

  testWidgets('touch 选择画质 under ExoPlayer greys a quality with its reason, '
      'and a tap on it asks before 仍要尝试 over the sheet (M20.6)', (
    tester,
  ) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    scene.vdc
      ..data = _exoData()
      ..currentVideoQa.value = VideoQuality.high108060;
    scene.pl.tempPlayerConf = true;
    await scene.pump(tester);
    TvPlatform.setTvModeForTesting(false);
    final TvExoSheet sheet = _touchSheet();
    // On mpv, upstream's own sheet opens.
    expect(TvExoTouch.videoQa(scene.vdc, sheet), isFalse);
    expect(TvExoTouch.decodeFormats(scene.vdc, sheet), isFalse);
    expect(find.text('选择画质'), findsNothing);
    // The fullscreen bar's 画质 stays upstream's popup on mpv (M20.8).
    expect(
      TvExoTouch.qualityButton(scene.vdc, VideoQuality.high108060),
      isNull,
    );

    final TvExoPlayer exo = await _exoOn(scene);
    // Under ExoPlayer it's a button that opens this sheet (M20.8).
    expect(
      TvExoTouch.qualityButton(scene.vdc, VideoQuality.high108060),
      isA<Tooltip>().having((t) => t.message, 'message', '画质'),
    );
    expect(TvExoTouch.videoQa(scene.vdc, sheet), isTrue);
    await tester.pumpAndSettle();
    const String eightK = '8K 超高清（解码器最高 4096×2304）';
    expect(find.text('选择画质'), findsOneWidget);
    expect(_touchGrey(tester, eightK), isTrue);
    expect(
      find.text('7680×4320@60 · HEVC Main 10 6.1 · c2.mtk.hevc 最高 4096×2304'),
      findsOneWidget,
    );
    expect(_touchGrey(tester, '4K 超高清（仅 AVC）'), isFalse);
    expect(_touchGrey(tester, '1080P 高清'), isFalse);
    // The playing one has upstream's tick instead of its format.
    expect(find.byIcon(Icons.done), findsOneWidget);
    expect(find.text('q116'), findsNothing);
    expect(find.text('q80'), findsOneWidget);

    // A tap on the greyed row asks; 取消 leaves the sheet open.
    await tester.tap(find.text(eightK));
    await tester.pumpAndSettle();
    expect(find.text('仍要尝试？解码器最高 4096×2304'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('仍要尝试？解码器最高 4096×2304'), findsNothing);
    expect(find.text('选择画质'), findsOneWidget);
    expect(scene.vdc.updatePlayerCount, 0);
    // 仍要尝试一次 closes both and tries once.
    await tester.tap(find.text(eightK));
    await tester.pumpAndSettle();
    await tester.tap(find.text('仍要尝试一次'));
    await tester.pumpAndSettle();
    expect(find.text('选择画质'), findsNothing);
    expect(TvExoPlayer.tryAnywayNext, isTrue);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.super8k);
    expect(scene.vdc.updatePlayerCount, 1);
    TvExoPlayer.tryAnywayNext = false;
    await tester.pump(const Duration(seconds: 3));

    // 4K plays as AVC: a tap picks it.
    scene.vdc.currentVideoQa.value = VideoQuality.high108060;
    expect(TvExoTouch.videoQa(scene.vdc, sheet), isTrue);
    await tester.pumpAndSettle();
    expect(_touchGrey(tester, eightK), isTrue, reason: 'still greyed');
    await tester.tap(find.text('4K 超高清（仅 AVC）'));
    await tester.pumpAndSettle();
    expect(find.text('选择画质'), findsNothing);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.super4K);
    expect(scene.vdc.updatePlayerCount, 2);
    await tester.pump(const Duration(seconds: 3));
    await exo.dispose();
  });

  testWidgets('touch 选择解码格式 under ExoPlayer greys a codec past its '
      'decoder with why, and the touch 播放信息 shows Media3\'s facts '
      '(M20.6)', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    final play_url.PlayUrlModel data = _exoData();
    scene.vdc
      ..data = data
      ..currentVideoQa.value = VideoQuality.super4K
      ..firstVideo = data.dash!.video!.firstWhere(
        (v) => v.id == 120 && v.codecs!.startsWith('avc'),
      );
    await scene.pump(tester);
    TvPlatform.setTvModeForTesting(false);
    final TvExoSheet sheet = _touchSheet();
    final TvExoPlayer exo = await _exoOn(scene);
    expect(TvExoTouch.decodeFormats(scene.vdc, sheet), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('选择解码格式'), findsOneWidget);
    expect(_touchGrey(tester, 'HEVC Main 5.2'), isTrue);
    expect(
      find.text('3840×2160@60 · HEVC Main 5.2 · c2.mtk.hevc 最高 5.1'),
      findsOneWidget,
    );
    expect(_touchGrey(tester, 'AVC High 5.1'), isFalse);
    expect(find.text('3840×2160@60 · c2.mtk.avc'), findsOneWidget);
    expect(find.byIcon(Icons.done), findsOneWidget);
    // The playing codec: nothing to do, the sheet stays.
    await tester.tap(find.text('AVC High 5.1'));
    await tester.pumpAndSettle();
    expect(find.text('选择解码格式'), findsOneWidget);
    await tester.tap(find.text('HEVC Main 5.2'));
    await tester.pumpAndSettle();
    expect(find.text('仍要尝试？HEVC 5.2 超出解码器 5.1'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('选择解码格式'))).pop();
    await tester.pumpAndSettle();
    expect(scene.vdc.updatePlayerCount, 0);

    // 播放信息: mpv's dialog stays upstream's.
    final BuildContext context = tester.element(find.byType(TvPlayerHud));
    expect(TvExoTouch.playerInfo(context, scene.pl.fakePlayer), isFalse);
    exo.facts
      ..setVideo({
        'mime': 'video/avc',
        'codecs': 'avc1.640033',
        'decoder': 'c2.mtk.avc.decoder',
        'width': 3840,
        'height': 2160,
      })
      ..setAudio({'mime': 'audio/eac3', 'codecs': 'ec-3'});
    // A phone in landscape (<phone>: 3200×1440 at 3.5).
    tester.view
      ..physicalSize = const Size(3200, 1440)
      ..devicePixelRatio = 3.5;
    await tester.pumpAndSettle();
    expect(
      TvExoTouch.playerInfo(tester.element(find.byType(TvPlayerHud)), exo),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.text('播放信息 · ExoPlayer'), findsOneWidget);
    expect(find.text('c2.mtk.avc.decoder'), findsOneWidget);
    expect(find.text('3840×2160'), findsOneWidget);
    expect(find.text('直通本机音频输出（不解码）'), findsOneWidget);
    // Rows past the dialog's height scroll into view, as in upstream's
    // (the <phone> check in landscape, M20.8).
    expect(find.text('服务器').hitTestable(), findsNothing);
    await tester.drag(find.text('视频编码'), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('服务器').hitTestable(), findsOneWidget);
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.text('播放信息 · ExoPlayer'), findsNothing);
    await exo.dispose();
  });

  testWidgets('Down on ExoPlayer\'s failure screen plays the next quality '
      'down once, without saving it', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    scene.vdc
      ..data = _exoData()
      ..currentVideoQa.value = VideoQuality.high108060;
    scene.pl.cacheVideoQa = VideoQuality.high108060.code;
    final TvExoPlayer exo = await _exoOn(scene);
    await scene.pump(tester);
    // Not failed: Down shows the HUD, as before.
    await _press(tester, dpadDown);
    expect(scene.vdc.updatePlayerCount, 0);
    await _press(tester, dpadBack);

    exo.failed.value = '无法播放';
    // On the page, Down moves the focus, so it isn't offered (lead 6).
    scene.pl.isFullScreen.value = false;
    expect(TvExoView.lowerQuality?.call(), isNull);
    scene.pl.isFullScreen.value = true;
    await tester.pumpAndSettle();
    expect(TvExoView.lowerQuality?.call()?.label, '1080P 高清');
    await _press(tester, dpadDown);
    expect(scene.vdc.updatePlayerCount, 1);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.high1080);
    expect(scene.pl.cacheVideoQa, VideoQuality.high108060.code);
    await tester.pump(const Duration(seconds: 3));
    exo.failed.value = null;
    await exo.dispose();
  });

  testWidgets('a fresh play link keeps the quality 降低画质 picked, and the '
      'saved one stays saved (M19.16, lead 4)', (tester) async {
    _mockExoBridge();
    final _ActionScene scene = _ActionScene();
    scene.vdc
      ..data = _exoData()
      ..currentVideoQa.value = VideoQuality.high1080;
    scene.pl.cacheVideoQa = VideoQuality.high108060.code;
    final TvExoPlayer exo = await _exoOn(scene);
    await scene.pump(tester);
    await TvExoPlayer.hooks!.refetch()!();
    expect(scene.vdc.reloadCount, 1);
    expect(scene.vdc.reloadQa, VideoQuality.high1080.code);
    expect(scene.pl.cacheVideoQa, VideoQuality.high108060.code);
    await exo.dispose();
  });

  testWidgets('切换路线 on ExoPlayer leads with the codec, lists no FLV with '
      'HEVC (N2, M19.13), and heads each section readably', (
    tester,
  ) async {
    _mockExoBridge();
    final _ActionScene scene = _liveScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await TvExoPlayer.create(isLive: () => true);
    scene.pl.exoPlayer = exo;
    _one(source, TvHudActionId.liveRoute).onPressed();
    await tester.pumpAndSettle();
    expect(_rowTexts(tester, 0), ['FLV（http_stream · flv）']);
    expect(_rowTexts(tester, 1), ['AVC · 原画 · cn-a.bilivideo.com']);
    expect(_rowTexts(tester, 2), ['AVC · 原画 · cn-b.bilivideo.com']);
    expect(_rowTexts(tester, 3), ['HLS fMP4（http_hls · fmp4）']);
    expect(_rowTexts(tester, 4), ['AVC · 蓝光 · cn-d.bilivideo.com']);
    Navigator.of(tester.element(_optionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('a section\'s heading scrolls into view with its first row', (
    tester,
  ) async {
    final _ActionScene scene = _liveScene();
    // Many hosts in the first section, so the list scrolls.
    _liveOf(scene)
      ..streams = [
        live_stream.Stream(
          protocolName: 'http_stream',
          format: [
            live_format.Format(
              formatName: 'flv',
              codec: [
                CodecItem(
                  codecName: 'avc',
                  currentQn: LiveQuality.origin,
                  acceptQn: const [LiveQuality.origin],
                  baseUrl: '/live',
                  urlInfo: [
                    for (int i = 0; i < 12; i++)
                      UrlInfo(host: 'https://cn-$i.bilivideo.com', extra: ''),
                  ],
                ),
              ],
            ),
          ],
        ),
        ..._liveStreams().skip(1),
      ]
      ..streamIndex = 1
      ..codecIndex = 0
      ..liveUrlIndex = 0;
    final TvHudActionSource source = await scene.pump(tester);
    await _press(tester, dpadUp);
    _one(source, TvHudActionId.liveRoute).onPressed();
    await tester.pumpAndSettle();
    // Focus starts on the second section's route, with its heading.
    expect(_focusOn(TvPlayerHud.optionItemKey(14)), isTrue);
    expect(_rowInView(tester, 13), isTrue);
    expect(_rowInView(tester, 0), isFalse);
    for (int i = 0; i < 13; i++) {
      await _press(tester, dpadUp);
    }
    expect(_focusOn(TvPlayerHud.optionItemKey(1)), isTrue);
    expect(_rowInView(tester, 0), isTrue);
    Navigator.of(tester.element(_optionList)).pop();
    await tester.pumpAndSettle();
  });
}

// ---------------------------------------------------------------------------
// M19.11: the review's player HUD items. Escape is Back (`N1`); an
// interrupted 点赞 hold spends nothing (`F5`); a seek while a video opens
// keeps its place (`F7`); 互动视频 choices in fullscreen (`F11`); the HUD
// before the play URL (`F13`, `V32`); 播放全部 follows its list (`F14`);
// and the smaller ones (`N5`, `N7`, `N13`, `N14`, `N17`, `N28`).

/// Upstream's early key handler in `lib/main.dart` (`_onKeyEvent`) with its
/// TV hook (checked in tv_navigation_test.dart): off TV it takes every
/// Escape before any `Focus` sees it.
int _upstreamEscapes = 0;
KeyEventResult _upstreamEarlyEscape(KeyEvent event) {
  if (TvNavigation.escapeAsBack) return KeyEventResult.ignored;
  if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
    _upstreamEscapes++;
    return KeyEventResult.handled;
  }
  return KeyEventResult.ignored;
}

void _withUpstreamEscape() {
  _upstreamEscapes = 0;
  FocusManager.instance.addEarlyKeyEventHandler(_upstreamEarlyEscape);
  addTearDown(
    () => FocusManager.instance.removeEarlyKeyEventHandler(
      _upstreamEarlyEscape,
    ),
  );
}

/// Counts the platform's `popRoute` messages, which Android's Back sends,
/// and lets them go on.
class _PopRouteCounter with WidgetsBindingObserver {
  int count = 0;

  @override
  Future<bool> didPopRoute() async {
    count++;
    return false;
  }
}

Future<bool> _sendEscape(WidgetTester tester) async {
  final bool handled = await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  // An Escape as Back arrives as the platform's `popRoute`, whose handler
  // runs in the zone it was set in, outside the test's fake clock.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
  return handled;
}

Finder _iconIn(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(Icon));

void _m1911Tests() {
  testWidgets('N1: Escape does what Back does. With the HUD shown it only '
      'hides it, in fullscreen it closes a SuperChat card, and upstream\'s '
      'early handler leaves it alone on TV', (tester) async {
    _withUpstreamEscape();
    final _ActionScene scene = _liveScene()..onRefresh = () {};
    final FakeLiveRoomController live = _liveOf(scene);
    await scene.pump(tester);
    live.fsSC.value = SuperChatItem.random;
    await _press(tester, dpadUp);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);

    expect(await _sendEscape(tester), isTrue);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    expect(scene.pl.isFullScreen.value, isTrue);
    expect(live.fsSC.value, isNotNull);

    expect(await _sendEscape(tester), isTrue);
    expect(live.fsSC.value, isNull);
    expect(scene.pl.isFullScreen.value, isTrue);
    expect(_upstreamEscapes, 0);
  });

  testWidgets('N1: in split view, an Escape the HUD doesn\'t take goes to '
      'the app as Android\'s Back does', (tester) async {
    _withUpstreamEscape();
    final _PopRouteCounter pops = _PopRouteCounter();
    tester.binding.addObserver(pops);
    addTearDown(() => tester.binding.removeObserver(pops));
    final _ActionScene scene = _ActionScene()..pl.isFullScreen.value = false;
    final _UpstreamPopEntry upstream = _UpstreamPopEntry(scene.pl);
    scene.child = upstream.build();
    await scene.pump(tester);
    await _press(tester, menuKey);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);

    expect(await _sendEscape(tester), isTrue);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    expect(pops.count, 0);

    // Nothing in the focus tree takes it: TvNavigation sends the platform's
    // `popRoute`, as Back does, and the route's pop entries see it there.
    expect(await _sendEscape(tester), isTrue);
    expect(pops.count, 1);
    expect(upstream.calls, isEmpty);
    expect(_upstreamEscapes, 0);
  });

  testWidgets('N1: Escape in the button editor puts a carried button down, '
      'and closes the editor only when nothing is carried', (tester) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    await _press(tester, dpadUp);
    _one(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();
    String hint() =>
        tester.widget<Text>(find.byKey(TvPlayerHud.editorHintKey)).data!;

    await _press(tester, dpadSelect);
    expect(hint(), contains('正在移动'));
    await _sendEscape(tester);
    expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
    expect(hint(), isNot(contains('正在移动')));

    await _sendEscape(tester);
    expect(find.byKey(TvPlayerHud.editorKey), findsNothing);
    expect(_timeBar, findsOneWidget);
  });

  testWidgets('F5: a 点赞 hold that Back, Menu or another key cuts short '
      'ends without a like, and tripling is cleared', (tester) async {
    _saveGroups(
      TvHudGroups.defaults.copyWith(bottom: const [TvHudActionId.like]),
    );
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    final Key like = TvHudAction.keyOf('like');

    Future<void> holdLike() async {
      await _press(tester, dpadUp);
      await _focusKey(tester, like);
      await tester.sendKeyDownEvent(dpadSelect);
      await tester.pump();
      expect(scene.pl.tripling, isTrue);
    }

    // Back hides the HUD under the held pill.
    await holdLike();
    await tester.sendKeyEvent(
      LogicalKeyboardKey.goBack,
      physicalKey: _backPhysical,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(like), findsNothing);
    expect(scene.pl.tripling, isFalse);
    expect(scene.intro.cancelTriples, [false]);
    // Select's release, wherever it lands, likes nothing more.
    await tester.sendKeyUpEvent(dpadSelect);
    await tester.pumpAndSettle();
    expect(scene.intro.cancelTriples, [false]);

    // Menu hides it too.
    await holdLike();
    await tester.sendKeyEvent(menuKey);
    await tester.pumpAndSettle();
    expect(scene.pl.tripling, isFalse);
    await tester.sendKeyUpEvent(dpadSelect);
    expect(scene.intro.cancelTriples, [false, false]);

    // Another key while held.
    await holdLike();
    await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
    await tester.pump();
    expect(scene.pl.tripling, isFalse);
    await tester.sendKeyUpEvent(dpadSelect);
    await tester.pumpAndSettle();
    expect(scene.intro.cancelTriples, [false, false, false]);
    expect(scene.intro.likeCount, 0);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('F5: in the ⋮ menu, where 点赞 sits by default, Menu during '
      'a hold ends it without a like', (tester) async {
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    await _press(tester, dpadUp);
    await _focusKey(tester, TvPlayerHud.menuButtonKey);
    await _press(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.menuPanelKey), findsOneWidget);
    await _focusKey(tester, TvPlayerHud.menuEntryKey('like'));

    await tester.sendKeyDownEvent(dpadSelect);
    await tester.pump();
    expect(scene.pl.tripling, isTrue);
    // Menu moves nothing in the menu, and the HUD's root doesn't see it.
    await tester.sendKeyEvent(menuKey);
    await tester.pump();
    expect(scene.pl.tripling, isFalse);
    expect(scene.intro.cancelTriples, [false]);
    await tester.sendKeyUpEvent(dpadSelect);
    await tester.pumpAndSettle();
    expect(scene.intro.cancelTriples, [false]);
    expect(scene.intro.likeCount, 0);
    await _press(tester, dpadBack);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('N17: the 点赞 pill takes an air mouse\'s press and hold as '
      'upstream\'s button does', (tester) async {
    _saveGroups(
      TvHudGroups.defaults.copyWith(bottom: const [TvHudActionId.like]),
    );
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    await _press(tester, dpadUp);
    final Key like = TvHudAction.keyOf('like');

    final TestGesture press = await tester.startGesture(
      tester.getCenter(find.byKey(like)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(scene.intro.startTripleCount, 1);
    expect(scene.pl.tripling, isTrue);
    await press.up();
    await tester.pump();
    expect(scene.intro.cancelTriples, [true]);
    expect(scene.pl.tripling, isFalse);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('F7: Right while a video opens seeks from its position, past '
      'a length the player doesn\'t know yet', (tester) async {
    final _ActionScene scene = _ActionScene();
    // A new media: the player's length is back to 0 until it loads.
    scene.pl.fakePlayer.playerState.duration = Duration.zero;
    await scene.pump(tester);

    await tester.sendKeyEvent(dpadRight);
    await tester.pump();
    expect(scene.pl.seekTargets, [const Duration(seconds: 40)]);
    expect(scene.pl.playCount, 1);

    // Nor does the page know it.
    scene.pl.duration.value = 0;
    await tester.pump(const Duration(seconds: 2));
    await tester.sendKeyEvent(dpadRight);
    await tester.pump();
    expect(scene.pl.seekTargets.last, const Duration(seconds: 40));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('M19.16: Right into a Hi-Res FLAC video\'s tail ends it, and '
      'nothing plays it again from 0:00', (tester) async {
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    // The player ends the video during the seek, as `TvExoPlayer`'s tail
    // guard does; a play after that would restart it.
    scene.pl.fakePlayer.playerState.position = const Duration(seconds: 295);
    scene.pl.fakePlayer.playerState.completed = true;
    await tester.sendKeyEvent(dpadRight);
    await tester.pump();
    expect(scene.pl.seekTargets, [const Duration(seconds: 300)]);
    expect(scene.pl.playCount, 0);
    await tester.pump(const Duration(seconds: 2));

    // A seek that doesn't end it plays, as before.
    scene.pl.fakePlayer.playerState.completed = false;
    await tester.sendKeyEvent(dpadLeft);
    await tester.pump();
    expect(scene.pl.playCount, 1);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('N14: held FF and REW repeat, as the arrows do', (tester) async {
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    for (final (LogicalKeyboardKey key, List<int> expected) in [
      (LogicalKeyboardKey.mediaFastForward, [40, 70]),
      (LogicalKeyboardKey.mediaRewind, [20, 0]),
    ]) {
      scene.pl.seekTargets.clear();
      await tester.sendKeyDownEvent(key);
      await tester.sendKeyRepeatEvent(key);
      await tester.sendKeyRepeatEvent(key);
      await tester.sendKeyUpEvent(key);
      await tester.pump();
      // First press seeks immediately; repeats inside 280 ms coalesce and
      // flush the final target on release (M27.4).
      expect(
        [for (final Duration t in scene.pl.seekTargets) t.inSeconds],
        expected,
        reason: '$key',
      );
      await tester.pump(const Duration(seconds: 2));
    }
  });

  testWidgets('N14: a Back whose release lands outside the HUD doesn\'t '
      'swallow the next Back\'s release', (tester) async {
    final _ActionScene scene = _liveScene()..onRefresh = () {};
    await scene.pump(tester);
    await _press(tester, dpadUp);
    expect(
      await tester.sendKeyDownEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);

    // Something else takes focus before the release.
    showDialog<void>(
      context: Get.context!,
      builder: (_) => AlertDialog(
        content: TextButton(
          autofocus: true,
          onPressed: () {},
          child: const Text('其他'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(
      LogicalKeyboardKey.goBack,
      physicalKey: _backPhysical,
    );
    Navigator.of(tester.element(find.text('其他'))).pop();
    await tester.pumpAndSettle();

    // With the HUD hidden in fullscreen and no card, Back goes to Android,
    // key-up included.
    expect(
      await tester.sendKeyDownEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isFalse,
    );
    expect(
      await tester.sendKeyUpEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: _backPhysical,
      ),
      isFalse,
    );
  });

  testWidgets('F11: at a 互动视频 branch point, Select in fullscreen offers '
      'the choices, and a pick plays it as upstream\'s button does', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    scene.vdc
      ..steinEdgeInfo = EdgeInfoData(
        edges: Edges(
          questions: [
            Question(
              choices: [
                Choice(id: 11, cid: 2001, option: '向左走'),
                Choice(id: 12, cid: 2002, option: '向右走'),
              ],
            ),
          ],
        ),
      )
      ..showSteinEdgeInfo.value = true;
    await scene.pump(tester);

    await _press(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.optionListKey), findsOneWidget);
    expect(_textIn(TvPlayerHud.optionListKey, '选择分支'), findsOneWidget);
    expect(scene.pl.doubleTapCenterCount, 0);

    await _press(tester, dpadDown);
    await _press(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.optionListKey), findsNothing);
    expect((scene.intro.changedEpisode! as Choice).option, '向右走');
    expect(scene.vdc.steinEdges, [12]);
  });

  testWidgets('F13, V32: Menu before the play URL arrives draws the HUD; '
      '画质, 音质 and 解码格式 wait for it', (tester) async {
    _mockExoBridge();
    _saveGroups(
      TvHudGroups.defaults.copyWith(
        bottom: const [
          TvHudActionId.episodes,
          TvHudActionId.quality,
          TvHudActionId.audioQuality,
          TvHudActionId.decodeFormat,
        ],
      ),
    );
    final _ActionScene scene = _ActionScene();
    scene.vdc
      ..playUrl = null
      ..currentVideoQa.value = null;
    final TvExoPlayer exo = await _exoOn(scene);
    final TvHudActionSource source = await scene.pump(tester);

    await _press(tester, menuKey);
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(_drawn(tester, TvPlayerHud.bottomGroupKey), [
      'episodes.prev',
      'episodes.next',
      'episodes.list',
    ]);
    for (final TvHudActionId id in [
      TvHudActionId.quality,
      TvHudActionId.audioQuality,
      TvHudActionId.decodeFormat,
    ]) {
      expect(_ids(source, id), isEmpty, reason: '$id');
    }
    await _press(tester, menuKey);

    // ExoPlayer failed before any play URL: Down shows the HUD.
    exo.failed.value = '无法播放';
    expect(TvExoView.lowerQuality?.call(), isNull);
    await _press(tester, dpadDown);
    expect(tester.takeException(), isNull);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    exo.failed.value = null;
    await exo.dispose();
  });

  testWidgets('F14: in 播放全部, a single-part entry\'s buttons follow the '
      'list, never 下个视频', (tester) async {
    final _ActionScene scene = _ActionScene();
    scene.intro.videoDetail.value = VideoDetailData(
      title: '列表里的视频',
      pages: [Part(cid: 1001, page: 1, part: '列表里的视频')],
    );
    scene.vdc
      ..isPlayAll = true
      ..mediaList.addAll([
        for (int i = 0; i < 3; i++)
          MediaListItemModel.fromJson({
            'id': 500 + i,
            'title': '稍后再看 ${i + 1}',
            'bv_id': 'BV1x${i}x',
            'pages': [
              {'id': 1000 + i},
            ],
          }),
      ]);
    final TvHudActionSource source = await scene.pump(tester);

    final List<TvHudAction> buttons = source.resolveAction(
      TvHudActionId.episodes,
    );
    expect(
      [for (final TvHudAction a in buttons) a.label],
      [
        '上一个',
        '下一个',
        '播放列表 (3)',
      ],
    );
    buttons[1].onPressed();
    buttons[0].onPressed();
    expect(scene.intro.nextPlayCount, 1);
    expect(scene.intro.prevPlayCount, 1);
    expect(scene.intro.playRelatedCount, 0);

    // From the HUD, as a press of the button.
    await _press(tester, dpadUp);
    buttons[2].onPressed();
    await tester.pumpAndSettle();
    expect(_textIn(TvPlayerHud.optionListKey, '播放列表 (3)'), findsOneWidget);
    expect(_rowTexts(tester, 1), ['稍后再看 2']);
    // The current entry has focus.
    expect(_focusOn(TvPlayerHud.optionItemKey(1)), isTrue);
    await _press(tester, dpadDown);
    await _press(tester, dpadSelect);
    expect((scene.intro.changedEpisode! as MediaListItemModel).title, '稍后再看 3');
  });

  testWidgets('N7: focus comes back to the player after 投币, and after a '
      'panel that opens another in its place', (tester) async {
    final FakePlPlayerController pl = FakePlPlayerController();
    final FakeVideoDetailController vdc = FakeVideoDetailController(
      plPlayerController: pl,
    );
    final FakeUgcIntroController intro = FakeUgcIntroController(
      videoDetailCtr: vdc,
    );
    final _FakeUpstream upstream = _FakeUpstream(header: _FakeHeaderPanels());
    await _pumpVideoPage(tester, player: pl, intro: intro, upstream: upstream);
    final TvHudActionSource source =
        tester.state(find.byType(TvPlayerHud)) as TvHudActionSource;
    expect(focusedLabel(), '全屏');

    void openPanel(String name) => PageUtils.showVideoBottomSheet(
      Get.key.currentContext!,
      child: Material(
        child: ListTile(autofocus: true, title: Text(name), onTap: () {}),
      ),
    );

    intro.onCoin = () => openPanel('投币面板');
    await _press(tester, menuKey);
    _one(source, TvHudActionId.coin).onPressed();
    await tester.pumpAndSettle();
    expect(_focusInsideRouteOf('投币面板'), isTrue);
    Navigator.of(tester.element(find.text('投币面板'))).pop();
    await tester.pumpAndSettle();
    expect(focusedLabel(), '全屏');

    // A 更多选项 item: `Get.back()`, then its own panel.
    await _press(tester, menuKey);
    _one(source, TvHudActionId.fullSettings).onPressed();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('showSettingSheet 0'))).pop();
    openPanel('倍速面板');
    await tester.pumpAndSettle();
    expect(_focusInsideRouteOf('倍速面板'), isTrue);
    Navigator.of(tester.element(find.text('倍速面板'))).pop();
    await tester.pumpAndSettle();
    expect(focusedLabel(), '全屏');
  });

  testWidgets('N13: the title follows the episode while the HUD stays '
      'open', (tester) async {
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    await _press(tester, dpadUp);
    String title() =>
        tester.widget<Text>(find.byKey(TvPlayerHud.titleKey)).data!;
    expect(title(), '测试视频标题 · P1 第一集：初始篇');
    scene.vdc.cid.value = 1002;
    await tester.pump();
    expect(title(), '测试视频标题 · P2 第二集：进阶篇');
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('N13: a live room\'s title that arrives late shows in the open '
      'HUD', (tester) async {
    final _ActionScene scene = _liveScene()..onRefresh = () {};
    final FakeLiveRoomController live = _liveOf(scene)..title.value = '';
    await scene.pump(tester);
    await _press(tester, dpadUp);
    String title() =>
        tester.widget<Text>(find.byKey(TvPlayerHud.titleKey)).data!;
    expect(title(), '直播间');
    live.title.value = '晚到的标题';
    await tester.pump();
    expect(title(), '晚到的标题');
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('N17: an icon-only pill shows dimmed as a labelled one does, '
      'until it has focus', (tester) async {
    final List<MethodCall> calls = _mockExoBridge();
    _saveGroups(
      TvHudGroups.defaults.copyWith(
        topRight: const [TvHudActionId.audioNormalization],
      ),
    );
    final _ActionScene scene = _ActionScene();
    final TvExoPlayer exo = await _exoOn(scene);
    exo.facts.setAudio({'mime': 'audio/eac3', 'codecs': 'ec-3'});
    await scene.pump(tester);
    await _press(tester, dpadUp);
    final Key key = TvHudAction.keyOf('audioNormalization');
    expect(tester.widget<Icon>(_iconIn(key)).color, Colors.white38);
    await _focusKey(tester, key);
    expect(tester.widget<Icon>(_iconIn(key)).color, Colors.white);
    expect(calls, isNotEmpty);
    await tester.pump(const Duration(seconds: 6));
    await exo.dispose();
  });

  testWidgets('N17: a focus label stays inside the screen at its edges', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    _saveGroups(
      TvHudGroups.defaults.copyWith(
        // Five buttons and ⋮, then 高能进度条 alone on the second row, at
        // the right edge.
        topRight: const [
          TvHudActionId.episodes,
          TvHudActionId.danmakuToggle,
          TvHudActionId.danmakuSettings,
          TvHudActionId.dmChart,
        ],
        // 画质 first, at the left edge, with no label beside it.
        bottom: const [TvHudActionId.quality, TvHudActionId.subtitle],
        showLabels: false,
      ),
    );
    final _ActionScene scene = _ActionScene();
    scene.vdc.dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3]);
    await scene.pump(tester);
    await _press(tester, dpadUp);
    final double width = tester.view.physicalSize.width;

    for (final String id in ['quality', 'dmChart']) {
      final Key key = TvHudAction.keyOf(id);
      await _focusKey(tester, key);
      final Rect label = tester.getRect(find.byKey(TvPlayerHud.focusLabelKey));
      final Rect button = tester.getRect(find.byKey(key));
      expect(label.left, greaterThanOrEqualTo(8 - 0.5), reason: id);
      expect(label.right, lessThanOrEqualTo(width - 8 + 0.5), reason: id);
      expect(label.top, greaterThanOrEqualTo(button.bottom), reason: id);
      // Still beside its button.
      expect(
        label.left < button.right && label.right > button.left,
        isTrue,
        reason: id,
      );
    }
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('N28: a long option list opened on its last row starts with '
      'that row in view when the dialog has less than 420 dp', (tester) async {
    final _ActionScene scene = _ActionScene();
    scene.intro.videoDetail.value = VideoDetailData(
      title: '很多分P',
      pages: [
        for (int i = 0; i < 30; i++)
          Part(cid: 3000 + i, page: i + 1, part: '第${i + 1}P'),
      ],
    );
    scene.vdc.cid.value = 3029;
    final TvHudActionSource source = await scene.pump(tester);
    // The TV at 界面缩放 1.0: 960 × 540 dp.
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpAndSettle();
    await _press(tester, dpadUp);

    source
        .resolveAction(TvHudActionId.episodes)
        .firstWhere((TvHudAction a) => a.buttonId == 'episodes.list')
        .onPressed();
    await tester.pumpAndSettle();
    final double list = tester
        .getSize(
          find.descendant(of: _optionList, matching: find.byType(ListView)),
        )
        .height;
    expect(list, lessThan(420));
    expect(_rowInView(tester, 29), isTrue);
    expect(_focusOn(TvPlayerHud.optionItemKey(29)), isTrue);
    Navigator.of(tester.element(_optionList)).pop();
    await tester.pumpAndSettle();
  });

  testWidgets('N5: carrying a button up in the editor scrolls up to it', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    // The TV at 界面缩放 1.0: the editor scrolls.
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpAndSettle();
    await _press(tester, dpadUp);
    _one(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();

    final Finder scroll = find
        .descendant(
          of: find.byKey(TvPlayerHud.editorKey),
          matching: find.byType(Scrollable),
        )
        .first;
    Rect rectOf(TvHudActionId id) =>
        tester.getRect(find.byKey(TvPlayerHud.editorItemKey(id)));
    bool inView(TvHudActionId id) {
      final Rect view = tester.getRect(scroll);
      final Rect item = rectOf(id);
      return item.top >= view.top - 0.5 && item.bottom <= view.bottom + 0.5;
    }

    // Scrolled down so the bottom row is at the top and the top-right row
    // above the view.
    const TvHudActionId carried = TvHudActionId.videoFit;
    final ScrollPosition position = tester
        .state<ScrollableState>(scroll)
        .position;
    position.jumpTo(
      position.pixels + rectOf(carried).top - tester.getRect(scroll).top - 2,
    );
    await tester.pumpAndSettle();
    await _focusKey(tester, TvPlayerHud.editorItemKey(carried));
    expect(inView(carried), isTrue);
    expect(inView(TvHudActionId.danmakuToggle), isFalse);

    await _press(tester, dpadSelect);
    await _press(tester, dpadUp);
    expect(_savedIds(TvHudGroups.topRightKey), contains('videoFit'));
    expect(inView(carried), isTrue);
    await _press(tester, dpadBack);
  });
}

void _m197Tests() {
  testWidgets('N16: 自定义 in the HUD opens its text box after the list '
      'closes, with focus in it; refuses what can\'t play; focus comes back '
      'as after any HUD dialog', (tester) async {
    final List<MethodCall> calls = _mockExoBridge();
    await GStorage.setting.put(SettingBoxKey.audioNormalization, '0');
    addTearDown(
      () => GStorage.setting.put(SettingBoxKey.audioNormalization, '0'),
    );
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);
    await exo.open(const Media('https://cdn/v.m4s'), play: false);

    // A plain pick, for where focus lands after a HUD dialog.
    _one(source, TvHudActionId.audioNormalization).onPressed();
    await tester.pumpAndSettle();
    await tester.tap(_optionRow(0));
    await tester.pumpAndSettle();
    final FocusNode? afterDialog = FocusManager.instance.primaryFocus;
    expect(afterDialog, isNotNull);

    _one(source, TvHudActionId.audioNormalization).onPressed();
    await tester.pumpAndSettle();
    _expectOption(4, '自定义');
    await tester.tap(_optionRow(4));
    await tester.pumpAndSettle();
    expect(_optionRow(0), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    // The D-pad has to reach the text box: focus is in its dialog.
    expect(_focusInsideRouteOf('确定'), isTrue);

    await tester.enterText(find.byType(TextField), 'dynaudnorm=f=NaN');
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.text('dynaudnorm 的「f=NaN」不是数字'), findsOneWidget);
    expect(GStorage.setting.get(SettingBoxKey.audioNormalization), '0');

    calls.clear();
    await tester.enterText(
      find.byType(TextField),
      'dynaudnorm=f=250:g=5:p=0.5',
    );
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(
      GStorage.setting.get(SettingBoxKey.audioNormalization),
      'dynaudnorm=f=250:g=5:p=0.5',
    );
    final MethodCall sent = calls.singleWhere(
      (c) => c.method == 'setNormalization',
    );
    expect(sent.arguments, <String, Object>{
      'mode': 'dynamic',
      'frameMs': 250,
      'window': 5,
      'targetRms': 0.0,
      'peak': 0.5,
      'maxGain': 10.0,
    });
    expect(FocusManager.instance.primaryFocus, same(afterDialog));
    await tester.pump(const Duration(seconds: 3));
    await exo.dispose();
  });

  testWidgets('N16: when 音量均衡 does nothing, the toast says why', (
    tester,
  ) async {
    _mockExoBridge();
    await GStorage.setting.put(SettingBoxKey.audioNormalization, '0');
    addTearDown(
      () => GStorage.setting.put(SettingBoxKey.audioNormalization, '0'),
    );
    final _ActionScene scene = _ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await _exoOn(scene);

    Future<void> pick(int row) async {
      _one(source, TvHudActionId.audioNormalization).onPressed();
      await tester.pumpAndSettle();
      await tester.tap(_optionRow(row));
      await tester.pumpAndSettle();
    }

    // Measured, but below Bilibili's -28 LUFS: not "no data".
    await exo.open(
      const Media(
        'https://cdn/v.m4s',
        extras: {TvExoNormalization.loudnessKey: '-31.2'},
      ),
      play: false,
    );
    await pick(1);
    expect(
      find.text('音量均衡：标准 (-14 LUFS)（本视频响度低于 -28 LUFS，不调整）'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await exo.open(const Media('https://cdn/v.m4s'), play: false);
    await pick(2);
    expect(
      find.text('音量均衡：高动态 (-24 LUFS)（本视频无响度数据，不调整）'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // 动态压缩 needs no data.
    await pick(3);
    expect(find.text('音量均衡：动态压缩'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await exo.dispose();
  });
}

// ---------------------------------------------------------------------------
// M27.3: the HUD hides 5 s after the last key, a hold's release included; a
// held media key acts once; a button that goes passes its focus on.

/// Pumps [seconds] in steps, as frames and timers come on a device.
Future<void> _pumpSeconds(WidgetTester tester, double seconds) async {
  for (int i = 0; i < (seconds * 10).round(); i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Expects the open HUD to stay for 5 s from now, less what the test has
/// already [settled], and then to go.
Future<void> _expectHidesInFiveSeconds(
  WidgetTester tester, {
  double settled = 0,
}) async {
  await _pumpSeconds(tester, 4.8 - settled);
  expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
  await _pumpSeconds(tester, 0.4 + settled);
  expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
}

/// Whether the button for [buttonId] draws itself focused.
bool _highlighted(WidgetTester tester, String buttonId, String label) =>
    tester
        .widget<Text>(_textIn(TvHudAction.keyOf(buttonId), label).first)
        .style!
        .fontWeight ==
    FontWeight.w700;

VideoDetailData _videoOf(int parts) => VideoDetailData(
  // Two details are equal when their cids are, and a change wouldn't show.
  cid: 900 + parts,
  title: '视频',
  pages: [
    for (int i = 0; i < parts; i++)
      Part(cid: 1001 + i, page: i + 1, part: '第${i + 1}集'),
  ],
);

void _m273Tests() {
  testWidgets('a 3x hold on the time bar past 5 s: the HUD waits for it, and '
      'goes 5 s after the release', (tester) async {
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    await _press(tester, dpadUp);
    expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);

    await tester.sendKeyDownEvent(dpadSelect);
    await _pumpSeconds(tester, 7);
    expect(scene.pl.longPressStatus.value, isTrue);
    expect(_timeBar, findsOneWidget);

    await tester.sendKeyUpEvent(dpadSelect);
    expect(scene.pl.longPressStatus.value, isFalse);
    await _expectHidesInFiveSeconds(tester);
    expect(scene.pl.doubleTapCenterCount, 0);
  });

  testWidgets('a 3x hold that ends by losing focus starts the 5 s too, and '
      'one started as they run out isn\'t cut off', (tester) async {
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    await tester.sendKeyEvent(dpadUp);
    await _pumpSeconds(tester, 4.9);
    await tester.sendKeyDownEvent(dpadSelect);
    await _pumpSeconds(tester, 7);
    expect(scene.pl.longPressStatus.value, isTrue);
    expect(_timeBar, findsOneWidget);

    await _focusKey(tester, TvPlayerHud.menuButtonKey);
    expect(scene.pl.longPressStatus.value, isFalse);
    await _expectHidesInFiveSeconds(tester, settled: 1);
    await tester.sendKeyUpEvent(dpadSelect);
  });

  testWidgets('a key released before the HUD is drawn hidden starts no timer: '
      'one would drop the press or the held seek it ran into', (tester) async {
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    Future<void> hideInOneFrame() async {
      await _press(tester, dpadUp);
      expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
      // No frame between the two: the release still goes to the time bar.
      await tester.sendKeyDownEvent(menuKey);
      await tester.sendKeyUpEvent(menuKey);
    }

    // A held Right over the 5 s mark goes on from its own last target.
    await hideInOneFrame();
    await _pumpSeconds(tester, 4);
    expect(_timeBar, findsNothing);
    await tester.sendKeyDownEvent(dpadRight);
    for (int i = 0; i < 4; i++) {
      await _pumpSeconds(tester, 0.4);
      await tester.sendKeyRepeatEvent(dpadRight);
    }
    await tester.sendKeyUpEvent(dpadRight);
    expect(
      [for (final Duration t in scene.pl.seekTargets) t.inSeconds],
      [40, 50, 70, 90, 110],
    );
    await _pumpSeconds(tester, 2);

    // A press of Select over it still plays or pauses.
    await hideInOneFrame();
    await _pumpSeconds(tester, 4.9);
    await tester.sendKeyDownEvent(dpadSelect);
    await _pumpSeconds(tester, 0.2);
    await tester.sendKeyUpEvent(dpadSelect);
    expect(scene.pl.doubleTapCenterCount, 1);
    await _pumpSeconds(tester, 6);
  });

  testWidgets('a held fast-forward or rewind key keeps the HUD open', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    for (final LogicalKeyboardKey key in [
      LogicalKeyboardKey.mediaFastForward,
      LogicalKeyboardKey.mediaRewind,
    ]) {
      await _press(tester, dpadUp);
      await tester.sendKeyDownEvent(key);
      for (int i = 0; i < 70; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyRepeatEvent(key);
        expect(_timeBar, findsOneWidget, reason: '$key, repeat $i');
      }
      await tester.sendKeyUpEvent(key);
      await _expectHidesInFiveSeconds(tester);
    }
  });

  testWidgets('a held Play/Pause, Play or Pause key acts once, and Android '
      'gets none of its repeats', (tester) async {
    for (final bool fullScreen in [true, false]) {
      final _ActionScene scene = _ActionScene()
        ..pl.isFullScreen.value = fullScreen;
      await scene.pump(tester);
      for (final (LogicalKeyboardKey key, int Function() count) in [
        (
          LogicalKeyboardKey.mediaPlayPause,
          () => scene.pl.doubleTapCenterCount,
        ),
        (LogicalKeyboardKey.mediaPlay, () => scene.pl.playCount),
        (LogicalKeyboardKey.mediaPause, () => scene.pl.pauseCount),
      ]) {
        final int before = count();
        expect(await tester.sendKeyDownEvent(key), isTrue);
        for (int i = 0; i < 3; i++) {
          expect(await tester.sendKeyRepeatEvent(key), isTrue, reason: '$key');
        }
        await tester.sendKeyUpEvent(key);
        expect(count(), before + 1, reason: '$key');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a held Next or Previous key: the first press goes to Android, '
      'whose media session skips an episode; the repeats don\'t', (
    tester,
  ) async {
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    for (final bool hud in [false, true]) {
      if (hud) await _press(tester, dpadUp);
      for (final LogicalKeyboardKey key in [
        LogicalKeyboardKey.mediaTrackNext,
        LogicalKeyboardKey.mediaTrackPrevious,
      ]) {
        expect(await tester.sendKeyDownEvent(key), isFalse, reason: '$key');
        for (int i = 0; i < 3; i++) {
          expect(await tester.sendKeyRepeatEvent(key), isTrue, reason: '$key');
        }
        expect(await tester.sendKeyUpEvent(key), isFalse, reason: '$key');
      }
    }
    expect(scene.intro.nextPlayCount + scene.intro.prevPlayCount, 0);
    await _expectHidesInFiveSeconds(tester);
  });

  // It never did leave the HUD up: the button ends its own hold on any other
  // key, which starts the 5 s.
  testWidgets('a media key during a 点赞 hold ends it, and the HUD goes 5 s '
      'later', (tester) async {
    _saveGroups(
      TvHudGroups.defaults.copyWith(bottom: const [TvHudActionId.like]),
    );
    final _ActionScene scene = _ActionScene();
    await scene.pump(tester);
    await _press(tester, dpadUp);
    await _focusKey(tester, TvHudAction.keyOf('like'));
    await tester.sendKeyDownEvent(dpadSelect);
    await _pumpSeconds(tester, 7);
    expect(scene.pl.tripling, isTrue);
    expect(_timeBar, findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.mediaPlayPause);
    expect(scene.pl.tripling, isFalse);
    // The key's release and Select's never come: they'd start the 5 s again.
    await _expectHidesInFiveSeconds(tester);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.mediaPlayPause);
    await tester.sendKeyUpEvent(dpadSelect);
  });

  testWidgets('下个视频 opening a video with parts moves the focus to 下集, so '
      'a second Select goes on, and the button shows it', (tester) async {
    for (final bool topRight in [false, true]) {
      _saveGroups(
        TvHudGroups.defaults.copyWith(
          topRight: topRight ? const [TvHudActionId.episodes] : const [],
          bottom: topRight
              ? const [TvHudActionId.speed]
              : const [TvHudActionId.episodes, TvHudActionId.speed],
        ),
      );
      final _ActionScene scene = _ActionScene();
      scene.intro.videoDetail.value = _videoOf(1);
      await scene.pump(tester);
      await _press(tester, dpadUp);
      await _focusKey(tester, TvHudAction.keyOf('episodes.nextVideo'));
      await _press(tester, dpadSelect);
      expect(scene.intro.playRelatedCount, 1);

      scene.intro.videoDetail.value = _videoOf(3);
      await tester.pumpAndSettle();
      expect(find.byKey(TvHudAction.keyOf('episodes.prev')), findsOneWidget);
      expect(_focusOn(TvHudAction.keyOf('episodes.next')), isTrue);
      expect(
        ringRect(tester),
        FocusManager.instance.primaryFocus!.rect,
        reason: 'the ring is on 下集',
      );
      if (!topRight) {
        expect(_highlighted(tester, 'episodes.next', '下集'), isTrue);
        expect(_highlighted(tester, 'episodes.prev', '上集'), isFalse);
      }
      await _press(tester, dpadSelect);
      expect(scene.intro.nextPlayCount, 1);
      expect(scene.intro.prevPlayCount, 0);

      // A button with nothing in its place: the time bar, not 倍速, which had
      // the focus before it and where Flutter would put it back.
      await _focusKey(tester, TvHudAction.keyOf('speed'));
      await _focusKey(tester, TvHudAction.keyOf('episodes.list'));
      scene.intro.videoDetail.value = _videoOf(1);
      await tester.pumpAndSettle();
      expect(find.byKey(TvHudAction.keyOf('episodes.list')), findsNothing);
      expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);

      // A button that goes without the focus moves nothing.
      scene.intro.videoDetail.value = _videoOf(3);
      await tester.pumpAndSettle();
      expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
      await _pumpSeconds(tester, 6);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a focused top-right button that changes rows still shows that '
      'it has the focus', (tester) async {
    // Six places in the first row, the last of them `⋮`'s: the sixth button
    // moves up when 高能进度条 goes, and down again when it's back.
    for (final (
          String id,
          String label,
          List<TvHudActionId> last,
        )
        in const [
          (
            'episodes.next',
            '下集',
            [TvHudActionId.speed, TvHudActionId.episodes],
          ),
          (
            'like',
            '点赞 (长按三连)',
            [TvHudActionId.speed, TvHudActionId.videoFit, TvHudActionId.like],
          ),
        ]) {
      _saveGroups(
        TvHudGroups.defaults.copyWith(
          topRight: [...TvHudGroups.defaults.topRight, ...last],
          bottom: const [],
        ),
      );
      final Key button = TvHudAction.keyOf(id);
      final Key chart = TvHudAction.keyOf('dmChart');
      final _ActionScene scene = _ActionScene();
      scene.intro.videoDetail.value = _videoOf(3);
      final trend = scene.vdc.dmTrend.value = const Success([1.0, 2.0, 1.0]);
      await scene.pump(tester);
      await _press(tester, dpadUp);
      await _focusKey(tester, button);
      expect(_textIn(TvPlayerHud.focusLabelKey, label), findsOneWidget);
      final double lower = tester.getCenter(find.byKey(button)).dy;

      for (final bool up in [true, false]) {
        scene.vdc.dmTrend.value = up ? null : trend;
        await tester.pumpAndSettle();
        expect(find.byKey(chart), up ? findsNothing : findsOneWidget);
        expect(
          tester.getCenter(find.byKey(button)).dy,
          up ? lessThan(lower - 20) : closeTo(lower, 1),
        );
        expect(_focusOn(button), isTrue);
        expect(
          _textIn(TvPlayerHud.focusLabelKey, label),
          findsOneWidget,
          reason: '$id, up: $up',
        );
      }

      // The focus leaving it hides the label again.
      await _focusKey(tester, TvPlayerHud.timeBarKey);
      expect(find.byKey(TvPlayerHud.focusLabelKey), findsNothing);
      await _pumpSeconds(tester, 6);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a live room has no time bar: the first button takes the focus '
      'when the HUD opens and when a button goes', (tester) async {
    _saveGroups(
      TvHudGroups.liveDefaults.copyWith(
        bottom: const [TvHudActionId.liveRoute, TvHudActionId.quality],
      ),
    );
    final _ActionScene scene = _liveScene();
    await scene.pump(tester);
    await _press(tester, dpadUp);
    expect(_focusOn(TvHudAction.keyOf('liveRoute')), isTrue);

    _liveOf(scene)
      ..streams = null
      ..currentQn.value = LiveQuality.bluRay;
    await tester.pumpAndSettle();
    expect(find.byKey(TvHudAction.keyOf('liveRoute')), findsNothing);
    expect(_focusOn(TvHudAction.keyOf('quality')), isTrue);
    await _pumpSeconds(tester, 6);
  });

  // `R38`. Another window over the app (the TV's own settings menu) is
  // `inactive` and then `resumed`: Android's engine sends that when the
  // activity loses the window focus, stopped or not, and never a view-focus
  // event, which other platforms do. Both leave the HUD working here, before
  // `M27.3` too, so they aren't what the TV showed on 2026-11-18.
  for (final (String name, bool viewFocus) in [
    ('the window focus', false),
    ('the view\'s focus alone', true),
  ]) {
    testWidgets('R38: $name goes to another window and comes back: the next '
        'key opens the HUD on the time bar', (tester) async {
      final _ActionScene scene = _ActionScene()
        ..child = InkWell(onTap: () {}, child: const Text('页面'));
      await scene.pump(tester);
      addTearDown(tester.binding.resetInternalState);

      void away(bool gone) {
        if (viewFocus) {
          tester.binding.handleViewFocusChanged(
            ViewFocusEvent(
              viewId: tester.view.viewId,
              state: gone ? ViewFocusState.unfocused : ViewFocusState.focused,
              direction: gone
                  ? ViewFocusDirection.undefined
                  : ViewFocusDirection.forward,
            ),
          );
        } else {
          tester.binding.handleAppLifecycleStateChanged(
            gone ? AppLifecycleState.inactive : AppLifecycleState.resumed,
          );
        }
      }

      for (final (bool open, double seconds) in [
        (false, 1),
        (false, 7),
        // The HUD's 5 s run out while the menu is up.
        (true, 7),
      ]) {
        if (open) {
          await _press(tester, dpadUp);
          expect(_timeBar, findsOneWidget);
        }
        away(true);
        await _pumpSeconds(tester, seconds);
        away(false);
        await tester.pumpAndSettle();
        expect(_timeBar, findsNothing);
        expect(ringRect(tester), isNull, reason: 'no ring without the HUD');

        await _press(tester, dpadUp);
        expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
        await _press(tester, menuKey);
        expect(_timeBar, findsNothing);
      }
    });
  }
}

void _m281Tests() {
  test('TvHudLabelFormat joins name and value identically to classic labels', () {
    expect(TvHudLabelFormat.nameOnly.join('切换路线', null), '切换路线');
    expect(TvHudLabelFormat.nameOnly.join('切换路线', 'ignored'), '切换路线');
    expect(
      TvHudLabelFormat.colon.join('画质', '4K'),
      '画质: 4K',
    );
    expect(TvHudLabelFormat.colon.join('画面', '自动'), '画面: 自动');
    expect(TvHudLabelFormat.colon.join('解码格式', null), '解码格式');
    expect(TvHudLabelFormat.colon.join('解码格式', ''), '解码格式');
    expect(TvHudLabelFormat.parens.join('选集', '12'), '选集 (12)');
    expect(TvHudLabelFormat.parens.join('醒目留言', '3'), '醒目留言 (3)');
    expect(TvHudLabelFormat.parens.join('醒目留言', null), '醒目留言');
    expect(TvHudLabelFormat.parens.join('点赞', '长按三连'), '点赞 (长按三连)');

    final action = TvHudAction(
      id: TvHudActionId.quality,
      buttonId: 'quality',
      icon: Icons.hd_rounded,
      name: '画质',
      value: '1080P 高清',
      labelFormat: TvHudLabelFormat.colon,
      onPressed: () {},
    );
    expect(action.name, '画质');
    expect(action.value, '1080P 高清');
    expect(action.labelFormat, TvHudLabelFormat.colon);
    expect(action.label, '画质: 1080P 高清');

    expect(TvHudStyle.classic.id, 'classic');
    expect(TvHudStyle.classic.name, '经典');
    expect(TvHudStyle.classic.arrangement, TvHudArrangement.splitTopBottom);
    expect(TvHudStyle.classic.menuForm, TvHudMenuForm.rightList);
    expect(TvHudStyle.classic.showsOwnFocus, isFalse);
    expect(TvHudStyle.classic.hidesUpstreamThinBar, isFalse);

    const look = TvHudButtonLook(
      name: '选集',
      value: '12',
      labelFormat: TvHudLabelFormat.parens,
      icon: Icons.playlist_play_rounded,
    );
    expect(look.label, '选集 (12)');
  });

  testWidgets(
    'a seek step rebuilds only the time bar and seek display, not the rest '
    'of the open HUD (from M27.4)',
    (tester) async {
      final _ActionScene scene = _ActionScene();
      scene.pl.enableBlock = true;
      scene.pl.showViewPoints = true;
      scene.vdc
        ..dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3])
        ..showDmTrendChart.value = true
        ..segmentProgressList.add(
          const Segment(start: 0.1, end: 0.2, color: Colors.green),
        )
        ..viewPointList.addAll(const [
          ViewPointSegment(end: 0.4, title: '开场', from: 0, to: 120),
          ViewPointSegment(end: 1.0, title: '正片', from: 120, to: 300),
        ]);
      scene.intro
        ..isShowOnlineTotal = true
        ..total.value = '123'
        ..videoDetail.value = VideoDetailData(
          title: '分段测试视频',
          pages: [
            Part(cid: 101, page: 1, part: 'P1'),
            Part(cid: 102, page: 2, part: 'P2'),
          ],
        );
      await scene.pump(tester);
      await _press(tester, dpadUp);
      await tester.pumpAndSettle();

      expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
      expect(find.byKey(TvPlayerHud.seekPreviewKey), findsNothing);

      final List<Key> stationaryKeys = [
        TvPlayerHud.titleKey,
        TvPlayerHud.viewersKey,
        TvPlayerHud.topRightGroupKey,
        TvPlayerHud.bottomGroupKey,
        TvPlayerHud.menuButtonKey,
        TvPlayerHud.timeBarKey,
        TvPlayerHud.dmChartKey,
        TvPlayerHud.segmentMarksKey,
        TvPlayerHud.chapterMarksKey,
        TvHudAction.keyOf('danmakuToggle'),
        TvHudAction.keyOf('danmakuSettings'),
        TvHudAction.keyOf('dmChart'),
        TvHudAction.keyOf('episodes.prev'),
        TvHudAction.keyOf('episodes.next'),
        TvHudAction.keyOf('episodes.list'),
        TvHudAction.keyOf('quality'),
        TvHudAction.keyOf('speed'),
        TvHudAction.keyOf('videoFit'),
      ];

      final Map<Key, Widget> beforeWidgets = {};
      for (final Key key in stationaryKeys) {
        final Finder finder = find.byKey(key);
        expect(finder, findsOneWidget, reason: 'expected $key to be built');
        beforeWidgets[key] = tester.widget(finder);
      }
      final Finder barContainerFinder = find.descendant(
        of: find.byKey(TvPlayerHud.timeBarKey),
        matching: find.byType(AnimatedContainer),
      );
      final Widget barBefore = tester.widget(barContainerFinder);

      void expectUnchanged(String step) {
        for (final Key key in stationaryKeys) {
          expect(
            identical(tester.widget(find.byKey(key)), beforeWidgets[key]),
            isTrue,
            reason: '$key should not rebuild on $step',
          );
        }
      }

      String currentSeekText() => tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(TvPlayerHud.seekPreviewKey),
              matching: find.byType(Text),
            ),
          )
          .data!;

      // First seek step (+10 s).
      await _press(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.byKey(TvPlayerHud.seekPreviewKey), findsOneWidget);
      final String firstText = currentSeekText();
      final Widget barAfterFirst = tester.widget(barContainerFinder);
      expect(identical(barAfterFirst, barBefore), isFalse);
      expectUnchanged('first seek step');

      // Second seek step within 450 ms.
      await tester.pump(const Duration(milliseconds: 200));
      await _press(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump();
      final String secondText = currentSeekText();
      expect(secondText, isNot(firstText));
      final Widget barAfterSecond = tester.widget(barContainerFinder);
      expect(identical(barAfterSecond, barAfterFirst), isFalse);
      expectUnchanged('second seek step');

      // Seek preview clears after 1400 ms idle.
      await tester.pump(const Duration(milliseconds: 1450));
      expect(find.byKey(TvPlayerHud.seekPreviewKey), findsNothing);
      final Widget barAfterClear = tester.widget(barContainerFinder);
      expect(identical(barAfterClear, barAfterSecond), isFalse);
      expectUnchanged('seek preview timeout');
    },
  );
}

void _m274Tests() {
  testWidgets(
    'first seek fires immediately and rapid repeats within 280 ms coalesce '
    'while preview updates every press',
    (tester) async {
      final _ActionScene scene = _ActionScene();
      await scene.pump(tester);

      // t = 0: first seek dispatches immediately (+10 s -> 40 s).
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      expect(_seekText('00:40 / 05:00'), findsOneWidget);

      // t = 100 ms: repeat updates preview to 50 s, does not seek yet.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      expect(_seekText('00:50 / 05:00'), findsOneWidget);

      // t = 200 ms: repeat (3rd step, 2x -> +20 s -> 70 s) updates preview.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      expect(_seekText('01:10 / 05:00'), findsOneWidget);

      // t = 280 ms: coalesce timer fires and dispatches only the last target.
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );

      // Continuing to hold starts the next 280 ms window immediately after
      // the tick, so repeats at t = 300/400/500 ms coalesce until t = 560 ms.
      await tester.pump(const Duration(milliseconds: 20));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(_seekText('01:30 / 05:00'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(_seekText('01:50 / 05:00'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(_seekText('02:20 / 05:00'), findsOneWidget);
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );

      await tester.pump(const Duration(milliseconds: 60));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70, 140],
      );

      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70, 140],
      );
    },
  );

  testWidgets(
    'key release flushes the last target immediately with HUD hidden and open',
    (tester) async {
      final _ActionScene scene = _ActionScene();
      await scene.pump(tester);

      // HUD hidden: Left/Right release flushes immediately before 280 ms.
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      expect(_seekText('01:10 / 05:00'), findsOneWidget);

      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );

      // After idle reset, open HUD and repeat on the time bar.
      await tester.pump(const Duration(seconds: 2));
      scene.pl.seekTargets.clear();
      await _press(tester, dpadUp);
      await tester.pumpAndSettle();
      expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);

      await tester.sendKeyDownEvent(dpadLeft);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadLeft);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [20],
      );
      await tester.sendKeyUpEvent(dpadLeft);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [20, 10],
      );

      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'Pause during a held seek flushes the last target and stays paused '
    '(never calls play)',
    (tester) async {
      final _ActionScene scene = _ActionScene();
      final completer = Completer<void>();
      scene.pl
        ..playerStatus = PlayerStatus.playing
        ..pendingSeekCompleter = completer;
      await scene.pump(tester);

      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );

      // Pause arrives while seek 40 is still in flight and 70 is pending.
      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );
      expect(scene.pl.pauseCount, 1);

      // Both in-flight seeks finish: neither may call play().
      completer.complete();
      await tester.pump();
      expect(scene.pl.playCount, 0);

      // Releasing the key after pausing sends no extra seek or play.
      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );
      expect(scene.pl.playCount, 0);
    },
  );

  testWidgets(
    'PlayPause toggle while playing flushes pending seek without playing after',
    (tester) async {
      final _ActionScene scene = _ActionScene();
      final completer = Completer<void>();
      scene.pl
        ..playerStatus = PlayerStatus.playing
        ..pendingSeekCompleter = completer;
      await scene.pump(tester);

      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 50],
      );
      expect(scene.pl.doubleTapCenterCount, 1);

      // Both in-flight seeks finish: neither may call play() and undo pause.
      completer.complete();
      await tester.pump();
      expect(scene.pl.playCount, 0);

      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
      expect(scene.pl.playCount, 0);
    },
  );

  testWidgets(
    'Play during a held seek flushes the last target and plays',
    (tester) async {
      final _ActionScene scene = _ActionScene();
      scene.pl.playerStatus = PlayerStatus.paused;
      await scene.pump(tester);

      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      expect(scene.pl.playCount, 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );
      expect(scene.pl.playCount, 2);

      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'HUD hide flushes the last pending target on Back and menu key',
    (tester) async {
      final _ActionScene scene = _ActionScene();
      await scene.pump(tester);

      // Hide via Back (Escape).
      await _press(tester, dpadUp);
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(_timeBar, findsNothing);
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );

      // Hide via menu key.
      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
      scene.pl.seekTargets.clear();
      await _press(tester, dpadUp);
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      await tester.sendKeyEvent(menuKey);
      await tester.pump();
      expect(_timeBar, findsNothing);
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 50],
      );

      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'episode/source change drops a pending seek on timer, release, and next '
    'repeat; dispose cancels pending timer cleanly',
    (tester) async {
      final _ActionScene scene = _ActionScene();
      scene.pl
        ..dataSource = NetworkSource(videoSource: 'ep1', audioSource: null)
        ..fakePlayer.playerState.position = const Duration(seconds: 280);
      await scene.pump(tester);

      // Case 1: source changes before coalesce timer fires -> dropped on tick.
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290],
      );
      scene.pl
        ..dataSource = NetworkSource(videoSource: 'ep2', audioSource: null)
        ..fakePlayer.playerState.position = Duration.zero;
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290],
      );

      // Case 2: source changes before KeyUp -> dropped on release.
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290, 10],
      );
      scene.pl
        ..dataSource = NetworkSource(videoSource: 'ep3', audioSource: null)
        ..fakePlayer.playerState.position = Duration.zero;
      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290, 10],
      );

      // Case 3: source changes mid-hold -> next repeat drops old pending seek
      // and seeks the new episode from its own start.
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      scene.pl
        ..dataSource = NetworkSource(videoSource: 'ep4', audioSource: null)
        ..fakePlayer.playerState.position = Duration.zero;
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290, 10, 10, 10],
      );

      // Case 4: dispose while a seek is pending cancels the timer cleanly.
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290, 10, 10, 10],
      );
    },
  );

  testWidgets(
    'Hi-Res FLAC seek to completed end (flushed on release) does not restart '
    'playback',
    (tester) async {
      final _ActionScene scene = _ActionScene();
      scene.pl.fakePlayer.playerState.position = const Duration(seconds: 280);
      await scene.pump(tester);

      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      // First seek (290 s) did not end the video so it resumed.
      expect(scene.pl.playCount, 1);

      // Flushed seek reaches 300 s and the player marks completed = true.
      scene.pl.fakePlayer.playerState.completed = true;
      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290, 300],
      );
      expect(scene.pl.playCount, 1);
      await tester.pump(const Duration(seconds: 2));
    },
  );
}
