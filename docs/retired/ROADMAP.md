# Strange Ranger: Road to v1 (retired)

> **Retired 18 Dec 2026 at M0 step 7 (Mark).** Kept for its history only. The milestones are in `STATUS.md`; M1's plan, with the six overhauls O1 to O6 carried over from here, is `docs/M1 Foundation.md`.

Written 12 Dec 2026 at 0.10.48. **Reordered 14 Dec 2026 at 0.10.52.** Detailed test specs are in [TESTING_PLAN.md](TESTING_PLAN.md).

This roadmap takes the game from Lantern Meadows (Area 1, built) to **v1**: a private build for Mark and a few friends, never public. It replaces the order of work in `docs/Roadmap.md`; that file's steps for running a phase still hold.

---

## The rule behind the order

**Nothing gets polished, or rebuilt inside, while it may still change.**

The first version of this plan froze content and did the test net and the overhauls first. We weren't ready for that. The design is still moving: the bridge gate changed Mark's spec answer, and talk was redesigned five times. Overhauling a system whose design changes next month is wasted work. Polishing a screen, a line or a sound that gets cut is wasted too.

So the order is:
1. **Finish what the game is.** Build Areas 2–6 and year one, and play them, with a light test net that grows alongside.
2. **Lock the design.** Mark signs off a list of what is settled.
3. **Rebuild the insides** of the settled systems, under the full test net.
4. **Only then polish** what we know is staying.

---

## Why we keep plugging holes

The repo shows four causes. The plan still answers all four, but some of the fixes now come after the design lock.

1. **Tests are filed by release, not by system.** There are 890 tests in 93 files, most named after a tracker batch. None says "every job in the game can be finished". *Now:* acceptance lines in every spec, plus the job sweep built with Area 2.
2. **The same bugs keep coming back.** 153 tracker items: talk, favors and hearts 34; job steps 23 (#11/#68/#77 were the same bug three times); clock and town hours 11; stuck, doors and location 13. *Now:* the light net. *After the lock:* the overhauls.
3. **The code has outgrown its shape.** `game_session.gd` is 7,266 lines, 19 generator scripts follow three overwrite rules, the ranger's location sits in five variables, and saves are repaired on load. *After the lock:* overhauls O1–O6.
4. **Failures are silent.** A missing content row returns `{}`, and there's no error log in play. *Now:* T1 plumbing makes them loud.

---

## Decisions

| Decision | Answer |
|---|---|
| Freeze | **None.** Content goes on; Stage 2 (Hollowpine) is next. (14 Dec) |
| Order | Content and year one → design lock → overhauls → polish. (14 Dec) |
| v1 content | All six Region Development areas (31 sites). The cave is decided after play test Batch B. |
| Saves | Before v1, an overhaul may require a new game. Old saves and the F9 fixture saves can be retired. |
| Play tests | Mark plays in two batches: after Areas 2–3, and after Areas 4–6. He can still look at any build in between. |
| Hosting (later) | Mark's own web server (Python + PHP), not itch.io. |
| Rollout detail | Deferred until after polish. |

For the record: the source repo on GitHub is public (open decision 1).

---

## The phases at a glance

| # | Phase | Size | Gate to leave it |
|---|---|---|---|
| 1 | Areas 2–3, with the light net | L | Area gates pass, then **play test Batch A** |
| 2 | Areas 4–5 | M | Area gates pass |
| 3 | Area 6 and the cave decision | M | Area gate passes, then **play test Batch B** and the cave decision |
| 4 | Year one complete and balanced | M | Year one plays from first day to first review |
| 5 | **Design lock** | S | Mark signs the lock list |
| 6 | Overhauls and the full net | L | Suite green on the new code, with nothing lost |
| 7 | v1 polish | L | Mark would hand it to a friend |
| 8 | Rollout to friends | S | Outline only |

---

## What counts as polish (held until Phase 7)

These wait because they are wasted if the thing underneath changes:
- the pixel font, UI frames in the area-sign style, and moving layouts to Containers
- sound and music
- onboarding tips, the control card and reducing the keys
- the Settings screen
- the voice read-through of every line
- message-feed tuning, badge progress, credits
- the friends' report tool, release builds and the update check

These are **not** polish and go on as now:
- each area's art (art requests per area, as now)
- tracker fixes, crash fixes and blockers
- tests

---

## The light net (built in Phase 1, alongside Stage 2)

Only the parts that pay off on every area, and that don't depend on code we'll rebuild later:

1. **Acceptance lines in every spec** (TESTING_PLAN, "Spec acceptance lines"), checked by the review step before each release commit.
2. **T1 plumbing:**
   - error-log scan (any `SCRIPT ERROR` fails the run)
   - fail fast on content errors
   - boot `main.tscn` headless
   - the recent-events log
   - test tiers `fast` and `gate`
3. **T6 static soft-lock check** (Python, over the content tables): every job reachable from a new game, every needed item obtainable, every seasonal job with a window.
4. **T2 bot and T3 job sweep:** every job, old and new, finished by a player-legal bot. This is the biggest recurring bug class, and every area adds jobs.
5. **One gen script per area, not one per fix batch** (approved 14 Dec). The content chain stays until O1, but it stops growing a link per tracker batch.

The rest of the net (T4 talk sweep, T5 world sweep, T7 saves, T8 year sim, T10–T12) is built in Phase 6, against the rebuilt systems. Building it now means writing it twice.

---

## Phases 1–3: Finish the locations

**Goal:** build Areas 2–6 from the approved Region Development Spec, one area at a time.

### The area gate (the same for every area)

1. The acceptance lines in the area's spec all pass.
2. The T6 static check passes, with the area's jobs in the graph.
3. The T3 job sweep: every job in the game, the new ones included, is finished by the bot.
4. The error log is clean and the full suite is green.
5. The review step passes (CLAUDE.md, "How a job runs").
6. A screenshot set is made for the batch play test.

Reachability in every season, the world sweep, the golden path and balance join the gate in Phase 6, when those suites exist.

### How each area runs
- Areas are walled off (15 Dec, tracker #167): each spec puts its exit gate on its wall, and `tools/check_area_walls.py` proves the gate is the only way in.
- Hollowpine Woods (Area 2) is built once Mark's art is back, not with placeholders first (15 Dec).

1. Write the spec with acceptance lines, and the art request.
2. Build with placeholders: the area's tests first, then content.
3. Gate.
4. Art drops in.
5. Gate again.
6. Email Mark a short status.

### Phase 1: Areas 2 and 3, with the light net
- **Light net first weeks:** acceptance lines, then T1, then T6, then T2/T3, built while Stage 2 is specced and its art is drawn.
- **Area 2, Hollowpine Woods (H1–H5):**
  - the sap camp (a seasonal craft)
  - the kiln, which gives the bridge irons for Mend the bridge (the bridge gate, step 2)
  - Cedar Knob tower and its radio
  - Star Tarn (a collection over several nights)
  - Hollowpine Halt
- **Area 3, the Northern Line (N1–N5, N6 as a sealed door only):**
  - the railway and railbed clearing
  - the Ridge Cutting, the trestle and the signal lamp
  - **the ghost train** event, with its badge
  - the radio working from towers
- **Exit:** both area gates pass. Then **play test Batch A**: Mark plays Areas 1–3, and the fixes are made before Phase 2.

### Phase 2: Areas 4 and 5
- **Area 4, Skull Lake North (K1–K3):** Hemlock Siding home, the handcar (rideable once the line is clear), and the cable ferry.
- **Area 5, Skull Lake South (S1–S6):**
  - the Patrol Hut cache, the barrens replant and the trailhead register (overdue hikers)
  - the ford stones, lookout duty, and the suspension bridge
- **Decision needed before Area 4:** "Getting back to town" (open decision 2).
- **Exit:** both area gates pass.

### Phase 3: Area 6 and the cave decision
- **Area 6, River and Swamp (R1–R6):** the moose lick, footbridge piers, the peat, the boardwalk, the stilt shack's spring-flood upkeep, and Lantern Hummock, which ends with the cave rumour.
- **Exit:** the area gate passes, then **play test Batch B**: Mark plays Areas 4–6.
- **Then the cave decision.** It is in v1 only if the gate and Batch B are clean and Mark wants it. Otherwise it's the first thing after v1.

---

## Phase 4: Year one complete and balanced

**Goal:** prove the whole year works as one game, not as 31 sites. Gameplay may still change here; this is the last phase where it should.

Content checks from the Game Bible's year one:
- the three mysteries can be finished: the last ranger's pages, the lighthouse and the wandering signs
- the yearly review fires and can be retried
- park status rises through every band
- badges can be earned
- festivals run all year
- "missed things come back" holds for every dated event

The work:
- **Golden path (T9):** a bot plays day 1 to the first yearly review, with a stall detector.
- **Balance:** Mark signs targets in `tests/balance_targets.json` (open decision 3), and `tuning.json` is tuned to meet them.
- **Open design questions** that touch year one get answered (`docs/Open Questions.md`): the town's name, how the last ranger's story ends, how far romance goes, whether a controller is wanted. Each gets a suggested answer for Mark.

**Exit:** the year-one bot reaches the review, balance is within targets, and Open Questions has nothing marked "needed by year one".

---

## Phase 5: Design lock

**Goal:** agree what is settled, so the overhauls and polish build on solid ground.

- The lab writes a **lock list**, one line per system: jobs, talk and favors, town and shops, places and travel, saves, UI screens, economy, each area.
- Each line says "settled" or names what is still open.
- Mark signs it. After the lock, a design change needs a reason, a note in the lock list, and a check on what it undoes in Phases 6–7.

**Exit:** the lock list is signed, and nothing on it is open.

---

## Phase 6: Overhauls and the full net

**Goal:** rebuild the insides of the settled systems, under a whole-game test net, so v1 doesn't keep producing the same bugs. Each overhaul is behavior-neutral unless it says otherwise, and a new game is allowed after each one.

**First, the rest of the net:** T4 talk sweep, T5 world sweep, T7 saves, T8 year sim, T10 balance sims and T11 soak, written against today's code so each overhaul is checked against them. T12 UI smoke comes with O6.

They are done in this order.

### O1. One content pipeline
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

### O2. One location model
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
- Jobs' "typed steps in data", which the jobs rework already did (game Phase 4, Nov)

**Phase 6 exit criteria:**
- O1–O6 are done.
- The full area gate (TESTING_PLAN, "Area gate") passes for all six areas.
- The whole suite is green, nightly included.
- The old per-release test files are folded into the system sweeps or deleted with a note of what replaced them.
- Mark gets one short build of "the same game, new insides" to confirm nothing he loves changed. That is a quick look, not a full play test.

---

---

## Phase 7: v1 polish

Work these in parallel streams. Each stream has its own exit criteria.

### 7.1 First-time player onboarding
- First Days (0.10.25) is the base. Polish the first hour so it **never gets a new player lost**, a lesson from phase one.
- **Reduce the controls.** The simulated reviews said there were too many keys and menus. Fold E/R, B, K, L and O into the patch tabs, so the core keys are WASD, X, C, E, M, J and Esc. Show a one-page control card on first launch, and again from pause.
- Contextual tips appear the first time each system is met (first tool, first job, first night, first storm, first town visit), are shown once, and can be turned off.
- **A Settings screen**, which is missing today: volume, text size, full screen or window, key rebinding, and tips on or off.
- **Exit:** a friend who has never seen the game finishes First Days with no outside help. Test this with one friend before rollout, by watching or by a written report.

### 7.2 Graphics and UI
- **Build to the [UI style guide](docs/ui/ui_style_guide.md)** (17 Dec, from Mark's reference pictures): one kit, one pixel font in two sizes, keepers on shop sheets, the Morning note. Its Acceptance list is this stream's checklist.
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
- Economy: what money buys over the year (the Phase 4 targets).
- Badges: show how close you are to each.
- **Exit:** every line has had a voice read-through, and the feed meets T8's rate rule.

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
| 3 | Balance targets (hours per area, money curve, collapse rate) | Phase 4 start | Year one is about 26 h (Bible), shared out as Area 1 ~3 h, Areas 2–6 ~3.5–4.5 h each, with the rest as town and free play |
| 4 | The cave in v1? | End of Phase 3 | Decide after Batch B, as above |
| 5 | Version numbers for this road | **Approved 14 Dec** | 0.11 = Areas 2–3, 0.12 = Areas 4–5, 0.13 = Area 6, 0.14 = year one and the lock, 0.15 = overhauls, 0.16 = polish; the friends' build is 0.16.x, called "v1" by name. This replaces the older map that kept 0.11–0.14 for the later regions (Phases 8–11 of docs/Roadmap.md), which now come after v1. |
| 6 | Controller support in v1? | Phase 7 | No. Keyboard and mouse, as the Bible says. |
| 7 | Do O1 (one content pipeline) early, before the areas? | **Approved 14 Dec** | No. One gen script per area is enough until the lock. Move O1 up only if the chain breaks again. |
