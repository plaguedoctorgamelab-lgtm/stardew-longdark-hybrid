# The Park in Spring (M2 piece 5)

**Approved by Mark 23 Dec 2026, with the suggested answers to questions 1 to 5.** Part 5a is built (0.11.64); part 5b comes after its check build.

- **Pillar:** A big park you open by exploring it.
- **Milestone:** M2 Vertical Season, piece 5, with tracker #184.
- **Goal:** a first spring in Lantern Meadows that looks finished, always shows you where to go next, and ends its days with a journal that doesn't repeat.
- **Estimate:** **7 lab days in two parts, each with its own check build.** 5a, the region rules: 3.5 days (the lab stops and asks at 5). 5b, the look, the journal and the pace: 3.5 days (stops and asks at 5).

Part 5a builds Mark's region rules of 23 Dec, for Lantern Meadows now. Other regions get them when we reach them. Their site names and details are left out of this spec.

## The words

| Word | Means |
|---|---|
| **Area** | A release's whole map. Year one's is Duskwood, the whole park |
| **Region** | A part of an area. Regions open one after another |
| **Site** | A place opened inside a region |

The order: **Lantern Meadows, the Hollowpine Woods, the Northern Line**, one after another. Opening the Northern Line hints at one site in each of **Skull Lake North, Skull Lake South, and River and Swamp**, which open in any order. None of those three may need another.

## How it is today

Checked on 0.11.63.

| Mark's rule | Today |
|---|---|
| Words | The game, its table and its code call regions "areas" |
| Order | River and Swamp is fourth in the table, before the two Skull Lake regions |
| Northern Line before the last three | **Not so.** Skull Lake North opens when the bridge is mended, which can be before the Northern Line |
| Lookouts show real spots with names | The Scenic Outlook gives three vague circles, one of them for a site that isn't in your list for it |
| Each other site reveals the next | The Old Cabin gives three circles, Kettle Pond one. The four newer sites give none |
| Barriers with a reason | The gate to Hollowpine and its key are built. Every other border is a band of rock that says nothing |
| Closed regions shaded | All six regions' names are on the map from the first day, and a survey near a border draws the land beyond it |
| Fast travel | Other regions list the place nearest the station, not the first site. The four newer sites are never listed |
| Borders and names on the map | Names only, no borders |

And the journal: over a spring of ordinary days, played in three games, it offered 68 to 79 lines, of which only 21 to 24 were different. The first repeat came on day 3, and 25 or 26 nights of 28 had one. The cause: 66 lines are shared between about 30 kinds of moment, most with two or three each, and a line may come back after three days.

## Part 5a: the region rules

| Piece | What changes | Estimate |
|---|---|---|
| r1 Words and order | "Region" in every line the player reads, in the table and in the docs. The table in Mark's order, saying what opens each region. A numbered save step works out which regions a friend's game already has open | 0.5 |
| r2 Sites lead to sites | The chain below | 1 |
| r3 Closed regions | A barrier with a reason on each Lantern Meadows border. The bridge waits for the Northern Line. X on a barrier says why it's shut | 1 |
| r4 Map and fast travel | Closed regions shaded with no detail; borders and names for opened ones; the new fast travel list | 0.75 |
| r5 Check build | Read-only review, full run, a friend's save tried | 0.25 |

### The chain in Lantern Meadows

| When you open | The map shows | How |
|---|---|---|
| The first survey | The Old Cabin and the Scenic Outlook | Small circles, as today |
| **Scenic Outlook** (lookout) | The Trout Pool and the Picnic Terraces, to the south | Real spot, with its name |
| The Old Cabin | Kettle Pond | Small circle: "Water?" |
| Kettle Pond | The Meadow Bird Blind | Small circle: "Something in the reeds?" |
| The Meadow Bird Blind | The Static Tower | Small circle: "Something tall?" |
| **Static Tower** (lookout) | The Old Logging Camp and the broken bridge | Real spot, with its name |
| The Trout Pool | The Hum Stones | Small circle: "A ring of something?" |
| The Picnic Terraces | The Old Fire Road's gate | Small circle: "A chained gate?" |

Finding a place by walking to it still counts, whatever the map has shown. Hints from townsfolk stay, for open regions only.

### Lantern Meadows' borders

| Beyond it | Barrier | What opens it |
|---|---|---|
| Hollowpine Woods | The chained gate on the Old Fire Road (built) | The key by the Old Cabin, once the four sites are open. The player unlocks it, as today |
| Northern Line | A fallen tree across the old way | Cleared once the Northern Line is open. The way in stays by rail, from Hollowpine |
| River and Swamp | High water over the trail | Nothing yet: its own spec says what |
| Skull Lake North | The washed-out bridge (built) | Mending it, which now also waits for the Northern Line |

**What this moves:** the far side of the river comes later in year one than it does today. A game that has already mended the bridge keeps it, and everything it has opened there.

### Fast travel

The station, every opened site in the region you are in, and the first site of each other opened region. The bridge's end is not a site, so it leaves the list.

## Part 5b: the look, the journal and the pace

| Piece | What changes | Estimate |
|---|---|---|
| j1 The journal (#184) | A line you haven't read comes first, and none comes back within 28 days. A moment with nothing new to say gives way to another, or the page is a line shorter. About 60 new lines, most for what happens daily in spring | 1 |
| p1 `park.gd` split | 2,819 lines to under 1,500, in parts it owns, its numbers moved to tuning. No change to play. Mark's rule of 22 Dec put this file with this piece | 1.5 |
| a1 The look | Every place in the slice walked and photographed in spring, by day, dusk, night and rain. What looks unfinished goes in one art request. The art audit's ten worst pictures are all ground: the cart trail and the faint paths | 0.5 |
| w1 The pace | The lab plays a first spring by the new chain and writes down the day each site opens and the days with nothing new. Mark sees the list before any number changes | 0.25 |
| b1 Check build | Read-only review, full run | 0.25 |

**What Mark will feel:** 5a, standing at the Outlook and seeing two places to walk to. 5b, a journal page that is about today.

## Systems used

| System (system map) | What changes |
|---|---|
| Regions (`regions.gd`, 16) | Owns which regions are open, what opens them, the barriers and their lines |
| Area banner (`areas.gd`, 15) | Reads "region". Its old three-region fallback goes |
| Jobs (47) | Rewards in the `jobs` table carry the chain, with one new kind: a place seen from a lookout |
| Surveys, map state and the map screen | The map asks Regions what is open. The screen only draws (D7) |
| Trail travel (22) | The new list |
| World bake (86) | Two barriers placed on Lantern Meadows' borders |
| Wellbeing's line picker, Pastimes | The journal's rule and lines |
| Park | Split. New files only because a file over 1,500 lines is split when it is touched |

`jobs.gd` is changed by the chain, so what a job gives is split from it as `job_rewards.gd` (Mark's rule of 22 Dec: a file over 1,500 lines is split where it is touched).

No new manager. Each fact keeps one owner (D1), numbers go to tuning and words to the text table (D6). Which regions are open is saved, so r1 has a numbered step and a sample save (D5).

## Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given any line the player reads, then a part of the park is called a region, never an area | `test_regions.gd` |
| 2 | Given a new game, when the regions open, then it is in Mark's order, and none of the last three needs another | `test_regions.gd` |
| 3 | Given the Scenic Outlook is opened, then the Trout Pool and the Picnic Terraces are on the map at their real spots, by name | `test_regions.gd` |
| 4 | Given each other site in the chain is opened, then the next one shows as a small circle with its vague name, and nothing else does | `test_regions.gd` |
| 5 | Given a closed region, when the ranger presses X at its barrier, then a line says why, and no way round it can be walked in spring | `test_regions.gd`, and the area walls check |
| 6 | Given the four sites are open, when the ranger takes the key and unlocks the gate, then Hollowpine opens, and not before | `test_regions.gd` |
| 7 | Given the Northern Line is closed, then the bridge can't be mended; given it is open, then it can | `test_regions.gd` |
| 8 | Given a closed region, when the map opens, then it is shaded, with no land, name, hint or mark in it, even after a survey at its edge. The one hint the Northern Line gives is the exception | `test_map.gd` |
| 9 | Given an opened region, then its border and name are drawn | `test_map.gd` and a screenshot |
| 10 | Given sites found, hinted and opened in several regions, then fast travel lists the station, this region's opened sites, and the first site of each other opened region, and no more | `test_regions.gd` |
| 11 | Given a save from 0.11.57 on, with or without the bridge mended, when it opens, then every region and site it had is still open | `test_o5_saves.gd` and a new sample save |
| 12 | Given a spring of ordinary evenings, in five different games, then no journal line is offered twice | a new `test_park_spring.gd` |
| 13 | `park.gd` is under 1,500 lines with no function over 60 | `check_rules.py` |
| 14 | Every sample save opens, and year one plays through with 0 problems both ways | the full run |
| 15 | Mark plays each part's check build | Mark |

## Out of scope

- New sites, and the insides of every region but Lantern Meadows. The other regions get their chains, barriers and lookouts when we reach them.
- How Skull Lake South and River and Swamp are entered. Each region's own spec says, and neither may need another.
- Walking over the river on winter ice, a known gap that isn't part of spring.
- Making the park and the town feel like one game (#189), and sound (#185). That is piece 6.
- Mark's Region Development Spec is not edited. These rules replace its order (rule 1) and its bridge timing.

## Questions, with suggested answers

1. **The names.** You wrote "Trout Pond" and "Picnic Rock". In the game they are the Trout Pool and the Picnic Terraces. Suggested: keep the game's names.
2. **Kettle Pond's first hint.** Today the first survey hints at the Old Cabin, the Outlook and Kettle Pond together. Suggested: leave Kettle Pond to the Old Cabin, so the cabin has something to reveal. It is one small change to the First Days Spec, which is otherwise kept as it is.
3. **"The first site" of another region.** Suggested: the first one you opened there.
4. **May the lab write the 60 journal lines** from your voice guide, marked as drafts? Suggested: yes.
5. **One small art request for 5b:** new cart trail and faint path ground, and the high water. Suggested: yes, once the walk through the slice shows what else belongs in it.
