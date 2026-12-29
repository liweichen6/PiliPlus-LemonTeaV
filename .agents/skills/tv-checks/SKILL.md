---
name: tv-checks
description: Run the TV analyze and tests exactly as CI does (.github/workflows/tv-checks.yml), with the Flutter patches applied. Use before committing TV work, after an upstream merge or Flutter bump, or when asked whether the TV checks pass.
---

# TV checks

Run locally as the code/test PR gate what the **TV analyze and tests** workflow runs in full on GitHub in every release (`tv-release.yml`) and manual `tv-checks.yml` dispatch (PRs on GitHub run only role sync, hook tests and privacy checks).

For the final code/test commit, fetch `origin/main` and run `python3 -B tool/tv_checks.py run` in the clean worker worktree. It runs the checks below and records success privately. Use individual commands during development. Compare the helper with the workflow when changing checks. See [local verification records](../../../docs/tv/DEV_NOTES.md#local-verification-records) for the coordinator's comparison with the live PR and recovery after a fix or rebase.

1. Check `./tool/tv_patch.sh status` (it exits non-zero when any patch is missing or conflicted). If needed, run `flutter pub get`, then `./tool/tv_patch.sh apply`. A line with `[ERROR]` or `[CONFLICT]` is a real failure, usually after a Flutter bump or an upstream merge. Stop and report which patch; don't skip it. Leave the patches applied on the user's Mac (`AGENTS.md`, "Toolchain and patches").
2. Run the repo hygiene gates:
   - `./tool/agents_sync.sh --check`
   - `python3 -B -m unittest discover -s tool -p 'test_agent_*.py'`
   - `./tool/privacy_check.sh --worktree` (and `./tool/privacy_check.sh --range origin/main` before pushing)
3. Open `.github/workflows/tv-checks.yml` and run the commands of its "Analyze lib and test" and "Run Dart tests" steps exactly. Take them from the workflow, not from the READMEs. They name no files but the two upstream tests that stay out, so a new `*_test.dart` runs by itself.
4. If the change touches `android/` (`android/app/src/main/kotlin/**`, `android/app/src/test/**`, or `android/**/*.gradle*`) or `pubspec.yaml`, also run `cd android && ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug` (omit `--no-daemon` locally to keep warm Gradle runs fast), as release and manual CI do since `M19.15` (CI first runs `flutter build apk --config-only` for the Gradle wrapper). On macOS, set `JAVA_HOME` to a JDK <= 25 (`CLAUDE.local.md`; Homebrew's default OpenJDK 27 fails Gradle 9.5.0).
5. While fixing a failure, re-run only that file, or one test with `--plain-name '<name>'`. Run both commands in full once more at the end.
6. Revert patches only on a machine whose SDK other projects share (never on the user's Mac).

The coordinator separately verifies independent review under `AGENTS.md` rule 3 before merge. Passing these checks alone cannot satisfy required review.

Report in a few lines: role sync, hook tests and privacy status; analyze errors, warnings and infos (errors and warnings fail CI, infos don't); tests passed and failed, with the failing names; whether the Kotlin tests ran; and the patches' state (`./tool/tv_patch.sh status`).
