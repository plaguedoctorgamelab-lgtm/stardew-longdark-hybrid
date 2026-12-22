# M1: Foundation

The plan for M1, decided by Mark at M0 step 7 (18 Dec 2026). It began as the lab's order proposal (17 Dec, `docs/M1_order_proposal.md` until 18 Dec) and now also holds the six overhauls from the retired `ROADMAP.md`. The milestone was renamed from "Skeleton" to **Foundation** by Mark.

**Done 22 Dec 2026** (Mark: "Mark M1 done, and let's plan M2."). The file splits and the numbers list below moved to M2, "done as each area gets touched"; O6 moved on 21 Dec. What comes next: `docs/M2 Vertical Season.md`.

## When M1 is done (Mark, 18 Dec)

- Every overhaul that is needed is finished.
- The rule scans (`tools/check_rules.py`) reach **zero** for D1 owner writes, D2 borrowed signals and words in code. Numbers in code come down to a short list Mark approves.
- No file is over about 1,500 lines.
- The system map test passes. It moved here from M0's gate at Mark's sign-off (18 Dec) and is built early, alongside O1: every system on `docs/SYSTEM_MAP.md` is found in the code, and every system in the code is on the map.

## The order (approved as proposed)

**O1, O3 (D3 first), O2, O5, O4, O6.** Each overhaul ends with a playable build and a passing year-one simulation (`python tools/run_tests.py test_year_one`). Nothing moves on to the next overhaul until both hold.

- **O3 and O4 are musts.** O1, O2, O5 and O6 happen when they are needed. O6 may move to M2.
- D10 (specs have one home) is a working rule, not an overhaul: it holds from now.

## How M1 runs (Mark, 18 Dec: this game is for Mark and his friends, so keep it fun)

- **Alternate.** After each overhaul comes one thing Mark will feel before the next overhaul starts: a tuning batch, a held bug, or an M2 idea such as the magic-moment vignettes.
- **A check build after each overhaul.** A short build with one question: "does anything feel different or broken?"
- **Weekly tuning batches** carry on.
- **Held bugs are fixed as their overhaul passes them:** Hester's evening scene (#177) and Agnes's line in O4; the knit cap (#178), the signs list (#180) and the chimney flag in O3 or O6. Blockers are fixed any time.
- **Time boxes.** Each overhaul is estimated before it starts, and the estimate is shown on the status page. If one runs half again over its estimate, or past a week, the lab stops and asks Mark: carry on, shrink, or drop. **The first check-in is after O1.**

| Overhaul | Must? | Estimate | Started | Status |
|---|---|---|---|---|
| O1 One content pipeline (with the system map test) | when needed | **5 lab days**; stop and ask at 7.5 or one week (`docs/O1 One Content Pipeline Spec.md`) | 18 Dec | done 18 Dec in 4.5 lab days (0.11.15 to 0.11.21) |
| O3 Split GameSession (D3 first) | must | **17 lab days in three parts:** O3a D3 4.5, O3b routers 6, O3c the rest and D1/D2 6.5; each part stops and asks at half again over or past a week, and ends with a check build and one thing Mark will feel (`docs/O3 Split GameSession Spec.md`) | 19 Dec | **done 20 Dec in 9.5 lab days** (0.11.23 to 0.11.36); the last check build played by Mark 20 Dec: all five checks passed |
| O2 One Place | when needed | **4 lab days** (`docs/O2 and O5 One Place and Save v3 Spec.md`) | 21 Dec | **done 22 Dec in 3.5 lab days** (0.11.48 to 0.11.52); check build: works |
| O5 Save discipline | when needed | **5 lab days** (the same spec) | 22 Dec | **done 22 Dec in 3 lab days** (0.11.53 to 0.11.57); Mark: "0.11.57 works." |
| O4 One conversation pipeline | must | **12 lab days in three parts:** O4a one rule set (D9) 3.5, O4b one pipeline 5, O4c friendship (D12), odd things (D11), no names in code 3.5; each part stops and asks at half again over or past a week, with a check build and one thing Mark will feel (`docs/O4 One Conversation Pipeline Spec.md`) | 20 Dec | **done 21 Dec in 8.5 lab days**; Mark: "0.11.47: works". Approved 20 Dec with O4 before O2 |
| O6 Screen stack and input | **moved to M2** (Mark, 21 Dec 2026: "O6 moves to M2.") | set before it starts | | |

## The parked specs (Mark, 18 Dec)

| Spec | Decision |
|---|---|
| Town Talk Spec | **The** talk spec. O4 rebuilds talk to match it. |
| Town Engine Spec | Retired as a spec. Its job is done by D1 and D3 in O3. |
| Talking and Favors Spec | Retired as a rule set. Its content stays, as data. |
| Townsfolk Talk Spec, Dialog Rework Spec | Retired. Their code is deleted in O4 (D9). |
| First Days Spec | Kept as it is. |
| Hester and Books Spec, Moose & Beaver Spec | Kept, frozen until after M2. |
| Northern Line (Area 3), Region Development's later stages | Revisited when M2 is planned. |

## Which overhaul carries which decision

| Overhaul | Decisions it builds | What it settles from the problems list |
|---|---|---|
| O1 One content pipeline | D8 content edited where it lives; D6 numbers in tuning, words in the text table | P8 (dangerous scripts, refused since 0.11.6), the 25-link chain |
| O3 Split GameSession | D3 Facts, Conditions, Actions (first); D1 one owner per fact; D2 only the owner signals; D7 rules in systems | the 7,500-line hub, the three choice routers |
| O2 One Place | D4 one Place owns where the ranger is | P1 (the town drop, fixed for now in 0.11.6), the nine location fields |
| O5 Save discipline | D5 versioned saves, upgraded in one place, each system saving its own block | the load-order faults, about 45 places that read a save, the delete-before-rename risk |
| O4 One conversation pipeline | D9 Town Talk only; D11 witnessed oddities; D12 friendship with one owner and one list | the 27 older talk rules (T1 to T27), the self-erasing reminder (fixed for now in 0.11.6) |
| O6 Screen stack and input | D7 (no rules in screens); D13 money is coins (the coin icon and the shared format) | `menu_open()` and the 215-line input ladder |

## Earlier answers (Mark, 17 Dec)

- D11, D12 and D13 are built in M1, not during the freeze: D11 and D12 with O4, D13 with O6.
- D3 is built inside O3, first.
- Saves must not be upgraded twice. **Decided: O5 moves after O3 and O2**, so the v3 baseline is cut once, with the owners, the Facts block and the Place in it.
- The save swap is fixed now as a blocker (step 5 work), with no change to the save's shape (0.11.8).
- **One fresh start, at v3, once only** (written into D5). From v3 on, every save upgrades through numbered steps, a sample v3 save is kept as a test fixture, and no later change may require a new game.
- Every overhaul ends with a playable build and a passing year-one simulation.

## Why O5 moves after O3 and O2 (agreed by Mark, 17 Dec)

The lab recommended, and Mark agreed: **move O5 after O3 and O2**, rather than designing a Facts block into save v3 ahead of time.

- D5 says each system saves its own block. Those owners exist only after O3, and the Place only after O2. A v3 written before them would be re-cut twice, which is the double upgrade Mark wants to avoid.
- Saving the Facts block from the start needs D3 to exist. Designing that block before D3 is built means guessing at its shape.
- What changes after v3 (O4's talk state, O6's screens) is small and fits D5's normal numbered upgrade steps. Those are ordinary upgrades, not a second baseline.
- **The cost:** O3 and O2 still have to read and write today's version-2 saves while they work. Their save-load-compare tests (from T7) cover that, and a new game stays allowed once, at v3.
- **One part of O5 can't wait:** today the old save is deleted before the new one is renamed into place, so a crash at that moment loses the save. That's a lost-save blocker, and the fix doesn't change the save's shape. Mark agreed: fixed now as step 5 work (0.11.8).

## The overhauls in detail (from the retired ROADMAP.md, 14 Dec)

Each overhaul is behavior-neutral unless it says otherwise. A new game is allowed once only, at the version 3 baseline (D5, O5).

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
