// A fresh play link on its way (docs/tv/PLAN.md, M27.9), on the app's own
// video page and live room: upstream's controllers as they are, their
// requests answered here, over the app's player controller and ExoPlayer with
// a fake bridge. `tv_exo_player_test.dart` has the player's own states.
import 'dart:async';
import 'dart:io';

import 'package:PiliPlus/http/api.dart';
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_type.dart';
import 'package:PiliPlus/pages/live_room/controller.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/tv/tv_exo_picks.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_qualities.dart';
import 'package:PiliPlus/tv/tv_exo_recovery.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
// ignore: depend_on_referenced_packages
import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:dio/dio.dart'
    show Interceptor, RequestInterceptorHandler, RequestOptions, Response;
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

const String _tag = 'hero';

// Media3's playback states, as the bridge sends them.
const int _ready = 3;

const _codecs = {
  'AVC': 'avc1.640032',
  'HEVC': 'hev1.1.6.L120.90',
  'AV1': 'av01.0.08M.08',
};

/// The Kotlin side: what it was asked, and the events it sends back.
class _Bridge {
  _Bridge() {
    _messenger.setMockMethodCallHandler(TvExoPlayer.channel, (call) async {
      calls.add(call);
      if (call.method == 'open') _gen = (call.arguments as Map)['gen'];
      await hold?.call(call);
      return switch (call.method) {
        'supports' => [
          for (final Map s in call.arguments as List)
            '${s['codecs']}'.startsWith(refused ?? '-') ? 'no' : 'yes',
        ],
        'displayHdr' => <int>[],
        _ => null,
      };
    });
    addTearDown(
      () => _messenger.setMockMethodCallHandler(TvExoPlayer.channel, null),
    );
  }

  final List<MethodCall> calls = [];
  Object? _gen;

  /// Awaited before each call is answered: a slow round trip.
  Future<void> Function(MethodCall call)? hold;

  /// The codec no decoder here plays.
  String? refused;

  List<Map> get opens => [
    for (final c in calls)
      if (c.method == 'open') c.arguments as Map,
  ];

  static TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Future<void> send(String method, Map<String, Object?> args) =>
      _messenger.handlePlatformMessage(
        TvExoPlayer.channel.name,
        TvExoPlayer.channel.codec.encodeMethodCall(
          MethodCall(method, {...args, 'gen': _gen}),
        ),
        (_) {},
      );

  Future<void> state(int state, {bool play = true}) => send('state', {
    'state': state,
    'playWhenReady': play,
    'loading': false,
  });

  Future<void> position(int seconds) => send('position', {
    'pos': seconds * 1000,
    'buf': (seconds + 10) * 1000,
    'dur': 600000,
  });

  Future<void> tracks({int video = 1}) => send('tracks', {
    'videoTracks': video,
    'videoSelected': video > 0,
    'audioTracks': 1,
    'audioSelected': 1,
  });

  Future<void> error(String kind, {bool recoverable = true, int? status}) =>
      send('error', {
        'kind': kind,
        'recoverable': recoverable,
        'status': ?status,
      });
}

/// Bilibili, as far as play links go. Each answer hands out the next link.
class _Server extends Interceptor {
  /// Holds the answers to play links until it completes.
  Completer<void>? answer;

  /// Play links are refused.
  bool down = false;

  int links = 0;

  /// What was asked, by path.
  final List<(String, Map<String, dynamic>)> asked = [];

  /// Where each episode was left, in seconds.
  final Map<int, int> progress = {};

  /// Each episode's segment to skip, as SponsorBlock has it, in seconds.
  final Map<int, (int, int)> segments = {};

  /// A 番剧's 片头, in seconds.
  (int, int)? opening;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final q = options.queryParameters;
    asked.add((options.path, q));
    Object? data = {'code': -1, 'message': '没有'};
    if (options.path == Api.ugcUrl) {
      final gate = answer;
      await gate?.future;
      if (!down) data = {'code': 0, 'data': _video(q['cid'] as int)};
    } else if (options.path == Api.liveRoomInfo) {
      final gate = answer;
      await gate?.future;
      if (!down) data = {'code': 0, 'data': _room(q['qn'] as int)};
    } else if (options.path.contains('skipSegments')) {
      final segment = segments[q['cid']];
      data = [
        if (segment != null)
          {
            'cid': '${q['cid']}',
            'category': 'sponsor',
            'segment': [segment.$1, segment.$2],
            'UUID': 'u${q['cid']}',
            'videoDuration': 600,
          },
      ];
    }
    handler.resolve(
      Response(requestOptions: options, statusCode: 200, data: data),
    );
  }

  Map<String, dynamic> _video(int cid) {
    final link = ++links;
    return {
      'timelength': 600000,
      'accept_quality': [80, 64, 32],
      'support_formats': [
        for (final (q, name) in [(80, '1080P'), (64, '720P'), (32, '480P')])
          {
            'quality': q,
            'new_description': '$name ($cid)',
            'codecs': _codecs.values.toList(),
          },
      ],
      'last_play_time': (progress[cid] ?? 0) * 1000,
      if (opening case final o?)
        'clip_info_list': [
          {'start': o.$1, 'end': o.$2, 'clipType': 'CLIP_TYPE_OP'},
        ],
      'dash': {
        'duration': 600,
        'video': [
          for (final q in [80, 64, 32])
            for (final MapEntry(:key, :value) in _codecs.entries)
              {
                'id': q,
                'base_url': 'https://cdn.test/$cid-$q-$key.m4s?link=$link',
                'codecs': value,
                'width': 1920,
                'height': 1080,
                'frame_rate': '30',
              },
        ],
        'audio': [
          for (final a in [30280, 30232])
            {
              'id': a,
              'base_url': 'https://cdn.test/$cid-$a.m4a?link=$link',
              'codecs': 'mp4a.40.2',
            },
        ],
      },
    };
  }

  /// A room at the 画质 asked for, on two hosts.
  Map<String, dynamic> _room(int qn) {
    final link = ++links;
    return {
      'room_id': 1,
      'uid': 2,
      'live_status': 1,
      'playurl_info': {
        'playurl': {
          'g_qn_desc': [
            {'qn': 10000, 'desc': '原画'},
            {'qn': 400, 'desc': '蓝光'},
            {'qn': 250, 'desc': '超清'},
          ],
          'stream': [
            {
              'protocol_name': 'http_hls',
              'format': [
                {
                  'format_name': 'fmp4',
                  'codec': [
                    {
                      'codec_name': 'avc',
                      'current_qn': qn,
                      'accept_qn': [10000, 400, 250],
                      'base_url': '/$qn.m3u8',
                      'url_info': [
                        for (final host in ['a', 'b'])
                          {
                            'host': 'https://$host.test',
                            'extra': '?link=$link',
                          },
                      ],
                    },
                  ],
                },
              ],
            },
          ],
        },
      },
    };
  }
}

class _Wifi extends ConnectivityPlatform {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => const [
    ConnectivityResult.wifi,
  ];
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late _Bridge bridge;
  late _Server server;
  late PlPlayerController pl;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('tv_exo_fresh_link_');
    Hive.init(tempDir.path);
    Future<Box> box(String name) => Hive.openBox(name, bytes: Uint8List(0));
    GStorage.setting = await box('setting');
    GStorage.video = await box('video');
    GStorage.localCache = await box('localCache');
    await GStorage.localCache.putAll({
      LocalCacheKey.mixinKey: 'key',
      LocalCacheKey.timeStamp: DateTime.now().millisecondsSinceEpoch,
    });
    ThemeUtils.themeMode = ThemeMode.light;
    ThemeUtils.lightTheme = ThemeData.light();
    Request();
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  setUp(() async {
    await GStorage.setting.clear();
    await GStorage.setting.putAll({
      SettingBoxKey.autoPlayEnable: true,
      SettingBoxKey.enableSponsorBlock: true,
    });
    // On the TV, so `ConnectivityUtils.isWiFi` asks the same on a Mac and on
    // CI's Linux.
    TvPlatform.setTvModeForTesting(true);
    ConnectivityPlatform.instance = _Wifi();
    TvExoPlayer.tryAnywayNext = false;
    final hooks = TvExoRecovery.page().hooks;
    TvExoPlayer.addHooks(hooks);
    bridge = _Bridge();
    server = _Server();
    Request.dio.interceptors.insert(0, server);
    const wakelock =
        'dev.flutter.pigeon.wakelock_plus_platform_interface.'
        'WakelockPlusApi.toggle';
    binding.defaultBinaryMessenger.setMockMessageHandler(
      wakelock,
      (_) async => const StandardMessageCodec().encodeMessage([null]),
    );
    addTearDown(() {
      Request.dio.interceptors.remove(server);
      binding.defaultBinaryMessenger.setMockMessageHandler(wakelock, null);
      TvPlatform.setTvModeForTesting(false);
      TvExoPlayer.removeHooks(hooks);
      PlPlayerController.instance?.dispose();
      Get.reset();
    });
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
  }

  Future<void> app(WidgetTester tester) => tester.pumpWidget(
    GetMaterialApp(
      navigatorObservers: [FlutterSmartDialog.observer],
      builder: FlutterSmartDialog.init(),
      home: const Scaffold(),
    ),
  );

  /// What the player was asked to open since the last look: the file, its
  /// link, and where it starts.
  List<String> opens() {
    final said = [
      for (final open in bridge.opens)
        '${Uri.parse(open['video']).host == 'cdn.test' ? '' : Uri.parse(open['video']).host}'
            '${Uri.parse(open['video']).path.split('.').first} '
            'link ${Uri.parse(open['video']).queryParameters['link']} '
            'at ${(open['startMs'] as int) ~/ 1000}',
    ];
    bridge.calls.clear();
    return said;
  }

  /// What the toasts of the next 15 s say about a stream that can't play here,
  /// one after the other.
  Future<Set<String>> toasts(WidgetTester tester) async {
    final said = <String>{};
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 250));
      said.addAll([
        for (final text in find.textContaining('本次使用').evaluate())
          (text.widget as Text).data!,
      ]);
    }
    return said;
  }

  /// Past every timer the page and the player still have.
  Future<void> close(WidgetTester tester) async {
    Get
      ..delete<VideoDetailController>(tag: _tag)
      ..delete<LiveRoomController>(tag: _tag);
    pl.dispose();
    bridge.hold = null;
    server.links = 0;
    // A 画质 picked in the test, which the setting keeps.
    await GStorage.setting.delete(SettingBoxKey.defaultVideoQa);
    await toasts(tester);
  }

  TvExoPlayer exo() => pl.videoPlayerController! as TvExoPlayer;

  /// A link the CDN refuses, or lets through again.
  Future<void> refuse(WidgetTester tester) async {
    await bridge.error('http', status: 403);
    await settle(tester);
  }

  void hold() => server.answer = Completer();

  Future<void> answer(WidgetTester tester) async {
    server.answer!.complete();
    server.answer = null;
    await settle(tester);
  }

  /// The player's own page, with `view.dart`'s part in it.
  void owner([String tag = _tag]) => PlPlayerController.setPlayCallBack(
    pl.play,
    playOwner: (tag: tag, type: null),
  );

  /// `positionListener` in `view.dart`, while [page] is on top.
  final listeners = <VideoDetailController, ValueChanged<Duration>>{};
  void listen(VideoDetailController page) => pl.addPositionListener(
    listeners[page] = (position) => page.playedTime = position,
  );

  /// Upstream's video page with its first episode open at 1:00, [paused] or
  /// playing.
  Future<VideoDetailController> video(
    WidgetTester tester, {
    bool paused = false,
    VideoType type = VideoType.ugc,
    String first = '/1-80-AVC link 1 at 0',
  }) async {
    await app(tester);
    Get.routing.args = {
      'videoType': type,
      'bvid': 'BV1',
      'aid': 1,
      'cid': 1,
      'heroTag': _tag,
    };
    final page = Get.put(VideoDetailController(), tag: _tag);
    pl = page.plPlayerController;
    owner();
    unawaited(page.queryVideoUrl());
    await settle(tester);
    listen(page);
    await bridge.state(_ready);
    await bridge.tracks();
    await bridge.position(60);
    if (paused) {
      await pl.pause();
      await bridge.state(_ready, play: false);
    }
    await settle(tester);
    expect(opens(), [first]);
    server.asked.clear();
    return page;
  }

  /// 下集, as the introduction's `onChangeEpisode` does it.
  void next(VideoDetailController page, int cid) => page
    ..plPlayerController.pause()
    ..makeHeartBeat()
    ..onReset()
    ..cid.value = cid
    ..queryVideoUrl();

  group('a pick while 正在刷新链接… shows', () {
    /// Each menu's pick that ends in upstream's `updatePlayer`, and what the
    /// fresh link opens.
    final picks = <String, (void Function(VideoDetailController), String)>{
      '解码格式': (
        (page) => TvExoPicks.decodeFormat(page, _codecs['AV1']),
        '/1-80-AV1',
      ),
      '画质': ((page) => TvExoPicks.videoQuality(page, 64), '/1-64-AVC'),
      '画质, this once': (
        (page) => TvExoPicks.videoQuality(page, 32, once: true),
        '/1-32-AVC',
      ),
      '音质': (
        // The HUD's and upstream's sheet alike.
        (page) => page
          ..plPlayerController.cacheAudioQa = 30232
          ..currentAudioQa = AudioQuality.k132
          ..updatePlayer(),
        '/1-80-AVC',
      ),
    };

    for (final MapEntry(key: name, value: (pick, file)) in picks.entries) {
      testWidgets('$name: the fresh link opens it, where and as the user left '
          'the video', (tester) async {
        for (final paused in [false, true]) {
          final page = await video(tester, paused: paused);
          hold();
          await refuse(tester);
          pick(page);
          await settle(tester);
          // Nothing opens on the dead link, and the wait still shows.
          expect(opens(), isEmpty);
          expect(TvExoPlayer.isRefetching(exo()), isTrue);
          expect(exo().recovering.value, paused ? '正在刷新链接…' : null);
          expect(pl.isBuffering.value, isTrue);
          expect(pl.playerStatus.isPlaying, !paused);
          await pl.seekTo(const Duration(seconds: 90));
          expect(pl.position.value, 90);
          await answer(tester);
          final Map open = bridge.opens.last;
          expect(open['audio'], contains(name == '音质' ? '-30232.' : '-30280.'));
          expect(opens(), ['$file link 2 at 90']);
          expect(exo().state.playing, !paused);
          expect(pl.playerStatus.isPlaying, !paused);
          await close(tester);
        }
      });

      testWidgets('$name: a fetch that fails ends on the failure screen, and '
          '重试 still has it', (tester) async {
        final page = await video(tester);
        hold();
        server.down = true;
        await refuse(tester);
        pick(page);
        await settle(tester);
        await answer(tester);
        expect(exo().failed.value, '视频链接打开失败（HTTP 403），已停止播放');
        // Nothing retries the old link behind it.
        await tester.pump(const Duration(seconds: 30));
        expect(opens(), isEmpty);
        server.down = false;
        await pl.play();
        await settle(tester);
        expect(opens(), ['$file link 2 at 60']);
        expect(exo().state.playing, isTrue);
        await close(tester);
      });
    }

    testWidgets('仍要尝试: the fresh link tries it, once', (tester) async {
      bridge.refused = 'av01';
      final page = await video(tester);
      hold();
      await refuse(tester);
      final av1 = TvExoQualities.reportOf(page.data)!.refusedOf(80).single;
      TvExoPicks.tryAnyway(page, av1.video);
      await settle(tester);
      expect(opens(), isEmpty);
      await answer(tester);
      expect(bridge.opens.single['tryAnyway'], isTrue);
      expect(opens(), ['/1-80-AV1 link 2 at 60']);
      await bridge.error('decoder', recoverable: false);
      expect(exo().failed.value, startsWith('仍要尝试失败'));
      await close(tester);
    });

    testWidgets('仍要尝试, then 下集: the next episode isn\'t a try', (
      tester,
    ) async {
      bridge.refused = 'av01';
      final page = await video(tester);
      hold();
      await refuse(tester);
      final av1 = TvExoQualities.reportOf(page.data)!.refusedOf(80).single;
      TvExoPicks.tryAnyway(page, av1.video);
      await settle(tester);
      next(page, 2);
      await settle(tester);
      await answer(tester);
      expect(bridge.opens.single['tryAnyway'], isFalse);
      expect(opens(), ['/2-80-AVC link 3 at 0']);
      await close(tester);
    });

    testWidgets('听视频 off: the fresh link has the picture', (tester) async {
      final page = await video(tester);
      // The page opened the sound alone, as a fresh link does in 听视频.
      pl.onlyPlayAudio.value = true;
      await refuse(tester);
      await bridge.state(_ready);
      await bridge.tracks(video: 0);
      await bridge.position(60);
      expect(opens(), ['/1-30280 link 2 at 60']);
      hold();
      await refuse(tester);
      // As the header's 听视频 does with no video track to turn on.
      pl.onlyPlayAudio.value = false;
      unawaited(page.playerInit());
      await settle(tester);
      expect(opens(), isEmpty);
      await answer(tester);
      expect(opens(), ['/1-80-AVC link 3 at 60']);
      expect(exo().state.playing, isTrue);
      await close(tester);
    });

    testWidgets('then 下集: the new episode opens by its own', (tester) async {
      server.progress[2] = 7;
      final page = await video(tester);
      hold();
      await refuse(tester);
      TvExoPicks.decodeFormat(page, _codecs['AV1']);
      await pl.seekTo(const Duration(seconds: 90));
      await settle(tester);
      next(page, 2);
      await settle(tester);
      // From the old episode's list, which is still up.
      TvExoPicks.decodeFormat(page, _codecs['AV1']);
      await settle(tester);
      expect(opens(), isEmpty);
      await answer(tester);
      expect(opens(), ['/2-80-AVC link 3 at 7']);
      expect(exo().state.playing, isTrue);
      await close(tester);
    });

    testWidgets('then 下集, and the fetch fails: 重试 opens the new episode', (
      tester,
    ) async {
      server.progress[2] = 7;
      final page = await video(tester);
      hold();
      server.down = true;
      await refuse(tester);
      next(page, 2);
      await settle(tester);
      TvExoPicks.decodeFormat(page, _codecs['AV1']);
      await settle(tester);
      await answer(tester);
      expect(exo().failed.value, isNotNull);
      server.down = false;
      await pl.play();
      await settle(tester);
      expect(opens(), ['/2-80-AVC link 2 at 7']);
      await close(tester);
    });

    testWidgets('with the link there and not open yet: it opens next, as the '
        'user left the video', (tester) async {
      for (final (call, paused) in [
        ('pause', false),
        ('setNormalization', false),
        ('open', false),
        ('open', true),
      ]) {
        final page = await video(tester, paused: paused);
        hold();
        await refuse(tester);
        final gate = Completer<void>();
        bridge.hold = (c) async {
          if (c.method == call) await gate.future;
        };
        // Upstream pauses first, and waits for it.
        await answer(tester);
        TvExoPicks.decodeFormat(page, _codecs['AV1']);
        await settle(tester);
        gate.complete();
        await settle(tester);
        expect(opens().last, '/1-80-AV1 link 2 at 60', reason: call);
        expect(exo().state.playing, !paused, reason: call);
        expect(pl.playerStatus.isPlaying, !paused, reason: call);
        await close(tester);
      }
    });

    testWidgets('a tap on the loading sign waits too', (tester) async {
      final page = await video(tester);
      hold();
      await refuse(tester);
      await pl.refreshPlayer();
      await settle(tester);
      expect(opens(), isEmpty);
      await pl.pause();
      await pl.refreshPlayer();
      await answer(tester);
      expect(opens(), ['/1-80-AVC link 2 at 60']);
      expect(exo().state.playing, isFalse);

      await bridge.state(_ready, play: false);
      await bridge.position(60);
      hold();
      server.down = true;
      await refuse(tester);
      await pl.refreshPlayer();
      await answer(tester);
      expect(exo().failed.value, isNotNull);
      expect(opens(), isEmpty);
      expect(page.cid.value, 1);
      await close(tester);
    });
  });

  /// Another page opens over [page], as `didPushNext` in `view.dart` has it.
  void cover(VideoDetailController page) {
    page
      ..videoState.value = false
      ..cancelBlockListener()
      ..playerStatus = pl.playerStatus
      ..makeHeartBeat();
    pl
      ..removePositionListener(listeners.remove(page)!)
      ..pause();
  }

  /// [page] is on top again, as `didPopNext` has it.
  void uncover(VideoDetailController page) {
    pl.isLive = false;
    if (pl.playerStatus.isPlaying && !page.playerStatus!.isPlaying) pl.pause();
    owner(page.heroTag);
    listen(page);
    page.playerInit(autoplay: page.playerStatus!.isPlaying);
  }

  /// A video page over the first one, playing its own episode.
  Future<VideoDetailController> over(
    WidgetTester tester,
    VideoDetailController page,
    int cid,
  ) async {
    cover(page);
    Get.routing.args = {
      'videoType': VideoType.ugc,
      'bvid': 'BV$cid',
      'aid': cid,
      'cid': cid,
      'heroTag': 'hero$cid',
    };
    final top = Get.put(VideoDetailController(), tag: 'hero$cid');
    owner(top.heroTag);
    listen(top);
    unawaited(top.queryVideoUrl());
    await settle(tester);
    return top;
  }

  /// Back from [top]: its route goes, and its player's count with it.
  void leave(GetxController top, String tag) {
    pl.onPopInvokedWithResult(true, null);
    if (top is VideoDetailController) {
      Get.delete<VideoDetailController>(tag: tag);
    } else {
      Get.delete<LiveRoomController>(tag: tag);
    }
    pl.dispose();
  }

  group('another page over it while 正在刷新链接… shows', () {
    testWidgets('back before the answer: the player shows, and the fresh link '
        'opens as the user left the video', (tester) async {
      for (final paused in [false, true]) {
        final page = await video(tester, paused: paused);
        hold();
        await refuse(tester);
        cover(page);
        await settle(tester);
        uncover(page);
        await settle(tester);
        expect(opens(), isEmpty);
        expect(page.videoState.value, isTrue);
        expect(exo().recovering.value, paused ? '正在刷新链接…' : null);
        expect(pl.playerStatus.isPlaying, !paused);
        await answer(tester);
        expect(opens(), ['/1-80-AVC link 2 at 60']);
        expect(exo().state.playing, !paused);
        expect(pl.playerStatus.isPlaying, !paused);
        await close(tester);
      }
    });

    testWidgets('back before a fetch that fails: the failure screen shows', (
      tester,
    ) async {
      final page = await video(tester);
      hold();
      server.down = true;
      await refuse(tester);
      cover(page);
      await settle(tester);
      uncover(page);
      await answer(tester);
      expect(exo().failed.value, isNotNull);
      expect(page.videoState.value, isTrue);
      expect(opens(), isEmpty);
      await close(tester);
    });

    testWidgets('back as the fresh link opens: it plays on', (tester) async {
      final page = await video(tester);
      hold();
      await refuse(tester);
      cover(page);
      await settle(tester);
      final gate = Completer<void>();
      bridge.hold = (c) async {
        if (c.method == 'setNormalization') await gate.future;
      };
      await answer(tester);
      uncover(page);
      gate.complete();
      await settle(tester);
      expect(opens().last, '/1-80-AVC link 2 at 60');
      expect(page.videoState.value, isTrue);
      expect(exo().state.playing, isTrue);
      await close(tester);
    });

    testWidgets('a video over it plays its own, and the answer waits for the '
        'user to come back', (tester) async {
      final page = await video(tester);
      hold();
      await refuse(tester);
      final late = server.answer!;
      server.answer = null;
      final top = await over(tester, page, 2);
      expect(opens(), ['/2-80-AVC link 2 at 0']);
      expect(exo().state.playing, isTrue);
      late.complete();
      await settle(tester);
      expect(opens(), isEmpty);
      expect(exo().state.playing, isTrue);
      expect(page.videoState.value, isFalse);
      leave(top, 'hero2');
      uncover(page);
      await settle(tester);
      expect(opens(), ['/1-80-AVC link 3 at 60']);
      expect(exo().state.playing, isTrue);
      await close(tester);
    });

    testWidgets('back from a video before the answer: it plays on, on either '
        'link', (tester) async {
      final page = await video(tester);
      hold();
      await refuse(tester);
      final late = server.answer!;
      server.answer = null;
      final top = await over(tester, page, 2);
      leave(top, 'hero2');
      opens();
      uncover(page);
      await settle(tester);
      expect(opens(), ['/1-80-AVC link 1 at 60']);
      expect(exo().state.playing, isTrue);
      late.complete();
      await settle(tester);
      expect(opens(), ['/1-80-AVC link 3 at 60']);
      expect(exo().state.playing, isTrue);
      await close(tester);
    });

    testWidgets('and closed itself: the page under it plays on alone', (
      tester,
    ) async {
      final under = await video(tester);
      final page = await over(tester, under, 2);
      expect(opens(), ['/2-80-AVC link 2 at 0']);
      await bridge.state(_ready);
      hold();
      await refuse(tester);
      leave(page, 'hero2');
      uncover(under);
      await settle(tester);
      expect(opens(), ['/1-80-AVC link 1 at 60']);
      expect(exo().state.playing, isTrue);
      await answer(tester);
      expect(opens(), isEmpty);
      expect(pl.cid, 1);
      expect(exo().state.playing, isTrue);
      await close(tester);
    });

    testWidgets('and closed itself as a pick waited for the fresh link to '
        'open: the pick goes too', (tester) async {
      final under = await video(tester);
      final page = await over(tester, under, 2);
      await bridge.state(_ready);
      hold();
      await refuse(tester);
      final gate = Completer<void>();
      bridge.hold = (c) async {
        if (c.method == 'setNormalization') await gate.future;
      };
      await answer(tester);
      TvExoPicks.decodeFormat(page, _codecs['AV1']);
      await settle(tester);
      opens();
      leave(page, 'hero2');
      uncover(under);
      gate.complete();
      await settle(tester);
      expect(opens(), ['/1-80-AVC link 1 at 60']);
      expect(pl.cid, 1);
      await close(tester);
    });

    testWidgets('no page has the player\'s callback (a live room over it '
        'closed late): the fresh link still opens', (tester) async {
      await video(tester);
      hold();
      await refuse(tester);
      PlPlayerController.setPlayCallBack(null);
      await answer(tester);
      expect(opens(), ['/1-80-AVC link 2 at 60']);
      await close(tester);
    });
  });

  group('下集 as the fresh link opens', () {
    testWidgets('opens the new episode, where it was left', (tester) async {
      for (final call in ['pause', 'setNormalization', 'open']) {
        for (final picked in [false, true]) {
          server.progress[2] = 7;
          final page = await video(tester);
          hold();
          await refuse(tester);
          final gate = Completer<void>();
          bridge.hold = (c) async {
            if (c.method == call) await gate.future;
          };
          await answer(tester);
          if (picked) TvExoPicks.decodeFormat(page, _codecs['AV1']);
          next(page, 2);
          await settle(tester);
          hold();
          gate.complete();
          await settle(tester);
          final reason = '$call, picked: $picked';
          expect(opens(), ['/1-80-AVC link 2 at 60'], reason: reason);
          // Paused meanwhile, as by any 下集.
          expect(exo().state.playing, isFalse, reason: reason);
          await answer(tester);
          expect(opens(), ['/2-80-AVC link 3 at 7'], reason: reason);
          expect(exo().state.playing, isTrue, reason: reason);
          await close(tester);
        }
      }
    });
  });

  testWidgets('下集 as the fresh link opens, and its own link is refused: as '
      'upstream', (tester) async {
    final page = await video(tester);
    hold();
    await refuse(tester);
    final gate = Completer<void>();
    bridge.hold = (c) async {
      if (c.method == 'open') await gate.future;
    };
    await answer(tester);
    next(page, 2);
    server.down = true;
    gate.complete();
    await settle(tester);
    expect(opens(), ['/1-80-AVC link 2 at 60']);
    expect(page.videoState.value, isFalse);
    expect(exo().state.playing, isFalse);
    expect(exo().failed.value, isNull);
    await close(tester);
  });

  group('重试 after a fetch that 下集 came into and that failed', () {
    Future<VideoDetailController> failed(
      WidgetTester tester, {
      VideoType type = VideoType.ugc,
      String first = '/1-80-AVC link 1 at 0',
    }) async {
      final page = await video(tester, type: type, first: first);
      hold();
      server.down = true;
      await refuse(tester);
      next(page, 2);
      // Over the old episode, whose bar is still up.
      await pl.seekTo(const Duration(seconds: 90));
      await settle(tester);
      await answer(tester);
      expect(exo().failed.value, isNotNull);
      server
        ..down = false
        ..asked.clear();
      opens();
      return page;
    }

    testWidgets('opens the new episode where it was left', (tester) async {
      server.progress[2] = 7;
      await failed(tester);
      await pl.play();
      await settle(tester);
      expect(opens(), ['/2-80-AVC link 2 at 7']);
      await close(tester);
    });

    testWidgets('and from its start when it wasn\'t watched, also when the '
        'first 重试 fails', (tester) async {
      await failed(tester);
      server.down = true;
      await pl.play();
      await settle(tester);
      expect(exo().failed.value, isNotNull);
      server.down = false;
      await pl.play();
      await settle(tester);
      expect(opens(), ['/2-80-AVC link 2 at 0']);
      await close(tester);
    });

    testWidgets('has the new episode\'s SponsorBlock', (tester) async {
      server.segments[2] = (20, 30);
      final page = await failed(tester);
      expect(page.segmentProgressList, isEmpty);
      await pl.play();
      await settle(tester);
      expect(server.asked.map((e) => e.$1), contains(endsWith('skipSegments')));
      expect(page.segmentProgressList, hasLength(1));
      await bridge.position(1);
      await close(tester);
    });

    testWidgets('has a 番剧\'s 片头 to skip', (tester) async {
      server.opening = (0, 80);
      final page = await failed(
        tester,
        type: VideoType.pgc,
        first: '/1-80-AVC link 1 at 80',
      );
      expect(page.segmentProgressList, isEmpty);
      await pl.play();
      await settle(tester);
      expect(page.segmentProgressList, hasLength(1));
      expect(opens(), ['/2-80-AVC link 2 at 80']);
      await bridge.position(80);
      await close(tester);
    });

    testWidgets('is all there is: no 降低画质 to the old episode\'s', (
      tester,
    ) async {
      await failed(tester);
      expect(TvExoPlayer.hooks!.lowerQuality(), isNull);
      server.down = true;
      await pl.play();
      await settle(tester);
      expect(TvExoPlayer.hooks!.lowerQuality(), isNull);
      server.down = false;
      await pl.play();
      await settle(tester);
      expect(opens(), ['/2-80-AVC link 2 at 0']);
      await bridge.error('decoder', recoverable: false);
      expect(TvExoPlayer.hooks!.lowerQuality()!.label, '720P (2)');
      await close(tester);
    });

    testWidgets('is what a pick from the old episode\'s list does', (
      tester,
    ) async {
      bridge.refused = 'av01';
      for (final (pick, file)
          in <(void Function(VideoDetailController), String)>[
            (
              (page) => TvExoPicks.decodeFormat(page, _codecs['HEVC']),
              '80-AVC',
            ),
            // Saved, so the new episode's too.
            ((page) => TvExoPicks.videoQuality(page, 64), '64-AVC'),
            (
              (page) => TvExoPicks.tryAnyway(
                page,
                TvExoQualities.reportOf(page.data)!.refusedOf(80).single.video,
              ),
              '80-AVC',
            ),
          ]) {
        server.progress[2] = 7;
        final page = await failed(tester);
        pick(page);
        await settle(tester);
        expect(bridge.opens.single['tryAnyway'], isFalse);
        expect(opens(), ['/2-$file link 2 at 7']);
        expect(exo().state.playing, isTrue);
        await close(tester);
      }
    });

    testWidgets('and a pick while the new episode\'s own link is asked for '
        'waits for it', (tester) async {
      server.progress[2] = 7;
      final page = await video(tester);
      await bridge.error('decoder', recoverable: false);
      hold();
      next(page, 2);
      TvExoPicks.decodeFormat(page, _codecs['AV1']);
      await settle(tester);
      expect(opens(), isEmpty);
      await answer(tester);
      expect(opens(), ['/2-80-AVC link 2 at 7']);
      expect(exo().state.playing, isTrue);
      await close(tester);
    });

    testWidgets('stays there when the user comes back to the page', (
      tester,
    ) async {
      final page = await failed(tester);
      cover(page);
      await settle(tester);
      uncover(page);
      await settle(tester);
      expect(opens(), isEmpty);
      expect(page.videoState.value, isTrue);
      expect(exo().failed.value, isNotNull);
      await close(tester);
    });

    testWidgets('the same episode goes on where it was', (tester) async {
      server.progress[1] = 7;
      final page = await video(tester, first: '/1-80-AVC link 1 at 7');
      hold();
      server.down = true;
      await refuse(tester);
      await answer(tester);
      expect(exo().failed.value, isNotNull);
      server
        ..down = false
        ..asked.clear();
      await pl.play();
      await settle(tester);
      expect(opens(), ['/1-80-AVC link 2 at 60']);
      expect(
        server.asked.map((e) => e.$1),
        isNot(contains(endsWith('skipSegments'))),
      );
      expect(page.cid.value, 1);
      await close(tester);
    });
  });

  group('the toast for a stream that can\'t play here', () {
    setUp(
      () => GStorage.setting.put(SettingBoxKey.preferCodecs, const [
        'HEVC',
        'AVC',
        'AV1',
      ]),
    );
    const hevc = '/1-80-HEVC link 1 at 0';

    testWidgets('goes by the 解码格式 picked during the fetch', (tester) async {
      bridge.refused = 'hev1';
      final page = await video(tester);
      expect(await toasts(tester), {
        '1080P (1) HEVC：HEVC 解码器不支持，本次使用 1080P (1) AVC',
      });
      hold();
      await refuse(tester);
      TvExoPicks.decodeFormat(page, _codecs['AV1']);
      await answer(tester);
      expect(opens(), ['/1-80-AV1 link 2 at 60']);
      expect(await toasts(tester), isEmpty);
      await close(tester);
    });

    testWidgets('isn\'t for an episode the page has left', (tester) async {
      final page = await video(tester, first: hevc);
      hold();
      await refuse(tester);
      next(page, 2);
      bridge.refused = 'hev1';
      await answer(tester);
      expect(opens(), ['/2-80-AVC link 3 at 0']);
      expect(await toasts(tester), {
        '1080P (2) HEVC：HEVC 解码器不支持，本次使用 1080P (2) AVC',
      });
      await close(tester);
    });

    for (final call in ['audioSupport', 'supports']) {
      testWidgets('a pick or 下集 while the decoders are asked ($call) counts', (
        tester,
      ) async {
        for (final episode in [false, true]) {
          server.progress[2] = 7;
          final page = await video(tester, first: hevc);
          hold();
          await refuse(tester);
          final gate = Completer<void>();
          bridge.hold = (c) async {
            if (c.method == call) await gate.future;
          };
          await answer(tester);
          if (episode) {
            next(page, 2);
          } else {
            TvExoPicks.decodeFormat(page, _codecs['AV1']);
          }
          await settle(tester);
          expect(opens(), isEmpty);
          gate.complete();
          await settle(tester);
          expect(opens(), [
            if (episode) '/2-80-HEVC link 3 at 7' else '/1-80-AV1 link 2 at 60',
          ]);
          expect(exo().state.playing, isTrue);
          await close(tester);
        }
      });
    }
  });

  group('a live room, whose 重试 asks for a fresh link', () {
    /// Upstream's live room on its failure screen, its link worn out; [over]
    /// a video page, or by itself.
    Future<LiveRoomController> room(
      WidgetTester tester, {
      bool over = false,
    }) async {
      final tag = over ? 'room' : _tag;
      if (!over) await app(tester);
      Get.routing.args = 1;
      final page = LiveRoomController(tag);
      pl = page.plPlayerController;
      owner(tag);
      Get.put(page, tag: tag);
      await settle(tester);
      expect(opens(), ['a.test/10000 link ${over ? 2 : 1} at 0']);
      for (var i = 0; i <= TvExoPlayer.liveAttempts; i++) {
        await bridge.error('http', status: 403);
        await tester.pump(const Duration(seconds: 4));
      }
      expect(exo().failed.value, isNotNull);
      opens();
      return page;
    }

    testWidgets('画质 picked meanwhile is what opens, once', (tester) async {
      final page = await room(tester);
      hold();
      unawaited(pl.play());
      await settle(tester);
      unawaited(page.changeQn(LiveQuality.bluRay));
      await settle(tester);
      expect(page.currentQn.value, LiveQuality.bluRay);
      await answer(tester);
      expect(opens(), ['a.test/400 link 3 at 0']);
      expect(page.currentQn.value, LiveQuality.bluRay);
      expect(exo().state.playing, isTrue);
      await close(tester);
    });

    testWidgets('a fetch that fails after it ends on the failure screen, and '
        '重试 still has it', (tester) async {
      final page = await room(tester);
      hold();
      server.down = true;
      unawaited(pl.play());
      await settle(tester);
      unawaited(page.changeQn(LiveQuality.bluRay));
      await settle(tester);
      await answer(tester);
      expect(exo().failed.value, isNotNull);
      await tester.pump(const Duration(seconds: 30));
      expect(opens(), isEmpty);
      server.down = false;
      await pl.play();
      await settle(tester);
      expect(opens(), ['a.test/400 link 2 at 0']);
      await close(tester);
    });

    testWidgets('another route picked meanwhile opens from the fresh link, '
        'at the 画质 asked for', (tester) async {
      for (final down in [false, true]) {
        final page = await room(tester);
        hold();
        server.down = down;
        unawaited(pl.play());
        await settle(tester);
        unawaited(page.changeQn(LiveQuality.bluRay));
        // As the HUD's 切换路线 and the phone's sheet.
        unawaited(page.initLiveUrl(liveUrlIndex: 1));
        await settle(tester);
        expect(opens(), isEmpty);
        await answer(tester);
        if (down) {
          expect(exo().failed.value, isNotNull);
          await tester.pump(const Duration(seconds: 30));
          expect(opens(), isEmpty);
          server.down = false;
          await pl.play();
          await settle(tester);
        }
        // The one asked for before the pick, then one at the 画质 picked.
        expect(opens(), ['b.test/400 link ${down ? 2 : 3} at 0']);
        await close(tester);
      }
    });

    testWidgets('a tap on the loading sign waits too', (tester) async {
      await room(tester);
      hold();
      server.down = true;
      unawaited(pl.play());
      await settle(tester);
      await pl.refreshPlayer();
      await settle(tester);
      expect(opens(), isEmpty);
      await answer(tester);
      expect(exo().failed.value, isNotNull);
      await close(tester);
    });

    testWidgets('closed meanwhile: the video under it plays on alone', (
      tester,
    ) async {
      final under = await video(tester);
      cover(under);
      final page = await room(tester, over: true);
      hold();
      unawaited(pl.play());
      await settle(tester);
      leave(page, 'room');
      uncover(under);
      await settle(tester);
      // The room's `dispose` in `view.dart`, once it has slid away.
      PlPlayerController.setPlayCallBack(null);
      expect(opens(), ['/1-80-AVC link 1 at 60']);
      expect(exo().state.playing, isTrue);
      await answer(tester);
      expect(opens(), isEmpty);
      expect(pl.isLive, isFalse);
      await close(tester);
    });

    testWidgets('and 画质 without a fetch asks for its own link, as upstream', (
      tester,
    ) async {
      final page = await room(tester);
      await pl.play();
      await settle(tester);
      expect(opens(), ['a.test/10000 link 2 at 0']);
      await bridge.state(_ready);
      unawaited(page.changeQn(LiveQuality.bluRay));
      await settle(tester);
      expect(opens(), ['a.test/400 link 3 at 0']);
      await close(tester);
    });
  });
}
