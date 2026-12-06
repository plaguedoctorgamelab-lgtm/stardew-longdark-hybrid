# Strange Ranger: First Days Spec

Workshopped with the designer on Dec 6, 2026, from the simulated reviews of build 0.10.23 (Round 1, Round 2 and the summary).

## Goal and scope

**Outside first, strange soon, stop anytime.** The simulated players loved the art, the writing, surveying and the strange nights, but most met a pile of indoor chores first. Seven of ten said the clipboard felt like a work inbox, and three of the four who stopped early stopped over time and distance. This spec rebuilds the first two days and how the game saves, so that the first session goes outdoors, ends on a hook, and can stop whenever the player needs it to.

**In scope**

- The first two days: a guided, one-at-a-time chain of jobs on day 1, meeting the mayor, the night-one vignette, and a surveying job on day 2.
- Naming the park, which also names the save file.
- A low cap on the clipboard for the first week.
- Save on quit, and collapse never rolling back progress.

**Out of scope**

- Job and favor reliability. The designer wants that tested properly before it is specified.
- Everything the summary left for Phase 8: sound, the look of the menus, stacked notices, W and E labels, empty item-bar slots, badge progress, job sorting, more furniture, repeating journal lines.
- Survival tuning, heart speed and distance. Distance stays a pillar.

**What this replaces.** Get the Station Shipshape, from the Jobs Spec, is retired as the first job. The Jobs Spec's first choice still happens, but later (see below). The Game Bible's "the player sleeps to end the day and save" gains save on quit.

## The first two days

Day 1 is always clear and the home area starts mapped, as now. The Chief's letter and the sign-in sheet stay. From there, day 1 is one connected morning of three jobs, then an errand to town, then a free evening.

### The day-1 chain

The three jobs **unlock one after another**. Only one is ever on the clipboard, and each pins itself when it arrives. Each job teaches **one new key** using the existing bindings, chosen by the lab, with a one-line prompt the first time the key is needed. The hand-holding is deliberate and generous.

| # | Job | What the player does | Teaches | Leaves behind |
| --- | --- | --- | --- | --- |
| 1 | **Firewood for the Station** | Take the axe from the station chest, follow a faint path to a downed tree, cut it up, carry the wood home and stack it in station storage | Following a pinned job, taking a tool, cutting, carrying | A woodpile in storage, and one good board set aside |
| 2 | **Put Up a Sign** | Carve the park's name into the board, then place the sign beside the station path | Making a thing, naming the park, placing | The park's name, on the sign and the save file |
| 3 | **Clear the Storm Mess** | Pick up storm branches and rake leaves around the station; the branches go into the same storage as kindling | Picking up and clearing | A tidy clearing and kindling by the woodpile |

**The downed tree** lies two to three minutes' walk from the station, just past the edge of the mapped home area, so the station drops out of sight and the player feels in the forest. A faint path leads straight to it, the job's map flag sits on it, and the fallen trunk is big and easy to see. Nobody can get lost on the way.

**The board** is a job item: it cannot be sold, dropped or given, and the item's text says why in plain words.

**Naming the park.** Carving the sign opens a naming card, as in Stardew when you name your farm. The Chief's letter sets it up: the old sign blew down years ago and nobody ever agreed on a name, so it's the ranger's call. The name then appears everywhere the park is named (signs, brochures, the gift shop map, the radio, townsfolk lines) and is the save file's name. It cannot be changed later. That's in keeping with Stardew, and it keeps the save list honest. The Open Questions entry "What is the park called?" is closed: the player names it.

**Clearing the storm mess** reuses the station's existing untidy outdoor spots (the branch, trash can and marker in the Jobs Spec) plus a little leaf litter.

**The indoor tidy jobs** (desk, shelf, boots) are reduced to one **noticed** job, "Desk's a mess", that the ranger jots down on first entering the station after the chain. Ignoring it costs nothing.

### Day 1 afternoon

When the storm mess is cleared, the Chief calls on the station radio and suggests walking down to the gate to meet the mayor before supper. That gives one job, **Meet the Mayor**, which leads to the existing gate meeting and the Who's Who. After it the clipboard is empty apart from any noticed job, and the evening belongs to the player.

### Night one

The first time the player sleeps, in any bed, cabin or bedroll, a **strange vignette** plays before the morning card. It's in the style of the pastime vignettes: a full-screen picture with one small moving touch. It's harmless, gentle and never explained, and it needs no choice or button beyond carrying on. The next morning there is a small trace of it in the world.

If night one ends in a collapse, the vignette plays the next time the player sleeps, so no one misses it.

What the vignette shows and what the trace is are **for the lab only**, in `docs/spoilers/first_night_SPOILERS.md`. The lab invents both within the Game Bible's rules (nothing sinister, magic never explained) and with the existing strange side in mind. Nothing about it goes in documents the designer reads.

### Day 2

The morning gives one job, **Survey the Gate Area, 1 of 3**: three survey spots close together near the gate, each flagged on the map. Each survey fills in its patch of the map, so by the third the player has learned surveying and seen the map grow. Surveying is the mechanic reviewers liked best, so it should feel like a reward rather than a lesson.

Finishing it brings the **Jobs Spec's first choice**, trimmed to fit the first-week cap below, so the player chooses where to go next out in the park and not from a list at the station.

## The clipboard in the first week

For the first seven days, the clipboard holds **no more than four open jobs**, not counting noticed jobs, which the ranger jots down for themselves.

- **Given jobs wait their turn.** A job that would be given while the clipboard is full is held back and arrives the next morning, or when a slot frees up, oldest first. Nothing is lost.
- **Jobs come from going out.** Apart from the chain, Meet the Mayor and the gate survey, new jobs in the first week come from noticing things, finishing jobs and the first choice, not from the morning letter.
- **Seasonal upkeep waits.** The spring upkeep job appears on day 3 at the earliest, not on day 1.
- **No deadlines, said plainly.** Every first-week job card says that it can wait. Abby and Dale both worried about this, and nothing on screen answered them.
- **The Jobs Spec rule "there is usually a choice"** starts after the first choice on day 2, not before.

From day 8 the cap lifts and jobs flow as the Jobs Spec describes.

## Saving

The designer chose to break from Stardew's sleep-only saving here (standing rule 1), so short evenings are safe.

- **Save on quit.** Quitting from the pause menu, or closing the window, saves the game exactly as it stands: where the ranger is, the time, the weather, what's in hand and in the pack, job and favor progress, and anything placed or cleared. Loading resumes at that moment, mid-trail at 9:40 pm included.
- **Resume gently.** A resumed game opens paused on a short card (the park's name, the day and time, the pinned job), and play starts on any key. Someone who stopped mid-walk gets a moment to remember where they were going.
- **Sleep still saves,** in the station bed, a cabin, a fire tower or a bedroll camp, as now.
- **Collapse never rolls back.** A collapse still costs the rest of the evening and the rescue fee (10% of the wallet, up to $250), and the ranger wakes at the nearer of the station and a repaired cabin as now. Everything done that day stays done: jobs ticked, things found, map surveyed, items picked up. The game saves on waking.
- **No manual save menu.** Save on quit does that job without giving players a save button to worry about.
- **One save per park.** Each park's save file is named after the park. Save on quit and sleep write to the same file, and the last one written wins.

The Game Bible's line "the player sleeps to end it and save" should read "the player sleeps to end it; the game saves on sleep and on quit". The lab updates it when this is built.

## Data and tuning

All numbers live in the tuning file, as usual. Starting values:

| Setting | Start value | Notes |
| --- | --- | --- |
| Walk from station to downed tree | 2–3 real minutes | Just past the mapped home area; the station out of sight |
| Cuts to finish the tree | 4 | Enough to feel like work, short enough for Dale |
| Firewood from the tree | 12, plus 1 board | Fits in the starting pack in one trip |
| Storm branches and leaf piles | 6 | Each branch gives 1 kindling |
| Survey spots on day 2 | 3 | Close together near the gate |
| First-week clipboard cap | 4 open jobs | Noticed jobs not counted |
| Days the cap lasts | 7 | Lifts on day 8 |
| Earliest spring upkeep job | Day 3 |  |
| Park name length | 3–24 characters | Letters, digits, spaces, apostrophes, hyphens; also the save file's name |
| Night-one vignette | First sleep | Timing details in the spoiler file |

## Build order

1. **Art request.** The lab writes it first, as a new tab in the Art Style Guide following the style block and the checklist: the downed tree and its cut stages, a stump, firewood and kindling in storage, the board item, the blank and carved sign, storm branches and leaf piles, and the axe if the current one doesn't suit. The night-one vignette picture is listed there only as a **sealed item**. Its prompt lives in the spoiler file. If the designer has to generate it in ChatGPT, the lab says so in its status email and the designer decides whether to look.
2. **Saving.** Save on quit, the resume card, and collapse without rollback. This stands alone and helps the short-session players straight away.
3. **The day-1 chain.** The three jobs, the guided path and map flag, the board, the naming card, and the park name used everywhere it appears and as the save file's name (the lab makes the name safe for a file name behind the scenes). Retire Get the Station Shipshape, and turn the indoor tidy jobs into the one noticed job.
4. **The afternoon and the cap.** The Chief's radio call, Meet the Mayor, and the first-week clipboard cap with held-back jobs.
5. **Night one.** The vignette, the morning trace, and the spoiler file `docs/spoilers/first_night_SPOILERS.md`, which the lab writes before building it.
6. **Day 2.** Survey the Gate Area, and the first choice trimmed to the cap.
7. **Documents.** Update the Game Bible's saving line, close "What is the park called?" in Open Questions, and note in the Jobs Spec that this spec replaces its first job.

## Automated tests

- A new game offers exactly one job, Firewood for the Station, pinned, with its map flag on the downed tree.
- Each chain job appears only when the one before is finished, and the clipboard never holds more than one of them.
- The downed tree is reachable on foot from the station bed along the faint path within the tuned walk time.
- Cutting the tree gives the tuned firewood and exactly one board; the board cannot be sold, dropped or given, and says why.
- The naming card rejects names outside the tuned length and characters. A valid name appears on the sign, on the save file, and in a sample of park-name text (a brochure, a radio line, a townsperson line).
- Clearing the storm mess puts kindling in station storage and finishes the job; Meet the Mayor arrives after it.
- The first sleep plays the vignette once; a collapse on night one moves it to the next sleep; it never plays twice in one save.
- Survey the Gate Area counts each of the three spots once, in any order, and its finishing card brings the first choice.
- During days 1–7, given jobs beyond four open are held back and arrive later, oldest first; on day 8 the cap lifts.
- Quitting mid-walk and loading restores position, time, weather, pack, held item and job progress exactly; closing the window does the same.
- A resumed game opens paused on the resume card.
- After a collapse, everything done that day is still done, the fee is taken once, and the game has saved.
- Sleeping still saves, in every kind of bed.

## Play checklist

For the designer, and ideally for two or three people who have never seen the game (one Dale, one Ruth):

- [ ] Within the first ten minutes I'm out in the forest, not tidying a desk.
- [ ] I always know the one thing to do next, and I never feel lost on the way to the tree.
- [ ] Each new key comes one at a time, when I need it.
- [ ] Naming the park feels like mine, and I like seeing the name around the park.
- [ ] By the end of day 1 the clipboard feels like a short note, not an inbox.
- [ ] The night-one vignette makes me curious, not uneasy, and I want to play day 2.
- [ ] Surveying the gate area feels like a reward, and I want to survey more.
- [ ] When I quit in the middle of the evening, I come back exactly where I was and know what I was doing.
- [ ] A collapse costs me the evening but nothing I'd done.
- [ ] The first week never shows more than a handful of jobs, and none of them feels urgent.
