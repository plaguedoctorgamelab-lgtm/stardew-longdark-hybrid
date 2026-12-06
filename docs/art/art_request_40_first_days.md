# Strange Ranger: Art Request 40, First Days

From the lab, 6 December 2026, for `docs/First Days Spec.md`. These are the pictures the spec's art list asks for: the downed tree and its cut stages, a stump, firewood and kindling in storage, the board, the blank and carved sign, storm branches and leaf piles. It also includes a few small pieces the lab needs to build it. The lab builds the spec once the sheets come back.

**Already in the game, so not asked for:**
- The axe (`item_axe`). The lab suggests it stays (question 3).
- The firewood icon, planks, the trail sign, the small fallen trunk and branch used in trail clearing, and the stump used there.
- The station chest, the station's wood box (as one plain picture), the radio and the note board.
- A town leaf pile, used in autumn (`det_leaves_pile`). The storm leaves are a different, scattered spring mess.
- The sheet paper and the ranger's portrait, which the naming card and the resume card are built from.

It's split into five sheets. The fifth is sealed (see question 6).

## Rules for every sheet

The rules are the same as Art Requests 33 to 39:

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Placement:** each piece stands on the bottom middle of its cell.
- **Drafts:** big drafts are fine. A plain or transparent background is easiest.
- **Interiors:** follow the Interior Art Guide (top-and-front, contact shadows, 16 × 16 tiles).
- **Icons:** 16 × 16, seen from a little above, readable at a glance in the backpack.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

**The ranger** is the same as in AR35 to AR39: a tan wide-brimmed ranger hat with a dark band, shoulder-length brown hair, a brown shirt and vest with green pocket flaps, brown trousers and boots.

---

## G1. The downed tree

A big pine that came down in last night's storm, lying across the ground just past the home clearing, two or three minutes' walk from the station. It's the first thing the player goes out to, so it should be **big, easy to see and a bit grand**, much bigger than the trail-clearing trunk. It takes 4 cuts.

| Name | Size | What to draw |
| --- | --- | --- |
| `obj_downed_pine_0` | 80 × 32 | The whole fallen pine lying left to right: the root plate torn up on the left with soil and roots, the trunk, and a few green branches and needles at the right end. Wet from the storm |
| `obj_downed_pine_1` | 80 × 32 | The same after the first cut: the branchy top end cut off and gone, a fresh pale cut face, sawdust on the ground |
| `obj_downed_pine_2` | 80 × 32 | After the second cut: the trunk in two long pieces with a gap between them |
| `obj_downed_pine_3` | 80 × 32 | After the third cut: the trunk in four short rounds lying in a row, ready to split |
| `obj_root_plate` | 32 × 32 | What's left at the end: the upturned root plate on its side with a hollow in the ground beside it. It stays as a landmark |
| `fx_sawdust` | 16 × 16 | A little burst of sawdust and wood chips, three frames, for each cut |
| `ground_faint_path` | 16 × 16 | A faint, barely trodden path through grass and forest floor: a narrow line of bent, flattened grass with a few bare patches of earth. Paler and narrower than a trail. Draw 4 variants so it can wind |

## G2. Wood in storage, and the board

The firewood is carried home and stacked in the station's wood box, beside the stove. The storm branches become kindling and go in the same place.

| Name | Size | What to draw |
| --- | --- | --- |
| `furniture_wood_box_0` to `_3` | 16 × 16 | The station's wooden wood box at four fill levels: empty with a few chips of bark, a few splits, half full, and heaped full. It replaces today's single `furniture_wood_box` |
| `furniture_kindling_basket` | 16 × 16 | A small wicker basket of thin sticks and twigs, set beside the wood box. Draw it empty and full |
| `item_kindling` | 16 × 16 | A small bundle of dry twigs tied with string |
| `item_good_board` | 16 × 16 | One clean, smooth pine board, longer than a plank, with a pencil line along it and a chalk tick: "the one good board". It must look special next to ordinary planks |

## G3. The park sign

Carved from the good board and put up beside the station path. The game writes the park's name on it, so **leave the lettering area plain**: a smooth, slightly paler band where the letters go. The lab draws the letters in a carved-in style on top, in the routed-wood look of the title sign.

| Name | Size | What to draw |
| --- | --- | --- |
| `obj_park_sign_blank` | 48 × 32 | A routed-wood park sign on two short posts, two tones of wood like the title screen sign, with a plain band across the middle for the name and the compass-with-eye emblem shield on the right. Unlettered |
| `obj_park_sign_blank_snow` | 48 × 32 | The same with snow on the top edge and post caps |
| `item_park_sign` | 16 × 16 | The carved sign as a backpack icon, before it's placed: the board with lettering scratched in (no readable words) |
| `ui_carve_board` | 160 × 64 | The naming card's picture: the good board seen flat on a workbench, with a chisel and a mallet at either end and a few curls of wood. The middle is clear for the name being typed |
| `fx_wood_curls` | 16 × 16 | Little curls of wood flicking up, three frames, for carving |

## G4. The storm mess

Around the station clearing after the night's storm. It's tidied on day 1 by picking it up with X, with no new tool. There are six pieces in all.

| Name | Size | What to draw |
| --- | --- | --- |
| `obj_storm_branch_a` | 32 × 16 | A leafy broken branch, fresh green leaves still on it |
| `obj_storm_branch_b` | 32 × 16 | A forked branch with a few pine cones |
| `obj_storm_branch_c` | 16 × 16 | A short snapped bough of fir |
| `obj_storm_leaves` | 32 × 16 | Wet spring leaves and twigs scattered flat over the grass, blown against a path edge |
| `fx_leaf_scatter` | 16 × 16 | Leaves lifting and settling, three frames, as a pile is cleared |

## G5. Sealed: night one

| Name | Size | What it is |
| --- | --- | --- |
| `vig_first_night` | 240 × 135 | A picture like the pastime vignettes, with one moving touch. It plays after the first night's sleep |
| one 16 × 16 icon | 16 × 16 | Something left behind in the morning |

What they show is in the lab's spoiler file, as the spec asks. See question 6 for who draws them.

---

## Questions, with the lab's suggestions

1. **The park's name and "Dusk River Park".** The title screen's sign and the visual direction already call it Dusk River Park, and the Chief's letter says "Welcome to Dusk River". The lab suggests:
   - The naming card starts with "Dusk River" filled in, so the player can keep it or type their own.
   - The river is always the Dusk River; only the park's name changes.
   - The Chief's letter changes to "Welcome to the park", and he says the name is the ranger's call.
   - The title screen sign shows the name of the park last played, or "Dusk River Park" before there's a save.
2. **Where the wood goes.** The lab suggests the station's wood box beside the stove counts as station storage. It fills up as you stack wood (G2's four levels), and kindling goes in its basket. Both work for the stove and for making things, the same as the station's chests do now.
3. **The axe.** Today's axe icon is clear and the lab suggests keeping it. The chest it's taken from is the station's existing chest.
4. **Raking without a rake.** The lab suggests no new tool. X on a leaf patch clears it with the leaf-scatter effect and the ranger's usual pick-up pose, so day 1 teaches X and nothing more.
5. **The sign's lettering.** The lab draws the name in carved letters on the plain band, sized to fit up to 24 letters, so every name looks carved and not typed.
6. **The sealed picture (G5).** If Mark generates it in ChatGPT, he has to read the prompt and will know the surprise. The lab suggests **the lab draws a stand-in itself**, so Mark meets it fresh in play. Afterwards he can open the spoiler file and redraw it if he likes. If he'd rather draw it now anyway, the lab will send the prompt in a separate, clearly marked file.
7. **Order.** As the spec says: saving first, then the day-1 chain, the afternoon and the cap, night one, and day 2.

---

Name the sheets `ar40_G1_downed_tree.png` to `ar40_G4_storm_mess.png`, or send the pieces one by one. The lab cuts them and drops them in, then builds the spec.
