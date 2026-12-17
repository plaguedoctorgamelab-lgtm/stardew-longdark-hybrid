# M1 order of work: a proposal (input for M0 step 7)

The lab's proposal, 17 December 2026, revised the same day after Mark's two rounds of answers. Mark reviews it and decides at step 7. It maps ROADMAP.md's six overhauls (O1 to O6) onto the decision records (`docs/decisions/`, D1 to D13), and suggests an order.

## Mark's answers so far (17 Dec)

- D11, D12 and D13 are built in M1, not during the freeze: D11 and D12 with O4, D13 with O6.
- D3 is built inside O3, first.
- Saves must not be upgraded twice. **Decided: O5 moves after O3 and O2**, so the v3 baseline is cut once, with the owners, the Facts block and the Place in it.
- The save swap is fixed now as a blocker (step 5 work), with no change to the save's shape (0.11.8).
- **One fresh start, at v3, once only** (written into D5). From v3 on, every save upgrades through numbered steps, a sample v3 save is kept as a test fixture, and no later change may require a new game.
- Every overhaul ends with a playable build and a passing year-one simulation.

## Which overhaul carries which decision

| Overhaul | Decisions it builds | What it settles from the problems list |
|---|---|---|
| O1 One content pipeline | D8 content edited where it lives; D6 numbers in tuning, words in the text table | P8 (dangerous scripts, refused since 0.11.6), the 25-link chain |
| O3 Split GameSession | D3 Facts, Conditions, Actions (first); D1 one owner per fact; D2 only the owner signals; D7 rules in systems | the 7,500-line hub, the three choice routers |
| O2 One Place | D4 one Place owns where the ranger is | P1 (the town drop, fixed for now in 0.11.6), the nine location fields |
| O5 Save discipline | D5 versioned saves, upgraded in one place, each system saving its own block | the load-order faults, about 45 places that read a save, the delete-before-rename risk |
| O4 One conversation pipeline | D9 Town Talk only; D11 witnessed oddities; D12 friendship with one owner and one list | the 27 older talk rules (T1 to T27), the self-erasing reminder (fixed for now in 0.11.6) |
| O6 Screen stack and input | D7 (no rules in screens); D13 money is coins (the coin icon and the shared format) | `menu_open()` and the 215-line input ladder |

D10 (specs have one home) is a working rule, not an overhaul: it holds from now.

## Suggested order

0. **The safety net first** (M0 step 5, carried into M1 if needed). It has to include the **year-one simulation** (T8), because every overhaul must end with it passing. Also the talk sweep (T4), the world sweep (T5) and the save tests (T7), written against today's code.
1. **O1, content.** Every later overhaul edits content, so the content needs one safe home first.
2. **O3, owners, with D3 first.** Build the small Facts, Conditions and Actions core, then split GameSession so each fact has one owner.
3. **O2, one Place.** It uses O3's owners and D3's facts.
4. **O5, saves: the fresh v3 baseline,** the one new game. It keeps a sample v3 save as a test fixture (D5).
5. **O4, talk,** with D11 and D12 built in.
6. **O6, screens,** with D13 built in.

**Each step ends with a playable build and a passing year-one simulation** (Mark, 17 Dec). Nothing moves to the next overhaul until both hold.

## Why O5 moves after O3 and O2 (agreed by Mark, 17 Dec)

The lab recommended, and Mark agreed: **move O5 after O3 and O2**, rather than designing a Facts block into save v3 ahead of time.

- D5 says each system saves its own block. Those owners exist only after O3, and the Place only after O2. A v3 written before them would be re-cut twice, which is the double upgrade Mark wants to avoid.
- Saving the Facts block from the start needs D3 to exist. Designing that block before D3 is built means guessing at its shape.
- What changes after v3 (O4's talk state, O6's screens) is small and fits D5's normal numbered upgrade steps. Those are ordinary upgrades, not a second baseline.
- **The cost:** O3 and O2 still have to read and write today's version-2 saves while they work. Their save-load-compare tests (from T7) cover that, and a new game stays allowed once, at v3.
- **One part of O5 can't wait:** today the old save is deleted before the new one is renamed into place, so a crash at that moment loses the save. That's a lost-save blocker, and the fix doesn't change the save's shape. Mark agreed: fixed now as step 5 work (0.11.8).

## Questions

All three answered by Mark on 17 Dec (yes to each). The rest is decided at step 7.
