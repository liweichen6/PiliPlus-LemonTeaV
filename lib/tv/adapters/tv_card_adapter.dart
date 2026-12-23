import 'package:PiliPlus/tv/adapters/tv_focus_adapter.dart';
import 'package:material_ui/material_ui.dart';

/// Cards and the actions embedded in them: an `InkResponse` is one stop for
/// Up and Down, and the buttons inside it are reached from the card, such as
/// `ReplyItemGrpc`'s 回复 / 翻译 / 查看对话 / 跳转回复 / 点踩 / 点赞, or the
/// `VideoPopupMenu` over a video card.
///
/// A live room's 发送弹幕 bar is one too (`M27.12`): a tap anywhere on it opens
/// the input box, and it holds the 弹幕 switch, 👍 and 😀.
final class TvCardAdapter extends TvFocusAdapter {
  const TvCardAdapter();

  @override
  @pragma('vm:prefer-inline')
  bool isGroup(Widget widget) =>
      widget is InkResponse ||
      (widget is GestureDetector && _isDanmakuBar(widget));

  /// Whether [widget] is the bar that `LiveRoomPage._buildInputWidget` builds:
  /// a tap target around a row with 发送弹幕 between its buttons. Any other
  /// [GestureDetector] with controls inside stays a container that focus
  /// passes by.
  static bool _isDanmakuBar(GestureDetector widget) {
    if (widget.behavior != HitTestBehavior.opaque || widget.onTap == null) {
      return false;
    }
    Widget? child = widget.child;
    while (child is SingleChildRenderObjectWidget) {
      child = child.child;
    }
    if (child is! Row) return false;
    for (final Widget item in child.children) {
      if (item is! Expanded) continue;
      final Widget label = item.child;
      if (label is Text && label.data == '发送弹幕') return true;
    }
    return false;
  }

  /// Whether [widget] is a button that can be embedded in a card.
  @pragma('vm:prefer-inline')
  bool isAction(Widget widget) =>
      widget is ButtonStyleButton || widget is IconButton;

  /// Secondary when the node is a small action widget (e.g. a trailing
  /// IconButton/Switch or an overlaid VideoPopupMenu) whose center lies inside
  /// a much larger primary [container] (e.g. a ListTile or VideoCard).
  @override
  @pragma('vm:prefer-inline')
  bool isSecondaryIn(Rect node, Rect container) {
    if (!container.contains(node.center)) return false;
    final bool isMicroButton = node.width <= 36.0 && node.height <= 36.0;
    return isMicroButton ||
        container.width > node.width * 1.8 ||
        container.height > node.height * 1.8;
  }

  /// Whether [rect] is small enough to be an action inside some other
  /// candidate, whatever its place in the focus tree.
  @pragma('vm:prefer-inline')
  bool isMicroAction(Rect rect) =>
      (rect.width <= 36.0 && rect.height <= 36.0) ||
      (rect.width <= 64.0 &&
          rect.height <= 64.0 &&
          rect.width * rect.height <= 2500);
}
