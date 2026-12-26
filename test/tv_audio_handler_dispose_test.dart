// NS-1 (docs/tv/PLAN.md): onVideoDetailDispose leaves playbackState alone
// while the underlying player is still playing, instead of overwriting it
// with playing: false when a stacked video page pops.
import 'dart:typed_data';

import 'package:PiliPlus/models_new/video/video_detail/page.dart';
import 'package:PiliPlus/services/audio_handler.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  late VideoPlayerServiceHandler handler;

  setUpAll(() async {
    GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    handler = VideoPlayerServiceHandler()..enableBackgroundPlay = true;
  });

  setUp(() {
    handler
      ..enableBackgroundPlay = true
      ..isPlaying = null
      ..clear();
  });

  tearDown(() {
    handler
      ..isPlaying = null
      ..clear();
  });

  void pushVideo(int cid, String heroTag, String title) {
    handler.onVideoDetailChange(
      Part(cid: cid, part: title, duration: 120),
      cid,
      heroTag,
    );
  }

  test(
    'leaves playbackState playing when isPlaying returns true and restores previous mediaItem',
    () {
      pushVideo(101, 'first', 'First video');
      pushVideo(202, 'second', 'Second video');
      handler
        ..playbackState.add(
          PlaybackState(
            processingState: .ready,
            playing: true,
            updatePosition: const Duration(seconds: 42),
          ),
        )
        ..isPlaying = (() => true)
        ..onVideoDetailDispose('second');

      expect(handler.mediaItem.value?.id, '101first');
      expect(handler.mediaItem.value?.title, 'First video');
      expect(handler.playbackState.value.playing, isTrue);
      expect(handler.playbackState.value.processingState, AudioProcessingState.ready);
      expect(
        handler.playbackState.value.updatePosition,
        const Duration(seconds: 42),
      );
    },
  );

  test(
    'sets playing to false and restores previous mediaItem when paused',
    () {
      pushVideo(101, 'first', 'First video');
      pushVideo(202, 'second', 'Second video');
      handler
        ..playbackState.add(
          PlaybackState(
            processingState: .buffering,
            playing: true,
            updatePosition: const Duration(seconds: 15),
          ),
        )
        ..isPlaying = (() => false)
        ..onVideoDetailDispose('second');

      expect(handler.mediaItem.value?.id, '101first');
      expect(handler.mediaItem.value?.title, 'First video');
      expect(handler.playbackState.value.playing, isFalse);
      expect(handler.playbackState.value.processingState, AudioProcessingState.ready);
    },
  );

  test(
    'sets playing to false when isPlaying is null and no player is playing',
    () {
      pushVideo(101, 'first', 'First video');
      pushVideo(202, 'second', 'Second video');
      handler
        ..playbackState.add(
          PlaybackState(
            processingState: .ready,
            playing: true,
          ),
        )
        ..onVideoDetailDispose('second');

      expect(handler.mediaItem.value?.id, '101first');
      expect(handler.playbackState.value.playing, isFalse);
      expect(handler.playbackState.value.processingState, AudioProcessingState.ready);
    },
  );
}
