# M1 order of work: a proposal (input for M0 step 7)

The lab's proposal, 17 December 2026. Mark decides at step 7. It maps ROADMAP.md's six overhauls (O1 to O6) onto the decision records (`docs/decisions/`, D1 to D13), and suggests an order.

## Which overhaul carries which decision

| Overhaul | Decisions it builds | What it settles from the problems list |
|---|---|---|
| O1 One content pipeline | D8 content edited where it lives; D6 numbers in tuning, words in the text table; D13's one shared coin format | P8 (dangerous scripts, now refused), the 25-link chain |
| O5 Save discipline | D5 versioned saves, upgraded in one place | the load-order faults, about 45 places that read a save, the delete-before-rename risk |
| O3 Split GameSession | D1 one owner per fact; D2 only the owner signals; D7 rules in systems; the start of D3 (Facts, Conditions, Actions) | the 7,500-line hub, the three choice routers |
| O2 One Place | D4 one Place owns where the ranger is | P1 (the town drop, fixed for now in 0.11.6), the nine location fields |
| O4 One conversation pipeline | D9 Town Talk only; D11 witnessed oddities; D12 friendship with one owner and one list; D3 in full for the town | the 27 older talk rules (T1 to T27), the self-erasing reminder (fixed for now in 0.11.6) |
| O6 Screen stack and input | D7 (no rules in screens); D13's coin icon on screens | `menu_open()` and the 215-line input ladder |

D10 (specs have one home) is a working rule, not an overhaul: it holds from now.

## Suggested order

1. **The safety net first** (M0 step 5, carried into M1): the talk sweep (T4), world sweep (T5), saves (T7) and a year-one run (T8), written against today's code, so each overhaul is checked against them.
2. **O1, content.** Every later overhaul edits content, so the content needs one safe home first. D13's coin format and D12's amounts go into tuning and the text table here.
3. **O5, saves.** Before anything moves a field, every move needs a save upgrade and a fixture. This also ends the lost-save risk at the moment of writing.
4. **O3, owners.** Split GameSession so that each fact has one owner (D1, D2). Build the small Facts, Conditions and Actions core (D3) here, because O2 and O4 both use it.
5. **O2, one Place.** This depends on O3's owners and O5's upgrades.
6. **O4, talk.** This is the biggest. It goes on top of D3: friendship's one list (D12) and witnessed oddities (D11) are built into it, not added afterwards.
7. **O6, screens.** It is last because it touches every screen, and it is safest once the rules have left them.

## Questions with suggested answers

1. Is D3 (Facts, Conditions, Actions) built inside O3, or as its own step before O3? **Suggested: inside O3, as the first thing O3 does.**
2. Are D11 to D13 (the three design calls) built now, during the freeze, or in M1? **Suggested: in M1, inside O4 (D11, D12) and O1 and O6 (D13). The freeze stays as it is.**
3. Do O1 and O5 each allow a new game, as ROADMAP said? **Suggested: yes, once only, at O5's fresh save baseline.**
