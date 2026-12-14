# Strange Ranger: notes for the lab (Claude)

Godot 4.7.2 game: a park-ranger life in a strange forest, built in phases for Mark (the designer). Read this first in every chat. Durable rules live here; memory holds only recent state and decisions.

The plan of record is [ROADMAP.md](ROADMAP.md) (road to v1) and [TESTING_PLAN.md](TESTING_PLAN.md) (the whole-game test suites T1-T13). The design is `docs/Game Bible.md` plus Mark's specs in `docs/`.

**The order (14 Dec):** finish the content and year one first, then lock the design, then overhaul the insides, and only then polish. Don't polish anything (fonts, UI frames, sound, tips, the voice pass) before ROADMAP Phase 7. If something looks like polish, it waits.

## Systems map: extend these, don't add new ones

Before proposing a new system, find its owner here and name in the spec the system being extended. A new file or layer needs a reason written in the spec. The talk system was rebuilt 5 times into ~8 layers because new work didn't extend the old.

| System | Owner (code) | Data |
|---|---|---|
| Wiring, clock, save hooks (too big: O3 splits it) | `scripts/game/game_session.gd` | `data/tuning/` |
| Jobs and job steps (typed steps, progress derived) | `scripts/game/jobs.gd`, `regions.gd`, `far_sites.gd` | `jobs`, `job_steps`, `job_spots`, `job_templates`, `region_sites`, `sites` |
| Talk, favors, hearts (O4 makes this one pipeline) | `scripts/town/convo.gd` (Convo: shows) + `ledger.gd` (TownLedger: who is here); `talking.gd`, `favors.gd`, `meeting.gd`, `heart_events.gd`, `slow_time.gd`, `weird.gd` | `dialogue`, `talk_people`, `topics`, `town_favors`, `invitations`, `routines` |
| Town, shops, festivals | `scripts/town/town.gd`, `shops.gd`, `festivals.gd`, `town_check.gd` | `town_places`, `town_interiors`, `shops`, `festivals`, `calendar_events` |
| Where the ranger is (five variables today: O2 makes one `Place`) | `game_session.gd`, `scripts/buildings/interior.gd` | `places`, `town_places` |
| Saves (version 2, repaired on load: O5 makes v3) | `scripts/save/save_system.gd` | — |
| Time and light | `scripts/time/clock.gd`, `daylight.gd`, `scripts/game/year.gd` | `weather_*` |
| Needs and wellbeing | `scripts/needs/` | `wellbeing_*`, `foods`, `recipes` |
| Park, money, visitors | `scripts/park/` | `facilities`, `income_sources`, `visitor_types` |
| Creatures and wildlife | `scripts/living/` | `creatures`, `animals`, `spoiler_creatures` |
| UI screens (sheets on the clipboard; O6 makes a screen stack) | `scripts/ui/` | `text` |
| Content loading | `scripts/core/content.gd` (ContentDB) | all of `data/content/*.json` |
| World bake | `tools/bake_world.py`, `bake_region.py`, `bake_town.py` | `data/world/` |

Content tables are written by a chain of `tools/gen_*.py` scripts. Each one runs the one before it, and the newest tops the chain (see memory). Add a change as a new gen script on top: **one per area**, and tracker fixes go into that area's script, not a new one per batch. Never hand-edit generated rows the chain will overwrite. O1 in ROADMAP retires the chain.

## Commands

- Run the game: `C:\Godot\Godot_v4.7.2-stable_win64.exe --path .`
- All tests (data, bake, wiki, Godot headless; about 9 min): `python tools/run_tests.py`
- One test file: `python tools/run_tests.py <filter>`. Tiers `--tier fast|gate|nightly` arrive with TESTING_PLAN T1.
- Data check only: `python -I tools/check_data.py`
- Wiki: `python tools/gen_wiki.py`, checked by `tools/check_wiki.py`
- Play-test exe: `--export-debug "Windows Desktop" export/StrangeRanger.exe`, zip it to `export/StrangeRanger.zip`, then write `export/build_info.json`. Never upload the zip.
- Tracker: `tools\tracker\start_tracker.bat` (port 8080). Items are in `tracker_data/items.json`.

## How a job runs

1. **Spec.** Questions come with suggested answers. Build on the suggested answers unless a question truly blocks.
2. **Acceptance lines.** Every spec or build plan ends with an **Acceptance** list in WHEN / IF / MUST form, and each line names the test or sweep that proves it. See TESTING_PLAN "Spec acceptance lines". Mark sees the list when he approves.
3. **Build.** Area tests first, then content, with placeholder art if the art isn't in yet.
4. **Review.** For a phase or area build, before the release commit, a fresh read-only review subagent (Sonnet) gets the diff and the Acceptance list. It runs the full suite (the gate tier once it exists) and reports pass or fail for each line. It never edits. Fix what it finds, then run it again. Small tracker fixes skip this step: run the related tests and take one screenshot.
5. **Commit.** Bump `config/version` in project.godot. The last number counts every build and runs past 9. The middle number follows ROADMAP's map: 0.11 = Areas 2–3, 0.12 = Areas 4–5, 0.13 = Area 6, 0.14 = year one and the lock, 0.15 = overhauls, 0.16 = polish (the friends' "v1"). Then:
   - add a README version-history entry
   - update `docs/dev_plan.json` (now, next, updated, stage statuses)
   - run `gen_wiki.py`
   - stage your own files by name, never `git add -u` or `-A`; if another session's edits are in the folder, don't export
   - push to origin main
6. **Tell Mark.** Email typewritermark@gmail.com with screenshots, any art request, and a "what to test" list of 3-5 plain steps. Never attach the zip.

## Working rules

- One chat per job. Batch tracker fixes ("fix the tracker"). Tracker items have 3 lines; ask if one is unclear.
- Quick estimates come from tuning arithmetic, not simulations.
- When a lesson keeps coming back, put it here, not in a new memory.
