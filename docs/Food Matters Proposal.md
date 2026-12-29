# Food that matters

**Approved by Mark on 28 December 2026, as a reward and not a penalty. Built in 0.11.93.** The lab had proposed waking at half energy every day. Mark's version, below, replaces that.

- **Pillar:** the core loop: wake, choose the day, come home tired.
- **Estimate:** 1.5 lab days. The lab stops and asks at 2.25.

## The problem

There is no real reason to eat. In one game played to the start of fall, the ranger ate **no proper meals for seven days running**, and it made no difference you could see.

| | Today |
|---|---|
| Full energy | 270 |
| A night in a bed | Fills it, every time |
| Walking on trails all day | Uses about 120 |
| Energy left on three evenings in lab games | 194, 202 and 211 |
| Skipping meals | Lowers a hidden mood, and nothing says so |

There are 78 meals in the game, and most days none is needed.

## Not a hunger bar

The Game Bible says there is no separate hunger, and the lab agrees. A third bar is one more thing to keep topped up. The Bible also says "food and sleep restore" energy. Today sleep does all of it.

## The rule: a proper meal the day before means you wake full

| You slept | Ate a proper meal | Didn't |
|---|---|---|
| In a bed | Full (270) | Two thirds (180) |
| At a camp | Three quarters (203) | Half (135) |
| After passing out | Half (135) | A third (90) |

- **A proper meal** is any of the game's meals, or a supper somebody gives you. Snacks and coffee aren't.
- **It says so, kindly:** "You're hungry: no proper meal yesterday. Breakfast would help." Only on a morning after a day without one.
- **Starting out:** the first three mornings are full whatever you ate, and there are always two tins of beans in the station's chest in the first week.
- **The same in both ways to play.** Hunger never hurts you.

What a meal gives, what work costs, warmth and moods are as they were. A game from before opens with the energy it had, and its next morning is a full one.

## Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given a night in a bed, at a camp or after passing out, then you wake with the share in the table, in both ways to play | `test_food_matters.gd` |
| 2 | Given one of the first three mornings, then you wake with the full share | the same |
| 3 | Given the first week, then there is a proper meal to be had at the station every day | the same |
| 4 | Given no proper meal yesterday, then the morning says so, once | the same |
| 5 | Given a game from 0.11.57 on, then it opens with its energy as it was | sample saves |
| 6 | You want breakfast, and it isn't a chore | Mark |

## Systems used

Needs (what you wake with), rest and camping (which share), food (the station's tins). Nothing new. Numbers are in tuning under `energy.unfed`, and words are in the text table (D6).
