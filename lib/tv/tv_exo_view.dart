// The view for ExoPlayer on TV (docs/tv/PLAN.md, M17.8; M17.6, decision 7):
// the transparent view. Media3 draws into a `SurfaceView` under Flutter's
// view, Flutter's surface is see-through while a player view is on stage,
// and this widget clears a hole where the video goes and sends the hole's
// place on screen to the bridge. Danmaku, subtitles and the HUD draw over it
// as they do over mpv's texture. Adapted from Hunter-Clipper/OpenIPTV
// (GPL-3.0), commit 73ee38a, as `M17.4`'s spike and `M17.7`'s test page use
// it.
//
// Since `M20.5` (the review's `S7` and `S23`): the hole stays painted, in
// the view's black, until the first frame of what the page opened, and a
// view that a page covers (another route on top, opaque) lets the layer go
// and Flutter's surface turn opaque until it's back on stage.
import 'dart:async';

import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_settings.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart' show Player;

class TvExoView extends StatelessWidget {
  const TvExoView({
    required this.player,
    required this.videoFit,
    required this.alignment,
    this.fill = Colors.black,
    super.key,
  });

  /// `M17.9`'s hook before `Transform.flip` and `FittedBox` in the player's
  /// view, which a `SurfaceView` follows neither of. `null` for mpv.
  static Widget? of(
    Player? player,
    VideoFitType videoFit,
    Alignment alignment, {
    Color fill = Colors.black,
  }) => player is TvExoPlayer
      ? TvExoView(
          player: player,
          videoFit: videoFit,
          alignment: alignment,
          fill: fill,
        )
      : null;

  /// 画面比例's touch menus (the player's bottom bar, a live room's): the
  /// fits [player] can show. Under ExoPlayer, [supportedFits], as the TV's
  /// HUD offers (`M17.10`; `S22`, M20.7); upstream's whole list on mpv.
  static List<VideoFitType> fitsFor(Player? player) =>
      player is TvExoPlayer ? supportedFits : VideoFitType.values;

  /// The fit [player] shows for a stored [fit]: under ExoPlayer one it
  /// can't show is drawn, and named, as 自动 (see [fitRect]).
  static VideoFitType fitShown(Player? player, VideoFitType fit) =>
      player is! TvExoPlayer || supportedFits.contains(fit)
      ? fit
      : VideoFitType.contain;

  /// Whether [player] is recovering (refreshing an expired link or waiting
  /// for the first frame) without having failed, so upstream's loading
  /// spinner and buffered time stay hidden behind `正在刷新链接…` (`M20.24`,
  /// from `M27.9`).
  static bool hidesSpinner(Player? player) =>
      player is TvExoPlayer &&
      player.failed.value == null &&
      player.recovering.value != null;

  /// Whether [player] is showing its failure screen, so upstream's touch
  /// controls stay hidden and don't cover `重试` and `降低画质` (`M20.24`,
  /// from `M27.9`).
  static bool hidesControls(Player? player) =>
      player is TvExoPlayer && player.failed.value != null;

  /// [TvExoPlayer.viewState] for upstream's view hooks, or `null` off
  /// ExoPlayer so mpv pays nothing (`M20.24`).
  static Listenable? overlayListenable(Player? player) =>
      player is TvExoPlayer ? player.viewState : null;

  /// Hides [child] while [hidesControls] is true for [player]; returns
  /// [child] unchanged off ExoPlayer (`M20.24`).
  static Widget hideOnFailure(Player? player, Widget child) {
    final listenable = overlayListenable(player);
    if (listenable == null) return child;
    return ListenableBuilder(
      listenable: listenable,
      builder: (context, c) =>
          hidesControls(player) ? const SizedBox.shrink() : c!,
      child: child,
    );
  }

  /// 降低画质 on the failure screen (M17.10, item 6): the next quality that
  /// can play and how to play it, from the HUD of the page on top, which
  /// also takes Down for it. `null` when there's none.
  static ({String label, VoidCallback run})? Function()? get lowerQuality =>
      TvExoPlayer.hooks?.lowerQuality;

  final TvExoPlayer player;
  final VideoFitType videoFit;
  final Alignment alignment;
  final Color fill;

  /// The fits a `SurfaceView` can show. It can't be clipped, so the ones
  /// that crop or overflow the box (裁剪, 等宽, 等高, 原始) aren't offered,
  /// and fall back to 自动 here (`M17.10` hides them in 画面比例).
  static const List<VideoFitType> supportedFits = <VideoFitType>[
    VideoFitType.fill,
    VideoFitType.contain,
    VideoFitType.scaleDown,
    VideoFitType.ratio_4x3,
    VideoFitType.ratio_16x9,
  ];

  /// Where the video goes in a [box], as upstream's `FittedBox` around
  /// `SimpleVideo` places it: a ratio fit forces that aspect ratio and
  /// contains it; the others fit the decoded size. Before the size is known
  /// the video fills the box.
  ///
  /// With [widen], a source the TV doesn't call wide is fitted in the middle
  /// 3/4 of the box's width instead (`M19.1`, the user's look on
  /// 2026-12-03). On 图像比例 自动 the TV draws such a source in the middle
  /// 3/4 of the part of the layer that is on screen, so the picture is
  /// never wider than 3/4 of the screen, and a layer that [layerRect]
  /// widened past the screen's edges came out squeezed: 拉伸 and 16:9 as a
  /// 4:3 box, a 3:2 video on 自动 at 4:3. Fitted in that area, 拉伸 fills
  /// it, 16:9 keeps its shape, a 3:2 video isn't squeezed, and the widened
  /// layer is at most the box.
  @visibleForTesting
  static Rect fitRect({
    required Size box,
    required Size? video,
    required VideoFitType fit,
    required Alignment alignment,
    bool widen = false,
  }) {
    if (box.isEmpty) return Offset.zero & box;
    final used = supportedFits.contains(fit) ? fit : VideoFitType.contain;
    final shown = video == null || video.isEmpty ? null : video;
    final size = shown ?? box;
    final ratio = used.aspectRatio;
    final source = ratio == null
        ? size
        : Size(size.height * ratio, size.height);
    final area = widen && shown != null && !tvCallsWide(shown)
        ? Rect.fromLTWH(box.width / 8, 0, box.width * 3 / 4, box.height)
        : Offset.zero & box;
    return alignment.inscribe(
      applyBoxFit(used.boxFit, source, area.size).destination,
      area,
    );
  }

  /// Whether `<physical-tv>`'s picture logic calls a [video] of this size
  /// wide. It reads the decoded size, and on 图像比例 自动 draws a source it
  /// doesn't call wide as 4:3 (`CalcDisplayRatio … bIsWideRatio = 0`): 16:9
  /// is wide, 9:16 isn't (`M17.12`). Measured on the TV with ×1080 clips
  /// (`M19.1`, 2026-11-30): 1660 wide and narrower is not wide, 1666 and
  /// wider is. The line is taken as the geometric mean of 4:3 and 16:9,
  /// √(64/27) ≈ 1.5396, which lies between them. So 3:2 and 14:9 are
  /// not wide, and 16:10 is.
  @visibleForTesting
  static bool tvCallsWide(Size video) =>
      video.width * video.width * 27 > video.height * video.height * 64;

  /// Where the layer goes for a [hole] (`M19.1`, the user's option A). On
  /// 图像比例 自动 the TV draws a source it doesn't call wide in the middle
  /// 3/4 of the layer's width (`output region x:1250 w:7500`), so with
  /// [widen] such a layer is made 4/3 as wide as the hole, centred on it,
  /// and that middle is the hole again. Otherwise the layer is the hole.
  /// The TV only counts the part on screen, so [fitRect] keeps such a hole
  /// in the middle 3/4 of the box.
  @visibleForTesting
  static Rect layerRect(Rect hole, Size? video, {required bool widen}) {
    if (!widen || video == null || video.isEmpty || tvCallsWide(video)) {
      return hole;
    }
    return Rect.fromCenter(
      center: hole.center,
      width: hole.width * 4 / 3,
      height: hole.height,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final widen = TvExoSettings.widenNonWide;
    return ColoredBox(
      color: fill,
      child: LayoutBuilder(
        builder: (context, constraints) => ListenableBuilder(
          listenable: player.viewState,
          builder: (context, _) {
            final video = player.videoSize.value;
            final failed = player.failed.value;
            final covered = player.covered.value;
            final recovering = player.recovering.value;
            return Stack(
              children: [
                Positioned.fromRect(
                  rect: fitRect(
                    box: constraints.biggest,
                    video: video,
                    fit: videoFit,
                    alignment: alignment,
                    widen: widen,
                  ),
                  // Rebuilt with the video's size, which places the layer.
                  child: _VideoHole(
                    pixelRatio: pixelRatio,
                    video: video,
                    widen: widen,
                    covered: covered,
                  ),
                ),
                if (failed == null && recovering != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: _RecoveringOverlay(text: recovering),
                    ),
                  ),
                if (failed != null)
                  Positioned.fill(
                    child: _FailureScreen(
                      text: failed,
                      lower: lowerQuality?.call(),
                      retry: () => unawaited(player.play()),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RecoveringOverlay extends StatelessWidget {
  const _RecoveringOverlay({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xB3000000),
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The adapter's failure screen (M17.6, decision 4). Upstream's spinner
/// doesn't draw over it, since the player reads as neither playing nor
/// buffering once it fails. Select retries on ExoPlayer: upstream's play and
/// pause toggle reaches `TvExoPlayer.play`, which reopens the media. On a
/// touch screen (`M20.6`) 重试 and 降低画质 are taps on the screen itself.
class _FailureScreen extends StatelessWidget {
  const _FailureScreen({
    required this.text,
    required this.retry,
    this.lower,
  });

  final String text;

  /// `TvExoPlayer.play`, which retries after a failure.
  final VoidCallback retry;

  /// 降低画质: the quality it would play and how, if any.
  final ({String label, VoidCallback run})? lower;

  @override
  Widget build(BuildContext context) {
    // The remote's keys on the TV; taps on a phone or tablet.
    final bool remote = TvPlatform.isTv;
    final lower = this.lower;
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 12),
              if (remote)
                Text(
                  lower == null
                      ? '按 OK 重试'
                      : '按 OK 重试　·　按下键降低画质（${lower.label}）',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                )
              else
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _Tap(label: '重试', onTap: retry),
                    if (lower != null)
                      _Tap(label: '降低画质（${lower.label}）', onTap: lower.run),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tap on the failure screen. Upstream's player puts its own tap and
/// double-tap recognizers around this view, which a `GestureDetector` here
/// would compete with, so this reads the pointer itself: a press that ends
/// near where it began, as a tap does.
class _Tap extends StatefulWidget {
  const _Tap({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_Tap> createState() => _TapState();
}

class _TapState extends State<_Tap> {
  Offset? _down;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => setState(() => _down = e.position),
      onPointerCancel: (_) => setState(() => _down = null),
      onPointerUp: (e) {
        final down = _down;
        setState(() => _down = null);
        if (down != null && (e.position - down).distance < kTouchSlop) {
          widget.onTap();
        }
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _down == null ? Colors.white12 : Colors.white24,
          border: Border.all(color: Colors.white54),
          borderRadius: const BorderRadius.all(Radius.circular(20)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            widget.label,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
      ),
    );
  }
}

/// A hole in Flutter's frame, with its place on screen, in physical pixels,
/// sent to the `SurfaceView` under Flutter's view (made wider for a source
/// the TV doesn't call wide, see [TvExoView.layerRect]).
class _VideoHole extends StatefulWidget {
  const _VideoHole({
    required this.pixelRatio,
    required this.video,
    required this.widen,
    required this.covered,
  });

  final double pixelRatio;

  /// The video's size as shown, `null` before it's known.
  final Size? video;

  /// [TvExoSettings.widenNonWide], read once per build of the view.
  final bool widen;

  /// [TvExoPlayer.covered]: the hole is left in the view's black.
  final bool covered;

  @override
  State<_VideoHole> createState() => _VideoHoleState();
}

class _VideoHoleState extends State<_VideoHole> {
  /// Holes mounted, oldest first. A new page's hole can mount before the old
  /// one goes, so Flutter's surface turns see-through with the first on
  /// stage and opaque again only when the last one goes. The bridge has one
  /// layer, and the newest hole on stage places it: a live room over a video
  /// page keeps the video page's hole mounted, off screen.
  static final List<_VideoHoleState> _holes = [];

  /// The hole that places the layer: the newest on stage, `null` for none.
  static _VideoHoleState? _top;

  /// The rect the layer was last placed at, and its size before a zoom, by
  /// whichever hole.
  static (Rect, Size)? _sent;

  static MethodChannel get _channel => TvExoPlayer.channel;

  /// Whether this hole is on stage: not under a page that covers it. The
  /// navigator stops painting a route under an opaque one, and turns its
  /// tickers off, once that route's push is done; a dialog or a sheet
  /// leaves it on stage. Off stage, the hole lets the layer go and Flutter's
  /// surface turn opaque, so the page on top is Flutter's alone, a WebView
  /// beside it among the rest (`S23`, `M19.13`'s `V24`).
  bool _onstage = false;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _holes.add(this);
    _followFrames();
    // An ancestor can move this box without repainting it, and no frame may
    // follow (the layer's first rect, before the first frame).
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) => _send());
  }

  static bool _following = false;

  /// After every frame Flutter draws, the top hole sends its rect if it
  /// moved (`M20.7`). A pinch zoom moves the hole through a `Transform`
  /// above a `RepaintBoundary`, which repaints nothing, so a send after
  /// each paint alone left the layer on the 500 ms timer, a step behind
  /// the fingers (`M20.2`). The send is cheap when nothing moved: one
  /// transform and a compare.
  static void _followFrames() {
    if (_following) return;
    _following = true;
    WidgetsBinding.instance.addPersistentFrameCallback((_) => _top?._send());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onstage = TickerMode.valuesOf(context).enabled;
    if (onstage != _onstage) {
      _onstage = onstage;
      _restack();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _holes.remove(this);
    _onstage = false;
    _restack();
    super.dispose();
  }

  /// Finds the hole that places the layer after one came, went, or left or
  /// came back on stage.
  static void _restack() {
    _VideoHoleState? top;
    for (final hole in _holes.reversed) {
      if (hole._onstage) {
        top = hole;
        break;
      }
    }
    if (identical(top, _top)) return;
    final had = _top != null;
    _top = top;
    _sent = null;
    if (top == null) {
      // The bridge waits a moment before it lets the layer go, so a route
      // change that sends a new rect right after keeps it.
      unawaited(_call('layerRect'));
      unawaited(_setTransparent(false));
      return;
    }
    if (!had) unawaited(_setTransparent(true));
    // Back from a live room over a video page: the video page's hole
    // places the layer again (M17.11 review).
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => top!._send())
      ..scheduleFrame();
  }

  static Future<void> _setTransparent(bool on) => _call('setTransparent', on);

  static Future<void> _call(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<Object?>(method, arguments);
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('[TvExoView] $method failed: ${e.message}');
    } on MissingPluginException {
      // Not on Android.
    }
  }

  bool _sendQueued = false;

  /// Sends the layer's rect once this frame is done: after each paint of the
  /// hole, which follows each layout that moves or sizes it, and after each
  /// build. The review's `N4`: a hole the view moved for a new video size
  /// only sent its rect at the next 500 ms tick.
  void _queueSend() {
    if (_sendQueued) return;
    _sendQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sendQueued = false;
      _send();
    });
  }

  /// Places the layer at the hole as it's shown: through every transform
  /// above it, such as a pinch zoom's (`M20.7`), in physical pixels. A
  /// transformed hole also sends its own size as `lw` and `lh`: the bridge
  /// keeps the layer's surface at that size and scales the view, so a zoom
  /// doesn't lay out or resize the surface each frame.
  void _send() {
    if (!mounted || !identical(_top, this)) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return;
    final ratio = widget.pixelRatio;
    final shown = MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
    final hole = Rect.fromLTRB(
      shown.left * ratio,
      shown.top * ratio,
      shown.right * ratio,
      shown.bottom * ratio,
    );
    if (hole.isEmpty) return;
    final rect = TvExoView.layerRect(hole, widget.video, widen: widget.widen);
    final layout = TvExoView.layerRect(
      Offset.zero & (box.size * ratio),
      widget.video,
      widen: widget.widen,
    ).size;
    if ((rect, layout) == _sent) return;
    _sent = (rect, layout);
    final w = rect.width.round();
    final h = rect.height.round();
    final lw = layout.width.round();
    final lh = layout.height.round();
    unawaited(
      _call('layerRect', <String, int>{
        'l': rect.left.round(),
        't': rect.top.round(),
        'w': w,
        'h': h,
        if (lw != w || lh != h) ...{'lw': lw, 'lh': lh},
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    _queueSend();
    return _HoleBox(clear: !widget.covered, onPainted: _queueSend);
  }
}

/// The hole itself, which tells its state each time it's painted. While
/// [clear] is false it paints nothing, so the view's black shows over the
/// layer; the layer is still placed.
class _HoleBox extends LeafRenderObjectWidget {
  const _HoleBox({required this.clear, required this.onPainted});

  final bool clear;
  final VoidCallback onPainted;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHole(onPainted, clear);

  @override
  void updateRenderObject(BuildContext context, _RenderHole renderObject) {
    renderObject
      ..onPainted = onPainted
      ..clear = clear;
  }
}

class _RenderHole extends RenderBox {
  _RenderHole(this.onPainted, this._clear);

  VoidCallback onPainted;

  /// Whether the hole is cut, showing the layer under Flutter's surface.
  bool get clear => _clear;
  bool _clear;
  set clear(bool value) {
    if (value == _clear) return;
    _clear = value;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  // As the `CustomPaint` it replaces.
  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_clear) {
      context.canvas.drawRect(
        offset & size,
        Paint()..blendMode = BlendMode.clear,
      );
    }
    onPainted();
  }
}
