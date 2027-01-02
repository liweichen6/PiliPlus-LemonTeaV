# The TV HUD's New Styles: Build Plan

Written 2026-12-25 for milestone `M28`; its tasks are in [`PLAN.md`](./PLAN.md). The user picked five of ten drawn styles on 2026-12-25: "Plan all five, put into a new milestone. As you suggested, start with A and the switching first. Probably need another setting in 应用主题 for HUD's color: use style's default, use theme color, choose from the list". On 2026-12-26 the user adopted the final Chinese display labels (`无界`, `监看`, `浮岛`, `质感`, `波普`, keeping `经典`; `播控样式`, `播控配色`, `跟随样式`, `跟随应用主题`, `自定义颜色`, `仅用于播放控制栏`) while keeping all internal IDs (`cinema`, `timeline`, `islands`, `dock`, `stickers`, `classic`) and storage keys unchanged.

Nothing here is built, and nothing was measured on the TV unless a line says so. What it says about today's code was read at `6576bcd7c`.

**The drawings** are the design session's and are kept outside the repository: they hold frames of other people's videos. A code such as `A04` names one of them. The coordinator tells each worker where they are.

## 1. In short

* Five looks for the TV player's HUD: **A 无界**, **C 监看**, **D 浮岛**, **B 质感**, **J 波普**, built in this order.
* `播控样式` in the `⋮` menu switches them, with a live preview. `播控配色` in 应用主题 picks the colours.
* What the HUD does stays exactly as it is: buttons, keys, holds, timers, `编辑按钮`, seeking. Only how it looks changes.
* The first task splits today's HUD into what it does and how it looks, with no visible change. Today's look becomes the first style, `经典`. It is the comparison on the same build. The user decides its future after the assessment in `M28.9`.
* Each style goes in only when it is no slower on `<physical-tv>` than `经典` in the same build (§7 says what that means).

## 2. What stays the same in every style

* **All of today's functions**: 24 pinnable entries in a video and 11 in a live room, the top-right group (17 entries at most, and `⋮`) in rows of 6, the bottom group in one row that scrolls sideways, `显示按钮文字`, `按钮在进度条上方`, separate lists for live rooms, the title up to 3 lines, `N人正在看` or the live room's line, greyed rows with a reason that still take focus, 点赞's hold for 三连, hold-Select for 3x.
  * 选集 is one entry but up to three buttons (上集, 下集, 选集), so a full top-right group can spill into a fourth row.
* **Upstream's own panels** that the HUD opens (弹幕设置, 弹幕列表, 字幕设置, 定时关闭, 更多选项 and so on) stay as they are: they are upstream's, and phones use them too.
* **What stays open behind a panel**: `⋮` and 编辑按钮 keep the HUD mounted with its timer paused, while hiding the resting HUD (`Opacity(0.0)`) so text never bleeds behind the menu or editor (`M28.3`). `播控样式` keeps it visible for live preview. A choice list, 播放信息 and upstream's panels hide the HUD first.
* **The thin bar with the HUD hidden**: unchanged, with the 高能进度条 curve and 空降助手's colours. It is upstream's.
  * **Hidden while the TV HUD or a TV panel is open (`M28.3`)**: upstream hides it only while `showControls` is on, which the TV never turns on. `pl_player/view/view.dart` now checks `plPlayerController.showControls.value || TvPlayerHud.hidesBottomBar` so the thin bar and its curve never peek under any style, menu, or TV dialog.
* **The first focus**: the time bar; in a live room, the first bottom button; with none, `⋮`.
* **No blur of the video** (`C28` in [`ARCHITECTURE.md`](./ARCHITECTURE.md)): the video is on a layer of its own.
* **Subtitles (`M28.3`)**: while the fullscreen HUD is open on a video with soft subtitles enabled (`vttSubtitlesIndex != 0`), `TvPlayerHud` temporarily raises `subtitlePaddingB` to at least `style.subtitleLiftPadding` (`236 px` for `无界`, raised from `190 px` after `<physical-tv>` check showed slight overlap with the title/scrim feather; `140 px` for `经典`; never lowering a higher user value) and restores it when closing the HUD, leaving fullscreen, or disposing.
* **The quick strip** in the split view (全屏, 播/暂, 醒目留言) and the seek banner in the middle with the HUD hidden: same place and size. They take the chosen colours only.

Two rules for the new styles that today's HUD doesn't follow:

* **Edges**: nothing to read in the outer 5 %: 48 px at the sides, 27 px at the top and bottom, in logical px. A panel's background may reach the edge. (Today's sides are 28 px.)
* **空降助手's colours** are drawn on the time bar itself. Today's HUD draws them 2 px under it. The category colours are upstream's.

## 3. How it is built

### 3.1 The split

**Where today's looks sit**: `tv_player_hud.dart` has the title and both groups, the time bar with the curve, the segments and the chapters, the buttons (点赞's is a widget of its own), the focused icon's name, the choice list, the quick strip and the seek banner. `tv_hud_menu.dart` has `⋮` and 编辑按钮. `tv_hud_actions.dart` and `tv_hud_exo.dart` say what is in the buttons and lists, and `tv_hud_groups.dart` keeps the saved groups. The five files are one Dart library: the last four are `part`s of the first.

`_TvPlayerHudState` keeps everything that acts: focus nodes, key handling, timers, holds, the virtual seek target, the action table, `TvHudGroups`. A style only draws. It gets values and ready-made focusable parts, and never sees a key.

| Part | What it is |
| :--- | :--- |
| `TvHudStyle` | One object per style: its name, its arrangement, its shapes and sizes, and the functions that draw a button, the time bar, the menu, a list row and a panel |
| `TvHudColors` | The colours a style draws with, already worked out from `播控配色` (§5) |
| `TvHudButtonLook` | What a button must show: icon, name, value, on, dimmed, focused, with or without words. It carries no callback |
| `TvHudBarLook` | Position, length, buffer, the curve, the chapters, 空降助手's parts, focused, seeking and the target |

* **Name and value apart**: A, C and D show `画质` and `4K · 2160P45` differently. Today an action has one `label` (`画质: 4K · 2160P45`). Give `TvHudAction` a `name` and a `value`, and keep every `label` as it reads today, so tests don't change. Not every label is `name: value`: `选集 (12)`, `醒目留言 (3)`, `点赞 (长按三连)`, and `画面: 自动` for the entry 画面比例. So an action also has to say how its two parts join. 编辑按钮 isn't touched by this: it takes its names from `TvHudActionId.titleFor`, not from `label`.
* **Two arrangements**, shared:
  1. *All at the bottom*: title and icons, bar, buttons. Used by A, B, C and D.
  2. *Title and icons at the top, bar and buttons at the bottom*, as today. Used by J and `经典`.
* **Menus** use one column per group (A, C, J), one row of round icons per group (D) or a scrolling list at the right (B and `经典`). A live room has four groups because 互动 is empty.
  * **A video can have more entries than the drawings.** They have 22, with 6 in 播放. By the code a video can have 27, with 11 in 播放: parts or a 合集 add 上集 and 下集, and 翻译, 章节 and 空降助手 show where the video has them. `播控样式` makes it 28. At 50 px a row and more, 11 rows don't fit on a screen of 540 px. Not drawn: settle it in `M28.2` (the group goes on in a second column, or the column scrolls) and show the user.
* **Files**: `lib/tv/tv_hud_style.dart` (the classes above), `lib/tv/tv_hud_widgets.dart` (the shared parts, moved out of `tv_player_hud.dart`; this was the second item of `M27.15`), and one file per style: `tv_hud_style_cinema.dart`, `_timeline`, `_islands`, `_dock`, `_stickers`, `_classic`. All are fork-only, and `part`s like today's, so they can use the HUD's private classes. `播控配色`'s tile can't be only a `part`: `color_select.dart` has to import it, so it is a library of its own, or a public class of the HUD's.
* **The keys tests use stay** (`TvPlayerHud.titleKey`, `optionListKey`, `TvHudAction.keyOf` and so on), so today's 157 HUD tests run against every arrangement.

### 3.2 One highlight, not two

Today a focused button has its own highlight and the app's yellow ring (`_TvFocusRingPainter`). In the new styles the ring is off for the HUD's own controls: a marker widget around the HUD and its panels tells `tv_navigation.dart` that these controls show their own focus. `⋮`, 编辑按钮 and the choice lists are routes of their own, so each needs the marker too. Upstream's panels keep the ring.

**Don't paint the ring, but keep its place.** `tv_navigation.dart` uses the ring's rect (`_rectNotifier`) for more than drawing:

* **The cheap per-frame check** (`_onFrame`) takes its short way for a control that has a ring, and since `M27.12` for one that fills the screen. A control without a ring for any other reason is checked in full on every frame, so an open HUD would cost more than today.
* **Focus recovery** starts from it: when the focused control goes away, the next one is looked for near the ring's last place.
* **The probe that times D-pad steps** (`tool/tv_m13/logging.patch`) counts a step only when the ring's rect moves. Without one, §7's step times can't be read.

If the rect stays and only the painter draws nothing, all three work as they do now. That is from reading the code, not tried. Whichever way it is built, a test shows that the short way is still taken.

### 3.3 The rebuild on every seek step

`M27.4` found that each seek step rebuilds the whole open HUD to change one line of text. The split fixes that half: the target is a value that only the bar and the seek display listen to. The other half of `M27.4`, fewer real seeks, stays there. The two must not be open at the same time.

Today's seek banner shows in the middle with the HUD open too. In the new styles the seek display takes its place there, and like the banner it goes 1.4 s after the last step. A remote's fast-forward and rewind keys also seek while a button has the focus. That state isn't drawn.

### 3.4 Motion

| What | How | Time |
| :--- | :--- | :--- |
| HUD opens | fades in and slides 12 px from its edge (today it is there at once) | 150 ms |
| HUD hides | gone at once, as today | 0 |
| Focus moves | colour and size change in place; nothing slides across the row | 120 ms, as today |
| Menu or list opens | fades in | 120 ms |
| Seeking starts or ends | the seek display fades in; the buttons dim | 120 ms |

No shadows with a blur, no layer that fades over the whole screen on each frame, no animation that repeats. If a style misses its gate, its motion goes first.

## 4. The five styles

Sizes are in logical px: half of what the drawings show. Font sizes are what goes into the code, before the TV's default text scale of 1.2. The exact numbers are in each drawing's own source, which is kept with the drawings (halve the px; divide font sizes by 2.4). The colours below are the style's own, for `跟随样式`.

### A 无界 (first)

| Part | Look |
| :--- | :--- |
| Backdrop | One fade from the bottom, `210 px` min height (`170 px` live), `48 px` top feather padding (`min(48, 0.09 × height)`), `#04060A` at 80 % → 66 % → 40 % → 0 % (`stops: [0.0, 0.45, 0.75, 1.0]`); taller with a second title line or more rows of icons. Updated in `M28.3` from the initial `320 px` / 97 % scrim so more of the picture breathes |
| Title | 24, bold, white; the part's name under it, 15, in the accent |
| Buttons | No box. 42 px high; name in white at 72 %, value white and bold, 15.5 |
| Focus | One solid white pill, 42 px high, text `#0B0D12` |
| On | A short line under the icon in the accent `#AFC6FF` |
| Bar | 3 px, 8 px while focused, with a white 20 px knob; the curve meets the top of the track |
| Seeking | A white pill over the target: time 26.5, `+30 秒`, the chapter's name under the bar; title hidden, buttons at half strength |
| Menu | Five columns on a fade covering the lower 480 px (`A04`, `#04060A` at 92 % → 86 % → 45 % → 0 %); resting HUD hidden behind it via `Opacity(0.0)` (`M28.3`) |
| Choice list | Bottom grid on the menu fade (§4.1). 播放信息 stays on the right with 12 rows on one screen |
| 编辑按钮 | Full screen, almost black; a carried button is the white pill, 12 % larger; resting HUD hidden behind it via `Opacity(0.0)` (`M28.3`) |

### C 监看 (second)

| Part | Look |
| :--- | :--- |
| Panel | Edge to edge, 182 px high, solid `#0D1017`; its top edge is the curve, 60 px tall. Without a curve (off, no data, live rooms) the edge is a 2 px line in the accent |
| Buttons | Equal cells 58 px high on `#1C2230`, with 7 px corners and 6 px gaps; name 12.5 over value 17.5 bold |
| Focus | The cell filled with `#FFD166`, text `#1A1403`; no change in size |
| On | The icon in the accent |
| Seeking | A yellow flag on the bar with the time, 22.5; chapter names under the bar. `M28.8` adds the seek-preview thumbnail flush above the `216 px` flag (controlled by `缩略图预览`, `SettingBoxKey.showSeekPreview`, across all six styles and hidden-HUD seek) |
| Menu | Five columns of cells, 53 px each, 437 px high in all |
| Choice list | Three columns of cells; a row that can't play spans all three |
| 按钮在进度条上方 | The curve is about half as tall |

### D 浮岛 (third)

| Part | Look |
| :--- | :--- |
| Layout | One floating control pill below the title and full-width timeline (`D1`, §4.1) |
| Buttons | Icons in 52 px circles; the caption at the left of the row shows the focused one's name and value |
| Focus | A 70 px circle in the accent `#AFC6FF`, icon `#122D5F`, with a 4 px dark edge |
| 显示按钮文字 | With it on, the caption stays; the other names don't fit. The editor says so in its hint |
| Seeking | Time 30, with the circle on the bar |
| Menu | Rows of round icons with names, one row per group, caption at the top |
| Choice list | Rows with a small circle; the focused one 50 px and its text larger |

### B 质感 (fourth)

| Part | Look |
| :--- | :--- |
| Card | Solid `#191C26`, 48 px from the sides, 27 px from the bottom, corners 24 px |
| Buttons | Material 3's connected buttons, 42 px high on `#343A4B`, corners 7 px, the row's ends round, 3 px between |
| Focus | A full pill in the accent `#AFC6FF`, text `#122D5F`, fixed slot width |
| On | `#2F4578` with `#DAE2FF` |
| Seeking | The bar glows in the accent on focus. Only seeking replaces the title with the 43 px target time. |
| Menu | A card at the right, 350 px wide, that scrolls; grouped rows of 41 px |
| Choice list | The same card, 450 px wide |

### J 波普 (fifth)

| Part | Look |
| :--- | :--- |
| Stickers | Cream `#DDD6C4`, text and 3 px outline `#10131C`, a hard 4 px edge below (no blur), corners 14 to 16 px |
| Focus | Pink `#FF86A8`, 14 % larger, turned 2° |
| On | Blue `#8FB0FF` |
| Bar | 16 px including the ink outline. 高能进度条 touches the outline. The played fill, curve, round play marker and bubble use pink or the selected accent. Buffering lightens the unplayed track. Segment colours occupy the bottom 2 px inside the outline. |
| Seeking | A pink speech bubble with the time, 42 |
| Menu | A dark sheet `#262C40`; five columns in five colours: `#8FB0FF`, `#FFD166`, `#8FE0B4`, `#CDB4FF`, `#DDD6C4` |
| 按钮在进度条上方 | While seeking, the buttons hide: the bubble needs the room |
| Turned text | Only the focused sticker and seek bubble tilt. The title stays level. |

### Bar focused before seeking

The HUD opens like this, so it is the state seen most. The user reviewed this state on 2026-12-31. The bar looks as it does while seeking, but the title stays, the buttons keep full strength, and there is no big time. Show the user this state on the TV.

### 4.1 Revisit for A 无界 and before building C, B, D, J (saved 2026-12-27)

* The user reviewed the updated concepts on 2026-12-31 and confirmed the order **无界 → 监看 → 浮岛 (`D1`) → 质感 → 波普**.
* **`A 无界` option dialogs (`M28.11`)** use the bottom fade from 更多. 倍速 fits up to eight pills per row. 画质 fits four choices across and gives decoder explanations a full row. 选集 and other lists use up to three columns. 切换路线 keeps each group heading above its choices and shows the host on a second line. The grid opens on the current choice. Larger type reduces the column count. The user approved scrolling as long as the D-pad can reach every choice.
* **`C 监看`**: keep opaque `#0D1017` deck + fixed-size cells; borrow a compact 1-line live tech readout from unchosen `H 取景器` (e.g., `HEVC · 4K · 59.9fps · DV · 192K` beside the timecode).
* **`B 质感`**: keep glowing seek pill (`B02`) and right-docked `⋮` card (`B03`, ~68% video visible); replace 1.5× focus width expansion with fixed button widths + corner-radius (`7 px → full pill`) and color morphing (true Material 3 Expressive, zero row relayout on 32-bit MediaTek).
* **`D 浮岛`** uses the user's `D1` choice from 2026-12-31. Draw the title and full-width timeline directly over the picture above a single floating control pill. Give every circular icon a fixed `70 px` slot and use `Transform.scale` to change focus immediately. The 2027-01-01 TV run prompted removal of the 120 ms animation. The user approved this layout on 2027-01-01 and asked for the connected 高能进度条 and theme palette across styles.
* **`J 波普`**: soften cream paper fill ~10–15% (e.g., `#DDD6C4` instead of `#F3EEDF`) to tame dark-room HDR/DV glare; keep multi-line titles at `0°` for crisp Chinese legibility and reserve `2°` tilt strictly for the focused sticker and pink seek speech bubble.

## 5. `播控配色`

* **Where**: 选择应用主题 (the page 应用主题 opens), right under the app's own colours, on the TV only. One hook in `lib/pages/setting/pages/color_select.dart`, which the fork hasn't changed so far (an import and one line); the tile itself is in `lib/tv/` and shows nothing off the TV.
* **How**: OK opens three choices, in the dialog that 主题模式 uses (`SelectDialog`). `自定义颜色` then shows the app's colours under the tile (19 and 自定义, captioned `仅用于播放控制栏`), with a small drawing of the current style in the chosen colour. The page's own list is private to it and sets the app's colour, so the tile builds its own from the same pieces: `colorThemeTypes`, `ColorPalette`, `SlideColorPicker` and `asColorSchemeSeed`.

| Choice | Colours |
| :--- | :--- |
| `跟随样式` (the default, unless the user says otherwise) | The style's own, as in §4, whatever the app's theme is. `经典`'s own is today's: the page theme's `primary` |
| `跟随应用主题` | The app's dark scheme, also when the app is in 浅色 (`ThemeUtils.darkTheme`, which is always there, and has 动态取色's colours when that is on): `primary` for the accent, `onPrimary` for text on it, `primaryContainer` for "on", the surface colours for panels |
| `自定义颜色` | The same, from a scheme made from the picked colour with the app's 调色板风格 |

With the last two, each style keeps what makes it itself:

* **A** keeps the white focus; the bar, the curve and the "on" marks follow.
* **C** uses the accent on the focused cell, curve, played bar and active icons. The focused text uses the scheme’s foreground for that accent. A white marker outlined in dark ink shows focus on the bar.
* **D** and **B** follow entirely, panels too.
* **J**: the focus, the "on" state and the bar follow; the menu's five group colours don't.

**Readable**: with the app's own code, text on the accent has a contrast of at least 7.6 : 1 in all 19 colours and all 21 palette styles (worked out 2026-12-25, and again the same day by the worker who put this doc in). A test keeps that. 自定义 goes through the same code. Three things that figure leaves out:

* **纯黑主题** darkens the app's dark scheme, so with `跟随应用主题` the lowest is 6.6 : 1, and panels are black.
* **动态取色** takes its colours from the system, which no test can list.
* **Text on the "on" colour** (`onPrimaryContainer` on `primaryContainer`, as B has it) goes down to 4.5 : 1, with 灰色 in the palette style `fidelity`.

**Cost**: the scheme is worked out when the choice changes, or 调色板风格, and kept, not on each opening. `跟随应用主题` has nothing to work out.

## 6. `播控样式`

* An entry in `⋮` under 其他, for videos and live rooms, which can be pinned like the others.
* It opens a strip over the HUD with a small drawing of each style. ◀ ▶ redraws the HUD under it in that style at once; OK keeps it; Back puts the old one back. The video isn't touched. The HUD's 5 s timer waits, as it does for `⋮`. What opens over the HUD today darkens it a little (`_showOverHud`'s barrier): the strip must not, or the preview's colours are wrong.
* The strip sits 93 px from the top, so it clears a one-line title in D and J and the panel in A, B and C. A longer title or 3 rows of icons is partly covered while it is open.
* **Saved** in the settings box beside the button groups: the style, the colour mode and the picked colour. An unknown value falls back to 无界 and `跟随样式`. Read when the HUD opens, as the groups are.
* One choice for videos and live rooms.

## 7. The gate on the TV

Measured for each style against `经典`, in the same build, by switching `播控样式`. That entry comes only with `M28.3`, so for A's gate in `M28.2` a dev build needs another way to change the style. The runs are `M18.1`'s `F4` and `F8`: the HUD open and D-pad steps, with heavy 弹幕, at 1080p and at 4K 杜比视界, the second through `tool/tv_m17/run.sh`'s guard. The step times come from a dev build with `tool/tv_m13/logging.patch`, read with `tool/tv_m13/steps.py` (§3.2 says what it needs of the ring).

* **What today's HUD costs** (`M18.1`, 2026-12-11, before later speedups): at 1080p the app drew 40.9 fps with it open and 43.8 with it hidden; no video frame was dropped in either. With it hidden, `M18.7` got 59.4 fps on 2026-12-21. With it open, nobody has measured since.
* **Three runs of each, in turn** (`经典`, new, `经典`, new …): two identical 4K runs gave 29.0 and 33.6 fps that day, so one run proves nothing. (On `M18.7`'s build they gave 58.3 and 58.2.)
* **Passes when**, by the median: the app's fps is at most 2 lower; a D-pad step's p90 is at most 10 % longer; no more dropped video frames; no `Skipped frames` burst when the HUD, the menu or a list opens.
* **By the user's eye**, on the TV: text from the sofa, the focus on a bright and on a dark picture, HDR and 杜比视界 included.
* The bar is a proposal; the gate is the user's.

`<vm-tv>` shows whether it looks right, never whether it is quick.

## 8. Tests

* Today's HUD tests run once per arrangement, so every key path is checked in both.
* **For every style**: the bar has the first focus; each button is reached by the D-pad with 2, 5 and 24 buttons; `⋮` reaches all entries, with 11 in 播放 too; a greyed row takes focus and explains; nothing overflows at text scales 1.0 to 1.6, with a 3-line title and 17 icons; no text sits in the outer 5 %.
* **Switching**: the preview changes the look and nothing else, Back restores, a saved unknown name falls back, and the button groups are the same before and after.
* **Colours**: the three modes, 浅色 included; the contrast test; C's focus turning white.
* **One highlight**: no ring is drawn on the HUD's controls, the per-frame check still takes its short way, and focus still recovers near a control that went away.

## 9. Size

In shares of one week's Claude limit, from recent player tasks (about 8 % each, review and device check included). Estimates.

| Task | Share |
| :--- | :--- |
| `M28.1` The split, no visible change | 8–10 % |
| `M28.2` A 无界 | 16–20 % |
| `M28.3` `播控样式` and `播控配色` | 9–11 % |
| `M28.4` C 监看 | 12–16 % |
| `M28.5` D 浮岛 | 16–20 % |
| `M28.6` B 质感 | 10–14 % |
| `M28.7` J 波普 | 12–16 % |
| `M28.8` Seek-preview thumbnail across all styles + `缩略图预览` toggle | `✅ Done` 2027-01-02 (`SettingBoxKey.showSeekPreview`, 2-sheet LRU, `240 px` cell width cap) |
| `M28.13` Aesthetic pass across the five new styles + picker + `M28.8` Low follow-ups | `✅ Done` 2027-01-02 (`无界`, `监看`, `浮岛`, `质感`, `波普`, picker rim/mini-drawings verified on `<physical-tv>`; `经典` untouched pending `M28.9`) |
| `M28.9` Assess `经典`, check all styles and update docs | 5–6 % |
| **Original estimates excluding `M28.8`, `M28.11`, `M28.10` and `M28.13`** | **about 90–115 %** |

The first stop is after `M28.3`, at about 33–41 %: A, the switching and the colours, ready for a release.

## 10. What could go wrong

* **A's fade is a large see-through layer.** Today's HUD has two smaller ones, so it should be close, but it is the first thing to measure. If it is slow: a lower fade, then a solid strip.
* **The five-column menu builds every entry in one frame**: 22 as drawn, up to 28. Today's list builds them all too. If the opening stutters: the first frame draws the columns, the next one the values.
* **B, D and J change the focused button's size**, so the row around it is laid out again on each step. Today's buttons keep their size on purpose (`_pillPadding`), and an icon's name is drawn over the row for the same reason. For these three it is the first thing to measure.
* **D's names**: `显示按钮文字` can't show all names there. The user knows this from the drawings.
* **Long values** (`1080P 高码率 · 1080P60`, a long 切换路线 host) must end in `…` inside their cell.
* **选集 can have hundreds of rows**: every style's list keeps today's lazy list with known row heights and group headers.
* **Other open tasks on the same files**: `M27.4`, `M27.10` and `M27.15`. None of them may be open at the same time as an `M28` task.
