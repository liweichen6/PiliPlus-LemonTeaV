# Playback Parameters on the Video Plane

Since M17, every video and live room on TV plays on Media3 ExoPlayer, on the video plane (see "Media3 on the Video Plane" below). The rest of this page is M16's: what was tried on `<physical-tv>` (MediaTek MT9690) to make 4K60 play well on mpv's video plane, what each option did, and which ones became settings. These are the numbers behind `TvVideoPlane`'s defaults on `variant/4k-passthrough`. The story around them is in [`PROGRESS.md`](./PROGRESS.md) (M16) and [`M12_CRASH_DEBUG.md`](./M12_CRASH_DEBUG.md).

Every number comes from one TV, in one session. Treat them as a comparison, not a guarantee for other TVs.

## How It Was Measured

* **Setup**: a `-Pdev` release build with [`tool/tv_m16/logging.patch`](https://github.com/liweichen6/PiliPlus-LemonTeaV/blob/archive/4k-passthrough/tool/tv_m16/logging.patch) applied, a warm TV, real bilibili streams through the thread ripper, and danmaku on. Each option ran on a fresh start, 90 s measured after 30 s of settling.
* **mpv's counter**: `frame-drop-count`, as a share of the frames due at 59.94 fps.
* **What reached the screen**: `dumpsys SurfaceFlinger --latency` on the video layer gives the time each frame was presented, 127 frames at a time, sampled 8 times per run. `Layer fps` is their average. `Long intervals` is the share of gaps over 25 ms, against 16.7 ms for a clean frame.
* **Why both**: mpv's counter can be switched off without fixing anything (`framedrop=no`, below), and the layer's timing can't.
* **Path check**: every run on this page had `hwRender:1, gdec:0` in the decoder's log, with the 4K layer composed as `DEVICE`.

## Results

### 4K60 AV1, Real Stream

| mpv option | mpv dropped | Layer fps | Long intervals | Verdict |
| :--- | :--- | :--- | :--- | :--- |
| Baseline, `video-sync=display-resample` | 8.0 % | 52.0 | 10.3 % | |
| The same, repeated at the end of the batch | 5.7 % | 52.2 | 9.7 % | The drift between identical runs is about 2 points |
| `video-sync=audio` | 7.2 % | 52.7 | 9.3 % | No effect |
| `video-latency-hacks=yes` | 7.0 % | 52.0 | 11.0 % | No effect |
| `framedrop=no` | 0 % | 54.4 | 10.3 % | Hides the drops: the layer barely moves |
| `vd-queue-enable=yes`, 1 frame | 1.1 % | 55.1 | 6.8 % | Helps |
| `vd-queue-enable=yes`, 2 frames | 0.2 % | 57.1 | 5.1 % | Helps more |
| **`vd-queue-enable=yes`, 4 frames** | **0.3 %** | **58.7** | **2.1 %** | **Adopted** |
| `vd-queue-enable=yes`, 8 frames | Not run | | | The media service hung first; see below |

Why the queue works: with no queue, mpv decodes on the thread that also runs its core. A decode thread lets frames be ready ahead of the moment they're due.

### 4K60 AVC, Real Stream

| mpv option | mpv dropped | Layer fps | Long intervals |
| :--- | :--- | :--- | :--- |
| No queue | 1.0 % | 54.9 | 7.5 % |
| Queue, 2 frames | 0.4 % | 56.2 | 6.1 % |

The first AVC comparison was thrown away. Its position sat at the end of the video, so nothing was playing. `tool/tv_m16/sweep_summary.py` now says so instead of reporting a rate.

### Ten-Minute Runs, Final Settings (4-Frame Queue)

| Stream | Played | mpv dropped | UI fps | Before the queue |
| :--- | :--- | :--- | :--- | :--- |
| 4K60 AVC | 610 s | 125 (0.3 %) | 48.2 | 1.6 % over 628 s |
| 4K60 AV1 | 610 s | 59 (0.16 %) | 54.7 | 6.6 % over 630 s |

### UI Frame Times, Plane Against Texture

At 1080p, danmaku on, 90 s each. These show what Hybrid Composition costs, and no mpv option changes them.

| Video | Path | UI fps | Frames over 16.7 ms | Frame total, p50 | Frame total, p90 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Moderate danmaku, 1080P60 | Plane | 54.7 | 26.4 % | 13.9 ms | 21.5 ms |
| Moderate danmaku, 1080P60 | Texture | 59.3 | 13.5 % | 8.6 ms | 15.4 ms |
| Heavy danmaku, 1080P | Plane | 42.3 | 85.7 % | 24.0 ms | 41.6 ms |
| Heavy danmaku, 1080P | Texture | 56.1 | 26.8 % | 10.4 ms | 25.6 ms |

## Which Options Became Settings

| Option | Decision | Why |
| :--- | :--- | :--- |
| `vd-queue-max-samples` | **Setting**, `视频直通解码队列`: 关闭, 1, 2 or 4 帧, default 4 | The one option that changed the result, and a TV with a different decoder may want a different size. Only tested sizes are offered. Frames held from this decoder can deadlock it (`M12_CRASH_DEBUG.md`, finding 1), so a larger number isn't merely slower. A stored value that isn't one of these falls back to 4 |
| `video-sync` | Already a setting upstream (`视频同步`) | No effect here. Left alone |
| `framedrop` | Not a setting | `no` only hides drops, which would read as a fix |
| `video-latency-hacks` | Not a setting | No effect |
| `vo` | **Never a setting** | Anything but `mediacodec_embed` is the path that panics the TV |
| `hwdec` | **Never a setting** | Pinned to `mediacodec`: the default can fall back to software, which this output can't show |
| `androidAttachSurfaceAfterVideoParameters` | **Never a setting** | It's what keeps Flutter's texture away from mpv |

There's deliberately no free-form box for mpv options. It could set `vo` and walk around everything that keeps 4K off the GPU.

## Media3 on the Video Plane (M17)

ExoPlayer draws into a `SurfaceView` under a see-through Flutter surface (`ARCHITECTURE.md` §2.16). Its settings, and why (`PLAN.md`, `M17.2` and `M17.6`):

| Setting | Value on TV | Why |
| :--- | :--- | :--- |
| Media3 | 1.11.1, pinned | 1.12.0 wasn't stable by `M17.12` (2026-11-18); a switch needs a device run first |
| Buffer, video | 缓冲大小 100 MB and 缓冲时长 180 s, bytes before time, forward only | Media3 keeps it on the Java heap, 192 MB on this TV, where about 170 MB ran out (`M17.5a`). The app's own settings, filled on TV only when unset |
| Buffer, live | 直播缓冲大小 64 MB, 直播缓冲时长 no limit | Upstream's 0 for 直播缓冲大小 would mean twice 缓冲大小. Both sizes are caps: on a heap under 164 MB the defaults are the heap less 64 MB, at least 16 MB (`M21.7`) |
| Start and restart | 1 s buffered to start, 2 s after a rebuffer, or half the live offset | `DefaultLoadControl`'s rule, kept |
| Live start | Three target durations from the live edge (about 3 s) | Bilibili's playlists ask for the oldest segment (`#EXT-X-START:TIME-OFFSET=0`) of a seven-second window, which fell out of it at the first delay; the tag is dropped (`M17.12`) |
| Retries | A video 3, at 4, 6 and 10 s; a live room 5, at 4 s, or at once when it falls out of its window; then a fresh play link for a video; then the failure screen | Fail closed: never to mpv (`M17.6`, decision 4) |
| Codec selector | Media3's default; no decoder fallback | The one change other forks tied to a black picture was a custom selector |
| 4K check | The decoder's declared ranges | Bilibili's 3996-wide 4K fails Media3's performance-point check on this TV's decoders |
| Dolby Vision | Only through a Dolby Vision decoder that declares the stream's profile | Profile 5 has no other decoder |
| Tunneling, frame-rate requests, placeholder surface | Off | A decoder must never run on an EGL surface on this TV |
| `Range` on byte 0 | `bytes=0-` for a direct video request | `upos-sz-mirrorcosov` answers 567 without it |

### Media3 Beside mpv, 4K60 on the Plane

| Stream | Player | Played | Video dropped | Layer fps | Long intervals | UI fps |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| AVC | mpv, 4-frame queue (M16) | 610 s | 0.3 % | | | 48.2 |
| AVC | Media3 (`M17.4`) | 699 s | 0.18 % | 56.9 | 5.2 % | 49.9 |
| AVC | Media3, the build (`M17.12`) | 13.3 min | | 56.6 | 5.7 % | |
| AV1 | mpv, 4-frame queue (M16) | 610 s | 0.16 % | | | 54.7 |
| AV1 | Media3 (`M17.4`) | 717 s | 0.06 % | 58.0 | 3.2 % | 58.0 |
| AV1 | Media3, the build (`M17.12`) | 10.9 min | | 58.1 | 3.3 % | |

* `M17.12` measured the video layer only (`tool/tv_m17/`); Media3's dropped-frame count goes to 播放信息 and isn't logged.
* No Media3 option was swept as mpv's were: the video was already at or better than M16's, and what's left is the UI at 4K and the waits, which M18 measures.
* On this TV, the video plane draws a source narrower than 16:9 squeezed when the TV's 图像比例 is 自动 (`PLAN.md`, `M19.1`). No player setting changes that.

## M18 Before and After (Kotlin Thread Ripper, `<physical-tv>`)

Final M18 build (`M18.7`, `ceb709d00`, 2026-12-21, Kotlin ripper with Dart engine removed in PR #159) against `M18.1` (Dart ripper, 2026-12-11), both with 线程撕裂者 on and Impeller enabled. Ripper CPU columns include `Okio Watchdog` (`+GC/JIT` in parentheses).

| Scenario | Metric | `M18.1` (Dart) | `M18.7` (`ceb709d00`, Kotlin) | `M18.2` Bar |
| :--- | :--- | :--- | :--- | :--- |
| 1080p heavy danmaku (`T1`, 131 s, `n=1`) | Flutter fps / UI p50, p90 | 43.8 fps / 13.5, 29.5 ms | **59.4 fps / 9.2, 13.3 ms** | ≥ `M18.1` |
| 1080p heavy danmaku (`T1`) | Main / ripper+OkHttp+Okio CPU | 51.5 % / — | **14.6 % / 7.3 %** (8.0 %) | — |
| 4K DV P8 heavy danmaku (`T2`, 132 s × 2) | Flutter fps | 29.0 / 33.6 fps | **58.3 / 58.2 fps** | ≥ 50 fps |
| 4K DV P8 heavy danmaku (`T2`) | UI p50 / p90 | p90 44–57 ms | **10.8 / 20.0 ms**, **11.2 / 19.3 ms** | p90 < 25 ms |
| 4K DV P8 heavy danmaku (`T2`) | Main thread CPU | 51–56 % | **16.5 % / 15.1 %** | < 25 % |
| 4K DV P8 heavy danmaku (`T2`) | Ripper+OkHttp+Okio CPU | 0.6–0.8 core | **0.168 / 0.160 core** (0.188 / 0.180) | < 0.30 core |
| 4K DV P8 heavy danmaku (`T2`) | Rebuffers > 10 s | — | **0 / 0** (1 brief 1.22 s stall at 3.24 s) | 0 |
| 4K DV P8 D-pad (`t2-dv-dpad`, `n=51`) | Key-to-ring p50 / p90 / p99 | p50 96 ms | **50.6 / 79.8 / 144.5 ms** (NR 163.4) | p50 ≤ 64 ms |
| 4K60 AVC (`T3`, 653 s) | Layer fps / present > 25 ms | — | **58.3 fps** (min 55.5) / **2.56 %** (worst 83.6 ms) | 0 rebuffers > 10 s |
| 4K60 AVC (`T3`) | Flutter / UI p50, p90 / main / ripper | — | 56.7 fps / 12.9, 27.4 ms / 16.1 % / 6.8 % (7.5 %) | — |
| 4K60 AV1 (`T4`, 651 s) | Layer fps / present > 25 ms | — | **58.7 fps** (med 58.6, min 57.3) / **2.04 %** (worst 66.6 ms) | 0 rebuffers > 10 s |
| 4K60 AV1 (`T4`) | Flutter / UI p50, p90 / main / ripper | — | 58.4 fps / 12.0, 23.5 ms / 15.8 % / 3.2 % (3.5 %) | — |

* **Java heap peaks** (`dumpsys meminfo`): `T1` end `66.4 MiB` (peak `81.0 MiB`); `T2` end `144.8 / 139.9 MiB` (peaks `147.5 / 144.3 MiB`); `T3` end `140.0 MiB` (peak `154.1 MiB`); `T4` end `126.2 MiB` (peak `132.0 MiB`). `T3` had `150` startup drops in the first `6.7 s` post-`firstFrame` (`0` after); `T4` had `0` drop logs.
* **Starts and seeks (`M18.3`, 2026-12-18, PRs #152/#153)**: `W2` (`1080P 60帧` @ `1:30`) `am->firstFrame` **`3.736 s`** (`M18.1`: `7.86 s`); `W3` (`4K DV` @ `0:00`) `am->playing` **`3.387 s`** (`M18.1`: `6.19 s`); `W4` seek `state 2→canceled` **`53.5 ms`**, `key->firstFrame` **`1.467 s`**.
* **Live acceleration (`直播加速` ON)**:
  * `M18.6` benchmark (PR #158, 2026-12-19, 1080p): `3255/0` rendered/dropped, `{hit:53, joined:59, served:112, hedge:60}`, `28.5 %` CPU vs `27.6 %` baseline (`+0.96 pp`); real-app UI ON `hls=true liveAccel=true` (`1604/0`) vs OFF saved FLV (`1040/0`).
  * `M18.7` >1080p room `1950882354` (`1920x1440` AVC fMP4, 91 s guarded): `3/3 DEVICE`, `4193/0`, `{hit=36, joined=40, served=75, hedge=42}`, layer `59.4 fps` mean (`59.1` med), `TvLiveAccel 3.8 %` (total ripper+OkHttp+Okio `5.8 %`, `7.3 %` w/ GC/JIT), main `1.4 %`, heap `27.9 MiB` (`extra-mem`, end `22.5` / max `31.1 MiB`), `firstFrame 2757 ms`.
  * `M18.7` 1080p room `1961605007` (86 s): `30.0 fps`, `0` drops, `TvLiveAccel 3.5 %` (total `5.1 %`), main `1.3 %`, heap `22.5 MiB`, `firstFrame 3835 ms`.

## Not Tested

* `vd-queue-max-samples=8` or more.
* `vd-queue-max-bytes`, `vd-queue-max-secs` and `hwdec-extra-frames`.
* HDR, Dolby Vision, HEVC and signed-in 2K/4K live streams (`M16.5` put live rooms on the plane and verified signed-out live streams up to 540p plus live-to-1080p-video transitions; signed-in 2K/4K live streams haven't been measured here yet).
* Any TV but `<physical-tv>`.
* Picture smoothness by eye: the numbers show frames arriving, not how it looks on the panel.

## The Media Service Hang

During these runs, after about 9.6 hours of uptime and dozens of starts, `dumpsys media.player` stopped answering and every new process hung on the codec list, including one with none of the app's code. Only a restart cleared it. It began between the 4-frame and 8-frame runs, so the queue was a suspect. 8 force-stopped 4K60 AV1 cycles with the 4-frame queue, and about 90 more minutes of testing, didn't bring it back. The cause is unknown (`PROGRESS.md`, M16.3).

`dumpsys -t 6 media.player` answers in about 0.15 s when healthy, so `tool/tv_m16/stress.sh` checks it after every cycle.

## Reproducing This

Run these on `variant/4k-passthrough`, which has `tool/tv_m16/`. For ExoPlayer on `main`, `tool/tv_m17/run.sh` guards and records a run, opened by URL or driven by hand (`-`), and `tool/tv_m17/report.sh` summarises it.

```bash
git apply tool/tv_m16/logging.patch
./tool/tv_patch.sh apply
ORG_GRADLE_PROJECT_dev=true flutter build apk --release --target-platform android-arm
```

```bash
export ANDROID_SERIAL=<address> M12_RUNS=<folder outside the repository>
SECS=120 ./tool/tv_m16/sweep.sh <video url> base= 'queue=mpv.vd-queue-enable=yes\nmpv.vd-queue-max-samples=4\n'
```

```bash
git apply -R tool/tv_m16/logging.patch
```

* The stream has to be 4K, so pick 4K in the HUD first. Guarded ExoPlayer runs above 1080p go through `tool/tv_m17/run.sh` without asking (`AGENTS.md`); ask before stress runs or unsafe mpv 4K runs, since on the wrong path 4K60 can shut the TV down.
* `sweep.sh` runs each option under the guard in `tool/tv_m16/run.sh`, which stops the dev app if the decoder leaves the video plane.
* Don't commit the logging patch applied. Run logs stay outside the repository.
