# Strange Ranger: Art Request 32, the gaps in Phase 6c

From the lab, 30 November 2026. Your AR28 sheet G8 already covers most of what Phase 6c needs (`docs/Phase 6c Spec.md`): the journal page, the mystery icons, the review letter and stamps, the status ribbons, the map icons and the twelve badges. Bigfoot's glimpse comes from G6.

This request is **only the pieces AR28 didn't ask for.** It's split into four sheets in the order the lab builds them. **Nothing waits on them:** each piece has a stand-in until yours arrives.

## Rules for every sheet

The rules are the same as Art Requests 17 to 31:

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Placement:** each piece stands on the bottom middle of its cell.
- **Drafts:** big drafts are fine. A plain or transparent background is easiest.
- **Strange at night and magic only.**

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

**Sizes to compare with:** a tile is 16 × 16 and a person is 16 × 32. Your lighthouse is 48 × 112.

---

## J1. The mysteries' pieces (for 0.9.17 to 0.9.19)

Nose Island's steps finally lead somewhere: down to a rock landing deep under the island. It uses tiles like the shelter insides (16 × 16; two or three variants of each).

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| Cave floor | `interior_floor_cave` | 16 × 16 | Smooth, dry dark rock, a little worn where people have walked |
| Cave wall | `interior_wall_cave` | 16 × 16 | Rough dark rock with damp shine and a few tiny pale crystals |
| Cave wall base | `interior_wall_cave_base` | 16 × 16 | Where the rock wall meets the floor: loose pebbles |
| Cave steps | `int_cave_steps` | 32 × 32 | Old stone steps coming down into the room from above, with a rope rail (matching your cave mouth) |
| Still pool | `obj_still_pool` | 64 × 32 | A pool of perfectly still water in the rock floor. It reflects a deep starry night sky, though the cave has no sky. Very quiet, very blue |
| Camp chair | `obj_old_camp_chair` | 16 × 32 | An old wooden folding camp chair, well used, with a faded park blanket over the back |
| Thermos | `item_thermos` | 16 × 16 | A green steel thermos flask with a cup lid |
| Folded note | `item_folded_note` | 16 × 16 | A small folded note, the paper a little damp |
| Signal lamp | `obj_signal_lamp` | 16 × 32, 2 frames | A big hand-cranked signal lamp on a tripod, for Static Tower's roof. Frame 1 dark, frame 2 shining a bright white beam |
| Elf stamp | `item_elf_stamp` | 16 × 16 | A tiny wooden rubber stamp with a leaf-and-door design on the bottom |
| Stamped mark | `mark_elf_stamp` | 8 × 8 | The stamp's mark as it looks inked on a sign post: a little red leaf around a door |
| Tiny clues | `item_clue_thread`, `item_clue_crumb`, `item_clue_footprint` | 16 × 16 each | A bit of fine red thread; a crumb of honey cake; a footprint the size of a thumbnail, pressed in mud |

## J2. Home pieces (for 0.9.20 and 0.9.22)

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| Door lantern | `obj_shelter_lantern` | 16 × 24, 2 frames | A glass lantern on an iron hook by a door. Frame 1 unlit. Frame 2 lit with the soft green-gold glow of your wisp lantern |
| Lantern swirl | `fx_wisp_swirl` | 32 × 32, 4 frames | Little green-gold lights spiralling up around a standing person, then gone. For arriving and leaving |
| Framed postcards | `decor_postcard_sites`, `_map`, `_visitors`, `_upkeep`, `_wildlife` | 16 × 16 each | Five small framed postcards for the wall, park-poster style: a trailhead sign; a folded map; a family at a picnic table; a tidy campsite with a broom; a moose by a lake. The Chief's gifts from the review |

## J3. Humdrum grows (for 0.9.21)

As the park becomes better known, the town changes a little at each step.

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| Postcard rack | `obj_postcard_rack` | 16 × 32 | A spinning wire rack of postcards outside the general store, the cards bright park pictures |
| Saturday stall | `obj_saturday_stall` | 48 × 48 | A market stall with a striped awning and baskets of mushrooms, berries and greens. A chalkboard: "SATURDAYS" |
| Bed and breakfast sign | `obj_bnb_sign` | 32 × 24 | A hanging wooden sign: "FAIRWEATHER B&B", with a compass rose painted on it |
| Window boxes | `obj_window_box` | 16 × 8 | A window box of red and yellow flowers, to dress up the house |
| Bus stop | `obj_bus_stop` | 16 × 32 | A park bus stop sign on a post, with a small timetable and a bench beside it |
| The park bus | `vehicle_park_bus` | 80 × 48, 4 rows | A cheerful yellow mid-century bus with rounded corners and "THE HUMDRUMMER" along its side. Four rows: facing down, right, up, left (left can be right mirrored) |
| The newcomer | `npc_ottoline` | 16 × 32 frames, 4 × 4 | Ottoline Fairweather, a retired mapmaker who opens the bed and breakfast. An older woman, a long cardigan, reading glasses on a chain, a rolled map under one arm. The townsfolk layout: four rows (down, right, up, left) by four walking frames |
| Her portraits | `portrait_ottoline_neutral`, `_happy`, `_sad`, `_surprised` | 64 × 64 each | The same four moods as the townsfolk. Curious and sharp-eyed |

## J4. Small odd things (for 0.9.23)

These are for the lab's hidden things. **No need to know why:** draw them as described, and the surprise stays yours.

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| A great heron | `creature_great_heron` | 64 × 96, 2 frames | A grey heron, standing tall, drawn large. Frame 2: its head turned. Calm and very still, by moonlight |
| An old tin | `item_old_tin` | 16 × 16 | A dented biscuit tin with a faded lake picture on its lid |
| An old badge | `item_old_badge` | 16 × 16 | A worn brass ranger badge, older in style than the ranger's own |
| An old photo | `item_old_photo` | 16 × 16 | A small faded photo with a white border: two figures in ranger hats by a lake |
| A library card | `item_library_card` | 16 × 16 | A Humdrum Library card, a little chewed at one corner, with a tiny paw print as the signature |
| A fish weather vane | `obj_fish_vane` | 16 × 24 | A copper weather vane shaped like a fish, on a short spike, for a tower roof |
| A thirteenth stall | `obj_sprite_stall_last` | 48 × 48 | One more sprite market stall, like your others, draped in dark blue cloth and covered in small ordinary things: a glove, keys, a hair ribbon, a pencil |

---

Name the sheets `ar32_J1_mysteries.png` to `ar32_J4_odd_things.png`, or split them up as you like. The lab cuts them and drops them in.
