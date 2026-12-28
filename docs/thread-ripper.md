# 线程撕裂者下载层（Kotlin 共享回环服务）

参考 [`MrTangLuyao/Bilibili-thread-ripper`](https://github.com/MrTangLuyao/Bilibili-thread-ripper) **2026.12.9.1**（上游提交 `4509919`，2026-12-10 核对；`src/range-core.js`、`src/cdn-resolver.js`、`src/idm-downloader.js`、`src/live-core.js`、`src/live-hook.js`）移植并演进。MIT 版权声明见 [`docs/licenses/bilibili-thread-ripper.txt`](licenses/bilibili-thread-ripper.txt)。

自 `M18.5`–`M18.7`（2026-12-13 至 2026-12-21，PR #159）起，Android 端（**电视、手机与平板**）的点播与直播加速统一由**单一 Kotlin 共享回环服务**（`127.0.0.1`，随机会话路径）承载，同时服务 **ExoPlayer** 与 **mpv**；非 Android 平台直连播放。早期 Dart 代理时期的变更记录与 0.9.1.4 测量数据已归档至 [`tv/archive/THREAD_RIPPER_HISTORY.md`](tv/archive/THREAD_RIPPER_HISTORY.md)。

---

## 1. 模块组成

| 层 | 文件 | 职责 |
| :--- | :--- | :--- |
| Dart 薄封装与设置 | `lib/services/thread_ripper/ripper_player.dart`、`ripper_settings.dart` | 会话生命周期桥接（`RipperPlayer`）、`设置 → 音视频设置` 的 7 个设置项（`RipperSettings.entries`）及内联域名校验 `normalizeHost`。动态截图存 MP4 时（`M20.16`）另开一个自己的 `RipperPlayer` 会话，按片段的准确字节范围读取，截完、取消或出错即关闭，不会顶掉播放器的会话 |
| 点播回环代理（Kotlin） | `tv/ripper/`：`TvRipperBridge.kt`、`TvRipperProxy.kt`、`TvRipperHosts.kt`、`TvRipperAuto.kt`、`TvRipperPace.kt` | 多节点候选解析与封禁、自动并发与起播加速、OkHttp 连接池、稳态码率节流、对冲与失效链接快速 403 |
| 直播回环加速（Kotlin） | `tv/ripper/`：`TvRipperLive.kt`、`TvLiveAccel.kt` | HLS fMP4 播放列表重写（`/live/index.m3u8`、`/live/p/<id>.m4s`、`/live/seg/<id>.m4s`）、节点竞速与分片预取（与点播共享 `TvRipperProxy` 的 OkHttp `ConnectionPool`） |

`TvRipperBridge.kt` 在所有 Android 设备上注册；ExoPlayer 与 mpv 各自通过本地回环 URL 读取数据。原 Dart 核心（`cdn_resolver.dart`、`auto_concurrency.dart`、`range_proxy.dart`）与 `M18_DART_RIPPER` 开关已在 `M18.7` 移除；`LiveAccelDataSource` 已在 `M18.6` 移除，仅保留 `LiveEdgePlaylistParserFactory` 用于剥离 B 站直播列表的 `#EXT-X-START`。

---

## 2. 设置项与默认值（`设置 → 音视频设置`）

修改后在下次加载视频或进入直播间时生效：

| 设置项 | 默认值 | 说明 |
| :--- | :--- | :--- |
| `线程撕裂者` | **开** | 总开关，关闭后恢复普通单连接播放 |
| `线程撕裂者：剧集加速` | **开** | 加速番剧、电影、纪录片等 PGC 内容（跳过 `is_drm` 与 `is_preview`） |
| `线程撕裂者：海外节点` | **关** | 默认使用大陆 CDN 节点（海外观看同样推荐保持关闭，避免冷门 / 4K 回源卡顿；仅连大陆线路极差时开启） |
| `线程撕裂者：自动并发数（推荐）` | **开** | 16 线程起播，按卡顿与缓冲在 8–64 线程间动态调整（412/429 回退冷却 180 秒；10 秒无收益回退冷却 90 秒） |
| `线程撕裂者：并发数` | **8** | 关闭自动并发数时生效，可选 `4 / 8 / 16 / 32 / 64 / 128` |
| `线程撕裂者：自定义节点` | **空** | 最多 32 个经白名单校验的 B 站媒体域名；清空恢复大陆/海外模式 |
| `线程撕裂者：直播加速` | **开** | 对 HLS fMP4 直播间启用多节点竞速与分片预取（需同时开启「线程撕裂者」） |

---

## 3. 点播核心机制（VOD）

- **候选节点与中继规则**：完整复刻上游大陆/海外节点名单（含 `upos-sz-mirrorcoso1`）、健康度排序、轮换、每视频封禁与 PCDN/中继地址识别（`mcdn.`、`/v1/resource/`、`os=mcdn` 不用于合成其他节点）。
- **起播探测与预热（`M18.3`）**：从字节 0 打开时使用 `128 KiB` 探测兼作首段，三个探测副本同时发出且收到响应头即开始边收边转；读索引期间向各竞速节点预开 2 条连接，探测胜出节点再补开 8 条连接（不占线程预算），减少冷/续播首帧尾延迟。
- **稳态节流与省 CPU（`M18.5`）**：
  - 播放器缓冲 ≥ `20 s` 时，视频请求按自身码率的 `1.25×` 节流（`TvRipperPace.kt`），前向领先上限为视频 `12 MiB`、音频 `2 MiB`。相邻两个分片的请求最多间隔 `4 s`，节流时单个分片也不超过 `4 s` 的量（下限 `64 KiB`）：码率很低的画面分片变小、节奏不变，避免超过播放器 `8 s` 的读超时而重复下载；分片为 `1 MiB` 时，码率 ≥ `1.68 Mbit/s` 的视频不受影响（`M27.5`）。例外：节流分片最先用到的两个节点都无数据时，下一批数据仍要 `8.3–9.8 s` 才到（JVM 实测），播放器会超时重取。
  - 播放器缓冲 ≥ `10 s` 时，视频满 `256 KiB` 再写给播放器，但距上次写入满 `2.5 s` 时已到的数据立即写出（`M27.5`）；视频分片按单连接约 2 s 切为 `256 KiB–1 MiB`，对冲检查定时器为每分片 `250 ms`。
- **对冲与静默保护**：未测速节点同一时间最多派 1 个试探副本；缓冲 < `10 s` 时，若主/补位副本均超过 `1.5×` 平均响应头时间无数据则派第 3 个副本并取消最慢静默副本；所有候选均超过 `2 s` 无数据时立即切换下一批节点；缓冲 ≥ `10 s` 时发出的分片，在缓冲跌破 `10 s` 后同样适用（`M27.5`）。
- **严格校验与失效链接快速 403（`M23.1`）**：严格校验 HTTP 206、`Content-Range` 与总长度，拒绝 200/截断/超长响应。当所有可用节点均返回 403/404/410，或链接 `deadline` 已过且整轮竞速被拒时，该轨道立即回 403（已开始传输则断连），后续请求不再访问 CDN。ExoPlayer 收到 403 后立即重取新链接（TV 实测停顿约 6–7 s，此前约 2 分 10 s）；mpv 沿用上游行为（仅视频开头缓冲 0 s 时自动重开）。
- **URL 正确性保留**：保留音频 CDN 绕过、P2P 切 HTTPS 并清除非标准端口、缺少主机参数时的安全回退等修复与测试。
- **未移植的网页特性**：不移植油猴 UI、MSE/SIDX 接管、全接管清晰度平滑切换，以及上游 2026.12.1.1 新增的 `256 MB` 内存缓存（在 32 位电视上需先评估内存）。

---

## 4. 直播加速（所有 Android 设备，ExoPlayer 与 mpv）

`TvRipperLive.kt` 与 `TvLiveAccel.kt` 移植自上游 2026.11.15.1–2026.12.1.1（`src/live-core.js`、`src/live-hook.js`），**自 `M18.6` 起覆盖所有 Android 设备的 ExoPlayer 与 mpv**：

- **适用范围**：仅加速 HLS fMP4 直播（播放列表含 `#EXT-X-MAP`、分片为 `.m4s`、位于 `bilivideo.com/cn/net` 的 `/live-bvc/` 下）；FLV、TS 与已结束录播（`#EXT-X-ENDLIST` / `#EXT-X-PLAYLIST-TYPE:VOD`）保持直连。
- **节点与竞速**：使用来源节点（排除 P2P/PCDN）加「自定义节点」；其中 `upos-` 是点播镜像，不是直播节点，直播时不使用（`M27.6`）。未填或只剩镜像时，用上游探测的 4 个 fMP4 节点；每个分片最多 2 份副本（首选延迟 `400 ms`，播放器等待时 `150 ms`，预测下一片时 `1200 ms`），首字节超时 `2.5 s`、整片 `8 s`。
- **预取与缓存**：每次刷新列表预取新公布分片（并发最多 3，等待时 1，队列 16；首次列表只预取最后 4 片），无查询串签名时允许最多连续 6 次预测下一编号。缓存上限 32 片 / `45 s` / `32 MiB`，初始化分片常驻，普通分片交付后丢弃。
- **暂停**（`M27.6`）：ExoPlayer 暂停后仍会刷新播放列表，因此由它告知撕裂者暂停与播放。暂停后，若 `10 s` 内没有新的分片请求（自身缓冲已满；反复请求同一个取不到的分片不算），且播放器要的下一片已移出播放列表，则不再预取，并释放已预取的分片。恢复播放时立即按手头的播放列表预取最后 4 片；若该列表已超过 `3 s`，则等下一次列表。播放中不受影响，无论多久没有请求。mpv 缓存满后自行停止读取，无需告知。
- **内存不足**（`M27.6`）：直播线程内存不足时只记录日志，该分片立即失败，应用与直播间继续运行。
- **实测表现**：`<physical-tv>` 上 `M18.6` 1080p 与 `M18.7` 1440p 直播均 `0` 丢帧，总加速 CPU 增量约 `+1 pp`；具体数据见 [`tv/PLAYBACK_PARAMETERS.md`](tv/PLAYBACK_PARAMETERS.md) §4。

---

## 5. 回归测试与对照数据

- **Dart 回归测试**（验证设置封装与 URL 修复）：
  ```bash
  flutter test --no-pub test/thread_ripper_player_test.dart test/video_utils_test.dart
  ```
- **Kotlin JVM 测试**（验证节点解析、自动并发、代理、节流与直播加速；JDK ≤ 25）：
  ```bash
  cd android && ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug
  ```
  其中 `TvRipperHostsTest` 与 `TvRipperAutoTest` 直接校验 `test/fixtures/ripper_resolver.json`、`ripper_assignments.json`、`ripper_auto.json`。更新对照数据：
  ```bash
  node tool/generate_ripper_resolver_fixture.cjs <上游源码目录>
  ```
  今后同步 Bilibili-thread-ripper 上游只需更新 Kotlin 实现（`android/app/src/main/kotlin/com/example/piliplus/tv/ripper/`）与对应 JVM 测试（`android/app/src/test/kotlin/com/example/piliplus/tv/ripper/`）。
