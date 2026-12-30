// 动态截图 in MP4 on a phone (docs/tv/PLAN.md, M20.16): the choices of the
// dialog and what it says, what's asked of the bridge and of the thread
// ripper, how each clip ends, and 格式 in upstream's dialog, over a fake
// bridge. `TvClip*Test.kt` have the Kotlin side.
import 'dart:async';
import 'dart:io';

import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_type.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_status.dart';
import 'package:PiliPlus/services/thread_ripper/ripper_player.dart';
import 'package:PiliPlus/tv/tv_clip.dart';
import 'package:PiliPlus/tv/tv_clip_dialog.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

Map<String, Object?> _video(int id, String codecs, int w, int h) => {
  'id': id,
  'base_url': 'https://cdn/$id-$codecs.m4s',
  'backup_url': ['https://spare/$id-$codecs.m4s'],
  'codecs': codecs,
  'bandwidth': id * 10000,
  'width': w,
  'height': h,
  'frame_rate': '60.000',
};

Map<String, Object?> _sound(int id, String codecs, int bandwidth) => {
  'id': id,
  'base_url': 'https://cdn/$id.m4s',
  'codecs': codecs,
  'bandwidth': bandwidth,
};

/// 杜比视界 of Profile 5, HDR 真彩, 4K (AV1 and HEVC) and 1080P60 (AVC and
/// HEVC), with three AAC tracks and a FLAC one; 8K is there for members.
PlayUrlModel _data({bool drm = false, bool sound = true}) =>
    PlayUrlModel.fromJson({
      'quality': 116,
      'last_play_time': 0,
      'is_drm': drm,
      'support_formats': [
        for (final (q, name) in [
          (127, '8K 超高清'),
          (126, '杜比视界'),
          (125, 'HDR 真彩'),
          (120, '4K 超高清'),
          (116, '1080P 60帧'),
        ])
          {'quality': q, 'format': '$q', 'new_description': name},
      ],
      'dash': {
        'duration': 60,
        'video': [
          _video(126, 'dvh1.05.06', 3840, 2160),
          _video(125, 'hev1.2.4.L156.90', 3840, 2160),
          _video(120, 'av01.0.13M.08', 3840, 2160),
          _video(120, 'hev1.1.6.L156.90', 3840, 2160),
          _video(116, 'avc1.640032', 1920, 1080),
          _video(116, 'hev1.1.6.L150.90', 1920, 1080),
        ],
        'audio': sound
            ? [
                _sound(30251, 'fLaC', 900000),
                _sound(30216, 'mp4a.40.5', 64000),
                _sound(30280, 'mp4a.40.2', 190000),
                _sound(30232, 'mp4a.40.2', 130000),
              ]
            : null,
      },
    });

class _Player extends Fake implements PlPlayerController {
  int played = 0;
  int paused = 0;
  @override
  PlayerStatus playerStatus = .playing;
  @override
  Future<void> pause({bool notify = true, bool isInterrupt = false}) async {
    paused++;
    playerStatus = .paused;
  }

  @override
  int? get cid => 42;
  @override
  int get positionInMilliseconds => 12345;
  @override
  int get durationInMilliseconds => 60000;
  @override
  Future<void> play({bool repeat = false, bool hideControls = true}) async {
    played++;
  }
}

class _Page extends Fake implements VideoDetailController {
  _Page(this.data);

  @override
  final PlayUrlModel data;
  @override
  final _Player plPlayerController = _Player();
  @override
  final currentVideoQa = Rxn(VideoQuality.fromCode(116));
  @override
  VideoDecodeFormatType currentDecodeFormats = VideoDecodeFormatType.AVC;
  @override
  VideoType get videoType => VideoType.ugc;
}

class _FakeRipper extends Fake implements RipperPlayer {
  _FakeRipper(this._onOpen);

  final FutureOr<({String video, String? audio})?> Function({
    required bool enabled,
    required String video,
    List<String>? videoCandidates,
  })
  _onOpen;

  int opens = 0;
  int closes = 0;
  bool? lastEnabled;
  String? lastVideo;
  List<String>? lastCandidates;

  @override
  Future<({String video, String? audio})?> open({
    required bool enabled,
    required String video,
    String? audio,
    List<String>? videoCandidates,
    List<String>? audioCandidates,
    bool live = false,
    bool? liveAccel,
  }) async {
    opens++;
    lastEnabled = enabled;
    lastVideo = video;
    lastCandidates = videoCandidates;
    return await _onOpen(
      enabled: enabled,
      video: video,
      videoCandidates: videoCandidates,
    );
  }

  @override
  void close() {
    closes++;
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  const ripper = MethodChannel('com.example.piliplus/ripper');
  const gallery = MethodChannel('com.fluttercandies/saver_gallery');

  late Directory dir;
  final toasts = <String>[];
  final calls = <MethodCall>[];
  final ripped = <MethodCall>[];
  final saved = <({String path, String name})>[];

  /// The bridge: what it makes of each stream, how it ends a clip, and the
  /// frame that ExoPlayer shows; and how a save ends.
  late Map<String, Object?> Function(Map stream) support;
  late FutureOr<Map<String, Object?>> Function(Map args) start;
  late FutureOr<Map<String, Object?>> Function() save;
  int? shown;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('tv_clip_test_');
    Hive.init(dir.path);
    GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    GStorage.video = await Hive.openBox('video', bytes: Uint8List(0));
    GStorage.localCache = await Hive.openBox('localCache', bytes: Uint8List(0));
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  setUp(() {
    TvExoChoice.androidForTesting = true;
    RipperPlayer.kotlinForTesting = true;
    for (final list in [toasts, calls, ripped, saved]) {
      list.clear();
    }
    TvClipDialog.toast = toasts.add;
    support = (s) => switch (s['codecs'] as String) {
      final c when c.startsWith('dvh1.05') => {'why': 'dolbyVision'},
      _ when s['hdr'] == true => {'codec': 'H.265', 'bytesPerSecond': 3000000},
      _ => {'codec': 'H.264', 'bytesPerSecond': (s['width'] as int) * 1000},
    };
    start = (_) => {'file': '${dir.path}/clip.mp4'};
    save = () => {'isSuccess': true};
    shown = null;
    messenger
      ..setMockMethodCallHandler(TvClip.channel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'supports' => [
            for (final s in call.arguments as List) support(s as Map),
          ],
          'start' => await start(call.arguments as Map),
          _ => null,
        };
      })
      ..setMockMethodCallHandler(
        TvExoPlayer.channel,
        (call) async => call.method == 'shownMs' ? shown : null,
      )
      ..setMockMethodCallHandler(gallery, (call) async {
        final {
          'filePath': String path,
          'fileName': String name,
          'relativePath': String album,
        } = call.arguments as Map;
        expectSync(
          (call.method, album),
          ('saveFileToGallery', 'Pictures/PiliPlus'),
        );
        saved.add((path: path, name: name));
        return save();
      })
      ..setMockMethodCallHandler(ripper, (call) async {
        ripped.add(call);
        return call.method == 'open'
            ? {
                'video': 'http://127.0.0.1:1/t/0',
                if ((call.arguments as Map)['audio'] != null)
                  'audio': 'http://127.0.0.1:1/t/1',
              }
            : null;
      });
    addTearDown(() async {
      TvExoChoice.androidForTesting = null;
      RipperPlayer.kotlinForTesting = null;
      TvPlatform.setTvModeForTesting(false);
      TvClipDialog.toast = SmartDialog.showToast;
      TvExoPlayer.mediaServiceHung.value = false;
      await GStorage.setting.clear();
      for (final c in [TvClip.channel, TvExoPlayer.channel, ripper, gallery]) {
        messenger.setMockMethodCallHandler(c, null);
      }
    });
  });

  Map args(String method) =>
      calls.lastWhere((c) => c.method == method).arguments as Map;

  Future<void> progress(double value) => messenger.handlePlatformMessage(
    TvClip.channel.name,
    TvClip.channel.codec.encodeMethodCall(MethodCall('progress', value)),
    (_) {},
  );

  group('画质', () {
    test('each has the stream that is watched, or the lightest', () async {
      final all = await TvClip.qualities(_data(), VideoDecodeFormatType.HEVC);
      expect(all.keys, [126, 125, 120, 116]);
      expect(all[126]!.why, 'dolbyVision');
      expect(all[125]!.codec, 'H.265');
      expect(all[120]!.stream.codecs, startsWith('hev1'));
      expect(all[116]!.stream.codecs, startsWith('hev1'));
      // Of each stream the bridge has all it needs.
      expect((calls.single.arguments as List).first, {
        'codecs': 'dvh1.05.06',
        'width': 3840,
        'height': 2160,
        'frameRate': 60.0,
        'bitRate': 1260000,
        'hdr': true,
      });
      // The codec that's watched isn't there in 4K.
      final avc = await TvClip.qualities(_data(), VideoDecodeFormatType.AVC);
      expect(avc[116]!.stream.codecs, startsWith('avc1'));
      expect(avc[120]!.stream.codecs, startsWith('hev1'));
      final av1 = await TvClip.qualities(_data(), VideoDecodeFormatType.AV1);
      expect(av1[120]!.stream.codecs, startsWith('av01'));
    });

    test('a stream that the phone refuses gives way to one it takes', () async {
      support = (s) => (s['codecs'] as String).startsWith('hev1')
          ? {'why': 'tenBit'}
          : {'codec': 'H.264', 'bytesPerSecond': 1};
      final all = await TvClip.qualities(_data(), VideoDecodeFormatType.HEVC);
      expect(all[120]!.stream.codecs, startsWith('av01'));
      expect(all[116]!.stream.codecs, startsWith('avc1'));
      expect(all[125]!.why, 'tenBit');
    });

    test('the one that is watched, else the next one below', () async {
      final all = await TvClip.qualities(_data(), VideoDecodeFormatType.HEVC);
      expect(TvClip.pick(all, 116)!.id, 116);
      expect(TvClip.pick(all, 125)!.id, 125);
      expect(TvClip.pick(all, 126)!.id, 125);
      expect(TvClip.pick(all, 80)!.id, 116);
      expect(TvClip.pick(all, null)!.id, 125);
      expect(TvClip.pick({126: all[126]!}, 126), isNull);
    });

    test('the best AAC, never FLAC or 杜比全景声', () {
      expect(TvClip.sound(_data())!.id, 30280);
      expect(TvClip.sound(_data(sound: false)), isNull);
    });

    test('what a clip is, and how large about', () async {
      final all = await TvClip.qualities(_data(), VideoDecodeFormatType.AVC);
      expect(
        all[116]!.describe(5),
        '1920×1080 60 帧 · H.264 · 约 9.6 MB',
      );
      expect(
        all[125]!.describe(10),
        '3840×2160 60 帧 · H.265 HDR · 约 30 MB',
      );
    });

    test('an MP4 holds 4 GB', () async {
      final all = await TvClip.qualities(_data(), VideoDecodeFormatType.AVC);
      expect(all[116]!.fits(1800), isTrue);
      expect(all[125]!.fits(1100), isTrue);
      expect(all[125]!.fits(1300), isFalse);
    });

    test('each reason has its words, with what to pick instead', () {
      const whys = [
        'cancelled',
        'busy',
        'hung',
        'stuck',
        'network',
        'link',
        'dolbyVision',
        'tenBit',
        'decoder',
        'encoder',
        'hdrEncoder',
        'hdrCover',
        'hdrVideo',
        'size',
        'resource',
        'memory',
        'storage',
        'notWritten',
        'empty',
      ];
      expect(whys.map(TvClip.text).toSet(), hasLength(whys.length));
      expect(whys.map(TvClip.text), isNot(contains(TvClip.text('failed'))));
      // Every one that Kotlin has is here.
      final kotlin = File(
        'android/app/src/main/kotlin/com/example/piliplus/tv/clip/TvClipRules.kt',
      ).readAsStringSync();
      final own = RegExp(
        r'const val [A-Z_]+ = "([a-z][A-Za-z]+)"',
      ).allMatches(kotlin).map((m) => m[1]!).toSet();
      expect(own, {...whys, 'failed'});
      expect(
        TvClip.text('size', {
          'maxWidth': 4096,
          'maxHeight': 2304,
          'codec': 'H.264',
        }),
        '画面超出 H.264 编码器的 4096×2304，请换低一档画质',
      );
    });
  });

  group('make', () {
    Future<TvClipResult> make({
      int quality = 116,
      bool ripper = true,
      ValueChanged<double>? progress,
    }) async {
      final data = _data();
      final all = await TvClip.qualities(data, VideoDecodeFormatType.AVC);
      return TvClip.make(
        quality: all[quality]!,
        sound: TvClip.sound(data),
        startMs: 12000,
        endMs: 17000,
        ripper: ripper,
        progress: progress,
      );
    }

    test('it reads through a session of its own, which ends', () async {
      final player = RipperPlayer();
      await player.open(
        enabled: true,
        video: 'https://cdn/p.m4s',
        videoCandidates: ['https://cdn/p.m4s'],
      );
      final theirs = (ripped.single.arguments as Map)['id'];
      final seen = <double>[];
      start = (_) async {
        await progress(0.5);
        return {'file': 'clip.mp4'};
      };
      final made = await make(progress: seen.add);
      expect(made.file, 'clip.mp4');
      expect(made.why, isNull);
      expect(seen, [0.5]);

      final open = ripped[1].arguments as Map;
      expect(open['id'], isNot(theirs));
      expect(open['video'], [
        'https://cdn/116-avc1.640032.m4s',
        'https://spare/116-avc1.640032.m4s',
      ]);
      expect(open['audio'], ['https://cdn/30280.m4s']);
      expect(args('start'), {
        'video': 'http://127.0.0.1:1/t/0',
        'audio': 'http://127.0.0.1:1/t/1',
        'headers': isA<Map>(),
        'codecs': 'avc1.640032',
        'frameRate': 60.0,
        'bitRate': 1160000,
        'startMs': 12000,
        'endMs': 17000,
        'motion': false,
      });
      // Its own session is gone for good, and the player's is as it was.
      expect(ripped, hasLength(3));
      expect(ripped.last.method, 'close');
      expect(ripped.last.arguments, {'id': open['id'], 'dispose': true});
      player.close();
    });

    test('with the ripper off it reads the links', () async {
      await GStorage.setting.put(SettingBoxKey.threadRipperEnabled, false);
      expect((await make()).file, isNotNull);
      expect(ripped, isEmpty);
      expect(args('start')['video'], endsWith('/116-avc1.640032.m4s'));
      expect(args('start')['video'], startsWith('https://'));
      expect(args('start')['audio'], 'https://cdn/30280.m4s');
      await GStorage.setting.put(SettingBoxKey.threadRipperEnabled, true);
      await make(ripper: false);
      expect(ripped, isEmpty);
    });

    test('a session that fails gives way to the links, once', () async {
      start = (args) => (args['video'] as String).startsWith('http://')
          ? {'why': 'network'}
          : {'file': 'clip.mp4'};
      expect((await make()).file, 'clip.mp4');
      expect(ripped.map((c) => c.method), ['open', 'close']);
      start = (_) => {'why': 'link'};
      calls.clear();
      expect((await make()).why, 'link');
      expect(calls.where((c) => c.method == 'start'), hasLength(2));
      // What isn't the network's isn't tried again.
      start = (_) => {'why': 'resource'};
      calls.clear();
      expect((await make()).why, 'resource');
      expect(calls.where((c) => c.method == 'start'), hasLength(1));
    });

    test('取消 is no failure to try again, and ends the session', () async {
      start = (_) {
        TvClip.cancel();
        return {'why': 'network'};
      };
      expect((await make()).why, 'cancelled');
      expect(calls.where((c) => c.method == 'start'), hasLength(1));
      expect(calls.map((c) => c.method), contains('cancel'));
      expect(ripped.last.method, 'close');
    });

    test('a bridge that throws is a clip that failed', () async {
      start = (_) => throw PlatformException(code: 'x', message: 'boom');
      final made = await make();
      expect(made.why, 'failed');
      expect(made.facts['detail'], 'boom');
      expect(ripped.last.method, 'close');
    });
  });

  group('the dialog', () {
    late _Page page;
    late int webp;

    /// A page with upstream's dialog as `_screenshotWebp` has it, the row in
    /// front.
    Future<void> show(
      WidgetTester tester, {
      PlayUrlModel? data,
      bool resume = true,
      int watched = 116,
    }) async {
      page = _Page(data ?? _data());
      if (!resume) page.plPlayerController.playerStatus = .paused;
      page.currentVideoQa.value = VideoQuality.fromCode(watched);
      webp = 0;
      late BuildContext context;
      Future<void> upstream(bool? played, Set<int> ids) {
        expectSync(ids, isNotEmpty);
        webp++;
        return showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('动态截图'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...TvClipDialog.row(
                  context,
                  page,
                  resume: played ?? resume,
                  webp: upstream,
                  onSwitch: () {},
                ),
                const Text('webp预设'),
              ],
            ),
          ),
        );
      }

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      unawaited(TvClipDialog.start(context, page, upstream));
      await tester.pumpAndSettle();
    }

    Finder format(String text) => find.descendant(
      of: find.byType(TvClipFormat),
      matching: find.textContaining(text),
    );

    Future<void> motion(WidgetTester tester) async {
      await tester.tap(format('MP4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('动态照片'));
      await tester.pumpAndSettle();
    }

    for (final missing in ['dash', 'video', 'empty']) {
      for (final playing in [true, false]) {
        testWidgets('WebP with $missing and playing=$playing', (tester) async {
          final data = _data();
          switch (missing) {
            case 'dash':
              data.dash = null;
            case 'video':
              data.dash!.video = null;
            case 'empty':
              data.dash!.video = [];
          }
          await show(tester, data: data, resume: playing);
          await tester.tap(format('MP4'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('WebP'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(AlertDialog), findsNothing);
          expect(webp, 0);
          expect(page.plPlayerController.paused, playing ? 1 : 0);
          expect(page.plPlayerController.played, playing ? 1 : 0);
          expect(calls.where((call) => call.method == 'start'), isEmpty);
          expect(saved, isEmpty);
        });
      }
    }

    testWidgets('direct WebP without video leaves playback alone', (
      tester,
    ) async {
      TvExoChoice.androidForTesting = false;
      await show(tester, data: _data()..dash = null);
      expect(tester.takeException(), isNull);
      expect(webp, 0);
      expect(page.plPlayerController.paused, 0);
      expect(page.plPlayerController.played, 0);
      expect(calls, isEmpty);
      expect(saved, isEmpty);
    });

    testWidgets('MP4 on each long press, WebP still available', (tester) async {
      await show(tester);
      expect(format('MP4'), findsOneWidget);
      expect(page.plPlayerController.paused, 1);
      expect(find.text('webp预设'), findsNothing);
      expect(find.text('5 秒'), findsOneWidget);
      await tester.tap(format('MP4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('WebP'));
      await tester.pumpAndSettle();
      expect(find.text('webp预设'), findsOneWidget);
      expect(webp, 1);
      expect(page.plPlayerController.played, 0);
      await tester.tap(format('WebP'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('动态照片'));
      await tester.pumpAndSettle();
      expect(find.textContaining('3.0 秒 · '), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(page.plPlayerController.played, 1);
      await show(tester);
      expect(format('MP4'), findsOneWidget);
      expect(find.textContaining('5.0 秒 · '), findsOneWidget);
    });

    for (final motionPhoto in [false, true]) {
      for (final seconds in [3, 5, 10]) {
        testWidgets('motion=$motionPhoto exports $seconds s', (tester) async {
          start = (_) => {'why': 'cancelled'};
          await show(tester);
          if (motionPhoto) await motion(tester);
          await tester.tap(find.text('$seconds 秒'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('确定'));
          await tester.pumpAndSettle();
          final request = args('start');
          expect(request['motion'], motionPhoto);
          expect(request['endMs'] - request['startMs'], seconds * 1000);
          expect(page.plPlayerController.played, 1);
        });
      }
    }

    testWidgets('return to untouched MP4 resets its preset', (tester) async {
      await show(tester);
      await motion(tester);
      expect(find.textContaining('3.0 秒 · '), findsOneWidget);
      await tester.tap(format('动态照片'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MP4'));
      await tester.pumpAndSettle();
      expect(find.textContaining('5.0 秒 · '), findsOneWidget);
    });

    testWidgets(
      'MP4 -> 动态照片 -> MP4 -> WebP keeps the chosen segment and qualities',
      (tester) async {
        await show(tester);
        await motion(tester);
        expect(find.text('3 秒'), findsOneWidget);
        expect(find.text('5 秒'), findsOneWidget);
        expect(find.text('10 秒'), findsOneWidget);
        expect(find.textContaining('3.0 秒 · '), findsOneWidget);
        await tester.tap(find.text('10 秒'));
        await tester.pumpAndSettle();
        expect(
          find.text('*封面取起始帧，嵌入 MP4；期间视频暂停，切到后台也会继续'),
          findsOneWidget,
        );
        expect(calls.where((c) => c.method == 'supports'), hasLength(1));

        // Toggling 动态照片 -> MP4 keeps the queried qualities and segment.
        await tester.tap(format('动态照片'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('MP4'));
        await tester.pumpAndSettle();
        expect(find.text('5 秒'), findsOneWidget);
        expect(find.text('10 秒'), findsOneWidget);
        expect(find.text('3 秒'), findsOneWidget);
        expect(find.textContaining('10.0 秒 · '), findsOneWidget);
        expect(
          find.text('*按所选画质重新编码；期间视频暂停，切到后台也会继续'),
          findsOneWidget,
        );
        expect(calls.where((c) => c.method == 'supports'), hasLength(1));

        // Back to WebP closes the dialog and re-opens upstream's.
        await tester.tap(format('MP4'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('WebP'));
        await tester.pumpAndSettle();
        expect(find.text('webp预设'), findsOneWidget);
        expect(webp, 1);
        expect(page.plPlayerController.played, 0);
      },
    );

    testWidgets('require HDR for the chosen HDR track and show a refusal', (
      tester,
    ) async {
      start = (_) => {'why': 'hdrCover'};
      await show(tester, watched: 125);
      await motion(tester);
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(args('start')['requireHdr'], isTrue);
      expect(saved, isEmpty);
      expect(toasts, [TvClip.text('hdrCover')]);
      expect(page.plPlayerController.played, 1);
    });

    testWidgets('动态照片 opens at shownMs for 3 s, saves MVIMG, deletes temp', (
      tester,
    ) async {
      shown = 12333;
      final file = File('${dir.path}/made.jpg')..writeAsBytesSync([1]);
      start = (_) => {'file': file.path};
      await show(tester);
      await motion(tester);
      expect(find.text('开始: 00:12.333'), findsOneWidget);
      expect(find.text('结束: 00:15.333'), findsOneWidget);
      expect(find.text('3 秒'), findsOneWidget);
      expect(find.text('5 秒'), findsOneWidget);
      expect(find.textContaining('3.0 秒 · '), findsOneWidget);
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(args('start')['startMs'], 12333);
      expect(args('start')['endMs'], 15333);
      expect(args('start')['motion'], isTrue);
      expect(
        saved.single,
        (path: file.path, name: 'MVIMG_42-12.333_15.333.jpg'),
      );
      expect(toasts, ['已保存']);
      expect(page.plPlayerController.played, 1);
      await tester.runAsync(() async {
        for (var i = 0; i < 500 && file.existsSync(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      expect(file.existsSync(), isFalse);
    });

    testWidgets(
      '动态照片 on its side with a refused watched quality, nothing clips',
      (tester) async {
        tester.view
          ..physicalSize = const Size(880, 400)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await show(tester, watched: 126);
        await motion(tester);
        final fold = tester.getRect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(SingleChildScrollView),
          ),
        );
        for (final text in [
          '杜比视界不能存为动态照片：颜色会转错',
          '*封面取起始帧，嵌入 MP4；期间视频暂停，切到后台也会继续',
        ]) {
          final rect = tester.getRect(find.textContaining(text));
          expect(rect.bottom, lessThanOrEqualTo(fold.bottom), reason: text);
        }
        for (final button in ['取消', '确定']) {
          final rect = tester.getRect(find.widgetWithText(TextButton, button));
          expect(rect.bottom, lessThanOrEqualTo(400), reason: button);
        }
      },
    );

    testWidgets('no row on a TV, nor off Android', (tester) async {
      TvPlatform.setTvModeForTesting(true);
      await show(tester);
      expect(find.byType(TvClipFormat), findsNothing);
      expect(find.text('webp预设'), findsOneWidget);
      TvPlatform.setTvModeForTesting(false);
      TvExoChoice.androidForTesting = false;
      await tester.pumpWidget(const SizedBox());
      await show(tester);
      expect(find.byType(TvClipFormat), findsNothing);
      TvExoChoice.androidForTesting = true;
      await tester.pumpWidget(const SizedBox());
      await show(tester);
      expect(find.byType(TvClipFormat), findsOneWidget);
    });

    testWidgets('it fits a phone on its side', (tester) async {
      tester.view
        ..physicalSize = const Size(780, 360)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await show(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('确定').hitTestable(), findsOneWidget);
    });

    testWidgets('on its side it says what the clip is, with no scroll', (
      tester,
    ) async {
      // `<phone-2>` in fullscreen. In its font 开始 and 结束 take two rows,
      // and then there's room for these two lines and no third.
      tester.view
        ..physicalSize = const Size(827, 374)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await show(tester);
      final fold = tester.getRect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(SingleChildScrollView),
        ),
      );
      expect(
        tester.getCenter(find.text('选择画质: ')).dy,
        tester.getCenter(find.text('10 秒')).dy,
      );
      for (final text in ['选择画质: ', '5.0 秒 · ']) {
        final line = tester.getRect(find.textContaining(text));
        expect(line.bottom, lessThanOrEqualTo(fold.bottom), reason: text);
      }
    });

    testWidgets(
      'on its side with a refused watched quality, nothing clips',
      (tester) async {
        tester.view
          ..physicalSize = const Size(880, 400)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await show(tester, watched: 126);
        final fold = tester.getRect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(SingleChildScrollView),
          ),
        );
        for (final text in [
          '杜比视界不能存为 MP4：颜色会转错',
          '*按所选画质重新编码',
        ]) {
          final rect = tester.getRect(find.textContaining(text));
          expect(rect.bottom, lessThanOrEqualTo(fold.bottom), reason: text);
        }
        for (final button in ['取消', '确定']) {
          final rect = tester.getRect(find.widgetWithText(TextButton, button));
          expect(rect.bottom, lessThanOrEqualTo(400), reason: button);
        }
      },
    );

    testWidgets('it opens at the frame on the screen, for 5 s', (tester) async {
      shown = 12333;
      final file = File('${dir.path}/made.mp4')..writeAsBytesSync([1]);
      start = (_) => {'file': file.path};
      await show(tester);
      expect(find.text('开始: 00:12.333'), findsOneWidget);
      expect(find.text('结束: 00:17.333'), findsOneWidget);
      expect(
        find.text('5.0 秒 · 1920×1080 60 帧 · H.264 · 约 9.6 MB'),
        findsOneWidget,
      );
      await tester.tap(find.text('10 秒'));
      await tester.pumpAndSettle();
      expect(find.text('结束: 00:22.333'), findsOneWidget);
      expect(find.textContaining('10.0 秒 · '), findsOneWidget);
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(args('start')['startMs'], 12333);
      expect(args('start')['endMs'], 22333);
      expect(saved.single, (path: file.path, name: '42-12.333_22.333.mp4'));
      expect(toasts, ['已保存']);
      expect(page.plPlayerController.played, 1);
      // What's in the album is a copy; a slow disk takes its time.
      await tester.runAsync(() async {
        for (var i = 0; i < 500 && file.existsSync(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      expect(file.existsSync(), isFalse);
    });

    testWidgets('a frame far from the position is another video\'s', (
      tester,
    ) async {
      shown = 50000;
      await show(tester);
      expect(find.text('开始: 00:12.345'), findsOneWidget);
    });

    testWidgets('the end is free, but after the start', (tester) async {
      await show(tester);
      // 视频结尾 for the end, then for the start 设为当前 is where it was.
      await tester.tap(find.byTooltip('视频结尾'));
      await tester.pumpAndSettle();
      expect(find.textContaining('47.7 秒 · '), findsOneWidget);
      await tester.tap(find.byTooltip('设为当前').last);
      await tester.pumpAndSettle();
      expect(find.text('结束时间要在开始之后'), findsOneWidget);
      final ok = tester.widget<TextButton>(
        find.widgetWithText(TextButton, '确定'),
      );
      expect(ok.onPressed, isNull);
      await tester.tap(find.byTooltip('视频开头'));
      await tester.pumpAndSettle();
      expect(find.textContaining('12.3 秒 · '), findsOneWidget);
    });

    testWidgets('画质: what there is, and why the rest is not', (tester) async {
      await show(tester, watched: 126);
      // 杜比视界 is watched, and the next one below is there instead.
      expect(find.textContaining('H.265 HDR'), findsOneWidget);
      expect(find.text('杜比视界不能存为 MP4：颜色会转错'), findsOneWidget);
      await tester.tap(find.textContaining('HDR 真彩'));
      await tester.pumpAndSettle();
      PopupMenuItem<int> item(String text) => tester.widget(
        find.ancestor(
          of: find.text(text),
          matching: find.byType(PopupMenuItem<int>),
        ),
      );
      expect(item('杜比视界（颜色会转错）').enabled, isFalse);
      expect(item('8K 超高清').enabled, isFalse);
      expect(item('4K 超高清').enabled, isTrue);
      await tester.tap(find.text('4K 超高清'));
      await tester.pumpAndSettle();
      expect(find.textContaining('3840×2160 60 帧 · H.264'), findsOneWidget);
    });

    testWidgets('取消 before it starts plays on', (tester) async {
      await show(tester);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(calls.map((c) => c.method), ['supports']);
      expect(page.plPlayerController.played, 1);
      // It was paused before: it stays so.
      await show(tester, resume: false);
      expect(page.plPlayerController.paused, 0);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(page.plPlayerController.played, 0);
    });

    testWidgets('its progress, and 取消 in the middle', (tester) async {
      final end = Completer<Map<String, Object?>>();
      start = (_) => end.future;
      await show(tester);
      await tester.tap(find.text('确定'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('正在读取视频'), findsOneWidget);
      await progress(0.357);
      await tester.pump();
      expect(find.text('正在转码 35%'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(calls.last.method, 'cancel');
      expect(find.textContaining('正在转码'), findsNothing);
      end.complete({'why': 'cancelled'});
      await tester.pumpAndSettle();
      expect(toasts, ['已取消动态截图']);
      expect(saved, isEmpty);
      expect(page.plPlayerController.played, 1);
    });

    testWidgets('a failure says what to pick, and plays on', (tester) async {
      start = (_) => {'why': 'resource'};
      await show(tester);
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(toasts, ['手机的编解码器不够用，请换低一档画质']);
      expect(calls.map((c) => c.method), isNot(contains('cancel')));
      expect(page.plPlayerController.played, 1);
    });

    void away(WidgetTester tester) => [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);

    void back(WidgetTester tester) => [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);

    for (final (works, text) in [
      (true, '动态截图已完成，请在相册里查看'),
      (false, '保存失败，full'),
    ]) {
      testWidgets('away in the middle, once back: $text', (tester) async {
        final end = Completer<Map<String, Object?>>();
        start = (_) => end.future;
        save = () => {'isSuccess': works, 'errorMessage': 'full'};
        await show(tester);
        await tester.tap(find.text('确定'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        away(tester);
        end.complete({'file': '${dir.path}/clip.mp4'});
        await tester.pump(const Duration(seconds: 1));
        expect(saved, hasLength(1));
        expect(toasts, isEmpty);
        expect(page.plPlayerController.played, 0);
        back(tester);
        await tester.pumpAndSettle();
        expect(toasts, [text]);
        expect(page.plPlayerController.played, 1);
      });
    }

    testWidgets('正在保存 stays up, and away then it plays only once back', (
      tester,
    ) async {
      final end = Completer<Map<String, Object?>>();
      save = () => end.future;
      await show(tester);
      await tester.tap(find.text('确定'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('正在保存'), findsOneWidget);
      final cancel = tester.widget<TextButton>(
        find.widgetWithText(TextButton, '取消'),
      );
      expect(cancel.onPressed, isNull);
      away(tester);
      end.complete({'isSuccess': true});
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('正在保存'), findsNothing);
      expect(page.plPlayerController.played, 0);
      back(tester);
      await tester.pumpAndSettle();
      expect(toasts, ['动态截图已完成，请在相册里查看']);
      expect(page.plPlayerController.played, 1);
    });

    /// Up to 正在保存, and what ends the save.
    Future<VoidCallback> saving(WidgetTester tester) async {
      final end = Completer<Map<String, Object?>>();
      save = () => end.future;
      await show(tester);
      await tester.tap(find.text('确定'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('正在保存'), findsOneWidget);
      return () => end.complete({'isSuccess': true});
    }

    testWidgets('Home right before the save ends: it plays only once back', (
      tester,
    ) async {
      final end = await saving(tester);
      tester.binding.handleAppLifecycleStateChanged(.inactive);
      end();
      // `<phone-2>` took 0.34 s from here to `hidden`.
      await tester.pump(const Duration(milliseconds: 340));
      expect(toasts, isEmpty);
      expect(page.plPlayerController.played, 0);
      tester.binding.handleAppLifecycleStateChanged(.hidden);
      tester.binding.handleAppLifecycleStateChanged(.paused);
      await tester.pump(const Duration(seconds: 10));
      expect(toasts, isEmpty);
      expect(page.plPlayerController.played, 0);
      back(tester);
      await tester.pumpAndSettle();
      expect(toasts, ['动态截图已完成，请在相册里查看']);
      expect(page.plPlayerController.played, 1);
    });

    testWidgets('the notification shade at the end: once it is closed', (
      tester,
    ) async {
      final end = await saving(tester);
      tester.binding.handleAppLifecycleStateChanged(.inactive);
      end();
      await tester.pump(const Duration(seconds: 1));
      expect(page.plPlayerController.played, 0);
      tester.binding.handleAppLifecycleStateChanged(.resumed);
      await tester.pumpAndSettle();
      expect(toasts, ['已保存']);
      expect(page.plPlayerController.played, 1);
    });

    testWidgets('in front without the focus, as in split screen: after 2 s', (
      tester,
    ) async {
      final end = await saving(tester);
      tester.binding.handleAppLifecycleStateChanged(.inactive);
      end();
      await tester.pump(const Duration(milliseconds: 1900));
      expect(page.plPlayerController.played, 0);
      await tester.pump(const Duration(milliseconds: 200));
      expect(toasts, ['已保存']);
      expect(page.plPlayerController.played, 1);
      tester.binding.handleAppLifecycleStateChanged(.resumed);
      await tester.pumpAndSettle();
      expect(toasts, hasLength(1));
      expect(page.plPlayerController.played, 1);
    });

    testWidgets('返回 while it saves cancels nothing', (tester) async {
      final end = Completer<Map<String, Object?>>();
      save = () => end.future;
      await show(tester);
      await tester.tap(find.text('确定'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('正在保存'), findsNothing);
      expect(calls.map((c) => c.method), isNot(contains('cancel')));
      expect(page.plPlayerController.played, 0);
      end.complete({'isSuccess': true});
      await tester.pumpAndSettle();
      expect(toasts, ['已保存']);
      expect(page.plPlayerController.played, 1);
    });

    testWidgets('longer than a file can be', (tester) async {
      support = (_) => {'codec': 'H.264', 'bytesPerSecond': 100000000};
      await show(tester);
      expect(find.textContaining('5.0 秒'), findsOneWidget);
      await tester.tap(find.byTooltip('视频结尾'));
      await tester.pumpAndSettle();
      expect(find.textContaining('4 GB 上限'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '确定'))
            .onPressed,
        isNull,
      );
    });

    testWidgets('a phone that does not answer', (tester) async {
      support = (_) => throw PlatformException(code: 'mediaServiceHung');
      await show(tester);
      expect(find.text(TvClip.text('hung')), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '确定'))
            .onPressed,
        isNull,
      );
    });

    testWidgets('a protected episode is not offered', (tester) async {
      await show(tester, data: _data(drm: true));
      expect(toasts, ['这个视频有版权保护，不能存为 MP4']);
      expect(find.text('动态截图'), findsNothing);
      expect(page.plPlayerController.played, 1);
    });
  });

  group('openWebpSession', () {
    test('opens an isolated session with video.playUrls candidates', () async {
      final player = RipperPlayer();
      await player.open(
        enabled: true,
        video: 'https://cdn/p.m4s',
        videoCandidates: ['https://cdn/p.m4s'],
      );
      final theirs = (ripped.single.arguments as Map)['id'];

      final video = _data().dash!.video!.firstWhere((v) => v.id == 116);
      final session = await TvClip.openWebpSession(video, ripper: true);
      expect(session.viaRipper, isTrue);
      expect(session.url, 'http://127.0.0.1:1/t/0');
      expect(session.fallbackUrl, 'https://spare/116-avc1.640032.m4s');

      final open = ripped[1].arguments as Map;
      expect(open['id'], isNot(theirs));
      expect(open['video'], [
        'https://cdn/116-avc1.640032.m4s',
        'https://spare/116-avc1.640032.m4s',
      ]);
      expect(open['audio'], isNull);

      session
        ..close()
        ..close();
      expect(ripped, hasLength(3));
      expect(ripped.last.method, 'close');
      expect(ripped.last.arguments, {'id': open['id'], 'dispose': true});
      player.close();
    });

    test('returns direct URL when ripper is disabled', () async {
      final video = _data().dash!.video!.firstWhere((v) => v.id == 116);
      var created = 0;
      _FakeRipper factory() {
        created++;
        return _FakeRipper(
          ({required enabled, required video, videoCandidates}) => (
            video: 'http://127.0.0.1:1/t/0',
            audio: null,
          ),
        );
      }

      await GStorage.setting.put(SettingBoxKey.threadRipperEnabled, false);
      final off = await TvClip.openWebpSession(
        video,
        ripper: true,
        ripperFactory: factory,
      );
      expect(off.viaRipper, isFalse);
      expect(off.url, 'https://spare/116-avc1.640032.m4s');
      expect(off.fallbackUrl, off.url);
      expect(created, 0);
      expect(ripped, isEmpty);
      off.close();

      await GStorage.setting.put(SettingBoxKey.threadRipperEnabled, true);
      final callerOff = await TvClip.openWebpSession(
        video,
        ripper: false,
        ripperFactory: factory,
      );
      expect(callerOff.viaRipper, isFalse);
      expect(callerOff.url, 'https://spare/116-avc1.640032.m4s');
      expect(callerOff.fallbackUrl, callerOff.url);
      expect(created, 0);
      expect(ripped, isEmpty);
    });

    test('falls back and closes unused session on null, same URL, or error', () async {
      final video = _data().dash!.video!.firstWhere((v) => v.id == 116);
      const direct = 'https://spare/116-avc1.640032.m4s';

      final nullFake = _FakeRipper(
        ({required enabled, required video, videoCandidates}) => null,
      );
      final nullSession = await TvClip.openWebpSession(
        video,
        ripper: true,
        ripperFactory: () => nullFake,
      );
      expect(nullSession.viaRipper, isFalse);
      expect(nullSession.url, direct);
      expect(nullSession.fallbackUrl, direct);
      expect(nullFake.lastEnabled, isTrue);
      expect(nullFake.lastVideo, direct);
      expect(nullFake.lastCandidates, [
        'https://cdn/116-avc1.640032.m4s',
        direct,
      ]);
      expect(nullFake.closes, 1);
      nullSession.close();
      expect(nullFake.closes, 1);

      final sameFake = _FakeRipper(
        ({required enabled, required video, videoCandidates}) => (
          video: video,
          audio: null,
        ),
      );
      final sameSession = await TvClip.openWebpSession(
        video,
        ripper: true,
        ripperFactory: () => sameFake,
      );
      expect(sameSession.viaRipper, isFalse);
      expect(sameSession.url, direct);
      expect(sameFake.closes, 1);

      final errorFake = _FakeRipper(
        ({required enabled, required video, videoCandidates}) =>
            throw StateError('boom'),
      );
      final errorSession = await TvClip.openWebpSession(
        video,
        ripper: true,
        ripperFactory: () => errorFake,
      );
      expect(errorSession.viaRipper, isFalse);
      expect(errorSession.url, direct);
      expect(errorFake.closes, 1);
    });

    test('close() delegates once when viaRipper is true', () async {
      final video = _data().dash!.video!.firstWhere((v) => v.id == 116);
      final fake = _FakeRipper(
        ({required enabled, required video, videoCandidates}) => (
          video: 'http://127.0.0.1:9/t/0',
          audio: null,
        ),
      );
      final session = await TvClip.openWebpSession(
        video,
        ripper: true,
        ripperFactory: () => fake,
      );
      expect(session.viaRipper, isTrue);
      expect(session.url, 'http://127.0.0.1:9/t/0');
      expect(session.fallbackUrl, 'https://spare/116-avc1.640032.m4s');
      expect(fake.closes, 0);
      session
        ..close()
        ..close();
      expect(fake.closes, 1);
    });

    test('webpEnableHa disables hardware decode on Android only', () {
      expect(TvClip.webpEnableHa(true, isAndroid: true), isFalse);
      expect(TvClip.webpEnableHa(false, isAndroid: true), isFalse);
      expect(TvClip.webpEnableHa(true, isAndroid: false), isTrue);
      expect(TvClip.webpEnableHa(false, isAndroid: false), isFalse);
    });
  });

  test('upstream\'s long press has the row, and WebP as it was', () {
    final view = File(
      'lib/plugin/pl_player/view/view.dart',
    ).readAsStringSync();
    expect('TvClipDialog.row('.allMatches(view), hasLength(1));
    expect(view, contains('TvClipDialog.start('));
    expect(view, contains('played ?? ctr.playerStatus.isPlaying'));
    expect(view, contains('WebpPreset preset = WebpPreset.def;'));
    // With the row it's higher than a phone on its side.
    expect(
      view,
      contains("Text('动态截图'),\n            scrollable: true,\n"),
    );
    // The live room and the TV have no long press.
    expect(view, contains('&& !isLive\n'));
  });
}
