# Player Bot Spec

16 December 2026 · build 0.11.1 · **approved by Mark, 16 Dec, with all the suggested answers** · built as 0.11.2

**What this is.** A bot that plays the real game from **New game** the way a player does: it walks, presses X and C, eats, sleeps and answers questions. It plays through First Days, Lantern Meadows and the Old Fire Road into the Hollowpine Woods, up to the Rail Gate. Every run leaves a plain playthrough log: how long each job took in game days and real hours, where it got stuck, collapses, nights out and money.

**Why.** The simulated reviews (Rounds 1-3, `docs/reviews/`) guess at how play feels. This gives them real numbers, and it proves every job on the main chain can actually be finished. That's the bug class behind #11/#68/#77, #163 and #168/#169.

**What it is not.** It doesn't press real keys or look at the screens, so it can't tell us whether a menu is confusing or a line is unclear. That stays with people: Mark's play tests and play test Batch A.

---

## Systems extended (no new game system)

This spec builds TESTING_PLAN parts that are already planned, and brings T9 forward from Phase 4 to cover the areas built so far.

| Part | From | Owner | Game code touched |
|---|---|---|---|
| Error-log scan, events log, failure dump, known failures | TESTING_PLAN T1 (items 1, 4, 5, 6) | `tools/run_tests.py`, `tests/support/` | `game_session.gd`: an events ring buffer (200 events), also added to F9 reports |
| The bot | T2 | `tests/bot/bot.gd`, `tests/bot/driver.gd` (BotDriver) | none |
| Step solvers for the main chain | T3, main-chain jobs only | `tests/bot/steps.gd` | none |
| Golden path to the Rail Gate | T9, brought forward | `tests/bot/test_golden_path.gd` | none |
| Play styles (for review Round 4) | new, small | `tests/bot/styles.gd` | none |

`tests/bot/` is new. TESTING_PLAN T2 already names it, so suites keep calling verbs and only `driver.gd` changes when the O2/O3 overhauls reshape GameSession.

The pathfinder replaces the five copies of a BFS `_walk` helper in today's tests (`test_regions.gd`, `test_far_bank_6a.gd`, `test_far_sites_6b.gd`, …). They move onto the bot as they are next touched, not all at once.

---

## Stage 1: plumbing (T1, the parts the bot needs)

- **Error-log scan.** `run_tests.py` gives Godot `--log-file` and reads stderr. Any `SCRIPT ERROR`, `ERROR:`, `Parse Error` or `push_error` line fails the run unless it matches `tests/known_noise.txt` (one regex per line, each with a reason). Today's leak-noise filter moves there.
- **Events log.** `GameSession` keeps the last 200 events with game time: travel between maps, job offered, step done, job done, talk opened and closed, choice answered, save, sleep, collapse. It goes into F9 reports too, which also covers the "events log" memory note (planned for Phase 8, now here because the bot needs it).
- **Failure dump.** A failing bot run writes `user://test_failures/<test>/`: the save, the events log, the bot's path and last 50 actions, and `repro.txt` (seed, play style, the goal it was on). F1 gets **Load test failure**, so a lab failure opens like one of Mark's F9 saves.
- **Known failures.** `tests/known_failures.json`: `{test, tracker_id, reason}`. Such a test runs and reports but doesn't fail. Every entry needs a tracker id.

## Stage 2: the bot (T2)

- **Verbs only:** `walk_to(spot, reach)`, `face`, `interact` (X), `use_held` (C), `hold(item)`, `answer(choice)`, `sleep`, `wait_until(time)`, `eat`, `buy`, `craft`, `give`. Each goes through `BotDriver` to today's GameSession calls (`move`, `process`, `interact`, `enter_building`, `answer_row`, `craft`, `sleep`, …). Debug calls are never used once the run starts.
- **Pathfinding:** A* over the tiles with `world.is_solid` and its overlays (cleared, built, area walls and gates), costed by ground speed so it prefers trails as a player would. Between maps it goes through doors, the town gate and the fire road and rail gates, from a table of doors (until O2's map registry).
- **It moves at real speed** (`move` and `process` at 1/60 s). A `turbo` flag steps bigger slices once a test shows the two give the same path and the same arrival time within 2%.
- **Looking after itself** (`keep_alive`): eats when energy is under 25%, heads for a fire or shelter when warmth is under 25%, and sleeps by 1 am. Suites that test collapse switch it off.
- **Stuck detector:** it fails when its tile hasn't changed for 3 game minutes while it has a path, when it replans more than 20 times for one goal, or when one `walk_to` takes more than 3 times the A* estimate.
- **Seeded:** the same seed and play style give the same events log.

## Stage 3: step solvers (main chain only)

The game has 44 step types (`job_steps.json`). A solver knows how a player does one: walk to the spot and press X, dig the gaps in a trail, fetch planks from the supply locker, wait for a rainy night, and so on.

- This spec covers the types used by the **main chain**: the First Days jobs, every Lantern Meadows and Hollowpine site job, and each area's last job.
- A job with a step type that has no solver **fails** the run and names the type. That's how a new step type gets noticed.
- The full sweep of every job, favors included (T3 and T4), stays where TESTING_PLAN puts it.

## Stage 4: the golden path (T9 to the Rail Gate)

- **Goal level, not step level.** "Finish First Days", "finish Lantern Meadows", "open the Old Fire Road", "finish the Hollowpine Woods". The bot picks the next job on the clipboard as a player would, and a new area adds goals, not scripts.
- **Checkpoints:** the save after First Days, after Lantern Meadows' last job and after the Rail Gate, kept in `tests/fixtures/checkpoints/` and remade, never hand-kept. Later suites start from them.
- **Stall detector:** every morning the main chain must have something the bot can do today or within 2 days. A seasonal wait is allowed: Sugaring Off, a rainy night for the Hum Stones, a clear night for the star chart. Three mornings with nothing fails the run.
- **The playthrough log:** `tests/reports/golden_<date>_<seed>.md`, in plain words, for Mark:
  - per area: game days, real hours at normal speed, nights out and where, collapses, money in and out
  - per job: the day it was offered, the day it was done, and its share of the area's time
  - the longest walks, the waits, and any step that took more than 3 tries
  - a footer with the seed, the build and the play style

## Stage 5: play styles (for review Round 4)

Three bot policies, so the next simulated review can use real numbers instead of guesses:

| Style | Plays like | Rule |
|---|---|---|
| Steady | Priya, Marcus | does the pinned job, then the nearest next one |
| Short evenings | Dale | plays 40 real minutes, quits (save on quit), continues next "evening" |
| Easy days | Abby | takes every day off offered, sleeps by 10 pm, stays near beds |

Each style gives its own playthrough log. Round 4 quotes them, for example "Dale's style took 9 evenings to reach the fire road gate".

---

## Questions (with suggested answers)

1. **When does it run?** **Answered (Mark, 16 Dec): on demand only, no nightly run.** The full golden path and the play styles run only when asked (`python tools/run_tests.py golden`, `python tools/run_tests.py styles`), for example before a play test or a review round. Nothing is scheduled. The gate tier gets First Days only. A nightly run can be revisited later.
2. **Where does it go in the order?** *Suggested:* first fix #168/#169, then build this while Mark play-tests Hollowpine. The Northern Line spec comes after, and its acceptance lines can then say "→ golden path".
3. **Pure from New game?** *Suggested:* yes. The golden path uses no debug calls at all. Only the later full job sweep (T3) may set things up with debug, and logged.
4. **Seeds?** *Suggested:* one seed by default; `--seeds 3` runs three when asked (before an area is called done).
5. **How does Mark see the logs?** *Suggested:* the markdown log, attached to the release email when a run's numbers change. No tracker page changes now.
6. **Play styles now or later?** *Suggested:* now, as Stage 5, since they're what make real-number reviews possible. They're small once the bot exists.
7. **Version numbers?** *Suggested:* the builds stay in 0.11 (0.11.2 onward). It's test tooling, not a new area.

## Size

About five builds, one per stage. Stage 1 is the only one that changes game code (the events log and an F1 button).

---

## Acceptance

1. IF any Godot test logs `SCRIPT ERROR`, `ERROR:`, `Parse Error` or a `push_error` line not in `known_noise.txt`, THEN `run_tests.py` MUST fail and name the test that was running. → `tools/run_tests.py` (its error-scan self-test, a planted error line, runs before every run)
2. WHEN a bot run fails, a dump MUST be written with the save, the events log, the last 50 actions and `repro.txt`, and F1's **Load test failure** MUST open that save. → `tests/bot/test_t1_plumbing.gd`
3. The events log MUST hold travel, job steps, talks, choices, saves, sleeps and collapses with game time, and MUST appear in F9 reports. → `tests/bot/test_t1_plumbing.gd`
4. A test listed in `known_failures.json` MUST run and report without failing the tier, and every entry MUST have a tracker id. → `tests/bot/test_t1_plumbing.gd`
5. The bot MUST reach the game only through `BotDriver` verbs. No debug call after the run starts. → `tests/bot/test_bot.gd` (BotDriver counts calls by name; any debug name fails)
6. The bot MUST replay `test_playthrough.gd`'s proving scene (station, trail, weather, cabin, repair, sleep, home, reload) using only its verbs. → `test_bot.gd`
7. WHEN a wall is planted across the cabin route, the stuck detector MUST fail the run within 3 game minutes and leave a dump. → `test_bot.gd`
8. The same seed and play style MUST give the same events log twice. → `test_bot.gd`
9. WHEN `turbo` is on, the proving scene's path MUST match real speed and arrive within 2% of the time. → `test_bot.gd`
10. `walk_to(spot, reach)` MUST end on a standable tile within reach, never on the spot itself. → `test_bot.gd`
11. WHEN the main chain offers a job whose step type has no solver, the run MUST fail and name the type. → `tests/bot/test_golden_path.gd` (a planted job)
12. From New game, with no debug calls, the bot MUST finish First Days, every Lantern Meadows and Hollowpine site job, the Old Fire Road and the Rail Gate, on 3 seeds. → `test_golden_path.gd` (on demand, `--seeds 3`)
13. IF the main chain has nothing doable today or within 2 days, allowing the seasonal waits, for 3 mornings in a row, THEN the run MUST fail as a stall. → `test_golden_path.gd` (a planted lock)
14. WHEN a golden path run ends, a playthrough log MUST be written with game days, real hours, nights out, collapses and money per area, and the offered and done day of every job. → `test_golden_path.gd`
15. A checkpoint save MUST be written after First Days, Lantern Meadows and the Rail Gate, and each MUST load and give the same `to_dict` after a JSON round trip. → `test_golden_path.gd`
16. A job or favor item (a key, a parcel) MUST never be in the pack twice unless its step asks for more than one, and a done job MUST leave the clipboard the same day. → `test_golden_path.gd`, checked every morning (catches #168/#169)
17. Each play style (steady, short evenings, easy days) MUST reach the Rail Gate and write its own log. The short-evenings style MUST quit and continue through the real save-on-quit path at least once every 3 in-game days (40 real minutes is about 3 days at 14 minutes a day). → `tests/bot/test_styles.gd` (on demand)
18. Whether the logs match how the game feels to a person. → play test (Batch A)

---

## Built in 0.11.2 (16 Dec)

What's in, by acceptance line:

- **Met, with tests (lines 1, 2, 8, 9, 10, 11, 13, 15):** in `tests/bot/test_t1_plumbing.gd` and `tests/bot/test_bot.gd` (gate tier). Line 1 is the runner's own self-test. Line 15 has only the First Days checkpoint so far.
- **Partly met:**
  - Line 3: the log holds every kind, but the test can't check collapses because First Days has none.
  - Line 4: the known-failures path works but the list is empty.
  - Line 5: debug calls are counted only through the driver.
  - Line 7: the test proves the dump, not the 3-minute timing.
  - Line 14: the log is written, but nothing checks what's in it.
  - Line 16: the pack check runs every morning, but only First Days is in the gate tier. The #168/#169 saves are tests in `test_favors.gd`.
- **Line 6 (the proving scene):** covered only by the on-demand golden path, where the bot repairs and opens the Old Cabin, sleeps and reloads. A gate-tier replay is still to do.
- **Line 12 (golden path, 3 seeds): not met.** On seed 2026 the bot finishes First Days and opens the Outlook, the Old Cabin, the pond trail and Kettle Pond, about game day 5. Then it stalls at the Static Tower, which needs more supplies than one pack trip holds (10 planks, 22 nails, 4 roofing, 2 glass and a sign). Next: carrying supplies in more than one trip. The run log says where each run stops.
- **Line 17 (play styles): not met** until line 12 is. The runner and logs are in (`run_tests.py styles`), and all three styles stop at the same place. Short evenings quits and continues every 3 game days.

**What the bot found in the game:**

- **The job card's "needs" list threw a type error for a single chest** (`jobs.gd`). Fixed.
- **At the town gate, X could pick up stones instead of using the gate, every time** (for example with a full pack). The gate in reach now comes first, as landmarks already did.
