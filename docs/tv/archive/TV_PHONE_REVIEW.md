# TV and Phone: Architecture Review (2026-12-05)

**Status**: a review, asked for by the user on 2026-12-05 as the app becomes a TV and phone app (M20). Nothing here is decided. Each suggestion in §5 names the task it would join, and taking it is the user's call. No app code changed.

**Taken into the plan 2026-12-06** on the user's go-ahead ("propose and adjust the plan on your call"): where each suggestion went is in §9.

**Updated 2026-12-06** with what a second review, which the user shared, found and the code bears out: §4.1, the facade in S12, the cover in S7, and S21–S26. Each was checked against `main` at `32c9057` (PR #77 merged; the same code as `297bf52`). What it got wrong is in §8.

**Read at**: `main` at `297bf52` (PR #76), with PR #77's docs (`f16876c`: `M20.2` done, `M20.3`'s decisions) and `M20.4`'s code as held on 2026-12-05 (`e8a1d30`, `播放器内核`, not on `main` and not on a GitHub branch). Upstream `bggRGjQaUbCoE/PiliPlus` `main` is still `217fb54` (Release 2.2.1, 2026-11-14), the merge base. Docs read: `PLAN.md` (M18, M20–M22), `PROGRESS.md` (Phase 6), `ARCHITECTURE.md` (§1, §2.16, §3), `REVIEW.md`, `M20_PHONE_STUDY.md`, and the parked `rearchitecture/REARCHITECTURE.md`. Code read: `lib/tv/`, the Kotlin bridge, the hooks in upstream files, `tv-checks.yml`, `tv-release.yml` and the manifest.

---

## 1. The Short Version

* **A gap in `M20.4`, found 2026-12-06** (§4.1): ExoPlayer's fresh play link after a 403 or an expired link, the long-pause deadline and 降低画质 all come from hooks only the TV's HUD registers. A phone mounts no HUD, so under ExoPlayer it gets none of them. `M20.4`'s held code doesn't change this. They should move to the ExoPlayer view, which every device mounts, before `M20.4` merges (S21).
* **The shape holds.** Two switches decide almost everything: `TvPlatform.isTv` for the 10-foot UI, and "is this player ExoPlayer" for the player. `M20.4` separates them (`TvExoChoice`), which is the right cut. The player sits behind media_kit's `Player`, so upstream's controller drives both players alike. The Kotlin side is fork-only and tested in the JVM.
* **What changed since the last reviews**: the fork is no longer "TV only" (the premise of `REARCHITECTURE.md`'s P5, 2026-11-14) and no longer "a few lines in five upstream files" (`REVIEW.md`'s footprint). It touches 25 upstream Dart files, +664 / −53, and about a third of that isn't the TV's: the thread ripper and code inherited from lemonteaau that acts on phones too.
* **The biggest risk is outside the plan**: Flutter has deprecated the Impeller opt-out on Android (3.38) and plans to remove the Skia backend on Android 10 and up (its 2026 roadmap). The app runs Skia (`EnableImpeller=false`), and the see-through Flutter surface over the video layer and the TV's GPU limits (M12) were both proven on Skia. The Flutter bump that drops Skia is a gate for both devices.
* **The next structural risk is M21**: the player is chosen once per `PlPlayerController`, not once per open, and the quality list is filtered for that player before upstream picks a stream. M21's rules need the choice per open, before the filter. `M20.4` is a good start; one "plan for this open" object would keep M21 from adding another round of checks.
* **Two cheap fixes belong in `M20.4` before it merges**: give ExoPlayer its own buffer keys on the TV too, so upstream's keys mean mpv's on every device again before M21 lets the TV play mpv; and a test that keeps `TvPlatform.isTv` out of ExoPlayer's files, so the 22 checks don't grow back.
* **A release first**: 36 code commits sit on `main` since the last release (`v2.2.1-fork.6139`, 2026-11-19). A release of `main` before `M20.4` merges gives a TV baseline to fall back to, before the first release that reaches a phone.
* **Where to head** (§7): stay one app on upstream, and grow the fork's layer into three seams (a device profile, a playback plan per open, settings by owner), built inside `M21` and `M18.5` rather than as a milestone of its own.

---

## 2. How It Fits Together Now

### 2.1 Two Switches, Three Kinds of Device

| | TV (`TvPlatform.isTv`) | Android phone or tablet | iOS, desktop |
| :--- | :--- | :--- | :--- |
| UI | The D-pad layer: `TvNavigation`, the focus engine and adapters, the HUD, the keyboard gate, the TV defaults (`C1`) | Upstream's touch UI | Upstream's |
| Player for videos and live rooms | ExoPlayer, always (`C25`) | ExoPlayer by default, mpv by `播放器内核` (`M20.3`, `M20.4` held) | mpv |
| The video's picture | A `SurfaceView` under a see-through Flutter surface (`C28`) | The same under ExoPlayer; mpv's Flutter texture otherwise | mpv's texture |
| Pages that make their own mpv | The audio page, live photos, the WebP capture | The same | The same |
| 图像比例「自动」's widening (`M19.1`) | On by the SoC's maker | Off (`M20.4`) | — |
| Buffer settings | Upstream's keys, read as Media3's caps, seeded 100 MB / 180 s / 64 MB | `tvExoBuffer*` under ExoPlayer; upstream's keys for mpv (`M20.4`) | Upstream's |
| Kotlin | `TvBridge` and `TvExoPlayer` registered | Registered too; Dart decides | — |

`TvPlatform.isTv` is true with the leanback feature or the TV UI mode (`TvBridge.getTvEnvironment`), or with `PILI_FORCE_TV`. Outside `tv_platform.dart`, 39 lines read it today; `M20.4` moves the 22 that mean ExoPlayer to `TvExoChoice`. What is left is the TV's: the focus engine (10 in `tv_navigation.dart`), the HUD hook, `main.dart`, the exit and restart entries, the login adapter and the network check.

### 2.2 The Players

* **One controller, one player at a time.** `PlPlayerController` is upstream's singleton. `setDataSource` makes a player only when it has none (`_initPlayer`), and keeps it for every later open while any player page is open (`_playerCount`): the next episode, a related video, a live room over a video. So `TvExoChoice.forOpening` runs once per player, not per open.
* **Upstream's widgets hold the player they found first.** `_PLVideoPlayerState` keeps `videoController` from `initState`; `PlayOrPauseButton` keeps the `Player` and listens to `stream.playing` once; the live room's size mixin listens to `stream.size` of the player it found; and the controller's `buffer`, `liveBuffer`, `isAnim` and `superResolutionType` are `late final`. So a player replaced under them leaves them on the old one (§4.3, S12).
* **ExoPlayer behind media_kit's `Player`.** `TvExoPlayer` (`lib/tv/tv_exo_player.dart`, 1,934 lines) implements `Player`, so upstream's code needs only the hooks in §2.6. `TvExoView.of` picks the view by the player's type on each build.
* **The native side keeps one ExoPlayer per engine.** `TvExoPlayer.kt`'s `create` releases any player it already has, and events carry the open's generation, so a late event from an earlier stream is dropped. That already gives M21's "one decoder at a time" on the Kotlin side.
* **mpv** stays upstream's: media_kit with the fork of `media_kit` upstream pins, `vo=gpu` into a `SurfaceTexture` at the video's size (`M22`).

### 2.3 Kotlin and the Platform Channels

| Channel | Owner | What goes over it |
| :--- | :--- | :--- |
| `com.example.piliplus/tv` | `TvBridge.kt` | The TV environment, the soft keyboard, Home, 退出应用 and 重启应用 |
| `com.example.piliplus/tv_exo` | `TvExoPlayer.kt` | The player (create, open, play, seek, rate, volume, 音量均衡, 听视频, stop, dispose), the decoder and display queries on one thread with a stuck check (`M19.6`), the layer's rect and Flutter's transparency, the dev test page. Events go back to Dart on the same channel with the generation |
| `com.example.piliplus/apk_installer` | `MainActivity.kt` (from lemonteaau) | The in-app updater's install |
| `AndroidHelper` over JNI (jnigen), `…/pip` | Upstream | Upstream's Android helpers; iOS's picture-in-picture |

`TvExoPlayer.kt` is 1,744 lines and holds five jobs: the player, the video layer and Flutter's transparency, the decoder and display queries, the live acceleration's hook, and the dev test page. `TvExoRules.kt`, `TvExoAudio.kt`, `TvExoLoadControl.kt`, `TvExoFrameWatch.kt` and `TvLiveAccel.kt` are already split out and have JVM tests.

### 2.4 The Video Layer

The view paints a hole and sends the layer's rect after each paint of the hole, and every 500 ms on a timer. Kotlin places a `SurfaceView` at index 0 of the activity's content with `layoutParams`, and makes Flutter's `FlutterSurfaceView` see-through (`PixelFormat.TRANSPARENT`, `setZOrderOnTop(true)`) while a player view is mounted. The layer hides 500 ms after the last view goes, and only then does Flutter turn opaque (`C28`).

On a phone this met things the TV never does (`M20.2`): a `Transform` that doesn't repaint the hole (pinch zoom), the stale last frame after Back, 听视频, Home and split screen, and 画中画's return. On the TV and the phone alike the layer follows Flutter's layout about a frame behind, since the two are separate surfaces.

### 2.5 Focus and Input

The D-pad layer is the TV's only and is installed in `main.dart` behind `TvPlatform.isTv`. The four TV patches (`GestureDetector`, `RadioGroup`, `InkResponse` in the SDK and in `material_ui`) are compiled into every build, phones too, but act only in `NavigationMode.directional`, which only `TvNavigation` sets. Phones are not affected, and nothing in M20–M22 changes this.

### 2.6 Settings

Settings are upstream's Hive box. The fork adds to it three ways:

1. **TV defaults** seeded for unset keys on every TV launch (`C1`), including the buffer's.
2. **Entries shown or hidden** by `TvExoSettings.shown` and `entries` in `video_settings.dart`, and four `if` lines in `header_control.dart`.
3. **New keys**: the thread ripper's six, and `M20.4`'s `tvExoPlayerCore` and `tvExoBuffer*`.

Upstream's four buffer keys mean two things today: mpv's demuxer cache on a phone, and Media3's byte and time caps on the TV. `M20.4` keeps that on the TV and gives a phone new keys for ExoPlayer.

### 2.7 Divergence From Upstream

Against upstream `217fb54` (the merge base), outside the fork-only paths (`lib/tv/`, `lib/services/thread_ripper/`, `docs/`, `tool/`, the fork's tests and workflows):

| Kind | Upstream Dart files | Added lines, about | Acts off TV? |
| :--- | :--- | ---: | :--- |
| TV UI hooks | `main.dart` (part), `player_focus.dart`, `about/view.dart`, `main/controller.dart`, `main/view.dart`, `connectivity_utils.dart` | 35 | No |
| ExoPlayer hooks | `pl_player/controller.dart` (part), `pl_player/view/view.dart`, `video/controller.dart` (part), `header_control.dart`, `live_room/controller.dart`, `http/video.dart`, `play_settings.dart`, `video_settings.dart` (part), `danmaku/view.dart`, `video_utils.dart` (part) | 150 | With `M20.4`, on phones under ExoPlayer |
| Thread ripper (the fork's own since `M19.2`) | `pl_player/controller.dart` (about 60), `video_settings.dart` (about 125), `storage_pref.dart`, `storage_key.dart`, `models/video/play/url.dart`, `data_source.dart`, `video/controller.dart` (part), `main.dart` (licence) | 270 | Yes, on every device |
| Inherited from lemonteaau, not the TV's | `utils/update.dart` (the fork's updater, about 110), `main.dart`'s Android start-up (about 90), `fullscreen.dart`, `service_locator.dart` | 210 | Yes, on every Android device |
| Identity | `constants.dart`, `api.dart` | 2 | Yes |

So 25 files, +664 / −53 in all. Outside Dart: 8 Kotlin files of the fork's own (`Tv*.kt`, about 3,600 lines), `MainActivity.kt` (+155, `TvBridge` and lemonteaau's APK installer), the manifest, `build.gradle.kts` (the app ID and Media3), and 44 patch files in `lib/scripts/` (39 applied for Android, 4 of them the TV's). The lemonteaau rows were checked against `lemonteaau/PiliPlus` `main`: `fullscreen.dart` and `service_locator.dart` match it, and `main.dart` and `update.dart` differ from it only by the TV's lines and 24 lines the fork took out. `tv-checks.yml` analyzes 18 of the 25 upstream files; it skips `update.dart`, `storage_pref.dart`, `storage_key.dart`, `url.dart`, `data_source.dart`, `fullscreen.dart` and `service_locator.dart`.

Upstream hasn't moved since 2026-11-14, so none of this has cost a merge yet. `pl_player/controller.dart` (+98) and `video/controller.dart` (+60) are upstream's busiest files and carry the most.

### 2.8 Tests, CI and Releases

* **CI** (`tv-checks.yml`, on every pull request): analyze on the list above, eight Dart test files (519 tests with `M20.4`), and the Kotlin JVM tests after `flutter build apk --config-only`. No APK is built on a pull request.
* **Phones in CI**: only through `tv_exo_hooks_test.dart`'s stand-in for Android (`TvExoChoice.androidForTesting`, `M20.4`). Nothing tests the view on a phone's pages.
* **Releases**: by hand (`tv-release.yml`), split per ABI; the updater picks the device's first ABI, so the TV gets `armeabi-v7a` and the phone `arm64-v8a`. `tv-sync-build.yml`, which would publish on every code push to `main`, is off. The last release is `v2.2.1-fork.6139` (2026-11-19). Since then 36 code commits landed, all of M19.

---

## 3. What Holds Up

* **The cut between UI and player.** `M20.1` marked each of the 22 checks, and `M20.4` puts them on the right side. Every hook in an upstream file returns upstream's value under mpv and is tested so.
* **The player boundary.** `Player` as the seam meant ExoPlayer could join without touching upstream's pages, and it played on a phone in its first spike build with no new Kotlin (`M20.2`).
* **The native side's discipline**: one ExoPlayer per engine, the generation on every event, decoder queries on one thread that can't pile up behind a hung service, and the pure parts in JVM-tested files.
* **Fail closed, and say why** (`C26`, `C27`): it carried over to the phone unchanged, by the user's call (`M20.3`, decision 3).
* **The process**: a study, a spike and a gate before each build; device bars written before the code; and a check on `<physical-tv>` before any phone change merges.

---

## 4. Risks

Ranked by what they could cost and how soon.

### 4.1 ExoPlayer's Page Hooks Live in the TV's HUD

* **What**: `TvExoPlayer` asks the page for three things through `TvExoHudHooks`: a fresh play link (`refetch`: after a direct 403, an expired link or the retries running out), when the link expires (`linkDeadline`, the long pause of `M19.4`), and 降低画质 for the failure screen. The only caller of `TvExoPlayer.addHooks` is `_TvPlayerHudState.initState`, and `TvPlayerHud` mounts only on TV (`player_focus.dart`). The three functions live in `tv_hud_exo.dart` and read the page's controllers.
* **On a phone under ExoPlayer**: `hooks` is `null`, so `_canRefetch` is false. A 403, a link that expired during a pause or 后台播放, or a retry that runs out ends on the failure screen with no fresh link, and 降低画质 is never offered. `TvExoHosts` still marks a refused host, but nothing fetches the link that would skip it. `M20.2`'s spike didn't meet this: its runs were short, and nothing expired.
* **When**: as soon as `M20.4` merges, since it makes ExoPlayer the phone's default. `M20.4`'s held code doesn't touch the hooks.
* **Fixed** in `M20.4` (PR #78, 2026-12-06): the three functions moved to `lib/tv/tv_exo_recovery.dart`; the TV's HUD builds its hooks from it, and on a phone `TvExoPlayer.hooks` falls back to `TvExoRecovery.page`.

### 4.2 Flutter's Move Off Skia on Android

* **What**: Flutter 3.38 deprecated the opt-out from Impeller on Android, and the 2026 roadmap says the Skia backend goes on Android 10 and up. The app ships `EnableImpeller=false` on Flutter 3.47.9. `<physical-tv>` is Android 14 and `<phone>` Android 17, so both are in range.
* **What it touches**: the see-through `FlutterSurfaceView` trick (`C28`) was found and proven on Skia; Impeller on Vulkan composes differently. M12's rule that GPU-drawn 4K panics `<physical-tv>` was measured on Skia's GL path. Upstream's frame times (`PLAYBACK_PARAMETERS.md`, M18's baseline) are Skia's. The same bump also re-diffs the 39 patches.
* **When**: whenever upstream bumps Flutter to the release that removes Skia and the fork follows. Not in the plan today.

### 4.3 M21 Needs the Choice Per Open, Before the Quality Filter

* `TvExoChoice.forOpening` runs in `_initPlayer`, so once per player (§2.2), with only `live` and `file` known. M21's rules read the codec, size, frame rate and HDR type, which are known only after the play-URL query.
* `TvExoQualities.onTv` filters the streams for ExoPlayer before upstream picks one (`video/controller.dart`). With rules, the filter depends on the player and the player depends on the stream. Without one order written down, each hook will guess.
* `TvExoChoice.active` asks the current player, or the setting when there is none. With a swap per open, there are three answers (the current player, the next open's, the setting) and the header's checks run before a player exists (`M19.5`, `N12`).
* A small effect today: `播放器内核`'s description (held `M20.4`) says it takes effect with the next video. It takes effect once the last player page closes, since the player is reused while one is open.

### 4.4 One Buffer Setting, Two Meanings

On the TV, upstream's 缓冲大小 and 缓冲时长 keys hold Media3's caps (100 MB and 180 s, seeded). On a phone, `M20.4` gives ExoPlayer new keys so mpv keeps upstream's 4 MB. Once M21 lets the TV play mpv, mpv on the TV reads 100 MB and 180 s, values chosen for Media3's Java heap, as its demuxer cache on a 32-bit TV. Fixing it then means a migration of the user's stored values; fixing it in `M20.4` means none on the phone, which has no stored values yet.

### 4.5 The See-Through Surface on a Phone's Pages

* `setZOrderOnTop(true)` puts Flutter's surface over the whole window while a player view is mounted. Android views in the window, such as a WebView shown as a platform view, may end up under it or switch Flutter's surface out from under `findFlutterSurface` (`M19.13`'s `V24`, unchecked on any device; `M20.5` lists it).
* `findFlutterSurface` returns nothing if Flutter ever renders through a `TextureView`, and then the layer stays hidden behind an opaque Flutter. Nothing reports it.
* The layer moves with `layoutParams` (a relayout per rect) and follows Flutter about a frame behind. `M20.7`'s per-frame send makes the sends far more frequent on both devices.

### 4.6 Divergence Bigger Than the Docs Say

* `REVIEW.md` still says 5 upstream Dart files and under 30 lines; `CLAUDE.md` says phones behave as upstream does. Neither is true now (§2.7).
* About 210 lines in upstream files are lemonteaau's, act on phones, and have no owner in the docs: the updater, the Android start-up order, the orientation call, the service locator. A merge that conflicts there has no test and no note to say which side to keep.
* Seven touched upstream files aren't analyzed in CI.

### 4.7 The First Release That Reaches a Phone

With ExoPlayer the phone's default, the first release after `M20.4` changes the player of every Android phone that installs it, and the TV gets all of M19 at the same time. Today that release would carry 36 code commits on top of the last one, and a problem in it would be hard to place.

### 4.8 Large Files Where M20 and M21 Work

`TvExoPlayer.kt` (1,744 lines), `tv_exo_player.dart` (1,934), `tv_player_hud.dart` (2,533) and `tv_navigation.dart` (2,556). `M20.5`–`M20.7` and `M21.3` all change the first two. The layer code in `TvExoPlayer.kt` has no JVM test; the per-frame move in `M20.7` adds math (the transform to a translation and a scale, clipped to the screen) that one could cover.

### 4.9 Everything on One Thread, on Phones Too

Dart's UI isolate runs on Android's main thread (merged threads, Flutter 3.29). The ripper's proxy (up to 64 connections), danmaku and now the per-frame rect sends all run there. A phone's CPU hides it better than the TV's, but M18's measurements are planned on the TV only.

### 4.10 Coverage of Devices and Docs

* One TV (MediaTek, 32-bit) and one phone (Snapdragon, arm64). No tablet, no MediaTek phone (the SoC that `widenNonWide` keys on), no Android 10–13 phone.
* `PLAN.md` is 439 KB and `PROGRESS.md` 705 KB; sessions read them by grep. Phase 6 adds to both every day.

---

## 5. Suggestions, in Order

Each is a proposal for the user. "Size" is working time, not counting device runs.

### 5.1 Before `M20.4` Merges

| # | Suggestion | Why | Joins | Size |
| :--- | :--- | :--- | :--- | :--- |
| S21 | Register the page hooks from the ExoPlayer view (`_VideoHole`, which already keeps a stack of mounted views and is on every device ExoPlayer plays on), or from the page's controller, not from the HUD. Move `_refetchLink`, `_linkDeadline` and `_lowerQuality` out of `tv_hud_exo.dart` with them; the HUD reads the same hooks for Down on the failure screen. A test: under ExoPlayer on a stand-in phone, a 403 fetches a fresh link | Phones get the TV's recovery from the first release (§4.1) | `M20.4`, before it merges | 0.5 day |
| S1 | Cut a release of `main` as it is, after a short check on `<physical-tv>` | A TV baseline with all of M19 before the first release that changes phones; a known version to go back to (§4.7) | Before `M20.4`'s merge; `tv-release.yml` | 1–2 h |
| S2 | ExoPlayer reads `tvExoBuffer*` on every device. On the TV, copy the stored upstream values into them once, if unset, then clear upstream's four keys so mpv gets upstream's defaults; the TV defaults (`C1`) seed the new keys instead. Upstream's keys then mean mpv's everywhere | One meaning per key before M21 lets the TV play mpv; no phone migration later (§4.4) | `M20.4` | 0.5 day |
| S3 | A test that fails if `TvPlatform.isTv` appears in `lib/tv/tv_exo_*.dart`, with a short allowlist (`widenNonWide`, the SoC read, the TV's entry) | Keeps the 22 checks from growing back as M20.5–M21 add code | `M20.4` | 1 h |
| S4 | `播放器内核`'s description says it applies to the next video opened once no video page is open | It's what the code does until M21's swap (§4.3) | `M20.4` | Minutes |

### 5.2 During M20 (`M20.5`–`M20.8`)

| # | Suggestion | Why | Joins | Size |
| :--- | :--- | :--- | :--- | :--- |
| S5 | Move the layer out of `TvExoPlayer.kt` into its own file (placing, transparency, `attach`, the hide delay), with the rect-to-transform math as a pure function under JVM tests | `M20.5` and `M20.7` both change it; a test for the clip and scale at the screen's edges (§4.8) | `M20.5` or `M20.7`, whichever comes first | 0.5 day |
| S6 | In the per-frame send, send only when the transformed rect changed, and move the view with `translationX/Y` and `scaleX/Y`. If the channel hop is what's seen trailing, a synchronous call through jnigen (upstream already uses it for `AndroidHelper`) is the next thing to try | Fewer messages on the main thread on both devices; no relayout | `M20.7` | Inside its 0.5–1.5 days |
| S7 | Cover the stale frame from Dart: from each open (and from 听视频 off, a return from Home, a new surface) until that open's first frame, the hole paints black instead of clearing, so the `SurfaceView` stays attached and its decoder isn't torn down. Plus a seek to the current position when a surface binds again. On phones only, try Media3's detached surface (`shouldUseDetachedSurface`, `false` today for the TV's sake, `V27`) for Home and split screen | One place for the whole stale-frame family (Back, 听视频, Home, split screen) instead of a fix per page | `M20.5` | Inside its 1–2 days |
| S8 | A widget test of the hole under a `Transform` and in a portrait inline box, checking the rect it sends | Phones have no test of the view today (§2.8) | `M20.7`, `M20.8` | 2–3 h |
| S9 | `tv-checks.yml` analyzes the seven upstream files it skips, and a step fails if an upstream file differs from the merge base but isn't on the list | Every hook in an upstream file gets checked, whoever added it (§4.6) | `M20.8` | 1–2 h |
| S10 | Docs: `ARCHITECTURE.md` §1 gets the device-and-player table of §2.1; new invariants for what M20 proves (the layer follows the hole within a frame; no stale frame across a change of video); `CLAUDE.md`'s opening and `REVIEW.md`'s footprint corrected; the lemonteaau hunks of §2.7 listed with an owner each | The docs say "TV only" and "five files" in places | `M20.8` | 0.5 day |
| S22 | Touch controls under ExoPlayer: 画面比例's menu offers only `TvExoView.supportedFits` (it lists all nine today, and the others silently play as 适应); the touch 画质 and 解码格式 sheets show a greyed row's reason and 仍要尝试, through one hook at the top of each, as `normalizationDialog` does; 播放信息 on touch shows ExoPlayer's fields (HDR type, Dolby Vision profile, decoder, dropped frames) from `TvExoHudText`; the shared texts that say 电视 (the hung media service, 音量, 直通, 解码能力) say 设备 or 本机 off TV | No entry under ExoPlayer that does nothing or hides why | `M20.6`, `M20.7` | 0.5–1 day |
| S23 | Flutter's surface turns opaque while the video page is covered by another route (a WebView, a dynamic, a member page), and see-through again when it's back on top; the 500 ms hide stays only between two player views | The WebView case of §4.5 at its root, on both devices | `M20.5` | 2–4 h |
| S24 | The download path skips the hosts `TvExoHosts` saw refuse this network, as ExoPlayer's opens do | `M20.2`'s download met the Akamai 403 first; mpv's downloads use the same path | `M20.7` or any time | 1–2 h |

### 5.3 For M21

| # | Suggestion | Why | Joins | Size |
| :--- | :--- | :--- | :--- | :--- |
| S11 | One object made per open, before the quality filter: the player, the streams offered, the buffer caps, the live source and the loudness extras. The hooks read it instead of asking the device or the player. The order: upstream's preferred stream unfiltered, then the rule, then the filter for that player, then upstream's pick; the choice is fixed for that open and never loops | §4.3. It turns `TvExoChoice.active`'s three answers into one, and M21.4's "no stream greyed for one player when the other would play it" falls out of it | `M21.1` (the design), `M21.3` | Inside `M21.1`'s 0.5–1 day |
| S12 | One stable player for the controller's life, a facade that implements `Player` (and `NativePlayer`, for 画中画's size) with ExoPlayer or mpv inside. At an open whose plan names the other player, it detaches its stream forwarders, awaits the old one's `dispose` (one decoder and one audio session at a time; Kotlin's `create` already releases any old ExoPlayer), makes the new one, carries rate, volume, headers and the loudness or shader options over, and flips a notifier the view rebuilds on (`TvExoView` or `SimpleVideo`). Upstream's widgets keep the facade, so none of the places in §2.2 changes. The buffer and shader values the controller keeps as `late final` move into the plan (S11). The cost is the facade itself: all of `Player`'s members forwarded, and a stable stand-in for mpv's `VideoController`, which `SimpleVideo` and `SubtitleView` take. `M21.1` sizes it against changing those upstream places instead | A swap that replaced the player would leave the play button, subtitles and the live room's size on a disposed one (§2.2); upstream's PR 2145 hit crashes and a lost speed doing that | `M21.1` (sized), `M21.3` | `M21.1` revises |
| S13 | The stall watchdog for mpv reads the position and frame counts on a Dart timer, the way `TvExoFrameWatch` does for ExoPlayer; `M21.1` checks that the timer still runs while mpv hangs | Reuses a design already tested | `M21.1`, `M21.4` | — |

### 5.4 For M18 and M22

| # | Suggestion | Why | Joins | Size |
| :--- | :--- | :--- | :--- | :--- |
| S14 | When the ripper's proxy moves to its own isolate, put its hooks in `pl_player/controller.dart` behind one object with a few calls, and its settings in a list of their own spread into `video_settings.dart` with one line, as `TvExoSettings.entries` is | Takes about 180 of the 270 ripper lines out of upstream's two busiest files (§2.7) | `M18.5` (the hooks); the settings any time | 0.5 day |
| S15 | `M18.1` takes one run on `<phone>` as well, ripper on, 4K HDR with heavy danmaku | Shows whether the isolate matters only on the TV (§4.9) | `M18.1` | One device run |
| S16 | The render-size patch to media_kit goes into `tool/tv_patch.sh` and `patch.ps1` with the others | It's another pub-cache patch to re-check on each bump | `M22.3` | — |
| S25 | Before writing that patch, try media_kit's own `VideoController.setSize` (in its API; `TvExoPlayer` stubs it) with the view's size in physical pixels, and see whether the pinned fork's Android controller resizes the `SurfaceTexture` and `android-surface-size` with it | It may make S16's patch unneeded | `M22.1` | 1–2 h |

### 5.5 Any Time

| # | Suggestion | Why | Size |
| :--- | :--- | :--- | :--- |
| S17 | A rule in `CLAUDE.md`'s toolchain section: no Flutter bump past the 3.47 line without reading its notes for Skia and Impeller on Android, and no bump that turns Impeller on until a spike plays a video under the see-through surface on `<physical-tv>` (1080p first) and on `<phone>`. When upstream makes that bump, it becomes a task of its own, and a decision gate for the user | §4.2 | 15 min now; the spike 1–2 days when it comes |
| S18 | Once M20 closes, move the finished milestones' sections (M1–M19) of `PLAN.md` and `PROGRESS.md` into `docs/tv/archive/`, kept greppable by task ID | Smaller live docs for every session (§4.10) | 1–2 h |
| S19 | For tablets, an emulator profile on the user's Mac for layout-only checks (1080p AVC on its software decoder) | No tablet to test on (§4.10) | 1 h to set up |
| S20 | Keep the names. `Tv*` and `lib/tv/` mean the fork's own code; `TvExo*` means ExoPlayer on any Android device; `TvPlatform.isTv` means the 10-foot UI only. One paragraph in `ARCHITECTURE.md` says so | Renaming touches CI's lists, tests, docs and every hook, and `M20.9` kept the app's name (the user, 2026-12-05) | Minutes |
| S26 | If `tv-sync-build.yml` is ever turned back on, it opens a pull request with upstream's merge instead of pushing `main`, so the TV checks run on it first. And the TV tests run each hook test for the TV, and for a stand-in phone on ExoPlayer and on mpv | The sync pushes `main` directly today when it runs (it's off); M20 adds a third case to every hook | 1–2 h |

---

## 6. Not Proposed

* **Turning Impeller on now**, or forking Flutter's embedding to keep Skia. §4.2 waits for upstream's bump, with a spike first.
* **Drawing ExoPlayer into a Flutter texture** like mpv: it would fix pinch zoom and the trailing frame, but loses HDR (`M20.2`).
* **A fallback to mpv on failure** on a phone: the user chose fail closed (`M20.3`, decision 3). M21's failure screen offers the other player for that video, which covers it by the user's hand.
* **Renaming the package or `lib/tv/`** (S20).
* **Reviving `rearchitecture/`**: it's parked by the user. Its premise P5 ("TV only", 2026-11-14) no longer holds since M20, so a revival would start from this review, not from its Way B.

---

## 7. The Architecture to Grow Into

Asked by the user on 2026-12-05, after §1–§6: which architecture suits the situation now. A recommendation, not decided.

**Recommended**: one app on upstream, as now, with the fork's layer grown into three seams. They are built inside the tasks that already change that code (`M20.4`, `M21`, `M18.5`), not as a milestone of their own, and the order of the milestones stays the user's.

### 7.1 Why Not the Others

* **Way B, a native TV app** (`rearchitecture/`): it was chosen against on 2026-11-14 for a TV-only app. With the phone in, it means two codebases, since the phone still needs this fork for ExoPlayer and HDR.
* **Way A's TV shell** (purpose-built TV screens on upstream's data): its gain is the D-pad's feel. What hurts now is playback and the player's choice, not focus. `M18.1` asks the user what they notice most; if that's the D-pad, Way A comes back for a look then.
* **Today's shape, unchanged**: it works, but each new device or player has added `if` lines in upstream files (22 for ExoPlayer so far), and M21 would add a third answer to "which player" (§4.3).

### 7.2 The Three Seams

1. **A device profile** (`lib/tv/`): one object, read once at start: the 10-foot UI or touch, whether video has to go to the video plane, the display's HDR types and ratio, the decoders, the heap and the SoC's maker. Today these are spread over `TvPlatform`, `TvExoSettings.load` and `TvExoCapabilities`. `TvPlatform.isTv` stays for the UI only; player code reads what the device can do, not whether it's a TV. A tablet, or a second TV, then fits without new checks.
2. **A playback plan per open** (S11, S12): `setDataSource` asks a planner once per open. The plan holds the player, the streams offered with each greyed one's reason, the buffer, the live source, the loudness extras, and in M22 the shader preset. One stable player (S12) swaps ExoPlayer and mpv inside it at that open. The view asks the plan whether it draws a texture (mpv) or the video plane (ExoPlayer). Upstream's controller keeps two call sites, the plan at an open and the view at a build; the header and the settings read the plan or the profile. In Kotlin, the player, the layer and the capability queries become separate classes on the same channel (S5).
3. **Settings by owner**: keys of their own for ExoPlayer, mpv and the thread ripper, shown by the profile and the player, each owner's entries spread into upstream's lists with one line (S2, S14). The ripper also becomes one service with one session object, in its own isolate (`M18.5`).

What stays: the D-pad layer (the focus engine, the adapters, the HUD), fail closed (`C26`), offer what plays (`C27`), one release line, and hooks of a few lines in upstream files.

### 7.3 Where It Goes

| Seam | Task | Added to the task's size |
| :--- | :--- | :--- |
| Device profile | Designed in `M21.1`, built in `M21.3` | 0.5–1 day |
| Playback plan and the factory | Designed in `M21.1`, built in `M21.3` | 1–2 days on top of M21's 5–8 |
| Settings by owner | ExoPlayer's buffer in `M20.4` (S2); the players' lists in `M21.4`; the ripper's any time (S14) | About a day in all |
| The ripper as a service | `M18.5` | Inside its 2–4 days |
| Kotlin split | `M20.5` or `M20.7` (S5) | 0.5 day |

What it buys: a new rule, device or setting is a change in `lib/tv/`, not in upstream's files; M21's presets and M22's read one plan; and an upstream merge meets fewer lines in upstream's two busiest player files.

**Upstream, optionally**: a small pull request to `bggRGjQaUbCoE/PiliPlus` adding a player-factory hook would remove most of the player hooks. Upstream closed PR 2145 (Media3 for HDR), so the odds are low; whether to try is the user's call.

---

## 8. The Second Review's Claims That Didn't Hold

A second review, which the user shared on 2026-12-06, was read against the code. What it found and the code bears out is in §4.1, S7, S12 and S21–S26. These didn't hold, or were already in place:

* **"`tv-sync-build.yml` publishes a release on every merge to `main`."** It is turned off (disabled by hand in Actions). Releases run only by hand (`tv-release.yml`), and none has run since 2026-11-19 (§2.8). Its sync-by-pull-request idea is kept as S26, for if it's turned back on.
* **"A zoomed inline video spills over the comments unless the layer is clipped."** Outside the hole, Flutter's page is opaque and above the layer, so a layer larger than the box stays hidden. Clipping the `SurfaceView` to the box is cheap and may save the compositor work, so `M20.7` can still do it.
* **"Keep an unmutated copy of the streams for M21."** `TvExoQualities.apply` does edit `PlayUrlModel` in place, but its report already keeps every stream it took out (that's how 仍要尝试 puts one back). S11's order, the rule before the filter, uses that. `TvExoPlayer.tryAnywayNext` as a global flag goes into the plan too.
* **Its links** point at files on the user's Mac by absolute path, so the file itself can't go into the repository (the privacy rule); this section stands in for it.

---

## 9. Where Each Suggestion Went (2026-12-06)

The user asked for the plan to be adjusted on the reviewer's call. M20's tasks were changed by the thread working on M20, since it was editing them; the rest are in `PLAN.md` on this review's branch. The design questions stay the user's, at `M21.2` and `M22.2`.

| # | Where it went |
| :--- | :--- |
| S21 | `M20.4`, the user's pick on 2026-12-06. Built there: the three functions moved to `lib/tv/tv_exo_recovery.dart`, and a phone falls back to the page's own; a stand-in phone test fetches a fresh link after a 403. Fixed with `M20.4` (PR #78) |
| S1 | `M20.4`: a release of `main` as it is before it merges, started by the user |
| S2 | Moved to M21 (`M21.3`): nothing needs it before the TV can play mpv, and the TV's migration costs the same then. This replaces §5.1's first proposal |
| S3, S4 | `M20.4` |
| S5 | Not planned: done if `M20.5` or `M20.7` finds the layer code hard to change in place |
| S6 | Already `M20.7`'s way (decision 5); the dirty check is part of its build. Built in `M20.7` (PR #80): the rect goes after each drawn frame, only when it changed |
| S7, S23 | `M20.5`. Built (PR #80): the cover until the first frame, and the layer let go under an opaque page; the seek on rebind left for the device pass |
| S22 | `M20.6` (仍要尝试 and 播放信息 on touch, the texts) and `M20.7` (画面比例). Built in both (PR #80) |
| S8, S24 | `M20.7` (S24 optional). S8 built (PR #80); S24 not taken |
| S9, S10, S19 | `M20.8`. S9 and S10 built (PR #80): CI analyzes all 26 changed upstream files and `tool/tv_upstream_hooks.sh` fails one left off; the docs say what phones do. S19 waits for the device pass |
| S11, S12, S13, and the device profile of §7 | M21: in its notes, `M21.1` (sized), `M21.2` (decided), `M21.3` and `M21.4`. M21 is now about 6.5–11 days |
| S14, S15 | M18: `M18.1` and `M18.5` |
| S16, S25 | M22: `M22.1` and `M22.3` |
| S17, S18, S26 | `PLAN.md`'s Phase 6 notes: the gate on Flutter bumps, the archive after M20, the sync by pull request |
| S20 | No task: the names stay, as advice |

### 9.1 Changed on 2026-12-08

Two studies of how the fork would be built if it started again from upstream (`PLAN.md`, Phase 6's notes) came back to several of these suggestions, and the user said yes to seven of their points. Where that moved a suggestion:

| # | Now |
| :--- | :--- |
| S2 | Confirmed for `M21.3`. Whether ExoPlayer's defaults follow the heap is for `M21.2` |
| S5 | Planned: `M21.3`'s first commit splits `TvExoPlayer.kt` by concern, the layer among the parts |
| S11, S12 | The user said yes to the stable player and a plan per open. `M21.1` had recommended the places one by one, so `M21.2` confirms it with the study's sizes |
| S14 | `M18.5` goes ahead as M18's main piece, and `M18.6` adds live acceleration to the same service, for both players |
| S17 | `M23.2`: the spike now, ahead of any bump. The gate on each bump stays |
| S18 | Moved to `M24.2`, in the docs milestone after M18 |
| S24, S26 | Still open. A shared table of refused hosts (which would cover S24) and syncs as pull requests (S26) are in `PLAN.md`'s "Not Scheduled", each with when to revisit it |
