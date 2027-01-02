part of 'tv_player_hud.dart';

// Today's TV player HUD look, extracted as the `经典` style (M28.1,
// docs/tv/HUD_STYLES.md §3.1). Every color, size, padding, radius and gradient
// matches the pre-split HUD verbatim.

class _TvHudClassicStyle extends TvHudStyle {
  const _TvHudClassicStyle();

  @override
  String get id => 'classic';

  @override
  String get name => '经典';

  @override
  TvHudArrangement get arrangement => TvHudArrangement.splitTopBottom;

  @override
  TvHudMenuForm get menuForm => TvHudMenuForm.rightList;

  @override
  TvHudColors colorsFor(BuildContext context) {
    final ColorScheme? override = TvHudColorResolver.resolveScheme(
      context: context,
    );
    return TvHudColors.fromColorScheme(
      override ?? Theme.of(context).colorScheme,
    );
  }

  @override
  TextStyle titleStyle(TvHudColors colors) => const TextStyle(
    color: Colors.white,
    fontSize: 20,
    fontWeight: FontWeight.w600,
  );

  @override
  TextStyle subtitleStyle(TvHudColors colors) => const TextStyle(
    color: Colors.white70,
    fontSize: 13,
  );

  @override
  Widget buildHudOverlay(
    BuildContext context,
    TvHudColors colors,
    TvHudOverlayData data,
  ) {
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 32),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xDD000000),
                  Color(0x00000000),
                ],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      data.title,
                      ?data.subtitle,
                    ],
                  ),
                ),
                data.topRightGroup,
              ],
            ),
          ),
        ),
        // Bottom gradient, time bar & bottom row
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            // Icon-only buttons draw their label under them, so a bottom row
            // at the very bottom needs the room.
            padding: EdgeInsets.fromLTRB(
              28,
              36,
              28,
              data.showLabels || data.buttonsAboveBar ? 24 : 34,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Color(0xEE000000),
                  Color(0x99000000),
                  Color(0x00000000),
                ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              // `按钮在进度条上方` puts the bottom row first.
              verticalDirection: data.buttonsAboveBar
                  ? VerticalDirection.up
                  : VerticalDirection.down,
              children: [
                ?data.timeBar,
                data.bottomRow,
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget buildButton(
    BuildContext context,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final bool iconOnly = look.iconOnly && look.icon != null;
    final double iconSize = iconOnly
        ? (look.compact ? 20 : 22)
        : (look.compact ? 16 : 18);
    final Widget? iconWidget = switch (look.tripleProgress) {
      final double progress? => SizedBox(
        width: iconSize,
        height: iconSize,
        child: CircularProgressIndicator(
          value: progress,
          strokeWidth: 2.2,
          color: Colors.white,
        ),
      ),
      null when look.icon != null => Icon(
        look.icon,
        size: iconSize,
        // Dimmed as the labelled pill is, so an unavailable button reads the
        // same without its label (`N17`).
        color: look.dimmed && !look.focused ? Colors.white38 : Colors.white,
      ),
      null => null,
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      alignment: look.alignment,
      padding: _pillPadding(
        compact: look.compact,
        iconOnly: iconOnly,
        focused: look.focused,
      ),
      decoration: _pillDecoration(
        primary: colors.primary,
        focused: look.focused,
        active: look.active,
      ),
      child: iconOnly
          ? iconWidget
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                ?iconWidget,
                if (look.subtitle case final subtitle?)
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _pillLabel(
                          look.label,
                          compact: look.compact,
                          bold: look.focused || look.active,
                          bounded: false,
                          dimmed: look.dimmed && !look.focused,
                          maxLines: 1,
                        ),
                        Text(
                          subtitle,
                          maxLines: '\n'.allMatches(subtitle).length + 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: look.focused ? Colors.white : Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  _pillLabel(
                    look.label,
                    compact: look.compact,
                    bold: look.focused || look.active,
                    bounded: look.alignment != null,
                    dimmed: look.dimmed && !look.focused,
                  ),
              ],
            ),
    );
  }

  @override
  Widget buildFocusLabel(
    BuildContext context,
    TvHudColors colors,
    String label,
  ) => Container(
    key: TvPlayerHud.focusLabelKey,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xE6000000),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.none,
      ),
    ),
  );

  @override
  Widget buildTimeBar(
    BuildContext context,
    TvHudColors colors,
    TvHudBarLook look,
  ) {
    final double barHeight = look.focused ? 10 : 6;
    final double ratio = look.duration > 0
        ? (look.position / look.duration).clamp(0.0, 1.0)
        : 0.0;
    final double bufRatio = look.duration > 0
        ? (look.buffered / look.duration).clamp(0.0, 1.0)
        : 0.0;
    final Widget? chart = look.chart;
    final Widget? segments = look.segments;
    final Widget? chapters = look.chapters;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: look.focused ? const Color(0x44FFFFFF) : const Color(0x22000000),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: look.focused ? colors.primary : Colors.white12,
          width: look.focused ? 2.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Icon(
            look.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: Colors.white,
            size: 22,
          ),
          const SizedBox(width: 10),
          Text(
            DurationUtils.formatDuration(look.position),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SizedBox(
              height: 10,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (chart != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 5,
                      child: chart,
                    ),
                  SizedBox(
                    height: barHeight,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const ColoredBox(color: Colors.white24),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: bufRatio,
                            child: const ColoredBox(color: Colors.white38),
                          ),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: ratio,
                            child: ColoredBox(color: colors.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // In the box's padding, 2 px under the 10 px bar.
                  if (segments != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 12,
                      child: segments,
                    ),
                  // A 15 px strip ending 3 px over the bar; its dividers
                  // (13 px) reach down to the bar's bottom.
                  if (chapters != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 13,
                      child: chapters,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            DurationUtils.formatDuration(look.duration),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget buildSeekDisplay(
    BuildContext context,
    TvHudColors colors,
    TvHudSeekState seek, {
    TvHudSeekPreview? seekPreview,
  }) => IgnorePointer(
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (seekPreview case final preview?)
            _TvSeekPreviewImage(
              preview: preview,
              targetSeconds: seek.target.inSeconds,
              borderColor: Colors.white24,
              borderWidth: 1.5,
              borderRadius: BorderRadius.circular(12.0),
              bottomSpacing: 10.0,
            ),
          Container(
            key: TvPlayerHud.seekPreviewKey,
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: const Color(0xCC000000),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white24,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                Icon(
                  seek.forward
                      ? Icons.fast_forward_rounded
                      : Icons.fast_rewind_rounded,
                  color: Colors.white,
                  size: 28,
                ),
                Text(
                  seek.text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget buildQuickStrip(
    BuildContext context,
    TvHudColors colors, {
    required double topPadding,
    required List<Widget> children,
  }) => Positioned(
    top: topPadding + 8,
    left: 12,
    child: Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xB8101214),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: children,
        ),
      ),
    ),
  );

  @override
  Widget buildMenuPanel(
    BuildContext context,
    TvHudColors colors, {
    required List<({TvHudMenuGroup group, List<Widget> entries})> groups,
  }) {
    final List<Widget> children = [
      for (final (:group, :entries) in groups) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
          child: Text(
            group.label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        for (final Widget entry in entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: entry,
          ),
      ],
    ];
    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        key: TvPlayerHud.menuPanelKey,
        color: const Color(0xF21A1C1E),
        child: SizedBox(
          width: 340,
          height: double.infinity,
          child: SafeArea(
            left: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildOptionListPanel(
    BuildContext context,
    TvHudColors colors, {
    required String title,
    required bool wide,
    bool info = false,
    required Widget content,
    required List<Widget> actions,
  }) => AlertDialog(
    key: TvPlayerHud.optionListKey,
    // Past Material's 560 for rows with a detail line (M17.10).
    constraints: wide ? const BoxConstraints(maxWidth: 800) : null,
    backgroundColor: const Color(0xF21A1C1E),
    title: Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    content: content,
    actions: actions,
  );

  @override
  Widget buildOptionHeader(
    BuildContext context,
    TvHudColors colors,
    String title,
  ) => Align(
    alignment: Alignment.bottomLeft,
    child: Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );

  @override
  Widget buildEditorPanel(
    BuildContext context,
    TvHudColors colors, {
    required Widget child,
  }) => Center(
    child: Material(
      key: TvPlayerHud.editorKey,
      color: const Color(0xF21A1C1E),
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 860,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
          child: child,
        ),
      ),
    ),
  );

  @override
  Widget buildEditorItem(
    BuildContext context,
    TvHudColors colors, {
    required IconData icon,
    required String title,
    required bool focused,
    required bool carried,
  }) => AnimatedContainer(
    duration: const Duration(milliseconds: 120),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: carried
          ? colors.primary
          : focused
          ? colors.primary.withValues(alpha: 0.55)
          : const Color(0x33FFFFFF),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: carried || focused ? Colors.white : Colors.white24,
        width: carried ? 2.6 : (focused ? 2.2 : 1.2),
      ),
      boxShadow: carried
          ? const [
              BoxShadow(
                color: Color(0xAA000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ]
          : null,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(
          carried ? Icons.open_with_rounded : icon,
          size: 16,
          color: Colors.white,
        ),
        Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: carried || focused ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    ),
  );

  @override
  Widget buildResetDialog(
    BuildContext context,
    TvHudColors colors, {
    required String title,
    required String message,
    required List<Widget> actions,
  }) => AlertDialog(
    backgroundColor: const Color(0xF21A1C1E),
    title: Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    content: Text(
      message,
      style: const TextStyle(color: Colors.white70, fontSize: 14),
    ),
    actions: actions,
  );
}

BoxDecoration _pillDecoration({
  required Color primary,
  required bool focused,
  required bool active,
}) => BoxDecoration(
  color: focused
      ? primary
      : active
      ? primary.withValues(alpha: 0.35)
      : const Color(0x33FFFFFF),
  borderRadius: BorderRadius.circular(24),
  border: Border.all(
    color: focused
        ? Colors.white
        : active
        ? primary
        : Colors.white24,
    width: focused ? 2.2 : 1.2,
  ),
);

/// The pill's padding. The focused border is 1 px wider on each side, so the
/// padding gives that pixel back: a pill keeps its size when focused, and the
/// row around it doesn't move.
EdgeInsets _pillPadding({
  required bool compact,
  required bool iconOnly,
  required bool focused,
}) {
  final double extra = focused ? 0 : 1;
  return iconOnly
      ? EdgeInsets.all((compact ? 7 : 10) + extra)
      : EdgeInsets.symmetric(
          horizontal: (compact ? 12 : 16) + extra,
          vertical: (compact ? 7 : 10) + extra,
        );
}

/// A pill's label. A [bounded] pill (one with an alignment: an option list
/// or menu row) has a bounded width, so a long label (切换路线's hosts, a
/// large text scale) ends in `…` there instead of overflowing.
Widget _pillLabel(
  String label, {
  required bool compact,
  required bool bold,
  required bool bounded,
  bool dimmed = false,
  int? maxLines,
}) {
  final Text text = Text(
    label,
    maxLines: bounded ? 1 : maxLines,
    overflow: bounded || maxLines != null ? TextOverflow.ellipsis : null,
    style: TextStyle(
      color: dimmed ? Colors.white54 : Colors.white,
      fontSize: compact ? 13 : 14,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
    ),
  );
  return bounded ? Flexible(child: text) : text;
}
