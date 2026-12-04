# M20 Study: What a Phone Needs

**Status**: 🔄 `M20.1` in progress. Parts 1 and 2, from the code, were done on 2026-12-04 at `dcf38c2` (`main` after PR #73, the upstream sync). Part 3, `<phone>`'s facts, waits for the user's phone over wireless debugging; `tool/tv_m20/phone_facts.sh` reads them.

This file is `M20.1` of [`PLAN.md`](./PLAN.md) (Milestone M20). The plan read the code at `c10c09a` on 2026-11-30. This file reads it again at `dcf38c2`, marks each check, and says what each of upstream's phone features does on `TvExoPlayer` today. Everything here comes from reading. Nothing was built, installed or run, and no device was used.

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

Waiting for the user's phone over wireless debugging. On the Mac, with the phone paired:

```bash
mkdir -p .scratch/m20
ANDROID_SERIAL=<phone> ./tool/tv_m20/phone_facts.sh > .scratch/m20/phone_facts.txt
```

It reads only: the model, the SoC, the Android version and ABIs, the display's HDR types and HDR/SDR ratio, and every decoder (`tool/tv_codecs.sh all`). Nothing is installed except `tv_codecs.sh`'s dex in `/data/local/tmp`, which it removes. The results go into `PROGRESS.md`, without the serial or address.

## What This Changes in the Plan

* `M20.4` also gives `widenNonWide`, its entry and the SoC read a TV check of their own, splits checks 5 and 8, keeps mpv's entries on a phone, reads the current player or the setting in the header, and is Android only.
* `M20.5` loses the predictive back gesture: the app turns it off, as upstream does.
* `M20.7`: 旋转 is desktop only, so it's off the list; the WebP capture works under ExoPlayer, so only the screenshot's tap needs a change; pinch zoom may be fixed instead of hidden (a question for `M20.3`).
