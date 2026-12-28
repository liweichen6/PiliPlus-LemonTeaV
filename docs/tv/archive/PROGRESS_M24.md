# Progress archive: Milestone M24

Archived from [`PROGRESS.md`](../PROGRESS.md) on 2026-12-28 by `M27.14`: the status rows and dated log entries for M24 (the docs brought up to date), in their original order. Plan is in [`PLAN_M24.md`](./PLAN_M24.md).

## Task Status Matrix

| Milestone | Epic | Task ID | Task Title | Status | Target / Commit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **M24: The Docs Brought Up to Date** | — | `M24.1` | What No Longer Holds (Discussion Gate) | ✅ Done (2026-12-22; gate decisions & triage approved) | `docs/tv/*`, `README*.md`, `AGENTS.md`, `.agents/skills/` |
| **M24: The Docs Brought Up to Date** | — | `M24.2` | Archive and Reorganize | ✅ Done 2026-12-17 (`S18`; moved ahead of M18's close by the user, 2026-12-17) | `docs/tv/archive/`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` |
| **M24: The Docs Brought Up to Date** | — | `M24.3` | The Live Docs Brought Up to Date | ✅ Done (2026-12-22; README rewrites, archives/splits, live-doc updates) | `docs/tv/*`, `README*.md`, `AGENTS.md`, `.agents/`, `.claude/CLAUDE.local.example.md` |

### [2026-12-17] Task `M24.2`: Archive and Reorganize — Done

* **Status**: ✅ Done, on `claude/tv-m24-archive`. Docs only: no app code changed, no device was used.
* **Files Changed**: `docs/tv/PLAN.md` and `docs/tv/PROGRESS.md` (finished milestones moved out, a one-line pointer left where each was; `M24.2`'s marker, **Result** and status row; this entry), new `docs/tv/archive/` (`PLAN_M1-M10.md`, `PLAN_M11-M16.md`, `PLAN_M17.md`, `PLAN_M19.md`, `PLAN_M23.md`, `PROGRESS_M1-M10.md`, `PROGRESS_M11-M13.md`, `PROGRESS_M14-M16.md`, `PROGRESS_M17.md`, `PROGRESS_M19.md`, `PROGRESS_M23.md`), new `docs/tv/INDEX.md`, `docs/tv/HANDOFF.md` (M24's line), `AGENTS.md` ("The plan and the log": the sizes, the archive, `grep -rn`), `.agents/skills/tv-task/SKILL.md` (step 1 greps `docs/tv/` recursively).
* **Why**: `PLAN.md` (600 KB) and `PROGRESS.md` (1 MB) were mostly finished milestones (`S18`). The user moved this task ahead of M18's close on 2026-12-17 (setup plan decision D4), before `M24.1`, and had it started on 2026-12-17. So it archives only: no text was rewritten, the studies stay where they are, and `M24.1` may still revise the layout.
* **What moved**: from `PLAN.md`, the Feature Inventory, the Phase 2–4 breakdowns (M1–M10) and the sections of M11–M17, M19 and M23, each byte for byte; the title, the Execution Rules, the whole Roadmap, "Not Scheduled", the Phase 5 and 6 intros and the open milestones (M18, M20, M21, M22, M24, M25) stay. From `PROGRESS.md`, the Phase 1–4 status tables, the metrics summary, the device log, the Phase 2–4 logs, and every Phase 5 and 6 entry whose heading names only finished milestones, in their original order. Entries naming an open milestone stay, as do Phase 6 entries with no milestone ID. A Phase 5 entry with no ID goes with the entry before it; an M11–M16 entry goes by the first milestone its heading names. Relative links in the moved text were rewritten to resolve from `docs/tv/archive/` (`./X` to `../X`: 29 in the plan's archive, 15 in the log's). The plan's Phase 5 intro now links its "Phase 5 planning" to `archive/PROGRESS_M11-M13.md`.
* **Sizes**: live `PLAN.md` about 215 KB and `PROGRESS.md` about 340 KB. Archive: `PLAN_M1-M10.md` 118 KB, `PLAN_M11-M16.md` 71 KB, `PLAN_M17.md` 103 KB, `PLAN_M19.md` 82 KB, `PLAN_M23.md` 13 KB, `PROGRESS_M1-M10.md` 119 KB, `PROGRESS_M11-M13.md` 138 KB, `PROGRESS_M14-M16.md` 88 KB, `PROGRESS_M17.md` 131 KB, `PROGRESS_M19.md` 182 KB, `PROGRESS_M23.md` 25 KB.
* **Verification** (scripts against `origin/main`, before this entry and the status edits):
  * all 250 `### [` entry headings of the old `PROGRESS.md` appear exactly once across the live file and the archive;
  * all 25 `### Milestone` headings and all 146 `Task M<id>` IDs of the old `PLAN.md` appear in the live plan or its archive;
  * bytes: the plan's live and archive files total 1,509 B more than the old 599,868 B (archive titles 1,000 B, 29 rewritten links, six pointer lines, one relinked line), and the log's 2,000 B more than the old 1,017,834 B (titles 1,465 B, 15 links, six pointer lines, one `---`); every non-blank line of the old files is in the new ones, the relinked one aside;
  * 123 relative links in the changed and new files, none broken;
  * `./tool/privacy_check.sh --range origin/main` passes.
* **Next**: M18, in the plan's order. `M24.1` reads every doc and decides the layout of the studies and of `rearchitecture/`.

### [2026-12-17] Task `M24.2`: The Archive's Date Corrected — Fixed

* **Status**: ✅ Fixed. Docs only.
* **Files Changed**: `AGENTS.md`, `docs/tv/HANDOFF.md`, `docs/tv/INDEX.md`, `docs/tv/PLAN.md`, `docs/tv/PROGRESS.md` and the eleven files in `docs/tv/archive/`.
* **Why**: `M24.2` landed on 2026-12-17 (America/New_York), but its docs gave the next day's date: the coordinator gave the worker the wrong date. Each date `M24.2` wrote now reads 2026-12-17.

### [2026-12-22] Milestone M24 (Task `M24.1`): What No Longer Holds (Discussion Gate) — Done

* **Status**: ✅ Done, on `claude/tv-m24-docs-rewrite` (docs only). No device was used.
* **Decisions & Triage Approved**:
  * **Root `README.md` / `README.en.md`**: rewrite from the ground up for end users with full ZH/EN parity; remove wish-coding disclaimer, internal class/milestone names, stale counts, obsolete pre-M17 mpv crash warnings, and wrong BTR claims (`海外节点` default is **Off**, live fMP4 accelerated).
  * **`docs/tv/README.md` / `docs/tv/README.en.md`**: rewrite for contributors/builders preserving §3–§5 anchors; delegate full inventory to `INDEX.md`, upstream-file diff table to `ARCHITECTURE.md` §1.2, and CI file lists to `tv-checks.yml`.
  * **Archiving**: move 6 completed studies (`M12_CRASH_DEBUG.md`, `M13_BASELINE.md`, `M17_MEDIA3_STUDY.md`, `4K_VARIANT.md`, `M20_PHONE_STUDY.md`, `TV_PHONE_REVIEW.md`) and `rearchitecture/` into `docs/tv/archive/` (keeping `M21_PLAYER_STUDY.md` live until `M21` resumes); extract `PLAN_M25.md`, `PROGRESS_M25.md`, `M16_MPV_PARAMETERS.md`, and `THREAD_RIPPER_HISTORY.md`.
  * **Untracked findings triaged**: pinch-zoom fullscreen exit bug (`M23.2`) → **`M20.13`**; `lemonteaau` leftovers, `.lemontea` suffix, Apache-2.0 licenses (`Media3`, `OkHttp`) → **`M26.1`**; Kotlin package reorg + `TvApkInstaller.kt` → **`M26.2`**; 5 minor findings (`搜索历史` held Select, `听音频` single host, `发评论`/`发送弹幕` D-pad focus, frozen danmaku on failure, `R38` HUD after TV settings) → `PLAN.md` **Not Scheduled**.

### [2026-12-22] Milestone M24 (Task `M24.3`): The Live Docs Brought Up to Date — Done

* **Status**: ✅ Done, on `claude/tv-m24-docs-rewrite` (docs only). No device was used.
* **Files Changed**:
  * Ground-up rewrites: `README.md`, `README.en.md`, `docs/tv/README.md`, `docs/tv/README.en.md`, `docs/tv/INDEX.md`, `docs/tv/PLAYBACK_PARAMETERS.md`, `docs/thread-ripper.md`.
  * Archived/extracted: `docs/tv/archive/{M12_CRASH_DEBUG,M13_BASELINE,M17_MEDIA3_STUDY,4K_VARIANT,M20_PHONE_STUDY,TV_PHONE_REVIEW,PLAN_M25,PROGRESS_M25,M16_MPV_PARAMETERS,THREAD_RIPPER_HISTORY}.md` and `docs/tv/archive/rearchitecture/{REARCHITECTURE,WAY_A_PLAN,WAY_B_PLAN,WAY_C_PLAN}.md` (premise `P5` superseded note added).
  * Updated live docs: `docs/tv/ARCHITECTURE.md` (Mermaid, §1.1 `S20` naming rule, §1.2 Media3 attribution, §2.16, `C27`, §4 `529` Dart / `167` Kotlin tests), `docs/tv/REVIEW.md` (Current Open Findings summary table, M8 snapshot headers, `R32`/`R36`/`R37`/`R41` resolved, `R33`/`R40` locations, §2.5 & §4 refreshed), `docs/tv/DEVICES.md`, `docs/tv/DEV_NOTES.md`, `docs/tv/PLAN.md` (title, `M18.7` release note, `M20.13`, `M26`, Not Scheduled, `M24` done), `docs/tv/PROGRESS.md`, `AGENTS.md`, `.claude/CLAUDE.local.example.md`, `.agents/agents/tv-device-runner/agent.md`, and synced `.claude/agents/tv-device-runner.md`.
* **Verification**: relative-link checker (0 broken relative links), `grep -rn 'M19.4\|M25.2\|M16.3' docs/tv/` greppable, `./tool/agents_sync.sh --check` exit 0, `./tool/privacy_check.sh --range origin/main` exit 0.
* **Next**: Milestone `M24` is complete. Next planned work follows the roadmap (`M26` before `M22`, while `M18.7` completes user soak on `v2.2.1-fork.6453`).
