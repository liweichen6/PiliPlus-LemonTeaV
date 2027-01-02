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
* A new test file needs no entry anywhere: `tv-checks.yml` runs every `*_test.dart` under `test/` but two of upstream's (`AGENTS.md`, "Checks").

## 3. Kotlin

* **The parser**: `a < (if (x > 0) 1 else 3)` parses as type arguments. Assign the `if` to a local `val` first.
* **New tests** under `android/app/src/test/` add normally without `git add -f`: `.gitignore` un-ignores `android/app/src/test/**`.
* The Kotlin tests need the Gradle wrapper that `flutter build apk --config-only` writes, and a JDK no newer than 25 (`AGENTS.md`, "Checks"). On macOS, Homebrew's default OpenJDK 27 fails Gradle 9.5.0, so set `JAVA_HOME` to a JDK <= 25 (recorded in `CLAUDE.local.md`).

## 4. Git and Patched Builds

* **Fresh clone merge driver**: set `git config merge.ours.driver true` once per clone so `.gitattributes`'s `merge=ours` on `/README.md` and `/README.en.md` works during manual upstream merges (`M25.2`).
* **`.gitattributes` `merge=ours` scope**: fixed on 2026-12-23 (`c719d0f71`) with leading slashes (`/README.md`, `/README.en.md`). Earlier branches without those slashes applied `merge=ours` to `docs/tv/README.md` and `docs/tv/README.en.md` too and silently dropped `main`'s edits during local merges (seen on PR `#176`); when merging across pre-`c719d0f71` branches, compare both files with `main` or use `git merge-file`.

* **Never `git checkout <file>`** to undo a test-only edit while the file has other uncommitted work: it throws that work away too.
* **Trace builds** for device runs come from patches in `tool/tv_m18/`, never shipped: `start_trace.patch` (Media3's loads and the ripper's requests, probe, heads and pieces) and `no_opener.patch`. Apply one in the device worktree for a run, and regenerate a patch in a scratch copy of the tree, never with `git checkout` on a file that has uncommitted work. The workloads `W1`–`W5` are `M18.1`'s (`PLAN.md`).
* **`PROGRESS.md` conflicts**: parallel branches all append at the end of the file, so merging `main` into a docs branch conflicts there. Keep both entries.
* **Status tables**: when a task changes state, update the status table in `PROGRESS.md` and the Roadmap in `PLAN.md`, besides the dated entry and the task's section. Search both files for the task IDs and for `Planned`, and add a row for a new task (M16's rows once stayed `⏳ Planned` after it was done). Don't write "not pushed" or "locally" into an entry that lands in the same pull request: it's stale on merge.

## 5. Pull Requests and Releases

* **`tv-checks.yml`** keeps job ID `tv-checks` and name **TV analyze and tests** so the existing `main: PR and TV checks` ruleset stays active unchanged. Since 2026-12-28, every `pull_request` into `main` runs only the fast repo hygiene checks (role sync, hook tests and privacy checks) and skips `tv-kotlin-tests`, while code/test PRs run `/tv-checks` locally before merging (`AGENTS.md` rule 3). On `workflow_call` (`tv-release.yml`) and manual `workflow_dispatch`, Dart (`tv-checks`: full clean-room Linux analyze on all of `lib` and `test` plus Dart tests) and Kotlin (`tv-kotlin-tests`: `:app:testDebugUnitTest`) run in parallel (post-merge `push` on `main` from `M27.7` was dropped on 2026-12-28 at the user's request).
* **Local PR gate**: code/test PRs run `/tv-checks` locally (with Kotlin `testDebugUnitTest` without `--no-daemon` whenever `android/` or `pubspec.yaml` changes); docs-only PRs skip Flutter setup locally and rely on the ~10 s GitHub hygiene check.
* **Actions are pinned** to full commits across `tv-checks.yml`, `tv-pr-privacy.yml`, and `tv-release.yml` (`actions/checkout`, `actions/setup-java`, and `subosito/flutter-action`), each with its version in a comment: a tag can be moved, and the release job holds the signing key. To update one, take the commit the new version's tag points at (`git ls-remote <repo-url> 'refs/tags/v*'`; for an annotated tag, the `^{}` line), and update every workflow that uses it.
* **Merging**: `main` had no branch protection on 2026-11-01, so GitHub lets a pull request merge with its check pending or failing, and `gh pr merge --auto` doesn't wait (on 2026-11-04 GitHub refused it: "Pull request is in unstable status"). Read the check, then merge by hand. A ruleset on `main` (`main: PR and TV checks`) requiring a pull request and the **TV analyze and tests** check is active since 2026-12-17.
* **Releases are by hand.** The user or Codex at the user’s explicit request runs `tv-release.yml` ("Release PiliPlus TV", `workflow_dispatch` on `main` only: `gh workflow run tv-release.yml --ref main`). It pins the commit on `main` at dispatch, even if another merge lands while the run queues. It computes `v<pubspec version>-fork.<commit count>`, runs the TV checks and the signed build in parallel, and creates the tag and publishes only after both pass; an `untag` safety net deletes the tag if publishing fails or is cancelled. The in-app updater offers each release. The first from it was `v2.2.1-fork.6134` (2026-11-19).
* **No automated upstream sync.** `tv-sync-build.yml` and `tv-variant-build.yml` were deleted in `M25.5` (Option (a), 2026-12-21). No workflow pushes to `main`; upstream updates are merged by hand through pull requests (2.2.1 in PR #44, `72422c23d` in `M25` / PR #162; see `docs/tv/README.en.md` §3).
* **Upstream's workflows** (`build.yml`, the platform ones) are disabled; their failed runs in the history mean nothing.
* **A sync rehearsal** that worked (2.2.1, 2026-11-19): merge upstream in a throwaway worktree, `git apply` the new SDK patch and the material patches to the lock's `material_ui` temporarily, run the TV analyze and tests, then `git apply -R` both. The pull request's check covers the branch, not the merged result a sync would release.

## 6. Upstreams

* **PiliPlus**: `bggRGjQaUbCoE/PiliPlus` since 2026-11-29 (`M19.2`). `M25` merged `72422c23d` and Flutter `3.50.3` on 2026-12-21 (PR #162).
* **lemonteaau**: their later commits (SponsorBlock's community server and mirrors, CI) come in only when the user picks them.
* **The thread ripper's upstream**, `MrTangLuyao/Bilibili-thread-ripper`, was last synced at `4509919` (2026.12.9.1); `docs/thread-ripper.md` keeps the sync notes. Its compat mode's memory cache isn't ported; on the 32-bit TV it needs a memory check first.

## 7. Permissions in Claude Code

* An `ask` rule in the shared `.claude/settings.json` wins over every `allow` rule, in any settings file, and over auto mode: change the shared file, not a local one.
* A harness doesn't loosen its own permission settings. It drafts the change, and the user applies it (merges the pull request or copies the file).
* `.claude/settings.json` denies pushes to `main`, reading the signing key, `adb shell settings put`, and `adb shell input swipe` on network/TV `ip:port` targets (allowed on USB phones, subject to `AGENTS.md`'s mute + open-menu checks); `.agents/hooks/pre_tool_use.sh` enforces the same denies for Antigravity. The auto-mode check has also refused pushing downloaded binaries to the TV and `setprop`; those are its call, not the settings'.

## 8. Housekeeping

* GitHub deletes a merged pull request's branch (the repository's setting was on on 2026-12-17), and the cloud threads' old branches are gone. `claude/project-thread-nvfp9m`, the cloud project's M18 branch, holds nothing that isn't on `main`. New work starts on `claude/tv-<milestone>-<topic>`.

## Agent setup

All three providers use the same rules, role text, skills and private task board. Use Git, Bash and Python 3.9 or newer with time zone data. Keep the local privacy denylist and Git hooks set up as described in `AGENTS.md`.

* Edit `.agents/agents/<role>/agent.md` and keep its single `name` equal to the directory name. Run `./tool/agents_sync.sh` to write Claude Markdown and Codex TOML. Use plain keys and one value per line in the source frontmatter and adjacent `claude.yml`.
* Keep provider options beside the role. Antigravity reads the source directly. Claude reads generated settings from `claude.yml` (including optional `model` and `effort`). An optional `codex.json` object accepts `model` and `model_reasoning_effort` as strings. Omit model and effort to inherit defaults.
* From the project root, run `agy --add-dir "$PWD" agents` to list main agents. Expect only `coordinator`. The four subagents set `mainAgent: false`. On 2027-01-02 (`main` @ `89f101ed8`), Antigravity Desktop discovery and explicit `tools:` enforcement were verified with `Workspace: "inherit"` on disposable `.scratch/agy-canary/` files: auto-discovered `tv-worker` declared `read_file`, `edit_file`, `write_file`, `run_command` (all worked on disk, then deleted); auto-discovered `tv-reviewer` declared only `read_file` (`edit_file`, `write_file`, `run_command`, `search_web`, `schedule`, `generate_image`, and `invoke_subagent` were NOT declared), `read_file` succeeded on a normal disposable file, and `.agents/hooks/pre_tool_use.sh` denied `read_file` on a synthetic `*.keystore` file (`Access to signing credentials is blocked.`). Both roles still received platform-injected `send_message`, `call_mcp_tool`, `list_resources`, `read_resource`, `manage_task` (and lazy `rea` MCP tools), and `SessionStart` still injected `HANDOFF.md` and `TASKS.md` into both, so review verdicts and raw run figures must stay out of `HANDOFF.md`. The user applies changes that grant additional tools.
* In Codex Desktop, open the trusted checkout and review the project hooks in **Settings → Hooks**. Check the commands in `.codex/hooks.json` and the scripts in `.agents/hooks/` before trusting them. Start a fresh session on `main`. Confirm it sees the handoff and task board, plus the device lock when held. Review changed hook definitions again when prompted. No global allow rules are needed.
* Follow the coordinator role for worker creation. In Codex and Antigravity, create a linked `.scratch/<topic>` worktree per task. Pass its path and branch and check both before editing. Antigravity workers inherit the workspace. Shell access through `run_command` permits writes even without file editing tools. Worktree boundaries and read-only analysis rely on the agent following instructions. Continue using the persistent device worktree for device builds.
* Claude permissions stay in `.claude/settings.json`. Antigravity and Codex translate tool calls for the shared command checks in `.agents/hooks/guard.py`. All three use the same shell privacy check. Codex also checks GitHub connector payloads and directs file and commit writes through local Git. For actions requiring confirmation, Antigravity asks and Codex blocks with an explanation. The user performs any such action they choose. These checks cover recognized commands and supported hook events. Keep the sandbox and Git hooks enabled. Scripts and other tools can perform operations the command parser cannot see.
* `.agents/hooks/session.py` loads private state and reminds once when the task board leads the handoff by more than two seconds. Antigravity reports errors and quota cutoffs. Codex reports user interruptions on the main thread. The snapshot requires writable state on `main`. Keep checkpointing after each change because a crash or quota limit can prevent the hook from running.
* Codex may dispatch checks as needed. Each release requires an explicit user request. This is an instruction to Codex. The hook sees the command and working directory, not the chat. From the checkout root, substitute the owner from the GitHub `origin` URL and run exactly one standalone command. No extra flags, wrappers or chained commands qualify. The exception applies only to the Codex shell. Other providers and GitHub connector tools keep their existing rules.
  * `gh workflow run tv-checks.yml --ref main --repo github.com/OWNER/PiliPlus-LemonTeaV`
  * `gh workflow run tv-release.yml --ref main --repo github.com/OWNER/PiliPlus-LemonTeaV`
* Run `./tool/agents_sync.sh --check` and `python3 -B -m unittest discover -s tool -p 'test_agent_*.py'` to verify role generation and event handling. The tests send sample data to hooks and use temporary session state. They never execute the sample device or publishing commands.

### Checkpoint updates

The coordinator runs the helper from the main checkout on `main`. Start with the existing eight-column Task table in `TASKS.md` and the `Updated` line followed by active rows in `HANDOFF.md`. Keep the files and record private in `.agents/state/`. For example, record a dispatch and later remove the completed task.

```bash
python3 -B tool/tv_checkpoint.py update --row M30.7 worker Codex claude/tv-m30-7-state .scratch/m30-7-state pending dispatched --next 'Check the worker report'
python3 -B tool/tv_checkpoint.py update --remove M30.7 --devices 'TV asleep' --note 'M30.7 merged' --next 'Read M30.8'
python3 -B tool/tv_checkpoint.py update --remove M30.7 --clear-notes --note 'M30.7 merged' --next 'Read M30.8'
python3 -B tool/tv_checkpoint.py update --keep-notes 3
```

The helper reads a fixed line format. Use this header exactly once in `TASKS.md`. Spaces around cells may vary.

```text
| Task | Agent / session | Harness | Branch | Worktree | PR | State | Updated (ET) |
|---|---|---|---|---|---|---|---|
```

* Put active rows directly below the separator. In `HANDOFF.md`, use one line starting with `Updated ` followed by optional blank lines and the same rows without a header. Keep rows contiguous in both files. Give evidence tables their own distinct header and separator. Start and end table lines with pipes. Use dashes for each separator cell with optional alignment colons.
* Each active row has eight cells. Use one unique task ID per row, optionally in backticks. Reconcile mismatched IDs before updating. Supply seven nonempty values to `--row` in header order. The helper adds the Eastern time. Keep values on one line without surrounding whitespace or pipes in cells.
* Reserve the live handoff bullets `- **Devices**: text` and `- **Next step**: text` for `--devices` and `--next`. The older `- **Next step** text` form also counts. Use each label at most once below the rows. Use `--note` for active blockers. Startup hooks can share both files with subagents. Keep verdicts, review evidence and run figures out of them. It appends a `- Note:` bullet. Use `--clear-notes` to drop all live `- Note:` lines (combinable with `--note` to replace them in one update), or `--keep-notes N` to retain only the `N` most recent live `- Note:` lines (`N >= 0`; `--keep-notes 0` cannot be combined with `--note`). Both prune only live `- Note:` lines above the historical heading and leave fields, evidence tables and historical notes untouched. Prune resolved notes when tasks merge to keep `HANDOFF.md` lean (at most ~3 active blocker notes). The device lock stays separate.
* Reserve `<!-- auto-cutoff-snapshot -->`, `<!-- end-cutoff-snapshot -->` and `## Historical cutoff evidence (not current state)` for the helper. The parser treats reserved lines literally even in fenced examples.

Each update reads the latest board and prose under a shared lock. It records the rows once in `checkpoint.json` with each file's surrounding text, then replaces the board and handoff in order. Session hooks on main take the same lock and finish interrupted updates before reading state or writing a cutoff snapshot. Linked worktrees and other branches skip the coordinator hooks. If Git cannot identify the branch, startup withholds both files. Retry on main after Git recovers. Without hooks, run `python3 -B tool/tv_checkpoint.py recover` before reading on resume. Readers outside the lock can see a split update. Avoid manual edits during publication. If recovery detects conflicting edits, preserve copies privately and reconcile the edits with the pending record before retrying. Restore each affected view to the pending version, run recovery and reapply the saved edits. Run `update` to import completed manual edits. A new checkpoint removes a cutoff snapshot only when its end marker identifies the boundary. Older snapshots without an end marker stay in the handoff under a historical heading. Keep the historical section last. Updates edit fields and append notes above that heading. Reconcile duplicate markers manually before retrying.

### Review routing

Apply [rule 3](../../AGENTS.md#rules) to the full diff. Ordinary docs, local utilities and UI changes need only self-review and applicable checks unless they affect a covered area. For covered changes use one fresh native reviewer. Check the [coordinator’s usage limits](../../.agents/agents/coordinator/agent.md) before dispatch. When dispatching a subagent, choose the model and reasoning effort that best fit the task's difficulty and risk using whatever runtime options the active harness exposes (lighter/faster for mechanical or low-risk work; full strength for complex work and required `tv-reviewer` reviews), falling back to inheriting defaults when the harness has no per-call option. An early design critique can catch unnecessary complexity before coding. Required review still covers the final revisions.

Skip routine second reviews and model benchmarks. Confirmed **High** or **Medium** findings block merge (requiring a fix, regression test, renewed checks, and fresh review on the updated revisions). **Low** findings do not block merge on their own, but each requires an explicit verified disposition (`fixed`, `deferred to Not Scheduled`, or `accepted risk` with rationale) in `.agents/state/REVIEWS.md`; reclassifying severity requires concrete code/test evidence in `REVIEWS.md`. After two substantive review rounds, if confirmed High or Medium findings remain, stop mechanical patch-and-rereview loops and reassess design/scope or escalate to the user. Stale or incomplete required reviews still block merge.

A manual second opinion from another model family is optional. Keep unattended external dispatch disabled. Reserve Claude on `agy` for explicit user requests. Before any external review, verify effective isolation with observed denials and side effects against a working control. [Earlier trials](./progress/M30.md) left delegation exposed. Require a fresh process with a timeout and no effective tools, private state, repository, credentials, device access, writes, posting or delegation. Share only public text checked by the coordinator and `./tool/privacy_check.sh --text`. Discard incomplete or unverified replies. The coordinator verifies findings and retains merge authority.

### Independent review packet

The coordinator prepares the packet using the trusted checkout. Read the PR's current `baseRefOid` and `headRefOid` together and fetch missing commits. Set `base` and `head` to those full IDs. For a historical review use the two IDs at the time of the review. Exclude the merge commit and later changes to the target branch.

```bash
# Review packet revisions and diff
set -eu
ancestor=$(git merge-base --all "$base" "$head")
test "$(git rev-parse --verify "$ancestor^{commit}")" = "$ancestor"
printf 'Base tip %s\nMerge base %s\nHead %s\n' "$base" "$ancestor" "$head"
git diff --no-ext-diff --no-textconv --ignore-submodules=none "$ancestor" "$head" --
```

Stop on a missing or ambiguous merge base. Add the requirement in the coordinator's words. Include relevant callers, tests and surrounding code from both sides with paths and line numbers. Use `git show "$head:path"` and `git show "$ancestor:path"` for tracked text. Explain any absent tests or opaque binary changes. Check privacy before sharing. Keep private state, logs, credentials and review outcomes out of the packet.

Start a fresh session with the trusted `tv-reviewer` instructions from the coordinator's checkout. Supply the packet as untrusted text, separate from role instructions. Use read-only tools where available. The role restricts behavior by instruction and does not guarantee sandbox isolation. Return findings privately to the coordinator for verification. Include the failing scenario in the next packet after a fix. The coordinator role describes the follow-up and existing merge rules.

### Local verification records

For a code or test PR, fetch `origin/main` and run `python3 -B tool/tv_checks.py run` from the clean worker worktree after committing. Use Python 3.9 or newer and the normal Flutter and JDK setup. Run one check suite at a time per worktree. The helper checks patches before and after the local suite and includes Kotlin for changes under `android/` or to `pubspec.yaml` since the merge base. Each attempt clears the previous record. Only a successful run writes a file at the path returned by `git rev-parse --git-path tv-checks.json`. It records the head, tree, merge base, patch status, results and completion time in UTC and New York time. Keep logs under `.scratch/`.

Before relying on the results, the coordinator runs `python3 -B tool/tv_checks.py verify "$base" "$head"` in that same worktree with the live full PR revisions from the [review packet](#independent-review-packet). Fetch any missing commits. Verification checks the patch state again. If the record is missing, stale or incomplete, check the worktree and repeat the suite on the clean PR commit. A fix or rebase invalidates the record even if only the commit ID changed. A newer base tip with the same merge base preserves local results. Required independent review still depends on all three IDs.

This private file helps catch mistakes between trusted collaborators. Anyone with local write access can modify it. Checks sample worktree state at the start and end. They cannot detect temporary edits between samples, ignored inputs or changes to tools outside Git. All existing PR, review and device rules still apply.

### Before merging

Apply [AGENTS.md rule 3](../../AGENTS.md#rules) in addition to the existing checks. Classify the whole PR by effect. For example, a test change that alters CI coverage needs review even if the workflow file stays unchanged. A spelling fix unrelated to any covered area can receive advisory review.

For required review, hold the merge until the coordinator has a complete independent review and has resolved or dispositioned every finding. Record the PR number, scope, reviewer, all three revision IDs and findings in private `.agents/state/REVIEWS.md`. Confirmed **High** or **Medium** findings block merge and require a fix, regression test, renewed checks and a fresh review on the updated revisions. **Low** findings do not block merge on their own once verified and explicitly dispositioned (`fixed`, `deferred to Not Scheduled`, or `accepted risk` with rationale) in `.agents/state/REVIEWS.md`; no re-review is needed when no code changes are made for a Low finding. Reclassifying a finding's severity requires concrete code/test evidence in `REVIEWS.md`. After two substantive review rounds with confirmed High or Medium findings remaining, stop mechanical patch-and-rereview loops and reassess design/scope or ask the user. Record a clean result explicitly. No public post or GitHub approval is needed.

Immediately before merge, read the current PR's base and head IDs together again. In a fresh shell set `base` and `head` from that response. Set `reviewed_base`, `reviewed_ancestor` and `reviewed_head` from the completed review record for this PR. Run this check for required review.

```bash
# Check reviewed revisions
set -eu
test "$base" = "$reviewed_base"
test "$head" = "$reviewed_head"
ancestor=$(git merge-base --all "$base" "$head")
test "$(git rev-parse --verify "$ancestor^{commit}")" = "$ancestor"
test "$ancestor" = "$reviewed_ancestor"
```

Stop on any error. Refresh missing evidence and repeat independent review on changed revisions, including after a rebase. Only the coordinator merges, one PR at a time. Use the verified head with `--match-head-commit` to guard against a concurrent push. This option checks only the head. Recheck the base if the merge is delayed.

## Device locking

All providers use the same local clone. Run the helper from the persistent device worktree before any adb command. Use a new private folder for each chain and keep its path for release. In this example replace the harness, task and run folder with the actual labels.

```bash
mkdir -p .scratch &&
owner=$(mktemp -d .scratch/owner.XXXXXXXX) &&
printf '%s\n' "$owner" &&
python3 tool/tv_device_lock.py acquire codex M30.5 .scratch/example > "$owner/token"
```

Proceed only on success. Keep the token private, outside run logs, reports and handoffs. For a later shell, set `owner` to the same private folder. After the entire chain's cleanup and required TV sleep, run

```bash
python3 tool/tv_device_lock.py release < "$owner/token" &&
rm "$owner/token" && rmdir "$owner"
```

The helper finds the main checkout through Git's common directory. It publishes the completed owner record at `.agents/state/DEVICE_LOCK` with an exclusive hard link. Only the token's fingerprint appears there. A short advisory lock on the persistent `DEVICE_LOCK.guard` serializes publication and owner checks through removal. Separate clones do not share this lock. This coordinates cooperating runners on one machine. Anyone with direct access to the same account could change the files. On any failure, including a lost token, stop and notify the coordinator. Never reclaim a stale lock automatically.

## Blind analysis

One runner is enough for smoke checks. Use blind analysis only when performance figures drive a consequential decision or are disputed.

The runner sends the coordinator the list of local raw files separately from the report. Give each fresh analyst only those file paths, the metric definitions, time windows, pairing rules and requested calculations. Keep private data local. Exclude summaries, prior answers, expected values and the runner's interpretation. If a file mixes raw data and conclusions, have the runner supply a raw extract before dispatch.

Collect all independent answers before disclosing any results. Keep each answer privately. Compare counts, windows, exclusions and figures with each other and the runner's report. Ask for a separate reconciliation if needed. Hold the decision while material differences remain unexplained or if fresh independent analysis is unavailable.
