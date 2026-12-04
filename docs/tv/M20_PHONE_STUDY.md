# M20 Study: What a Phone Needs

**Status**: ✅ `M20.1` done on 2026-12-04. Parts 1 and 2 come from the code at `dcf38c2` (`main` after PR #73, the upstream sync); part 3 from `<phone>` over USB the same day, through the user's Mac. `M20.2`'s runs on `<phone>`, signed out and then signed in with HDR, are at the end.

This file is `M20.1` of [`PLAN.md`](./PLAN.md) (Milestone M20). The plan read the code at `c10c09a` on 2026-11-30. This file reads it again at `dcf38c2`, marks each check, and says what each of upstream's phone features does on `TvExoPlayer` today; parts 1 and 2 come from reading only. Part 3 and the last section come from `<phone>`, read over adb and played on in a `-Pdev` spike build.

## What Changed Since the Plan

### Upstream

Nothing that M20 meets.

* `bggRGjQaUbCoE/PiliPlus`: `main` is still `217fb54` (Release 2.2.1, 2026-11-14), already merged. Its `dev` is `15eed2d` from 2026-11-02.
* `lemonteaau/PiliPlus`, which the user runs on their phone: still `769e1d6` (2026-11-30). It has no HDR or 杜比视界 work.
* Upstream PR 2145 (Media3 for the HDR qualities) is still closed, unmerged.
* The thread ripper's sync to 2026.12.1.1 (PR #73) changed `TvLiveAccel.kt` only.

### M19

M19 changed these, each of which M20 has to place:

1. **适配电视的图像比例「自动」 (`M19.1`)**: the widened layer is no longer the whole change. Since 2026-12-03 a source the TV doesn't call wide is also fitted in the middle 3/4 of the view (`TvExoView.fitRect`), and the line between wide and not wide moved from 4:3 to √(64/27). The setting's default comes from the SoC's maker, and `widenNonWide` has no TV check of its own: it is off on a phone today only because `TvExoSettings.load`, which reads the maker, runs only on TV. A phone with a MediaTek SoC (a Dimensity, for example) would get a narrow, stretched picture the moment `load` runs there. M20.4 has to give `widenNonWide` and the entry their own TV check.
2. **线程撕裂者：直播加速 (`M19.2`)**: ExoPlayer's (`TvLiveAccel.kt` sits under Media3), but its entry is added by `TvExoSettings.shown`, inside the TV check. On a phone under ExoPlayer it belongs.
3. **mpv's entries hidden on TV (`M19.5`)**: `shown` takes six mpv-only entries out of 音视频设置 and 播放器设置 on TV, where mpv never plays a video. On a phone, mpv still plays whenever the setting says mpv, and M21 mixes the two, so these stay on a phone.
4. **The host that refused this network goes last (`M19.4`, `TvExoHosts`)**: the hook in `VideoUtils.getCdnUrl` has no TV check. Only ExoPlayer records a host, so it follows ExoPlayer by itself. On a phone with both players, a host ExoPlayer saw refused also goes last for mpv, which is the same network and does no harm.
5. **The still-picture watch (`M19.4`, `TvExoFrameWatch.kt`)**: logs only, on every device ExoPlayer plays on.

`M19.3`'s keyboard gate, `M19.6`'s hang handling and `M19.16`'s HUD seek are the TV's and don't reach a phone. `M19.6`'s `attach` for a re-created activity helps a phone too, though the manifest's `configChanges` means rotation, split screen and a size change don't re-create it.

## Part 1: The Checks, Marked

Outside `tv_platform.dart`, 39 lines of code read `TvPlatform.isTv`. 22 of them mean "this player is ExoPlayer" or sit on something ExoPlayer needs, the same 22 the plan counted at `c10c09a`. The other 17 are the TV's: the focus engine (`tv_navigation.dart`, 11), the D-pad HUD (`player_focus.dart`), `main.dart` (2), the exit and restart entries (`tv_app_exit.dart`, `about/view.dart`), the login adapter and the network check (`connectivity_utils.dart`).

**Marks**: "ExoPlayer" moves to M20.4's new rule (the TV, or the phone setting). "TV" stays on `TvPlatform.isTv`. "Both" holds parts of each and splits.

| # | Where | What it does | Mark |
| :--- | :--- | :--- | :--- |
| 1 | `tv_exo_settings.dart` `bufferSize` | 缓冲大小's description as Media3's byte cap, with the heap limit | ExoPlayer |
| 2 | `tv_exo_settings.dart` `bufferSec` | 缓冲时长's, as Media3's time cap | ExoPlayer |
| 3 | `tv_exo_settings.dart` `liveBufferSize` | 直播缓冲大小's | ExoPlayer |
| 4 | `tv_exo_settings.dart` `liveBufferSec` | 直播缓冲时长's | ExoPlayer |
| 5 | `tv_exo_settings.dart` `shown` | Hides mpv's six entries (`M19.5`), and adds 直播加速 (`M19.2`) | Both: hiding is the TV's, where mpv never plays; 直播加速 is ExoPlayer's |
| 6 | `tv_exo_settings.dart` `audioOutput` | 音频输出设备 says only the 音频 page reads it | ExoPlayer (with the setting on mpv, mpv reads it too) |
| 7 | `tv_exo_settings.dart` `playerVolume` | 播放器音量 says videos stop at 100 % | ExoPlayer |
| 8 | `tv_exo_settings.dart` `entries` | 解码能力 (`M17.10`) and 适配电视的图像比例「自动」 (`M19.1`) at the top of 音视频设置 | Both: 解码能力 is ExoPlayer's; the 图像比例 entry is the TV's |
| 9 | `tv_exo_settings.dart` `normalizationSubtitle` | 音量均衡's five options and their help | ExoPlayer (mpv reads the same stored values) |
| 10 | `tv_exo_settings.dart` `normalizationDialog` | 音量均衡's dialog | ExoPlayer |
| 11 | `tv_exo_qualities.dart` `onTv` | Takes out each stream the decoders or the display can't play, before upstream picks | ExoPlayer |
| 12 | `tv_exo_qualities.dart` `beforeOpen` | Reopens a 仍要尝试 stream as a try (`V16`) | ExoPlayer |
| 13 | `tv_exo_player.dart` `loudnessExtras` | Passes the measured loudness to ExoPlayer | ExoPlayer |
| 14 | `tv_exo_live_source.dart` `onTv` | Picks a live stream Media3 can read (HEVC FLV as HLS fMP4) | ExoPlayer |
| 15 | `pl_player/controller.dart` `superResolutionType` | No shaders, whatever is stored (`N21`) | ExoPlayer |
| 16 | `pl_player/controller.dart` `_initPlayer` | Makes `TvExoPlayer` | ExoPlayer (the rule itself) |
| 17 | `pl_player/controller.dart` `setDataSource` | Skips mpv's audio filter | ExoPlayer |
| 18 | `header_control.dart` | Hides 超分辨率 | ExoPlayer |
| 19 | `header_control.dart` | Hides 播放器音量 (mpv's 100–300 %) | ExoPlayer |
| 20 | `header_control.dart` | Hides 左右翻转 | ExoPlayer |
| 21 | `header_control.dart` | Hides 上下翻转 | ExoPlayer |
| 22 | `http/video.dart` | Always asks for the measured loudness | ExoPlayer |

So 20 are ExoPlayer's and two hold both. Besides these:

* **TV, with no check of its own today**: `TvExoSettings.widenNonWide` and its default from `socMaker` (see M19 above), and the TV defaults `TvPlatform.defaultTvSettings` seeds (`C1`), which include the buffer's 100 MB, 180 s and 64 MB. Decision 4 in `PLAN.md` picks the phone's buffer.
* **ExoPlayer, inside the TV's start-up**: `TvPlatform.initialize` calls `TvExoSettings.load` only on TV. The heap limit it reads is ExoPlayer's (descriptions 1–4); the SoC maker is the TV's.
* **Follow ExoPlayer with no check**, since they ask whether the player is a `TvExoPlayer`: `TvExoView.of`, `TvExoPlayer.danmakuSkipped`, `refetchAutoplay`, `isStaleQuery` and `isRefetching`, and `TvExoHosts`.
* **The TV's words in ExoPlayer's view**: the failure screen says 按确认键重试 and 按下键降低画质 (`M20.6`).

Two things for M20.4's rule that the plan didn't say:

* **When the header asks.** Checks 18–21 run before a player exists (`M19.5`, `N12`). So with a phone setting, "is ExoPlayer" means the current player where there is one, and otherwise what the setting says for the next one. The settings' descriptions (1–10) read the setting.
* **Android only.** Media3 and the bridge are in the Android APK only, so the setting and the rule are off on iOS and desktop.

## Part 2: Upstream's Phone Features on `TvExoPlayer`

What each does today if a phone's player were `TvExoPlayer`, from the code.

| Feature | Where upstream does it | On `TvExoPlayer` today | For M20 |
| :--- | :--- | :--- | :--- |
| 后台播放 and its notification | `continuePlayInBackground`; audio_service's handler reads `PlPlayerController`, not mpv | On Home the `SurfaceView`'s surface goes, the bridge clears it and its video decoder is released, and the player keeps playing sound. Back, a new surface binds and the decoder starts again. On the TV the picture was back about 10 s after a wake (`M19.4`) | Likely works. `M20.2` times the picture after Home on `<phone>` |
| 画中画 (and 自动小窗 on leaving) | `enterPip` reads the `NativePlayer`'s width and height, then Android shrinks the activity | `TvExoPlayer` is a `NativePlayer`, so it enters. Flutter lays out the small window and the hole sends its rect after the paint (and every 500 ms) | Likely works, a frame or more behind while it shrinks. `M20.2` checks |
| 听视频 | `file-local-options/vid` | `setVideoEnabled` in the bridge (since M17) | Works |
| Fullscreen and rotation (自动横屏) | Flutter's layout, the orientation calls | `configChanges` has `orientation` and `screenSize`, so the activity isn't re-created; the rect follows Flutter's layout a frame or more behind | `M20.5`: a gap or a stale frame while it turns is likely |
| Vertical videos | Upstream's vertical fullscreen | `fitRect` without the TV's widening fits them as `SimpleVideo` does | Works, with the TV's widening off on a phone |
| Pinch zoom | `MouseInteractiveViewer` around the video (1–2×, or 0.75–2× with `enableShrinkVideoSize`) | Wrong: the hole sends `localToGlobal(Offset.zero)` with the box's unscaled size, so a zoomed picture's layer has the wrong size and place | A few lines in `tv_exo_view.dart`: transform the whole rect (`getTransformTo(null)`), and let the layer reach past the screen. So zoom may not need hiding. `M20.3` asks |
| Touch gestures | Seek by `seekTo`; volume by the system's (`FlutterVolumeController`); brightness by `screen_brightness`; long press by the rate | All go through `PlPlayerController`, and none needs mpv | Works |
| 超分辨率 | `setShader` sends mpv commands | `command` does nothing | Hidden by checks 15 and 18 |
| 左右翻转, 上下翻转 | `Transform.flip` around `SimpleVideo` | `TvExoView.of` returns before the flip, so nothing flips | Hidden by checks 20 and 21 |
| 旋转 (向左旋转, 向右旋转) | Only on desktop (`PlatformUtils.isDesktop`) | Not offered on Android | Nothing to do. The plan's list had it |
| Screenshot (the fullscreen button's tap; 截图 in the comment box) | `player.screenshot()` | Returns `null`: the button toasts 截图中 and then nothing; the comment box adds nothing. `showFsScreenshotBtn` is on by default on a phone (the TV seeds it off) | `M20.7`: the tap says it isn't supported, or is hidden. `PixelCopy` is parity, not proposed |
| WebP capture (a long press on that button, not in live rooms) | `MpvConvertWebp` | Makes its own mpv from the stream's URL and encodes the file; it never reads the player | Works under ExoPlayer, so the button can stay for the long press. The plan had it hidden |
| Downloads (`FileSource`) | `edl://` with byte lengths for files | `splitEdl` counts bytes, Media3's `DefaultDataSource` opens files, and the subtitles read `file://` paths | Likely works; never played on the TV. `M20.2` plays one |
| Predictive back | — | The manifest, as upstream's, sets `enableOnBackInvokedCallback="false"`, so Android sends no predictive back, and the back gesture is an ordinary pop with the route's transition | No predictive-back work. Route transitions stay in `M20.5` |
| Split screen and a tablet's layouts | `resizeableActivity` | Not re-created (`screenSize`, `smallestScreenSize`, `screenLayout`); the rect follows the layout | `M20.5` checks |
| 播放器音量 above 100 % | mpv's volume | ExoPlayer stops at 100 % (`setVolumeCapped`) | Hidden by check 19 |
| Danmaku and subtitles | Flutter, over the video | Drawn over the hole as on the TV; subtitles from the VTT the app has | Works. Their brightness beside HDR is `M20.2`'s |

## Part 3: `<phone>`'s Facts

Read on 2026-12-04 over USB with `tool/tv_m20/phone_facts.sh` (read only), from the user's Mac. Raw output in the Mac clone's `.scratch/m20/`.

* **The phone**: Xiaomi `25010PN30G`, Qualcomm SM8750 (Snapdragon 8 Elite), HyperOS on Android 17 (SDK 37). `arm64-v8a` only, so the builds are `--target-platform android-arm64`. Java heap: growth limit 256 MB, 512 MB with a large heap. The TV's 100 MB buffer (`C1`) fits.
* **The screen**: 1440×3200 at density 600 (1080×2400 modes too), 24 to 120 Hz.
* **HDR on the display**: Dolby Vision, HDR10, HLG and HDR10+ (types 1–4). Peak 3,200 nits, minimum 0.323. Wide colour: native, sRGB and Display P3 (P3 now).
* **The HDR/SDR ratio is available** (`isHdrSdrRatioAvailable` true), unlike on `<physical-tv>`. It read 1.0 while SDR played; the brightness config allows up to 8.0, and SurfaceFlinger's history shows other apps' HDR layers at about 5.0. So Android does dim the SDR UI beside HDR here, and `M20.2`'s comparison of the window's HDR calls matters on this phone.
* **Dolby properties**: Dolby Vision support set on, and the vendor's Dolby media C2 HAL running.
* **Decoders** (hardware ones are `c2.qti.*`, each also with `.low_latency` and `.secure`):

  | Format | Decoder | What it declares |
  | :--- | :--- | :--- |
  | HEVC | `c2.qti.hevc.decoder` | Main, Main 10, Main 10 HDR10 and HDR10+, High tier level 6.2; up to 8192×8192, 4K at 240 fps, 8K60 |
  | 杜比视界 | `c2.qti.dv.decoder` | Profile 5 (`dvhe.stn`) and Profile 8 (`dvhe.st`), level 8K60. No Profile 7 or 10 |
  | AV1 | `c2.qti.av1.decoder` | Main 8 and Main 10, HDR10 and HDR10+, level 6.1, 4K240 (the software ones stop at 1080p30) |
  | AVC | `c2.qti.avc.decoder` | Up to High, level 6.2, 4K240 |
  | VP9 | `c2.qti.vp9.decoder` | Profiles 0 and 2 (HDR, HDR10+), 4K68 |
  | Audio | `c2.dolby.*`, `c2.android.*`, `c2.qti.*` | E-AC-3 (8 ch), E-AC-3 JOC (16 ch), AC-3, AC-4, FLAC to 192 kHz, AAC |

* **So on `<phone>`**: HDR 真彩 has its decoder and its display, and 杜比视界 Profile 5 and 8.4 have a Dolby Vision decoder and a Dolby Vision display, so by the TV's rules (`M17.9`) both play in their real mode, with nothing greyed. Dolby audio is decoded on the phone (no passthrough). 4K and 8K are within the decoders' ranges.
* The app's own 解码能力 page lists the same 14 video and 10 audio decoders, but says 电视 in places (全部在电视上解码): words for `M20.6`.

## `M20.2`'s First Run: Signed Out

On 2026-12-04, the spike build (`--dart-define=PILI_EXO_PHONE=true`, `-Pdev`, arm64, debug-signed) on `<phone>`, signed out, with the window's HDR calls off (`tv_exo_hdr=none`). The spike's Kotlin compiled the first time. HyperOS needed 开发者选项 → USB 安装 to install over adb and USB 调试（安全设置） to take taps (both turned on by the user); the build also seeded 自动播放 on for this run.

* **It plays.** A 1080p AVC video (免登录1080P) opened on ExoPlayer in the inline player: `c2.qti.avc.decoder` started in 61 ms, the first frame at 652 ms, and no frame dropped in about 60 s.
* **The layer sits right.** In portrait, the picture filled the inline player's box with no gap. SurfaceFlinger: the video layer at 1440×810 right under the status bar, composed by the hardware (`DEVICE`, an overlay), BT.709; Flutter's surface full screen above it, also `DEVICE`.
* **After Home, the picture is late** (`M20.5`). On Home the surface went, the decoder was released and the video paused. Back after 10 s, sound came at once (0.23 s) and the decoder started in 38 ms, but the picture stayed black, with only the danmaku over it, for 4.4 s. The new decoder seems to wait for the next keyframe. A seek to the current position when a surface binds again, so it decodes from the keyframe before, is the first thing to try.
* **A stale frame between pages** (`M20.5`). Back from that video to an earlier video page left the first video's last frame in the layer, under 加载中, for 3.1 s, until the new video's first frame.
* **Not done in this run**: rotation by adb (`settings put` wasn't allowed in the Mac session's permission mode), a live room, 画中画, a download and pinch zoom.

## `M20.2`'s HDR Run: Signed In

On 2026-12-04, the same build on `<phone>`, signed in with the user's 大会员 account, 永久无痕模式 on (checked after each restart), 自动全屏 on, danmaku on. Each of the window's three HDR modes (`tv_exo_hdr`) after a fresh start of the app. Numbers from `dumpsys SurfaceFlinger` and `dumpsys display`; the spike's own ratio log was read before the first HDR frame, so it isn't used. The screen's brightness was low throughout (0.029).

* **What played, the same in every mode** (every layer composed by the hardware, `DEVICE`; no dropped frames but 2 in one whole HDR 真彩 play):

  | Video | Quality | Stream and decoder | Video layer |
  | :--- | :--- | :--- | :--- |
  | `BV1uV4y1d7K2` | HDR 真彩 | HEVC `hvc1.2.4.L153` 3840×2160, `hdr10`, `c2.qti.hevc.decoder`; first frame 5.3–6.7 s (it resumed at 0:51) | `BT2020_ITU_PQ` |
  | `BV1kX4y197P4` p1 | 杜比视界 | Profile 5 (`dvhe.05.07`, 3996×2160) on `c2.qti.dv.decoder`: real Dolby Vision; first frame 3.1–4.7 s | `BT2020_PQ`, the 1.85:1 frame placed right |
  | `BV1NGZtBwELa` | 杜比视界, 杜比全景声 | Profile 8 (`dvhe.08.07`) on `c2.qti.dv.decoder`; E-AC-3 JOC on `c2.dolby.eac3.decoder.eac3-joc` | `BT2020_ITU_HLG`: the decoder gives its HLG base |

* **Nothing greyed**, in the quality panel or 解码能力. No video met offered HDR Vivid.
* **Fullscreen**: 自动全屏 turned the player to landscape, and the layer sat right (16:9, pillarboxed). At a video's end it went back to the inline box with its last frame, as it should.
* **The three modes** (Flutter draws danmaku and the controls in its own `SurfaceView`, sRGB):

  | Mode | Display HDR/SDR ratio | Video white | Flutter's layer | The user's look |
  | :--- | :--- | :--- | :--- | :--- |
  | `none` (no window calls) | 8.0, high brightness mode on | 557 nits | 69.7 nits (dimmed to 1/8) | HDR 真彩: "HDR active, danmaku and controls okay" |
  | `mode` (`COLOR_MODE_HDR`) | 8.0 | 557 nits | 69.7 nits | 杜比视界: video, audio and danmaku fine, no drops seen; on mostly bright frames danmaku and the controls are visibly not HDR, slightly dimmer, "but acceptable"; the mode changes nothing to the eye |
  | `headroom` (window 1.0, layer 4.0) | 4.0 | 279 nits | 69.7 nits (dimmed to 1/4) | HDR 真彩: no difference seen; on the bright `BV1NGZtBwELa` the danmaku look closer to the video |

* `COLOR_MODE_HDR` changes only the window's own surface, which is empty behind Flutter, so it can't change what's seen. The headroom caps the video's highlights at half, and leaves the UI as it was: it brings the two closer by dimming the video.
* **Decided** (the user, 2026-12-04): the headroom is out. "Limiting the capability is a terrible solution." Keep no window calls, or let the user boost the UI's brightness beside HDR, with a setting to turn it on and off and pick the boost.
* An earlier tap of the run's, meant for a menu while the controls were hidden, opened a danmaku's 点赞/复制/举报 popup; it was closed with nothing pressed.


## What This Changes in the Plan

* `M20.4` also gives `widenNonWide`, its entry and the SoC read a TV check of their own, splits checks 5 and 8, keeps mpv's entries on a phone, reads the current player or the setting in the header, and is Android only.
* `M20.5` loses the predictive back gesture: the app turns it off, as upstream does.
* `M20.7`: 旋转 is desktop only, so it's off the list; the WebP capture works under ExoPlayer, so only the screenshot's tap needs a change; pinch zoom may be fixed instead of hidden (a question for `M20.3`).
* `M20.6` (from `M20.2`): no window HDR calls, by the user's call; a boost for the UI beside HDR is the user's idea to look into (an option with its own ratio, off by default), not the headroom.
