# Strange Ranger: Site Jobs Rework Spec

Dec 16, 2026 · for @Mark · from the Old Fire Road play test · tracker #170–#173 · **approved 16 Dec (accept all), built as 0.11.3**

## The problem

Opening places is the same job over and over. Thirty of the park's 37 site jobs use the same seven steps:

> pack, find, map, repair, join the trail, sign, open

The names change and the actions don't. The repair step causes the back-and-forth: fill the pack at the station, walk out, hammer, then walk back for whatever didn't fit. The Static Tower alone needs 10 planks, 22 nails, 4 roofing, 2 glass and a sign at once. The Player Bot stalled on exactly that. Finishing a site also changes nothing beyond the site itself: it's one more pin on the map.

## Goal

Each area's sites build toward one big change. Every site gives a **piece** for its area's **big place**, and opening the big place changes how you get around the park. Along the way, fewer trips to carry things, fewer repeated steps, and each site keeps one task of its own.

**The scene that proves it:** the ranger wheels the last piece into the Halt's freight shed: the railcar's lamp, with the Star Tarn's strange glass in it. They set the railcar on the rails beside the new platform and pump it east through the Rail Gate. It's dusk, and the lamp shows the railbed ahead in starlight that isn't in the sky.

## The changes

### 1. Shorter site jobs

- **Find and map become one step.** Reaching the notice post finds the place and maps it.
- **Sign and open become one step.** Putting up the sign opens the place.
- **The pack step goes.** A repair takes its materials when you hammer, from your pack or from the site's crate (change 2).

The usual job goes from seven steps to four: **map, repair, join the trail, sign.** A site's own special task (change 3) comes on top.

### 2. Supplies come to the site

At the catalog desk, an order can go **to any site you've found** instead of the station shelf. Next morning a supply crate stands by that site's notice post. Repairs there draw from it, and whatever's left over can be taken.

It works like ordering a kit for a pad, which already exists. You walk out once, with tools, instead of carrying every plank.

### 3. Every site earns a piece

Each site keeps one task of its own. The task's reward is a **piece** for its area's big place, and the piece is real: an item in the Log, with a line about where it came from.

Each area's big place has a **plan sheet** on the clipboard. It shows each piece's outline, filled in as you get it. This also answers #170: you can see what the big place is waiting for, from the day you find it.

### 4. A big place for each area

Each area ends at one big place, and opening it changes the park:
- **Hollowpine:** the railcar, at Hollowpine Halt (below).
- **Areas 3–6:** each area's spec names its big place and pieces before it's built. Suggested direction: the railcar line grows a stretch with each area (the Ridge Cutting and the trestle in Area 3, on to Hemlock Siding in Area 4), so the line becomes the park's backbone.

### 5. The trail crew, when you need it

The trail crew already exists: you can hire them from the staff board for $140 a day. Each day they pick up 20 litter, fill badger diggings and clear one fallen trunk. Few players will find them.

- **The Chief suggests them (#173):** after you pick up 25 litter in 3 days, the Chief says over the radio, or in a note at the station, that it's time to hire a crew. It happens once, and the hire sheet opens from that message.
- **The crew can do a repair:** one repair step a day, at a site whose materials are there in its crate. It's done the next morning. The site's special task stays yours.

## Hollowpine, reworked: the railcar

The ghost train stays a strange event in Area 3, as approved: the full train at the full moon before the October festival, with Carl the conductor. What you get is a **hand-pumped railcar** that runs on the railbed. It has a big flatbed for supplies (the Region spec's handcar), so it also ends hauling on the line.

| Site | Its own task (already built) | The piece |
|------|-----------------------------|-----------|
| H2 Charcoal Kiln | find the ledger in the ash pit | **Iron fittings** for the wheels and axle (the choice below) |
| H3 Cedar Knob | string the aerial and call the Chief | **Cedar decking** from the tower's storeroom, for the railcar's deck |
| H1 Sap Camp | tap four maples | **The pump lever.** The sugarers borrowed it to work their sap pump |
| H4 Star Tarn | copy five pages of stars | **The lamp glass:** the last page leaves a glowing lens in the shallows. The railcar can then run at night |
| H5 Hollowpine Halt | **the big place** | the railcar frame, in the freight shed |

**At the Halt:**
1. **Map it**, and **mend the platform** (#171: a raised timber platform along the track).
2. **Light the stove** in the waiting room. The bed, the timetable and the Rail Gate key stay as built.
3. **Build the railcar** in the freight shed with the four pieces.
4. **Ride it east** through the Rail Gate. The Northern Line is reached.
5. **Join the trail** and **sign** it.

**#171, gravel:** the railbed gets a gravel bed under the rails and a strip on each side, all along the line.

### The kiln's iron: your choice

The kiln yields **one** set of iron at first. The Old Bridge needs it too. You choose:
- **The bridge first:** the far bank opens sooner, and the railcar waits.
- **The railcar first:** the Northern Line opens sooner, and the bridge waits.

The second set comes from **a charcoal burn:** load the kiln with 6 firewood and seal it. Two days later the iron is ready. The burn is a small kiln job that appears once the first set is used.

## The trail travel menu (#172)

The menu fills up and stops showing the right places. Mark's rule:
- **The Ranger Station** is always on it.
- **Every open place** in the area you're in.
- **One place for each other open area:** the open place nearest the station.

## What the rest of the park gets

- **Lantern Meadows' own sites, the home sites and the far-bank sites:** the shorter steps (change 1) and supplies to the site (change 2). No pieces: they're built and played.
- **Old Fire Road:** stays as built (question 2).

## What it extends (CLAUDE.md systems map)

No new systems:
- **Shorter steps:** the step kinds in `jobs.gd` (find folds into map, open folds into sign, pack goes), written by **`tools/gen_site_jobs.py`** on top of the chain, one script for this area of work.
- **Supplies to the site:** catalog orders in `park.gd` (`order`, `_deliver`): a site as the destination, as a pad is for kits. The crate is a structure chest at the notice post.
- **Pieces and the plan sheet:** job rewards (`things`) and the clipboard sheet in `scripts/ui/`. The Halt's build step is a typed step with an item list, as `deliver` is.
- **The kiln's choice and the burn:** the bridge gate rows in gen_hollowpine's rows (moved into gen_site_jobs), and a timed job like Sugaring Off.
- **The railcar:** `vehicles.gd` and `vehicle_view.gd`, as the canoe and the cart, kept to railbed tiles.
- **The crew:** `park.gd` staff roles (`trail_crew`), with a new repair duty.
- **The travel menu:** the travel options in `game_session.gd`.
- **The platform and gravel:** the bake (`tools/bake_region.py`).

## Art (a short Art Request)

- The railcar, empty and with a load, facing east and west.
- The four pieces as items: iron fittings, cedar decking, pump lever, lamp glass.
- The Halt's platform, and gravel along the railbed.
- The supply crate.

Placeholders until the sheets come back.

## Questions, with suggested answers

1. **How far does the railcar run at first?** Suggested: from the Halt east to the rockfall at the Ridge Cutting. Area 3's jobs carry it on.
2. **Does the Old Fire Road get pieces too?** Suggested: no. Lantern Meadows is built and played, so the pattern starts with Hollowpine.
3. **Salvage at sites** (planks from fallen trees on the spot)? Suggested: not now. Supplies to the site already end the hauling.
4. **Can the crew do a site's special task?** Suggested: no, only ordinary repairs.
5. **What does a site delivery cost?** Suggested: the catalog price plus $10.
6. **The Chief's nudge to hire a crew.** Suggested: 25 litter in 3 days, once per game.
7. **Old saves.** Decided 16 Dec: no conversion. You're starting new games. An old save must still load without errors.
8. **The bot.** Suggested: after this build, teach the bot the new steps, and run it on demand only, as agreed.

## Acceptance

`test_site_jobs.gd` is this work's own test file. "T3" and "T6" are the TESTING_PLAN suites.

1. WHEN any site job is shown, it MUST NOT contain a separate find step, a separate open step or a pack step. → T6 static check, `test_site_jobs.gd`
2. WHEN the ranger reaches a site's notice post, the site MUST become found and mapped in that one step. → `test_site_jobs.gd`
3. WHEN a catalog order is sent to a found site, a crate MUST stand at that site's notice post next morning with the order in it, and a repair there MUST draw from it. → `test_site_jobs.gd`
4. WHEN H1, H2, H3 or H4 opens, its piece MUST be given, and the Halt's plan sheet MUST show it filled in. → `test_site_jobs.gd`
5. IF the kiln's first iron goes to the bridge, THEN the railcar MUST wait for a charcoal burn, and the burn MUST give the second set after 2 days with 6 firewood. The other order MUST also work. → `test_site_jobs.gd`
6. WHEN the railcar is built, the ranger MUST be able to ride it only on railbed tiles, through the Rail Gate, as far as the Ridge Cutting. → `test_site_jobs.gd`, `tools/check_area_walls.py`
7. The Halt MUST have a platform, and the railbed MUST have gravel along its length. → bake check in `test_site_jobs.gd`, a screenshot
8. WHEN the trail travel menu opens, it MUST list the Ranger Station, every open place in the current area, and exactly one place in each other open area: the open place nearest the station. → `test_site_jobs.gd`
9. WHEN 25 litter are picked up within 3 days, the Chief's crew message MUST appear once and never again. → `test_site_jobs.gd`
10. A hired trail crew MUST do at most one ordinary repair a day at a site whose crate holds its materials, and never a special task. → `test_site_jobs.gd`
11. Supply crates, where orders go, and the railcar and its load MUST survive a save and load. → `test_site_jobs.gd`
12. Every job MUST still be finishable from a new game. → T3 job sweep
13. The full suite MUST stay green. → `python tools/run_tests.py`
14. Opening places feels like building toward something, with far fewer trips to the station. → play test

## Build plan (once approved)

1. Tests first: `test_site_jobs.gd` and the T6 line, failing.
2. `tools/gen_site_jobs.py` on top of the chain: the shorter steps for every site job, the pieces, the Halt's new steps, the kiln burn and the bridge rows.
3. The game side: supplies to the site, the plan sheet, the railcar, the crew's repair and nudge, and the travel menu.
4. The bake: the platform and the gravel.
5. Placeholders, the gate, the review step, then the play-test build and the Art Request.

## As built (0.11.3)

Every suggested answer was accepted. Where the build differs from the text above:

- **Sites with their own last task** (the Bird Blind's log, the Hum Stones, the Star Tarn) open when that task is done, even if the sign went up first. A site opens by itself when all its work is finished, whichever task comes last.
- **The railcar step counts the pieces you have anywhere:** in your pack, a chest, a crate or a vehicle. That count is the plan sheet: "2 of 4" on the Halt's job card.
- **The railcar** rides on the railbed and the gravel either side of it, at the cart's speed. Its flatbed holds 16 stacks.
- **The crate** opens like a chest when you press X beside it. Repairs within 12 tiles take from it.
- **The crew's repair** happens in the morning, with the litter round.
- **The Chief's note** says where to hire the crew (the staff board). It doesn't open the board itself.
- **Gravel:** two tiles deep above and below the track (Mark, 16 Dec), cut from Mark's Art Request 45 with the railcar, the crate and the pieces.
- **Pieces:** the kiln's iron keeps its old item id (`bridge_irons`) and is now called "Kiln iron".

**Review (16 Dec):** the read-only review found two failures from this build, both fixed. The new pictures needed their stand-ins kept, and a wild onion's forage spot landed on the station's living wing (the forage bake now keeps clear of the station). Two tests were added for lines 4 and 9. Line 6 is proven on the railbed. Riding through the Rail Gate is left to the play test, since the wall check doesn't model the railcar.
