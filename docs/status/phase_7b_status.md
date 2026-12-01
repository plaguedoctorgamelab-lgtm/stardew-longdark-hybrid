# Phase 7b status: A full life, stage two, the pleasures

Version 0.10.3, 1 December 2026. Built from `docs/Phase 7 Spec.md` stage two and Mark's Art Request 33 (K3, K4 and K5) and Art Request 34 sheets. As with 7a, all suggestions were taken.

## What's in

- **Passing time (T).** Press T wherever you are to see the quiet things you can do there. Pick one, then how long: a little while, an hour, or until lunch, supper or evening. Mark's vignette fills the screen with its one moving touch, drawn by the lab (firelight, falling snow, ripples, steam, stirring leaves, twinkling stars and a shooting star, a butterfly, the breathing light). The clock runs faster, and now and then a line drifts up. **Esc** stops where you are (the time still counts); **Enter** skips to the end. It's silent, as the spec asks.
- **Thirteen quiet activities,** each with its own places, hours and seasons:
  - read, sit a while (porch, water, the outlook, the meadow, town, a campfire, the station window in winter), sit quietly (with the breathing light), a nap (late morning to afternoon);
  - stretch (mornings), a swim (summer, by the water, not in rain), skating (winter, on the ice), snowshoeing (winter), a wash (station, cabins, towers, by a bathroom);
  - watching birds (with binoculars), sketching (with a sketchbook), the stars (a clear night), pottering in the garden.
- **Longer isn't better.** Each activity counts up to its own full time a day (sitting quietly, about twenty minutes; most others, about an hour). The pleasures together lift a thread only so far. Skipping them never lowers anything.
- **Books.** Eighteen invented books in nine kinds (Mark's K5 covers), sold at the grocery. Each is read a chapter an hour over several sittings, and finishing one gives a short reflection.
  - Skill books help Trailcraft, Surveying, Woodcraft, Foraging or Lore once; rereading is for pleasure.
  - Two cookbooks teach a recipe.
- **Lending.** Hold a book and press C at someone in town to lend it. They read it for a week or two, then leave it on the porch: it comes back to the station's chest, and the next time you talk they say what they thought. A book in a kind they love means more.
  - Townsfolk let their tastes slip in talk, and the Log's notebook writes them down ("Wren loves a good mystery and book of poems").
- **The little free library box,** made at a workbench and put up by a campground. A visitor's book turns up most weeks. X takes it, and leaves one of your finished books for the visitors.
- **Hobbies found by trying:** birdwatching, sketching, photography (camera photos), gardening, stargazing, cooking and reading. After a few tries the journal notices ("I think I'm becoming a bit of a birdwatcher") and later lines show it deepening. There are no levels. Keeping one up is good for Mind.
- **The evening journal.** When you go to bed in the evening, the journal opens with up to three small moments from the day, drawn from what really happened: people, places, sightings, finished jobs, books, a swim, a meal you made. Pick any (one is plenty) and *Write it*, or *Not tonight*. Earlier pages can be read from How I'm doing.
- **The slow day and its warning.** It comes only when the face has been low for three mornings running, and always after at least two mornings of warning lines. Never two in a row, at most one in seven days, never on the day off.
  - You wake late and the clipboard stays shut; the park runs as usual. If you have a pet, it keeps you company.
  - A slow day spent gently lifts the next morning noticeably.
- **Cooking with time.** In A full life, cooking at a fire takes half an hour, or most of an hour for a proper supper. Six new dishes with Mark's icons: hearty stew and apple crisp from cookbooks; corn chowder (Dot), bean chili (Teo), wild rice soup (Agnes) and cinnamon rolls (Wren), each taught once you're on three hearts.
- **The handbook,** "Looking After Yourself", in the journal: Mark's cover and six drawings, with a welcome from the Chief, Body, Mind, Heart, On a low day, and why the park service insists on the day off. No numbers.
- **Completion lines** (missed in 7a): when a job finishes in A full life, a short line now and then: bright when Mind is bright, flat when it's stormy, quick after a break.
- **Lines.** 230 new draft lines (506 in all), from `tools/lines_7b.py`.

## Suggested answers taken

1. Passing time is on its own key, **T**, rather than on X at each object, so it works anywhere and doesn't change what X already does.
2. The handbook lives in the journal (button on How I'm doing) rather than as an item, so it never takes a backpack slot.
3. The hobby items are sold at the Outfitters (sketchbook, bird list, star chart); books at the grocery (the spec's "general store").
4. A slow day keeps the park open, unlike the day off: it's the ranger who rests, not the park.
5. "At most one a week" is taken as at most one in any seven days.
6. The evening journal comes when you go to bed from six in the evening on, and in both ways to play (it's an optional comfort in Just the job).
7. The free library box gets one book a week while there are fewer than three in it.
8. The book club and the pet's play and walks wait for stage three (they're about people and the pet).

## Tests

`tests/test_pleasures_7b.gd`, 20 tests: reading and chapters, stopping and skipping, places, seasons and hours, pleasures lift and stop counting past their full time, Just the job gets the comforts but no threads, the slow day (warned, never two in a row, at most one in seven days, lifts the next morning, never in Just the job), skill books help once, cookbooks teach, lending comes back with friendship, hobbies noticed, the evening journal, bed without the page, cooking time in A full life only, townsfolk teach recipes, the free library, saving, every picture, no numbers.

## What to test

1. At home in the evening, press **T**. Read a book (buy one at the grocery first), let a line drift up, then press Esc partway. Read again and press Enter to skip.
2. Sit a while by the lake, on the porch and at the outlook; on a clear night, look at the stars.
3. Go to bed after six in the evening: pick a line or two in the journal. Then open How I'm doing and read Earlier pages and the handbook.
4. Lend a book to someone in town (hold it, press C at them), and wait for it to come back.
5. F1 has a Phase 7b row: **Low spell** makes the last week low, so the next mornings bring the warnings and then a slow day; **Slow day now** shows one at once.
