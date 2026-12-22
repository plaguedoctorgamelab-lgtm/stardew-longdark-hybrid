# D5: Saves are versioned and upgraded in one place

**Status:** Accepted, 17 December 2026 (Mark, M0 step 4).

## Decision

Saves carry a version. Upgrades are numbered steps (version 2 to 3, then 3 to 4) in one place. Each system saves and loads its own block. Load order is fixed. A save-load-compare test proves nothing is lost.

**One fresh start, once only** (Mark, 17 Dec): the new game comes at the version 3 baseline (ROADMAP O5). From version 3 onward, every save must upgrade through numbered steps, a sample version 3 save is kept as a test fixture, and no later change may require a new game.

A whole save is always on disk: the new save is written beside the old one and swapped in, and a save cut off part way through the swap is still found (fixed in 0.11.8).

## Why

There are 39 'a save from before…' patches spread through the code, five systems that crash on a missing key, and a load order that changes the result (P6, P9).

## What it means for the lab

Never patch an old save inside a system's load function; add an upgrade step. Never rename a saved field without an upgrade step. After version 3, never ask for a new game.

## Today

Version 3, since 0.11.53 (O5, 22 Dec 2026). The fresh start has been used: saves from before it are refused in plain words, and every save from 0.11.53 on must open. Each system saves its own block, `GameSession.LOAD_ORDER` fixes the order, and a save missing a part is refused with the part named. An id the game no longer has is dropped and logged. Mark cleared long games from 0.11.57 (22 Dec).

## How it's checked

`tests/test_m0_fixes.gd` proves the save swap. `tests/test_save_round_trip.gd` (0.11.10) is the save-load-compare test, with the sample save `tests/fixtures/saves/v3.json`; the year-one simulation round-trips the save at each season's end. `tests/test_o5_saves.gd` holds the rest: refused saves, dropped ids, the numbered-step pattern, and that every version since the fresh start has its sample save and its step. The load_fallbacks scan (`tools/check_rules.py`) stays at zero. The numbered steps live in `SaveSystem.steps()`.
