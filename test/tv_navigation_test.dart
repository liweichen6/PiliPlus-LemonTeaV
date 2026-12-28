import 'dart:async';
import 'dart:io';

import 'package:PiliPlus/common/widgets/animated_height.dart';
import 'package:PiliPlus/common/widgets/expandable.dart';
import 'package:PiliPlus/common/widgets/flutter/text_field/controller.dart';
import 'package:PiliPlus/common/widgets/flutter/text_field/text_field.dart';
import 'package:PiliPlus/common/widgets/flutter/list_tile.dart'
    as custom_list_tile;
import 'package:PiliPlus/common/widgets/radio_widget.dart';
import 'package:PiliPlus/common/widgets/scaffold/mini_scaffold.dart';
import 'package:PiliPlus/common/widgets/sliver/sliver_floating_header.dart';
import 'package:PiliPlus/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:PiliPlus/common/widgets/translucent_column.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/widgets/ugc_intro_layout.dart';
import 'package:PiliPlus/models/common/account_type.dart';
import 'package:PiliPlus/models/common/theme/theme_type.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/pages/login/controller.dart';
import 'package:PiliPlus/pages/mine/controller.dart';
import 'package:PiliPlus/pages/search/widgets/search_text.dart';
import 'package:PiliPlus/pages/setting/widgets/dual_slider_dialog.dart';
import 'package:PiliPlus/pages/setting/widgets/slider_dialog.dart';
import 'package:PiliPlus/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:PiliPlus/tv/tv_app_exit.dart';
import 'package:PiliPlus/tv/tv_navigation.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/accounts/account.dart';
import 'package:PiliPlus/utils/connectivity_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TV connectivity hook (ConnectivityUtils.isWiFi)', () {
    const MethodChannel channel = MethodChannel(
      'dev.fluttercommunity.plus/connectivity',
    );
    List<String> reported = const <String>[];

    setUp(() {
      TvPlatform.setTvModeForTesting(true);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'check') return reported;
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      TvPlatform.setTvModeForTesting(false);
    });

    test('wired Ethernet counts as Wi-Fi on TV', () async {
      reported = const <String>['ethernet'];
      expect(await TvPlatform.isUnmetered(), isTrue);
      expect(await ConnectivityUtils.isWiFi, isTrue);
    });

    test('Wi-Fi counts as Wi-Fi on TV', () async {
      reported = const <String>['wifi'];
      expect(await ConnectivityUtils.isWiFi, isTrue);
    });

    test('only a mobile connection with no Wi-Fi or Ethernet is metered on '
        'TV (N27, M19.16)', () async {
      reported = const <String>['mobile'];
      expect(await ConnectivityUtils.isWiFi, isFalse);
      reported = const <String>['mobile', 'vpn'];
      expect(await ConnectivityUtils.isWiFi, isFalse);
      reported = const <String>['mobile', 'wifi'];
      expect(await ConnectivityUtils.isWiFi, isTrue);
      reported = const <String>['ethernet', 'mobile'];
      expect(await ConnectivityUtils.isWiFi, isTrue);
      for (final other in ['vpn', 'other', 'none', 'bluetooth']) {
        reported = <String>[other];
        expect(await ConnectivityUtils.isWiFi, isTrue, reason: other);
      }
    });
  });

  group('TvPlatform Hive default seeding', () {
    late Directory tempDir;
    late Box<dynamic> box;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('pili_tv_test_');
      Hive.init(tempDir.path);
      box = await Hive.openBox<dynamic>('tv_setting_test');
    });

    tearDown(() async {
      await TvPlatform.stopWatchingResets();
      await box.close();
      await Hive.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('seeds TV-optimal defaults on first run and is idempotent', () async {
      await TvPlatform.seedTvDefaultsToBox(box);
      expect(box.get(SettingBoxKey.horizontalScreen), isTrue);
      expect(box.get(SettingBoxKey.useSideBar), isTrue);
      expect(box.get(SettingBoxKey.enableVerticalExpand), isFalse);
      expect(box.get(SettingBoxKey.enableAutoEnter), isTrue);
      expect(box.get(SettingBoxKey.autoPlayEnable), isTrue);
      expect(box.get(SettingBoxKey.enableShowDanmaku), isTrue);
      expect(
        box.get(SettingBoxKey.fullScreenMode),
        FullScreenMode.none.index,
      );
      expect(box.get(SettingBoxKey.recommendCardWidth), 300.0);
      expect(box.get(SettingBoxKey.defaultTextScale), 1.2);
      expect(box.get(SettingBoxKey.showFsScreenshotBtn), isFalse);
      expect(box.get(SettingBoxKey.showFsLockBtn), isFalse);
      expect(box.get(SettingBoxKey.themeMode), ThemeType.dark.index);
      expect(
        box.get(SettingBoxKey.defaultVideoQa),
        VideoQuality.high108060.code,
      );
      expect(box.get(SettingBoxKey.keyboardControl), isTrue);

      // Modify a key and verify second invocation does not overwrite it.
      await box.put(SettingBoxKey.useSideBar, false);
      await TvPlatform.seedTvDefaultsToBox(box);
      expect(box.get(SettingBoxKey.useSideBar), isFalse);
    });

    test('preserves pre-existing user preferences when seeding', () async {
      await box.put(SettingBoxKey.defaultTextScale, 1.35);
      await box.put(SettingBoxKey.enableShowDanmaku, false);
      await box.put(SettingBoxKey.keyboardControl, false);
      await box.put(SettingBoxKey.defaultVideoQa, VideoQuality.super4K.code);

      await TvPlatform.seedTvDefaultsToBox(box);
      expect(box.get(SettingBoxKey.defaultTextScale), 1.35);
      expect(box.get(SettingBoxKey.enableShowDanmaku), isFalse);
      expect(box.get(SettingBoxKey.keyboardControl), isFalse);
      expect(box.get(SettingBoxKey.defaultVideoQa), VideoQuality.super4K.code);
      expect(box.get(SettingBoxKey.useSideBar), isTrue);
    });

    test('writes only the seeded keys, and a later launch refills only missing ones', () async {
      await TvPlatform.seedTvDefaultsToBox(box);
      expect(box.keys.toSet(), TvPlatform.defaultTvSettings.keys.toSet());

      // Seeding fills missing keys on every launch: a key that disappeared
      // (a settings reset) comes back, the rest stays as it is.
      await box.delete(SettingBoxKey.useSideBar);
      await box.put(SettingBoxKey.defaultTextScale, 1.0);
      await TvPlatform.seedTvDefaultsToBox(box);
      expect(box.get(SettingBoxKey.useSideBar), isTrue);
      expect(box.get(SettingBoxKey.defaultTextScale), 1.0);
    });

    test('a settings reset puts the TV defaults back at once, without a '
        'restart', () async {
      await TvPlatform.seedTvDefaultsToBox(box);
      await box.putAll(<String, Object>{
        SettingBoxKey.defaultVideoQa: VideoQuality.super4K.code,
        SettingBoxKey.useSideBar: false,
        'someUpstreamKey': 7,
      });
      TvPlatform.watchForResets(box);

      // 关于 → 重置所有设置 → 重置可导出的设置 clears the box.
      await box.clear();
      await pumpEventQueue();
      for (final MapEntry<String, Object> e
          in TvPlatform.defaultTvSettings.entries) {
        expect(box.get(e.key), e.value, reason: e.key);
      }
      expect(box.containsKey('someUpstreamKey'), isFalse);

      // Deleting a key that isn't a TV default changes nothing.
      await box.put('someUpstreamKey', 7);
      await box.delete('someUpstreamKey');
      await pumpEventQueue();
      expect(box.keys.toSet(), TvPlatform.defaultTvSettings.keys.toSet());
    });

    test('an import after the reset keeps its own values; only the missing '
        'TV defaults come back', () async {
      await TvPlatform.seedTvDefaultsToBox(box);
      TvPlatform.watchForResets(box);

      // GStorage.importAllJsonSettings: clear, then write the imported map.
      await box.clear().then(
        (_) => box.putAll(<String, Object>{
          SettingBoxKey.themeMode: ThemeType.light.index,
          SettingBoxKey.defaultVideoQa: VideoQuality.high1080.code,
        }),
      );
      await pumpEventQueue();
      expect(box.get(SettingBoxKey.themeMode), ThemeType.light.index);
      expect(box.get(SettingBoxKey.defaultVideoQa), VideoQuality.high1080.code);
      expect(box.get(SettingBoxKey.useSideBar), isTrue);
      expect(box.get(SettingBoxKey.showDmChart), isTrue);
    });

    test('every seeded key is a real SettingBoxKey, not a dead raw string', () {
      final String keys = File('lib/utils/storage_key.dart').readAsStringSync();
      for (final String key in TvPlatform.defaultTvSettings.keys) {
        expect(
          keys,
          contains("'$key'"),
          reason: '"$key" is not declared in SettingBoxKey',
        );
      }
    });
  });

  group('TvPlatform.initialize getTvEnvironment isDevBuild', () {
    const MethodChannel channel = MethodChannel('com.example.piliplus/tv');
    late Map<String, Object?> envReply;

    setUp(() {
      envReply = const <String, Object?>{};
      TvPlatform.resetForTesting();
      TvPlatform.androidForTesting = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'getTvEnvironment') return envReply;
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      TvPlatform.resetForTesting();
    });

    test('sets isDevBuild true when getTvEnvironment reports it', () async {
      envReply = const <String, Object?>{
        'isTelevisionUiMode': false,
        'hasLeanbackFeature': false,
        'hasTouchscreen': true,
        'isDevBuild': true,
      };
      await TvPlatform.initialize();
      expect(TvPlatform.isDevBuild, isTrue);
      expect(TvPlatform.isTv, isFalse);
    });

    test('sets isDevBuild false when getTvEnvironment omits or clears it', () async {
      envReply = const <String, Object?>{
        'isTelevisionUiMode': true,
        'hasLeanbackFeature': true,
        'hasTouchscreen': false,
        'isDevBuild': false,
      };
      await TvPlatform.initialize();
      expect(TvPlatform.isDevBuild, isFalse);
      expect(TvPlatform.isTv, isTrue);
    });
  });

  group('TvPlatform.applyDevDefaults', () {
    late Directory tempDir;
    late Account savedHeartbeat;
    late bool savedAnonymity;

    LoginAccount makeDummyAccount({Set<AccountType>? type}) => LoginAccount(
      BiliCookieJar.fromJson(<String, String>{
        'DedeUserID': '123',
        'bili_jct': 'csrf',
      }),
      'access-key',
      'refresh-token',
      type,
    );

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp(
        'pili_dev_incognito_test_',
      );
      Hive.init(tempDir.path);
      GStorage.regAdapter();
      Accounts.account = await Hive.openBox<LoginAccount>('account');
    });

    tearDownAll(() async {
      await Accounts.account.close();
      await Hive.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    setUp(() {
      savedHeartbeat = Accounts.accountMode[AccountType.heartbeat.index];
      savedAnonymity = MineController.anonymity.value;
    });

    tearDown(() async {
      Accounts.accountMode[AccountType.heartbeat.index] = savedHeartbeat;
      MineController.anonymity.value = savedAnonymity;
      TvPlatform.setDevBuildForTesting(false);
      await Accounts.account.clear();
    });

    test('does nothing when isDevBuild is false (release build)', () {
      final dummy = makeDummyAccount();
      Accounts.accountMode[AccountType.heartbeat.index] = dummy;
      MineController.anonymity.value = false;
      TvPlatform.setDevBuildForTesting(false);
      bool activated = false;

      TvPlatform.applyDevDefaults(
        signedInForTest: true,
        onActivate: (_) => activated = true,
      );

      expect(Accounts.accountMode[AccountType.heartbeat.index], same(dummy));
      expect(MineController.anonymity.value, isFalse);
      expect(activated, isFalse);
    });

    test('does nothing when isDevBuild is true and signedInForTest is false', () {
      final dummy = makeDummyAccount();
      Accounts.accountMode[AccountType.heartbeat.index] = dummy;
      MineController.anonymity.value = false;
      TvPlatform.setDevBuildForTesting(true);
      bool activated = false;

      TvPlatform.applyDevDefaults(
        signedInForTest: false,
        onActivate: (_) => activated = true,
      );

      expect(Accounts.accountMode[AccountType.heartbeat.index], same(dummy));
      expect(MineController.anonymity.value, isFalse);
      expect(activated, isFalse);
    });

    test(
      'sets in-memory AnonymousAccount and anonymity without touching Hive when dev build is signed in',
      () {
        final dummy = makeDummyAccount(
          type: <AccountType>{AccountType.main, AccountType.heartbeat},
        );
        Accounts.accountMode[AccountType.heartbeat.index] = dummy;
        MineController.anonymity.value = false;
        TvPlatform.setDevBuildForTesting(true);

        TvPlatform.applyDevDefaults(
          signedInForTest: true,
          onActivate: (_) {},
        );

        expect(
          Accounts.accountMode[AccountType.heartbeat.index],
          isA<AnonymousAccount>(),
        );
        expect(MineController.anonymity.value, isTrue);
        expect(dummy.type, contains(AccountType.heartbeat));
        expect(Accounts.account.isEmpty, isTrue);
      },
    );
  });

  group('leaving and restarting the app on a TV', () {
    const MethodChannel channel = MethodChannel('com.example.piliplus/tv');
    late List<String> calls;
    bool reply = true;

    setUp(() {
      calls = <String>[];
      reply = true;
      TvPlatform.setTvModeForTesting(true);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            calls.add(call.method);
            return reply;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      TvPlatform.setTvModeForTesting(false);
    });

    Future<void> pumpApp(WidgetTester tester, {Widget? home}) async {
      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, child) => TvNavigation(child: child!),
          home: home ?? const Scaffold(body: SizedBox.expand()),
        ),
      );
      await tester.pumpAndSettle();
    }

    bool focusOn(Key key) {
      final BuildContext? focus = FocusManager.instance.primaryFocus?.context;
      if (focus == null) return false;
      return find
          .descendant(
            of: find.byKey(key),
            matching: find.byElementPredicate((e) => identical(e, focus)),
            matchRoot: true,
          )
          .evaluate()
          .isNotEmpty;
    }

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      if (key == LogicalKeyboardKey.goBack) {
        // The TV sends Back as the system's back button.
        await tester.binding.handlePopRoute();
      } else {
        await tester.sendKeyEvent(key);
      }
      await tester.pumpAndSettle();
    }

    testWidgets('off a TV, the home tab\'s Back is upstream\'s', (
      tester,
    ) async {
      TvPlatform.setTvModeForTesting(false);
      await pumpApp(tester);
      expect(TvAppExit.handleHomeBack(), isFalse);
      await tester.pumpAndSettle();
      expect(find.byKey(TvAppExit.exitDialogKey), findsNothing);
    });

    testWidgets('Back on the home tab asks first, with focus on 返回桌面, '
        'which leaves the app running', (tester) async {
      await pumpApp(tester);
      expect(TvAppExit.handleHomeBack(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byKey(TvAppExit.exitDialogKey), findsOneWidget);
      expect(focusOn(TvAppExit.desktopKey), isTrue);

      // A second Back while it's open doesn't stack another dialog.
      expect(TvAppExit.handleHomeBack(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byKey(TvAppExit.exitDialogKey), findsOneWidget);

      await press(tester, LogicalKeyboardKey.select);
      expect(find.byKey(TvAppExit.exitDialogKey), findsNothing);
      expect(calls, <String>['goHome']);
    });

    testWidgets('Back in the dialog closes it and does nothing else; '
        '退出应用 ends the app', (tester) async {
      await pumpApp(tester);
      TvAppExit.handleHomeBack();
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.goBack);
      expect(find.byKey(TvAppExit.exitDialogKey), findsNothing);
      expect(calls, isEmpty);

      TvAppExit.handleHomeBack();
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(focusOn(TvAppExit.exitKey), isTrue);
      await press(tester, LogicalKeyboardKey.select);
      expect(calls, <String>['exitApp']);

      // If Android can't end it (no activity), the dialog just closes.
      reply = false;
      calls.clear();
      TvAppExit.handleHomeBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvAppExit.exitKey));
      await tester.pumpAndSettle();
      expect(calls, <String>['exitApp']);
      expect(find.byKey(TvAppExit.exitDialogKey), findsNothing);
    });

    testWidgets('重启应用 asks first, with focus on 取消', (tester) async {
      await pumpApp(
        tester,
        home: Scaffold(
          body: Builder(
            builder: (context) => ListView(
              children: [TvAppExit.restartTile(context)],
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(TvAppExit.restartTileKey));
      await tester.pumpAndSettle();
      expect(find.byKey(TvAppExit.restartDialogKey), findsOneWidget);
      expect(focusOn(TvAppExit.restartCancelKey), isTrue);
      await press(tester, LogicalKeyboardKey.select);
      expect(find.byKey(TvAppExit.restartDialogKey), findsNothing);
      expect(calls, isEmpty);

      await tester.tap(find.byKey(TvAppExit.restartTileKey));
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(focusOn(TvAppExit.restartConfirmKey), isTrue);
      await press(tester, LogicalKeyboardKey.select);
      expect(calls, <String>['restartApp']);
    });
  });

  group('TvFocusTraversalPolicy & TvNavigation', () {
    setUp(() {
      TvPlatform.setTvModeForTesting(true);
    });

    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    testWidgets('navigates 2D grid accurately with D-pad arrow keys', (
      tester,
    ) async {
      final nodes = List.generate(
        4,
        (i) => FocusNode(debugLabel: 'card_$i'),
      );
      addTearDown(() {
        for (final node in nodes) {
          node.dispose();
        }
      });

      await tester.pumpWidget(
        MaterialApp(
          home: TvNavigation(
            child: Scaffold(
              body: Column(
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 200,
                        height: 100,
                        child: ElevatedButton(
                          focusNode: nodes[0],
                          autofocus: true,
                          onPressed: () {},
                          child: const Text('TopLeft'),
                        ),
                      ),
                      const SizedBox(width: 24),
                      SizedBox(
                        width: 200,
                        height: 100,
                        child: ElevatedButton(
                          focusNode: nodes[1],
                          onPressed: () {},
                          child: const Text('TopRight'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      SizedBox(
                        width: 200,
                        height: 100,
                        child: ElevatedButton(
                          focusNode: nodes[2],
                          onPressed: () {},
                          child: const Text('BottomLeft'),
                        ),
                      ),
                      const SizedBox(width: 24),
                      SizedBox(
                        width: 200,
                        height: 100,
                        child: ElevatedButton(
                          focusNode: nodes[3],
                          onPressed: () {},
                          child: const Text('BottomRight'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(nodes[0].hasPrimaryFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(nodes[1].hasPrimaryFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(nodes[3].hasPrimaryFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(nodes[2].hasPrimaryFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(nodes[0].hasPrimaryFocus, isTrue);
    });

    testWidgets(
      'skips zero-height collapsed subtrees and overlaid micro-buttons (<=36x36)',
      (tester) async {
        final firstNode = FocusNode(debugLabel: 'first');
        final collapsedNode = FocusNode(debugLabel: 'collapsed');
        final microNode = FocusNode(debugLabel: 'micro');
        final targetNode = FocusNode(debugLabel: 'target');
        addTearDown(() {
          firstNode.dispose();
          collapsedNode.dispose();
          microNode.dispose();
          targetNode.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 200,
                      height: 60,
                      child: ElevatedButton(
                        focusNode: firstNode,
                        autofocus: true,
                        onPressed: () {},
                        child: const Text('First'),
                      ),
                    ),
                    // Zero-height collapsed container simulating AnimatedHeight(0)
                    ClipRect(
                      child: SizedBox(
                        width: 200,
                        height: 0,
                        child: OverflowBox(
                          maxHeight: 60,
                          child: ElevatedButton(
                            focusNode: collapsedNode,
                            onPressed: () {},
                            child: const Text('Collapsed'),
                          ),
                        ),
                      ),
                    ),
                    // Primary card with an overlaid 28x28 micro button (VideoPopupMenu pattern)
                    SizedBox(
                      width: 200,
                      height: 80,
                      child: InkWell(
                        focusNode: targetNode,
                        onTap: () {},
                        child: Stack(
                          children: [
                            const Center(child: Text('Target')),
                            Positioned(
                              right: 4,
                              bottom: 4,
                              width: 28,
                              height: 28,
                              child: Focus(
                                focusNode: microNode,
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(firstNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        expect(collapsedNode.hasPrimaryFocus, isFalse);
        expect(microNode.hasPrimaryFocus, isFalse);
        expect(targetNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'skips SlideTransition controls clipped out by an ancestor ClipRect (AppBarAni split-screen pattern)',
      (tester) async {
        final topQuickNode = FocusNode(debugLabel: 'quick_strip');
        final clippedBottomBarNode = FocusNode(
          debugLabel: 'clipped_bottom_bar',
        );
        final belowPlayerBtnNode = FocusNode(debugLabel: 'below_player_btn');
        addTearDown(() {
          topQuickNode.dispose();
          clippedBottomBarNode.dispose();
          belowPlayerBtnNode.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Split-screen player box clipped at height 240 (inside 600px screen)
                    ClipRect(
                      child: SizedBox(
                        width: 400,
                        height: 240,
                        child: Stack(
                          children: [
                            Positioned(
                              top: 8,
                              left: 8,
                              width: 140,
                              height: 44,
                              child: ElevatedButton(
                                focusNode: topQuickNode,
                                autofocus: true,
                                onPressed: () {},
                                child: const Text('QuickFullscreen'),
                              ),
                            ),
                            // Bottom control bar translated down by Offset(0, 1.2)
                            // so its global rect is still within the 600px screen
                            // (y = 240..288) but outside the 240px player ClipRect.
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 48,
                              child: FractionalTranslation(
                                translation: const Offset(0, 1.2),
                                child: ElevatedButton(
                                  focusNode: clippedBottomBarNode,
                                  onPressed: () {},
                                  child: const Text('HiddenPlayerBottomBtn'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 200,
                      height: 52,
                      child: ElevatedButton(
                        focusNode: belowPlayerBtnNode,
                        onPressed: () {},
                        child: const Text('LikeActionItem'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(topQuickNode.hasPrimaryFocus, isTrue);

        // Pressing Down skips clippedBottomBarNode and lands on belowPlayerBtnNode.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        expect(clippedBottomBarNode.hasPrimaryFocus, isFalse);
        expect(belowPlayerBtnNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'patched GestureDetector receives D-pad focus and activates onTap & onLongPress',
      (tester) async {
        int tapCount = 0;
        int longPressCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Center(
                  child: GestureDetector(
                    onTap: () => tapCount++,
                    onLongPress: () => longPressCount++,
                    child: const SizedBox(
                      width: 180,
                      height: 64,
                      child: Center(child: Text('GestureCard')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Trigger initial focus discovery via D-pad arrow key.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        // Activate onTap via LogicalKeyboardKey.select.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(tapCount, 1);

        // Activate onLongPress by holding Select for kLongPressTimeout
        // (M19.12, V11): once, and without the tap.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(kLongPressTimeout);
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(longPressCount, 1);
        expect(tapCount, 1);
      },
    );

    testWidgets(
      'patched RadioGroup allows D-pad arrow navigation to unselected options',
      (tester) async {
        int selectedValue = 1;

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    return RadioGroup<int>(
                      groupValue: selectedValue,
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => selectedValue = v);
                        }
                      },
                      child: const Column(
                        children: [
                          RadioListTile<int>(
                            value: 1,
                            title: Text('Option 1'),
                            autofocus: true,
                          ),
                          RadioListTile<int>(
                            value: 2,
                            title: Text('Option 2'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Navigate down from selected Option 1 to unselected Option 2.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(selectedValue, 1);

        // Select Option 2 via D-pad Enter.
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(selectedValue, 2);
      },
    );

    testWidgets(
      'patched InkWell with onTapDown/onTapUp (ActionItem pattern) responds to D-pad Select',
      (tester) async {
        int downCount = 0;
        int upCount = 0;
        final focusNode = FocusNode(debugLabel: 'action_item');
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 160,
                    height: 60,
                    child: InkWell(
                      focusNode: focusNode,
                      autofocus: true,
                      onTapDown: (_) => downCount++,
                      onTapUp: (_) => upCount++,
                      child: const Center(child: Text('TripleLikeBtn')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(focusNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(downCount, 1);

        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(upCount, 1);
      },
    );

    testWidgets(
      'TvNavigationObserver restores previous route focus after popping dialog/page',
      (tester) async {
        final firstBtnNode = FocusNode(debugLabel: 'btn_1');
        final secondBtnNode = FocusNode(debugLabel: 'btn_2');
        addTearDown(() {
          firstBtnNode.dispose();
          secondBtnNode.dispose();
        });

        final observer = TvNavigationObserver();

        await tester.pumpWidget(
          MaterialApp(
            navigatorObservers: [observer],
            home: TvNavigation(
              child: Builder(
                builder: (context) => Scaffold(
                  body: Column(
                    children: [
                      SizedBox(
                        width: 200,
                        height: 60,
                        child: ElevatedButton(
                          focusNode: firstBtnNode,
                          autofocus: true,
                          onPressed: () {},
                          child: const Text('FirstBtn'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 200,
                        height: 60,
                        child: ElevatedButton(
                          focusNode: secondBtnNode,
                          onPressed: () {
                            Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (pageContext) => Scaffold(
                                  body: Center(
                                    child: ElevatedButton(
                                      autofocus: true,
                                      onPressed: () =>
                                          Navigator.of(pageContext).pop(),
                                      child: const Text('PopRoute'),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                          child: const Text('SecondBtn'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Move focus to secondBtnNode and activate it to push a new route.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(secondBtnNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text('PopRoute'), findsOneWidget);

        // Pop the second route and verify focus returns to secondBtnNode.
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(secondBtnNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'soft-keyboard gate stays locked on directional focus and unlocks only on explicit Select/Enter',
      (tester) async {
        final topBtnNode = FocusNode(debugLabel: 'top_btn');
        final textFieldNode = FocusNode(debugLabel: 'search_input');
        addTearDown(() {
          topBtnNode.dispose();
          textFieldNode.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Column(
                  children: [
                    SizedBox(
                      width: 240,
                      height: 56,
                      child: ElevatedButton(
                        focusNode: topBtnNode,
                        autofocus: true,
                        onPressed: () {},
                        child: const Text('TopBtn'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 240,
                      height: 56,
                      child: TextField(
                        focusNode: textFieldNode,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(topBtnNode.hasPrimaryFocus, isTrue);
        expect(TvPlatform.isSoftKeyboardAllowed, isFalse);

        // Directional D-pad Down moves focus onto TextField without unlocking soft keyboard.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(textFieldNode.hasPrimaryFocus, isTrue);
        expect(TvPlatform.isSoftKeyboardAllowed, isFalse);

        // Explicit Select press unlocks the soft keyboard for the focused TextField.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(TvPlatform.isSoftKeyboardAllowed, isTrue);

        // Moving focus back up to TopBtn automatically re-arms the soft-keyboard gate.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(topBtnNode.hasPrimaryFocus, isTrue);
        expect(TvPlatform.isSoftKeyboardAllowed, isFalse);
      },
    );

    testWidgets(
      'Select on upstream\'s RichTextField (回复, 发评论, 发弹幕) unlocks the '
      'gate and asks for the keyboard (F1, M19.3)',
      (tester) async {
        final topBtnNode = FocusNode(debugLabel: 'top_btn');
        final replyNode = FocusNode(debugLabel: 'reply_input');
        final controller = RichTextEditingController();
        addTearDown(() {
          topBtnNode.dispose();
          replyNode.dispose();
          controller.dispose();
        });
        final List<String> textInput = [];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.textInput,
          (call) async {
            textInput.add(call.method);
            return null;
          },
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('com.example.piliplus/tv'),
          (call) async => true,
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger
            ..setMockMethodCallHandler(SystemChannels.textInput, null)
            ..setMockMethodCallHandler(
              const MethodChannel('com.example.piliplus/tv'),
              null,
            );
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Column(
                  children: [
                    SizedBox(
                      width: 240,
                      height: 56,
                      child: ElevatedButton(
                        focusNode: topBtnNode,
                        autofocus: true,
                        onPressed: () {},
                        child: const Text('TopBtn'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 240,
                      height: 56,
                      child: RichTextField(
                        controller: controller,
                        focusNode: replyNode,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(replyNode.hasPrimaryFocus, isTrue);
        expect(TvPlatform.isFocusedOnEditableText(), isTrue);
        expect(TvPlatform.isSoftKeyboardAllowed, isFalse);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(TvPlatform.isSoftKeyboardAllowed, isTrue);
        // The bridge's showSoftKeyboard goes out on Android only.
        expect(
          textInput,
          containsAll(['TextInput.updateConfig', 'TextInput.show']),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(topBtnNode.hasPrimaryFocus, isTrue);
        expect(TvPlatform.isSoftKeyboardAllowed, isFalse);
      },
    );

    testWidgets(
      'a text box that a Select opens shows the keyboard at once; one reached '
      'with the D-pad, or opened later, waits for its own Select (M19.3)',
      (tester) async {
        final replyBtn = FocusNode(debugLabel: 'reply_btn');
        final otherBtn = FocusNode(debugLabel: 'other_btn');
        final controller = RichTextEditingController();
        final navKey = GlobalKey<NavigatorState>();
        addTearDown(() {
          replyBtn.dispose();
          otherBtn.dispose();
          controller.dispose();
        });
        final List<String> textInput = [];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.textInput,
          (call) async {
            textInput.add(call.method);
            return null;
          },
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('com.example.piliplus/tv'),
          (call) async => true,
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger
            ..setMockMethodCallHandler(SystemChannels.textInput, null)
            ..setMockMethodCallHandler(
              const MethodChannel('com.example.piliplus/tv'),
              null,
            );
        });

        // A box whose field takes focus as it opens, as upstream's reply box
        // and 发弹幕's sheet do.
        void openBox() => navKey.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: Column(
                children: [
                  SizedBox(
                    width: 240,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {},
                      child: const Text('发送'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 240,
                    height: 56,
                    child: RichTextField(
                      controller: controller,
                      autofocus: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navKey,
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Column(
                children: [
                  SizedBox(
                    width: 240,
                    height: 56,
                    child: ElevatedButton(
                      focusNode: replyBtn,
                      autofocus: true,
                      onPressed: openBox,
                      child: const Text('回复'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 240,
                    height: 56,
                    child: ElevatedButton(
                      focusNode: otherBtn,
                      onPressed: () {},
                      child: const Text('其他'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(replyBtn.hasPrimaryFocus, isTrue);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(TvPlatform.isFocusedOnEditableText(), isTrue);
        expect(TvPlatform.isSoftKeyboardAllowed, isTrue);
        expect(textInput, contains('TextInput.show'));

        // Up to 发送 and back with the D-pad: locked until its own Select.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(TvPlatform.isFocusedOnEditableText(), isFalse);
        expect(TvPlatform.isSoftKeyboardAllowed, isFalse);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(TvPlatform.isFocusedOnEditableText(), isTrue);
        expect(TvPlatform.isSoftKeyboardAllowed, isFalse);

        // A box that opens long after a Select isn't that Select's.
        navKey.currentState!.pop();
        await tester.pumpAndSettle();
        otherBtn.requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump(
          TvPlatform.selectOpensKeyboardWindow + const Duration(seconds: 1),
        );
        openBox();
        await tester.pumpAndSettle();
        expect(TvPlatform.isFocusedOnEditableText(), isTrue);
        expect(TvPlatform.isSoftKeyboardAllowed, isFalse);
      },
    );

    testWidgets(
      'exits scrollable list at bottom boundary to reach footer action buttons',
      (tester) async {
        final item0Node = FocusNode(debugLabel: 'item_0');
        final item1Node = FocusNode(debugLabel: 'item_1');
        final confirmNode = FocusNode(debugLabel: 'confirm_btn');
        addTearDown(() {
          item0Node.dispose();
          item1Node.dispose();
          confirmNode.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 320,
                    height: 260,
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView(
                            children: [
                              ListTile(
                                focusNode: item0Node,
                                autofocus: true,
                                title: const Text('Item 0'),
                                onTap: () {},
                              ),
                              ListTile(
                                focusNode: item1Node,
                                title: const Text('Item 1'),
                                onTap: () {},
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 320,
                          height: 52,
                          child: ElevatedButton(
                            focusNode: confirmNode,
                            onPressed: () {},
                            child: const Text('Confirm'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(item0Node.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(item1Node.hasPrimaryFocus, isTrue);

        // Pressing Down at the bottom of the ListView exits to Confirm instead of wrapping.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(confirmNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'scrolls full-screen ListView down past bottom viewport edge through cacheExtent items',
      (tester) async {
        final nodes = List<FocusNode>.generate(
          12,
          (i) => FocusNode(debugLabel: 'setting_item_$i'),
        );
        addTearDown(() {
          for (final n in nodes) {
            n.dispose();
          }
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: ListView.builder(
                  itemCount: nodes.length,
                  itemBuilder: (context, index) => SizedBox(
                    height: 100,
                    child: ListTile(
                      focusNode: nodes[index],
                      autofocus: index == 0,
                      title: Text('Setting $index'),
                      onTap: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(nodes[0].hasPrimaryFocus, isTrue);

        for (int i = 1; i < nodes.length; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(
            nodes[i].hasPrimaryFocus,
            isTrue,
            reason: 'Expected focus to advance and scroll to Setting $i',
          );
        }
      },
    );

    testWidgets(
      'focus ring updates do not rebuild TvNavigation child subtree across D-pad moves',
      (tester) async {
        final nodes = List<FocusNode>.generate(
          8,
          (i) => FocusNode(debugLabel: 'perf_item_$i'),
        );
        addTearDown(() {
          for (final n in nodes) {
            n.dispose();
          }
        });

        int childBuildCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Builder(
                builder: (context) {
                  childBuildCount++;
                  return Scaffold(
                    body: ListView.builder(
                      itemCount: nodes.length,
                      itemBuilder: (context, index) => SizedBox(
                        height: 96,
                        child: ListTile(
                          focusNode: nodes[index],
                          autofocus: index == 0,
                          title: Text('Perf Item $index'),
                          onTap: () {},
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(nodes[0].hasPrimaryFocus, isTrue);
        expect(childBuildCount, 1);

        for (int i = 1; i < nodes.length; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(nodes[i].hasPrimaryFocus, isTrue);
        }

        for (int i = nodes.length - 2; i >= 0; i--) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          expect(nodes[i].hasPrimaryFocus, isTrue);
        }

        // Shifting the focused item's position via scroll offset without
        // changing primaryFocus must synchronize the focus ring overlay rect
        // via _syncFocusRectAfterLayout without rebuilding TvNavigation.child.
        final Rect ringBeforeScroll = _ringRect(tester)!;
        final ScrollableState scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable),
        );
        final double topBeforeScroll = tester
            .getRect(
              find.byWidgetPredicate(
                (w) => w is ListTile && w.focusNode == nodes[0],
              ),
            )
            .top;
        scrollable.position.jumpTo(24.0);
        await tester.pumpAndSettle();
        final double topAfterScroll = tester
            .getRect(
              find.byWidgetPredicate(
                (w) => w is ListTile && w.focusNode == nodes[0],
              ),
            )
            .top;
        expect(topAfterScroll, closeTo(topBeforeScroll - 24.0, 0.5));
        expect(
          _ringRect(tester)!.top,
          closeTo(ringBeforeScroll.top - 24.0, 0.5),
        );

        // Moving focus and updating the focus ring overlay must never rebuild
        // TvNavigation's child widget subtree.
        expect(childBuildCount, 1);
      },
    );

    testWidgets(
      'preserves same-frame discrete KeyDownEvents while gating KeyRepeatEvents to one step per frame and 45ms interval',
      (tester) async {
        final nodes = List<FocusNode>.generate(
          30,
          (i) => FocusNode(debugLabel: 'burst_item_$i'),
        );
        addTearDown(() {
          for (final n in nodes) {
            n.dispose();
          }
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: ListView.builder(
                  itemCount: nodes.length,
                  itemBuilder: (context, index) => SizedBox(
                    height: 88,
                    child: ListTile(
                      focusNode: nodes[index],
                      autofocus: index == 0,
                      title: Text('Burst Item $index'),
                      onTap: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(nodes[0].hasPrimaryFocus, isTrue);

        // 1. Two discrete directional KeyDownEvents within the same frame (before
        // pump) must both be processed (0 -> 1 -> 2), never swallowed.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 50));
        expect(nodes[2].hasPrimaryFocus, isTrue);

        // 2. Simulate 5 seconds of idle screen time (no frames scheduled) before
        // pressing and holding arrowDown. The KeyDownEvent fires at +5000ms
        // while currentSystemFrameTimeStamp is still at the pre-idle frame,
        // and a same-frame KeyRepeatEvent + sub-45ms KeyRepeatEvent must be
        // gated so focus only steps once (2 -> 3).
        await tester.pump(const Duration(seconds: 5));
        await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 10));
        expect(nodes[3].hasPrimaryFocus, isTrue);

        // Sub-45ms repeat (at +10ms since KeyDown) is throttled.
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 10));
        expect(nodes[3].hasPrimaryFocus, isTrue);

        // Advance past 45ms total since KeyDown and stream 14 paced repeats.
        await tester.pump(const Duration(milliseconds: 40));
        for (int step = 4; step <= 17; step++) {
          await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump(const Duration(milliseconds: 50));
          expect(
            nodes[step].hasPrimaryFocus,
            isTrue,
            reason: 'Expected paced KeyRepeatEvent to land on Burst Item $step',
          );
        }
        await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(nodes[17].hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'processes rapid diagonal and boundary discrete D-pad presses while gating same-frame repeat bursts across lazy GridView.builder rows',
      (tester) async {
        final nodes = List<FocusNode>.generate(
          24,
          (i) => FocusNode(debugLabel: 'grid_item_$i'),
        );
        addTearDown(() {
          for (final n in nodes) {
            n.dispose();
          }
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: SizedBox(
                  width: 600,
                  height: 300,
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisExtent: 120,
                        ),
                    itemCount: nodes.length,
                    itemBuilder: (context, index) => InkWell(
                      focusNode: nodes[index],
                      autofocus: index == 0,
                      onTap: () {},
                      child: Center(child: Text('Grid $index')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(nodes[0].hasPrimaryFocus, isTrue);

        // Same-frame discrete diagonal presses (Down + Right before pump) must
        // execute both discrete steps (0 -> 3 -> 4) without dropping the second key.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump(const Duration(milliseconds: 50));
        expect(nodes[4].hasPrimaryFocus, isTrue);

        // Move across the row to the right boundary (4 -> 5).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump(const Duration(milliseconds: 50));
        expect(nodes[5].hasPrimaryFocus, isTrue);

        // Pressing Right at the right boundary is a no-op, so a subsequent
        // Down steps cleanly to the next row (8).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 50));
        expect(nodes[8].hasPrimaryFocus, isTrue);

        // Step down through remaining lazy rows to the bottom-right item (23).
        for (int row = 3; row < 8; row++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(
            nodes[row * 3 + 2].hasPrimaryFocus,
            isTrue,
            reason:
                'Expected focus to reach row $row col 2 (item ${row * 3 + 2})',
          );
        }
      },
    );

    testWidgets(
      'bounds directional candidate traversal latency under large element tree (100+ focusable items)',
      (tester) async {
        // Build 120 focusable items arranged in a 10-column grid (12 rows x 10 cols).
        final nodes = List<FocusNode>.generate(
          120,
          (i) => FocusNode(debugLabel: 'bench_item_$i'),
        );
        addTearDown(() {
          for (final n in nodes) {
            n.dispose();
          }
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: SizedBox(
                  width: 1000,
                  height: 1200,
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 10,
                          mainAxisExtent: 80,
                        ),
                    itemCount: nodes.length,
                    itemBuilder: (context, index) => SizedBox(
                      width: 90,
                      height: 70,
                      child: ElevatedButton(
                        focusNode: nodes[index],
                        autofocus: index == 0,
                        onPressed: () {},
                        child: Text('$index'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(nodes[0].hasPrimaryFocus, isTrue);

        // Step through 11 rows down (0 -> 10 -> 20 -> ... -> 110)
        // and 9 columns right (110 -> 111 -> ... -> 119)
        final stopwatch = Stopwatch()..start();
        const int stepsDown = 11;
        const int stepsRight = 9;

        for (int i = 1; i <= stepsDown; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump(const Duration(milliseconds: 50));
          expect(
            nodes[i * 10].hasPrimaryFocus,
            isTrue,
            reason: 'Step down $i expected node index ${i * 10}',
          );
        }

        for (int j = 1; j <= stepsRight; j++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pump(const Duration(milliseconds: 50));
          expect(
            nodes[110 + j].hasPrimaryFocus,
            isTrue,
            reason: 'Step right $j expected node index ${110 + j}',
          );
        }

        stopwatch.stop();
        const int totalSteps = stepsDown + stepsRight;
        final double meanLatencyMs = stopwatch.elapsedMilliseconds / totalSteps;

        // Verify destination focus and authentic bounded traversal latency (< 50ms / step).
        expect(nodes[119].hasPrimaryFocus, isTrue);
        expect(
          meanLatencyMs,
          lessThan(50.0),
          reason:
              'Mean traversal step latency must be bounded below 50ms (measured: ${meanLatencyMs.toStringAsFixed(2)}ms/step)',
        );
      },
    );

    testWidgets(
      'evaluates localToGlobal and RenderBox geometry strictly single-pass per traversal step',
      (tester) async {
        final nodes = List<FocusNode>.generate(
          16,
          (i) => FocusNode(debugLabel: 'single_pass_node_$i'),
        );
        final boxes = <_CallCountingRenderBox>[];
        addTearDown(() {
          for (final n in nodes) {
            n.dispose();
          }
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: SizedBox(
                  width: 400,
                  height: 400,
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisExtent: 80,
                        ),
                    itemCount: nodes.length,
                    itemBuilder: (context, index) => Focus(
                      focusNode: nodes[index],
                      autofocus: index == 0,
                      child: _CallCountingWidget(
                        onRenderBoxCreated: boxes.add,
                        child: Container(
                          width: 80,
                          height: 70,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(nodes[0].hasPrimaryFocus, isTrue);
        expect(boxes.length, 16);

        // Reset call counters after initial layout and settle.
        for (final box in boxes) {
          box.localToGlobalCalls = 0;
        }

        // Execute exactly one directional traversal step (0 -> 4)
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 50));
        expect(nodes[4].hasPrimaryFocus, isTrue);

        // Verify that for EVERY candidate in the tree, localToGlobal was evaluated
        // strictly single-pass (at most 1 call per node during the step, memoized via _TvTraversalCache).
        for (int i = 0; i < boxes.length; i++) {
          expect(
            boxes[i].localToGlobalCalls,
            lessThanOrEqualTo(1),
            reason:
                'Box $i called localToGlobal ${boxes[i].localToGlobalCalls} times (expected <= 1)',
          );
        }
      },
    );

    testWidgets(
      'ensures zero child widget rebuilds during spatial navigation and focus rect sync',
      (tester) async {
        final nodes = List<FocusNode>.generate(
          6,
          (i) => FocusNode(debugLabel: 'rebuild_node_$i'),
        );
        final itemBuildCounts = List<int>.filled(nodes.length, 0);
        addTearDown(() {
          for (final n in nodes) {
            n.dispose();
          }
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Row(
                  children: [
                    for (int i = 0; i < nodes.length; i++)
                      Builder(
                        builder: (context) {
                          itemBuildCounts[i]++;
                          return SizedBox(
                            width: 100,
                            height: 60,
                            child: ElevatedButton(
                              focusNode: nodes[i],
                              autofocus: i == 0,
                              onPressed: () {},
                              child: Text('Item $i'),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(nodes[0].hasPrimaryFocus, isTrue);

        // All items have been built exactly once initially.
        for (int i = 0; i < nodes.length; i++) {
          expect(itemBuildCounts[i], 1);
        }

        // Move focus across 4 items (0 -> 1 -> 2 -> 3 -> 4).
        for (int step = 1; step <= 4; step++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
          expect(nodes[step].hasPrimaryFocus, isTrue);
        }

        // ElevatedButton without custom Focus/State builders does not rebuild
        // sibling items or child widgets on focus change. All build counts remain 1.
        for (int i = 0; i < nodes.length; i++) {
          expect(
            itemBuildCounts[i],
            1,
            reason:
                'Item $i rebuilt unnecessarily (count=${itemBuildCounts[i]})',
          );
        }
      },
    );

    testWidgets(
      '_syncFocusRectAfterLayout skips post-frame callbacks and repaints when focused node is stationary',
      (tester) async {
        final node = FocusNode(debugLabel: 'stationary_node');
        addTearDown(node.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 200,
                    height: 80,
                    child: ElevatedButton(
                      focusNode: node,
                      autofocus: true,
                      onPressed: () {},
                      child: const Text('Stationary'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(node.hasPrimaryFocus, isTrue);

        // Idle frames where the focused node has not moved, scrolled, or
        // changed size.
        await _expectStillRing(tester);
      },
    );

    testWidgets(
      'focus ring CustomPainter repaints immediately when focus rect updates without extra frame delay',
      (tester) async {
        final nodes = [
          FocusNode(debugLabel: 'fast_node_0'),
          FocusNode(debugLabel: 'fast_node_1'),
        ];
        addTearDown(() {
          for (final n in nodes) {
            n.dispose();
          }
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Column(
                  children: [
                    SizedBox(
                      width: 200,
                      height: 80,
                      child: ElevatedButton(
                        focusNode: nodes[0],
                        autofocus: true,
                        onPressed: () {},
                        child: const Text('Node 0'),
                      ),
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: 200,
                      height: 80,
                      child: ElevatedButton(
                        focusNode: nodes[1],
                        onPressed: () {},
                        child: const Text('Node 1'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(nodes[0].hasPrimaryFocus, isTrue);

        final Finder ringFinder = find
            .descendant(
              of: find.byType(TvNavigation),
              matching: find.byType(CustomPaint),
            )
            .last;
        final RenderCustomPaint renderObject =
            tester.renderObject(ringFinder) as RenderCustomPaint;

        // Render object has finished painting the settled frame.
        expect(renderObject.debugNeedsPaint, isFalse);

        final CustomPainter painterBefore = tester
            .widget<CustomPaint>(ringFinder)
            .painter!;
        final Rect? rectBefore = (painterBefore as dynamic).rect as Rect?;
        expect(
          rectBefore,
          tester.getRect(find.widgetWithText(ElevatedButton, 'Node 0')),
        );

        // Move focus down to nodes[1].
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        expect(renderObject.debugNeedsPaint, isTrue);
        await tester.pumpAndSettle();
        expect(nodes[1].hasPrimaryFocus, isTrue);

        final CustomPainter painterAfter = tester
            .widget<CustomPaint>(ringFinder)
            .painter!;
        // The same painter: it listens to the rect, and nothing rebuilds.
        expect(painterAfter, same(painterBefore));
        final Rect? rectAfter = (painterAfter as dynamic).rect as Rect?;
        final Rect expectedRect1 = tester.getRect(
          find.widgetWithText(ElevatedButton, 'Node 1'),
        );

        // Authentically verify that focus ring painter repainted and updated its rect
        // to match the newly focused node geometry.
        expect(rectAfter, expectedRect1);
        expect(rectAfter, isNot(equals(rectBefore)));
        expect(renderObject.debugNeedsPaint, isFalse);
        expect(
          renderObject,
          paints..rrect(
            rrect: RRect.fromRectAndRadius(
              expectedRect1.inflate(2),
              const Radius.circular(12),
            ),
          ),
        );
      },
    );

    testWidgets(
      'MyApp._builder MediaQuery wrapping order preserves NavigationMode.directional across routes and showDialog',
      (tester) async {
        NavigationMode? routeNavigationMode;
        NavigationMode? dialogNavigationMode;
        TextScaler? routeTextScaler;
        TextScaler? dialogTextScaler;

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) {
              // Mirrors MyApp._builder in lib/main.dart at HEAD: MediaQuery
              // wraps child first, and TvNavigation wraps the resulting
              // MediaQuery at the tail of _builder without touching upstream's
              // uiScale if/else block.
              final mediaQuery = MediaQuery.of(context);
              child = MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: TextScaler.noScaling,
                ),
                child: child!,
              );
              if (TvPlatform.isTv) {
                child = TvNavigation(child: child);
              }
              return child;
            },
            home: Builder(
              builder: (context) {
                routeNavigationMode = MediaQuery.navigationModeOf(context);
                routeTextScaler = MediaQuery.textScalerOf(context);
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      autofocus: true,
                      onPressed: () {
                        showDialog<void>(
                          context: context,
                          builder: (dialogContext) {
                            dialogNavigationMode = MediaQuery.navigationModeOf(
                              dialogContext,
                            );
                            dialogTextScaler = MediaQuery.textScalerOf(
                              dialogContext,
                            );
                            return AlertDialog(
                              title: const Text('Dialog'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: const Text('OK'),
                                ),
                              ],
                            );
                          },
                        );
                      },
                      child: const Text('Open Dialog'),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(routeNavigationMode, NavigationMode.directional);
        expect(routeTextScaler, TextScaler.noScaling);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(dialogNavigationMode, NavigationMode.directional);
        expect(dialogTextScaler, TextScaler.noScaling);
      },
    );

    testWidgets(
      'switchAccountDialog pattern (RadioGroup + RadioWidget / WrapRadioOptionsGroup) allows D-pad focus escape in single-option, multi-option, and Detailed (详细) states',
      (tester) async {
        Map<String, String> options = <String, String>{'0': '0'};
        final List<String> sectionTitles = <String>[
          '主站（推荐、搜索、个人动态等）',
          '番剧 / 影视',
          '直播',
          '心跳记录（观看历史）',
        ];
        List<String> selectedMids = List<String>.filled(
          sectionTitles.length,
          '0',
        );
        bool quickSelect = true;

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) {
              final mediaQuery = MediaQuery.of(context);
              child = MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: TextScaler.noScaling,
                ),
                child: child!,
              );
              return TvNavigation(child: child);
            },
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    autofocus: true,
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (dialogContext) => StatefulBuilder(
                          builder: (context, setState) => AlertDialog(
                            title: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text.rich(
                                  style: TextStyle(height: 1.5),
                                  TextSpan(
                                    children: [
                                      TextSpan(text: '选择账号'),
                                      TextSpan(
                                        text: '\n0代表匿名',
                                        style: TextStyle(fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                Builder(
                                  builder: (btnContext) => TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        quickSelect = !quickSelect;
                                      });
                                    },
                                    child: Text(quickSelect ? '详细' : '快速'),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: '登录',
                                  onPressed: () {},
                                  iconSize: 18,
                                  icon: const Icon(Icons.login_outlined),
                                ),
                              ],
                            ),
                            titlePadding: const EdgeInsets.only(
                              left: 22,
                              top: 16,
                              right: 22,
                              bottom: 3,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 5,
                            ),
                            actionsPadding: const EdgeInsets.only(
                              left: 16,
                              right: 16,
                              bottom: 10,
                            ),
                            content: SingleChildScrollView(
                              child: AnimatedSize(
                                curve: Curves.easeIn,
                                alignment: Alignment.topCenter,
                                duration: const Duration(milliseconds: 200),
                                child: quickSelect
                                    ? Builder(
                                        builder: (context) => RadioGroup<String>(
                                          groupValue: selectedMids[0],
                                          onChanged: (v) {
                                            if (v != null) {
                                              setState(() {
                                                selectedMids.fillRange(
                                                  0,
                                                  selectedMids.length,
                                                  v,
                                                );
                                              });
                                            }
                                          },
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: options.entries
                                                .map(
                                                  (
                                                    entry,
                                                  ) => RadioWidget<String>(
                                                    value: entry.key,
                                                    title: entry.value,
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    padding:
                                                        const EdgeInsets.only(
                                                          left: 12,
                                                          top: 2,
                                                          bottom: 2,
                                                        ),
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                        ),
                                      )
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: List<Widget>.generate(
                                          sectionTitles.length,
                                          (index) => Builder(
                                            builder: (context) =>
                                                RadioGroup<String>(
                                                  groupValue:
                                                      selectedMids[index],
                                                  onChanged: (v) {
                                                    if (v != null) {
                                                      setState(() {
                                                        selectedMids[index] = v;
                                                      });
                                                    }
                                                  },
                                                  child:
                                                      WrapRadioOptionsGroup<
                                                        String
                                                      >(
                                                        groupTitle:
                                                            sectionTitles[index],
                                                        options: options,
                                                      ),
                                                ),
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('取消'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('确定'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: const Text('切换账号'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        bool isFocusInside(Finder target) {
          final BuildContext? ctx = FocusManager.instance.primaryFocus?.context;
          if (ctx == null) return false;
          return find
              .ancestor(
                of: find.byElementPredicate((e) => e == ctx),
                matching: target,
                matchRoot: true,
              )
              .evaluate()
              .isNotEmpty;
        }

        // 1. Single-option state (logged-out: only '0').
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();

        final Finder detailBtn = find.widgetWithText(TextButton, '详细');
        final Finder quickBtn = find.widgetWithText(TextButton, '快速');
        final Finder loginBtn = find.byTooltip('登录');
        final Finder anonRadio = find.widgetWithText(
          RadioWidget<String>,
          '0',
        );
        final Finder cancelBtn = find.widgetWithText(TextButton, '取消');
        final Finder confirmBtn = find.widgetWithText(TextButton, '确定');

        // Initial focus lands on header button ('详细'), and Right/Left navigates to/from '登录'.
        expect(isFocusInside(detailBtn), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(isFocusInside(loginBtn), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(isFocusInside(detailBtn), isTrue);

        // Navigate down to '0' RadioWidget.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(isFocusInside(anonRadio), isTrue);

        // Press D-pad Down from single RadioWidget -> must escape to dialog actions ('取消' or '确定').
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          isFocusInside(cancelBtn) || isFocusInside(confirmBtn),
          isTrue,
          reason:
              'Expected D-pad Down from single RadioWidget to escape to 取消/确定',
        );

        // Verify horizontal traversal between '取消' and '确定'.
        if (isFocusInside(confirmBtn)) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
          await tester.pumpAndSettle();
          expect(isFocusInside(cancelBtn), isTrue);
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
          expect(isFocusInside(confirmBtn), isTrue);
        } else {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
          expect(isFocusInside(confirmBtn), isTrue);
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
          await tester.pumpAndSettle();
          expect(isFocusInside(cancelBtn), isTrue);
        }

        // Press D-pad Up back to '0' RadioWidget, then Up again -> must escape to header ('详细'/'登录').
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(isFocusInside(anonRadio), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(
          isFocusInside(detailBtn) || isFocusInside(loginBtn),
          isTrue,
          reason:
              'Expected D-pad Up from single RadioWidget to escape to 详细/登录',
        );
        if (isFocusInside(loginBtn)) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
          await tester.pumpAndSettle();
        }
        expect(isFocusInside(detailBtn), isTrue);

        // Toggle '详细' mode (quickSelect = false -> 4 AccountType RadioGroup sections).
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(quickSelect, isFalse);
        expect(isFocusInside(quickBtn), isTrue);
        expect(anonRadio, findsNWidgets(4));

        // Step Down through all 4 AccountType RadioGroup sections in single-option Detailed mode.
        for (int i = 0; i < 4; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(
            isFocusInside(anonRadio.at(i)),
            isTrue,
            reason: 'Expected focus on section $i RadioWidget in Detailed mode',
          );
        }

        // Step Down from the 4th section -> must escape to dialog actions ('取消' or '确定').
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          isFocusInside(cancelBtn) || isFocusInside(confirmBtn),
          isTrue,
          reason: 'Expected D-pad Down from 4th section RadioWidget to escape to 取消/确定',
        );

        // Step Up from footer back through all 4 sections (3 -> 2 -> 1 -> 0) and Up to header ('快速'/'登录').
        for (int i = 3; i >= 0; i--) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          expect(
            isFocusInside(anonRadio.at(i)),
            isTrue,
            reason:
                'Expected D-pad Up to focus section $i RadioWidget in Detailed mode',
          );
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(
          isFocusInside(quickBtn) || isFocusInside(loginBtn),
          isTrue,
          reason:
              'Expected D-pad Up from section 0 RadioWidget to escape to 快速/登录',
        );

        // Close dialog.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        // 2. Multi-option state ('0' and '1001') in both Quick and Detailed modes.
        options = <String, String>{'0': '0', '1001': '1001'};
        selectedMids = List<String>.filled(sectionTitles.length, '0');
        quickSelect = true;
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();

        final Finder user1001Radio = find.widgetWithText(
          RadioWidget<String>,
          '1001',
        );

        // Step down from header -> '0' -> '1001' in Quick mode.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(isFocusInside(anonRadio), isTrue);
        expect(selectedMids[0], '0');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(isFocusInside(user1001Radio), isTrue);
        // Moving focus to '1001' must NOT auto-select '1001' before pressing Select.
        expect(selectedMids[0], '0');

        // Press Select to choose '1001'.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(selectedMids[0], '1001');

        // Press Down again to escape RadioGroup to footer buttons ('取消'/'确定').
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          isFocusInside(cancelBtn) || isFocusInside(confirmBtn),
          isTrue,
          reason:
              'Expected D-pad Down from last RadioWidget to escape to 取消/确定',
        );

        // Navigate Up back to header ('详细'), toggle Detailed mode, and verify multi-option WrapRadioOptionsGroup traversal.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        if (isFocusInside(loginBtn)) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
          await tester.pumpAndSettle();
        }
        expect(isFocusInside(detailBtn), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(quickSelect, isFalse);
        expect(anonRadio, findsNWidgets(4));
        expect(user1001Radio, findsNWidgets(4));

        // Down from '快速' -> section 0 ('0' or '1001').
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          isFocusInside(anonRadio.at(0)) || isFocusInside(user1001Radio.at(0)),
          isTrue,
        );
        if (isFocusInside(user1001Radio.at(0))) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
          await tester.pumpAndSettle();
        }
        expect(isFocusInside(anonRadio.at(0)), isTrue);

        // Right within section 0 Wrap row -> section 0 '1001'.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(isFocusInside(user1001Radio.at(0)), isTrue);

        // Down across sections 1, 2, 3 -> then Down to footer ('取消'/'确定').
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          isFocusInside(anonRadio.at(1)) || isFocusInside(user1001Radio.at(1)),
          isTrue,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          isFocusInside(anonRadio.at(2)) || isFocusInside(user1001Radio.at(2)),
          isTrue,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          isFocusInside(anonRadio.at(3)) || isFocusInside(user1001Radio.at(3)),
          isTrue,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          isFocusInside(cancelBtn) || isFocusInside(confirmBtn),
          isTrue,
          reason: 'Expected D-pad Down from 4th section in multi-option Detailed mode to escape to 取消/确定',
        );
      },
    );

    testWidgets(
      'SliderDialog and DualSliderDialog adjust value with D-pad Left/Right and escape with D-pad Up/Down to dialog actions',
      (tester) async {
        double? sliderResult;
        (double, double)? dualSliderResult;

        bool isFocusInside(Finder target) {
          final BuildContext? ctx = FocusManager.instance.primaryFocus?.context;
          if (ctx == null) return false;
          return find
              .ancestor(
                of: find.byElementPredicate((e) => e == ctx),
                matching: target,
                matchRoot: true,
              )
              .evaluate()
              .isNotEmpty;
        }

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) {
              final mediaQuery = MediaQuery.of(context);
              child = MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: TextScaler.noScaling,
                ),
                child: child!,
              );
              return TvNavigation(child: child);
            },
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      autofocus: true,
                      onPressed: () async {
                        sliderResult = await showDialog<double>(
                          context: context,
                          builder: (_) => const SliderDialog(
                            title: Text('图片质量'),
                            value: 50,
                            min: 1,
                            max: 100,
                            divisions: 99,
                            precise: 0,
                            suffix: '%',
                          ),
                        );
                      },
                      child: const Text('Open SliderDialog'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        dualSliderResult = await showDialog<(double, double)>(
                          context: context,
                          builder: (_) => const DualSliderDialog(
                            title: Text('Dual Slider'),
                            description1: Text('Min'),
                            description2: Text('Max'),
                            value1: 20,
                            value2: 80,
                            min: 0,
                            max: 100,
                            divisions: 20,
                            precise: 0,
                          ),
                        );
                      },
                      child: const Text('Open DualSliderDialog'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Open SliderDialog ('图片质量').
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();

        // Slider has primary focus; Right increases by 1 division (50 -> 51 -> 52), Left decreases (52 -> 51).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();

        // Down escapes Slider to dialog actions ('取消' / '确定').
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        final Finder confirmBtn = find.widgetWithText(TextButton, '确定');
        if (!isFocusInside(confirmBtn)) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
        }
        expect(isFocusInside(confirmBtn), isTrue);

        // Press Select on '确定' -> resolves SliderDialog with 51.0.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(sliderResult, 51.0);

        // 2. Move down to 'Open DualSliderDialog' and open it.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();

        // First slider focused: press Right (20 -> 25).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();

        // Press Down to move from Slider 1 to Slider 2, then Left (80 -> 75).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();

        // Press Down to escape Slider 2 to dialog actions ('取消' / '确定').
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        final Finder dualConfirmBtn = find.widgetWithText(TextButton, '确定');
        if (!isFocusInside(dualConfirmBtn)) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
        }
        expect(isFocusInside(dualConfirmBtn), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(dualSliderResult, (25.0, 75.0));
      },
    );

    testWidgets(
      'showMenu with requestFocus: false (PopupListTile pattern) requests focus on TV and allows D-pad item selection',
      (tester) async {
        int selectedItem = 1;

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) {
              final mediaQuery = MediaQuery.of(context);
              child = MediaQuery(
                data: mediaQuery.copyWith(
                  navigationMode: NavigationMode.traditional,
                ),
                child: MediaQuery(
                  data: mediaQuery.copyWith(
                    navigationMode: NavigationMode.traditional,
                    textScaler: TextScaler.noScaling,
                  ),
                  child: child!,
                ),
              );
              return TvNavigation(child: child);
            },
            home: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: FocusScope(
                    debugLabel: 'NestedSettingsScope',
                    child: Builder(
                      builder: (tileContext) {
                        expect(
                          MediaQuery.navigationModeOf(tileContext),
                          NavigationMode.directional,
                        );
                        expect(
                          MediaQuery.textScalerOf(tileContext),
                          TextScaler.noScaling,
                        );
                        return ListTile(
                          autofocus: true,
                          title: const Text('动态页UP主显示位置'),
                          subtitle: Text('当前: $selectedItem'),
                          onTap: () async {
                            final RenderBox button =
                                tileContext.findRenderObject()! as RenderBox;
                            final RenderBox overlay =
                                Navigator.of(
                                      tileContext,
                                    ).overlay!.context.findRenderObject()!
                                    as RenderBox;
                            final RelativeRect position = RelativeRect.fromRect(
                              Rect.fromPoints(
                                button.localToGlobal(
                                  button.size.topRight(Offset.zero),
                                  ancestor: overlay,
                                ),
                                button.localToGlobal(
                                  button.size.bottomRight(Offset.zero),
                                  ancestor: overlay,
                                ),
                              ),
                              Offset.zero & overlay.size,
                            );
                            final int? res = await showMenu<int>(
                              context: tileContext,
                              initialValue: selectedItem,
                              requestFocus: false,
                              position: position,
                              items: const [
                                PopupMenuItem<int>(
                                  value: 1,
                                  child: Text('顶部'),
                                ),
                                PopupMenuItem<int>(
                                  value: 2,
                                  child: Text('左侧常驻'),
                                ),
                                PopupMenuItem<int>(
                                  value: 3,
                                  child: Text('右侧常驻'),
                                ),
                                PopupMenuItem<int>(
                                  value: 4,
                                  child: Text('底栏'),
                                ),
                              ],
                            );
                            if (res != null) {
                              setState(() => selectedItem = res);
                            }
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Activate ListTile inside nested FocusScope via D-pad Select to open popup menu near screen bottom.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 16));
        final Rect? earlyMenuRing = _ringRect(tester);

        await tester.pumpAndSettle();
        final Rect? settledMenuRing = _ringRect(tester);

        // As _PopupMenu expands near the bottom of the screen, _PopupMenuRouteLayout
        // shifts its CustomSingleChildLayout ancestor upward; focus ring rect must
        // track the ancestor BoxParentData offset change instead of staying at the
        // early animation position.
        expect(settledMenuRing, isNotNull);
        expect(settledMenuRing, isNot(earlyMenuRing));

        // Verify primary focus moved into the first PopupMenuItem ('顶部').
        final FocusNode? menuFocus = FocusManager.instance.primaryFocus;
        expect(menuFocus, isNotNull);
        expect(menuFocus is FocusScopeNode, isFalse);
        expect(
          find.descendant(
            of: find.byElementPredicate((e) => e == menuFocus!.context),
            matching: find.text('顶部'),
          ),
          findsOneWidget,
        );

        // Navigate down to second PopupMenuItem ('左侧常驻', value: 2) and select with D-pad Select.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();

        expect(selectedItem, 2);

        // Verify primary focus returns to the triggering ListTile after showMenu closes.
        final FocusNode? restoredFocus = FocusManager.instance.primaryFocus;
        expect(restoredFocus, isNotNull);
        expect(
          find.descendant(
            of: find.byElementPredicate((e) => e == restoredFocus!.context),
            matching: find.text('动态页UP主显示位置'),
          ),
          findsOneWidget,
        );

        // Edge case: same-frame focus change + showMenu(requestFocus: false,
        // popUpAnimationStyle: AnimationStyle.noAnimation) where _onFocus()
        // sets _focusSyncScheduled = true before drawFrame() runs and no
        // animation frames follow.
        restoredFocus!.unfocus();
        await tester.pump();
        restoredFocus.requestFocus();
        final BuildContext tileCtx = tester.element(
          find.text('动态页UP主显示位置'),
        );
        // ignore: unawaited_futures
        showMenu<int>(
          context: tileCtx,
          requestFocus: false,
          popUpAnimationStyle: AnimationStyle.noAnimation,
          position: const RelativeRect.fromLTRB(100, 100, 100, 100),
          items: const [
            PopupMenuItem<int>(value: 10, child: Text('无动画项A')),
            PopupMenuItem<int>(value: 20, child: Text('无动画项B')),
          ],
        );
        await tester.pump();
        final FocusNode? noAnimMenuFocus = FocusManager.instance.primaryFocus;
        expect(noAnimMenuFocus, isNotNull);
        expect(
          find.descendant(
            of: find.byElementPredicate((e) => e == noAnimMenuFocus!.context),
            matching: find.text('无动画项A'),
          ),
          findsOneWidget,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'relocates primary focus from kept-alive offscreen PageView page without scrolling locked PageView (M7 Bug 1)',
      (tester) async {
        tester.view.physicalSize = const Size(1920, 1080);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final pageController = PageController();
        final userAvatarNode = FocusNode(debugLabel: 'rail_user_avatar');
        final railHomeNode = FocusNode(debugLabel: 'rail_home');
        final railMineNode = FocusNode(debugLabel: 'rail_mine');
        final homeCardNode = FocusNode(debugLabel: 'home_card_0');
        final mineAccountNode = FocusNode(debugLabel: 'mine_account_icon');
        final mineSettingNode = FocusNode(debugLabel: 'mine_setting_icon');

        addTearDown(() {
          pageController.dispose();
          userAvatarNode.dispose();
          railHomeNode.dispose();
          railMineNode.dispose();
          homeCardNode.dispose();
          mineAccountNode.dispose();
          mineSettingNode.dispose();
        });

        int selectedIndex = 0;
        int homeCardTaps = 0;
        int accountIconTaps = 0;
        int settingIconTaps = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: StatefulBuilder(
                builder: (context, setState) => PopScope(
                  canPop: selectedIndex == 0,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop && selectedIndex != 0) {
                      setState(() => selectedIndex = 0);
                      pageController.jumpToPage(0);
                    }
                  },
                  child: Scaffold(
                    body: Row(
                      children: [
                        SizedBox(
                          width: 120,
                          child: Column(
                            children: [
                              // Topmost-leftmost widget in MainApp's sidebar is
                              // userAvatar, which navigates to MinePage (index 1).
                              ElevatedButton(
                                focusNode: userAvatarNode,
                                onPressed: () {
                                  setState(() => selectedIndex = 1);
                                  pageController.jumpToPage(1);
                                },
                                child: const Text('头像'),
                              ),
                              ElevatedButton(
                                focusNode: railHomeNode,
                                autofocus: true,
                                onPressed: () {
                                  setState(() => selectedIndex = 0);
                                  pageController.jumpToPage(0);
                                },
                                child: const Text('首页'),
                              ),
                              ElevatedButton(
                                focusNode: railMineNode,
                                onPressed: () {
                                  setState(() => selectedIndex = 1);
                                  pageController.jumpToPage(1);
                                },
                                child: const Text('我的'),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: PageView(
                            controller: pageController,
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              _KeepAliveTestPage(
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  child: ElevatedButton(
                                    focusNode: homeCardNode,
                                    onPressed: () => homeCardTaps++,
                                    child: const Text('推荐视频卡片'),
                                  ),
                                ),
                              ),
                              _KeepAliveTestPage(
                                child: ListView(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        IconButton(
                                          focusNode: mineAccountNode,
                                          icon: const Icon(
                                            Icons.switch_account_outlined,
                                          ),
                                          onPressed: () => accountIconTaps++,
                                        ),
                                        IconButton(
                                          focusNode: mineSettingNode,
                                          icon: const Icon(
                                            Icons.settings_outlined,
                                          ),
                                          onPressed: () => settingIconTaps++,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(railHomeNode.hasPrimaryFocus, isTrue);

        // Scenario A: Navigate to "我的" (MinePage, index 1) and focus setting icon.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(railMineNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(pageController.page, 1.0);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(mineAccountNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(mineSettingNode.hasPrimaryFocus, isTrue);

        // Simulate pressing D-pad Back/Return while focused on MinePage's setting icon,
        // exiting to the TV launcher (paused) and reopening PiliPlus TV (resumed).
        await tester.binding.handlePopRoute();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.paused,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        final Finder ringFinder = find
            .descendant(
              of: find.byType(TvNavigation),
              matching: find.byType(CustomPaint),
            )
            .last;

        // 1. PageView must stay on HomePage (0.0) and never be scrolled back to 1.0.
        expect(pageController.page, 0.0);

        // 2. Offscreen kept-alive setting/account icons and userAvatar must NOT hold focus;
        //    focus must recover inside the PageView container onto HomePage's card, with
        //    a visible yellow selection border matching HomePage's card rect.
        expect(mineSettingNode.hasPrimaryFocus, isFalse);
        expect(mineAccountNode.hasPrimaryFocus, isFalse);
        expect(userAvatarNode.hasPrimaryFocus, isFalse);
        expect(homeCardNode.hasPrimaryFocus, isTrue);
        final CustomPainter painterA = tester
            .widget<CustomPaint>(ringFinder)
            .painter!;
        expect(
          (painterA as dynamic).rect as Rect?,
          homeCardNode.rect,
        );

        // 3. Pressing Enter activates HomePage's video card, never the offscreen
        //    setting icon or userAvatar (toMinePage).
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(homeCardTaps, 1);
        expect(settingIconTaps, 0);
        expect(accountIconTaps, 0);
        expect(pageController.page, 0.0);

        // Scenario B: Navigate back to "我的", focus account icon inside MinePage's
        // vertical ListView, and press Back/Return + resume.
        railMineNode.requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(pageController.page, 1.0);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(mineAccountNode.hasPrimaryFocus, isTrue);

        await tester.binding.handlePopRoute();
        // Even if Enter is pressed immediately before post-frame callbacks settle,
        // the offscreen account icon must NOT be activated.
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(accountIconTaps, 0);
        expect(settingIconTaps, 0);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.paused,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(pageController.page, 0.0);
        expect(mineAccountNode.hasPrimaryFocus, isFalse);
        expect(userAvatarNode.hasPrimaryFocus, isFalse);
        expect(homeCardNode.hasPrimaryFocus, isTrue);
        final CustomPainter painterB = tester
            .widget<CustomPaint>(ringFinder)
            .painter!;
        expect(
          (painterB as dynamic).rect as Rect?,
          homeCardNode.rect,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(homeCardTaps, 2);
        expect(accountIconTaps, 0);
        expect(settingIconTaps, 0);
        expect(pageController.page, 0.0);
      },
    );

    testWidgets(
      'schedules frame in SchedulerPhase.idle and sustains rapid discrete D-pad key presses without freezing (M7 Bug 2)',
      (tester) async {
        final nodes = List<FocusNode>.generate(
          8,
          (i) => FocusNode(debugLabel: 'rapid_item_$i'),
        );
        addTearDown(() {
          for (final n in nodes) {
            n.dispose();
          }
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Column(
                  children: [
                    for (int i = 0; i < nodes.length; i++)
                      SizedBox(
                        height: 60,
                        width: 400,
                        child: ElevatedButton(
                          focusNode: nodes[i],
                          autofocus: i == 0,
                          onPressed: () {},
                          child: Text('Item $i'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(nodes[0].hasPrimaryFocus, isTrue);

        // 1. Multiple discrete D-pad Down presses arriving within the same frame
        //    must all register without dropping keys (0 -> 1 -> 2 -> 3).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        expect(tester.binding.hasScheduledFrame, isTrue);
        await tester.pump(const Duration(milliseconds: 16));
        expect(nodes[3].hasPrimaryFocus, isTrue);

        // 2. Subsequent rapid discrete D-pad Down presses across consecutive 16ms
        //    frames advance every step cleanly to the end (3 -> 7).
        for (int i = 4; i < nodes.length; i++) {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
          expect(tester.binding.hasScheduledFrame, isTrue);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump(const Duration(milliseconds: 16));
          expect(
            nodes[i].hasPrimaryFocus,
            isTrue,
            reason: 'Rapid D-pad step $i should advance without freezing',
          );
        }
      },
    );

    testWidgets(
      'MiniScaffold 2nd-layer comment (评论详情) & nested 3rd-layer dialogue (对话列表) promote focus, isolate occluded 1st-layer scroll/TabBar, and restore exact focus on Back (M9)',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final outerMiniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final innerMiniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final firstLayerScrollController = ScrollController();
        final secondLayerScrollController = ScrollController();
        final thirdLayerScrollController = ScrollController();
        final playerFullscreenNode = FocusNode(debugLabel: 'player_fullscreen');
        final introActionNode = FocusNode(debugLabel: 'intro_like');
        final tabIntroNode = FocusNode(debugLabel: 'tab_intro');
        final tabCommentNode = FocusNode(debugLabel: 'tab_comment');
        final secondLayerCloseNode = FocusNode(debugLabel: 'reply_reply_close');
        final thirdLayerCloseNode = FocusNode(debugLabel: 'dialogue_close');
        final commentNodes = List<FocusNode>.generate(
          10,
          (i) => FocusNode(debugLabel: 'first_layer_comment_$i'),
        );
        final replyNodes = List<FocusNode>.generate(
          8,
          (i) => FocusNode(debugLabel: 'second_layer_reply_$i'),
        );
        final dialogueNodes = List<FocusNode>.generate(
          5,
          (i) => FocusNode(debugLabel: 'third_layer_dialogue_$i'),
        );
        addTearDown(() {
          firstLayerScrollController.dispose();
          secondLayerScrollController.dispose();
          thirdLayerScrollController.dispose();
          playerFullscreenNode.dispose();
          introActionNode.dispose();
          tabIntroNode.dispose();
          tabCommentNode.dispose();
          secondLayerCloseNode.dispose();
          thirdLayerCloseNode.dispose();
          for (final n in commentNodes) {
            n.dispose();
          }
          for (final n in replyNodes) {
            n.dispose();
          }
          for (final n in dialogueNodes) {
            n.dispose();
          }
        });

        void openThirdLayerDialogue() {
          innerMiniScaffoldKey.currentState!.showBottomSheet(
            constraints: const BoxConstraints(),
            (context) => ColoredBox(
              color: Colors.grey.shade900,
              child: Column(
                children: [
                  SizedBox(
                    height: 45,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('对话列表'),
                        IconButton(
                          focusNode: thirdLayerCloseNode,
                          tooltip: '关闭',
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: Get.back,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: thirdLayerScrollController,
                      itemExtent: 90,
                      itemCount: dialogueNodes.length,
                      itemBuilder: (context, index) => InkWell(
                        focusNode: dialogueNodes[index],
                        onTap: () {},
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Dialogue #$index'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        void openSecondLayerReplies() {
          outerMiniScaffoldKey.currentState!.showBottomSheet(
            constraints: const BoxConstraints(),
            (context) => ColoredBox(
              color: Colors.grey.shade900,
              child: MiniScaffold(
                key: innerMiniScaffoldKey,
                body: Column(
                  children: [
                    SizedBox(
                      height: 45,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('评论详情'),
                          IconButton(
                            focusNode: secondLayerCloseNode,
                            tooltip: '关闭',
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: Get.back,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: secondLayerScrollController,
                        itemExtent: 100,
                        itemCount: replyNodes.length,
                        itemBuilder: (context, index) => InkWell(
                          focusNode: replyNodes[index],
                          onTap: index == 1 ? openThirdLayerDialogue : () {},
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Second Layer Reply #$index'),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 560,
                    height: 540,
                    child: Column(
                      children: [
                        Container(
                          width: 560,
                          height: 315,
                          alignment: Alignment.center,
                          child: ElevatedButton(
                            focusNode: playerFullscreenNode,
                            onPressed: () {},
                            child: const Text('全屏'),
                          ),
                        ),
                        Container(
                          width: 560,
                          height: 225,
                          alignment: Alignment.center,
                          child: ElevatedButton(
                            focusNode: introActionNode,
                            onPressed: () {},
                            child: const Text('点赞'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 540,
                    child: MiniScaffold(
                      key: outerMiniScaffoldKey,
                      body: Column(
                        children: [
                          SizedBox(
                            height: 46,
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    focusNode: tabIntroNode,
                                    onTap: () {},
                                    child: const Center(child: Text('相关视频')),
                                  ),
                                ),
                                Expanded(
                                  child: InkWell(
                                    focusNode: tabCommentNode,
                                    onTap: () {},
                                    child: const Center(child: Text('评论')),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              controller: firstLayerScrollController,
                              itemExtent: 140,
                              itemCount: commentNodes.length,
                              itemBuilder: (context, index) => InkWell(
                                focusNode: commentNodes[index],
                                autofocus: index == 0,
                                onTap: openSecondLayerReplies,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text('First Layer Comment #$index'),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(commentNodes[0].hasPrimaryFocus, isTrue);

        final Finder ringFinder = find
            .descendant(
              of: find.byType(TvNavigation),
              matching: find.byType(CustomPaint),
            )
            .last;

        // 1. Navigate down to 1st-layer Comment #3 so firstLayerScrollController scrolls > 0.
        for (int step = 1; step <= 3; step++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(commentNodes[step].hasPrimaryFocus, isTrue);
        }
        final double savedFirstLayerOffset = firstLayerScrollController.offset;
        expect(savedFirstLayerOffset, greaterThan(0.0));

        // 2. Press Select on Comment #3 to open 2nd-layer 评论详情.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);

        // Pump frame-by-frame through the opening animation: focus must NEVER
        // jump to the left-column player button on frame 0, and occluded
        // 1st-layer items must immediately become non-focusable.
        for (int frame = 0; frame < 20; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(
            playerFullscreenNode.hasPrimaryFocus,
            isFalse,
            reason:
                'Opening animation frame $frame must never jump focus to left player column',
          );
          expect(
            introActionNode.hasPrimaryFocus,
            isFalse,
            reason:
                'Opening animation frame $frame must never jump focus to left intro column',
          );
          expect(
            TvFocusTraversalPolicy.isEffectivelyFocusable(commentNodes[3]),
            isFalse,
            reason:
                '1st-layer Comment #3 must be occluded while 2nd layer is open',
          );
          expect(
            TvFocusTraversalPolicy.isEffectivelyFocusable(tabCommentNode),
            isFalse,
            reason: '1st-layer TabBar must be occluded while 2nd layer is open',
          );
        }
        await tester.pumpAndSettle();

        void expectSameFocusRect(Rect? actual, Rect expected) {
          expect(actual, isNotNull);
          expect(actual!.left, closeTo(expected.left, 0.5));
          expect(actual.top, closeTo(expected.top, 0.5));
          expect(actual.right, closeTo(expected.right, 0.5));
          expect(actual.bottom, closeTo(expected.bottom, 0.5));
        }

        // Focus promoted into 2nd-layer 评论详情 header close button, and ring rect matches.
        expect(secondLayerCloseNode.hasPrimaryFocus, isTrue);
        expectSameFocusRect(_ringRect(tester), secondLayerCloseNode.rect);

        // Verify stationary fast-path works while 2nd-layer sheet is open (zero idle repaints).
        await _expectStillRing(tester);

        // 3. Step Down across 2nd-layer replies: 2nd-layer scrolls while 1st-layer
        //    scroll offset stays strictly unchanged.
        for (int i = 0; i <= 5; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(
            replyNodes[i].hasPrimaryFocus,
            isTrue,
            reason: 'Expected D-pad Down step $i to focus 2nd-layer Reply #$i',
          );
          expect(
            firstLayerScrollController.offset,
            equals(savedFirstLayerOffset),
            reason:
                '1st-layer scroll controller must never scroll while occluded',
          );
        }
        expect(secondLayerScrollController.offset, greaterThan(0.0));

        // 4. Step Up all the way to the top of 2nd-layer 评论详情: stops at
        //    secondLayerCloseNode and NEVER leaks to occluded 1st-layer TabBar.
        for (int i = 4; i >= 0; i--) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          expect(replyNodes[i].hasPrimaryFocus, isTrue);
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(secondLayerCloseNode.hasPrimaryFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(secondLayerCloseNode.hasPrimaryFocus, isTrue);
        expect(tabCommentNode.hasPrimaryFocus, isFalse);

        // 5. Cross-pane D-pad Left -> left column -> D-pad Right returns into
        //    visible 2nd-layer 评论详情 (never onto occluded 1st-layer items).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(replyNodes[0].hasPrimaryFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(replyNodes[1].hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(
          playerFullscreenNode.hasPrimaryFocus ||
              introActionNode.hasPrimaryFocus,
          isTrue,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(
          replyNodes.any((n) => n.hasPrimaryFocus) ||
              secondLayerCloseNode.hasPrimaryFocus,
          isTrue,
          reason: 'Returning Right must land inside visible 2nd-layer sheet',
        );
        expect(commentNodes.any((n) => n.hasPrimaryFocus), isFalse);

        // 6. Focus Reply #1 in 2nd layer and press Select to open nested 3rd-layer 对话列表.
        if (!replyNodes[1].hasPrimaryFocus) {
          replyNodes[1].requestFocus();
          await tester.pumpAndSettle();
        }
        expect(replyNodes[1].hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(thirdLayerCloseNode.hasPrimaryFocus, isTrue);
        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(replyNodes[1]),
          isFalse,
          reason: '2nd-layer Reply #1 must be occluded while 3rd-layer 对话列表 is open',
        );
        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(commentNodes[3]),
          isFalse,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(dialogueNodes[0].hasPrimaryFocus, isTrue);

        // 7. Press Back to close 3rd-layer 对话列表 -> restores exact 2nd-layer Reply #1.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(replyNodes[1].hasPrimaryFocus, isTrue);
        expectSameFocusRect(
          (tester.widget<CustomPaint>(ringFinder).painter! as dynamic).rect
              as Rect?,
          replyNodes[1].rect,
        );

        // 8. Press Back to close 2nd-layer 评论详情 -> restores exact 1st-layer Comment #3.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(commentNodes[3].hasPrimaryFocus, isTrue);
        expect(
          firstLayerScrollController.offset,
          equals(savedFirstLayerOffset),
        );
        expectSameFocusRect(
          (tester.widget<CustomPaint>(ringFinder).painter! as dynamic).rect
              as Rect?,
          commentNodes[3].rect,
        );
      },
    );

    testWidgets(
      'MiniScaffold handles cross-column Enter trigger (选集 / AI总结), enableDrag: false Opacity sheet, and in-place sheet replacement while preserving saved focus (M9)',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final miniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final aiSummaryBtnNode = FocusNode(debugLabel: 'left_ai_summary_btn');
        final episodeBtnNode = FocusNode(debugLabel: 'left_episode_btn');
        final bodyCommentNode = FocusNode(debugLabel: 'right_body_comment_0');
        final aiSheetItemNode = FocusNode(debugLabel: 'ai_sheet_item_0');
        final episodeSheetItemNode = FocusNode(
          debugLabel: 'episode_sheet_item_0',
        );
        addTearDown(() {
          aiSummaryBtnNode.dispose();
          episodeBtnNode.dispose();
          bodyCommentNode.dispose();
          aiSheetItemNode.dispose();
          episodeSheetItemNode.dispose();
        });

        void openAiSheet() {
          miniScaffoldKey.currentState!.showBottomSheet(
            enableDrag: false,
            constraints: const BoxConstraints(),
            (context) => ColoredBox(
              color: Colors.grey.shade900,
              child: Center(
                child: ElevatedButton(
                  focusNode: aiSheetItemNode,
                  onPressed: () {},
                  child: const Text('AI总结内容'),
                ),
              ),
            ),
          );
        }

        void openEpisodeSheet() {
          miniScaffoldKey.currentState!.showBottomSheet(
            constraints: const BoxConstraints(),
            (context) => ColoredBox(
              color: Colors.grey.shade800,
              child: Center(
                child: ElevatedButton(
                  focusNode: episodeSheetItemNode,
                  onPressed: () {},
                  child: const Text('选集 P1'),
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 560,
                    height: 540,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          focusNode: aiSummaryBtnNode,
                          autofocus: true,
                          onPressed: openAiSheet,
                          child: const Text('AI总结'),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          focusNode: episodeBtnNode,
                          onPressed: openEpisodeSheet,
                          child: const Text('选集'),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 540,
                    child: MiniScaffold(
                      key: miniScaffoldKey,
                      body: Center(
                        child: ElevatedButton(
                          focusNode: bodyCommentNode,
                          onPressed: openAiSheet,
                          child: const Text('1st Layer Comment'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(aiSummaryBtnNode.hasPrimaryFocus, isTrue);

        // 1. Press Enter on left-column AI总结 button (ElevatedButton consumes Enter
        //    before Focus.onKeyEvent bubbles) -> opens right-column enableDrag: false
        //    sheet and promotes focus into aiSheetItemNode.
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(aiSheetItemNode.hasPrimaryFocus, isTrue);
        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(bodyCommentNode),
          isFalse,
        );

        // Back restores focus to left-column AI总结 button.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(aiSummaryBtnNode.hasPrimaryFocus, isTrue);

        // 2. Focus right-column bodyCommentNode, open AI sheet, then replace it
        //    in-place with Episode sheet -> promotes to episodeSheetItemNode and
        //    Back restores original bodyCommentNode.
        bodyCommentNode.requestFocus();
        await tester.pumpAndSettle();
        expect(bodyCommentNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(aiSheetItemNode.hasPrimaryFocus, isTrue);

        openEpisodeSheet();
        await tester.pumpAndSettle();
        expect(episodeSheetItemNode.hasPrimaryFocus, isTrue);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(bodyCommentNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'MiniScaffold handles same-frame requestFocus + noAnimation showBottomSheet and recovers into MiniScaffold.body if saved node was deleted (M9)',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final miniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final leftPlayerNode = FocusNode(debugLabel: 'left_player');
        final comment0Node = FocusNode(debugLabel: 'body_comment_0');
        final comment1Node = FocusNode(debugLabel: 'body_comment_1');
        final sheetItemNode = FocusNode(debugLabel: 'instant_sheet_item');
        bool includeSecondComment = true;
        late StateSetter rebuildBody;

        addTearDown(() {
          leftPlayerNode.dispose();
          comment0Node.dispose();
          comment1Node.dispose();
          sheetItemNode.dispose();
        });

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 560,
                    height: 540,
                    child: Center(
                      child: ElevatedButton(
                        focusNode: leftPlayerNode,
                        autofocus: true,
                        onPressed: () {},
                        child: const Text('Player'),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 540,
                    child: MiniScaffold(
                      key: miniScaffoldKey,
                      body: StatefulBuilder(
                        builder: (context, setState) {
                          rebuildBody = setState;
                          return Column(
                            children: [
                              SizedBox(
                                height: 80,
                                child: ElevatedButton(
                                  focusNode: comment0Node,
                                  onPressed: () {},
                                  child: const Text('Comment 0'),
                                ),
                              ),
                              if (includeSecondComment)
                                SizedBox(
                                  height: 80,
                                  child: ElevatedButton(
                                    focusNode: comment1Node,
                                    onPressed: () {},
                                    child: const Text('Comment 1'),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(leftPlayerNode.hasPrimaryFocus, isTrue);

        // Same-frame programmatic focus on comment1Node + instant noAnimation sheet open.
        comment1Node.requestFocus();
        miniScaffoldKey.currentState!.showBottomSheet(
          sheetAnimationStyle: AnimationStyle.noAnimation,
          constraints: const BoxConstraints(),
          (context) => ColoredBox(
            color: Colors.black,
            child: Center(
              child: ElevatedButton(
                focusNode: sheetItemNode,
                onPressed: Get.back,
                child: const Text('Instant Sheet Action'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(sheetItemNode.hasPrimaryFocus, isTrue);

        // Delete/unmount the saved 1st-layer comment1Node while the sheet is open.
        rebuildBody(() {
          includeSecondComment = false;
        });
        await tester.pump();

        // Close the sheet -> focus must recover to remaining comment0Node inside
        // MiniScaffold.body rather than jumping to leftPlayerNode.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(comment0Node.hasPrimaryFocus, isTrue);
        expect(leftPlayerNode.hasPrimaryFocus, isFalse);
      },
    );

    testWidgets(
      'MiniScaffold async-loading sheet (HorizontalMemberPage pattern) promotes focus when focusables mount after animation completes, without idle frame spin, unless user manually moved focus (M9)',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final miniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final leftFullscreenNode = FocusNode(debugLabel: 'left_fullscreen');
        final upOwnerNode = FocusNode(debugLabel: 'left_up_owner');
        final bodyCommentNode = FocusNode(debugLabel: 'body_comment');
        final followBtnNode = FocusNode(debugLabel: 'member_follow_btn');
        final homeBtnNode = FocusNode(debugLabel: 'member_home_btn');

        addTearDown(() {
          leftFullscreenNode.dispose();
          upOwnerNode.dispose();
          bodyCommentNode.dispose();
          followBtnNode.dispose();
          homeBtnNode.dispose();
        });

        bool sheetLoaded = false;
        StateSetter? setSheetState;

        void openAsyncMemberSheet() {
          sheetLoaded = false;
          miniScaffoldKey.currentState!.showBottomSheet(
            constraints: const BoxConstraints(),
            (context) => StatefulBuilder(
              builder: (context, setState) {
                setSheetState = setState;
                return ColoredBox(
                  color: Colors.grey.shade900,
                  child: sheetLoaded
                      ? Column(
                          children: [
                            const SizedBox(height: 16),
                            FilledButton(
                              focusNode: followBtnNode,
                              onPressed: () {},
                              child: const Text('关注'),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              focusNode: homeBtnNode,
                              onPressed: () {},
                              child: const Text('查看主页'),
                            ),
                          ],
                        )
                      : const Center(
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: CircularProgressIndicator(value: 0.4),
                          ),
                        ),
                );
              },
            ),
          );
        }

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 560,
                    height: 540,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          focusNode: leftFullscreenNode,
                          onPressed: () {},
                          child: const Text('全屏'),
                        ),
                        const SizedBox(height: 24),
                        InkWell(
                          focusNode: upOwnerNode,
                          autofocus: true,
                          onTap: openAsyncMemberSheet,
                          child: const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('UP主: 尴尬的铁根er'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 540,
                    child: MiniScaffold(
                      key: miniScaffoldKey,
                      body: Center(
                        child: ElevatedButton(
                          focusNode: bodyCommentNode,
                          onPressed: () {},
                          child: const Text('1st Layer Comment'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(upOwnerNode.hasPrimaryFocus, isTrue);

        // 1. Click UP owner card -> opens HorizontalMemberPage in loading state
        //    past the 250ms StandardBottomSheet open animation (pumpAndSettle
        //    also verifies zero infinite frame spin while sheetLoaded == false).
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();

        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(bodyCommentNode),
          isFalse,
        );
        // Zero idle frame spin while waiting for async HTTP response.
        expect(tester.binding.hasScheduledFrame, isFalse);

        // HTTP finishes and mounts [关注] + [查看主页] -> focus promotes to [关注]!
        setSheetState!(() {
          sheetLoaded = true;
        });
        await tester.pump();
        await tester.pump();
        expect(followBtnNode.hasPrimaryFocus, isTrue);

        // Back closes HorizontalMemberPage and restores UP owner card focus.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(upOwnerNode.hasPrimaryFocus, isTrue);

        // 2. Re-open loading sheet, manually navigate Up to [全屏] BEFORE async
        //    data arrives -> async mount must respect user's manual navigation.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pump();
        expect(leftFullscreenNode.hasPrimaryFocus, isTrue);

        setSheetState!(() {
          sheetLoaded = true;
        });
        await tester.pump();
        await tester.pump();
        expect(leftFullscreenNode.hasPrimaryFocus, isTrue);
        expect(followBtnNode.hasPrimaryFocus, isFalse);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(upOwnerNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'MiniScaffold async-triggered & programmatic external sheets (_aiBtn / showMediaListPanel pattern) promote focus after delayed Future and restore trigger on Back (M9)',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final miniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final aiAsyncBtnNode = FocusNode(debugLabel: 'left_ai_async_btn');
        final bodyCommentNode = FocusNode(debugLabel: 'body_comment');
        final aiSheetCloseNode = FocusNode(debugLabel: 'ai_sheet_close');
        final programmaticSheetNode = FocusNode(
          debugLabel: 'programmatic_sheet_btn',
        );

        addTearDown(() {
          aiAsyncBtnNode.dispose();
          bodyCommentNode.dispose();
          aiSheetCloseNode.dispose();
          programmaticSheetNode.dispose();
        });

        void openProgrammaticSheet() {
          miniScaffoldKey.currentState!.showBottomSheet(
            enableDrag: false,
            constraints: const BoxConstraints(),
            (context) => ColoredBox(
              color: Colors.grey.shade900,
              child: Center(
                child: ElevatedButton(
                  focusNode: programmaticSheetNode,
                  onPressed: Get.back,
                  child: const Text('选集 #1'),
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 560,
                    height: 540,
                    child: Center(
                      child: ElevatedButton(
                        focusNode: aiAsyncBtnNode,
                        autofocus: true,
                        onPressed: () async {
                          await Future<void>.delayed(
                            const Duration(milliseconds: 450),
                          );
                          miniScaffoldKey.currentState?.showBottomSheet(
                            enableDrag: false,
                            constraints: const BoxConstraints(),
                            (context) => ColoredBox(
                              color: Colors.grey.shade900,
                              child: Center(
                                child: IconButton(
                                  focusNode: aiSheetCloseNode,
                                  icon: const Icon(Icons.close),
                                  onPressed: Get.back,
                                ),
                              ),
                            ),
                          );
                        },
                        child: const Text('AI视频总结'),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 540,
                    child: MiniScaffold(
                      key: miniScaffoldKey,
                      body: Center(
                        child: ElevatedButton(
                          focusNode: bodyCommentNode,
                          onPressed: () {},
                          child: const Text('1st Layer Comment'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(aiAsyncBtnNode.hasPrimaryFocus, isTrue);

        // 1. Programmatic external showBottomSheet WITHOUT any Select key press
        //    (detected via ModalRoute.willHandlePopInternally transition).
        openProgrammaticSheet();
        await tester.pumpAndSettle();
        expect(programmaticSheetNode.hasPrimaryFocus, isTrue);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(aiAsyncBtnNode.hasPrimaryFocus, isTrue);

        // 2. Press Select on _aiBtn -> awaits 450ms HTTP Future (> 25 frames)
        //    before calling showBottomSheet -> promotes focus into AI sheet.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        expect(aiAsyncBtnNode.hasPrimaryFocus, isTrue);

        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(aiSheetCloseNode.hasPrimaryFocus, isTrue);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(aiAsyncBtnNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'MiniScaffold zero-focusable sheet immediately unfocuses occluded GestureDetector, avoids hijacking focus to left column or spinning idle frames, and restores trigger on Back (M9)',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final miniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final leftFullscreenNode = FocusNode(debugLabel: 'left_fullscreen');
        int occludedGestureTaps = 0;

        addTearDown(leftFullscreenNode.dispose);

        void openZeroFocusableSheet() {
          miniScaffoldKey.currentState!.showBottomSheet(
            enableDrag: false,
            constraints: const BoxConstraints(),
            (context) => const ColoredBox(
              color: Colors.black,
              child: Center(child: Text('Zero Focusables')),
            ),
          );
        }

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 560,
                    height: 540,
                    child: Center(
                      child: ElevatedButton(
                        focusNode: leftFullscreenNode,
                        onPressed: () {},
                        child: const Text('全屏'),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 540,
                    child: MiniScaffold(
                      key: miniScaffoldKey,
                      body: Center(
                        child: GestureDetector(
                          onTap: () {
                            occludedGestureTaps++;
                            openZeroFocusableSheet();
                          },
                          child: const SizedBox(
                            width: 180,
                            height: 60,
                            child: Center(child: Text('Image Thumbnail')),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Move focus from leftFullscreenNode to right-column GestureDetector.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(leftFullscreenNode.hasPrimaryFocus, isFalse);

        // Press Select once to open the zero-focusable sheet.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(occludedGestureTaps, 1);

        // Mid-animation Select must NOT activate the occluded GestureDetector!
        await tester.pump(const Duration(milliseconds: 50));
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(occludedGestureTaps, 1);

        // Settle animation -> must NOT hijack focus to leftFullscreenNode,
        // must NOT activate occluded GestureDetector on Select, and must NOT
        // schedule idle frames.
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        expect(leftFullscreenNode.hasPrimaryFocus, isFalse);
        expect(tester.binding.hasScheduledFrame, isFalse);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(occludedGestureTaps, 1);
        expect(leftFullscreenNode.hasPrimaryFocus, isFalse);

        // Explicit D-pad Left still allows reaching the left column.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();
        expect(leftFullscreenNode.hasPrimaryFocus, isTrue);

        // Back closes the zero-focusable sheet and restores focus to the
        // right-column GestureDetector thumbnail.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(leftFullscreenNode.hasPrimaryFocus, isFalse);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(occludedGestureTaps, 2);
      },
    );

    testWidgets(
      'ReplyItemGrpc pattern: D-pad Right steps into 回复 / 查看对话 / 点赞 to open 3rd-layer 对话列表 and 跳转回复 while preserving 1-card vertical steps and grid neighbors (M9)',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final outerMiniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final innerMiniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final leftFullscreenNode = FocusNode(debugLabel: 'left_fullscreen');
        final gridLeftCardNode = FocusNode(debugLabel: 'grid_left_card');
        final gridLeftEmbeddedBtnNode = FocusNode(
          debugLabel: 'grid_left_embedded_btn',
        );
        final firstLayerCommentNode = FocusNode(debugLabel: 'first_comment');
        final secondCloseNode = FocusNode(debugLabel: 'second_close');
        final replyCardNodes = List<FocusNode>.generate(
          3,
          (i) => FocusNode(debugLabel: 'reply_card_$i'),
        );
        final replyHeaderNodes = List<FocusNode>.generate(
          3,
          (i) => FocusNode(debugLabel: 'reply_header_$i'),
        );
        final replyBtnNodes = List<FocusNode>.generate(
          3,
          (i) => FocusNode(debugLabel: 'reply_btn_$i'),
        );
        final viewDialogueBtnNode = FocusNode(debugLabel: 'view_dialogue_btn');
        final hateBtnNodes = List<FocusNode>.generate(
          3,
          (i) => FocusNode(debugLabel: 'hate_btn_$i'),
        );
        final likeBtnNodes = List<FocusNode>.generate(
          3,
          (i) => FocusNode(debugLabel: 'like_btn_$i'),
        );
        final thirdCloseNode = FocusNode(debugLabel: 'third_close');
        final thirdCardNode = FocusNode(debugLabel: 'third_card_0');
        final thirdReplyBtnNode = FocusNode(debugLabel: 'third_reply_btn');
        final jumpReplyBtnNode = FocusNode(debugLabel: 'jump_reply_btn');
        int jumpedToReplyCount = 0;

        addTearDown(() {
          leftFullscreenNode.dispose();
          gridLeftCardNode.dispose();
          gridLeftEmbeddedBtnNode.dispose();
          firstLayerCommentNode.dispose();
          secondCloseNode.dispose();
          for (final n in replyCardNodes) {
            n.dispose();
          }
          for (final n in replyHeaderNodes) {
            n.dispose();
          }
          for (final n in replyBtnNodes) {
            n.dispose();
          }
          viewDialogueBtnNode.dispose();
          for (final n in hateBtnNodes) {
            n.dispose();
          }
          for (final n in likeBtnNodes) {
            n.dispose();
          }
          thirdCloseNode.dispose();
          thirdCardNode.dispose();
          thirdReplyBtnNode.dispose();
          jumpReplyBtnNode.dispose();
        });

        void openThirdLayerDialogue() {
          innerMiniScaffoldKey.currentState!.showBottomSheet(
            constraints: const BoxConstraints(),
            (context) => ColoredBox(
              color: Colors.black,
              child: Column(
                children: [
                  SizedBox(
                    height: 45,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('对话列表'),
                        IconButton(
                          focusNode: thirdCloseNode,
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: Get.back,
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    focusNode: thirdCardNode,
                    // Mirrors ReplyItemGrpc(replyLevel: 3): replyReply is null,
                    // so outer InkWell.onTap is a no-op closure.
                    onTap: () {},
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(
                            height: 34,
                            child: Text('搞丢两个账号  10-09'),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text('回复 @想要fumo :给地球OL吗？'),
                          ),
                          Row(
                            children: [
                              const SizedBox(width: 36),
                              SizedBox(
                                height: 32,
                                child: TextButton(
                                  focusNode: thirdReplyBtnNode,
                                  onPressed: () {},
                                  child: const Text('回复'),
                                ),
                              ),
                              const SizedBox(width: 4),
                              SizedBox(
                                height: 32,
                                child: TextButton(
                                  focusNode: jumpReplyBtnNode,
                                  onPressed: () {
                                    jumpedToReplyCount++;
                                  },
                                  child: const Text('跳转回复'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        Widget buildReplyItemCard(int index) {
          return InkWell(
            focusNode: replyCardNodes[index],
            // Mirrors ReplyItemGrpc(replyLevel: 2): replyReply is null!
            onTap: () {},
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Focus(
                    focusNode: replyHeaderNodes[index],
                    child: GestureDetector(
                      onTap: () {},
                      child: SizedBox(
                        width: 180,
                        height: 34,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text('User #$index'),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('Second-layer reply content #$index'),
                  ),
                  Row(
                    children: [
                      const SizedBox(width: 36),
                      SizedBox(
                        height: 32,
                        child: TextButton(
                          focusNode: replyBtnNodes[index],
                          onPressed: () {},
                          child: const Text('回复'),
                        ),
                      ),
                      if (index == 1) ...[
                        const SizedBox(width: 4),
                        SizedBox(
                          height: 32,
                          child: TextButton(
                            focusNode: viewDialogueBtnNode,
                            onPressed: openThirdLayerDialogue,
                            child: const Text('查看对话'),
                          ),
                        ),
                      ],
                      const Spacer(),
                      SizedBox(
                        height: 32,
                        child: TextButton(
                          focusNode: hateBtnNodes[index],
                          onPressed: () {},
                          child: const Icon(Icons.thumb_down, size: 16),
                        ),
                      ),
                      SizedBox(
                        width: 72,
                        height: 32,
                        child: TextButton(
                          focusNode: likeBtnNodes[index],
                          onPressed: () {},
                          child: const Text('点赞 12.3万'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        void openSecondLayerSheet() {
          outerMiniScaffoldKey.currentState!.showBottomSheet(
            constraints: const BoxConstraints(),
            (context) => ColoredBox(
              color: Colors.grey.shade900,
              child: MiniScaffold(
                key: innerMiniScaffoldKey,
                body: Column(
                  children: [
                    SizedBox(
                      height: 45,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('评论详情'),
                          IconButton(
                            focusNode: secondCloseNode,
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: Get.back,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: 3,
                        itemBuilder: (context, index) =>
                            buildReplyItemCard(index),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 560,
                    height: 540,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          focusNode: leftFullscreenNode,
                          onPressed: () {},
                          child: const Text('全屏'),
                        ),
                        const SizedBox(height: 24),
                        // Left-column InkWell card with an embedded TextButton
                        // AND a right-column neighbor: pressing Right must still
                        // cross to the right column rather than entering the
                        // embedded button!
                        InkWell(
                          focusNode: gridLeftCardNode,
                          onTap: () {},
                          child: SizedBox(
                            width: 300,
                            height: 110,
                            child: Align(
                              alignment: Alignment.bottomLeft,
                              child: SizedBox(
                                height: 32,
                                child: TextButton(
                                  focusNode: gridLeftEmbeddedBtnNode,
                                  onPressed: () {},
                                  child: const Text('Embedded Left Action'),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 540,
                    child: MiniScaffold(
                      key: outerMiniScaffoldKey,
                      body: Align(
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: 380,
                          height: 110,
                          child: ElevatedButton(
                            focusNode: firstLayerCommentNode,
                            autofocus: true,
                            onPressed: openSecondLayerSheet,
                            child: const Text('1st Layer Comment'),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(firstLayerCommentNode.hasPrimaryFocus, isTrue);

        // Verify left-column card with external right neighbor crosses to right
        // column instead of getting trapped in its embedded button.
        gridLeftCardNode.requestFocus();
        await tester.pumpAndSettle();
        expect(gridLeftCardNode.hasPrimaryFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(firstLayerCommentNode.hasPrimaryFocus, isTrue);
        expect(gridLeftEmbeddedBtnNode.hasPrimaryFocus, isFalse);

        // Open 2nd-layer 评论详情 -> focuses close button -> Down steps 1 card per press!
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(secondCloseNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(replyCardNodes[0].hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(replyCardNodes[1].hasPrimaryFocus, isTrue);

        // Right on Reply #1 steps across 回复 -> 查看对话 -> 点踩 -> 点赞 12.3万.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(replyBtnNodes[1].hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(viewDialogueBtnNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(hateBtnNodes[1].hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(likeBtnNodes[1].hasPrimaryFocus, isTrue);

        // Right at rightmost button stops at edge (does NOT jump to parent card).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(likeBtnNodes[1].hasPrimaryFocus, isTrue);

        // Step Left back to 查看对话 -> press Select -> opens 3rd-layer 对话列表!
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(viewDialogueBtnNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(thirdCloseNode.hasPrimaryFocus, isTrue);

        // Down in 3rd-layer 对话列表 -> dialogue card -> Right -> 回复 -> Right -> 跳转回复.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(thirdCardNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(thirdReplyBtnNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(jumpReplyBtnNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(jumpedToReplyCount, 1);

        // Back from 3rd-layer 对话列表 restores focus directly onto 查看对话!
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(viewDialogueBtnNode.hasPrimaryFocus, isTrue);

        // Down from 查看对话 steps directly to Reply #2's primary card (never
        // trapped on Reply #1's card or Reply #2's header GestureDetector).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(replyCardNodes[2].hasPrimaryFocus, isTrue);

        // Up returns to Reply #1's card -> Right -> 回复 -> Left returns to
        // Reply #1's card -> Left crosses to left column!
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(replyCardNodes[1].hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(replyBtnNodes[1].hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(replyCardNodes[1].hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(
          leftFullscreenNode.hasPrimaryFocus ||
              gridLeftCardNode.hasPrimaryFocus,
          isTrue,
        );

        // Back closes 2nd-layer 评论详情 and restores 1st-layer comment!
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(firstLayerCommentNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'embedded IconButton micro-actions stepping and userMovedFocus retention across frames',
      (tester) async {
        final FocusNode sidebarNode = FocusNode(debugLabel: 'sidebarNode');
        final FocusNode cardNode = FocusNode(debugLabel: 'cardNode');
        final FocusNode iconBtn1Node = FocusNode(debugLabel: 'iconBtn1Node');
        final FocusNode iconBtn2Node = FocusNode(debugLabel: 'iconBtn2Node');
        final FocusNode sheetCloseNode = FocusNode(
          debugLabel: 'sheetCloseNode',
        );
        final GlobalKey<MiniScaffoldState> miniScaffoldKey =
            GlobalKey<MiniScaffoldState>();

        addTearDown(() {
          sidebarNode.dispose();
          cardNode.dispose();
          iconBtn1Node.dispose();
          iconBtn2Node.dispose();
          sheetCloseNode.dispose();
        });

        void openSheet() {
          miniScaffoldKey.currentState!.showBottomSheet(
            constraints: const BoxConstraints(),
            (context) => ColoredBox(
              color: Colors.black87,
              child: SizedBox(
                height: 300,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Sheet Header'),
                    IconButton(
                      focusNode: sheetCloseNode,
                      icon: const Icon(Icons.close),
                      onPressed: Get.back,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 200,
                    child: ElevatedButton(
                      focusNode: sidebarNode,
                      onPressed: () {},
                      child: const Text('Sidebar'),
                    ),
                  ),
                  Expanded(
                    child: MiniScaffold(
                      key: miniScaffoldKey,
                      body: Center(
                        child: InkWell(
                          focusNode: cardNode,
                          onTap: openSheet,
                          child: Container(
                            width: 320,
                            height: 120,
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Card with micro-actions'),
                                const Spacer(),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      focusNode: iconBtn1Node,
                                      icon: const Icon(Icons.thumb_up),
                                      onPressed: () {},
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      focusNode: iconBtn2Node,
                                      icon: const Icon(Icons.thumb_down),
                                      onPressed: () {},
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verify stepping into and out of embedded IconButtons
        cardNode.requestFocus();
        await tester.pumpAndSettle();
        expect(cardNode.hasPrimaryFocus, isTrue);

        // Press Right -> steps into first embedded IconButton
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(iconBtn1Node.hasPrimaryFocus, isTrue);

        // Press Right -> steps to second embedded IconButton
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(iconBtn2Node.hasPrimaryFocus, isTrue);

        // Press Left -> steps back to first embedded IconButton
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(iconBtn1Node.hasPrimaryFocus, isTrue);

        // Press Left -> steps back to the parent card
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(cardNode.hasPrimaryFocus, isTrue);

        // 2. Open sheet -> focus promoted to sheetCloseNode
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(sheetCloseNode.hasPrimaryFocus, isTrue);

        // 3. Deliberately move focus to unoccluded sidebar
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(sidebarNode.hasPrimaryFocus, isTrue);

        // Multiple frames / rebuilds while sheet remains open:
        // userMovedFocus must NOT be wiped out; focus must remain on sidebar
        for (int i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          expect(sidebarNode.hasPrimaryFocus, isTrue);
        }

        // 4. Press Back to close the sheet -> restores focus to cardNode
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(cardNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'SliverPinnedHeader and SliverFloatingHeaderWidget do not hijack upward D-pad scrolling and half-scrolled cards do not leak initial focus to embedded buttons',
      (tester) async {
        final FocusNode closeNode = FocusNode(debugLabel: 'closeNode');
        final FocusNode firstFloorNode = FocusNode(debugLabel: 'firstFloor');
        final FocusNode firstFloorReplyBtn = FocusNode(
          debugLabel: 'firstFloorReplyBtn',
        );
        final FocusNode firstFloorLikeBtn = FocusNode(
          debugLabel: 'firstFloorLikeBtn',
        );
        final FocusNode pinnedSortNode = FocusNode(
          debugLabel: 'pinnedSortNode',
        );
        final List<FocusNode> replyCardNodes = List<FocusNode>.generate(
          5,
          (i) => FocusNode(debugLabel: 'replyCard_$i'),
        );
        final List<FocusNode> replyBtnNodes = List<FocusNode>.generate(
          5,
          (i) => FocusNode(debugLabel: 'replyBtn_$i'),
        );
        final List<FocusNode> likeBtnNodes = List<FocusNode>.generate(
          5,
          (i) => FocusNode(debugLabel: 'likeBtn_$i'),
        );
        final ScrollController scrollController = ScrollController();

        addTearDown(() {
          closeNode.dispose();
          firstFloorNode.dispose();
          firstFloorReplyBtn.dispose();
          firstFloorLikeBtn.dispose();
          pinnedSortNode.dispose();
          for (final n in replyCardNodes) {
            n.dispose();
          }
          for (final n in replyBtnNodes) {
            n.dispose();
          }
          for (final n in likeBtnNodes) {
            n.dispose();
          }
          scrollController.dispose();
        });

        Widget buildReplyCard({
          required FocusNode cardNode,
          required FocusNode replyBtnNode,
          required FocusNode likeBtnNode,
          required String title,
        }) {
          return InkWell(
            focusNode: cardNode,
            onTap: () {},
            child: SizedBox(
              height: 120,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title),
                    const Spacer(),
                    Row(
                      children: [
                        SizedBox(
                          height: 32,
                          child: TextButton(
                            focusNode: replyBtnNode,
                            onPressed: () {},
                            child: const Text('回复'),
                          ),
                        ),
                        const Spacer(),
                        SizedBox(
                          height: 32,
                          child: TextButton(
                            focusNode: likeBtnNode,
                            onPressed: () {},
                            child: const Text('点赞'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 400,
                  height: 360,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 45,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('评论详情'),
                            IconButton(
                              focusNode: closeNode,
                              autofocus: true,
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: CustomScrollView(
                          controller: scrollController,
                          slivers: [
                            SliverToBoxAdapter(
                              child: buildReplyCard(
                                cardNode: firstFloorNode,
                                replyBtnNode: firstFloorReplyBtn,
                                likeBtnNode: firstFloorLikeBtn,
                                title: 'First floor comment',
                              ),
                            ),
                            SliverPinnedHeader(
                              child: ColoredBox(
                                color: Colors.black,
                                child: SizedBox(
                                  height: 36,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('相关回复共5条'),
                                      SizedBox(
                                        height: 34,
                                        child: TextButton.icon(
                                          focusNode: pinnedSortNode,
                                          onPressed: () {},
                                          icon: const Icon(
                                            Icons.sort,
                                            size: 16,
                                          ),
                                          label: const Text('按热度'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SliverList.builder(
                              itemCount: 5,
                              itemBuilder: (context, index) => buildReplyCard(
                                cardNode: replyCardNodes[index],
                                replyBtnNode: replyBtnNodes[index],
                                likeBtnNode: likeBtnNodes[index],
                                title: 'Reply #$index',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(closeNode.hasPrimaryFocus, isTrue);

        // Step Down from closeNode -> firstFloor -> pinnedSortNode -> reply_0 -> reply_1 -> reply_2 -> reply_3.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(firstFloorNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(pinnedSortNode.hasPrimaryFocus, isTrue);

        for (int i = 0; i <= 3; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(replyCardNodes[i].hasPrimaryFocus, isTrue);
        }
        expect(scrollController.offset, greaterThan(150.0));

        // Now press Up repeatedly: must step reply_3 -> reply_2 -> reply_1 -> reply_0 -> pinnedSortNode -> firstFloor -> closeNode
        // without pinnedSortNode hijacking upward focus while scrolled down!
        for (int i = 2; i >= 0; i--) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          expect(
            replyCardNodes[i].hasPrimaryFocus,
            isTrue,
            reason:
                'Expected replyCard_$i after pressing Up from reply_${i + 1}',
          );
          expect(pinnedSortNode.hasPrimaryFocus, isFalse);
        }

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(pinnedSortNode.hasPrimaryFocus, isTrue);
        // Focusing pinnedSortNode must scroll CustomScrollView back to
        // precedingScrollExtent (120.0) so replyCard_0 is no longer occluded
        // behind the pinned header!
        expect(scrollController.offset, closeTo(120.0, 0.5));

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(firstFloorNode.hasPrimaryFocus, isTrue);
        expect(scrollController.offset, closeTo(0.0, 0.5));

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(closeNode.hasPrimaryFocus, isTrue);

        // Position scroll offset so firstFloorNode is half-scrolled off the top:
        // its vertical center (y = 60 in scroll coords) is above viewportTop (scrollOffset = 75),
        // while its bottom-row 回复 button (y = 80..112 in scroll coords) is still visible!
        scrollController.jumpTo(75.0);
        await tester.pumpAndSettle();

        final Element scrollViewElement = tester.element(
          find.byType(CustomScrollView),
        );
        final policy = TvFocusTraversalPolicy();
        final FocusNode? initialInList = policy.findFirstFocusInSubtree(
          scrollViewElement,
          FocusManager.instance.rootScope,
        );
        // Must pick a primary control (pinnedSortNode or replyCardNodes[0]),
        // NEVER firstFloorReplyBtn (an embedded secondary button of the half-scrolled card).
        expect(initialInList, isNot(equals(firstFloorReplyBtn)));
        expect(
          initialInList == pinnedSortNode || initialInList == replyCardNodes[0],
          isTrue,
        );

        // Also verify SliverFloatingHeaderWidget (used in 1st-layer VideoReplyPanel)
        // with an external TabBar (简介 / 评论) above it and a left-column control:
        // 1) Does not hijack upward D-pad traversal when floating back into view;
        // 2) Scrolls CustomScrollView back to 0.0 when floatingSortNode is focused;
        // 3) Exits upward from floatingSortNode to the external TabBar even if
        //    scrolled down when floatingSortNode is focused.
        final FocusNode leftPlayerNode = FocusNode(
          debugLabel: 'leftPlayerNode',
        );
        final FocusNode tabIntroNode = FocusNode(debugLabel: 'tabIntroNode');
        final FocusNode tabCommentNode = FocusNode(
          debugLabel: 'tabCommentNode',
        );
        final FocusNode floatingSortNode = FocusNode(
          debugLabel: 'floatingSortNode',
        );
        final List<FocusNode> commentNodes = List<FocusNode>.generate(
          5,
          (i) => FocusNode(debugLabel: 'comment_$i'),
        );
        final List<FocusNode> commentReplyBtns = List<FocusNode>.generate(
          5,
          (i) => FocusNode(debugLabel: 'commentReplyBtn_$i'),
        );
        final List<FocusNode> commentLikeBtns = List<FocusNode>.generate(
          5,
          (i) => FocusNode(debugLabel: 'commentLikeBtn_$i'),
        );
        final ScrollController floatingScrollController = ScrollController();
        addTearDown(() {
          leftPlayerNode.dispose();
          tabIntroNode.dispose();
          tabCommentNode.dispose();
          floatingSortNode.dispose();
          for (final n in commentNodes) {
            n.dispose();
          }
          for (final n in commentReplyBtns) {
            n.dispose();
          }
          for (final n in commentLikeBtns) {
            n.dispose();
          }
          floatingScrollController.dispose();
        });

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 200,
                    height: 346,
                    child: Align(
                      alignment: const Alignment(0, -0.65),
                      child: ElevatedButton(
                        focusNode: leftPlayerNode,
                        onPressed: () {},
                        child: const Text('全屏'),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 346,
                    child: Column(
                      children: [
                        SizedBox(
                          height: 46,
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  focusNode: tabIntroNode,
                                  onTap: () {},
                                  child: const Center(child: Text('简介')),
                                ),
                              ),
                              Expanded(
                                child: InkWell(
                                  focusNode: tabCommentNode,
                                  onTap: () {},
                                  child: const Center(child: Text('评论 100')),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: CustomScrollView(
                            controller: floatingScrollController,
                            slivers: [
                              SliverFloatingHeaderWidget(
                                backgroundColor: Colors.black,
                                child: SizedBox(
                                  height: 36,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('100条回复'),
                                      SizedBox(
                                        height: 34,
                                        child: TextButton.icon(
                                          focusNode: floatingSortNode,
                                          autofocus: true,
                                          onPressed: () {},
                                          icon: const Icon(
                                            Icons.sort,
                                            size: 16,
                                          ),
                                          label: const Text('按热度'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SliverList.builder(
                                itemCount: 5,
                                itemBuilder: (context, index) => buildReplyCard(
                                  cardNode: commentNodes[index],
                                  replyBtnNode: commentReplyBtns[index],
                                  likeBtnNode: commentLikeBtns[index],
                                  title: 'Comment #$index',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(floatingSortNode.hasPrimaryFocus, isTrue);

        for (int i = 0; i <= 3; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(commentNodes[i].hasPrimaryFocus, isTrue);
        }
        expect(floatingScrollController.offset, greaterThan(150.0));

        for (int i = 2; i >= 0; i--) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          expect(
            commentNodes[i].hasPrimaryFocus,
            isTrue,
            reason:
                'Expected comment_$i after pressing Up from comment_${i + 1}',
          );
          expect(floatingSortNode.hasPrimaryFocus, isFalse);
        }

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(floatingSortNode.hasPrimaryFocus, isTrue);
        // Focusing floatingSortNode must scroll CustomScrollView back to 0.0!
        expect(floatingScrollController.offset, closeTo(0.0, 0.5));

        // Pressing Up from floatingSortNode must exit CustomScrollView to the
        // external TabBar (tabCommentNode).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(tabCommentNode.hasPrimaryFocus, isTrue);

        // Even if floatingScrollController is scrolled down (e.g. 200px) while
        // floatingSortNode is focused, D-pad Up must still reach tabCommentNode,
        // D-pad Left must reach leftPlayerNode, and D-pad Down must reach the
        // visible comment below the floating header.
        floatingScrollController.jumpTo(200.0);
        await tester.pumpAndSettle();
        floatingSortNode.requestFocus();
        await tester.pump();
        expect(floatingSortNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(tabCommentNode.hasPrimaryFocus, isTrue);

        floatingScrollController.jumpTo(200.0);
        await tester.pumpAndSettle();
        floatingSortNode.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(leftPlayerNode.hasPrimaryFocus, isTrue);

        floatingScrollController.jumpTo(200.0);
        await tester.pumpAndSettle();
        floatingSortNode.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(commentNodes[2].hasPrimaryFocus, isTrue);

        // Also verify when SliverFloatingHeaderWidget is visibly floating in
        // the viewport at scrollOffset ~200 (after scrolling down to 240 and
        // dragging upward by 40px so effectiveScrollOffset == 0).
        floatingScrollController.jumpTo(240.0);
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(CustomScrollView).last,
          const Offset(0.0, 60.0),
        );
        await tester.pumpAndSettle();
        expect(floatingScrollController.offset, closeTo(200.0, 5.0));
        floatingSortNode.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(leftPlayerNode.hasPrimaryFocus, isTrue);

        floatingSortNode.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(tabCommentNode.hasPrimaryFocus, isTrue);

        floatingSortNode.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(commentNodes[2].hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'compact item partially under SliverPinnedHeader can traverse Up to header and tall viewport-filling comment card receives primary focus',
      (tester) async {
        // Part 1: Compact reply item (height 50px) partially scrolled behind
        // SliverPinnedHeader (height 36px) so reply_0.bottom < pinnedHeader.boxRect.top + 36
        // and even when reply_0 is almost completely behind pinnedHeader, pressing
        // Up from reply_0 reaches pinnedSortNode without coordinate-space culling.
        final FocusNode firstFloorNode = FocusNode(debugLabel: 'firstFloor');
        final FocusNode pinnedSortNode = FocusNode(debugLabel: 'pinnedSort');
        final FocusNode compactReply0 = FocusNode(debugLabel: 'compactReply0');
        final FocusNode compactReply1 = FocusNode(debugLabel: 'compactReply1');
        final ScrollController scrollController = ScrollController();

        // Part 2: Tall root comment card (height 650px > 2x viewport height 300px)
        // with embedded secondary buttons at the top of CustomScrollView.
        final FocusNode leftButtonNode = FocusNode(debugLabel: 'leftButton');
        final FocusNode tallCardNode = FocusNode(debugLabel: 'tallCard');
        final FocusNode tallCardReplyBtn = FocusNode(
          debugLabel: 'tallCardReplyBtn',
        );
        final FocusNode tallCardLikeBtn = FocusNode(
          debugLabel: 'tallCardLikeBtn',
        );

        addTearDown(() {
          firstFloorNode.dispose();
          pinnedSortNode.dispose();
          compactReply0.dispose();
          compactReply1.dispose();
          scrollController.dispose();
          leftButtonNode.dispose();
          tallCardNode.dispose();
          tallCardReplyBtn.dispose();
          tallCardLikeBtn.dispose();
        });

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 300,
                child: CustomScrollView(
                  controller: scrollController,
                  slivers: [
                    SliverToBoxAdapter(
                      child: InkWell(
                        focusNode: firstFloorNode,
                        onTap: () {},
                        child: const SizedBox(
                          height: 120,
                          child: Text('First floor'),
                        ),
                      ),
                    ),
                    SliverPinnedHeader(
                      child: ColoredBox(
                        color: Colors.black,
                        child: SizedBox(
                          height: 36,
                          child: TextButton(
                            focusNode: pinnedSortNode,
                            onPressed: () {},
                            child: const Text('按热度'),
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: InkWell(
                        focusNode: compactReply0,
                        onTap: () {},
                        child: const SizedBox(
                          height: 50,
                          child: Text('Compact Reply 0'),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: InkWell(
                        focusNode: compactReply1,
                        onTap: () {},
                        child: const SizedBox(
                          height: 400,
                          child: Text('Reply 1'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Scroll to 156.0 so pinnedSortNode is pinned at y = 0..36 (scroll-order y = -36..0)
        // and compactReply0 is at y = 0..50 (scroll-order y = 0..50).
        scrollController.jumpTo(156.0);
        await tester.pumpAndSettle();
        compactReply0.requestFocus();
        await tester.pumpAndSettle();
        expect(compactReply0.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(pinnedSortNode.hasPrimaryFocus, isTrue);
        expect(scrollController.offset, closeTo(120.0, 0.5));

        // Now test Part 2: Tall viewport-filling comment card (height 650px in
        // a 300px viewport) with an embedded 回复 button at y = 40..72 (inside viewport)
        // and a 点赞 button at the bottom.
        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 200,
                    height: 300,
                    child: Center(
                      child: ElevatedButton(
                        focusNode: leftButtonNode,
                        autofocus: true,
                        onPressed: () {},
                        child: const Text('左侧按钮'),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 300,
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: InkWell(
                            focusNode: tallCardNode,
                            onTap: () {},
                            child: SizedBox(
                              height: 650,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 40),
                                  SizedBox(
                                    height: 32,
                                    child: TextButton(
                                      focusNode: tallCardReplyBtn,
                                      onPressed: () {},
                                      child: const Text('回复'),
                                    ),
                                  ),
                                  const Spacer(),
                                  SizedBox(
                                    height: 32,
                                    child: TextButton(
                                      focusNode: tallCardLikeBtn,
                                      onPressed: () {},
                                      child: const Text('点赞'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(leftButtonNode.hasPrimaryFocus, isTrue);

        // Pressing D-pad Right from leftButtonNode into the CustomScrollView
        // must focus tallCardNode (the primary comment card filling 100% of the
        // viewport), NOT fail to enter the scrollable or land on tallCardReplyBtn.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(tallCardNode.hasPrimaryFocus, isTrue);

        // Also verify findFirstFocusInSubtree on the CustomScrollView picks
        // tallCardNode rather than tallCardReplyBtn.
        final Element tallScrollElement = tester.element(
          find.byType(CustomScrollView),
        );
        final FocusNode? firstInTall = TvFocusTraversalPolicy()
            .findFirstFocusInSubtree(
              tallScrollElement,
              FocusManager.instance.rootScope,
            );
        expect(firstInTall, equals(tallCardNode));
      },
    );

    testWidgets(
      'Down and Up walk every section of a vertical list of horizontal lists '
      'with focus on screen (M13.0a, bug 1)',
      (tester) async {
        const int sections = 6;
        const int cardsPerSection = 8;
        final headers = List.generate(
          sections,
          (s) => FocusNode(debugLabel: 'header_$s'),
        );
        final cards = List.generate(
          sections,
          (s) => List.generate(
            cardsPerSection,
            (c) => FocusNode(debugLabel: 'card_${s}_$c'),
          ),
        );
        final outer = ScrollController();
        addTearDown(() {
          outer.dispose();
          for (final node in [...headers, ...cards.expand((row) => row)]) {
            node.dispose();
          }
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                // The layout of lib/pages/mine/view.dart.
                body: ListView(
                  controller: outer,
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    for (int s = 0; s < sections; s++)
                      Column(
                        children: [
                          ListTile(
                            focusNode: headers[s],
                            onTap: () {},
                            title: Text('section $s'),
                          ),
                          SizedBox(
                            height: 180,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                              itemCount: cardsPerSection,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 14),
                              itemBuilder: (_, c) => SizedBox(
                                width: 180,
                                child: InkWell(
                                  focusNode: cards[s][c],
                                  onTap: () {},
                                  child: Text('card $s $c'),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        headers[0].requestFocus();
        await tester.pumpAndSettle();

        // A header is row 2s and its cards are row 2s + 1.
        int focusedRow() {
          final FocusNode node = FocusManager.instance.primaryFocus!;
          final int header = headers.indexOf(node);
          if (header != -1) return header * 2;
          return cards.indexWhere((row) => row.contains(node)) * 2 + 1;
        }

        Future<void> expectStep(
          LogicalKeyboardKey key,
          int expectedRow,
        ) async {
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
          final FocusNode node = FocusManager.instance.primaryFocus!;
          expect(focusedRow(), expectedRow, reason: '$node');
          _expectOnScreen(tester, node);
          _expectRingOn(tester, node);
        }

        const int lastRow = sections * 2 - 1;
        for (int row = 1; row <= lastRow; row++) {
          await expectStep(LogicalKeyboardKey.arrowDown, row);
        }
        expect(outer.offset, outer.position.maxScrollExtent);
        expect(outer.offset, greaterThan(0.0));

        for (int row = lastRow - 1; row >= 0; row--) {
          await expectStep(LogicalKeyboardKey.arrowUp, row);
        }
        expect(outer.offset, 0.0);
      },
    );

    testWidgets(
      'a card in a list that cannot scroll is still revealed by the list '
      'around it (M13.0a)',
      (tester) async {
        final title = FocusNode(debugLabel: 'title');
        final rows = List.generate(
          12,
          (i) => FocusNode(debugLabel: 'row_$i'),
        );
        final outer = ScrollController();
        addTearDown(() {
          outer.dispose();
          title.dispose();
          for (final node in rows) {
            node.dispose();
          }
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: ListView(
                  controller: outer,
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    ListTile(focusNode: title, onTap: () {}),
                    ListView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (final node in rows)
                          SizedBox(
                            height: 100,
                            child: InkWell(
                              focusNode: node,
                              onTap: () {},
                              child: Text('${node.debugLabel}'),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        title.requestFocus();
        await tester.pumpAndSettle();

        for (final node in rows) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(node.hasPrimaryFocus, isTrue);
          _expectOnScreen(tester, node);
          _expectRingOn(tester, node);
        }
        expect(outer.offset, greaterThan(0.0));
      },
    );

    testWidgets(
      'Up onto a card cut off by the right edge scrolls the row to show it '
      '(M13.0b, bug 5)',
      (tester) async {
        final button = FocusNode(debugLabel: 'button');
        final cards = List.generate(
          6,
          (i) => FocusNode(debugLabel: 'card_$i'),
        );
        final row = ScrollController();
        addTearDown(() {
          row.dispose();
          button.dispose();
          for (final node in cards) {
            node.dispose();
          }
        });

        await tester.pumpWidget(
          _cardRowWithButton(
            row: row,
            cards: cards,
            button: button,
            buttonBelowRow: true,
          ),
        );
        button.requestFocus();
        await tester.pumpAndSettle();
        expect(cards[2].rect.right, greaterThan(800.0));

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(cards[2].hasPrimaryFocus, isTrue);
        _expectOnScreen(tester, cards[2]);
        _expectRingOn(tester, cards[2]);
      },
    );

    testWidgets(
      'Down onto a card cut off by the left edge scrolls the row to show it '
      '(M13.0b, bug 5)',
      (tester) async {
        final button = FocusNode(debugLabel: 'button');
        final cards = List.generate(
          6,
          (i) => FocusNode(debugLabel: 'card_$i'),
        );
        final row = ScrollController(initialScrollOffset: 100.0);
        addTearDown(() {
          row.dispose();
          button.dispose();
          for (final node in cards) {
            node.dispose();
          }
        });

        await tester.pumpWidget(
          _cardRowWithButton(
            row: row,
            cards: cards,
            button: button,
            buttonBelowRow: false,
          ),
        );
        button.requestFocus();
        await tester.pumpAndSettle();
        expect(cards[0].rect.left, lessThan(0.0));

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(cards[0].hasPrimaryFocus, isTrue);
        _expectOnScreen(tester, cards[0]);
        _expectRingOn(tester, cards[0]);
      },
    );
  });

  group('viewport follows the scaled root view (M10, R9)', () {
    setUp(() {
      TvPlatform.setTvModeForTesting(true);
    });

    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    // ScaledWidgetsFlutterBinding lays the tree out in
    // `physicalSize / (devicePixelRatio * uiScale)`, while View.physicalSize and
    // View.devicePixelRatio stay the platform values. The tests model that by
    // giving the root RenderView a layout size that differs from
    // `physicalSize / devicePixelRatio` (1920x1080 here).
    Future<void> pumpScaledRoot(
      WidgetTester tester, {
      required Size layoutSize,
      required Map<FocusNode, Offset> buttons,
      required FocusNode autofocusNode,
    }) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.binding.setSurfaceSize(layoutSize);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: TvNavigation(
            child: Scaffold(
              body: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final MapEntry<FocusNode, Offset> entry
                      in buttons.entries)
                    Positioned(
                      left: entry.value.dx,
                      top: entry.value.dy,
                      width: 200,
                      height: 80,
                      child: ElevatedButton(
                        focusNode: entry.key,
                        autofocus: entry.key == autofocusNode,
                        onPressed: () {},
                        child: Text(entry.key.debugLabel ?? ''),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'uiScale < 1: controls in the right and bottom band beyond physicalSize / devicePixelRatio stay reachable',
      (tester) async {
        final top = FocusNode(debugLabel: 'top');
        final right = FocusNode(debugLabel: 'right');
        final bottom = FocusNode(debugLabel: 'bottom');
        addTearDown(() {
          top.dispose();
          right.dispose();
          bottom.dispose();
        });

        // uiScale 0.8: 1920x1080 / 0.8 = 2400x1350 of layout space.
        await pumpScaledRoot(
          tester,
          layoutSize: const Size(2400, 1350),
          buttons: {
            top: const Offset(100, 100),
            right: const Offset(2100, 100),
            bottom: const Offset(100, 1200),
          },
          autofocusNode: top,
        );
        expect(top.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(right.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(top.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(bottom.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(top.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'uiScale < 1: focus on a control in the outer band is kept, not recovered away',
      (tester) async {
        final top = FocusNode(debugLabel: 'top');
        final right = FocusNode(debugLabel: 'right');
        addTearDown(() {
          top.dispose();
          right.dispose();
        });

        await pumpScaledRoot(
          tester,
          layoutSize: const Size(2400, 1350),
          buttons: {
            top: const Offset(100, 100),
            right: const Offset(2100, 100),
          },
          autofocusNode: right,
        );

        // The first frames after autofocus run focus recovery for unfocusable
        // nodes: focus must still be where it was put.
        expect(right.hasPrimaryFocus, isTrue);
        await tester.pump(const Duration(milliseconds: 200));
        expect(right.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'uiScale > 1: controls beyond the layout space but inside physicalSize / devicePixelRatio are not reachable',
      (tester) async {
        final top = FocusNode(debugLabel: 'top');
        final offscreen = FocusNode(debugLabel: 'offscreen');
        addTearDown(() {
          top.dispose();
          offscreen.dispose();
        });

        // uiScale 1.25: 1920x1080 / 1.25 = 1536x864 of layout space, so a
        // control at x = 1700 is off screen even though 1700 < 1920.
        await pumpScaledRoot(
          tester,
          layoutSize: const Size(1536, 864),
          buttons: {
            top: const Offset(100, 100),
            offscreen: const Offset(1700, 100),
          },
          autofocusNode: top,
        );
        expect(top.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(offscreen.hasPrimaryFocus, isFalse);
        expect(top.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'uiScale == 1: controls beyond the right edge stay unreachable',
      (tester) async {
        final top = FocusNode(debugLabel: 'top');
        final offscreen = FocusNode(debugLabel: 'offscreen');
        addTearDown(() {
          top.dispose();
          offscreen.dispose();
        });

        await pumpScaledRoot(
          tester,
          layoutSize: const Size(1920, 1080),
          buttons: {
            top: const Offset(100, 100),
            offscreen: const Offset(2000, 100),
          },
          autofocusNode: top,
        );
        expect(top.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(offscreen.hasPrimaryFocus, isFalse);
        expect(top.hasPrimaryFocus, isTrue);
      },
    );
  });

  group('inline sheet bookkeeping cost (M10, R13)', () {
    setUp(() {
      TvPlatform.setTvModeForTesting(true);
    });

    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    testWidgets(
      'a sheet with nothing focusable is not re-walked every frame while it stays open',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final miniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final leftNode = FocusNode(debugLabel: 'left');
        final counter = _VisitCounter();
        addTearDown(leftNode.dispose);

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 560,
                    height: 540,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          focusNode: leftNode,
                          onPressed: () {},
                          child: const Text('全屏'),
                        ),
                        // Stands in for the video texture and danmaku: keeps a
                        // frame scheduled, as in a playing player.
                        const SizedBox(
                          width: 200,
                          child: LinearProgressIndicator(),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 540,
                    child: MiniScaffold(
                      key: miniScaffoldKey,
                      body: Center(
                        child: GestureDetector(
                          onTap: () {
                            miniScaffoldKey.currentState!.showBottomSheet(
                              enableDrag: false,
                              constraints: const BoxConstraints(),
                              (context) => _VisitCountingWidget(
                                counter: counter,
                                child: const ColoredBox(
                                  color: Colors.black,
                                  child: Center(child: Text('Zero Focusables')),
                                ),
                              ),
                            );
                          },
                          child: const SizedBox(
                            width: 180,
                            height: 60,
                            child: Center(child: Text('Image Thumbnail')),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        expect(find.text('Zero Focusables'), findsOneWidget);

        // Sixty idle frames with the sheet open. Probing the sheet walks its
        // whole subtree, so the walks are counted through the sheet's content.
        counter.visits = 0;
        for (int i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(
          counter.visits,
          lessThan(10),
          reason:
              'the sheet subtree was walked ${counter.visits} times in 60 frames',
        );
        expect(leftNode.hasPrimaryFocus, isFalse);

        // Back still closes the sheet.
        await tester.binding.handlePopRoute();
        for (int i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.text('Zero Focusables'), findsNothing);
      },
    );
  });

  group('route focus layers (M10: popup routes in the shared stack)', () {
    setUp(() {
      TvPlatform.setTvModeForTesting(true);
    });

    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    testWidgets(
      'a popup menu opened inside a dialog hands focus back to the dialog control, then to the page control',
      (tester) async {
        final pageTile = FocusNode(debugLabel: 'pageTile');
        final dialogTile = FocusNode(debugLabel: 'dialogTile');
        addTearDown(() {
          pageTile.dispose();
          dialogTile.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Builder(
              builder: (pageContext) => Scaffold(
                body: ListTile(
                  focusNode: pageTile,
                  autofocus: true,
                  title: const Text('页面项'),
                  onTap: () => showDialog<void>(
                    context: pageContext,
                    builder: (dialogContext) => AlertDialog(
                      content: ListTile(
                        focusNode: dialogTile,
                        title: const Text('对话框项'),
                        onTap: () => showMenu<int>(
                          context: dialogContext,
                          requestFocus: false,
                          position: const RelativeRect.fromLTRB(
                            100,
                            100,
                            100,
                            100,
                          ),
                          items: const [
                            PopupMenuItem<int>(value: 1, child: Text('菜单项1')),
                            PopupMenuItem<int>(value: 2, child: Text('菜单项2')),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(pageTile.hasPrimaryFocus, isTrue);

        bool onMenuItem(String label) {
          final FocusNode? primary = FocusManager.instance.primaryFocus;
          if (primary == null || primary is FocusScopeNode) return false;
          return find
              .descendant(
                of: find.byElementPredicate((e) => e == primary.context),
                matching: find.text(label),
              )
              .evaluate()
              .isNotEmpty;
        }

        // Page control -> dialog (its scope takes focus on its own).
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(find.text('对话框项'), findsOneWidget);
        expect(dialogTile.hasPrimaryFocus, isTrue);

        // Dialog control -> popup menu that never asks for focus.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(find.text('菜单项1'), findsOneWidget);
        expect(onMenuItem('菜单项1'), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(onMenuItem('菜单项2'), isTrue);

        // Closing the menu returns to the dialog control, not the page.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('菜单项1'), findsNothing);
        expect(find.text('对话框项'), findsOneWidget);
        expect(dialogTile.hasPrimaryFocus, isTrue);
        expect(pageTile.hasPrimaryFocus, isFalse);

        // Closing the dialog returns to the page control.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('对话框项'), findsNothing);
        expect(pageTile.hasPrimaryFocus, isTrue);
      },
    );

    // The player page is pushed over the home page and builds its controls a
    // while later. Until they exist, its scope is active while focus is still
    // behind it, which is what a popup that has not taken focus looks like.
    // A page takes focus itself, so it must not be held as a layer afterwards:
    // the sheet code parks focus on the scope while a sheet loads, and a layer
    // would read that as "focus left" and pull it to the page's first control.
    // Frames keep coming, as they do during playback.
    testWidgets(
      'a page pushed over another is not a focus layer: a sheet that is still loading holds focus instead of the page pulling it to its first control',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final homeButton = FocusNode(debugLabel: 'home_button');
        final fullscreen = FocusNode(debugLabel: 'left_fullscreen');
        final trigger = FocusNode(debugLabel: 'comment_trigger');
        final follow = FocusNode(debugLabel: 'sheet_follow');
        final miniScaffoldKey = GlobalKey<MiniScaffoldState>();
        final ready = ValueNotifier<bool>(false);
        addTearDown(() {
          homeButton.dispose();
          fullscreen.dispose();
          trigger.dispose();
          follow.dispose();
          ready.dispose();
        });

        bool loaded = false;
        StateSetter? setSheetState;

        void openLoadingSheet() {
          loaded = false;
          miniScaffoldKey.currentState!.showBottomSheet(
            constraints: const BoxConstraints(),
            (context) => StatefulBuilder(
              builder: (context, setState) {
                setSheetState = setState;
                return ColoredBox(
                  color: Colors.grey.shade900,
                  child: loaded
                      ? Column(
                          children: [
                            FilledButton(
                              focusNode: follow,
                              onPressed: () {},
                              child: const Text('关注'),
                            ),
                          ],
                        )
                      : const Center(
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: CircularProgressIndicator(value: 0.4),
                          ),
                        ),
                );
              },
            ),
          );
        }

        Widget videoPage() => Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: ready,
            builder: (context, isReady, _) => !isReady
                ? const SizedBox.expand()
                : Row(
                    children: [
                      SizedBox(
                        width: 560,
                        height: 540,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Stands in for the video texture.
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(),
                            ),
                            ElevatedButton(
                              focusNode: fullscreen,
                              onPressed: () {},
                              child: const Text('全屏'),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 400,
                        height: 540,
                        child: MiniScaffold(
                          key: miniScaffoldKey,
                          // A comment card in the body, which the sheet covers.
                          body: Center(
                            child: InkWell(
                              focusNode: trigger,
                              onTap: openLoadingSheet,
                              child: const Padding(
                                padding: EdgeInsets.all(12),
                                child: Text('评论'),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        );

        Future<void> pumpFrames(int count) async {
          for (int i = 0; i < count; i++) {
            await tester.pump(const Duration(milliseconds: 50));
          }
        }

        await tester.pumpWidget(
          GetMaterialApp(
            navigatorObservers: [TvNavigationObserver()],
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Center(
                child: ElevatedButton(
                  focusNode: homeButton,
                  autofocus: true,
                  onPressed: () => Get.to<void>(videoPage),
                  child: const Text('打开视频页'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(homeButton.hasPrimaryFocus, isTrue);

        // The page is pushed empty: nothing on it can take focus yet.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await pumpFrames(12);

        // Its controls arrive; focus goes to the first one, and the user then
        // moves on to the comment.
        ready.value = true;
        await pumpFrames(4);
        expect(fullscreen.hasPrimaryFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await pumpFrames(2);
        expect(trigger.hasPrimaryFocus, isTrue);

        // The sheet opens with nothing to focus yet. Focus is held, not handed
        // to the first control of the page.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await pumpFrames(20);
        expect(fullscreen.hasPrimaryFocus, isFalse);
        expect(follow.hasPrimaryFocus, isFalse);

        // The content arrives and takes focus.
        setSheetState!(() {
          loaded = true;
        });
        await pumpFrames(2);
        expect(follow.hasPrimaryFocus, isTrue);

        // Back closes the sheet, then the page; each gives focus back.
        await tester.binding.handlePopRoute();
        await pumpFrames(12);
        expect(trigger.hasPrimaryFocus, isTrue);

        await tester.binding.handlePopRoute();
        await pumpFrames(12);
        expect(homeButton.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'a popup menu opened on a pushed page still takes focus and hands it back to the control on that page',
      (tester) async {
        final homeButton = FocusNode(debugLabel: 'home_button');
        final pageTile = FocusNode(debugLabel: 'page_tile');
        addTearDown(() {
          homeButton.dispose();
          pageTile.dispose();
        });

        await tester.pumpWidget(
          GetMaterialApp(
            navigatorObservers: [TvNavigationObserver()],
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Center(
                child: ElevatedButton(
                  focusNode: homeButton,
                  autofocus: true,
                  onPressed: () => Get.to<void>(
                    () => Builder(
                      builder: (pageContext) => Scaffold(
                        body: ListTile(
                          focusNode: pageTile,
                          autofocus: true,
                          title: const Text('页面项'),
                          onTap: () => showMenu<int>(
                            context: pageContext,
                            requestFocus: false,
                            position: const RelativeRect.fromLTRB(
                              100,
                              100,
                              100,
                              100,
                            ),
                            items: const [
                              PopupMenuItem<int>(
                                value: 1,
                                child: Text('菜单项1'),
                              ),
                              PopupMenuItem<int>(
                                value: 2,
                                child: Text('菜单项2'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('打开页面'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(pageTile.hasPrimaryFocus, isTrue);

        bool onMenuItem(String label) {
          final FocusNode? primary = FocusManager.instance.primaryFocus;
          if (primary == null || primary is FocusScopeNode) return false;
          return find
              .descendant(
                of: find.byElementPredicate((e) => e == primary.context),
                matching: find.text(label),
              )
              .evaluate()
              .isNotEmpty;
        }

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(find.text('菜单项1'), findsOneWidget);
        expect(onMenuItem('菜单项1'), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('菜单项1'), findsNothing);
        expect(pageTile.hasPrimaryFocus, isTrue);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(homeButton.hasPrimaryFocus, isTrue);
      },
    );
  });

  group('overlay dialogs outside the Navigator (M10, SmartDialog)', () {
    late FocusNode versionNode;
    late FocusNode otherNode;
    late FocusNode linkNode;
    late FocusNode cancelNode;
    late FocusNode updateNode;
    late FocusNode grantNode;

    setUp(() {
      TvPlatform.setTvModeForTesting(true);
      versionNode = FocusNode(debugLabel: 'version');
      otherNode = FocusNode(debugLabel: 'other');
      linkNode = FocusNode(debugLabel: 'link');
      cancelNode = FocusNode(debugLabel: 'cancel');
      updateNode = FocusNode(debugLabel: 'update');
      grantNode = FocusNode(debugLabel: 'grant');
      // Disposed while the test's FocusManager is still alive, as in the other
      // groups; a group-level tearDown runs too late for that.
      addTearDown(() {
        for (final FocusNode node in [
          versionNode,
          otherNode,
          linkNode,
          cancelNode,
          updateNode,
          grantNode,
        ]) {
          node.dispose();
        }
      });
    });

    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    // Mirrors MyApp._builder: FlutterSmartDialog.init(builder: ...) passes the
    // builder a FlutterSmartDialog that wraps the Navigator, and TvNavigation
    // sits outside all of it, so overlay entries and the Navigator are
    // siblings below TvNavigation.
    Widget buildApp(Widget home) => MaterialApp(
      navigatorObservers: [FlutterSmartDialog.observer],
      builder: FlutterSmartDialog.init(
        builder: (BuildContext context, Widget? child) => TvNavigation(
          child: MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.noScaling),
            child: child!,
          ),
        ),
      ),
      home: home,
    );

    // An /about-like page: a tile that opens the dialog (after an awaited
    // Future, like Update.checkUpdate) and another tile below it.
    Widget aboutPage({
      Future<void> Function()? onVersionTap,
      bool autofocus = true,
    }) => Scaffold(
      body: ListView(
        children: [
          ListTile(
            focusNode: versionNode,
            autofocus: autofocus,
            title: const Text('版本'),
            // A ListTile without onTap is not focusable.
            onTap: onVersionTap ?? () {},
          ),
          ListTile(
            focusNode: otherNode,
            title: const Text('检查更新'),
            onTap: () {},
          ),
        ],
      ),
    );

    // The 🎉 发现新版本 dialog from lib/utils/update.dart.
    void showUpdateDialog() {
      SmartDialog.show<void>(
        animationType: SmartAnimationType.centerFade_otherSlide,
        builder: (context) => AlertDialog(
          title: const Text('🎉 发现新版本 '),
          content: SizedBox(
            height: 280,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('v1.2.3', style: TextStyle(fontSize: 20)),
                  const SizedBox(height: 8),
                  const Text('release notes'),
                  TextButton(
                    focusNode: linkNode,
                    onPressed: () {},
                    child: const Text('点此查看完整更新(即commit)内容'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              focusNode: cancelNode,
              onPressed: SmartDialog.dismiss,
              child: const Text('取消'),
            ),
            TextButton(
              focusNode: updateNode,
              onPressed: () {},
              child: const Text('更新'),
            ),
          ],
        ),
      );
    }

    // The storage-permission dialog from lib/utils/image_utils.dart: default
    // animation (scale) and a single button.
    void showPermissionDialog() {
      SmartDialog.show<void>(
        builder: (context) => AlertDialog(
          title: const Text('提示'),
          content: const Text('存储权限未授权'),
          actions: [
            TextButton(
              focusNode: grantNode,
              onPressed: SmartDialog.dismiss,
              child: const Text('去授权'),
            ),
          ],
        ),
      );
    }

    Future<void> pumpApp(WidgetTester tester, Widget home) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(buildApp(home));
      await tester.pumpAndSettle();
    }

    Rect? ringRect(WidgetTester tester) {
      final Finder ring = find
          .descendant(
            of: find.byType(TvNavigation),
            matching: find.byType(CustomPaint),
          )
          .last;
      return (tester.widget<CustomPaint>(ring).painter! as dynamic).rect
          as Rect?;
    }

    void expectRingOn(WidgetTester tester, FocusNode node) {
      final Rect? ring = ringRect(tester);
      expect(ring, isNotNull, reason: 'no focus ring is shown');
      expect(ring!.left, closeTo(node.rect.left, 0.5));
      expect(ring.top, closeTo(node.rect.top, 0.5));
      expect(ring.right, closeTo(node.rect.right, 0.5));
      expect(ring.bottom, closeTo(node.rect.bottom, 0.5));
    }

    bool inDialog() =>
        linkNode.hasPrimaryFocus ||
        cancelNode.hasPrimaryFocus ||
        updateNode.hasPrimaryFocus ||
        grantNode.hasPrimaryFocus;

    testWidgets(
      'update dialog opened from a tile takes focus and the ring, and the page behind it is unreachable',
      (tester) async {
        await pumpApp(
          tester,
          aboutPage(
            onVersionTap: () async {
              await Future<void>.delayed(const Duration(milliseconds: 50));
              showUpdateDialog();
            },
          ),
        );
        expect(versionNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, versionNode);

        // Select on 版本: the dialog appears after the awaited Future.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();
        expect(find.text('🎉 发现新版本 '), findsOneWidget);

        // Focus and the ring moved to the first control in reading order.
        expect(linkNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, linkNode);

        // The page behind the mask is neither focusable nor focused.
        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(versionNode),
          isFalse,
        );
        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(otherNode),
          isFalse,
        );
        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(cancelNode),
          isTrue,
        );
        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(updateNode),
          isTrue,
        );

        SmartDialog.dismiss();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'a text field selection toolbar is not a modal layer: the field keeps focus and the toolbar stays open',
      (tester) async {
        // Flutter inserts selection toolbars and context menus into the root
        // overlay, which is FlutterSmartDialog's, so their buttons attach next
        // to the Navigator like an overlay dialog's. Moving focus into the
        // toolbar makes the field lose focus, and the field then disposes it.
        final FocusNode fieldNode = FocusNode(debugLabel: 'field');
        final TextEditingController controller = TextEditingController(
          text: 'hello world',
        );
        addTearDown(() {
          fieldNode.dispose();
          controller.dispose();
        });

        await pumpApp(
          tester,
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: TextField(
                  focusNode: fieldNode,
                  controller: controller,
                  autofocus: true,
                ),
              ),
            ),
          ),
        );
        expect(fieldNode.hasPrimaryFocus, isTrue);

        controller.selection = const TextSelection(
          baseOffset: 0,
          extentOffset: 11,
        );
        await tester.pumpAndSettle();
        expect(fieldNode.hasPrimaryFocus, isTrue);
        final EditableTextState editable = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        expect(editable.showToolbar(), isTrue);
        await tester.pumpAndSettle();

        expect(fieldNode.hasPrimaryFocus, isTrue);
        expect(editable.selectionOverlay?.toolbarIsVisible, isTrue);
        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(fieldNode),
          isTrue,
        );

        editable.hideToolbar();
        await tester.pumpAndSettle();
        expect(fieldNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'a dialog with its own FocusScope settles on its button instead of promoting the scope every frame',
      (tester) async {
        await pumpApp(tester, aboutPage());
        expect(versionNode.hasPrimaryFocus, isTrue);

        SmartDialog.show<void>(
          builder: (context) => FocusScope(
            child: AlertDialog(
              title: const Text('提示'),
              content: const Text('存储权限未授权'),
              actions: [
                TextButton(
                  focusNode: grantNode,
                  onPressed: SmartDialog.dismiss,
                  child: const Text('去授权'),
                ),
              ],
            ),
          ),
        );
        // A scope picked as the target keeps primary focus on itself, which the
        // stack does not count as inside the layer: it would promote it again
        // on every frame, and pumpAndSettle would never settle.
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 5),
        );
        expect(grantNode.hasPrimaryFocus, isTrue);
        expect(tester.binding.hasScheduledFrame, isFalse);
        expectRingOn(tester, grantNode);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(find.text('去授权'), findsNothing);
        expect(versionNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'D-pad moves between the dialog controls and never lands on the page behind it',
      (tester) async {
        await pumpApp(tester, aboutPage());
        showUpdateDialog();
        await tester.pumpAndSettle();
        expect(linkNode.hasPrimaryFocus, isTrue);

        Future<void> press(LogicalKeyboardKey key) async {
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
          expect(
            versionNode.hasPrimaryFocus || otherNode.hasPrimaryFocus,
            isFalse,
            reason: 'focus leaked to the page behind the dialog on $key',
          );
          expect(inDialog(), isTrue, reason: 'focus left the dialog on $key');
          expectRingOn(tester, FocusManager.instance.primaryFocus!);
        }

        await press(LogicalKeyboardKey.arrowDown);
        expect(cancelNode.hasPrimaryFocus, isTrue);
        await press(LogicalKeyboardKey.arrowRight);
        expect(updateNode.hasPrimaryFocus, isTrue);
        await press(LogicalKeyboardKey.arrowLeft);
        expect(cancelNode.hasPrimaryFocus, isTrue);

        // Edges of the dialog: nothing beyond them to move to.
        await press(LogicalKeyboardKey.arrowDown);
        await press(LogicalKeyboardKey.arrowLeft);
        await press(LogicalKeyboardKey.arrowRight);
        await press(LogicalKeyboardKey.arrowRight);
        await press(LogicalKeyboardKey.arrowUp);
        await press(LogicalKeyboardKey.arrowUp);
        await press(LogicalKeyboardKey.arrowUp);
        expect(linkNode.hasPrimaryFocus, isTrue);

        SmartDialog.dismiss();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Select on 取消 dismisses the dialog and focus and the ring return to 版本',
      (tester) async {
        await pumpApp(tester, aboutPage());
        showUpdateDialog();
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(cancelNode.hasPrimaryFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();

        expect(find.text('取消'), findsNothing);
        expect(versionNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, versionNode);
        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(versionNode),
          isTrue,
        );

        // The page responds to the D-pad again.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(otherNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, otherNode);
      },
    );

    testWidgets(
      'programmatic dismiss and the system Back both restore focus to the trigger',
      (tester) async {
        await pumpApp(tester, aboutPage());

        // SmartDialog.dismiss() from code.
        showUpdateDialog();
        await tester.pumpAndSettle();
        expect(linkNode.hasPrimaryFocus, isTrue);
        SmartDialog.dismiss();
        await tester.pumpAndSettle();
        expect(versionNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, versionNode);

        // The system Back is handled by SmartDialog and never pops the page.
        showUpdateDialog();
        await tester.pumpAndSettle();
        expect(linkNode.hasPrimaryFocus, isTrue);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('取消'), findsNothing);
        expect(find.text('版本'), findsOneWidget);
        expect(versionNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, versionNode);
      },
    );

    testWidgets(
      'closing the dialog returns to the control that had focus when it opened',
      (tester) async {
        await pumpApp(tester, aboutPage());
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(otherNode.hasPrimaryFocus, isTrue);

        showUpdateDialog();
        await tester.pumpAndSettle();
        expect(linkNode.hasPrimaryFocus, isTrue);

        SmartDialog.dismiss();
        await tester.pumpAndSettle();
        expect(otherNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, otherNode);
      },
    );

    testWidgets(
      'a dialog shown in the first frame, before the page has focus, takes focus, and closing hands focus to the page',
      (tester) async {
        // Auto-update dialog at startup: it opens before any page control has
        // focus, so the only candidate trigger is the Navigator's own node.
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(buildApp(aboutPage(autofocus: false)));
        showUpdateDialog();
        await tester.pumpAndSettle();
        expect(find.text('取消'), findsOneWidget);
        expect(linkNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, linkNode);

        SmartDialog.dismiss();
        await tester.pumpAndSettle();
        expect(find.text('取消'), findsNothing);
        expect(
          versionNode.hasPrimaryFocus || otherNode.hasPrimaryFocus,
          isTrue,
          reason: 'focus must end up on a page control, not nowhere',
        );
        expectRingOn(tester, FocusManager.instance.primaryFocus!);
      },
    );

    testWidgets(
      'toast, loading and non-interactive dialogs leave focus and the D-pad on the page',
      (tester) async {
        await pumpApp(tester, aboutPage());
        expect(versionNode.hasPrimaryFocus, isTrue);

        SmartDialog.showToast('已是最新版本');
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('已是最新版本'), findsOneWidget);
        expect(versionNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, versionNode);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 100));
        expect(otherNode.hasPrimaryFocus, isTrue);
        await tester.pump(const Duration(seconds: 3));

        SmartDialog.showLoading();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          versionNode.hasPrimaryFocus || otherNode.hasPrimaryFocus,
          isTrue,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pump(const Duration(milliseconds: 100));
        expect(versionNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, versionNode);
        SmartDialog.dismiss(status: SmartStatus.loading);
        await tester.pumpAndSettle();

        SmartDialog.show<void>(
          usePenetrate: true,
          builder: (context) => const Text('banner without controls'),
        );
        await tester.pumpAndSettle();
        expect(find.text('banner without controls'), findsOneWidget);
        expect(versionNode.hasPrimaryFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(otherNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, otherNode);
        SmartDialog.dismiss();
        await tester.pumpAndSettle();
        expect(otherNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'single-button dialog with the default scale transition ends with the ring exactly on its button',
      (tester) async {
        await pumpApp(tester, aboutPage());
        showPermissionDialog();

        // Mid-transition: focus is already in the dialog.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(grantNode.hasPrimaryFocus, isTrue);

        await tester.pumpAndSettle();
        expect(grantNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, grantNode);

        // With a single control the D-pad has nowhere to go.
        for (final LogicalKeyboardKey key in [
          LogicalKeyboardKey.arrowUp,
          LogicalKeyboardKey.arrowDown,
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.arrowRight,
        ]) {
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
          expect(grantNode.hasPrimaryFocus, isTrue, reason: '$key');
        }

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(find.text('去授权'), findsNothing);
        expect(versionNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, versionNode);
      },
    );

    testWidgets(
      'focus pulled back to the page while the dialog is open returns to the dialog',
      (tester) async {
        await pumpApp(tester, aboutPage());
        showUpdateDialog();
        await tester.pumpAndSettle();
        expect(linkNode.hasPrimaryFocus, isTrue);

        // Something on the page asks for focus (an autofocus, a restored
        // route focus, ...).
        versionNode.requestFocus();
        await tester.pumpAndSettle();
        expect(versionNode.hasPrimaryFocus, isFalse);
        expect(inDialog(), isTrue);
        expectRingOn(tester, FocusManager.instance.primaryFocus!);

        // And closing still returns to the original trigger.
        SmartDialog.dismiss();
        await tester.pumpAndSettle();
        expect(versionNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, versionNode);
      },
    );

    testWidgets(
      'a dialog replaced by another in the same frame keeps focus in the overlay and still restores the page',
      (tester) async {
        await pumpApp(tester, aboutPage());
        showUpdateDialog();
        await tester.pumpAndSettle();
        expect(linkNode.hasPrimaryFocus, isTrue);

        SmartDialog.dismiss();
        showPermissionDialog();
        await tester.pumpAndSettle();
        expect(find.text('去授权'), findsOneWidget);
        expect(find.text('取消'), findsNothing);
        expect(grantNode.hasPrimaryFocus, isTrue);
        expect(versionNode.hasPrimaryFocus, isFalse);
        expectRingOn(tester, grantNode);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(versionNode.hasPrimaryFocus, isTrue);
        expectRingOn(tester, versionNode);
      },
    );

    testWidgets(
      'stationary fast path holds while a settled dialog is open and once it is gone',
      (tester) async {
        await pumpApp(tester, aboutPage());
        showUpdateDialog();
        await tester.pumpAndSettle();
        // Past the settling window that follows the dialog opening.
        await tester.pump(const Duration(seconds: 1));

        await _expectStillRing(tester);

        SmartDialog.dismiss();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));
        await _expectStillRing(tester);
        expect(versionNode.hasPrimaryFocus, isTrue);
      },
    );
  });

  // M19.11 (`N1`): upstream's early key handler took every Escape before any
  // `Focus` saw it and popped the route itself, skipping its `PopScope`. On
  // TV its hook steps aside: the focus tree sees Escape first, and one that
  // nothing takes does what Android's Back does.
  group('focus after a popup that pushes a page (M19.12, F3)', () {
    setUp(() {
      TvPlatform.setTvModeForTesting(true);
    });

    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    /// A page whose tile opens [open], and the page [open]'s item pushes:
    /// [push] alone, as a card's ⋮ → 访问：<UP主> does after its menu pops,
    /// or [go] (`Get.back(); Get.to…`), as the account dialog's 登录 does.
    /// Focus must end on the new page. With [sheetKey], the tile sits in the
    /// body of a `MiniScaffold`, whose inline sheets are what [open] shows.
    Future<void> pushFromPopup(
      WidgetTester tester,
      Future<void> Function(
        BuildContext context,
        VoidCallback push,
        VoidCallback go,
      )
      open, {
      GlobalKey<MiniScaffoldState>? sheetKey,
    }) async {
      final pageTile = FocusNode(debugLabel: 'pageTile');
      final newButton = FocusNode(debugLabel: 'newButton');
      addTearDown(() {
        pageTile.dispose();
        newButton.dispose();
      });
      void push() {
        Get.to<void>(
          () => Scaffold(
            body: Center(
              child: ElevatedButton(
                focusNode: newButton,
                onPressed: () {},
                child: const Text('新页面'),
              ),
            ),
          ),
        );
      }

      void go() {
        Get.back<void>();
        push();
      }

      await tester.pumpWidget(
        GetMaterialApp(
          navigatorObservers: [TvNavigationObserver()],
          builder: (context, child) => TvNavigation(child: child!),
          home: Builder(
            builder: (pageContext) {
              final Widget tile = Center(
                child: ListTile(
                  focusNode: pageTile,
                  autofocus: true,
                  title: const Text('页面项'),
                  onTap: () => open(pageContext, push, go),
                ),
              );
              return Scaffold(
                body: sheetKey == null
                    ? tile
                    : MiniScaffold(key: sheetKey, body: tile),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(pageTile.hasPrimaryFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(pageTile.hasPrimaryFocus, isFalse);
      // The popup's item.
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      expect(find.text('新页面'), findsOneWidget);
      expect(pageTile.hasPrimaryFocus, isFalse);
      expect(newButton.hasPrimaryFocus, isTrue);
    }

    testWidgets('a popup menu item that pushes a page', (tester) async {
      await pushFromPopup(
        tester,
        (context, push, _) => showMenu<void>(
          context: context,
          requestFocus: false,
          position: const RelativeRect.fromLTRB(100, 100, 100, 100),
          // The item pops the menu, then runs onTap.
          items: [
            PopupMenuItem<void>(onTap: push, child: const Text('访问：UP主')),
          ],
        ),
      );
    });

    testWidgets('a dialog button that pushes a page', (tester) async {
      await pushFromPopup(
        tester,
        (context, _, go) => showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            content: const Text('账号'),
            actions: [TextButton(onPressed: go, child: const Text('登录'))],
          ),
        ),
      );
    });

    testWidgets('an inline sheet whose button pushes a page (N8)', (
      tester,
    ) async {
      final sheetKey = GlobalKey<MiniScaffoldState>();
      await pushFromPopup(
        tester,
        sheetKey: sheetKey,
        // Back (Get.back) closes an inline sheet: it's a local history entry
        // of the page's route.
        (context, _, go) async => sheetKey.currentState!.showBottomSheet(
          constraints: const BoxConstraints(),
          (_) => SizedBox(
            height: 200,
            child: Center(
              child: TextButton(onPressed: go, child: const Text('去看看')),
            ),
          ),
        ),
      );
    });
  });

  group('the ring follows an item that layout moves (M19.12, F15)', () {
    setUp(() {
      TvPlatform.setTvModeForTesting(true);
    });

    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    Future<void> pumpPage(WidgetTester tester, Widget body) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, child) => TvNavigation(child: child!),
          home: Scaffold(body: body),
        ),
      );
      await tester.pumpAndSettle();
    }

    void expectRingOn(WidgetTester tester, FocusNode node) {
      final Finder ring = find
          .descendant(
            of: find.byType(TvNavigation),
            matching: find.byType(CustomPaint),
          )
          .last;
      final Rect? rect =
          (tester.widget<CustomPaint>(ring).painter! as dynamic).rect as Rect?;
      expect(rect, isNotNull, reason: 'no focus ring is shown');
      expect(rect!.left, closeTo(node.rect.left, 0.5));
      expect(rect.top, closeTo(node.rect.top, 0.5));
      expect(rect.right, closeTo(node.rect.right, 0.5));
      expect(rect.bottom, closeTo(node.rect.bottom, 0.5));
    }

    testWidgets('a header above the list grows', (tester) async {
      final item = FocusNode(debugLabel: 'item');
      final header = ValueNotifier<double>(60);
      addTearDown(() {
        item.dispose();
        header.dispose();
      });
      await pumpPage(
        tester,
        CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: ValueListenableBuilder<double>(
                valueListenable: header,
                builder: (_, height, _) => SizedBox(height: height),
              ),
            ),
            SliverList.list(
              children: [
                ListTile(
                  focusNode: item,
                  autofocus: true,
                  title: const Text('条目'),
                  onTap: () {},
                ),
              ],
            ),
          ],
        ),
      );
      expect(item.hasPrimaryFocus, isTrue);
      expectRingOn(tester, item);

      // The list's own layout offset stays 0: only the sliver's paint
      // offset in the viewport moves.
      header.value = 200;
      await tester.pumpAndSettle();
      expect(item.rect.top, closeTo(200, 0.5));
      expectRingOn(tester, item);
    });

    testWidgets('a grid reflows the row the item is in', (tester) async {
      final item = FocusNode(debugLabel: 'item');
      final names = ValueNotifier<List<String>>(<String>['甲', '乙', '丙']);
      addTearDown(() {
        item.dispose();
        names.dispose();
      });
      await pumpPage(
        tester,
        ValueListenableBuilder<List<String>>(
          valueListenable: names,
          builder: (_, list, _) => GridView.count(
            crossAxisCount: 4,
            children: [
              for (final String name in list)
                Padding(
                  key: ValueKey<String>(name),
                  padding: const EdgeInsets.all(8),
                  child: ElevatedButton(
                    focusNode: name == '乙' ? item : null,
                    autofocus: name == '乙',
                    onPressed: () {},
                    child: Text(name),
                  ),
                ),
            ],
          ),
        ),
      );
      expect(item.hasPrimaryFocus, isTrue);
      expectRingOn(tester, item);
      final double before = item.rect.left;

      // A new first card moves 乙 one column right in the same row: its
      // layout offset and size stay, only its cross-axis offset changes.
      names.value = <String>['新', '甲', '乙', '丙'];
      await tester.pumpAndSettle();
      expect(item.hasPrimaryFocus, isTrue);
      expect(item.rect.left, greaterThan(before + 100));
      expectRingOn(tester, item);
    });
  });

  group('Select on a patched GestureDetector (M19.12, V11)', () {
    setUp(() {
      TvPlatform.setTvModeForTesting(true);
    });

    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    Future<void> pumpDetector(
      WidgetTester tester, {
      VoidCallback? onTap,
      VoidCallback? onLongPress,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TvNavigation(
            child: Scaffold(
              body: Center(
                child: GestureDetector(
                  onTap: onTap,
                  onLongPress: onLongPress,
                  child: const SizedBox(
                    width: 180,
                    height: 64,
                    child: Center(child: Text('歌名')),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
    }

    /// Holds Select for [held], with the remote's repeats every 50 ms.
    Future<void> hold(WidgetTester tester, Duration held) async {
      const Duration step = Duration(milliseconds: 50);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
      for (Duration t = Duration.zero; t < held; t += step) {
        await tester.pump(step);
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
    }

    testWidgets('a short Select taps once, when it comes up', (tester) async {
      int taps = 0;
      int longPresses = 0;
      await pumpDetector(
        tester,
        onTap: () => taps++,
        onLongPress: () => longPresses++,
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
      await tester.pump(const Duration(milliseconds: 100));
      expect(taps, 0);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(longPresses, 0);
    });

    testWidgets('a held Select long-presses once and drops the tap', (
      tester,
    ) async {
      int taps = 0;
      int longPresses = 0;
      await pumpDetector(
        tester,
        onTap: () => taps++,
        onLongPress: () => longPresses++,
      );
      // The music page searches on a tap and copies on a long press: a
      // second's hold copies once, and searches nothing.
      await hold(tester, const Duration(seconds: 1));
      expect(longPresses, 1);
      expect(taps, 0);
    });

    testWidgets('with only onLongPress, a held Select fires it once', (
      tester,
    ) async {
      int longPresses = 0;
      await pumpDetector(tester, onLongPress: () => longPresses++);
      // The video title copies and toasts once, not 20 times a second.
      await hold(tester, const Duration(seconds: 1));
      expect(longPresses, 1);
      await hold(tester, const Duration(milliseconds: 200));
      expect(longPresses, 1);
    });

    testWidgets('a release whose press opened this page is no tap', (
      tester,
    ) async {
      int taps = 0;
      await tester.pumpWidget(
        GetMaterialApp(
          navigatorObservers: [TvNavigationObserver()],
          builder: (context, child) => TvNavigation(child: child!),
          home: Scaffold(
            body: Center(
              child: ElevatedButton(
                autofocus: true,
                onPressed: () => Get.to<void>(
                  () => Scaffold(
                    body: Center(
                      child: GestureDetector(
                        onTap: () => taps++,
                        child: const SizedBox(
                          width: 180,
                          height: 64,
                          child: Center(child: Text('新页面')),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(find.text('新页面'), findsOneWidget);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(taps, 0);
    });

    testWidgets('off TV, a GestureDetector takes no focus, as stock', (
      tester,
    ) async {
      TvPlatform.setTvModeForTesting(false);
      await tester.pumpWidget(
        MaterialApp(
          home: TvNavigation(
            child: Scaffold(
              body: Center(
                child: GestureDetector(
                  onTap: () {},
                  onLongPress: () {},
                  child: const Text('歌名'),
                ),
              ),
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(GestureDetector),
          matching: find.byType(Focus),
        ),
        findsNothing,
      );
    });
  });

  group('a held Select presses once (M27.2)', () {
    const Duration repeatEvery = Duration(milliseconds: 50);

    setUp(() => TvPlatform.setTvModeForTesting(true));
    tearDown(() => TvPlatform.setTvModeForTesting(false));

    /// Holds [key] for [held], with the remote's repeats, and lets it go.
    Future<void> hold(
      WidgetTester tester, {
      LogicalKeyboardKey key = LogicalKeyboardKey.select,
      Duration held = const Duration(seconds: 1),
    }) async {
      await tester.sendKeyDownEvent(key);
      for (Duration t = Duration.zero; t < held; t += repeatEvery) {
        await tester.pump(repeatEvery);
        await tester.sendKeyRepeatEvent(key);
      }
      await tester.sendKeyUpEvent(key);
      await tester.pumpAndSettle();
    }

    /// As `MyApp._builder` nests them, with the app's observers.
    Future<void> pumpHome(WidgetTester tester, Widget home) async {
      await tester.pumpWidget(
        GetMaterialApp(
          navigatorObservers: [
            FlutterSmartDialog.observer,
            TvNavigationObserver(),
          ],
          builder: FlutterSmartDialog.init(
            builder: (_, child) => TvNavigation(child: child!),
          ),
          home: Scaffold(body: home),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final LogicalKeyboardKey key in [
      LogicalKeyboardKey.select,
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.numpadEnter,
      LogicalKeyboardKey.gameButtonA,
      LogicalKeyboardKey.space,
    ]) {
      testWidgets('${key.debugName}: a switch row flips once, a button is '
          'pressed once', (tester) async {
        bool on = false;
        int flips = 0;
        int presses = 0;
        await pumpHome(
          tester,
          StatefulBuilder(
            builder: (_, setState) => Column(
              children: [
                SwitchListTile(
                  autofocus: true,
                  title: const Text('开关'),
                  value: on,
                  onChanged: (bool value) => setState(() {
                    on = value;
                    flips++;
                  }),
                ),
                TextButton(onPressed: () => presses++, child: const Text('按钮')),
              ],
            ),
          ),
        );
        await hold(tester, key: key);
        expect(flips, 1);
        expect(on, isTrue);
        // The next press is a new one.
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(flips, 2);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await hold(tester, key: key);
        expect(presses, 1);
        expect(flips, 2);
      });
    }

    testWidgets('held while a page or a dialog opens, it leaves the first '
        'control there alone', (tester) async {
      int pressed = 0;
      Widget target(String text) => TextButton(
        autofocus: true,
        onPressed: () => pressed++,
        child: Text(text),
      );
      await pumpHome(
        tester,
        Builder(
          builder: (context) => Column(
            children: [
              ListTile(
                autofocus: true,
                title: const Text('打开页面'),
                onTap: () => Get.to<void>(
                  () => Scaffold(body: Center(child: target('新页面的按钮'))),
                ),
              ),
              ListTile(
                title: const Text('打开对话框'),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => AlertDialog(actions: [target('确定')]),
                ),
              ),
            ],
          ),
        ),
      );
      Future<void> check(String opened) async {
        await hold(tester);
        final Finder button = find.text(opened);
        expect(button, findsOneWidget);
        expect(Focus.of(tester.element(button)).hasPrimaryFocus, isTrue);
        expect(pressed, 0);
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(pressed, 1);
        pressed = 0;
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(button, findsNothing);
      }

      await check('新页面的按钮');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await check('确定');
    });

    testWidgets('what keeps a hold of its own still sees the repeats, and '
        'keys still repeat in a text field', (tester) async {
      final List<Type> seen = <Type>[];
      final List<KeyEvent> passed = <KeyEvent>[];
      final FocusNode own = FocusNode(debugLabel: 'own hold');
      final FocusNode field = FocusNode(debugLabel: 'field');
      addTearDown(own.dispose);
      addTearDown(field.dispose);
      await tester.pumpWidget(
        MaterialApp(
          // Just above TvNavigation: what it lets through.
          builder: (_, child) => Focus(
            canRequestFocus: false,
            onKeyEvent: (_, KeyEvent event) {
              passed.add(event);
              return KeyEventResult.ignored;
            },
            child: TvNavigation(child: child!),
          ),
          home: Scaffold(
            body: Column(
              children: [
                // As the HUD's time bar and pills take Select.
                Focus(
                  focusNode: own,
                  autofocus: true,
                  onKeyEvent: (_, KeyEvent event) {
                    seen.add(event.runtimeType);
                    return KeyEventResult.handled;
                  },
                  child: const SizedBox(width: 100, height: 40),
                ),
                TextField(focusNode: field),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await hold(tester, held: repeatEvery * 2);
      expect(seen, [
        KeyDownEvent,
        KeyRepeatEvent,
        KeyRepeatEvent,
        KeyUpEvent,
      ]);

      field.requestFocus();
      await tester.pumpAndSettle();
      for (final LogicalKeyboardKey key in [
        LogicalKeyboardKey.space,
        LogicalKeyboardKey.enter,
      ]) {
        passed.clear();
        await hold(tester, key: key, held: repeatEvery * 2);
        expect(passed.whereType<KeyRepeatEvent>(), hasLength(2));
      }
    });

    group('under a loading dialog', () {
      late int opened;
      late int tapped;

      // A 番剧 card: Select asks for its data under 资源获取中. The second one
      // is built on the patched GestureDetector, as 私信's cards are, which
      // takes Select before the engine sees it.
      Future<void> pumpCards(WidgetTester tester) async {
        opened = 0;
        tapped = 0;
        await pumpHome(
          tester,
          Column(
            children: [
              ListTile(
                autofocus: true,
                title: const Text('番剧'),
                onTap: () {
                  opened++;
                  SmartDialog.showLoading(msg: '资源获取中');
                },
              ),
              GestureDetector(
                onTap: () => tapped++,
                child: const SizedBox(width: 300, height: 60),
              ),
            ],
          ),
        );
      }

      Future<void> open(WidgetTester tester) async {
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(SmartDialog.config.loading.isExist, isTrue);
      }

      testWidgets('Select does nothing, short or held; the arrows still move', (
        tester,
      ) async {
        await pumpCards(tester);
        await open(tester);
        expect(opened, 1);
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(repeatEvery);
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        expect(opened, 1);

        final FocusNode? card = FocusManager.instance.primaryFocus;
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 100));
        expect(FocusManager.instance.primaryFocus, isNot(card));
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        expect(tapped, 0);

        SmartDialog.dismiss();
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(tapped, 1);
      });

      // Not awaited: they end with the dialog's animation, which the test pumps.
      final Map<String, void Function(WidgetTester)> closes = {
        // What viewPgc does with an answer, and in its catch.
        'dismiss()': (_) => SmartDialog.dismiss(),
        'dismiss(status: loading)': (_) =>
            SmartDialog.dismiss(status: SmartStatus.loading),
        'Back': (tester) => tester.binding.handlePopRoute(),
        'a route that pops under it': (_) => Get.back<void>(),
      };
      for (final MapEntry(key: name, value: close) in closes.entries) {
        testWidgets('Select works again once $name closes it', (tester) async {
          await pumpCards(tester);
          if (name.startsWith('a route')) {
            showDialog<void>(
              context: Get.context!,
              builder: (_) => const AlertDialog(title: Text('页面')),
            );
            await tester.pumpAndSettle();
            SmartDialog.showLoading(msg: '资源获取中');
            await tester.pump(const Duration(milliseconds: 300));
          } else {
            await open(tester);
          }
          opened = 0;
          // Held across the close: that press is over, the next one counts.
          await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
          close(tester);
          await tester.pumpAndSettle();
          expect(SmartDialog.config.loading.isExist, isFalse);
          await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
          await tester.pumpAndSettle();
          expect(opened, 0);
          await open(tester);
          expect(opened, 1);
          SmartDialog.dismiss();
          await tester.pumpAndSettle();
        });
      }
    });

    group('on a 搜索历史 chip', () {
      late List<String> history;
      late List<String> searched;

      Future<void> pumpHistory(WidgetTester tester) async {
        history = ['一', '二', '三'];
        searched = [];
        // As lib/pages/search/view.dart builds it: no keys, so the chip after
        // a removed one takes over its place and its focus.
        await pumpHome(
          tester,
          StatefulBuilder(
            builder: (_, setState) => Column(
              children: [
                TextButton(onPressed: () {}, child: const Text('清空')),
                Wrap(
                  children: [
                    for (final String word in history)
                      SearchText(
                        text: word,
                        onTap: searched.add,
                        onLongPress: (String word) =>
                            setState(() => history.remove(word)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      }

      Future<void> focusChip(WidgetTester tester, String word) async {
        Focus.of(tester.element(find.text(word))).requestFocus();
        await tester.pumpAndSettle();
      }

      testWidgets('a short Select searches once, when it comes up', (
        tester,
      ) async {
        await pumpHistory(tester);
        await focusChip(tester, '二');
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        expect(searched, isEmpty);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(searched, ['二']);
        expect(history, ['一', '二', '三']);
        await tester.pump(kLongPressTimeout);
        expect(history, ['一', '二', '三']);
      });

      testWidgets('a held Select removes that one entry and searches nothing', (
        tester,
      ) async {
        await pumpHistory(tester);
        await focusChip(tester, '一');
        Future<void> right() async {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
        }

        bool focused(String text) =>
            Focus.of(tester.element(find.text(text))).hasPrimaryFocus;

        await right();
        expect(focused('二'), isTrue);
        await hold(tester, held: const Duration(seconds: 2));
        expect(history, ['一', '三']);
        expect(searched, isEmpty);
        // Focus stays: on the chip that took its place, then, with none after
        // it, on the control the user came from.
        expect(focused('三'), isTrue);
        await hold(tester);
        expect(history, ['一']);
        expect(focused('一'), isTrue);
        await hold(tester);
        expect(history, isEmpty);
        expect(focused('清空'), isTrue);
        expect(searched, isEmpty);
      });

      testWidgets('the last one takes 清空 with it: focus falls to the search '
          'field, and the keyboard stays shut under the held Select', (
        tester,
      ) async {
        bool shown = true;
        await pumpHome(
          tester,
          StatefulBuilder(
            builder: (_, setState) => Column(
              children: [
                const TextField(),
                // With no entry left the page drops the section, 清空 and all
                // (`_buildHistory`), and with 大家都在搜 and 搜索发现 off
                // nothing else is there to focus.
                if (shown) ...[
                  TextButton(onPressed: () {}, child: const Text('清空')),
                  SearchText(
                    text: '一',
                    onTap: (_) {},
                    onLongPress: (_) => setState(() => shown = false),
                  ),
                ],
              ],
            ),
          ),
        );
        await focusChip(tester, '一');
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(kLongPressTimeout);
        await tester.pumpAndSettle();
        expect(shown, isFalse);
        expect(TvPlatform.isFocusedOnEditableText(), isTrue);
        expect(TvPlatform.isSoftKeyboardAllowed, isFalse);
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(TvPlatform.isSoftKeyboardAllowed, isFalse);

        // The next press is the field's own.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(TvPlatform.isSoftKeyboardAllowed, isTrue);
      });

      testWidgets('another key ends the hold: nothing removed, nothing '
          'searched', (tester) async {
        await pumpHistory(tester);
        await focusChip(tester, '二');
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump(kLongPressTimeout);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(history, ['一', '二', '三']);
        expect(searched, isEmpty);
      });

      testWidgets('a chip with no long press still acts as the key goes down', (
        tester,
      ) async {
        searched = [];
        await pumpHome(
          tester,
          Center(
            child: SearchText(text: '分区', onTap: searched.add),
          ),
        );
        await focusChip(tester, '分区');
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        expect(searched, ['分区']);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(searched, ['分区']);
      });
    });
  });

  group('the InkWell patch (M19.12, V12, N24)', () {
    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    Future<void> pumpInk(
      WidgetTester tester,
      Widget Function(StateSetter setState) ink, {
      required bool tv,
    }) async {
      TvPlatform.setTvModeForTesting(tv);
      await tester.pumpWidget(
        MaterialApp(
          home: TvNavigation(
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 160,
                  height: 60,
                  child: StatefulBuilder(
                    builder: (context, setState) => ink(setState),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('off TV, Enter on tap down and up or a long press does '
        'nothing, as stock', (tester) async {
      int downs = 0;
      int ups = 0;
      int longPresses = 0;
      final tapNode = FocusNode(debugLabel: 'tap');
      final longNode = FocusNode(debugLabel: 'long');
      addTearDown(() {
        tapNode.dispose();
        longNode.dispose();
      });
      await pumpInk(
        tester,
        (_) => Column(
          children: [
            InkWell(
              focusNode: tapNode,
              autofocus: true,
              onTapDown: (_) => downs++,
              onTapUp: (_) => ups++,
              child: const Text('三连'),
            ),
            InkWell(
              focusNode: longNode,
              onLongPress: () => longPresses++,
              child: const Text('长按'),
            ),
          ],
        ),
        tv: false,
      );
      expect(tapNode.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(downs, 0);
      expect(ups, 0);

      longNode.requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(longPresses, 0);
    });

    for (final bool tv in <bool>[false, true]) {
      testWidgets('a key handler on the caller\'s own node is kept '
          '(${tv ? 'TV' : 'off TV'})', (tester) async {
        int seen = 0;
        int downs = 0;
        final node = FocusNode(
          debugLabel: 'own',
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent) seen++;
            return KeyEventResult.ignored;
          },
        );
        addTearDown(node.dispose);
        await pumpInk(
          tester,
          (_) => InkWell(
            focusNode: node,
            autofocus: true,
            onTapDown: (_) => downs++,
            onTapUp: (_) {},
            child: const Text('三连'),
          ),
          tv: tv,
        );
        expect(node.hasPrimaryFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
        await tester.pumpAndSettle();
        expect(seen, 1);
        if (tv) {
          // Select still presses, through 'ActivateIntent'.
          await tester.sendKeyEvent(LogicalKeyboardKey.select);
          await tester.pumpAndSettle();
          expect(downs, 1);
        }
      });
    }

    testWidgets('on TV, Space presses down and up like Select', (
      tester,
    ) async {
      int downs = 0;
      int ups = 0;
      final node = FocusNode(debugLabel: 'ink');
      addTearDown(node.dispose);
      await pumpInk(
        tester,
        (_) => InkWell(
          focusNode: node,
          autofocus: true,
          onTapDown: (_) => downs++,
          onTapUp: (_) => ups++,
          child: const Text('三连'),
        ),
        tv: true,
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(downs, 1);
      expect(ups, 0);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(ups, 1);
    });

    testWidgets('on TV, a held Select is cancelled when the widget stops '
        'taking tap down and up', (tester) async {
      int ups = 0;
      int cancels = 0;
      bool withUp = true;
      late StateSetter rebuild;
      final node = FocusNode(debugLabel: 'ink');
      addTearDown(node.dispose);
      await pumpInk(
        tester,
        (setState) {
          rebuild = setState;
          return InkWell(
            focusNode: node,
            autofocus: true,
            onTapDown: (_) {},
            onTapUp: withUp ? (_) => ups++ : null,
            onTapCancel: () => cancels++,
            child: const Text('三连'),
          );
        },
        tv: true,
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
      await tester.pump();
      rebuild(() => withUp = false);
      await tester.pump();
      expect(cancels, 1);
      rebuild(() => withUp = true);
      await tester.pump();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(ups, 0);
    });

    testWidgets('on TV, a held Select is dropped when the widget moves in '
        'the tree', (tester) async {
      int ups = 0;
      bool padded = false;
      late StateSetter rebuild;
      final node = FocusNode(debugLabel: 'ink');
      final key = GlobalKey();
      addTearDown(node.dispose);
      await pumpInk(
        tester,
        (setState) {
          rebuild = setState;
          final Widget ink = InkWell(
            key: key,
            focusNode: node,
            autofocus: true,
            onTapDown: (_) {},
            onTapUp: (_) => ups++,
            child: const Text('三连'),
          );
          return padded
              ? Padding(padding: const EdgeInsets.all(4), child: ink)
              : ink;
        },
        tv: true,
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
      await tester.pump();
      rebuild(() => padded = true);
      await tester.pump();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(ups, 0);
    });
  });

  group('Escape as Back (M19.11, N1)', () {
    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    test('upstream\'s early handler steps aside on TV, before anything '
        'else', () {
      final String main = File('lib/main.dart').readAsStringSync();
      expect(
        main,
        contains('FocusManager.instance.addEarlyKeyEventHandler(_onKeyEvent);'),
      );
      final String handler = main.substring(
        main.indexOf('KeyEventResult _onKeyEvent(KeyEvent event) {'),
      );
      expect(
        handler,
        startsWith(
          'KeyEventResult _onKeyEvent(KeyEvent event) {\n'
          '  // TV: Escape goes down the focus tree first, then does what Back '
          'does\n'
          '  // (docs/tv/PLAN.md, M19.11). Nothing off TV.\n'
          '  if (TvNavigation.escapeAsBack) return .ignored;\n'
          '  if (event is KeyDownEvent && event.logicalKey == .escape) {\n'
          '    _onBack();\n',
        ),
      );
      expect('TvNavigation.escapeAsBack'.allMatches(main), hasLength(1));
    });

    test('only on TV', () {
      expect(TvNavigation.escapeAsBack, isFalse);
      TvPlatform.setTvModeForTesting(true);
      expect(TvNavigation.escapeAsBack, isTrue);
    });

    Future<bool> sendEscape(WidgetTester tester) async {
      final bool handled = await tester.sendKeyEvent(
        LogicalKeyboardKey.escape,
      );
      // Back's `popRoute` comes through the platform channel, whose handler
      // runs in the zone it was set in, outside the test's fake clock.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      return handled;
    }

    Widget page(String name) => Scaffold(
      body: Center(
        child: TextButton(autofocus: true, onPressed: () {}, child: Text(name)),
      ),
    );

    testWidgets('on TV, an Escape that nothing takes pops the route as Back '
        'does, and a PopScope that refuses sees it', (tester) async {
      TvPlatform.setTvModeForTesting(true);
      final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
      final List<String> refused = [];
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          builder: (context, child) => TvNavigation(child: child!),
          home: page('首页'),
        ),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => PopScope(
            canPop: false,
            onPopInvokedWithResult: (bool didPop, _) {
              if (!didPop) refused.add('A');
            },
            child: page('A'),
          ),
        ),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => page('B')),
      );
      await tester.pumpAndSettle();

      expect(await sendEscape(tester), isTrue);
      expect(find.text('B'), findsNothing);
      expect(find.text('A'), findsOneWidget);

      expect(await sendEscape(tester), isTrue);
      expect(find.text('A'), findsOneWidget);
      expect(refused, ['A']);
    });

    testWidgets('off TV, TvNavigation leaves Escape alone', (tester) async {
      final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          builder: (context, child) => TvNavigation(child: child!),
          home: page('首页'),
        ),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => page('B')),
      );
      await tester.pumpAndSettle();
      expect(await sendEscape(tester), isFalse);
      expect(find.text('B'), findsOneWidget);
    });
  });

  group('TvNavigation lifecycle (M10, R14)', () {
    setUp(() {
      TvPlatform.setTvModeForTesting(true);
    });

    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    // A focused button that moves without focus changing, so the ring can only
    // follow it through the per-frame sync.
    Widget movingButton(FocusNode node, ValueNotifier<double> left) =>
        TvNavigation(
          child: Scaffold(
            body: ValueListenableBuilder<double>(
              valueListenable: left,
              builder: (BuildContext context, double x, Widget? _) => Stack(
                children: [
                  Positioned(
                    left: x,
                    top: 100,
                    width: 200,
                    height: 80,
                    child: ElevatedButton(
                      focusNode: node,
                      autofocus: true,
                      onPressed: () {},
                      child: const Text('moving'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    testWidgets(
      'a TvNavigation mounted after another was disposed still tracks its focused node',
      (tester) async {
        final first = FocusNode(debugLabel: 'first');
        final second = FocusNode(debugLabel: 'second');
        final left = ValueNotifier<double>(100);
        addTearDown(() {
          first.dispose();
          second.dispose();
          left.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(home: movingButton(first, left)),
        );
        await tester.pumpAndSettle();
        expect(first.hasPrimaryFocus, isTrue);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          MaterialApp(home: movingButton(second, left)),
        );
        await tester.pumpAndSettle();
        expect(second.hasPrimaryFocus, isTrue);
        _expectRingOn(tester, second);

        left.value = 400;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        _expectRingOn(tester, second);
      },
    );

    testWidgets(
      'a TvNavigation replaced in a single frame hands the frame callback to the new one',
      (tester) async {
        final first = FocusNode(debugLabel: 'first');
        final second = FocusNode(debugLabel: 'second');
        final left = ValueNotifier<double>(100);
        addTearDown(() {
          first.dispose();
          second.dispose();
          left.dispose();
        });

        // The new state's initState runs before the old one is disposed, so the
        // old state must not clear the slot the new one just took.
        await tester.pumpWidget(
          MaterialApp(
            home: KeyedSubtree(
              key: const ValueKey<int>(1),
              child: movingButton(first, left),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(first.hasPrimaryFocus, isTrue);

        await tester.pumpWidget(
          MaterialApp(
            home: KeyedSubtree(
              key: const ValueKey<int>(2),
              child: movingButton(second, left),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(second.hasPrimaryFocus, isTrue);
        _expectRingOn(tester, second);

        left.value = 400;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        _expectRingOn(tester, second);
      },
    );
  });

  group('login page QR tab (M10, R20)', () {
    test(
      '扫码 sits at TvNavigationObserver.loginQrTabIndex in both tab bars, and the controller polls the same index',
      () {
        final String view = File('lib/pages/login/view.dart')
            .readAsStringSync();
        final String controller = File(
          'lib/pages/login/controller.dart',
        ).readAsStringSync();

        // One block per tab bar: the landscape app-bar one, then the portrait
        // one. Each lists the labels in tab order.
        final List<RegExpMatch> bars = RegExp(
          r'tabs:\s*const\s*\[(.*?)\n\s*\],',
          dotAll: true,
        ).allMatches(view).toList();
        expect(bars, hasLength(2), reason: 'login tab bars were restructured');
        for (final RegExpMatch bar in bars) {
          final List<String> labels =
              RegExp(
                    r"(?:text:\s*|Text\(\s*)'\s*([^']+?)\s*'",
                  )
                  .allMatches(bar.group(1)!)
                  .map((RegExpMatch m) => m.group(1)!)
                  .toList();
          expect(labels, ['密码', '短信', '扫码', 'Cookie']);
          expect(labels[TvNavigationObserver.loginQrTabIndex], '扫码');
        }

        expect(controller, contains('TabController(length: 4'));
        expect(
          controller,
          contains(
            'tabController.index != ${TvNavigationObserver.loginQrTabIndex}',
          ),
        );
      },
    );
  });

  // M13.1's mutation pass found these paths could break with every other test
  // still passing. Each test here fails when its path is broken.
  group('paths the adapters carry (M13.1a)', () {
    setUp(() {
      TvPlatform.setTvModeForTesting(true);
    });

    tearDown(() {
      TvPlatform.setTvModeForTesting(false);
    });

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    Widget tvApp(Widget body) => MaterialApp(
      builder: (context, child) => TvNavigation(child: child!),
      home: Scaffold(body: body),
    );

    // Upstream keeps its own copy of ListTile, so a tile is either class.
    final Map<String, Widget Function(FocusNode, Widget)> tiles =
        <String, Widget Function(FocusNode, Widget)>{
          'material': (node, trailing) => ListTile(
            focusNode: node,
            onTap: () {},
            title: const Text('tile'),
            trailing: trailing,
          ),
          'upstream': (node, trailing) => custom_list_tile.ListTile(
            focusNode: node,
            onTap: () {},
            title: const Text('tile'),
            trailing: trailing,
          ),
        };

    for (final MapEntry(key: name, value: tile) in tiles.entries) {
      testWidgets(
        'Right steps from a $name ListTile onto its trailing button, and Left steps back',
        (tester) async {
          final tileNode = FocusNode(debugLabel: 'tile');
          final buttonNode = FocusNode(debugLabel: 'button');
          addTearDown(() {
            tileNode.dispose();
            buttonNode.dispose();
          });

          await tester.pumpWidget(
            tvApp(
              Column(
                children: [
                  tile(
                    tileNode,
                    IconButton(
                      focusNode: buttonNode,
                      onPressed: () {},
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                ],
              ),
            ),
          );
          tileNode.requestFocus();
          await tester.pumpAndSettle();
          expect(tileNode.hasPrimaryFocus, isTrue);

          await press(tester, LogicalKeyboardKey.arrowRight);
          expect(buttonNode.hasPrimaryFocus, isTrue);

          await press(tester, LogicalKeyboardKey.arrowLeft);
          expect(tileNode.hasPrimaryFocus, isTrue);
        },
      );

      testWidgets(
        'Right steps from a $name ListTile onto its trailing switch, and Left steps back',
        (tester) async {
          final tileNode = FocusNode(debugLabel: 'tile');
          final switchNode = FocusNode(debugLabel: 'switch');
          addTearDown(() {
            tileNode.dispose();
            switchNode.dispose();
          });

          await tester.pumpWidget(
            tvApp(
              Column(
                children: [
                  tile(
                    tileNode,
                    Switch(
                      focusNode: switchNode,
                      value: false,
                      onChanged: (_) {},
                    ),
                  ),
                ],
              ),
            ),
          );
          tileNode.requestFocus();
          await tester.pumpAndSettle();

          await press(tester, LogicalKeyboardKey.arrowRight);
          expect(switchNode.hasFocus, isTrue);

          await press(tester, LogicalKeyboardKey.arrowLeft);
          expect(tileNode.hasPrimaryFocus, isTrue);
        },
      );

      testWidgets(
        'Up and Down step between $name ListTiles, not onto their trailing controls',
        (tester) async {
          final tileNodes = List<FocusNode>.generate(
            3,
            (i) => FocusNode(debugLabel: 'tile_$i'),
          );
          final switchNodes = List<FocusNode>.generate(
            3,
            (i) => FocusNode(debugLabel: 'switch_$i'),
          );
          addTearDown(() {
            for (final FocusNode node in [...tileNodes, ...switchNodes]) {
              node.dispose();
            }
          });

          await tester.pumpWidget(
            tvApp(
              ListView(
                children: [
                  for (int i = 0; i < 3; i++)
                    tile(
                      tileNodes[i],
                      Switch(
                        focusNode: switchNodes[i],
                        value: true,
                        onChanged: (_) {},
                      ),
                    ),
                ],
              ),
            ),
          );
          tileNodes[0].requestFocus();
          await tester.pumpAndSettle();

          await press(tester, LogicalKeyboardKey.arrowDown);
          expect(tileNodes[1].hasPrimaryFocus, isTrue);
          await press(tester, LogicalKeyboardKey.arrowDown);
          expect(tileNodes[2].hasPrimaryFocus, isTrue);
          await press(tester, LogicalKeyboardKey.arrowUp);
          expect(tileNodes[1].hasPrimaryFocus, isTrue);
        },
      );
    }

    testWidgets('Up and Down land on a card, not on the ⋮ laid over it', (
      tester,
    ) async {
      final cards = List<FocusNode>.generate(
        3,
        (i) => FocusNode(debugLabel: 'card_$i'),
      );
      final menus = List<FocusNode>.generate(
        3,
        (i) => FocusNode(debugLabel: 'menu_$i'),
      );
      addTearDown(() {
        for (final FocusNode node in [...cards, ...menus]) {
          node.dispose();
        }
      });

      await tester.pumpWidget(
        tvApp(
          ListView(
            children: [
              for (int i = 0; i < 3; i++)
                SizedBox(
                  height: 90,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: InkWell(
                          focusNode: cards[i],
                          onTap: () {},
                          child: const Text('card'),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: IconButton(
                          focusNode: menus[i],
                          onPressed: () {},
                          icon: const Icon(Icons.more_vert),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
      cards[0].requestFocus();
      await tester.pumpAndSettle();

      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(cards[1].hasPrimaryFocus, isTrue);
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(cards[2].hasPrimaryFocus, isTrue);
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(cards[1].hasPrimaryFocus, isTrue);
    });

    testWidgets(
      'Down from a control right above a ⋮ lands on the card under it',
      (
        tester,
      ) async {
        final topNode = FocusNode(debugLabel: 'top');
        final cardNode = FocusNode(debugLabel: 'card');
        final menuNode = FocusNode(debugLabel: 'menu');
        addTearDown(() {
          topNode.dispose();
          cardNode.dispose();
          menuNode.dispose();
        });

        await tester.pumpWidget(
          tvApp(
            ListView(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: IconButton(
                      focusNode: topNode,
                      onPressed: () {},
                      icon: const Icon(Icons.search),
                    ),
                  ),
                ),
                SizedBox(
                  height: 90,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: InkWell(
                          focusNode: cardNode,
                          onTap: () {},
                          child: const Text('card'),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: IconButton(
                          focusNode: menuNode,
                          onPressed: () {},
                          icon: const Icon(Icons.more_vert),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
        topNode.requestFocus();
        await tester.pumpAndSettle();

        await press(tester, LogicalKeyboardKey.arrowDown);
        expect(cardNode.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets(
      'a list in a player bar that slid out of its box stays out of reach until it slides back',
      (tester) async {
        final quickNode = FocusNode(debugLabel: 'quick');
        final belowNode = FocusNode(debugLabel: 'below');
        final barNodes = List<FocusNode>.generate(
          3,
          (i) => FocusNode(debugLabel: 'bar_$i'),
        );
        final slide = AnimationController(
          vsync: tester,
          duration: const Duration(milliseconds: 200),
        );
        addTearDown(() {
          slide.dispose();
          for (final FocusNode node in [quickNode, belowNode, ...barNodes]) {
            node.dispose();
          }
        });

        // AppBarAni's bottom bar: slid down by 1.2 of its height, so it stays
        // on screen but leaves the clip of the player box.
        await tester.pumpWidget(
          tvApp(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRect(
                  child: SizedBox(
                    height: 240,
                    child: Stack(
                      children: [
                        Positioned(
                          top: 60,
                          left: 8,
                          width: 140,
                          height: 44,
                          child: ElevatedButton(
                            focusNode: quickNode,
                            onPressed: () {},
                            child: const Text('quick'),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 48,
                          child: SlideTransition(
                            position: slide.drive(
                              Tween<Offset>(
                                begin: const Offset(0, 1.2),
                                end: Offset.zero,
                              ),
                            ),
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                for (final FocusNode node in barNodes)
                                  SizedBox(
                                    width: 120,
                                    child: ElevatedButton(
                                      focusNode: node,
                                      onPressed: () {},
                                      child: const Text('bar'),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ElevatedButton(
                  focusNode: belowNode,
                  onPressed: () {},
                  child: const Text('below'),
                ),
              ],
            ),
          ),
        );
        quickNode.requestFocus();
        await tester.pumpAndSettle();

        await press(tester, LogicalKeyboardKey.arrowDown);
        expect(belowNode.hasPrimaryFocus, isTrue);

        slide.forward();
        await tester.pumpAndSettle();
        quickNode.requestFocus();
        await tester.pumpAndSettle();

        await press(tester, LogicalKeyboardKey.arrowDown);
        expect(barNodes[0].hasPrimaryFocus, isTrue);
      },
    );

    group('the login page opens on its QR tab', () {
      final navigator = GlobalKey<NavigatorState>();

      Future<void> pumpLoginApp(WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            navigatorObservers: [TvNavigationObserver()],
            builder: (context, child) => TvNavigation(child: child!),
            routes: {
              '/loginPage': (_) => const Scaffold(body: Text('login')),
              '/other': (_) => const Scaffold(body: Text('other')),
            },
            home: const Scaffold(body: Text('home')),
          ),
        );
        await tester.pumpAndSettle();
      }

      int currentTab() => Get.find<LoginPageController>().tabController.index;

      testWidgets('with its controller already registered', (tester) async {
        addTearDown(Get.reset);
        await pumpLoginApp(tester);
        Get.put<LoginPageController>(_FakeLoginController());

        navigator.currentState!.pushNamed('/loginPage');
        await tester.pumpAndSettle();

        expect(currentTab(), TvNavigationObserver.loginQrTabIndex);
      });

      testWidgets('with its controller registered a frame late', (
        tester,
      ) async {
        addTearDown(Get.reset);
        await pumpLoginApp(tester);

        navigator.currentState!.pushNamed('/loginPage');
        await tester.pump();
        Get.put<LoginPageController>(_FakeLoginController());
        await tester.pumpAndSettle();

        expect(currentTab(), TvNavigationObserver.loginQrTabIndex);
      });

      testWidgets('and gives up quietly without a controller', (tester) async {
        await pumpLoginApp(tester);

        navigator.currentState!.pushNamed('/loginPage');
        await tester.pumpAndSettle();

        expect(find.text('login'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('and another route leaves the tab alone', (tester) async {
        addTearDown(Get.reset);
        await pumpLoginApp(tester);
        Get.put<LoginPageController>(_FakeLoginController());

        navigator.currentState!.pushNamed('/other');
        await tester.pumpAndSettle();

        expect(currentTab(), 0);
      });
    });

    group('an inline sheet', () {
      late FocusNode leftNode;
      late FocusNode triggerNode;
      late FocusNode otherNode;
      late FocusNode inSheetNode;
      late GlobalKey<MiniScaffoldState> scaffold;
      late ValueNotifier<bool> showTrigger;
      late AnimationController sheetAnimation;

      setUp(() {
        leftNode = FocusNode(debugLabel: 'left');
        triggerNode = FocusNode(debugLabel: 'trigger');
        otherNode = FocusNode(debugLabel: 'other');
        inSheetNode = FocusNode(debugLabel: 'in_sheet');
        scaffold = GlobalKey<MiniScaffoldState>();
        showTrigger = ValueNotifier<bool>(true);
        addTearDown(() {
          leftNode.dispose();
          triggerNode.dispose();
          otherNode.dispose();
          inSheetNode.dispose();
          showTrigger.dispose();
        });
      });

      void showSheet() {
        scaffold.currentState!.showBottomSheet(
          (_) => ColoredBox(
            color: Colors.black,
            child: InkWell(
              focusNode: inSheetNode,
              onTap: () {},
              child: const SizedBox(height: 300, child: Text('in sheet')),
            ),
          ),
          constraints: const BoxConstraints(),
          transitionAnimationController: sheetAnimation,
        );
      }

      // The video page's shape: a left column whose button opens the sheet
      // after a request, and a MiniScaffold whose body holds a control that
      // opens it at once.
      Future<void> pumpSheetPage(
        WidgetTester tester, {
        bool otherInBody = true,
      }) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        sheetAnimation = AnimationController(
          vsync: tester,
          duration: const Duration(milliseconds: 240),
          reverseDuration: const Duration(milliseconds: 240),
        );
        addTearDown(sheetAnimation.dispose);

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => TvNavigation(child: child!),
            home: Scaffold(
              body: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 400,
                    child: ElevatedButton(
                      focusNode: leftNode,
                      onPressed: () => Future<void>.delayed(
                        const Duration(milliseconds: 120),
                        showSheet,
                      ),
                      child: const Text('left'),
                    ),
                  ),
                  SizedBox(
                    width: 500,
                    height: 540,
                    child: MiniScaffold(
                      key: scaffold,
                      body: Column(
                        children: [
                          ValueListenableBuilder<bool>(
                            valueListenable: showTrigger,
                            builder: (context, bool show, _) => show
                                ? InkWell(
                                    focusNode: triggerNode,
                                    autofocus: true,
                                    onTap: showSheet,
                                    child: const SizedBox(
                                      height: 60,
                                      child: Text('trigger'),
                                    ),
                                  )
                                : const SizedBox(height: 60),
                          ),
                          if (otherInBody)
                            InkWell(
                              focusNode: otherNode,
                              onTap: () {},
                              child: const SizedBox(
                                height: 60,
                                child: Text('other'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(triggerNode.hasPrimaryFocus, isTrue);
      }

      Future<void> openSheet(WidgetTester tester) async {
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(inSheetNode.hasPrimaryFocus, isTrue);
      }

      Future<void> frames(WidgetTester tester, int count) async {
        for (int i = 0; i < count; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      testWidgets('takes focus while it is still opening', (tester) async {
        await pumpSheetPage(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await frames(tester, 6);

        expect(sheetAnimation.status, AnimationStatus.forward);
        expect(inSheetNode.hasPrimaryFocus, isTrue);

        await tester.pumpAndSettle();
      });

      testWidgets('opened late by a control outside it takes focus at once', (
        tester,
      ) async {
        await pumpSheetPage(tester);
        leftNode.requestFocus();
        await tester.pumpAndSettle();

        // The sheet appears 120 ms in, about 8 frames, and is 240 ms long. An
        // empty probe would hold focus on the button for 12 frames more.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await frames(tester, 12);

        expect(sheetAnimation.status, AnimationStatus.forward);
        expect(inSheetNode.hasPrimaryFocus, isTrue);

        await tester.pumpAndSettle();
      });

      testWidgets('gives focus back the moment it starts closing', (
        tester,
      ) async {
        await pumpSheetPage(tester);
        await openSheet(tester);

        await tester.binding.handlePopRoute();
        await frames(tester, 4);

        expect(sheetAnimation.status, AnimationStatus.reverse);
        expect(find.text('in sheet'), findsOneWidget);
        expect(triggerNode.hasPrimaryFocus, isTrue);
        expect(
          TvFocusTraversalPolicy.isEffectivelyFocusable(inSheetNode),
          isFalse,
        );

        await tester.pumpAndSettle();
        expect(find.text('in sheet'), findsNothing);
        expect(triggerNode.hasPrimaryFocus, isTrue);
      });

      testWidgets('takes no keys while it closes', (tester) async {
        await pumpSheetPage(tester);
        await openSheet(tester);

        await tester.binding.handlePopRoute();
        await frames(tester, 4);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await frames(tester, 2);

        expect(sheetAnimation.status, AnimationStatus.reverse);
        expect(otherNode.hasPrimaryFocus, isTrue);

        await tester.pumpAndSettle();
      });

      testWidgets('closed while still opening gives focus back', (
        tester,
      ) async {
        await pumpSheetPage(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await frames(tester, 6);
        expect(sheetAnimation.status, AnimationStatus.forward);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('in sheet'), findsNothing);
        expect(triggerNode.hasPrimaryFocus, isTrue);
      });

      testWidgets('whose trigger is gone gives focus to its own body', (
        tester,
      ) async {
        await pumpSheetPage(tester);
        await openSheet(tester);

        showTrigger.value = false;
        await frames(tester, 4);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(otherNode.hasPrimaryFocus, isTrue);
      });

      testWidgets('with nothing left in its body gives focus to the page', (
        tester,
      ) async {
        await pumpSheetPage(tester, otherInBody: false);
        await openSheet(tester);

        showTrigger.value = false;
        await frames(tester, 4);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(leftNode.hasPrimaryFocus, isTrue);
      });
    });
  });

  group('opening an inline sheet (M27.12)', () {
    late GlobalKey<MiniScaffoldState> scaffold;
    late GlobalKey<MiniScaffoldState> innerScaffold;
    late _VisitCounter walks;
    late Map<String, FocusNode> nodes;

    FocusNode node(String label) => nodes.putIfAbsent(label, () {
      final FocusNode node = FocusNode(debugLabel: label);
      addTearDown(node.dispose);
      return node;
    });

    setUp(() {
      TvPlatform.setTvModeForTesting(true);
      scaffold = GlobalKey<MiniScaffoldState>();
      innerScaffold = GlobalKey<MiniScaffoldState>();
      walks = _VisitCounter();
      nodes = <String, FocusNode>{};
    });

    tearDown(() => TvPlatform.setTvModeForTesting(false));

    Widget button(
      String label,
      VoidCallback onPressed, {
      bool autofocus = false,
    }) => ElevatedButton(
      focusNode: node(label),
      autofocus: autofocus,
      onPressed: onPressed,
      child: Text(label),
    );

    void showSheet(GlobalKey<MiniScaffoldState> into, Widget child) =>
        into.currentState!.showBottomSheet(
          (_) => ColoredBox(color: Colors.black, child: child),
          constraints: const BoxConstraints(),
        );

    // The video page's shape: controls on the left, and on the right the
    // `MiniScaffold` its sheets open in.
    Future<void> pumpPage(WidgetTester tester, List<Widget> left) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, child) => TvNavigation(child: child!),
          home: Scaffold(
            body: _VisitCountingWidget(
              counter: walks,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 400, child: Column(children: left)),
                  SizedBox(
                    width: 500,
                    height: 540,
                    child: MiniScaffold(
                      key: scaffold,
                      body: Center(child: button('comment', () {})),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      walks.visits = 0;
    }

    testWidgets('a Select that opens none doesn\'t walk the page', (
      tester,
    ) async {
      int presses = 0;
      await pumpPage(tester, [button('点赞', () => presses++, autofocus: true)]);
      expect(node('点赞').hasPrimaryFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(presses, 1);
      expect(walks.visits, 0);
    });

    // 查看笔记, in the video page's ⋮ menu. The menu is still closing when the
    // sheet opens, and its item isn't where focus came from or goes back to.
    testWidgets('from a menu item: it takes focus, and gives it back to the '
        'menu\'s button', (tester) async {
      await pumpPage(tester, [
        PopupMenuButton<void>(
          child: const SizedBox(width: 80, height: 40, child: Text('⋮')),
          itemBuilder: (_) => [
            PopupMenuItem<void>(
              onTap: () => showSheet(
                scaffold,
                Center(child: button('note', () {})),
              ),
              child: const Text('查看笔记'),
            ),
          ],
        ),
      ]);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      final FocusNode more = FocusManager.instance.primaryFocus!;
      expect(node('comment').hasPrimaryFocus, isFalse);

      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(find.text('查看笔记'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(find.text('查看笔记'), findsNothing);
      expect(node('note').hasPrimaryFocus, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('note'), findsNothing);
      expect(more.hasPrimaryFocus, isTrue);
    });

    // From a control beside the first sheet, into a layout that came with that
    // sheet's content after it opened, so nothing but the walk finds it.
    testWidgets('over another one: it takes focus, and gives it back', (
      tester,
    ) async {
      final ValueNotifier<bool> loaded = ValueNotifier<bool>(false);
      addTearDown(loaded.dispose);
      await pumpPage(tester, [
        button(
          '评论详情',
          () => showSheet(
            scaffold,
            ValueListenableBuilder<bool>(
              valueListenable: loaded,
              builder: (_, bool loaded, _) => loaded
                  ? MiniScaffold(
                      key: innerScaffold,
                      body: Center(child: button('first', () {})),
                    )
                  : const Center(child: Text('loading')),
            ),
          ),
          autofocus: true,
        ),
        button(
          '对话列表',
          () =>
              showSheet(innerScaffold, Center(child: button('second', () {}))),
        ),
      ]);

      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      loaded.value = true;
      await tester.pumpAndSettle();
      expect(node('first').hasPrimaryFocus, isTrue);

      node('对话列表').requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(node('second').hasPrimaryFocus, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(node('对话列表').hasPrimaryFocus, isTrue);
      expect(find.text('first'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('first'), findsNothing);
      expect(node('评论详情').hasPrimaryFocus, isTrue);
    });

    // AI总结 waits for its request, and the user may move on meanwhile.
    testWidgets('late, after a request: it takes focus from where it is by '
        'then, and gives it back there', (tester) async {
      await pumpPage(tester, [
        button(
          'AI总结',
          () => Future<void>.delayed(
            const Duration(milliseconds: 400),
            () => showSheet(scaffold, Center(child: button('summary', () {}))),
          ),
          autofocus: true,
        ),
        button('投币', () {}),
      ]);

      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump(const Duration(milliseconds: 16));
      expect(node('投币').hasPrimaryFocus, isTrue);

      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(node('summary').hasPrimaryFocus, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(node('投币').hasPrimaryFocus, isTrue);
    });
  });

  // The player in fullscreen with the HUD hidden: focus is on a surface that
  // fills the screen, so no ring shows, and each frame of the video is checked.
  group('a focused control that fills the screen (M27.12)', () {
    late _VisitCounter measures;
    late FocusNode surface;
    late FocusNode control;
    late ValueNotifier<
      ({bool hud, bool offstage, bool ignored, bool control, double inset})
    >
    page;

    void show({
      bool hud = false,
      bool offstage = false,
      bool ignored = false,
      bool control = false,
      double inset = 0,
    }) => page.value = (
      hud: hud,
      offstage: offstage,
      ignored: ignored,
      control: control || hud,
      inset: inset,
    );

    setUp(() {
      TvPlatform.setTvModeForTesting(true);
      measures = _VisitCounter();
      surface = FocusNode(debugLabel: 'surface');
      control = FocusNode(debugLabel: 'control');
      page = ValueNotifier((
        hud: false,
        offstage: false,
        ignored: false,
        control: false,
        inset: 0,
      ));
    });

    tearDown(() => TvPlatform.setTvModeForTesting(false));

    Future<void> frames(WidgetTester tester, int count) async {
      for (int i = 0; i < count; i++) {
        tester.binding.scheduleFrame();
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    // As `TvPlayerHud` has it: the surface leaves the traversal while the HUD
    // is up, and focus is moved to the HUD by the code that opens it.
    Future<void> pumpPlayer(WidgetTester tester) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      addTearDown(surface.dispose);
      addTearDown(control.dispose);
      addTearDown(page.dispose);
      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, child) => TvNavigation(child: child!),
          navigatorObservers: [TvNavigationObserver()],
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: page,
              builder: (_, page, _) => Stack(
                children: [
                  Offstage(
                    offstage: page.offstage,
                    child: Padding(
                      padding: EdgeInsets.all(page.inset),
                      child: _MeasureCounting(
                        counter: measures,
                        child: IgnorePointer(
                          ignoring: page.ignored,
                          child: Focus(
                            focusNode: surface,
                            autofocus: true,
                            skipTraversal: page.hud,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (page.control)
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: ElevatedButton(
                        focusNode: control,
                        onPressed: () {},
                        child: const Text('暂停'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(surface.hasPrimaryFocus, isTrue);
      expect(_ringRect(tester), isNull);
      // Past a layer's 500 ms of re-measuring, if one opened.
      await frames(tester, 40);
      measures.visits = 0;
      await frames(tester, 10);
      expect(measures.visits, 0, reason: 'still measured at every frame');
    }

    testWidgets('is checked in full once, not at every frame', (tester) async {
      await pumpPlayer(tester);
      await frames(tester, 60);
      expect(measures.visits, 0);
      expect(surface.hasPrimaryFocus, isTrue);
    });

    testWidgets('loses focus to the HUD that opens over it', (tester) async {
      await pumpPlayer(tester);
      show(hud: true);
      await frames(tester, 3);
      expect(control.hasPrimaryFocus, isTrue);
      _expectRingOn(tester, control);

      show();
      surface.requestFocus();
      await frames(tester, 3);
      expect(surface.hasPrimaryFocus, isTrue);
      expect(_ringRect(tester), isNull);
      measures.visits = 0;
      await frames(tester, 10);
      expect(measures.visits, 0);
    });

    testWidgets('loses focus when it goes off stage', (tester) async {
      await pumpPlayer(tester);
      show(offstage: true, control: true);
      await frames(tester, 3);
      expect(control.hasPrimaryFocus, isTrue);
      _expectRingOn(tester, control);
    });

    testWidgets('loses focus when it can\'t have it any more', (tester) async {
      await pumpPlayer(tester);
      show(hud: true);
      surface.canRequestFocus = false;
      await frames(tester, 3);
      expect(control.hasPrimaryFocus, isTrue);
    });

    // Not settled: nothing announces the control that focus should go to.
    testWidgets('is checked on while the D-pad can\'t have it', (tester) async {
      await pumpPlayer(tester);
      show(ignored: true);
      // Focus goes away and comes back, so it's checked again.
      surface.unfocus();
      await frames(tester, 2);
      surface.requestFocus();
      await frames(tester, 10);
      expect(surface.hasPrimaryFocus, isTrue);
      expect(_ringRect(tester), isNull);

      show(ignored: true, control: true);
      await frames(tester, 3);
      expect(control.hasPrimaryFocus, isTrue);
    });

    testWidgets('gets the ring when it gets smaller', (tester) async {
      await pumpPlayer(tester);
      show(inset: 100);
      await frames(tester, 3);
      expect(surface.hasPrimaryFocus, isTrue);
      _expectRingOn(tester, surface);
    });

    testWidgets('gives focus to a dialog and a page, and has no ring when it '
        'comes back', (tester) async {
      await pumpPlayer(tester);
      final BuildContext context = surface.context!;
      final FocusNode button = FocusNode(debugLabel: 'button');
      addTearDown(button.dispose);
      Widget content() => Center(
        child: ElevatedButton(
          focusNode: button,
          onPressed: () {},
          child: const Text('1080P'),
        ),
      );

      for (final Future<void> Function() open in [
        () => showDialog<void>(context: context, builder: (_) => content()),
        () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => Scaffold(body: content())),
        ),
      ]) {
        unawaited(open());
        await tester.pumpAndSettle();
        expect(button.hasPrimaryFocus, isTrue);
        _expectRingOn(tester, button);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(surface.hasPrimaryFocus, isTrue);
        expect(_ringRect(tester), isNull);
      }
      await frames(tester, 40);
      measures.visits = 0;
      await frames(tester, 10);
      expect(measures.visits, 0);
    });
  });

  // The traversal and the ring share this rule (M27.12). In the list and the
  // page other checks hide the control as well.
  group('a control that its surroundings hide', () {
    late FocusNode hidden;
    late ScrollController list;
    late PageController pages;
    late ValueNotifier<bool> offstage;

    setUp(() {
      TvPlatform.setTvModeForTesting(true);
      hidden = FocusNode(debugLabel: 'hidden');
      list = ScrollController();
      pages = PageController();
      offstage = ValueNotifier<bool>(false);
    });

    tearDown(() => TvPlatform.setTvModeForTesting(false));

    final Map<String, (Widget Function(Widget), VoidCallback)> places = {
      'off stage': (
        (control) => ValueListenableBuilder<bool>(
          valueListenable: offstage,
          builder: (_, bool value, _) =>
              Offstage(offstage: value, child: control),
        ),
        () => offstage.value = true,
      ),
      'in a list, scrolled away and kept alive': (
        (control) => ListView.builder(
          controller: list,
          itemExtent: 100,
          itemCount: 100,
          itemBuilder: (_, int i) =>
              i == 0 ? _KeepAliveTestPage(child: control) : Text('$i'),
        ),
        () => list.jumpTo(5000),
      ),
      'on another page': (
        (control) => PageView(
          controller: pages,
          children: [
            _KeepAliveTestPage(child: control),
            const Text('page 2'),
          ],
        ),
        () => pages.jumpToPage(1),
      ),
    };

    for (final MapEntry(key: place, value: (build, hide)) in places.entries) {
      testWidgets('$place: no focus and no ring', (tester) async {
        addTearDown(hidden.dispose);
        addTearDown(list.dispose);
        addTearDown(pages.dispose);
        addTearDown(offstage.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: SizedBox.expand(
                  child: build(
                    Align(
                      child: TextButton(
                        focusNode: hidden,
                        autofocus: true,
                        onPressed: () {},
                        child: const Text('control'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(TvFocusTraversalPolicy.isEffectivelyFocusable(hidden), isTrue);
        _expectRingOn(tester, hidden);

        hide();
        await tester.pumpAndSettle();
        expect(hidden.context?.mounted, isTrue);
        expect(TvFocusTraversalPolicy.isEffectivelyFocusable(hidden), isFalse);
        expect(_ringRect(tester), isNull);
      });
    }
  });

  group('TvOwnFocusHighlight (M28.2)', () {
    setUp(() => TvPlatform.setTvModeForTesting(true));
    tearDown(() => TvPlatform.setTvModeForTesting(false));

    Future<void> frames(WidgetTester tester, int count) async {
      for (int i = 0; i < count; i++) {
        tester.binding.scheduleFrame();
        await tester.pump();
      }
    }

    testWidgets(
      'hides painted ring, keeps rect populated, and takes stationary short '
      'path',
      (tester) async {
        final measures = _VisitCounter();
        final node = FocusNode(debugLabel: 'ownFocus');
        addTearDown(node.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: Center(
                  child: _MeasureCounting(
                    counter: measures,
                    child: TvOwnFocusHighlight(
                      enabled: true,
                      child: ElevatedButton(
                        focusNode: node,
                        autofocus: true,
                        onPressed: () {},
                        child: const Text('无界按钮'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(node.hasPrimaryFocus, isTrue);
        final dynamic painter = _ringPainter(tester);
        expect(painter.rect, isNotNull);
        expect(painter.visible, isFalse);

        // Verify paint() emits no draw commands when hidden.
        final canvas = _RecordingCanvas();
        (painter as CustomPainter).paint(canvas, const Size(960, 540));
        expect(canvas.drawCalls, 0);

        // Stationary short path: zero full measurements across idle frames.
        await frames(tester, 40);
        measures.visits = 0;
        await frames(tester, 10);
        expect(measures.visits, 0, reason: 'stationary short path missed');
      },
    );

    testWidgets('toggling enabled updates ring visibility on the same node', (
      tester,
    ) async {
      final enabled = ValueNotifier<bool>(false);
      addTearDown(enabled.dispose);
      final node = FocusNode(debugLabel: 'toggleOwnFocus');
      addTearDown(node.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: TvNavigation(
            child: Scaffold(
              body: ValueListenableBuilder<bool>(
                valueListenable: enabled,
                builder: (_, bool own, _) => TvOwnFocusHighlight(
                  enabled: own,
                  child: ElevatedButton(
                    focusNode: node,
                    autofocus: true,
                    onPressed: () {},
                    child: const Text('切换高亮'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_ringPainter(tester).visible, isTrue);
      expect(_ringRect(tester), isNotNull);

      enabled.value = true;
      await tester.pump();
      await tester.pump();
      expect(_ringPainter(tester).visible, isFalse);
      expect(_ringRect(tester), isNotNull);

      enabled.value = false;
      await tester.pump();
      await tester.pump();
      expect(_ringPainter(tester).visible, isTrue);
      expect(_ringRect(tester), isNotNull);
    });

    testWidgets('preserves focus recovery near a removed control', (
      tester,
    ) async {
      final showMiddle = ValueNotifier<bool>(true);
      addTearDown(showMiddle.dispose);
      final leftNode = FocusNode(debugLabel: 'left');
      final midNode = FocusNode(debugLabel: 'mid');
      final farNode = FocusNode(debugLabel: 'far');
      addTearDown(() {
        leftNode.dispose();
        midNode.dispose();
        farNode.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: TvNavigation(
            child: Scaffold(
              body: TvOwnFocusHighlight(
                enabled: true,
                child: ValueListenableBuilder<bool>(
                  valueListenable: showMiddle,
                  builder: (_, bool present, _) => Row(
                    children: [
                      ElevatedButton(
                        focusNode: leftNode,
                        onPressed: () {},
                        child: const Text('左'),
                      ),
                      if (present)
                        Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: ElevatedButton(
                            focusNode: midNode,
                            autofocus: true,
                            onPressed: () {},
                            child: const Text('中'),
                          ),
                        ),
                      const Spacer(),
                      ElevatedButton(
                        focusNode: farNode,
                        onPressed: () {},
                        child: const Text('远'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(midNode.hasPrimaryFocus, isTrue);
      expect(_ringRect(tester), isNotNull);
      expect(_ringPainter(tester).visible, isFalse);

      showMiddle.value = false;
      await tester.pumpAndSettle();
      // Recovers to the nearer button (`leftNode`), proving previousRect
      // stayed populated while painting was hidden.
      expect(leftNode.hasPrimaryFocus, isTrue);
      expect(_ringRect(tester), isNotNull);
      expect(_ringPainter(tester).visible, isFalse);
    });
  });

  group('UgcIntroPanel focus and expand (M29.1)', () {
    setUp(() => TvPlatform.setTvModeForTesting(true));
    tearDown(() => TvPlatform.setTvModeForTesting(false));

    Future<void> pumpIntro(
      WidgetTester tester, {
      required ValueNotifier<bool> expanded,
      required VoidCallback onAi,
      required VoidCallback onCopyTitle,
      required VoidCallback onTag,
      String title = 'A very long sample video title for testing expand',
      bool enableAi = true,
      Widget? season,
    }) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: TvNavigation(
            child: Scaffold(
              body: Row(
                children: [
                  const SizedBox(width: 360, height: 540),
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                          sliver: SliverUgcIntro(
                            child: ValueListenableBuilder<bool>(
                              valueListenable: expanded,
                              builder: (context, isExpanded, _) {
                                Widget titleGesture(bool exp) =>
                                    GestureDetector(
                                      onLongPress: onCopyTitle,
                                      child: Text(
                                        title,
                                        maxLines: exp ? null : 2,
                                        overflow: exp
                                            ? TextOverflow.visible
                                            : TextOverflow.ellipsis,
                                      ),
                                    );

                                Widget stat = const Row(
                                  spacing: 10,
                                  children: [
                                    Text('1.2万'),
                                    Text('345'),
                                    Text('2026-12-28'),
                                  ],
                                );
                                if (enableAi) {
                                  stat = Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      stat,
                                      Positioned(
                                        right: 8,
                                        child: Center(
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: onAi,
                                            child: const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: Icon(
                                                Icons.auto_awesome,
                                                size: 18,
                                                semanticLabel: 'AI总结',
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }

                                final Widget body = GestureDetector(
                                  onTap: () => expanded.value = !expanded.value,
                                  child: TranslucentColumn(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 8),
                                      ExpandablePanel(
                                        collapsed: titleGesture(false),
                                        expanded: titleGesture(true),
                                        expand: isExpanded,
                                      ),
                                      const SizedBox(height: 8),
                                      stat,
                                      AnimatedHeightWidgetExt(
                                        expand: isExpanded,
                                        duration: const Duration(
                                          milliseconds: 300,
                                        ),
                                        child: TranslucentColumn(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const SizedBox(
                                              height: 8,
                                              width: double.infinity,
                                            ),
                                            Row(
                                              spacing: 12,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                GestureDetector(
                                                  onTap: () {},
                                                  child: const Text('BV1test'),
                                                ),
                                                GestureDetector(
                                                  onTap: () {},
                                                  child: const Text('av12345'),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            const Text('description text'),
                                            NoTranslucentArea(
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 8,
                                                ),
                                                child: Wrap(
                                                  spacing: 8,
                                                  runSpacing: 8,
                                                  children: [
                                                    GestureDetector(
                                                      onTap: onTag,
                                                      child: const Text('标签一'),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );

                                return UgcIntroLayout(
                                  isPortrait: false,
                                  user: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {},
                                    child: const Text('UP主'),
                                  ),
                                  body: body,
                                  actions: Row(
                                    children: [
                                      Expanded(
                                        child: IconButton(
                                          onPressed: () {},
                                          icon: const Icon(
                                            Icons.thumb_up,
                                            semanticLabel: '点赞',
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: IconButton(
                                          onPressed: () {},
                                          icon: const Icon(
                                            Icons.share,
                                            semanticLabel: '分享',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  season: season,
                                  part: null,
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    String focusTexts() {
      final f = FocusManager.instance.primaryFocus;
      if (f?.context is! Element) return '';
      final texts = <String>[];
      void visit(Element e) {
        final w = e.widget;
        if (w is Text && w.data != null) texts.add(w.data!);
        if (w is Icon && w.semanticLabel != null) {
          texts.add(w.semanticLabel!);
        }
        e.visitChildElements(visit);
      }
      visit(f!.context as Element);
      return texts.join('|');
    }

    testWidgets(
      'Select on title toggles 简介 expand while keeping focus on title, and Down reaches bvid and tags',
      (tester) async {
        final expanded = ValueNotifier<bool>(false);
        addTearDown(expanded.dispose);
        int copyCount = 0;
        int tagTaps = 0;

        await pumpIntro(
          tester,
          expanded: expanded,
          enableAi: false,
          onAi: () {},
          onCopyTitle: () => copyCount++,
          onTag: () => tagTaps++,
        );

        final titleFocus = Focus.of(
          tester.element(
            find.text('A very long sample video title for testing expand').first,
          ),
        );
        titleFocus.requestFocus();
        await tester.pumpAndSettle();

        // Short Select toggles expand and keeps focus on title.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(expanded.value, isTrue);
        expect(copyCount, 0);
        expect(titleFocus.hasPrimaryFocus, isTrue);

        // Down reaches bvid, Right reaches av, Down reaches tag.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(focusTexts(), 'BV1test');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(focusTexts(), 'av12345');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          focusTexts(),
          '标签一',
          reason:
              'primary=${FocusManager.instance.primaryFocus} '
              'rect=${FocusManager.instance.primaryFocus?.rect}',
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(tagTaps, 1);

        // Long-press Select on title still copies title without toggling expand.
        titleFocus.requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(copyCount, 1);
        expect(expanded.value, isTrue);

        // A second short Select collapses 简介 again.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(expanded.value, isFalse);
      },
    );

    testWidgets(
      'AI总结 icon is reachable by Down from short and long titles above a SeasonPanel, and Select triggers its onTap',
      (tester) async {
        for (final String title in [
          '短标题',
          'A very long sample video title for testing expand',
        ]) {
          final expanded = ValueNotifier<bool>(false);
          addTearDown(expanded.dispose);
          int aiTaps = 0;

          await pumpIntro(
            tester,
            title: title,
            expanded: expanded,
            onAi: () => aiTaps++,
            onCopyTitle: () {},
            onTag: () {},
            season: SizedBox(
              width: double.infinity,
              height: 44,
              child: InkWell(
                onTap: () {},
                child: const Text('合集面板'),
              ),
            ),
          );

          final titleFocus = Focus.of(
            tester.element(find.text(title).first),
          );
          titleFocus.requestFocus();
          await tester.pumpAndSettle();

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(focusTexts(), 'AI总结', reason: 'title="$title"');

          await tester.sendKeyEvent(LogicalKeyboardKey.select);
          await tester.pumpAndSettle();
          expect(aiTaps, 1, reason: 'title="$title"');

          // Down from AI总结 reaches 分享 (rightmost action directly below
          // stat when crossAxisExtent < 600, matching TV split view), and Up
          // returns to AI总结, then title.
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(focusTexts(), '分享', reason: 'title="$title"');

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          expect(focusTexts(), 'AI总结', reason: 'title="$title"');

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          expect(focusTexts(), title, reason: 'title="$title"');
        }
      },
    );

    testWidgets(
      'body GestureDetector does not swallow AI总结 as a micro-action',
      (tester) async {
        final expanded = ValueNotifier<bool>(false);
        addTearDown(expanded.dispose);
        final prevRecord = TvFocusTraversalPolicy.debugRecordScores;
        TvFocusTraversalPolicy.debugRecordScores = true;
        addTearDown(() {
          TvFocusTraversalPolicy.debugRecordScores = prevRecord;
          TvFocusTraversalPolicy.debugLastDecision.value = null;
        });

        await pumpIntro(
          tester,
          title: '短标题',
          expanded: expanded,
          onAi: () {},
          onCopyTitle: () {},
          onTag: () {},
        );

        // Focus the body GestureDetector itself and verify AI总结 is NOT
        // dropped as a 'sec' micro-action owned by a non-primary container.
        final aiNode = Focus.of(tester.element(find.bySemanticsLabel('AI总结')));
        final bodyNode = aiNode.ancestors.firstWhere(
          (FocusNode n) => n.context?.widget is Focus,
        );
        bodyNode.requestFocus();
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        final decision = TvFocusTraversalPolicy.debugLastDecision.value;
        expect(decision, isNotNull);
        final aiScore = decision!.scores.firstWhere(
          (TvFocusScore s) => identical(s.node, aiNode),
        );
        expect(aiScore.dropped, isNot('sec'));
      },
    );

    testWidgets(
      'nested GestureDetector with non-null onTap still calls only its own onTap',
      (tester) async {
        int outerTaps = 0;
        int innerTaps = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: TvNavigation(
              child: Scaffold(
                body: GestureDetector(
                  onTap: () => outerTaps++,
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () => innerTaps++,
                        onLongPress: () {},
                        child: const Text('inner'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        Focus.of(tester.element(find.text('inner'))).requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();

        expect(innerTaps, 1);
        expect(outerTaps, 0);
      },
    );
  });
}

// The ring is the last CustomPaint under TvNavigation; its painter exposes the
// rect it draws and whether painting is enabled.
dynamic _ringPainter(WidgetTester tester) {
  final Finder ring = find
      .descendant(
        of: find.byType(TvNavigation),
        matching: find.byType(CustomPaint),
      )
      .last;
  return tester.widget<CustomPaint>(ring).painter!;
}

Rect? _ringRect(WidgetTester tester) => _ringPainter(tester).rect as Rect?;

/// Draws frames that nothing on the page asked for, and expects the ring to
/// stay as it is, and so not to be painted again.
Future<void> _expectStillRing(WidgetTester tester) async {
  final Rect? before = _ringRect(tester);
  expect(before, isNotNull, reason: 'no focus ring is shown');
  for (int i = 0; i < 5; i++) {
    tester.binding.scheduleFrame();
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(_ringRect(tester), same(before));
}

void _expectRingOn(WidgetTester tester, FocusNode node) {
  final Rect? rect = _ringRect(tester);
  expect(rect, isNotNull, reason: 'no focus ring is shown');
  expect(rect!.left, closeTo(node.rect.left, 0.5));
  expect(rect.top, closeTo(node.rect.top, 0.5));
  expect(rect.right, closeTo(node.rect.right, 0.5));
  expect(rect.bottom, closeTo(node.rect.bottom, 0.5));
}

void _expectOnScreen(WidgetTester tester, FocusNode node) {
  final Rect screen = tester.getRect(find.byType(TvNavigation));
  expect(
    screen.expandToInclude(node.rect),
    screen,
    reason: '$node is off screen at ${node.rect}',
  );
}

// A horizontal row of 300 px cards in a vertical list, with a button above or
// below it, as 查看更多 sits by a row in lib/pages/pgc/view.dart. The button
// lines up with the row's end when it's below, and its start when it's above.
Widget _cardRowWithButton({
  required ScrollController row,
  required List<FocusNode> cards,
  required FocusNode button,
  required bool buttonBelowRow,
}) {
  final Widget buttonRow = Align(
    alignment: buttonBelowRow ? Alignment.centerRight : Alignment.centerLeft,
    child: SizedBox(
      width: 100,
      height: 60,
      child: InkWell(
        focusNode: button,
        onTap: () {},
        child: const Text('button'),
      ),
    ),
  );
  return MaterialApp(
    home: TvNavigation(
      child: Scaffold(
        body: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (!buttonBelowRow) buttonRow,
            SizedBox(
              height: 200,
              child: ListView.separated(
                controller: row,
                scrollDirection: Axis.horizontal,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: cards.length,
                separatorBuilder: (_, _) => const SizedBox(width: 20),
                itemBuilder: (_, i) => SizedBox(
                  width: 300,
                  child: InkWell(
                    focusNode: cards[i],
                    onTap: () {},
                    child: Text('card $i'),
                  ),
                ),
              ),
            ),
            if (buttonBelowRow) buttonRow,
          ],
        ),
      ),
    ),
  );
}

class _KeepAliveTestPage extends StatefulWidget {
  const _KeepAliveTestPage({required this.child});

  final Widget child;

  @override
  State<_KeepAliveTestPage> createState() => _KeepAliveTestPageState();
}

class _KeepAliveTestPageState extends State<_KeepAliveTestPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _CallCountingRenderBox extends RenderProxyBox {
  int localToGlobalCalls = 0;

  @override
  Offset localToGlobal(Offset point, {RenderObject? ancestor}) {
    localToGlobalCalls++;
    return super.localToGlobal(point, ancestor: ancestor);
  }
}

class _CallCountingWidget extends SingleChildRenderObjectWidget {
  const _CallCountingWidget({
    required super.child,
    required this.onRenderBoxCreated,
  });

  final void Function(_CallCountingRenderBox) onRenderBoxCreated;

  @override
  RenderObject createRenderObject(BuildContext context) {
    final box = _CallCountingRenderBox();
    onRenderBoxCreated(box);
    return box;
  }
}

/// Counts how often something walks the element tree through it.
class _VisitCounter {
  int visits = 0;
}

class _VisitCountingWidget extends StatelessWidget {
  const _VisitCountingWidget({required this.counter, required this.child});

  final _VisitCounter counter;
  final Widget child;

  @override
  StatelessElement createElement() => _VisitCountingElement(this);

  @override
  Widget build(BuildContext context) => child;
}

class _VisitCountingElement extends StatelessElement {
  _VisitCountingElement(_VisitCountingWidget super.widget);

  @override
  void visitChildren(ElementVisitor visitor) {
    (widget as _VisitCountingWidget).counter.visits++;
    super.visitChildren(visitor);
  }
}

/// Counts how often a position is worked out through it (`localToGlobal`).
class _MeasureCounting extends SingleChildRenderObjectWidget {
  const _MeasureCounting({required this.counter, required super.child});

  final _VisitCounter counter;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureCounting(counter);
}

class _RenderMeasureCounting extends RenderProxyBox {
  _RenderMeasureCounting(this.counter);

  final _VisitCounter counter;

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    counter.visits++;
    super.applyPaintTransform(child, transform);
  }
}

/// A login controller that doesn't ask the network for a QR code.
class _FakeLoginController extends LoginPageController {
  @override
  Future<void> refreshQRCode() async {}
}

class _RecordingCanvas extends Fake implements Canvas {
  int drawCalls = 0;

  @override
  void drawRRect(RRect rrect, Paint paint) => drawCalls++;

  @override
  void drawRect(Rect rect, Paint paint) => drawCalls++;

  @override
  void drawPath(Path path, Paint paint) => drawCalls++;
}
