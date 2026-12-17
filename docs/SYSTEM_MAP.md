# System Map

**Signed off by Mark, 17 December 2026 (M0 step 4).** This is the map of what the game really has. Before adding any system, file or layer, find its owner here and extend it; the decisions in [decisions/](decisions/README.md) say how the map changes from here (D1 to D13). If the code and this map disagree, that is a bug: fix the one that's wrong. Written 17 Dec 2026 from the code, read-only (M0 step 3).

**What this is.** One row per system that really exists in the code today. A *system* is one job the game does, such as "the clock" or "the shops". For each one:

- **Owner**: the one file that should be in charge of that job. "Also touches" lists other files that do part of the same job. Those are the places where duplicates hide.
- **Data**: the tables in `data/content/` it reads, the tuning sections in `data/tuning/tuning.json` it reads, and what it remembers while the game runs.
- **Saves**: the key it uses inside a save file. All of these are gathered in `scripts/game/game_session.gd:497-578` (`to_dict`) and read back at `:581-766` (`from_dict`).
- **Announces**: the *signals* it sends. A signal is a shout that other parts of the game can listen for, like "the day began". The row also says who listens.
- **Rule**: "use this for X; never write X again somewhere else".
- **Pillar** (added 17 Dec): which of Mark's five pillars the system serves, in italics after its description. The pillars are Your day, your whim; A big park you open by exploring it; Neighbors, not errands; Forgiving, always; Weird, cozy and unexplained. *Machinery* marks plumbing that serves no pillar directly, such as saves, content loading or the bake.

The companion list of problems is [M0_problems_found.md](M0_problems_found.md).

## How the game is put together (one paragraph)

There is one scene, `scenes/main.tscn`. It runs `scripts/game/main.gd`, which builds every screen in code. `main.gd` makes one **GameSession** (`scripts/game/game_session.gd`, 7,519 lines). GameSession creates every game system, about 50 of them, in its `_init` (`game_session.gd:254-348`) and hands each one a link back to itself, called `g`. There are **no autoloads**. An autoload is a Godot "always there" global; `project.godot` has no `[autoload]` section (checked with `grep -n '^\[' project.godot`). So GameSession is the hub. Every system reaches every other system through `g`, and every system can shout through GameSession's signals. The views (the drawing code) listen and draw. The automated tests drive GameSession directly, with no screen.

**The counts:** 106 script files, 52,800 lines (`find scripts -name '*.gd' | xargs wc -l`), and 111 content tables, 13 of them spoiler tables. `tuning.json` has 71 sections and 947 values. `tools/` holds 98 entries (24,021 lines of Python), and `tests/` holds 102 test files plus 93 support scripts.

## Differences from the Systems map in CLAUDE.md

The CLAUDE.md table is correct as far as it goes. It lists 13 areas. The code has about **85 systems**. These are missing from CLAUDE.md or listed under the wrong owner:

- **"Where the ranger is" is spread over more than five variables.** It is held in nine fields: `location`, `outdoor_pos`, `interior_pos`, `town_pos`, `in_town`, `town_inside`, `_near_place`, `door_in` and `vehicles.riding`. Five other files move the ranger too (see row 17).
- **Talk is spread over 13 files, not 8.** `people.gd` (in `scripts/needs/`), `moose_beaver.gd`, `bookshop.gd`, `fortune.gd` and the talk sections inside `game_session.gd:1695-2534` also pick lines, store hearts or record gifts.
- **Missing from CLAUDE.md altogether:**
  - Jobs-like progress: `year.gd`, `first_days.gd`, `guide.gd`, `regions.gd` (which also owns walls between areas).
  - The ranger's life: `food.gd`, `home.gd`, `garden.gd`, `wardrobe.gd`, `vehicles.gd`, `gate_camp.gd`, `pastimes.gd`, `people.gd`, `wellbeing.gd`, `skills.gd`, `forage.gd`, `pet.gd`.
  - Hester's town: `bookshop.gd`, `archive.gd`, `moose_beaver.gd`.
  - Basics: the map (`map_state.gd`), items (`inventory.gd`), buildings (`structures.gd`), the music, the settings, the events log, the debug panel and the F9 report box.
  - Tools: the art cutters, the placeholder makers, the bot, the status page and the export.
- **About 20 jobs live inside `game_session.gd`** with no file of their own: camp, chopping, land changes, trail travel, piles on the ground, crafting, signs, hidden things, sites, surveys, collapse and sleep, three choice routers, and the town talk entry points. They are listed below as rows 20-33.

---

## A. The hub, loading and saving

| # | System | Owner (also touches) | Data | Saves | Announces | Rule |
|---|---|---|---|---|---|---|
| 1 | **Game wiring.** Creates every system, links their signals, and runs each frame, each ten minutes and each morning. *Machinery.* | `scripts/game/game_session.gd` (7,519 lines). The `_init` is at `:254-348`, `process()` at `:952`, `_on_step` at `:1202` and `_on_day_started` at about `:1290`. | `data/tuning/` (all of it, through Tuning). Holds ~120 fields of loose state (`:54-206`). | The whole save dictionary (`:497-578`). Its own keys: `seed`, `ranger`, `camp`, `chopped`, `rumors`, `notes_read`, `sites`, `finds`, `land`, `living`, `visits`, `ranger_name`, `bench_boxes`, `piles`. | 40 signals (`:9-52`, `:170`, `:206`). `main.gd`, `hud.gd` and the views listen. About 350 of these shouts are sent by *other* files (see the problems list, P2). | Wire new systems here. Do not add more game rules here. |
| 2 | **The screen host.** Builds every view and screen, opens and closes them, and pauses the clock while a menu is open. *Machinery.* | `scripts/game/main.gd` (1,573 lines; views built at `:80-433`). Also touches: `scenes/main.tscn`, the only scene. | None of its own. | Calls `save_game()` on quit (`:703`). | Listens to 25 session signals (see "Who listens to what" below). | Screens open from here. Game rules do not belong here (P10). |
| 3 | **Content database.** Loads every table in `data/content/` and answers "give me row X" and "give me text Y". *Machinery.* | `scripts/core/content.gd` (102 lines; table list at `:8`). | All 111 tables. It folds `spoiler_text` into `text` (`:19-22`). `globals` holds the ranger's and the park's names (`:75`). | Nothing. | Nothing. | Every content read goes through `content.row/rows/text`. Two places bypass it: `forage.gd:53` and `town.gd:51` (P19). |
| 4 | **Tuning.** Every number that shapes play, reloadable while the game runs. *Machinery.* | `scripts/core/tuning.gd` (59 lines). | `data/tuning/tuning.json`: 71 sections, 947 values. | Nothing. | `reloaded`, which nothing listens to. | Every gameplay number goes here (P17 lists the ones that don't). |
| 5 | **Player options.** Volume, window and similar choices. *Machinery.* | `scripts/core/settings.gd` (114 lines, a static global). | `user://settings.json`. | Its own file, not the save. | Nothing. | Player options only, never design numbers. |
| 6 | **Save files.** Writes and reads a save slot, upgrades old versions, and refuses broken files. *Machinery.* | `scripts/save/save_system.gd` (120 lines). `VERSION 2`, `migrate` at `:81`, `_v1_to_v2` at `:95`. Also touches: about 45 `from_dict` functions that each repair old saves their own way (P9). | `user://saves/*.json`. | Adds `version`. `REQUIRED_KEYS` (`:9`): clock, weather, ranger, needs, backpack, structures, map, seed. | GameSession sends `saved(ok)`. | Old-save fixes belong in `migrate` as numbered steps, not inside each system's `from_dict`. |
| 7 | **Art loader.** Finds a picture in `art/final/`, otherwise in `art/placeholder/`. *Machinery.* | `scripts/core/art.gd` (46 lines). | Image files. | Nothing. | Nothing. | Load every picture through `Art`. |
| 8 | **Screenshot key** (F12). *Machinery.* | `scripts/core/screenshot.gd` (42 lines). | None. | A PNG in `user://`. | Nothing. | |
| 9 | **Music.** Picks the music for where the ranger is and crossfades. *Pillar: Weird, cozy and unexplained.* | `scripts/audio/music.gd` (109 lines). | Table `music`; tuning `audio`. | Nothing. | Nothing. | |
| 10 | **Events log.** The last 200 things that happened, used by F9 reports and the bot. *Machinery.* | Inside `game_session.gd:336-370` (`_wire_events`, `log_event`). | `events` array; cap `EVENTS_MAX` 200 (`:98`). | Not saved. It goes into F9 reports. | Listens to location, town, area, job, talk, choice, save, collapse and day signals. | Log new kinds of event here. |

## B. Time, world and place

| # | System | Owner (also touches) | Data | Saves | Announces | Rule |
|---|---|---|---|---|---|---|
| 11 | **Clock and calendar.** Ten-minute steps, hours, days, seasons and years. *Machinery.* | `scripts/time/clock.gd` (146 lines). Also touches: the weekday is worked out again in `town.gd:130` and `park.gd:98`; the moon and calendar live in `creatures.gd`; the park keeps a second clock, `sim_day`/`sim_minute` (`park.gd:50`) (P12). | Tuning `time`. | `clock`: day, season, year, minute (`:137`). | `step_passed`, `hour_passed`, `day_started`, `day_end_reached` (GameSession listens), and `season_changed` (only tests listen). | Ask the clock for the day and the weekday. Never work them out yourself. |
| 12 | **Daylight.** How dark it is and the sky's tint. *Pillar: Weird, cozy and unexplained.* | `scripts/time/daylight.gd` (48 lines). Also touches: `wildlife.gd:99` and `park.gd:867` read `light.sun.*` themselves. | Tuning `light`. | Nothing. | Nothing. | |
| 13 | **Weather.** Seeded weather in three blocks a day, and the forecast. *Pillar: Your day, your whim.* | `scripts/weather/weather.gd` (240 lines). Also touches: `bookshop.gd:597-607` writes `weather.today` directly, and `fortune.gd:65` calls one of its private functions. | Tables `weather_types`, `weather_odds`; tuning `weather`. | `weather`: seed, today, tomorrow. | `weather_changed` (only tests listen). | Ask the weather system. Never set the weather from another file. |
| 14 | **Baked world.** The fixed map of the forest: ground, objects, solid tiles, chunks and seasonal land. *Machinery.* | `scripts/world/world_data.gd` (332 lines). | `data/world/world.json`, `chunks/` (1,280 files), `forage.json`. | Nothing; the baked world never changes. Changes go in `land` (row 21). | Nothing. | Read the world through `WorldData`. |
| 15 | **Area banner.** Which named park area the ranger is in, and the sign that shows on entering. *Pillar: A big park you open by exploring it.* | `scripts/world/areas.gd` (105 lines). It still carries an old three-area fallback (`:16`, `:49-73`). | Region data. | `areas`. | GameSession sends `area_entered`. | |
| 16 | **Regions.** The six park areas: when each is reached, the walls and gates between them, the region sites (tarn, sap, hide, hum stones, radio), region income and the weekly supply drop. *Pillar: A big park you open by exploring it.* | `scripts/game/regions.gd` (736 lines). Also touches: `jobs.sync_blocks` (`jobs.gd:81`) sets the walls in the world. | Tables `region_sites`, `park_areas`, `jobs`, `sites`, `structures`, `items`, `income_sources`. No tuning: its numbers are constants at `:24-36`. | `regions` (`:711`). | `changed` (`far_view` listens). It also sends `jobs.spots_changed` on jobs' behalf (`:450`) and `g.message`/`note_read`/`choice_requested`/`storage_opened`. | Ask `regions` whether an area is reached or walled. |
| 17 | **Where the ranger is.** Park outdoors, a park building, the town street or a town room; plus vehicle, camp and travel place. *Machinery.* | **No single owner.** It is nine fields on GameSession (`:66-71`, `:184-198`): `location`, `outdoor_pos`, `interior_pos`, `town_pos`, `in_town`, `town_inside`, `_near_place`, `door_in` (`:1630`) and `vehicles.riding`. Helpers: `is_indoors()` `:789`, `in_town_room()` `:808`, `ranger_pos()` `:830`, `ranger_tile()` `:836`, `message_place()` `:796`. **Five other files also move the ranger:** `vehicles.gd:209-250`, `far_sites.gd:557-560`, `year.gd:587-591`, `festivals.gd:166` and `guide.gd:127-139`. | The fields above. | Inside `ranger` (`:502-512`). | `location_changed`, `town_changed`, `traveled`. These are not sent for every move (P1). | ROADMAP O2 plans one `Place` object. Until then, move the ranger only through GameSession's functions. |
| 18 | **Walking and moving.** The four walking modes, sliding along walls, and the gate into town. *Machinery.* | `game_session.gd` `move()` (`:990-1100`) plus `scripts/world/mover.gd` (57 lines). | Tuning `movement`. | Position (row 17). | `location_changed` and `town_changed` on doors. | |
| 19 | **Vehicles.** Canoe, cart and railcar, widened trail, the badgers' toll, and the land's seasons (frozen or melting). *Pillar: A big park you open by exploring it.* | `scripts/game/vehicles.gd` (363 lines). | Table `items`; tuning `far_bank`, `movement`. | `vehicles`: riding, canoe, cart, railcar, widened, toll_day. | Sends `g.land_changed` and `g.message`. Writes `g.outdoor_pos` directly. | |

## C. Jobs that live inside game_session.gd

These rows have no file of their own. The line ranges are their sections inside `scripts/game/game_session.gd`.

| # | System | Where | Data | Saves | Announces | Rule |
|---|---|---|---|---|---|---|
| 20 | **Camp.** Making camp, the camp fire, sleeping at camp. *Pillar: Your day, your whim; Forgiving, always.* | `:3502-3630` | Tuning `camp` | `camp` | `camp_changed` (`world_view`) | |
| 21 | **Chopping and land changes.** Felling trees and regrowth; clearing obstacles; digging trail; boardwalk. *Pillar: A big park you open by exploring it.* | `:3631-3947` | Tables `obstacles`; tuning `clearing`, `trail` | `chopped`, `land` | `tree_changed`, `land_changed`, `land_season_changed` (`world_view`, `park.net`, `jobs`). `land_changed` is also sent by `park.gd`, `gate_camp.gd` and `vehicles.gd`. | Change the land only here. |
| 22 | **Trail travel.** Fast travel along trail between places visited. *Pillar: A big park you open by exploring it.* | `:3948-4099` | Tuning `travel` | `visits` | `traveled` (`main.gd`) | |
| 23 | **Piles on the ground.** Things dropped or overflowing from the pack. *Pillar: Forgiving, always.* | `:4100-4201` | Tuning `storage.pile_slots` | `piles` | `piles_changed` (also sent by `favors.gd`) | |
| 24 | **Crafting, recipes and ideas.** Workbench, kits, the pack frame, learning recipes, "you could make this". *Pillar: Your day, your whim.* | `:4202-4647`, `:5911-5970` | Tables `recipes`, `ideas`; tuning `crafting` | `living.recipes`, `ideas`, `pack_frame`, `expedition_pack`, `kits`; `bench_boxes` | `workbench_opened`, `cooking_opened`, `backpack_grew` | |
| 25 | **Signs and trail markers.** Putting up and taking down. *Pillar: A big park you open by exploring it.* | `:4648-5045` | Table `placeables` | inside `land.placed` | `land_changed` | |
| 26 | **Hidden things.** Noticing finds; seasonal objects. *Pillar: Weird, cozy and unexplained; A big park you open by exploring it.* | `:5046-5142` | Tables `spoiler_finds`, `noticeables` | `finds` | `note_read` | |
| 27 | **Sites.** Places to open: steps, trail joins, "open the site". *Pillar: A big park you open by exploring it.* | `:5143-5429`, `:7376-7519` | Table `sites` | `sites` (found, open) | `message` | Five other progress systems overlap this one (P5). |
| 28 | **Surveys and mapping.** *Pillar: A big park you open by exploring it.* | `:5478-5589` | Tuning `map` | inside `map` | `survey_changed`, `survey_finished` | |
| 29 | **Forage picking.** The ranger's side of foraging. *Pillar: Your day, your whim.* | `:5590-5910` | Table `forage` | (Forage, row 46) | `pickup_toast` | |
| 30 | **Collapse, rescue and sleep.** *Pillar: Forgiving, always.* | `:1332-1587` | Tuning `collapse`, `energy` | Nothing extra | `collapsed`, `day_began`, `evening_journal` | |
| 31 | **Three choice routers.** These route a player's answer to the right system. *Machinery.* | `answer_confirm` `:1454` (about 20 kinds), `answer_choice` `:4775` (15 or more kinds), `answer_list` `:6779`. `main.gd:201` and `:1234` keep their own lists of kinds. | | | `confirm_requested`, `choice_requested`, `list_requested` | Plan one router in the O6 screen stack. |
| 32 | **Radio.** The tower radio and the forecast. *Pillar: Your day, your whim.* | `:2535-3501` (`use_radio`) | | `radio_day` (not saved) | `radio_heard` | |
| 33 | **Debug actions.** 55 `debug_*` functions. *Machinery.* | `:6112-6321`, `:6899-6974`, `:7129-7375` | | | | Debug only. One of them is used by a real morning rule (P15). |

## D. The ranger's own life

| # | System | Owner (also touches) | Data | Saves | Announces | Rule |
|---|---|---|---|---|---|---|
| 34 | **Needs.** Energy and warmth. *Pillar: Forgiving, always.* | `scripts/needs/needs.gd` (131 lines). Also touches: `wellbeing.gd` writes `needs.cap_mult` (6 places); `creatures.gd:464` writes `needs.energy` and `far_sites.gd:586` writes `needs.warmth` directly. | Tuning `energy`, `warmth`, `camp`. | `needs`: energy, warmth. | `ran_out` (GameSession; its handler is an empty stub, `:1328`); `changed` (nobody listens). | Change needs only through Needs' own functions. |
| 35 | **Wellbeing.** Body, Mind and Heart, the face, the week and its day off, the check-in and weekly pages. *Pillar: Your day, your whim; Forgiving, always.* | `scripts/needs/wellbeing.gd` (1,470 lines). Also touches: `people.gd:490`, `:662` and `pastimes.gd:749` write its fields. | Tables `wellbeing_activities`, `wellbeing_lines`, `weekly_quotes`, `townsfolk`, `festivals`; tuning `wellbeing` (85 keys), `collapse`. | `wellbeing` (31 keys, `:1375`). | `face_changed` (nobody listens). | |
| 36 | **Pastimes.** Passing time, reading, hobbies, the evening journal. *Pillar: Your day, your whim.* | `scripts/needs/pastimes.gd` (801 lines). Also touches: `scripts/ui/vignette_screen.gd:129-177` drives its clock. | Tables `ranger_books`, `hobbies`, `reader_tastes`, `wellbeing_activities`, `recipes`, `skills`; tuning `pastimes`. | `pastimes` (16 keys). | `started`, `finished` (`main.gd:335`). | |
| 37 | **Skills.** Four skills, XP, levels, specialties. *Pillar: Your day, your whim.* | `scripts/living/skills.gd` (219 lines). | Tables `skills`, `specialties`; tuning `skills`. | `living.skills`: xp, chosen, offered. | `levelled`, `specs_changed` (GameSession `:266`). | |
| 38 | **Items and storage.** One slot-and-stack container used for the backpack, chests, piles, the gift shelf and bench boxes. *Machinery.* | `scripts/items/inventory.gd` (354 lines). Also touches: `far_sites.post`, `food.deliveries` and `wardrobe.spare` hold items without it (P13). | Table `items`; tuning `storage`. | `backpack`, plus every chest and pile. | `changed` (views; GameSession). | Hold every item in an Inventory. |
| 39 | **Wardrobe.** Hat, coat and boots. *Pillar: Your day, your whim.* | `scripts/game/wardrobe.gd` (144 lines). Also touches: `festivals.gd` and `heart_events.gd` send `clothes_changed`. | Table `clothing`. | `wardrobe`: worn, spare, coat_before. | GameSession's `clothes_changed`. | |
| 40 | **Food.** The pantry, deliveries, heating and opening food, the shops' daily bakes, sharing a plate at camp. *Pillar: Your day, your whim.* | `scripts/game/food.gd` (420 lines). Also touches: eating is at `game_session.gd:2535-3501`; Moose & Beaver (row 63). | Tables `foods`, `items`; tuning `food`. | `food`. | `g.storage_opened`, `g.choice_requested`, `g.message`. | |
| 41 | **Buildings.** Repair progress, chests, supply shelves, stoves. *Pillar: A big park you open by exploring it.* | `scripts/buildings/structures.gd` (208 lines). | Table `structures`; tuning `storage`, `repair`, `money`, `warmth`. | `structures`: progress, chests, shelves, stoves. | `changed`, `opened` (views). | |
| 42 | **Room layouts.** One room's grid of floor, walls and furniture. *Machinery.* | `scripts/buildings/interior.gd` (131 lines). GameSession adds job items, journal pages and the floorboard to rooms (`:316-331`). | `structures.interior` rows. | Nothing. | Nothing. | |
| 43 | **Home.** Station upgrades and decorating. Also reused once per shelter. *Pillar: Your day, your whim.* | `scripts/game/home.gd` (629 lines). | Tables `furniture`, `home_upgrades`; tuning `home`. | `home`, `shelter_homes`. | `g.message`. | |
| 44 | **Garden.** The 6×6 plot behind the station. *Pillar: Your day, your whim.* | `scripts/game/garden.gd` (267 lines). | Tables `crops`, `recipes`; tuning `garden`. | `garden`: tiles, picked. | `g.message`. | |
| 45 | **The map.** What the ranger has revealed and traced, and landmarks. *Pillar: A big park you open by exploring it.* | `scripts/map/map_state.gd` (244 lines). | Tuning `map`. | `map`: width, height, revealed, traced, pending. | `changed` (map screen). | |
| 46 | **Forage.** Seeded forage spots, magic ingredients, picks and digs. *Pillar: Your day, your whim; A big park you open by exploring it.* | `scripts/living/forage.gd` (321 lines). Also touches: `wildlife.gd:49` keeps a second "picked" list for magic flowers. | Table `forage`, plus `data/world/forage.json` read directly (`:53`); tuning `forage`, `magic`. | `living.forage`: picked, objects, dug, wet. | `changed` (`world_view:122`). | |

## E. Jobs and progress

| # | System | Owner (also touches) | Data | Saves | Announces | Rule |
|---|---|---|---|---|---|---|
| 47 | **Jobs.** What a job is (written by hand, from a template, typed steps, spots, rewards, offers). Progress is worked out from the world. *Pillar: A big park you open by exploring it.* | `scripts/game/jobs.gd` (2,676 lines). Also touches: `favors.gd:540-544` edits its internals; `first_days.gd:74-77` erases jobs from it; `talking.gd:216` and `convo.gd:161` call its private functions; `game_session.gd` writes `jobs.flags` and `jobs.spots_done`. | Tables `jobs`, `job_steps`, `job_spots`, `job_templates`, `job_types`, `givers`, `rewards`, `town_favors`, `creature_jobs`, `noticeables`, `spoiler_jobs`, `spoiler_job_spots`, plus about 10 more it reads; tuning `jobs`, `sites`. | `jobs2`: jobs, spots, unlocks, travel, seen, noticed, more, flags, pinned, working, draws, offers, lost_offer (`:172`). `cards` is **not** saved. | `job_added`, `step_done`, `step_undone`, `job_done`, `job_retired`, `toast`, `noticed_now`, `spots_changed`, `spot_worked`. GameSession, `regions`, `job_note`, `world_view` and `far_view` listen. | Every task the ranger is given is a job here. Do not track progress in another file (P5). |
| 48 | **First Days.** The guided first day, naming the park, the first week's job cap, the first-night picture. *Pillar: Forgiving, always.* | `scripts/game/first_days.gd` (370 lines). | Table `text`; tuning `first_days`. | `first_days`: on, park_name, night_seen, held, hints. | `night_due`, `naming_requested`, `picture_shown` (`main.gd`). | |
| 49 | **Guide.** Read-only hints: what X and C do here, and the "?" marks. *Pillar: Forgiving, always.* | `scripts/game/guide.gd` (393 lines). | Tables `notes`, `sites`, `items`, `catalog`, `forage`, `recipes`, `structures`. | Nothing. | Nothing. | |
| 50 | **Far sites.** The far bank's 15 sites: their props, daily income, the five creatures' steps, the lift, the post, lost visitors, ring, tune and telescope. *Pillar: A big park you open by exploring it; Weird, cozy and unexplained.* | `scripts/game/far_sites.gd` (1,234 lines). | Tables `far_sites`, `sites`, `creatures`, `income_sources`, `foods`, `animals`; tuning `far_sites`, `far_bank`. | `far`. | `changed` (`far_view`), also sent by `year.gd`; about 60 shouts on GameSession's signals. | |
| 51 | **Year.** The three mysteries, shelter lanterns and wisp travel, park status, the yearly review, badges. *Pillar: Weird, cozy and unexplained.* | `scripts/game/year.gd` (1,137 lines). | Tables `spoiler_year`, `sites`, `structures`, `items`, `forage`; tuning `year`. | `year`. Also `catch_up()` (`:1124`) runs on every load. | About 47 shouts on GameSession's signals, including `location_changed` and `traveled`. | |

## F. The park

| # | System | Owner (also touches) | Data | Saves | Announces | Rule |
|---|---|---|---|---|---|---|
| 52 | **Park.** Visitors, facilities, upkeep and litter, badgers, staff, the suggestion box, the Chief's letters, crates and the gift shelf. About ten sub-jobs in one file. *Pillar: A big park you open by exploring it.* | `scripts/park/park.gd` (2,776 lines). | Tables `facilities`, `placeables`, `catalog`, `visitor_types`, `income_sources`, `oddballs`, `badger_mischief`, `staff_roles`, `staff_people`, `suggestion_cards`, `chief_letters`, `pads`, `spoiler_pads`, `spoiler_cards`; tuning `visitors` (42 keys), `upkeep`, `badgers`, `staff`, `cards`, `chief`. | `park` (36 keys, `:191`). | `changed` (`park_view`), also sent by `gate_camp.gd` and GameSession; `note` (turned into a message, `game_session:282`). | |
| 53 | **Money.** Wallet and ledger. *Machinery.* | `scripts/park/money.gd` (118 lines). | Tuning `money`. | Inside `park.money`. | `changed` (nobody listens). | Spend and earn only through Money. |
| 54 | **Visitor trails.** The trail network visitors walk. *Machinery.* | `scripts/park/trail_net.gd` (305 lines). | Tuning `visitors`, `sites`. | Nothing (a cache). | Nothing. | |
| 55 | **Gate campground.** Woodpile, ash, fire, campfire songs. *Pillar: Your day, your whim.* | `scripts/park/gate_camp.gd` (573 lines). | Tables `pads`, `campfire_lines`; tuning `gate_camp`. | `gate_camp`. | Sends `g.land_changed`, `g.park.changed`, `g.message`, `g.choice_requested`, `g.cooking_opened`. | |

## G. Living things

| # | System | Owner (also touches) | Data | Saves | Announces | Rule |
|---|---|---|---|---|---|---|
| 56 | **Wildlife.** Animals, binoculars and camera, the field guide, feathers, night finds. *Pillar: A big park you open by exploring it.* | `scripts/living/wildlife.gd` (715 lines). | Tables `animals`, `night_finds`, `items`; tuning `wildlife`. | `wildlife`: guide, letters, picked, binoculars. | `guide_changed`, `sketched`, `photographed` (nobody listens to any of them). | |
| 57 | **Magic creatures.** The four creatures, Gord, the moon, calendar events, aurora nights. *Pillar: Weird, cozy and unexplained.* | `scripts/living/creatures.gd` (1,251 lines). | Tables `creatures`, `spoiler_creatures`, `creature_jobs`, `calendar_events`, `foods`; tuning `creatures`, `moon`, `aurora`. | `creatures` (22 keys). | `changed` (nobody listens); about 40 shouts on GameSession's signals, including `townsperson_spoke` for Gord. | |
| 58 | **Pet.** Dog or cat. *Pillar: Your day, your whim.* | `scripts/living/pet.gd` (274 lines). Also touches: `main.gd:1525` decides when the pet is offered. | Tuning `pet`. | `pet`. | `g.message`. | |

## H. The town (Humdrum)

The talk work is spread over 13 files. Rows 59-73 are that cluster. ROADMAP O4 plans to make it one pipeline.

**Older talk rules still running under Town Talk:** 27 of them, listed as T1-T27 in [M0_problems_found.md](M0_problems_found.md), section 4. Row 62 (Convo) is mostly Dialog Rework code, which is to be retired.

| # | System | Owner (also touches) | Data | Saves | Announces | Rule |
|---|---|---|---|---|---|---|
| 59 | **Town.** The town map, routines, *the one answer* for where a person is, walking, friendship and hearts, choosing a line, gifts, the social and calendar views. *Pillar: Neighbors, not errands.* | `scripts/town/town.gd` (1,170 lines). Also touches: `town_check.gd` and `ledger.gd` have their own routine readers (P3). | `data/world/town.json` read directly (`:51`); tables `places`, `routines`, `townsfolk`, `town_places`, `town_interiors`, `path_network`, `dialogue`, `spoiler_dialogue`, `fallback_lines`, `gift_tastes`, `weather_moods`; tuning `town`, `town_engine`, `friendship`, `romance`. | `town`: friendship, met, talked_day, gifts_week, birthday_gift_year, gifts_known, heard, today_line. | None of its own. GameSession sends `town_changed` and `townsperson_spoke`. | Hearts and "who is where" come from Town. |
| 60 | **Town talk entry.** Walking up to someone, talking, chatting, giving a gift, waving. *Pillar: Neighbors, not errands.* | `game_session.gd:1695-2534` (`_talk_to`, `_talk_today`, `_chat`, `give_gift`, `_give_to`). | | | `townsperson_spoke`, `topics_for_asking` | |
| 61 | **Talking.** Topics, Ask and Tell, the grapevine, the Gazette, visitor questions. *Pillar: Neighbors, not errands.* | `scripts/town/talking.gd` (877 lines). | Tables `topics`, `topic_answers`, `talk_people`, `stories`, `grapevine`, `ranger_memory`, `gazette`, `visitor_questions`; tuning `talk`. | `talking` (17 keys). | `g.message`. | |
| 62 | **Convo.** How a conversation plays out: the choice row, "again" lines, balloons. *Pillar: Neighbors, not errands.* | `scripts/town/convo.gd` (311 lines). | Tables `again_lines`, `balloon_lines`, `spend_time`; tuning `dialog`. | `convo` (empty `{}`). | Nothing; `balloon_layer` reads it. | |
| 63 | **Moose & Beaver.** Counter staff, "the usual", gifts, tip jar. *Pillar: Neighbors, not errands.* | `scripts/town/moose_beaver.gd` (288 lines). | Table `foods`; tuning `moose_beaver`. | `moose_beaver`. | Sends `g.choice_requested` and `g.townsperson_spoke`. | |
| 64 | **Favors.** How favors reach the ranger: notice board, asked in person, mailbox, lost things. *Pillar: Neighbors, not errands.* | `scripts/town/favors.gd` (825 lines). | Tables `town_favors`, `job_templates`; tuning `favors`. | `favors`. Also `repair()` runs on every load (`:731`). | `g.message`, `g.piles_changed`. | |
| 65 | **Meeting.** The wave, the "!" sign, the mayor's welcome, introductions, the Who's Who. *Pillar: Neighbors, not errands.* | `scripts/town/meeting.gd` (292 lines). | Table `introductions`; tuning `meet`. | `meet`, plus `legacy_thanks` (`:268`). | Nothing. | |
| 66 | **Town ledger.** Plans, who knows what, each person's talk list, the guard report. *Pillar: Neighbors, not errands.* | `scripts/town/ledger.gd` (647 lines). | Tables `invitations`, `places`, `facts`, `spend_time`; tuning `town_engine`. | `ledger` (takes `legacy_plans` from `slow`). Also writes `user://guard_report.json`. | `g.message`. | |
| 67 | **Slow time.** Spend time, invitations, park trips, postcards, the Humdrum Hour. *Pillar: Neighbors, not errands.* | `scripts/town/slow_time.gd` (613 lines). | Tables `spend_time`, `invitations`, `humdrum_hour`; tuning `slow`. | `slow` (11 keys). | `g.message`. | |
| 68 | **Heart events.** Heart scenes, dating, mailbox gifts. *Pillar: Neighbors, not errands.* | `scripts/town/heart_events.gd` (344 lines) plus `scripts/ui/scene_player.gd`. | Table `spoiler_heart_events`; tuning `heart_events`, `romance`. | `life`: seen, dating, flags, mail. | `scene_started` (forwarded by GameSession to `main.gd`). | |
| 69 | **Weird.** Oddities, strange sides, mysteries and their pieces. *Pillar: Weird, cozy and unexplained.* | `scripts/town/weird.gd` (499 lines). | Tables `spoiler_talk`, `topic_answers`, `town_details`; tuning `weird`. | `weird` (12 keys). | `g.message`, `g.note_read`. | |
| 70 | **People.** Kindness both ways, porch gifts, letters, memories, season aims. *Pillar: Neighbors, not errands.* | `scripts/needs/people.gd` (866 lines). It sits in the needs folder but is talk and town work. | Tables `people_kindness`, `ranger_letters`, `hobbies`; tuning `people`. | `people` (16 keys). | Nothing. | |
| 71 | **Quill & Cobweb (Hester).** Weekly stock, readers, lending, Hester's romance and hints. *Pillar: Neighbors, not errands.* | `scripts/town/bookshop.gd` (825 lines). | Tables `ranger_books`, `hester_stock_rules`, `book_readers`; tuning `hester`. | `quill` (19 keys). | `g.message`. | |
| 72 | **Archive.** Research with Agnes, old maps. *Pillar: Weird, cozy and unexplained.* | `scripts/town/archive.gd` (218 lines). | Tables `research_topics`, `research_folders`, `old_maps`. | `archive`. | Nothing. | |
| 73 | **Fortune.** Esme's three-card reading. *Pillar: Weird, cozy and unexplained.* | `scripts/town/fortune.gd` (252 lines). | Table `fortune`; tuning `fortune`. | `fortune`. | GameSession's `fortune_read`. | |
| 74 | **Shops.** Shop rooms, who is inside, buying and selling, coffee, library books. *Pillar: Neighbors, not errands.* | `scripts/town/shops.gd` (471 lines). Also touches: `scripts/ui/shop_sheet.gd:176-187` re-checks whether you can buy. | Tables `shops`, `town_interiors`, `books`; tuning `shops`. | `shops`: boost_until, books_read. | `g.message`. | |
| 75 | **Festivals.** The four festivals. *Pillar: Neighbors, not errands.* | `scripts/town/festivals.gd` (497 lines). | Table `festivals`; tuning `festivals`. | `festivals`. | Sends `g.confirm_requested`, `g.clothes_changed`, `g.message`. | |
| 76 | **Town check.** A content checker and town simulator, used only by tests. *Machinery.* | `scripts/town/town_check.gd` (325 lines). | Same tables as Town. | Nothing. | Nothing. | Tests only. |

## I. Views and screens (drawing only)

| # | System | Owner (also touches) | Listens to | Notes |
|---|---|---|---|---|
| 77 | **Outdoor world view.** Ground layers, chunks, objects, camp, piles, forage, job marks. *Machinery.* | `scripts/world/world_view.gd` (1,125 lines). It creates `far_view`, `creature_view`, `wildlife_view`, `garden_view`, `vehicle_view`, `polish`, `ranger_sprite`, `shadow` and `hint_overlay`. | `structures.changed`, `camp_changed`, `tree_changed`, `land_changed`, `day_began`, `forage.changed`, `land_season_changed`, `binoculars_changed`, `piles_changed`, `jobs.spots_changed`, `jobs.spot_worked`. | It has its own tile picker. `town_view.gd` has a different one (P18). |
| 78 | **Town view.** *Machinery.* | `scripts/town/town_view.gd` (799 lines) | (reads Town) | |
| 79 | **Park view.** Facilities, litter, visitors. *Machinery.* | `scripts/park/park_view.gd` (547 lines) | `park.changed`, `day_began` | |
| 80 | **Room view.** *Machinery.* | `scripts/buildings/interior_view.gd` (386 lines) | | |
| 81 | **HUD and messages.** Date, bars, item bar, message plate, toast card, pinned job note, balloons. *Machinery.* | `scripts/ui/hud.gd` (521 lines), `message_feed.gd` (122), `job_note.gd` (229), `balloon_layer.gd` (86). | `message`, `survey_changed`, `jobs.toast`, `jobs.noticed_now`, `day_began`, `pickup_toast` | Messages reach the screen five ways (P14). |
| 82 | **Menu pages ("sheets on the clipboard").** *Machinery.* | Base `scripts/ui/sheet.gd` (577 lines), used by book, guide, make, shop and social. Clipboard, inventory, journal and map copy its frame by hand. | various | Three styles of screen (P18). |
| 83 | **Pick lists, cards and pictures.** *Machinery.* | `choice_screen.gd`, `job_card_screen.gd`, `quiet_card.gd`, `naming_card.gd`, `first_night_screen.gd`, `fortune_screen.gd`, `vignette_screen.gd`, `lens_view.gd`, `screen_effects.gd`, `item_tip.gd`, `badges_view.gd`, `menu_tabs.gd`, `kit_style.gd`, `hearts.gd`, `title_screen.gd`, `sign_in_sheet.gd` | `choice_requested`, `photo_taken`, etc. | `ranger_portrait.gd` is unused (P21). |
| 84 | **Debug panel (F1).** *Machinery.* | `scripts/debug/debug_panel.gd` (496 lines) | | Debug builds only (`main.gd:1271`). |
| 85 | **Bug report (F9).** *Machinery.* | `scripts/debug/report_box.gd` (225 lines) | | Sends the report to the tracker at a fixed home-network address (`:15`). |

## J. Tools and pipelines (outside the game)

| # | Pipeline | Entry | Reads → writes | How run |
|---|---|---|---|---|
| 86 | **World bake** *Machinery.* | `tools/bake_world.py`. It imports `bake_region.py`, which imports `ring_two.py`, `ring_three.py`, `ring_lines.py` and `bake_forage.py`. `bake_town.py` is run separately. | `data/world/layout.json`, `region.json`, `structures.json` → `world.json`, `forage.json`, `chunks/`; `bake_town.py` → `town.json` | By hand; `run_tests.py` checks that two bakes match the repo. |
| 87 | **Content gen chain** *Machinery.* | 25 links. Each runs the one below it with `subprocess`. **Top: `tools/gen_site_jobs.py`.** Bottom: `gen_7a_lines.py`. It also uses 12 data-only helper modules. 4 scripts sit outside the chain: `gen_6b.py`, `gen_6c.py`, `gen_6c_text.py`, `gen_0117.py`. | Writes about 60 content tables and `tuning.json`. The `text` table has about 20 writers; tuning has 10. | `python -I tools/gen_site_jobs.py`. ROADMAP O1 retires the chain. |
| 88 | **Art cutting** *Machinery.* | 20 `tools/cut_ar*.py`, plus `cut_sign_need.py`, `prep_ar24.py`, `art_cleanup.py`, `make_crown_overlays.py` | `art/raw/` → `art/final/` (and some into `art/placeholder/`) | Once per art request. |
| 89 | **Placeholders** *Machinery.* | `tools/make_placeholders.py` (also imports park/cursor/guide placeholders). `region_placeholders.py` and `site_jobs_placeholders.py` are separate. | → `art/placeholder/` | By hand. |
| 90 | **Wiki** *Machinery.* | `tools/gen_wiki.py` (1,481 lines); `check_wiki.py` | content + world → `wiki/` | Each commit; checked in `run_tests`. |
| 91 | **Data check** *Machinery.* | `tools/check_data.py`; `check_area_walls.py` | content tables | In `run_tests`. Covers only 57 of 111 tables (P11). |
| 92 | **Tests** *Machinery.* | `tools/run_tests.py`: self-test → data check → bake check → ring check → area walls → wiki → Godot import → `tests/run_tests.gd` | 98 `tests/test_*.gd` + 4 in `tests/bot/`; `tests/known_failures.json` (12 tests excused); `tests/known_noise.txt` (8 patterns ignored) | About 9 minutes. Writes `tracker_data/last_test_run.json`. |
| 93 | **Player bot** *Machinery.* | `tests/bot/` (`test_golden_path`, `test_styles`, on demand) | | `python tools/run_tests.py golden` |
| 94 | **Tracker** *Machinery.* | `tools/tracker/server.py` via `start_tracker.bat` (port 8080) | `tracker_data/items.json`, `shots/`, `reports/` | By hand (sandbox off). |
| 95 | **Status page** *Machinery.* | `tools/status/` (port 8090, read-only) | `STATUS.md`, `tracker_data/last_test_run.json` | At log-on. |
| 96 | **Play-test export** *Machinery.* | Godot `--export-debug` with `export_presets.cfg` (untracked) | → `export/StrangeRanger.exe`, `.zip`, `build_info.json` | By hand. |

## Who listens to what (signal summary)

- **GameSession's 40 signals** are the game's shared notice board. `main.gd` listens to 25 of them, and `hud.gd:235` listens to `message`. 23 other files also *send* on that board: 212 `g.message` shouts, 37 `g.note_read`, 13 `g.choice_requested` and others. Command: `grep -rhoE 'g\.[a-z_]+\.emit' scripts | sort | uniq -c`.
- **Signals nobody listens to:** `Tuning.reloaded`, `Money.changed`, `Needs.changed`, `Creatures.changed`, `Wildlife.guide_changed`, `Wildlife.sketched`, `Wildlife.photographed`, `Wellbeing.face_changed`. `WeatherSystem.weather_changed` and `GameClock.season_changed` are heard only in tests.
- **Signals sent by a file that doesn't own them:** `far.changed` from `year.gd`, `jobs.spots_changed` from `regions.gd` and `game_session.gd`, `park.changed` from `gate_camp.gd` and `game_session.gd`, `structures.changed` and `first.naming_requested` from `game_session.gd`.

## How this was made

Six read-only search passes, one per folder group, plus direct reads of `game_session.gd`, `save_system.gd`, `content.gd` and `tuning.gd`. Every line number comes from the code as of commit `9d845d1` plus the uncommitted 0.11.4 status-page files. No spoiler file was opened. Spoiler tables are named, never described.
