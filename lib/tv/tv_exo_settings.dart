// The settings' descriptions where ExoPlayer plays videos and live rooms:
// always on the TV (docs/tv/PLAN.md, M17.9; M17.6, decisions 10 and 13), and
// on an Android phone or tablet while 播放器内核 says ExoPlayer (M20.4).
// Upstream's describe mpv's options, which don't apply there. Each getter is
// `null` (or empty) under mpv, so upstream's text stands.
import 'dart:math' as math;

import 'package:PiliPlus/models/common/audio_normalization.dart';
import 'package:PiliPlus/pages/setting/models/model.dart';
import 'package:PiliPlus/pages/setting/widgets/select_dialog.dart';
import 'package:PiliPlus/tv/tv_exo_capabilities.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

abstract final class TvExoSettings {
  /// The app's Java heap limit in bytes (`Runtime.maxMemory()`), read once
  /// from the bridge at start-up; `null` until then or if it can't be. The
  /// manifest's `largeHeap` makes it bigger than [normalHeap] (`M20.18`).
  static int? heapLimit;

  /// The Java heap this device gives an app that doesn't ask for more
  /// (`ActivityManager.getMemoryClass`), in bytes, read like [heapLimit].
  /// 192 MB on `<physical-tv>`. The buffer's defaults follow it, so the
  /// bigger heap doesn't make them grow.
  static int? normalHeap;

  /// Who made this device's SoC (`Build.SOC_MANUFACTURER`), read once from
  /// the bridge at start-up, for [widenNonWide]'s default; `null` until then.
  @visibleForTesting
  static String? socMaker;

  /// Reads [heapLimit], [normalHeap] and [socMaker] from the bridge. Called once at
  /// start-up on the TV and on an Android phone or tablet.
  static Future<void> load() async {
    for (final (method, set) in <(String, void Function(Object?))>[
      ('heapLimit', (v) => heapLimit = v as int?),
      ('normalHeap', (v) => normalHeap = v as int?),
      ('socMaker', (v) => socMaker = v as String?),
    ]) {
      try {
        set(await TvExoPlayer.channel.invokeMethod<Object?>(method));
      } on PlatformException catch (e) {
        debugPrint('[TvExoSettings] $method failed: ${e.message}');
      } on MissingPluginException {
        // No bridge (tests).
        return;
      }
    }
  }

  /// What a large buffer costs, under each of its settings. The heap isn't
  /// all the buffer's: over 3/4 of it in use, Android closes a page that was
  /// left (`M20.18`), and [heapUsedMb] of that is the app's own. Only words:
  /// the user sets what they like.
  @visibleForTesting
  static String heapNote(int? heapLimit) {
    if (heapLimit == null) return 'ExoPlayer 的缓冲占用 Java 堆，设得过大会内存不足';
    final mb = heapLimit ~/ 0x100000;
    final room = math.max(16, (mb * 3 ~/ 4 - heapUsedMb) ~/ 10 * 10);
    return 'ExoPlayer 的缓冲占用 Java 堆，本机共 $mb MB。缓冲超过约 $room MB 时，'
        '离开应用后系统可能关闭视频页，再大会内存不足';
  }

  /// What the app had in use at 4K beside a full buffer of 100 MB, garbage
  /// included: up to 57 MB on `<physical-tv>` and 81 on `<phone-2>`
  /// (`M20.18`'s logs).
  @visibleForTesting
  static const int heapUsedMb = 80;

  static String _mb(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  // ---- The buffer's default from the heap (M21.7) ----

  /// The Java heap a default leaves for everything but ExoPlayer's buffer.
  /// About 20 MB was in use besides the buffer on `<physical-tv>`, whose
  /// 192 MB ran out at about 170 MB (M17.5a), so 64 MB keeps a wide margin.
  @visibleForTesting
  static const int heapReserveMb = 64;

  /// The smallest default, as `M17.7`'s floor.
  @visibleForTesting
  static const double minBufferMb = 16;

  /// A size cap's default for this device: [cap] MB (100 for 缓冲大小, 64
  /// for 直播缓冲大小), or the heap less [heapReserveMb] where that's less,
  /// and at least [minBufferMb]. [heap] is [normalHeap]; [cap] while it isn't
  /// known. Every
  /// heap of 164 MB or more keeps the caps: `<physical-tv>`'s 192 MB and
  /// `<phone-2>`'s 256 MB. Only a default: what the user sets is never
  /// clamped (`M17.6`, decision 10).
  @visibleForTesting
  static double bufferDefault(double cap, int? heap) {
    if (heap == null || heap <= 0) return cap;
    final room = heap ~/ 0x100000 - heapReserveMb;
    return room.toDouble().clamp(minBufferMb, cap).toDouble();
  }

  /// [value], the default for [key], sized by [normalHeap] for 缓冲大小 and
  /// 直播缓冲大小; any other key's as it is. The TV's seed (C1) and a
  /// phone's ExoPlayer keys both read it.
  static Object sizedDefault(String key, Object value) =>
      value is double &&
          (key == SettingBoxKey.bufferSize ||
              key == SettingBoxKey.liveBufferSize)
      ? bufferDefault(value, normalHeap)
      : value;

  // ---- ExoPlayer's buffer (M17.6, decision 10; M20.3, decision 4) ----
  //
  // On the TV, ExoPlayer reads upstream's four keys, which the TV's defaults
  // seed (C1) and mpv never reads there. On a phone it has keys of its own,
  // with the TV's values as their defaults, so going back to mpv keeps
  // upstream's 4 MB. On both, the size caps' defaults follow the heap
  // ([sizedDefault], M21.7).

  static final Map<String, (String, double)> _phoneBuffer = {
    SettingBoxKey.bufferSize: (
      'tvExoBufferSize',
      TvPlatform.defaultTvSettings[SettingBoxKey.bufferSize] as double,
    ),
    SettingBoxKey.bufferSec: (
      'tvExoBufferSec',
      TvPlatform.defaultTvSettings[SettingBoxKey.bufferSec] as double,
    ),
    SettingBoxKey.liveBufferSize: (
      'tvExoLiveBufferSize',
      TvPlatform.defaultTvSettings[SettingBoxKey.liveBufferSize] as double,
    ),
    SettingBoxKey.liveBufferSec: ('tvExoLiveBufferSec', 0.0),
  };

  /// The hook in upstream's decimal dialog: the key it writes for [key] and
  /// the value it shows when that's unset. ExoPlayer's own on a phone while
  /// 播放器内核 says ExoPlayer; [key] and [defVal] otherwise.
  static (String, double) decimalKey(String key, double defVal) {
    if (!TvExoChoice.offered || !TvExoChoice.setting) return (key, defVal);
    return _phoneKey(key) ?? (key, defVal);
  }

  /// A phone's ExoPlayer key for [key], with its default for this device.
  static (String, double)? _phoneKey(String key) {
    final (String, double)? entry = _phoneBuffer[key];
    if (entry == null) return null;
    final (phoneKey, defVal) = entry;
    return (phoneKey, sizedDefault(key, defVal) as double);
  }

  static double _buffer(String key, double Function() upstream) {
    if (!TvExoChoice.offered) return upstream();
    final (phoneKey, defVal) = _phoneKey(key)!;
    try {
      return (GStorage.setting.get(phoneKey, defaultValue: defVal) as num)
          .toDouble();
    } catch (_) {
      // GStorage.setting may not be initialized in isolated widget tests.
      return defVal;
    }
  }

  /// What ExoPlayer reads for 缓冲大小 (MB), 缓冲时长 (s), 直播缓冲大小 and
  /// 直播缓冲时长.
  static double get exoBufferSize =>
      _buffer(SettingBoxKey.bufferSize, () => Pref.bufferSize);
  static double get exoBufferSec =>
      _buffer(SettingBoxKey.bufferSec, () => Pref.bufferSec);
  static double get exoLiveBufferSize =>
      _buffer(SettingBoxKey.liveBufferSize, () => Pref.liveBufferSize);
  static double get exoLiveBufferSec =>
      _buffer(SettingBoxKey.liveBufferSec, () => Pref.liveBufferSec);

  /// 缓冲大小 under ExoPlayer.
  static String? get bufferSize => TvExoChoice.setting
      ? '当前：${_mb(exoBufferSize)}MB。点播视频的前向缓冲上限，不保留后向缓冲；'
            '实际缓冲为大小与时长二者的最小值。${heapNote(heapLimit)}。'
            '直播流请设置下方的直播缓冲大小'
      : null;

  /// 缓冲时长 under ExoPlayer.
  static String? get bufferSec => TvExoChoice.setting
      ? '当前：${_mb(exoBufferSec)}s。点播视频的前向缓冲时长上限（按播放倍速放大），'
            '实际缓冲为大小与时长二者的最小值。${heapNote(heapLimit)}。'
            '直播流请设置下方的直播缓冲时长'
      : null;

  /// 直播缓冲大小 under ExoPlayer.
  static String? get liveBufferSize {
    if (!TvExoChoice.setting) return null;
    final size = exoLiveBufferSize;
    final current = size > 0
        ? '${_mb(size)}MB'
        : '跟随缓冲大小（${_mb(exoBufferSize * 2)}MB）';
    return '当前：$current。仅对直播流生效，小于等于0时使用缓冲大小的2倍。'
        '${heapNote(heapLimit)}';
  }

  /// 直播缓冲时长 under ExoPlayer.
  static String? get liveBufferSec {
    if (!TvExoChoice.setting) return null;
    final sec = exoLiveBufferSec;
    final current = sec > 0 ? '${_mb(sec)}s' : '不限制';
    return '当前：$current。仅对直播流生效，大于0时限制直播缓冲时长以降低延迟。'
        '${heapNote(heapLimit)}';
  }

  // ---- mpv's own settings on TV (M19.5) ----

  /// The entries of 音视频设置 and 播放器设置 that only mpv reads for videos
  /// and live rooms, which ExoPlayer plays on TV. 最高音量 is upstream's
  /// desktop entry, never shown on Android.
  ///
  /// Kept on TV, since ExoPlayer or the 音频 page reads them: 音频输出设备
  /// and 播放器音量 (the 音频 page still plays on mpv; ExoPlayer starts at
  /// 播放器音量, up to 100 %), 提前初始化播放器 (the page's own logic), and
  /// every entry about qualities, codecs, CDNs, buffers and 音量均衡.
  @visibleForTesting
  static const Set<String> mpvOnly = {
    '开启硬解', // --hwdec on or off
    '硬解模式', // --hwdec
    '自动同步', // --autosync
    '视频同步', // --video-sync
    '超分辨率', // mpv's shaders
    '全屏显示截图按钮', // the TV's HUD has no 截图
  };

  /// The hook around 音视频设置's and 播放器设置's lists (and so the
  /// settings search): under ExoPlayer on the TV without [mpvOnly]; [all]
  /// under mpv. A phone keeps mpv's entries, since 播放器内核 can go back to
  /// mpv (`M20.1`), and each says it's mpv's ([mpvNote], `M20.7`).
  static List<SettingsModel> shown(List<SettingsModel> all) =>
      TvExoChoice.setting
      ? [
          for (final m in all)
            if (!mpvOnly.contains(m.title))
              m
            else if (!TvPlatform.isTv)
              _noted(m),
        ]
      : all;

  /// Added to the subtitle of mpv's entries on a phone under ExoPlayer,
  /// where they change nothing until 播放器内核 is mpv (`M20.4`'s check on
  /// `<phone-2>`). 全屏显示截图按钮 isn't noted: its tap and its long press
  /// work under ExoPlayer too (`M20.15`).
  static const String mpvNote = '（仅 mpv 内核生效）';

  static SettingsModel _noted(SettingsModel m) => switch (m) {
    _ when m.title == '全屏显示截图按钮' => m,
    final NormalModel n => NormalModel(
      title: n.title,
      getTitle: n.getTitle,
      getSubtitle: () => '${n.effectiveSubtitle ?? ''}$mpvNote',
      leading: n.leading,
      contentPadding: n.contentPadding,
      titleStyle: n.titleStyle,
      getTrailing: n.getTrailing,
      onTap: n.onTap,
    ),
    final SwitchModel w => SwitchModel(
      title: w.title!,
      subtitle: '${w.subtitle ?? ''}$mpvNote',
      leading: w.leading,
      contentPadding: w.contentPadding,
      titleStyle: w.titleStyle,
      setKey: w.setKey,
      defaultVal: w.defaultVal,
      onChanged: w.onChanged,
      needReboot: w.needReboot,
      onTap: w.onTap,
    ),
    _ => m,
  };

  /// 音频输出设备 under ExoPlayer, where only the 音频 page reads it.
  static String? get audioOutput => TvExoChoice.setting
      ? '当前：${Pref.audioOutput}。仅对音频页生效；视频和直播由 ExoPlayer 播放，'
            '跟随${TvPlatform.isTv ? '电视' : '系统'}的音频输出'
      : null;

  /// 播放器音量 under ExoPlayer, which stops at 100 %.
  static String? get playerVolume => TvExoChoice.setting
      ? '当前:「${Pref.playerVolume.toStringAsFixed(0)}%」。视频和直播最高 100%，'
            '高于 100% 仅对音频页生效'
      : null;

  /// The hook at the top of 音视频设置: 播放器内核 on an Android phone or
  /// tablet (M20.4); 解码能力 under ExoPlayer (M17.10); and
  /// 适配电视自动比例 on the TV (M19.1). Nothing elsewhere.
  static List<SettingsModel> get entries => [
    if (TvExoChoice.offered) playerCoreEntry,
    if (TvExoChoice.setting)
      NormalModel(
        title: '解码能力',
        subtitle: '本机的视频、音频解码器，屏幕 HDR 和音频直通，ExoPlayer 按这些判断能否播放',
        leading: const Icon(Icons.memory_rounded),
        onTap: (_, _) => Get.to(() => const TvExoCapabilitiesPage()),
      ),
    if (TvPlatform.isTv)
      SwitchModel(
        title: widenTitle,
        subtitle:
            '电视的图像比例为「自动」（默认）时，竖屏和 4:3 视频不再被压窄；'
            '电视设为 16:9 或放大时请关闭',
        leading: const Icon(Icons.aspect_ratio_rounded),
        setKey: widenKey,
        defaultVal: widenDefault,
      ),
  ];

  // ---- 播放器内核 on a phone or tablet (M20.4) ----

  /// What 播放器内核 says, for its subtitle and dialog.
  static String get playerCoreTitle =>
      TvExoChoice.setting ? 'ExoPlayer' : 'mpv';

  /// 播放器内核: ExoPlayer, the default (the user, 2026-12-05), or mpv. Each
  /// player reads it once as it's made, and the player is kept while any
  /// video or live page is open, so a change takes effect with the next
  /// one opened after they're all closed (`S4`).
  static SettingsModel get playerCoreEntry => NormalModel(
    title: TvExoChoice.title,
    leading: const Icon(Icons.play_circle_outline_rounded),
    getSubtitle: () =>
        '当前：$playerCoreTitle。ExoPlayer 按本机能力播放 HDR 真彩和杜比视界；'
        'mpv 支持超分辨率和画面翻转。关闭所有视频和直播页后，'
        '下次打开时生效',
    onTap: _playerCoreDialog,
  );

  static Future<void> _playerCoreDialog(
    BuildContext context,
    VoidCallback setState,
  ) async {
    final res = await showDialog<String>(
      context: context,
      builder: (context) => SelectDialog<String>(
        title: TvExoChoice.title,
        value: TvExoChoice.setting ? TvExoChoice.exo : TvExoChoice.mpv,
        values: TvExoChoice.values,
      ),
    );
    if (res == null) return;
    await GStorage.setting.put(TvExoChoice.key, res);
    setState();
  }

  // ---- 图像比例 自动 on the TV (M19.1, the user's option A) ----

  static const String widenTitle = '适配电视自动比例';
  static const String widenKey = 'tvExoWidenNonWide';

  /// On by default on a MediaTek SoC, whose TV picture logic narrows a
  /// source it doesn't call wide (`<physical-tv>`); off elsewhere, such as
  /// the emulator, where the wider layer would stretch the picture.
  static bool get widenDefault {
    final maker = socMaker?.toLowerCase() ?? '';
    return maker.contains('mediatek') || RegExp(r'^mt\d').hasMatch(maker);
  }

  /// Whether the video's layer is made wider for a source the TV doesn't
  /// call wide, so its 图像比例 自动 draws it in the hole (`TvExoView`).
  static bool get widenNonWide {
    // Never on a phone, which is all 播放器内核 is offered on (M20.4).
    if (TvExoChoice.offered) return false;
    try {
      return GStorage.setting.get(widenKey, defaultValue: widenDefault) as bool;
    } catch (_) {
      // GStorage.setting may not be initialized in isolated widget tests.
      return widenDefault;
    }
  }

  // ---- 音量均衡 on TV (the user, 2026-11-16) ----
  //
  // 关闭 / 标准 (-14 LUFS) / 高动态 (-24 LUFS) / 动态压缩 / 自定义, after
  // Bilibili's web player's 关闭 / 标准 / 高动态, with upstream's dynaudnorm
  // preset as 动态压缩 and upstream's 自定义参数 as 自定义. 关闭 and 动态压缩
  // keep upstream's stored values ('0', '1'); 标准, 高动态 and 自定义 are
  // stored as filter strings, which mpv reads as 自定义参数 the same way.
  // `TvExoNormalization.resolve` maps them.

  static const String off = '0';
  static const String compress = '1';

  /// The 自定义 row's value in the dialog, as upstream's dialog uses it; what
  /// is stored is the filter typed after it.
  static const String customRow = '3';

  /// The five options, stored value and title, in the dialog's order.
  static const List<(String, String)> normalizationOptions = [
    (off, '关闭'),
    (TvExoNormalization.standard, '标准 (-14 LUFS)'),
    (TvExoNormalization.highDynamic, '高动态 (-24 LUFS)'),
    (compress, '动态压缩'),
    (customRow, '自定义'),
  ];

  /// Whether a stored value is a filter typed for 自定义 (or one upstream
  /// stored as 自定义参数), not one of the other rows.
  static bool isCustom(String value) =>
      value != '2' &&
      value != customRow &&
      !normalizationOptions.any((o) => o.$1 == value);

  static String normalizationHelp(String value) => switch (value) {
    off => '不调整音量',
    TvExoNormalization.standard => '按 B 站测得的响度，把整段视频调到 -14 LUFS，带限幅',
    TvExoNormalization.highDynamic =>
      '调到 -24 LUFS：整体更安静，需调高${TvPlatform.deviceWord}音量；很少触发限幅，保留更多动态',
    compress => '随播放持续调整，小声处放大、大声处压低；不需要响度数据',
    customRow => 'loudnorm 的 I、TP，或 dynaudnorm 的 f、g、r、p、m',
    _ => '',
  };

  /// The options as the player lists them, on the TV and a phone (`M20.14`):
  /// 自定义 with its filter, and `current` for the [stored] one.
  static List<({String value, String title, String help, bool current})>
  normalizationRows(String stored) => [
    for (final (value, title) in normalizationOptions)
      (
        value: value,
        title: value == customRow && isCustom(stored)
            ? '$title：$stored'
            : title,
        help: normalizationHelp(value),
        current: value == (isCustom(stored) ? customRow : stored),
      ),
  ];

  /// What 自定义's text box starts from.
  static String customStart(String stored) =>
      isCustom(stored) ? stored : TvExoNormalization.standard;

  /// The title of a stored value on TV: one of the four, or upstream's for a
  /// value stored before M17.9 (预设 loudnorm, 自定义参数).
  static String normalizationTitle(String value) {
    for (final (v, title) in normalizationOptions) {
      if (v == value) return title;
    }
    if (isCustom(value)) return '自定义';
    return AudioNormalization.getTitleFromConfig(value);
  }

  /// 音量均衡's description under ExoPlayer; `null` under mpv, so
  /// upstream's stands.
  static String? get normalizationSubtitle {
    if (!TvExoChoice.setting) return null;
    return normalizationSubtitleFor(Pref.audioNormalization);
  }

  @visibleForTesting
  static String normalizationSubtitleFor(String value) {
    final title = normalizationTitle(value);
    final help = switch (value) {
      off => '',
      TvExoNormalization.standard || TvExoNormalization.highDynamic =>
        '\n${normalizationHelp(value)}。视频没有响度数据，或响度低于 -28 LUFS 时不调整',
      compress => '\n${normalizationHelp(value)}',
      // 预设 loudnorm, stored before M17.9: still plays as before.
      '2' => '\n旧设置，仍按 -16 LUFS 调整；可在此改选',
      _ when isCustom(value) => '：$value\n${_customHelp(value)}',
      _ => '',
    };
    final passthrough = value == off
        ? ''
        : '\n杜比全景声和 E-AC-3 直通到${TvPlatform.deviceWord}的音频输出，不做均衡；'
              '直播不做均衡';
    return '当前:「$title」$help$passthrough';
  }

  static String _customHelp(String value) {
    final n = TvExoNormalization.custom(value, '');
    // A value stored before `M19.7` checked it plays with each option in
    // range, or its default (`N18`).
    final error = TvExoNormalization.customError(value);
    final fixed = error == null ? '' : '\n$error，播放时取范围内的值或缺省值';
    if (RegExp('(?:^|[^a-z])loudnorm(?:[^a-z]|\$)').hasMatch(value)) {
      return '按 B 站测得的响度调到 I，TP 为限幅（缺省 -24、-2）；'
          '视频没有响度数据，或响度低于 -28 LUFS 时不调整。其他参数不生效$fixed';
    }
    if (n.mode == 'dynamic') return '按 f、g、r、p、m 动态调整，其他参数不生效$fixed';
    return 'ExoPlayer 仅支持 loudnorm 和 dynaudnorm，按关闭处理';
  }

  /// 音量均衡's dialog on TV: the four options, each with what it does, and
  /// no fallback to choose (标准 and 高动态 do nothing without data, as on
  /// Bilibili's web player). `null` under mpv, or for upstream's fallback
  /// dialog.
  static Future<void>? normalizationDialog(
    BuildContext context,
    VoidCallback setState, {
    bool fallback = false,
  }) {
    if (!TvExoChoice.setting || fallback) return null;
    return _normalizationDialog(context, setState);
  }

  static Future<void> _normalizationDialog(
    BuildContext context,
    VoidCallback setState,
  ) async {
    final stored = Pref.audioNormalization;
    final res = await showDialog<String>(
      context: context,
      builder: (context) => SelectDialog<String>(
        title: '音量均衡',
        value: isCustom(stored) ? customRow : stored,
        values: normalizationOptions,
        subtitleBuilder: (context, index, value) =>
            Text(normalizationHelp(value)),
      ),
    );
    if (res == null || !context.mounted) return;
    var value = res;
    if (res == customRow) {
      final typed = await customDialog(context, customStart(stored));
      if (typed == null || typed.isEmpty) return;
      value = typed;
    }
    await GStorage.setting.put(SettingBoxKey.audioNormalization, value);
    setState();
  }

  /// 自定义's text box: a filter string, starting from [initial].
  static Future<String?> customDialog(BuildContext context, String initial) =>
      showDialog<String>(
        context: context,
        builder: (context) => customFilterDialog(initial),
      );

  /// 自定义's dialog, for the HUD to open its own way. It pops with what was
  /// typed, once `TvExoNormalization.customError` finds nothing wrong.
  static Widget customFilterDialog(String initial) =>
      _CustomFilterDialog(initial: initial);
}

/// 自定义's dialog. It owns its text controller, so the controller outlives
/// the dialog's closing animation (M17.11 review).
class _CustomFilterDialog extends StatefulWidget {
  const _CustomFilterDialog({required this.initial});

  final String initial;

  @override
  State<_CustomFilterDialog> createState() => _CustomFilterDialogState();
}

class _CustomFilterDialogState extends State<_CustomFilterDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  /// What's wrong with the text, after 确定 (`M19.7`, `N18`).
  String? _error;

  void _submit() {
    final String text = _controller.text.trim();
    final String? error = text.isEmpty
        ? null
        : TvExoNormalization.customError(text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    // A phone held sideways has little room above its keyboard (`M20.14`).
    scrollable: TvExoChoice.offered,
    title: const Text('自定义'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        const Text(
          '例如 loudnorm=I=-18:TP=-1 或 dynaudnorm=f=250:g=5:p=0.5\n'
          'ExoPlayer 仅读取 loudnorm 的 I、TP 和 dynaudnorm 的 f、g、r、p、m',
        ),
        TextField(
          controller: _controller,
          decoration: InputDecoration(errorText: _error, errorMaxLines: 2),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _submit(),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('取消'),
      ),
      TextButton(onPressed: _submit, child: const Text('确定')),
    ],
  );
}
