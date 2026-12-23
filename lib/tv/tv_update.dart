import 'package:PiliPlus/build_config.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

/// Whether 检查更新 offers a release (docs/tv/PLAN.md, M27.1).
abstract final class TvUpdate {
  /// A test's build number, which also lets `Update.checkUpdate` run: it
  /// returns at once in a debug build, as every test is.
  @visibleForTesting
  static int? buildForTesting;

  static bool get runsInDebug => buildForTesting != null;

  static final _forkTag = RegExp(r'^v?\d+(?:\.\d+)*-fork\.(\d+)$');

  /// The check at startup: is the release [tag] (`v2.2.1-fork.6506`) newer than
  /// this build? The tag's last number and [build] are both `main`'s commit
  /// count (`tv-release.yml`, and `lib/scripts/build.ps1`'s `pili.code`).
  ///
  /// A local build without the dart-defines has [build] 1, so it can't tell and
  /// stays quiet.
  static bool offersAtStartup(Object? tag, {int? build}) {
    build ??= buildForTesting ?? BuildConfig.versionCode;
    if (build <= 1 || tag is! String) return false;
    final release = int.tryParse(_forkTag.firstMatch(tag)?.group(1) ?? '');
    return release != null && release > build;
  }

  /// The check by hand (当前版本 in 关于, or turning 检查更新 on), from
  /// lemonteaau: a release of the same version but another commit is offered too.
  static bool isLatest(
    Map release,
    String releaseName, {
    int build = BuildConfig.versionCode,
    String version = BuildConfig.versionName,
    String commit = BuildConfig.commitHash,
    int buildTime = BuildConfig.buildTime,
  }) {
    final currentVersion = _leadingVersion(version);
    final latestVersion = _upstreamVersion(release, releaseName);
    if (currentVersion != null && latestVersion != null) {
      final releaseCommit = release['target_commitish'];
      final hasCommitInfo =
          releaseCommit is String &&
          releaseCommit.isNotEmpty &&
          commit != 'N/A';
      return currentVersion == latestVersion &&
          (!hasCommitInfo || releaseCommit == commit);
    }
    final releaseBuild = int.tryParse(releaseName.split('+').last);
    return releaseBuild == null
        ? buildTime >=
              DateTime.parse(release['created_at']).millisecondsSinceEpoch ~/
                  1000
        : build >= releaseBuild;
  }

  static String? _leadingVersion(String value) =>
      RegExp(r'^(\d+\.\d+\.\d+)').firstMatch(value.trim())?.group(1);

  static String? _upstreamVersion(Map release, String releaseName) {
    final tag = release['tag_name'];
    final body = release['body'];
    return RegExp(
          r'^v?(\d+\.\d+\.\d+)-fork\.\d+$',
        ).firstMatch(tag is String ? tag : '')?.group(1) ??
        RegExp(
          r'based on upstream release\s+v?(\d+\.\d+\.\d+)',
          caseSensitive: false,
        ).firstMatch(body is String ? body : '')?.group(1) ??
        _leadingVersion(releaseName);
  }
}
