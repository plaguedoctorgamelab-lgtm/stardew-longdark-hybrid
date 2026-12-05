# Strange Ranger: Art Request 38, Hester and Books

From the lab, 5 December 2026, for `docs/Hester and Books Spec.md`. These are all the pictures the spec's Art table asks for, plus the small pieces the lab will need to build it. The lab builds all four stages once the sheets come back, so this request comes first.

**Already in the game, so not asked for:**
- The book icons for the nine Phase 7 genres.
- The town Gazette page and the Topics page.
- The hearts.
- The library's reading-room tables and green lamps, which stay.
- Agnes's walk sheet and portraits.

It's split into six sheets.

## Rules for every sheet

The rules are the same as Art Requests 33 to 37:

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Placement:** each piece stands on the bottom middle of its cell.
- **Drafts:** big drafts are fine. A plain or transparent background is easiest.
- **Interiors:** follow the Interior Art Guide. Draw top-and-front, with contact shadows and quiet floors, on 16 × 16 tiles.
- **Spooky means cozy.** Candles, cobwebs, a black cat and fog at the window, never anything frightening. Hester's shop should look like the warmest room in town, just with more candles than is sensible.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

**The ranger** is the same as in AR35 to AR37: a tan wide-brimmed ranger hat with a dark band, shoulder-length brown hair, a brown shirt and vest with green pocket flaps, brown trousers and boots.

**The townsfolk** are as they already are in the game. Use their portraits and walk sheets as the reference.

---

## H1. Hester Quill and Margin

Hester runs Quill & Cobweb, the bookshop. She's quick, theatrical and delighted, she flirts with everyone, and she knows everyone's business. She dresses warm, not gothic-cold.

| Name | Size | What to draw |
| --- | --- | --- |
| `npc_hester` | 64 × 128 | Hester's walk sheet, like `npc_rosa` (four directions, four steps). Black lace dress, a plum shawl, dark hair piled up with a pencil through it, rings on most fingers, a cameo at the throat. In her 40s, with a lively, upright walk |
| `portrait_hester_neutral` | 64 × 64 | Her face, like the other portraits. Leaning in a little, one eyebrow up, half a smile |
| `portrait_hester_happy` | 64 × 64 | Delighted: eyes bright, a hand at her collar, mid-laugh |
| `portrait_hester_sly` | 64 × 64 | Sly: a sideways look, a finger to her lips, about to share gossip |
| `portrait_hester_flustered` | 64 × 64 | **The one that matters most.** Pink-cheeked, eyes away, one hand pushing a loose strand of hair back, the smile she's trying not to make. Caught off guard, never upset |
| `npc_margin` | 64 × 64 | Margin, Hester's cat: small, black, with green eyes and a white tip on her tail. A walk sheet at 16 × 16 a frame (four rows for down, right, up and left, four steps each) |
| `margin_sit` | 16 × 16 | Margin sitting upright, tail curled round her feet |
| `margin_sleep` | 16 × 16 | Margin curled up asleep, as a black loaf. This will sit on books, the counter and the window ledge |
| `board_pin_hester` | 16 × 16 | Hester's push-pin for the town board, deep plum with a tiny silver star, to match the other thirteen |
| `page_whos_who` | 240 × 160 | The Who's Who map redrawn with a fourteenth frame beside Quill & Cobweb on Main Street, and the library labelled as the Historical Society. Everything else the same |

## H2. Quill & Cobweb, outside

A tall, crooked, narrow building squeezed in on Main Street near the square. It's three stories, leaning just slightly, with a brass crow over the door.

| Name | Size | What to draw |
| --- | --- | --- |
| `town_quill_cobweb` | 64 × 144 | Day. Dark green clapboard with plum trim and a steep roof. A bay window full of stacked books and candles. A painted hanging sign with a quill and a little spider. The brass crow over the door. One small cobweb in the top corner of the bay. A window in the upper flat with lace curtains |
| `town_quill_cobweb_night` | 64 × 144 | The same at night: the bay window glowing warm gold and the flat's window lit. The window stays lit until midnight |
| `det_brass_crow` | 16 × 16 | The brass crow door bell on its own, in two frames: still, and beak open with a little tilt (the clack) |
| `clip_quill_cobweb` | 16 × 16 | The shop-sheet badge, like `clip_library`: a quill crossed over a small open book |

## H3. Quill & Cobweb, inside, and Hester's flat

**The shop:**

| Name | Size | What to draw |
| --- | --- | --- |
| `int_qc_tall_shelf` | 32 × 64 | A floor-to-ceiling bookshelf, crammed, with books leaning every way. Draw two versions so a wall of them doesn't repeat |
| `int_qc_ladder` | 16 × 64 | A rolling library ladder on its rail, to lean on a tall shelf |
| `int_qc_counter` | 48 × 32 | The counter: an open ledger, three candles in a brass holder, a dish of wrapped sweets, a little bell, and a space where Margin can sleep |
| `int_qc_reading_chair` | 32 × 32 | A deep wing-backed chair in faded plum velvet, with a crocheted blanket over the arm and a small side table with a candle |
| `int_qc_stair` | 32 × 48 | A narrow, creaky wooden stair going up at the back, with a short shelf of second-hand books along its side (the buy-back shelf) |
| `int_qc_bay_window` | 48 × 32 | The bay window from inside: a cushioned seat with books on it and the street beyond. Draw it once clear and once grey with fog |
| `int_qc_display_table` | 32 × 32 | A round table with books standing up on display and a small handwritten card ("Hester's Pick"; no readable words needed) |
| `int_qc_candles` | 16 × 16 | A cluster of candles of different heights on a saucer, lit. It's used all over the shop |
| `int_qc_cobweb_corner` | 16 × 16 | A small, neat cobweb for a ceiling corner. Friendly, not dusty |

**Hester's flat** is small and cluttered, under the eaves:

| Name | Size | What to draw |
| --- | --- | --- |
| `int_hf_bed` | 32 × 48 | A brass bed under the sloping ceiling, with a patchwork quilt and too many cushions |
| `int_hf_book_stacks` | 32 × 32 | Stacks of books on the floor, used as tables, one with a teacup on top |
| `int_hf_window` | 32 × 32 | A small window over Main Street with lace curtains and candles on the sill |
| `int_hf_stove` | 32 × 32 | A little iron stove with a copper kettle on it |
| `int_hf_armchair` | 32 × 32 | A worn armchair with Margin's cushion beside it |

## H4. The Humdrum Historical Society

The library building gets a new sign and a new purpose. The book shelves become archive boxes, map drawers and framed photographs, and Agnes is quietly delighted about it.

| Name | Size | What to draw |
| --- | --- | --- |
| `town_historical_society` | 112 × 128 | `town_library` exactly as it is, with a new painted sign over the door: "Humdrum Historical Society", in gold on dark green, with a small bandstand emblem (the lab can cover the words if they don't come out crisp) |
| `clip_historical` | 16 × 16 | Badge for the Research sheet: a manila folder tied with string |
| `int_hs_archive_shelf` | 32 × 48 | An old library shelf now holding labelled archive boxes, rolled papers and a ledger or two |
| `int_hs_map_drawers` | 48 × 32 | A wide wooden plan chest with shallow drawers and brass handles, one drawer open with a map inside |
| `int_hs_desk` | 48 × 32 | Agnes's desk: a brass lamp with a green shade, a card index, a magnifying glass, neat stacks of folders and a teacup |
| `int_hs_photos_wall` | 32 × 32 | A cluster of small framed sepia photographs on the wall |
| `int_hs_display_case` | 32 × 32 | A glass-topped display case with a few old things inside: a pocket watch, a badge, a letter |

**The old maps** are six framed maps for the walls, each at 32 × 24, in plain wooden frames. Each should look different at a glance:

| Name | What to draw |
| --- | --- |
| `int_map_survey_1902` | A tidy engineer's survey of the town grid, ruled lines and a compass rose, ink on yellowed paper |
| `int_map_hiking_club` | A cheerful hand-drawn hiking club map of the forest edge, dotted trails and little tree symbols, a club badge in the corner |
| `int_map_fire` | A fire map of the dark forest, with red hatched areas and a lookout tower symbol |
| `int_map_fishing` | A fishing map of Skull Lake, with depth rings and a little drawn fish |
| `int_map_creek` | The creek drawn before the footbridge, with stepping stones marked |
| `int_map_badgers` | A mostly blank map with one wavy line, and big curly writing across the middle, like the old "here be dragons" maps (no readable words needed; the lab adds them) |

## H5. Research and old photographs

| Name | Size | What to draw |
| --- | --- | --- |
| `icon_research_folder` | 16 × 16 | A manila folder tied with string, a photograph corner poking out. It's the journal tab and the item Agnes hands over |
| `page_research` | 240 × 160 | A journal page for a research folder: a cream page with a paper-clipped space for one old photograph at the top left, lines for a few paragraphs, and a small card at the bottom for Agnes's note. Sepia and brown, within the palette |

**Old photographs** are about twelve small sepia pictures, each at 64 × 48 with a white deckled border, for the folders. Draw them as old photographs: posed, slightly faded, sepia within the palette.

| Name | What to draw |
| --- | --- |
| `photo_founding` | A group of settlers in front of a half-built Main Street |
| `photo_bandstand` | The bandstand being built, men on ladders, bunting in a pile |
| `photo_old_bridge` | An old timber bridge over the creek |
| `photo_first_rangers` | Two early park rangers by a hitching rail, in old-style hats |
| `photo_survey_party` | A survey party with a tripod and theodolite in a clearing |
| `photo_homestead` | A homesteader family in front of a log cabin |
| `photo_hiking_club` | A 1930s hiking club posed on a rock with walking sticks |
| `photo_logging` | A logging crew with a huge log on a sledge |
| `photo_fire_tower` | A fire lookout tower being built, a man waving from the top |
| `photo_main_street` | Main Street long ago, a horse and cart, the general store |
| `photo_fair` | A spring fair on the square, a crowd round a cake stall |
| `photo_lake_boat` | A rowing boat on a still lake, two people in it, the far shore misty |

## H6. Books and town details

**New book covers.** These are 16 × 16 icons that sit with the existing nine genre icons.

| Name | What to draw |
| --- | --- |
| `item_book_ghost_story` | A dark blue book with a little white ghost-wisp and a candle on the cover |
| `item_book_childrens` | A small, fat, bright yellow book with a smiling sun on the cover |
| `item_book_pennywhistle_1` to `_4` | The Miss Pennywhistle Mysteries: the same design four times (a teacup with a curl of steam and a magnifying glass), in spring green, summer rose, autumn orange and winter blue |
| `item_book_plain` | A worn leather book with no title on the spine, tied with a ribbon |

**A Spend time picture,** like the fourteen in AR37, at 240 × 135:

| Name | Who and where | The moving touch |
| --- | --- | --- |
| `vig_st_hester` | Hester and the ranger behind the counter after closing, one candle lit, Margin asleep on the open ledger, books all round | The candle flame |
| `vig_qc_candlelight` | The shop by candlelight on its own, nobody in it: the tall shelves, the reading chair, the stair, every candle lit, fog at the window | The candle flames |

**Town details.** These are small pieces the lab scatters around town and the station. Draw them as ordinary details.

| Name | Size | What to draw |
| --- | --- | --- |
| `det_paper_crow` | 16 × 16 | A small origami crow folded from a printed book page |
| `det_shop_key` | 16 × 16 | An old iron door key on a plum ribbon |
| `det_chalkboard_purple` | 32 × 32 | The Percolator's sandwich board, with one extra line at the bottom in purple chalk |
| `det_returned_book` | 16 × 16 | An old, much-read book with a folded note sticking out of the cover |
| `det_candle_in_window` | 16 × 16 | A single lit candle on a windowsill |
| `det_pressed_leaf_book` | 16 × 16 | An open book with a pressed red leaf between the pages |

---

## Questions, with the lab's suggestions

1. **Where Quill & Cobweb stands.** The spec puts it on Main Street near the square. The lab suggests drawing it 64 wide and 144 tall, so it squeezes in tall and thin. The lab will make the gap for it, so it doesn't matter which buildings end up on each side.
2. **Hester's portraits.** The other townsfolk have neutral, happy, sad and surprised. The lab suggests Hester gets the four the spec names: neutral, delighted, sly and flustered. Where the game would show her sad, it shows flustered.
3. **Margin and the station cat.** The lab suggests Margin looks nothing like the pet cat: small, all black, with green eyes and a white tail tip, so she's recognisable when she turns up somewhere unexpected.
4. **Book covers.** The lab suggests keeping the nine genre icons there are now and adding only ghost story, children's, Pennywhistle and the plain book, rather than a cover for each of the 40 books.
5. **The old photographs.** The twelve subjects above are the lab's. Swap any you like.
6. **The library outside.** The lab suggests keeping the building exactly as it is with only a new sign, so the town looks the same and the change reads as a rename.

---

Name the sheets `ar38_H1_hester_margin.png` to `ar38_H6_books_details.png`, or send the pieces one by one. The lab cuts them and drops them in, then builds the spec.
