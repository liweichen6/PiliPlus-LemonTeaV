part of 'tv_player_hud.dart';

// Rendering contract for the TV player HUD (M28.1, docs/tv/HUD_STYLES.md §3.1).
//
// `_TvPlayerHudState`, `tv_hud_actions.dart`, `tv_hud_exo.dart` and
// `tv_hud_menu.dart` keep all behavior: focus nodes, key handling, holds,
// timers, virtual seek target, the action table and `TvHudGroups`. A style
// only draws: it receives values and ready-made focusable widgets, and never
// handles a key or invokes a callback.

/// How a style arranges the HUD's main parts.
enum TvHudArrangement {
  /// Title and top-right icons, time bar and bottom row all at the bottom
  /// (A 影院, B 底座, C 时间轴).
  allAtBottom,

  /// Title and top-right icons at the top, time bar and bottom row at the
  /// bottom (D 小岛, J 贴纸, `经典`).
  splitTopBottom,
}

/// How a style lays out the `⋮` menu.
enum TvHudMenuForm {
  /// Five columns (four in a live room), one per group, all entries visible.
  fiveColumns,

  /// A scrolling list docked at the right edge (`经典`, B 底座).
  rightList,
}

/// Virtual seek target and preview banner text, carried in a `ValueNotifier`
/// so each seek step rebuilds only the time bar and seek display (`M28.1`,
/// from `M27.4`).
@immutable
class TvHudSeekState {
  const TvHudSeekState({
    required this.target,
    required this.duration,
    required this.forward,
    required this.text,
  });

  final Duration target;
  final Duration duration;
  final bool forward;
  final String text;
}

/// The palette a style draws with, already resolved from `HUD 颜色` (M28.3).
@immutable
class TvHudColors {
  const TvHudColors({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.surface,
    required this.onSurface,
    required this.onSurfaceMuted,
  });

  /// Builds a palette from a Material [ColorScheme].
  factory TvHudColors.fromColorScheme(ColorScheme scheme) => TvHudColors(
    primary: scheme.primary,
    onPrimary: scheme.onPrimary,
    primaryContainer: scheme.primaryContainer,
    onPrimaryContainer: scheme.onPrimaryContainer,
    surface: scheme.surface,
    onSurface: scheme.onSurface,
    onSurfaceMuted: scheme.onSurfaceVariant,
  );

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color surface;
  final Color onSurface;
  final Color onSurfaceMuted;
}

/// Everything a style needs to draw a button, with no callbacks.
@immutable
class TvHudButtonLook {
  const TvHudButtonLook({
    required this.name,
    this.value,
    this.labelFormat = TvHudLabelFormat.nameOnly,
    this.icon,
    this.subtitle,
    this.alignment,
    this.compact = false,
    this.iconOnly = false,
    this.labelAbove = false,
    this.active = false,
    this.dimmed = false,
    this.focused = false,
    this.tripleProgress,
  });

  final String name;
  final String? value;
  final TvHudLabelFormat labelFormat;
  final IconData? icon;
  final String? subtitle;
  final AlignmentGeometry? alignment;
  final bool compact;
  final bool iconOnly;
  final bool labelAbove;
  final bool active;
  final bool dimmed;
  final bool focused;

  /// Non-null (0..1) while a 点赞 hold-to-triple animation is running.
  final double? tripleProgress;

  /// The full label joined according to [labelFormat].
  String get label => labelFormat.join(name, value);
}

/// Everything a style needs to draw the time bar, with no callbacks.
@immutable
class TvHudBarLook {
  const TvHudBarLook({
    required this.position,
    required this.duration,
    required this.buffered,
    required this.isPlaying,
    required this.focused,
    this.seek,
    this.chart,
    this.segments,
    this.chapters,
  });

  final int position;
  final int duration;
  final int buffered;
  final bool isPlaying;
  final bool focused;
  final TvHudSeekState? seek;

  /// Whether a seek preview / virtual seek target is currently active.
  bool get seeking => seek != null;

  /// Virtual seek target when [seeking] is true, otherwise null.
  Duration? get target => seek?.target;

  /// Ready-made 高能进度条 widget (wrapped in a `RepaintBoundary`).
  final Widget? chart;

  /// Ready-made SponsorBlock / 片头片尾 strip widget.
  final Widget? segments;

  /// Ready-made chapter marks strip widget.
  final Widget? chapters;
}

/// Ready-made focusable and observable HUD slots passed into
/// [TvHudStyle.buildHudOverlay].
@immutable
class TvHudOverlayData {
  const TvHudOverlayData({
    required this.title,
    this.subtitle,
    required this.topRightGroup,
    this.timeBar,
    required this.bottomRow,
    required this.showLabels,
    required this.buttonsAboveBar,
    required this.isLive,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget topRightGroup;
  final Widget? timeBar;
  final Widget bottomRow;
  final bool showLabels;
  final bool buttonsAboveBar;
  final bool isLive;
}

/// One visual style for the TV player's HUD, its `⋮` menu, option lists,
/// quick strip, seek display, and button editor.
abstract class TvHudStyle {
  const TvHudStyle();

  /// The default style until `M28.2` / `M28.3` add 影院 and switching.
  static const TvHudStyle classic = _TvHudClassicStyle();

  /// Stable identifier used for persistence (`classic`, `cinema`, etc.).
  String get id;

  /// Display name in Chinese as the app shows it.
  String get name;

  TvHudArrangement get arrangement;

  TvHudMenuForm get menuForm;

  /// Whether controls in this style draw their own focus highlight instead of
  /// relying on `_TvFocusRingPainter` (`HUD_STYLES.md` §3.2).
  bool get showsOwnFocus => false;

  /// Whether upstream's thin bottom bar must be hidden while the HUD is open
  /// (`HUD_STYLES.md` §2; true for styles that leave the bottom edge free).
  bool get hidesUpstreamThinBar => false;

  /// Resolves the active palette for [context].
  TvHudColors colorsFor(BuildContext context);

  /// Text style for the HUD's title (`TvPlayerHud.titleKey`).
  TextStyle titleStyle(TvHudColors colors);

  /// Text style for the viewer count / live info line
  /// (`TvPlayerHud.viewersKey`).
  TextStyle subtitleStyle(TvHudColors colors);

  /// Lays out the open HUD overlay from its ready-made slots.
  Widget buildHudOverlay(
    BuildContext context,
    TvHudColors colors,
    TvHudOverlayData data,
  );

  /// Draws a single pill/cell/circle button from [look].
  Widget buildButton(
    BuildContext context,
    TvHudColors colors,
    TvHudButtonLook look,
  );

  /// Draws the floating label shown for a focused icon-only button.
  Widget buildFocusLabel(
    BuildContext context,
    TvHudColors colors,
    String label,
  );

  /// Draws the time bar from [look].
  Widget buildTimeBar(
    BuildContext context,
    TvHudColors colors,
    TvHudBarLook look,
  );

  /// Draws the seek preview display.
  Widget buildSeekDisplay(
    BuildContext context,
    TvHudColors colors,
    TvHudSeekState seek,
  );

  /// Draws the split-screen quick control strip.
  Widget buildQuickStrip(
    BuildContext context,
    TvHudColors colors, {
    required double topPadding,
    required List<Widget> children,
  });

  /// Draws the `⋮` menu panel around already-built [groups].
  Widget buildMenuPanel(
    BuildContext context,
    TvHudColors colors, {
    required List<({TvHudMenuGroup group, List<Widget> entries})> groups,
  });

  /// Draws an option list dialog around [content] and [actions].
  Widget buildOptionListPanel(
    BuildContext context,
    TvHudColors colors, {
    required String title,
    required bool wide,
    required Widget content,
    required List<Widget> actions,
  });

  /// Draws a section header row inside an option list dialog.
  Widget buildOptionHeader(
    BuildContext context,
    TvHudColors colors,
    String title,
  );

  /// Draws the button editor panel around [child].
  Widget buildEditorPanel(
    BuildContext context,
    TvHudColors colors, {
    required Widget child,
  });

  /// Draws a button chip inside the button editor.
  Widget buildEditorItem(
    BuildContext context,
    TvHudColors colors, {
    required IconData icon,
    required String title,
    required bool focused,
    required bool carried,
  });

  /// Draws the reset-confirmation dialog inside the button editor.
  Widget buildResetDialog(
    BuildContext context,
    TvHudColors colors, {
    required String title,
    required String message,
    required List<Widget> actions,
  });
}
