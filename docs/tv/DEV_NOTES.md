# Building, Testing and Releasing: Notes

The traps of building, testing and releasing the fork, and the state of its workflows and upstreams. Gathered on 2026-12-17 from the cloud project's handoff and the harnesses' private notes, so that every harness reads the same facts.

`AGENTS.md` has the rules and the commands: the toolchain and the SDK patches ("Toolchain and patches"), what CI runs ("Checks"), the dev build ("Building for the TV") and commits. `docs/tv/README.en.md` §4–5 has release APKs and signing. Device runs are in [`DEVICES.md`](./DEVICES.md).

## 1. The Flutter SDK and Its Patches

* The SDK's folder is in `CLAUDE.local.md`. It's a shallow clone on `stable`. Don't check out a tag there: that detaches HEAD and the SDK reports `channel [user-branch]`.
* `command -v flutter` can miss it when it isn't on `PATH`: look in its folder before saying it's absent. `tool/tv_patch.sh` finds it by itself. Analyze, the TV tests and a dev APK all run locally, not only in CI.
* Another session may apply or revert the patches while a build or test runs. On the user's Mac they stay applied (2026-12-17), but check `./tool/tv_patch.sh status` right before analyze or test, and re-apply if one is missing.

## 2. Dart and Flutter Tests

* **`dart format`** reflows `tv_navigation.dart` and `tv_focus_scorer.dart`: format only the files you touched.
* **`FocusManager`**: Flutter's test binding replaces it after each test, so an "install once" handler is keyed on the instance, not on a static flag.
* **`channelBuffers.push`** (Back's `popRoute`) runs in the root zone: let it through with `await tester.runAsync(() => Future.delayed(Duration.zero))`.
* **`player.stream.*`**: listening to it inside `testWidgets` hangs in `dispose()`. Use a plain `test()` with `pumpEventQueue()`.
* **`HttpClient`**: the test binding answers every request with 400. Wrap a test against a real local server in `HttpOverrides.runWithHttpOverrides(..., _RealHttp())`.
* **`material_ui` and `flutter/material`** are separate libraries. UI shown on phones imports `package:material_ui/material_ui.dart`.
* A new TV test file goes in both lists of `tv-checks.yml` (`AGENTS.md`, "Checks").

## 3. Kotlin

* **The parser**: `a < (if (x > 0) 1 else 3)` parses as type arguments. Assign the `if` to a local `val` first.
* **New tests** under `android/app/src/test/` need `git add -f`: upstream's `.gitignore` ignores `test*` outside `/test/`.
* The Kotlin tests need the Gradle wrapper that `flutter build apk --config-only` writes, and a JDK no newer than 25 (`AGENTS.md`, "Checks"). On macOS, Homebrew's default OpenJDK 27 fails Gradle 9.5.0, so set `JAVA_HOME` to a JDK <= 25 (recorded in `CLAUDE.local.md`).

## 4. Git and Patched Builds

* **Fresh clone merge driver**: set `git config merge.ours.driver true` once per clone so `.gitattributes`'s `merge=ours` on `README.md` and `README.en.md` works during manual upstream merges (`M25.2`).

* **Never `git checkout <file>`** to undo a test-only edit while the file has other uncommitted work: it throws that work away too.
* **Trace and bench builds** for device runs come from patches in `tool/tv_m18/`, never shipped: `start_trace.patch` (Media3's loads and the ripper's requests, probe, heads and pieces), `no_opener.patch`, and `bench.patch` with `bench.py`. Apply one in the device worktree for a run, and regenerate a patch in a scratch copy of the tree, never with `git checkout` on a file that has uncommitted work. The workloads `W1`–`W5` are `M18.1`'s (`PLAN.md`).
* **`PROGRESS.md` conflicts**: parallel branches all append at the end of the file, so merging `main` into a docs branch conflicts there. Keep both entries.
* **Status tables**: when a task changes state, update the status table in `PROGRESS.md` and the Roadmap in `PLAN.md`, besides the dated entry and the task's section. Search both files for the task IDs and for `Planned`, and add a row for a new task (M16's rows once stayed `⏳ Planned` after it was done). Don't write "not pushed" or "locally" into an entry that lands in the same pull request: it's stale on merge.

## 5. Pull Requests and Releases

* **`tv-checks.yml`** runs on every pull request (about 8 minutes). Its one job, **TV analyze and tests**, checks the agent files and the privacy rule, runs analyze, `tool/tv_upstream_hooks.sh` and the TV tests, then the Kotlin tests.
* **Merging**: `main` had no branch protection on 2026-11-01, so GitHub lets a pull request merge with its check pending or failing, and `gh pr merge --auto` doesn't wait (on 2026-11-04 GitHub refused it: "Pull request is in unstable status"). Read the check, then merge by hand. A ruleset on `main` (`main: PR and TV checks`) requiring a pull request and the **TV analyze and tests** check is active since 2026-12-17.
* **Releases are by hand.** The user runs `tv-release.yml` ("Release PiliPlus TV (no sync)", `workflow_dispatch` on `main` only: `gh workflow run tv-release.yml --ref main`). It tags `main`'s head `v<pubspec version>-fork.<commit count>`, runs the TV checks and the signed build, and publishes if both pass; a run that doesn't publish removes its tag. The in-app updater offers each release. The first from it was `v2.2.1-fork.6134` (2026-11-19).
* **The upstream sync is off.** `tv-sync-build.yml` has been disabled in Actions since 2026-11-16, after a run stopped on a `lib/scripts/patch.ps1` conflict; upstream is merged by hand (2.2.1 in PR 44, upstream's new `main` in `M25`). If it were turned back on, every non-Markdown push to `main` would merge `upstream/main` first and publish a release, so a pull request with no app code would still release upstream's new code. `M25.5` (planned, last in M25) deletes `tv-variant-build.yml`, deletes `tv-sync-build.yml` or makes it a manual helper that opens a pull request (the user picks at the task's start), and makes `tv-release.yml` tag only after its checks pass.
* **Upstream's workflows** (`build.yml`, the platform ones) are disabled; their failed runs in the history mean nothing.
* **A sync rehearsal** that worked (2.2.1, 2026-11-19): merge upstream in a throwaway worktree, `git apply` the new SDK patch and the material patches to the lock's `material_ui` temporarily, run the TV analyze and tests, then `git apply -R` both. The pull request's check covers the branch, not the merged result a sync would release.

## 6. Upstreams

* **PiliPlus**: `bggRGjQaUbCoE/PiliPlus` since 2026-11-29 (`M19.2`). Its new `main` is `M25`.
* **lemonteaau**: their later commits (SponsorBlock's community server and mirrors, CI) come in only when the user picks them.
* **The thread ripper's upstream**, `MrTangLuyao/Bilibili-thread-ripper`, was last synced at `4509919` (2026.12.9.1); `docs/thread-ripper.md` keeps the sync notes. Its compat mode's memory cache isn't ported; on the 32-bit TV it needs a memory check first.

## 7. Permissions in Claude Code

* An `ask` rule in the shared `.claude/settings.json` wins over every `allow` rule, in any settings file, and over auto mode: change the shared file, not a local one.
* A harness doesn't loosen its own permission settings. It drafts the change, and the user applies it (merges the pull request or copies the file).
* `.claude/settings.json` denies pushes to `main`, reading the signing key, and `adb shell settings put`. The auto-mode check has also refused pushing downloaded binaries to the TV and `setprop`; those are its call, not the settings'.

## 8. Housekeeping

* GitHub deletes a merged pull request's branch (the repository's setting was on on 2026-12-17), and the cloud threads' old branches are gone. `claude/project-thread-nvfp9m`, the cloud project's M18 branch, holds nothing that isn't on `main`. New work starts on `claude/tv-<milestone>-<topic>`.
