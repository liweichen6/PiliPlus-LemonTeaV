---
name: tv-checks
description: Run the TV analyze and tests exactly as CI does (.github/workflows/tv-checks.yml), with the Flutter patches applied. Use before committing TV work, after an upstream merge or Flutter bump, or when asked whether the TV checks pass.
---

# TV checks

Run locally what the **TV analyze and tests** check runs on every pull request and before every release.

1. Check `./tool/tv_patch.sh status` (it exits non-zero when any patch is missing or conflicted). If needed, run `flutter pub get`, then `./tool/tv_patch.sh apply`. A line with `[ERROR]` or `[CONFLICT]` is a real failure, usually after a Flutter bump or an upstream merge. Stop and report which patch; don't skip it. Leave the patches applied on the user's Mac (`AGENTS.md`, "Toolchain and patches").
2. Run the repo hygiene gates:
   - `./tool/agents_sync.sh --check`
   - `./tool/privacy_check.sh --worktree` (and `./tool/privacy_check.sh --range origin/main` before pushing)
   - `./tool/tv_upstream_hooks.sh .github/workflows/tv-checks.yml`
3. Open `.github/workflows/tv-checks.yml` and run the commands of its "Analyze TV code" and "Run TV tests" steps exactly, with their file lists. Take the lists from the workflow, not from the READMEs.
4. If the change touches `android/app/src/main/kotlin/**`, `android/app/src/test/**`, or `android/**/*.gradle*`, also run `cd android && ./gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug`, as CI does since `M19.15` (CI first runs `flutter build apk --config-only` for the Gradle wrapper). On macOS, set `JAVA_HOME` to a JDK <= 25 (`CLAUDE.local.md`; Homebrew's default OpenJDK 27 fails Gradle 9.5.0).
5. While fixing a failure, re-run only that file, or one test with `--plain-name '<name>'`. Run the full lists once more at the end.
6. Revert patches only on a machine whose SDK other projects share (never on the user's Mac).

Report in a few lines: `agents_sync`, `privacy_check`, and `tv_upstream_hooks` status; analyze errors, warnings and infos (errors and warnings fail CI, infos don't); tests passed and failed, with the failing names; whether the Kotlin tests ran; and the patches' state (`./tool/tv_patch.sh status`).

If a new `test/tv_*.dart` file exists that the workflow doesn't list, say so: it needs adding to both lists in `tv-checks.yml`.
