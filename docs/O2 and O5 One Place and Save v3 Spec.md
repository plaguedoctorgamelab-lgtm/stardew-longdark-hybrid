# O2 and O5: One Place, then save version 3

The fourth and fifth M1 overhauls, specced together with one estimate, as Mark asked on 21 Dec 2026 when he played the O4c check build: "O6 moves to M2. Spec O2 and O5 together with one estimate, since O5's fresh start should happen before my friends start long games."

- **Pillar served:** Forgiving, always. A friend's year-long game must never lose its place or its save. Every other pillar depends on that: what you explore, make and befriend is only worth anything if it's still there tomorrow.
- **Milestone:** M1, Foundation. With O6 moved to M2, O2 and O5 are M1's last two overhauls.
- **Decisions they build:**
  - D4, one Place owns where the ranger is.
  - D5, saves are versioned and upgraded in one place, with one fresh start at version 3.
  - Both finish the D1/D2 work for the ranger's position, which five other files still write today.
- **Why together, and why O2 first:** O5 cuts the version 3 save once, with every owner, the Facts block and the Place in it (agreed 17 Dec, `docs/M1 Foundation.md`). So O2 must come first. Otherwise v3 would carry the nine old position fields and need a v4 step at once.
- **No change to play** except the two named under "The thing Mark feels" and the fresh start itself.

## Where things stand (measured 21 Dec, 0.11.47)

| What | Today | The exit |
|---|---|---|
| Fields that hold where the ranger is | 9 (`location`, `outdoor_pos`, `interior_pos`, `town_pos`, `in_town`, `town_inside`, `_near_place`, `door_in`, `vehicles.riding`) | 1 `Place` |
| Lines that read them | 526, in 54 script files (`is_indoors()` 147, `in_town_room()` 46, `ranger_tile()` 47) | the same reads through Place's questions, which are right in town too |
| Files that write the ranger's position | 12 (GameSession 31 lines, town visit 11, rest 5, vehicles 4, guide 4, town check 3, far sites 2, camping 2, festivals, crafting, year, travel) | 1, the Place owner |
| Ways to move the ranger | about 17 (walking, doors, the gate, town rooms, the back door, rescue, camp sleep, trail travel, vehicles, the lift, wisps…), each with its own follow-up jobs; trail travel and camp sleep announce nothing | 1, `travel(place, via)`, which announces every move once |
| Switching what's on screen | a hand-written branch in `main.gd` (`_on_location_changed`) | each map in the registry names its view |
| Test lines that set the ranger's place directly | 401, in 131 test files | one test helper that moves through Place |
| Save version | 2, repaired on load in many places | 3, a fresh baseline; later changes are numbered steps |
| Load fallbacks (`d.get(…)` inside a `from_dict`) | 367, in 36 files; a new game is made by loading an empty save (`from_dict({})`) | 0 outside the upgrade steps; a new game sets its own starting values |
| "A save from before…" patches | 54 comments, plus `_stores_to_facts`, `_v1_to_v2`, `first.legacy_start`, `home.LAYOUT`, and the old-key reading added in O3 and O4 | none: v3 has no history |
| Work done during loading | `year.catch_up()`, `jobs.sync_blocks()` and `favors.repair()` on every load; jobs sends a signal mid-load; wellbeing writes Needs mid-load (P6) | nothing changes the world while loading; one after-load step, in a fixed order |
| Content ids in a save that the game no longer has | not checked | dropped and written to the events log, never a crash |
| A whole save always on disk | done in 0.11.8 (`test_m0_fixes`) | kept |

## The two parts

The combined estimate is **9 lab days**, which is more than a week. So, like O3 and O4, the work is split into two parts, each under a week. Each part has its own time box: stop and ask at half again over, or past a week. Each ends with a check build and one thing Mark will feel. The parts run in order, and inside each part the pieces run in order. Each piece ends with a full run that passed and a commit.

### O2: One Place (D4). 4 lab days

| # | Piece | Done when | Days |
|---|---|---|---|
| p1 | **The Place and the map registry.** A new owner, `scripts/core/place.gd` (`session.place`), holds `Place {map, pos, facing, riding}`. It answers the questions the game asks today: `outdoors()`, `in_town()`, `room()` and `tile()`. These are right in town and in town rooms. The registry lists every map: the park, each interior, the town and each town room. Each map has its view, its doors and its spawn rule, all read from the tables that already hold them (structures, places), so no list is kept by hand. The registry also holds one `travel(place, via)` that does the fade, the spawn check and the save hooks, and announces `place_changed(from, to, via)`. | A test builds the registry and finds every structure and town room in it. `travel` announces once. | 1 |
| p2 | **Every move through `travel`.** The 17 ways to move call it, and their follow-up jobs move into its listeners: the trail tracker, surveys, First Days, jobs' "check again", the events log. The five outside writers go: vehicles, far sites, year, festivals, and the guide's position swap. The guide asks Place "what if the ranger stood here" instead of moving them. | A test moves the ranger every way and counts exactly one announcement each (D4's check). A rule scan, "place writes", reads 0 and is held at zero like D1. | 1.5 |
| p3 | **Every reader through Place.** The 526 reads change to Place's questions, and the nine fields go. The tests' 401 direct writes become one helper, `TestCase.put(s, place)`, which moves through `travel`. That change is made by a script and checked by the full run. The view switch in `main.gd` reads the map's view from the registry. | No script names the nine fields (the scan). The save still writes today's version 2 ranger block, so a 0.11.47 save loads (`test_save_round_trip`). | 1 |
| p4 | **The world sweep (T5).** It goes over the registry, not a list. For every map and every door, it enters and leaves, checks the spawn tile is walkable, and checks every bed can be reached from where the ranger wakes. | `test_o2_world_sweep` covers every map and door in the registry. A new structure row is covered with no test change. | 0.5 |

### O5: Save version 3 (D5). 5 lab days

| # | Piece | Done when | Days |
|---|---|---|---|
| s1 | **The v3 baseline, cut once.** Each owner saves its own block, named after it, now including `place` and `facts`. The talk's meet and slow blocks move inside it, which version 2 couldn't do. The load order is written down as one list in GameSession. Nothing changes the world while loading: `year.catch_up`, `jobs.sync_blocks`, `favors.repair`, the gate camp's ground and wellbeing's Needs write move to one after-load step that runs once, in a fixed order. Any of them that only repaired old saves is deleted. | Loading the v3 fixture twice gives the same state, and no signal is sent during a load (`test_o5_load`). | 1 |
| s2 | **The old saves let go.** The version 2 upgrade, the Facts move, `first.legacy_start`, `home.LAYOUT`, the old-key reading from O3 and O4, and every "a save from before…" patch are deleted. The old `v2.json` fixture is replaced by a bot-made `v3.json`. A version 2 save is refused with a clear line ("This save is from an older test build. Start a new game?"), never a crash. | A test finds no old-save code left (named functions and comments). A v2 save is refused cleanly (`test_o5_saves`). | 1 |
| s3 | **Loading reads plainly.** Each `from_dict` reads the keys v3 must have, with no fallback. Each owner's `new_game` sets its own starting values instead of loading an empty save. The three ways "saved numbers come back as decimals" is fixed become one, in the save system. | A rule scan, "load fallbacks", reads 0 outside the upgrade steps and is held at zero. A save missing a key is refused with the key named, not crashed on (`test_o5_saves`). | 2 |
| s4 | **Ids checked, and the pattern for later.** On load, an item, job, structure or person id the content no longer has is dropped and written to the events log. The numbered-step machinery for v3 to v4 gets a test step, so the next save change has a pattern to copy and a test to extend. | A save naming a removed item loads with it gone and the log naming it. A test step upgrades the v3 fixture through v4 (`test_o5_saves`). | 1 |

**Total: 9 lab days** (4 + 5). The arithmetic:
- O3 was estimated at 17 lab days and took 9.5. O4 was estimated at 12 and took 8.5. So this estimate is set at the pace they really ran, not the pace first guessed.
- O2 touches about 530 script lines and 400 test lines. Most are the same change made many times (a read becomes a question), and the test lines are changed by a script. The risk is in p2, the 17 moves, so it gets the most time.
- O5 touches 367 fallback lines in 36 files and 54 old-save patches. s3 is the big piece, because each `new_game` has to stop leaning on `from_dict({})`.

## Acceptance (each part)

- **Every commit:**
  - Given each piece, when it is committed, then a full run passed on exactly those files (the commit check).
  - The year-one simulation gives 0 problems in both ways to play (`test_year_one`). Its season-end save round trips are the same.
- **O2:**
  - Given every way to move, when the ranger moves, then Place announces it exactly once (`test_o2_place`).
  - Given the scripts, when the rule scans run, then "place writes" reads 0 and the nine old fields are named nowhere (`check_rules.py`, `test_o2_place`).
  - Given every map and door in the registry, when the world sweep runs, then each door can be entered and left, each spawn tile is walkable, and each bed is reachable (`test_o2_world_sweep`).
  - Given a 0.11.47 save, when it loads in the O2 build, then the ranger is where they were and nothing is lost (`test_save_round_trip`; saves stay version 2 until O5).
- **O5:**
  - Given the bot-made v3 fixture, when it is loaded and saved again, then the two saves are the same (`test_save_round_trip`).
  - Given a v2 save, or a save with a key missing, when it is opened, then the player gets a clear line and no crash (`test_o5_saves`).
  - Given a save naming an id the content no longer has, when it loads, then that thing is dropped and logged, and the game runs (`test_o5_saves`).
  - Given loading, when it runs, then no signal is sent and loading twice gives the same state (`test_o5_load`).
  - Given the scripts, when the rule scans run, then "load fallbacks" reads 0 and is held there. The test that finds no old-save code passes (`check_rules.py`, `test_o5_saves`).
  - Given a save cut off mid-write, when the game starts, then a whole save is found (`test_m0_fixes`, kept).
- **System map:**
  - Given the system map, when it is checked, then Place and the save system's rows name their files and what they own (`check_system_map.py`).

## The thing Mark feels after each part

- **After O2:** O2 has no open bug of its own. The town-drop bug it was planned around was patched in 0.11.6, and the doors are covered by the new sweep. So the suggestion is one of his own small items, **#186, the friends list sorted by friendship**. The other choice would be any held bug or tuning item he picks.
- **After O5:** **the fresh start.** A new game at version 3, the one D5 allows. From then on, no change ever asks for a new game again, and a save that names something since removed still opens.

## Out of scope

- O6, screens and input: moved to M2 (Mark, 21 Dec).
- New maps (the cave, the Northern Line). After O2 they are just new registry rows, but they are features.
- What is saved beyond today's game. O5 changes how the save is kept, not what is in it.
- The baked-world format, chunks and bake determinism. These are tested and solid, and not overhauled on purpose.
- Splitting `park.gd` and `jobs.gd` (O3's question 4).

## Questions, with suggested answers

1. **Two parts, O2 then O5, each with its own time box, check build and one thing you'll feel?** The total is 9 lab days, more than a week. *Suggested:* yes, as above.
2. **Today's saves at version 3.** D5's one fresh start means version 2 saves (yours, and any from earlier builds) won't open in the O5 build. They get a clear line offering a new game. *Suggested:* yes, that's the fresh start. Keeping them would need a version 2 to 3 step that carries every old patch along (about 1.5 lab days more), which is what O5 exists to remove.
3. **The thing you'll feel after O2.** *Suggested:* #186, the friends list sorted by friendship, or another held item of your choice.
4. **When friends start long games.** *Suggested:* once you've played the O5 check build and said it works. From that build on, no build will ask them for a new game.
5. **`docs/M1 Foundation.md` still lists O6 in M1.** *Suggested:* the lab notes there that O6 moved to M2 on your word of 21 Dec, and changes nothing else in it.

## Mark's answers (21 Dec)

"O2 and O5 approved, with your suggested answers to all five questions. Start O2."

So: two parts, O2 then O5; version 2 saves don't open at version 3 (the fresh start); after O2 he feels #186, the friends list sorted by friendship; friends start long games once he says the O5 check build works; O6's move to M2 is noted in `docs/M1 Foundation.md`.

## Next

Once Mark has read this: O2, piece p1, building on the suggested answers unless he changes any. The estimate goes on the status page.
