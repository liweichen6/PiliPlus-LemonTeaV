# M21 Study: Where Upstream Assumes One Player

**Status**: ✅ `M21.1` done on 2026-12-06, from reading only. The code is the branch of PR #80 at `9fb0d22` (`main` at `b29c30f` with `M20.5`–`M20.8`'s cloud parts), media_kit at `73771ec` and media_kit_video at `85f0a69` as `pubspec.lock` pins them, and upstream PR 2145 at `d37d0a766`, fetched again the same day. Nothing here ran on a device.

This file is `M21.1` of [`PLAN.md`](./PLAN.md) (Milestone M21). It names every place that keeps the player for longer than one use, what a swap has to carry, and what the TV's HUD and settings show for each player. It sizes the review's stable player (`S12`) against changing those places one by one, drafts the plan per open (`S11`) and the device profile for `M21.2`, and answers whether a Dart timer can watch for mpv's freeze (`S13`). Every design point here is the user's to decide in `M21.2`.

## The Short Answer

* **Two upstream widgets keep the player**: `PlayOrPauseButton`, and the `SubtitleView` that `PLVideoPlayer` builds from the `VideoController` it kept in `initState`. Every other upstream place reads the player at each use, or listens through the controller, which outlives any player. The live room's size listener, which the review counted as a third, subscribes again after every open.
* **The controller already makes a player whenever it has none.** So a swap is "drop the old player at an open, and let upstream's own lines make the next". Upstream's code then sets the speed, the volume, the headers, the shaders, the subtitles and each open's options on the new player. Two values don't follow: `superResolutionType`, fixed from the first player, and `TvExoPlayer.tryAnywayNext`, a static the next ExoPlayer open takes.
* **Changing those places one by one** costs about 15 lines in 3 upstream files, one of them new to the fork (`play_pause_btn.dart`), and about 1–1.5 days with tests. **The stable player** (`S12`) costs about 1.5–2.5 days and no lines in upstream's widgets. But it has to copy upstream's mpv set-up and replay mpv's state on each swap, and it saves only those two widgets. **Recommended: one by one**, with a test that fails when an upstream file starts keeping the player.
* **The plan per open** works best with the rule run for each stream when the play link arrives, and again at the open. Each row of 画质 is then checked by the player that would play it, and no pick has to be predicted. About 1–1.5 days.
* **The device profile** gathers what is already read once at start (the heap, the SoC's maker, the display's HDR types). About half a day.
* **The stall watchdog can run.** During mpv's freeze on `<physical-tv>`, Dart's main thread stayed responsive (`M12.2`). But nothing may call that mpv again afterwards: the synchronous calls, and `dispose`, which ends mpv on the main thread 5 s later, would block it into an ANR. So the watchdog would set the stuck player aside and show the failure screen. Whether ExoPlayer can then get a decoder without a restart needs one 4K mpv run on `<physical-tv>`, with the user's go-ahead.
* **M21's size**: about 6–8.5 working days left, from 6.5–11 (§8).

## 1. Every Place That Keeps the Player

"Follows" means a swap made inside an open needs no change there. The line numbers are at `9fb0d22`.

### In upstream's controller (`lib/plugin/pl_player/controller.dart`)

| Place | What it keeps | A swap | Change |
| :--- | :--- | :--- | :--- |
| `_initPlayer` (859) | Makes ExoPlayer or mpv, by `TvExoChoice.forOpening`, and starts the listeners | Makes whichever the rule says | None in upstream's lines. `forOpening` reads the plan (§4) |
| `_createVideoController` (926) | Makes a player only when `_videoPlayerController` is null, then opens the media on it | Never drops a player | **The swap**: when the plan's player isn't the current one, `_removeListeners()`, dispose the old player, and set both fields to null, before upstream's `if (player == null)`. About 6 lines, one hook |
| `_videoController` (82) | ExoPlayer's `TvExoVideoController` or mpv's `VideoController` | Set again by `_initPlayer` | None (nulled by the swap) |
| `_startListeners` (1105) | Subscriptions to the player's streams, `assert(_subscriptions == null)` | Started again on the new player | None, once the swap calls `_removeListeners()` first |
| `_positionListeners`, `_statusListeners` (1069) | The danmaku feeder, the HUD and upstream's pages register here | On the controller, so they survive any player | None |
| `superResolutionType` (817, `late final`) | Starts as `disable` when the first player was ExoPlayer (`!TvExoChoice.active`), whatever is stored | After a swap to mpv, 超分辨率 would stay off | One line in the swap: on mpv for an animation, take the stored value |
| `setShader` (823) | Runs on a new player when `isAnim` and 超分辨率 is on (948) | Runs again after the swap | None, with the line above |
| `isAnim` (816, `late final`) | The first open's `pgcType`, for the controller's whole life (upstream's own) | Unchanged | None. The rule reads each open's own type from the page instead |
| `buffer`, `liveBuffer` (922, `late final`) | mpv's cache options, built once from upstream's keys | Every mpv the controller makes gets the same; ExoPlayer ignores them and reads `TvExoSettings` at each open | None for the swap. `S2` (the TV's own ExoPlayer buffer keys) is still needed before the TV can play mpv |
| `hwdec` (484, `late final`) | mpv's 硬解模式, read once | The same for each mpv | None |
| The speed | `_initializePlayer` (1051) sets `playbackSpeed` on any player whose rate differs | The new player starts at 1× and gets the speed | None. AvalonUltra lost it (`984c75eb`) because its backend wasn't a `Player`; here both are |
| The volume and headers | `_initPlayer` sets the stored 播放器音量 and the UA and referer on each player it makes | Set again | None |
| Each open's options | `_createVideoController` builds the cache, rotation, loudness and audio-filter extras for each open, by the current player | Built after the swap, for the new player | None |
| The audio session | One `audioSessionHandler` for the app; ExoPlayer leaves audio focus to it (`handleAudioFocus` false) | Unchanged | None. Disposing before making keeps one decoder and one audio output |
| The ripper's proxy (795) | Made for each open in `_createVideoController`, under a generation | Made again for the open | None. ExoPlayer answers `demuxer-cache-idle` for its auto concurrency |
| `refreshPlayer` (1037, 重载视频) | Opens the same media again on the same player | Same stream, so the same rule | None: 重载视频 never swaps |

### In upstream's widgets and pages

| Place | What it keeps | A swap | Change |
| :--- | :--- | :--- | :--- |
| `PLVideoPlayer`'s video (`view/view.dart` 2034) | Nothing: `TvExoView.of` and `SimpleVideo` read the player at each build | The `Obx` around them tracks only 画面比例 and 镜像, so it wouldn't rebuild | None upstream: `TvExoView.of` reads a counter the swap raises, which the `Obx` then tracks. ExoPlayer's hole and mpv's `SimpleVideo` are different widgets, so each swap builds the new one fresh |
| `_PLVideoPlayerState.videoController` (126, 268) | The `VideoController` from `initState`, for `SubtitleView` only (1355) | `SubtitleView` subscribes to `controller.player.stream.subtitle` once, in `initState`; media_kit_video's `didUpdateWidget` takes only the padding. ExoPlayer's subtitles come through the same stream (`TvExoPlayer` 1433) | 2 lines: the controller's current `videoController`, through a `lib/tv` getter that reads the counter, and a key on it |
| `PlayOrPauseButton` (`widgets/play_pause_btn.dart`) | The `Player` and its `stream.playing` subscription, from `initState`; in the phone's bottom bar and the live room's | The icon would follow the disposed player | About 6 lines: listen through the controller's `addStatusLister`, as PR 2145 did with its status. A new upstream file for the fork (27) |
| The live room's size (`controller_mixin/size.dart`) | `stream.size` of the player it found | `initLiveUrl` subscribes again after every `playerInit` (`controller.dart` 257) | None |
| 25 reads of `videoPlayerController` in 10 files (the video page's controller 8, `view.dart` 5, `header_control.dart` 3, `player_focus.dart` 2, the live room's controls 3, the post panel, replies, the local list, danmaku) | Nothing past the call | Read again at each use | None |

### In `lib/tv/`

| Place | What it keeps | Change |
| :--- | :--- | :--- |
| `TvExoPlayer._owner` and the channel's handler | The bridge serves one Media3 player, made with each `TvExoPlayer` and released on its dispose | None: ExoPlayer, mpv, ExoPlayer makes the bridge again, as a new controller does today |
| `TvExoPlayer.tryAnywayNext` | 仍要尝试 for the next ExoPlayer open | Into the plan: if the rule sends that open to mpv, the flag would wait for a later ExoPlayer open |
| `TvExoChoice.active` | Two answers: the current player, or the setting before one exists | The plan's answer |
| `TvExoQualities.onTv`, `TvExoLiveSource.onTv` | Run only when `active`, that is for the current player, before this open's rule | Run per stream by the rule (§4) |
| `lib/http/video.dart`'s `voiceBalance` | Asks for the measured loudness only when `active` | Ask whenever Android may play ExoPlayer: the rule runs after the answer. It's one more query parameter |
| `TvExoRecovery.page` | Finds the page's controllers at each call | None: mpv's opens never call it |

## 2. PR 2145's Swap, Read Again

PR 2145 (`PA733`, closed unmerged) put a Media3 backend beside media_kit for the HDR qualities and switched between them. AvalonUltra carries it. What broke there, and where each stands here:

* **`videoPlayerController` was null under the HDR backend**, so upstream's `!` crashed pause and seek (AvalonUltra `70744ad8`). Here both players implement `Player`, so it is never null.
* **The speed was lost** after a quality switch (`984c75eb`): the backend kept no rate and upstream's speed call went to media_kit. Here upstream's `_initializePlayer` sets it on the new player (§1).
* **It swapped in the middle of a video** for 镜像, 听视频 and 超分辨率 (`_requiresMpvOnlyFeature`, `switchToMediaKitBackend`), and fell back to mpv when its backend failed ("已使用兼容播放"). Here a swap happens only at an open (proposal 1), and a failure ends on the failure screen with the other player as a choice (`C26`, proposal 3). An mpv-only setting picked while ExoPlayer plays is a question for `M21.2` (§9).
* **The view was rebuilt by a counter** (`videoViewVersion`), the play button listened to the controller's status, and `SubtitleView` read its controller inside an `Obx`. Those are the same three changes §1 names.
* **Two players and one audio session**: AvalonUltra's iOS fixes (`ce432849`, `dd5b5792`) came from both being alive at once. Here the old player is disposed before the new one is made.

## 3. The Stable Player (`S12`) or the Places One by One

| | One by one (recommended) | The stable player |
| :--- | :--- | :--- |
| Upstream lines | About 15: the swap and 超分辨率 in `controller.dart` (7), `SubtitleView` in `view.dart` (2), `play_pause_btn.dart` (6) | About 5, where `_initPlayer` makes the stable player; none in widgets |
| Upstream files | 3, one new to the fork | 1 |
| What it carries | Upstream's own code, as for any new player (§1) | Everything set on the old player, replayed on the new: shaders, the audio filter, the subtitle track, the rate, the volume. Which of mpv's options stick is easy to get wrong |
| mpv's set-up | Upstream's `_initPlayer`, unchanged | A copy in `lib/tv` (options, `VideoController` set-up, `force-window`), or the same passed in as a function: either follows upstream's changes by hand |
| Its own code | The counter and its getter, about 30 lines | About 45 forwarded members (`TvExoPlayer` overrides 45), 16 streams and 17 state fields copied at each swap, and a stand-in `VideoController` that mirrors `id` and `rect`, since media_kit_video makes the real one from mpv's handle |
| Risk | A new upstream widget that keeps the player breaks silently on a swap. A test catches it: no upstream file under `lib/` may keep `videoPlayerController` or `videoController` in a field or `initState` beyond a short list, like `S3`'s | A new member in media_kit's `Player` stops the build (as it does for `TvExoPlayer` today); the first-frame future completes once for its whole life |
| Size, with tests | 1–1.5 days | 1.5–2.5 days |

The stable player's gain is that upstream's widgets never see a second player. Only two do today, and the guard test keeps that count honest at each sync.

## 4. The Plan Per Open (`S11`), Drafted

**When the rule runs.** The review proposed: upstream's preferred stream, unfiltered, then the rule, then that player's filter, then upstream's pick. Reading `_queryVideoUrl` and the 画质 menu, one change works better: **the rule runs for each stream** in the existing `TvExoQualities.onTv` hook, and each stream is checked by the player its rule gives it. ExoPlayer's streams go to its decoder query, as now; mpv's are offered as upstream offers them. Then:

* No row of 画质 is greyed for one player when the other plays it (proposal 5), and a row can say which player plays it.
* At the open, the same rule runs again in `_initPlayer`'s line, from the stream the page picked (`firstVideo`, found as `TvExoRecovery.page` finds the page). It gives the same answer as the row did. A quality picked later in the menu gets its own player, so "a quality change across a rule swaps once" needs nothing more.
* Nothing predicts upstream's pick, and nothing loops.

**What it holds**: the player; which rule matched, for 播放信息; the stream's row of the report; 仍要尝试 (from `tryAnywayNext`); the live source (`TvExoLiveSource`); whether ExoPlayer's loudness extras or mpv's audio filter apply; and in M22 the shader preset.

**Who reads it**: `_initPlayer` and the swap; `TvExoChoice.active`, so `header_control.dart`'s four checks keep their one line; `TvExoQualities` and `TvExoLiveSource`; `TvExoSettings`, for which buffer keys apply; the HUD.

**Downloads** (离线缓存) have no play link and no 画质 list. The rule reads the downloaded stream's codec and quality from the download's own record, at the open only.

**mpv's own check**: mpv has no decoder query, and upstream offers it every stream. What mpv does with 杜比视界 Profile 5 isn't tested here, on either device.

**Size**: 1–1.5 days, mostly in `lib/tv/`. The hooks keep their shape.

## 5. The Device Profile, Drafted

One object, read once at start, so player code asks what the device can do rather than whether it is a TV. `TvPlatform.isTv` stays for the UI.

| Field | Read today by | Used for |
| :--- | :--- | :--- |
| 10-foot or touch | `TvPlatform.isTv` | The UI only |
| The display's HDR types | `TvExoQualities._displayHdr`, at the first query | ExoPlayer's HDR rows; 自动's HDR rule |
| Whether mpv's texture path is unsafe above 1080p | Nothing: `M12`'s finding on `<physical-tv>` | 自动 sends 4K to ExoPlayer there; 仍要尝试's warning for mpv above 1080p. Not a limit: the user's rule still wins |
| The heap limit | `TvExoSettings.heapLimit`, at start | The buffer settings' notes |
| The SoC's maker | `TvExoSettings.socMaker`, at start | 图像比例「自动」's default (`M19.1`) |
| Whether 播放器内核 is offered, and where ExoPlayer can run | `TvExoChoice.offered`, Android only | The setting, and the rule |

**Size**: about half a day: the fields move, one new one is set by device kind, and each reader changes one line.

## 6. The Stall Watchdog (`S13`)

**What is known** (`M12.2`, session 1, 2026-10-27, in `PROGRESS.md`): in mpv's freeze, its core waits inside the decoder for a buffer that never comes back. Only a process restart cleared it. Dart's main thread stayed responsive in those runs. The ANRs on record came from a later Dart call that needed mpv's core.

**Which calls block** (media_kit at `73771ec`): `play`, `pause`, `seek`, `setRate` and `command` go through mpv's asynchronous API and don't block. `setProperty` and `getProperty` are synchronous. `dispose` stops the player with a 2 s timeout, then calls `mpv_terminate_destroy` on the main thread 5 s later. On a stuck core, any of the last three would block the main thread into an ANR.

**So a watchdog can work**, on these terms:

* **Detect**: a Dart timer, while the player is playing and not buffering, sees no `position` event for about 5 s. mpv reports `time-pos` many times a second while it plays, and a stuck core reports nothing. It reads only Dart's own state, as `TvExoFrameWatch.kt` does for ExoPlayer, and counts only time spent playing, so a pause or a rebuffer never looks like a stall.
* **Act**: never call that player again. Cancel its listeners, keep it out of the controller's `dispose` (it leaks until the app restarts), and show the failure screen: mpv stopped responding, restart the app, or play this video on ExoPlayer.
* **Unknown**: whether ExoPlayer can get a decoder while the stuck mpv holds its buffers. `M12.2` saw Android's `ResourceManagerService` reclaim the app's own decoder when another opened, which might free it, or might take the stuck one down. That needs one 4K mpv run on `<physical-tv>`, through `tool/tv_m17/run.sh`'s guard, with the user's go-ahead.

**mpv has no failure screen today.** Upstream toasts and retries. "A player that can't play a stream ends on the failure screen" (`M21.4`) needs one over mpv's `SimpleVideo` too. The view's failure screen can be reused.

**Size**: detection and the failure screen over mpv, about 1 day, inside `M21.4`.

## 7. What the TV Shows for Each Player

* **The HUD already follows the player.** Its ExoPlayer entries (画质 with reasons, 解码格式, 音质, 播放信息, 音量均衡, 图像比例) ask the current player each time (`_onExo`). Upstream's mpv entries come back by themselves for an mpv video: 超分辨率 for an animation, 播放器音量 above 100 %. Both stay out of the button editor (`M19.5`'s `pinnable: false`); proposed to keep it so.
* **The settings hide mpv's entries on the TV** (`TvExoSettings.shown`, `M19.5`). Once a rule can pick mpv there, they show with "（仅 mpv 内核生效）", as on a phone since `M20.7`.
* **播放器内核 isn't on the TV** (`TvExoChoice.offered` is phones and tablets). M21 adds it there, with 自动.
* **The see-through surface** turns off when no ExoPlayer view is mounted (`C28`), so mpv's texture draws into Flutter's own surface as before M17. That is the path that played 1080p on `<physical-tv>` before M17. A 1080p check after a swap belongs in `M21.5`.

## 8. Size, Revised

| Task | Was | Now | Why |
| :--- | :--- | :--- | :--- |
| `M21.1` | 1–1.5 | Done | This file |
| `M21.3` The swap | 3–5 | 3–4 | One by one 1–1.5; the plan 1–1.5; the profile 0.5; the TV's buffer keys (`S2`) 0.5. The stable player instead adds 0.5–1 |
| `M21.4` Presets, try once, the list | 1.5–2.5 | 2–3 | Adds mpv's failure screen and the watchdog's detection (1) |
| `M21.5` Device pass and docs | 1–1.5 | 1–1.5 | The 4K mpv run only if the user wants it |
| **M21** | 6.5–11 | **6–8.5 left** | A rule editor, if `M21.2` asks for one, still adds 1–2 |

## 9. For `M21.2`

Each is the user's call. Recommendations in brackets.

1. **The stable player or the places one by one** (`S12`). [One by one, with the guard test.]
2. **When the rule runs**: for each stream at the play link and again at the open, or once per open from upstream's preferred stream (`S11`). [For each stream.]
3. **The presets** (proposal 4): 自动 plays HDR and 杜比视界 on ExoPlayer, 番剧 at 1080p or below with 超分辨率 on mpv, and the rest on the device's default. On the TV, whether 自动 also sends anything above 1080p to ExoPlayer.
4. **仍要尝试 for 杜比视界 and for a stream with no decoder** (proposal 3).
5. **The watchdog**: set the stuck mpv aside and show the failure screen. [Yes.] Whether to run the 4K mpv test on `<physical-tv>` to learn if ExoPlayer can take over without a restart.
6. **An mpv-only setting picked while ExoPlayer plays** (超分辨率, 镜像): wait for the next open, or open the video again now on mpv at the same position, a swap the user asked for. [Open it again now.]
7. **播放器内核 on the TV**: 自动, ExoPlayer and mpv, with 自动 as the TV's default.
