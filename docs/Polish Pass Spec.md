# Polish Pass (M2)

**Approved by Mark, 24 Dec 2026**, with the suggested answers to all six questions, built after the screen stack. Written 24 Dec 2026 from Mark's play notes of the same day, checked on 0.11.69.

- **Pillars:** A day of your own choosing; A soft landing; Weird, cozy and unexplained.
- **Milestone:** M2 Vertical Season, one piece, before the friends' spring.
- **Goal:** a friend's first week has no rough edges. They know it's their first day, the park welcomes them, nothing nags, and nothing happens without warning.
- **Estimate:** **4.5 lab days**, one check build. The lab stops and asks at 6.75.

## What the lab found, and what changes

| # | Mark's note | Today | What changes | Days |
|---|---|---|---|---|
| 1 | First day | Nothing says it's your first day. The Chief's welcome waits on the note board, so it's easy to miss, and it never says you're trusted | The game opens on the Chief's voice on the station radio: your first day, the job is yours, we trust you. The first job starts from it. The Chief comes back at the end of the day with one line about what you did | 0.5 |
| 2 | The park gate | A garden gate, 27 pixels wide. The station is about 160 | A wide timber arch over the road with the park's name on it, once you've carved it. Walking in from town for the first time, the view stops on the arch for a moment. Art Request 48 | 0.5 |
| 3 | Too many rocks | The loose stones you gather may lie anywhere within 3 tiles of rock. One screen in Lantern Meadows has 71 places for them. At the outlook about 20 show at once | About a fifth as many, and none on a trail. The big gray boulders stay. Old games get it too | 0.25 |
| 4 | Messages | See "Messages" below | One set of rules, and every message checked against it | 0.5 |
| 5 | Letters from home | They can be read again in the Log, under Letters, but only after you've read them on the station's note board, and nothing says so. The letter in the chest can't be read at all | Press C on the letter to read it. In the Log, letters from home have their own heading, and the first one tells you where they're kept | 0.25 |
| 6 | Ringing the stones | One wrong note silences all five and you start again. Every press shows two sentences, even after the tune is found | A right note stays rung. A wrong one only sounds wrong. After the tune is found, one press plays the whole chord, once a night | 0.25 |
| 7 | Wood by the stove | The stove only takes firewood from your backpack | The stove takes wood from the backpack, then the wood box, then the chest. Cooking and building at the station already work this way | 0.25 |
| 8 | Overnight | You press Y and it's morning | The room darkens, a night picture fades in for that night's weather and moon, crickets or rain play, then dawn comes up. About 4 seconds, and any key skips it. Passing out has its own, shorter one | 0.5 |
| 9 | Passing out | The only sign is the word "Exhausted", at the last 7% of energy, or "Chilled", at the last 25% of warmth. Nothing warns you about the time | Two warnings for each, below | 0.5 |
| 10 | Trail travel | It follows your rule. But Lantern Meadows alone has 9 sites, so with everything open the list has 9 or more places | The same places, shorter to look at: the station, then the 4 nearest, then "more" for the rest | 0.25 |
| 11 | Trash at the gate (your report #204) | A custodian only cleans bathrooms and empties cans. Picking up litter is the trail crew's job, and nothing makes that clear. Your second custodian had started that morning, with nothing assigned | A custodian also picks up the litter around what they look after, and one with nothing assigned takes the nearest things on their own | 0.25 |
| | Check build | | Read-only review, full run | 0.5 |

### Rocks: the outlook today, and with a fifth as many

![The outlook today, and with a fifth as many loose stones](art/polish/rocks.png)

### Warnings before passing out

| | First warning | Last warning |
|---|---|---|
| Energy | At a quarter: "You're getting tired. Something to eat would help, or a bed." The ranger yawns | At a tenth: "You can hardly keep your eyes open." The bar flashes |
| Warmth | At 40%: "The cold's getting in. Find a fire, or go inside." The ranger shivers | At 15%: "You can't feel your fingers." The bar flashes |
| The hour | At midnight: "It's midnight. You'll need to be in bed by 2:00 am." | At 1:00 am: "One more hour. Head for the nearest bed." |

Each is said once, and again only after you've recovered. When you pass out does not change.

### Messages

The rules: say what happened first, then what to do. One short sentence each. Keys are written the same way everywhere: "Press X to...". Counts always read "2 of 5". No brackets.

| Today | Proposed |
|---|---|
| Your pinned job is at the top right (J opens the clipboard). The axe is in the station chest: X opens it. *(It's at the top left.)* | Your job is pinned at the top left. Get the axe from the station chest. |
| You eat the soup. (+40 energy, +20 warmth) | You eat the soup. +40 energy, +20 warmth. |
| You work on the roof (2/4). | You work on the roof. 2 of 4. |
| You put up a trail marker. (The hammer takes it down again.) | You put up a trail marker. The hammer takes it down. |
| This wants the hammer. Have it in your pack and press X. | You need the hammer. |
| You'll need 3 planks for that. | You need 3 planks. |
| Repair takes 4 nails. You're short 2 nails. | You need 2 more nails. |
| Go to sleep for the night? (Y / N) | Go to sleep for the night? Press Y or N. |

Only the game's own messages change. What people say, the letters and the journal stay as they are.

## Systems used

From `docs/SYSTEM_MAP.md`; no new system.

- First day: `first_days.gd`. Gate: `world_view.gd`, `town_visit.gd`.
- Rocks: the forage table. No save change: which stones show is worked out, not kept.
- Letters: `people.gd`, the Log. Stones: `regions.gd`. Wood: `hands.gd`, using the crafting reach.
- Overnight: `rest.gd` and one new picture screen. It is a screen like the first night's, which plays once and is about something else, so it can't hold it.
- Custodians: `park_office.gd`. Warnings: `needs.gd`, `clock.gd`. Travel: the map screen.
- Every number goes in tuning and every word in the text table. If a save has to remember which warnings were given, that gets a numbered step and a sample save (D5).

## Done when

| # | Given, when, then | Shown by |
|---|---|---|
| 1 | Given a new game, when it begins, then the Chief speaks before anything else and says it's your first day | `test_first_days.gd` |
| 2 | Given a named park, when the ranger is at the gate, then the arch has its name; before that it is blank | a new `test_polish.gd`, screenshot |
| 3 | Given any screen in Lantern Meadows, then at most 12 loose stones show and none is on a trail; and every early job that asks for stones can still be done | `test_polish.gd`, year one |
| 4 | Given every message in the table, then none has brackets, "n/n" counts or a key written another way | `check_data.py` |
| 5 | Given a letter from home, when C is pressed on it, then it opens, and it is in the Log from then on | `test_polish.gd` |
| 6 | Given a wrong stone, then the right ones stay rung; given the tune found, then one press plays it and a second that night doesn't | `test_regions.gd` |
| 7 | Given wood only in the wood box, when X is pressed at the stove, then it lights and the box has one less | `test_needs.gd` |
| 8 | Given a night's sleep, then the night picture shows for that weather and any key ends it | `test_polish.gd`, screenshot |
| 9 | Given energy, warmth or the hour running out, then both warnings come before passing out, once each | `test_needs.gd` |
| 10 | Given every site open, then travel shows the station, 4 places and "more", and "more" shows the rest | `test_regions.gd` |
| 11 | Given a custodian who looks after the gate's bathroom, when the morning comes, then the litter around it is gone; a custodian with nothing assigned has taken something on | `test_polish.gd` |
| 12 | Every sample save opens, and year one plays through with 0 problems both ways | the full run |
| 13 | Mark plays the check build | Mark |

## Out of scope

More than one save on the title screen (Ideas queue). New words for townsfolk. Any region past Lantern Meadows.

## Questions

1. **When?** Suggested: after piece 7 (one screen stack), just before the friends' spring. The night picture then goes straight into the new menu code, and you have time to draw.
2. **The Chief's words.** Suggested: "Morning, Ranger. Chief here. First day on the job. The station's yours, the trails are yours, and we trust you with them. We don't say that to everyone. Start with the wood box."
3. **The gate.** Suggested: the arch, the carved name, and the short stop as you first walk in. No fanfare.
4. **Rocks.** Suggested: about a fifth as many, as in the picture.
5. **Messages.** Suggested: the rules and examples above.
6. **Trail travel.** Suggested: the 4 nearest places and "more".
