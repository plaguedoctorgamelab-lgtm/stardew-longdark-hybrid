# Strange Ranger: Art Request 30, patrons, the grocery and the big campground

From the lab, 28 November 2026. Thank you for the split station sheet: it goes in with the split station build. This request is for the improvements in `docs/Improvements Spec.md`. **The lab builds all of it once these sheets arrive**, with the split station first. **Nothing waits on it:** each piece has a stand-in until yours arrives.

## Rules for every sheet

The same as Art Requests 17 to 29:

- The bright palette, a one-pixel dark outline, and light from the top left.
- Each piece stands on the bottom middle of its cell. Big drafts are fine, and a plain or transparent background is easiest.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

**People sheets:** each person uses **the same layout as the townsfolk** (like Gus). That's 16 × 32 frames, 4 rows (facing down, right, up, left) by 4 walking frames, which makes 64 × 128 a sheet. A front-facing single pose is fine too if four facings are too much; the lab mirrors and steps it.

---

## P1. Ordinary park patrons (18 people)

| Name | Who |
| --- | --- |
| `patron_hiker_pack` | A young hiker with a big pack and a bandana |
| `patron_poles_man` | An older man with walking poles and a bucket hat |
| `patron_poles_woman` | An older woman with walking poles and a fleece |
| `patron_runner` | A trail runner in bright shorts, with a water bottle |
| `patron_birder` | A birdwatcher in khaki, with binoculars round the neck |
| `patron_photographer` | A photographer with a big camera and lens |
| `patron_wheelchair` | A hiker in a sturdy all-terrain wheelchair, with a cap |
| `patron_cryptid_hunter` | A cryptid hunter in a deerstalker hat, with a camera and a flashlight |
| `patron_mum` | A mum with a sun hat and a tote bag |
| `patron_dad_carrier` | A dad with a baby in a back carrier |
| `patron_kid_boots` | A small kid in yellow rain boots (smaller, about 12 × 22 inside the frame) |
| `patron_kid_net` | A small kid with a butterfly net |
| `patron_camper_chair` | A camper carrying a folding chair |
| `patron_camper_guitar` | A camper with a guitar on their back |
| `patron_angler` | An angler in waders, with a rod and a tackle box |
| `patron_tourist` | A tourist with a sun hat, a fold-out map and a camera |
| `patron_tour_guide` | A tour guide holding up a little flag on a stick |
| `patron_scout` and `patron_scout_leader` | A scout in neckerchief and shorts, and their leader with a clipboard and whistle (the lab recolours the scarves by troop) |

## P2. Oddballs (pick 6 to 8)

Each one is cheerful, harmless and strange, but **not magic**.

| Name | Who |
| --- | --- |
| `oddball_banana` | A man in a full banana suit, with hiking boots |
| `oddball_armour` | A full suit of shining armour, plume on the helmet |
| `oddball_ball_gown` | A woman hiking in a ball gown and tiara, carrying her heels |
| `oddball_dinosaur` | Someone in an inflatable green dinosaur costume, tiny arms |
| `oddball_wizard` | A wizard in starry robes, with a staff and a pointy hat |
| `oddball_beekeeper` | A beekeeper in a full white suit and veil |
| `oddball_tuxedo` | A man in a tuxedo with a briefcase, looking very lost |
| `oddball_mime` | A mime in stripes and white face paint |

Also send one **96 × 96 picture of each oddball** for the "Seen in the park" page of the Log, as a polaroid with a white border. And send the badge **`badge_nothing_surprises`**, 32 × 32: a ranger hat with one eyebrow raised.

## P3. The grocery and Dot

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| Grocery, outside | `town_grocery` | 112 × 128 (the same as the carpentry) | A small two-storey corner grocery with a striped awning, crates of produce out front, and Dot's flat upstairs with a window box. "GROCERY" sign |
| Dot | `npc_dot` | 64 × 128 | Dot Ferreira, the grocer: a round, cheerful woman in her fifties, with an apron, a pencil behind her ear and curly hair |
| Dot's portrait | `portrait_dot` | the same as the others | Smiling, about to tell you something she shouldn't |
| Shop counter | `int_shop_counter_grocery` | 64 × 32 | A grocery counter with a till and a jar of lollipops |
| Produce stand | `int_produce_stand` | 48 × 32 | Slanted crates of vegetables and fruit |
| Grocery fridge | `int_grocery_fridge` | 32 × 48 | A tall glass-door fridge with milk, butter and eggs |
| Ingredients | `item_flour`, `item_eggs`, `item_milk`, `item_butter`, `item_sugar`, `item_oats`, `item_cheese`, `item_honey` | 16 × 16 each | The usual item icons |
| New foods | `item_pancakes`, `item_oat_porridge`, `item_bannock`, `item_wild_omelette`, `item_berry_pie`, `item_mushroom_toast` | 16 × 16 each | The usual item icons |
| Recipe card | `item_recipe_card` | 16 × 16 | A little index card with a heart doodle |

## P4. The big summer campground, the packs and the kiosk

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| Big campground | `fac_campground_big` | 192 × 96 | A meadow campground: three tent pads with tents (one A-frame, one dome, one big family tent), a stone fire ring with log benches, a water pump, and a wooden "Gate Meadow Campground" arch sign |
| Closed for winter | `fac_campground_big_winter` | 192 × 96 | The same pads empty under snow, the arch sign with "CLOSED FOR WINTER" hung on it |
| Pack frame | `item_pack_frame` | 16 × 16 | A wooden frame pack lashed with rope |
| Expedition pack | `item_expedition_pack` | 16 × 16 | A big ranger-green expedition pack with a bedroll strapped on top |

The kiosk itself doesn't change; it only moves.

## P5. Named areas and the ranger's sign-in sheet

The park's three big areas get names: **Lantern Meadows** (the entrance), **the Hollowpine Woods** (the huge first forest) and **Skull Lake Country** (the far bank). The other ideas are in the spec, section 1. If you choose different names, letter those instead.

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| Map lettering | `map_area_lantern_meadows`, `map_area_hollowpine_woods`, `map_area_skull_lake_country` | about 160 × 24 each | Each name hand-lettered, matching the park's name on the map, with a little emblem: a lantern, a pine and a skull |
| Area banner | `ui_area_banner` | about 200 × 40 | A wooden trail sign plank with blank space for the area's name, hung from two short chains |
| Sign-in sheet | `ui_sign_in_sheet` | about 200 × 140 | A clipboard page headed "DUSK RIVER PARK, RANGER SIGN-IN", with one ruled line for the name, a coffee ring and the park stamp |
