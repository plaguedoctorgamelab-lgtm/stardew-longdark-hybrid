# M2: Vertical Season

**Approved by Mark, 22 Dec 2026**, with the suggested answers to all six questions and one change to the order: "move the magical-first scenes (#193) up to piece 2, before O6, so there's something fun early. If O6 really has to come first for technical reasons, tell me why. Start the first fixes." It does not have to: a full-screen scene player already exists (`scripts/ui/vignette_screen.gd`).

## The goal

One season at final quality, in a slice of the park and the town, with three or four townsfolk fully done. It is the proof that the game is fun before the other three seasons get the same care (`docs/Strategic workflow for Strange Ranger.md`).

- **Pillars:** all five. The slice has to show a day of your own choosing, a trip worth planning, neighbors, a soft landing and something odd in the woods.
- **Finish, don't add.** M2 makes what exists feel finished. New systems, areas and townsfolk wait.

## The slice

| | Decided | Why |
|---|---|---|
| Season | **Spring, year one**, all 28 days | Everyone's first season, and the one Mark's friends are starting now |
| Park | The station and its surroundings, Lantern Meadows, and the trail and sites a first spring reaches | Where a first spring is spent. Hollowpine and the far bank come later |
| Town | The streets, the café, the outfitters and the gift shop | The first places a new ranger needs |
| Townsfolk | **Wren, Marge, Bev and Sol** | Three keep those shops. Bev's and Sol's birthdays fall in spring, and Wren and Sol can be romanced |
| Festival | Lantern Night, spring 20 | Spring's one festival |

"Fully done" for a townsperson: enough to say that a spring of daily visits doesn't feel repeated, their spring friendship scenes and favors play cleanly, their pictures are final, and Mark signs them off.

## When M2 is done

1. Spring plays from day 1 to day 28 with no blocker, by Mark and by at least two friends.
2. Friends say they wanted "one more day". The lab writes three short questions for them: did you want one more day, did anything feel like a chore, did you know what to do tomorrow?
3. The four townsfolk are signed off by Mark.
4. The slice's art, sound and music are final: no placeholder, and none of the old jarring tracks (#185).
5. A campground built in year one brings its creature in year one (#196, Mark's must-fix).
6. O6 is built: coins (D13, done in 0.11.60), one screen stack and one input path (D7).
7. **Certified Cozy** (added by Mark, 24 Dec): at spring's end Mark and at least two friends each fill in the cozy sheet, and the sheets average 8 or more out of 10 with none below 6 (Mark, 25 Dec). Friends get the one-page version, `docs/playtest/friends_cozy_sheet.pdf`, which has the three questions of point 2 on it.

## The pieces, in order

Each piece is specced and estimated before it starts, as in M1: the lab stops and asks at half again over the estimate or past a week. Each ends with a check build.

| # | Piece | What is in it |
|---|---|---|
| 1 | First fixes | #196, the campground's creature. #198, what the scenic outlook shows on the map (reported 19 Dec, still to be looked at). Anything that blocks a friend's long game |
| 2 | Magical firsts | #193, a short scene before each big magical first in the slice |
| 3 | O6a Coins you can read | D13, with #183 (money hard to read), and reward tiles on the clipboard whose words run past the edge. O6b is piece 7 |
| 4 | The four townsfolk | Their spring talk, scenes, favors and pictures, to "fully done". Words follow the Town Talk Spec |
| 5 | The park in spring | `docs/Park in Spring Spec.md`, with Mark's region rules, approved 23 Dec. Part 5a built in 0.11.64. The slice's look and life: what is left of Graphics Polish, repeating journal lines (#184), and the pace of a first spring |
| 6 | One game, not two; sound | #189, the park and the town feel like two games: the lab writes a short proposal for Mark first. #185, the old tracks out, and final sound |
| 7 | O6b One screen stack | D7: one owner for which screen is open, one input path. Back in M2 as the piece just before the friends' spring (Mark, 23 Dec) |
| 8 | The polish pass | Mark's play notes of 24 Dec: the first day, the gate, rocks, messages, letters, the stones, wood, the night, warnings, travel. `docs/Polish Pass Spec.md`, approved 24 Dec |
| 9 | The friends' spring | `docs/Friends' Spring Spec.md`, approved 25 Dec. A build for friends, their answers, one round of fixes, then Mark's sign-off |

## Moved here from M1 (Mark, 22 Dec)

"Move the four file splits and the numbers list into M2, done as each area gets touched." So there is no separate plan or piece for them:

- **Four files over 1,500 lines** (22 Dec): `scripts/park/park.gd` 2,819 (split in 0.11.65: three files, each under 1,500), `scripts/game/jobs.gd` 2,482 (what a job gives split out in 0.11.64), `scripts/town/talking.gd` 2,170, `scripts/game/main.gd` 1,561. A piece that changes one of them splits what it touches. `main.gd` goes with O6b, `talking.gd` with the townsfolk, `park.gd` with the park in spring; `jobs.gd` goes with whichever piece changes it first.
- **Numbers in code** (634 on 22 Dec): each piece moves the numbers in the code it touches into tuning. The scan already stops the count going up. What is left at the end is the short list Mark approves.

## Saves

Friends may hold long games from 0.11.57 on (Mark, 22 Dec). Every M2 build must open them. A change to what is saved needs a numbered upgrade step and a sample save (D5).

## Out of M2

- The Northern Line (Area 3) and Region Development's later stages. They wait for M3.
- #188, what comes after dating (beyond v1), and #187, the postcard board.
- #192, a tool belt. It is a new system; it waits for M3.
- Hester and Books, and Moose & Beaver: frozen until after M2 (Mark, 18 Dec).

## New features while M2 runs

Only when Mark asks, and something of the same size comes out (Mark, 22 Dec).
