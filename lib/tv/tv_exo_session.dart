// What the system asks of the player through its media controls (the
// notification, the lock screen, a headset), in a dev build's log (M20.10):
// a paused video that jumps ahead may be one of these.
import 'package:PiliPlus/services/audio_handler.dart';
import 'package:PiliPlus/tv/tv_exo_notes.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';

/// Upstream's handler, made by `initAudioService`, with a note before each of
/// these calls. It changes none of them. It says nothing in a release build,
/// or with no ExoPlayer open.
///
/// A page can take the calls for itself: 听音频 does, and plays on mpv, while
/// the paused video's ExoPlayer may still be open. `for=page` marks those: the
/// call went to the page, and `player:` is the video it didn't reach.
/// `for=video` went to the video.
class TvExoSessionHandler extends VideoPlayerServiceHandler {
  @override
  Future<void> play() {
    _note('play', page: onPlay != null);
    return super.play();
  }

  @override
  Future<void> pause() {
    _note('pause', page: onPause != null);
    return super.pause();
  }

  @override
  Future<void> seek(Duration position) {
    _note('seek', to: position, page: onSeek != null);
    return super.seek(position);
  }

  // Both end in [seek], from the position the system was last told, which
  // runs on while the system takes the video for playing.

  @override
  Future<void> fastForward() {
    _note('fastForward', page: onSeek != null);
    return super.fastForward();
  }

  @override
  Future<void> rewind() {
    _note('rewind', page: onSeek != null);
    return super.rewind();
  }

  void _note(String call, {Duration? to, required bool page}) {
    // First, so that a release build makes no text at all.
    if (!TvExoNotes.on) return;
    final player = TvExoPlayer.whereNow;
    if (player == null) return;
    TvExoNotes.note(TvExoNotes.seeks, () {
      final told = playbackState.value;
      return 'session $call '
          '${to == null ? '' : 'to=${to.inMilliseconds} '}'
          'for=${page ? 'page' : 'video'} '
          'told=${told.playing ? 'playing' : 'paused'}'
          '@${told.position.inMilliseconds} player: $player';
    });
  }
}
