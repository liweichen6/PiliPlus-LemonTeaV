import 'package:PiliPlus/tv/adapters/tv_focus_adapter.dart';
import 'package:material_ui/material_ui.dart';

/// 发表评论, the button that floats over a video's comments.
///
/// The list loads more as it scrolls, so Down never gets past its end to the
/// button, as it does to 播放全部 over a list that ends, and nothing in the list
/// lies beside it. The engine gives it a place past the list's right edge
/// instead (`M27.12`).
///
/// 动态, 专栏, 音乐, 比赛详情 and 查看评论 build the same button, but at the TV's
/// width and 列表宽度's default their list ends short of its centre. The
/// engine's rule leaves it alone there: it's an ordinary control beside the
/// list, and Right from a comment goes to it past the comment's own buttons.
final class TvReplyAdapter extends TvFocusAdapter {
  const TvReplyAdapter();

  /// Whether [node] is a 发表评论 button's: a [FloatingActionButton] that shows
  /// [Icons.reply] and nothing else.
  bool isReplyButton(FocusNode node) {
    final BuildContext? context = node.context;
    if (context == null || !context.mounted) return false;
    final Widget? child = context
        .findAncestorWidgetOfExactType<FloatingActionButton>()
        ?.child;
    return child is Icon && child.icon == Icons.reply;
  }
}
