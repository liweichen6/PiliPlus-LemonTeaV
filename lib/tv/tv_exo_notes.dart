// What a dev build logs for the bugs from the user's phones (M20.10, M20.11,
// M20.12), whose causes the plan wants seen before any fix. Each line has its
// task's prefix, so a log can be searched for one: `grep m2010`. The Kotlin
// half is `TvExoNotes.kt`, under the same prefixes.
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:flutter/foundation.dart' show debugPrint;

abstract final class TvExoNotes {
  /// `M20.10`: seeks, and what the system's media controls ask for.
  static const String seeks = 'm2010';

  /// `M20.11`: 音量均衡, the loudness measured, and the gain sent.
  static const String loudness = 'm2011';

  /// A dev build, also one in release mode, where the player's own log
  /// ([TvExoPlayer.log]) is off. The release app makes no text at all.
  static bool get on => TvExoPlayer.log || TvPlatform.isDevBuild;

  /// Logs [text] under [prefix]; [text] is made only when [on]. For events
  /// only (an open, a seek), never a frame or a position.
  static void note(String prefix, String Function() text) {
    if (on) debugPrint('[TvExoPlayer] $prefix ${text()}');
  }

  static final RegExp _frame = RegExp(r'^#\d+\s+(.+?) \(([^)]*)\)$');

  /// Who called [callee], nearest first: the names in [trace] above its
  /// frames, at most [take]. Dart's own and Flutter's frames say nothing here
  /// and are left out. `unknown` when the trace has no names (a build with
  /// its symbols split off).
  static String callers(
    StackTrace trace, {
    required String callee,
    int take = 4,
  }) {
    final names = [
      for (final line in trace.toString().split('\n'))
        if (_frame.firstMatch(line) case final m?
            when m[2]!.startsWith('package:') &&
                !m[2]!.startsWith('package:flutter/') &&
                !m[2]!.contains('/tv_exo_notes.dart'))
          m[1]!.replaceAll('.<anonymous closure>', '()'),
    ];
    final above = names
        .skip(names.lastIndexWhere((n) => n.startsWith(callee)) + 1)
        .take(take);
    return above.isEmpty ? 'unknown' : above.join(' < ');
  }
}
