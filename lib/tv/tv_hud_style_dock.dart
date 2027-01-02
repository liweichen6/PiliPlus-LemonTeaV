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

class _TvHudDockStyle extends _TvHudCinemaStyle {
  const _TvHudDockStyle();
  static const _card = Color(0xFF191C26);
  static const _motion = Duration(milliseconds: 120);

  @override
  String get id => 'dock';
  @override
  String get name => '质感';
  @override
  TvHudMenuForm get menuForm => TvHudMenuForm.rightList;
  @override
  bool get usesOptionGrid => false;
  @override
  double optionWidth({required bool wide, required bool info}) => 450;
  @override
  int get subtitleLiftPadding => 264;
  @override
  double get topRightSpacing => 3;
  @override
  double bottomRowSpacing({required bool showLabels}) => 3;
  @override
  double? bottomCellWidth(double available, int count, bool iconOnly) {
    if (count == 0) return null;
    final width = (available - 36 - 3 * (count - 1)) / count;
    return iconOnly ? 56 : math.max(164, width);
  }

  @override
  Widget buildHudOverlay(
    BuildContext context,
    TvHudColors colors,
    TvHudOverlayData data,
  ) {
    final listenable = data.seekListenable;
    Widget dim(Widget child) => listenable == null
        ? child
        : ValueListenableBuilder<TvHudSeekState?>(
            valueListenable: listenable,
            child: child,
            builder: (_, seek, child) => AnimatedOpacity(
              duration: _motion,
              opacity: seek == null ? 1 : .5,
              child: child,
            ),
          );
    final title = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [data.title, ?data.subtitle],
    );
    final bottom = dim(data.bottomRow);
    final preview = data.seekPreview;
    return _CinemaHudEntrance(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(48, 27, 48, 27),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    spacing: 16,
                    children: [
                      Expanded(
                        child: listenable == null
                            ? title
                            : ValueListenableBuilder<TvHudSeekState?>(
                                valueListenable: listenable,
                                child: title,
                                builder: (_, seek, child) => AnimatedSwitcher(
                                  duration: _motion,
                                  child: seek == null
                                      ? child
                                      : _seekTime(seek, colors),
                                ),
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
                left: 48,
                right: 48,
                top: 27,
                child: IgnorePointer(
                  child: ValueListenableBuilder<TvHudSeekState?>(
                    valueListenable: listenable,
                    builder: (_, seek, _) {
                      if (seek == null) return const SizedBox.shrink();
                      final duration = seek.duration.inMilliseconds;
                      final progress = duration > 0
                          ? seek.target.inMilliseconds / duration
                          : 0.0;
                      return CustomSingleChildLayout(
                        delegate: _SeekPillPositionDelegate(
                          fraction: progress,
                          gapAbove: 10,
                        ),
                        child: _TvSeekPreviewImage(
                          preview: preview,
                          targetSeconds: seek.target.inSeconds,
                          borderColor: colors.primary,
                          borderWidth: 2.5,
                          borderRadius: BorderRadius.circular(16),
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

  Widget _seekTime(TvHudSeekState seek, TvHudColors colors) => Row(
    key: TvPlayerHud.seekPreviewKey,
    spacing: 10,
    children: [
      Icon(
        seek.forward ? Icons.fast_forward_rounded : Icons.fast_rewind_rounded,
        color: colors.primary,
      ),
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            DurationUtils.formatDuration(
              seek.target.inSeconds,
            ),
            style: const TextStyle(
              fontSize: 43,
              height: 1,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      if (seek.delta case final delta?)
        Text(
          _TvHudCinemaStyle._formatSeekDelta(
            delta,
          ),
          style: TextStyle(
            color: colors.primary,
            fontSize: 15,
          ),
        ),
    ],
  );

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
    final lit = look.focused || look.seek != null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      constraints: const BoxConstraints(minHeight: 46),
      decoration: BoxDecoration(
        color: lit ? colors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(40),
        boxShadow: lit
            ? [
                BoxShadow(
                  color: colors.primary.withValues(alpha: .18),
                  spreadRadius: 3,
                ),
              ]
            : null,
      ),
      child: super.buildTimeBar(context, colors, look),
    );
  }

  @override
  Widget buildButton(
    BuildContext context,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final menu = look.surface == TvHudButtonSurface.menu;
    final option = look.surface == TvHudButtonSurface.optionList;
    if (!menu && !option && look.surface != TvHudButtonSurface.hud) {
      return super.buildButton(context, colors, look);
    }
    final ends = context.dependOnInheritedWidgetOfExactType<_DockEnds>();
    final ink = look.focused
        ? colors.onPrimary
        : look.dimmed
        ? Colors.white38
        : look.active
        ? colors.onPrimaryContainer
        : Colors.white;
    final fill = look.focused
        ? colors.primary
        : look.active
        ? colors.primaryContainer
        : const Color(0xFF343A4B);
    Radius corner(bool? end) =>
        Radius.circular(look.focused || end == true ? 32 : 7);
    final radius = menu
        ? BorderRadius.vertical(
            top: corner(ends?.first),
            bottom: corner(ends?.last),
          )
        : BorderRadius.horizontal(
            left: corner(ends?.first),
            right: corner(ends?.last),
          );
    return AnimatedContainer(
      duration: _motion,
      height: option
          ? null
          : menu
          ? 41
          : look.compact
          ? 38
          : 42,
      width: look.iconOnly ? 46 : null,
      padding: EdgeInsets.symmetric(horizontal: look.iconOnly ? 0 : 12),
      decoration: BoxDecoration(color: fill, borderRadius: radius),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          if (look.tripleProgress case final progress?)
            SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                value: progress,
                color: ink,
                strokeWidth: 2,
              ),
            )
          else if (look.icon != null)
            Icon(look.icon, size: 18, color: ink),
          if (!look.iconOnly)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: menu || option
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Text(
                    menu ? look.name : look.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.1,
                      color: ink,
                      fontWeight: look.focused
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  if (look.subtitle case final subtitle?)
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      maxLines: subtitle.split('\n').length,
                      style: TextStyle(fontSize: 12, height: 1.1, color: ink),
                    ),
                ],
              ),
            ),
          if (menu && look.value != null)
            Flexible(
              child: Text(
                look.value!,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: TextStyle(color: ink, fontSize: 15),
              ),
            ),
        ],
      ),
    );
  }

  Widget _panel(Key key, double width, Widget child) => _CinemaFadeIn(
    child: Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(top: 27, right: 48, bottom: 27),
        child: Material(
          key: key,
          color: _card,
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            width: width,
            height: double.infinity,
            child: Padding(padding: const EdgeInsets.all(14), child: child),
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
    350,
    SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 3,
        children: [
          for (final (:group, :entries) in groups) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              child: Text(
                group.label,
                style: TextStyle(fontSize: 15, color: colors.primary),
              ),
            ),
            ..._dockGroup(entries),
          ],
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
    optionWidth(wide: wide, info: info),
    Column(
      spacing: 10,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 21),
              ),
            ),
            ...actions,
          ],
        ),
        Expanded(child: content),
      ],
    ),
  );
}
