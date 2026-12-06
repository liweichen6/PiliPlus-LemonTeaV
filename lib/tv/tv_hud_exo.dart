part of 'tv_player_hud.dart';

// The HUD on ExoPlayer (docs/tv/PLAN.md, M17.10): `resolveAction` asks the
// current player what it supports, so mpv's entries (超分辨率, 播放器音量
// above 100 %) hide on this path; 画面比例 offers only the fits a
// `SurfaceView` can show; and 画质, 解码格式, 音质 and 播放信息 open TV lists
// that say what actually plays and why a quality or codec can't. 音量均衡 is
// a new entry that applies at once. None of this runs on mpv.

/// The player's answer for the HUD.
extension _TvHudExo on _TvHudActionTable {
  TvExoPlayer? get _exo => switch (_pl.videoPlayerController) {
    final TvExoPlayer p => p,
    _ => null,
  };

  bool get _onExo => _exo != null;

  /// "原画 · 1080P60": the server's quality name, then the decoded size and
  /// frame rate once the first frame is out (M17.7, decided).
  String _qualityLabel(String name) =>
      TvExoHudText.qualityLabel(name, _exo?.facts);

  // ---- 画质 ----

  // Picks, 仍要尝试 and the rows' words are `TvExoPicks`', which the touch
  // sheets share (M20.6).

  /// 画质 on ExoPlayer: upstream's rows, a greyed row with why it can't play
  /// and a detail line, and a row where only some codecs play saying which.
  Future<void> _showExoQualityDialog(VideoDetailController ctr) async {
    final PlayUrlModel data = ctr.data;
    final List<FormatItem>? formats = data.supportFormats;
    final List<VideoItem>? videos = data.dash?.video;
    final VideoQuality? current = ctr.currentVideoQa.value;
    if (formats == null || videos == null || current == null) return;
    final Set<int> available = videos.availableVideoQualities;
    final TvExoQualityReport? report = TvExoQualities.reportOf(data);
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        title: '选择画质',
        items: [
          for (final FormatItem f in formats)
            if (f.quality case final int q)
              _exoQualityRow(
                dialogContext,
                ctr,
                f,
                q,
                current: current.code == q,
                available: available.contains(q),
                report: report,
              ),
        ],
      );
    });
  }

  _TvDialogOptionItem _exoQualityRow(
    BuildContext dialogContext,
    VideoDetailController ctr,
    FormatItem f,
    int q, {
    required bool current,
    required bool available,
    required TvExoQualityReport? report,
  }) {
    final List<TvExoStreamReport> refused =
        report?.refusedOf(q, ctr.preferCodecs) ?? const [];
    // A 仍要尝试 puts a refused stream back into the list for its one try;
    // the row stays greyed (M17.11 review).
    final bool playable = available && !(report?.refused(q) ?? false);
    // One detail line per codec that can't play.
    final String? detail = refused.isEmpty
        ? null
        : refused.map((s) => s.refusal!.detail).join('\n');
    return _TvDialogOptionItem(
      title: f.newDesc ?? VideoQuality.fromCode(q).desc,
      subtitle: detail,
      selected: current,
      dimmed: !playable,
      onSelect: () {
        if (current) {
          Navigator.of(dialogContext).pop();
          return;
        }
        if (playable) {
          Navigator.of(dialogContext).pop();
          TvExoPicks.videoQuality(ctr, q);
          return;
        }
        if (refused.isEmpty) {
          SmartDialog.showToast(TvExoPicks.memberHint);
          return;
        }
        _explainOrTry(dialogContext, ctr, TvExoPicks.toTry(refused));
      },
    );
  }

  /// Select on a row that can't play: the reason, or with 仍要尝试 on, a
  /// confirmation and one try (M17.10, item 5).
  void _explainOrTry(
    BuildContext dialogContext,
    VideoDetailController ctr,
    TvExoStreamReport stream,
  ) {
    if (!TvExoPicks.canTry(stream)) return;
    Navigator.of(dialogContext).pop();
    _confirmTryAnyway(ctr, stream);
  }

  Future<void> _confirmTryAnyway(
    VideoDetailController ctr,
    TvExoStreamReport stream,
  ) async {
    final TvExoRefusal refusal = stream.refusal!;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        title: TvExoPicks.tryAnywayTitle(refusal),
        items: [
          _TvDialogOptionItem(
            title: '取消',
            selected: false,
            icon: Icons.close_rounded,
            onSelect: () => Navigator.of(dialogContext).pop(),
          ),
          _TvDialogOptionItem(
            title: '仍要尝试一次',
            subtitle: TvExoPicks.tryAnywayDetail(refusal),
            selected: false,
            icon: Icons.warning_amber_rounded,
            onSelect: () {
              Navigator.of(dialogContext).pop();
              TvExoPicks.tryAnyway(ctr, stream.video);
            },
          ),
        ],
      );
    });
  }

  // ---- 解码格式 ----

  /// Upstream's `firstVideo`, or `null` while the page's first play link
  /// is still being read (it's `late`, M17.11 review).
  static VideoItem? _firstVideoOf(VideoDetailController ctr) {
    try {
      return ctr.firstVideo;
    } catch (_) {
      return null;
    }
  }

  /// The codec being decoded, or the one asked for before the first frame;
  /// `null` before either is known.
  String? _decodingName(VideoDetailController ctr) {
    final String? codecs =
        _exo?.facts.videoCodecs ?? _firstVideoOf(ctr)?.codecs;
    return codecs == null ? null : TvExoCodec.name(codecs);
  }

  /// 解码格式 on ExoPlayer: every codec the server offers for the current
  /// quality, a greyed one with why, and the decoder each plays on.
  Future<void> _showExoDecodeDialog(VideoDetailController ctr) async {
    final VideoItem? first = _firstVideoOf(ctr);
    if (first == null) {
      SmartDialog.showToast('视频加载中');
      return;
    }
    final int quality = first.quality.code;
    final TvExoQualityReport? report = TvExoQualities.reportOf(ctr.data);
    final List<TvExoStreamReport> streams = report?.of(quality) ?? const [];
    final List<({VideoItem video, TvExoStreamReport? report})> rows =
        streams.isNotEmpty
        ? [for (final s in streams) (video: s.video, report: s)]
        : [
            for (final v in ctr.data.dash?.video ?? const <VideoItem>[])
              if (v.id == quality) (video: v, report: null),
          ];
    if (rows.isEmpty) {
      SmartDialog.showToast('当前视频不支持选择解码格式');
      return;
    }
    final String? playing = first.codecs;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        title: '选择解码格式',
        items: [
          for (final row in rows)
            _TvDialogOptionItem(
              title: TvExoCodec.describe(row.video.codecs),
              subtitle: TvExoPicks.decodeSubtitle(row.report),
              selected: row.video.codecs == playing,
              dimmed: row.report?.playable == false,
              onSelect: () {
                final TvExoStreamReport? r = row.report;
                if (r != null && !r.playable) {
                  _explainOrTry(dialogContext, ctr, r);
                  return;
                }
                Navigator.of(dialogContext).pop();
                if (row.video.codecs == playing) return;
                TvExoPicks.decodeFormat(ctr, row.video.codecs);
              },
            ),
        ],
      );
    });
  }

  // ---- 音质 ----

  /// 音质 on ExoPlayer: each row says what happens to it — passed through
  /// to the TV's output undecoded (so not balanced), or decoded here and
  /// balanced — from the bridge's `audioSupport`.
  Future<void> _showExoAudioDialog(VideoDetailController ctr) async {
    final List<AudioItem>? audio = ctr.data.dash?.audio;
    final AudioQuality? current = ctr.currentAudioQa;
    if (audio == null || audio.isEmpty || current == null) return;
    final List<String?> support = await TvExoPlayer.audioSupport([
      for (final a in audio) a.codecs,
    ]);
    if (!mounted) return;
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        title: '选择音质',
        items: [
          for (final (int i, AudioItem a) in audio.indexed)
            _TvDialogOptionItem(
              title: a.quality,
              subtitle:
                  '${a.codecs ?? ''} · ${TvExoHudText.audioPlays(a.codecs, support[i])}',
              selected: current.code == a.id,
              dimmed: support[i] == 'no',
              onSelect: () async {
                if (support[i] == 'no') {
                  SmartDialog.showToast('此音轨无法在当前音频输出上播放');
                  return;
                }
                Navigator.of(dialogContext).pop();
                if (current.code == a.id) return;
                final newQa = AudioQuality.fromCode(a.id);
                ctr
                  ..plPlayerController.cacheAudioQa = newQa.code
                  ..currentAudioQa = newQa
                  ..updatePlayer();
                SmartDialog.showToast('音质已变为：${newQa.desc}');
                if (!_pl.tempPlayerConf) {
                  await GStorage.setting.put(
                    await ConnectivityUtils.isWiFi
                        ? SettingBoxKey.defaultAudioQa
                        : SettingBoxKey.defaultAudioQaCellular,
                    a.id,
                  );
                }
              },
            ),
        ],
      );
    });
  }

  // ---- 音量均衡 ----

  /// 音量均衡 (the user, 2026-11-16): the TV's options, applied at once
  /// through the bridge's `setNormalization`; greyed on a passthrough track.
  TvHudAction? _audioNormalizationAction() {
    final TvExoPlayer? exo = _exo;
    if (exo == null || !_isVideo || _pl.isPipMode) return null;
    final String title = TvExoSettings.normalizationTitle(
      Pref.audioNormalization,
    );
    if (exo.facts.audioPassthrough) {
      return _single(
        TvHudActionId.audioNormalization,
        icon: Icons.equalizer_rounded,
        label: '音量均衡: 直通不调整',
        dimmed: true,
        onPressed: () => SmartDialog.showToast(
          '当前音轨（${exo.facts.audioCodecs ?? exo.facts.audioMime}）'
          '直通到电视的音频输出，不做音量均衡',
        ),
      );
    }
    return _single(
      TvHudActionId.audioNormalization,
      icon: Icons.equalizer_rounded,
      label: '音量均衡: $title',
      active: Pref.audioNormalization != TvExoSettings.off,
      onPressed: () => _showNormalizationDialog(exo),
    );
  }

  Future<void> _showNormalizationDialog(TvExoPlayer exo) async {
    final String stored = Pref.audioNormalization;
    final String selected = TvExoSettings.isCustom(stored)
        ? TvExoSettings.customRow
        : stored;
    final String? picked = await _showTvDialog<String>((dialogContext) {
      return _TvOptionListDialog(
        title: '音量均衡',
        items: [
          for (final (String value, String title)
              in TvExoSettings.normalizationOptions)
            _TvDialogOptionItem(
              title:
                  value == TvExoSettings.customRow &&
                      TvExoSettings.isCustom(stored)
                  ? '$title：$stored'
                  : title,
              subtitle: TvExoSettings.normalizationHelp(value),
              selected: value == selected,
              onSelect: () => Navigator.of(dialogContext).pop(value),
            ),
        ],
      );
    });
    if (picked == null || !mounted) return;
    var next = picked;
    if (picked == TvExoSettings.customRow) {
      // 自定义's text box opens after the list has closed, as the HUD's
      // other dialogs do, so focus comes back to the player after it
      // (`M19.7`, `N16`).
      final String? typed = await _showTvDialog<String>(
        (_) => TvExoSettings.customFilterDialog(
          TvExoSettings.isCustom(stored) ? stored : TvExoNormalization.standard,
        ),
      );
      if (typed == null || typed.isEmpty || !mounted) return;
      next = typed;
    }
    await GStorage.setting.put(SettingBoxKey.audioNormalization, next);
    final TvExoNormalization? now = await exo.applyNormalization();
    final String? why = now == null
        ? null
        : TvExoNormalization.whyOff(
            next,
            now,
            measured: exo.measuredLoudness,
            live: exo.isLive,
          );
    SmartDialog.showToast(
      '音量均衡：${TvExoSettings.normalizationTitle(next)}'
      '${why == null ? '' : '（$why）'}',
    );
  }

  // ---- 播放信息 ----

  /// 播放信息 on ExoPlayer: what Media3 reports, as Chrome's media panel
  /// shows it.
  Future<void> _showExoPlayerInfo(TvExoPlayer exo) async {
    final List<(String, String)> rows = TvExoHudText.infoRows(
      exo.facts,
      normalization: exo.facts.audioPassthrough
          ? '直通，不调整'
          : TvExoSettings.normalizationTitle(Pref.audioNormalization),
      origin: _originHost,
    );
    await _showTvDialog((dialogContext) {
      return _TvOptionListDialog(
        title: '播放信息 · ExoPlayer',
        items: [
          for (final (String name, String value) in rows)
            _TvDialogOptionItem(
              title: name,
              subtitle: value,
              selected: false,
              icon: Icons.info_outline_rounded,
              onSelect: () {},
            ),
        ],
      );
    });
  }

  /// The CDN host of the video being played, as the play-URL API gave it.
  String? get _originHost {
    if (!_isVideo) return null;
    try {
      final String? url = _videoDetailCtr?.firstVideo.baseUrl;
      return url == null ? null : Uri.tryParse(url)?.host;
    } catch (_) {
      return null; // `firstVideo` isn't set yet.
    }
  }

  // A fresh play link, its deadline and 降低画质 on the failure screen are
  // `TvExoRecovery`'s, which phones use too (M20.4, `S21`).
}
