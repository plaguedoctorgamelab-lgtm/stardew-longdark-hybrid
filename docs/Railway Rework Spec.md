# The Railway Rework

**Approved by Mark on 28 December 2026, both questions as suggested. Built in 0.11.93.** Written 28 December 2026, checked against 0.11.92.

- **Pillar:** A big park you open by exploring it.
- **Milestone:** M3 Feature Complete, as an added piece. It comes from play: tracker #232.
- **Goal:** a railway that looks like one, and a railcar that moves like one.
- **Estimate:** 3.5 lab days. The lab stops and asks at 5.25.
- **Art:** `docs/art/art_request_51_railway.md`. Stand-ins are used until it comes.

**The moment that proves it:** you lean on the handle, the car gathers speed, and it follows a long curve through the pines without you steering.

## How it is today

| | Today |
|---|---|
| The track | One tile tall, and flat. It has no curve |
| Bends | The rails stop and start again one tile up or down. That happens about 10 times west of the river and 86 times east of it |
| The gravel | Rows of the same square, so the edges show as a grid |
| The railcar's path | It can go anywhere on the gravel, in any direction, so it slides diagonally and drives beside the rails |
| Its picture | One still picture, the same in both directions |

## What changes

**The track is two tiles tall.** That leaves room for two clear rails with sleepers between them. The gravel becomes one tile each side, with a proper edge.

**The line is straight, with a few long curves.**

- **West of the river:** dead level, all 840 tiles. The line now wanders by up to six tiles, and that goes.
- **East of the river:** level stretches joined by curves. One curve moves the line four tiles up or down over eight tiles. The line has to climb about 50 tiles and come down about 36, so that is about 22 curves.
- **Only one curve is drawn.** Flipped, it goes the other way.

**The railcar is held to the rails.**

- Left and right drive it. Up and down do nothing, and curves steer themselves.
- It takes about a second to reach full speed, and rolls to a stop when you let go.
- Its top speed stays as it is.
- It stops at a closed gate or anything on the line, and still says why.
- You get on and off as you do now, beside the car.

**It moves.** The handle pumps and the wheels turn while it rolls, and it faces the way it's going. It tips a little on a curve.

**Your October night** uses the same line, so the train follows the curves instead of stepping. Its pictures stay as they are.

## What has to move with it

- The gate between the Hollowpine Woods and the Northern Line, and the trails that meet the line, are joined to it again where the rails have moved.
- The places beside the line stay where they are.
- The bridge over the river stays the same width. The rails take two of its three tiles, and you can still walk across.

## Long games

Every game from 0.11.57 on must still open. A railcar already built is set on the nearest rails. A ranger, camp or sign on ground the rails now use is moved to the nearest clear ground beside the line, so nothing is lost. If that changes what is saved, it gets a numbered step and a sample save (D5).

## The pieces of work

| # | Piece | What it is | Lab days |
|---|---|---|---|
| r1 | The line | The new route, the two-tile track with its curves, the gravel, and the trails and gate joined up. The park map baked again | 1.5 |
| r2 | The ride | Held to the rails, speeding up and rolling to a stop, older games moved across | 1 |
| r3 | The look | Pumping, wheels, facing, tipping on curves; the October night on the new line | 0.5 |
| r4 | Check build | The test player, a read-only review, the full run | 0.5 |
| | **Total** | | **3.5** |

## Systems used

No new system.

| System | What changes |
|---|---|
| World bake | The route and the ground under it. It writes down the line's middle, so nothing else has to work it out |
| World view | Draws the track and curves from that line |
| Vehicles | Keeps the railcar on the line, and its speed |
| Regions | The gate, and the October night, which reads the same line |
| Saves | Older railcars and anything on the new rails |

Numbers go to tuning and words to the text table (D6).

## Done when

New tests go in `test_railway.gd`.

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given the whole line, then the rails never break: each piece meets the next, on both sides of the river | the bake check, `test_railway.gd` |
| 2 | Given you ride the railcar, when you press any direction, then it is never off the middle of the rails | `test_railway.gd` |
| 3 | Given it stands still, when you press left or right, then it gathers speed, and when you let go it rolls to a stop | the same |
| 4 | Given a closed gate or a block on the line, then it stops before it and says why | the same |
| 5 | Given every gate open and the line clear, then it can be driven from one end to the other | the same |
| 6 | Given any place beside the line, then it can still be reached on foot and joined to the trails | the site sweep |
| 7 | Given a game from 0.11.57 on, when it opens, then its railcar is on the rails, and nothing it had is lost or stuck | sample saves |
| 8 | Given the October night, then the train follows the rails, curves included | `test_northern_line.gd` |
| 9 | It looks and moves like a railway | Mark |

## Out of scope

- Passengers, a timetable, or more cars.
- Fast travel by rail.
- New jobs on the line.
- Friends' games. They stay on their own build, 0.11.78.2.

## Questions, with suggested answers

1. **Level west of the river, with long curves to the east.** *Suggested: yes.*
2. **The railcar speeds up and rolls to a stop,** over about a second. *Suggested: yes. If it feels slow to you, it's one number.*
