part of 'tv_player_hud.dart';

// M28.4. Use the same all-at-bottom layout contract and shared panels as 无界.
// Only the readout listens to the decoder. No polling or additional player calls.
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
    final parts = [
      if (codec != null && codec.isNotEmpty)
        switch (codec.split('.').first) {
          'dvhe' || 'dvh1' => 'HEVC',
          'dav1' => 'AV1',
          'dvav' || 'dva1' => 'AVC',
          _ => TvExoCodec.name(codec),
        },
      if (height != null && height > 0)
        switch (height) {
          2160 => '4K',
          4320 => '8K',
          _ => '${height}P',
        }
      else if (video?.currentVideoQa.value case final quality?)
        quality.shortDesc,
      if (fps != null && fps.isFinite && fps > 0)
        '${fps.toStringAsFixed(fps == fps.round() ? 0 : 1)} fps',
      if (facts?.hdr case final hdr?)
        hdr == 'dolbyVision' ? 'DV' : hdr.toUpperCase(),
      if (audio != null) audio == AudioQuality.hiRes ? 'Hi-Res' : audio.desc,
    ];
    return Text(
      parts.join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: colors.primary,
        fontSize: 13,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  return facts == null
      ? line()
      : ListenableBuilder(listenable: facts, builder: (_, _) => line());
}

class _TvHudTimelineStyle extends _TvHudCinemaStyle {
  const _TvHudTimelineStyle();

  static const _deck = Color(0xFF0D1017);
  static const _cell = Color(0xFF1C2230);
  static const _line = Color(0xFF2A303D);
  static const _muted = Color(0xFFA9B0C0);
  static const _radius = BorderRadius.all(Radius.circular(7));
  static const _gap = 6.0;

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
    fontSize: 17,
    height: 1.25,
    fontWeight: FontWeight.w600,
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
  int get subtitleLiftPadding => 260;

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
                if (data.isLive || above)
                  ColoredBox(
                    color: colors.primary,
                    child: const SizedBox(height: 2),
                  ),
                ColoredBox(
                  color: _deck,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(48, 6, 48, 27),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 9,
                      children: [
                        header,
                        data.bottomRow,
                        if (above) ?data.timeBar,
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // Anchor the flag above the whole deck in either button arrangement.
            if (data.seekListenable case final listenable?)
              Positioned.fill(
                left: 48,
                right: 48,
                child: IgnorePointer(
                  child: ValueListenableBuilder<TvHudSeekState?>(
                    valueListenable: listenable,
                    builder: (_, seek, _) {
                      if (seek == null) return const SizedBox.shrink();
                      final duration = seek.duration.inMilliseconds;
                      final progress = duration > 0
                          ? seek.target.inMilliseconds / duration
                          : 0.0;
                      final pos = seek.target.inSeconds;
                      final preview = data.seekPreview;
                      Widget buildFlag({required bool fixedWidth}) => Container(
                        key: TvPlayerHud.seekPreviewKey,
                        width: fixedWidth
                            ? TvHudSeekPreview.maxPreviewWidth
                            : null,
                        color: colors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 5,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: [
                              Icon(
                                seek.forward
                                    ? Icons.fast_forward_rounded
                                    : Icons.fast_rewind_rounded,
                                color: colors.onPrimary,
                              ),
                              Text(
                                DurationUtils.formatDuration(pos),
                                style: time.copyWith(
                                  fontSize: 22.5,
                                  color: colors.onPrimary,
                                ),
                              ),
                              if (seek.delta case final delta?)
                                Text(
                                  _TvHudCinemaStyle._formatSeekDelta(delta),
                                  style: time.copyWith(
                                    fontSize: 14,
                                    color: colors.onPrimary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                      return CustomSingleChildLayout(
                        delegate: _SeekPillPositionDelegate(
                          fraction: progress,
                          gapAbove: 6,
                        ),
                        child: preview == null
                            ? buildFlag(fixedWidth: false)
                            : ListenableBuilder(
                                listenable: preview,
                                builder: (_, _) {
                                  final bool showPreview =
                                      preview.shouldReserveSpace;
                                  return Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      if (showPreview)
                                        _TvSeekPreviewImage(
                                          preview: preview,
                                          targetSeconds: pos,
                                          fixedWidth:
                                              TvHudSeekPreview.maxPreviewWidth,
                                          borderOverride: Border(
                                            top: BorderSide(
                                              color: colors.primary,
                                              width: 3,
                                            ),
                                            left: BorderSide(
                                              color: colors.primary,
                                              width: 3,
                                            ),
                                            right: BorderSide(
                                              color: colors.primary,
                                              width: 3,
                                            ),
                                          ),
                                        ),
                                      buildFlag(fixedWidth: showPreview),
                                    ],
                                  );
                                },
                              ),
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
    if (look.surface == TvHudButtonSurface.quick) {
      return super.buildButton(context, colors, look);
    }
    final fg = look.focused
        ? colors.onPrimary
        : look.dimmed
        ? Colors.white54
        : Colors.white;
    final muted = look.focused
        ? colors.onPrimary.withValues(alpha: .78)
        : look.active
        ? colors.primary
        : _muted;
    final icon = switch (look.tripleProgress) {
      final double p? => SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(value: p, strokeWidth: 2, color: fg),
      ),
      null =>
        look.icon == null
            ? null
            : Icon(
                look.icon,
                color: muted,
                size: menu || option ? 19 : 22,
              ),
    };
    Widget label(
      String text,
      double size, {
      bool small = false,
      int lines = 1,
    }) => Text(
      text,
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: size,
        height: menu ? 1.04 : 1.12,
        fontWeight: small ? FontWeight.w500 : FontWeight.w700,
        color: small ? muted : fg,
      ),
    );
    Widget row(Widget text) => Row(
      spacing: menu ? 8 : 10,
      children: [
        ?icon,
        Expanded(child: text),
      ],
    );
    final Widget child;
    if (info) {
      child = Row(
        spacing: 12,
        children: [
          SizedBox(width: 130, child: label(look.name, 15, small: true)),
          Expanded(child: label(look.subtitle ?? '', 15)),
        ],
      );
    } else if (option) {
      child = row(
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label(look.label, optionFontSize(info: false)),
            if (look.subtitle case final sub?)
              label(
                sub,
                optionSubtitleFontSize(info: false),
                small: true,
                lines: sub.split('\n').length,
              ),
          ],
        ),
      );
    } else if (look.surface == TvHudButtonSurface.dialog) {
      child = label(look.label, 15);
    } else if (look.iconOnly && icon != null) {
      child = Center(child: icon);
    } else if (look.value case final value?) {
      child = row(
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label(look.name, 12.5, small: true),
            label(value, 17.5),
          ],
        ),
      );
    } else {
      child = row(label(look.label, 16.5));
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
      alignment: info || menu || hud || option ? Alignment.centerLeft : null,
      padding: look.iconOnly
          ? EdgeInsets.zero
          : EdgeInsets.symmetric(
              horizontal: menu ? 9 : 12,
              vertical: look.surface == TvHudButtonSurface.dialog ? 6 : 0,
            ),
      decoration: BoxDecoration(
        color: look.focused ? colors.primary : _cell,
        borderRadius: _radius,
      ),
      child: child,
    );
  }

  @override
  Widget buildTimeBar(
    BuildContext context,
    TvHudColors colors,
    TvHudBarLook look,
  ) {
    final above = look.buttonsAboveBar;
    final seek = look.seek;
    final pos = seek?.target.inSeconds ?? look.position;
    final duration = look.duration;
    double fraction(int seconds) =>
        duration > 0 ? (seconds / duration).clamp(0.0, 1.0) : 0;
    final progress = fraction(pos);
    final focused = look.focused || seek != null;
    final chapter = _TvHudCinemaStyle._chapterTitleAt(
      look.chapterList,
      progress,
    );
    final samples = look.dmTrend;
    final curveHeight = above ? 30.0 : 60.0;
    final inset = above ? 0.0 : 48.0;
    Widget fill(double width, Color color) => FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: width,
      child: ColoredBox(color: color),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (samples != null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: SizedBox(
              key: TvPlayerHud.dmChartKey,
              height: curveHeight,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _CinemaDmCurvePainter(
                    samples: samples,
                    progress: progress,
                    color: colors.primary,
                    background: above ? null : const Color(0xDF151924),
                  ),
                ),
              ),
            ),
          )
        else if (!above)
          ColoredBox(
            color: colors.primary,
            child: const SizedBox(height: 2),
          ),
        ColoredBox(
          color: _deck,
          child: Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 7,
                  child: Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: [
                      const ColoredBox(color: _line),
                      fill(fraction(look.buffered), const Color(0xFF646D80)),
                      fill(progress, colors.primary),
                      if (look.segmentList case final segments?)
                        _TvHudCinemaStyle._segmentMarks(segments, 7),
                      if (look.chapterList case final chapters?)
                        CustomPaint(
                          key: TvPlayerHud.chapterMarksKey,
                          painter: _CinemaChapterMarksPainter(
                            segments: chapters,
                          ),
                        ),
                      Positioned(
                        top: samples != null ? -curveHeight - 4 : -6,
                        bottom: -2,
                        left: 0,
                        right: 0,
                        child: Align(
                          alignment: Alignment(progress * 2 - 1, 0),
                          child: Container(
                            width: focused ? 8 : 3,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3),
                              border: focused
                                  ? Border.all(color: _deck, width: 1.5)
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      flex: 2,
                      child: look.readout ?? const SizedBox.shrink(),
                    ),
                    if (chapter != null)
                      Expanded(
                        child: Text(
                          chapter,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: time.copyWith(fontSize: 14),
                        ),
                      ),
                    Icon(
                      look.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    Text(DurationUtils.formatDuration(pos), style: time),
                    Text(
                      '/ ${DurationUtils.formatDuration(duration)}',
                      style: time.copyWith(color: _muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _panel(Key key, Widget child) => _CinemaFadeIn(
    child: Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        key: key,
        color: _deck,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(48, 18, 48, 27),
          child: child,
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
        spacing: 6,
        children: [
          for (final (:group, :entries) in groups)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 9, bottom: 8),
                    child: Text(
                      group.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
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
    Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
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
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ...actions,
          ],
        ),
        Flexible(child: content),
      ],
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
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
}
