<div align="center">
    <img width="160" height="160" src="assets/images/logo/logo.png" alt="PiliPlus TV logo">
    <h1>PiliPlus TV</h1>
    <p><a href="README.md">中文</a> | English</p>
    <p>A third-party Bilibili client for <strong>Android TV</strong> and <strong>Android phones &amp; tablets</strong>.</p>
    <p>Built on <a href="https://github.com/bggRGjQaUbCoE/PiliPlus">bggRGjQaUbCoE/PiliPlus</a> with a 10-foot TV UI, Media3 ExoPlayer for real 4K / HDR10 / HLG / Dolby Vision playback, native multi-threaded VOD &amp; live acceleration, and Impeller on Vulkan.</p>
</div>

---

## Core Features

### 1. Media3 ExoPlayer (TV, Phones & Tablets)
- **Real 4K, HDR & Dolby Vision**: Hardware video-plane rendering delivers **4K, HDR 真彩 (HDR10), HLG, and 杜比视界 (Dolby Vision)** in their real display mode wherever the device supports them.
- **Always On for TV, Default On for Phones & Tablets**: Every video and live room on TV plays on ExoPlayer. Android phones and tablets use ExoPlayer by default too, with `设置 → 音视频设置 → 播放器内核` to switch back to mpv (takes effect after closing all video and live pages).
- **Capability Checks & Fail-Closed Recovery**: `设置 → 音视频设置 → 解码能力` lists what the device declares. Unsupported qualities and codecs are greyed out with explanations, and `仍要尝试` lets you try any refused stream anyway. After bounded retries, playback stops on a failure screen with retry and `降低画质` instead of silently switching players.
- **Loudness Normalization & Heap-Aware Buffers**: Five `音量均衡` modes (`关闭` / `标准` −14 LUFS / `高动态` −24 LUFS / `动态压缩` / `自定义`), with Dolby audio passed through unchanged. Buffer defaults scale safely from the device's Java heap, and phones keep separate ExoPlayer buffer keys so mpv preserves its own defaults.
- **Phone Touch Panels**: Dedicated ExoPlayer touch panels for `画质`, `解码格式`, `播放信息`, and `画面比例`, plus smooth pinch zoom.
- **What Stays on mpv**: `听音频`, live photos, WebP capture, phone mpv mode, and non-Android platforms.

### 2. Android TV 10-Foot Experience
- **Spatial D-Pad Navigation & Focus Ring**: High-contrast focus ring and spatial D-pad traversal across grids, sidebars, comments, nested sheets (`评论详情` / `对话列表` / `选集` / `AI总结`), popup menus, and update dialogs, with focus memory and restoration.
- **Customizable Video & Live Player HUD**: Toolbar customization via `编辑按钮`, categorized `⋮` menu, progressive `10s / 20s / 30s` seek, Hold-Select `3.0x` temporary speed, Hold-Select `一键三连`, live `切换路线` and SuperChat dismissal, plus a split-screen Quick Strip on detail pages.
- **TV Platform Details**: Automatic QR code login tab, on-demand Chinese pinyin IME, Ethernet and VPN unmetered detection for high-bitrate qualities, and non-destructive TV defaults on startup (**keep `启用键盘控制` enabled**, as the player HUD and Quick Strip depend on it).

### 3. Multi-Threaded Streaming Acceleration (BTR — VOD & Live)
- **Native Loopback Service**: Runs as a single native Kotlin loopback service on Android serving both ExoPlayer and mpv (non-Android platforms play direct).
- **What It Accelerates**: UGC videos, bangumi / movies / documentaries (excluding DRM and preview-only streams), and HLS fMP4 live rooms (`直播加速`; FLV and TS live streams play direct).
- **Settings** (under `设置 → 音视频设置`, applied on the next video load or live room open):

| Setting | Default | Description |
| --- | --- | --- |
| 线程撕裂者 | **On** | Master switch; turn off for standard single-connection playback |
| 线程撕裂者：剧集加速 | **On** | Accelerates bangumi, movies, and documentaries (excludes DRM / preview) |
| 线程撕裂者：海外节点 | **Off** | Mainland CDN nodes by default — recommended even overseas for better cold and 4K cache hit rates; enable only if mainland routes are poor |
| 线程撕裂者：自动并发数（推荐） | **On** | Starts at 16 threads and dynamically scales between 8–64 based on buffering and throttling |
| 线程撕裂者：并发数 | **8** | Manual thread count (4–128) used when auto concurrency is off |
| 线程撕裂者：自定义节点 | **Empty** | Up to 32 validated Bilibili media hosts; clear to restore region mode |
| 线程撕裂者：直播加速 | **On** | HLS fMP4 segment racing and prefetch (requires `线程撕裂者` ON) |

### 4. Universal APK & Side-by-Side Coexistence
- One APK adapts automatically: Android TVs, boxes, and projectors get the 10-foot D-pad UI, while Android phones and tablets keep upstream's touch UI.
- Installed as **`PiliPlus TV`** (`com.lemontea.piliplus.tv`), coexisting side-by-side with `com.example.piliplus` and `com.lemontea.piliplus`.

---

## Download & Installation

Download the APK matching your device architecture from [Releases](https://github.com/liweichen6/PiliPlus-LemonTeaV/releases/latest):

| Device Type | Recommended APK | Notes |
| --- | --- | --- |
| **64-bit Android TV / TV Box / Phone & Tablet** | `app-arm64-v8a-release.apk` | Shield TV, Chromecast 4K, modern 64-bit boxes, and most phones/tablets |
| **32-bit Smart TV / Projector / TV Stick** | `app-armeabi-v7a-release.apk` | Most smart TVs and projectors run 32-bit Android; pick this if `arm64-v8a` won't install |
| **Emulator / x86_64 Device** | `app-x86_64-release.apk` | x86_64 Android TV or mobile emulators |

- Current release tag format: **`v2.2.1-fork.6453`** (`v<upstream_version>-fork.<commit_count>`).
- The in-app updater (**Settings → About → Check for Updates**) points directly to this repository for in-place upgrades.

---

## Notes & Known Limitations

- **TV `图像比例` = `自动` 3/4-width hardware cap on narrow videos**: On tested TV hardware, leaving system `图像比例` on `自动` constrains videos narrower than 16:9 to the middle 3/4 of the window. The app enables `适配电视的图像比例「自动」` by default so `自动`, `限制`, and `4:3` render correctly, but `拉伸` and `16:9` cannot exceed that hardware box. For full-bleed `拉伸`/`16:9`, switch the TV's `图像比例` to `16:9` and turn the app toggle off.
- **Features unavailable on the ExoPlayer video plane**: mpv shaders and upscaling, volume above 100%, image flip, and screenshots of Dolby Vision and HLG pictures (phones can capture SDR qualities, and HDR 真彩 (HDR10) from Android 14 on, as an Ultra HDR JPEG; a long press on the screenshot button saves a clip as WebP, an MP4 with sound, or a Motion Photo).
- **Maintenance scope**: This fork is maintained primarily for personal use and verified on a limited set of physical devices (one 32-bit MediaTek Android TV and Snapdragon Android phones).

---

## Upstream Sync, Releases & Developer Docs

Upstream changes from [`bggRGjQaUbCoE/PiliPlus`](https://github.com/bggRGjQaUbCoE/PiliPlus) are synced manually via CI-gated pull requests, and releases are published by hand only after all checks pass.

- Building, signing & upstream sync: [docs/tv/README.en.md](docs/tv/README.en.md) ([中文](docs/tv/README.md))
- Full documentation index: [docs/tv/INDEX.md](docs/tv/INDEX.md)
- Architecture & invariants: [docs/tv/ARCHITECTURE.md](docs/tv/ARCHITECTURE.md)
- Roadmap & plan: [docs/tv/PLAN.md](docs/tv/PLAN.md)
- Thread ripper design: [docs/thread-ripper.md](docs/thread-ripper.md)

---

## Credits & License

- [bggRGjQaUbCoE/PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus) (GPL-3.0) — upstream project; distributed under the same GPL-3.0 license ([LICENSE](LICENSE)).
- [lemonteaau/PiliPlus](https://github.com/lemonteaau/PiliPlus) — earlier fork base and origin of the initial BTR integration, in-app APK updater, and Android startup improvements.
- [N3urda/PiliPlus-TV](https://github.com/N3urda/PiliPlus-TV) — early inspiration for bringing PiliPlus to Android TV.
- [MrTangLuyao/Bilibili-thread-ripper](https://github.com/MrTangLuyao/Bilibili-thread-ripper) (MIT, [docs/licenses/bilibili-thread-ripper.txt](docs/licenses/bilibili-thread-ripper.txt)) — multi-threaded VOD and live acceleration algorithms.
- [AndroidX Media3](https://github.com/androidx/media) (Apache-2.0) — ExoPlayer playback engine on Android TV, phones, and tablets.
- [OkHttp](https://github.com/square/okhttp) (Apache-2.0) — HTTP client and connection pool for the Kotlin thread ripper.
- [loneshu7/PiliPlusPlus](https://github.com/loneshu7/PiliPlusPlus) (GPL-3.0) — loudness normalization processors and Media3 buffer mapping.
- [Hunter-Clipper/OpenIPTV](https://github.com/Hunter-Clipper/OpenIPTV) (GPL-3.0) — native video layer beneath a transparent Flutter surface.
- [kkren/PiliPlus](https://github.com/kkren/PiliPlus) (GPL-3.0) — loopback-only cleartext network security config.
