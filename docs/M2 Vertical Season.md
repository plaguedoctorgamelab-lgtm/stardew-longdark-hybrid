# M2: Vertical Season (proposal)

The lab's proposal, 22 Dec 2026, for Mark's review. On 22 Dec Mark closed M1: "Mark M1 done, and let's plan M2." **Nothing here is decided until he says so**, and nothing is built from it before then.

## The goal

One season at final quality, in a slice of the park and the town, with three or four townsfolk fully done. It is the proof that the game is fun before the other three seasons get the same care (`docs/Strategic workflow for Strange Ranger.md`).

- **Pillars:** all five. The slice has to show a day of your own choosing, a trip worth planning, neighbors, a soft landing and something odd in the woods.
- **Finish, don't add.** M2 makes what exists feel finished. New systems, areas and townsfolk wait.

## The slice (suggested)

| | Suggested | Why |
|---|---|---|
| Season | **Spring, year one**, all 28 days | Everyone's first season, and the one Mark's friends are starting now |
| Park | The station and its surroundings, Lantern Meadows, and the trail and sites a first spring reaches | Where a first spring is spent. Hollowpine and the far bank come later |
| Town | The streets, the café, the outfitters and the gift shop | The first places a new ranger needs |
| Townsfolk | **Wren, Marge, Bev and Sol** | Three keep those shops. Bev's and Sol's birthdays fall in spring, and Wren and Sol can be romanced |
| Festival | Lantern Night, spring 20 | Spring's one festival |

"Fully done" for a townsperson: enough to say that a spring of daily visits doesn't feel repeated, their spring friendship scenes and favors play cleanly, their pictures are final, and Mark signs them off.

## When M2 is done (suggested gate)

1. Spring plays from day 1 to day 28 with no blocker, by Mark and by at least two friends.
2. Friends say they wanted "one more day". The lab writes three short questions for them: did you want one more day, did anything feel like a chore, did you know what to do tomorrow?
3. The four townsfolk are signed off by Mark.
4. The slice's art, sound and music are final: no placeholder, and none of the old jarring tracks (#185).
5. A campground built in year one brings its creature in year one (#196, Mark's must-fix).
6. O6 is built: one screen stack, one input path, and coins (D7, D13).

## The pieces, in the suggested order

Each piece is specced and estimated before it starts, as in M1: the lab stops and asks at half again over the estimate or past a week. Each ends with a check build.

| # | Piece | What is in it |
|---|---|---|
| 1 | First fixes | #196, the campground's creature. #198, what the scenic outlook shows on the map (reported 19 Dec, still to be looked at). Anything that blocks a friend's long game |
| 2 | O6 Screens and coins | D7 and D13, with #183 (money hard to read). It comes early because every later piece shows something on a screen |
| 3 | The four townsfolk | Their spring talk, scenes, favors and pictures, to "fully done". Words follow the Town Talk Spec |
| 4 | The park in spring | The slice's look and life: what is left of Graphics Polish, repeating journal lines (#184), and the pace of a first spring |
| 5 | One game, not two | #189, the park and the town feel like two games. The lab writes a short proposal for Mark first |
| 6 | Magical firsts, sound and music | #193, a short scene before each big magical first in the slice. #185, the old tracks out. Final sound |
| 7 | The friends' spring | A build for friends, their answers, one round of fixes, then Mark's sign-off |

## Moved here from M1 (Mark, 22 Dec)

"Move the four file splits and the numbers list into M2, done as each area gets touched." So there is no separate plan or piece for them:

- **Four files over 1,500 lines** (22 Dec): `scripts/park/park.gd` 2,819, `scripts/game/jobs.gd` 2,608, `scripts/town/talking.gd` 2,170, `scripts/game/main.gd` 1,561. A piece that changes one of them splits what it touches. `main.gd` goes with O6, `talking.gd` with the townsfolk, `park.gd` with the park in spring; `jobs.gd` goes with whichever piece changes it first.
- **Numbers in code** (634 on 22 Dec): each piece moves the numbers in the code it touches into tuning. The scan already stops the count going up. What is left at the end is the short list Mark approves.

## Saves

Friends may hold long games from 0.11.57 on (Mark, 22 Dec). Every M2 build must open them. A change to what is saved needs a numbered upgrade step and a sample save (D5).

## Suggested to stay out of M2

- The Northern Line (Area 3) and Region Development's later stages. `docs/M1 Foundation.md` says to look at them again when M2 is planned: suggested for M3.
- #188, what comes after dating (beyond v1), and #187, the postcard board.
- #192, a tool belt. It is a new system; suggested for M3.
- Hester and Books, and Moose & Beaver: frozen until after M2 (Mark, 18 Dec).

## Questions for Mark

1. **Is spring the season?** *Suggested:* yes.
2. **Are Wren, Marge, Bev and Sol the four?** *Suggested:* yes. Swap in anyone you'd rather see finished first.
3. **Is the gate above right?** *Suggested:* yes, all six lines.
4. **Is the order right, with the first fixes and O6 before the townsfolk?** *Suggested:* yes.
5. **Do the Northern Line, Region Development's later stages and the tool belt wait for M3?** *Suggested:* yes.
6. **May other new features come in while M2 runs?** *Suggested:* only when you ask, and something of the same size comes out.
