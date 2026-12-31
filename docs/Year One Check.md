# Year One Check (M3 piece 7)

Mark signed off the last four regions on 30 December 2026 and said to go on to this. It is the last piece of M3: estimate 2.5 lab days, and the lab stops and asks at 3.75.

**Pillars:** all five. **Systems used:** the Player Bot, Regions, Sites, Jobs. Nothing new in the game.

## What it does

1. The test player plays whole years, from day 1 to the last day of winter, with nothing skipped.
2. What stops it is fixed, with a failing test first.
3. The code is checked against the system map.
4. Mark gets a table of the day each region opens, before any number changes.
5. Mark signs off the list of version 1's systems. After that, no new ones.

## Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given a new game, when the test player plays on, then it reaches the end of winter with nothing blocked | `golden` with `SR_GOLDEN_YEAR=1`, on two seeds |
| 2 | Given such a game, then its log says the day each region and each place opened | the log in `tests/reports/` |
| 3 | Given a fault that stopped it, then a test fails without the fix | a test for each |
| 4 | Given the code, then every file has its row on the map and every count on it is right | `tools/check_system_map.py`, and the read of 30 December |

## What it found (30 and 31 December, 0.11.98)

Two games, each played from New game past the end of winter without a restart, on seeds 2026 and 2027. Nothing in the game stopped either one. Earlier games, stopped and picked up again while the test player was put right, found the faults below.

Days are counted from 1. Winter ends on day 112.

| Region | Opens, first game | Opens, second game | Its main places open on, first game | Second game |
|---|---|---|---|---|
| Lantern Meadows | 1 | 1 | 2, 3, 5, 7, 8, 16, 19, 21, 27 | 2, 3, 5, 13, 14, 16, 17, 22, 24 |
| The Hollowpine Woods | 28 | 26 | 31, 33, 46, 46, 50 | 31, 33, 35, 57, 59 |
| The Northern Line | 49 | 58 | 55, 61, 62, 63, 65 | 62, 65, 72, 73, 74 |
| Skull Lake North | 64 | 74 | 68, 70, 72, 75, 79, 81, 84 | 76, 78, 80, 83, 86, 92, 95 |
| Skull Lake South | 87 | 96 | 91, 96, 97, 97, 98, 100 | 97, 98, 99, 103, 104, 107 |
| River and Swamp | 100 | 106 | 102, 106, 108, 118, 119, 122 | 109, 114, 117, 121, 122, 125 |

- **All six regions open inside year one, and five are finished in it.** The last one is finished about ten days into the second spring. That is about 19 hours of play at normal speed.
- **The slowest single place is Star Tarn:** 11 days from its notice to its opening in one game, 23 in the other.
- **How it differs from a person.** It goes straight for the next place and does little else: no optional places, few favors, no days in town for their own sake. It also plays clumsily: it passed out 5 times in one game and 11 in the other, and seldom takes the railcar.
- **Not covered:** the optional places (the campgrounds after the first, the islands and the strange ones), and the town's year. Only one of the two ways to play was used for the whole year.

**Faults in the game, both fixed with a test that failed first** (`tests/test_year_check_01198.gd`):

1. A notice post took X from things nearer than itself. One railway job could not be finished from most sides.
2. The map set you down at some places and then offered nowhere to go on to.

**The code against the map:** every script has its row and the counts are right (`tools/check_system_map.py`).

## Out of scope

Changing how fast anything opens (Mark decides, from the table). Finished art, sound and townsfolk: M4.

## The systems in version 1

For Mark to sign off, once the Strange Addition is in (he agreed to hold it, 31 December). That adds three lines: **ranger looks**, **the collecting pages** and **the big story shape** (`docs/Strange Addition Spec.md`). After those, no more new systems before release. Each line is something the player meets. The machinery behind them is on `docs/SYSTEM_MAP.md`.

| Part of the game | Systems |
|---|---|
| **The day** | Clock and calendar, daylight and moon, weather and forecast, sleep and collapse, energy and warmth, food that lasts till morning |
| **The park** | Six regions and what opens them, 48 places to open, the map and lookouts, surveys, trails and trail travel, signs, clearing and boardwalk, the canoe, cart, railcar and ferry |
| **The work** | Jobs and the clipboard, First Days, repairs, crafting, foraging and mushrooms, the garden, four skills, tools on a belt |
| **The visitors** | Visitors and their trails, facilities and litter, helpers, the suggestion box, lost people, the gate campground and two more, money |
| **Living things** | Wildlife and the field guide, camera and binoculars, the pet |
| **The strange** | The magic creatures, hidden things, magical firsts, oddities, three mysteries, the fortune teller, the archive |
| **The town** | Fourteen townsfolk with their own days, talk, gifts and hearts, favors, letters, heart scenes and dating, shops, Moose and Beaver, the bookshop, four festivals |
| **Your own life** | Two ways to play, the check-in, pastimes and reading, the evening journal, home and decorating, clothes |
