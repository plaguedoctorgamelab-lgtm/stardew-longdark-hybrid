# O3: Split GameSession (D3 first)

The second M1 overhaul, and a must (`docs/M1 Foundation.md`). Specced 19 Dec 2026 after Mark's go-ahead ("spec O3 with its estimate, same rules as O1: ordered pieces, a green commit after each, short reports").

- **Pillar served:** all of them, indirectly. When a rule has one home, a fix stays fixed and new content is mostly data.
- **Milestone:** M1, Foundation.
- **Decisions it builds:** D3 Facts, Conditions, Actions (first); D1 one owner per fact; D2 only the owner signals; D7 rules in systems.
- **Nothing the player sees should change.** It is a rebuild of the insides, checked by the year-one simulation and the full suite after every piece.

## Where things stand (measured 19 Dec, 0.11.22)

| What | Today | O3's exit |
|---|---|---|
| `game_session.gd` | 7,556 lines, 413 functions | under 1,500 lines |
| Its functions over 60 lines | 12 (`interact` 206, `from_dict` 186, `answer_choice` 154, `answer_list` 111, `new_game` 101 and seven more) | none |
| `debug_*` methods on GameSession | 55, plus about 500 lines of park and 4b debug tools | in a `DebugTools` facade, used by the tests and F1 |
| GameSession functions the tests call | 226 | tests reach systems through `session.<system>` |
| Condition readers | 5 (`jobs.cond`, `talking._cond`, `far.cond`, `creatures.cond`, `heart_events.conditions_ok`) | one Conditions reader |
| Condition strings in the tables | 361, in 10 fields (`appears`, `cond`, `shows`, `unlock`, `condition` and others) | all read by Conditions, all checked to parse |
| Flag stores | 6 (`jobs.flags`, `year.flags`, `creatures.facts`, `talking.flags`, `heart_events.flags`, `festivals.done`) | one Facts store (see question 2) |
| Rule scan: D1 owner writes | 152 (93 of them in GameSession) | 0 |
| Rule scan: D2 borrowed signals | 357 (283 of them are `message.emit`) | 0 |
| Choice kinds routed by strings | about 45 kinds over `answer_choice`, `answer_list`, `answer_confirm` | typed actions, each handled by its owner |

## The three parts

O3 is about 17 lab days, more than a week, which is past Mark's time box before it starts. **So it is split into three parts, each under a week, each with its own estimate, check build and time box** (question 1). The parts must run in order. Inside each part, the pieces run in order, and each piece ends with a full run that passed and a commit.

### O3a: Facts, Conditions, Actions (D3). 4.5 lab days

| # | Piece | Done when | Days |
|---|---|---|---|
| a1 | **Conditions.** One reader for the shared format (`a and b or c`, atoms `head:arg`, today's syntax, question 3). Each owner registers its own atom heads (jobs: `job_done`; sites: `site_open`; creatures: `creature:`; and so on). | The four string readers are gone. A test parses every condition in every table, and an unknown head fails the data check by table and row. | 1 |
| a2 | **Facts.** One store of small facts with one owner (`Facts`). It is saved in its own block, and today's version-2 saves still load. The `jobs`, `year` and `creatures` flag stores move into it (question 2). | The flag stores are gone, and a save from 0.11.22 loads with every flag kept (the save round-trip test plus the old-save fixture). | 1 |
| a3 | **Actions.** One action language for what a row causes: job and favor rewards, `on_add`, unlocks and gifts (`money 40`, `give_item acorn 3`, `unlock catalog_picnic_table`). Each owner registers its verbs. | `jobs._give` and the favor reward routine use it, and a test checks every action in every table parses. | 1.5 |
| a4 | **Heart events and the other field checks** that read fields one by one (`weather`, `day`, `season`, `needs_flag`) become Conditions. | `heart_events.conditions_ok` is gone, and every heart event is still reachable (its test from M0 step 6). | 1 |

### O3b: GameSession's routers. 6 lab days

| # | Piece | Done when | Days |
|---|---|---|---|
| b1 | **`interact()` becomes a registry.** Each system registers what it handles (a door, a site, a tree, a sign, a pile, a park thing), with its reach. GameSession asks the registry what is nearest. | `interact` is under 60 lines, and every X in the smoke test does the same as before. | 1 |
| b2 | **Choices become typed actions.** A request carries `{owner, verb, args}`, and its answer goes straight to the owner. `answer_choice`, `answer_list` and `answer_confirm` stop routing on string prefixes. | No string-prefix routing is left, and every one of the about 45 choice kinds is handled by its owner, each tested. | 1.5 |
| b3 | **`DebugTools`.** The 55 debug methods and the park and 4b debug tools move to one facade (`session.debug`). The tests and F1 both use it. | No `debug_` function is left in GameSession, and F1 works (checked by hand plus the panel's test). | 1 |
| b4 | **Ranger work moves to its owners, part 1:** trail and clearing, chopping, trail travel, crafting, recipes, skills and foraging (about 1,800 lines). Tests move with them to `session.<system>`. | Those sections are gone from GameSession and the suite passes. | 2.5 |

### O3c: The rest of the split, D1 and D2 to zero. 6.5 lab days

| # | Piece | Done when | Days |
|---|---|---|---|
| c1 | **Ranger work moves to its owners, part 2:** signs, sites, mapping, hidden things, camping, dropping, the park ranger actions, the boards and post office, and Phase 4b's life (about 2,900 lines). | Those sections are gone from GameSession, and its remaining lines are the clock, the save and wiring. | 2.5 |
| c2 | **Starting and loading.** `new_game`, `_init`, `to_dict` and `from_dict` hand each system its own part (today's version-2 save format kept; O5 cuts v3 later). | `game_session.gd` is under 1,500 lines with no function over 60. A check (added to `check_rules.py`) holds both. | 1 |
| c3 | **D2 to zero.** A system with something to say calls its owner's function (for messages, the message feed's `tell`), rather than emitting another object's signal. | The `foreign_emit` scan reads 0. | 1.5 |
| c4 | **D1 to zero.** The writes into other systems' fields that are left after the moves go through owner functions. | The `owner_writes` scan reads 0. | 1.5 |

**Total: 17 lab days** (4.5 + 6 + 6.5). The arithmetic:
- O1 moved about 1 lab day of code per 1,500 lines touched.
- O3 moves about 6,000 lines out of GameSession and rewires about 230 test calls.
- It also rewrites 5 readers and 2 reward routines.

## Acceptance (each part)

- Given the part's pieces, when each is committed, then a full run passed on exactly those files (the commit check). The year-one simulation gives 0 problems in both ways to play (`test_year_one`).
- Given a 0.11.22 save, when it loads in the new build, then it plays on with nothing lost (`test_save_round_trip`, with the old-save fixture).
- Given every table, when the data check runs, then every condition and every action parses (O3a's new checks in `check_data.py`, with a self-test of a planted bad atom and verb).
- Given the rule scans, when they run, then counts only go down. At O3's end, `owner_writes` and `foreign_emit` read 0, and GameSession is under 1,500 lines with no function over 60 (`check_rules.py`).
- Given a new game, when the smoke test plays the first morning and opens every menu, then nothing differs (`test_m0_new_game`).
- Given the system map, when it is checked, then every new file is on it and every moved section's row names its new owner (`check_system_map.py`).

## The held bugs O3 passes

These are fixed when their piece reaches them, each with a test that fails first (`docs/M1 Foundation.md`):
- the knit cap can't be worn (#178), in b1, where using and wearing items moves;
- the signs list never drops signs already made (#180), in c1;
- the Old Cabin chimney job's flag hidden behind the cabin (#179), in c1, with the sites.

## Out of scope

- Talk and favors' insides (O4). O3 moves the boards and post office out of GameSession unchanged, and gives O4 the Conditions and Actions to build on.
- The Place (O2) and save v3 (O5). The location fields stay as they are, and saves stay version 2.
- Screens (O6), and the other files over 1,500 lines (`park.gd` 2,789, `jobs.gd` 2,704, `main.gd` 1,579). Those are M1's done list, not O3's exit; question 4.

## Mark's answers (19 Dec)

"O3 approved, with your suggested answers to questions 2, 3 and 4. Question 1: yes to three parts, but do one thing I'll feel after EACH part, not just at the end (a held bug or a tuning item). Start O3a."

So each part ends with a check build **and** one thing Mark will feel: a held bug or a tuning item. The lab proposes which one in the part's report.

## Mark's answers after O3a (20 Dec)

"0.11.27 feels good; only the known held bugs showed up. Keep the packs at 24, 32, 40. Start O3b, with the knit cap (#178) in its first piece."

## Mark's answers after O3b (20 Dec)

"0.11.31 works: all four checks passed, and the knit cap can be worn. Start O3c, with the signs list (#180) as the thing I'll feel."

## Questions, with suggested answers (as asked)

1. **Three parts, each with its own time box and check build?** O3 is about 17 lab days, more than a week. *Suggested:* yes, split as above. After each part comes a check build and a check-in. The "one thing you'll feel" comes after the whole of O3, unless you want one after each part.
2. **Which flag stores join Facts in O3?** *Suggested:* the three outside the town (`jobs`, `year`, `creatures`) in O3. The town stores (`talking.flags`, `heart_events.flags`, `festivals.done`) join in O4, when talk is rebuilt on Facts, so the town is only rebuilt once.
3. **The condition syntax.** D3's examples read `SEASON spring, HEARTS mira 3`. 361 rows already use `season:spring and hearts:mira:3`, which means the same. *Suggested:* keep today's syntax as D3's language, so no row is rewritten and nothing can break by mistake. D3's examples are read as illustrations. (This touches a decision record, so it's your call.)
4. **The other files over 1,500 lines** (`park.gd`, `jobs.gd`, `main.gd`). *Suggested:* not in O3. `main.gd` falls to O6 (screens and input). `park.gd` and `jobs.gd` go on the list for a short split after O4, once O4 has taken the favor code out of jobs.

## Next

Once you've read this, O3a starts, piece a1 first, building on the suggested answers unless you change any. Its estimate goes on the status page.
