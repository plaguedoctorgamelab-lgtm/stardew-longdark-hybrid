# D1: Every fact has one owner

**Status:** Accepted, 17 December 2026 (Mark, M0 step 4).

## Decision

Every fact the game keeps (a person's friendship, the backpack, the weather, a job's progress) belongs to exactly one system. Other systems ask that owner, through its functions; they never write its data.

## Why

The inventory found about 60 places where one system writes straight into another's data, for example `creatures.gd:464` setting energy and `bookshop.gd:597` changing the weather (P2). Each one is a place where a fix in the owner can be undone or bypassed.

## What it means for the lab

Before writing a field that isn't yours, find its owner in `docs/SYSTEM_MAP.md` and call (or add) a function there. A new fact gets one owner, named in the map.

## Today

About 60 direct writes (P2), progress tracked five ways (P5), facts kept twice (P3, P27). See `docs/M0_problems_found.md`.

## How it's checked

`tools/check_rules.py` (owner_writes, since 0.11.10) counts writes into another system's fields through the session; the count per file may only go down (`tests/rule_baseline.json`). The writes themselves move in M1 (O3).
