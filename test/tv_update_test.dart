// 检查更新 offers each fork release at startup (docs/tv/PLAN.md, M27.1).
import 'dart:io';

import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/tv/tv_navigation.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_update.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/update.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('at startup', () {
    const newest = 'v2.2.1-fork.6506';

    test('a build older than the release is offered it', () {
      expect(TvUpdate.offersAtStartup(newest, build: 6453), isTrue);
      expect(TvUpdate.offersAtStartup(newest, build: 6505), isTrue);
      expect(TvUpdate.offersAtStartup('v2.2.2-fork.6600', build: 6506), isTrue);
    });

    test('a build of the release, or a newer one, is not', () {
      expect(TvUpdate.offersAtStartup(newest, build: 6506), isFalse);
      expect(TvUpdate.offersAtStartup(newest, build: 6512), isFalse);
      // Build numbers are compared as numbers.
      expect(
        TvUpdate.offersAtStartup('v2.2.1-fork.10000', build: 9999),
        isTrue,
      );
    });

    test("a four-part version's tag is read too", () {
      const tag = 'v2.2.0.2-fork.6040';
      expect(TvUpdate.offersAtStartup(tag, build: 6039), isTrue);
      expect(TvUpdate.offersAtStartup(tag, build: 6040), isFalse);
    });

    test('a local build without the dart-defines stays quiet', () {
      // This test runs without them, as such a build does.
      expect(TvUpdate.offersAtStartup(newest), isFalse);
    });

    test('a release without the fork tag is not offered', () {
      for (final tag in [null, 6506, '', 'v2.2.2', 'v2.2.1-fork.', 'fork.9']) {
        expect(TvUpdate.offersAtStartup(tag, build: 6453), isFalse);
      }
    });
  });

  // As before M27.1: these pin what the old code in update.dart answered.
  group('by hand', () {
    Map release(String tag, {String commit = 'aaa', String body = ''}) => {
      'tag_name': tag,
      'target_commitish': commit,
      'body': body,
      'created_at': '2026-12-22T08:55:16Z',
    };
    const createdAt = 1797929716;

    bool isLatest(
      Map release, {
      String? name,
      String version = '2.2.1',
      String commit = 'aaa',
      int build = 6506,
      int buildTime = 0,
    }) => TvUpdate.isLatest(
      release,
      name ?? 'PiliPlus ${release['tag_name'].substring(1)}',
      version: version,
      commit: commit,
      build: build,
      buildTime: buildTime,
    );

    test('the same version is the newest only at the same commit', () {
      final newest = release('v2.2.1-fork.6506');
      expect(isLatest(newest), isTrue);
      expect(isLatest(newest, commit: 'bbb', build: 6453), isFalse);
      expect(isLatest(newest, commit: 'bbb', build: 6512), isFalse);
      expect(isLatest(newest, commit: 'N/A'), isTrue);
      expect(isLatest(release('v2.2.1-fork.6506', commit: '')), isTrue);
    });

    test('another version is offered', () {
      expect(isLatest(release('v2.2.2-fork.6600')), isFalse);
      expect(
        isLatest(
          release('v9', body: 'Based on upstream release v2.2.2'),
          name: 'x',
        ),
        isFalse,
      );
      expect(isLatest(release('v9'), name: '2.2.1+6600'), isTrue);
    });

    test('without two versions to compare, the build or its time decides', () {
      final fourPart = release('v2.2.0.2-fork.6040');
      expect(isLatest(fourPart, buildTime: createdAt), isTrue);
      expect(isLatest(fourPart, buildTime: createdAt - 1), isFalse);
      final byBuild = release('v9');
      expect(isLatest(byBuild, name: 'x+6506'), isTrue);
      expect(isLatest(byBuild, name: 'x+6507'), isFalse);
      // A local build without the dart-defines: every release is newer.
      expect(
        TvUpdate.isLatest(release('v2.2.1-fork.6506'), 'PiliPlus 2.2.1'),
        isFalse,
      );
    });
  });

  test('nothing runs at startup with 检查更新 off, as the TV starts', () {
    expect(
      File('lib/pages/main/controller.dart').readAsStringSync(),
      contains('if (Pref.autoUpdate) {\n      Update.checkUpdate();\n    }'),
    );
    expect(TvPlatform.defaultTvSettings[SettingBoxKey.autoUpdate], isFalse);
  });

  test("the release's tag and the build's number are the same count", () {
    final workflow = File(
      '.github/workflows/tv-release.yml',
    ).readAsStringSync();
    expect(
      workflow,
      contains(r'"${base_version}-fork.$(git rev-list --count HEAD)"'),
    );
    expect(workflow, contains(r'release_tag="v${release_version}"'));
    expect(workflow, contains('--dart-define-from-file=pili_release.json'));
    final script = File('lib/scripts/build.ps1').readAsStringSync();
    expect(script, contains(r'[int](git rev-list --count HEAD)'));
    expect(script, contains(r"'pili.code' = $versionCode"));
  });

  // The prompt itself, opened by the real `Update.checkUpdate`. Only GitHub's
  // answer and the build number are made up.
  group('🎉 发现新版本', () {
    const title = '🎉 发现新版本 ';
    const link = '点此查看完整更新(即commit)内容';
    // The button after 取消 is 更新 on Android. A test runs on the computer's
    // own system, whose button stands in the same place.
    final update = Platform.isLinux
        ? 'rpm'
        : Platform.isWindows
        ? 'zip'
        : '下载';
    late Directory tempDir;
    late String body;

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('tv_update_test');
      Hive.init(tempDir.path);
      GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
      Request();
      Request.dio.interceptors.insert(
        0,
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: [
                {
                  'tag_name': 'v2.2.1-fork.6506',
                  'name': 'PiliPlus 2.2.1-fork.6506',
                  'body': body,
                  'created_at': '2026-12-22T08:55:16Z',
                  'assets': const [],
                },
              ],
            ),
          ),
        ),
      );
    });

    tearDownAll(() async {
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    setUp(() async {
      body = 'notes';
      TvUpdate.buildForTesting = 6453;
      TvPlatform.setTvModeForTesting(true);
      await GStorage.setting.put(SettingBoxKey.autoUpdate, true);
    });

    tearDown(() {
      TvUpdate.buildForTesting = null;
      TvPlatform.setTvModeForTesting(false);
    });

    /// As `MyApp._builder` nests them, with the app's observers.
    Future<void> pumpHome(WidgetTester tester, Widget home) async {
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [
            if (TvPlatform.isTv) TvNavigationObserver(),
            FlutterSmartDialog.observer,
          ],
          builder: FlutterSmartDialog.init(
            builder: (_, child) =>
                TvPlatform.isTv ? TvNavigation(child: child!) : child!,
          ),
          home: Scaffold(body: home),
        ),
      );
      await tester.pumpAndSettle();
    }

    Widget card({VoidCallback? onTap}) =>
        ListTile(autofocus: true, title: const Text('card'), onTap: onTap);

    /// The text of the control that has focus, or null.
    String? focused(WidgetTester tester) {
      final context = FocusManager.instance.primaryFocus?.context;
      if (context == null) return null;
      final texts = find.descendant(
        of: find.byElementPredicate((element) => element == context),
        matching: find.byType(Text),
      );
      return texts.evaluate().length == 1
          ? tester.widget<Text>(texts).data
          : null;
    }

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    /// Not awaited: dio works through timers, which only a pump runs.
    Future<void> check(WidgetTester tester) async {
      Update.checkUpdate();
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(find.text(title), findsOne);
    }

    bool isOn() => GStorage.setting.get(SettingBoxKey.autoUpdate);

    for (final (name, home) in [
      ('a focused card', card(onTap: () {})),
      ('a page with nothing to focus yet', const SizedBox.expand()),
    ]) {
      for (final (notes, text) in [
        ('short notes', 'notes'),
        ('long notes', 'notes\n' * 60),
      ]) {
        testWidgets('at startup over $name, with $notes: 取消 has the focus, and '
            'one Select only closes it', (tester) async {
          body = text;
          await pumpHome(tester, home);
          final before = FocusManager.instance.primaryFocus;
          await check(tester);
          await tester.pumpAndSettle();
          expect(focused(tester), '取消');

          await press(tester, LogicalKeyboardKey.select);
          expect(find.text(title), findsNothing);
          expect(isOn(), isTrue);
          expect(FocusManager.instance.primaryFocus, before);
        });
      }
    }

    testWidgets('a page that asks for focus late leaves it on 取消', (
      tester,
    ) async {
      final loaded = ValueNotifier(false);
      addTearDown(loaded.dispose);
      await pumpHome(
        tester,
        ValueListenableBuilder(
          valueListenable: loaded,
          builder: (_, value, _) => value ? card(onTap: () {}) : const Text(''),
        ),
      );
      await check(tester);
      loaded.value = true;
      await tester.pumpAndSettle();
      expect(focused(tester), '取消');
    });

    testWidgets("Left is 不再提醒 and Right is 更新, in upstream's order", (
      tester,
    ) async {
      await pumpHome(tester, card(onTap: () {}));
      await check(tester);
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(focused(tester), update);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(focused(tester), '取消');
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(focused(tester), '不再提醒');

      await press(tester, LogicalKeyboardKey.select);
      expect(find.text(title), findsNothing);
      expect(isOn(), isFalse);
    });

    testWidgets('the check by hand has no 不再提醒 and opens on 取消 too', (
      tester,
    ) async {
      await pumpHome(tester, card(onTap: () => Update.checkUpdate(false)));
      await press(tester, LogicalKeyboardKey.select);
      expect(find.text(title), findsOne);
      expect(find.text('不再提醒'), findsNothing);
      expect(focused(tester), '取消');
      await press(tester, LogicalKeyboardKey.select);
      expect(find.text(title), findsNothing);
      expect(focused(tester), 'card');
    });

    for (final isAuto in [true, false]) {
      testWidgets('a Select held since before it opens presses nothing on it '
          '(${isAuto ? 'at startup' : 'by hand'})', (tester) async {
        int taps = 0;
        await pumpHome(
          tester,
          card(
            onTap: () {
              taps++;
              Update.checkUpdate(isAuto);
            },
          ),
        );
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        for (int i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
        }
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(taps, 1);
        expect(find.text(title), findsOne);
        expect(focused(tester), '取消');
        expect(isOn(), isTrue);
        await press(tester, LogicalKeyboardKey.select);
        expect(find.text(title), findsNothing);
        expect(isOn(), isTrue);
      });
    }

    testWidgets('not on the TV, no button asks for focus', (tester) async {
      TvPlatform.setTvModeForTesting(false);
      // With nothing focused, an autofocus would take it.
      await pumpHome(tester, const SizedBox.expand());
      final before = FocusManager.instance.primaryFocus;
      await check(tester);
      await tester.pumpAndSettle();
      final buttons = tester.widgetList<TextButton>(find.byType(TextButton));
      expect(
        [for (final button in buttons) (button.child! as Text).data].take(4),
        [link, '不再提醒', '取消', update],
      );
      expect(buttons.any((button) => button.autofocus), isFalse);
      expect(FocusManager.instance.primaryFocus, before);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing);
      expect(isOn(), isTrue);
    });
  });
}
