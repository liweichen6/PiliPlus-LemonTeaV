# Progress archive: Milestones M14–M16

Archived from [`PROGRESS.md`](../PROGRESS.md) on 2026-12-18 by `M24.2`: the Phase 5 task log's entries for M14, M15 and M16 (M16 ran between M12 and M13), and the entries without a milestone that follow one of them, in their original order.

### [2026-10-30] Milestone M16 (Planning): Moved Ahead of M13, Plan Checked Against the Code, Release Unblocked
* **Status**: `M16.1` ⏳ is next. Option A is released in `v2.1.6.2-fork.5863`, so `M12.5` can run.
* **Branch**: `docs/tv-m12-plan`; the test fix is on `fix/tv-hud-fake-signatures`.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap and ordering, M16), `docs/tv/PROGRESS.md`; `test/tv_player_hud_test.dart` in [PR 8](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/8).
* **Decision** (the user): M16 moves ahead of M13, because 4K is needed sooner. It gets its own branch and release, because it isn't TV-layer-only. It keeps its number, since earlier entries refer to M13–M15.
* **Release**:
  * The user added `SYNC_TOKEN`, and the re-run pushed upstream's merge to `main` as `766a47ef5`.
  * TV checks then failed analyze on that merge, so the gate from M11 held the release back while the APKs built. Upstream changed `prevPlay` and `nextPlay` to `{bool skipPart = false}`, and the HUD test's fake still used a positional argument. The HUD calls both with no arguments, so app behaviour didn't change, and PR 8 changes only the fake.
  * PR 8 merged as `d34147f38`. Analyze found no issues and all 95 TV tests passed, on the pull request and again in the release run, and `v2.1.6.2-fork.5863` was published with option A and upstream's 28 commits. The README's 1080P 60 fps default is now true of the latest release.
  * The blocked runs left one unused tag, `v2.1.6.2-fork.5861`, with no release behind it.
* **Plan check**: M16 was read against `main` after the sync and `media_kit_video` `85f0a69ea`. Nothing is built.
  * The design holds. `vo` is configurable, Kotlin can create the surface reference, and the load hook can wait for the view without a deadlock.
  * Seven requirements were missing and are now in the plan: fail closed, option order, pinning `hwdec`, the surface lifecycle, sizing, a place for the setting, and what turning it off does.
  * Failing closed matters most. media_kit attaches mpv to Flutter's texture first and swallows hook errors, so a failed G hook would leave playback on the path that panics the TV at 4K60. The spike now starts at 1080p, and no 4K60 run happens until the decoder's log shows `hwRender:1, gdec:0`.
  * The estimate rises to 9 code files, 3 of them upstream, and 5–8 days, or 6–10 with G-b.
* **Correction**: earlier entries in this file say there's no Flutter SDK on the development machine. There is; it just isn't on `PATH`, and `tool/tv_patch.sh` already looks for it where it's installed. The SDK is one patch version behind what `main` now pins.
* **Next**: `M16.1`, and `M12.5` on `v2.1.6.2-fork.5863` or later.
* **Open input** (owner: user): confirm M17's place after M15.

---

### [2026-10-30] Development Setup and a Privacy Check
* **Status**: ✅ Done. No app code changed.
* **Branch**: `docs/tv-m16-prep`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (`M16.1`), `docs/tv/M12_CRASH_DEBUG.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/PROGRESS.md`.
* **Flutter**: the development machine's SDK is on `3.47.9`, channel `stable`, and on `PATH`. With the TV patches applied, analyze found no issues, all 95 TV tests passed and a `-Pdev` APK built, and the patches were reverted afterwards. So analyze, the tests and device builds can run locally as well as on CI.
* **Privacy check**: the docs, every commit unique to this fork, the pull request refs, the text of pull requests, issues and releases, and the latest release run's log were checked against Execution Rule 4. No LAN addresses, ports, serials, local paths, local usernames, tokens or keys turned up. One rule in `M12_CRASH_DEBUG.md` was reworded.
* **Stale facts fixed**: the no-Flutter note in `M12_CRASH_DEBUG.md`, the SDK step in `M16.1`, and the pinned version in `docs/tv/README.md` and `README.en.md`.
* **Next**: `M16.1`, and `M12.5` on `v2.1.6.2-fork.5863` or later.

---

### [2026-10-31] Milestone M16 (Task `M16.1`): Spike Passed, 4K60 Plays on the Video Plane Inside the App
* **Status**: `M16.1` ✅ Done, recommendation **go**. `M16.2` hasn't started and waits for the user's go-ahead.
* **Branch**: `feat/tv-m16-video-plane`. The spike code stays uncommitted, as the plan says: `lib/tv/tv_video_plane.dart`, `TvVideoPlane.kt`, one line in `TvBridge.kt`, and small hooks in `lib/plugin/pl_player/controller.dart` and `view/view.dart`. A copy is kept outside the repository with the run logs.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M16, Phase 5 roadmap, M17), `docs/tv/PROGRESS.md`.
* **Result**: G-a works, with no change to `media_kit_video` (`85f0a69ea`, unchanged in `pubspec.lock`), so G-b isn't needed. mpv's `vo=mediacodec_embed` on a real `SurfaceView` played 4K60 AVC and AV1 inside the app on a warm `<physical-tv>` for about 41 minutes, with no panic, freeze or ANR. TV uptime ran unbroken from 6.1 to 7.8 hours. On the GPU path, 4K60 on a warm TV usually panicked within 5 minutes.
* **Spike list, in the plan's order**:

  | # | Item | Result | Evidence |
  | :--- | :--- | :--- | :--- |
  | 1 | `hwRender:1, gdec:0` at 1080p | ✅ Pass | `C2MtkVdecTv` logs it on the local clip and real streams; mpv reports `vo=mediacodec_embed`, `hwdec=mediacodec` and the plane's `wid`; the layer is `DEVICE` |
  | 2 | Hook fails on purpose | ✅ Pass | A thrown error and a surface timeout, repeated on the final build: `vo=null`, `wid=0`, no decoder opened, no `Detile` lines, position empty. The toast shows in the capture from the timeout run |
  | 3 | Next-video on one `Surface` | ✅ Pass | No `native_window_api_connect … -22`. Quality switches 1080P60 → 720P and 1080P60 → 4K on the same surface; a related video pushed over the page; Back to the first video. Each opened a new decoder with `hwRender:1`. A part switch on a multi-part video isn't run: none of the three test videos has one |
  | 4 | Hybrid Composition frame cost, Impeller off, danmaku on | 📊 Measured | Tables below. The cost is real, and it falls on danmaku and the UI, not on the video |
  | 5 | Above `FittedBox` and `Transform.flip` | ✅ Pass | `自动`: `0 0 3840 2160`. 4:3: `480 0 3360 2160`, centred, and the surface resized to 1440 × 1080 under a running decoder. `Transform.flip` isn't applied on this path, as planned |
  | 6 | D-pad focus stays in Flutter; split-screen to fullscreen keeps the rect | ✅ Pass | HUD, its dialogs, the Quick Strip and the related list all take the D-pad; focus returns to the card on Back; the window keeps Android focus. Rect `2332 × 1312` in split-screen and `3840 × 2160` in fullscreen, both ways |
  | 7 | Home, TV sleep and back | ✅ Pass at 1080P60 | mpv detached 1–2 ms after the surface went; a new surface re-attached in under 5 ms; a new decoder with `hwRender:1`; the position moved on; no ANR. 147 frames dropped catching up after Home, 35 after sleep. adb stayed connected through sleep. Not run at 4K |
  | 8 | 4K60 AVC and AV1, 10+ minutes, warm TV | ✅ Pass | Table below |

* **4K60 runs** (warm TV, danmaku on, `hwRender:1, gdec:0` in every run; 31–32 layer samples per run, all `DEVICE`; no ANR):

  | Run | Stream | Decoder buffers | Played | mpv dropped | UI fps | Frames over 16.7 ms | Frame total, p50 |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | d1 | `M4`, local, AVC | 6 | 610 s | 18 (0.05 %) | 52.8 | 68.0 % | 21.4 ms |
  | d2 | `M2`, local, AV1, looped | 9 | 610 s | About 5 % (433 in the first 138 s of one pass) | 54.5 | 20.7 % | 13.1 ms |
  | d3 | `BV1kMxM6FECM`, real stream, AVC, picked in the HUD | 6 | 628 s | 599 (1.6 %) | 45.4 | 74.5 % | 22.8 ms |
  | d5 | `BV1kMxM6FECM`, real stream, AV1 | 9 | 630 s | 2,483 (6.6 %) | 53.7 | 59.4 % | 18.4 ms |

  * By the verdicts in `M12_CRASH_DEBUG.md`, 10 minutes twice makes a path **safe**: AVC and AV1 each have two passes on this path.
  * `Detile` logged one burst at start (40 lines on AVC, 52 on AV1), the same counts as mpv-android's safe plane runs in M12. The GPU path logged 39,644 in one run.
  * `BV1fiHN6zEfx` opened straight into 4K on the plane too, but it resumed from history at its end, so that attempt isn't counted. Its AV1 stream is `M2`, run d2.
  * One TV, one session. AV1's drops are mpv's counter; nobody judged the panel's smoothness by eye.
* **Frame times at 1080p, plane against texture** (same videos and quality, 90 s each, the first 30 s skipped):

  | Video | Path | UI fps | Frames over 16.7 ms | Raster, p50 | Frame total, p50 | Frame total, p90 |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | `BV1fiHN6zEfx`, moderate danmaku, 1080P60 | Plane | 54.7 | 26.4 % | 6.9 ms | 13.9 ms | 21.5 ms |
  | The same | Texture | 59.3 | 13.5 % | 6.1 ms | 8.6 ms | 15.4 ms |
  | `BV1NGZtBwELa`, heavy danmaku, 1080P | Plane | 42.3 | 85.7 % | 9.6 ms | 24.0 ms | 41.6 ms |
  | The same | Texture | 56.1 | 26.8 % | 7.4 ms | 10.4 ms | 25.6 ms |

  * Hybrid Composition adds 5–14 ms at p50. Raster itself adds only 1–2 ms, so most of it looks like frames waiting their turn. That wasn't traced. The worst case is heavy danmaku at about 42 fps.
  * The video isn't held back: the decoder goes straight to the plane, and at 1080P60 mpv dropped 36 frames in the 90 s run.
  * If this is too slow, the way out is the one F2 names: a transparent Flutter view over a `SurfaceView` behind it, which needs no platform view. Not tried.
* **What the spike changed in the plan**:
  * **The hook can't wait for the surface.** The plan said it could. With a saved speed other than 1x, `_initializePlayer` awaits an mpv reply, mpv events are handled one at a time, and the hook was holding that handler. The view mounted 0.2 s after the 8 s timeout. It failed closed, but the video would never have played. Now the hook never waits: with no surface yet, the file loads with `vid=no` and the surface attaches on arrival, through the same path as Back, Home and sleep. An 8 s timer still fails closed. Normal load, 1.5x speed and both forced failures were re-run on this build.
  * **Failing closed is stronger than planned.** With `vo` other than `gpu` and `androidAttachSurfaceAfterVideoParameters: true`, media_kit never hands mpv the texture at all, so a hook that doesn't run leaves `vo=null`. The hook also reads `vo` and `wid` back before it lets mpv go on.
  * **A stored 4K default is a hazard wherever the plane is off.** Picking 4K in the HUD saved it as the dev app's default, and opening the app without the plane would have put 4K60 on the GPU path. Restored and verified before the session ended. `M16.2` clamps it.
* **Items for `M16.2`**: in `PLAN.md`, under the task. Also, after a failure the page stays on `加载中…`, and AV1's drop rate needs a look.
* **Estimate**: 3.5–5.5 days remain, so 4–6 in all, down from 5–8. G-b's 1–2 days are gone.
* **Not run**: Home and TV sleep at 4K; a part switch on a multi-part video; live rooms, which stay on `vo=gpu`; HDR and Dolby Vision streams. `M16.3` runs the first two.
* **Device notes**:
  * If the first `adb` call of a session runs inside the tool sandbox, it starts the adb server there, and every later `adb connect` fails with `No route to host`, even from outside the sandbox. Restart the server outside it.
  * The launcher's home-screen preview also logs `hwRender:0`. A guard on that line has to check that the dev app is on top: the first version force-stopped the dev app and voided one Home test.
  * After Home, the launcher's preview left a decoder on an abandoned surface that logs `C2BqBuffer … consecutive failures` every 5 s. It isn't the app's, and it was left alone. Its counter started before the runs, and it shows up on the texture path too, so it isn't Fault 1.
  * `screencap` usually shows the picture on the video plane, but one early capture was black behind the danmaku, so a black capture proves nothing. The decoder's log is the evidence.
  * The HUD's quality list differs per video. Check the highlighted row before confirming: `4K` can sit one row above the default.
* **Safety**: the guard for plane runs force-stopped the dev app on `hwRender:0` with the dev app on top, on `Detile` past the start burst, and on a 4K layer on `CLIENT`. It never fired on a real problem. No panic in this session, and no 4K60 before the user's go-ahead.
* **Cleanup**: test clips, the config file and the work folder are off the TV; `READ_MEDIA_VIDEO` is revoked; nothing started by the session is running. `PiliPlus TV dev` stays installed with its login, for `M16.2`, with its default back at 1080P60 and AVC first. The user's normal app and MiXplorer weren't touched.
* **Next** (owner: user): go or no-go on `M16.2`. `M12.5` is still open too.

---

### [2026-10-31] Milestone M16 (Task `M16.2`): Build
* **Status**: `M16.2` ✅ Done. `M16.3` is next. Committed on `feat/tv-m16-video-plane`, not pushed.
* **Files Changed**:
  * `[NEW]` `lib/tv/tv_video_plane.dart`, `android/app/src/main/kotlin/com/example/piliplus/TvVideoPlane.kt`, `test/tv_video_plane_test.dart`.
  * `[MODIFY]` `TvBridge.kt`, `lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `.github/workflows/tv-checks.yml`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
  * `[MODIFY]`, upstream hooks: `lib/plugin/pl_player/controller.dart`, `lib/plugin/pl_player/view/view.dart`, `lib/pages/setting/models/video_settings.dart`.
* **What's built**:
  * **The setting**: `4K 视频平面` in `音视频设置`, off by default, on TVs only. Its key is fork-only, so `storage_key.dart` stays upstream's.
  * **One plane per player**: `TvVideoPlane` owns the surface reference and the fitted rect, behind a small mpv interface so the fail-closed logic is tested without libmpv. All spike logging, overrides and config are gone.
  * **Surfaces**: the plane tracks the surface mpv is on as well as the newest one, so a new surface that arrives before the old one goes is picked up when the old one goes. Writing the tests found that bug in the spike's logic.
  * **Failure**: a black screen with the reason and what to do: `视频平面启动失败，已停止播放`, `按确认键重试，按返回键退出`. Select in the HUD retries. It restarts the video from the beginning, because stopping clears the position. A late surface can't undo a failure; only a new load attaches.
  * **Turning it off**: a stored quality above 1080P60 comes down to 1080P60, on both quality keys.
  * **HUD**: on the plane, the fit dialog offers the five modes that don't crop. A stored cropping mode falls back to `自动`.
* **Found while building**:
  * **The player is shared between pages.** A video opened from a live room reuses that room's `vo=gpu` player, which would put a stored 4K default on the GPU path. While the setting is on, a player not on the plane now refuses a video above 1080P60, with a toast. The page stays black until the user backs out. The other way round, a live room opened from a video runs on the plane, which nobody has tried.
  * **The crop modes can't work.** A `SurfaceView` can't be clipped, so they'd spill over the page in split-screen.
* **Decision**: `PLAN.md`'s note said to clamp a stored 4K default wherever the plane is off. A blanket clamp would break "with the setting off, playback is unchanged" and M12's decision not to take option B, and take 4K from other TVs. So it's capped when the setting goes from on to off, and refused as above while it's on.
* **Verification**:
  * `flutter analyze --no-pub` on `lib/tv`, the hook files and the three test files: no issues. 136 of 136 TV tests pass (95 before, 39 in `test/tv_video_plane_test.dart`, 2 in the HUD file).
  * **Mutation checks**: 18 single changes to `tv_video_plane.dart`, each removing one rule (the read-back, the attach flag, the pinned `hwdec`, each step of failing closed, the timer, surface tracking, the refusal, the cap, the crop filter, `ExcludeFocus`). All 18 now fail a test. The first pass missed 2: one mutation hit a doc comment, and the other was a real gap, a tall video whose width alone passes, which now has a test.
  * **`<physical-tv>`, at 1080p, no 4K60 in this task**:
    * Setting off: `hwRender:0`, the normal texture path, 1080P60, no errors.
    * The setting is found and toggled by D-pad; with it on, `hwRender:1, gdec:0`.
    * Failing the first load on purpose, in a temporary uncommitted build: no decoder opened, the failure screen showed, and `加载中…` no longer covers it. Select retried, and the video came back with `hwRender:1, gdec:0` and danmaku.
    * The fit dialog shows `拉伸`, `自动`, `限制`, `4:3` and `16:9`, with focus on the current mode.
* **Not done**: AV1's dropped frames need 4K60 runs, so they moved to `M16.3`, with the other checks listed there. The refusal and the turn-off cap are covered by unit tests, not yet on the device.
* **Hooks**: 28 added and 5 removed in 3 upstream files, against the 8–14 estimated. 5 of the added lines are re-indented `VideoControllerConfiguration`; the rest are the plane's creation, the refusal and the failure handler.
* **CI**: `tv-checks.yml` now analyzes the new hook files and runs the new test file.
* **Cleanup**: nothing of this session is running on the TV, and the work folder is gone. `PiliPlus TV dev` holds the clean final build with its login, with the setting on and the default at 1080P60. TV patches are reverted.
* **Next** (owner: user): go-ahead for `M16.3`, which needs 4K60 runs.

---

### [2026-10-31] Milestone M16 (Task `M16.3`): Device Pass and Docs
* **Status**: `M16.3` ✅ Done. M16 meets its "done" bar on `<physical-tv>`, with one risk left open, below. Committed on `feat/tv-m16-video-plane`, not pushed: the pull request and release wait for the user.
* **Files Changed**: `[MODIFY]` `lib/tv/tv_video_plane.dart`, `test/tv_video_plane_test.dart`, `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Final runs** (warm TV, real streams, danmaku on, the final code plus a temporary logging patch that was never committed; `hwRender:1, gdec:0` throughout, 31 layer samples per run, all `DEVICE`, no ANR):

  | Stream | Decoder buffers | Played | mpv dropped | UI fps | Frames over 16.7 ms | Frame total, p50 |
  | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
  | `BV1kMxM6FECM`, AVC, picked in the HUD | 6 | 610 s | 125 (0.3 %) | 48.2 | 65.2 % | 20.6 ms |
  | `BV1kMxM6FECM`, AV1 | 9 | 610 s | 59 (0.16 %) | 54.7 | 53.9 % | 17.5 ms |

* **AV1's dropped frames**: the plan suggested `video-sync`, and it does nothing. Measured on the real 4K60 AV1 stream, 90 s each, by mpv's counter and by SurfaceFlinger's timestamps for the frames reaching the video layer (`dumpsys SurfaceFlinger --latency`):

  | mpv option | mpv dropped | Layer fps | Intervals over 25 ms |
  | :--- | :--- | :--- | :--- |
  | Current (`display-resample`), two runs | 8.0 %, 5.7 % | 52.0, 52.2 | 10.3 %, 9.7 % |
  | `video-sync=audio` | 7.2 % | 52.7 | 9.3 % |
  | `video-latency-hacks=yes` | 7.0 % | 52.0 | 11.0 % |
  | `framedrop=no` | 0 %, which only hides it | 54.4 | 10.3 % |
  | `vd-queue-enable=yes`, 1 frame | 1.1 % | 55.1 | 6.8 % |
  | The same, 2 frames | 0.2 % | 57.1 | 5.1 % |
  | The same, 4 frames | 0.3 % | 58.7 | 2.1 % |

  * 4 frames is adopted, set only on the plane path, with a test that it stays at 4 or below: frames held from this decoder can deadlock it. On AVC, 90 s each, the queue took drops from 1.0 % to 0.4 %, layer fps from 54.9 to 56.2, and long intervals from 7.5 % to 6.1 %, with no deadlock.
  * 8 frames never ran: the hang below began first.
* **Other checks**, all on the plane unless noted:
  * **Home and TV sleep at 4K60**: a new decoder with `hwRender:1`, playing again within about 10 s. mpv drops 300–390 frames once while it catches up to the audio, then about 10 in the next 110 s.
  * **Fullscreen to split-screen at 4K60**: `3840 × 2160` to `2332 × 1312`, source still 4K. The other direction ran at 1080p and 720p only.
  * **Next-video at 4K60**: a related vertical 1080 × 1920 video, fitted correctly, and Back to the 4K video. No `native_window_api_connect` errors in any run.
  * **Part switch**: `下一集` on a 13-part video, on a new decoder. That series tops out at 1080p, so this wasn't at 4K.
  * **D-pad during 4K60**: four presses in about a second landed where they should.
  * **A live room opened from a video**: 1080p at 59 fps on the plane, `DEVICE`; Back returned to the 4K video.
  * **A 4K video opened from a live room**: refused. No new decoder, no `gdec:1`, no 4K frames. The toast explains, the rest of the page works, and Back returns to the live room, which picks up again. The toast's advice was wrong, because reopening from the live room is refused again, so it now says to go back to the home page first.
  * **Turning the setting off with a stored 4K default**: `stored 120` is capped, and a fresh launch opens at 1080p on the texture. Run with a guard that stops the app on `gdec:1`.
* **Open risk, a media service hang** (2026-10-31, 02:04):
  * **Symptom**: every new video stayed on the spinner and no decoder opened. `dumpsys media.player` timed out at 10 s, and `tool/tv_codecs.sh`, with none of the app's code, hung on the codec list. So the fault was in the TV's media service, and any app starting video could have hit it. Normal after `adb reboot`, at about 0.15 s.
  * **When**: after about 9.6 hours of uptime and dozens of runs, between two 4K AV1 runs, right after a force-stop.
  * **Cause: unknown.** The logs and thread list show nothing conclusive. One suspicion was the `DEAD_OBJECT` line `mediaserver` logs at that moment, but it follows every run. Two launcher preview decoders were stuck on abandoned surfaces, retrying about a million times; each force-stop passes through the launcher, which starts its preview.
  * **What was tried**: 8 force-stopped 4K AV1 cycles with the 4-frame queue, checking `media.player` after each, were all clean, and so was about 90 more minutes of testing after the reboot. That's evidence, not proof. Normal use has none of those repeated force-stops, but nothing here shows it can't happen there.
* **Also seen**: `adbd` restarted by itself once during a 4K60 run, on a new port, while the video played on. It looked like a crash until the user confirmed the picture. A `lost` run isn't always a lost TV: check the picture and the boot reason.
* **Verification**: `flutter analyze --no-pub` on `lib/tv`, the hook files and the three test files: no issues. 137 of 137 TV tests pass. Both new mutations to the queue rule fail a test. The clean build, with no logging, plays at 1080P60 on the texture with the setting off.
* **Device notes**:
  * `dumpsys -t 6 media.player` answers in about 0.15 s when healthy, so it's a cheap check for this hang between runs.
  * `dumpsys SurfaceFlinger --latency` on the video layer works on this path and doesn't depend on mpv's counters.
  * `pgrep -f NAME` over `adb shell` matches its own shell. Use `ps` with a bracketed pattern. An earlier "leftover sampler" came from this.
* **Cleanup**: nothing of this session is running on the TV, and its test files are gone. `PiliPlus TV dev` holds the clean build with its login, with the setting off, 1080P60 and AVC first. `READ_MEDIA_VIDEO` is revoked. The user's normal app and MiXplorer weren't touched. TV patches are reverted.
* **Next** (owner: user): the pull request and M16's own release.

---

### [2026-10-31] Milestone M16: Chinese Wording
* **Status**: ✅ Done, not pushed.
* **Files Changed**: `[MODIFY]` `lib/tv/tv_video_plane.dart`, `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PROGRESS.md`.
* **Change** (the user's choice): the setting is now `4K 视频直通`. `视频平面` was a literal translation of "video plane", and `视频层` was a second name for the same thing, so both are gone from the app and the READMEs. The strings are simpler too: the subtitle says `画面由电视直接显示，不经过 GPU`, and the refusal says `当前无法播放 4K，请返回首页后重新打开视频`. Earlier entries in this file keep the old wording, as a record of what shipped in each task.
* **Not changed**: the code names (`TvVideoPlane`, the `tvVideoPlane` setting key) and "video plane" in the English engineering docs. They're for developers, and changing the key would lose the setting.
* **Verification**: analyze and all 137 TV tests pass. Wording only; not checked on the TV.

---

### [2026-10-31] Milestone M16 (Task `M16.4`): Split Into a Variant, Parameter Doc, Decode Queue Setting
* **Status**: ✅ Done locally on `variant/4k-passthrough` (renamed from `feat/tv-m16-video-plane`), not pushed. The first release needs the user's setup, in `4K_VARIANT.md`.
* **Decision** (the user): M16 gets its own branch and release instead of landing on `main`, because `main` follows upstream and publishes automatically with no TV in the loop. The recommendation had been to stay on `main` with a release check; the user chose the split.
* **Files Changed**:
  * `[NEW]` `docs/tv/4K_VARIANT.md`, `docs/tv/PLAYBACK_PARAMETERS.md`, `.github/workflows/tv-variant-release.yml`, `tool/tv_m16/`.
  * `[MODIFY]` `android/app/build.gradle.kts`, `lib/http/api.dart`, `lib/common/constants.dart`, `lib/tv/tv_video_plane.dart`, `lib/pages/setting/models/video_settings.dart`, `test/tv_video_plane_test.dart`, `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Two traps found before building it**:
  * `Update.checkUpdate` takes `releases[0]` of its repository, pre-releases included, and that code is already on users' TVs. A variant release in this repository would be offered to everyone on the normal app, so releases go to `liweichen6/PiliPlus-LemonTeaV-4K`.
  * With the same application ID, a user going back to the normal app would keep a stored 4K default on a build with no video plane, which is the path that panics `<physical-tv>`. The variant is `com.lemontea.piliplus.tv.passthrough`, `PiliPlus TV 4K`, with its own data and its own login. `-Pdev` builds stay `PiliPlus TV dev`.
* **Release flow**: nothing follows upstream by itself. Merge `main`, pass the device check, push, tag `v*-4k`. A push builds and runs the TV checks; only the tag publishes, and a red check publishes nothing. The workflow pushes the commit to the release repository first, because the updater compares the release's commit with the build's.
* **The setting is on by default here**: installing the variant is the opt-in, and with it on 4K can't reach the GPU path.
* **Parameters**: `docs/tv/PLAYBACK_PARAMETERS.md` has every option tried, with results and the method. The scripts and the logging patch moved into `tool/tv_m16/` with their private paths removed, so the runs can be repeated.
* **`视频直通解码队列`**: of everything tried, only the decode queue changed the result, so it's the one new setting: 关闭, 1, 2 or 4 帧, default 4. Only tested sizes are offered, and a stored value that isn't one of them falls back to 4, because frames held from this decoder can deadlock it. `framedrop` and `video-latency-hacks` aren't offered: the first hides drops and the second did nothing. `vo` and `hwdec` are never offered, and there's no free-form mpv box, because either would walk around failing closed.
* **Verification**:
  * Analyze: no issues. 141 of 141 TV tests pass.
  * A release build reports `com.lemontea.piliplus.tv.passthrough`, `PiliPlus TV 4K`; a `-Pdev` build still reports `com.lemontea.piliplus.tv.dev`, `PiliPlus TV dev`.
  * On `<physical-tv>`, no 4K60: both settings render and the new subtitle wraps cleanly; the queue dialog works by D-pad, and `2 帧` saved and showed in the subtitle before going back to `4 帧`. Focus starts on the first row of the dialog, as in upstream's other `SelectDialog`s.
* **Not verified**: the release workflow has never run, because it needs the push, the release repository and the token. The release build hasn't been installed on a TV. The default-on path is covered by unit tests, since the dev app has the setting stored off. Queue sizes through the setting are unit-tested; the sizes themselves were measured by overriding mpv's options in the logging build.
* **Known cost**: `PLAN.md` and `PROGRESS.md` now differ between this branch and `main`, so each merge of `main` conflicts at their ends until M16's docs reach `main`.
* **Next** (owner: user): create the release repository, and decide on pushing this branch and sending the docs to `main`.

---

### [2026-10-31] Milestone M16 (Task `M16.4`): CI-Only Builds, PiliPlus TVP
* **Status**: ✅ Done on `variant/4k-passthrough`. The workflow reaches `main` through its own pull request, from `ci/tv-variant-build`.
* **Decision** (the user): no second repository and no releases. APKs live only in the Actions run, from a real Run button, and the user accepted the one extra normal release that putting the workflow on `main` causes. This replaces the release repository, the `v*-4k` tag and `VARIANT_REPO_TOKEN` from the previous entry.
* **Label**: `PiliPlus TVP`. The application ID stays `com.lemontea.piliplus.tv.passthrough`.
* **Files Changed**:
  * `[NEW]` `.github/workflows/tv-variant-build.yml`, replacing `tv-variant-release.yml`.
  * `[MODIFY]` `android/app/build.gradle.kts`, `lib/utils/update.dart`, `lib/tv/tv_video_plane.dart`, `test/tv_video_plane_test.dart`, `.github/workflows/tv-checks.yml`, `README.md`, `README.en.md`, `docs/tv/4K_VARIANT.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
  * `[RESTORE]` `lib/http/api.dart`, `lib/common/constants.dart`, which match `main` again.
* **Update check**: off in this variant through one line in `Update.checkUpdate`, because the only releases it could find are the normal app's. A manual check shows `此版本需手动更新，请到 GitHub Actions 下载`, and the automatic one stays silent.
* **Workflow**: a run on any branch but the variant's fails at once, because the Run button defaults to `main`. The build waits for the TV checks, so a red check means no APK.
* **Verification**:
  * Analyze: no errors or warnings, and two infos on upstream lines in `update.dart`. 144 of 144 TV tests pass. Removing the hook fails its test.
  * A release build reports `com.lemontea.piliplus.tv.passthrough`, `PiliPlus TVP`.
* **Not verified**: the workflow has never run, because the Run button needs the file on `main`. The release build hasn't been installed on a TV, so neither the label nor the update message has been seen there.
* **Next**: run the first build from the Run button, and check that APK on `<physical-tv>`.

---

### [2026-11-02] Milestone M16 (Task `M16.5`): Live Rooms on the Video Plane
* **Status**: ✅ Done on `variant/4k-passthrough`. Signed-in 2K/4K live soak waits for a signed-in session.
* **Why**: the user tested a 2K live stream in a room opened directly (`vo=gpu`) and hit the kernel panic (`sys.boot.reason=watchdog`), showing that >1080p (`gdec:1`) on the GPU path is unsafe for live streams too (`M12_CRASH_DEBUG.md`, Question 5 & H5 update). In `M16.2`–`M16.4`, `TvVideoPlane.forNewPlayer` and `TvVideoPlane.refusesTexture` both exempted `isLive`, leaving directly opened >1080p live rooms on `vo=gpu` and refusing 4K videos opened from a live room.
* **Files Changed**:
  * `[MODIFY]` `lib/tv/tv_video_plane.dart`, `lib/plugin/pl_player/controller.dart`, `lib/tv/tv_player_hud.dart`, `lib/pages/live_room/controller.dart` (+1/−1), `.github/workflows/tv-checks.yml`, `tool/tv_m16/run.sh`, `test/tv_video_plane_test.dart`, `test/tv_player_hud_test.dart`.
  * `[MODIFY]` `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/4K_VARIANT.md`, `docs/tv/M12_CRASH_DEBUG.md`, `docs/tv/PLAYBACK_PARAMETERS.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Changes**:
  * `TvVideoPlane.forNewPlayer()` drops `{required bool isLive}`: live rooms opened while `4K 视频直通` is on now run on `TvVideoPlane`, and videos opened from a live room reuse that plane player instead of being refused.
  * `TvVideoPlane.refusesTexture` refuses any live stream on a player not on the plane while `4K 视频直通` is on (even with `width == null && height == null`), showing `当前无法启用视频直通，请返回首页后重新打开直播`.
  * `TvVideoPlane.capStoredQuality` clamps stored `liveQuality` and `liveQualityCellular` above `原画` (`10000`, `LiveQuality.origin.code`) back to `10000` when `4K 视频直通` is turned off (`原画` is 1080p in Bilibili's multi-tier live ladder, below `15000` `2K`).
  * `TvPlayerHud._togglePlayPause` retries a plane failure via `(widget.onRefresh ?? _pl.refreshPlayer)()` so `Select` works on live rooms (`LiveRoomController.queryLiveUrl`) as well as videos.
  * `LiveRoomController.queryLiveUrl` marks `isLoaded.value = true` via `whenComplete` on `initLiveUrl` instead of waiting for `_fetchBlockRules` (10 s timeout + 2 retries), keeping live `_PlaneSurface` mount well inside the 8 s `surfaceTimeout`.
  * `tool/tv_m16/run.sh` checks both 2K (`2560 × 1440`) and 4K (`3840 × 2160`) `SurfaceView` layers for `CLIENT` composition.
* **Verification**:
  * Analyze (`tv-checks.yml` list including `lib/pages/live_room/controller.dart`): 0 errors, 0 warnings (2 pre-existing upstream infos in `lib/utils/update.dart`).
  * Automated tests: **146 / 146** TV tests pass (`65` navigation, `31` HUD, `50` video plane).
  * `-Pdev` `armeabi-v7a` release APK built and installed over `PiliPlus TV dev` on `<physical-tv>` (~34 h uptime, warm).
* **Device checks on `<physical-tv>`** (`PiliPlus TV dev` signed out after `M13.0`, under `tool/tv_m16/run.sh` guards):
  * **Direct landscape live room (`plane` guard)**: `c2.mtk.avc.decoder` opened with `hwRender:1, gdec:0` (`Detile 45` start burst only), `DEVICE(MM)` layer at `[0, 536, 2332, 1846]` in split-screen.
  * **Direct portrait live room, split-screen → fullscreen, and Home & back (`plane` guard)**: opened with `hwRender:1, gdec:0` and `DEVICE(MM)` 9:16 pillarbox rect `[622, 224, 1710, 2160]` in split-screen and `[1312, 0, 2526, 2160]` in fullscreen; `KEYCODE_HOME` detached cleanly and resuming `MainActivity` re-attached on a new `hwRender:1, gdec:0` decoder with picture restored (`Detile 71` across both attaches).
  * **Live room → video → Back to live room (`plane` guard)**: opened a live room (`hwRender:1, gdec:0`, `DEVICE(MM)`), opened `BV1kMxM6FECM` on top of it (`1920 × 1080` via `免登录1080P`, `hwRender:1, gdec:0`, `DEVICE(MM)` `[0, 0, 3840, 2160]`, not refused), and pressed Back twice to return to the live room, which resumed on a third `hwRender:1, gdec:0` `DEVICE(MM)` decoder.
  * **Toggling `4K 视频直通` off with `直播默认画质: 4K` + `gpuguard` check**: picked `4K` (`20000`) in `直播默认画质`, turned `4K 视频直通` off, verified `直播默认画质` automatically read `原画`, and ran a 20 s live launch under `gpuguard` (`hwRender:0, gdec:0`, `Detile 0` on Flutter's texture); restored `4K 视频直通` on afterwards.
* **Not verified**:
  * Signed-in `1080p` (`原画`), `2K` (`15000`) and `4K` (`20000` / `25000`) live streams and live → `4K60` video on `<physical-tv>`, because `PiliPlus TV dev` is currently signed out (`mid=0`) and Bilibili clamps unauthenticated live streams to `qn=150` (`854 × 480` / `540 × 960`) and videos to `1080P`.
* **Cleanup**: `PiliPlus TV dev` is force-stopped with `4K 视频直通` back on (`默认画质: 1080P 60帧`, `直播默认画质: 原画`, `免登录1080P` on); temporary `/data/local/tmp/m12` and screenshot files are removed from `<physical-tv>`; `dumpsys -t 6 media.player` answered in `< 1 s`; the user's normal app wasn't touched; all 38 SDK and pub-cache patches are reverted.
* **Next** (owner: user): optional signed-in 2K/4K live check on `<physical-tv>`, and upstream `main` sync when ready.

---

### [2026-11-07] Milestone M14 (Task `M14.1`): Approach 1, Layout and Defaults Agreed
* **Status**: 🔄 In progress. The approach, the layout and both groups' defaults are agreed. The `⋮` menu's groups and two smaller points wait for the user. No code yet.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M14 rewritten, Phase 5 roadmap), `docs/tv/PROGRESS.md`.
* **Decision** (the user): approach 1, of two compared in this session.
  * **1**: change the TV pill HUD in place, with editable groups and a menu of every option.
  * **2**: M14 as planned (upstream's icon-only layout with focus labels) plus editable groups.
  * Both cost the same at run time, since a D-pad step's cost depends on how many buttons show. 2 adds looks, not features, at about twice the layout work: a rebuild of the HUD's layout, nearly all of the 87 text finders in `test/tv_player_hud_test.dart`, and a new recorded path. 1 keeps a label on every button and the key routing tested since M7; its cost is space, handled by a cap per group.
* **Agreed layout**: top left `退出全屏` and the title; top right (editable) 弹幕开关, 弹幕设置, 高能进度条, then `⋮`; a time bar with a play/pause status icon, where Select plays and pauses and Left and Right seek; bottom (editable) (上集, 下集, 选集), 画质, 字幕, 倍速, 画面, with the episode entry becoming `下个视频` (the first related video) when the video isn't in a list. The `⋮` menu groups its options by importance to a TV player and holds `编辑按钮`. Full details in `PLAN.md`.
* **From the user's review of today's HUD**:
  * The TV's 弹幕设置 dialog has five of upstream's options. Upstream's panel (`HeaderMixin.showSetDanmaku`) replaces it, which also removes the `(遥控器方向键选择)` title. Its sliders already work with the D-pad.
  * The two orange seek icons are the `⏩` / `⏪` emoji in the seek preview, drawn by Android's emoji font. They're replaced with white Material icons.
  * The time bar's `◀ ▶ 快退/快进` hint is removed.
* **Found in the code**: 高能进度条 reads `VideoDetailController.dmTrend`, which loads only with upstream's `showDmChart` setting on (default off), so the TV defaults turn it on. `下个视频` is `UgcIntroController.playRelated()`. Both are public, so neither needs an upstream edit.
* **Next** (owner: user): agree the `⋮` menu's groups and entries, the caps (4 top right, 8 bottom), and where the clock and the viewer count go. `M14.2` starts after that.

### [2026-11-07] Milestone M14 (Task `M14.1`): Second Round of Answers
* **Status**: 🔄 In progress. The `⋮` menu's groups, the label for focused icon-only buttons, and the editor's layout wait for the user. No code yet.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M14), `docs/tv/PROGRESS.md`.
* **Answers** (the user):
  * **Keys with the HUD hidden**: Select plays and pauses, Left and Right seek, and holding Select gives 3x speed, as today. The time bar adds these keys while the HUD shows; they aren't limited to it.
  * **Top left**: the title only, with the viewer count below it. No `退出全屏` button, since Back already does it.
  * **Top right**: icon only, at most 4, then the `⋮` button. No clock.
  * **Bottom**: no limit, scrolling as today, with a `显示按钮文字` option set in the editor.
  * **Split screen**: the Quick Strip becomes two icon-only buttons, 全屏 and 播放/暂停. `播控` and `返回` go; the menu key still opens the full HUD there.
  * **No remote key for danmaku.**
  * **The editor's layout and UI** need their own discussion.
* **Follow-on changes**: the caps of 4 and 8 become 4 top right and none at the bottom; `全屏播放` leaves the `⋮` menu, since the Quick Strip has 全屏.
* **Next** (owner: user): the `⋮` menu's groups, the focused-button label, then the editor's layout.

### [2026-11-07] Milestone M14 (Task `M14.1`): Done
* **Status**: ✅ Done. The button list is agreed. `M14.2` is next.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (M14, Phase 5 roadmap), `docs/tv/PROGRESS.md`.
* **Answers** (the user):
  * **The `⋮` menu**: the five groups as proposed (播放, 弹幕, 互动, 画面与声音, 其他).
  * **Icon-only buttons**: the focused one shows its name in a small label under it, drawn over the HUD so the row doesn't re-lay out.
* **Still open**: the editor's layout and UI, a discussion of its own before `M14.3`. `M14.2` doesn't need it, since it builds the actions and panels.
* **Next**: `M14.2` on its own branch, which lands by pull request and publishes a release.

### [2026-11-07] Milestone M14 (Task `M14.2`): Actions & Upstream's Panels
* **Status**: ✅ Done on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[NEW] lib/tv/tv_hud_actions.dart`, `[MODIFY] lib/tv/tv_player_hud.dart`, `lib/tv/tv_platform.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (code in `1c9cf8f12`).
* **The action table** (`tv_hud_actions.dart`, a `part` of the HUD library so it reuses the HUD's pills and option lists):
  * `TvHudActionId` holds every entry of the agreed `⋮` menu in menu order, with its group (`TvHudMenuGroup`) and whether it's pinnable. The names are the ids `M14.3` will save, so they don't change.
  * `resolveAction(id)` returns the buttons an entry stands for now: none when it isn't available (so it's hidden), one for most entries, three for the episode entry in a list. Each button has a key, `TvHudAction.keyOf(buttonId)`, for tests.
  * Upstream's panels: 弹幕设置 is `HeaderMixin.showSetDanmaku`, mixed into the HUD's state; 画质, 音质, 解码格式, 弹幕列表, 完整设置 and 字幕设置 are `HeaderControlState`'s, through `headerCtrKey`. They hide while the header isn't mounted, for offline files where upstream does, and in picture-in-picture. While a panel is open the HUD is hidden; when the panel's route is popped, focus goes back to the player as after the TV's own lists.
  * TV lists over public APIs: 字幕 (the tracks, then upstream's 字幕设置), 翻译 (`setLanguage`, which reloads the streams; shown when the video offers other languages), 倍速, 画面比例, 播放顺序 and 超分辨率 (animation only). Live quality keeps the TV list.
  * 分段信息 opens upstream's chapter panel (`ViewPointsPage`) as upstream's player does in fullscreen: Select on a chapter jumps to it, and its switch shows or hides the marks on the bar. Shown under upstream's condition (its `showViewPoints` setting on and the video has chapters).
  * The episode entry: 上集 / 下集 / 选集 in a list, `下个视频` (`UgcIntroController.playRelated()`) outside one, nothing for a PGC without a list, an offline file or a live room.
  * 高能进度条 shows once the trend data has loaded and switches `showDmTrendChart`; `SettingBoxKey.showDmChart: true` joins the TV defaults so the data loads. Drawing the chart is `M14.3`.
  * 播放器音量, 定时关闭 and 播放信息 open upstream's dialogs; 重载视频 reloads the video, or refreshes a live room.
  * 编辑按钮 is in the table but never available until `M14.3` builds the editor.
* **The HUD now**: the bottom row is still the old one (play/pause, 全屏播放, then the actions), drawn from the table with 字幕 added, until `M14.3` rebuilds the layout. The TV's own danmaku dialog and its `(遥控器方向键选择)` title are gone, and so is its video-quality list. Actions with no button yet (高能进度条, 弹幕列表, 音质 and the rest) are reachable once `M14.3` adds the `⋮` menu.
* **Verification**:
  * TV analyze clean (the CI file list); `test/tv_navigation_test.dart`, `test/tv_player_hud_test.dart` and `test/tv_paths_test.dart`: 183 tests pass, SDK patches applied.
  * 32 new tests in `test/tv_player_hud_test.dart`: one per action (when it's available and what it does), the table's order, the new TV default, and two D-pad tests in the recorded-path scene: 弹幕设置 opens upstream's real panel with focus on its first slider, Down stays inside it, and Back returns focus to the Quick Strip; 画质 does the same through a recorded stand-in for `showSetVideoQa` that opens the same kind of route. The 画质 and old danmaku-dialog tests are replaced; the finders this task touched use keys.
  * No device run: none was needed for the done bar, and `M14.4` has the device pass.
* **Added during the task** (the user): upstream's AI 翻译 and 分段信息 buttons, in the 播放 group as 翻译 and 分段信息. They aren't in the HUD's bottom row; they're reachable once `M14.3` adds the `⋮` menu.
* **Next**: the editor's layout (owner: user), then `M14.3`.

### [2026-11-07] Fix: the D-pad couldn't reach the soft keyboard on `<physical-tv>`
* **Status**: ✅ Fixed on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[MODIFY] android/app/src/main/kotlin/com/example/piliplus/TvBridge.kt`, `docs/tv/PROGRESS.md`.
* **Symptom** (reported by the user): with Gboard open over a text field (Search), the D-pad moved the app's focus behind the keyboard instead of moving between its keys; the first key took focus off the field and closed the keyboard. `<vm-tv>` worked.
* **Cause**: `<physical-tv>` sets `config_preventImeStartupUnlessTextEditor` to `true` (a vendor overlay; `false` on `<vm-tv>`). Android then refuses to start a keyboard session for a focused view that doesn't report itself as a text editor (`InputMethodManagerService.shouldPreventImeStartupLocked`: the start-input returns `NO_EDITOR` and the keyboard service is unbound), and Flutter's `FlutterView` doesn't override `onCheckIsTextEditor()`. The explicit show still draws Gboard, but the app's input-method client is never bound (`mBindSequence=-1`, `Ignoring onBind: cur seq=-1`), so Android can't hand the remote's keys to the keyboard first and they go to the app. Found with `dumpsys input_method` (the TV's start-input history had no entries from this app, only Gboard's `SESSION_CREATED_BY_IME`) and by reading the TV's `framework.jar` and `services.jar`.
* **Fix**: while the keyboard is open, `TvBridge.showSoftKeyboard` gives Android focus to a 1 x 1 proxy view that reports itself as a text editor and passes everything else to the Flutter view: the input connection, Flutter's own input-method calls (`checkInputConnectionProxy`) and any key the keyboard doesn't take. `hideSoftKeyboard` puts focus back on the Flutter view. Nothing changes in Dart.
* **Verification** (2026-11-07, `-Pdev` builds, Search field only, nothing submitted): on `<physical-tv>` the client binds through the proxy, Right and Down move inside Gboard, Select types into the Flutter field, Back closes the keyboard and the D-pad moves the app's focus again, and a second open works the same; on `<vm-tv>` the same, as before the fix. Dart is unchanged, so the TV checks cover the rest.

### [2026-11-07] Milestone M14 (Task `M14.3`): Layout, Editable Groups & Editor
* **Status**: ✅ Done on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[NEW] lib/tv/tv_hud_groups.dart`, `lib/tv/tv_hud_menu.dart`; `[MODIFY] lib/tv/tv_player_hud.dart`, `lib/tv/tv_hud_actions.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The editor's design** (proposed and agreed with the user before any editor code; recorded in PLAN.md, M14, Editor): a panel over the HUD with `[显示按钮文字] [恢复默认] [完成]` and the rows 右上角 n/4 (with the fixed `⋮`), 底部 and 未固定 (grouped as in the menu). Pick up and carry: Select picks a button up, Left and Right move it along its row, Up and Down move it to the end of the row above or below (into 未固定 unpins it; a full 右上角 refuses it with a toast), and Select or Back puts it down. Every change saves at once; Back or `完成` closes it; `恢复默认` asks `恢复默认按钮？` first, with focus on `取消`.
* **The layout** (`tv_player_hud.dart`):
  * Top bar: the title with `N人正在看` under it in a smaller font; the top-right group, icon-only, then `⋮`. No clock, and no `退出全屏` / `关闭面板` button.
  * The time bar is the HUD's first focus (the first bottom button in a live room). It has the play/pause status icon, the position, the bar and the duration. Select plays and pauses, holding it gives 3x and Left and Right seek, through the same handlers as with the HUD hidden; those keys are unchanged. The `◀ ▶ 快退/快进` hint and the play/pause and `全屏播放` pills are gone. The icon shows the action, as upstream's bar button does: pause while playing.
  * 高能进度条: upstream's `buildDmChart` over the bar, in its own `_TvDmChart` behind a `RepaintBoundary` and outside the bar's position `Obx`.
  * Seek preview: white Material `fast_forward_rounded` / `fast_rewind_rounded` in place of the emoji.
  * Quick Strip: icon-only 全屏 and 播放/暂停 (showing the current state), both with Hold-Select 3x as before. `播控` and `返回` are gone; the menu key opens the HUD.
  * Icon-only buttons (the top right, the Quick Strip, and the bottom row with `显示按钮文字` off) draw their name under them through an `OverlayPortal` while focused. Pills now keep their size when focused (the padding gives back the wider border's pixel), so neither the label nor the focus ring moves the row.
* **The groups** (`tv_hud_groups.dart`): `TvHudGroups` holds both lists and `显示按钮文字`, saved in the settings box under the TV-only keys `tvHudTopRight`, `tvHudBottom` and `tvHudShowLabels` and read each time the HUD opens. Ids that are unknown, not pinnable or already pinned are skipped, and the top right keeps its first 4. A missing list falls back to the agreed default; a saved empty list stays empty. The groups are an `Rx`, so a group's `Obx` always has something to listen to (a bottom row of 倍速 alone reads no other `Rx` and made GetX throw).
* **The `⋮` menu and the editor** (`tv_hud_menu.dart`): both open as dialog routes over the HUD, which stays visible behind them with its auto-hide paused. The menu is a panel on the right with every available entry under its group header, 翻译 and 分段信息 included; choosing an entry closes the menu and runs it, and focus returns to `⋮` once the dialog's route has finished closing (before that, the route below restores its own last focus). 编辑按钮 now opens the editor. The editor and its confirmation ask for their first focus explicitly, because the engine's first-focus pick skips buttons in a scroll view that hasn't laid out yet.
* **Verification**:
  * TV analyze is clean over the CI file list. `test/tv_navigation_test.dart`, `test/tv_player_hud_test.dart` and `test/tv_paths_test.dart`: 191 tests pass, with the SDK patches applied. `flutter pub get` was needed first, because upstream's sync bumped `nativeapi`.
  * The tests that relied on the old layout were moved to keys: the time bar, the Quick Strip, the seek preview and its icons, and the top bar (the R19 clock test became the top-bar layout test). New tests: the saved lists (unknown, unpinnable and repeated ids, the cap, empty lists, the defaults); both groups drawn from saved lists with `⋮` last; `显示按钮文字` off with the focus label and a row that doesn't move; the time bar's keys and the chart; the `⋮` menu (groups in order, 翻译 and 分段信息, auto-hide paused, focus back on `⋮`); the editor's carry moves, the top-right cap, Back while carrying and a restart; and `显示按钮文字` and `恢复默认` (取消 first) across a restart.
  * Recorded HUD paths, updated: the split view's Quick Strip; the default layout (menu key → time bar → bottom row → top right → `⋮` menu → Back → Back); and a custom layout (labels off, 点赞 and 收藏 pinned top right). The 弹幕设置 and 画质 D-pad tests now reach their buttons from the time bar.
  * The test settings box is in memory now: the HUD saves from inside widget tests, whose fake clock never lets a file write finish, and a stuck write stalled the next test's set-up.
  * No device run. `M14.4` has the device pass (`<vm-tv>` at both UI scales and text scale 1.6, and upstream's danmaku panel on `<physical-tv>`).
* **Next**: `M14.4`. Some of its tests were done here (saving, unknown ids, the cap, `显示按钮文字`, `恢复默认`, the keys with the HUD hidden, the default and custom recorded paths); the rest of the label-text finders and the device pass remain.

### [2026-11-07] Milestone M14 (Task `M14.3`): Changes After the First Device Try
* **Status**: ✅ Done on the `M14.3` branch. That pull request was merged (released in `v2.2.0.2-fork.5998`) before these commits were pushed, so they land by a pull request of their own. Merging it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_player_hud.dart`, `lib/tv/tv_hud_groups.dart`, `lib/tv/tv_hud_menu.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Device try**: a `-Pdev` build of the branch (`android-arm` and `android-arm64`) was installed over `PiliPlus TV dev` on `<physical-tv>` and `<vm-tv>`, and the user tried the HUD and the editor. On `<vm-tv>` the dev app was missing again after an emulator restart (as in M13.0b), and `install -r` brought it back. Afterwards the emulator was synced and stopped, and adb was disconnected from the TV.
* **The user's requests**, each built as asked:
  * **`按钮在时间条上方`**: a new editor option (key `tvHudButtonsAboveBar`, default off) that puts the bottom row above the time bar. The time bar stays the first focus. `恢复默认` turns it off. The editor's controls now wrap under its title, so four of them fit at text scale 1.6.
  * **The top right in rows**: up to 3 rows of 6 icon-only buttons, aligned right. `⋮` takes the first row's last place, so the group's cap went from 4 to 17. The episode entry stands for up to three buttons, so a full group can spill into a fourth row.
  * **The title**: up to 3 lines, with `…` only when 3 can't hold it.
* **Verification**: TV analyze clean over the CI file list; 194 TV tests pass. New or changed tests: the cap of 17 in the saved lists and in the editor (an 18th is refused); the rows (five buttons and `⋮` in the first, right edges aligned); `按钮在时间条上方` from the settings box and from the editor, with Up and Down between the buttons and the bar; a long title on exactly 3 lines with an ellipsis, and a short one on 1. No device run after these changes.

### [2026-11-07] Milestone M15: Task `M15.2` Added
* **Status**: ⏳ Planned. No code.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M15), `docs/tv/PROGRESS.md`.
* **The request** (the user): a SuperChat can't be closed with the remote. On a phone it's swiped away; on the TV it stays until it expires.
* **Found in upstream's code**:
  * SuperChats exist only in live rooms; normal videos don't have them.
  * In fullscreen with `全屏 SuperChat` on, the card is `LiveRoomController.fsSC`. It shows for up to 10 s, and its only close control is a touch `×`.
  * In split view, the chat and the SuperChat list are two pages of a `PageView`.
* **Next**: settled with the rest of the live HUD in `M15.1`, after M14.

### [2026-11-07] Fix: the TV defaults came back only after a cold start, following a settings reset
* **Status**: ✅ Fixed on the `M14.4` branch; lands with its pull request. Merging it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_platform.dart`, `test/tv_navigation_test.dart`, `docs/tv/PROGRESS.md` (`29aabcee6`).
* **Asked by the user**: whether upstream's 关于 → 重置所有设置 (`重置可导出的设置`, which keeps the login, and `重置所有数据`) loses the TV defaults, and whether a reset should restore the TV defaults or reset everything and then apply them again.
* **Found**: both options clear the `setting` box and don't restart the app. `TvPlatform` only seeds missing TV defaults at a cold start, so until then the running app read upstream's defaults: 8K for `defaultVideoQa` (the TV default is 1080P 60帧, because 4K freezes or panics `<physical-tv>`), `showDmChart` off, `autoUpdate` on, the system theme. Upstream's getters for `horizontalScreen` and `fullScreenMode` also write a phone or tablet value the first time they read a missing key, and the launch seed never overwrites a key that's set, so those two were lost for good.
* **Fix** (reset everything, then apply the TV defaults again at once): `TvPlatform.watchForResets` watches the setting box. Hive's `clear()` sends a delete event for every key, so as soon as a TV default is deleted, the missing TV defaults are filled in, before upstream's getters can write their own. Hive marks a key as present as soon as a write starts, so an import (`导入设置` clears the box, then writes its map) keeps its own values, and only the TV defaults it lacks come back. No upstream file changed.
* **Verification**: two new tests (a reset puts every TV default back, and deleting another key does nothing; an import keeps its values and gets only the missing TV defaults). TV analyze clean; all TV tests pass.

### [2026-11-07] TV: Back on the Home Tab Asks First; 重启应用 in 关于
* **Status**: ✅ Done on the `M14.4` branch; lands with its pull request. Merging it publishes a release.
* **Files Changed**: `[NEW] lib/tv/tv_app_exit.dart`; `[MODIFY] android/app/src/main/kotlin/com/example/piliplus/TvBridge.kt`, `lib/pages/main/view.dart` (one-line hook), `lib/pages/about/view.dart` (one-line hook), `test/tv_navigation_test.dart`, `docs/tv/PROGRESS.md` (`7ac31f326`).
* **The request** (the user): the TV app had no way to exit or restart. Upstream's Back on the home tab only shows the launcher (`AndroidHelper.back()`), the process keeps running, Android TV has no recents screen to close it from, and some settings say `重启生效`. The user chose: Back on the home tab opens `返回桌面` / `退出应用`, and `重启应用` goes into 设置 → 关于.
* **Built**:
  * `TvAppExit.handleHomeBack()`, called first in upstream's `_onBack` (`lib/pages/main/view.dart`). Off a TV it returns `false` and upstream's Back runs. On a TV it opens `退出 PiliPlus？` (`返回桌面时应用继续在后台运行`) with focus on `返回桌面`, so a stray Back does no harm; Back closes it, and a second Back while it's open doesn't stack another.
  * `TvAppExit.restartTile`, the last row of 关于 on a TV (`if (TvPlatform.isTv)` in `lib/pages/about/view.dart`). It asks `重启应用？` with focus on `取消`.
  * `TvBridge`: `goHome` (upstream's HOME intent), `exitApp` (`finishAndRemoveTask()`, then the process ends) and `restartApp` (the launch activity in a new task via `Intent.makeRestartActivityTask`, and the process ends at once, so Android starts it in a fresh process).
* **Verification**: four new tests (off a TV upstream's Back runs; the dialog with focus on `返回桌面`, no second dialog, `goHome`; Back closes it, `退出应用`, and the dialog closing if Android can't end the app; `重启应用` asks with focus on `取消`, then `restartApp`). On `<vm-tv>`: `返回桌面` shows the launcher with the same process alive, and opening the app resumes it; `退出应用` ends the process and leaves no task in recents; `重启应用` comes back on the home page in a new process, with 界面缩放 applied.

### [2026-11-07] Milestone M14 (Task `M14.4`): Tests and the `<vm-tv>` Pass
* **Status**: 🔄 In progress. The tests and the `<vm-tv>` pass are done; upstream's danmaku panel with the D-pad on `<physical-tv>` is left, so M14 stays open.
* **Files Changed**: `[MODIFY] lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` (`8dcbc71eb`, `f2124e218`).
* **Tests** (`8dcbc71eb`): the TV option lists (倍速, 画面比例, 选集, 字幕, 翻译, 播放顺序, 超分辨率) got `TvPlayerHud.optionListKey` and `optionItemKey(i)`. The tests now find HUD buttons by `TvHudAction.keyOf` and option rows by index, check focus by key (the `_pill` / `_pillHasPrimaryFocus` label helpers are gone), and check label text only under the button's or row's key. The speed, fit and episode tests now also check the row that starts focused. 37 text finders stay on purpose: absence checks (`播控`, `退出全屏`, `⏩`), upstream's own panels (`智能云屏蔽`, the chapter list), the stand-in routes (`showSetVideoQa 0`), the test app's `GoToPlayer` button and upstream's toast. The rest of M14.4's test list was done in `M14.3`.
* **`<vm-tv>` pass** (1080p, headless, `-Pdev` arm64 build, `开启硬解` off for the run and back on afterwards). `PiliPlus TV dev` there was signed out (`点击登录`), so nothing reached an account and `无痕模式` wasn't needed.
  * At `界面缩放` 1.0 with font size 1.2 (the TV default) and 1.6, and at 0.8 with 1.6: the HUD opens on the time bar; Select pauses and the status icon follows; Down, Right and Up walk the bottom row, the time bar and the top right, with focus labels; `选集` opens on the current part and Back closes it; the `⋮` menu lists its groups and returns focus to `⋮`; upstream's 弹幕设置 opens from the top right with focus on its first slider, Down and Right stay inside it, and Back closes it; the editor carries 倍速 from 底部 to 右上角 (4/17), turns off `显示按钮文字` and turns on `按钮在时间条上方`, and the HUD redraws when it closes; `恢复默认` asks with focus on `取消`, then resets both groups and both options. Nothing in the HUD, the menu or the editor was clipped or unreachable at 1.6, and the editor's controls fit on one row.
  * After the app was reinstalled (a restart), the edited groups and both options were still there.
  * With the HUD hidden: Left shows the white `fast_rewind_rounded` preview and seeks back; Select plays and pauses. Hold-Select (3x) couldn't be checked: `adb` sends no key repeats, and a held `KEY_SELECT` from the emulator console registered as a short press. The tests cover it, as before.
  * **Found and fixed** (`f2124e218`): with `按钮在时间条上方` on and `显示按钮文字` off, the focus label was drawn under the button, over the time bar's position. It's now drawn above the button in that layout. New test: the label sits above the button and clear of the time bar.
  * **Noted, not M14**: at font size 1.6 the home page's video cards cut their title's second line (upstream's card layout).
  * The emulator stalled once after a reinstall: its graphics services ran at 100% and both the launcher and the app hit input ANRs (`Application does not have a focused window`). It was synced, stopped and started again, and the pass ran through after that. As in M13.0b, this looks like the emulator's software GPU, not the app.
  * Afterwards 界面缩放 is back at 1.00, the font size at 1.20, `开启硬解` on, the HUD at its default layout, the files the run put on the emulator are deleted, and the emulator is synced and stopped.
* **Verification**: TV analyze clean over the CI file list (plus `lib/pages/main/view.dart` and `lib/pages/about/view.dart`); 201 TV tests pass, SDK patches applied.
* **Next**: upstream's 弹幕设置 panel with the D-pad on `<physical-tv>` (the user's go-ahead and the TV's address needed); then M14 closes if its "Done when" holds.

### [2026-11-07] Milestone M14 (Task `M14.4`): Done; M14 Closed
* **Status**: ✅ Done. M14 is closed: its "Done when" holds (every agreed action works with the D-pad, pinned or from the menu; the menus open upstream's panels with focus inside; the groups and both editor options survive a restart; the keys with the HUD hidden and on the time bar; the Quick Strip as agreed). Lands with the `M14.4` pull request, and merging it publishes a release.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M14), `docs/tv/PROGRESS.md`.
* **`<physical-tv>` pass** (`-Pdev` `android-arm` build installed over `PiliPlus TV dev`, which is signed in; the user's go-ahead and the TV's address given in chat): `无痕模式` turned on (`仅本次`) before playing and off afterwards. In a video in fullscreen at 1080P+, the HUD opened on the time bar; Up reached the top right and `⋮` (focus label `更多`); the `⋮` menu opened on `画质`, and Down reached `弹幕设置` under `弹幕`. Upstream's 弹幕设置 opened with focus on its first slider (`智能云屏蔽`); Down moved through the `按类型屏蔽` chips and the sliders, with the panel scrolling to keep focus in view; Right and Left moved `显示区域` from 50% to 60% and back; Back closed the panel to the player. Back then left fullscreen to split view, with the two-button Quick Strip, and Back again left the page.
* **Afterwards**: no setting changed on the TV (the danmaku area is back at 50%), `无痕模式` is off, the TV is asleep (`mWakefulness=Asleep`), and adb is disconnected and stopped.
* **Next**: M15 (live HUD), once the user picks it up.

### [2026-11-08] TV: SponsorBlock Segments and Chapters on the Time Bar, 片段信息, and Select on 上次看到第XP
* **Status**: ✅ Done on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_player_hud.dart`, `lib/tv/tv_hud_actions.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md` (M14, `⋮` menu), `docs/tv/PROGRESS.md` (`f8a9a08f5`).
* **Asked by the user**: whether SponsorBlock segments show on the timeline, and how skipping works on the TV. Upstream's skip modes per category: 总是跳过 and 跳过一次 skip on their own; 手动跳过 shows a `跳过: 片头` card at the player's bottom left for about 4 s, which a tap or Enter answers; 仅显示 only marks the bar and lists the segment under 片段信息. The user kept the TV's existing behavior for 手动跳过: Select with the HUD hidden in fullscreen skips while the card shows (`onSkipSegment` before play and pause). They asked for two more things, built here:
* **Built**:
  * **The time bar draws the segments and the chapters**, with upstream's own bars and under upstream's conditions: SponsorBlock's segments (and Bilibili's own PGC 片头 / 片尾, which upstream's `跳过一次` default turns on) in their category colors, 2 px under the bar (`SegmentProgressBar`, when blocking is on and the video's segments loaded); the uploader's chapters (分段信息) as a strip with their titles just over the bar, with dividers across it (`ViewPointSegmentProgressBar`, while `showViewPoints` and the chapter switch are on). Each is its own widget behind a `RepaintBoundary`, like the 高能进度条 chart, so the bar's position updates don't repaint them. Before this, only upstream's thin bottom bar showed segments, and only while the HUD was hidden.
  * **片段信息 in the `⋮` menu** (`TvHudActionId.segments`), in the 播放 group after 分段信息, and pinnable. It opens upstream's `showSBDetail`, the list of every segment (仅显示 ones too) with its skip or jump button, under upstream's condition for its header button (blocking on and segments loaded); hidden offline and in picture-in-picture. Until now 片段信息 was only in upstream's header, which the TV doesn't show.
  * **Select opens `上次看到第XP，点击跳转`** with the HUD hidden. That card shares upstream's prompt list with the 手动跳过 card, but upstream opens it only by touch, and `onSkipSegment` leaves it alone. Select now answers the oldest prompt either way: a segment skips (upstream's `onSkipSegment`, unchanged), a part number plays that part (`onChangeEpisode`, toast `已跳至第XP`); with no prompt, Select plays and pauses as before.
* **Verification**:
  * TV analyze clean over the CI file list; 206 TV tests pass. New tests: 片段信息's availability (blocking off, no segments, offline, picture-in-picture) and that it opens upstream's list with the HUD hidden; its place in the `⋮` menu after 分段信息, opened with the D-pad; Select skipping a 手动跳过 prompt instead of pausing; Select opening 上次看到第3P, then playing and pausing once the prompt is gone; the segments under the bar and the chapters over it, each hidden under upstream's conditions. The two editor tests that pinned every entry now take the first 17, since there are 25 pinnable entries.
  * `<vm-tv>` (headless, signed out, `开启硬解` off and `空降助手` on for the runs, both back afterwards): an older free 番剧 episode with no segment data showed an unchanged time bar and no 片段信息 in the menu. On `BV1uyMG6gE3W` (the user's suggestion; 16:02, three SponsorBlock segments: 音乐:非音乐部分 at 03:32 and two 无偿/自我推广 at 06:21 and 14:11), the time bar showed one orange and two yellow marks under it, at the same places as upstream's thin bottom bar; the `⋮` menu listed 片段信息 after 下个视频, and it opened upstream's list with focus on the first segment; Down and Right reached the second segment's skip button, and Select skipped it (`已跳过推广片段`, playback resumed at 06:46, the played part ending at that mark). The video has no chapters, so the chapter strip and 上次看到第XP (which needs a signed-in watch history) are covered by their tests only.
  * `<physical-tv>` (`-Pdev` `android-arm` build over `PiliPlus TV dev`, signed in, `无痕模式` on (`仅本次`) and `空降助手` on for the run, both off afterwards; the TV slept and adb disconnected at the end): `BV1uyMG6gE3W` showed the same three marks under the time bar, with the user's own layout (buttons above the bar, labels off, three top-right rows). 片段信息 was in the `⋮` menu after 下个视频; it opened upstream's list with focus on the first segment, and the second segment's skip button skipped it (`已跳过推广片段`, resumed at 06:45). Along the way one Select landed on 收藏 by mistake and opened upstream's 添加到收藏夹 sheet; it was closed with Back, nothing ticked. Selecting a row in 片段信息 (rather than its skip button) opens upstream's vote dialog, so only the skip buttons were pressed.

### [2026-11-08] Milestone M15 (Task `M15.1`): Button List & Tasks Agreed
* **Status**: ✅ Done. No code. `M15.2` and `M15.3` are next.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M14's live-room note, M15 rewritten), `docs/tv/PROGRESS.md`.
* **Found** (the live HUD as M14 left it): a live room resolves 画质 (the TV's live list), 画面比例, 弹幕开关, 弹幕设置, 播放器音量, 定时关闭, 重载视频, 播放信息 and 编辑按钮. The HUD is handed `onSendDanmaku` but never uses it, so fullscreen can't send danmaku. With the HUD hidden, Left and Right do nothing in a live room. The shared video defaults leave a live room with two buttons in each group. Upstream's only private live picker is `_showLiveStreamDialog` (切换路线), over public `LiveRoomController` fields and `initLiveUrl`.
* **Proposed and agreed** (the user, 2026-11-08; recorded in PLAN.md, M15):
  * The live `⋮` menu: 画质, 切换路线 (new), 画面比例; 弹幕开关, 弹幕设置, 发弹幕 (new), 屏蔽词 (new), 醒目留言 (new); 播放器音量, 定时关闭; 刷新 (重载视频's live label), 播放信息, 编辑按钮. Left out: 点赞, 仅播放音频, 画中画, 后台播放, 置顶, 完整设置.
  * The title line: the streamer's name and the viewer count under the room title.
  * Live rooms keep their own saved lists (`tvHudLiveTopRight`, `tvHudLiveBottom`); `显示按钮文字` is shared; the editor in a live room edits the live lists and hides `按钮在时间条上方`.
  * Live defaults: top right 弹幕开关, 弹幕设置; bottom 刷新, 画质, 切换路线, 画面比例.
  * 切换路线 as one TV option list grouped by `协议 · 格式`, saving `SettingBoxKey.liveStream` as upstream does.
  * `M15.2`: Back closes a fullscreen SuperChat card while the HUD is hidden (Back unchanged otherwise); no minimizing; in split view a third Quick Strip button and the 醒目留言 entry switch between the chat and the SuperChat list.
* **Changed by the user**: 发弹幕 is not in the live top-right default (proposed: 弹幕开关, 弹幕设置, 发弹幕); the live quality list gets no mark on the rows above 1080p (proposed: a warning such as `可能导致电视关机`).
* **New tasks**: `M15.3` (live entries and groups) and `M15.4` (tests, device pass and docs). `M15.2` is renamed "Close a SuperChat", since minimizing is out.
* **Next**: `M15.2` and `M15.3`, each on its own branch; both touch the HUD files, so one after the other.

### [2026-11-08] Milestone M15 (Task `M15.3`): Live Entries & Groups
* **Status**: ✅ Done on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_hud_actions.dart`, `lib/tv/tv_hud_groups.dart`, `lib/tv/tv_hud_menu.dart`, `lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Built** (as agreed in `M15.1`):
  * **Scopes**: every `TvHudActionId` has a `TvHudScope` (both, video or live). `resolveAction` gives nothing outside an entry's scope, the saved lists skip ids of the other kind, and the editor's `未固定` row only offers entries of its kind. The video-only entries were already hidden in live rooms by their own checks; the scope makes it one rule.
  * **New live entries**, pinnable: 切换路线 (播放), 发弹幕, 屏蔽词 and 醒目留言 (弹幕).
    * 切换路线: a TV option list over `LiveRoomController`'s public `stream` and indices, with `协议 · 格式` header rows (not focusable) and one row per codec and host (`avc (原画) · cn-….bilivideo.com`), focus starting on the current route. Choosing another calls `initLiveUrl(...)` and saves `SettingBoxKey.liveStream`, as upstream's `_showLiveStreamDialog` does; the current one changes nothing. Hidden until the room's URLs have loaded (`stream` is `late`).
    * 发弹幕: hides the HUD and calls the `onSendDanmaku` the HUD was already given (upstream's `PublishRoute` send sheet); focus comes back when it closes. Upstream's own not-signed-in toast applies.
    * 屏蔽词: upstream's `/liveDmBlockPage` (through `TvHudUpstream.openLiveDmBlock`), or the toast `账号未登录` when signed out. Upstream also lets debug builds through; the TV doesn't.
    * 醒目留言: in split view with SuperChat on, switches upstream's chat `PageView` to the SuperChat list (`醒目留言 (n)`) and back (`返回聊天`, shown active). Hidden in fullscreen, where the chat area is hidden too. The Quick Strip button and Back are `M15.2`.
  * **刷新**: 重载视频's label and editor name in a live room (`TvHudActionId.titleFor`).
  * **Title line**: under the room title, the streamer, upstream's viewer text (`N人看过`) and `高能观众(n)`, each once it has loaded, on one line.
  * **Live groups**: `TvHudGroups` has a `live` flag. A live room reads and saves `tvHudLiveTopRight` and `tvHudLiveBottom`, with the defaults top right 弹幕开关, 弹幕设置 and bottom 刷新, 画质, 切换路线, 画面比例; `显示按钮文字` is shared. A live room's groups never write `按钮在时间条上方`, and the editor there hides it; its `恢复默认` resets the live lists and says so.
  * **Long labels in lists**: a pill with an alignment (the option lists and the `⋮` menu rows, which have a bounded width) now ends a label that doesn't fit in `…`, instead of overflowing. 切换路线's hosts overflowed at a large text scale.
* **Tests** (`test/tv_player_hud_test.dart`, a `FakeLiveRoomController` and `TvPlayerHud.debugLiveRoom` for it): the scopes and the live entry list; no live entry in a video and no video entry in a live room; 切换路线's rows, headers, first focus, D-pad over the headers, choosing a route and the saved `liveStream`; hidden before the URLs load, and the current route changing nothing; 发弹幕; 屏蔽词 signed in and out; 醒目留言 switching the page and back, hidden in fullscreen and with SuperChat off; the title line; the live lists' parsing and saving; the live HUD's default groups and first focus with the video lists untouched; the editor in a live room (no `按钮在时间条上方`, live entries only, 刷新, carrying 发弹幕 into 底部 saves the live list only, `恢复默认`). The two tests that counted every pinnable entry now count a video's. The test set-up also clears `按钮在时间条上方`, the live lists and `liveStream`.
* **Verification**: TV analyze clean over the CI file list; 217 TV tests pass, with the SDK patches applied. No device run: `M15.4` has the device pass.
* **Next**: `M15.2` (closing a SuperChat), then `M15.4`.

### [2026-11-08] Milestone M15 (Task `M15.2`): Close a SuperChat, Built
* **Status**: 🔄 Built on its own branch; lands by pull request, and merging it publishes a release. The "Done when" still needs the user's try in a live room on `<physical-tv>`.
* **Files Changed**: `[MODIFY] lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Built** (as agreed in `M15.1`):
  * **Back closes a fullscreen card**: with the HUD hidden in a fullscreen live room and a SuperChat card on screen (`LiveRoomController.fsSC`), Back sets `fsSC` to `null`, as upstream's touch `×` does, and the player stays in fullscreen. Escape does the same, as on a keyboard. With no card, with the HUD shown, in split view and in videos, the keys are left alone.
  * **Why a key, not the `PopScope`**: Flutter calls every pop entry of the route when a Back is refused, and upstream's live page has its own (`PlPlayerController.onPopInvokedWithResult`), which leaves fullscreen. So the HUD takes the Back key itself before Android turns it into a pop. The press that closed a card also swallows its repeats and its release, so a held Back doesn't leave fullscreen afterwards.
  * **Quick Strip**: in split view with SuperChat on, a third icon-only button after 全屏 and 播放/暂停. It's the 醒目留言 entry from `M15.3`: `醒目留言 (n)` switches the chat area to the SuperChat list, and `返回聊天` (shown active) switches back. Not shown with SuperChat off, in videos, or before the chat area's `PageView` is attached.
* **Found while building** (unchanged): with the HUD shown in fullscreen, one Back hides the HUD and, through upstream's pop entry, also leaves fullscreen on the same press, in videos and live rooms alike. `M15.1`'s note "the first Back still closes the HUD" is true, but it isn't the only thing that press does. Not changed here.
* **Tests**: Back and Escape close a card with the HUD hidden and stay in fullscreen, and are not handled with no card; a held Back's repeats and release are swallowed, and the next press is a plain Back; Back leaves a card alone with the HUD shown, in split view and in a video; the Quick Strip's 醒目留言 button, reached with Right, switches the page and back; no button with SuperChat off or in a video. Back is sent as a key here, since that's how a remote's Back reaches the HUD.
* **Verification**: TV analyze clean over the CI file list; 222 TV tests pass, with the SDK patches applied. No device run yet. To check on `<physical-tv>`: that a Back key the HUD handles doesn't also reach Android as a Back (it shouldn't; the embedding only passes on unhandled keys), and that the card closes at once. A SuperChat only comes when someone pays for one, so this needs a busy room and some waiting.
* **Next**: the user's try on `<physical-tv>` (their go-ahead and the TV's address needed), then `M15.4`.

### [2026-11-08] Milestone M15 (Task `M15.2`): Done
* **Status**: ✅ Done. Merged to `main` (the release build runs from there).
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M15), `docs/tv/PROGRESS.md`.
* **Device try** (`<physical-tv>`): a `-Pdev` `android-arm` build of the branch (`a4f6ba937`) was installed over `PiliPlus TV dev` with the user's go-ahead and the TV's address given in chat; nothing else was run on the TV. The user tried it in a live room and reported it works, so the "Done when" holds. Afterwards adb was disconnected and its server stopped.
* **Next**: `M15.4` (the recorded D-pad path for the live HUD, the `<vm-tv>` and `<physical-tv>` passes, docs).

### [2026-11-08] Milestone M15 (Task `M15.4`): Tests, Device Pass & Docs; M15 Closed
* **Status**: ✅ Done. M15 is closed: every agreed live entry works with the D-pad, pinned or from the menu (发弹幕 and 屏蔽词 by their tests only), the live groups are saved apart from the video ones (tests), 切换路线 switches and remembers the route, and `M15.2`'s "Done when" holds. Lands by pull request; it changes a test file, so merging publishes a release.
* **Files Changed**: `[MODIFY] test/tv_player_hud_test.dart`, `docs/tv/PLAN.md` (Phase 5 roadmap, M15), `docs/tv/PROGRESS.md` (`3510c3ec5`).
* **Recorded path** (`3510c3ec5`): a live room in split view on the TV's logical screen: the Quick Strip (全屏, 暂停, `醒目留言 (1)` and back), the menu key opening the HUD on 刷新, Right along 画质, 切换路线 and 画面, Up to 弹幕开关, on to 弹幕设置 and `⋮`, the `⋮` menu (画质, Down to 切换路线), Back to `⋮`, Down to the bottom row, and Back to 全屏. 223 TV tests pass; TV analyze is clean over the CI file list.
* **`<vm-tv>` pass** (`-Pdev` arm64 build of `main`'s app code, headless, signed out, `开启硬解` off for the run and back on afterwards): a busy room (楚钧艾克, 解说BLG T1!) played at 超清, which the server gave a signed-out viewer.
  * Split view: the Quick Strip's third button showed `醒目留言 (1)`; Select switched the chat area to the SuperChat list (with a real ¥100 SuperChat) and `返回聊天` switched back.
  * The menu key opened the HUD on 刷新 with the live defaults (刷新, 画质: 超清, 切换路线, 画面: 自动; 弹幕开关, 弹幕设置 and `⋮` top right) and the title line `楚钧艾克 · 54.3万人看过 · 高能观众(14.2万)`.
  * 切换路线 listed the routes under `http_stream · flv` and `http_hls · ts`, focus on the current one and long hosts ending in `…`. Choosing the second host reloaded the stream, and reopening the list showed it current; the first host was chosen again afterwards. This saved `http_stream / flv / avc` as `liveStream` on `<vm-tv>`, the room's default route.
  * In fullscreen, the `⋮` menu listed every live entry except 醒目留言 (split view only); the live editor had no `按钮在时间条上方`, showed 刷新 by name and offered only live entries in 未固定; closed without changes.
  * Back with a card: a small watcher read the screen once a second and pressed Back as soon as a SuperChat card showed, with the HUD hidden in fullscreen. A ¥500 card closed and the player stayed in fullscreen (screenshots 1.5 s and 4.5 s later). So a Back the HUD handles doesn't also reach Android as a Back. With no card, Back left fullscreen as before.
  * Afterwards the app was stopped, `开启硬解` is on again, and the emulator was synced and stopped.
* **`<physical-tv>` pass** (the `M15.2` build, `a4f6ba937`, the same app code as `main`; the user's go-ahead and the TV's address given in chat; signed in): `无痕模式` turned on before playing; 直播默认画质 was 原画 (no resolution bound) and was set to 蓝光 for the run. 【直播】BLG vs T1 played at 超清.
  * The Quick Strip had the 醒目留言 button; the HUD opened on 刷新 with the live defaults, icon-only (the user's shared `显示按钮文字` is off), with the title line under the room title; 画质 read `画质: 超清`.
  * 切换路线 opened with the same headers and focus on the current route, and was cancelled without a change.
  * Back with a card: the same watcher closed a ¥1000 SuperChat card with Back, and the player stayed in fullscreen (screenshots 1.5 s and 4.5 s later).
  * Along the way the HUD hid itself (5 s) while a screenshot was read, so one Select landed on the Quick Strip's 播放/暂停 and paused the stream; it was resumed at once.
  * Afterwards 直播默认画质 is 原画 again, `无痕模式` is off, the TV is asleep (`mWakefulness=Asleep`), and adb is disconnected and its server stopped. Nothing was sent, liked or saved on the account.
* **Seen, not changed**:
  * With the HUD shown, Back also reaches upstream's pop entry (noted in `M15.2`). In split view that entry calls `Get.back()`, so Back with the HUD shown in a split-view live room may leave the room rather than only close the HUD. Not tried on a device; worth checking. (Confirmed in code and fixed on 2026-11-09, below.)
  * In split view the Quick Strip sits over upstream's header (the streamer's name and viewer counts), as it does on video pages.

### [2026-11-09] Fix: Back with the HUD shown also left fullscreen, or the page in split view
* **Status**: ✅ Fixed on its own branch; lands by pull request. Merging it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_player_hud.dart`, `test/tv_player_hud_test.dart`, `docs/tv/PROGRESS.md`.
* **Found** (while building `M15.2`, and in the `M15.4` pass): with the HUD shown, the HUD's `PopScope` refuses the pop and hides the HUD, but Flutter's `ModalRoute.onPopInvokedWithResult` calls every pop entry of the route. Upstream's video and live pages register their own (`popScope` in `lib/pages/video/view.dart` and `lib/pages/live_room/view.dart`, calling `PlPlayerController.onPopInvokedWithResult`), which on a refused pop leaves fullscreen, or in split view calls `Get.back()`. So one Back with the HUD shown hid it and also left fullscreen, or left the video or live room from split view. Escape didn't, because the HUD already took it as a key.
* **Fix**: the remote's Back key is now taken by the HUD while it's shown, as Escape was, and as `M15.2` already does for a SuperChat card: it hides the HUD, and the press's repeats and release are swallowed, so Android never turns it into a pop (the `M15.2` and `M15.4` device runs showed a key the HUD handles doesn't also reach Android as a Back). `_handleSuperChatBack` became `_handleBackKey`, which covers both. With the HUD hidden, Back goes on to the route as before; Back in a dialog or panel over the HUD still closes only that, since the dialog's route takes the key. The `PopScope` stays for pops that don't come from a key.
* **Behavior now**: with the HUD shown, Back only hides it, in fullscreen and in split view, in videos and live rooms. The next Back does what it did before (leaves fullscreen, closes a SuperChat card, or leaves the page).
* **Tests**: a pop with the HUD shown reaching an upstream-style pop entry (why a key is needed); the Back key with the HUD shown in split view and fullscreen, in a live room and in a video, hiding only the HUD, never reaching the pop entry, and Back with the HUD hidden going on as before; a held Back that hid the HUD swallowing its repeats and release and leaving a SuperChat card for the next Back; Back in the `⋮` menu closing only the menu. The `M15.2` test that expected a Back key with the HUD shown to go unhandled now expects it to hide the HUD. 227 TV tests pass; TV analyze clean over the CI file list.
* **Not tried on a device yet.**
