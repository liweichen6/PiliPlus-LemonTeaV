part of 'tv_player_hud.dart';

// Seek-preview sprite-sheet loader, LRU cache, and painter for the TV HUD
// (`M28.8`, `docs/tv/HUD_STYLES.md`). Loads Bilibili's `videoshot` sprite
// sheets with a serialized single-slot decode queue, caps decoded cell width
// at 240 px, keeps at most two decoded sheets in memory, and frees them on
// eviction, toggle-off, video change, or HUD disposal.

typedef TvVideoShotFetcher =
    Future<LoadingState<VideoShotData>> Function({
      required String bvid,
      required int cid,
    });

typedef TvSheetDownloader = Future<String?> Function(String url);

typedef TvSheetDecoder =
    Future<TvDecodedPreviewSheet?> Function(
      String url, {
      required int imgXLen,
      required int imgYLen,
      required double imgXSize,
      required double imgYSize,
    });

@immutable
class TvDecodedPreviewSheet {
  const TvDecodedPreviewSheet({
    required this.image,
    required this.cellWidth,
    required this.cellHeight,
    required this.decodedWidth,
    required this.decodedHeight,
  });

  final ui.Image image;
  final double cellWidth;
  final double cellHeight;
  final int decodedWidth;
  final int decodedHeight;
}

class TvHudSeekPreview extends ChangeNotifier {
  TvHudSeekPreview() : _enabled = loadEnabled();

  static const int maxCachedSheets = 2;
  static const int maxCellDecodeWidth = 240;
  static const double previewHeight = 121.5;
  static const double maxPreviewWidth = 216.0;
  static const double minPreviewWidth = 96.0;

  @visibleForTesting
  static TvVideoShotFetcher? debugFetcher;

  @visibleForTesting
  static TvSheetDownloader? debugDownloader;

  @visibleForTesting
  static TvSheetDecoder? debugDecoder;

  static bool loadEnabled() {
    try {
      return Pref.showSeekPreview;
    } catch (_) {
      return true;
    }
  }

  static Future<void> saveEnabled(bool value) async {
    try {
      await GStorage.setting.put(SettingBoxKey.showSeekPreview, value);
    } catch (_) {}
  }

  /// Target decode width for a sheet with [encodedWidth] and [imgXLen] columns.
  /// Returns `null` when the sheet is already at or below `imgXLen * 240` px
  /// so smaller sheets are never upscaled.
  static int? computeTargetWidth({
    required int encodedWidth,
    required int imgXLen,
  }) {
    final int maxSheetWidth = math.max(1, imgXLen) * maxCellDecodeWidth;
    if (encodedWidth > maxSheetWidth) {
      return maxSheetWidth;
    }
    return null;
  }

  /// Maps [targetSeconds] to its sprite-sheet page and grid cell using
  /// `imgXLen` as the row stride (fixing upstream's `imgYLen` typo).
  static ({int index, int page, int x, int y})? frameLocation(
    VideoShotData data,
    int targetSeconds,
  ) {
    if (data.image.isEmpty ||
        data.imgXLen <= 0 ||
        data.imgYLen <= 0 ||
        data.index.isEmpty) {
      return null;
    }
    final int totalPerImage = data.imgXLen * data.imgYLen;
    final int maxIdx = data.image.length * totalPerImage - 1;
    if (maxIdx < 0) return null;
    final int raw = data.index.where((int t) => t <= targetSeconds).length - 2;
    final int index = raw.clamp(0, maxIdx);
    final int page = (index ~/ totalPerImage).clamp(0, data.image.length - 1);
    final int align = index % totalPerImage;
    final int x = align % data.imgXLen;
    final int y = align ~/ data.imgXLen;
    return (index: index, page: page, x: x, y: y);
  }

  final LinkedHashMap<int, TvDecodedPreviewSheet> _sheets =
      LinkedHashMap<int, TvDecodedPreviewSheet>();
  final Set<int> _failedPages = <int>{};
  final List<ui.Image> _pendingDispose = <ui.Image>[];

  bool _enabled;
  VideoShotData? _data;
  String? _videoKey;
  bool _apiLoading = false;
  bool _apiFailed = false;
  int? _lastSeekSeconds;
  int? _wantedPage;
  int? _activePage;
  bool _workerRunning = false;
  int _generation = 0;
  bool _disposed = false;

  VoidCallback? onMetadataReady;

  bool get enabled => _enabled;
  VideoShotData? get data => _data;
  bool get shouldReserveSpace => _enabled && _data != null && !_apiFailed;

  /// Whether space should be reserved for the preview frame at [targetSeconds].
  /// Returns `false` when disabled, metadata is unavailable/failed, or the
  /// target sprite-sheet page previously failed to download or decode.
  bool shouldReserveSpaceFor(int targetSeconds) {
    if (!shouldReserveSpace) return false;
    final loc = frameLocation(_data!, targetSeconds);
    if (loc == null) return false;
    return !_failedPages.contains(loc.page);
  }

  @visibleForTesting
  int get cachedSheetCount => _sheets.length;

  @visibleForTesting
  List<int> get cachedPages => _sheets.keys.toList(growable: false);

  @visibleForTesting
  int? get activePage => _activePage;

  @visibleForTesting
  int get pendingDisposeCount => _pendingDispose.length;

  void setEnabled(bool value, {String? bvid, int? cid}) {
    if (_enabled == value) return;
    _enabled = value;
    if (!value) {
      clear();
      return;
    }
    if (!_disposed) {
      notifyListeners();
    }
    attachVideo(bvid: bvid, cid: cid);
  }

  void attachVideo({required String? bvid, required int? cid}) {
    final String? key =
        (bvid == null || bvid.isEmpty || cid == null || cid <= 0)
        ? null
        : '$bvid:$cid';
    if (key != _videoKey) {
      clear();
      _videoKey = key;
    }
    if (_enabled &&
        key != null &&
        _data == null &&
        !_apiLoading &&
        !_apiFailed) {
      unawaited(prefetchMetadata(bvid: bvid!, cid: cid!));
    }
  }

  Future<void> prefetchMetadata({
    required String bvid,
    required int cid,
  }) async {
    if (!_enabled || _disposed || _apiLoading) return;
    final int gen = _generation;
    _apiLoading = true;
    _apiFailed = false;
    try {
      final TvVideoShotFetcher fetcher = debugFetcher ?? VideoHttp.videoshot;
      final LoadingState<VideoShotData> res = await fetcher(
        bvid: bvid,
        cid: cid,
      );
      if (gen != _generation || _disposed) return;
      _apiLoading = false;
      if (res is Success<VideoShotData>) {
        final VideoShotData shot = res.response;
        if (shot.image.isNotEmpty &&
            shot.index.isNotEmpty &&
            shot.imgXLen > 0 &&
            shot.imgYLen > 0) {
          _data = shot;
          if (_lastSeekSeconds case final int sec?) {
            onSeek(sec);
          } else {
            onMetadataReady?.call();
          }
        } else {
          _apiFailed = true;
        }
      } else {
        _apiFailed = true;
      }
      notifyListeners();
    } catch (_) {
      if (gen != _generation || _disposed) return;
      _apiLoading = false;
      _apiFailed = true;
      notifyListeners();
    }
  }

  void warmAt(int seconds) {
    if (!_enabled || _disposed) return;
    final VideoShotData? data = _data;
    if (data == null || _apiFailed) return;
    final loc = frameLocation(data, seconds);
    if (loc == null) return;
    _requestPage(loc.page);
  }

  void onSeek(int targetSeconds) {
    _lastSeekSeconds = targetSeconds;
    if (!_enabled || _disposed) return;
    final VideoShotData? data = _data;
    if (data == null || _apiFailed) return;
    final loc = frameLocation(data, targetSeconds);
    if (loc == null) return;
    _requestPage(loc.page);
  }

  void _requestPage(int page) {
    if (_disposed) return;
    final VideoShotData? data = _data;
    if (data == null || page < 0 || page >= data.image.length) return;
    if (_sheets.containsKey(page)) {
      final TvDecodedPreviewSheet sheet = _sheets.remove(page)!;
      _sheets[page] = sheet;
      _wantedPage = null;
      return;
    }
    if (_failedPages.contains(page)) return;
    _wantedPage = page;
    if (!_workerRunning) {
      unawaited(_pumpDecodeQueue(_generation));
    }
  }

  void _markPageFailed(int target) {
    final bool wasWanted = _wantedPage == target;
    _failedPages.add(target);
    if (wasWanted) {
      _wantedPage = null;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  Future<void> _pumpDecodeQueue(int gen) async {
    _workerRunning = true;
    try {
      while (!_disposed && gen == _generation) {
        final int? target = _wantedPage;
        if (target == null ||
            _sheets.containsKey(target) ||
            _failedPages.contains(target)) {
          break;
        }
        final VideoShotData? data = _data;
        if (data == null || target < 0 || target >= data.image.length) {
          if (_wantedPage == target) _wantedPage = null;
          break;
        }
        final String url = data.image[target];
        final String? decodeInput;
        if (debugDownloader != null) {
          decodeInput = await _safeDownload(debugDownloader!, url);
        } else if (debugDecoder != null) {
          decodeInput = url;
        } else {
          decodeInput = await _safeDownload(_defaultDownload, url);
        }
        if (gen != _generation || _disposed) return;
        // Superseded while downloading: keep file in disk cache, skip decode.
        if (_wantedPage != target) continue;
        if (decodeInput == null) {
          _markPageFailed(target);
          continue;
        }

        TvDecodedPreviewSheet? sheet;
        try {
          sheet = debugDecoder != null
              ? await debugDecoder!(
                  decodeInput,
                  imgXLen: data.imgXLen,
                  imgYLen: data.imgYLen,
                  imgXSize: data.imgXSize,
                  imgYSize: data.imgYSize,
                )
              : await _defaultDecodeFromFile(
                  decodeInput,
                  imgXLen: data.imgXLen,
                  imgYLen: data.imgYLen,
                  imgXSize: data.imgXSize,
                  imgYSize: data.imgYSize,
                );
        } catch (_) {
          if (gen != _generation || _disposed) return;
          _markPageFailed(target);
          continue;
        }
        if (gen != _generation || _disposed) {
          sheet?.image.dispose();
          return;
        }
        if (sheet == null) {
          _markPageFailed(target);
          continue;
        }
        _storeSheet(target, sheet);
        if (_wantedPage == target) {
          _wantedPage = null;
        }
        notifyListeners();
      }
    } finally {
      _workerRunning = false;
      if (!_disposed &&
          _wantedPage != null &&
          !_sheets.containsKey(_wantedPage) &&
          !_failedPages.contains(_wantedPage)) {
        unawaited(_pumpDecodeQueue(_generation));
      }
    }
  }

  static Future<String?> _safeDownload(
    TvSheetDownloader downloader,
    String url,
  ) async {
    try {
      return await downloader(url);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _defaultDownload(String url) async {
    final String cacheKey = Utils.getFileName(url, fileExt: false);
    final String resolvedUrl = ImageUtils.safeThumbnailUrl(url);
    final file = await CacheManager.manager.getSingleFile(
      resolvedUrl,
      key: cacheKey,
      headers: Constants.baseHeaders,
    );
    return file.path;
  }

  static Future<TvDecodedPreviewSheet?> _defaultDecodeFromFile(
    String path, {
    required int imgXLen,
    required int imgYLen,
    required double imgXSize,
    required double imgYSize,
  }) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      buffer = await ui.ImmutableBuffer.fromFilePath(path);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width <= 0 || descriptor.height <= 0) {
        return null;
      }
      final int? targetWidth = computeTargetWidth(
        encodedWidth: descriptor.width,
        imgXLen: imgXLen,
      );
      codec = await descriptor.instantiateCodec(targetWidth: targetWidth);
      final ui.FrameInfo frame = await codec.getNextFrame();
      final ui.Image image = frame.image;
      if (image.width <= 0 || image.height <= 0) {
        image.dispose();
        return null;
      }
      final double scaleX = image.width / descriptor.width;
      final double scaleY = image.height / descriptor.height;
      final double cellWidth = imgXSize > 0
          ? imgXSize * scaleX
          : image.width / imgXLen;
      final double cellHeight = imgYSize > 0
          ? imgYSize * scaleY
          : image.height / imgYLen;
      return TvDecodedPreviewSheet(
        image: image,
        cellWidth: cellWidth,
        cellHeight: cellHeight,
        decodedWidth: image.width,
        decodedHeight: image.height,
      );
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  void _storeSheet(int page, TvDecodedPreviewSheet sheet) {
    final TvDecodedPreviewSheet? existing = _sheets.remove(page);
    if (existing != null && !identical(existing.image, sheet.image)) {
      _scheduleDispose(existing.image);
    }
    _sheets[page] = sheet;
    while (_sheets.length > maxCachedSheets) {
      int? evictKey;
      for (final int key in _sheets.keys) {
        if (key != _activePage && key != page) {
          evictKey = key;
          break;
        }
      }
      evictKey ??= _sheets.keys.first;
      final TvDecodedPreviewSheet evicted = _sheets.remove(evictKey)!;
      _scheduleDispose(evicted.image);
    }
  }

  void _scheduleDispose(ui.Image image) {
    if (_pendingDispose.contains(image)) return;
    _pendingDispose.add(image);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pendingDispose.remove(image)) {
        image.dispose();
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _disposeAllImages() {
    final List<TvDecodedPreviewSheet> sheets = _sheets.values.toList();
    _sheets.clear();
    for (final TvDecodedPreviewSheet sheet in sheets) {
      sheet.image.dispose();
    }
    final List<ui.Image> pending = List<ui.Image>.from(_pendingDispose);
    _pendingDispose.clear();
    for (final ui.Image image in pending) {
      image.dispose();
    }
  }

  ({ui.Image image, Rect srcRect, double aspect})? frameFor(int targetSeconds) {
    if (!_enabled) return null;
    final VideoShotData? data = _data;
    if (data == null || _apiFailed) return null;
    final loc = frameLocation(data, targetSeconds);
    if (loc == null) return null;
    final TvDecodedPreviewSheet? sheet = _sheets[loc.page];
    if (sheet == null || sheet.cellWidth <= 0 || sheet.cellHeight <= 0) {
      return null;
    }
    _sheets.remove(loc.page);
    _sheets[loc.page] = sheet;
    _activePage = loc.page;
    final double imgW = sheet.image.width.toDouble();
    final double imgH = sheet.image.height.toDouble();
    final double left = (loc.x * sheet.cellWidth).clamp(0.0, imgW);
    final double top = (loc.y * sheet.cellHeight).clamp(0.0, imgH);
    final double width = math.min(sheet.cellWidth, imgW - left);
    final double height = math.min(sheet.cellHeight, imgH - top);
    if (width <= 0 || height <= 0) return null;
    return (
      image: sheet.image,
      srcRect: Rect.fromLTWH(left, top, width, height),
      aspect: sheet.cellWidth / sheet.cellHeight,
    );
  }

  void clear() {
    _generation++;
    _data = null;
    _videoKey = null;
    _apiLoading = false;
    _apiFailed = false;
    _failedPages.clear();
    _wantedPage = null;
    _activePage = null;
    _lastSeekSeconds = null;
    final List<TvDecodedPreviewSheet> sheets = _sheets.values.toList();
    _sheets.clear();
    if (_disposed) {
      for (final TvDecodedPreviewSheet sheet in sheets) {
        sheet.image.dispose();
      }
      final List<ui.Image> pending = List<ui.Image>.from(_pendingDispose);
      _pendingDispose.clear();
      for (final ui.Image image in pending) {
        image.dispose();
      }
      return;
    }
    for (final TvDecodedPreviewSheet sheet in sheets) {
      _scheduleDispose(sheet.image);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _workerRunning = false;
    onMetadataReady = null;
    _disposeAllImages();
    super.dispose();
  }
}

class _TvSeekPreviewImage extends StatelessWidget {
  const _TvSeekPreviewImage({
    required this.preview,
    required this.targetSeconds,
    this.borderColor,
    this.borderWidth = 0.0,
    this.borderRadius,
    this.borderOverride,
    this.fixedWidth,
    this.shadows,
    this.bottomSpacing = 0.0,
  });

  static const Color _backgroundColor = Color(0xFF0D1017);

  final TvHudSeekPreview preview;
  final int targetSeconds;
  final Color? borderColor;
  final double borderWidth;
  final BorderRadius? borderRadius;
  final BoxBorder? borderOverride;
  final double? fixedWidth;
  final List<BoxShadow>? shadows;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: preview,
      builder: (BuildContext _, Widget? _) {
        if (!preview.shouldReserveSpaceFor(targetSeconds)) {
          return const SizedBox.shrink();
        }
        final frame = preview.frameFor(targetSeconds);
        final double aspect =
            (frame != null && frame.aspect.isFinite && frame.aspect > 0)
            ? frame.aspect
            : (16.0 / 9.0);
        const double height = TvHudSeekPreview.previewHeight;
        final double width =
            fixedWidth ??
            (height * aspect).clamp(
              TvHudSeekPreview.minPreviewWidth,
              TvHudSeekPreview.maxPreviewWidth,
            );
        final BoxBorder? border =
            borderOverride ??
            (borderColor != null && borderWidth > 0
                ? Border.all(color: borderColor!, width: borderWidth)
                : null);
        final EdgeInsets borderInsets = border?.dimensions is EdgeInsets
            ? border!.dimensions as EdgeInsets
            : EdgeInsets.zero;
        final double innerW = math.max(0.0, width - borderInsets.horizontal);
        final double innerH = math.max(0.0, height - borderInsets.vertical);

        Widget content = frame == null
            ? SizedBox(width: innerW, height: innerH)
            : RepaintBoundary(
                key: TvPlayerHud.seekPreviewImageKey,
                child: CustomPaint(
                  size: Size(innerW, innerH),
                  painter: _TvSeekPreviewPainter(
                    image: frame.image,
                    srcRect: frame.srcRect,
                  ),
                ),
              );

        if (borderRadius case final BorderRadius radius?) {
          final double shrink = borderWidth > 0 ? borderWidth : 0.0;
          content = ClipRRect(
            borderRadius: BorderRadius.circular(
              math.max(0.0, radius.topLeft.x - shrink),
            ),
            child: content,
          );
        }

        final Widget box = Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: _backgroundColor,
            border: border,
            borderRadius: borderRadius,
            boxShadow: shadows,
          ),
          clipBehavior: borderRadius != null ? Clip.antiAlias : Clip.none,
          child: content,
        );
        return bottomSpacing > 0
            ? Padding(
                padding: EdgeInsets.only(bottom: bottomSpacing),
                child: box,
              )
            : box;
      },
    );
  }
}

class _TvSeekPreviewPainter extends CustomPainter {
  const _TvSeekPreviewPainter({
    required this.image,
    required this.srcRect,
  });

  final ui.Image image;
  final Rect srcRect;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 ||
        size.height <= 0 ||
        srcRect.width <= 0 ||
        srcRect.height <= 0) {
      return;
    }
    final FittedSizes fitted = applyBoxFit(
      BoxFit.contain,
      srcRect.size,
      size,
    );
    final Rect dstRect = Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );
    canvas.drawImageRect(
      image,
      srcRect,
      dstRect,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_TvSeekPreviewPainter oldDelegate) =>
      !identical(oldDelegate.image, image) || oldDelegate.srcRect != srcRect;
}
