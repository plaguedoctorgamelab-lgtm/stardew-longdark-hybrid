# Sound Request 1: the game's first sounds (23 Dec 2026)

**For:** Mark. **What:** prompts for 20 short sounds and 3 pieces of music. **When they go in:** part 6b of `docs/One Game Spec.md`. Send them in any order, a few at a time. A sound that hasn't come yet is simply silent.

Your ear decides: the lab can't hear them. If one sounds wrong in the game, say so and send another take.

## Rules for every sound

- **Real, soft and close**, like a quiet recording in the woods. Not cartoonish, not 8-bit bleeps.
- **No music, no voices, no echo.**
- **No silence at the start.** A late sound feels broken, most of all a footstep.
- **File:** wav or ogg if the tool offers it, mp3 if not. Name it as below.
- **Loudness doesn't matter.** The lab evens them out with a number for each.
- **Takes:** where it says takes, add `_1`, `_2`, `_3` to the name. The game mixes them, so the same step never plays twice running.

## Do these first

The four footsteps and the birds. They change the game the most.

## Ambience (6): plays quietly under the music

Each is **20 to 30 seconds and loops**: tick "loop" if the tool has it. Nothing in it should stand out, or you'll hear it come round again.

| File | Prompt |
|---|---|
| `amb_birds_day` | Quiet spring forest by day, a few small songbirds far and near, light leaves, no wind gusts, no water, seamless loop |
| `amb_crickets_night` | Quiet summer night at the edge of a wood, soft steady crickets, very faint breeze, no owls, no frogs, seamless loop |
| `amb_rain` | Steady gentle rain on leaves and grass, no thunder, no wind, seamless loop |
| `amb_wind` | Soft low wind through tall pine trees, slow swells, no whistling, seamless loop |
| `amb_stream` | Small shallow stream running over stones, close by, gentle and even, no birds, seamless loop |
| `amb_street` | Quiet small-town street by day, very soft and distant, a far-off door, faint shuffling, no words, no cars, seamless loop |

## Your hands (9): short, under a second unless it says so

| File | Takes | Prompt |
|---|---|---|
| `step_grass` | 3 | One single soft footstep of a boot on short grass, close, dry |
| `step_trail` | 3 | One single footstep of a boot on a packed dirt trail with a little grit, close, dry |
| `step_cobbles` | 3 | One single footstep of a boot on cobblestones, light heel tap, close, outdoors, no echo |
| `step_boards` | 3 | One single footstep of a boot on wooden floorboards, warm and hollow, close |
| `hit_axe` | 2 | One single axe chop into a wooden log, solid and woody, short |
| `hit_shovel` | 2 | One single shovel push into soft earth, a small crunch of dirt |
| `hit_hammer` | 2 | One single hammer tap on a nail in wood, light, not metallic ringing |
| `pick_up` | 1 | A small soft rustle and pluck, picking a plant and tucking it into a canvas bag, half a second |
| `splash` | 1 | One small splash, a stone dropped in a calm pond, one second |

## Doors and paper (5)

| File | Prompt |
|---|---|
| `door` | An old wooden cabin door opening, latch click and a short soft creak, one second |
| `gate` | A wooden park gate swinging open, a short creak and a soft knock of wood, one to two seconds |
| `page` | One page of thick paper turning on a clipboard, soft, half a second |
| `coins` | A few small coins dropped into a palm, soft clink, half a second |
| `job_done` | A rubber stamp pressed firmly on paper on a wooden desk, one satisfying thump, half a second |

## Music (3)

The prompts are in `music_request_01.md`: **7** `park_night`, **11** `cabin_fire` and **12** `festival_day`. Same rules as before: 2 to 3 minutes, ending softly.

`park_night` matters most. Until it comes, the lab plays the region's day piece at night, because Snowbound Ridge now stays for winter only.
