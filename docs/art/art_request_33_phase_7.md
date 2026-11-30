# Strange Ranger: Art Request 33, Phase 7, A full life

From the lab, 30 November 2026, for `docs/Phase 7 Spec.md`. This covers the spec's Art table, checked against what the game already has. **Nothing waits on it:** the lab builds with stand-ins and drops your pictures in as they come.

**Already in the game, so not asked for:**
- the reading chair, armchair, stove, bookcases and books piles
- the town benches and the square
- the pet bowls and beds
- the letter and parcel items
- the cream paper of the Log
- the ranger's thermos

It's split into five sheets, in the order the lab builds them:
- **K1** is stage one.
- **K2 and K3** are stage two.
- **K4 and K5** go with stages two and three.

## Rules for every sheet

The rules are the same as Art Requests 17 to 32:

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Placement:** each piece stands on the bottom middle of its cell.
- **Drafts:** big drafts are fine. A plain or transparent background is easiest.
- **Strange at night and magic only.**

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

**For K1 to K3,** add this line too:

> Soft and quiet, cream journal paper, pencil-and-watercolour feel kept in clean pixels.

**Sizes to compare with:** a tile is 16 × 16 and a person is 16 × 32. The townsfolk portraits are 64 × 64.

**The ranger,** for any picture they're in:
- a tan wide-brimmed ranger hat with a dark band
- shoulder-length brown hair
- a brown shirt and vest with green pocket flaps
- brown trousers and boots

They're the same person as the walking sprite, so please keep them recognisable.

---

## K1. The face and the check-in page (stage one)

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| Ranger face | `face_ranger_bright`, `_content`, `_okay`, `_tired`, `_low` | 32 × 32 each | The ranger's head and shoulders in a small round frame, to sit beside the clock. Bright: a real smile, eyes lit. Content: a calm small smile. Okay: neutral, relaxed. Tired: heavy eyelids, hat tipped back. Low: looking down, a little hunched, still gentle, never crying. **The five must read apart at this small size** |
| Thread skies | `sky_thread_clear`, `_fair`, `_cloudy`, `_drizzly`, `_stormy` | 48 × 32 each | Five little skies, like a watercolour in a field notebook: clear blue with sun; mostly blue with one cloud; grey clouds; light rain; dark clouds with a small lightning flash. Calm even at its worst |
| Thread marks | `thread_body`, `thread_mind`, `thread_heart` | 16 × 16 each | A small stamp for each: Body, a hiking boot; Mind, an open book with a leaf; Heart, two mugs side by side |
| Journal page | `journal_page` | 320 × 200 | An open notebook spread of cream paper: faint blue lines, a red margin line, a soft fold in the middle, a ribbon bookmark, slightly worn corners. **No writing**: the game writes on it |
| Day off stamp | `stamp_day_off` | 64 × 24 | A rubber stamp in green ink saying "DAY OFF", with a small tree each side, like your review stamps |
| Closed gate sign | `obj_sign_closed_today` | 32 × 32 | A wooden sign on a post, hung on the park gate: "CLOSED TODAY", with a small sun painted beside the words |

## K2. The weekly page (stage one)

Twelve small pictures, three a season, to sit above the week's quote like a calendar picture. 96 × 64 each, the same frame on all twelve: a thin cream border with rounded corners.

| Season | Names | What to draw |
| --- | --- | --- |
| Spring | `week_spring_1` to `_3` | A robin on a fence post in the rain; violets by a melting snowbank; a kettle and two mugs on a porch rail at dawn |
| Summer | `week_summer_1` to `_3` | A canoe pulled up on a quiet beach; fireflies over a meadow at dusk; a hammock between two pines |
| Autumn | `week_autumn_1` to `_3` | A stack of books and an apple by a window with red leaves outside; a path through golden birches; a pot of soup on a stove |
| Winter | `week_winter_1` to `_3` | Snow falling on the ranger station's roof at night; a mug of cocoa by a frosty window; animal tracks across a snowy clearing |

## K3. The vignettes (stage two)

The still pictures shown while the ranger passes time quietly. 240 × 135 each (half the screen; the game shows it larger). **Each one is a still picture.** The lab adds its one small moving touch in the game (a flicker, falling snow, ripples, a wag), so just draw it at a nice moment. If you'd like to draw the moving thing yourself, send it as a separate little strip of 2 to 4 frames alongside.

The ranger is seen from a little way off, side or back on, so their face is small.

| Name | What to draw | The moving touch |
| --- | --- | --- |
| `vig_read_stove` | The ranger in the reading chair by the station's woodstove, a book open, a mug on the floor | The fire |
| `vig_porch` | The ranger sitting on the station porch step at golden hour, the park beyond | Leaves stirring |
| `vig_lakeshore` | The ranger sitting on a log at the lakeshore, looking out over still water | Ripples |
| `vig_meadow` | The ranger lying back in a meadow of wildflowers, hat over their face | Grass swaying |
| `vig_sit_quietly` | The ranger sitting cross-legged on a flat rock by a stream, eyes closed, very calm | A soft light that grows and shrinks (the lab draws this) |
| `vig_cooking` | The ranger at the station stove stirring a pot, a cutting board with vegetables | Steam |
| `vig_letters` | The ranger at the desk by a window writing a letter, an envelope and a lamp | The lamp's glow |
| `vig_shower` | The station's little shower room: a towel on a hook, steam, boots by the door. **The ranger isn't shown**, only the warm, steamy room | Steam |
| `vig_swim` | The ranger floating on their back in a summer lake, trees all round | Ripples |
| `vig_stretch` | The ranger stretching on the porch in the early morning, arms up | Morning mist |
| `vig_pet_play` | The ranger tossing a ball for the dog in the station yard | The dog's tail |
| `vig_pet_walk` | The ranger and the dog walking a forest path away from us | The trees' shadows |
| `vig_supper_friend` | Supper at a kitchen table in Humdrum: the ranger and a friend (seen from behind, so it could be anyone), a pie, warm window light | Candlelight |
| `vig_town_green` | The town green on a rest day: a bench, a few townsfolk at a picnic blanket, bunting | Bunting stirring |
| `vig_winter_window` | The ranger with a mug of cocoa looking out of the station window at falling snow | Falling snow |
| `vig_campfire` | The ranger at a small campfire under the stars, a bedroll beside it | The fire |

## K4. The handbook and the journal (stage two)

"Looking After Yourself: A Ranger's Handbook", an old park service pamphlet.

| Piece | Name | Size | What to draw |
| --- | --- | --- | --- |
| Cover | `handbook_cover` | 128 × 160 | A worn green pamphlet cover with the park emblem (the compass with the eye) and the title in hand-lettered caps: LOOKING AFTER YOURSELF, and underneath, A RANGER'S HANDBOOK |
| Small drawings | `handbook_body`, `_mind`, `_heart`, `_low_day`, `_day_off`, `_welcome` | 48 × 48 each | Little ink-and-colour drawings, like a vintage pamphlet: a boot and a bowl of stew; a book and a pine branch; two mugs; a warm window at night; a hammock; a ranger's hat on a peg |
| Handbook item | `item_handbook` | 16 × 16 | The pamphlet, small, for the backpack |
| Journal item | `item_ranger_journal` | 16 × 16 | A brown leather notebook with an elastic band and a pencil tucked in |

## K5. Things to hold, give and find (stages two and three)

Item icons, 16 × 16 each, like the other backpack items, unless a size is given.

| Name | What to draw |
| --- | --- |
| `item_book_mystery`, `_romance`, `_adventure`, `_poetry`, `_folk_tales`, `_nature`, `_local_history`, `_cookbook`, `_how_to` | Nine closed books, one per kind, each a different colour with a tiny cover picture: a magnifying glass; a heart; a mountain; a feather pen; a fox; a leaf; a little town; a spoon; a hammer and saw |
| `item_packed_lunch` | A lunch tin or a cloth bundle tied with string, a sandwich peeking out |
| `item_cookies_note` | A plate of cookies under a cloth with a folded note on top |
| `item_jam_jar` | A jar of red jam with a gingham cloth lid |
| `item_loaf` | A round loaf of bread |
| `item_wildflower_bunch` | A small bunch of wildflowers tied with string |
| `item_care_package` | A brown paper parcel tied with string, a "FRAGILE: COCOA" label |
| `item_letter_home` | A blue envelope with a stamp and a little drawn heart on the flap |
| `item_knitted_scarf` | A striped knitted scarf |
| `item_knitted_hat` | A knitted hat with a bobble |
| `item_wool_socks` | A pair of thick wool socks |
| `item_cocoa_tin` | A tin of cocoa |
| `item_walking_stick` | A carved walking stick |
| `item_pet_ball` | A worn tennis ball |
| `item_tug_toy` | A knotted rope tug toy |
| `obj_free_library` (16 × 32) | A little free library box on a post: a tiny house with a glass door and books inside, painted green |
| `obj_porch_chair` (16 × 24) | A wooden porch rocking chair with a cushion |
| `obj_wash_basin` (16 × 24) | A cabin wash basin: an enamel bowl and jug on a little wooden stand, a towel hanging |
| `obj_station_shower` (16 × 32) | A small wooden shower stall with a striped curtain |
| `obj_porch_gift` (16 × 16) | A covered basket on a doorstep with a note tucked under the handle (for things left on the porch) |

---

Name the sheets `ar33_K1_face.png` to `ar33_K5_things.png`, or split them up as you like. The lab cuts them and drops them in.
