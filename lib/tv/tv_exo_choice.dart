// Which player plays a video or a live room, ExoPlayer or mpv
// (docs/tv/PLAN.md, M20.4). The TV always gets ExoPlayer (M17.9). An Android
// phone or tablet gets what 播放器内核 says, ExoPlayer unless the user picked
// mpv (the user, 2026-12-05, `M20.3`). Elsewhere it's mpv, as upstream.
import 'dart:io' show Platform;

import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_support.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:flutter/foundation.dart';

/// What the rule knows about what a new player opens first. M20 reads none
/// of it; `M21`'s rules read it without changing the callers.
@immutable
class TvExoOpening {
  const TvExoOpening({
    this.live = false,
    this.file = false,
    this.stream,
    this.hdr,
  });

  final bool live;

  /// A downloaded video (离线缓存).
  final bool file;

  /// The video stream's codec, size and frame rate, where known.
  final TvExoStream? stream;

  /// `hdr10`, `hlg`, `dv` or `null` for SDR, where known.
  final String? hdr;
}

abstract final class TvExoChoice {
  static const String title = '播放器内核';
  static const String key = 'tvExoPlayerCore';
  static const String exo = 'exo';
  static const String mpv = 'mpv';

  /// The choices in 播放器内核's dialog, ExoPlayer first.
  static const List<(String, String)> values = [
    (exo, 'ExoPlayer'),
    (mpv, 'mpv'),
  ];

  /// Tests stand in for an Android phone with this.
  @visibleForTesting
  static bool? androidForTesting;

  static bool get _android =>
      androidForTesting ?? (!kIsWeb && Platform.isAndroid);

  /// Whether 播放器内核 is offered: Android phones and tablets. Media3 and
  /// the bridge are in the Android APK only, and the TV has no choice.
  static bool get offered => !TvPlatform.isTv && _android;

  /// What 播放器内核 says for the next player: always ExoPlayer on the TV,
  /// never off Android.
  static bool get setting {
    if (TvPlatform.isTv) return true;
    if (!_android) return false;
    try {
      return GStorage.setting.get(key, defaultValue: exo) != mpv;
    } catch (_) {
      // GStorage.setting may not be initialized in isolated widget tests.
      return true;
    }
  }

  /// The rule, read once for each player as it's made: whether it's
  /// ExoPlayer. In M20 it reads only the device and the setting.
  static bool forOpening(TvExoOpening opening) => setting;

  /// Whether the player is ExoPlayer: the current one where there is one,
  /// and otherwise what [setting] says for the next. For the checks that
  /// can run before a player exists, such as the header's (`M20.1`), and
  /// those inside a video, which follow the player it already has.
  static bool get active {
    if (TvPlatform.isTv) return true;
    if (!_android) return false;
    final player = PlPlayerController.instance?.videoPlayerController;
    return player != null ? player is TvExoPlayer : setting;
  }
}
