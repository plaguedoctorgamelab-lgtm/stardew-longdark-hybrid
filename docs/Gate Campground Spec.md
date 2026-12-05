# Strange Ranger: Gate Campground Spec

Dec 5, 2026 · @Mark

A campground in the north-west corner of the entrance clearing, a short walk from the station and the gate. It is the first campground most players build, and it brings campers, campfires and a little life to the ranger's doorstep.

## Goal and scope

The entrance clearing is where the ranger lives, but visitors only pass through it. A campground here gives the ranger neighbors: tents going up in the afternoon, fires glowing across the grass at night, campers waving from their camp chairs. It is also the easiest first campground to build, so players meet campers early instead of only once far sites are open.

**Where it sits:** with the Phase 3 facilities. It uses the standard campground kit and the visitor rules already written. It adds one new facility pad, a few extras that only this campground has, and the evening life around it.

**The scene that sells it:** a clear summer evening. The ranger sits on the station porch. Across the clearing, two tents glow and a fire crackles. A camper waves. The ranger walks over, sits at the fire for a while, answers a question about the outlook, and walks home under the stars.

**Done when:** you can build the gate campground, see campers arrive and pitch tents, sit at their fire in the evening, and see them head off to sites the next morning.

**Not in this spec:** a bigger garden (set aside for now), new visitor kinds, and changes to how far campers reach.

## The place

**In the north-west corner of the entrance clearing,** where the open grass meets the first trees of the forest. It is in sight of the station porch and the gate, but tucked back under the trees, so it never crowds the station or the gate road. It's about a minute's walk from the station door.

From the start of the game, the corner is a mown, flat patch of grass with the stones of an old fire ring. It's a clear sign that people camped here once. A short spur of trail joins it to the station trail, so visitors can always reach it.

If the forest spoiler plan has anything in that corner, the lab moves the pad to the nearest clear spot in the north-west of the clearing. The lab tells Mark only that it moved, not why.

### Layout

- **Six tent spots,** as every campground has, set in a loose curve under the trees.
- **The fire ring** in the middle, rebuilt from the old stones, with log benches around it.
- **Gate extras, only here:**
  - a **water pump**, so campers don't have to walk to the station for water;
  - a **woodpile** the ranger keeps stocked (see upkeep);
  - a small **campground notice board** with the weather, quiet hours and the week's park news.
- **Room for Hester's little free library box**, if the ranger builds one. This is the natural place for the first one.
- **No bathroom by default.** A bathroom pad sits beside it; building one makes campers happier, as at any campground.

## How it plays

### Building it

- **Available once visitors arrive** (Phase 3). The pad is marked on the map like other facility pads.
- **Standard campground kit:** $800 and 9 hammer actions, as every campground. The pump, woodpile and notice board come with it here at no extra cost.
- **No site steps.** The clearing is already mapped and joined by trail, so the pad is ready from the start. Building the kit and putting up its sign opens it.
- **A small welcome:** the first night it's open, the Chief's Sunday report mentions "campers at the gate, at last."

### Campers

- **Campers and scouts** stay here as at any campground, following the visitor rules already written. They measure their reach from here. Since it's beside the gate, it doesn't open far sites. What it adds is overnight stays near home and early campers.
- **They arrive in the afternoon,** pitch tents, and leave the next morning for sites within reach. Some stay two nights.
- **They're neighbors.** Campers wave back when the ranger waves, and ask the visitor questions from the Talking and Favors Spec. Now and then one drops a thank-you card in the suggestion box.
- **Quiet hours** from 22:00 to 07:00. Fires burn low, and lanterns go out one by one.
- **Weather** follows the existing visitor rules. In a storm, campers shelter in their tents or leave early, and are never harmed.

### Evenings at the fire

- **Sit at the fire** on any evening campers are there: an interaction on the log benches. It works like *Sit a while*, counts as time with people and time in nature, and can be ended at any moment.
- **What happens there:** campers chat, one may tell a short campfire story, and on some nights someone plays a tune. A visitor's question may come up, as when meeting them on a trail.
- **A campfire sing-along** happens about once a week in summer. It raises the campground's satisfaction, and it's lovely to watch from the porch.

### Upkeep

These are Park Upkeep jobs, using the jobs system as written:

- **Stock the woodpile** with firewood from the forest. If it runs out, campers still come but are a little less satisfied. Nothing breaks.
- **Clear the fire ring** of ash after busy weekends.
- **Pick up litter** left behind, as at other campgrounds.

## Data and tuning

**Content:** one new row in the facility pads table (`gate_campground`: position, ready from start, extras: pump, woodpile, notice board, library box slot); campfire stories and tunes in a small `campfire_lines` table, about 12 stories and 6 tunes, drafted by the lab.

| Value | Start |
| --- | --- |
| Kit price and hammer actions | As the standard campground: $800, 9 |
| Tent spots | 6 |
| Campers arrive | 15:00 to 18:00 |
| Leave | 07:00 to 10:00 |
| Chance a party stays a second night | 1 in 4 |
| Quiet hours | 22:00 to 07:00 |
| Woodpile | Holds 20 firewood; a busy night uses 4 |
| Satisfaction with an empty woodpile | Down a little, never below "content" |
| Sing-along | About once a week, summer evenings |
| Campfire story while sitting | About 1 in 3 evenings |

## Build order

1. **The pad and the kit:** the corner, the spur trail, building the campground with its extras, and campers using it.
2. **Evenings:** sitting at the fire, stories, tunes and the sing-along.
3. **Upkeep and polish:** the woodpile, ash and litter jobs, the notice board, the Chief's mention, and final art.

Old saves load with the pad ready to build.

## Art

The campground reuses the Phase 3 campground art (tents, fire ring, kit sign). New pieces follow the Art Style Guide's palette and 16 by 16 tiles:

| Piece | Notes |
| --- | --- |
| The corner before building | Mown grass, the old fire-ring stones half sunk in turf |
| Log benches | Three, around the fire ring |
| Water pump | Old cast-iron hand pump on a stone slab |
| Woodpile | Four fill levels, from empty to full |
| Campground notice board | Small, roofed, with pinned papers |
| Night light | Firelight glow and lantern light under the trees; tents lit from inside |

## Automated tests

| Test | Passes when |
| --- | --- |
| Ready from start | The pad can be built without find, map or repair steps |
| Reachable | The spur trail joins the station trail; visitors path to it |
| Clear of the gate and station | No tent spot, bench or extra sits on the gate road or within 3 tiles of the station |
| Campers use it | Campers and scouts choose it and measure reach from it |
| Quiet hours | No camper sound or new fire after 22:00 |
| Sitting is optional | Sitting at the fire can be ended at any moment and never blocks the ranger |
| Empty woodpile | Satisfaction drops a little and never below "content" |
| Old saves | An old save loads with the pad ready to build |

## Play checklist

- [ ] The campground feels like it belongs in the clearing, not crammed in
- [ ] Fires across the grass at night make the station feel less alone
- [ ] Sitting at the fire is a nice way to end a day
- [ ] Campers feel like neighbors, never a crowd
- [ ] Keeping the woodpile stocked feels like a small, easy chore
