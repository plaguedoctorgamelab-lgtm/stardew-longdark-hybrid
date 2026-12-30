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

## Out of scope

Changing how fast anything opens (Mark decides, from the table). Finished art, sound and townsfolk: M4.

## The systems in version 1

For Mark to sign off. Each line is something the player meets. The machinery behind them is on `docs/SYSTEM_MAP.md`.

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
