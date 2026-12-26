// What a page offers ExoPlayer when it fails or its link runs out: a fresh
// play link (M17.11 review, M19.9), the link's deadline (M19.4), and
// 降低画质 on the failure screen (M17.10, item 6). The TV HUD builds one from
// its own lookups. A phone or tablet has no HUD, so `TvExoPlayer.hooks`
// falls back to [TvExoRecovery.page], which finds the page's controllers as
// the HUD does (docs/tv/PLAN.md, M20.4; `S21` in TV_PHONE_REVIEW.md).
import 'dart:async' show unawaited;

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
    if (!_isVideo) {
      final LiveRoomController? room = live();
      if (room == null) return null;
      return () => _fetch(
        _FreshRoom(room, room.currentQn.value),
        room.queryLiveUrl,
        room.playerInit,
      );
    }
    final VideoDetailController? ctr = video();
    if (ctr == null || ctr.isFileSource) return null;
    return () {
      // On 重试 after a fetch that 下集 came into and that failed, the page is
      // at another episode, and this is that one's first query: it brings
      // where it was left, its SponsorBlock and a 番剧's skips.
      final before = playUrlOf(ctr);
      return _fetch(
        _FreshVideo(ctr, before),
        () => ctr.queryVideoUrl(fromReset: before != null),
        () => ctr.playerInit(
          autoplay: TvExoPlayer.refetchAutoplay(
            ctr.plPlayerController.videoPlayerController,
          ),
        ),
      );
    };
  }

  /// The fresh link being fetched, for upstream's hooks below.
  static _FreshLink? _fresh;

  static _FreshLink? _freshOf(Object page) =>
      identical(_fresh?.page, page) ? _fresh : null;

  static Future<void> _fetch(
    _FreshLink fresh,
    Future<void> Function() query,
    Future<void>? Function() reopen,
  ) async {
    _fresh = fresh;
    try {
      await query();
    } finally {
      fresh.restore();
      if (identical(_fresh, fresh)) _fresh = null;
    }
    if (!fresh.answered || fresh.gone) return;
    final page = fresh.page;
    if (page is VideoDetailController && playUrlOf(page) == null) {
      // 下集 while the fresh link opened: the page's query was still out, so
      // upstream asked for nothing.
      unawaited(fresh.pl.pause());
      unawaited(page.queryVideoUrl());
    } else if (fresh.again) {
      // Picked while the fresh link opened, which upstream does once at a
      // time.
      await reopen();
    }
  }

  /// The hook at the top of upstream's `playerInit`, a video page's and a
  /// live room's (`M27.9`): whether [page]'s open waits for the fresh link
  /// on its way. Until its query answers, an open is of the dead link, by a
  /// pick in 画质, 解码格式, 音质 or 切换路线, or by 听视频: the fresh link
  /// opens with it, where and as the user left the video, and a query that
  /// fails ends on the failure screen. False for the fresh link's own open,
  /// unless [page] is gone or under another that has the player by then, and
  /// always under mpv. A page the user comes back to says in [autoplay]
  /// whether it played.
  static bool holdsOpen(GetxController page, {bool? autoplay}) {
    final fresh = _freshOf(page);
    if (fresh == null) {
      return page is VideoDetailController && _asksAnew(page, autoplay);
    }
    if (fresh.gone) return true;
    final player = fresh.pl.videoPlayerController;
    if (!fresh.answered) {
      if (!TvExoPlayer.isFetching(player)) return false;
    } else if (!fresh.opening) {
      fresh.opening = true;
      return false;
    } else {
      fresh.again = true;
    }
    TvExoPlayer.tryAnywayNext = false;
    // `updatePlayer` cleared the spinner's flag for the open it expects.
    fresh.pl.isBuffering.value = player?.state.buffering ?? false;
    fresh.held();
    // Leaving the page paused it.
    if (autoplay ?? false) unawaited(fresh.pl.play());
    return true;
  }

  /// Whether [page] is on the failure screen with no play link but the last
  /// episode's, as when 下集 came into a fetch that failed. Then a pick from
  /// that one's list is a 重试, or waits for the query under way, and coming
  /// back to the page changes nothing.
  static bool _asksAnew(VideoDetailController page, bool? autoplay) {
    final pl = page.plPlayerController;
    final player = pl.videoPlayerController;
    if (player is! TvExoPlayer || player.failed.value == null) return false;
    if (playUrlOf(page) != null) return false;
    TvExoPlayer.tryAnywayNext = false;
    page.videoState.value = true;
    if (!page.isQuerying && (autoplay ?? true)) unawaited(pl.play());
    return true;
  }

  /// The hook in upstream's `playerInit` (`F4`, M19.9): whether [page]'s
  /// fresh link opens playing ([TvExoPlayer.refetchAutoplay]). `null` for a
  /// page that opens its own meanwhile, over it or under it (`M27.9`), and
  /// under mpv.
  static bool? refetchAutoplay(VideoDetailController page) =>
      _freshOf(page) == null
      ? null
      : TvExoPlayer.refetchAutoplay(
          page.plPlayerController.videoPlayerController,
        );

  /// The hook in upstream's `_queryVideoUrl`, once [page] has its play link
  /// for [queriedCid]: takes out what can't play here ([TvExoQualities.onTv];
  /// nothing under mpv), and says whether the page moved on meanwhile and
  /// queries again ([TvExoPlayer.isStaleQuery]). If not, a fresh link plays
  /// the 画质 and 解码格式 the page has by now, rather than the settings'
  /// (`M19.16`, lead 4; `M27.9`).
  static Future<bool> isStaleAnswer(
    VideoDetailController page,
    int queriedCid,
  ) async {
    final fresh = _freshOf(page) as _FreshVideo?;
    final pl = page.plPlayerController;
    _cids[page.data] = queriedCid;
    fresh?.order = page.preferCodecs;
    await TvExoQualities.onTv(
      page.data,
      prefer: () {
        fresh?.takePicks();
        final moved = page.cid.value != queriedCid;
        return (
          quality: moved || (fresh?.tries ?? false) ? null : pl.cacheVideoQa,
          codecs: page.preferCodecs,
          audio: moved ? null : pl.cacheAudioQa,
        );
      },
    );
    if (TvExoPlayer.isStaleQuery(
      pl.videoPlayerController,
      queriedCid,
      page.cid.value,
    )) {
      fresh?.moveOn();
      return true;
    }
    if (fresh != null) {
      fresh
        ..takePicks()
        ..answered = true;
      if (fresh.tries) TvExoQualities.tryAgain(page.data, page.firstVideo);
    }
    return false;
  }

  /// The hook in upstream's `changeQn`: whether [room]'s fresh link is on its
  /// way, which then asks for the 画质 picked ([isStaleRoom]), rather than a
  /// second query beside it (`M27.9`). Always false under mpv.
  static bool holdsQuery(LiveRoomController room) {
    final fresh = _freshOf(room) as _FreshRoom?;
    if (fresh == null || fresh.answered) return false;
    if (!TvExoPlayer.isFetching(fresh.pl.videoPlayerController)) return false;
    fresh.qn = room.currentQn.value;
    return true;
  }

  /// The hook in upstream's `queryLiveUrl`, once [room] has its link for
  /// [queriedQn]: whether another 画质 was picked meanwhile ([holdsQuery]), so
  /// the room asks again. Always false under mpv.
  static bool isStaleRoom(LiveRoomController room, int queriedQn) {
    final fresh = _freshOf(room) as _FreshRoom?;
    if (fresh == null || fresh.answered) return false;
    if (fresh.qn case final qn? when qn.code != queriedQn) {
      room.currentQn.value = qn;
      return true;
    }
    fresh.answered = true;
    return false;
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
    return TvExoPlayer.deadlineOf(firstVideoOf(ctr)?.baseUrl);
  }

  /// The CDN host of the video being played, as the play-URL API gave it,
  /// for 播放信息 (the thread ripper's proxy hides it); `null` in a live
  /// room or before the page has a stream.
  String? originHost() {
    if (!_isVideo) return null;
    final VideoDetailController? ctr = video();
    if (ctr == null) return null;
    final String? url = firstVideoOf(ctr)?.baseUrl;
    return url == null ? null : Uri.tryParse(url)?.host;
  }

  // ---- 降低画质 on the failure screen (M17.10, item 6) ----

  /// The episode each play URL was asked for ([isStaleAnswer]).
  static final Expando<int> _cids = Expando();

  /// The page's play URL, or `null` until the first one arrives: its
  /// `late data` throws before that (`F13`, `V32`). `null` too after 下集
  /// while the page still has the last episode's (`M27.9`).
  static PlayUrlModel? playUrlOf(VideoDetailController ctr) {
    try {
      final int cid = ctr.cid.value;
      return (_cids[ctr.data] ?? cid) == cid ? ctr.data : null;
    } catch (_) {
      return null;
    }
  }

  /// Upstream's `firstVideo`, or `null` while the page's first play link
  /// is still being read (it's `late`, M17.11 review).
  static VideoItem? firstVideoOf(VideoDetailController ctr) {
    try {
      return ctr.firstVideo;
    } catch (_) {
      return null; // `firstVideo` isn't set yet.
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
      final PlayUrlModel? data = ctr == null ? null : playUrlOf(ctr);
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

/// A fresh link on its way for [page], on its player [pl].
abstract class _FreshLink {
  GetxController get page;
  String get tag;
  PlPlayerController get pl;

  /// The query has its link, and what comes next is the page's open of it.
  bool answered = false;

  /// That open has begun.
  bool opening = false;

  /// Something was picked since, so the page opens once more.
  bool again = false;

  /// Whether the page is closed, or another one has the player: over it, or
  /// under it once the user has left. With none named, a live room that was
  /// over it closed late.
  bool get gone {
    final owner = PlPlayerController.playOwner;
    return page.isClosed || owner != null && owner.tag != tag;
  }

  /// An open waited ([TvExoRecovery.holdsOpen]).
  void held() {}

  /// The page's own settings again, once the query is done.
  void restore() {}
}

class _FreshVideo extends _FreshLink {
  /// [before] is the play link that wore out, or `null` once the page is at
  /// another episode: what the page plays is then still the last one's.
  _FreshVideo(this.page, this.before)
    : _saved = page.plPlayerController.cacheVideoQa {
    takePicks();
  }

  @override
  final VideoDetailController page;
  @override
  String get tag => page.heroTag;
  @override
  PlPlayerController get pl => page.plPlayerController;

  PlayUrlModel? before;

  /// The 画质 the fresh link asks for, in the place of the saved one.
  int? _playing;
  int? _saved;

  /// The setting's 解码格式 order, once the query has read it.
  List<VideoDecodeFormatType>? order;

  /// Whether what the page plays now is a 仍要尝试.
  bool get tries => switch (before) {
    final before? => TvExoQualities.isTry(before, page.firstVideo),
    null => false,
  };

  /// The page's 画质 and 解码格式 now, for upstream's pick by the saved ones.
  void takePicks() {
    if (before == null) return;
    if (page.currentVideoQa.value?.code case final now?) {
      // A 画质 picked meanwhile and saved is the saved one from here on.
      if (_playing != null && pl.cacheVideoQa != _playing) {
        _saved = pl.cacheVideoQa;
      }
      pl.cacheVideoQa = _playing = now;
    }
    if (order case final order?) {
      final codec = page.currentDecodeFormats;
      page.preferCodecs = [codec, ...order.where((c) => c != codec)];
    }
  }

  /// The user may have come back to the page, which had put its player away.
  @override
  void held() => page.videoState.value = true;

  /// The page is at another episode, which plays by the settings.
  void moveOn() {
    restore();
    _playing = before = null;
  }

  @override
  void restore() {
    if (_playing != null && pl.cacheVideoQa == _playing) {
      pl.cacheVideoQa = _saved;
    }
    if (order case final order?) page.preferCodecs = order;
  }
}

class _FreshRoom extends _FreshLink {
  _FreshRoom(this.page, this.qn);

  @override
  final LiveRoomController page;
  @override
  String get tag => page.heroTag;
  @override
  PlPlayerController get pl => page.plPlayerController;

  /// The 画质 asked for.
  LiveQuality? qn;

  /// 切换路线 set the 画质 to the old link's, which 重试 would ask for.
  @override
  void held() {
    if (!answered) page.currentQn.value = qn;
  }
}
