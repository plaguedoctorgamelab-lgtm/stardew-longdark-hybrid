# The Strange Addition (M3, before M4)

**Approved by Mark 31 December 2026, with three additions, which are in the text below. It's built after his beginner playthrough and its fixes, in the order given here.** It covers three things from his Strange Plan and nothing else: **ranger looks**, **the collecting page with rocks**, and **the big story shape with the spring story in it**.

- **Pillars:** Weird, cozy and unexplained; A big park you open by exploring it; Your day, your whim.
- **Estimate:** 10.5 lab days. The lab stops and asks at 15.75. **If ranger looks runs past its 3 days, the lab tells Mark then,** and drops hair styles before it lets the build run late.
- **When:** after the beginner playthrough of 0.11.98 and its fixes.
- **Spoilers:** Mark chose the kids, their mood and their picture. The lab chose the favor, the place, the timing and one twist. Those are in the sealed notes, and this spec only says that they exist.
- **The friends' build** gets none of it. Their long games still open when they move to a newer build.

## 1. Ranger looks (3 lab days)

**What you see.** On the sign-in sheet of a new game, beside your name, your ranger stands in a small window and turns round. You choose:

| Choice | How many |
|---|---|
| Body | 2 |
| Skin | 6 |
| Hair style | 5, today's among them |
| Hair color | 8 |
| Hat | the ranger hat, or none. Hats you get later go over any hair |

- Every choice goes with every other, and changes nothing but looks. No line in the game changes with it.
- You can change it all later at the station, from the clothes page of your pack.
- Your ranger looks right everywhere they're drawn: walking, waving, in the canoe, cart and railcar, in every coat and hat, in town scenes, and in the five small mood faces.
- **An older game keeps the ranger it has**, down to the pixel, until you change it.

## 2. The collecting page, with rocks (3 lab days)

**What you see.** The field guide gets a Rocks page with 12 grey shapes on it. Now and then, picking up stones, digging or breaking a boulder turns up a rock worth keeping. It fills in its shape on the page, with its name, where you found it and one line in your own voice.

- **A rock takes no room in the pack.** It goes to the page, and onto a shelf at the station that appears with your first one.
- **Where you look matters.** Each rock belongs to certain ground or regions, and a grey shape gives a hint. Four can be found in Lantern Meadows, so the first weeks have some.
- **Looking is never a chore.** Chance decides only how soon. If you keep looking in the right ground, the rock is certain to turn up after a set number of tries. The number is in tuning (`rocks.sure_after`, 12 to start with), and your tries are kept when you save.
- **One is odd.** Nobody says so.
- **Nothing is owed.** No job, no gold, no deadline. A full page earns a badge.
- **Shared, so M4 only adds content:** birds and constellations will use the same page, states and badge.

## 3. The big story shape (2.5 lab days)

Five steps, the same for every big story:

| Step | What happens |
|---|---|
| Hint | A small sign in the park. Someone in town may mention it too, without noticing it's odd |
| Glimpse | You see something, briefly, at its place and time |
| Favor or gift | They want something small. You can help, or not |
| Picture | A full-screen picture, once |
| Badge | On the badges page of the journal |

**The rules it keeps**

- **Always optional.** It never blocks a job, a region or another story.
- **Never lost.** Each story has its season. If the season ends, it waits where you left it and goes on when the season comes back.
- **One thing at a time.** Two stories never start on the same day, and none starts during First Days.
- **No town needed.** Someone who never goes to town still gets the park's own hint.
- **Never explained, never sinister,** and at most one odd thing a day in town, as now.
- **Quiet.** No pop-up says a story has begun. Once someone has asked you for something, it's on your clipboard like any other favor.

## 4. The spring story: the kid astronauts (2 lab days)

Two girls and a boy in patched suits, stranded and loving it. You help them build a portal, half machine and half magic. In the picture, they wave from the glowing portal.

- It happens in Lantern Meadows, in spring, and starts in the second week, so it falls inside the first three weeks of play.
- Everything they need can be had by then.
- The portal grows as you help: a few parts, half built, then glowing.

## Systems used, and why nothing new owns them

| Part | Owner on the system map | What changes |
|---|---|---|
| Looks | Wardrobe (39) and the ranger's sprite in the world view (77) | A look beside the clothes, and hair drawn between the ranger and the hat. New table `ranger_looks` |
| Choosing | The sign-in sheet and the pack page (82) | The small window the ranger stands in is already in the code, unused |
| The page | Wildlife (56), which owns the field guide | Pages come from a table, and an entry can be "found" as well as sketched or photographed. New table `collections` |
| Finding rocks | Forage (46) and Land (21) | They ask Wildlife whether a rock turned up |
| The shelf | Home (the station's furniture) | One new piece, filled from the page |
| The stories | Oddities (69), the owner of odd things | It learns to see things in the park, not only in town. New table `spoiler_stories`. Where a story stands is a fact (D3), so it needs no new store |
| The favor | Jobs, as the strange neighbors' jobs already work | One row |
| The town's hint | The day's chat line, already on Town Talk's What speaks list (D9) | One line, with its conditions |
| The picture | First Days' scenes (48) | It can show one of Mark's full pictures as well as a built scene |
| Badges | Year (51) | Two rows |

**Saves:** version 15 adds the look, the rocks found and the tries, with a numbered step and a sample save (D5). **Numbers** go in tuning and words in the text table (D6). **D11** now has Mark's sentence of 31 December.

## Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given a new game, when a look is chosen on the sign-in sheet, then the ranger wears it in the park, in town, in a room and on every vehicle | `test_ranger_looks.gd` |
| 2 | Given any body, skin, hair and color, when any hat or coat goes on, then every picture it needs exists and lines up | the same, over every combination |
| 3 | Given a long game from 0.11.57 or later, when it opens, then its ranger looks exactly as before and nothing else has changed | the same, on the sample saves |
| 4 | Given a look is changed at the station, when the game is saved and loaded, then it stays, and no number in the game has moved | the same |
| 5 | Given ground where a rock belongs, when the player looks there, then the rock is found once, fills its shape, and takes no pack slot | `test_collections.gd` |
| 5a | Given the worst luck there is, when the player has looked in the right ground `rocks.sure_after` times, then the rock turns up on that try, on every seed; and saving and loading between tries loses none of them | the same |
| 6 | Given a full pack, when a rock is found, then it's still kept | the same |
| 7 | Given the first rock, when you next enter the station, then the shelf is there with it, and every later rock joins it | the same |
| 8 | Given all 12 rocks, then the badge is earned; and four of the 12 can be found in Lantern Meadows alone | the same |
| 9 | Given a story's season and place, when the steps are done in order, then hint, glimpse, favor, picture and badge come in that order, each once | `test_big_stories.gd` |
| 10 | Given a story left at any step, when its season ends and comes back, then it goes on from that step | the same |
| 11 | Given a player who never goes to town, then the park's own hint still comes | the same |
| 12 | Given the town's hint, then it's the day's chat line, never says anything is odd, and counts toward nothing else | the same, and the data check |
| 13 | Given the story is ignored all year, then no job, region or other story is held up | the same, and `test_year_one` |
| 14 | Given a new game, when the test player follows the spring story, then its picture comes by day 21, on two seeds | the test player |
| 15 | Given the second spring, when the story was missed in the first, then it can be done whole | `test_big_stories.gd` |
| 16 | **Mark's play check:** he starts a new game, chooses a look, finds a few rocks and follows the spring story to its picture. It passes if he'd call it warm, strange and never a chore | Mark, on the check build |

Then a fresh reviewer, a full test run and a check build. Line 16 comes last, on that build.

## The order it's built in

Looks, then the page and rocks, then the story shape, then the spring story. Each is its own commit, and one check build at the end holds all four. **The friend who has never played** waits for the folded map, built right after this (Mark, 31 Dec, later the same day: `docs/Folded Map Brief.md`).

## Out of scope

Everything else in the Strange Plan: the other four stories, the sightings, birds and constellations, magic cooking, places and extras. Townsfolk don't comment on your looks. No sounds are asked for yet.

## The lake monster, checked as you asked (not part of this)

Your change works, with **one clash: no shore of Skull Lake can be reached in the first summer.** Summer is days 29 to 56. In the two year-check games Skull Lake opened on days 64 and 74.

- **What fits:** the Dusk River runs into the lake, and its bank was reached on days 23 and 28. His hint and first shadow can be there, from the shore, in the first summer. Nothing moves, not the canoe and not the regions.
- **The canoe scene fits in the first autumn, but not with much room.** The canoe can be built once the far bank is reached, on days 68 and 76 in those games, and the lake freezes on day 91. A slower player will see it the next summer, as you said.
- **For M4:** his season runs from the start of summer until the lake freezes.

## Mark's answers (31 December)

1. **The river's bank counts as the shore** in the lake monster's first summer: yes.
2. **The two bodies have no names,** only pictures: yes.
3. **The kids have names:** yes. The lab picks them, and Mark hears them in the game.
4. **Choosing a look can be skipped:** yes.
