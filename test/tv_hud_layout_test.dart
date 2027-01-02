// TV player HUD action table (`M14.2`), recorded D-pad paths (`M13.3`),
// layout/groups/editor (`M14.3`), and player HUD fixes (`M19.11`)
// (docs/tv/PLAN.md, M27.15).
import 'dart:async';

import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart'
    show
        Segment,
        SegmentProgressBar,
        ViewPointSegment,
        ViewPointSegmentProgressBar;
import 'package:PiliPlus/common/widgets/scaffold/mini_scaffold.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/super_resolution_type.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models_new/live/live_superchat/item.dart';
import 'package:PiliPlus/models_new/media_list/media_list.dart';
import 'package:PiliPlus/models_new/video/video_detail/data.dart';
import 'package:PiliPlus/models_new/video/video_detail/page.dart';
import 'package:PiliPlus/models/video/play/url.dart' as play_url;
import 'package:PiliPlus/models_new/video/video_play_info/subtitle.dart';
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/choice.dart';
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/data.dart';
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/edges.dart';
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/question.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_repeat.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_view.dart';
import 'package:PiliPlus/tv/tv_navigation.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:fl_chart/fl_chart.dart' show LineChart;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'tv_path_harness.dart';

import 'tv_hud_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpHudTestEnvironment();

  group('action table (M14.2)', _actionTableTests);

  group('recorded D-pad paths (M13.3)', _recordedPaths);

  group('layout, groups and editor (M14.3)', _layoutTests);

  group('player HUD fixes (M19.11)', _m1911Tests);
}

// ---------------------------------------------------------------------------
// Recorded D-pad paths (M13.3) for the video page in split view, its
// comments in three layers, and the player HUD. The harness and what a known
// failure is are in `tv_path_harness.dart`; the other screens' paths are in
// `tv_paths_test.dart`.
//
// The scene copies `VideoDetailPage`'s landscape layout at the TV's logical
// size: the real `TvPlayerHud` over the player, the introduction under it,
// and a `MiniScaffold` on the right with the tab bar over the related list
// and the comments. Related cards are `VideoCardH`, with the `⋮` laid beside
// the card's `InkWell` in a `Stack`. Comments are `ReplyItemGrpc`, with their
// actions inside the card's `InkWell`, under a floating reply button. The
// second layer (`评论详情`) and the third (`对话列表`) open as inline sheets.

class _VideoPageScene {
  _VideoPageScene()
    : outer = GlobalKey<MiniScaffoldState>(),
      inner = GlobalKey<MiniScaffoldState>(),
      title = pathNode('title'),
      actions = [
        for (final String a in ['点赞', '投币', '收藏', '稍后', '分享']) pathNode(a),
      ],
      related = List<FocusNode>.generate(8, (i) => pathNode('related $i')),
      relatedMenus = List<FocusNode>.generate(8, (i) => pathNode('⋮ $i')),
      sort = pathNode('sort'),
      comments = List<FocusNode>.generate(8, (i) => pathNode('comment $i')),
      commentReplies = List<FocusNode>.generate(
        8,
        (i) => pathNode('回复 $i'),
      ),
      commentLikes = List<FocusNode>.generate(8, (i) => pathNode('点赞 $i')),
      replyFab = pathNode('发表评论'),
      secondClose = pathNode('close 评论详情'),
      replies = List<FocusNode>.generate(6, (i) => pathNode('reply $i')),
      dialogue = pathNode('查看对话'),
      thirdClose = pathNode('close 对话列表'),
      thirdItems = List<FocusNode>.generate(4, (i) => pathNode('dialogue $i'));

  final GlobalKey<MiniScaffoldState> outer;
  final GlobalKey<MiniScaffoldState> inner;
  final FocusNode title;
  final List<FocusNode> actions;
  final List<FocusNode> related;
  final List<FocusNode> relatedMenus;
  final FocusNode sort;
  final List<FocusNode> comments;
  final List<FocusNode> commentReplies;
  final List<FocusNode> commentLikes;
  final FocusNode replyFab;
  final FocusNode secondClose;
  final List<FocusNode> replies;
  final FocusNode dialogue;
  final FocusNode thirdClose;
  final List<FocusNode> thirdItems;

  Widget _sheetHeader(String text, FocusNode close) => SizedBox(
    height: 45,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(text),
        IconButton(
          focusNode: close,
          tooltip: '关闭',
          icon: const Icon(Icons.close, size: 20),
          onPressed: Get.back,
        ),
      ],
    ),
  );

  void _openThird() {
    inner.currentState!.showBottomSheet(
      constraints: const BoxConstraints(),
      (context) => ColoredBox(
        color: Colors.black,
        child: Column(
          children: [
            _sheetHeader('对话列表', thirdClose),
            Expanded(
              child: ListView(
                children: [
                  for (final FocusNode n in thirdItems)
                    SizedBox(
                      height: 90,
                      child: InkWell(
                        focusNode: n,
                        onTap: () {},
                        child: Text(n.debugLabel!),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSecond() {
    outer.currentState!.showBottomSheet(
      constraints: const BoxConstraints(),
      (context) => ColoredBox(
        color: Colors.black,
        child: MiniScaffold(
          key: inner,
          body: Column(
            children: [
              _sheetHeader('评论详情', secondClose),
              Expanded(
                child: ListView(
                  children: [
                    for (int i = 0; i < replies.length; i++)
                      InkWell(
                        focusNode: replies[i],
                        onTap: () {},
                        child: SizedBox(
                          height: 110,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('reply $i'),
                              const Spacer(),
                              if (i == 1)
                                SizedBox(
                                  height: 32,
                                  child: TextButton(
                                    focusNode: dialogue,
                                    onPressed: _openThird,
                                    child: const Text('查看对话'),
                                  ),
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
        ),
      ),
    );
  }

  Widget _related() => CustomScrollView(
    slivers: [
      SliverList.builder(
        itemCount: related.length,
        itemBuilder: (context, i) => SizedBox(
          height: 100,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              InkWell(
                focusNode: related[i],
                onTap: () {},
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AspectRatio(
                        aspectRatio: 16 / 10,
                        child: Placeholder(),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text('related $i')),
                    ],
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 12,
                width: 29,
                height: 29,
                child: IconButton(
                  focusNode: relatedMenus[i],
                  padding: EdgeInsets.zero,
                  iconSize: 17,
                  onPressed: () {},
                  icon: const Icon(Icons.more_vert_outlined),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _comments() => SimpleScaffold(
    fab: Padding(
      padding: const EdgeInsets.only(
        right: kFloatingActionButtonMargin,
        bottom: kFloatingActionButtonMargin,
      ),
      child: FloatingActionButton(
        focusNode: replyFab,
        heroTag: null,
        onPressed: () {},
        tooltip: '发表评论',
        child: const Icon(Icons.reply),
      ),
    ),
    body: CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              focusNode: sort,
              onPressed: () {},
              child: const Text('按热度'),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.only(bottom: 100),
          sliver: SliverList.builder(
            itemCount: comments.length,
            itemBuilder: (context, i) => InkWell(
              focusNode: comments[i],
              onTap: _openSecond,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 34, child: Text('user  10-09')),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('comment $i'),
                    ),
                    Row(
                      children: [
                        const SizedBox(width: 36),
                        SizedBox(
                          height: 32,
                          child: TextButton(
                            focusNode: commentReplies[i],
                            onPressed: _openSecond,
                            child: const Text('回复'),
                          ),
                        ),
                        const Spacer(),
                        SizedBox(
                          height: 32,
                          child: TextButton(
                            focusNode: commentLikes[i],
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
          ),
        ),
      ],
    ),
  );

  Widget build(
    FakePlPlayerController pl, {
    int tab = 0,
    FakeUgcIntroController? intro,
    TvHudUpstream? upstream,
  }) => GetMaterialApp(
    navigatorObservers: [FlutterSmartDialog.observer],
    builder: FlutterSmartDialog.init(
      builder: (context, child) => TvNavigation(child: child!),
    ),
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
    ),
    home: Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 560,
            child: Column(
              children: [
                SizedBox(
                  width: 560,
                  height: 315,
                  child: TvPlayerHud(
                    plPlayerController: pl,
                    introController: intro,
                    debugUpstream: upstream,
                    debugStyle: TvHudStyle.classic,
                    onSendDanmaku: () {},
                    child: Container(color: Colors.black),
                  ),
                ),
                SizedBox(
                  width: 560,
                  height: 225,
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: InkWell(
                          focusNode: title,
                          onTap: () {},
                          child: const SizedBox(
                            height: 60,
                            child: Text('title'),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            for (final FocusNode a in actions)
                              InkWell(
                                focusNode: a,
                                onTap: () {},
                                child: SizedBox(
                                  width: 80,
                                  height: 60,
                                  child: Text(a.debugLabel!),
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
          SizedBox(
            width: 400,
            height: 540,
            child: DefaultTabController(
              length: 2,
              initialIndex: tab,
              child: MiniScaffold(
                key: outer,
                body: Column(
                  children: [
                    const SizedBox(
                      height: 46,
                      child: TabBar(
                        tabs: [
                          Tab(text: '相关视频'),
                          Tab(text: '评论'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(children: [_related(), _comments()]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<_VideoPageScene> _pumpVideoPage(
  WidgetTester tester, {
  bool fullScreen = false,
  int tab = 0,
  FakePlPlayerController? player,
  FakeUgcIntroController? intro,
  TvHudUpstream? upstream,
}) async {
  useTvScreen(tester);
  final _VideoPageScene scene = _VideoPageScene();
  final FakePlPlayerController pl = (player ?? FakePlPlayerController())
    ..isFullScreen.value = fullScreen;
  await tester.pumpWidget(
    scene.build(pl, tab: tab, intro: intro, upstream: upstream),
  );
  await tester.pumpAndSettle();
  return scene;
}

void _recordedPaths() {
  testWidgets('split view: the quick strip, the introduction and the related '
      'list beside them', (tester) async {
    await _pumpVideoPage(tester);
    await walkPath(tester, '全屏', [
      (dpadRight, '暂停'),
      (dpadLeft, '全屏'),
      (dpadDown, 'title'),
      (dpadDown, '点赞'),
      (dpadRight, '投币'),
      (dpadRight, '收藏'),
      (dpadRight, '稍后'),
      (dpadRight, '分享'),
      (dpadRight, 'related 3'),
      (dpadUp, 'related 2'),
      (dpadUp, 'related 1'),
      (dpadUp, 'related 0'),
      (dpadUp, '相关视频'),
      (dpadRight, '评论'),
    ]);
  });

  testWidgets(
    '[bug 3] Right from a related card reaches its ⋮',
    (tester) async {
      final _VideoPageScene s = await _pumpVideoPage(tester);
      await focusForPath(tester, s.related[1]);
      await walkPath(tester, 'related 1', [
        (dpadRight, '⋮ 1'),
        (dpadLeft, 'related 1'),
      ]);
    },
  );

  testWidgets('comments: the first layer, its actions, the second layer '
      '(评论详情) and the third (对话列表), and Back to each trigger', (
    tester,
  ) async {
    final _VideoPageScene s = await _pumpVideoPage(tester, tab: 1);
    await focusForPath(tester, s.comments[0]);
    await walkPath(tester, 'comment 0', [
      (dpadDown, 'comment 1'),
      (dpadUp, 'comment 0'),
      (dpadUp, 'sort'),
      (dpadDown, 'comment 0'),
      (dpadRight, '回复 0'),
      (dpadRight, '点赞 0'),
      (dpadRight, '发表评论'),
      (dpadLeft, '点赞 0'),
      (dpadLeft, '回复 0'),
      (dpadLeft, 'comment 0'),
      (dpadDown, 'comment 1'),
      (dpadSelect, 'close 评论详情'),
      (dpadDown, 'reply 0'),
      (dpadDown, 'reply 1'),
      (dpadRight, '查看对话'),
      (dpadSelect, 'close 对话列表'),
      (dpadDown, 'dialogue 0'),
      (dpadDown, 'dialogue 1'),
      (dpadBack, '查看对话'),
      (dpadUp, 'reply 0'),
      (dpadBack, 'comment 1'),
      (dpadDown, 'comment 2'),
    ]);
  });

  testWidgets('[bug 2] Down from the last comment reaches the '
      'reply button', (tester) async {
    final _VideoPageScene s = await _pumpVideoPage(tester, tab: 1);
    await focusForPath(tester, s.comments[5]);
    await walkPath(tester, 'comment 5', [
      (dpadDown, 'comment 6'),
      (dpadDown, 'comment 7'),
      (dpadDown, '发表评论'),
    ]);
  });

  testWidgets('player HUD: the menu key opens it on the time bar, the D-pad '
      'moves through the default layout and the ⋮ menu, and Back closes it', (
    tester,
  ) async {
    await _pumpVideoPage(tester);
    await walkPath(tester, '全屏', [
      (menuKey, '00:30'),
      (dpadDown, '倍速: 1.0x'),
      (dpadRight, '画面: 自动'),
      (dpadLeft, '倍速: 1.0x'),
      (dpadUp, '00:30'),
      (dpadUp, '弹幕: 开'),
      (dpadRight, '弹幕设置'),
      (dpadRight, '更多'),
      (dpadSelect, '倍速: 1.0x'),
      (dpadDown, '画面: 自动'),
      (dpadBack, '更多'),
      (dpadDown, '00:30'),
      (dpadBack, '全屏'),
    ]);
  });

  testWidgets('live room HUD (M15.4): the Quick Strip with 醒目留言, then the '
      'menu key opens the live defaults on 刷新, the D-pad walks both '
      'groups and the ⋮ menu, and Back closes it', (tester) async {
    final ActionScene scene = hudLiveScene(fullScreen: false)..onRefresh = () {};
    final FakeLiveRoomController live = hudLiveOf(scene);
    live.superChatMsg.add(SuperChatItem.random);
    scene.child = PageView(
      controller: live.pageController,
      children: const [Text('聊天页'), Text('醒目留言页')],
    );
    await scene.pump(tester);
    // The TV's logical screen, as the other recorded paths.
    useTvScreen(tester);
    await tester.pumpAndSettle();
    await walkPath(tester, '全屏', [
      (dpadRight, '暂停'),
      (dpadRight, '醒目留言 (1)'),
      (dpadLeft, '暂停'),
      (dpadLeft, '全屏'),
      (menuKey, '刷新'),
      (dpadRight, '画质: 原画'),
      (dpadRight, '切换路线'),
      (dpadRight, '画面: 自动'),
      (dpadUp, '弹幕: 开'),
      (dpadRight, '弹幕设置'),
      (dpadRight, '更多'),
      (dpadSelect, '画质: 原画'),
      (dpadDown, '切换路线'),
      (dpadBack, '更多'),
      (dpadDown, '刷新|画质: 原画|切换路线|画面: 自动'),
      (dpadBack, '全屏'),
    ]);
  });

  testWidgets('player HUD on ExoPlayer (M17.11): the bottom row\'s 画质 '
      'opens its list on the playing quality, below 4K (AVC only) and 8K '
      '(greyed, with why), '
      'and the ⋮ menu has 音质, 解码格式 and 音量均衡 but not 播放器音量', (
    tester,
  ) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    scene.pl.isFullScreen.value = false;
    final play_url.PlayUrlModel data = hudExoData();
    scene.vdc
      ..data = data
      ..currentVideoQa.value = VideoQuality.high108060
      ..firstVideo = data.dash!.video!.firstWhere((v) => v.id == 116)
      ..currentAudioQa = AudioQuality.k192;
    scene.pl.cacheVideoQa = VideoQuality.high108060.code;
    final TvExoPlayer exo = await hudExoOn(scene);
    await scene.pump(tester);
    useTvScreen(tester);
    await tester.pumpAndSettle();
    await walkPath(tester, '全屏', [
      (menuKey, '00:30'),
      (dpadDown, '上集'),
      (dpadRight, '下集'),
      (dpadRight, '选集 (3)'),
      (dpadRight, '画质: 1080P60'),
      (dpadSelect, '1080P 60帧'),
      (dpadUp, '4K 超高清（仅 AVC）'),
      (dpadUp, '8K 超高清（解码器最高 4096×2304）'),
      (dpadDown, '4K 超高清（仅 AVC）'),
      (dpadDown, '1080P 60帧'),
      (dpadDown, '1080P 高清'),
      (dpadDown, '返回'),
      (dpadBack, '全屏'),
      (menuKey, '00:30'),
      (dpadUp, '弹幕: 开'),
      (dpadRight, '弹幕设置'),
      (dpadRight, '更多'),
      (dpadSelect, '画质: 1080P60'),
      (dpadDown, '倍速: 1.0x'),
      (dpadDown, '画面: 自动'),
      (dpadDown, '上集'),
      (dpadDown, '下集'),
      (dpadDown, '选集 (3)'),
      (dpadDown, '播放顺序: 播完暂停'),
      (dpadDown, '弹幕: 开'),
      (dpadDown, '弹幕设置'),
      (dpadDown, '点赞 (长按三连)'),
      (dpadDown, '投币'),
      (dpadDown, '收藏'),
      (dpadDown, '稍后再看'),
      (dpadDown, '音质: 192K'),
      (dpadDown, '解码格式: AVC'),
      (dpadDown, '音量均衡: 关闭'),
      (dpadDown, '定时关闭'),
      (dpadDown, '重新加载'),
      (dpadDown, '播放信息'),
      (dpadDown, '更多选项'),
      (dpadDown, '播控样式: 经典'),
      (dpadDown, '缩略图预览: 开'),
      (dpadDown, '编辑按钮'),
      (dpadUp, '缩略图预览: 开'),
      (dpadUp, '播控样式: 经典'),
      (dpadUp, '更多选项'),
      (dpadBack, '更多'),
      (dpadDown, '00:30'),
      (dpadBack, '全屏'),
    ]);
    await exo.dispose();
  });

  testWidgets('live room HUD on ExoPlayer (M17.11): the same live entries, '
      '切换路线 opens on the playing route under its heading, and the ⋮ menu '
      'has no 播放器音量 or 音量均衡', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = hudLiveScene(fullScreen: false)..onRefresh = () {};
    await scene.pump(tester);
    useTvScreen(tester);
    final TvExoPlayer exo = await TvExoPlayer.create(isLive: () => true);
    scene.pl.exoPlayer = exo;
    // The live `画质` button shows only the selected quality name, with no
    // decoded `· <res/fps>` suffix even once a frame is out (2026-12-27).
    exo.facts
      ..setVideo({'width': 1920, 'height': 1080, 'frameRate': 60})
      ..setFirstFrame(420)
      ..setMeasuredFps(59.6);
    await tester.pumpAndSettle();
    await walkPath(tester, '全屏', [
      (dpadRight, '暂停'),
      (dpadLeft, '全屏'),
      (menuKey, '刷新'),
      (dpadRight, '画质: 原画'),
      (dpadRight, '切换路线'),
      (dpadSelect, 'AVC · 原画 · cn-a.bilivideo.com'),
      (dpadDown, 'AVC · 原画 · cn-b.bilivideo.com'),
      // No FLV HEVC row on ExoPlayer (N2, M19.13).
      (dpadDown, 'AVC · 蓝光 · cn-d.bilivideo.com'),
      (dpadBack, '全屏'),
      (menuKey, '刷新'),
      (dpadRight, '画质: 原画'),
      (dpadRight, '切换路线'),
      (dpadRight, '画面: 自动'),
      (dpadUp, '弹幕: 开'),
      (dpadRight, '弹幕设置'),
      (dpadRight, '更多'),
      (dpadSelect, '画质: 原画'),
      (dpadDown, '切换路线'),
      (dpadDown, '画面: 自动'),
      (dpadDown, '弹幕: 开'),
      (dpadDown, '弹幕设置'),
      (dpadDown, '发弹幕'),
      (dpadDown, '屏蔽词'),
      (dpadDown, '定时关闭'),
      (dpadDown, '刷新'),
      (dpadDown, '播放信息'),
      (dpadDown, '播控样式: 经典'),
      (dpadDown, '编辑按钮'),
      (dpadBack, '更多'),
      (dpadDown, '刷新|画质: 原画|切换路线|画面: 自动'),
      (dpadBack, '全屏'),
    ]);
    await exo.dispose();
  });

  testWidgets('player HUD: a custom layout, with labels off and 点赞 and '
      '收藏 pinned top right', (tester) async {
    hudSaveGroups(
      const TvHudGroups(
        topRight: [TvHudActionId.like, TvHudActionId.favorite],
        bottom: [TvHudActionId.speed, TvHudActionId.danmakuToggle],
        showLabels: false,
      ),
    );
    final FakePlPlayerController pl = FakePlPlayerController();
    final FakeVideoDetailController vdc = FakeVideoDetailController(
      plPlayerController: pl,
    );
    await _pumpVideoPage(
      tester,
      player: pl,
      intro: FakeUgcIntroController(videoDetailCtr: vdc),
    );
    await walkPath(tester, '全屏', [
      (menuKey, '00:30'),
      // Icon-only: the name is the focus label drawn under the button.
      (dpadDown, '倍速: 1.0x'),
      (dpadRight, '弹幕: 开'),
      (dpadUp, '00:30'),
      (dpadUp, '点赞 (长按三连)'),
      (dpadRight, '收藏'),
      (dpadRight, '更多'),
      (dpadLeft, '收藏'),
      (dpadDown, '00:30'),
      (dpadBack, '全屏'),
    ]);
  });
}

// ---------------------------------------------------------------------------
// The action table (M14.2): one test per entry, for when it's available and
// what it does, plus upstream's own panels opened with the D-pad.


void _actionTableTests() {
  test('every entry has a menu group, in menu order; 编辑按钮 and mpv\'s '
      'two are not pinnable', () {
    final List<int> groups = [
      for (final TvHudActionId id in TvHudActionId.values) id.group.index,
    ];
    expect(groups, orderedEquals([...groups]..sort()));
    expect(TvHudMenuGroup.values.map((g) => g.label), [
      '播放',
      '弹幕',
      '互动',
      '画面与声音',
      '其他',
    ]);
    // 超分辨率 and 播放器音量 never show on ExoPlayer, which plays
    // everything on TV, so the editor doesn't offer them (M19.5, N15).
    expect(TvHudActionId.values.where((id) => !id.pinnable), [
      TvHudActionId.superResolution,
      TvHudActionId.playerVolume,
      TvHudActionId.editButtons,
    ]);
    expect(
      TvHudGroups.defaults.unpinned,
      isNot(
        anyOf(
          contains(TvHudActionId.superResolution),
          contains(TvHudActionId.playerVolume),
        ),
      ),
    );
    expect(
      TvHudGroups.fromSaved(
        topRight: const ['superResolution', 'playerVolume', 'speed'],
      ).topRight,
      [TvHudActionId.speed],
    );
  });

  test('TV defaults turn on the danmaku trend that 高能进度条 needs', () {
    expect(TvPlatform.defaultTvSettings[SettingBoxKey.showDmChart], isTrue);
  });

  testWidgets('画质 opens upstream\'s quality panel; hidden without the '
      'header, for offline files and in picture-in-picture', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);

    final TvHudAction quality = hudOne(source, TvHudActionId.quality);
    expect(quality.label, '画质: 1080P');
    quality.onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showSetVideoQa']);
    expect(find.text('showSetVideoQa 0'), findsOneWidget);

    Navigator.of(tester.element(find.text('showSetVideoQa 0'))).pop();
    await tester.pumpAndSettle();

    scene.pl.isPipMode = true;
    expect(hudIds(source, TvHudActionId.quality), isEmpty);
    scene.pl.isPipMode = false;
    scene.vdc.isFileSource = true;
    expect(hudIds(source, TvHudActionId.quality), isEmpty);
    scene.vdc.isFileSource = false;
    scene.upstream.header = null;
    expect(hudIds(source, TvHudActionId.quality), isEmpty);
  });

  testWidgets('the HUD drops its 画质 button while upstream\'s header '
      'isn\'t mounted', (tester) async {
    final ActionScene scene = ActionScene(header: false);
    await scene.pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(find.byKey(TvHudAction.keyOf('quality')), findsNothing);
    expect(find.byKey(TvHudAction.keyOf('speed')), findsOneWidget);
  });

  testWidgets('倍速 shows the speed and opens the speed list; not in live '
      'rooms', (tester) async {
    final ActionScene scene = ActionScene();
    scene.pl.playbackSpeed = 1.25;
    final TvHudActionSource source = await scene.pump(tester);
    final TvHudAction speed = hudOne(source, TvHudActionId.speed);
    expect(speed.label, '倍速: 1.25x');
    speed.onPressed();
    await tester.pumpAndSettle();
    hudExpectOption(4, '1.5x');
    await tester.tap(hudOptionRow(4));
    await tester.pumpAndSettle();
    expect(scene.pl.playbackSpeed, 1.5);

    scene.pl.isLive = true;
    expect(hudIds(source, TvHudActionId.speed), isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('画面比例 is always there and sets the fit', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvHudAction fit = hudOne(source, TvHudActionId.videoFit);
    expect(fit.label, '画面: ${VideoFitType.contain.desc}');
    fit.onPressed();
    await tester.pumpAndSettle();
    final int fillRow = VideoFitType.values.indexOf(VideoFitType.fill);
    hudExpectOption(fillRow, VideoFitType.fill.desc);
    await tester.tap(hudOptionRow(fillRow));
    await tester.pumpAndSettle();
    expect(scene.pl.videoFit.value, VideoFitType.fill);
    scene.pl.isLive = true;
    expect(hudIds(source, TvHudActionId.videoFit), ['videoFit']);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('字幕 lists the tracks with upstream\'s 字幕设置 at the end; '
      'hidden without tracks', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.subtitle), isEmpty);

    scene.vdc.subtitles.addAll([
      Subtitle(id: 1, lan: 'zh', lanDoc: '中文'),
      Subtitle(id: 2, lan: 'en', lanDoc: 'English'),
    ]);
    TvHudAction subtitle = hudOne(source, TvHudActionId.subtitle);
    expect(subtitle.label, '字幕: 关闭');
    expect(subtitle.active, isFalse);

    subtitle.onPressed();
    await tester.pumpAndSettle();
    hudExpectOption(0, '关闭字幕');
    hudExpectOption(1, '中文');
    hudExpectOption(2, 'English');
    hudExpectOption(3, '字幕设置');
    await tester.tap(hudOptionRow(2));
    await tester.pumpAndSettle();
    expect(scene.vdc.vttSubtitlesIndex.value, 2);

    subtitle = hudOne(source, TvHudActionId.subtitle);
    expect(subtitle.label, '字幕: English');
    expect(subtitle.active, isTrue);
    subtitle.onPressed();
    await tester.pumpAndSettle();
    hudExpectOption(3, '字幕设置');
    await tester.tap(hudOptionRow(3));
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showSetSubtitle']);
    Navigator.of(tester.element(find.text('showSetSubtitle 0'))).pop();
    await tester.pumpAndSettle();

    // Without upstream's header the list has no 字幕设置 row.
    scene.upstream.header = null;
    hudOne(source, TvHudActionId.subtitle).onPressed();
    await tester.pumpAndSettle();
    hudExpectOption(0, '关闭字幕');
    hudExpectOption(2, 'English');
    expect(hudOptionRow(3), findsNothing);
    expect(hudTextIn(TvPlayerHud.optionListKey, '字幕设置'), findsNothing);
  });

  testWidgets('翻译 lists the video\'s languages and switches them; hidden '
      'without languages and for offline files', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.aiTranslate), isEmpty);

    scene.vdc.languages.value = [
      play_url.LanguageItem(lang: 'en', title: '英语'),
      play_url.LanguageItem(lang: 'ja', title: '日语'),
    ];
    TvHudAction translate = hudOne(source, TvHudActionId.aiTranslate);
    expect((translate.label, translate.active), ('翻译: 关闭', false));
    translate.onPressed();
    await tester.pumpAndSettle();
    hudExpectOption(0, '关闭翻译');
    hudExpectOption(1, '英语');
    hudExpectOption(2, '日语');
    await tester.tap(hudOptionRow(2));
    await tester.pumpAndSettle();
    expect(scene.vdc.currLang.value, 'ja');

    translate = hudOne(source, TvHudActionId.aiTranslate);
    expect((translate.label, translate.active), ('翻译: 日语', true));
    translate.onPressed();
    await tester.pumpAndSettle();
    hudExpectOption(0, '关闭翻译');
    await tester.tap(hudOptionRow(0));
    await tester.pumpAndSettle();
    expect(scene.vdc.currLang.value, '');

    scene.vdc.isFileSource = true;
    expect(hudIds(source, TvHudActionId.aiTranslate), isEmpty);
  });

  testWidgets('章节 opens upstream\'s chapter panel; hidden without '
      'chapters, with the setting off, offline and in picture-in-picture', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.viewPoints), isEmpty);

    scene.vdc.viewPointList.addAll(const [
      ViewPointSegment(end: 0.4, title: '开场', from: 0, to: 120),
      ViewPointSegment(end: 1.0, title: '正片', from: 120, to: 300),
    ]);
    final TvHudAction chapters = hudOne(source, TvHudActionId.viewPoints);
    expect((chapters.label, chapters.active), ('章节', true));
    chapters.onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.viewPointsCount, 1);
    expect(find.text('正片'), findsOneWidget);
    Navigator.of(tester.element(find.text('正片'))).pop();
    await tester.pumpAndSettle();

    scene.vdc.showVP.value = false;
    expect(hudOne(source, TvHudActionId.viewPoints).active, isFalse);
    scene.pl.showViewPoints = false;
    expect(hudIds(source, TvHudActionId.viewPoints), isEmpty);
    scene.pl.showViewPoints = true;
    scene.vdc.isFileSource = true;
    expect(hudIds(source, TvHudActionId.viewPoints), isEmpty);
    scene.vdc.isFileSource = false;
    scene.pl.isPipMode = true;
    expect(hudIds(source, TvHudActionId.viewPoints), isEmpty);
  });

  testWidgets('空降助手 opens upstream\'s segment list; hidden with blocking '
      'off, without segments, offline and in picture-in-picture', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.segments), isEmpty);
    scene.vdc.segmentProgressList.add(
      const Segment(start: 0.1, end: 0.2, color: Colors.green),
    );
    expect(hudIds(source, TvHudActionId.segments), isEmpty);

    scene.pl.enableBlock = true;
    final TvHudAction segments = hudOne(source, TvHudActionId.segments);
    expect(segments.label, '空降助手');
    await hudPress(tester, dpadUp);
    segments.onPressed();
    await tester.pumpAndSettle();
    expect(scene.vdc.showSBDetailCount, 1);
    expect(find.text('showSBDetail'), findsOneWidget);
    expect(hudTimeBar, findsNothing);
    Navigator.of(tester.element(find.text('showSBDetail'))).pop();
    await tester.pumpAndSettle();

    scene.vdc.isFileSource = true;
    expect(hudIds(source, TvHudActionId.segments), isEmpty);
    scene.vdc.isFileSource = false;
    scene.pl.isPipMode = true;
    expect(hudIds(source, TvHudActionId.segments), isEmpty);
    scene.pl.isPipMode = false;
    scene.vdc.segmentProgressList.clear();
    expect(hudIds(source, TvHudActionId.segments), isEmpty);
  });

  testWidgets('空降助手 sits in the ⋮ menu under 播放, after 章节', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    scene.pl.enableBlock = true;
    scene.vdc.segmentProgressList.add(
      const Segment(start: 0.1, end: 0.2, color: Colors.green),
    );
    scene.vdc.viewPointList.add(
      const ViewPointSegment(end: 1.0, title: '正片', from: 0, to: 300),
    );
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    await hudPress(tester, dpadUp);
    await hudFocusKey(tester, TvPlayerHud.menuButtonKey);
    await hudPress(tester, dpadSelect);
    final Finder entry = find.byKey(TvPlayerHud.menuEntryKey('segments'));
    expect(entry, findsOneWidget);
    expect(
      tester.getRect(entry).top,
      greaterThan(
        tester.getRect(find.byKey(TvPlayerHud.menuEntryKey('viewPoints'))).top,
      ),
    );
    await hudFocusKey(tester, TvPlayerHud.menuEntryKey('segments'));
    await hudPress(tester, dpadSelect);
    expect(scene.vdc.showSBDetailCount, 1);
    Navigator.of(tester.element(find.text('showSBDetail'))).pop();
    await tester.pumpAndSettle();
  });

  testWidgets('Select with the HUD hidden answers a 手动跳过 prompt first', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    int skips = 0;
    scene.onSkipSegment = () {
      skips++;
      return true;
    };
    await scene.pump(tester);
    await hudPress(tester, dpadSelect);
    expect(skips, 1);
    expect(scene.pl.doubleTapCenterCount, 0);
    expect(hudTimeBar, findsNothing);
  });

  testWidgets('Select with the HUD hidden opens 上次看到第XP, which upstream '
      'only opens by touch; with no prompt it plays and pauses', (
    tester,
  ) async {
    // Upstream's onSkipSegment finds no segment prompt.
    final ActionScene scene = ActionScene()..onSkipSegment = () => false;
    scene.vdc.listData.add(2); // 上次看到第3P
    await scene.pump(tester);
    await hudPress(tester, dpadSelect);
    expect((scene.intro.changedEpisode as Part?)?.cid, 1003);
    expect(scene.vdc.listData, isEmpty);
    expect(scene.pl.doubleTapCenterCount, 0);

    await hudPress(tester, dpadSelect);
    expect(scene.pl.doubleTapCenterCount, 1);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('the time bar shows the segments under it and the chapters '
      'over it, under upstream\'s conditions', (tester) async {
    final ActionScene scene = ActionScene();
    scene.vdc.segmentProgressList.add(
      const Segment(start: 0.1, end: 0.2, color: Colors.green),
    );
    scene.vdc.viewPointList.addAll(const [
      ViewPointSegment(end: 0.4, title: '开场', from: 0, to: 120),
      ViewPointSegment(end: 1.0, title: '正片', from: 120, to: 300),
    ]);
    await scene.pump(tester);
    await hudPress(tester, dpadUp);

    Finder inKey(Key key, Type type) =>
        find.descendant(of: find.byKey(key), matching: find.byType(type));
    // Blocking off: no segments, even with data.
    expect(
      inKey(TvPlayerHud.segmentMarksKey, SegmentProgressBar),
      findsNothing,
    );
    final Finder chapters = inKey(
      TvPlayerHud.chapterMarksKey,
      ViewPointSegmentProgressBar,
    );
    expect(chapters, findsOneWidget);

    // The chapter switch hides them.
    scene.vdc.showVP.value = false;
    await tester.pump();
    expect(chapters, findsNothing);
    scene.vdc.showVP.value = true;
    await tester.pump();

    // Blocking on (read when the HUD opens).
    await hudPress(tester, dpadBack);
    scene.pl.enableBlock = true;
    await hudPress(tester, dpadUp);
    final Finder segments = inKey(
      TvPlayerHud.segmentMarksKey,
      SegmentProgressBar,
    );
    expect(segments, findsOneWidget);

    final Rect bar = tester.getRect(hudTimeBar);
    final Rect segRect = tester.getRect(segments);
    final Rect chapterRect = tester.getRect(chapters);
    expect(segRect.top, greaterThan(chapterRect.bottom));
    // Both inside the time bar's box.
    expect(bar.contains(segRect.center), isTrue);
    expect(bar.contains(chapterRect.center), isTrue);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('选集: 上集 / 下集 / 选集 in a list, 下个视频 outside one, '
      'nothing for offline files or live rooms', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);

    final List<TvHudAction> inList = source.resolveAction(
      TvHudActionId.episodes,
    );
    expect(inList.map((a) => a.buttonId), [
      'episodes.prev',
      'episodes.next',
      'episodes.list',
    ]);
    expect(inList.map((a) => a.label), ['上集', '下集', '选集 (3)']);
    inList[0].onPressed();
    inList[1].onPressed();
    expect(scene.intro.prevPlayCount, 1);
    expect(scene.intro.nextPlayCount, 1);

    scene.intro.videoDetail.value = VideoDetailData(
      title: '单个视频',
      pages: [Part(cid: 1001, page: 1, part: '单P')],
    );
    final TvHudAction next = hudOne(source, TvHudActionId.episodes);
    expect(next.buttonId, 'episodes.nextVideo');
    expect(next.label, '下个视频');
    next.onPressed();
    expect(scene.intro.playRelatedCount, 1);

    scene.vdc.isFileSource = true;
    expect(hudIds(source, TvHudActionId.episodes), isEmpty);
    scene.vdc.isFileSource = false;
    scene.pl.isLive = true;
    expect(hudIds(source, TvHudActionId.episodes), isEmpty);
  });

  testWidgets('选集 is hidden without an introduction', (tester) async {
    final ActionScene scene = ActionScene()..withIntro = false;
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.episodes), isEmpty);
  });

  testWidgets('播放顺序 shows the order and sets it; not in live rooms', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvHudAction order = hudOne(source, TvHudActionId.playOrder);
    expect(order.label, '播放顺序: ${PlayRepeat.pause.label}');
    order.onPressed();
    await tester.pumpAndSettle();
    final int cycleRow = PlayRepeat.values.indexOf(PlayRepeat.listCycle);
    hudExpectOption(cycleRow, PlayRepeat.listCycle.label);
    await tester.tap(hudOptionRow(cycleRow));
    await tester.pumpAndSettle();
    expect(scene.pl.playRepeat, PlayRepeat.listCycle);
    scene.pl.isLive = true;
    expect(hudIds(source, TvHudActionId.playOrder), isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('弹幕开关 switches danmaku and shows its state', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    TvHudAction toggle = hudOne(source, TvHudActionId.danmakuToggle);
    expect((toggle.label, toggle.active), ('弹幕: 开', true));
    toggle.onPressed();
    expect(scene.pl.enableShowDanmakuAdaptive.value, isFalse);
    toggle = hudOne(source, TvHudActionId.danmakuToggle);
    expect((toggle.label, toggle.active), ('弹幕: 关', false));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('弹幕设置 opens upstream\'s danmaku panel, not the old TV '
      'dialog; hidden in picture-in-picture', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    hudOne(source, TvHudActionId.danmakuSettings).onPressed();
    await tester.pumpAndSettle();
    // Upstream's panel: smart blocking, its block types and sliders.
    expect(find.textContaining('智能云屏蔽'), findsOneWidget);
    expect(find.text('高级'), findsOneWidget);
    expect(find.textContaining('遥控器方向键选择'), findsNothing);
    Navigator.of(tester.element(find.textContaining('智能云屏蔽'))).pop();
    await tester.pumpAndSettle();

    scene.pl.isPipMode = true;
    expect(hudIds(source, TvHudActionId.danmakuSettings), isEmpty);
  });

  testWidgets('高能进度条 shows once the trend has loaded and switches the '
      'chart; hidden with the setting off and for offline files', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.dmChart), isEmpty);

    scene.vdc.dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3]);
    final TvHudAction chart = hudOne(source, TvHudActionId.dmChart);
    expect((chart.label, chart.active), ('高能进度条', true));
    chart.onPressed();
    expect(scene.vdc.showDmTrendChart.value, isFalse);
    expect(hudOne(source, TvHudActionId.dmChart).active, isFalse);

    scene.pl.showDmChart = false;
    expect(hudIds(source, TvHudActionId.dmChart), isEmpty);
    scene.pl.showDmChart = true;
    scene.vdc.isFileSource = true;
    expect(hudIds(source, TvHudActionId.dmChart), isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('弹幕列表 opens upstream\'s danmaku pool; hidden without '
      'danmaku or the header', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.danmakuPool), isEmpty);
    scene.pl.danmakuController = FakeDanmakuController();
    hudOne(source, TvHudActionId.danmakuPool).onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showDanmakuPool']);
    Navigator.of(tester.element(find.text('showDanmakuPool 0'))).pop();
    await tester.pumpAndSettle();
    scene.upstream.header = null;
    expect(hudIds(source, TvHudActionId.danmakuPool), isEmpty);
  });

  testWidgets('点赞 likes on a press and starts 三连 on a hold; hidden for '
      'offline files and live rooms', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvHudAction like = hudOne(source, TvHudActionId.like);
    expect(like.label, '点赞 (长按三连)');
    like.onPressed();
    expect(scene.intro.likeCount, 1);
    like.onHoldStart!();
    expect(scene.pl.tripling, isTrue);
    like.onHoldEnd!(true);
    expect(scene.pl.tripling, isFalse);

    scene.intro.hasLike.value = true;
    expect(hudOne(source, TvHudActionId.like).label, '已赞 (长按三连)');
    scene.vdc.isFileSource = true;
    expect(hudIds(source, TvHudActionId.like), isEmpty);
    scene.vdc.isFileSource = false;
    scene.pl.isLive = true;
    expect(hudIds(source, TvHudActionId.like), isEmpty);
  });

  testWidgets('投币 closes the HUD and opens upstream\'s coin flow', (
    tester,
  ) async {
    hudSaveGroups(
      TvHudGroups.defaults.copyWith(bottom: const [TvHudActionId.coin]),
    );
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(find.byKey(TvHudAction.keyOf('coin')), findsOneWidget);
    hudOne(source, TvHudActionId.coin).onPressed();
    await tester.pumpAndSettle();
    expect(scene.intro.coinCount, 1);
    expect(find.byKey(TvHudAction.keyOf('coin')), findsNothing);
    scene.intro.coinNum.value = 1;
    expect(hudOne(source, TvHudActionId.coin).label, '已投币');
  });

  testWidgets('收藏 closes the HUD and opens upstream\'s favourites sheet', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    hudOne(source, TvHudActionId.favorite).onPressed();
    await tester.pumpAndSettle();
    expect(scene.intro.favSheetCount, 1);
    scene.intro.hasFav.value = true;
    final TvHudAction fav = hudOne(source, TvHudActionId.favorite);
    expect((fav.label, fav.active), ('已收藏', true));
  });

  testWidgets('稍后再看 adds to and removes from the watch-later list', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudOne(source, TvHudActionId.watchLater).label, '稍后再看');
    hudOne(source, TvHudActionId.watchLater).onPressed();
    await tester.pump();
    final TvHudAction later = hudOne(source, TvHudActionId.watchLater);
    expect((later.label, later.active), ('已在稍后再看', true));
    scene.withIntro = false;
    scene.pl.isLive = true;
    expect(hudIds(source, TvHudActionId.watchLater), isEmpty);
  });

  testWidgets('音质 opens upstream\'s audio panel once the video has audio '
      'streams', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.audioQuality), isEmpty);

    scene.vdc
      ..currentAudioQa = AudioQuality.k192
      ..data = play_url.PlayUrlModel.fromJson({
        'dash': {
          'duration': 300,
          'video': [
            {'id': VideoQuality.high1080.code},
          ],
          'audio': [
            {'id': AudioQuality.k192.code},
          ],
        },
        'support_formats': [
          {'quality': VideoQuality.high1080.code, 'new_description': '1080P'},
        ],
      });
    final TvHudAction audio = hudOne(source, TvHudActionId.audioQuality);
    expect(audio.label, '音质: ${AudioQuality.k192.desc}');
    audio.onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showSetAudioQa']);
    Navigator.of(tester.element(find.text('showSetAudioQa 0'))).pop();
    await tester.pumpAndSettle();
    scene.vdc.isFileSource = true;
    expect(hudIds(source, TvHudActionId.audioQuality), isEmpty);
  });

  testWidgets('解码格式 opens upstream\'s codec panel; hidden without the '
      'header', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    hudOne(source, TvHudActionId.decodeFormat).onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showSetDecodeFormats']);
    Navigator.of(tester.element(find.text('showSetDecodeFormats 0'))).pop();
    await tester.pumpAndSettle();
    scene.upstream.header = null;
    expect(hudIds(source, TvHudActionId.decodeFormat), isEmpty);
  });

  testWidgets('超分辨率 is for animation only and sets the shader', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.superResolution), isEmpty);
    scene.pl.isAnim = true;
    final TvHudAction sr = hudOne(source, TvHudActionId.superResolution);
    expect(sr.label, '超分辨率: ${SuperResolutionType.disable.label}');
    sr.onPressed();
    await tester.pumpAndSettle();
    final int qualityRow = SuperResolutionType.values.indexOf(
      SuperResolutionType.quality,
    );
    hudExpectOption(qualityRow, SuperResolutionType.quality.label);
    await tester.tap(hudOptionRow(qualityRow));
    await tester.pumpAndSettle();
    expect(scene.pl.superResolutionType.value, SuperResolutionType.quality);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('播放器音量 opens upstream\'s volume dialog; hidden without a '
      'player', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    expect(
      hudOne(source, TvHudActionId.playerVolume).label,
      startsWith('播放器音量: '),
    );
    hudOne(source, TvHudActionId.playerVolume).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.volumeCount, 1);
    scene.pl.noPlayer = true;
    expect(hudIds(source, TvHudActionId.playerVolume), isEmpty);
  });

  testWidgets('定时关闭 opens upstream\'s timer panel, for live rooms too', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    hudOne(source, TvHudActionId.shutdownTimer).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.shutdownCount, 1);
    expect(scene.upstream.shutdownIsLive, isFalse);
    scene.pl.isLive = true;
    hudOne(source, TvHudActionId.shutdownTimer).onPressed();
    expect(scene.upstream.shutdownIsLive, isTrue);
    scene.pl.isPipMode = true;
    expect(hudIds(source, TvHudActionId.shutdownTimer), isEmpty);
  });

  testWidgets('重新加载 reloads the video, or refreshes a live room as 刷新', (
    tester,
  ) async {
    int refreshed = 0;
    final ActionScene scene = ActionScene()..onRefresh = () => refreshed++;
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudOne(source, TvHudActionId.reload).label, '重新加载');
    hudOne(source, TvHudActionId.reload).onPressed();
    expect(scene.vdc.reloadCount, 1);

    scene.vdc.isFileSource = true;
    expect(hudIds(source, TvHudActionId.reload), isEmpty);
    scene.pl.isLive = true;
    expect(hudOne(source, TvHudActionId.reload).label, '刷新');
    hudOne(source, TvHudActionId.reload).onPressed();
    expect(refreshed, 1);
  });

  testWidgets('重新加载 is hidden in a live room with nothing to refresh', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    scene.pl.isLive = true;
    final TvHudActionSource source = await scene.pump(tester);
    expect(hudIds(source, TvHudActionId.reload), isEmpty);
  });

  testWidgets('播放信息 opens upstream\'s player info; hidden without a '
      'player', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    hudOne(source, TvHudActionId.playerInfo).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.playerInfoCount, 1);
    scene.pl.noPlayer = true;
    expect(hudIds(source, TvHudActionId.playerInfo), isEmpty);
  });

  testWidgets('更多选项 opens upstream\'s whole settings sheet; hidden '
      'without the header', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    hudOne(source, TvHudActionId.fullSettings).onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, ['showSettingSheet']);
    Navigator.of(tester.element(find.text('showSettingSheet 0'))).pop();
    await tester.pumpAndSettle();
    scene.upstream.header = null;
    expect(hudIds(source, TvHudActionId.fullSettings), isEmpty);
  });

  testWidgets('编辑按钮 is always there and opens the editor', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    hudOne(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();
    expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
  });

  testWidgets('D-pad: 弹幕设置 opens upstream\'s danmaku panel with focus '
      'inside it, and Back returns to the player', (tester) async {
    await _pumpVideoPage(tester);
    await walkPath(tester, '全屏', [
      (menuKey, '00:30'),
      (dpadUp, '弹幕: 开'),
      (dpadRight, '弹幕设置'),
    ]);
    await tester.sendKeyEvent(dpadSelect);
    await tester.pumpAndSettle();
    expect(find.textContaining('智能云屏蔽'), findsOneWidget);
    expect(hudFocusInsideRouteOf('弹幕设置'), isTrue);
    for (int i = 0; i < 3; i++) {
      await tester.sendKeyEvent(dpadDown);
      await tester.pumpAndSettle();
      expect(hudFocusInsideRouteOf('弹幕设置'), isTrue);
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('智能云屏蔽'), findsNothing);
    expect(focusedLabel(), '全屏');
  });

  testWidgets('D-pad: 画质 opens upstream\'s quality panel with focus inside '
      'it, and Back returns to the player', (tester) async {
    final FakePlPlayerController pl = FakePlPlayerController();
    final FakeVideoDetailController vdc = FakeVideoDetailController(
      plPlayerController: pl,
    );
    final FakeUpstream upstream = FakeUpstream(header: FakeHeaderPanels());
    await _pumpVideoPage(
      tester,
      player: pl,
      intro: FakeUgcIntroController(videoDetailCtr: vdc),
      upstream: upstream,
    );
    await walkPath(tester, '全屏', [
      (menuKey, '00:30'),
      (dpadDown, '上集'),
    ]);
    // Right along the row until 画质.
    for (int i = 0; i < 12 && focusedLabel() != '画质: 1080P'; i++) {
      await tester.sendKeyEvent(dpadRight);
      await tester.pumpAndSettle();
    }
    expect(focusedLabel(), '画质: 1080P');
    await tester.sendKeyEvent(dpadSelect);
    await tester.pumpAndSettle();
    expect(upstream.header!.calls, ['showSetVideoQa']);
    expect(hudFocusInsideRouteOf('showSetVideoQa 0'), isTrue);
    await tester.sendKeyEvent(dpadDown);
    await tester.pumpAndSettle();
    expect(hudFocusInsideRouteOf('showSetVideoQa 0'), isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('showSetVideoQa 0'), findsNothing);
    expect(focusedLabel(), '全屏');
  });
}

// ---------------------------------------------------------------------------
// M14.3: the layout, the editable groups, the ⋮ menu and the editor.


List<String> _drawn(WidgetTester tester, Key group) {
  final List<(Offset, String)> found = [];
  for (final Element e
      in find
          .descendant(
            of: find.byKey(group),
            matching: find.byWidgetPredicate(
              (Widget w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith('tvHudAction:'),
            ),
          )
          .evaluate()) {
    final String id = (e.widget.key! as ValueKey<String>).value.substring(
      'tvHudAction:'.length,
    );
    found.add((tester.getRect(find.byKey(e.widget.key!)).topLeft, id));
  }
  // Reading order: by row, then left to right.
  found.sort(
    (a, b) => a.$1.dy != b.$1.dy
        ? a.$1.dy.compareTo(b.$1.dy)
        : a.$1.dx.compareTo(b.$1.dx),
  );
  return [for (final (_, String id) in found) id];
}

void _layoutTests() {
  test('saved lists: unknown, unpinnable and repeated ids are skipped, the '
      'top right keeps its first 17, and an empty list stays empty', () {
    // The 26 pinnable entries of a video, in menu order, with noise mixed in.
    final List<String> all = [
      for (final TvHudActionId id in TvHudActionId.values)
        if (id.pinnable && id.scope.allows(live: false)) id.name,
    ];
    expect(all, hasLength(26));
    final TvHudGroups groups = TvHudGroups.fromSaved(
      topRight: ['gone', 'editButtons', all[0], all[0], ...all.skip(1)],
      bottom: [all[0], all[17], 42, all[24]],
      showLabels: false,
      buttonsAboveBar: true,
    );
    // 3 rows of 6, less ⋮.
    expect(TvHudGroups.maxTopRight, 17);
    expect(groups.topRight.map((e) => e.name), all.take(17));
    // all[17] fell off the top right, so the bottom can have it; all[0] is
    // already pinned.
    expect(groups.bottom.map((e) => e.name), [all[17], all[24]]);
    expect(groups.showLabels, isFalse);
    expect(groups.buttonsAboveBar, isTrue);

    expect(TvHudGroups.fromSaved(), TvHudGroups.defaults);
    expect(TvHudGroups.defaults.buttonsAboveBar, isFalse);
    expect(
      TvHudGroups.fromSaved(buttonsAboveBar: 'yes').buttonsAboveBar,
      isFalse,
    );
    expect(
      TvHudGroups.fromSaved(topRight: const [], bottom: 'not a list'),
      TvHudGroups.defaults.copyWith(topRight: const []),
    );
    expect(TvHudGroups.defaults.topRight, [
      TvHudActionId.danmakuToggle,
      TvHudActionId.danmakuSettings,
      TvHudActionId.dmChart,
    ]);
    expect(TvHudGroups.defaults.bottom, [
      TvHudActionId.episodes,
      TvHudActionId.quality,
      TvHudActionId.subtitle,
      TvHudActionId.speed,
      TvHudActionId.videoFit,
    ]);
    expect(
      TvHudGroups.defaults.unpinned,
      isNot(contains(TvHudActionId.editButtons)),
    );
  });

  testWidgets('the HUD draws both groups from the saved lists and skips '
      'unknown ids; the top right is rows of 6, aligned right, with ⋮ last '
      'in the first row', (tester) async {
    unawaited(
      GStorage.setting.putAll(<String, Object>{
        TvHudGroups.topRightKey: [
          'speed',
          'noSuchButton',
          'videoFit',
          'danmakuToggle',
          'playOrder',
          'danmakuSettings',
          'like',
          'coin',
          'favorite',
        ],
        TvHudGroups.bottomKey: ['quality', 'removedLongAgo', 'watchLater'],
      }),
    );
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    await hudPress(tester, dpadUp);

    expect(_drawn(tester, TvPlayerHud.topRightGroupKey), [
      'speed',
      'videoFit',
      'danmakuToggle',
      'playOrder',
      'danmakuSettings',
      'like',
      'coin',
      'favorite',
    ]);
    expect(_drawn(tester, TvPlayerHud.bottomGroupKey), [
      'quality',
      'watchLater',
    ]);
    Rect rect(Key key) => tester.getRect(find.byKey(key));
    Rect button(String id) => rect(TvHudAction.keyOf(id));
    // First row: five buttons, then ⋮; the second row holds the rest.
    final Rect menu = rect(TvPlayerHud.menuButtonKey);
    for (final String id in [
      'speed',
      'videoFit',
      'danmakuToggle',
      'playOrder',
      'danmakuSettings',
    ]) {
      expect(button(id).center.dy, moreOrLessEquals(menu.center.dy));
      expect(button(id).right, lessThan(menu.left));
    }
    expect(button('like').top, greaterThan(menu.bottom));
    expect(button('favorite').center.dy, button('like').center.dy);
    // Aligned right: both rows end at the same edge.
    expect(button('favorite').right, moreOrLessEquals(menu.right));
    // Icon-only.
    expect(
      find.descendant(
        of: find.byKey(TvPlayerHud.topRightGroupKey),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
    // The bottom row shows its labels by default, under the time bar.
    expect(
      find.descendant(
        of: find.byKey(TvPlayerHud.bottomGroupKey),
        matching: find.text('画质: 1080P'),
      ),
      findsOneWidget,
    );
    expect(
      rect(TvPlayerHud.bottomGroupKey).top,
      greaterThan(rect(TvPlayerHud.timeBarKey).bottom),
    );
  });

  testWidgets('按钮在进度条上方: the bottom row moves above the time bar, '
      'and the D-pad follows', (tester) async {
    hudSaveGroups(TvHudGroups.defaults.copyWith(buttonsAboveBar: true));
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    Rect rect(Key key) => tester.getRect(find.byKey(key));
    expect(
      rect(TvPlayerHud.bottomGroupKey).bottom,
      lessThan(rect(TvPlayerHud.timeBarKey).top),
    );
    // Still the first focus, with the buttons above it.
    expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);
    await hudPress(tester, dpadUp);
    expect(hudFocusOn(TvHudAction.keyOf('episodes.prev')), isTrue);
    await hudPress(tester, dpadDown);
    expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);
  });

  testWidgets('按钮在进度条上方 with 显示按钮文字 off: the focus label is '
      'drawn above the button, clear of the time bar', (tester) async {
    hudSaveGroups(
      TvHudGroups.defaults.copyWith(buttonsAboveBar: true, showLabels: false),
    );
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    await hudPress(tester, dpadUp);
    final Key prev = TvHudAction.keyOf('episodes.prev');
    expect(hudFocusOn(prev), isTrue);
    final Rect label = tester.getRect(find.byKey(TvPlayerHud.focusLabelKey));
    expect(
      label.bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(prev)).top),
    );
    expect(
      label.overlaps(tester.getRect(find.byKey(TvPlayerHud.timeBarKey))),
      isFalse,
    );
  });

  testWidgets('a long title wraps to three lines and ends in … only past '
      'them', (tester) async {
    final ActionScene scene = ActionScene();
    scene.intro.videoDetail.value = VideoDetailData(
      title: List<String>.filled(40, '很长的视频标题').join(),
    );
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    final Text title = tester.widget<Text>(find.byKey(TvPlayerHud.titleKey));
    expect((title.maxLines, title.overflow), (3, TextOverflow.ellipsis));
    final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(TvPlayerHud.titleKey),
        matching: find.byType(RichText),
      ),
    );
    expect(paragraph.didExceedMaxLines, isTrue);
    final double line = paragraph.getFullHeightForCaret(
      const TextPosition(offset: 0),
    );
    expect(paragraph.size.height, moreOrLessEquals(3 * line, epsilon: 2));

    // A short one stays on one line.
    await tester.pumpWidget(const SizedBox.shrink());
    final ActionScene other = ActionScene();
    other.intro.videoDetail.value = VideoDetailData(title: '短标题');
    await other.pump(tester);
    await hudPress(tester, dpadUp);
    expect(tester.widget<Text>(find.byKey(TvPlayerHud.titleKey)).data, '短标题');
    final RenderParagraph short = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(TvPlayerHud.titleKey),
        matching: find.byType(RichText),
      ),
    );
    expect(short.didExceedMaxLines, isFalse);
    expect(short.size.height, moreOrLessEquals(line, epsilon: 2));
  });

  testWidgets('显示按钮文字 off: the bottom row is icon-only, and the focused '
      'button\'s name is drawn under it without moving the row', (
    tester,
  ) async {
    hudSaveGroups(TvHudGroups.defaults.copyWith(showLabels: false));
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    await hudPress(tester, dpadUp);

    expect(
      find.descendant(
        of: find.byKey(TvPlayerHud.bottomGroupKey),
        matching: find.text('画质: 1080P'),
      ),
      findsNothing,
    );
    expect(find.byKey(TvPlayerHud.focusLabelKey), findsNothing);

    final Key next = TvHudAction.keyOf('episodes.next');
    final Rect row = tester.getRect(find.byKey(TvPlayerHud.bottomGroupKey));
    final Rect nextBefore = tester.getRect(find.byKey(next));

    await hudPress(tester, dpadDown);
    expect(hudFocusOn(TvHudAction.keyOf('episodes.prev')), isTrue);
    expect(find.byKey(TvPlayerHud.focusLabelKey), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(TvPlayerHud.focusLabelKey),
        matching: find.text('上集'),
      ),
      findsOneWidget,
    );

    await hudPress(tester, dpadRight);
    expect(hudFocusOn(next), isTrue);
    final Rect label = tester.getRect(find.byKey(TvPlayerHud.focusLabelKey));
    expect(hudTextIn(TvPlayerHud.focusLabelKey, '下集'), findsOneWidget);
    expect(
      label.top,
      greaterThanOrEqualTo(tester.getRect(find.byKey(next)).bottom),
    );
    expect(label.center.dx, moreOrLessEquals(nextBefore.center.dx, epsilon: 1));
    // Neither the label nor the focused border moves anything.
    expect(tester.getRect(find.byKey(next)), nextBefore);
    expect(tester.getRect(find.byKey(TvPlayerHud.bottomGroupKey)), row);
  });

  testWidgets('the time bar with the HUD open: Left / Right seek, Select '
      'plays and pauses; the 高能进度条 chart is drawn over the bar', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    scene.vdc.dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3]);
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);

    await tester.sendKeyEvent(dpadRight);
    await tester.pump();
    expect(scene.pl.seekTargets.last, const Duration(seconds: 40));
    expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);
    await tester.pump(const Duration(seconds: 2));
    await tester.sendKeyEvent(dpadLeft);
    await tester.pump();
    expect(scene.pl.seekTargets.last, const Duration(seconds: 20));
    await tester.sendKeyEvent(dpadSelect);
    await tester.pump();
    expect(scene.pl.doubleTapCenterCount, 1);
    expect(hudTimeBar, findsOneWidget);

    final Finder chart = find.descendant(
      of: find.byKey(TvPlayerHud.dmChartKey),
      matching: find.byType(LineChart),
    );
    expect(chart, findsOneWidget);
    final Rect bar = tester.getRect(hudTimeBar);
    final Rect chartRect = tester.getRect(chart);
    expect(chartRect.bottom, lessThanOrEqualTo(bar.bottom));
    expect(chartRect.top, greaterThanOrEqualTo(bar.top - 4));
    expect(
      find.ancestor(of: chart, matching: find.byType(RepaintBoundary)),
      findsWidgets,
    );

    scene.vdc.showDmTrendChart.value = false;
    await tester.pumpAndSettle();
    expect(chart, findsNothing);
  });

  testWidgets('the ⋮ menu lists every available entry by group, with 翻译 and '
      '章节 in 播放; the HUD waits while it is open; a choice runs and '
      'focus returns to ⋮', (tester) async {
    final ActionScene scene = ActionScene();
    scene.vdc
      ..languages.value = [play_url.LanguageItem(lang: 'en', title: '英语')]
      ..viewPointList.addAll(const [
        ViewPointSegment(end: 0.4, title: '开场', from: 0, to: 120),
        ViewPointSegment(end: 1.0, title: '正片', from: 120, to: 300),
      ]);
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    await hudFocusKey(tester, TvPlayerHud.menuButtonKey);
    await hudPress(tester, dpadSelect);

    expect(find.byKey(TvPlayerHud.menuPanelKey), findsOneWidget);
    double top(String text) => tester
        .getRect(
          find.descendant(
            of: find.byKey(TvPlayerHud.menuPanelKey),
            matching: find.text(text),
          ),
        )
        .top;
    final List<double> headers = [
      for (final TvHudMenuGroup g in TvHudMenuGroup.values) top(g.label),
    ];
    expect(headers, orderedEquals([...headers]..sort()));
    double entry(String buttonId) =>
        tester.getRect(find.byKey(TvPlayerHud.menuEntryKey(buttonId))).top;
    expect(entry('aiTranslate'), greaterThan(top('播放')));
    expect(entry('viewPoints'), lessThan(top('弹幕')));
    expect(entry('coin'), greaterThan(top('互动')));
    expect(entry('editButtons'), greaterThan(top('其他')));
    // Focus starts on the first entry.
    expect(hudFocusOn(TvPlayerHud.menuEntryKey('quality')), isTrue);

    // The HUD stays while the menu is open.
    await tester.pump(const Duration(seconds: 6));
    expect(hudTimeBar, findsOneWidget);

    await hudFocusKey(tester, TvPlayerHud.menuEntryKey('danmakuToggle'));
    await hudPress(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.menuPanelKey), findsNothing);
    expect(scene.pl.enableShowDanmakuAdaptive.value, isFalse);
    expect(hudTimeBar, findsOneWidget);
    expect(hudFocusOn(TvPlayerHud.menuButtonKey), isTrue);

    // Auto-hide runs again once the menu is closed.
    await tester.pump(const Duration(seconds: 6));
    expect(hudTimeBar, findsNothing);
  });

  testWidgets('editor: Select picks a button up, Left / Right reorder, Up / '
      'Down move between the rows, Back puts it down, and the result '
      'survives a restart', (tester) async {
    final ActionScene scene = ActionScene();
    scene.vdc.dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3]);
    final TvHudActionSource source = await scene.pump(tester);
    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();
    expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
    // The first pinned button has focus.
    expect(
      hudFocusOn(TvPlayerHud.editorItemKey(TvHudActionId.danmakuToggle)),
      isTrue,
    );

    // Auto-hide is paused while the editor is open.
    await tester.pump(const Duration(seconds: 6));
    expect(hudTimeBar, findsOneWidget);

    String hint() =>
        tester.widget<Text>(find.byKey(TvPlayerHud.editorHintKey)).data!;

    await hudPress(tester, dpadSelect);
    expect(hint(), contains('正在移动「弹幕开关」'));
    expect(find.byIcon(Icons.arrow_left_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_right_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_drop_up_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_drop_down_rounded), findsOneWidget);
    expect(find.textContaining('◀'), findsNothing);
    expect(find.textContaining('▶'), findsNothing);
    expect(find.textContaining('▲'), findsNothing);
    expect(find.textContaining('▼'), findsNothing);
    await hudPress(tester, dpadRight);
    expect(hudSavedIds(TvHudGroups.topRightKey), [
      'danmakuSettings',
      'danmakuToggle',
      'dmChart',
    ]);
    expect(
      hudFocusOn(TvPlayerHud.editorItemKey(TvHudActionId.danmakuToggle)),
      isTrue,
    );
    await hudPress(tester, dpadDown);
    expect(hudSavedIds(TvHudGroups.topRightKey), ['danmakuSettings', 'dmChart']);
    expect(hudSavedIds(TvHudGroups.bottomKey), [
      'episodes',
      'quality',
      'subtitle',
      'speed',
      'videoFit',
      'danmakuToggle',
    ]);
    await hudPress(tester, dpadLeft);
    expect(hudSavedIds(TvHudGroups.bottomKey).last, 'videoFit');
    // Down from the bottom row unpins it.
    await hudPress(tester, dpadDown);
    expect(hudSavedIds(TvHudGroups.bottomKey), isNot(contains('danmakuToggle')));
    expect(
      hudFocusOn(TvPlayerHud.editorItemKey(TvHudActionId.danmakuToggle)),
      isTrue,
    );

    // Back puts it down; the editor stays.
    await hudPress(tester, dpadBack);
    expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
    expect(hint(), isNot(contains('正在移动')));
    // Now Left / Right move focus, not the button.
    await hudPress(tester, dpadRight);
    expect(
      hudFocusOn(TvPlayerHud.editorItemKey(TvHudActionId.danmakuToggle)),
      isFalse,
    );

    // Pin 弹幕列表 and 点赞 top right.
    for (final TvHudActionId id in [
      TvHudActionId.danmakuPool,
      TvHudActionId.like,
    ]) {
      await hudFocusKey(tester, TvPlayerHud.editorItemKey(id));
      await hudPress(tester, dpadSelect);
      await hudPress(tester, dpadUp);
      await hudPress(tester, dpadUp);
      await hudPress(tester, dpadSelect);
    }
    expect(hudSavedIds(TvHudGroups.topRightKey), [
      'danmakuSettings',
      'dmChart',
      'danmakuPool',
      'like',
    ]);

    // Back closes the editor; the HUD redraws its groups and focus returns
    // to ⋮.
    await hudPress(tester, dpadBack);
    expect(find.byKey(TvPlayerHud.editorKey), findsNothing);
    expect(hudTimeBar, findsOneWidget);
    expect(hudFocusOn(TvPlayerHud.menuButtonKey), isTrue);
    expect(_drawn(tester, TvPlayerHud.topRightGroupKey), [
      'danmakuSettings',
      'dmChart',
      'like',
    ]);
    expect(
      find.byKey(TvHudAction.keyOf('danmakuToggle')),
      findsNothing,
    );

    // A restart reads the same lists.
    await tester.pumpWidget(const SizedBox.shrink());
    final ActionScene again = ActionScene();
    again.vdc.dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3]);
    await again.pump(tester);
    await hudPress(tester, dpadUp);
    expect(_drawn(tester, TvPlayerHud.topRightGroupKey), [
      'danmakuSettings',
      'dmChart',
      'like',
    ]);
    expect(_drawn(tester, TvPlayerHud.bottomGroupKey), [
      'episodes.prev',
      'episodes.next',
      'episodes.list',
      'quality',
      'speed',
      'videoFit',
    ]);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('editor: 显示按钮文字 saves at once and survives a restart; '
      '恢复默认 asks first, and 取消 changes nothing', (tester) async {
    hudSaveGroups(
      const TvHudGroups(
        topRight: [TvHudActionId.coin],
        bottom: [TvHudActionId.speed],
        showLabels: true,
      ),
    );
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();

    await hudFocusKey(tester, TvPlayerHud.editorShowLabelsKey);
    await hudPress(tester, dpadSelect);
    expect(GStorage.setting.get(TvHudGroups.showLabelsKey), isFalse);
    expect(
      hudTextIn(TvPlayerHud.editorShowLabelsKey, '显示按钮文字: 关'),
      findsOneWidget,
    );

    await hudFocusKey(tester, TvPlayerHud.editorResetKey);
    await hudPress(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.editorResetConfirmKey), findsOneWidget);
    // Focus starts on 取消.
    expect(focusedLabel(), '取消');
    await hudPress(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.editorResetConfirmKey), findsNothing);
    expect(hudSavedIds(TvHudGroups.topRightKey), ['coin']);
    expect(GStorage.setting.get(TvHudGroups.showLabelsKey), isFalse);

    // Back closes the editor; the bottom row is icon-only now.
    await hudPress(tester, dpadBack);
    expect(
      find.descendant(
        of: find.byKey(TvPlayerHud.bottomGroupKey),
        matching: find.text('倍速: 1.0x'),
      ),
      findsNothing,
    );

    // After a restart, the option still holds; 恢复默认 then resets it all.
    await tester.pumpWidget(const SizedBox.shrink());
    final ActionScene again = ActionScene();
    final TvHudActionSource source2 = await again.pump(tester);
    await hudPress(tester, dpadUp);
    expect(find.byKey(TvHudAction.keyOf('speed')), findsOneWidget);
    expect(hudTextIn(TvHudAction.keyOf('speed'), '倍速: 1.0x'), findsNothing);
    hudOne(source2, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();
    expect(
      hudTextIn(TvPlayerHud.editorShowLabelsKey, '显示按钮文字: 关'),
      findsOneWidget,
    );
    await hudFocusKey(tester, TvPlayerHud.editorResetKey);
    await hudPress(tester, dpadSelect);
    await hudFocusKey(tester, TvPlayerHud.editorResetConfirmKey);
    await hudPress(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.editorResetConfirmKey), findsNothing);
    expect(TvHudGroups.read(GStorage.setting), TvHudGroups.defaults);
    expect(
      hudTextIn(TvPlayerHud.editorShowLabelsKey, '显示按钮文字: 开'),
      findsOneWidget,
    );
    await hudFocusKey(tester, TvPlayerHud.editorDoneKey);
    await hudPress(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.editorKey), findsNothing);
    expect(hudTextIn(TvHudAction.keyOf('speed'), '倍速: 1.0x'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('editor: a top right of 17 refuses an 18th; 按钮在进度条上方 '
      'saves at once and flips the HUD when the editor closes', (
    tester,
  ) async {
    const List<TvHudActionId> bottom = [
      TvHudActionId.quality,
      TvHudActionId.speed,
      TvHudActionId.videoFit,
      TvHudActionId.subtitle,
      TvHudActionId.episodes,
      TvHudActionId.playOrder,
      TvHudActionId.fullSettings,
    ];
    // A full top right: the first 17 pinnable video entries not in the
    // bottom row.
    final List<TvHudActionId> top = [
      for (final TvHudActionId id in TvHudActionId.values)
        if (id.pinnable && id.scope.allows(live: false) && !bottom.contains(id))
          id,
    ].take(TvHudGroups.maxTopRight).toList();
    expect(top, hasLength(TvHudGroups.maxTopRight));
    hudSaveGroups(TvHudGroups(topRight: top, bottom: bottom, showLabels: true));
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();
    expect(hudTextIn(TvPlayerHud.editorKey, '右上角 17/17'), findsOneWidget);

    await hudFocusKey(tester, TvPlayerHud.editorItemKey(TvHudActionId.speed));
    await hudPress(tester, dpadSelect);
    await hudPress(tester, dpadUp);
    expect(hudSavedIds(TvHudGroups.topRightKey), hasLength(17));
    expect(hudSavedIds(TvHudGroups.bottomKey), contains('speed'));
    expect(find.textContaining('右上角最多 17 个'), findsOneWidget);
    await hudPress(tester, dpadSelect);

    await hudFocusKey(tester, TvPlayerHud.editorButtonsAboveBarKey);
    await hudPress(tester, dpadSelect);
    expect(GStorage.setting.get(TvHudGroups.buttonsAboveBarKey), isTrue);
    expect(
      hudTextIn(TvPlayerHud.editorButtonsAboveBarKey, '按钮在进度条上方: 开'),
      findsOneWidget,
    );

    await hudPress(tester, dpadBack);
    expect(find.byKey(TvPlayerHud.editorKey), findsNothing);
    expect(
      tester.getRect(find.byKey(TvPlayerHud.bottomGroupKey)).bottom,
      lessThan(tester.getRect(hudTimeBar).top),
    );
    await tester.pump(const Duration(seconds: 6));
  });
}


// ---------------------------------------------------------------------------
// M19.11: the review's player HUD items. Escape is Back (`N1`); an
// interrupted 点赞 hold spends nothing (`F5`); a seek while a video opens
// keeps its place (`F7`); 互动视频 choices in fullscreen (`F11`); the HUD
// before the play URL (`F13`, `V32`); 播放全部 follows its list (`F14`);
// and the smaller ones (`N5`, `N7`, `N13`, `N14`, `N17`, `N28`).

/// Upstream's early key handler in `lib/main.dart` (`_onKeyEvent`) with its
/// TV hook (checked in tv_navigation_test.dart): off TV it takes every
/// Escape before any `Focus` sees it.
KeyEventResult _upstreamEarlyEscape(KeyEvent event) {
  if (TvNavigation.escapeAsBack) return KeyEventResult.ignored;
  if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
    hudUpstreamEscapes++;
    return KeyEventResult.handled;
  }
  return KeyEventResult.ignored;
}

void _withUpstreamEscape() {
  hudUpstreamEscapes = 0;
  FocusManager.instance.addEarlyKeyEventHandler(_upstreamEarlyEscape);
  addTearDown(
    () => FocusManager.instance.removeEarlyKeyEventHandler(
      _upstreamEarlyEscape,
    ),
  );
}

/// Counts the platform's `popRoute` messages, which Android's Back sends,
/// and lets them go on.
class _PopRouteCounter with WidgetsBindingObserver {
  int count = 0;

  @override
  Future<bool> didPopRoute() async {
    count++;
    return false;
  }
}

Future<bool> _sendEscape(WidgetTester tester) async {
  final bool handled = await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  // An Escape as Back arrives as the platform's `popRoute`, whose handler
  // runs in the zone it was set in, outside the test's fake clock.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
  return handled;
}

Finder _iconIn(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(Icon));

void _m1911Tests() {
  testWidgets('N1: Escape does what Back does. With the HUD shown it only '
      'hides it, in fullscreen it closes a SuperChat card, and upstream\'s '
      'early handler leaves it alone on TV', (tester) async {
    _withUpstreamEscape();
    final ActionScene scene = hudLiveScene()..onRefresh = () {};
    final FakeLiveRoomController live = hudLiveOf(scene);
    await scene.pump(tester);
    live.fsSC.value = SuperChatItem.random;
    await hudPress(tester, dpadUp);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);

    expect(await _sendEscape(tester), isTrue);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    expect(scene.pl.isFullScreen.value, isTrue);
    expect(live.fsSC.value, isNotNull);

    expect(await _sendEscape(tester), isTrue);
    expect(live.fsSC.value, isNull);
    expect(scene.pl.isFullScreen.value, isTrue);
    expect(hudUpstreamEscapes, 0);
  });

  testWidgets('N1: in split view, an Escape the HUD doesn\'t take goes to '
      'the app as Android\'s Back does', (tester) async {
    _withUpstreamEscape();
    final _PopRouteCounter pops = _PopRouteCounter();
    tester.binding.addObserver(pops);
    addTearDown(() => tester.binding.removeObserver(pops));
    final ActionScene scene = ActionScene()..pl.isFullScreen.value = false;
    final UpstreamPopEntry upstream = UpstreamPopEntry(scene.pl);
    scene.child = upstream.build();
    await scene.pump(tester);
    await hudPress(tester, menuKey);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);

    expect(await _sendEscape(tester), isTrue);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    expect(pops.count, 0);

    // Nothing in the focus tree takes it: TvNavigation sends the platform's
    // `popRoute`, as Back does, and the route's pop entries see it there.
    expect(await _sendEscape(tester), isTrue);
    expect(pops.count, 1);
    expect(upstream.calls, isEmpty);
    expect(hudUpstreamEscapes, 0);
  });

  testWidgets('N1: Escape in the button editor puts a carried button down, '
      'and closes the editor only when nothing is carried', (tester) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();
    String hint() =>
        tester.widget<Text>(find.byKey(TvPlayerHud.editorHintKey)).data!;

    await hudPress(tester, dpadSelect);
    expect(hint(), contains('正在移动'));
    await _sendEscape(tester);
    expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
    expect(hint(), isNot(contains('正在移动')));

    await _sendEscape(tester);
    expect(find.byKey(TvPlayerHud.editorKey), findsNothing);
    expect(hudTimeBar, findsOneWidget);
  });

  testWidgets('F5: a 点赞 hold that Back, Menu or another key cuts short '
      'ends without a like, and tripling is cleared', (tester) async {
    hudSaveGroups(
      TvHudGroups.defaults.copyWith(bottom: const [TvHudActionId.like]),
    );
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    final Key like = TvHudAction.keyOf('like');

    Future<void> holdLike() async {
      await hudPress(tester, dpadUp);
      await hudFocusKey(tester, like);
      await tester.sendKeyDownEvent(dpadSelect);
      await tester.pump();
      expect(scene.pl.tripling, isTrue);
    }

    // Back hides the HUD under the held pill.
    await holdLike();
    await tester.sendKeyEvent(
      LogicalKeyboardKey.goBack,
      physicalKey: hudBackPhysical,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(like), findsNothing);
    expect(scene.pl.tripling, isFalse);
    expect(scene.intro.cancelTriples, [false]);
    // Select's release, wherever it lands, likes nothing more.
    await tester.sendKeyUpEvent(dpadSelect);
    await tester.pumpAndSettle();
    expect(scene.intro.cancelTriples, [false]);

    // Menu hides it too.
    await holdLike();
    await tester.sendKeyEvent(menuKey);
    await tester.pumpAndSettle();
    expect(scene.pl.tripling, isFalse);
    await tester.sendKeyUpEvent(dpadSelect);
    expect(scene.intro.cancelTriples, [false, false]);

    // Another key while held.
    await holdLike();
    await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
    await tester.pump();
    expect(scene.pl.tripling, isFalse);
    await tester.sendKeyUpEvent(dpadSelect);
    await tester.pumpAndSettle();
    expect(scene.intro.cancelTriples, [false, false, false]);
    expect(scene.intro.likeCount, 0);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('F5: in the ⋮ menu, where 点赞 sits by default, Menu during '
      'a hold ends it without a like', (tester) async {
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    await hudFocusKey(tester, TvPlayerHud.menuButtonKey);
    await hudPress(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.menuPanelKey), findsOneWidget);
    await hudFocusKey(tester, TvPlayerHud.menuEntryKey('like'));

    await tester.sendKeyDownEvent(dpadSelect);
    await tester.pump();
    expect(scene.pl.tripling, isTrue);
    // Menu moves nothing in the menu, and the HUD's root doesn't see it.
    await tester.sendKeyEvent(menuKey);
    await tester.pump();
    expect(scene.pl.tripling, isFalse);
    expect(scene.intro.cancelTriples, [false]);
    await tester.sendKeyUpEvent(dpadSelect);
    await tester.pumpAndSettle();
    expect(scene.intro.cancelTriples, [false]);
    expect(scene.intro.likeCount, 0);
    await hudPress(tester, dpadBack);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('N17: the 点赞 pill takes an air mouse\'s press and hold as '
      'upstream\'s button does', (tester) async {
    hudSaveGroups(
      TvHudGroups.defaults.copyWith(bottom: const [TvHudActionId.like]),
    );
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    final Key like = TvHudAction.keyOf('like');

    final TestGesture press = await tester.startGesture(
      tester.getCenter(find.byKey(like)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(scene.intro.startTripleCount, 1);
    expect(scene.pl.tripling, isTrue);
    await press.up();
    await tester.pump();
    expect(scene.intro.cancelTriples, [true]);
    expect(scene.pl.tripling, isFalse);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('F7: Right while a video opens seeks from its position, past '
      'a length the player doesn\'t know yet', (tester) async {
    final ActionScene scene = ActionScene();
    // A new media: the player's length is back to 0 until it loads.
    scene.pl.fakePlayer.playerState.duration = Duration.zero;
    await scene.pump(tester);

    await tester.sendKeyEvent(dpadRight);
    await tester.pump();
    expect(scene.pl.seekTargets, [const Duration(seconds: 40)]);
    expect(scene.pl.playCount, 1);

    // Nor does the page know it.
    scene.pl.duration.value = 0;
    await tester.pump(const Duration(seconds: 2));
    await tester.sendKeyEvent(dpadRight);
    await tester.pump();
    expect(scene.pl.seekTargets.last, const Duration(seconds: 40));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('M19.16: Right into a Hi-Res FLAC video\'s tail ends it, and '
      'nothing plays it again from 0:00', (tester) async {
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    // The player ends the video during the seek, as `TvExoPlayer`'s tail
    // guard does; a play after that would restart it.
    scene.pl.fakePlayer.playerState.position = const Duration(seconds: 295);
    scene.pl.fakePlayer.playerState.completed = true;
    await tester.sendKeyEvent(dpadRight);
    await tester.pump();
    expect(scene.pl.seekTargets, [const Duration(seconds: 300)]);
    expect(scene.pl.playCount, 0);
    await tester.pump(const Duration(seconds: 2));

    // A seek that doesn't end it plays, as before.
    scene.pl.fakePlayer.playerState.completed = false;
    await tester.sendKeyEvent(dpadLeft);
    await tester.pump();
    expect(scene.pl.playCount, 1);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('N14: held FF and REW repeat, as the arrows do', (tester) async {
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    for (final (LogicalKeyboardKey key, List<int> expected) in [
      (LogicalKeyboardKey.mediaFastForward, [40, 70]),
      (LogicalKeyboardKey.mediaRewind, [20, 0]),
    ]) {
      scene.pl.seekTargets.clear();
      await tester.sendKeyDownEvent(key);
      await tester.sendKeyRepeatEvent(key);
      await tester.sendKeyRepeatEvent(key);
      await tester.sendKeyUpEvent(key);
      await tester.pump();
      // First press seeks immediately; repeats inside 280 ms coalesce and
      // flush the final target on release (M27.4).
      expect(
        [for (final Duration t in scene.pl.seekTargets) t.inSeconds],
        expected,
        reason: '$key',
      );
      await tester.pump(const Duration(seconds: 2));
    }
  });

  testWidgets('N14: a Back whose release lands outside the HUD doesn\'t '
      'swallow the next Back\'s release', (tester) async {
    final ActionScene scene = hudLiveScene()..onRefresh = () {};
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    expect(
      await tester.sendKeyDownEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);

    // Something else takes focus before the release.
    showDialog<void>(
      context: Get.context!,
      builder: (_) => AlertDialog(
        content: TextButton(
          autofocus: true,
          onPressed: () {},
          child: const Text('其他'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(
      LogicalKeyboardKey.goBack,
      physicalKey: hudBackPhysical,
    );
    Navigator.of(tester.element(find.text('其他'))).pop();
    await tester.pumpAndSettle();

    // With the HUD hidden in fullscreen and no card, Back goes to Android,
    // key-up included.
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

  testWidgets('F11: at a 互动视频 branch point, Select in fullscreen offers '
      'the choices, and a pick plays it as upstream\'s button does', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    scene.vdc
      ..steinEdgeInfo = EdgeInfoData(
        edges: Edges(
          questions: [
            Question(
              choices: [
                Choice(id: 11, cid: 2001, option: '向左走'),
                Choice(id: 12, cid: 2002, option: '向右走'),
              ],
            ),
          ],
        ),
      )
      ..showSteinEdgeInfo.value = true;
    await scene.pump(tester);

    await hudPress(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.optionListKey), findsOneWidget);
    expect(hudTextIn(TvPlayerHud.optionListKey, '选择分支'), findsOneWidget);
    expect(scene.pl.doubleTapCenterCount, 0);

    await hudPress(tester, dpadDown);
    await hudPress(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.optionListKey), findsNothing);
    expect((scene.intro.changedEpisode! as Choice).option, '向右走');
    expect(scene.vdc.steinEdges, [12]);
  });

  testWidgets('F13, V32: Menu before the play URL arrives draws the HUD; '
      '画质, 音质 and 解码格式 wait for it', (tester) async {
    hudMockExoBridge();
    hudSaveGroups(
      TvHudGroups.defaults.copyWith(
        bottom: const [
          TvHudActionId.episodes,
          TvHudActionId.quality,
          TvHudActionId.audioQuality,
          TvHudActionId.decodeFormat,
        ],
      ),
    );
    final ActionScene scene = ActionScene();
    scene.vdc
      ..playUrl = null
      ..currentVideoQa.value = null;
    final TvExoPlayer exo = await hudExoOn(scene);
    final TvHudActionSource source = await scene.pump(tester);

    await hudPress(tester, menuKey);
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(_drawn(tester, TvPlayerHud.bottomGroupKey), [
      'episodes.prev',
      'episodes.next',
      'episodes.list',
    ]);
    for (final TvHudActionId id in [
      TvHudActionId.quality,
      TvHudActionId.audioQuality,
      TvHudActionId.decodeFormat,
    ]) {
      expect(hudIds(source, id), isEmpty, reason: '$id');
    }
    await hudPress(tester, menuKey);

    // ExoPlayer failed before any play URL: Down shows the HUD.
    exo.failed.value = '无法播放';
    expect(TvExoView.lowerQuality?.call(), isNull);
    await hudPress(tester, dpadDown);
    expect(tester.takeException(), isNull);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    exo.failed.value = null;
    await exo.dispose();
  });

  testWidgets('F14: in 播放全部, a single-part entry\'s buttons follow the '
      'list, never 下个视频', (tester) async {
    final ActionScene scene = ActionScene();
    scene.intro.videoDetail.value = VideoDetailData(
      title: '列表里的视频',
      pages: [Part(cid: 1001, page: 1, part: '列表里的视频')],
    );
    scene.vdc
      ..isPlayAll = true
      ..mediaList.addAll([
        for (int i = 0; i < 3; i++)
          MediaListItemModel.fromJson({
            'id': 500 + i,
            'title': '稍后再看 ${i + 1}',
            'bv_id': 'BV1x${i}x',
            'pages': [
              {'id': 1000 + i},
            ],
          }),
      ]);
    final TvHudActionSource source = await scene.pump(tester);

    final List<TvHudAction> buttons = source.resolveAction(
      TvHudActionId.episodes,
    );
    expect(
      [for (final TvHudAction a in buttons) a.label],
      [
        '上一个',
        '下一个',
        '播放列表 (3)',
      ],
    );
    buttons[1].onPressed();
    buttons[0].onPressed();
    expect(scene.intro.nextPlayCount, 1);
    expect(scene.intro.prevPlayCount, 1);
    expect(scene.intro.playRelatedCount, 0);

    // From the HUD, as a press of the button.
    await hudPress(tester, dpadUp);
    buttons[2].onPressed();
    await tester.pumpAndSettle();
    expect(hudTextIn(TvPlayerHud.optionListKey, '播放列表 (3)'), findsOneWidget);
    expect(hudRowTexts(tester, 1), ['稍后再看 2']);
    // The current entry has focus.
    expect(hudFocusOn(TvPlayerHud.optionItemKey(1)), isTrue);
    await hudPress(tester, dpadDown);
    await hudPress(tester, dpadSelect);
    expect((scene.intro.changedEpisode! as MediaListItemModel).title, '稍后再看 3');
  });

  testWidgets('N7: focus comes back to the player after 投币, and after a '
      'panel that opens another in its place', (tester) async {
    final FakePlPlayerController pl = FakePlPlayerController();
    final FakeVideoDetailController vdc = FakeVideoDetailController(
      plPlayerController: pl,
    );
    final FakeUgcIntroController intro = FakeUgcIntroController(
      videoDetailCtr: vdc,
    );
    final FakeUpstream upstream = FakeUpstream(header: FakeHeaderPanels());
    await _pumpVideoPage(tester, player: pl, intro: intro, upstream: upstream);
    final TvHudActionSource source =
        tester.state(find.byType(TvPlayerHud)) as TvHudActionSource;
    expect(focusedLabel(), '全屏');

    void openPanel(String name) => PageUtils.showVideoBottomSheet(
      Get.key.currentContext!,
      child: Material(
        child: ListTile(autofocus: true, title: Text(name), onTap: () {}),
      ),
    );

    intro.onCoin = () => openPanel('投币面板');
    await hudPress(tester, menuKey);
    hudOne(source, TvHudActionId.coin).onPressed();
    await tester.pumpAndSettle();
    expect(hudFocusInsideRouteOf('投币面板'), isTrue);
    Navigator.of(tester.element(find.text('投币面板'))).pop();
    await tester.pumpAndSettle();
    expect(focusedLabel(), '全屏');

    // A 更多选项 item: `Get.back()`, then its own panel.
    await hudPress(tester, menuKey);
    hudOne(source, TvHudActionId.fullSettings).onPressed();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('showSettingSheet 0'))).pop();
    openPanel('倍速面板');
    await tester.pumpAndSettle();
    expect(hudFocusInsideRouteOf('倍速面板'), isTrue);
    Navigator.of(tester.element(find.text('倍速面板'))).pop();
    await tester.pumpAndSettle();
    expect(focusedLabel(), '全屏');
  });

  testWidgets('N13: the title follows the episode while the HUD stays '
      'open', (tester) async {
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    String title() =>
        tester.widget<Text>(find.byKey(TvPlayerHud.titleKey)).data!;
    expect(title(), '测试视频标题 · P1 第一集：初始篇');
    scene.vdc.cid.value = 1002;
    await tester.pump();
    expect(title(), '测试视频标题 · P2 第二集：进阶篇');
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('N13: a live room\'s title that arrives late shows in the open '
      'HUD', (tester) async {
    final ActionScene scene = hudLiveScene()..onRefresh = () {};
    final FakeLiveRoomController live = hudLiveOf(scene)..title.value = '';
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    String title() =>
        tester.widget<Text>(find.byKey(TvPlayerHud.titleKey)).data!;
    expect(title(), '直播间');
    live.title.value = '晚到的标题';
    await tester.pump();
    expect(title(), '晚到的标题');
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('N17: an icon-only pill shows dimmed as a labelled one does, '
      'until it has focus', (tester) async {
    final List<MethodCall> calls = hudMockExoBridge();
    hudSaveGroups(
      TvHudGroups.defaults.copyWith(
        topRight: const [TvHudActionId.audioNormalization],
      ),
    );
    final ActionScene scene = ActionScene();
    final TvExoPlayer exo = await hudExoOn(scene);
    exo.facts.setAudio({'mime': 'audio/eac3', 'codecs': 'ec-3'});
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    final Key key = TvHudAction.keyOf('audioNormalization');
    expect(tester.widget<Icon>(_iconIn(key)).color, Colors.white38);
    await hudFocusKey(tester, key);
    expect(tester.widget<Icon>(_iconIn(key)).color, Colors.white);
    expect(calls, isNotEmpty);
    await tester.pump(const Duration(seconds: 6));
    await exo.dispose();
  });

  testWidgets('N17: a focus label stays inside the screen at its edges', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    hudSaveGroups(
      TvHudGroups.defaults.copyWith(
        // Five buttons and ⋮, then 高能进度条 alone on the second row, at
        // the right edge.
        topRight: const [
          TvHudActionId.episodes,
          TvHudActionId.danmakuToggle,
          TvHudActionId.danmakuSettings,
          TvHudActionId.dmChart,
        ],
        // 画质 first, at the left edge, with no label beside it.
        bottom: const [TvHudActionId.quality, TvHudActionId.subtitle],
        showLabels: false,
      ),
    );
    final ActionScene scene = ActionScene();
    scene.vdc.dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3]);
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    final double width = tester.view.physicalSize.width;

    for (final String id in ['quality', 'dmChart']) {
      final Key key = TvHudAction.keyOf(id);
      await hudFocusKey(tester, key);
      final Rect label = tester.getRect(find.byKey(TvPlayerHud.focusLabelKey));
      final Rect button = tester.getRect(find.byKey(key));
      expect(label.left, greaterThanOrEqualTo(8 - 0.5), reason: id);
      expect(label.right, lessThanOrEqualTo(width - 8 + 0.5), reason: id);
      expect(label.top, greaterThanOrEqualTo(button.bottom), reason: id);
      // Still beside its button.
      expect(
        label.left < button.right && label.right > button.left,
        isTrue,
        reason: id,
      );
    }
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('N28: a long option list opened on its last row starts with '
      'that row in view when the dialog has less than 420 dp', (tester) async {
    final ActionScene scene = ActionScene();
    scene.intro.videoDetail.value = VideoDetailData(
      title: '很多分P',
      pages: [
        for (int i = 0; i < 30; i++)
          Part(cid: 3000 + i, page: i + 1, part: '第${i + 1}P'),
      ],
    );
    scene.vdc.cid.value = 3029;
    final TvHudActionSource source = await scene.pump(tester);
    // The TV at 界面缩放 1.0: 960 × 540 dp.
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpAndSettle();
    await hudPress(tester, dpadUp);

    source
        .resolveAction(TvHudActionId.episodes)
        .firstWhere((TvHudAction a) => a.buttonId == 'episodes.list')
        .onPressed();
    await tester.pumpAndSettle();
    final double list = tester
        .getSize(
          find.descendant(of: hudOptionList, matching: find.byType(ListView)),
        )
        .height;
    expect(list, lessThan(420));
    expect(hudRowInView(tester, 29), isTrue);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(29)), isTrue);
    Navigator.of(tester.element(hudOptionList)).pop();
    await tester.pumpAndSettle();
  });

  testWidgets('N5: carrying a button up in the editor scrolls up to it', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    // The TV at 界面缩放 1.0: the editor scrolls.
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpAndSettle();
    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.editButtons).onPressed();
    await tester.pumpAndSettle();

    final Finder scroll = find
        .descendant(
          of: find.byKey(TvPlayerHud.editorKey),
          matching: find.byType(Scrollable),
        )
        .first;
    Rect rectOf(TvHudActionId id) =>
        tester.getRect(find.byKey(TvPlayerHud.editorItemKey(id)));
    bool inView(TvHudActionId id) {
      final Rect view = tester.getRect(scroll);
      final Rect item = rectOf(id);
      return item.top >= view.top - 0.5 && item.bottom <= view.bottom + 0.5;
    }

    // Scrolled down so the bottom row is at the top and the top-right row
    // above the view.
    const TvHudActionId carried = TvHudActionId.videoFit;
    final ScrollPosition position = tester
        .state<ScrollableState>(scroll)
        .position;
    position.jumpTo(
      position.pixels + rectOf(carried).top - tester.getRect(scroll).top - 2,
    );
    await tester.pumpAndSettle();
    await hudFocusKey(tester, TvPlayerHud.editorItemKey(carried));
    expect(inView(carried), isTrue);
    expect(inView(TvHudActionId.danmakuToggle), isFalse);

    await hudPress(tester, dpadSelect);
    await hudPress(tester, dpadUp);
    expect(hudSavedIds(TvHudGroups.topRightKey), contains('videoFit'));
    expect(inView(carried), isTrue);
    await hudPress(tester, dpadBack);
  });
}

