# D6: Numbers in tuning, words in the text table

**Status:** Accepted, 17 December 2026 (Mark, M0 step 4).

## Decision

Every number that affects play lives in `data/tuning/`. Every word the player reads lives in the text table. Both are checked automatically.

## Why

The Working Rules already say this, but the inventory found numbers and player-facing words in code (P17, P22).

## What it means for the lab

Put a new number in tuning and a new sentence in the text table, even for a fix.

## Today

Numbers in code (P17), words in code (P22). See `docs/M0_problems_found.md`.

## How it's checked

`tools/check_rules.py` (words_in_code and numbers_in_code, since 0.11.10) counts words and numbers written in scripts; the count per file may only go down.
