# One Game, Not Two (M2 piece 6)

**Waiting for Mark's approval.** Written 23 Dec 2026, checked on 0.11.66.

- **Pillars:** Neighbors, not errands; Weird, cozy and unexplained.
- **Milestone:** M2 Vertical Season, piece 6, with tracker #189 (the park and the town feel like two games) and #185 (remove the old jarring music tracks).
- **Goal:** you walk through the gate and it's the same world: the same grass, the same sky, the same sounds underfoot. And spring sounds finished.
- **Estimate:** **4 lab days in two parts, each with its own check build.** 6a, the look and the gate: 2 days (the lab stops and asks at 3). 6b, sound: 2 days (stops and asks at 3).

## How it is today

The lab photographed both sides of the gate at the same moments, by day and night. Left to right: the park, the town today, and a mock-up of the town on the park's grass.

![The park, the town today, and the town on the park's grass](art/one_game/grass.png)

| | The park | The town |
|---|---|---|
| **Grass** | Cool green (97, 187, 97) | Lime (148, 196, 20). About 75 of the town's pictures carry it: the grass, the edges of every street and bed, the tufts |
| **Trees** | Maples are green in spring since 0.11.66 | Its four maples are red and gold all year |
| **Arriving** | Each region's wooden sign fades in with its name | A line of text |
| **Map** | The park's map doesn't show where Humdrum is | Its own plan, and no way to look at the park's map |
| **The pet** | Walks with you | Stays behind, with no word about it |
| **Music** | A piece for each region by day | Its own piece by day |
| **Sound** | None | None |

Night light, shadows, weather and the panels on screen already match.

**There are no sound effects anywhere in the game.** No footsteps, no axe, no door, no rain.

**The old tracks.** Three of the nine pieces date from 22 November, before Music Request 1.

| Piece | Where it plays |
|---|---|
| Ranger Station Morning | The title screen, and inside every building, park and town |
| Snowbound Ridge | Every night, and all winter |
| Trail Through the Pines | Never: every place outdoors now has its region's piece |

So the two you still hear are Ranger Station Morning and Snowbound Ridge, and the lab takes those to be the jarring ones (question 2).

## Part 6a: the look and the gate

| Piece | What changes | Estimate |
|---|---|---|
| g1 One grass | The town's lime becomes the park's green, in every picture that carries it, by a script that keeps the shading. Mark's drawings stay as they are otherwise, and the originals are kept. The town's trees take their season from the same table as the park's | 0.75 |
| g2 One arrival | Walking into Humdrum brings up the same wooden sign as a region, with the town's name | 0.25 |
| g3 One map | Humdrum is marked at the gate on the park's map. In town, a key switches between the town's plan and the park's map | 0.5 |
| g4 The pet comes too | A pet that is walking with you follows you through the gate and along the streets, and waits outside shop doors | 0.25 |
| b1 Check build | Read-only review, full run | 0.25 |

**What Mark will feel:** walking out of the gate and not noticing where the park stopped.

## Part 6b: sound

| Piece | What changes | Estimate |
|---|---|---|
| m1 The old tracks out (#185) | The two old pieces stop playing in spring, summer and autumn. Each piece gets its own loudness number, so none jumps out at the gate | 0.25 |
| s1 Sounds | A table says which sound plays for what, as the music's does. Options gets a Sound setting beside Music. A sound with no file yet is simply silent, so files can come in any order | 0.75 |
| s2 Ambience | One quiet layer under the music, by place, time and weather. It is the same in the park and the town, apart from the forest or the street behind it | 0.5 |
| b2 Check build | Read-only review, full run | 0.5 |

### What to make

The lab can't hear, so it can't judge a sound. Mark makes or picks them, from prompts the lab writes, and his ear decides.

| | How many | Which |
|---|---|---|
| **Music** | 3 | Night in the park, Inside a cabin or fire tower, and Festival day. Their prompts are already in `docs/audio/music_request_01.md` (7, 11 and 12) |
| **Ambience** | 6 | Birds by day, crickets by night, rain, wind, running water, a street's murmur |
| **Your hands** | 9 | Footsteps on grass, trail, cobbles and boards; axe, shovel, hammer, picking something up, a splash |
| **Doors and paper** | 5 | A door, the park gate, a page or menu opening, coins, a job finished |

The title screen plays Across the Wildflowers, the Lantern Meadows piece, unless Mark would like a new one.

**What Mark will feel:** the first time his boots go from trail to cobbles.

## Systems it touches

| System (see `docs/SYSTEM_MAP.md`) | Change |
|---|---|
| Town | Trees by season. The town's pictures are recoloured |
| World view, art table | The rule for green trees is shared with the town |
| Regions and the region sign | The sign can name the town |
| Map screen | Humdrum's mark, and the switch in town. The screen only draws (D7) |
| Pet | Follows into town |
| Music (system 9) | Becomes "Music and sound". One new file, `scripts/audio/sounds.gd`, in the same system: the music player crossfades one piece at a time, and sounds overlap |
| `main.gd` (1,539 lines) | Choosing the music moves out of it into the music system, so this piece makes it smaller. The rest of its split stays with piece 7 |

Loudness, reach and timing go to tuning, and words to the text table (D6). Sounds follow the signals the game already sends (a step, a tool landing, a move, a job done), and no system plays one itself (D2). The Sound setting is kept with the other settings, so the save doesn't change (D5). The pet's place in town is worked out, not saved.

## Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given any of the town's pictures, then none has the lime grass in it, and its grass is the park's green | a new `test_one_game.gd` |
| 2 | Given spring or summer, then no maple in the park or the town is red; given autumn, then they are | `test_one_game.gd` |
| 3 | Given the ranger walks through the gate, then the town's sign shows, and not again within the time a region's sign waits | `test_one_game.gd` |
| 4 | Given the town road is open, when the park's map opens, then Humdrum is marked at the gate; given the ranger is in town, then the key switches maps and back | `test_map.gd` |
| 5 | Given a pet walking along, when the ranger goes through the gate either way, then it is beside them; given a shop, then it waits at the door | `test_one_game.gd` |
| 6 | Given spring, summer or autumn, at any hour and place, then none of the three old pieces plays | `test_audio_and_art16.gd` |
| 7 | Given each row of the sounds table, then its moment plays it; given its file is missing, then nothing plays and nothing breaks | a new `test_sounds.gd` |
| 8 | Given the ranger steps on grass, trail, cobbles or boards, in the park or the town, then the footstep is that ground's | `test_sounds.gd` |
| 9 | Given Sound is off, then no sound or ambience plays, and Music is not changed | `test_sounds.gd` |
| 10 | Every sample save opens, and year one plays through with 0 problems both ways | the full run |
| 11 | Mark plays each part's check build, and listens to every sound once | Mark |

## Out of scope

- Redrawing the town. Its buildings, people and streets stay as Mark drew them.
- New things to do in town or in the park. M2 finishes what is there.
- Joining the two maps into one. You still go through the gate, with the short fade.
- The rest of Music Request 1: aurora, spring and autumn pieces. They can come any time.
- Winter's piece. Winter is outside M2's spring, so Snowbound Ridge stays there until a new one comes (question 2).
- Voices for the townsfolk.

## Questions, with suggested answers

1. **Whose grass?** Suggested: the town takes the park's green, as in the right-hand picture. The park is far bigger, and its trees and jobs are drawn to match it. The other way round would mean recolouring the whole park.
2. **The old tracks.** Are Ranger Station Morning and Snowbound Ridge the jarring ones? Suggested: yes, both out, with Snowbound Ridge kept for winter only until M2 is done.
3. **Who makes the sounds?** Suggested: you, with the tool you used for the music, from a Sound Request the lab writes the day you approve this. That is 20 short sounds and 3 pieces of music.
4. **Should the pet come to town?** Suggested: yes. It is the one small new thing here, and it says "same world" better than anything else.
5. **May part 6a start** before you've signed off the townsfolk and the regions? Suggested: yes. It changes neither.
