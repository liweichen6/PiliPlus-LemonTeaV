// Shared fakes, scenes, key helpers and setup for `tv_player_hud_test.dart`
// and `tv_hud_*_test.dart` (docs/tv/PLAN.md, M27.15).
import 'dart:async';
import 'dart:io';

import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart'
    show
        Segment,
        ViewPointSegment;
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/super_resolution_type.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/user/danmaku_rule.dart';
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
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/data.dart';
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
import 'package:PiliPlus/tv/tv_navigation.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';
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
  int cacheAudioQa = AudioQuality.k192.code;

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
class FakePgcIntroController extends Fake implements PgcIntroController {
  FakePgcIntroController({required this.videoDetailCtr});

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

Widget buildHudTestApp({
  TvHudStyle style = TvHudStyle.classic,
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
          debugStyle: style,
          child: child ?? Container(color: Colors.black),
        ),
      ),
    ),
  );
}

Future<void> pumpHud(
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
    buildHudTestApp(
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


void setUpHudTestEnvironment() {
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

}

/// The remote's menu key, which opens and closes the HUD.
const LogicalKeyboardKey menuKey = LogicalKeyboardKey.contextMenu;

/// The HUD's time bar; present while the full HUD is open over a video.
final Finder hudTimeBar = find.byKey(TvPlayerHud.timeBarKey);

/// The time bar's play/pause status icon.
Finder hudTimeBarIcon(IconData icon) =>
    find.descendant(of: hudTimeBar, matching: find.byIcon(icon));

/// The seek preview's time text.
Finder hudSeekText(String text) => find.descendant(
  of: find.byKey(TvPlayerHud.seekPreviewKey),
  matching: find.text(text),
);

Finder hudSeekIcon(IconData icon) => find.descendant(
  of: find.byKey(TvPlayerHud.seekPreviewKey),
  matching: find.byIcon(icon),
);

/// Whether the primary focus node lives inside the widget with [key].
bool hudFocusOn(Key key) {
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
Finder hudTextIn(Key key, String text) =>
    find.descendant(of: find.byKey(key), matching: find.text(text));

/// The open TV option list (倍速, 画面比例, 选集, 字幕 and the rest).
final Finder hudOptionList = find.byKey(TvPlayerHud.optionListKey);

/// The option list's row at [index].
Finder hudOptionRow(int index) => find.byKey(TvPlayerHud.optionItemKey(index));

/// Expects the option list's row at [index] to be labelled [label].
void hudExpectOption(int index, String label) => expect(
  find.descendant(of: hudOptionRow(index), matching: find.text(label)),
  findsOneWidget,
  reason: 'option row $index',
);


/// Upstream's header panels, recorded. Each opens a small `PublishRoute`
/// through upstream's `PageUtils.showVideoBottomSheet`, as the real ones do,
/// so the HUD's focus hand-off around a panel is exercised.
class FakeHeaderPanels implements TvHudHeaderPanels {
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

class FakeUpstream implements TvHudUpstream {
  FakeUpstream({this.header});

  /// `null`: upstream's header isn't mounted.
  FakeHeaderPanels? header;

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

class FakeDanmakuController extends Fake
    implements DanmakuController<DanmakuExtra> {}

/// A fullscreen HUD over a UGC video in a three-part list, with upstream's
/// header mounted unless [header] is false.
class ActionScene {
  ActionScene({bool header = true}) {
    vdc = FakeVideoDetailController(plPlayerController: pl);
    intro = FakeUgcIntroController(videoDetailCtr: vdc);
    upstream = FakeUpstream(header: header ? FakeHeaderPanels() : null);
  }

  final FakePlPlayerController pl = FakePlPlayerController()
    ..isFullScreen.value = true;
  late final FakeVideoDetailController vdc;
  late final FakeUgcIntroController intro;
  late final FakeUpstream upstream;
  bool withIntro = true;
  VoidCallback? onRefresh;
  ValueGetter<bool>? onSkipSegment;
  VoidCallback? onSendDanmaku;
  LiveRoomController? liveRoom;
  Widget? child;

  FakeHeaderPanels get header => upstream.header!;

  Future<TvHudActionSource> pump(WidgetTester tester) async {
    await pumpHud(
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

List<String> hudIds(TvHudActionSource source, TvHudActionId id) => [
  for (final TvHudAction a in source.resolveAction(id)) a.buttonId,
];

TvHudAction hudOne(TvHudActionSource source, TvHudActionId id) {
  final List<TvHudAction> actions = source.resolveAction(id);
  expect(actions, hasLength(1), reason: '$id resolves to one button');
  return actions.single;
}

/// Whether primary focus is on a control (not just a scope) inside the route
/// that shows [text].
bool hudFocusInsideRouteOf(String text) {
  final FocusNode? node = FocusManager.instance.primaryFocus;
  if (node == null || node is FocusScopeNode) return false;
  final BuildContext? focus = node.context;
  if (focus == null) return false;
  final Element textElement = find.text(text).evaluate().first;
  return ModalRoute.of(focus) == ModalRoute.of(textElement);
}


/// Saves [groups] as the editor does. The test box is in memory, and Hive
/// updates it at once, so the write needn't be awaited inside the fake clock.
void hudSaveGroups(TvHudGroups groups) =>
    unawaited(groups.save(GStorage.setting));

/// The saved lists, read straight from the settings box.
List<Object?> hudSavedIds(String key) =>
    (GStorage.setting.get(key) as List?)?.toList() ?? const ['(nothing)'];

/// Focuses the HUD control with [key] (a pill, or an editor button).
Future<void> hudFocusKey(WidgetTester tester, Key key) async {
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

Future<void> hudPress(WidgetTester tester, LogicalKeyboardKey key) async {
  if (key == dpadBack) {
    await tester.binding.handlePopRoute();
  } else {
    await tester.sendKeyEvent(key);
  }
  await tester.pumpAndSettle();
}

/// The ids of the buttons drawn inside [group], left to right.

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
List<live_stream.Stream> hudLiveStreams() => [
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

/// A fullscreen HUD in a live room with [hudLiveStreams] loaded.
ActionScene hudLiveScene({bool fullScreen = true}) {
  final ActionScene scene = ActionScene()
    ..withIntro = false
    ..liveRoom = (FakeLiveRoomController()..streams = hudLiveStreams());
  scene.pl
    ..isLive = true
    ..isFullScreen.value = fullScreen;
  return scene;
}

FakeLiveRoomController hudLiveOf(ActionScene scene) =>
    scene.liveRoom! as FakeLiveRoomController;


/// The test key maps have no physical key for Back; the HUD only reads the
/// logical one.
const PhysicalKeyboardKey hudBackPhysical = PhysicalKeyboardKey.escape;

/// Upstream's pop entry on the video and live pages, as a [PopScope] under
/// the HUD: it can pop in split view, and on a refused pop it leaves
/// fullscreen, or in split view leaves the page
/// (`PlPlayerController.onPopInvokedWithResult`).
class UpstreamPopEntry {
  UpstreamPopEntry(this.pl);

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


const MethodChannel hudExoChannel = TvExoPlayer.channel;

/// A bridge that answers everything and records what it was sent.
List<MethodCall> hudMockExoBridge() {
  final List<MethodCall> calls = [];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(hudExoChannel, (call) async {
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
        .setMockMethodCallHandler(hudExoChannel, null),
  );
  return calls;
}

Future<TvExoPlayer> hudExoOn(ActionScene scene) async {
  final TvExoPlayer exo = await TvExoPlayer.create(isLive: () => false);
  scene.pl.exoPlayer = exo;
  return exo;
}

Map<String, Object?> hudExoVideo(int id, String codecs, int w, int h) => {
  'id': id,
  'base_url': 'https://cdn/$id-$codecs.m4s',
  'codecs': codecs,
  'width': w,
  'height': h,
  'frame_rate': '60',
};

/// 8K (HEVC past the decoder's size), 4K (HEVC past its level, AVC plays),
/// 1080P60 and 1080P (AVC), with the bridge's answers applied.
play_url.PlayUrlModel hudExoData() {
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
        hudExoVideo(127, 'hev1.2.4.L183.90', 7680, 4320),
        hudExoVideo(120, 'hev1.1.6.L156.90', 3840, 2160),
        hudExoVideo(120, 'avc1.640033', 3840, 2160),
        hudExoVideo(116, 'avc1.640032', 1920, 1080),
        hudExoVideo(80, 'avc1.640032', 1920, 1080),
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


/// Whether the option list's row at [index] is built and wholly inside the
/// list's viewport.
bool hudRowInView(WidgetTester tester, int index) {
  if (hudOptionRow(index).evaluate().isEmpty) return false;
  final Rect list = tester.getRect(
    find.descendant(of: hudOptionList, matching: find.byType(ListView)),
  );
  final Rect row = tester.getRect(hudOptionRow(index));
  return row.top >= list.top - 0.5 && row.bottom <= list.bottom + 0.5;
}

/// The texts in the option list's row at [index], title first.
List<String> hudRowTexts(WidgetTester tester, int index) => [
  for (final Text t in tester.widgetList<Text>(
    find.descendant(of: hudOptionRow(index), matching: find.byType(Text)),
  ))
    t.data!,
];


/// Upstream's early key handler counter shared with `tv_hud_exo_test.dart`.
int hudUpstreamEscapes = 0;
