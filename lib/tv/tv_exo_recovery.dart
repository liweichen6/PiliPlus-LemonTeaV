// What a page offers ExoPlayer when it fails or its link runs out: a fresh
// play link (M17.11 review, M19.9), the link's deadline (M19.4), and
// 降低画质 on the failure screen (M17.10, item 6). The TV HUD builds one from
// its own lookups. A phone or tablet has no HUD, so `TvExoPlayer.hooks`
// falls back to [TvExoRecovery.page], which finds the page's controllers as
// the HUD does (docs/tv/PLAN.md, M20.4; `S21` in TV_PHONE_REVIEW.md).
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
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
    clearDanmaku: clearDanmaku,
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
      // (`M19.16`, lead 4), and its 解码格式, set just before the quality
      // (`M27.9`). Not once the page is at another episode, as on 重试 after
      // a fetch that 下集 came into: the page's are still the last one's.
      final PlPlayerController pl = ctr.plPlayerController;
      final int? playing = pl.cid == ctr.cid.value
          ? ctr.currentVideoQa.value?.code
          : null;
      final fresh = playing == null
          ? null
          : _FreshLink(ctr, playing, pl.cacheVideoQa);
      if (playing != null) pl.cacheVideoQa = playing;
      _fresh = fresh;
      try {
        await ctr.queryVideoUrl(fromReset: true);
      } finally {
        fresh?.restoreQuality();
        // The setting's order again, for the page's other uses of it.
        if (fresh?.order case final order?) ctr.preferCodecs = order;
        if (identical(_fresh, fresh)) _fresh = null;
      }
    };
  }

  /// The fresh link being fetched, for [codecs].
  static _FreshLink? _fresh;

  /// The hook in upstream's `_queryVideoUrl`, which reads 首选解码格式 for each
  /// link (`M27.9`): a fresh link asks for the 解码格式 that was playing, such
  /// as one picked for this video, then for the rest of [order], the
  /// setting's. Just [order] for any other query: another page's, one that
  /// follows a move to another episode ([TvExoPlayer.isStaleQuery]), which
  /// has the saved 画质 again too, and every one off ExoPlayer.
  static List<VideoDecodeFormatType> codecs(
    VideoDetailController page,
    List<VideoDecodeFormatType> order,
  ) {
    final fresh = _fresh;
    if (fresh == null || !identical(fresh.page, page)) return order;
    fresh.order = order;
    final player = page.plPlayerController.videoPlayerController;
    if (TvExoPlayer.refetchAutoplay(player) == null) {
      fresh.restoreQuality();
      return order;
    }
    return fresh.codecs(order);
  }

  /// The fresh link is there, and the page picks its stream next: by the
  /// 解码格式 it has now, which a pick during the request changed.
  static void answered() {
    final fresh = _fresh;
    final order = fresh?.order;
    if (fresh == null || order == null) return;
    fresh.page.preferCodecs = fresh.codecs(order);
  }

  // ---- The failure screen's own look (M27.9) ----

  /// Upstream draws the danmaku over the video and only pauses them when it
  /// stops, so they stood still over the failure screen. Paused first here:
  /// a canvas cleared as it runs draws that with its next frame, which a
  /// pause then keeps from coming. They run again once the video plays.
  void clearDanmaku() => player()?.danmakuController
    ?..pause()
    ..clear();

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

/// A fresh link on its way: its page, the 画质 it plays and the saved one, and
/// the setting's 解码格式 order, once the query has read it.
class _FreshLink {
  _FreshLink(this.page, this.playing, this.saved);

  final VideoDetailController page;
  final int playing;
  final int? saved;
  List<VideoDecodeFormatType>? order;

  /// The page's 解码格式, then the rest of [order].
  List<VideoDecodeFormatType> codecs(List<VideoDecodeFormatType> order) {
    final codec = page.currentDecodeFormats;
    return [codec, ...order.where((c) => c != codec)];
  }

  /// The saved 画质 again, unless a pick saved another meanwhile.
  void restoreQuality() {
    final pl = page.plPlayerController;
    if (pl.cacheVideoQa == playing) pl.cacheVideoQa = saved;
  }
}
