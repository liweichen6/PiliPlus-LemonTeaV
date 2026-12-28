# Running on the Devices

Everything learned about running the app on the user's TV and phones: the devices' facts and quirks, adb's trouble on the Mac, the traps of a run, the network, and how a run ends. Gathered on 2026-12-17 from the cloud project's handoff and the harnesses' private notes, so that every harness reads the same facts.

The rules for device work are in `AGENTS.md` ("Device sessions" and "The User's Standing Rules"). Addresses, ports, serials and local paths are in `CLAUDE.local.md`, never here. Run logs go in `.scratch/` of the device worktree.

## 1. Every Device

* **Pin the device.** Set `ANDROID_SERIAL` in every helper: a phone on USB and the TV can both be in `adb devices`, and a run never touches the other one. `tool/tv_m12/`, `tool/tv_m13/`, `tool/tv_m17/`, `tool/tv_m20/phone_facts.sh` and `tool/tv_codecs.sh` read it.
* **Signed in means 无痕模式.** `<physical-tv>` and `<phone>` are signed in to the user's account. Before anything plays, 无痕模式 is on and read back (`退出无痕模式` on 我的 means it's on). Playing with it off changes the user's watch history: on M13.0a (2026-10-31) a show from 最近追剧 opened from the top, moved its saved position from 35:19 to 1:39 and jumped to the front of the list. While signed in, move with arrow keys and screenshot before every Select: a Select on `×` in 稍后再看 removes the video from the user's real list, and 设置's `退出登录` sits two rows below `WebDAV 设置`.
* **Quality the HUD saves.** A pick in the HUD's 画质 or 音质, a phone's fullscreen 画质 popup or its 选择画质 sheet saves 默认画质 or 默认音质, so the next video opens at it. Put the user's values back in 音视频设置 after a pick and read them back. On `<physical-tv>` (2026-12-04): 默认画质 1080P 60帧 (116), 默认音质 Hi-Res无损, 蜂窝 1080P 高清 and 192K. On `<phone>`: 默认画质 8K 超高清.
* **Resume positions.** The app resumes from the account's saved position, so a video can start seconds from its end. At the end it leaves fullscreen, and later keys land on the page behind it.
* **Logs.** Release dev builds turn the Dart `[TvExoPlayer]` log off (`log = kDebugMode`); a check that needs the open lines uses a build with `log = true`, kept uncommitted. The `m2010`, `m2011` and `m2012` lines (`M20.10`–`M20.12`) and the `m2718` ones (`M27.18`) need no such build: every dev app logs them, and a release app never does. Kotlin's other `TvExoPlayer` lines are in both. Stream `adb logcat` to a file from a run's start (`logcat -d` at the end loses the start on the TV), and never start a second stream into the same file: the lines double.
* **Flutter `3.50.3` semantics log error.** After a 画质 pick on a paused video while `uiautomator dump` has semantics enabled, logcat can print a `_updateSemanticsNodeGeometry` (`flushSemantics`, `flutter/flutter#195316`) error. It is harmless to playback; take a second dump if the first looks stale.
* **Shell traps.** In zsh a command held in a variable doesn't split into words, and `set -- $c` in a loop doesn't either: call `adb -s …` directly, use a function, or run such loops under `bash -c`. Never `pkill -f` a pattern inside the same `adb shell` command (it kills that shell and skips the rest), and don't filter `adb shell` output with `pgrep -f` (it matches its own shell).
* **Long waits.** A Claude session restart can kill background waits: start multi-hour waits with `nohup … & disown`, writing to a file in `.scratch/`. After a restart, check any running device wait and redo its device steps from the new session (section 6).
* **Checking that video moves.** `dumpsys SurfaceFlinger --latency '<layer name>'` gives the last frame's time against `/proc/uptime`. The app can have two `SurfaceView` video layers, and the one carrying video changes, so check each. `freezedetect` on a whole recording is fooled by moving danmaku: crop to a band below them.

## 2. `<physical-tv>`

### Facts

* The user's own TV, signed in to their account. Android 14, 32-bit only (`armeabi-v7a`), MediaTek (`c2.mtk.*` decoders), 4 cores. Build with `--target-platform android-arm`.
* Home alone uses about 1.4 cores. A load average near 20 at idle is kernel threads waiting, not a busy TV.
* The dev app (`PiliPlus TV dev`) carries the Mac's debug key, so device runs are built on the Mac: a build from another machine can't `adb install -r` over it. Never uninstall it: it's signed in.
* Each decoder start logs `hwRender:1, secure:0, gdec:0`. `hwRender:0` can come from the launcher's home-screen preview, not the app: check that the dev app is on top before acting on it.
* **Its video decoders' operating rates** (the frame rate times the speed; 2026-12-24, `M20.12`). At 4K they take up to 75 and refuse 89.91 and more (nothing between was tried): `NO_MEMORY` 5 to 49 ms after the request, and the decoder is gone. At 1080p the AVC decoder takes 119.88 and 120; HEVC was only asked for 60 there. They declare 60 at 4K (AVC, HEVC, AV1 and 杜比视界) and 120 at 1080p (AVC and HEVC), and since `M20.12` a higher speed asks for no more than that.
* **4K60 isn't smooth from 1.5x up**, whatever the rate: 13 to 47 % of the frames dropped at 1.5x, about 80 to 92 % at 2x on AVC and HDR10 (2026-12-24).
* **Heap and addresses** (2026-12-24, `M20.18`). Android gives an app a Java heap of 192 MB, and 512 MB when it asks for the large one, as this app does since `M20.18`. The kernel is 64-bit, so a 32-bit app has 4,096 MB of addresses. The dev app took at most 2,546 MB of them (`VmPeak`), with 4K60 and 4K 杜比视界.
* **Leaving a 4K video could close its page before `M20.18`** (11 of 31 leaves on 2026-12-24, 0 of 6 at 1080p; with the fix 0 of 35), and a build without the fix still does it: `logcat -b events` has `wm_destroy_activity … low-mem` up to 9 s after the leave, in the same process, and the return lands on the app's home page. So a script that runs such a build checks that the player is on top before each key after a return, and reads 无痕模式 back in the new page. The cause is in `PLAN.md`, `M20.18`.
* The AVC 1080p decoder holds about 350 ms of input before its first output.
* Flutter has no `1.ui` thread here: the UI runs on the main thread (`piliplus.tv.dev`).
* `/system/etc/preloaded-classes` holds `com.android.okhttp.ConfigAwareConnectionPool`, so `HttpURLConnection`'s limit of 5 idle connections is fixed in the zygote, and `http.maxConnections` set by the app likely does nothing (2026-12-12).
* `config_preventImeStartupUnlessTextEditor` is `true` (a vendor overlay; `<vm-tv>` has it `false`). See "The keyboard" below.

### adb and Wireless Debugging

* adb runs over 无线调试; the address is in `CLAUDE.local.md`. The port changes whenever 无线调试 is turned back on. Toggling the TV's Wi-Fi turns 无线调试 off, and so does waking the TV with the remote after a sleep.
* Find the new port with `adb mdns services`. If it lists nothing: `dns-sd -B _adb-tls-connect._tcp local.`, then `dns-sd -L <instance> _adb-tls-connect._tcp local.` and `dscacheutil -q host -a name <host>`. A port scan finds other open TV ports (HTTP services), so test the adb handshake, not just TCP. Keep a found address in `.scratch/`, never in a report.
* adb dropping isn't always a crash. `adbd` once restarted by itself mid-run, with the video still playing, and came back on a new port. On 2026-12-01 the user turned 无线调试 off with the remote (logcat showed remote keys in 开发者选项 → 无线调试). Check `uptime` on reconnect. `Connection refused` with ping answering means the TV is up. A dead ping suggests a shutdown, but not always (section 6): ask what's on screen before calling it a crash.
* `adb shell settings put` is denied in `.claude/settings.json`, and `setprop log.tag.*` was refused by Claude's auto-mode check (`DEV_NOTES.md` §7): the user runs those by hand.
* The TV has no curl or wget. Pushing a downloaded binary was refused; a self-written `HttpURLConnection` tester run with `app_process` was allowed (2026-12-02).

### Sleep and Wake

* `adb shell input keyevent KEYCODE_SLEEP` sleeps it (`mWakefulness=Asleep`). Do every device step first and sleep it last: it may stop answering adb while asleep.
* It can fall asleep by itself between runs while adb still answers: screenshots come back black and keys go nowhere. Check `dumpsys power | grep mWakefulness` before a run, and wake it with `input keyevent 224` (`KEYCODE_WAKEUP`, which never toggles power off).
* `KEYCODE_WAKEUP` over adb keeps the app on top. The remote's power button lands on the TV's home screen with the app behind it, so a Play then reaches the background media session. For a wake-then-Play test, wake by adb, or `am start -n …/MainActivity` before Play.
* Asleep for 2 h (2026-12-02/03), it kept its Wi-Fi up and adb answered every check. With 线程撕裂者 on, Media3 kept retrying loads through the ripper during sleep (8 s connect timeouts every 13 s for 30 min, then quiet), and the error showed at the wake. A paused player reloads by itself when the screen comes back, before Play.
* `adb reboot -p` shuts it fully down, only when the user asks for that: adb goes offline, pings stop, and turning it back on is by hand, with 无线调试 and a new port. Run `adb disconnect` and `adb kill-server` afterwards.

### 无痕模式

* Dev builds (`.dev`/`.debug`, e.g., `com.lemontea.piliplus.tv.dev`) default to in-memory 无痕模式 on every cold launch without touching Hive account storage, so tapping `退出无痕模式` still works in-session when signed-in live qualities are needed (release builds default off). Agents still read back the mode on 我的 before playing a video.
* On the TV only the temporary form (仅本次) exists: the dialog can't be confirmed with the D-pad, since Select on 保存为永久 goes to the icon behind it and turns the mode off again. Never press 保存为永久: it's a lasting setting of the user's account. A force-stop ends an in-session toggle.
* A tap can silently fail. On 2026-12-09 taps on 我的's header icons (无痕模式, 设置) stopped working while taps on the rail and in settings lists still worked, and a run played twice on the user's account with 无痕 off. Read the icon's state back after every tap, install and restart, and refuse to open a video unless it reads on.
* The D-pad path works: from 我的, `DOWN, RIGHT, UP×5` reaches the header row (focus on 评论记录), `RIGHT` to 无痕; check the yellow focus ring in a screenshot, then `CENTER`. Another path seen on 2026-12-02: from the avatar, `DOWN×5, Select`; `RIGHT, UP×5, RIGHT` is the icon.
* `adb shell input tap` at a node's dumped bounds works on the rail, settings rows and lists (2026-12-06). Read a fresh dump before each tap.

### Above 1080p, the Guard and the Media Service

* Every run above 1080p, video or live, goes through `tool/tv_m17/run.sh NAME SECS URL|-`, whose guard stops the dev app if video leaves the video plane. Check the decoder logs read `hwRender:1, gdec:0`, and run `./tool/tv_m17/health.sh quick` between heavy runs. `PKG=` points the scripts at another package.
* On 2026-10-31 a 2K live room seemed to shut the TV down. The crash track never tested 1440p, and live rooms had no guard then. `tool/tv_m17/run.sh`'s guard was confirmed to cover >1080p live rooms in `M18.7` and `M25.3` (2026-12-21, `1920x1440` room `1950882354` `3/3 DEVICE`, `0` guard stops). A live room's default 原画 can be above 1080p.
* `run.sh`'s sampler (from `tool/tv_m12/`) sends a wake key every 30 s, so the TV can't sleep while a run records. Stop a run with `kill -TERM` on the `tv_m12/run.sh` PID only: a broad `pkill -f` orphans the guard's logcat. It pushes `sampler.sh` to `/data/local/tmp/m12/`; remove that at the end.
* The guard dies with adb (`GUARD: logcat stream ended (adb dropped?)` or `GUARD: dumpsys SurfaceFlinger no answer over adb` mid-run, and `media.player: no answer over adb` at cleanup) and then nothing stops the video: on 2026-12-12 a bench build played 4K unguarded for 4 min. During long guarded runs, watch `${M12_RUNS}/m17-guard-NAME.txt` for `logcat stream ended` or `no answer` and stop playback as soon as adb is back.
* `C2BqBuffer failures` in `run.sh`'s count can be a stale thread in the codec service, not the run: read the `consecutive failures` line's "last successful dequeue" age.
* **The media service hang** (`M16.3`, again on 2026-11-19 and `M19.6`). `dumpsys -t 6 media.player` answers in about 0.15 s when healthy; a timeout means the media service is stuck and every new process hangs on the codec list. Since `M19.6` (2026-11-30), `解码能力` runs its codec query off the main thread (`TvExoCodecProbe.kt`) with a timeout and a stuck-service message instead of ANRing. ANR traces come from `adb bugreport` (`FS/data/anr/`). Only a TV restart clears a stuck service, and that's the user's: stop and tell them.
  * **The cause** (traced on 2026-12-23, with the same stacks as on 2026-11-19): not the app. The preview on Google TV's home screen has a decoder of its own, and it deadlocks in the vendor's codec service when an app starts seconds after the home screen shows. That time it was at 21:17:27 EST, after `install -r` over a playing app, then `am start`. From then on each preview on the home screen takes one of the media service's 17 threads for good. The 17th went at 23:16:26 EST, two hours later, and from there no video plays in any app. The app can't prevent it.
  * **Early signs in logcat**: a line `MediaCodec::reclaim(…)` from the launcher's process (`keep callback message for reclaim` in the app's own is ordinary), or `cannot dequeue buffer -19` going on for more than about 5 s. **At either, stop the run and tell the user.** `health.sh quick` doesn't see it coming: it says ok until the last thread is gone (`M27.8`).
  * **In a run**: leave the player before `install -r` or a force-stop. Don't drop to the home screen and start the app again within seconds: put another screen in front first, such as the TV's own 设置, which should stop the preview (inferred).
  * **A way out without a restart, not tried**: ending the launcher's process. Ask the user first. The stuck decoder would stay until a restart.
* **A start that never comes up** (2026-12-23, 23:08 EST; 1 of 116 starts of the dev app in the logs since 2026-12-21): the screen stays black, logcat has `failed to attach` or `start timeout` 10 s after `Start proc`, and no line from the new process. It stops right after the zygote's fork, before ART's first line (normally after about 18 ms), so before any of the app's code. The next start is fine. It's no reason to blame a build. If it happens again, save `ps -A -T -o PID,TID,S,PRI,SCH,TIME+,WCHAN,NAME` for that process and the zygote within the 10 s.
* A kernel panic shuts the TV down; it doesn't reboot. Tell the user at once (power on, turn 无线调试 back on).

### The Player HUD and Key Traps

* The HUD hides 5 s after the last key, and a screenshot takes about 3 s (up to 30 s over a slow link), so a key meant for the HUD can arrive after it hid: then Right seeks +10 s. Send a whole path in one `adb shell` call from a hidden HUD, and screenshot before every Select.
* Left seeks only while the HUD is hidden; to seek on a timer, send Left only. With the HUD hidden, Back leaves the player: check the screen before Back. After a Back, keys once landed on 稍后再看 and opened 即将移除该视频: check the screen between steps.
* With the user's layout: from a hidden HUD `DOWN` shows it with focus on the time bar, above it an icon row. `DOWN, UP` reaches 下个视频; two `RIGHT`s more reach 字幕 (CC), where `DOWN, CENTER` picks 中文. The menu is `DOWN, UP, RIGHT×3, CENTER` (focus goes 弹幕 → ⋮ when the top-right group has four icons; two `RIGHT`s when it has three). In the menu, 播放信息 is about 18–19 `DOWN`s and 重载视频 one above, depending on a 字幕 row. The menu passes 点赞, 投币, 收藏 and 稍后再看 on the way down: arrow keys only, screenshot before Select. Rows differ per video, and the layout changes, so when a path is unsure, ask the user to read the HUD.
* The quality list shows `4K 超高清` directly above `1080P 60帧`: screenshot before every confirm.
* The Menu key only toggles the HUD. Escape is `adb shell input keyevent KEYCODE_ESCAPE`.
* `input keyevent` has no duration, so a held key (Hold-Select) needs a `uinput` virtual keyboard.
* 重载视频 opens a fresh link with the same streams, so Media3 keeps both decoders: the easy way to make a decoder reuse. 下集 between parts of the same codec and size does it too.
* Videos opened by VIEW intent stack their pages; Back returns through each and reopens its player on the way. Six Backs from a stacked video page reach 退出 PiliPlus？; tap outside it to close.
* 点赞 and 三连 checks use a build that stubs them, so no coins are spent.

### Picture, HDR and Audio

* `screencap` composes the layers in software from SurfaceFlinger's numbers, so it can look right while the panel doesn't. The TV's vendor video path (`DispService`, `HuiVout`, `HISMW`) redraws the plane by its own 图像比例: on 自动 a source narrower than 16:9 is drawn 4:3 (log: `bIsWideRatio = 0`). Ask the user how the panel looks; grep those tags for what the TV did.
* The video layer is the app's newest `SurfaceView`: `dumpsys SurfaceFlinger | awk '/Output Layer/{n=$0} /hwc: layer/{print n " => " $0}'`. Its dataspace tells the mode: HDR10 `BT2020_ITU_PQ`, HLG `BT2020_ITU_HLG`, Dolby Vision the vendor's `0x10860000`. The TV reports no HDR/SDR ratio, so `getHdrSdrRatio()` is useless there.
* The TV shows a "Dolby Vision Max 2" badge for about a second as a Dolby Vision video starts (the user, 2026-11-15): ask them to watch the first second.
* Bilibili offers this TV no HDR Vivid (129); such uploads arrive as 125. 杜比全景声 passes through at 1x (no audio decoder starts). At any other speed `c2.mtk.ac3.decoder` decodes it (E-AC-3, with or without Atmos) to 2 channels at most, so it's stereo then; the log's `NoSupport` for its 6 channels is harmless (`M20.17`, 2026-12-24).
* It decodes about 2.9 s of that sound a second, so 3x held for more than about 2.5 s stutters (57 underruns in a 6 s hold); up to 2x there were none (`M20.19`, 2026-12-24).
* The TV mutes its own output when a sound starts, which the app can't change. At a start of 直通 its eARC output stays muted until 0.42 to 0.48 s after the output is asked for; at a start of PCM after 直通 the mute ends 0.16 to 0.28 s after the old sound's end. eARC carries MAT for both (`M20.19`, 2026-12-24).

### The Keyboard

With `config_preventImeStartupUnlessTextEditor` on, Android answers the app's start-input with `NO_EDITOR` and unbinds Gboard, because `FlutterView` isn't a text editor. Gboard still draws, but remote keys skip it and move the app's focus. Since 2026-11-07 a 1x1 `ImeProxyView` in `TvBridge.kt` takes Android focus while the keyboard is open and forwards input to the Flutter view. If typing or the keyboard's D-pad breaks, check `dumpsys input_method` ("Input method client state": `mBindSequence`, and `mServedView` should be the proxy) before touching Dart focus code. The TV's Gboard types pinyin until switched to English.

### Live Rooms

* Live play URLs go out with the heartbeat account, so 无痕模式 gets only signed-out qualities: 超清 720p in H.264 and HEVC, 蓝光 only in AV1.
* 切换路线 in a live room stores its choice for good.
* From this network the HLS TS host (`gotcha105`) often 404s or times out; fMP4 (`gotcha207`) and FLV (`gotcha07`) answer. A TS failure there is the CDN, not the player.
* To find a live room: `https://api.live.bilibili.com/room/v1/Area/getListByAreaID?areaId=0&sort=online&pageSize=8&page=1` (no login). Rooms go offline; check before a run. To read a stream's real resolution, read its fMP4 init segment's `tkhd` and sample entry.
* 直播加速 runs through the shared Kotlin loopback service (`TvRipperLive.kt` / `TvLiveAccel.kt`, `M18.6`–`M18.7`) for both ExoPlayer and mpv on Android; it helps rooms below the TV's throughput and only slows the first frame above it (2026-12-02, measured during the Wi-Fi glitch in section 7).

### Measuring

* toybox `top -H -b -d 2`: the first interval is about 0.4 s, not 2 s; from the third block %CPU can go negative; some live threads drop out of some blocks. Use each thread's `TIME+` growth over the real span, carrying the last known value.
* In the M13 probe (`tool/tv_m13/`), `over16ms` is frame latency, not dropped frames: report Flutter's fps (frames per window over its length) beside it. `moved=0 handled=1` means focus moved but the ring's rect didn't.

### The Official TV App

* Never modify it (`AGENTS.md`'s standing rules). Reading its APK and watching it passively over adb are fine.
* It plays smoothly when its port-80 traffic is redirected to the thread ripper run as a LAN proxy (`btr-lan-proxy`, a separate repository of the user's; checked by the user on 2026-11-13). The user's gateway holds the two NAT rules for it. A DNS override doesn't work (the app resolves CDN hosts over its own HTTP DNS), the proxy forwards the player's own Referer (none), and when the proxy is down the app falls back to HTTPS around it. Dolby Vision and SponsorBlock aren't possible on that route. If the user reports buffering there, first check that the proxy runs and the rules are on.

## 3. `<phone>`

* Xiaomi, HyperOS, Android 17 (API 37), arm64, 1440x3200 at 120 Hz. Dolby Vision, HDR10, HLG and HDR10+ (`c2.qti.dv.decoder`). Signed in. Pick it from `adb devices -l` by model.
* Every decoder reports `feature-detached-surface = 0`, so `M20.5`'s detached surface never applies: Home releases the decoder, and the picture waits for the next keyframe (0.4–4.2 s).
* Dev builds (`.dev`/`.debug`, e.g., `com.lemontea.piliplus.tv.dev`) default to in-memory 无痕模式 on every cold launch without touching Hive account storage, so tapping `退出无痕模式` still works in-session when signed-in live qualities are needed (release builds default off). The user also manually set `保存为永久` on `<phone>`'s dev build, though HyperOS kills the app in the background and the user uses the phone. Agents still read back 我的 for 无痕模式 after every app start before playing a video and never press `保存为永久` themselves: if off, tap `进入无痕模式` and let the dialog time out (`仅本次`); a force-stop ends that temporary mode.
* 默认画质 is 8K 超高清, so a plain open plays 4K. Set 1080P 60帧 for a run and put 8K back after.
* Videos open straight into fullscreen. Controls hide in about 3 s: send the tap that shows them and the button's tap in one `adb shell` call. In landscape the side sheet scrolls only with slow swipes (900 ms), and 播放信息 only with a fling.
* The screen locks with a PIN: ask the user to unlock it and turn on Keep screen on, and to turn it off after.
* Logs aren't silenced. Raw `screencap` loops run about 7–8 a second.
* After a Claude session restart `adb devices` may list nothing though the phone is on USB: `adb kill-server` and `start-server` outside the sandbox (section 6). Installing needs `USB 安装` and `USB 调试（安全设置）` on.
* 听音频 plays the 备用URL audio link on its own mpv with no fallback: on `upos-hz-mirrorakam.akamaized.net` it loads nothing and sits at 00:00, and Back restarts the video at 0:00; on `upos-sz-mirrorcosov` it plays (upstream's page).

## 4. `<phone-2>`

* nubia RedMagic, RedMagicOS 11, Android 16, arm64, 1216x2688 at 144 Hz (panel 120 Hz in the frame checks: one missed vsync is a 16.6 ms interval). HDR10 and HLG only: no Dolby Vision display or decoder. No AC-3 or E-AC-3 decoder either, so 音质 doesn't offer 杜比全景声 (2026-12-24). Android gives an app a Java heap of 256 MB, and 512 MB when it asks for the large one (2026-12-24).
* RedMagic OS sets `log.tag=S`, so logcat shows nothing from any app. The user runs `adb -d shell setprop log.tag.flutter V` and `setprop log.tag.TvExoPlayer V` by hand (Claude's auto-mode check refuses them, `DEV_NOTES.md` §7); give them the commands, and to undo `setprop log.tag.flutter "''"` (or a restart). Every other tag stays silent and the drop box is empty, so a crash shows only as a pid change.
* Two more things that silence hides (2026-12-24): Android's garbage collection lines, whose pauses `atrace` shows instead (`dalvik`, with `-b 40960`; at `-b 16384` it lost part of a run), and the decoder lines `tool/tv_m17/run.sh`'s guard reads. The guard finds no layer rows here either, so it can't tell whether a video is on the video plane.
* Without logs: 更多设置 → 播放信息 names the player and the decoder; a play link's `deadline` (fetch time + 2 h) shows whether a fresh link was fetched; the Java heap in `dumpsys meminfo` shows the buffer cap; `dumpsys gpu` shows `createdVulkanSwapchain` 1 under Impeller on Vulkan.
* `dumpsys SurfaceFlinger --latency` needs the layer's name with its hex prefix, as `--list` prints it (e.g. `34e15bd SurfaceView[…](BLAST)#N`); without it the dump is empty.
* Tapping the inline player's upper half can open a danmaku's 点赞/举报 popup: tap low on the video (about y=735) to show the controls.
* The screen locks after 2 min; the user turns on 保持唤醒 for a run.
* The M13 step probe logs nothing on a phone: it hangs off `TvNavigation`, which mounts on the TV only.
* Dev builds (`.dev`/`.debug`, e.g., `com.lemontea.piliplus.tv.dev`) default to in-memory 无痕模式 on every cold launch without touching Hive account storage, so tapping `退出无痕模式` still works in-session when signed-in live qualities are needed (release builds default off). The user also manually set `保存为永久` on `<phone-2>`'s dev build; agents still read back 无痕模式 on 我的 before playing a video and never press `保存为永久` themselves.

## 5. `<vm-tv>`

* The Android TV emulator: arm64, signed out, 1080p and below. Check 我的 before assuming the login state.
* It starts only with an explicit skin: `emulator -avd Television_4K -no-window -skin 3840x2160 -no-snapshot-save -no-boot-anim -no-audio`. It lives in a custom AVD folder, which belongs in `CLAUDE.local.md`. Stop it with `adb -s emulator-5554 shell sync`, then `adb -s emulator-5554 emu kill`: without the sync, an app installed just before can be gone on the next boot (`install -r` with the same signature brings it back).
* Its H.264 decoder takes the video and never outputs a frame, so mpv stays on 加载中, and leaving can ANR the app: turn 开启硬解 off for a playing run and back on after. Media3 plays there (goldfish H.264, software HEVC and AV1).
* `adb exec-out screencap` can hang after a reinstall while the emulator's graphics sit at 100%: wrap screenshots in `timeout`; if it stalls, `shell sync`, `emu kill` and boot again. adb can't hold a key there.
* It can't cut one app's network (no root; `eth0` ignores airplane mode and `svc wifi`): force a failure with a build switch instead.
* `raster` of 33–48 ms on a frame right after another is the emulator, not painting.

## 6. adb Trouble on the Mac

* **The sandbox.** If a session's first `adb` call runs inside the tool sandbox, the adb server starts there, and every later `adb connect` fails with `No route to host`. Run every `adb` call outside the sandbox; to fix, `adb kill-server`, `adb start-server`, `adb connect` outside it.
* **A server from an old session.** After a Claude session restarts, the adb server the old session started loses the LAN while ping works (2026-12-02, twice), and its own `kill-server` retries from the old process tree keep failing (2026-12-04). A fresh `kill-server`, `start-server`, `connect` from the new session works at once. It also happened once with no restart (2026-12-12).
* **macOS Local Network permission.** If python also gets errno 65 while Apple's `nc` or `curl` connect, the app running the session lacks Local Network permission: ask the user to allow it (System Settings → Privacy & Security → Local Network, for Claude and Antigravity). Don't relay around it through `nc`. Restarting adb's server after that fixed it on 2026-12-16.
* **A dead ping isn't proof.** On 2026-12-16 ping and python both got `No route to host` for about 20 minutes while the user's own adb reached the TV, then everything worked with nothing changed and no reboot. Tell the coordinator, and retry once later before assuming a shutdown.
* **The media service** hang and `health.sh`: section 2.

## 7. The Network and the CDN

* The user is overseas, about 280 ms from the mainland mirrors. A new connection's first byte takes about 1.0 s against 0.3 s on a reused one; the play API's node (`mirrorakam`) about 0.2 s new and 0.07 s reused. One connection to one host gets about 0.3–0.55 MB/s.
* With 线程撕裂者 off, the player's direct requests to `mirrorakam` often get 403, and 备用URL alternates between `upos-sz-mirrorcosov` (plays) and `upos-hz-mirrorakam.akamaized.net` (403), sometimes a minute apart; after a force-stop the first 备用URL open named akamai 5 times of 5 (2026-12-03). With it on, CDN 设置 has no effect: the ripper builds its own pool from the play links.
* **HTTP 567** from `upos-sz-mirrorcosov.bilivideo.com` means the request had no `Range` header; the same request with `Range: bytes=0-` gets 206. `upos-hz-mirrorakam.akamaized.net` answers 200 without `Range`. Both need a Bilibili Referer or answer 403. Media3's `DefaultHttpDataSource` sends no `Range` for a read from byte 0 with no length; the ripper and mpv always send one (fixed for Media3 in `M17.5`, 2026-11-14). The user wrote it up before: the issue `the1812/Bilibili-Evolved#5857` and the README of their `Bilibili-Evolved-MultiThread-Download` plugin. A web search for "567" finds nothing.
* Don't loop playback with the ripper off: on 2026-11-14 three such runs (23 refused requests) were followed by an hour in which `mirrorcosov` served nothing to the dev app, mpv included. The logs can't tell whether the runs caused it.
* Play links' `deadline` is 2 h after the request.
* **A sudden slow TV** (about 5 Mbit/s on 2026-12-02) was the TV's Wi-Fi; the radio's numbers (RSSI −40, link 1201 Mbps) looked the same before and after. Toggling the TV's Wi-Fi fixed it (500+ Mbit/s), and turned 无线调试 off. On 2026-12-09 the TV downloaded 116 Mbit/s on one connection and 374–426 on 4–8; the app received 13–17 Mbit/s at 4K 杜比视界 through 线程撕裂者, so 4K there is limited above the Wi-Fi.
* 4K HDR on Media3 rebuffered with a 4 MB buffer cap (about 1.6 s at 20 Mbps) in `M17.5`; the defaults since are in `PLAYBACK_PARAMETERS.md`.

## 8. Test Content

* `BV1NGZtBwELa`: 3:38, Dolby Vision Profile 8 (1080p and 4K), 30 fps, 杜比全景声 audio, heavy danmaku; resumed at 0:48 on 2026-11-14.
* `BV1uV4y1d7K2`: HDR 真彩 (HDR10).
* `BV1kMxM6FECM`: 57:14, 4K60 AVC and AV1, subtitles; it resumes about a minute from its end, and 55 Left presses in one `adb shell` loop bring it back to about 29:50.
* `BV1fiHN6zEfx`: 5:31; resumed at 1:09.
* `BV1kX4y197P4`: Dolby Vision Profile 5, 3996 wide (p1), and Profile 8.4 (p2).
* `BV1KqfzBqEhT`: Hi-Res FLAC.
* `BV1beNcz2ECq`: four parts; p1's HDR 真彩 (HEVC level 5.2, 4K120) is refused, and 仍要尝试 fails cleanly in the decoder about 3 s in: the TV refuses the rate of 120 its frame rate asks for (2026-12-04, twice; again on 2026-12-24 with `M20.12`'s cap, 3.3 s in). A second try straight after a failed one wasn't asked for it, and didn't fail (once, paused).
* Live room `7734200`: default 原画 may be above 1080p. Room `53428`'s 原画 was 1080p60 HEVC (2026-11-15). No room offered 2K or 4K by qn on 2026-11-17.

## 9. How a Run Ends

The last run of a chain ends with these steps, in the same chain, not left for a later session (on 2026-12-16 a chain ended without them and the TV stayed awake 5.5 h):

1. Stop what the run started: force-stop the app if it's a test build, remove pushed files (`/data/local/tmp/m12/` and others), and put back any setting the run changed (线程撕裂者 after a ripper-off baseline, 开启硬解 on `<vm-tv>`, a phone's volume and 默认画质).
2. Install a clean build of `origin/main` as the dev app, with the player left first (on the TV, section 2's media service hang).
3. Read back 默认画质 1080P 60帧, 线程撕裂者 on and 无痕模式 on.
4. `adb shell input keyevent KEYCODE_SLEEP`, and say in the report that the TV is asleep.
