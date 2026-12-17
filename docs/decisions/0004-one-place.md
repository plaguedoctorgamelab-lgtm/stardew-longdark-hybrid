# D4: One Place owns where the ranger is

**Status:** Accepted, 17 December 2026 (Mark, M0 step 4).

## Decision

One `Place` owns where the ranger is: park, town, a room, a vehicle. Every move goes through it, and every move announces itself.

## Why

Today nine variables hold the ranger's place, about 17 ways to move each do different follow-up work, and five other files set the position directly (P1). That is how an item dropped in a town shop landed at the park gate.

## What it means for the lab

Don't add a position variable or a new way to move. Move the ranger only through the existing move functions; in M1 they become `Place`.

## Today

Nine variables, five outside writers (P1). See `docs/M0_problems_found.md`.

## How it's checked

Built in M1 (ROADMAP O2); a test then moves the ranger every way and checks one announcement each.
