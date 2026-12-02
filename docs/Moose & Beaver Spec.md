# Strange Ranger: Moose & Beaver Spec

Dec 2, 2026 · @Mark

Moose & Beaver is a small, friendly Canadian roadside chain restaurant on the edge of Humdrum, open 24 hours, where the ranger can always get a cheap, ethically sourced breakfast, lunch or supper, to eat in or take away. It is built in phase 7, stage one.

## Goal

Sometimes a highway restaurant at night is the coziest place in the world. Moose & Beaver gives the ranger somewhere that is always open, always warm and always affordable, so a proper meal is never out of reach, even after a late return from the backcountry or on a busy day.

**The scene that proves it:** at 3 am after a three-night trip, the ranger walks in from the snow. The neon sign hums, the night cook says "The usual?", and a plate of poutine and a hot cocoa arrive at the window booth while the snow keeps falling outside.

**Not evil.** There is no corporate villain, no greed plot and no threat to anyone. The diner and café in town are its friends, not its rivals. It is simply reliable, kind and always open.

## The place

- **Location:** on the outskirts of Humdrum, on the road out of town. Near enough to walk to from the station and the gate; the lab picks the exact spot from the town map.
- **Outside:** a low wooden building with big windows, a glowing neon sign of Murray and Bev, a gravel lot, a bench by the door and a carved wooden statue of the two mascots that people stop to pose with.
- **Inside:** wooden booths, a long counter with stools, a rotisserie turning behind the counter, a menu board, a coat rack (full of parkas in winter), a few framed photos of local farms and a small sign about where the food comes from.
- **At night:** the brightest, warmest light on the edge of town. It should be visible from the road and feel like a beacon coming home.

## The mascots

- **Murray the Moose:** tall, kindly and a bit goofy, with a scarf and a big grin.
- **Bev the Beaver:** small, cheerful and busy, often holding a beaver tail pastry or a spatula.

They appear on the sign, the menus, cups, napkins, the statue and a mug the ranger can buy. Original designs, not based on any real brand or mascot.

## Hours and people

- **Open 24 hours, every day,** including the ranger's day off, festivals and storms.
- **Two counter people,** simple NPCs with light, warm dialogue (not dateable, no heart events):
  - **the day manager,** cheerful and organized, who knows the regulars by name;
  - **the night cook,** quiet and kind, who learns the ranger's usual order after a few late visits and asks "The usual?".
- **Regulars:** a few townsfolk who drop in at their own times (an early-morning coffee drinker, a late-night trucker, a family on weekends), so the place feels lived in.

## The menu

The cheapest proper meals in the game. The lab sets exact prices below the diner and café in town, using the existing food economy.

| Dish | When | Notes |
| --- | --- | --- |
| Poutine | Any time | Fries, cheese curds and gravy. The signature dish |
| Beaver tails | Any time | Fried pastry with cinnamon sugar or maple. A treat |
| Rotisserie chicken | Lunch and supper | Quarter or half, with fries or salad. The other signature dish |
| Pancakes with maple syrup | Breakfast |  |
| Breakfast sandwich | Breakfast | Egg and back bacon on a bun; good to go |
| Porridge with berries | Breakfast |  |
| Split pea soup | Lunch and supper | With bread |
| Tourtière slice | Lunch and supper | Meat pie |
| Chicken wrap | Lunch | Good to go |
| Butter tart | Any time |  |
| Nanaimo bar | Any time |  |
| Coffee, tea, hot cocoa | Any time |  |

**Seasonal specials:** one or two per season, such as maple taffy on snow in late winter, strawberry beaver tails in summer or pumpkin soup in autumn.

**To go:** any meal can be taken as a packed lunch for the trail, in a Moose & Beaver paper bag.

## Ethically sourced

Shown gently, never lectured:

- a small framed sign by the counter about local farms and fair suppliers;
- framed photos of the farms on the walls;
- now and then, a townsperson who supplies the restaurant mentions it in passing ("Those curds are from our place").

No menu item is presented as a moral choice. It is simply good food made decently.

## How it fits the game

**In A full life (phase 7):**

- Every dish counts as a proper meal for Body, except beaver tails, butter tarts, Nanaimo bars and drinks on their own, which are treats.
- Eating there with someone counts for Heart, like any shared meal.
- To-go meals count as packed lunches.
- It is open on the ranger's day off, and walking there counts as a short outing on the town side of the gate.
- Possible evening journal moments: "Poutine at 3 am. No regrets."

**In Just the job:** dishes restore energy and give modest buffs, like any other meal.

**In both modes:** dishes restore energy, the mug is a decoration, and the place never closes.

## Small touches

- The night cook learns the ranger's usual after about three late visits.
- A buyable Moose & Beaver mug for the station shelf.
- In winter, the windows steam up and the coat rack fills.
- On a stormy night, a line such as "The whole town seems to be here, waiting out the weather."
- A tip jar on the counter.

## Seasonal promotions and gifts

Each season, Moose & Beaver runs a promotion with a small set of collectible gifts, like the promotional mugs and toys people keep for years.

- **One promotion per season,** with a theme, a window poster and a line on the menu board.
- **Four gifts per season,** sixteen a year. Starting ideas, for the lab to refine:

| Season | Promotion | Gifts |
| --- | --- | --- |
| Spring | Murray and Bev's Spring Thaw | Enamel pins of Murray and Bev with spring flowers |
| Summer | The Summer Paddle | Small figurines: Bev in a canoe, Murray fishing, both at a campfire, Bev with a beaver tail |
| Autumn | Harvest Days | Glasses printed with falling leaves, one design each |
| Winter | Bev's Big Winter Bake | Knitted ornaments or tiny plushes in toques |

- **How you get one:** a gift comes with a proper meal, at most one per day, and **it's a surprise** which one you get. You never get one you already have this season, so a set takes only four meals, and the surprise stays without becoming a hunt.
- **When a season's set is complete,** the counter person says something warm ("You've got the whole set! Murray would be proud"), and no more gifts are handed out until next season.
- **Displayed at home:** a shelf at the station shows the gifts collected, so they become decoration and a quiet record of the ranger's years.
- **Nothing is ever lost:** any gifts missed in a season come back the same season next year.
- **No other rewards:** a full set unlocks nothing. It just looks nice on the shelf.
- **Both modes:** promotions run the same in A full life and Just the job.

## Data and tuning

- A `restaurants` row for Moose & Beaver (location, hours, NPCs).
- Menu rows in the food tables: dish, meal windows, price, energy restored, proper meal or treat, to-go allowed, Just the job buff, season.
- Tuning: prices (below the town diner and café), energy per dish, the usual-order threshold (about 3 late visits), and special rotation.

## Art

For the lab's phase 7 art request: the exterior with neon sign (day and night), the interior with booths, counter and rotisserie, the carved mascot statue, the two counter people, Murray and Bev mascot art, menu icons for each dish, the to-go bag, the mug, a vignette of the ranger in a window booth at night, four seasonal promotion posters, the sixteen promotional gifts, and the display shelf at the station.

## Tests

- The restaurant is open at every hour of every day, including days off, festivals and storms.
- Every menu item is cheaper than the town diner and café equivalent.
- Proper meals count as meals in A full life; treats do not.
- To-go meals count as packed lunches.
- Buffs appear only in Just the job.
- The night cook offers "The usual?" only after the threshold is reached.
- Old saves load with the restaurant present and working.
- A gift is never a duplicate within a season, at most one is given per day, and none are given once the set is complete.
- Missed gifts are offered again the same season next year.
- A full set unlocks nothing.

## Play checklist

- [ ] Does walking in at night feel like coming home?
- [ ] Is it ever the obvious only choice, so other places feel pointless? It shouldn't be.
- [ ] Do the prices feel cheap without breaking the economy?
- [ ] Do Murray and Bev make you smile?
- [ ] Does it ever feel corporate or cynical? It shouldn't.
