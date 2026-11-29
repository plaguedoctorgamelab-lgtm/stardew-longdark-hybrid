# Strange Ranger: Art Request 31, the gaps in Phase 6b

From the lab, 29 November 2026. Thank you for all eight AR28 sheets. They cover nearly every picture Phase 6b needs (`docs/Phase 6b Spec.md`). The lighthouse came with its beam drawn on, which works well, so the lab will use those frames as they are.

This request is short: **only the pieces AR28 didn't ask for.** It's split into four sheets in the order the lab builds them. **Nothing waits on them:** each piece has a stand-in until yours arrives.

## Rules for every sheet

The rules are the same as Art Requests 17 to 30:

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Placement:** each piece stands on the bottom middle of its cell.
- **Drafts:** big drafts are fine. A plain or transparent background is easiest.
- **Strange at night and magic only.**

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

**Sizes to compare with:** a tile is 16 × 16 and a person is 16 × 32. Your Hollow Giant is 96 × 128.

---

## H1. Two shelter insides (for 0.9.10 and 0.9.11)

The Hollow Giant and Hemlock Tower are now places to sleep. Inside, they use the same kind of tiles as the station: a floor tile, a back wall tile and a wall base, all 16 × 16. Send two or three variants of each floor and wall tile.

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| Tree-ring floor | `interior_floor_treering` | 16 × 16 | Warm pale wood floor showing the tree's growth rings, as if the room was carved from the trunk |
| Hollow wall | `interior_wall_hollow` | 16 × 16 | The inside of the trunk: curved, ridged wood grain, a knot here and there |
| Hollow wall base | `interior_wall_hollow_base` | 16 × 16 | Where the trunk wall meets the floor: a few roots poking through |
| Round door, inside | `int_round_door` | 32 × 32 | The Hollow Giant's round red door seen from inside, with a little round window beside it |
| Stone wall | `interior_wall_stone` | 16 × 16 | Hemlock Tower's ground floor: grey fieldstone with mortar |
| Stone wall base | `interior_wall_stone_base` | 16 × 16 | The bottom row of bigger stones |
| Tower bunk | `int_bunk` | 32 × 32 | A narrow wooden bunk with a wool blanket and a shelf above holding a lantern and a book |

## H2. Site pieces (for 0.9.12 to 0.9.17)

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| Bear den | `obj_bear_den` | 48 × 32 | A snug den under rocks and roots on the island, with snow on top. A bear's sleeping bottom shows in the doorway |
| Upfalls ledge | `obj_upfalls_ledge` | 48 × 24 | A mossy rock shelf at the top of the falls, with a big old heron's nest of sticks on it |
| Wisp lantern | `obj_wisp_lantern` | 16 × 16, 2 frames | A small glass lantern on a short stake. Frame 1 unlit, frame 2 lit with a soft green-gold glow |
| Leftovers bin | `obj_leftovers_bin` | 16 × 24 | A park bin with a hand-painted "LEFTOVERS" label and raccoon paw prints on the lid |
| Elf mailbox | `obj_elf_mailbox` | 16 × 16 | A tiny red mailbox on a twig post, small enough to sit by a cabin door |
| Lost visitor | `patron_lost` | 16 × 32, 2 frames | A hiker sitting on a log, hugging their knees. Frame 2: waving, relieved |
| Lighthouse logbook | `item_lighthouse_logbook` | 16 × 16 | A small leather logbook with a lighthouse stamped on the cover |
| Lamp room | `int_lamp_room` | 64 × 64 | Inside the lighthouse top: the big lamp with its glass lens, brass fittings, and a window onto the dark lake |

## H3. The sprites' market goods and the odd things they want (for 0.9.14)

Item icons, 16 × 16 each, like the other items in the backpack.

**What the sprites sell** (magical ingredients; a little glow is fine):

| Name | What to draw |
| --- | --- |
| `item_starlight_jar` | A tiny corked jar holding a few points of starlight |
| `item_dew_pearl` | A pearl made of morning dew, on a leaf |
| `item_moonmoss` | A tuft of pale silver moss |
| `item_echo_shell` | A small spiral shell with faint sound lines coming out |
| `item_thistle_silk` | A wisp of shining thistledown, wound like thread |
| `item_mushroom_lantern` | A small glowing mushroom cap with a loop to carry it by |

**The odd things they trade for** (ordinary, nothing magic):

| Name | What to draw |
| --- | --- |
| `item_lost_button` | A big old coat button |
| `item_odd_sock` | A single striped sock |
| `item_bottle_cap` | A bent bottle cap |
| `item_lost_mitten` | A single knitted mitten |

## H4. Two kinds of visitor (for 0.9.11)

These use the townsfolk layout, like the AR30 patrons: 16 × 32 frames, 4 rows (facing down, right, up, left) by 4 walking frames. A single front-facing pose is fine too.

| Name | Who |
| --- | --- |
| `patron_swimmer` | A swimmer in a striped bathing suit, with a towel round the neck (Birch Point in summer) |
| `patron_skater` | A skater in a bobble hat and scarf, ice skates on (Birch Point in winter). Gliding frames instead of walking if you like |

---

Name the sheets `ar31_H1_insides.png` to `ar31_H4_visitors.png`, or split them up as you like. The lab cuts them and drops them in.
