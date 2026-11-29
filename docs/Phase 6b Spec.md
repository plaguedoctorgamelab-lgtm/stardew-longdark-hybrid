# Strange Ranger: Phase 6b Build Spec, Eighteen sites

From the lab, 29 November 2026, for the designer to change as he likes. The Phase 6 Spec is still the source. This spec fills in its middle part now that 6a is built (0.9.0) and the improvements have gone in (0.9.3 to 0.9.8). Mark's AR28 sheets G3 to G7 cover almost every picture 6b needs. Art Request 31 asks only for what's missing.

**The scene that proves it:** on an autumn evening the ranger paddles from Dusk River Landing to Birch Point and walks the Jaw to Raccoon Camp. The mayor waves them through with a bottle-cap crown. After dark the ranger crosses the north woods to the Sprite Market, where the mushroom ring has lit up and the stalls are open. They trade a lost mitten for a jar of starlight, then sleep at the Hollow Giant.

**Done when** (from the Phase 6 Spec): every site can be found, mapped, opened, and earns its keep.

**Builds:** 0.9.10 onwards (0.9.9 is this spec). One build per wave. Each build is emailed with a "what to test" list, and Mark plays them all together after the last one.

## What 6a left ready

- **Already built:** the far bank, Skull Lake and its three islands, the seasons' ground (melt, low water, freeze, snowed-in trails), Troll Badger Bridge and its toll, Dusk River Landing and the canoe, the Old Logging Camp and the cart.
- **Already working:** the exploring jobs (find, map, join the trail, repair, sign, open), creature friendship with paw hearts, creature jobs and their step kinds, and the secret, hint or public stamps. All carry on from 5b.
- **Art already cut:** AR28's G3 is cut (the Hollow Giant, the beaver ponds, the beaver). G4 to G7 are in `art/raw` and get cut wave by wave.

So 6b is mostly **content in data:** fifteen site rows, their jobs, five creatures and five new pieces at old sites. The few new mechanics are listed in section 6.

## 1. How a far-bank site opens

**The same as every site so far:** find it, map it, join it to the trail, repair what's broken, put up its sign, open it. Two rules are added for the far bank:

- **Waves.** A wave's jobs first reach the clipboard on the 1st of its season. A ranger who wanders can find a site earlier. Finding a site always puts its job on the clipboard, whatever the season.
- **Getting there counts.** Island sites can only be reached by canoe (spring to autumn) or across the ice (from winter 7). Their job cards say which: "Reach by canoe" or "Reach across the ice".

**Every site earns once it's open,** through the income sources the park already has: day visits, permits, tours, rentals and shelters. Each site's income is a row in `income_sources`.

## 2. Wave 1 (0.9.10): the Hollow Giant and the Beaver Ponds

The bridge, the landing and the logging camp are already open from 6a.

**The Hollow Giant** (north woods)

- **Opening:** repair its door and window (planks and a hinge), then sweep it out.
- **Once open:** a shelter. You can sleep and save there, and it has a bed and a pantry chest.
- **Inside:** a small round room (Art Request 31, H1). Furnishing it like the station comes in 6c.
- **Earns:** nothing in money. It's the far bank's first bed.

**The Beaver Ponds** (where the creek meets the river woods)

- **Opening:** build a boardwalk across the wet ground: six boardwalk tiles, using the new trail-job kind **boardwalk** (planks instead of gravel).
- **The beavers** are ordinary animals in the guide: swim, gnaw, rest. Now and then they rebuild their dam a tile further along, and the pond grows a little. They are never a nuisance.
- **Earns:** wildlife tours from the boardwalk (dawn and dusk tours, Phase 3's tour system).

## 3. Wave 2 (0.9.11 to 0.9.13): summer

**Birch Point** (west end of the Jaw)

- **Opening:** clear the beach, put up umbrellas and moor the swim float.
- **Summer:** swimmers.
- **Winter:** from winter 7 the bay freezes and a skating sign goes up. Visitors skate on it, and so can the ranger: the sliding feels quick but stays in control.
- **Earns:** day visits all year. They peak in summer and pick up again in winter.

**Jawbone Campground** (the Jaw)

- **Opening:** the big campground pad (Mark's `fac_campground_big`), with a bathroom and fire rings.
- **Visitors:** the park's biggest campground (24 campers), and summer camp visitors come here too.
- **Winter:** closed, like the Gate Meadow Campground.
- **Earns:** camping permits.

**Hemlock Tower** (a rise above the lake)

- **Opening:** like Static Tower: repair the stair and the cab, then climb it to survey.
- **Survey:** its survey covers the lake and the Jaw in one go.
- **Shelter:** it has a bunk.
- **The radio** gives **the lake's forecast:** when the ice will form and when it's safe, storms on the lake, and when the melt ends.
- **Earns:** nothing in money. It's the far bank's map and weather.

**Left Eye Island and the bears** (the lake; canoe in summer, ice in winter)

- **The trouble:** visitors canoe over to the hot spring and the bears chase them off, politely but firmly. This shows on suggestion cards.
- **The bears' job** (creature job, a deal):
  1. Watch the spring at different hours.
  2. Be near the bears at dawn on three days.
  3. Work out what they want.
  4. Put up a timetable they can read (`obj_spa_timetable`, made at the workbench).
- **Settled:** bears on odd days, visitors on even days, and everyone keeps to it.
- **Winter:** the bears sleep in their den on the island and the spring is the ranger's. A soak warms the ranger fully.
- **Earns:** spa visits on visitor days, from summer.

**Upfalls** (the river's upper reach)

- **Opening:** open it like any site. By day it's an ordinary, pretty waterfall.
- **After dark** the water flows upward. Step into it and you're lifted, slowly and gently, to a ledge at the top. Step off the ledge's edge and you float back down.
- **The ledge** holds something worth the climb. The lab keeps what it is.
- **Earns:** night viewings: visitors gather at dusk to watch it turn.

**Wisp Fen and the wisps** (east of the Beaver Ponds)

- **The trouble:** at dusk, little lights drift over the fen. Something you lose on the far bank turns up there a few days later.
- **New: lost visitors.** On the far bank, now and then, a visitor wanders off the trail at dusk and sits on a log waiting to be found. Finding them earns a thank-you tip, and a suggestion card about the "nice lights". The Log says who is missing and roughly where.
- **The wisps' job** (creature job, coaxing):
  1. Watch them at dusk.
  2. Learn what draws them.
  3. Lay wisp lanterns at the marked spots, using the existing "lay a trail" step.
  4. Wait at the fen at dusk.
- **Settled:** the wisps lead lost visitors back to the nearest trail by themselves, and the lost-property pile at the fen can be picked up.
- **Earns:** fen walks at dusk.

## 4. Wave 3 (0.9.14 to 0.9.16): autumn

**The Sprite Market and the sprites** (a meadow north of the lake)

- **By day:** an empty mushroom ring.
- **After dark:** the caps glow and three sprite stalls open.
- **The sprites' job** (creature job, befriending):
  1. Visit the ring at night.
  2. Bring odd things they like. Their tastes are learned like any creature's.
  3. Be near them on three nights.
  4. Reach 2 hearts.
- **Settled:** a **night shop.** You trade odd things (lost buttons, bottle caps, feathers, a sock) for six **sprite goods**. These are new magical ingredients for the workbench's magic slot (Art Request 31, H3). Its stock changes with the moon.
- **Earns:** night market visits, once the sprites' stamp is hint or public.

**Raccoon Camp and the raccoons** (north shore)

- **What's there:** an old campground run by raccoons. The sign reads "RACOON TOWN". Their mayor wears a bottle cap.
- **The raccoons' job** (creature job, a deal):
  1. Meet the mayor.
  2. Be near the camp at night twice.
  3. Agree terms: a **choice of three deals.** One is a leftovers bin by the bathroom, emptied for them weekly. The others are for the player to find.
  4. Keep the deal for two weeks.
- **Settled:** half the camp is shared with campers.
- **Earns:** camping permits, and the raccoons are a sight visitors pay to see.

**The Elf Post Office and the elves** (an old oak near the Hollow Giant)

- **The elves' job** (creature job, befriending):
  1. Find the doors.
  2. Leave a letter in the tiny mailbox.
  3. Be near at dusk three times.
  4. Do one small kindness. What it is, the lab keeps.
  5. Keep a secret for them.
- **Settled: the elf post.** An elf mailbox appears at every shelter: the station, the Old Cabin, Static Tower, the Hollow Giant and Hemlock Tower.
  - Put up to three items in one and name another shelter. They arrive there by morning.
- **Earns:** nothing in money. Its value is the post.

**The Ring of Nine** (a bald hilltop in the north woods)

- **Opening:** the usual opening job.
- **Once open:** dawn visitors on the four turning days: the spring equinox (spring 14), midsummer (summer 14), the autumn equinox (autumn 14) and midwinter (winter 14). These are calendar events on the Town sheet's calendar.
- **Reading a shadow:**
  - Be at the ring at dawn on a turning day.
  - The tall stone's shadow reaches across the map and circles a place.
  - Go there and find what it points to.
  - Each is a small find. The lab keeps them.
- **6b builds** the shadows and the first three finds. The fourth arrives with the hidden things in 6c.
- **Earns:** dawn tours on the four days.

**The Teeth** (the south shore)

- **Opening:** the usual opening job.
- **On aurora nights** the stones hum and their lines glow, one stone at a time.
- **Learning their tune:**
  - Stand by each stone as it lights, in order.
  - It takes two aurora nights: half the tune each night.
  - The tune then goes in the Log as a clue. What it means is a 6c mystery.
- **Earns:** aurora viewings on aurora nights.

## 5. Wave 4 (0.9.17): winter, on the ice

**Right Eye Island** (the lake)

- **Reaching it:** across the ice from winter 7. In other seasons it can only be seen from the shore, with its light turning every night.
- **The lighthouse:** its door is unlocked. Inside are a lamp room and a logbook. The logbook can be read and goes in the Log as a clue.
- **Earns:** winter ice walks to the lighthouse.

**Nose Island** (the lake)

- **Reaching it:** across the ice.
- **The cave:** its mouth and old steps go down. In 6b the steps go further down than the ranger's lantern reaches, and the card says "Not yet". The way down opens in 6c.
- **Earns:** nothing yet.

**The new pieces at old sites**

| Site | Job | Then |
| --- | --- | --- |
| Kettle Pond | Build the fishing dock and a short reed boardwalk | Fishing permits and rod rental |
| Scenic Outlook | Set up the coin telescope | Visitors pay a coin to look. The ranger can look free, and spotting a far site marks it on the map before it's found |
| The Old Cabin | Build the woodshed and clear two tent pads | A small campground (4 campers) |
| Static Tower | Fix the radio's tuning dial | A tuning screen (Mark's `ui_radio_dial`). Turning the needle finds the park station and a second, very quiet one that reads tomorrow's forecast |
| Gord's Meadow | A loop trail and two benches | Only if Gord's stamp is hint or public. Visitors walk it at full moon |

These are **anytime** jobs: they reach the clipboard with wave 1 and stay until done. They're in this build because their art is G7.

## 6. New mechanics, all small

| What | How |
| --- | --- |
| **Boardwalk** trail job | Like a trail job, using planks. It can be laid over wet ground and fen. Used at the Beaver Ponds, Kettle Pond and Wisp Fen |
| **Night-only places** | A site or object can change at dusk: the Upfalls flowing up, the market opening, the wisps showing. One rule in data: `by_night` |
| **Lift** | Upfalls carries the ranger between two marked tiles after dark |
| **Day rules** | A rule saying who may use a place on which days: the spa's odd and even days. The timetable sign reads it out |
| **Lost visitors** | A small far-bank event. A visitor is marked lost, sits at a spot and waits. Finding them gives a tip, and the wisps can find them too once settled |
| **Elf post** | Shelters each get a three-slot box. Items move overnight |
| **Shadow and tune events** | Calendar events with a place, and a "touch in order" step for the Teeth |

**Creatures:** the five new creatures use Phase 5's friendship as it is: five paw hearts, tastes and gifts.

**The stamp choice:**

- **Full choice (secret, hint or public):** the sprites, the elves and the wisps.
- **Like the badgers:** the bears and the raccoons are part of the park already. Their stamp only changes what visitors hear about them.

## 7. New data and tuning

**New tables:**

- `day_rules`: the spa's days.
- `elf_post`: the boxes and their slots.
- `lost_visitors`: the spots and the odds.
- `ring_shadows`: the four days, what each shadow points to and what's found there.
- `teeth_tune`: the order the stones light in.

**New rows** in existing tables:

- 15 sites and their landmarks.
- 15 opening jobs and 5 creature jobs.
- 5 jobs for the new pieces.
- 5 creatures in `creatures` and the guide.
- 6 sprite goods in `items`.
- Income sources.
- Map icons.

**Tuning:**

- Birch Point and spa visitor numbers.
- Jawbone's 24 campers and the Old Cabin's 4.
- Lost-visitor odds: about one a week in summer and autumn.
- The elf post's 3 slots.
- Lift speed.
- The coin telescope's price.

**World:** the fifteen sites are placed in `tools/ring_three.py`, in the places the Phase 6 Spec gives. The world is re-baked once, in the first build.

## 8. Build order

| Build | Step |
| --- | --- |
| 0.9.9 | This spec and Art Request 31 |
| 0.9.10 | Wave 1: the Hollow Giant and its room, the Beaver Ponds and boardwalk jobs. The new pieces at old sites |
| 0.9.11 | Wave 2: Birch Point, Jawbone Campground, Hemlock Tower and the lake forecast |
| 0.9.12 | Wave 2: Left Eye Island, the bears, day rules |
| 0.9.13 | Wave 2: Upfalls and the lift, Wisp Fen, the wisps, lost visitors |
| 0.9.14 | Wave 3: the Sprite Market, the sprites and their goods |
| 0.9.15 | Wave 3: Raccoon Camp and the raccoons |
| 0.9.16 | Wave 3: the Elf Post Office and the post, the Ring of Nine, the Teeth |
| 0.9.17 | Wave 4: Right Eye Island and Nose Island. The 6b play test build |

Each build that adds sites is emailed to Mark with "what to test". Mark plays them all together after 0.9.17, or sooner if he likes.

**Debug tools (F1):** set the season, and set dusk, night or dawn; jump to a turning day or an aurora night; freeze the lake now; open any site; settle any creature; make a visitor lost.

## 9. Automated tests

- Every one of the fifteen sites can be found, mapped, opened, and earns once open (except the shelters and Nose Island, which earn nothing).
- A wave's jobs reach the clipboard on its season's 1st. A site found early puts its job up straight away.
- The island sites can't be reached on foot outside the freeze.
- Each of the five creatures can be befriended and settled. The bears' day rule holds, and the elf post moves items overnight.
- The Upfalls lift works only after dark. The market only opens at night.
- A lost visitor can be found by the ranger, and by the wisps once they're settled.
- Each Ring shadow and the Teeth's tune can be done on their days.
- A 0.9.8 save loads with nothing lost. The new sites appear around it, unfound.

## 10. Play checklist

For Mark's play test:

- Open a site from each wave. Is any too fiddly or too quick?
- Sleep at the Hollow Giant. Does the far bank feel like it has a home now?
- Watch the Upfalls turn at dusk and ride it up.
- Settle one of the new creatures. Are the steps clear about when they count?
- Find a lost visitor. Charming, or a chore?
- Walk to Right Eye Island on the ice at night.
- Is there enough to do on the far bank in each season?

## Art

Art Request 31 (`docs/art/art_request_31_phase_6b.md`) asks only for the pieces AR28 didn't cover: two shelter insides, a handful of site pieces, the sprite goods and two kinds of visitor.

## Questions for the designer

The lab goes ahead on the suggested answer unless you say otherwise.

| # | Question | Suggested answer |
| --- | --- | --- |
| 1 | One build per wave, emailed as each is done, or one big 6b build? | One build per wave (0.9.10 to 0.9.17), with a short email each time; Mark plays them all together at the end |
| 2 | Can a wandering player open a site before its wave? | Yes. The wave only decides when its job first reaches the clipboard. Finding a site always puts its job up |
| 3 | Do the bears and raccoons get the full secret, hint or public choice? | No, like the badgers: they're part of the park, so the stamp only changes what visitors hear. The sprites, elves and wisps get the full choice |
| 4 | Real bears sleep through winter. Should the spa's bears? | Yes. In winter they sleep in a den on the island and the spring is the ranger's |
| 5 | Is "lost visitors" a welcome new event, so the wisps have something to do? | Yes, gently: about one a week in summer and autumn, on the far bank only, always found sitting safely on a log |
| 6 | Hollow Giant and Hemlock Tower: sleep there in 6b, furnish them in 6c? | Yes. Each gets a bed and a pantry chest now. Furnishing waits for 6c, as the Phase 6 Spec planned |
| 7 | Nose Island's steps in 6b: open now, or "not yet" until 6c? | "Not yet" until 6c. The way down belongs to the last ranger's mystery |
| 8 | Mark's G8 map icons are generic (a tent, a cabin, a waterfall). Use them for the new sites? | Yes. The lab matches them to sites: one icon can serve several sites of the same kind |
