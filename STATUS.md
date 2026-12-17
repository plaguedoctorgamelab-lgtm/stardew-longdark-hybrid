# Strange Ranger: status

The single source of truth for where the game stands. The lab rewrites it at the end of every session. Read-only page on the home network: **http://192.168.50.209:8090** (or **http://astroboy:8090**).

## At a glance

| | Now |
|---|---|
| Milestone | **M0: Stabilize and Map**, started 17 Dec 2026 |
| Gate | **M0: 2 of 7** pass, 2 partly |
| Build health | (amber) Tests pass (936 passed, 0 failed, 17 Dec), but 12 tests print hidden script errors that are excused as known (#174) |
| Feature freeze | **On** since 17 Dec 2026. Blocker bugs only (crash, lost save, stuck favor) |
| Build | 0.11.5 (17 Dec): the bouquet blocker fixed. The last feature build was 0.11.3 |
| Last update | 17 Dec 2026 |

## The road

The milestones proposed in the research report. The milestone list is settled at M0 step 7.

| Milestone | Status | Progress |
|---|---|---|
| M0 Stabilize and map | now | 2 of 7 |
| M1 Skeleton | next | |
| M2 Vertical season | later | |
| M3 Feature complete | later | |
| M4 Content complete | later | |
| M5 Release candidate | later | |

## M0 steps

| # | Step | Status |
|---|---|---|
| 1 | Freeze | done |
| 2 | Pillars | done |
| 3 | Inventory | done |
| 4 | Review the map | now |
| 5 | Safety net | next |
| 6 | Close or cut 2b, 3, 4 | later |
| 7 | Re-order into M1 | later |

## Waiting on Mark

Questions 1 to 10 are answered (17 Dec). Mark is reviewing the system map and the problems list in the design chat, top five problems first, and will send back decisions.

## Now and next

- **Now:** step 4, Mark's review of the map. The drafts now include the older talk rules still running under Town Talk (27 found, 5 still decide something on their own) and a pillar note on every system.
- **Next:** step 5, the safety net, starting from `TESTING_PLAN.md` (T1 to T13) and the Player Bot (built content only).
- **Then:** step 6, close or cut phases 2b, 3 and 4.

## Milestone gate (M0)

| | Gate item | Evidence |
|---|---|---|
| [x] | The pillars are written, and every spec is tagged with the pillar it serves | Pillars and core loop in `docs/Game Bible.md` (Mark, 17 Dec); 17 specs tagged in `docs/M0 Stabilize and Map.md`, the other 14 in "Specs in the repository only" below (agreed 17 Dec) |
| [~] | The system map lists every system, and a test confirms the map and the game match | Draft written 17 Dec: `docs/SYSTEM_MAP.md` (96 systems and pipelines). Waits for Mark's review (step 4); no map test yet |
| [ ] | Every duplicate is merged or has a decision record | `docs/M0_problems_found.md` lists 24 problems, ranked; decisions come at step 4 |
| [~] | Automatic checks run on every change and block a broken build: tests, content checker, save test, year-one simulation, rule scans | Partly: `tools/run_tests.py` runs tests and the data check, but only when the lab runs it; nothing blocks a commit yet; no save round-trip, year-one simulation or rule scans (step 5) |
| [ ] | Phases 2b, 3 and 4 marked done against the definition of done, or cut | Step 6. Until then 2b, 3 and 4 are **not signed off** |
| [ ] | The parked specs re-ordered into the M1 list | Step 7. `ROADMAP.md` folds into the milestone list at step 4 and is then retired |
| [x] | The status page is live and current | `tools/status/server.py`, port 8090, starts at log-on |

## Queues

The tracker keeps one mixed list today; splitting it into the four queues is part of M0.

| Queue | Count | Top items |
|---|---|---|
| Bugs | 1 open, 0 blockers | #174 hidden script errors in old tests. The bouquet blocker was fixed in 0.11.5 |
| Tuning | 0 | |
| Polish | 1 | Graphics Polish spec (Mark's tag) |
| Ideas (parked) | 2 | the Northern Line spec (Area 3); the Locations Proposal's unbuilt sites (#155, closed 17 Dec) |

## Health

| Check | Result |
|---|---|
| Tests | (amber) Full run 17 Dec after the bouquet fix (`python tools/run_tests.py`, 15 min): **936 passed, 0 failed**. 12 tests in 4 files (`test_choice_0106`, `test_look`, `test_talking_s1`/`s23`, `test_town_engine`) print 6,135 script-error lines, excused by `tests/known_failures.json` under #174 |
| Data check | (green) Passed: 58 tables, 7,334 rows. Bake, area-wall and wiki checks passed (780 pages, 0 problems) |
| Year-one simulation | (red) Not built yet. The Player Bot (0.11.2) plays from a new game on demand and has reached half of Lantern Meadows; it is not a year run. It counts as safety-net work (step 5) |
| Architecture audit | (amber) First inventory 17 Dec (read-only, from the code; the game was not run): 96 systems, 24 problems. Not yet reviewed |
| Rule scans | (red) None yet (step 5) |

## Parked specs

Frozen on 17 Dec 2026. Built code stays as it is and gets blocker fixes only; step 7 decides each one: keep, fold into the Town Foundation, or rework.

| Spec | Built? | Where it sits now (Mark's tags, 17 Dec) |
|---|---|---|
| Talking and Favors Spec | All five stages built (0.10.11 to 0.10.13) | Parked; Neighbors |
| Town Engine Spec | Built (0.10.22) | Parked; fold into the Town Foundation (Facts, Conditions, Actions) |
| First Days Spec | Built (0.10.25) | Parked; Your day · Forgiving |
| Dialog Rework Spec | Built (0.10.27) | Parked; to be retired, superseded by Town Talk |
| Townsfolk Talk Spec | Built (0.10.36) | Parked (added 17 Dec) |
| Town Talk Spec | Built (0.10.39) | Parked; the one set of talk rules |
| Northern Line spec (Area 3) | Not written | Ideas queue |

## Specs in the repository only

Specs in `docs/` that aren't in the Design Documents. Worked out from Mark's tag table and the tabs he has sent, so it may need correcting. Step 4 decides where specs live from now on (one home only). Pillars from Mark's tags (question 8, agreed 17 Dec).

| Spec in `docs/` | Pillar | Build status |
|---|---|---|
| Phase 5 Spec | Weird | Built (5a, 0.8.0; fixes 0.8.1, 0.8.2) |
| Phase 5b Spec | Weird | Built (0.8.4) |
| Phase 6 Spec | Big park | 6a built (0.9.0); never signed off |
| Phase 6b Spec | Big park | Built (0.9.10 to 0.9.15); play test not signed off |
| Phase 6c Spec | Big park · Weird | Built (0.9.17); play test not signed off |
| Split Station Spec | Your day | Built (0.9.3) |
| Improvements Spec | Your day | Built (0.9.4 to 0.9.7) |
| Locations Proposal | Big park | A proposal; built as Region Development. #155 closed |
| Region Development Spec | Big park | Phase one built (0.10.48); later stages not started |
| Hollowpine Woods Spec | Big park | Built (0.11.0) |
| Site Jobs Rework Spec | Big park · Forgiving | Built (0.11.3); Mark's play test still to come |
| Townsfolk Talk Spec | Neighbors | Built (0.10.36); parked, superseded by Town Talk |
| Player Bot Spec | Machinery | Built (0.11.2); safety-net work, built content only |
| Ranger Wiki Spec | Machinery | Built (0.10.41) |
| Phase Two Spec (draft) | | An early draft (15 Nov), replaced by Phase 2a and 2b |
| Talking and Favors Spec (draft) | | An early draft (3 Dec), replaced by the final spec |
| `jobs_spec.md`, `jobs_snapshot.md` | | The lab's notes for the Jobs Spec; not specs |
| Town Talk Systems Overview, Townsfolk Voice Sheets, Phase 7 Voice Guide | | Writing guides and an overview, not build specs |

## Recent changes

- 17 Dec: 0.11.5, a blocker fixed (Mark's answer 10): the bouquet is given through Give…, accepted at 8 hearts, so romance can start again. A test proved it broken first. Mark's answers 7 to 10 in; every spec now has a pillar (gate item 1 passes); the repository-only specs are listed.
- 17 Dec: the inventory drafts gained Mark's two asks: 27 older talk rules under Town Talk (section 4 of the problems list) and a pillar on every map row. The bouquet can't be given (question 10).
- 17 Dec: Mark answered questions 1 to 6 and sent the pillars. Townsfolk Talk parked too; Mark's 0.11.3 play test goes ahead; #155 closed (the proposal was built as Region Development, nothing half-done); `ROADMAP.md` to fold into the milestone list then retire; `TESTING_PLAN.md` starts the safety net; 0.11.x through M0. Mark's current Game Bible, Roadmap, M0 tab and research report stored in `docs/`. The status page now draws the road.
- 17 Dec: M0 step 3, the inventory: draft system map and problems-found list, read-only (no change to the game).
- 17 Dec: M0 starts. The freeze is on; STATUS.md and this read-only status page are up (0.11.4, no change to the game).
- 17 Dec: UI style guide written from Mark's reference pictures (docs only).
- 16 Dec: 0.11.3, the Site Jobs Rework with Art Request 45 (#170 to #173).
