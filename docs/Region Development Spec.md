# Strange Ranger: Region Development Spec

Dec 10, 2026 · for @Mark · tracker #155 · **approved 10 Dec with Mark's changes** (see the end)

This spec turns the Locations Proposal into a build plan. The proposal had 51 new sites, which was too many. This spec has **31** (32 before Mark cut the orchard), about the 35 asked for. Every place to sleep is kept, and **no two sites share a job type**. The park is split into **six areas**. Each area's jobs open its own sites, and its last job leads on to the next area.

**Map:** [region_development_map.png](region_development_map.png). One pixel is one tile, and positions are tile x, y.
- White dots are the sites now.
- Coloured discs are the new sites, by kind: yellow for a site, red for a fire tower, blue for a water crossing, purple for something strange, tan for the railway, and black for the cave entrance.
- White dotted lines are area edges.
- Orange dashes are new partial trails.
- Green dots are old trails that are easy to fix.

Site codes give the area: **L** Lantern Meadows, **H** Hollowpine Woods, **N** the Northern Line, **K** Skull Lake North, **S** Skull Lake South, **R** River and Swamp.

## Goal

A big park that feels like a journey, not a to-do list. You work through one area at a time, there's always a bed nearby, and you never have to walk back to the start to open a place or hand in a job.

**The scene that proves it:** the ranger finishes the last job in Hollowpine Woods by lighting the stove at Hollowpine Halt. The old timetable on the wall lists the stops east along the line. The ranger sleeps in the waiting room. Next morning they walk the railbed toward the Ridge Cutting, and the next area begins.

## Rules

1. **Six areas, in order:** Lantern Meadows, Hollowpine Woods, the Northern Line, Skull Lake North, Skull Lake South, River and Swamp. The cave comes later.
2. **An area's last job leads on.** Finishing it opens the next area's jobs and points the ranger there: a note, a map mark, or the Chief on the radio.
3. **Each area is walled off until it opens** (changed 15 Dec 2026, tracker #167: with everything open the park felt overwhelming). A band of rock runs along every border between the inland areas, and the one way in is a locked gate opened by the area before's last job (Lantern Meadows: the Old Fire Road's gate, in the cut through the ridge). Lantern Meadows keeps a corridor along the cart trail past the logging camp to the bridge. The far bank stays a visit (bridge gate, 14 Dec): the ford, canoe and ice still cross. Each new area's spec places its exit gate on its wall. *Was:* "Nothing is walled off."
4. **A site opens itself.** You find the site, and its first job is right there, on a sign, a register box or a note on the door. You don't fetch it from the station.
5. **Every area has a bed** (see Beds).
6. **Jobs are handed in where you are:** at the site, at any shelter's note board, or by radio from a fire tower (once the radio is set up at Cedar Knob, H3).
7. **One job type per site.** No two of the 31 sites have the same kind of work. Jobs within an area point to the next site nearby, so you always know where to go next.
8. **Strange only at night or with magic,** as the visual direction says.

## The areas

### 1. Lantern Meadows (the start)

Now: the Ranger Station, the Old Cabin, the Scenic Outlook, **Kettle Pond and Static Tower** (moved into this area), and Gord's Meadow.

| # | Site | Tile | Bed | The job |
|---|------|------|-----|---------|
| L1 | Outlook Picnic Terraces | 285, 1290 | | **Furnish for visitors:** build tables and bins on the flat steps below the Outlook. Visitors come and picnic, and the park earns. |
| L3 | Trout Pool | 232, 1445 | | **Build an anglers' dock** for visitors. The ranger doesn't fish here: it's the visitors' pool, and anglers come and pay. |
| L4 | Meadow Bird Blind | 435, 990 | | **Keep a bird log:** build the hide on Gord's Meadow, then sit and log birds. |
| L5 | Hum Stones | 120, 1390 | | **Strange, a sound puzzle:** on rainy nights the stones hum, each its own note. Strike them from lowest to highest. (The Teeth on the far bank are a memory puzzle, following a glow; these are a listening one.) |
| L6 | Old Fire Road Gate | 30, 1250 | | **Last job:** find the key, unlock the chained gate and clear the first stretch of the Old Fire Road north. That leads into Hollowpine Woods. |

Beds: the Ranger Station, the Old Cabin, Static Tower.

### 2. Hollowpine Woods (north-west)

| # | Site | Tile | Bed | The job |
|---|------|------|-----|---------|
| H1 | Sugarbush Sap Camp | 250, 990 | | **Seasonal craft:** tap the maples in early spring, carry the sap, boil it down, and get a jar of syrup. |
| H2 | Charcoal Kiln | 190, 1150 | | **Make a ruin safe and tell its story:** shore up the brick kiln and put up a history sign. |
| H3 | Cedar Knob Fire Tower | 150, 1040 | yes | **Set up the radio:** repair the stairs and get the old radio working. From then on, any fire tower can report finished work to the Chief. |
| H4 | Star Tarn | 180, 870 | | **Strange, a night collection:** the pool shows stars that aren't in the sky. Copy them into a star chart, one page a night. |
| H5 | Hollowpine Halt | 300, 744 | yes | **Last job:** restore the station. Fix the roof and light the stove in the waiting room. The timetable on the wall points east along the line. |

### 3. The Northern Line (north middle)

An abandoned logging and quarry railway across the north of the park. The rails are still down and the ties are rotting.

| # | Site | Tile | Bed | The job |
|---|------|------|-----|---------|
| N1 | Quarry Pool | 520, 715 | | **Make it safe:** fence the quarry edge, and swimming opens. |
| N2 | Fire Watch Rock Tower | 720, 700 | yes | **A big build:** rebuild the ruined cab from salvage, in parts over several days. |
| N3 | Ridge Cutting | 720, 744 | | **Heavy clearing:** break up and barrow away the rockfall that blocks the railbed. |
| N4 | Last Train Signal | 590, 744 | | **Strange, keep a lamp lit:** relight the signal lamp and keep it burning. After seven nights, a train that isn't there whistles past. **The ghost train (Mark):** if the railway is clear, on the full moon before the October festival the whole train appears at midnight (an engine, one car and a caboose), and the ghost conductor, Carl, waves from the back of the caboose. Not needed to finish the job, but it earns a badge. |
| N5 | Rickety Trestle | 864, 744 | | **Last job:** re-deck the timber trestle over the river with new planks and a handrail. It's the north crossing into Skull Lake Country. |
| N6 | Hollow Mountain Cave | 560, 668 | | **Late.** For now just a bricked-up door in the ridge, with an old warning sign. No job yet. |

### 4. Skull Lake North (the far bank as now, plus three)

The far bank's existing sites and jobs stay as they are.

| # | Site | Tile | Bed | The job |
|---|------|------|-----|---------|
| K1 | Hemlock Siding | 1090, 702 | yes | **Furnish a home:** fix up the stationmaster's rooms over the station house and furnish them like the Ranger Station. The freight shed becomes a store. |
| K2 | Handcar Shed | 1440, 730 | | **Mend a vehicle:** repair the hand-pumped railcar. Once the railbed is clear from end to end, you can ride it along the line. |
| K3 | Birch Point Cable Ferry | 1112, 990 | | **Last job:** fix the winch and cable, and the raft crosses the lake's waist. When it's done, the Chief radios: the Patrol Hut in the south needs opening again. |

Beds: the Hollow Giant, Hemlock Tower, Hemlock Siding.

### 5. Skull Lake South

| # | Site | Tile | Bed | The job |
|---|------|------|-----|---------|
| S1 | Patrol Hut | 1000, 1200 | yes | **Stock a supply cache:** repair the hut and fill its locker with trail supplies. It becomes the area's base. |
| S2 | Blueberry Barrens | 1385, 1160 | | **Replant:** plant out the old burn scar. The berries come back over the seasons. |
| S3 | Back-Country Trailhead | 1400, 1440 | | **Look after visitors:** put up the register box. Overnight hikers sign in and out, and now and then one is overdue and you go and find them. |
| S4 | Outlet Creek Ford | 1251, 1300 | | **Set stones:** lay stepping stones across the outlet creek. |
| S5 | South Ridge Fire Tower | 1440, 1290 | yes | **Lookout duty:** the tower stands, but nobody watches from it. Take a shift: spot smoke with the binoculars and radio it in. |
| S6 | Swamp Edge Suspension Bridge | 907, 1290 | | **Last job:** rig new cables and planks on the swaying bridge back over the river, into River and Swamp. |

### 6. River and Swamp

The swamp is about half its old size. Its east part and north edge are now dry Tamarack Woods. **It is no longer a slog:** there are three stops on one short, straight boardwalk, no loop, and no slow ground on the boards. The rest of the swamp is scenery.

| # | Site | Tile | Bed | The job |
|---|------|------|-----|---------|
| R1 | Moose Lick | 810, 1010 | | **Manage wildlife:** keep the lick clear and rope off a viewing spot, so visitors watch the moose at dusk without scaring them. |
| R2 | Moose Lick Footbridge | 905, 1010 | | **Build piers:** rebuild the washed-out log piers of the footbridge. It links the west bank to the Patrol Hut. |
| R3 | Peat Cutting | 790, 1180 | | **Gather fuel:** cut peat and stack it to dry. It burns slow and warm in any stove. |
| R4 | Boardwalk | 440, 1180 | | **Lay boardwalk:** from Kettle Pond's south shore out to the shack, a section at a time. |
| R5 | Trapper's Stilt Shack | 650, 1340 | yes | **Seasonal upkeep:** bail out and dry the shack after the spring flood each year, then it's a dry bed in the swamp. |
| R6 | Lantern Hummock | 640, 1440 | | **Strange, last job: follow the lights.** At night, faint lights lead from the hummock to lost things. On the last night they lead north, toward the bricked-up door in the ridge: the cave's first rumour. |

### Later: the cave

Hollow Mountain Cave (N6) opens at the very end, as its own maps like the house interiors. Ideas:
- glow-worm ceilings;
- an underground lake;
- echoes that answer back;
- rooms laid out differently on each visit;
- the quarry men's abandoned camp;
- a passage that comes out far away, as a secret shortcut.

It's mysterious and fun, with no combat. A chalk mark on the walls helps you find your way out. It is not part of this build.

## Beds

| Area | Beds now | New beds |
|------|----------|----------|
| 1 Lantern Meadows | Ranger Station, Old Cabin, Static Tower | |
| 2 Hollowpine Woods | | Cedar Knob Fire Tower (H3), Hollowpine Halt (H5) |
| 3 The Northern Line | | Fire Watch Rock Tower (N2) |
| 4 Skull Lake North | Hollow Giant, Hemlock Tower | Hemlock Siding (K1) |
| 5 Skull Lake South | | Patrol Hut (S1), South Ridge Fire Tower (S5) |
| 6 River and Swamp | | Trapper's Stilt Shack (R5) |

That's 12 beds, at least one in every area. A shelter isn't a bed until its job is done. The three fire towers sleep in the cab, the way real lookouts lived.

## Doing jobs where you are

- **The first job is at the site** (rule 4).
- **A note board in every shelter**, as well as the station. You can pick up and hand in any job at any bed.
- **Radio:** once Cedar Knob's radio is working (H3), finished work can be reported from any fire tower.
- **Supply caches:** every shelter has a locker. A weekly supply drop restocks planks, nails and paint, so you build where you are.

## Storage on the vehicles

- **Cart:** a cart bed with a few slots for tools and lumber.
- **Canoe:** a small dry bag, 2 or 3 slots.
- **Handcar:** a big flatbed, but only on the railway.
- **Shelter lockers:** one locker for each shelter, not shared (see questions).

## Trails

### Partial trails (orange dashes), each opened a piece at a time

- **Area 1:** Scenic Outlook, L1, L3, Old Cabin; Kettle Pond, L4, Static Tower; Ranger Station, L5, L6.
- **Area 2:** Old Cabin, H2, H1, H4, H5; and H3 to H4.
- **Area 3:** H5, N1, N2, Upfalls; N1 to N4; N2 to N3.
- **Area 4:** N5, K1, Hemlock Tower; K1, Raccoon Camp, K2.
- **Area 5:** Birch Point, S1; the Teeth, S2, S3; S2, S5, S3; S5, S4, S1; S1 to S6.
- **Area 6:** Static Tower, R1, R2, S1; S6 to R3; Kettle Pond, R4, R5, R6 (the boardwalk).

### Easy fixes (green dots): old trails already there

Each is one short job: cut the deadfall, clear the brush, and put up a sign.

1. **Old Fire Road:** Ranger Station, L6, then north along the whole west fence to the railway. Mark's favourite; L6's job opens its first stretch.
2. **Station Road:** H5 down to L4, the old wagon road.
3. **Anglers' Path:** Broken Bridge, R1, R3, down the river's west bank.
4. **Lakeshore Path:** Birch Point to the Teeth.
5. **Tower Road:** Static Tower to N2.
6. **Kiln Track:** H3, H2, Old Cabin.
7. **Orchard Lane:** L3 to the Old Cabin (the orchard itself is cut).
8. **The railbed:** H5 to K2, cleared a section at a time. The Ridge Cutting (N3) and the trestle (N5) are its two big jobs. Clearing it all opens the handcar ride (K2).

## Changes to the park map

- **The swamp** is cut to about half. The east part and north edge become dry Tamarack Woods.
- **The rivers** get gentle bends: the Dusk River, the outlet creek and the Lantern Meadows stream. The crossings sit on the new course.
- **The railway** is laid across the north, with the trestle over the river.
- **Ways over deep water** now number six: the Broken Bridge, the trestle (N5), the Moose Lick Footbridge (R2), the suspension bridge (S6), the cable ferry (K3), and the river's summer ford and winter ice as now.

This means rebuilding the park map. The landmarks, the canoe's river flow and the map tests all need checking.

## What was cut, and why

20 sites from the Locations Proposal are cut. Most had the same kind of job as a site that stays.

| Cut | Why |
|-----|-----|
| Ridge Saddle, Erratic Boulders, Water Tower | Climb for a view: the fire towers do that. |
| Grouse Clearing, Heron Rookery | Watch wildlife: the Bird Blind and Moose Lick do that. |
| Cranberry Bog | Pick berries: Blueberry Barrens does that. |
| Lake Outlet Beach | Swimming: the Quarry Pool does that. |
| Stream Cascade | Stepping stones: Outlet Creek Ford does that. |
| Homestead Orchard (L2) | Cut by Mark, 10 Dec. |
| Schoolhouse Footings | A ruin with a history sign: the Charcoal Kiln does that. |
| Moss Grotto | A rest stop: the Picnic Terraces do that. |
| Hermit's Root Cellar | Storage: the shelter lockers do that. |
| Rail Cut | A gate to open: the Old Fire Road Gate does that. The railbed starts at Hollowpine Halt. |
| Old Fire Road (as a site) | Now just the road itself, an easy-fix trail. |
| Cold Spring | Little to do there. |
| Pitcher-Plant Fen, Tamarack Stand | Surveys, and they made the swamp a slog. |
| Foxfire Stumps | Glowing at night: Lantern Hummock does that. |
| Beaver Dam Crossing | A seasonal crossing: the river's summer ford does that. |
| Lightning Tree Hill | A landmark with no job. It stays on the map as scenery where trails meet. |

## Build stages

1. **Stage 0, the groundwork:**
   - the areas and the chain of last jobs;
   - sites that open themselves, shelter note boards, lockers and supply drops, and vehicle storage;
   - the park map rebuilt (smaller swamp, bending rivers, railbed laid).
2. **Stage 1:** Area 1, Lantern Meadows, with its art request. **Then a play test** before going on.
3. **Stage 2:** Area 2, Hollowpine Woods.
4. **Stage 3:** Area 3, the Northern Line: the railway, the trestle and the radio's use from towers.
5. **Stage 4:** Areas 4 and 5, Skull Lake North and South.
6. **Stage 5:** Area 6, River and Swamp.
7. **Later:** the cave.

**Art:** one art request per area (six in all), each with a landmark piece per site and vignettes where needed. The cave gets its own request later.

## Questions, with suggested answers

1. **Is 32 about right?** You asked for about 35. Suggested: 32. If you want three more, the best of the cuts are Lightning Tree Hill (give it a job), Lake Outlet Beach (as the canoe put-in) and Cold Spring.
2. **The far bank is open early today** (the canoe and the Broken Bridge reach it in Phase 6). Suggested: its existing sites and jobs keep their current place in the story. Only the new sites (K1-K3) wait for the trestle. Old saves keep everything they have open. An area a save has already reached counts as reached.
3. **Shelter lockers: one each, or shared?** Suggested: one each, so where you leave things matters. The cart is how you move a lot.
4. **Radio:** suggested that it's set up once at Cedar Knob (H3) and then works at every fire tower.
5. **Park map rebuild:** suggested in Stage 0, before any new sites are built, so everything sits on the final map.
6. **Getting back to town:** open. Mark is thinking about it.

## Mark's answers (10 Dec 2026)

- **Accept all suggestions** (questions 1 to 5 as suggested; 6 stays open).
- **L2, Homestead Orchard: removed.** That leaves 31 sites.
- **L3, Trout Pool:** no fishing for the ranger; it's open for visitors to fish.
- **The ghost train** (N4): the full train at midnight on the full moon before the October festival, with Carl the ghost conductor waving from the caboose, and a badge for seeing it. Written into N4 above; built with Area 3.
- **Build phase one** (Stage 0 and Stage 1), then send a report with screenshots and a map. Art: Art Request 43.
