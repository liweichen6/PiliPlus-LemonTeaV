// Shared fake bridge, constants and setup for `tv_exo_*_test.dart`
// (docs/tv/PLAN.md, M27.15).
import 'dart:io';

import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:media_kit/media_kit.dart';


const MethodChannel exoChannel = TvExoPlayer.channel;

// Media3's playback states, as the bridge sends them.
const int exoIdle = 1;
const int exoBuffering = 2;
const int exoReady = 3;
const int exoEnded = 4;

/// The Kotlin side: answers every call, records what it was sent, and sends
/// events back as the bridge does, tagged with the latest open's `gen`.
class ExoBridge {
  ExoBridge({this.failOpen = false}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(exoChannel, (call) async {
          calls.add(call);
          if (call.method == 'open') gen = (call.arguments as Map)['gen'];
          await hold?.call(call);
          if (call.method == 'open' && failOpen) {
            throw PlatformException(code: 'exo', message: 'no surface');
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(exoChannel, null),
    );
  }

  bool failOpen;
  final List<MethodCall> calls = [];

  /// The latest open's, also once [calls] is cleared.
  Object? gen;

  /// Awaited before each call is answered: a slow round trip.
  Future<void> Function(MethodCall call)? hold;

  List<String> get methods => [for (final c in calls) c.method];

  List<Map> get opens => [
    for (final c in calls)
      if (c.method == 'open') c.arguments as Map,
  ];

  Map get lastOpen => opens.last;

  Map? argsOf(String method) =>
      calls.lastWhere((c) => c.method == method).arguments as Map?;

  /// An event from Kotlin for the latest open, or for [gen].
  Future<void> send(String method, Map<String, Object?> args, {int? gen}) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            exoChannel.name,
            exoChannel.codec.encodeMethodCall(
              MethodCall(method, {...args, 'gen': gen ?? this.gen}),
            ),
            (_) {},
          );

  Future<void> state(int state, {bool play = true, bool loading = false}) =>
      send('state', {
        'state': state,
        'playWhenReady': play,
        'loading': loading,
      });

  /// At [seconds] of a video of ten minutes.
  Future<void> position(int seconds) => send('position', {
    'pos': seconds * 1000,
    'buf': (seconds + 10) * 1000,
    'dur': 600000,
  });

  /// The media's tracks: one sound and [video] pictures, [selected] unless
  /// 听视频 has them off.
  Future<void> tracks({int video = 1, bool selected = true}) => send('tracks', {
    'videoTracks': video,
    'videoSelected': video > 0 && selected,
    'audioTracks': 1,
    'audioSelected': 1,
  });

  Future<void> error(
    String kind, {
    bool recoverable = false,
    int? status,
    String? code,
    Map<String, Object?> extra = const {},
  }) => send('error', {
    'kind': kind,
    'recoverable': recoverable,
    'status': ?status,
    'code': ?code,
    ...extra,
  });
}

const String exoVideoUrl = 'https://upos-sz-mirrorcos.bilivideo.com/v.m4s?e=1';
const String exoAudioUrl = 'https://upos-sz-mirrorcos.bilivideo.com/a.m4s?e=1';

/// The `edl://` string upstream's `setDataSource` builds for a DASH video.
String exoEdl(String video, String audio) =>
    'edl://!no_chapters;%${video.length}%$video;'
    '!new_stream;!no_chapters;%${audio.length}%$audio';

/// The player's error stream, collected.
List<String> exoErrors(TvExoPlayer player) {
  final List<String> errors = [];
  final sub = player.stream.error.listen(errors.add);
  addTearDown(sub.cancel);
  return errors;
}

/// Upstream's error handler (`PlPlayerController`): a video's
/// "Failed to open https://…" or loopback text is retried; "Cannot open" is
/// ignored.
bool exoUpstreamRetries(String event) =>
    event.startsWith('Failed to open https://') ||
    event.startsWith('Failed to open http://127.0.0.1:');

bool exoUpstreamIgnores(String event) => event.startsWith('Cannot open');


/// Any player that isn't ExoPlayer.
class NotExo extends Fake implements Player {}

late Directory exoTempDir;

void setUpExoTestEnvironment(String tempPrefix) {
  setUpAll(() async {
    exoTempDir = await Directory.systemTemp.createTemp(tempPrefix);
    Hive.init(exoTempDir.path);
    try {
      GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    } catch (_) {}
  });

  tearDownAll(() async {
    await Hive.close();
    await exoTempDir.delete(recursive: true);
  });

  setUp(() async {
    TvExoPlayer.maxPixels = 0;
    TvExoPlayer.tryAnywayNext = false;
    await GStorage.setting.putAll({
      SettingBoxKey.bufferSize: 100.0,
      SettingBoxKey.bufferSec: 180.0,
      SettingBoxKey.liveBufferSize: 64.0,
      SettingBoxKey.liveBufferSec: 0.0,
      SettingBoxKey.audioNormalization: '0',
      SettingBoxKey.fallbackNormalization: '0',
    });
  });

  tearDown(() => TvPlatform.setTvModeForTesting(false));

}
