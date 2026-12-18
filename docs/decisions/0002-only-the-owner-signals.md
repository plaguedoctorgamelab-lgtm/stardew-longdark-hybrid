# D2: Only the owner sends its signals

**Status:** Accepted, 17 December 2026 (Mark, M0 step 4).

## Decision

A system's signals ('a new day started', 'friendship changed') are sent only by that system. Others listen.

## Why

23 files send about 350 of GameSession's signals (P2). When anyone can announce a change, listeners can't trust that it really happened, and moves that skip the announcement (`travel_to`, `camp_sleep`) leave listeners out (P1).

## What it means for the lab

Never `emit` another object's signal. If a change needs announcing, the owner does the change and the announcing together.

## Today

GameSession's signals are used as a shared notice board (P2). See `docs/M0_problems_found.md`.

## How it's checked

`tools/check_rules.py` (foreign_emit, since 0.11.10) counts `.emit(` on objects other than `self`; the count per file may only go down. They move in M1 (O3).
