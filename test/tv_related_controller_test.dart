// M27.19: RelatedVideoPanel must read bvid from its own VideoDetailController
// (keyed by heroTag), not from the global Get.arguments.
//
// When a video opens in fullscreen, VideoLayout skips laying out `body`, so
// RelatedVideoPanel is not inflated yet. If a live room (/liveRoom, whose
// Get.arguments is an int roomId) is pushed on top and Back exits fullscreen on
// the shared PlPlayerController before /liveRoom pops, VideoDetailPage rebuilds
// with isFullScreen == false while Get.arguments is still the int roomId.
// RelatedController then crashed with:
//   NoSuchMethodError: Class 'int' has no instance method '[]'.
//   Tried calling: []("bvid")
import 'dart:io';

import 'package:PiliPlus/http/api.dart';
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/related/controller.dart';
import 'package:PiliPlus/pages/video/related/view.dart';
import 'package:PiliPlus/pages/video/widgets/video_layout.dart';
import 'package:PiliPlus/pages/video/widgets/video_layout_constraints.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:dio/dio.dart' show InterceptorsWrapper, Response;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart' show Scaffold;

class _FakeVideoDetailController extends GetxController
    implements VideoDetailController {
  _FakeVideoDetailController(this.bvid);

  @override
  String bvid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('tv_related_test_');
    Hive.init(tempDir.path);
    try {
      GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    } catch (_) {}
    try {
      GStorage.localCache = await Hive.openBox(
        'localCache',
        bytes: Uint8List(0),
      );
    } catch (_) {}
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  tearDown(Get.reset);

  testWidgets(
    'RelatedVideoPanel uses its VideoDetailController bvid when /liveRoom '
    'holds int Get.arguments and fullscreen exits before pop (M27.19)',
    (WidgetTester tester) async {
      final List<String?> requestedBvids = <String?>[];
      final answer = InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path == Api.relatedList) {
            requestedBvids.add(options.queryParameters['bvid'] as String?);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'code': 0, 'data': const <Object?>[]},
              ),
            );
            return;
          }
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'code': 0, 'data': const <String, Object?>{}},
            ),
          );
        },
      );

      Request();
      Request.dio.interceptors.insert(0, answer);
      addTearDown(() => Request.dio.interceptors.remove(answer));

      const String heroTag = 'hero-video-a';
      const String videoBvid = 'BV1videoA0001';
      final RxBool isFullScreen = true.obs;

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/video',
          getPages: [
            GetPage(
              name: '/video',
              page: () {
                Get.put<VideoDetailController>(
                  _FakeVideoDetailController(videoBvid),
                  tag: heroTag,
                );
                return Obx(
                  () => VideoLayout(
                    layoutType: VideoLayoutType.HLH,
                    appBar: null,
                    player: const SizedBox.shrink(),
                    body: PageView(
                      children: const [
                        CustomScrollView(
                          slivers: [
                            RelatedVideoPanel(heroTag: heroTag),
                          ],
                        ),
                      ],
                    ),
                    intro: null,
                    padding: EdgeInsets.zero,
                    isVertical: false,
                    isPortrait: false,
                    isFullScreen: isFullScreen.value,
                  ),
                );
              },
            ),
            GetPage(
              name: '/liveRoom',
              page: () => const Scaffold(),
            ),
          ],
        ),
      );
      await tester.pump();

      // While fullscreen, VideoLayout skips laying out body so RelatedController
      // has not been created yet.
      expect(Get.isRegistered<RelatedController>(tag: heroTag), isFalse);

      // Push /liveRoom with an int roomId (matching PageUtils.toLiveRoom).
      Get.toNamed('/liveRoom', arguments: 5050);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(Get.arguments, 5050);

      // Simulate Back on /liveRoom exiting fullscreen on the shared
      // PlPlayerController BEFORE /liveRoom pops (so Get.arguments is still 5050).
      isFullScreen.value = false;
      await tester.pump();
      await tester.idle();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(Get.isRegistered<RelatedController>(tag: heroTag), isTrue);
      expect(Get.find<RelatedController>(tag: heroTag).bvid, videoBvid);
      expect(requestedBvids, [videoBvid]);
    },
  );

  testWidgets(
    'RelatedVideoPanel uses its own bvid when another video page is on top '
    'with different Get.arguments (M27.19)',
    (WidgetTester tester) async {
      final List<String?> requestedBvids = <String?>[];
      final answer = InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path == Api.relatedList) {
            requestedBvids.add(options.queryParameters['bvid'] as String?);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'code': 0, 'data': const <Object?>[]},
              ),
            );
            return;
          }
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'code': 0, 'data': const <String, Object?>{}},
            ),
          );
        },
      );

      Request();
      Request.dio.interceptors.insert(0, answer);
      addTearDown(() => Request.dio.interceptors.remove(answer));

      const String heroTag = 'hero-video-a';
      const String videoABvid = 'BV1videoA0001';
      const String videoBBvid = 'BV1videoB0002';
      final RxBool isFullScreen = true.obs;

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/video',
          getPages: [
            GetPage(
              name: '/video',
              page: () {
                Get.put<VideoDetailController>(
                  _FakeVideoDetailController(videoABvid),
                  tag: heroTag,
                );
                return Obx(
                  () => VideoLayout(
                    layoutType: VideoLayoutType.HLH,
                    appBar: null,
                    player: const SizedBox.shrink(),
                    body: PageView(
                      children: const [
                        CustomScrollView(
                          slivers: [
                            RelatedVideoPanel(heroTag: heroTag),
                          ],
                        ),
                      ],
                    ),
                    intro: null,
                    padding: EdgeInsets.zero,
                    isVertical: false,
                    isPortrait: false,
                    isFullScreen: isFullScreen.value,
                  ),
                );
              },
            ),
            GetPage(
              name: '/videoB',
              page: () => const Scaffold(),
            ),
          ],
        ),
      );
      await tester.pump();

      Get.toNamed('/videoB', arguments: {'bvid': videoBBvid});
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      isFullScreen.value = false;
      await tester.pump();
      await tester.idle();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(Get.find<RelatedController>(tag: heroTag).bvid, videoABvid);
      expect(requestedBvids, [videoABvid]);
    },
  );
}
