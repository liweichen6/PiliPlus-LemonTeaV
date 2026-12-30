// The dialog of 动态截图 in MP4 (docs/tv/PLAN.md, M20.16), on a phone or
// tablet. MP4 opens first. WebP uses upstream's own settings.
import 'dart:async';
import 'dart:io';

import 'package:PiliPlus/common/constants.dart';
import 'package:PiliPlus/common/widgets/pair.dart';
import 'package:PiliPlus/models/common/sponsor_block/action_type.dart';
import 'package:PiliPlus/models/common/sponsor_block/post_segment_model.dart';
import 'package:PiliPlus/models/common/sponsor_block/segment_type.dart';
import 'package:PiliPlus/models/common/video/video_type.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/post_panel/popup_menu_text.dart';
import 'package:PiliPlus/pages/video/post_panel/view.dart';
import 'package:PiliPlus/tv/tv_clip.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saver_gallery/saver_gallery.dart';

/// 格式 at the top of 动态截图, in the look of upstream's rows below it and as
/// low as they are: in fullscreen their dialog has little room to spare.
/// [kind] says which format is active, and [onSelect] handles switching.
class TvClipFormat extends StatelessWidget {
  const TvClipFormat({
    super.key,
    this.kind = TvClipKind.webp,
    required this.onSelect,
  });

  final TvClipKind kind;
  final ValueChanged<TvClipKind> onSelect;

  @override
  Widget build(BuildContext context) => PopupMenuText<TvClipKind>(
    title: '格式',
    value: () => kind,
    onSelected: (next) {
      onSelect(next);
      return true;
    },
    itemBuilder: (_) => [
      for (final item in TvClipKind.values)
        PopupMenuItem(value: item, child: Text(item.label)),
    ],
    getSelectTitle: (item) => item.label,
  );
}

/// What the dialog and the work after it need of the page and its player.
class TvClipSource {
  const TvClipSource({
    required this.data,
    required this.cid,
    required this.positionMs,
    required this.durationMs,
    required this.play,
    required this.qualities,
    this.watched,
    this.ripper = true,
  });

  /// As the page plays now. Episodes go through the thread ripper by the
  /// page's own rule (剧集加速).
  factory TvClipSource.of(VideoDetailController page) {
    final player = page.plPlayerController;
    final data = page.data;
    return TvClipSource(
      data: data,
      cid: player.cid,
      positionMs: player.positionInMilliseconds,
      durationMs: player.durationInMilliseconds,
      play: player.play,
      qualities: () => TvClip.qualities(data, page.currentDecodeFormats),
      watched: page.currentVideoQa.value?.code,
      ripper:
          page.videoType != VideoType.pgc ||
          Pref.threadRipperEpisodeEnabled && !data.isPreview,
    );
  }

  final PlayUrlModel data;
  final int? cid;
  final int positionMs;
  final int durationMs;
  final VoidCallback play;
  final Future<Map<int, TvClipQuality>> Function() qualities;
  final int? watched;
  final bool ripper;
}

typedef TvClipWebpDialog = Future<void> Function(bool? played, Set<int> ids);

abstract final class TvClipDialog {
  static Future<void> _openWebp(
    VideoDetailController page,
    bool? played,
    TvClipWebpDialog show,
  ) async {
    final ids = page.data.dash?.video?.availableVideoQualities;
    if (ids == null || ids.isEmpty) {
      // Only a switch from the clip dialog can have paused playback here.
      if (played == true) await page.plPlayerController.play();
      return;
    }
    return show(played, ids);
  }

  /// Each long press starts fresh. The first dialog alone pauses playback.
  static Future<void> start(
    BuildContext context,
    VideoDetailController page,
    TvClipWebpDialog webp,
  ) {
    if (!TvExoChoice.offered) return _openWebp(page, null, webp);
    final player = page.plPlayerController;
    final resume = player.playerStatus.isPlaying;
    if (resume) player.pause();
    return open(
      context,
      TvClipSource.of(page),
      resume: resume,
      webp: () => _openWebp(page, resume, webp),
    );
  }

  /// The hook in upstream's dialog: 格式, whose MP4 and 动态照片 open this one
  /// over the page's [context]; nothing where there's no MP4. [webp] is
  /// upstream's long press, told whether the video was playing.
  static List<Widget> row(
    BuildContext context,
    VideoDetailController page, {
    required bool resume,
    required TvClipWebpDialog webp,
    required VoidCallback onSwitch,
  }) => [
    if (TvExoChoice.offered)
      TvClipFormat(
        onSelect: (next) {
          if (next == TvClipKind.webp) return;
          onSwitch();
          Navigator.of(context).pop();
          open(
            context,
            TvClipSource.of(page),
            initial: next,
            resume: resume,
            webp: () => _openWebp(page, resume, webp),
          );
        },
      ),
  ];

  /// Asks for a clip, makes it and saves it. The player has paused already,
  /// and stays so meanwhile: that leaves the phone's decoders and the network
  /// to the clip. [resume]: it was playing, and plays on afterwards, however
  /// it ends. [webp] opens upstream's dialog instead.
  static Future<void> open(
    BuildContext context,
    TvClipSource source, {
    TvClipKind initial = TvClipKind.mp4,
    required bool resume,
    required VoidCallback webp,
  }) async {
    if (source.data.isDrm) {
      toast(
        initial == TvClipKind.mp4
            ? '这个视频有版权保护，不能存为 MP4'
            : '这个视频有版权保护，不能存为${initial.label}',
      );
      if (resume) source.play();
      return;
    }
    final navigator = Navigator.of(context, rootNavigator: true);
    final positionMs =
        await TvClip.shownMs(source.positionMs) ?? source.positionMs;
    if (!context.mounted) return;
    var toWebp = false;
    final ask = await showDialog<_Ask>(
      context: context,
      builder: (_) => _ClipDialog(
        source: source,
        initial: initial,
        positionMs: positionMs,
        webp: () => toWebp = true,
      ),
    );
    if (toWebp) return webp();
    if (ask != null) {
      final failed = await _make(navigator, source, ask);
      final away = await _front();
      toast(failed ?? (away ? '动态截图已完成，请在相册里查看' : '已保存'));
    }
    if (resume) source.play();
  }

  /// Makes the clip and saves it. Null once it's in the album, else why not.
  ///
  /// The progress has a route of its own, which only 取消, 返回 and the end
  /// close: upstream's loading box goes with any other word on the screen.
  static Future<String?> _make(
    NavigatorState navigator,
    TvClipSource source,
    _Ask ask,
  ) async {
    // From 0 to 1, and null while the file goes to the album.
    final progress = ValueNotifier<double?>(0);
    var made = false;
    final route = DialogRoute<void>(
      context: navigator.context,
      barrierDismissible: false,
      builder: (_) => _ProgressDialog(progress),
    );
    unawaited(
      navigator.push(route).then((_) {
        if (!made) TvClip.cancel();
      }),
    );
    try {
      final motion = ask.kind == TvClipKind.motion;
      final clip = await TvClip.make(
        quality: ask.quality,
        sound: TvClip.sound(source.data),
        startMs: ask.startMs,
        endMs: ask.endMs,
        ripper: source.ripper,
        motion: motion,
        progress: (value) => progress.value = value,
      );
      made = true;
      final file = clip.file;
      if (file == null) return TvClip.text(clip.why, clip.facts);
      progress.value = null;
      final base = '${source.cid}-${_s(ask.startMs)}_${_s(ask.endMs)}';
      // As upstream's `ImageUtils.saveFileImg`, which doesn't say how it went.
      final saved = await SaverGallery.saveFile(
        filePath: file,
        fileName: motion ? 'MVIMG_$base.jpg' : '$base.mp4',
        albumPath: 'Pictures/${Constants.appName}',
        skipIfExists: false,
      );
      File(file).delete().ignore();
      return saved.isSuccess ? null : '保存失败，${saved.errorMessage}';
    } finally {
      made = true;
      if (route.isActive) navigator.removeRoute(route);
    }
  }

  @visibleForTesting
  static void Function(String text) toast = SmartDialog.showToast;

  static String _s(int ms) => (ms / 1000).toStringAsFixed(3);

  /// How long `inactive` lasts at the most while the app is leaving: on
  /// `<phone-2>` it was about 0.7 s from Home to `hidden`.
  static const _leaving = Duration(seconds: 2);

  /// The work goes on while the app is away, but a word that nobody sees and
  /// a video that plays by itself wait until it's in front again. Whether it
  /// was away.
  ///
  /// `inactive` can be either: Home was pressed and the launcher is coming,
  /// or the app is in front without the focus, under the notification shade
  /// or a system dialog, in split screen or in 画中画, for as long as that
  /// takes. So once it has lasted for [_leaving], the app isn't leaving.
  static Future<bool> _front() async {
    final front = Completer<void>();
    var away = false;
    Timer? stays;
    void done() {
      if (!front.isCompleted) front.complete();
    }

    void look(AppLifecycleState? state) {
      stays?.cancel();
      switch (state) {
        case .inactive:
          stays = Timer(_leaving, done);
        case .hidden || .paused || .detached:
          away = true;
        case .resumed || null:
          done();
      }
    }

    final listener = AppLifecycleListener(onStateChange: look);
    look(WidgetsBinding.instance.lifecycleState);
    await front.future;
    stays?.cancel();
    listener.dispose();
    return away;
  }
}

typedef _Ask = ({
  TvClipKind kind,
  TvClipQuality quality,
  int startMs,
  int endMs,
});

/// The start and the end, which upstream's row sets by itself.
class _Segment extends Pair<double, double> {
  _Segment(double first, double second, this.changed)
    : super(first: first, second: second);

  final VoidCallback changed;

  void resetEnd(double value) => super.second = value;

  @override
  set first(double value) {
    super.first = value;
    changed();
  }

  @override
  set second(double value) {
    super.second = value;
    changed();
  }
}

class _ClipDialog extends StatefulWidget {
  const _ClipDialog({
    required this.source,
    required this.initial,
    required this.positionMs,
    required this.webp,
  });

  final TvClipSource source;
  final TvClipKind initial;
  final int positionMs;
  final VoidCallback webp;

  @override
  State<_ClipDialog> createState() => _ClipDialogState();
}

class _ClipDialogState extends State<_ClipDialog> {
  static const _lengths = [3, 5, 10];

  late TvClipKind _kind = widget.initial;
  int get _defaultSeconds => _kind == TvClipKind.motion ? 3 : 5;
  bool _edited = false;

  late final double _position = widget.positionMs / 1000;
  late final double _duration = widget.source.durationMs / 1000;
  late final _segment = _Segment(
    _position,
    _endAfter(_position, _defaultSeconds),
    () => setState(() => _edited = true),
  );
  late final _model = PostSegmentModel(
    segment: _segment,
    category: SegmentType.sponsor,
    actionType: ActionType.skip,
  );

  Map<int, TvClipQuality>? _all;
  TvClipQuality? _quality;
  String? _error;

  double _endAfter(double start, int seconds) =>
      (start + seconds).clamp(start, _duration < start ? start : _duration);

  @override
  void initState() {
    super.initState();
    _ask();
  }

  Future<void> _ask() async {
    try {
      final all = await widget.source.qualities();
      _all = all;
      _quality = TvClip.pick(all, widget.source.watched);
      if (_quality == null) {
        _error = TvClip.text(all.values.firstOrNull?.why);
      }
    } catch (_) {
      _error = TvClip.text(
        TvExoPlayer.mediaServiceHung.value ? 'hung' : 'failed',
      );
    }
    if (mounted) setState(() {});
  }

  String _name(int id) =>
      widget.source.data.supportFormats
          ?.where((f) => f.quality == id)
          .firstOrNull
          ?.newDesc ??
      _all?[id]?.stream.quality.desc ??
      '$id';

  /// Why it isn't the 画质 that's being watched.
  String? get _instead {
    final watched = _all?[widget.source.watched];
    final label = _kind == TvClipKind.mp4 ? ' MP4' : '动态照片';
    return watched?.why == null || _quality == null
        ? null
        : '${_name(watched!.id)}不能存为$label：${TvClip.brief(watched)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quality = _quality;
    final length = _segment.second - _segment.first;
    final small = theme.textTheme.bodySmall;
    final compact = MediaQuery.sizeOf(context).height < 500;
    return AlertDialog(
      title: const Text('动态截图'),
      insetPadding: compact
          ? const EdgeInsets.symmetric(horizontal: 24, vertical: 8)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      titlePadding: compact ? const EdgeInsets.fromLTRB(24, 14, 24, 6) : null,
      contentPadding: compact ? const EdgeInsets.fromLTRB(24, 6, 24, 6) : null,
      actionsPadding: compact ? const EdgeInsets.fromLTRB(24, 0, 24, 8) : null,
      scrollable: true,
      content: Column(
        spacing: compact ? 6 : 12,
        mainAxisSize: MainAxisSize.min,
        children: [
          TvClipFormat(
            kind: _kind,
            onSelect: (next) {
              if (next == TvClipKind.webp) {
                Navigator.of(context).pop();
                widget.webp();
                return;
              }
              if (next == _kind) return;
              setState(() {
                _kind = next;
                if (!_edited) {
                  _segment.resetEnd(_endAfter(_segment.first, _defaultSeconds));
                }
              });
            },
          ),
          PostPanel.segmentWidget(
            theme,
            item: _model,
            currentPos: () => _position,
            videoDuration: _duration,
          ),
          // 选择画质 beside them where there's room: on its side a phone shows
          // about five rows, and the line below says what the clip will be.
          Wrap(
            spacing: 8,
            runSpacing: 12,
            alignment: .center,
            crossAxisAlignment: .center,
            children: [
              for (final n in _lengths)
                ChoiceChip(
                  label: Text('$n 秒'),
                  selected: (length - n).abs() < 0.0005,
                  onSelected: (_) =>
                      _segment.second = _endAfter(_segment.first, n),
                ),
              if (quality != null)
                PopupMenuText<int>(
                  title: '选择画质',
                  value: () => _quality!.id,
                  onSelected: (id) {
                    setState(() => _quality = _all![id]);
                    return true;
                  },
                  itemBuilder: (_) => [
                    for (final f
                        in widget.source.data.supportFormats ?? const [])
                      _item(f.quality, f.newDesc ?? ''),
                  ],
                  getSelectTitle: _name,
                ),
            ],
          ),
          Text(switch ((_error, quality)) {
            (final String error, _) => error,
            (_, null) => '正在查询手机的编解码器…',
            _ when length <= 0 => '结束时间要在开始之后',
            (_, final q?) when !q.fits(length) =>
              '超过 MP4 文件的 4 GB 上限，请截短一些，或换低一档画质',
            (_, final q?) =>
              '${length.toStringAsFixed(1)} 秒 · ${q.describe(length)}',
          }, textAlign: TextAlign.center),
          if (_instead case final text?)
            Text(text, style: small, textAlign: TextAlign.center),
          Text(
            _kind == TvClipKind.motion
                ? '*封面取起始帧，嵌入 MP4；期间视频暂停，切到后台也会继续'
                : '*按所选画质重新编码；期间视频暂停，切到后台也会继续',
            style: small,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            '取消',
            style: TextStyle(color: theme.colorScheme.outline),
          ),
        ),
        TextButton(
          onPressed: quality == null || length <= 0 || !quality.fits(length)
              ? null
              : () => Navigator.of(context).pop((
                  kind: _kind,
                  quality: quality,
                  startMs: (_segment.first * 1000).round(),
                  endMs: (_segment.second * 1000).round(),
                )),
          child: const Text('确定'),
        ),
      ],
    );
  }

  PopupMenuItem<int> _item(int? id, String name) {
    final q = _all?[id];
    return PopupMenuItem(
      enabled: q != null && q.why == null,
      value: id,
      child: Text(q?.why == null ? name : '$name（${TvClip.brief(q!)}）'),
    );
  }
}

/// How far the clip is. 取消 and 返回 end it, but not a save: 返回 only closes
/// the box then.
class _ProgressDialog extends StatelessWidget {
  const _ProgressDialog(this.progress);

  final ValueNotifier<double?> progress;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: progress,
    builder: (context, value, _) => AlertDialog(
      title: const Text('动态截图'),
      content: Column(
        spacing: 12,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(switch (value) {
            null => '正在保存',
            0 => '正在读取视频',
            _ => '正在转码 ${(value * 100).floor()}%',
          }),
          LinearProgressIndicator(value: value == 0 ? null : value),
        ],
      ),
      actions: [
        TextButton(
          onPressed: value == null ? null : () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
      ],
    ),
  );
}
