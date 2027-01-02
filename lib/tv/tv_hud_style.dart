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
  /// (A 无界, B 质感, C 监看, D 浮岛).
  allAtBottom,

  /// Title and top-right icons at the top, time bar and bottom row at the
  /// bottom (J 波普, `经典`).
  splitTopBottom,
}

/// How a style lays out the `⋮` menu.
enum TvHudMenuForm {
  /// Five columns (four in a live room), one per group, all entries visible.
  fiveColumns,
  groupRows,

  /// A scrolling list docked at the right edge (`经典`, B 质感).
  rightList,
}

/// Which HUD surface is drawing a button, so styles that differentiate
/// between bottom pills, five-column menu cells, right-docked option rows,
/// and `播放信息` rows can render each accurately.
enum TvHudButtonSurface {
  hud,
  quick,
  menu,
  optionList,
  infoRow,
  dialog,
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
    this.delta,
  });

  final Duration target;
  final Duration duration;
  final bool forward;
  final String text;

  /// Cumulative seek offset from where the current seek burst started.
  final Duration? delta;
}

/// The palette a style draws with, already resolved from `播控配色` (M28.3).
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
    this.surface = TvHudButtonSurface.hud,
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

  /// Where this button is rendered (`HUD_STYLES.md` §4).
  final TvHudButtonSurface surface;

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
    this.dmTrend,
    this.segmentList,
    this.chapterList,
    this.buttonsAboveBar = false,
    this.readout,
    this.seekPreview,
  });

  final bool buttonsAboveBar;
  final Widget? readout;
  final TvHudSeekPreview? seekPreview;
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

  /// Raw 高能进度条 samples when [TvHudStyle.usesOwnBarData] is true.
  final List<double>? dmTrend;

  /// Raw SponsorBlock / 片头片尾 segments when [TvHudStyle.usesOwnBarData]
  /// is true.
  final List<Segment>? segmentList;

  /// Raw uploader chapters when [TvHudStyle.usesOwnBarData] is true.
  final List<ViewPointSegment>? chapterList;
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
    this.seekListenable,
    this.seekPreview,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget topRightGroup;
  final Widget? timeBar;
  final Widget bottomRow;
  final bool showLabels;
  final bool buttonsAboveBar;
  final bool isLive;

  /// Observed independently by styles that hide the title or dim buttons
  /// while seeking (`HUD_STYLES.md` §3.3, §4).
  final ValueListenable<TvHudSeekState?>? seekListenable;

  /// Seek-preview thumbnail loader when available and enabled (`M28.8`).
  final TvHudSeekPreview? seekPreview;
}

/// One visual style for the TV player's HUD, its `⋮` menu, option lists,
/// quick strip, seek display, and button editor.
abstract class TvHudStyle {
  const TvHudStyle();

  /// The classic look, retained for comparison until `M28.9`.
  static const TvHudStyle classic = _TvHudClassicStyle();

  /// **A 无界** (`M28.2`, `HUD_STYLES.md` §4), the default style since `M28.3`.
  static const TvHudStyle cinema = _TvHudCinemaStyle();

  /// C 监看, with a fixed-cell control deck.
  static const TvHudStyle timeline = _TvHudTimelineStyle();

  /// D 浮岛, with a single floating row of controls.
  static const TvHudStyle islands = _TvHudIslandsStyle();

  static const TvHudStyle dock = _TvHudDockStyle();

  static const TvHudStyle stickers = _TvHudStickersStyle();

  /// Settings-box key holding the selected style's [id].
  static const String styleKey = tvHudStyleKey;

  /// All available styles.
  static const List<TvHudStyle> values = [
    cinema,
    timeline,
    islands,
    dock,
    stickers,
    classic,
  ];

  /// Looks up a style by its persisted [id]. Unknown or null ids fall back
  /// to [cinema] (`M28.3`, `HUD_STYLES.md` §6).
  static TvHudStyle byId(String? id) => switch (id) {
    'classic' => classic,
    'cinema' => cinema,
    'timeline' => timeline,
    'islands' => islands,
    'dock' => dock,
    'stickers' => stickers,
    _ => cinema,
  };

  /// Loads the saved style from the settings box, falling back to [cinema]
  /// when the box isn't open (widget tests) or holds an unknown value.
  static TvHudStyle load() {
    try {
      final Object? raw = GStorage.setting.get(styleKey);
      return byId(raw is String ? raw : null);
    } catch (_) {
      return cinema;
    }
  }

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

  /// Bottom subtitle padding (logical px) while this style's fullscreen HUD
  /// is open so soft subtitles clear the controls (`HUD_STYLES.md` §2).
  int get subtitleLiftPadding => 140;

  /// Whether the open HUD shows seek preview on the time bar instead of the
  /// centered seek banner (`HUD_STYLES.md` §3.3).
  bool get showsSeekOnBar => false;

  /// Whether icon-only bottom-row buttons always show their focus label above
  /// them (keeps text out of the outer 5 % bottom safe zone).
  bool get bottomFocusLabelAbove => false;

  /// Whether this style consumes raw curve/segment/chapter data inside
  /// [buildTimeBar] instead of the prebuilt classic widgets.
  bool get usesOwnBarData => false;

  /// Spacing between top-right icon buttons and rows.
  double get topRightSpacing => 8.0;

  /// Spacing between bottom-row buttons.
  double bottomRowSpacing({required bool showLabels}) => 10.0;

  /// Null leaves each control at its natural width.
  double? bottomCellWidth(double available, int count, bool iconOnly) => null;

  int? get optionColumns => null;

  bool get usesOptionGrid => false;

  /// Option-list sizing hooks used by `_TvOptionListDialog` so lazy lists
  /// measure rows accurately at every text scale.
  double optionMinItemExtent({required bool info}) => 52.0;

  double optionRowChrome({required bool info}) => 30.4;

  double get optionMaxListHeight => 420.0;

  double optionFontSize({required bool info}) => 14.0;

  double optionSubtitleFontSize({required bool info}) => 12.0;

  double optionWidth({required bool wide, required bool info}) =>
      wide ? 720.0 : 480.0;

  /// Whether `_TvOptionListDialog` lets the panel's flex layout size the list
  /// height (filling the right-docked safe area) instead of capping at
  /// [optionMaxListHeight].
  bool get optionUsesExpandedHeight => false;

  /// Whether `播放信息` uses compact two-column label/value rows.
  bool get optionUsesCompactInfoRows => false;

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
    TvHudSeekState seek, {
    TvHudSeekPreview? seekPreview,
  });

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
    bool info = false,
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
