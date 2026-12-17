# D5: Saves are versioned and upgraded in one place

**Status:** Accepted, 17 December 2026 (Mark, M0 step 4).

## Decision

Saves carry a version. Upgrades are numbered steps (version 2 to 3, then 3 to 4) in one place. Each system saves and loads its own block. Load order is fixed. A save-load-compare test proves nothing is lost.

## Why

There are 39 'a save from before…' patches spread through the code, five systems that crash on a missing key, and a load order that changes the result (P6, P9).

## What it means for the lab

Never patch an old save inside a system's load function; add an upgrade step. Never rename a saved field without an upgrade step.

## Today

Version 2, repaired on load in many places (P6, P9). See `docs/M0_problems_found.md`.

## How it's checked

Step 5 adds the save-load-compare test and old-save fixtures; the upgrade steps are built in M1 (ROADMAP O5).
