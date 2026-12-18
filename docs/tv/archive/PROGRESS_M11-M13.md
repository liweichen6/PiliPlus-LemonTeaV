# Progress archive: Milestones M11–M13

Archived from [`PROGRESS.md`](../PROGRESS.md) on 2026-12-17 by `M24.2`: the Phase 5 task log's entries for M11, M12 and M13, and the entries without a milestone that follow one of them, in their original order. M16's entries of the same weeks are in [`PROGRESS_M14-M16.md`](./PROGRESS_M14-M16.md).

### [2026-10-26] Phase 5 Planning: Objectives Alignment for M11–M15
* **Status**: ✅ Completed (planning only; no code changed)
* **Branch**: `docs/tv-plan-m11-m15`, the first change made under Execution Rule 5.
* **Files Changed**:
  * `[MODIFY] docs/tv/PLAN.md` (Execution Rule 5, Phase 5 roadmap, Milestones M11–M15)
  * `[MODIFY] docs/tv/PROGRESS.md`
* **Inputs**: a review of the TV architecture and the player HUD (summarized below), then a question-and-answer session on four goals: a new focus engine, missing HUD functions with a refined layout, TV checks in CI, and the playback freeze on the physical TV.
* **Architecture review summary**:
  1. The three-tier isolation works (fewer than 30 lines across 5 upstream files under `lib/`), but the focus engine guesses intent from widget types and size ratios, picks targets with a first-match rule chain, and recovers focus from five entry points coordinated by flags. Each new upstream layout has needed new special cases (M6, M7, M9, M10).
  2. CI never ran analyze or the TV tests before releasing.
  3. The player HUD is a separate UI because upstream's player is built for a pointer and a keyboard-shortcut handler. It re-implements several upstream menus (its quality picker has already drifted from upstream's) and lacks subtitles, audio quality, decode format, super-resolution, AI translate, highlights, the danmaku chart and the settings sheet. Upstream's menus are reachable without upstream edits (`HeaderMixin`, `headerCtrKey`).
* **Answers**:

  | Topic | Answer |
  | :--- | :--- |
  | Upstream's own APK on the same TV | Not tried yet |
  | When the freeze started | Unknown: the M5 pass did not play the same videos |
  | Which videos freeze | Some, quality-related |
  | Debugging on the TV | Network adb from the development machine |
  | Most urgent goal | The playback freeze (M12) |
  | Shipping work in progress | Branches, release on merge; no pre-release APKs |
  | A failing CI check | Blocks the release; the checks also run on pull requests |
  | CI scope | TV tests and TV analyze |
  | Focus engine approach | Staged and parity-gated |
  | Returning to a column | Restore the last item focused there |
  | Focus problems seen on the TV | Odd jumps; a lost or missing ring; a laggy D-pad |
  | Where the D-pad lags | Everywhere |
  | HUD look | Upstream's layout and icons at TV size, with the focused button's label shown |
  | HUD menus | Upstream's own panels |
  | Live room | Video first, live later (M15) |
  | Old focus rules after the switch | Kept one release behind a hidden switch |

* **Consequences recorded in the plan**:
  * Device tests use local `-Pdev` release builds over network adb. Debug builds are not used for codec or performance work: they use a different hardware-decoding default and run Dart code much slower.
  * The recorded D-pad paths (M13.3) encode correct behavior, not today's, and M13 starts with an on-device baseline (M13.0) because the existing traversal benchmark was measured on a development Mac.
  * Ordering: M11 → M12 → M13 and M14 → M15. M11 runs while the device is prepared for M12; M14 can run alongside M13.1–M13.2.
* **Open inputs** (owner: user): the M12 device details and test videos; the list of screens with focus problems for M13.0; branch protection on `main` for M11.3; the M14.1 button-list discussion.

---

### [2026-10-26] Milestone M11 (Tasks `M11.1`–`M11.3`): TV Checks in CI
* **Status**: ✅ Completed (branch protection on `main` is a user action, below)
* **Branch**: `ci/tv-checks-m11`
* **Files Changed**:
  * `[NEW] .github/workflows/tv-checks.yml`: job `TV analyze and tests`. Triggers: `pull_request` into `main`, `workflow_call` (input `ref`, the commit to check) and `workflow_dispatch`. Steps: checkout, Flutter from `pubspec.yaml`, `lib/scripts/patch.ps1 android` (which also runs `flutter pub get`), `flutter analyze --no-pub --no-fatal-infos` on `lib/tv`, the three hook files and the two TV tests, then `flutter test --no-pub` on the TV tests. Read-only permissions; a newer push to a pull request cancels its older run, release runs are never cancelled. Before the tests it installs `libgtk-3-dev`, `libx11-dev` and `libxi-dev`: `flutter test` builds native assets for the Linux host, and the `cnativeapi` build hook runs `pkg-config` for `gtk+-3.0`, `x11` and `xi` (the first run on GitHub failed there, before any test ran; analyze had passed).
  * `[MODIFY] .github/workflows/tv-sync-build.yml`: new `checks` job calls `tv-checks.yml` with the sync job's `commit_sha`, alongside `android`; `release` needs `checks` and `android` and runs only when both succeeded. The release notes say the checks passed.
  * `[MODIFY] docs/tv/README.md`, `README.en.md`: the TV checks, the release gate and the branch-protection setting; the local sync guide uses the same analyze command as CI and pushes a branch for a pull request instead of pushing to `main` (Execution Rule 5); Flutter version corrected to `3.47.8`.
  * `[MODIFY] docs/tv/PLAN.md`, `PROGRESS.md`.
* **Design notes**:
  * Docs-only pull requests run the checks too: a required check that is skipped by a path filter would keep the pull request waiting forever.
  * The sync job pushes the version tag before the build (see the comment in `tv-sync-build.yml`), so a red check can leave a tag without a release. The update check reads releases, not tags, and the next run force-moves the tag, so this is harmless.
  * The hook files are the upstream files that import `package:PiliPlus/tv/...`: `lib/main.dart`, `lib/pages/video/widgets/player_focus.dart`, `lib/utils/connectivity_utils.dart`.
* **Verification** (locally, Flutter `3.47.8`, patches applied with `./tool/tv_patch.sh apply`, then reverted):
  * The workflow's analyze command: `No issues found!`.
  * The workflow's test command: `95/95` passed.
  * Both workflow files parse as YAML.
* **Verification on GitHub** (`M11.3`):
  * This branch's pull request: **TV analyze and tests** green (analyze `No issues found!`, `95 tests passed`).
  * A throwaway draft pull request on top of this branch, adding `test('M11.3 deliberate failure', () => expect(1, 2))` to `test/tv_player_hud_test.dart`: the check went red (`95 tests passed, 1 failed`), naming the deliberate test. Closed unmerged and its branch deleted. Without branch protection GitHub still reported it mergeable (`UNSTABLE`), which is why the protection setting below is needed.
  * `./tool/tv_patch.sh status`: all 38 patches `[NOT APPLIED]`.
  * Release run after merging pull request #2 (merge commit `97d87d90b`): `Build Android APKs` and `TV checks / TV analyze and tests` started together; analyze `No issues found!`, `95 tests passed`. The checks took about 11 minutes against the build's 7.5 (cold caches plus the `apt-get` step), and `Publish custom release` started only after both finished. Release `v2.1.6.2-fork.5799` was published with the three APKs, and its notes say `Checks passed: TV analyze and tests.`
* **Remaining (user action)**: GitHub → Settings → Branches → protect `main` and require `TV analyze and tests`; a failing pull request then shows as blocked instead of `UNSTABLE`.

---

### [2026-10-27] Milestone M12 (Tasks `M12.1`–`M12.2`, Device Session 1): Device Profile, Codec List and First Reproduction
* **Status**: `M12.1` ✅ Completed; `M12.2` 🔄 In Progress (the freeze is reproduced and its mechanism located; the remaining matrix needs a `-Pdev` build, below)
* **Branch**: `docs/tv-m12-device-profile` (docs and a device tool only; no app code changed)
* **Files Changed**:
  * `[NEW] tool/tv_codecs.sh`, `tool/tv_codecs/CodecDump.java`: print, over adb, every decoder that `MediaCodecList` reports on a device (the list the app sees) with the sizes, frame rates, performance points and profile/level pairs it claims. A small dex runs through `app_process`, so no app install and no root are needed. Added because third-party apps (AIDA64) don't show what an app's `MediaCodecList` returns.
  * `[MODIFY] docs/tv/README.md`, `README.en.md` (the tool), `docs/tv/PLAN.md`, `PROGRESS.md`.
* **Inputs from the user**: network adb to `<physical-tv>`; the freeze hits every video at 4K and above, 1080P60 is the highest quality that plays; upstream's own APK (`com.lemontea.piliplus`, build 5746) freezes and crashes the same way (driven over scrcpy, since it has no TV controls); two freezing videos, `BV1NGZtBwELa` and `BV1fiHN6zEfx`; `BV1kMxM6FECM` (4K) didn't freeze in this session but was very laggy with many artifacts on the panel. The account has 大会员, so 4K is offered. The TV build's playback settings are the defaults (`硬解模式` `mediacodec,auto-safe`, `视频同步` `display-resample`, codec order AVC then AV1, thread ripper on), checked on the device.
* **Device profile (`M12.1`)**:

  | Item | Value |
  | :--- | :--- |
  | Model | Hisense `SmartTV 4K FFM` (manufacturer HVCL, device `wutaishan`) |
  | SoC | MediaTek MT9690 (`ro.board.platform=merak`), 4 × Cortex-A73 (`CPU part 0xd09`) running a 32-bit userspace: `armeabi-v7a` only, no 64-bit ABI |
  | GPU | Mali (`ro.hardware.egl=mali.mt9690`), OpenGL ES 3.2 |
  | RAM | 3.7 GB, plus 1 GB swap; `dalvik.vm.heapgrowthlimit` 192 MB |
  | Android | 14 (API 34), kernel 5.15 |
  | Panel | 3840 × 2160 at 60 Hz, one display mode; the UI runs at an override of 1920 × 1080 (density 320). HDR types reported: Dolby Vision, HDR10, HLG, HDR10+ |
  | Video decoders (hardware) | `c2.mtk.avc`, `c2.mtk.hevc`, `c2.mtk.av1`, `c2.mtk.vp9`, plus MPEG-2/4, H.263, VP8, VC-1, AVS/AVS2, SHVC, MJPEG, five Dolby Vision decoders and secure variants. AVC, HEVC, AV1 and VP9 each claim up to 4096 × 2304, a `3840x2160@60` performance point and 60 fps at 3840 × 2160; HEVC lists Main, Main10, HDR10 and HDR10+, AV1 lists Main 8-bit and 10-bit with HDR10 and HDR10+ |
  | Video decoders (software) | `c2.android.*` for AVC, HEVC, AV1, VP8, VP9, MPEG-4, H.263 |

  * Consequence: the decoders *claim* every stream bilibili serves up to 4K60, so filtering streams by `MediaCodecList` alone (one of the M12.3 directions) would not have excluded the freezing streams.
* **Evidence already on the device**:
  * The system dropbox holds 14 ANR reports for the app between 2026-10-24 and 2026-10-27: TV builds 5745 (5), 5762 (4) and 5793 (2), and upstream's build 5746 (3). All 14 have the same shape: the Android main thread (which runs Dart since Flutter merged the UI and platform threads) waits on a condition variable inside `libmpv.so` at the same offset (`+0x307c84`, not an exported symbol; the shipped `libmpv.so` has no symbol table), while the decoding thread sits in `MediaCodec.dequeueOutputBuffer`. `ApplicationExitInfo` records these exits as ANR kills (`Input dispatching timed out`, about 5 s after a key or touch event); none was a low-memory kill. So the "crash" is an ANR, the same in upstream's APK and ours.
* **Live reproduction (`M12.2`, session 1)** — installed TV release build 5799, default settings, logcat plus CPU and memory every 3 s:

  | Video | Stream | Result |
  | :--- | :--- | :--- |
  | `BV1kMxM6FECM` | 4K 59.94 fps AVC (`c2.mtk.avc.decoder`, 3840 × 2160; first recorded here as 29.97 fps, corrected in session 2) | Kept playing for 5+ minutes, including seeks and the HUD; about 21.5 of 60 frames per second reached the renderer (2–27 per second). The user saw heavy lag and many artifacts on the panel. CPU 0.7–2 cores of 4, graphics memory about 200 MB |
  | `BV1NGZtBwELa` | 4K 29.97 fps AVC | Opened over the previous video: froze after about 10 s |
  | `BV1fiHN6zEfx` | 4K 59.94 fps AVC | Fresh process: first frame decoded, then frozen about 3 s later; only 2 frames reached the renderer. Same result a second time with `视频同步` set to `audio` (setting restored afterwards) |

  * **What the freeze is**: from the moment the picture stops, the codec HAL logs `C2BqBuffer: last successful dequeue was … us ago, … consecutive failures` every 5 s, and the count only grows (still failing 230 s later). The hardware decoder can no longer get an output buffer back from the surface it decodes into, so no new frame is produced; the app's CPU drops to about 5 %. It never recovers on its own: after leaving the page, the shared player keeps the stalled decoder, and the next video opens with a black player. The main thread stayed responsive in these runs; the ANRs on record come from a later Dart call that needs mpv's core while that core is stuck in the decoder.
  * **The output path that stalls** (`hwdec=mediacodec`, media_kit's default `vo=gpu` on Android): MediaCodec decodes in surface mode into an `AImageReader` (mpv's `hwdec_aimagereader`; the reader thread is named `ImageReader-16x16f22u256m5`, i.e. at most 5 images); mpv's video-output thread imports each frame into GLES, and on this SoC every 4K frame goes through MediaTek's `Detile` step inside our process (`is_tiled_yuv: 1`, logged once per frame); mpv renders into a `SurfaceTexture` that media_kit sizes to the video (`android-surface-size` 3840 × 2160); Flutter then composites that texture into its 1920 × 1080 UI.
  * **Side finding**: opening a video while another is loaded makes Android's `ResourceManagerService` reclaim the app's own hardware decoder (`MediaCodec::reclaim … Released by resource manager`), and short-lived 4K decoders open in ByteBuffer (copy) mode, which the MediaTek driver rejects (`mtk_vcodec_unsupport=1`, `VIDIOC_STREAMON failed`). This is a likely source of the `无法加载解码器 … 可能会切换至软解` toast; not yet confirmed.
* **Hypothesis update** (for `M12.3`):
  * Refuted: "the hardware decoder can't open 4K, mpv falls back to software decoding, and the CPU starves". The hardware decoder opens and decodes 4K AVC; the freeze happens with the CPU nearly idle; free memory stayed around 850 MB during the stalls. (During upstream's ANR at 15:43 the TV was short of memory, 231 MB available and swap full, but the same stall happens without that.)
  * New leading hypothesis: at 4K, the path from decoder output back to the decoder (`AImageReader` → mpv's GLES import with detiling → 4K render target → Flutter) is too slow on this SoC, and at some point every output buffer is held on the consumer side while mpv's core waits inside the decoder for a new frame: a deadlock that only a process restart clears. `video-sync` is not the trigger (same with `audio`).
* **Next (rest of `M12.2`)**, with an uncommitted `-Pdev` build and mpv logging at `v` sent to logcat (the dev build installs next to the normal app, so it needs a QR login for 4K):
  1. mpv's own log around the stall: which frames the decoder and the video output hold.
  2. `vo=mediacodec_embed` (MediaCodec renders straight into Flutter's surface: no `AImageReader`, no GLES import or detiling in our process; mpv then can't draw subtitles or run shaders).
  3. The render target capped at 1920 × 1080 instead of the video's size.
  4. `hwdec=mediacodec-copy` and `no` at 4K, and HEVC and AV1 at 4K (only AVC was tested).
  5. 1080P60 for 10 minutes as the known-good baseline on the same videos.
* **Open inputs** (owner: user): a QR login on the `-Pdev` build when the instrumented runs start.

---

### [2026-10-27] Milestone M12 (Task `M12.2`, Device Session 2): Instrumented Dev Build, the Deadlock Traced, and the 4K Matrix
* **Status**: 🔄 In Progress. The freeze's mechanism is traced to the buffer level and one output path avoids it at every 4K codec, but 4K60 on that path panicked the TV's kernel three times (below).
* **Branch**: `docs/tv-m12-device-profile` (docs only; the instrumentation below is not committed)
* **Build**: a `-Pdev` release build (`ORG_GRADLE_PROJECT_dev=true flutter build apk --release --target-platform android-arm`, TV patches applied for the build and reverted straight after) with uncommitted instrumentation in `lib/plugin/pl_player/controller.dart`: mpv's log is printed to logcat at a chosen level; a text file in the app's external files dir (`Android/data/com.lemontea.piliplus.tv.dev/files/`, writable over adb) overrides `vo`, `hwdec` and any mpv option for the next player, can cap the `vo=gpu` render target, and turns on a readout of mpv's frame counters every 2 s. The user signed the dev app in with the app's own 设置 → 关于 → 导出/导入登录信息; the dev app's default quality was set to 4K and its codec preference changed per run. The user's normal app was not touched in this session.
  * Lesson: marking the dev build type debuggable (to get `run-as` and `debuggerd`) makes Flutter's Gradle plugin build in debug mode: no `libapp.so`, Dart in JIT, and the debug `hwdec` default. The first build did this and was caught before installing; the dev build must stay non-debuggable.
* **The deadlock, from mpv's and FFmpeg's trace log** (`BV1fiHN6zEfx`, 4K60 AVC, default `vo=gpu`):
  1. At 4K the decoder exposes 5 output buffers (indices 0–4). At 1080p no MediaTek `Detile` step runs at all; at 4K every buffer is tiled, and the decoder decodes straight into these buffers, which also serve as its reference frames.
  2. After the resume seek, mpv renders 2 frames (`Releasing output buffer … with render=1`), drops 1, and keeps 2 decoded frames pending while it waits for the next one.
  3. From then on FFmpeg only logs `No output buffer available, try again later`, and 1.5 s later the codec HAL starts logging `C2BqBuffer … consecutive failures`. Only 2 frames are ever rendered.
  4. So it's a circular wait. The decoder needs a free buffer, but 4 of its 5 are held outside it: the 2 rendered ones by the `AImageReader` and mpv's GLES import, the 2 pending ones in mpv's queue. mpv won't render the pending frames before the decoder delivers another one.
  * Not the trigger: `video-latency-hacks=yes` (mpv queues fewer frames) still deadlocks the same way; capping the `vo=gpu` render target at 1920 × 1080 still deadlocks (before the cap even applies); `video-sync=audio` (session 1).
  * With `vo=gpu`, mpv's image-reader path imports every frame anew (one MediaTek `Detile` per frame in our process); with `vo=mediacodec_embed`, `Detile` runs about 8 times per run, once per buffer. That per-frame import is why 4K was laggy even when it didn't deadlock.
* **Matrix** (dev build, about 60 s each; dropped frames from mpv's `frame-drop-count`; "deadlock" means the picture froze within seconds and `C2BqBuffer` failures kept growing):

  | Video | Stream | `vo=gpu` (default) | `vo=mediacodec_embed` |
  | :--- | :--- | :--- | :--- |
  | `BV1fiHN6zEfx` | 4K 59.94 fps AVC | Deadlock (5 runs) | Plays; 115 dropped in about 50 s (3.8 %) |
  | `BV1kMxM6FECM` | 4K 59.94 fps AVC | Deadlock at the resume position (limped along at about 21 fps in session 1) | Plays; 87 dropped in 60 s (2.4 %) |
  | `BV1NGZtBwELa` | 4K 29.97 fps AVC | Deadlock (session 1) | Plays; 0 dropped in 58 s |
  | `BV1fiHN6zEfx` | 4K 59.94 fps HEVC (`c2.mtk.hevc.decoder`) | Deadlock | Plays; 482 dropped in 56 s (14 %) |
  | `BV1fiHN6zEfx` | 4K 59.94 fps AV1 (`c2.mtk.av1.decoder`) | Deadlock | Played 40 s, 189 dropped (7.8 %); then the TV rebooted (below) |
  | `BV1fiHN6zEfx` | 1080P60 AVC | Plays; 69 dropped in 60 s (1.9 %) | Plays; 6 dropped in 54 s (0.2 %) |
  | `BV1fiHN6zEfx` | 1080p 29.97 fps AVC (logged out) | Plays; no `Detile`, no `C2BqBuffer` failures | Plays |

  * `hwdec=mediacodec-copy` at 4K60 AVC: the decoder opens in ByteBuffer mode and never deadlocks, but copying 4K frames through the CPU is far too slow (the picture changed about 3 times in 45 s, at 1–3.5 cores). Not an option.
* **TV reboot**: at about 17:35, after 40 s of 4K60 AV1 with `vo=mediacodec_embed`, the TV rebooted by itself (confirmed by the user). Logcat stops mid-stream at 17:34:59 with no shutdown, sleep or Wi-Fi messages. After reconnecting (wireless debugging gets a new port after a reboot):
  * `sys.boot.reason` is `kernel_panic,miup_hit_panic[cid:0xe000 …]`. The previous boot's kernel log (dropbox `SYSTEM_LAST_KMSG`) shows the memory-protection unit catching hardware client `CID 0xE000` reading a protected address (`[MIUP][HIT][CID:0xE000 read address: 0x1C3C5FD80 - 0x1C3C5FD9F block:24`), then `System Panic`. The panic notifiers that report it include the picture-quality driver (`pq_panic_notify`) and the AI accelerator driver (`[MDLA][MIUP]`). At that moment the decoder held 11 frame buffers of 15.6 MB for the stream (`vdec_fb`, owner `vid234.deque`).
  * The kernel had been up for 542,051 s (about 6.3 days): the TV survived all earlier freezes and ANRs without a reboot, and this was the first kernel panic in that time.
  * An app can't cause a memory-protection hit by itself; this is a fault inside the TV's video or picture-quality pipeline that our output path triggered once.
  * **Repeat** (with the user's go-ahead, accepting another reboot): the same video, 4K60 AV1 with `vo=mediacodec_embed`. The 2-minute measurement window saw 115 s of playback, 706 frames dropped (10.2 %), no `C2BqBuffer` failures and no panic, and was first recorded here as "doesn't reproduce". That was wrong: the run script didn't stop playback when the window ended, the stream kept playing, and the TV panicked again about 3 min 10 s into playback (kernel uptime 788.6 s, about 17:51:10). Same signature: `miup_hit_panic`, client `CID 0xE000`, block 24 (read address `0x1C3EAE200`), the same 11 decoder buffers of 15.6 MB. The run script now force-stops the dev app at the end of every run.
  * So 4K60 AV1 on `vo=mediacodec_embed` panicked the TV in both sessions it was played in, after about 40 s and about 190 s.
  * **10-minute 4K60 AVC run** (with the user's go-ahead, accepting a reboot; `BV1kMxM6FECM`, codec preference AVC only): 141 s of playback with 104 frames dropped (1.2 %) and no `C2BqBuffer` failures, the smoothest 4K run so far. Then the TV panicked about 2.5 minutes in (kernel uptime 435.5 s, about 17:58:45) with the same signature: `miup_hit_panic`, `CID 0xE000`, block 24 (read address `0x1C3BFD500`).
  * Three panics, all at 4K60 on `vo=mediacodec_embed` (AV1 twice, AVC once), after 40 s, 190 s and 150 s of playback. The shorter runs on this path (4K30 AVC, 4K60 HEVC, 1080P60, about a minute each) didn't panic, which doesn't show they're safe. With `vo=gpu`, 4K deadlocks within seconds, so that path never played 4K long enough to compare; the user's normal app ran for 6.3 days without a panic, through all the earlier freezes.
* **What this means for `M12.3`**:
  * The freeze is not a decoder capability problem and not CPU starvation. It's a buffer deadlock between MediaTek's tiled 4K output and mpv's `vo=gpu` image-reader path, which media_kit uses by default on Android, so upstream's APK has it too.
  * Candidate fix: `vo=mediacodec_embed` for TV playback (`VideoControllerConfiguration(vo: 'mediacodec_embed', hwdec: 'mediacodec')`). It removes the deadlock at every 4K codec tested and is also smoother at 1080P60. Costs to check: mpv's GLSL shaders (super-resolution, `超分辨率`) can't run; subtitles should be unaffected because PiliPlus draws them in Flutter (`SubtitleView`), to be verified; screenshots and the `video-rotate` option need checking; but 4K60 on this path panicked the TV's kernel three times (AV1 twice, AVC once) within minutes, so it is not a fix for 4K on this TV.
  * Other options to weigh: a 1080P60 quality cap as the TV default (safe, loses 4K); a stall watchdog that reloads at a lower quality when `time-pos` stops moving while playing; preferring AVC at 4K (fewest drops).
* **Next**: the `M12.3` write-up and decision. 4K is not playable on this TV with either mpv output path: `vo=gpu` deadlocks within seconds, `vo=mediacodec_embed` crashes the TV within minutes. 1080P60 played cleanly on both paths in short runs, so a 1080P60 cap on TV is the leading candidate; a long 1080P60 run on the chosen path belongs in `M12.5`.

---

### [2026-10-27] Milestone M12 (Task `M12.3`): Root-Cause Summary and Fix Options (Proposal)
* **Status**: 🔄 Proposal written; the fix and the "done" bar wait for the user's decision (discussion gate). No code changed.
* **Branch**: `docs/tv-m12-device-profile`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Task M12.3: root cause, options A–E, recommendation, proposed "done" bar), `docs/tv/PROGRESS.md`.
* **`M12.2` closed**: the matrix ran quality (4K60, 4K30, 1080P60, 1080p30) × codec (AVC, HEVC, AV1) × output (`vo=gpu`, `vo=mediacodec_embed`) × hardware decoding (`mediacodec`, `mediacodec-copy`), plus upstream's APK (from the user and the ANR reports). Not run: thread ripper off and software decoding. The stall happens with data already buffered (the demuxer keeps reading), so the download path doesn't matter; and software decoding at 4K would be slower than `mediacodec-copy`, which already manages only a few frames per minute.
* **Summary**: two faults, both only at 4K and above on this MediaTek TV. (1) The reported freeze is a buffer deadlock between MediaTek's tiled 4K decoder output and media_kit's default `vo=gpu` path; the ANR follows when Dart waits on mpv's stuck core. (2) The alternative `vo=mediacodec_embed` path avoids the deadlock but triggers a firmware kernel panic within minutes at 4K60. So 4K can't play on this TV either way, while 1080P60 plays on both paths.
* **Recommendation**: option B in `PLAN.md`: a 1080P60 TV default, plus a hard cap at 1080P60 on MediaTek TV SoCs (detected through `TvBridge`), applied before the stream is picked and in the HUD's quality dialog; other TVs keep 4K. Keep `vo=gpu`.
* **Housekeeping**: the instrumentation stays uncommitted (saved as a patch outside the repository for the `M12.5` runs); the working tree is clean. The `PiliPlus TV dev` app is still installed on `<physical-tv>` and signed in through the app's login import; it should be uninstalled when M12 is done.


---

### [2026-10-29] Milestone M12 (Task `M12.3`): Option F Added, ExoPlayer for HDR and Dolby Vision
* **Status**: 🔄 Still awaiting the user's decision; option F added at the user's request. No code changed.
* **Branch**: `docs/tv-m12-device-profile`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Task M12.3: option F), `docs/tv/PROGRESS.md`.
* **Question**: the user asked how much work a second player, ExoPlayer, would take so that HDR and Dolby Vision can play.
* **Findings from the code**: the app already requests HDR, Dolby Vision, 4K and 8K streams (`fnval` 4048 in `lib/http/video.dart`), and the panel reports Dolby Vision, HDR10, HLG and HDR10+ (M12.1). Today mpv renders into a texture that Flutter composites in SDR, so HDR reaches the panel at best tone-mapped. Only a `SurfaceView`, which gets its own hardware layer, can carry HDR to the panel; ExoPlayer through a Flutter `Texture` would still be SDR and is in effect the `vo=mediacodec_embed` path that panicked the kernel. The player is tied to media_kit in `lib/plugin/pl_player/controller.dart` (player creation, the `edl://` merge of video and audio, mpv options) and about 15 other files use media_kit or the player directly; mpv-only features are the GLSL shaders (`超分辨率`), audio normalization (`lavfi-complex`), `video-rotate` and screenshots.
* **Proposal**: F1, a 1–2 day spike on `<physical-tv>` (go/no-go on the kernel panic, HDR and Dolby Vision), then F2, an opt-in ExoPlayer for videos on TV only (about 9–13 days). Independent of B: B can ship first, and F2 would lift B's cap whenever ExoPlayer plays the video.
* **Open input** (owner: user): the five-minute check with another app on the TV (for example 云视听小电视) at 4K60 and 杜比视界.

---

### [2026-10-29] Milestone M12 (Task `M12.3`): Option F, Prior Work in PiliPlus Forks
* **Status**: 🔄 Still awaiting the user's decision. Research only; no code changed.
* **Branch**: `docs/tv-m12-device-profile`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (option F: prior work, F1 and F2 based on it, costs), `docs/tv/PROGRESS.md`.
* **Method**: read upstream PR 2145 (`gh pr view`, `gh pr diff`); fetched the Android build file of each of the 660 upstream forks pushed to since they were made and looked for Media3 or ExoPlayer (five hits); searched repositories and code for PiliPlus derivatives with HDR, ExoPlayer or TV work; read each hit's player code.
* **Findings** (details in `PLAN.md`, option F):
  * Upstream PR 2145 (an HDR-only Media3 player: `PlayerView` in a platform view, `MergingMediaSource`, `COLOR_MODE_HDR`) was closed unmerged on 2026-07-02 without a comment. Upstream's HDR issues were closed as not fixable.
  * `kkren/PiliPlus` has a Media3 option for every video on the same approach, the same thread-ripper proxy as this fork, and armeabi-v7a APKs: the closest base for F. `AvalonUltra/PiliPlus` keeps PR 2145's Kotlin merged with upstream.
  * `yifgu/PiliPlus` plays Dolby Vision Profile 5 only through a real Dolby Vision decoder; its codec check suggests Bilibili's 杜比视界 is Profile 5, which mpv can't show correctly.
  * `loneshu7/PiliPlusPlus` and `ws2bhhh/PiliPlus-mod` draw Media3 through a Flutter texture (no real HDR); loneshu7's has Media3 versions of audio normalization and super-resolution.
  * `chenx-dust/PiliPlus` keeps mpv and draws `vo=mediacodec_embed` into a `SurfaceView` platform view: HDR10, not Dolby Vision Profile 5.
  * None of them was tested on a TV, and all HDR-capable ones use Hybrid Composition for the `SurfaceView`.
* **Consequences for option F**: F1 adapts kkren's and PR 2145's Kotlin plus yifgu's Dolby Vision decoder rule instead of starting from scratch, and also measures frame times under Hybrid Composition with danmaku on; F2 probably shrinks by 3–4 days, and the transparent-Flutter-view approach becomes the fallback if Hybrid Composition is too slow.
* **Open input** (owner: user): unchanged, the five-minute check with another app on the TV at 4K60 and 杜比视界.

---

### [2026-10-30] Milestone M12 (Task `M12.3`): Crash-Debug Side Track Merged
* **Status**: 🔄 Still awaiting the user's decision on the fix, now with the track's evidence behind the options. No app code changed.
* **Branch**: `debug/tv-m12-crash`
* **Files Changed**: `[NEW] docs/tv/M12_CRASH_DEBUG.md` (plan, findings, run log), `[NEW] tool/tv_m12/*` (run tools, MediaCodec harness, probe app), `[MODIFY] docs/tv/PLAN.md` (M12: findings, root cause, options B, D, F and the new G, "done" bar), `docs/tv/PROGRESS.md`, `docs/tv/README.md`, `docs/tv/README.en.md`.
* **Method**: two device sessions on `<physical-tv>` without the app: a MediaCodec harness over `app_process`, a small probe app on a `SurfaceView` or a `TextureView`, MiXplorer's player, Just Player and mpv-android (the last two installed with the user's approval and removed afterwards). 27 numbered runs and 8 kernel panics in session 2. Everything is in [`M12_CRASH_DEBUG.md`](../M12_CRASH_DEBUG.md).
* **Findings**:
  * The panic needs 4K60 drawn to the screen by the GPU, on a warm TV, in any player. mpv, Flutter and PiliPlus are incidental. 1080p60, 4K30 and offscreen 4K60 each survived one 10-minute run in the same state, and on-screen 4K60 then panicked in about 11 s.
  * Nothing on the video plane panicked: 4K60 AVC four times for 10 minutes, across three players, and AV1 once for 10 minutes and twice for the file's full 5:32.
  * mpv itself can use the video plane: `vo=mediacodec_embed` into a real `SurfaceView`. It panicked in M12.2 because media_kit gives it a Flutter texture.
  * The decoder's log line names the path: `hwRender:1, gdec:0` on the video plane, `hwRender:0, gdec:1` on the 4K GPU path, `gdec:0` with no `Detile` step at 1080p.
  * The freeze is a fixed budget: surface slots are the decoder's buffer count plus 2, whatever the consumer's queue size. mpv-android froze in 5 of 6 runs at its defaults.
  * Not the cause, after testing: a second decoder that the TV refuses, a media session, audio focus. Each looked like the trigger until the unchanged survivor was repeated on a warm TV and panicked too; the earlier runs had been confounded by the TV warming up.
* **Consequences for `M12.3`**: option B stands as the recommendation, with evidence that 1080P60 holds on a warm TV. F's panic question is answered for local AVC and AV1. A new option G keeps mpv on a `SurfaceView`, with `chenx-dust/PiliPlus` as prior work. The `M12.5` bar now runs on a warm TV.
* **Not answered**: which hardware block client `0xE000` is, and whether heat or bandwidth sets the panic off (the TV reports no real temperature). Not tested: HDR, Dolby Vision, tunneled playback, network streams on the video plane, PiliPlus itself on the video plane, the TV's own media app, the TV's picture settings, and bilibili's own 4K30 streams.
* **Housekeeping**: the test apps and files are off the TV. `tool/tv_m12/` stays, for `M12.5` and for F1 or G, and is noted in the READMEs.
* **Open input** (owner: user): the fix decision, and the five-minute check with another app on the TV at 4K60 and 杜比视界.

---

### [2026-10-30] Milestone M12 (Tasks `M12.3`–`M12.4`): Fix Decided, Option A Built, Option G Estimated
* **Status**: `M12.3` ✅ Decided; `M12.4` 🔄 built, awaiting CI. There's no Flutter SDK on the development machine, so analyze and the tests haven't run; `tv-checks.yml` runs them on the pull request.
* **Branch**: `fix/tv-m12-default-quality`
* **Files Changed**: `[MODIFY] lib/tv/tv_platform.dart`, `test/tv_navigation_test.dart`, `README.md`, `README.en.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/README.md`, `docs/tv/README.en.md`.
* **Decision** (the user): option A now, with a README warning; option G as a temporary fix for 4K, estimate first; option F deprioritized to a long-term plan.
* **Option A**: `SettingBoxKey.defaultVideoQa: 116` joins `TvPlatform.defaultTvSettings`, seeded only when the key is missing. Installs that never chose a quality get 1080P60; a stored choice stays. On Android TV the value is read through `Pref.defaultVideoQa` on Wi-Fi and Ethernet. Known gap: picking 4K in the HUD still freezes, and is saved as the new default. The READMEs warn about it and give the way back.
* **Option G estimate** (details in `PLAN.md`): 8 code files, 3 new and 5 edited, 4–7 days after reading media_kit's Android controller and chenx-dust's fork. A design with no package change looks possible, because `vo` can be passed as configuration and `onLoadHooks` run in order. A 1–2 day spike decides. The fallback, a build-time patch of `media_kit_video`, adds 1–2 days.
* **"TV layer only"**: true today (5 upstream Dart files, 27 added lines) and for option A. Option G breaks it by a little: 2 more upstream files, both busy. Option F breaks it outright.
* **Option F**: moved to a new M16. Its place after M15 is proposed, not confirmed.
* **Open input** (owner: user): confirm M16's place; go-ahead for G's spike; the pull request for this branch.

---

### [2026-10-30] Milestone M12 (Task `M12.4`): Option A Merged, M12 Reorganized, Option G Moved to M16
* **Status**: `M12.4` ✅ Done, but option A is on `main` and not released. `M12.5` ⏳ is next and is the only M12 task left.
* **Branch**: `docs/tv-m12-plan`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap and ordering, M12, M14, new M16, M17), `docs/tv/PROGRESS.md`.
* **Verification**: on `6004fa425`, `tv-checks.yml` found no analyze issues and all 95 TV tests passed. The first run failed analyze, because the new test imported `video_quality.dart`, which is a `part` of `base_quality.dart`; `6004fa425` fixed the import. Option A hasn't been checked on a device yet.
* **Landed**: [PR 6](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/6) as one merge commit. It contains the branch of [PR 5](https://github.com/liweichen6/PiliPlus-LemonTeaV/pull/5), so both landed together, with one release run instead of one without the fix followed by a second.
* **Release failed**: the run on `95fbbc786` stopped in `Sync upstream main`, so nothing was built and `v2.1.6.2-fork.5799` is still the latest release.
  * Upstream's 28 new commits merged without conflicts, but GitHub refused the push to `main`. Upstream changed `.github/workflows/sync-upstream-build.yml` on 2026-10-27, and a push that changes a workflow file needs a token with workflow permission. `tv-sync-build.yml` asks for the `SYNC_TOKEN` secret, which was never set, so it falls back to `GITHUB_TOKEN`.
  * Option A didn't cause this, and every sync fails the same way until it's fixed, the weekly run included. The last good sync, on 2026-10-26, came before upstream's change.
  * The README on `main` already says TVs default to 1080P 60 fps, which is only true from the next release.
* **Branches**: deleted, after checking each one is on `main`: `fix/tv-m12-default-quality`, `docs/tv-m12-device-profile`, `debug/tv-m12-crash`, and the older merged `ci/tv-checks-m11` and `docs/tv-plan-m11-m15`. The local `docs/tv-m12-device-profile` had one commit under a different hash; `git cherry` showed the same patch on `main`.
* **Plan changes**:
  * Option G is now its own milestone, M16, with three tasks, and `M12.6` is gone. As a task it would have held M12 open, and M13 and M14 wait for M12. A failed spike now ends M16 and leaves M12's result standing.
  * Option F moves from M16 to M17, so G's spike comes before the work that depends on it. Earlier entries in this file that call F M16 stay as written. M13–M15 keep their numbers.
  * M16 is proposed right after M12, and M17 after M15. Neither place is confirmed, and the numbers don't show the order.
  * M12 went from about 80 lines to about 35. Root cause, decision, options, the "done" bar and tasks now sit at one level, and F's and G's details moved to their milestones. The refuted hypothesis, the two session summaries and the answered inputs left the plan; the session details stay in this file.
  * Two corrections. Option G's summary said it needs a change to the media_kit fork, but the estimate's preferred design needs none. Option B's line gave the HUD gap as the reason it wasn't taken, when that gap is the result of not taking it.
  * M14 gets the rule that a button shows by what the current player supports. It was a note under option F; M16 now needs it first.
* **Next**: unblock the release, then `M12.5`, on a warm `<physical-tv>`, with a release build that has option A.
* **Open input** (owner: user): a `SYNC_TOKEN` secret with workflow permission, or a pull request that merges upstream by hand; confirm the places of M16 and M17; go-ahead for M16's spike.

---

### [2026-10-31] Milestone M12 (Task `M12.5`): Device Verification
* **Status**: ✅ Done, so M12 is closed. No app code changed.
* **Branch**: `docs/tv-m12-5-device-check`
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/REVIEW.md`.
* **Build**: `v2.1.6.2-fork.5870`, the normal app, on `<physical-tv>`, and the same release on `<vm-tv>`.
* **Method**: each run recorded logcat and the kernel log, with a guard that would stop the app on `gdec:1`. Every 30 s a sidecar read the process, the top activity and a new screenshot. This build has no logging, so there are no dropped-frame or frame-time numbers: these runs show that playback kept going, not how smooth it was.
* **Runs on `<physical-tv>`**:

  | Video | Quality in the HUD | Time | Result |
  | :--- | :--- | :--- | :--- |
  | `BV1fiHN6zEfx` | 1080P60 | 650 s | ✅ Pass |
  | `BV1NGZtBwELa` | 1080P+ | 650 s | ✅ Pass |
  | `BV1kMxM6FECM`, a 4K60 video | 1080P60 | 650 s | ✅ Pass |
  | `BV1fiHN6zEfx` again, after about 30 minutes of playback | 1080P60 | 650 s | ✅ Pass |

  All four used `c2.mtk.av1.decoder` with `hwRender:0, gdec:0`. Each kept one process, and every screenshot differed from the others. No freeze, ANR, crash or kernel panic, and the guard never fired. The TV stayed up throughout, and `media.player` still answered at the end.
* **The "done" bar**:

  | Row | Result |
  | :--- | :--- |
  | Warm TV | ✅ On for about 3.6 hours before the first run. That run was the session's first playback, so `BV1fiHN6zEfx` was repeated once the TV had played for about 30 minutes |
  | No stored quality | ⚠️ Not provable. `默认画质` read 1080P 60帧, the seeded value, but the app can't show whether that value was stored, and its data was left alone |
  | 10+ minutes each | ✅ With D-pad seek-backs on two videos, which are shorter than that (5:31 and 3:38) |
  | A stored 4K choice stays | ✅ On `<vm-tv>`: 4K picked in `默认画质`, and still set after a full app restart. Not tried on `<physical-tv>`, where playing it can shut the TV down |
  | Switching at or below 1080P60 | ✅ 1080P60 → 1080P → 720P → 1080P60 on `<physical-tv>`, each with a new decoder and `gdec:0` |
  | D-pad stays responsive | ✅ Up showed the HUD and Left seeked at once during playback |
  | 4K stays selectable on `<vm-tv>` | ✅ In `默认画质`, which is where it was picked. `<vm-tv>` isn't signed in, so a video's own quality list stops at 1080P there. On `<physical-tv>`, signed in, the HUD list still shows `4K 超高清`, which wasn't picked |

* **Worth knowing**:
  * A HUD pick is saved as the default: after picking 720P, the next video opened at 720P. This is the same path as the known gap, where picking 4K in the HUD freezes and is saved. The test went back to 1080P60, and `默认画质` read 1080P 60帧 afterwards.
  * One attempt at `BV1NGZtBwELa` was thrown away: a Back press with the HUD already hidden left the player, as it should. That was a test mistake, not an app fault.
  * The known gap stays open: picking 4K in the HUD on `<physical-tv>` still leads to the freeze. It wasn't tried, and the README warning covers it. `variant/4k-passthrough` is the way to play 4K.
* **Cleanup**: the test script folder is off the TV, `<vm-tv>` is stopped with its default back at 1080P 60帧, and `PiliPlus TV dev` stays installed for later work. The runs used the signed-in account, so these videos' watch positions changed.
* **Next**: `M13.0`.

---

### [2026-10-31] Docs Synced Between `main` and `variant/4k-passthrough`
* **Status**: ✅ Done. Markdown only, so no app code changed and no release follows.
* **Branch**: `docs/tv-sync-status`
* **Why**: M16's docs were only on the variant and M12.5's only on `main`, so each branch's `PLAN.md` and `PROGRESS.md` were out of date about the other.
* **Now the same on both branches**: `PLAN.md`, `PROGRESS.md`, `4K_VARIANT.md` and `PLAYBACK_PARAMETERS.md`. Change them on `main` first, then merge `main` into the variant. This ends the conflicts at their ends that the first `M16.4` entry listed as a known cost.
* **Still different, because the code is**: `README*`, `docs/tv/README*`, `ARCHITECTURE.md` and `REVIEW.md`. Each describes the code on its own branch and points to the other for M16.
* **Stale facts fixed**:
  * TV test counts: `main` has 95 (65 navigation, 30 HUD), not 88, and the variant has 144 (49 of them for M16), not 137.
  * The variant's hooks now count `lib/utils/update.dart`: 9 Dart files and about 57 lines, 30 of them for M16.
  * The variant's `ARCHITECTURE.md` still gave the normal app's ID and label.
  * The doc index still said the variant has a release method.
* **First CI build**: the run from the Run button, on `a4db595eb`, passed all three jobs. Its `armeabi-v7a` APK, build 5875, reports `PiliPlus TVP` and `com.lemontea.piliplus.tv.passthrough`, and it's installed on `<physical-tv>` beside the normal app. It hasn't been opened.
* **Next**: `M13.0`. The TVP APK still needs its own login and a check on `<physical-tv>`.

---

### [2026-10-31] Milestone M13 (Task `M13.0`, Prep): D-Pad Step Tools and Protocol
* **Status**: 🔄 In progress. The tools and the protocol are ready. Nothing has been measured on `<physical-tv>` yet, and the bug inventory waits for the user's list.
* **Branch**: `feat/tv-m13-baseline`
* **Files Changed**: `[NEW] docs/tv/M13_BASELINE.md`, `tool/tv_m13/logging.patch`, `tool/tv_m13/run.sh`, `tool/tv_m13/steps.py`; `[MODIFY] docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/README.md`, `docs/tv/README.en.md`. No app code changed: the probe exists only inside the patch.
* **Decision**: `-Pdev` release plus a logging patch instead of a profile build. `--profile` inherits the `debug` build type, so it would install as a separate `.debug` app with no login. This is how M16 measured frame times, and a profile build stays available if these numbers can't say where the time goes.
* **What the probe adds to M16's frame windows**:
  * One line per D-pad step, split into `input`, `decide`, `ring`, `wait`, `build`, `raster` and `total`. It times the frame that shows the moved ring, not the focus change, because the ring waits a frame when a step scrolls.
  * `engine`: the time `_onPersistentFrame` takes on every frame. M13.2 replaces that callback, and its cost has never been measured.
* **Verification**:
  * With the patch applied: analyze found no issues, all 95 TV tests passed, so the hooks change no behaviour, and those tests' real key handling printed 235 step lines.
  * A throwaway test fed the probe fake frames: it skipped a frame already building when the ring moved, ignored Enter, and gave up on a key that moved nothing.
  * `steps.py` gave the right figures on a sample log, and `run.sh` refuses Back and Select.
  * The patch applies to `main`, and `variant/4k-passthrough` has the same `tv_navigation.dart`.
  * A `-Pdev` release build compiled with the patch applied: `com.lemontea.piliplus.tv.dev`, `PiliPlus TV dev`, not debuggable, with the probe in the compiled code. It was built for `<vm-tv>`'s arm64, and it hasn't been installed anywhere.
* **Not verified**: the clocks. The probe assumes Android's key time, `Timeline.now` and `FrameTiming` share CLOCK_MONOTONIC, which only a real device can show. Until a run confirms it, `input` and `total` are unproven. `run.sh` hasn't run on a device.
* **Next** (owner: user): the list of screens where focus jumps or the ring disappears, and the TV on for a device session.

---

### [2026-10-31] Milestone M13 (Task `M13.0`, Prep): `<vm-tv>` Only, and the First Bug
* **Status**: 🔄 In progress. No run yet.
* **Branch**: `feat/tv-m13-baseline`
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `docs/tv/README.md`, `docs/tv/README.en.md`.
* **Decision** (the user): M13 runs on `<vm-tv>`. This replaces `<physical-tv>` in `M13.0`, `M13.5` and the "done" bar. The engine is the same code on both, but `<vm-tv>`'s times aren't the TV's, so these targets can't prove the lag seen on `<physical-tv>` is gone.
* **First inventory item** (the user): on 我的 with several sections on, focus stops at the `观看记录` header and nothing below it can be reached. Not reproduced yet: it needs a login on `<vm-tv>`. The lead in `M13_BASELINE.md`, that the page's lazy `ListView` hasn't built those sections, is unconfirmed.
* **Second inventory item** (the user): `播放全部` in 稍后再看 can't be selected. Not reproduced yet. It's a floating button, and the same one is in 收藏, so this may be a class of bugs. The lead is in `M13_BASELINE.md`, unconfirmed.
* **Next**: prove the probe's clocks on `<vm-tv>`, then the runs in `M13_BASELINE.md`.

---

### [2026-11-01] Milestone M13 (Task `M13.0`): Runs, Bug Causes and a Proposed Budget
* **Status**: 🔄 In progress. The six runs and the inventory's causes are done on `<vm-tv>`. The budget waits for the user, and more bugs may follow. `M13.1` hasn't started.
* **Branch**: `feat/tv-m13-baseline`
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`, `tool/tv_m13/logging.patch`. No app code changed.
* **Probe**:
  * The first `input` read about 66 s, the device's uptime. Android's key time arrives in milliseconds, in a field Dart reads as microseconds, so the patch now multiplies it by 1000. `input` can read up to 1 ms long.
  * A new `[m13] clock` line proves the clocks: `Timeline.now` taken just after a frame's `buildFinish` was always positive, 15 µs to 23 ms after it, over about 9,400 frames.
  * `run.sh` worked on the device, and needs `ANDROID_SERIAL` and `M12_RUNS`.
  * Blind spot: `moved=0 handled=1` means focus moved but the ring's rect didn't. None of the six runs had one, so no step is missing from the times.
* **Decision**: measured without a profile build, because these numbers do say where the time goes.
* **Runs**: the table is in `M13_BASELINE.md`.
  * `decide` is 0.5–6 % of `total` on most runs, and at most about 10 % on the comments run's 29 plain steps. Its worst p90 is 2.27 ms.
  * `_onPersistentFrame` costs 0.02 ms a frame, so M13.2 is justified by correctness, not speed.
  * On steps that scroll, `ring` is 17–21 % of `total`, mostly the one-frame wait by design since M7.
  * `raster` is the emulator's software GPU: 1.2 ms on the first frame after idle, and 33–48 ms on any frame after that.
  * `<vm-tv>`'s software GPU understates the engine's share compared with a real GPU, and it can't show the TV's CPU. `decide` would have to run about 7 times slower than here to fill a frame by itself.
* **Changes to the protocol**: runs 3 and 4 use `down down down up up up`, because `right` moves nothing there and `left` leaves the list. The first attempt at run 3 was thrown away for that reason. `开启硬解` was off for the playing runs, because the emulator's H.264 decoder never outputs a frame, so they used software decoding on a software GPU.
* **Inventory**, all reproduced on `<vm-tv>` after the user's QR login:
  * Bug 1: `_ensureVisibleInUserScrollables` reveals the same leaf in every scrollable, so an outer list never scrolls for a card inside a horizontal list. A throwaway build that passes each level its own child fixed it on the device. The lazy-build lead was wrong.
  * Bug 2: a class. The rules only accept a target outside the focused list, and a floating control sits over it. Reproduced in 稍后再看, on the comments reply button and on WebDAV save, and four layouts failed a 1,500-key test on the real engine. Sixteen more pages share the layout and weren't tested on the device. A throwaway change reached `播放全部`, but only from the end of the list, so it proves the cause and isn't the fix. The `AnimatedSlide` lead was wrong.
  * Bug 3, new: the `⋮` on video cards can't be reached, because it's a `Stack` sibling of the card.
  * Bug 4, new: Up from a right-column `×` in 稍后再看 lands in the left column.
* **Not the engine, so items of their own**: painting on `<physical-tv>`, which `<vm-tv>` can't measure; playback while the D-pad is in use, `total` 108–156 ms here on software decoding; and an ANR, where a stuck player blocked Android's main thread inside `libmpv` when leaving it.
* **Budget**: the proposal is in `M13_BASELINE.md`. The first proposal fails four of the six runs because of `raster`, so it stays the goal for `<physical-tv>`, and M13.5's gate on `<vm-tv>` moves to the parts the engine controls.
* **Verification**:
  * With the patch applied, analyze gives the same 41 `info` lines as without it, none in the TV code, and all 95 TV tests pass. The `analyze found no issues` in the earlier entry left those out.
  * The patch applies to this branch, and `main` and `variant/4k-passthrough` have the same `tv_navigation.dart`.
  * Both diagnostic changes passed the 95 TV tests. They and the scratch tests aren't on any branch.
* **Not verified**: anything on `<physical-tv>`, by the user's decision; the sixteen other floating-control pages and the other pages that share bug 1's path, on the device.
* **Cleanup**: `<vm-tv>` is stopped, with the clean probe build installed, and `开启硬解` and `我的页卡片` are back as they were. `PiliPlus TV dev` stays signed in for M13.3 and M13.5. No video was played while signed in, and nothing in the account's lists was changed.
* **Next** (owner: user): confirm the budget, decide whether bug 1's fix lands ahead of M13.3, and add any more bugs. `M13.1` waits for the go-ahead.

---

### [2026-11-01] Milestone M13 (Task `M13.0`): Bench on `<physical-tv>`, Budget Adjusted
* **Status**: 🔄 In progress. The six runs are done on `<physical-tv>` too. The adjusted budget waits for the user, and `M13.1` hasn't started.
* **Branch**: `feat/tv-m13-baseline`
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code changed.
* **Decision** (the user): bench `<physical-tv>` and adjust the budget. This is one exception to M13 running on `<vm-tv>`, and the work itself stays there.
* **Setup**: the same clean probe, built for `armeabi-v7a` as `-Pdev` and not debuggable. It installed over `PiliPlus TV dev`, and the normal app wasn't touched. `默认画质` read `1080P 60帧` before any video played, and a log guard adapted from `tool/tv_m16/run.sh` watched for `gdec:1` and `Detile`. It never fired. The playing runs used a video with about 1,900 danmaku, on hardware decoding, signed out, so no watch history changed.
* **What this changes**: the earlier entry today said M13's case is the bugs, not speed. That came from `<vm-tv>`, and the TV corrects it.
  * `decide` is 8–18 % of a step, against 0.5–6 %, and 3.4–4.6 times slower idle, or 10–12 times while a video plays. Its worst p99 is 20.59 ms, more than a frame by itself.
  * On the comments list, where every step scrolls, `decide` and the ring path together are 45–53 % of a step. `ring` is 31 ms there.
  * The per-frame callback is still only 0.08 ms, so that part holds: replacing it brings no speed.
  * `raster` isn't the bottleneck `<vm-tv>` suggested, at 4–10 ms against 33–48 ms, but the home grid's 15.3 ms is a real item.
* **Budget**: the goal stays `work` p90 at or under 16.7 ms and `total` p90 at or under 33.3 ms. The gate moves to `<physical-tv>` and to what the engine controls, in `M13_BASELINE.md`. Four of its limits fail today, so they ask for a faster engine. One, `total` p90 at or under 55 ms on scrolling comments, needs the ring to move in the frame that scrolls, and nobody has shown that yet. It falls back to 72 ms if M13.2 can't do it.
* **Consequence**: M13.5 and the "done" bar in `PLAN.md` now check the budget on `<physical-tv>`, so M13.5 needs one more bench. `decide` p90 at or under 1.75 ms on `<vm-tv>` is the stand-in for day-to-day work.
* **Not the engine, so items of their own**: painting the home grid, and video and danmaku on the UI thread. The ANR from `<vm-tv>` didn't happen on `<physical-tv>`.
* **Separate finding**: a thread in the TV's codec service had been retrying since about 13 minutes after the TV started, so `run.sh`'s `C2BqBuffer failures` count isn't from these runs. Its cause is unknown, and it isn't the M16.3 hang.
* **Verification**: the clocks hold on the TV, positive over 20,841 frames. There was no ANR, no guard trip and no `moved=0 handled=1` in the six runs.
* **Not verified**:
  * One bench in one session, so nothing shows how much these numbers vary between days.
  * The playing resolution wasn't read directly. The default was `1080P 60帧`, no `gdec:1` appeared, and no 4K layer was listed.
  * The probe can't split `ring` past `decide` into the wait and that frame's work.
  * Whether the dev app's process had exited: `pidof` still returned a line straight after the force-stop, and the TV stopped answering `adb` once asleep. It was no longer on top.
* **Cleanup**: the dev app is force-stopped, and the test folder is off the TV. `PiliPlus TV dev` stays installed with the probe build. The TV was put to sleep with `KEYCODE_SLEEP` (`mWakefulness=Asleep`), and `adb` is disconnected.
* **Next** (owner: user): confirm the budget, including the extra bench before M13.5, and decide on landing and on bug 1's fix. `M13.1` waits for the go-ahead.

---

### [2026-11-01] Milestone M13 (Task `M13.0`): Done
* **Status**: ✅ Done. The inventory stays open for bugs the user remembers.
* **Branch**: `feat/tv-m13-baseline`, merged in PR 13.
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code changed.
* **Decision** (the user): the adjusted budget in `M13_BASELINE.md` stands. So the gate for M13.5 is on `<physical-tv>`, one more bench comes before M13.5, and the 55 ms limit on scrolling comments falls back to 72 ms only if M13.2 can't move the ring in the frame that scrolls.
* **Next**: landing and bug 1's fix, both in the next entry.

---

### [2026-11-01] Milestone M13: `M13.0` Landed, and `M13.0a` Added for Bug 1
* **Status**: ✅ Done. Markdown only, so no app code changed and no release follows.
* **Branch**: `docs/tv-m13-0a-task`
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Landed**: PR 13 merged, and `v2.1.6.2-fork.5889` is published. The run passed its TV checks. Its first step synced upstream, so the release also carries five upstream commits, none in `lib/tv/` or the TV tests: it ships upstream's app changes, not M13's. The second run, queued by that sync's push, published nothing.
* **Decision** (the user): bug 1's fix gets its own task between `M13.0` and `M13.1`. Until now it was only described, in `M13_BASELINE.md`, so nothing scheduled it. It's `M13.0a` because about 40 lines in these docs name `M13.1`–`M13.6`, and a letter keeps all of them correct.
* **Correction**: `M13_BASELINE.md` said the fix was proven on the device. The device build also carried the diagnostic change for bug 2, so only a widget test and the 95 TV tests cover the fix alone. `M13.0a` has its own device pass, and the change is now written out in that file, because the scratch builds aren't on any branch.
* **Next** (owner: user): the go-ahead for `M13.0a`. `M13.1` follows it.

---

### [2026-11-01] Milestone M13 (Task `M13.0a`): Bug 1 Fixed
* **Status**: ✅ Done. Down reaches every section of 我的 with the ring visible, Up comes back the same way, and all TV tests pass.
* **Branch**: `fix/tv-m13-0a-scroll-levels`
* **Files Changed**: `[MODIFY] lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The Fix**: in `_ensureVisibleInUserScrollables`, each scrollable reveals its own child, with the focused card as the rect inside it, as `Scrollable.ensureVisible` does.
* **Changed From the Written Diff**: `M13_BASELINE.md` recorded `firstTarget` only on levels the user can scroll. A test of a `NeverScrollable` list inside a scrolling one showed that was worse than no fix: the first row went 600 px off screen, where the old code drifts 56 px at the sixth row. `firstTarget` is now recorded on every level, and the diff in that file matches.
* **Tests**: 97 TV tests pass, the 95 plus two new ones, and the TV analyze step finds no issues. Without the change, the section walk fails at `card_2_0` and the `NeverScrollable` test at `row_5`.
* **Device Pass** on `<vm-tv>`, in a `-Pdev` release build with this change alone:
  * 我的, with all four `我的页卡片` sections on: Down went from `观看记录` through `稍后再看` to `我的订阅` with the ring visible, Up came back to the top, and Down left a section correctly after scrolling it sideways. The setting is back to `我的收藏`, and it held after a restart.
  * `live`, `pgc` (`番剧`, `影视` and the timeline row, which has a `NeverScrollable` `TabBarView` between its two lists), `search_panel` and the pgc introduction: Down and Up kept focus on screen with the ring visible, and sideways rows scrolled.
  * The ugc introduction: Down and Up work, but the video used has no staff row and no parts, so its horizontal rows weren't reached.
  * The user page wasn't on the list. It was added because its collapsing header is the riskiest nesting for this change. Down collapses the header correctly.
  * No ANR or crash from the app in the log for the whole run.
* **Compared With `origin/main`** (same keys, same device, on the user page and `影视`):
  * `影视`: Up from `查看更多` into `最近追剧` left that row above the top of the screen, with only a sliver of ring showing. That's bug 1's symptom on `pgc`, and with the fix the row scrolls into view.
  * The user page: going back up, the header stopped a little short of fully open, and with the fix it opens fully.
* **Seen on the Way, on Both Builds and Not Fixed Here**:
  * `pgc`: Up into a row can land on a card cut off by the right edge of the screen, and the row doesn't scroll, so the ring runs off the edge. Right scrolls such a row correctly. It's bug 5, in `M13.0b`.
  * The user page: Up from the first `查看更多` does nothing, however often it's pressed, so the tabs and `编辑资料` can't be reached by going back up. It's bug 6, a `stuck` bug in the rule chain, for M13.3 and M13.4.
  * Up doesn't always return to the card Down left. That's the missing column memory, which is M13.4's.
* **Effect on the Account**: the two playing checks ran with `开启硬解` off, and it's back on. One opened a show from the top instead of its saved position, so that episode's position went from 35:19 to 1:39, and the show moved to the front of `最近追剧`. The other, a video from `观看记录`, may have moved too. The search history was empty, and is empty again after the one entry this run added.
* **Next**: `M13.0b`, in the next entry.

---

### [2026-11-01] Milestone M13: Bugs 5 and 6 Added, and `M13.0b` Planned
* **Status**: ✅ Done. Docs only.
* **Branch**: `fix/tv-m13-0a-scroll-levels`, so `M13.0a` and `M13.0b` land together in one release.
* **Files Changed**: `[MODIFY] docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **Decision** (the user): the two bugs seen during `M13.0a` go into the plan. The cut-off card is bug 5, fixed now as `M13.0b`, because its cause is outside the rule chain. The stuck Up on the user page is bug 6, with a recorded path in M13.3 and the fix in M13.4, because it's in the rule chain M13.4 replaces.
* **Next**: `M13.0b`, in the next entry.

---

### [2026-11-02] Milestone M13 (Task `M13.0b`): Bug 5 Fixed
* **Status**: ✅ Done. Up and Down land on a fully visible card in rows, bug 1's walk through 我的 still passes, and all TV tests pass.
* **Branch**: `fix/tv-m13-0a-scroll-levels`
* **Files Changed**: `[MODIFY] lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`.
* **The Fix**: after a move's reveal, `_focusNode` runs a second one on Up and Down with the policy for the other end, and `_ensureVisibleInUserScrollables` has a new `onlyAxis` argument that limits it to horizontal lists. Vertical lists keep their one policy, so the pinned-header and tall-card handling doesn't change.
* **Tests**: 99 TV tests pass, the 97 plus two new ones, and the TV analyze step finds no issues. Without the change, Up leaves the card 140 px past the right edge, and Down leaves one 100 px past the left edge.
* **Device Pass** on `<vm-tv>`, in a `-Pdev` release build with `M13.0a` and this change:
  * `影视`: Up from `查看更多` lands on a card that used to stay cut off, and the row scrolls to show all of it, with the whole ring on screen.
  * 我的, with all four `我的页卡片` sections on: the same keys as bug 1's walk give the same path both ways. After a row was scrolled sideways, Down onto a card cut off on the left scrolled the row back to show it. The setting is back to `我的收藏`, read back on the settings row.
  * `番剧`, with its timeline row, and `search_panel`, 18 and 30 steps: the ring stayed fully on screen at every step.
  * No ANR or crash from the app in the log. No video was played, and the search history is empty again after the one entry this run added.
* **Seen on the Way and Not Fixed**: the side rail on 我的 can skip two items, so search and the bell can't be reached until the page moves. The user added it to the inventory as bug 7, and `M13_BASELINE.md` has the key run and what's known.
  * The same keys do the same on the `M13.0a` build, so `M13.0b` didn't cause it. With the row not scrolled, the rail walks correctly on that build, and a scrolled row on `影视` doesn't trigger it, so the trigger isn't understood.
  * It hasn't been compared with `origin/main`, because bug 1 stops that build reaching the page position. From the code, neither fix changes which target the rules pick, only how far lists scroll, but that's read from the code and not tested.
* **Decision** (the user): `M13.1` starts now, on top of `M13.0a` and `M13.0b`, before they land.
* **Next**: `M13.1`.

---

### [2026-11-01] Milestone M13 (Task `M13.1`): Adapters
* **Status**: ✅ Done. All 99 TV tests pass unchanged, the TV analyze step finds no issues, and a D-pad step runs no more instructions than before.
* **Branch**: `claude/tv-m13-1-adapters-654465`, on top of `fix/tv-m13-0a-scroll-levels`.
* **Files Changed**: `[NEW] lib/tv/adapters/` (eight files); `[MODIFY] lib/tv/tv_navigation.dart`, `lib/tv/tv_focus_layers.dart`, `tool/tv_m13/logging.patch`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. Nothing in `test/` changed.
* **The Move**: `tv_navigation.dart` and `tv_focus_layers.dart` now import only `tv_adapters.dart` and `tv_platform.dart` from this project, and no code in them names an upstream class. An upstream rename now breaks one adapter, not the engine. The two files went from 4,173 lines to 3,586.

| Adapter | Source | Contributes |
| :--- | :--- | :--- |
| `TvSheetAdapter` | `MiniScaffold` / `BottomSheetLayout` | What to hide (`hides`), and reads of a layout and its sheet for the lifecycle the engine still keeps |
| `TvCardAdapter` | Comment and video cards and their embedded actions | Groups (`isGroup`, `isAction`) and roles (`isSecondaryIn`, `isMicroAction`) |
| `TvListTileAdapter` | `ListTile` trailing controls, in both classes | Groups (`isGroup`) and roles (`isSecondaryIn`) |
| `TvPopupAdapter` | Popup routes and overlay dialogs | Layers (`layerProviders`) |
| `TvPlayerHudAdapter` | Upstream's player bars, which `AppBarAni` slides away | What to hide (`isSlidAway`) |
| `TvLoginAdapter` | The login QR tab | `didPushRoute` |

* **The Contract**: `tv_focus_adapter.dart` holds `TvFocusAdapter`, the layer interfaces and three focus-tree helpers the engine and adapters share. It imports only Flutter, and no adapter imports the engine, so there's no import cycle.
* **Design Note, the Hot Paths**: `hides` and `isGroup` run per ancestor per candidate, and `isSecondaryIn` per pair of candidates, so the engine calls the `const` adapters by name and never loops over a list. They're `final class`es with `vm:prefer-inline` on what the walk calls. Only the cold `layerProviders` and `didPushRoute` go through `tvFocusAdapters`. A new source that fits rows, cards, actions, sheets or layers changes an adapter and not the engine. One that needs a new concept still needs an engine change until M13.4's scorer.
* **Left Where It Is**:
  * The inline sheets' lifecycle stays in `_TvNavigationState` for `M13.2`, reading layouts and sheets through `TvSheetAdapter`.
  * The rule chain stays for `M13.4`. It now reads rows, cards and actions. The engine still tests `InkResponse`, `IconButton` and `TextField` to see whether a control is enabled, which is Flutter and not upstream.
  * `Wrap` as a group, and the pinned sliver header handling, are Flutter types outside the six sources.
  * `tv_player_hud.dart` keeps its calls into upstream's player, because M14 owns that file and the plan keeps `M13.1` off it. So `TvPlayerHudAdapter` is small: the slide check is all the engine knew about the player.
* **Names for M13.5**: `ARCHITECTURE.md` and `REVIEW.md` keep the old names until that task's docs pass. `_TvFocusLayer` and `_TvFocusLayerProvider` lost their underscores and moved to `tv_focus_adapter.dart`. `_OverlayFocusLayer`, `_RouteFocusLayer` and `_RouteFocusLayerProvider` moved to `tv_popup_adapter.dart`. `_inspectBottomSheetNode` is `TvSheetAdapter.inspect`, and `_subtreeHasRequestableFocus` is `hasRequestableFocus`. `enclosingListTile`, `enclosingInkResponse` and `enclosingButton` are `enclosingRow`, `enclosingCard` and `enclosingAction`.
* **`logging.patch`**: regenerated, because its context held the removed imports. It has the same six hooks, and the probe file is byte for byte the same.
* **Tests**: 99 TV tests pass with no change to `test/`, and the TV analyze step finds no issues.
* **What the 99 Tests Don't See**: 29 mutants, each breaking one adapter contribution. 14 fail the tests. The other 15 pass all 99: the tile group in either class, the trailing role, sheets' opening and closing states, the body-slot fallback, micro actions, the slid-away check and the login switch. Passing tests prove little on those paths.
* **Differential Trace**: to cover those, a throwaway test drove seeded keys through tiles, cards, slid-away bars, sheets frame by frame, popups, overlay dialogs and the login tab, and logged focus, ring and scroll offsets at every step. Base and branch match on all 68,759 lines. It catches 11 of the 15 mutants. Of the other four, one is dead code and one only changes cost (see below); `trigger not remembered` changes nothing because `_onFocus` already remembers that node; and `no enclosing active sheet` only matters when a replaced sheet's record has no trigger. That last one wasn't exercised, and its code moved verbatim. The test isn't committed.
* **Speed, Machine Code**: the same `--split-debug-info` build of both, disassembled, instructions and direct calls:

| Function | Instructions | Direct calls | Notes |
| :--- | :--- | :--- | :--- |
| `evaluateNode`'s walk | 1,377 → 1,348 | 43 → 43 | No adapter code left out of line |
| `_findVerticalCandidate` | 927 → 927 | 49 → 49 | |
| `_filterOutEmbeddedSecondaryActions` | 376 → 376 | 30 → 30 | |
| `_isEmbeddedSecondaryOf` | 73 → 71 | 5 → 5 | |
| `inDirection`'s closure | 719 → 788 | 60 → 63 | `_isEmbeddedSecondaryOf` now inlines here: one call fewer on the path, with its body in line |
| `_findHorizontalCandidate` | 475 → 541 | 64 → 67 | The same |

  No new loop and no new call on the path. On the per-frame path `_discover` gains five instructions, for its new argument.
* **Speed, Timing** on `<vm-tv>`, `decide` in ms, with the same keys, alternating builds in A-B-B-A order:
  * Home, 8 runs and 991 steps on the final build: mean 0.945 → 0.938, p50 0.92 → 0.94, p90 1.32 → 1.28 (permutation test on run means, p = 0.77).
  * Settings, 音视频设置, 4 runs and 675 steps: mean 0.80 → 0.80, p50 0.78 → 0.79, p90 1.12 → 1.06.
  * Per frame, `engine` p50 over 20 home runs: 19.4 → 19.9 µs (p = 0.81). It follows the time of the session, not the build.
  * The settings runs and the per-frame comparison used builds from before the last change, which only made a role a `bool` instead of an enum. That first version read 5 % slower on home over 12 runs (0.923 → 0.972, p = 0.25). It wasn't proven, but it added a compare per pair of candidates, so it went.
  * Not timed: comments and the video page, which would need a video playing. They rest on the machine code. `<physical-tv>` wasn't used, so the budget's real check is still M13.5's bench.
* **Seen on the Way and Not Fixed**:
  * `_isPrimaryContainer` carries `w is InkResponse` from two copies of the old code. It can't be true: a focus node's context is a `Focus`, and `InkResponse` sits above it. Removing it changes nothing in the tests or the trace.
  * `TvNavigationObserver.didPush` still calls `ModalRoute.of(current.context!)`, the dependency on the focused widget that `R13` removed elsewhere.
  * Upstream's `MiniScaffold` trips a debug-only assert when a sheet replaces an open one. It doesn't exist in a release build.
* **Device Pass** on `<vm-tv>`: 20 home and 4 settings runs, D-pad keys plus Select on the rail, the gear and a settings pane, with a screenshot before each. No video was played and no setting changed. `PiliPlus TV dev` is left on a build of this branch without the probe.
* **Next**: `M13.2`, on the user's go-ahead. It reworks the sheets' lifecycle, and the 99 tests don't pin those opening and closing states, so the trace's sheet scenes should become real tests first.

---

### [2026-11-01] Milestone M13 (Task `M13.1a`): Tests for What the Adapters Carry
* **Status**: ✅ Done. 119 TV tests pass, the 99 plus 20 new ones, and the TV analyze step finds no issues.
* **Branch**: `claude/tv-m13-1-adapters-654465`.
* **Files Changed**: `[MODIFY] test/tv_navigation_test.dart`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code changed.
* **Decision** (the user): the paths `M13.1` found the tests couldn't see get real tests before `M13.2`, because that task reworks the sheets' lifecycle.
* **The Tests**, in the group `paths the adapters carry (M13.1a)`, which CI runs with no workflow change:

| Path | Tests |
| :--- | :--- |
| `ListTile` trailing controls, material and upstream | Right onto a button and back, Right onto a switch and back, and Up and Down staying on the tiles: 6 tests |
| A `⋮` over a card | Up and Down land on the card, also from a narrow control right above the `⋮` |
| A player bar slid out of its box | A list inside it stays out of reach until it slides back |
| The login QR tab | Controller registered first, or a frame late, or never, and another route leaves the tab alone |
| Inline sheets | Takes focus while opening, opened late from outside it, gives focus back as it starts closing, takes no keys while closing, closed while still opening, trigger gone with something left in the body, and with nothing left |

* **Checks**:
  * 25 of the 29 mutants from `M13.1` now fail a test, up from 14. The two tests that first missed theirs show why such a check matters. A full-width card hides the `⋮` rule, because the card under it is the nearer centre anyway. And `isAnimatingOpen` turned out to keep a late sheet from waiting out the 12-frame empty probe, about 200 ms, which an ordinary open never shows.
  * All 119 also pass on the engine from before `M13.1`, so they pin existing behavior and not something the refactor introduced.
  * No line of an existing test changed: the diff to the test file only adds lines.
* **Still Invisible**, the same four as in `M13.1`:
  * `no enclosing active sheet`: the guard only matters for a replaced sheet whose record has no trigger, and from the code the node it would save is gone by then.
  * `all subtrees requestable`: only changes cost, because the probe after it finds nothing either.
  * `trigger not remembered`: `_onFocus` already remembers that node, and the layer stack restores it anyway.
  * `drop the InkResponse check`: dead code, listed in `M13.1`.
* **Not Pinned, on Purpose**:
  * Right onto a `⋮`: that's bug 3, so the expected path belongs to M13.3 and the fix to M13.4.
  * One sheet replacing an open one: upstream's `MiniScaffold` trips a debug-only assert there, so a widget test fails on the assert. The trace in `M13.1` covered it and matched. `M13.2` should watch this path, because it has no test.
* **Device Pass**: none needed. No app code changed.
* **Next**: `M13.2`, on the user's go-ahead.

---

### [2026-11-04] Milestone M13 (Task `M13.2`): One Reconcile Loop, Inline Sheets on the Layer Stack
* **Status**: ✅ Done. All 119 TV tests pass unchanged, the TV analyze step finds no issues, a differential trace matches the engine before `M13.2` line for line, and a D-pad step runs the same machine code as before.
* **Branch**: `claude/tv-m13-2-reconcile-7332fc`, on top of `main` after `v2.2.0-fork.5907`. It lands through its pull request, and landing it publishes a release: the release job merges upstream first.
* **Files Changed**: `[MODIFY] lib/tv/tv_navigation.dart`, `lib/tv/tv_focus_layers.dart`, `lib/tv/adapters/tv_focus_adapter.dart`, `lib/tv/adapters/tv_sheet_adapter.dart`, `tool/tv_m13/logging.patch`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. Nothing in `test/` changed.
* **One Reconcile Pass**: `_reconcile(pass)` in `_TvNavigationState` is now the only place that moves focus or the ring after an event. Its steps always run in one order: layers (modal, then the inline sheets) → whether the focused node is still valid → recovery → reveal → ring. A pass carries its reason, which picks the steps:

| Reason | Trigger | Steps |
| :--- | :--- | :--- |
| `focus` | The focus listener, and app resume | All five |
| `layers` | A frame found a modal layer opening, closing or losing focus | Layers |
| `sheets` | A frame found an inline sheet with work | Layers, then validity and recovery |
| `scope` | A frame found focus resting on a scope | Layers, then validity and recovery |
| `invalid` | A frame found the focused node out of reach | Layers, then validity and recovery |
| `select` | Select with nothing reachable focused | Layers, then recovery, at once |
| `scroll` | A scroll notification | Validity, at once; the focus change it causes brings the rest |
| `ring` | A frame found the ring out of date | Ring |

  These replace seven post-frame closures in `_syncFocusRectAfterLayout`, the closure in `_onFocus`, and the recovery code in `_handleKeyEvent` and `_handleScrollNotification`. `_focusSyncScheduled` and `_rectSyncScheduled` became `_passPending` and `_ringPending`, with the same rules: the first request of a kind wins until it runs. Each recovery keeps the rules its trigger had, as a branch of step 3, for M13.4 to replace with the scorer and column memory.
* **The Frame Check**: layout can move the focused node with no event (a scroll animation, a list that grows, a sheet that slides), so a persistent frame callback stays. It's now `_onFrame`, a check that reads a few cheap signals and asks for a pass when one changed. It never asks for a frame itself, so a still screen costs nothing, and per-frame work happens only while something else animates. This is how "it replaces the per-frame callback" was read, and the user agreed to it in the plan.
* **Inline Sheets as a Non-Modal Layer**: the sheets' lifecycle moved out of `_TvNavigationState` into `_TvSheetLayers`, which `_TvFocusLayerStack` owns next to its modal records. `stack.reconcile()` runs the modal layers, then the sheets, as `_reconcileFocusLayers` did. Each tracked sheet is a `TvSheetLayer` (`tv_sheet_adapter.dart`), a `TvFocusLayer` with the new `isModal` set to `false`: it covers only its layout's body, which the adapter's `hides` keeps out of reach, focus moves in once (also when its content mounts late) unless the user went elsewhere first, nothing pulls focus back, and focus goes back to the trigger as soon as it starts closing. The modal stack's `occludes` still loops over modal records only. The lifecycle code moved with its rules unchanged; `_TvSheetRecord` now holds the layer instead of the sheet widget.
* **The Status Listener**: a `TvSheetLayer` listens to its sheet's `AnimationController` and marks the sheets dirty on each status change. That's what lets a frame skip the sheets' bookkeeping (the walk up the focused node's ancestors, and the loops over tracked and known layouts) while every tracked sheet is settled and nothing changed. A skipped frame still checks, cheaply, that each tracked sheet is still the one in its layout, that no known layout shows a new sheet, and that every sheet layout around the focused node shows the same sheet in the same state. Focus changes, registrations and passes mark the sheets dirty too. Closing still gives focus back on the same frame as before: the listener wakes the bookkeeping, and the pass runs at the end of the frame, as the old per-frame check did.
* **What Stayed the Same**: the rule chain and `inDirection`, `evaluateNode` and the traversal cache, the adapters' hot-path calls, `findRecoveryFocus` and `findFirstFocus`, the 45 ms repeat throttle, `_ensureVisibleInUserScrollables` with the bug 1 and bug 5 fixes, the 12-frame empty probe, the 500 ms settle window, the popup and overlay providers, and `TvNavigationObserver`. M7's one-frame ring wait on steps that scroll stays, so the baseline's 55 ms limit for scrolling steps isn't attempted here. Bugs 2, 3, 4, 6 and 7, the dead `InkResponse` check and `didPush`'s `ModalRoute.of` are untouched.
* **One Assumption**: a skipped frame relies on the focused widget keeping its ancestors. If a `GlobalKey` moved the focused widget into or out of a sheet's slot with no focus change, the bookkeeping would only see it on the next event. Nothing in the app was found to do that.
* **Tests**: 119 TV tests pass with no change to `test/`, including the `paths the adapters carry (M13.1a)` group, and the TV analyze step finds no issues.
* **Differential Trace**: the `M13.1` trace test was lost with its worktree, so a new one was written and not committed. It drives seeded keys, Select, Back, scrolls, page switches, unfocus and app resume through four sets of scenes, and logs the focused node, the ring, every scroll offset and whether a frame is scheduled after every frame:
  * tiles, cards with a `⋮` over them, both `ListTile` classes, a two-page `PageView`, and cards removed by Select (10 seeds);
  * a player bar sliding in and out (4 seeds);
  * inline sheets frame by frame, 18 frames per action (16 seeds): a plain sheet, a second layer with its own `MiniScaffold` and a third layer inside it, content that mounts late, a sheet with nothing focusable, a sheet opened late from the left column, the trigger removed while it's open, a popup menu over the page, and **one sheet replacing an open one**, the path no test covers;
  * routes pushed and popped, a dialog route and a `SmartDialog` overlay (6 seeds);
  * fixed scenes for the frame skip, in four sheet seeds: a second layer opened by code inside an open sheet, around the focused node, a sheet opened over an open one by code while focus is outside it, and focus asked for behind an open sheet.

  Base and branch give the same 27,200 lines, byte for byte, and base gives the same lines on a second run.
* **Mutants**: one break at a time, each run against the 119 tests and the trace (`M13.1`'s script, extended):
  * The 29 from `M13.1` give the same result as in `M13.1a`: 25 fail a test, and the same four change nothing either can see (`no enclosing active sheet`, `all subtrees requestable`, `trigger not remembered`, the dead `InkResponse` check).
  * 29 new ones break the pass, the sheet layer and the frame skip. 12 fail a test or change the trace, among them: no restore to the trigger, no body fallback, a replaced sheet keeping its promotion, the focus pass skipping the reveal, the frame's out-of-reach recovery dropped, select ignoring a pending scroll recovery, the frame skip ignoring its dirty flag, and **the sheet's status listener not reporting**, which the trace catches.
  * Eight change nothing either can see, on paths the old engine had: a scroll's unfocus, remembering the focused node, the scope branch clearing the ring, the sheets pass's own recovery, app resume clearing the pending flags, dropping nested sheets on close, and noting a user who left a sheet waiting for content (twice: the note itself, and the layer's `contains` it uses). The first seven, broken the same way on the engine before `M13.2`, are just as invisible, so these are old blind spots, not new ones. They moved without change.
  * The other nine are in the frame skip and the pass flags. The skip's single checks (tracked sheets, known layouts, the layouts around focus, the focused node, and settling only when every sheet is settled) each change nothing alone, because they cover each other. Tracked, known and around switched off together change the trace at the second-layer scene above. Setting the dirty flag on a focus change or on a pass also duplicates the focused-node check, and turning both off changes nothing either can see. `ring shares the pass flag` and `never skips` change nothing too; the second shouldn't.
* **Speed, Machine Code**: the same `-Pdev` `--split-debug-info` builds of both, with the probe, disassembled. Instructions and direct calls:

| Function | Instructions | Direct calls | Notes |
| :--- | :--- | :--- | :--- |
| `evaluateNode` and its closures | 1,768 → 1,768 | 70 → 70 | |
| `_findVerticalCandidate` | 927 → 927 | 49 → 49 | |
| `_findHorizontalCandidate` | 541 → 541 | 67 → 67 | |
| `_filterOutEmbeddedSecondaryActions` | 376 → 376 | 30 → 30 | |
| `_isEmbeddedSecondaryOf` | 71 → 71 | 5 → 5 | |
| `inDirection` and its closures | 875 → 875 | 71 → 71 | |
| `isEffectivelyFocusable` (both) | 15 → 15, 20 → 20 | 2 → 2, 4 → 4 | |
| `_computeFocusedRect` | 202 → 202 | 17 → 17 | |
| `_TvFocusLayerStack.occludes` | 71 → 81 | 5 → 5 | With no layer open, the path is the same instructions. With a dialog or popup open, each record costs one class-id compare more |
| Per frame: `_syncFocusRectAfterLayout` and its helpers → `_onFrame`, `frameHasWork` and its helpers | 1,308 → 844 | 102 → 63 | Smaller, because the passes left it. With no sheet in play, a frame makes one call more (`frameHasWork`) |
| Per focus change: `_onFocus` and its closure → `_onFocus`, `_requestReconcile`, `_reconcile` | 552 → 611 | 55 → 60 | One call more per focus change |
| `_handleScrollNotification` | 106 → 37 | 12 → 4 | Its body moved into the pass: two calls more per notification |

  The D-pad decision runs the same machine code. `occludes` first came out at 107 instructions with four calls more, because the compiler inlined the sheet layer's `occludes` into the modal loop, where a sheet never is. `TvSheetLayer.occludes` is now `vm:never-inline`, which leaves the one compare.
* **Speed, Timing** on `<vm-tv>`, `decide` in ms and `engine` per frame in µs, with the same keys as `M13.0`, alternating builds in A-B-B-A order, on the final builds:
  * Home, 8 runs and 491 steps each: mean 0.967 → 0.980, p50 0.97 → 0.98, p90 1.27 → 1.28, p99 1.46 → 1.46 (permutation test on run means, p = 0.80). `engine` p50 14.0 → 14.0.
  * Settings, 音视频设置, 4 runs and 334 and 336 steps: mean 0.841 → 0.790, p50 0.87 → 0.80, p90 1.06 → 1.02. `engine` p50 12.5 → 13.0.
  * Both follow the time of the session more than the build: home's base runs went from 0.885 to 1.016 over the session. The `decide` machine code is the same, so neither difference is the change.
  * Not timed: comments and the video page, which need a video playing, and a frame with a sheet open. They rest on the machine code. Timing wasn't repeated on `<physical-tv>`.
* **Device Pass** on `<vm-tv>`: the 12 timing runs, then the clean branch build: the home grid and the side rail with D-pad keys, then 我的 → the gear → 音视频设置 → the right pane, `CDN 设置` opened and closed with Back (focus went into the dialog, moved inside it, and came back to `CDN 设置`; the setting stayed 备用URL). A screenshot came before each Select. No video was played and no setting changed. `PiliPlus TV dev` is left on a build of this branch without the probe, and the emulator is stopped.
* **Device Pass** on `<physical-tv>` (32-bit `-Pdev` builds of the base commit and of this branch, without the probe):
  * Two fixed D-pad walks over the home grid from a fresh start, 23 and 18 keys: into the tabs, down the grid as it scrolls, Left across columns and onto the rail, up the rail to the avatar, back along the tabs, and Down from `影视`. A screenshot after every key, on both builds. The ring lands on the same item at every step in both, although the feed shows other videos on each start.
  * In the free walk before them, Right from a top-row card half under the tab bar went to `影视`, Down from `影视` went to the left column, and one Left went to the rail. The fixed walks give the same moves on base, so they come from the old rules, not from `M13.2`. They're left for M13.3's recorded paths and M13.4.
  * On this branch: 我的 → the gear → 音视频设置 → the right pane, then `CDN 设置` opened with Select, Down and Up inside the dialog, and closed with Back. Focus stayed in the dialog while it was open, came back to `CDN 设置`, and the setting stayed 备用URL.
  * The dev app there is signed in now, so only arrow keys were used away from those Selects, and there was a screenshot before each Select. No video was played and no setting changed. `PiliPlus TV dev` is left on this branch's build and stopped, the TV is on its home screen, and nothing was pushed to it.
* **Next**: `M13.3` (recorded D-pad paths), on the user's go-ahead.

---

### [2026-11-04] Milestone M13 (Task `M13.3`): Recorded D-Pad Paths
* **Status**: ✅ Done. 144 TV tests pass: the 119 from before, unchanged, and 25 recorded paths, 13 of them known failures. The TV analyze step finds no issues.
* **Branch**: `claude/tv-m13-3-paths-36ae14`, on top of `main` after PR 17 (`M13.2`) and the upstream merge after it.
* **Files Changed**: `[NEW] test/tv_path_harness.dart`, `test/tv_paths_test.dart`; `[MODIFY] test/tv_player_hud_test.dart` (lines added only), `.github/workflows/tv-checks.yml` (analyze and test the new files), `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. No app code changed, and nothing in `lib/tv/`.
* **How a Path Works** (`tv_path_harness.dart`): a path is a start node and a list of steps, each a key (the arrows, Select, or Back as the system back button) and the label of the node focus should land on. After each step the replay checks the focused node, that the ring is drawn on it, that all of the ring is on screen, and that the node isn't cut off by any list around it. Where more than one landing is right, a step lists them with `|`; there are four such steps, noted below. The expected path is the correct one, including the inventory's fixes.
* **Known Failures**: a `KnownFailure` names its bug and the step that goes wrong, and either where the old rules land (`landsOn`) or that they land on the right node but leave it cut off (`cutOff`). The replay checks every step before it as usual, then checks that this step goes wrong in exactly that way. If the bug is fixed the test fails with "no longer shows: make it an ordinary step", and if it goes wrong some other way it fails too. So the old scorer keeps passing, and M13.4 drops each `KnownFailure` as its scorer fixes that step. Each test's name starts with `[known failure: bug N]`.
* **The Scenes**: the real pages need GetX controllers, Hive and the network, so each scene copies its page's layout at the TV's logical size, 960×540, with the real containers where they're cheap: `NavigationRail` with the avatar, bell and search above it, the scrollable `TabBar`, `ExtendedNestedScrollView`, `SimpleScaffold`, `MiniScaffold`, upstream's `ListTile`, `SelectDialog`, `SliderDialog`, the home grid's `SliverGridDelegateWithExtentAndRatio` at the TV's card width, and the real `TvPlayerHud` with the HUD tests' fakes. Cards copy `VideoCardV`, `VideoCardH` and `VideoCardHLater`, comments copy `ReplyItemGrpc`. The video page's paths are in `tv_player_hud_test.dart` because the fakes are there.

| Screen | Paths | Known failures |
| :--- | :--- | :--- |
| Home grid with the rail | Columns and rows, Left from the first column onto the rail, Up onto the tabs; the rail from `首页` to the avatar and back | Bug 8: Right and Left from a card cut off by the tab bar land on `直播` and `影视`. Bug 10: Right onto a card cut off at the top and Left onto one cut off at the bottom leave it cut off. Bug 9: Down from a tab lands on the row's first card, after leaving from another card and with no card to return to |
| 我的, four sections | Down and Up through every section as the page scrolls (bug 1), a row walked to its end and back (bug 5) | Bug 7: with 观看记录 scrolled sideways, Up from `首页` skips search |
| User page | A tab's list walked down and up as the header folds away | Bug 6: Up from the first row stays there |
| Settings | The categories end to end; `SelectDialog` and `SliderDialog` opened, walked and closed with Back onto their tiles | Bug 9: Left from a setting lands on the category level with it, not the one it came from |
| 稍后再看 | Columns, and Right onto a card's `×` | Bug 4: Up from a `×` in the right column lands on the left card of its row. Bug 2: Down from the last card doesn't reach `播放全部` |
| Video page, split view | The quick strip, the introduction's actions, Right into the related list, Up onto its tabs | Bug 3: Right from a related card doesn't reach its `⋮` |
| Comments | The first layer and its actions, `评论详情` and `对话列表` opened from it, Back to each trigger | Bug 2: Down from the last comment doesn't reach the reply button |
| Player HUD | `播控` opens it, the D-pad walks its pills and the progress bar, Back closes it | None |

* **The Three Moves From `<physical-tv>`**, decided with the user:
  * Right from a top-row card half under the tab bar went to `影视`: wrong, reproduced in the scene, and it's bug 8. The rule measures the card by its whole rect, and a tab just past the card's edge counts as nearer than the next card.
  * Down from `影视` went to the left column: wrong by the user's decision. Down should return to the card focus left the grid from, and with nothing to return to, go to the card under the tab. It's bug 9, M13.4's column memory, and the same rule makes Left in settings return to the wrong category.
  * One Left from the grid went to the rail: not reproduced. In the scene, Left steps one column at a time, also from a card cut off at either edge, and reaches the rail only from the first column. That path passes.
* **Found While Recording**:
  * **Bug 10**: Left and Right onto a card cut off along its vertical list don't reveal it, the vertical counterpart of bug 5. `M13.0b` deliberately left Left and Right with one policy.
  * **Bug 7's likely cause**: the scene reproduced it. The first card of the row scrolled sideways sits under the rail, at x −114 to 66, over search and the bell, and `_filterOutEmbeddedSecondaryActions` drops a small button inside any candidate's rect before the off-screen card itself is dropped. Not proven on a device.
* **Steps With More Than One Right Landing**: Up from a card that every tab sits over (any tab); Up from the user page's first row (the tab focus left from, or the tab that's showing); Up from a `×` in bug 4 (the `×` or the card above); Back from the HUD (the strip's first pill, as today, or its trigger `播控`).
* **Kept as Today, by Design**: a second-layer sheet puts focus on its close button first, as M9 decided. `SelectDialog` lands on its first option, so the path selects the first value, where the first and the chosen option are the same. Neither is in the inventory.
* **Checks**: `flutter test --no-pub test/tv_navigation_test.dart test/tv_player_hud_test.dart test/tv_paths_test.dart` passes 144; no line of an existing test changed, only lines added to `tv_player_hud_test.dart`. The TV analyze step, with the two new files added, finds no issues. CI's `tv-checks.yml` now analyzes and runs them.
* **Limits**: the scenes copy the pages' layout; they aren't the pages. A path can pass in a scene and fail on the device if a page differs, as bug 7's two runs show. No device run was needed or done.
* **Next**: `M13.4` (scoring function and column memory behind a flag), on the user's go-ahead.

---

### [2026-11-04] Milestone M13 (Task `M13.4`): Scoring Function & Column Memory, Behind a Flag
* **Status**: ✅ Done. Under the new scorer all 25 recorded paths pass with no known failures, and all 119 older tests pass unchanged. The rule chain stays the default and still passes with the 13 known failures. 152 TV tests pass under each scorer: the 144 from before and 8 new ones. On `<vm-tv>`, `decide` p90 under the scorer is 1.46 ms on home and 1.12 ms in settings, under the 1.75 ms stand-in for the budget. The TV analyze step finds no issues.
* **Branch**: `claude/tv-m13-4-scorer-3c490b`, on top of `main` after PR 18 (`M13.3`). It lands through its pull request, and landing it publishes a release.
* **Files Changed**: `[NEW] lib/tv/tv_focus_scorer.dart` (a part of `tv_navigation.dart`); `[MODIFY] lib/tv/tv_navigation.dart` (lines added only: the flag, the dispatch in `inDirection`, the bug 10 reveal, the overlay), `test/tv_path_harness.dart` (`walkPath` ignores `known:` under the scorer), `test/tv_paths_test.dart` (lines added only), `.github/workflows/tv-checks.yml`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/M13_BASELINE.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. `tv_player_hud.dart` isn't touched.
* **The Flag**: `TvFocusTraversalPolicy.scorer`, `TvFocusScorer.rules` or `TvFocusScorer.scored`. It defaults to `rules`, unless a build or test run passes `--dart-define=TV_FOCUS_SCORER=scored`. Tests can set it while the app runs. `inDirection` builds the same candidate list for both and hands it to one or the other, so the timing probe's `decide` covers both. Recovery, first focus and the reconcile loop are unchanged. M13.5 adds the hidden switch.
* **The Snapshot**: built once per decision from the candidates `inDirection` already collects. Each candidate gets:
  * **Its rect.** Along a list it shares with the focused node it keeps its whole rect, because it gets scrolled into view. Along any other list, or with no list, it must show as the rule chain asks (its centre inside, or half the list), and is clipped to that list and the screen. A node that doesn't show is dropped first, before anything else looks at it.
  * **Its lists and its role.** An action belongs to the card or tile it's inside in the focus tree. A small action also belongs to the visible part of a card it's laid over.
  * **The focused node's own measure.** It's measured by its visible part, so a card cut off by its list no longer reaches into the tab bar.
* **The Score** (lower wins), over candidates past the focused node. A candidate sharing more than half its height with the focused node (its width, for Left and Right) is level with it, so it doesn't count as above or below.
  * **The terms**: the gap along the move; the gap across it; how much of the narrower rect misses the other (weight 100 on Up and Down, 600 on Left and Right, where a level node comes first as in the rule chain); 1,000 for each group around the focused node that the candidate isn't in; and a small tie-break. The tie-break is reading order for a candidate wholly under a wider focused node on Up and Down, so a header leads to the start of its row; otherwise it's the offset between centres.
  * **What's left out**: actions of other cards.
  * **A floating control**: one over the focused list (in neither that list nor a list nested in it) counts as lying just past the list's end, so it's reached once nothing in the list is left in that direction.
  * **Up inside the focused list**: measured by scroll order, so a pinned or floating header is placed where it sits in the list, as in the rule chain.
* **Moves Inside a Tile or Card**: kept as the rule chain makes them.
  * Right from a tile reaches its trailing control, and Left comes back.
  * Left and Right move between a card's buttons, and Left from the first returns to the card.
  * Right from a card reaches its own buttons only when nothing lies past it. A `⋮` laid wholly over its card counts as one of them, as in `VideoCardH`.
* **Column Memory**: per group, for lists and tab bars. A group is a list the user can scroll, a `TabBar`, a `NavigationRail` or a `FocusTraversalGroup`. All of them count in the cost of leaving, but only lists and tab bars keep a memory. The plan named lists and `FocusTraversalGroup`. The tab bar was added because the user page's tab bar isn't a list. The rail was added because leaving it has to cost, or Up from `首页` goes to a card up and to the right.
  * **No memory for the rail**: on `<vm-tv>` the rail remembered the avatar, which has focus at start-up. So every Left from the grid went to the avatar, and the timing run parked there, where Left and Up do nothing. The overlay showed it. The rail is a menu, so Left now lands level with the card, as in the rule chain and M13.3's home path. A `FocusTraversalGroup` keeps no memory either.
  * **Saving**: at each scored decision, every group around the focused node remembers it.
  * **Restoring**: when the winner is in groups the focused node isn't in, the outermost of them is checked. If it remembers a node that's still a candidate in this direction and shows on screen, that node wins instead.
  * **What it doesn't see**: memory is written only on D-pad moves, not on Select, touch or recovery.
* **Bug 10**: on Left and Right, under the scorer, `_focusNode` reveals a second time along the vertical list, with the policy for its other end, as `M13.0b` does for rows on Up and Down. It's skipped for a node taller than the list, so tall cards and pinned headers keep the one policy.
* **How Each Bug Is Fixed**:

| Bug | What fixes it |
| :--- | :--- |
| 2 | A floating control counts as just past the end of the list under it |
| 3 | A `⋮` laid wholly over its card counts as the card's own |
| 4 | A candidate level with the `×` isn't above it |
| 6 | No rule asks for a target's list to be above or below the focused one |
| 7 | A card scrolled out of its row is dropped before it can own the rail's buttons, and it owns only by its visible part |
| 8 | The focused card is measured by its visible part, and leaving the grid costs |
| 9 | Column memory, and the centre offset when there's nothing to return to |
| 10 | The second reveal on Left and Right |

* **The Debug Overlay**: `--dart-define=TV_FOCUS_SCORES=true` (or `TvFocusTraversalPolicy.debugRecordScores` in a test) keeps each decision in `debugLastDecision`. A second `CustomPaint`, under the ring so the ring stays the last painter, outlines each candidate with its score, or with why it was dropped: `off` (doesn't show), `dir` (not in the direction) or `sec` (another card's action). The winner is green, and marked `(memory)` when memory chose it. Without the define it isn't built, and the scorer keeps no scores. With it on, all 151 tests still pass under the scorer.
* **Tests**:
  * The given command passes under the rule chain. The same command with `--dart-define=TV_FOCUS_SCORER=scored` passes under the scorer, where `walkPath` drops each `KnownFailure`. CI runs both.
  * Eight new tests in a `scorer and column memory (M13.4)` group in `tv_paths_test.dart`. One checks that the rail keeps no memory, so Left from the grid lands level with the card after focus left the rail from the avatar (it fails without that change). The others are: switching the flag while the app runs; memory kept while moving along the tabs; memory skipped once its card is scrolled out of view; Left back to the category after moving down the page beside it; Up back to the tab in a tab bar that isn't a list; the overlay's data and painter; and a list nested in the focused list, entered in order rather than passed over like a floating button (it fails without that check). No existing test line changed. The harness's `walkPath` changed so it can drop known failures.
* **Mutants**, under the scorer, one at a time, each run against all the TV tests. All 15 fail at least one test: the focused node unclipped; ownership by whole rects; no memory; no floating controls; no level rule; every `⋮` counted as the card's own; no tab bar or rail groups; every group costing; Up not by scroll order; the Left and Right overlap weight at 100; no cost for leaving; no bug 10 reveal; no reading-order tie; no own-button fallback; no moves between a card's buttons.
* **Three Older Tests Shaped the Weights**: none had to change.
  * The account dialog needed the nearest row to beat a far node that overlaps, so the overlap weight on Up and Down is 100.
  * A reply card's header isn't a button, so Right from a card looks only at its buttons, as in the rule chain.
  * A floating sort header in the comments needed scroll order on Up and the level-first weight on Left and Right.
* **Decided While Building, to Check With the User**:
  * **The home grid's `⋮` stays out of reach.** `VideoCardV`'s `⋮` hangs past the card's corner, and M13.3's home path records Right from the last column as staying put, so only a `⋮` wholly over its card counts as the card's own. The related list's `VideoCardH` `⋮` is reached (bug 3).
  * **With no memory, Up from the user page's first row lands on its first tab (`主页`).** It doesn't land on the one that's showing. The path allows either the tab focus came from or the showing one, and with memory it gets the one focus came from.
* **Speed**, measured locally in the widget tests (JIT, on the development Mac), so these are relative only. Each decision was run 20 times in place over every path and older test, with both scorers.
  * The scoring step itself takes 11–17 µs at p50 and 40–54 µs at p90, against 3–9 µs and 15–32 µs for the rule chain.
  * All of `decide` takes 202–463 µs at p50 and 737–857 µs at p90 under either scorer, by test file. The two scorers differ less than runs of the same one.
  * So the scorer adds a few percent to `decide`. Nearly all of `decide` is the walk over the scope's nodes before either scorer runs, which M13.4 didn't change. M13.4 isn't the speed fix the budget asks for: the comments run's `decide` p90 of 7.65 ms on `<physical-tv>` would need that walk made cheaper.
* **Limits**: the weights were tuned on the recorded scenes and the older tests, which copy the pages but aren't the pages. M13.5's device pass is where a page that differs would show.
* **Timing on `<vm-tv>`**: the user's go-ahead came after the commits above. Two `-Pdev` release builds of this branch with `tool/tv_m13/logging.patch`, the same source with and without `--dart-define=TV_FOCUS_SCORER=scored`, installed in turn.
  * Home ran in B-A-A-B order twice, eight runs of 120 s with M13.0's keys. Settings (音视频设置, the right pane) ran B-A-A-B, four runs of 90 s. Each home run started from a fresh launch with the ring on the first card, and each settings run on `CDN 设置`, each checked by screenshot. `decide` in ms:

| Run | Scorer | Steps | Mean | p50 | p90 | p99 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Home | Rule chain | 657 | 1.096 | 1.14 | 1.49 | 1.78 |
| Home | Scorer | 650 | 1.005 | 1.01 | 1.46 | 2.23 |
| Settings | Rule chain | 338 | 0.815 | 0.80 | 1.09 | 1.41 |
| Settings | Scorer | 337 | 0.874 | 0.87 | 1.12 | 1.55 |

  * Run means on home: rule chain 1.138, 0.957, 1.128, 1.165; scorer 1.099, 0.977, 0.955, 0.988 (permutation test, p = 0.14). In settings: rule chain 0.823, 0.808; scorer 0.884, 0.864 (p = 0.33, the smallest possible with two runs each). Neither difference is clear of the noise. M13.2 measured home at p90 1.27–1.28 ms in its session, so the session moves the numbers about as much as the build does. `engine` per frame is 12–26 µs in every run.
  * Both are under the 1.75 ms stand-in for the budget's 6 ms on `<physical-tv>`. Comments and the video page weren't timed, because they need a video open. That's where the budget fails today, and M13.4 doesn't change the shared walk that dominates there.
  * A first scorer run (discarded) found the rail's memory problem above. After the fix the scorer moved on 162–164 of the run's keys, against 163–166 for the rule chain.
  * **On the device**: only arrow keys away from navigation. Select was pressed on the 我的 rail item, the gear and 音视频设置, each after a screenshot. No video was played and no setting changed. The old rules can't go Up from 我的's user card to the header buttons (the gear row), so they were reached from the top of the rail. That's a case like bug 6 that the scorer handles; it isn't in the inventory.
  * `PiliPlus TV dev` is left on a build of this branch without the probe, with the rule chain as default. The emulator was synced and stopped.
* **Timing and Walks on `<physical-tv>`**, at the user's request, on 32-bit `-Pdev` release builds of the same source as on `<vm-tv>`, with the probe. Thermal status was 0 throughout. The same orders, keys, starts and screenshot checks as on `<vm-tv>` were used. `decide` in ms:

| Run | Scorer | Steps | Mean | p50 | p90 | p99 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Home | Rule chain | 619 | 3.285 | 3.33 | 4.07 | 4.79 |
| Home | Scorer | 609 | 3.467 | 3.36 | 4.28 | 6.64 |
| Settings | Rule chain | 316 | 2.316 | 2.28 | 2.86 | 3.20 |
| Settings | Scorer | 316 | 2.458 | 2.44 | 2.95 | 3.52 |

  * **Home run means**: rule chain 3.294, 3.268, 3.289, 3.288; scorer 3.513, 3.427, 3.428, 3.499. Every scorer run is slower than every rule-chain run (permutation test, p = 0.03, the smallest possible with four runs each). So on the TV the scorer costs about 0.18 ms a decision, 5–6 %, which `<vm-tv>`'s noise hid. Settings shows the same direction (+6 % mean). `engine` per frame is 60–83 µs in every run.
  * **Against the budget**: `decide` p90 stays under 6 ms on both screens, and p99 under 16.7 ms. The rule chain's home p90 today is 4.07 ms, against 3.48 ms on the M13.0 bench day, so the TV runs slower today than then. Comments and the video page weren't timed: they need a video open, and the comments run is where `decide` misses the budget today.
  * **Where the extra time likely goes**: the scorer walks the focused node's and the winner's ancestors to the root to find their groups, and looks up group rects per candidate. That's a lead for M13.5, not measured.
  * **Walks** on the scorer build, with a screenshot after every key (28 keys over two walks, from a fresh start on home):
    * Down ×3, Up, Right ×2, Left ×2, Up, Down, Right ×4, Down, Up, across rows partly under the tab bar. Every card the ring landed on was scrolled fully into view (bug 10), and Right or Left never landed on a tab (bug 8).
    * Right to card 0.1, Up to the tabs, then Down back to card 0.1 (bug 9). Up again, Right along the tabs to 分区, and Down still returned to card 0.1. Left ×2 to the rail landed on `search`, the rail item level with the first card, and Right returned to card 0.0. Up from card 0.1 landed on `直播`, the first tab over the card, not the one straight above it. M13.3's path allows any tab over the card.
  * **On the TV**: arrow keys only, apart from Select on the 我的 rail item, the gear and 音视频设置 (twice each), each after a screenshot. No video was played and no setting changed. The `m12` folder the run script made in the TV's temp folder was removed. `PiliPlus TV dev` is left on a build of this branch without the probe, with the rule chain as default, and stopped. The TV is on its home screen, and adb was disconnected.
* **Next**: `M13.5` (switch), on the user's go-ahead. The scorer's extra 0.18 ms on the TV is cut there, by the user's decision.

### [2026-11-05] Milestone M13 (Task `M13.5`): The Scorer Is the Default, the Old Rules Behind a Hidden Switch
* **Status**: ✅ Done. The scorer is the default, the rule chain stays behind a hidden switch, and the scorer's extra cost is cut. 159 TV tests pass under the scorer and again under the old rules, and the TV analyze step finds no issues. On `<vm-tv>` the scorer is level with the rule chain, and the device pass there passed. On `<physical-tv>` it's level in settings and on the home steps both rule sets make alike. The bench meets four of the six budget limits and misses `decide` on the comments list, as the rule chain does by more. By the user's decision M13.5 switches anyway, and `M13.5a` takes on the comments list.
* **Branch**: `claude/tv-m13-5-switch-3deaca`, on top of `main` after PR 19 (`M13.4`). It lands through its pull request, and landing it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_focus_scorer.dart` (the cost cuts, the showing tab, comments), `lib/tv/tv_navigation.dart` (the default, the remote sequence, the focused node's groups in `evaluateNode`'s walk, the fit check in the reveal), `lib/tv/tv_platform.dart` (the stored switch and its toast), `test/tv_paths_test.dart` and `test/tv_navigation_test.dart` (lines added only), `.github/workflows/tv-checks.yml`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. `tv_player_hud.dart` isn't touched.
* **The Switch**:
  * `TvFocusTraversalPolicy.scorer` starts from `resolveScorer`: a build's `--dart-define=TV_FOCUS_SCORER=rules` or `scored` if given; otherwise the setting `tvFocusScorer` (`rules` picks the old rules), which `TvPlatform.initialize` reads on a TV; otherwise the scorer.
  * **The hidden switch**: the remote sequence Up, Up, Down, Down, Left, Right, Left, Right, each press within 1.5 s of the last, flips the rules while the app runs, saves the setting and shows `已切换到旧的焦点规则` or `已切换到新的焦点规则`. Each press still moves focus as usual. The setting can also be set through 关于 → 导入/导出设置. The README says how, and asks anyone who needs the old rules to say why, because M13.6 removes them.
  * It's a setting and a sequence, not a build define alone, so a user of a release can switch back without a new build.
* **The Scorer's Cost**, cut with every pick unchanged. A throwaway probe (never committed) wrote each decision of every TV test to a file, the focused node and the winner by rect and label, with the decision repeated 9 or 15 times in place for its timing. The trace was the same before and after each change, under both scorers, in all three test files. Local times (JIT, on the development Mac) are relative only.
  * **Where it went** (p50 per decision, in µs, in `tv_paths_test.dart`): snapshot 3.7, roles 3.9, the focused node's groups 2.3, scoring 1.1, column memory 2.5. The roles step had the heavy tail: in `tv_navigation_test.dart` a focused button's search for its card took 3,354 of the step's 4,043 µs over the file, because it measured every focusable focus ancestor, and measuring one walks to the root.
  * **Not done as planned**: recording groups in `evaluateNode`'s walk for every node. It would add type checks to the walk over the scope's nodes for both scorers, which is most of `decide`, to save two walks of one node. Only the focused node's walk records them, and only under the scorer.
  * **The cuts**:
    * The focused node's groups come from its own walk in `evaluateNode` (`isFocusableRecordingGroups`), instead of a second walk to the root.
    * The winner's groups walk stops at the first group it shares with the focused node. Every group further out is around both, so the groups it enters are the same.
    * A focused button's card is looked for only among focus ancestors that can be a card or tile: one walk of the focused node's elements finds the outermost tile or card, and an ancestor above it, whose own widget isn't a card, is passed over without measuring it.
    * The cards a small action can lie over are listed once per decision instead of once per action, the group rects are looked up once per decision instead of once per candidate, and the per-decision map of scores is a flag on each candidate.
    * Bug 10's reveal checks whether the node fits in its own walk over the lists, instead of a separate walk first.
  * **After** (p50 / p90 per decision, µs; sum over each file):

| File | Scorer before | Scorer after | Rule chain |
| :--- | :--- | :--- | :--- |
| `tv_navigation_test.dart` | 12 / 52; 7,373 | 7 / 20; 2,926 | 3 / 31; 2,780 |
| `tv_paths_test.dart` | 18 / 42; 4,072 | 12 / 22; 2,251 | 8 / 22; 1,894 |
| `tv_player_hud_test.dart` | 12 / 44; 1,643 | 8 / 22; 993 | 4 / 14; 518 |

  * By part (`tv_paths_test.dart`, p50): the groups step went from 2.3 to 0.3 µs, memory from 2.5 to 1.1 and scoring from 1.1 to 0.5. The roles step lost its tail (3,354 µs over the navigation file to about 1,280 for the whole step).
  * Bug 10's reveal, which runs inside `decide` on every Left and Right under the scorer (7 of the 11 home keys), took 7 µs at p50 and 16 at p90 per step, against 1 µs with no reveal. The fit check was about 2 µs of that. Folding it into the reveal cut its total by 30 %. Skipping the reveal when it would do nothing isn't done: a pinned header scrolls even when wholly on screen, and telling those apart costs the render walk the reveal makes anyway.
  * **Mutants**, each run against all the TV tests: skipping every owner ancestor, the focused node's walk recording no lists, the fit check inverted, and the containers taken at their whole rect each fail. The winner's walk stopping at its first group passed every test at first: no test entered two nested lists at once. A new test covers it, and it fails now.
* **The Showing Tab** (the user's decision): with nothing to return to, focus coming into a tab bar from one of its own pages (a `TabBarView` with the same controller) lands on the tab that's showing, if that tab lies over the focused node. Otherwise it's the tab the score picked. So Up from the user page's first row reaches the showing tab instead of `主页`. Landing on the showing tab from any page would have changed M13.3's home path, where Up from card 0.0 lands on `直播`, the tab straight above it, so the user picked the narrower rule. Down from `编辑资料` into the tabs still lands on the nearest one.
* **Not changed** (the user's decision): the home grid's `VideoCardV` `⋮` stays out of reach, as M13.3's home path records.
* **Tests**: 7 new, 159 in all.
  * In a new `switch and the showing tab (M13.5)` group in `tv_paths_test.dart`: the starting rules from a define and a setting; the remote sequence, counted only whole and in time; the sequence flipping the rules while the app runs, and back; Up from a tab's first row landing on the showing tab; and two nested lists entered at once returning to the outer one's memory.
  * In `tv_navigation_test.dart`: the setting read from a Hive box, and left unset by the TV defaults.
  * No existing test line changed. CI runs the TV tests under the scorer, then again with `--dart-define=TV_FOCUS_SCORER=rules`, where `walkPath` keeps the 13 known failures.
* **Timing on `<vm-tv>`**: two `-Pdev` release builds of this branch with `tool/tv_m13/logging.patch`, the same source with and without `--dart-define=TV_FOCUS_SCORER=rules`, installed in turn. Home ran in B-A-A-B order twice (scorer first), eight runs of 120 s with M13.0's keys, each from a fresh launch with the ring on the first card. Settings (音视频设置, the right pane) ran B-A-A-B, four runs of 90 s, each started on `CDN 设置`. Every start was checked by screenshot. `decide` in ms:

| Run | Rules | Steps | Mean | p50 | p90 | p99 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Home | Rule chain | 659 | 1.012 | 0.99 | 1.49 | 2.01 |
| Home | Scorer | 652 | 0.962 | 0.95 | 1.46 | 2.11 |
| Settings | Rule chain | 339 | 0.811 | 0.76 | 1.20 | 1.87 |
| Settings | Scorer | 338 | 0.820 | 0.78 | 1.21 | 1.72 |

  * Run means on home: rule chain 1.077, 1.030, 0.916, 1.029; scorer 0.964, 0.945, 1.012, 0.928 (permutation test, p = 0.26). In settings: rule chain 0.831, 0.790; scorer 0.831, 0.810 (p = 0.67). `engine` per frame is 17–33 µs in every run. Both are under the 1.75 ms stand-in, and the difference is inside the noise, as in M13.4. Only `<physical-tv>` showed M13.4's cost, so it decides.
* **Device Pass on `<vm-tv>`**, on a clean `-Pdev` release build of this branch (the scorer, no probe), with a screenshot after every key:
  * **Home**: Down ×3, Up, Right ×2 and Left ×2 across rows partly under the tab bar landed on whole cards and never on a tab (bugs 8 and 10). From a fresh start the ring is on the avatar, and Right lands on `直播`, the tab level with it. After a start through `直播`, Up from card 0.1 returned to `直播` (memory), Right ×2 along the tabs reached `热门`, and Down returned to card 0.1 (bug 9). Left ×2 reached the rail's `search`, the item level with the card, Right returned to card 0.0, and Up returned to `热门`. From a start through the rail, with no tab remembered, Up from card 0.1 landed on `推荐`, the showing tab, which lies over that card.
  * **我的**, with all four `我的页卡片` sections on (a setting put back afterwards): Down walked every section. With `观看记录` scrolled five cards sideways, Down returned to the `稍后再看` card focus had left that row from, Left reached the rail, and Up stepped `我的`, `动态`, `首页`, search, the bell one at a time (bug 7). Right from the avatar returned to the page's last card. Up walked the page back to the user card and on to the header buttons, which the old rules couldn't do in M13.4.
  * **The user page** (Select on the user card): Down reached `编辑资料`, then the tab `收藏` and the content; Up came back through the tabs to `编辑资料`, the stats and search (bug 6).
  * **Settings**: the `我的页卡片` dialog, a slider (`查看大图质量`) and a popup (`主题模式`) each took focus when opened, and Back or `确定` returned it to the tile. Nothing was changed apart from the section setting, which is back to `我的收藏` alone.
  * **稍后再看**: Up from a `×` in the right column stayed in that column (bug 4), Down past the last card reached `播放全部`, and Up returned to the card it came from (bug 2). Back returned focus to the shortcut. No Select inside the list, and it still holds 37 videos.
  * **The switch**: the sequence on a settings page showed `已切换到旧的焦点规则`. After a restart the old rules were on (Right from the avatar went to the header row, as the rule chain does), so the setting was kept. The sequence again showed `已切换到新的焦点规则`, and after a restart Right from the avatar went to the user card again.
  * Not walked: the video page and comments (bug 3), which need a video open.
  * **On the device**: arrow keys, Select only on the 我的 rail item, the gear, 外观设置 and 音视频设置, the user card, the `稍后再看` shortcut and the dialog rows named above, each after a screenshot. No video was played. `PiliPlus TV dev` is left on the clean build of this branch, with the scorer on, and the emulator was synced and stopped.
* **Timing on `<physical-tv>`**, on 32-bit builds of the same source as on `<vm-tv>`, with the same orders, keys, starts and screenshot checks. Thermal status was 0 throughout. `decide` in ms:

| Run | Rules | Steps | Mean | p50 | p90 | p99 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Home | Rule chain | 618 | 3.271 | 3.32 | 4.03 | 4.68 |
| Home | Scorer | 608 | 3.361 | 3.27 | 4.13 | 6.07 |
| Settings | Rule chain | 318 | 2.416 | 2.36 | 2.90 | 3.64 |
| Settings | Scorer | 317 | 2.389 | 2.36 | 2.85 | 3.27 |

  * **Settings**, where both rule sets make the same moves (317 and 318 steps): run means 2.379, 2.452 for the rule chain and 2.368, 2.411 for the scorer (p = 0.67). M13.4 measured the scorer 6 % slower there; now it's 1 % faster, inside the noise.
  * **Home**: run means 3.279, 3.273, 3.254, 3.277 for the rule chain and 3.335, 3.372, 3.323, 3.415 for the scorer (p = 0.03), so +0.09 ms, half of M13.4's +0.18 ms. But the two don't make the same moves on home, so the means aren't like for like. On the keys both move alike, the scorer is level: Right 3.501 ms over 228 steps against 3.530 over 234, and Up 3.088 over 152 against 3.105 over 152. The rest differs: under the scorer, Down scrolls the grid under a ring that stays put 133 times (`moved=0 handled=1`, not timed), against 4 under the rule chain, and Left moves 209 times against 84, because the scorer's Left reaches the rail where the rule chain stops (220 presses with nothing to the left). Plain and scrolling steps are both a little slower, so it isn't the scroll inside `decide` either. Bug 10's reveal still runs on every Left and Right; locally it's about as long as the scoring step.
  * **p99 on home**: 6.07 ms under the scorer against 4.68, a tail from a few steps, still well under one frame.
* **Walks on `<physical-tv>`**, on the scorer build, with a screenshot after every key, from a fresh start on home: Down ×3, Up, Right ×2, Left ×2, Up ×2, Right, Down, Left ×2, Right. Every card the ring landed on was whole, with the grid scrolled to show it (bug 10), and no Left or Right landed on a tab (bug 8). Up ×2 walked back to card 0.0, Left ×2 from the second column reached the rail item level with the card, and Right returned to the card. The showing tab and the other pages were walked on `<vm-tv>` only.
* **The Bench on `<physical-tv>`** (the six M13.0 runs, on both builds the same day): written up in `M13_BASELINE.md`. Under the scorer:
  * Holds: `decide` p90 on home (4.13), settings (2.85) and the paused detail page (5.53); `decide` p99 everywhere but playing comments; `engine` (0.07–0.09); `work` p90 on settings, paused detail and paused comments (8.4, 14.1, 15.0, the last of which failed in M13.0 at 17.8); `total` p90 on plain steps (30.3, 34.8); and `total` p90 on scrolling comments at 53.4, under the 55 ms limit that M13.0 missed at 70.3.
  * Misses: `decide` p90 on paused comments, 6.58 ms against 6 (rule chain 6.72, M13.0 7.65), and `decide` p99 on playing comments, 18.22 ms against 16.7 (rule chain 19.04, M13.0 20.59). Both are in the walk over the scope's nodes, which both rule sets share.
  * **Decision** (the user, 2026-11-05): switch anyway, and add `M13.5a` to make that walk cheaper on the comments list, with its own bench, before M13 is done.
  * **How it ran**: `无痕模式` on (for this session only) before the video, `默认画质` read as `1080P 60帧` and not changed, `BV1kMxM6FECM` opened by link. It resumed near its end, so Left in fullscreen seeked back to about 28 minutes. Escape left fullscreen for the split view. Per build: the related list while playing, comments while playing, Select on `播/暂` to pause (checked with two identical screenshots 4 s apart), comments paused, the related list paused, 120 s each with M13.0's keys. The rule-chain build needed 无痕模式 again after it was installed, and it was checked by the avatar's badge.
  * **Seen on the way**: under the rule chain, Down from the `评论` tab lands on the `最热` sort button, and Up from the share button goes straight to `返回` on the player bar; under the scorer Down lands on the first comment and Up goes to the tab. Neither was timed.
* **On the TV**: arrow keys, Escape on the player, and Select only on the 我的 rail item, the gear, 音视频设置, 无痕模式, the two side tabs and `播/暂`, each after a screenshot. About 16 minutes of video played in all, in `无痕模式`, at 1080P60. No setting changed. Afterwards the clean build of this branch (the scorer, no probe) was installed, which closed the video and ended `无痕模式` (the avatar's badge was gone after a fresh start). The `m12` folder in the TV's temp folder was removed, `PiliPlus TV dev` was stopped, the TV is on its home screen, and adb was disconnected.
* **Next**: `M13.5a` (the shared walk on the comments list), then `M13.6` one release after this lands, unless the hidden switch was needed.

### [2026-11-05] Milestone M13 (Task `M13.5a`): A First Attempt at the Shared Walk, Measured Slower and Reverted
* **Status**: ✅ Done, closed after one attempt by the user's decision (2026-11-05). The attempt kept every pick but made `decide` on the comments list about 20 % slower on `<physical-tv>`, so it was reverted, and nothing of it is on `main`. The two comments limits still miss, so that part of M13's "done when" stays open.
* **Branch**: the attempt and its revert were made on top of PR 20 (`M13.5`) and never pushed. Only this entry and the status lines reach `main`, as a docs-only push, which builds no release.
* **Where the time goes**, from a throwaway probe in the widget tests (JIT, on the development Mac, relative only): the walk over the scope's nodes before either rule set runs is 95 % of `decide`, and `evaluateNode` is about 80 %. Of `evaluateNode`, about 15 % is measuring rects (`localToGlobal`). The rest is the walk itself: each candidate walks its elements to the root with about 20 type checks per element, and candidates in one list share nearly all of that walk.
* **What was tried** (one commit, with a debug `assert` that each new answer equals Flutter's own on every call in the widget tests):
  * An ancestor's render object taken from the one carried up the walk, instead of walking down from each ancestor (`Element.renderObject`).
  * Each render object's transform to the root built once per pass from its parent's, in the same order as `getTransformTo(null)`, so rects are equal to the bit.
  * Whether a render object is hidden off screen (offstage, kept alive, a page not showing) kept per render object for the pass.
  * Every decision of the TV tests picked the same node under both rule sets, all 160 tests passed, and the analyze step found no issues. A new test with two buttons on a kept-alive page failed on a broken memo and passed on the old code.
  * The local probe already showed no gain: `decide` summed over the navigation tests went from 99.2 to 102.6 ms. It was taken to the device anyway, since the TV's costs differ.
* **On `<physical-tv>`** (the user's go-ahead): A = PR 20's head, B = the attempt, 32-bit `-Pdev` release builds with the probe, run A, B, B, A. Comments only (the two limits that miss), 120 s per run with M13.0's keys, `BV1kMxM6FECM` from 27:15 in `无痕模式` at `1080P 60帧`, paused runs checked with two identical screenshots. Thermal status was 0 throughout. `decide` in ms:

| Run | Build | Steps | Mean | p50 | p90 | p99 | Run means |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Comments paused | A (PR 20) | 421 | 5.952 | 5.93 | 6.49 | 7.13 | 5.999, 5.906 |
| Comments paused | B (attempt) | 419 | 7.059 | 6.97 | 7.67 | 8.86 | 6.997, 7.122 |
| Comments playing | A (PR 20) | 375 | 9.774 | 9.25 | 13.40 | 18.03 | 9.583, 9.965 |
| Comments playing | B (attempt) | 374 | 11.826 | 11.38 | 15.54 | 21.53 | 11.603, 12.052 |

  * Every B run was slower than every A run: +1.11 ms paused (+19 %) and +2.05 ms playing (+21 %). The A runs after B matched the ones before, so it isn't the TV drifting.
  * **Why**, most likely: on the TV's 32-bit CPU, a hash lookup and insert per render object, and a 16-double matrix copy for each, cost more than the cheap walks and type checks they replaced. The candidates share most of their ancestors, but the first candidate of each pass still paid for every render object up to the root, and the cache lasts only one pass.
  * **Today's A** (PR 20) misses the same two limits as M13.5's bench: `decide` p90 6.49 ms paused (limit 6) and p99 18.03 ms playing (limit 16.7).
* **What's left**, both bigger than this attempt: fewer element visits, not cheaper ones.
  * **Nearest first**: under the scorer, evaluate candidates in order of their raw distance along the move, and stop once the nearest one left can't beat the best score. It has to keep floating controls, column memory and the showing tab exact, and the rule chain would keep the full walk until M13.6.
  * **Summaries per list**: walk above each list once per pass and combine the result with each candidate's walk below it. That's a rewrite of `evaluateNode`'s state machine, the most central code in the engine.
* **On the TV**: arrow keys, Escape on the player, and Select only on the 我的 rail item, 无痕模式, the `评论` tab and `播/暂`, each after a screenshot. About 9 minutes of video played in all, in `无痕模式` at 1080P60. No setting changed. The TV had gone to sleep before the first run and was woken with `KEYCODE_WAKEUP`. Afterwards the clean `M13.5` build (PR 20) was installed, which ended `无痕模式` (checked by the avatar's badge). The `m12` folder was removed, `PiliPlus TV dev` was stopped, the TV is on its home screen, and adb was disconnected.
* **Next**: `M13.6` (remove the old rules), one release after `M13.5`, unless the hidden switch was needed.

### [2026-11-05] Milestone M13 (Task `M13.6`): The Old Rule Chain and Its Hidden Switch, Removed
* **Status**: ✅ Done. The scorer is the only way a D-pad target is picked. The old rule chain, the hidden switch and CI's run under the old rules are gone. Every decision of the remaining TV tests picks the same node as on `main` before, 153 TV tests pass, and the TV analyze step finds no issues.
* **When** (the user's decision): right after `M13.5` shipped as `v2.2.0.2-fork.5950`, the one release that carries the switch. Nobody needed it, so the next release ships the scorer alone.
* **Branch**: `claude/tv-m13-6-remove-rules`, on top of `main` after `M13.5a`'s docs. It lands through its pull request, and landing it publishes a release.
* **Files Changed**: `[MODIFY] lib/tv/tv_navigation.dart` (about 740 lines out), `lib/tv/tv_focus_scorer.dart` (the `TvFocusScorer` enum; comments), `lib/tv/tv_platform.dart` (the stored switch and its toast), `test/tv_path_harness.dart`, `test/tv_paths_test.dart`, `test/tv_player_hud_test.dart`, `test/tv_navigation_test.dart`, `.github/workflows/tv-checks.yml`, `docs/tv/ARCHITECTURE.md`, `docs/tv/REVIEW.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md`. `tv_player_hud.dart` isn't touched.
* **Removed**:
  * **The rule chain**: `_findVerticalCandidate`, `_pickFromClosestRow` (with `preferLeadingOnRow` and `adjacentColumnSpans`), `_findHorizontalCandidate` (with `embeddedCardActionFallback`), `_filterOutEmbeddedSecondaryActions`, and the dispatch to them in `inDirection`. `inDirection` now always hands its candidates to `_findScoredCandidate`.
  * **`enclosingWrap`**: only the old horizontal rule read it, so `evaluateNode` no longer checks each ancestor for a `Wrap`.
  * **The switch**: `TvFocusScorer`, `TvFocusTraversalPolicy.scorer` and `resolveScorer`, the remote sequence (`TvSwitchSequence`) and its toast, the `TV_FOCUS_SCORER` define, and `TvPlatform`'s reader and writer for the `tvFocusScorer` setting. A value left in a user's settings is no longer read; it does nothing. Bug 10's second reveal and the focused node's group recording, which ran only under the scorer, now run always.
  * **CI**: the second test run, with `--dart-define=TV_FOCUS_SCORER=rules`.
* **Kept**, because recovery and first focus use them too: `_isEmbeddedSecondaryOf`, `_isPrimaryContainer`, `_isEmbeddedSecondaryOfFocusableAncestor`, `_preferPrimaryInitialCandidates`, `isVisibleInEnclosingScrollables` and the visibility helpers. The scorer's debug overlay (`TV_FOCUS_SCORES`) stays.
* **Proof**: the throwaway probe from M13.5 wrote every decision of the TV tests, the focused node and the winner by rect and label, on `main` and on the branch. All 565 decisions of the remaining tests are the same, in the same order. The 20 missing from the branch are the removed tests' moves: 4 from the flag test and 16 from the remote sequence's.
* **Tests** (the user agreed to change existing test lines for this task):
  * **Removed** (6): the flag picking the rules while the app runs; the starting rules from a define and a setting; the remote sequence counting only whole and in time; the sequence flipping the rules while the app runs; and, in `tv_navigation_test.dart`, the setting read from a Hive box and left unset by the TV defaults.
  * **Known failures**: the 13 recorded paths that the old rules got wrong lose their `KnownFailure` markers and are titled `[bug N]` instead of `[known failure: bug N]`. They pass as before. The harness's `walkPath` drops its `known:` parameter and the `KnownFailure` class.
  * **Kept as they were**: every other test, including the M13.4 and M13.5 scorer tests, minus the lines that pinned the scorer in their groups' setup. The M13.5 group is renamed `the showing tab and nested lists (M13.5)`.
* **Tools**: `tool/tv_m13/logging.patch` still applies, with its hunks at new line offsets.
* **Not done on a device**: the change only deletes code that no build ran by default since M13.5, and every remaining decision is unchanged in the widget tests, so no device run was made.
* **M13 as a whole**: with this, all its tasks are done. One part of its "done when" stays open by the user's decision: `decide` on the comments list is over the budget on `<physical-tv>` (`M13.5a`, closed after one attempt).

### [2026-11-07] Milestone M13: Closed; M14 Prepared
* **Status**: ✅ M13 is done, by the user's decision. `M14.1` is next.
* **Files Changed**: `[MODIFY] docs/tv/PLAN.md` (Phase 5 roadmap, M13 status), `docs/tv/PROGRESS.md`.
* **Landed**: PR 21 (`M13.6`) merged on 2026-11-06 and shipped in `v2.2.0.2-fork.5962`. The run passed its TV checks. Its sync merged upstream, so the release also carries upstream's new commits.
* **Closed with one part of the bar open**: the recorded paths pass and the inventoried lost-ring cases are fixed, but `decide` on the comments list is still over the budget on `<physical-tv>` (`M13.5a`).
* **For `M14.1`** (raised by the user, not yet agreed): let the user choose which buttons sit in the HUD's top-right and bottom-right groups, from the functions in upstream's `⋮` sheet (`showSettingSheet`) and the bar buttons, with a `⋮` button that always stays and holds the rest. To be settled in the button-list discussion before any code.
* **Next** (owner: user): the `M14.1` button-list discussion, including the editable groups.
