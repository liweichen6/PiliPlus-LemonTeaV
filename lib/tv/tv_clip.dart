// 动态截图 in MP4 on a phone or tablet (docs/tv/PLAN.md, M20.16): which 画质
// can be a clip and why the rest can't, and the clip itself, which the bridge
// makes. `TvClipBridge.kt` is the Kotlin side, `tv_clip_dialog.dart` the
// dialog. It reads the video by itself, so it's the same under both players.
import 'dart:async';
import 'dart:io' show Platform;

import 'package:PiliPlus/http/browser_ua.dart';
import 'package:PiliPlus/http/constants.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/services/thread_ripper/ripper_player.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_qualities.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/video_utils.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';

/// Output format picked in 动态截图.
enum TvClipKind {
  webp('WebP'),
  mp4('MP4'),
  motion('动态照片');

  const TvClipKind(this.label);

  final String label;
}

/// What a 画质's clip is: from which stream, in which codec and about how
/// large, or [why] there's none.
class TvClipQuality {
  const TvClipQuality(
    this.id,
    this.stream, {
    this.codec = '',
    this.bytesPerSecond = 0,
    this.why,
    this.facts = const {},
  });

  final int id;
  final VideoItem stream;
  final String codec;
  final int bytesPerSecond;
  final String? why;
  final Map facts;

  bool get hdr => TvClip.isHdr(id);

  /// Whether a clip of [seconds] can be written: an MP4 of Android's holds
  /// 4 GB, a quarter of an hour of 4K at 60 fps, and the size is a guess.
  bool fits(double seconds) => bytesPerSecond * seconds < 3.6e9;

  /// `1920×1080 60 帧 · H.264 · 约 15 MB` for a clip of [seconds].
  String describe(double seconds) {
    final fps = TvExoQualities.frameRate(stream.frameRate)?.round();
    final mb = bytesPerSecond * seconds / 1e6;
    return '${stream.width}×${stream.height}${fps == null ? '' : ' $fps 帧'}'
        ' · $codec${hdr ? ' HDR' : ''}'
        ' · 约 ${mb < 10 ? mb.toStringAsFixed(1) : mb.round()} MB';
  }
}

/// A clip that's made: its [file] in the cache, or [why] there's none.
typedef TvClipResult = ({String? file, String? why, Map facts});

/// A thread-ripper loopback session (or direct fallback) for WebP 动态截图
/// (docs/tv/PLAN.md, M20.23).
class TvClipWebpSession {
  TvClipWebpSession({
    required this.url,
    required this.fallbackUrl,
    required this.viaRipper,
    this._session,
  });

  final String url;
  final String fallbackUrl;
  final bool viaRipper;
  RipperPlayer? _session;

  /// Ends the underlying thread-ripper session, if any. Safe to call twice.
  void close() {
    _session?.close();
    _session = null;
  }
}

abstract final class TvClip {
  static const channel = MethodChannel('com.example.piliplus/tv_clip');

  static bool isHdr(int quality) => const {
    TvExoQualities.hdr,
    TvExoQualities.dolbyVision,
    TvExoQualities.hdrVivid,
  }.contains(quality);

  /// Each 画质 of [data] with what its clip would be. A 画质 comes in up to
  /// three codecs, and the first one that the phone takes makes the clip:
  /// the one that's [watched], then the ones that are the lightest to decode.
  /// Throws a [PlatformException] when the phone doesn't say.
  static Future<Map<int, TvClipQuality>> qualities(
    PlayUrlModel data,
    VideoDecodeFormatType watched,
  ) async {
    int rank(VideoItem v) => switch (v.codecs ?? '') {
      final c when watched.codes.any(c.startsWith) => 0,
      final c when c.startsWith('avc') => 1,
      final c when c.startsWith('hev') || c.startsWith('hvc') => 2,
      final c when c.startsWith('av01') => 3,
      _ => 4,
    };
    final streams = [...?data.dash?.video];
    final answers =
        await TvExoPlayer.codecQuery<List>('supports', [
          for (final v in streams)
            <String, Object?>{
              'codecs': v.codecs,
              'width': v.width,
              'height': v.height,
              'frameRate': TvExoQualities.frameRate(v.frameRate),
              'bitRate': v.bandWidth,
              'hdr': isHdr(v.id),
            },
        ], channel) ??
        const [];
    final result = <int, TvClipQuality>{};
    final ranks = <int, int>{};
    for (final (i, v) in streams.indexed) {
      final answer = answers.elementAtOrNull(i) as Map? ?? const {};
      final quality = TvClipQuality(
        v.id,
        v,
        codec: '${answer['codec'] ?? ''}',
        bytesPerSecond: (answer['bytesPerSecond'] as num?)?.toInt() ?? 0,
        why: answer.isEmpty ? 'failed' : answer['why'] as String?,
        facts: answer,
      );
      // One that works before one that doesn't, and then by the codec.
      final r = rank(v) + (quality.why == null ? 0 : 10);
      if (r < (ranks[v.id] ?? 100)) {
        ranks[v.id] = r;
        result[v.id] = quality;
      }
    }
    return result;
  }

  /// The 画质 that the dialog opens with: the [watched] one, else the next
  /// one below that can be a clip, else any.
  static TvClipQuality? pick(Map<int, TvClipQuality> all, int? watched) {
    final able = all.values.where((q) => q.why == null).toList()
      ..sort((a, b) => b.id.compareTo(a.id));
    if (watched == null) return able.firstOrNull;
    return able.where((q) => q.id <= watched).firstOrNull ?? able.lastOrNull;
  }

  /// The best of Bilibili's AAC tracks, which every phone and app plays.
  /// FLAC and 杜比全景声 aren't taken: the clip has the same sound in AAC.
  static AudioItem? sound(PlayUrlModel data) {
    final aac = [
      ...?data.dash?.audio,
    ].where((a) => a.codecs?.startsWith('mp4a') ?? false).toList();
    if (aac.isEmpty) return null;
    return aac.reduce(
      (a, b) => (b.bandWidth ?? 0) > (a.bandWidth ?? 0) ? b : a,
    );
  }

  /// Whether WebP `动态截图` (`mpv -o`) may enable hardware decoding. Android's
  /// headless `mpv -o` has no surface, causing `h264_mediacodec: Both surface
  /// and native_window are NULL`, so Android always decodes in software.
  static bool webpEnableHa(
    bool enableHa, {
    @visibleForTesting bool? isAndroid,
  }) => !(isAndroid ?? Platform.isAndroid) && enableHa;

  /// Opens an isolated thread-ripper session for WebP 动态截图 when [ripper]
  /// and [Pref.threadRipperEnabled] are on, mirroring [make]. Falls back to
  /// the direct CDN URL (and closes the unused session) when disabled or when
  /// the ripper returns null or the same URL.
  static Future<TvClipWebpSession> openWebpSession(
    VideoItem video, {
    required bool ripper,
    @visibleForTesting RipperPlayer Function()? ripperFactory,
  }) async {
    final candidates = video.playUrls.toList();
    final directUrl = VideoUtils.getCdnUrl(candidates);
    if (!ripper || !Pref.threadRipperEnabled) {
      return TvClipWebpSession(
        url: directUrl,
        fallbackUrl: directUrl,
        viaRipper: false,
      );
    }
    final session = (ripperFactory ?? RipperPlayer.new)();
    try {
      final links = await session.open(
        enabled: true,
        video: directUrl,
        videoCandidates: candidates,
      );
      if (links != null && links.video != directUrl) {
        return TvClipWebpSession(
          url: links.video,
          fallbackUrl: directUrl,
          viaRipper: true,
          session: session,
        );
      }
      session.close();
      return TvClipWebpSession(
        url: directUrl,
        fallbackUrl: directUrl,
        viaRipper: false,
      );
    } catch (_) {
      session.close();
      return TvClipWebpSession(
        url: directUrl,
        fallbackUrl: directUrl,
        viaRipper: false,
      );
    }
  }

  /// Makes a clip of [quality] from [startMs] to [endMs], and gives its file,
  /// which the caller deletes. [progress] goes from 0 to 1.
  ///
  /// It reads through a thread ripper session of its own when [ripper] is on:
  /// under the player's id it would take the player's session away. The
  /// session ends with the clip, however it ends. When it can't read through
  /// the session, it reads the links themselves, once.
  static Future<TvClipResult> make({
    required TvClipQuality quality,
    required AudioItem? sound,
    required int startMs,
    required int endMs,
    required bool ripper,
    bool motion = false,
    ValueChanged<double>? progress,
  }) async {
    final session = RipperPlayer();
    _cancelled = false;
    channel.setMethodCallHandler((call) async {
      if (call.method == 'progress') {
        progress?.call((call.arguments as num).toDouble());
      }
    });
    try {
      final v = quality.stream;
      final video = VideoUtils.getCdnUrl(v.playUrls);
      final audio = sound == null
          ? null
          : VideoUtils.getCdnUrl(sound.playUrls, isAudio: true);
      final links = await session.open(
        enabled: ripper && Pref.threadRipperEnabled,
        video: video,
        audio: audio,
        videoCandidates: v.playUrls.toList(),
        audioCandidates: sound?.playUrls.toList(),
      );
      Future<TvClipResult> start(String video, String? audio) async {
        if (_cancelled) return (file: null, why: 'cancelled', facts: const {});
        final answer = await channel.invokeMapMethod<String, Object?>('start', {
          'video': video,
          'audio': audio,
          'headers': {
            'user-agent': BrowserUa.pc,
            'referer': HttpString.baseUrl,
          },
          'codecs': v.codecs,
          'frameRate': TvExoQualities.frameRate(v.frameRate),
          'bitRate': v.bandWidth,
          'startMs': startMs,
          'endMs': endMs,
          'motion': motion,
          if (motion && quality.hdr) 'requireHdr': true,
        });
        return (
          file: answer?['file'] as String?,
          why: answer?['file'] == null ? '${answer?['why'] ?? 'failed'}' : null,
          facts: answer ?? const {},
        );
      }

      final own = links != null && links.video != video;
      final first = await start(links?.video ?? video, links?.audio ?? audio);
      if (!own || first.why != 'network' && first.why != 'link') return first;
      session.close();
      return await start(video, audio);
    } on PlatformException catch (e) {
      return (file: null, why: 'failed', facts: {'detail': e.message});
    } finally {
      session.close();
      channel.setMethodCallHandler(null);
    }
  }

  static bool _cancelled = false;

  /// Ends the clip that's being made; [make] answers `cancelled` at once.
  static void cancel() {
    _cancelled = true;
    channel.invokeMethod<void>('cancel').ignore();
  }

  /// The time of the frame that ExoPlayer has on the screen, so that the clip
  /// begins with it, near [positionMs]; null under mpv, whose position is the
  /// frame's own time.
  static Future<int?> shownMs(int positionMs) async {
    try {
      final ms = await TvExoPlayer.channel.invokeMethod<int>('shownMs');
      return ms != null && (ms - positionMs).abs() < 1000 ? ms : null;
    } catch (_) {
      return null;
    }
  }

  /// In a few words, beside a 画质 that can't be a clip.
  static String brief(TvClipQuality q) => switch (q.why) {
    'dolbyVision' => '颜色会转错',
    'tenBit' => '10 位 SDR 转不了 H.264',
    'decoder' => '手机解不了',
    'hdrEncoder' => '手机没有 HDR 编码器',
    'size' => '超出 ${_size(q.facts)}',
    _ => '手机转不了',
  };

  static String _size(Map facts) =>
      '${facts['codec'] ?? ''} 编码器的 '
      '${facts['maxWidth'] ?? '?'}×${facts['maxHeight'] ?? '?'}';

  /// What the user reads for each `why` of the bridge.
  static String text(String? why, [Map facts = const {}]) => switch (why) {
    'cancelled' => '已取消动态截图',
    'busy' => '上一个动态截图还没结束，请稍后再试',
    'hung' => '系统的媒体服务没有响应，请重启手机后再试',
    'stuck' => '编解码器没有响应，已停止；请重试，或换低一档画质',
    'network' => '网络出错，动态截图没有完成',
    'link' => '播放链接已失效，请重新打开视频后再试',
    'dolbyVision' => '这个杜比视界画面的颜色会转错，请换其他画质',
    'tenBit' => '10 位 SDR 画面转不了 H.264，请换其他画质',
    'decoder' => '手机解码这一画质时出错，请换低一档画质',
    'encoder' => '手机编码这一画质时出错，请换低一档画质',
    'hdrEncoder' => '手机没有 HDR 编码器，请换 1080P 等 SDR 画质',
    'hdrCover' => '无法保留动态照片的 HDR 封面，请改存 MP4',
    'hdrVideo' => '无法确认动态照片的视频保留了 HDR，已停止保存',
    'size' => '画面超出 ${_size(facts)}，请换低一档画质',
    'resource' => '手机的编解码器不够用，请换低一档画质',
    'memory' => '内存不足，请换低一档画质',
    'storage' => '存储空间不足，请截短一些，或换低一档画质',
    'notWritten' => '文件写入失败，请检查存储空间',
    'empty' => '这段时间里没有画面，请重新选择',
    _ => '转码出错，请重试，或换其他画质',
  };
}
