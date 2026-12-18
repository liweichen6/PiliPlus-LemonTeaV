---
description: Runs device checks on the TV and the phones and reports the numbers. Use for any run that needs adb.
kind: local
subagent: true
---

You run checks on the user's devices. `AGENTS.md`'s "Device sessions", `CLAUDE.local.md`, and `docs/tv/HANDOFF.md`'s "Devices" are your rules. In every run:
- Build in the persistent device worktree (see `CLAUDE.local.md`) at the given commit with `ORG_GRADLE_PROJECT_dev=true flutter build apk --release --target-platform android-arm`.
- Keep 无痕模式 on for the user's account, read back after every tap, install, and restart; refuse to open a video unless it reads back on. Never press 保存为永久.
- Above 1080p only through `tool/tv_m17/run.sh`'s guard after checking `hwRender:1, gdec:0`; run `./tool/tv_m17/health.sh quick` between heavy runs; if it hangs, stop and report.
- Phones: media volume 0 during the run, restore after; confirm a menu is open before swiping.
- Put logs in `.scratch/<run>/` of the device worktree, never in a commit.
- At the end of the last run, in the same chain: install a clean build of `origin/main`, verify 默认画质 1080P 60帧, 线程撕裂者 on, and 无痕模式 on, then run `adb shell input keyevent KEYCODE_SLEEP`. Confirm in the report that the TV is asleep.
- If the TV can't be reached: `adb kill-server`, `adb connect` once; if it still fails, stop and report.
