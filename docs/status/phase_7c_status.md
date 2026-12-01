# Phase 7c status: A full life, stage three, the people

Version 0.10.5, 1 December 2026. Built from `docs/Phase 7 Spec.md` stage three and the spoiler addendum, with Mark's Art Request 35 sheets. As before, all suggestions were taken. **This file has no spoilers:** the surprises are described by kind only, as the addendum asks, and are counted, not quoted.

## What's in

- **Kindness from townsfolk.** Once you have a few friends, about one small surprise a week. Some are left on the porch (Mark's covered basket appears by the station door; X picks it up, note and all), some are made for you, some are small acts in passing. Closer friends do it more. Some come when friends notice you've been low, and at least as many come on ordinary days. Each townsperson has their own, in their own voice.
- **Invitations.** Friends ask you along: supper, cards, a walk, fishing, shooting stars on the green, and, from a partner, a picnic on your day off. When the time and place are right, the invitation is at the top of the **T** list, and Mark's vignette plays. The first day off always has one, and winter brings more.
  - **Missed plans** are met with understanding next time you talk; nobody is ever hurt.
- **Kindness back.** Hold food, forage or flowers and press **C** at a friend's front door in town to leave it on their step: they'll mention it. **Have a friend over** on the station porch in the evening (T). Lending books from 7b counts too. Kindness given is good for Heart.
- **First names.** Close friends and your partner use your name every day; on your day off, everyone does, with a greeting now and then. Acquaintances say "Ranger" (A full life only).
- **The book club** meets on the green on your day off, once you know a few readers' tastes.
- **Letters.** The Chief writes (a welcome, each season, and now and then otherwise), and so do the ranger's parents (each season and on the birthday, about what has really happened in your year). Now and then a parcel comes. **Write home** at the station desk (T). Their sayings join the weekly quotes after their first letter.
- **The pet.** Play at home or on the porch, and walk the dog. The pet meets you at the door after a while away. A cat gets its own pictures: playing with a string, on your lap while you read, and on the porch on a slow morning.
- **Staff** take their own day off, never yours, and send you home late on a hard day. **Visitors** leave thank-you cards in the suggestion box now and then, and sometimes stop to thank you when a job is done.
- **Memories of what helped.** When the face comes back up after a low spell, the game remembers what you did in those days. The next time you're tired or low, How I'm doing says so, in your words.
- **The season page.** On each season's first morning: Mark's picture for the new season, what helped most last season, how the aim went, and "Something I'd like to do more of this season" (pick one, or nothing in particular).
- **The yearly review** gets a new section in A full life, "The ranger's year", and a page of its own in the journal with Mark's picture.
- **Rare moments** and a few light touches of the last ranger, each once or twice a year at most.
- **Pictures:** Mark's eight AR35 vignettes are nearly square, so they're shown framed on a cream mat, not stretched. The lab draws fireflies and a lamp's glow as their moving touches.
- **Content:** 44 kindness and invitation rows, 37 letters, 12 family sayings, 121 new lines (627 in all), 16 of them spoiler lines kept out of the sample sheets.

## Suggested answers taken

1. Taking up an invitation happens through **T** at the right time and place, like the other quiet activities.
2. Leaving something on a step is **C** at the door with the thing held (food, forage, flowers or a keepsake).
3. The ranger's birthday is day ten of their favourite season (summer if none was chosen).
4. Letters and kindness happen in both ways to play; anything that reads the ranger's mood (noticing, the Chief's note of care, first names by rule, memories) is A full life only.
5. Staff take their day off three days after the ranger's usual one, a different day for each person.
6. The near-square vignettes are framed on a mat rather than cropped.

## Tests

`tests/test_people_7c.gd`, 27 tests, one or more for each surprise as the addendum asks:
- kindness on ordinary days, porch gifts with their notes, noticing on low days, a gift left on a step remembered;
- an invitation taken up, a missed one met with understanding, the first day off's invitation, first names, the book club;
- the Chief's welcome and seasonal letters, a note of care with an extra day off (the park stays open), letters from home about the real year, writing home, the family's sayings, the birthday, parcels;
- the pet and the cat's pictures, the greeting at the door, staff days off, a visitor's card;
- memories of what helped, the season page, the yearly review's section (and none in Just the job), rare moments staying rare, the last ranger's touches happening once;
- every surprise a spoiler row, no numbers or guilt, saving, every picture.

## What to test

1. Make two or three friends (three hearts or more) and play a couple of weeks: watch for things on the porch and for invitations. Take one up with **T** at the time it says.
2. Hold some berries and press **C** at a friend's front door. Talk to them the next day.
3. On your day off, talk to people in town. Then try having a friend over on the porch in the evening.
4. Read the letters in the Log. When one comes from home, write back at the station desk (T).
5. Wait for a new season's first morning (or use F1 to skip a season) and read the season page.
