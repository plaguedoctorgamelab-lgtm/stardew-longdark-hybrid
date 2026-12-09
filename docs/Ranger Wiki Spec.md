# Strange Ranger: Ranger Wiki Spec

Dec 9, 2026 · the lab

A reference for everything in the game, served from this machine. It is a wiki you can browse: one page per thing, info boxes, category lists, search and a navigation bar, in the spirit of the Stardew Valley and Long Dark fan wikis. Spoilers sit in clearly marked sections that stay shut until you open them.

## Goal and scope

When a question comes up in play or design, such as "what does Bev like?", "where do cattails grow?" or "what's in the Lantern Night stall?", the answer should be one click away. It should match the current build exactly and never fall out of date.

**The scene that proves it.** Mark is testing on the laptop and wonders what mushrooms are good for. On his phone he opens `http://192.168.50.209:8080/wiki` and types "mush". The Mushrooms page shows their picture, season, where they grow, what they sell for and what uses them: Mushroom toast and the mushroom lantern. A shut red bar reads "Spoiler: magic". He leaves it shut.

**Done when:**

- every item, food, recipe, crop, forage plant, animal, bird, creature, townsperson, shop, place, site, festival, job, book, skill, furniture piece and clothing piece in the game data has a page or a row on a list page;
- every page's picture and numbers come from the game files, so nothing is typed in twice;
- every spoiler is inside a labelled, shut section, including spoiler links and spoiler search results;
- a test fails if something in the game data has no wiki page, or if a spoiler fact shows up outside a spoiler section;
- the wiki rebuilds in seconds as one step of every commit.

**In this spec:** how the wiki is built and served, the page kinds, info boxes, spoilers, search, the front page, the hand-written notes, upkeep, tests and stages.

**Not in this spec:**

- **Anything in the game itself.** The wiki only reads game data. It changes no game rules, lines or art.
- **Editing from the browser.** The wiki is read-only. Changes go through the data, or through the notes files described below.
- **The internet.** It runs only on the home network, like the tracker. Nothing is uploaded or published.
- **Copying the fan wikis.** Their page shapes are the model. None of their text, pictures or styling is used.

## How it's built and served

- **One script builds everything:** `tools/gen_wiki.py`, Python standard library only, like the other tools. It reads `data/content/*.json`, `data/tuning/tuning.json`, `data/world/*.json` and the game text (`text.json`, so names show in English and not as keys). It writes static HTML into `wiki/` (not in git, rebuilt on demand).
- **Pictures** are the game's own sprites from `art/final/`, copied into `wiki/img/` and shown scaled up 3× with sharp pixels (`image-rendering: pixelated`). Anything with no picture gets a plain placeholder tile with its first letter.
- **The tracker serves it.** `tools/tracker/server.py` gains one route: `/wiki/...` serves files from `wiki/`. The tracker's top bar gets a "Wiki" link next to "Dev". The tracker needs no other change.
- **Rebuild button.** The wiki's front page shows "Built from 0.10.x on <date>". `/wiki/rebuild` reruns the script, so the user can refresh it without the lab.

## Page kinds

Each kind has one template. Every page has a title, a picture, an info box (right side), a short description, then sections. Any section with nothing in it is left out.

| Kind | Source files | Info box shows | Sections |
| --- | --- | --- | --- |
| **Item** (tools, materials, goods) | items, catalog, shops | kind, stack size, sell price, buy price and where | Where to find it · Used in (recipes, jobs, favors, upgrades) · Gift reactions |
| **Food** | foods, recipes | energy, warmth, mood effect, price | Recipe · Where to buy or eat it · Who loves it |
| **Recipe** | recipes | makes, station, skill needed | Ingredients (linked) · How you learn it |
| **Crop / Forage** | crops, forage, world/forage | seasons, days to grow, sell price | Where it grows (small map) · Used in |
| **Animal / Bird** | animals, creatures, creature_jobs | seasons, time of day, where seen | Behaviour · Jobs it brings |
| **Townsperson** | townsfolk, talk_people, gift_tastes, routines, town_favors | age, role, home, birthday, romance yes/no | Gifts (loved, liked, neutral, disliked, hated) · Weekly schedule · Favors (names only) · Heart events (spoiler) |
| **Shop / Building** | shops, town_places, town_interiors, facilities, structures | keeper, hours, days closed | Stock by season · Upgrades |
| **Place / Site** | places, sites, far_sites, landmarks | region, how to get there | What's found there · Jobs there · Small map |
| **Festival** | festivals, calendar_events | season, day, hours, where | What happens · Stalls and prizes |
| **Job** | job_types, job_templates, jobs, job_steps | type, pay, time | Steps · Tools needed |
| **Book** | books, ranger_books, research_topics | where found, price | Who wants to read it · What it teaches |
| **Skill** | skills | levels | What each level unlocks |
| **Furniture / Clothing** | furniture, clothing, home_upgrades | price, where sold, slot | none (list pages show these as galleries) |

**List pages** (one per kind) show every entry as a sortable table with icons, the way the fan wikis do for "Crops" or "Villagers". **The calendar page** shows the four seasons as month grids, with birthdays and festivals linked.

**Links are automatic.** Wherever a page names something that has a page of its own, such as an ingredient, a gift or a place, the name links to it.

## Info boxes and look

- The info box is a wood-plate panel borrowed from the in-game area-entry sign: the same wood colours and lettering style, kept to the game's bright palette.
- Body text is plain and readable: dark text on a light paper colour, one column, and it works on a phone.
- A navigation bar runs along the top on every page: People · Places · Nature · Food · Items · Jobs · Calendar · Search.

## Spoilers

Spoilers follow the rule set in Phase 7: they are **labelled by kind only**, so the label never gives anything away.

- **What counts as a spoiler:** everything in the `spoiler_*.json` files, every `docs/spoilers/*` document the notes files pull from, heart events, magic, hidden finds, night-only strangeness, and anything the data marks hidden.
- **How it looks:** a full-width red bar, "⚠ Spoiler: heart events" (or magic, hidden finds, year events, creatures, talk). Its contents are shut and load only when clicked. It uses the browser's own `<details>` element, so no script is needed.
- **Whole pages that are spoilers** (for example a creature you're not meant to know about) are left out of lists and search by default. A list's last row reads "3 spoiler entries hidden", and clicking it opens them.
- **No leaks:** spoiler pages are never named in another page's links, picture alt text, page title or search box hints outside a spoiler section.
- **Show all spoilers:** a switch in the top bar. It is off by default, is remembered in the browser, and opens every spoiler section and shows spoiler pages in lists and search.

## Search

A search box in the top bar searches page titles and info-box values as you type. The script builds a small `search.json` with spoiler entries flagged; they appear only when Show all spoilers is on. No server-side search is needed.

## Front page

The title, the "Built from" line and the rebuild button, then a grid of the main categories with an icon each. Below that: "Today in Humdrum", which shows the season's festivals and birthdays, and "New this version", which lists the pages added since the last build (taken from a saved list of page names).

## Hand-written notes

Generated pages cover the facts. For the little bit of colour a good wiki has ("Rosa's bakery opens late on Sundays because…"), there's one optional file, `docs/wiki_notes.json`: a page id mapped to a short paragraph, with an optional `"spoiler": "kind"`. The script puts the note under the description. A note whose page no longer exists is a test failure, so notes can't go stale without someone noticing. **Notes are kept short and few**, so upkeep stays near zero.

## Upkeep

- **Commit routine:** `python tools/gen_wiki.py` runs after the content chain and before the tests. It's added to the commit-routine note and to the README's Tools section.
- **New content** gets its page on its own. A new kind of content, meaning a new data file, needs one template row in the script. The test below catches it if that's forgotten.

## Tests

`tools/check_wiki.py` (or a step in `tools/run_tests.py`):

1. **Coverage:** every row id in the content files listed under Page kinds has a page or list row. Files that are only lines or tuning, such as dialogue, balloon_lines and text, are on an ignore list in the script.
2. **No leaks:** no name or id that appears only in a `spoiler_*` file shows up in page HTML outside a `<details class="spoiler">` block or a spoiler page.
3. **Links:** every internal link points to a page that exists.
4. **Notes:** every `wiki_notes.json` key is a real page.

## Stages

1. **The frame (0.10.41):** script, tracker route, top bar, info-box template, Items, Food, Recipes, Crops, Forage, with search. Spoiler bars working.
2. **The world (0.10.42):** People, Shops and buildings, Places and sites, Festivals, the Calendar.
3. **The rest (0.10.43):** Animals, birds and creatures, Jobs, Books, Skills, Furniture, Clothing; the front page's "Today" and "New" boxes; the four tests; the commit-routine step.

## Questions, with suggested answers

1. **Where does the wiki live: the tracker (`/wiki`) or its own server?** *Suggested: the tracker. It's already running and reachable from every device.*
2. **Show all spoilers: one switch, or one per kind?** *Suggested: one switch to start. Per-kind switches can come later if wanted.*
3. **Should Mark's play testers see the wiki?** *Suggested: yes. Same network, same link, spoilers shut by default.*
4. **Small maps on place and forage pages: crop from the game map, or leave them out?** *Suggested: crop them from `map_preview.png` in stage 2. That's a few lines in the script.*
5. **Hand-written notes: does the lab write a starter set?** *Suggested: no. Start with none, and add them only when a page clearly needs one.*
