# The Northern Line (M3 piece 2)

**Approved by Mark 26 December 2026, with the suggested answers to all four questions.** Checked against 0.11.80.

- **Pillar:** A big park you open by exploring it.
- **Milestone:** M3 Feature Complete, piece 2.
- **Goal:** the third region, an abandoned railway, opened place by place by your region rules. It ends with your railcar running on over the river.
- **Estimate:** 5 lab days, as in the M3 plan. The lab stops and asks at 7.5.

You approved this region's sites on 10 December, and you haven't played it. So no place is named here, as with Hollowpine: they are called **the first place, the lookout, the heavy work, the night place, the last place and the shut door**. The lab keeps the details in a sealed file.

**The moment that proves it:** you ride the railcar in from Hollowpine Halt and it stops, because the line is blocked. Some days later you ride the same line, and this time you don't stop until you're across the river.

## How it is today

| | Today |
|---|---|
| The way in | Built: the padlocked gate at the end of Hollowpine |
| The land | Forest, the railbed with its gravel, a rock ridge to the north, the river to the east. No places on it |
| The railcar | Runs all the way to the river with nothing in its way |
| Music | In: "Rails Through the Canopy" |
| Hints beyond it | One of three: Skull Lake North's |
| The map's emblem for it | None yet |
| Sites counted as its own | One, and it stands on the far side of the river (question 3) |
| In winter | The river's ice is a way into it, with the gate still shut |

## The places

Each has a kind of work no other site has, as you approved. Four of them also give a piece for the last place, as Hollowpine's gave pieces for the railcar.

| Place | What it is like | Sleep there |
|---|---|---|
| The first place | A place to make safe. Visitors come once it is | |
| **The lookout** | The region's big build, done in parts over several days | Yes, and its radio reports in |
| The heavy work | What blocks the line. Clearing it gives something the last place needs | |
| The night place | Strange, at night only. It takes seven nights, but you don't have to be there for them | |
| **The last place** | The big one, built from the four pieces | |
| The shut door | You can find it and read its sign. Nothing opens it in version 1 | |

## The chain

| When you open | The map shows | How |
|---|---|---|
| **The gate from Hollowpine** | The first place | Small circle, vague name |
| The first place | The lookout | Small circle, vague name |
| **The lookout** | The heavy work and the night place | Real spots, with their names |
| The heavy work | The last place | Small circle, vague name |
| The night place | The shut door | Small circle, vague name |
| **All four** | The last place's job can start | Until then, its notice says how many are open |
| **The last place** | Nothing new: it's a way over the river | You ride across |

The heavy work and the night place can be done side by side, so the seven nights pass while you work. That is on purpose: Hollowpine's night place was its long wait.

Finding a place by walking to it still counts, whatever the map has shown.

## What opening the region does

The moment you unlock the gate, as in your rules:

- the region's name, border and emblem appear on the map;
- one place is hinted at in each of Skull Lake North, Skull Lake South, and River and Swamp. Two of those can't be reached until pieces 4 and 5 are built. Their borders say so, in the park's words;
- the bridge can be mended, as today.

So the last three regions never wait for the Northern Line to be *finished*, only for it to be open.

## Borders

| Beyond it | Barrier | What opens it |
|---|---|---|
| Hollowpine Woods | The padlocked gate (built) | Its key, from Hollowpine's last place |
| Lantern Meadows | The fallen pine (built) | It is cleared once this region is open. A short way home |
| Skull Lake North | The river | The last place, or mending the bridge. Either one opens it |
| North | The rock ridge | Nothing. It is the edge of the park |
| In winter | Thin ice along this bank | Nothing. X says it won't hold you |

**One thing this changes.** 20 jobs wait for the bridge by name: 16 across the river, and 4 small ones on this side. They will wait for Skull Lake North to be open instead, so crossing the new way never leaves you with nothing to do there.

## The night event you designed

On 10 December you described a night in October for this region. It is in this piece. It needs the line cleared, isn't part of any job, and earns a badge. When it can first happen is question 1.

## The pieces of work

| # | Piece | What it is | Lab days |
|---|---|---|---|
| n1 | The land | The places' clearings and trails, the block on the line, the river border and the winter ice. The park map baked again, with nothing moved in regions already open | 1 |
| n2 | The chain | What each place shows, the last place's wait, the hints beyond, the 20 jobs, and the save step | 0.75 |
| n3 | The first three places | The first place, the lookout and the heavy work | 1.25 |
| n4 | The night | The night place, your October event and its badge, and the shut door | 0.75 |
| n5 | The last place | Built from the four pieces, and the railcar over the river | 0.75 |
| n6 | Check build | The test player, a read-only review, the full run | 0.5 |
| | **Total** | | **5** |

Stand-in art is used until yours is ready, so nothing waits for it.

## Systems used

Nothing new. Each piece extends the owner it already has.

| System | What changes |
|---|---|
| Regions | The chain, the hints and the borders, as rows in its table |
| Jobs, and what a job gives | Rows, and the step kinds there are |
| Sites and structures | Six places, one with an inside and a bed |
| Vehicles | Where the railcar can go: it stops at a block, and crosses the river once it can |
| Creatures' moon, and the year's events | The October event |
| World bake | The land above |
| Saves | Version 6, with a numbered step and a sample save (D5) |

Numbers go to tuning, and words to the text table (D6). What happens at night is seen by the ranger, never told by townsfolk (D11). `jobs.gd` is at 1,468 lines, close to its limit of 1,500, so this piece adds rows and not code there.

## Done when

New tests go in `test_northern_line.gd`.

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given the gate is shut, then nothing of the Northern Line can be reached on foot, by canoe or by rail, in summer or winter | the area walls check, `test_northern_line.gd` |
| 2 | Given the gate is unlocked, then the first place shows as a small circle with a vague name, one place shows in each of the last three regions, and nothing else does | `test_northern_line.gd` |
| 3 | Given each place is opened, then the map shows what the chain says, and no more | the same |
| 4 | Given fewer than four places are open, when you read the last place's notice, then it says how many are, and no part of its work can be done early | the same |
| 5 | Given the line is blocked, then the railcar stops there and a line says why. Given it is cleared, then it runs on to the river | the same |
| 6 | Given the last place is opened, then the railcar and the ranger can cross the river, and Skull Lake North is open | the same |
| 7 | Given you crossed the new way and never mended the bridge, then every one of the 20 jobs that waited for it can start, and the bridge can still be mended | the same |
| 8 | Given the night place's seven nights, then they count wherever you sleep, and a night missed costs nothing | the same |
| 9 | Given the line is cleared and the night has come, then the October event can be seen once that night, from beside the line, and gives its badge. It comes again the next year | the same |
| 10 | Given any season, then every job in the region can be finished in it, except where its card names a season | the same, and the job sweep |
| 11 | Given only the trails and the flags, then every place can be reached | the same |
| 12 | Given a shut border, when you press X at it, then a line says why and names no place you haven't found | the same |
| 13 | Given a save from 0.11.57 on, when it opens, then everything it had open is still open, and a game already in this region is shown its first place | a sample save |
| 14 | Given the test player starts a new game, then it opens all five places and crosses the river, without a stop. The lab writes down the day each opens | the Player Bot |
| 15 | You ride across the river, and the region feels like an old railway and not five more chores | Mark |

## Out of scope

- What is over the river: piece 3. The railcar goes a short way past the bank and stops.
- How Skull Lake South, and River and Swamp, are entered: pieces 4 and 5.
- The cave behind the shut door: after version 1.
- Final art, and the region's look by season: M4.
- Friends' games. They stay on their own build, 0.11.78.2.

## Questions, all answered by Mark on 26 December: the suggested answers stand

1. **When can the October event first happen?** You set it on the full moon before the October festival, once the line is clear. Our test player reached this region on day 58 in one game and day 73 in the other. That festival is on day 84, and its full moon is on day 77. Most players would clear the line too late and wait a year. *Suggested: if the line is cleared too late for it, it comes on the next full moon. After that, once a year, in October.*
2. **How long should this region take?** A year is 112 days. If this region takes a month, the last three regions start in winter. *Suggested: aim for about two weeks for the test player, from the gate to the river. You see its list of days before any number changes.*
3. **The place on the far bank.** One place counted in this region stands across the river, and is reached only from there. *Suggested: count it with Skull Lake North, and draw the border down the river. A game that has opened it keeps it.*
4. **The art request has to name what it wants drawn.** *Suggested: the lab builds with stand-ins, and sends the art request after you've played, so nothing is given away first.* Art Request 50 asks only for the October event and the map emblem, which give nothing away.
