// What the TV's HUD says and upstream's touch player doesn't, under ExoPlayer
// and mpv alike (docs/tv/PLAN.md, M20.14): the full title in fullscreen, and
// whether the video is already in 稍后再看. ExoPlayer's own parts are in
// `tv_exo_touch.dart`. Each hook in `header_control.dart` is a line or two,
// and leaves upstream's own on the TV, whose HUD shows both itself.
import 'package:PiliPlus/pages/common/common_intro_controller.dart';
import 'package:PiliPlus/pages/video/introduction/local/controller.dart';
import 'package:PiliPlus/pages/video/introduction/pgc/controller.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:collection/collection.dart';
import 'package:get/get.dart';
// Upstream's Material, whose theme the app sets.
import 'package:material_ui/material_ui.dart';

abstract final class TvTouchPlayer {
  /// The playing video's full title, as the TV's HUD shows it: the video with
  /// its part (视频名 · P2 分P名), or the 番剧 with its episode
  /// (番名 · 第1话 …). Empty until the page knows either. It reads only
  /// observables for what changes in place, so an `Obx` around it follows.
  static String fullTitle(CommonIntroController? intro, int? cid) {
    if (intro case final PgcIntroController pgc) {
      final ep = pgc.pgcItem.episodes?.firstWhereOrNull((e) => e.cid == cid);
      final String title = _join(
        pgc.pgcItem.title,
        ep?.showTitle ?? ep?.longTitle ?? ep?.title,
      );
      if (title.isNotEmpty) return title;
    }
    if (intro == null) return '';
    final detail = intro.videoDetail.value;
    final pages = detail.pages;
    if (pages != null && pages.length > 1) {
      final part = pages.firstWhereOrNull((p) => p.cid == cid);
      if (part?.part case final String name when name.isNotEmpty) {
        final int? page = part!.page;
        return _join(detail.title, page == null ? name : 'P$page $name');
      }
    }
    return detail.title ?? '';
  }

  /// The title over the video on a phone, in place of upstream's [short] one,
  /// which is the part's or the episode's name alone.
  static String title(CommonIntroController intro, int cid, String short) {
    if (TvPlatform.isTv) return short;
    final String full = switch (intro) {
      // [short] also names an episode outside the main list, such as a PV,
      // which the HUD's title leaves out.
      PgcIntroController(:final pgcItem) => _join(pgcItem.title, short),
      // A downloaded video: its entry has both names.
      LocalIntroController(:final list) => _join(
        list.firstWhereOrNull((e) => e.cid == cid)?.title,
        short,
      ),
      _ => fullTitle(intro, cid),
    };
    return full.isEmpty ? short : full;
  }

  /// "[name] · [part]", or the one there is; once when they're the same.
  static String _join(String? name, String? part) {
    if (name == null || name.isEmpty) return part ?? '';
    if (part == null || part.isEmpty || part == name) return name;
    return '$name · $part';
  }

  /// 更多设置's 稍后再看 for a video that's already added, in the HUD's words
  /// and highlighted; a tap takes it out, as upstream's row does. `null` for
  /// one that isn't, and on the TV: upstream's row stands. The page only knows
  /// of a video opened from 稍后再看, or added on it, and only of that one: the
  /// intro controllers set it anew at the next video.
  static Widget? watchLaterRow(CommonIntroController intro) {
    if (TvPlatform.isTv || !intro.hasLater.value) return null;
    return ListTile(
      dense: true,
      selected: true,
      onTap: () {
        Get.back();
        intro.viewLater();
      },
      leading: const Icon(Icons.watch_later_rounded, size: 20),
      title: const Text('已在稍后再看', style: TextStyle(fontSize: 14)),
    );
  }
}
