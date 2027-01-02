part of 'tv_player_hud.dart';

// **A 无界** style for the TV player's HUD (M28.2, docs/tv/HUD_STYLES.md §4).
//
// Type and light over a dark cinema scrim: no boxes, no blur shadows, and no
// repeating animations. The one solid element on screen is what has focus
// (`#FFFFFF` pill with `#0B0D12` ink).

class _TvHudCinemaStyle extends TvHudStyle {
  const _TvHudCinemaStyle();

  static const Color _accentDefault = Color(0xFFAFC6FF);
  static const Color _onFocus = Color(0xFF0B0D12);
  static const Color _onFocusMuted = Color(0xFF33363F);
  static const Color _onFocusSub = Color(0xFF363B47);
  static const Color _onFocusDelta = Color(0xFF454A57);
  static const Color _scrimBase = Color(0xFF04060A);

  static const double _sideInset = 48.0;
  static const double _topInset = 27.0;
  static const double _bottomInset = 27.0;

  static const LinearGradient _hudScrimGradient = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [
      Color(0xCC04060A), // 80% at bottom edge
      Color(0xA804060A), // 66% behind time bar & buttons
      Color(0x6604060A), // 40% behind title
      Color(0x0004060A), // 0% completely clear above
    ],
    stops: [0.0, 0.45, 0.75, 1.0],
  );

  static const LinearGradient _menuScrimGradient = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [
      Color(0xEB04060A), // 92%
      Color(0xDB04060A), // 86%
      Color(0x7304060A), // 45%
      Color(0x0004060A), // 0%
    ],
    stops: [0.0, 0.74, 0.90, 1.0],
  );

  static const LinearGradient _sideScrimGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0x0004060A), // 0%
      Color(0xEB04060A), // 92%
      Color(0xFB04060A), // 98.5%
    ],
    stops: [0.0, 0.22, 0.34],
  );

  static const TvHudColors _defaultColors = TvHudColors(
    primary: _accentDefault,
    onPrimary: Color(0xFF122D5F),
    primaryContainer: Color(0xFF2F4578),
    onPrimaryContainer: Color(0xFFDAE2FF),
    surface: Color(0xFF14161E),
    onSurface: Colors.white,
    onSurfaceMuted: Color(0xB8FFFFFF),
  );

  @override
  String get id => 'cinema';

  @override
  String get name => '无界';

  @override
  TvHudArrangement get arrangement => TvHudArrangement.allAtBottom;

  @override
  TvHudMenuForm get menuForm => TvHudMenuForm.fiveColumns;

  @override
  bool get showsOwnFocus => true;

  @override
  int get subtitleLiftPadding => 236;

  @override
  bool get showsSeekOnBar => true;

  @override
  bool get bottomFocusLabelAbove => true;

  @override
  bool get usesOwnBarData => true;

  @override
  double get topRightSpacing => 4.0;

  @override
  double bottomRowSpacing({required bool showLabels}) =>
      showLabels ? 6.0 : 11.0;

  @override
  bool get usesOptionGrid => true;

  @override
  double optionMinItemExtent({required bool info}) => info ? 35.5 : 51.0;

  @override
  double optionRowChrome({required bool info}) => info ? 10.0 : 21.0;

  @override
  double get optionMaxListHeight => 440.0;

  @override
  double optionFontSize({required bool info}) => info ? 15.0 : 15.8;

  @override
  double optionSubtitleFontSize({required bool info}) => info ? 15.0 : 12.9;

  @override
  double optionWidth({required bool wide, required bool info}) =>
      info ? 545.0 : (wide ? 500.0 : 430.0);

  @override
  bool get optionUsesExpandedHeight => true;

  @override
  bool get optionUsesCompactInfoRows => true;

  @override
  TvHudColors colorsFor(BuildContext context) {
    final ColorScheme? override = TvHudColorResolver.resolveScheme(
      context: context,
    );
    if (override == null) return _defaultColors;
    return TvHudColors(
      primary: override.primary,
      onPrimary: override.onPrimary,
      primaryContainer: override.primaryContainer,
      onPrimaryContainer: override.onPrimaryContainer,
      surface: override.surface,
      onSurface: Colors.white,
      onSurfaceMuted: const Color(0xB8FFFFFF),
    );
  }

  @override
  TextStyle titleStyle(TvHudColors colors) => const TextStyle(
    color: Colors.white,
    fontSize: 24.0,
    height: 1.28,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
  );

  @override
  TextStyle subtitleStyle(TvHudColors colors) => TextStyle(
    color: colors.primary,
    fontSize: 15.0,
    height: 1.33,
    fontWeight: FontWeight.w500,
  );

  @override
  Widget buildHudOverlay(
    BuildContext context,
    TvHudColors colors,
    TvHudOverlayData data,
  ) {
    final double screenHeight = MediaQuery.sizeOf(context).height;
    final ValueListenable<TvHudSeekState?>? seekListenable =
        data.seekListenable;

    final Widget head = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 24.0,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 2.0,
            children: [
              data.title,
              ?data.subtitle,
            ],
          ),
        ),
        data.topRightGroup,
      ],
    );

    final Widget headSection = seekListenable == null
        ? head
        : ValueListenableBuilder<TvHudSeekState?>(
            valueListenable: seekListenable,
            child: head,
            builder: (_, TvHudSeekState? seek, Widget? child) {
              final bool seeking = seek != null;
              return AnimatedOpacity(
                opacity: seeking ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 120),
                child: IgnorePointer(ignoring: seeking, child: child),
              );
            },
          );

    final Widget bottomSection = seekListenable == null
        ? data.bottomRow
        : ValueListenableBuilder<TvHudSeekState?>(
            valueListenable: seekListenable,
            child: data.bottomRow,
            builder: (_, TvHudSeekState? seek, Widget? child) =>
                AnimatedOpacity(
                  opacity: seek != null ? 0.5 : 1.0,
                  duration: const Duration(milliseconds: 120),
                  child: child,
                ),
          );

    // `按钮在进度条上方` flips bar and button row while keeping head on top.
    final List<Widget> lowerChildren = data.buttonsAboveBar
        ? [
            bottomSection,
            if (data.timeBar != null) ...[
              const SizedBox(height: 13.0),
              data.timeBar!,
            ],
          ]
        : [
            if (data.timeBar != null) ...[
              data.timeBar!,
              const SizedBox(height: 13.0),
            ],
            bottomSection,
          ];

    return _CinemaHudEntrance(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              constraints: BoxConstraints(
                minHeight: data.isLive ? 170.0 : 210.0,
                maxHeight: screenHeight,
              ),
              decoration: const BoxDecoration(gradient: _hudScrimGradient),
              padding: EdgeInsets.fromLTRB(
                _sideInset,
                math.min(48.0, screenHeight * 0.09),
                _sideInset,
                _bottomInset,
              ),
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: math.max(
                    0.0,
                    screenHeight - _topInset - _bottomInset,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    headSection,
                    SizedBox(height: data.isLive ? 16.0 : 13.0),
                    ...lowerChildren,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget buildButton(
    BuildContext context,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    return switch (look.surface) {
      TvHudButtonSurface.menu => _buildMenuCell(colors, look),
      TvHudButtonSurface.optionList => _buildOptionRow(colors, look),
      TvHudButtonSurface.infoRow => _buildInfoRow(colors, look),
      TvHudButtonSurface.dialog => _buildDialogPill(colors, look),
      TvHudButtonSurface.hud ||
      TvHudButtonSurface.quick => _buildHudButton(colors, look),
    };
  }

  Widget _buildHudButton(TvHudColors colors, TvHudButtonLook look) {
    final bool iconOnly = look.iconOnly && look.icon != null;
    if (iconOnly) {
      final double boxSize = look.compact ? 38.0 : 42.0;
      final double iconSize = look.compact ? 22.0 : 22.0;
      final Color iconColor = look.focused
          ? _onFocus
          : (look.dimmed
                ? const Color(0x66FFFFFF)
                : (look.active ? Colors.white : const Color(0xC7FFFFFF)));
      final Widget iconWidget = switch (look.tripleProgress) {
        final double progress? => SizedBox(
          width: iconSize,
          height: iconSize,
          child: CircularProgressIndicator(
            value: progress,
            strokeWidth: 2.2,
            color: iconColor,
          ),
        ),
        null => Icon(look.icon, size: iconSize, color: iconColor),
      };
      return AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: boxSize,
        height: boxSize,
        decoration: BoxDecoration(
          color: look.focused ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(boxSize / 2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            iconWidget,
            if (look.active && !look.focused)
              Positioned(
                bottom: 2.0,
                child: Container(
                  width: 12.0,
                  height: 2.5,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final double iconSize = look.compact ? 18.0 : 21.0;
    final Color iconColor = look.focused
        ? _onFocus
        : (look.dimmed ? const Color(0x66FFFFFF) : Colors.white);
    final Color nameColor = look.focused
        ? _onFocusMuted
        : (look.dimmed ? const Color(0x61FFFFFF) : const Color(0xB8FFFFFF));
    final Color valueColor = look.focused
        ? _onFocus
        : (look.dimmed ? const Color(0x66FFFFFF) : Colors.white);

    final Widget? iconWidget = switch (look.tripleProgress) {
      final double progress? => SizedBox(
        width: iconSize,
        height: iconSize,
        child: CircularProgressIndicator(
          value: progress,
          strokeWidth: 2.2,
          color: iconColor,
        ),
      ),
      null when look.icon != null => SizedBox(
        width: iconSize,
        height: iconSize + 6.0,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(look.icon, size: iconSize, color: iconColor),
            if (look.active && !look.focused)
              Positioned(
                bottom: 0.0,
                child: Container(
                  width: 12.0,
                  height: 2.5,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
      null => null,
    };

    final bool hasSeparateValue =
        look.value != null &&
        look.value!.isNotEmpty &&
        look.labelFormat != TvHudLabelFormat.nameOnly;

    final Widget labelWidget = hasSeparateValue
        ? Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: look.name,
                  style: TextStyle(
                    color: nameColor,
                    fontSize: look.compact ? 13.5 : 15.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const TextSpan(text: ' '),
                TextSpan(
                  text: look.value,
                  style: TextStyle(
                    color: valueColor,
                    fontSize: look.compact ? 13.5 : 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          )
        : Text(
            look.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: valueColor,
              fontSize: look.compact ? 13.5 : 15.5,
              fontWeight: look.focused ? FontWeight.w700 : FontWeight.w500,
            ),
          );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      alignment: look.alignment,
      constraints: BoxConstraints(minHeight: look.compact ? 36.0 : 42.0),
      padding: EdgeInsets.symmetric(
        horizontal: look.compact ? 12.0 : 15.0,
        vertical: 4.0,
      ),
      decoration: BoxDecoration(
        color: look.focused ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(look.compact ? 18.0 : 21.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: look.compact ? 6.0 : 8.0,
        children: [
          ?iconWidget,
          if (look.alignment != null)
            Flexible(child: labelWidget)
          else
            labelWidget,
        ],
      ),
    );
  }

  Widget _buildDialogPill(TvHudColors colors, TvHudButtonLook look) {
    final Color fg = look.focused ? _onFocus : Colors.white;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      constraints: const BoxConstraints(minHeight: 40.0),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: look.focused ? Colors.white : const Color(0x1AFFFFFF),
        borderRadius: BorderRadius.circular(20.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6.0,
        children: [
          if (look.icon != null) Icon(look.icon, size: 18.0, color: fg),
          Text(
            look.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: 14.2,
              fontWeight: look.focused ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCell(TvHudColors colors, TvHudButtonLook look) {
    final Color fg = look.focused
        ? _onFocus
        : (look.dimmed ? const Color(0x70FFFFFF) : const Color(0xEBFFFFFF));
    final Color iconColor = look.focused
        ? _onFocus
        : (look.dimmed
              ? const Color(0x61FFFFFF)
              : (look.active ? Colors.white : const Color(0xB8FFFFFF)));
    final String? valueText = (look.value != null && look.value!.isNotEmpty)
        ? look.value
        : (look.active ? '开' : null);
    final Color valueColor = look.focused
        ? _onFocusSub
        : (look.dimmed
              ? const Color(0x55FFFFFF)
              : (look.active ? colors.primary : const Color(0xA8FFFFFF)));

    final Widget iconWidget = switch (look.tripleProgress) {
      final double progress? => SizedBox(
        width: 20.0,
        height: 20.0,
        child: CircularProgressIndicator(
          value: progress,
          strokeWidth: 2.2,
          color: iconColor,
        ),
      ),
      null => Icon(
        look.icon ?? Icons.circle,
        size: 20.0,
        color: iconColor,
      ),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      constraints: const BoxConstraints(minHeight: 50.0),
      padding: const EdgeInsets.fromLTRB(12.0, 6.0, 10.0, 6.0),
      decoration: BoxDecoration(
        color: look.focused ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 10.0,
        children: [
          iconWidget,
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  look.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 15.5,
                    height: 1.2,
                    fontWeight: look.focused
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                if (valueText != null)
                  Text(
                    valueText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: valueColor,
                      fontSize: 13.0,
                      height: 1.22,
                      fontWeight: look.focused
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionRow(TvHudColors colors, TvHudButtonLook look) {
    final bool hasCustomIcon =
        look.icon != null &&
        look.icon != Icons.radio_button_checked_rounded &&
        look.icon != Icons.radio_button_off_rounded;
    final Color fg = look.focused
        ? _onFocus
        : look.active
        ? colors.primary
        : (look.dimmed ? const Color(0x80FFFFFF) : const Color(0xEBFFFFFF));
    final Color subColor = look.focused
        ? _onFocusSub
        : (look.dimmed ? const Color(0x70FFFFFF) : const Color(0x8CFFFFFF));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      constraints: BoxConstraints(
        minHeight: look.subtitle != null ? 62.0 : 44.0,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: look.compact ? 4 : 15.0,
        vertical: 6.0,
      ),
      decoration: BoxDecoration(
        color: look.focused ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(22.0),
      ),
      child: Row(
        spacing: look.compact ? 0 : 10.0,
        children: [
          if (hasCustomIcon)
            Icon(
              look.icon,
              size: 20.0,
              color: look.focused ? _onFocus : const Color(0xB8FFFFFF),
            ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: look.compact
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  look.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 15.8,
                    height: 1.22,
                    fontWeight: look.focused
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                if (look.subtitle case final String subtitle?)
                  Text(
                    subtitle,
                    maxLines: '\n'.allMatches(subtitle).length + 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: subColor,
                      fontSize: look.dimmed ? 12.1 : 12.9,
                      height: 1.32,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          if (look.active)
            Icon(
              Icons.check_rounded,
              size: look.compact ? 14 : 20.0,
              color: look.focused ? _onFocus : colors.primary,
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(TvHudColors colors, TvHudButtonLook look) {
    final Color labelColor = look.focused
        ? _onFocusSub
        : const Color(0x9EFFFFFF);
    final Color valueColor = look.focused ? _onFocus : Colors.white;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      constraints: const BoxConstraints(minHeight: 35.5),
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: look.focused ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Row(
        spacing: 16.0,
        children: [
          SizedBox(
            width: 110.0,
            child: Text(
              look.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: labelColor,
                fontSize: 15.0,
                height: 1.2,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              look.subtitle ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: valueColor,
                fontSize: 15.0,
                height: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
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
    padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
    decoration: BoxDecoration(
      color: const Color(0xEB04060A),
      borderRadius: BorderRadius.circular(8.0),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14.2,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.none,
      ),
    ),
  );

  static String? _chapterTitleAt(
    List<ViewPointSegment>? chapters,
    double ratio,
  ) {
    if (chapters == null || chapters.isEmpty) return null;
    for (final ViewPointSegment seg in chapters) {
      if (ratio <= seg.end) {
        final String? title = seg.title;
        if (title != null && title.isNotEmpty) return title;
        return null;
      }
    }
    return null;
  }

  static String _formatSeekDelta(Duration delta) {
    final int totalSec = delta.inSeconds;
    if (totalSec == 0) return '';
    final String sign = totalSec > 0 ? '+' : '-';
    final int absSec = totalSec.abs();
    if (absSec < 60) return '$sign$absSec 秒';
    final int mins = absSec ~/ 60;
    final int rem = absSec % 60;
    return rem == 0 ? '$sign$mins 分' : '$sign$mins 分 $rem 秒';
  }

  // Keep the played colour visible even inside a long SponsorBlock segment.
  static Widget _segmentMarks(List<Segment> segments, double trackHeight) =>
      Align(
        key: TvPlayerHud.segmentMarksKey,
        alignment: Alignment.bottomCenter,
        child: RepaintBoundary(
          child: SegmentProgressBar(
            height: math.min(2.0, trackHeight / 2),
            segments: segments,
          ),
        ),
      );

  bool get inlineTimes => false;

  // The solid accent track uses contrasting ink and puts its seek time in the header.
  bool get accentBar => false;

  @override
  Widget buildTimeBar(
    BuildContext context,
    TvHudColors colors,
    TvHudBarLook look,
  ) {
    final TvHudSeekState? seek = look.seek;
    final bool seeking = seek != null;
    final bool activeBar = look.focused || seeking;
    const slotHeight = 20.0;
    final inverted = accentBar && activeBar;
    final textColor = inverted ? colors.onPrimary : Colors.white;
    final progressColor = inverted ? colors.onPrimary : colors.primary;
    final double trackHeight = activeBar ? 8.0 : 3.0;
    final int durSec = seeking
        ? (seek.duration.inSeconds > 0
              ? seek.duration.inSeconds
              : look.duration)
        : look.duration;
    final int posSec = seeking ? seek.target.inSeconds : look.position;
    final double ratio = durSec > 0 ? (posSec / durSec).clamp(0.0, 1.0) : 0.0;
    final double bufRatio = look.duration > 0
        ? (look.buffered / look.duration).clamp(0.0, 1.0)
        : 0.0;

    final List<double>? dmTrend = look.dmTrend;
    final List<Segment>? segmentList = look.segmentList;
    final List<ViewPointSegment>? chapterList = look.chapterList;
    final String? activeChapter = seeking
        ? _chapterTitleAt(chapterList, ratio)
        : null;
    final String deltaText = (seeking && seek.delta != null)
        ? _formatSeekDelta(seek.delta!)
        : '';

    final timeStyle = TextStyle(
      color: textColor,
      fontSize: 15.8,
      height: 1.25,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final elapsed = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(
          look.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          color: textColor,
          size: 18,
        ),
        Text(DurationUtils.formatDuration(look.position), style: timeStyle),
      ],
    );
    final duration = Text(
      DurationUtils.formatDuration(durSec),
      style: inverted
          ? timeStyle
          : timeStyle.copyWith(color: const Color(0xBDFFFFFF)),
    );
    final track = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 高能进度条 curve directly above the track (30 px tall).
        if (dmTrend != null && dmTrend.isNotEmpty)
          // Meet the painted rail inside the fixed knob slot.
          Transform.translate(
            offset: Offset(0, (slotHeight - trackHeight) / 2),
            child: KeyedSubtree(
              key: TvPlayerHud.dmChartKey,
              child: RepaintBoundary(
                child: SizedBox(
                  height: 30.0,
                  child: CustomPaint(
                    painter: _CinemaDmCurvePainter(
                      samples: dmTrend,
                      progress: ratio,
                      color: progressColor,
                      background: inverted
                          ? progressColor.withValues(alpha: .2)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        LayoutBuilder(
          builder: (BuildContext _, BoxConstraints constraints) {
            final double width = constraints.maxWidth;
            final double knobLeft = (ratio * width - 10.0).clamp(
              0.0,
              math.max(0.0, width - 20.0),
            );
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Track slot: constant 20 px height so the 20 px knob
                    // never shifts surrounding layout when focused.
                    SizedBox(
                      height: slotHeight,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            height: trackHeight,
                            width: double.infinity,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                trackHeight / 2,
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ColoredBox(
                                    color: inverted
                                        ? colors.onPrimary.withValues(alpha: .3)
                                        : const Color(0x42FFFFFF),
                                  ),
                                  FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: bufRatio,
                                    child: ColoredBox(
                                      color: inverted
                                          ? progressColor.withValues(alpha: .45)
                                          : const Color(0x4DFFFFFF),
                                    ),
                                  ),
                                  FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: ratio,
                                    child: ColoredBox(color: progressColor),
                                  ),
                                  // SponsorBlock segments drawn ON the bar.
                                  if (segmentList != null &&
                                      segmentList.isNotEmpty)
                                    _segmentMarks(segmentList, trackHeight),
                                  // Chapter divider ticks drawn ON the bar.
                                  if (chapterList != null &&
                                      chapterList.isNotEmpty)
                                    KeyedSubtree(
                                      key: TvPlayerHud.chapterMarksKey,
                                      child: RepaintBoundary(
                                        child: CustomPaint(
                                          painter: _CinemaChapterMarksPainter(
                                            segments: chapterList,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (activeBar)
                            Positioned(
                              left: knobLeft,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: textColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const SizedBox(
                                  width: 20.0,
                                  height: 20.0,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!inlineTimes) ...[
                      const SizedBox(height: 2.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          elapsed,
                          if (activeChapter != null)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12.0,
                                ),
                                child: Text(
                                  activeChapter,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: progressColor,
                                    fontSize: 14.2,
                                    height: 1.24,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          duration,
                        ],
                      ),
                    ],
                  ],
                ),
                // Floating white seek pill over target, clamped inside track
                // (48 px screen side safe margins).
                if (seeking && !accentBar)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomSingleChildLayout(
                        delegate: _SeekPillPositionDelegate(
                          fraction: ratio,
                          gapAbove: 10.0,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (look.seekPreview case final preview?)
                              _TvSeekPreviewImage(
                                preview: preview,
                                targetSeconds: posSec,
                                borderColor: Colors.white,
                                borderWidth: 2.0,
                                borderRadius: BorderRadius.circular(12.0),
                                bottomSpacing: 8.0,
                              ),
                            Container(
                              key: TvPlayerHud.seekPreviewKey,
                              height: 52.0,
                              padding: const EdgeInsets.fromLTRB(15, 0, 20, 0),
                              decoration: BoxDecoration(
                                color: textColor,
                                borderRadius: BorderRadius.circular(26.0),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 10.0,
                                children: [
                                  Icon(
                                    seek.forward
                                        ? Icons.fast_forward_rounded
                                        : Icons.fast_rewind_rounded,
                                    color: _onFocus,
                                    size: 28.0,
                                  ),
                                  Text(
                                    DurationUtils.formatDuration(posSec),
                                    style: TextStyle(
                                      color: _onFocus,
                                      fontSize: inlineTimes ? 30 : 26.5,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                  if (deltaText.isNotEmpty)
                                    Text(
                                      deltaText,
                                      style: const TextStyle(
                                        color: _onFocusDelta,
                                        fontSize: 14.2,
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.none,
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
              ],
            );
          },
        ),
      ],
    );
    if (!inlineTimes) return track;
    final top = dmTrend != null && dmTrend.isNotEmpty ? 30.0 : 0.0;
    return Row(
      spacing: 12,
      children: [
        Padding(
          padding: EdgeInsets.only(top: top),
          child: elapsed,
        ),
        Expanded(child: track),
        Padding(
          padding: EdgeInsets.only(top: top),
          child: duration,
        ),
      ],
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
              borderColor: Colors.white,
              borderWidth: 2.0,
              borderRadius: BorderRadius.circular(12.0),
              bottomSpacing: 10.0,
            ),
          Container(
            key: TvPlayerHud.seekPreviewKey,
            padding: const EdgeInsets.symmetric(
              horizontal: 22.0,
              vertical: 12.0,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10.0,
              children: [
                Icon(
                  seek.forward
                      ? Icons.fast_forward_rounded
                      : Icons.fast_rewind_rounded,
                  color: _onFocus,
                  size: 28.0,
                ),
                Text(
                  seek.text,
                  style: const TextStyle(
                    color: _onFocus,
                    fontSize: 22.0,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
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
    top: topPadding + 8.0,
    left: 12.0,
    child: Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
        decoration: BoxDecoration(
          color: const Color(0xD904060A),
          borderRadius: BorderRadius.circular(24.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4.0,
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
    // 480 px bottom scrim, 48 px side insets, 27 px bottom inset (453 px max
    // content height). Five columns in a video, four in a live room when 互动
    // is empty. Each column scrolls independently so 6-entry columns never
    // scroll while a full 11-entry `播放` column scrolls smoothly via D-pad.
    return _CinemaFadeIn(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          key: TvPlayerHud.menuPanelKey,
          color: Colors.transparent,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxHeight: 480.0),
            decoration: const BoxDecoration(gradient: _menuScrimGradient),
            padding: const EdgeInsets.fromLTRB(
              _sideInset,
              27.0,
              _sideInset,
              _bottomInset,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 453.0 - 27.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6.0,
                children: [
                  for (final (:group, :entries) in groups)
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              12.0,
                              0.0,
                              12.0,
                              7.0,
                            ),
                            child: Text(
                              group.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.primary,
                                fontSize: 14.2,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Flexible(
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: entries,
                              ),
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

  @override
  Widget buildOptionListPanel(
    BuildContext context,
    TvHudColors colors, {
    required String title,
    required bool wide,
    bool info = false,
    required Widget content,
    required List<Widget> actions,
  }) {
    final header = Padding(
      padding: EdgeInsets.only(left: info ? 10 : 15, bottom: 9),
      child: Row(
        spacing: 12,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .45,
            ),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21.7,
                height: 1.25,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
    if (!info) {
      return _CinemaFadeIn(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            key: TvPlayerHud.optionListKey,
            color: Colors.transparent,
            child: Container(
              decoration: const BoxDecoration(gradient: _menuScrimGradient),
              padding: const EdgeInsets.fromLTRB(
                _sideInset,
                90,
                _sideInset,
                _bottomInset,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Flexible(child: content),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double scrimWidth = math.min(
      screenWidth,
      850.0,
    );
    final double contentWidth = math.min(
      optionWidth(wide: wide, info: info),
      math.max(0.0, screenWidth - 2 * _sideInset),
    );
    return _CinemaFadeIn(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: scrimWidth,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: _sideScrimGradient),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Material(
              key: TvPlayerHud.optionListKey,
              color: Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  _sideInset,
                  _topInset,
                  _sideInset,
                  _bottomInset,
                ),
                child: SizedBox(
                  width: contentWidth,
                  height: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      Expanded(child: content),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget buildOptionHeader(
    BuildContext context,
    TvHudColors colors,
    String title,
  ) => Align(
    alignment: Alignment.bottomLeft,
    child: Padding(
      padding: const EdgeInsets.only(left: 15.0, bottom: 6.0),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: colors.primary,
          fontSize: 13.5,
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
  }) => Material(
    key: TvPlayerHud.editorKey,
    color: const Color(0xFB04060A),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        _sideInset,
        _topInset,
        _sideInset,
        _bottomInset,
      ),
      child: SizedBox.expand(child: child),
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
  }) {
    final bool solid = focused || carried;
    final Color fg = solid ? _onFocus : const Color(0xEBFFFFFF);
    final Color iconColor = solid ? _onFocus : const Color(0xB8FFFFFF);
    final Widget pill = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      constraints: const BoxConstraints(minHeight: 40.0),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: solid ? Colors.white : const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(20.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8.0,
        children: [
          Icon(
            carried ? Icons.open_with_rounded : icon,
            size: 20.0,
            color: iconColor,
          ),
          Text(
            title,
            style: TextStyle(
              color: fg,
              fontSize: 15.0,
              fontWeight: solid ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
    if (!carried) return pill;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11.0),
      child: Transform.scale(scale: 1.12, child: pill),
    );
  }

  @override
  Widget buildResetDialog(
    BuildContext context,
    TvHudColors colors, {
    required String title,
    required String message,
    required List<Widget> actions,
  }) => Dialog(
    backgroundColor: const Color(0xFA0B0E14),
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.0)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420.0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24.0, 22.0, 24.0, 18.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12.0,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19.0,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              message,
              style: const TextStyle(
                color: Color(0xB8FFFFFF),
                fontSize: 14.2,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4.0),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 10.0,
              children: actions,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Runs a one-shot 150 ms fade + 12 px slide up when the HUD opens; hides
/// instantaneously (0 ms) when unmounted (`HUD_STYLES.md` §3.4).
class _CinemaHudEntrance extends StatefulWidget {
  const _CinemaHudEntrance({required this.child});

  final Widget child;

  @override
  State<_CinemaHudEntrance> createState() => _CinemaHudEntranceState();
}

class _CinemaHudEntranceState extends State<_CinemaHudEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
  )..forward();
  late final Animation<double> _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curved,
      child: AnimatedBuilder(
        animation: _curved,
        child: widget.child,
        builder: (_, Widget? child) => Transform.translate(
          offset: Offset(0.0, 12.0 * (1.0 - _curved.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Runs a one-shot 120 ms fade when the menu or option list opens
/// (`HUD_STYLES.md` §3.4).
class _CinemaFadeIn extends StatefulWidget {
  const _CinemaFadeIn({required this.child});

  final Widget child;

  @override
  State<_CinemaFadeIn> createState() => _CinemaFadeInState();
}

class _CinemaFadeInState extends State<_CinemaFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _controller, child: widget.child);
}

/// Positions the floating seek pill above the target fraction while clamping
/// it horizontally within the track bounds (respecting 48 px screen margins).
class _SeekPillPositionDelegate extends SingleChildLayoutDelegate {
  const _SeekPillPositionDelegate({
    required this.fraction,
    required this.gapAbove,
  });

  final double fraction;
  final double gapAbove;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(
        Size(constraints.maxWidth, double.infinity),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final double centerX = size.width * fraction.clamp(0.0, 1.0);
    final double left = (centerX - childSize.width / 2).clamp(
      0.0,
      math.max(0.0, size.width - childSize.width),
    );
    return Offset(left, -childSize.height - gapAbove);
  }

  @override
  bool shouldRelayout(_SeekPillPositionDelegate oldDelegate) =>
      oldDelegate.fraction != fraction || oldDelegate.gapAbove != gapAbove;
}

/// Draws the cinema-style 高能进度条 curve directly above the time bar:
/// unplayed area in 16% white, played area in 42% accent with a 1.5 px stroke.
class _CinemaDmCurvePainter extends CustomPainter {
  const _CinemaDmCurvePainter({
    required this.samples,
    required this.progress,
    this.background,
    required this.color,
  });

  final List<double> samples;
  final Color? background;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.isEmpty || size.width <= 0 || size.height <= 0) return;
    double maxVal = 0.0;
    for (final double v in samples) {
      if (v > maxVal) maxVal = v;
    }
    if (maxVal <= 0.0) return;

    final int count = samples.length;
    final List<Offset> pts = List<Offset>.generate(count, (int i) {
      final double x = count == 1 ? 0.0 : (i / (count - 1)) * size.width;
      final double norm = (samples[i] / maxVal).clamp(0.0, 1.0);
      final double y = size.height - 1.0 - norm * (size.height - 2.0);
      return Offset(x, y);
    });

    final Path linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 0; i < pts.length - 1; i++) {
      final Offset a = pts[i];
      final Offset b = pts[i + 1];
      final double midX = (a.dx + b.dx) / 2;
      linePath.cubicTo(midX, a.dy, midX, b.dy, b.dx, b.dy);
    }

    final Path areaPath = Path.from(linePath)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(0.0, size.height)
      ..close();

    // Unplayed area fill.
    canvas.drawPath(
      areaPath,
      Paint()
        ..color = background ?? const Color(0x29FFFFFF)
        ..style = PaintingStyle.fill,
    );

    // Played area fill + crisp stroke, clipped at current progress.
    final double clipW = size.width * progress.clamp(0.0, 1.0);
    if (clipW > 0.0) {
      canvas
        ..save()
        ..clipRect(Rect.fromLTWH(0.0, -2.0, clipW, size.height + 4.0))
        ..drawPath(
          areaPath,
          Paint()
            ..color = color.withValues(alpha: 0.32)
            ..style = PaintingStyle.fill,
        )
        ..drawPath(
          linePath,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_CinemaDmCurvePainter oldDelegate) =>
      oldDelegate.background != background ||
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      !identical(oldDelegate.samples, samples);
}

/// Draws crisp 2 px dark divider ticks at chapter boundaries directly on the
/// time bar track.
class _CinemaChapterMarksPainter extends CustomPainter {
  const _CinemaChapterMarksPainter({required this.segments});

  final List<ViewPointSegment> segments;

  @override
  void paint(Canvas canvas, Size size) {
    if (segments.isEmpty || size.width <= 0 || size.height <= 0) return;
    final Paint paint = Paint()
      ..color = _TvHudCinemaStyle._scrimBase
      ..style = PaintingStyle.fill;
    for (int i = 0; i < segments.length - 1; i++) {
      final double x = (segments[i].end * size.width) - 1.0;
      if (x <= 0.0 || x >= size.width) continue;
      canvas.drawRect(Rect.fromLTWH(x, 0.0, 2.0, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_CinemaChapterMarksPainter oldDelegate) =>
      oldDelegate.segments != segments;
}
