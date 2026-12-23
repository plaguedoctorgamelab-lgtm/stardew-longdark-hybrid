# How to add content

Since O1 (18 Dec 2026), content is edited where it lives (D8). No script writes the tables any more.

## The rules

- **Every table is one file:** `data/content/<table>.json`, a `note` and a list of `rows`, each with an `id`. The game and the data check find tables from this folder, so a new table is just a new file.
- **Every table has a rule** in `tools/content_rules.json`. The rule lists the fields a row may have: each field's kinds (string, number, bool, list, object), whether every row must have it, and which table its values point at (`refers_to`). `id` and fields starting with `_` (version tags) need no entry.
- **Player words go in `text`** (spoilers in `spoiler_text`), and the code asks for them by id. The lab's own words (debug replies, reports, content errors) go in `lab_text`. The rule scan fails if words are written in a script (D6).
- **Numbers that shape play go in `data/tuning/tuning.json`.**
- **The world** is `data/world/`: `layout.json` and `region.json` feed the bake (`python tools/bake_world.py`); `town.json` is edited where it lives.

## Checking your change

```powershell
python -I tools/check_data.py
```

It loads every table, checks every row against its table's rule, and names each problem by table and row: a missing required field, a wrong kind, a field the rule doesn't know, or a reference to a row that doesn't exist. A debug build also refuses to start on a broken table, naming the table and row. Run the full tests before committing (`python tools/run_tests.py`).

## Adding a field to a table

Add it to the rows, then add it to the table's rule in `tools/content_rules.json`. If it points at another table, give it `refers_to`.

## Adding a table

Add `data/content/<table>.json`, then start its rule with:

```powershell
python -I tools/check_data.py --draft-rule <table>
```

Paste the draft into `tools/content_rules.json` and check it by eye. The draft guesses each reference from today's rows, so make sure each one is right. Then add the table to the wiki (`tools/gen_wiki.py`), or to `IGNORED` in `tools/check_wiki.py` if the wiki shouldn't show it. Add it to its system's row in `docs/SYSTEM_MAP.md`; `tools/check_system_map.py` checks the table count.

## Adding a new site (a region site)

A site is a set of rows across these tables. The data check names any table the site is still missing from.

| Table | Row | Points at |
|---|---|---|
| `region_sites` | the site: `code`, `spot` (tiles), `notice_at`, `props` (pictures), `earn` (its daily income), `job`, `name` | `jobs` (its opening job), `text` (its name) |
| `jobs` | the job that opens it: `type`, `giver`, `name`, `note`, `size`, `appears`, `steps`, `rewards`, `season` | `job_types`, `givers`, `text` |
| `job_spots` | each thing a repair step works on: `where`, `action`, `pos`, `size`, the sprites | `text` (`verb`, `done_text`) |
| `sites` | the place on the map a "map" or "join trail" step names | |
| `text` | the site's name, the job's name and note, every step's label, every spot's words | |
| `landmarks` | the site's place on the map: its `hint` (a small circle, a vague `text`) | `text` |
| `jobs` (another row) | the site before it: a `rumor` reward (a small circle) or, from a lookout, a `sight` reward (its real spot and name) | `landmarks` |
| `park_regions` | only if the site opens a region: that region's `opens_when` (a condition), its `open_line` and the `hints` it gives | `text`, `landmarks` |

The site's pictures must exist in `art/placeholder/` (`tests/test_data.gd` checks them). Then run the data check and the full tests.
