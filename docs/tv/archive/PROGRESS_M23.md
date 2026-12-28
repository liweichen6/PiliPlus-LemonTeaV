# Progress archive: Milestone M23

Archived from [`PROGRESS.md`](../PROGRESS.md) on 2026-12-17 by `M24.2`: the Phase 6 task log's entries for M23, in their original order.

## Task Status Matrix

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M23: Dead Links Answered at Once, and the Impeller Check** | — | `M23.1` | A Dead Link Answered at Once | ✅ Done 2026-12-09 (in code with tests; on `<physical-tv>` a dead link through the ripper stops the picture 6–7 s when the buffer runs out, from about 2 min 10 s; on `<phone-2>` 5.7 s under ExoPlayer, and under mpv the picture freezes for good, as upstream leaves it) | `lib/services/thread_ripper/range_proxy.dart`, `test/thread_ripper*_test.dart`, `<physical-tv>` |
| **M23: Dead Links Answered at Once, and the Impeller Check** | — | `M23.2` | The App Under Impeller (Spike and Decision Gate) | ✅ Done 2026-12-09 (Impeller on Vulkan on `<physical-tv>`, `<phone-2>` and `<phone>`, nothing broken; HDR 真彩 and 杜比视界 unchanged on `<phone>`; on the TV faster and at about half the memory, up to 4K 杜比视界; the user chose Impeller, `EnableImpeller=true` since 2026-12-09) | `AndroidManifest.xml`, `CLAUDE.md`, `<physical-tv>`, `<phone>`, `<phone-2>` |

*(Status rows archived from [`PROGRESS.md`](../PROGRESS.md) on 2026-12-28 by `M27.14`.)*

### [2026-12-09] Task `M23.1`: A Dead Link Answered at Once — In Code

* **Status**: 🔄 In code with tests, on `claude/project-thread-cudlpi`. The user started M23 on 2026-12-09 ("Start M23"). No device was used yet; the check on `<physical-tv>` and a phone is next.
* **Files Changed**: `lib/services/thread_ripper/range_proxy.dart`, `lib/services/thread_ripper/cdn_resolver.dart` (`usable()`, `RipperBanList.allowsNode`), `test/thread_ripper_test.dart`, `docs/thread-ripper.md`, `docs/tv/REVIEW.md` (`R40`), `docs/tv/PLAN.md` (M23's row and status, `M23.1`), `docs/tv/PROGRESS.md` (`M23.1`'s row and this entry).
* **The verdict**: an attempt that gets 403, 404 or 410 is a refusal, not a failure. The proxy declares a track's link dead when, within one piece's download:
  1. every usable candidate has refused it. Usable means on a node the ban list hasn't marked broken (a node with two empty answers that weren't refusals, such as the hosts that don't resolve on the user's network, or one that refuses addresses other nodes serve, such as the Akamai mirror there). If every node is marked, all candidates count. Or
  2. the link's `deadline` (the latest in its URLs' queries) has passed by the device's clock, and a whole race was refused: every copy of the piece that was tried at once. This is the plan's "the first round is refused". A single refusal isn't enough even past the deadline, so a host that always refuses this network, tried first, doesn't end a link another host still serves.
* **What the player sees**: before the headers, a 403 at once. After them, the connection is cut, as for any failure there. The track remembers the verdict, so the player's next request (Media3's retry, mpv's reconnect, a seek) gets the 403 at once, without asking the CDNs again. A fresh link is a new registration, and the controller makes a new proxy for it. Attempts still waiting for a connection end without a request, and a race that reaches the verdict cancels its other copies.
* **What stays as it was**: a refusal from some hosts while another serves; network errors, a reset connection, timeouts and bad answers (a 200, a wrong range, a short body), with their three rounds of retries and the 502 at the end.
* **ExoPlayer**: no change. The bridge passes the 403's status (`InvalidResponseCodeException`), and `TvExoPlayer._onError` takes a 403 to a fresh link at once (`R30`); the loopback host isn't recorded in `TvExoHosts`. Media3 retries a load that failed, a 403 too, and reports the error only when the player needs the data (the device check below found it does so when the buffer runs out).
* **mpv** (read, not changed): upstream's `stream.error` handler reopens the same media 3 s after an open fails (`Failed to open http://127.0.0.1:…`), at most every 10 s, with the toast 视频链接打开失败，重试中, but only while it's buffering with `buffered` at 0 s, the start of a video. The reopen uses the same proxy and gets the 403 again. A link that dies mid-video gets no automatic retry; 重载视频 (`queryVideoUrl(fromReset: true)`) fetches a fresh link. That was so before too, with a 502 after about 25 s. Making upstream's handler fetch a fresh link on the proxy's 403 is the user's call.
* **Verification**: seven new tests in `thread_ripper_test.dart` (the group "a dead link is answered at once (M23.1)"), against the local fake CDN: five hosts that all refuse get a 403 within 1.5 s, and the next GET, seek and HEAD get it with no CDN request; two refusing hosts and one serving play the whole file past the deadline; past the deadline, three refusals end it within a second, with the fourth host (one that never answers) not tried; before the deadline, that fourth host is still tried; a refusal beside a host that times out is still waiting after 2 s; a refusal beside a reset connection retries and ends in a 502; a link refused after its first 64 KiB is cut within a second, and the player's retry gets a 403 with no CDN request; and the deadline parser. Four of them fail on `main` (502s, and a cut after 1.5 s). The TV analyze (two infos in `update.dart`, as before) and the TV test lists (548 tests) pass.
* **Next**: the device check: a dead link through the ripper on `<physical-tv>` at 1080p, and on a phone under ExoPlayer and mpv. Then `R40` is closed and `M23.2` starts.

### [2026-12-09] Task `M23.1`: The Device Check on `<physical-tv>` — Done

* **Status**: ✅ Done, on `claude/project-thread-cudlpi` ([PR 83](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/83)). `<physical-tv>`, through a session on the user's computer. `<phone>` wasn't connected, so its runs go with `M23.2`'s phone session.
* **Files Changed**: `docs/tv/PLAN.md` (M23's row and status, `M23.1`), `docs/tv/PROGRESS.md` (`M23.1`'s row, a correction in the entry above, and this entry), `docs/tv/REVIEW.md` (`R40` resolved), `docs/thread-ripper.md`.
* **How it ran**: `-Pdev` release builds of the branch for the 32-bit TV, with an uncommitted hook: 40 s after the process's first proxy session started, its requests carried an edited signature (`upsig`), so the real CDNs refused them as a dead link. One build left the link's `deadline` as it was (the every-host rule); the other also read it as passed (the deadline rule). A 21-minute ordinary video at 1080p AVC, from 0:00, with 线程撕裂者 on, CDN 备用URL, 缓冲大小 100 MB and 缓冲时长 180 s as the user had them, and 无痕模式 on for each run. Afterwards the clean build of the branch went back on the TV, and the TV went to sleep. The media service answered in 0.15 s before and 0.28 s after.
* **The every-host rule**: the verdict came 11.2 s after the link died (`allRefused`, 7 hosts refused, 6 usable). Two hosts on the user's network time out rather than refuse, so they count only once the ban list marks them broken, after two failures each. From the verdict on, every request got its 403 at once (32 of them), with no 502 or timeout. The audio track got its own verdict at 25.1 s.
* **The deadline rule**: the verdict came 0.57 s after the link died (one race, two hosts refused). Media3 saw the cut response at 0.9 s and its first 403 at 0.93 s. This is the case of a link that expires while it plays.
* **What the player did**: Media3 kept playing from its buffer and retried the 403 at 1, 2, 3, 4 and then 5 s intervals. It raised the error only when the buffer ran out: 170 s after the link died in the first run and 71 s in the second, whose open had rebuffered twice before the kill. `TvExoPlayer` fetched a fresh link 2 ms after the error, the new proxy session started 0.5–0.6 s later, and the first frame came 6.2 and 6.6 s later. The picture stood still 6.3 and 6.8 s at the same position, with no failure screen; a screenshot 20 s after the link died showed normal playback. `R40`'s stand-still was about 2 min 10 s.
* **Correction**: the entry above expected the fresh link about 3 s after the verdict. Media3 doesn't give up after three retries while it still has data: it reports the error when it needs the data, so the fresh link comes at the buffer's end, up to 缓冲时长 after the link died.
* **The remaining 6–7 s**: mostly the reopen in mid-video through a new proxy session: 5.6–6.0 s to the first frame, against 1.1–1.4 s for the first open at 0:00. `M19.4`'s Play after a long pause took about the same (6.8 s). Fetching the fresh link at the first 403 instead would move the stop earlier, not shorten it; only a reopen that doesn't stop the picture would. For the user to place, with `M18.3`'s start-up work or `M21`'s stable player.
* **Verification**: the logs, frame samples and screenshots are in the user's clone, outside the repository. PR 83's CI.
* **Next**: `M23.2`, the Impeller spike, with `M23.1`'s ExoPlayer and mpv runs on `<phone>` in its phone session.

### [2026-12-09] Task `M23.2`: The App Under Impeller on `<physical-tv>`

* **Status**: 🔄 The TV half is done; `<phone>`'s half waits for the phone to be connected, then the gate is the user's. `<physical-tv>`, through a session on the user's computer, right after `M23.1`'s check.
* **Files Changed**: `CLAUDE.md` (`S17`'s rule in the toolchain section), `tool/tv_m13/logging.patch` (applies again), `docs/tv/PLAN.md` (M23's row and status, `M23.2`), `docs/tv/PROGRESS.md` (`M23.2`'s row and this entry).
* **How it ran**: two `-Pdev` release builds of `ba68e81` (`main`'s code since PR 83) for the 32-bit TV, differing only in `EnableImpeller`, both with `tool/tv_m13/logging.patch` for the step times. The same steps under each: launch; Home D-pad steps for 60 s; the comments' D-pad steps for 60 s with the video playing in the page; a guarded 100 s 1080p video with heavy danmaku (`BV1NGZtBwELa`, AVC 30 fps) from the same spot, twice; a guarded 100 s live room (720p AVC under 无痕模式). 无痕模式 was on for each session and is off again, as found. No setting changed. The media service answered in 0.14–0.30 s at every check, and the clean build of `M23.1` went back on the TV afterwards.
* **Backend**: Impeller on Vulkan. The Skia build logs Flutter's notice that the Impeller opt-out is deprecated.
* **Faults**: none under either build: no crash, ANR or Vulkan error. Only under Impeller, `mali_gralloc` logs "unsupported format 0x38 / 0x3b" and "Invalid base format" at each surface change (launch, each player open and close), 14 pairs in 11 minutes, with nothing visible.
* **The numbers** (Impeller against Skia; one pass each):

  | Check | Impeller | Skia |
  | :--- | :--- | :--- |
  | Home D-pad step, total p50 / p99 / worst | 30.6 / 42.7 / 53.3 ms | 38.3 / 57.7 / 61.5 ms |
  | Home, the app's work p50; frames over 16 ms; raster p50 | 10.7 ms; 11 %; 6.3 ms | 21.2 ms; 50.5 %; 14.4 ms |
  | The comments' D-pad step, p50 / p99 / worst | 68.2 / 101.4 / 103.9 ms | 67.4 / 132.4 / 187.2 ms |
  | The comments, work p50; frames over 16 ms | 20.9 ms; 7.4 % | 22.9 ms; 10.0 % |
  | Heavy danmaku: Flutter frames over 16 ms (two runs) | 26 %, 19 % | 44 %, 38 % |
  | Heavy danmaku: raster p50; total p99 | 5.5 ms; 52–62 ms | 9.2 ms; 70–91 ms |
  | The Flutter layer's frame rate during the video | 42, 48 fps | 50, 47 fps |
  | The video layer | 29.7–29.8 fps, worst gap 67 ms | the same |
  | GPU memory during the video (`dumpsys gpu --gpumem`): the app; the whole TV | 106 MB; 211 MB | 406 MB; 529 MB |
  | Total PSS during the video | 219–264 MB | 604–626 MB |
  | First frame: video; live room | 7.2, 5.5 s; 1.8 s | 4.2, 5.7 s; 1.3 s |

  The first frames differ between runs of the same video under one build as much as between builds, so they say nothing about the renderer. `meminfo`'s Graphics row reads 1.5 MB under Impeller because the tracker misses Vulkan; the GPU memory row is the comparison.
* **What looked the same**: the decoder started with `hwRender:1, gdec:0` every time, the guard stayed quiet, and `Detile` showed only start bursts (52–67 lines) under both. In screenshots the picture shows under the see-through surface (`C28`); danmaku and the HUD draw over the video; the focus ring shows on Home, in the comments and on the HUD; Back to the video page and then to Home leaves no black rectangle. The live room's picture shows in its window under both.
* **Limits**: one pass each. Screenshots compose the layers in software, so the panel itself hasn't been looked at under Impeller; the user can, with the build. No danmaku arrived in the live room under either build, so live danmaku isn't covered.
* **`tool/tv_m13/logging.patch`** no longer applied: a context line moved when `_escapeHandlerOwner` was added to `tv_navigation.dart`. It is regenerated with the same changes; `git apply --check` passes on `main`, and the patched files analyze clean.
* **`CLAUDE.md`**: the toolchain section has `S17`'s rule, as the plan asks.
* **Next**: `<phone>`'s half (HDR 真彩 and 杜比视界 in their real mode under the see-through surface, the cover until the first frame, pinch zoom, a video on mpv) with `M23.1`'s ExoPlayer and mpv runs there, then the user's gate.

### [2026-12-09] Tasks `M23.1` and `M23.2`: The Runs on `<phone-2>`

* **Status**: `M23.1`'s phone runs are done; `M23.2`'s checks are done but for HDR 真彩 and 杜比视界, and its gate is the user's. `<phone-2>`, through a session on the user's computer. The user plugged it in for `<phone>` (杜比视界 isn't needed for now, the user, 2026-12-09), and set the two log tags by hand, since the computer's session may not.
* **Files Changed**: `docs/tv/PLAN.md` (M23's row and status, `M23.1`'s and `M23.2`'s results, a note in `M21.4`), `docs/tv/PROGRESS.md` (the rows and this entry).
* **`M23.1` under ExoPlayer**: the hook build of `M23.1`'s device check (the link's signature edited 40 s into the proxy's first session), `BV1ytCazxEon` at 1080p through 线程撕裂者. The fresh link came 0.002 s after Media3's error, which came when the 100 MB / 180 s buffer ran out; the first frame came 5.0 s later, so about 5.7 s with no new frame, by the log.
* **`M23.1` under mpv** (播放器内核 mpv, its own 4 MB / 16 s buffer): the ripper's verdict came 1.2 s after the link died. mpv played on about 37 s from its buffer; then the proxy cut its video connection, and the request after it got the 403 at once. The picture froze 2–13 s after the cut and never moved again in about 3 minutes, while the position bar and new danmaku went on. 19 screenshots, 5–20 s apart, showed no toast, loading icon or failure screen. The audio connection got its 403 at +140 s, and mpv logged "Error decoding audio." at +273 s. mpv asked for no fresh link (one proxy session only), as the TV's reading of upstream's code said: it reopens only at a video's start, so this waits for 重载视频. A fix is the user's call; it's noted at `M21.4`'s watchdog. 播放器内核 is back on ExoPlayer.
* **`M23.2`, Impeller against Skia**: plain `-Pdev` builds of `1dabbce` differing only in `EnableImpeller`, the same steps under each, at the phone's 120 Hz. M13's step probe wasn't used: it lives in `TvNavigation`, which only the TV mounts.
  * Backend: Impeller on Vulkan (its log line, and `dumpsys gpu`'s Vulkan swapchain count going from 0 to 1). Skia logs the opt-out's deprecation notice.
  * Faults: neither build crashed; each kept one process throughout. The phone hides every log tag but the two set by hand, and its drop box is empty, so driver, Vulkan and ANR lines can't be seen; the two visible tags had no error line.
  * Heavy danmaku (`BV1NGZtBwELa`, 1080p AVC), 60 s of Flutter's surface: on ExoPlayer 120 fps under both, 4 missed vsyncs under Impeller and 5 under Skia, the video layer at 29.9 fps under both; on mpv, which Flutter draws itself, 120 fps under both, 28 missed vsyncs under Impeller and 95 under Skia, most of Skia's in one 1.1 s stretch. One run each, so neither is smoother.
  * Picture: on ExoPlayer the video fills its window with danmaku over it, on mpv the same, under both.
  * The cover: a second video opened from the first shows black with 加载中 until its first frame (712 ms under Impeller, 348 ms under Skia), and Back to the first (a reopen in mid-video) the same until its frame (4.6 s and 3.8 s). No frame of the other video under either. The differences are the proxy's loading, not the renderer.
  * Pinch zoom: the same injected pinch zooms to about 2× and back to 0.75×, centred over black, at the same frames under both, as in M20's recording. No bright band or misplaced frame.
  * GPU memory, one sample each: 217 MB under Impeller against 167 MB under Skia on ExoPlayer, 311 against 322 MB on mpv; total memory 463 against 363 MB and 548 against 511 MB. One sample with different histories is no finding; unlike the TV, Impeller saved no GPU memory here.
  * One 5-second rebuffer early in an open under each build; the log doesn't tie it to the renderer.
  * Not checked: HDR 真彩 (signed out, 免登录1080P stops at 1080P) and 杜比视界 (no Dolby Vision display or decoder). Both need `<phone>` signed in.
* **State left**: `<phone-2>` has the clean Skia build, 播放器内核 ExoPlayer and its other settings as found, signed out. The two log tags are still set until the user clears them or the phone restarts.
* **The gate** (the user, 2026-12-09, from three options: stay on Skia, move now, or move later): move later, after HDR 真彩 and 杜比视界 are checked under Impeller on `<phone>`; then the choice comes back to the user. The app stays on Skia until then.
* **Next**: HDR 真彩 and 杜比视界 under Impeller on `<phone>`, signed in, when the user plugs it in; and whether mpv's frozen picture on a dead link gets a fix.

### [2026-12-09] Task `M23.2`: HDR 真彩 and 杜比视界 Under Impeller on `<phone>`

* **Status**: 🔄 Each check now has an answer on both devices, and the gate's choice is back with the user. `<phone>`, signed in, through a session on the user's computer. No code changed.
* **Files Changed**: `docs/tv/PLAN.md` (M23's status, `M23.2`'s result), `docs/tv/PROGRESS.md` (the row and this entry).
* **Method**: two `-Pdev` arm64 builds of `main` at `b8fc7ee`, differing only in `EnableImpeller` (false is `main` as it is), each installed over the signed-in dev app. 无痕模式 was turned on after each install and read back before every video. Danmaku on. The phone's brightness was very low throughout (SDR white about 2–3 nits). Screenshots can't show HDR, so the checks read the decoder logs, `dumpsys SurfaceFlinger` (each layer's dataspace and composition), the HDR/SDR ratio and the display's Dolby Vision state.
* **Results** (Skia | Impeller):

  | Check | Skia | Impeller |
  | :--- | :--- | :--- |
  | Backend | OpenGL ES, with Flutter's notice that the Impeller opt-out is deprecated | Vulkan |
  | HDR 真彩, `BV1uV4y1d7K2` | `c2.qti.hevc.decoder`, 3840×2160 HDR10; 播放信息 HEVC Main 10 5.1, 实测 59.9, HDR10 (PQ); the layer `BT2020_ITU_PQ` composed by the hardware; HDR/SDR ratio 8.0, high brightness mode and the display's HDR colour mode on; the UI sRGB, dimmed to 1/8 beside the video | the same |
  | 杜比视界 Profile 5, `BV1kX4y197P4` p1 | `dvhe.05.07` 3996×2160 on `c2.qti.dv.decoder`, E-AC-3; 播放信息 杜比视界 Profile 5; the layer `BT2020_PQ`, ratio 8.0; the display in its Dolby Vision mode | the same |
  | 杜比视界 Profile 8, `BV1NGZtBwELa` | `dvhe.08.07` on `c2.qti.dv.decoder`, E-AC-3 JOC; the layer `BT2020_ITU_HLG` (the HLG base, as on M20); the Dolby Vision mode on | the same |
  | The cover | black with the loading icon until the first frame, no white frame | the same |
  | Home and back | no white; the picture back in 0.8 s, at the next keyframe | the same, 1.3 s |
  | Pinch zoom, fullscreen | no white band or flash; the layer placed right and composed by the hardware | the same |
  | mpv, HDR 真彩 | `c2.qti.hevc.decoder`, drawn into Flutter's sRGB surface, tone-mapped to SDR, 60 fps | the same |
  | 60 s of Profile 8 with heavy danmaku (SurfaceFlinger's timing of Flutter's surface) | 119.8 fps on the 120 Hz panel, p99 8.3 ms, max 25 ms; video 30.0 fps; graphics memory 93 MB | 119.7 fps, p99 8.3 ms, max 16.7 ms; video 30.0 fps; 93 MB |

* **Not checked by eye**: banding, a washed-out picture, how bright the UI looks beside HDR, and how Profile 5 looks. What is shown is that the layers' dataspaces, the HDR/SDR ratio, the brightness mode and the Dolby Vision state are the same under both builds, and Flutter's surface stays sRGB at the same dimming.
* **Seen, not the renderer's**:
  * Under Impeller, Flutter's surface buffer is 3200×1440 in landscape (1440×3200 under Skia), with the same placement and composition. Nothing visible came of it.
  * In both builds, after a pinch zoom, leaving fullscreen keeps the zoom in the small player, shifted right; 还原屏幕 fixes it. Not looked into.
  * The M13 frame probe starts only from the TV's navigation, so it logs nothing on a phone; SurfaceFlinger's timing stood in.
* **The run's slips on the phone, told to the user**: a swipe meant for 更多设置, which hadn't opened, hit the player's volume gesture three times and raised media volume to 122–142 of 150. The script now checks the menu is open before it swipes. Media volume was left at 0, since its level before the run wasn't logged. One tap hit a danmaku's 复制, and one opened the 分享给 sheet, which was closed with nothing sent.
* **Left as found**: the Skia build of `b8fc7ee` installed; 播放器内核 back to ExoPlayer; 默认画质 8K 超高清; 无痕模式 off at the next start, as found.
* **Next**: the gate, the user's: stay on Skia, move to Impeller now, or move after a 4K 杜比视界 run on `<physical-tv>` under Impeller (proposed), since the TV has run Impeller only at 1080p.

### [2026-12-09] Task `M23.2`: 4K 杜比视界 on `<physical-tv>` Under Impeller, and the Move — Done

* **Status**: ✅ Done, on `claude/project-thread-cudlpi`. The user chose "move after a 4K check on the TV" at the gate, and typed the go-ahead for the Impeller runs. `<physical-tv>`, signed in with 无痕模式 on, through a session on the user's computer. `EnableImpeller` is `true` from this commit on.
* **Files Changed**: `android/app/src/main/AndroidManifest.xml` (`EnableImpeller` `true`), `CLAUDE.md` (the toolchain section), `docs/tv/PLAN.md` (M23's row and status, `M23.2`'s marker and result, `S17`'s gate, M18's "not proposed"), `docs/tv/PROGRESS.md` (the row and this entry).
* **Method**: two `-Pdev` builds of `main` at `34dd7a2` for `android-arm`, differing only in `EnableImpeller`, with the M13 frame probe. `BV1NGZtBwELa` (杜比视界 Profile 8, 4K, heavy danmaku) from 0:00, about 2 minutes per run, through `tool/tv_m17/run.sh`'s guard, with the media service checked before and after and `hwRender:1, gdec:0` at each start. Skia once, then Impeller twice. 默认画质 set to 杜比视界 for the runs and back to 1080P 60帧 after.
* **Results**:

  | | Skia | Impeller 1 | Impeller 2 |
  | :--- | :--- | :--- | :--- |
  | Video plane | the Dolby Vision layer, composed by the hardware, in every sample | the same | the same |
  | Guard; media service before / after | quiet; 0.14 / 0.14 s | quiet; 0.14 / 0.14 s | quiet; 0.13 / 0.16 s |
  | Flutter fps, first 60 s | 23.9 | 28.6 | 27.6 |
  | UI p50 / p90 | 26.0 / 58.8 ms | 19.3 / 55.7 ms | 19.7 / 49.6 ms |
  | Frames over 16 ms | 75.9 % | 53.3 % | 54.0 % |
  | Raster p50 | 8.8 ms | 5.4 ms | 5.7 ms |
  | CPU main / raster (% of one core) | 56.7 / 13.9 | 55.3 / 9.7 | 56.6 / 9.6 |
  | App GPU memory (whole TV) | 258 (365) MB | 102 (232) MB | 102 (222) MB |
  | App total memory | 462 MB | 233 MB | 238 MB |
  | Video frames dropped by the player | 0 of 3,357 | 0 of 3,031 | 0 of 3,048 |
  | Frames missing on the video plane, outside rebuffers | 4 | 4 | 4 |
  | Rebuffers | 5, 13.6 s | 3, 8.0 s | 3, 7.1 s |
  | First frame | 1.8 s | 1.4 s | 1.4 s |
  | CPU temperature before / during / after | 49 / 56 / 50 °C | 50 / 57 / 52 °C | 51 / 59 / 52 °C |

  The rebuffers came in the video's first 10 s in every run, from the network, not the renderer.
* **The HUD over the 4K picture under Impeller**: Down showed it with the focus ring on the time bar, and Down, Right and Right moved the ring to 下个视频, 画质 and 倍速, with danmaku drawn over the video. Back left the player and Back again reached Home with no black rectangle, in all three runs.
* **New log lines under Impeller**: the known `mali_gralloc` format warning at each surface change. Once in each Impeller run, near the start, the TV's display service logged one display commit refused as "Device or resource busy" during the Dolby Vision output change, and retried it. It never appeared in the Skia run or in `M18.5`'s four 4K runs, all on Skia. Nothing showed in the player's counters or the guard; whether the panel flickers then hasn't been looked at. Once, in run 2 only, the decoder logged one `isBufferBound, failed` at the first frame.
* **Limits**: one Skia run against two Impeller runs, and screenshots only, so no one has looked at the panel or the Dolby Vision badge under Impeller. Flutter drew fewer frames than in `M18.5`'s 4K runs the same morning under both renderers, so these runs compare only with each other.
* **The move**: every check has an answer on the TV and both phones, nothing broke, HDR 真彩 and 杜比视界 are unchanged on `<phone>`, and the TV is faster at about half the memory up to 4K. So `EnableImpeller` is `true`. Upstream ships it `false`, and `CLAUDE.md` says to keep `true` through upstream merges. The user gets it with their next release.
* **Left as found**: 默认画质 1080P 60帧 (read back with 蜂窝 1080P 高清, Hi-Res无损, 192K and 直播 原画), the dev build that was on the TV reinstalled, 无痕模式 off at the next start, and the TV asleep.
* **Next**: M23 is done. For the user, when they next watch 杜比视界 on the TV: whether the picture flickers as it starts. M21 waits on `M21.2`, the user's.
