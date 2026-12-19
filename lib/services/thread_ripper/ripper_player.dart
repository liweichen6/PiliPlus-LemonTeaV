// The thread ripper for one player (docs/tv/PLAN.md, M18.5, S14): a session
// per open of the player, behind the few calls the player's controller makes.
//
// On Android the session runs in the app's Kotlin (`TvRipperProxy.kt`,
// through `TvRipperBridge.kt`), off Flutter's thread: on `<physical-tv>` the
// Dart proxy's HTTPS took about four times the JVM's CPU per MB, on the UI
// thread, and capped near 20 Mbit/s (M18.2). Elsewhere, and in a build with
// `--dart-define=M18_DART_RIPPER=true` for M18.5's comparison runs, the Dart
// proxy here does, until the user's call after M18.5's device check. If a
// session fails to open, the direct links play.
import 'dart:async';
import 'dart:io' show Platform;

import 'package:PiliPlus/http/browser_ua.dart';
import 'package:PiliPlus/http/constants.dart';
import 'package:PiliPlus/services/thread_ripper/auto_concurrency.dart';
import 'package:PiliPlus/services/thread_ripper/range_proxy.dart';
import 'package:PiliPlus/services/thread_ripper/ripper_settings.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class RipperPlayer {
  /// [auto] off fixes the connections at 线程撕裂者：并发数, as the test page
  /// does; otherwise 自动并发数 decides.
  RipperPlayer({this.auto});

  final bool? auto;

  static const _channel = MethodChannel('com.example.piliplus/ripper');
  static const _dartOnAndroid = bool.fromEnvironment('M18_DART_RIPPER');
  static int _players = 0;

  /// Whether sessions open in Kotlin; tests set it.
  @visibleForTesting
  static bool? kotlinForTesting;
  static bool get _kotlin =>
      kotlinForTesting ?? (Platform.isAndroid && !_dartOnAndroid);

  /// Whether live HLS fMP4 acceleration runs in this build and settings.
  static bool get liveAccelActive =>
      _kotlin && Pref.threadRipperEnabled && RipperSettings.liveAccelEnabled;

  static bool _isLiveHls(String url) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.path.toLowerCase().endsWith('.m3u8');
  }

  final int _id = ++_players;
  final _clock = Stopwatch()..start();
  int _generation = 0;
  RipperRangeProxy? _dart;
  // The Dart proxy's automatic concurrency; Kotlin keeps its own per player.
  final _dartAuto = RipperAutoConcurrency();
  bool _kotlinSession = false;
  // Whether the active Kotlin session is a VOD range proxy that accepts
  // buffer/stall signals (live sessions ignore them).
  bool _kotlinAuto = false;
  // Kotlin holds this player's automatic mode until a close.
  bool _kotlinPlayer = false;
  int _bufferSentAt = -1000;

  // A seek or (re)open restarts playback. Its buffering is not a download
  // stall (upstream ignores waiting while video.seeking); cleared once
  // buffering ends.
  bool _restarting = false;

  /// The addresses that play this open's tracks: [video] and [audio] (each
  /// the player's chosen address) through a new session, from their
  /// [videoCandidates] and [audioCandidates] (or through Kotlin live
  /// acceleration when [live] is true and [video] is HTTPS HLS), or as they
  /// are when [enabled] is false or the session fails. Null when a newer open
  /// or [close] came first, so the caller drops this open.
  Future<({String video, String? audio})?> open({
    required bool enabled,
    required String video,
    String? audio,
    List<String>? videoCandidates,
    List<String>? audioCandidates,
    bool live = false,
    bool? liveAccel,
  }) async {
    final generation = ++_generation;
    final direct = (video: video, audio: audio);
    if (live) {
      final accelerate =
          enabled &&
          _kotlin &&
          (liveAccel ?? RipperSettings.liveAccelEnabled) &&
          _isLiveHls(video);
      _end(replaced: accelerate);
      if (!accelerate) return direct;
      try {
        _kotlinSession = _kotlinPlayer = true;
        _kotlinAuto = false;
        final result = await _channel.invokeMapMethod<String, Object?>(
          'openLive',
          {
            'id': _id,
            'url': video,
            'customHosts': Pref.threadRipperCustomHosts,
            'userAgent': BrowserUa.pc,
            'referer': HttpString.baseUrl,
          },
        );
        if (generation != _generation) return null;
        final loopback = result?['video'] as String?;
        if (loopback == null || loopback.isEmpty) {
          _end();
          return direct;
        }
        return (video: loopback, audio: audio);
      } catch (_) {
        if (generation != _generation) return null;
        _end();
        return direct;
      }
    }
    final ripping =
        enabled && videoCandidates != null && videoCandidates.isNotEmpty;
    // Kotlin's next session takes the old one over, and ends it once the
    // player asks the new one: at a switch of quality the player reads the
    // old media until its open swaps it, and a session closed first refused
    // those reads (M18's code review, 2026-12-16).
    _end(replaced: ripping && _kotlin);
    if (!ripping) return direct;
    final audioTrack = audio != null && audio.isNotEmpty
        ? audioCandidates?.where((url) => url.isNotEmpty).toList()
        : null;
    final hasAudio = audioTrack != null && audioTrack.isNotEmpty;
    try {
      if (_kotlin) {
        _kotlinSession = _kotlinPlayer = true;
        _kotlinAuto = true;
        final result = await _channel.invokeMapMethod<String, Object?>(
          'open',
          {
            'id': _id,
            'video': videoCandidates,
            'audio': hasAudio ? audioTrack : null,
            'concurrency': Pref.threadRipperConcurrency,
            'auto': auto ?? Pref.threadRipperAutoConcurrency,
            'overseas': Pref.threadRipperOverseas,
            'customHosts': Pref.threadRipperCustomHosts,
            'userAgent': BrowserUa.pc,
          },
        );
        if (generation != _generation) return null;
        return (
          video: result!['video']! as String,
          audio: hasAudio ? result['audio'] as String? ?? audio : audio,
        );
      }
      final proxy = RipperRangeProxy(
        concurrency: Pref.threadRipperConcurrency,
        overseas: Pref.threadRipperOverseas,
        customHosts: Pref.threadRipperCustomHosts,
        autoConcurrency: auto ?? Pref.threadRipperAutoConcurrency
            ? _dartAuto
            : null,
        userAgent: BrowserUa.pc,
      );
      _dart = proxy;
      await proxy.start();
      if (generation != _generation) {
        proxy.close();
        return null;
      }
      return (
        video: proxy.register(videoCandidates),
        audio: hasAudio ? proxy.register(audioTrack, isAudio: true) : audio,
      );
    } catch (_) {
      if (generation != _generation) return null;
      _end();
      return direct;
    }
  }

  /// Ends the session for good: the player is disposed. Kotlin also drops
  /// what automatic mode learned for it.
  void close() {
    _generation++;
    _end(dispose: true);
  }

  // Ends the session, as a new open does too. [replaced]: Kotlin's next
  // session ends it.
  void _end({bool dispose = false, bool replaced = false}) {
    _dart?.close();
    _dart = null;
    if (!replaced && (_kotlinSession || dispose && _kotlinPlayer)) {
      _send('close', {if (dispose) 'dispose': true});
    }
    _kotlinSession = false;
    _kotlinAuto = false;
    if (dispose) _kotlinPlayer = false;
  }

  /// The player (re)opens or seeks: its next buffering isn't a stall.
  void restart() => _restarting = true;

  /// The player's position moved, with [ahead] seconds buffered.
  /// [cacheFull]: mpv's cache holds all it may, a limit below 15 s.
  void position(double ahead, bool playing, {bool Function()? cacheFull}) {
    playing = playing && !_restarting;
    if (_dart case final proxy?) {
      proxy.autoConcurrency?.buffer(ahead, playing, cacheFull: cacheFull);
      return;
    }
    if (!_kotlinSession || !_kotlinAuto) return;
    // Ten a second at most over the bridge: automatic mode reads 1 s
    // windows.
    final now = _clock.elapsedMilliseconds;
    if (now - _bufferSentAt < 100) return;
    _bufferSentAt = now;
    _send('buffer', {
      'ahead': ahead,
      'playing': playing,
      // Read only where automatic mode may ask: below 15 s ahead.
      if (cacheFull != null && ahead < 15) 'cacheFull': cacheFull(),
    });
  }

  /// The player's buffering changed. [stall]: it started while playing,
  /// past the start, and not after a seek or an open.
  void buffering(bool buffering, {required bool stall}) {
    if (buffering && stall && !_restarting) {
      if (_dart case final proxy?) {
        proxy.autoConcurrency?.stall();
      } else if (_kotlinSession && _kotlinAuto) {
        _send('stall');
      }
    }
    if (!buffering) _restarting = false;
  }

  void _send(String method, [Map<String, Object?> args = const {}]) {
    _channel.invokeMethod<void>(method, {'id': _id, ...args}).ignore();
  }
}
