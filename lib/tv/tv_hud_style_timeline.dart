part of 'tv_player_hud.dart';

// M28.4 / M28.13. Broadcast-monitor hardware deck (`监看`) sharing the
// all-at-bottom layout contract and focus behavior of 无界. Only the readout
// listens to the decoder; no polling, no blur, and no repeating animations.
Widget? _timelineReadout(
  TvExoFacts? facts,
  VideoDetailController? video,
  TvHudColors colors,
) {
  if (facts == null && video == null) return null;
  Widget line() {
    final codec = facts?.videoCodecs;
    final height = facts?.height;
    final fps = facts?.frameRate ?? facts?.measuredFps;
    final audio = video?.currentAudioQa;
    final parts = <({String text, bool highlight})>[
      if (codec != null && codec.isNotEmpty)
        (
          text: switch (codec.split('.').first) {
            'dvhe' || 'dvh1' => 'HEVC',
            'dav1' => 'AV1',
            'dvav' || 'dva1' => 'AVC',
            _ => TvExoCodec.name(codec),
          },
          highlight: false,
        ),
      if (height != null && height > 0)
        (
          text: switch (height) {
            2160 => '4K',
            4320 => '8K',
            _ => '${height}P',
          },
          highlight: true,
        )
      else if (video?.currentVideoQa.value case final quality?)
        (text: quality.shortDesc, highlight: true),
      if (fps != null && fps.isFinite && fps > 0)
        (
          text: '${fps.toStringAsFixed(fps == fps.round() ? 0 : 1)} fps',
          highlight: false,
        ),
      if (facts?.hdr case final hdr? when hdr.isNotEmpty)
        () {
          final label = hdr == 'dolbyVision' ? 'DV' : hdr.toUpperCase();
          return (text: label, highlight: label != 'SDR');
        }(),
      if (audio != null)
        (
          text: audio == AudioQuality.hiRes ? 'Hi-Res' : audio.desc,
          highlight: audio == AudioQuality.hiRes,
        ),
    ];
    return Text.rich(
      TextSpan(
        style: const TextStyle(
          fontSize: 12.5,
          height: 1.2,
          letterSpacing: 0.45,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        children: [
          for (int i = 0; i < parts.length; i++) ...[
            if (i > 0)
              const TextSpan(
                text: ' · ',
                style: TextStyle(
                  color: _TvHudTimelineStyle._sepDot,
                  fontWeight: FontWeight.w500,
                ),
              ),
            TextSpan(
              text: parts[i].text,
              style: TextStyle(
                color: parts[i].highlight
                    ? colors.primary
                    : _TvHudTimelineStyle._specSilver,
                fontWeight: parts[i].highlight
                    ? FontWeight.w700
                    : FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  return facts == null
      ? line()
      : ListenableBuilder(listenable: facts, builder: (_, _) => line());
}

class _TvHudTimelineStyle extends _TvHudCinemaStyle {
  const _TvHudTimelineStyle();

  static const _deck = Color(0xFF0D1017);
  static const _cell = Color(0xFF151A25);
  static const _cellBorder = Color(0xFF273042);
  static const _cellDimmed = Color(0xFF11151F);
  static const _cellDimmedBorder = Color(0xFF1F2636);
  static const _deckRule = Color(0xFF232B3B);
  static const _infoRule = Color(0xFF1D2433);
  static const _trackBg = Color(0xFF252C3B);
  static const _trackBuf = Color(0xFF566075);
  static const _muted = Color(0xFFA3ACC0);
  static const _specSilver = Color(0xFFD6DCE8);
  static const _sepDot = Color(0xFF535E75);
  static const _chapterInk = Color(0xFFE6EAF3);
  static const _ledInactive = Color(0xFF333D52);
  static const _radius = BorderRadius.all(Radius.circular(5));
  static const _gap = 6.0;

  static Color _cellActiveBg(TvHudColors colors) =>
      Color.alphaBlend(colors.primary.withValues(alpha: 0.08), _cell);

  static Widget _chassisAccentEdge(TvHudColors colors) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ColoredBox(
        color: colors.primary.withValues(alpha: 0.85),
        child: const SizedBox(height: 1.5),
      ),
      const ColoredBox(
        color: _deckRule,
        child: SizedBox(height: 1),
      ),
    ],
  );

  @override
  TvHudColors colorsFor(BuildContext context) {
    final scheme = TvHudColorResolver.resolveScheme(context: context);
    if (scheme != null) return TvHudColors.fromColorScheme(scheme);
    return const TvHudColors(
      primary: TvHudColorResolver.timelineAccent,
      onPrimary: Color(0xFF1A1403),
      primaryContainer: Color(0xFF574419),
      onPrimaryContainer: Color(0xFFFFE4A5),
      surface: _deck,
      onSurface: Colors.white,
      onSurfaceMuted: _muted,
    );
  }

  static const time = TextStyle(
    color: Colors.white,
    fontSize: 16.5,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.35,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  @override
  String get id => 'timeline';
  @override
  String get name => '监看';
  @override
  double get topRightSpacing => _gap;
  @override
  double bottomRowSpacing({required bool showLabels}) => _gap;
  @override
  double bottomCellWidth(double available, int count, bool iconOnly) {
    final columns = count.clamp(1, iconOnly ? 12 : 5);
    return (available - _gap * (columns - 1)) / columns;
  }

  @override
  int get optionColumns => 3;
  @override
  int get subtitleLiftPadding => 266;

  @override
  double optionFontSize({required bool info}) => info ? 14.5 : 15.8;

  @override
  double optionSubtitleFontSize({required bool info}) => info ? 14.5 : 12.9;

  @override
  TextStyle titleStyle(TvHudColors colors) => const TextStyle(
    color: Colors.white,
    fontSize: 22.5,
    height: 1.24,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
  );

  @override
  TextStyle subtitleStyle(TvHudColors colors) => const TextStyle(
    color: _muted,
    fontSize: 13.5,
    height: 1.25,
    fontWeight: FontWeight.w500,
  );

  static Widget _buildSeekChassis({
    required TvHudColors colors,
    required TvHudSeekPreview? preview,
    required int targetSeconds,
    required Widget Function({required bool fixedWidth}) flagBuilder,
  }) {
    Widget withoutPreview() => DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: _deck, width: 1.0),
        borderRadius: _radius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4.0),
          child: flagBuilder(fixedWidth: false),
        ),
      ),
    );

    if (preview == null) return withoutPreview();
    return ListenableBuilder(
      listenable: preview,
      builder: (_, _) {
        if (!preview.shouldReserveSpaceFor(targetSeconds)) {
          return withoutPreview();
        }
        return ClipRRect(
          borderRadius: _radius,
          child: SizedBox(
            width: TvHudSeekPreview.maxPreviewWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: TvHudSeekPreview.maxPreviewWidth,
                  height: TvHudSeekPreview.previewHeight,
                  child: Stack(
                    children: [
                      _TvSeekPreviewImage(
                        preview: preview,
                        targetSeconds: targetSeconds,
                        fixedWidth: TvHudSeekPreview.maxPreviewWidth,
                        borderOverride: const Border(
                          top: BorderSide(color: _deck, width: 1.5),
                          left: BorderSide(color: _deck, width: 1.5),
                          right: BorderSide(color: _deck, width: 1.5),
                          bottom: BorderSide(color: _deck, width: 1.0),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _TimelineSeekBezelPainter(
                              color: colors.primary.withValues(alpha: 0.9),
                              strokeWidth: 1.5,
                              radius: 5.0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                flagBuilder(fixedWidth: true),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _buildOpenSeekFlag(
    TvHudColors colors,
    TvHudSeekState seek, {
    required bool fixedWidth,
  }) {
    final int pos = seek.target.inSeconds;
    final String deltaText = seek.delta != null
        ? _TvHudCinemaStyle._formatSeekDelta(seek.delta!)
        : '';
    return Container(
      key: TvPlayerHud.seekPreviewKey,
      width: fixedWidth ? TvHudSeekPreview.maxPreviewWidth : null,
      color: colors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 8,
          children: [
            Icon(
              seek.forward
                  ? Icons.fast_forward_rounded
                  : Icons.fast_rewind_rounded,
              size: 20,
              color: colors.onPrimary,
            ),
            Text(
              DurationUtils.formatDuration(pos),
              style: TextStyle(
                color: colors.onPrimary,
                fontSize: 21.0,
                height: 1.15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                fontFeatures: const [FontFeature.tabularFigures()],
                decoration: TextDecoration.none,
              ),
            ),
            if (deltaText.isNotEmpty) ...[
              ColoredBox(
                color: colors.onPrimary.withValues(alpha: 0.28),
                child: const SizedBox(width: 1, height: 14),
              ),
              Text(
                deltaText,
                style: TextStyle(
                  color: colors.onPrimary.withValues(alpha: 0.82),
                  fontSize: 13.5,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _buildPositionedOpenSeek({
    required TvHudColors colors,
    required TvHudSeekState seek,
    required TvHudSeekPreview? preview,
    required double gapAbove,
  }) {
    final int durationMs = seek.duration.inMilliseconds;
    final double progress = durationMs > 0
        ? (seek.target.inMilliseconds / durationMs).clamp(0.0, 1.0)
        : 0.0;
    return CustomSingleChildLayout(
      delegate: _SeekPillPositionDelegate(
        fraction: progress,
        gapAbove: gapAbove,
      ),
      child: _buildSeekChassis(
        colors: colors,
        preview: preview,
        targetSeconds: seek.target.inSeconds,
        flagBuilder: ({required bool fixedWidth}) =>
            _buildOpenSeekFlag(colors, seek, fixedWidth: fixedWidth),
      ),
    );
  }

  @override
  Widget buildHudOverlay(
    BuildContext context,
    TvHudColors colors,
    TvHudOverlayData data,
  ) {
    final above = data.buttonsAboveBar && !data.isLive;
    final header = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 46),
      child: Row(
        spacing: 18,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [data.title, ?data.subtitle],
            ),
          ),
          data.topRightGroup,
        ],
      ),
    );
    return _CinemaHudEntrance(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!above) ?data.timeBar,
                if (data.isLive || above) _chassisAccentEdge(colors),
                ColoredBox(
                  color: _deck,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      48,
                      above || data.isLive ? 10 : 7,
                      48,
                      27,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header,
                        const SizedBox(height: 10),
                        data.bottomRow,
                        if (above && data.timeBar != null) ...[
                          const SizedBox(height: 6),
                          const ColoredBox(
                            color: _deckRule,
                            child: SizedBox(height: 1),
                          ),
                          const SizedBox(height: 8),
                          data.timeBar!,
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // When `buttonsAboveBar` puts the time bar at the bottom of the
            // deck (or when there is no time bar), anchor the seek module
            // above the whole deck so it never overlaps the header or controls.
            if ((above || data.timeBar == null) && data.seekListenable != null)
              Positioned.fill(
                left: 48,
                right: 48,
                child: IgnorePointer(
                  child: ValueListenableBuilder<TvHudSeekState?>(
                    valueListenable: data.seekListenable!,
                    builder: (_, seek, _) {
                      if (seek == null) return const SizedBox.shrink();
                      return _buildPositionedOpenSeek(
                        colors: colors,
                        seek: seek,
                        preview: data.seekPreview,
                        gapAbove: 8.0,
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

  @override
  Widget buildButton(
    BuildContext context,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final menu = look.surface == TvHudButtonSurface.menu;
    final hud = look.surface == TvHudButtonSurface.hud;
    final info = look.surface == TvHudButtonSurface.infoRow;
    final option = look.surface == TvHudButtonSurface.optionList;
    final dialog = look.surface == TvHudButtonSurface.dialog;
    final quick = look.surface == TvHudButtonSurface.quick;

    final Color iconColor = look.focused
        ? colors.onPrimary
        : look.dimmed
        ? Colors.white38
        : look.active
        ? colors.primary
        : _muted;
    final Color keyLabelColor = look.focused
        ? colors.onPrimary.withValues(alpha: 0.82)
        : look.dimmed
        ? Colors.white38
        : _muted;
    final Color valueColor = look.focused
        ? colors.onPrimary
        : look.dimmed
        ? Colors.white54
        : look.active && look.value != null
        ? colors.primary
        : Colors.white;

    if (quick) {
      final Color bg = look.focused
          ? colors.primary
          : look.dimmed
          ? _cellDimmed
          : look.active
          ? _cellActiveBg(colors)
          : _cell;
      final Color borderColor = look.focused
          ? colors.primary
          : look.dimmed
          ? _cellDimmedBorder
          : look.active
          ? colors.primary.withValues(alpha: 0.42)
          : _cellBorder;
      return Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: borderColor, width: 1.0),
        ),
        child: Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [
            if (look.icon != null)
              Center(
                child: Icon(look.icon, size: 19, color: iconColor),
              ),
            if (look.active && !look.focused)
              Positioned(
                bottom: 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(1),
                  ),
                  child: const SizedBox(width: 12, height: 2),
                ),
              ),
          ],
        ),
      );
    }

    if (info) {
      return Container(
        alignment: Alignment.centerLeft,
        padding: look.focused
            ? const EdgeInsets.fromLTRB(12, 0, 12, 1)
            : const EdgeInsets.symmetric(horizontal: 12),
        decoration: look.focused
            ? BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(4),
              )
            : const BoxDecoration(
                color: Colors.transparent,
                border: Border(bottom: BorderSide(color: _infoRule, width: 1)),
              ),
        child: Row(
          spacing: 12,
          children: [
            SizedBox(
              width: 130,
              child: Text(
                look.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.0,
                  height: 1.15,
                  fontWeight: FontWeight.w500,
                  color: keyLabelColor,
                ),
              ),
            ),
            Expanded(
              child: Text(
                look.subtitle ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                  color: look.focused ? colors.onPrimary : Colors.white,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final Color bg = look.focused
        ? colors.primary
        : look.dimmed
        ? _cellDimmed
        : look.active
        ? _cellActiveBg(colors)
        : _cell;
    final Color borderColor = look.focused
        ? colors.primary
        : look.dimmed
        ? (look.active
              ? colors.primary.withValues(alpha: 0.42)
              : _cellDimmedBorder)
        : look.active
        ? colors.primary.withValues(alpha: 0.42)
        : _cellBorder;

    final bool isRadioIcon =
        option &&
        (look.icon == Icons.radio_button_checked_rounded ||
            look.icon == Icons.radio_button_off_rounded);
    final Widget? leading = switch (look.tripleProgress) {
      final double p? => SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(
          value: p,
          strokeWidth: 2,
          color: look.focused ? colors.onPrimary : Colors.white,
        ),
      ),
      null when isRadioIcon => SizedBox(
        width: 10,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: look.focused
                  ? (look.active ? colors.onPrimary : Colors.transparent)
                  : (look.active ? colors.primary : _ledInactive),
              borderRadius: BorderRadius.circular(1.5),
            ),
            child: SizedBox(width: 3, height: look.active ? 18 : 8),
          ),
        ),
      ),
      null =>
        look.icon == null
            ? null
            : Icon(
                look.icon,
                color: iconColor,
                size: menu || option || dialog ? 18 : 21,
              ),
    };

    Widget row(Widget text) => Row(
      spacing: menu ? 8 : 10,
      children: [
        ?leading,
        Expanded(child: text),
      ],
    );

    final Widget child;
    if (option) {
      child = row(
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              look.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: optionFontSize(info: false),
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: valueColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (look.subtitle case final sub?)
              Text(
                sub,
                maxLines: sub.split('\n').length,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: optionSubtitleFontSize(info: false),
                  height: 1.15,
                  fontWeight: FontWeight.w500,
                  color: keyLabelColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
      );
    } else if (dialog) {
      child = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 6,
        children: [
          ?leading,
          Text(
            look.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.15,
              fontWeight: FontWeight.w600,
              color: look.focused ? colors.onPrimary : Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      );
    } else if (look.iconOnly && leading != null) {
      child = Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: [
          Center(child: leading),
          if (look.active && !look.focused)
            Positioned(
              bottom: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(1),
                ),
                child: const SizedBox(width: 14, height: 2),
              ),
            ),
        ],
      );
    } else if (look.value case final value?) {
      child = row(
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              look.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: menu ? 11.5 : 12.0,
                height: 1.12,
                fontWeight: FontWeight.w500,
                color: keyLabelColor,
              ),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: menu ? 15.0 : 17.0,
                height: 1.12,
                fontWeight: FontWeight.w700,
                color: valueColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    } else {
      child = row(
        Text(
          look.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: menu ? 14.5 : 16.0,
            height: 1.15,
            fontWeight: menu && !look.focused
                ? FontWeight.w600
                : FontWeight.w700,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    return Container(
      width: hud && look.compact ? 46 : null,
      height: menu
          ? 53
          : hud
          ? look.compact
                ? 42
                : 58
          : null,
      constraints: dialog ? const BoxConstraints(minHeight: 36) : null,
      alignment: look.iconOnly
          ? Alignment.center
          : menu || hud || option
          ? Alignment.centerLeft
          : null,
      padding: look.iconOnly
          ? EdgeInsets.zero
          : dialog
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 6)
          : EdgeInsets.symmetric(horizontal: menu ? 10 : 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: _radius,
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: child,
    );
  }

  @override
  Widget buildFocusLabel(
    BuildContext context,
    TvHudColors colors,
    String label,
  ) => Container(
    key: TvPlayerHud.focusLabelKey,
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
    decoration: BoxDecoration(
      color: _deck,
      borderRadius: BorderRadius.circular(4),
      border: Border.all(
        color: colors.primary.withValues(alpha: 0.75),
        width: 1.0,
      ),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 13.5,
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
    final above = look.buttonsAboveBar;
    final seek = look.seek;
    final pos = seek?.target.inSeconds ?? look.position;
    final duration = seek != null && seek.duration.inSeconds > 0
        ? seek.duration.inSeconds
        : look.duration;
    double fraction(int seconds) =>
        duration > 0 ? (seconds / duration).clamp(0.0, 1.0) : 0.0;
    final double progress = seek != null && seek.duration.inMilliseconds > 0
        ? (seek.target.inMilliseconds / seek.duration.inMilliseconds).clamp(
            0.0,
            1.0,
          )
        : fraction(pos);
    final focused = look.focused || seek != null;
    final chapter = _TvHudCinemaStyle._chapterTitleAt(
      look.chapterList,
      progress,
    );
    final samples = look.dmTrend;
    final hasSamples = samples != null && samples.isNotEmpty;
    final curveHeight = above ? 30.0 : 60.0;
    final inset = above ? 0.0 : 48.0;
    const needleWidth = 10.0;
    const crownHeadroom = 4.0;
    final bladeTop = hasSamples ? -curveHeight : -4.0;

    Widget fill(double width, Color color) => FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: width,
      child: ColoredBox(color: color),
    );

    final track = SizedBox(
      height: 7,
      child: LayoutBuilder(
        builder: (_, constraints) {
          final trackWidth = constraints.maxWidth;
          final double needleLeft = (progress * trackWidth - needleWidth / 2)
              .clamp(0.0, math.max(0.0, trackWidth - needleWidth))
              .toDouble();
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              const ColoredBox(color: _trackBg),
              fill(fraction(look.buffered), _trackBuf),
              fill(progress, colors.primary),
              if (look.segmentList case final segments?)
                _TvHudCinemaStyle._segmentMarks(segments, 7),
              if (look.chapterList case final chapters?)
                CustomPaint(
                  key: TvPlayerHud.chapterMarksKey,
                  painter: _CinemaChapterMarksPainter(segments: chapters),
                ),
              Positioned(
                left: needleLeft,
                top: bladeTop - crownHeadroom,
                bottom: -1.0,
                width: needleWidth,
                child: CustomPaint(
                  painter: _TimelinePlayheadPainter(
                    focused: focused,
                    crownHeadroom: crownHeadroom,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    final readoutRow = Row(
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 3,
          child: look.readout ?? const SizedBox.shrink(),
        ),
        if (chapter != null)
          Expanded(
            flex: 2,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(1),
                    ),
                    child: const SizedBox(width: 2, height: 10),
                  ),
                  Flexible(
                    child: Text(
                      chapter,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _chapterInk,
                        fontSize: 13.5,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              look.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 16,
              color: focused ? colors.primary : Colors.white,
            ),
            const SizedBox(width: 6),
            Text(DurationUtils.formatDuration(pos), style: time),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Text(
                '/',
                style: time.copyWith(
                  color: _sepDot,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              DurationUtils.formatDuration(duration),
              style: time.copyWith(
                color: _muted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );

    final barColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasSamples)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: SizedBox(
              key: TvPlayerHud.dmChartKey,
              height: curveHeight,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _TimelineDmCurvePainter(
                    samples: samples,
                    progress: progress,
                    color: colors.primary,
                    unplayedFill: above
                        ? const Color(0x1EFFFFFF)
                        : const Color(0xC810141E),
                  ),
                ),
              ),
            ),
          )
        else if (!above)
          _chassisAccentEdge(colors),
        ColoredBox(
          color: _deck,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  if (hasSamples && !above)
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: ColoredBox(
                        color: _deckRule,
                        child: SizedBox(height: 1),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: inset),
                    child: track,
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: inset),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 7),
                    readoutRow,
                    if (!above) ...[
                      const SizedBox(height: 5),
                      const ColoredBox(
                        color: _deckRule,
                        child: SizedBox(height: 1),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (above || seek == null) return barColumn;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        barColumn,
        Positioned.fill(
          left: inset,
          right: inset,
          child: IgnorePointer(
            child: _buildPositionedOpenSeek(
              colors: colors,
              seek: seek,
              preview: look.seekPreview,
              gapAbove: hasSamples ? 4.0 : 8.0,
            ),
          ),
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
  }) {
    final int pos = seek.target.inSeconds;
    Widget buildPlate({required bool fixedWidth}) => Container(
      key: TvPlayerHud.seekPreviewKey,
      width: fixedWidth ? TvHudSeekPreview.maxPreviewWidth : null,
      color: colors.primary,
      padding: fixedWidth
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6)
          : const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 8,
          children: [
            Icon(
              seek.forward
                  ? Icons.fast_forward_rounded
                  : Icons.fast_rewind_rounded,
              size: 22,
              color: colors.onPrimary,
            ),
            Text(
              seek.text,
              style: TextStyle(
                color: colors.onPrimary,
                fontSize: 20.0,
                height: 1.15,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
    return IgnorePointer(
      child: Center(
        child: _buildSeekChassis(
          colors: colors,
          preview: seekPreview,
          targetSeconds: pos,
          flagBuilder: buildPlate,
        ),
      ),
    );
  }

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
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        decoration: BoxDecoration(
          color: _deck,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _cellBorder, width: 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: children,
        ),
      ),
    ),
  );

  Widget _panel(Key key, Widget child, {double? maxHeight}) => _CinemaFadeIn(
    child: Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        key: key,
        color: _deck,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: _deckRule, width: 1.0)),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: maxHeight ?? double.infinity,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(48, 18, 48, 27),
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
  }) => _panel(
    TvPlayerHud.menuPanelKey,
    SizedBox(
      height: 392,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: _gap,
        children: [
          for (final (:group, :entries) in groups)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    spacing: 6,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(1),
                        ),
                        child: const SizedBox(width: 2, height: 12),
                      ),
                      Expanded(
                        child: Text(
                          group.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 14.0,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const ColoredBox(
                    color: _deckRule,
                    child: SizedBox(height: 1),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: _gap,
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
  );

  @override
  Widget buildOptionListPanel(
    BuildContext context,
    TvHudColors colors, {
    required String title,
    required bool wide,
    bool info = false,
    required Widget content,
    required List<Widget> actions,
  }) => _panel(
    TvPlayerHud.optionListKey,
    maxHeight: info
        ? math.max(0.0, MediaQuery.sizeOf(context).height - 27.0)
        : null,
    Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: _deckRule, width: 1.0)),
          ),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DefaultTextStyle.merge(
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              child: Row(
                spacing: 10,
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
                        fontSize: 19.5,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
          ),
        ),
        Flexible(child: content),
      ],
    ),
  );

  @override
  Widget buildOptionHeader(
    BuildContext context,
    TvHudColors colors,
    String title,
  ) => Align(
    alignment: Alignment.bottomLeft,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(1),
            ),
            child: const SizedBox(width: 2, height: 11),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.max(0.0, MediaQuery.sizeOf(context).width - 140),
            ),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.primary,
                fontSize: 13.0,
                height: 1.2,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const Expanded(
            child: ColoredBox(
              color: _deckRule,
              child: SizedBox(height: 1),
            ),
          ),
        ],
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
    color: _deck,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(48, 27, 48, 27),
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
    final active = focused || carried;
    return Container(
      decoration: BoxDecoration(
        color: active ? colors.primary : _cell,
        borderRadius: _radius,
        border: Border.all(
          color: carried
              ? Colors.white
              : focused
              ? colors.primary
              : _cellBorder,
          width: carried ? 2.0 : 1.0,
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: carried ? 9 : 10,
        vertical: carried ? 7 : 8,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(
            carried ? Icons.open_with_rounded : icon,
            size: 20,
            color: active ? colors.onPrimary : colors.primary,
          ),
          Text(
            title,
            style: TextStyle(
              color: active ? colors.onPrimary : Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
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
    backgroundColor: _deck,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: const BorderSide(color: _cellBorder, width: 1.0),
    ),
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
                color: _muted,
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

/// Draws the broadcast-monitor oscilloscope 高能进度条 waveform:
/// unplayed fill with a `1 px` slate contour (`#7398A6C0`) for crisp legibility
/// over both dark charts and bright scenes, and a played gradient fill
/// (`0.34 -> 0.08`) topped with a `1.75 px` accent trace.
class _TimelineDmCurvePainter extends CustomPainter {
  const _TimelineDmCurvePainter({
    required this.samples,
    required this.progress,
    required this.color,
    required this.unplayedFill,
  });

  static const Color _unplayedContour = Color(0x7398A6C0);

  final List<double> samples;
  final double progress;
  final Color color;
  final Color unplayedFill;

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

    canvas
      ..drawPath(
        areaPath,
        Paint()
          ..color = unplayedFill
          ..style = PaintingStyle.fill,
      )
      ..drawPath(
        linePath,
        Paint()
          ..color = _unplayedContour
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

    final double clipW = size.width * progress.clamp(0.0, 1.0);
    if (clipW > 0.0) {
      final Rect bounds = Offset.zero & size;
      canvas
        ..save()
        ..clipRect(Rect.fromLTWH(0.0, -2.0, clipW, size.height + 4.0))
        ..drawPath(
          areaPath,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: 0.34),
                color.withValues(alpha: 0.08),
              ],
            ).createShader(bounds)
            ..style = PaintingStyle.fill,
        )
        ..drawPath(
          linePath,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.75
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_TimelineDmCurvePainter oldDelegate) =>
      oldDelegate.unplayedFill != unplayedFill ||
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      !identical(oldDelegate.samples, samples);
}

/// Paints the fixed-width (`10 px`) precision broadcast playhead: a `2 px`
/// white blade flanked by `1 px` `#0D1017` contrast rails, topped when focused
/// by a `10 × 5 px` inverted-trapezoid crown flush with the seek tally flag.
class _TimelinePlayheadPainter extends CustomPainter {
  const _TimelinePlayheadPainter({
    required this.focused,
    required this.crownHeadroom,
  });

  final bool focused;
  final double crownHeadroom;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= crownHeadroom) return;
    final double cx = size.width / 2;

    // 4 px dark contrast rail bed (1 px on each side of the 2 px white core)
    // and 2 px white blade core.
    canvas
      ..drawRect(
        Rect.fromLTRB(cx - 2.0, crownHeadroom, cx + 2.0, size.height),
        Paint()..color = _TvHudTimelineStyle._deck,
      )
      ..drawRect(
        Rect.fromLTRB(cx - 1.0, crownHeadroom, cx + 1.0, size.height),
        Paint()..color = Colors.white,
      );

    if (focused) {
      // 10 x 5 px inverted-trapezoid crown spanning y = 0 .. crownHeadroom + 1.
      final double right = size.width - 0.5;
      final double crownBottom = crownHeadroom + 0.5;
      final Path crown = Path()
        ..moveTo(0.5, 0.5)
        ..lineTo(right, 0.5)
        ..lineTo(right, 2.0)
        ..lineTo(cx + 2.0, crownBottom)
        ..lineTo(cx - 2.0, crownBottom)
        ..lineTo(0.5, 2.0)
        ..close();
      canvas
        ..drawPath(crown, Paint()..color = Colors.white)
        ..drawPath(
          crown,
          Paint()
            ..color = _TvHudTimelineStyle._deck
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..strokeJoin = StrokeJoin.miter,
        )
        // Seamless white bridge from crown into blade core.
        ..drawRect(
          Rect.fromLTRB(
            cx - 1.0,
            crownHeadroom - 0.5,
            cx + 1.0,
            crownBottom + 1.0,
          ),
          Paint()..color = Colors.white,
        );
    }
  }

  @override
  bool shouldRepaint(_TimelinePlayheadPainter oldDelegate) =>
      oldDelegate.focused != focused ||
      oldDelegate.crownHeadroom != crownHeadroom;
}

/// Paints the `1.5 px` top/left/right rounded bezel around `监看`'s seek
/// preview viewport while leaving the `1 px` `#0D1017` bottom gasket intact.
class _TimelineSeekBezelPainter extends CustomPainter {
  const _TimelineSeekBezelPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final double half = strokeWidth / 2;
    final double r = math.max(0.0, radius - half);
    final double right = size.width - half;
    final Path path = Path()
      ..moveTo(half, size.height)
      ..lineTo(half, half + r)
      ..arcToPoint(
        Offset(half + r, half),
        radius: Radius.circular(r),
      )
      ..lineTo(right - r, half)
      ..arcToPoint(
        Offset(right, half + r),
        radius: Radius.circular(r),
      )
      ..lineTo(right, size.height);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt,
    );
  }

  @override
  bool shouldRepaint(_TimelineSeekBezelPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.radius != radius;
}
