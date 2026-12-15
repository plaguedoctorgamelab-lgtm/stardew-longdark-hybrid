# Strange Ranger: Art Request 44, the Hollowpine Woods

From the lab, 15 December 2026, for `docs/Hollowpine Woods Spec.md` (Region Development, Stage 2, Area 2).

**The build waits on this sheet.** This time the lab builds Hollowpine once your pictures are in, not with stand-ins first.

**Already in the game, so not asked for:**
- the stove (lit and unlit), beds, a bench, park signs, the site notice and the supply drop;
- the second tower look (Hemlock Tower), downed pines, brush, rock and the railbed;
- the sugar, honey and maple taffy icons.

There are two sheets.

## Rules for both sheets

The rules are the same as Art Requests 31 to 43:

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Placement:** each piece stands on the bottom middle of its cell.
- **Drafts:** big drafts are fine. A plain or transparent background is easiest.
- **Strange at night and magic only.**
- **Sizes to compare with:** a tile is 16 × 16, a person is 16 × 32, a pine is 32 × 48, and the fire towers are about 72 × 112.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

---

## H1. The places

| Site | Name | Size | What to draw |
| --- | --- | --- | --- |
| H2 Charcoal Kiln | `obj_charcoal_kiln` | 48 × 48, 2 looks | A beehive-shaped brick kiln, round and domed, with an arched opening at the front. Look 1: cracked, leaning, the arch fallen in, weeds in the gaps. Look 2: shored up with two timber braces against one side and the arch bricked neatly |
| H2 Charcoal Kiln | `obj_history_sign` | 32 × 32 | A park history sign: a wide brown board on two posts with a little roof, cream lettering and a small picture panel. Not the same as the plain park sign |
| H3 Cedar Knob Tower | `building_tower3_broken` | about 72 × 112 | A third fire tower look: a lookout cab with **cedar-shingle** walls on a timber frame, standing on a rocky knob. Broken: missing shingles, a sagging stair, no aerial |
| H3 Cedar Knob Tower | `building_tower3_repaired` | about 72 × 112 | The same, mended, with a thin radio aerial mast on the cab roof |
| H1 Sap Camp | `building_sugar_shack_broken` | about 64 × 64 | A small board-and-batten sugar shack with a steam vent (a little peaked cupola) on the roof. Broken: the roof half fallen in, the vent crooked |
| H1 Sap Camp | `building_sugar_shack_repaired` | about 64 × 64 | The same, mended. Give it a second picture with white steam puffing from the vent while it boils: `building_sugar_shack_boiling` |
| H1 Sap Camp | `obj_tree_maple` | 32 × 48, 4 looks | A big sugar maple. Look 1: spring and summer, green. Look 2: autumn, red and orange. Look 3: winter, bare. Look 4: spring with a metal spout and a covered tin bucket hanging on the trunk (tapped) |
| H4 Star Tarn | `obj_star_tarn` | 64 × 48, 2 looks | A small round dark pool ringed with mossy stones and two or three pines' roots. Look 1: by day, plain dark water. Look 2: at night, the water full of bright stars in patterns that don't match the sky, softly glowing |
| H5 Hollowpine Halt | `building_halt_broken` | about 96 × 80 | A little wooden railway halt: a waiting room with a ticket window, a deep roof over the platform edge, and a lamp post. Broken: holes in the roof, platform boards missing, the lamp dark |
| H5 Hollowpine Halt | `building_halt_repaired` | about 96 × 80 | The same, mended, a warm light in the window and the platform lamp lit, with a name board: "HOLLOWPINE" |
| The Rail Gate | `obj_rail_gate` | 48 × 32, 2 looks | A railway gate across the track: a white-and-red striped swing arm on a post, with an old padlock and chain. Look 1: shut and locked. Look 2: swung open |
| The Station Road gate | `obj_wood_gate` | 48 × 32, 2 looks | A simple wooden farm gate (five bars) between two posts, across a grassy track. Look 1: shut. Look 2: open |

## H2. Inside, the items and two pictures

| For | Name | Size | What to draw |
| --- | --- | --- | --- |
| The Halt | `int_halt_timetable` | 32 × 32 | A framed paper railway timetable on the wall: columns of station names and times, yellowed. Readable as "a timetable", not real text |
| The Halt | `int_ticket_window` | 32 × 32 | A little ticket window in a wooden wall: a brass grille, a counter shelf, and a key hanging on a hook just inside |
| The Halt | `int_halt_bench` | 48 × 16 | A long slatted wooden waiting-room bench (the bed) |
| Cedar Knob | `int_tower_radio_set` | 32 × 32 | An old valve radio set on a desk, with a handset and dials. A second look with its dial glowing: `int_tower_radio_set_on` |
| Item | `item_maple_syrup` | 16 × 16 | A small glass jar of amber syrup with a maple leaf label |
| Item | `item_sap_bucket` | 16 × 16 | A covered tin sap bucket with a wire handle |
| Item | `item_bridge_irons` | 16 × 16 | A bundle of old iron straps and big bolts, tied with wire |
| Item | `item_aerial_wire` | 16 × 16 | A coil of copper aerial wire |
| Item | `item_star_chart` | 16 × 16 | A rolled star chart, dark blue paper with tiny dots, tied with string |
| Item | `item_line_key` | 16 × 16 | A brass railway key on a ring with a red tag |
| Vignette | `vig_sugaring_off` | 240 × 135 | Inside the sugar shack: the ranger stirring the long steaming evaporator pan, firelight under it, steam rising through the roof vent, sap buckets stacked by the door, snow melting outside |
| Vignette | `vig_star_tarn` | 240 × 135 | Night at the Star Tarn: the ranger kneeling at the edge with the chart on a board, copying. The sky above is ordinary; the water shows different, brighter stars. Strange, quiet, not scary |

---

## Questions, with the lab's suggestions

1. **Cedar Knob's look.** Suggested: the new cedar tower (`building_tower3`). If that's too much, say so, and the lab uses the Hemlock Tower picture with a new name board.
2. **The Halt's inside.** Suggested: the waiting room uses the existing cabin floor and walls, plus the four pieces above (timetable, ticket window, bench, and the existing stove).
3. **Steam.** Suggested: one boiling picture of the shack; the lab adds a soft puff of steam over it.
4. **The Star Tarn's stars.** Suggested: one night look; the lab twinkles a few stars on top.

Name the sheets `ar44_H1_places.png` and `ar44_H2_inside_items.png`, or send the pictures one by one. The lab cuts them and drops them in.
