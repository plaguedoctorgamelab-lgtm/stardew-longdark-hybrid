# O4: One conversation pipeline

The third M1 overhaul, and a must (`docs/M1 Foundation.md`). Specced 20 Dec 2026, after Mark played the O3c check build: "Before speccing O2: can O4 (talk, the other must) safely come next instead, since it fixes bugs I've seen? If yes, spec O4 first; if not, spec O2. Either way, spec and estimate first, with the thing I'll feel named."

- **Pillar served:** the town. Talking to people must be simple, predictable and impossible to break (the Town Talk Spec's goal).
- **Milestone:** M1, Foundation.
- **Decisions it builds:** D9 Town Talk is the only talk rule set; D11 odd things are witnessed, not told; D12 friendship has one owner and one list. It also finishes D3 for the town (the town's three flag stores join Facts, as Mark agreed in O3's question 2).
- **The design is Mark's Town Talk Spec.** O4 rebuilds the insides to match it; it is not a redesign. The only changes the player sees are the bugs it fixes and what D11 and D12 already decided. Anything else visible goes to Mark first.

## Can O4 come before O2? Yes

Mark asked whether O4 can safely come next, ahead of O2 (One Place). It can:

- **Little overlap.** The game reads "where the ranger is" (the nine location fields O2 replaces) in 409 places across 55 files. The talk files hold 37 of them, plus 39 in the town visit. Whichever goes first, O2 later changes those reads one by one; doing O4 first means O2 meets them in about 3 talk files, not 8.
- **Saves are not upgraded twice.** O5 (save version 3) still comes after both O2 and O4. O4 keeps reading and writing today's version-2 saves, as O3 did, checked by the same save round-trip test. Talk's new state is then in the v3 baseline from the start, which is better than the old order, where O4's changes came after v3 as upgrade steps.
- **No decision depends on the order.** D4 (One Place) does not touch talk rules, and D9, D11 and D12 do not touch where the ranger is.
- **What waits a little longer:** the town drop and door bugs (P1) are O2's, and none is open now. The only cost is that O2's fixes for those come after O4.

So the order becomes **O1, O3, O4, O2, O5, O6** (Mark's call).

## Where things stand (measured 20 Dec, 0.11.36)

| What | Today | O4's exit |
|---|---|---|
| Files that run talk | 8 at the core (`town.gd` talk part, `talking`, `meeting`, `slow_time`, `convo`, `ledger`, `favors` talk part, `weird`), plus talk inside `town_visit`, `people`, `bookshop`, `heart_events`, `fortune`: about 8,600 lines | one Talk owner, the Ledger (who and when) and Convo (what is shown): about 3 files |
| Older talk rules still in the code (M0 list, T1 to T27) | 26 still there (T20, the bouquet, was fixed earlier); 5 decide something on their own, 6 half overridden, 1 kept but broken | none: retired code deleted (D9), and a test checks no retired function is left |
| Ways to pick a line | 4, each with its own "don't repeat" rule | 1 |
| Readers of "where is this person now" | 4 (`Town.answer`, `Town.routine_stop`, `TownCheck.stop_at`, `ledger.why_not`); the shop hours shown use a different one than "is it open" | 1 |
| "Is a plan happening here now" checks | 4, with different time windows | 1 |
| Where "evening" starts | 3 answers (17:30, 18:00, and "before noon" for morning) | 1, in tuning |
| Memory of what was said | 6 stores (`talking.heard`, `said`, `told`, `town.heard`, `ledger.told_items`, `ledger.knowledge`) | 1 |
| Invitation systems | 2 (`people.gd` and `slow_time`) | 1, through the ledger |
| Calls that pay townsfolk friendship | 13 outside Town itself, from 9 files, some for sources D12 does not list | only D12's list, each amount in tuning, checked by a test |
| Odd things | `weird.update` runs every second in town and posts messages | D11: witnessed only, a place condition on each, at most one a day in town |
| Character ids compared in code | 46 (75 lines name one), most in `bookshop` 9, `meeting`, `slow_time` and `town` 4 each | 0: special cases are data flags; a new rule scan holds it at zero |
| Town flag stores | 3 (`talking.flags`, `heart_events.flags`, `festivals.done`) | in Facts |

## The three parts

O4 is about **12 lab days**, more than a week, so, like O3, it is three parts, each under a week, each with its own estimate, check build, time box and one thing Mark will feel. The parts run in order; inside each part the pieces run in order, and each piece ends with a full run that passed and a commit.

### O4a: One rule set (D9). 3.5 lab days

| # | Piece | Done when | Days |
|---|---|---|---|
| a1 | **Retire the overridden rules' leftovers:** the six-choice menu, Tell about, the notebook's Ask page, Spend time and invitations from talk, the personal question, people walking over, the old signs, memory lines, "Ranger!" calls and chatter, the three-choice row, the old queue order (T1, T3 to T5, T10 to T12, T16, T21, T22, T24), and the moved-plan path that gets stuck (T6). Their tests are changed, not kept (D9), and the four unread tuning values and three unread tables go. | A test lists every retired function and finds none (D9's check). The talk tests still pass. | 1.5 |
| a2 | **Fix the half-overridden rules:** a favor's "talk to" step runs through Town Talk's own path, without Ask about's side effects (T2); reading a person's list no longer erases "the note came down" (T13); one source for who keeps a shop (T27); one "evening" (T23); again lines, the two-answer reply, wave balloons and company-favor scenes move under Town Talk's owner (T23). | Each has a test that fails first. Every one of the favors can still be finished (the favor sweep). | 1 |
| a3 | **The talk bugs Mark has seen:** Hester's delivery favor still doesn't work (#200); Hester's evening scene plays in the bookshop after hours, not her flat (#177); Agnes still talks about the library (#181). | Each has a test that fails first, then passes. | 1 |

### O4b: One pipeline. 5 lab days

The Town Talk Spec's one talk path, built as four steps, each with one owner:

| # | Piece | Done when | Days |
|---|---|---|---|
| b1 | **Who is here.** One reader of where each person is and when (the Ledger), with plans, weather and waits in it. One "plan here now" check, one nearest-person finder, one wave. The shop hours shown come from the same reader as "is it open". | The other three readers, three plan checks, the second finder and the second wave are gone. A test walks a week of hours and checks the hours shown always match the open sign. | 1.5 |
| b2 | **What can be offered.** Each person's list (favor ask, thanks, reminder, news, the day's chat) is built once per talk, from data, by the Talk owner. One line picker with one "don't repeat" rule; memory kept in one store; one invitation system (the station visit and townsfolk invitations through the ledger). | One picker, one memory store, one invitation system. The list is built once per talk (a test counts it). | 2 |
| b3 | **What is shown and what it changes.** Convo shows the row; each choice is an Action (O3a's language) that its owner carries out. The gift flow is written once, through Give…, with no hard-coded mayor. `talking`, `meeting` and `slow_time` fold into the Talk owner. | Talk runs through about 3 files. The talk replays from the Town Talk Spec's play-test list pass unchanged. | 1.5 |

### O4c: Friendship, odd things, and no names in code. 3.5 lab days

| # | Piece | Done when | Days |
|---|---|---|---|
| c1 | **Friendship (D12).** Town owns it, with D12's one list: daily chat 20 once a day; an introduction 20, with no double pay on a first meeting; gifts by taste; favor rewards (Hester's errands go through the favor path); the station visit 40 and a townsperson's invitation 30, both through the ledger; festivals and heart events by their own specs. Postcards are switched off and parked. Every amount is in tuning. | D12's check: a test lists every call that adds friendship and compares it with the record. | 1.5 |
| c2 | **Odd things (D11).** Odd things stay, but each is witnessed by the ranger and has a place condition, at most one a day in town, and townsfolk never say them. `weird` becomes the Oddities owner, outside talk. The Town Talk Spec's dependency check runs first: every mystery piece can still be found (the 0.11.7 test), and Gus's held-back piece is no longer held (T15). | A test per D11 rule, and the mystery-piece test passes. | 1 |
| c3 | **No character names in code.** The 46 places that compare a person's id become flags in the people table (who keeps which counter, who reads, who runs the post office and so on). The town's three flag stores join Facts. | A new rule scan (`check_rules.py`, "names in code") reads 0 and is held at zero like D1 and D2. The town flags load from old saves. | 1 |

**Total: 12 lab days** (3.5 + 5 + 3.5). The arithmetic:
- O4 touches about 8,600 lines, much of it deleted rather than moved.
- O3 moved about 6,000 lines and rebuilt 7 readers and routines in 9.5 lab days (it was estimated at 17).
- A rebuild goes about half as fast as a move, but deleting goes faster; so about the same pace as O3's real one, plus 1.5 days for the new tests (favor sweep, hours, D11 and D12 checks).

## Acceptance (each part)

- Given each piece, when it is committed, then a full run passed on exactly those files (the commit check), and the year-one simulation gives 0 problems in both ways to play (`test_year_one`).
- Given a 0.11.36 save, when it loads in the new build, then talk, favors, friendship and plans carry on with nothing lost (`test_save_round_trip` with the old-save fixture; saves stay version 2 until O5).
- Given every favor, when the favor sweep plays it from offer to reward, then each can be finished (the Town Talk Spec's "no favor can become impossible"; the T4 favor and talk sweep).
- Given the Town Talk Spec's play-test replays, when they run, then each passes unchanged (`tests/` talk replays).
- Given the rule scans, when they run, then D1 and D2 stay at zero, and at O4's end "names in code" reads 0 and is held there (`check_rules.py`).
- Given the system map, when it is checked, then the Talk owner, Ledger, Convo and Oddities rows name their files, and the retired files are gone from it (`check_system_map.py`).

## The thing Mark feels after each part

- **After O4a:** the talk bugs he has seen: Hester's delivery favor works (#200), her evening scene is in her flat (#177), and Agnes stops talking about the library (#181).
- **After O4b:** the shop hours on the town screens always match whether the shop is open (a P3 bug: today the hours shown ignore storms and plans).
- **After O4c:** friendship comes only from D12's list at D12's amounts (the station visit pays 40, not 20; postcards stop; a first meeting pays once), and odd things in town are witnessed, at most one a day.

## Out of scope

- Where the ranger is (O2), save version 3 (O5), screens and input (O6).
- Park visitor talk, Gord and the creatures' talk, and the Moose & Beaver staff: unchanged, as the Town Talk Spec says.
- New townsfolk, lines or favors, and anything on the Town Talk Spec's "off for now" list. Those stay off; O4 deletes their old code rather than keeping it hidden.
- Splitting `park.gd` and `jobs.gd` (O3's question 4: a short split after O4).

## Questions, with suggested answers

1. **O4 before O2?** *Suggested:* yes, as above. The order becomes O1, O3, O4, O2, O5, O6.
2. **Three parts, each with its own time box, check build and one thing you'll feel?** O4 is about 12 lab days, more than a week. *Suggested:* yes, split as above, the same as O3.
3. **The three things you'll feel**, one after each part. *Suggested:* as listed above (#200 with #177 and #181; the shop hours; D12's friendship and D11's odd things).
4. **Three bugs from your 19 Dec play that haven't been looked at yet:** the hum stones can't be mapped, so the job can't finish (#197); no Kettle Pond job when you arrive (#199); and what the Scenic Outlook should show (#198). *Suggested:* #197 and #199 are job bugs, not talk, and may block play. The lab looks at them first, before O4a, and fixes them now as blockers if they are, in their own small build. #198 reads as a design idea, so it goes to the Ideas queue for you.

## Mark's answers (20 Dec)

"O4 approved, with your suggested answers to all four questions. Look at #197 and #199 first and fix them if they block play, then start O4a."

## Next

Once Mark has read this: #197 and #199 first (question 4), then O4a, piece a1, building on the suggested answers unless he changes any. The estimate goes on the status page.
