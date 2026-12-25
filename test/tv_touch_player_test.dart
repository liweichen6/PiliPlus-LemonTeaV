// What the user picked for the phone's player from the TV's HUD
// (docs/tv/PLAN.md, M20.14), on upstream's own header and its 更多设置, with
// fakes for the page's controllers. The hooks in `pl_player/view/view.dart`
// and the live room's header are read in `tv_exo_hooks_test.dart`.
import 'dart:io';

import 'package:PiliPlus/common/widgets/marquee.dart';
import 'package:PiliPlus/http/api.dart';
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/models/common/super_resolution_type.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/video/play/url.dart' show PlayUrlModel;
import 'package:PiliPlus/models_new/download/bili_download_entry_info.dart';
import 'package:PiliPlus/models_new/pgc/pgc_info_model/episode.dart';
import 'package:PiliPlus/models_new/pgc/pgc_info_model/result.dart';
import 'package:PiliPlus/models_new/video/video_detail/data.dart';
import 'package:PiliPlus/models_new/video/video_detail/page.dart';
import 'package:PiliPlus/models_new/video/video_play_info/subtitle.dart';
import 'package:PiliPlus/pages/common/common_intro_controller.dart';
import 'package:PiliPlus/pages/download/download/controller.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/introduction/local/controller.dart';
import 'package:PiliPlus/pages/video/introduction/pgc/controller.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/controller.dart';
import 'package:PiliPlus/pages/video/widgets/header_control.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_source.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_repeat.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_touch_player.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:dio/dio.dart' show InterceptorsWrapper, Response;
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide Subtitle;

const String _tag = 'hero';

class _Mpv extends Fake implements NativePlayer {}

class _Pl extends Fake implements PlPlayerController {
  Player player = _Mpv();

  @override
  Player? get videoPlayerController => player;

  @override
  final RxBool isFullScreen = true.obs;
  @override
  final RxBool showControls = false.obs;
  @override
  final RxBool controlsLock = false.obs;
  @override
  bool isDesktopPip = false;
  @override
  final RxBool isAlwaysOnTop = false.obs;
  @override
  bool horizontalScreen = false;
  @override
  bool darkVideoPage = false;
  @override
  bool showFSActionItem = false;
  @override
  bool enableSponsorBlock = false;
  @override
  bool enableBlock = false;
  @override
  final RxBool enableShowDanmaku = true.obs;
  @override
  final Rx<SuperResolutionType> superResolutionType =
      SuperResolutionType.disable.obs;
  @override
  final RxBool flipX = false.obs;
  @override
  final RxBool flipY = false.obs;
  @override
  final RxBool onlyPlayAudio = false.obs;
  @override
  final RxBool continuePlayInBackground = false.obs;
  @override
  PlayRepeat playRepeat = PlayRepeat.pause;
  @override
  DataSource dataSource = NetworkSource(videoSource: '', audioSource: null);
}

/// GetX's own calls at `Get.put` and `Get.delete`.
mixin _Put on Fake implements GetxController {
  @override
  final InternalFinalCallback<void> onStart = InternalFinalCallback(
    callback: () {},
  );
  @override
  final InternalFinalCallback<void> onDelete = InternalFinalCallback(
    callback: () {},
  );
}

class _Page extends Fake with _Put implements VideoDetailController {
  _Page(this.plPlayerController, TickerProvider vsync)
    : toolbarAnimCtr = AnimationController(
        vsync: vsync,
        duration: const Duration(milliseconds: 100),
      );

  @override
  final PlPlayerController plPlayerController;
  @override
  final AnimationController toolbarAnimCtr;
  @override
  bool get horizontalScreen => plPlayerController.horizontalScreen;
  @override
  VoidCallback? onShowSettingSheet;
  @override
  bool isFileSource = false;
  @override
  bool isUgc = true;
  @override
  int? epId;
  @override
  final RxInt cid = 1002.obs;
  @override
  final RxString cover = ''.obs;
  @override
  String? audioUrl;
  @override
  PlayUrlModel data = PlayUrlModel.fromJson({'quality': 80});
  @override
  final Rxn<VideoQuality> currentVideoQa = Rxn(VideoQuality.high1080);
  @override
  AudioQuality? currentAudioQa;
  @override
  VideoDecodeFormatType currentDecodeFormats = VideoDecodeFormatType.AVC;
  @override
  RxList<Subtitle> subtitles = RxList<Subtitle>();

  // What a downloaded video's own controller asks of the page.
  @override
  Map get args => const {'title': '上'};
  @override
  int aid = 1;
  @override
  String bvid = 'BV1';
  @override
  void onReset({bool isStein = false}) {}
  @override
  void initFileSource(BiliDownloadEntryInfo entry) {}
  @override
  Future<void>? initPlayerIfNeeded(bool autoFullScreenFlag) => null;
}

class _Downloads extends Fake with _Put implements DownloadController {
  @override
  final List<BiliDownloadEntryInfo> episodes = [
    _entry(3001, '视频名', '上'),
    _entry(3002, '视频名', '下'),
    _entry(4001, '另一个视频', '另一个视频', avid: 2),
  ];
}

mixin _Intro on Fake implements CommonIntroController {
  @override
  bool get isShowOnlineTotal => false;

  @override
  final RxBool hasLater = false.obs;

  int viewLaterCount = 0;
  @override
  Future<void> viewLater() async {
    viewLaterCount++;
    hasLater.toggle();
  }
}

class _Ugc extends Fake with _Put, _Intro implements UgcIntroController {
  @override
  final Rx<VideoDetailData> videoDetail = VideoDetailData(
    title: '视频名',
    videos: 2,
    pages: [
      Part(cid: 1001, page: 1, part: '上'),
      Part(cid: 1002, page: 2, part: '下'),
    ],
  ).obs;
}

/// A 番剧 with two episodes and a PV (2009) that isn't one of them. Upstream
/// puts the playing one's name into the detail's title.
class _Pgc extends Fake with _Put, _Intro implements PgcIntroController {
  @override
  final Rx<VideoDetailData> videoDetail = VideoDetailData(title: '第2话 归来').obs;

  @override
  final PgcInfoModel pgcItem = PgcInfoModel(
    title: '番名',
    episodes: [
      EpisodeItem(cid: 2001, showTitle: '第1话 出发'),
      EpisodeItem(cid: 2002, showTitle: '第2话 归来'),
    ],
  );
}

class _Local extends Fake with _Put, _Intro implements LocalIntroController {
  @override
  final RxList<BiliDownloadEntryInfo> list = [
    _entry(3001, '视频名', '上'),
    _entry(3002, '视频名', '下'),
    _entry(3003, '单个视频', '单个视频'),
  ].obs;

  @override
  final Rx<VideoDetailData> videoDetail = VideoDetailData(title: '下').obs;
}

BiliDownloadEntryInfo _entry(
  int cid,
  String title,
  String part, {
  int avid = 1,
}) => BiliDownloadEntryInfo(
      mediaType: 2,
      hasDashAudio: true,
      isCompleted: true,
      totalBytes: 0,
      downloadedBytes: 0,
      title: title,
      cover: '',
      preferedVideoQuality: 80,
      guessedTotalBytes: 0,
      totalTimeMilli: 0,
      danmakuCount: 0,
      avid: avid,
      bvid: 'BV$avid',
      pageData: PageInfo(
        cid: cid,
        page: 1,
        part: part,
        hasAlias: false,
        tid: 0,
      ),
    );

/// Upstream's header over a video on a phone, held sideways in fullscreen.
class _Scene {
  _Scene(this.tester, {this.intro});

  final WidgetTester tester;
  final _Pl pl = _Pl();
  late final _Page page = _Page(pl, tester);
  CommonIntroController? intro;
  final List<MethodCall> calls = [];

  Future<void> pump() async {
    // <phone-2>, 1216×2688 at 2.75.
    tester.view
      ..physicalSize = const Size(2688, 1216)
      ..devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    addTearDown(page.toolbarAnimCtr.dispose);
    switch (intro ??= _Ugc()) {
      case final PgcIntroController c:
        page.isUgc = false;
        Get.put<PgcIntroController>(c, tag: _tag);
      case final LocalIntroController c:
        page.isFileSource = true;
        pl.dataSource = FileSource(
          dir: '/d',
          typeTag: '80',
          isMp4: true,
          hasDashAudio: true,
        );
        Get.put<LocalIntroController>(c, tag: _tag);
      case final c:
        Get.put<UgcIntroController>(c as UgcIntroController, tag: _tag);
    }
    addTearDown(Get.reset);
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: Get.key,
        navigatorObservers: [FlutterSmartDialog.observer],
        builder: FlutterSmartDialog.init(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: HeaderControl(
              controller: pl,
              videoDetailCtr: page,
              heroTag: _tag,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// Makes the player ExoPlayer, playing [loudness]'s video.
  Future<TvExoPlayer> exo({String? loudness = '-19.4'}) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(TvExoPlayer.channel, (call) async {
          calls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(TvExoPlayer.channel, null),
    );
    final TvExoPlayer exo = await TvExoPlayer.create(isLive: () => false);
    pl.player = exo;
    await exo.open(
      Media(
        'https://cdn/v.m4s',
        extras: {TvExoNormalization.loudnessKey: ?loudness},
      ),
      play: false,
    );
    calls.clear();
    return exo;
  }

  String get title => tester.widget<MarqueeText>(find.byType(MarqueeText)).text;

  /// Opens upstream's 更多设置.
  Future<void> openMore() async {
    page.onShowSettingSheet!();
    await tester.pumpAndSettle();
    expect(find.text('定时关闭'), findsOneWidget);
  }

  Finder row(String title) => find.widgetWithText(ListTile, title);

  /// The row's words under its title, brought into view.
  Future<String> under(String title) async {
    await tester.scrollUntilVisible(
      row(title),
      100,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    final ListTile tile = tester.widget(row(title));
    return (tile.subtitle! as Text).data!;
  }

  Future<void> toastGone() async {
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('tv_touch_player_test_');
    Hive.init(tempDir.path);
    // In memory: a file write never finishes on a widget test's fake clock.
    GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  setUp(() {
    TvPlatform.setTvModeForTesting(false);
    TvExoChoice.androidForTesting = true;
  });

  tearDown(() async {
    TvPlatform.setTvModeForTesting(false);
    TvExoChoice.androidForTesting = null;
    await GStorage.setting.deleteAll(const [
      SettingBoxKey.audioNormalization,
      TvExoChoice.key,
    ]);
  });

  group('音量均衡 in 更多设置 during playback', () {
    testWidgets('a pick is stored and reaches the playing video at once', (
      tester,
    ) async {
      final _Scene scene = _Scene(tester);
      await scene.pump();
      final TvExoPlayer exo = await scene.exo();
      await scene.openMore();
      expect(await scene.under('音量均衡'), '当前：关闭');

      await tester.tap(scene.row('音量均衡'));
      await tester.pumpAndSettle();
      expect(find.text('定时关闭'), findsNothing, reason: '更多设置 has closed');
      // The TV HUD's options and words.
      for (final (String title, String help) in const [
        ('关闭', '不调整音量'),
        ('标准 (-14 LUFS)', '按 B 站测得的响度，把整段视频调到 -14 LUFS，带限幅'),
        (
          '高动态 (-24 LUFS)',
          '调到 -24 LUFS：整体更安静，需调高本机音量；很少触发限幅，保留更多动态',
        ),
        ('动态压缩', '随播放持续调整，小声处放大、大声处压低；不需要响度数据'),
      ]) {
        expect(
          find.descendant(of: scene.row(title), matching: find.text(help)),
          findsOneWidget,
          reason: title,
        );
      }
      expect(
        find.descendant(
          of: scene.row('关闭'),
          matching: find.byIcon(Icons.done),
        ),
        findsOneWidget,
      );

      await tester.tap(scene.row('标准 (-14 LUFS)'));
      await tester.pumpAndSettle();
      expect(scene.row('标准 (-14 LUFS)'), findsNothing);
      expect(find.text('音量均衡：标准 (-14 LUFS)'), findsOneWidget);
      expect(Pref.audioNormalization, TvExoNormalization.standard);
      // Sent to the playing video, with nothing opened again.
      expect(scene.calls.map((c) => c.method), ['setNormalization']);
      expect(
        (scene.calls.single.arguments as Map)['gainDb'],
        closeTo(5.4, 1e-9),
      );
      await scene.toastGone();

      await scene.openMore();
      expect(await scene.under('音量均衡'), '当前：标准 (-14 LUFS)');
      await exo.dispose();
    });

    testWidgets('自定义 opens its box over the list, and 取消 changes nothing', (
      tester,
    ) async {
      final _Scene scene = _Scene(tester);
      await scene.pump();
      final TvExoPlayer exo = await scene.exo();
      await GStorage.setting.put(
        SettingBoxKey.audioNormalization,
        'loudnorm=I=-20',
      );
      await scene.openMore();
      expect(await scene.under('音量均衡'), '当前：自定义');
      await tester.tap(scene.row('音量均衡'));
      await tester.pumpAndSettle();
      final Finder custom = scene.row('自定义：loudnorm=I=-20');
      expect(
        find.descendant(of: custom, matching: find.byIcon(Icons.done)),
        findsOneWidget,
      );

      await tester.ensureVisible(custom);
      await tester.pumpAndSettle();
      await tester.tap(custom);
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(custom, findsOneWidget);
      expect(scene.calls, isEmpty);

      // It starts from the filter there is; the picked one is fixed in place.
      await tester.tap(custom);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'loudnorm=I=-20',
      );
      await tester.enterText(find.byType(TextField), 'loudnorm=I=-17.4');
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(custom, findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(Pref.audioNormalization, 'loudnorm=I=-17.4');
      expect(
        (scene.calls.single.arguments as Map)['gainDb'],
        closeTo(2, 1e-9),
      );
      await scene.toastGone();
      await exo.dispose();
    });

    testWidgets('自定义\'s box keeps its buttons in reach over a keyboard, held '
        'sideways', (tester) async {
      final _Scene scene = _Scene(tester);
      await scene.pump();
      final TvExoPlayer exo = await scene.exo();
      await scene.openMore();
      await scene.under('音量均衡');
      await tester.tap(scene.row('音量均衡'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(scene.row('自定义'));
      await tester.pumpAndSettle();
      await tester.tap(scene.row('自定义'));
      await tester.pumpAndSettle();
      // About 200 dp of the 442 dp height.
      tester.view.viewInsets = const FakeViewPadding(bottom: 550);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('确定').hitTestable(), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await exo.dispose();
    });

    testWidgets('it says why when it does nothing: no loudness data, or a '
        'sound passed through', (tester) async {
      final _Scene scene = _Scene(tester);
      await scene.pump();
      final TvExoPlayer exo = await scene.exo(loudness: null);
      await scene.openMore();
      await scene.under('音量均衡');
      await tester.tap(scene.row('音量均衡'));
      await tester.pumpAndSettle();
      await tester.tap(scene.row('高动态 (-24 LUFS)'));
      await tester.pumpAndSettle();
      expect(
        find.text('音量均衡：高动态 (-24 LUFS)（本视频无响度数据，不调整）'),
        findsOneWidget,
      );
      await scene.toastGone();

      exo.facts.setAudio({'mime': 'audio/eac3', 'codecs': 'ec-3'});
      await scene.openMore();
      expect(await scene.under('音量均衡'), '当前：直通不调整');
      await tester.tap(scene.row('音量均衡'));
      await tester.pumpAndSettle();
      expect(
        find.text('当前音轨（ec-3）直通到本机的音频输出，不做音量均衡'),
        findsOneWidget,
      );
      expect(scene.row('高动态 (-24 LUFS)'), findsNothing);
      await scene.toastGone();
      await exo.dispose();
    });

    testWidgets('a downloaded video has it too', (tester) async {
      final _Scene scene = _Scene(tester, intro: _Local());
      scene.page.cid.value = 3002;
      await scene.pump();
      final TvExoPlayer exo = await scene.exo();
      await scene.openMore();
      expect(await scene.under('音量均衡'), '当前：关闭');
      await exo.dispose();
    });

    testWidgets('mpv has none, nor has the TV, whose HUD has it', (
      tester,
    ) async {
      final _Scene scene = _Scene(tester);
      await scene.pump();
      await GStorage.setting.put(TvExoChoice.key, TvExoChoice.mpv);
      tester.view.physicalSize = const Size(1216, 6000);
      await scene.openMore();
      expect(find.text('播放顺序'), findsOneWidget);
      expect(find.text('音量均衡'), findsNothing);
      Get.back();
      await tester.pumpAndSettle();

      await GStorage.setting.delete(TvExoChoice.key);
      final TvExoPlayer exo = await scene.exo();
      await scene.openMore();
      expect(find.text('音量均衡'), findsOneWidget);
      Get.back();
      await tester.pumpAndSettle();

      TvPlatform.setTvModeForTesting(true);
      await scene.openMore();
      expect(find.text('播放顺序'), findsOneWidget);
      expect(find.text('音量均衡'), findsNothing);
      await exo.dispose();
    });
  });

  group('the title in fullscreen', () {
    testWidgets('a video with its part, following a change of part', (
      tester,
    ) async {
      final _Scene scene = _Scene(tester);
      await scene.pump();
      expect(scene.title, '视频名 · P2 下');
      scene.page.cid.value = 1001;
      await tester.pump();
      expect(scene.title, '视频名 · P1 上');

      // One part: the video's name alone, as before.
      scene.intro!.videoDetail.value = VideoDetailData(
        title: '单个视频',
        videos: 1,
        pages: [Part(cid: 1001, page: 1, part: 'final_v2')],
      );
      await tester.pump();
      expect(scene.title, '单个视频');
    });

    testWidgets('a 番剧 with its episode, a PV outside the list too', (
      tester,
    ) async {
      final _Scene scene = _Scene(tester, intro: _Pgc());
      scene.page.cid.value = 2002;
      await scene.pump();
      expect(scene.title, '番名 · 第2话 归来');
      scene.page.cid.value = 2009;
      scene.intro!.videoDetail
        ..value.title = 'PV1'
        ..refresh();
      await tester.pump();
      expect(scene.title, '番名 · PV1');
    });

    testWidgets('a downloaded video with its part', (tester) async {
      final _Scene scene = _Scene(tester, intro: _Local());
      scene.page.cid.value = 3002;
      await scene.pump();
      expect(scene.title, '视频名 · 下');
      scene.page.cid.value = 3003;
      scene.intro!.videoDetail
        ..value.title = '单个视频'
        ..refresh();
      await tester.pump();
      expect(scene.title, '单个视频');
    });

    // No known video has either; the page would read ` · P2 下` and `P 下`.
    testWidgets('a part without the video\'s name, or without its number', (
      tester,
    ) async {
      final _Ugc intro = _Ugc();
      final _Scene scene = _Scene(tester, intro: intro);
      await scene.pump();
      for (final (String? title, int? page, String full) in const [
        (null, 2, 'P2 下'),
        ('', 2, 'P2 下'),
        ('视频名', null, '视频名 · 下'),
        (null, null, '下'),
        // Said once, as a 番剧's is.
        ('下', null, '下'),
      ]) {
        intro.videoDetail
          ..value.title = title
          ..value.pages!.last.page = page
          ..refresh();
        await tester.pump();
        expect(scene.title, full);
        // The TV's HUD says the same.
        expect(TvTouchPlayer.fullTitle(intro, 1002), full);
      }
    });

    testWidgets('the TV\'s header keeps upstream\'s, and its HUD its own', (
      tester,
    ) async {
      TvPlatform.setTvModeForTesting(true);
      final _Pgc intro = _Pgc();
      final _Scene scene = _Scene(tester, intro: intro);
      scene.page.cid.value = 2002;
      await scene.pump();
      expect(scene.title, '第2话 归来');
      expect(TvTouchPlayer.fullTitle(intro, 2002), '番名 · 第2话 归来');
      expect(TvTouchPlayer.fullTitle(intro, 2009), '番名');
      expect(TvTouchPlayer.fullTitle(_Ugc(), 1002), '视频名 · P2 下');
      expect(TvTouchPlayer.fullTitle(null, 1002), '');
    });
  });

  group('稍后再看 in 更多设置', () {
    const String add = '添加至「稍后再看」';
    const String added = '已在稍后再看';

    testWidgets('says when the video is already there, on mpv too', (
      tester,
    ) async {
      final _Ugc intro = _Ugc();
      final _Scene scene = _Scene(tester, intro: intro);
      await scene.pump();
      await scene.openMore();
      expect(find.text(added), findsNothing);
      await tester.tap(scene.row(add));
      await tester.pumpAndSettle();
      expect(intro.viewLaterCount, 1);

      await scene.openMore();
      expect(find.text(add), findsNothing);
      expect(tester.widget<ListTile>(scene.row(added)).selected, isTrue);
      expect(find.byIcon(Icons.watch_later_rounded), findsOneWidget);
      // A tap takes it out again, and closes the sheet.
      await tester.tap(scene.row(added));
      await tester.pumpAndSettle();
      expect(find.text('定时关闭'), findsNothing);
      expect(intro.viewLaterCount, 2);
      expect(intro.hasLater.value, isFalse);

      await scene.openMore();
      expect(find.text(add), findsOneWidget);
    });

    // Upstream's own controller, and what it sends: its list is every
    // download, so the next one is often another video.
    testWidgets('a downloaded video\'s parts share it, and the next video '
        'starts without it', (tester) async {
      final List<(String, Object?)> sent = [];
      final sender = InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.data case final Map data) {
            sent.add((options.path, data['bvid'] ?? data['resources']));
          }
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              // A new account's own request reads `data`.
              data: {'code': 0, 'data': {}},
            ),
          );
        },
      );
      Request();
      Request.dio.interceptors.insert(0, sender);
      addTearDown(() => Request.dio.interceptors.remove(sender));
      Get.routing.args = {'heroTag': _tag};
      addTearDown(() => Get.routing.args = null);

      final LocalIntroController intro = LocalIntroController();
      final _Scene scene = _Scene(tester, intro: intro);
      scene.page.cid.value = 3001;
      Get
        ..put<VideoDetailController>(scene.page, tag: _tag)
        ..put<DownloadController>(_Downloads());
      await scene.pump();

      Future<void> tapRow(String title) async {
        await tester.tap(scene.row(title));
        await tester.pumpAndSettle();
        await scene.toastGone();
      }

      await scene.openMore();
      await tapRow(add);
      expect(sent, [(Api.toViewLater, 'BV1')]);

      // 下一集 is the same video's second part.
      expect(intro.nextPlay(), isTrue);
      await scene.openMore();
      expect(scene.title, '视频名 · 下');
      expect(find.text(added), findsOneWidget);
      Get.back();
      await tester.pumpAndSettle();

      // And then another video, which a tap adds and doesn't take out.
      expect(intro.nextPlay(), isTrue);
      await scene.openMore();
      expect(scene.title, '另一个视频');
      expect(find.text(added), findsNothing);
      sent.clear();
      await tapRow(add);
      expect(sent, [(Api.toViewLater, 'BV2')]);
      await scene.openMore();
      await tapRow(added);
      expect(sent.last, (Api.toViewDel, 2));
    });

    testWidgets('the TV\'s 完整设置 keeps upstream\'s row', (tester) async {
      TvPlatform.setTvModeForTesting(true);
      final _Ugc intro = _Ugc()..hasLater.value = true;
      final _Scene scene = _Scene(tester, intro: intro);
      await scene.pump();
      await scene.openMore();
      expect(find.text(add), findsOneWidget);
      expect(find.text(added), findsNothing);
    });
  });
}
