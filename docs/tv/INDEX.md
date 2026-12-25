# The TV Docs: an Index

Every doc in `docs/tv/`, `docs/tv/archive/` and `docs/tv/archive/rearchitecture/`, plus the thread ripper's doc, one line each: what it's for and whether it's live, a study or archived. Finalized on 2026-12-22 by `M24.1` / `M24.3`. The user's standing rules are in [`../../AGENTS.md`](../../AGENTS.md), and where each milestone stands is its **Status** line in [`PLAN.md`](./PLAN.md). To find any task or past note, grep the folder: `grep -rn 'M19.4' docs/tv/`.

## Live

* [`DEVICES.md`](./DEVICES.md): running on the TV and the phones: each device's facts and quirks, adb's trouble on the Mac, the traps of a run, the network and the CDN, test content, and how a run ends. Read before any device work. Live.
* [`DEV_NOTES.md`](./DEV_NOTES.md): building, testing and releasing: the SDK and its patches, test and Kotlin gotchas, pull requests, releases, the upstream sync, and housekeeping. Live.
* [`PLAN.md`](./PLAN.md): the Execution Rules pointer, the Roadmap tables, "Not Scheduled", the sections of the open milestones (`M20`, `M21`, `M22`, `M27`, `M28`), and those of the finished ones not archived yet (`M18`, `M24`, `M26`). Live.
* [`PROGRESS.md`](./PROGRESS.md): the status tables of Phases 5 and 6, and the dated log entries of the milestones not archived yet. Live.
* [`ARCHITECTURE.md`](./ARCHITECTURE.md): the design, the upstream files the fork hooks (§1.2), and the 29 invariants (`C1`–`C23`, `C25`–`C30`). Live.
* [`REVIEW.md`](./REVIEW.md): the current open findings summary, the original M8 code review snapshot, and findings `R1`–`R41`. Live.
* [`PLAYBACK_PARAMETERS.md`](./PLAYBACK_PARAMETERS.md): Media3 ExoPlayer (TV + phones/tablets) and shared Kotlin thread ripper parameters, M18 before/after metrics, and live reproduction commands. Live.
* [`HUD_STYLES.md`](./HUD_STYLES.md): `M28`'s build plan for the TV HUD's five new styles: what stays, how the code splits, each style's sizes and colours, `HUD 颜色`, `界面样式`, the gate and the tests. Live while `M28` is open.
* [`README.md`](./README.md) and [`README.en.md`](./README.en.md): contributor, build, upstream sync, CI, release, and signing guides (Chinese and English). Live.
* [`../thread-ripper.md`](../thread-ripper.md): the shared Kotlin thread ripper and HLS fMP4 live acceleration reference, in Chinese. Live.

## Live Studies

* [`M21_PLAYER_STUDY.md`](./M21_PLAYER_STUDY.md): `M21.1`'s reading of where upstream assumes one player. Kept live until `M21` resumes.

## Archived (`M24.2` 2026-12-17, `M24.3` 2026-12-22)

### Milestone Plans & Logs

* [`archive/PLAN_M1-M10.md`](./archive/PLAN_M1-M10.md): `PLAN.md`'s Feature Inventory and the Phase 2–4 breakdowns, M1–M10. Archived.
* [`archive/PLAN_M11-M16.md`](./archive/PLAN_M11-M16.md): `PLAN.md`'s sections of M11, M12, M16, M13, M14 and M15. Archived.
* [`archive/PLAN_M17.md`](./archive/PLAN_M17.md): `PLAN.md`'s section of M17, ExoPlayer for HDR and Dolby Vision. Archived.
* [`archive/PLAN_M19.md`](./archive/PLAN_M19.md): `PLAN.md`'s section of M19, the fixes after M17. Archived.
* [`archive/PLAN_M23.md`](./archive/PLAN_M23.md): `PLAN.md`'s section of M23, dead links and the Impeller check. Archived.
* [`archive/PLAN_M25.md`](./archive/PLAN_M25.md): `PLAN.md`'s section of M25, upstream's `72422c23d`, Flutter `3.50.3`, and manual workflows. Archived.
* [`archive/PROGRESS_M1-M10.md`](./archive/PROGRESS_M1-M10.md): `PROGRESS.md`'s Phase 1–4 status tables, the Phase 2–4 logs, the metrics summary and the device log. Archived.
* [`archive/PROGRESS_M11-M13.md`](./archive/PROGRESS_M11-M13.md): `PROGRESS.md`'s entries for M11, M12 and M13. Archived.
* [`archive/PROGRESS_M14-M16.md`](./archive/PROGRESS_M14-M16.md): `PROGRESS.md`'s entries for M14, M15 and M16. Archived.
* [`archive/PROGRESS_M17.md`](./archive/PROGRESS_M17.md): `PROGRESS.md`'s entries for M17. Archived.
* [`archive/PROGRESS_M19.md`](./archive/PROGRESS_M19.md): `PROGRESS.md`'s entries for M19. Archived.
* [`archive/PROGRESS_M23.md`](./archive/PROGRESS_M23.md): `PROGRESS.md`'s entries for M23. Archived.
* [`archive/PROGRESS_M25.md`](./archive/PROGRESS_M25.md): `PROGRESS.md`'s entries for M25 (`M25.1`–`M25.5`). Archived.

### Studies, Reviews & Historical Splits

* [`archive/M12_CRASH_DEBUG.md`](./archive/M12_CRASH_DEBUG.md): M12's side track on the pre-M17 4K mpv crash. Archived.
* [`archive/M13_BASELINE.md`](./archive/M13_BASELINE.md): `M13.0`'s D-pad baseline and focus bug inventory. Archived.
* [`archive/M16_MPV_PARAMETERS.md`](./archive/M16_MPV_PARAMETERS.md): retired M16 mpv video-plane parameter sweep and reproduction steps. Archived.
* [`archive/M17_MEDIA3_STUDY.md`](./archive/M17_MEDIA3_STUDY.md): M17's pre-spike study of Media3 across PiliPlus forks. Archived.
* [`archive/4K_VARIANT.md`](./archive/4K_VARIANT.md): PiliPlus TVP, the retired video-plane variant (`archive/4k-passthrough`). Archived.
* [`archive/M20_PHONE_STUDY.md`](./archive/M20_PHONE_STUDY.md): what a phone needs, from `M20.1` and `M20.2`. Archived.
* [`archive/TV_PHONE_REVIEW.md`](./archive/TV_PHONE_REVIEW.md): the TV and phone architecture review (2026-12-05), suggestions `S1`–`S26`. Archived.
* [`archive/THREAD_RIPPER_HISTORY.md`](./archive/THREAD_RIPPER_HISTORY.md): pre-Kotlin Dart-era thread ripper changelog and 0.9.1.4 measurements (`2026-09-20`–`2026-12-10`). Archived.

### Parked & Archived Rearchitecture

* [`archive/rearchitecture/REARCHITECTURE.md`](./archive/rearchitecture/REARCHITECTURE.md): the architecture review of 2026-11-14 and its three ways forward (premise `P5` "TV only" superseded since `M20`). Parked and archived.
* [`archive/rearchitecture/WAY_A_PLAN.md`](./archive/rearchitecture/WAY_A_PLAN.md): Way A, a new TV architecture on upstream PiliPlus. Parked and archived.
* [`archive/rearchitecture/WAY_B_PLAN.md`](./archive/rearchitecture/WAY_B_PLAN.md): Way B, a native TV app from the ground up. Parked and archived.
* [`archive/rearchitecture/WAY_C_PLAN.md`](./archive/rearchitecture/WAY_C_PLAN.md): Way C, a private fork of MyTVB. Parked and archived.
