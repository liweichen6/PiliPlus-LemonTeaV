<div align="center">
    <img width="160" height="160" src="assets/images/logo/logo.png" alt="PiliPlus TV logo">
    <h1>PiliPlus TV</h1>
    <p>中文 | <a href="README.en.md">English</a></p>
    <p>面向 <strong>Android TV 大屏遥控器</strong> 与 <strong>Android 手机 / 平板</strong> 的哔哩哔哩第三方客户端。</p>
    <p>基于 <a href="https://github.com/bggRGjQaUbCoE/PiliPlus">bggRGjQaUbCoE/PiliPlus</a>，提供 10 英尺大屏遥控体验、Media3 ExoPlayer 真 4K / HDR10 / HLG / 杜比视界硬件播放、原生多线程点播与直播加速，以及基于 Vulkan 的 Impeller 渲染。</p>
</div>

---

## 核心特性

### 1. Media3 ExoPlayer 播放引擎（电视、手机与平板）
- **真 4K、HDR 与杜比视界**：直接解码至系统视频层，在设备支持时以真实模式呈现 **4K、HDR 真彩（HDR10）、HLG 与杜比视界（Dolby Vision）**。
- **电视固定启用，手机与平板默认启用**：电视端所有视频与直播始终使用 ExoPlayer；Android 手机与平板默认同样使用 ExoPlayer，可在 `设置 → 音视频设置 → 播放器内核` 切回 mpv（关闭所有视频和直播页面后生效）。
- **解码能力检测与可控降级**：`设置 → 音视频设置 → 解码能力` 展示设备声明的解码与显示能力；无法播放的画质或编码会标灰并注明原因，仍可通过「仍要尝试」强行试播。播放异常时会在有限重试后停在失败提示页，提供重试与「降低画质」，不会静默切换至其他播放器。
- **音量均衡与堆感知缓冲**：内置 `关闭` / `标准`（−14 LUFS）/ `高动态`（−24 LUFS）/ `动态压缩` / `自定义` 五档音量均衡（杜比音频保持直通）；根据设备 Java 堆上限自动配置缓冲默认值，手机端使用独立缓冲键，避免影响 mpv 的默认配置。
- **手机端触控体验**：支持 ExoPlayer 专用的 `画质` / `解码格式` / `播放信息` / `画面比例` 面板以及丝滑双指缩放。
- **仍使用 mpv 的场景**：`听音频`、实况照片、长按截取 WebP、手机端手动切换至 mpv 内核，以及非 Android 平台。

### 2. Android TV 10 英尺大屏体验
- **空间方向键导航与高对比度焦点框**：精准覆盖首页网格、侧边栏、评论区、多层内嵌面板（`评论详情` / `对话列表` / `选集` / `AI总结`）、弹出菜单以及更新弹窗等界面，保持顺滑的焦点切换与记忆还原。
- **可自定义的视频与直播播放器 HUD**：支持 `编辑按钮` 自定义工具栏、分类 `⋮` 菜单、`10s / 20s / 30s` 递进快进快退、长按确认键 `3.0x` 临时倍速、长按确认键 `一键三连`、直播 `切换路线` 与关闭醒目留言（SuperChat），以及详情页分屏快捷控制条。
- **大屏细节优化**：登录页自动切换至扫码登录；输入法仅在确认后按需弹出（支持中文拼音输入）；将有线网口（Ethernet）与 VPN 识别为高速网络以解锁高码率画质；首次启动自动写入非破坏性的电视默认项（**请保持「启用键盘控制」开启**，播放器 HUD 与快捷控制条依赖该开关）。

### 3. 原生多线程流媒体加速（线程撕裂者 BTR：点播与直播）
- **统一原生回环服务**：在 Android 上由原生 Kotlin 服务统一为 ExoPlayer 与 mpv 提供本地回环加速（非 Android 平台直连播放）。
- **覆盖范围**：支持普通视频（UGC）、番剧 / 电影 / 纪录片（不含 DRM 或试看剧集），以及 HLS fMP4 直播间（`直播加速`；FLV 与 TS 直播流直连）。
- **设置项**（位于 `设置 → 音视频设置`，下次加载视频或进入直播间时生效）：

| 设置项 | 默认值 | 说明 |
| --- | --- | --- |
| 线程撕裂者 | **开** | 总开关，关闭后恢复普通单连接播放 |
| 线程撕裂者：剧集加速 | **开** | 加速番剧、电影、纪录片等剧集（不含 DRM / 试看） |
| 线程撕裂者：海外节点 | **关** | 默认使用大陆 CDN 节点；海外观看也推荐保持关闭以获得更高的冷门 / 4K 缓存命中率，仅在大陆线路较差时开启 |
| 线程撕裂者：自动并发数（推荐） | **开** | 16 线程起播，并根据缓冲与限流状况在 8–64 线程间动态调整 |
| 线程撕裂者：并发数 | **8** | 关闭自动并发数时生效的固定线程数（范围 4–128） |
| 线程撕裂者：自定义节点 | **空** | 最多填写 32 个经校验的 B 站媒体节点；清空后恢复地区模式 |
| 线程撕裂者：直播加速 | **开** | 对 HLS fMP4 直播间进行节点竞速与分片预取（需同时开启「线程撕裂者」） |

### 4. 通用安装包与并存安装
- 同一个 APK 安装在 Android TV、电视盒子或投影仪上自动进入大屏遥控模式，安装在 Android 手机或平板上保持原生触控界面。
- 应用名称为 **`PiliPlus TV`**，包名为 **`com.lemontea.piliplus.tv`**，可与原版 PiliPlus（`com.example.piliplus`）和 `lemonteaau` 分支（`com.lemontea.piliplus`）并存安装，互不覆盖。

---

## 下载与安装

前往 [Releases 页面](https://github.com/liweichen6/PiliPlus-LemonTeaV/releases/latest) 下载对应架构的安装包：

| 设备类型 | 推荐下载文件 | 说明 |
| --- | --- | --- |
| **64 位 Android TV / 电视盒子 / 手机与平板** | `app-arm64-v8a-release.apk` | 适用于 Shield TV、Chromecast 4K、主流 64 位盒子及绝大多数手机与平板 |
| **32 位智能电视 / 投影仪 / 电视棒** | `app-armeabi-v7a-release.apk` | 大多数智能电视与投影仪采用 32 位系统，若 `arm64-v8a` 无法安装请选此项 |
| **模拟器 / x86_64 设备** | `app-x86_64-release.apk` | 适用于电脑端 Android TV 或手机模拟器 |

- 当前发布标签格式为 **`v2.2.1-fork.6453`**（`v<上游版本号>-fork.<提交计数>`）。
- 应用内「设置 → 关于 → 检查更新」直接指向本仓库，可原地覆盖升级。

---

## 注意事项与已知限制

- **电视「图像比例」设为「自动」时，较窄视频最宽占屏幕 3/4**：部分电视系统在 `图像比例 = 自动` 下会把比 16:9 更窄的硬件视频层限制在窗口中央 3/4 区域。应用默认开启 `适配电视的图像比例「自动」` 以保证 `自动`、`限制` 与 `4:3` 正常显示，但 `拉伸` 与 `16:9` 仍受限于该硬件区域；如需铺满全屏，请将电视系统图像比例改为 `16:9` 并关闭该开关。
- **ExoPlayer 视频层不支持的 mpv 特性**：不支持 mpv 超分辨率 / 着色器、超过 100% 的音量增益、画面翻转，以及杜比视界与 HLG 画面的截图（手机上普通画质可以截图，Android 14 及以上还可以截取 HDR 真彩（HDR10）画面，保存为 Ultra HDR JPEG；长按截图按钮的动态截图可存为 WebP、带声音的 MP4 或动态照片）。
- **个人维护与测试范围**：本项目主要为个人日常使用而维护，实机验证仅覆盖有限设备（一台 32 位 MediaTek Android TV 与若干 Snapdragon Android 手机）。

---

## 上游同步、版本发布与开发文档

本仓库通过人工 Pull Request 定期同步 [`bggRGjQaUbCoE/PiliPlus`](https://github.com/bggRGjQaUbCoE/PiliPlus)，所有合并均须通过自动化检查，新版 APK 仅在检查通过后由维护者手动触发发布。

- 构建、签名与上游同步指南：[docs/tv/README.md](docs/tv/README.md)（[English](docs/tv/README.en.md)）
- 文档总索引：[docs/tv/INDEX.md](docs/tv/INDEX.md)
- 架构设计与不变量：[docs/tv/ARCHITECTURE.md](docs/tv/ARCHITECTURE.md)
- 开发路线图：[docs/tv/PLAN.md](docs/tv/PLAN.md)
- 线程撕裂者说明：[docs/thread-ripper.md](docs/thread-ripper.md)

---

## 致谢与许可

- [bggRGjQaUbCoE/PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus)（GPL-3.0）— 上游核心项目；本仓库采用相同的 [GPL-3.0](LICENSE) 开源协议。
- [lemonteaau/PiliPlus](https://github.com/lemonteaau/PiliPlus) — 早期分支基础，提供最初的 BTR 集成、应用内 APK 更新器与 Android 启动优化。
- [N3urda/PiliPlus-TV](https://github.com/N3urda/PiliPlus-TV) — 将 PiliPlus 带向 Android TV 的早期灵感来源。
- [MrTangLuyao/Bilibili-thread-ripper](https://github.com/MrTangLuyao/Bilibili-thread-ripper)（MIT，见 [docs/licenses/bilibili-thread-ripper.txt](docs/licenses/bilibili-thread-ripper.txt)）— 多线程点播与直播加速算法来源。
- [AndroidX Media3](https://github.com/androidx/media)（Apache-2.0）— Android TV、手机与平板上的 ExoPlayer 播放引擎。
- [OkHttp](https://github.com/square/okhttp)（Apache-2.0）— 原生 Kotlin 线程撕裂者使用的 HTTP 客户端与连接池。
- [loneshu7/PiliPlusPlus](https://github.com/loneshu7/PiliPlusPlus)（GPL-3.0）— 音量均衡处理器与 Media3 缓冲映射思路。
- [Hunter-Clipper/OpenIPTV](https://github.com/Hunter-Clipper/OpenIPTV)（GPL-3.0）— 透明 Flutter 界面之下的原生视频层实现思路。
- [kkren/PiliPlus](https://github.com/kkren/PiliPlus)（GPL-3.0）— 仅允许访问本地回环代理的网络安全配置。
