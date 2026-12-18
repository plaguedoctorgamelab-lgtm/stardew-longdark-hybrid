# O1: One Content Pipeline (spec)

The lab's spec, 18 Dec 2026, for Mark's review. M1 Foundation, the first overhaul (`docs/M1 Foundation.md`). It also builds the system map test, which Mark moved here from M0's gate.

- **Pillar served:** Machinery. Nothing the player sees changes. Every later overhaul edits content, so content needs one safe home first.
- **Milestone:** M1 Foundation, overhaul O1.
- **Decisions it builds:** D8 (content is edited where it lives) in full; D6's "words in the text table" part (question 2).
- **Mark's answers (18 Dec):** all four suggested answers taken (one file per table; words in code to zero; delete the old scripts; the #190/#191 tuning batch after O1). **Order:** (1) delete the scripts and the guard, (2) tables from the folder, (3) content errors stop a debug boot, (4) data out of code, (5) words in code, (6) the system map check, (7) data-check rules for the remaining tables, last. A working, tested build is committed after each piece. If Mark's usage runs out mid-piece, the lab stops at the last green commit and leaves a note in STATUS.md saying exactly where to resume. The time box counts lab days. Emails stay to a few lines.
- **Built so far:** see STATUS.md, "O1 progress".
- **Estimate:** **5 lab days.** Mark's rule: stop and ask him at half again over (day 8) or past a week, whichever comes first. The working is under "Estimate" below.

## What the survey found (18 Dec, on 0.11.14)

- **The chain is safe to freeze today.** Run from its top (`python -I tools/gen_site_jobs.py`, 4.6 s), it changed nothing in `data/`. The tables in the repository already are the content, so freezing costs nothing.
- **40 generator scripts** in `tools/`: 25 linked in the chain, 10 helper modules they import, 4 that already refuse to run, and `gen_wiki.py` (which only reads, and stays).
- **The chain writes into about 30 of the 111 tables, and into tuning.** The `text` table has 18 writers; tuning has 11.
- **The table list is kept by hand twice:** `scripts/core/content.gd` (111 tables) and `tools/check_data.py` (58 tables).
- **The data check covers 58 of 111 tables.**
- **Content errors are collected but don't stop the game.** `ContentDB.errors` fills up, and nothing at boot reacts to it.
- **Data hidden in code** (from ROADMAP O1):
  - the world's object types (`OBJECT_TYPES` in `tools/ring_two.py`);
  - the town layout written as Python (`tools/bake_town.py`, 301 lines);
  - invitation timing (`scripts/needs/people.gd`);
  - furniture added to rooms by `game_session.gd` (job spots, placed things and the station's floorboard, around lines 298-331).
- **Words in code:** 42, by today's rule scan.

## Systems used (from `docs/SYSTEM_MAP.md`)

| Row | System | What O1 does to it |
|---|---|---|
| 87 | Content gen chain | Retired. The scripts are deleted; git keeps their history. |
| 3 | Content database (`scripts/core/content.gd`) | Reads the table list from the folder; content errors stop a debug boot. |
| 91 | Data check (`tools/check_data.py`) | Reads the table list from the folder; covers every table. |
| 86 | World bake (`ring_two.py`, `bake_town.py`) | Object types and the town layout move into `data/world/`. The bake must come out byte for byte the same. |
| 42 | Room layouts, and row 1 (game wiring in `game_session.gd`) | The extra room furniture comes from a table, not from code. |
| 70 | People (`scripts/needs/people.gd`) | Invitation timing moves into tuning. |
| 4 | Tuning | Takes the invitation numbers. |
| 90 | Wiki | Unchanged; checked by its own test. |
| 92 | Tests | Run the new checks. |

O1 adds no new system. The one new tool is the system map check (`tools/check_system_map.py`), which belongs with the other checks in row 92.

## Acceptance (each line names the test that proves it)

1. **Given** the repository, **when** the checks run, **then** no generator script remains except `gen_wiki.py`, and nothing can recreate one quietly.
   Proved by `tools/check_retired_scripts.py`, widened from a list of 4 to "no `tools/gen_*.py` but `gen_wiki.py`". It runs on every commit and in every full run.
2. **Given** the content before O1, **when** O1 is done, **then** every table holds the same rows, apart from the data moved in from code.
   Proved by the O1 snapshot in `tools/check_data.py` (a hash of every table and the tuning file, taken at the start of O1; any change fails every commit and full run until accepted by name), and by the full run, the new-game smoke test and the year-one simulation.
3. **Given** a new table file in `data/content/`, **when** the game and the data check start, **then** both load it with no list to edit.
   Proved by `tests/test_o1_content.gd`, which loads a scratch content folder with an extra table, and by `check_data.py`'s self-test.
4. **Given** any table, **when** `check_data.py` runs, **then** the table has a rule: every row has an id, its fields have the right kinds, and every reference to another table points at a real row. The check prints "111 of 111 tables checked" and fails on a table with no rule.
   Proved by `tools/check_data.py`, in every commit and every full run.
5. **Given** a content error (a missing table, a row with no id, a duplicate id, a broken reference), **when** a debug build starts, **then** the game stops at once with a message naming the table and row.
   Proved by `tests/test_o1_content.gd`, using a broken scratch folder.
6. **Given** the world and town bakes, **when** they run from the moved data (`data/world/object_types.json`, `data/world/town_layout.json`), **then** their output is byte for byte what it is today.
   Proved by `run_tests.py`'s bake check (two bakes must match the repository).
7. **Given** a room, **when** it is built, **then** its furniture list is exactly today's, now read from a table.
   Proved by `tests/test_o1_content.gd`, which compares every room against a snapshot, plus the existing room tests.
8. **Given** the people system, **when** an invitation is timed, **then** the numbers come from tuning.
   Proved by the existing invitation tests, and by `check_rules.py`'s numbers count for `people.gd` going down (`--update` records it).
9. **Given** the scripts, **when** the rule scan runs, **then** words in code is **0** (question 2).
   Proved by `tools/check_rules.py`.
10. **Given** `docs/SYSTEM_MAP.md`, **when** the system map check runs, **then**:
    - every file the map names exists;
    - every `scripts/**/*.gd` and every `tools/*.py` is named in some row, or is on a short exempt list that gives a reason for each;
    - the map's table counts match the folder.

    Proved by `tools/check_system_map.py`, in every full run. It must fail first on today's map if anything is already out of date.
11. **Given** someone adding a new site, **when** they follow `docs/How to add content.md`, **then** they know which tables get a row, and `check_data.py` names any table the site is missing from.
    Proved by `check_data.py`, using a scratch site that is missing one row.
12. **Given** O1 is finished, **when** the full suite and the year-one simulation run, **then** both pass, and Mark gets a short check build: "does anything feel different or broken?"

## Out of scope

- **Changing content.** No row changes wording, numbers or ids. O1 moves things; it doesn't tune them.
- **Per-feature content folders** (ROADMAP's `data/content/<feature>/`). See question 1.
- **Numbers in code** beyond invitation timing. That count (759) comes down through O3 to O6, with a short list for Mark at M1's end.
- **`gen_wiki.py`** and the wiki. They only read content.
- **The art cutting and placeholder scripts** (map rows 88 and 89). They write art, not content.

## Questions, each with a suggested answer

1. **One file per table, or per-feature folders?** ROADMAP's O1 planned folders like `data/content/hollowpine/`, so that adding a site touches one or two files. D8 only says content is edited in its table.
   **Suggested answer:** keep one file per table. Folders would mean splitting 111 tables and changing every loader, which adds about 3 days to O1 for something the player never sees. Instead, the how-to page lists the tables a site needs, and `check_data.py` names any that are missing (line 11).
2. **Does O1 also take words in code to zero?** It's D6's text half, and M1's done list needs it.
   **Suggested answer:** yes. There are only 42, some of them developer messages that will become text rows. It's about half a day, and it fits O1 because it's the same work: moving things into tables.
3. **Delete the retired scripts, or keep them in a folder?**
   **Suggested answer:** delete them. Git keeps their whole history, and a kept copy is something someone could run by mistake (D8).
4. **What you'll feel after O1** (your "alternate" rule).
   **Suggested answer:** the tuning batch for #190 (too much trash, and damage and wear start too soon) and #191 (too many animals at the gate, too few in the forest). It's the queue's oldest pair and, once O1 is done, the first tuning to go straight into the tables.

## Estimate

In lab days, worked out from the survey's counts:

| Piece | Days |
|---|---|
| Snapshot the content; delete the chain; widen the retired-scripts guard; the how-to page | 0.5 |
| Table list from the folder, in the game and in the data check (and check that an exported build still finds them) | 0.5 |
| Data check rules for the 53 tables with none: a shared rule for ids and field kinds, plus reference rules where tables point at each other | 1.5 |
| Content errors stop a debug boot | 0.25 |
| Data out of code: object types and the town layout (with the bake still byte for byte the same), room furniture, invitation timing | 1.0 |
| Words in code to 0 (question 2) | 0.5 |
| The system map check, and fixing the map wherever it's out of date | 0.5 |
| Full runs (23 min each, about four), the read-only review, the check build | 0.25 |
| **Total** | **5.0** |

**Time box:** if O1 reaches 7.5 lab days, or one calendar week from the day it starts, the lab stops and asks Mark: carry on, shrink, or drop. The biggest risk is the data-check rules. Some tables will turn out to need special rules; if they run long, the plan is to give those tables the shared rule now and note which ones need more.
