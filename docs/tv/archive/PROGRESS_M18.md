# Progress archive: Milestone M18

Archived from [`PROGRESS.md`](../PROGRESS.md) on 2026-12-28 by `M27.14`: the dated log entries for M18 (playback performance on ExoPlayer and the shared Kotlin thread ripper), in their original order. Status rows are in [`PROGRESS_PHASE5_MATRIX.md`](./PROGRESS_PHASE5_MATRIX.md); plan is in [`PLAN_M18.md`](./PLAN_M18.md).

### [2026-11-11] Milestone M18 Added: Video Plane Performance (PiliPlus TVP)
* **Status**: ⏳ Planned, not started. No code.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, the ordering note, a cross-reference in M17, new M18), `docs/tv/PROGRESS.md`.
* **Asked** (the user, 2026-11-11): another milestone plan, for performance on the 4K passthrough variant, which may happen beside M17 or before it.
* **Method**: read the variant's `lib/tv/tv_video_plane.dart`, `TvVideoPlane.kt` and `tool/tv_m16/` from the branch, M16's frame-time tables, [`PLAYBACK_PARAMETERS.md`](../PLAYBACK_PARAMETERS.md), [`M13_BASELINE.md`](./M13_BASELINE.md), the thread ripper's proxy and `canvas_danmaku`'s screen. Nothing was built, run or traced.
* **Found**:
  * M16's own note on the UI loss: raster is only 1–2 ms slower on the plane, and the other 5–14 ms "looks like frames waiting their turn", which was never traced. So the first job is a trace, not a guess.
  * The variant's comment on its platform view: only Hybrid Composition keeps the GPU out of the path, so no other platform-view mode can replace it. Leaving platform views altogether is the only way past its cost.
  * AVC at 4K costs the UI more than AV1 (45–48 fps against 54–55 in M16's runs), unexplained.
  * `canvas_danmaku` drives itself from a ticker, so danmaku means a UI frame on every vsync; with danmaku off and the HUD hidden, how many frames Flutter still draws was never counted.
  * Start, seek and quality-switch times on the plane were never measured.
* **Proposed** (in `PLAN.md`, M18; not agreed yet):
  * **Order**: measure (`M18.1` baseline and the user's list of what feels slow, `M18.2` a trace and the bar, as a gate), then the transparent view (`M18.3` spike, `M18.4` build), then only what the numbers call for (`M18.5` the thread ripper, `M18.6` fewer UI frames, `M18.7` mpv start-up and options), then `M18.8` device pass, soak and docs.
  * **The bar**: 1080p with heavy danmaku and the ripper on at a frame p50 under 16.7 ms and within 2 fps of the texture path; 4K60 at 0.3 % dropped or under with the UI at 55 fps or over; D-pad steps in the player no slower than on the texture; the device check passing.
  * **With M17**: `M17.1`–`M17.3` can run beside it. `M17.4` and `M18.3` settle the same view question, so the second one takes the first one's result.
  * **Size**: about 7–9 working days for the measuring, the view and the close, and 2–6 more if the ripper, frame and mpv tasks are needed.
* **Open input** (owner: user): what feels slow on PiliPlus TVP today (the start of `M18.1`); whether M18 goes before M17's spike, as proposed; agree or change the bar.
* **Next**: `M18.1`, or `M17.1` beside it.

### [2026-11-15] Milestone M18 (Planning): Retargeted to `main` on ExoPlayer; the Variant Frozen
* **Status**: ✅ Done (planning only), by the user's decision after `M17.6` ("Yes, rewrite here"). M18 now works on `main` after M17 lands, and `variant/4k-passthrough` (PiliPlus TVP) is frozen. Nothing in M18 has started.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap rows for M16 and M18, the ordering, M17's relation to M16 and `M17.12`, M18 rewritten), `docs/tv/4K_VARIANT.md` (a frozen note), `docs/tv/PROGRESS.md`. Markdown only.
* **The user's question**: M18 was meant to optimize the variant, but ExoPlayer replaces mpv, so does the variant have reasons to stay, and should M18 optimize `main` instead?
* **Why the variant is frozen**: it was separate because 4K on mpv's video plane rests on media_kit's internals, so an upstream change that still compiles could put 4K60 back on the GPU and shut `<physical-tv>` down. ExoPlayer doesn't rest on them. After M17, `main` plays 4K and 2K+ live on the plane, adds real HDR and Dolby Vision, and has the transparent view (10.3 ms UI p50 with heavy danmaku, against 18–24 ms under Hybrid Composition). The variant keeps only volume above 100 %, custom ffmpeg normalization, and a known-good 4K route. So it gets no new work, stays installed as the fallback through `M17.12`'s soak, and `M17.12` decides with the user whether it retires (proposed) or stays frozen.
* **What changed in M18**:
  * Kept, on ExoPlayer: the baseline and the user's list (`M18.1`), the trace and the bar (`M18.2`), fewer UI frames (`M18.4`, was `M18.6`), the thread ripper (`M18.5`, now a spike of the proxy in its own isolate, then the user's go; `M17.6` left 4K's 22.5 ms UI p50 to it), and the close (`M18.6`, was `M18.8`).
  * New: start-up and seeking on ExoPlayer (`M18.3`), from `M17.4`'s and `M17.5a`'s times (first frame 4.4–5.7 s at a resume position at 1080p, 7.2–10.1 s at 4K with the ripper against 2.9 s direct; seeks 3–15 s).
  * Dropped: the transparent view's spike and build (old `M18.3`–`M18.4`; `M17.8` builds it), Hybrid Composition and its hidden switch, and mpv's options and start-up (old `M18.7`), since no TV video plays on mpv after M17.
  * The bar now aims at 4K: UI p50 under 16.7 ms at 4K 杜比视界 with heavy danmaku and the ripper on, with the rest against `M18.1`'s baseline. The user confirms it in `M18.2`.
  * Size: about 3.5–4 days for measuring and the close, plus 4–8 if the candidates go ahead.
* **Next**: M17's build, `M17.7`. M18 starts after M17 lands; `M18.1` can use the build of `M17.12`'s soak, and what the user notices during the soak is its list.

### [2026-12-09] Task `M18.5`: The Spike, the Proxy in Its Own Isolate — Measured

* **Status**: 🔬 Measured on `<physical-tv>`, through a session on the user's computer, and not merged. The spike's code was draft PR 87 (`df41417`, `a441d77`), closed when this entry merged and kept for step 3. It ran ahead of M18's place in the order, while M21 waits for `M21.2`, at the user's ask to push on overnight. The 4K runs had the user's go-ahead (2026-12-09).
* **Files Changed**: `docs/tv/PLAN.md` (M18's row and status, `M18.5`'s result so far), `docs/tv/PROGRESS.md` (the row and this entry). Markdown only.
* **The spike**: `lib/services/thread_ripper/ripper_isolate.dart` runs `RipperRangeProxy`'s loopback server in one long-lived isolate. The players fetch from it directly, so no media bytes cross between isolates. Automatic concurrency stays in the main isolate: the proxy's signals (bytes delivered, activity at most every 100 ms, demand when it changes, slow, pushback, a new session) come back as messages, and the level goes out. The hook in `pl_player/controller.dart` opens a session for each play, falls back to the direct links on an error, and closes it on dispose. `RIPPER_ISOLATE=false` builds the old path for the comparison, and `RIPPER_LOG=true` logs the level. Six tests in `test/thread_ripper_isolate_test.dart` cover the bytes, a closed session, a failed open, the signals both ways, a stale close and a dead isolate.
* **Method**: builds A (`RIPPER_ISOLATE=false`, the proxy on the main isolate) and B (its own isolate) at `a441d77` for `android-arm`, with the M13 frame probe. `BV1NGZtBwELa` with heavy danmaku, two runs of each build at 1080p AVC and at 4K 杜比视界 (`dvhe.08.07` 3840×2160 on `c2.mtk.dvhe.st.decoder`, on the TV's Dolby Vision layer). Every run went through `tool/tv_m17/run.sh`'s guard, which never fired; the media service answered before and after each run, and each start logged `hwRender:1, gdec:0`. 线程撕裂者 as the user has it: on, 自动并发数 on, 海外节点 off. CPU is % of one core over about 56 s, from 15–18 s after the first frame. UI p50 / p90 is `M17.5a`'s measure (the frame's `totalSpan`, the median of the 10 s windows), here over the whole run, about 110 s, since the runs are shorter than `M17.5a`'s. This build has no separate UI thread: Flutter's UI runs on Android's main thread, with the proxy in A.
* **1080p** (from 0:12; no rebuffer in any run):

  | Run | Flutter fps | UI p50 / p90 | Main thread | Dart workers | Raster | App total | First frame | Ripper level |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | A1 | 50.9 | 17.6 / 33.1 ms | 48.3 % | 35.9 % | 23.8 % | 143.9 % | 8.3 s | 16, then 24 and held |
  | A2 | 54.7 | 12.9 / 28.2 ms | 43.2 % | 25.2 % | 26.2 % | 130.5 % | 5.2 s | 16, 12, 8 |
  | B1 | 56.6 | 14.1 / 29.0 ms | 15.4 % | 46.9 % | 28.0 % | 124.3 % | 4.8 s | 16, 12, 8 |
  | B2 | 54.6 | 11.9 / 31.5 ms | 15.2 % | 52.1 % | 26.9 % | 128.4 % | 4.7 s | 16, 12, 8 |

* **4K 杜比视界** (automatic mode climbed 16, 24, 32, 48, 64 in every run and stayed at 64):

  | Run | Start | Flutter fps | UI p50 / p90 | Main thread | Dart workers | Raster | App total | First frame / playing | Rebuffers | Received | Dropped frames |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | A1 | 0:12 | 37.3 | 18.2 / 46.1 ms | 49.7 % | 28.1 % | 20.1 % | 132.3 % | 10.7 / 10.8 s | 6, 15.6 s | not recorded | 0 of 3,272 |
  | A2 | 0:00 | 34.6 | 20.3 / 48.3 ms | 53.6 % | 30.5 % | 18.1 % | 136.8 % | 1.5 / 5.7 s | 4, 13.1 s, all in the video's first 10 s | 17.4 Mbit/s | 0 of 3,547 |
  | B1 | 0:12 | 49.9 | 20.1 / 43.1 ms | 19.5 % | 76.6 % | 29.2 % | 162.5 % | 7.8 / 7.9 s | 7, 13.9 s | 15.5 Mbit/s | 0 of 3,268 |
  | B2 | 0:00 | 51.4 | 14.8 / 40.1 ms | 18.4 % | 60.4 % | 28.7 % | 141.7 % | 1.6 / 7.0 s | 10, 33.1 s | 12.5 Mbit/s | 0 of 2,903 |

  Only A2 and B2 are like for like (both from 0:00, both with 无痕模式 on). 1080p A1 started slowly and held 24 connections, and 4K B1 ran with 无痕模式 off (below).
* **What the numbers say**:
  * **The main thread**: the isolate takes 28–35 points of a core off it, at both resolutions (A 43–54 %, B 15–20 %). That matches `M17.5a`, where the main thread used 50–61 % at 4K with the ripper on and 12 % with it off. A's main thread was never near a full core: its median over 2 s steps was 44–56 %, its highest 64 %.
  * **4K's frame rate**: Flutter draws about 50 frames a second in B against about 35 in A, and B is ahead in all 22 paired 10 s windows. Over the same stretch of video in A2 and B2, B drew 51–53 fps against A's 26–31. Temperature (59 °C), CPU clock, system load, run order and 无痕模式 don't explain the gap; B2 did receive a little less data than A2. At 1080p the difference is small.
  * **UI p50 doesn't show it**: at 4K it is 18.2 and 20.3 ms in A and 20.1 and 14.8 ms in B, so neither build clearly meets the bar of 16.7 ms. `totalSpan` times only the frames that get drawn, and A skips about 15 vsyncs a second, so the same time per frame in B means about 40 % more frames. Every 4K run is under `M17.5a`'s 22.5 ms, partly from M17.6's 100 MB buffer and the shorter runs. Frames over 16 ms measure latency, not drops, and are high at 1080p once Media3's buffer is full and Flutter draws about 60 fps.
  * **The video plays the same**: no dropped frame by the player's count at 4K, 0–4 frames missing on the video plane per run (stalls aside), and the decoder on the plane in every run.
  * **Total CPU isn't lower**: at 4K B's app total is 5 and 30 points higher, most of it raster for the extra frames (9–11 points). At 1080p it isn't higher. The Dart workers' row also holds the garbage collector and the other isolates; A's 25–36 % is that baseline.
  * **Fewer connections don't keep up**: automatic mode reached 64 at 4K in both builds, 15–30 s after the first frame, and never came down. The app received 12.5–17.4 Mbit/s for a stream of about 17, so both builds rebuffered, and A2 and B2 stalled at the same four places in the first 10 s. The TV's Wi-Fi isn't the limit: with the app stopped it measured 116 Mbit/s on one connection, 374 on four and 426 on eight (Cloudflare's speed test). So 4K's limit sits between the app and Bilibili's CDN, not on the main thread, which `M17.5a` blamed. The CDN path alone wasn't measured: the play-link call without an account returned no usable answer.
* **Seen during the runs**:
  * **Two 4K runs played with 无痕模式 off**: 4K B1 and a first A2, which doesn't count, played on the user's account. The run script's tap on 无痕 didn't take, and the script logged the state instead of refusing to play. `BV1NGZtBwELa` is probably in the account's 历史记录 with its position at the end; nothing else changed (no like, coin or favourite). The user was told the same day, and their history was left alone. The script now sets 无痕 with the D-pad, reads it back, and refuses to open a video unless it's on; that stopped one attempt, and the redone A2 and B2 had it on.
  * On 2026-12-09, adb taps on 我的's header icons (无痕, 设置) stopped working on the TV; the D-pad works. Not looked into.
  * Build A logs one `loadError` from the loopback host ("unexpected end of stream") 0.3–0.4 s after Back, because the proxy shuts down before the player. Build B doesn't. Harmless.
  * 无线调试 went off overnight with no TV restart; the user turned it back on.
  * The TV was put to sleep afterwards, with 默认画质 and 无痕模式 as found.
* **Next**: step 2, the user's: whether automatic mode's levels change. Proposed: no change, since B still needs 64 connections at 4K. Then step 3, the build, in M18's place in the order. For `M18.2`: a frame-rate term in the 4K bar, and where between the app and the CDN 4K's throughput is lost.

### [2026-12-09] Task `M18.5`: Step 2, Automatic Mode's Levels — Decided

* **Status**: ✅ Step 2 decided by the user on 2026-12-09: automatic mode's levels stay as they are. No device was used.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.5`'s step 2 and result so far), `docs/tv/PROGRESS.md` (the row and this entry). Markdown only.
* **Why**: in the spike's runs the isolate still needed 64 connections at 4K, the same as the main isolate, and the main thread wasn't what limited the speed (above). So lower levels would only rebuffer more. The other choice put to the user was to find 4K's speed limit first.
* **Next**: step 3, the build, in M18's place in the order, after M21.

### [2026-12-10] Task `M18.1`: The Session's Runs — Planned

* **Status**: 🔄 Started 2026-12-10, on the user's ask to start the next task after the upstream sync and release. No device was used. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (M18's status, `M18.1`'s marker and the session's runs), `docs/tv/PROGRESS.md` (the row and this entry).
* **The baseline's build**: `main` as released on 2026-12-10, after the upstream check above (nothing came in), the build the user watches, not M17's. Since M17 the app moved to Impeller (`M23.2`), the buffer's defaults come from the heap (`M21.7`, unchanged on `<physical-tv>`), the ripper answers dead links at once (`M23.1`), and `TvExoPlayer.kt` was split (`M21.3`). The plan's "M17 build" reads as this one.
* **The runs**: eleven frame runs (1080p and 4K 杜比视界 with danmaku off and heavy, the ripper on and off, the HUD shown with D-pad steps, HDR 真彩, and 10 minutes each of 4K60 AVC and AV1) and seven waits (a start from 0:00 and at a resume position, 4K's start, a seek outside the buffer, a quality switch, a live room, and a wake after a short sleep), each three times. One run on `<phone>` when it's plugged in. Moderate danmaku isn't a run of its own, since off and heavy bracket it and `M18.4` measures each setting.
* **Already measured on this code**: `M23.2`'s two Impeller runs of 4K 杜比视界 with heavy danmaku and the ripper on (2026-12-09: 27.6–28.6 fps, UI p50 19.3–19.7 ms, main thread 55–57 %, first frame 1.4 s, three rebuffers in the first 10 s). F6 repeats them like for like on the released build.
* **Next**: the user's list of what feels slow, turned into steps in the plan; the user's go-ahead for the runs above 1080p; then the session on the user's computer once that release is out.

### [2026-12-11] Task `M18.1`: The Baseline on `<physical-tv>` — Measured

* **Status**: 🔬 Measured on `<physical-tv>`, signed in with 无痕模式 on, through a session on the user's computer, from 14:55 to 17:12 local time. The user's go-ahead covered the runs above 1080p ("TV's free, go ahead", answering an ask that named them). `<phone>` wasn't plugged in, so its run waits. The user's list of what feels slow hasn't come yet. No code changed.
* **Files Changed**: `docs/tv/PLAN.md` (M18's row and status, the "what is known" table's `M18.1` column, `M18.1`'s marker and result), `docs/tv/PROGRESS.md` (the row and this entry).
* **Method**: a `-Pdev` `android-arm` build of `main` at `4628315` (the code of the 2026-12-10 release, `fae84be`) with M13's probe (`tool/tv_m13/logging.patch`), installed over the signed-in dev app. 无痕模式 set with the D-pad and read back before every video. Every run but W7 through `tool/tv_m17/run.sh`'s guard, which never fired; every decoder start `hwRender:1, secure:0, gdec:0`; the media service answered in 0.13–0.21 s between runs. The TV ran at 54–62 °C. 线程撕裂者 as the user has it (on, 自动并发数 on) unless the run says off. Flutter fps and UI p50 / p90 are the probe's, over the whole run, with the fps of the 60 s CPU window in brackets. CPU is % of one core over that window; "ExoPlayer" is all its threads, "Codec" includes binder and audio.
* **Frames** (`BV1NGZtBwELa` for 1080p and 杜比视界; the HUD hidden unless it says shown):

  | Run | Flutter fps | UI p50 / p90 | Over 16 ms | Main | Raster | Dart workers | ExoPlayer | Codec | App total |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | F1 1080p, danmaku off | 2.6 (2.6) | 9.0 / 17.9 ms | 14 % | 35.7 % | 0.5 % | 23.1 % | 12.3 % | 11.9 % | 87.7 % |
  | F2 1080p, heavy | 43.8 (43.5) | 13.5 / 29.5 ms | 36 % | 51.5 % | 14.4 % | 38.3 % | 13.4 % | 13.9 % | 140.7 % |
  | F3 1080p, heavy, ripper off | 59.1 (59.6) | 11.0 / 26.5 ms | 30 % | 13.3 % | 18.4 % | 0.0 % | 12.4 % | 12.5 % | 64.1 % |
  | F4 1080p, heavy, HUD shown, D-pad | 40.9 (37.4) | 18.7 / 39.5 ms | 48 % | 50.8 % | 16.8 % | 34.9 % | 13.3 % | 14.0 % | 138.4 % |
  | F5 4K 杜比视界, danmaku off | 3.7 (2.5) | 11.0 / 30.4 ms | 25 % | 54.7 % | 0.9 % | 34.1 % | 13.1 % | 11.9 % | 120.1 % |
  | F6 4K 杜比视界, heavy, run 1 | 29.0 (26.9) | 20.9 / 57.0 ms | 52 % | 55.5 % | 10.3 % | 30.3 % | 14.1 % | 14.6 % | 133.5 % |
  | F6 run 2 | 33.6 (31.3) | 12.4 / 43.6 ms | 40 % | 51.4 % | 11.5 % | 29.2 % | 13.0 % | 12.9 % | 126.5 % |
  | F7 4K 杜比视界, heavy, ripper off | 59.2 (59.7) | 10.8 / 15.3 ms | 12 % | 15.9 % | 18.7 % | 0.0 % | 19.2 % | 14.2 % | 76.2 % |
  | F8 4K 杜比视界, heavy, HUD shown, D-pad | 22.9 (22.3) | 26.5 / 68.2 ms | 68 % | 55.3 % | 11.0 % | 28.0 % | 13.7 % | 12.5 % | 128.8 % |
  | F9 4K HDR 真彩 (`BV1uV4y1d7K2`), heavy | 46.1 (45.6) | 15.2 / 38.0 ms | 39 % | 36.6 % | 13.9 % | 22.9 % | 20.1 % | 30.4 % | 131.6 % |
  | F10 4K60 AVC (`BV1kMxM6FECM`), 10 minutes | 29.9 (12.6) | 17.0 / 69.2 ms | 37 % | 49.0 % | 6.4 % | 21.3 % | 21.3 % | 31.6 % | 136.4 % |
  | F11 4K60 AV1, the same video, 10 minutes | 48.7 (44.8) | 10.2 / 23.0 ms | 17 % | 32.6 % | 14.2 % | 14.2 % | 16.7 % | 29.7 % | 114.2 % |

  | Run | First frame / playing | Rebuffers | Dropped by the player | Video layer | Java heap / GPU / PSS | Received |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | F1 | 2.2 / 2.4 s | 1, 0.8 s | 0 of 2,316 | 30.0 fps | 107 / 76 / 253 MB | 17.6 Mbit/s |
  | F2 | 2.5 / 2.7 s | 1, 8.0 s | 0 of 2,178 | 29.9 fps | 92 / 101 / 255 MB | 18.3 Mbit/s |
  | F3 | 2.2 / 2.3 s | 0 | 0 of 2,391 | 30.0 fps | 116 / 102 / 261 MB | 7.8 Mbit/s |
  | F4 | 2.4 / 2.6 s | 0 | 0 of 2,676 | 29.9 fps | 98 / 103 / 259 MB | 16.8 Mbit/s |
  | F5 | 2.8 / 3.4 s | 3, 8.6 s | 0 of 2,218 | 30.1 fps | 67 / 76 / 235 MB | 23.2 Mbit/s |
  | F6 run 1 | 2.8 / 6.1 s | 3, 7.2 s | 0 of 2,171 | 28.8 fps | 32 / 101 / 203 MB | 19.2 Mbit/s |
  | F6 run 2 | 3.0 / 6.3 s | 3, 9.6 s | 0 of 2,120 | 25.4 fps | 32 / 102 / 201 MB | 17.0 Mbit/s |
  | F7 | 5.7 / 6.3 s | 0 | 0 of 2,424 | 30.1 fps | 117 / 101 / 263 MB | 22.9 Mbit/s |
  | F8 | 2.7 / 14.1 s | 4, 8.4 s | 0 of 2,275 | 26.5 fps | 37 / 99 / 213 MB | 19.0 Mbit/s |
  | F9 | 5.5 / 5.5 s | 4, 11.6 s | 2 of 4,188 | 42.1 fps, 8.5 % long | 38 / 98 / 187 MB | 10.8 Mbit/s |
  | F10 | 2.6 / 3.2 s | 3, 11.0 s | 188 of 35,331 | 57.1 fps, 4.5 % long | 40 / 96 / 225 MB | 15.3 Mbit/s |
  | F11 (its AV1 part) | 2.5 / 3.0 s | 3, 21.5 s | 7 of 36,814 | 56.3 fps, 4.7 % long | 72 / 100 / 253 MB | 8.5 Mbit/s |

  * The video layer stayed composed by the hardware (`DEVICE`) in every sample: `V0_BT709`, `0x10860000` for 杜比视界, `BT2020_ITU_PQ` for HDR 真彩. "Long" intervals mean something only at 60 fps.
  * F1 and F5's few frames are an idle UI: Flutter draws only when something changes.
  * With the buffer full (the second CPU window, from about 9 minutes): F10 57.1 fps, UI 12.4 / 21.0 ms, main 20.5 %, total 97.9 %; F11 58.0 fps, UI 10.2 / 19.0 ms, main 17.0 %, total 82.8 %. `M17.12` had AVC at 56.6 fps on the layer with 5.7 % long, AV1 at 58.1 fps with 3.3 %.
  * F11 opened in AVC, which 首选解码格式 lists first, and was switched to AV1 in the HUD's 解码格式 at 83.5 s (not saved). Its rebuffers: 11.5 s at the AVC start, 3.2 s at 13 s, 6.8 s at the switch.
  * D-pad steps (`tool/tv_m13/steps.py`; total is from Android's key event to the raster of the frame with the ring):

    | Run | Steps | Work p50 / p90 / p99 | Total p50 / p90 / p99 / max | Input |
    | :--- | :--- | :--- | :--- | :--- |
    | F4 | 90 | 17.2 / 26.7 / 34.7 ms | 64.3 / 110.8 / 148.3 / 152.0 ms | 26.9 ms |
    | F8 | 84 | 16.2 / 27.5 / 42.8 ms | 96.4 / 167.0 / 231.2 / 233.5 ms | 47.4 ms |

* **Waits** (three each, the median and the range; timed from the TV's shell clock just before the `am start` or the key, which reaches the app in about 0.04 s):

  | Wait | Ripper on: first frame / playing | Ripper off: first frame / playing |
  | :--- | :--- | :--- |
  | W1 1080p from 0:00 | 2.40 (2.25–2.54) / 2.60 (2.47–2.69) s | 1.95 (1.87–6.09) / 2.15 (1.97–6.44) s |
  | W2 1080p at a resume position, 1:30 | 7.86 (7.29–7.88) / 8.00 (7.45–8.13) s | 2.84 (2.81–6.86) / 3.15 (3.05–7.14) s |
  | W3 4K 杜比视界 from 0:00 | 2.64 (2.45–2.71) / 6.19 (5.91–6.71) s | 2.05 (1.96–5.89) / 2.74 (2.50–6.43) s |
  | W4 a seek of −10 s, 1080p | 1.87 (1.03–3.62) / 2.81 (2.04–3.79) s | — |
  | W4 a seek of −10 s, 4K 杜比视界 | 4.41 (2.56–5.76) / 4.64 (3.33–7.14) s | — |
  | W5 1080p to 杜比视界 | 5.89 (5.52–8.67) / 8.14 (6.37–10.30) s | — |
  | W5 杜比视界 to 1080p | 4.77 (4.38–5.89) / 5.10 (4.70–6.96) s | — |
  | W6 live room 7734200 | 1.62 (1.18–2.28) / 1.69 (0.93–2.33) s | — |
  | W7 the wake, to the picture | 4.18 (4.09–4.21) s | — |
  | W7 Play to playing | 0.07 (0.07–0.14) s; the picture moving after 4.42 (0.07–4.96) s | — |

  * The high end of each ripper-off range is the first open in a fresh process (below).
  * W4: the player saw each key in 0.07–0.30 s. Media3 keeps no back buffer, so every −10 s seek is outside it.
  * W5: this video has no 1080P 60帧, so 1080p was 1080P 高码率. Its first open was AVC; every switch back came as HEVC.
  * W6 measured 720p: with 无痕模式 on, a live room's play URL is asked for anonymously and gets only 超清 720p AVC FLV, not 原画.
* **What the numbers say**:
  * **The ripper is most of the UI's cost.** With heavy danmaku it takes the main thread from 13–16 % to 51–56 % of a core, and Flutter from about 59 frames a second to 23–44. At 4K 杜比视界, UI p90 goes from 15.3 ms with it off to 44–57 ms with it on. Dart's worker threads, which M17 couldn't explain, are the ripper's: 0 % with it off. `M18.5`'s isolate took 28–35 points of a core off the main thread in its spike.
  * **On this network the ripper is slower than direct.** At 4K 杜比视界 it received 17–19 Mbit/s and rebuffered 3–4 times a run (7–12 s), so the buffer never filled (the Java heap stayed at 32–40 MB); direct received 22.9 Mbit/s and didn't rebuffer. With it, a start at a resume position takes 7.9 s against 2.8 s direct, and 4K plays 6.2 s after Select against 2.7 s. In `M17.5a` direct stalled at 4K; why it doesn't now isn't known.
  * **4K60 AVC against AV1**: AVC costs the UI more only while the buffer fills, when the ripper fetches its larger stream (15.3 against 8.5 Mbit/s). Full, both draw 57–58 frames a second. AVC dropped 0.53 % of its frames, AV1 0.02 % (`M17.12`: 0.18 % and 0.06 %).
  * **Idle frames are few**: 2.6–3.7 a second with danmaku off and the HUD hidden. Danmaku is what makes frames.
  * **D-pad steps in the player** take 64 ms to the ring at 1080p and 96 ms at 4K 杜比视界 (p50), up to 231 ms, with the ripper on.
* **Seen during the runs**:
  1. **After a wake, the picture stood still after Play**: 2 of 3 times, the sound started at Play and the picture stayed for 4.4 s and 5.0 s, logged by the player as no frame, then frames again. The wake's recording shows it. In one wake the ripper's loopback load timed out just as the TV woke.
  2. **Direct's first open meets 403s**: every first ripper-off open in a fresh process (W1–W3 off and F7, not F3) got 4–7 refusals from `upos-hz-mirrorakam` and reopened on another host, about 3.5–4 s. Later opens went straight to a working host (`TvExoHosts`, `M19.4`).
  3. **Ripper on**: F8 played 11 s after its first frame, and F2 rebuffered 8 s at 3.6 s after a `SocketTimeoutException` on the loopback.
  4. Google TV's launcher was on top for a moment after each adb wake, and the app came back by itself.
* **Deviations**: W7 ran without `tool/tv_m17/run.sh`, whose sampler sends a wake key every 30 s; its decoders were checked by hand, the media service answered before and after, and the TV read as asleep 5 of 5 times in each run. The first F4 is void (the HUD hid before the key loop, so Left and Right seeked; the driver was fixed and F4 run again). A first F11 is void (the launcher was on top, so the 无痕 check refused to play).
* **Left as found**: 弹幕开关 on; 默认画质 back to 1080P 60帧 (W5's picks had saved 1080P 高码率); 线程撕裂者 on; 首选解码格式 unchanged, all read back. The clean build of the same commit reinstalled over the probe build; 无痕模式 off at the app's start, as found; the TV asleep. Logs and drivers stay on the user's computer.
* **Next**: the user's list, each item timed; the `<phone>` run when it's plugged in. Then `M18.2`: the traces, and with the user the bar and the order of `M18.3`–`M18.5`. A question it brings: with the ripper slower than direct on this network and most of the UI's cost, whether 线程撕裂者 should stay on by default (it is on every device), or on for some streams only, which is the user's call. *(Answered the same day, below: it stays on.)*

### [2026-12-11] Task `M18.1`: 线程撕裂者 Stays On — Decided

* **Status**: ✅ The user's decision, on 2026-12-11. Markdown only. No device was used.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.1`'s result), `docs/tv/PROGRESS.md` (this entry).
* **The decision**: 线程撕裂者 stays on. The user: "Ripper has to be on, it's the only possible method to prevent vids from buffering every second." The direct runs of 2026-12-11 (14:55–17:12 local time) didn't rebuffer, so the network the user meets varies by time of day, and the afternoon's numbers don't speak for the evenings.
* **What it changes for M18**: the ripper's cost is fixed in the ripper, not by turning it off. `M18.5`'s isolate takes its work off the main thread, and `M18.3` looks at its slow starts (7.9 s at a resume position, 6.2 s before 4K plays). Turning it off by default, or for some streams, isn't a candidate for `M18.2`. Direct's runs stay in `M18.1`'s table as the measure of what the ripper costs.
* **Next**: as before: the user's list, the `<phone>` run, then `M18.2`.

### [2026-12-11] Task `M18.1`: The User's Concern, the TV's CPU — Done

* **Status**: ✅ Done, on 2026-12-11. Markdown only. No device was used beyond the session above.
* **Files Changed**: `docs/tv/PLAN.md` (M18's row and status, `M18.1`'s marker, the user's list, the `<phone>` run, a note on the Kotlin ripper), `docs/tv/PROGRESS.md` (the row and this entry).
* **The user's list**: one concern, the TV's CPU. "My main concern is on the TV, since the CPU is relatively weak. Both the ripper, the heavy danmaku, and the decode, all compete for the CPU resource and making everything essentially slow." Phones and tablets with weaker CPUs can see the same, usually less.
* **What the session says about it** (`<physical-tv>`: 4 × Cortex-A73, 32-bit; CPU as % of one core, from the runs above):

  | Share | How it's read | At 4K 杜比视界, heavy danmaku |
  | :--- | :--- | :--- |
  | The app in all | F6 | 127–134 %, about 1.3 of 4 cores |
  | The ripper | the main thread and Dart's workers, ripper on (F5, F6) against off (F7) | about 60–80 %: the main thread 51–56 % against 16 %, and Dart's workers 28–34 % against 0 % |
  | Danmaku | raster with danmaku off (F5, 0.9 %) and heavy (F6, 10–12 %; F7 at 59 fps, 19 %), and the UI's share of the main thread | about 10 % at the 29–34 fps it gets with the ripper on; 20–30 % at full frame rate |
  | The player | ExoPlayer's threads and the codec, binder and audio threads (the decoder itself is hardware) | 27–29 %; 50–53 % for HDR 真彩 and 4K60 AVC (F9, F10) |

  * Where they collide is one thread: the ripper's proxy and danmaku's frame building both run on Flutter's UI thread, which is Android's main thread on this build. So the frame rate falls to 23–44 fps while the app is far from using all four cores.
  * `M18.5`'s spike moved the ripper off that thread and gave back the frames, but didn't lower the app's total. So for the CPU itself, `M18.2` adds two questions: where the ripper's cycles go (the trace), and whether the ripper in Kotlin would cost less on this TV. The second waits for `M18.6`'s benchmark of Dart's HTTP against the JVM's, and is the user's call; the plan had set it aside.
* **The `<phone>` run** (S15) moves to `M18.2`'s session: `<phone>` wasn't plugged in on 2026-12-11, and the user's concern is the TV.
* **Next**: `M18.2`, the traces and the bar, with the user. It needs a session on `<physical-tv>` when the TV is free.

### [2026-12-11] Task `M18.2`: The Trace Session — Planned

* **Status**: ⏳ Planned, after `M18.1` closed. Markdown only. No device was used. The session waits for a free TV and the user's go.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.2`'s session), `docs/tv/PROGRESS.md` (this entry).
* **The runs**: system traces of 4K 杜比视界 with heavy danmaku with the ripper on and off (T1, T2), of 4K60 AVC and AV1 (T3, T4), and a profile build's Dart CPU profile of the ripper on the main isolate (P1). The `<phone>` run from `M18.1`, if it's plugged in.
* **Why the Dart profile**: `M18.5`'s isolate gave back the frames but not the CPU, and the user's concern is the TV's CPU. So `M18.2` attributes the ripper's 0.6–0.8 of a core to its functions and to native code, where a system trace on a release build can't see past `libapp.so`.
* **A question for the user**: whether `M18.6`'s benchmark (Dart's HTTP client against the JVM's on the TV) runs in this session, ahead of `M18.5`'s build, since its answer could change where the ripper lives (B1).
* **Next**: the user's answer on B1, and their go for the session.

### [2026-12-11] Task `M18.2`: Where the Time Goes — Measured

* **Status**: 🔬 Measured on `<physical-tv>` through a session on the user's computer, on the user's go ("TV is free"), from about 19:30 local time; the session stopped once on a usage limit and went on at the user's "continue". The gate is the user's. `<phone>` wasn't plugged in, so its run waits again. 线程撕裂者 stayed on except in T2, a measure.
* **Files Changed**: `[NEW] tool/tv_m18/bench.patch`, `tool/tv_m18/bench.py`; `[MODIFY] docs/tv/PLAN.md` (M18's row, `M18.2`'s marker, result and proposals, `M18.5`'s result corrected, the note on a Kotlin ripper), `docs/tv/PROGRESS.md` (the row and this entry).
* **Method**: the release `-Pdev` `android-arm` build of `main` at `71aecb5` (the code of the 2026-12-10 release) with M13's probe for T1–T4; a `-Pdev` profile build of the same commit for P1; the release build with `tool/tv_m18/bench.patch` and `--dart-define=M18_BENCH=true` for B1 (it built with no fix). Every playback run through `tool/tv_m17/run.sh`'s guard, which never fired; `hwRender:1, gdec:0` at each start; the media service answered between runs. 无痕模式 on and read back before every video. T1–T4 are `perfetto` traces of 30 s from 15 s after the first frame (scheduling, frequency, `atrace` gfx, view, dalvik, binder, sched); call-stack sampling was accepted but every sample skipped, since the release app isn't profileable. P1 is 30 s of Dart CPU samples of the main isolate on T1's run. B1 fetches 48 MB of `BV1NGZtBwELa`'s 杜比视界 stream per run from the four hosts that answered (of eight tried), twice each way, before the player opens; CPU is the process's, less an idle baseline (0.02 s in 10 s).
* **T1–T4** (main and raster: % of a core running / waiting for a core / sleeping; the whole TV out of 400 %, the session's own tools included, 33–52 %):

  | Trace | Whole TV | App | Main | Raster run / wait | Dart workers | Flutter fps | surfaceflinger |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | T1 4K 杜比视界, heavy danmaku, ripper on | 316 % | 144 % | 56 / 32 / 12 | 11 / 14 | 33 % | 25 | 38 % |
  | T2 the same, ripper off | 290 % | 100 % | 17 / 11 / 72 | 24 / 24 | 0 % | 60 | 50 % |
  | T3 4K60 AVC, stalling | 352 % | 142 % | 45 / 43 / 12 | 9 / 15 | 18 % | 18 | 38 % |
  | T3 4K60 AVC, buffer full | 351 % | 141 % | 40 / 41 / 20 | 10 / 19 | 16 % | 24 | 42 % |
  | T4 4K60 AV1, filling | 344 % | 142 % | 44 / 38 / 18 | 10 / 17 | 20 % | 22 | 38 % |
  | T4 4K60 AV1, about full | 325 % | 129 % | 32 / 28 / 40 | 15 / 24 | 16 % | 44 | 45 % |

  * The main thread and the Dart workers, which do the TLS work, run at nice −10; the raster thread at −5; surfaceflinger, its RenderEngine, the decoder's queue thread and the hardware composer are real-time. What takes the main thread's core while it waits: the Dart workers (about 46 ms a second), surfaceflinger and RenderEngine (about 60 ms a second), then the decoder, the composer, the TV's picture processing and audio.
  * From Java, the main thread spends 4–7 ms a second in the player's channel calls and 2–9 ms in frame callbacks; the rest is Dart. The app's decoder plumbing (codec loops, binder, audio) takes 35–41 % of a core at 60 fps.
  * No frequency change in any trace: 1.8 GHz throughout.
  * In T3 the Wi-Fi carried 7–17 Mbit/s. Flutter went from about 12 fps to 31–39 whenever the buffer filled and the ripper went idle; T4 the same, 10–19 fps filling and 46–55 full.
* **P1, the main isolate's Dart time** (40 % of a core):

  | Group | Self time |
  | :--- | :--- |
  | dart:io HTTP, sockets and TLS | 32.3 % |
  | Async machinery (futures, streams, timers) | 26.0 % |
  | VM and native code with no Dart caller | 17.6 % |
  | Flutter building frames | 12.7 % |
  | The ripper's own code (`range_proxy`, `cdn_resolver`, `auto_concurrency`) | 6.3 % |
  | Danmaku | 0.7 % |
  | Other | 4.3 % |

  * By what is on the stack: about 84 % network, 12.8 % frames, 2.7 % danmaku.
  * Largest by self time: `SendPort._sendInternal` 13.9 % (each step of the TLS filter is a message to the IO service), socket reads 8.1 %, socket writes 3.5 %, opening connections about 6 % (new connections 2.7 %, TLS handshakes 2.0 %, `SecureFilter.connect` 1.3 %). By inclusive time: `_RawSecureSocket._tryFilter` 28.1 %, the microtask loop's future chains about 55 %, stream adds 17 %, `drawFrame` 11 %. The ripper's largest are `_serve` 6.1 % and `_attempt` 5.9 %.
* **B1** (`tool/tv_m18/bench.py`; medians of two runs; "cores" is CPU less the idle baseline over the run's time):

  | Mode | Connections | Mbit/s | CPU s per MB | Cores | Main thread | JVM threads | Failures |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | Dart's `HttpClient`, main isolate | 16 | 51.5 | 0.175 | 1.08 | 0.60 | 0 | 0 |
  | the same | 64 | 61.5 | 0.164 | 1.20 | 0.71 | 0 | 1 |
  | The JVM's `HttpURLConnection` | 16 | 55.9 | 0.040 | 0.26 | 0.00 | 0.23 | 0 |
  | the same | 64 | 96.2 | 0.041 | 0.47 | 0.01 | 0.41 | 0 |
  | The ripper, read over loopback by the JVM | 16 | 19.1 | 0.249 | 0.56 | 0.33 | 0.02 | 0 |
  | the same | 64 | 18.5 | 0.330 | 0.73 | 0.45 | 0.02 | 0 |

  * The runs (Mbit/s, CPU s per MB): Dart 16: 46.7 and 56.3, 0.171 and 0.179; Dart 64: 66.1 and 57.0, 0.164 and 0.163; JVM 16: 50.6 and 61.2, 0.043 and 0.037; JVM 64: 102.6 and 89.7, 0.041 and 0.040; ripper 16: 22.9 and 15.4, 0.225 and 0.273; ripper 64: 18.0 and 19.0, 0.350 and 0.310.
  * The hosts that answered were the `bos`, `08c`, `bd` and `cos` nodes; four others timed out at 6 s.
* **What the numbers say**:
  * **The ripper's cost is Dart's HTTPS, on the main thread**: about 84 % of the main isolate's Dart time is the network, and the thread waits for a core a third of the time. Danmaku and decoding cost little next to it.
  * **The JVM is about four times cheaper per MB** for the same bytes, and puts none of it on Flutter's thread.
  * **The ripper's pipeline is capped near 20 Mbit/s on this TV**, though the CDN gives plain fetches 50–100, and plain Dart fetches 47–66. This corrects `M18.5`'s spike, which put 4K's limit between the app and the CDN. It's why 4K rebuffers while the buffer fills; where in the pipeline the cap comes from isn't measured.
  * **The whole TV**: its home screen alone keeps about 1.4 of the 4 cores busy. With 4K 杜比视界 and the ripper on the TV runs at about 3.0–3.2 cores, 4K60 at 3.4–3.5; the ripper costs 0.7–1.1 cores across the system.
* **Seen during the runs**: with the ripper on, 3–4 rebuffers of 2.7–3.9 s in T1's first 30 s and 8 (18 s in all) in T3's first 100 s, then none; T2, ripper off, none in 70 s (one run each). surfaceflinger's RenderEngine used 7–8 % in every run, so some layer is composed by the GPU; the guard shows it isn't the video's. Another app ran in the background at about 3 %. The TV's own log output costs about 10 % of a core while the guard records. T4 and P1 took three tries each (the HUD hid during a focus check; the profiler's service line rotated out of the log); no stray Select.
* **Left as found**: the clean release build reinstalled; 默认画质 1080P 60帧; 线程撕裂者 on, 首选解码格式 and the rest of 音视频设置 as found, read back; 弹幕开关 on; 无痕模式 off at the app's start; the TV asleep. Traces and logs stay on the user's computer.
* **Next**: the gate, with the user (`PLAN.md`, `M18.2`'s proposals): where the ripper lives (a Kotlin service recommended), the bar, `M18.3` only if, `M18.4` dropped.

### [2026-12-12] Task `M18.2`: The Ripper Moves to Kotlin — Decided

* **Status**: ✅ The user's choice at `M18.2`'s gate, on 2026-12-12 (a card): one ripper service in Kotlin. The bar, `M18.3` and `M18.4` are still to confirm. Markdown only. No device was used.
* **Files Changed**: `docs/tv/PLAN.md` (M18's row, status and size, `M18.2`'s marker and proposals, `M18.5` rewritten for Kotlin, a note in `M18.6`), `docs/tv/PROGRESS.md` (the rows and this entry).
* **Why**: the user's concern is the TV's CPU. `M18.2` found the ripper's cost is Dart's HTTPS on Flutter's thread, and the JVM fetched the same stream for a quarter of the CPU per MB, off that thread and with no cap near 20 Mbit/s. A Dart isolate would have given back the frames and kept the CPU and the cap.
* **What changes**: `M18.5` builds the ripper as one Kotlin service with a loopback server for ExoPlayer and mpv: its hosts, automatic concurrency (levels unchanged), the range engine on the JVM's HTTP client, the server, the Dart hooks behind one object (`S14`), and the Dart tests' cases as Kotlin tests. The Dart ripper stays until the Kotlin one passes its device check, then goes by the user's call. `M18.6` moves `TvLiveAccel.kt` into the same service, with no Dart port. About 6–9 days for `M18.5` and 1–2 for `M18.6`.
* **Next**: the user confirms the bar, `M18.3` (only if) and `M18.4` (dropped); then `M18.5`'s build, which needs no TV until its device check.

### [2026-12-12] Task `M18.2`: The Bar, `M18.3` and `M18.4` — Done

* **Status**: ✅ Done, on 2026-12-12: the user confirmed the rest of the gate as proposed (a card). Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (M18's row, the bar, `M18.2`'s marker and gate, `M18.3`'s and `M18.4`'s markers), `docs/tv/PROGRESS.md` (the rows and this entry).
* **Decided**:
  * **The bar**, on `<physical-tv>` with the ripper on: at 4K 杜比视界 with heavy danmaku, Flutter at 50 fps or more, UI p90 under 25 ms, the main thread under 25 % of a core, the ripper under 0.3 of a core, and no rebuffer after the first 10 s; the ripper at 50 Mbit/s or more; 4K60 AVC and AV1 with no rebuffer after the first 10 s; a start at a resume position within 1 s of direct, and 4K playing within 1 s of direct; D-pad steps at 4K no slower than 1080p's today (64 ms p50); 1080p no worse than `M18.1`.
  * **`M18.3`** runs only if the starts still miss the bar when measured again after `M18.5`.
  * **`M18.4`** is dropped: idle frames are 2.6–3.7 a second, and danmaku costs a few ms a frame.
* **Next**: `M18.5`, the ripper as one Kotlin service.

### [2026-12-12] Task `M18.5`: The Build, Hosts and Automatic Concurrency in Kotlin — Done

* **Status**: 🔄 In progress: the first of the build's four parts (`PLAN.md`, `M18.5` step 4's order). No device was used.
* **Files Changed**: `[NEW] android/app/src/main/kotlin/com/example/piliplus/TvRipperHosts.kt`, `TvRipperAuto.kt`; `[NEW] android/app/src/test/kotlin/com/example/piliplus/TvRipperHostsTest.kt`, `TvRipperAutoTest.kt`, `TvRipperFixtures.kt`; `docs/tv/PLAN.md` (M18's status, `M18.5`'s marker and order), `docs/tv/PROGRESS.md` (the row and this entry), `docs/thread-ripper.md` (a dated note).
* **What**: ports of `cdn_resolver.dart` (the candidates, the node lists, relays, custom nodes, the resolver's orders, health and speeds, upstream's weighted assignments and the ban list) and `auto_concurrency.dart` (its levels unchanged, the user's on 2026-12-09). `TvRipperUrl` keeps an address as Dart's `Uri` does (scheme and host in lower case, the default port dropped, path and query as written), so the candidates print the same strings. Pure JVM. Nothing calls them yet: the engine in the next part does, from one thread, so they aren't thread-safe.
* **How it was checked**: 14 JVM tests, run in the cloud with kotlinc 2.4.0 and JUnit 4.13.2, all passing. Ten are the Dart tests' cases one for one, among them the three upstream traces in `test/fixtures/ripper_*.json`, which both languages now read (a small JSON reader in the test, so no new test library). Four are new: addresses read as Dart reads them, a failed node's growing block, `usable()`, and the level change that wakes the engine. Three small changes to the port (the speed's smoothing, the assignments' turn, a level's 2.5 s hold) each make a trace test fail. CI compiles and runs them with the other Kotlin tests.
* **Design notes**:
  * The Dart's `$` in the host and media patterns is `\z` here: Java's `$` also matches before a final line break, and Dart's doesn't.
  * `assign` reads each speed once a call, so a speed that expires halfway can't leave the weighted list empty. The Dart reads them several times; the results are otherwise the same.
  * `TvExoHosts`' refused hosts are Dart's (`lib/tv/tv_exo_hosts.dart`), so they reach the service when a session opens, in the Dart part.
  * Until the Dart ripper goes (the user's call after the device check), an upstream sync changes both. The shared traces catch a side that wasn't changed.
* **Next**: the range engine and the loopback server, with tests against a local server.

### [2026-12-12] Task `M18.5`: The Build, the Range Engine and Loopback Server in Kotlin — Done

* **Status**: 🔄 In progress: the second of the build's four parts. No device was used.
* **Files Changed**: `[NEW] android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`; `[NEW] android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`; `TvRipperAuto.kt` (`activity()` safe from any thread; the class open for the tests' counting subclass); `android/app/build.gradle.kts` (kotlinx-coroutines named); `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/thread-ripper.md`.
* **What**: a port of `range_proxy.dart`: the connection slots with their rescue reserve, pieces and their budget, hedged copies, resumes from a copy's verified prefix, the probe that doubles as the head, the feed that passes a piece on as it arrives, `M23.1`'s fast answer for a dead link and its deadline, and the loopback server (a token path per track, `Range` over HTTP/1.1, a newer request for a track ending the older, the player's close ending its downloads). HTTP is the JVM's `HttpURLConnection`, as in `M18.2`'s benchmark. Nothing opens a session yet: the Dart side does, in the next part.
* **How it was checked**: 28 JVM tests, the Dart test's loopback cases one for one (its six bad-answer cases in one test), against a local CDN on plain sockets that answers by path as the Dart test's server does: good, refused, slow, hanging, reset, short, long, wrong, changed, interrupted, paced and trickling. With the 14 from the first part, all 42 pass, three runs in a row, about 20 s each, in the cloud with kotlinc 2.4.0, JUnit 4.13.2 and kotlinx-coroutines 1.11.0. Three changes to the engine each make tests fail: no hedged copies (2 tests), no resumes (2), no rescue reserve (1).
* **Design notes**:
  * **Threads**: the engine's state lives on one thread, as the Dart's lived on its event loop, so the code between suspensions is as atomic as the Dart's between awaits, and the port follows the Dart line by line. Connecting, reading a body and writing to the player run on a pool of I/O threads. A body's bytes go straight into its piece's buffer there, and the loop only hears that more arrived. The Dart copied each piece into a builder; here the player's bytes come from that buffer.
  * **kotlinx-coroutines** (1.11.0) carries the port's `async`/`await`. The app already ships it through `share_plus`, so naming it adds no code.
  * **Timeouts**: one watch per request: the first byte within 5.5 s of the slot, no gap of 4 s in a body, and 15 s from connecting, as the Dart's. A request is stopped by disconnecting it from an I/O thread.
  * **Crashes**: a failure on the ripper's threads is logged and costs the stream, never the app (Android's default handler would end the process).
  * **For the device check**: Android's `HttpURLConnection` keeps 5 idle connections by default (`http.maxConnections`). `M18.2`'s benchmark ran with that and got 90–103 Mbit/s on 64 connections, so it stays unless the device check shows new handshakes costing CPU.
* **Next**: the Dart side: the bridge's session calls, the hooks in `pl_player/controller.dart` behind one object (`S14`), the settings in one list, and `TvExoHosts`' refused hosts passed in.

### [2026-12-12] Task `M18.5`: The Build, the Dart Side — Done

* **Status**: 🔄 In progress: the third of the build's four parts. No device was used. The device check on `<physical-tv>` is next, when the TV is free.
* **Files Changed**: `[NEW] lib/services/thread_ripper/ripper_player.dart`, `[NEW] lib/services/thread_ripper/ripper_settings.dart`, `[NEW] android/app/src/main/kotlin/com/example/piliplus/TvRipperBridge.kt`, `[NEW] test/thread_ripper_player_test.dart`; `TvBridge.kt` (registers the ripper's channel); `lib/plugin/pl_player/controller.dart` and `lib/pages/setting/models/video_settings.dart` (the hooks); `lib/tv/tv_exo_test_page.dart`; `.github/workflows/tv-checks.yml` (the new test, on both lists); `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/ARCHITECTURE.md`, `docs/thread-ripper.md`.
* **What**: the player now opens a ripper session through one object, `RipperPlayer`, with five calls: `open` (a session per open of the player, which returns the addresses to play), `restart` (an open or a seek), `position` (the buffer ahead, for automatic mode), `buffering` (stalls) and `close`. On every Android device, phones too, the session runs in Kotlin (`TvRipperProxy.kt`, through `TvRipperBridge.kt` on the channel `com.example.piliplus/ripper`), for ExoPlayer and mpv alike. Off Android the Dart proxy serves as before. The six 线程撕裂者 settings moved, unchanged, into `RipperSettings.entries`, which `video_settings.dart` spreads with one line, as `TvExoSettings.entries` is. The test page in `lib/tv/` uses the same object.
* **How it was checked**: 9 new Dart tests: the Kotlin path through a stand-in for the channel (what an open sends, an open that's off, a session that fails, an open overtaken by another or by a close, ten buffer reports a second at most, stalls only when the player didn't restart, nothing sent without a session, the player dropped in Kotlin when it closes), and the Dart path off Android against the real Dart proxy. Three changes to `RipperPlayer` each make one fail: no limit on buffer reports, stalls reported after a seek, an overtaken open not dropped. The TV checks as CI runs them pass: 560 tests, and analyze with no errors or warnings. The bridge's Kotlin isn't compiled in the cloud; CI's Kotlin step compiles it.
* **Design notes**:
  * **Signals over the bridge for both players**: the plan had ExoPlayer's state read in Kotlin. What counts as a stall (not after a seek or an open) and mpv's full cache are known only to the Dart controller, so one path serves both: at most ten small messages a second, and the cache read only below 15 s ahead, where automatic mode may ask. Reading ExoPlayer's state in Kotlin stays an option if the device check finds the messages cost anything.
  * **Automatic mode per player**: Kotlin keeps one `TvRipperAuto` for each player, across its sessions, as the Dart's lived in the player's controller, so what it learned survives a change of video. It's dropped when the player closes.
  * **A failed session plays the direct links**, as when the Dart proxy failed. An open overtaken by another, or by a close, is dropped on both sides.
  * **`TvExoHosts` isn't passed in** (found here): with the ripper on, ExoPlayer reads only `127.0.0.1`, which `TvExoHosts` never records, so its list fills only from direct plays and live rooms. The ripper's own bans, per video as upstream's, steer each session.
  * **`--dart-define=M18_DART_RIPPER=true`** builds the app with the Dart proxy on Android too, for the device check's comparison. It goes with the Dart ripper, the user's call after the check.
  * **Upstream files**: the ripper's hooks in `pl_player/controller.dart` and `video_settings.dart` are about 160 lines shorter. Against upstream's `217fb54`, the 26 changed upstream Dart files went from +705 / −57 to +541 / −58.
* **Next**: the device check on `<physical-tv>` against `M18.1` and `M18.2`'s numbers, at 1080p first and at 4K with the user's go-ahead, and a phone on mpv.

### [2026-12-12] Task `M18.5`: The Device Check — Measured, Misses the Bar

* **Status**: 🔄 In progress: the build's fourth part ran on `<physical-tv>` the same night, with the user's go for 4K (their message, 2026-12-12). The Kotlin ripper gives Flutter's thread back, but downloads slower than the Dart ripper, so it misses the bar. Its connections and the window both rippers share are next.
* **Files Changed**: `tool/tv_m18/bench.patch` (applies to `main` again, and a `kproxy` mode: a `TvRipperProxy` session at a fixed concurrency on the same hosts, read over loopback as the Dart `proxy` mode is), `tool/tv_m18/bench.py` (the mode's name); `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code.
* **How it ran**: through Remote Control on the user's Mac. Builds at `main` `aea7847`: K (`tool/tv_m13/logging.patch`, the Kotlin ripper), D (the same with `--dart-define=M18_DART_RIPPER=true`, the Dart ripper), B (`bench.patch`, `M18_BENCH=true`), and the clean build put back at the end. K and D interleaved: K, D at 1080p, then K, D, K, D at 4K. 无痕模式 read on before every open. The media service's health was fine between runs (0.13–0.51 s). No `FATAL`, no "ripper session failed to open", nothing uncaught on the ripper's threads. Every decoder start in the logs (32) shows `hwRender:1, gdec:0`. One gap: during `B1` the Mac's adb lost the TV at the network level, the guard stopped with it, and the benchmark's 4K playback (about 4 minutes) ran unguarded; health right after was fine, and restarting adb's server brought it back. No phone was plugged in, so the phone on mpv waits. The TV was put to sleep at the end, with 默认画质 1080P 60帧 and 线程撕裂者 on, read back.
* **Against the bar** (4K 杜比视界 with heavy danmaku, ripper on, unless noted):

  | Bar | K (Kotlin) | D (Dart), the same night | `M18.1` / `M18.2` | |
  | :--- | :--- | :--- | :--- | :--- |
  | Flutter ≥ 50 fps | 54.0, 53.8 | 39.9, 34.8 | 29.0, 33.6 | ✓ |
  | UI p90 < 25 ms | 17.5, 25.0 | 31.7, 40.2 | 57.0, 43.6 | ✓, at the line once |
  | Main thread < 25 % of a core | 12.7, 13.2 % | 46.3, 48.5 % | 55.5, 51.4 % | ✓ |
  | The ripper < 0.3 of a core | 0.31, 0.37 (its threads 0.27, 0.32); 0.09 once the buffer is full | about 0.62–0.65 | | ✗ |
  | No rebuffer after the first 10 s | 4 (32.3 s), 5 (34.3 s) | 4 (19.6 s), 3 (10.6 s) | 2 (4.4 s), 2 (6.4 s) | ✗, worse than D |
  | The pipeline ≥ 50 Mbit/s (`B1`) | `kproxy` 10.6 at 16 connections, 6.7 at 64 | `proxy` 19.3, 16.0 | `proxy` 19.1, 18.5 | ✗ |
  | 4K60 AVC, no rebuffer after 10 s | 8 in about 5 min (30.2 s); 8 in 166 s (28.9 s) | | 2 in 10 min | ✗ |
  | 4K60 AV1, no rebuffer after 10 s | 0 in 334 s; 0 in about 150 s | | 0 in 614 s | ✓ |
  | Start at a resume position ≤ direct + 1 s (direct 3.10 s) | 10.22 s | 8.21 s | on 8.00, off 3.15 | ✗ |
  | 4K start ≤ direct + 1 s (direct 2.84 s) | 11.04 s | 15.37 s | on 6.19, off 2.7 | ✗ |
  | 4K D-pad step p50 ≤ 64 ms | 51.7 ms | | 4K 96.4, 1080p 64.3 | ✓ |
  | 1080p no worse than `M18.1` | 58.8 fps against 43.8; 2 rebuffers after 10 s | 41.7 fps; none after 10 s | 0 after 10 s | ✗ on rebuffers |

* **More from the runs**: Mbit/s received at 4K 杜比视界: K 7.8 and 9.8, D 12.8 and 15.3. The whole app at 4K: K 0.82–0.95 of a core, D 1.18–1.21. In a 30 s perfetto trace beside `M18.2`'s, the whole TV used 275 % of 400 with K (308 with the Dart ripper in `M18.2`, 290 with it off), and the main thread waited for a core 9 % of the time against 30 %; about 16 s of that trace was rebuffering. PSS at about +80 s was the same (189–206 MB at 4K). K's Java heap was larger (34–50 MB at 4K against 17–24 MB, since the pieces now live there), and grew to 87 MB over 5 minutes of 4K60 AVC and 134 MB after the AV1 reopen; whether it levels off isn't known yet. Live room 7734200 still plays (FLV, no ripper in its path).
* **`B1` again** (the 4K 杜比视界 stream, 48 MiB a fetch, four hosts, medians of two):

  | Mode | Connections | Mbit/s | CPU s per MB | Main thread s/s |
  | :--- | :--- | :--- | :--- | :--- |
  | `dart` | 16 / 64 | 45.5 / 46.5 | 0.191 / 0.183 | 0.58 / 0.59 |
  | `jvm` | 16 / 64 | 35.8 / 47.0 | 0.043 / 0.048 | 0.00 / 0.01 |
  | `proxy` (the Dart ripper) | 16 / 64 | 19.3 / 16.0 | 0.250 / 0.346 | 0.33 / 0.40 |
  | `kproxy` (the Kotlin ripper) | 16 / 64 | 10.6 / 6.7 | 0.137 / 0.375 | 0.00 / 0.00 |

  `kproxy` didn't finish its 48 MiB within the 45 s limit (40.8 and 36.4 MiB). One `kproxy:64` line was lost when adb dropped. The CDN gave plain fetches less than in `M18.2` (`dart` 12–24 % slower, `jvm` at 64 half), with a different first host.
* **Why it's slower** (likely, read from the runs and the code, not yet proven):
  1. **New connections for most pieces.** With K, the TV's sockets in `TIME_WAIT` to port 443 grew 6–10 a second, against 1–2 with D, and fewer stayed open (15–49 against 45–129): the TV closed K's connections and opened new ones, each with a TLS handshake. Android's `HttpURLConnection` keeps at most 5 idle connections for the whole app, and the pool's class is loaded before the app starts (`preloaded-classes`), so `http.maxConnections` can't raise it. Dart's client keeps every idle connection for 15 s. `B1`'s `jvm` mode, with the same client and 1 MiB pieces taken back to back, gets by; the ripper's pieces are smaller, so a handshake per piece costs more of each. Hedged copies that lose are also disconnected.
  2. **Small pieces, and a queue that waits on its first piece** (both rippers): a piece is sized to about 0.6 s of one connection's measured speed, and that speed is measured over the whole request, round trips and handshakes included, so on this route the pieces stay small (64 KiB is the floor) and each costs a round trip. A track keeps at most its piece budget in flight, and queues the next piece only when the first in line finishes, so the slowest piece in flight holds the rest, and more connections make that tail longer. Together these would hold either ripper near 20 Mbit/s whatever the connection count, which is `M18.2`'s cap.
* **Next**: a connection pool of the ripper's own, which keeps its connections open; then the pieces' size and the queue; each measured locally against a CDN with a round trip and a per-connection limit, then this check again on `<physical-tv>`, and the phone on mpv.

### [2026-12-12] Task `M18.5`: The Kotlin Ripper's Connections, Pieces and Queue — Built

* **Status**: 🔄 In progress: the fixes for what the device check found, built and checked locally. The device check runs again on `<physical-tv>` with the user's go.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt` (3 tests and a CDN that keeps its connections open); `android/app/build.gradle.kts` (OkHttp); `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/thread-ripper.md`.
* **What changed**, in the Kotlin ripper only (the Dart ripper stays as it was, for the comparison and until the user's call):
  1. **A connection pool of its own.** HTTP goes through OkHttp 5.5.1, one client for every session, HTTP/1.1 only, whose pool keeps up to 256 idle connections for 30 s (Dart kept every one for 15 s). A finished piece's connection goes back to the pool; a cancelled copy's is closed, as before.
  2. **Pieces that pay for their round trip.** A connection's pace is measured from the head on, without the wait for it, and a piece is sized to about 0.6 s of that pace or four waits for a head, whichever is longer (still 64 KiB to 1 MiB). Counted in, a 200 ms wait kept every piece at the 64 KiB floor at 64 connections.
  3. **A queue that doesn't wait on its first piece.** A track keeps its piece budget in flight, refilled as any piece finishes, up to 16 MiB past what the player has taken. The Dart's queue refilled only as its first piece was passed on. The bytes held are no more than before: the budget's pieces could reach 19 MiB.
  4. **One copy at a time tries a node not measured yet.** Every piece in flight tried it at once, and their copies were cancelled as the first copies finished.
* **How it was checked**:
  * The 45 JVM tests pass, three runs in a row. The 3 new ones run against a CDN that keeps its connections open: connections stay open for the next pieces and the next session (fails with an empty pool: 15 connections for 15 requests), a slow piece doesn't hold the ones behind it (fails with the old queue: requests stopped at 3.5 MiB while one piece waited), and pieces grow on a long route (fails with the old pace and size: a median of 64 KiB). The paced test's limit on copies failed under OkHttp until item 4, since the old client's slower cancel had let a startup copy measure the second node.
  * A local CDN with a 200 ms round trip, three more before a new connection's first answer (its handshakes), four hosts, 312 KiB/s on each connection and 100 Mbit/s in all, read 48 MiB through the ripper. The old engine ran with the desktop JVM's `HttpURLConnection` keeping one idle connection a host, near Android's five for the app:

    | Connections | Old engine | New engine | New connections (old → new) |
    | :--- | :--- | :--- | :--- |
    | 16 | 16.5, 17.5 Mbit/s | 22.9, 23.4, 23.4 | 101–105 of about 310 requests → 0–21 of 165–202 |
    | 64 | 32.6, 32.5 | 54.5, 60.4, 62.9 | 451–468 of 821 → 15–104 of 173–217 |

    With a 40 ms round trip the new engine gave 27–28 Mbit/s at 16 and 90–93 at 64, against the old one's 27 and 82–83. The simulation has no TLS, so it doesn't show the handshakes' CPU, which on the TV is most of what item 1 saves.
* **Design notes**:
  * **OkHttp** is new in the app (about 1.3 MB of jars before R8). The JVM's `HttpURLConnection` on Android is OkHttp 2 inside, behind a pool whose limit is set before the app starts; this is the same client with a pool the ripper owns. Its licence (Apache 2.0) isn't on the app's licence page, nor is Media3's: a note for `M24`'s docs.
  * **HTTP/1.1 only**: the ripper's speed comes from many connections, each paced by the CDN; HTTP/2 would fold a host's into one.
  * **Not ported back to Dart**: the Dart ripper is the comparison, and it goes after the device check if the user decides so. Until then a sync with Bilibili-thread-ripper changes both, and these four stay the Kotlin's.
* **Next**: the device check again on `<physical-tv>` (4K 杜比视界 with heavy danmaku, `B1`'s `kproxy`, the starts, 4K60), and the phone on mpv.

### [2026-12-12] Task `M18.5`: A Response Closed During a Read, and Less Look-Ahead — Fixed

* **Status**: 🔄 In progress: found in the first minute of the second device check on `<physical-tv>`, fixed while that check ran the Dart side.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt` (1 test); `docs/tv/PROGRESS.md`.
* **What**: 11 s into the first 1080p run on main `1fa9314`, a ripper I/O thread threw an uncaught `AssertionError` from Okio's timeouts. The ripper's handler caught it: the app lived and the video played on with one rebuffer of 2.2 s. The cause was ours. Aborting a copy cancelled its call and then closed its response on another thread while the body's reader was still in `read()`, and the close's discard of the rest of the body read the same source. Now only `call.cancel()` crosses threads. The reading thread closes its own response, and any other close waits until no read holds the call.
* **Look-ahead**: in the same run, the app's Java heap was 147 MB at +80 s (PSS 307 MB), against 77 MB in the first check. Most of that is Media3's buffer, which now fills: the ripper fetched about 62 Mbit/s until it was full. But Media3 takes the heap's room except 64 MB on this TV (`M21.7`), so the ripper's share now stops sooner: 12 MiB past what the player has taken for video (it was 16), and 2 MiB for audio (about a minute).
* **How it was checked**: a new test closes four sessions in turn while 16 bodies are each mid-read at 64 KiB/s, and counts failures that reached the ripper threads' handler (now counted). It found 2 and 3 on `1fa9314` in two runs, and none since the fix. The 46 JVM tests pass, three runs in a row.

### [2026-12-12] Task `M18.5`: The Device Check Again, on the Fixed Build — Measured

* **Status**: 🔄 In progress: the fixed Kotlin ripper meets the bar on Flutter's frames, the main thread, rebuffers, 4K60, 4K's start and 1080p. It misses narrowly on the ripper's CPU, UI p90 and 4K's D-pad, all measured while the buffer fills, and it misses on the pipeline and the start at a resume position. Closing `M18.5` with those costs, or tuning the fill first, is the user's call (the task's "done when").
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code.
* **How it ran**: through Remote Control on the user's Mac, on `<physical-tv>`, in two parts on 2026-12-12, with a pause the user asked for between them. Builds: K at `main` `f8b81d6` (PR 105; `main` `89beef2` has the same tree) with `tool/tv_m13/logging.patch`; D, the Dart ripper (`--dart-define=M18_DART_RIPPER=true`), built at `1fa9314`, whose Dart code is the same (`libapp.so` matches K's byte for byte); B, `tool/tv_m18/bench.patch` at `f8b81d6`. The first 1080p run, on PR 104's build `1fa9314`, found the error the previous entry fixed, and stands only as "first fix" below. 无痕模式 was read on before every open. The media service's health was fine before, between and after every run (0.13–0.40 s). Every decoder start read shows `hwRender:1, secure:0, gdec:0`. Every 4K run, `B1` included, ran under `tool/tv_m17/run.sh`'s guard, and the guard never stopped one. adb had lost the TV over the pause and came back with a restart of its server, before anything played. No phone was plugged in, so the phone on mpv still waits. At the end: the clean build of `main` `89beef2` installed, 默认画质 1080P 60帧 and 线程撕裂者 on, read back with the rest of 音视频设置 as found, and the TV asleep.
* **Against the bar** (4K 杜比视界 with heavy danmaku, ripper on, unless noted; two runs each, K and D interleaved):

  | Bar | K, fixed | D, the same day | K, first check | `M18.1` / `M18.2` | |
  | :--- | :--- | :--- | :--- | :--- | :--- |
  | Flutter ≥ 50 fps | 54.6, 53.9 | 40.7, 42.2 | 54.0, 53.8 | 29.0, 33.6 | ✓ |
  | UI p90 < 25 ms | 26.8, 27.8 | 29.5, 30.2 | 17.5, 25.0 | 57.0, 43.6 | ✗, by 2–3 ms |
  | Main thread < 25 % of a core | 15.8, 17.0 % | 46.3, 45.3 % | 12.7, 13.2 % | 55.5, 51.4 % | ✓ |
  | The ripper < 0.3 of a core | 0.32, 0.31 (its threads 0.27, 0.26; GC, JIT and OkHttp 0.05); 0.07 once the buffer is full | Dart's worker 0.26, 0.26, plus `dart:io` and its share of the main thread | 0.31, 0.37 | | ✗, by 0.01–0.02 |
  | No rebuffer after the first 10 s | 0, 0 (stalls only in the first 7 s: 2 for 4.0 s, 1 for 4.7 s) | 5 (19.1 s), 6 (21.7 s) | 4 (32.3 s), 5 (34.3 s) | 2, 2 | ✓ |
  | The pipeline ≥ 50 Mbit/s (`B1`) | `kproxy` 27.0 at 16 connections, 32.2 at 64 | `proxy` 13.3, 17.4 | 10.6, 6.7 | `proxy` 19.1, 18.5 | ✗ (plain JVM fetches got 35.3 and 31.6 that day) |
  | 4K60 AVC, no rebuffer after 10 s | 0 in 291 s (one stall at 2.9 s); 0 in 148 s | | 8 (30.2 s) | 2 in 10 min | ✓ |
  | 4K60 AV1, no rebuffer after 10 s | 0 in 354 s | | 0 in 334 s | 0 in 614 s | ✓ |
  | Start at a resume position ≤ direct + 1 s (direct 3.36 s) | 8.94 s | 7.85 s | 10.22 s | on 8.00, off 3.15 | ✗ |
  | 4K start ≤ direct + 1 s (direct 2.60 s) | 2.42 s | 16.38 s | 11.04 s | on 6.19, off 2.7 | ✓ |
  | 4K D-pad step p50 ≤ 64 ms | 72.4, 64.5 ms | | 51.7 ms | 4K 96.4, 1080p 64.3 | ✗ once, at the line once |
  | 1080p no worse than `M18.1` | 56.6 fps, none after 10 s (one stall, 1.5 s at 8.8 s) | 40.4 fps, 1 after 10 s | 58.8 fps, 2 after 10 s (first fix) | 43.8 fps, none after 10 s | ✓ |

* **Reading it**:
  * **The narrow misses come with the buffer's fill.** Each CPU window is 62–77 s from 11–12 s after the first frame, and in the 4K runs that is when Media3's buffer fills: the TV's Wi-Fi took 45–70 Mbit/s in 10 s buckets (63.6 in the first 4K run, 69.5 at 1080p). The ripper's CPU per MiB was about 0.10 s, against 0.32–0.33 in the first check, so it moved about three times the bytes for the same share of a core. With the buffer full (the AV1 part of the 4K60 run) the ripper took 0.07 of a core and UI p90 was 24.8 ms. The first check's D-pad and UI p90 were measured while it rebuffered instead, with little to fetch.
  * **The pipeline isn't the cap any more.** `kproxy` got 76 % and 102 % of plain JVM fetches from the same hosts that day, and fetched its 48 MiB every time (in the first check it fell short twice). The CDN gave less than in `M18.2`: plain JVM fetches 35.3 and 31.6 Mbit/s, the best single run 49.9; Dart's 64 lost 12 fetches.
  * **The start at a resume position waits in the ripper, either one.** From the open to the first frame: 4.30–8.05 s through K, 6.38–7.77 s through D, 1.69–14.02 s direct (14.02 s a first open that met 403s from `upos-hz-mirrorakam` and reopened, as in `M18.1`). 4K's start now matches direct. So `M18.3`'s condition (the gate, 2026-12-12) holds for the start at a resume position only.
* **`B1` again** (the 4K 杜比视界 stream, 48 MiB a fetch, hosts ali, bos, 08c and cos, medians of two):

  | Mode | Connections | Mbit/s | CPU s per MiB | Cores | Main thread s/s | Failed fetches |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | `dart` | 16 / 64 | 40.4 / 17.7 | 0.180 / 0.171 | 0.86 / 0.36 | 0.49 / 0.21 | 0 / 12 |
  | `jvm` | 16 / 64 | 35.3 / 31.6 | 0.040 / 0.045 | 0.16 / 0.17 | 0.00 / 0.00 | 0 / 4 |
  | `proxy` (the Dart ripper) | 16 / 64 | 13.3 / 17.4 | 0.288 / 0.340 | 0.46 / 0.70 | 0.29 / 0.43 | 0 / 0 |
  | `kproxy` (the Kotlin ripper) | 16 / 64 | 27.0 / 32.2 | 0.109 / 0.100 | 0.34 / 0.39 | 0.00 / 0.00 | 0 / 0 |

* **The trace** (`T1k`, 30 s of 4K 杜比视界 with heavy danmaku, from about 19 s after the open): the whole TV used 335 % of 400 (the first check's 275 % rebuffered for about 16 s of its 30; `M18.2`'s Dart ripper 308 %, the ripper off 290 %). The app 142 %, the ripper 43 %, the main thread running 18 %, waiting for a core 15 % (30 % with the Dart ripper) and asleep 67 %; Flutter 56.7 fps. The busier TV is the fill running beside playback.
* **Connections, GC and memory**:
  * Sockets in `TIME_WAIT` to port 443 stay flat with K (−0.1 to +0.4 a second, against 5.6–9.8 in the first check, and 0.9–1.3 with D). K's open connections start at 41–66 and fall to 0–23 as the buffer fills; D's climb to 108–111.
  * GC took 2.2–3.0 % of a core with K while filling at 4K, 0.5 % with the buffer full, against 0.1–0.5 % with D.
  * **The Java heap**: with K at 4K, 135–142 MiB allocated in a heap of 159–166 MiB; with D, about 21 in about 41. Read every 60 s, it levels off at 150–155 MiB over 5 minutes of 4K60 AVC and about 150 over 6 minutes of AV1. The TV's growth limit is 192 MiB (no `largeHeap`). PSS is 290–320 MB with K, about 190 with D. Most of it is likely Media3's video buffer (100 MB at most on this TV, `M21.7`), which now fills while D's never did; Media3's own allocation isn't logged, so that isn't checked. The headroom is 26–33 MiB; in `M17.5a` the heap ran out at 190–192 MB with Media3 holding about 170. `M18.7`'s soak watches it.
  * 32–40 ripper threads in each run, 66 after the AV1 switch's reopen.
* **Errors**: none on the fixed build, in any run: nothing uncaught on the ripper's threads, no "ripper session failed to open", no `FATAL`, no OkHttp or Okio exception. The D runs had none either.
* **Odd things**: twice the app wasn't on top after `am start`, and the tool started it again and read 无痕模式 on before playing. The first AV1 run stopped at the user's pause before its switch to AV1, and is left out; the second replaces it.
* **Next**: the user's call on the remaining cost: close `M18.5` with it written down, or tune the fill first. Then `M18.3` for the start at a resume position, by the gate's rule; it would change the Kotlin ripper's start, which is the user's call too. The phone on mpv waits for a phone on USB. Whether the Dart ripper goes is the user's call after that.

### [2026-12-12] Task `M18.5`: A Gentler Fill — Built

* **Status**: 🔄 In progress: the user's pick on 2026-12-12, after the second device check: tune the fill before closing `M18.5`. Built and checked locally; the device check runs again on `<physical-tv>`.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperPace.kt` (new), `TvRipperProxy.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperPaceTest.kt` (new, 6 tests), `TvRipperProxyTest.kt` (1 test); `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/thread-ripper.md`.
* **Why**: the second check's narrow misses (the ripper at 0.31–0.32 of a core, UI p90 26.8–27.8 ms, 4K's D-pad p50 72.4 ms) all fell in Media3's fill, when the ripper fetched 45–70 Mbit/s for a 4K 杜比视界 stream of about 17, for about a minute and a half. With the buffer full it took 0.07 of a core. A buffer far ahead only guards against a long drop in the network, so past 20 s the fill needn't hurry.
* **What changed**, in the Kotlin ripper only:
  1. Until the player holds 20 s, a video's pieces go at full speed, as before.
  2. From 20 s on, they're requested at 1.25 times the rate the player takes the video. The buffer still grows, by a quarter of a second each second.
  3. The rate is read from the player's signals, which already come for automatic concurrency: the video bytes passed to the player, over the time it played plus what its buffer gained, in a window of 4–12 s. No bitrate comes from the play API, and a signal gap of more than 1.5 s (a pause or a stall) isn't counted as playing time.
  4. A seek or a reopen (a new request for the video) gives full speed back until the player's next signal, and so does a buffer below 20 s. At another speed, a pace below what the player takes runs the buffer down to 20 s, where the fill speeds up.
  5. Audio isn't paced. Media3's loader takes audio and video in step, so audio follows the video.
  6. Saved-up turns are capped at a second's worth, so a gap in requests doesn't become a burst.
* **How it was checked**: 53 JVM tests pass, with 7 new ones:
  * `TvRipperPaceTest` (6): the rate from the bytes and the buffer's gain, with a full buffer too; full speed below 20 s; pieces at 1.25 times the rate; a pause not counted as playing time; a seek at full speed until the player says it holds enough; saved-up turns capped.
  * `aVideoIsFilledAtThePlayersPaceOnceItHoldsEnough`: a player reading a video of 256 KiB a second through the ripper, from a CDN of 8 × 256 KiB/s, with the pace from 2 s. The ripper requested 331 KiB a second once paced (1.29 times), and 1.39–1.46 MB a second once the player said its buffer was low.
  * A first build re-armed its 250 ms timer only when a piece finished, which held the pace at 1.13 times. The test's bound now catches the other kind of fault, a pace that isn't applied at all.
* **Design notes**:
  * `B1`'s `kproxy` sends no buffer signals, so it still measures the ripper at full speed.
  * The levels of automatic concurrency are unchanged (the user, 2026-12-09). A paced video leaves connections idle and its buffer well ahead, so the pace itself never raises a level.
  * The Dart ripper isn't paced.
* **Next**: the device check again on `<physical-tv>`: 4K 杜比视界 with heavy danmaku against the bar (the ripper's CPU, UI p90, the D-pad, and rebuffers above all), 4K60, 1080p, and the starts.

### [2026-12-12] Task `M18.5`: Fewer, Larger Writes Once the Player Holds 10 s — Fixed

* **Status**: 🔄 In progress: found in the first two runs of the third device check on `<physical-tv>` (`main` `839f97a`), fixed while the check carries on.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperPace.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt` (the pace's test checks write sizes and bytes too); `docs/tv/PROGRESS.md`.
* **What the check found** (two 4K 杜比视界 heavy-danmaku runs): the pace works. The TV's Wi-Fi took 47–49 Mbit/s up to about 22 s, then 17–26. The Java heap at +85 s was 107–111 MiB, against 146–149 in the second check. Flutter drew 56.2 and 56.5 fps, UI p90 was 27.8 and 25.6 ms, and nothing rebuffered after 10 s. But the ripper took 0.35 and 0.37 of a core, against 0.31 and 0.32, for fewer bytes (20.4 and 21.7 Mbit/s against 27.7 and 26.4). Its loop thread went from 5 % to 11 % of a core, and its CPU per MiB from about 0.10 s to 0.15.
* **Why**: the ripper writes the piece at the head of the line to the player as each read arrives, 8–16 KiB at a time, and each write is a hop from the loop thread to an io thread and back. At full speed most bytes reach the player in pieces already finished, in one write each. Paced, few pieces are in flight, so the head piece is most of the bytes, and nearly every read became a write.
* **The fix**: once the player holds 10 s, a video's bytes go to it 256 KiB at a time, or at the piece's end, and a copy wakes the loop only when it reaches that much. Below 10 s, and after a seek, every read goes out at once, as before, so the start and a stall get the bytes at once. In the pace's local test the player's reads went from about 18 KiB a write to about 165 KiB, with every byte checked against the source.
* **How it was checked**: 53 JVM tests pass. With the threshold out of reach, the pace's test fails on its write size (18,116 bytes a write).
* **Next**: the third check's CPU runs again on this build (4K 杜比视界 ×2, the D-pad ×2, the trace).

### [2026-12-12] Task `M18.5`: A Paced Response Ended Short — Fixed

* **Status**: 🔄 In progress: found in the third device check's 5-minute 4K60 AVC run on `<physical-tv>` (`main` `839f97a`), fixed while the check carries on.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt` (1 test); `docs/tv/PROGRESS.md`.
* **What**: the player logged 5 load errors from the loopback, `ProtocolException: unexpected end of stream`, at +75 s to +266 s, all once the pace had started. ExoPlayer retried each and none stalled playback. The 130 s runs had none, and the second check had none.
* **Why**: since the pace (`M18.5`, 2026-12-12), every piece in flight can be passed on before the next one's turn. The serve loop then found no pieces and ended the response, short of its length. Each retry was a new request, which also put the pace back to full speed.
* **The fix**: with no piece in flight and bytes left, the loop waits for the next piece's turn.
* **How it was checked**: a new test reads a paced video whose pieces finish long before the next turn (about 340 KiB in 0.7 s, then a turn every 2 s). The response ended at 13 MB of 40 MiB on the old code. With the fix it ran on, paced at 165 KiB a second for a video of 128. The 54 JVM tests pass.
* **Next**: the third check's CPU runs and one 4K60 AVC run again on this build.

### [2026-12-12] Task `M18.5`: The Third Device Check, on the Paced Build — Measured

* **Status**: 🔄 In progress: the paced Kotlin ripper meets the bar on Flutter's frames, the main thread, the ripper's CPU, rebuffers at 4K 杜比视界, AV1 and 1080p. UI p90 and 4K's D-pad each meet it in one of two runs. Whether `M18.5` closes with them at the line is the user's call.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code.
* **How it ran**: through Remote Control on the user's Mac, on `<physical-tv>`, on 2026-12-12. Builds:
  * k3: `main` `839f97a` (the pace) with `tool/tv_m13/logging.patch`, through the whole run list. Its load errors and CPU led to the two fixes above.
  * k5: `main` `c144887` (both fixes) with the same patch, for the 4K 杜比视界, D-pad, trace, 4K60 AVC and AV1 runs. The Dart code is the same in k3 and k5 (`libapp.so` matches).
  * At the end, the clean build of `c144887` was installed, with 音视频设置 read back as found (默认画质 1080P 60帧, 线程撕裂者 on), and the TV was put to sleep.

  The other checks:
  * 无痕模式 was read on before every open.
  * Health was fine throughout (0.13–0.35 s).
  * All 18 decoder starts show `hwRender:1, secure:0, gdec:0`.
  * Every run went under `tool/tv_m17/run.sh`'s guard, and no guard stop fired.
  * No phone was plugged in, so the phone on mpv still waits.
* **Against the bar** (4K 杜比视界 with heavy danmaku, ripper on, unless noted):

  | Bar | k5, paced with both fixes | k3, paced | K, second check | |
  | :--- | :--- | :--- | :--- | :--- |
  | Flutter ≥ 50 fps | 57.1, 56.7 | 56.2, 56.5 | 54.6, 53.9 | ✓ |
  | UI p90 < 25 ms | 27.0, 22.9 | 27.8, 25.6 | 26.8, 27.8 | one of two |
  | Main thread < 25 % of a core | 15.2, 16.5 % | 16.1, 16.7 % | 15.8, 17.0 % | ✓ |
  | The ripper < 0.3 of a core (its threads, GC, JIT, OkHttp, Okio) | 0.29, 0.27 (its loop thread 6 %) | 0.35, 0.37 (its loop thread 11 %) | 0.32, 0.31 (its loop thread 5 %) | ✓, just under |
  | The ripper's CPU per MiB | 0.104 s | 0.14 s | 0.096–0.100 s | |
  | No rebuffer after the first 10 s | 0, 0 (stalls only at the start: 2 for 6.3 s, 1 for 6.4 s) | 0, 0 | 0, 0 | ✓ |
  | 4K60 AVC, no rebuffer after 10 s | one 3.3 s stall at 11.6 s, 4.6 s into the video, right after a 6.0 s start stall (Wi-Fi 9–15 Mbit/s); 0 in the next run's 147 s | 0 | 0 | ✗ by the rule, at the start |
  | 4K60 AV1, no rebuffer after 10 s | 0 in 350 s | 0 in 355 s | 0 in 354 s | ✓ |
  | 4K D-pad step p50 ≤ 64 ms | 60.9, 71.5 ms | 67.6, 70.6 ms | 72.4, 64.5 ms | one of two |
  | 1080p no worse than `M18.1` | | 58.8 fps, main 14.9 %, none after 10 s | 56.6 fps, none after 10 s | ✓ (k3) |
  | The pipeline; the starts | not run again: the pace doesn't change them | | `B1` 27 and 32 Mbit/s; resume 8.94 s, 4K 2.42 s | ✗, ✗, ✓ (second check) |

* **Reading it**:
  * **The pace works.** At 4K 杜比视界 the start's fill runs at 28–49 Mbit/s for 20–30 s, then the TV's Wi-Fi holds 16–26 until Back. The second check's fill ran at 45–64 Mbit/s for the same time, then fell to 10–33 as the buffer filled. At 1080p the pace holds about 6 Mbit/s where the second check filled at 69.5 and then idled. In `W4` (k3, three seeks outside the buffer), each seek got full speed back (46–58 Mbit/s) and nothing rebuffered after.
  * **A byte costs the same.** The ripper takes less because it fetches less at a time in the window (22–24 Mbit/s against 26–28), not because a MiB is cheaper (0.104 s against 0.096–0.100). k3's one write per read cost about 0.14 s per MiB, and the larger writes took that back.
  * **The whole TV is lighter.** In the 30 s trace from about 19 s after the first frame, the TV used 314 % of 400 (335 in the second check), the app 117 % (142), and the ripper 24 % (43). The main thread waited for a core 12 % of the time (15 %), and Flutter drew 58.8 fps (56.7).
  * **UI p90 and the D-pad are at the line.** Each meets the bar in one of two runs, where the second check met neither (its D-pad 64.5 ms was at the line). In the D-pad runs the ripper took 0.27–0.28 of a core, against 0.37.
  * **4K60 AVC's stall** came 11.6 s after the first frame by the wall clock, but only 4.6 s into the video, right after a 6.0 s start stall while the Wi-Fi ran 9–15 Mbit/s. The pace starts only once the player holds 20 s, so this was the start on a slow network, as the start stalls `M18.3` takes.
* **More from the runs**:
  * **The Java heap** fills more slowly: 107–121 MiB at the first read in the 130 s 4K runs, against 137–152. Over 5 minutes of 4K60 AVC it reaches the same level, 158 MiB at +3 minutes, 34 MiB short of the TV's 192 MiB growth limit. In AV1 it stays 16–20 MiB lower than in the second check. `M18.7`'s soak watches it.
  * **W4**, a seek 10 s back outside the buffer (k3): it plays 5.54 s after the key at the median (3.92–6.78), against `M18.1`'s 4.64 s with the Dart ripper.
  * **Sockets**: those in `TIME_WAIT` stay flat at 4K and grow 0.6–0.7 a second at 1080p and in AV1, against 0.3–0.4. The open connections fall from 44–65 to 7–13 as the pace holds.
* **Errors**: nothing uncaught, no session failures, no `FATAL` and no OkHttp or Okio exceptions on k3 or k5. The player's load errors (`unexpected end of stream` from the loopback) were k3's: 5, 146 and 19 in its 4K60 AVC, AV1 and 1080p runs, fixed by the paced response's fix. k5 had none, except one at the AV1 switch, 0.26 s after the key, as the old session closed; k3 had one at the same moment. None started a stall.
* **Next**: the user's call: close `M18.5` with UI p90 and 4K's D-pad at the line, then `M18.3` for the start at a resume position and the start stalls; or cut the ripper's cost per MiB (about 2.5 times `B1`'s plain JVM fetch) first. The phone on mpv waits for a phone on USB. Whether the Dart ripper goes is the user's call after that.

### [2026-12-13] Task `M18.5`: A Cheaper MiB Once the Player Holds 10 s — Built

* **Status**: 🔄 In progress: the user's pick on 2026-12-13, after the third check ("Cut the cost per MiB first"). Built and measured locally; the TV check comes next.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`; `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt` (1 new test, 1 more check in the pace's test, and the local CDN can stall every request from a point on); `docs/thread-ripper.md`; `docs/tv/PLAN.md`; `docs/tv/PROGRESS.md`.
* **Where a MiB's CPU went**: measured locally, on the JVM in the cloud. The setup was a local CDN with a 40 ms round trip and 64 connections. The player read at 2.2 MB/s and sent buffer signals, like 4K 杜比视界 once the pace holds.
  * The ripper took 0.010–0.014 s of CPU a MiB. Plain OkHttp fetches of the same file took 0.002, at full speed.
  * A profile (async-profiler) put about half of the io threads' time in opening each request (OkHttp's chain for each call). The loop thread's time went to each piece's own work: its coroutines, its slot and watchdog, the race, and a timer for each other node's copy, every 50 ms.
  * Pieces were about 115 KiB, one request each: about 1,400 in a minute.
* **The change**: once the player holds 10 s (the level of the larger writes):
  * A video's pieces are about 2 s of a connection's transfer, 256 KiB to 1 MiB, four to a batch. Before, a 2 MiB window was split over the connection budget, about 0.6 s of transfer a piece.
    * A fixed 1 MiB was tried first. On a 256 KiB/s connection, the piece at the head of the line took 4 s. When the buffer fell, the player then got its bytes at under three times the pace, and the pace's test failed.
  * One timer checks all of a piece's copies, every 250 ms. Before, there was one timer per node, every 50 ms.
  * Below 10 s, after a seek, and for audio, nothing changes.
* **Locally** (the same setup, runs of 30 s after 30 s of warm-up):
  * Requests fell from about 1,400 a run to 538.
  * The ripper's CPU per MiB fell from 0.0120 s to 0.0087 at the median, about 27 % less. `main` ran 0.0102–0.0135 in 6 runs; this build ran 0.0076–0.0090 in 3.
  * Its loop thread fell from 0.004–0.005 s a MiB to 0.003.
  * The timer change alone was within the runs' noise. Its gain is fewer wakeups on the loop thread, which matters more on the TV's cores than in the cloud.
* **How it was checked**: the 55 JVM tests pass.
  * New test: a node that stops sending from 6 MiB on still has each of its pieces copied from the other node within 2.5 s. Without the copy it fails: the piece is fetched again only once the stalled call times out, 5.5 s in.
  * The pace's test now also checks the size of the held pieces. With the change off it fails: 338,603 bytes, against at least 512 KiB.
* **Next**: the device check again on this build: 4K 杜比视界 ×2, the D-pad ×2, the trace, 4K60 AVC, AV1 and 1080p. It measures the ripper's CPU per MiB, UI p90 and 4K's D-pad.

### [2026-12-13] Task `M18.5`: The Fourth Device Check, on Larger Held Pieces — Measured

* **Status**: 🔄 In progress: on `<physical-tv>` the ripper's CPU per MiB fell 10–14 %, less than the 27 % measured locally, and its loop thread's share halved. The bar's results are as in the third check: UI p90 and 4K's D-pad each meet it in one of two runs. Whether `M18.5` closes is the user's call.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code.
* **How it ran**: through Remote Control on the user's Mac, on `<physical-tv>`, on 2026-12-13 (UTC).
  * k6: `main` `6af4d2f` (the larger held pieces) with `tool/tv_m13/logging.patch`. Its `libapp.so` matches k5's, so only the Kotlin changed.
  * The runs were those of the third check: 4K 杜比视界 ×2, the D-pad ×2, the trace, 4K60 AVC, AV1 and 1080p.
  * At the end, the clean build of `6af4d2f` was installed, with 音视频设置 read back as found (默认画质 1080P 60帧, 线程撕裂者 on), and the TV was put to sleep.
  * The other checks: 无痕模式 was read on before every open, health was fine throughout (0.13–0.23 s), all 9 decoder starts show `hwRender:1, secure:0, gdec:0`, and no guard stop fired.
* **Against the third check** (4K 杜比视界 with heavy danmaku, ripper on):

  | | k6, larger held pieces | k5, third check | |
  | :--- | :--- | :--- | :--- |
  | Flutter ≥ 50 fps | 56.9, 57.1 | 57.1, 56.7 | ✓ |
  | UI p90 < 25 ms | 25.9, 24.9 | 27.0, 22.9 | one of two |
  | Main thread < 25 % of a core | 16.7, 16.5 % | 15.2, 16.5 % | ✓ |
  | The ripper < 0.3 of a core | 0.27, 0.26 | 0.29, 0.27 | ✓ |
  | Its loop thread | 3.1, 3.5 % | 6.1, 5.8 % | |
  | Its io threads | 19.2, 18.1 % | 18.8, 17.1 % | |
  | Received | 24.1, 24.5 Mbit/s | 23.7, 22.0 Mbit/s | |
  | The ripper's CPU per MiB | 0.093, 0.089 s | 0.104, 0.104 s | |
  | Of that, the loop / io | 0.011, 0.012 / 0.067, 0.062 s | 0.022, 0.022 / 0.067, 0.065 s | |
  | No rebuffer after the first 10 s | 0; 2 (0.8 and 0.7 s, at 12.9 and 16.1 s) | 0, 0 | one of two |
  | 4K60 AVC, no rebuffer after 10 s | 0 in 295 s | one 3.3 s stall at 11.6 s | ✓ |
  | 4K60 AV1, no rebuffer after 10 s | 0 in 358 s, apart from the switch's reopen | 0 | ✓ |
  | 4K D-pad step p50 ≤ 64 ms | 68.7, 57.8 ms | 60.9, 71.5 ms | one of two |
  | 1080p no worse than `M18.1` | 59.4 fps, main 14.7 %, none after 10 s; UI p90 26.7 ms | (k3) 58.8 fps, 14.9 %; UI p90 13.0 ms | ✓ on frames and the main thread; UI p90 worse, one run each |

* **Reading it**:
  * **A MiB costs less, mostly on the loop thread.** Its CPU per MiB halved (0.011–0.016 s, against 0.021–0.027), and it carries about 70 % of the saving. In the D-pad runs the ripper took 0.095 and 0.099 s per MiB (0.111 and 0.115), and in 4K60 AVC 0.102 (0.116). In the 30 s trace the ripper took 18.6 % of a core at 18.9 Mbit/s, against 23.9 % at 17.9: 0.083 s per MiB against 0.112, about 26 % less.
  * **The io threads now carry about 70 % of the cost**, and their CPU per MiB fell only 6–9 %. Reading the bodies and writing them to the player costs about the same per byte whatever the piece size. The local profile showed the same: once pieces were larger, most io time was in the socket's reads and writes. `B1`'s plain JVM fetch took about 0.04 s per MiB with no player to write to, so the ripper is now about 2.1–2.3 times it, against 2.5.
  * **The whole TV is a little lighter**: in the trace it used 304 % of 400 (314 in the third check), the app 109 % (117), and Flutter drew 59.0 fps (58.8).
  * **The two short stalls** (0.8 and 0.7 s, in one 4K 杜比视界 run) came 12.9 and 16.1 s after the first frame, in a start that stalled four times in its first 16 s while the TV's Wi-Fi ran 13 Mbit/s. The player held less than 10 s throughout, so the larger pieces weren't in use. Below 10 s the change only checks a piece's copies with one timer instead of one per node, at the same 50 ms. These are start stalls on a slow network, as `M18.3` takes.
  * **UI p90 and the D-pad stay at the line**: each meets the bar in one of two runs, as in the third check.
  * **1080p's UI p90** was 26.7 ms, against 13.0 in the third check's one run, with its p50 9.9 ms (9.5) and 59.4 fps (58.8). The ripper took less there (0.11 of a core, against 0.16), so this one run doesn't point at it; a second run would tell whether it holds.
* **More from the runs**:
  * **The Java heap** peaked at 148.9 MiB in 4K60 AVC (158.2 in the third check), of the TV's 192 MiB growth limit.
  * **The AV1 switch** played 6.7 s after the key (4.4 s in the third check, 5.4–5.5 s in the first two). It logged two load errors as the old session closed: `unexpected end of stream`, as before, and a `ConnectException` to the loopback 2 ms later. The first check had the same pair at that moment. A quality switch's wait is `M18.1`'s `W5`, for `M18.3`.
  * **Sockets**: those in `TIME_WAIT` grow 0.2–0.5 a second, and the open connections fall from 47–61 to 6–14 as the pace holds.
  * The ripper logs no line per request, so the TV's requests per MiB weren't read.
* **Errors**: no load errors in any run, apart from the AV1 switch's two. Nothing uncaught, no session failures, no `FATAL` and no OkHttp or Okio exceptions.
* **Next**: the user's call. Either close `M18.5`, with UI p90 and 4K's D-pad at the line, and go on to `M18.3` for the start at a resume position, the start stalls and the quality switch; or cut the io threads' cost first, which would mean reading and writing past OkHttp's 8 KiB segments, with a smaller gain likely. The phone on mpv waits for a phone on USB. Whether the Dart ripper goes is the user's call after that.

### [2026-12-13] Task `M18.5`: The Thread Ripper's Load, as One Kotlin Service — Done

* **Status**: ✅ Done 2026-12-13, the user's call after the fourth device check ("Close M18.5, then M18.3").
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code.
* **Where it closed**, on `<physical-tv>` at 4K 杜比视界 with heavy danmaku and the ripper on, against the bar the user confirmed at `M18.2`'s gate:
  * Met: Flutter at 57 fps; the main thread at 16–17 % of a core (46–56 % with the Dart ripper); the ripper at 0.26–0.27 of a core; 4K60 AVC and AV1 without a rebuffer after 10 s; 4K playing 2.4 s after the open; 1080p's frames and main thread.
  * At the line, accepted by the user: UI p90 (24.9 and 25.9 ms) and 4K's D-pad p50 (57.8 and 68.7 ms), each under the bar in one of two runs.
  * Missed, and left to `M18.3`: the start at a resume position (8.9 s against 3.4 s direct, in the second check), and the start stalls on a slow network (one 4K 杜比视界 run in the fourth check stalled twice briefly at 13 and 16 s).
  * `B1`'s pipeline (27–32 Mbit/s in the second check) was the network that day: plain JVM fetches got 32–35.
* **Left from it**:
  * The run on `<phone>` on mpv waits for a phone on USB and moves to `M18.7`'s device pass.
  * The Dart ripper stays for platforms other than Android and behind `--dart-define=M18_DART_RIPPER=true`. Whether it goes is the user's call.
  * The ripper's CPU per MiB is now about 2.1–2.3 times `B1`'s plain JVM fetch, most of it in reading the bodies and writing them to the player.
* **Next**: `M18.3`, which starts by timing the waits again on `main` with the Kotlin ripper: the start at 0:00 and at a resume position, 4K's start, a seek outside the buffer, and a quality switch.

### [2026-12-13] Task `M18.3`: Start-Up and Seeking, the Trace Session — Planned

* **Status**: 🔄 In progress: started 2026-12-13, the user's call as `M18.5` closed.
* **Files Changed**: `tool/tv_m18/start_trace.patch` (new, a logging patch for device sessions, never shipped); `docs/tv/PLAN.md` (`M18.3`: where the start at a resume position waits, and the session's runs); `docs/tv/PROGRESS.md`.
* **Why a trace first**: the start at a resume position missed the bar in `M18.5`'s second check (8.9 s against 3.4 s direct), and the wait was in the ripper's start. A local replay of it doesn't show the wait. It used a local CDN with a 40 ms round trip, read both tracks from byte 0 for the index, then from the position. The ripper passed 2 MiB of each track 1.5–2.6 s after the open, and direct took 3.7 s. So the TV's network or Media3 adds it, and the session logs every request to find which.
* **The patch**: Media3's loads, state changes and first frame, from the open (`TvExoTrace`); the ripper's requests, probe, heads, pieces (host, slot wait, head, time, outcome) and automatic mode's levels (`TvRipperTrace`). The ripper's half compiles with the JVM stand-ins; the Mac's build compiles the rest.
* **Next**: the session on `<physical-tv>` (`W1`–`W5`, three each, `W2` direct too), then the biggest wait first.

### [2026-12-13] Task `M18.3`: Start-Up and Seeking, the Trace Session — Measured

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: what the session found), `docs/tv/PROGRESS.md`.
* **The session**: `main` `2787f75` with `tool/tv_m18/start_trace.patch`, `W1`–`W5` three times each, and `W2` direct three times. It ended on the clean build of `2787f75`, and the TV was put to sleep.
* **The waits** (medians, timed as in `M18.1`):
  * `W1` 1080p from 0:00: 2.3 s.
  * `W2` 1080p at a resume position (1:30): 5.9 s through the ripper, 3.4 s direct.
  * `W3` 4K 杜比视界 from 0:00: 2.4 s to the first frame, then stalls of 0.5–7.3 s in its first seconds.
  * `W4` a seek of −10 s: 6.0 s at 1080p, 5.5 s at 4K. At 4K the bytes from the keyframe to the position run to 13–16 MiB.
  * `W5` the quality switch: 4.0 and 3.0 s, quicker than in `M18.1`.
* **Where `W2` waits**:
  * The app's part before the player opens takes 1.1–1.5 s either way.
  * Media3 reads the index first: 0.8–1.2 s through the ripper, 0.3–0.6 s direct.
  * From the request at 1:30 to the first frame: 3.1–5.8 s through the ripper, 1.45 s direct. The first frame needs about 3.3 MiB in order from the keyframe, ten pieces of 338,603 bytes, so each slow piece holds the player.
* **Why the pieces are slow**:
  * **A piece and its one rescue both silent.** 29 copies timed out in the session, all without a byte, at the 5.5 s first-byte watchdog: `estgoss` 10, `mirrorali` 10, `mirrorhw` 5, `mirror14b` 3, `mirrorbd` 1. When a piece's first copy and its rescue both stayed silent, the player waited for both timeouts. The next copy then finished in 0.35–1.1 s on `mirrorcos` or `mirror08c`. These were `W3`'s stalls too. One rescue trickled 180 KB over 15.5 s.
  * **Rescues went to slow nodes.** A piece's other copies are ordered by speed, so rescues often went to mirrors that are slow to answer. Heads per host (median / p90, and the share of copies that waited over 1 s): `mirror08c` 320 / 1087 ms, 11 %; `mirrorhw` 926 / 2559 ms, 62 %; `estgoss` 37 %; `mirrorbd` 43 %; `mirror14b` 61 %. `mirrorakam` and `mirrorcosov` answered quickly, but only early in a stream. `mirrorali`'s first copies had slow heads too (1.1–2.1 s).
  * **The rescues came late.** They started 0.28–3.1 s after a piece's first copy (median 0.92 s), and 12 of 33 waited for a free connection, up to 1.18 s.
  * **Sometimes every node was slow at once**, which looks like the TV's link, and no choice of node helps there.
* **Next**: a third copy for a piece whose copies are all silent, and rescues on nodes that answer quickly, measured locally first (below).

### [2026-12-13] Task `M18.3`: A Third Copy for a Silent Piece — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Under the user's pick on 2026-12-13 ("Close M18.5, then M18.3"), which gave `M18.3` the start at a resume position and the start stalls. Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperHosts.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What changes**, the first two only while the player holds under 10 s, as at a start and after a seek, when it waits on each piece in line:
  * **A third copy.** Once a piece's first copy and its rescue are both silent (no byte yet, or none for a check's interval, and the latest past one and a half usual heads), a third copy goes out to the next node. It takes the place of the copy silent longest, which is cancelled, so the piece keeps the connections it had and 线程数 still bounds them all.
  * **Rescues on nodes quick to answer.** The ripper keeps each node's usual wait for a head (a moving average, silent waits counted too). A piece's rescues go to the nodes quickest to answer, and its first copy stays where upstream puts it. Nodes not measured yet count as the ripper's usual head.
  * **Silent nodes avoided for a while**, at any time: a copy that lost its piece to another copy after sending nothing for three usual heads (at least 1 s) blocks its node for the next pieces as a failure does (6 s, doubling), without counting toward a ban.
  * At a start the head race is as before, and once the player holds 10 s a piece has two copies as `M18.5` left it.
* **How it was checked**:
  * A new test, `aPieceWhoseTwoCopiesAreSilentGetsAThirdAtAStart`: a 3 MiB read where two of three local nodes stall every request for 10 s after its first MiB, and the third runs at 256 KiB/s. It took 12.7 s with two copies, 8.2 s when the third copy waited for a free connection, and about 3.9 s with the third copy taking a silent one's place. The bytes match, and the test asks for under 6 s.
  * All 56 of the ripper's Kotlin tests pass, among them the one that keeps eight connections at most under eight threads.
  * The local replay of a resume start (eight local nodes, three slow to answer, one often silent, several seeds) is no slower than `main`, and a little quicker from the resume's head. It doesn't reproduce the TV's link-wide slow spells.
* **Design notes**:
  * Sending the third copy on top of the two, past 线程数, was tried first and broke the test that keeps the connections within 线程数, so it takes a silent copy's place instead.
  * `pieceCandidates` stays as upstream's, since the resolver's fixtures check it against upstream; the rescues' order is changed after it, in the proxy.
  * A trickling copy (bytes, but slowly) isn't silent, so it keeps its place; the pace and the watchdog's gaps cover it as before.
* **The trace patch**: `tool/tv_m18/start_trace.patch` applies to the new code, and also logs each third copy (`copy … after 2 silent`). Its ripper half compiles with the JVM stand-ins.
* **Next**: the session's runs again on `<physical-tv>`, with the patch.

### [2026-12-13] Task `M18.3`: The Third Copy on the TV — Checked

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check), `docs/tv/PROGRESS.md`.
* **The session** (t2): `main` `7bbd882` with `tool/tv_m18/start_trace.patch`, the runs of the trace session (t1) again, three each, and one 3-minute 4K 杜比视界 heavy-danmaku run. The TV refused the Mac's adb key first, and the user paired it again. It ended on the clean build of `7bbd882`, with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep. 无痕模式 was on for every run, health never hung, every decoder start was `hwRender:1, secure:0, gdec:0`, and no guard stop fired.
* **Stalls fell**: after a start or a seek, 9 stalls of 37.2 s in all became 7 of 14.7 s. In `W3`'s first 10 s of play, 4 stalls of 12.0 s became 4 of 8.1 s, and no open stalled after 10 s. The 5.5 s timeouts fell from 29 to 11, and none reached the 15 s limit (t1: 1).
* **The opens didn't get quicker** (playing, median and range, in s; direct the same day 3.14 against t1's 3.35):

  | Wait | t1 | t2 |
  | :--- | :--- | :--- |
  | `W1` 1080p from 0:00 | 2.33 (2.30–2.59) | 2.33 (2.07–3.52) |
  | `W2` 1080p at 1:30 | 5.94 (5.35–8.62) | 6.78 (4.19–6.79) |
  | `W3` 4K 杜比视界 from 0:00 | 2.38 (2.36–3.22) | 3.32 (3.12–3.38) |
  | `W4` −10 s at 1080p | 6.00 (3.55–6.38) | 5.52 (5.32–8.78) |
  | `W4` −10 s at 4K | 5.48 (3.82–7.50) | 5.22 (4.07–6.43) |
  | `W5` to 杜比视界 | 4.04 (3.90–4.46) | 4.97 (4.02–6.50) |
  | `W5` back to 1080p | 3.03 (2.70–3.13) | 4.00 (3.09–4.17) |

  Three runs each don't separate `W2` from the network's noise, but `W3`'s three opens and `W5`'s switches were all at or past t1's slowest.
* **The third copies**: 96, a median 1.9 s after the piece's first copy (t1's next copy came only after a 5.5 s timeout). The third finished its piece in 53, the first rescue in 36, the first copy in 2, and the next round, after all three failed, in 4 (6.2 s median). A piece was done a median 0.91 s after its third copy went out. In 83 the third replaced a silent first copy or rescue, which had run 0.78–4.61 s.
* **Where long waits remained**: pieces whose copies were all on slow or silent nodes, the third included. `mirrorhw` was slowest again (second copies' head 2.2 s at the median) and took 16 of the 96 third copies, with a 2.8 s head when it answered. Its cancelled copies took 0.4–3.7 s to end, and 3 failed on `UnknownHostException`, which suggests a slow name lookup, though the trace can't tell it from the connect.
* **Once the player holds 10 s nothing regressed**: in the heavy run, no rebuffer after the first 10 s, Flutter at 58.1 fps, UI p90 21.8 ms, the main thread at 15.1 % of a core, and the ripper at 0.17 of a core (0.078 s per MiB, over a longer window than the fourth check's, so not a saving).
* **Errors**: none uncaught, no `FATAL`, no ANR, no ripper errors. Load errors as in t1: `W2` direct's 403s from `mirrorakam`, and `W5`'s pairs as an old session closes (`unexpected end of stream`, then a `ConnectException` to the loopback proxy).
* **Reading it**: the change does what it was for, the stalls in a start and after a seek, but a start's first seconds were slower in `W3` and `W5`. One likely cause, from the code: each replaced copy also took its node out for 6 s or more, as a failure does, and a node taken out is left out of the rescues and of the next request's nodes. With 83 replacements, that left the rescues to fewer nodes, `mirrorhw` among them.
* **Next**: the third copy without taking a silent node out, compared on the TV with t1 and t2 in turn.

### [2026-12-13] Task `M18.3`: Three Builds in Turn on the TV — Measured

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the comparison, and what the start at a resume position still waits for), `docs/tv/PROGRESS.md`.
* **Why**: the first check of the third copy (above) found the opens slower than t1's. A build whose silent copies only count toward their node's answer time, without taking the node out for a while (t3, PR 115 as a draft), was compared with t1 (`2787f75`) and t2 (`7bbd882`), each with the trace patch.
* **The session**: four rounds, the build order turned each round (t1, t2, t3 / t2, t3, t1 / t3, t1, t2 / t1, t2, t3). Each build ran `W2`, `W3` and `W5` once a round, each in a fresh app process, and `W2` direct ran at the start and the end. It ended on the clean build of `7bbd882`, with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep. 无痕模式 was on for all 38 runs, health never hung, all 62 decoder starts were `hwRender:1, secure:0, gdec:0`, and no guard stop fired.
* **The waits** (playing, median and range, in s):

  | Wait | t1 | t2 | t3 |
  | :--- | :--- | :--- | :--- |
  | `W2` 1080p at 1:30 | 7.65 (6.19–17.56) | 8.72 (7.96–9.72) | 8.06 (6.81–9.94) |
  | `W3` 4K 杜比视界 from 0:00 | 3.42 (3.27–3.59) | 3.68 (3.17–3.83) | 3.55 (3.37–9.31) |
  | `W5` to 杜比视界 | 6.52 (4.18–9.35) | 4.80 (3.87–6.31) | 5.34 (4.70–7.99) |
  | `W5` back to 1080p | 2.94 (2.62–6.09) | 4.05 (2.69–4.58) | 2.92 (2.72–3.84) |

  `W2` direct took 3.48 s at the end (7.27 s at the start, an open that hit 403s on `mirrorakam` and reopened). With four runs each, the rounds vary more than the builds, and no build is clearly quicker to open.
* **Stalls and timeouts**: in all runs, t1 stalled 8 times (22.1 s), t2 7 times (18.2 s) and t3 4 times (11.2 s), though one t3 open of `W3` waited 6.2 s between its first frame and playing, which isn't counted as a stall. The 5.5 s timeouts were 30, 9 and 21, 13 of t3's in one `W5` run where `mirrorali` and `mirrorhw` were silent at once. In t1, 13 pieces had their first copy and their rescue both time out and started over 5.8–11.0 s after the first copy, the old behaviour the third copy replaced.
* **The third copies**: t2 115, t3 106. The third finished its piece in 60 (a median 1.01 s after it went out) and 45 (1.79 s); the next round, after all three failed, in 3 and 8.
* **Taking a silent node out didn't narrow the rescues**: in an open's first 10 s, the rescues went to a median of 10 nodes in each build. Without it (t3), `mirrorhw` got more copies (224 against 181) and more timeouts (8 against 2); its heads were about 1.7 s at the median in every build.
* **Errors**: none uncaught, no `FATAL`, no ANR, no ripper errors. `W5`'s usual pairs as an old session closes, and in one t2 `W5` a `SocketTimeoutException` during 杜比视界's playback with no stall.
* **Reading it**: t2, the third copy as on `main`, keeps its place: fewer timeouts than t3, and its third copies won sooner. PR 115 was closed unmerged. The first check's slower opens were the network's variation, not the change.
* **What the start at a resume position still waits for**: from the request at 1:30, the head race takes 1.2–1.8 s before any piece starts, about as long as direct's whole 1.4–1.6 s to the first frame. Then about 3.2 MiB comes in pieces of about 330 KiB, each its own request on its own node, and the first frame waits for the slowest. Direct reads the same bytes on one connection in about a second.
* **Next**: pieces that start with the head instead of after it, and the first bytes streamed from the head's node as direct does, while the pieces work ahead. Measured locally first, then on the TV.

### [2026-12-14] Task `M18.3`: What the Start at a Resume Position Waits For — Measured

* **Status**: 🔬 Measured, from the traces of the two sessions above (t2 and t3, 64 opens). No device was used. Markdown only, in the same commit as the change below.
* **Per connection** (ok video copies, bytes over the time after their head): 16.2 Mbit/s at the median. A new connection's copies ran at 5.2 Mbit/s with a 1,021 ms head, and a reused one's at 17.7 with a 297 ms head; a 1 MiB piece on a reused connection ran at 18.6. 66 % of all ok copies spent less time transferring than waiting for their head.
* **Silence is on new connections**: 741 of the 773 video copies silent for 1.5 s or more were on new connections. On reused ones, `estgoss`, `mirrorali`, `mirror14b` and `mirror08c` finished 92–96 % of their copies.
* **`W2` from a fresh app process** (9 opens): the head's race sent 8 copies to 8 nodes, all on new connections. The winner's head took 0.97–1.56 s, and the head was sent 1.16–1.84 s after the request. The race's other copies were cancelled, closing their connections. The first 12 pieces (331 KiB each) then went out together, all to the winner's node in 9 of 11 opens: one took the head's connection, and the others opened 10–11 new ones (heads 0.95–1.24 s at the median per open). The 13th waited for one of the 16 slots. The first frame came 0.07–0.56 s after the 14th piece.
* **Warm**: in the same process 26 s later, with the connections still open, the same start had its head in 0.43 s and its first frame 1.97 s after the request, against 3.5 s direct that evening.
* **The slowest pieces**: in 6 of the 9 fresh starts the last of the first 13 pieces came 2.5–3.8 s after the median one, in 5 of them because first copies on new connections never answered. When `estgoss` won the race, 3–8 of its first copies never answered.
* **The index read** used `mirrorakam` (an original), whose new connections answered in 236 ms; the head's race never tries the originals.

### [2026-12-14] Task `M18.3`: Connections Opened While the Index Is Read — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What changes**:
  * **Connections opened ahead**: as the player opens a track, the ripper opens two connections to each node a start races (up to 9), each with a one-byte request, once per node in a session. They run while the player reads the index, about a second, and take no slot: in a slot they waited behind the index read's pieces until too late. A node's answer time is recorded for the rescues' order.
  * **The race's answered copies finish**: a start's race no longer cancels the copies that have their response head; they read their 64 KiB, so their connections stay open and their nodes are measured. The first pieces after the head wait up to 0.3 s for them, then spread over those nodes by speed and reuse their connections, instead of all going to the winner's node on new ones.
* **How it was checked**:
  * A new test, `aStartAtAResumePositionUsesConnectionsOpenedWhileTheIndexIsRead`: three local nodes where a new connection's first answer takes 500 ms more; the player reads 4 KiB from byte 0, waits 0.7 s, then asks for 2 MiB at 8 MiB. 1.04 s and 4 new connections without the warm-up, 0.20–0.21 s and 0–1 with it, in three runs.
  * Two tests adjusted for the warm-ups' one-byte requests: `aRequestFromTheFileStartNeedsNoSeparateProbe` runs without them (a separate probe would also be one byte), and `unknownPathsCannotTurnTheListenerIntoAnArbitraryUrlProxy` checks that only the registered node's warm-ups reached the CDN.
  * All 57 of the ripper's Kotlin tests pass.
  * The local replay of a resume start, with nine nodes, new connections 0.6 s slower than reused ones and one new connection in ten silent: the head 2.09 → 1.48 s from the open, the 4 MiB after the position 4.19 → 2.57 s (8 seeds each), about a third fewer new connections in all. With the warm-up alone, the 4 MiB came as soon, but the first MiB 0.6 s later, and with more new connections.
* **Design notes**:
  * Warm-ups outside the slots raise the session's connections above 线程数 for about a second at an open, by up to 18. They download a byte each.
  * A node that ignores the range would send the whole file to a warm-up, so only a one-byte 206 answer is read; anything else is closed.
  * A start from 0:00 doesn't wait for the warm-ups: its probe doubles as the head, as before.
* **Next**: `tool/tv_m18/start_trace.patch` for the new code (it logs each warm-up and the kept copies), then `W2`, `W3` and `W5` on `<physical-tv>`, the new build against `main`, in turn.

### [2026-12-14] Task `M18.3`: Connections Opened Ahead, on the TV — Checked

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only, in the same commit as the change below.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check), `docs/tv/PROGRESS.md`.
* **The session**: m = the build before the change (t2, the same code as `main` before PR 117) and n = `93ced41` (PR 117), each with `tool/tv_m18/start_trace.patch`. Four rounds, the order turned each round (m, n / n, m / m, n / n, m); in each, each build ran `W2` (1080p at 1:30), `W3` (4K 杜比视界 from 0:00) and `W5` (1080p to 杜比视界 and back), each in a fresh app process. `W2` direct ran at the start and the end. All 26 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, secure:0, gdec:0`, no guard stop, health quick after each, and no uncaught error, `FATAL`, ANR or ripper warning. It ended on the clean build of `93ced41`, with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep.
* **The waits** (first frame, median and range, in s, from `am start` for `W2` and `W3`, from the key for `W5`):

  | Wait | m | n |
  | :--- | :--- | :--- |
  | `W2` 1080p at 1:30 | 8.98 (7.22–10.46) | 8.59 (7.47–24.01) |
  | `W2`, from the request at 1:30 | 6.69 (4.96–8.08) | 6.10 (4.96–21.58) |
  | `W3` 4K 杜比视界 from 0:00 | 2.93 (2.67–3.23) | 3.16 (2.96–3.32) |
  | `W5` to 杜比视界 | 5.85 (2.27–6.03) | 6.59 (1.65–11.79) |
  | `W5` back to 1080p | 2.67 (2.08–3.38) | 2.24 (1.91–2.99) |

  `W2` direct: 3.34 and 3.94 s to the first frame, without a stall.
* **`W2`, from the request at 1:30** (medians, m against n): the head sent 1.35 against 1.16 s; the first piece done 2.01 against 2.10, since n waits up to 0.3 s for kept copies first; all 13 first pieces done 6.35 against 5.75. The index read took 0.2 s longer on n (1.13 against 0.93 s), so from the app's start the head left at the same time. Four opens each, so a hint only.
* **The warm-ups miss a fresh app's head race**: they start as the player opens, 1.18–1.27 s before the request at 1:30, and their new connections answered after 2.3–2.9 s at the median per open, while the race's own new connections answered 1.04–1.28 s after the request. None had answered when the race went out, every race copy in all 8 opens was on a new connection, and 0–2 of the first 13 pieces used a warm-up's connection. A warm-up's new connection took 1.6–2.3 times as long as a piece copy's to the same node; they start 18 at once, which may be why (not measured).
* **Where they help**: on `W5`'s switches 3–13 of the 18 had answered before the request, most on pooled connections (head 374 ms at the median); 153 piece copies over the evening used a warm-up's connection (head 332 ms). The first copy to each mirror in a process answered in 1,161 ms at the median against 2,054.
* **Kept copies**: 12 kept lines with 16 copies, 12 of them done within the 0.3 s. When they finished in time (two opens) the first 13 pieces spread over two or three nodes and were all done 4.61 and 5.40 s after the request, against m's 4.86–7.78 s. When they didn't, all 13 went to the winner's node, as on m.
* **The slow open** (n, round 2, 21.6 s from the request): two pieces' first copies never answered, their rescues timed out at 5.5 s, and their third copies on `mirrorali` answered and then trickled 257 and 294 KB until the deadline. m's watchdog treats a trickle the same.
* **Stalls and errors**: m 6 stalls (16.2 s), n 5 (10.1 s), nearly all in `W3`'s first seconds. 5.5 s timeouts: m 1, n 7, in five races of two runs. Silent copies: m 7.2 %, n 5.9 %. No piece got anything but 206 or no answer; no 4xx, 429 or 5xx. `W5`'s usual loopback pairs at the switches, alike in both. 28 of 357 warm-ups failed: `estgoss` hung until 15.4–16.7 s in one of its two warm-ups in 9 of 20 opens, holding a connection and an io thread; `mirrorhw` had 6 `UnknownHostException`s, as on evenings without warm-ups.
* **Reading it**: the warm-ups and kept copies make `W2` a little sooner and switches back quicker, without CDN trouble, but don't reach a fresh app's head race, and `W2` still takes about 8.6 s against direct's 3.3–3.9. They stay as they are on `main`. `W3` from 0:00 starts in about 3 s: its probe doubles as the head and comes from the play API's own node, and the first pieces follow it. The start at a resume position only races the mirrors. The change below lets it race that node too.

### [2026-12-14] Task `M18.3`: The Play API's Own Node in a Resume Start's Race — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperHosts.kt`, `TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperHostsTest.kt`, `TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **What changes**:
  * A track remembers the node that served its probe, the first bytes the player read. When that node isn't one of the mode's mirrors (the play API's own node, `mirrorakam` on `<physical-tv>`), a start at a resume position or a seek races it with the mirrors for the head.
  * While the player holds under 10 s, it stays among the nodes each batch of pieces is spread over, weighted by its measured speed like the mirrors. Once the player holds 10 s, the pieces go to the mirrors only, as before.
  * A start's first pieces always include the head's node, with the measured nodes beside it. Before, a node outside the mirrors could only be there when nothing else was measured.
  * Nothing changes when the probe came from a mirror, or while that node rests after a failure or is banned.
* **How it was checked**:
  * New tests: `aStartAtAResumePositionRacesTheNodeThatServedTheIndex` (two mirrors whose answers take 600 ms and the original at once; the head at 8 MiB comes from the original and 2 MiB arrive in under 600 ms; it fails on `main`) and `aStartLeadsWithTheProbesNodeWhenTheMirrorsLeaveItOut` (the order, and not while the node rests).
  * `parallelChunksArriveInExactFileOrderWithSharedConnectionLimit` now runs without warm-ups. Since PR 117 a node's two warm-ups, which take no slot, could lift its peak past the limit for a moment, failing it about one run in four on `main` too.
  * All 59 of the ripper's Kotlin tests pass.
  * The local replay of a resume start (nine mirrors at a 300 ms round trip, one new connection in ten silent, and the original at 80 ms; 7 seeds each), from the open: the head 1.43 → 0.75 s, the 4 MiB after the position 2.32 → 1.46 s, 16 MiB 4.09 → 2.62 s. Keeping the node only for the first batch gave 0.76, 1.89 and 3.84 s. With the original near but at an eighth of the mirrors' rate per connection, the 4 MiB came 0.7 s later (3.20 s against 2.54, 4 seeds), as a start from 0:00 already does on such a node. With no original, the times matched `main`'s (the 4 MiB 2.55 s against 2.57, 6 seeds).
* **Design notes**:
  * A start from 0:00 already took its head and first pieces from this node through the probe. This makes a start at a resume position, a seek and a quality switch's reopen do the same.
  * Its weight follows its measured speed, so a slow original gets fewer pieces once the mirrors are measured. Its first pieces still go to it while nothing else is measured, which is the slow case above.
  * The dead-link verdict still counts the mirrors only: a refusal from the original doesn't make a link dead.
* **Next**: `W2`, `W3`, `W4` and `W5` on `<physical-tv>`, this build against `main`, in turn, with `W2` direct at both ends to tell the evening's network, and the original's rate per connection read from the trace.

### [2026-12-14] Task `M18.3`: The Play API's Own Node, on the TV — Checked

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check, and what's left after it), `docs/tv/PROGRESS.md`.
* **The session**: m = `93ced41` and o = `0056d76` (PR 118), each with its own `tool/tv_m18/start_trace.patch`. Four rounds, the order turned each round (m, o / o, m / m, o / o, m); in each, each build ran `W2` (1080p at 1:30), `W3` (4K 杜比视界 from 0:00), `W4` (1080p at 1:30, about 15 s of play, then a seek of −10 s) and `W5` (1080p to 杜比视界 and back), each in a fresh app process. `W2` direct ran at the start and the end. All 34 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, secure:0, gdec:0`, no guard stop, health quick after each, and no uncaught error, `FATAL`, ANR or ripper warning. It ended on the clean build of `0056d76` (the tree of `main`'s merge `77e09e8`), with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep.
* **The waits** (median and range, in s, from `am start` for `W2`, `W3` and `W4`'s open, from the key for the seek and `W5`):

  | Wait | m | o |
  | :--- | :--- | :--- |
  | `W2` 1080p at 1:30, first frame | 6.20 (5.97–12.26) | 4.96 (4.76–5.45) |
  | `W2`, from the request at 1:30 | 3.79 (3.61–9.67) | 2.42 (2.36–3.06) |
  | `W3` 4K 杜比视界 from 0:00, first frame | 3.14 (2.74–3.41) | 2.97 (2.78–3.17) |
  | `W3`, playing | 3.83 (3.57–4.01) | 4.64 (4.05–10.28) |
  | `W4` open at 1:30, first frame | 10.14 (8.21–12.37) | 4.70 (4.44–5.31) |
  | `W4` seek −10 s, first frame | 2.91 (1.97–3.34) | 1.05 (0.82–1.60) |
  | `W5` to 杜比视界, first frame | 4.57 (4.33–5.18) | 2.53 (1.64–3.56) |
  | `W5` back to 1080p, first frame | 2.68 (2.35–4.79) | 2.65 (2.07–3.12) |

* **The play API's node** was `mirrorakam` in every run, for video and audio. On o it won 19 of the 20 head races it joined (heads of 49–112 ms at the median by wait, against 254–1,080 ms for m's winning mirrors) and finished nearly all of the first 13 pieces. In `W2` and `W4`'s opens those were in 0.83–2.15 s after the request, against 3.35–9.84 s on m. Per connection, against the mirrors in the same runs: a head in 217 ms on a new connection (1,060) and 67 ms on a reused one (289); 1,312 KiB/s a copy on a new connection (953) and 2,197 on a reused one (2,069).
* **Until the player holds 10 s, then the mirrors**: before that point the node finished 799 of o's 870 video pieces in `W2` and `W4`; after it, the mirrors got 260 of the next 276 first copies. The other 16 came where the player's buffer fell back under 10 s, or where it asked again after a mirror's piece trickled and the node won the new race. o reached the 10 s sooner: 3.4–5.7 s after the request against 4.9–11.9.
* **What m's slow opens waited on**: in `W2`'s slowest open and all four of `W4`'s, a mirror's piece whose first copy, on a new connection, sent nothing or a few KB and was cancelled; a rescue or third copy finished it 5.7–9.8 s after the request. On o, 11 of 12 opens and seeks let the first frame through on a piece the node finished on a reused connection.
* **Stalls**: m 5 (8.0 s), o none. Four of m's were `W3`'s, 1.2–3.8 s after it started playing: m's `W3` takes its first 15 pieces from the node through the probe, then every piece from the mirrors, and each stall waited on one of pieces 16–31 whose first copy, on a mirror's new connection, never answered. On o the node served 54–56 of `W3`'s first 60 pieces.
* **`W3` played later on o** (4.64 s against 3.83). Its first frame came as soon, but with the same bytes held (3.94 MiB of video, 2.06 MiB of audio, the amount m started on) the player became ready 1.22–1.65 s later, against 0.38–1.10 s on m, and o held those bytes at about the same time (0.22 s later, 0.75 s sooner, 0.16 s later in rounds 1–3). The trace logs the ripper's pieces, not the player's reads, so where that time went isn't known. The TV's CPU, shared by a busier ripper and the 4K decoder's start, is one candidate, not tested.
* **One long wait on o** (round 4, `W3`, 7.38 s between the first frame and playing): the node's copy of piece 5 ended short of its range (`ProtocolException`, after 170 KB); its rescue on `mirrorali` went out, and when both counted as silent a third copy went to `mirrorhw` in place of the rescue. `mirrorhw`'s DNS was failing in that process, and its copy hung alone 6.7 s until its timeout. Another mirror then finished the piece.
* **Errors**: no copy got a status but 206, and none a 403. Silent copies: m 5.2 %, o 2.7 %. 5.5 s timeouts: m 12, o 16 (`mirrorhw`'s DNS in two). 4 of the node's 3,003 copies on o ended short (`ProtocolException`), each covered by a rescue. `W5`'s usual loopback pairs at the switches, alike in both, and on o one player read timeout while a mirror's piece trickled, after which the player asked again from that byte. Warm-ups failed 30 of 427 (m) and 25 of 428 (o), mostly `estgoss` timeouts and `mirrorhw`'s DNS.
* **`W2` direct** took 6.69 and 6.79 s that night: the play API put one track on `mirrorakam`, and the player's own request to it got 403 four times before it opened the backup on `mirrorcosov`, 3.5–3.7 s in all. Without that, about 3.0–3.3 s, as the night before. The ripper's requests to the same node got 206 throughout.
* **Reading it**: the node stays as PR 118 left it. The start at a resume position is now 4.96 s against about 3.0–3.3 s direct, still 1.7–2 s over against the bar's 1 s: the first 13 pieces are in 1.1 s after the request, the first frame 1.3 s later, and the index read before the request takes about 1.1 s against 0.3–0.6 s direct. `W3` playing 0.8 s later is a regression to find. And a third copy shouldn't replace a silent copy when the piece's other copy has already ended.

### [2026-12-14] Task `M18.3`: A Third Copy Beside a Piece's Only Running Copy — Fixed

* **Status**: 🔨 Built, in the Kotlin ripper only. Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch` (it logs how many copies are running when a further one goes out, and more, below), `tool/tv_m18/no_opener.patch` (new), `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in the check above, a piece's first copy ended short and its rescue was still silent. Both counted as silent, so a third copy went out and took the place of the copy silent longest, which was the rescue, the only one still running. The third hung on a node whose DNS was failing, alone, for 6.7 s.
* **What changes**: a further copy takes the place of a silent copy only while two are running. When one has already ended, it runs beside the other.
* **How it was checked**: a new test, `aFurtherCopyKeepsTheRescueWhenTheFirstCopyHasEnded` (from 1 MiB on, the fastest node ends every body halfway, the next answers after 1.5 s and the slowest after 10 s): 3 MiB under 4.5 s, against about 16 s on `main`, where it fails. Its local CDN gained a node that cuts its bodies short. All 60 of the ripper's Kotlin tests pass.
* **Next**: on the TV with the next check, which looks for why `W3` plays later with the play API's node. For it, `tool/tv_m18/start_trace.patch` also logs what the player holds every 100 ms after an open (until a second after it plays) and when each of a request's first 16 MiB was passed to the player, and `tool/tv_m18/no_opener.patch`, applied after it, builds the same code with a start racing the mirrors only, as before PR 118.

### [2026-12-15] Task `M18.3`: A Track's First Bytes Passed On as They Arrive — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperHosts.kt` (a comment), `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch` (it logs when the length is known and when the probe is done), `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: a track's first request from the player, from byte 0, got nothing until the probe's whole 64 KiB were in, though the player reads the index from the first few KiB. On `<physical-tv>` (`M18.3`'s checks) the probe took 0.42–0.61 s from the play API's node, which answered a new connection in about 0.22 s, and through the ripper the index read ended 0.5–0.8 s later than direct.
* **What changes**:
  * The response head goes to the player as soon as a copy of the probe answers, since the file's length comes with that answer, and the probe's bytes follow as they arrive, from whichever copy has the most.
  * The probe finishes its 64 KiB on work of its own even after the player moves on, so its connection stays open for the next request instead of closing mid-body. Before, the player only moved on once the 64 KiB were in.
  * The node whose copy answered first is the one a start at a resume position races (PR 118 took the race's winner, nearly always the same node).
  * A probe that fails before any copy answers still gets the player a 502 (or a 403 for a dead link). One that fails after its answer cuts the response, as a piece failing later does, and the player asks again.
  * A request from byte 0 with a probe already done, a `HEAD`, and the one-byte probe of a first request at a resume position are as before.
* **How it was checked**:
  * A new test, `theFirstBytesFromTheFileStartReachThePlayerAsTheyArrive` (a node that sends 64 KiB in a second): the first 4 KiB in under 0.5 s, against 0.94 s on `main`, where it fails; the rest of the 64 KiB the same bytes.
  * `connectionsStayOpenForTheNextPieces` now runs without warm-ups. They take no slot, so how many connections a session holds at its peak, and so how many the next finds idle, depended on their timing; it failed once in a full run.
  * All 61 of the ripper's Kotlin tests pass.
* **Next**: on the TV with the next check, after the report on why `W3` plays later.

### [2026-12-15] Task `M18.3`: Why 4K Plays Later With the Play API's Node — Measured

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: why 4K plays later), `docs/tv/PROGRESS.md`.
* **The session** (2026-12-14): p = `f433fb6` (PR 119's head, the start racing the play API's node) and q = the same with `tool/tv_m18/no_opener.patch` (the start racing the mirrors only, as before PR 118), both with `tool/tv_m18/start_trace.patch`, so they differ in that patch alone. Six rounds, the order turned each round; in each, each build ran `W3` (4K 杜比视界 from 0:00), then `W2` (1080p at 1:30), each in a fresh app process. `W2` direct ran at the start and the end. A sampler on the TV read every app thread's CPU, the TV's media processes and the cores every 0.23–0.41 s (asked for every 200 ms; each sample read over 100 files), and from round 3 or 4 on each thread's run-queue wait (`schedstat`) and every process. All 26 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, secure:0, gdec:0`, no guard stop, health quick after each, no uncaught error, `FATAL` or ANR. All four cores stayed at 1.8 GHz, 49–55 °C. It ended on the clean build of `main` (`be94839`), with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep.
* **The waits** (median and range, in s):

  | Wait | p | q |
  | :--- | :--- | :--- |
  | `W3` first frame, from the player's open | 1.97 (1.70–2.19) | 2.14 (1.96–2.40) |
  | `W3` ready and playing, from the open | 3.76 (2.67–3.91) | 2.90 (2.69–3.21) |
  | `W3` 5 s of video played, from `am start`, stalls added | 10.04 | 10.94 |
  | `W3` stalls in the first 20 s of play | 1 in 6 runs (1.19 s) | 7 in 6 runs (1.48 s a run) |
  | `W2` first frame, from the request at 1:30 | 2.52 (2.10–3.81) | 4.27 (3.33–11.70) |
  | `W2` playing, from the request at 1:30 | 2.67 (2.22–3.94) | 4.51 (3.44–11.87) |

* **The TV is full during a start.** From the open to playing in `W3`, 3.8 of the TV's 4 cores were busy on both builds, all four over 90 % in most of the samples. The app took about 1.4–1.7 cores: the ripper 0.54 (p) and 0.45 (q), Dart's workers 0.3, the main thread 0.2, garbage collection and the JIT 0.13, ExoPlayer 0.13, raster 0.11. The rest: `hwcomposer` 0.3, `surfaceflinger` 0.2, audio 0.1, the decoder's HAL 0.06, and the test's own tools (`adbd`, `logcat`, `logd`, the sampler) about 0.6. On average 6.4 of the app's threads waited for a core at any moment.
* **The ripper held video it hadn't passed on.** It held the first 4 MiB of `W3`'s video in order 2.74–3.38 s after `am start` on p, sooner than q (2.88–3.85 s), but wrote them to the player at 3.70–5.11 s, later than q (3.78–4.07 s). From the head sent to ready, video it held but hadn't written added up to 2.23 s on p and 1.12 s on q (a lower bound: a piece counts as held when a copy finishes, its bytes flow earlier). Meanwhile the player's video loader was asleep, waiting for bytes (ready to run 11 % of the time on p, 19 % on q).
* **The loop thread waited for a core.** Every write to the player, every piece's start and end and every check of a piece's copies runs on the ripper's one loop thread, and each write is a hop to an io thread and back. In those holds the loop was ready to run 89 % of the time on p and 97 % on q, and ran for only 12–15 % of that. It runs at the same priority (nice 0) as the 31–46 io threads reading the bodies, Dart's workers and ExoPlayer's loaders, all of which waited 75–85 % of the time they were ready. The main thread waited 4–5 % (Android runs it in real time for about the first 5 s), ExoPlayer's playback thread (nice −16) 40 %, raster (nice −5) 64–68 %.
* **Why p's loop had more to do.** The play API's node is fast, so p filled the 12 MiB a track may fetch ahead of the player at once: by the time it wrote video's MiB 4, p had ended 55 copies and fetched 13.7 MiB, q 29.5 copies and 6.4 MiB, at about 8–10 ms of the loop's CPU a copy. At the same 15 % of the time it was ready, p's loop wrote MiB 4 about 0.6 s later (1.0 s over all six runs), and p was ready 0.8 s later. p's quickest run fetched the least before ready.
* **After the start, p plays better.** q took the head and the next 15 pieces from the probe's node, then sent first copies to the mirrors; in 5 of 6 runs the piece that completed MiB 5 had its first copy on `mirrorali` or `mirrorhw`, which sent nothing for 2.0–3.2 s, and the player stalled. p's first copies all went to the play API's node until it held 10 s.
* **`W2`: from the 13 pieces to the first frame**, 0.88 s on p (0.23–1.30) and 0.35 s on q: the ripper wrote the pieces 0.56 s (p) and 0.10 s (q) after it held them, the same wait for the loop, and the player took 0.2–0.6 s to read them and decode 75 frames from the keyframe to 1:30.
* **The index read through the ripper still ends 0.6–0.7 s after direct's.** The player cancelled its later byte-0 load 1.29 s (p) and 1.20 s (q) after the open, direct 0.57–0.59 s.
  * 0.43–0.56 s is the probe's race, before the player has both headers. Its three copies start 0, 0.12–0.20 and 0.30–0.38 s after the request, and the second won 19 of 24 races. 16–18 warm-ups started 0.09–0.21 s before it, and those that answered took about 2 s to their heads.
  * 0.15–0.24 s comes after the headers: in 7 of 12 runs the video loader had read past the probe's 64 KiB (up to 114,623 bytes) and let go of its byte-0 load only when the second piece came in. That piece's copy starts only once the probe is in, and took 0.17–0.79 s.
* **The decoders** started 1.04–1.09 s (`W3`) and 1.35–1.39 s (`W2`) after the open, and took 0.15–0.20 s; the first frame came 0.9–1.1 s after, waiting for bytes. They aren't on the critical path.
* **Errors**: no status but 206 and no load error on any ripper run. Silent copies: p 2.0–2.4 %, q 3.3–3.5 %. 5.5 s timeouts on pieces: p none, q 8. **`W2` direct** got 403s from `mirrorakam` again at both ends and played after 7.3 s; the ripper's requests to it got 206.
* **Reading it**: the play API's node stays. 4K's later start is the ripper's loop thread waiting for a core on a full TV, with p giving it twice the work before the start. Next: the loop and the writes to the player ahead of the reads, then the index read's two waits.

### [2026-12-15] Task `M18.3`: The Ripper's Loop and Its Writes Ahead of Its Reads — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in the check above, a start kept `<physical-tv>`'s four cores busy, and the ripper's loop thread waited for a core 84 % of the time it was ready to run, at nice 0 beside its 30–46 io threads. Video it held reached the player 1–1.5 s late, and 4K was ready 0.8 s later with the play API's node, which gives the loop more to do. The loop needs about a tenth of a core.
* **What changes**:
  * The loop thread runs at Java's priority 7, which Android maps to nice −4 (`ANDROID_PRIORITY_NORMAL - 4`): under the UI's threads (the main thread at −10, raster at −5) and ExoPlayer's playback thread (−16), ahead of the reads.
  * The writes to the player, and their closes, run on threads of their own (`tv-ripper-out-*`) at the same priority, so a write waits neither for a core behind the reads nor for an io thread.
  * The io threads, which connect and read the CDNs' bodies, are set to the normal priority (nice 0, as before). A new thread takes its creator's priority, often the loop's, so each one sets it.
* **How it was checked**: a new test, `theLoopAndTheWritesToThePlayerRunAheadOfTheReads`, reads the threads' priorities after a fetch. A desktop JVM doesn't schedule by them, so the timing can only be measured on the TV. All 62 of the ripper's Kotlin tests pass. `tool/tv_m18/start_trace.patch` and `no_opener.patch` still apply.
* **Next**: the index read's two waits, then both on the TV against the check's build.

### [2026-12-15] Task `M18.3`: The Probe's Copies at Once — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in `M18.3`'s fourth check the index read through the ripper ended 0.6–0.7 s after direct's. 0.43–0.56 s of it was the probe's race: its three copies went out 0, 0.12–0.20 and 0.30–0.38 s after the request, as upstream staggers them, and the second won 19 of 24 races.
* **What changes**: the probe's copies all go out with the request, as a start's head race already does. The first copy to answer still sends the response head, and the bytes follow from whichever copy has the most (PR 120).
* **How it was checked**:
  * A new test, `theProbesCopiesRaceAtOnce` (the first two nodes answer after a second, the third at once): the first 4 KiB in under 0.25 s, against 0.31 s on `main`, where it fails.
  * `aStartAtAResumePositionUsesConnectionsOpenedWhileTheIndexIsRead` compared a start with and without the warm-ups and wanted 0.4 s between them. The probe's copies now leave a connection open to each node they try, so the start without the warm-ups took 0.42 s instead of 0.5–0.7 s, and the margin no longer held (it already failed now and then on `main`, at 0.51 s). It now checks the start with the warm-ups alone: under 0.4 s, with no new connection. Both timed tests make a first fetch before they time anything, so a test run alone doesn't time the JVM's class loading.
  * All 63 of the ripper's Kotlin tests pass. `tool/tv_m18/start_trace.patch` and `no_opener.patch` still apply.
  * `aLinkThatDiesMidResponseIsCutAndTheRetryGetsA403` failed once in CI, and 2 of 80 runs on `main` locally: the pieces after the head go out together, and the local CDN sometimes logged the second piece's request, sent before the link was found dead, after the player had seen the cut and the test had counted the requests. The test now counts once no request has come for 200 ms, before and after the retry (80 of 80 runs pass).
* **Tried and dropped**: the pieces after the probe started with its answer instead of after its 64 KiB, so the bytes the player reads past 64 KiB before it lets go of its first request come sooner (0.15–0.24 s on the TV). The next piece was asked for at once instead of a second in, but `aFurtherCopyKeepsTheRescueWhenTheFirstCopyHasEnded` took 3.3 s against 1.75 s, five runs each, because the first pieces were sized before any piece was measured; and when the player moved on right after the index, the cancelled pieces closed the connections the warm-ups had opened (a resume start 0.21 → 0.42 s). That wait stays for now.
* **Next**: on the TV with the loop's priority (PR 121) and the first bytes passed on as they arrive (PR 120), against PR 119's build.

### [2026-12-15] Task `M18.3`: The Loop's Priority and the Index Read, on the TV — Checked

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check of PRs 120–122), `docs/tv/PROGRESS.md`.
* **The session**: r = `1c73176` (PRs 120–122) and p = `f433fb6` (PR 119's head, the fourth check's p), each with its own `tool/tv_m18/start_trace.patch`. Six rounds, the order turned each round; in each, each build ran `W3` (4K 杜比视界 from 0:00), then `W2` (1080p at 1:30), each in a fresh app process, with every thread's CPU and run-queue wait sampled. `W2` direct ran on r at the start and the end. All 26 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, secure:0, gdec:0`, no guard stop, health quick after each, no uncaught error, `FATAL` or ANR; all four cores at 1.8 GHz, 49–55 °C. It ended on the clean build of `1c73176`, with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep.
* **The priorities**: on r, `tv-ripper` and its 2–3 `tv-ripper-out` threads ran at nice −4 in every run, and the 33–44 `tv-ripper-io` threads, OkHttp's and ExoPlayer's loaders at 0. The main thread ran in real time (`SCHED_FIFO`) for most of each start on both builds, then at −10.
* **The waits** (median and range, in s):

  | Wait | p | r |
  | :--- | :--- | :--- |
  | `W3` first frame, from the player's open | 1.95 (1.75–2.78) | 1.90 (1.69–2.00) |
  | `W3` ready and playing, from the open | 3.69 (3.36–4.10) | 3.07 (2.92–3.23) |
  | `W3` 5 s of video played, from `am start`, stalls added | 10.19 | 9.50 |
  | `W3` stalls in the first 20 s of play | 1 in 6 runs (4.74 s) | 1 in 6 runs (1.10 s) |
  | `W2` first frame, from the request at 1:30 | 2.43 (2.18–2.60) | 2.16 (1.97–2.40) |
  | `W2` playing, from the request at 1:30 | 2.65 (2.40–2.97) | 2.34 (2.09–2.84) |
  | `W2`'s request at 1:30, from the open | 1.24 | 1.05 |

  In the fourth check the mirrors-only build was ready 2.90 s after the open in `W3` and stalled in all six runs.
* **Held, not yet written**: the video the ripper held but hadn't passed to the player, summed from the head to ready, fell from 2.45 s to 1.76 s in `W3` (1.12 s with the mirrors only), and from 1.78 s to 1.31 s in `W2`. Per MiB in `W3`, 1.5–1.9 s fell to 1.1–1.4 s. MiB 1 was held at the same time from the open on both builds and written 0.45 s sooner on r.
* **The loop**: in those holds it was ready to run 88–91 % of the time on both builds and got a core for 16 % (p) and 19 % (r) of that. It woke about 350 times a second, ran 0.43 ms a wake, and waited 1.83 ms a wake on p and 1.62 on r. Before `W3` was ready it waited 1.72 s in all on r and 2.36 on p; the mirrors-only build's loop waited 1.93 s, more than r's, yet held less unwritten, with less work (0.33 s of the loop's CPU, against 0.47, and 30 copies ended by ready, against 55). So the writes wait behind the loop's other work, and the run-queue wait only stretches it. The writer threads cost 18–30 ms in all.
* **The UI**: the main thread waited 5 % of its runnable time on r and 10–11 % on p, above the loop either way. Raster (nice −5) waited 67 % against 64 %, 0.63 against 0.59 ms a wake, with the same 0.11 of a core. The main thread's 100 ms `buf` lines had a gap over 0.2 s before playing in 3 of 12 runs on r (at most 0.29 s) and 2 of 12 on p (0.21 s). The waits moved to the threads at nice 0: the io threads waited 27–28 % longer a wake, Dart's workers 8–62 %.
* **The index read** (`W2`, s from the open, r against p): the byte-0 requests reached the ripper at 0.07–0.09 s; the probe's three copies now start within 0.07 s of each other, against 0, 0.12–0.16 and 0.30–0.35 s, and the play API's node (`mirrorakam`) won all 24 races on both builds. The response heads went at 0.53 and 0.59 s (0.70, 0.68), about 0.4 s of it the node's HTTP head; the node sends the 64 KiB right after it, so passing the probe on as it arrives gained about 0.03 s here. Video was enabled at 0.72 s (0.81) and the later byte-0 load cancelled at 0.94 s (1.16): 0.24 s after, against 0.12–0.14 s direct. In 4 of 6 r runs the video loader had read 3,412 bytes into the second piece and let go only once that piece was done, 0.21–0.38 s after its head; in the other two it let go 0.11 s after, as direct does.
* **From the request at 1:30** (`W2`, r): the 15 pieces the first 4 MiB needs were in after 1.32 s on both builds; the 4 MiB were written at least 0.61 s later (0.96 on p); the first frame came 0.29 s after (0.15), with 75 frames decoded from the keyframe. From the player's request, direct reached its first frame 0.66–0.73 s sooner, about the write's wait.
* **CPU** (`W3`, the open to playing): 3.89 of 4 cores busy on r, 3.85 on p. The app 1.54 and 1.51 cores, the ripper 0.64 and 0.61, over a shorter start on r (about 2.0 core-seconds a start, against 2.3). 7.7 app threads waited for a core at any moment on r, 6.1 on p.
* **Stalls**: each waited on one piece whose first copy went to a node that sent nothing. In p's, its two rescues sent nothing either, each until its 5.5 s timeout, before more copies went out. In r's, the rescue answered 1.1 s before the stall but sent its 0.28 MiB slowly.
* **Errors**: no status but 206, no load error. Silent copies 2.6–3.5 % on both. 5.5 s timeouts on pieces: p 6, r 4. Warm-ups failed 18 of 214 (p) and 23 of 209 (r), mostly `estgoss` timeouts and `mirrorhw`'s DNS. **`W2` direct** got 403s from `mirrorakam` at the start (7.1 s) and played from `mirrorcosov` at the end (4.0 s from `am start`).
* **Reading it**: PRs 120–122 stay. 4K is ready as soon as with the mirrors only, without their stalls, and the resume start is 0.3 s quicker. What's left is mostly the ripper's writes waiting behind its loop's other work: at least 0.6 s of `W2`'s gap to direct, and 1.1–1.4 s a MiB in `W3`'s start. Next: the writes to the player off the loop thread. Then a further copy for a piece whose rescue is silent too, and the byte-0 load's wait for the second piece.

### [2026-12-15] Task `M18.3`: The Writes to the Player Off the Loop — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperPace.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in `M18.3`'s fifth check, with the loop at nice −4, the video the ripper held but hadn't written still came to 1.76 s in all before `W3` was ready (1.1–1.4 s a MiB), and at least 0.61 s in `W2`, about the gap left to direct. The loop was ready to run 88 % of the time and got a core for a fifth of it, and the mirrors-only build's loop waited longer yet held less unwritten, with less work. Every write was one of the loop's turns, so the writes waited behind the copies' races and timers.
* **What changes**:
  * Each response has a writer, on a thread of the `out` pool (nice −4, as since PR 121). It waits for the piece at the head of the response's line, writes its bytes to the player as a copy receives them, and moves to the next piece once the player has the whole piece. The copy's io thread wakes it directly; the loop isn't involved.
  * The loop still requests the pieces in order and adds each to the line. When the writer finishes a piece, it posts the loop a refill, so the 12 MiB window ahead (2 MiB for audio) stays full. A piece whose download fails, or ends without all its bytes in a copy, returns to the loop, which reads its result as before: an error ends the response.
  * The probe's first bytes (PR 120) go through the same writer, the response head with them in one hop. A start at a resume position writes its head and its first 64 KiB in one hop too, instead of two.
  * Once the player holds 10 s, video still goes out 256 KiB at a time (`M18.5`); the writer waits for that much, or the piece's end.
  * For the writer to read the copies from its own thread: a copy publishes its array and length as one value (so a probe clipped to a short file can't pair one with the other), a piece's copies are in a copy-on-write list, and the pace counts the bytes passed on atomically and keeps the player's buffer level in a volatile field.
* **How it was checked**:
  * A new test, `bytesThatHaveArrivedReachThePlayerWhileTheLoopIsBusy`: the loop is held for 1.5 s while the first piece after the head arrives at 256 KiB/s. The player gets 256 KiB in the next second (four runs), against none on `main`, where the test fails.
  * All 64 of the ripper's Kotlin tests pass. The timed tests ran five times each with the change: `theFirstBytesFromTheFileStartReachThePlayerAsTheyArrive`, `theProbesCopiesRaceAtOnce`, `aStartAtAResumePositionUsesConnectionsOpenedWhileTheIndexIsRead`, the closing and seeking tests and `aLinkThatDiesMidResponseIsCutAndTheRetryGetsA403`, with no failure.
  * `tool/tv_m18/start_trace.patch` is regenerated for the writer: its `wrote` lines now come from the writer's thread. It applies with `no_opener.patch` on top, and the ripper's tests pass with it applied.
* **Next**: on the TV against `1c73176`, as in the fifth check: the video held but not written, `W3`'s ready, `W2` from the request, and the byte-0 load's wait for the second piece.

### [2026-12-16] Task `M18.3`: A Piece Whose Copies Are All Silent — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in `M18.3`'s fifth check, one 4K run stalled 4.74 s. Its piece's first copy sent nothing for 2.0 s and was replaced. Its two rescues then sent nothing either, each until its 5.5 s timeout. Only then did the piece go to other nodes, one of which brought it in 1.5 s. While the player holds under 10 s, a piece's race has three nodes, and once each has had a copy, nothing more was sent until the copies failed.
* **What changes**:
  * While the player holds under 10 s, the race's timer keeps checking once each node has had a copy, four times a second.
  * When every copy has sent nothing for 2 s, or for three usual heads if that is longer, the race ends, and the piece goes to the next nodes at once (a new race, as after the copies' failures).
  * The silent copies are cancelled. Their nodes are avoided for a while, as for any copy silent past three heads (since 2026-12-13).
  * A copy that sends slowly still counts as sending, so a piece that trickles, like the other 4K stall's rescue, still waits.
  * Once the player holds 10 s, the timeouts stay as they were.
* **How it was checked**:
  * A new test, `aPieceWhoseCopiesAreAllSilentGoesToTheNextNodes`: three fast nodes answer every request from 1 MiB on and then send nothing, and a fourth, slower node works. 2 MiB took 3.5–4.0 s (four runs), against 7.0–7.2 s on `main`.
  * All 65 of the ripper's Kotlin tests pass. The rescue and timeout tests ran four times each without a failure.
  * `tool/tv_m18/start_trace.patch` gains a `silent` line, for when a piece moves on this way. It applies with `no_opener.patch` on top, and the new test passes with it applied.
* **Next**: on the TV, with `M18.3`'s sixth check's report (the writes off the loop, PR 124).

### [2026-12-16] Task `M18.3`: The Writes Off the Loop, on the TV — Checked

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check of PR 124), `docs/tv/PROGRESS.md`.
* **The session** (`M18.3`'s sixth check, 2026-12-15): h = `c93c02d` (PR 124) and r = `1c73176` (the fifth check's r, the same APK), each with its own `tool/tv_m18/start_trace.patch`. Six rounds, with the order turned each round. In each round, each build ran `W3` (4K 杜比视界 from 0:00), then `W2` (1080p at 1:30), each in a fresh app process, with every thread's CPU and run-queue wait sampled. There was no direct run; the comparison with direct uses the fourth and fifth checks' four.
  * All 24 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, secure:0, gdec:0`, no guard stop, health quick after each, and no uncaught error, `FATAL`, ANR or load error.
  * The streamed trace logs lost 18 of about 9,000 lines; each run's was rebuilt from its full logcat. The fifth check's sums, rechecked the same way, don't change.
  * It ended on the clean build of `228d308`, with 默认画质 1080P 60帧 and 线程撕裂者 on read back, and the TV asleep.
* **The waits** (median and range, in s):

  | Wait | r | h |
  | :--- | :--- | :--- |
  | `W3` first frame, from the player's open | 2.05 (1.78–2.37) | 1.61 (1.45–1.76) |
  | `W3` ready and playing, from the open | 3.30 (3.02–3.58) | 2.53 (2.13–3.30) |
  | `W3` 5 s of video played, from `am start` | 9.60 | 8.96 |
  | `W3` stalls in the first 20 s of play | none | none |
  | `W2` first frame, from the request at 1:30 | 2.23 (1.97–2.49) | 2.25 (1.77–6.37) |
  | `W2` playing, from the request at 1:30 | 2.46 (2.10–2.76) | 2.47 (1.91–6.53) |
  | `W2`'s request at 1:30, from the open | 1.20 | 0.95 |

  r was a little slower than in the fifth check (`W3` ready 3.07 s then). The mirrors-only build was ready 2.90 s after the open in the fourth check.
* **Held, not yet written**: summed from the head to ready, 0.04 s (0–0.94) in `W3` against 1.61 s, and 0.07 s (0–0.28) in `W2` against 1.22 s. On h, MiB 1–4 reached the player before the copy that held them had finished. In h's one high run, the player's video loader was waiting for a core.
* **`W2`**:
  * The write's lag, from the pieces 4 MiB needs to its write, went from 0.66 s to none (−0.08 s). The first frame needs a little over 5 MiB at 1:30. r's came 0.71 s after the pieces to 5 MiB were in, as they were written, and h's 0.26 s after.
  * But on h, those pieces were in later: 1.94 s from the request, against 1.36. In 3 of 6 h runs, the play API's node (`mirrorakam`) left some copies silent for 0.7–1.1 s, after nothing or about 7 KB, before they were cancelled. In one of those runs, the rescue's node took 4 s to answer. No earlier `W2` run had any (0 of 18), yet PR 124 changes nothing in how copies are requested; the logs don't show why.
  * Without those three runs, h's first frame came 1.77–2.14 s after the request, against 1.97–2.49 on r.
  * PR 125, which moves a piece on once all its copies are silent for 2 s, would have cut the slowest run's wait.
* **The index read** (`W2`, from the open, h against r):
  * Video was enabled at 0.57 s (0.70), and the later byte-0 load was cancelled at 0.86 s (1.10).
  * The player reads 3,412 bytes past the probe's 64 KiB before it lets go of its byte-0 video load. Those bytes are in the second piece, so in 5 of 6 h runs it let go only as that piece came in, 0.14–0.26 s after its head. Direct lets go 0.12–0.14 s after video is enabled.
* **The loop and the writers**:
  * From the open to `W3`'s ready, the loop ran 0.32 s and waited 1.18 s on h, against 0.51 s and 1.93 s on r. It ended 37.5 copies against 58.5, and woke 294 times a second against 376.
  * Each h run had two `tv-ripper-out` threads at nice −4, one per track's response, using 0.02 of a core and waking 130–180 times a second.
  * ExoPlayer's loaders woke 275 times a second in `W3` (183 on r), as the writes are smaller.
* **The UI**: the main thread's wait was unchanged in `W3` (4.6 % of its runnable time, against 4.1 %). In `W2` it waited more only in the three slow runs. Raster (nice −5) waited 69 % against 65 % in `W3`, and less in `W2`. The main thread's `buf` lines had a gap over 0.2 s before playing in 4 of 12 h runs and 2 of 12 r runs; the largest were 0.30 s on h and 0.40 s on r.
* **CPU** (`W3`, the open to playing): 3.86 of 4 cores busy (3.88). The app used 1.48 cores (1.57), and the ripper 0.59 (0.66), about 1.5 core-seconds a start against 2.2.
* **Errors**: none reached the player (no load error, retry or IOException). The copies: 4 timeouts on h and 6 on r, and one cut by the node on r, finished by another. Silent copies were 1.9–2.6 % on both builds.
* **The fifth check's missing lines**: in two h runs and one r run, the byte-0 audio race logged no `probe`, `head` or `sent` line. The player had read its 5,101 bytes and let go before the request's code got past the probe. It cost nothing.
* **Reading it**: PR 124 stays. 4K is ready sooner than with the mirrors only, without their stalls, and the ripper no longer holds what the player waits for. The resume start now waits on the CDN. Next:
  * PR 125 on the TV, with more `W2` rounds and whether the node's silent copies used new or reused connections;
  * the byte-0 load's wait for the second piece.

### [2026-12-16] Task `M18.3`: A Probe of 128 KiB — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in `M18.3`'s sixth check, at a resume start, the player read 68,948 bytes of its byte-0 video load before it let go of it: 3,412 bytes past the probe's 64 KiB. Those bytes were in the next piece, a request of its own. In 5 of 6 runs the player let go only as that piece came in, 0.14–0.26 s after its head. Direct lets go 0.12–0.14 s after enabling video, having read 57,344 bytes; the player reads a little past what it needs when more is there.
* **What changes**:
  * A track opened from byte 0 is probed with its first 128 KiB instead of 64 KiB (`PROBE`). The probe still doubles as the head, and its bytes still go to the player as they arrive (PR 120).
  * The pieces after the probe start once its 128 KiB are in. In the fifth check the probe's 64 KiB came 0.02–0.03 s after its head from the play API's node, so they should start about that much later.
  * A start at a resume position keeps its 64 KiB head.
* **How it was checked**:
  * A new test, `theFewBytesThePlayerReadsPastTheIndexComeWithTheProbe`: with every head taking 400 ms, the first 68,948 bytes from byte 0 took 0.40 s, against 0.81 s on `main`, where it fails.
  * `aRequestFromTheFileStartNeedsNoSeparateProbe` now expects the first request to be the 128 KiB probe. `bytesThatHaveArrivedReachThePlayerWhileTheLoopIsBusy` holds the loop once the player is past the probe, in the first piece.
  * All 66 of the ripper's Kotlin tests pass.
* **The trace**: `tool/tv_m18/start_trace.patch` now ends each `piece` line with how the copy got its connection: `conn=new` with the time to connect, `conn=reused`, or `conn=none`, and the node's address. This is for the play API's node, whose copies sat silent in 3 of the sixth check's 6 resume starts. It applies with `no_opener.patch` on top.
* **Next**: on the TV with PR 125, with more `W2` rounds than `W3`.

### [2026-12-16] Task `M18.3`: The Check of PRs 125 and 127 — Measured

* **Status**: 🔬 Measured on `<physical-tv>`.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check of PRs 125 and 127), `docs/tv/PROGRESS.md`.
* **The session** (`M18.3`'s seventh check, the night of 2026-12-15): h = `61d1e1c` (PR 127, with PR 125) and r = `b592787` (PR 125 alone), both with `61d1e1c`'s `tool/tv_m18/start_trace.patch`, so the trace tells new connections from reused ones on both. Six rounds of `W3` (4K 杜比视界 from 0:00) and `W2` (1080p at 1:30), then four more rounds of `W2`, the order turned each round, each run in a fresh app process.
  * All 32 runs ended cleanly: 无痕模式 read back on before each, every decoder start `hwRender:1, gdec:0`, no guard stop, health quick 0.13–0.21 s, no uncaught error, `FATAL`, ANR or load error, and no stall.
  * It ended on the clean build of `c7a89d3`, with the TV asleep.
  * The figures are the report's, after two rounds of cross-checks (written 2026-12-16; an earlier draft of this entry had the run's first figures).
* **The waits** (median and range, in s; `W2` 10 runs and `W3` 6 per build):

  | Wait | r | h |
  | :--- | :--- | :--- |
  | `W3` first frame, from the open | 1.63 (1.27–1.72) | 1.60 (1.33–1.78) |
  | `W3` ready and playing, from the open | 2.44 (2.12–2.95) | 2.19 (2.02–2.65) |
  | `W3` stalls in the first 20 s | none | none |
  | `W2` first frame, from the open | 2.97 (2.71–4.49) | 3.02 (2.76–4.56) |
  | `W2` playing, from the open | 3.22 (2.96–4.61) | 3.21 (2.91–4.71) |
  | `W2` first frame, from the request at 1:30 | 1.87 (1.66–3.09) | 2.05 (1.80–3.58) |
  | `W2` playing, from the request at 1:30 | 2.15 (1.81–3.21) | 2.24 (1.95–3.73) |
  | `W2`'s request at 1:30, from the open | 1.15 (0.83–1.40) | 1.00 (0.83–1.14) |
  | `W2` video enabled to the byte-0 load let go | 0.23 (0.10–0.55) | 0.11 (0.10–0.15) |

* **The probe**: the player let go of its byte-0 video load as soon as direct does (0.12–0.14 s), so it asked for 1:30 0.15 s sooner. The extra 64 KiB cost about 0.03–0.04 s at the median on three tracks, and none on `W2`'s audio.
* **Where h's `W2` time goes after the request**: both builds skip the same 75 frames, and from the buffer passing 1:30 to the first frame takes the same time (0.13 s against 0.14). The difference comes before that: from the first 5 MiB written to the buffer passing 1:30, 0.19 s on h against 0.06 s (from 4 MiB written, 0.30 against 0.15). That time is on the player's side: every run asks for the same offset, the bytes it needs are in the first 5 MiB, and they are written and flushed by then. The buffer's times come from a 100 ms tick, so the gap is about one tick at the median.
* **The play API's node at the resume start** (`mirrorakam`, in the 3 s burst):
  * 16 of h's 577 copies there were silent, in 6 of 10 runs, against 4 of 569 on r (all in one run).
  * 15 of h's 16 were on new connections: 15 of 126 copies on new connections (12 %), against 4 of 85 on r (5 %). 12 of the 15 took 0.5–0.86 s to connect, against about 0.14 s usually. They came in clusters at +0.36–0.53 s, when 7–11 connections were opening at once, though two runs with as many had none. The 13 copies on reused connections started in the same moments all answered, in 32–193 ms.
  * In the first second after the request, h opened 13 new connections to that node (8–14) and reused 7 (3–10); r opened 9 (0–13) and reused 9.
  * Other nodes: 50 silent copies on h and 56 on r in all; `mirrorhw` answered none of its 25 connected copies in the burst.
* **PR 125**: its `silent` line never fired. R6h's longest all-silent stretch was 1.31 s from the copy's start, under its 2 s.
* **Reading it**: PR 127 stays (the player's first load is let go as soon as direct's, and 4K is ready sooner). The resume start's copies on new connections to the play API's node are silent far more often than on reused ones. Next: connections to that node opened while the index is read, and a trace of the player's side after the first 5 MiB.

### [2026-12-16] Task `M18.3`: Connections to the Index's Node While the Index Is Read — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: in the seventh check the resume start's silent copies on the play API's node were nearly all on new connections (15 of 16), and copies on reused ones almost never went silent (12 % of copies on new connections, one on a reused one). The warm-ups at register (2026-12-14) open two connections to each mirror but none to that node, which a start at a resume position sends its head's race and most of its first pieces: about 20 copies in the first second after the request.
* **What changes**:
  * Once a track's probe first answers, the ripper opens 8 connections (`WARM_OPENER`) to the node that answered, a one-byte request each, outside the slots, as the other warm-ups. The player is reading the index then, and asks for its resume position about a second later.
  * Once a session for each node: the video's and the audio's probes most often answer from the same node, and both tracks share the connections.
* **How it was checked**:
  * A new test, `aStartAtAResumePositionUsesConnectionsToTheIndexsNodeOpenedWhileTheIndexIsRead`: two mirrors answer after 600 ms; the index's node answers at once but takes 500 ms for a new connection. After a 4 KiB index read and 1.2 s, the 2 MiB at 8 MiB came in 141–154 ms with no new connection to that node, against 613–623 ms and 3 new ones on `main`, where it fails.
  * `twoMibOfMediaDoesNotBecomeDozensOfTinyRoundTrips` and `audioIsNotFetchedAs64KibRoundTrips` now count the media requests without the one-byte warm-ups.
  * All 67 of the ripper's Kotlin tests pass, and eight of the timing and closing tests passed four runs each.
  * `tool/tv_m18/start_trace.patch` applies as it is.
* **Next**: `W2` on the TV against `61d1e1c`, counting new and reused connections to that node at the start, and `W3` for any cost of the extra connections.

### [2026-12-16] Task `M18.3`: The Code Review's Ripper Fixes — Built

* **Status**: 🔨 Built, in the Kotlin ripper only. Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperPace.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `TvRipperPaceTest.kt`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: the user asked for the findings of a read-only review of M18's ripper code (on `c7a89d3`, 2026-12-16) to be addressed in this thread. Four are fixed here; the fifth, a lead on the loopback `ConnectException` at a quality switch, is the next fix.
* **What changes**:
  * **A link that dies mid-response** (high, reproduced): a piece of a link already found dead fails before its first suspension, inside the request for it. Its end ran the fill inline, before the cursor moved past the piece, so the fill asked for the same piece again, recursing until the stack overflowed. The overflow was swallowed and the cursor went backward as the frames unwound. The review's run on a 40 MiB file made 6,374 piece requests over 13 starts in about 1.5 s of the loop's time. A piece's end now asks for the next pieces on the loop's next turn (`TvRipperThreads.later`), and the fill asks for none once the link is dead: the piece that found it ends the response, as before.
  * **Failures in work posted to the loop**: the scheduled executor kept them in futures no one read, so a throw in a posted fill would have left a response waiting without a trace. They now reach the handler the ripper's other threads use, and count as uncaught.
  * **A warm-up's read**: it read its one byte without holding the call, so a cancel's close could cross threads mid-read, the Okio close PR 105 fixed for pieces. It now holds the call, as a piece's read does.
  * **A stale buffer signal after a seek**: a signal the player sent before its new request could land after it, and for that one signal the seek looked held (bigger pieces, no move past silent copies, gathered writes). The pace now ignores the player's signals for 0.5 s after a new request (`SETTLE_MS`); the player sends ten a second at most, and its buffer after a seek is near 0 for longer than that.
* **How it was checked**:
  * A new test, `aLinkThatDiesOnALongFileRequestsNoPieceAgain`: on a 40 MiB file whose link dies after the probe, 2 piece requests and no uncaught failure, against 794 piece requests with the old fill.
  * A new pace test, `aSignalSentBeforeASeekDoesNotMakeItLookHeld`; `aSeekIsAtFullSpeedUntilThePlayerSaysItHoldsEnough` now sends its signals after the 0.5 s.
  * All 69 of the ripper's Kotlin tests pass, none with an uncaught failure from posted work. `tool/tv_m18/start_trace.patch` and `no_opener.patch` apply as they are.
* **Next**: the quality switch's loopback `ConnectException`.

### [2026-12-16] Task `M18.3`: A Switch of Quality Without Load Errors — Built

* **Status**: 🔨 Built, for the Kotlin ripper (the Dart ripper off Android still ends its session first). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperBridge.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `lib/services/thread_ripper/ripper_player.dart`, `test/thread_ripper_player_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why**: the last finding of the M18 code review (2026-12-16), a lead. At every `W5` switch since `M18.5`'s first check the player logged two load errors as the old session closed: `unexpected end of stream`, then a `ConnectException` to the loopback 2 ms later. `RipperPlayer.open` closed the old session, and the bridge's open closed it again, before `player.open` swapped the media; until then the player still read the old media from it.
* **What changes**:
  * `RipperPlayer.open` no longer closes the old session when the next one opens in Kotlin. The bridge hands it to the new session (`TvRipperProxy.takeOver`), which ends it on its own first request from the player, after 10 s (`REPLACED_MS`), or when it closes itself, whichever comes first.
  * The player's automatic concurrency reports to the newest session only: a replaced session no longer clears its listener or reports its demand when it ends after the new one has started.
  * An open that isn't through the ripper, or a player's close, ends the session at once, as before.
* **How it was checked**:
  * A new test, `aSessionThatReplacesAnotherKeepsItServingUntilThePlayerAsksTheNewOne`: after the new session opened, the old one still answered a read with the right bytes; once the new one was asked, the old one's port refused within 2 s, and the automatic mode still had the new session's listener (it was lost when the old session's close cleared it).
  * `thread_ripper_player_test.dart`'s overtaken opens now expect one `close`, the player's own, after the three opens.
  * All 70 of the ripper's Kotlin tests and the Dart player's 9 tests pass; the Dart files analyze clean. The bridge is compiled in CI only.
* **Next**: `W5` on the TV, with its load errors counted.

### [2026-12-16] Task `M18.3`: The Check of PRs 129, 132 and 133 — Measured

* **Status**: 🔬 Measured on `<physical-tv>`. Markdown only.
* **Files Changed**: `docs/tv/PLAN.md` (`M18.3`: the check of PRs 129, 132 and 133), `docs/tv/PROGRESS.md`.
* **The session** (`M18.3`'s eighth check, 2026-12-16; the report was recomputed from the raw logs by four independent checkers):
  * j = `6299404` (PR 129) against h = `61d1e1c` (the seventh check's build), each with `tool/tv_m18/start_trace.patch`: six rounds of `W3` and `W2`, then four more of `W2`, the order turned each round, each run in a fresh app process.
  * k = `4f5b6e6` (PRs 132 and 133) against j, with the trace: four rounds of `W5` (1080P to 杜比视界 4K and back) and of the AV1 switch on the 4K60 video, then two `W2` on k.
  * All 50 runs ended cleanly: 无痕模式 read back on, every decoder start `hwRender:1, gdec:0`, health quick after each, no guard stop, no uncaught error, `FATAL` or ANR.
  * It ended on the clean build of `8ed3bf9`, with 默认画质 1080P 60帧 and 线程撕裂者 read back on, and the TV asleep. The TV stayed awake from the last run to the end steps, about five hours, as the run chain didn't end with them; for about 20 minutes of that the Mac couldn't reach it, for a reason not found.
* **The switch** (medians from the HUD key, 4 switches a cell, in s):

  | Switch | Build | First frame | Playing | Load errors | Stalls in 20 s |
  | :--- | :--- | :--- | :--- | :--- | :--- |
  | Up, 1080P to 杜比视界 4K | j | 1.46 (1.42–1.80) | 1.80 | 8, in 4 of 4 | none |
  | | k | 1.81 (1.66–4.01) | 2.20 | none | none |
  | Down, to 1080P | j | 2.11 (1.67–2.78) | 2.27 | 7, in 4 of 4 | one, 2.68 s |
  | | k | 1.85 (1.72–2.57) | 2.09 | none | none |
  | AV1 | j | 3.53 (2.10–4.44) | 3.56 | 8, in 4 of 4 | one, 0.63 s |
  | | k | 3.58 (2.14–3.96) | 3.60 | none | none |

  * On j, every switch had one `unexpected end of stream`, and the player retried the old load in all 12; the old port refused 11 of those retries (`ConnectException`). On k the player made no retry and logged no load error.
  * The times are the same within four switches a side: the open comes 0.19–0.21 s after the key on both. k's slowest up switch (4.01 s) waited on silent pieces at the byte-0 read and at MiB 3. Both of j's stalls were silent pieces, not the switch's errors.
  * The AV1 switch's data is in by about 1.8 s; its decoder then takes 2.3 s at the median to the first frame. `M18.5`'s fourth check took 6.70 and 4.41 s.
* **The warm-ups to the index's node** (j against h, median and range; `W2` 10 runs, `W3` 6):

  | Measure | h | j |
  | :--- | :--- | :--- |
  | `W2` first frame, from the request at 1:30 | 1.97 (1.81–3.38) | 1.97 (1.36–2.57) |
  | `W2` first frame and playing, from the open | 2.97 and 3.14 | 3.15 and 3.47 |
  | `W2`'s request at 1:30, from the open | 0.99 | 1.12 |
  | New and reused copies to `mirrorakam` in the first second | 12.5 and 4.5 | 5 and 10.5 |
  | A new connection's connect, median and slowest a run (ms) | 165 and 588 | 103 and 263 |
  | `mirrorakam`'s silent copies in the 3 s burst | 15 | 5 |
  | Silent copies in the burst, all nodes | 68 of 844 | 89 of 912 |
  | Opener warm-ups | none | 160, all `206` |
  | Warm-ups answered before the request at 1:30 | — | 7 a run (3–11) |
  | `W3` first frame and ready, from the open | 1.63 and 2.41 | 1.62 and 2.44 |
  | `W3` loop and io threads' run time, the open to ready (ms) | 290 and 1,477 | 282 and 1,582 |

  * The warm-ups do what they were for: the copies at the burst found open connections, new ones connected sooner, and the node's silent copies fell by two thirds. They cost `W3` nothing; its 40 warm-ups mostly replaced connections its copies would have opened.
  * The first frame came no sooner at the median. The slow tail went, and j was sooner in 7 of 10 paired rounds, but the time saved went into a later head, from other nodes' races, slot waits and slow answers. j's extra silent copies were mirrors' head-race copies that held up no data.
  * The request at 1:30 came 0.13 s later on j, spread over every step before it, a third of it before any of PR 129's code runs; it isn't shown to be PR 129's.
  * Possibly a cost, not shown: in 3 of 8 `W2` runs on j, `mirrorakam` lost the second track's probe race while the warm-ups ran, against 1 of 9 on h.
* **PR 132 at the resume start** (k's two `W2`): the first frame 2.01 and 2.17 s from the request (j 1.97), 2.87 and 3.19 s from the open (j 3.15), playing 4.55 and 4.76 s from `am start` (j 4.84): within j's range or better.
* **Stalls**: three of the 34 starts (the ninth check's recount; 28 here at first), each on pieces sent only to mirrors that stayed silent. Two `W2` runs (R5j and R11k) stalled on the same piece, 5.6 MiB past 1:30 about 2.5 s into play, its mirrors silent until PR 125 moved it on (R11k: 1.93 s). In R11k the same mirrors had failed the warm-ups at register. One `W3` run on j (R4j) stalled on pieces sent only to mirrors.
* **Reading it**: PRs 129, 132 and 133 stay. Next: the start's pieces sent only to mirrors that stay silent, the stalls left at a start.

### [2026-12-16] Task `M18.3`: Mirrors That Haven't Answered — Built

* **Status**: 🔨 Built, in the Kotlin ripper only (the Dart ripper stays as it was). Not on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperHosts.kt`, `TvRipperProxy.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperHostsTest.kt`, `TvRipperProxyTest.kt`, `tool/tv_m18/start_trace.patch`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Why** (the eighth check's logs, read again on the Mac and checked independently):
  * Three of 34 starts stalled (28 here at first; the ninth check's recount), each on pieces whose copies went to mirrors that never answered, while the play API's node (`mirrorakam`) sat idle for 2.6–7.4 s.
  * The node was in each piece's list and never avoided. A piece's other copies are sorted by each node's usual head, and a node with no answer yet counted as the session's average (about 300 ms), ahead of the node's own average (about 320 ms, raised by a few heads of 0.44–0.88 s on new connections). The margins were 16–24 ms.
  * Those mirrors' warm-ups had been waiting 2.3–3.9 s without an answer when the pieces were handed out. Some failed 4–13 s after the pieces' copies started: connects that timed out (8 s) or lookups that failed (9 s), or a connection with no head in 15 s. A failed warm-up was dropped without a trace.
  * The piece that stalled two `W2` runs (R5j and R11k) is the first batch's one piece for a mirror not yet measured (`estgoss` in 19 of 22 runs). Where `mirrorakam` was its first rescue (10 of 22 runs), it was done by 2.4–3.0 s after the request with no stall; where the rescue went to another silent mirror, the player stalled 1.5–1.9 s.
  * In the 4K stall (R4j, 11 s from 5 s into play), the rescues went to mirrors that never connected, and the copies that did answer trickled at about 50 KB/s, which no rule moves on.
* **What changes**:
  * The resolver records each request sent to a node until it answers or ends (`asked`, `settled`): the warm-ups and every copy. A node's answer time (`answerMs`) is at least as long as its oldest unanswered request has waited, so a mirror that hasn't answered in 2 s ranks behind a node that answers in 320 ms.
  * Nodes are told apart by host and port (they were by host), which changes nothing on the CDNs' port 443 and lets the local tests' nodes differ.
  * A warm-up that fails without an answer counts its wait as the node's answer, so it keeps ranking as slow as it was. It is neither avoided nor banned: bans are the session's, and two empty failures would ban a node for both tracks.
  * While the player holds under 10 s, a start's pieces leave out a node with a request waiting over 1.5 s (or three usual heads, if longer). The node stays among each piece's last copies.
  * A trickling copy still holds its piece (R4j's first hole); left for later.
* **How it was checked**:
  * A new test, `aStartsPiecesSkipMirrorsThatHaveNotAnsweredTheirWarmUps`: two mirrors that take connections and never answer, and an index's node whose new connections cost 400 ms. After the index read, the 8 MiB from 8 MiB took 1.04 s (three runs), against 1.66–1.72 s on `main`, where it fails. The ranking alone gives 1.71 s there, as the test's few nodes put every node in each piece's race; the pieces leaving the late nodes out does it.
  * A new resolver test, `aNodeStillWaitingOnAnAnswerRanksAsSlowAsItsWait`.
  * All 72 of the ripper's Kotlin tests pass.
  * `tool/tv_m18/start_trace.patch` is regenerated for the new warm-up code, and its `warm` lines now end with the connection, as the `piece` lines do. It applies with `no_opener.patch` on top, and the traced ripper compiles.
* **Next**: `W2` and `W3` on the TV against `2a0b4a6`, counting the stalls and where the first batch's pieces and rescues went.

### [2026-12-16] Task `M18.3`: The Ninth Check, and a Start's Pieces' Size — Built

* **Status**: 🔨 Built, in the Kotlin ripper only. PR 136 was checked on `<physical-tv>`; the size change isn't on the TV yet.
* **Files Changed**: `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`, `TvRipperHosts.kt` (a comment), `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`, `docs/thread-ripper.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The check** (`<physical-tv>`, run and read on the Mac, its figures re-derived by three independent checks):
  * `F` = `2f42013` (PR 136) against `B` = `2a0b4a6`, each with `tool/tv_m18/start_trace.patch` (`B` with its own copy, as `F`'s doesn't apply there; `B`'s APK is byte for byte the eighth check's `k`). Eight rounds of `W3` then `W2` on each, the builds' order alternating, all at 1080P 60帧, so this `W3` isn't the eighth check's 4K 杜比视界.
  * All 32 runs ended cleanly: 无痕模式 read back on before each video, hardware decoding, health quick after each round. The TV ended on a clean `114da2d` (默认画质 1080P 60帧 and 线程撕裂者 read back) and asleep.
  * **Stalls**: none in 32 starts (16 on each). The eighth check's count was three in 34 starts, not 28; it is corrected above. The piece that stalled its R5j and R11k came within 2 s on all eight `B` runs, so this check doesn't show that PR 136 prevents those stalls.
  * **The rule**: `F`'s start batches kept off mirrors waiting past 1.5 s, but for one batch in 16 starts, where the bar (three usual heads) sat higher. `B` would have broken it about 170 times. Rescues sent to waiting mirrors fell too: in `W2`, 13 of 71 on `F` against 63 of 130 on `B`.
  * **`W3`**: the same. First frame 1.48 s on both, READY 1.67 s against 1.65 s.
  * **`W2`**: `B` had three slow starts, 5.1–6.0 s from the request to the first frame; `F`'s slowest was 2.69 s. Only one of the three fits the rule; the other two began with `estgoss` winning the head race, which `F` never drew, so the difference may be partly chance (p 0.20). `F` held 10 s sooner (3.68 s against 4.50 s), and none of its pieces before then took over 2 s (`B`: 10).
  * **A possible cost**: in the five rounds where `B` started normally, `F`'s first frame came later every time, by 0.02–0.95 s (median 0.42 s, sign test p 0.06). The gap comes before the buffer passes 1:30.
  * **A likely cause, not shown**: a start's pieces are sized by the number of nodes (`minChunk`: the 2 MiB window over at least four nodes, up to the piece budget), and PR 136 counted only the nodes it left in. `F` cut the window into 4–6 pieces of 0.33–0.5 MB, `B` into 7 of 0.29 MB. PR 136's write-up didn't mention it.
  * **Warm-ups**: `estgoss`'s timed out after about 15.5 s in 15 of 16 `F` starts; `mirrorhw`'s lookups failed after 7.8–9.3 s; `mirror14b` often answered only after 16–33 s. A warm-up has no watchdog, so when one of a node's two hangs, `F` keeps the node out of the start even after the other answered. It cost nothing here.
* **What changes**: a start's pieces are sized by all the nodes again, the late ones too. They are still handed only to the nodes that aren't late.
* **How it was checked**:
  * A new test, `aStartsPiecesKeepTheirSizeWhenMirrorsAreLeftOut`: six mirrors, two that never answer, and the index's node. After the index read, the request from 8 MiB is cut into 7 pieces of 290,231 bytes after its head, as before PR 136. On `main` it fails, with 5 of 406,324.
  * All 73 of the ripper's Kotlin tests pass. `tool/tv_m18/start_trace.patch` and `no_opener.patch` still apply, and the traced ripper compiles.
* **Next**: `W2` only, more rounds, this change against `2f42013` and `2a0b4a6`, to tell whether the pieces' size was the cost and whether the slow starts stay away.

### [2026-12-17] Task `M18.3`: The Tenth Check, PR 137 at a Resume Position — Checked

* **Status**: ✅ Checked on `<physical-tv>`. No code changed.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The check** (`<physical-tv>`, run and read on the Mac, its figures re-derived from the raw logs by three independent checks, which corrected four details and refuted one of its readings):
  * `W2` only, at 1080P 60帧: `G` = `5398f11` (PR 137), `F` = `2f42013` (PR 136) and `B` = `2a0b4a6`, each with `tool/tv_m18/start_trace.patch`, eight rounds in a balanced order. 24 runs.
  * All ended cleanly: 无痕模式 read back on before each video, hardware decoding, health quick after each round. The TV ended on a clean `19fbb51` (默认画质 1080P 60帧, 线程撕裂者 and 无痕模式 read back) and asleep.
  * 无痕模式 turned on by a tap lasts for that launch only (仅本次), so each force-stop leaves the app with it off. The runs don't press 保存为永久, a lasting setting of the user's account.
* **PR 137's shape**: every `G` start batch was 7 pieces of 290,231 bytes, `B`'s shape. `G` kept PR 136's rule: no late node given a start piece (`B`: 52), and 15 of 78 rescues to waiting mirrors (`B`: 58 of 110). `G` held 10 s 0.76 s sooner than `B` (median of the pairs).
* **First frame from the request at 1:30** (medians): `G` 1.96 s, `F` 1.81 s, `B` 1.75 s.
  * Paired by round: `G` − `B` +0.16 s (later in 6 of 8, sign test p 0.29); `G` − `F` +0.05 s (4 of 8). `G` isn't shown back to `B`'s.
  * The whole gap comes before the first MiB. There `G` and `B` made the same choices: the same pieces and the same node for the first two batches, and rescues that delivered nothing.
  * `G`'s first batch reused fewer open connections (40 % against 63 %). How many it can reuse depends on how much of the index read from 0 finished before the request at 1:30, which runs the same code on every build. So it looks like chance, but with eight rounds a cost of 0.1–0.2 s can't be ruled out.
  * The ninth check's lead, the pieces' size, isn't borne out: `G` has `B`'s pieces and is no faster than `F`. A model of each copy's rate shows the TV's link (about 8–9 MB/s) shared between the pieces, not a limit per piece.
* **Slow starts**: none on any build by the first frame; `B` had three of eight in the ninth check. So this check can't show whether PR 137 keeps PR 136's lack of them. Timed to playing, one `F` run took 4.06 s, held by an audio piece on a silent `estgoss`.
* **Stalls**: `G` 0, `F` 0, `B` 1.
  * `B`'s R1 stalled for 0.77 s on the same piece as the eighth check's R5j and R11k: the video at 92.43 s.
  * That piece is always the third batch's trial piece. `B` gives it to the first node without a measured speed: `estgoss` in 7 of 8 runs, `mirrorbd` in R1. `G` finished it by 3.02 s in all eight runs.
  * For R1, PR 136's rule wouldn't have helped, as `mirrorbd` wasn't late. Its ranking of rescues would have, putting `mirrorakam` ahead of `estgoss` and `mirrorali`, which never answered.
  * Pooled, `B`'s build stalled in 2 of 18 `W2` starts, both on that piece. PRs 136 and 137 stalled in none of 24 (the ninth and tenth checks).
* **Side notes**: 12 warm-ups never logged an end (each run ends with a force-stop; a warm-up has no watchdog of its own, its connect and read have the client's 5.5 s and 15 s). In one run two Back presses left the video playing until the next run's force-stop. The full logcat lost two of one run's piece lines.
* **Design notes**: PRs 136 and 137 stay. They keep the trial piece's stall and the slow starts away, and the first frame's 0.05–0.16 s isn't shown to be theirs.
* **Next**: where the starts stand against `M18.2`'s bar on clean `main`.

### [2026-12-17] Task `M18.3`: The Starts Against the Bar — Measured

* **Status**: 🔬 Measured on `<physical-tv>`. No code changed. At the median the starts meet `M18.2`'s bar; closing `M18.3` is the user's call.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The runs** (run and read on the Mac; four independent checks recomputed every figure from the raw logs, and their corrections are applied):
  * Build: `main` `9cbbbe3` with `tool/tv_m18/start_trace.patch`, 04:40–05:46 ET. 26 runs, all clean, in blocks: through the ripper (7), direct with 线程撕裂者 off and read back (13), through the ripper again (6), with health quick between blocks.
  * 4K inside `tool/tv_m17/run.sh`'s guard: no stops, `hwRender:1, gdec:0` on every run. 无痕模式 read back on before each run.
  * The end, in the same chain: a clean `49db545` (byte for byte `9cbbbe3`'s clean build), 默认画质 1080P 60帧, 线程撕裂者 on and 无痕模式 on read back, and the TV asleep.
* **Against the bar** (seconds from `am start`, median and range; direct as its first opens whose host answered / all direct runs timed from their working open, since timing from a reopen flatters direct by about 0.1 s):

  | Workload | Ripper | Direct | Ripper − direct | Over 1 s |
  | :- | :- | :- | :- | :- |
  | Resume at 1:30, 1080P 60帧, first frame (`W2` 6 + `W4`'s open 3) | 4.20 (3.84–5.32) | 3.56 (3.39–3.62, n 3) / 3.45 (3.33–3.62, n 9) | +0.64 / +0.74 | 2 of 9 (5.32, 5.07); 3 of 9 by playing |
  | 4K 杜比视界 from 0:00, playing (`W3` 4 / 4) | 3.79 (3.49–4.73) | 3.10 (n 1) / 2.98 (2.66–3.10) | +0.69 / +0.81 | 1 of 4 (4.73); none by first frame |
  | Seek −10 s, key to first frame (`W4` 3 / 3) | 1.12 (0.83–1.48) | 0.52 (0.50–0.53) | +0.60 | no target in the bar |

  * `W2` alone: 4.22 s against 3.62 / 3.48 s. 4K's first frame: 3.11 s against 2.40 / 2.28 s.
  * Against 2026-12-14's build: `W2` 4.96 → 4.22 s, `W4`'s open 4.70 → 3.97 s, `W3` playing 4.64 → 3.79 s. `W3`'s first frame 2.97 → 3.11 s and the seek 1.05 → 1.12 s, a little later.
* **Direct as the app does it** is about 3 s slower than the ripper:
  * In 9 of 13 direct opens a stream's link named `mirrorakam`: the video's in 5, the audio's in 3, both in 1.
  * `mirrorakam` answered 403 four times; the player failed and the app reopened on `mirrorcosov` 3.74–3.88 s later. So direct took 7.19 s to the first frame at 1:30 and 6.60 s to 4K playing.
  * Each refused request was the player's open-ended read from byte 0, with no `Range` header; the logs can't tell whether the link or the missing `Range` was refused. The ripper's ranged requests got 206 from `mirrorakam` throughout.
* **Where the resume start's extra 0.6–0.75 s goes**, in small parts at every step:
  * 0.14 s before the open, 0.08 s of it the ripper's session set-up;
  * 0.14 s in the index read (0.08 s against direct's first opens; 0.6–0.7 s on 2026-12-15);
  * 0.20 s from the player's load at 1:30 to the ripper's request, and its first bytes 0.23 s after that;
  * 0.24 s for the 5 s of video from the keyframe at 85.1 s;
  * the decoder's start, 222 ms against 92 ms.
* **CPU** (`W2`): with the ripper the TV's four cores sit at 93–98 % from just before the open until past the first frame, against 54–79 % direct. The app takes 1.0–1.3 cores more (the ripper's threads 0.7–0.8). The app's threads at nice 0 queue 6–8 thread-seconds a second against 0.3–1.5, and the ripper's loop thread waited 2–5 times its run time for a core while the request at 1:30 was pending. The player's high-priority threads didn't wait more. This is the user's concern from `M18.1`, the TV's weak CPU shared at the start.
* **4K**: 0.65 s more before the first media. The head takes 0.48–0.70 s, and the first MiB comes 1.16–1.54 s after the request, against 0.75–0.86 s to direct's first media.
* **The seek**: the player's load from 1:30 was still open on the ripper at the key (direct had read the whole file in about 11 s; the ripper's pace sent 1 MiB every 1.1–1.4 s). The player took 0.25–0.75 s to end it before it asked again, and the ripper sent its first bytes 0.05–0.09 s after the new request.
* **The runs over 1 s**:
  * A4 (`W4`'s open): the first MiB took 2.5 s, on a piece whose new connection to `mirrorakam` stalled (7 KB in 0.9 s); a third copy on `mirrorcos` delivered it.
  * B1 (`W2`): the second MiB waited on a `mirrorakam` `ProtocolException` and a rescue.
  * A6 (`W3`): the third MiB waited on two `mirrorakam` pieces, a head of 1.3 s and then a stall; playing waits for about 1 s of buffer.
  * The third batch's trial piece (the tenth check's) went to a node not yet measured in 6 of 9 opens (`mirrorcos` or `mirrorali`). It held the sixth MiB 0.3–1.3 s, and twice needed a `mirrorakam` rescue. In 6 of 9 opens it comes after the first frame's data, so it costs the buffer just after the start, not the start.
* **Design notes**: `M18.3`'s done-when is each wait meeting its target, or measured and left with its reason. At the median both of the bar's starts are within 1 s of direct, and well ahead of direct as the app does it on this network. The tails over 1 s are new connections to `mirrorakam` that stall or fail at the start. The seek has no target in the bar.
* **Next**: the user's call: close `M18.3` with the tails left and their reasons, or first work one of them: the new connections to `mirrorakam` at a start, the trial piece, the start's CPU (the ripper's 0.7–0.8 of a core while the TV is full), or the seek's open load.

### [2026-12-18] Milestone M18 (Task `M18.3`): Phase 1 Ripper Start Tails — ✅ Verified on `<physical-tv>` & Merged (`ef9d348e9`)

* **Status**: ✅ Verified on `<physical-tv>` & Merged (`ef9d348e9`, PR #152, `claude/tv-m18-ripper-start-tails`). Local analyze, Flutter tests, Kotlin unit tests, and analyst-verified `<physical-tv>` A/B check passed.
* **Files Changed**:
  * `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`
  * `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`
  * `tool/tv_m18/start_trace.patch`
  * `docs/tv/PROGRESS.md` (this entry)
* **What Changed**:
  * **Warm the play API's own node at registration**: `warm(track)` calls `warmOpener` for the first non-relay `originals` URL outside `track.resolver.urls` right at `registerCandidates()` (~300–500 ms ahead of the byte-0 probe); `attempt()` keeps `warmOpener` as a fallback if another node wins the probe (`warmed` deduplicates).
  * **Fewer start warm-ups and a 3 s warm-up watchdog**: cut `WARM_NODES` from `9` to `3` (6 mirror warm-ups instead of 18), added `WARM_TIMEOUT_MS = 3_000L` in `warmOne()` so hanging warm-ups abort at 3 s and record ~3,000 ms latency when `headAt == 0L`, and switched `enqueue()` from `waitingMs(it) < late` to `answerMs(it, 0.0) < late` so mirrors whose warm-up timed out stay excluded from start pieces even after `settled()` clears `asking`.
  * **Longer idle connection pool**: raised OkHttp `ConnectionPool` keep-alive from `30` s to `120` s (`ConnectionPool(256, 120, TimeUnit.SECONDS)`).
  * **Defer unmeasured trial pieces until `GATHER_AHEAD`**: `enqueue()` gates `proven` on `startupBatch || !pace.holds(GATHER_AHEAD)` (keeping `hurry`, `priority`, and `nodes = all.size` unchanged) so batches 3+ stop sending trial pieces to unmeasured mirrors before the player holds 10 s.
  * **Catch trickling copies at start**: `allSilent()` treats copies slower than `min(TRICKLE_MAX_BPS, connectionBps * TRICKLE_SHARE)` (`96 KiB/s`, `0.15`) past `max(delayMs, 750)` as trickling rather than making healthy progress, and replacement when `copies.size > 1` falls back from the oldest silent copy (`received == 0L`) to the slowest copy by transfer rate when all copies are trickling.
  * **Tests & trace patch**: added 4 unit tests in `TvRipperProxyTest.kt` (`warmUpTimesOutHangingMirrorsAndExcludesThemAtStart`, `aStartWarmsThePlayApisOwnNodeAtRegistration`, `aStartSendsNoTrialPieceToUnmeasuredMirrorsBeforeHoldingEnough`, `aPieceWhoseCopiesTrickleGetsAThirdCopyAndEscapesAtAStart`) plus `trickleFrom`/`trickleBps` support in `KeepAliveCdn`; updated `tool/tv_m18/start_trace.patch` to apply cleanly with zero offset.
* **Verification**: `./tool/tv_patch.sh status` (39 `[APPLIED]`, exit 0), `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`, `./tool/privacy_check.sh --worktree`, `git apply --check -C3 --verbose tool/tv_m18/start_trace.patch`, CI `flutter analyze --no-pub --no-fatal-infos` (0 errors/warnings, 2 pre-existing infos in `lib/utils/update.dart`), CI `flutter test --no-pub` (565/565 passed), and Kotlin `:app:testDebugUnitTest` (151/151 passed across 11 files, including the 4 new `TvRipperProxyTest` cases).
* **`<physical-tv>` A/B Verification (`2026-12-18`, analyst-verified, ABBA, 20 runs all `hwRender:1, gdec:0`)**:

  | Workload / Metric | Baseline (A) | PR #152 (B) | Paired `B−A` / Notes |
  | :--- | :--- | :--- | :--- |
  | `W2` (`1080P 60帧` @ `1:30`, n=6/build) `am->firstFrame` | 3.914 s (3.855–7.488) | **3.736 s** (3.640–4.090) | med −0.213 s (5/6 faster, 0 slow tails vs 1) |
  | `W2` `open->firstFrame` | 2.883 s | **2.737 s** | — |
  | `W2` `req->firstFrame` | 1.926 s | **1.812 s** | — |
  | `W2` `am->playing` | 4.124 s | **4.091 s** | 0 stalls on both |
  | `W2` 6th-MiB wait | 570 ms | **33 ms** | 0/6 slow vs 4/6 |
  | `W2` `mirrorakam` new connections (`req+1s`) | 65 (med 11.5/run) | **33** (med 5.5/run) | — |
  | `W2` ripper `TIME+` | 5.62 s (loop 1.06 s) | **5.33 s** (loop 0.96 s) | — |
  | `W3` (`4K 杜比视界` @ `0:00`, n=4/build, guarded) `am->firstFrame` | 2.793 s | **2.573 s** | med −0.220 s (3/4 faster); all 8 `Detile 44` + `DEVICE 3840x2160` |
  | `W3` `open->firstFrame` | 1.781 s | **1.688 s** | — |
  | `W3` `am->playing` | 3.666 s | **3.387 s** | med −0.149 s (0 stalls on both) |

### [2026-12-18] Milestone M18 (Task `M18.3`): Phase 2 Seek Open-Load Unblock, Long-Pause Wake Recovery & `health.sh` Fix — ✅ Verified on `<physical-tv>` & Merged (`e95076399`)

* **Status**: ✅ Verified on `<physical-tv>` & Merged (`e95076399`, PR #153, `claude/tv-m18-seek-and-wake`; `M18.3` stays open pending the user's closeout decision). Local analyze, Flutter tests, Kotlin unit tests, and analyst-verified `<physical-tv>` check passed.
* **Files Changed**:
  * `android/app/src/main/kotlin/com/example/piliplus/TvRipperProxy.kt`
  * `android/app/src/main/kotlin/com/example/piliplus/TvRipperBridge.kt`
  * `android/app/src/main/kotlin/com/example/piliplus/TvExoEngine.kt`
  * `android/app/src/main/kotlin/com/example/piliplus/TvExoRules.kt`
  * `lib/tv/tv_exo_player.dart`
  * `lib/tv/tv_exo_view.dart`
  * `tool/tv_m17/health.sh`
  * `tool/tv_m18/start_trace.patch`
  * `android/app/src/test/kotlin/com/example/piliplus/TvRipperProxyTest.kt`
  * `android/app/src/test/kotlin/com/example/piliplus/TvExoRulesTest.kt`
  * `test/tv_exo_player_test.dart`
  * `docs/tv/PROGRESS.md` (this entry)
* **What Changed**:
  * **`W4` seek open-load unblock**: added `nudgeForSeek()` and `abortStaleLoad(beforeNanos, videoOnly)` on `TvRipperProxy` and `TvRipperBridge` (with `Track.requestStartedAt`, `Track.line`, `Track.paceTimer`, and `Line.flush` in `TvRipperProxy.kt`), plus `TvExoRules.shouldAbortStaleLoad(live, usingRipper, state, totalBufferedMs)` (`totalBufferedMs <= 0L`); `TvExoEngine.seek()` calls `nudgeForSeek()` before `player?.seekTo(ms)` when playing via the loopback ripper so gathered bytes flush without waiting for `GATHER`, and `onPositionDiscontinuity(DISCONTINUITY_REASON_SEEK)` cancels pre-seek GETs only when `TvExoRules.shouldAbortStaleLoad(..., p.playbackState, p.totalBufferedDuration)` is true (skipping in-buffer seeks where `totalBufferedDuration > 0`; `videoOnly = true` on forward seeks or phones with `keepDecoder`, both tracks on TV backward out-of-buffer seeks).
  * **Long-pause wake expired-link refetch & paused recovery overlay (`M19.4` candidate)**: `TvExoEngine` tracks `lostWhileOpen` across `lose()`/`drop()` and sends `surfaceBound` with `afterLoss` on `bind()`; `TvExoPlayer` immediately triggers `_refetch(_expired)` on `surfaceBound(afterLoss: true)` while paused past `linkDeadline` and exposes `recovering` (`'正在刷新链接…'` while refetching, `'正在恢复画面…'` while waiting for retry or `firstFrame`, cleared on `firstFrame`, `play()`, `stop()`, or `_fail()`); `TvExoView` shows a centered translucent `_RecoveringOverlay` pill above the video hole when `failed == null && recovering != null`.
  * **`tool/tv_m17/health.sh` Bash 3.2 hang & `SIGPIPE` fix**: replaced `${out//[[:space:]]/}` (and intermediate `printf ... | grep -aq` which triggered `SIGPIPE` 141 under `set -uo pipefail`) with `[[ "${adb_rc}" -ne 0 || ! "${out}" =~ [^[:space:]] ]]`.
  * **Trace patch & unit tests**: refreshed `tool/tv_m18/start_trace.patch` to apply cleanly with zero offset; added 2 tests in `TvRipperProxyTest.kt` (`nudgeForSeekFlushesGatheredBytesImmediatelyWithoutBreakingDelivery`, `abortStaleLoadCancelsPreSeekGetImmediatelyAndRespectsBeforeNanosAndVideoOnly`), 1 test in `TvExoRulesTest.kt` (`shouldAbortStaleLoadOnlyForOutOfBufferRipperVideoSeeks`), and 4 tests in `test/tv_exo_player_test.dart` covering `surfaceBound`, `recovering`, and `_RecoveringOverlay`.
* **Verification**: `./tool/tv_patch.sh status` (39 `[APPLIED]`, exit 0), `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`, `./tool/privacy_check.sh --range origin/main`, `bash -n tool/tv_m17/health.sh` (plus `/bin/bash` `set -uo pipefail` `=~ [^[:space:]]` smoke test on 100 KB nonempty, 90 KB whitespace, and empty strings, 0.007 s), `git apply --check -C3 --verbose tool/tv_m18/start_trace.patch`, CI `flutter analyze --no-pub --no-fatal-infos` (0 errors/warnings, 2 pre-existing infos in `lib/utils/update.dart`), CI `flutter test --no-pub` (569/569 passed, including 4 new tests in `test/tv_exo_player_test.dart`), and Kotlin `:app:testDebugUnitTest` (154/154 passed across 11 files, including 2 new tests in `TvRipperProxyTest.kt` and 1 new test in `TvExoRulesTest.kt`).
* **`<physical-tv>` Verification (`2026-12-18`, analyst-verified)**:

  | Check / Metric | Baseline (A) | PR #153 (B) | Paired `B−A` / Notes |
  | :--- | :--- | :--- | :--- |
  | `W4` (−10 s, n=4/build, `A,B,B,A`×2) `state 2` → video `load canceled` | 314.5 ms (123–1067) | **53.5 ms** (37–90) | med −271.5 ms (4/4 faster, p=0.125); `hwRender:1, gdec:0`, 0 `loadError` |
  | `W4` key → video `load canceled` | 395.5 ms (203–1138) | **139.5 ms** (126–190) | med −262.5 ms (4/4 faster, p=0.125) |
  | `W4` key → `req video` | 436.0 ms (232–1181) | **145.0 ms** (116–156) | med −300.0 ms (4/4 faster, p=0.125) |
  | `W4` key → `firstFrame` | 1480.5 ms (1185–2260) | 1467.0 ms (1423–1792) | med +95.5 ms (2/4 faster, p=1.0); CDN variance: B hit `mirrorcosov` 3/4 with `active=0` vs A `mirrorakam` 4/4 (+391 ms med `req_v→firstFrame`) |
  | Check 2: in-buffer forward seeks (`+10 s`, n=3 on B) | v1: 2 `loadError`s | v2: **0 `loadError`**, **0 `retry=1`**, **0 `load canceled`** | `key->firstFrame` 160, 443, 383 ms; v1 caught Media3 entering `STATE_BUFFERING` on in-buffer seeks, so v2 gated `TvExoRules.shouldAbortStaleLoad` on `totalBufferedMs <= 0L` |
  | Check 3: paused sleep/wake (`M19.4` candidate, n=1 on B) | — | `surfaceBound player=true seek=false afterLoss=true`, clean screenshot (no stuck overlay), 0 post-Play errors | Pre-existing TV keyframe wait on wake: `noFrame for 3035ms`, `frames again after 4847ms`, `inits=2 releases=1` (per `M17.6` decision 3) |
  | Check 4: guarded `W3` 4K DV smoke (n=1 on B) | — | `run.sh rc=0` (41.64 s), `media.player: ok, 0.14 s` | Confirms `health.sh:28` Bash 3.2/no-`SIGPIPE` fix; `hwRender:1, gdec:0`, `Detile 44`, `DEVICE 3840x2160`, 0 guard stops, `am->firstFrame` 2.525 s, `am->playing` 4.977 s (`state 3` 4.975 s; one `mirrorakam` `ProtocolException` rescued by `mirror08c` in 2.33 s) |

### [2026-12-18] Milestone M18 (Task `M18.3`): Closed

* **Status**: ✅ Done 2026-12-18 (the user's call).
* **Summary**: Starts met `M18.2`'s bar at the median on 2026-12-17, and the remaining tails landed and passed analyst-verified `<physical-tv>` checks on 2026-12-18 in PR #152 (`ef9d348e9`, Phase 1 ripper start tails) and PR #153 (`e95076399`, Phase 2 seek open-load unblock, paused wake recovery & `health.sh` fix). Verified results were recorded in PR #154 (`9e73a7c08`).
* **Next**: `M18.6` (live acceleration in the shared Kotlin ripper).

### [2026-12-21] Task M18.6: Live Acceleration in the Shared Kotlin Ripper — Done

* **Status**: ✅ Done 2026-12-21, on `claude/tv-m18-6-live-accel` (PR #158: `8b57407eb`, Option 1 `30085d0e9`, Option A `a5e223dd4`). Verified on `<physical-tv>` (guarded benchmark + real-app UI check, two independent `run-analyst` passes `d9e53f27` and `250d7553`) and `<phone-2>` (mpv).
* **Files Changed**:
  * Kotlin: `TvLiveAccel.kt`, `TvRipperLive.kt` (new), `TvRipperProxy.kt`, `TvRipperBridge.kt`, `TvExoEngine.kt`, `TvExoPlayer.kt`
  * Dart: `lib/services/thread_ripper/ripper_settings.dart`, `lib/services/thread_ripper/ripper_player.dart`, `lib/tv/tv_exo_settings.dart`, `lib/tv/tv_exo_live_source.dart`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_test_page.dart`, `lib/plugin/pl_player/controller.dart`, `lib/pages/live_room/controller.dart`
  * Tests: `android/app/src/test/kotlin/com/example/piliplus/TvLiveAccelTest.kt`, `android/app/src/test/kotlin/com/example/piliplus/TvRipperLiveTest.kt` (new, added with `git add -f`), `test/thread_ripper_player_test.dart`, `test/tv_exo_hooks_test.dart`, `test/tv_exo_player_test.dart`, `test/tv_player_hud_test.dart`
  * Docs: `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`
* **What Changed**:
  * **Shared Kotlin live session (`TvRipperLive.kt`, `TvRipperProxy.kt`, `TvRipperBridge.kt`)**: moved live HLS fMP4 acceleration into a pure-JVM loopback HTTP server (loopback `.../live/index.m3u8`, `/live/p/<id>.m3u8`, `/live/seg/<id>.m4s`) sharing `TvRipperThreads.io`, `TvRipperThreads.out`, and `TvRipperProxy.liveClient` (reusing the OkHttp `ConnectionPool`). Replaced `TvLiveHttp` (`HttpURLConnection`, capped at 5 idle connections) with `TvLiveOkHttp`, preserving HTTP 200/206 + full-segment `Content-Range` + length + cancel checks.
  * **Playlist rewriting and cache handling (`TvLiveAccel.kt`)**: added `TvLiveRules.rewritePlaylist` (fMP4 live acceleration preserving tags and `#EXT-X-MAP` attributes such as `BYTERANGE`; VOD, TS, and multivariant passthrough with resolved absolute upstream URIs; relay unwrapping). Bounded segment ID bi-maps to 256 FIFO entries while always retaining the current `mapUrl` (deferring eviction until after playlist rewrite pins the new `mapUrl`). Added `consume: Boolean = true` to `TvLiveAccel.fetch` so `HEAD` and partial `Range` requests keep cached segments for follow-up full `GET`s. Added `detachAccel` + `TvRipperSession`/`takeOver` handoff on stream reopen (closing replaced sessions on first request or after 10 s), and clean peer-disconnect interrupt cleanup (`Thread.interrupted()` cleared in `finally`).
  * **ExoPlayer cleanup (`TvExoEngine.kt`, `TvExoPlayer.kt`, `lib/tv/tv_exo_player.dart`, `lib/tv/tv_exo_test_page.dart`)**: removed `LiveAccelDataSource`, `liveAccel`, and `liveHosts` from ExoPlayer's `open` payload while keeping `LiveEdgePlaylistParserFactory()` stripping `#EXT-X-START`. `TvExoEngine.stats()` now reports live stats/hosts from `TvRipperBridge.liveStats()`/`liveHosts()`, and `TvExoTestPage._pickLive` routes HLS live specs through `RipperPlayer.open(live: true, ...)`.
  * **Shared settings, Option 1 & Option A (`ripper_settings.dart`, `ripper_player.dart`, `tv_exo_live_source.dart`, `live_room/controller.dart`)**: moved `线程撕裂者：直播加速` (preserving Hive key `tvExoLiveAccel`) into `RipperSettings.entries` right after `线程撕裂者：自定义节点` for both ExoPlayer and mpv. `RipperPlayer.open(enabled:, live: true, ...)` invokes `openLive` for HTTPS `.m3u8` and leaves `_kotlinAuto = false` so VOD buffer/stall messages are not sent during live sessions. Per the user's Option 1 (`30085d0e9`), `TvExoLiveSource.onTv` applies `resolveForLiveAccel()` to **both ExoPlayer and mpv** when `preferLiveAccel && RipperPlayer.liveAccelActive`. Per the user's Option A (`a5e223dd4`), `LiveRoomController.queryLiveUrl()` passes `preferLiveAccel: true` so an already-persisted FLV `SettingBoxKey.liveStream` no longer silently skips `直播加速` on room open; manual in-room `切换路线` picks (`header_control.dart` and `tv_hud_actions.dart`) still call `initLiveUrl()` directly with `preferLiveAccel: false`, and turning `直播加速` off reverts to `Pref.liveStream`.
* **Verification (tests)**:
  * `flutter analyze --no-pub --no-fatal-infos`: 0 errors, 0 warnings, 2 pre-existing infos in `lib/utils/update.dart`.
  * `flutter test --no-pub`: 574/574 passed (on `a5e223dd4`).
  * Kotlin `:app:testDebugUnitTest -x compileFlutterBuildDebug --no-daemon`: 167/167 passed across 12 files (CI verified on `8b57407eb`; Option 1 and Option A touched only Dart files; CI re-runs on push).
  * `./tool/tv_patch.sh status`: 39 `[APPLIED]`, exit 0; `./tool/agents_sync.sh --check`, `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`, and `./tool/privacy_check.sh --range origin/main` passed.
* **Verification (`<physical-tv>` benchmark, 2026-12-19, room `1970745768`, 1920x1080 AVC HLS fMP4 via guarded `TvExoTestPage`, `n=1`/config)**:
  * `base-1080p-on` (`62853246a`, 130 s): `3213/0` rendered/dropped, `liveAccel {hit:53, joined:59, served:112, hedge:58}`, `firstFrame 2282 ms`, `behindLive 2992 ms`, CPU (first→last, top-19 lower bound) `31.71 s / 115 s (27.6%)`, app GCs `3`, RSS `285→295M`, heap `14.85 / 1.50 MiB`, `health.sh 0.09 s`.
  * `pr158-1080p-on` (`8b57407eb`, 130 s): `3255/0`, identical `liveAccel {hit:53, joined:59, served:112, hedge:60}` (same 5 hosts, 0 fallbacks, 0 cancelled probes vs 2 on base), `firstFrame 2712 ms (+430 ms)`, `behindLive 3000 ms`, CPU `32.81 s / 115 s (28.5%)` (`+1.10 s` / `+0.96 pp` first→last; `+1.0..+2.5 pp` with late-entering threads; `Exo:Playb −0.21 s`, `TvLiveAccel +1.11 s`, `tv-ripper +0.03 s`), app GCs `2`, RSS `292→300M`, heap `24.85 / 1.62 MiB`, `health.sh 0.12 s`.
  * `pr158-1080p-off` (`8b57407eb`, 100 s): `2373/0`, `liveAccel: null`, `firstFrame 2108 ms`, `behindLive 3000 ms`, CPU `21.23 s / 77 s (27.6%)`, app GCs `1`, RSS `296→304M`, heap `13.37 / 1.38 MiB`, `health.sh 0.09 s`.
  * `probe-7734200` (720p, 35 s): `418/0`, `liveAccel {hit:8, joined:14, served:21, hedge:3}`, `firstFrame 2230 ms`, `health.sh 0.09 s`.
  * All 4 runs: `hwRender:1, gdec:0`, `DEVICE` (`CLIENT=0`), `Detile=40`, `C2BqBuffer=0`, `30.00 fps` (`max_dt 33.4–41.9 ms`), 0 stalls, 0 non-gralloc app errors.
* **Verification (`<physical-tv>` real-app UI check, 2026-12-21, `a5e223dd4`, room `30579108`, 1920x1080 AVC; saved FLV `Pref.liveStream` untouched)**:
  * Note: the initial `30085d0e9` UI run (`m186-ui`, 2026-12-19) stayed on FLV (`hls=false liveAccel=false`) because `<physical-tv>` had a persisted `['http_stream','flv','avc']` route, motivating Option A.
  * ON (`直播加速` `checked=true`, `退出无痕模式`): `TvExoPlayer: open gen=1 live=true hls=true audio=false maxPixels=0 tryAnyway=false liveAccel=true`; `TvRipper: live stream 5 nodes, origin d1--ov-gotcha207.bilivideo.com` (2 cancelled probes: `d1--cn-gotcha204`, `d1--cn-gotcha208`); `TvRipper: live closed {hit=10, joined=22, served=32, hedge=20}` on Back; `0` `TvLiveAccel` lines; `hwRender:1, gdec:0` (`c2.mtk.avc.decoder`, `avc1.4D402A 1920x1080`); video layer `#43543 DEVICE` (`V0_BT709`, video plane `CLIENT=0`); `in=1612 rendered=1604 dropped=0 inits=1 releases=0`, `firstFrame 2635ms`, `audioPlayout 2875ms`, `behind=2975ms window=6000ms`; latency deltas (`n=16`, 2 windows 8.05 s apart): median `16.667 ms` (`min 16.243`, `p90 16.690`, `max 17.104 ms`); `Detile=44` (39 `getMmMetadata` + 5 from one screencap `detileYUV` readback); 4 app GCs; 0 non-gralloc app errors; clean `released`.
  * OFF (`直播加速` `checked=false`, `退出无痕模式`): `TvExoPlayer: open gen=1 live=true hls=false audio=false maxPixels=0 tryAnyway=false liveAccel=false` (reverted to saved FLV); `0` `TvRipper` / `TvLiveAccel` lines; `hwRender:1, gdec:0`; `in=1048 rendered=1040 dropped=0 inits=1 releases=0`, `firstFrame 1991ms`, `audioPlayout 2329ms`; `Detile=40`; 2 app GCs; 0 non-gralloc app errors; clean `released`.
* **Verification (`<phone-2>` mpv check, 2026-12-19, room `1970745768`, verified via UI dumps + screenshots since RedMagic OS sets `log.tag=S`)**:
  * `线程撕裂者：直播加速` shown directly after `线程撕裂者：自定义节点` (`checked=true`) under mpv.
  * ON: `1920x1080` (`mediacodec`), loopback `.../live/index.m3u8`, `切换路线` `http_hls/fmp4/avc (原画)`.
  * OFF: `1920x1080`, direct `https://d1--ov-gotcha07.bilivideo.com/...flv`, `切换路线` `http_stream/flv/avc (原画)`.
* **Carried to `M18.7`**: >1080p live room check (no >1080p room was broadcasting on 2026-12-19; 78 gaming rooms / 17 `qn=10000` rooms checked, `1952677380` and `53428` offline; `tool/tv_m17/run.sh` guard verified to cover live rooms).
* **Next**: Merge PR #158 once CI is green, then start `M18.7` (device pass, soak and docs).

### [2026-12-21] Task M18.7: Remove Dart Thread Ripper Engine (Option A) — Built

* **Status**: 🔄 In progress, on `claude/tv-m18-7-remove-dart-ripper`. No device was used.
* **Files Changed**:
  * Deleted: `lib/services/thread_ripper/cdn_resolver.dart`, `lib/services/thread_ripper/auto_concurrency.dart`, `lib/services/thread_ripper/range_proxy.dart`, `test/thread_ripper_test.dart`, `test/thread_ripper_auto_test.dart`
  * Modified: `lib/services/thread_ripper/ripper_settings.dart`, `lib/services/thread_ripper/ripper_player.dart`, `test/thread_ripper_player_test.dart`, `.github/workflows/tv-checks.yml`, `docs/thread-ripper.md`, `AGENTS.md`, `docs/tv/PROGRESS.md`
  * Kept: `test/fixtures/ripper_resolver.json`, `test/fixtures/ripper_assignments.json`, `test/fixtures/ripper_auto.json`, `tool/generate_ripper_resolver_fixture.cjs` (still read by Kotlin's `TvRipperHostsTest.kt` and `TvRipperAutoTest.kt`), and `tool/tv_m18/bench.patch` (historical artifact).
* **What Changed**:
  * Implemented Option A of `M18.7` (the user's decision): removed the Dart thread ripper engine and its `M18_DART_RIPPER` switch so Kotlin (`TvRipper*.kt`) is the single ripper implementation on Android.
  * Inlined `_hosts` and `normalizeHost(String value)` verbatim into `RipperSettings` (matching `TvRipperHosts.normalizeHost`) and removed the `cdn_resolver.dart` import.
  * Simplified `RipperPlayer` by dropping `_dartOnAndroid`, `_dart`, `_dartAuto`, and the `RipperRangeProxy` branch; `_kotlin` is now `kotlinForTesting ?? Platform.isAndroid`, and off Android both VOD and live `open()` return direct links without calling Kotlin.
  * Replaced the off-Android Dart proxy test in `test/thread_ripper_player_test.dart` with a direct-link test covering VOD and live, and added unit tests for `RipperSettings.normalizeHost`.
  * Dropped the two deleted test files from both `Analyze TV code` and `Run TV tests` in `.github/workflows/tv-checks.yml`; updated `docs/thread-ripper.md` and `AGENTS.md`.
* **Verification**:
  * `./tool/tv_patch.sh status`: 39 `[APPLIED]`, exit 0.
  * `./tool/agents_sync.sh --check`: passed.
  * `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`: passed (`Every upstream Dart file changed since 217fb54f5 is analyzed.`).
  * `flutter analyze --no-pub --no-fatal-infos` (36 items): 0 errors, 0 warnings, 2 pre-existing infos in `lib/utils/update.dart`.
  * `flutter test --no-pub`: 527/527 passed.
  * Kotlin `:app:testDebugUnitTest -x compileFlutterBuildDebug` (JDK 25): 167/167 passed across 12 files (`failures=0 errors=0 skipped=0`), confirming the retained fixtures still pass.
* **Next**: Merge once CI is green, then continue `M18.7` (device pass, docs and soak, including the >1080p live room check carried from `M18.6` and the two phone checks moved from `M20.8`).

### [2026-12-21] Task M18.7: Final Device Pass & Docs — Ready for Soak

* **Status**: 🔄 In progress, on `claude/tv-m18-7-docs` (docs-only PR against `main` `ff2a931dc`). Option A PR #159 merged (`ff2a931dc`, code head `ceb709d00`). Final `<physical-tv>` and `<phone-2>` passes are analyst-verified PASS (2 independent `run-analyst` passes each agreed). Awaiting soak release and multi-day user soak.
* **Files Changed**: `docs/tv/PLAYBACK_PARAMETERS.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Option A (PR #159, `ff2a931dc`, code head `ceb709d00`)**: `+130 / -2710` across 12 files (deleted `cdn_resolver.dart`, `auto_concurrency.dart`, `range_proxy.dart`, `test/thread_ripper_test.dart`, `test/thread_ripper_auto_test.dart`, and `M18_DART_RIPPER`). CI passed in 8m57s (`0` analyze errors/warnings, `2` pre-existing infos in `lib/utils/update.dart`, `527/527` Dart tests, `167/167` Kotlin JVM tests across 12 files).
* **Verification (`<physical-tv>`, `ceb709d00`, 2026-12-21, 2 independent `run-analyst` passes agreed)**:
  * **Guard & health**: `0` guard stops, `101/101` >1080p polls `DEVICE` (`0 CLIENT`), `hwRender:1, secure:0, gdec:0` on all 22 `C2MtkVdecTv` starts (`24` T1–T8 + `2` `t8-sleep`), `0` FATAL/ANR/kernel panics, `health.sh quick` `0.08–0.20 s` (final `0.09 s`). Routine vendor `gHwRenderPixelCopyBufferState` / `not support gdec` lines appear across all decoder starts (`t1–t8`).
  * **`T1` (`BV1NGZtBwELa`, 1080p heavy danmaku, 131 s, `n=1`)**: Flutter `59.4 fps` (`M18.1`: `43.8 fps`), UI p50/p90 `9.2 / 13.3 ms` (`M18.1`: `13.5 / 29.5 ms`), main `14.6%` (`M18.1`: `51.5%`), ripper+OkHttp+Okio `7.3%` (`8.0%` w/ GC/JIT), `0` rebuffers/drops, `SF 29.9 fps`, Java heap end `66.4 MiB` (series peak `81.0 MiB`), `Detile 62` (`52` start + `10` screencap).
  * **`T2` (`BV1NGZtBwELa`, 4K DV P8 heavy danmaku, 132 s × 2, guarded; `M18.2` bar)**: Flutter **`58.3 / 58.2 fps`** (bar ≥ `50`; `M18.1`: `29.0 / 33.6`), UI p50/p90 **`10.8 / 20.0 ms`** & **`11.2 / 19.3 ms`** (bar p90 < `25 ms`; `M18.1`: p90 `44–57 ms`), main **`16.5% / 15.1%`** (bar < `25%`; `M18.1`: `51–56%`; `t2-dv-1` clean `105 s` span), ripper+OkHttp+Okio **`0.168 / 0.160` core** (`0.188 / 0.180` w/ GC/JIT; bar < `0.30`; `M18.1`: `0.6–0.8` core), **`0 / 0` rebuffers >10 s** (bar `0`; `t2-dv-2` 1 brief `1.22 s` stall at `rel_open=3.24 s`), `0x10860000`, `DEVICE`, `firstFrame 1597 / 1327 ms`, Java heap end `144.8 / 139.9 MiB` (peaks `147.5 / 144.3 MiB`).
  * **`T2` D-pad (`t2-dv-dpad`, `n=51`, `0` no-move)**: p50 **`50.6 ms`** (bar ≤ `64 ms`; `M18.1`: `96 ms`), p90 `79.8 ms`, p99 `144.5 ms` linear / `163.4 ms` NR, max `163.4 ms`, `decide` p50 `1.07 ms` (1 transient `C2BqBuffer` warning `88.7 ms` / 9 fails `183 ms` after `screencap`).
  * **`T3` (`BV1kMxM6FECM`, 4K60 AVC, 653 s, guarded)**: `32/32 DEVICE`, layer **`58.3 fps`** (min `55.5`), `present >25 ms` **`2.56%`** (worst `83.6 ms`; `desired/ready 2.83%`, max `50.0 ms`), `150` startup drops in first `6.7 s` post-`firstFrame` (`0` after), `0` rebuffers/ANR/shutdown, Flutter `56.7 fps`, UI `12.9 / 27.4 ms`, main `16.1%`, ripper+OkHttp+Okio `6.8%` (`7.5%` w/ GC/JIT), heap end `140.0 MiB` (peak `154.1 MiB`).
  * **`T4` (`BV1kMxM6FECM`, 4K60 AV1, 651 s, guarded)**: `32/32 DEVICE`, layer **`58.7 fps` mean** (`58.6` med, min `57.3`), `present >25 ms` **`2.04%`** (worst `66.6 ms`; `desired/ready 2.13%`, max `50.0 ms`), `0` drop logs, `0` rebuffers/ANR/shutdown, `Detile 90` (`80` start + `10` screencap), Flutter `58.4 fps`, UI `12.0 / 23.5 ms`, main `15.8%`, ripper+OkHttp+Okio `3.2%` (`3.5%` w/ GC/JIT), heap end `126.2 MiB` (peak `132.0 MiB`).
  * **`T5`**: HDR10 (`BV1uV4y1d7K2`, `BT2020_ITU_PQ`, `3/3 DEVICE`, 75 s, `54.5 fps`, UI `14.4 / 32.5 ms`, `0` drops/rebuffers, clean `50 s` `top` span `main 13.0%`, ripper+OkHttp+Okio `18.0–18.3%`, heap `90.1` / `94.1–95.3 MiB`, `firstFrame 1628 ms`); DV P5 (`BV1kX4y197P4` p1, `3996x2160`, `0x10860000`, `4/4 DEVICE`, 78 s, `59.4 fps`, UI `9.2 / 25.0 ms`, layer `24.0 fps`, `0` drops/rebuffers, `main 13.1%`, ripper+OkHttp+Okio `13.2%`, heap `74.9` / peak `103.2 MiB`, `firstFrame 1502 ms`).
  * **`T6`**: `BV1beNcz2ECq` p1 HEVC 5.2 / 4K120 rows greyed with reasons (`HDR 真彩（HEVC 5.2 超出解码器 5.1）`, `4K 超高清（解码器在此分辨率最高 64 帧）`); HUD entries confirmed; `线程撕裂者：自定义节点` rejected `127.0.0.1` & `bilivideo.com.evil.com` (`请输入有效的 B站媒体服务器地址`) and stayed `未启用` after cancel; 16 benign `C2BqBuffer` retry warnings while paused at `21.8 s`.
  * **`T7` (live rooms, `直播加速` ON, `无痕模式` ON)**: probed 44 rooms across areas 0/1/2/3/6/9; carried >1080p room **`1950882354`** (`1920x1440` AVC fMP4, `tkhd` verified, 91 s guarded): `3/3 DEVICE`, `4193/0` rendered/dropped, `{hit=36, joined=40, served=75, hedge=42}`, layer `59.4 fps` mean (`59.1` med), `TvLiveAccel 3.8%` (total ripper+OkHttp+Okio `5.8%`, `7.3%` w/ GC/JIT), main `1.4%`, heap `27.9 MiB` (`extra-mem`, series end `22.5` / max `31.1 MiB`), `firstFrame 2757 ms` (raw API probe output was not saved in the run folder). 1080p room `1961605007` (86 s): `30.0 fps`, `0` drops, `TvLiveAccel 3.5%` (total `5.1%`), main `1.3%`, heap `22.5 MiB`, `firstFrame 3835 ms`. Transitions (`t7c-transitions`): `5/5 hwRender:1, gdec:0`, `3/3 DEVICE`, `live closed {hit=5, joined=8, served=13, hedge=13, hedgeWon=3}`, clean handoff (1 brief `0.42 s` stall on reopen).
  * **`T8`**: `5/5 hwRender:1, gdec:0`, `7/7 DEVICE`, `4096x2160` AVC `192/3` (`DEVICE`), `102` drops on 4K SDR HEVC / `26` on 1080p; `t8-sleep` (10 s sleep): `surfaceBound afterLoss=true`, `noFrame 3055 ms`, `frames again 4877 ms`, `surfaceBound→firstFrame +4.91 s` (`Waking up from Asleep→firstFrame +5.70 s`, `dropped=0`).
  * **Cleanup**: clean `ceb709d00` build installed, settings read back, `health.sh quick 0.09 s`, `<physical-tv>` asleep (`mWakefulness=Asleep`).
* **Verification (`<phone-2>`, `ceb709d00`, 2026-12-21, 2 independent `run-analyst` passes agreed; no DV required)**:
  * **P1 (`M18.5` carried, mpv on Kotlin ripper)**: PASS — `BV1fiHN6zEfx`, `3840x2160`, `mediacodec`, loopback `http://127.0.0.1:.../{0,1}` (Dart ripper deleted in `ceb709d00`), `00:17→01:13` (~56 s); `p1-mpv.log` stopped at `WaitUntilFirstFrameRenderedNotify` (0 ripper errors; playback progression/exit verified via UI/screenshots).
  * **P2 (`M20.8` carried, refused-host / dead-link recovery, ExoPlayer + Kotlin ripper, `10 s` buffer)**: PASS — `open id=1` → `upsig` corrupt (`+15.087 s`) → `23` 403s across `8` unique hosts (`m187-dead` at `+11.818 s`, `refused=8 usable=3`) → truncated stream → 4 instant `403` replies → fatal `403` (`01:39:32.111`) → refetch **`+2 ms`** (`61123 ms`) → `open id=2` (**`+776 ms`**, `gen=3`, new port/token) → `firstFrame 2826ms` (**`+3.627 s`**) → `isPlaying=true at 61123ms` (**`+3.907 s`**) → `audioPlayout` (**`+4.032 s`**); `实测 59.8`, `丢帧 0`, `c2.qti.avc.decoder`, no failure screen.
  * **P3 (`M20.8` carried, ~2 h link-deadline pause recovery, `180 s` buffer)**: PASS — `pid 17502` stayed alive `2.052 h` (`7387.095 s` after logged pause at `58508 ms`; `0` log lines during pause). On Play (`+242.230 s` past `fetch_ts+7200`, `+237.230 s` past `open_ts+7200`): `link is past its deadline` → refetch at `58512 ms` → `open gen=3` (**`+772 ms`**, new port/token) → `firstFrame 1932ms` (**`+2.711 s`**) → `isPlaying=true at 58517ms` (**`+2.715 s`**) → `audioPlayout` (**`+2.862 s`**); `实测 59.7`, `丢帧 0`, `c2.qti.avc.decoder`, no `403`/stall/failure screen. Clean build omits `deadline=` in log; new link evidenced by deadline message + refetch + new loopback port/token.
  * **Cleanup**: clean `ceb709d00` build installed, settings read back, media volume `0`, all 3 log tags unset.
* **Doc alignment**: updated live docs (`PLAYBACK_PARAMETERS.md`, `ARCHITECTURE.md`, `REVIEW.md`, `PLAN.md`) to describe the shared Kotlin thread ripper (`TvRipper*.kt`, `TvRipperLive.kt`, `TvLiveAccel.kt`), removal of the Dart engine (`M18.7`, PR #159), and current CI test counts (`527` Dart, `167` Kotlin JVM across 12 files). Cross-referenced `M18.3` (PRs #152/#153) and `M18.6` (PR #158) verified figures.
* **Next**: Merge docs PR once CI is green, dispatch soak release with the Kotlin ripper, complete multi-day user soak, then close `M18.7` and Milestone M18.

### [2026-12-23] Milestone M18 (Task `M18.7`): Playback Performance on ExoPlayer — Closed by the User

* **Status**: ✅ Done, `M18.7` and M18 with it, on `claude/tv-m18-close`. Docs only; no device was used.
* **Files Changed**: `docs/tv/PLAN.md`, `docs/tv/INDEX.md` and this file.
* **The user's words** (2026-12-23, about 23:09 EST): "Okay close it". They had been told that only their own normal viewing was left, with the advice to wait a few days on the next release, since no release has `M27.18`'s fix yet.
* **What that means**: M18 closed two days after `v2.2.1-fork.6453` (2026-12-21), the first release with only the Kotlin ripper. `v2.2.1-fork.6444` (2026-12-18) already used it on Android, with the Dart one still in the build. The soak of several days didn't take place, so nothing here says that one passed. Whatever normal viewing still turns up becomes a task of its own.
* **What M18 brought** (`<physical-tv>`, 线程撕裂者 on, `M18.1` against the final build unless noted):
  * 线程撕裂者 is one Kotlin service for ExoPlayer and mpv, for videos and live rooms, off Flutter's thread. The Dart one is gone.
  * 4K 杜比视界 with heavy danmaku: 58 fps, from 29–34; UI p90 19–20 ms, from 44–57; the main thread at 15–17 % of a core, from 51–56; a D-pad step 51 ms at p50, from 96. 1080p: 59 fps, from 44.
  * Starts (`M18.3`'s build, 2026-12-18): the first frame at 1:30 after 3.74 s, from 7.86; 4K 杜比视界 plays after 3.39 s, from 6.19.
* **The bar**: read part by part against the record, under "Done when" in M18's section. Two gaps are written there as they are: the pipeline's 50 Mbit/s was never met and no decision of the user's names it, and two items of M17's device bar weren't in `M18.7`'s run.
* **What stays open, and where**:
  * The ripper's own wait between two pieces, which can outlast the player's 8 s read timeout: `M27.5`.
  * The picture that stands still at Play after paused returns from Home: `M20.10`.
  * The picture that freezes while the position and 弹幕 go on: its row in `PLAN.md`'s Not Scheduled.
* **What no longer waits**: `M27.4`, `M27.5`, `M27.6`, `M27.11`, and M18's part of `M27.14`. Their place in the order is the user's and hasn't changed.
* **Verification**: `agents_sync.sh --check` and `privacy_check.sh` exit 0; the tables' columns and the links checked by a script.
* **Next**: a release, which the user starts, then the phone session on `<phone-2>` (`PLAN.md`, "Order of the open work").
