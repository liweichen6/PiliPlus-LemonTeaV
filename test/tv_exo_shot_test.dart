// 截图 under ExoPlayer on a phone (docs/tv/PLAN.md, M20.15): what the user
// reads when there's no picture, what's asked of the bridge and when, and
// upstream's own 截图 around it, over a fake bridge; and an HDR picture's own
// JPEG on its way to the album (M20.20). `TvExoShotTest.kt` has the Kotlin
// side.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_source.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_shot.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/image_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

/// Two pixels, red and blue.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAIAAAB7QOjdAAAADUlEQVR4nGP4zwAE/wEHAAH/'
  '4iOeWQAAAABJRU5ErkJggg==',
);

/// Two red pixels, as the bridge's JPEG of an HDR frame.
final Uint8List _jpeg = base64Decode(
  '/9j/4AAQSkZJRgABAgAAAQABAAD/2wBDAAgEBAQEBAUFBQUFBQYGBgYGBgYGBgYGBgYHBwcI'
  'CAgHBwcGBgcHCAgICAkJCQgICAgJCQoKCgwMCwsODg4RERT/xABMAAEBAAAAAAAAAAAAAAAA'
  'AAAABgEBAQAAAAAAAAAAAAAAAAAABgcQAQAAAAAAAAAAAAAAAAAAAAARAQAAAAAAAAAAAAAA'
  'AAAAAAD/wAARCAABAAIDASIAAhEAAxEA/9oADAMBAAIRAxEAPwCLAE1/f//Z',
);

const _hdr = 'HDR 画面的颜色会截不准，暂不支持截图；换成 1080P 等 SDR 画质后可以截图';
const _dolbyVision = '杜比视界画面的颜色会截不准，暂不支持截图；换成 1080P 等 SDR 画质后可以截图';
const _noPicture = '画面还没出来，请稍后再截图';

/// The app doesn't wait for a file to be deleted, and a slow disk takes longer
/// than the event queue does.
Future<void> expectGone(File file) async {
  for (var i = 0; i < 500 && file.existsSync(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(file.existsSync(), isFalse);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = TvExoPlayer.channel;

  late Directory dir;
  final toasts = <String>[];

  /// How the bridge answers a shot, and how often it was asked.
  late FutureOr<Object?> Function() shot;
  late int shots;
  late int gen;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('tv_exo_shot_test_');
    Hive.init(dir.path);
    GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    GStorage.video = await Hive.openBox('video', bytes: Uint8List(0));
    GStorage.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  setUp(() {
    TvExoChoice.androidForTesting = true;
    toasts.clear();
    TvExoPlayer.shotToast = toasts.add;
    shot = () => null;
    shots = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'open') gen = (call.arguments as Map)['gen'];
      if (call.method != 'screenshot') return null;
      shots++;
      return shot();
    });
    addTearDown(() {
      TvExoChoice.androidForTesting = null;
      TvPlatform.setTvModeForTesting(false);
      TvExoPlayer.shotToast = TvExoShot.toast;
      messenger.setMockMethodCallHandler(channel, null);
    });
  });

  Future<void> send(String event, Map<String, Object?> args) =>
      messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          MethodCall(event, {...args, 'gen': gen}),
        ),
        (_) {},
      );

  Future<void> format(String hdr) =>
      send('videoFormat', {'width': 1920, 'height': 1080, 'hdr': hdr});

  Future<void> firstFrame() => send('firstFrame', {'ms': 300});

  /// The bridge's PNG, or another file as it writes one for each shot.
  File file([List<int>? bytes, String kind = 'png']) =>
      File('${dir.path}/shot${DateTime.now().microsecondsSinceEpoch}.$kind')
        ..writeAsBytesSync(bytes ?? _png);

  Future<TvExoPlayer> playing({Object? Function()? content}) async {
    final player = await TvExoPlayer.create(
      isLive: () => false,
      content: content ?? () => 1,
    );
    await player.open(const Media('https://cdn/v.m4s'));
    await format('sdr');
    await firstFrame();
    return player;
  }

  test(
    'a video\'s picture comes from the bridge\'s file, which goes',
    () async {
      final player = await playing();
      final png = file();
      shot = () => {'file': png.path};
      final image = await player.screenshot();
      expect((image?.width, image?.height), (2, 1));
      final pixels = await image!.toByteData();
      expect(pixels!.buffer.asUint8List(), [255, 0, 0, 255, 0, 0, 255, 255]);
      image.dispose();
      await expectGone(png);
      expect(shots, 1);
      expect(toasts, isEmpty);
      await player.dispose();
    },
  );

  test('with no picture to take, it says why at once and asks the bridge '
      'nothing', () async {
    final player = await TvExoPlayer.create(
      isLive: () => false,
      content: () => 1,
    );
    Future<void> refused(String text) async {
      toasts.clear();
      final asked = shots;
      expect(await player.screenshot(), isNull, reason: text);
      expect(toasts, [text]);
      expect(shots, asked);
    }

    /// The bridge is asked.
    Future<void> taken() async {
      final asked = shots;
      await player.screenshot();
      expect(shots, asked + 1);
    }

    await refused(_noPicture);
    await player.open(const Media('https://cdn/v.m4s'));
    await format('sdr');
    // The layer still has the last video's picture.
    await refused(_noPicture);
    await firstFrame();
    await taken();
    await format('dolbyVision');
    await refused(_dolbyVision);
    // The bridge knows which HDR it can take, and on which Android.
    for (final hdr in ['hdr10', 'hlg']) {
      await format(hdr);
      await taken();
    }
    await format('sdr');
    await taken();

    player.setProperty('file-local-options/vid', 'no');
    await refused('听视频时没有画面，无法截图');
    player.setProperty('file-local-options/vid', 'auto');
    await refused(_noPicture);
    await firstFrame();

    await send('error', {'kind': 'decoder', 'code': 'DECODING_FAILED'});
    await refused('播放已停止，没有画面可截图');
    await player.dispose();
  });

  test('during a fresh link\'s fetch it says so', () async {
    final player = await playing();
    final fetch = Completer<void>();
    final hooks = TvExoHudHooks(
      lowerQuality: () => null,
      refetch: () =>
          () => fetch.future,
    );
    TvExoPlayer.addHooks(hooks);
    addTearDown(() => TvExoPlayer.removeHooks(hooks));
    await send('error', {'kind': 'http', 'recoverable': true, 'status': 403});
    expect(await player.screenshot(), isNull);
    expect(toasts, ['正在刷新链接，画面恢复后再截图']);
    expect(shots, 0);
    fetch.complete();
    await pumpEventQueue();
    await player.dispose();
  });

  test('each of the bridge\'s answers without a picture has its words, and '
      'none throws', () async {
    final player = await playing();
    for (final (Object? answer, text) in [
      ({'why': 'noPicture'}, _noPicture),
      ({'why': 'hdr'}, _hdr),
      ({'why': 'dolbyVision'}, _dolbyVision),
      ({'why': 'busy'}, '上一张截图还没完成，请稍后再试'),
      ({'why': 'late'}, '截图超时，请重试'),
      ({'why': 'memory'}, '内存不足，截图失败'),
      ({'why': 'notWritten'}, '截图写入失败，请检查存储空间'),
      ({'why': 'failed'}, '截图失败'),
      (null, '截图失败'),
      ({'file': '${dir.path}/none.png'}, '截图失败'),
      (
        {
          'file': file([1, 2, 3]).path,
        },
        '截图失败',
      ),
      (PlatformException(code: 'exo'), '截图失败'),
    ]) {
      toasts.clear();
      shot = () => answer is PlatformException ? throw answer : answer;
      expect(await player.screenshot(), isNull, reason: '$answer');
      expect(toasts, [text], reason: '$answer');
    }
    await player.dispose();
    // No bridge at all.
    messenger.setMockMethodCallHandler(channel, null);
    expect((await TvExoShot.take()).why, 'failed');
  });

  test('an HDR picture is saved as the bridge\'s own JPEG, byte for byte, and '
      'a normal one is left to upstream', () async {
    final player = await playing();
    final saved = <(String, List<int>)>[];
    late String path;
    final done = Completer<void>();
    TvExoShot.saveFile =
        ({
          required String filePath,
          required String fileName,
          bool needToast = false,
        }) async {
          expect(needToast, isTrue);
          saved.add((fileName, File(path = filePath).readAsBytesSync()));
          done.complete();
        };
    addTearDown(() => TvExoShot.saveFile = ImageUtils.saveFileImg);

    // What a gain map adds comes after the picture: it has to be kept.
    final bytes = [..._jpeg, 1, 2, 3];
    await format('hdr10');
    final jpg = file(bytes, 'jpg');
    shot = () => {'file': jpg.path};
    final image = (await player.screenshot())!;
    expect((image.width, image.height), (2, 1));
    await pumpEventQueue();
    // Gone at once, saved or not.
    expect(jpg.existsSync(), isFalse);
    expect(TvExoShot.save(image, 7, 61000), isTrue);
    await done.future;
    expect(saved.single.$1, 'screenshot_7_01-01.000.jpg');
    expect(saved.single.$2, bytes);
    // The gallery plugin tells the kind by this name.
    expect(path, endsWith('.jpg'));
    await pumpEventQueue();
    expect(File(path).existsSync(), isFalse);
    image.dispose();

    await format('sdr');
    shot = () => {'file': file().path};
    final normal = (await player.screenshot())!;
    expect(TvExoShot.save(normal, 7, 61000), isFalse);
    expect(saved, hasLength(1));
    normal.dispose();
    await player.dispose();
  });

  test('every reason in the Kotlin side has words here', () {
    final kotlin = File(
      'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoShot.kt',
    ).readAsStringSync();
    final whys = [
      for (final m in RegExp(
        r'^ +const val [A-Z_]+ = "(\w+)"$',
        multiLine: true,
      ).allMatches(kotlin))
        m[1]!,
    ];
    expect(whys, hasLength(8));
    for (final why in whys) {
      expect(TvExoShot.text(why), why == 'failed' ? '截图失败' : isNot('截图失败'));
    }
  });

  test('a picture that comes after the page went, or for another video, is '
      'let go', () async {
    var cid = 1;
    for (final gone in [false, true]) {
      final player = await playing(content: () => cid);
      final answer = Completer<Object?>();
      final png = file();
      shot = () => answer.future;
      final asked = player.screenshot();
      toasts.clear();
      if (gone) {
        await player.dispose();
      } else {
        cid = 2;
        await player.open(const Media('https://cdn/2.m4s'));
      }
      answer.complete({'file': png.path});
      expect(await asked, isNull);
      // After a page nothing of its own is said.
      expect(toasts, gone ? isEmpty : ['视频已切换，请重新截图']);
      await expectGone(png);
      if (!gone) await player.dispose();
    }
  });

  test('the TV takes none', () async {
    final player = await playing();
    TvPlatform.setTvModeForTesting(true);
    expect(await player.screenshot(), isNull);
    expect(toasts, isEmpty);
    expect(shots, 0);
    TvPlatform.setTvModeForTesting(false);
    await player.dispose();
  });

  group('upstream\'s 截图', () {
    late PlPlayerController pl;

    setUp(() {
      TvExoPlayer.shotToast = TvExoShot.toast;
      // As the app has it: a toast takes the last one's place.
      SmartDialog.config.toast = SmartConfigToast(displayType: .onlyRefresh);
      const wakelock =
          'dev.flutter.pigeon.wakelock_plus_platform_interface.'
          'WakelockPlusApi.toggle';
      messenger.setMockMessageHandler(
        wakelock,
        (_) async => const StandardMessageCodec().encodeMessage([null]),
      );
      addTearDown(() {
        SmartDialog.config.toast = SmartConfigToast();
        messenger.setMockMessageHandler(wakelock, null);
      });
    });

    /// The app's own controller with a video on screen, paused.
    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          navigatorObservers: [FlutterSmartDialog.observer],
          builder: FlutterSmartDialog.init(toastBuilder: Text.new),
          home: const SizedBox(),
        ),
      );
      final controller = pl = PlPlayerController.getInstance();
      addTearDown(() {
        if (PlPlayerController.instance == controller) controller.dispose();
      });
      await pl.setDataSource(
        NetworkSource(
          videoSource: 'https://cdn/v.m4s',
          audioSource: 'https://cdn/a.m4a',
        ),
        cid: 7,
        autoplay: false,
      );
      await format('sdr');
      await firstFrame();
      await send('position', {'pos': 61000, 'buf': 70000, 'dur': 600000});
      await tester.pump();
    }

    Future<void> close(WidgetTester tester) async {
      pl.dispose();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 11));
    }

    /// A tap on the button, up to [done]. The engine reads a PNG outside the
    /// test's own clock.
    Future<void> tap(WidgetTester tester, bool Function() done) async {
      unawaited(pl.takeScreenshot());
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (done()) break;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      await tester.pump(const Duration(milliseconds: 300));
    }

    bool shown(String text) => find.text(text).evaluate().isNotEmpty;

    testWidgets('shows the picture as under mpv', (tester) async {
      await open(tester);
      shot = () => {'file': file().path};
      bool preview() => find.byType(RawImage).evaluate().isNotEmpty;
      await tap(tester, preview);
      final picture = tester.widget<RawImage>(find.byType(RawImage));
      Future<void> back() async {
        Get.back<void>();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      expect((picture.image?.width, picture.image?.height), (2, 1));
      expect(find.text('点击弹窗或按 Enter 保存截图'), findsOneWidget);
      // A second tap meanwhile makes no second one.
      await tap(tester, () => shots > 1);
      expect(shots, 1);
      expect(find.byType(RawImage), findsOneWidget);
      await back();
      expect(find.byType(RawImage), findsNothing);

      // Closed, it takes the next.
      await tap(tester, preview);
      expect(shots, 2);
      expect(find.byType(RawImage), findsOneWidget);
      await back();
      await close(tester);
    });

    testWidgets('says why not in the bridge\'s place, and takes the next '
        'tap', (tester) async {
      await open(tester);
      shot = () => {'why': 'late'};
      for (var i = 1; i <= 2; i++) {
        await tap(tester, () => shots == i && shown('截图超时，请重试'));
        expect(shots, i);
        // Not upstream's 截图失败 over it.
        expect(find.text('截图超时，请重试'), findsOneWidget);
        expect(find.text('截图失败'), findsNothing);
      }
      expect(find.byType(RawImage), findsNothing);

      // 杜比视界: without the bridge.
      await tester.pump(const Duration(seconds: 5));
      await format('dolbyVision');
      await tap(tester, () => shown(_dolbyVision));
      expect(shots, 2);
      expect(find.text(_dolbyVision), findsOneWidget);
      expect(find.text('截图失败'), findsNothing);
      await close(tester);
    });

    testWidgets('a tap on an HDR picture saves its JPEG and closes it, and '
        'says so when it can\'t', (tester) async {
      await open(tester);
      await format('hdr10');
      final saved = <String>[];
      var full = false;
      TvExoShot.saveFile =
          ({
            required String filePath,
            required String fileName,
            bool needToast = false,
          }) async {
            if (full) throw const FileSystemException('full');
            expect(File(filePath).readAsBytesSync(), _jpeg);
            saved.add(fileName);
          };
      addTearDown(() => TvExoShot.saveFile = ImageUtils.saveFileImg);
      // Upstream's way: a PNG's bytes.
      final gallery = <MethodCall>[];
      const plugin = MethodChannel('com.fluttercandies/saver_gallery');
      messenger.setMockMethodCallHandler(plugin, (call) async {
        gallery.add(call);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(plugin, null));

      for (full in [false, true]) {
        shot = () => {'file': file(_jpeg, 'jpg').path};
        await tap(tester, () => find.byType(RawImage).evaluate().isNotEmpty);
        await tester.tap(find.byType(RawImage));
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
        }
        expect(find.byType(RawImage), findsNothing);
        expect(saved, ['screenshot_7_01-01.000.jpg']);
        expect(shown('保存失败'), full);
        expect(
          dir.listSync().where((e) => e.path.endsWith('.jpg')),
          isEmpty,
        );
      }
      expect(gallery, isEmpty);
      await close(tester);
    });
  });
}
