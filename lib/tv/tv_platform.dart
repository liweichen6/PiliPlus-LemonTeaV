import 'dart:async';
import 'dart:io' show Platform;

import 'package:PiliPlus/common/widgets/flutter/text_field/editable_text.dart'
    as rich;
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/models/common/account_type.dart';
import 'package:PiliPlus/pages/mine/controller.dart';
import 'package:PiliPlus/tv/tv_exo_settings.dart';
import 'package:PiliPlus/tv/tv_exo_test_page.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/accounts/account.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_ce/hive.dart';

class _TvTextInputGateControl with TextInputControl {
  @override
  void show() {
    if (TvPlatform.isSoftKeyboardAllowed) return;
    if (TvPlatform._takeOpenedBySelect()) {
      // As Select on the field does, once TextInput is done with its
      // controls.
      scheduleMicrotask(() => TvPlatform.requestSoftKeyboard().ignore());
      return;
    }
    SystemChannels.textInput.invokeMethod<void>('TextInput.hide').ignore();
    TvPlatform.hideSoftKeyboard().ignore();
  }
}

/// Runtime detection, Hive preference seeding (fills only keys that are not set
/// yet), and soft-keyboard gating for Android TV / Leanback devices.
abstract final class TvPlatform {
  static const MethodChannel _channel = MethodChannel(
    'com.example.piliplus/tv',
  );

  static const bool _forceTvFromEnv =
      bool.fromEnvironment('PILI_FORCE_TV') ||
      bool.fromEnvironment('PILIPLUS_TV');

  static const bool _devIncognitoFromEnv = bool.fromEnvironment(
    'TV_DEV_INCOGNITO',
    defaultValue: true,
  );

  static final _TvTextInputGateControl _gateControl = _TvTextInputGateControl();

  static bool _initialized = false;
  static bool _isTv = false;
  static bool _hasTouchscreen = true;
  static bool _isDevBuild = false;
  static bool _gateInstalled = false;
  static FocusNode? _unlockedNode;

  @visibleForTesting
  static bool? androidForTesting;

  static bool get _isAndroid =>
      androidForTesting ?? (!kIsWeb && Platform.isAndroid);

  /// When the last Select went down, while no other key has gone down
  /// since: see [noteKeyDown].
  static DateTime? _selectDownAt;

  /// How long after a Select a text field that takes focus counts as opened
  /// by it.
  @visibleForTesting
  static const Duration selectOpensKeyboardWindow = Duration(seconds: 2);

  /// Default TV-friendly settings. Every TV launch seeds the ones whose key is
  /// not set yet; a value the user chose is never overwritten.
  static const Map<String, Object> defaultTvSettings = <String, Object>{
    SettingBoxKey.horizontalScreen: true,
    SettingBoxKey.useSideBar: true,
    SettingBoxKey.enableVerticalExpand: false,
    SettingBoxKey.enableAutoEnter: true,
    SettingBoxKey.enableAutoExit: false,
    SettingBoxKey.autoPlayEnable: true,
    SettingBoxKey.enableShowDanmaku: true,
    SettingBoxKey.fullScreenMode: 1, // FullScreenMode.none.index
    SettingBoxKey.recommendCardWidth: 300.0,
    SettingBoxKey.defaultTextScale: 1.2,
    SettingBoxKey.showFsScreenshotBtn: false,
    SettingBoxKey.showFsLockBtn: false,
    SettingBoxKey.themeMode: 1, // ThemeType.dark.index
    SettingBoxKey.autoUpdate: false,
    // VideoQuality.high108060.code. On MediaTek TV SoCs 4K freezes the player,
    // and 4K60 can panic the TV's kernel (docs/tv/PLAN.md, M12.3).
    SettingBoxKey.defaultVideoQa: 116,
    // The player HUD mounts only through the player page's key handler, which
    // upstream builds only while this is on. Seeding it keeps the HUD available
    // even if upstream's own default ever changes; a user who switches it off
    // on a TV still loses the HUD.
    SettingBoxKey.keyboardControl: true,
    // Loads the danmaku trend for the HUD's 高能进度条 (one small request per
    // video); upstream's default is off.
    SettingBoxKey.showDmChart: true,
    // ExoPlayer's buffer (docs/tv/PLAN.md, M17.6 decision 10): Media3 keeps
    // it on the Java heap, 192 MB on the TV this was measured on, where about
    // 170 MB ran out (M17.5a). Doubles, as `Pref` reads them. 直播缓冲时长
    // stays upstream's 0, no limit; upstream's 直播缓冲大小 of 0 would mean
    // twice 缓冲大小, 200 MB. The two sizes are caps: a heap under 164 MB
    // gets less (`TvExoSettings.sizedDefault`, M21.7).
    SettingBoxKey.bufferSize: 100.0,
    SettingBoxKey.bufferSec: 180.0,
    SettingBoxKey.liveBufferSize: 64.0,
  };

  /// Returns `true` when running on an Android TV / Leanback device or when
  /// forced via `--dart-define=PILI_FORCE_TV=true`.
  static bool get isTv => _isTv || _forceTvFromEnv;

  /// The device in ExoPlayer's words: 电视 on the TV, 本机 on a phone or
  /// tablet, where the same texts show since `M20.4` (`M20.6`, the
  /// architecture review's `S22`).
  static String get deviceWord => isTv ? '电视' : '本机';

  /// Returns `true` when the device reports a physical touchscreen.
  static bool get hasTouchscreen => _hasTouchscreen;

  /// Returns `true` when running a `.dev` or `.debug` Android package.
  static bool get isDevBuild => _isDevBuild;

  /// Returns `true` when the currently focused `EditableText` has been
  /// explicitly unlocked by the user pressing `Select`/`Enter`.
  static bool get isSoftKeyboardAllowed => _unlockedNode != null;

  /// Initializes TV environment detection, fills missing TV defaults in
  /// `GStorage.setting`, and installs the soft-keyboard gate when `isTv`.
  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (_forceTvFromEnv) {
      _isTv = true;
      _hasTouchscreen = false;
    }
    if (_isAndroid) {
      try {
        final Map<Object?, Object?>? env = await _channel
            .invokeMethod<Map<Object?, Object?>>('getTvEnvironment');
        _isDevBuild = env?['isDevBuild'] == true;
        if (!_forceTvFromEnv) {
          if (env != null) {
            final bool isTvUi = env['isTelevisionUiMode'] == true;
            final bool hasLeanback = env['hasLeanbackFeature'] == true;
            final bool hasTouch = env['hasTouchscreen'] != false;
            _isTv = isTvUi || hasLeanback;
            _hasTouchscreen = hasTouch;
          } else {
            final bool? legacyResult = await _channel.invokeMethod<bool>(
              'isTelevision',
            );
            _isTv = legacyResult ?? false;
            _hasTouchscreen = !_isTv;
          }
        }
      } catch (_) {
        _isDevBuild = false;
        if (!_forceTvFromEnv) {
          _isTv = false;
        }
      }
    }

    if (isTv) {
      // The Java heap limit first: the buffer's defaults follow it (M21.7),
      // and the buffer settings' descriptions show it (M17.9).
      await TvExoSettings.load();
      await _seedTvDefaultsIfNeeded();
      try {
        watchForResets(GStorage.setting);
      } catch (_) {
        // GStorage.setting may not be initialized in isolated widget tests.
      }
      _installSoftKeyboardGate();
      // The dev build's Media3 test page (M17.7), when launched for it.
      TvExoTestPage.openIfAsked();
    } else if (_isAndroid) {
      // The same on a phone or tablet, where 播放器内核 can pick ExoPlayer
      // (M20.4).
      unawaited(TvExoSettings.load());
    }
  }

  /// Applies dev-build defaults on cold launch without writing Hive storage.
  /// On `.dev`/`.debug` builds, puts signed-in accounts in in-memory 无痕模式
  /// so accidental playback does not touch watch history; tapping `退出无痕模式`
  /// restores `Accounts.main` for the rest of the session.
  static void applyDevDefaults({
    @visibleForTesting bool? signedInForTest,
    @visibleForTesting void Function(Account)? onActivate,
  }) {
    if (!_isDevBuild || !_devIncognitoFromEnv) return;
    final bool signedIn = signedInForTest ?? _hasSignedInAccount();
    if (!signedIn) return;
    final anon = AnonymousAccount();
    Accounts.accountMode[AccountType.heartbeat.index] = anon;
    MineController.anonymity.value = true;
    if (!anon.activated) {
      if (onActivate != null) {
        onActivate(anon);
      } else {
        unawaited(Request.buvidActive(anon));
      }
    }
  }

  static bool _hasSignedInAccount() {
    try {
      return Accounts.account.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Seeds TV defaults into [settingBox] for any keys not already set by the
  /// user. Safe to call multiple times; never overwrites existing user keys.
  static Future<void> seedTvDefaultsToBox(Box<dynamic> settingBox) async {
    final Map<String, Object> pending = <String, Object>{};
    defaultTvSettings.forEach((String key, Object value) {
      if (!settingBox.containsKey(key)) {
        // The buffer's size caps follow the heap (M21.7).
        pending[key] = TvExoSettings.sizedDefault(key, value);
      }
    });
    if (pending.isNotEmpty) {
      await settingBox.putAll(pending);
    }
  }

  static StreamSubscription<BoxEvent>? _resetWatch;
  static bool _reseedScheduled = false;

  /// Puts the TV defaults back as soon as something deletes one of them from
  /// [settingBox]: upstream's 关于 → 重置所有设置 (both of its options clear
  /// the box, and neither restarts the app) or 导入设置 (which clears the box,
  /// then writes the imported values).
  ///
  /// Without this the running app reads upstream's defaults until the next
  /// cold start (8K for `defaultVideoQa`), and upstream's getters for
  /// `horizontalScreen` and `fullScreenMode` write a phone or tablet value on
  /// their first read, which the launch seed then never replaces.
  ///
  /// Hive marks a key as present as soon as a write starts, so imported
  /// values always win: the seed only fills keys that are still missing.
  static void watchForResets(Box<dynamic> settingBox) {
    _resetWatch?.cancel();
    _reseedScheduled = false;
    _resetWatch = settingBox.watch().listen((BoxEvent event) {
      if (!event.deleted ||
          _reseedScheduled ||
          !defaultTvSettings.containsKey(event.key)) {
        return;
      }
      _reseedScheduled = true;
      scheduleMicrotask(() async {
        _reseedScheduled = false;
        if (!settingBox.isOpen) return;
        try {
          await seedTvDefaultsToBox(settingBox);
        } catch (_) {
          // The box was closed while the write was pending.
        }
      });
    });
  }

  @visibleForTesting
  static Future<void> stopWatchingResets() async {
    await _resetWatch?.cancel();
    _resetWatch = null;
    _reseedScheduled = false;
  }

  static Future<void> _seedTvDefaultsIfNeeded() async {
    try {
      await seedTvDefaultsToBox(GStorage.setting);
    } catch (_) {
      // GStorage.setting may not be initialized in isolated widget tests.
    }
  }

  static void _installSoftKeyboardGate() {
    if (_gateInstalled) return;
    _gateInstalled = true;
    _unlockedNode = null;
    _selectDownAt = null;
    TextInput.setInputControl(_gateControl);
    FocusManager.instance.addListener(_handlePrimaryFocusChanged);
  }

  static void _uninstallSoftKeyboardGate() {
    if (!_gateInstalled) return;
    _gateInstalled = false;
    _unlockedNode = null;
    FocusManager.instance.removeListener(_handlePrimaryFocusChanged);
    TextInput.restorePlatformInputControl();
  }

  static void _handlePrimaryFocusChanged() {
    final FocusNode? primary = FocusManager.instance.primaryFocus;
    if (_unlockedNode != null && primary != _unlockedNode) {
      _unlockedNode = null;
      if (isTv) {
        TextInput.setInputControl(_gateControl);
        hideSoftKeyboard().ignore();
      }
    }
  }

  /// Whether the TV is on an unmetered connection for quality defaults.
  /// Only a mobile connection with no Wi-Fi or Ethernet beside it is metered,
  /// so a VPN, an "other" link or a brief "none" keep the Wi-Fi defaults (the
  /// user's decision on `N27`, 2026-11-29, M19.16). `ConnectivityUtils.isWiFi`
  /// calls this on TV through a one-line hook, so upstream can keep editing
  /// that function without touching TV logic.
  static Future<bool> isUnmetered() async {
    final List<ConnectivityResult> results = await Connectivity()
        .checkConnectivity();
    return !results.contains(ConnectivityResult.mobile) ||
        results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
  }

  /// Locates the [EditableTextState] associated with [node] (or the current
  /// primary focus if [node] is omitted), checking both ancestors and
  /// shallow descendants.
  static EditableTextState? findEditableTextState([FocusNode? node]) {
    final FocusNode? target = node ?? FocusManager.instance.primaryFocus;
    final BuildContext? context = target?.context;
    if (context == null) return null;

    final EditableTextState? ancestor = context
        .findAncestorStateOfType<EditableTextState>();
    if (ancestor != null) return ancestor;

    EditableTextState? descendant;
    void visit(Element element, int depth) {
      if (descendant != null || depth > 8) return;
      if (element is StatefulElement && element.state is EditableTextState) {
        descendant = element.state as EditableTextState;
        return;
      }
      element.visitChildren((Element child) => visit(child, depth + 1));
    }

    if (context is Element) {
      visit(context, 0);
    }
    return descendant;
  }

  /// The text field that owns [node] (or the current primary focus):
  /// Flutter's `EditableText`, or upstream's own copy that its
  /// `RichTextField` builds (回复, 发评论, a live room's 发弹幕, 私信, 发动态
  /// and 转发). Only Flutter's was known, so Select neither unlocked the gate
  /// nor asked for the keyboard in those (`F1`, M19.3).
  static TvEditable? findEditable([FocusNode? node]) {
    final FocusNode? target = node ?? FocusManager.instance.primaryFocus;
    final BuildContext? context = target?.context;
    if (context == null) return null;

    final TvEditable? ancestor = TvEditable._of(
      context.findAncestorStateOfType<EditableTextState>() ??
          context.findAncestorStateOfType<rich.EditableTextState>(),
    );
    if (ancestor != null) return ancestor;

    TvEditable? descendant;
    void visit(Element element, int depth) {
      if (descendant != null || depth > 8) return;
      if (element is StatefulElement) {
        descendant = TvEditable._of(element.state);
        if (descendant != null) return;
      }
      element.visitChildren((Element child) => visit(child, depth + 1));
    }

    if (context is Element) {
      visit(context, 0);
    }
    return descendant;
  }

  /// Returns `true` when [node] (or current primary focus) belongs to a
  /// text field: Flutter's or upstream's `RichTextField` ([findEditable]).
  static bool isFocusedOnEditableText([FocusNode? node]) =>
      findEditable(node) != null;

  /// The focus engine reports each key that goes down. A text field that
  /// takes focus within [selectOpensKeyboardWindow] of a Select, with no
  /// other key between, was opened by that Select (回复's box, 发弹幕's
  /// sheet, a search page), so its keyboard shows without a second Select.
  /// Before, the box opened with its field focused and no keyboard
  /// (`M19.3`, the device pass on `<physical-tv>`). A field reached with
  /// the D-pad still waits for its own Select.
  static void noteKeyDown({required bool select}) {
    _selectDownAt = select ? WidgetsBinding.instance.samplingClock.now() : null;
  }

  static bool _takeOpenedBySelect() {
    final DateTime? at = _selectDownAt;
    if (at == null) return false;
    _selectDownAt = null;
    final Duration since = WidgetsBinding.instance.samplingClock
        .now()
        .difference(at);
    return since <= selectOpensKeyboardWindow && isFocusedOnEditableText();
  }

  /// Explicitly opens the Android TV soft keyboard for the currently focused
  /// text field when the user presses `Select` / `Enter` on the remote.
  static Future<bool> requestSoftKeyboard([FocusNode? node]) async {
    final TvEditable? editable = findEditable(node);
    final FocusNode? targetNode =
        editable?.focusNode ?? node ?? FocusManager.instance.primaryFocus;
    _unlockedNode = targetNode;
    _selectDownAt = null;
    TextInput.restorePlatformInputControl();

    if (editable != null) {
      if (!editable.focusNode.hasPrimaryFocus) {
        editable.focusNode.requestFocus();
      }
      SystemChannels.textInput
          .invokeMethod<void>(
            'TextInput.updateConfig',
            editable.configuration().toJson(),
          )
          .ignore();
      editable.requestKeyboard();
    }

    SystemChannels.textInput.invokeMethod<void>('TextInput.show').ignore();
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final bool? shown = await _channel.invokeMethod<bool>(
          'showSoftKeyboard',
        );
        return shown ?? true;
      } catch (_) {
        return editable != null;
      }
    }
    return editable != null;
  }

  /// Explicitly hides the soft keyboard and re-arms the TV soft-keyboard gate.
  static Future<bool> hideSoftKeyboard() async {
    _unlockedNode = null;
    if (isTv && _gateInstalled) {
      TextInput.setInputControl(_gateControl);
    }
    SystemChannels.textInput.invokeMethod<void>('TextInput.hide').ignore();
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final bool? hidden = await _channel.invokeMethod<bool>(
          'hideSoftKeyboard',
        );
        return hidden ?? true;
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  @visibleForTesting
  static void setDevBuildForTesting(bool value) => _isDevBuild = value;

  @visibleForTesting
  static void resetForTesting() {
    _initialized = false;
    _isTv = false;
    _hasTouchscreen = true;
    _isDevBuild = false;
    androidForTesting = null;
    _uninstallSoftKeyboardGate();
  }

  @visibleForTesting
  static void setTvModeForTesting(bool value) {
    _isTv = value;
    _hasTouchscreen = !value;
    _initialized = true;
    if (!value) {
      _isDevBuild = false;
    }
    if (value) {
      _installSoftKeyboardGate();
    } else {
      _uninstallSoftKeyboardGate();
    }
  }
}

/// A text field's editable state, of either kind [TvPlatform.findEditable]
/// knows: what the keyboard gate needs from it.
final class TvEditable {
  const TvEditable._(this.focusNode, this.configuration, this.requestKeyboard);

  static TvEditable? _of(State? state) => switch (state) {
    final EditableTextState s => TvEditable._(
      s.widget.focusNode,
      () => s.textInputConfiguration,
      s.requestKeyboard,
    ),
    final rich.EditableTextState s => TvEditable._(
      s.widget.focusNode,
      () => s.textInputConfiguration,
      s.requestKeyboard,
    ),
    _ => null,
  };

  final FocusNode focusNode;
  final TextInputConfiguration Function() configuration;
  final VoidCallback requestKeyboard;
}
