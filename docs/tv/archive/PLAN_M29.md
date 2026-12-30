# Plan archive: Milestone M29

`M30.8` moved this section from [the Phase 6 plan](../PLAN.md) on 2026-12-29. See the [status rows and log](./PROGRESS_M29.md).

### Milestone M29: TV D-pad Focus & Remote Polish
* **Goal**: fix four small TV D-pad focus and remote-key rough edges promoted from Not Scheduled on 2026-12-28, keeping changes inside `lib/tv/`.
* **Status** (2026-12-28): ✅ Done (`M29.1` verified on `<physical-tv>`, PR #232).
* **Tasks**:
  * **Task M29.1 (`✅ Done`, 2026-12-28) — TV D-pad Focus & Held Media-Key Polish**:
    1. Expand/collapse a video's `简介` with Select on the title (`UgcIntroPanel`, making video tags reachable by remote; `M27.2`).
    2. Make the `AI总结` icon reachable by D-pad when `启用AI总结` is on (`M27.12`).
    3. Step Right/Left into comment card buttons (`回复`/`点赞`/`点踩`) before `发表评论` on `动态`, `专栏`, `音乐`, `比赛详情`, and `查看评论` (`M27.12`).
    4. Suppress held media-key repeats (`Play/Pause`, `Play`, `Pause`, `Next`, `Previous`) while `⋮` menu or a dialog is over the player (`M27.3`).
    **Files**: `lib/tv/tv_focus_scorer.dart`, `lib/tv/tv_navigation.dart`, `test/tv_navigation_test.dart`, `test/tv_paths_test.dart`, `test/tv_player_hud_test.dart`.
    **Result (2026-12-28)**: all four items implemented in `lib/tv/` (no upstream edits) and verified on `<physical-tv>` across two runs (PR #232). Run 1 (`13becc9b1`) passed items 1, 2, 3a (video comments), and 4, and caught item 3b on `动态详情` where top-right `页面比例调节` beat a comment card's own buttons. Fixed in `dcd1cbd39` (`leavingVerticalList` rule + regression test), and Run 2 passed on `<physical-tv>` including `动态详情` and video comments regression.
    **Done when**: widget/unit tests cover all four items and `<physical-tv>` verifies them cleanly. **Device check**: `<physical-tv>`.
