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
      _paintStickers(canvas);
    } else if (styleId == 'dock') {
      _paintDock(canvas);
    } else if (styleId == 'islands') {
      _paintIslands(canvas);
    } else {
      _paintCinema(canvas);
    }

    canvas.restore();
  }

  void _paintStickers(Canvas canvas) {
    const ink = Color(0xFF10131C);
    const paper = Color(0xFFDDD6C4);
    const blue = Color(0xFF8FB0FF);
    const sheet = Color(0xFF262C40);
    final Paint fillPaint = Paint()..style = PaintingStyle.fill;
    final Paint strokePaint = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round;

    void sticker(
      Rect rect,
      Color fill, {
      double radius = 6.0,
      Offset shadow = const Offset(2.5, 3.5),
    }) {
      final RRect shape = RRect.fromRectAndRadius(
        rect,
        Radius.circular(radius),
      );
      canvas
        ..drawRRect(shape.shift(shadow), fillPaint..color = ink)
        ..drawRRect(shape, fillPaint..color = fill)
        ..drawRRect(shape, strokePaint);
    }

    // Title sticker.
    sticker(const Rect.fromLTWH(16, 12, 166, 20), paper, radius: 6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(24, 19, 134, 5),
        const Radius.circular(2.5),
      ),
      fillPaint..color = ink,
    );

    // 4 top-right icon stickers flush to x = 304.
    for (int i = 0; i < 4; i++) {
      sticker(
        Rect.fromLTWH(224.0 + i * 22.0, 14, 16, 16),
        i == 0 || i == 2 ? blue : paper,
        radius: 5,
        shadow: const Offset(2.0, 2.5),
      );
    }

    // Left and right paper time pills.
    sticker(const Rect.fromLTWH(16, 124, 34, 16), paper, radius: 5);
    sticker(const Rect.fromLTWH(270, 124, 34, 16), paper, radius: 5);

    // Subtle energy peak path above rail.
    final Path curveLine = Path()
      ..moveTo(56, 127)
      ..cubicTo(72, 114, 88, 115, 104, 122)
      ..cubicTo(118, 126, 130, 119, 140, 127);
    final Path curveArea = Path.from(curveLine)
      ..lineTo(140, 127)
      ..lineTo(56, 127)
      ..close();
    canvas
      ..drawPath(curveArea, fillPaint..color = accent.withValues(alpha: 0.42))
      ..drawPath(
        curveLine,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

    // Dark rail + played accent fill + circular playhead badge.
    const Rect railRect = Rect.fromLTWH(56, 128, 208, 8);
    final RRect railShape = RRect.fromRectAndRadius(
      railRect,
      const Radius.circular(4),
    );
    canvas
      ..drawRRect(
        railShape.shift(const Offset(2.0, 2.5)),
        fillPaint..color = ink,
      )
      ..drawRRect(railShape, fillPaint..color = sheet)
      ..save()
      ..clipRRect(railShape)
      ..drawRect(const Rect.fromLTWH(56, 128, 86, 8), fillPaint..color = accent)
      ..restore()
      ..drawRRect(railShape, strokePaint)
      ..drawCircle(
        const Offset(144, 134.5),
        7.5,
        fillPaint..color = ink,
      )
      ..drawCircle(
        const Offset(142, 132),
        7.5,
        fillPaint..color = accent,
      )
      ..drawCircle(
        const Offset(142, 132),
        7.5,
        strokePaint,
      );

    // 4 bottom stickers spanning 16..304; i == 1 focused & tilted.
    for (int i = 0; i < 4; i++) {
      final Rect rect = Rect.fromLTWH(16.0 + i * 74.3, 150, 65, 18);
      if (i == 1) {
        final Offset c = rect.center;
        canvas
          ..save()
          ..translate(c.dx, c.dy)
          ..rotate(-0.06)
          ..scale(1.06)
          ..translate(-c.dx, -c.dy);
        sticker(rect, accent, radius: 6);
        canvas.restore();
      } else {
        sticker(rect, paper, radius: 6);
      }
    }
  }

  void _paintDock(Canvas canvas) {
    final Paint paint = Paint();
    final RRect card = RRect.fromLTRBR(16, 104, 304, 171, const Radius.circular(9));
    canvas
      // Card + specular rim.
      ..drawRRect(card, paint..color = const Color(0xFF171B25))
      ..drawRRect(
        card,
        Paint()
          ..color = const Color(0x2EFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      )
      // Header title capsule.
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(23, 112, 126, 6),
          const Radius.circular(3),
        ),
        paint..color = Colors.white,
      );

    // 3-tile connected top-right group.
    for (int i = 0; i < 3; i++) {
      final double x = 244.0 + i * 18.0;
      final Radius left = Radius.circular(i == 0 ? 5.5 : 2.0);
      final Radius right = Radius.circular(i == 2 ? 5.5 : 2.0);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, 110, 16, 11),
          topLeft: left,
          bottomLeft: left,
          topRight: right,
          bottomRight: right,
        ),
        paint
          ..color = i == 0
              ? accent.withValues(alpha: 0.45)
              : const Color(0xFF242937),
      );
    }

    // Recessed bar well + curve + track + knob.
    final RRect well = RRect.fromRectAndRadius(
      const Rect.fromLTWH(23, 128, 274, 14),
      const Radius.circular(7),
    );
    final Path curve = Path()
      ..moveTo(31, 136)
      ..cubicTo(48, 131, 66, 131, 86, 134)
      ..cubicTo(104, 136, 120, 132, 136, 136)
      ..close();
    canvas
      ..drawRRect(well, paint..color = const Color(0xFF10131B))
      ..drawRRect(
        well,
        Paint()
          ..color = const Color(0x1FFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      )
      ..drawPath(curve, paint..color = accent.withValues(alpha: 0.35))
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(31, 136, 258, 2.5),
          const Radius.circular(1.25),
        ),
        paint..color = const Color(0x42FFFFFF),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(31, 136, 105, 2.5),
          const Radius.circular(1.25),
        ),
        paint..color = accent,
      )
      ..drawCircle(const Offset(136, 137.25), 3.2, paint..color = accent);

    // Connected 4-button bottom group.
    for (int i = 0; i < 4; i++) {
      final double x = 23.0 + i * 69.0;
      final Radius left = Radius.circular(i == 0 || i == 1 ? 8.5 : 2.5);
      final Radius right = Radius.circular(i == 1 || i == 3 ? 8.5 : 2.5);
      canvas
        ..drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(x, 147, 67, 17),
            topLeft: left,
            bottomLeft: left,
            topRight: right,
            bottomRight: right,
          ),
          paint..color = i == 1 ? accent : const Color(0xFF242937),
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 16, 154, 35, 3),
            const Radius.circular(1.5),
          ),
          paint
            ..color = i == 1 ? const Color(0xFF122D5F) : Colors.white70,
        );
    }
  }

  void _paintIslands(Canvas canvas) {
    final Paint paint = Paint();
    const Rect scrimRect = Rect.fromLTWH(0, 0, 320, 180);
    canvas
      // Bottom cinema scrim.
      ..drawRect(
        scrimRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.35, 1.0],
            colors: [Color(0x0004060A), Color(0xCC04060A)],
          ).createShader(scrimRect),
      )
      // Title bar.
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(16, 102, 128, 6),
          const Radius.circular(3),
        ),
        paint..color = Colors.white,
      );

    // 3 top-right dark circular dots.
    final Paint dotStroke = Paint()
      ..color = const Color(0x38FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (final double cx in const [278.0, 290.0, 302.0]) {
      canvas
        ..drawCircle(Offset(cx, 105), 4.0, paint..color = const Color(0xFF14161E))
        ..drawCircle(Offset(cx, 105), 4.0, dotStroke);
    }

    // Energy curve + tiny time bars + rounded track + knob.
    final Path curve = Path()
      ..moveTo(34, 123)
      ..cubicTo(52, 111, 70, 113, 90, 118)
      ..cubicTo(108, 121, 122, 116, 136, 123)
      ..close();
    canvas
      ..drawPath(curve, paint..color = accent.withValues(alpha: 0.45))
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(16, 123, 14, 3),
          const Radius.circular(1.5),
        ),
        paint..color = const Color(0xCCFFFFFF),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(290, 123, 14, 3),
          const Radius.circular(1.5),
        ),
        paint..color = const Color(0xCCFFFFFF),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(34, 123, 252, 3),
          const Radius.circular(1.5),
        ),
        paint..color = const Color(0x55FFFFFF),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(34, 123, 100, 3),
          const Radius.circular(1.5),
        ),
        paint..color = accent,
      )
      ..drawCircle(const Offset(134, 124.5), 4.0, paint..color = Colors.white)
      ..drawCircle(
        const Offset(134, 124.5),
        4.0,
        Paint()
          ..color = const Color(0xFF14161E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );

    // Sculpted floating stadium pill.
    final RRect pill = RRect.fromLTRBR(54, 139, 266, 167, const Radius.circular(14));
    canvas
      ..drawRRect(pill, paint..color = const Color(0xFF14161E))
      ..drawRRect(
        pill,
        Paint()
          ..color = const Color(0x3DFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      )
      // Stacked 2-line caption + vertical hairline divider.
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(68, 147, 22, 3),
          const Radius.circular(1.5),
        ),
        paint..color = accent,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(68, 154, 42, 4.5),
          const Radius.circular(2),
        ),
        paint..color = Colors.white,
      )
      ..drawRect(
        const Rect.fromLTWH(120, 146, 1, 14),
        paint..color = const Color(0x2EFFFFFF),
      );

    // 4 circular keycaps (i == 1 focused orb with dark cutout ring).
    final Paint wellStroke = Paint()
      ..color = const Color(0x33FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (int i = 0; i < 4; i++) {
      final Offset c = Offset(144.0 + i * 30.0, 153.0);
      if (i == 1) {
        canvas
          ..drawCircle(c, 12.0, paint..color = const Color(0xFF14161E))
          ..drawCircle(c, 10.0, paint..color = accent)
          ..drawCircle(c, 3.0, paint..color = const Color(0xFF122D5F));
      } else {
        canvas
          ..drawCircle(c, 8.0, paint..color = const Color(0xFF222634))
          ..drawCircle(c, 8.0, wellStroke)
          ..drawCircle(c, 2.5, paint..color = Colors.white);
      }
    }
  }

  void _paintTimeline(Canvas canvas) {
    final Paint paint = Paint();
    void box(double x, double y, double w, double h, Color color) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint..color = color);

    // Deck base + top hairline.
    box(0, 114, 320, 66, const Color(0xFF0D1017));
    box(0, 114, 320, 1.5, const Color(0xFF2A3346));

    // Full-width dual-peak waveform meeting y = 114.
    final Path waveLine = Path()
      ..moveTo(16, 114)
      ..cubicTo(30, 88, 48, 92, 68, 104)
      ..cubicTo(86, 111, 96, 98, 116, 106)
      ..cubicTo(148, 114, 184, 92, 220, 104)
      ..cubicTo(256, 113, 282, 106, 304, 114);
    final Path waveArea = Path.from(waveLine)
      ..lineTo(304, 114)
      ..lineTo(16, 114)
      ..close();
    canvas
      ..drawPath(waveArea, paint..color = const Color(0xB810141E))
      ..drawPath(
        waveLine,
        Paint()
          ..color = const Color(0x8098A6C0)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..save()
      ..clipRect(const Rect.fromLTWH(16, 84, 88, 32))
      ..drawPath(waveArea, paint..color = accent.withValues(alpha: 0.34))
      ..drawPath(
        waveLine,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();

    // Track: base, buffer, played.
    box(16, 114, 288, 4, const Color(0xFF252C3B));
    box(16, 114, 122, 4, const Color(0xFF566075));
    box(16, 114, 88, 4, accent);

    // Playhead at x = 104: dark flanking rails, 3 px white blade, 9x4 crown.
    box(101.5, 94, 5, 26, const Color(0xFF0D1017));
    box(102.5, 94, 3, 26, Colors.white);
    box(99.5, 90, 9, 4, Colors.white);

    // Telemetry + timecode strip + hairline.
    box(16, 123, 24, 2.5, const Color(0xFFD6DCE8));
    box(44, 123, 18, 2.5, accent);
    box(66, 123, 28, 2.5, const Color(0xFFD6DCE8));
    box(264, 123, 40, 2.5, Colors.white);
    box(16, 130, 288, 1, const Color(0xFF202736));

    // Header: title bar + 3 right compact keycap squares.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 136, 146, 6),
        const Radius.circular(1.5),
      ),
      paint..color = Colors.white,
    );
    final Paint cellStroke = Paint()
      ..color = const Color(0xFF2A3346)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (int i = 0; i < 3; i++) {
      final double x = 264.0 + i * 14.0;
      final RRect keycap = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 134, 11, 10),
        const Radius.circular(2),
      );
      canvas
        ..drawRRect(keycap, paint..color = const Color(0xFF151A25))
        ..drawRRect(keycap, cellStroke);
      if (i == 0) {
        canvas.drawCircle(Offset(x + 5.5, 139), 2.0, paint..color = accent);
      }
    }

    // Bottom 4 cells with clean 2-stroke interiors.
    for (int i = 0; i < 4; i++) {
      final double x = 16.0 + i * 73.0;
      final bool focused = i == 1;
      final RRect cell = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 150, 69, 22),
        const Radius.circular(2.5),
      );
      canvas.drawRRect(
        cell,
        paint..color = focused ? accent : const Color(0xFF151A25),
      );
      if (!focused) {
        canvas.drawRRect(cell, cellStroke);
      }
      final Color ink = focused ? const Color(0xFF1A1403) : Colors.white;
      box(x + 6, 158.5, 5, 5, focused ? ink : const Color(0xFFA3ACC0));
      box(x + 15, 155, 18, 2.5, ink.withValues(alpha: 0.72));
      box(x + 15, 161.5, 34, 3.5, ink);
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
