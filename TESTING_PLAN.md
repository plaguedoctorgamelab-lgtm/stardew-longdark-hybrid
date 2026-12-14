# Strange Ranger: Testing Plan

12 Dec 2026 · goes with [ROADMAP.md](ROADMAP.md) · written at 0.10.48 · build order reordered 14 Dec 2026

This plan specifies a headless suite that tests **the whole game**, not single bugs. Each part below is ready to build. Priorities come from the tracker: 153 items, read in this session.

| Bug class (tracker) | Items | Recurring? | Covered by |
|---|---|---|---|
| Favors, talk, hearts | 34 | Yes: 5 rebuilds, #60 → #153 | T4, T8 |
| Job steps not counting or unfinishable | 23 | Yes: #11/#68/#77, #16/#24/#25/#26/#29/#61/#137/#154 | T3, T6 |
| Stuck, doors, location state, crash | 13 + #142 | Yes | T5, T2 stuck detector |
| Town hours, clock, festivals | 11 | Yes: #30 → #152 | T8 |
| Message feed | 5 | Yes: #92 → #138 | T8 |
| Save/load | 0 reported | 8 rounds of repair-on-load code | T7 |
| Crashes, script errors | 4 | — | T1 error scan, T11 |
| UI, art, economy | 61 | Mostly design feedback | T12, T13, T10 |

**There is no combat.** The Bible forbids weapons and killing, so the "combat/balance sims" ask becomes **needs, economy and pacing sims** (T10). They answer the same question: can a player get through without being stuck or punished more than the design allows?

---

## What exists today, and what we keep

- **`python tools/run_tests.py`** runs, in order: the data check, the bake check (two bakes are identical and match the repo), the ring-one check, the wiki check, the Godot import, then `tests/run_tests.gd` headless. Keep all of it.
- **`TestCase`** gives `check`/`equal`/`near` and `new_session()`/`new_first_days_session()`. Keep it.
- **890 tests in 93 files**, most named per release. They keep running until Phase 6 (overhauls) folds their checks into the system suites below.
- **The useful seeds:**
  - `test_playthrough.gd`: a real-move walk, a repair, a sleep and a save round trip.
  - `test_regions.gd`: a BFS reachability check for 4 sites.
  - `TownCheck.simulate()`: a town simulation.
  - `test_talking_s45`: all 26 favors once.
  - `tests/support/input_smoke.gd`: the only real-input test, not in the suite.
- **Gaps:**
  - `main.tscn` and `main.gd` are never loaded.
  - No test visits every door, room or bed.
  - No test covers the whole world's reachability.
  - No test finishes every job.
  - No file-level save tests.
  - No error scanning.
  - `check_data.py` covers 57 of 112 tables.

---

## Suite tiers

| Tier | Command | Budget | When | Holds |
|---|---|---|---|---|
| fast | `run_tests.py --tier fast` | < 3 min | Before every commit | data, bake, wiki, T1 boot, unit tests, T6 static soft-lock |
| gate | `run_tests.py --tier gate` | < 20 min | Before every build, and as the area gate | fast + T2–T5, T7, T8 (one season), T9 up to the current area |
| nightly | `run_tests.py --tier nightly` | < 2 h | Scheduled on the lab PC (Windows Task Scheduler) | gate + T8 full year, T9 full, T10, T11, T12; T13 if a window is available |

- Tiers are chosen by a tag on each test file: `const TIER := "gate"`. The default is `fast`.
- The nightly run writes `tests/reports/nightly_<date>.json`: pass/fail per suite, timings, bot hours per area, and balance numbers. The tracker's Dev page shows the latest one.
- There is still no CI service. If the repo goes private, GitHub Actions minutes are limited. Scheduled local runs are enough for now.

---

## T1. Plumbing (build first)

1. **Error-log scan.**
   - `run_tests.py` passes `--log-file` to Godot and also captures stderr.
   - Any line matching `SCRIPT ERROR`, `ERROR:`, `Parse Error` or a `push_error` fails the run, unless it is in `tests/known_noise.txt`. That file is regex lines, each with a reason. The current leak-noise filter moves into it.
   - Each failing line is shown with the test that was running when it appeared.
   - The scan applies to every tier.
2. **Fail fast on content.**
   - In debug builds, `ContentDB.errors` and `TownCheck.content_errors()` run at boot. If either is non-empty, the boot test fails.
   - The table list is generated from `data/content/`. `content.gd` and `check_data.py` both read the folder.
   - A test fails if any table exists without a schema entry in `check_data.py`.
3. **Boot smoke.**
   - Load `main.tscn` headless and reach the title screen.
   - Start a new game through the real New game path, run 600 frames, quit.
   - Then do the same with **Continue** on a bot-made save.
   - Zero errors in the log.
4. **Events log.**
   - A ring buffer of the last 200 game events in `GameSession`: travel, job step, talk opened and closed, save, collapse, choice answered, each with game time.
   - It goes into F9 reports, crash reports (Phase 7) and test failure dumps.
5. **Failure dump.** When any bot or sweep test fails, it writes `user://test_failures/<test>/` containing:
   - the save (`to_dict`)
   - the events log
   - the bot's path and last 50 actions
   - a `repro.txt` with the seed and the steps

   F1 gets a "load test failure" button that opens it, so a lab failure can be looked at like Mark's F9 saves.
6. **Known failures.** `tests/known_failures.json` lists `{test, tracker_id, reason}`. Such a test runs and reports, but doesn't fail the tier. Every entry needs a tracker id.

**Done when:** all tiers run, a deliberately planted script error fails `fast`, and a failing test leaves a dump that loads in F1.

---

## T2. The bot

A **player-legal** driver. It only does what a player can do. That is what separates "the job works" from "the job works if you call the right debug function".

**`tests/bot/bot.gd`** (`class_name Bot`):
- `Bot.new(session, seed)`.
- **Verbs**, the player's only actions:
  - `walk_to(place, reach := 1)`
  - `face(dir)`
  - `interact()`
  - `use_held()`
  - `hold(item_id)`
  - `answer(choice_index | label)`
  - `open_screen(name)` / `close_screen()`
  - `sleep()`
  - `wait_until(game_time)`, done by standing still and letting time pass
  - `buy(shop, item, n)`, `craft(recipe)`, `give(person, item)`
- **Adapter.** Every verb goes through a thin `BotDriver` that calls today's GameSession API (`move`, `process`, `interact`, `enter_building`, …). The O2 and O3 overhauls then only change `BotDriver`, not the suites.
- **Pathfinding:**
  - A* over the current map's tiles, using `world.is_solid` plus the overlays: cleared, blocked, ground overrides, far-site and region solids.
  - The cost follows the ground speeds, so the bot prefers trails as a player would.
  - Between maps, it chains through doors, the town gate and vehicles, using the O2 map registry once that exists. Until then, a hand-written table of doors.
  - The bot moves with `move(dir)` and `process(1/60)` at real speed. A `turbo` flag steps the physics in bigger slices once T5 has proved movement matches at real speed.
- **Season- and progression-aware.** The pathfinder asks the game, not a fixed map, so ice, the ford, snowed-in trails and unbuilt bridges are respected.
- **Stuck detector.**
  - It fails if the bot's tile hasn't changed for 3 game minutes while its path is not empty.
  - It also fails if the path is replanned more than 20 times for one goal.
  - It also fails if a single `walk_to` takes more than 3× the A* estimate.
  - On failure it writes a T1 dump.
- **Interaction reach.** `walk_to(spot, reach)` ends on a **standable** tile within reach of the spot, never on the spot itself. This catches the "measured from mid-water" class of bug (#26).
- **Needs handling.**
  - A `keep_alive` policy eats when energy is below 25% and goes to a fire or shelter when warmth is below 25%.
  - Suites that test collapse switch it off.
- **Determinism.**
  - Seeded.
  - The same seed and the same scenario give the same events log. A test checks this, which keeps every failure reproducible.

**Done when:**
- The bot reproduces `test_playthrough`'s proving scene using only its verbs.
- The determinism test passes.
- A planted wall across the cabin route triggers the stuck detector with a dump.

---

## T3. Job and site sweep (priority 1)

This tests every job in `jobs.json` and the site/region tables, not a chosen few. One scenario is generated for each job.

- **Setup:**
  - The **legal** state at which the job is offered: the area reached in the chain, the season, and the prior jobs done.
  - It is built by the T9 golden path checkpoints where they exist. Before that, by declared debug set-up, which is allowed **only** in setup, and logged.
- **The bot plays each step with its verbs.** Each step type has a solver in `tests/bot/steps/`: go-to, survey, repair, clear, build, sign, craft, deliver, collect-over-nights, seasonal, talk, photograph, place. A step type with no solver fails the sweep. That is how new step types get noticed.
- **Checks for each step:**
  - The step's target spot is **standable or reachable** within interaction reach (the #11/#68/#77, #26 and #29 class).
  - The step ticks within N game hours of the bot doing the right thing. N comes from the step type.
  - No template text is left unfilled: no `{`, no `%s`, no raw `id_like_text`.
  - Reward text is present (0.10.23 had none).
  - A duplicate reward is never given (#47), and delivered stock can't be taken back (#59).
- **Checks for each site:**
  - It can be declared open by an interaction the bot can reach.
  - It opens itself with its first notice (Region rule 4).
  - Its first job is offered at the site.
  - It can be handed in at any shelter board and, after H3, by tower radio.
- **Variants:**
  - Every job is run on a **work day and a day off** (#154).
  - Seasonal jobs are run in their seasons, plus one out-of-season check that the job waits and doesn't break.
- **Progress invariant:** a job's progress shown on the clipboard equals the derived progress after every step and after a save and reload.

**Done when:** every row of `jobs.json` and every site has a passing scenario or a `known_failures` entry.

---

## T4. Favors, talk and hearts sweep (priority 1)

- **Every favor end to end.**
  - For each row in `town_favors` and on the board: the bot finds the person the way a player would, by following their routine from the Ledger at the right time of day, and asks, does, delivers and is thanked.
  - Run on a work day, a day off and a stormy day.
  - Checks:
    - offered → taken → done → thanked, each exactly once
    - hearts change by the designed amount
    - the person is never out of reach, for example behind a counter (#111)
    - the reward names a real person (#71)
- **Every heart event:** reach its heart level legally, check it fires once at the right place and time, and check that save and reload in the middle doesn't repeat or lose it.
- **Line invariants**, checked on every line the town sim shows (T8 runs this too):
  - the place matches: a restaurant line is never said in the street (#107)
  - no leftover conversation from a previous person (#144)
  - no raw ids (`wb_genre_…`)
  - every `text()` id resolves
  - the speaker's portrait is right (#148)
  - news signs fire once a day (#147)
- **Invitations:** every invitation in data can be accepted and kept. The person turns up at the place and time. A missed one comes back (Bible rule 4).
- **Fixture replay (until O5 retires them):** all 32 `save_report_*.json` load, place everyone, and run 2 game days with no line-invariant failures.

**Done when:** every favor, heart event and invitation has a passing run, and line invariants run inside T8.

---

## T5. World sweep: doors, spawns, reachability, stuck (priority 2)

1. **Transition sweep.** For every door, entry, gate, room, vehicle seat and bed (from structures, town_interiors, the town gate and the region shelters; after O2, from the map registry):
   - travel in through the real path
   - the spawn tile is standable, not inside a solid, and not on another entry (which would cause an instant bounce)
   - the bot can move one tile in at least 2 directions
   - travel out, and arrive at the door's front tile
   - location state agrees with itself (today: `location`, `in_town`, `town_inside` and the view; after O2: `Place`) (#142)
   - the weather layer matches indoor or outdoor (#46)
   - the fade finishes (#118)
2. **Collapse and rescue from every kind of place:** the park by day and night, every interior, the town street, every town room, and while on a vehicle.
   - The ranger wakes at the nearest **repaired** shelter, as Open Questions decided.
   - Location state is consistent, and the next 600 frames are error-free (#142).
3. **Reachability.** BFS or A* from the station to every site, bed, note board, locker, job spot, landmark and shop door:
   - **in each of the four seasons**, and night versus day where paths differ (Upfalls)
   - **at the legal point in the story:** only trails, bridges and ferries that exist by then
   - Anything unreachable when it should be reachable fails, as does anything reachable when design says it isn't. The second kind is a warning only, since "nothing is walled off" (Region rule 3).
4. **Trap test.** For each placeable item (bench, trash can, picnic table, fire ring, facility kits):
   - place it on every legal tile in a ring around the ranger, at 3 random spots per area
   - the ranger can always walk away (#12, #14)
   - the ranger can't place it on a door's front tile or a trail junction
5. **Bed sweep:** every one of the 12 beds can be slept in once repaired, wakes the ranger there and saves (`test_world` "every bed" plus a save).

**Done when:** every entry and bed in the game is in the sweep, with no hand-kept list after O2.

---

## T6. Static soft-lock check (Python, priority 2, fast tier)

`tools/check_progress.py` builds a graph from the content tables alone. No game run is needed, so it takes seconds.

- **Nodes:** jobs, job steps, items, recipes, shops, forage sources, areas, seasons, times of day, money, tools, people (for favors), vehicles.
- **Edges:** "needs" (a step needs an item, tool, area, season, hour or money) and "gives" (a job gives an item or area; a shop gives items; a recipe turns inputs into an output).
- **Checks:**
  - Every job is reachable from the new-game state.
  - Every needed item has at least one **repeatable** source (a shop, forage or a recipe from obtainable inputs). "Supplies are plentiful", and missed things come back.
  - No cycle in which a job needs its own output.
  - Every seasonal or calendar job has a window **every** year.
  - Each area's last job unlocks the next area (Region rule 2), and the chain reaches Area 6.
  - Every site has exactly one job type, so no two sites share one (Region rule 7, as a warning).
  - Every area has at least one bed reachable before its last job (Region rule 5).
- **Output:** the failing path in words, for example "S3 needs `register_box` ← recipe needs `hinge` ← no source".

**Done when:** it runs in the fast tier, and a planted "item with no source" fails it.

---

## T7. Save and load (priority 3)

- **Round trip at every checkpoint.** At each T9 golden path checkpoint, `to_dict → JSON → from_dict → to_dict` must give the same JSON.
- **Continue-equals-uninterrupted.** At a checkpoint, fork the game. A plays 1 more game day. B saves to file, loads in a fresh session and plays the same day with the same bot seed. The two events logs and final saves must be the same. This catches state the save forgets.
- **File level:**
  - `SaveSystem.write` and `read` on a real file.
  - `latest()` picks the newest file.
  - Per-park names.
  - Save on quit through `NOTIFICATION_WM_CLOSE_REQUEST`, sent to the headless main scene.
- **Crash mid-write.** Simulate a stop after the `.tmp` write and before the rename. The next launch must load the previous save or the `.bak`, never nothing. This fails today by design of `write()`; O5 fixes it.
- **Bad and edge saves:**
  - a save with an unknown content id: it loads, drops the id and logs it
  - a save one version older (after O5): the migration runs
  - a save from a newer version: a clear "too new" message
  - a truncated file: a clear error, and the `.bak` is offered
- **Migrations (from O5 on):** every schema version has a bot-made fixture in `tests/fixtures/saves/v<N>.json`, and each must load and pass the T5 location-state checks.

**Done when:** all of the above pass. Crash mid-write may sit in `known_failures` until O5.

---

## T8. Time, town and year sim (priority 3)

This extends `TownCheck.simulate()` from 7 days to a **full 112-day year**, sampling every 10 game minutes. It runs fast in gate (1 season) and full in nightly (4 seasons, 2 seeds).

- **Clock:** it only moves forward, with no jumps over 10 minutes except sleep, collapse or wait (#79). Time never stops during a festival (#113). The day rolls over cleanly at 2 a.m. and at sleep.
- **Shops and people:**
  - Every shop is open only within its hours, and only when its keeper is there (#133, #152).
  - Every person is at their routine's place, or in a declared exception (festival, invitation, storm).
  - No one is inside a solid or an unreachable spot.
- **Festivals:** every festival in the year runs its day, can be entered and left, and gives back X afterwards (0.9.17).
- **Lines:** the T4 line invariants on every line produced.
- **Message feed:**
  - No more than *N* messages a game minute.
  - Each one stays at least *T* seconds.
  - No duplicate within one day.
  - *N* and *T* go in `tuning.json` (#92, #115, #121, #129, #138).
- **Weather:** the weather odds hold over the year within tolerance. The forecast is right at about the tuned rate. Blizzard days happen in winter only.

**Done when:** a full year runs on 2 seeds with no violations.

---

## T9. Golden path bot (priority 2, grows with each area)

The player-legal bot plays the **main chain** from a new game, through First Days, each area's jobs and each area's last job.

- **Scripted at goal level, not step level:** "finish area 2". The bot uses the T3 step solvers and picks the next offered job from the clipboard, as a player would. A new area adds goals, not scripts.
- **Checkpoints:** the save is stored after First Days and after each area's last job, in `tests/fixtures/checkpoints/` (regenerated, not hand-kept). T3, T4 and T7 start from these.
- **Stall detector:** each in-game morning, the main chain must have at least one action the bot can take now, or within 2 days (seasonal waits allowed if T6 says a window is coming). Three mornings with nothing fails the run. This is the soft-lock test at play level.
- **Pacing record:** for each area, game days, real hours at 1× speed, collapses, nights out and money. These go to the nightly report and T10.
- **Seeds:** 1 seed in gate, 3 seeds in nightly. The Bible's shifting forage and weather must not break the chain.

**Done when:** it reaches the newest built area's last job on 3 seeds. In Phase 4, the first yearly review.

---

## T10. Balance sims: needs, economy, pacing (Phase 6; targets from Phase 4)

The targets live in `tests/balance_targets.json`, signed off by Mark in Phase 4. Before then they are only reported, not enforced.

- **Trip sim.** For every pair of neighbouring beds (and the station to each area's first bed), in each season and weather, with the **standard kit** for that point in the story:
  - predicted energy and warmth on arrival, from tuning and ground speeds
  - **Rule:** every leg can be done without collapse in clear weather. Bad weather may need a camp, but never makes a leg impossible ("there is always a shelter within reach").
- **Economy sim:** income per day by number of sites open, from the park's own fee and visitor maths, run headless for 28 days at each checkpoint. Checked against the targets: the first purchase tiers are affordable within X days, and money is never wasted at year's end.
- **Pacing:** T9's hours per area against the target range. Flag over 1.5× or under 0.5×.
- **Collapse rate:** in T9 runs with `keep_alive` on, collapses happen fewer than N times per area. With it off, the bot always wakes at a repaired shelter and loses only the designed time and money.
- **Keep it simple** (Mark's rule): wherever arithmetic from tuning gives the answer, use the arithmetic, not a sim.

---

## T11. Soak and monkey (nightly)

- **Monkey bot:** random *legal* verbs with weights (walk somewhere, interact, open a screen, craft, buy, sleep) for 30 game days × 5 seeds.
- **Fails on:** any logged error, the stuck detector, a T5 location-state check failure, memory growth above 20% from day 2 to day 30, or a logic frame-time p99 above budget.
- **The saves round-trip each night.**

---

## T12. UI smoke (from O6)

- Headless, from `main.tscn`, through `Input.parse_input_event` (`input_smoke.gd` brought into the suite):
  - every screen opens by its key and its patch tab, and closes by Esc
  - `menu_open()` is false afterwards
  - the world takes input again
- For each screen at each supported text size: no Label's text is wider than its box (a clipping check).
- Every key in the control card does what the card says.

---

## T13. Visual diffs (optional, Phase 7)

- The existing `screenshots_*.gd` scripts are merged into one `tests/visual/shots.gd`, a fixed list of about 40 moments.
- It runs windowed. Each picture is compared against an approved one in `tests/visual/approved/` with a per-pixel tolerance.
- A difference doesn't fail the run. It makes a side-by-side page for Mark to approve or reject, shown on the tracker.

---

## The area gate

**Until Phase 6 a lighter gate applies** (ROADMAP, "The area gate"): the spec's acceptance lines, T6, T3, a clean error log, the full suite and the review step. The full gate below applies from Phase 6, when every area is run through it once.

An area ships only when **all** of these pass in `--tier gate` plus the area's nightly run:

1. **T6:** the static soft-lock check, with the area's jobs and items in the graph.
2. **T5:** every new door, room, bed, board and locker in the transition and bed sweeps; reachability of every new spot in four seasons at the legal point in the story; the trap test in the area.
3. **T3:** every new job and site.
4. **T4:** any new people, favors or invitations.
5. **T9:** the golden path from a new game reaches this area's last job on 3 seeds with no stall.
6. **T7:** save round trip plus continue-equals-uninterrupted at the new checkpoint.
7. **T10:** every bed-to-bed leg in the area can be done in all seasons. Hours for the area are reported (enforced once T10 exists, in Phase 6).
8. **T1:** a clean error log over the whole run. `known_failures.json` holds nothing from this area.
9. **T13 set, or the screenshot script:** made for the batch play test.

Area-specific tests are added with each area (listed in ROADMAP Phases 3–5): the ghost train calendar event, the multi-night star chart, the handcar and ferry, replanting over seasons, overdue hikers, the spring flood, and the lights leading north.

---

## How a fix becomes a test

Today each tracker fix adds a one-off test in a file named after the release. From now on:

1. **First ask which invariant the bug broke.** Examples: "a step's spot must be reachable", "a line's place must match", "location state must agree".
2. **Add that invariant to the system suite** (T3–T8), so it covers every job, line or door, not just this one.
3. **Add the bug's own case only if the invariant can't express it.** Put it in the system's file (`tests/jobs/`, `tests/talk/`, `tests/world/`, `tests/save/`, `tests/town/`), never in a release-named file.
4. **Put the tracker id in a comment** next to the check.

In Phase 6, the 93 existing files are folded into that layout. Each file deleted is listed in the commit with what replaced it.

---

## Spec acceptance lines

"How a fix becomes a test" works after a bug is found. Acceptance lines do the same job before the build. Every spec and build plan ends with an **Acceptance** list, and Mark sees it when he approves the spec.

**The form.** One line per rule, in one of these patterns:
- **MUST:** "The kiln job MUST give `bridge_irons`."
- **WHEN … MUST:** "WHEN the last step of a site's job is done, the site MUST be declarable open, in every season."
- **IF … THEN … MUST:** "IF the ranger collapses inside a town room, THEN the rescue MUST place them in a bed they can reach."

Each line ends with the test that proves it, such as `→ T3 job sweep` or `→ tests/town/test_shop_hours.gd`.

**Which suite takes which kind of rule:**

| The rule is about | Suite |
|---|---|
| A job step counting, a step being finishable, a site opening | T3, plus T6 when it depends on an item or a season |
| A line, favor, invitation or heart event | T4 |
| A door, room, bed, spawn, reaching a place, getting stuck | T5 |
| Something surviving save and reload | T7 |
| Hours, dates, festivals, the message feed | T8 |
| Reaching the area's end from a new game | T9 |
| Time, money, collapses | T10 |

**Rules:**
- Prefer a line that holds for every job, line or door. Write a one-off line only when no general rule fits.
- The build isn't done until every line has a passing test. The review step (CLAUDE.md, "How a job runs") checks this line by line.
- A line no test can check, such as "it feels calm", goes to Mark's play test instead and is marked `→ play test`.

**Worked example.** Bug #11 came back as #68 and #77: "The site can't be declared open". Written up front, its acceptance line would have been:

> WHEN every step of a site's opening job is done, the site MUST be declarable open from where the player can stand, in all four seasons. → T3 job sweep

That one line covers every site, so the bug could not have come back on the next one.

---

## Build order

Reordered 14 Dec 2026 with ROADMAP: content first, the full net after the design lock.

1. **Phase 1 (the light net, alongside Stage 2):** acceptance lines → T1 → T6 → T2 → T3.
2. **Phases 1–3:** the area's acceptance tests, and T3 and T6 grow with each area.
3. **Phase 4:** T9 golden path to the yearly review; T10 targets signed by Mark.
4. **Phase 6, before the overhauls:** T4, T5, T7, T8, T10, T11, then T12 with O6. T7's crash mid-write passes with O5. Every area then goes through the full area gate once.
5. **Phase 7:** T13, plus all tiers run on the release export.
