// 截图 under ExoPlayer on a phone or tablet (docs/tv/PLAN.md, M20.15): asks
// the bridge for the video's picture, and has the words for when there is
// none. `TvExoShot.kt` is the Kotlin side; `TvExoPlayer.screenshot` calls
// this, and upstream's own 截图 does the rest: the preview and the save.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

abstract final class TvExoShot {
  /// The video's picture as shown on the layer, or `why` there's none. It
  /// never throws: upstream's 截图 would wait on one forever.
  static Future<({ui.Image? image, String? why})> take() async {
    try {
      final Map? answer = await TvExoPlayer.channel.invokeMethod('screenshot');
      return switch (answer?['file']) {
        final String file => (image: await _read(File(file)), why: null),
        _ => (image: null, why: '${answer?['why'] ?? 'failed'}'),
      };
    } catch (_) {
      return (image: null, why: 'failed');
    }
  }

  /// The PNG the bridge wrote, which goes once it's read.
  static Future<ui.Image> _read(File file) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromFilePath(file.path);
      final codec = await ui.instantiateImageCodecFromBuffer(buffer);
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } finally {
      file.delete().ignore();
    }
  }

  /// A frame later, so that it's the last word. Upstream's 截图中 must be on
  /// screen first: a toast that takes the place of one not drawn yet is lost,
  /// and the answer can be there at once. Upstream's own 截图失败 goes before.
  static void toast(String text) => unawaited(
    WidgetsBinding.instance.endOfFrame.then((_) => SmartDialog.showToast(text)),
  );

  /// What the user reads for each `why`: the bridge's and [TvExoPlayer]'s.
  static String text(String why) => switch (why) {
    'hdr' => _colors('HDR '),
    'dolbyVision' => _colors('杜比视界'),
    'soundOnly' => '听视频时没有画面，无法截图',
    'fetching' => '正在刷新链接，画面恢复后再截图',
    'stopped' => '播放已停止，没有画面可截图',
    'noPicture' => '画面还没出来，请稍后再截图',
    'changed' => '视频已切换，请重新截图',
    'busy' => '上一张截图还没完成，请稍后再试',
    'late' => '截图超时，请重试',
    'memory' => '内存不足，截图失败',
    'notWritten' => '截图写入失败，请检查存储空间',
    _ => '截图失败',
  };

  static String _colors(String kind) =>
      '$kind画面的颜色会截不准，暂不支持截图；换成 1080P 等 SDR 画质后可以截图';
}
