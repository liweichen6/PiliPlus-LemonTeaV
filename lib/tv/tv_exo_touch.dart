// Upstream's touch panels under ExoPlayer (docs/tv/PLAN.md, M20.6; `S22`
// in TV_PHONE_REVIEW.md). A phone or tablet has no HUD, so its 选择画质,
// 选择解码格式 and 播放信息 are upstream's. Under ExoPlayer these open in their
// place, in upstream's sheet and dialog: a greyed row says why it can't play
// (`M17.10`) and takes a tap for the reason or 仍要尝试, and 播放信息 shows
// what Media3 reports instead of mpv's properties. 更多设置 also has the TV's
// 音量均衡 (M20.14). The picks and the words are the TV's (`TvExoPicks`,
// `TvExoHudText`). Each hook in `header_control.dart` is one line that returns
// `false`, or no row, on mpv.
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/widgets/header_control.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_hud_text.dart';
import 'package:PiliPlus/tv/tv_exo_picks.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_qualities.dart';
import 'package:PiliPlus/tv/tv_exo_recovery.dart';
import 'package:PiliPlus/tv/tv_exo_settings.dart';
import 'package:PiliPlus/tv/tv_exo_support.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
// Upstream's Material, whose theme the app sets.
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' show Player;

/// Upstream's bottom sheet (`HeaderMixin.showBottomSheet`).
typedef TvExoSheet = Future<void>? Function(StatefulWidgetBuilder builder);

abstract final class TvExoTouch {
  // Upstream's sizes in these panels (`HeaderControl`).
  static const TextStyle _titleStyle = TextStyle(fontSize: 14);
  static const TextStyle _subtitleStyle = TextStyle(fontSize: 12);
  static const EdgeInsets _rowPadding = EdgeInsets.symmetric(horizontal: 20);

  /// 选择画质's ⓘ: upstream's reason, and the decoder's.
  static const String qualityHint =
      '${TvExoPicks.memberHint}；本机解码器无法播放的画质，点按查看原因';

  static TvExoPlayer? _exo(Player? player) => switch (player) {
    final TvExoPlayer p => p,
    _ => null,
  };

  /// The live room's 画质 button label (`M20.14`, pick 2): under ExoPlayer
  /// it appends the decoded size and frame rate once the first frame is out
  /// (`TvExoHudText.qualityLabel`) and updates live as [TvExoPlayer.facts]
  /// changes. Under mpv or with no player, returns plain [Text].
  static Widget liveQualityLabel(
    PlPlayerController pl,
    String name,
    TextStyle style,
  ) {
    final TvExoPlayer? exo = _exo(pl.videoPlayerController);
    if (exo == null) return Text(name, style: style);
    return ListenableBuilder(
      listenable: exo.facts,
      builder: (_, _) => Text(
        TvExoHudText.qualityLabel(name, exo.facts),
        style: style,
      ),
    );
  }

  /// The fullscreen bar's 画质 button under ExoPlayer (`M20.8`): upstream's
  /// label, opening the header's 选择画质, which is [videoQa]'s sheet, with
  /// the reasons and 仍要尝试. Upstream's own button is a popup with neither,
  /// and a pick there saves 默认画质 too. `null` on mpv.
  static Widget? qualityButton(
    VideoDetailController ctr,
    VideoQuality current,
  ) {
    if (_exo(ctr.plPlayerController.videoPlayerController) == null) {
      return null;
    }
    return Tooltip(
      message: '画质',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openVideoQa(ctr),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            current.shortDesc,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      ),
    );
  }

  static final Expando<WeakReference<HeaderControlState>> _headers =
      Expando<WeakReference<HeaderControlState>>('tvExoHeader');

  /// Called by `HeaderControlState.initState` (M25.2: upstream removed
  /// `VideoDetailController.headerCtrKey`).
  static void registerHeader(
    VideoDetailController ctr,
    HeaderControlState state,
  ) => _headers[ctr] = WeakReference(state);

  /// The mounted [HeaderControlState] for [ctr], if any.
  static HeaderControlState? headerOf(VideoDetailController ctr) {
    final HeaderControlState? state = _headers[ctr]?.target;
    return state != null && state.mounted ? state : null;
  }

  /// The header's 选择画质, if the header is up.
  static void openVideoQa(VideoDetailController ctr) {
    headerOf(ctr)?.showSetVideoQa();
  }

  /// 选择画质 under ExoPlayer, in upstream's [sheet]: upstream's rows, a
  /// greyed row with why it can't play, and a tap on it for the reason or
  /// 仍要尝试. `false` on mpv, where upstream's own sheet opens.
  static bool videoQa(VideoDetailController ctr, TvExoSheet sheet) {
    if (_exo(ctr.plPlayerController.videoPlayerController) == null) {
      return false;
    }
    final PlayUrlModel? data = TvExoRecovery.playUrlOf(ctr);
    final List<FormatItem>? formats = data?.supportFormats;
    final List<VideoItem>? videos = data?.dash?.video;
    final VideoQuality? current = ctr.currentVideoQa.value;
    if (data == null || formats == null || videos == null) {
      SmartDialog.showToast('当前视频不支持选择画质');
      return true;
    }
    if (current == null) return true;
    final Set<int> available = videos.availableVideoQualities;
    final TvExoQualityReport? report = TvExoQualities.reportOf(data);
    sheet((context, setState) {
      final ColorScheme colors = ColorScheme.of(context);
      return _panel(
        context,
        title: '选择画质',
        onTitleTap: () => SmartDialog.showToast(qualityHint),
        rows: [
          for (final FormatItem f in formats)
            if (f.quality case final int q)
              _qualityRow(
                context,
                ctr,
                f,
                q,
                colors: colors,
                current: current.code == q,
                available: available.contains(q),
                report: report,
              ),
        ],
      );
    });
    return true;
  }

  static Widget _qualityRow(
    BuildContext context,
    VideoDetailController ctr,
    FormatItem f,
    int q, {
    required ColorScheme colors,
    required bool current,
    required bool available,
    required TvExoQualityReport? report,
  }) {
    final List<TvExoStreamReport> refused =
        report?.refusedOf(q, ctr.preferCodecs) ?? const [];
    // As on the TV: a 仍要尝试 puts a refused stream back for its one try,
    // and the row stays greyed.
    final bool playable = available && !(report?.refused(q) ?? false);
    final String? detail = refused.isEmpty
        ? null
        : refused.map((s) => s.refusal!.detail).join('\n');
    return _row(
      colors,
      title: f.newDesc ?? VideoQuality.fromCode(q).desc,
      detail: detail,
      dimmed: !playable,
      trailing: current ? null : f.format,
      current: current,
      onTap: () {
        if (current) return;
        if (playable) {
          Navigator.of(context).pop();
          TvExoPicks.videoQuality(ctr, q);
          return;
        }
        if (refused.isEmpty) {
          SmartDialog.showToast(TvExoPicks.memberHint);
          return;
        }
        _explainOrTry(context, ctr, TvExoPicks.toTry(refused));
      },
    );
  }

  /// 选择解码格式 under ExoPlayer, in upstream's [sheet]: every codec the
  /// server offers for the playing quality, a greyed one with why, and the
  /// decoder each plays on. `false` on mpv.
  static bool decodeFormats(VideoDetailController ctr, TvExoSheet sheet) {
    final TvExoPlayer? exo = _exo(ctr.plPlayerController.videoPlayerController);
    if (exo == null) return false;
    final VideoItem? first = TvExoRecovery.firstVideoOf(ctr);
    final PlayUrlModel? data = TvExoRecovery.playUrlOf(ctr);
    if (first == null || data == null) {
      SmartDialog.showToast('视频加载中');
      return true;
    }
    final int quality = first.quality.code;
    final List<TvExoStreamReport> streams =
        TvExoQualities.reportOf(data)?.of(quality) ?? const [];
    final List<({VideoItem video, TvExoStreamReport? report})> rows =
        streams.isNotEmpty
        ? [for (final s in streams) (video: s.video, report: s)]
        : [
            for (final v in data.dash?.video ?? const <VideoItem>[])
              if (v.id == quality) (video: v, report: null),
          ];
    if (rows.isEmpty) {
      SmartDialog.showToast('当前视频不支持选择解码格式');
      return true;
    }
    final String? playing = first.codecs;
    sheet((context, setState) {
      final ColorScheme colors = ColorScheme.of(context);
      return _panel(
        context,
        title: '选择解码格式',
        rows: [
          for (final row in rows)
            _row(
              colors,
              title: TvExoCodec.describe(row.video.codecs),
              detail: TvExoPicks.decodeSubtitle(row.report),
              dimmed: row.report?.playable == false,
              current: row.video.codecs == playing,
              onTap: () {
                final TvExoStreamReport? r = row.report;
                if (r != null && !r.playable) {
                  _explainOrTry(context, ctr, r);
                  return;
                }
                if (row.video.codecs == playing) return;
                Navigator.of(context).pop();
                TvExoPicks.decodeFormat(ctr, row.video.codecs);
              },
            ),
        ],
      );
    });
    return true;
  }

  /// 更多设置's 音量均衡 under ExoPlayer on a phone or tablet (`M20.14`): the
  /// TV HUD's entry, for the playing video, a downloaded one too. Its list
  /// opens in upstream's [sheet], as 选择画质's does. `null` on mpv, which
  /// reads the setting once for each player, and on the TV, whose HUD has it.
  static Widget? normalizationRow(
    VideoDetailController ctr,
    TvExoSheet sheet,
  ) {
    final TvExoPlayer? exo = _exo(ctr.plPlayerController.videoPlayerController);
    if (exo == null || !TvExoChoice.offered) return null;
    return ListTile(
      dense: true,
      leading: const Icon(Icons.equalizer_rounded, size: 20),
      title: const Text('音量均衡', style: _titleStyle),
      subtitle: Text(
        '当前：${TvExoHudText.normalizationEntry(exo.facts)}',
        style: _subtitleStyle,
      ),
      onTap: () {
        if (exo.facts.audioPassthrough) {
          SmartDialog.showToast(TvExoHudText.passthroughNote(exo.facts));
          return;
        }
        Get.back();
        _normalization(exo, sheet);
      },
    );
  }

  /// 音量均衡's list: a pick closes it and is heard at once. 自定义's text box
  /// opens over it, and 取消 there leaves it open.
  static void _normalization(TvExoPlayer exo, TvExoSheet sheet) {
    final String stored = Pref.audioNormalization;
    sheet((context, setState) {
      final ColorScheme colors = ColorScheme.of(context);
      return _panel(
        context,
        title: '音量均衡',
        rows: [
          for (final row in TvExoSettings.normalizationRows(stored))
            _row(
              colors,
              title: row.title,
              detail: row.help,
              dimmed: false,
              current: row.current,
              onTap: () async {
                String value = row.value;
                if (value == TvExoSettings.customRow) {
                  final String? typed = await TvExoSettings.customDialog(
                    context,
                    TvExoSettings.customStart(stored),
                  );
                  if (typed == null || typed.isEmpty) return;
                  value = typed;
                }
                if (context.mounted) Navigator.of(context).pop();
                await TvExoPicks.normalization(exo, value);
              },
            ),
        ],
      );
    });
  }

  /// A tap on a row that can't play: the reason, or with 仍要尝试 on, a
  /// question over the sheet. 取消 leaves the sheet open; 仍要尝试一次 closes
  /// both and tries once.
  static void _explainOrTry(
    BuildContext sheetContext,
    VideoDetailController ctr,
    TvExoStreamReport stream,
  ) {
    if (!TvExoPicks.canTry(stream)) return;
    final TvExoRefusal refusal = stream.refusal!;
    showDialog<void>(
      context: sheetContext,
      builder: (dialogContext) => AlertDialog(
        title: Text(TvExoPicks.tryAnywayTitle(refusal)),
        content: Text(TvExoPicks.tryAnywayDetail(refusal)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              if (sheetContext.mounted) Navigator.of(sheetContext).pop();
              TvExoPicks.tryAnyway(ctr, stream.video);
            },
            child: const Text('仍要尝试一次'),
          ),
        ],
      ),
    );
  }

  /// 播放信息 under ExoPlayer: what Media3 reports, the rows the TV shows
  /// (`TvExoHudText.infoRows`), each copied on a tap as upstream's are.
  /// `false` on mpv, where upstream's dialog opens.
  static bool playerInfo(BuildContext context, Player player) {
    final TvExoPlayer? exo = _exo(player);
    if (exo == null) return false;
    final List<(String, String)> rows = infoRows(exo);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('播放信息 · ExoPlayer'),
        contentPadding: const EdgeInsets.only(top: 16),
        content: Material(
          type: MaterialType.transparency,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (String name, String value) in rows)
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                    title: Text(name),
                    subtitle: Text(value),
                    onTap: () => Utils.copyText('$name\n$value'),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              '确定',
              style: TextStyle(color: ColorScheme.of(context).outline),
            ),
          ),
        ],
      ),
    );
    return true;
  }

  /// 播放信息's rows for [exo], as the TV's HUD builds them.
  static List<(String, String)> infoRows(TvExoPlayer exo) =>
      TvExoHudText.infoRows(
        exo.facts,
        origin: TvExoRecovery.page().originHost(),
      );

  // ---- Upstream's look ----

  static Widget _panel(
    BuildContext context, {
    required String title,
    required List<Widget> rows,
    VoidCallback? onTitleTap,
  }) {
    final ColorScheme colors = ColorScheme.of(context);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Material(
        clipBehavior: Clip.hardEdge,
        color: colors.surface,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: 45,
                child: GestureDetector(
                  onTap: onTitleTap,
                  child: Row(
                    spacing: 8,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(title, style: _titleStyle),
                      if (onTitleTap != null)
                        Icon(Icons.info_outline, size: 16, color: colors.outline),
                    ],
                  ),
                ),
              ),
            ),
            SliverList.list(children: rows),
          ],
        ),
      ),
    );
  }

  /// A row as upstream draws it, greyed without being disabled, so a tap
  /// can say why.
  static Widget _row(
    ColorScheme colors, {
    required String title,
    required bool dimmed,
    required bool current,
    required VoidCallback onTap,
    String? detail,
    String? trailing,
  }) {
    final Color? grey = dimmed ? colors.outline : null;
    return ListTile(
      dense: true,
      onTap: onTap,
      contentPadding: _rowPadding,
      title: Text(title, style: _titleStyle.copyWith(color: grey)),
      subtitle: detail == null
          ? null
          : Text(detail, style: _subtitleStyle.copyWith(color: grey)),
      trailing: current
          ? Icon(Icons.done, color: colors.primary)
          : trailing == null
          ? null
          : Text(trailing, style: _subtitleStyle.copyWith(color: grey)),
    );
  }
}
