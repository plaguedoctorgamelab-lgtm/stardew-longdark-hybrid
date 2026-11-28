# Strange Ranger: improvements before play testing

From the lab, 28 November 2026. These are the designer's seven requests, made after the split station spec was approved. The art is in Art Request 30 (`docs/art/art_request_30_improvements.md`).

They are built once Mark's art for them arrives, together with the split station, and before 6b. The build order is at the end.

---

## 1. Naming the ranger, and naming the park's areas

### The ranger's name

At the moment the ranger has no name ("Ranger" in the few places it shows).

**New game:** after New Game comes one more sheet on the clipboard, **the park's sign-in sheet**. It has one line: **the ranger's name**, up to 16 letters.

- The sheet won't go on until there's a name. Enter goes on.
- It has a pen-and-ink look, with the cursor blinking on the line.
- The name can't be changed later.
- The park stays **Dusk River Park**.

**Where the name shows:**
- **Townsfolk's lines:** some lines that say "Ranger" now say the name. Friends use it more as the hearts go up.
- **The Chief's letters:** "Dear Ranger (name)".
- **The Pack sheet:** the name over "Park Ranger".
- **The save slot:** "(Name), Year 2 Spring".

The name never goes into the secret texts.

### Named areas

At the moment the park's big areas have no names. Only the places in them do, such as Skull Lake and Static Tower. Each area now gets a name, as Skull Lake has:

| Area | What it is now | Suggested name | Other ideas |
| --- | --- | --- | --- |
| The entrance | Ring one: the gate, the station's yard and the meadows, out to the forest edge, the outlook and the old cabin | **Lantern Meadows** | Gatewood, Trailhead Hollow, Station Flats |
| The huge first area | Ring two: the big forest from the meadows to the Dusk River, with the pond, the tower and the bridge | **The Hollowpine Woods** | Badger Woods, Static Woods, the Long Woods |
| The far bank | Ring three: across the bridge, with the landing, the logging camp and the lake | **Skull Lake Country** | the Far Bank, the Skull Lake Basin |

**Where the names show:**
- **A banner** fades in at the top of the screen as you cross into an area, at most once an hour: "Lantern Meadows", with a small sub-line, for example "Dusk River Park, the entrance".
- **The map:** each area's name is written across it in Mark's hand-lettering.
- **The Log's places page:** places are grouped under their area.
- **The townsfolk:** Gus might say "I won't go past the Hollowpine Woods after dark."

**The borders:** they are the rings' own borders, which are already in the world data.

## 2. New art for park patrons

At the moment visitors are put together from parts: one body, hair, shirt and trousers in different colours, and one of three hats. They all look alike, which the designer has noticed.

**New:** each visitor gets **a whole person drawn by Mark**, the same size and layout as the townsfolk (16 × 32 frames, 4 facings × 4 walking frames). These come in **two kinds:**

**Ordinary patrons, 18 of them.** Each kind of visitor draws from its own pool, so you can tell a family from a scout troop at a glance:

| Visitor | Pool |
| --- | --- |
| Day hikers and cryptid hunters | young hiker with a big pack; older couple with walking poles (two sheets); trail runner; birdwatcher with binoculars; photographer with a big camera; hiker using a wheelchair, with an all-terrain chair; cryptid hunter in a deerstalker hat, with a camera and a flashlight |
| Families | mum with a sun hat; dad with a baby carrier; kid in rain boots; kid with a butterfly net |
| Campers | camper with a folding chair; camper with a guitar |
| Anglers | angler in waders with a rod |
| Tour groups | tourist with a map and a sun hat; tour guide with a little flag |
| Scouts | scout (the same uniform for all; the colours change by troop); scout leader |

The parts-built visitors stay as the spare, for a party bigger than its pool.

**Oddballs, the "crazies".** Now and then, **one oddball** comes alone, as a day hiker, at most one a week. They are harmless and cheerful, and nobody in town remembers seeing them. Mark picks six to eight of:

- a man in a banana suit
- a full suit of armour that clanks as it walks
- a woman hiking in a ball gown and tiara
- someone in an inflatable dinosaur costume
- a wizard in robes, with a staff and a pointy hat
- a beekeeper in a full veil
- a man in a tuxedo with a briefcase, very lost
- a mime, pretending the trail is a wall

**The oddballs' book:** the Log gets a new page, **"Seen in the park"**, with a picture for each oddball once seen. Seeing them all gives a badge, **"Nothing Surprises Me Anymore."**

Each oddball leaves one line in the suggestion box, for example "Banana Man: More bananas. 5 stars."

Oddballs are strange but not magic. They never come at night, and they aren't part of the secrets.

## 3. The kiosk moves to the east side of the station

The living wing goes on the station's **left**, where the kiosk (x 9–11) and the suggestion box (x 12) stand now. Both move **east of the station**:

- **Kiosk:** to (25, 1436), facing the yard trail.
- **Suggestion box:** beside it, at (28, 1437).

Both stay clear of the mailbox (x 21, or x 23 once the bigger office is built), and the trail from the gate passes in front of all three.

Old saves just find them moved, since they are built from the start. The yard trail is checked so it still reaches the station's two doors and the kiosk.

## 4. The big summer campground

The gate area's open meadow, **north of the station** (x 7–45, y 1405–1434), is mostly empty grass.

**The offer:** on **the 1st of summer** (every year until it's built), the Chief's letter offers the **Gate Meadow Campground**. After that it shows on the facilities list at the gate.

**Building it:** a new pad, `gate_campground_big`, 12 × 6 tiles at (14, 1422). It costs **$2,500** and **15 hammer actions.**

**What it gives:**
- **Room for three camping parties at once**, where the small campgrounds take one.
- Parties camping there **stay 2 to 5 nights.**
- A new summer visitor, **the summer camp**: 8 to 10 kids and two counsellors for a week, at most once a summer, July only. It pays $300 for the week, and the kids' litter needs picking up.
- **Appeal 0.8.**

**Seasons:** it's open from spring to autumn and **closed in winter**: the tents come down and a "Closed for winter" sign goes up.

A short trail joins it to the yard trail. The lab bakes that trail with the campground, so it shows on the map from the start as a faint path.

## 5. A grocery store in town

**Where:** in the wood shop's place on the main street, east end (x 78–84, y 22–27), so it's the first shop you pass coming in from the park road.

**Who runs it:** a new townsperson, **Dot Ferreira**, who is cheerful, nosy and knows everyone's shopping list. Dot gets a portrait, a town sprite, a home (she lives above the shop), lines, gift tastes and hearts like the others. Dot is not in any secret.

**What it sells:**

- **All the seeds,** moved from the Outfitters in their seasons, at the same prices. The Outfitters keeps the watering can, clothes and gear.
- **New cooking ingredients**, all year: flour, eggs, milk, butter, sugar, oats, cheese and honey.
- **Recipe cards**, $25 each, for six new recipes cooked at the stove, the range or a camp fire:

| Recipe | Ingredients | Does |
| --- | --- | --- |
| Pancakes | flour, eggs, milk | lots of energy |
| Oat porridge | oats, milk, honey | warmth and energy |
| Bannock | flour, butter | trail food, keeps a long time |
| Wild omelette | eggs, cheese, wild onion | energy |
| Berry pie | flour, butter, sugar, berries | a fine gift |
| Mushroom toast | flour, butter, mushrooms | energy |

**Hours:** 8 a.m. to 6 p.m., closed on Dot's day off. Like the other shops, it has a room inside with a counter, shelves and a fridge.

## 6. The wood shop moves to the town hall's street

Gus's carpentry moves **down to the lower street, east of the town hall**, onto the empty lot at x 64–71, y 39–45. Its door is at (68, 45) and faces the street.

- It's the same building and the same Gus, with the same orders and catalog.
- Gus's walks to work change with it.
- Nothing changes for the station upgrades.

The town is re-baked with `tools/bake_town.py`. The places list moves `carpentry` and adds `grocery`.

## 7. Backpack upgrades at the Outfitters

**Today the answer is no.** The pack starts at 18 slots and grows once, to 27, with the **pack frame**. You make the frame at a workbench after you get the idea for it. The Outfitters sells no packs.

**Approved, 28 November:**

- **The pack frame** is also sold at the Outfitters, for $400, for anyone who hasn't had the idea yet. You get 27 slots, as now.
- **The expedition pack** is sold at the Outfitters for $1,500, once you have the frame. You get **36 slots** (four rows).

Each is bought once and shows in the Pack sheet. The ranger's walking sprite doesn't change.

---

## Questions, with suggested answers

| # | Question | Suggested answer |
| --- | --- | --- |
| 1 | The names of the three areas? | Lantern Meadows, the Hollowpine Woods and Skull Lake Country (other ideas are in section 1). |
| 2 | Can the ranger's name be changed later? | No. |
| 3 | How many ordinary patrons, and how many oddballs? | 18 ordinary, and Mark picks 6 to 8 oddballs from the list. |
| 4 | How often do oddballs come? | At most one a week, alone, by day. |
| 5 | The big campground: summer only, or spring to autumn? | It's offered in summer and open spring to autumn. |
| 6 | Who runs the grocery? | A new townsperson, Dot Ferreira. |
| 7 | Do all the seeds move to the grocery? | Yes. The watering can stays at the Outfitters. |

## Build order

**The building starts once Mark's Art Request 30 sheets arrive**, at the designer's request. The split station is built first, then the rest in this order. Each is its own version, with tests, screenshots and an email to Mark.

| Version | What |
| --- | --- |
| 0.9.2 | This spec and Art Request 30 (no change to the game) |
| 0.9.3 | The split station, with Mark's AR29 art, and the kiosk moved east |
| 0.9.4 | Names: the ranger's sign-in sheet, the named areas, their banners and the map |
| 0.9.5 | The town: the grocery, Dot, the ingredients and recipes; the wood shop moved |
| 0.9.6 | The Outfitters' packs, and the big summer campground |
| 0.9.7 | The patrons and the oddballs |

6b moves along to start at 0.9.8.
