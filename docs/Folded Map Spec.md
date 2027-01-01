# The folded map (P1, after the Strange Addition)

**Approved by Mark, 1 January 2027, with three small changes, which are in the text below. Nothing is built yet.** It comes from his brief (`docs/Folded Map Brief.md`), the sample he approved (`docs/Folded Map Sample.md`) and his twelve changes of 1 January, which are all below.

- **Pillars:** A big park you open by exploring it; Weird, cozy and unexplained.
- **Estimate:** 7 lab days (Mark: fine). The lab stops and asks at 8.
- **When:** after the beginner playthrough's fixes and the Strange Addition.
- **Speed is built first.** If the map can't open at once, the lab stops and tells Mark before drawing the rest.
- **Saves:** nothing new is saved. Every game since 0.11.57 opens with the new map.

## 1. What you see

### The screen

- The paper fills nearly the whole screen, lying on a **dark wooden tabletop** made from plank art the game already has. No clipboard, no clip, no tree strip.
- **One dark band** with the park's name on the left. On the right, the region's name and its stage: blank, sketched or complete. At the widest view it says "The whole park".
- The tabs sit above the paper. The job card, clock and portrait are hidden while the map is open.
- **Trail travel** is a small folded card over the map, only when it can be used.
- **The legend** folds away to a tab, and stays as you left it until you quit. It shows trails as the map does: dashed in pencil, solid in color.
- **A small compass** in a corner, the one Mark drew.

### Three views, on the mouse wheel

| View | What it shows |
|---|---|
| The whole park | All of it at once: region names and emblems, the station, Humdrum, main trails, the railway, your hat and the job you follow |
| The region | **The map opens here,** centered on the region you're in, which fills the paper. Adds places and their names, every trail, and rumor circles |
| Close up | Adds the other jobs, signs and cairns, old names, and your own footprints |

You move around with the walking keys, as now. Opened from a job or after a survey, the map centers on that spot instead.

### A region's three stages

| Stage | When | Look |
|---|---|---|
| Blank | until its second mapped place | Cream paper, a faint survey grid, fold lines and the region's border. Whatever you've surveyed is there in pencil |
| Sketched | from its second mapped place | The same, in name. More pencil comes as you survey |
| Complete | at the number below | The whole region fills with soft color, and stays that way |

| Region | Places counted | Complete at |
|---|---|---|
| Lantern Meadows | 9 | 7 |
| Hollowpine Woods | 5 | 4 |
| Northern Line | 5 | 4 |
| Skull Lake North | 13 | 10 |
| Skull Lake South | 8 | 6 |
| River and Swamp | 8 | 6 |

**A closed region** is the same paper, hatched in pencil about half as strongly as in the sample.

### The land

- **Forest:** overlapping clumps with a few clearings, much denser up close, so Lantern Meadows feels as wooded as the whole-park picture did.
- **Color:** about six soft colors. Each area has a little shading and an uneven edge, so meadow and rock don't look like flat shapes.
- **Trails:** smooth lines, with no breaks unless the trail really stops there.
- **Railway:** smooth, steady curves, never wobbly.
- **Rivers and borders:** drawn with a small hand wobble. Square corners between regions are rounded in the drawing only; the real borders don't move.

### Names and marks

- A name sits **right beside its own icon.** It never covers an icon, a border or another name, and never crosses a trail, river or railway if there's any free space beside its icon. The Trout Pool and The Hum Stones are the two to check by eye.
- **Your hat never covers a place.** If you're standing at one, it sits beside the icon.
- **The flag** for the job you follow always shows, and it's always red, whatever kind of job it is. It's the only flag on the map: the two ends of a trail still to dig are small stakes with dashes between.
- **A place with no icon** gets one of five general marks: a hut, a lookout, a crossing, water or a clearing.
- **A place someone told you about** keeps its rough circle, in pencil.
- **Signs and cairns** are tiny, and never on top of a place.

### Keeping secrets

- A place nobody has mentioned shows nothing, at any stage.
- When a region fills with color, any clearing or trail that belongs to a place you haven't found is left out, so the color gives nothing away.
- The places-found count is never shown.

## 2. How it opens at once

The sample took 2 to 5 seconds because it painted everything each time. The game won't.

1. **The land is drawn once, by the lab,** as part of making the world: a pencil picture and a color picture for each view, kept with the game. The park's land never changes, so they never go out of date.
2. **The game only blends them:** pencil where you've surveyed, color where a region is complete.
3. **Trails are drawn from the real ground,** so the ones you dig appear. After digging, only that patch is redrawn.
4. **Names are placed once for each view** and kept until something on the map changes.

Measured today on the sample's code, on the lab's computer:

| Step | Time |
|---|---|
| Painting the land | 1.7 to 1.8 seconds; no longer done in the game |
| Blending in the surveyed ground | about 40 thousandths of a second |
| Redrawing one dug patch | 6 thousandths or less |
| Placing names | 0.35 to 1.8 seconds; **the slow part, still to be solved** |

**The target:** the finished map is on screen within a tenth of a second. **The risk** is the names, the first thing piece 1 has to prove.

## 3. Systems used, and why nothing new owns them

| Part | Owner on the system map | What changes |
|---|---|---|
| A region's stage | Regions (16) | It answers blank, sketched or complete, worked out from the places already mapped. Rules stay out of screens (D7) |
| The drawn land | World bake (86) | One more step makes the pictures |
| What's mapped and walked | The map (45) | Nothing |
| The screen | Menu pages (82), `map_screen.gd` | Rewritten. At 997 lines it's split into parts that keep nothing of their own: the screen, the paper, the marks and names, and Humdrum's plan |
| Which general mark a place gets | The `landmarks` table (D8) | One new column |

Numbers go in tuning (D6): `map.sketched_places` (2), `map.complete_share` (0.8, rounded down, with one place always able to be missing) and the zoom levels. Words go in the text table.

## 4. Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given an old game with most of the park mapped, when the map opens for the first time after loading, then it's finished on screen within a tenth of a second, in every view | `test_map_speed.gd`, and timed in the exported game on the lab's computer |
| 2 | Given the same game, when a trail has just been dug, or a region has just filled with color, then the same | the same |
| 3 | Given each region, when its first, second and completing places are mapped, then its stage changes at exactly the numbers above, and it never goes back | `test_folded_map.gd` |
| 4 | Given any sample save since 0.11.57, when it opens, then its stages are right and nothing was added to the save | the same, on the sample saves |
| 5 | Given a complete region with a place not found, when the map opens in each view, then the picture has no mark, name, clearing or trail for it | the same, for every place in turn |
| 6 | Given every place found, when names are placed in each view, then none covers an icon, a border or another name. One may cross a trail, river or railway only when no free spot beside its icon exists | the same |
| 7 | Given the ranger at any place, when the map opens, then the hat covers no icon | the same |
| 8 | Given a trail with no gap in the ground, when it's fully mapped, then its line has no gap; and a dug trail joins it | the same |
| 9 | Given the ranger in any region, when the map opens, then that region is centered and fits the paper | the same |
| 10 | Given the ranger on a trail joined to other places, then the travel card shows and works; anywhere else there's no card | `test_map.gd` |
| 11 | Given a river that has frozen or a trail snowed in, when the map next opens, then it shows | `test_folded_map.gd` |
| 12 | Given fog, a storm or night, then the hat shows only when the red square would have | the same |
| 13 | Given the finished map, then Lantern Meadows is pictured at all three stages with the whole park, beside the sample, and the old icons beside the new ones | four screenshots and one sheet, sent to Mark |
| 14 | **Mark's play check, in his words:** he opens the map on a new game, on an old save and after finishing a region. It passes if it opens at once, he can find where he is straight away, and he enjoys looking at it | Mark, on the check build |

Four of today's tests check the old map's colors. They're rewritten to ask the same questions of the new one. Then a fresh reviewer, a full test run and a check build.

## 5. The order it's built in

| # | Piece | Lab days |
|---|---|---|
| 1 | **Speed:** the land drawn ahead with stand-ins, the blend, trails, and names placed and timed on the longest old game. **Lines 1 and 2 pass, or the lab stops and tells Mark** | 2 |
| 2 | The land: forest, shading, rounded borders, railway curves, the three stages | 1.5 |
| 3 | Names and marks, the three views | 1.25 |
| 4 | The screen: tabletop, band, travel card, legend, compass | 1 |
| 5 | Mark's drawings cut in, with the pencil versions. Stand-ins stay wherever one hasn't come, so the build never waits for art (Mark) | 0.5 |
| 6 | Old games, tests, review, check build | 0.75 |
| | **Total** | **7** |

Mark's changes add about a day: denser forest, shaded colors, unbroken trails, the railway's curves and rounded borders.

## 6. Out of scope

- Changing the land, its borders, or how mapping works. The straight river and rock edge wait for the polish work (#276).
- Clicking places on the map, notes of your own, season colors.
- The friends' build. Their games get the new map only when they move to a newer build.

## 7. Mark's answers (1 January)

Yes to all three, as suggested.

1. **Humdrum's map,** the one M opens in town: gets the same paper, band and tabletop, with its plan left as it is.
2. **Places you've seen from a lookout but not reached** get a small pencil cross with the name.
3. **Your footprints off the trails** stay as faint pencil dots, only close up, and are left out once a region is complete.
