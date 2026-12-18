# The TV Docs: an Index

Every doc in `docs/tv/`, `docs/tv/archive/` and `docs/tv/rearchitecture/`, and the thread ripper's own log, one line each: what it's for, and whether it's live, archived, a study or parked. Written on 2026-12-17 by `M24.2`; `M24.1` may still change the layout. The user's standing rules are in `AGENTS.md`, and where each milestone stands is its **Status** line in `PLAN.md` (`docs/tv/HANDOFF.md` was retired on 2026-12-17). To find a task, grep the folder: `grep -rn 'M19.4' docs/tv/`.

## Live

* [`DEVICES.md`](./DEVICES.md): running on the TV and the phones: each device's facts and quirks, adb's trouble on the Mac, the traps of a run, the network and the CDN, test content, and how a run ends. Read before any device work. Live.
* [`DEV_NOTES.md`](./DEV_NOTES.md): building, testing and releasing: the SDK and its patches, test and Kotlin gotchas, pull requests, releases, the upstream sync, and housekeeping. Live.
* [`PLAN.md`](./PLAN.md): the Execution Rules, the Roadmap tables, "Not Scheduled", and the sections of the open milestones (M18, M20, M21, M22, M24, M25). Live.
* [`PROGRESS.md`](./PROGRESS.md): the status tables of Phases 5 and 6, and the dated log entries of the open milestones. Live.
* [`ARCHITECTURE.md`](./ARCHITECTURE.md): the design, the upstream files the fork hooks, and the invariants `C1`–`C30`. Live.
* [`REVIEW.md`](./REVIEW.md): the code review's findings `R1`–`R41`. Live.
* [`TV_PHONE_REVIEW.md`](./TV_PHONE_REVIEW.md): the TV and phone architecture review (2026-12-05), with the suggestions `S1`–`S26`. Live.
* [`PLAYBACK_PARAMETERS.md`](./PLAYBACK_PARAMETERS.md): ExoPlayer's buffer and retry defaults, and M16's video-plane parameters. Live.
* [`README.md`](./README.md) and [`README.en.md`](./README.en.md): the TV layer's docs for builders, in Chinese and English (building, signing, releases). Live.
* [`../thread-ripper.md`](../thread-ripper.md): the thread ripper's own log, in Chinese. Live.

## Studies

* [`M12_CRASH_DEBUG.md`](./M12_CRASH_DEBUG.md): M12's side track on the 4K crash. Study (`M24.1` decides whether it's archived).
* [`M13_BASELINE.md`](./M13_BASELINE.md): `M13.0`'s D-pad baseline and focus bug inventory. Study (`M24.1` decides whether it's archived).
* [`M17_MEDIA3_STUDY.md`](./M17_MEDIA3_STUDY.md): M17's study of Media3 for the TV player. Study (`M24.1` decides whether it's archived).
* [`4K_VARIANT.md`](./4K_VARIANT.md): PiliPlus TVP, the retired video-plane variant (`variant/4k-passthrough`). Study (`M24.1` decides whether it's archived).
* [`M20_PHONE_STUDY.md`](./M20_PHONE_STUDY.md): what a phone needs, from `M20.1` and `M20.2`. Study (`M24.1` decides whether it's archived).
* [`M21_PLAYER_STUDY.md`](./M21_PLAYER_STUDY.md): `M21.1`'s reading of where upstream assumes one player. Study (`M24.1` decides whether it's archived).

## Archived (`M24.2`, 2026-12-17)

* [`archive/PLAN_M1-M10.md`](./archive/PLAN_M1-M10.md): `PLAN.md`'s Feature Inventory and the Phase 2–4 breakdowns, M1–M10. Archived.
* [`archive/PLAN_M11-M16.md`](./archive/PLAN_M11-M16.md): `PLAN.md`'s sections of M11, M12, M16, M13, M14 and M15. Archived.
* [`archive/PLAN_M17.md`](./archive/PLAN_M17.md): `PLAN.md`'s section of M17, ExoPlayer for HDR and Dolby Vision. Archived.
* [`archive/PLAN_M19.md`](./archive/PLAN_M19.md): `PLAN.md`'s section of M19, the fixes after M17. Archived.
* [`archive/PLAN_M23.md`](./archive/PLAN_M23.md): `PLAN.md`'s section of M23, dead links and the Impeller check. Archived.
* [`archive/PROGRESS_M1-M10.md`](./archive/PROGRESS_M1-M10.md): `PROGRESS.md`'s Phase 1–4 status tables, the Phase 2–4 logs, the metrics summary and the device log. Archived.
* [`archive/PROGRESS_M11-M13.md`](./archive/PROGRESS_M11-M13.md): `PROGRESS.md`'s entries for M11, M12 and M13. Archived.
* [`archive/PROGRESS_M14-M16.md`](./archive/PROGRESS_M14-M16.md): `PROGRESS.md`'s entries for M14, M15 and M16. Archived.
* [`archive/PROGRESS_M17.md`](./archive/PROGRESS_M17.md): `PROGRESS.md`'s entries for M17. Archived.
* [`archive/PROGRESS_M19.md`](./archive/PROGRESS_M19.md): `PROGRESS.md`'s entries for M19. Archived.
* [`archive/PROGRESS_M23.md`](./archive/PROGRESS_M23.md): `PROGRESS.md`'s entries for M23. Archived.

## Parked

* [`rearchitecture/REARCHITECTURE.md`](./rearchitecture/REARCHITECTURE.md): the architecture review of 2026-11-14 and its three ways forward. Parked by the user.
* [`rearchitecture/WAY_A_PLAN.md`](./rearchitecture/WAY_A_PLAN.md): Way A, a new TV architecture on upstream PiliPlus. Parked.
* [`rearchitecture/WAY_B_PLAN.md`](./rearchitecture/WAY_B_PLAN.md): Way B, a native TV app from the ground up. Parked.
* [`rearchitecture/WAY_C_PLAN.md`](./rearchitecture/WAY_C_PLAN.md): Way C, a private fork of MyTVB. Parked.
