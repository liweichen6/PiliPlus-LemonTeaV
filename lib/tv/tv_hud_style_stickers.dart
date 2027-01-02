part of 'tv_player_hud.dart';

class _TvHudStickersStyle extends _TvHudCinemaStyle {
  const _TvHudStickersStyle();

  static const _paper = Color(0xFFDDD6C4);
  static const _ink = Color(0xFF10131C);
  static const _sheet = Color(0xFF262C40);
  static const _yellow = Color(0xFFFFD166);
  static const _blue = Color(0xFF8FB0FF);
  static const _palette = TvHudColors(
    primary: Color(0xFFFF86A8),
    onPrimary: _ink,
    primaryContainer: _blue,
    onPrimaryContainer: _ink,
    surface: _sheet,
    onSurface: Colors.white,
    onSurfaceMuted: Colors.white70,
  );
  static const _tilt = -math.pi / 90;
  static const _motion = Duration(milliseconds: 120);

  @override
  String get id => 'stickers';
  @override
  String get name => '波普';
  @override
  TvHudArrangement get arrangement => TvHudArrangement.splitTopBottom;
  @override
  double get topRightSpacing => 7;
  @override
  TvHudColors colorsFor(BuildContext context) {
    final scheme = TvHudColorResolver.resolveScheme(context: context);
    return scheme == null ? _palette : TvHudColors.fromColorScheme(scheme);
  }

  @override
  TextStyle titleStyle(TvHudColors colors) =>
      super.titleStyle(colors).copyWith(color: _ink, fontSize: 22);
  @override
  TextStyle subtitleStyle(TvHudColors colors) =>
      super.subtitleStyle(colors).copyWith(color: const Color(0xFF454959));

  static BoxDecoration _sticker(Color color, {double radius = 14}) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: _ink, width: 3),
        boxShadow: const [BoxShadow(color: _ink, offset: Offset(0, 4))],
      );

  @override
  Widget buildHudOverlay(
    BuildContext context,
    TvHudColors colors,
    TvHudOverlayData data,
  ) {
    final seek = data.seekListenable;
    Widget hideOnSeek(Widget child) => seek == null
        ? child
        : ValueListenableBuilder<TvHudSeekState?>(
            valueListenable: seek,
            child: child,
            builder: (_, value, child) => IgnorePointer(
              ignoring: value != null,
              child: AnimatedOpacity(
                opacity: value == null ? 1 : 0,
                duration: _motion,
                child: child,
              ),
            ),
          );
    return _CinemaHudEntrance(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 27),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            hideOnSeek(
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 20,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Container(
                        decoration: _sticker(_paper),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 5,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [data.title, ?data.subtitle],
                        ),
                      ),
                    ),
                  ),
                  data.topRightGroup,
                ],
              ),
            ),
            const Spacer(),
            if (data.buttonsAboveBar) ...[
              hideOnSeek(data.bottomRow),
              if (data.timeBar != null) const SizedBox(height: 20),
            ],
            ?data.timeBar,
            if (!data.buttonsAboveBar) data.bottomRow,
          ],
        ),
      ),
    );
  }

  @override
  Widget buildButton(
    BuildContext context,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final menu = look.surface == TvHudButtonSurface.menu;
    if (!menu && look.surface != TvHudButtonSurface.hud) {
      return super.buildButton(context, colors, look);
    }
    final fill = look.focused
        ? colors.primary
        : look.active
        ? colors.primaryContainer
        : menu
        ? IconTheme.of(context).color!
        : _paper;
    final ink = look.focused
        ? colors.onPrimary
        : look.active
        ? colors.onPrimaryContainer
        : look.dimmed
        ? const Color(0xFF505364)
        : _ink;
    final compact = look.compact;
    final value = look.value ?? (look.active ? '开' : null);
    // Reserve the enlarged size inside the scroll viewport, including the
    // tilted corners and hard edge. Focus never moves a neighbour.
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 2 : 8),
      child: AnimatedScale(
        duration: _motion,
        scale: look.focused ? 1 : 1 / 1.14,
        child: AnimatedRotation(
          duration: _motion,
          turns: look.focused ? _tilt / (2 * math.pi) : 0,
          child: AnimatedContainer(
            duration: _motion,
            height: menu
                ? 60
                : compact
                ? 40
                : 48,
            width: look.iconOnly ? (compact ? 40 : 48) : null,
            padding: EdgeInsets.symmetric(
              horizontal: look.iconOnly
                  ? 0
                  : menu
                  ? 7
                  : 13,
            ),
            decoration: _sticker(fill),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 7,
              children: [
                if (look.tripleProgress case final progress?)
                  SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      value: progress,
                      color: ink,
                      strokeWidth: 2,
                    ),
                  )
                else if (look.icon != null)
                  Icon(look.icon, color: ink, size: 21),
                if (menu)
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
                            fontSize: 16,
                            height: 1.1,
                            color: ink,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (value != null)
                          Text(
                            value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.1,
                              color: ink,
                            ),
                          ),
                      ],
                    ),
                  )
                else if (!look.iconOnly)
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 350),
                      child: Text(
                        look.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          height: 1.1,
                          fontWeight: FontWeight.bold,
                          color: ink,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildMenuPanel(
    BuildContext context,
    TvHudColors colors, {
    required List<({TvHudMenuGroup group, List<Widget> entries})> groups,
  }) {
    const fills = [
      _blue,
      _yellow,
      Color(0xFF8FE0B4),
      Color(0xFFCDB4FF),
      _paper,
    ];
    return _CinemaFadeIn(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          key: TvPlayerHud.menuPanelKey,
          color: _sheet,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 27),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                for (final (:group, :entries) in groups)
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          group.label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: fills[group.index],
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Flexible(
                          child: IconTheme(
                            data: IconThemeData(color: fills[group.index]),
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: entries,
                              ),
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
    );
  }

  @override
  Widget buildTimeBar(
    BuildContext context,
    TvHudColors colors,
    TvHudBarLook look,
  ) {
    final seek = look.seek;
    final lit = look.focused || seek != null;
    final duration = seek != null && seek.duration.inSeconds > 0
        ? seek.duration.inSeconds
        : look.duration;
    final position = seek?.target.inSeconds ?? look.position;
    final ratio = duration > 0 ? (position / duration).clamp(0.0, 1.0) : 0.0;
    final buffered = look.duration > 0
        ? (look.buffered / look.duration).clamp(0.0, 1.0)
        : 0.0;
    // The ink frame adds 3 px on each side of the inset track.
    const trackHeight = 10.0;
    const railHeight = trackHeight + 2 * 3;
    const barHeight = 40.0;
    final diameter = lit ? 36.0 : 32.0;
    final played = colors.primary;
    final icon = look.isPlaying
        ? Icons.pause_rounded
        : Icons.play_arrow_rounded;
    Widget time(int seconds, {bool elapsed = false}) => Container(
      decoration: _sticker(_paper),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (elapsed) Icon(icon, color: _ink, size: 18),
          Text(
            DurationUtils.formatDuration(seconds),
            style: const TextStyle(
              color: _ink,
              fontSize: 18,
              height: 1.2,
              fontFeatures: [FontFeature.tabularFigures()],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
    return Row(
      spacing: 8,
      children: [
        time(look.position, elapsed: true),
        Expanded(
          child: LayoutBuilder(
            builder: (_, constraints) {
              final width = constraints.maxWidth;
              final center = (ratio * width).clamp(
                diameter / 2,
                math.max(diameter / 2, width - diameter / 2),
              );
              return SizedBox(
                height: barHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (look.dmTrend case final samples?)
                      Positioned(
                        bottom: (barHeight + railHeight) / 2,
                        left: 0,
                        right: 0,
                        height: 30,
                        child: CustomPaint(
                          key: TvPlayerHud.dmChartKey,
                          painter: _CinemaDmCurvePainter(
                            samples: samples,
                            progress: ratio,
                            background: _paper.withValues(alpha: .34),
                            color: played,
                          ),
                        ),
                      ),
                    Container(
                      height: railHeight,
                      decoration: _sticker(_sheet),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: buffered,
                              child: const ColoredBox(color: Colors.white30),
                            ),
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: ratio,
                              child: ColoredBox(color: played),
                            ),
                            if (look.segmentList case final segments?)
                              _TvHudCinemaStyle._segmentMarks(
                                segments,
                                trackHeight,
                              ),
                            if (look.chapterList case final chapters?)
                              CustomPaint(
                                key: TvPlayerHud.chapterMarksKey,
                                painter: _CinemaChapterMarksPainter(
                                  segments: chapters,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: center - diameter / 2,
                      child: Container(
                        width: diameter,
                        height: diameter,
                        decoration: _sticker(
                          played,
                          radius: diameter / 2,
                        ),
                        child: Icon(
                          seek == null
                              ? icon
                              : seek.forward
                              ? Icons.fast_forward_rounded
                              : Icons.fast_rewind_rounded,
                          color: colors.onPrimary,
                          size: 22,
                        ),
                      ),
                    ),
                    if (seek != null) ...[
                      Positioned(
                        left: center - 10,
                        bottom: 42,
                        child: CustomPaint(
                          size: const Size(20, 22),
                          painter: _StickerTail(colors.primary),
                        ),
                      ),
                      Positioned.fill(
                        child: CustomSingleChildLayout(
                          delegate: _SeekPillPositionDelegate(
                            fraction: ratio,
                            gapAbove: 21,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              if (look.seekPreview case final preview?)
                                Transform.rotate(
                                  angle: _tilt,
                                  child: _TvSeekPreviewImage(
                                    preview: preview,
                                    targetSeconds: seek.target.inSeconds,
                                    borderColor: _ink,
                                    borderWidth: 3.0,
                                    borderRadius: BorderRadius.circular(14.0),
                                    shadows: const [
                                      BoxShadow(
                                        color: _ink,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                    bottomSpacing: 8.0,
                                  ),
                                ),
                              _bubble(
                                colors,
                                seek,
                                _TvHudCinemaStyle._chapterTitleAt(
                                  look.chapterList,
                                  ratio,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
        time(duration),
      ],
    );
  }

  Widget _bubble(TvHudColors colors, TvHudSeekState seek, String? chapter) {
    final delta = seek.delta == null
        ? ''
        : _TvHudCinemaStyle._formatSeekDelta(seek.delta!);
    return Transform.rotate(
      angle: _tilt,
      child: Container(
        key: TvPlayerHud.seekPreviewKey,
        decoration: _sticker(colors.primary, radius: 20),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 14,
          children: [
            Flexible(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  DurationUtils.formatDuration(seek.target.inSeconds),
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: 42,
                    height: 1.1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            if (chapter != null || delta.isNotEmpty)
              Flexible(
                child: Text(
                  [if (delta.isNotEmpty) delta, ?chapter].join('\n'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: 16,
                    height: 1.1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StickerTail extends CustomPainter {
  const _StickerTail(this.fill);
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = _TvHudStickersStyle._ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
  }

  @override
  bool shouldRepaint(_StickerTail oldDelegate) => fill != oldDelegate.fill;
}
