part of 'tv_player_hud.dart';

// Live-preview `播控样式` strip opened over the HUD from `⋮` -> `其他`
// (`M28.3`, `docs/tv/HUD_STYLES.md` §6, drawing `pick.html`).
//
// Positioned 93 px from the top with 48 px horizontal safe margins and a
// transparent route barrier so the HUD underneath stays at true brightness
// while `◀ ▶` previews each style live. `OK` saves and closes; `Back`
// dismisses with `null` so the caller restores the original style.

class _TvHudStylePicker extends StatefulWidget {
  const _TvHudStylePicker({
    required this.initial,
    required this.onPreview,
  });

  final TvHudStyle initial;
  final ValueChanged<TvHudStyle> onPreview;

  @override
  State<_TvHudStylePicker> createState() => _TvHudStylePickerState();
}

class _TvHudStylePickerState extends State<_TvHudStylePicker> {
  static const double _topOffset = 93.0;
  static const double _sideInset = 48.0;
  static const Color _panelBg = Color(0xFF191C26);
  static const Color _cardBg = Color(0xFF252A36);
  static const Color _cardFg = Color(0xFFE6E9F6);
  static const Color _onFocus = Color(0xFF0B0D12);

  late final int _initialIndex = math.max(
    0,
    TvHudStyle.values.indexWhere((TvHudStyle s) => s.id == widget.initial.id),
  );
  late int _selectedIndex = _initialIndex;
  bool _initialFocusSettled = false;
  late final List<FocusNode> _nodes = [
    for (final TvHudStyle style in TvHudStyle.values)
      FocusNode(debugLabel: 'TvHudStylePicker:${style.id}'),
  ];

  TvHudStyle get _selected => TvHudStyle.values[_selectedIndex];

  @override
  void initState() {
    super.initState();
    // Explicitly focus the saved style card after the route promotes so
    // `TvNavigation`'s first-focus scan cannot land on index 0 (`无界`) when
    // `经典` is currently active.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final FocusNode target = _nodes[_initialIndex];
      if (target.context != null &&
          target.canRequestFocus &&
          !target.hasPrimaryFocus) {
        target.requestFocus();
      }
      _initialFocusSettled = true;
    });
  }

  @override
  void dispose() {
    for (final FocusNode node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _selectIndex(int index) {
    final int clamped = index.clamp(0, TvHudStyle.values.length - 1);
    if (clamped == _selectedIndex) return;
    setState(() => _selectedIndex = clamped);
    _nodes[clamped].requestFocus();
    widget.onPreview(TvHudStyle.values[clamped]);
  }

  KeyEventResult _onCardKey(int index, FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _selectIndex(index - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _selectIndex(index + 1);
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent && _isSelectKey(key)) {
      Navigator.of(context).pop(TvHudStyle.values[index]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final TvHudStyle selected = _selected;
    final TvHudColors colors = selected.colorsFor(context);
    const Color hintColor = Color(0xA6FFFFFF);

    // The picker cards always draw their own solid highlight, so keep the
    // global focus ring off unconditionally (including while previewing `经典`).
    return TvOwnFocusHighlight(
      enabled: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: _topOffset,
            left: _sideInset,
            right: _sideInset,
            child: Material(
              key: TvPlayerHud.stylePickerKey,
              color: _panelBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24.0),
                side: const BorderSide(color: Color(0x24FFFFFF), width: 1.0),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18.0, 13.0, 18.0, 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      spacing: 12.0,
                      children: [
                        Text(
                          '播控样式',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22.0,
                            height: 1.27,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Spacer(),
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 12.0,
                                height: 18.0,
                                child: OverflowBox(
                                  maxWidth: 18.0,
                                  maxHeight: 18.0,
                                  child: Icon(
                                    Icons.arrow_left_rounded,
                                    size: 18.0,
                                    color: hintColor,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 12.0,
                                height: 18.0,
                                child: OverflowBox(
                                  maxWidth: 18.0,
                                  maxHeight: 18.0,
                                  child: Icon(
                                    Icons.arrow_right_rounded,
                                    size: 18.0,
                                    color: hintColor,
                                  ),
                                ),
                              ),
                              SizedBox(width: 4.0),
                              Flexible(
                                child: Text(
                                  '预览 · OK 使用 · 返回 取消',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: hintColor,
                                    fontSize: 14.2,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10.0),
                    LayoutBuilder(
                      builder: (
                        BuildContext context,
                        BoxConstraints constraints,
                      ) {
                        const double gap = 10.0;
                        final int count = TvHudStyle.values.length;
                        final double rawCardWidth =
                            (constraints.maxWidth - gap * (count - 1)) / count;
                        final double cardWidth = math.min(180.0, rawCardWidth);
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: gap,
                          children: [
                            for (int i = 0; i < count; i++)
                              _buildCard(
                                context,
                                index: i,
                                width: cardWidth,
                                style: TvHudStyle.values[i],
                                colors: colors,
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required int index,
    required double width,
    required TvHudStyle style,
    required TvHudColors colors,
  }) {
    final bool isSelected = index == _selectedIndex;
    final bool isSaved = style.id == widget.initial.id;
    final String? badge = isSaved
        ? '使用中'
        : (isSelected ? '预览' : null);
    final Color bg = isSelected
        ? (style.showsOwnFocus ? Colors.white : colors.primary)
        : _cardBg;
    final Color fg = isSelected
        ? (style.showsOwnFocus ? _onFocus : colors.onPrimary)
        : _cardFg;
    final Color badgeColor = isSelected
        ? (style.showsOwnFocus
              ? const Color(0xFF4A5060)
              : colors.onPrimary.withValues(alpha: 0.78))
        : const Color(0x9EFFFFFF);
    final double miniHeight = (width - 12.0) * 9.0 / 16.0;

    return SizedBox(
      width: width,
      child: Focus(
        key: TvPlayerHud.stylePickerItemKey(style.id),
        focusNode: _nodes[index],
        autofocus: index == _initialIndex,
        onFocusChange: (bool hasFocus) {
          if (hasFocus && _initialFocusSettled && _selectedIndex != index) {
            setState(() => _selectedIndex = index);
            widget.onPreview(style);
          }
        },
        onKeyEvent: (FocusNode node, KeyEvent event) =>
            _onCardKey(index, node, event),
        child: ExcludeFocus(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(style),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              padding: const EdgeInsets.fromLTRB(6.0, 6.0, 6.0, 0.0),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14.0),
                border: Border.all(
                  color: isSelected
                      ? Colors.transparent
                      : const Color(0x18FFFFFF),
                  width: 1.0,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: miniHeight,
                    width: double.infinity,
                    child: TvHudStyleMiniDrawing(
                      styleId: style.id,
                      accent: style.colorsFor(context).primary,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 6.0,
                      children: [
                        Flexible(
                          child: Text(
                            style.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: fg,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (badge != null)
                          Text(
                            badge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: badgeColor,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
