part of 'tv_player_hud.dart';

// Only the two outer ends of a connected group stay round at rest.
List<Widget> _dockGroup(List<Widget> items) => [
  for (final (index, item) in items.indexed)
    _DockEnds(first: index == 0, last: index == items.length - 1, child: item),
];

class _DockEnds extends InheritedWidget {
  const _DockEnds({
    required this.first,
    required this.last,
    required super.child,
  });

  final bool first;
  final bool last;

  @override
  bool updateShouldNotify(_DockEnds oldWidget) =>
      first != oldWidget.first || last != oldWidget.last;
}

/// Deterministic tonal surface palette derived from [TvHudColors.surface] and
/// [TvHudColors.primary] (zero GPU blur, true-black `纯黑主题` aware).
@immutable
class _DockPalette {
  const _DockPalette({
    required this.well,
    required this.card,
    required this.rest,
    required this.dimmed,
    required this.activeRim,
  });

  factory _DockPalette.of(TvHudColors colors) {
    final bool pureBlack = colors.surface.toARGB32() == 0xFF000000;
    final Color card = pureBlack
        ? const Color(0xFF000000)
        : Color.alphaBlend(
            colors.primary.withValues(alpha: 0.03),
            colors.surface,
          );
    final Color well = pureBlack
        ? const Color(0xFF0D0E12)
        : Color.alphaBlend(const Color(0x42000000), card);
    final Color rest = pureBlack
        ? const Color(0xFF16171C)
        : Color.alphaBlend(
            const Color(0x10FFFFFF),
            Color.alphaBlend(colors.primary.withValues(alpha: 0.04), card),
          );
    final Color dimmed = pureBlack
        ? const Color(0xFF0F1014)
        : Color.alphaBlend(const Color(0x07FFFFFF), card);
    return _DockPalette(
      well: well,
      card: card,
      rest: rest,
      dimmed: dimmed,
      activeRim: colors.primary.withValues(alpha: 0.36),
    );
  }

  static const Color wellRim = Color(0x12FFFFFF);
  static const Color cardRim = Color(0x21FFFFFF);
  static const Color restRim = Color(0x0FFFFFFF);
  static const Color dimmedRim = Color(0x0AFFFFFF);
  static const Color focusLabelRim = Color(0x24FFFFFF);
  static const Color dividerColor = Color(0x14FFFFFF);

  static const List<BoxShadow> cardOuterKeyline = [
    BoxShadow(
      color: Color(0x66000000),
      blurRadius: 0,
      spreadRadius: 1,
    ),
  ];

  static const List<BoxShadow> previewHalo = [
    BoxShadow(
      color: Color(0x99000000),
      blurRadius: 0,
      spreadRadius: 2,
    ),
  ];

  final Color well;
  final Color card;
  final Color rest;
  final Color dimmed;
  final Color activeRim;
}

class _TvHudDockStyle extends _TvHudCinemaStyle {
  const _TvHudDockStyle();

  static const Duration _motion = Duration(milliseconds: 120);

  static const TvHudColors _defaultColors = TvHudColors(
    primary: Color(0xFFAFC6FF),
    onPrimary: Color(0xFF122D5F),
    primaryContainer: Color(0xFF2F4578),
    onPrimaryContainer: Color(0xFFDAE2FF),
    surface: Color(0xFF141720),
    onSurface: Colors.white,
    onSurfaceMuted: Color(0xB8FFFFFF),
  );

  @override
  String get id => 'dock';

  @override
  String get name => '质感';

  @override
  TvHudMenuForm get menuForm => TvHudMenuForm.rightList;

  @override
  bool get usesOptionGrid => false;

  @override
  double optionMinItemExtent({required bool info}) => info ? 36.0 : 52.0;

  @override
  double optionRowChrome({required bool info}) => info ? 10.0 : 22.0;

  @override
  double optionFontSize({required bool info}) => info ? 14.5 : 15.5;

  @override
  double optionSubtitleFontSize({required bool info}) => info ? 14.5 : 12.2;

  @override
  double optionWidth({required bool wide, required bool info}) => 450.0;

  @override
  int get subtitleLiftPadding => 264;

  @override
  double get topRightSpacing => 3.0;

  @override
  double bottomRowSpacing({required bool showLabels}) => 3.0;

  @override
  double? bottomCellWidth(double available, int count, bool iconOnly) {
    if (count == 0) return null;
    if (iconOnly) return 56.0;
    // Card horizontal chrome: (16 padding + 1 specular rim) * 2 = 34 px.
    final double inner = math.max(0.0, available - 34.0);
    final double natural = (inner - 3.0 * (count - 1)) / count;
    return math.max(156.0, natural);
  }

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
    fontSize: 22.0,
    height: 1.24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
  );

  @override
  TextStyle subtitleStyle(TvHudColors colors) => TextStyle(
    color: colors.primary,
    fontSize: 14.0,
    height: 1.28,
    fontWeight: FontWeight.w500,
  );

  static BoxDecoration _cardDecoration(_DockPalette palette) => BoxDecoration(
    color: palette.card,
    borderRadius: BorderRadius.circular(24.0),
    border: Border.all(color: _DockPalette.cardRim, width: 1.0),
    boxShadow: _DockPalette.cardOuterKeyline,
  );

  static Color _surfaceFill(
    _DockPalette palette,
    TvHudColors colors,
    TvHudButtonLook look,
  ) => look.focused
      ? colors.primary
      : look.active
      ? colors.primaryContainer
      : look.dimmed
      ? palette.dimmed
      : palette.rest;

  static Color _surfaceRim(_DockPalette palette, TvHudButtonLook look) =>
      look.focused
      ? Colors.transparent
      : look.active
      ? palette.activeRim
      : look.dimmed
      ? _DockPalette.dimmedRim
      : _DockPalette.restRim;

  static Color _surfaceInk(TvHudColors colors, TvHudButtonLook look) =>
      look.focused
      ? colors.onPrimary
      : look.dimmed
      ? Colors.white38
      : look.active
      ? colors.onPrimaryContainer
      : Colors.white;

  @override
  Widget buildHudOverlay(
    BuildContext context,
    TvHudColors colors,
    TvHudOverlayData data,
  ) {
    final _DockPalette palette = _DockPalette.of(colors);
    final ValueListenable<TvHudSeekState?>? listenable = data.seekListenable;

    Widget dim(Widget child) => listenable == null
        ? child
        : ValueListenableBuilder<TvHudSeekState?>(
            valueListenable: listenable,
            child: child,
            builder: (_, TvHudSeekState? seek, Widget? child) => AnimatedOpacity(
              duration: _motion,
              opacity: seek == null ? 1.0 : 0.5,
              child: child,
            ),
          );

    final Widget title = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [data.title, ?data.subtitle],
    );
    final Widget bottom = dim(data.bottomRow);
    final TvHudSeekPreview? preview = data.seekPreview;

    return _CinemaHudEntrance(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(48.0, 27.0, 48.0, 27.0),
              padding: const EdgeInsets.fromLTRB(16.0, 15.0, 16.0, 15.0),
              decoration: _cardDecoration(palette),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 11.0,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    spacing: 16.0,
                    children: [
                      Expanded(
                        child: listenable == null
                            ? title
                            : _DockHeaderSlot(
                                listenable: listenable,
                                duration: _motion,
                                title: title,
                                seekBuilder: (TvHudSeekState seek) =>
                                    _seekTime(seek, colors, palette),
                              ),
                      ),
                      dim(data.topRightGroup),
                    ],
                  ),
                  if (data.buttonsAboveBar) bottom,
                  ?data.timeBar,
                  if (!data.buttonsAboveBar) bottom,
                ],
              ),
            ),
            if (listenable != null && preview != null)
              Positioned.fill(
                left: 48.0,
                right: 48.0,
                top: 27.0,
                child: IgnorePointer(
                  child: ValueListenableBuilder<TvHudSeekState?>(
                    valueListenable: listenable,
                    builder: (_, TvHudSeekState? seek, _) {
                      if (seek == null) return const SizedBox.shrink();
                      final int posSec = seek.target.inSeconds;
                      final int duration = seek.duration.inMilliseconds;
                      final double progress = duration > 0
                          ? (seek.target.inMilliseconds / duration).clamp(
                              0.0,
                              1.0,
                            )
                          : 0.0;
                      return ListenableBuilder(
                        listenable: preview,
                        builder: (_, _) {
                          if (!preview.shouldReserveSpaceFor(posSec)) {
                            return const SizedBox.shrink();
                          }
                          return CustomSingleChildLayout(
                            delegate: _DockSeekPreviewDelegate(
                              fraction: progress,
                              gapAbove: 12.0,
                              trackLeftInset: 108.0,
                              trackRightInset: 90.0,
                            ),
                            child: _TvSeekPreviewImage(
                              preview: preview,
                              targetSeconds: posSec,
                              borderColor: colors.primary,
                              borderWidth: 2.0,
                              borderRadius: BorderRadius.circular(16.0),
                              shadows: _DockPalette.previewHalo,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _seekTime(
    TvHudSeekState seek,
    TvHudColors colors,
    _DockPalette palette,
  ) {
    final String deltaText = seek.delta == null
        ? ''
        : _TvHudCinemaStyle._formatSeekDelta(seek.delta!);
    return Row(
      key: TvPlayerHud.seekPreviewKey,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 10.0,
      children: [
        Container(
          width: 32.0,
          height: 32.0,
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            shape: BoxShape.circle,
            border: Border.all(color: palette.activeRim, width: 1.0),
          ),
          alignment: Alignment.center,
          child: Icon(
            seek.forward
                ? Icons.fast_forward_rounded
                : Icons.fast_rewind_rounded,
            size: 20.0,
            color: colors.onPrimaryContainer,
          ),
        ),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              DurationUtils.formatDuration(seek.target.inSeconds),
              style: const TextStyle(
                fontSize: 40.0,
                height: 1.0,
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        if (deltaText.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10.0,
              vertical: 4.0,
            ),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(999.0),
              border: Border.all(color: palette.activeRim, width: 1.0),
            ),
            child: Text(
              deltaText,
              style: TextStyle(
                color: colors.onPrimaryContainer,
                fontSize: 14.0,
                height: 1.1,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    );
  }

  @override
  bool get inlineTimes => true;

  @override
  bool get accentBar => true;

  @override
  Widget buildTimeBar(
    BuildContext context,
    TvHudColors colors,
    TvHudBarLook look,
  ) {
    final _DockPalette palette = _DockPalette.of(colors);
    final TvHudSeekState? seek = look.seek;
    final bool seeking = seek != null;
    final bool activeBar = look.focused || seeking;
    const double slotHeight = 20.0;
    final bool inverted = accentBar && activeBar;
    final Color textColor = inverted ? colors.onPrimary : Colors.white;
    final Color durationColor = inverted
        ? colors.onPrimary
        : const Color(0xBDFFFFFF);
    final Color progressColor = inverted ? colors.onPrimary : colors.primary;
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
    final bool hasCurve = dmTrend != null && dmTrend.isNotEmpty;
    final List<Segment>? segmentList = look.segmentList;
    final List<ViewPointSegment>? chapterList = look.chapterList;
    final String? activeChapter = seeking
        ? _TvHudCinemaStyle._chapterTitleAt(chapterList, ratio)
        : null;

    final TextStyle elapsedStyle = TextStyle(
      color: textColor,
      fontSize: 15.5,
      height: 1.0,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final TextStyle durationStyle = elapsedStyle.copyWith(color: durationColor);

    final Widget elapsed = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 6.0,
      children: [
        Icon(
          look.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          color: textColor,
          size: 18.0,
        ),
        Text(DurationUtils.formatDuration(posSec), style: elapsedStyle),
      ],
    );
    final Widget duration = Text(
      DurationUtils.formatDuration(durSec),
      style: durationStyle,
    );

    final Widget track = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasCurve)
          Transform.translate(
            offset: Offset(0.0, (slotHeight - trackHeight) / 2),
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
                          ? progressColor.withValues(alpha: 0.2)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        SizedBox(
          height: slotHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                height: trackHeight,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(trackHeight / 2),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: inverted
                            ? colors.onPrimary.withValues(alpha: 0.3)
                            : const Color(0x42FFFFFF),
                      ),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: bufRatio,
                        child: ColoredBox(
                          color: inverted
                              ? progressColor.withValues(alpha: 0.45)
                              : const Color(0x4DFFFFFF),
                        ),
                      ),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: ratio,
                        child: ColoredBox(color: progressColor),
                      ),
                      if (segmentList != null && segmentList.isNotEmpty)
                        _TvHudCinemaStyle._segmentMarks(
                          segmentList,
                          trackHeight,
                        ),
                      if (chapterList != null && chapterList.isNotEmpty)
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
                Positioned.fill(
                  child: CustomSingleChildLayout(
                    delegate: _TimeBarKnobDelegate(fraction: ratio),
                    child: buildTimeBarKnob(colors, inverted: inverted),
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    final double sideTopPad = hasCurve ? 30.0 : 0.0;
    final Widget barRow = Row(
      spacing: 12.0,
      children: [
        Padding(
          padding: EdgeInsets.only(top: sideTopPad),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: slotHeight),
            child: Align(
              alignment: Alignment.center,
              widthFactor: 1.0,
              child: elapsed,
            ),
          ),
        ),
        Expanded(child: track),
        Padding(
          padding: EdgeInsets.only(top: sideTopPad),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: slotHeight),
            child: Align(
              alignment: Alignment.center,
              widthFactor: 1.0,
              child: duration,
            ),
          ),
        ),
      ],
    );

    final Color chapterColor = inverted
        ? colors.onPrimary.withValues(alpha: 0.86)
        : colors.primary;
    final Widget content = activeChapter == null
        ? barRow
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              barRow,
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 4.0,
                  children: [
                    Icon(
                      Icons.bookmark_rounded,
                      size: 13.0,
                      color: chapterColor,
                    ),
                    Flexible(
                      child: Text(
                        activeChapter,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.0,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                          color: chapterColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

    return Container(
      padding: EdgeInsets.fromLTRB(16.0, hasCurve ? 8.0 : 6.0, 16.0, 8.0),
      constraints: const BoxConstraints(minHeight: 46.0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: activeBar ? colors.primary : palette.well,
        borderRadius: BorderRadius.circular(hasCurve ? 20.0 : 23.0),
        border: Border.all(
          width: 1.0,
          color: activeBar ? Colors.transparent : _DockPalette.wellRim,
        ),
        boxShadow: activeBar
            ? [
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.22),
                  blurRadius: 0,
                  spreadRadius: 3,
                ),
              ]
            : null,
      ),
      child: content,
    );
  }

  @override
  Widget buildButton(
    BuildContext context,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final _DockPalette palette = _DockPalette.of(colors);
    return switch (look.surface) {
      TvHudButtonSurface.hud => _buildDockHudButton(
        context,
        palette,
        colors,
        look,
      ),
      TvHudButtonSurface.menu => _buildDockMenuRow(
        context,
        palette,
        colors,
        look,
      ),
      TvHudButtonSurface.optionList => _buildDockOptionRow(
        palette,
        colors,
        look,
      ),
      TvHudButtonSurface.dialog => _buildDockDialogPill(palette, colors, look),
      TvHudButtonSurface.infoRow => _buildDockInfoRow(colors, look),
      TvHudButtonSurface.quick => super.buildButton(context, colors, look),
    };
  }

  Widget _buildDockHudButton(
    BuildContext context,
    _DockPalette palette,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final _DockEnds? ends = context
        .dependOnInheritedWidgetOfExactType<_DockEnds>();
    final Color ink = _surfaceInk(colors, look);
    final Color fill = _surfaceFill(palette, colors, look);
    final Color rim = _surfaceRim(palette, look);
    final double outerRadius = look.compact ? 19.0 : 21.0;
    Radius corner(bool? end) =>
        Radius.circular(look.focused || (end ?? true) ? outerRadius : 7.0);
    final BorderRadius radius = BorderRadius.horizontal(
      left: corner(ends?.first),
      right: corner(ends?.last),
    );
    final double iconSize = look.iconOnly
        ? (look.compact ? 20.0 : 21.0)
        : 17.0;

    return AnimatedContainer(
      duration: _motion,
      height: look.compact ? 38.0 : 42.0,
      width: look.iconOnly ? (look.compact ? 46.0 : 56.0) : null,
      padding: EdgeInsets.symmetric(horizontal: look.iconOnly ? 0.0 : 9.0),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: Border.all(color: rim, width: 1.0),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6.0,
        children: [
          if (look.tripleProgress case final double progress?)
            SizedBox.square(
              dimension: look.iconOnly ? (look.compact ? 19.0 : 20.0) : 17.0,
              child: CircularProgressIndicator(
                value: progress,
                color: ink,
                strokeWidth: 2.0,
              ),
            )
          else if (look.icon != null)
            Icon(look.icon, size: iconSize, color: ink),
          if (!look.iconOnly)
            Flexible(child: _hudButtonLabel(colors, look, ink)),
        ],
      ),
    );
  }

  Widget _hudButtonLabel(
    TvHudColors colors,
    TvHudButtonLook look,
    Color ink,
  ) {
    final FontWeight primaryWeight = look.focused
        ? FontWeight.w700
        : FontWeight.w600;
    final bool hasValue = look.value != null && look.value!.isNotEmpty;
    if (!hasValue || look.labelFormat == TvHudLabelFormat.nameOnly) {
      return Text(
        look.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14.2,
          height: 1.15,
          fontWeight: primaryWeight,
          color: ink,
        ),
      );
    }

    final Color mutedInk = look.focused
        ? colors.onPrimary.withValues(alpha: 0.80)
        : look.active
        ? colors.onPrimaryContainer.withValues(alpha: 0.78)
        : look.dimmed
        ? const Color(0x59FFFFFF)
        : const Color(0xB3FFFFFF);

    return switch (look.labelFormat) {
      TvHudLabelFormat.colon => Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: look.name,
              style: TextStyle(
                fontSize: 12.8,
                height: 1.15,
                fontWeight: FontWeight.w500,
                color: mutedInk,
              ),
            ),
            const TextSpan(
              text: ' ',
              style: TextStyle(fontSize: 10.0),
            ),
            TextSpan(
              text: look.value,
              style: TextStyle(
                fontSize: 14.2,
                height: 1.15,
                fontWeight: primaryWeight,
                color: ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      TvHudLabelFormat.parens => Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: look.name,
              style: TextStyle(
                fontSize: 14.2,
                height: 1.15,
                fontWeight: primaryWeight,
                color: ink,
              ),
            ),
            const TextSpan(
              text: ' ',
              style: TextStyle(fontSize: 10.0),
            ),
            TextSpan(
              text: look.value,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.15,
                fontWeight: FontWeight.w500,
                color: mutedInk,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      TvHudLabelFormat.nameOnly => Text(
        look.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14.2,
          height: 1.15,
          fontWeight: primaryWeight,
          color: ink,
        ),
      ),
    };
  }

  Widget _buildDockMenuRow(
    BuildContext context,
    _DockPalette palette,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final _DockEnds? ends = context
        .dependOnInheritedWidgetOfExactType<_DockEnds>();
    final Color ink = _surfaceInk(colors, look);
    final Color fill = _surfaceFill(palette, colors, look);
    final Color rim = _surfaceRim(palette, look);
    final Color valueInk = look.focused
        ? colors.onPrimary.withValues(alpha: 0.85)
        : look.active
        ? colors.onPrimaryContainer
        : look.dimmed
        ? Colors.white38
        : const Color(0xB8FFFFFF);
    Radius corner(bool? end) =>
        Radius.circular(look.focused ? 24.0 : ((end ?? true) ? 16.0 : 6.0));
    final BorderRadius radius = BorderRadius.vertical(
      top: corner(ends?.first),
      bottom: corner(ends?.last),
    );
    final bool hasValue = look.value != null && look.value!.isNotEmpty;

    return AnimatedContainer(
      duration: _motion,
      constraints: const BoxConstraints(minHeight: 44.0),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: Border.all(color: rim, width: 1.0),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        spacing: 10.0,
        children: [
          if (look.tripleProgress case final double progress?)
            SizedBox(
              width: 20.0,
              child: Center(
                child: SizedBox.square(
                  dimension: 18.0,
                  child: CircularProgressIndicator(
                    value: progress,
                    color: ink,
                    strokeWidth: 2.0,
                  ),
                ),
              ),
            )
          else if (look.icon != null)
            SizedBox(
              width: 20.0,
              child: Icon(look.icon, size: 19.0, color: ink),
            ),
          Expanded(
            child: Text(
              look.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.0,
                height: 1.15,
                color: ink,
                fontWeight: look.focused ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (hasValue)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 118.0),
              child: Text(
                look.value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 13.8,
                  height: 1.15,
                  color: valueInk,
                  fontWeight: look.focused ? FontWeight.w700 : FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            )
          else if (look.active)
            Icon(
              Icons.check_rounded,
              size: 17.0,
              color: look.focused ? colors.onPrimary : colors.onPrimaryContainer,
            ),
        ],
      ),
    );
  }

  Widget _buildDockOptionRow(
    _DockPalette palette,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final bool hasCustomIcon =
        look.icon != null &&
        look.icon != Icons.radio_button_checked_rounded &&
        look.icon != Icons.radio_button_off_rounded;
    final Color ink = _surfaceInk(colors, look);
    final Color fill = _surfaceFill(palette, colors, look);
    final Color rim = _surfaceRim(palette, look);
    final Color subColor = look.focused
        ? colors.onPrimary.withValues(alpha: 0.78)
        : look.dimmed
        ? Colors.white38
        : const Color(0xA6FFFFFF);

    return AnimatedContainer(
      duration: _motion,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(look.focused ? 26.0 : 14.0),
        border: Border.all(color: rim, width: 1.0),
      ),
      child: Row(
        spacing: 10.0,
        children: [
          if (hasCustomIcon) Icon(look.icon, size: 19.0, color: ink),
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
                    fontSize: 15.5,
                    height: 1.18,
                    color: ink,
                    fontWeight: look.focused
                        ? FontWeight.w700
                        : look.active
                        ? FontWeight.w600
                        : FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (look.subtitle case final String subtitle?)
                  Text(
                    subtitle,
                    maxLines: '\n'.allMatches(subtitle).length + 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.2,
                      height: 1.25,
                      color: subColor,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
          if (look.active)
            Container(
              width: 22.0,
              height: 22.0,
              decoration: BoxDecoration(
                color: look.focused
                    ? Colors.transparent
                    : colors.primary.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.check_rounded,
                size: look.focused ? 20.0 : 15.0,
                color: look.focused
                    ? colors.onPrimary
                    : colors.onPrimaryContainer,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDockDialogPill(
    _DockPalette palette,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final Color ink = _surfaceInk(colors, look);
    final Color fill = _surfaceFill(palette, colors, look);
    final Color rim = _surfaceRim(palette, look);
    return AnimatedContainer(
      duration: _motion,
      constraints: const BoxConstraints(minHeight: 36.0),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(color: rim, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6.0,
        children: [
          if (look.icon != null) Icon(look.icon, size: 17.0, color: ink),
          Text(
            look.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: ink,
              fontSize: 14.0,
              height: 1.15,
              fontWeight: look.focused ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDockInfoRow(TvHudColors colors, TvHudButtonLook look) {
    final Color labelColor = look.focused
        ? colors.onPrimary.withValues(alpha: 0.78)
        : const Color(0x9EFFFFFF);
    final Color valueColor = look.focused ? colors.onPrimary : Colors.white;
    return AnimatedContainer(
      duration: _motion,
      alignment: Alignment.centerLeft,
      constraints: const BoxConstraints(minHeight: 36.0),
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: look.focused ? colors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        spacing: 12.0,
        children: [
          SizedBox(
            width: 110.0,
            child: Text(
              look.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: labelColor,
                fontSize: 14.0,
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
                fontSize: 14.5,
                height: 1.2,
                fontWeight: look.focused ? FontWeight.w700 : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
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
  ) {
    final _DockPalette palette = _DockPalette.of(colors);
    return Container(
      key: TvPlayerHud.focusLabelKey,
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
      decoration: BoxDecoration(
        color: palette.rest,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: _DockPalette.focusLabelRim, width: 1.0),
        boxShadow: _DockPalette.cardOuterKeyline,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13.8,
          height: 1.15,
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }

  @override
  Widget buildSeekDisplay(
    BuildContext context,
    TvHudColors colors,
    TvHudSeekState seek, {
    TvHudSeekPreview? seekPreview,
  }) {
    final _DockPalette palette = _DockPalette.of(colors);
    return IgnorePointer(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (seekPreview case final TvHudSeekPreview preview?)
              _TvSeekPreviewImage(
                preview: preview,
                targetSeconds: seek.target.inSeconds,
                borderColor: colors.primary,
                borderWidth: 2.0,
                borderRadius: BorderRadius.circular(14.0),
                shadows: _DockPalette.previewHalo,
                bottomSpacing: 10.0,
              ),
            Container(
              key: TvPlayerHud.seekPreviewKey,
              padding: const EdgeInsets.symmetric(
                horizontal: 22.0,
                vertical: 12.0,
              ),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(26.0),
                border: Border.all(color: _DockPalette.cardRim, width: 1.0),
                boxShadow: _DockPalette.cardOuterKeyline,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10.0,
                children: [
                  Icon(
                    seek.forward
                        ? Icons.fast_forward_rounded
                        : Icons.fast_rewind_rounded,
                    color: colors.primary,
                    size: 26.0,
                  ),
                  Text(
                    seek.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22.0,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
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
  }

  Widget _panel(
    Key key,
    double width,
    _DockPalette palette,
    Widget child,
  ) => _CinemaFadeIn(
    child: Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(top: 27.0, right: 48.0, bottom: 27.0),
        child: SizedBox(
          key: key,
          width: width,
          height: double.infinity,
          child: Container(
            padding: const EdgeInsets.all(14.0),
            decoration: _cardDecoration(palette),
            child: Material(
              type: MaterialType.transparency,
              child: child,
            ),
          ),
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
    final _DockPalette palette = _DockPalette.of(colors);
    return _panel(
      TvPlayerHud.menuPanelKey,
      350.0,
      palette,
      _DockScrollHint(
        fadeColor: palette.card,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, (:group, :entries)) in groups.indexed) ...[
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    12.0,
                    index == 0 ? 2.0 : 11.0,
                    12.0,
                    5.0,
                  ),
                  child: Text(
                    group.label,
                    style: TextStyle(
                      fontSize: 12.8,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: colors.primary,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 3.0,
                  children: _dockGroup(entries),
                ),
              ],
            ],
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
    final _DockPalette palette = _DockPalette.of(colors);
    return _panel(
      TvPlayerHud.optionListKey,
      optionWidth(wide: wide, info: info),
      palette,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6.0, 2.0, 0.0, 10.0),
            child: Row(
              spacing: 10.0,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20.0,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ...actions,
              ],
            ),
          ),
          const Divider(
            height: 1.0,
            thickness: 1.0,
            color: _DockPalette.dividerColor,
          ),
          const SizedBox(height: 8.0),
          Expanded(
            child: _DockScrollHint(
              fadeColor: palette.card,
              child: content,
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
      padding: const EdgeInsets.fromLTRB(8.0, 6.0, 8.0, 4.0),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: colors.primary,
          fontSize: 12.8,
          height: 1.2,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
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
  }) {
    final _DockPalette palette = _DockPalette.of(colors);
    final bool solid = focused || carried;
    final Color ink = solid ? colors.onPrimary : Colors.white;
    final Widget pill = AnimatedContainer(
      duration: _motion,
      constraints: const BoxConstraints(minHeight: 40.0),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: solid ? colors.primary : palette.rest,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: solid ? Colors.transparent : _DockPalette.restRim,
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8.0,
        children: [
          Icon(
            carried ? Icons.open_with_rounded : icon,
            size: 19.0,
            color: ink,
          ),
          Text(
            title,
            style: TextStyle(
              color: ink,
              fontSize: 14.8,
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
  }) {
    final _DockPalette palette = _DockPalette.of(colors);
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420.0),
        decoration: _cardDecoration(palette),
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
    );
  }
}

/// Latches the resting title's measured height right before seek starts so
/// swapping [title] for the seek readout keeps [TvPlayerHud.titleKey]
/// genuinely unmounted during seek with 0 px vertical card bounce.
class _DockHeaderSlot extends StatefulWidget {
  const _DockHeaderSlot({
    required this.listenable,
    required this.duration,
    required this.title,
    required this.seekBuilder,
  });

  final ValueListenable<TvHudSeekState?> listenable;
  final Duration duration;
  final Widget title;
  final Widget Function(TvHudSeekState seek) seekBuilder;

  @override
  State<_DockHeaderSlot> createState() => _DockHeaderSlotState();
}

class _DockHeaderSlotState extends State<_DockHeaderSlot> {
  final GlobalKey _titleWrapKey = GlobalKey(debugLabel: 'dockTitleWrap');
  double _latchedHeight = 0.0;
  bool _wasSeeking = false;

  @override
  void initState() {
    super.initState();
    _wasSeeking = widget.listenable.value != null;
    widget.listenable.addListener(_onSeekChanged);
  }

  @override
  void didUpdateWidget(_DockHeaderSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable) {
      oldWidget.listenable.removeListener(_onSeekChanged);
      _wasSeeking = widget.listenable.value != null;
      widget.listenable.addListener(_onSeekChanged);
    }
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_onSeekChanged);
    super.dispose();
  }

  void _onSeekChanged() {
    final bool seeking = widget.listenable.value != null;
    if (seeking && !_wasSeeking) {
      final RenderObject? ro = _titleWrapKey.currentContext?.findRenderObject();
      if (ro is RenderBox && ro.hasSize && ro.size.height > 0.0) {
        _latchedHeight = ro.size.height;
      }
    }
    _wasSeeking = seeking;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final TvHudSeekState? seek = widget.listenable.value;
    return AnimatedSwitcher(
      duration: widget.duration,
      layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) =>
          Stack(
            alignment: Alignment.centerLeft,
            children: [
              ...previousChildren,
              ?currentChild,
            ],
          ),
      child: seek == null
          ? KeyedSubtree(
              key: _titleWrapKey,
              child: widget.title,
            )
          : ConstrainedBox(
              key: const ValueKey<String>('dockSeekSlot'),
              constraints: BoxConstraints(minHeight: _latchedHeight),
              child: Align(
                alignment: Alignment.centerLeft,
                child: widget.seekBuilder(seek),
              ),
            ),
    );
  }
}

/// Maps seek [fraction] across the inner track span (`[trackLeftInset,
/// width - trackRightInset]`) so the `M28.8` preview card centers above the
/// playhead knob while clamping strictly inside the card's 48 px safe zone.
class _DockSeekPreviewDelegate extends SingleChildLayoutDelegate {
  const _DockSeekPreviewDelegate({
    required this.fraction,
    required this.gapAbove,
    required this.trackLeftInset,
    required this.trackRightInset,
  });

  final double fraction;
  final double gapAbove;
  final double trackLeftInset;
  final double trackRightInset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(Size(constraints.maxWidth, double.infinity));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final double clampedFraction = fraction.clamp(0.0, 1.0);
    final double trackWidth = math.max(
      0.0,
      size.width - trackLeftInset - trackRightInset,
    );
    final double centerX = trackWidth > 0.0
        ? trackLeftInset + trackWidth * clampedFraction
        : size.width * clampedFraction;
    final double left = (centerX - childSize.width / 2).clamp(
      0.0,
      math.max(0.0, size.width - childSize.width),
    );
    return Offset(left, -childSize.height - gapAbove);
  }

  @override
  bool shouldRelayout(_DockSeekPreviewDelegate oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.gapAbove != gapAbove ||
      oldDelegate.trackLeftInset != trackLeftInset ||
      oldDelegate.trackRightInset != trackRightInset;
}

/// Paints a zero-blur bottom gradient fade + subtle chevron whenever a docked
/// scrollable has more content below the viewport (`extentAfter > 2`).
class _DockScrollHint extends StatefulWidget {
  const _DockScrollHint({
    required this.fadeColor,
    required this.child,
  });

  final Color fadeColor;
  final Widget child;

  @override
  State<_DockScrollHint> createState() => _DockScrollHintState();
}

class _DockScrollHintState extends State<_DockScrollHint> {
  bool _hasMore = false;

  void _updateMetrics(ScrollMetrics metrics) {
    final bool next = metrics.extentAfter > 2.0;
    if (next != _hasMore && mounted) {
      setState(() => _hasMore = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (ScrollMetricsNotification notification) {
        if (notification.depth == 0) {
          _updateMetrics(notification.metrics);
        }
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification notification) {
          if (notification.depth == 0) {
            _updateMetrics(notification.metrics);
          }
          return false;
        },
        child: Stack(
          children: [
            widget.child,
            if (_hasMore)
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                height: 28.0,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          widget.fadeColor.withValues(alpha: 0.0),
                          widget.fadeColor,
                        ],
                      ),
                    ),
                    child: const Align(
                      alignment: Alignment.bottomCenter,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16.0,
                        color: Colors.white38,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
