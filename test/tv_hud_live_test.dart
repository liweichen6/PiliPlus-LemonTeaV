// Live room HUD entries and groups (`M15.3`) and closing a SuperChat
// (`M15.2`) (docs/tv/PLAN.md, M27.15).

import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models_new/live/live_room_info_h5/anchor_info.dart';
import 'package:PiliPlus/models_new/live/live_room_info_h5/base_info.dart';
import 'package:PiliPlus/models_new/live/live_room_info_h5/data.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/codec.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/format.dart'
    as live_format;
import 'package:PiliPlus/models_new/live/live_room_play_info/stream.dart'
    as live_stream;
import 'package:PiliPlus/models_new/live/live_room_play_info/url_info.dart';
import 'package:PiliPlus/models_new/live/live_superchat/item.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'tv_path_harness.dart';

import 'tv_hud_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpHudTestEnvironment();

  group('live room entries and groups (M15.3)', _liveRoomTests);

  group('closing a SuperChat (M15.2)', _superChatTests);
}

void _liveRoomTests() {
  test('every entry is scoped: a live room keeps the agreed entries, and the '
      'new ones are live-only', () {
    expect(
      [
        for (final TvHudActionId id in TvHudActionId.values)
          if (id.scope.allows(live: true)) id,
      ],
      [
        TvHudActionId.quality,
        TvHudActionId.liveRoute,
        TvHudActionId.videoFit,
        TvHudActionId.danmakuToggle,
        TvHudActionId.danmakuSettings,
        TvHudActionId.sendDanmaku,
        TvHudActionId.liveDmBlock,
        TvHudActionId.superChat,
        TvHudActionId.playerVolume,
        TvHudActionId.shutdownTimer,
        TvHudActionId.reload,
        TvHudActionId.playerInfo,
        TvHudActionId.hudStyle,
        TvHudActionId.editButtons,
      ],
    );
    for (final TvHudActionId id in [
      TvHudActionId.liveRoute,
      TvHudActionId.sendDanmaku,
      TvHudActionId.liveDmBlock,
      TvHudActionId.superChat,
    ]) {
      expect(id.scope, TvHudScope.live, reason: '$id');
      expect(id.pinnable, isTrue, reason: '$id');
    }
    expect(TvHudActionId.reload.titleFor(live: true), '刷新');
    expect(TvHudActionId.reload.titleFor(live: false), '重新加载');
  });

  testWidgets('a video resolves no live entry, and a live room no video '
      'entry', (tester) async {
    final ActionScene scene = hudLiveScene()..onRefresh = () {};
    final TvHudActionSource source = await scene.pump(tester);
    for (final TvHudActionId id in TvHudActionId.values) {
      if (!id.scope.allows(live: true)) {
        expect(hudIds(source, id), isEmpty, reason: '$id in a live room');
      }
    }
    expect(hudIds(source, TvHudActionId.liveRoute), ['liveRoute']);
    expect(hudIds(source, TvHudActionId.sendDanmaku), ['sendDanmaku']);
    expect(hudIds(source, TvHudActionId.liveDmBlock), ['liveDmBlock']);

    scene.pl.isLive = false;
    for (final TvHudActionId id in [
      TvHudActionId.liveRoute,
      TvHudActionId.sendDanmaku,
      TvHudActionId.liveDmBlock,
      TvHudActionId.superChat,
    ]) {
      expect(hudIds(source, id), isEmpty, reason: '$id in a video');
    }
  });

  testWidgets('切换路线 lists the routes under 协议 · 格式 headers with the '
      'current one marked; choosing one reloads from it and saves it', (
    tester,
  ) async {
    final ActionScene scene = hudLiveScene();
    final FakeLiveRoomController live = hudLiveOf(scene)
      ..codecIndex = 0
      ..liveUrlIndex = 1; // cn-b
    final TvHudActionSource source = await scene.pump(tester);
    await hudPress(tester, dpadUp);

    hudOne(source, TvHudActionId.liveRoute).onPressed();
    await tester.pumpAndSettle();
    expect(hudOptionList, findsOneWidget);
    final List<String> rows = [
      for (int i = 0; i < 6; i++)
        tester
            .widgetList<Text>(
              find.descendant(of: hudOptionRow(i), matching: find.byType(Text)),
            )
            .first
            .data!,
    ];
    expect(rows, [
      'http_stream · flv',
      'avc (原画) · cn-a.bilivideo.com',
      'avc (原画) · cn-b.bilivideo.com',
      'hevc (原画) · cn-c.bilivideo.com',
      'http_hls · fmp4',
      'avc (蓝光) · cn-d.bilivideo.com',
    ]);
    // Focus starts on the current route; headers can't take focus.
    expect(hudFocusOn(TvPlayerHud.optionItemKey(2)), isTrue);
    await hudPress(tester, dpadUp);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(1)), isTrue);
    await hudPress(tester, dpadDown);
    await hudPress(tester, dpadDown);
    await hudPress(tester, dpadDown);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(5)), isTrue);
    await hudPress(tester, dpadSelect);

    expect(hudOptionList, findsNothing);
    expect(live.initLiveUrlCalls, [(1, 0, 0, 0)]);
    expect(GStorage.setting.get(SettingBoxKey.liveStream), [
      'http_hls',
      'fmp4',
      'avc',
    ]);
  });

  testWidgets('切换路线 is hidden until the room\'s routes have loaded, and '
      'choosing the current route changes nothing', (tester) async {
    final ActionScene scene = hudLiveScene();
    final FakeLiveRoomController live = hudLiveOf(scene)..streams = null;
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.liveRoute), isEmpty);

    live.streams = hudLiveStreams();
    hudOne(source, TvHudActionId.liveRoute).onPressed();
    await tester.pumpAndSettle();
    expect(hudFocusOn(TvPlayerHud.optionItemKey(1)), isTrue);
    await hudPress(tester, dpadSelect);
    expect(hudOptionList, findsNothing);
    expect(live.initLiveUrlCalls, isEmpty);
    expect(GStorage.setting.get(SettingBoxKey.liveStream), isNull);
  });

  testWidgets('on ExoPlayer, 切换路线 has no FLV HEVC rows, marks the HLS '
      'fMP4 HEVC host that plays, and each row plays its own host (N2, '
      'M19.13)', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = hudLiveScene();
    final FakeLiveRoomController live = hudLiveOf(scene)
      ..streams = [
        ...hudLiveStreams(),
        live_stream.Stream(
          protocolName: 'http_hls',
          format: [
            live_format.Format(
              formatName: 'fmp4',
              codec: [
                CodecItem(
                  codecName: 'hevc',
                  currentQn: LiveQuality.origin,
                  acceptQn: const [LiveQuality.origin],
                  baseUrl: '/live',
                  urlInfo: [
                    UrlInfo(host: 'https://cn-e.bilivideo.com', extra: ''),
                    UrlInfo(host: 'https://cn-f.bilivideo.com', extra: ''),
                  ],
                ),
              ],
            ),
          ],
        ),
      ]
      // What initLiveUrl's TV hook leaves after a saved FLV HEVC choice
      // and the room's second HEVC host.
      ..streamIndex = 2
      ..formatIndex = 0
      ..codecIndex = 0
      ..liveUrlIndex = 1;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await TvExoPlayer.create(isLive: () => true);
    scene.pl.exoPlayer = exo;
    // The live `画质` button shows only the selected quality name, with no
    // decoded `· <res/fps>` suffix even once a frame is out (2026-12-27).
    exo.facts
      ..setVideo({'width': 1920, 'height': 1080, 'frameRate': 60})
      ..setFirstFrame(420)
      ..setMeasuredFps(59.6);
    await tester.pumpAndSettle();
    await hudPress(tester, dpadUp);

    hudOne(source, TvHudActionId.liveRoute).onPressed();
    await tester.pumpAndSettle();
    final List<String> rows = [
      for (int i = 0; i < 8; i++)
        if (tester.any(hudOptionRow(i)))
          tester
              .widgetList<Text>(
                find.descendant(of: hudOptionRow(i), matching: find.byType(Text)),
              )
              .first
              .data!,
    ];
    expect(rows, [
      'FLV（http_stream · flv）',
      'AVC · 原画 · cn-a.bilivideo.com',
      'AVC · 原画 · cn-b.bilivideo.com',
      'HLS fMP4（http_hls · fmp4）',
      'AVC · 蓝光 · cn-d.bilivideo.com',
      'HLS fMP4（http_hls · fmp4）',
      'HEVC · 原画 · cn-e.bilivideo.com',
      'HEVC · 原画 · cn-f.bilivideo.com',
    ]);
    expect(find.textContaining('cn-c'), findsNothing);
    // The host that plays is the one marked.
    expect(hudFocusOn(TvPlayerHud.optionItemKey(7)), isTrue);
    await hudPress(tester, dpadUp);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(6)), isTrue);
    await hudPress(tester, dpadSelect);
    expect(live.initLiveUrlCalls, [(2, 0, 0, 0)]);
    await exo.dispose();
  });

  testWidgets('发弹幕 hides the HUD and opens upstream\'s send sheet', (
    tester,
  ) async {
    int sent = 0;
    final ActionScene scene = hudLiveScene()..onSendDanmaku = () => sent++;
    final TvHudActionSource source = await scene.pump(tester);
    await hudPress(tester, dpadUp);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
    hudOne(source, TvHudActionId.sendDanmaku).onPressed();
    await tester.pumpAndSettle();
    expect(sent, 1);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    scene.pl.isPipMode = true;
    expect(hudIds(source, TvHudActionId.sendDanmaku), isEmpty);
  });

  testWidgets('屏蔽词 opens upstream\'s block page when signed in, and only '
      'says so when signed out', (tester) async {
    final ActionScene scene = hudLiveScene();
    final TvHudActionSource source = await scene.pump(tester);
    hudOne(source, TvHudActionId.liveDmBlock).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.liveDmBlockCount, 1);

    hudLiveOf(scene).isMainLogin = false;
    hudOne(source, TvHudActionId.liveDmBlock).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.liveDmBlockCount, 1);
    expect(find.text('账号未登录'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('醒目留言 switches the split view\'s chat area to the SuperChat '
      'list and back; hidden in fullscreen and with SuperChat off', (
    tester,
  ) async {
    final ActionScene scene = hudLiveScene(fullScreen: false);
    final FakeLiveRoomController live = hudLiveOf(scene);
    live.superChatMsg.addAll([SuperChatItem.random, SuperChatItem.random]);
    scene.child = PageView(
      controller: live.pageController,
      children: const [Text('聊天页'), Text('醒目留言页')],
    );
    final TvHudActionSource source = await scene.pump(tester);

    TvHudAction sc = hudOne(source, TvHudActionId.superChat);
    expect((sc.label, sc.active), ('醒目留言 (2)', false));
    sc.onPressed();
    await tester.pumpAndSettle();
    expect(live.pageIndex.value, 1);
    expect(live.pageController!.page, 1.0);

    sc = hudOne(source, TvHudActionId.superChat);
    expect((sc.label, sc.active), ('返回聊天', true));
    sc.onPressed();
    await tester.pumpAndSettle();
    expect(live.pageIndex.value, 0);
    expect(live.pageController!.page, 0.0);

    scene.pl.isFullScreen.value = true;
    expect(hudIds(source, TvHudActionId.superChat), isEmpty);
    scene.pl.isFullScreen.value = false;
    live.showSuperChat = false;
    expect(hudIds(source, TvHudActionId.superChat), isEmpty);
  });

  testWidgets('the title line shows the streamer, the viewers and the '
      '高能观众 count once they load', (tester) async {
    final ActionScene scene = hudLiveScene();
    final FakeLiveRoomController live = hudLiveOf(scene);
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    expect(tester.widget<Text>(find.byKey(TvPlayerHud.titleKey)).data, '直播间标题');
    expect(find.byKey(TvPlayerHud.viewersKey), findsNothing);

    live.roomInfoH5.value = RoomInfoH5Data(
      anchorInfo: AnchorInfo(baseInfo: BaseInfo(uname: '主播')),
    );
    live.watchedShow.value = '1.2万人看过';
    live.onlineCount.value = '345';
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(TvPlayerHud.viewersKey)).data,
      '主播 · 1.2万人看过 · 高能观众(345)',
    );
    await tester.pump(const Duration(seconds: 6));
  });

  test('a live room\'s saved lists are its own: other kinds\' ids are '
      'skipped, and saving leaves the video lists and 按钮在进度条上方 alone', () {
    expect(TvHudGroups.liveDefaults.topRight, [
      TvHudActionId.danmakuToggle,
      TvHudActionId.danmakuSettings,
    ]);
    expect(TvHudGroups.liveDefaults.bottom, [
      TvHudActionId.reload,
      TvHudActionId.quality,
      TvHudActionId.liveRoute,
      TvHudActionId.videoFit,
    ]);
    expect(TvHudGroups.fromSaved(live: true), TvHudGroups.liveDefaults);

    final TvHudGroups live = TvHudGroups.fromSaved(
      topRight: const ['speed', 'sendDanmaku'],
      bottom: const ['episodes', 'liveRoute', 'superChat'],
      buttonsAboveBar: true,
      live: true,
    );
    expect(live.topRight, [TvHudActionId.sendDanmaku]);
    expect(live.bottom, [TvHudActionId.liveRoute, TvHudActionId.superChat]);
    expect(live.buttonsAboveBar, isFalse);
    expect(live.unpinned, isNot(contains(TvHudActionId.speed)));
    expect(live.unpinned, contains(TvHudActionId.liveDmBlock));

    final TvHudGroups video = TvHudGroups.fromSaved(
      topRight: const ['sendDanmaku', 'speed'],
      bottom: const ['liveRoute'],
    );
    expect(video.topRight, [TvHudActionId.speed]);
    expect(video.bottom, isEmpty);
    expect(video.unpinned, isNot(contains(TvHudActionId.liveRoute)));
  });

  testWidgets('the live HUD draws the live defaults and starts on 刷新; '
      'the video groups stay as saved', (tester) async {
    hudSaveGroups(
      TvHudGroups.defaults.copyWith(
        topRight: const [TvHudActionId.speed],
        buttonsAboveBar: true,
      ),
    );
    final ActionScene scene = hudLiveScene()..onRefresh = () {};
    await scene.pump(tester);
    await hudPress(tester, dpadUp);

    List<String> idsIn(Key group) => [
      for (final TvHudActionId id in TvHudActionId.values)
        if (find
            .descendant(
              of: find.byKey(group),
              matching: find.byKey(TvHudAction.keyOf(id.name)),
            )
            .evaluate()
            .isNotEmpty)
          id.name,
    ];
    expect(idsIn(TvPlayerHud.topRightGroupKey), [
      'danmakuToggle',
      'danmakuSettings',
    ]);
    // Left to right, in the saved order.
    final List<String> bottom = idsIn(TvPlayerHud.bottomGroupKey)
      ..sort(
        (a, b) => tester
            .getRect(find.byKey(TvHudAction.keyOf(a)))
            .left
            .compareTo(tester.getRect(find.byKey(TvHudAction.keyOf(b))).left),
      );
    expect(bottom, ['reload', 'quality', 'liveRoute', 'videoFit']);
    expect(hudFocusOn(TvHudAction.keyOf('reload')), isTrue);
    expect(hudTextIn(TvHudAction.keyOf('reload'), '刷新'), findsOneWidget);
    expect(hudSavedIds(TvHudGroups.topRightKey), ['speed']);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('the editor in a live room edits the live lists: no '
      '按钮在进度条上方, only live entries in 未固定, 刷新 by name, and '
      '恢复默认 resets the live lists', (tester) async {
    final ActionScene scene = hudLiveScene()..onRefresh = () {};
    final TvHudActionSource source = await scene.pump(tester);
    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();

    expect(find.byKey(TvPlayerHud.editorButtonsAboveBarKey), findsNothing);
    expect(
      hudTextIn(TvPlayerHud.editorItemKey(TvHudActionId.reload), '刷新'),
      findsOneWidget,
    );
    expect(
      find.byKey(TvPlayerHud.editorItemKey(TvHudActionId.sendDanmaku)),
      findsOneWidget,
    );
    expect(
      find.byKey(TvPlayerHud.editorItemKey(TvHudActionId.speed)),
      findsNothing,
    );

    // Carry 发弹幕 from 未固定 up into 底部.
    await hudFocusKey(
      tester,
      TvPlayerHud.editorItemKey(TvHudActionId.sendDanmaku),
    );
    await hudPress(tester, dpadSelect);
    await hudPress(tester, dpadUp);
    await hudPress(tester, dpadSelect);
    expect(hudSavedIds(TvHudGroups.liveBottomKey), [
      'reload',
      'quality',
      'liveRoute',
      'videoFit',
      'sendDanmaku',
    ]);
    expect(hudSavedIds(TvHudGroups.bottomKey), ['(nothing)']);
    expect(GStorage.setting.get(TvHudGroups.buttonsAboveBarKey), isNull);

    await hudFocusKey(tester, TvPlayerHud.editorResetKey);
    await hudPress(tester, dpadSelect);
    expect(find.text('直播间的右上角、底部和显示按钮文字都会恢复默认。'), findsOneWidget);
    await hudFocusKey(tester, TvPlayerHud.editorResetConfirmKey);
    await hudPress(tester, dpadSelect);
    expect(
      TvHudGroups.read(GStorage.setting, live: true),
      TvHudGroups.liveDefaults,
    );
    await hudFocusKey(tester, TvPlayerHud.editorDoneKey);
    await hudPress(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.editorKey), findsNothing);
    await tester.pump(const Duration(seconds: 6));
  });
}

void _superChatTests() {
  testWidgets('Back with the HUD hidden in fullscreen closes a SuperChat '
      'card and stays in fullscreen; with no card it is left alone', (
    tester,
  ) async {
    final ActionScene scene = hudLiveScene();
    final FakeLiveRoomController live = hudLiveOf(scene);
    await scene.pump(tester);
    live.fsSC.value = SuperChatItem.random;

    expect(
      await tester.sendKeyEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(live.fsSC.value, isNull);
    expect(scene.pl.isFullScreen.value, isTrue);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);

    // No card: Back goes on to upstream as before (it leaves fullscreen).
    expect(
      await tester.sendKeyEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isFalse,
    );

    // Escape, as on a keyboard, does the same; without a card it leaves
    // fullscreen, as before.
    live.fsSC.value = SuperChatItem.random;
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.escape), isTrue);
    expect(live.fsSC.value, isNull);
    expect(scene.pl.isFullScreen.value, isTrue);
  });

  testWidgets('a held Back that closed a card swallows its repeats and its '
      'release', (tester) async {
    final ActionScene scene = hudLiveScene();
    final FakeLiveRoomController live = hudLiveOf(scene);
    await scene.pump(tester);
    live.fsSC.value = SuperChatItem.random;

    expect(
      await tester.sendKeyDownEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isTrue,
    );
    expect(
      await tester.sendKeyRepeatEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isTrue,
    );
    expect(
      await tester.sendKeyUpEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isTrue,
    );
    expect(live.fsSC.value, isNull);
    // The next press is a plain Back again.
    expect(
      await tester.sendKeyDownEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isFalse,
    );
    expect(
      await tester.sendKeyUpEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isFalse,
    );
  });

  testWidgets('Back leaves a card alone with the HUD shown, in split view and '
      'in videos', (tester) async {
    final ActionScene scene = hudLiveScene();
    final FakeLiveRoomController live = hudLiveOf(scene);
    await scene.pump(tester);
    live.fsSC.value = SuperChatItem.random;

    // The HUD shown: Back hides the HUD first, and the card stays.
    await hudPress(tester, dpadUp);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
    expect(
      await tester.sendKeyEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    expect(live.fsSC.value, isNotNull);

    // Split view (upstream clears the card there anyway).
    scene.pl.isFullScreen.value = false;
    await tester.pumpAndSettle();
    expect(
      await tester.sendKeyEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isFalse,
    );
    expect(live.fsSC.value, isNotNull);

    // A video has no SuperChat.
    scene.pl
      ..isFullScreen.value = true
      ..isLive = false;
    await tester.pumpAndSettle();
    expect(
      await tester.sendKeyEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isFalse,
    );
    expect(live.fsSC.value, isNotNull);
  });

  testWidgets('the split view\'s Quick Strip gets a 醒目留言 button that '
      'switches the chat area to the SuperChat list and back', (tester) async {
    final ActionScene scene = hudLiveScene(fullScreen: false);
    final FakeLiveRoomController live = hudLiveOf(scene);
    live.superChatMsg.add(SuperChatItem.random);
    scene.child = PageView(
      controller: live.pageController,
      children: const [Text('聊天页'), Text('醒目留言页')],
    );
    await scene.pump(tester);

    final Finder button = find.byKey(TvPlayerHud.quickSuperChatKey);
    expect(button, findsOneWidget);
    expect(hudFocusOn(TvPlayerHud.quickFullscreenKey), isTrue);
    await hudPress(tester, dpadRight);
    await hudPress(tester, dpadRight);
    expect(hudFocusOn(TvPlayerHud.quickSuperChatKey), isTrue);
    expect(hudTextIn(TvPlayerHud.quickSuperChatKey, '醒目留言 (1)'), findsOneWidget);

    await hudPress(tester, dpadSelect);
    expect(live.pageIndex.value, 1);
    expect(live.pageController!.page, 1.0);
    expect(hudFocusOn(TvPlayerHud.quickSuperChatKey), isTrue);
    expect(hudTextIn(TvPlayerHud.quickSuperChatKey, '返回聊天'), findsOneWidget);

    await hudPress(tester, dpadSelect);
    expect(live.pageIndex.value, 0);
    expect(live.pageController!.page, 0.0);
  });

  testWidgets('no 醒目留言 button with SuperChat off or in a video', (
    tester,
  ) async {
    final ActionScene scene = hudLiveScene(fullScreen: false);
    final FakeLiveRoomController live = hudLiveOf(scene)..showSuperChat = false;
    scene.child = PageView(
      controller: live.pageController,
      children: const [Text('聊天页'), Text('醒目留言页')],
    );
    await scene.pump(tester);
    expect(find.byKey(TvPlayerHud.quickFullscreenKey), findsOneWidget);
    expect(find.byKey(TvPlayerHud.quickSuperChatKey), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    final ActionScene video = ActionScene();
    video.pl.isFullScreen.value = false;
    await video.pump(tester);
    expect(find.byKey(TvPlayerHud.quickFullscreenKey), findsOneWidget);
    expect(find.byKey(TvPlayerHud.quickSuperChatKey), findsNothing);
  });
}

