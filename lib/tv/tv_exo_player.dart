// The TV's player on Dart's side (docs/tv/PLAN.md, M17.8): Media3 ExoPlayer
// behind media_kit's player interface, so `PlPlayerController` drives it as
// it drives mpv. The Kotlin side is `TvExoPlayer.kt` (M17.7), on the channel
// `com.example.piliplus/tv_exo`; the view is `tv_exo_view.dart`.
//
// Upstream's files only reach this through `M17.9`'s hooks:
// `TvExoPlayer.create()` in place of `Player.create`, `videoControllerOf` in
// place of `VideoController.create`, and `TvExoView.of` before
// `SimpleVideo`. A failure never falls back to mpv (M17.6, decision 4): it
// ends on this player's failure screen, and Select retries on ExoPlayer.
import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show Pointer, nullptr;
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:PiliPlus/models/common/audio_normalization.dart';
import 'package:PiliPlus/models/video/play/url.dart' show Volume;
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_hosts.dart';
import 'package:PiliPlus/tv/tv_exo_notes.dart';
import 'package:PiliPlus/tv/tv_exo_recovery.dart';
import 'package:PiliPlus/tv/tv_exo_settings.dart';
import 'package:PiliPlus/tv/tv_exo_shot.dart';
import 'package:PiliPlus/tv/tv_exo_subtitles.dart';
import 'package:PiliPlus/tv/tv_exo_support.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:media_kit/generated/libmpv/bindings.dart' as generated;
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:synchronized/synchronized.dart';

class TvExoPlayer extends PlatformPlayer implements NativePlayer {
  TvExoPlayer._(this._isLive, this._content)
    : super(configuration: const PlayerConfiguration()) {
    completer.complete();
  }

  static const MethodChannel channel = MethodChannel(
    'com.example.piliplus/tv_exo',
  );

  /// The player the bridge serves. The bridge holds one Media3 player, so a
  /// player that's no longer the owner leaves the bridge alone on dispose.
  static TvExoPlayer? _owner;

  /// Generations of opens, across players, so a late event from an earlier
  /// open (or an earlier player) never lands on a later one.
  static int _gens = 0;

  /// Pixels a stream may have, sent with each open; 0 for no limit. The
  /// bridge refuses a larger stream during track selection. Device runs set
  /// 1920 × 1080 until the user's go-ahead for more.
  static int maxPixels = 0;

  /// 仍要尝试 (M17.10): the next open tries a stream past what its decoder
  /// declares, once, with no automatic retry; a failure ends on the failure
  /// screen. Cleared by that open, the page's [open] only: a retry this
  /// player runs itself leaves it for the page (`V16`, M19.14).
  static bool tryAnywayNext = false;

  /// Whether [player] is this player, for the HUD's capabilities (M17.10)
  /// and the hooks that hide mpv's entries.
  static bool isExo(Player? player) => player is TvExoPlayer;

  /// mpv's entries (flip, 超分辨率, volume above 100 %) show only off this
  /// player; the hooks in upstream's 完整设置 ask this.
  static bool notExo(Player? player) => player is! TvExoPlayer;

  /// Upstream's danmaku feeder (`lib/pages/danmaku/view.dart`) adds the
  /// danmaku of the 100 ms bucket a position falls in, and only that bucket,
  /// since mpv's position came every frame. This player's positions come on
  /// the bridge's ticks, which step over buckets, more at 2× and 3× (`F2`,
  /// M19.10). Its hook asks this first: the starts of the buckets after
  /// [lastBucket] and before [position]'s, oldest first, to feed before
  /// [position]. None off this player, before a first bucket, or for a jump
  /// back or of more than [danmakuFillLimit] (a seek, which skips them on mpv
  /// too).
  static List<Duration> danmakuSkipped(
    Player? player,
    int lastBucket,
    Duration position,
  ) {
    if (player is! TvExoPlayer || lastBucket < 0) return const [];
    final ms = position.inMilliseconds;
    final bucket = ms - ms % 100;
    if (bucket - lastBucket > danmakuFillLimit.inMilliseconds) return const [];
    return [
      for (var b = lastBucket + 100; b < bucket; b += 100)
        Duration(milliseconds: b),
    ];
  }

  /// The longest step [danmakuSkipped] fills: a 3× tick on a busy main
  /// thread, with room to spare.
  @visibleForTesting
  static const Duration danmakuFillLimit = Duration(seconds: 1);

  /// Logs this player's decisions with `[TvExoPlayer]`: opens, retries,
  /// failures, normalization and subtitles. On in debug builds; device runs
  /// turn it on. Stream URLs are cut at their query string.
  static bool log = kDebugMode;

  static void _log(String text) {
    if (log) debugPrint('[TvExoPlayer] $text');
  }

  /// Where the player on the bridge is, for a dev build's notes
  /// (`M20.10`), or `null` with none, as under mpv.
  static String? get whereNow => _owner?._where;

  String get _where =>
      'at=${state.position.inMilliseconds} playing=${state.playing} '
      'buffering=${state.buffering}';

  /// Whether the TV's `media.player` service stopped answering decoder
  /// queries (M19.6, `R41`). Only a restart of the TV clears that hang, and
  /// while it lasts no video plays in any app. A later query that answers
  /// sets it back.
  static final ValueNotifier<bool> mediaServiceHung = ValueNotifier(false);

  /// What a hung media service shows: on the failure screen, in a toast and
  /// on 解码能力.
  static String get mediaServiceHungText =>
      '${TvPlatform.deviceWord}的媒体服务没有响应，'
      '重启${TvPlatform.deviceWord}后才能播放视频';

  /// The bridge's error code when its decoder query thread is still waiting.
  @visibleForTesting
  static const String mediaServiceHungCode = 'mediaServiceHung';

  /// How long a decoder query may take. A healthy TV answers in well under
  /// a second, its first codec list included; a hung service never does.
  @visibleForTesting
  static Duration codecQueryTimeout = const Duration(seconds: 8);

  /// A decoder query to the bridge (`supports`, `audioSupport`,
  /// `capabilities`, `decoders`), which runs off the main thread there
  /// (M19.6). One that times out, or that the bridge refuses because an
  /// earlier one still waits, marks [mediaServiceHung] and throws a
  /// [PlatformException] with [mediaServiceHungCode], which the callers
  /// already handle as a query that failed. [on] is another bridge with the
  /// same guard (`TvClip`, M20.16).
  static Future<T?> codecQuery<T>(
    String method, [
    Object? arguments,
    MethodChannel on = channel,
  ]) async {
    try {
      final answer = await on
          .invokeMethod<T>(method, arguments)
          .timeout(codecQueryTimeout);
      mediaServiceHung.value = false;
      return answer;
    } on TimeoutException {
      _onMediaServiceHung(method);
      throw PlatformException(
        code: mediaServiceHungCode,
        message: 'no answer in ${codecQueryTimeout.inSeconds} s',
      );
    } on PlatformException catch (e) {
      if (e.code == mediaServiceHungCode) _onMediaServiceHung(method);
      rethrow;
    }
  }

  static void _onMediaServiceHung(String method) {
    _log('$method: the media service is not answering');
    if (mediaServiceHung.value) return;
    mediaServiceHung.value = true;
    hungToast(mediaServiceHungText);
  }

  /// Shows [mediaServiceHungText] once, when the hang is first seen.
  @visibleForTesting
  static void Function(String text) hungToast = SmartDialog.showToast;

  /// What the HUD of the page on top offers: 降低画质 for the failure screen
  /// and a fresh play link. Pages stack (a live room over a video page), so
  /// the newest HUD's hooks apply, and the one below takes over when it goes.
  static final List<TvExoHudHooks> _hooks = [];

  /// The HUD's hooks on the TV; on a phone or tablet, where no HUD mounts,
  /// the page's own (M20.4, `S21`).
  static TvExoHudHooks? get hooks =>
      _hooks.lastOrNull ?? (TvExoChoice.offered ? pageHooks : null);

  /// What a phone's page offers: `TvExoRecovery.page`, which finds the page
  /// that plays now each time it's asked.
  @visibleForTesting
  static TvExoHudHooks pageHooks = TvExoRecovery.page().hooks;

  static void addHooks(TvExoHudHooks h) => _hooks.add(h);

  static void removeHooks(TvExoHudHooks h) => _hooks.remove(h);

  /// While [player] fetches a fresh link, whether the reopen plays, which
  /// upstream's `playerInit` would decide as "it has played" (`F4`, M19.9).
  /// `null` otherwise, and off this player, so upstream's choice stands.
  /// [TvExoRecovery.refetchAutoplay] asks it for upstream's page.
  static bool? refetchAutoplay(Player? player) =>
      player is TvExoPlayer ? player._refetchPlay : null;

  /// Whether a play-link query for [queriedCid] came back after the page
  /// moved on to [cid] (`F8`, M19.9): 下集 while a fresh link was fetched
  /// holds the page's query, so the next episode's own query never ran. The
  /// page then queries [cid]'s link instead, which plays as upstream's
  /// episode change does, so a refetch under way gives up its play intent
  /// and its spent fetch. Always false off this player.
  /// [TvExoRecovery.isStaleAnswer] asks it for upstream's page.
  static bool isStaleQuery(Player? player, int queriedCid, int cid) {
    if (player is! TvExoPlayer || queriedCid == cid) return false;
    _log('query for cid $queriedCid is stale: query cid $cid');
    if (player._refetching) {
      player
        .._refetchPlay = null
        .._refetches = 0;
    }
    return true;
  }

  /// The hook in upstream's error path for a failed play-link request
  /// (`V21`, M19.9): whether [player] is fetching a fresh link, so the page
  /// keeps its player and fullscreen and this player's failure screen shows
  /// (M17.6, decision 4). Always false off this player.
  static bool isRefetching(Player? player) =>
      player is TvExoPlayer && player._refetching;

  /// Whether [player] waits for a fresh link with nothing open (`M27.9`): an
  /// open now would be of the dead one. Always false off this player.
  static bool isFetching(Player? player) =>
      player is TvExoPlayer && player._fetching;

  static String _short(String? url) {
    if (url == null) return 'null';
    final q = url.indexOf('?');
    return q == -1 ? url : '${url.substring(0, q)}?…';
  }

  /// Automatic retries of a network failure before the failure screen; a
  /// stream that reaches READY earns a fresh budget.
  @visibleForTesting
  static const int videoAttempts = 3;
  @visibleForTesting
  static const int liveAttempts = 5;

  /// After upstream's own retry (3 s), so that one goes first when it runs.
  @visibleForTesting
  static Duration retryDelay(int attempt, {required bool live}) => live
      ? const Duration(seconds: 4)
      : Duration(seconds: const [4, 6, 10][(attempt - 1).clamp(0, 2)]);

  /// The text upstream's error handler matches for a retry of a network
  /// failure (`Failed to open https://…` or `http://127.0.0.1:…`).
  @visibleForTesting
  static String retryErrorText(String url) => 'Failed to open $url';

  /// Text upstream's error handler ignores silently ("Cannot open"), for a
  /// failure this player shows on its own screen.
  @visibleForTesting
  static String failureErrorText(String text) =>
      'Cannot open (ExoPlayer): $text';

  /// Makes the player. It never throws and never hands back mpv: if the
  /// bridge can't make its Media3 player, each open tries again and ends on
  /// the failure screen until it can (fail closed, M17.9).
  static Future<TvExoPlayer> create({
    bool Function()? isLive,
    Object? Function()? content,
  }) async {
    final player = TvExoPlayer._(
      isLive ?? () => PlPlayerController.instance?.isLive ?? false,
      content ?? () => PlPlayerController.instance?.cid,
    );
    _owner = player;
    channel.setMethodCallHandler(player._onEvent);
    await player._createBridge();
    return player;
  }

  /// Whether the bridge holds a Media3 player for this one.
  bool _bridgeReady = false;

  /// Whether the decoder may keep running while the layer has no surface,
  /// on Media3's detached surface (API 35 and up), so the picture is back at
  /// once after Home or on entering split screen (`M20.5`, the review's
  /// `S7`). Phones and tablets only: on the TV a lost surface releases the
  /// decoder (`M17.6`, decision 3; `V27`).
  static bool get keepDecoder => TvExoChoice.offered;

  Future<bool> _createBridge() async {
    try {
      await channel.invokeMethod<void>('create', <String, Object?>{
        'keepDecoder': keepDecoder,
      });
      _bridgeReady = true;
    } on PlatformException catch (e) {
      _log('create failed: ${e.message}');
      _bridgeError = e.message;
    }
    return _bridgeReady;
  }

  String? _bridgeError;

  /// `M17.9`'s hook in place of `VideoController.create`.
  static VideoController? videoControllerOf(Player player) =>
      player is TvExoPlayer ? player.videoController : null;

  final bool Function() _isLive;

  /// What the page plays, read at each open: the video's `cid`. An open of
  /// other content (another video, or a live room after a video) covers the
  /// layer until its first frame ([covered]); a quality change or a fresh
  /// link for the same video doesn't.
  final Object? Function() _content;

  late final TvExoVideoController videoController = TvExoVideoController(
    this,
  );

  /// Why playback stopped for good, or `null`. The view shows it.
  final ValueNotifier<String?> failed = ValueNotifier<String?>(null);

  /// The decoded video's size as shown, its width times the pixel aspect
  /// ratio, for the view's fitted rect.
  final ValueNotifier<Size?> videoSize = ValueNotifier<Size?>(null);

  /// The pixel aspect ratio of the decoded video, 1 for square pixels.
  double _pixelRatio = 1;

  /// Whether the view covers the layer with its own black (`M20.5`, the
  /// review's `S7`): from an open of other content, and from 听视频's end,
  /// until the decoder's first frame. Till then the layer still shows the
  /// last frame it had, of the earlier video or live room, or of a minute
  /// before (`M20.2`: 3.0–7.4 s after Back to an earlier page, squeezed if
  /// its shape differs). The layer and its decoder stay; only Flutter's
  /// hole is painted over.
  final ValueNotifier<bool> covered = ValueNotifier<bool>(true);

  /// Status text shown over the paused video hole while refreshing an expired
  /// link or waiting for the first frame after recovery, or `null`.
  final ValueNotifier<String?> recovering = ValueNotifier<String?>(null);

  /// 听视频's switch: the video track is off until the page's next open.
  bool _videoOff = false;

  /// Whether what's open has no picture to wait for: 听视频 turned it off, or
  /// the page opened the sound alone (`M27.9`).
  bool get _soundOnly =>
      _videoOff ||
      state.tracks.audio.length > 2 && state.tracks.video.length <= 2;

  /// What the last open played, by [_content]; `_unknown` before one.
  Object? _openedContent = _unknown;
  static const Object _unknown = Object();

  /// [videoSize], [failed], [covered] and [recovering], merged once for the
  /// view. A merge made in each build subscribed again on every rebuild, which
  /// asserted once [dispose] had run under a view still mounted (`M19.16`,
  /// lead 9).
  late final Listenable viewState = Listenable.merge([
    videoSize,
    failed,
    covered,
    recovering,
  ]);

  /// What Media3 reports about the playing streams, for 播放信息 and the
  /// quality label (`M17.10`).
  final TvExoFacts facts = TvExoFacts();

  int _gen = 0;
  bool _live = false;
  int _exoState = _idle;
  bool _playWhenReady = false;
  bool _loading = false;
  String _url = '';
  Map<String, String> _headers = const <String, String>{};

  int _attempts = 0;
  Timer? _retryTimer;

  /// Fresh play links fetched since the stream last played, and whether one
  /// is being fetched. A video's signed link expires (after a long pause,
  /// say), and through the thread ripper that reads as a 502 from its
  /// loopback proxy, so retrying the same link can't help (M17.11 review).
  int _refetches = 0;
  bool _refetching = false;
  bool _awaitingRecoveryFrame = false;

  /// Fresh links a stream may fetch before it plays again when each was
  /// refused by a host not seen refusing before (M19.4). On 备用URL the next
  /// link puts such a host's URLs last ([TvExoHosts]), so it's worth
  /// another; a host already known gets the usual one.
  @visibleForTesting
  static const int refusedRefetches = 3;

  /// While a refetch's query runs, whether its reopen plays: the play intent
  /// when the link failed, then each play or pause since. Upstream's
  /// re-query would play it regardless, over a pause or the launcher (`F4`,
  /// M19.9). `null` once the query is no longer the refetch's
  /// ([isStaleQuery]).
  bool? _refetchPlay;

  /// Where a seek during a refetch's query left the video, for its reopen
  /// (`M27.9`): the page reads the position before the player's own open,
  /// so it can miss one. [open] drops it when the page moved to another
  /// episode.
  Duration? _refetchSeek;

  /// [_gen] while a refetch has nothing open: from the stop of the failing
  /// open to the reopen, after which the page's query may still run.
  int _refetchGen = 0;
  bool get _fetching => _refetching && _gen == _refetchGen;

  /// Where an open that isn't sent yet starts, which a seek during its round
  /// trips moves, as a play or pause counts there (`M27.9`).
  Duration? _startAt;

  /// The error that last stopped playback, for Select on the failure screen.
  Map? _lastError;

  /// This open is a 仍要尝试: no automatic retry.
  bool _tryingAnyway = false;
  bool get tryingAnyway => _tryingAnyway;

  TvExoCues _cues = TvExoCues.empty;
  int _subtitleGen = 0;

  bool get isLive => _live;

  // Media3's playback states.
  static const int _idle = 1;
  static const int _buffering = 2;
  static const int _ready = 3;
  static const int _ended = 4;

  // ---- Events from Kotlin ----

  Future<void> _onEvent(MethodCall call) async {
    final args = call.arguments;
    if (disposed || args is! Map || args['gen'] != _gen) return;
    switch (call.method) {
      case 'state':
        _onState(args);
      case 'position':
        _onPosition(args);
      case 'videoSize':
        final int w = args['w'], h = args['h'];
        if (w <= 0 || h <= 0) return;
        // Pixels that aren't square (`M19.1`); none seen on Bilibili so far.
        final par = switch (args['par']) {
          final num p when p > 0 => p.toDouble(),
          _ => 1.0,
        };
        _pixelRatio = par;
        state
          ..width = w
          ..height = h
          ..videoParams = _videoParams(w, h);
        videoParamsController.add(state.videoParams);
        sizeController.add((w, h));
        videoSize.value = Size(w * par, h.toDouble());
        videoController.rect.value = Rect.fromLTWH(0, 0, w * par, h.toDouble());
      case 'videoFormat':
        facts.setVideo(args);
        state
          ..videoParams = _videoParams(state.width, state.height)
          ..track = state.track.copyWith(
            video: VideoTrack(
              'exo',
              null,
              null,
              codec: args['codecs'] ?? args['mime'],
              decoder: args['decoder'],
              w: args['width'],
              h: args['height'],
              fps: _positive(args['frameRate']),
              selected: true,
            ),
          );
        videoParamsController.add(state.videoParams);
        trackController.add(state.track);
      case 'audioFormat':
        facts.setAudio(args);
        state
          ..audioParams = AudioParams(
            format: args['mime'],
            sampleRate: args['sampleRate'],
            channelCount: args['channels'],
          )
          ..track = state.track.copyWith(
            audio: AudioTrack(
              'exo',
              null,
              null,
              codec: args['codecs'] ?? args['mime'],
              decoder: args['decoder'],
              samplerate: args['sampleRate'],
              channelscount: args['channels'],
              selected: true,
            ),
          );
        audioParamsController.add(state.audioParams);
        trackController.add(state.track);
      case 'firstFrame':
        facts.setFirstFrame(args['ms']);
        videoController.markFirstFrame();
        covered.value = false;
        _awaitingRecoveryFrame = false;
        _updateRecovering();
      case 'surfaceBound':
        if (args['afterLoss'] == true &&
            failed.value == null &&
            _exoState != _idle &&
            _exoState != _ended &&
            _linkExpiring &&
            _canRefetch) {
          _log('surfaceBound: the link is past its deadline');
          _lastError = _expired;
          unawaited(_refetch(_expired));
        }
      case 'dropped':
        facts.setDropped(args['count']);
      case 'frameRate':
        facts.setMeasuredFps(_positive(args['fps']));
      case 'tracks':
        _onTracks(args);
      case 'rateRefused':
        _onRateRefused(args);
      case 'error':
        _onError(args);
    }
  }

  /// Upstream's 听视频 switch reloads the video unless the player lists a
  /// real video track beside `auto` and `no`, as mpv's does (`V26`, M19.8),
  /// so the bridge's tracks are listed. Only their number: nothing on this
  /// path reads more.
  void _onTracks(Map args) {
    final int videos = args['videoTracks'] ?? 0;
    final int audios = args['audioTracks'] ?? 0;
    if (audios > 0 && args['audioSelected'] == 0) {
      SmartDialog.showToast('此音轨无法在当前音频输出上播放');
    }
    state.tracks = Tracks(
      video: [
        VideoTrack.auto(),
        VideoTrack.no(),
        for (var i = 1; i <= videos; i++) VideoTrack('$i', null, null),
      ],
      audio: [
        AudioTrack.auto(),
        AudioTrack.no(),
        for (var i = 1; i <= audios; i++) AudioTrack('$i', null, null),
      ],
    );
    tracksController.add(state.tracks);
    // The sound alone has no picture to wait for ([_soundOnly]).
    _updateRecovering();
  }

  void _onState(Map args) {
    // Ended at the tail of a Hi-Res video (see [seek]): Media3 is paused
    // short of the end, and the video stays ended until a seek or an open.
    _exoState = _tailEnded ? _ended : args['state'];
    _playWhenReady = args['playWhenReady'];
    _loading = args['loading'] ?? false;
    if (_exoState == _ready) {
      // Playing again: the next failure gets the whole budget.
      _attempts = 0;
      _refetches = 0;
    } else if (_exoState == _ended && _live && failed.value == null) {
      // A live stream that ends reconnects, as on mpv. The bridge reports an
      // end twice (the state, then isPlaying), and a reconnect that already
      // waits covers both, so each end spends one try (`V5`, M19.13).
      if (_retryTimer == null) {
        _retryOrFail(
          const <String, Object?>{'kind': 'ended', 'recoverable': true},
          delay: const Duration(seconds: 1),
        );
      }
      return;
    } else if (_exoState == _ended && !_live && _playWhenReady) {
      // mpv pauses at the end of a video, so a seek after it stays paused.
      // Media3 keeps playWhenReady there and would play on from a seek
      // (`F12`, M19.8).
      _playWhenReady = false;
      unawaited(_invoke('pause'));
    }
    _emitState();
  }

  void _onPosition(Map args) {
    final position = Duration(milliseconds: args['pos']);
    final buffer = Duration(milliseconds: args['buf']);
    // A live room has no length; HLS's window would only confuse the bar.
    final duration = _live
        ? Duration.zero
        : Duration(milliseconds: args['dur']);
    if (duration != state.duration && (duration > Duration.zero || _live)) {
      state.duration = duration;
      durationController.add(duration);
    }
    if (buffer != state.buffer) {
      state.buffer = buffer;
      bufferController.add(buffer);
    }
    if (position != state.position && !_tailEnded) {
      state.position = position;
      positionController.add(position);
    }
    _emitSubtitle(position);
  }

  /// mpv's meanings: `playing` is "play was asked for", with `buffering`
  /// beside it; ended and failed are not playing. While a retry waits, the
  /// player reads as buffering, so upstream's spinner shows and its own retry
  /// can run. Once failed, neither, so no spinner draws over the screen.
  void _emitState() {
    final retrying = _retryTimer != null || _refetching;
    final ok = failed.value == null;
    final active = _exoState == _buffering || _exoState == _ready;
    final playing = ok && _playWhenReady && (active || retrying);
    final buffering = ok && (_exoState == _buffering || retrying);
    final completed = ok && !_live && _exoState == _ended;
    if (state.playing != playing ||
        state.buffering != buffering ||
        state.completed != completed) {
      _log('playing=$playing buffering=$buffering completed=$completed');
    }
    if (state.buffering != buffering) {
      state.buffering = buffering;
      bufferingController.add(buffering);
    }
    if (state.playing != playing) {
      state.playing = playing;
      playingController.add(playing);
    }
    if (state.completed != completed) {
      state.completed = completed;
      completedController.add(completed);
    }
    _updateRecovering();
  }

  void _updateRecovering() {
    final String? text;
    if (failed.value != null || state.playing) {
      text = null;
    } else if (_refetching) {
      text = '正在刷新链接…';
    } else if (_retryTimer != null || _awaitingRecoveryFrame && !_soundOnly) {
      text = '正在恢复画面…';
    } else {
      text = null;
    }
    if (recovering.value != text) recovering.value = text;
  }

  void _onError(Map args) {
    _log(
      'error ${args['kind']} ${args['code'] ?? ''} status=${args['status']}',
    );
    // A refetch under way drops the failing open's events by their gen, so
    // an error here is from the open the refetch made, which retries and
    // fails as any open does (`V23`, M19.9).
    if (failed.value != null) return;
    _lastError = args;
    if (args['recoverable'] == true) {
      final expiring = _linkExpiring;
      // A fresh link's 403 is the host refusing this network, not an
      // expired link: the next link puts that host last (M19.4).
      final newlyRefused =
          args['status'] == 403 &&
          !expiring &&
          TvExoHosts.refuse(args['host'] as String?);
      // A direct 403 is a link the CDN refuses, and any error past the
      // link's deadline is the dead link too (through the ripper, a
      // timeout): the same link won't do (M19.4). A host that hadn't
      // refused before is worth another fresh link.
      if ((args['status'] == 403 || expiring) &&
          (_canRefetch ||
              newlyRefused && _canRefetchWithin(refusedRefetches))) {
        unawaited(_refetch(args));
        return;
      }
      // Out of a live room's window: rejoin at the live edge at once, since
      // waiting only falls further behind (M17.12).
      _retryOrFail(
        args,
        delay: _live && args['kind'] == 'behindLiveWindow'
            ? Duration.zero
            : null,
      );
    } else {
      _fail(failureText(args, live: _live));
    }
  }

  /// How long before its `deadline` a play link counts as expired (M19.4):
  /// Media3 buffers up to 缓冲时长 ahead (180 s by default), and loads past
  /// the deadline fail.
  @visibleForTesting
  static const Duration linkMargin = Duration(minutes: 5);

  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// A Bilibili play link's `deadline` (seconds since the epoch), or `null`.
  static DateTime? deadlineOf(String? url) {
    final String? value = url == null
        ? null
        : Uri.tryParse(url)?.queryParameters['deadline'];
    final int? seconds = value == null ? null : int.tryParse(value);
    return seconds == null || seconds <= 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  }

  /// Whether the page's video link is past, or near, its deadline (M19.4).
  /// Through the thread ripper the dead link reads as timeouts, never the
  /// CDN's 403, so this is how the player tells.
  bool get _linkExpiring {
    if (_live) return false;
    final DateTime? deadline = hooks?.linkDeadline?.call();
    return deadline != null && !clock().isBefore(deadline.subtract(linkMargin));
  }

  /// What the failure screen and Select read when a fresh link for an
  /// expired one fails.
  static const Map<String, Object> _expired = {
    'kind': 'expired',
    'code': '链接已过期',
    'recoverable': true,
  };

  /// Whether a fresh play link may be fetched now: a video (a live room
  /// reconnects), not a 仍要尝试, none under way, once until the stream plays
  /// again, and only where the page on top can fetch one.
  bool get _canRefetch => _canRefetchWithin(1);

  bool _canRefetchWithin(int fetches) =>
      !_live &&
      !_tryingAnyway &&
      !_refetching &&
      _refetches < fetches &&
      hooks?.refetch() != null;

  /// Fetches a fresh play link through the page (重载视频's path, which
  /// reopens at the position). If nothing opens from it, the failure screen.
  Future<void> _refetch(Map args) async {
    final fetch = hooks?.refetch();
    if (fetch == null) {
      _fail(failureText(args, live: _live, retried: _attempts));
      return;
    }
    _refetches++;
    _cancelRetry();
    _refetching = true;
    _awaitingRecoveryFrame = true;
    _refetchPlay = _playWhenReady;
    _refetchSeek = null;
    failed.value = null;
    // The failing open's events are dropped from here on.
    _gen = _refetchGen = ++_gens;
    unawaited(_invoke('stop'));
    _log(
      'refetch the play link after ${args['kind']} ${args['code'] ?? ''} '
      'status=${args['status']} at ${state.position.inMilliseconds} ms',
    );
    _emitState();
    try {
      await fetch();
    } catch (e) {
      _log('refetch failed: $e');
    }
    final opened = !_fetching;
    _refetching = false;
    _refetchPlay = _refetchSeek = null;
    if (disposed) return;
    if (!opened && failed.value == null) {
      _fail(failureText(args, live: _live, retried: _attempts));
    } else {
      _emitState();
    }
  }

  /// A bounded retry at the position playback stopped, or the failure
  /// screen once the budget is spent. A video's error also gives upstream
  /// the text it retries on (from position 0 only, at most every 10 s),
  /// which opens the same media on this player and counts as the retry. A
  /// live room's doesn't: upstream retries those every 3 s with no limit, so
  /// the adapter reconnects them alone.
  void _retryOrFail(Map args, {Duration? delay}) {
    final budget = _live ? liveAttempts : videoAttempts;
    if (_attempts >= budget || _tryingAnyway) {
      // A video's link may have expired: one fresh link before giving up.
      if (_canRefetch) {
        unawaited(_refetch(args));
        return;
      }
      _fail(failureText(args, live: _live, retried: _attempts));
      return;
    }
    _attempts++;
    _log(
      'retry $_attempts/$budget after ${args['kind']} ${args['code'] ?? ''} '
      'status=${args['status']} at ${state.position.inMilliseconds} ms',
    );
    _retryTimer?.cancel();
    _retryTimer = Timer(
      delay ?? retryDelay(_attempts, live: _live),
      _retry,
    );
    _emitState();
    if (!_live && _url.startsWith('http')) {
      errorController.add(retryErrorText(_url));
    }
  }

  void _retry() {
    _retryTimer = null;
    if (disposed || current.isEmpty) return;
    if (!_playWhenReady) _awaitingRecoveryFrame = true;
    unawaited(
      _openMedia(
        current.last,
        play: _playWhenReady,
        at: state.position,
        again: true,
      ),
    );
  }

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _fail(String text) {
    // A 仍要尝试 that failed says so: the decoder was asked past what it
    // declares.
    if (_tryingAnyway) text = '仍要尝试失败：$text';
    _log('failed: $text');
    _cancelRetry();
    _awaitingRecoveryFrame = false;
    failed.value = text;
    _emitState();
    hooks?.clearDanmaku?.call();
    errorController.add(failureErrorText(text));
    // The bridge's player is idle after an error; this also stops one that
    // reported a refusal. Its events are dropped from here on.
    _gen = ++_gens;
    unawaited(_invoke('stop'));
  }

  /// The failure screen's text, by the bridge's error kinds.
  ///
  /// [retried] is set once the automatic retries and any fresh link are
  /// spent: how many retries ran, which may be none (a 仍要尝试, a direct
  /// 403's fresh link; `N6`, M19.8).
  @visibleForTesting
  static String failureText(
    Map args, {
    required bool live,
    int? retried,
  }) {
    final kind = args['kind'];
    final code = args['code'];
    final status = args['status'];
    final detail = status != null ? 'HTTP $status' : (code ?? kind);
    if (kind == 'unsupported' && args['reason'] is Map) {
      final rate = args['frameRate'];
      final refusal = TvExoRefusal.fromBridge(
        args['reason'] as Map,
        TvExoStream(
          codecs: args['codecs'] as String?,
          width: args['width'] as int?,
          height: args['height'] as int?,
          frameRate: rate is num && rate > 0 ? rate.toDouble() : null,
        ),
      );
      return '无法播放：${refusal.short}\n${refusal.detail}';
    }
    return switch (kind) {
      'unsupported' when args['dolbyVision'] == true =>
        '此设备没有可播放该杜比视界视频（Profile ${args['profile']}）的解码器，已停止播放',
      'unsupported' =>
        '此设备的解码器不支持该视频流（${args['codecs'] ?? '未知编码'} '
            '${args['width']}×${args['height']}），已停止播放',
      'format' => '无法解析该视频流（$detail），已停止播放',
      'decoder' => '解码器出错（$detail），已停止播放',
      'audio' => '音频输出出错（$detail），已停止播放',
      'ended' => '直播已断开，重连失败',
      // A missing file, no permission, plain HTTP refused, a range past the
      // end: no retry helps (`N6`, M19.8).
      'io' when live => '直播连接失败（$detail），已停止播放',
      'io' => '视频链接打开失败（$detail），已停止播放',
      _ when retried != null && live =>
        '直播连接失败（$detail），${_retriedText(retried)}',
      _ when retried != null => '视频链接打开失败（$detail），${_retriedText(retried)}',
      _ => 'ExoPlayer 播放失败（$detail），已停止播放',
    };
  }

  static String _retriedText(int retried) =>
      retried > 0 ? '已重试 $retried 次' : '已停止播放';

  // ---- What PlPlayerController calls ----

  @override
  Future<void> open(
    Playable playable, {
    bool play = true,
    bool synchronized = true,
  }) async {
    throwIfDisposed();
    final media = switch (playable) {
      Media() => playable,
      Playlist() => playable.medias[playable.index],
    };
    final same = current.isNotEmpty && current.last.uri == media.uri;
    // Upstream's own retry, or a tap on its loading sign, while a fresh link
    // is on its way: the dead link again. The fresh one opens instead, playing
    // or paused as the user left the video (`M27.9`).
    if (_fetching && same && play) return;
    // Upstream's retry (refreshPlayer) opens the same media during a retry:
    // the budget holds, so retries stay bounded. A new media, or the same one
    // reopened from the failure screen (重载视频; upstream's own retry never
    // runs then, since a failed player isn't buffering), starts afresh.
    if (!same || failed.value != null) _attempts = 0;
    // A new media may fetch a fresh link of its own (`V30`, M19.9). A
    // refetch's own open isn't one: its link failing again ends on the
    // failure screen, not in a loop of fetches.
    if (!same && !_refetching) _refetches = 0;
    if (!_refetching) _awaitingRecoveryFrame = false;
    _cancelRetry();
    current
      ..clear()
      ..add(media);
    state.playlist = Playlist([media]);
    playlistController.add(state.playlist);
    // Whether it's a live room, from the page that opens it. This player's
    // own reopens (a retry, Select, a fresh link) keep it: the flag is
    // global, and a live room over a video page flips it (`V31`, M19.8).
    _live = _isLive();
    final content = _live ? 'live' : _content();
    final other = content != _openedContent;
    if (!same) {
      _cues = TvExoCues.empty;
      _subtitleGen++;
      _emitSubtitle(Duration.zero);
      state.duration = Duration.zero;
      durationController.add(Duration.zero);
      state.tracks = const Tracks();
      tracksController.add(state.tracks);
      facts.clear();
    }
    // Keep videoSize and _pixelRatio across same-video reopens (画质, 编码,
    // fresh link) so the held picture isn't stretched until the new stream
    // reports its size (`M20.24`, from `M20.20`).
    if (other) {
      videoSize.value = null;
      _pixelRatio = 1;
      covered.value = true;
    }
    _openedContent = content;
    final at = other ? null : _refetchSeek;
    _refetchSeek = null;
    _tryingAnyway = tryAnywayNext && !_live;
    tryAnywayNext = false;
    // Upstream's setDataSource clears its spinner flag before each open
    // (`play: false`), and media_kit's streams drop repeats. So an open that
    // goes on buffering (a quality change in a stall, a fresh link's reopen)
    // says "not buffering" first, or no spinner shows and upstream's own
    // retry never runs (`V17`, M19.8). Paused, so upstream counts no stall.
    // Upstream's retry (`play: true`) keeps its flag.
    if (!play && state.buffering) {
      state.buffering = false;
      bufferingController.add(false);
    }
    // Upstream's retry goes on with what was open, 听视频 included. The
    // page's open is what the page makes of 听视频: the sound alone.
    await _openMedia(media, play: play, at: at, again: same && play);
  }

  /// Opens [media] at [at], or where it starts. [again] is a reopen of what
  /// was open, a retry or 重试, which 听视频 outlasts (`M27.9`).
  Future<void> _openMedia(
    Media media, {
    required bool play,
    Duration? at,
    bool again = false,
  }) async {
    final (video, audio) = splitEdl(media.uri);
    _url = video;
    _gen = ++_gens;
    final gen = _gen;
    // This open's errors are its own: Select after a failure reads them, not
    // an earlier media's (`N10`, M19.8).
    _lastError = null;
    // A new media starts where it opens, not ended at an old tail.
    _tailEnded = false;
    // Any other open turns the video track back on.
    if (_videoOff && !again) {
      covered.value = true;
      _videoOff = false;
    }
    // Media3 buffers once prepared. The earlier open's events are dropped
    // from here on, a pause among them, so the state is set here, as mpv's
    // properties change at once: a page that waits for "playing" (the live
    // room starts its danmaku then) sees not playing, then playing.
    _exoState = _buffering;
    _playWhenReady = play;
    _loading = true;
    failed.value = null;
    final start = _live ? Duration.zero : (at ?? media.start ?? Duration.zero);
    _startAt = start;
    state
      ..position = start
      ..buffer = start;
    positionController.add(start);
    bufferController.add(start);
    _emitState();
    facts.setSource(video, live: _live, hls: _isHls(video));
    final buffer = TvExoBuffer.resolve(
      live: _live,
      bufferSizeMb: TvExoSettings.exoBufferSize,
      bufferSec: TvExoSettings.exoBufferSec,
      liveBufferSizeMb: TvExoSettings.exoLiveBufferSize,
      liveBufferSec: TvExoSettings.exoLiveBufferSec,
    );
    final normalization = _normalization(media);
    _noteNormalization(normalization, open: _gen);
    _log(
      'open gen=$_gen live=$_live hls=${_isHls(video)} play=$play '
      'start=${start.inMilliseconds} attempt=$_attempts '
      'buffer=${buffer.bytes}B/${buffer.ms}ms $normalization '
      'video=${_short(video)} audio=${_short(audio)}',
    );
    if (!_bridgeReady && !await _createBridge()) {
      if (_opening(gen)) _fail('ExoPlayer 启动失败（$_bridgeError），已停止播放');
      return;
    }
    // Media3 would wait on the hung service for good, with the spinner up
    // (M19.6).
    if (mediaServiceHung.value) {
      if (_opening(gen)) _fail(mediaServiceHungText);
      return;
    }
    try {
      if (!_opening(gen)) return;
      await channel.invokeMethod<void>(
        'setNormalization',
        normalization.toArgs(),
      );
      if (!_opening(gen)) return;
      final from = _startAt ?? start;
      _startAt = null;
      await channel.invokeMethod<void>('open', <String, Object?>{
        'video': video,
        'audio': audio,
        'live': _live,
        'hls': _isHls(video),
        // A seek, a play or pause (`V6`, M19.8) and 听视频 during the round
        // trips count.
        'startMs': from.inMilliseconds,
        'play': _playWhenReady,
        'videoOff': _videoOff,
        // Asked for with each open: a refusal of the last one's isn't heard
        // here any more, and this sound may take what that one didn't
        // (`M27.21`).
        'rate': state.rate,
        'gen': gen,
        'headers': _headers,
        'bufferBytes': buffer.bytes,
        'bufferMs': buffer.ms,
        'maxPixels': maxPixels,
        'tryAnyway': _tryingAnyway,
      });
    } on PlatformException catch (e) {
      // Fail closed: nothing else opens this media.
      if (_opening(gen)) _fail('ExoPlayer 启动失败（${e.message}），已停止播放');
    }
  }

  /// Whether the open of [gen] is still this player's to send (`V6`,
  /// M19.8): no newer open, failure or dispose came during its round trips,
  /// and no newer player took the bridge.
  bool _opening(int gen) => !disposed && gen == _gen && identical(_owner, this);

  TvExoNormalization _normalization(Media media) => TvExoNormalization.resolve(
    config: Pref.audioNormalization,
    fallback: Pref.fallbackNormalization,
    filter: media.extras?['lavfi-complex'],
    measured: double.tryParse(
      media.extras?[TvExoNormalization.loudnessKey] ?? '',
    ),
    live: _live,
  );

  /// Notes what was [sent], for 播放信息 and in a dev build's log, at the
  /// [open] of that generation or at a change.
  void _noteNormalization(TvExoNormalization sent, {int? open}) {
    facts.setNormalization(Pref.audioNormalization, sent, measuredLoudness);
    TvExoNotes.note(
      TvExoNotes.loudness,
      () =>
          '${open == null ? 'change' : 'open gen=$open'} live=$_live '
          'setting=${TvExoSettings.normalizationTitle(Pref.audioNormalization)} '
          'measured=${measuredLoudness ?? 'none'} sent=${sent.mode} '
          'gainDb=${sent.gainDb?.toStringAsFixed(1) ?? 'none'} '
          'ceilingDb=${sent.ceilingDb ?? 'none'}',
    );
  }

  /// The open media's measured loudness ([TvExoNormalization.loudnessExtras]),
  /// or `null`.
  double? get measuredLoudness => current.isEmpty
      ? null
      : double.tryParse(
          current.last.extras?[TvExoNormalization.loudnessKey] ?? '',
        );

  /// 音量均衡 changed during playback (the HUD's entry, M17.10): the bridge's
  /// audio processors take the new setting on their next buffer, without
  /// reopening. Returns what was sent, or `null` with nothing open.
  Future<TvExoNormalization?> applyNormalization() async {
    if (current.isEmpty || disposed) return null;
    final normalization = _normalization(current.last);
    _noteNormalization(normalization);
    _log('normalization now $normalization');
    await _invoke('setNormalization', normalization.toArgs());
    return normalization;
  }

  static final Map<String, String> _audioSupport = {};

  @visibleForTesting
  static void clearAudioSupportForTesting() => _audioSupport.clear();

  /// For each audio stream's `codecs` (音质, M17.10): `passthrough`,
  /// `decode` or `no`, from the bridge's `audioSupport`, cached for the run;
  /// `null` for a stream it couldn't answer. [fresh] asks again, as the
  /// audio output may have changed since (`V10`, M19.14).
  static Future<List<String?>> audioSupport(
    List<String?> codecs, {
    bool fresh = false,
  }) async {
    final ask = {
      for (final c in codecs)
        if (c != null && (fresh || !_audioSupport.containsKey(c))) c,
    }.toList();
    if (ask.isNotEmpty) {
      try {
        final answer = await codecQuery<List>('audioSupport', ask) ?? const [];
        for (final (i, c) in ask.indexed) {
          if (answer.elementAtOrNull(i) case final String a) {
            _audioSupport[c] = a;
          }
        }
      } on PlatformException catch (e) {
        _log('audioSupport failed: ${e.message}');
      } on MissingPluginException {
        // No bridge (tests).
      }
    }
    return [for (final c in codecs) c == null ? null : _audioSupport[c]];
  }

  static bool _isHls(String url) =>
      Uri.tryParse(url)?.path.endsWith('.m3u8') ?? false;

  /// `edl://!no_chapters;%<len>%<video>;!new_stream;!no_chapters;%<len>%<audio>`
  /// back into its two URLs. The lengths are in bytes for files and in
  /// characters for URLs, which are ASCII, so bytes serve for both. The
  /// audio is the first part after `!new_stream`. Anything else is a single
  /// URL (a live room, 听视频, a video with no audio). An old multi-part
  /// video (`durl`, parts in sequence with no `!new_stream`) plays its first
  /// part only (M17.11).
  @visibleForTesting
  static (String, String?) splitEdl(String uri) {
    const prefix = 'edl://';
    if (!uri.startsWith(prefix)) return (uri, null);
    final bytes = utf8.encode(uri.substring(prefix.length));
    final newStream = utf8.encode('!new_stream');
    String? video, audio;
    var streams = 0;
    var i = 0;
    while (i < bytes.length) {
      if (bytes[i] == 0x25) {
        final end = bytes.indexOf(0x25, i + 1);
        final length = end == -1
            ? null
            : int.tryParse(String.fromCharCodes(bytes, i + 1, end));
        // Malformed, which upstream's builder never makes: played as one URL,
        // which then fails as any bad link does (`M19.16`).
        if (length == null || length < 0 || end + 1 + length > bytes.length) {
          return (uri, null);
        }
        final part = utf8.decode(
          bytes.sublist(end + 1, end + 1 + length),
          allowMalformed: true,
        );
        if (streams == 0) {
          video ??= part;
        } else if (streams == 1) {
          audio ??= part;
        }
        i = end + 1 + length;
      } else {
        final end = bytes.indexOf(0x3B, i);
        final stop = end == -1 ? bytes.length : end;
        if (listEquals(bytes.sublist(i, stop), newStream)) streams++;
        i = stop + 1;
        continue;
      }
      // Past the part's own options (`,length=…`) to the next entry.
      final end = bytes.indexOf(0x3B, i);
      i = end == -1 ? bytes.length : end + 1;
    }
    if (video == null) return (uri, null);
    return (video, audio);
  }

  /// Plays; after a failure, retries on ExoPlayer (Select on the failure
  /// screen reaches here through upstream's play and pause toggle).
  ///
  /// It doesn't wait for a fresh link: upstream takes the sound and counts
  /// the video as playing once this is done, over a pause made during the
  /// fetch (`M27.9`).
  @override
  Future<void> play({bool synchronized = true}) async {
    _awaitingRecoveryFrame = false;
    if (failed.value != null || _retryTimer != null) {
      final error = failed.value != null ? _lastError : null;
      _attempts = 0;
      _cancelRetry();
      if (current.isEmpty) return;
      // Select asks to play, so the reopen plays, a fresh link's too.
      _playWhenReady = true;
      // A network failure: try a fresh link, which an expired one needs.
      if (error != null && error['recoverable'] == true) {
        _refetches = 0;
        if (_canRefetch) {
          unawaited(_refetch(error));
          return;
        }
        // A live room's link may have expired too, and its reconnects reuse
        // it: Select fetches a fresh one, as upstream's 刷新 does (`M19.2`,
        // lead 14). Its own reconnects still never fetch (`M17.11`).
        if (_live && !_tryingAnyway && hooks?.refetch() != null) {
          unawaited(_refetch(error));
          return;
        }
      }
      // Select on a failed 仍要尝试 reopens it as an ordinary open.
      _tryingAnyway = false;
      return _openMedia(
        current.last,
        play: true,
        at: state.position,
        again: true,
      );
    }
    // A video paused past its link's deadline (a long pause, the TV asleep)
    // plays on through a fresh link at once, before the buffer runs out.
    // Through the ripper the dead link only timed out, and three retries on
    // it held the picture about 2 minutes (M19.4, `R40`).
    if (_exoState != _ended && _linkExpiring && _canRefetch) {
      _log('play: the link is past its deadline');
      _playWhenReady = true;
      _lastError = _expired;
      unawaited(_refetch(_expired));
      return;
    }
    // media_kit's play restarts a video that has ended, and Media3 ignores
    // playWhenReady at the end (`F12`, M19.8).
    if (_exoState == _ended && !_live) await seek(Duration.zero);
    // Reported at once, as mpv's `pause` property changes at once; the
    // bridge's state event confirms it.
    _playWhenReady = true;
    if (_refetchPlay != null) _refetchPlay = true;
    _emitState();
    await _invoke('play');
  }

  @override
  Future<void> pause({bool synchronized = true}) async {
    _playWhenReady = false;
    if (_refetchPlay != null) _refetchPlay = false;
    _emitState();
    if (_retryTimer != null) return;
    await _invoke('pause');
  }

  /// The app is about to pause [player] only while it's away (后台播放 off),
  /// and plays it on when it's back. Its surface can be back before that
  /// play, and a video paused for longer seeks there, which on the TV loads
  /// it all again (`M20.10`).
  static void playsOnReturn(Player player) {
    if (player is TvExoPlayer) unawaited(player._invoke('playsOnReturn'));
  }

  @override
  Future<void> playOrPause({bool notify = true, bool synchronized = true}) =>
      state.playing ? pause() : play();

  @override
  Future<void> seek(Duration duration, {bool synchronized = true}) async {
    if (_live) return;
    // Nothing is open to seek in: the reopen starts where the seek goes.
    final waits =
        failed.value != null ||
        _retryTimer != null ||
        _fetching ||
        _startAt != null;
    TvExoNotes.note(
      TvExoNotes.seeks,
      () =>
          'seek asked to=${duration.inMilliseconds} $_where '
          'by=${TvExoNotes.callers(StackTrace.current, callee: 'TvExoPlayer.seek')}',
    );
    _tailEnded = false;
    if (!waits &&
        endsAtTail(
          duration,
          length: state.duration,
          audioMime: facts.audioMime,
        )) {
      return _endAtTail();
    }
    final to = guardSeek(
      duration,
      length: state.duration,
      audioMime: facts.audioMime,
    );
    if (_exoState == _ended) {
      // Out of the end, as Media3's seek leaves it (`F12`, M19.8).
      _exoState = _buffering;
      _emitState();
    }
    if (state.completed) {
      state.completed = false;
      completedController.add(false);
    }
    if (waits) {
      if (_fetching) _refetchSeek = to;
      if (_startAt != null) _startAt = to;
      state.position = to;
      positionController.add(to);
      return;
    }
    await _invoke('seek', <String, Object>{'ms': to.inMilliseconds});
  }

  /// Media3 1.11.1 fails a seek into the last 2 s of a Hi-Res FLAC track
  /// (`M17.5`: `ERROR_CODE_FAILED_RUNTIME_CHECK` in the audio renderer), so
  /// such a seek lands [flacTailGuard] before the end, which leaves room for
  /// an audio track a little shorter than the video.
  @visibleForTesting
  static Duration guardSeek(
    Duration to, {
    required Duration length,
    required String? audioMime,
  }) {
    if (to < Duration.zero) return Duration.zero;
    if (audioMime != 'audio/flac' || length <= Duration.zero) return to;
    final latest = length - flacTailGuard;
    if (to <= latest) return to;
    return latest < Duration.zero ? Duration.zero : latest;
  }

  @visibleForTesting
  static const Duration flacTailGuard = Duration(seconds: 3);

  /// Whether a seek to [to] goes into a Hi-Res video's last [flacTailGuard],
  /// which then ends the video, as a seek to the end does on mpv. Landing
  /// short of it instead looped: a SponsorBlock segment set to 总是跳过 that
  /// ends with the video (a 片尾) seeked there, landed back inside it, and
  /// was skipped again each second (`M19.16`, lead 2).
  @visibleForTesting
  static bool endsAtTail(
    Duration to, {
    required Duration length,
    required String? audioMime,
  }) =>
      audioMime == 'audio/flac' &&
      length > flacTailGuard &&
      to > length - flacTailGuard;

  /// The video ended by a seek into its tail; Media3 is paused before it.
  bool _tailEnded = false;

  Future<void> _endAtTail() async {
    _log('seek into the FLAC tail: ended');
    _tailEnded = true;
    _exoState = _ended;
    _playWhenReady = false;
    state.position = state.duration;
    positionController.add(state.duration);
    _emitState();
    await _invoke('pause');
  }

  @override
  Future<void> setRate(double rate, {bool synchronized = true}) async {
    state.rate = rate;
    await _invoke('setRate', <String, Object>{'rate': rate});
  }

  /// 倍速 refused (`M20.17`): the sound goes out undecoded, nothing here
  /// decodes it, and only a decoded sound can be sped up. A pick and a speed
  /// left over from the last video end here alike. The page takes over the
  /// speed that plays, so its own 倍速 is true.
  void _onRateRefused(Map args) {
    final double asked = args['asked'], rate = args['rate'];
    // Another pick since: that one gets its own answer.
    if ((state.rate - asked).abs() > 0.001) return;
    rateToast('当前音轨直通${TvPlatform.deviceWord}音频输出，不能变速；换成 192K 等音质后可以变速');
    final page = ratePage();
    if (page == null || page.videoPlayerController != this) {
      state.rate = rate;
      return;
    }
    // 长按倍速 is over too, and letting go changes nothing.
    page.longPressStatus.value = false;
    unawaited(page.setPlaybackSpeed(rate));
    page.lastPlaybackSpeed = rate;
  }

  @visibleForTesting
  static void Function(String text) rateToast = SmartDialog.showToast;

  @visibleForTesting
  static PlPlayerController? Function() ratePage = _ratePage;
  static PlPlayerController? _ratePage() => PlPlayerController.instance;

  @override
  Future<void> setVolume(double volume, {bool synchronized = true}) async {
    state.volume = volume;
    await _invoke('setVolume', <String, Object>{
      'volume': linearVolume(volume),
    });
  }

  /// mpv's volume, 0–100 on its cubic curve, as Media3's linear gain. Above
  /// 100 % isn't on this path (M17.6, decision 12).
  @visibleForTesting
  static double linearVolume(double volume) =>
      math.pow((volume / 100).clamp(0.0, 1.0), 3).toDouble();

  @override
  Future<void> stop({bool open = false, bool synchronized = true}) async {
    _cancelRetry();
    _awaitingRecoveryFrame = false;
    _updateRecovering();
    _gen = ++_gens;
    await _invoke('stop');
  }

  @override
  Future<void> dispose() async {
    throwIfDisposed();
    disposed = true;
    _cancelRetry();
    if (identical(_owner, this)) {
      channel.setMethodCallHandler(null);
      // While still the owner, so `_invoke` sends it: the bridge releases
      // Media3, which otherwise keeps loading (from a closed ripper proxy,
      // after a video page) until the next player is made.
      await _invoke('dispose');
      // A player made meanwhile is the owner now; leave it.
      if (identical(_owner, this)) _owner = null;
    }
    failed.dispose();
    videoSize.dispose();
    covered.dispose();
    recovering.dispose();
    facts.dispose();
    await super.dispose();
  }

  /// A call to the bridge for this player only, and only while it's the
  /// bridge's. Errors are logged; the bridge's error events carry failures.
  Future<void> _invoke(String method, [Object? arguments]) async {
    if (!identical(_owner, this)) return;
    try {
      await channel.invokeMethod<void>(method, arguments);
    } on PlatformException catch (e) {
      _log('$method failed: ${e.message}');
    }
  }

  @override
  void setMediaHeader({
    String? userAgent,
    String? referer,
    Map<String, String>? headers,
  }) {
    _headers = <String, String>{
      ...?headers,
      'User-Agent': ?userAgent,
      'Referer': ?referer,
    };
  }

  /// The mpv properties `lib/` reads (M17.3's inventory).
  @override
  String getProperty(String property) => switch (property) {
    // The thread ripper's "caught up" signal (M17.2, decision 9).
    'demuxer-cache-idle' => _loading ? 'no' : 'yes',
    'hwdec-current' => facts.videoDecoder ?? '',
    'volume' => state.volume.toStringAsFixed(6),
    _ => '',
  };

  /// Only 听视频's video switch means anything here; the rest (`af`,
  /// `force-window`, `video-rotate`) are mpv's and have no ExoPlayer side.
  @override
  void setProperty(String property, String value) {
    if (property == 'file-local-options/vid') {
      final on = value != 'no';
      // Back from 听视频, the layer's frame is as old as the switch. Only
      // then: Media3 draws a first frame again only when the video track
      // comes back.
      if (on && _videoOff) covered.value = true;
      _videoOff = !on;
      _updateRecovering();
      unawaited(_invoke('setVideoEnabled', on));
    }
  }

  @override
  void setOption(String opt, String value) {}

  /// mpv commands (the super-resolution shaders) aren't on this path.
  @override
  Future<void> command(List<String> args) async {}

  /// The video's picture (`M20.15`), on a phone or tablet: the frame on the
  /// layer, at the video's own size, with no danmaku, subtitles or controls,
  /// as mpv's is. `null` when there's none, and a toast says why. Upstream's
  /// 截图 shows and saves it. The TV takes none.
  @override
  Future<ui.Image?> screenshot({bool synchronized = true}) async {
    if (!TvExoChoice.offered) return null;
    final content = _openedContent;
    var why = _whyNoShot;
    ui.Image? image;
    if (why == null) (:image, :why) = await TvExoShot.take();
    if (image != null && (disposed || content != _openedContent)) {
      image.dispose();
      image = null;
      why = 'changed';
    }
    if (image == null && !disposed) shotToast(TvExoShot.text(why ?? ''));
    return image;
  }

  /// Why there's no picture to take now, or `null`. What only the bridge
  /// can tell, it answers itself: a retry's wait, a surface that's new, HDR
  /// that it can't make right.
  String? get _whyNoShot => switch (facts.hdr) {
    _ when failed.value != null => 'stopped',
    _ when _fetching => 'fetching',
    _ when _soundOnly => 'soundOnly',
    // Until the first frame, the layer still has the last video's.
    _ when covered.value => 'noPicture',
    'dolbyVision' => 'dolbyVision',
    _ => null,
  };

  @visibleForTesting
  static void Function(String text) shotToast = TvExoShot.toast;

  // ---- Subtitles: cues from the VTT text the app already has ----

  /// `no`, `auto`, `memory://` and the VTT text, a file path, or a URL.
  @override
  Future<void> setSubtitleTrack(
    SubtitleTrack track, {
    bool synchronized = true,
  }) async {
    final gen = ++_subtitleGen;
    final text = await loadSubtitle(track.id);
    if (gen != _subtitleGen || disposed) return;
    _cues = text == null ? TvExoCues.empty : TvExoCues.parse(text);
    _log(
      'subtitle ${_short(track.id.split('\n').first)}: ${_cues.cues.length} cues',
    );
    state.track = state.track.copyWith(subtitle: track);
    trackController.add(state.track);
    _emitSubtitle(state.position, force: true);
  }

  /// How long a subtitle's download may take, its body included.
  @visibleForTesting
  static Duration subtitleTimeout = const Duration(seconds: 15);

  @visibleForTesting
  static Future<String?> loadSubtitle(String id) async {
    const memory = 'memory://';
    if (id == 'no' || id == 'auto' || id.isEmpty) return null;
    if (id.startsWith(memory)) return id.substring(memory.length);
    try {
      if (id.startsWith('http://') || id.startsWith('https://')) {
        final client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 10);
        try {
          // The whole download within the time, its body too (`N20`,
          // M19.8).
          return await () async {
            final request = await client.getUrl(Uri.parse(id));
            final response = await request.close();
            if (response.statusCode != HttpStatus.ok) return null;
            return response.transform(utf8.decoder).join();
          }().timeout(subtitleTimeout);
        } finally {
          // Forced, so a body still coming (a timeout, an error, a status
          // that isn't 200) doesn't keep its connection open.
          client.close(force: true);
        }
      }
      final file = File(
        id.startsWith('file://') ? Uri.parse(id).toFilePath() : id,
      );
      return file.existsSync() ? await file.readAsString() : null;
    } catch (e) {
      _log('subtitle failed: $e');
      return null;
    }
  }

  void _emitSubtitle(Duration position, {bool force = false}) {
    if (!force && _cues.isEmpty && state.subtitle.first.isEmpty) return;
    final subtitle = Subtitle(_cues.textAt(position), '');
    if (subtitle == state.subtitle) return;
    state.subtitle = subtitle;
    subtitleController.add(subtitle);
  }

  // ---- Helpers ----

  VideoParams _videoParams(int w, int h) {
    final hdr = facts.hdr;
    return VideoParams(
      w: w,
      h: h,
      dw: (w * _pixelRatio).round(),
      dh: h,
      aspect: h > 0 ? w * _pixelRatio / h : null,
      primaries: hdr == null || hdr == 'sdr' ? null : 'bt.2020',
      gamma: switch (hdr) {
        'hdr10' => 'pq',
        'hlg' => 'hlg',
        'dolbyVision' => 'dolbyvision',
        _ => null,
      },
    );
  }

  static double? _positive(Object? value) =>
      value is num && value > 0 ? value.toDouble() : null;

  // ---- The rest of NativePlayer's interface ----

  @override
  Pointer<generated.mpv_handle> ctx = nullptr;

  @override
  bool disposed = false;

  @override
  bool isShuffleEnabled = false;

  @override
  bool isPlayingStateChangeAllowed = false;

  @override
  bool isBufferingStateChangeAllowed = true;

  @override
  final List<Media> current = <Media>[];

  @override
  final List<FutureOr<void> Function()> onLoadHooks = [];

  @override
  final List<FutureOr<void> Function()> onUnloadHooks = [];

  @override
  final Lock lock = Lock();

  @override
  void throwIfDisposed() {
    if (disposed) throw AssertionError('[Player] has been disposed');
  }

  @override
  int get handle => 0;

  @override
  List<AudioDevice> getAudioDevices() => const <AudioDevice>[];

  @override
  Future<void> replaceSingle(Media media, {bool synchronized = true}) =>
      open(media, play: state.playing);

  @override
  Future<void> add(Media media, {bool synchronized = true}) async {}

  @override
  Future<void> remove(int index, {bool synchronized = true}) async {}

  @override
  Future<void> next({bool synchronized = true}) async {}

  @override
  Future<void> previous({bool synchronized = true}) async {}

  @override
  Future<void> jump(int index, {bool synchronized = true}) async {}

  @override
  Future<void> move(int from, int to, {bool synchronized = true}) async {}

  @override
  Future<void> setPlaylistMode(
    PlaylistMode playlistMode, {
    bool synchronized = true,
  }) async {}

  @override
  Future<void> setPitch(double pitch, {bool synchronized = true}) async {}

  @override
  Future<void> setShuffle(bool shuffle, {bool synchronized = true}) async {}

  @override
  Future<void> setAudioDevice(
    AudioDevice audioDevice, {
    bool synchronized = true,
  }) async {}

  @override
  Future<void> setVideoTrack(
    VideoTrack track, {
    bool synchronized = true,
  }) async {}

  @override
  Future<void> setAudioTrack(
    AudioTrack track, {
    bool synchronized = true,
  }) async {}
}

/// The adapter's own video controller: upstream's `SubtitleView` only reads
/// the player's subtitle state through it, and `videoController!` is never
/// null. Nothing hands it to media_kit.
class TvExoVideoController extends PlatformVideoController {
  TvExoVideoController(Player player)
    : super(player, const VideoControllerConfiguration());

  @override
  Future<void>? setSize({int? width, int? height}) => null;

  void markFirstFrame() {
    if (!waitUntilFirstFrameRenderedCompleter.isCompleted) {
      waitUntilFirstFrameRenderedCompleter.complete();
    }
  }
}

/// What Media3 reports about the open streams.
class TvExoFacts extends ChangeNotifier {
  String? videoMime;
  String? videoCodecs;
  String? videoDecoder;
  int? width;
  int? height;

  /// The container's frame rate; live FLV and fMP4 carry none.
  double? frameRate;

  /// Measured from the decoder's output every 2 s while playing.
  double? measuredFps;

  /// `sdr`, `hdr10`, `hlg` or `dolbyVision`.
  String? hdr;
  int? dolbyVisionProfile;
  String? audioMime;
  String? audioCodecs;
  String? audioDecoder;
  int? sampleRate;
  int? channels;
  int dropped = 0;
  int? firstFrameMs;
  String? host;
  bool live = false;
  bool hls = false;

  /// 音量均衡 as last sent for this media: the setting it came from, what was
  /// sent, and the loudness Bilibili measured. On a phone a change in 播放设置
  /// waits for the next open, so the setting of now can be another
  /// (`M20.11`).
  ({String setting, TvExoNormalization sent, double? measured})? normalization;

  void clear() {
    videoMime = videoCodecs = videoDecoder = hdr = null;
    audioMime = audioCodecs = audioDecoder = null;
    width = height = dolbyVisionProfile = sampleRate = channels = null;
    frameRate = measuredFps = null;
    firstFrameMs = null;
    normalization = null;
    dropped = 0;
    notifyListeners();
  }

  void setNormalization(
    String setting,
    TvExoNormalization sent,
    double? measured,
  ) {
    normalization = (setting: setting, sent: sent, measured: measured);
    notifyListeners();
  }

  void setSource(String url, {required bool live, required bool hls}) {
    final uri = Uri.tryParse(url);
    host = uri?.host;
    this.live = live;
    this.hls = hls;
    notifyListeners();
  }

  void setVideo(Map args) {
    videoMime = args['mime'];
    videoCodecs = args['codecs'];
    // The bridge's name is the running decoder's, kept across a reused codec
    // and gone with a released one (`R39`, `V22`, M19.14).
    videoDecoder = args['decoder'];
    width = args['width'];
    height = args['height'];
    final rate = args['frameRate'];
    frameRate = rate is num && rate > 0 ? rate.toDouble() : null;
    hdr = args['hdr'];
    dolbyVisionProfile = args['profile'];
    notifyListeners();
  }

  void setAudio(Map args) {
    audioMime = args['mime'];
    audioCodecs = args['codecs'];
    // None after a switch to passthrough, which releases the codec.
    audioDecoder = args['decoder'];
    sampleRate = args['sampleRate'];
    channels = args['channels'];
    notifyListeners();
  }

  /// The audio track goes to the TV's output undecoded (杜比全景声, E-AC-3
  /// over eARC), so it isn't normalized: an encoded format with no decoder
  /// started for it.
  bool get audioPassthrough => audioDecoder == null && encodedAudio(audioMime);

  /// The audio formats a TV's output may take undecoded.
  static bool encodedAudio(String? mime) => const {
    'audio/eac3',
    'audio/eac3-joc',
    'audio/ac3',
    'audio/ac4',
    'audio/true-hd',
    'audio/vnd.dts',
    'audio/vnd.dts.hd',
  }.contains(mime);

  /// The first frame after the open; Media3 also reports one after each
  /// seek, which isn't kept.
  void setFirstFrame(Object? ms) {
    if (ms is int && firstFrameMs == null) firstFrameMs = ms;
    notifyListeners();
  }

  void setDropped(Object? count) {
    if (count is int) dropped = count;
    notifyListeners();
  }

  void setMeasuredFps(double? fps) {
    if (fps == null) return;
    measuredFps = fps;
    notifyListeners();
  }
}

/// Media3's buffer from the app's own settings (M17.6, decision 10): bytes
/// before time, forward only, zero or less meaning no cap, and no clamp.
abstract final class TvExoBuffer {
  /// 缓冲大小 and 缓冲时长 for a video; 直播缓冲大小 (0 means twice 缓冲大小,
  /// as upstream reads it) and 直播缓冲时长 (0 means no limit) for a live room.
  /// The time is what the user waits through at the speed the video plays:
  /// `TvExoLoadControl.kt` counts it so, and follows a new speed at once.
  static ({int bytes, int ms}) resolve({
    required bool live,
    required double bufferSizeMb,
    required double bufferSec,
    required double liveBufferSizeMb,
    required double liveBufferSec,
  }) {
    final mb = live
        ? (liveBufferSizeMb > 0 ? liveBufferSizeMb : bufferSizeMb * 2)
        : bufferSizeMb;
    final sec = live ? liveBufferSec : bufferSec;
    // A value typed as `Infinity` would throw in `round`, and `NaN` isn't
    // above 0: both are no cap (`M19.7`).
    return (
      bytes: mb > 0 && mb.isFinite ? (mb * 0x100000).round() : 0,
      ms: sec > 0 && sec.isFinite ? (sec * 1000).round() : 0,
    );
  }
}

/// Audio normalization on ExoPlayer (M17.6, decision 13), from
/// `Pref.audioNormalization` and the filter upstream builds for mpv, which
/// carries the video's measured `Volume`:
///  - 标准 and 高动态 (the TV's 音量均衡, M17.9; stored as [standard] and
///    [highDynamic]): as Bilibili's web player, one gain, the target minus
///    the measured loudness, here under a limiter at the true-peak target;
///    nothing when the video has no measurement or measures below
///    [undersizedLufs], and no fallback;
///  - 动态压缩 (预设 dynaudnorm): the dynamic normalizer with the preset's
///    numbers;
///  - 预设 loudnorm (stored before M17.9): one gain toward the preset's
///    −16 LUFS; with no measurement, upstream's fallback;
///  - 自定义: see [custom];
///  - 关闭: off;
///  - no filter (a live room, which mpv doesn't normalize either): off.
class TvExoNormalization {
  const TvExoNormalization.off()
    : mode = 'off',
      gainDb = null,
      ceilingDb = null,
      normalizer = null;

  const TvExoNormalization.loudness(double this.gainDb, double this.ceilingDb)
    : mode = 'loudness',
      normalizer = null;

  const TvExoNormalization.dynamicNormalizer(
    ({int frameMs, int window, double targetRms, double peak, double maxGain})
    this.normalizer,
  ) : mode = 'dynamic',
      gainDb = null,
      ceilingDb = null;

  final String mode;
  final double? gainDb;
  final double? ceilingDb;
  final ({
    int frameMs,
    int window,
    double targetRms,
    double peak,
    double maxGain,
  })?
  normalizer;

  Map<String, Object> toArgs() => <String, Object>{
    'mode': mode,
    'gainDb': ?gainDb,
    'ceilingDb': ?ceilingDb,
    if (normalizer case final d?) ...<String, Object>{
      'frameMs': d.frameMs,
      'window': d.window,
      'targetRms': d.targetRms,
      'peak': d.peak,
      'maxGain': d.maxGain,
    },
  };

  @override
  bool operator ==(Object other) =>
      other is TvExoNormalization &&
      other.mode == mode &&
      other.gainDb == gainDb &&
      other.ceilingDb == ceilingDb &&
      other.normalizer == normalizer;

  @override
  int get hashCode => Object.hash(mode, gainDb, ceilingDb, normalizer);

  @override
  String toString() => 'TvExoNormalization($mode, ${toArgs()})';

  /// 标准: Bilibili's `normal_target_i`, and its `target_tp` as the ceiling.
  /// As a loudnorm filter, so mpv would read it as 自定义参数 the same way.
  static const String standard = 'loudnorm=I=-14:LRA=11:TP=-1';

  /// 高动态: Bilibili's `high_dynamic_target_i`.
  static const String highDynamic = 'loudnorm=I=-24:LRA=11:TP=-1';

  /// Bilibili's `undersized_target_i`: its web player doesn't balance a
  /// video measured below this.
  static const double undersizedLufs = -28;

  /// Real loudness is negative. Bilibili sends 0.001 for a video it never
  /// measured, which upstream's `Volume.format` turns into 0, and a gain
  /// from it would cut the sound by the whole target.
  static double? _measured(String? filter, [double? measured]) {
    final m = measured ?? _args(filter ?? '', 'loudnorm')['measured_i'];
    return m != null && m < 0 ? m : null;
  }

  /// The key of [loudnessExtras] in a media's extras.
  static const String loudnessKey = 'tv-loudness';

  /// The hook beside upstream's `audioFilterExtras` in `setDataSource`: on
  /// ExoPlayer, the video's measured loudness (Bilibili's `measured_i`), also
  /// while 音量均衡 is off, so the HUD can switch it on during playback
  /// (M17.10). Nothing on mpv, or without a measurement.
  static Map<String, String> loudnessExtras(Volume? volume) =>
      TvExoChoice.active && volume != null
      ? {loudnessKey: '${volume.measuredI}'}
      : const {};

  /// [filter] is upstream's mpv filter (it carries the measurement while
  /// 音量均衡 was on when the player was made); [measured] is the loudness
  /// from [loudnessExtras]. With [live] given, a live room is off and a
  /// video needs neither for 动态压缩; without it, no filter means off.
  static TvExoNormalization resolve({
    required String config,
    required String fallback,
    required String? filter,
    double? measured,
    bool? live,
  }) {
    if (live == true) return const .off();
    if (live == null && (filter == null || filter.isEmpty)) {
      return const .off();
    }
    switch (config) {
      case '1':
        return _dynamic(AudioNormalization.dynaudnorm.param);
      case '2':
        final measuredI = _measured(filter, measured);
        final preset = _args(AudioNormalization.loudnorm.param, 'loudnorm');
        final target = _args(filter ?? '', 'loudnorm')['i'] ?? preset['i'];
        if (measuredI != null && target != null) {
          return .loudness(target - measuredI, preset['tp'] ?? -1.5);
        }
        return fallback == '1'
            ? _dynamic(AudioNormalization.dynaudnorm.param)
            : const .off();
      case '0':
        return const .off();
      default:
        return custom(config, filter ?? '', measured);
    }
  }

  /// 标准, 高动态 and 自定义 (a filter string, as mpv takes it): a loudnorm
  /// filter is one gain toward its `I` with `TP` as the limiter's ceiling
  /// (ffmpeg's defaults, -24 and -2, where it gives none), and nothing when
  /// the video has no usable measurement or measures below
  /// [undersizedLufs]. A dynaudnorm filter is the dynamic normalizer with
  /// its `f`, `g`, `r`, `p` and `m`. Anything else Media3 can't run: off.
  static TvExoNormalization custom(
    String config,
    String filter, [
    double? measuredI,
  ]) {
    if (_has(config, 'loudnorm')) {
      final target = _args(config, 'loudnorm');
      final measured = _measured(filter, measuredI);
      if (measured == null || measured < undersizedLufs) return const .off();
      return .loudness(
        _clamp(target, 'i', -24, loudnormRanges) - measured,
        _clamp(target, 'tp', -2, loudnormRanges),
      );
    }
    if (_has(config, 'dynaudnorm')) return _dynamic(config);
    return const .off();
  }

  /// The options of loudnorm this player reads, with ffmpeg's ranges.
  static const Map<String, ({num min, num max})> loudnormRanges = {
    'i': (min: -70, max: -5),
    'tp': (min: -9, max: 0),
  };

  /// The options of dynaudnorm this player reads, with ffmpeg's ranges, but
  /// `p` from 0.1: at 0 the limiter's ceiling is silence.
  static const Map<String, ({num min, num max})> dynaudnormRanges = {
    'f': (min: 10, max: 8000),
    'g': (min: 3, max: 301),
    'r': (min: 0, max: 1),
    'p': (min: 0.1, max: 1),
    'm': (min: 1, max: 100),
  };

  /// Option [key] of [args] within its range, or [fallback] without one.
  static double _clamp(
    Map<String, double> args,
    String key,
    double fallback,
    Map<String, ({num min, num max})> ranges,
  ) {
    final value = args[key];
    if (value == null) return fallback;
    final range = ranges[key]!;
    return value.clamp(range.min, range.max).toDouble();
  }

  /// Why 自定义's [text] can't be played as typed, or `null` when it can
  /// (`M19.7`, `N18`): it needs loudnorm or dynaudnorm, and each option this
  /// player reads has to be a number in its range ([loudnormRanges],
  /// [dynaudnormRanges]). In loudnorm every option has to be `name=number`,
  /// since upstream's `AudioNormalization.parse` reads them all as numbers
  /// for mpv (the 听音频 page) and throws on anything else (`N26`).
  static String? customError(String text) {
    final filters = [
      if (_has(text, 'loudnorm')) ('loudnorm', loudnormRanges),
      if (_has(text, 'dynaudnorm')) ('dynaudnorm', dynaudnormRanges),
    ];
    if (filters.isEmpty) return '只支持 loudnorm 和 dynaudnorm';
    for (final (name, ranges) in filters) {
      final options = _options(text, name);
      if (options == null) continue;
      for (final part in options.split(':')) {
        final kv = part.split('=');
        final value = kv.length == 2 ? double.tryParse(kv[1]) : null;
        final range = kv.length == 2 ? ranges[kv[0].toLowerCase()] : null;
        if (range == null) {
          if (name == 'loudnorm' && (value == null || !value.isFinite)) {
            return '$name 的「$part」应写成 名称=数值';
          }
          continue;
        }
        if (value == null || !value.isFinite) {
          return '$name 的「$part」不是数字';
        }
        if (value < range.min || value > range.max) {
          return '$name 的 ${kv[0]} 应在 ${range.min} 到 ${range.max} 之间';
        }
      }
    }
    return null;
  }

  /// What the HUD says when 音量均衡 [config] came out as [now], `off`, for
  /// the media open (`M19.7`, `N16`); `null` when it does something, or is
  /// 关闭. [measured] is the media's loudness ([loudnessExtras]).
  static String? whyOff(
    String config,
    TvExoNormalization now, {
    double? measured,
    bool live = false,
  }) {
    if (now.mode != 'off' || config == '0') return null;
    if (live) return '直播不做均衡';
    if (config != '1' &&
        config != '2' &&
        !_has(config, 'loudnorm') &&
        !_has(config, 'dynaudnorm')) {
      return 'ExoPlayer 仅支持 loudnorm 和 dynaudnorm，不调整';
    }
    final m = _measured(null, measured);
    if (m != null && m < undersizedLufs) {
      return '本视频响度低于 ${undersizedLufs.round()} LUFS，不调整';
    }
    return '本视频无响度数据，不调整';
  }

  static bool _has(String filter, String name) =>
      RegExp('(?:^|[^a-z])$name(?:[^a-z]|\$)').hasMatch(filter);

  /// ffmpeg's defaults, and each option within [dynaudnormRanges]. Without
  /// `r` (or at 0) the gain brings each frame's peak to `p`, as ffmpeg's
  /// does (`M19.7`, `F9`).
  static TvExoNormalization _dynamic(String param) {
    final a = _args(param, 'dynaudnorm');
    double option(String key, double fallback) =>
        _clamp(a, key, fallback, dynaudnormRanges);
    return .dynamicNormalizer((
      frameMs: option('f', 500).round(),
      window: option('g', 31).round(),
      targetRms: option('r', 0),
      peak: option('p', 0.95),
      maxGain: option('m', 10),
    ));
  }

  /// The options of the first [name] filter in [filter], `k=v:k=v`.
  static String? _options(String filter, String name) => RegExp(
    '(?:^|[^a-z])$name=([^\\s,"\\]\\[]+)',
  ).firstMatch(filter)?.group(1);

  /// `name=k=v:k=v` in [filter], as numbers by lower-case key. `NaN` and
  /// `Infinity`, which `double.tryParse` takes, are left out (`M19.7`,
  /// `N18`): `f=NaN` threw in `round`, and a NaN gain is silent.
  static Map<String, double> _args(String filter, String name) {
    final options = _options(filter, name);
    if (options == null) return const <String, double>{};
    return <String, double>{
      for (final part in options.split(':'))
        if (part.split('=') case [final k, final v]
            when double.tryParse(v)?.isFinite ?? false)
          k.toLowerCase(): double.parse(v),
    };
  }
}

/// What a page's TV HUD offers the player (`TvExoPlayer.addHooks`).
class TvExoHudHooks {
  const TvExoHudHooks({
    required this.lowerQuality,
    required this.refetch,
    this.linkDeadline,
    this.clearDanmaku,
  });

  /// 降低画质 on the failure screen: the next quality that can play, or
  /// `null`.
  final ({String label, VoidCallback run})? Function() lowerQuality;

  /// How to fetch a fresh play link and reopen at the position, or `null`
  /// where the page can't (a local file). A live room's is used only by
  /// Select on its failure screen (`M19.2`, lead 14); it reconnects alone.
  final Future<void> Function()? Function() refetch;

  /// When the page's play link stops working (its `deadline`, M19.4), or
  /// `null` when it can't tell.
  final DateTime? Function()? linkDeadline;

  /// Takes the danmaku off the failure screen (`M27.9`).
  final VoidCallback? clearDanmaku;
}
