# Strange Ranger: UI style guide

From the lab, 17 December 2026. **This is a plan. Nothing in the game changes yet.**

- It extends [the cozy UI plan](cozy_ui_plan.md) (agreed 24 Nov). That plan stays the plan of record for how the sheets are laid out. This guide adds the rules for how every screen *looks and reads*, and lists where the built screens have drifted from that plan.
- **When it's built:** the look rules (fonts, frames, plaques, the HUD) wait for ROADMAP Phase 7.2, as the 14 Dec order says. The screen rules are checked by T12 once O6 lands. Only two things here belong to the design lock now: the morning note's content and the talk-choice question. Both are marked **(lock)**.
- **Code owners** (CLAUDE.md systems map, UI screens): `scripts/ui/kit_style.gd` (the kit), `scripts/ui/sheet.gd` (the sheets), `shop_sheet.gd`, `hud.gd`, and `_tell_morning()` in `game_session.gd` for the morning. No new system is needed.

## Where it comes from

Mark sent two pictures on 17 Dec as examples of clean, pleasing, cozy UI. Copies are in `docs/ui/refs/`:

- `ref_morning_card.jpg`: a "Day 40 dawns" card. A list of overnight events, one small icon card each, then the coin total and one big green **Start the day** button. The frame has vines and flowers, with a pig in the corner.
- `ref_farm_shop.png`: a farm shop. The shopkeeper is drawn large behind the counter, with a name tab and her own speech box. Goods sit as pictures on little wooden shelves, with category tabs as icons down the side. The money is on one plaque in the corner, and there's a clear red close box.

## What they teach

1. **One main thing per screen.** Each screen has one list, one total and one action, and nothing competes with them.
2. **The picture comes first, and words are few.** Every line starts with an icon. In the shop the goods have no words at all until you pick one.
3. **People are part of the screen.** The keeper is large and talks to you. The shop is a place, not a menu.
4. **Decoration stays on the edge.** Vines, flowers, the pig, the sun crest and the lantern sit on the frame. The paper in the middle stays clean.
5. **Every panel is built the same way.** Wood frame, cream paper, title on a hanging plank, money on one plaque. The style never changes from panel to panel.
6. **It's calm.** Lots of empty paper, one body text size, and a small warm palette.
7. **A warning from the morning card itself:** it shows "...went home: you didn't have $2,060" four times in a row. Repeated lines must be grouped.

## Where we are (0.11.3)

Checked against screenshots from 0.10.17 to 0.10.21 and against the code:

| Screen | What drifts |
|---|---|
| Grocery and other shop sheets | The title runs into the clipboard's clip. Long names are cut off ("Ham and cheese sandwi…", "Soup of the day: Chick…"). Every card repeats a coin badge. The detail side is mostly empty, and the Buy stamp is small in a corner. **The keeper's portrait is missing from the clip**, which the cozy plan (§7) promised: the clip shows a hammer instead. |
| Talk box (Bev) | Eight brown buttons that all look alike. The favor questions differ only by their green text. The buttons are flat boxes, not Mark's plank art. |
| HUD | Five styles at once: a white job note, a round portrait, the wood clock sign, a green money bar, and bare W/E bars. |
| Waking up | An ordinary morning is one line over the item bar. A busy one is a plain text note (`_tell_morning`): sentences, no icons, and nothing grouped. |
| Text | The Godot default font (not a pixel font) in **8 sizes**: 5, 6, 7, 8, 10, 11, 12 and 16 px across `scripts/ui`. |

What's already right, and stays: the wood frame and cream paper, Mark's pixel icons, the clipboard and its sheets, the portraits in the talk box, and the area-sign plank.

## The rules

### A. The kit (one look, everywhere)

1. **Four parts only:** the **wood frame**, the **cream paper**, the **plank sign** (titles and the clock, in the area-sign lettering) and the **plaque** (a number with an icon: money, the date, counts). Every screen and HUD piece is built from these. Nothing else draws its own box.
2. **Money lives on one plaque in one spot** (top right, under the clock), the same on every screen and the HUD. A sheet that needs money shows that same plaque. It doesn't draw its own "you have 300" chip.
3. **Titles hang on a plank above the paper**, clear of the clip, and are never cut off.
4. **One close box,** in the same corner on every sheet, alongside Esc.

### B. Type

5. **One pixel font, two sizes:** body, and title (twice the body size, used only on plank signs). Count badges and key caps use the body size. *(Phase 7.2. The fonts are chosen by the lab and shown to Mark for approval, as the visual brief's question 6 already says.)*
6. **No cut text.** A name that doesn't fit wraps to a second line. It never ends in "…" and never runs into the frame.
7. **Dark ink on paper, light lettering on wood.** No coloured text for meaning. Meaning is carried by a tag or an icon (rule 12).

### C. Layout and words

8. **One main thing per screen:** one list, one chosen item, one main action. The main action is the biggest button on the screen, in green, in the same place on every sheet (the foot of the detail).
9. **Icon first.** Every line, card and fact starts with its picture. A fact is an icon plus a number (cozy plan rule 3). Sentences are only for voices: people, notes, letters.
10. **Goods are a picture grid** (24×24 tiles on shelf rows) in the list column, not word cards. The name, price and facts show only for the chosen item, in the detail. *(This changes cozy plan §7, which gave shops the Make layout. See question 2.)*
11. **Group repeats.** Two or more lines of the same kind become one line with a count: "4 helpers went home until you can pay them", "3 orders arrived".
12. **Important stands out by shape, not colour:** a "!" sign, a paper tag or a ribbon, as the Townsfolk Talk Spec's signs already do in the world.
13. **Leave paper empty.** A detail side that has little to show gets a bigger picture and the keeper's line, not stretched-out chips.

### D. People

14. **A screen that belongs to someone shows them.** Shops show the keeper's portrait in the clip's place (cozy plan §7, still to build), with a name tab and one short line from them in their voice ("Fresh bread till noon"). The line comes from data the keeper already has, so no new talk system is needed.
15. **Name tabs:** a small plank tab above the speech box, the same in the talk box and on shop sheets.

### E. Decoration

16. **Decoration only on the frame and the corners:** pine sprigs, ferns or a lantern, matched to the season or the place. Never inside the paper, and never over text.
17. **The strange stays at night and around magic** (visual brief, decision 3). A frame may show a hint of it at night, never by day.

### F. The morning **(lock)**

18. **A busy morning opens the Morning note:** a dawn plank with the day's name ("Tuesday, Spring 12"), then one row per event (icon, then one short sentence, grouped by rule 11), the money plaque, and one big **Start the day** button. A quiet morning with one line stays one line over the item bar, as now, so an ordinary day needs no key press.
19. **Order of the rows:** the ranger first (sleep, how they feel), then people (letters, visits), then the park (visitors, staff, orders, crews), then the land (garden, weather, wildlife). This matches the order `_on_day_started` already collects them in.
20. **Each morning line carries a kind** (sleep, letter, staff, order, garden, skill and so on), and the kind picks the icon. Lines become `{kind, text}` in `wellbeing.morning_lines` and `park.morning_lines` instead of bare strings. The text stays in `data/content/text`.

## Screen by screen

| Screen | Change |
|---|---|
| Shops | Goods grid on shelves (rule 10). Keeper in the clip with a name tab and a line (14, 15). Title on a plank clear of the clip (3). Money from the one plaque (2). A big green Buy stamp (8). |
| Talk box | Portrait and box stay. The choice buttons use the plank art. Favor choices get the "!" tag (12). "Never mind" becomes the close box (4). How many choices show at once is Mark's call (question 3). |
| HUD | Clock sign, money plaque and the job note in the one kit (1, 2). The portrait gets a wood ring. The W/E bars move onto a small plank with their icons. |
| Morning | The Morning note (18–20). |
| Key-cap foot | Stays, drawn with the same plank caps on every sheet. |
| Jobs, Pack, Map, Town, Make, Log | Already on the sheet base. They take the font, title, plaque and close-box rules only. |

## Art needed (one closing request in Phase 7.2)

- A plank title sign with an optional crest, and a plank name tab
- The money plaque and a small number plaque
- A close box
- A big green action button: normal, hover and pressed
- A shelf row for the goods grid
- Four sets of corner sprigs, one per season, plus a night variant
- About 16 morning icons: bed, letter, staff, crate, sapling, cloud, paw, star (skill), coin, cabin, wrench (crew), book, gate, tent, bell, eye (strange)

## Questions, with suggested answers

1. **Should the Morning note be in the design lock?** *Suggested: yes.* What the morning tells you is design, and a busy morning today is a wall of sentences. Only its look waits for Phase 7.
2. **Goods as a picture grid, changing cozy plan §7?** *Suggested: yes, for shops only.* Make keeps word cards, because recipes need their names to be found.
3. **Talk choices: show at most 4 at once, with "More…" for the rest?** *Suggested: ask Mark.* Talk changes only through Mark's spec (Town Talk Spec), so the lab won't change this on its own. Bev's box shows 8 today.
4. **The money plaque top right, under the clock?** *Suggested: yes.* That's where the gold bar is now, so nothing moves far.
5. **One pixel font, or a pixel font plus a hand-lettered title face?** *Suggested: one pixel font in two sizes.* Titles get their character from the plank art, not a second font. The lab shows Mark two candidates in 7.2.

## Acceptance

- WHEN any screen or sheet is open, its frames MUST come from KitStyle's four parts (frame, paper, plank, plaque), with no StyleBoxFlat made outside `kit_style.gd`. → `tests/ui/test_kit_rules.gd` (new, with 7.2)
- Every Label in `scripts/ui` MUST use one of the two font sizes. → `tests/ui/test_kit_rules.gd`
- WHEN any screen is open at any supported text size, no Label's text MUST be wider than its box, and no title MUST overlap the clip. → T12 clipping check
- WHEN a sheet shows money, it MUST be the shared money plaque, at the same position as on the HUD. → T12
- Every sheet MUST close by its close box and by Esc, and `menu_open()` MUST be false afterwards. → T12
- WHEN a shop sheet opens, the keeper's portrait and name tab MUST show, and the keeper's line MUST come from content data. → `tests/town/test_shop_sheet.gd` + T4 line check
- WHEN a morning has two or more lines, the Morning note MUST open, and IF two lines share a kind, THEN they MUST show as one grouped row with a count. → T8 year sim (morning check)
- WHEN a morning has exactly one line, it MUST show over the item bar and MUST NOT open the note. → T8
- Every morning line MUST carry a kind that has an icon. → `check_data.py` (text kinds) + T8
- The screens MUST read as calm and cozy, with the decoration on the edges only. → play test, and the T13 screenshot set approved by Mark
