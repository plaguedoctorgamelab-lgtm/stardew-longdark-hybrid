# Music Request 1: the park's music (16 Dec 2026)

**For:** Mark. **What:** prompts for an AI music tool, one per piece, so each area, season and time of day has its own music. **When it goes in:** ROADMAP 7.3 Sound, "music by area, season and night". There's no rush: pieces can come back whenever you like, and the lab wires them in at Phase 7. Until then the game keeps playing your three pieces as it does now.

## What we have

| Piece | Plays now |
|---|---|
| Ranger Station Morning | the title screen, and indoors |
| Trail Through the Pines | outdoors, by day |
| Snowbound Ridge | winter, and every night |

All three stay. The new pieces mean night stops sharing the winter piece, and each area sounds like its own place.

## Rules for every piece

- **Instrumental only.** No vocals, no lyrics, no humming.
- **Length:** 2 to 3 minutes. It should end softly, because the game leaves a little quiet and then plays it again.
- **Feel:** cozy 16-bit adventure. It's warm, unhurried and a little wistful, with one odd note now and then. The park is quietly magical, so the strangeness should sound curious, never scary.
- **The sound palette is shared**, so the pieces sound like one game: soft synth chiptune (SNES era) mixed with real acoustic instruments (fingerpicked guitar, upright piano, flute, light strings, glockenspiel). There are no heavy drums. Percussion is brushed or very light, or there's none at all.
- **Tempo:** slow to medium (60 to 100 bpm). The ranger walks a lot.
- **File:** mp3 or ogg, named as in the table below. Send two takes of a piece if you can't choose.
- Don't use any real artist's or game's name in the prompts (the tools do better with plain descriptions anyway).

Each prompt below is ready to paste into the tool's style or description box.

## The pieces

### 1. Lantern Meadows (day) → `lantern_meadows.mp3`
> Cozy 16-bit pixel adventure game music, instrumental, 90 bpm, bright and gentle. Fingerpicked acoustic guitar and soft chiptune lead, warm flute melody, light glockenspiel. Open sunny meadow, wildflowers, picnic tables, a friendly first day. Hopeful, unhurried, loops softly, no vocals.

### 2. Hollowpine Woods (day) → `hollowpine_woods.mp3`
> Instrumental 16-bit forest exploration music, 75 bpm, mellow and woody. Low wooden flute, plucked cello, soft marimba, warm synth pad, distant woodpecker-like percussion. Old pine forest, a charcoal kiln, maple sap buckets, a little mystery under the trees. Calm, curious, slightly wistful, no vocals.

### 3. The Northern Line (day) → `northern_line.mp3`
> Instrumental retro pixel game music, 85 bpm, gentle rhythmic chug like a slow old train. Harmonica-like chiptune lead, fingerpicked banjo, brushed snare, warm bass. An abandoned railway through high woods and fire towers, wide sky, long distances. Nostalgic and steady, no vocals.

### 4. River and Swamp (day) → `river_and_swamp.mp3`
> Instrumental 16-bit swamp music, 70 bpm, humid and dreamy. Slide guitar, soft clarinet, plucky kalimba, low frog-like synth bloops, slow water textures. Cattails, boardwalks, a slow brown river, things watching from the reeds, but friendly. Lazy, slightly odd, warm, no vocals.

### 5. Skull Lake → `skull_lake.mp3`
> Instrumental 16-bit lake music, 65 bpm, wide and still. Upright piano, soft string pad, glassy synth bells, a single low drone underneath. A big quiet lake shaped like a skull, standing stones on the shore that hum, mist on the water. Beautiful and a bit eerie, calm, curious not scary, no vocals.

### 6. Humdrum (the town) → `humdrum_town.mp3`
> Instrumental cozy small-town game music, 100 bpm, cheerful and homely. Bouncy upright piano, accordion, pizzicato strings, light hand percussion, chiptune counter-melody. A little general store town where everyone knows each other and finds odd things perfectly normal. Friendly, a touch quirky, no vocals.

### 7. Night in the park → `park_night.mp3`
> Instrumental 16-bit night ambience music, 60 bpm, hushed. Soft music-box melody, warm low pad, gentle crickets-like synth pulses, occasional faraway owl-like flute. A ranger by a campfire under the stars, the forest asleep, something softly glowing in the trees. Peaceful and a little magical, no drums, no vocals.

### 8. Aurora night → `aurora_night.mp3`
> Instrumental ethereal pixel game music, 70 bpm, shimmering and strange. Glassy synth arpeggios, choir-like pad without words, celesta, slow rising strings, soft reversed sounds. The whole wilderness goes strange under green and violet northern lights; stones hum, animals change. Wondrous, curious, never scary, no vocals.

### 9. Spring → `spring_rain.mp3`
> Instrumental cozy 16-bit spring music, 88 bpm, fresh and light. Plucked mandolin, clarinet, light chiptune arpeggios, soft rain-like percussion. Melting snow, maple sap running, birds coming back, mud on boots. Gentle and optimistic, no vocals.

### 10. Autumn → `autumn_leaves.mp3`
> Instrumental cozy 16-bit autumn music, 80 bpm, warm and golden. Nylon guitar, cello, soft oboe, warm chiptune bass. Red and gold leaves, woodsmoke, the season winding down, apples and lanterns. Bittersweet and comforting, no vocals.

### 11. Inside a cabin or fire tower → `cabin_fire.mp3`
> Instrumental cozy indoor game music, 72 bpm, intimate and small. Solo upright piano or fingerpicked guitar, soft crackle-like texture, a little chiptune glow. A repaired backcountry cabin, the stove lit, tea, the wind outside. Safe, sleepy, warm, no vocals.

### 12. Festival → `festival_day.mp3`
> Instrumental folk festival game music, 110 bpm, lively and warm. Fiddle, accordion, acoustic guitar strumming, hand claps, light chiptune sparkle. A small town festival in a wilderness park, lanterns, food stalls, dancing on the green. Joyful and cozy, no vocals.

## Where each one would play (for the lab, Phase 7)

The game's music table (`data/content/music.json`) would gain these moments. The first row that matches is the one that plays.

1. title
2. aurora night
3. festival
4. indoors (cabin)
5. night
6. winter
7. the area by day (Lantern Meadows, Hollowpine, Northern Line, River and Swamp, Skull Lake, Humdrum)
8. spring or autumn when the area has no piece of its own
9. outdoors (Trail Through the Pines)

Summer uses the area pieces.
