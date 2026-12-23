// The player's pinch zoom, which ends with fullscreen (docs/tv/PLAN.md,
// M20.13). Upstream's player view lives on when fullscreen ends, with its zoom,
// and only 还原屏幕 took that back: the small player stayed zoomed, and shifted
// by an offset measured on the whole screen.
import 'dart:async';

import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// The `TransformationController` of upstream's player view, under ExoPlayer
/// and mpv alike. When fullscreen ends, by whatever way, the zoom goes and
/// 还原屏幕 with it. Entering fullscreen changes nothing, so a zoom made on the
/// small player stays. On a TV, which has no pinch, this is a plain
/// `TransformationController`.
class TvPlayerZoom extends TransformationController {
  TvPlayerZoom(RxBool isFullScreen, this._restoreButton) {
    if (TvPlatform.isTv) return;
    _fullScreen = isFullScreen.listen((bool full) {
      if (!full) _end();
    });
  }

  /// Whether the view shows 还原屏幕.
  final RxBool _restoreButton;

  StreamSubscription<bool>? _fullScreen;

  /// Fullscreen ended and nothing has touched the screen since. What still
  /// runs from before writes nothing: 还原屏幕's animation, a pinch's fling,
  /// or a pinch the phone was turned under.
  bool _held = false;

  @override
  set value(Matrix4 newValue) {
    if (_held) {
      // Upstream's viewer shows the button just before it writes a scale.
      _restoreButton.value = false;
      return;
    }
    super.value = newValue;
  }

  void _end() {
    if (_held) return;
    value = Matrix4.identity();
    _restoreButton.value = false;
    _held = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  /// A new touch, wheel or trackpad gesture zooms again.
  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent ||
        event is PointerSignalEvent ||
        event is PointerPanZoomStartEvent) {
      _release();
    }
  }

  void _release() {
    if (!_held) return;
    _held = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
  }

  @override
  void dispose() {
    _fullScreen?.cancel();
    _release();
    super.dispose();
  }
}
