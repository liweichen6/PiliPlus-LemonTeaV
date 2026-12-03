// The video hosts that refused this network a fresh play link (M19.4).
//
// On CDN 设置 备用URL the play API names a different mirror from one query to
// the next. On the user's network (2026-12-02), a link on
// `upos-hz-mirrorakam.akamaized.net` answers 403 while the same stream on
// `upos-sz-mirrorcosov.bilivideo.com` plays, and a fresh link after a long
// pause named akamai and ended on the failure screen. So the player records
// a host that answers a fresh link with 403, and the next link's choice
// ([VideoUtils.getCdnUrl]'s hook) puts that host's URLs last.
//
// Only the TV's ExoPlayer records a host, so off TV the list stays empty and
// the hook changes nothing.
import 'package:flutter/foundation.dart';

abstract final class TvExoHosts {
  static final Set<String> _refused = {};

  /// The hosts recorded so far, for the rest of the app's run.
  static Set<String> get refused => Set.unmodifiable(_refused);

  /// Records that [host] answered a fresh link with 403. Whether it's new:
  /// a refused host not seen before is worth a fresh link, since the next
  /// one's URLs will put it last. The thread ripper's loopback proxy isn't
  /// a host the play API names, so it's never recorded.
  static bool refuse(String? host) {
    if (host == null || host.isEmpty) return false;
    if (host == '127.0.0.1' || host == 'localhost') return false;
    return _refused.add(host);
  }

  /// [urls] with those on a refused host moved after the others, each group
  /// in its own order. A list with no URL on a refused host, or only such
  /// URLs, comes back as it was.
  static Iterable<String> preferWorking(Iterable<String> urls) {
    if (_refused.isEmpty) return urls;
    bool isRefused(String url) => _refused.contains(Uri.tryParse(url)?.host);
    final list = urls.toList();
    final working = list.where((url) => !isRefused(url)).toList();
    if (working.isEmpty || working.length == list.length) return urls;
    return [...working, ...list.where(isRefused)];
  }

  @visibleForTesting
  static void clear() => _refused.clear();
}
