# Strange Ranger: every picture still to draw

From the lab, 1 January 2027. **150 pictures, each counted once.** This replaces Art Requests 52, 53 and 54.

| Group | For | Pictures |
| --- | --- | --- |
| **A** | The Strange Addition | 2 |
| **B** | The folded map | 30 |
| **C** | M4 | 97 |
| **D** | Can wait until after release | 21 |

Nothing here holds up a build. The lab uses stand-ins until each picture comes, and you can send any sheet by itself.

## Notes for the design chat

You're helping draw pixel art for Strange Ranger, a cozy game about a park ranger in a strange, friendly forest. Work through the list in order, one sheet at a time, and wait for a yes before the next.

- **Style:** a bright palette, a one-pixel dark outline, light from the top left.
- **Sizes** are the final size in pixels. Big drafts are fine, because the lab cuts and shrinks them. The size shows how much detail survives.
- **Background:** see-through or plain cream, except for full-screen pictures.
- **Full-screen pictures are 240 x 135,** which is 16 to 9. Draw one to a file, in that shape.
- **Small things share a sheet,** in the table's order, with clear space between them.
- **A walking sheet (64 x 128)** is 4 steps across and 4 rows down: facing down, right, up, left. Each frame is 16 x 32, with the whole figure inside it.
- **Frames** of one thing keep the same size and place. They go side by side unless the table says otherwise.
- **Nothing sinister, nobody frightened.**

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

**Ref** is the number on the reference sheets, which show today's picture. "map" means `ref_map_icons`. Attach the sheet that has the number:

| Sheet | Numbers |
| --- | --- |
| `ref_1_small` | 11 to 13, 15, 16, 184, 218, 243, 253, 254 |
| `ref_2_regions` | 18 to 27, 92, 93 |
| `ref_4_park` | 115 to 119 |
| `ref_5_winter_pictures` | 137 to 165 |
| `ref_map_icons` | B1 to B14 (its 1 to 14 are the same places) and B25 to B28 |

---

## A. For the Strange Addition

Everything else for it is in. Scout patches: a round cloth badge with a stitched edge.

### Two badges (2)

**Save as:** `draw_a.png`

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| A1 | `badge_spring_story` | 32 x 32 | A round portal with a star in it | 184 |
| A2 | `badge_rocks` | 32 x 32 | A split geode |  |

## B. For the folded map

**Special rules for B1 to B28.** They're seen very small, and the lab also makes a pencil version that keeps only the outline and a little shading. So: one clear shape each, a dark brown outline, two or three flat, soft colors, no ground under them, no lettering.

**Style line for B1 to B28, instead of the usual one:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, tiny hand-drawn symbol for an illustrated national park map, soft muted colors, dark brown one-pixel outline, two or three flat colors, light from the top left, no text.

### Places you find (14)

**Save as:** `draw_b1.png`

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| B1 | `map_icon_bird_blind` | 16 x 16 | The Meadow Bird Blind: a small wooden hide on short legs, a dark viewing slot | map |
| B2 | `map_icon_hum_stones` | 16 x 16 | The Hum Stones: three standing stones of different heights | map |
| B3 | `map_icon_picnic_terraces` | 16 x 16 | The Picnic Terraces: a picnic table on a low stone wall | map |
| B4 | `map_icon_trout_pool` | 16 x 16 | The Trout Pool: a leaping trout | map |
| B5 | `map_icon_cedar_knob` | 16 x 16 | The Cedar Knob Fire Tower: a lookout on tall legs, a radio mast | map |
| B6 | `map_icon_charcoal_kiln` | 16 x 16 | The Charcoal Kiln: a brick beehive kiln, a dark door | map |
| B7 | `map_icon_hollowpine_halt` | 16 x 16 | The Hollowpine Halt: a little station house with a porch | map |
| B8 | `map_icon_sap_camp` | 16 x 16 | The Sugarbush Sap Camp: a maple trunk with a bucket hung on it | map |
| B9 | `map_icon_star_tarn` | 16 x 16 | The Star Tarn: a dark round pool with one star in it | map |
| B10 | `map_icon_fire_watch` | 16 x 16 | The Fire Watch Rock Tower: a lookout cabin on a tall rock. Make it clearly different from B5 |  |
| B11 | `map_icon_last_signal` | 16 x 16 | The Last Train Signal: an old railway lamp on a post | map |
| B12 | `map_icon_quarry_pool` | 16 x 16 | The Quarry Pool: blue water under a cut stone step |  |
| B13 | `map_icon_ridge_cutting` | 16 x 16 | The Ridge Cutting: rails running between two rock walls |  |
| B14 | `map_icon_trestle` | 16 x 16 | The Rickety Trestle: a wooden railway bridge on crossed legs |  |

### Plain marks, the land and Humdrum (10)

**Save as:** `draw_b2.png`

The first five stand for any place without its own icon, so keep them plain.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| B15 | `map_mark_hut` | 16 x 16 | A plain hut |  |
| B16 | `map_mark_lookout` | 16 x 16 | A plain lookout on legs |  |
| B17 | `map_mark_crossing` | 16 x 16 | A small footbridge |  |
| B18 | `map_mark_water` | 16 x 16 | Two or three ripples |  |
| B19 | `map_mark_clearing` | 16 x 16 | A ring of grass tufts |  |
| B20 | `map_tree_pine` | 10 x 14 | A pine. Hundreds stand close together, so keep the outline thin |  |
| B21 | `map_tree_round` | 10 x 14 | A round leafy tree, the same height |  |
| B22 | `map_hill` | 24 x 14 | A low hill, one side shaded with a few strokes |  |
| B23 | `map_reeds` | 12 x 10 | A tuft of reeds |  |
| B24 | `map_icon_humdrum` | 24 x 16 | Humdrum: three small roofs together, red, yellow and blue |  |

### Four of your old icons, drawn again (4)

**Save as:** `draw_b3.png`

The reference shows the old ones, which are too hard to read.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| B25 | `map_icon_beaver_ponds` | 16 x 16 | The Beaver Ponds: a beaver lodge in water | map |
| B26 | `map_icon_logging_camp` | 16 x 16 | The Old Logging Camp: a pile of logs | map |
| B27 | `map_icon_scenic_outlook` | 16 x 16 | The Scenic Outlook: a viewing scope on a rock | map |
| B28 | `map_icon_static_tower` | 16 x 16 | The Static Tower: a tower with signal lines | map |

### Two region emblems (2)

**Save as:** `draw_b4.png`

Use the usual style line. Match the shape and colors of your other emblems, but leave the words out: the game writes the names.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| B29 | `map_area_skull_lake_south` | 48 x 40 | A blueberry hill over a lake's south shore. **No lettering** | 92 |
| B30 | `map_area_river_and_swamp` | 48 x 40 | A boardwalk going into reeds, a river behind. **No lettering** | 93 |

## C. For M4

In the order the lab would like them.

### The big stories (7)

**Save as:** `draw_c1_1.png`, `draw_c1_2.png` and so on, one thing or a few to a sheet

Leave the ranger and any gifts out.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C1 | `monster_head` | 64 x 96, 2 frames side by side | His head and long neck rising from the water: huge, shy, polite. Frame 2: a small bow of the head |  |
| C2 | `sky_whale` | 320 x 128, 2 frames, one above the other | The whale from the side: ancient, calm, small stars along her sides. Frame 2: her tail lower |  |
| C3 | `npc_crow_witch` | 64 x 128 | A walking sheet like the ranger's: a brisk human witch, black feathered cloak, sensible boots |  |
| C4 | `portrait_crow_witch` | 64 x 64 | Her head and shoulders, brisk but kind, plain cream backdrop |  |
| C5 | `npc_crow_folk_1` | 64 x 128 | A walking sheet: a clumsy crow person, a scarf too long for them |  |
| C6 | `portrait_crow_folk` | 64 x 64 | One of them, adoring |  |
| C7 | `obj_crow_lantern` | 16 x 24, 2 frames | A paper lantern on the snow. Frame 1 dark, frame 2 lit |  |

### The night pictures (4)

**Save as:** one file each, by name

Full screen. C8 to C10 are one camp: same ranger, same place, same fire. C11 matches your four window pictures: same room, only the sky changes.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C8 | `vig_camp_gray` | 240 x 135 | The ranger by the campfire under a gray, starless sky | 13 |
| C9 | `vig_camp_rain` | 240 x 135 | The same camp in the rain: under a tarp, the fire small |  |
| C10 | `vig_camp_snow` | 240 x 135 | The same camp in falling snow, snow on the pines and the bedroll | 15 |
| C11 | `vig_night_gray` | 240 x 135 | The window at night, gray sky. Match your four other window pictures | 16 |

### Winter: five buildings (5)

**Save as:** `draw_c3.png`

Put the reference in the prompt and ask for **the same building, same size, same angle,** with only this added: snow on the roof, sills and step, icicles, warm light in the windows.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C12 | `building_station_winter` | 162 x 97 | The ranger station, small, in snow | 115 |
| C13 | `building_station_two_rooms_winter` | 221 x 97 | The ranger station, two rooms, in snow | 116 |
| C14 | `building_station_shipshape_winter` | 159 x 97 | The ranger station, finished, in snow | 117 |
| C15 | `building_cabin_winter` | 79 x 79 | Old Cabin, mended, in snow | 118 |
| C16 | `building_tower_winter` | 73 x 112 | Static Tower, mended, in snow | 119 |

### Winter: the eight pictures seen most (8)

**Save as:** one file each, by name

The same picture, size and people as the reference, in snow and winter coats. Keep the ranger as they're drawn there.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C17 | `vig_birdwatch_winter` | 240 x 135 | Birdwatching, in winter | 137 |
| C18 | `vig_meadow_winter` | 240 x 135 | The meadow, in winter | 141 |
| C19 | `vig_porch_winter` | 240 x 135 | The porch, in winter | 142 |
| C20 | `vig_walk_friend_winter` | 128 x 136 | A walk with a friend, in winter | 147 |
| C21 | `vig_pet_walk_winter` | 240 x 135 | A walk with the dog, in winter | 148 |
| C22 | `vig_town_green_winter` | 240 x 135 | The town green, in winter | 150 |
| C23 | `vig_stargaze_winter` | 240 x 135 | Stargazing, in winter | 153 |
| C24 | `vig_campfire_winter` | 240 x 135 | The campfire, in winter | 154 |

### The four newer regions: in the park (23)

**Save as:** `draw_c5_1.png` (buildings), `draw_c5_2.png` and so on

Only the five buildings have a useful reference, and even those are borrowed from other buildings, so change the shapes as you like. Draw the mended version; the lab makes the ruined one.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C25 | `building_siding_repaired` | 96 x 80 | A small railway station house in the hemlocks, mended: dark boards, a deep porch, a lamp post, a light in the window | 18 |
| C26 | `building_patrol_hut_repaired` | 96 x 80 | A squat stone and log hut for rangers on patrol, mended: a stovepipe, skis or a sled by the door, a light in the window | 20 |
| C27 | `building_trapper_shack_repaired` | 80 x 64 | A shack on stilts over swamp water, mended: a ladder, reeds round the legs, a light in the window | 22 |
| C28 | `building_tower4_repaired` | 72 x 112 | A fire lookout on a rocky knob, mended: gray weathered timber, a light in the window | 24 |
| C29 | `obj_handcar_shed` | 96 x 64 | A long open railway shed, mended: two bays, rails running in | 27 |
| C30 | `obj_freight_shed` | 48 x 32 | A low freight shed with a sliding door |  |
| C31 | `obj_signal_dark` | 32 x 48 | An old railway signal lamp on an iron post: rusty, dark |  |
| C32 | `obj_trestle_broken` | 32 x 48 | The broken end of a wooden railway trestle: snapped beams, a bent rail |  |
| C33 | `obj_buffer_stop` | 32 x 32 | A buffer stop at the end of a line: two posts and a red crossbeam |  |
| C34 | `obj_load_rails` | 32 x 16 | A bundle of rails, tied |  |
| C35 | `obj_load_wheels` | 32 x 24 | Iron wheels and axles |  |
| C36 | `obj_load_jack` | 24 x 32 | A tall railway jack |  |
| C37 | `obj_ferry_post` | 26 x 37 | A thick mooring post, mended: a winch and a tight cable |  |
| C38 | `obj_ferry_raft` | 48 x 32 | A flat plank raft with a rail on two sides |  |
| C39 | `obj_creek_jam` | 80 x 32 | Logs and brush jammed across a creek |  |
| C40 | `obj_cable_post` | 26 x 37 | A stout post holding the cables of a footbridge |  |
| C41 | `obj_cable_coil` | 32 x 16 | A coil of steel cable on the ground |  |
| C42 | `obj_water_gate_wheel` | 32 x 40 | A small wooden sluice gate with its iron wheel |  |
| C43 | `obj_quarry_derrick` | 32 x 64 | An old wooden quarry crane with a chain |  |
| C44 | `obj_cave_door` | 48 x 48 | A tunnel mouth in a rock face, bricked up, an old notice on it |  |
| C45 | `obj_register_box` | 16 x 32 | A trail register box on its post, with a book inside |  |
| C46 | `obj_berry_summer` | 56 x 36 | A patch of blueberry bushes, full of berries |  |
| C47 | `obj_peat_cut` | 16 x 16 | A low bank of dark peat, cut in neat steps |  |

### The four newer regions: things you carry (5)

**Save as:** `draw_c6.png`

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C48 | `item_ferry_winch` | 32 x 32 | A hand winch |  |
| C49 | `item_iron_runners` | 32 x 32 | Two iron runners |  |
| C50 | `item_hoist_chain` | 32 x 32 | A heavy chain with a hook |  |
| C51 | `item_log_pole` | 32 x 32 | A long pole with an iron hook |  |
| C52 | `item_berry_start` | 32 x 32 | A blueberry start, roots in sacking |  |

### Sightings and night things (10)

**Save as:** `draw_c7_1.png` and so on

Friendly and a little odd, never scary.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C53 | `obj_ufo_crashed` | 96 x 64 | A small round spaceship, nose down in the ground, a thin line of smoke. Friendly, not scary |  |
| C54 | `ghost_swing` | 32 x 48, 2 frames | A gentle, see-through child ghost sitting on a rope swing. Frame 2: swung forward, happy |  |
| C55 | `npc_cat_witch` | 64 x 128 | A walking sheet: a round, cheerful witch in purple |  |
| C56 | `tiny_hippo` | 24 x 24, 4 frames | A hippo the size of a cat: walk, walk, sit, asleep |  |
| C57 | `ethernaut` | 32 x 48, 2 frames | A deep-sea diver in a brass helmet and canvas suit, dripping. Frame 2: one hand raised |  |
| C58 | `portrait_ethernaut` | 64 x 64 | The helmet, close: dark glass, a faint light inside |  |
| C59 | `obj_giant_mushroom_1` | 48 x 64 | A giant mushroom, taller than the ranger, red-brown cap |  |
| C60 | `obj_ghost_pumpkin_1` | 24 x 24 | A pumpkin glowing from inside, not carved |  |
| C61 | `small_ghost` | 16 x 24, 2 frames | A small round ghost, bobbing |  |
| C62 | `obj_crystal_rock_1` | 16 x 24 | A blue-violet crystal standing in scorched grass |  |

### Magic cooking (1)

**Save as:** one file, by name

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C63 | `vig_magic_cooking` | 240 x 135 | **The picture.** A pot glowing on the stove in a dark cabin, its light on the walls. No ranger |  |

### Eight birds (8)

**Save as:** `draw_c9_1.png` and so on, one bird to a sheet

Each is laid out exactly like the owl in the reference (218): 6 across and 3 down, each frame 16 x 16. Swap any bird you'd rather have.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C64 | `animal_robin` | 96 x 48 | American robin, the sheet | 218 |
| C65 | `animal_chickadee` | 96 x 48 | Black-capped chickadee, the sheet |  |
| C66 | `animal_woodpecker` | 96 x 48 | Pileated woodpecker, the sheet |  |
| C67 | `animal_kingfisher` | 96 x 48 | Belted kingfisher, the sheet |  |
| C68 | `animal_loon` | 96 x 48 | Common loon, the sheet |  |
| C69 | `animal_goose` | 96 x 48 | Canada goose, the sheet |  |
| C70 | `animal_hummingbird` | 96 x 48 | Ruby-throated hummingbird, the sheet |  |
| C71 | `animal_eagle` | 96 x 48 | Bald eagle, the sheet |  |

### Eight constellations (8)

**Save as:** `draw_c10.png`

Pale line drawings on plain dark blue, like an old star chart. The lab sets the stars on them. Swap any but the whale.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C72 | `stars_moose` | 64 x 48 | The Moose |  |
| C73 | `stars_canoe` | 64 x 48 | The Canoe |  |
| C74 | `stars_pine` | 64 x 48 | The Tall Pine |  |
| C75 | `stars_lantern` | 64 x 48 | The Lantern |  |
| C76 | `stars_bear` | 64 x 48 | The Sleeping Bear |  |
| C77 | `stars_owl` | 64 x 48 | The Owl |  |
| C78 | `stars_boot` | 64 x 48 | The Old Boot |  |
| C79 | `stars_whale` | 64 x 48 | The Whale |  |

### The bridge, the fire tower and the ruins (7)

**Save as:** the two full-screen pictures by name, the rest on `draw_c11.png`

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C80 | `truss_middle` | 64 x 80 | One section of a rusty steel truss bridge, seen from above and a little in front like the track: girders on both sides, beams crossing overhead with gaps to see the rails. The left and right edges must join, so it repeats | 243 |
| C81 | `scene_truss_bridge` | 240 x 135 | **The picture.** Looking straight down the bridge, frame after frame fading into blue fog |  |
| C82 | `scene_fire_tower_night` | 240 x 135 | **The picture.** The first night in a fire tower: the cab's windows all round, a lamp, dark forest and stars below. No ranger |  |
| C83 | `obj_ruin_column` | 16 x 48 | A mossy stone column, whole |  |
| C84 | `obj_ruin_arch` | 64 x 64 | A stone arch, half fallen, ivy on it |  |
| C85 | `obj_ruin_slab` | 32 x 24 | A fallen slab with a simple carved pattern, no letters |  |
| C86 | `item_chainsaw` | 32 x 32 | An old orange chainsaw | 253 |

### Eight posters (8)

**Save as:** `draw_c12.png`

No small words: the lab adds any that are needed.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C87 | `poster_park` | 32 x 48 | Mountains and a lake, an old park poster | 254 |
| C88 | `poster_railway` | 32 x 48 | A steam train by a river |  |
| C89 | `poster_canoe` | 32 x 48 | A canoe rental |  |
| C90 | `poster_fire` | 32 x 48 | A bear with a bucket: put out your fire |  |
| C91 | `poster_moose` | 32 x 48 | A proud moose |  |
| C92 | `poster_eye` | 32 x 48 | A lighthouse with an eye for a lamp |  |
| C93 | `poster_missing` | 32 x 48 | A missing cat |  |
| C94 | `poster_moon` | 32 x 48 | A picnic under one moon |  |

### The pet's big moments (2)

**Save as:** one file each, by name

The ranger, the dog and the cat as they look in the references.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C95 | `vig_pet_hearts` | 240 x 135 | The dog at full hearts: a big happy moment between the two of you, close up | 11 |
| C96 | `vig_cat_hearts` | 240 x 135 | The cat at full hearts: the same, in a cat's way | 12 |

### First time into town (1)

**Save as:** the file by name

**New here:** you asked for it in your playthrough (#259), and it wasn't in any request.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| C97 | `scene_first_town` | 240 x 135 | Humdrum from the road on a bright morning: the main street, colorful roofs, the bandstand, hills behind. No ranger |  |

## D. Can wait until after release

More winter pictures. Until they're drawn, these moments show their usual picture in winter.

### Winter pictures (21)

**Save as:** one file each, by name

The same rule as the other winter pictures: same picture, size and people as the reference, in snow and winter coats.

| # | Name | Size | What to draw | Ref |
| --- | --- | --- | --- | --- |
| D1 | `vig_sketch_winter` | 240 x 135 | Sketching by the water | 138 |
| D2 | `vig_sit_quietly_winter` | 240 x 135 | Sitting quietly by the stream, ice at its edge | 139 |
| D3 | `vig_lakeshore_winter` | 240 x 135 | The lakeshore, frozen | 140 |
| D4 | `vig_porch_two_winter` | 128 x 136 | The porch with a friend | 143 |
| D5 | `vig_slow_morning_winter` | 240 x 135 | A slow morning, with the dog | 144 |
| D6 | `vig_slow_morning_cat_winter` | 128 x 136 | A slow morning, with the cat | 145 |
| D7 | `vig_stretch_winter` | 240 x 135 | The morning stretch | 146 |
| D8 | `vig_pet_play_winter` | 240 x 135 | Fetch with the dog | 149 |
| D9 | `vig_eat_takeaway_bench_winter` | 240 x 135 | The takeaway bench | 151 |
| D10 | `vig_bird_blind_winter` | 240 x 135 | The bird blind | 152 |
| D11 | `vig_gate_campfire_winter` | 240 x 135 | The campfire at the gate | 155 |
| D12 | `vig_st_esme_winter` | 102 x 135 | Time with Esme | 156 |
| D13 | `vig_st_gus_winter` | 102 x 135 | Time with Gus | 157 |
| D14 | `vig_st_lyle_winter` | 102 x 135 | Time with Lyle | 158 |
| D15 | `vig_st_marge_winter` | 88 x 135 | Time with Marge | 159 |
| D16 | `vig_st_nell_winter` | 125 x 135 | Time with Nell | 160 |
| D17 | `vig_st_pip_winter` | 147 x 135 | Time with Pip | 161 |
| D18 | `vig_st_sol_winter` | 102 x 135 | Time with Sol | 162 |
| D19 | `vig_st_teo_winter` | 87 x 135 | Time with Teo | 163 |
| D20 | `vig_st_trip_winter` | 147 x 135 | Time with Trip | 164 |
| D21 | `vig_st_wren_winter` | 90 x 135 | Time with Wren | 165 |

## Not in here

- **Already delivered:** Art Requests 1 to 51, including the railway (51). Of Art Request 52 and 53: the ranger, the hair and faces, the kids, the portal, the four story pictures, the rocks and shelf, the winter town, ground and trees, and the four festivals.
- **The lab makes:** the other 109 in Art Request 53, from pictures you've drawn or will draw here: ruined versions, second states, recolors, most pack pictures, bird sketches, the other badges, and snow on the other buildings. If one looks poor beside yours, the lab will ask.
- **After-release places** (the gas station and the others) get their own request later.
