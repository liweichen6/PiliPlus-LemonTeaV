import 'package:PiliPlus/common/widgets/color_palette.dart';
import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart'
    show Segment, SegmentProgressBar, ViewPointSegment;
import 'package:PiliPlus/models/common/theme/theme_color_type.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/user/danmaku_rule.dart';
import 'package:PiliPlus/models/video/play/url.dart' as play_url;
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
import 'package:PiliPlus/models_new/media_list/media_list.dart';
import 'package:PiliPlus/models_new/video/video_detail/data.dart';
import 'package:PiliPlus/models_new/video/video_detail/page.dart';
import 'package:PiliPlus/models_new/video/video_play_info/subtitle.dart';
import 'package:PiliPlus/pages/danmaku/danmaku_model.dart';
import 'package:PiliPlus/pages/live_room/controller.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/controller.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_source.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_repeat.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_status.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_hud_color_tile.dart';
import 'package:PiliPlus/tv/tv_navigation.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide Subtitle;

// Tests for `M28.2` (**A 无界** TV player HUD style, `HUD_STYLES.md` §4 & §8)
// and shared arrangement checks across both `classic` (`splitTopBottom`) and
// `cinema` (`allAtBottom`).

class _FakePlayerState extends Fake implements PlayerState {
  @override
  Duration position = const Duration(seconds: 371);

  @override
  Duration duration = const Duration(seconds: 1192);

  @override
  bool completed = false;
}

class _FakePlayer extends Fake implements Player {
  final _FakePlayerState playerState = _FakePlayerState();

  @override
  PlayerState get state => playerState;
}

class _FakePlPlayerController extends Fake implements PlPlayerController {
  final _FakePlayer fakePlayer = _FakePlayer();
  Player? exoPlayer;

  @override
  Player? get videoPlayerController => exoPlayer ?? fakePlayer;

  @override
  final RxBool isFullScreen = true.obs;

  @override
  final RxBool showControls = false.obs;

  @override
  bool isLive = false;

  @override
  bool isPipMode = false;

  @override
  bool isAnim = false;

  @override
  Duration fastForBackwardDuration = const Duration(seconds: 10);

  @override
  final RxInt duration = 1192.obs;

  @override
  final RxInt position = 371.obs;

  @override
  final RxInt buffered = 490.obs;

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
  void toggleVideoFit(VideoFitType fit) => videoFit.value = fit;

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

  @override
  bool get isFileSource => false;

  @override
  DataSource dataSource = NetworkSource(videoSource: 'v', audioSource: null);

  @override
  bool showDmChart = true;

  @override
  bool showViewPoints = true;

  @override
  bool enableBlock = true;

  @override
  bool darkVideoPage = false;

  @override
  bool tripling = false;

  @override
  final RxBool longPressStatus = false.obs;

  @override
  Future<void> setLongPressStatus(bool status) async {
    longPressStatus.value = status;
  }

  @override
  PlayRepeat playRepeat = PlayRepeat.pause;

  @override
  void setPlayRepeat(PlayRepeat type) => playRepeat = type;

  @override
  int subtitlePaddingB = 30;

  int subtitleStyleUpdateCount = 0;

  @override
  void updateSubtitleStyle() {
    subtitleStyleUpdateCount++;
  }

  @override
  RuleFilter filters = RuleFilter.empty();

  final Set<ValueChanged<PlayerStatus>> _statusListeners = {};

  @override
  void addStatusLister(ValueChanged<PlayerStatus> listener) {
    _statusListeners.add(listener);
  }

  @override
  void removeStatusLister(ValueChanged<PlayerStatus> listener) {
    _statusListeners.remove(listener);
  }

  int doubleTapCount = 0;
  @override
  Future<void> onDoubleTapCenter() async => doubleTapCount++;

  @override
  Future<void> play({bool repeat = false, bool hideControls = true}) async {}

  @override
  Future<void> pause({bool notify = true, bool isInterrupt = false}) async {}

  final List<Duration> seekTargets = [];
  @override
  Future<void> seekTo(Duration position) async => seekTargets.add(position);

  @override
  Future<void> triggerFullScreen({
    bool status = false,
    bool isManualFS = false,
    bool inAppFullScreen = false,
    DeviceOrientation? orientation,
  }) async {
    isFullScreen.value = status;
  }
}

class _FakeVideoDetailController extends Fake implements VideoDetailController {
  _FakeVideoDetailController({required this.plPlayerController});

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
  List<VideoDecodeFormatType> preferCodecs = const [VideoDecodeFormatType.AVC];

  @override
  VideoDecodeFormatType currentDecodeFormats = VideoDecodeFormatType.AVC;

  @override
  final RxList<Subtitle> subtitles = RxList<Subtitle>();

  @override
  final RxInt vttSubtitlesIndex = 0.obs;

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
  final RxList<ViewPointSegment> viewPointList = <ViewPointSegment>[].obs;

  @override
  final RxList<Segment> segmentProgressList = <Segment>[].obs;

  @override
  final RxBool showVP = true.obs;

  @override
  final List<Object> listData = [];

  @override
  play_url.PlayUrlModel data = play_url.PlayUrlModel(
    dash: play_url.Dash(video: const []),
  );

  @override
  final RxBool showSteinEdgeInfo = false.obs;

  @override
  final RxList<MediaListItemModel> mediaList = <MediaListItemModel>[].obs;
}

class _FakeUgcIntroController extends Fake implements UgcIntroController {
  _FakeUgcIntroController({
    required this.videoDetailCtr,
    required this.title,
    int pageCount = 3,
  }) : videoDetail = VideoDetailData(
         title: title,
         pages: [
           for (int i = 0; i < pageCount; i++)
             Part(cid: 1001 + i, page: i + 1, part: 'P${i + 1} 章节'),
         ],
       ).obs;

  @override
  final VideoDetailController videoDetailCtr;

  final String title;

  @override
  String bvid = 'BV1M28CINEMA';

  @override
  final Rx<VideoDetailData> videoDetail;

  @override
  bool get isShowOnlineTotal => true;

  @override
  final RxString total = '1.2万'.obs;

  @override
  final RxBool hasLike = false.obs;

  @override
  bool get hasCoin => false;

  @override
  final RxBool hasFav = false.obs;

  @override
  final RxBool hasLater = false.obs;

  @override
  Animation<double> get tripleAnimation => kAlwaysDismissedAnimation;
}

class _FakeLiveRoomController extends Fake implements LiveRoomController {
  @override
  List<live_stream.Stream> get stream => [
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
              urlInfo: [UrlInfo(host: 'https://cn-a.bilivideo.com', extra: '')],
            ),
          ],
        ),
      ],
    ),
  ];

  @override
  int streamIndex = 0;
  @override
  int formatIndex = 0;
  @override
  int codecIndex = 0;
  @override
  int liveUrlIndex = 0;
  @override
  List<LiveQuality> acceptQnList = const [LiveQuality.origin];
  @override
  final Rxn<LiveQuality> currentQn = Rxn<LiveQuality>(LiveQuality.origin);
  @override
  bool isMainLogin = true;
  @override
  int roomId = 42;
  @override
  bool showSuperChat = false;
  @override
  PageController? pageController;
  @override
  final RxInt pageIndex = 0.obs;
  @override
  final RxList<SuperChatItem> superChatMsg = <SuperChatItem>[].obs;
  @override
  final Rxn<SuperChatItem> fsSC = Rxn<SuperChatItem>();
  @override
  final RxString title = '【4K】城市夜骑，陪你下班回家'.obs;
  @override
  final Rxn<RoomInfoH5Data> roomInfoH5 = Rxn<RoomInfoH5Data>(
    RoomInfoH5Data(
      anchorInfo: AnchorInfo(baseInfo: BaseInfo(uname: '夜骑阿明')),
    ),
  );
  @override
  final RxnString watchedShow = RxnString('1.2万人看过');
  @override
  final RxnString onlineCount = RxnString('356');
}

class _FakeHeaderPanels implements TvHudHeaderPanels {
  @override
  void showSetVideoQa() {}
  @override
  void showSetAudioQa() {}
  @override
  void showSetDecodeFormats() {}
  @override
  void showSetSubtitle() {}
  @override
  void showDanmakuPool() {}
  @override
  void showSettingSheet() {}
}

class _FakeUpstream implements TvHudUpstream {
  @override
  TvHudHeaderPanels? headerOf(VideoDetailController ctr) => _FakeHeaderPanels();
  @override
  void showPlayerInfo(BuildContext context, Player player) {}
  @override
  Future<void> showPlayerVolume(BuildContext context, Player player) async {}
  @override
  void showShutdownTimer(
    BuildContext context, {
    required bool isFullScreen,
    required bool isLive,
  }) {}
  @override
  void showViewPoints(BuildContext context, VideoDetailController ctr) {}
  @override
  void openLiveDmBlock(LiveRoomController ctr) {}
}

class _CinemaScene {
  _CinemaScene({
    this.title = '四颗旗舰芯片横评：A20 Pro、天玑 9600 Pro、玄戒 O3、骁龙 8EE6',
    this.live = false,
    this.style = TvHudStyle.cinema,
    this.useSavedStyle = false,
    bool withChaptersAndSegments = true,
    bool withTranslate = false,
    int pageCount = 3,
  }) {
    pl = _FakePlPlayerController()..isLive = live;
    if (live) {
      liveCtr = _FakeLiveRoomController();
    } else {
      vdc = _FakeVideoDetailController(plPlayerController: pl);
      if (withChaptersAndSegments) {
        vdc!.dmTrend.value = const Success<List<double>>([
          0.1,
          0.4,
          0.8,
          0.6,
          0.2,
          0.9,
          0.5,
          0.3,
        ]);
        vdc!.viewPointList.addAll(const [
          ViewPointSegment(end: 0.25, title: '开场', from: 0, to: 298),
          ViewPointSegment(end: 0.55, title: '能效测试', from: 298, to: 655),
          ViewPointSegment(end: 1.0, title: '总结', from: 655, to: 1192),
        ]);
        vdc!.segmentProgressList.addAll(const [
          Segment(start: 0.0, end: 0.04, color: Color(0xFF00FFFF)),
          Segment(start: 0.42, end: 0.49, color: Color(0xFF00D400)),
        ]);
      }
      if (withTranslate) {
        vdc!.languages.value = [
          play_url.LanguageItem(lang: 'en', title: '英语'),
        ];
        vdc!.currLang.value = 'zh';
        vdc!.subtitles.add(Subtitle(id: 1, lanDoc: '中文', lan: 'zh'));
      }
      intro = _FakeUgcIntroController(
        videoDetailCtr: vdc!,
        title: title,
        pageCount: pageCount,
      );
    }
  }

  final String title;
  final bool live;
  final TvHudStyle? style;
  final bool useSavedStyle;

  late final _FakePlPlayerController pl;
  _FakeVideoDetailController? vdc;
  _FakeUgcIntroController? intro;
  _FakeLiveRoomController? liveCtr;

  Future<void> pump(
    WidgetTester tester, {
    double textScale = 1.0,
    Size size = const Size(960, 540),
  }) async {
    TvPlatform.setTvModeForTesting(true);
    addTearDown(() => TvPlatform.setTvModeForTesting(false));
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      GetMaterialApp(
        theme: ThemeData.dark(),
        navigatorObservers: [FlutterSmartDialog.observer],
        builder: FlutterSmartDialog.init(
          builder: (_, Widget? child) => MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(textScale),
            ),
            child: TvNavigation(child: child!),
          ),
        ),
        home: Scaffold(
          backgroundColor: Colors.black,
          body: TvPlayerHud(
            plPlayerController: pl,
            introController: intro,
            onSendDanmaku: () {},
            debugUpstream: _FakeUpstream(),
            debugLiveRoom: liveCtr,
            debugStyle: useSavedStyle ? null : style,
            onRefresh: () {},
            child: const SizedBox.expand(
              child: ColoredBox(color: Colors.black),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
}

bool _focusOn(Key key) {
  final FocusNode? primary = FocusManager.instance.primaryFocus;
  final BuildContext? ctx = primary?.context;
  if (ctx == null) return false;
  bool found = false;
  if (ctx.widget.key == key) return true;
  ctx.visitAncestorElements((Element el) {
    if (el.widget.key == key) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

dynamic _ringPainter(WidgetTester tester) {
  final Finder ring = find
      .descendant(
        of: find.byType(TvNavigation),
        matching: find.byType(CustomPaint),
      )
      .last;
  return tester.widget<CustomPaint>(ring).painter!;
}

/// Checks every rendered text inside [root] stays outside the outer 5% safe
/// margin (`48 px` sides, `27 px` top/bottom) of a `960×540` TV screen.
void _expectInsideSafeZone(WidgetTester tester, Finder root, String label) {
  const double side = 48.0;
  const double vert = 27.0;
  const double w = 960.0;
  const double h = 540.0;
  final Finder texts = find.descendant(
    of: root,
    matching: find.byType(RichText),
  );
  for (final Element el in texts.evaluate()) {
    final RenderObject? ro = el.renderObject;
    if (ro is! RenderBox || !ro.hasSize || ro.size.isEmpty) continue;
    final Rect r = ro.localToGlobal(Offset.zero) & ro.size;
    // Ignore widgets scrolled wholly out of view inside a scroll container, and
    // clip partially scrolled children to their enclosing vertical Scrollable.
    Rect visibleRect = r;
    bool insideHorizScroll = false;
    el.visitAncestorElements((Element anc) {
      if (anc.widget is SingleChildScrollView) {
        final scroll = anc.widget as SingleChildScrollView;
        final RenderObject? sro = anc.renderObject;
        if (sro is RenderBox && sro.hasSize) {
          final Rect clip = sro.localToGlobal(Offset.zero) & sro.size;
          visibleRect = visibleRect.intersect(clip);
        }
        if (scroll.scrollDirection == Axis.horizontal) {
          insideHorizScroll = true;
        }
      }
      return true;
    });
    if (visibleRect.isEmpty ||
        visibleRect.bottom <= 0 ||
        visibleRect.top >= h ||
        visibleRect.right <= 0 ||
        visibleRect.left >= w) {
      continue;
    }
    if (!insideHorizScroll) {
      expect(
        visibleRect.left,
        greaterThanOrEqualTo(side - 0.5),
        reason:
            '$label text left=${visibleRect.left} inside 48px safe zone: '
            '${el.widget}',
      );
      expect(
        visibleRect.right,
        lessThanOrEqualTo(w - side + 0.5),
        reason:
            '$label text right=${visibleRect.right} inside 48px safe zone: '
            '${el.widget}',
      );
    }
    expect(
      visibleRect.top,
      greaterThanOrEqualTo(vert - 0.5),
      reason:
          '$label text top=${visibleRect.top} inside 27px safe zone: '
          '${el.widget}',
    );
    expect(
      visibleRect.bottom,
      lessThanOrEqualTo(h - vert + 0.5),
      reason:
          '$label text bottom=${visibleRect.bottom} inside 27px safe zone: '
          '${el.widget}',
    );
  }
}

void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox<dynamic>(
      'setting',
      bytes: Uint8List(0),
    );
  });

  setUp(() async {
    await GStorage.setting.clear();
  });

  group('TvHudStyle persistence and lookup (M28.2, M28.3)', () {
    test('byId falls back to cinema for null and unknown values', () {
      expect(TvHudStyle.byId('cinema'), TvHudStyle.cinema);
      expect(TvHudStyle.byId('classic'), TvHudStyle.classic);
      expect(TvHudStyle.byId(null), TvHudStyle.cinema);
      expect(TvHudStyle.byId('unknown_style'), TvHudStyle.cinema);
    });

    test('load reads tvHudStyle from settings box', () async {
      expect(TvHudStyle.load(), TvHudStyle.cinema);
      await GStorage.setting.put(TvHudStyle.styleKey, 'classic');
      expect(TvHudStyle.load(), TvHudStyle.classic);
      await GStorage.setting.put(TvHudStyle.styleKey, 'bogus');
      expect(TvHudStyle.load(), TvHudStyle.cinema);
    });
  });

  for (final TvHudStyle style in TvHudStyle.values) {
    group('shared behavior (${style.id} / ${style.arrangement.name})', () {
      testWidgets('first focus is time bar; menu opens/closes; Back hides HUD', (
        tester,
      ) async {
        final scene = _CinemaScene(style: style);
        await scene.pump(tester);

        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        expect(find.byKey(TvPlayerHud.timeBarKey), findsOneWidget);
        expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);

        // Ring visibility tracks `style.showsOwnFocus`.
        expect(_ringPainter(tester).visible, equals(!style.showsOwnFocus));
        expect(_ringPainter(tester).rect, isNotNull);

        // Open `⋮` menu and close with Back.
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();
        expect(find.byKey(TvPlayerHud.menuPanelKey), findsOneWidget);
        expect(_ringPainter(tester).visible, equals(!style.showsOwnFocus));

        await _press(tester, LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        await tester.pump();
        expect(find.byKey(TvPlayerHud.menuPanelKey), findsNothing);
        // Back from `⋮` closes the menu and keeps the HUD open.
        expect(find.byKey(TvPlayerHud.timeBarKey), findsOneWidget);
        expect(_focusOn(TvPlayerHud.menuButtonKey), isTrue);

        // Back hides HUD without leaving page.
        await _press(tester, LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byKey(TvPlayerHud.timeBarKey), findsNothing);
      });

      testWidgets('live room focuses first bottom button, or ⋮ when empty', (
        tester,
      ) async {
        final scene = _CinemaScene(live: true, style: style);
        await scene.pump(tester);

        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(find.byKey(TvPlayerHud.timeBarKey), findsNothing);
        expect(_focusOn(TvHudAction.keyOf('reload')), isTrue);

        // Empty bottom row -> focus falls on ⋮.
        await _press(tester, LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        await const TvHudGroups(
          topRight: [],
          bottom: [],
          showLabels: true,
          live: true,
        ).save(GStorage.setting);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.menuButtonKey), isTrue);
      });
    });
  }

  group('监看 (M28.4)', () {
    test('style and colour tile agree on the saved name and warm focus', () {
      expect(TvHudStyle.byId('timeline'), TvHudStyle.timeline);
      expect(tvHudStyleNameFor('timeline'), '监看');
      expect(
        TvHudColorResolver.previewAccentFor(
          styleId: 'timeline',
          mode: TvHudColorMode.styleDefault,
        ),
        TvHudColorResolver.timelineAccent,
      );
    });

    testWidgets('监看 leaves even gutters between rounded controls', (
      tester,
    ) async {
      final scene = _CinemaScene(style: TvHudStyle.timeline);
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      final controls = find.descendant(
        of: find.byKey(TvPlayerHud.bottomGroupKey),
        matching: find.byWidgetPredicate(
          (w) => w is Container && w.decoration is BoxDecoration,
        ),
      );
      expect(controls.evaluate().length, greaterThan(1));
      for (var i = 0; i < controls.evaluate().length; ++i) {
        final cell = tester.widget<Container>(controls.at(i));
        final decoration = cell.decoration! as BoxDecoration;
        expect(
          decoration.border,
          Border.all(color: const Color(0xFF273042), width: 1.0),
        );
        expect(decoration.borderRadius, isNotNull);
        if (i > 0) {
          expect(
            tester.getRect(controls.at(i)).left -
                tester.getRect(controls.at(i - 1)).right,
            closeTo(6, .01),
          );
        }
      }
    });

    testWidgets(
      'readout updates while the resting bar and chapter stay visible',
      (tester) async {
        final scene = _CinemaScene(style: TvHudStyle.timeline);
        final exo = _FakeExoPassthroughPlayer();
        scene.pl.exoPlayer = exo;
        scene.vdc!.currentAudioQa = AudioQuality.k192;
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(find.text('HEVC · 4K · 45 fps · SDR · 192K'), findsOneWidget);
        expect(find.text('能效测试'), findsOneWidget);
        expect(find.byKey(TvPlayerHud.seekPreviewKey), findsNothing);
        expect(tester.getSize(find.byKey(TvPlayerHud.dmChartKey)).height, 60);
        expect(
          tester.getSize(find.byKey(TvPlayerHud.segmentMarksKey)).height,
          7,
        );
        final marks = find.descendant(
          of: find.byKey(TvPlayerHud.segmentMarksKey),
          matching: find.byType(SegmentProgressBar),
        );
        expect(tester.getSize(marks).height, 2);
        expect(
          tester.getBottomRight(marks),
          tester.getBottomRight(find.byKey(TvPlayerHud.chapterMarksKey)),
        );
        final title = tester.widget(find.byKey(TvPlayerHud.titleKey));
        exo.facts.setVideo({
          'codecs': 'dvhe.08.07',
          'height': 2160,
          'frameRate': 59.9,
          'hdr': 'dolbyVision',
        });
        await tester.pump();
        expect(find.text('HEVC · 4K · 59.9 fps · DV · 192K'), findsOneWidget);
        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();
        final flag = find.byKey(TvPlayerHud.seekPreviewKey);
        expect(tester.widget<Container>(flag).color, const Color(0xFFFFD166));
        expect(find.text('+10 秒'), findsOneWidget);
        expect(tester.widget(find.byKey(TvPlayerHud.titleKey)), same(title));
        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets('倍速 uses three columns and keeps D-pad selection', (
      tester,
    ) async {
      final scene = _CinemaScene(style: TvHudStyle.timeline);
      await scene.pump(tester, textScale: 1.6);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvHudAction.keyOf('speed')));
      await tester.pumpAndSettle();
      double top(int i) =>
          tester.getTopLeft(find.byKey(TvPlayerHud.optionItemKey(i))).dy;
      expect(top(2), top(0));
      expect(top(3), greaterThan(top(2)));
      await _press(tester, LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(_focusOn(TvPlayerHud.optionItemKey(5)), isTrue);
      await _press(tester, LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(scene.pl.playbackSpeed, 2);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    });

    testWidgets('按钮在进度条上方 halves the curve below icon-only buttons', (
      tester,
    ) async {
      await const TvHudGroups(
        topRight: [],
        bottom: [TvHudActionId.speed, TvHudActionId.videoFit],
        showLabels: false,
        buttonsAboveBar: true,
      ).save(GStorage.setting);
      final scene = _CinemaScene(style: TvHudStyle.timeline);
      await scene.pump(tester, textScale: 1.6);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      final curve = tester.getRect(find.byKey(TvPlayerHud.dmChartKey));
      expect(curve.height, 30);
      await _press(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(
        tester.getBottomLeft(find.byKey(TvPlayerHud.seekPreviewKey)).dy,
        lessThan(tester.getTopLeft(find.byKey(TvPlayerHud.titleKey)).dy),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(
        tester.getBottomLeft(find.byKey(TvPlayerHud.bottomGroupKey)).dy,
        lessThan(curve.top),
      );
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(_focusOn(TvPlayerHud.timeBarKey), isFalse);
    });
  });

  group('A 无界 layout and behavior (M28.2)', () {
    testWidgets('allAtBottom places title above time bar and buttons below', (
      tester,
    ) async {
      final scene = _CinemaScene();
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();

      final Rect titleRect = tester.getRect(find.byKey(TvPlayerHud.titleKey));
      final Rect barRect = tester.getRect(find.byKey(TvPlayerHud.timeBarKey));
      final Rect bottomRect = tester.getRect(
        find.byKey(TvPlayerHud.bottomGroupKey),
      );
      expect(titleRect.top, greaterThan(200));
      expect(titleRect.bottom, lessThanOrEqualTo(barRect.top));
      expect(barRect.bottom, lessThanOrEqualTo(bottomRect.top));
    });

    testWidgets('A13 resting-focused vs actively-seeking states', (
      tester,
    ) async {
      final scene = _CinemaScene();
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();

      // Resting focused: title visible, buttons full opacity, no seek pill.
      expect(_focusOn(TvPlayerHud.timeBarKey), isTrue);
      expect(find.byKey(TvPlayerHud.seekPreviewKey), findsNothing);
      final titleOpacityBefore = tester
          .widget<AnimatedOpacity>(
            find
                .ancestor(
                  of: find.byKey(TvPlayerHud.titleKey),
                  matching: find.byType(AnimatedOpacity),
                )
                .first,
          )
          .opacity;
      expect(titleOpacityBefore, 1.0);
      final bottomOpacityBefore = tester
          .widget<AnimatedOpacity>(
            find
                .ancestor(
                  of: find.byKey(TvPlayerHud.bottomGroupKey),
                  matching: find.byType(AnimatedOpacity),
                )
                .first,
          )
          .opacity;
      expect(bottomOpacityBefore, 1.0);

      // Seek +10s: title hides, buttons dim to 0.5, single white seek pill
      // appears with delta +10 秒 and active chapter name (`能效测试`).
      final Widget titleWidgetBefore = tester.widget(
        find.byKey(TvPlayerHud.titleKey),
      );
      final Widget bottomWidgetBefore = tester.widget(
        find.byKey(TvPlayerHud.bottomGroupKey),
      );

      await _press(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.byKey(TvPlayerHud.seekPreviewKey), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(TvPlayerHud.seekPreviewKey),
          matching: find.textContaining('+10 秒'),
        ),
        findsOneWidget,
      );
      expect(find.text('能效测试'), findsOneWidget);

      // Second step updates delta cumulatively without rebuilding head/buttons.
      await _press(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(TvPlayerHud.seekPreviewKey),
          matching: find.textContaining('+20 秒'),
        ),
        findsOneWidget,
      );
      expect(
        identical(
          tester.widget(find.byKey(TvPlayerHud.titleKey)),
          titleWidgetBefore,
        ),
        isTrue,
      );
      expect(
        identical(
          tester.widget(find.byKey(TvPlayerHud.bottomGroupKey)),
          bottomWidgetBefore,
        ),
        isTrue,
      );

      final titleOpacitySeeking = tester
          .widget<AnimatedOpacity>(
            find
                .ancestor(
                  of: find.byKey(TvPlayerHud.titleKey),
                  matching: find.byType(AnimatedOpacity),
                )
                .first,
          )
          .opacity;
      expect(titleOpacitySeeking, 0.0);
      final bottomOpacitySeeking = tester
          .widget<AnimatedOpacity>(
            find
                .ancestor(
                  of: find.byKey(TvPlayerHud.bottomGroupKey),
                  matching: find.byType(AnimatedOpacity),
                )
                .first,
          )
          .opacity;
      expect(bottomOpacitySeeking, 0.5);

      // Seek pill stays inside 48 px horizontal safe margins.
      final Rect pillRect = tester.getRect(
        find.byKey(TvPlayerHud.seekPreviewKey),
      );
      expect(pillRect.left, greaterThanOrEqualTo(48.0));
      expect(pillRect.right, lessThanOrEqualTo(960.0 - 48.0));

      // Clear seek timeout before teardown.
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('seek pill clamps inside 48px safe margins at 0:00 and end', (
      tester,
    ) async {
      final scene = _CinemaScene();
      scene.pl.fakePlayer.playerState.position = Duration.zero;
      scene.pl.position.value = 0;
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();

      await _press(tester, LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      final Rect startPill = tester.getRect(
        find.byKey(TvPlayerHud.seekPreviewKey),
      );
      expect(startPill.left, greaterThanOrEqualTo(48.0 - 0.5));

      scene.pl.fakePlayer.playerState.position = const Duration(seconds: 1192);
      await tester.pump(const Duration(seconds: 2));
      await _press(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump();
      final Rect endPill = tester.getRect(
        find.byKey(TvPlayerHud.seekPreviewKey),
      );
      expect(endPill.right, lessThanOrEqualTo(960.0 - 48.0 + 0.5));
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('质感 tints the focused curve and buffer with the played ink', (
      tester,
    ) async {
      final scene = _CinemaScene(style: TvHudStyle.dock);
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      final layers = find.descendant(
        of: find.byKey(TvPlayerHud.timeBarKey),
        matching: find.byType(ColoredBox),
      );
      final ink = tester.widget<ColoredBox>(layers.last).color;
      final buffer = tester.widget<ColoredBox>(layers.at(1)).color;
      expect(buffer, ink.withValues(alpha: .45));
      expect(
        find.byKey(TvPlayerHud.dmChartKey),
        paints..path(color: ink.withValues(alpha: .2)),
      );
    });

    for (final style in [TvHudStyle.cinema, TvHudStyle.islands, TvHudStyle.dock]) {
      testWidgets('${style.name} 高能进度条 meets the rail with and without focus', (tester) async {
        final scene = _CinemaScene(style: style);
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        final chart = find.byKey(TvPlayerHud.dmChartKey);
        final rail = find.byKey(TvPlayerHud.segmentMarksKey);
        final center = tester.getCenter(rail);
        expect(tester.getBottomLeft(chart).dy, tester.getTopLeft(rail).dy);
        final marks = find.descendant(
          of: rail,
          matching: find.byType(SegmentProgressBar),
        );
        expect(tester.getSize(marks).height, 2);
        expect(tester.getBottomRight(marks), tester.getBottomRight(rail));
        await _press(tester, LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.timeBarKey), isFalse);
        expect(tester.getCenter(rail), center);
        expect(tester.getSize(marks).height, 1.5);
        expect(tester.getBottomRight(marks), tester.getBottomRight(rail));
        expect(tester.getBottomLeft(chart).dy, tester.getTopLeft(rail).dy);
      });
    }

    testWidgets('SponsorBlock segments sit on the time bar track itself', (
      tester,
    ) async {
      final scene = _CinemaScene();
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();

      final Finder segFinder = find.descendant(
        of: find.byKey(TvPlayerHud.segmentMarksKey),
        matching: find.byType(SegmentProgressBar),
      );
      expect(segFinder, findsOneWidget);
      final Rect barRect = tester.getRect(find.byKey(TvPlayerHud.timeBarKey));
      final Rect segRect = tester.getRect(segFinder);
      expect(segRect.top, greaterThanOrEqualTo(barRect.top));
      expect(segRect.bottom, lessThanOrEqualTo(barRect.bottom));
      expect(segRect.height, lessThanOrEqualTo(10.0));
    });

    testWidgets('HUD hidden seek shows centered cinema seek banner', (
      tester,
    ) async {
      final scene = _CinemaScene();
      await scene.pump(tester);

      await _press(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump();
      final Finder preview = find.byKey(TvPlayerHud.seekPreviewKey);
      expect(preview, findsOneWidget);
      final BoxDecoration dec =
          tester.widget<Container>(preview).decoration! as BoxDecoration;
      expect(dec.color, Colors.white);
      // Two-tone target / duration text keeps exact plain text for matchers.
      expect(
        find.descendant(
          of: preview,
          matching: find.text('06:21 / 19:52'),
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets(
      '无界 optical left bleed aligns first bottom icon to 48px axis in labeled and icon-only modes',
      (tester) async {
        for (final bool showLabels in const [true, false]) {
          await TvHudGroups.defaults
              .copyWith(showLabels: showLabels)
              .save(GStorage.setting);
          final scene = _CinemaScene();
          await scene.pump(tester);
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          final double titleLeft = tester
              .getTopLeft(find.byKey(TvPlayerHud.titleKey))
              .dx;
          expect(titleLeft, closeTo(48.0, 0.5));
          final Finder firstBtn = find.byKey(
            TvHudAction.keyOf('episodes.prev'),
          );
          final Finder firstIcon = find.descendant(
            of: firstBtn,
            matching: find.byType(Icon),
          );
          expect(
            tester.getTopLeft(firstIcon).dx,
            closeTo(48.0, 0.5),
            reason: 'showLabels=$showLabels first bottom icon aligns to 48px',
          );
          // Down from the time bar still lands on the very first bottom button.
          await _press(tester, LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(
            _focusOn(TvHudAction.keyOf('episodes.prev')),
            isTrue,
            reason:
                'showLabels=$showLabels Down from time bar lands on first button',
          );
          await _press(tester, LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      '无界 compact 倍速 pill centers active checkmark cleanly across text scales 1.0–1.6',
      (tester) async {
        for (final double scale in const [1.0, 1.2, 1.6]) {
          final scene = _CinemaScene();
          await scene.pump(tester, textScale: scale);
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(TvHudAction.keyOf('speed')));
          await tester.pumpAndSettle();

          final Finder activeRow = find.byKey(TvPlayerHud.optionItemKey(2));
          expect(
            find.descendant(of: activeRow, matching: find.text('1.0x')),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: activeRow,
              matching: find.byIcon(Icons.check_rounded),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      '无界 ⋮ menu locks 1-line and 2-line cells to uniform 54px grid height',
      (tester) async {
        final scene = _CinemaScene();
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();

        final double twoLineH = tester
            .getSize(find.byKey(TvPlayerHud.menuEntryKey('quality')))
            .height;
        final double oneLineH = tester
            .getSize(find.byKey(TvPlayerHud.menuEntryKey('reload')))
            .height;
        expect(twoLineH, closeTo(54.0, 0.5));
        expect(oneLineH, closeTo(54.0, 0.5));
      },
    );
  });

  testWidgets('浮岛 avoids naming an unfocused button without chapters', (
    tester,
  ) async {
    for (final showLabels in [true, false]) {
      await TvHudGroups(
        topRight: const [],
        bottom: const [TvHudActionId.quality],
        showLabels: showLabels,
      ).save(GStorage.setting);
      final scene = _CinemaScene(
        style: TvHudStyle.islands,
        withChaptersAndSegments: false,
      );
      await scene.pump(tester);
      final quality = find.byKey(TvHudAction.keyOf('quality'));
      Rect? slot;
      for (final key in [TvPlayerHud.timeBarKey, TvPlayerHud.menuButtonKey]) {
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(_focusOn(key), isTrue);
        expect(find.text('画质'), findsNothing);
        expect(find.text('播放控制'), showLabels ? findsOneWidget : findsNothing);
        slot ??= tester.getRect(quality);
        expect(tester.getRect(quality), slot);
      }
      await _press(tester, LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('浮岛 keeps a centered pill and fixed slots while focus moves', (
    tester,
  ) async {
    expect(tvHudStyleNameFor('islands'), '浮岛');
    await const TvHudGroups(
      topRight: [],
      bottom: [TvHudActionId.quality, TvHudActionId.speed],
      showLabels: false,
    ).save(GStorage.setting);
    final scene = _CinemaScene(style: TvHudStyle.byId('islands'));
    await scene.pump(tester);
    await _press(tester, LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(find.text('当前章节'), findsOneWidget);
    expect(find.text('能效测试'), findsOneWidget);
    final quality = find.byKey(TvHudAction.keyOf('quality'));
    final speed = find.byKey(TvHudAction.keyOf('speed'));
    final rect = tester.getRect(quality);
    expect(rect.size, const Size.square(70));
    expect(tester.getRect(speed).left, rect.right);
    expect(tester.getBottomLeft(find.byKey(TvPlayerHud.timeBarKey)).dy,
        lessThan(rect.top));
    await _press(tester, LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await _press(tester, LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('画质'), findsOneWidget);
    expect(tester.getRect(quality), rect);
    await _press(tester, LogicalKeyboardKey.arrowRight);
    // The first painted frame after the step must already be at final size.
    double iconWidth(Finder button) {
      final icon = find.descendant(of: button, matching: find.byType(Icon));
      return tester.getTopRight(icon).dx - tester.getTopLeft(icon).dx;
    }

    expect(iconWidth(speed), closeTo(28, .01));
    expect(iconWidth(quality), closeTo(20.8, .01));
    await tester.pumpAndSettle();
    expect(find.text('倍速'), findsOneWidget);
    expect(tester.getRect(quality), rect);
  });

  testWidgets('质感 keeps fixed slots and shows the target only during a seek', (
    tester,
  ) async {
    expect(tvHudStyleNameFor('dock'), '质感');
    await const TvHudGroups(
      topRight: [],
      bottom: [TvHudActionId.quality, TvHudActionId.speed],
      showLabels: true,
    ).save(GStorage.setting);
    final scene = _CinemaScene(style: TvHudStyle.byId('dock'));
    await scene.pump(tester);
    await _press(tester, LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    final title = find.byKey(TvPlayerHud.titleKey);
    final target = find.byKey(TvPlayerHud.seekPreviewKey);
    expect(title, findsOneWidget);
    expect(target, findsNothing);
    final bar = find.byKey(TvPlayerHud.timeBarKey);
    final quality = find.byKey(TvHudAction.keyOf('quality'));
    final speed = find.byKey(TvHudAction.keyOf('speed'));
    final slot = tester.getRect(quality);
    expect(slot.height, 42);
    expect(tester.getRect(speed).left, slot.right + 3);
    await _press(tester, LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 160));
    expect(title, findsNothing);
    expect(tester.getRect(target).bottom, lessThan(tester.getRect(bar).top));
    expect(find.text('+10 秒'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    await _press(tester, LogicalKeyboardKey.arrowDown);
    await _press(tester, LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(_focusOn(TvHudAction.keyOf('quality')), isTrue);
    expect(tester.getRect(quality), slot);
    await _press(tester, LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(_focusOn(TvHudAction.keyOf('speed')), isTrue);
    expect(tester.getRect(quality), slot);
  });

  testWidgets('质感 docks ⋮ and 倍速 at the right safe margin', (tester) async {
    final scene = _CinemaScene(style: TvHudStyle.dock);
    await scene.pump(tester, textScale: 1.6);
    await _press(tester, LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
    await tester.pumpAndSettle();
    final menu = tester.getRect(find.byKey(TvPlayerHud.menuPanelKey));
    expect(menu.right, 912);
    expect(menu.width, 350);
    await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('speed')));
    await tester.pumpAndSettle();
    final options = tester.getRect(find.byKey(TvPlayerHud.optionListKey));
    expect(options.right, menu.right);
    expect(options.width, 450);
    await _press(tester, LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(_focusOn(TvPlayerHud.optionItemKey(3)), isTrue);
  });

  for (final size in const [Size(640, 260), Size(592, 333)]) {
    testWidgets('选集 follows the actual viewport at $size', (
      tester,
    ) async {
      final scene = _CinemaScene(style: TvHudStyle.cinema, pageCount: 3);
      await scene.pump(tester, textScale: 1.6, size: size);
      final source =
          tester.state(find.byType(TvPlayerHud)) as TvHudActionSource;
      source
          .resolveAction(TvHudActionId.episodes)
          .singleWhere((a) => a.buttonId == 'episodes.list')
          .onPressed();
      await tester.pumpAndSettle();
      final scroll = find.descendant(
        of: find.byKey(TvPlayerHud.optionListKey),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scroll).position;
      final row = tester
          .getSize(find.byKey(TvPlayerHud.optionItemKey(0)))
          .height;
      expect(position.viewportDimension, lessThan(3 * row));
      expect(position.maxScrollExtent, greaterThan(0));
      expect(_focusOn(TvPlayerHud.optionItemKey(0)), isTrue);
      final playing = find.textContaining('正在播放：');
      final label = tester.widget<Text>(playing).data;
      for (final index in [1, 2]) {
        await _press(tester, LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(_focusOn(TvPlayerHud.optionItemKey(index)), isTrue);
        expect(tester.widget<Text>(playing).data, label);
      }
      expect(position.pixels, greaterThan(0));
      if (position.maxScrollExtent > row) {
        expect(position.pixels, greaterThanOrEqualTo(row));
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    });
  }

  void checkControls(TvHudStyle style) {
    testWidgets('short 选集 shows the selection once as focus moves', (
      tester,
    ) async {
      final scene = _CinemaScene(style: style);
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvHudAction.keyOf('episodes.list')));
      await tester.pumpAndSettle();
      expect(find.textContaining('正在播放'), findsNothing);
      expect(_focusOn(TvPlayerHud.optionItemKey(0)), isTrue);
      await _press(
        tester,
        style.usesOptionGrid
            ? LogicalKeyboardKey.arrowRight
            : LogicalKeyboardKey.arrowDown,
      );
      await tester.pumpAndSettle();
      expect(_focusOn(TvPlayerHud.optionItemKey(1)), isTrue);
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      expect(find.byKey(TvPlayerHud.optionListKey), findsNothing);
    });

    testWidgets('选集 keeps long titles clear of 返回 at large text', (
      tester,
    ) async {
      final scene = _CinemaScene(style: style, pageCount: 32);
      scene.intro!.videoDetail.value.pages!.first.part = '超长标题' * 30;
      await scene.pump(tester, textScale: 1.6);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvHudAction.keyOf('episodes.list')));
      await tester.pumpAndSettle();

      final selected = find.textContaining('正在播放：');
      final cancel = tester.getRect(find.text('返回'));
      expect(cancel.right, greaterThan(840));
      if (style.usesOptionGrid) {
        final label = tester.widget<Text>(selected);
        expect(label.maxLines, 1);
        expect(label.overflow, TextOverflow.ellipsis);
        expect(label.textAlign, TextAlign.left);
        final heading = tester.getRect(find.text('选集 (32)'));
        expect(tester.getRect(selected).left, greaterThan(heading.right));
        expect(tester.getRect(selected).right, lessThan(cancel.left));
        await _press(tester, LogicalKeyboardKey.arrowRight);
      } else {
        expect(selected, findsNothing);
        final first = find.byKey(TvPlayerHud.optionItemKey(0));
        expect(tester.getTopLeft(first).dy, greaterThan(cancel.bottom));
        expect(_focusOn(TvPlayerHud.optionItemKey(0)), isTrue);
        await _press(tester, LogicalKeyboardKey.arrowDown);
      }
      await tester.pumpAndSettle();
      expect(_focusOn(TvPlayerHud.optionItemKey(1)), isTrue);
      if (style.usesOptionGrid) expect(selected, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    });

    testWidgets('D-pad reaches every button with 2, 5, and 24 buttons', (
      tester,
    ) async {
      for (final List<TvHudActionId> bottom in [
        [TvHudActionId.quality, TvHudActionId.speed],
        TvHudGroups.defaults.bottom,
        [
          TvHudActionId.episodes,
          TvHudActionId.quality,
          TvHudActionId.speed,
          TvHudActionId.videoFit,
          TvHudActionId.subtitle,
          TvHudActionId.aiTranslate,
          TvHudActionId.viewPoints,
          TvHudActionId.segments,
          TvHudActionId.playOrder,
          TvHudActionId.danmakuToggle,
          TvHudActionId.danmakuSettings,
          TvHudActionId.dmChart,
          TvHudActionId.danmakuPool,
          TvHudActionId.like,
          TvHudActionId.coin,
          TvHudActionId.favorite,
          TvHudActionId.watchLater,
          TvHudActionId.audioQuality,
          TvHudActionId.decodeFormat,
          TvHudActionId.audioNormalization,
          TvHudActionId.shutdownTimer,
          TvHudActionId.reload,
          TvHudActionId.playerInfo,
          TvHudActionId.fullSettings,
        ],
      ]) {
        await TvHudGroups(
          topRight: const [],
          bottom: bottom,
          showLabels: true,
        ).save(GStorage.setting);
        final scene = _CinemaScene(style: style, withTranslate: true);
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        // Move down from time bar to the bottom row, sweep left to the first
        // button, then sweep right across every rendered button.
        await _press(tester, LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        final int renderedCount = tester
            .widget<Row>(find.byKey(TvPlayerHud.bottomGroupKey))
            .children
            .length;
        expect(renderedCount, greaterThan(0));
        for (int i = 0; i < renderedCount + 2; i++) {
          await _press(tester, LogicalKeyboardKey.arrowLeft);
          await tester.pump();
        }
        final Set<String> reached = {};
        for (int i = 0; i < renderedCount + 4; i++) {
          final FocusNode? primary = FocusManager.instance.primaryFocus;
          if (primary?.debugLabel != null &&
              primary!.debugLabel!.startsWith('TvHud:')) {
            reached.add(primary.debugLabel!.substring('TvHud:'.length));
          }
          await _press(tester, LogicalKeyboardKey.arrowRight);
          await tester.pump();
        }
        expect(
          reached.length,
          renderedCount,
          reason:
              'Expected to reach all $renderedCount rendered buttons, got '
              '$reached',
        );
        await _press(tester, LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
      'menu reaches 11 播放 entries in video and shows 4 groups in live',
      (tester) async {
        // Video with parts, translate, chapters, segments -> 11 entries in 播放
        // (画质, 倍速, 画面比例, 字幕, 翻译, 上集, 下集, 选集, 章节, 空降助手, 播放顺序).
        final videoScene = _CinemaScene(
          style: style,
          withChaptersAndSegments: true,
          withTranslate: true,
          pageCount: 3,
        );
        await videoScene.pump(
          tester,
          textScale: style == TvHudStyle.timeline ? 1.2 : 1,
        );
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();

        expect(find.byKey(TvPlayerHud.menuPanelKey), findsOneWidget);
        for (final TvHudMenuGroup g in TvHudMenuGroup.values) {
          expect(
            find.descendant(
              of: find.byKey(TvPlayerHud.menuPanelKey),
              matching: find.text(g.label),
            ),
            findsAtLeastNWidgets(1),
          );
        }
        _expectInsideSafeZone(
          tester,
          find.byKey(TvPlayerHud.menuPanelKey),
          '${style.id} video menu',
        );

        if (style == TvHudStyle.timeline) {
          final sixth = find.byKey(TvPlayerHud.menuEntryKey('episodes.prev'));
          final viewport = find.ancestor(
            of: sixth,
            matching: find.byType(SingleChildScrollView),
          ).first;
          expect(
            tester.getBottomRight(sixth).dy,
            lessThanOrEqualTo(tester.getBottomRight(viewport).dy),
          );
        }

        // Traverse the 播放 group to verify all 11 entries are reachable.
        final List<String> playIds = [
          'quality',
          'speed',
          'videoFit',
          'subtitle',
          'aiTranslate',
          'episodes.prev',
          'episodes.next',
          'episodes.list',
          'viewPoints',
          'segments',
          'playOrder',
        ];
        final Set<String> seen = {};
        for (int i = 0; i < 14; i++) {
          for (final String id in playIds) {
            if (_focusOn(TvPlayerHud.menuEntryKey(id))) seen.add(id);
          }
          await _press(
            tester,
            style.menuForm == TvHudMenuForm.groupRows
                ? LogicalKeyboardKey.arrowRight
                : LogicalKeyboardKey.arrowDown,
          );
          await tester.pump();
        }
        expect(seen, containsAll(playIds));

        await _press(tester, LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        // Live room menu has 4 columns (no `互动`).
        final liveScene = _CinemaScene(style: style, live: true);
        await liveScene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.menuPanelKey),
            matching: find.text('互动'),
          ),
          findsNothing,
        );
        for (final String label in ['播放', '弹幕', '画面与声音', '其他']) {
          expect(
            find.descendant(
              of: find.byKey(TvPlayerHud.menuPanelKey),
              matching: find.text(label),
            ),
            findsAtLeastNWidgets(1),
          );
        }
      },
    );

    testWidgets('greyed 音量均衡 row still takes focus and explains on Select', (
      tester,
    ) async {
      final scene = _CinemaScene(style: style);
      final exo = _FakeExoPassthroughPlayer();
      scene.pl.exoPlayer = exo;
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
      await tester.pumpAndSettle();

      final Finder normEntry = find.byKey(
        TvPlayerHud.menuEntryKey('audioNormalization'),
      );
      expect(normEntry, findsOneWidget);
      await tester.ensureVisible(normEntry);
      final Element focusEl = find
          .descendant(of: normEntry, matching: find.byType(ExcludeFocus))
          .evaluate()
          .first;
      Focus.of(focusEl).requestFocus();
      await tester.pump();
      expect(_focusOn(TvPlayerHud.menuEntryKey('audioNormalization')), isTrue);
      // Select on the greyed row pops the menu and explains why via toast.
      await _press(tester, LogicalKeyboardKey.select);
      await tester.pump(const Duration(seconds: 5));
      expect(find.byKey(TvPlayerHud.menuPanelKey), findsNothing);
    });

    testWidgets(
      'zero overflow and safe margins across text scales 1.0–1.6 with 3-line '
      'title and 17 top-right icons',
      (tester) async {
        const List<TvHudActionId> fullTop = [
          TvHudActionId.danmakuToggle,
          TvHudActionId.danmakuSettings,
          TvHudActionId.dmChart,
          TvHudActionId.danmakuPool,
          TvHudActionId.like,
          TvHudActionId.coin,
          TvHudActionId.favorite,
          TvHudActionId.watchLater,
          TvHudActionId.audioQuality,
          TvHudActionId.decodeFormat,
          TvHudActionId.shutdownTimer,
          TvHudActionId.reload,
          TvHudActionId.playerInfo,
          TvHudActionId.fullSettings,
          TvHudActionId.playOrder,
          TvHudActionId.viewPoints,
          TvHudActionId.segments,
        ];
        await TvHudGroups(
          topRight: fullTop,
          bottom: TvHudGroups.defaults.bottom,
          showLabels: true,
        ).save(GStorage.setting);

        for (final double scale in [1.0, 1.2, 1.4, 1.6]) {
          final scene = _CinemaScene(
            style: style,
            title:
                '超长三行标题测试：这是一个用来检验在超大字体缩放下以及右上角塞满十七个图标时无界样式是否依然稳稳留出百分之五安全边距的标题',
            withChaptersAndSegments: true,
          );
          await scene.pump(tester, textScale: scale);
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow at textScale=$scale',
          );
          _expectInsideSafeZone(
            tester,
            find.byType(TvPlayerHud),
            '${style.id} HUD scale=$scale',
          );
        }
      },
    );
  }

  for (final custom in [false, true]) {
    testWidgets(
      '波普 curve touches the ink frame and uses the played accent (custom $custom)',
      (tester) async {
        if (custom) {
          await GStorage.setting.put(TvHudColorResolver.modeKey, 'customList');
          await GStorage.setting.put(
            TvHudColorResolver.customColorKey,
            0xFF007A64,
          );
        }
        final scene = _CinemaScene(style: TvHudStyle.stickers);
        await scene.pump(tester);
        final chart = find.byKey(TvPlayerHud.dmChartKey);
        final rail = find.byKey(TvPlayerHud.segmentMarksKey);
        final frame = find.ancestor(
          of: rail,
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                w.constraints?.maxHeight == 16,
          ),
        );
        final marks = find.descendant(
          of: rail,
          matching: find.byType(SegmentProgressBar),
        );
        final accent = custom
            ? TvHudColorResolver.resolveScheme()!.primary
            : const Color(0xFFFF86A8);
        for (final key in [
          LogicalKeyboardKey.arrowUp,
          LogicalKeyboardKey.arrowDown,
        ]) {
          await _press(tester, key);
          await tester.pumpAndSettle();
          expect(tester.getBottomLeft(chart).dy, tester.getTopLeft(frame).dy);
          expect(tester.getSize(marks).height, 2);
          expect(tester.getBottomRight(marks), tester.getBottomRight(rail));
          final fills = tester.widgetList<ColoredBox>(
            find.descendant(of: frame, matching: find.byType(ColoredBox)),
          );
          expect(fills.last.color, accent);
          expect(fills.first.color, isNot(accent));
        }
      },
    );
  }

  testWidgets('波普 keeps the title level and tilts only the focused sticker', (
    tester,
  ) async {
    expect(tvHudStyleNameFor('stickers'), '波普');
    final scene = _CinemaScene(style: TvHudStyle.byId('stickers'));
    await scene.pump(tester);
    await _press(tester, LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    final title = find.byKey(TvPlayerHud.titleKey);
    final row = find.byKey(TvPlayerHud.bottomGroupKey);
    final bar = find.byKey(TvPlayerHud.timeBarKey);
    expect(tester.getRect(title).bottom, lessThan(tester.getRect(bar).top));
    expect(
      tester.getRect(row).top,
      greaterThanOrEqualTo(tester.getRect(bar).bottom),
    );
    expect(find.byKey(TvPlayerHud.seekPreviewKey), findsNothing);
    final rect = tester.getRect(row);
    await _press(tester, LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(tester.getRect(row), rect);
    expect(
      find.ancestor(of: title, matching: find.byType(AnimatedRotation)),
      findsNothing,
    );
    final rotations = tester.widgetList<AnimatedRotation>(
      find.descendant(of: row, matching: find.byType(AnimatedRotation)),
    );
    expect(
      rotations.where((r) => r.turns != 0).single.turns,
      closeTo(-2 / 360, .0001),
    );
  });

  for (final above in [true, false]) {
    testWidgets('波普 seek bubble clears controls with 按钮在进度条上方 $above', (
      tester,
    ) async {
      await TvHudGroups.defaults
          .copyWith(buttonsAboveBar: above)
          .save(GStorage.setting);
      final scene = _CinemaScene(style: TvHudStyle.stickers);
      await scene.pump(tester, textScale: 1.6);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      final row = find.byKey(TvPlayerHud.bottomGroupKey);
      final bubble = find.byKey(TvPlayerHud.seekPreviewKey);
      expect(row.hitTestable(), findsOneWidget);
      await _press(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 180));
      expect(bubble, findsOneWidget);
      expect(row.hitTestable(), above ? findsNothing : findsOneWidget);
      expect(
        tester.getRect(bubble).bottom,
        lessThan(tester.getRect(find.byKey(TvPlayerHud.timeBarKey)).top),
      );
      expect(find.text('+10 秒\n能效测试'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(bubble, findsNothing);
      expect(row.hitTestable(), findsOneWidget);
    });
  }

  for (final style in TvHudStyle.values.where((s) => s != TvHudStyle.classic)) {
    group('${style.name} controls', () => checkControls(style));
  }

  group('A 无界 panels (M28.2)', () {
    testWidgets('编辑按钮 renders full-screen near-black and scales carried pill', (
      tester,
    ) async {
      final scene = _CinemaScene();
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('editButtons')));
      await tester.pumpAndSettle();

      expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
      expect(_ringPainter(tester).visible, isFalse);
      _expectInsideSafeZone(
        tester,
        find.byKey(TvPlayerHud.editorKey),
        'cinema editor',
      );

      // Select picks up the focused chip and scales it 1.12x with no shadow.
      await _press(tester, LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      final Finder scales = find.descendant(
        of: find.byKey(TvPlayerHud.editorKey),
        matching: find.byType(Transform),
      );
      expect(
        scales.evaluate().any((el) {
          final Matrix4 m = (el.widget as Transform).transform;
          return (m.entry(0, 0) - 1.12).abs() < 0.01;
        }),
        isTrue,
      );
    });

    testWidgets('播放信息 in cinema fits 12 compact rows on one screen', (
      tester,
    ) async {
      final scene = _CinemaScene();
      final exo = _FakeExoPassthroughPlayer();
      scene.pl.exoPlayer = exo;
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('playerInfo')));
      await tester.pumpAndSettle();

      expect(find.byKey(TvPlayerHud.optionListKey), findsOneWidget);
      expect(_ringPainter(tester).visible, isFalse);
      _expectInsideSafeZone(
        tester,
        find.byKey(TvPlayerHud.optionListKey),
        'cinema player info',
      );
      // Verify the 12th row (`服务器`) is already laid out without scrolling.
      expect(find.text('服务器'), findsOneWidget);
      expect(find.text('视频编码'), findsOneWidget);
    });

    testWidgets('KEYCODE_F9 no longer toggles HUD style after M28.3', (
      tester,
    ) async {
      final scene = _CinemaScene(useSavedStyle: true);
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();

      // Default is cinema (ring hidden).
      expect(TvHudStyle.load(), TvHudStyle.cinema);
      expect(_ringPainter(tester).visible, isFalse);

      // Press F9 -> stays on cinema, nothing saved.
      await _press(tester, LogicalKeyboardKey.f9);
      await tester.pumpAndSettle();
      expect(TvHudStyle.load(), TvHudStyle.cinema);
      expect(GStorage.setting.get(TvHudStyle.styleKey), isNull);
      expect(_ringPainter(tester).visible, isFalse);
    });
  });

  group('播控样式 picker and live switching (M28.3)', () {
    test('hudStyle action is in 其他, pinnable, both scopes, not default pinned', () {
      expect(TvHudActionId.hudStyle.group, TvHudMenuGroup.other);
      expect(TvHudActionId.hudStyle.title, '播控样式');
      expect(TvHudActionId.hudStyle.pinnable, isTrue);
      expect(TvHudActionId.hudStyle.scope, TvHudScope.both);
      expect(
        TvHudGroups.defaults.topRight,
        isNot(contains(TvHudActionId.hudStyle)),
      );
      expect(
        TvHudGroups.defaults.bottom,
        isNot(contains(TvHudActionId.hudStyle)),
      );
      expect(
        TvHudGroups.liveDefaults.topRight,
        isNot(contains(TvHudActionId.hudStyle)),
      );
      expect(
        TvHudGroups.liveDefaults.bottom,
        isNot(contains(TvHudActionId.hudStyle)),
      );
    });

    testWidgets(
      'picker opens 93 px from top with transparent barrier; ◀ ▶ previews; '
      'Back restores without saving or changing groups; auto-hide pauses',
      (tester) async {
        final groupsBefore = TvHudGroups.load(live: false);
        final scene = _CinemaScene(useSavedStyle: true);
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        // Starts in 无界 (title near bottom, ring hidden).
        final double cinemaTitleY = tester
            .getTopLeft(find.byKey(TvPlayerHud.titleKey))
            .dy;
        expect(cinemaTitleY, greaterThan(200));
        expect(_ringPainter(tester).visible, isFalse);

        // Open `⋮` menu -> `播控样式`.
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();
        final Finder hudStyleEntry = find.byKey(
          TvPlayerHud.menuEntryKey('hudStyle'),
        );
        expect(hudStyleEntry, findsOneWidget);
        expect(
          find.descendant(of: hudStyleEntry, matching: find.text('播控样式')),
          findsOneWidget,
        );
        await tester.tap(hudStyleEntry);
        await tester.pumpAndSettle();

        // Strip positioned 93 px from top, 48 px horizontal safe zone, with
        // a 1 px hairline rim lifting the panel off dark surfaces.
        final Finder pickerFinder = find.byKey(TvPlayerHud.stylePickerKey);
        final Rect pickerRect = tester.getRect(pickerFinder);
        expect(pickerRect.top, closeTo(93.0, 0.5));
        expect(pickerRect.left, closeTo(48.0, 0.5));
        expect(pickerRect.right, closeTo(912.0, 0.5));
        final Material pickerMaterial = tester.widget<Material>(pickerFinder);
        expect(pickerMaterial.shape, isA<RoundedRectangleBorder>());
        final RoundedRectangleBorder pickerShape =
            pickerMaterial.shape! as RoundedRectangleBorder;
        expect(pickerShape.side.color, const Color(0x24FFFFFF));
        expect(pickerShape.side.width, 1.0);
        expect(
          find.byType(TvHudStyleMiniDrawing),
          findsNWidgets(TvHudStyle.values.length),
        );

        // Barrier is transparent so HUD underneath is not darkened.
        final ModalRoute<dynamic>? route = ModalRoute.of(
          tester.element(find.byKey(TvPlayerHud.stylePickerKey)),
        );
        expect(route, isA<DialogRoute<dynamic>>());
        expect(
          (route! as DialogRoute<dynamic>).barrierColor,
          Colors.transparent,
        );

        // Auto-hide stays paused past 5 s while picker is open.
        await tester.pump(const Duration(seconds: 6));
        await tester.pump();
        expect(find.byKey(TvPlayerHud.stylePickerKey), findsOneWidget);
        expect(find.byKey(TvPlayerHud.titleKey), findsOneWidget);

        // Preview 经典 with ▶: title jumps to top, HUD shows classic, while
        // the picker strip keeps its own card highlight (no yellow ring).
        for (final _ in TvHudStyle.values.skip(1)) {
          await _press(tester, LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
        }
        expect(_focusOn(TvPlayerHud.stylePickerItemKey('classic')), isTrue);
        final double classicTitleY = tester
            .getTopLeft(find.byKey(TvPlayerHud.titleKey))
            .dy;
        expect(classicTitleY, lessThan(80));
        expect(_ringPainter(tester).visible, isFalse);
        expect(find.byIcon(Icons.arrow_left_rounded), findsOneWidget);
        expect(find.byIcon(Icons.arrow_right_rounded), findsOneWidget);
        expect(find.textContaining('◀'), findsNothing);
        // Video playback and saved groups untouched during preview.
        expect(TvHudGroups.load(live: false), groupsBefore);
        expect(GStorage.setting.get(TvHudStyle.styleKey), isNull);

        // Back restores original 无界 style without persisting.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byKey(TvPlayerHud.stylePickerKey), findsNothing);
        expect(
          tester.getTopLeft(find.byKey(TvPlayerHud.titleKey)).dy,
          greaterThan(200),
        );
        expect(_ringPainter(tester).visible, isFalse);
        expect(GStorage.setting.get(TvHudStyle.styleKey), isNull);
        expect(TvHudGroups.load(live: false), groupsBefore);
      },
    );

    testWidgets('OK persists selected style and works in live rooms', (
      tester,
    ) async {
      final scene = _CinemaScene(live: true, useSavedStyle: true);
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('hudStyle')));
      await tester.pumpAndSettle();

      // Switch to 经典 and confirm with OK.
      for (final _ in TvHudStyle.values.skip(1)) {
        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      await _press(tester, LogicalKeyboardKey.select);
      await tester.pumpAndSettle();

      expect(find.byKey(TvPlayerHud.stylePickerKey), findsNothing);
      expect(GStorage.setting.get(TvHudStyle.styleKey), 'classic');
      expect(TvHudStyle.load(), TvHudStyle.classic);
      expect(
        tester.getTopLeft(find.byKey(TvPlayerHud.titleKey)).dy,
        lessThan(80),
      );
      expect(_ringPainter(tester).visible, isTrue);
      expect(
        TvHudGroups.load(live: true),
        TvHudGroups.liveDefaults,
      );
    });

    testWidgets(
      'opening picker while 经典 is saved keeps initial focus on 经典 and '
      'suppresses the yellow ring on the picker',
      (tester) async {
        await GStorage.setting.put(TvHudStyle.styleKey, 'classic');
        final scene = _CinemaScene(useSavedStyle: true);
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        expect(
          tester.getTopLeft(find.byKey(TvPlayerHud.titleKey)).dy,
          lessThan(80),
        );
        expect(_ringPainter(tester).visible, isTrue);

        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();
        final Finder hudStyleEntry = find.byKey(
          TvPlayerHud.menuEntryKey('hudStyle'),
        );
        await tester.ensureVisible(hudStyleEntry);
        await tester.pumpAndSettle();
        await tester.tap(hudStyleEntry);
        await tester.pumpAndSettle();

        // Lands on 经典 (not index 0 无界), no `预览` badge, HUD stays classic,
        // and picker hides the global yellow ring.
        expect(_focusOn(TvPlayerHud.stylePickerItemKey('classic')), isTrue);
        expect(find.text('预览'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.stylePickerItemKey('classic')),
            matching: find.text('使用中'),
          ),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(find.byKey(TvPlayerHud.titleKey)).dy,
          lessThan(80),
        );
        expect(_ringPainter(tester).visible, isFalse);

        // ◀ moves to 无界 and starts live preview.
        for (final _ in TvHudStyle.values.skip(1)) {
          await _press(tester, LogicalKeyboardKey.arrowLeft);
          await tester.pumpAndSettle();
        }
        expect(_focusOn(TvPlayerHud.stylePickerItemKey('cinema')), isTrue);
        expect(
          tester.getTopLeft(find.byKey(TvPlayerHud.titleKey)).dy,
          greaterThan(200),
        );
        expect(_ringPainter(tester).visible, isFalse);
      },
    );
  });

  group('播控配色 resolver, tile, caching, and contrast (M28.3)', () {
    setUp(TvHudColorResolver.resetCacheForTesting);

    test('unknown saved color mode and invalid custom color fall back cleanly', () async {
      expect(TvHudColorMode.byId(null), TvHudColorMode.styleDefault);
      expect(TvHudColorMode.byId('bogus'), TvHudColorMode.styleDefault);
      await GStorage.setting.put(TvHudColorResolver.modeKey, 'not_a_mode');
      expect(TvHudColorMode.load(), TvHudColorMode.styleDefault);

      await GStorage.setting.put(TvHudColorResolver.customColorKey, -5);
      expect(TvHudColorResolver.loadCustomColor(), 0);
      await GStorage.setting.put(TvHudColorResolver.customColorKey, 999);
      expect(TvHudColorResolver.loadCustomColor(), 0);
      final int customArgb = const Color(0xFF3366CC).toARGB32();
      await GStorage.setting.put(TvHudColorResolver.customColorKey, customArgb);
      expect(TvHudColorResolver.loadCustomColor(), customArgb);
      expect(TvHudColorResolver.isCustomArgb(customArgb), isTrue);
      expect(TvHudColorResolver.colorLabelFor(customArgb), '自定义');
    });

    test('followAppTheme uses ThemeUtils.darkTheme with zero recomputation', () {
      final ColorScheme appDark = const Color(0xFFFF7299).asColorSchemeSeed(
        FlexSchemeVariant.tonalSpot,
        Brightness.dark,
      );
      ThemeUtils.darkTheme = ThemeData(
        brightness: Brightness.dark,
        colorScheme: appDark,
      );
      final ColorScheme? resolved = TvHudColorResolver.resolveScheme(
        mode: TvHudColorMode.followAppTheme,
      );
      expect(resolved, isNotNull);
      expect(resolved!.brightness, Brightness.dark);
      expect(resolved.primary, appDark.primary);
      expect(TvHudColorResolver.debugComputeCount, 0);
    });

    test('customList caches computed scheme until color or variant changes', () {
      final ColorScheme? a1 = TvHudColorResolver.resolveScheme(
        mode: TvHudColorMode.customList,
        customColor: 1, // 粉红色
        variant: FlexSchemeVariant.material,
      );
      expect(a1, isNotNull);
      expect(TvHudColorResolver.debugComputeCount, 1);

      final ColorScheme? a2 = TvHudColorResolver.resolveScheme(
        mode: TvHudColorMode.customList,
        customColor: 1,
        variant: FlexSchemeVariant.material,
      );
      expect(identical(a1, a2), isTrue);
      expect(TvHudColorResolver.debugComputeCount, 1);

      final ColorScheme? b = TvHudColorResolver.resolveScheme(
        mode: TvHudColorMode.customList,
        customColor: 2, // 红色
        variant: FlexSchemeVariant.material,
      );
      expect(b, isNotNull);
      expect(b!.primary, isNot(equals(a1!.primary)));
      expect(TvHudColorResolver.debugComputeCount, 2);

      final ColorScheme? c = TvHudColorResolver.resolveScheme(
        mode: TvHudColorMode.customList,
        customColor: 2,
        variant: FlexSchemeVariant.fidelity,
      );
      expect(c, isNotNull);
      expect(TvHudColorResolver.debugComputeCount, 3);
    });

    testWidgets('TvHudColorTile renders SizedBox.shrink off TV', (tester) async {
      TvPlatform.setTvModeForTesting(false);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: TvHudColorTile())),
      );
      expect(find.byKey(TvHudColorTile.tileKey), findsNothing);
      expect(find.text('播控配色'), findsNothing);
    });

    testWidgets(
      'TvHudColorTile opens SelectDialog with 3 modes and reveals palette + preview',
      (tester) async {
        TvPlatform.setTvModeForTesting(true);
        addTearDown(() => TvPlatform.setTvModeForTesting(false));
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(960, 540);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          GetMaterialApp(
            theme: ThemeData.dark(),
            home: const Scaffold(
              body: SingleChildScrollView(child: TvHudColorTile()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('播控配色'), findsOneWidget);
        expect(find.text('当前：跟随样式'), findsOneWidget);

        // Open SelectDialog and pick `跟随应用主题`.
        await tester.tap(find.byKey(TvHudColorTile.tileKey));
        await tester.pumpAndSettle();
        expect(find.text('跟随样式'), findsOneWidget);
        expect(find.text('跟随应用主题'), findsOneWidget);
        expect(find.text('自定义颜色'), findsOneWidget);
        await tester.tap(find.text('跟随应用主题'));
        await tester.pumpAndSettle();
        expect(
          GStorage.setting.get(TvHudColorResolver.modeKey),
          'followAppTheme',
        );
        expect(find.text('当前：跟随应用主题'), findsOneWidget);

        // Switch to `自定义颜色`: reveals 19 presets + 自定义 + preview.
        await tester.tap(find.byKey(TvHudColorTile.tileKey));
        await tester.pumpAndSettle();
        await tester.tap(find.text('自定义颜色'));
        await tester.pumpAndSettle();
        expect(find.byType(ColorPalette), findsNWidgets(20));
        expect(find.byKey(TvHudColorTile.previewKey), findsOneWidget);
        expect(find.byType(TvHudStyleMiniDrawing), findsOneWidget);

        // Pick 粉红色 (index 1).
        await tester.tap(find.byKey(TvHudColorTile.swatchKey(1)));
        await tester.pumpAndSettle();
        expect(GStorage.setting.get(TvHudColorResolver.customColorKey), 1);
        expect(find.text('当前：自定义颜色 · 粉红色'), findsOneWidget);

        // Open custom color picker dialog -> Chinese title `选择颜色`.
        await tester.tap(find.byKey(TvHudColorTile.customPickerKey));
        await tester.pumpAndSettle();
        expect(find.text('选择颜色'), findsOneWidget);
        expect(find.text('Color Picker'), findsNothing);
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'custom ARGB color subtitle omits duplicate · 自定义 suffix',
      (tester) async {
        final int customArgb = const Color(0xFF3366CC).toARGB32();
        await GStorage.setting.put(
          TvHudColorResolver.modeKey,
          TvHudColorMode.customList.id,
        );
        await GStorage.setting.put(
          TvHudColorResolver.customColorKey,
          customArgb,
        );
        TvPlatform.setTvModeForTesting(true);
        addTearDown(() => TvPlatform.setTvModeForTesting(false));
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(960, 540);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          GetMaterialApp(
            theme: ThemeData.dark(),
            home: const Scaffold(
              body: SingleChildScrollView(child: TvHudColorTile()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('当前：自定义颜色'), findsOneWidget);
        expect(find.text('当前：自定义颜色 · 自定义'), findsNothing);
      },
    );

    testWidgets(
      '无界 keeps white focus pill while accent follows; app light mode keeps HUD dark',
      (tester) async {
        final ColorScheme appDark = const Color(0xFFFF7299).asColorSchemeSeed(
          FlexSchemeVariant.material,
          Brightness.dark,
        );
        ThemeUtils.darkTheme = ThemeData(
          brightness: Brightness.dark,
          colorScheme: appDark,
        );
        await GStorage.setting.put(
          TvHudColorResolver.modeKey,
          TvHudColorMode.followAppTheme.id,
        );

        TvPlatform.setTvModeForTesting(true);
        addTearDown(() => TvPlatform.setTvModeForTesting(false));
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(960, 540);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final pl = _FakePlPlayerController()..isLive = false;
        final vdc = _FakeVideoDetailController(plPlayerController: pl);
        final intro = _FakeUgcIntroController(
          videoDetailCtr: vdc,
          title: '浅色主题测试',
        );

        // Pump app in LIGHT mode!
        await tester.pumpWidget(
          GetMaterialApp(
            theme: ThemeData.light(),
            navigatorObservers: [FlutterSmartDialog.observer],
            builder: FlutterSmartDialog.init(
              builder: (_, Widget? child) => TvNavigation(child: child!),
            ),
            home: Scaffold(
              body: TvPlayerHud(
                plPlayerController: pl,
                introController: intro,
                onSendDanmaku: () {},
                debugUpstream: _FakeUpstream(),
                debugStyle: TvHudStyle.cinema,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        // Subtitle accent in 无界 follows the dark app theme's primary, not light.
        final Text subtitle = tester.widget<Text>(
          find.byKey(TvPlayerHud.viewersKey),
        );
        expect(subtitle.style?.color, appDark.primary.withValues(alpha: 0.92));

        // Move focus onto bottom button -> white pill!
        await _press(tester, LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        final Finder firstBottom = find.byKey(
          TvHudAction.keyOf('episodes.prev'),
        );
        expect(_focusOn(TvHudAction.keyOf('episodes.prev')), isTrue);
        final AnimatedContainer pill = tester.widget<AnimatedContainer>(
          find.descendant(
            of: firstBottom,
            matching: find.byType(AnimatedContainer),
          ),
        );
        expect(
          (pill.decoration! as BoxDecoration).color,
          Colors.white,
        );
      },
    );

    test(
      'onPrimary on primary contrast >= 7.6 across all 19 colors x 21 palette styles',
      () {
        expect(colorThemeTypes, hasLength(19));
        expect(FlexSchemeVariant.values, hasLength(21));

        double minContrast = double.infinity;
        String worstCase = '';
        for (final ({Color color, String label}) entry in colorThemeTypes) {
          for (final FlexSchemeVariant variant in FlexSchemeVariant.values) {
            final ColorScheme scheme = entry.color.asColorSchemeSeed(
              variant,
              Brightness.dark,
            );
            final double l1 = scheme.onPrimary.computeLuminance();
            final double l2 = scheme.primary.computeLuminance();
            final double hi = l1 > l2 ? l1 : l2;
            final double lo = l1 > l2 ? l2 : l1;
            final double ratio = (hi + 0.05) / (lo + 0.05);
            if (ratio < minContrast) {
              minContrast = ratio;
              worstCase = '${entry.label} / ${variant.name}';
            }
            expect(
              ratio,
              greaterThanOrEqualTo(7.6),
              reason:
                  '${entry.label} / ${variant.name} had contrast '
                  '${ratio.toStringAsFixed(2)}:1',
            );
          }
        }
        // ignore: avoid_print
        print(
          'M28.3 contrast check: min=${minContrast.toStringAsFixed(2)}:1 '
          '($worstCase) across 19x21=399 dark schemes',
        );
      },
    );
  });

  group('A 无界 polish: scrim, hide behind menu, thin bar, subtitle lift (M28.3)', () {
    Opacity hudOpacity(WidgetTester tester) => tester.widget<Opacity>(
      find
          .ancestor(
            of: find.byKey(TvPlayerHud.titleKey),
            matching: find.byType(Opacity),
          )
          .first,
    );

    testWidgets(
      'resting HUD hides via Opacity(0.0) behind ⋮ and 编辑按钮, stays 1.0 behind 播控样式',
      (tester) async {
        final scene = _CinemaScene(useSavedStyle: true);
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        expect(hudOpacity(tester).opacity, 1.0);

        // Open `⋮` menu -> resting HUD hidden at Opacity(0.0).
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();
        expect(hudOpacity(tester).opacity, 0.0);

        // Choose `播控样式` -> menu closes, picker opens, HUD visible again.
        await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('hudStyle')));
        await tester.pumpAndSettle();
        expect(find.byKey(TvPlayerHud.stylePickerKey), findsOneWidget);
        expect(hudOpacity(tester).opacity, 1.0);

        // Close picker -> still 1.0.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(hudOpacity(tester).opacity, 1.0);

        // Open `⋮` menu -> `编辑按钮` -> resting HUD hidden at Opacity(0.0).
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();
        expect(hudOpacity(tester).opacity, 0.0);
        await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('editButtons')));
        await tester.pumpAndSettle();
        expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
        expect(hudOpacity(tester).opacity, 0.0);

        // Close editor -> HUD visible again at 1.0.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(hudOpacity(tester).opacity, 1.0);
      },
    );

    testWidgets(
      'TvPlayerHud.hidesBottomBar tracks HUD and TV option dialogs, false off TV and on dispose',
      (tester) async {
        final scene = _CinemaScene(useSavedStyle: true);
        await scene.pump(tester);
        expect(TvPlayerHud.hidesBottomBar, isFalse);

        // Open HUD -> hidesBottomBar becomes true.
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(TvPlayerHud.hidesBottomBar, isTrue);

        // Off TV -> always false even while HUD is open.
        TvPlatform.setTvModeForTesting(false);
        expect(TvPlayerHud.hidesBottomBar, isFalse);
        TvPlatform.setTvModeForTesting(true);
        expect(TvPlayerHud.hidesBottomBar, isTrue);

        // Open a TV option dialog (`倍速`) -> HUD hides, dialog stays open,
        // hidesBottomBar remains true.
        await tester.tap(find.byKey(TvHudAction.keyOf('speed')));
        await tester.pumpAndSettle();
        expect(find.byKey(TvPlayerHud.optionListKey), findsOneWidget);
        expect(TvPlayerHud.hidesBottomBar, isTrue);

        // Dismiss dialog -> hidesBottomBar returns to false.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byKey(TvPlayerHud.optionListKey), findsNothing);
        expect(TvPlayerHud.hidesBottomBar, isFalse);

        // Re-open HUD, then dispose -> hidesBottomBar resets to false.
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(TvPlayerHud.hidesBottomBar, isTrue);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(TvPlayerHud.hidesBottomBar, isFalse);
      },
    );

    testWidgets(
      'subtitle lift raises subtitlePaddingB for 无界/经典, preserves higher custom padding, '
      'updates live on style preview, skips when subtitles off, and restores cleanly',
      (tester) async {
        // Case 1: soft subtitles enabled (`vttSubtitlesIndex != 0`).
        final scene = _CinemaScene(useSavedStyle: true);
        scene.vdc!.vttSubtitlesIndex.value = 1;
        scene.pl.subtitlePaddingB = 30;
        await scene.pump(tester);

        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(scene.pl.subtitlePaddingB, 236);
        expect(scene.pl.subtitleStyleUpdateCount, 1);

        // Switch preview to `经典` in `播控样式` -> lifts to 140 live.
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('hudStyle')));
        await tester.pumpAndSettle();
        for (final _ in TvHudStyle.values.skip(1)) {
          await _press(tester, LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
        }
        expect(scene.pl.subtitlePaddingB, 140);

        // Back restores `无界` -> lifts back to 236.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(scene.pl.subtitlePaddingB, 236);

        // Hide HUD -> restores original 30.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(scene.pl.subtitlePaddingB, 30);

        // Exit fullscreen while HUD is open -> restores original 30.
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(scene.pl.subtitlePaddingB, 236);
        scene.pl.isFullScreen.value = false;
        await tester.pumpAndSettle();
        expect(scene.pl.subtitlePaddingB, 30);

        // Return to fullscreen -> lifts back to 236, dispose restores 30.
        scene.pl.isFullScreen.value = true;
        await tester.pumpAndSettle();
        expect(scene.pl.subtitlePaddingB, 236);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(scene.pl.subtitlePaddingB, 30);

        // Case 2: higher custom padding (260) is preserved.
        final highScene = _CinemaScene(useSavedStyle: true);
        highScene.vdc!.vttSubtitlesIndex.value = 1;
        highScene.pl.subtitlePaddingB = 260;
        await highScene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(highScene.pl.subtitlePaddingB, 260);
        expect(highScene.pl.subtitleStyleUpdateCount, 0);

        // Case 3: soft subtitles off (`vttSubtitlesIndex == 0`) skips lift.
        final offScene = _CinemaScene(useSavedStyle: true);
        offScene.vdc!.vttSubtitlesIndex.value = 0;
        offScene.pl.subtitlePaddingB = 24;
        await offScene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(offScene.pl.subtitlePaddingB, 24);
        expect(offScene.pl.subtitleStyleUpdateCount, 0);
      },
    );
  });
}

class _FakeExoPassthroughPlayer extends Fake implements TvExoPlayer {
  final _FakePlayerState _state = _FakePlayerState();

  @override
  PlayerState get state => _state;

  @override
  final TvExoFacts facts = TvExoFacts()
    ..setVideo(<String, Object?>{
      'mime': 'video/hevc',
      'codecs': 'hvc1.2.4.L153.B0',
      'decoder': 'c2.mtk.hevc.decoder',
      'width': 3840,
      'height': 2160,
      'frameRate': 45.0,
      'hdr': 'sdr',
    })
    ..setAudio(<String, Object?>{
      'mime': 'audio/eac3',
      'codecs': 'ec-3',
      'decoder': null,
      'sampleRate': 48000,
      'channels': 6,
    })
    ..firstFrameMs = 612
    ..measuredFps = 45.0
    ..setSource('https://example.bilivideo.com/v.m4s', live: false, hls: false);
}
