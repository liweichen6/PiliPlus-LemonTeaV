# Progress archive: Milestone M26

Archived from [`PROGRESS.md`](../PROGRESS.md) on 2026-12-28 by `M27.14`: the status rows and dated log entries for M26 (post-detachment repo and license hygiene), in their original order. Plan is in [`PLAN_M26.md`](./PLAN_M26.md).

## Task Status Matrix

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M26: Post-Detachment Repo & License Hygiene** | — | `M26.1` | Upstream Leftovers, `.lemontea` Suffix & Apache-2.0 Licenses | ✅ Done 2026-12-22 (`<physical-tv>` smoke check **PASS** on `dc38108c9`) | `.github/workflows/build.yml`, `ios/Runner.xcodeproj/project.pbxproj`, `android/app/build.gradle.kts`, `lib/scripts/build.ps1`, `docs/licenses/apache-2.0.txt`, `pubspec.yaml`, `lib/main.dart`, `docs/tv/README*.md`, `test/tv_exo_hooks_test.dart` |
| **M26: Post-Detachment Repo & License Hygiene** | — | `M26.2` | Reorganize Fork Kotlin into `.tv` / `.tv.exo` / `.tv.ripper` Packages | ✅ Done 2026-12-22 (in code with tests; `<physical-tv>` smoke check pending) | `android/app/src/{main,test}/kotlin/com/example/piliplus/tv/`, `MainActivity.kt`, `test/tv_exo_player_test.dart`, `tool/tv_m18/*.patch`, live docs |

### [2026-12-22] Milestone M26 (Task `M26.1`): Upstream Leftovers, `.lemontea` Suffix & Apache-2.0 Licenses — Done

* **Status**: ✅ Done in code with tests, on `claude/tv-m26-1-repo-license-hygiene`. No device was used (`<physical-tv>` smoke check pending for `关于 → 开源许可` and `versionName`).
* **Files Changed**:
  * Reverted to exact upstream `72422c23d`: `.github/workflows/build.yml` (`default: true` restored for unused platform inputs) and `ios/Runner.xcodeproj/project.pbxproj` (`PRODUCT_BUNDLE_IDENTIFIER = com.example.piliplus`).
  * Dropped `.lemontea` `versionName` suffix: `android/app/build.gradle.kts` (removed `versionNameSuffix = ".lemontea"`), `lib/scripts/build.ps1` (removed `$customVersionName`, passes `pili.name = $versionName` and `version=$versionName+$versionCode`), `docs/tv/README.md` §4, `docs/tv/README.en.md` §4. Kept `applicationId = "com.lemontea.piliplus.tv"` and `-Pdev`'s `.dev` suffix.
  * Bundled Apache-2.0 license notices: added verbatim `docs/licenses/apache-2.0.txt` (11,358 bytes), listed it under `flutter.assets` in `pubspec.yaml`, and updated `lib/main.dart`'s `LicenseRegistry.addLicense` block to load it once and register `AndroidX Media3` (`Copyright The Android Open Source Project`) and `OkHttp` (`Copyright Square, Inc.`) alongside `Bilibili-thread-ripper`.
  * Regression tests: added `repo and license hygiene (M26.1)` group in `test/tv_exo_hooks_test.dart` (2 tests verifying the bundled Apache-2.0 asset/registrations and absence of `.lemontea` suffix in Gradle/PowerShell build scripts).
* **Verification**:
  * `git diff 72422c23d816e7d0b227f43f8917b04a1e2c2dd2 -- .github/workflows/build.yml ios/` empty.
  * `./tool/tv_patch.sh status`: 39/39 `[APPLIED]`.
  * `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`, `./tool/privacy_check.sh --worktree`: all exit 0.
  * `flutter analyze --no-pub --no-fatal-infos` (exact `tv-checks.yml` list, 36 items): 0 errors, 0 warnings, 2 pre-existing infos in `lib/utils/update.dart`.
  * `flutter test --no-pub` (exact `tv-checks.yml` list): `531/531` passed (+2 from `529`).
  * `JAVA_HOME=.../openjdk@25/... ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug --no-daemon`: `167/167` passed across 12 XML test files (0 failed, 0 skipped).
* **Next**: Run `<physical-tv>` smoke check for `关于 → 开源许可` (`AndroidX Media3`, `OkHttp`) and release `versionName` (without `.lemontea`), then proceed to `M26.2`.

### [2026-12-22] Milestone M26 (Task `M26.2`): Reorganize Fork Kotlin into `.tv` / `.tv.exo` / `.tv.ripper` Packages & Extract `TvApkInstaller.kt` — Done

* **Status**: ✅ Done in code with tests, on `claude/tv-m26-2-kotlin-packages`. No device was used (`<physical-tv>` smoke check pending for `M26.2`). Milestone `M26` is complete in code.
* **Prior task smoke check (`M26.1`, 2026-12-22)**: `<physical-tv>` **PASS** on `dc38108c9` (`com.lemontea.piliplus.tv.dev`, `versionName=2.2.1` without `.lemontea`, `apache-2.0.txt` (11358 B) & `bilibili-thread-ripper.txt` (1092 B) bundled & registered — noting upstream `lib/pages/about/view.dart` currently has no `showLicensePage` UI button; cold launch `1638 ms`, `退出无痕模式` ON, 1080p `BV1NGZtBwELa` `hwRender:1, secure:0, gdec:0`, `DEVICE`, `firstFrame 1489ms`, `0` drops/errors, Kotlin ripper loopback active, `health.sh quick` `media.player: ok, 0.10 s`, TV asleep).
* **Files Changed**:
  * Extracted APK updater channel: new `android/app/src/main/kotlin/com/example/piliplus/tv/TvApkInstaller.kt` (`package com.example.piliplus.tv`) holding `com.example.piliplus/apk_installer`, `waitingForInstallPermission`/`returningFromInstaller`, `updatePrefs`, `onResume()`, `launchApkInstaller`, `currentVersionCode`, `cleanupInstalledApk`, and `clearPendingApk`; shrunk `android/app/src/main/kotlin/com/example/piliplus/MainActivity.kt` to 49 lines while keeping upstream lifecycle overrides intact.
  * Moved all 17 fork Kotlin main files and all 13 Kotlin test files (`git add -f` past upstream's `test*` ignore rule) into subpackages with updated `package` declarations and cross-package imports (`TvBridge.kt` → `tv.exo.TvExoPlayer`, `tv.ripper.TvRipperBridge`; `TvExoEngine.kt` → `tv.ripper.TvRipperBridge`):
    * `com.example.piliplus.tv`: `TvApkInstaller.kt`, `TvBridge.kt`, `TvImeRules.kt` + `TvBridgeRulesTest.kt`, `TvImeRulesTest.kt`.
    * `com.example.piliplus.tv.exo`: `TvExoAudio.kt`, `TvExoCodecProbe.kt`, `TvExoEngine.kt`, `TvExoFrameWatch.kt`, `TvExoLoadControl.kt`, `TvExoPlayer.kt`, `TvExoRules.kt`, `TvExoSurfaceHost.kt` + `TvExoAudioTest.kt`, `TvExoFrameWatchTest.kt`, `TvExoLayerPlaceTest.kt`, `TvExoRulesTest.kt`.
    * `com.example.piliplus.tv.ripper`: `TvLiveAccel.kt`, `TvRipperAuto.kt`, `TvRipperBridge.kt`, `TvRipperHosts.kt`, `TvRipperLive.kt`, `TvRipperPace.kt`, `TvRipperProxy.kt` + `TvLiveAccelTest.kt`, `TvRipperAutoTest.kt`, `TvRipperFixtures.kt`, `TvRipperHostsTest.kt`, `TvRipperLiveTest.kt`, `TvRipperPaceTest.kt`, `TvRipperProxyTest.kt`.
  * Updated hardcoded Kotlin paths: all 9 paths in `test/tv_exo_player_test.dart`; patch headers (and `TvNetBench.kt` package/imports in `bench.patch`) in `tool/tv_m18/{no_opener,start_trace,bench}.patch`.
  * Updated live docs: `AGENTS.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/REVIEW.md`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, and `docs/tv/PROGRESS.md` (paths and `531` Dart / `167` Kotlin counts).
* **Newly logged bug (2026-12-22, `PLAN.md` Not Scheduled)**: clicking a link to another video in comments delays a few seconds and shows toast `Wi-Fi网络异常 ... corrupted Huffman code` (`AccountManager.dioError` on `DioExceptionType.unknown` via upstream `Request` / `Http2Adapter` / `RetryInterceptor` / `gzip`+`brotli` decoder), while the new video still opens and plays cleanly on ExoPlayer + Kotlin ripper.
* **Verification**:
  * `./tool/tv_patch.sh status`: 39/39 `[APPLIED]`.
  * `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`: exit 0.
  * `flutter analyze --no-pub --no-fatal-infos` (exact `tv-checks.yml` list, 36 items): 0 errors, 0 warnings, 2 pre-existing infos in `lib/utils/update.dart`.
  * `flutter test --no-pub` (exact `tv-checks.yml` list): `531/531` passed.
  * `JAVA_HOME=.../openjdk@25/... ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug`: `167/167` passed across 12 XML files (`tv`: 2 files / 3 tests; `tv.exo`: 4 files / 51 tests; `tv.ripper`: 6 files / 113 tests; `TvRipperFixtures` loaded fixtures cleanly; 0 failed, 0 errors, 0 skipped).
  * `git apply --check`: `no_opener.patch` OK, `start_trace.patch` OK, `bench.patch` Kotlin hunks (`--include='android/*'`) OK (its upstream `lib/plugin/pl_player/controller.dart` hunk drifted in `M25`, outside `M26.2`).
* **Next**: Run `<physical-tv>` smoke check for `M26.2` (cold launch, `TvBridge` / `TvExoPlayer` / `TvRipperBridge`, 1080p playback with `退出无痕模式` ON, `health.sh quick`, sleep TV), then merge. Next milestone follows the roadmap (`M22` waits on the user's research).
