import 'package:PiliPlus/pages/search/widgets/search_text.dart';
import 'package:PiliPlus/tv/adapters/tv_focus_adapter.dart';
import 'package:flutter/widgets.dart';

/// Upstream's text chips ([SearchText]), such as those of 搜索历史: a tap
/// searches, and a long press removes the entry, which has no button of its
/// own.
///
/// The InkWell patch gives Select to the tap of a widget that has one, so the
/// engine holds Select on a chip with a long press and picks between the two
/// (`M27.2`). Four places have such chips: 搜索历史, a video's tags and a 番剧's
/// (a long press copies), and the local 黑名单 (it asks to remove).
final class TvChipAdapter extends TvFocusAdapter {
  const TvChipAdapter();

  /// The long press of the chip that owns [node], or `null` when [node] is not
  /// a chip's or its chip has none.
  VoidCallback? longPressOf(FocusNode node) {
    final BuildContext? context = node.context;
    if (context == null || !context.mounted) return null;
    final SearchText? chip = context
        .findAncestorWidgetOfExactType<SearchText>();
    final ValueChanged<String>? onLongPress = chip?.onLongPress;
    if (chip == null || onLongPress == null) return null;
    return () => onLongPress(chip.text);
  }
}
