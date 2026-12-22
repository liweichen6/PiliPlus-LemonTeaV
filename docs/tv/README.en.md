# PiliPlus-LemonTeaV: Decoupled TV Control Layer Documentation

[中文](./README.md) | English

This directory (`docs/tv/`) contains the architectural specification, milestone/task plan, execution log, and developer build/sync guide for **PiliPlus-LemonTeaV** (`PiliPlus TV`) — an Android TV & overseas-accelerated Bilibili client built on top of [`bggRGjQaUbCoE/PiliPlus`](https://github.com/bggRGjQaUbCoE/PiliPlus), with the thread ripper from [`lemonteaau/PiliPlus`](https://github.com/lemonteaau/PiliPlus).

---

## 1. Design Goals

1. **Near-Zero Upstream Merge Conflicts**: Keep upstream modifications to an absolute minimum (since M17, about 16 upstream Dart files in `lib/` carry small hooks, about 110 lines in all) so manual merges from `bggRGjQaUbCoE/PiliPlus` stay clean with minimal conflict resolution.
2. **10-Foot D-Pad First Experience**: Provide spatial 2D directional focus traversal (`TvFocusTraversalPolicy`), zero-rebuild focus ring rendering (`ValueNotifier<Rect?>` + `RepaintBoundary` + `CustomPaint`), automatic scroll-into-view (`cacheExtent` pre-rendering), kept-alive offscreen `PageView`/`TabBarView` focus isolation, multi-layer `MiniScaffold` inline sheet focus isolation & LIFO promotion/restoration (`评论详情` / `对话列表` / `选集` / `AI总结`), a unified focus-layer stack that moves D-pad focus into popup menus and overlay dialogs outside the `Navigator` (such as the `SmartDialog` update dialog), keeps the page behind them unreachable, and restores the trigger on close, pinned/floating sliver header dual-coordinate scrolling and D-pad exits, embedded comment action stepping, closed-loop escape from scrollable dialogs/popups/lists, and a dedicated 10-foot TV Player HUD (`TvPlayerHud`) with progressive virtual seek and Hold-Select `3.0x` temporary speed.
3. **Framework-Level Widget Adaptation (`patch.ps1` / `tool/tv_patch.sh`)**: Fix Flutter/Material D-pad limitations (`GestureDetector` lacking focus, `RadioGroup` trapping arrow keys, `InkResponse` missing keyboard activation for `onTapDown`/`onTapUp` hold-to-triple-like and coordinate menus, plus respecting `enabled && canRequestFocus` in directional mode) at the build-time patch layer rather than editing 40+ upstream business pages.
4. **Universal APK & Side-by-Side Coexistence**:
   - **Application ID**: `com.lemontea.piliplus.tv` (Launcher label: **`PiliPlus TV`**) — coexists side-by-side with official PiliPlus (`com.example.piliplus`) and LemonTea PiliPlus (`com.lemontea.piliplus`).
   - **Adaptive Runtime**: Automatically activates the TV control layer on Android TV / Leanback devices (`UI_MODE_TYPE_TELEVISION`, `FEATURE_LEANBACK`, or `--dart-define=PILI_FORCE_TV=true`) while behaving identically to upstream touch PiliPlus on phones and tablets.
   - **TV Defaults**: On every TV launch `TvPlatform` fills in TV-friendly preferences for keys that are **not set yet** (landscape layout, side rail, dark theme, `1.2x` text scale, 1080P60 default quality, ...) and never overwrites a value you chose. This includes **启用键盘控制** (`keyboardControl`): the player HUD and the split-screen Quick Strip hang off the player page's key handler, which upstream builds only while that switch is on, so turning it off on a TV removes the HUD and the Quick Strip. Keep it on.

---

## 2. Documentation Index

| Document | Purpose |
| :--- | :--- |
| [**README.en.md**](./README.en.md) ([中文](./README.md)) | Overview, package identity, upstream sync guide, local APK build guide, and CI/CD signing setup. |
| [**ARCHITECTURE.md**](./ARCHITECTURE.md) | Deep dive into the Three-Tier Decoupled TV Control Layer (`lib/tv/*`, `lib/scripts/tv_*.patch`, `TvBridge.kt`), optimization & hardening mechanisms (`F1`–`F9`, `M6`–`M10`), and 27 capability invariants (`C1`–`C23`, `C25`–`C28`; `C24` was the retired variant's). |
| [**4K_VARIANT.md**](./4K_VARIANT.md) | The video plane variant (retired 2026-11-19; its branch `variant/4k-passthrough` was deleted on 2026-11-28, and its last commit is tagged `archive/4k-passthrough`): what differs from `main`, its device check, how to build it, and how to bring it back if needed. |
| [**PLAYBACK_PARAMETERS.md**](./PLAYBACK_PARAMETERS.md) | ExoPlayer's (Media3's) buffer, retries and live start on TV, with its 4K60 numbers beside mpv's; and every mpv option tried on the video plane, with results, and which ones became settings. |
| [**M13_BASELINE.md**](./M13_BASELINE.md) | M13.0: how to time a D-pad step, the run list, the time budget, and the focus bug inventory. |
| [**M17_MEDIA3_STUDY.md**](./M17_MEDIA3_STUDY.md) | M17's study before its spike: what four PiliPlus forks do with Media3, which pieces to adapt and which to leave, and a TV checklist. |
| [**REVIEW.md**](./REVIEW.md) | **Comprehensive Android TV Layer Code & Architecture Review**: file-by-file engineering audit, technical observations (`R1`–`R41`), and upstream sync risk matrix. |
| [**PLAN.md**](./PLAN.md) | Complete implementation, optimization, and remediation roadmap across **Phase 1–3 → Milestone → Epic → Task**, with verification criteria and privacy rules. |
| [**PROGRESS.md**](./PROGRESS.md) | Task-by-task execution log, commit hashes, before/after performance benchmarks, and dual-device verification results. |
| [**rearchitecture/**](./rearchitecture/REARCHITECTURE.md) | An architecture review and three ways forward (2026-11-14). Parked by the user since 2026-11-15; not in the plan's order. |
| [**../thread-ripper.md**](../thread-ripper.md) | The thread ripper (BTR) in this app: how video downloads are split across connections and CDN nodes. |

---

## 3. Upstream Sync Guide (`bggRGjQaUbCoE/PiliPlus`)

> Upstream was `lemonteaau/PiliPlus` until 2026-11-29, when the user chose `bggRGjQaUbCoE/PiliPlus` (`PLAN.md`, `M19.2`). The thread ripper that lemonteaau added (`lib/services/thread_ripper/`, its settings and tests) is this fork's own code since, and lemonteaau's own sync workflow (`sync-upstream-build.yml`) is gone. Upstream's build workflows (`build.yml` and the platform ones) stay **disabled** in this repository's Actions settings. The fork's `tv-sync-build.yml` and `tv-variant-build.yml` workflows were deleted in `M25.5` (2026-12-21, Option (a)); no workflow pushes to `main`.

### 1. Manual Upstream Sync via CLI (Pull Request)
Upstream updates are merged by hand on a feature branch and landed through a pull request (never push directly to `main`):

```bash
# 1. Add upstream remote (one-time setup) and fetch latest upstream/main
git remote add upstream https://github.com/bggRGjQaUbCoE/PiliPlus.git 2>/dev/null || true
git fetch upstream main

# 2. Branch from origin/main and enable the 'ours' merge driver
#    (keeps fork README.md / README.en.md per .gitattributes)
git switch -c claude/tv-sync-upstream origin/main
git config merge.ours.driver true
git merge --no-edit upstream/main

# 3. Resolve any conflicts while keeping:
#    - EnableImpeller=true in AndroidManifest.xml (upstream ships false)
#    - Small hooks into lib/tv/ and lib/services/thread_ripper/
#    - SDK/material_ui patches in sync across lib/scripts/patch.ps1 and tool/tv_patch.sh
#    (On the dedicated Mac, SDK patches stay applied unless the Flutter version changes;
#    on a shared machine, revert before switching SDKs and re-apply after.)
./tool/tv_patch.sh apply   # or status

# 4. Run checks (copy file lists from .github/workflows/tv-checks.yml)
./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml
# flutter analyze --no-pub --no-fatal-infos ...
# flutter test --no-pub ...
# (cd android && ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug)
./tool/privacy_check.sh --range origin/main

# 5. Push the branch and open a pull request; merge with --merge once
#    "TV analyze and tests" is green (preserves upstream lineage).
git push -u origin claude/tv-sync-upstream
```

### 2. Manual Release (`tv-release.yml`)
[`.github/workflows/tv-release.yml`](../../.github/workflows/tv-release.yml) (**Release PiliPlus TV**) releases `main` as it is. It runs only by hand: GitHub → **Actions** → **Release PiliPlus TV** → **Run workflow** on `main`, or:

```bash
gh workflow run tv-release.yml --ref main
```

It resolves `main`'s head and computes `v<pubspec version>-fork.<commit count>` (the same numbers the app shows), refuses to run on any other branch or if a release with that tag already exists, and runs the TV checks and the signed split-ABI APK build in parallel. Only after both pass does it create the tag and publish the release; an `untag` safety net deletes the tag if publishing fails or is cancelled. Concurrency group `tv-release` serializes manual runs.

### 3. TV Checks (`tv-checks.yml`)
[`.github/workflows/tv-checks.yml`](../../.github/workflows/tv-checks.yml) is required on every pull request into `main` (ruleset `main: PR and TV checks`) and is called by `tv-release.yml` before every release:
1. Checks `tool/agents_sync.sh --check` and `tool/privacy_check.sh` (docs-only PRs take the fast path and stop here).
2. Applies all patches with `lib/scripts/patch.ps1 android` (a patch that no longer applies after a Flutter bump fails here).
3. Runs `flutter analyze --no-pub --no-fatal-infos` on `lib/tv`, the upstream files that hook into it and the TV tests (the workflow's "Analyze TV code" step has the current list; errors and warnings fail, infos don't).
4. Checks `tool/tv_upstream_hooks.sh` so every changed upstream Dart file is on the analyze list.
5. Runs `flutter test --no-pub` on the TV tests listed in its "Run TV tests" step, then runs the Kotlin JVM unit tests (`:app:testDebugUnitTest`).

---

## 4. Building Release APKs Locally

### Prerequisites
- **Flutter SDK**: Matching the version pinned in [`pubspec.yaml`](../../pubspec.yaml) (`3.50.3` stable, Dart `>=3.14.0`).
- **Java 21** & **Android SDK** (`compileSdk = 37`).
- **Patch Helper**: [`./tool/tv_patch.sh`](../../tool/tv_patch.sh) (macOS/Linux bash equivalent of [`lib/scripts/patch.ps1`](../../lib/scripts/patch.ps1)).

### Step-by-Step Build Commands

```bash
# 1. Apply all 39 Flutter SDK and pub-cache material_ui patches
./tool/tv_patch.sh apply

# 2. Verify patch status (all 39 patches should report [APPLIED])
./tool/tv_patch.sh status

# 3. Compute build metadata (matches CI's lib/scripts/build.ps1)
VERSION_CODE=$(git rev-list --count HEAD)
COMMIT_HASH=$(git rev-parse HEAD)
BUILD_TIME=$(date +%s)
VERSION_NAME=$(awk '/^version:/ {sub(/\+.*/, "", $2); print $2}' pubspec.yaml)

# 4. Build split-per-ABI release APKs
flutter build apk --release --split-per-abi \
  --build-number="$VERSION_CODE" \
  --dart-define="pili.name=${VERSION_NAME}.lemontea" \
  --dart-define="pili.code=${VERSION_CODE}" \
  --dart-define="pili.hash=${COMMIT_HASH}" \
  --dart-define="pili.time=${BUILD_TIME}" \
  --no-pub

# 5. Always revert patches after building so your Flutter SDK & repo stay clean
./tool/tv_patch.sh revert
```

### Output APK Files
Built APKs are written to `build/app/outputs/flutter-apk/`:

| File | Architecture | Target Devices |
| :--- | :--- | :--- |
| `app-arm64-v8a-release.apk` | 64-bit ARM (`arm64-v8a`) | Modern 64-bit Android TVs, TV boxes (e.g. Shield TV, Chromecast 4K), and Android phones/tablets |
| `app-armeabi-v7a-release.apk` | 32-bit ARM (`armeabi-v7a`) | Most physical smart TVs, projectors, and 32-bit TV sticks/boxes |
| `app-x86_64-release.apk` | 64-bit x86 (`x86_64`) | Android TV / Android emulators on x86_64 hosts |

> **Tip (Forcing TV Mode on a Touchscreen Device / Emulator)**:
> Pass `--dart-define=PILI_FORCE_TV=true` during `flutter run` or `flutter build apk` to force the TV control layer on a device that reports a touchscreen.

> **Tip (Debugging Playback on a TV)**:
> `tool/tv_m12/` holds the tools from M12's crash-debug track. `run.sh` runs one test over adb and records logcat, the kernel log and a sampler on the development machine, so they survive a kernel panic; `probe_app.sh` installs a small test app that plays a local file on a `SurfaceView` or a `TextureView`; `postpanic.sh` collects the evidence after a panic. They read `ANDROID_SERIAL`, `M12_MEDIA` and `M12_RUNS` from the environment. Some runs can shut the TV down: see [`M12_CRASH_DEBUG.md`](./M12_CRASH_DEBUG.md).
>
> `tool/tv_m13/` holds M13.0's D-pad timing tools. `logging.patch` adds per-step timing to a `-Pdev` build and is never committed applied, `run.sh` replays D-pad keys on the current screen, and `steps.py` sums up the results. See [`M13_BASELINE.md`](./M13_BASELINE.md).

> **Tip (Listing a TV's Decoders)**:
> `./tool/tv_codecs.sh` prints, over adb, every video decoder that `MediaCodecList` reports on the device (the list the app actually sees): the sizes, frame rates, performance points and profile/level pairs each one claims. No app install or root is needed; pass `all` to include audio decoders, and set `ANDROID_SERIAL` to pick the device.

---

## 5. APK Signing & GitHub Actions Secrets

### GitHub CI Signing Secrets
To allow in-place app updates (`Update.checkUpdate`) without signature conflicts, configure these **4 repository secrets** in **GitHub → Settings → Secrets and variables → Actions**:

| Secret Name | Description |
| :--- | :--- |
| `SIGN_KEYSTORE_BASE64` | Base64-encoded `.jks` keystore file (`base64 -i key.jks \| tr -d '\n'`) |
| `KEYSTORE_PASSWORD` | Password for the keystore |
| `KEY_ALIAS` | Key alias inside the keystore |
| `KEY_PASSWORD` | Password for the key alias |

[`tv-release.yml`](../../.github/workflows/tv-release.yml) validates that all 4 secrets are non-empty before building so a release is never accidentally published with a temporary debug signature.

### Local Signing (`android/key.properties`)
- If `android/key.properties` and `android/app/key.jks` exist locally (both are git-ignored via [`android/.gitignore`](../../android/.gitignore)), Gradle signs release APKs with your release key:
  ```properties
  storeFile=key.jks
  storePassword=<your-keystore-password>
  keyAlias=<your-key-alias>
  keyPassword=<your-key-password>
  ```
- If `android/key.properties` is not present locally, [`android/app/build.gradle.kts`](../../android/app/build.gradle.kts) automatically falls back to `signingConfigs["debug"]` (`~/.android/debug.keystore`) so local builds work out of the box.
