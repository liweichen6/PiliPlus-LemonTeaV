// What a pick in 画质, 解码格式 or 音量均衡 does under ExoPlayer
// (docs/tv/PLAN.md, M17.10), shared by the TV's HUD and the touch sheets
// (M20.6, the architecture review's `S22`; 音量均衡 since M20.14): upstream's
// choice of a quality or a codec, 仍要尝试's one try, and the words on a
// stream's row.
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_qualities.dart';
import 'package:PiliPlus/tv/tv_exo_settings.dart';
import 'package:PiliPlus/tv/tv_exo_support.dart';
import 'package:PiliPlus/utils/connectivity_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:collection/collection.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

abstract final class TvExoPicks {
  /// A greyed row that no decoder refused: upstream's reason.
  static const String memberHint = '标灰画质需要bilibili会员（已是会员？请关闭无痕模式）';

  /// Upstream's choice of a quality (`showSetVideoQa`'s row), saved as the
  /// default unless [once].
  static Future<void> videoQuality(
    VideoDetailController ctr,
    int quality, {
    bool once = false,
  }) async {
    final newQa = VideoQuality.fromCode(quality);
    final pl = ctr.plPlayerController;
    ctr
      ..plPlayerController.cacheVideoQa = once ? pl.cacheVideoQa : newQa.code
      ..currentVideoQa.value = newQa
      ..updatePlayer();
    SmartDialog.showToast(
      once ? '本次使用：${newQa.desc}' : '画质已切换为：${newQa.desc}',
    );
    if (!once && !pl.tempPlayerConf) {
      await GStorage.setting.put(
        await ConnectivityUtils.isWiFi
            ? SettingBoxKey.defaultVideoQa
            : SettingBoxKey.defaultVideoQaCellular,
        quality,
      );
    }
  }

  /// Upstream's choice of a codec (`showSetDecodeFormats`'s row); a toast
  /// for a codec upstream doesn't know.
  static void decodeFormat(VideoDetailController ctr, String? codecs) {
    final VideoDecodeFormatType format;
    try {
      format = VideoDecodeFormatType.fromString(codecs!);
    } catch (_) {
      SmartDialog.showToast('无法切换到 $codecs');
      return;
    }
    ctr
      ..currentDecodeFormats = format
      ..updatePlayer();
    SmartDialog.showToast('解码已切换为：${format.name}');
  }

  /// 音量均衡's choice of [value], kept for the next videos and applied to the
  /// playing one at once (`applyNormalization`). The toast says why when it
  /// does nothing there (`M19.7`, `N16`).
  static Future<void> normalization(TvExoPlayer exo, String value) async {
    await GStorage.setting.put(SettingBoxKey.audioNormalization, value);
    final TvExoNormalization? now = await exo.applyNormalization();
    final String? why = now == null
        ? null
        : TvExoNormalization.whyOff(
            value,
            now,
            measured: exo.measuredLoudness,
            live: exo.isLive,
          );
    SmartDialog.showToast(
      '音量均衡：${TvExoSettings.normalizationTitle(value)}'
      '${why == null ? '' : '（$why）'}',
    );
  }

  /// The stream a greyed quality's 仍要尝试 tries: with it on, the first
  /// codec a try is likely to play, in the preferred order, since the
  /// preferred one may have no decoder at all (`M19.16`, lead 7); else the
  /// preferred one, whose reason is shown.
  static TvExoStreamReport toTry(List<TvExoStreamReport> refused) =>
      (TvExoQualities.tryAnywayEnabled
          ? refused.firstWhereOrNull((s) => s.refusal!.tryable)
          : null) ??
      refused.first;

  /// Whether a refused [stream] can be tried once: else a toast says why
  /// it can't play.
  static bool canTry(TvExoStreamReport stream) {
    final TvExoRefusal? refusal = stream.refusal;
    if (refusal == null) return false;
    if (TvExoQualities.tryAnywayEnabled && refusal.canTry) return true;
    SmartDialog.showToast('无法播放：${refusal.short}');
    return false;
  }

  /// 仍要尝试's question and what it does.
  static String tryAnywayTitle(TvExoRefusal refusal) => '仍要尝试？${refusal.short}';
  static String tryAnywayDetail(TvExoRefusal refusal) =>
      '${refusal.detail}。${_tryOdds(refusal)}只试一次，失败时停在失败画面';

  /// What a try is likely to do (`M21.6`): unlikely to play where no
  /// decoder declares the stream, and maybe wrong to look at where the
  /// display doesn't report its HDR type. Nothing to add for a stream only
  /// past what its decoder declares.
  static String _tryOdds(TvExoRefusal refusal) => switch (refusal.kind) {
    'display' => '画面可能不正常。',
    'noDecoder' ||
    'dvProfile' ||
    'profile' when !refusal.tryable => '没有解码器声明支持，多半无法播放。',
    _ => '',
  };

  /// 仍要尝试 (M17.10, item 5): puts the refused [video] back into the list
  /// for one try past its decoder, and opens it.
  static void tryAnyway(VideoDetailController ctr, VideoItem video) {
    if (!TvExoQualities.restore(ctr.data, video)) return;
    final String? codecs = video.codecs;
    if (codecs != null) {
      try {
        ctr.currentDecodeFormats = VideoDecodeFormatType.fromString(codecs);
      } catch (_) {}
    }
    TvExoPlayer.tryAnywayNext = true;
    final newQa = VideoQuality.fromCode(video.id);
    ctr
      ..currentVideoQa.value = newQa
      ..updatePlayer();
    SmartDialog.showToast('尝试播放：${newQa.desc} ${TvExoCodec.name(codecs)}');
  }

  /// A codec row's detail: why it can't play, or its size and the decoder
  /// it plays on.
  static String? decodeSubtitle(TvExoStreamReport? r) {
    if (r == null) return null;
    if (r.refusal case final refusal?) return refusal.detail;
    final String? decoder = r.answer.decoder == null
        ? null
        : TvExoCodec.decoder(r.answer.decoder!);
    final String size = r.stream.size;
    final String plays = switch (r.answer.support) {
      'dolbyVision' => '杜比视界解码器 ${decoder ?? ''}'.trim(),
      'baseLayer' => '无杜比视界解码器，按 HLG 基础层由 ${decoder ?? 'HEVC 解码器'} 播放',
      _ => decoder ?? '',
    };
    return [size, plays].where((s) => s.isNotEmpty).join(' · ');
  }
}
