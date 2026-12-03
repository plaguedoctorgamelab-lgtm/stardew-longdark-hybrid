# Strange Ranger: Art Request 37, Talking and Favors

From the lab, 3 December 2026, for `docs/Talking and Favors Spec.md` (stages 1 to 5, built as 0.10.11 to 0.10.13). Everything here is already in the game with placeholder pictures, so nothing waits on these sheets: each piece goes in as it comes back.

**Already in the game, so not asked for:** the townsfolk's walk sheets and portraits (except Dot's), the post office counter and pigeonholes, the town notice board, the emotes, the full and empty hearts, the item icons for parcels and lost things.

It's split into eight sheets.

## Rules for every sheet

The rules are the same as Art Requests 33 to 36:

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Placement:** each piece stands on the bottom middle of its cell.
- **Drafts:** big drafts are fine. A plain or transparent background is easiest.
- **Strange at night and magic only.** Talking and favors are warm and everyday. Even the town's odd little details should look perfectly ordinary in a picture.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

**The ranger** is the same as in AR35 and AR36: a tan wide-brimmed ranger hat with a dark band, shoulder-length brown hair, a brown shirt and vest with green pocket flaps, brown trousers and boots.

**The townsfolk** are as they already are in the game. Use their portraits and walk sheets as the reference, so everyone looks like themselves.

---

## T1. Dot Fairweather and the post office

Dot is the town's postmistress, in her 60s: precise, cheerful and tidy, humming as she works. She keeps the corner grocery downstairs too. She replaces the old grocer's pictures.

| Name | Size | What to draw |
| --- | --- | --- |
| `npc_dot` | 64 × 128 | Dot's walk sheet, like `npc_rosa` (four directions, four steps). Neat grey bun with a pencil in it, half-moon glasses on a chain, a navy cardigan over a crisp white blouse, a small postal badge, sensible shoes |
| `portrait_dot_neutral`, `portrait_dot_happy` | 64 × 64 | Dot's face, like the other portraits. Happy: humming, eyes closed, a little smile |
| `int_post_parcel_shelf` | 48 × 32 | A wooden shelf behind the counter with three cubbyholes. Empty: the lab puts the parcels in it |
| `int_post_sorting_desk` | 48 × 32 | The sorting room's slanted desk, with letter trays, a rubber-stamp carousel and a cup of tea |
| `int_post_mail_sacks` | 32 × 32 | Two canvas mail sacks slumped against each other, one tied, one open with envelopes peeking out |
| `int_post_scales` | 16 × 16 | Old brass postal scales with a small parcel on one pan |
| `obj_parcel_cubby` | 16 × 32 | Outside, by the post office door: a small wall locker of brass-fronted cubbies, one with a key in it |
| `obj_post_box` | 16 × 32 | A red post box on a short post, with a little slot and a collection-times plate |
| `item_parcel_small`, `item_parcel_medium`, `item_parcel_large` | 16 × 16 | Brown-paper parcels tied with string, in three sizes. They should read as parcels from the door of the room |

## T2. Waving and signs

| Name | Size | What to draw |
| --- | --- | --- |
| `ranger_wave` | 64 × 128 | The ranger raising a hand and calling out. Four directions (rows: down, right, up, left), two frames each (hand half up, hand up) |
| `emote_wave` | 16 × 16 | A small raised hand, for a townsperson or visitor waving back |
| `sign_news` | 16 × 16 | A cream speech bubble with three dots: someone has news |
| `sign_favor` | 16 × 16 | A small wicker basket with a red cloth: someone would like a favor |
| `sign_thanks` | 16 × 16 | A small red heart with a ribbon: a thank-you, or a gift |
| `sign_odd` | 16 × 16 | A curly question mark, a little purple: something odd they want to tell you |

The signs float over people's heads, so they need a clear outline that reads against town ground and sky.

## T3. The Who's Who and the welcome tokens

| Name | Size | What to draw |
| --- | --- | --- |
| `page_whos_who` | 240 × 160 | A hand-drawn sketch map of Humdrum on cream paper, in brown ink with a little watercolour: Main Street, the square and bandstand, the creek and footbridge, the caravan under the willow. Thirteen small empty frames placed around it, one beside each home or shop. The mayor's handwriting at the top (no readable words needed) |
| `page_whos_who_frame` | 24 × 28 | One frame on its own, empty, so the lab can put a face in it |
| `token_coffee_voucher` | 16 × 16 | A paper coffee voucher with a little cup stamped on it (Wren) |
| `token_plate` | 16 × 16 | A wrapped plate of tamales in a checked cloth (Rosa) |
| `token_library_card` | 16 × 16 | A small library card with a stamp (Agnes) |
| `token_sighting_form` | 16 × 16 | A folded form with boxes, and a crayon bigfoot in the corner (Pip) |
| `token_cubby_key` | 16 × 16 | A small brass key on a red tag (Dot) |
| `token_spare` | 16 × 16 | A small wrapped gift with a paper tag, for whoever else gives one |

## T4. Boards, Topics and the Gazette

| Name | Size | What to draw |
| --- | --- | --- |
| `obj_town_board` | 48 × 48 | The town notice board as a real cork board on two posts with a little roof. Empty: the lab pins the notes on it |
| `board_note` | 16 × 16 | One paper note, slightly curled, pinned at the top |
| `board_pins` | 16 × 16 each | Thirteen push-pins, one colour per townsperson: Wren coffee brown, Rosa red, Teo orange, Marge forest green, Nell rock grey, Agnes navy, Bev pink, Gus pine yellow, Sol sky blue, Mayor Pruitt gold, Esme purple, Pip lime, Dot post-office red with white |
| `page_topics` | 240 × 160 | A notebook page frame for Topics: lined cream paper with a ribbon bookmark and small tabbed headings down the side (places, people, things mentioned, odd things), left blank for the lab's text |
| `page_gazette` | 240 × 160 | The Humdrum Gazette: a one-page small-town newspaper, a masthead with a little bandstand drawing, three columns of grey lines, a box for classifieds. No readable words needed except a masthead the lab can cover |

## T5. Hearts

Drawn to match the existing `ui_heart_full` and `ui_heart_empty`, so all of them sit together in one row.

| Name | Size | What to draw |
| --- | --- | --- |
| `ui_heart_quarter` | 8 × 8 | A heart filled a quarter, from the left |
| `ui_heart_half` | 8 × 8 | Half filled |
| `ui_heart_three` | 8 × 8 | Three quarters filled |
| `ui_heart_locked` | 8 × 8 | Redrawn to match: an empty heart with a tiny padlock, for slots 9 and 10 before dating |

## T6. Spend time pictures

Fourteen still pictures like the Moose & Beaver booth (`vig_mb_booth_night`), at 240 × 135, each showing the ranger and one townsperson together at that person's best spot. The lab adds one moving touch to each (named in the last column). Warm and quiet. Nobody is looking at the viewer.

| Name | Who and where | The moving touch |
| --- | --- | --- |
| `vig_st_wren` | Wren and the ranger on the Percolator's back step after closing, two mugs, the alley lamp on | Steam from the mugs |
| `vig_st_rosa` | Rosa at Casa Luna's kitchen table after the dinner rush, plates pushed aside, her feet up on a chair | The pot simmering on the stove |
| `vig_st_teo` | Teo and the ranger sitting on the creek footbridge late, legs over the edge, a guitar across Teo's knees | The creek's ripples in the moonlight |
| `vig_st_marge` | Marge and the ranger walking a hillside trail, seen from behind, Marge a step ahead with walking poles | Grass moving in the wind |
| `vig_st_nell` | Nell and the ranger on the outfitters' flat roof at dusk, a coil of rope, the valley beyond | Birds crossing the sky |
| `vig_st_agnes` | Agnes and the ranger at a reading-room table among archive boxes and green lamps | Dust drifting in the lamp light |
| `vig_st_bev` | Bev and the ranger over tea in the gift shop's back room, shelves of stock, a plate of biscuits | Steam from the teapot |
| `vig_st_gus` | Gus at his workbench planing a board, the ranger on a stool watching, shavings everywhere | Shavings curling off the plane |
| `vig_st_sol` | Sol at an easel by the creek, the ranger sitting on the bank, a half-done painting of trees | Leaves drifting down |
| `vig_st_lyle` | Mayor Pruitt and the ranger sitting on the bandstand steps, the square in front of them, his hat on his knee | Bunting stirring in the breeze |
| `vig_st_esme` | Esme and the ranger on the caravan steps under the willow at dusk, a little lantern between them | The willow's fronds swaying |
| `vig_st_pip` | Pip and the ranger on the square's bench in late afternoon, Pip showing a notebook full of drawings | Pip's swinging feet |
| `vig_st_dot` | Dot and the ranger in the post office sorting room after closing, Dot sitting on a mail sack, letters in trays | Dot's pencil tapping |
| `vig_st_trip` | A park trip: the ranger and a friend seen from behind, walking a forest trail toward a bright clearing. Keep the friend simple and generic, so the lab can use it for anyone | Light through the leaves |

## T7. Postcards, the Hour and new items

**Postcards** are small framed pictures at 16 × 16 (in the pack and pinned on walls), each a scenic view in a white border, like a real postcard.

| Name | What to draw |
| --- | --- |
| `pc_kettle_pond` | Kettle Pond, round and still, ringed by pines |
| `pc_outlook` | The rocky outlook over the valley |
| `pc_old_cabin` | The old ranger cabin in the woods |
| `pc_static_tower` | The Static Tower, a fire lookout on a hill |
| `pc_river_landing` | The river landing with a canoe pulled up |
| `pc_logging_camp` | The old logging camp's bunkhouse and rails |
| `pc_beaver_ponds` | Beaver ponds with a lodge and a dam |
| `pc_lantern_night` | Lanterns floating on the creek at night |
| `pc_midsummer` | The square dressed for Midsummer |
| `pc_samhain` | Pumpkins on the bandstand steps |
| `pc_big_foot_supper` | The Big Foot Supper's long table under string lights |

| Name | Size | What to draw |
| --- | --- | --- |
| `vig_humdrum_hour` | 240 × 135 | The ranger by a radio at night, by the station stove or a campfire, a mug in hand, listening. The lab drifts the show's lines up over it |
| `item_camp_radio` | 16 × 16 | A small battered camp radio with a carry handle and an antenna |
| `item_wild_mint` | 16 × 16 | A handful of wild mint tied with grass |
| `item_cedar_bough` | 16 × 16 | A fallen cedar bough, flat sprays of green |
| `item_bunting` | 16 × 16 | A parcel of festival bunting, triangles of pink spilling out |
| `item_weathervane` | 16 × 16 | A copper fox weathervane on its arrow |
| `item_copper_fox` | 16 × 16 | A small copper fox ornament, sitting up, for a mantel |
| `map_rumor_label` | 32 × 8 | A pencil-drawn label tag, like a note on a map, left blank for a name |

## T8. Town details

Small pieces the lab scatters around town and in the shops, some only at certain times. Draw them all the same way, as ordinary details.

| Name | Size | What to draw |
| --- | --- | --- |
| `det_hat_on_bench` | 16 × 16 | A gentleman's hat sitting on a bench seat |
| `det_grey_cat` | 16 × 16 | A grey cat curled up asleep, and a saucer of milk beside her |
| `det_bicycle` | 16 × 32 | A bicycle leaning on a fence |
| `det_flower_box` | 16 × 16 | A window flower box of red geraniums |
| `det_hopscotch` | 32 × 32 | Chalk hopscotch on the ground |
| `det_newspaper_bundle` | 16 × 16 | A tied bundle of newspapers on a step |
| `det_glove_on_fence` | 16 × 16 | One lost glove on a fence post |
| `det_footprints` | 32 × 16 | A short row of faint boot prints, as if in dew or frost |
| `det_small_raincloud` | 32 × 32 | A small grey cloud with a little rain falling under it, like weather on a map |
| `det_snow_globe` | 16 × 16 | A snow globe with a tiny town inside, snow swirling |
| `det_pressed_leaf` | 16 × 16 | A pressed autumn leaf on a square of paper |
| `det_book_on_shelf` | 16 × 16 | A single library book lying flat on a shelf, a ribbon bookmark hanging out |
| `det_cups_in_a_row` | 32 × 16 | A row of four coffee cups on a counter, each with a name written on it |
| `det_puddle` | 16 × 16 | A rain puddle reflecting the sky |
| `det_leaves_pile` | 16 × 16 | A small pile of raked leaves |
| `det_weathervane_roof` | 16 × 16 | A copper fox weathervane on a rooftop ridge |

---

## Questions, with the lab's suggestions

1. **Dot's look.** The lab suggests a navy cardigan and half-moon glasses, so she reads as the postmistress at a glance. Or would you like her to keep something of the old grocer's look?
2. **The Spend time pictures.** Fourteen is a lot. The lab suggests drawing them in two sheets of seven, starting with the people play testers meet first: Wren, Rosa, Teo, Bev, Agnes, Pip and the mayor.
3. **The wave.** The lab suggests one ranger wave and a single `emote_wave` for everyone else, rather than a wave frame for every townsperson's sheet.
4. **Postcards.** The lab suggests real-postcard framing (a white border) so they read as postcards when pinned on a wall.
5. **The town board.** The lab suggests replacing the current board with the cork board on posts, so the station board and town board match.

---

Name the sheets `ar37_T1_dot_post_office.png` to `ar37_T8_town_details.png`, or send the pieces one by one as you did for AR35 and AR36. The lab cuts them and drops them in.
