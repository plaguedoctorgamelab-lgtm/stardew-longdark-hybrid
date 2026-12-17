# D8: Content is edited where it lives

**Status:** Accepted, 17 December 2026 (Mark, M0 step 4).

## Decision

Content is edited in its table. The generator chain retires. No script rewrites whole tables or whole tuning sections.

## Why

Running an old generator would undo recent work, and some scripts replace whole tuning sections and tables (P8).

## What it means for the lab

Until the chain retires in M1 (ROADMAP O1), change content only through the top of the chain, and never run a script that sits outside it. The four dangerous scripts now refuse to run (M0 fix 3).

## Today

The chain still writes content; four old scripts refused since 0.11.6. See `docs/M0_problems_found.md`.

## How it's checked

`tools/check_data.py` and the M0 fix-3 guard; the chain's retirement in M1.
