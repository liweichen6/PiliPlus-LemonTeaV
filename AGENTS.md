# PiliPlus-LemonTeaV

A fork of [`bggRGjQaUbCoE/PiliPlus`](https://github.com/bggRGjQaUbCoE/PiliPlus), the Flutter Bilibili client, by way of [`lemonteaau/PiliPlus`](https://github.com/lemonteaau/PiliPlus), that adds an Android TV layer: D-pad focus, a 10-foot player HUD, and Media3 ExoPlayer on the TV's video plane (M17). App ID `com.lemontea.piliplus.tv`, label `PiliPlus TV`. Since M20, Android phones and tablets play videos and live rooms on the same ExoPlayer by default, for HDR 真彩 and 杜比视界 in their real mode, with 播放器内核 in 音视频设置 to go back to mpv; the rest of their UI is upstream's touch UI. The repository's owner is the app's only user, and they test on a real TV and on their phones over adb.

Upstream is `bggRGjQaUbCoE/PiliPlus` since 2026-11-29 (the user's choice in `M19.2`). The thread ripper lemonteaau added is the fork's own code now; their later changes come in only when the user picks them. Since `M18.5` (2026-12-13) it runs as one Kotlin service (`tv/ripper/TvRipper*.kt`, a loopback server that ExoPlayer and mpv both read) on every Android device. The Dart ripper engine was removed in `M18.7` (2026-12-21): `lib/services/thread_ripper/` holds `ripper_player.dart` and `ripper_settings.dart` (off Android plays direct), and `test/fixtures/ripper_*.json` stays for Kotlin JVM tests. 线程撕裂者 stays on by default (the user, 2026-12-11): make it cheaper and quicker, don't propose turning it off.

## Coordinator Protocol (Provider-Agnostic)

This repository is worked locally across **Claude Desktop (Code tab)**, **Google Antigravity**, and **Codex**. Whichever provider opens the main checkout on `main` acts as the lead coordinator.

### 1. Session Boot (Always Do First)

Before editing files or asking questions, read:
1. `CLAUDE.local.md` (gitignored, if present) — local device addresses, paths, and working preferences.
2. `docs/tv/INDEX.md` — every doc and what it's for; this file's "The User's Standing Rules"; and, before any device work, `docs/tv/DEVICES.md`.
3. `.agents/state/HANDOFF.md`, `.agents/state/TASKS.md`, `.agents/state/MEMORY.md` and `.agents/state/DEVICE_LOCK` (gitignored, if present) — the live snapshot, the board of work in flight, operational gotchas, and who holds the devices.
4. The Roadmap table at the top of `docs/tv/PLAN.md`, the status table of `docs/tv/PROGRESS.md`, and `gh pr list`.
5. `git config core.hooksPath` says `.githooks`; if not, set it (once per clone), so this harness's commits get the privacy check.

Report in a few plain sentences (results first, times in `America/New_York`) where things stand and what you will do next.

### 2. Delegation

The user talks only to the coordinator; workers do the work and report back in a few lines, so the coordinator's context stays small. The agents are written once, in `.agents/agents/<name>/agent.md`; `tool/agents_sync.sh` writes Claude Code's copies in `.claude/agents/`, and CI fails when they differ. Codex, without these files, follows the same roles.

* Keep the main checkout on `main` for planning, PR watching (`gh pr checks <n> --watch`), merging, and reporting. Do not edit code directly in the main checkout.
* Delegate code and docs tasks to `tv-worker` (its own git worktree; it pushes early as a draft PR). **Up to three at once, only on tasks that touch different files**, started in plan order (the user, 2026-12-17). Merge one PR at a time; a later one rebases on `main` first. When a parallel `tv-worker`'s PR conflicts on `docs/tv/PLAN.md` or `docs/tv/PROGRESS.md` after an earlier PR merges, the coordinator resumes or dispatches a `tv-worker` on that branch to rebase on `origin/main` (keeping the main checkout read-only).
* Delegate all `adb` / device checks to `tv-device-runner` in the persistent device worktree (see `CLAUDE.local.md`), **one run at a time** — there is one TV, and the runner holds `.agents/state/DEVICE_LOCK`. Hold device runs whenever the user says the TV is in use.
* Delegate log analysis and independent re-derivation of deciding metrics to `run-analyst` subagents (2–3 independent passes when a number decides a gate).
* Workers can't start workers: the coordinator chains worker → PR green → device run → analysts → merge.
* Background subagents by default; a visible session of its own only for a big task the user wants to steer (for example `M25.2`), with their yes.
* Ask the user only for a decision the plan leaves to them, a TV restart / hung media service, memory-pressure runs, or an irreversible step. Present one concise question with 2–4 options and your recommendation.

### 3. Checkpoint / Switch Provider

A harness can stop at any moment (a usage limit), and it can't write a handoff after that. So the coordinator checkpoints **after every step that changes state**: a dispatch, a PR opened or merged, a device run started or ended, a question asked or answered. Before each dispatch it checks usage where the harness shows it; **at 90% of the 5-hour limit or 95% of the weekly limit** it writes the full handoff and tells the user, letting running workers finish (the user, 2026-12-17; the weekly limit's 95% since 2026-12-24). In every harness, the last 10% of the 5-hour limit is there to finish what's running: past 90% the coordinator estimates, and starts a task only when the running work and that task, with its check, docs and merge, fit in what's left before the reset (the user, 2026-12-24). If it doesn't fit, or the coordinator can't tell, it waits; at 95% of the weekly limit it starts nothing new. In Claude Code, a `SessionStart` hook prints the handoff into a new session and a `Stop` hook asks for it when `TASKS.md` is more than 2 s newer. In Antigravity, `.agents/hooks.json` does the same: `SessionStart` injects `HANDOFF.md`, `TASKS.md`, and `DEVICE_LOCK`, while `Stop` reminds on normal stops when `TASKS.md` is more than 2 s newer and writes a zero-token snapshot to `HANDOFF.md` on error or quota cutoffs.

At each checkpoint, and when the user says **`checkpoint`** or **`handoff`** (update steps 1 and 2 in the same turn and tool batch, `TASKS.md` first and `HANDOFF.md` second, so a cutoff cannot split them):
1. Update `.agents/state/TASKS.md`: one row per piece of work in flight (task ID, agent or session, harness, branch, worktree, PR, state, last update). The milestone list stays in `PLAN.md`.
2. Update `.agents/state/HANDOFF.md` with: active branch/PR numbers, what just completed, TV sleep status, any open blockers, and the exact next step.
3. Append any newly discovered permanent gotchas to `.agents/state/MEMORY.md` (never put LAN IPs, serials, or local paths in committed files; those belong only in `CLAUDE.local.md`).
4. When a milestone task finishes, update the milestone's **Status** line in `docs/tv/PLAN.md` in the same PR as its `PROGRESS.md` entry.

When the user says **`resume`** in any provider, execute Session Boot and continue from `.agents/state/HANDOFF.md`.

## Rules

This section and "The User's Standing Rules" below are the single source of truth; `docs/tv/PLAN.md`'s Execution Rules point here.

1. **Privacy.** No LAN addresses or ports, local absolute paths, `file://` URLs, local usernames, device serials, account names or UIDs in any committed file or commit message. Name devices `<physical-tv>`, `<vm-tv>`, `<phone>` and `<phone-2>`, and use repository-relative paths. Logs, bugreports and dumps go in `.scratch/`, never in the repository; `tool/privacy_check.sh` checks this via `.githooks/`, `.claude/hooks/privacy_check.sh`, `.agents/hooks/`, and CI on pull requests and pull request edits.
2. **Never push to `main`.** Work on one branch per task (`claude/tv-<topic>`, with the milestone when there is one, for example `claude/tv-m19-mpv-settings`, or the branch the session was given, such as a cloud thread's `claude/project-thread-<id>`) and land it through a pull request with the **TV analyze and tests** check green. Releases run by hand: the user dispatches `tv-release.yml`, and the in-app updater offers each release. No workflow pushes to `main`; merges to `main` never publish a release, and upstream syncs happen by hand through a pull request.
3. **Push, open the pull request and merge it once it passes.** The user's standing rules (2026-11-28: "treat the repo like you own it"; 2026-11-29: merge without asking; written here at their ask on 2026-12-16). A PR that changes app code merges once **TV analyze and tests** is green *and* its device check passed; a docs-only PR once the check is green (the user, 2026-12-17). Stop and ask only for what needs the user's hands or decision: a choice the plan leaves to them, a TV restart, or a step that can't be undone.
4. **Tasks in the plan's order.** The order of a milestone's tasks is the user's. Since 2026-12-17 up to three tasks may run at once when they touch different files, started in that order. Don't start a task out of order, or widen one, without asking.
5. **Each task updates `docs/tv/PROGRESS.md`** (its status row and a dated log entry: what changed, how it was checked, design notes) in the same commit as the work.
6. **Keep upstream files nearly untouched.** See "Fork-only and upstream files" below.

## The User's Standing Rules

The user's own words or decisions, with their dates. Rules stated elsewhere in this file aren't repeated here:

* Push, open the pull request and merge it once it passes (2026-11-28, 2026-11-29), with the merge gate of 2026-12-17: rule 3. Never push to `main`: rule 2.
* The order of milestones and tasks is the user's, and up to three workers run at once (2026-12-17): rule 4 and "Delegation".
* 线程撕裂者 stays on (2026-12-11): the top of this file, and below.
* The Flutter patches stay applied on the user's Mac (2026-12-17): "Toolchain and patches". `EnableImpeller` stays `true` (2026-12-09): the same section.
* Runs above 1080p, video or live, need no ask but run guarded (2026-12-17); ask before memory-pressure runs or a reboot; sleep the TV after a run (2026-11-29): "Device sessions".

**Working**

* **The user is the app's only user** (2026-11-14: "there're no other users than me on this repo, so the rollout can be much more aggressive"). A new screen or player becomes the default as soon as it passes its device gate, and what it replaces goes in the same milestone. No opt-in switches, hidden-switch releases or migrations for other users. The app may be released publicly later, for TVs only (the user, the same day); ask again if it has been shared. Device gates still apply: they protect the TV.
* **No hard limits on what users can pick** (2026-11-30): safe defaults, one try, and a clear failure screen, never a crash.
* **线程撕裂者 stays on** (2026-12-11: "the only possible method to prevent vids from buffering every second"). Never propose turning it off, or making it optional, to fix frames, starts or seeks: make it cheaper and quicker with it on. Runs with it off are a measuring baseline only; turn it back on and read it back after them.
* **Gates are the user's.** Put a gate's decision to them with your recommendation.
* **This repository's own oversight rules** (rule 3, the permissions in `.claude/settings.json`) change only at the user's own ask. A harness never loosens its own permissions: it drafts the change, and the user applies it (2026-12-04).
* **Times** for the user are in America/New_York.

**The devices**

* **The TV is free for tests, 4K included, until the user says it's in use** (2026-12-12). Don't ask whether it's free. When they say it's in use, stop at once and touch nothing more until they say it's free again. While they're away from the TV, fix several tasks in code together and hold the device checks until they're back (2026-11-28).
* **Run the TV's tests yourself, waking it as needed** (2026-11-29). If it can't be found (off, or 无线调试 dropped), hold and ask the user.
* **A chain of runs ends with its own end steps**, the sleep included (2026-12-16, after a chain left the TV awake 5 h): `docs/tv/DEVICES.md` §9.
* **A TV that shuts down**: a kernel panic powers it off; it doesn't reboot. Tell the user at once, with a notification and not only in a closing message, and say "shuts down", not "reboots": nothing continues until they turn it on and turn 无线调试 back on.
* **The user's TV and accounts** (by 2026-10-31):
  * Never swipe on a player screen: a vertical swipe changes the volume.
  * Every run stops what it started, and files pushed to a device come off at the end of the session.
  * Leave the user's own apps alone: the release app and the rest (MiXplorer is theirs and stays).
  * The user changes the TV's system settings, not adb.
  * Downloads need the user's approval first.
  * Never enter the user's credentials. In Downloads, list only files with video extensions; nothing else there is read, copied or named.
  * Reports to upstream or to the TV's maker need the user's approval first.
  * 无痕模式 on before anything plays while signed in, read back; never press 保存为永久, a lasting setting of their account. Never uninstall the dev app on the TV: it's signed in.
* **Never patch, repack or re-sign the official TV app** (云视听小电视, `com.xiaodianshi.tv.yst`), or install such a copy (2026-11-13: "You should not patch and resign apk"). Reading its APK and watching it passively are fine.

## Fork-only and upstream files

Fork-only, edit freely:

* `lib/tv/` (focus engine, HUD, `TvExo*` player), `lib/scripts/tv_*.patch` and `lib/scripts/material/tv_ink_well.patch`
* `android/app/src/main/kotlin/com/example/piliplus/tv/` (subpackages `tv`, `tv/exo`, `tv/ripper`) and their tests in `android/app/src/test/kotlin/com/example/piliplus/tv/`
* `test/tv_*.dart`, `tool/tv_*`, `tool/agents_sync.sh`, `tool/privacy_check.sh`, `docs/tv/`, `.github/workflows/tv-*.yml`
* `AGENTS.md`, `CLAUDE.md`, `.worktreeinclude`, `.agents/`, `.claude/`, `.githooks/`
* `README.md` and `README.en.md` (kept on upstream merges by `merge=ours` in `.gitattributes`)
* The thread ripper, from lemonteaau (`M19.2`): `lib/services/thread_ripper/`, `docs/thread-ripper.md`, `test/thread_ripper_player_test.dart`, `test/fixtures/ripper_*.json`, `tool/generate_ripper_resolver_fixture.cjs`. Its hooks in upstream files (`lib/utils/storage_pref.dart`, `video_utils.dart`, the 线程撕裂者 entries in `video_settings.dart`, `pl_player/controller.dart`) are kept small like the TV hooks

Everything else is upstream's. About 25 upstream Dart files differ from upstream: the TV's hooks, ExoPlayer's, the thread ripper's and lemonteaau's (`docs/tv/ARCHITECTURE.md` §1). CI analyzes all of `lib` and `test`, so a changed one needs no entry in a list (`M27.7`). In an upstream file, add a hook that calls into `lib/tv/` and does nothing off TV (or, for ExoPlayer's, nothing under mpv), and keep it to a few lines. Prefer a build-time patch in `lib/scripts/` over editing upstream widgets. Upstream's workflows (`build.yml` and the platform ones) stay as upstream has them and disabled in Actions; the fork's own workflows are `tv-checks.yml`, `tv-pr-privacy.yml` and the manual `tv-release.yml` (`tv-sync-build.yml` and `tv-variant-build.yml` were deleted in `M25.5`).

## Toolchain and patches

* Flutter `3.50.3` stable, pinned in `pubspec.yaml` and `.fvmrc`; Dart `>=3.14.0`; Java 21; Android `compileSdk = 37`.
* The app needs 39 patches to the Flutter SDK and to `material_ui` in the pub cache. They change the SDK, not this repository. On the user's Mac they stay applied (the user, 2026-12-17): this repository is the only Flutter project there, so its SDK on `PATH` is this repository's. Check them with `status` and re-apply after `flutter pub get` fetches a new `material_ui`; don't revert them. On another machine whose SDK other projects share, apply before analyze, test or build and revert when done:

  ```bash
  flutter pub get
  ./tool/tv_patch.sh apply     # status | revert
  ```
  CI applies the same set with `lib/scripts/patch.ps1 android`. A patch that stops applying after a Flutter bump is a real failure: fix the patch, don't skip it.
* The app renders with Impeller, on Vulkan on `<physical-tv>` and both phones (`EnableImpeller` is `true` in `AndroidManifest.xml` since 2026-12-09, the user's choice at `M23.2`'s gate). Upstream ships it `false`, so keep `true` through upstream merges. A Flutter bump past the 3.50 line first reads its release notes for Impeller and HCPP on Android (`S17`). Going back to Skia is the user's decision.

## Checks

Run what CI runs: the `flutter analyze` and `flutter test` commands in `.github/workflows/tv-checks.yml`, with the patches applied. The `/tv-checks` skill does this. Copy the commands from the workflow, not from the READMEs, which lag behind it.

* Analyze uses `--no-pub --no-fatal-infos`: errors and warnings fail, infos don't.
* A new `*_test.dart` anywhere under `test/` is analyzed and run without an entry in `tv-checks.yml` (`M27.7`). Two of upstream's tests stay out, since they fail in its own code; the workflow names them.
* Upstream's `.gitignore` ignores `test*` outside `/test/`, so a new Kotlin test under `android/app/src/test/` needs `git add -f`.
* The Kotlin tests (`android/app/src/test/`: `TvExo*Test`, `TvRipper*Test`, `TvLiveAccelTest`, `TvImeRulesTest`): `cd android && ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug`, with a JDK no newer than 25. CI runs them too since `M19.15` (after `flutter build apk --config-only`, which writes the ignored Gradle wrapper), and that is the only place the app's Kotlin is compiled before a build.
* Run single tests while fixing (`flutter test --no-pub test/tv_exo_player_test.dart --plain-name '<name>'`), and the whole TV list once before a commit.

## Building for the TV

The dev app installs beside the release one as `PiliPlus TV dev` (`com.lemontea.piliplus.tv.dev`):

```bash
./tool/tv_patch.sh apply
ORG_GRADLE_PROJECT_dev=true flutter build apk --release --target-platform android-arm   # android-arm64 for 64-bit devices
```

Release APKs and signing: `docs/tv/README.en.md` §4–5. Never print, copy or commit `android/key.properties` or a `.jks` keystore.

## Device sessions

Device addresses live in `CLAUDE.local.md` (gitignored) or in the session's instructions, never in the repository. Set `ANDROID_SERIAL`; the tools in `tool/tv_m12/`, `tool/tv_m13/`, `tool/tv_m17/`, `tool/tv_m20/phone_facts.sh` and `tool/tv_codecs.sh` read it. Each device's facts and quirks, adb's trouble on the Mac, the HUD's key traps, the network and the end of a run are in `docs/tv/DEVICES.md`.

* `<vm-tv>`: signed out, 1080p and below.
* `<physical-tv>`: the user's own TV and account, 32-bit (`android-arm`). Turn on 无痕模式 so nothing reaches their watch history, and read its state back after the tap: a run script refuses to open a video unless it is on.
* `<phone>` and `<phone-2>`: the user's phones over USB, arm64. Keep media volume at 0 during a run and put the user's level back at the end, and check that a menu is open before swiping (a stray swipe reaches the player's volume gesture). Read 无痕模式 back after any restart of the app.
* When a run on the TV ends, put it to sleep (`adb shell input keyevent KEYCODE_SLEEP`) and say so in the report (the user's standing rule, 2026-11-29).
* **Above 1080p, video or live, needs no ask** (the user, 2026-12-17). Every such run goes through `tool/tv_m17/run.sh`, whose guard stops the dev app if video leaves the video plane (confirmed to cover >1080p live rooms in `M18.7` and `M25.3`, 2026-12-21), after the decoder logs read `hwRender:1, gdec:0`, with `health.sh quick` between heavy runs. If the TV shuts down, tell the user at once.
* **Ask first** before memory-pressure runs, a reboot, or anything else meant to stress the TV.
* `./tool/tv_m17/health.sh quick` tells whether the TV's media service still answers. If it hangs (`M19.6`), stop and tell the user: only a TV restart clears it, and that's theirs to do.
* Logs and run folders (`M12_RUNS`) go in `.scratch/` or outside the repository.

## The plan and the log

Start with `docs/tv/INDEX.md`, which lists every doc. Where a milestone stands is its **Status** line in `PLAN.md`; the user's standing rules are above; the devices are in `docs/tv/DEVICES.md`, and building, testing and releasing in `docs/tv/DEV_NOTES.md`. Each fact has one home: change it there, and point to it from elsewhere.

`docs/tv/PLAN.md` (about 215 KB) and `docs/tv/PROGRESS.md` (about 386 KB) are too big to read whole. They hold the roadmap and the open milestones; the finished milestones' sections, log entries, and studies are in `docs/tv/archive/` (archived by `M24.2` on 2026-12-17 and `M24.3` on 2026-12-22), and `docs/tv/INDEX.md` lists every doc. Read the Roadmap table near the top of `PLAN.md`, then find the task ID with `grep -rn 'M19.4' docs/tv/` and read that section. In `PROGRESS.md`, read the status table and the latest dated entries for the milestone.

* Other live docs in `docs/tv/`: `ARCHITECTURE.md` (design, §1.2 upstream-hook table, and invariants `C1`–`C30`; `C24` was the retired variant's), `REVIEW.md` (open findings summary and `R1`–`R41`), `PLAYBACK_PARAMETERS.md` (ExoPlayer and Kotlin thread ripper defaults, M18 metrics), `HUD_STYLES.md` (`M28`'s build plan for the TV HUD's new styles), and `M21_PLAYER_STUDY.md` (kept live until `M21` resumes). Archived studies and reviews (`M12_CRASH_DEBUG.md`, `M13_BASELINE.md`, `M16_MPV_PARAMETERS.md`, `M17_MEDIA3_STUDY.md`, `4K_VARIANT.md`, `M20_PHONE_STUDY.md`, `TV_PHONE_REVIEW.md`, `THREAD_RIPPER_HISTORY.md`) live in `docs/tv/archive/`. The thread ripper's own doc, in Chinese, is `docs/thread-ripper.md`. `M24` is done (2026-12-22).
* `docs/tv/archive/rearchitecture/` is parked by the user and archived (premise `P5` "TV only" superseded since `M20`). Don't act on it unless asked.
* `variant/4k-passthrough` is retired (`archive/4k-passthrough`, `docs/tv/archive/4K_VARIANT.md`). Nothing new goes on it.
* How the docs are written: plain short sentences, absolute dates (`2026-11-19`), "the user" for the owner, task and finding IDs in backticks, and app labels in Chinese as the app shows them (`播放器设置`, `解码能力`). When a decision is the user's, the doc says so.

## Commits

* Subjects as in the history: `fix(tv): …`, `feat(tv): …`, `docs(tv): …`, `test(tv): …`, `ci(tv): …`. Say what changes for the user, in the app's own words where it helps (`fix(tv): 改用侧边栏 shows the sidebar again`).
* A body says why, and names the task ID.
* One logical task per commit, with its `PROGRESS.md` update.

## Local files

`CLAUDE.local.md` (personal notes; template in `.claude/CLAUDE.local.example.md`), `.claude/settings.local.json`, `.claude/worktrees/`, `.agents/state/` and `.scratch/` are gitignored. Don't commit them or quote them in committed files.

The privacy rule is checked three ways, all with `tool/privacy_check.sh`:
* `.claude/hooks/privacy_check.sh`, before Claude Code's commits and before its `gh` commands that post (pull requests, issues, comments, releases, `gh api`).
* `.githooks/` (`pre-commit`, `commit-msg`), for every harness, once `git config core.hooksPath .githooks` is set.
* CI, on every pull request's lines, commit messages, title and description.

The patterns catch private addresses, local paths and file URLs. Serials, account names, UIDs and the Mac's user and disk names go in `.git/info/privacy-denylist`, one literal string a line, which every worktree of the clone shares and no commit carries. The repository is public: a pull request's text is public the moment it's posted, so the hook checks it before then.

`AGENTS.md` is the shared source of truth read natively by Antigravity and Codex, and imported by Claude Code via `CLAUDE.md` (`@AGENTS.md`). Shared skills (`/tv-checks` and `/tv-task`) live in `.agents/skills/`, with `.claude/skills` symlinked to `../.agents/skills`. Specialist subagents are written in `.agents/agents/` and copied to `.claude/agents/` by `tool/agents_sync.sh`: edit the source, then run the script. Antigravity does not auto-load `.agents/agents/`; it registers each role from its `agent.md` with `define_subagent` when needed. `.agents/hooks.json` and `.agents/hooks/` hold Antigravity's hooks: `pre_tool_use.sh` enforces the safety `deny` and `force_ask` rules even under Turbo and delegates `git commit` and `gh` privacy checks to `.claude/hooks/privacy_check.sh`, while `session_start.sh` and `stop.sh` handle handoff injection, reminders, and cutoff snapshots. `.claude/` also holds `settings.json` (permissions plus the `PreToolUse`, `SessionStart`, and `Stop` hooks). `.worktreeinclude` copies `android/key.properties` into new worktrees where the checkout has one, so their dev builds keep the dev app's signature. Without it a dev build signs with the machine's debug key. The dev app on `<physical-tv>` carries the user's Mac's debug key, so build device runs there: a build from another machine can't `adb install -r` over it. Never uninstall the dev app on the TV: it's signed in to the user's account.
