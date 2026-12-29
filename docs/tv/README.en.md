# PiliPlus-LemonTeaV: Contributor, Build & Release Guide

[中文](./README.md) | English

This guide is for builders and contributors working on **PiliPlus-LemonTeaV** (`PiliPlus TV`). For end-user features and downloads, see the root [`README.en.md`](../../README.en.md).

---

## 1. Architecture & Runtime Overview

- **Platform & Player Selection**:
  - **10-Foot TV UI**: Activated by `TvPlatform.isTv` (`UI_MODE_TYPE_TELEVISION`, `FEATURE_LEANBACK`, or `--dart-define=PILI_FORCE_TV=true`), providing the spatial D-pad focus engine, player HUD, on-demand IME gate, and non-destructive TV defaults (keep `启用键盘控制` enabled).
  - **Android Phones & Tablets**: Keep upstream's touch UI. `TvExoChoice` selects the playback engine for videos and live rooms — Media3 ExoPlayer by default, or mpv via `设置 → 音视频设置 → 播放器内核`. iOS and desktop use mpv.
- **Renderer**: Impeller on Vulkan (`EnableImpeller=true` in `AndroidManifest.xml`; upstream ships `false`, so preserve `true` across merges).
- **Media3 ExoPlayer & Shared Kotlin BTR Service**:
  - ExoPlayer renders to a `SurfaceView` beneath a transparent Flutter surface. The Kotlin bridge lives in `android/app/src/main/kotlin/com/example/piliplus/tv/exo/` and is split by concern into 15 files: `TvExoPlayer.kt`, `TvExoEngine.kt`, `TvExoSurfaceHost.kt`, `TvExoSurfaceState.kt`, `TvExoCodecProbe.kt`, `TvExoAudio.kt`, `TvExoFrameWatch.kt`, `TvExoHeapLog.kt`, `TvExoLoadControl.kt`, `TvExoNotes.kt`, `TvExoOutputs.kt`, `TvExoRules.kt`, `TvExoSeekRetry.kt`, `TvExoShot.kt`, and `TvExoShotHdr.kt`. The MP4 and Motion Photo packing of 动态截图 live in `tv/clip/` beside it.
  - On Android, the thread ripper runs as one shared Kotlin loopback service (`tv/ripper/TvRipper*.kt`, `TvRipperLive.kt`, `TvLiveAccel.kt`) serving both ExoPlayer and mpv for VOD and HLS fMP4 live rooms; non-Android platforms play direct.
- **Build-Time Patches**: **39** Flutter SDK and `material_ui` patches (including 4 fork TV patches: `tv_gesture_detector.patch`, `tv_radio_group.patch`, `tv_ink_well.patch`, and `material/tv_ink_well.patch`).
- **Single Sources of Truth**:
  - Upstream-file diff table & ownership: [`ARCHITECTURE.md`](./ARCHITECTURE.md) §1.2
  - 29 capability invariants (`C1`–`C23`, `C25`–`C30`): [`ARCHITECTURE.md`](./ARCHITECTURE.md) §3
  - CI analyze and test commands: [`.github/workflows/tv-checks.yml`](../../.github/workflows/tv-checks.yml)

---

## 2. Documentation Map

The full live and archived inventory lives in one place: [`INDEX.md`](./INDEX.md). Core live entry points:

- [`ARCHITECTURE.md`](./ARCHITECTURE.md) — runtime design, upstream-hook table (§1.2), and invariants (§3)
- [`DEV_NOTES.md`](./DEV_NOTES.md) — SDK/patch, Dart test, Kotlin, git, PR, and release notes
- [`DEVICES.md`](./DEVICES.md) — TV and phone testing rules, guards, quirks, and cleanup steps
- [`PLAN.md`](./PLAN.md) — roadmap, unscheduled ideas, and open milestones
- [`../thread-ripper.md`](../thread-ripper.md) — shared Kotlin thread ripper and live acceleration reference

---

## 3. Upstream Sync, CI & Manual Releases

> This repository tracks `bggRGjQaUbCoE/PiliPlus` since 2026-11-29. Upstream workflows (`build.yml`, etc.) remain disabled in Actions; `tv-sync-build.yml` and `tv-variant-build.yml` were deleted in `M25.5` (2026-12-21). No workflow pushes to `main`.

### 1. Manual Upstream Sync via CLI (Pull Request)

```bash
# 1. Add upstream remote (once) and fetch latest upstream/main
git remote add upstream https://github.com/bggRGjQaUbCoE/PiliPlus.git 2>/dev/null || true
git fetch upstream main

# 2. Branch from origin/main and enable the 'ours' driver (keeps root README.md / README.en.md)
git switch -c claude/tv-sync-upstream origin/main
git config merge.ours.driver true
git merge --no-edit upstream/main

# 3. Resolve conflicts while preserving:
#    - EnableImpeller=true in AndroidManifest.xml
#    - Minimal hooks into lib/tv/ and lib/services/thread_ripper/
#    - Parity between lib/scripts/patch.ps1 and tool/tv_patch.sh
./tool/tv_patch.sh status   # run ./tool/tv_patch.sh apply if any patch is missing

# 4. Run local checks (the commands live in .github/workflows/tv-checks.yml)
./tool/privacy_check.sh --range origin/main
# Plus flutter analyze / flutter test / gradlew testDebugUnitTest from §4 below

# 5. Push and open a PR; merge with a merge commit once "TV analyze and tests" is green
git push -u origin claude/tv-sync-upstream
```

### 2. Manual Release (`tv-release.yml`)

[`.github/workflows/tv-release.yml`](../../.github/workflows/tv-release.yml) (**Release PiliPlus TV**) runs only by hand from `main`:

```bash
gh workflow run tv-release.yml --ref main
```

It pins the commit on `main` at dispatch, even if another merge lands while the run queues. It computes `v<pubspec version>-fork.<commit count>`, rejects non-`main` refs or duplicate tags, runs TV checks and the signed split-ABI build in parallel, and creates the tag and publishes only after both pass (an `untag` safety net deletes an unpublished tag on failure or cancellation).

### 3. CI Checks (`tv-checks.yml` & `tv-pr-privacy.yml`)

- [`.github/workflows/tv-checks.yml`](../../.github/workflows/tv-checks.yml) is required on PRs into `main` (ruleset `main: PR and TV checks`):
  1. On `pull_request`, runs only fast repo hygiene checks (~10 s): `tool/agents_sync.sh --check` and `tool/privacy_check.sh`. Code and test PRs must pass local `/tv-checks` before merging (`AGENTS.md` rule 3).
  2. On releases (`tv-release.yml`) and manual `workflow_dispatch`, runs the full clean-room Linux suite in two parallel jobs: `tv-checks` (`lib/scripts/patch.ps1 android` applies all SDK and `material_ui` patches, `flutter analyze --no-pub --no-fatal-infos` checks all of `lib` and `test` where errors and warnings fail and infos don't, and `flutter test --no-pub` runs every `*_test.dart` under `test/` except two that fail in upstream's own code) and `tv-kotlin-tests` (Kotlin JVM unit tests, `:app:testDebugUnitTest`).
- [`.github/workflows/tv-pr-privacy.yml`](../../.github/workflows/tv-pr-privacy.yml) checks PR titles and descriptions when edited.

---

## 4. Local Builds (Release & Dev), Checks & Diagnostic Tools

### Prerequisites

- **Flutter `3.50.3` stable** (pinned in [`pubspec.yaml`](../../pubspec.yaml) and [`.fvmrc`](../../.fvmrc)), **Dart `>=3.14.0`**
- **Java 21** (Gradle `9.5.0` requires JDK ≤ 25; on macOS if default Java is OpenJDK 27, set `JAVA_HOME` to JDK 21–25)
- **Android SDK** (`compileSdk = 37`)
- **Patch script**: [`./tool/tv_patch.sh`](../../tool/tv_patch.sh) (bash equivalent of [`lib/scripts/patch.ps1`](../../lib/scripts/patch.ps1))

> **Patch discipline**: On a dedicated SDK checkout used only by this repository, keep patches applied (check `./tool/tv_patch.sh status` and re-apply after fetching a new `material_ui`). Revert with `./tool/tv_patch.sh revert` only on a machine whose Flutter SDK is shared with other projects.

### Split-ABI Release Build

```bash
./tool/tv_patch.sh status || ./tool/tv_patch.sh apply

VERSION_CODE=$(git rev-list --count HEAD)
COMMIT_HASH=$(git rev-parse HEAD)
BUILD_TIME=$(date +%s)
VERSION_NAME=$(awk '/^version:/ {sub(/\+.*/, "", $2); print $2}' pubspec.yaml)

flutter build apk --release --split-per-abi \
  --build-number="$VERSION_CODE" \
  --dart-define="pili.name=${VERSION_NAME}" \
  --dart-define="pili.code=${VERSION_CODE}" \
  --dart-define="pili.hash=${COMMIT_HASH}" \
  --dart-define="pili.time=${BUILD_TIME}" \
  --no-pub
```

Outputs are written to `build/app/outputs/flutter-apk/`:

| File | ABI | Target Devices |
| :--- | :--- | :--- |
| `app-arm64-v8a-release.apk` | 64-bit ARM (`arm64-v8a`) | Modern 64-bit Android TVs, boxes, and most Android phones/tablets |
| `app-armeabi-v7a-release.apk` | 32-bit ARM (`armeabi-v7a`) | Most 32-bit smart TVs and projectors |
| `app-x86_64-release.apk` | 64-bit x86 (`x86_64`) | x86_64 Android TV or mobile emulators |

### Dev Builds (`-Pdev`)

Installs side-by-side as `PiliPlus TV dev` (`com.lemontea.piliplus.tv.dev`) and defaults to **in-memory `无痕模式`** on cold launch (without touching Hive account storage, so toggling off in-session still works when signed-in live qualities are needed):

```bash
ORG_GRADLE_PROJECT_dev=true flutter build apk --release --target-platform android-arm     # 32-bit TV
ORG_GRADLE_PROJECT_dev=true flutter build apk --release --target-platform android-arm64   # 64-bit phone/tablet
```

Add `--dart-define=PILI_FORCE_TV=true` to force the 10-foot TV UI on a touchscreen device or emulator.

### Local Checks (Matching CI)

As in [`.github/workflows/tv-checks.yml`](../../.github/workflows/tv-checks.yml):

```bash
./tool/tv_patch.sh status
flutter analyze --no-pub --no-fatal-infos lib test
# flutter test --no-pub <the "Run Dart tests" command from tv-checks.yml>
flutter build apk --config-only   # writes Gradle wrapper & android/local.properties on fresh checkout
cd android && ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug
```

### `tool/` Diagnostic & Maintenance Map

| Path | Purpose |
| :--- | :--- |
| `tool/tv_codecs.sh` | Print device `MediaCodecList` video decoders over adb (pass `all` for audio too) |
| `tool/tv_m17/` | ExoPlayer guard & measurement scripts (`run.sh`, `report.sh`, `health.sh`, `layer.py`, `cadence.py`) |
| `tool/tv_m18/` | Trace patches (`start_trace.patch`, `no_opener.patch`; never commit applied) |
| `tool/tv_m20/phone_facts.sh` | Collect display, HDR, and decoder capabilities on Android phones/tablets |
| `tool/tv_m13/` | D-pad per-step timing probe (`logging.patch`, `run.sh`, `steps.py`; see [`archive/M13_BASELINE.md`](./archive/M13_BASELINE.md)) |
| `tool/tv_m12/` | M12 crash-debug capture tools (see [`archive/M12_CRASH_DEBUG.md`](./archive/M12_CRASH_DEBUG.md)) |
| `tool/privacy_check.sh` | Privacy check for code, commits, ranges, and PR text |
| `tool/agents_sync.sh` | Sync `.agents/agents/` into `.claude/agents/` (`--check` in CI) |

---

## 5. APK Signing & GitHub Actions Secrets

### GitHub CI Signing Secrets

To allow in-place updates (`Update.checkUpdate`) without signature conflicts, configure these **4 secrets** in **GitHub → Settings → Secrets and variables → Actions**:

| Secret Name | Description |
| :--- | :--- |
| `SIGN_KEYSTORE_BASE64` | Base64-encoded `.jks` keystore file (`base64 -i key.jks \| tr -d '\n'`) |
| `KEYSTORE_PASSWORD` | Keystore password (`storePassword`) |
| `KEY_ALIAS` | Key alias (`keyAlias`) |
| `KEY_PASSWORD` | Key password (`keyPassword`) |

[`tv-release.yml`](../../.github/workflows/tv-release.yml) verifies all 4 secrets are non-empty before building so a release is never accidentally published with a debug signature.

### Local Signing (`android/key.properties`)

- When `android/key.properties` and `android/app/key.jks` exist locally (both gitignored via [`android/.gitignore`](../../android/.gitignore)), Gradle signs release APKs with your release key:
  ```properties
  storeFile=key.jks
  storePassword=<your-keystore-password>
  keyAlias=<your-key-alias>
  keyPassword=<your-key-password>
  ```
- Without `android/key.properties`, [`android/app/build.gradle.kts`](../../android/app/build.gradle.kts) falls back to `signingConfigs["debug"]` so local builds work out of the box.
