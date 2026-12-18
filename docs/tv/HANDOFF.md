# Handoff: From the Cloud Project to Claude Code on the Mac (2026-12-17)

From 2026-11-28 to 2026-12-17 the work ran in a cloud project: a coordinator that talked with the user and one thread per task, with device runs sent to a Claude Code session on the user's Mac through Remote Control. From 2026-12-17 the work runs in Claude Code on the Mac itself, which has adb, Flutter and the clone. This file says where things stand and what the cloud sessions knew that the rest of the repository doesn't say in one place.

Read `AGENTS.md` first (`CLAUDE.md` imports it). It and `docs/tv/PLAN.md`'s Execution Rules are the rules; this file doesn't change them. Addresses, serials and anything else the privacy rule keeps out of the repository go in `CLAUDE.local.md` (template: `.claude/CLAUDE.local.example.md`).

## 1. The User's Standing Rules

These are the user's own words or decisions, with their dates. `CLAUDE.md` carries most of them.

* **Treat the repository like you own it** (2026-11-28). Push task branches, open pull requests, build dev APKs and run device checks without asking. Stop only for what needs the user's hands or decision: a choice the plan leaves to them, a TV restart, or a step that can't be undone. `CLAUDE.md` rule 3 says this since 2026-12-16, at the user's ask.
* **Merge once the check is green, without asking** (2026-11-29). Never push to `main`.
* **Run the TV's tests yourself, waking the TV as needed** (2026-11-29). If the TV can't be found (off, or 无线调试 dropped), hold and ask the user.
* **Put the TV to sleep when a run ends** (2026-11-29): `adb shell input keyevent KEYCODE_SLEEP`, and say so in the report. A background chain of runs must end with the sleep itself: on 2026-12-16 a chain finished and the TV stayed awake 5 h until the session came back.
* **The TV is free for tests, 4K included, until the user says it's in use** (2026-12-12). Still stop for a TV restart, a hung media service and memory-pressure runs. Since 2026-12-17 runs above 1080p, video or live, need no ask (guarded, `AGENTS.md`).
* **One coordinator, parallel workers, merge after the device check** (2026-12-17): `AGENTS.md`'s Coordinator Protocol and rules 3–4.
* **线程撕裂者 stays on** (2026-12-11): "the only possible method to prevent vids from buffering every second". Make it cheaper and quicker; don't propose turning it off.
* **No hard limits on what users can pick** (2026-11-30): safe defaults, try once, and a clear failure screen, never a crash.
* **When the user is away from the TV**, fix several tasks in code together and hold the device checks until they're back (2026-11-28). This matters only when they say the TV is in use.
* **The order of milestones, and of tasks inside one, is the user's.** Put a gate's decision to them with a recommendation.
* **Changing the repository's own oversight rules** (`CLAUDE.md` rule 3, the permissions in `.claude/settings.json`) needs the user's own ask.
* Times for the user are in America/New_York.

## 2. Where the Work Stands

The order (the user, 2026-12-10; `M25` added 2026-12-16): **M18** (in progress), then **M25**, **M24**, **M22**, **M21**. **M20** waits on the user's own use of the phones. **M19** and **M23** are done.

### M18: Playback Performance on ExoPlayer (in progress)

* **Done**: `M18.1` (the baseline; the user's one concern is the TV's weak CPU, shared by the ripper, heavy danmaku and the decoder), `M18.2` (the gate: one Kotlin ripper service, the bar confirmed, `M18.4` dropped), `M18.5` (the Kotlin ripper, closed 2026-12-13 with UI p90 and 4K's D-pad at the line).
* **`M18.3`, Start-Up and Seeking, in progress since 2026-12-13** on the user's card "Close M18.5, then M18.3", which covers the resume start, the start stalls and the switch of quality, and lets the ripper's start change. Ten TV checks so far; each is a `PROGRESS.md` entry and a bullet under `M18.3` in `PLAN.md`. What changed, all in the Kotlin ripper:
  * PRs 114–129: a third copy for a silent piece, warm-up connections while the index is read, the play API's own node in a resume start's race, the first bytes passed on as they arrive, the ripper's loop and its writes ahead of its reads and then off the loop, the probe's copies at once, an all-silent piece moved on after 2 s, a probe of 128 KiB, and warm-ups to the probe's first node.
  * PRs 132 and 133 (the code review of 2026-12-16): a dead link no longer recurses, posted blocks report their failures, and a switch of quality keeps the old session serving until the player moves (load errors 23 to 0 on the TV).
  * PRs 136 and 137: a node with a request unanswered over 1.5 s gets none of a start's pieces, and the pieces keep their size. The trial piece that stalled 2 of 18 resume starts before stalled none of 24 since. The resume start's first frame is 0.05–0.16 s later than before, not shown to be theirs (the tenth check).
* **The eleventh check** (2026-12-17, section 6): at the median the starts meet `M18.2`'s bar.
* **Next in `M18.3` is the user's call**: close it with its tails left and their reasons, or first work one of them. The tails: new connections to `mirrorakam` that stall or fail at a start (every start over 1 s in the eleventh check), the third batch's trial piece on a node not yet measured, the start's CPU (the ripper's 0.7–0.8 of a core while the TV's cores are full), the seek's open load, copies that trickle at about 50 KB/s and hold a piece (the eighth check's 11 s 4K stall), the black screen after waking the TV (`M19.4`'s, left to `M18.3`), `mirrorhw`'s slow name lookups, and idle connections kept only 30 s between videos.
* **Then `M18.6`** (live acceleration in the shared ripper; `TvLiveAccel.kt` still uses `HttpURLConnection`, and its steps 1–2 in `PLAN.md` still describe the Dart route) and **`M18.7`** (the device pass, a soak and the docs). `M18.7` also carries:
  * the two phone checks moved from `M20.8` (the user, 2026-12-16): a pause past the play link's deadline (about 2 h) recovering as on the TV, and a refused host recovering, beside the mpv run on the Kotlin ripper on `<phone>`;
  * the user's call on removing the Dart ripper;
  * the Kotlin service in `ARCHITECTURE.md` and `REVIEW.md` (not "an isolate");
  * stale M18 text: the Goal ("one service in its own isolate"), the Status paragraph dated 2026-11-15 that ends "M18.2 is next", and the Roadmap row's Focus and Scope (no `TvRipper*.kt`).
  * a release that has the Kotlin ripper, for the soak: the latest, `v2.2.1-fork.6294` (2026-12-10), predates it.
* **Tools**: `tool/tv_m18/start_trace.patch` (logs Media3's loads and the ripper's requests, probe, heads and pieces; never shipped), `no_opener.patch`, `bench.patch` and `bench.py`. Regenerate a trace patch in a scratch copy of the tree, never with `git checkout` on a file that has uncommitted work. The workloads `W1`–`W5` are `M18.1`'s. The runs' logs and reports are in `.scratch/m181/` to `.scratch/m183m/` on the Mac.
* **Branch**: the cloud thread used `claude/project-thread-nvfp9m`; it holds nothing that isn't on `main`. Start new work on `claude/tv-m18-<topic>`.

### M25: Upstream's New `main` and Flutter 3.50 (after M18)

Upstream's `main` moved to `b361d3e` (2026-12-16) without a release: 33 commits, Flutter 3.50.3, Dart >=3.14, AGP 9.3.1, Kotlin 2.4.20, Java 21, and a UI refactor of 385 files. 16 of the fork's 26 hooked upstream files changed; a trial merge conflicts in `lib/pages/main/controller.dart`, `pl_player/controller.dart`, `pl_player/view/view.dart` and `lib/scripts/patch.ps1`. The user's pick (2026-12-16): take it as `M25` after M18 and before M24, from upstream's `main` as it is when M18 closes, or its release if one comes. `M25.1` reads Flutter 3.50's notes for Impeller on Android first (`S17`).

### M24: The Docs Brought Up to Date (after M25)

`M24.2` is done (2026-12-18, moved ahead by the user on 2026-12-17): the finished milestones' sections of `PLAN.md` and `PROGRESS.md` are in `docs/tv/archive/`, and `docs/tv/INDEX.md` lists every doc. Find a task with `grep -rn '<ID>' docs/tv/`.

`M24.1` is a gate. Its "Known so far" list in `PLAN.md` holds findings no task took: 发评论's FAB out of the D-pad's reach, a live room's 发送弹幕 bar never a focus stop, a held Select on a 搜索历史 chip running its search, danmaku frozen over the failure screen, and Media3 and OkHttp missing from 开源许可.

### M22: mpv Picture Quality, and M21: Player Rules

* `M22` waits on the user's own research into shaders. mpv renders at the video's size on Android, so upscalers never run until that changes.
* `M21.2` is the user's gate. Open: the one-by-one swap (`M21.1`'s pick) against the stable player the user said yes to on 2026-12-08, and rules the user sets under 播放器内核. `M21.3`'s first step (`TvExoPlayer.kt` split) is merged; `M21.6` and `M21.7` were done ahead of their place.

### M20: ExoPlayer on Phones and Tablets (waits on the user)

`M20.8` closes when the user says their own use of the phones is fine. Two bugs from that use are recorded as `M20.10` and `M20.11` (2026-12-17); when to fix them is the user's call:

* **`M20.10`**: a paused video comes back a few seconds ahead after another app. Likely Media3 dropping `M20.8`'s seek to the current position while paused, so the new decoder starts at the next keyframe.
* **`M20.11`**: 音量均衡's 标准 and 高动态 aren't heard on a phone. A change reaches only the next open, and 播放信息 shows the setting's name, not the gain sent.

Other phone items left for the user to place: 听音频 on an Akamai mirror sits silent (upstream's page), a pinch zoom that stays after leaving fullscreen, and 截图 under ExoPlayer (PixelCopy, not built).

## 3. Devices

* **`<physical-tv>`**: the user's TV, signed in to their account. 32-bit only (`armeabi-v7a`), Android 14, MediaTek (`c2.mtk.*` decoders), 4 cores; build with `--target-platform android-arm`. Home alone uses about 1.4 cores.
  * adb is over 无线调试; the address is in `CLAUDE.local.md`. The port changes whenever 无线调试 is turned back on, and toggling the TV's Wi-Fi turns it off; `adb mdns services` finds the new port.
  * When adb fails while the TV answers pings: check macOS's Local Network permission for the terminal running Claude Code, then restart adb's server (`adb kill-server`, `adb connect`), which fixed it on 2026-12-16.
  * The dev app carries the Mac's debug key (the Mac's clone has no `android/key.properties`), so build device runs on the Mac. Never uninstall the dev app.
  * 无痕模式 turned on by a tap lasts for that launch only (仅本次), and a tap can silently fail. Read it back after every tap, install and restart, and refuse to open a video unless it reads back on. Never press 保存为永久, a lasting setting of the user's account.
  * Above 1080p, run through `tool/tv_m17/run.sh`'s guard, check the decoder logs (`hwRender:1, gdec:0`), and run `./tool/tv_m17/health.sh quick` between heavy runs. If it hangs (`M19.6`), stop and tell the user: only a TV restart clears it.
  * `adb shell settings put` is denied in `.claude/settings.json`, and `setprop log.tag.*` was refused too: the user runs those by hand.
  * Smaller quirks: a key hold needs a `uinput` virtual keyboard (`input keyevent` has no duration); the HUD hides 5 s after a key; the TV's Gboard types pinyin until switched to English; 切换路线 in a live room stores its choice for good; 点赞 and 三连 checks use a build that stubs them so no coins are spent; adb taps on 我的's header icons stopped working on 2026-12-09 (the D-pad works).
* **`<phone>`** (arm64, HyperOS, Android 17, 杜比视界) and **`<phone-2>`** (arm64, Android 16, HDR10 and HLG only), both over USB. Keep media volume at 0 during a run and restore it after; check that a menu is open before a swipe. `<phone-2>` silences app logs until the user runs `adb -d shell setprop log.tag.flutter V` by hand (and unsets it after).
* **`<vm-tv>`**: signed out, 1080p and below.

## 4. The Network

The user is overseas, about 280 ms from the mainland mirrors. A new connection's first byte takes about 1.0 s against 0.3 s on a reused one; the play API's node (`mirrorakam`) about 0.2 s new and 0.07 s reused. With the ripper off, the player's direct requests to `mirrorakam` often get 403. With the ripper on, CDN 设置 has no effect: the ripper builds its own pool from the play links. A sudden slow TV (about 5 Mbit/s on 2026-12-02) was the TV's Wi-Fi; toggling it fixed it, and turns 无线调试 off.

## 5. Repository Housekeeping

* **Workflows**: `tv-checks.yml` on every pull request (about 8 minutes); `tv-release.yml` by hand only, and the in-app updater offers each release; `tv-sync-build.yml` and upstream's workflows stay off.
* **Old branches**: 17 branches fully merged into `main` (`claude/project-thread-*` from the cloud threads, and `claude/tv-m19-review-plan`) that the user asked to delete on 2026-12-16; the cloud couldn't delete branches. GitHub's "Automatically delete head branches" setting would keep it clean.
* **`PROGRESS.md` conflicts**: parallel branches all append at the end of the file, so merging `main` into a docs branch conflicts there. Keep both entries.
* **Upstreams**: PiliPlus as in `M25` above. lemonteaau's later commits (sponsor-block and CI ones among them) come in only when the user picks them. The ripper's upstream, `MrTangLuyao/Bilibili-thread-ripper`, was last synced at `4509919` (2026.12.9.1); its compat-mode memory cache isn't ported, and on the 32-bit TV it needs a memory check first.

## 6. The Eleventh Check: the Starts Against the Bar (2026-12-17)

`main` `9cbbbe3` with the trace patch on `<physical-tv>`, 26 runs: through the ripper, direct with 线程撕裂者 off, and through the ripper again. The full numbers are in `PROGRESS.md`'s entry of the same day.

* **The start at a resume position** (1:30, 1080P 60帧): first frame 4.20 s from `am start` (median; 3.84–5.32), 0.64–0.74 s after direct. The bar is 1 s. Two of nine were over 1 s.
* **4K 杜比视界 playing**: 3.79 s (3.49–4.73), 0.69–0.81 s after direct. One of four over 1 s.
* **A seek of −10 s**: 1.12 s against 0.52 s direct; the bar names no target. The extra time is the player ending its open load on the ripper before it asks again.
* **Since 2026-12-14**: the resume start 4.96 → 4.22 s, 4K playing 4.64 → 3.79 s.
* **Direct as the app does it** was about 3 s slower than the ripper: `mirrorakam` refused the player's byte-0 reads with 403 in 4 of 13 opens, and the app reopened on another mirror 3.7–3.9 s later.
* **The weak CPU**: from the open past the first frame the TV's four cores sit at 93–98 % with the ripper, against 54–79 % direct; the ripper takes 0.7–0.8 of a core then.
