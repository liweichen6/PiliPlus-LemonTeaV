import 'dart:async';

import 'package:PiliPlus/common/widgets/animated_height.dart';
import 'package:PiliPlus/common/widgets/color_palette.dart';
import 'package:PiliPlus/models/common/theme/theme_color_type.dart';
import 'package:PiliPlus/pages/setting/slide_color_picker.dart';
import 'package:PiliPlus/pages/setting/widgets/select_dialog.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:collection/collection.dart';
import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:material_ui/material_ui.dart';

/// Settings-box key holding the selected TV HUD style id (`M28.2`, `M28.3`).
const String tvHudStyleKey = 'tvHudStyle';

/// Display name for a persisted HUD style [id], without importing the HUD
/// library (keeps `color_select.dart` free of circular imports).
String tvHudStyleNameFor(String? id) => switch (id) {
  'classic' => '经典',
  'timeline' => '监看',
  'islands' => '浮岛',
  'dock' => '质感',
  'stickers' => '波普',
  _ => '无界',
};

/// How the TV player HUD resolves its colours (`M28.3`, `docs/tv/HUD_STYLES.md` §5).
enum TvHudColorMode {
  /// Each style uses its own default colours (`无界`: `#AFC6FF` / white focus;
  /// `经典`: the page theme's `primary`).
  styleDefault('styleDefault', '跟随样式', '每个样式用自己的颜色'),

  /// Follows the app's dark scheme (`ThemeUtils.darkTheme`), even when the app
  /// is in `浅色` mode.
  followAppTheme('followAppTheme', '跟随应用主题', '和应用用同一种颜色'),

  /// Uses a colour picked in `选择应用主题` with the app's `调色板风格`.
  customList('customList', '自定义颜色', '仅用于播放控制栏');

  const TvHudColorMode(this.id, this.label, this.description);

  final String id;
  final String label;
  final String description;

  /// Looks up a mode by its persisted [id]. Unknown or null ids fall back to
  /// [styleDefault].
  static TvHudColorMode byId(String? id) => switch (id) {
    'followAppTheme' => TvHudColorMode.followAppTheme,
    'customList' => TvHudColorMode.customList,
    'styleDefault' => TvHudColorMode.styleDefault,
    _ => TvHudColorMode.styleDefault,
  };

  /// Loads the saved mode from the settings box, falling back to
  /// [styleDefault] when the box isn't open or holds an unknown value.
  static TvHudColorMode load() {
    try {
      final Object? raw = GStorage.setting.get(TvHudColorResolver.modeKey);
      return byId(raw is String ? raw : null);
    } catch (_) {
      return TvHudColorMode.styleDefault;
    }
  }
}

/// Resolves and caches the dark [ColorScheme] for `播控配色` (`M28.3`).
///
/// The computed scheme for [TvHudColorMode.customList] is cached and only
/// recomputed when the picked colour or `调色板风格` changes, never on each
/// HUD opening (`HUD_STYLES.md` §5).
abstract final class TvHudColorResolver {
  /// Settings-box key holding the selected [TvHudColorMode.id].
  static const String modeKey = 'tvHudColorMode';

  /// Settings-box key holding the picked colour (either a `colorThemeTypes`
  /// index `0..18`, or an ARGB32 integer `> 0xFFFFFF` for `自定义`).
  static const String customColorKey = 'tvHudCustomColor';

  static ColorScheme? _cachedScheme;
  static int? _cachedCustomColor;
  static FlexSchemeVariant? _cachedVariant;
  static int _computeCount = 0;

  /// Number of times `asColorSchemeSeed` has been invoked (for caching tests).
  @visibleForTesting
  static int get debugComputeCount => _computeCount;

  /// Clears the cached scheme and resets [debugComputeCount].
  @visibleForTesting
  static void resetCacheForTesting() {
    _cachedScheme = null;
    _cachedCustomColor = null;
    _cachedVariant = null;
    _computeCount = 0;
  }

  /// Drops the cached scheme so the next lookup recomputes if needed.
  static void invalidateCache() {
    _cachedScheme = null;
    _cachedCustomColor = null;
    _cachedVariant = null;
  }

  /// Loads the saved custom colour value from the settings box, falling back
  /// to index `0` (`默认绿`) when unset or invalid.
  static int loadCustomColor() {
    try {
      final Object? raw = GStorage.setting.get(customColorKey);
      if (raw is int && isValidColorValue(raw)) return raw;
    } catch (_) {}
    return 0;
  }

  /// Whether [value] is a valid `colorThemeTypes` index or opaque ARGB32 colour.
  static bool isValidColorValue(int value) =>
      (value >= 0 && value < colorThemeTypes.length) || value > 0xFFFFFF;

  /// Whether [value] represents a custom ARGB32 colour instead of a preset index.
  static bool isCustomArgb(int value) => value > 0xFFFFFF;

  /// Returns the seed [Color] for a saved preset index or ARGB32 value.
  static Color seedColorFor(int value) {
    if (value >= 0 && value < colorThemeTypes.length) {
      return colorThemeTypes[value].color;
    }
    if (value > 0xFFFFFF) {
      return Color(value);
    }
    return colorThemeTypes[0].color;
  }

  /// Display label for a saved preset index or ARGB32 value.
  static String colorLabelFor(int value) {
    if (value >= 0 && value < colorThemeTypes.length) {
      return colorThemeTypes[value].label;
    }
    if (value > 0xFFFFFF) {
      return '自定义';
    }
    return colorThemeTypes[0].label;
  }

  static FlexSchemeVariant _safeVariant() {
    try {
      return Pref.schemeVariant;
    } catch (_) {
      return FlexSchemeVariant.material;
    }
  }

  static ColorScheme _readAppDarkScheme(BuildContext? context) {
    try {
      return ThemeUtils.darkTheme.colorScheme;
    } catch (_) {
      if (context != null) {
        final ColorScheme fallback = Theme.of(context).colorScheme;
        if (fallback.brightness == Brightness.dark) return fallback;
        return fallback.primary.asColorSchemeSeed(
          _safeVariant(),
          Brightness.dark,
        );
      }
      return colorThemeTypes[0].color.asColorSchemeSeed(
        _safeVariant(),
        Brightness.dark,
      );
    }
  }

  /// Resolves the override [ColorScheme] for the HUD, or `null` when
  /// [TvHudColorMode.styleDefault] is active.
  ///
  /// For [TvHudColorMode.followAppTheme], returns `ThemeUtils.darkTheme`'s
  /// scheme directly (even when the app is in `浅色` mode) with zero
  /// computation. For [TvHudColorMode.customList], caches the generated dark
  /// scheme keyed by `(customColor, variant)`.
  static ColorScheme? resolveScheme({
    BuildContext? context,
    TvHudColorMode? mode,
    int? customColor,
    FlexSchemeVariant? variant,
  }) {
    final TvHudColorMode resolvedMode = mode ?? TvHudColorMode.load();
    switch (resolvedMode) {
      case TvHudColorMode.styleDefault:
        return null;
      case TvHudColorMode.followAppTheme:
        return _readAppDarkScheme(context);
      case TvHudColorMode.customList:
        final int resolvedColor = customColor ?? loadCustomColor();
        final FlexSchemeVariant resolvedVariant = variant ?? _safeVariant();
        if (_cachedScheme != null &&
            _cachedCustomColor == resolvedColor &&
            _cachedVariant == resolvedVariant) {
          return _cachedScheme!;
        }
        _computeCount++;
        final ColorScheme computed = seedColorFor(
          resolvedColor,
        ).asColorSchemeSeed(resolvedVariant, Brightness.dark);
        _cachedScheme = computed;
        _cachedCustomColor = resolvedColor;
        _cachedVariant = resolvedVariant;
        return computed;
    }
  }

  static const timelineAccent = Color(0xFFFFD166);

  /// Convenience helper for the accent colour used by mini previews.
  static Color previewAccentFor({
    BuildContext? context,
    required String styleId,
    TvHudColorMode? mode,
    int? customColor,
    FlexSchemeVariant? variant,
  }) {
    final ColorScheme? override = resolveScheme(
      context: context,
      mode: mode,
      customColor: customColor,
      variant: variant,
    );
    if (override != null) return override.primary;
    if (styleId == 'classic' && context != null) {
      return Theme.of(context).colorScheme.primary;
    }
    if (styleId == 'timeline') return timelineAccent;
    if (styleId == 'stickers') return const Color(0xFFFF86A8);
    return const Color(0xFFAFC6FF);
  }
}

/// Vector mini-drawing of a TV HUD style (`pick.html`, `setting.html`), shared
/// between the `播控样式` live preview strip and the `播控配色` preview tile.
/// Contains no blur shadows or repeating animations.
class TvHudStyleMiniDrawing extends StatelessWidget {
  const TvHudStyleMiniDrawing({
    super.key,
    required this.styleId,
    required this.accent,
    this.borderRadius = const BorderRadius.all(Radius.circular(9.0)),
  });

  final String styleId;
  final Color accent;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _TvHudMiniPainter(styleId: styleId, accent: accent),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _TvHudMiniPainter extends CustomPainter {
  const _TvHudMiniPainter({
    required this.styleId,
    required this.accent,
  });

  final String styleId;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    canvas
      ..save()
      ..scale(size.width / 320.0, size.height / 180.0)
      // Neutral video-frame backdrop.
      ..drawRect(
        const Rect.fromLTWH(0, 0, 320, 180),
        Paint()..color = const Color(0xFF7D8798),
      );

    if (styleId == 'classic') {
      _paintClassic(canvas);
    } else if (styleId == 'timeline') {
      _paintTimeline(canvas);
    } else if (styleId == 'stickers') {
      const ink = Color(0xFF10131C);
      const paper = Color(0xFFDDD6C4);
      final paint = Paint();
      void sticker(Rect rect, Color fill) {
        final shape = RRect.fromRectAndRadius(rect, const Radius.circular(5));
        canvas
          ..drawRRect(
            shape.inflate(1).shift(const Offset(0, 1)),
            paint..color = ink,
          )
          ..drawRRect(shape, paint..color = fill);
      }

      sticker(const Rect.fromLTWH(16, 10, 164, 15), paper);
      canvas.drawRect(const Rect.fromLTWH(24, 16, 140, 3), paint..color = ink);
      for (int i = 0; i < 4; i++) {
        sticker(Rect.fromLTWH(242.0 + i * 17, 10, 12, 12), paper);
        sticker(
          Rect.fromLTWH(16.0 + i * 68, 153, 61, 16),
          i == 1 ? accent : paper,
        );
      }
      sticker(const Rect.fromLTWH(16, 138, 288, 5), paper);
      sticker(const Rect.fromLTWH(16, 138, 116, 5), accent);
      sticker(const Rect.fromLTWH(126, 135, 11, 11), accent);
    } else if (styleId == 'dock') {
      final paint = Paint();
      canvas
        ..drawRRect(
          RRect.fromLTRBR(16, 112, 304, 171, const Radius.circular(8)),
          paint..color = const Color(0xFF191C26),
        )
        ..drawRect(
          const Rect.fromLTWH(23, 119, 134, 6),
          paint..color = Colors.white,
        )
        ..drawRect(
          const Rect.fromLTWH(23, 134, 274, 3),
          paint..color = Colors.white54,
        )
        ..drawRect(const Rect.fromLTWH(23, 134, 110, 3), paint..color = accent);
      for (int i = 0; i < 4; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(23.0 + i * 69, 146, 67, 17),
            Radius.circular(i == 1 ? 9 : 2),
          ),
          paint..color = i == 1 ? accent : const Color(0xFF343A4B),
        );
      }
    } else if (styleId == 'islands') {
      final paint = Paint();
      canvas
        ..drawRect(
          const Rect.fromLTWH(16, 111, 134, 6),
          paint..color = Colors.white,
        )
        ..drawRect(
          const Rect.fromLTWH(16, 128, 288, 2),
          paint..color = Colors.white54,
        )
        ..drawRect(const Rect.fromLTWH(16, 128, 116, 2), paint..color = accent)
        ..drawRRect(
          RRect.fromLTRBR(72, 141, 248, 165, const Radius.circular(12)),
          paint..color = const Color(0xFF14161E),
        )
        ..drawRect(const Rect.fromLTWH(84, 151, 42, 4), paint..color = accent);
      for (int i = 0; i < 4; i++) {
        canvas.drawCircle(
          Offset(149.0 + i * 27, 153),
          i == 1 ? 10 : 4,
          paint..color = i == 1 ? accent : Colors.white,
        );
      }
    } else {
      _paintCinema(canvas);
    }

    canvas.restore();
  }

  void _paintTimeline(Canvas canvas) {
    final paint = Paint();
    void box(double x, double y, double w, double h, Color color) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint..color = color);
    box(0, 119, 320, 61, const Color(0xFF0D1017));
    canvas.drawPath(
      Path()
        ..moveTo(16, 119)
        ..quadraticBezierTo(24, 88, 43, 108)
        ..quadraticBezierTo(52, 115, 95, 119)
        ..close(),
      paint..color = accent.withValues(alpha: .36),
    );
    box(16, 119, 288, 3, const Color(0xFF444854));
    box(16, 119, 80, 3, accent);
    box(95, 98, 1, 24, Colors.white);
    box(16, 125, 66, 2, accent);
    box(267, 125, 37, 2, Colors.white);
    box(16, 135, 160, 5, Colors.white);
    for (int i = 0; i < 4; i++) {
      final x = 16.0 + 72 * i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 149, 70, 21),
          const Radius.circular(2),
        ),
        paint..color = i == 1 ? accent : const Color(0xFF1C2230),
      );
      final ink = i == 1 ? Colors.black : Colors.white;
      box(x + 5, 156, 7, 7, ink);
      box(x + 16, 153, 16, 3, ink.withValues(alpha: .7));
      box(x + 16, 161, 42, 4, ink);
    }
  }

  void _paintCinema(Canvas canvas) {
    const Rect scrimRect = Rect.fromLTWH(0, 0, 320, 180);
    final Paint accentPaint = Paint()..color = accent;
    final Paint topIconPaint = Paint()..color = const Color(0xB8FFFFFF);
    canvas
      ..drawRect(
        scrimRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.46, 0.68, 0.88, 1.0],
            colors: [
              Color(0x0004060A),
              Color(0x6604060A),
              Color(0xD904060A),
              Color(0xEB04060A),
            ],
          ).createShader(scrimRect),
      )
      // Title bar.
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(20, 100, 126, 8),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFAFFFFFF),
      );

    // Top-right icon dots with active accent underlines.
    for (final double cx in const [248.0, 264.0, 280.0, 296.0]) {
      canvas.drawCircle(Offset(cx, 104), 3.5, topIconPaint);
    }
    for (final double cx in const [248.0, 280.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 3.0, 110, 6, 1.5),
          const Radius.circular(0.75),
        ),
        accentPaint,
      );
    }

    // Full-width energy curve with unplayed silhouette and played accent clip.
    final Path curveLine = Path()
      ..moveTo(20, 126)
      ..cubicTo(32, 112, 46, 112, 62, 118)
      ..cubicTo(78, 123, 94, 114, 112, 119)
      ..cubicTo(136, 124, 158, 112, 182, 118)
      ..cubicTo(208, 124, 236, 116, 262, 121)
      ..cubicTo(278, 124, 290, 125, 300, 126);
    final Path curveArea = Path.from(curveLine)
      ..lineTo(300, 126)
      ..lineTo(20, 126)
      ..close();
    canvas
      ..drawPath(curveArea, Paint()..color = const Color(0x26FFFFFF))
      ..save()
      ..clipRect(const Rect.fromLTWH(20, 108, 92, 20))
      ..drawPath(curveArea, Paint()..color = accent.withValues(alpha: 0.35))
      ..drawPath(
        curveLine,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore()
      // Progress bar track, played fill, and rimmed white focal knob.
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(20, 127, 280, 3.5),
          const Radius.circular(1.75),
        ),
        Paint()..color = const Color(0x45FFFFFF),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(20, 127, 92, 3.5),
          const Radius.circular(1.75),
        ),
        accentPaint,
      )
      ..drawCircle(
        const Offset(112, 128.75),
        5.5,
        Paint()..color = const Color(0xB804060A),
      )
      ..drawCircle(
        const Offset(112, 128.75),
        4.5,
        Paint()..color = Colors.white,
      )
      // Bottom row: focused white pill with inner dark ink bar + 3 muted labels.
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(20, 146, 62, 15),
          const Radius.circular(7.5),
        ),
        Paint()..color = Colors.white,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(30, 152, 42, 3),
          const Radius.circular(1.5),
        ),
        Paint()..color = const Color(0xFF0B0D12),
      );
    final Paint mutedLabelPaint = Paint()..color = const Color(0xB8FFFFFF);
    for (final (double x, double w) in const [
      (96.0, 44.0),
      (154.0, 42.0),
      (210.0, 40.0),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 151, w, 5),
          const Radius.circular(2.5),
        ),
        mutedLabelPaint,
      );
    }
  }

  void _paintClassic(Canvas canvas) {
    const Rect topScrim = Rect.fromLTWH(0, 0, 320, 56);
    const Rect bottomScrim = Rect.fromLTWH(0, 96, 320, 84);
    canvas
      ..drawRect(
        topScrim,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xCC000000), Color(0x00000000)],
          ).createShader(topScrim),
      )
      ..drawRect(
        bottomScrim,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xE0000000), Color(0x00000000)],
          ).createShader(bottomScrim),
      )
      // Top title & top-right icon pills.
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(14, 16, 130, 10),
          const Radius.circular(5),
        ),
        Paint()..color = Colors.white,
      );
    final Paint topIconPaint = Paint()..color = const Color(0x55FFFFFF);
    for (final double cx in const [246, 268, 290]) {
      canvas.drawCircle(Offset(cx, 21), 7, topIconPaint);
    }

    // Bordered time bar container.
    final RRect barBox = RRect.fromRectAndRadius(
      const Rect.fromLTWH(14, 114, 292, 20),
      const Radius.circular(6),
    );
    canvas
      ..drawRRect(barBox, Paint()..color = const Color(0x3DFFFFFF))
      ..drawRRect(
        barBox,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(26, 122, 268, 4),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0x4DFFFFFF),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(26, 122, 96, 4),
          const Radius.circular(2),
        ),
        Paint()..color = accent,
      );

    // Focused pill in accent + unfocused pills.
    final RRect focusedPill = RRect.fromRectAndRadius(
      const Rect.fromLTWH(14, 144, 68, 18),
      const Radius.circular(9),
    );
    canvas
      ..drawRRect(focusedPill, Paint()..color = accent)
      ..drawRRect(
        focusedPill,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    final Paint idlePill = Paint()..color = const Color(0x38FFFFFF);
    for (final double x in const [90, 152]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 144, 54, 18),
          const Radius.circular(9),
        ),
        idlePill,
      );
    }
  }

  @override
  bool shouldRepaint(_TvHudMiniPainter oldDelegate) =>
      oldDelegate.styleId != styleId || oldDelegate.accent != accent;
}

/// TV-only `播控配色` tile placed in `选择应用主题` (`color_select.dart`).
///
/// Renders nothing off TV (`!TvPlatform.isTv`).
class TvHudColorTile extends StatefulWidget {
  const TvHudColorTile({super.key});

  static const Key tileKey = ValueKey<String>('tvHudColor:tile');
  static const Key paletteKey = ValueKey<String>('tvHudColor:palette');
  static const Key previewKey = ValueKey<String>('tvHudColor:preview');
  static const Key customPickerKey = ValueKey<String>('tvHudColor:custom');

  static Key swatchKey(int index) =>
      ValueKey<String>('tvHudColor:swatch:$index');

  @override
  State<TvHudColorTile> createState() => _TvHudColorTileState();
}

class _TvHudColorTileState extends State<TvHudColorTile> {
  late TvHudColorMode _mode = TvHudColorMode.load();
  late int _customColor = TvHudColorResolver.loadCustomColor();

  String _savedStyleId() {
    try {
      final Object? raw = GStorage.setting.get(tvHudStyleKey);
      return raw is String ? raw : 'cinema';
    } catch (_) {
      return 'cinema';
    }
  }

  FlexSchemeVariant _schemeVariant() {
    try {
      return Pref.schemeVariant;
    } catch (_) {
      return FlexSchemeVariant.material;
    }
  }

  Future<void> _onTapTile() async {
    final TvHudColorMode? result = await showDialog<TvHudColorMode>(
      context: context,
      builder: (BuildContext context) => SelectDialog<TvHudColorMode>(
        title: '播控配色',
        value: _mode,
        values: TvHudColorMode.values.map((e) => (e, e.label)).toList(),
        subtitleBuilder: (context, index, value) => Text(
          value.description,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _mode = result);
    TvHudColorResolver.invalidateCache();
    try {
      unawaited(GStorage.setting.put(TvHudColorResolver.modeKey, result.id));
    } catch (_) {}
  }

  void _selectColor(int value) {
    setState(() => _customColor = value);
    TvHudColorResolver.invalidateCache();
    try {
      unawaited(GStorage.setting.put(TvHudColorResolver.customColorKey, value));
    } catch (_) {}
  }

  void _openCustomPicker(Color initialColor) {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        title: const Text('选择颜色'),
        content: SlideColorPicker(
          color: initialColor,
          onChanged: (Color? color) {
            if (color != null && mounted) {
              _selectColor(color.toARGB32());
            }
          },
        ),
      ),
    );
  }

  String _subtitleText() {
    if (_mode == TvHudColorMode.customList) {
      if (TvHudColorResolver.isCustomArgb(_customColor)) {
        return '当前：${_mode.label}';
      }
      return '当前：${_mode.label} · ${TvHudColorResolver.colorLabelFor(_customColor)}';
    }
    return '当前：${_mode.label}';
  }

  @override
  Widget build(BuildContext context) {
    if (!TvPlatform.isTv) return const SizedBox.shrink();

    final ThemeData theme = Theme.of(context);
    final TextStyle titleStyle = theme.textTheme.titleMedium!;
    final TextStyle subTitleStyle = theme.textTheme.labelMedium!.copyWith(
      color: theme.colorScheme.outline,
    );
    final FlexSchemeVariant variant = _schemeVariant();
    final String styleId = _savedStyleId();
    final String styleName = tvHudStyleNameFor(styleId);
    final bool isCustom = TvHudColorResolver.isCustomArgb(_customColor);
    final Color customSeed = TvHudColorResolver.seedColorFor(_customColor);

    final Color previewAccent = TvHudColorResolver.previewAccentFor(
      context: context,
      styleId: styleId,
      mode: TvHudColorMode.customList,
      customColor: _customColor,
      variant: variant,
    );

    final Widget paletteWrap = Wrap(
      spacing: 22,
      runSpacing: 18,
      alignment: WrapAlignment.center,
      children: [
        GestureDetector(
          key: TvHudColorTile.customPickerKey,
          behavior: HitTestBehavior.opaque,
          onTap: () => _openCustomPicker(customSeed),
          child: Column(
            spacing: 3,
            children: [
              ColorPalette(
                colorScheme: customSeed.asColorSchemeSeed(
                  variant,
                  Brightness.dark,
                ),
                selected: isCustom,
              ),
              Text(
                '自定义',
                style: TextStyle(
                  fontSize: 12,
                  color: isCustom ? null : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        ...colorThemeTypes.mapIndexed(
          (int i, ({Color color, String label}) e) {
            final bool isCurr = _customColor == i;
            return GestureDetector(
              key: TvHudColorTile.swatchKey(i),
              behavior: HitTestBehavior.opaque,
              onTap: () => _selectColor(i),
              child: Column(
                spacing: 3,
                children: [
                  ColorPalette(
                    colorScheme: e.color.asColorSchemeSeed(
                      variant,
                      Brightness.dark,
                    ),
                    selected: isCurr,
                  ),
                  Text(
                    e.label,
                    style: TextStyle(
                      fontSize: 12,
                      color: isCurr ? null : theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );

    final Widget previewBox = Column(
      key: TvHudColorTile.previewKey,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        SizedBox(
          width: 195,
          height: 110,
          child: TvHudStyleMiniDrawing(
            styleId: styleId,
            accent: previewAccent,
            borderRadius: const BorderRadius.all(Radius.circular(10)),
          ),
        ),
        Text(
          '$styleName · 预览',
          style: subTitleStyle.copyWith(fontSize: 13),
        ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          key: TvHudColorTile.tileKey,
          onTap: _onTapTile,
          leading: const Icon(Icons.color_lens_outlined),
          title: Text('播控配色', style: titleStyle),
          subtitle: Text(_subtitleText(), style: subTitleStyle),
        ),
        AnimatedHeightWidgetExt(
          expand: _mode == TvHudColorMode.customList,
          duration: const Duration(milliseconds: 200),
          child: Padding(
            key: TvHudColorTile.paletteKey,
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                if (constraints.maxWidth >= 680) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 24,
                    children: [
                      Expanded(child: paletteWrap),
                      previewBox,
                    ],
                  );
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 16,
                  children: [
                    paletteWrap,
                    previewBox,
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
