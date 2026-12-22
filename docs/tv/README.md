# PiliPlus-LemonTeaV：三层解耦 TV 控制层开发文档

中文 | [English](./README.en.md)

本目录（`docs/tv/`）包含 **PiliPlus-LemonTeaV**（`PiliPlus TV`）的架构规范、里程碑规划、性能演进日志，以及上游同步与本地 APK 构建指南。本项目基于 [`bggRGjQaUbCoE/PiliPlus`](https://github.com/bggRGjQaUbCoE/PiliPlus)，并保留 [`lemonteaau/PiliPlus`](https://github.com/lemonteaau/PiliPlus) 的线程撕裂者，专为 **Android TV 大屏遥控器**与**海外多线程流畅播放**打造。

---

## 1. 核心设计目标

1. **近零上游合并冲突（Near-Zero Merge Conflicts）**：将上游业务代码改动压缩到极致（**M17 起，`lib/` 下约 16 个上游 Dart 文件带有少量挂载代码，合计约 110 行**），确保手动合并 `bggRGjQaUbCoE/PiliPlus` 时保持干净、冲突极少。
2. **原生级 10 英尺遥控器交互（D-Pad First Experience）**：提供 2D 空间方向键焦点寻路引擎（`TvFocusTraversalPolicy`）、零重建（Zero-Rebuild）独立重绘焦点高亮框（`ValueNotifier<Rect?>` + `RepaintBoundary` + `CustomPaint`）、离屏预渲染平滑滚动（`cacheExtent`）、保活离屏页面焦点隔离（`PageView`/`TabBarView`）、`MiniScaffold` 多层内嵌面板焦点隔离与自动晋升/还原（`评论详情` / `对话列表` / `选集` / `AI总结`）、弹窗菜单与 `SmartDialog` 覆盖层对话框（如「发现新版本」更新弹窗）的统一焦点层（打开时焦点进入、背后页面不可达、关闭后还原）、吸顶/浮动 Sliver 标题双坐标空间滚动与退出、嵌入式评论操作步进、弹窗/菜单/列表边界闭环跳出，以及支持长按确认键 `3.0x` 倍速与虚拟进度快进的 10 英尺电视播控 HUD（`TvPlayerHud`）。
3. **框架层补丁适配（`patch.ps1` / `tool/tv_patch.sh`）**：通过构建期补丁解决 Flutter/Material 在电视端的焦点限制（`GestureDetector` 不可聚焦、`RadioGroup` 吞噬上下方向键、`InkResponse` 缺少键盘长按三连/坐标菜单触发及 `NavigationMode.directional` 下忽略 `enabled && canRequestFocus` 的缺陷），无需侵入修改 40+ 个上游业务页面。
4. **通用安装包与多版本并存（Universal APK & Side-by-Side Coexistence）**：
   - **独立包名**：`com.lemontea.piliplus.tv`（桌面名称：**`PiliPlus TV`**），可与原版 PiliPlus（`com.example.piliplus`）及海外加速版（`com.lemontea.piliplus`）在同一台设备上并存安装。
   - **自适应运行**：在 Android TV / Leanback 设备（系统上报 `UI_MODE_TYPE_TELEVISION` 或 `FEATURE_LEANBACK`，或编译注入 `--dart-define=PILI_FORCE_TV=true`）上自动开启 TV 控制层；在安卓手机与平板上自动保持原版触控体验。
   - **电视端默认设置**：每次在电视端启动，`TvPlatform` 只为**尚未设置**的项补写电视友好默认值（横屏、侧边栏、深色模式、字体 `1.2x`、默认画质 1080P60 等），不会覆盖你已修改的值。其中包括「启用键盘控制」（`keyboardControl`）：播放器 HUD 与分屏快捷控制条挂在播放页的按键处理上，而上游仅在该开关开启时才构建它，因此在电视端手动关闭它会让 HUD 与 Quick Strip 一并消失，请保持开启。

---

## 2. 文档索引

| 文档 | 内容说明 |
| :--- | :--- |
| [**README.md**](./README.md)（[English](./README.en.md)） | TV 模块总览、包名与多版本并存说明、上游同步指南、本地 APK 构建指南与签名配置说明。 |
| [**ARCHITECTURE.md**](./ARCHITECTURE.md) | **三层解耦 TV 控制层架构规范**（`lib/tv/*`、`lib/scripts/tv_*.patch`、`TvBridge.kt`）、核心性能与健壮性机制（`F1`–`F9`、`M6`–`M10`）与 27 项 TV 功能不变量（`C1`–`C23`、`C25`–`C28`；`C24` 属于已退役的直通版本）。 |
| [**4K_VARIANT.md**](./4K_VARIANT.md) | 视频直通版本（2026-11-19 已退役；`variant/4k-passthrough` 分支已于 2026-11-28 删除，最后一个提交保留在标签 `archive/4k-passthrough`）：与 `main` 的区别、设备检查、构建方法，以及如需恢复该怎么做。 |
| [**PLAYBACK_PARAMETERS.md**](./PLAYBACK_PARAMETERS.md) | 电视端 ExoPlayer（Media3）的缓冲、重试与直播起播等参数及其 4K60 数据，以及视频直通路径上测试过的全部 mpv 参数、结果和哪些做成了设置。 |
| [**M13_BASELINE.md**](./M13_BASELINE.md) | M13.0：测量 D-pad 每一步耗时的方法、测试清单、时间预算和焦点问题清单。 |
| [**M17_MEDIA3_STUDY.md**](./M17_MEDIA3_STUDY.md) | M17 在上机试验之前的调研：四个 PiliPlus 分支如何使用 Media3、哪些实现可以借鉴、哪些不采用，以及一份 TV 检查清单。 |
| [**REVIEW.md**](./REVIEW.md) | **TV 控制层全面代码与架构审查报告**：模块逐文件深度评估、边界条件与代码卫生审查结论（`R1`–`R41`）及上游合并风险矩阵。 |
| [**PLAN.md**](./PLAN.md) | 按 **阶段（Phase 1–3）→ 里程碑（Milestone）→ 史诗（Epic）→ 任务（Task）** 组织的完整实施、优化与回归修复路线图。 |
| [**PROGRESS.md**](./PROGRESS.md) | 任务级执行日志、提交哈希、优化前后性能基准对比与真机/模拟器双端验证记录。 |
| [**rearchitecture/**](./rearchitecture/REARCHITECTURE.md) | 架构审查与三条后续路线（2026-11-14）。用户已于 2026-11-15 将其搁置，不在计划顺序之内。 |
| [**../thread-ripper.md**](../thread-ripper.md) | 本应用中的线程撕裂者（BTR）：视频下载如何拆分到多条连接与多个 CDN 节点。 |

---

## 3. 上游同步指南（`bggRGjQaUbCoE/PiliPlus`）

> 上游在 2026-11-29 之前是 `lemonteaau/PiliPlus`，当天用户改为跟随 `bggRGjQaUbCoE/PiliPlus`（`PLAN.md`，`M19.2`）。lemonteaau 加入的线程撕裂者（`lib/services/thread_ripper/` 及其设置和测试）从此是本仓库自己的代码，lemonteaau 自己的同步工作流（`sync-upstream-build.yml`）已删除。上游的构建工作流（`build.yml` 及各平台的工作流）在本仓库的 Actions 设置中保持**禁用**。本仓库的 `tv-sync-build.yml` 与 `tv-variant-build.yml` 已在 `M25.5`（2026-12-21，选项 (a)）中删除；没有任何工作流会推送 `main`。

### 1. 通过命令行手动同步上游（Pull Request）
上游更新在特性分支上手动合并，并通过 Pull Request 合入（切勿直接推送 `main`）：

```bash
# 1. 添加上游远程仓库（首次执行）并拉取最新 upstream/main
git remote add upstream https://github.com/bggRGjQaUbCoE/PiliPlus.git 2>/dev/null || true
git fetch upstream main

# 2. 基于 origin/main 新建分支并启用 'ours' 合并驱动
#    （按 .gitattributes 自动保留本仓库的 README.md / README.en.md）
git switch -c claude/tv-sync-upstream origin/main
git config merge.ours.driver true
git merge --no-edit upstream/main

# 3. 解决冲突时保持：
#    - AndroidManifest.xml 中的 EnableImpeller=true（上游默认为 false）
#    - 指向 lib/tv/ 与 lib/services/thread_ripper/ 的极简挂载代码
#    - lib/scripts/patch.ps1 与 tool/tv_patch.sh 中的 SDK/material_ui 补丁一致
#    （专用 Mac 上除非 Flutter 版本变更，SDK 补丁保持应用；共享 SDK 的机器上请先还原再切换版本）
./tool/tv_patch.sh apply   # 或 status

# 4. 执行检查（文件列表以 .github/workflows/tv-checks.yml 为准）
./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml
# flutter analyze --no-pub --no-fatal-infos ...
# flutter test --no-pub ...
# (cd android && ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug)
./tool/privacy_check.sh --range origin/main

# 5. 推送分支并发起 Pull Request；待 “TV analyze and tests” 变绿后使用 --merge 合入
#    （保留上游合并历史）
git push -u origin claude/tv-sync-upstream
```

### 2. 手动发布（`tv-release.yml`）
[`.github/workflows/tv-release.yml`](../../.github/workflows/tv-release.yml)（**Release PiliPlus TV**）按 `main` 当前状态发布。它只能手动运行：在 GitHub 点击 **Actions** → **Release PiliPlus TV** → 在 `main` 上 **Run workflow**，或执行：

```bash
gh workflow run tv-release.yml --ref main
```

它会解析 `main` 的最新提交并计算 `v<pubspec 版本>-fork.<提交计数>`（与应用显示的版本号一致），在其他分支上运行或同名 Release 已存在时直接拒绝，然后并行运行 TV 检查与分架构签名构建。只有两者都通过后才会创建标签并发布 Release；若发布失败或被取消，`untag` 安全网会删除该标签。并发组 `tv-release` 确保手动发布串行执行。

### 3. TV 检查（`tv-checks.yml`）
[`.github/workflows/tv-checks.yml`](../../.github/workflows/tv-checks.yml) 在每个合并到 `main` 的 Pull Request 上为必需检查（规则集 `main: PR and TV checks`），并在每次 `tv-release.yml` 发布前被调用：
1. 检查 `tool/agents_sync.sh --check` 与 `tool/privacy_check.sh`（纯文档 PR 走快速通道并在此结束）。
2. 通过 `lib/scripts/patch.ps1 android` 应用全部补丁（Flutter 升级后补丁无法应用时，这一步就会失败）。
3. 对 `lib/tv`、接入 TV 层的上游文件以及 TV 测试执行 `flutter analyze --no-pub --no-fatal-infos`（列表以工作流 “Analyze TV code” 为准；error 与 warning 失败，info 不失败）。
4. 运行 `tool/tv_upstream_hooks.sh`，确保每个有改动的上游 Dart 文件都在分析列表中。
5. 对工作流 “Run TV tests” 列出的 TV 测试执行 `flutter test --no-pub`，然后运行 Kotlin JVM 单元测试（`:app:testDebugUnitTest`）。

---

## 4. 本地构建 Release APK 指南

### 环境要求
- **Flutter SDK**：需与 [`pubspec.yaml`](../../pubspec.yaml) 中锁定的版本一致（`3.50.3` stable，Dart `>=3.14.0`）。
- **Java 21** 与 **Android SDK**（`compileSdk = 37`）。
- **补丁脚本**：[`./tool/tv_patch.sh`](../../tool/tv_patch.sh)（适用于 macOS/Linux 的 Bash 脚本，与 CI 使用的 [`lib/scripts/patch.ps1`](../../lib/scripts/patch.ps1) 完全等价）。

### 构建步骤

```bash
# 1. 应用全部 39 个 Flutter SDK 及 pub-cache material_ui 补丁
./tool/tv_patch.sh apply

# 2. 检查补丁状态（全部 39 项均应显示 [APPLIED]）
./tool/tv_patch.sh status

# 3. 计算构建元信息（与 CI 中的 lib/scripts/build.ps1 保持一致）
VERSION_CODE=$(git rev-list --count HEAD)
COMMIT_HASH=$(git rev-parse HEAD)
BUILD_TIME=$(date +%s)
VERSION_NAME=$(awk '/^version:/ {sub(/\+.*/, "", $2); print $2}' pubspec.yaml)

# 4. 构建分架构（split-per-abi）Release APK
flutter build apk --release --split-per-abi \
  --build-number="$VERSION_CODE" \
  --dart-define="pili.name=${VERSION_NAME}.lemontea" \
  --dart-define="pili.code=${VERSION_CODE}" \
  --dart-define="pili.hash=${COMMIT_HASH}" \
  --dart-define="pili.time=${BUILD_TIME}" \
  --no-pub

# 5. 构建完成后务必还原补丁，保持本地 Flutter SDK 与仓库整洁
./tool/tv_patch.sh revert
```

### 构建产物说明
生成的 APK 位于 `build/app/outputs/flutter-apk/`：

| 文件名 | CPU 架构 | 适用设备 |
| :--- | :--- | :--- |
| `app-arm64-v8a-release.apk` | 64 位 ARM (`arm64-v8a`) | 新款 64 位安卓电视、电视盒子（如 Shield TV、Chromecast 4K）及绝大多数安卓手机/平板 |
| `app-armeabi-v7a-release.apk` | 32 位 ARM (`armeabi-v7a`) | **绝大多数物理智能电视、投影仪及 32 位电视盒子（若 `arm64-v8a` 安装失败请选此项）** |
| `app-x86_64-release.apk` | 64 位 x86 (`x86_64`) | 电脑端 Android TV / 手机模拟器（x86_64） |

> **提示（在触控手机/模拟器上强制开启 TV 模式）**：
> 在 `flutter run` 或 `flutter build apk` 时添加 `--dart-define=PILI_FORCE_TV=true`，即可在带触摸屏的设备上强制开启 TV 焦点框与播控 HUD。

> **提示（在电视上调试播放问题）**：
> `tool/tv_m12/` 存放 M12 崩溃调试用到的工具。`run.sh` 通过 adb 运行一次测试，并把 logcat、内核日志和采样数据保存到开发机上，因此内核崩溃后日志不会丢失；`probe_app.sh` 安装一个小型测试应用，用 `SurfaceView` 或 `TextureView` 播放本地文件；`postpanic.sh` 在内核崩溃后收集证据。这些工具从环境变量 `ANDROID_SERIAL`、`M12_MEDIA` 和 `M12_RUNS` 读取配置。部分测试可能导致电视关机，详见 [`M12_CRASH_DEBUG.md`](./M12_CRASH_DEBUG.md)。
>
> `tool/tv_m13/` 存放 M13.0 的 D-pad 测量工具。`logging.patch` 为 `-Pdev` 构建加入每一步的耗时日志（切勿提交），`run.sh` 在当前画面上回放方向键，`steps.py` 汇总结果。详见 [`M13_BASELINE.md`](./M13_BASELINE.md)。

> **提示（查看电视支持的解码器）**：
> `./tool/tv_codecs.sh` 通过 adb 打印设备上 `MediaCodecList` 报告的全部视频解码器（应用实际能看到的列表）：各解码器声明的分辨率、帧率、性能点与 profile/level。无需安装应用或 root；加 `all` 参数同时列出音频解码器，用 `ANDROID_SERIAL` 指定设备。

---

## 5. APK 签名与 GitHub Actions 密钥配置

### GitHub CI 签名 Secrets
为确保应用内「检查更新」（`Update.checkUpdate`）下载新版本后可直接覆盖安装（不发生签名冲突），需在 **GitHub → Settings → Secrets and variables → Actions** 中配置以下 **4 个仓库密钥（Secrets）**：

| Secret 名称 | 说明 |
| :--- | :--- |
| `SIGN_KEYSTORE_BASE64` | `.jks` 签名证书文件的 Base64 编码字符串（`base64 -i key.jks \| tr -d '\n'`） |
| `KEYSTORE_PASSWORD` | 证书库密码（storePassword） |
| `KEY_ALIAS` | 密钥别名（keyAlias） |
| `KEY_PASSWORD` | 密钥密码（keyPassword） |

[`tv-release.yml`](../../.github/workflows/tv-release.yml) 在构建前会校验这 4 个 Secret 是否非空，防止因未配置密钥而意外发布临时 debug 签名的 Release 安装包。

### 本地签名配置（`android/key.properties`）
- 若本地存在 `android/key.properties` 与 `android/app/key.jks`（均已加入 [`android/.gitignore`](../../android/.gitignore)，不会被提交），Gradle 会自动使用正式签名构建：
  ```properties
  storeFile=key.jks
  storePassword=<你的证书库密码>
  keyAlias=<你的密钥别名>
  keyPassword=<你的密钥密码>
  ```
- 若本地未创建 `android/key.properties`，[`android/app/build.gradle.kts`](../../android/app/build.gradle.kts) 会自动回退至 `signingConfigs["debug"]`（使用本机 `~/.android/debug.keystore`），开箱即可直接本地编译测试。
