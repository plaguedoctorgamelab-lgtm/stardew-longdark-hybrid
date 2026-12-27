# M3: Feature Complete

**Approved by Mark 25 December 2026**, with the suggested answers and one change: how the last three regions are reached (question 4). Mark's rule was that M3 starts after M2 is signed off, because his friends may reach Hollowpine in spring. **On 26 December the lab was told to start it over the holidays, while friends are busy.** To keep the reason for the rule, friends play the frozen 0.11.78 build (git tag `friends-0.11.78`), and M3 goes on in Mark's build only. Piece 1 is built, in 0.11.79. The state of the park below was checked on 0.11.74.

## The goal

Every system that year one needs exists and works from start to finish. After M3, no new systems: M4 fills in content, and M5 fixes.

- **Pillars:** all five, led by "a big park you open by exploring it".
- **Works, not finished.** M2 showed what finished looks like, for spring. M3 brings the rest of year one to the point where it all works. Stand-in art is fine.
- **What a player gets:** all six regions, opening one after another by your region rules.

## Where the park stands

Regions you haven't reached are given by number only, as you asked.

| Opens | Region | Sites in the game | Approved, not built | Follows your region rules? |
|---|---|---|---|---|
| 1 | Lantern Meadows | 9 | 0 | Yes, since 0.11.64 |
| 2 | Hollowpine Woods | 5 | 0 | Partly: see below |
| 3 | Northern Line | 1 | 6 | The way in, and one of its three hints |
| 4 to 6 | Skull Lake North | 15 | 3 | The way in only |
| 4 to 6 | Skull Lake South | 2, moved in from Skull Lake North (Mark, 27 Dec) | 6 | Not yet: it has no way in |
| 4 to 6 | River and Swamp | 2, moved in from Skull Lake North (Mark, 27 Dec) | 6 | Not yet: it has no way in |
| | **Whole park** | **30** | **21** | |

Each new site has a kind of work no other site has, as you approved on 10 December. That is why the regions belong in M3 and not in M4: building them is how the last systems get made.

## The pieces, in order

Each is specced and estimated again before it starts, and ends with a check build. The lab stops and asks at half again over.

| # | Piece | What is in it | Lab days | Asks at |
|---|---|---|---|---|
| 1 | Hollowpine by your rules | The region design below | 2.5 | 3.75 |
| 2 | Northern Line | Its spec, its 6 sites, its lookouts and borders, and a hint at one site in each of the last three regions | 5 | 7.5 |
| 3 | Skull Lake North | Its 15 sites put in an order that leads you on, and 3 new ones | 4 | 6 |
| 4 | Skull Lake South | Its spec, its own way in, and 6 sites | 4.5 | 6.75 |
| 5 | River and Swamp | Its spec, its own way in, and 6 sites | 4.5 | 6.75 |
| 6 | Tools and keys | The tool belt (#192), and fewer keys to learn | 2 | 3 |
| 7 | A whole year, checked | The test player plays from day 1 to the last day of winter. The lab checks the code against the system map, as at the end of every milestone, and fixes what it finds. Mark, 26 Dec: it also gives him a table of the day each region opens across the whole year, to see whether the last three have enough time | 2.5 | 3.75 |
| | **Total** | | **25** | |

**About the estimate.** M1 was planned at 43 lab days and its five overhauls took 29. M2's pieces have mostly come in under too. New regions carry more unknowns, so the lab hasn't trimmed the numbers. Your art and play time are extra: expect one art request for each of pieces 2 to 5.

**Code that moves along the way.** `jobs.gd` is the last file far over 1,500 lines (2,486), and every region touches it, so piece 1 splits it. The numbers still in code (543) keep coming down as each piece touches them.

## When M3 is done

1. All six regions open in your order, by your rules, in one game played from day 1.
2. All 51 sites can be found, worked and opened, except any you decide to hold back.
3. Skull Lake North, Skull Lake South, and River and Swamp open in any order, and none needs another.
4. The test player finishes the year with nothing blocked.
5. You sign off a list of every system in version 1. After that, no new ones.
6. Friends' long games still open, with everything they had.

## Hollowpine's region design

You have opened two of its five sites, the Charcoal Kiln and the Sap Camp. The other three are called **the lookout, the night place and the last place** here, so nothing is given away.

### How it is today

| Your rule | Today |
|---|---|
| Opened by the region before | **Yes.** The Old Fire Road's gate, once Lantern Meadows' four sites are open |
| Lookouts show the sites you can see, at their real spot, by name | **No.** The lookout shows nothing |
| Every other site reveals the next, as a small circle with a vague name | **No.** The five vague names are written, but nothing ever puts them on the map. The Chief mentions the kiln, and only if you have already found the bridge |
| The region before gives what opens the next | **Yes.** The last place gives the key to the Northern Line |
| Closed borders say why | **Yes**, at each gate. The gate to the Northern Line also names the last place, which gives it away |
| Fast travel | **Yes**, since 0.11.64 |

**What that felt like:** in your game, Hollowpine opened on day 17, and the kiln, its first site, was found on day 23.

One more thing differs from the plan you approved on 15 December. The last place should wait until the other four are open. Today its job begins as soon as you find it.

### The chain

| When you open | The map shows | How |
|---|---|---|
| **The Old Fire Road** | The Charcoal Kiln | Small circle: "Kiln?" |
| The Charcoal Kiln | The lookout | Small circle: "Tower?" |
| **The lookout** | The Sap Camp and the night place | Real spot, with its name |
| The Sap Camp or the night place, whichever is first | The last place | Small circle: "Station?" |
| **All four** | The last place's job can start | Until then, its notice says what it waits for |
| **The last place** | The gate to the Northern Line | You unlock it yourself |

It runs south to north, the way you walk in. Finding a place by walking to it still counts, whatever the map has shown.

### Borders

| Beyond it | Barrier | What opens it |
|---|---|---|
| Lantern Meadows | The Old Fire Road's gate (built) | Already open: it's how you came in |
| Lantern Meadows, to the east | A gate bolted on the woods' side (built) | You, from inside, once the last place is open. A shortcut home, never a way in |
| Northern Line | A padlocked gate (built) | The last place's key. Its line changes to say why it's shut without naming the place |

Until the Northern Line opens, it stays shaded on the map with no detail. When it does, it hints at one site in each of the last three regions. Two of those three sites aren't built, so that part comes with piece 2.

### Pace

- A new place to walk to every two or three days.
- The first walk begins the day the gate opens, because the map already shows a circle.
- The test player plays through Hollowpine and the lab writes down the day each place opens. You see that list before any number changes.

### Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given the Old Fire Road is opened, then the kiln shows as a small circle with its vague name, and no other Hollowpine site shows | a new `test_hollowpine_region.gd` |
| 2 | Given the lookout is opened, then the Sap Camp and the night place are on the map at their real spots, by name | the same |
| 3 | Given each other site is opened, then only the next one shows, as a small circle | the same |
| 4 | Given fewer than four sites are open, when you read the last place's notice, then it says what it waits for, and its job can't start | the same |
| 5 | Given a gate is shut, when you press X at it, then a line says why and names no place you haven't found | the same |
| 6 | Given a friend's older game, when it opens, then every Hollowpine site found or opened is still so, and a last place already begun can be finished | a sample save |
| 7 | Given the test player starts a new game, then it opens all five sites and the gate to the Northern Line | the Player Bot |

**Systems used:** Regions, Jobs and what a job gives, Map state, Notices. Nothing new.

### As built (0.11.79, 26 December)

- The chain, the borders and the last place's wait are as above. The tests are `tests/test_hollowpine_region.gd`.
- **Two ways round the wait are closed.** The last place's key could be taken before its job began, and the shortcut gate could be unbolted from the woods at any time. Both now wait, and say so.
- **A third way round, found in review:** the last place could be built, joined and signed before its job. A site can now wait for something before it opens (`waits` in the sites table). The lookout uses it too, for its aerial, so opening it always shows the next two places. A site already open in an older game stays open.
- **A fault from 0.11.3, found by the test player:** the kiln's ash pit asked for 6 firewood, because a later job's spot is on the same tile and took the press. With 6 firewood in the pack the later job was done early and the pit could then be tidied, so it was a snag and not a dead end. The friends' build got the fix in 0.11.78.1.
- **The dig flags for the kiln and the lookout, found by the test player,** marked a dig of over 100 tiles across the ridge and the river. The Kiln Track stops three tiles short of the fire road and again by the kiln, and the flags now follow the way with the least to dig. No other site's flags changed. The join steps point at the Chief's Kiln Track job. The friends' build got the fix in 0.11.78.1.
- **Unflagged trail, found by the test player:** the old trail to the fourth place stops two tiles short of the Kiln Track, and one gap's flag stood a step off the trail, so it never counted as dug. A test now follows the flags alone to all five places.
- **Lost rewards, found by the test player:** what didn't fit in a full pack and a full station chest was lost, in 23 places in the code. One was the part the last place's railcar needs, with no other way to get it. The chests' owner now makes room (`structures.keep`), a test holds everyone to it, and a game that lost such a part gets it back when it's opened. The friends' build got the fix in 0.11.78.1.
- **A trap, found by the test player:** whoever slept in the Fire Tower on the last night of autumn woke in a pocket of 240 tiles for the whole winter, with no map travel. The ranger now comes down to the station, on that morning or on opening a game saved there. The friends' build got the fix in 0.11.78.1.
- **The day each place opened, in two test games,** each played from a new game to the gate east without a stop:

  | Place | Game one | Game two |
  |---|---|---|
  | Old Fire Road (Lantern Meadows done) | 21 | 21 |
  | Charcoal Kiln | 32 | 32 |
  | the lookout | 36 | 33 |
  | Sap Camp | 38 | 41 |
  | the night place | 70 | 54 |
  | the last place, and the gate east | 73 | 58 |

  Seasons are 28 days, so the woods are done in the fall of the first year. The night place takes three clear nights with no full moon, and it's the long wait. The test player walks straight from job to job, so a person will be slower. No numbers were changed: that's for Mark to say.
- **The pink square** on the notice for a pinned note, in every build since 0.10.11, was a picture never made. The notice shows the job's own badge from 0.11.80.
- **The Chief's first job in the woods** named the lookout. It now says only "up the hill".
- **A reward card still gives a place's full name** where the map gives a vague one. Lantern Meadows does the same, so it was left alone: a question for Mark.
- Save version 5: a game already in the woods is shown what its opened places show now. A damaged save from an older version names its missing part before the step reads from it.
- `jobs.gd` went from 2,486 lines to under 1,500, in four files with one owner.

## Not in M3

- The other ten townsfolk done to the standard of Wren, Marge, Bev and Sol: M4.
- Summer, fall and winter finished the way spring was: M4.
- Final art and sound for the new regions: M4.
- What comes after dating (#188) and the postcard board (#187): still parked.
- A controller. Keyboard and mouse only, as the Game Bible says.

## Questions, all answered by Mark on 25 December

The suggested answers stand, except for question 4.

1. **Is this the right cut?** All six regions working in M3, and all the finishing in M4. (Suggested: yes.)
2. **Hollowpine's chain.** Does the order above feel right? (Suggested: yes.)
3. **The last place waits for the other four**, as you first approved. (Suggested: yes. Games that have already begun it carry on.)
4. **Two regions need a new way in.** On 10 December, the way into Skull Lake South was through Skull Lake North, and River and Swamp came after both. Your later rule says none of the three may need another. **Mark's answer:** none of the three may need another to be finished first, but the way in can be from any side. Skull Lake South doesn't border the Northern Line, so each region's spec designs its own way in: for example, River and Swamp through the high water from Lantern Meadows, and Skull Lake South by boat or from River and Swamp. The thing that opens each can still come from the Northern Line.
5. **The cave.** (Suggested: after version 1. Its one site in the Northern Line stays a place you can find but not enter.)
6. **Fewer keys.** The game has about 15. The jobs, map, journal, guide, people and Make things pages would become tabs of one book, opened with one key, and the old keys would still work. (Suggested: yes, in M3, so every region is built with it.)
7. **Hester and Books, and Moose & Beaver** were frozen until after M2. (Suggested: unfreeze them for M4, as content.)
