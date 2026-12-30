# The TV Docs: an Index

Every doc in `docs/tv/`, `docs/tv/progress/`, `docs/tv/archive/` and `docs/tv/archive/rearchitecture/`, plus the thread ripper's doc, one line each: what it's for and whether it's live, a study or archived. Finalized on 2026-12-22 by `M24.1` / `M24.3`; per-milestone logs split and `M18`, `M24`, `M26` archived on 2026-12-28 by `M27.14`. The user's standing rules are in [`../../AGENTS.md`](../../AGENTS.md), and where each milestone stands is its **Status** line in [`PLAN.md`](./PLAN.md). To find any task or past note, grep the folder: `grep -rn 'M19.4' docs/tv/`.

## Live

* [`DEVICES.md`](./DEVICES.md): running on the TV and the phones: each device's facts and quirks, adb's trouble on the Mac, the traps of a run, the network and the CDN, test content, and how a run ends. Read before any device work. Live.
* [`DEV_NOTES.md`](./DEV_NOTES.md): building, testing and releasing: the SDK and its patches, test and Kotlin gotchas, pull requests, releases, the upstream sync, and housekeeping. Live.
* [`PLAN.md`](./PLAN.md): the Execution Rules pointer, the Roadmap tables, "Not Scheduled", and the milestone sections (`M21`, `M22`, `M28`, `M30`). Live.
* [`PROGRESS.md`](./PROGRESS.md): the status matrix for unarchived Phase 6 milestones including `M30`, plus links to [`progress/`](./progress/) and [`archive/`](./archive/). Live.
* [`progress/M21.md`](./progress/M21.md), [`progress/M22.md`](./progress/M22.md), [`progress/M28.md`](./progress/M28.md), [`progress/M30.md`](./progress/M30.md) record each milestone’s dated task entries. Live.
* [`progress/GENERAL.md`](./progress/GENERAL.md): cross-milestone Phase 6 planning, Not Scheduled (`NS-*`), app-wide copy polish, and repo/harness maintenance log entries. Live (`M27.14`, 2026-12-28).
* [`ARCHITECTURE.md`](./ARCHITECTURE.md): the design, the upstream files the fork hooks (§1.2), and the 29 invariants (`C1`–`C23`, `C25`–`C30`). Live.
* [`REVIEW.md`](./REVIEW.md): the current open findings summary, the original M8 code review snapshot, and findings `R1`–`R41`. Live.
* [`PLAYBACK_PARAMETERS.md`](./PLAYBACK_PARAMETERS.md): Media3 ExoPlayer (TV + phones/tablets) and shared Kotlin thread ripper parameters, M18 before/after metrics, and live reproduction commands. Live.
* [`HUD_STYLES.md`](./HUD_STYLES.md): `M28`'s build plan for the TV HUD's five new styles: what stays, how the code splits, each style's sizes and colours, `播控配色`, `播控样式`, the gate and the tests. Live while `M28` is open.
* [`README.md`](./README.md) and [`README.en.md`](./README.en.md): contributor, build, upstream sync, CI, release, and signing guides (Chinese and English). Live.
* [`../thread-ripper.md`](../thread-ripper.md): the shared Kotlin thread ripper and HLS fMP4 live acceleration reference, in Chinese. Live.

### Roadmap checks

CI runs [the roadmap tests](../../tool/test_agent_roadmap.py) through Python unittest discovery. They compare each `* **Task M30.8 …` declaration in the live plan with the third column of the corresponding milestone row in the progress matrix. IDs must appear once on each side. Status text stays manual.

The tests follow simple single-line Markdown links in this index, the live plan, the matrix and `progress/*.md`. Each of the first three must contain relative links. Targets ending in a slash must be directories. Other relative paths must be files. Use a bracketed label without nested brackets and a parenthesized path without spaces, parentheses or a title. The tests skip URL schemes, absolute paths and fragments. They don't check headings, reference links or links inside archived documents.

The tests skip simple single-line code spans delimited by matching backticks, lines indented by four columns and blocks fenced with backticks or tildes. Fence markers allow up to three leading spaces. Backtick fences cannot have backticks in the language or other text after the opening marker. An unclosed fence fails the check. Multiline spans and nested Markdown are outside its scope.

## Live Studies

* [`M21_PLAYER_STUDY.md`](./M21_PLAYER_STUDY.md): `M21.1`'s reading of where upstream assumes one player. Kept live until `M21` resumes.

## Archived (`M24.2` 2026-12-17, `M24.3` 2026-12-22, `M27.14` 2026-12-28, `M30.8` 2026-12-29)

### Milestone Plans & Logs

* [`archive/PLAN_M1-M10.md`](./archive/PLAN_M1-M10.md): `PLAN.md`'s Feature Inventory and the Phase 2–4 breakdowns, M1–M10. Archived.
* [`archive/PLAN_M11-M16.md`](./archive/PLAN_M11-M16.md): `PLAN.md`'s sections of M11, M12, M16, M13, M14 and M15. Archived.
* [`archive/PLAN_M17.md`](./archive/PLAN_M17.md): `PLAN.md`'s section of M17, ExoPlayer for HDR and Dolby Vision. Archived.
* [`archive/PLAN_M18.md`](./archive/PLAN_M18.md): `PLAN.md`'s section of M18, playback performance on ExoPlayer and the shared Kotlin thread ripper. Archived (`M27.14`).
* [`archive/PLAN_M19.md`](./archive/PLAN_M19.md): `PLAN.md`'s section of M19, the fixes after M17. Archived.
* [`archive/PLAN_M20.md`](./archive/PLAN_M20.md) covers ExoPlayer on Phones and Tablets.
* [`archive/PLAN_M23.md`](./archive/PLAN_M23.md): `PLAN.md`'s section of M23, dead links and the Impeller check. Archived.
* [`archive/PLAN_M24.md`](./archive/PLAN_M24.md): `PLAN.md`'s section of M24, the docs brought up to date. Archived (`M27.14`).
* [`archive/PLAN_M25.md`](./archive/PLAN_M25.md): `PLAN.md`'s section of M25, upstream's `72422c23d`, Flutter `3.50.3`, and manual workflows. Archived.
* [`archive/PLAN_M26.md`](./archive/PLAN_M26.md): `PLAN.md`'s section of M26, post-detachment repo and license hygiene. Archived (`M27.14`).
* [`archive/PLAN_M27.md`](./archive/PLAN_M27.md) covers Fixes From the 2026-12-22 Review.
* [`archive/PLAN_M29.md`](./archive/PLAN_M29.md) covers TV D-pad Focus & Remote Polish.
* [`archive/PROGRESS_M1-M10.md`](./archive/PROGRESS_M1-M10.md): `PROGRESS.md`'s Phase 1–4 status tables, the Phase 2–4 logs, the metrics summary and the device log. Archived.
* [`archive/PROGRESS_PHASE5_MATRIX.md`](./archive/PROGRESS_PHASE5_MATRIX.md): `PROGRESS.md`'s completed Phase 5 status matrix (`M11`–`M19`). Archived (`M27.14`).
* [`archive/PROGRESS_M11-M13.md`](./archive/PROGRESS_M11-M13.md): `PROGRESS.md`'s entries for M11, M12 and M13. Archived.
* [`archive/PROGRESS_M14-M16.md`](./archive/PROGRESS_M14-M16.md): `PROGRESS.md`'s entries for M14, M15 and M16. Archived.
* [`archive/PROGRESS_M17.md`](./archive/PROGRESS_M17.md): `PROGRESS.md`'s entries for M17. Archived.
* [`archive/PROGRESS_M18.md`](./archive/PROGRESS_M18.md): `PROGRESS.md`'s entries for M18. Archived (`M27.14`).
* [`archive/PROGRESS_M19.md`](./archive/PROGRESS_M19.md): `PROGRESS.md`'s entries for M19. Archived.
* [`archive/PROGRESS_M20.md`](./archive/PROGRESS_M20.md) covers M20 status rows and dated entries.
* [`archive/PROGRESS_M23.md`](./archive/PROGRESS_M23.md): status rows (`M27.14`) and entries for M23. Archived.
* [`archive/PROGRESS_M24.md`](./archive/PROGRESS_M24.md): status rows and entries for M24. Archived (`M27.14`).
* [`archive/PROGRESS_M25.md`](./archive/PROGRESS_M25.md): status rows (`M27.14`) and entries for M25 (`M25.1`–`M25.5`). Archived.
* [`archive/PROGRESS_M26.md`](./archive/PROGRESS_M26.md): status rows and entries for M26. Archived (`M27.14`).
* [`archive/PROGRESS_M27.md`](./archive/PROGRESS_M27.md) covers M27 status rows and dated entries.
* [`archive/PROGRESS_M29.md`](./archive/PROGRESS_M29.md) covers M29 status rows and dated entries.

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
