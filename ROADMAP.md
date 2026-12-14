# Strange Ranger: Road to v1

12 Dec 2026 · planning session · written at 0.10.48 (998dc12)

This roadmap takes the game from where it is now, with Lantern Meadows just built, to **v1**. v1 is a private build for Mark and a few friends, and it will never be public. The detailed test specs are in [TESTING_PLAN.md](TESTING_PLAN.md).

It replaces the order of work in `docs/Roadmap.md` from here on. That file's six steps for running a phase still hold: spec, art, build, test, play, sign off.

---

## Why we keep plugging holes

The repo shows four causes.

1. **Tests are filed by release, not by system.** There are 890 tests in 93 files, but most of the files are named after a tracker batch, such as `test_fixes_01042` or `test_tracker_0915`. Each one proves a single bug is gone. None says, for example, "every job in the game can be finished." So the next job with the same flaw passes.
2. **The same bugs keep coming back.** The tracker has 153 items.
   - **Favors, talk and hearts:** 34 items. The talk system has been rebuilt 5 times and now sits in about 8 layers. Bug #150's notes say "this is getting worse instead of better."
   - **Job steps that don't count or can't be finished:** 23 items. "The site can't be declared open" was fixed three separate times (#11, #68, #77).
   - **Town hours and the clock:** 11 items.
   - **Getting stuck, doors and location state:** 13 items, including the #142 crash.
3. **The code that holds it all has outgrown its shape.**
   - `game_session.gd` is 7,266 lines with 399 functions.
   - The content is written by a chain of 19 generator scripts that follow three different overwrite rules.
   - "Where the ranger is" is stored in five separate variables.
   - Saves have been version 2 since phase one and are repaired by ad-hoc code on load.
4. **Failures are silent.** A missing content row returns `{}`. `ContentDB.errors` and `TownCheck` run only inside tests. `check_data.py` checks 57 of the 112 tables. There is no error log in play.

The plan follows from that. First build a safety net that tests the whole game, not single bugs. Then fix the code shapes that keep producing the bugs. Then build the remaining areas on top, each one gated by the net.

---

## Decisions from this session

| Decision | Answer |
|---|---|
| v1 content | All six areas of the Region Development Spec (31 sites). **Not the cave:** it is decided after Batch B (Phase 5), from what testing shows. |
| Saves during overhauls | Before v1, an overhaul may require a new game. Old saves and the 32 F9 fixture saves can be retired. |
| Area sign-off | Each area is gated by the test suite, not by a play test. Mark plays in **two batches**: after Areas 2–3, and after Areas 4–6. |
| Hosting (for later) | Builds, the update manifest and the friends' bug tracker all go on Mark's own web server, which runs Python and PHP. Not itch.io. |
| Rollout detail | Deferred until after polish. Phase 8 below is only an outline. |

Found while reading, for the record:
- The repo has no `DECISIONS.md` and no file called a GDD. `docs/Game Bible.md` was used as the GDD.
- The README header still says 0.9.18.
- **The source repo on GitHub is public.** Whether to make it private is open; see Open decisions.

---

## The phases at a glance

| # | Phase | Roadmap area | Size | Gate to leave it |
|---|---|---|---|---|
| 0 | Freeze and Area 1 play test | — | S | Mark's Area 1 notes are in the tracker |
| 1 | The safety net | A | L | The whole-game suites run, and every failure is either fixed or logged |
| 2 | Overhauls | C | L | Suite green on the new code, with no functions lost |
| 3 | Areas 2–3: Hollowpine Woods, Northern Line | B | M | Area gates pass, then **play test Batch A** |
| 4 | Areas 4–5: Skull Lake North and South | B | M | Area gates pass |
| 5 | Area 6: River and Swamp, and the cave decision | B | M | Area gate passes, then **play test Batch B** and the cave decision |
| 6 | Year-one completeness and balance | D | M | A bot plays first day to first review; balance within targets |
| 7 | v1 polish | D | L | Exit list below, and Mark would hand it to a friend |
| 8 | Rollout to friends | D | S | Outline only; planned after Phase 7 |

The phases run in this order. Phase 1 can begin while Mark plays Area 1 in Phase 0, because it adds tests and changes no gameplay.

---

## Phase 0: Freeze and Area 1 play test

**Goal:** stop adding features and get a clean starting point.

- No new content or features until Phase 2 ends. Only crash fixes and real blockers.
- Mark plays 0.10.48 (Lantern Meadows). Anything found goes in the tracker as usual. Those fixes are made in Phase 1, and each one is written as a whole-game check (see TESTING_PLAN, "How a fix becomes a test").
- Housekeeping, all safe:
  - Correct the README's version header.
  - Add `.gdignore` to `wiki/` and `tracker_data/`. The export filter doesn't exclude them, so the wiki pictures and players' bug screenshots are probably packed into the exe.
  - Delete the orphan `.uid` files.

**Exit:** Mark's Area 1 notes are logged, and the tracker shows nothing open that blocks work.

---

## Phase 1: The safety net (Area A)

**Goal:** tests that check the whole game, so "does every job/door/favor work?" is answered by a machine, every time.

Full specs are in TESTING_PLAN.md. They are built in this order, which follows the bug history:

1. **Plumbing (T1).**
   - Test tiers: fast, gate and nightly.
   - Error-log scanning: any `SCRIPT ERROR` or `push_error` fails the run.
   - Fail fast on content errors, and generate the table list instead of keeping two stale copies.
   - Boot `main.tscn` headless. Today the scene layer is never loaded by any test.
   - A recent-events log, which also serves F9 and later crash reports. It was already planned for polish; it moves forward here because the tests need it.
   - A failure dumps the save, the events log and the bot's path.
2. **The bot (T2):** a player-legal bot that walks with pathfinding and uses only the player's verbs, plus a stuck detector.
3. **Job and site sweep (T3):** every job step in the game is finishable from where a player can stand. Every site can be declared open. No template text is left unfilled.
4. **Favor and talk sweep (T4):** every favor and heart event runs end to end, on work days and days off. Each line matches its place, no leftover conversation shows, and no raw ids show.
5. **World sweep (T5):**
   - every door, room, gate and bed: enter, check the spawn, move, leave, and check the location state
   - collapse and rescue from every kind of place
   - reachability to every site, bed and spot, in all four seasons
   - placed objects can't trap the ranger
6. **Static soft-lock check (T6):** a Python graph check over the content tables. Every job is reachable from a new game, every needed item can be obtained, and every seasonal job has a window each year.
7. **Save tests (T7):** a round trip at every checkpoint, file writes including a crash mid-write, and a check that a game continues the same after a reload.
8. **Time and town year sim (T8):** a full 112-day town simulation covering shop hours against where people are, festivals, a clock that only moves forward, and the message feed rate.
9. **Golden path bot (T9), first version:** from a new game, through First Days, to Area 1's last job, the Old Fire Road gate. It grows with each area.

Balance sims (T10), soak (T11), UI smoke (T12) and visual diffs (T13) also live in TESTING_PLAN. T10 and T11 must exist before Phase 3. T12 lands in Phase 2 with the UI screen stack. T13 is optional, for Phase 7.

**Exit criteria:**
- `python tools/run_tests.py --tier fast` runs in under 3 minutes, `--tier gate` in under 20, and `--tier nightly` in under 2 hours.
- T1–T9 are built and run on the current game.
- Every failure they find is either fixed or logged in the tracker as a known failure, with an id in `tests/known_failures.json`. That list is empty, or holds only items Mark has accepted.
- A scheduled nightly run on the lab machine writes a report the tracker's Dev page can show.
- The old per-release test files still pass. They are not deleted until Phase 2 has moved their checks into the sweeps.

---

## Phase 2: Overhauls (Area C)

**Goal:** fix the code shapes that keep producing bugs, while the suite guards each step. A new game is allowed after each one.

They are done in this order. Each is its own build with the suite green, and each is behavior-neutral unless it says otherwise.

### O1. One content pipeline (first, because every new area adds content)
- **Problem:**
  - There is a 19-deep subprocess chain of `gen_*.py` scripts. Some strip and re-add rows, some only add missing ids, and some rewrite whole tables.
  - Each script carries its own hard-coded version tag.
  - It broke in 0.10.43.
- **Change:**
  - Freeze the generated tables as the source of truth: run the chain one last time and commit.
  - Retire the chain.
  - From then on, content is edited directly in per-feature JSON files under `data/content/<feature>/`, or by **one** generator with explicit ownership: each row says which file owns it, and nothing else may write it.
  - The table list comes from the folder, not from two hand lists.
  - `ContentDB.errors` and `TownCheck.content_errors` run on every debug boot and stop the game with a clear message.
  - Data now hidden in code moves into data: world object types in `ring_two.py`, the town layout as Python in `bake_town.py`, invitation timing in `people.gd`, and room furniture added by GameSession.
- **Exit:**
  - No `gen_fixes_*` scripts remain.
  - `check_data.py` covers 100% of the tables.
  - Adding a site's rows is a documented 1-file or 2-file change.

### O2. One location model (before five more areas of beds and rooms)
- **Problem:**
  - "Where am I" is spread across `location`, `in_town`, `town_inside`, `outdoor_pos`, `interior_pos` and `town_pos`.
  - The view switch is a hand-written branch.
  - That is the shape behind #142 and the stuck/door bugs, and a second separate map would need code in three places.
- **Change:**
  - One `Place {map_id, pos, facing}`.
  - A map registry covering the park, each interior, the town and each town room.
  - One `travel(place, via)` API that does the fade, the spawn check and the save hooks.
  - The cave, if it comes, is then just another map.
- **Exit:** the T5 world sweep runs against the registry, and every map and door is covered automatically, with no list kept by hand.

### O3. Split GameSession
- **Problem:**
  - 7,266 lines, 399 functions, 55 `debug_*` methods.
  - `interact()` is 200 lines and `answer_choice` is 155 lines.
  - `answer_choice` dispatches on about 190 `"x:"` string prefixes.
- **Change:**
  - Move each domain's verbs into its own system: trail, crafting, camp, signs, sites, mapping, foraging.
  - `interact()` becomes a registry of interaction handlers.
  - Choices become typed actions in place of string prefixes.
  - Debug methods move to a `DebugTools` facade, which tests and F1 both use.
  - GameSession keeps only the clock, the save and wiring.
- **Exit:**
  - `game_session.gd` is under 1,500 lines.
  - No function in it is over 60 lines.
  - Tests reach systems through `session.<system>`, not GameSession wrappers.

### O4. One conversation pipeline (the biggest bug class)
- **Problem:**
  - About 8 layers: town talk → favors → meeting → talking → slow time → weird → Convo → Ledger.
  - Two invitation systems: one in `people.gd`, one in `slow_time`.
  - Hard-coded character ids (`"dot"`, `"gord"`, `"hester"`).
  - This is where 34 of the 153 tracker items live.
- **Change:**
  - One pipeline: **who is here** (Ledger/routines) → **what can be offered** (lines, topics, favors, invitations, gifts, all from data) → **what is shown** (Convo) → **what it changes** (typed effects).
  - One invitation system.
  - Character special cases become data flags.
  - Mark's Town Talk Spec is still the design. This is a rebuild of the insides, not a redesign. Any visible change goes to Mark first.
- **Exit:**
  - T4 favor and talk sweep green.
  - No character id is compared in code.
  - The 8 files are reduced to about 3.

### O5. Save schema discipline (must be done before friends ever hold saves)
- **Change:**
  - Start a fresh baseline at **version 3**, since a new game is allowed.
  - From then on, every schema change bumps the version and adds a migration step with a bot-made fixture.
  - Atomic write with a `.bak` of the previous save. Today the old file is deleted before the rename, so a crash at that moment loses the save.
  - Content ids are checked on load: unknown ones are dropped and logged, not crashed on.
  - All the "mended on load" repair code is deleted, along with the old fixtures.
- **Exit:**
  - T7 is green, including the crash-mid-write test.
  - `from_dict` has no `d.get("x", {})` fallbacks except through migrations.

### O6. UI screen stack and input router
- **Problem:** `menu_open()` ORs about 20 `.visible` flags, and `_unhandled_input` is a 215-line if-ladder.
- **Change:**
  - A screen and modal stack.
  - Input goes to the top screen first, then to the world.
  - Each screen declares its own keys.
- **Exit:** T12 UI smoke opens and closes every screen through real input events, with no errors and nothing left open.

**Not overhauled, on purpose:**
- the baked-world format, chunks and bake determinism, which are tested and solid
- the `TestCase` API
- Jobs' "typed steps in data", which the Phase 4 rework already did

**Phase 2 exit criteria:**
- O1–O6 are done.
- The whole suite is green, nightly included.
- The old per-release test files are folded into the system sweeps or deleted with a note of what replaced them.
- Mark gets one short build of "the same game, new insides" to confirm nothing he loves changed. That is a quick look, not a full play test.

---

## Phases 3–5: Finish the locations (Area B)

**Goal:** build Areas 2–6 from the approved Region Development Spec, one area at a time. **Each area ships only when its gate passes.**

### The area gate (the same for every area)

Full details are in TESTING_PLAN, "Area gate". In short:
1. Static soft-lock check passes, with the area's jobs in the graph.
2. Reachability: every new site, bed, note board, locker and job spot can be reached in all four seasons, at the point in the story when it should be.
3. Job sweep: every new job is finished by the bot, legally.
4. World sweep: every new door, room and bed.
5. Golden path: a bot starting a new game reaches **this area's last job** with no stalls.
6. Save round trip at each area checkpoint.
7. Balance: every bed-to-bed leg in the area can be walked with the standard kit in each season without collapse, and the time the area takes is within the target range.
8. The error log is clean and the full suite is green.
9. A screenshot set is made for the batch play test.

### How each area runs
1. Write the art request.
2. Build with placeholders: area tests first, then content.
3. Gate.
4. Art drops in.
5. Gate again.
6. Email Mark a short status. No play test needed per area.

### Phase 3: Areas 2 and 3
- **Area 2, Hollowpine Woods (H1–H5):** the sap camp (a seasonal craft), the kiln, Cedar Knob tower and its radio, Star Tarn (a collection over several nights), and Hollowpine Halt.
- **Area 3, the Northern Line (N1–N5, N6 as a sealed door only):**
  - the railway and railbed clearing
  - the Ridge Cutting, the trestle and the signal lamp
  - **the ghost train** event, with its badge
  - the radio working from towers
- **New tests this phase brings:**
  - calendar events: the full moon before the October festival
  - a multi-night collection that survives save and reload
  - "radio hand-in from any tower"
- **Exit:** both area gates pass. Then **play test Batch A**: Mark plays Areas 1–3 and logs notes, and the fixes are made before Phase 4.

### Phase 4: Areas 4 and 5
- **Area 4, Skull Lake North (K1–K3):** Hemlock Siding home, the handcar (rideable once the line is clear), and the cable ferry.
- **Area 5, Skull Lake South (S1–S6):**
  - the Patrol Hut cache, the barrens replant and the trailhead register (overdue hikers)
  - the ford stones, lookout duty, and the suspension bridge
- **New tests this phase brings:**
  - vehicles: handcar, ferry, cart and canoe storage
  - replanting that grows across seasons
  - overdue-hiker search that never strands the bot
- **Decision needed before Area 4:** "Getting back to town" (Region spec question 6, still open). Suggested answer: the handcar plus the cart on Station Road, with no new fast travel. See Open decisions.
- **Exit:** both area gates pass.

### Phase 5: Area 6 and the cave decision
- **Area 6, River and Swamp (R1–R6):** the moose lick, footbridge piers, the peat, the boardwalk, the stilt shack's spring-flood upkeep, and Lantern Hummock, which ends with the cave rumour.
- **Exit:**
  - The area gate passes.
  - The golden path bot plays from a new game to **R6** without stalling.
  - **Play test Batch B**: Mark plays Areas 4–6.
- **Then the cave decision.** It is in v1 only if all of these hold:
  - (a) the gate and Batch B are clean;
  - (b) Mark wants it after playing Area 6;
  - (c) it fits as one map in the O2 registry.

  Otherwise it is the first thing after v1.

---

## Phase 6: Year-one completeness and balance

**Goal:** prove the whole year works as one game, not as 31 sites.

Content checks from the Game Bible's year one:
- the three mysteries can be finished: the last ranger's pages, the lighthouse and the wandering signs
- the yearly review fires and can be retried
- park status rises through every band
- badges can be earned
- festivals run all year
- "missed things come back" holds for every dated event

The work:
- **Golden path, full:** a bot plays day 1 to the first yearly review. It records hours played and the time each area took, and checks that no day passes with nothing to do on the main chain (the stall detector).
- **Balance pass:**
  - Mark signs off targets in `tests/balance_targets.json`: hours per area, money curve, how often collapses happen, and how many trips need a night out.
  - Sims (T10) tune `tuning.json` until the targets are met.
- **The Open Questions tuning list** (`docs/Open Questions.md`, "To tune after playing phase one") gets closed, with numbers.

**Exit:**
- The full-year bot finishes on 3 seeds with no stall.
- Every target is within its range.
- All three mysteries and the review are reached by the bot.
- The Bible's year-one checklist is ticked.

---

## Phase 7: v1 polish (Area D)

Work these in parallel streams. Each stream has its own exit criteria.

### 7.1 First-time player onboarding
- First Days (0.10.25) is the base. Polish the first hour so it **never gets a new player lost**, a lesson from phase one.
- **Reduce the controls.** The simulated reviews said there were too many keys and menus. Fold E/R, B, K, L and O into the patch tabs, so the core keys are WASD, X, C, E, M, J and Esc. Show a one-page control card on first launch, and again from pause.
- Contextual tips appear the first time each system is met (first tool, first job, first night, first storm, first town visit), are shown once, and can be turned off.
- **A Settings screen**, which is missing today: volume, text size, full screen or window, key rebinding, and tips on or off.
- **Exit:** a friend who has never seen the game finishes First Days with no outside help. Test this with one friend before rollout, by watching or by a written report.

### 7.2 Graphics and UI
- **A real pixel font.** Today the Godot default font is used at 5–8 px. Text stays sharp at every integer scale.
- Move absolute-pixel layouts (248 of them) to Containers where screens show text, so text size can change.
- Carry the area-sign look (the wood plate and lettering Mark loved) through the HUD and the menu frames.
- Final art for anything still placeholder: run `art_audit.py`, and list what is left as one closing art request.
- Window and scale checks at 1080p, 1440p, 4K and Mac Retina.
- **Exit:**
  - No placeholder art in the audit.
  - The T13 screenshot set is approved by Mark.
  - No text is clipped at any supported text size (checked by T12).

### 7.3 Sound
- The sound is barely started: `scripts/audio` is 106 lines, and the reviews flagged "no sound effects".
- Following the Bible's Long Dark note:
  - footsteps by ground type
  - wind by weather
  - fire, doors, tools, UI clicks
  - an ambience bed for each area
  - music by area, season and night
- Write one sound request to match the art requests.
- **Exit:** every player action that changes the world has a sound, and each area has its own ambience.

### 7.4 Story and systems polish
- Read through every player-facing line for voice: the Phase 7 Voice Guide and the Townsfolk Voice Sheets.
- Make the message feed calm and readable. It has been a complaint 5 times. T8 has a rate rule.
- Economy: what money buys over the year (the Phase 6 targets).
- Badges: show how close you are to each.
- Clear any remaining "Open design questions" that touch year one: the town's name, how the last ranger's story ends, how far romance goes, and whether a controller is wanted. Each gets a suggested answer for Mark.
- **Exit:** the Open Questions file has nothing marked "needed by year one".

### 7.5 Robustness for players
- Release exports are built with debug tools behind a flag. **F1 is off for friends; F9 becomes the friends' report tool (7.6).**
- The error log writes to `user://logs/`. On a crash or script error, the next launch offers "send a report about last time?".
- Save `.bak` recovery is offered on the title screen if the main save won't load (built in O5).
- **Exit:** T11 soak runs 30 game days × 5 seeds with no errors, and a forced crash test produces a sendable report.

### 7.6 The friends' bug-report and suggestion tool
- One in-game screen, opened by F9 or from pause, for **a bug or a suggestion**.
- What a report holds:
  - a title
  - notes
  - the screen as it was
  - optionally the save and the log, with a tick box that is on for bugs and off for suggestions
  - version, platform and place in the game, added automatically
- It posts to the tracker on Mark's web server, with a key for each friend. Reports wait in `user://reports/` and retry if the server can't be reached.
- The tracker grows a "from friends" view and a "suggestion" kind. It is the same `server.py`, moved to the server, with login added.
- **Exit:** a report from a release build on another network arrives with its picture and save, and an offline report arrives on the next launch.

### 7.7 Build and export pipeline
- One command, `python tools/release.py`:
  - runs the gate tier
  - exports Windows and **macOS** (a macOS preset is added; today only Windows exists)
  - zips both
  - writes `build_info.json` and `version.json`
  - writes release notes from the README changelog
- In-game update check: the title screen reads `version.json` from the server and shows "a new version is ready, here's the link". It never downloads or installs by itself.
- **Exit:**
  - One command produces both builds and the manifest.
  - Both builds boot on a clean machine of each kind.
  - The update notice shows when the version differs.

### What I'd add
- **Ship the Ranger Wiki to friends**, served from the same server with the spoiler blocks kept. It already exists and is checked.
- **Several save slots** before friends play, so one person can try things.
- **Credits** and a short "about this build" page.

**Phase 7 exit:**
- All the stream exits are met.
- The full suite is green on the release export, not only in the editor.
- Mark would hand it to a friend.

---

## Phase 8: Rollout to friends (outline only)

Planned in detail after Phase 7. Known so far:
- Hosting is on Mark's web server.
- Still to decide then: whether to make the source repo private, Mac signing ($99/yr Apple account versus a one-time "right-click → Open" for friends), the friends list and their keys, and how often builds go out.

---

## Open decisions (each with a suggested answer)

| # | Question | Needed by | Suggested |
|---|---|---|---|
| 1 | Make the public GitHub source repo private? | Phase 8 | Yes. It holds spoilers, raw art and design docs. |
| 2 | Getting back to town from the far areas (Region spec Q6) | Before Area 4 | The handcar along the line, plus the cart on Station Road. No new fast travel. |
| 3 | Balance targets (hours per area, money curve, collapse rate) | Phase 6 start | Year one is about 26 h (Bible), shared out as Area 1 ~3 h, Areas 2–6 ~3.5–4.5 h each, with the rest as town and free play |
| 4 | The cave in v1? | End of Phase 5 | Decide after Batch B, as above |
| 5 | Version numbers for this road | Phase 1 | 0.11 = safety net, 0.12 = overhauls, 0.13–0.15 = areas, 0.16 = year one, 0.17 = polish. Mark's "1.0 = all phases" rule stands, so the friends' build is 0.17.x and called "v1" by name only. |
| 6 | Controller support in v1? | Phase 7 | No. Keyboard and mouse, as the Bible says. |
