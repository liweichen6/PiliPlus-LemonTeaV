part of 'tv_player_hud.dart';

// **D 浮岛** (`islands`) style for the TV player's HUD (M28.13).
//
// Sculpted anodized floating hardware console: instant `Transform.scale`
// inside fixed slots (zero focus animations), dark `colors.surface` capsules
// with crisp `1.0 px` specular rims, recessed circular keycap wells, and
// accent-orb focus with a `colors.surface` cutout ring. Keeps `无界`'s single
// HUD scrim and full-width time bar over the picture (zero added overdraw,
// zero blur).
class _TvHudIslandsStyle extends _TvHudCinemaStyle {
  const _TvHudIslandsStyle();

  static const Color _rimColor = Color(0x2EFFFFFF);
  static const Color _captionDividerColor = Color(0x24FFFFFF);
  static const Color _headerHairline = Color(0x1CFFFFFF);
  static const Color _groupSeparator = Color(0x14FFFFFF);

  static const Color _wellIdleFill = Color(0x0FFFFFFF);
  static const Color _wellIdleRim = Color(0x24FFFFFF);
  static const Color _wellDimmedFill = Color(0x08FFFFFF);
  static const Color _wellDimmedRim = Color(0x14FFFFFF);

  @override
  String get id => 'islands';

  @override
  String get name => '浮岛';

  @override
  TvHudMenuForm get menuForm => TvHudMenuForm.groupRows;

  @override
  int get subtitleLiftPadding => 264;

  @override
  bool get inlineTimes => true;

  @override
  double get topRightSpacing => 6.0;

  @override
  double bottomRowSpacing({required bool showLabels}) => 0.0;

  @override
  double optionMinItemExtent({required bool info}) => info ? 35.5 : 58.0;

  @override
  double optionRowChrome({required bool info}) => info ? 10.0 : 24.0;

  @override
  Widget buildButton(
    BuildContext context,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    return switch (look.surface) {
      TvHudButtonSurface.hud => _buildIslandHudButton(colors, look),
      TvHudButtonSurface.quick => _buildQuickButton(colors, look),
      TvHudButtonSurface.menu => _buildMenuButton(colors, look),
      TvHudButtonSurface.optionList => _buildOptionButton(colors, look),
      TvHudButtonSurface.dialog => _buildDialogButton(colors, look),
      TvHudButtonSurface.infoRow => _buildInfoRowButton(colors, look),
    };
  }

  Widget _buildIslandHudButton(TvHudColors colors, TvHudButtonLook look) {
    if (look.compact) {
      return _buildCompactCircleButton(
        colors,
        look,
        idleFill: colors.surface.withValues(alpha: 0.80),
      );
    }
    final Color ink = look.focused
        ? colors.onPrimary
        : look.dimmed
        ? Colors.white38
        : look.active
        ? colors.primary
        : const Color(0xEBFFFFFF);
    final Color bg = look.focused
        ? colors.primary
        : look.active
        ? colors.primary.withValues(alpha: 0.15)
        : look.dimmed
        ? _wellDimmedFill
        : _wellIdleFill;
    final Color borderColor = look.focused
        ? colors.surface
        : look.active
        ? colors.primary.withValues(alpha: 0.62)
        : look.dimmed
        ? _wellDimmedRim
        : _wellIdleRim;
    // Unfocused 1.35 px scales by 52/70 = 0.743 to an exact 1.00 px visual rim.
    final double borderWidth = look.focused ? 4.0 : 1.35;

    return SizedBox.square(
      dimension: 70.0,
      child: Center(
        child: Transform.scale(
          scale: look.focused ? 1.0 : 52.0 / 70.0,
          child: Container(
            width: 70.0,
            height: 70.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bg,
              border: Border.all(width: borderWidth, color: borderColor),
            ),
            child: look.tripleProgress == null
                ? Icon(look.icon, size: 28.0, color: ink)
                : SizedBox.square(
                    dimension: 26.0,
                    child: CircularProgressIndicator(
                      value: look.tripleProgress,
                      color: ink,
                      strokeWidth: 2.4,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactCircleButton(
    TvHudColors colors,
    TvHudButtonLook look, {
    required Color idleFill,
  }) {
    final Color ink = look.focused
        ? colors.onPrimary
        : look.dimmed
        ? Colors.white38
        : look.active
        ? colors.primary
        : const Color(0xEBFFFFFF);
    final Color bg = look.focused
        ? colors.primary
        : look.active
        ? Color.alphaBlend(
            colors.primary.withValues(alpha: 0.16),
            colors.surface.withValues(alpha: 0.88),
          )
        : idleFill;
    final BoxBorder? border = look.focused
        ? null
        : Border.all(
            width: 1.0,
            color: look.active
                ? colors.primary.withValues(alpha: 0.65)
                : (look.dimmed ? _wellDimmedRim : _wellIdleRim),
          );

    return Container(
      width: 38.0,
      height: 38.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: border,
      ),
      child: look.tripleProgress == null
          ? Icon(look.icon, size: 20.0, color: ink)
          : SizedBox.square(
              dimension: 20.0,
              child: CircularProgressIndicator(
                value: look.tripleProgress,
                color: ink,
                strokeWidth: 2.2,
              ),
            ),
    );
  }

  Widget _buildQuickButton(TvHudColors colors, TvHudButtonLook look) {
    if (look.iconOnly && look.icon != null) {
      return _buildCompactCircleButton(
        colors,
        look,
        idleFill: _wellIdleFill,
      );
    }
    return _buildDialogButton(colors, look);
  }

  Widget _buildMenuButton(TvHudColors colors, TvHudButtonLook look) {
    final Color ink = look.focused
        ? colors.onPrimary
        : look.dimmed
        ? Colors.white38
        : look.active
        ? colors.primary
        : const Color(0xEBFFFFFF);
    final Color bg = look.focused
        ? colors.primary
        : look.active
        ? colors.primary.withValues(alpha: 0.16)
        : look.dimmed
        ? _wellDimmedFill
        : _wellIdleFill;
    final Color borderColor = look.focused
        ? colors.surface
        : look.active
        ? colors.primary.withValues(alpha: 0.65)
        : look.dimmed
        ? _wellDimmedRim
        : _wellIdleRim;
    // Unfocused 1.26 px scales by 38/48 = 0.792 to an exact 1.00 px visual rim.
    final double borderWidth = look.focused ? 2.5 : 1.26;

    final Color labelColor = look.focused
        ? Colors.white
        : look.dimmed
        ? const Color(0x5CFFFFFF)
        : look.active
        ? colors.primary
        : const Color(0xB8FFFFFF);
    final FontWeight labelWeight = look.focused
        ? FontWeight.w700
        : look.dimmed
        ? FontWeight.w400
        : look.active
        ? FontWeight.w600
        : FontWeight.w500;

    return SizedBox(
      width: 78.0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 48.0,
            child: Center(
              child: Transform.scale(
                scale: look.focused ? 1.0 : 38.0 / 48.0,
                child: Container(
                  width: 48.0,
                  height: 48.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bg,
                    border: Border.all(width: borderWidth, color: borderColor),
                  ),
                  child: look.tripleProgress == null
                      ? Icon(look.icon, size: 22.0, color: ink)
                      : SizedBox.square(
                          dimension: 22.0,
                          child: CircularProgressIndicator(
                            value: look.tripleProgress,
                            color: ink,
                            strokeWidth: 2.2,
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 3.0),
          Text(
            look.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: labelColor,
              fontSize: 12.0,
              height: 1.15,
              fontWeight: labelWeight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionButton(TvHudColors colors, TvHudButtonLook look) {
    if (look.compact) {
      return _buildCompactOptionCapsule(colors, look);
    }
    final bool hasCustomIcon =
        look.icon != null &&
        look.icon != Icons.radio_button_checked_rounded &&
        look.icon != Icons.radio_button_off_rounded;

    final Color pillBg = look.focused
        ? colors.surface.withValues(alpha: look.dimmed ? 0.88 : 0.96)
        : look.active
        ? Color.alphaBlend(
            colors.primary.withValues(alpha: 0.10),
            colors.surface.withValues(alpha: 0.92),
          )
        : look.dimmed
        ? colors.surface.withValues(alpha: 0.62)
        : colors.surface.withValues(alpha: 0.86);
    final Color pillBorderColor = look.focused
        ? colors.primary.withValues(alpha: look.dimmed ? 0.55 : 0.85)
        : look.active
        ? colors.primary.withValues(alpha: 0.62)
        : look.dimmed
        ? _wellDimmedRim
        : const Color(0x22FFFFFF);
    final double pillBorderWidth = look.focused ? 1.5 : 1.0;

    final Color badgeBg = look.focused
        ? colors.primary
        : look.active
        ? colors.primary.withValues(alpha: 0.20)
        : look.dimmed
        ? _wellDimmedFill
        : const Color(0x10FFFFFF);
    final Color badgeBorderColor = look.focused
        ? colors.surface
        : look.active
        ? colors.primary
        : look.dimmed
        ? _wellDimmedRim
        : const Color(0x26FFFFFF);
    // Unfocused 1.4 px scales by 32/44 = 0.727 to a 1.02 px visual rim.
    final double badgeBorderWidth = look.focused ? 2.5 : 1.4;

    final Widget badgeInner;
    if (look.focused) {
      if (look.active) {
        badgeInner = Icon(
          Icons.check_rounded,
          size: 22.0,
          color: colors.onPrimary,
        );
      } else if (hasCustomIcon) {
        badgeInner = Icon(look.icon, size: 20.0, color: colors.onPrimary);
      } else {
        badgeInner = DecoratedBox(
          decoration: BoxDecoration(
            color: colors.onPrimary,
            shape: BoxShape.circle,
          ),
          child: const SizedBox.square(dimension: 8.0),
        );
      }
    } else if (look.active) {
      badgeInner = Icon(
        Icons.check_rounded,
        size: 20.0,
        color: colors.primary,
      );
    } else if (hasCustomIcon) {
      badgeInner = Icon(
        look.icon,
        size: 20.0,
        color: look.dimmed ? Colors.white38 : const Color(0xCCFFFFFF),
      );
    } else {
      badgeInner = DecoratedBox(
        decoration: BoxDecoration(
          color: look.dimmed
              ? const Color(0x24FFFFFF)
              : const Color(0x40FFFFFF),
          shape: BoxShape.circle,
        ),
        child: const SizedBox.square(dimension: 6.0),
      );
    }

    final Color titleColor = look.focused
        ? (look.dimmed ? const Color(0xCCFFFFFF) : Colors.white)
        : look.active
        ? colors.primary
        : (look.dimmed ? const Color(0x88FFFFFF) : const Color(0xEBFFFFFF));
    final double titleSize = look.focused ? 16.0 : 15.0;
    final FontWeight titleWeight = look.focused
        ? FontWeight.w700
        : look.active
        ? FontWeight.w600
        : FontWeight.w500;
    final Color subtitleColor = look.focused
        ? const Color(0xBDFFFFFF)
        : look.dimmed
        ? const Color(0x6BFFFFFF)
        : const Color(0x94FFFFFF);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(26.0),
        border: Border.all(color: pillBorderColor, width: pillBorderWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(5.0, 4.0, 14.0, 4.0),
        child: Row(
          spacing: 10.0,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: 44.0,
              child: Center(
                child: Transform.scale(
                  scale: look.focused ? 1.0 : 32.0 / 44.0,
                  child: Container(
                    width: 44.0,
                    height: 44.0,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: badgeBg,
                      border: Border.all(
                        color: badgeBorderColor,
                        width: badgeBorderWidth,
                      ),
                    ),
                    child: badgeInner,
                  ),
                ),
              ),
            ),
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
                      color: titleColor,
                      fontSize: titleSize,
                      height: 1.18,
                      fontWeight: titleWeight,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (look.subtitle case final String subtitle?)
                    Text(
                      subtitle,
                      maxLines: '\n'.allMatches(subtitle).length + 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 12.2,
                        height: 1.25,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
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

  Widget _buildCompactOptionCapsule(TvHudColors colors, TvHudButtonLook look) {
    final Color bg = look.focused
        ? colors.primary
        : look.active
        ? Color.alphaBlend(
            colors.primary.withValues(alpha: 0.16),
            colors.surface.withValues(alpha: 0.92),
          )
        : look.dimmed
        ? colors.surface.withValues(alpha: 0.62)
        : colors.surface.withValues(alpha: 0.88);
    final BorderSide side = look.focused
        ? BorderSide.none
        : look.active
        ? BorderSide(color: colors.primary, width: 1.5)
        : BorderSide(
            color: look.dimmed ? _wellDimmedRim : const Color(0x26FFFFFF),
            width: 1.0,
          );
    final Color fg = look.focused
        ? colors.onPrimary
        : look.active
        ? colors.primary
        : look.dimmed
        ? const Color(0x88FFFFFF)
        : const Color(0xEBFFFFFF);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44.0),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: bg,
          shape: StadiumBorder(side: side),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
            child: Text(
              look.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: fg,
                fontSize: look.focused ? 16.0 : 15.0,
                height: 1.18,
                fontWeight: look.focused
                    ? FontWeight.w700
                    : look.active
                    ? FontWeight.w600
                    : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDialogButton(TvHudColors colors, TvHudButtonLook look) {
    final Color bg = look.focused
        ? colors.primary
        : look.active
        ? Color.alphaBlend(
            colors.primary.withValues(alpha: 0.14),
            colors.surface.withValues(alpha: 0.92),
          )
        : colors.surface.withValues(alpha: 0.92);
    final BorderSide side = look.focused
        ? BorderSide.none
        : look.active
        ? BorderSide(color: colors.primary.withValues(alpha: 0.60), width: 1.0)
        : const BorderSide(color: _rimColor, width: 1.0);
    final Color fg = look.focused
        ? colors.onPrimary
        : look.active
        ? colors.primary
        : Colors.white;

    return Container(
      constraints: const BoxConstraints(minHeight: 38.0),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 5.0),
      decoration: ShapeDecoration(
        color: bg,
        shape: StadiumBorder(side: side),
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
              fontSize: 14.0,
              fontWeight: look.focused ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRowButton(TvHudColors colors, TvHudButtonLook look) {
    final Color labelColor = look.focused
        ? colors.onPrimary
        : const Color(0x94FFFFFF);
    final Color valueColor = look.focused ? colors.onPrimary : Colors.white;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 35.5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: look.focused ? colors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(14.0),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 3.0),
          child: Row(
            spacing: 16.0,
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
                    fontWeight: look.focused
                        ? FontWeight.w700
                        : FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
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
    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 5.0),
    decoration: ShapeDecoration(
      color: colors.surface.withValues(alpha: 0.94),
      shape: const StadiumBorder(
        side: BorderSide(color: _rimColor, width: 1.0),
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
        decoration: ShapeDecoration(
          color: colors.surface.withValues(alpha: 0.92),
          shape: const StadiumBorder(
            side: BorderSide(color: _rimColor, width: 1.0),
          ),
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
  Widget buildTimeBarKnob(TvHudColors colors, {required bool inverted}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: colors.surface.withValues(alpha: 0.88),
            width: 2.0,
          ),
        ),
        child: const SizedBox.square(dimension: 20.0),
      );

  @override
  double barSeekGapAbove(TvHudBarLook look) =>
      (look.dmTrend != null && look.dmTrend!.isNotEmpty) ? 32.0 : 12.0;

  Widget _buildSeekCapsule(
    TvHudColors colors, {
    required bool forward,
    required Widget timeWidget,
    String deltaText = '',
  }) => Container(
    key: TvPlayerHud.seekPreviewKey,
    constraints: const BoxConstraints(minHeight: 48.0),
    padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 8.0),
    decoration: ShapeDecoration(
      color: colors.surface.withValues(alpha: 0.95),
      shape: StadiumBorder(
        side: BorderSide(
          color: colors.primary.withValues(alpha: 0.55),
          width: 1.0,
        ),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 10.0,
      children: [
        Icon(
          forward ? Icons.fast_forward_rounded : Icons.fast_rewind_rounded,
          color: colors.primary,
          size: 24.0,
        ),
        timeWidget,
        if (deltaText.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
            decoration: ShapeDecoration(
              color: colors.primary.withValues(alpha: 0.18),
              shape: const StadiumBorder(),
            ),
            child: Text(
              deltaText,
              style: TextStyle(
                color: colors.primary,
                fontSize: 13.5,
                height: 1.1,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                decoration: TextDecoration.none,
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget buildBarSeekOverlay(
    TvHudColors colors,
    TvHudBarLook look, {
    required int posSec,
    required String deltaText,
  }) {
    final TvHudSeekState seek = look.seek!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (look.seekPreview case final preview?)
          _TvSeekPreviewImage(
            preview: preview,
            targetSeconds: posSec,
            borderRadius: BorderRadius.circular(14.0),
            borderColor: colors.primary.withValues(alpha: 0.75),
            borderWidth: 1.5,
            bottomSpacing: 8.0,
          ),
        _buildSeekCapsule(
          colors,
          forward: seek.forward,
          deltaText: deltaText,
          timeWidget: Text(
            DurationUtils.formatDuration(posSec),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26.0,
              height: 1.1,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              fontFeatures: [FontFeature.tabularFigures()],
              decoration: TextDecoration.none,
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
    final int slash = seek.text.indexOf(' / ');
    final Widget timeWidget = slash > 0
        ? Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: seek.text.substring(0, slash),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22.0,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    fontFeatures: [FontFeature.tabularFigures()],
                    decoration: TextDecoration.none,
                  ),
                ),
                TextSpan(
                  text: seek.text.substring(slash),
                  style: const TextStyle(
                    color: Color(0x9EFFFFFF),
                    fontSize: 17.0,
                    height: 1.1,
                    fontWeight: FontWeight.w500,
                    fontFeatures: [FontFeature.tabularFigures()],
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          )
        : Text(
            seek.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22.0,
              height: 1.1,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              fontFeatures: [FontFeature.tabularFigures()],
              decoration: TextDecoration.none,
            ),
          );

    return IgnorePointer(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (seekPreview case final preview?)
              _TvSeekPreviewImage(
                preview: preview,
                targetSeconds: seek.target.inSeconds,
                borderRadius: BorderRadius.circular(14.0),
                borderColor: colors.primary.withValues(alpha: 0.75),
                borderWidth: 1.5,
                bottomSpacing: 10.0,
              ),
            _buildSeekCapsule(
              colors,
              forward: seek.forward,
              timeWidget: timeWidget,
            ),
          ],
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
    final double maxWidth = math.max(
      0.0,
      MediaQuery.sizeOf(context).width - 96.0,
    );
    final int maxEntries = groups.fold<int>(
      0,
      (int maxCount, g) => math.max(maxCount, g.entries.length),
    );
    final double cardWidth = math.min(
      maxWidth,
      math.max(540.0, 48.0 + 116.0 + maxEntries * 78.0),
    );

    return _CinemaFadeIn(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48.0, vertical: 27.0),
          child: Material(
            key: TvPlayerHud.menuPanelKey,
            color: Colors.transparent,
            child: SizedBox(
              width: cardWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(28.0),
                  border: Border.all(color: _rimColor, width: 1.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24.0, 12.0, 24.0, 12.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 44.0,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: ListenableBuilder(
                                listenable: FocusManager.instance,
                                builder: (_, _) {
                                  final BuildContext? focus = FocusManager
                                      .instance
                                      .primaryFocus
                                      ?.context;
                                  final pill = focus
                                      ?.findAncestorWidgetOfExactType<
                                        _TvHudPillButton
                                      >();
                                  final like = focus
                                      ?.findAncestorWidgetOfExactType<
                                        _TvTripleLikePill
                                      >();
                                  final String name =
                                      pill?.label ?? like?.label ?? '';
                                  final String? rawValue =
                                      pill?.value ?? like?.value;
                                  final String? value =
                                      (rawValue != null && rawValue.isNotEmpty)
                                      ? rawValue
                                      : null;
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 17.5,
                                            height: 1.15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (value != null) ...[
                                        const SizedBox(width: 10.0),
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10.0,
                                              vertical: 3.0,
                                            ),
                                            decoration: ShapeDecoration(
                                              color: colors.primary.withValues(
                                                alpha: 0.16,
                                              ),
                                              shape: StadiumBorder(
                                                side: BorderSide(
                                                  color: colors.primary
                                                      .withValues(alpha: 0.55),
                                                  width: 1.0,
                                                ),
                                              ),
                                            ),
                                            child: Text(
                                              value,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: colors.primary,
                                                fontSize: 13.5,
                                                height: 1.15,
                                                fontWeight: FontWeight.w600,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12.0),
                            const Flexible(
                              flex: 0,
                              child: Text(
                                '◀ ▶ 选择 · OK 确认',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Color(0x6BFFFFFF),
                                  fontSize: 12.5,
                                  height: 1.15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(
                        height: 1.0,
                        child: ColoredBox(color: _headerHairline),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (int i = 0; i < groups.length; i++) ...[
                                if (i > 0)
                                  const SizedBox(
                                    height: 1.0,
                                    child: ColoredBox(color: _groupSeparator),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4.0,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 116.0,
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            right: 10.0,
                                            bottom: 14.0,
                                          ),
                                          child: Text(
                                            groups[i].group.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: colors.primary.withValues(
                                                alpha: 0.90,
                                              ),
                                              fontSize: 13.0,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Row(
                                            children: groups[i].entries,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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
      padding: const EdgeInsets.only(left: 6.0, bottom: 6.0),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: colors.primary,
          fontSize: 13.0,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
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
    color: colors.surface.withValues(alpha: 0.96),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(48.0, 27.0, 48.0, 27.0),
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
    final Color fg = solid ? colors.onPrimary : const Color(0xEBFFFFFF);
    final Color iconColor = solid ? colors.onPrimary : const Color(0xC8FFFFFF);
    final Widget pill = Container(
      constraints: const BoxConstraints(minHeight: 40.0),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
      decoration: ShapeDecoration(
        color: solid ? colors.primary : colors.surface.withValues(alpha: 0.90),
        shape: StadiumBorder(
          side: solid
              ? BorderSide.none
              : const BorderSide(color: _rimColor, width: 1.0),
        ),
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
    backgroundColor: colors.surface.withValues(alpha: 0.96),
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24.0),
      side: const BorderSide(color: _rimColor, width: 1.0),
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

class _IslandColorsScope extends InheritedWidget {
  const _IslandColorsScope({
    required this.colors,
    required super.child,
  });

  final TvHudColors colors;

  static TvHudColors? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_IslandColorsScope>()?.colors;

  @override
  bool updateShouldNotify(_IslandColorsScope oldWidget) =>
      oldWidget.colors != colors;
}

class _IslandCaption extends StatelessWidget {
  const _IslandCaption(
    this.name,
    this.value, {
    this.muted = false,
    this.colors,
  });

  final String name;
  final String? value;
  final bool muted;
  final TvHudColors? colors;

  @override
  Widget build(BuildContext context) {
    final TvHudColors resolved =
        colors ??
        _IslandColorsScope.maybeOf(context) ??
        TvHudStyle.islands.colorsFor(context);
    final bool hasValue = value != null && value!.isNotEmpty;
    final bool showDivider = name.isNotEmpty || hasValue;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 164.0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasValue) ...[
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: resolved.primary,
                    fontSize: 12.5,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2.0),
              ],
              Text(
                hasValue ? value! : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: muted
                    ? const TextStyle(
                        color: Color(0xB8FFFFFF),
                        fontSize: 15.5,
                        height: 1.15,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.6,
                      )
                    : const TextStyle(
                        color: Colors.white,
                        fontSize: 17.5,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 10.0, right: 8.0),
          child: SizedBox(
            width: 1.0,
            height: 28.0,
            child: ColoredBox(
              color: showDivider
                  ? _TvHudIslandsStyle._captionDividerColor
                  : Colors.transparent,
            ),
          ),
        ),
      ],
    );
  }
}

class _IslandControls extends StatelessWidget {
  const _IslandControls({
    required this.actions,
    required this.nodes,
    required this.scroll,
    required this.idle,
  });

  final List<TvHudAction> actions;
  final Map<String, FocusNode> nodes;
  final Widget scroll;
  final Widget idle;

  @override
  Widget build(BuildContext context) {
    final TvHudColors colors = TvHudStyle.islands.colorsFor(context);
    return Center(
      child: Container(
        height: 70.0,
        padding: const EdgeInsets.only(left: 24.0, right: 6.0),
        decoration: ShapeDecoration(
          color: colors.surface.withValues(alpha: 0.94),
          shape: const StadiumBorder(),
        ),
        foregroundDecoration: const ShapeDecoration(
          shape: StadiumBorder(
            side: BorderSide(
              color: _TvHudIslandsStyle._rimColor,
              width: 1.0,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _IslandColorsScope(
              colors: colors,
              child: SizedBox(
                width: 183.0,
                child: ListenableBuilder(
                  listenable: FocusManager.instance,
                  builder: (_, _) {
                    for (final TvHudAction action in actions) {
                      if (nodes[action.buttonId]?.hasFocus ?? false) {
                        return _IslandCaption(
                          action.name,
                          action.value,
                          colors: colors,
                        );
                      }
                    }
                    return idle;
                  },
                ),
              ),
            ),
            Flexible(child: scroll),
          ],
        ),
      ),
    );
  }
}
