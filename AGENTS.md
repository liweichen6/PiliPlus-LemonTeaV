# PiliPlus-LemonTeaV

A fork of [`bggRGjQaUbCoE/PiliPlus`](https://github.com/bggRGjQaUbCoE/PiliPlus), the Flutter Bilibili client, by way of [`lemonteaau/PiliPlus`](https://github.com/lemonteaau/PiliPlus), that adds an Android TV layer: D-pad focus, a 10-foot player HUD, and Media3 ExoPlayer on the TV's video plane (M17). App ID `com.lemontea.piliplus.tv`, label `PiliPlus TV`. Since M20, Android phones and tablets play videos and live rooms on the same ExoPlayer by default, for HDR 真彩 and 杜比视界 in their real mode, with 播放器内核 in 音视频设置 to go back to mpv; the rest of their UI is upstream's touch UI. The repository's owner is the app's only user, and they test on a real TV and on their phones over adb.

Upstream is `bggRGjQaUbCoE/PiliPlus` since 2026-11-29 (`M19.2`, the user's choice). The thread ripper from lemonteaau is the fork's own code now; their later changes come in only when the user picks them. It runs as one Kotlin loopback service (`tv/ripper/TvRipper*.kt`) serving ExoPlayer and mpv on Android; `lib/services/thread_ripper/` holds `ripper_player.dart` and `ripper_settings.dart` (off Android plays direct), and `test/fixtures/ripper_*.json` backs Kotlin JVM tests. 线程撕裂者 stays on by default (the user, 2026-12-11): make it cheaper and quicker, don't propose turning it off.

## Coordinator Protocol (Provider-Agnostic)

This repository is worked locally across **Claude Desktop (Code tab)**, **Google Antigravity**, and **Codex**. Whichever provider opens the main checkout on `main` acts as the lead coordinator.

### 1. Session Boot (Always Do First)

Before editing files or asking questions, read:
1. `CLAUDE.local.md` (gitignored, if present) — local device addresses, paths, and working preferences.
2. `.agents/agents/coordinator/agent.md` — delegation, parallel work, checkpoints, and usage limits when coordinating (Claude Code loads its copy in `.claude/agents/coordinator.md`; Antigravity and Codex read it here).
3. `docs/tv/INDEX.md` — every doc and what it's for; this file's "The User's Standing Rules"; and, before any device work, `docs/tv/DEVICES.md`.
4. `.agents/state/HANDOFF.md`, `.agents/state/TASKS.md`, `.agents/state/MEMORY.md` and `.agents/state/DEVICE_LOCK` (gitignored, if present) — the live snapshot, the board of work in flight, operational gotchas, and who holds the devices.
5. The Roadmap table at the top of `docs/tv/PLAN.md`, the status table of `docs/tv/PROGRESS.md`, and `gh pr list`.
6. `git config core.hooksPath` says `.githooks`; if not, set it (once per clone), so this harness's commits get the privacy check.

Report in a few plain sentences (results first, times in `America/New_York`) where things stand and what you will do next.

Delegation, parallel work, checkpoints, usage limits, and switching providers ("Delegation" and "Checkpoint / Switch Provider") live in `.agents/agents/coordinator/agent.md` (synced to `.claude/agents/coordinator.md` and `.codex/agents/coordinator.toml` by `tool/agents_sync.sh`). When the user says **`resume`** in any provider, execute Session Boot and continue from `.agents/state/HANDOFF.md`.

## Rules

This section and "The User's Standing Rules" below are the single source of truth; `docs/tv/PLAN.md`'s Execution Rules point here.

1. **Privacy.** No LAN addresses or ports, local absolute paths, `file://` URLs, local usernames, device serials, account names or UIDs in any committed file or commit message. Name devices `<physical-tv>`, `<vm-tv>`, `<phone>` and `<phone-2>`, and use repository-relative paths. Logs, bugreports and dumps go in `.scratch/`, never in the repository; `tool/privacy_check.sh` checks this via `.githooks/`, `.claude/hooks/privacy_check.sh`, `.agents/hooks/`, and CI on pull requests and pull request edits.
2. **Never push to `main`.** Work on one branch per task (`claude/tv-<topic>`, with the milestone when there is one, for example `claude/tv-m19-mpv-settings`, or the branch the session was given, such as a cloud thread's `claude/project-thread-<id>`) and land it through a pull request after local `/tv-checks` pass (for code/test changes) and the fast GitHub PR check (**TV analyze and tests**: role sync, hook tests and privacy) is green. Full clean-room Linux analyze and tests run on every release (`tv-release.yml`) and on manual `tv-checks.yml` dispatch. The user can dispatch `tv-release.yml` or explicitly request one Codex dispatch per release. Never infer release approval from a merge or a previous request. Codex can dispatch `tv-checks.yml` as needed. Use only the two commands in [Agent setup](docs/tv/DEV_NOTES.md#agent-setup) on `main`. The in-app updater offers each release. No workflow pushes to `main`; merges to `main` never publish a release, and upstream syncs happen by hand through a pull request.
3. **Push, open the pull request and merge it once it passes.** The user's standing rules (2026-11-28: "treat the repo like you own it"; 2026-11-29: merge without asking; written here at their ask on 2026-12-16). A PR that changes app code merges once local `/tv-checks` pass, the fast GitHub PR check is green, *and* its device check passed; a test-only PR once local `/tv-checks` and the PR check pass; a docs-only PR once the PR check is green (the user, 2026-12-17; local PR gating chosen 2026-12-28).

   **Independent review** (the user, 2026-12-29; refined 2027-01-02) is also required before merging any PR affecting playback, concurrency, privacy, hooks, CI or releases. Review is advisory elsewhere. Classify by the effect of the full diff, including mixed changes. The coordinator obtains a fresh independent `tv-reviewer` review of the exact base tip, merge base and head, verifies each finding and records its resolution privately in `.agents/state/REVIEWS.md`. Missing, incomplete or stale required review blocks merge. Confirmed **High** or **Medium** findings block merge (requiring a fix, regression test, renewed checks, and a fresh `tv-reviewer` pass on the updated revisions). **Low** findings do not block merge on their own, but each requires an explicit verified coordinator disposition (`fixed`, `deferred to Not Scheduled`, or `accepted risk` with rationale) in `.agents/state/REVIEWS.md`. Reclassifying a finding's severity requires concrete code/test evidence in `REVIEWS.md`. If no code changes are made for a Low finding, no re-review is needed; any code or revision change still requires a fresh review for covered work. After **two substantive review rounds**, if confirmed High or Medium findings remain, stop mechanical patch-and-rereview loops: reassess design/scope or escalate to the user. The coordinator merges. No public review post or GitHub reviewer approval is required.

   Stop and ask only for what needs the user's hands or decision: a choice the plan leaves to them, a TV restart, or a step that can't be undone.
4. **Tasks in the plan's order.** The order of a milestone's tasks is the user's. Since 2026-12-17 up to three tasks may run at once when they touch different files, started in that order. Don't start a task out of order, or widen one, without asking.
5. **Each task updates its milestone's progress log** (`docs/tv/progress/M<n>.md` for a milestone task, or `docs/tv/progress/GENERAL.md` for Not Scheduled work) with a dated entry (what changed, how it was checked, design notes), and updates its status row in `docs/tv/PROGRESS.md` (and `docs/tv/PLAN.md`), in the same commit as the work.
6. **Keep upstream files nearly untouched.** See "Fork-only and upstream files" below.

## The User's Standing Rules

The user's own words or decisions, with their dates. Rules stated elsewhere in this file aren't repeated here:

* Push, open the pull request and merge it once it passes (2026-11-28, 2026-11-29), with the merge gate of 2026-12-17 and independent review of 2026-12-29 under rule 3 (refined 2027-01-02: High/Medium block, Low disposition in `REVIEWS.md`, 2-round escalation cap); 2026-12-28: local `/tv-checks` + fast GitHub PR check; full clean-room CI on releases & manual dispatch. Never push to `main`: rule 2.
* **Dynamic subagent model and effort selection** (2027-01-02): when dispatching a subagent, choose the model and reasoning effort that best fit the task's difficulty and risk using whatever runtime options the active harness exposes (lighter/faster for mechanical or low-risk work; full strength for complex work and required `tv-reviewer` reviews); fall back to inheriting defaults when the harness has no per-call option.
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
* `AGENTS.md`, `CLAUDE.md`, `.worktreeinclude`, `.agents/`, `.claude/`, `.codex/agents/`, `.codex/hooks.json`, `.githooks/`
* `README.md` and `README.en.md` (kept on upstream merges by `merge=ours` in `.gitattributes`)
* The thread ripper, from lemonteaau (`M19.2`): `lib/services/thread_ripper/`, `docs/thread-ripper.md`, `test/thread_ripper_player_test.dart`, `test/fixtures/ripper_*.json`, `tool/generate_ripper_resolver_fixture.cjs`. Its hooks in upstream files (`lib/utils/storage_pref.dart`, `video_utils.dart`, the 线程撕裂者 entries in `video_settings.dart`, `pl_player/controller.dart`) are kept small like the TV hooks

Everything else is upstream's. About 25 upstream Dart files differ from upstream (`docs/tv/ARCHITECTURE.md` §1). CI analyzes all of `lib` and `test`, so a changed file needs no entry in a list. In an upstream file, add a hook that calls into `lib/tv/` and does nothing off TV (or, for ExoPlayer's, nothing under mpv), and keep it to a few lines. Prefer a build-time patch in `lib/scripts/` over editing upstream widgets. Upstream's workflows (`build.yml` and the platform ones) stay as upstream has them and disabled in Actions; the fork's own workflows are `tv-checks.yml`, `tv-pr-privacy.yml` and the manual `tv-release.yml`.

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

`/tv-checks` is the mandatory local PR gate for code/test work (rule 3): run the `flutter analyze` and `flutter test` commands in `.github/workflows/tv-checks.yml` locally with the patches applied, plus Kotlin `testDebugUnitTest` whenever `android/` or `pubspec.yaml` changes (omit `--no-daemon` locally for warm Gradle runs). GitHub PR checks run only role sync, hook tests and privacy checks, while full clean-room Linux CI runs in `tv-release.yml` and on manual `tv-checks.yml` dispatch. Copy the commands from the workflow, not from the READMEs, which lag behind it.

* Analyze uses `--no-pub --no-fatal-infos`: errors and warnings fail, infos don't.
* A new `*_test.dart` anywhere under `test/` is analyzed and run without an entry in `tv-checks.yml`. Two of upstream's tests stay out, since they fail in its own code; the workflow names them.
* `.gitignore` un-ignores `android/app/src/test/**`, so new Kotlin tests add normally without `git add -f`.
* The Kotlin tests (`android/app/src/test/`: `TvExo*Test`, `TvRipper*Test`, `TvLiveAccelTest`, `TvImeRulesTest`): `cd android && ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug`, with a JDK no newer than 25 (omit `--no-daemon` locally for warm Gradle runs). Run them locally whenever `android/` or `pubspec.yaml` changes; release and manual Linux CI runs Dart (`tv-checks`) and Kotlin (`tv-kotlin-tests`) in parallel (after `flutter build apk --config-only`, which writes the ignored Gradle wrapper), and that is the only place the app's Kotlin is compiled before a build.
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
* **Above 1080p, video or live, needs no ask** (the user, 2026-12-17). Every such run goes through `tool/tv_m17/run.sh`, whose guard stops the dev app if video leaves the video plane (covers >1080p live rooms too), after the decoder logs read `hwRender:1, gdec:0`, with `health.sh quick` between heavy runs. If the TV shuts down, tell the user at once.
* **Ask first** before memory-pressure runs, a reboot, or anything else meant to stress the TV.
* `./tool/tv_m17/health.sh quick` tells whether the TV's media service still answers. If it hangs (`M19.6`), stop and tell the user: only a TV restart clears it, and that's theirs to do.
* Logs and run folders (`M12_RUNS`) go in `.scratch/` or outside the repository.

## The plan and the log

Start with `docs/tv/INDEX.md`, which lists every doc. Where a milestone stands is its **Status** line in `PLAN.md`; the user's standing rules are above; the devices are in `docs/tv/DEVICES.md`, and building, testing and releasing in `docs/tv/DEV_NOTES.md`. Each fact has one home: change it there, and point to it from elsewhere.

`docs/tv/PLAN.md` holds the roadmap and open milestones; `docs/tv/PROGRESS.md` holds only the open milestones' status matrix and links. Dated log entries live in `docs/tv/progress/` (`M20.md`, `M21.md`, `M22.md`, `M27.md`, `M28.md`, and `GENERAL.md` for Phase 6, `NS-*`, copy polish, and maintenance). Finished milestones' plans, matrices, logs, and studies live in `docs/tv/archive/`, listed in `docs/tv/INDEX.md`. Read the Roadmap table near the top of `PLAN.md`, then find the task ID with `grep -rn 'M19.4' docs/tv/` and read that section. For progress, read the status table in `PROGRESS.md` and the latest dated entries in `docs/tv/progress/M<n>.md`.

* Other live docs in `docs/tv/`: `ARCHITECTURE.md` (design, §1.2 upstream-hook table, invariants `C1`–`C30`), `REVIEW.md` (open findings and `R1`–`R41`), `PLAYBACK_PARAMETERS.md` (ExoPlayer and Kotlin thread ripper defaults), `HUD_STYLES.md` (`M28` TV HUD styles), and `M21_PLAYER_STUDY.md` (live until `M21` resumes). The thread ripper's own doc (Chinese) is `docs/thread-ripper.md`. Archived studies and reviews are indexed in `docs/tv/INDEX.md`.
* `docs/tv/archive/rearchitecture/` is parked by the user and archived (premise `P5` "TV only" superseded since `M20`). Don't act on it unless asked.
* `variant/4k-passthrough` is retired (`archive/4k-passthrough`, `docs/tv/archive/4K_VARIANT.md`). Nothing new goes on it.
* How the docs are written: plain short sentences, absolute dates (`2026-11-19`), "the user" for the owner, task and finding IDs in backticks, and app labels in Chinese as the app shows them (`播放器设置`, `解码能力`). When a decision is the user's, the doc says so.

## Commits

* Subjects as in the history: `fix(tv): …`, `feat(tv): …`, `docs(tv): …`, `test(tv): …`, `ci(tv): …`. Say what changes for the user, in the app's own words where it helps (`fix(tv): 改用侧边栏 shows the sidebar again`).
* A body says why, and names the task ID.
* One logical task per commit, with its `docs/tv/progress/` log entry and `PROGRESS.md` status row update.

## Local files

`CLAUDE.local.md` (personal notes; template in `.claude/CLAUDE.local.example.md`), `.claude/settings.local.json`, `.claude/worktrees/`, `.agents/state/` and `.scratch/` are gitignored. Don't commit them or quote them in committed files.

The privacy rule is checked three ways, all with `tool/privacy_check.sh`:
* `.claude/hooks/privacy_check.sh`, before all three providers’ shell commits and before its `gh` commands that post (pull requests, issues, comments, releases, `gh api`).
* `.githooks/` (`pre-commit`, `commit-msg`), for every harness, once `git config core.hooksPath .githooks` is set.
* CI, on every pull request's lines, commit messages, title and description.

The patterns catch private addresses, local paths and file URLs. Serials, account names, UIDs and the Mac's user and disk names go in `.git/info/privacy-denylist`, one literal string a line, which every worktree of the clone shares and no commit carries. The repository is public: a pull request's text is public the moment it's posted, so the hook checks it before then.

`AGENTS.md` is the shared source of truth read natively by Antigravity and Codex, and imported by Claude Code via `CLAUDE.md` (`@AGENTS.md`). Shared skills (`/tv-checks` and `/tv-task`) live in `.agents/skills/`, with `.claude/skills` symlinked to `../.agents/skills`. Edit roles in `.agents/agents/` and run `./tool/agents_sync.sh` to update Claude and Codex. Antigravity Desktop discovery and explicit `tools:` enforcement were verified on 2027-01-02 (with platform-injected MCP/`manage_task`/`send_message` tools and `SessionStart` injection on `Workspace: "inherit"`; see [Agent setup](docs/tv/DEV_NOTES.md#agent-setup)). In Codex and Antigravity, follow the coordinator's linked `.scratch/<topic>` worktree steps before dispatching a worker.

All three use the session logic in `.agents/hooks/`. Claude uses `.claude/settings.json` for permissions. Antigravity and Codex share command checks, including the Claude shell privacy hook. Codex also checks supported GitHub connector calls. See [provider setup](docs/tv/DEV_NOTES.md#agent-setup) for hook trust, recovery and checks.

Claude Code's `.worktreeinclude` copies `android/key.properties` into new worktrees where the checkout has one, so their dev builds keep the dev app's signature. Without it a dev build signs with the machine's debug key. The dev app on `<physical-tv>` carries the user's Mac's debug key, so build device runs there: a build from another machine can't `adb install -r` over it. Never uninstall the dev app on the TV: it's signed in to the user's account.
