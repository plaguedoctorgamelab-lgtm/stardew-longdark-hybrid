# Strange Ranger: Art Request 36, Moose & Beaver

From the lab, 2 December 2026, for `docs/Moose & Beaver Spec.md`. Moose & Beaver joins Phase 7 as its last part, **7d**. The lab starts building it when these sheets come back.

**Where it goes:** at the east end of Humdrum's main road, just inside the park gate, across the road from the carpentry. It's the first building you pass coming into town from the park and the last going home, so at night it's the beacon on the way back.

**Already in the game, so not asked for:** pancakes, oat porridge, coffee, hot chocolate, the packed lunch and the bench outside. Moose & Beaver serves these with the pictures they already have.

It's split into six sheets.

## Rules for every sheet

The rules are the same as Art Requests 33 to 35:

- **Style:** the bright palette, a one-pixel dark outline, and light from the top left.
- **Placement:** each piece stands on the bottom middle of its cell.
- **Drafts:** big drafts are fine. A plain or transparent background is easiest.
- **Strange at night and magic only.** Moose & Beaver isn't strange at all. It's the warm, ordinary light at the edge of town.

**Style line, at the start of every prompt:**

> True pixel art, crisp hard-edged pixels on an exact grid, every pixel a solid square, no anti-aliasing, no blur, no gradients, warm cozy 16-bit farming game style, bright cheerful palette, mid-century national park poster and scout patch feel, light from the top left.

**Murray and Bev** are original mascots, not based on any real brand:
- **Murray the Moose:** tall, kindly and a bit goofy, with a red scarf and a big grin.
- **Bev the Beaver:** small, cheerful and busy, in a little apron, often holding a beaver tail pastry or a spatula.

Keep them the same in every picture. The restaurant's colours are warm wood, cream, deep red and forest green, with a maple-leaf touch.

**The ranger** is the same as in AR35: a tan wide-brimmed ranger hat with a dark band, shoulder-length brown hair, a brown shirt and vest with green pocket flaps, brown trousers and boots.

---

## P1. The building

Drawn like the other town buildings, from the same three-quarter view.

| Name | Size | What to draw |
| --- | --- | --- |
| `town_moose_beaver` | 128 × 112 | A low wooden roadside restaurant with big front windows, a covered door, a chimney, and a tall neon sign on a post showing Murray and Bev with "MOOSE & BEAVER". A strip of gravel lot in front. By day the neon is off and the windows show a pale blue sky |
| `town_moose_beaver_night` | 128 × 112 | The same building at night: the neon sign glowing red and green, the windows golden and bright. The brightest, warmest light in town |
| `town_mascot_statue` | 32 × 48 | A carved wooden statue of Murray standing with Bev on his shoulder, both waving, on a log base. Chainsaw-carved, painted a little |

## P2. Inside

The room is built from pieces, like the other shops. Wood floor and walls are already in the game.

| Name | Size | What to draw |
| --- | --- | --- |
| `int_mb_booth` | 32 × 32 | A wooden booth for two: two high-backed benches with red seats facing each other across a small table, seen from the side |
| `int_mb_counter` | 64 × 32 | A long wooden counter with a cream top, a napkin holder, a sugar jar and three red stools in front |
| `int_mb_rotisserie` | 32 × 32 | A glass rotisserie cabinet with golden chickens on spits. **Two frames** (the spits turned a little) so the lab can turn it |
| `int_mb_menu_board` | 48 × 32 | A wall menu board with Murray and Bev in the top corners and rows of small chalk lines (no readable words needed) |
| `int_mb_coat_rack` | 16 × 32 | A wooden coat rack with one scarf |
| `int_mb_coat_rack_winter` | 16 × 32 | The same rack heaped with parkas and toques |
| `int_mb_farm_photo` | 16 × 16 | A framed photo of a farm: a red barn and green fields. **Two versions** (a dairy with cows, and an orchard) |
| `int_mb_sourcing_sign` | 16 × 16 | A small framed sign with a leaf and a few lines of writing, for "where our food comes from" |
| `int_mb_tip_jar` | 16 × 16 | A glass jar with a few coins and bills and a little paper label |
| `int_mb_window` | 32 × 32 | A big restaurant window, sky-blue glass, with a red-checked half curtain |
| `int_mb_window_steamed` | 32 × 32 | The same window in winter, fogged white at the edges, with a little heart drawn in the fog |

## P3. People and mascots

The two counter people are simple: a walk sheet and two faces each, like the other townsfolk. They aren't dateable.

| Name | Size | What to draw |
| --- | --- | --- |
| `npc_mb_day` | 64 × 128 | The day manager: cheerful and organised, a red Moose & Beaver polo, a name badge, a pencil behind the ear. A walk sheet like `npc_rosa` (four directions, four steps) |
| `npc_mb_night` | 64 × 128 | The night cook: quiet and kind, a white cook's apron over a green shirt, a knit toque, sleeves rolled up. Same layout |
| `portrait_mb_day_neutral`, `portrait_mb_day_happy` | 64 × 64 | The day manager's face, like the other portraits |
| `portrait_mb_night_neutral`, `portrait_mb_night_happy` | 64 × 64 | The night cook's face |
| `mascot_murray` | 48 × 64 | Murray the Moose, full length, waving. Used on the menu, cups and posters |
| `mascot_bev` | 32 × 48 | Bev the Beaver, full length, holding up a beaver tail pastry |

## P4. The menu

Food icons at 16 × 16, like the other foods. A Moose & Beaver touch (a red-and-green paper tray, wrapper or cup) where it fits.

| Name | What to draw |
| --- | --- |
| `item_poutine` | Fries, cheese curds and brown gravy in a red-checked paper tray |
| `item_beaver_tail` | A flat oval fried pastry dusted with cinnamon sugar |
| `item_beaver_tail_maple` | The same pastry with a maple glaze |
| `item_rotisserie_chicken` | A golden quarter chicken with fries on a plate |
| `item_breakfast_sandwich` | Egg and back bacon on a bun, half wrapped in paper |
| `item_split_pea_soup` | A bowl of green-gold soup with a slice of bread |
| `item_tourtiere` | A slice of golden meat pie |
| `item_chicken_wrap` | A wrap cut in half, in paper |
| `item_butter_tart` | A small tart with a glossy brown filling |
| `item_nanaimo_bar` | A three-layer square: chocolate base, yellow custard middle, chocolate top |
| `item_tea` | A Moose & Beaver paper cup with a tea tag over the side |
| `item_maple_taffy` | Maple taffy rolled on a stick over a bit of snow (late winter special) |
| `item_beaver_tail_strawberry` | The pastry topped with strawberries (summer special) |
| `item_pumpkin_soup` | A bowl of orange soup with a swirl of cream (autumn special) |
| `item_mb_bag` | A brown paper to-go bag with Murray and Bev on it, top folded over |
| `item_mb_mug` | A cream mug with Murray and Bev on it (the one the ranger can buy) |

## P5. The seasonal gifts

Sixteen small collectibles, four per season, at 16 × 16. Each set should look like a set.

| Season | Names | What to draw |
| --- | --- | --- |
| Spring: Murray and Bev's Spring Thaw | `gift_spring_1` to `gift_spring_4` | Enamel pins: Murray with a crocus, Bev with a tulip, Murray with a robin on his antler, Bev with a trillium |
| Summer: The Summer Paddle | `gift_summer_1` to `gift_summer_4` | Little figurines: Bev in a canoe, Murray fishing, the two at a campfire, Bev with a beaver tail |
| Autumn: Harvest Days | `gift_autumn_1` to `gift_autumn_4` | Drinking glasses printed with falling leaves: a maple leaf, an oak leaf, a birch leaf, and Murray kicking up leaves |
| Winter: Bev's Big Winter Bake | `gift_winter_1` to `gift_winter_4` | Knitted ornaments in toques: Murray, Bev, a gingerbread moose, a tiny beaver tail with a bow |

And the shelf that shows them at home:

| Name | Size | What to draw |
| --- | --- | --- |
| `furniture_gift_shelf` | 64 × 32 | A wall shelf for the station: four short wooden shelves, one per season, each with a tiny painted label (a flower, a sun, a leaf, a snowflake). Empty: the lab puts the gifts on it |

## P6. Posters and the booth at night

| Name | Size | What to draw |
| --- | --- | --- |
| `poster_mb_spring` | 32 × 48 | The window poster for Spring Thaw: Murray and Bev among spring flowers |
| `poster_mb_summer` | 32 × 48 | The Summer Paddle: Murray and Bev in a canoe on a blue lake |
| `poster_mb_autumn` | 32 × 48 | Harvest Days: Murray and Bev in a pile of orange leaves |
| `poster_mb_winter` | 32 × 48 | Bev's Big Winter Bake: Bev in a toque with a tray of pastries, Murray in his scarf |
| `vig_mb_booth_night` | 240 × 135 | A vignette like K3 and M1: the ranger in a window booth at night, seen from a little behind and to the side, a plate of poutine and a mug of hot cocoa on the table. Snow falling past the big window, the neon sign's red and green glow on the glass, the warm counter behind. The lab adds the moving touch (the falling snow) |

---

Name the sheets `ar36_P1_building.png` to `ar36_P6_posters.png`, or send the pieces one by one as you did for AR35. The lab cuts them and drops them in.
