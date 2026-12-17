# D7: Rules live in systems, never in screens

**Status:** Accepted, 17 December 2026 (Mark, M0 step 4).

## Decision

Game rules (what can be bought, when the pet is offered, whether time passes) live in systems. Screens show and ask; they decide nothing.

## Why

The pet offer, the pause rule, the passing-time clock, backpack moves and the shop's 'can you buy' check sit in screens, where tests can't see them (P10).

## What it means for the lab

When a screen needs a decision, call a system function for it; add one if needed.

## Today

Five rules in screens (P10). See `docs/M0_problems_found.md`.

## How it's checked

The reviewer checks it; moved in M1 (ROADMAP O6).
