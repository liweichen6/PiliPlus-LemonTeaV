// Words the HUD shows on ExoPlayer (docs/tv/PLAN.md, M17.10), apart from
// the HUD so tests can read them: the quality label, 音质's rows, 播放信息
// and 切换路线's rows and headings.
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_settings.dart';
import 'package:PiliPlus/tv/tv_exo_support.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/storage_pref.dart';

abstract final class TvExoHudText {
  static final RegExp _nominalQualityPattern = RegExp(
    r'^(\d+)P(\d+)?$',
    caseSensitive: false,
  );

  /// "原画 · 1080P60": the server's quality name, then the decoded size
  /// (smaller side, so vertical 1080×1920 reads 1080P, M27.10) and frame
  /// rate once the first frame is out (M17.7, decided).
  ///
  /// Nominal `NP[fps]` labels suppress the redundant decoded suffix when the
  /// height matches within 2.5% (e.g. `1078` for `1080`) and the fps matches
  /// within 1.5 (when `name` specifies an fps; without an fps, only when no
  /// fps is reported).
  static String qualityLabel(String name, TvExoFacts? facts) {
    if (facts == null || facts.firstFrameMs == null) return name;
    final h = facts.height;
    if (h == null || h <= 0) return name;
    final w = facts.width;
    final p = (w != null && w > 0 && w < h) ? w : h;
    final fps = facts.measuredFps ?? facts.frameRate;
    final rate = fps == null || fps <= 0 ? '' : '${fps.round()}';
    final decoded = '${p}P$rate';
    final Match? match = _nominalQualityPattern.firstMatch(name);
    if (match != null) {
      final int nominalP = int.parse(match.group(1)!);
      final int? nominalFps = match.group(2) != null
          ? int.parse(match.group(2)!)
          : null;
      final bool heightMatches =
          (p - nominalP).abs() <= (nominalP * 0.025).round();
      if (heightMatches) {
        if (nominalFps != null) {
          if (fps == null || fps <= 0 || (fps - nominalFps).abs() <= 1.5) {
            return name;
          }
        } else if (rate.isEmpty) {
          return name;
        }
      }
    }
    return decoded == name ? name : '$name · $decoded';
  }

  /// What happens to an audio stream: the bridge's [support], or by its
  /// codec when the bridge didn't answer.
  static String audioPlays(String? codecs, String? support) {
    final encoded = const {
      'ec-3',
      'ac-3',
      'ac-4',
    }.contains(codecs?.split('.').first.toLowerCase());
    return switch (support ?? (encoded ? 'passthrough' : 'decode')) {
      'passthrough' => '直通${TvPlatform.deviceWord}音频输出，不解码，不做音量均衡',
      'decode' => '${TvPlatform.deviceWord}解码，做音量均衡',
      _ => '此设备无法播放',
    };
  }

  /// 音量均衡's entry in the player: the setting, or that a sound passed
  /// through undecoded isn't adjusted.
  static String normalizationEntry(TvExoFacts facts) => facts.audioPassthrough
      ? '直通不调整'
      : TvExoSettings.normalizationTitle(Pref.audioNormalization);

  /// Why that entry has nothing to pick on a sound passed through.
  static String passthroughNote(TvExoFacts facts) =>
      '当前音轨（${facts.audioCodecs ?? facts.audioMime}）'
      '直通到${TvPlatform.deviceWord}的音频输出，不做音量均衡';

  /// 播放信息's 音量均衡: what is done to the sound, not the setting's name
  /// alone, since 标准 and 高动态 do nothing for a video Bilibili sent no
  /// measured loudness for (`M20.11`). The gain is the one sent, and shows
  /// once the audio format is known: until then the sound may still turn out
  /// to be passed through.
  static String normalization(TvExoFacts facts) {
    if (facts.live) return '直播不做均衡';
    if (facts.audioPassthrough) return '直通，不调整';
    final now = facts.normalization;
    if (now == null) return '—'; // Nothing opened yet.
    final String title = TvExoSettings.normalizationTitle(now.setting);
    final String? why = TvExoNormalization.whyOff(
      now.setting,
      now.sent,
      measured: now.measured,
    );
    return switch (now.sent) {
      _ when why != null => '$title · $why',
      _ when facts.audioMime == null => title,
      TvExoNormalization(:final gainDb?) => '$title · 调整 ${_decibels(gainDb)}',
      TvExoNormalization(mode: 'dynamic') => '$title · 随播放调整',
      _ => title,
    };
  }

  /// "+5.4 dB", "-4.6 dB", and "0 dB" for what rounds to none.
  static String _decibels(double db) {
    final String text = db.abs().toStringAsFixed(1);
    if (text == '0.0') return '0 dB';
    return '${db < 0 ? '-' : '+'}$text dB';
  }

  /// The rows of 播放信息 from [facts]; [origin] is the CDN host behind the
  /// thread ripper's loopback proxy, when known.
  static List<(String, String)> infoRows(
    TvExoFacts facts, {
    String? origin,
  }) {
    String or(String? v) => v == null || v.isEmpty ? '—' : v;
    final String size = facts.width != null && facts.height != null
        ? '${facts.width}×${facts.height}'
        : '—';
    final String rate = [
      if (facts.frameRate case final f?) '标称 ${f.toStringAsFixed(2)}',
      if (facts.measuredFps case final m?) '实测 ${m.toStringAsFixed(1)}',
    ].join(' · ');
    final String hdr = switch (facts.hdr) {
      'dolbyVision' =>
        '杜比视界${facts.dolbyVisionProfile == null ? '' : ' Profile ${facts.dolbyVisionProfile}'}',
      'hdr10' => 'HDR10 (PQ)',
      'hlg' => facts.videoMime == 'video/dolby-vision' ? 'HLG（杜比视界基础层）' : 'HLG',
      'sdr' => 'SDR',
      _ => '—',
    };
    final String audio = [
      or(facts.audioCodecs ?? facts.audioMime),
      if (facts.sampleRate case final r?) '$r Hz',
      if (facts.channels case final c?) '$c 声道',
    ].join(' · ');
    final String container = facts.live
        ? (facts.hls ? '直播 HLS' : '直播 FLV')
        : 'DASH（视频与音频分轨）';
    return [
      ('视频编码', or(TvExoCodec.describe(facts.videoCodecs ?? facts.videoMime))),
      ('分辨率', size),
      ('帧率', or(rate)),
      ('HDR', hdr),
      ('视频解码器', or(facts.videoDecoder)),
      ('丢帧', '${facts.dropped}'),
      (
        '音频',
        audio,
      ),
      (
        '音频解码',
        facts.audioPassthrough
            ? '直通${TvPlatform.deviceWord}音频输出（不解码）'
            : or(facts.audioDecoder),
      ),
      ('音量均衡', normalization(facts)),
      ('首帧', facts.firstFrameMs == null ? '—' : '${facts.firstFrameMs} ms'),
      ('封装', container),
      (
        '服务器',
        // The thread ripper's loopback proxy: name the CDN behind it.
        facts.host == '127.0.0.1' && origin != null && origin.isNotEmpty
            ? '$origin（经多线程加速）'
            : or(facts.host),
      ),
    ];
  }

  /// A route's label on ExoPlayer: the codec, the quality and the host.
  /// FLV with HEVC has no row there (`N2`, M19.13).
  static String routeLabel({
    required String? codecName,
    required String quality,
    required String host,
  }) {
    final String codec = switch (codecName) {
      'avc' => 'AVC',
      'hevc' => 'HEVC',
      'av1' => 'AV1',
      final c? => c,
      null => '?',
    };
    return '$codec · $quality · $host';
  }

  /// A section's heading: protocol and container, readable.
  static String routeHeader(String? protocol, String? format) {
    final String container = switch (format) {
      'flv' => 'FLV',
      'ts' => 'HLS TS',
      'fmp4' => 'HLS fMP4',
      final f? => f,
      null => '?',
    };
    return '$container（${protocol ?? '?'} · ${format ?? '?'}）';
  }
}
