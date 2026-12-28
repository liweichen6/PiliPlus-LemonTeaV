# Plan archive: Milestone M24

Archived from [`PLAN.md`](../PLAN.md) on 2026-12-28 by `M27.14`: the section of M24 (the docs brought up to date) from the Phase 6 breakdown, done on 2026-12-22.

### Milestone M24: The Docs Brought Up to Date
* **Goal**: the docs say what the app is after M18 and M25: one app for the TV and for phones, with two players and the thread ripper as one service. Each fact is in one place, a session finds what it needs without reading the whole history, and the finished milestones and studies are archived where a grep for a task ID still finds them.
* **Status** (2026-12-22): ✅ Done. `M24.2` finished 2026-12-17; `M24.1` (gate decisions & triage) and `M24.3` (ground-up README rewrites, archives/splits, and live-doc updates) finished 2026-12-22. Markdown only, so it publishes nothing.
* **Known so far** (2026-12-08; triaged in `M24.1`, 2026-12-22):
  * Release/sync workflow text, `PLAN.md` title, archived `rearchitecture/` premise `P5`, studies, `M25`, `M16_MPV_PARAMETERS.md`, and `THREAD_RIPPER_HISTORY.md` all resolved in `M24.3`.
  * Findings triaged in `M24.1` (2026-12-22): pinch-zoom fullscreen exit → `M20.13`; Apache-2.0 Media3/OkHttp licenses → `M26.1`; five minor findings (`搜索历史` held Select (now in `M27.2`), `听音频` single host, `发评论`/`发送弹幕` D-pad focus, frozen danmaku on failure, `R38` HUD after TV settings) → Roadmap **Not Scheduled**.
* **Tasks**:
  * **Task M24.1 (`✅ Done`, 2026-12-22) — What No Longer Holds (discussion gate)**: audited every live doc, root READMEs, `docs/tv/README*.md`, `docs/thread-ripper.md`, `AGENTS.md`, `.claude/CLAUDE.local.example.md`, and `.agents/`. **Result**: approved ground-up README rewrites (end-user root, builder `docs/tv/`), archiving finished studies/rearchitecture/`M25`/M16 mpv/Dart-era ripper history, keeping `M21_PLAYER_STUDY.md` live, placing `M20.13` and `M26.1`–`M26.2`, and parking the 5 minor findings in Not Scheduled.
  * **Task M24.2 (`✅ Done`, 2026-12-17) — Archive and Reorganize** (`S18`, moved here on 2026-12-08): the finished milestones' sections of this plan and of `PROGRESS.md` moved to `docs/tv/archive/`.
    * **Result** (2026-12-17): archived M1–M17, M19, M23 sections and logs byte for byte to `docs/tv/archive/` and created [`INDEX.md`](../INDEX.md).
  * **Task M24.3 (`✅ Done`, 2026-12-22) — The Live Docs Brought Up to Date**: rewrote root `README.md`/`README.en.md` and `docs/tv/README.md`/`README.en.md`; archived 6 studies, `rearchitecture/`, `PLAN_M25.md`, `PROGRESS_M25.md`, `M16_MPV_PARAMETERS.md`, and `THREAD_RIPPER_HISTORY.md`; finalized `INDEX.md`; updated `ARCHITECTURE.md`, `REVIEW.md`, `PLAYBACK_PARAMETERS.md`, `docs/thread-ripper.md`, `DEVICES.md`, `DEV_NOTES.md`, `PLAN.md`, `PROGRESS.md`, `AGENTS.md`, `.claude/CLAUDE.local.example.md`, and `tv-device-runner/agent.md`. **Result**: 0 broken relative links, `agents_sync.sh --check` and `privacy_check.sh` pass.
* **Done when** (the milestone): the three tasks are done.
* **Size**: about 2–4 working days, docs only.
