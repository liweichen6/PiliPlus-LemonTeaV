# PiliPlus-LemonTeaV：开发、构建与发布文档

中文 | [English](./README.en.md)

本文件面向构建者与贡献者，说明 **PiliPlus-LemonTeaV**（`PiliPlus TV`）的运行时结构、上游同步、CI 检查、本地构建、签名与诊断工具。产品功能介绍见根目录 [`README.md`](../../README.md)。

---

## 1. 架构与运行时总览

- **平台与播放器选择**：
  - **10 英尺大屏 UI**：由 `TvPlatform.isTv`（`UI_MODE_TYPE_TELEVISION`、`FEATURE_LEANBACK` 或 `--dart-define=PILI_FORCE_TV=true`）启用，包含空间方向键焦点引擎、播放器 HUD、按需输入法门禁与非破坏性电视默认值（请保持「启用键盘控制」开启）。
  - **Android 手机与平板**：保持上游触控 UI；视频与直播由 `TvExoChoice` 选择内核，默认使用 Media3 ExoPlayer，可在 `设置 → 音视频设置 → 播放器内核` 切回 mpv。iOS 与桌面端使用 mpv。
- **渲染后端**：Android 启用 Impeller on Vulkan（`AndroidManifest.xml` 中 `EnableImpeller=true`，上游默认为 `false`，合并时务必保留）。
- **Media3 ExoPlayer 与原生线程撕裂者**：
  - ExoPlayer 通过 `SurfaceView` 绘制在透明 Flutter 界面之下的视频层；Kotlin 桥接位于 `android/app/src/main/kotlin/com/example/piliplus/tv/exo/`，已按职责拆分为 15 个文件：`TvExoPlayer.kt`、`TvExoEngine.kt`、`TvExoSurfaceHost.kt`、`TvExoSurfaceState.kt`、`TvExoCodecProbe.kt`、`TvExoAudio.kt`、`TvExoFrameWatch.kt`、`TvExoHeapLog.kt`、`TvExoLoadControl.kt`、`TvExoNotes.kt`、`TvExoOutputs.kt`、`TvExoRules.kt`、`TvExoSeekRetry.kt`、`TvExoShot.kt` 与 `TvExoShotHdr.kt`。动态截图的 MP4 与动态照片封装在旁边的 `tv/clip/`。
  - 线程撕裂者（BTR）在 Android 上统一为共享 Kotlin 回环服务（`tv/ripper/TvRipper*.kt`、`TvRipperLive.kt`、`TvLiveAccel.kt`），同时服务 ExoPlayer 与 mpv 的点播与 HLS fMP4 直播间；非 Android 平台直连播放。
- **框架补丁层**：通过构建期脚本维护 **39 个** Flutter SDK 与 `material_ui` 补丁（含 4 个 TV 焦点/按键补丁：`tv_gesture_detector.patch`、`tv_radio_group.patch`、`tv_ink_well.patch`、`material/tv_ink_well.patch`）。
- **唯一真源链接**：
  - 改动过的上游 Dart 文件分类与归属表：[`ARCHITECTURE.md`](./ARCHITECTURE.md) §1.2
  - 29 项 TV / ExoPlayer 能力不变量（`C1`–`C23`、`C25`–`C30`）：[`ARCHITECTURE.md`](./ARCHITECTURE.md) §3
  - CI 分析与测试命令：[`.github/workflows/tv-checks.yml`](../../.github/workflows/tv-checks.yml)

---

## 2. 文档导航

完整文档清单（含活跃文档与归档文件）见唯一索引：[`INDEX.md`](./INDEX.md)。常用活跃入口：

- [`ARCHITECTURE.md`](./ARCHITECTURE.md) — 架构总览、上游钩子归属表（§1.2）与不变量（§3）
- [`DEV_NOTES.md`](./DEV_NOTES.md) — 构建、测试、Kotlin、Git、PR 与发布注意事项
- [`DEVICES.md`](./DEVICES.md) — 电视与手机真机调试规则、守护脚本与结束步骤
- [`PLAN.md`](./PLAN.md) — 路线图、未排期想法与活跃里程碑
- [`../thread-ripper.md`](../thread-ripper.md) — Kotlin 共享线程撕裂者与直播加速说明

---

## 3. 上游同步指南（`bggRGjQaUbCoE/PiliPlus`）

> 本仓库自 2026-11-29 起跟进 `bggRGjQaUbCoE/PiliPlus`。所有上游构建工作流（`build.yml` 等）在 Actions 中保持禁用；`tv-sync-build.yml` 与 `tv-variant-build.yml` 已在 `M25.5`（2026-12-21）删除，没有任何工作流会自动推送 `main`。

### 1. 通过命令行手动同步上游（Pull Request）

```bash
# 1. 添加上游远程（首次执行）并拉取最新 upstream/main
git remote add upstream https://github.com/bggRGjQaUbCoE/PiliPlus.git 2>/dev/null || true
git fetch upstream main

# 2. 从 origin/main 建分支并启用 'ours' 合并驱动（保留根目录 README.md / README.en.md）
git switch -c claude/tv-sync-upstream origin/main
git config merge.ours.driver true
git merge --no-edit upstream/main

# 3. 冲突处理要点：
#    - AndroidManifest.xml 保留 EnableImpeller=true
#    - 保持上游文件里的 lib/tv/ 与 lib/services/thread_ripper/ 极简钩子
#    - 同步更新 lib/scripts/patch.ps1 与 tool/tv_patch.sh 的补丁列表
./tool/tv_patch.sh status   # 如有缺失则执行 ./tool/tv_patch.sh apply

# 4. 本地门禁检查（命令以 .github/workflows/tv-checks.yml 为准）
./tool/privacy_check.sh --range origin/main
# 以及下方第 4 节的 flutter analyze / flutter test / gradlew testDebugUnitTest

# 5. 推送并发起 PR；待 “TV analyze and tests” 变绿后使用 merge commit 合入
git push -u origin claude/tv-sync-upstream
```

### 2. 手动发布（`tv-release.yml`）

[`.github/workflows/tv-release.yml`](../../.github/workflows/tv-release.yml)（**Release PiliPlus TV**）只能手动触发，基于 `main` 发布：

```bash
gh workflow run tv-release.yml --ref main
```

工作流锁定触发时 `main` 的提交，即便排队期间又有合并，也会使用原提交计算 `v<pubspec 版本>-fork.<提交计数>`，拒绝非 `main` 分支或重复标签；并行执行 TV 检查与签名分架构 APK 构建，**两者全部通过后**才创建标签并发布 Release（失败或取消时由 `untag` 步骤清理未发布标签）。

### 3. CI 检查（`tv-checks.yml` 与 `tv-pr-privacy.yml`）

- [`.github/workflows/tv-checks.yml`](../../.github/workflows/tv-checks.yml) 是 `main` 的必需检查（规则集 `main: PR and TV checks`）：
  1. PR 上仅运行快速仓库卫生检查（约 10 秒）：`tool/agents_sync.sh --check` 与 `tool/privacy_check.sh`。代码与测试 PR 合并前须在本地通过 `/tv-checks`（`AGENTS.md` 规则 3）。
  2. 发布（`tv-release.yml`）与手动触发（`workflow_dispatch`）并行运行两个完整的 Linux 洁净室检查任务：`tv-checks`（先由 `lib/scripts/patch.ps1 android` 应用全部补丁，再对整个 `lib` 与 `test` 执行 `flutter analyze --no-pub --no-fatal-infos`，其中 error/warning 失败、info 不失败，随后对 `test/` 下所有 `*_test.dart` 执行 `flutter test --no-pub`，两个因上游自身代码而失败的测试除外）与 `tv-kotlin-tests`（Kotlin JVM 单元测试 `:app:testDebugUnitTest`）。
- [`.github/workflows/tv-pr-privacy.yml`](../../.github/workflows/tv-pr-privacy.yml) 在 PR 标题或正文被编辑时执行隐私检查。

---

## 4. 本地构建、检查与诊断工具

### 环境要求

- **Flutter `3.50.3` stable**（锁定于 [`pubspec.yaml`](../../pubspec.yaml) 与 [`.fvmrc`](../../.fvmrc)），**Dart `>=3.14.0`**
- **Java 21**（Gradle `9.5.0` 要求 JDK ≤ 25；macOS 上若默认是 OpenJDK 27，请将 `JAVA_HOME` 指向 JDK 21–25）
- **Android SDK**（`compileSdk = 37`）
- **补丁脚本**：[`./tool/tv_patch.sh`](../../tool/tv_patch.sh)（与 CI 的 [`lib/scripts/patch.ps1`](../../lib/scripts/patch.ps1) 对等）

> **补丁使用规范**：在只用于本仓库的专用 SDK 环境上，补丁保持应用（执行前用 `./tool/tv_patch.sh status` 校验，拉取新 `material_ui` 后重新 `apply`）；若与其他 Flutter 项目共用同一 SDK，在构建/检查结束后再执行 `./tool/tv_patch.sh revert`。

### 分架构 Release APK 构建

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

产物位于 `build/app/outputs/flutter-apk/`：

| 文件名 | CPU 架构 | 适用设备 |
| :--- | :--- | :--- |
| `app-arm64-v8a-release.apk` | 64 位 ARM (`arm64-v8a`) | 新款 64 位电视、盒子与绝大多数 Android 手机 / 平板 |
| `app-armeabi-v7a-release.apk` | 32 位 ARM (`armeabi-v7a`) | 大多数 32 位智能电视与投影仪 |
| `app-x86_64-release.apk` | 64 位 x86 (`x86_64`) | x86_64 Android TV / 手机模拟器 |

### Dev 测试构建（`-Pdev`）

安装名 `PiliPlus TV dev`（`com.lemontea.piliplus.tv.dev`），可与正式版并存，冷启动默认启用**仅内存无痕模式**（不改动账户云端设置，会话内仍可点击退出以获取登录态画质）：

```bash
ORG_GRADLE_PROJECT_dev=true flutter build apk --release --target-platform android-arm     # 32 位电视
ORG_GRADLE_PROJECT_dev=true flutter build apk --release --target-platform android-arm64   # 64 位手机/平板
```

在触控手机或模拟器上强制启用 10 英尺 TV 模式：附加 `--dart-define=PILI_FORCE_TV=true`。

### 本地检查命令（与 CI 一致）

与 [`.github/workflows/tv-checks.yml`](../../.github/workflows/tv-checks.yml) 相同：

```bash
./tool/tv_patch.sh status
flutter analyze --no-pub --no-fatal-infos lib test
# flutter test --no-pub <tv-checks.yml 中 “Run Dart tests” 的命令>
flutter build apk --config-only   # 首次在干净检出生成 Gradle wrapper 与 local.properties
cd android && ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug
```

### `tool/` 诊断与维护脚本

| 路径 | 用途 |
| :--- | :--- |
| `tool/tv_codecs.sh` | 通过 adb 列出设备 `MediaCodecList` 报告的视频（或 `all` 音视频）解码器能力 |
| `tool/tv_m17/` | ExoPlayer 守护与测量脚本（`run.sh`、`report.sh`、`health.sh`、`layer.py`、`cadence.py`） |
| `tool/tv_m18/` | 起播/拖动跟踪补丁（`start_trace.patch`、`no_opener.patch`；切勿提交已应用补丁） |
| `tool/tv_m20/phone_facts.sh` | 采集 Android 手机/平板的显示、HDR 与解码器特征 |
| `tool/tv_m13/` | D-pad 每步耗时探针（`logging.patch`、`run.sh`、`steps.py`；详见 [`archive/M13_BASELINE.md`](./archive/M13_BASELINE.md)） |
| `tool/tv_m12/` | M12 崩溃调试取证工具（内核日志采样与独立探测应用；详见 [`archive/M12_CRASH_DEBUG.md`](./archive/M12_CRASH_DEBUG.md)） |
| `tool/privacy_check.sh` | 检查代码、提交、范围 diff 或 PR 文本是否含隐私信息 |
| `tool/agents_sync.sh` | 将 `.agents/agents/` 同步到 `.claude/agents/`（支持 `--check`） |

---

## 5. APK 签名与 GitHub Actions 密钥配置

### GitHub CI 签名 Secrets

为保证应用内更新（`Update.checkUpdate`）可原地覆盖安装，请在 **GitHub → Settings → Secrets and variables → Actions** 配置以下 **4 个 Secrets**：

| Secret 名称 | 说明 |
| :--- | :--- |
| `SIGN_KEYSTORE_BASE64` | `.jks` 签名证书文件的 Base64 编码字符串（`base64 -i key.jks \| tr -d '\n'`） |
| `KEYSTORE_PASSWORD` | 证书库密码（`storePassword`） |
| `KEY_ALIAS` | 密钥别名（`keyAlias`） |
| `KEY_PASSWORD` | 密钥密码（`keyPassword`） |

[`tv-release.yml`](../../.github/workflows/tv-release.yml) 在构建前会校验这 4 个 Secret 均非空，避免误发布 debug 签名包。

### 本地签名配置（`android/key.properties`）

- 当本地存在 `android/key.properties` 与 `android/app/key.jks`（均被 [`android/.gitignore`](../../android/.gitignore) 忽略）时，Gradle 自动使用正式签名：
  ```properties
  storeFile=key.jks
  storePassword=<你的证书库密码>
  keyAlias=<你的密钥别名>
  keyPassword=<你的密钥密码>
  ```
- 若不存在 `android/key.properties`，[`android/app/build.gradle.kts`](../../android/app/build.gradle.kts) 自动回退到 `signingConfigs["debug"]`，便于本地编译与 `-Pdev` 安装。
