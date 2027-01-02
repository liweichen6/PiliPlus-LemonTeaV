part of 'tv_player_hud.dart';

// **J 波普** style for the TV player's HUD (M28.7, upgraded in M28.13).
//
// Tactile archival-paper stickers with crisp `#10131C` ink outlines, zero-blur
// directional drop shadows, and a `-2°` tilt reserved for the focused sticker,
// speech seek bubble, and polaroid-mat seek preview card.

class _StickersGroupColor extends InheritedWidget {
  const _StickersGroupColor({required this.color, required super.child});

  final Color color;

  static Color of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StickersGroupColor>()?.color ??
      _TvHudStickersStyle._paper;

  @override
  bool updateShouldNotify(_StickersGroupColor oldWidget) =>
      color != oldWidget.color;
}

class _TvHudStickersStyle extends _TvHudCinemaStyle {
  const _TvHudStickersStyle();

  static const _paper = Color(0xFFDDD6C4);
  static const _paperDim = Color(0xFFB8B2A4);
  static const _ink = Color(0xFF10131C);
  static const _inkSub = Color(0xFF42485C);
  static const _inkDim = Color(0xFF2E3240);
  static const _sheet = Color(0xFF262C40);
  static const _sheetInset = Color(0xFF1E2334);
  static const _sheetRule = Color(0xFF3A425C);
  static const _buffer = Color(0xFF545E7A);
  static const _yellow = Color(0xFFFFD166);
  static const _blue = Color(0xFF8FB0FF);
  static const _mint = Color(0xFF8FE0B4);
  static const _lavender = Color(0xFFCDB4FF);

  static const List<Color> _menuFills = [
    _blue,
    _yellow,
    _mint,
    _lavender,
    _paper,
  ];

  static const _palette = TvHudColors(
    primary: Color(0xFFFF86A8),
    onPrimary: _ink,
    primaryContainer: _blue,
    onPrimaryContainer: _ink,
    surface: _sheet,
    onSurface: _paper,
    onSurfaceMuted: Color(0xFFA7AFC4),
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
  double get topRightSpacing => 4.0;

  @override
  double bottomRowSpacing({required bool showLabels}) =>
      showLabels ? 4.0 : 6.0;

  @override
  double optionMinItemExtent({required bool info}) => info ? 40.0 : 58.0;

  @override
  double optionRowChrome({required bool info}) => info ? 14.0 : 30.0;

  @override
  double optionFontSize({required bool info}) => info ? 15.0 : 16.0;

  @override
  double optionSubtitleFontSize({required bool info}) => info ? 15.0 : 12.5;

  @override
  TvHudColors colorsFor(BuildContext context) {
    final scheme = TvHudColorResolver.resolveScheme(context: context);
    return scheme == null ? _palette : TvHudColors.fromColorScheme(scheme);
  }

  @override
  TextStyle titleStyle(TvHudColors colors) => const TextStyle(
    color: _ink,
    fontSize: 21.0,
    height: 1.24,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.1,
  );

  @override
  TextStyle subtitleStyle(TvHudColors colors) => const TextStyle(
    color: _inkSub,
    fontSize: 13.5,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );

  static BoxDecoration _sticker(
    Color color, {
    double radius = 14.0,
    double borderWidth = 3.0,
    Color borderColor = _ink,
    Offset shadowOffset = const Offset(3, 4),
  }) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor, width: borderWidth),
    boxShadow: [BoxShadow(color: _ink, offset: shadowOffset)],
  );

  static Widget _buildStickerPreviewCard(
    TvHudSeekPreview preview,
    int targetSeconds, {
    double bottomSpacing = 12.0,
  }) => ListenableBuilder(
    listenable: preview,
    builder: (BuildContext _, Widget? _) {
      if (!preview.shouldReserveSpaceFor(targetSeconds)) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: EdgeInsets.only(bottom: bottomSpacing),
        child: Transform.rotate(
          angle: _tilt,
          child: Container(
            padding: const EdgeInsets.all(5.0),
            decoration: _sticker(_paper, radius: 14.0),
            child: _TvSeekPreviewImage(
              preview: preview,
              targetSeconds: targetSeconds,
              borderColor: _ink,
              borderWidth: 1.5,
              borderRadius: BorderRadius.circular(7.0),
            ),
          ),
        ),
      );
    },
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
                opacity: value == null ? 1.0 : 0.0,
                duration: _motion,
                child: child,
              ),
            ),
          );
    Widget dimOnSeek(Widget child) => seek == null
        ? child
        : ValueListenableBuilder<TvHudSeekState?>(
            valueListenable: seek,
            child: child,
            builder: (_, value, child) => AnimatedOpacity(
              opacity: value == null ? 1.0 : 0.45,
              duration: _motion,
              child: child,
            ),
          );
    return _CinemaHudEntrance(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48.0, vertical: 27.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            hideOnSeek(
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 18.0,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Container(
                        decoration: _sticker(_paper, radius: 14.0),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 7.0,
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
              if (data.timeBar != null) const SizedBox(height: 12.0),
            ],
            ?data.timeBar,
            if (!data.buttonsAboveBar) ...[
              if (data.timeBar != null) const SizedBox(height: 6.0),
              dimOnSeek(data.bottomRow),
            ],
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
  ) => switch (look.surface) {
    TvHudButtonSurface.hud => _buildHudSticker(colors, look),
    TvHudButtonSurface.quick => _buildQuickSticker(colors, look),
    TvHudButtonSurface.menu => _buildMenuSticker(context, colors, look),
    TvHudButtonSurface.optionList => _buildOptionSticker(colors, look),
    TvHudButtonSurface.infoRow => _buildInfoStickerRow(colors, look),
    TvHudButtonSurface.dialog => _buildDialogSticker(colors, look),
  };

  Widget _buildHudSticker(TvHudColors colors, TvHudButtonLook look) {
    final bool compact = look.compact;
    final bool iconOnly = look.iconOnly;
    final Color fill = look.focused
        ? colors.primary
        : look.active
        ? colors.primaryContainer
        : _paper;
    final Color ink = look.focused
        ? colors.onPrimary
        : look.active
        ? colors.onPrimaryContainer
        : look.dimmed
        ? _inkSub
        : _ink;

    if (compact && iconOnly) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(2.0, 2.0, 3.0, 4.0),
        child: AnimatedScale(
          duration: _motion,
          scale: look.focused ? 1.0 : 0.91,
          child: AnimatedRotation(
            duration: _motion,
            turns: look.focused ? _tilt / (2 * math.pi) : 0.0,
            child: AnimatedContainer(
              duration: _motion,
              width: 38.0,
              height: 38.0,
              alignment: Alignment.center,
              decoration: _sticker(
                fill,
                radius: 11.0,
                borderWidth: look.focused ? 3.0 : 2.5,
                shadowOffset: look.focused
                    ? const Offset(3, 4)
                    : const Offset(2, 3),
              ),
              child: look.tripleProgress != null
                  ? SizedBox.square(
                      dimension: 18.0,
                      child: CircularProgressIndicator(
                        value: look.tripleProgress,
                        color: ink,
                        strokeWidth: 2.2,
                      ),
                    )
                  : look.icon != null
                  ? Icon(look.icon, color: ink, size: 20.0)
                  : null,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(2.0, 6.0, 5.0, 9.0),
      child: AnimatedScale(
        duration: _motion,
        scale: look.focused ? 1.0 : (iconOnly ? 0.91 : 0.94),
        child: AnimatedRotation(
          duration: _motion,
          turns: look.focused ? _tilt / (2 * math.pi) : 0.0,
          child: AnimatedContainer(
            duration: _motion,
            height: 46.0,
            width: iconOnly ? 46.0 : null,
            padding: EdgeInsets.symmetric(horizontal: iconOnly ? 0.0 : 12.0),
            decoration: _sticker(fill, radius: 13.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6.0,
              children: [
                if (look.tripleProgress case final double progress?)
                  SizedBox.square(
                    dimension: 19.0,
                    child: CircularProgressIndicator(
                      value: progress,
                      color: ink,
                      strokeWidth: 2.2,
                    ),
                  )
                else if (look.icon != null)
                  Icon(look.icon, color: ink, size: 19.0),
                if (!iconOnly)
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320.0),
                      child: Text(
                        look.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          height: 1.12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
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

  Widget _buildQuickSticker(TvHudColors colors, TvHudButtonLook look) {
    final Color fill = look.focused
        ? colors.primary
        : look.active
        ? colors.primaryContainer
        : _paper;
    final Color ink = look.focused
        ? colors.onPrimary
        : look.active
        ? colors.onPrimaryContainer
        : look.dimmed
        ? _inkSub
        : _ink;
    final bool iconOnly = look.iconOnly && look.icon != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(1.0, 1.0, 2.0, 3.0),
      child: AnimatedScale(
        duration: _motion,
        scale: look.focused ? 1.0 : 0.91,
        child: AnimatedRotation(
          duration: _motion,
          turns: look.focused ? _tilt / (2 * math.pi) : 0.0,
          child: AnimatedContainer(
            duration: _motion,
            width: iconOnly ? 34.0 : null,
            height: 34.0,
            padding: EdgeInsets.symmetric(horizontal: iconOnly ? 0.0 : 10.0),
            alignment: Alignment.center,
            decoration: _sticker(
              fill,
              radius: 9.0,
              borderWidth: look.focused ? 3.0 : 2.5,
              shadowOffset: look.focused
                  ? const Offset(3, 4)
                  : const Offset(2, 3),
            ),
            child: iconOnly
                ? Icon(look.icon, color: ink, size: 18.0)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5.0,
                    children: [
                      if (look.icon != null)
                        Icon(look.icon, color: ink, size: 16.0),
                      Text(
                        look.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ink,
                          fontSize: 13.5,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuSticker(
    BuildContext context,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final Color groupFill = _StickersGroupColor.of(context);
    final Color fill = look.focused ? colors.primary : groupFill;
    final Color ink = look.focused
        ? colors.onPrimary
        : (look.dimmed ? _inkDim : _ink);
    final String? activeValue = look.active
        ? ((look.value != null && look.value!.isNotEmpty) ? look.value : '开')
        : null;
    final String? idleValue =
        (!look.active && look.value != null && look.value!.isNotEmpty)
        ? look.value
        : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(3.0, 4.0, 5.0, 7.0),
      child: AnimatedScale(
        duration: _motion,
        scale: look.focused ? 1.0 : 0.94,
        child: AnimatedRotation(
          duration: _motion,
          turns: look.focused ? _tilt / (2 * math.pi) : 0.0,
          child: AnimatedContainer(
            duration: _motion,
            constraints: const BoxConstraints(minHeight: 54.0),
            padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 3.0),
            decoration: _sticker(fill, radius: 13.0),
            child: Row(
              spacing: 7.0,
              children: [
                if (look.tripleProgress case final double progress?)
                  SizedBox.square(
                    dimension: 19.0,
                    child: CircularProgressIndicator(
                      value: progress,
                      color: ink,
                      strokeWidth: 2.2,
                    ),
                  )
                else if (look.icon != null)
                  Icon(look.icon, color: ink, size: 19.0),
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
                          height: 1.12,
                          color: ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (activeValue != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6.0,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: look.focused ? colors.onPrimary : _ink,
                              borderRadius: BorderRadius.circular(5.0),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 4.0,
                              children: [
                                Container(
                                  width: 5.5,
                                  height: 5.5,
                                  decoration: BoxDecoration(
                                    color: colors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    activeValue,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: look.focused
                                          ? colors.primary
                                          : _paper,
                                      fontSize: 11.5,
                                      height: 1.1,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (idleValue != null)
                        Text(
                          idleValue,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: look.focused
                                ? colors.onPrimary.withValues(alpha: 0.85)
                                : _inkSub,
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

  Widget _buildOptionSticker(TvHudColors colors, TvHudButtonLook look) {
    final bool hasCustomIcon =
        look.icon != null &&
        look.icon != Icons.radio_button_checked_rounded &&
        look.icon != Icons.radio_button_off_rounded;
    final Color fill = look.focused
        ? colors.primary
        : look.active
        ? colors.primaryContainer
        : look.dimmed
        ? _paperDim
        : _paper;
    final Color ink = look.focused
        ? colors.onPrimary
        : look.active
        ? colors.onPrimaryContainer
        : look.dimmed
        ? _inkDim
        : _ink;
    final Color borderColor = (!look.focused && !look.active && look.dimmed)
        ? _inkSub
        : _ink;
    final Color subInk = look.focused
        ? colors.onPrimary.withValues(alpha: 0.85)
        : (look.dimmed ? _inkDim : _inkSub);

    final Widget textCol = Column(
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
            color: ink,
            fontSize: 16.0,
            height: 1.15,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (look.subtitle case final String subtitle?)
          Text(
            subtitle,
            maxLines: '\n'.allMatches(subtitle).length + 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: subInk,
              fontSize: 12.5,
              height: 1.22,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(2.0, 3.0, 4.0, 5.0),
      child: AnimatedScale(
        duration: _motion,
        scale: look.focused ? 1.0 : 0.94,
        child: AnimatedRotation(
          duration: _motion,
          turns: look.focused ? _tilt / (2 * math.pi) : 0.0,
          child: AnimatedContainer(
            duration: _motion,
            padding: EdgeInsets.symmetric(
              horizontal: look.compact ? 4.0 : 12.0,
              vertical: 4.0,
            ),
            decoration: _sticker(
              fill,
              radius: look.compact ? 10.0 : 12.0,
              borderWidth: look.focused ? 3.0 : 2.5,
              borderColor: borderColor,
              shadowOffset: look.focused
                  ? const Offset(3, 4)
                  : const Offset(2, 3),
            ),
            child: look.compact
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 3.0,
                    children: [
                      if (hasCustomIcon)
                        Icon(look.icon, size: 17.0, color: ink),
                      Flexible(child: textCol),
                      if (look.active)
                        Icon(Icons.check_rounded, size: 14.0, color: ink),
                    ],
                  )
                : Row(
                    spacing: 8.0,
                    children: [
                      if (hasCustomIcon)
                        Icon(look.icon, size: 19.0, color: ink),
                      Expanded(child: textCol),
                      if (look.active)
                        Icon(Icons.check_rounded, size: 19.0, color: ink),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoStickerRow(TvHudColors colors, TvHudButtonLook look) {
    final Color labelColor = look.focused
        ? colors.onPrimary.withValues(alpha: 0.82)
        : const Color(0xFFA7AFC4);
    final Color valueColor = look.focused ? colors.onPrimary : _paper;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0.0, 2.0, 2.0, 3.0),
      child: AnimatedContainer(
        duration: _motion,
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 2.0),
        alignment: Alignment.centerLeft,
        decoration: look.focused
            ? _sticker(
                colors.primary,
                radius: 10.0,
                borderWidth: 2.5,
                shadowOffset: const Offset(2, 3),
              )
            : BoxDecoration(
                color: _sheetInset,
                borderRadius: BorderRadius.circular(10.0),
                border: Border.all(color: _sheetRule, width: 1.5),
              ),
        child: Row(
          spacing: 12.0,
          children: [
            SizedBox(
              width: 112.0,
              child: Text(
                look.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 14.5,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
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
                  fontWeight: look.focused ? FontWeight.w800 : FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogSticker(TvHudColors colors, TvHudButtonLook look) {
    final Color fill = look.focused
        ? colors.primary
        : look.active
        ? colors.primaryContainer
        : _paper;
    final Color ink = look.focused
        ? colors.onPrimary
        : look.active
        ? colors.onPrimaryContainer
        : _ink;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2.0, 3.0, 4.0, 4.0),
      child: AnimatedScale(
        duration: _motion,
        scale: look.focused ? 1.0 : 0.94,
        child: AnimatedRotation(
          duration: _motion,
          turns: look.focused ? _tilt / (2 * math.pi) : 0.0,
          child: AnimatedContainer(
            duration: _motion,
            constraints: const BoxConstraints(minHeight: 38.0),
            padding: const EdgeInsets.symmetric(
              horizontal: 14.0,
              vertical: 5.0,
            ),
            decoration: _sticker(
              fill,
              radius: 11.0,
              borderWidth: look.focused ? 3.0 : 2.5,
              shadowOffset: look.focused
                  ? const Offset(3, 4)
                  : const Offset(2, 3),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6.0,
              children: [
                if (look.icon != null) Icon(look.icon, size: 18.0, color: ink),
                Text(
                  look.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ink,
                    fontSize: 14.5,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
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
  Widget buildFocusLabel(
    BuildContext context,
    TvHudColors colors,
    String label,
  ) => Container(
    key: TvPlayerHud.focusLabelKey,
    padding: const EdgeInsets.symmetric(horizontal: 11.0, vertical: 4.0),
    decoration: _sticker(
      _paper,
      radius: 10.0,
      borderWidth: 2.5,
      shadowOffset: const Offset(2, 3),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: _ink,
        fontSize: 14.5,
        fontWeight: FontWeight.w800,
        decoration: TextDecoration.none,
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
        padding: const EdgeInsets.all(5.0),
        decoration: _sticker(
          _sheet,
          radius: 16.0,
          borderWidth: 3.0,
          shadowOffset: const Offset(2, 3),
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
  }) => _CinemaFadeIn(
    child: Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 468.0),
        child: Material(
          key: TvPlayerHud.menuPanelKey,
          color: _sheet,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: _ink, width: 3.0)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(
                  color: colors.primary,
                  child: const SizedBox(height: 3.0),
                ),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(48.0, 12.0, 48.0, 27.0),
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
                                    3.0,
                                    0.0,
                                    5.0,
                                    6.0,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        group.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: _menuFills[group.index],
                                          fontSize: 15.5,
                                          height: 1.2,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 5.0),
                                      Container(
                                        height: 3.0,
                                        decoration: BoxDecoration(
                                          color: _menuFills[group.index],
                                          borderRadius: BorderRadius.circular(
                                            1.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Flexible(
                                  child: _StickersGroupColor(
                                    color: _menuFills[group.index],
                                    child: SingleChildScrollView(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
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
              ],
            ),
          ),
        ),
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
  }) {
    final Widget accentBar = Container(
      width: 5.0,
      height: 22.0,
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(2.5),
        border: Border.all(color: _ink, width: 1.5),
      ),
    );
    if (!info) {
      return _CinemaFadeIn(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            key: TvPlayerHud.optionListKey,
            color: _sheet,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: _ink, width: 3.0)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ColoredBox(
                    color: colors.primary,
                    child: const SizedBox(height: 3.0),
                  ),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        48.0,
                        16.0,
                        48.0,
                        27.0,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              spacing: 12.0,
                              children: [
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.sizeOf(context).width * 0.45,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: 10.0,
                                    children: [
                                      accentBar,
                                      Flexible(
                                        child: Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: _paper,
                                            fontSize: 21.0,
                                            height: 1.2,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ...actions,
                              ],
                            ),
                          ),
                          Flexible(child: content),
                        ],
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

    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double cardWidth = math.min(
      optionWidth(wide: wide, info: info),
      math.max(0.0, screenWidth - 96.0),
    );
    return _CinemaFadeIn(
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(48.0, 27.0, 48.0, 27.0),
          child: Material(
            key: TvPlayerHud.optionListKey,
            color: Colors.transparent,
            child: Container(
              width: cardWidth,
              height: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: _sticker(
                _sheet,
                radius: 20.0,
                shadowOffset: const Offset(4, 5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    spacing: 10.0,
                    children: [
                      accentBar,
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _paper,
                            fontSize: 21.0,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ...actions,
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  const ColoredBox(
                    color: _sheetRule,
                    child: SizedBox(height: 2.0),
                  ),
                  const SizedBox(height: 8.0),
                  Expanded(child: content),
                ],
              ),
            ),
          ),
        ),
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
      padding: const EdgeInsets.fromLTRB(4.0, 0.0, 4.0, 4.0),
      child: Row(
        spacing: 10.0,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _yellow,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Expanded(
            child: ColoredBox(
              color: _sheetRule,
              child: SizedBox(height: 2.0),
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
    color: _sheet,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48.0, vertical: 27.0),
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
    final bool lit = focused || carried;
    final Color fill = lit ? colors.primary : _paper;
    final Color ink = lit ? colors.onPrimary : _ink;
    final Widget chip = AnimatedContainer(
      duration: _motion,
      constraints: const BoxConstraints(minHeight: 40.0),
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 5.0),
      decoration: _sticker(
        fill,
        radius: 12.0,
        borderWidth: lit ? 3.0 : 2.5,
        shadowOffset: carried
            ? const Offset(4, 6)
            : (focused ? const Offset(3, 4) : const Offset(2, 3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 7.0,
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
              fontSize: 15.0,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
    final Widget tilted = AnimatedRotation(
      duration: _motion,
      turns: lit ? _tilt / (2 * math.pi) : 0.0,
      child: carried ? Transform.scale(scale: 1.08, child: chip) : chip,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(2.0, 4.0, 5.0, 6.0),
      child: tilted,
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
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420.0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24.0, 22.0, 24.0, 18.0),
        decoration: _sticker(
          _sheet,
          radius: 20.0,
          shadowOffset: const Offset(4, 5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12.0,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _paper,
                fontSize: 20.0,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              message,
              style: const TextStyle(
                color: Color(0xFFC8CEE0),
                fontSize: 14.5,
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
            _buildStickerPreviewCard(
              preview,
              seek.target.inSeconds,
              bottomSpacing: 12.0,
            ),
          Transform.rotate(
            angle: _tilt,
            child: Container(
              key: TvPlayerHud.seekPreviewKey,
              padding: const EdgeInsets.symmetric(
                horizontal: 22.0,
                vertical: 11.0,
              ),
              decoration: _sticker(colors.primary, radius: 18.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10.0,
                children: [
                  Icon(
                    seek.forward
                        ? Icons.fast_forward_rounded
                        : Icons.fast_rewind_rounded,
                    color: colors.onPrimary,
                    size: 28.0,
                  ),
                  Text(
                    seek.text,
                    style: TextStyle(
                      color: colors.onPrimary,
                      fontSize: 24.0,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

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
    // The ink frame adds 3 px on each side of the 10 px inset track (16 px).
    const trackHeight = 10.0;
    const railHeight = trackHeight + 2 * 3.0;
    const barHeight = 40.0;
    final diameter = lit ? 38.0 : 24.0;
    final played = colors.primary;
    final icon = look.isPlaying
        ? Icons.pause_rounded
        : Icons.play_arrow_rounded;

    Widget timePill(int seconds, {bool elapsed = false}) {
      final bool highlight = elapsed && lit;
      final Color fill = highlight ? colors.primary : _paper;
      final Color ink = highlight ? colors.onPrimary : _ink;
      return AnimatedContainer(
        duration: _motion,
        decoration: _sticker(
          fill,
          radius: 12.0,
          shadowOffset: highlight ? const Offset(3, 4) : const Offset(2, 3),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 11.0, vertical: 5.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4.0,
          children: [
            if (elapsed) Icon(icon, color: ink, size: 17.0),
            Text(
              DurationUtils.formatDuration(seconds),
              style: TextStyle(
                color: ink,
                fontSize: 16.5,
                height: 1.15,
                fontFeatures: const [FontFeature.tabularFigures()],
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      spacing: 10.0,
      children: [
        timePill(look.position, elapsed: true),
        Expanded(
          child: LayoutBuilder(
            builder: (_, constraints) {
              final double width = constraints.maxWidth;
              final double center = (ratio * width)
                  .clamp(
                    diameter / 2,
                    math.max(diameter / 2, width - diameter / 2),
                  )
                  .toDouble();
              return SizedBox(
                height: barHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (look.dmTrend case final samples?)
                      Positioned(
                        bottom: (barHeight + railHeight) / 2,
                        left: 0.0,
                        right: 0.0,
                        height: 30.0,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            key: TvPlayerHud.dmChartKey,
                            painter: _CinemaDmCurvePainter(
                              samples: samples,
                              progress: ratio,
                              background: _paper.withValues(alpha: 0.42),
                              color: played,
                            ),
                          ),
                        ),
                      ),
                    Container(
                      height: railHeight,
                      decoration: _sticker(
                        _sheetInset,
                        radius: 10.0,
                        shadowOffset: const Offset(2, 3),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5.0),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: buffered,
                              child: const ColoredBox(color: _buffer),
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
                              RepaintBoundary(
                                child: CustomPaint(
                                  key: TvPlayerHud.chapterMarksKey,
                                  painter: _CinemaChapterMarksPainter(
                                    segments: chapters,
                                  ),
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
                          borderWidth: lit ? 3.0 : 2.5,
                          shadowOffset: lit
                              ? const Offset(2, 3)
                              : const Offset(2, 2),
                        ),
                        child: lit
                            ? Icon(
                                seek == null
                                    ? icon
                                    : seek.forward
                                    ? Icons.fast_forward_rounded
                                    : Icons.fast_rewind_rounded,
                                color: colors.onPrimary,
                                size: 20.0,
                              )
                            : null,
                      ),
                    ),
                    if (seek != null)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomSingleChildLayout(
                            delegate: _SeekPillPositionDelegate(
                              fraction: ratio,
                              gapAbove: 18.0,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                if (look.seekPreview case final preview?)
                                  _buildStickerPreviewCard(
                                    preview,
                                    seek.target.inSeconds,
                                    bottomSpacing: 12.0,
                                  ),
                                _bubble(
                                  colors,
                                  seek,
                                  _TvHudCinemaStyle._chapterTitleAt(
                                    look.chapterList,
                                    ratio,
                                  ),
                                  trackWidth: width,
                                  fraction: ratio,
                                  playheadX: center,
                                  preview: look.seekPreview,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        timePill(duration),
      ],
    );
  }

  Widget _bubble(
    TvHudColors colors,
    TvHudSeekState seek,
    String? chapter, {
    required double trackWidth,
    required double fraction,
    required double playheadX,
    TvHudSeekPreview? preview,
  }) {
    final delta = seek.delta == null
        ? ''
        : _TvHudCinemaStyle._formatSeekDelta(seek.delta!);
    final bool hasPreview =
        preview != null && preview.shouldReserveSpaceFor(seek.target.inSeconds);
    return Transform.rotate(
      angle: _tilt,
      child: CustomPaint(
        key: TvPlayerHud.seekPreviewKey,
        painter: _ComicBubblePainter(
          fill: colors.primary,
          trackWidth: trackWidth,
          fraction: fraction,
          playheadX: playheadX,
          minColumnWidth: hasPreview
              ? TvHudSeekPreview.maxPreviewWidth + 10.0
              : 0.0,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 12.0,
            children: [
              Flexible(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    DurationUtils.formatDuration(seek.target.inSeconds),
                    style: TextStyle(
                      color: colors.onPrimary,
                      fontSize: 38.0,
                      height: 1.05,
                      letterSpacing: -0.5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      decoration: TextDecoration.none,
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
                      fontSize: 15.5,
                      height: 1.18,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints a unified zero-blur comic speech bubble and integrated bottom tail
/// in three passes (hard shadow, solid fill, crisp ink stroke) with the tail
/// dynamically tracking [playheadX] even when the bubble clamps at track edges.
class _ComicBubblePainter extends CustomPainter {
  const _ComicBubblePainter({
    required this.fill,
    required this.trackWidth,
    required this.fraction,
    required this.playheadX,
    this.minColumnWidth = 0.0,
  });

  final Color fill;
  final double trackWidth;
  final double fraction;
  final double playheadX;
  final double minColumnWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final double r = math.min(
      18.0,
      math.min(size.width / 2, size.height / 2),
    );
    final double colW = math.max(size.width, minColumnWidth);
    final double colLeft = (trackWidth * fraction.clamp(0.0, 1.0) - colW / 2)
        .clamp(0.0, math.max(0.0, trackWidth - colW));
    final double bubbleLeft = colLeft + (colW - size.width) / 2;
    final double rawTx = playheadX - bubbleLeft;
    final double minTx = math.min(size.width / 2, r + 10.0);
    final double maxTx = math.max(size.width / 2, size.width - r - 14.0);
    final double tx = rawTx.clamp(minTx, maxTx);
    final double rightBase = math.min(size.width - r, tx + 11.0);
    final double leftBase = math.max(r, tx - 7.0);
    const double tailH = 13.0;

    final Path path = Path()
      ..moveTo(r, 0.0)
      ..lineTo(size.width - r, 0.0)
      ..arcToPoint(Offset(size.width, r), radius: Radius.circular(r))
      ..lineTo(size.width, size.height - r)
      ..arcToPoint(
        Offset(size.width - r, size.height),
        radius: Radius.circular(r),
      )
      ..lineTo(rightBase, size.height)
      ..lineTo(tx, size.height + tailH)
      ..lineTo(leftBase, size.height)
      ..lineTo(r, size.height)
      ..arcToPoint(Offset(0.0, size.height - r), radius: Radius.circular(r))
      ..lineTo(0.0, r)
      ..arcToPoint(Offset(r, 0.0), radius: Radius.circular(r))
      ..close();

    canvas
      ..save()
      ..translate(3.0, 4.0)
      ..drawPath(path, Paint()..color = _TvHudStickersStyle._ink)
      ..restore()
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = _TvHudStickersStyle._ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_ComicBubblePainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.trackWidth != trackWidth ||
      oldDelegate.fraction != fraction ||
      oldDelegate.playheadX != playheadX ||
      oldDelegate.minColumnWidth != minColumnWidth;
}
