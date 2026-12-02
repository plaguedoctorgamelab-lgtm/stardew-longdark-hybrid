# Phase 7d status: Moose & Beaver

Version 0.10.9, 2 December 2026. Built from `docs/Moose & Beaver Spec.md` with Mark's Art Request 36 sheets, taking all six suggested answers from the 0.10.8 email. This is the last part of Phase 7.

## What's in

- **The place.** A low wooden roadside restaurant at the east end of Humdrum's main road, just inside the park gate and across from the carpentry, so it's the first light you pass coming into town. Mark's carved statue of Murray and Bev stands by the lot, with a bench by the door.
- **Day and night.** By day it's Mark's day picture. At night it's his night picture, and its gold windows, lamps and red-and-green neon shine above the night's darkening, so it's the brightest light on that edge of town.
- **Always open.** Open every hour of every day, including past midnight, on days off, at festivals and in storms. The door says "24 hours, every day".
- **Inside.** Four window booths, the long counter with its stools, the rotisserie turning (Mark's two frames take turns), the menu board, the farm photos, the sourcing sign and the tip jar.
  - The season's promotion poster hangs on the wall.
  - In winter the windows steam up and the coat rack fills with parkas.
- **The counter people.** They aren't townsfolk: no hearts, gifts or birthdays. Each has a walk sheet, two faces and their own lines in turn.
  - **Lorraine** works 6 am to 10 pm.
  - **Desmond** works 10 pm to 6 am.
  - On a stormy night: "The whole town seems to be here, waiting out the weather."
- **The menu.** Eat here or take away (take-away is a proper meal in the pack, like a packed lunch). It's the cheapest food in the game, every price below the Percolator's and Casa Luna's.
  - Any time: poutine (9g), beaver tails, butter tarts and Nanaimo bars as treats, and coffee, tea and cocoa (3g).
  - Breakfast until 11: pancakes, the breakfast sandwich and porridge (6 to 7g).
  - From 11: rotisserie chicken (12g), tourtière, split pea soup and the chicken wrap (8 to 10g).
  - Seasonal specials: maple taffy (winter and spring), strawberry beaver tail (summer), pumpkin soup (autumn).
  - Dishes that aren't on yet say when they're served rather than "sold out".
- **A full life.** Proper meals count for Body and treats don't. Eating with a friend counts for Heart, as anywhere. The journal has its own lines for a late plate and for a meal here. **T** in a booth passes time with Mark's window-booth picture, snow falling past the window only, with lines of its own.
- **Just the job.** Proper meals leave you "well fed" (walking costs less for a while), as all proper meals do there. Hot dishes warm you.
- **The usual.** After three late visits, Desmond asks "The usual?" with your most-ordered late dish. Yes buys it to eat here.
- **The seasonal gifts.** Each season has its promotion: Spring Thaw pins, Summer Paddle figurines, Harvest Days glasses and the Winter Bake's knitted ornaments.
  - A proper meal brings one gift, at most once a day, and it's a surprise which. It's never one you already have, so a set takes four meals.
  - When the set is complete, the counter person cheers you, and no more come that season.
  - A missed gift comes back the same season next year.
  - A full set unlocks nothing: it just looks nice.
- **The collector's shelf** comes with your first gift. Set it down at the station and every gift you've had stands on it, a board for each season. If your pack is full, it's sent to the station chest.
- **The Moose & Beaver mug** (15g) is a decoration for the station.
- **The tip jar:** 1g from the counter's Tip stamp.
- **Regulars.** Gus comes in for an early coffee every morning, Marge and Nell have Saturday breakfast, and Sol drops in late in the evening.

## Suggested answers taken (from the 0.10.8 email)

1. It stands at the east end of the main road, just inside the park gate.
2. It's stage 7d, the last part of Phase 7.
3. Lorraine is the day manager and Desmond the night cook.
4. Prices are about half of Casa Luna's.
5. Just the job's buff is the "well fed" that every proper meal gives there, and hot dishes warm you.
6. The regulars are townsfolk already in the game.

## What differs, and why

- **Prices are in gold** (the game's money), not dollars as the email had them.
- **Mark's gift shelf is a standing cabinet** (four shelves, one per season), so it stands on the floor rather than hanging on a wall.
- **The late-night trucker** is only mentioned in Desmond's lines, not seen.
- **The to-go bag picture** is used as Moose & Beaver's clip on the shop clipboard. Take-away dishes keep their own pictures in the pack.
- **The booth vignette** was drawn wider than the screen, so the middle 16:9 is used. It keeps the ranger, the meal and the whole window.

## Tests

`tests/test_moose_beaver_7d.gd`: 16 tests covering the spec's list:
- open at every hour of every day;
- cheaper than the town;
- meals and treats;
- take-away;
- buffs only in Just the job;
- the usual after three late visits;
- old saves;
- gifts never twice, one a day and none after the set;
- missed gifts the next year;
- a full set unlocks nothing.

Plus the pictures, the winter room, the storm line and passing time in a booth. The full suite passes in both ways to play.

## Files

- `tools/cut_ar36.py` cuts the six sheets.
- `tools/gen_7d.py` writes the content. It runs the 7c chain first, so run it after editing any Phase 7 lines.
- `tools/bake_town.py` places the building.
- `scripts/town/moose_beaver.gd` has the restaurant's own parts.

## What to test

1. Walk into town after dark: can you see Moose & Beaver glowing by the park road? Go in and talk to Desmond.
2. Eat there three nights running after 10 pm. On the fourth, does Desmond ask "The usual?"
3. Have a proper meal there on four different days in one season. Do you get all four gifts, then the "whole set" line? Set the shelf down at the station.
4. Try the menu at breakfast and at supper. Does it feel cheap but not so cheap that Casa Luna and the Percolator feel pointless?
5. Take a booth with **T** late at night. Does it feel like coming home?
