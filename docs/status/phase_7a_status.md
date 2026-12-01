# Phase 7a status: A full life, stage one

Version 0.10.0, 30 November 2026. Built from `docs/Phase 7 Spec.md` and Mark's `docs/Phase 7 Voice Guide.md`, with his Art Request 33 sheets K1 and K2 (and the packed lunch from K5). The designer asked for all suggestions to be taken, so the step-zero survey below was built straight on, not held for approval.

## What's in

- **Two ways to play.** The sign-in sheet has three new lines, each a click to change: *Way to play* (A full life, the default, or Just the job), *Usual day off* and *Favorite season*. The way to play can be switched from the journal page at any time; it starts the next Monday. Switching on starts the ranger at content. Old saves load in Just the job.
- **Body, Mind and Heart.** Each day closes on waking with a hidden score for each thread; a thread is the last seven days, the newest counting most. Worked out on waking and at one o'clock only. Needs met score about nothing, so an untended ranger settles to fair; only neglected needs pull below it.
  - Body: sleep length and where (own bed, cabin, bedroll, a wet bedroll), a regular bedtime, proper meals, moving about, getting cold.
  - Mind: the day off (taken and rested), long working days, time outdoors not working (walking slowly with Shift counts fully; work counts a little; past about four hours a week it adds little).
  - Heart: talking with townsfolk you know, gifts, meals together, festivals, and a few contacts over the week.
- **The face** beside the clock: Mark's five expressions. A click (or H) opens the journal.
- **How I'm doing,** on Mark's notebook spread: three little skies with the thread marks, a line in the ranger's own words for each, which way things are heading, a look ahead when something is slipping, the week's day off and the way to play. It's also the eighth patch on the game menu.
- **Sleep and meals.** A meal is not a snack: proper meals are marked in the food table (apples, berries and sweets are snacks). Breakfast, lunch and supper have loose windows; late meals count. Eating with a friend nearby counts for Heart. **Packed lunch**: a sandwich and an apple, made anywhere, a real meal on the trail. Collapsing counts as a poor night; the rescue and its cost are unchanged.
- **The week.** From week two, the first morning opens on the weekly page: Mark's seasonal picture, a public-domain quote (never twice in a year; a few from the game's world once the town is open), the week just gone in a line or two (only what went well), the day off to choose (last week's choice pre-filled), and something to carry this week. Enter or *Begin* closes it.
- **The day off.** The clipboard is stamped DAY OFF; no job is given, finished or rewarded (the morning's new jobs, and a season's turn, wait for the next working morning). Beyond the station's grounds the park is closed to the ranger: a step farther out is turned back with a line, and tools won't work out there. Waking in the park, the way home is open. Without staff the gate has the CLOSED TODAY sign and no visitors come; with staff a note says they've got it, and the park earns as usual. In a festival week the page offers the festival day, the day after, or the usual day.
- **The bright side and the stormy side.** Body clear: +10% energy cap; stormy: −5%. Mind clear: work goes 10% quicker; stormy: 5% slower. Fresh focus, the first two hours of work after a day off or a good night after a poor one, is as quick as Mind clear. Heart clear: townsfolk sometimes let slip a gift they'd love.
- **Just the job** is today's game plus meal buffs: a proper meal leaves the ranger well fed for three hours (walking costs a fifth less).
- **Lines.** 276 draft lines in `data/content/wellbeing_lines.json`, from Mark's guide, and 30 quotes in `weekly_quotes.json`. No common line repeats within two game weeks; when a slot runs dry the game stays quiet. `tools/gen_7a_lines.py` writes both tables.
- **F1** has a Phase 7 row: switch the way to play now, make today a day off or a work day, show the weekly page, set a thread, show the hidden state.

## Step zero: the impact survey (taken as approved)

Every place Phase 7 touches the existing game, and how. Each change asks `wellbeing.is_full()` first, so Just the job plays exactly as before.

| Existing system | Where | What 7a adds |
| --- | --- | --- |
| Energy | `needs.gd` `max_energy`, `walk_cost` | A cap share (Body) and a walk share (Just the job's meal buff), both 1 unless changed. Existing tuning untouched |
| Timed work | `game_session.gd` `work_minutes` | Repair, chop, clear, dig, craft, boardwalk, signs, map, upkeep, shoo and facilities go through it: Mind's share and fresh focus, with leftover minutes carried |
| Jobs | `jobs.gd` `event`, `update`, `morning` | Nothing given, counted or finished on a day off; the morning's draw and a season's turn held to the next working morning |
| Park gate and visitors | `park.gd` `_morning` | No arrivals or cabin booking on a day off with nobody to cover |
| Moving | `game_session.gd` `move`, `travel_to` | On a day off a step away from home beyond the station's grounds is turned back; fast travel only to places near home |
| Work tools | `hammer`, `chop`, `clear_obstacle`, `dig`, `lay_boardwalk`, `begin_place`, `start_survey`, job spots | "Not today" out in the park on a day off |
| Food | `eat`, the shops' "eat here" | Meals told apart from snacks (a `meal` flag in `foods.json`); the meal is noticed |
| Sleep and collapse | `sleep`, `camp_sleep`, `collapse` | Where and when the ranger slept; collapse counts as a poor night. Rescue unchanged |
| Townsfolk | `_talk_to`, gifts, festivals | Contacts counted; Heart bright adds a gift tip now and then |
| Waking | `_on_day_started`, the wake-up note | The day closes first; the morning line goes over the item bar (a note only when there's more to say) |
| Saves | `to_dict`, `from_dict` | A `wellbeing` block; none means Just the job |

**Time with people, defined:** a talk with a townsperson at a heart or more, a gift, a meal with a friend nearby, or a festival. A first hello to someone new doesn't count. About three a week keeps Heart from clouding.

**Winter:** Phase 6 already makes winter quieter (fewer visitors, some sites shut, fewer seasonal jobs), so 7a adds nothing for it.

**Day-off places:** the station's grounds (about 30 tiles round the door, the porch and garden included), the road to the gate, and all of Humdrum. Time outdoors there on a day off counts fully. There's no separate town green yet: Humdrum's square does the job until stage three's invitations need one.

**Deadlines:** no job in the tables has a hard deadline (a test checks).

## Suggested answers taken

1. The usual day off defaults to Sunday; the favourite season to spring. Both are a click on the sign-in sheet.
2. Just the job shows no day off or favourite season on the sign-in sheet.
3. The journal opens on H, on the face, and from an eighth menu patch.
4. The way to play is switched from the journal page (the spec's "settings").
5. Mark's skies are drawn twice as wide as tall, so they're cut 64 × 32, not 48 × 32. The journal spread is 320 × 173 and the gate sign 72 × 38, for the same reason.
6. The packed lunch is a sandwich and an apple, made anywhere.
7. The meal buff is "well fed": walking costs a fifth less for three hours after a proper meal, Just the job only.
8. Heart's bright lift is a tip about a gift someone would love (it's real, and noted as known).
9. Fresh focus also follows a good night after a poor one.
10. Quotes: 26 public-domain lines by season, and four from the game's world (the Chief, Mom and Dad) once the town is open.

## Not yet (stages two and three)

Passing time and vignettes, sitting a while, meditation, exercise, swimming, books and lending, hobbies, the evening journal, the slow day and its warning, cooking with time, the handbook (stage two); kindness both ways, first names, missed plans, the Chief's and family letters, the pet's comfort, staff and visitor moments, memories of what helped, the seasonal check-in, the new yearly review and the first week (stage three). Heart stormy's shorter conversations wait for stage three's dialogue lines.

## Tests

`tests/test_full_life_7a.gd`, 31 tests: both ways to play, old saves, switching, the sign-in sheet, no digits in any line, one bad day moves the face one step at most, settling to fair, pleasures only lift, neglect pulls below fair, the face changes only on waking and at one, bright beats stormy, work time, fresh focus, sleep, meals and snacks, the packed lunch, missed meals, collapse, the day off (jobs, park, staff, the edge of home, waking in the park), festival weeks, the weekly page, quotes, two weeks without a repeated line, the check-in, no deadlines, the art. `python tools/run_tests.py --mode full` runs the whole suite with every new game in A full life.

## What to test

1. New game: on the sign-in sheet click the three new lines. Pick A full life and a day off a couple of days away.
2. Play a few days. Watch the face by the clock; press H (or click the face) to read How I'm doing.
3. On your day off: the clipboard's stamp, the sign at the gate, and try walking out into the park.
4. Skip meals and stay up late for a few days, then eat well and sleep at a regular time: the face and the check-in should follow, slowly.
5. On week two's Monday, read the weekly page and pick a different day off. Then switch to Just the job and check it plays as before.
