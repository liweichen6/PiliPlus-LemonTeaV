import 'dart:async';
import 'dart:ui' as ui;

import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models_new/video/video_shot/data.dart';
import 'package:PiliPlus/tv/tv_hud_color_tile.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'tv_hud_test_harness.dart';

VideoShotData _makeShot({
  int imgXLen = 10,
  int imgYLen = 10,
  double imgXSize = 480,
  double imgYSize = 270,
  List<String>? image,
  List<int>? index,
}) {
  final List<String> urls =
      image ??
      const [
        'https://example.com/sheet0.jpg',
        'https://example.com/sheet1.jpg',
        'https://example.com/sheet2.jpg',
      ];
  final int total = urls.length * imgXLen * imgYLen;
  return VideoShotData(
    imgXLen: imgXLen,
    imgYLen: imgYLen,
    imgXSize: imgXSize,
    imgYSize: imgYSize,
    image: urls,
    index: index ?? List<int>.generate(total + 1, (int i) => i * 5),
  );
}

Future<ui.Image> _makeTestImage({
  int width = 200,
  int height = 100,
  Color color = const Color(0xFF3366CC),
}) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = color,
  );
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(width, height);
  picture.dispose();
  return image;
}

Future<TvDecodedPreviewSheet> _makeSheet({
  int width = 480,
  int height = 270,
  int imgXLen = 10,
  int imgYLen = 10,
  Color color = const Color(0xFF3366CC),
}) async {
  final ui.Image image = await _makeTestImage(
    width: width,
    height: height,
    color: color,
  );
  return TvDecodedPreviewSheet(
    image: image,
    cellWidth: width / imgXLen,
    cellHeight: height / imgYLen,
    decodedWidth: width,
    decodedHeight: height,
  );
}

class _SeekPreviewVideoDetailController extends FakeVideoDetailController {
  _SeekPreviewVideoDetailController({
    required super.plPlayerController,
    this.customBvid = 'BV1test0001',
  });

  final String customBvid;

  @override
  String get bvid => customBvid;
}

Future<TvHudActionSource> _pumpStyledVideoHud(
  WidgetTester tester, {
  required TvHudStyle style,
  required FakePlPlayerController pl,
  required _SeekPreviewVideoDetailController vdc,
  required FakeUgcIntroController intro,
  double textScale = 1.0,
  Size logicalSize = const Size(1920, 1080),
  VoidCallback? onRefresh,
}) async {
  tester.view.physicalSize = logicalSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final FakeUpstream upstream = FakeUpstream(header: FakeHeaderPanels());
  await tester.pumpWidget(
    GetMaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      navigatorObservers: [FlutterSmartDialog.observer],
      builder: FlutterSmartDialog.init(
        builder: (BuildContext context, Widget? child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: Scaffold(
        body: TvPlayerHud(
          plPlayerController: pl,
          introController: intro,
          onSendDanmaku: () {},
          onRefresh: onRefresh,
          debugUpstream: upstream,
          debugStyle: style,
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return tester.state(find.byType(TvPlayerHud)) as TvHudActionSource;
}

void main() {
  setUpHudTestEnvironment();

  setUp(() async {
    TvHudSeekPreview.debugFetcher = null;
    TvHudSeekPreview.debugDownloader = null;
    TvHudSeekPreview.debugDecoder = null;
    await GStorage.setting.delete(SettingBoxKey.showSeekPreview);
    await GStorage.setting.delete(TvHudStyle.styleKey);
    await GStorage.setting.delete(TvHudColorResolver.modeKey);
  });

  tearDown(() {
    TvHudSeekPreview.debugFetcher = null;
    TvHudSeekPreview.debugDownloader = null;
    TvHudSeekPreview.debugDecoder = null;
  });

  group('TvHudSeekPreview math and decoding', () {
    test('frameLocation uses imgXLen as row stride (non-square 10x5 grid)', () {
      // 10 columns x 5 rows = 50 frames per sheet.
      final VideoShotData shot = _makeShot(
        imgXLen: 10,
        imgYLen: 5,
        image: const ['https://example.com/s0.jpg', 'https://example.com/s1.jpg'],
        index: List<int>.generate(102, (int i) => i),
      );
      // targetSeconds=0 -> length(<=0)=1 -> raw=-1 -> clamped 0.
      expect(
        TvHudSeekPreview.frameLocation(shot, 0),
        (index: 0, page: 0, x: 0, y: 0),
      );
      // targetSeconds=13 -> length(<=13)=14 -> raw=12 -> x=12%10=2, y=12~/10=1
      // (upstream's imgYLen typo would wrongly give y=12~/5=2).
      expect(
        TvHudSeekPreview.frameLocation(shot, 13),
        (index: 12, page: 0, x: 2, y: 1),
      );
      // targetSeconds=51 -> index=50 -> page 1, align=0 -> (0, 0).
      expect(
        TvHudSeekPreview.frameLocation(shot, 51),
        (index: 50, page: 1, x: 0, y: 0),
      );
      // targetSeconds=999 -> clamped to maxIdx=99 -> page 1, align=49 -> (9, 4).
      expect(
        TvHudSeekPreview.frameLocation(shot, 999),
        (index: 99, page: 1, x: 9, y: 4),
      );
      // Invalid metadata returns null.
      expect(
        TvHudSeekPreview.frameLocation(
          _makeShot(image: const [], index: const [0, 5]),
          0,
        ),
        isNull,
      );
      expect(
        TvHudSeekPreview.frameLocation(
          _makeShot(imgXLen: 0, imgYLen: 5),
          0,
        ),
        isNull,
      );
      expect(
        TvHudSeekPreview.frameLocation(
          _makeShot(index: const []),
          0,
        ),
        isNull,
      );
    });

    test('computeTargetWidth downscales 4800 to 2400 and never upscales', () {
      expect(
        TvHudSeekPreview.computeTargetWidth(encodedWidth: 4800, imgXLen: 10),
        2400,
      );
      expect(
        TvHudSeekPreview.computeTargetWidth(encodedWidth: 2400, imgXLen: 10),
        isNull,
      );
      expect(
        TvHudSeekPreview.computeTargetWidth(encodedWidth: 1600, imgXLen: 10),
        isNull,
      );
      expect(
        TvHudSeekPreview.computeTargetWidth(encodedWidth: 1200, imgXLen: 4),
        960,
      );
    });

    testWidgets(
      '2-sheet LRU promotes hits, preserves active sheet, and defers dispose',
      (WidgetTester tester) async {
        final Map<String, ui.Image> created = <String, ui.Image>{};
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                Success<VideoShotData>(_makeShot());
        TvHudSeekPreview.debugDecoder =
            (
              String url, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) async {
              final TvDecodedPreviewSheet sheet = await _makeSheet(
                imgXLen: imgXLen,
                imgYLen: imgYLen,
              );
              created[url] = sheet.image;
              return sheet;
            };

        final TvHudSeekPreview preview = TvHudSeekPreview();
        addTearDown(preview.dispose);
        preview.attachVideo(bvid: 'BV1lru', cid: 1);
        await tester.pump();

        // Load page 0 (0s), then page 1 (505s -> index 100).
        preview.onSeek(0);
        await tester.pump();
        preview.onSeek(505);
        await tester.pump();
        expect(preview.cachedPages, [0, 1]);

        // View page 0 -> promotes 0 to MRU and marks it _activePage.
        final frame0 = preview.frameFor(0);
        expect(frame0, isNotNull);
        expect(preview.cachedPages, [1, 0]);
        expect(preview.activePage, 0);

        // Load page 2 (1005s -> index 200) -> evicts page 1 (LRU & non-active), keeps [0, 2].
        preview.onSeek(1005);
        await tester.pump();
        expect(preview.cachedPages, [0, 2]);
        expect(preview.pendingDisposeCount, 1);

        // Deferred dispose runs cleanly after the frame.
        await tester.pump();
        expect(preview.pendingDisposeCount, 0);
        expect(created['https://example.com/sheet1.jpg']!.debugDisposed, isTrue);
        expect(created['https://example.com/sheet0.jpg']!.debugDisposed, isFalse);
        expect(created['https://example.com/sheet2.jpg']!.debugDisposed, isFalse);

        // Active page protection: even when page 0 is oldest, loading page 1
        // again evicts page 2 (non-active), NOT active page 0.
        expect(preview.cachedPages, [0, 2]);
        expect(preview.activePage, 0);
        preview.onSeek(505);
        await tester.pump();
        await tester.pump();
        expect(preview.cachedPages, [0, 1]);
        expect(created['https://example.com/sheet2.jpg']!.debugDisposed, isTrue);
        expect(created['https://example.com/sheet0.jpg']!.debugDisposed, isFalse);
      },
    );

    testWidgets(
      'stale async decode disposes immediately after video change, toggle off, and dispose',
      (WidgetTester tester) async {
        Completer<TvDecodedPreviewSheet?>? pendingDecode;
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                Success<VideoShotData>(_makeShot());
        TvHudSeekPreview.debugDecoder =
            (
              String url, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) => pendingDecode!.future;

        final TvHudSeekPreview preview = TvHudSeekPreview()
          ..attachVideo(bvid: 'BV1gen1', cid: 1);
        await tester.pump();

        // Case 1: video change invalidates in-flight decode.
        pendingDecode = Completer<TvDecodedPreviewSheet?>();
        preview.onSeek(0);
        await tester.pump();
        preview.attachVideo(bvid: 'BV1gen2', cid: 2);
        final ui.Image stale1 = await _makeTestImage();
        pendingDecode.complete(
          TvDecodedPreviewSheet(
            image: stale1,
            cellWidth: 20,
            cellHeight: 10,
            decodedWidth: 200,
            decodedHeight: 100,
          ),
        );
        await tester.pump();
        expect(stale1.debugDisposed, isTrue);
        expect(preview.cachedSheetCount, 0);

        // Case 2: toggle OFF invalidates in-flight decode.
        pendingDecode = Completer<TvDecodedPreviewSheet?>();
        preview.onSeek(0);
        await tester.pump();
        preview.setEnabled(false);
        final ui.Image stale2 = await _makeTestImage();
        pendingDecode.complete(
          TvDecodedPreviewSheet(
            image: stale2,
            cellWidth: 20,
            cellHeight: 10,
            decodedWidth: 200,
            decodedHeight: 100,
          ),
        );
        await tester.pump();
        expect(stale2.debugDisposed, isTrue);
        expect(preview.cachedSheetCount, 0);

        // Case 3: dispose() invalidates in-flight decode.
        preview.setEnabled(true, bvid: 'BV1gen3', cid: 3);
        await tester.pump();
        pendingDecode = Completer<TvDecodedPreviewSheet?>();
        preview.onSeek(0);
        await tester.pump();
        preview.dispose();
        final ui.Image stale3 = await _makeTestImage();
        pendingDecode.complete(
          TvDecodedPreviewSheet(
            image: stale3,
            cellWidth: 20,
            cellHeight: 10,
            decodedWidth: 200,
            decodedHeight: 100,
          ),
        );
        await tester.pump();
        expect(stale3.debugDisposed, isTrue);
      },
    );

    testWidgets(
      'serialized queue skips decoding superseded intermediate pages during download',
      (WidgetTester tester) async {
        final Map<String, Completer<String?>> downloads =
            <String, Completer<String?>>{};
        final List<String> decodedUrls = <String>[];

        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                Success<VideoShotData>(_makeShot());
        TvHudSeekPreview.debugDownloader = (String url) {
          final Completer<String?> c = Completer<String?>();
          downloads[url] = c;
          return c.future;
        };
        TvHudSeekPreview.debugDecoder =
            (
              String path, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) {
              decodedUrls.add(path);
              return _makeSheet(imgXLen: imgXLen, imgYLen: imgYLen);
            };

        final TvHudSeekPreview preview = TvHudSeekPreview();
        addTearDown(preview.dispose);
        preview.attachVideo(bvid: 'BV1queue', cid: 1);
        await tester.pump();

        // Jump 0 -> 1 -> 2 while page 0's download is still in flight.
        preview.onSeek(0); // page 0
        await tester.pump();
        preview
          ..onSeek(505) // page 1 (superseded)
          ..onSeek(1005); // page 2 (latest)

        // Finish page 0 download -> superseded, must skip decode and move to 2.
        downloads['https://example.com/sheet0.jpg']!.complete('disk://sheet0');
        await tester.pump();
        expect(decodedUrls, isEmpty);
        expect(downloads.containsKey('https://example.com/sheet1.jpg'), isFalse);
        expect(downloads.containsKey('https://example.com/sheet2.jpg'), isTrue);

        // Finish page 2 download -> decoded once; page 1 was never decoded.
        downloads['https://example.com/sheet2.jpg']!.complete('disk://sheet2');
        await tester.pump();
        expect(decodedUrls, ['disk://sheet2']);
        expect(preview.cachedPages, [2]);
      },
    );
  });

  group('TvPlayerHud seek preview toggle and styles', () {
    testWidgets(
      '缩略图预览 appears in video ⋮ menu under 其他, hides in live and local file, and toggles cleanly',
      (WidgetTester tester) async {
        final List<ui.Image> decodedImages = <ui.Image>[];
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                Success<VideoShotData>(_makeShot());
        TvHudSeekPreview.debugDecoder =
            (
              String url, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) async {
              final TvDecodedPreviewSheet sheet = await _makeSheet(
                imgXLen: imgXLen,
                imgYLen: imgYLen,
              );
              decodedImages.add(sheet.image);
              return sheet;
            };

        final FakePlPlayerController pl = FakePlPlayerController()
          ..duration.value = 1500
          ..fakePlayer.playerState.duration = const Duration(seconds: 1500)
          ..isFullScreen.value = true;
        final _SeekPreviewVideoDetailController vdc =
            _SeekPreviewVideoDetailController(plPlayerController: pl);
        final FakeUgcIntroController intro = FakeUgcIntroController(
          videoDetailCtr: vdc,
        );
        final TvHudActionSource source = await _pumpStyledVideoHud(
          tester,
          style: TvHudStyle.cinema,
          pl: pl,
          vdc: vdc,
          intro: intro,
        );

        // Available in video action table and enabled by default.
        final TvHudAction initial = hudOne(source, TvHudActionId.seekPreview);
        expect(initial.id.group, TvHudMenuGroup.other);
        expect(initial.label, '缩略图预览: 开');
        expect(initial.active, isTrue);

        // Seek shows the preview image.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsOneWidget);
        expect(decodedImages, isNotEmpty);

        // Toggle OFF through the action (same callback as ⋮ menu entry).
        initial.onPressed();
        await tester.pump();
        await tester.pump();
        expect(GStorage.setting.get(SettingBoxKey.showSeekPreview), isFalse);
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsNothing);
        expect(decodedImages.every((ui.Image img) => img.debugDisposed), isTrue);

        // Toggle back ON -> re-prefetches and shows preview again.
        final TvHudAction turnedOff = hudOne(source, TvHudActionId.seekPreview);
        expect(turnedOff.label, '缩略图预览: 关');
        expect(turnedOff.active, isFalse);
        turnedOff.onPressed();
        await tester.pump();
        await tester.pump();
        expect(GStorage.setting.get(SettingBoxKey.showSeekPreview), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsOneWidget);

        // Local file video hides the entry.
        vdc.isFileSource = true;
        expect(source.resolveAction(TvHudActionId.seekPreview), isEmpty);

        // Live room hides the entry.
        final ActionScene liveScene = hudLiveScene(fullScreen: true);
        final TvHudActionSource liveSource = await liveScene.pump(tester);
        expect(liveSource.resolveAction(TvHudActionId.seekPreview), isEmpty);

        // Drain SmartDialog toast timers from the two toggle presses.
        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
      },
    );

    for (final TvHudStyle style in TvHudStyle.values) {
      for (final bool buttonsAboveBar in const [false, true]) {
        testWidgets(
          '${style.name} renders seek preview without overflow (buttonsAboveBar=$buttonsAboveBar)',
          (WidgetTester tester) async {
            hudSaveGroups(
              TvHudGroups.defaults.copyWith(buttonsAboveBar: buttonsAboveBar),
            );
            TvHudSeekPreview.debugFetcher =
                ({required String bvid, required int cid}) async =>
                    Success<VideoShotData>(_makeShot());
            TvHudSeekPreview.debugDecoder =
                (
                  String url, {
                  required int imgXLen,
                  required int imgYLen,
                  required double imgXSize,
                  required double imgYSize,
                }) => _makeSheet(imgXLen: imgXLen, imgYLen: imgYLen);

            final FakePlPlayerController pl = FakePlPlayerController()
              ..duration.value = 1500
              ..fakePlayer.playerState.duration = const Duration(seconds: 1500)
              ..isFullScreen.value = true;
            final _SeekPreviewVideoDetailController vdc =
                _SeekPreviewVideoDetailController(plPlayerController: pl);
            final FakeUgcIntroController intro = FakeUgcIntroController(
              videoDetailCtr: vdc,
            );
            await _pumpStyledVideoHud(
              tester,
              style: style,
              pl: pl,
              vdc: vdc,
              intro: intro,
              textScale: 1.6,
            );

            // Open HUD and seek.
            await tester.sendKeyEvent(menuKey);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 200));
            await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
            await tester.pump();
            await tester.pump();

            expect(
              find.byKey(TvPlayerHud.seekPreviewImageKey),
              findsOneWidget,
              reason: '${style.name} open-HUD seek preview',
            );
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets(
        '${style.name} renders hidden-HUD seek preview with 9:16 frame and 1.6x text',
        (WidgetTester tester) async {
          TvHudSeekPreview.debugFetcher =
              ({required String bvid, required int cid}) async =>
                  Success<VideoShotData>(
                    _makeShot(imgXSize: 270, imgYSize: 480),
                  );
          TvHudSeekPreview.debugDecoder =
              (
                String url, {
                required int imgXLen,
                required int imgYLen,
                required double imgXSize,
                required double imgYSize,
              }) => _makeSheet(
                width: 270 * imgXLen,
                height: 480 * imgYLen,
                imgXLen: imgXLen,
                imgYLen: imgYLen,
              );

          final FakePlPlayerController pl = FakePlPlayerController()
            ..duration.value = 1500
            ..fakePlayer.playerState.duration = const Duration(seconds: 1500)
            ..isFullScreen.value = true;
          final _SeekPreviewVideoDetailController vdc =
              _SeekPreviewVideoDetailController(plPlayerController: pl);
          final FakeUgcIntroController intro = FakeUgcIntroController(
            videoDetailCtr: vdc,
          );
          await _pumpStyledVideoHud(
            tester,
            style: style,
            pl: pl,
            vdc: vdc,
            intro: intro,
            textScale: 1.6,
          );

          // Hidden-HUD seek.
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pump();
          await tester.pump();

          expect(
            find.byKey(TvPlayerHud.seekPreviewImageKey),
            findsOneWidget,
            reason: '${style.name} hidden-HUD seek preview',
          );
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'seek step rebuild isolation: title element does not rebuild on seek steps',
      (WidgetTester tester) async {
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                Success<VideoShotData>(_makeShot());
        TvHudSeekPreview.debugDecoder =
            (
              String url, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) => _makeSheet(imgXLen: imgXLen, imgYLen: imgYLen);

        final FakePlPlayerController pl = FakePlPlayerController()
          ..duration.value = 1500
          ..fakePlayer.playerState.duration = const Duration(seconds: 1500)
          ..isFullScreen.value = true;
        final _SeekPreviewVideoDetailController vdc =
            _SeekPreviewVideoDetailController(plPlayerController: pl);
        final FakeUgcIntroController intro = FakeUgcIntroController(
          videoDetailCtr: vdc,
        );
        await _pumpStyledVideoHud(
          tester,
          style: TvHudStyle.cinema,
          pl: pl,
          vdc: vdc,
          intro: intro,
        );

        await tester.sendKeyEvent(menuKey);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final Widget titleBefore = tester.widget(
          find.byKey(TvPlayerHud.titleKey),
        );
        final Widget bottomBefore = tester.widget(
          find.byKey(TvPlayerHud.bottomGroupKey),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();

        expect(
          tester.widget(find.byKey(TvPlayerHud.titleKey)),
          same(titleBefore),
        );
        expect(
          tester.widget(find.byKey(TvPlayerHud.bottomGroupKey)),
          same(bottomBefore),
        );
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsOneWidget);
      },
    );

    testWidgets(
      'R1-1: didUpdateWidget with new video while seek preview is mounted does not notify during build and clears stale sheet post-frame',
      (WidgetTester tester) async {
        final List<ui.Image> images = <ui.Image>[];
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                bvid == 'BV1test0001'
                ? Success<VideoShotData>(_makeShot())
                : const Error('no preview');
        TvHudSeekPreview.debugDecoder =
            (
              String url, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) async {
              final TvDecodedPreviewSheet sheet = await _makeSheet(
                imgXLen: imgXLen,
                imgYLen: imgYLen,
              );
              images.add(sheet.image);
              return sheet;
            };

        final FakePlPlayerController pl = FakePlPlayerController()
          ..duration.value = 1500
          ..fakePlayer.playerState.duration = const Duration(seconds: 1500)
          ..isFullScreen.value = true;
        final _SeekPreviewVideoDetailController vdc1 =
            _SeekPreviewVideoDetailController(
              plPlayerController: pl,
              customBvid: 'BV1test0001',
            );
        final FakeUgcIntroController intro1 = FakeUgcIntroController(
          videoDetailCtr: vdc1,
        );
        final _SeekPreviewVideoDetailController vdc2 =
            _SeekPreviewVideoDetailController(
              plPlayerController: pl,
              customBvid: 'BV1test0002',
            )..cid.value = 2;
        final FakeUgcIntroController intro2 = FakeUgcIntroController(
          videoDetailCtr: vdc2,
        );

        await _pumpStyledVideoHud(
          tester,
          style: TvHudStyle.cinema,
          pl: pl,
          vdc: vdc1,
          intro: intro1,
        );

        // Seek so _TvSeekPreviewImage is mounted and listening.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsOneWidget);
        expect(images, hasLength(1));

        // Rebuild TvPlayerHud with a new video while seek banner is still visible.
        await _pumpStyledVideoHud(
          tester,
          style: TvHudStyle.cinema,
          pl: pl,
          vdc: vdc2,
          intro: intro2,
        );
        expect(tester.takeException(), isNull);
        // Pump post-frame so deferred attachVideo/clear and image disposal run.
        await tester.pump();
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsNothing);
        expect(images.single.debugDisposed, isTrue);
      },
    );

    testWidgets(
      'R1-2: 监看 seek flag sizes naturally when preview metadata fails',
      (WidgetTester tester) async {
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                const Error('no preview');

        final FakePlPlayerController pl = FakePlPlayerController()
          ..duration.value = 1500
          ..fakePlayer.playerState.duration = const Duration(seconds: 1500)
          ..isFullScreen.value = true;
        final _SeekPreviewVideoDetailController vdc =
            _SeekPreviewVideoDetailController(plPlayerController: pl);
        final FakeUgcIntroController intro = FakeUgcIntroController(
          videoDetailCtr: vdc,
        );
        await _pumpStyledVideoHud(
          tester,
          style: TvHudStyle.timeline,
          pl: pl,
          vdc: vdc,
          intro: intro,
          textScale: 1.4,
        );

        await tester.sendKeyEvent(menuKey);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();

        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsNothing);
        final Size flagSize = tester.getSize(
          find.byKey(TvPlayerHud.seekPreviewKey),
        );
        expect(flagSize.width, isNot(TvHudSeekPreview.maxPreviewWidth));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('R1-3: attachVideo ignores non-positive cid', (
      WidgetTester tester,
    ) async {
      int fetchCalls = 0;
      TvHudSeekPreview.debugFetcher =
          ({required String bvid, required int cid}) async {
            fetchCalls++;
            return Success<VideoShotData>(_makeShot());
          };

      final TvHudSeekPreview preview = TvHudSeekPreview();
      addTearDown(preview.dispose);
      preview.attachVideo(bvid: 'BV1zero', cid: 0);
      await tester.pump();
      expect(fetchCalls, 0);

      preview.attachVideo(bvid: 'BV1neg', cid: -5);
      await tester.pump();
      expect(fetchCalls, 0);
    });

    testWidgets(
      'R1-4: prefetchMetadata replays pending seek before onMetadataReady',
      (WidgetTester tester) async {
        final Completer<LoadingState<VideoShotData>> fetcher =
            Completer<LoadingState<VideoShotData>>();
        final List<String> downloadedUrls = <String>[];
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) => fetcher.future;
        TvHudSeekPreview.debugDownloader = (String url) {
          downloadedUrls.add(url);
          return Completer<String?>().future;
        };

        final TvHudSeekPreview preview = TvHudSeekPreview();
        addTearDown(preview.dispose);
        preview.onMetadataReady = () {
          preview.warmAt(0); // page 0
        };
        preview
          ..attachVideo(bvid: 'BV1replay', cid: 1)
          ..onSeek(1005); // page 2

        fetcher.complete(Success<VideoShotData>(_makeShot()));
        await tester.pump();

        expect(downloadedUrls, ['https://example.com/sheet2.jpg']);
      },
    );

    testWidgets(
      'R1-5: clear() defers disposing displayed sheet images until post-frame',
      (WidgetTester tester) async {
        final List<ui.Image> created = <ui.Image>[];
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                Success<VideoShotData>(_makeShot());
        TvHudSeekPreview.debugDecoder =
            (
              String url, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) async {
              final TvDecodedPreviewSheet sheet = await _makeSheet(
                imgXLen: imgXLen,
                imgYLen: imgYLen,
              );
              created.add(sheet.image);
              return sheet;
            };

        final TvHudSeekPreview preview = TvHudSeekPreview();
        addTearDown(preview.dispose);
        preview.attachVideo(bvid: 'BV1defer', cid: 1);
        await tester.pump();
        preview.onSeek(0);
        await tester.pump();

        expect(created, hasLength(1));
        expect(preview.cachedSheetCount, 1);

        preview.clear();
        expect(preview.cachedSheetCount, 0);
        expect(created.single.debugDisposed, isFalse);

        await tester.pump();
        expect(created.single.debugDisposed, isTrue);
      },
    );

    testWidgets(
      'M28.8 Low #1: clear() + new seek does not overlap an in-flight download or decode',
      (WidgetTester tester) async {
        final List<Completer<String?>> downloads = <Completer<String?>>[];
        final List<String> downloadUrls = <String>[];
        final List<String> decodedPaths = <String>[];
        int activeWorkers = 0;
        int maxActiveWorkers = 0;

        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                Success<VideoShotData>(
                  _makeShot(
                    image: [
                      'https://example.com/$bvid-sheet0.jpg',
                      'https://example.com/$bvid-sheet1.jpg',
                    ],
                  ),
                );
        TvHudSeekPreview.debugDownloader = (String url) {
          activeWorkers++;
          if (activeWorkers > maxActiveWorkers) {
            maxActiveWorkers = activeWorkers;
          }
          downloadUrls.add(url);
          final Completer<String?> c = Completer<String?>();
          downloads.add(c);
          return c.future.whenComplete(() => activeWorkers--);
        };
        TvHudSeekPreview.debugDecoder =
            (
              String path, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) {
              decodedPaths.add(path);
              return _makeSheet(imgXLen: imgXLen, imgYLen: imgYLen);
            };

        final TvHudSeekPreview preview = TvHudSeekPreview();
        addTearDown(preview.dispose);
        preview.attachVideo(bvid: 'BV1first', cid: 1);
        await tester.pump();

        // Start download #1 and leave it in flight.
        preview.onSeek(0);
        await tester.pump();
        expect(downloadUrls, ['https://example.com/BV1first-sheet0.jpg']);
        expect(activeWorkers, 1);

        // Switch videos (calls clear()) and seek immediately while #1 is still
        // in flight: a second worker must NOT start until #1 finishes.
        preview.attachVideo(bvid: 'BV1second', cid: 2);
        await tester.pump();
        preview.onSeek(0);
        await tester.pump();
        expect(downloadUrls, ['https://example.com/BV1first-sheet0.jpg']);
        expect(activeWorkers, 1);
        expect(maxActiveWorkers, 1);

        // Complete stale download #1 -> discarded without decoding, and finally
        // re-kicks the queued request for BV1second with zero overlap.
        downloads[0].complete('disk://first-sheet0');
        await tester.pump();
        expect(decodedPaths, isEmpty);
        expect(downloadUrls, [
          'https://example.com/BV1first-sheet0.jpg',
          'https://example.com/BV1second-sheet0.jpg',
        ]);
        expect(activeWorkers, 1);
        expect(maxActiveWorkers, 1);

        // Complete download #2 -> decodes and caches BV1second cleanly.
        downloads[1].complete('disk://second-sheet0');
        await tester.pump();
        expect(activeWorkers, 0);
        expect(maxActiveWorkers, 1);
        expect(decodedPaths, ['disk://second-sheet0']);
        expect(preview.cachedPages, [0]);
        expect(preview.frameFor(0), isNotNull);

        // Also verify non-overlap when a decode (not download) is in flight
        // across clear() + new seek, and that the stale decoded image disposes.
        final List<Completer<TvDecodedPreviewSheet?>> decodes =
            <Completer<TvDecodedPreviewSheet?>>[];
        int activeDecodes = 0;
        int maxActiveDecodes = 0;
        TvHudSeekPreview.debugDownloader = null;
        TvHudSeekPreview.debugDecoder =
            (
              String url, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) {
              activeDecodes++;
              if (activeDecodes > maxActiveDecodes) {
                maxActiveDecodes = activeDecodes;
              }
              final Completer<TvDecodedPreviewSheet?> c =
                  Completer<TvDecodedPreviewSheet?>();
              decodes.add(c);
              return c.future.whenComplete(() => activeDecodes--);
            };

        preview.attachVideo(bvid: 'BV1decA', cid: 3);
        await tester.pump();
        preview.onSeek(0);
        await tester.pump();
        expect(decodes, hasLength(1));
        expect(activeDecodes, 1);

        // clear() + re-attach + seek while decode #1 is still awaiting.
        preview.attachVideo(bvid: 'BV1decB', cid: 4);
        await tester.pump();
        preview.onSeek(0);
        await tester.pump();
        expect(decodes, hasLength(1));
        expect(maxActiveDecodes, 1);

        final TvDecodedPreviewSheet staleSheet = await _makeSheet();
        decodes[0].complete(staleSheet);
        await tester.pump();
        expect(staleSheet.image.debugDisposed, isTrue);
        expect(decodes, hasLength(2));
        expect(activeDecodes, 1);
        expect(maxActiveDecodes, 1);

        final TvDecodedPreviewSheet freshSheet = await _makeSheet();
        decodes[1].complete(freshSheet);
        await tester.pump();
        expect(activeDecodes, 0);
        expect(maxActiveDecodes, 1);
        expect(freshSheet.image.debugDisposed, isFalse);
        expect(preview.cachedPages, [0]);
      },
    );

    testWidgets(
      'M28.8 Low #2: failed sprite-sheet page collapses its blank bordered box',
      (WidgetTester tester) async {
        final Map<String, Completer<String?>> downloads =
            <String, Completer<String?>>{};
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                Success<VideoShotData>(_makeShot());
        TvHudSeekPreview.debugDownloader = (String url) {
          final Completer<String?> c = Completer<String?>();
          downloads[url] = c;
          return c.future;
        };
        TvHudSeekPreview.debugDecoder =
            (
              String path, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) => _makeSheet(imgXLen: imgXLen, imgYLen: imgYLen);

        // Unit check on shouldReserveSpaceFor + listener notification.
        final TvHudSeekPreview controller = TvHudSeekPreview();
        addTearDown(controller.dispose);
        expect(controller.shouldReserveSpaceFor(0), isFalse);
        controller.attachVideo(bvid: 'BV1failunit', cid: 1);
        await tester.pump();
        expect(controller.shouldReserveSpaceFor(0), isTrue);
        expect(controller.shouldReserveSpaceFor(505), isTrue);

        int notifications = 0;
        controller
          ..addListener(() => notifications++)
          ..onSeek(0);
        await tester.pump();
        downloads['https://example.com/sheet0.jpg']!.complete(null);
        await tester.pump();
        expect(notifications, greaterThanOrEqualTo(1));
        expect(controller.shouldReserveSpaceFor(0), isFalse);
        // Healthy sibling page still reserves space.
        expect(controller.shouldReserveSpaceFor(505), isTrue);

        // Widget check in cinema HUD (hidden-HUD seek + open-HUD on-bar seek):
        // failing page 0 collapses the 121.5 px placeholder and its outer bezel.
        downloads.clear();
        final FakePlPlayerController pl = FakePlPlayerController()
          ..duration.value = 1500
          ..fakePlayer.playerState.duration = const Duration(seconds: 1500)
          ..isFullScreen.value = true;
        final _SeekPreviewVideoDetailController vdc =
            _SeekPreviewVideoDetailController(
              plPlayerController: pl,
              customBvid: 'BV1failhud',
            );
        final FakeUgcIntroController intro = FakeUgcIntroController(
          videoDetailCtr: vdc,
        );
        await _pumpStyledVideoHud(
          tester,
          style: TvHudStyle.cinema,
          pl: pl,
          vdc: vdc,
          intro: intro,
        );

        final Finder placeholderBoxes = find.byWidgetPredicate(
          (Widget w) =>
              w is Container &&
              w.constraints?.minHeight == TvHudSeekPreview.previewHeight &&
              w.constraints?.maxHeight == TvHudSeekPreview.previewHeight,
        );
        final Finder outerBezel = find.byWidgetPredicate(
          (Widget w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == const Color(0xCC04060A),
        );

        // Seek while HUD is hidden -> sheet0 download pending -> placeholder
        // box (121.5 px tall) is reserved above the seek pill.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(find.byKey(TvPlayerHud.seekPreviewKey), findsOneWidget);
        expect(placeholderBoxes, findsOneWidget);
        expect(outerBezel, findsOneWidget);
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsNothing);

        // Fail sheet0 -> notifyListeners fires and the blank box + outer bezel
        // collapse completely while the seek pill stays visible.
        downloads['https://example.com/sheet0.jpg']!.complete(null);
        await tester.pump();
        await tester.pump();
        expect(placeholderBoxes, findsNothing);
        expect(outerBezel, findsNothing);
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsNothing);
        expect(find.byKey(TvPlayerHud.seekPreviewKey), findsOneWidget);

        // Let hidden-HUD seek expire, open HUD, and seek on-bar on the failed
        // page: neither placeholder box nor 2x2 outer bezel renders.
        await tester.pump(const Duration(seconds: 2));
        await tester.sendKeyEvent(menuKey);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(find.byKey(TvPlayerHud.seekPreviewKey), findsOneWidget);
        expect(placeholderBoxes, findsNothing);
        expect(outerBezel, findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
