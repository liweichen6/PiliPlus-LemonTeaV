// What the system asks of the player through its media controls (the
// notification, the lock screen, a headset), in a dev build's log (M20.10):
// a paused video that jumps ahead may be one of these.
import 'package:PiliPlus/services/audio_handler.dart';
import 'package:PiliPlus/tv/tv_exo_notes.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';

/// Upstream's handler, made by `initAudioService`, with a note before each of
/// these calls. It changes none of them, and off ExoPlayer or in a release
/// build it says nothing.
class TvExoSessionHandler extends VideoPlayerServiceHandler {
  @override
  Future<void> play() {
    _note('play');
    return super.play();
  }

  @override
  Future<void> pause() {
    _note('pause');
    return super.pause();
  }

  @override
  Future<void> seek(Duration position) {
    _note('seek to=${position.inMilliseconds}');
    return super.seek(position);
  }

  // Both end in [seek], from the position the system was last told, which
  // runs on while the system takes the video for playing.

  @override
  Future<void> fastForward() {
    _note('fastForward');
    return super.fastForward();
  }

  @override
  Future<void> rewind() {
    _note('rewind');
    return super.rewind();
  }

  void _note(String call) {
    final player = TvExoPlayer.whereNow;
    if (player == null) return;
    TvExoNotes.note(TvExoNotes.seeks, () {
      final told = playbackState.value;
      return 'session $call '
          'told=${told.playing ? 'playing' : 'paused'}'
          '@${told.position.inMilliseconds} player: $player';
    });
  }
}
