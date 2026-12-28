// The live source rule for ExoPlayer on TV (docs/tv/PLAN.md, M17.7 and
// M17.8): Media3 1.11.1 can't read FLV with HEVC (its FLV reader takes only
// codec ID 7, and Bilibili's HEVC FLV is ID 12), so such a stream plays as
// HLS fMP4 with HEVC at the same quality instead (the user, 2026-11-15).
//
// Pure, so `M17.11` tests it; `M17.9`'s hook in the live room's
// `initLiveUrl` calls [TvExoLiveSource.onTv] before the URL is built.
import 'package:PiliPlus/models_new/live/live_room_play_info/codec.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/stream.dart';
import 'package:PiliPlus/services/thread_ripper/ripper_player.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';

/// Indices into a live room's `stream` list: protocol, format and codec, as
/// upstream's `initLiveUrl` takes them.
typedef TvExoLiveChoice = ({int stream, int format, int codec});

abstract final class TvExoLiveSource {
  static const String flv = 'flv';
  static const String fmp4 = 'fmp4';
  static const String hls = 'http_hls';
  static const String hevc = 'hevc';
  static const String avc = 'avc';

  /// The hook in `initLiveUrl`: prefers [resolveForLiveAccel] on both
  /// ExoPlayer and mpv when [preferLiveAccel] is true and
  /// [RipperPlayer.liveAccelActive]; otherwise falls back to [resolve] on
  /// ExoPlayer (`TvExoChoice.active`, preferring HLS fMP4 AVC when live
  /// acceleration is active and no HLS fMP4 HEVC exists) or `null` on mpv.
  static TvExoLiveChoice? onTv(
    List<Stream> streams,
    TvExoLiveChoice choice, {
    bool preferLiveAccel = false,
  }) {
    final liveAccel = preferLiveAccel && RipperPlayer.liveAccelActive;
    if (liveAccel) {
      final accel = resolveForLiveAccel(streams, choice);
      if (accel != null) return accel;
    }
    return TvExoChoice.active
        ? resolve(streams, choice, preferHlsFmp4: liveAccel)
        : null;
  }

  /// Whether Media3 can't read this stream: FLV with HEVC.
  static bool unreadable(String? formatName, String? codecName) =>
      formatName == flv && codecName == hevc;

  /// The choice to open for [choice]. Unchanged unless it is FLV with HEVC.
  /// For FLV with HEVC, prefers (1) HLS fMP4 HEVC, then a playable AVC stream
  /// (`R33b`), matching the picked quality when offered: (2) FLV AVC
  /// (same protocol/format first, then any FLV AVC), (3) HLS fMP4 AVC, and
  /// (4) any other readable AVC stream. With [preferHlsFmp4], (3) is tried
  /// before (2). Returns `null` only when none exist, keeping fail-closed.
  ///
  /// An index out of range means the first entry, as `getOrFirst` reads it.
  static TvExoLiveChoice? resolve(
    List<Stream> streams,
    TvExoLiveChoice choice, {
    bool preferHlsFmp4 = false,
  }) {
    if (streams.isEmpty) return null;
    final s = _index(streams.length, choice.stream);
    final formats = streams[s].format;
    if (formats.isEmpty) return null;
    final f = _index(formats.length, choice.format);
    final codecs = formats[f].codec;
    if (codecs.isEmpty) return null;
    final c = _index(codecs.length, choice.codec);
    final picked = codecs[c];
    if (!unreadable(formats[f].formatName, picked.codecName)) {
      return (stream: s, format: f, codec: c);
    }
    final hlsHevc = _findHlsFmp4(streams, hevc, picked);
    if (hlsHevc != null) return hlsHevc;
    if (preferHlsFmp4) {
      return _findHlsFmp4(streams, avc, picked) ??
          _findCodecInFormat(
            streams,
            flv,
            avc,
            picked,
            preferStream: s,
            preferFormat: f,
          ) ??
          _findAnyReadable(streams, avc, picked);
    }
    return _findCodecInFormat(
          streams,
          flv,
          avc,
          picked,
          preferStream: s,
          preferFormat: f,
        ) ??
        _findHlsFmp4(streams, avc, picked) ??
        _findAnyReadable(streams, avc, picked);
  }

  /// Switches an `flv` choice to `http_hls` `fmp4` with the same codec (and
  /// same quality when offered) so ExoPlayer and mpv can both use live
  /// acceleration. Non-`flv` choices stay unchanged; `null` when no matching
  /// `http_hls`/`fmp4` stream exists.
  static TvExoLiveChoice? resolveForLiveAccel(
    List<Stream> streams,
    TvExoLiveChoice choice,
  ) {
    if (streams.isEmpty) return null;
    final s = _index(streams.length, choice.stream);
    final formats = streams[s].format;
    if (formats.isEmpty) return null;
    final f = _index(formats.length, choice.format);
    final codecs = formats[f].codec;
    if (codecs.isEmpty) return null;
    final c = _index(codecs.length, choice.codec);
    final picked = codecs[c];
    if (formats[f].formatName != flv) {
      return (stream: s, format: f, codec: c);
    }
    return _findHlsFmp4(streams, picked.codecName, picked);
  }

  static TvExoLiveChoice? _findHlsFmp4(
    List<Stream> streams,
    String? codecName,
    CodecItem picked,
  ) {
    TvExoLiveChoice? any;
    for (final (i, stream) in streams.indexed) {
      if (stream.protocolName != hls) continue;
      for (final (j, format) in stream.format.indexed) {
        if (format.formatName != fmp4) continue;
        final match = _findInCodecs(format.codec, i, j, codecName, picked);
        if (match != null) {
          if (_sameQuality(format.codec[match.codec], picked)) return match;
          any ??= match;
        }
      }
    }
    return any;
  }

  static TvExoLiveChoice? _findCodecInFormat(
    List<Stream> streams,
    String formatName,
    String codecName,
    CodecItem picked, {
    int? preferStream,
    int? preferFormat,
  }) {
    if (preferStream != null && preferFormat != null) {
      final preferred = _findInCodecs(
        streams[preferStream].format[preferFormat].codec,
        preferStream,
        preferFormat,
        codecName,
        picked,
      );
      if (preferred != null) return preferred;
    }
    TvExoLiveChoice? any;
    for (final (i, stream) in streams.indexed) {
      for (final (j, format) in stream.format.indexed) {
        if (format.formatName != formatName) continue;
        if (i == preferStream && j == preferFormat) continue;
        final match = _findInCodecs(format.codec, i, j, codecName, picked);
        if (match != null) {
          if (_sameQuality(format.codec[match.codec], picked)) return match;
          any ??= match;
        }
      }
    }
    return any;
  }

  static TvExoLiveChoice? _findAnyReadable(
    List<Stream> streams,
    String codecName,
    CodecItem picked,
  ) {
    TvExoLiveChoice? any;
    for (final (i, stream) in streams.indexed) {
      for (final (j, format) in stream.format.indexed) {
        if (unreadable(format.formatName, codecName)) continue;
        final match = _findInCodecs(format.codec, i, j, codecName, picked);
        if (match != null) {
          if (_sameQuality(format.codec[match.codec], picked)) return match;
          any ??= match;
        }
      }
    }
    return any;
  }

  static TvExoLiveChoice? _findInCodecs(
    List<CodecItem> codecs,
    int stream,
    int format,
    String? codecName,
    CodecItem picked,
  ) {
    TvExoLiveChoice? any;
    for (final (k, codec) in codecs.indexed) {
      if (codec.codecName != codecName) continue;
      if (_sameQuality(codec, picked)) {
        return (stream: stream, format: format, codec: k);
      }
      any ??= (stream: stream, format: format, codec: k);
    }
    return any;
  }

  static int _index(int length, int index) =>
      index < 0 || index >= length ? 0 : index;

  static bool _sameQuality(CodecItem a, CodecItem b) =>
      a.currentQn.code == b.currentQn.code;
}
