part of 'tv_player_hud.dart';

// D1 keeps 无界's title, scrim and full-width bar over the picture.
class _TvHudIslandsStyle extends _TvHudCinemaStyle {
  const _TvHudIslandsStyle();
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
  double bottomRowSpacing({required bool showLabels}) => 0;
  @override
  double optionMinItemExtent({required bool info}) => info ? 35.5 : 58;

  @override
  Widget buildButton(
    BuildContext context,
    TvHudColors colors,
    TvHudButtonLook look,
  ) {
    final menu = look.surface == TvHudButtonSurface.menu;
    final option = look.surface == TvHudButtonSurface.optionList;
    if (!menu &&
        !option &&
        (look.surface != TvHudButtonSurface.hud || look.compact)) {
      return super.buildButton(context, colors, look);
    }
    final ink = look.focused
        ? colors.onPrimary
        : look.dimmed
        ? Colors.white38
        : look.active
        ? colors.primary
        : Colors.white;
    final slot = menu || option ? 50.0 : 70.0;
    final circle = SizedBox.square(
      dimension: slot,
      child: Center(
        child: Transform.scale(
          scale: look.focused
              ? 1
              : option
              ? .68
              : 52 / 70,
          child: Container(
            width: slot,
            height: slot,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: look.focused ? colors.primary : Colors.transparent,
              border: Border.all(
                width: 4,
                color: look.focused
                    ? const Color(0xFF14161E)
                    : Colors.transparent,
              ),
            ),
            child: look.tripleProgress == null
                ? Icon(look.icon, size: slot * .4, color: ink)
                : SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(
                      value: look.tripleProgress,
                      color: ink,
                      strokeWidth: 2,
                    ),
                  ),
          ),
        ),
      ),
    );
    if (!menu && !option) return circle;
    final text = Text(
      look.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        height: 1.1,
        color: look.dimmed ? Colors.white54 : Colors.white,
        fontWeight: look.focused ? FontWeight.bold : FontWeight.normal,
        fontSize: menu
            ? 12
            : look.focused
            ? 17
            : 15,
      ),
    );
    if (menu) {
      return SizedBox(
        width: 76,
        child: Column(mainAxisSize: MainAxisSize.min, children: [circle, text]),
      );
    }
    return Row(
      spacing: 6,
      children: [
        circle,
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              if (look.subtitle case final subtitle?)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.1,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget buildMenuPanel(
    BuildContext context,
    TvHudColors colors, {
    required List<({TvHudMenuGroup group, List<Widget> entries})> groups,
  }) => _CinemaFadeIn(
    child: Material(
      key: TvPlayerHud.menuPanelKey,
      color: const Color(0xEB14161E),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 27),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 54,
              child: ListenableBuilder(
                listenable: FocusManager.instance,
                builder: (_, _) {
                  final focus = FocusManager.instance.primaryFocus?.context;
                  final pill = focus
                      ?.findAncestorWidgetOfExactType<_TvHudPillButton>();
                  final like = focus
                      ?.findAncestorWidgetOfExactType<_TvTripleLikePill>();
                  return _IslandCaption(
                    pill?.label ?? like?.label ?? '',
                    pill?.value ?? like?.value,
                  );
                },
              ),
            ),
            for (final (:group, :entries) in groups)
              Flexible(
                child: Row(
                  children: [
                    SizedBox(
                      width: 108,
                      child: Text(
                        group.label,
                        style: TextStyle(color: colors.primary, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(children: entries),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _IslandCaption extends StatelessWidget {
  const _IslandCaption(this.name, this.value, {this.muted = false});
  final String name;
  final String? value;
  final bool muted;
  @override
  Widget build(BuildContext context) {
    final colors = TvHudStyle.islands.colorsFor(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (value != null)
          Text(
            name,
            style: TextStyle(color: colors.primary, fontSize: 14, height: 1.1),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        Text(
          value ?? name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            height: 1.1,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
  Widget build(BuildContext context) => Center(
    child: Container(
      height: 70,
      padding: const EdgeInsets.only(left: 26, right: 14),
      decoration: const ShapeDecoration(
        color: Color(0xF014161E),
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 200,
            child: ListenableBuilder(
              listenable: FocusManager.instance,
              builder: (_, _) {
                for (final action in actions) {
                  if (nodes[action.buttonId]?.hasFocus ?? false) {
                    return _IslandCaption(action.name, action.value);
                  }
                }
                return idle;
              },
            ),
          ),
          Flexible(child: scroll),
        ],
      ),
    ),
  );
}
