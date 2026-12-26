// M20.14 pick 2 (docs/tv/PLAN.md): live room 画质 button shows the decoded
// size and frame rate under ExoPlayer and leaves mpv/null unchanged.
import 'dart:io';

import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_touch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

class _NotExo extends Fake implements NativePlayer {}

class _Pl extends Fake implements PlPlayerController {
  _Pl(this.player);

  final Player? player;

  @override
  Player? get videoPlayerController => player;
}

void main() {
  const style = TextStyle(color: Colors.white, fontSize: 13);

  Future<TvExoPlayer> createExo() async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(TvExoPlayer.channel, (_) async => null);
    addTearDown(
      () => messenger.setMockMethodCallHandler(TvExoPlayer.channel, null),
    );
    final exo = await TvExoPlayer.create(isLive: () => true);
    addTearDown(exo.dispose);
    return exo;
  }

  Widget wrap(Widget child) => Directionality(
    textDirection: TextDirection.ltr,
    child: child,
  );

  testWidgets('updates live from 原画 to 1080P60 after first frame', (
    tester,
  ) async {
    final exo = await createExo();
    final pl = _Pl(exo);

    await tester.pumpWidget(
      wrap(TvExoTouch.liveQualityLabel(pl, '原画', style)),
    );
    expect(find.text('原画'), findsOneWidget);
    expect(find.byType(ListenableBuilder), findsOneWidget);

    exo.facts.setVideo({'width': 1920, 'height': 1080, 'frameRate': 60});
    await tester.pump();
    // Still before firstFrameMs.
    expect(find.text('原画'), findsOneWidget);

    exo.facts.setFirstFrame(420);
    await tester.pump();
    expect(find.text('原画 · 1080P60'), findsOneWidget);

    exo.facts.clear();
    await tester.pump();
    expect(find.text('原画'), findsOneWidget);
  });

  testWidgets('shows smaller side for vertical 1080x1920@30 (M27.10)', (
    tester,
  ) async {
    final exo = await createExo();
    final pl = _Pl(exo);

    await tester.pumpWidget(
      wrap(TvExoTouch.liveQualityLabel(pl, '原画', style)),
    );
    exo.facts
      ..setVideo({'width': 1080, 'height': 1920, 'frameRate': 30})
      ..setFirstFrame(500);
    await tester.pump();
    expect(find.text('原画 · 1080P30'), findsOneWidget);
  });

  testWidgets('leaves non-ExoPlayer and null controller unchanged', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(TvExoTouch.liveQualityLabel(_Pl(_NotExo()), '原画', style)),
    );
    expect(find.text('原画'), findsOneWidget);
    expect(find.byType(ListenableBuilder), findsNothing);

    await tester.pumpWidget(
      wrap(TvExoTouch.liveQualityLabel(_Pl(null), '原画', style)),
    );
    expect(find.text('原画'), findsOneWidget);
    expect(find.byType(ListenableBuilder), findsNothing);
  });

  test('live room bottom_control uses TvExoTouch.liveQualityLabel', () {
    final source = File(
      'lib/pages/live_room/widgets/bottom_control.dart',
    ).readAsStringSync();
    expect(
      source,
      contains('TvExoTouch.liveQualityLabel('),
    );
  });
}
