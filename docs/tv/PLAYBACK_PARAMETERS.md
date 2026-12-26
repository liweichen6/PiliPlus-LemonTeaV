# Playback Parameters: Media3 ExoPlayer & Kotlin Thread Ripper

Since `M17`, every video and live room on TV plays on **Media3 ExoPlayer** on the video plane; since `M20`, Android phones and tablets default to the same ExoPlayer too (`播放器内核` switches back to mpv). Since `M18.5`–`M18.7`, both ExoPlayer and mpv on Android read through one shared **Kotlin thread ripper** loopback service (`TvRipper*.kt`, `TvRipperLive.kt`, `TvLiveAccel.kt`).

The retired M16 mpv video-plane parameter sweep (`variant/4k-passthrough`, tagged `archive/4k-passthrough`) and its reproduction steps are archived in [`archive/M16_MPV_PARAMETERS.md`](./archive/M16_MPV_PARAMETERS.md). Every measurement below comes from the named device and run; treat them as comparisons, not guarantees for other hardware.

---

## 1. Media3 ExoPlayer Parameters (TV, Phones & Tablets)

ExoPlayer draws into a `SurfaceView` under a see-through Flutter surface ([`ARCHITECTURE.md`](./ARCHITECTURE.md) §2.16).

| Setting | Shipping Value / Rule | Why |
| :--- | :--- | :--- |
| Media3 | `1.11.1`, pinned | Verified across TV and phones; a bump needs a device pass first |
| Buffer keys | **TV**: upstream keys (`缓冲大小` / `缓冲时长` / `直播缓冲大小` / `直播缓冲时长`). **Phone/tablet**: separate `tvExoBuffer*` keys under ExoPlayer | Keeps mpv's own buffer defaults untouched on phones and tablets (`M20.4`) |
| Heap-aware defaults (`M21.7`) | Video: `100 MB` / `180 s` (bytes before time, forward only). Live: `64 MB` / no time limit. On a normal Java heap `< 164 MB`, both sizes default to `max(16 MB, heap - 64 MB)` | Media3 buffers live on Android's Java heap (192 MB on `<physical-tv>`, where ~170 MB ran out in `M17.5a`). Since `M20.18` the app asks for the large heap (512 MB there), and the defaults still follow the normal one (`getMemoryClass`). User-set values are never clamped. The time is playing time, the same at every speed (`TvExoLoadControl`; Dart scaled it once more until `M27.9`) |
| Start & restart thresholds | `1 s` buffered to start, `2 s` after a rebuffer, or half the live offset | `DefaultLoadControl` rule, kept |
| Live start | Three target durations from the live edge (~`3 s`) | `LiveEdgePlaylistParserFactory` strips Bilibili's `#EXT-X-START:TIME-OFFSET=0` so rooms stop falling out of their 7-second window (`M17.12`, `R35`) |
| Detached surface (`M20.5`) | Kept on Media3's detached surface on API 35+ **when** the decoder reports `feature-detached-surface != 0`; released with the surface on TV and where `feature-detached-surface = 0` | Keeps decoders alive across Home / split screen where supported; `<phone>` reports `feature-detached-surface = 0`, so Home releases there (`DEVICES.md` §3) |
| Retries & fail closed | Video: `3` retries (`4`, `6`, `10 s`); live: `5` retries (`4 s`, or immediate on behind-live-window); then one fresh play link for a video (immediate on direct 403); then the failure screen | Never falls back to mpv (`C26`) |
| Codec selector & fallback | Media3 default selector; no decoder fallback; tunneling, frame-rate requests, and placeholder surface **off** | Prevents EGL / GPU decode fallback on `<physical-tv>` |
| Decoder's operating rate (`M20.12`) | The frame rate times the speed, up to what the decoder declares for the video's size (`TvExoRules.rateCap`): on `<physical-tv>` 60 at 4K on every codec, 杜比视界 included, and 120 at 1080p (AVC and HEVC), on the phones 240 at 4K; `60` where it declares nothing useful. A decoder that names no frame rates goes by its 4K performance point: at 1080p and below, 4K at 60 gives `240`, at 120 `480` and at 240 `240` (`M27.21`). The video's own frame rate isn't capped. A new decoder is made with it, but for a player's first and the one after a decoder failure | `<physical-tv>` ends a decoder that is asked for more than it has (`DEVICES.md` §2) |
| 倍速 with 直通 sound (`M20.17`) | 杜比全景声, E-AC-3 and the other undecoded kinds go out as they are at 1x only. At any other speed they are decoded to PCM where the device has a decoder; where it has none, the speed is refused and stays 1x (`TvExoRules.speedPath`). Each open asks for the 倍速 again (`M27.21`). A decoder that fails there refuses the speed for the rest of that open only (`M27.22`). Up to 2x the PCM output made at such a pick plays once it holds 0.1 s of its 0.5 s (`M20.19`, `TvExoRules.startMs`; checked on `<physical-tv>` 2026-12-24). 3x held for more than about 2.5 s with 杜比全景声 stutters on the TV, whose decoder is slower than that | Only PCM can be sped up; Media3 undoes the speed of any other sound without a word |
| 4K & Dolby Vision checks | 4K checked by declared decoder ranges; Dolby Vision only through a Dolby Vision decoder declaring the stream's profile; `仍要尝试` offered for every refused stream (`M21.6`) | Bilibili's 3996-wide 4K fails Media3's performance-point check on `<physical-tv>`'s decoders |
| Direct `Range` header | `Range: bytes=0-` for direct video requests starting at byte 0 | `upos-sz-mirrorcosov` returns 567 without it |

---

## 2. Kotlin Thread Ripper Parameters (`TvRipper*.kt`, `TvRipperLive.kt`, `TvLiveAccel.kt`)

Design and upstream sync notes are in [`../thread-ripper.md`](../thread-ripper.md).

| Area | Shipping Value / Rule | Reason |
| :--- | :--- | :--- |
| Concurrency | Auto ON by default (`16` start, scales `8–64`); manual default `8` (`4–128`). `海外节点` OFF by default (mainland CDN nodes) | Matches BTR upstream defaults; mainland nodes avoid cold/4K cache misses overseas |
| HTTP stack | Shared OkHttp `ConnectionPool` across VOD (`TvRipperProxy.kt`) and live (`TvLiveOkHttp` / `TvLiveAccel.kt`) | Reuses TLS/TCP connections and avoids per-socket Dart overhead |
| Start-up probing & prewarm (`M18.3`) | `128 KiB` probe from byte 0 (3 copies sent simultaneously, streamed as bytes arrive); 2 prewarm 1-byte connections per race node while index is read; 8 extra connections to the probe winner once headers arrive | Cuts `am->firstFrame` and resume-start tails on `<physical-tv>` |
| Steady-state pacing (`M18.5`) | Once buffer ≥ `20 s`: video requests paced at `1.25×` video bitrate (`TvRipperPace.kt`), a piece at most `4 s` after the last and `4 s`' worth at most (`64 KiB` or more; `M27.5`), lead capped at `12 MiB` video / `2 MiB` audio. Once buffer ≥ `10 s`: coalesce writes to `256 KiB`, for `2.5 s` after the last write at most (`M27.5`), video pieces sized ~2 s (`256 KiB–1 MiB`), hedge timer `250 ms` | Cuts ripper CPU per MiB while keeping playback headroom; the two limits keep bytes coming within Media3's `8 s` read timeout, after which it fetches again what the ripper held (0 of 9 plays of a still stretch timed out on `<physical-tv>`, against 8 of 9 before; 2026-12-25). Not when a paced piece's first two nodes are both silent: `8.3–9.8 s` on the JVM |
| Hedging & stall guards (`M18.3`) | Unprobed nodes limited to 1 trial copy at a time; under `10 s` buffer, third copy replaces stalled silent copy after `1.5×` avg TTFB, and all-silent piece moves to next batch after `2 s` (`≥ 3×` avg TTFB), also one asked for while the buffer held more (`M27.5`) | Prevents 5.5 s timeouts from causing 4.7 s 4K stalls |
| Fast 403 (`M23.1`) | All usable candidates refusing (403/404/410) or passed `deadline` with refused race → immediate `403` / socket close on that track | Cuts dead-link recovery on ExoPlayer from ~2 min 10 s to ~6–7 s |
| Live accel (`M18.6`, `M19.2`) | HLS fMP4 only (FLV/TS/VOD direct); 2-copy race (`400 ms`, `150 ms` when waiting, `1200 ms` speculative); prefetch up to `3` (1 when waiting), cache `32` segs / `45 s` / `32 MiB`; nothing fetched ahead once a paused ExoPlayer asked for no new segment in `10 s` and its next one has left the playlist, and the last `4` at once on a resume, from a playlist at most `3 s` old (`M27.6`); `upos-` hosts of 自定义节点 left out (`M27.6`); `LiveEdgePlaylistParserFactory` strips `#EXT-X-START` | Serves both ExoPlayer and mpv on Android; ~`+1 pp` CPU overhead on `<physical-tv>` |

---

## 3. Media3 vs. mpv on the Video Plane (4K60, `<physical-tv>`)

| Stream | Player | Played | Video dropped | Layer fps | Long intervals | UI fps |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| AVC | mpv, 4-frame queue (M16) | 610 s | 0.3 % | | | 48.2 |
| AVC | Media3 (`M17.4`) | 699 s | 0.18 % | 56.9 | 5.2 % | 49.9 |
| AVC | Media3, shipped (`M17.12`) | 13.3 min | | 56.6 | 5.7 % | |
| AV1 | mpv, 4-frame queue (M16) | 610 s | 0.16 % | | | 54.7 |
| AV1 | Media3 (`M17.4`) | 717 s | 0.06 % | 58.0 | 3.2 % | 58.0 |
| AV1 | Media3, shipped (`M17.12`) | 10.9 min | | 58.1 | 3.3 % | |

* `M17.12` measured the video layer only (`tool/tv_m17/`); Media3's dropped-frame count goes to `播放信息`.

---

## 4. M18 Before and After (Kotlin Thread Ripper, `<physical-tv>`)

Final M18 build (`M18.7`, `ceb709d00`, 2026-12-21, Kotlin ripper with Dart engine removed in PR #159) against `M18.1` (Dart ripper, 2026-12-11), both with `线程撕裂者` on and Impeller enabled. Ripper CPU columns include `Okio Watchdog` (`+GC/JIT` in parentheses).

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

---

## 5. Reproducing Measurements on `main`

For ExoPlayer and Kotlin ripper runs on `<physical-tv>`, use `tool/tv_m17/` and `tool/tv_m18/` (follow [`DEVICES.md`](./DEVICES.md) rules — `无痕模式` ON, `health.sh quick` between heavy runs, sleep the TV afterwards):

```bash
export ANDROID_SERIAL=<address> M12_RUNS=.scratch/<run>

# 1. Check media service health
./tool/tv_m17/health.sh quick

# 2. Guarded run (URL or '-' to drive by hand; stops dev app if video leaves the video plane)
./tool/tv_m17/run.sh <name> <secs> <url-or-dash>

# 3. Summarize the run (takes run names only; reads M12_RUNS from the environment)
./tool/tv_m17/report.sh <name>
```

For start-up and seek tracing (`W1`–`W5`), apply the temporary diagnostic patches in `tool/tv_m18/` (`start_trace.patch`, `no_opener.patch`) in a device worktree only; never commit them applied.
