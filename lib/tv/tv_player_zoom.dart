// The player's pinch zoom, which ends with fullscreen and when 画中画 starts
// (docs/tv/PLAN.md, M20.13). Upstream's player view lives on through both, with
// its zoom, and only 还原屏幕 took that back: the small player, or 画中画's
// window, stayed zoomed, and shifted by an offset measured on the whole screen.
import 'dart:async';

import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// The `TransformationController` of upstream's player view, under ExoPlayer
/// and mpv alike. When fullscreen ends or 画中画 starts, by whatever way, the
/// zoom goes and 还原屏幕 with it. Entering fullscreen changes nothing, so a zoom
/// made on the small player stays. On a TV, which has no pinch, this is a plain
/// `TransformationController`.
class TvPlayerZoom extends TransformationController
    with WidgetsBindingObserver {
  TvPlayerZoom(RxBool isFullScreen, this._restoreButton, this._isPip) {
    if (TvPlatform.isTv) return;
    _fullScreen = isFullScreen.listen((bool full) {
      if (!full) _end();
    });
    WidgetsBinding.instance.addObserver(this);
  }

  /// Whether the view shows 还原屏幕.
  final RxBool _restoreButton;

  /// Whether the app is in 画中画. It tells nobody when that changes.
  final bool Function() _isPip;

  StreamSubscription<bool>? _fullScreen;

  /// The zoom ended, and no gesture has zoomed since. What still runs from
  /// before writes nothing: 还原屏幕's animation, a pinch's fling, or a pinch
  /// the phone was turned under.
  bool _held = false;

  /// Something has touched the screen since the zoom ended.
  bool _touched = false;

  /// Whether a new gesture is writing. A touch alone isn't one: a tap, on the
  /// player or beside it, stops neither the animation nor the fling, which
  /// write as a frame begins (`M27.22`, `F11`). Fingers, a wheel and a trackpad
  /// write between frames, and a new pinch stops the old fling first.
  bool get _zoomsAgain =>
      _touched &&
      SchedulerBinding.instance.schedulerPhase !=
          SchedulerPhase.transientCallbacks;

  @override
  set value(Matrix4 newValue) {
    if (_held && _zoomsAgain) _release();
    if (_held) {
      // Upstream's viewer shows the button just before it writes a scale.
      _restoreButton.value = false;
      return;
    }
    super.value = newValue;
  }

  /// 画中画 has started, from the button or by itself on Home: Android says so
  /// before it gives the app the small window's size, and the first frame of
  /// that size is drawn after this.
  @override
  void didChangeMetrics() {
    if (_isPip()) _end();
  }

  void _end() {
    _touched = false;
    if (_held) return;
    value = Matrix4.identity();
    _restoreButton.value = false;
    _held = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  /// A new touch, wheel or trackpad gesture may zoom again.
  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent ||
        event is PointerSignalEvent ||
        event is PointerPanZoomStartEvent) {
      _touched = true;
    }
  }

  void _release() {
    if (!_held) return;
    _held = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fullScreen?.cancel();
    _release();
    super.dispose();
  }
}
