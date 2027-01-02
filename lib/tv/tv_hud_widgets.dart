part of 'tv_player_hud.dart';

// Standalone HUD widgets moved out of `tv_player_hud.dart` (M28.1, from
// M27.15). They own focus, overlay placement, list scrolling and observable
// subscriptions, and delegate all drawing to `TvHudStyle`.

/// Upstream's 高能进度条 (`buildDmChart`), shown while its setting and the
/// HUD's switch are on and the data has loaded. Its own widget behind a
/// [RepaintBoundary], outside the bar's position `Obx`, so the position
/// updates neither rebuild nor repaint it.
class _TvDmChart extends StatelessWidget {
  const _TvDmChart({
    super.key,
    required this.primary,
    required this.plPlayerController,
    required this.videoDetailController,
  });

  final Color primary;
  final PlPlayerController plPlayerController;
  final VideoDetailController videoDetailController;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Obx(() {
        final bool show =
            videoDetailController.showDmTrendChart.value &&
            plPlayerController.showDmChart;
        final List<double>? data =
            videoDetailController.dmTrend.value?.dataOrNull;
        if (!show || data == null || data.isEmpty) {
          return const SizedBox.shrink();
        }
        return buildDmChart(primary, data, videoDetailController);
      }),
    );
  }
}

/// SponsorBlock's segments (and Bilibili's own 片头 / 片尾 for PGC), under the
/// bar in their category colors, shown under upstream's conditions (its
/// bottom bar's `SegmentProgressBar`). Behind a [RepaintBoundary] like the
/// chart, so the bar's position updates don't repaint it.
class _TvSegmentMarks extends StatelessWidget {
  const _TvSegmentMarks({
    super.key,
    required this.plPlayerController,
    required this.videoDetailController,
  });

  final PlPlayerController plPlayerController;
  final VideoDetailController videoDetailController;

  @override
  Widget build(BuildContext context) {
    if (!plPlayerController.enableBlock) return const SizedBox.shrink();
    return RepaintBoundary(
      child: Obx(() {
        final List<Segment> segments = videoDetailController.segmentProgressList
            .toList();
        if (segments.isEmpty) return const SizedBox.shrink();
        return SegmentProgressBar(height: 4, segments: segments);
      }),
    );
  }
}

/// The uploader's chapters (章节) over the bar, with their titles, as
/// upstream's bar draws them (`ViewPointSegmentProgressBar`), while its
/// `showViewPoints` setting and the chapter switch are on.
class _TvChapterMarks extends StatelessWidget {
  const _TvChapterMarks({
    super.key,
    required this.plPlayerController,
    required this.videoDetailController,
  });

  final PlPlayerController plPlayerController;
  final VideoDetailController videoDetailController;

  @override
  Widget build(BuildContext context) {
    if (!plPlayerController.showViewPoints) return const SizedBox.shrink();
    return RepaintBoundary(
      child: Obx(() {
        final List<ViewPointSegment> chapters = videoDetailController
            .viewPointList
            .toList();
        if (chapters.isEmpty || !videoDetailController.showVP.value) {
          return const SizedBox.shrink();
        }
        // The dividers reach down across the bar (see the time bar's stack).
        return ViewPointSegmentProgressBar(height: 13, segments: chapters);
      }),
    );
  }
}

/// The time bar: the play/pause status icon, the position, the bar and the
/// duration. It's the HUD's first focus; [onKeyEvent] gives it the keys.
///
/// Listens to [seekListenable] independently of `_TvPlayerHudState` so seek
/// steps rebuild only the bar and seek display (`M28.1`, from `M27.4`).
class _TvTimeBar extends StatefulWidget {
  const _TvTimeBar({
    super.key,
    this.style = TvHudStyle.classic,
    required this.focusNode,
    required this.plPlayerController,
    required this.buttonsAboveBar,
    this.readout,
    this.videoDetailController,
    required this.seekListenable,
    this.seekPreview,
    required this.isPlaying,
    required this.onKeyEvent,
    required this.onFocusLost,
    this.chart,
    this.segments,
    this.chapters,
  });

  final TvHudStyle style;
  final FocusNode focusNode;
  final PlPlayerController plPlayerController;
  final bool buttonsAboveBar;
  final Widget? readout;
  final VideoDetailController? videoDetailController;
  final ValueListenable<TvHudSeekState?> seekListenable;
  final TvHudSeekPreview? seekPreview;
  final bool isPlaying;
  final FocusOnKeyEventCallback onKeyEvent;
  final VoidCallback onFocusLost;

  /// Drawn over the bar.
  final Widget? chart;

  /// Drawn just under the bar.
  final Widget? segments;

  /// A strip just over the bar, with dividers down across it.
  final Widget? chapters;

  @override
  State<_TvTimeBar> createState() => _TvTimeBarState();
}

class _TvTimeBarState extends State<_TvTimeBar> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final TvHudStyle style = widget.style;
    final TvHudColors colors = style.colorsFor(context);
    final pl = widget.plPlayerController;
    final vdc = widget.videoDetailController;
    final bool ownBarData = style.usesOwnBarData;
    return Focus(
      focusNode: widget.focusNode,
      autofocus: true,
      onFocusChange: (hasFocus) {
        setState(() => _focused = hasFocus);
        if (!hasFocus) widget.onFocusLost();
      },
      onKeyEvent: widget.onKeyEvent,
      child: ValueListenableBuilder<TvHudSeekState?>(
        valueListenable: widget.seekListenable,
        builder: (context, TvHudSeekState? seek, _) => Obx(() {
          List<double>? dmTrend;
          List<Segment>? segmentList;
          List<ViewPointSegment>? chapterList;
          if (ownBarData && vdc != null) {
            if (vdc.showDmTrendChart.value && pl.showDmChart) {
              final List<double>? data = vdc.dmTrend.value?.dataOrNull;
              if (data != null && data.isNotEmpty) dmTrend = data;
            }
            if (pl.enableBlock) {
              final List<Segment> segs = vdc.segmentProgressList.toList();
              if (segs.isNotEmpty) segmentList = segs;
            }
            if (pl.showViewPoints && vdc.showVP.value) {
              final List<ViewPointSegment> chaps = vdc.viewPointList.toList();
              if (chaps.isNotEmpty) chapterList = chaps;
            }
          }
          return style.buildTimeBar(
            context,
            colors,
            TvHudBarLook(
              buttonsAboveBar: widget.buttonsAboveBar,
              readout: widget.readout,
              position: pl.position.value,
              duration: pl.duration.value,
              buffered: pl.buffered.value,
              isPlaying: widget.isPlaying,
              focused: _focused,
              seek: seek,
              seekPreview: widget.seekPreview,
              chart: widget.chart,
              segments: widget.segments,
              chapters: widget.chapters,
              dmTrend: dmTrend,
              segmentList: segmentList,
              chapterList: chapterList,
            ),
          );
        }),
      ),
    );
  }
}

/// The name of a focused icon-only button, drawn under it in the overlay so
/// the row around it doesn't re-lay out on each step (agreed with the user,
/// 2026-11-07). It follows the button and stays [_TvFocusLabelLayout.margin]
/// inside the screen's edges (`N17`).
mixin _TvFocusLabelHost<T extends StatefulWidget> on State<T> {
  final OverlayPortalController _labelPortal = OverlayPortalController();

  /// From the button's `onFocusChange`. The label is in the overlay only
  /// while the button has focus, since it lays out again on each frame to
  /// follow the button.
  void _setFocusLabel(bool focused) {
    if (!mounted || focused == _labelPortal.isShowing) return;
    focused ? _labelPortal.show() : _labelPortal.hide();
  }

  /// For `initState`: whether the button's own [node] has the focus already,
  /// which shows the label too. A top-right button that moves to another row
  /// is made again, and its node keeps the focus, so no `onFocusChange` comes
  /// (`M27.3`).
  bool _startsFocused(FocusNode? node) {
    final bool focused = node?.hasFocus ?? false;
    if (focused) _setFocusLabel(true);
    return focused;
  }

  Widget _withFocusLabel({
    required TvHudStyle style,
    required TvHudColors colors,
    required bool iconOnly,
    required bool focused,
    required String label,
    required Widget child,
    bool above = false,
  }) {
    if (!iconOnly) return child;
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _labelPortal,
      overlayChildBuilder: (_, OverlayChildLayoutInfo info) {
        if (!focused) return const SizedBox.shrink();
        return CustomSingleChildLayout(
          delegate: _TvFocusLabelLayout(
            target: MatrixUtils.transformRect(
              info.childPaintTransform,
              Offset.zero & info.childSize,
            ),
            above: above,
          ),
          child: IgnorePointer(
            child: style.buildFocusLabel(context, colors, label),
          ),
        );
      },
      child: child,
    );
  }
}

/// Puts a focus label [gap] under (or over) its button, centred on it, and
/// moves it sideways to stay [margin] inside the overlay.
class _TvFocusLabelLayout extends SingleChildLayoutDelegate {
  const _TvFocusLabelLayout({required this.target, required this.above});

  /// The button, in the overlay's coordinates.
  final Rect target;
  final bool above;

  static const double gap = 6;
  static const double margin = 8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(
        Size(
          math.max(0, constraints.maxWidth - 2 * margin),
          constraints.maxHeight,
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (target.center.dx - childSize.width / 2).clamp(
      margin,
      math.max(margin, size.width - margin - childSize.width),
    ),
    above ? target.top - gap - childSize.height : target.bottom + gap,
  );

  @override
  bool shouldRelayout(_TvFocusLabelLayout oldDelegate) =>
      target != oldDelegate.target || above != oldDelegate.above;
}

/// 10-foot pill button used across the TV player HUD and option dialogs.
class _TvHudPillButton extends StatefulWidget {
  const _TvHudPillButton({
    super.key,
    this.style = TvHudStyle.classic,
    this.focusNode,
    this.autofocus = false,
    this.compact = false,
    this.iconOnly = false,
    this.labelAbove = false,
    this.active = false,
    this.alignment,
    this.icon,
    this.onKeyEvent,
    this.onFocusLost,
    this.dimmed = false,
    this.subtitle,
    required this.label,
    this.value,
    this.labelFormat = TvHudLabelFormat.nameOnly,
    this.surface = TvHudButtonSurface.hud,
    required this.onPressed,
  });

  final TvHudStyle style;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool compact;

  /// Drawn greyed: an option that can't be used as it is (a quality this TV
  /// can't play, M17.10). It still takes focus, so its reason can be read
  /// and Select can explain it.
  final bool dimmed;

  /// A second line under the label, in an option list (M17.10's detail
  /// line). Not shown on an icon-only pill.
  final String? subtitle;

  /// Draws the icon alone, with [label] under it while focused.
  final bool iconOnly;

  /// Draws the focus label above the button instead of under it.
  final bool labelAbove;
  final bool active;

  /// Aligns the label inside a pill that is laid out with tight constraints,
  /// such as the fixed-height rows of the option list dialog.
  final AlignmentGeometry? alignment;
  final IconData? icon;
  final FocusOnKeyEventCallback? onKeyEvent;
  final VoidCallback? onFocusLost;
  final String label;
  final String? value;
  final TvHudLabelFormat labelFormat;
  final TvHudButtonSurface surface;
  final VoidCallback onPressed;

  @override
  State<_TvHudPillButton> createState() => _TvHudPillButtonState();
}

class _TvHudPillButtonState extends State<_TvHudPillButton>
    with _TvFocusLabelHost {
  late bool _focused;

  @override
  void initState() {
    super.initState();
    _focused = _startsFocused(widget.focusNode);
  }

  @override
  Widget build(BuildContext context) {
    final TvHudStyle style = widget.style;
    final TvHudColors colors = style.colorsFor(context);
    final bool iconOnly = widget.iconOnly && widget.icon != null;
    final look = TvHudButtonLook(
      name: widget.label,
      value: widget.value,
      labelFormat: widget.labelFormat,
      icon: widget.icon,
      subtitle: widget.subtitle,
      alignment: widget.alignment,
      compact: widget.compact,
      iconOnly: iconOnly,
      labelAbove: widget.labelAbove,
      active: widget.active,
      dimmed: widget.dimmed,
      focused: _focused,
      surface: widget.surface,
    );
    return Focus(
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onFocusChange: (hasFocus) {
        setState(() => _focused = hasFocus);
        _setFocusLabel(hasFocus);
        if (!hasFocus) {
          widget.onFocusLost?.call();
        }
      },
      onKeyEvent: (node, event) {
        if (widget.onKeyEvent != null) {
          return widget.onKeyEvent!(node, event);
        }
        if (event is KeyDownEvent && _isSelectKey(event.logicalKey)) {
          widget.onPressed();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      // Pointer taps only. In directional mode the patched GestureDetector adds
      // a Focus of its own that D-pad traversal prefers over the Focus above
      // and whose key-down handler runs first, which would fire onTap on key
      // down and starve the Hold-Select handler (R8).
      child: _withFocusLabel(
        style: style,
        colors: colors,
        iconOnly: iconOnly,
        focused: _focused,
        label: look.label,
        above: widget.labelAbove,
        child: ExcludeFocus(
          child: GestureDetector(
            onTap: widget.onPressed,
            child: style.buildButton(context, colors, look),
          ),
        ),
      ),
    );
  }
}

/// Like / Hold-to-Triple-Like pill button for the 10-foot HUD.
class _TvTripleLikePill extends StatefulWidget {
  const _TvTripleLikePill({
    super.key,
    this.style = TvHudStyle.classic,
    this.focusNode,
    this.autofocus = false,
    this.compact = false,
    this.iconOnly = false,
    this.labelAbove = false,
    this.alignment,
    required this.icon,
    required this.label,
    this.value,
    this.labelFormat = TvHudLabelFormat.nameOnly,
    this.surface = TvHudButtonSurface.hud,
    required this.active,
    required this.tripleAnimation,
    required this.onStartTriple,
    required this.onCancelTriple,
  });

  final TvHudStyle style;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool compact;
  final bool iconOnly;
  final bool labelAbove;
  final AlignmentGeometry? alignment;
  final IconData icon;
  final String label;
  final String? value;
  final TvHudLabelFormat labelFormat;
  final TvHudButtonSurface surface;
  final bool active;
  final Animation<double> tripleAnimation;
  final VoidCallback onStartTriple;
  final ValueChanged<bool> onCancelTriple;

  @override
  State<_TvTripleLikePill> createState() => _TvTripleLikePillState();
}

class _TvTripleLikePillState extends State<_TvTripleLikePill>
    with _TvFocusLabelHost {
  late bool _focused;

  @override
  void initState() {
    super.initState();
    _focused = _startsFocused(widget.focusNode);
  }

  /// Select or a pointer is down on the pill: a hold is under way.
  bool _holding = false;

  void _startHold() {
    if (_holding) return;
    _holding = true;
    widget.onStartTriple();
  }

  /// [isTapUp] is true for a release; false when the hold was cut short,
  /// which upstream ends with no like.
  void _endHold(bool isTapUp) {
    if (!_holding) return;
    _holding = false;
    widget.onCancelTriple(isTapUp);
  }

  @override
  void dispose() {
    // Gone mid-hold (the HUD or the ⋮ menu closed under it): the hold ends
    // with no like, or upstream's timer finishes 三连 (`F5`).
    _endHold(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TvHudStyle style = widget.style;
    final TvHudColors colors = style.colorsFor(context);
    final bool iconOnly = widget.iconOnly;
    final String fullLabel = widget.labelFormat.join(
      widget.label,
      widget.value,
    );
    return Focus(
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onFocusChange: (hasFocus) {
        if (!hasFocus) _endHold(false);
        setState(() => _focused = hasFocus);
        _setFocusLabel(hasFocus);
      },
      onKeyEvent: (node, event) {
        if (!_isSelectKey(event.logicalKey)) {
          // Any other key ends a hold under way, here as well as in the
          // HUD's root handler: in the ⋮ menu, a dialog route, the root
          // never sees keys, and Menu there moves nothing (`F5`).
          if (event is KeyDownEvent) _endHold(false);
          return KeyEventResult.ignored;
        }
        switch (event) {
          case KeyDownEvent():
            _startHold();
          case KeyUpEvent():
            _endHold(true);
          case KeyRepeatEvent():
        }
        return KeyEventResult.handled;
      },
      child: _withFocusLabel(
        style: style,
        colors: colors,
        iconOnly: iconOnly,
        focused: _focused,
        label: fullLabel,
        above: widget.labelAbove,
        // An air mouse: press and hold as upstream's 点赞 button takes it
        // (`N17`). Excluded from focus as [_TvHudPillButton]'s is (R8).
        child: ExcludeFocus(
          child: GestureDetector(
            onTapDown: (_) => _startHold(),
            onTapUp: (_) => _endHold(true),
            onTapCancel: () => _endHold(false),
            child: AnimatedBuilder(
              animation: widget.tripleAnimation,
              builder: (context, _) {
                final double progress = widget.tripleAnimation.value;
                return style.buildButton(
                  context,
                  colors,
                  TvHudButtonLook(
                    name: widget.label,
                    value: widget.value,
                    labelFormat: widget.labelFormat,
                    icon: widget.icon,
                    alignment: widget.alignment,
                    compact: widget.compact,
                    iconOnly: iconOnly,
                    labelAbove: widget.labelAbove,
                    active: widget.active,
                    focused: _focused,
                    tripleProgress: progress > 0 ? progress : null,
                    surface: widget.surface,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _TvDialogOptionItem {
  const _TvDialogOptionItem({
    required this.title,
    this.icon,
    required this.selected,
    required this.onSelect,
    this.subtitle,
    this.dimmed = false,
  }) : isHeader = false;

  /// A group title between rows (切换路线's `协议 · 格式`); not focusable.
  const _TvDialogOptionItem.header(this.title)
    : icon = null,
      selected = false,
      onSelect = _noop,
      subtitle = null,
      dimmed = false,
      isHeader = true;

  /// A line under the title: what a row plays as, or why it can't
  /// (M17.10).
  final String? subtitle;

  /// Greyed but focusable: Select explains (or, for 仍要尝试, asks).
  final bool dimmed;

  static void _noop() {}

  final bool isHeader;

  final String title;

  /// Replaces the radio icon, for a row that opens something instead of
  /// choosing an option (such as `字幕设置` at the end of the track list).
  final IconData? icon;
  final bool selected;
  final VoidCallback onSelect;
}

enum _OptionLayout { standard, speed, episodes, quality, confirmation }

class _TvOptionListDialog extends StatefulWidget {
  const _TvOptionListDialog({
    this.style = TvHudStyle.classic,
    this.isInfoList = false,
    this.layout = _OptionLayout.standard,
    required this.title,
    required this.items,
  });

  final TvHudStyle style;
  final bool isInfoList;
  final _OptionLayout layout;
  final String title;
  final List<_TvDialogOptionItem> items;

  @override
  State<_TvOptionListDialog> createState() => _TvOptionListDialogState();
}

class _TvOptionListDialogState extends State<_TvOptionListDialog> {
  /// Rows have a fixed height: a lazy list only builds the rows near its
  /// viewport, so the current option's `autofocus` can only fire if the list
  /// starts scrolled to it, which needs known row positions. The height is
  /// measured from the label's real text style and text scale (the font size
  /// setting goes up to 1.6x), so a large label is never clipped.
  late double _itemExtent;

  /// The extra height of a row with a subtitle line.
  late double _subtitleExtent;

  /// The height the list asks for: all rows, up to `style.optionMaxListHeight`.
  /// [AlertDialog] can give it less (`N28`).
  double? _listHeight;
  ScrollController? _scrollController;
  final FocusNode _initialFocusNode = FocusNode(
    debugLabel: 'TvHudOption:initial',
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_initialFocusNode.context != null &&
          _initialFocusNode.canRequestFocus &&
          !_initialFocusNode.hasPrimaryFocus) {
        _initialFocusNode.requestFocus();
      }
    });
  }

  bool get _compactInfo =>
      widget.isInfoList && widget.style.optionUsesCompactInfoRows;

  bool get _grid => widget.style.usesOptionGrid && !widget.isInfoList;
  bool get _speed => _grid && widget.layout == _OptionLayout.speed;

  // Pack only indices. The ListView still builds just the visible rows.
  final _rows = <({int start, int end, int columns, double height})>[];
  int _initialRow = 0;

  void _packRows(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width - 96;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final (limit, minWidth) = switch (widget.style.optionColumns) {
      final int n => (n, 170.0),
      null => switch (widget.layout) {
        _OptionLayout.speed => (8, 87.0),
        _OptionLayout.quality => (4, 170.0),
        _ => (3, 210.0),
      },
    };
    final columns = _grid
        ? (width / (minWidth * scale)).floor().clamp(1, limit)
        : 1;
    final at = _autofocusIndex;
    final items = widget.items;
    bool fullWidth(int i) =>
        items[i].isHeader ||
        (widget.style.optionColumns != null && items[i].dimmed) ||
        (items[i].subtitle?.length ?? 0) > 22 ||
        (widget.layout == _OptionLayout.quality && items[i].subtitle != null);
    for (int start = 0; start < items.length;) {
      final count = fullWidth(start) ? 1 : columns;
      var end = start + 1;
      var height = _extentOf(start);
      while (end < items.length && end < start + count && !fullWidth(end)) {
        height = math.max(height, _extentOf(end++));
      }
      if (start <= at && at < end) _initialRow = _rows.length;
      _rows.add((start: start, end: end, columns: count, height: height));
      start = end;
    }
  }

  double _extentOf(int index) {
    if (_compactInfo) return _itemExtent;
    final String? subtitle = widget.items[index].subtitle;
    if (subtitle == null) return _itemExtent;
    return _itemExtent + _subtitleExtent * _lines(subtitle);
  }

  static int _lines(String text) => '\n'.allMatches(text).length + 1;

  double _offsetOf(int index) {
    var offset = 0.0;
    for (var i = 0; i < index; i++) {
      offset += _rows[i].height;
    }
    return offset;
  }

  /// A row just under a header brings the header into view with it, so a
  /// section's heading shows when focus reaches its first row from below
  /// (切换路线's first section, M17.10).
  void _revealHeaderAbove(int index) {
    if (index < 1 || !widget.items[_rows[index - 1].start].isHeader) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ScrollController? controller = _scrollController;
      if (!mounted || controller == null || !controller.hasClients) return;
      final double top = _offsetOf(index - 1);
      if (controller.offset > top) controller.jumpTo(top);
    });
  }

  int get _autofocusIndex {
    final int selectedIndex = widget.items.indexWhere((e) => e.selected);
    if (selectedIndex >= 0) return selectedIndex;
    return math.max(0, widget.items.indexWhere((e) => !e.isHeader));
  }

  /// Measures the row height once, with the text style the pill labels inherit
  /// inside the dialog ([contentContext]), and returns the list's height.
  double _ensureLayout(BuildContext contentContext) {
    if (_listHeight case final double height) return height;

    final TvHudStyle style = widget.style;
    final bool info = _compactInfo;
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: '国Ag',
        style: DefaultTextStyle.of(contentContext).style.merge(
          TextStyle(
            fontSize: style.optionFontSize(info: info),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(contentContext),
      maxLines: 1,
    )..layout();
    final double labelHeight = math.max(18.0, painter.height);
    painter.dispose();
    final TextPainter subtitlePainter = TextPainter(
      text: TextSpan(
        text: '国Ag',
        style: DefaultTextStyle.of(contentContext).style.merge(
          TextStyle(fontSize: style.optionSubtitleFontSize(info: info)),
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(contentContext),
      maxLines: 1,
    )..layout();
    _subtitleExtent = subtitlePainter.height.ceilToDouble();
    subtitlePainter.dispose();

    _itemExtent = math.max(
      style.optionMinItemExtent(info: info),
      (style.optionRowChrome(info: info) + labelHeight).ceilToDouble(),
    );
    _packRows(contentContext);
    return _listHeight = math.min(
      _offsetOf(_rows.length),
      style.optionMaxListHeight,
    );
  }

  bool _gridScrolls = false;

  // Flexible can give a three-row grid less than its requested height.
  // Listen for layout changes, including the first layout, not focus moves.
  bool _onGridMetrics(ScrollMetricsNotification event) {
    final scrolls = event.metrics.maxScrollExtent > event.metrics.minScrollExtent;
    if (event.depth == 0 && scrolls != _gridScrolls) {
      setState(() => _gridScrolls = scrolls);
    }
    return false;
  }

  /// Starts the list scrolled so the autofocus row is in the middle of the
  /// [viewport] the list really got. On the TV at 界面缩放 1.0 with the 1.2
  /// text scale, [AlertDialog]'s `Flexible` leaves it about 300–350 dp, and a
  /// row placed for `optionMaxListHeight` could open out of view (`N28`).
  ScrollController _ensureController(double viewport) {
    final ScrollController? existing = _scrollController;
    if (existing != null) return existing;
    final double total = _offsetOf(_rows.length);
    final double maxOffset = math.max(0.0, total - viewport);
    final int at = _initialRow;
    // A section's first row opens with its heading in view.
    final int top = at > 0 && widget.items[_rows[at - 1].start].isHeader
        ? at - 1
        : at;
    final double span =
        _offsetOf(math.min(at + 1, _rows.length)) - _offsetOf(top);
    final double centered = _offsetOf(top) - (viewport - span) / 2;
    return _scrollController = ScrollController(
      initialScrollOffset: centered.clamp(0.0, maxOffset),
    );
  }

  @override
  void dispose() {
    _initialFocusNode.dispose();
    _scrollController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TvHudStyle style = widget.style;
    final TvHudColors colors = style.colorsFor(context);
    final items = widget.items;
    final int autofocusIndex = _autofocusIndex;
    final bool wide = items.any((e) => e.subtitle != null);
    final bool info = _compactInfo;
    final TvHudButtonSurface rowSurface = info
        ? TvHudButtonSurface.infoRow
        : TvHudButtonSurface.optionList;

    Widget cell(int index, int row) {
      final item = items[index];
      if (item.isHeader) {
        return KeyedSubtree(
          key: TvPlayerHud.optionItemKey(index),
          child: style.buildOptionHeader(context, colors, item.title),
        );
      }
      return Padding(
        key: TvPlayerHud.optionItemKey(index),
        padding: EdgeInsets.symmetric(vertical: info ? 0.0 : 3.0),
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (hasFocus) {
            if (hasFocus) _revealHeaderAbove(row);
          },
          child: _TvHudPillButton(
            style: style,
            surface: rowSurface,
            compact: _speed,
            focusNode: index == autofocusIndex ? _initialFocusNode : null,
            autofocus: index == autofocusIndex,
            active: item.selected,
            dimmed: item.dimmed,
            subtitle: item.subtitle,
            alignment: Alignment.centerLeft,
            icon:
                item.icon ??
                (item.selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded),
            label: item.title,
            onPressed: item.onSelect,
          ),
        ),
      );
    }

    final Widget listBody = Builder(
      builder: (BuildContext contentContext) {
        final double measuredHeight = _ensureLayout(contentContext);
        final Widget listView = LayoutBuilder(
          builder: (_, BoxConstraints constraints) => ListView.builder(
            controller: _ensureController(constraints.maxHeight),
            itemExtentBuilder: (index, _) =>
                index < _rows.length ? _rows[index].height : null,
            itemCount: _rows.length,
            itemBuilder: (context, index) {
              final row = _rows[index];
              if (row.columns == 1) return cell(row.start, index);
              return Row(
                spacing: 6,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = row.start; i < row.start + row.columns; i++)
                    Expanded(
                      child: i < row.end
                          ? cell(i, index)
                          : const SizedBox.shrink(),
                    ),
                ],
              );
            },
          ),
        );
        if (_grid) {
          final threeRows = 3 * _itemExtent;
          final limit = widget.layout == _OptionLayout.episodes || _speed
              ? threeRows
              : math.max(threeRows, MediaQuery.sizeOf(context).height * .38);
          return NotificationListener<ScrollMetricsNotification>(
            onNotification: _onGridMetrics,
            child: SizedBox(
              height: math.min(measuredHeight, limit),
              child: listView,
            ),
          );
        }
        if (style.optionUsesExpandedHeight) {
          return listView;
        }
        return SizedBox(
          width: style.optionWidth(wide: wide, info: info),
          height: measuredHeight,
          child: listView,
        );
      },
    );

    String? current;
    if (_gridScrolls && items.isNotEmpty && items[autofocusIndex].selected) {
      final prefix = widget.layout == _OptionLayout.episodes ? '正在播放' : '当前';
      current = '$prefix：${items[autofocusIndex].title}';
    }

    return TvOwnFocusHighlight(
      enabled: style.showsOwnFocus,
      child: style.buildOptionListPanel(
        context,
        colors,
        title: widget.title,
        wide: wide,
        info: info,
        content: listBody,
        actions: [
          if (style.usesOptionGrid && current == null) const Spacer(),
          if (current != null)
            Expanded(
              child: Text(
                current,
                textAlign: TextAlign.left,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.primary, fontSize: 15),
              ),
            ),
          _TvHudPillButton(
            style: style,
            surface: TvHudButtonSurface.dialog,
            compact: true,
            label: widget.layout == _OptionLayout.confirmation ? '取消' : '返回',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
