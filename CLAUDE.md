# Strange Ranger: notes for the lab (Claude)

Godot 4.7.2 game: a park-ranger life in a strange forest, built for Mark (the designer). Read this first in every chat.

## Where things stand

- **[STATUS.md](STATUS.md)** is the single source of truth: milestone, gate, what waits on Mark, queues, health. Read it at the start of every session and rewrite it at the end. The one status page (`tools/status/server.py`, port 8090) draws its top from it; Mark reads that instead of asking.
- **Milestone M2, Vertical Season: approved by Mark 22 Dec 2026 (M0 and M1 done).** The plan and its order: `docs/M2 Vertical Season.md`. Each piece is estimated on the status page before it starts (stop and ask Mark at half again over or past a week) and ends with a check build. A piece that touches `park.gd`, `jobs.gd`, `talking.gd` or `main.gd` splits what it touches, and moves the numbers in the code it touches into tuning (Mark, 22 Dec). Blockers any time; other features only when Mark asks. Ideas go to the Ideas queue in STATUS.md.
- **Friends hold long games from 0.11.57 on (Mark, 22 Dec): every build must open them.** A change to what is saved needs a numbered step and a sample save (D5).
- STATUS.md must keep drawing the status page: `python -I tools/status/server.py --check` (the commit hook and the Stop hook run it). Keep "Now and next", "Waiting on Mark", the current pieces and "Last check build" current, in plain words.
- **The page must be up at the end of every turn** (Mark, 23 Dec): `python -I tools/status/server.py --live` checks it and starts it; the Stop hook runs it. If it's down, fixing it comes first.
- The design is `docs/Game Bible.md`. Specs live in Mark's Design Documents; `docs/` holds copies (D10).

## Before you change anything

1. **[docs/SYSTEM_MAP.md](docs/SYSTEM_MAP.md)** (signed off): find the system that owns what you're touching and extend it. Never add a new manager, file or layer without naming in the spec why the owner can't do it.
2. **[docs/decisions/](docs/decisions/README.md)** (D1 to D13): every change moves toward them, never away. **If a task conflicts with a decision record, stop and ask Mark.**
3. Run the tests first, so breakage that's already there is caught before you add any.

## Commands

- Run the game: `C:\Godot\Godot_v4.7.2-stable_win64.exe --path .`
- All tests (data, bake, wiki, Godot headless; about 15 min): `python tools/run_tests.py`. One file: `python tools/run_tests.py <filter>`.
- Data check only: `python -I tools/check_data.py`
- Rule scans (D1, D2, D6 as a ratchet: counts may only go down): `python -I tools/check_rules.py`; `--list <rule>` shows where; `--update` once a count has gone down.
- If `run_tests.py` hangs, a script probably fails to parse: run `C:\Godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . -s tests/run_tests.gd -- <filter>` with a timeout to see the first Parse Error (O4a a1, 20 Dec).
- Year-one simulation: `python tools/run_tests.py test_year_one` (in the full run; every overhaul must pass it).
- Commits are checked by `.githooks/pre-commit` (`git config core.hooksPath .githooks`): fast checks always; a commit that changes the game needs a full run that passed on exactly those files. Never `--no-verify`.
- Wiki: `python tools/gen_wiki.py`, checked by `tools/check_wiki.py`
- Play-test exe: `--export-debug "Windows Desktop" export/StrangeRanger.exe`, zip to `export/StrangeRanger.zip`, write `export/build_info.json`. Never upload the zip.
- Tracker: `tools\tracker\start_tracker.bat` (port 8080). Status page: port 8090, starts at log-on and restarts itself; by hand `tools\status\start_status.bat`.
- Content is edited in its table, `data/content/<table>.json` (D8). The generator chain was retired in O1 (18 Dec); `tools/check_retired_scripts.py` fails if a `gen_*.py` other than `gen_wiki.py` comes back. Every table has a rule in `tools/content_rules.json`, checked by `tools/check_data.py`; how to add content: `docs/How to add content.md`.

## How a job runs

1. **Spec.** Pillar served, milestone, systems used (from the map), Given/When/Then acceptance lines (each naming the test that proves it), out of scope. Questions come with suggested answers; build on them unless one truly blocks.
2. **Build.** A failing test first for every fix, then the change, nothing else.
3. **Review.** For a phase or area build, a fresh read-only reviewer (Sonnet) checks the diff against the acceptance lines and the decision records, runs the full suite, and reports pass/fail. It never edits. Small fixes: run the related tests and take one screenshot.
4. **Commit.** Bump `config/version` in project.godot (0.11.x). README version-history entry, `gen_wiki.py`, STATUS.md. Stage your own files by name, never `git add -u` or `-A`; if another session's edits are in the folder, don't export. Push to origin main. Never commit with failing tests.
5. **Tell Mark.** Email typewritermark@gmail.com, **short** (Mark, 23 Dec): what changed, what to play, any question (numbered, with a suggested answer). One line of real test results. A screenshot inline when it helps; never the zip. The rest stays in STATUS.md. Never describe spoilers.

## Working rules

- Report real results with evidence (the command and its output). Never call something working unless a test or a run showed it.
- Never change Mark's spec or rule documents; propose changes in the status email.
- Quick estimates come from tuning arithmetic, not simulations.
- When a lesson keeps coming back: first time CLAUDE.md, second time a decision record, third time an automatic check.
