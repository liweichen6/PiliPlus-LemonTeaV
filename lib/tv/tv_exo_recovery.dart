// What a page offers ExoPlayer when it fails or its link runs out: a fresh
// play link (M17.11 review, M19.9), the link's deadline (M19.4), and
// 降低画质 on the failure screen (M17.10, item 6). The TV HUD builds one from
// its own lookups. A phone or tablet has no HUD, so `TvExoPlayer.hooks`
// falls back to [TvExoRecovery.page], which finds the page's controllers as
// the HUD does (docs/tv/PLAN.md, M20.4; `S21` in TV_PHONE_REVIEW.md).
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/pages/live_room/controller.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_qualities.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

class TvExoRecovery {
  const TvExoRecovery({
    required this.player,
    required this.video,
    required this.live,
    required this.lowerHere,
  });

  /// The page that plays now, found by the player's owner's tag, as the
  /// HUD finds it. 降低画质 is offered wherever the failure screen is.
  factory TvExoRecovery.page() => const TvExoRecovery(
    player: _pagePlayer,
    video: _pageVideo,
    live: _pageLive,
    lowerHere: _always,
  );

  /// The page's player.
  final PlPlayerController? Function() player;

  /// The video page's controller, or `null`.
  final VideoDetailController? Function() video;

  /// The live room's controller, or `null` outside a live room.
  final LiveRoomController? Function() live;

  /// Whether 降低画质 can be offered now. The TV's HUD offers it only in
  /// fullscreen, where Down plays it (`M19.16`, lead 6).
  final bool Function() lowerHere;

  TvExoHudHooks get hooks => TvExoHudHooks(
    lowerQuality: lowerQuality,
    refetch: refetch,
    linkDeadline: linkDeadline,
  );

  static PlPlayerController? _pagePlayer() => PlPlayerController.instance;

  static VideoDetailController? _pageVideo() {
    final tag = PlPlayerController.playOwner?.tag;
    if (tag != null && Get.isRegistered<VideoDetailController>(tag: tag)) {
      return Get.find<VideoDetailController>(tag: tag);
    }
    return null;
  }

  static LiveRoomController? _pageLive() {
    if (!(PlPlayerController.instance?.isLive ?? false)) return null;
    final tag = PlPlayerController.playOwner?.tag;
    if (tag != null && Get.isRegistered<LiveRoomController>(tag: tag)) {
      return Get.find<LiveRoomController>(tag: tag);
    }
    return null;
  }

  static bool _always() => true;

  bool get _isVideo => !(player()?.isLive ?? false);

  // ---- A fresh play link (M17.11 review) ----

  /// 重载视频's path for the player: a fresh play link for this video,
  /// reopened at the position. In a live room, upstream's 刷新 (a fresh link
  /// at the same quality and route), which the player uses only for a retry
  /// on its failure screen (`M19.2`, lead 14). `null` for a local file.
  Future<void> Function()? refetch() {
    if (!_isVideo) return live()?.queryLiveUrl;
    final VideoDetailController? ctr = video();
    if (ctr == null || ctr.isFileSource) return null;
    return () async {
      // The fresh link keeps the quality that was playing, such as
      // 降低画质's, which upstream's pick by the saved one would undo
      // (`M19.16`, lead 4).
      final PlPlayerController pl = ctr.plPlayerController;
      final int? saved = pl.cacheVideoQa;
      final int? playing = ctr.currentVideoQa.value?.code;
      if (playing != null) pl.cacheVideoQa = playing;
      try {
        await ctr.queryVideoUrl(fromReset: true);
      } finally {
        // Unless a 画质 pick saved another meanwhile.
        if (pl.cacheVideoQa == playing) pl.cacheVideoQa = saved;
      }
    };
  }

  /// When the video's play link stops working: the `deadline` of the
  /// stream the page picked, as the play-URL API gave it (M19.4). `null` in
  /// a live room, for a local file, or before the page has a stream.
  DateTime? linkDeadline() {
    if (!_isVideo) return null;
    final VideoDetailController? ctr = video();
    if (ctr == null || ctr.isFileSource) return null;
    try {
      return TvExoPlayer.deadlineOf(ctr.firstVideo.baseUrl);
    } catch (_) {
      return null; // `firstVideo` isn't set yet.
    }
  }

  /// The CDN host of the video being played, as the play-URL API gave it,
  /// for 播放信息 (the thread ripper's proxy hides it); `null` in a live
  /// room or before the page has a stream.
  String? originHost() {
    if (!_isVideo) return null;
    try {
      final String? url = video()?.firstVideo.baseUrl;
      return url == null ? null : Uri.tryParse(url)?.host;
    } catch (_) {
      return null; // `firstVideo` isn't set yet.
    }
  }

  // ---- 降低画质 on the failure screen (M17.10, item 6) ----

  /// The page's play URL, or `null` until the first one arrives: its
  /// `late data` throws before that (`F13`, `V32`).
  static PlayUrlModel? _playUrlOf(VideoDetailController ctr) {
    try {
      return ctr.data;
    } catch (_) {
      return null;
    }
  }

  /// The next quality below the current one that can play, and how to play
  /// it once; `null` when there's none or the player hasn't failed.
  ({String label, VoidCallback run})? lowerQuality() {
    final exo = player()?.videoPlayerController;
    if (exo is! TvExoPlayer || exo.failed.value == null) return null;
    if (!lowerHere()) return null;
    if (_isVideo) {
      final VideoDetailController? ctr = video();
      final int? current = ctr?.currentVideoQa.value?.code;
      final PlayUrlModel? data = ctr == null ? null : _playUrlOf(ctr);
      final List<VideoItem>? videos = data?.dash?.video;
      if (ctr == null || current == null || videos == null) return null;
      final TvExoQualityReport? report = TvExoQualities.reportOf(data!);
      final List<int> lower =
          videos.availableVideoQualities
              .where((q) => q < current && !(report?.refused(q) ?? false))
              .toList()
            ..sort((a, b) => b.compareTo(a));
      if (lower.isEmpty) return null;
      final int q = lower.first;
      return (
        label: report?.nameOf(q) ?? VideoQuality.fromCode(q).desc,
        // Upstream's choice of a quality, this once (as the HUD's 画质).
        run: () {
          final newQa = VideoQuality.fromCode(q);
          ctr
            ..currentVideoQa.value = newQa
            ..updatePlayer();
          SmartDialog.showToast('本次使用：${newQa.desc}');
        },
      );
    }
    final LiveRoomController? liveCtr = live();
    final int? current = liveCtr?.currentQn.value?.code;
    if (liveCtr == null || current == null) return null;
    final List<LiveQuality> lower =
        liveCtr.acceptQnList.where((qn) => qn.code < current).toList()
          ..sort((a, b) => b.code.compareTo(a.code));
    if (lower.isEmpty) return null;
    final LiveQuality qn = lower.first;
    return (
      label: qn.desc,
      run: () {
        liveCtr.changeQn(qn);
        SmartDialog.showToast('本次使用：${qn.desc}');
      },
    );
  }
}
