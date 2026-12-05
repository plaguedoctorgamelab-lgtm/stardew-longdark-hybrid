# Ranger bake-off: results (4 Dec 2026, build 0.10.16)

**Decided 4 Dec 2026: the original (A) stays.** The F1 switch was removed in 0.10.17; these files are kept for reference.

Three versions of the ranger's walk sheet, side by side. Nothing in the game
changes: the ranger stays version A unless the F1 panel's **Ranger art**
switch picks B or C.

| Version | What it is | File |
| --- | --- | --- |
| A. Current | The game's ranger today (`art/final/ranger.png`, cut pixel for pixel from Art Request 03's `refresh_ranger.png`) | unchanged |
| B. Grid cleanup | The original ChatGPT walk sheet (`art/raw/ChatGPT Image Nov 15, 2026, 07_05_31 AM.png`) cleaned by the new grid-finding mode | `B/ranger.png` |
| C. Drawn by Claude | Drawn pixel by pixel at 16 by 32 from text grids | `C/ranger.png` |

## What to look at

- `compare.png`: A, B and C in three columns. Each shows the standing frame, the full sheet at game size and 4 times larger, and the forest scene (grass, a pine, the station) at midday and under the night tint (4 times larger and at game size).
- `walk.gif`: all three walking in all four directions, 4 times larger.
- `in_game/in_game_grid.png`: the real game at the station door, midday and night (with the lantern), as A, B and C through the debug switch. The full screenshots are next to it.
- `C/rounds/`: every round of C's drawing (8 times larger, beside a grass tile, and at night). `C/grids/`: every text grid, including all 16 frames in `C/grids/frames/`, ready for hand edits.

## Score table

0 = no trouble, 3 = the trouble stands out in play. Lower is better in every
column, so "readability" is scored as *hard to read at game size*.

| | Wobbly frames | Mush | Outline trouble | Wrong scale | Lost at night | Hard to read at game size | Colours used | Off-palette pixels | Stray pixels |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A | 1 | 2 | 1 | 1 | 1 | 1 | 15 | 0 | 30 |
| B | 2 | 1 | 1 | 3 | 1 | 1 | 10 | 0 | 0 (6 removed) |
| C | 0 | 0 | 0 | 0 | 1 | 1 | 12 | 0 | 8 (all the nose; see notes) |

Measured, not judged:

- **Wobble:** how far the hat's top moves within one walk row. A: 0 px. B: up to 3 px (side row), because ChatGPT's frames bob and differ in size. C: 0 px, since every frame is built from one standing frame.
- **Size:** every frame of all three is 16 by 32 with a clear background, and only palette colours (33 in `art/palette.json`).
- **Feet:** one row in every frame of each version. A stands on row 29; B and C stand on row 31. The debug switch lifts B and C 2 rows, so all three stand on the same spot in the game.
- **Width:** A and C are 14 pixels at the widest (the hat brim). B needed trimming: ChatGPT drew the ranger 18 to 23 of its own pixels wide, so up to 7 columns (the brim's ends) were cut to fit 16.

**The lab's opinion:** C is the cleanest and the only one that holds still and fits the frame. The cost is contrast: its light tan and khaki sit close to the dirt path's colour, so at game size A's dark outfit reads more sharply on paths. A darker trouser shade in C would fix that cheaply. B shows that the grid-finding cleanup clearly beats today's cleanup on mush. But this sheet was drawn too big for a 16 by 32 frame, so B suits art that ChatGPT draws at the right size.

## Version B: grid finding

`python tools/art_cleanup.py --mode grid [--only NAME] [--out DIR]`. The old
mode is still the default, and `--out` keeps grid-mode runs out of `art/final/`.

1. **Grid:** the pixel size along each axis is the spacing whose comb of lines catches the most colour changes, minus what its half-way points catch. That rules out grids of 2 pixels, while half-pixel grids lose ties to the larger size. The lines are then placed one by one on the strongest changes, each gap within 15% of that size, so the grid can stretch across the sheet.
2. **Colour:** the most common colour in the middle half of each grid cell, never an average.
3. **Snap** to the palette, **close one-pixel outline gaps**, **remove stray pixels** (specks of 1 to 3 pixels apart from the figure, and whiskers touching only one pixel), then stand the figure on the bottom middle of its frame.

Grid found per frame, in real pixels per game pixel (the whole sheet is 9.10 wide by 10.00 tall):

| Row | Frame 0 | Frame 1 | Frame 2 | Frame 3 |
| --- | --- | --- | --- | --- |
| Down | 9.05 x 10.1 | 9.05 x 10.2 | 9.05 x 10.1 | 9.15 x 10.2 |
| Right | 10.3 x 8.75 | 8.75 x 9.9 | 10.45 x 10.05 | 9.15 x 9.9 |
| Up | 9.55 x 9.3 | 9.1 x 9.35 | 8.8 x 9.3 | 9.15 x 9.4 |
| Left | 9.85 x 10.2 | 10.5 x 9.1 | 9.9 x 10.15 | 8.7 x 9.7 |

**Strays compared with today's cleanup:** today's shrink-and-snap of the same sheet leaves 8 stray pixels in its output and removes none, because it has no stray step. Grid mode removed 6 and leaves 0. It also closed 29 one-pixel outline gaps. (The game's A has 30 strays by the same count.) `B/cleanup_report.md` has every frame's numbers.

## Version C: drawn by Claude

- **First frame (down, standing):** passed the checklist in round 3 of 5, so the stop rule was not needed. Round 1 had a pith-helmet crown, a lime-green shirt light and two light edge pixels. Round 2 gave it a ranger-hat crown with a pinched top and an olive shirt. Round 3 added a gold badge.
- **Side and back:** drawn from the first frame, keeping the hat, rows, colours and legs. The side view took 2 rounds: in round 1 the arm's outline made stripes and the legs sat behind the head.
- **Walk:** frames are built by `build_c.py`, which changes only the legs and the swinging hand. The side walk took 2 rounds (the first stride was too wide). The front and back walks also took 2: a 1-pixel foot lift shuffled, so it became a 2-pixel lift plus an arm swing. The left row mirrors the right.
- **Colours:** a one-pixel outline in a dark shade of each part (dark brown for the hat, hair, trousers and boots; mid brown for skin; dark green for the shirt), 2 to 3 tones per material, light from the top left, and no black outline.
- **Stray count:** the 8 "strays" are the one-pixel nose on each side frame, which the whisker rule flags. They are drawn on purpose.

## Effort and what went wrong

By file times, from the first look to the in-game screenshots took about 20 minutes of machine time. Most of it was rendering and checking.

- **B (about 5 min):** the first two grid finders locked onto twice the real pixel size (17 to 20 px instead of about 9.5), because their scores favoured coarse grids. The fix was to penalise half-way points and place the lines by best chain. Even then, this sheet is too big to fit without trimming the hat.
- **C (about 8 min):** 3 rounds on the first frame, 2 on the side view, and 2 on each walk. Nothing failed the stop rule.
- **Comparison, GIF, switch and tests (about 7 min):** the Pillow install was refused, so all image work uses the repo's standard-library PNG code (`tools/pngio.py`) and a small GIF writer (`gifio.py`). No new software was installed and nothing cost money.

## Notes on the request

- **25 colours:** the palette in the repository has 33, the forest 25 plus bright accents approved on 15 Nov. All of them were allowed.
- **`raw_ranger_walk_01.png`:** no file has that name. The ChatGPT walk sheet is `art/raw/ChatGPT Image Nov 15, 2026, 07_05_31 AM.png` (the manifest's "ranger walk sheet"), and B uses that.
- **Today's cleanup:** it has no outline-fixing or stray-removal steps. Grid mode adds both, and they run only in grid mode.
- **The switch:** it swaps only the plain walk sheet. The hatless sheet (under a new hat), the wave and the clothes overlays stay A's, so compare in the starting clothes.

## Tests (`tests/test_ranger_bakeoff.gd`, all pass)

| Area | Result |
| --- | --- |
| Size | Every frame of B and C is exactly 16 by 32, with a clear background |
| Palette | Every pixel of B and C is a palette colour |
| Feet | Feet sit on one row in all 16 frames of B and of C |
| Safety | `art/raw/` and `art/final/` unchanged: all 4,100 files hashed before and after match |
| Default | The switch starts off, and the game's ranger is A; it swaps to C and back to A |

## Files

`build_c.py` (C's frames), `c_render.py` (grid to PNG, previews, checks),
`make_compare.py` (comparison, GIF, `measures.json`), `imgutil.py` and
`gifio.py` (standard-library helpers), `tests/support/screenshots_bakeoff.gd`
(the in-game shots). `work/` holds scratch views and today's cleanup of the
same sheet, for the stray comparison.

To remove after a winner is picked: the switch (`DebugPanel.debug_ranger_art`
and its row in `scripts/debug/debug_panel.gd`), `Art.overrides` in
`scripts/core/art.gd`, and `tests/test_ranger_bakeoff.gd`.
