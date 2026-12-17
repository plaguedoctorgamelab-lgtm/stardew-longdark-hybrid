# Strange Ranger: status

The single source of truth for where the game stands. The lab rewrites it at the end of every session. Read-only page on the home network: **http://192.168.50.209:8090** (or **http://astroboy:8090**).

## At a glance

| | Now |
|---|---|
| Milestone | **M0: Stabilize and Map**, started 17 Dec 2026 |
| Gate | **M0: 1 of 7** pass |
| Build health | (amber) Tests pass (935 passed, 0 failed, 17 Dec), but 12 tests print hidden script errors that are excused as known (#174) |
| Feature freeze | **On** since 17 Dec 2026. Blocker bugs only (crash, lost save, stuck favor) |
| Build | 0.11.4 (17 Dec, no change to the game; the last feature build was 0.11.3) |
| Last update | 17 Dec 2026 |

## Waiting on Mark

1. **Four "parked" specs are already built.** Town Engine (0.10.22), First Days (0.10.25), Dialog Rework (0.10.27) and Town Talk (0.10.39) are in the game, and all five stages of Talking and Favors were built (0.10.11 to 0.10.13). *Suggested answer:* "parked" means the built code stays as it is, gets no more changes except blocker fixes, is mapped in the inventory like everything else, and step 7 decides for each one: keep, fold into the Town Foundation, or rework.
2. **Townsfolk Talk Spec (built 0.10.36) is not on the parked list.** It is part of the same talk family. *Suggested answer:* park it too.
3. **Work that the freeze stops:** your 0.11.3 play test, teaching the Player Bot the new site jobs, the Northern Line spec (Area 3), and tracker #155 (Locations, in progress). *Suggested answer:* your 0.11.3 play test can still happen and any blockers it finds get fixed; the rest moves to the Ideas queue until M1.
4. **Two plans now overlap.** The repository's `ROADMAP.md` (areas, year one, overhauls O1 to O6, polish) and `TESTING_PLAN.md` (suites T1 to T13) were written before M0. *Suggested answer:* M0 comes first and decides the order; the two files stay as reference, unchanged, and the lab proposes in step 4 how they fold into the milestone list.
5. **Old phases' status.** The tracker's Dev page shows phases 3 and 4 as "done", but they were never signed off against a definition of done. *Suggested answer:* this page shows 2b, 3 and 4 as "not signed off" until step 6.
6. **Version numbers during M0.** *Suggested answer:* M0 work stays on 0.11.x (this is 0.11.4); the middle number moves again at M1.

## Now and next

- **Now:** step 3's drafts are ready for Mark: `docs/SYSTEM_MAP.md` and `docs/M0_problems_found.md`.
- **Next:** step 4, Mark and Claude review the map in plain English and decide each duplicate; and step 2, the pillars.
- **Then:** step 5, the safety net (tests that block broken builds, the save round-trip, rule scans, the year-one simulation).

## Milestone gate (M0)

| | Gate item | Evidence |
|---|---|---|
| [ ] | The pillars are written, and every spec is tagged with the pillar it serves | Not started (step 2, Mark and Claude) |
| [~] | The system map lists every system, and a test confirms the map and the game match | Draft written 17 Dec: `docs/SYSTEM_MAP.md` (96 systems and pipelines). Waits for Mark's review (step 4); no map test yet |
| [ ] | Every duplicate is merged or has a decision record | `docs/M0_problems_found.md` lists 24 problems, ranked; decisions come at step 4 |
| [~] | Automatic checks run on every change and block a broken build: tests, content checker, save test, year-one simulation, rule scans | Partly: `tools/run_tests.py` runs tests and the data check, but only when the lab runs it; nothing blocks a commit yet; no save round-trip, year-one simulation or rule scans (step 5) |
| [ ] | Phases 2b, 3 and 4 marked done against the definition of done, or cut | Step 6 |
| [ ] | The parked specs re-ordered into the M1 list | Step 7 |
| [x] | The status page is live and current | `tools/status/server.py`, port 8090, starts at log-on |

## Queues

The tracker keeps one mixed list today; splitting it into the four queues is part of M0.

| Queue | Count | Top items |
|---|---|---|
| Bugs | 1 open, 0 blockers | #174 hidden script errors in 7 old tests (found by the new test runner) |
| Tuning | 0 | |
| Polish | 0 | Waits for Phase 7 of the roadmap, by the 14 Dec order |
| Ideas (parked) | 3 | #155 Locations (in progress when frozen); the Northern Line spec (Area 3); teaching the Player Bot the new site jobs |

## Health

| Check | Result |
|---|---|
| Tests | (amber) Full run 17 Dec (`python tools/run_tests.py`, 21 min): **935 passed, 0 failed**. 12 tests in 4 files (`test_choice_0106`, `test_look`, `test_talking_s1`/`s23`, `test_town_engine`) print 6,135 script-error lines, excused by `tests/known_failures.json` under #174 |
| Data check | (green) Passed: 58 tables, 7,334 rows. Bake, area-wall and wiki checks passed (780 pages, 0 problems) |
| Year-one simulation | (red) Not built yet. The Player Bot (0.11.2) plays from a new game on demand and has reached half of Lantern Meadows; it is not a year run |
| Architecture audit | (amber) First inventory 17 Dec (read-only, from the code; the game was not run): 96 systems, 24 problems. Not yet reviewed |
| Rule scans | (red) None yet (step 5) |

## Parked specs

Frozen on 17 Dec 2026, unchanged, to be put in order at step 7.

| Spec | Built? | Where it sits now |
|---|---|---|
| Talking and Favors Spec | All five stages built (0.10.11 to 0.10.13) | Parked; any unbuilt parts wait for M1 |
| Town Engine Spec | Built (0.10.22) | Parked; re-ordered at step 7 |
| First Days Spec | Built (0.10.25) | Parked; re-ordered at step 7 |
| Dialog Rework Spec | Built (0.10.27) | Parked; re-ordered at step 7 |
| Town Talk Spec | Built (0.10.39) | Parked; re-ordered at step 7 |
| Northern Line spec (Area 3) | Not written | Ideas queue until M1 |

## Recent changes

- 17 Dec: M0 step 3, the inventory: draft system map and problems-found list, read-only (no change to the game).
- 17 Dec: M0 starts. The freeze is on; STATUS.md and this read-only status page are up (0.11.4, no change to the game).
- 17 Dec: UI style guide written from Mark's reference pictures (docs only).
- 16 Dec: 0.11.3, the Site Jobs Rework with Art Request 45 (#170 to #173).
- 16 Dec: 0.11.2, the Player Bot and the found-keys fix (#168, #169).
- 16 Dec: 0.11.1, Mark's music for each area and the town.
