# D3: Facts, Conditions, Actions

**Status:** Accepted, 17 December 2026 (Mark, M0 step 4).

## Decision

One world memory (Facts), one condition language (Conditions, such as `SEASON spring, HEARTS mira 3`) and one action language (Actions, such as `GIVE_ITEM acorn 3`), used by every table that needs to remember, check or cause something.

## Why

Talk, favors, invitations, routines and events each invented their own flags and checks (P3, section 4). Built once, every later feature becomes mostly data, and a second region arrives as data, not code (research report).

## What it means for the lab

Don't add a new private flag, condition check or reward routine. Until Facts/Conditions/Actions exist (M1, the Town Foundation), extend the nearest existing one and say so in the spec.

## Today

Several flag stores and four ways to pick a line (P3). See `docs/M0_problems_found.md`.

## How it's checked

Built in M1; a test then checks every table's conditions and actions parse.
