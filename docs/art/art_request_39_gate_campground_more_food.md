# Strange Ranger: Art Request 39, Gate Campground and More Food

From the lab, 5 December 2026, for `docs/Gate Campground Spec.md` and `docs/More Food Spec.md`. These are all the pictures the two specs' Art tables ask for, plus the small pieces the lab will need to build them. The lab builds both specs once the sheets come back, so this request comes first.

**Already in the game, so not asked for:**
- The Phase 3 campground art, the fire ring (lit and unlit), the bathroom and the kit sign.
- The campers and scouts, including the camper in a chair and the camper with a guitar.
- The festival log bench, used again for the three benches round the gate fire.
- Hester's little free library box.
- The grocery building, its counter, fridges, produce stand and goods shelf, and Dot.
- The Percolator and Casa Luna buildings, counters and menu boards, and the "Sold out" card.
- Food icons that already exist: the sandwich, breakfast sandwich, tomato and split pea soups, pumpkin soup, corn chowder, hearty stew, bean chili, pancakes, cinnamon rolls, berry and pumpkin pies, loaf, eggs, milk, butter, cheese, flour, sugar, oats, apples, tin of beans, trail mix and packed lunch.

It's split into five sheets.

## Rules for every sheet

The rules are the same as Art Requests 33 to 38:

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Placement:** each piece stands on the bottom middle of its cell.
- **Drafts:** big drafts are fine. A plain or transparent background is easiest.
- **Interiors:** follow the Interior Art Guide. Draw top-and-front, with contact shadows and quiet floors, on 16 × 16 tiles.
- **Food icons:** 16 × 16, one dish each, seen from a little above, on a plate, bowl, cup or wrapper as it would be served. Each should read at a glance next to the others in the backpack.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

**The ranger** is the same as in AR35 to AR38: a tan wide-brimmed ranger hat with a dark band, shoulder-length brown hair, a brown shirt and vest with green pocket flaps, brown trousers and boots.

---

## F1. The gate campground

The north-west corner of the entrance clearing, where the grass meets the first trees. It should feel tucked under the trees, a neighbourly little camp in sight of the station porch.

| Name | Size | What to draw |
| --- | --- | --- |
| `gate_corner_before` | 96 × 64 | The corner before it's built: mown flat grass at the forest edge, the stones of an old fire ring half sunk in the turf, a worn path leading in |
| `obj_tent_a` | 32 × 32 | A small two-person A-frame tent in canvas orange, door flap tied open |
| `obj_tent_b` | 32 × 32 | A dome tent in forest green, door zipped |
| `obj_tent_c` | 32 × 32 | A ridge tent in sky blue with a guy line and a pair of boots outside |
| `obj_tent_a_lit` to `obj_tent_c_lit` | 32 × 32 | The same three tents at night, glowing warm from a lantern inside |
| `obj_water_pump` | 16 × 32 | An old cast-iron hand pump on a stone slab, with a tin cup hanging from the handle |
| `obj_camp_woodpile_0` to `_3` | 32 × 32 | A woodpile under a little shingled lean-to, at four fill levels: empty (a few chips and bark), low, half, full |
| `obj_camp_notice_board` | 32 × 32 | A small roofed notice board on two posts with pinned papers: a weather card, a "quiet hours" card and a page of park news (no readable words needed) |
| `obj_camp_lantern` | 16 × 32 | A camp lantern hanging from a short shepherd's-crook post. Draw it unlit and lit |
| `vig_gate_campfire` | 240 × 135 | A picture like the Spend time pictures in AR37: the gate fire on a summer night, the ranger on a log bench with two campers, one with a guitar, tents glowing behind, and the station's porch light far off across the clearing. The moving touch is the fire |

## F2. The pantry, the grocery and the bakery

**The station pantry,** beside the station stove:

| Name | Size | What to draw |
| --- | --- | --- |
| `int_pantry_cupboard` | 32 × 48 | A tall wooden cupboard with two doors and a little carved trim, closed |
| `int_pantry_cupboard_open` | 32 × 48 | The same with the doors open: shelves of jars, tins, a loaf, a bag of flour, and two covered dishes (the leftovers) |

**The grocery,** Dot's shop, with three counters and a snack rack:

| Name | Size | What to draw |
| --- | --- | --- |
| `int_deli_counter` | 64 × 32 | A glass deli case with wrapped sandwiches and a mac and cheese tray inside, a steaming soup pot on top, and a small chalkboard on a stand for the soup of the day |
| `int_grocery_shelf_tins` | 32 × 32 | A shelf of tins, jars, rice, pasta and bags of potatoes and onions |
| `int_grocery_shelf_ramen` | 32 × 32 | A shelf of bright ramen packets and stacked cup noodles |
| `int_grocery_freezer` | 32 × 32 | A low chest freezer of prepared meals in foil trays, lid glass, frost at the edges |
| `int_snack_rack` | 16 × 32 | A spinning wire rack by the till with granola bars, jerky and dried fruit, and a box of s'mores kits on top |

**The Percolator Café & Bakery:**

| Name | Size | What to draw |
| --- | --- | --- |
| `int_bakery_case` | 48 × 32 | A glass bakery case on the counter with trays of cinnamon rolls, croissants, scones and cookies. Draw it three times: full, half empty, and empty with a small "Out of rolls" card leaning in it |
| `int_bread_basket` | 32 × 16 | A wicker basket of fresh loaves on the counter end |
| `int_pie_stand` | 16 × 16 | A glass cake dome over a whole pie with one slice gone |

**Casa Luna:**

| Name | Size | What to draw |
| --- | --- | --- |
| `int_rosa_special_board` | 16 × 32 | A small chalkboard on an easel with a drawn plate and a star: Rosa's special of the day (no readable words needed) |

## F3. Food icons: the grocery

All 16 × 16.

**Deli counter:**

| Name | What to draw |
| --- | --- |
| `item_ham_cheese_sandwich` | Ham and cheese on white bread, cut in half, wrapped in paper |
| `item_egg_salad_sandwich` | Egg salad on brown bread, a lettuce edge showing |
| `item_turkey_club` | A tall triple-decker club with a toothpick through it |
| `item_grilled_cheese` | A golden grilled cheese, cheese oozing at the cut |
| `item_veggie_wrap` | A green wrap cut on the slant, vegetables showing |
| `item_soup_cup` | A paper soup cup with a lid and a little steam curl. One icon for all four soups of the day |
| `item_mac_cheese` | A small foil pot of mac and cheese, browned on top |

**Prepared meals,** in takeaway foil trays with a paper lid folded back, so they read as "heat at home":

| Name | What to draw |
| --- | --- |
| `item_prep_shepherds_pie` | Mashed potato top with fork lines |
| `item_prep_lasagna` | Layers and red sauce, cheese browned |
| `item_prep_beef_stew` | Chunky brown stew with carrots |
| `item_prep_roast_chicken` | A chicken leg, potatoes and peas in sections |
| `item_prep_pot_pie` | A round pastry-topped pie in a foil dish |
| `item_prep_pea_risotto` | Pale green risotto (spring) |
| `item_prep_corn_chowder` | Creamy yellow chowder (summer) |
| `item_prep_pumpkin_soup` | Orange soup with a swirl (autumn) |
| `item_prep_winter_chili` | Red chili with a dollop of sour cream (winter) |

**Staples, ramen and snacks:**

| Name | What to draw |
| --- | --- |
| `item_rice` | A small cloth sack of rice |
| `item_pasta` | A box of pasta with a window |
| `item_onion` | A brown onion |
| `item_potato` | Two potatoes |
| `item_carrot` | Two carrots with green tops |
| `item_tinned_tomatoes` | A tin with a red tomato label |
| `item_bacon` | A few rashers in paper |
| `item_chicken` | A chicken in butcher's paper, string-tied |
| `item_ramen_packet` | A bright red and yellow instant ramen packet |
| `item_cup_noodles` | A tall cup of noodles with a peeled lid and a fork |
| `item_granola_bar` | A granola bar half out of its wrapper |
| `item_jerky` | A strip of beef jerky on a small paper bag |
| `item_dried_fruit` | A little bag of dried apricots and raisins |

## F4. Food icons: the Percolator and Casa Luna

All 16 × 16. The first four of each list are already on the menus but have no icon yet.

**The Percolator:**

| Name | What to draw |
| --- | --- |
| `item_coffee` | A white diner mug of coffee with steam |
| `item_hot_chocolate` | A mug of hot chocolate with a marshmallow |
| `item_muffin` | A blueberry muffin in a paper case |
| `item_trail_breakfast` | A paper bag with a muffin and an apple peeking out |
| `item_croissant` | A golden croissant |
| `item_scone` | A scone with a dab of jam |
| `item_cookie` | One big chocolate chip cookie |
| `item_brownie` | A square brownie with a crackly top |
| `item_pie_slice` | A slice of pie on a small plate |
| `item_bread_bowl_soup` | A round loaf hollowed out and full of soup |
| `item_cookie_box` | A bakery box tied with string, cookies showing through the window |
| `item_hot_cross_buns` | Three buns with white crosses (spring) |
| `item_berry_tart` | A small tart heaped with berries (summer) |
| `item_pumpkin_bread` | A slice of pumpkin bread (autumn) |
| `item_gingerbread` | A gingerbread figure with white icing (winter) |

**Casa Luna:**

| Name | What to draw |
| --- | --- |
| `item_tamales` | Two tamales in corn husks |
| `item_pozole` | A bowl of red pozole with radish and lime |
| `item_enchiladas` | Enchiladas in red sauce with cheese |
| `item_churros` | Churros dusted in sugar |
| `item_huevos_rancheros` | Fried eggs on a tortilla with salsa |
| `item_breakfast_burrito` | A fat foil-wrapped burrito, one end open |
| `item_chilaquiles` | Tortilla chips in green sauce with an egg on top |
| `item_carnitas_tacos` | Three small tacos with onion and cilantro |
| `item_chicken_mole` | Chicken in dark mole sauce, sesame seeds |
| `item_chiles_rellenos` | A stuffed green chile in sauce |
| `item_bean_burrito` | A big burrito cut open, beans and rice inside |
| `item_chips_salsa` | A basket of chips with a little bowl of salsa |
| `item_elote` | Grilled corn on a stick with cheese and chili (summer) |
| `item_flan` | A wobbly flan with caramel |
| `item_mexican_hot_chocolate` | A clay mug of chocolate with a cinnamon stick |
| `item_rosa_special` | A painted clay plate with a little gold star. One icon for all ten of Rosa's specials |

## F5. Food in the park

**Campfire cooking,** over the existing fire ring and the ranger's own campfire:

| Name | Size | What to draw |
| --- | --- | --- |
| `fx_fire_pot` | 16 × 16 | A small dented camp pot on a grate, two frames bubbling |
| `fx_fire_pan` | 16 × 16 | A cast-iron pan on a grate, two frames sizzling |
| `fx_foil_packet` | 16 × 16 | A foil packet nestled in glowing embers, a wisp of steam |
| `fx_smores_stick` | 16 × 16 | A marshmallow on a stick, toasted gold |

**Campfire meal icons** (16 × 16):

| Name | What to draw |
| --- | --- |
| `item_ramen_bowl` | A tin camp bowl of ramen with chopsticks |
| `item_beans_on_toast` | Beans on toast on an enamel plate |
| `item_foil_potatoes` | An opened foil packet of potatoes and onions with melting butter |
| `item_eggs_bacon` | Eggs and bacon in a little pan |
| `item_toasted_sandwich` | A sandwich with dark grill marks |
| `item_smores` | A s'more, chocolate and marshmallow oozing |
| `item_smores_kit` | A small box with crackers, a chocolate bar and a bag of marshmallows |

**New stove recipes** (16 × 16). Pancakes and beef stew use the icons there are now.

| Name | What to draw |
| --- | --- |
| `item_vegetable_soup` | A bowl of clear soup with chunks of carrot and green beans |
| `item_chicken_noodle_soup` | A bowl of golden broth with noodles and chicken |
| `item_grilled_cheese_tomato` | A grilled cheese dipped in a cup of tomato soup |
| `item_potato_hash` | A pan of crispy potato hash with an egg |
| `item_rice_beans` | A bowl of rice and red beans |
| `item_baked_apples` | Two baked apples, cored and stuffed with oats and brown sugar |

---

## Questions, with the lab's suggestions

1. **The pantry the station has now.** The station already has a 24-slot pantry that comes with the "proper kitchen" upgrade from Gus. The lab suggests the pantry is there from the start at 40 slots, as the spec says, and the upgrade still brings the cooking range. The new two-door cupboard replaces today's pantry picture.
2. **Who runs the grocery.** Dot already runs it, so she keeps it, and her lines gain a few about the deli.
3. **One icon for many.** The lab suggests one soup cup for all four soups of the day and one plate for all ten of Rosa's specials, with the name telling them apart. Prepared meals get their own trays, so they never look like a cooked dish.
4. **Reusing pictures.** The whole pie uses today's berry pie icon, the cinnamon roll uses today's cinnamon rolls, and the three log benches are the festival log bench.
5. **Campfire tunes.** The lab suggests no new music: on a tune night the camper with a guitar plays at the fire with little notes floating up, and the line says what they're playing. The lab drafts the 12 stories and 6 tunes.
6. **Which spec first.** The lab suggests building the Gate Campground first (three stages), then More Food (four stages), because a camper sharing a plate needs somewhere to sit at the fire.
7. **Tents.** Six tent spots, three tent designs. The lab mixes them so no two neighbours match.

---

Name the sheets `ar39_F1_gate_campground.png` to `ar39_F5_food_in_the_park.png`, or send the pieces one by one. The lab cuts them and drops them in, then builds both specs.
