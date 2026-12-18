> **Disclaimer**: This repo is entirely a product of wish coding, primarily completed by Argon at the beginning, then some 3.8 Flash and Opus/Sonnet 5.5 later.

<div align="center">
    <img width="160" height="160" src="assets/images/logo/logo.png" alt="PiliPlus TV logo">
    <h1>PiliPlus TV (Android TV + Overseas Acceleration)</h1>
    <p><a href="README.md">中文</a> | English</p>
    <p>A third-party Bilibili client engineered for <strong>Android TV D-pad navigation</strong> and <strong>overseas multi-threaded streaming acceleration</strong>.</p>
    <p>Built on top of <a href="https://github.com/lemonteaau/PiliPlus">lemonteaau/PiliPlus</a> (featuring <a href="https://github.com/MrTangLuyao/Bilibili-thread-ripper">Bilibili-thread-ripper / BTR</a>) and <a href="https://github.com/bggRGjQaUbCoE/PiliPlus">PiliPlus</a>, powered by a <strong>Three-Tier Decoupled TV Control Layer</strong> that syncs cleanly with upstream every week.</p>
</div>

---

## Key Features

### 1. Native-Grade Android TV & 10-Foot D-Pad Experience
- **2D Spatial Directional Focus Engine (`TvFocusTraversalPolicy`)**:
  - Smooth, predictable D-pad navigation across video grids, sidebars, settings lists, and dialogs, paired with a high-contrast focus ring (`#FFFFD166`) rendered on an isolated zero-rebuild `RepaintBoundary` layer.
  - **Multi-Layer Inline Sheet Focus Isolation & LIFO Promotion/Restoration**: Deep integration with `MiniScaffold` multi-layer inline bottom sheets (`Comment Details` / `Reply Dialog` / `Episodes` / `AI Summary`), auto-promoting focus on open, isolating underlying pages, and restoring focus to the trigger on dismissal.
  - **Pinned/Floating Sliver Header Smooth Scrolling & D-Pad Exit**: Full support for `SliverPinnedHeader` and `SliverFloatingHeaderWidget` — upward D-pad scrolling is never prematurely hijacked by pinned headers, with dual-coordinate directional exits.
  - **Embedded Comment Action Stepping**: Pressing D-pad Right on a comment card steps directly into its embedded action buttons (`Reply`, `View Thread`, `Like`, etc.), pressing Left steps back to the card, while Up/Down continues smooth single-card scrolling.
- **10-Foot Fullscreen & Split-Screen Player HUD (`TvPlayerHud`)**:
  - Dedicated TV On-Screen Display (OSD) overlay with D-pad transport controls for **Play/Pause, Previous/Next Episode, Episode/Part Picker, Video Quality, Playback Speed, Aspect Ratio, Danmaku Toggle, and Danmaku Settings**.
  - **Virtual Seek Target Accumulator**: Press Left/Right for `-10s / +10s` steps, or hold/rapid-press for smooth `1x → 2x → 3x` (`10s / 20s / 30s`) progressive scrubbing decoupled from hardware decoder latency.
  - **Hold-Select for 3.0x Temporary Speed**: Hold the remote `OK`/`Enter` key during playback for a `3.0x` temporary speed boost (`3.0倍速中`) and release to restore normal speed; a short press toggles Play/Pause.
  - **Remote Hold-to-Triple-Like**: Supports Like, Coin, and Favorite actions from the HUD—hold the Select/OK key on Like to trigger a **Triple-Like (一键三连)**.
  - **Split-Screen Quick Strip**: Top quick-action bar in detail view for instant fullscreen entry or episode switching.
- **Thoughtful TV Platform Adaptations**:
  - **Automatic QR Code Login Tab**: Automatically switches `LoginPage` to the QR-code tab on TV so you can sign in with your phone without typing on a remote.
  - **On-Demand Soft Keyboard Gate**: Traversing across `TextField`s with D-pad arrows never pops up the system IME until you explicitly press `OK`/`Enter`.
  - **Dialog Focus Handoff**: Dialogs shown above the app, such as the 🎉 update dialog opened from Settings → About → Version, take D-pad focus and the focus ring when they open, keep the page behind them unreachable, and hand focus back to the control that opened them when closed.
  - **Wired Ethernet Broadband Recognition**: Treats `ConnectivityResult.ethernet` as high-speed broadband on TV so 1080P+/4K streams are selected by default.
  - **TV Defaults**: On TV launches, fills in TV-optimal preferences that are not set yet (landscape layout, side navigation rail, dark theme, `1.2x` text scale, and `300dp` card width) without overwriting anything you changed. The player HUD depends on the **启用键盘控制** (Keyboard Control) switch, so keep it on.
- **Universal APK (Adaptive TV + Mobile Runtime)**:
  - The exact same APK automatically activates the TV control layer on **Android TVs, TV boxes, and projectors**. On **Android phones and tablets** it keeps standard touch-mode PiliPlus, and plays videos and live rooms on ExoPlayer by default (next section); `设置 → 音视频设置 → 播放器内核` switches back to mpv.
- **Independent Package ID (`com.lemontea.piliplus.tv`)**:
  - Installed as **`PiliPlus TV`** (`com.lemontea.piliplus.tv`), allowing side-by-side coexistence with both official PiliPlus (`com.example.piliplus`) and LemonTea PiliPlus (`com.lemontea.piliplus`) on the same device.

### 2. Built-in Overseas Multi-Threaded Video Acceleration (BTR)
- **Faster Overseas Playback**: Splits video streams into chunks and downloads concurrently across multiple CDN nodes, significantly reducing buffering on overseas connections and 4K/high-bitrate streams (see [docs/thread-ripper.md](docs/thread-ripper.md)).
- **Works Out of the Box**: Enabled by default with overseas CDN nodes pre-selected.
- **Supports UGC & Bangumi/Movies**: Accelerates both regular videos and PGC episodes/movies/documentaries (excluding DRM-protected or preview-only streams and live streams).

#### Acceleration Settings
Located under **Settings → Audio & Video Settings** (changes take effect on the next video load):

| Setting | Default | Description |
| --- | --- | --- |
| Thread Ripper (线程撕裂者) | On | Master switch; turn off to use standard single-connection playback |
| PGC Acceleration (剧集加速) | On | Enable multi-threaded downloading for anime, movies, and documentaries |
| Overseas Nodes (海外节点) | On | Optimized for overseas networks; turn off if located in mainland China |
| Auto Concurrency (自动并发数) | On | Starts at 16 threads and dynamically scales between 8–64 threads based on buffering |
| Concurrency (并发数) | 8 | Fixed thread count (4–128) when Auto Concurrency is disabled |
| Custom Nodes (自定义节点) | Empty | Optional override to restrict downloads to specific CDN hosts |

### 3. ExoPlayer on TV: 4K, HDR and Dolby Vision
- **One player on TV, with no setting**: on a TV, every video and live room plays on Media3 ExoPlayer, drawn on the TV's own video plane under the app's UI, so 4K, HDR 真彩 (HDR10) and 杜比视界 (Dolby Vision) play in their real mode where the TV supports them.
- **Android phones and tablets use ExoPlayer by default too**: videos and live rooms play on the same ExoPlayer, with HDR 真彩 and 杜比视界 in their real mode where the screen supports them; `播放器内核` switches back to mpv (once every video and live page is closed). The quality, codec, 播放信息 and 画面比例 panels say what plays and why not, and the failure screen takes a tap to retry or lower the quality. iOS and desktop keep mpv.
- **Only what plays is offered**: qualities and codecs this TV's decoders or display can't play are greyed with the reason (for example `4K 超高清（HEVC 5.2 超出解码器 5.1）`), and `仍要尝试` tries one anyway. A failure ends on the player's failure screen after a few retries; it never falls back to another player. `设置 → 音视频设置 → 解码能力` lists what this TV declares.
- **音量均衡 (loudness)**: `关闭` / `标准` (−14 LUFS) / `高动态` (−24 LUFS) / `动态压缩` / `自定义`, also from the player's menu. Dolby audio passes through to the TV undecoded and isn't balanced.
- **Buffer**: on TV, `缓冲大小` defaults to 100 MB, `缓冲时长` to 180 s and `直播缓冲大小` to 64 MB (only where you never set them). ExoPlayer keeps the buffer on Android's Java heap, so each setting shows this device's heap limit; keep the buffer well under it.
- **Not on this path**: mpv's 超分辨率 and shaders, volume above 100 %, flips and custom ffmpeg normalization. The audio page, live photos and the WebP capture still use mpv.

---

## Known Issues

> [!NOTE]
> **4K, HDR and Dolby Vision play on the TV's video plane.** On the one MediaTek MT9690 TV tested, 4K60, HDR 真彩, 杜比视界 and a 1440 × 2560 live room play on ExoPlayer with no freeze or shutdown. Releases before ExoPlayer (on mpv) could freeze that TV at 4K, and 4K60 or 2K+ live streams could shut it down; if you're on one of those, keep `默认画质` at 1080P 60帧.
>
> - The TV default for videos is still **1080P 60 fps** (and **原画** for live rooms). Pick 4K in the player and it's saved as the new default.
> - Only this one physical TV has been tested.

- **On the TV's 图像比例 自动, narrow videos are at most 3/4 of the screen wide.** On the TV tested, `设置 → 显示和声音 → 屏幕 → 图像比例` on `自动` (its default) draws any video narrower than 16:9 in the middle 3/4 of the app's window. The app's `适配电视的图像比例「自动」` (in `音视频设置`, on by default on MediaTek TVs) makes up for it, so 自动, 限制 and 4:3 are right, but 拉伸 and 16:9 stop at that 4:3 area (`M19.1` in `docs/tv/PLAN.md`). To have them fill the screen, set the TV to `16:9` and turn the switch off.
- **Live rooms don't go through BTR.** A high-bitrate live room (for example a 1440 × 2560 原画) can keep reloading on a slow overseas connection; pick a lower quality. Live acceleration is planned (`M19.2`).
---

## Download & Installation

Download the APK matching your device's CPU architecture from [Releases](https://github.com/liweichen6/PiliPlus-LemonTeaV/releases/latest):

| Device Type | Recommended APK | Notes |
| --- | --- | --- |
| **64-bit Android TV / TV Box / Phone & Tablet** | `app-arm64-v8a-release.apk` | For Shield TV, Chromecast 4K, modern 64-bit TV boxes, and most phones/tablets |
| **32-bit Smart TV / Projector / TV Stick** | `app-armeabi-v7a-release.apk` | **Most physical smart TVs and projectors run a 32-bit OS; choose this if `arm64-v8a` fails to install** |
| **Android Emulator / x86_64 Device** | `app-x86_64-release.apk` | For x86_64 Android TV or mobile emulators |

---

## Automated Upstream Sync & Updates

Since 2026-11-29 this repository follows [`bggRGjQaUbCoE/PiliPlus`](https://github.com/bggRGjQaUbCoE/PiliPlus). The thread ripper (BTR) from [`lemonteaau/PiliPlus`](https://github.com/lemonteaau/PiliPlus), which it followed before, is kept as this repository's own code. The weekly sync on GitHub Actions (every Saturday at `16:16 UTC`) is paused since 2026-11-19 until the owner turns it on again; meanwhile upstream changes come in by hand, and releases are published by hand from `main`, each after the TV checks pass.

- Release versions follow the format `2.1.6.2-fork.5720` (`<upstream_version>-fork.<commit_count>`).
- In-app update checks (**Settings → About → Check for Updates**) point directly to `liweichen6/PiliPlus-LemonTeaV`.

---

## TV Architecture & Developer Documentation (`docs/tv/`)

All Android TV functionality is isolated into a **Three-Tier Decoupled TV Control Layer** (`lib/tv/*`, build-time patches in `lib/scripts/tv_*.patch`, and small hooks in about 16 upstream files). Full documentation is available in `docs/tv/`:

| Document | Description |
| :--- | :--- |
| [**docs/tv/README.en.md**](docs/tv/README.en.md) ([中文](docs/tv/README.md)) | **TV module overview, upstream sync guide (GitHub Actions & local CLI), local APK build guide, and signing setup** |
| [**docs/tv/ARCHITECTURE.md**](docs/tv/ARCHITECTURE.md) | **Three-Tier Decoupled TV Control Layer specification**, performance & hardening mechanisms (`F1`–`F9`, `M6`–`M13`), ExoPlayer on TV (§2.16), and 27 preserved TV invariants (`C1`–`C23`, `C25`–`C28`) |
| [**docs/tv/REVIEW.md**](docs/tv/REVIEW.md) | **Comprehensive Android TV layer review**: file-by-file engineering audit, technical observations (`R1`–`R41`), and upstream merge risk matrix |
| [**docs/tv/PLAN.md**](docs/tv/PLAN.md) | Complete milestone, epic, and task roadmap across Phase 1 (Foundation), Phase 2 (Optimization), and Phase 3 (Remediation) |
| [**docs/tv/PROGRESS.md**](docs/tv/PROGRESS.md) | Task-by-task changelog, performance benchmark tables, and dual-device verification logs |
| [**docs/thread-ripper.md**](docs/thread-ripper.md) | Architecture and adaptive concurrency design of the Bilibili-thread-ripper (BTR) engine |

---

## Acknowledgements & License

- [bggRGjQaUbCoE/PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus): The core upstream project, licensed under [GPL-3.0](LICENSE) (this repository is distributed under the same license).
- [lemonteaau/PiliPlus](https://github.com/lemonteaau/PiliPlus): Upstream fork integrating overseas multi-threaded video acceleration (BTR).
- [N3urda/PiliPlus-TV](https://github.com/N3urda/PiliPlus-TV): Source of inspiration — originally intended to merge `lemonteaau` into it, but as fixing one issue kept uncovering more, decided to rebuild from scratch onto `lemonteaau` instead.
- [MrTangLuyao/Bilibili-thread-ripper](https://github.com/MrTangLuyao/Bilibili-thread-ripper): Origin of the multi-threaded streaming proxy concept, licensed under MIT (see [docs/licenses/bilibili-thread-ripper.txt](docs/licenses/bilibili-thread-ripper.txt)).
- [AndroidX Media3](https://github.com/androidx/media): ExoPlayer, the TV's player, licensed under Apache-2.0.
- [loneshu7/PiliPlusPlus](https://github.com/loneshu7/PiliPlusPlus) (GPL-3.0): the 音量均衡 processors and the mapping of the buffer settings onto Media3, adapted in `TvExoAudio.kt` and `TvExoLoadControl.kt`.
- [Hunter-Clipper/OpenIPTV](https://github.com/Hunter-Clipper/OpenIPTV) (GPL-3.0): the video layer under a see-through Flutter surface, adapted in `TvExoPlayer.kt` and `lib/tv/tv_exo_view.dart`.
- [kkren/PiliPlus](https://github.com/kkren/PiliPlus) (GPL-3.0): cleartext to the local proxy only (`network_security_config.xml`). The ExoPlayer work in kkren's, yifgu's and AvalonUltra's forks and PiliPlus pull request 2145 informed the design (`docs/tv/M17_MEDIA3_STUDY.md`).
