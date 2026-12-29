# Food that matters

**A proposal for Mark. Nothing is built.** 28 December 2026, checked against 0.11.92.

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

## The idea: sleep rests you, food fills you

**You wake at half energy, and a meal does the rest.**

| You slept | You wake with today | You would wake with |
|---|---|---|
| In a bed | 270 | **135** (half) |
| At a camp | 203 (three quarters) | **108** (two fifths) |
| After passing out | 135 (half) | **68** (a quarter) |

- **A light day** uses about 70, so one meal keeps you comfortable.
- **A hard day** uses 150 or more, so you need two.
- **Meals are worth it.** Most give 45 to 110, and the best gives 220.
- **Snacks and coffee** still help, as now.
- **It says so.** For the first week you wake to "You're hungry. Breakfast would help." After that it only speaks up if you ate nothing the day before.
- **It's gentle.** Hunger never hurts you. The only cost is the energy you don't have.

**Starting out:** the first three mornings are full, as now, so nobody is caught out while learning. There is always something to eat at the station in the first week.

**What it gives the game:** a reason to cook, to use the garden, to stop at the Moose & Beaver, and to pack lunch before a long walk.

## What stays the same

Warmth, the size of the bar, what each meal gives, what work costs, how meals affect mood, and "Just the job" having no mood at all. Long games open as before, and it starts with the next night's sleep.

## The risk

It makes every day a little harder, and the far regions most of all. So the numbers are three settings that can be changed in a minute, and you would play a few days before it's kept.

## Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given a night in a bed, at a camp or after passing out, then you wake with the share in the table | `test_food_matters.gd` |
| 2 | Given one of the first three mornings, then you wake full | the same |
| 3 | Given an empty purse and an empty pack, then there is food to be had at the station all through the first week | the same |
| 4 | Given you ate nothing yesterday, then the morning says you're hungry, once | the same |
| 5 | Given the test player eats breakfast and one more meal, then it opens Lantern Meadows without passing out from tiredness more often than before | the Player Bot |
| 6 | Given a game from 0.11.57 on, then it opens with its energy as it was | sample saves |
| 7 | You want breakfast, and it isn't a chore | Mark |

## Systems used

Needs (what you wake with), rest and camping (which share), wellbeing (it already counts the day's meals, and says the morning line). Nothing new. Numbers go to tuning, and words to the text table (D6).

## Questions, with suggested answers

1. **Use the energy bar, with no hunger bar?** *Suggested: yes.*
2. **Wake at half?** *Suggested: yes, to start with. At two thirds, a light day would still need no food.*
3. **The same in both ways to play?** *Suggested: yes.*
