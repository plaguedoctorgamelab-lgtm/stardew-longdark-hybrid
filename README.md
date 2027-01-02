# Strange Ranger

A cozy top-down pixel game about a park ranger in a vast, quietly magical
wilderness. This repository holds phases one, 2a, 2b and 3. See `docs/` for the
game bible, roadmap, phase specs and working rules.

**Current version: 0.9.18** (see [Version history](#version-history)). The
version shows on the title screen and in the debug panel, and V shows it in
play.

## The tracker

A small web page for bugs, feature requests and the latest build, served
from this computer to the home network. Start it with
`tools\tracker\start_tracker.bat` (or `python tools/tracker/server.py`) and
open the address it prints from any device on the network, port 8080. Each
entry has a type, priority, status, the version it was found in and the one
it was fixed in. The **Download zip** button gives the latest playtest build,
named with its version from `export/build_info.json`. The list itself is kept
in `tracker_data/items.json`, on this computer only, not in git.

**Screenshots:** paste one (Ctrl+V), drop one on, or pick a file, when adding
an item or editing one. They're kept in `tracker_data/shots`.

**A friend's report** comes as a zip (F9 in the friends' build). Put it on the
tracker with `python -I tools/tracker/read_report.py <file.zip> --from NAME`.
The friends' build is the export preset "Friends", the same as "Windows
Desktop" but with the custom feature `friends`.

**F9 in the game** (the lab's builds) sends a report straight to the tracker: a
line saying what happened, optional notes, the screen as it was when F9 was
pressed, and the game's state (day, time, weather, where, active jobs, and a
copy of the save, in `tracker_data/reports`). The game sends to
`http://192.168.50.209:8080`, or the address in `tracker_address.txt` in its
user folder. A copy always stays in the user folder's `reports` folder, so a
report isn't lost when the tracker can't be reached.

## The status page (M0)

`STATUS.md` at the top of the repository is the single place that says where
the game stands: the milestone, its gate, what waits on Mark, the queues,
health and the parked specs. The lab rewrites it at the end of every session.
At the top, the page draws the road from STATUS.md's "The road" and "M0
steps" tables and its gate checkboxes: the milestones with "you are here",
the gate as a bar, and the seven steps as coloured signs.
`tools/status/server.py` shows it as a read-only page on the home network at
**http://192.168.50.209:8090** (or http://astroboy:8090), with the last full
test run from `tracker_data/last_test_run.json` (written by
`tools/run_tests.py`). The page reloads itself every three minutes, answers
nothing but GET, and leaves out any line about spoilers. A shortcut in the
Windows Startup folder runs `tools/status/start_status_hidden.vbs` at log-on;
`tools\status\start_status.bat` starts it in a window instead.

## Running the game

Needs Godot 4.7.2 stable (the lab's build uses
`C:\Godot\Godot_v4.7.2-stable_win64.exe`).

- Open `project.godot` in Godot and press F5, or run
  `C:\Godot\Godot_v4.7.2-stable_win64.exe --path .` from this folder.
- On the title screen choose **New game**. **Continue** loads the save.

| Key | Action |
| --- | --- |
| W A S D | Walk (eight directions) |
| Right-click or X | Interact: doors, bed, radio, shelf, chest, stove, workbench, landmarks; pick forage, berries and rose hips from bushes, resin from pines; a lit stove or camp fire opens cooking. In town: talk to someone, the notice board, a shop's door (in during its hours), a shop's counter (talk, buy, sell), the library's shelves. In the park: the catalog desk and staff board in the station, the kiosk's gift shelf and the suggestion box at the gate, cleaning a bathroom, emptying a trash can, picking up litter, shooing a troll badger, finding a lost party, the rent sign by the old cabin's door |
| Left-click or C | Use the held item: hammer (repairs; builds a kit at its pad; takes down a facility or picks up a bench, trash can, picnic table or fire ring), map (survey), food, firewood (also lights a fire ring), shovel (dig; fills a badger's hole), signs, markers, cairns, boardwalk, workbench kit, and puts down a bench, trash can, picnic table or fire ring. In the station: sets furniture down or hangs it, puts up wallpaper and floors, and with an empty hand picks a piece up or lifts the bed, chest or workbench to move it. In the garden: seeds, the watering can and the shovel. In town: gives the held thing, or the bouquet |
| 1 to 9, 0 or mouse wheel | Choose the held item from the item bar (the first 10 backpack slots, numbered) |
| E | Backpack (and closes screens) |
| Escape | Closes the open screen; with none open, the pause menu (resume, quit to title, quit game) |
| M | Map |
| J | The clipboard (Jobs page): Q/E change tab, W/S move through the jobs, P pins one to the screen, M shows it on the map, X follows a step's link, Escape closes |
| F9 | Report a bug straight to the tracker, with a screenshot and the save (test builds only) |
| B | The book: the park today, the ledger, suggestion cards, the Chief's letters, the notebook, badges |
| K | Crafting page: things made anywhere |
| L | Skills page (and choose a waiting specialty) |
| Y or Enter / N | Answer a question (sleep) |
| V | Show the version number |
| O | People page and calendar (Q / E to turn) |
| R | The pack, like E: the gear wall with the clothes worn and the spare clothes |
| Patches | With any menu page open, the round patches along its top turn to the others: Pack, Jobs, Map, Town, Make, Book |
| F11 | Full screen or a window (the game starts full screen) |
| F12 | Screenshot, saved to your Downloads folder as "Strange Ranger" and the date and time |
| F1 | Debug panel (test builds only) |

The lantern lights the dark while it is the held item. Saving happens only
when you sleep, or after a collapse.

## Running the tests

```
python tools/run_tests.py
```

Runs the data check, the bake check (baking twice gives identical chunks that
match the repository) and every Godot test headless, and exits 0 on pass.
Set `GODOT` or pass `--godot PATH` if Godot is elsewhere.

Two extra checks need a window:

- `godot --path . -s tests/support/perf_window.gd`: walks the whole trail with
  drawing on and reports frame times.
- `godot --path . -s tests/support/perf_visitors.gd`: 80 visitors in the
  park, 30 on screen, and reports frame times.
- `godot --path . -s tests/support/screenshots.gd` (and `screenshots_p3.gd`
  for the park): saves pictures of key moments to the user data folder.

## Tools (Python, standard library only)

| Tool | Does |
| --- | --- |
| `tools/bake_world.py` | Bakes `data/world/layout.json` into chunks, and where forage can appear (`data/world/forage.json`, by `tools/bake_forage.py`). Same input, same bytes. |
| `tools/preview_map.py` | Draws the baked world as an overview picture. |
| `tools/check_data.py` | Checks content tables: loads, unique ids, references. |
| `tools/make_placeholders.py` | Makes the stand-in pictures in `art/placeholder/` (the park's are in `tools/park_placeholders.py`). |
| `tools/place_pads.py` | Places the facility pads on open ground near the trail, from `tools/pad_requests.json`, into `data/content/pads.json`. |
| `tools/art_cleanup.py` | Turns `art/raw/` into `art/final/` using `tools/art_manifest.json`; writes `art/cleanup_report.md`. Never touches `art/raw/`. |
| `tools/gen_wiki.py` | Builds the Ranger Wiki into `wiki/` from the game data (a few seconds). Run it after the content chain on every commit. |
| `tools/check_wiki.py` | Checks the wiki: every content row has a page, no spoiler shows outside a spoiler block, every link works. `--build` builds it first. |
| `tools/run_tests.py` | Runs every test (the wiki check included). |
| `tools/gen_site_jobs.py` | **The top of the content chain** (0.11.3): running it runs every link below it and writes the content tables. Change content only here until the chain retires in M1 (decision D8). |
| `tools/check_retired_scripts.py` | Checks that the retired generators refuse to run (M0 fix 3). **Retired, never run:** `gen_6b.py`, `gen_6c.py`, `gen_6c_text.py`, `gen_0117.py`. They sit outside the chain and would undo later work; they exit with code 3. |

## Layout

```
project.godot
scenes/            Godot scenes
scripts/           GDScript, by system: core, time, weather, needs, items,
                   buildings, map, save, world, game, ui, debug, living, park
art/raw/           images exactly as delivered; never edited
art/placeholder/   stand-ins made by the lab
art/final/         cleaned, sliced art made by the cleanup tool
data/content/      content tables (JSON, one per table)
data/tuning/       tuning.json: every number that shapes play
data/world/        layout.json and the baked chunks
tests/             automated tests
tools/             Python tools (hidden from Godot)
docs/              bible, roadmap, specs, rules, status reports (hidden from Godot)
```

## Version history

The version lives in `project.godot` (`application/config/version`). Every
commit of the build raises it and adds a line here.

**How the numbers go (from 0.7.8).** The middle number moves only when a
phase is finished; the last number counts every build and runs on past 9
(0.7.9, 0.7.10, 0.7.11, and so on), so the version can't reach 1.0 early.

| Version | When |
| --- | --- |
| 0.7.x | the rest of Phase 4, Humdrum |
| 0.8.x | Phase 5, Creatures and night |
| 0.9.x | Phase 6, The whole forest |
| 0.10.x | Phase 7, A full life |
| 0.11.x | Areas 2–3: Hollowpine Woods, the Northern Line (ROADMAP.md, from 14 Dec) |
| 0.12.x | Areas 4–5: Skull Lake North and South |
| 0.13.x | Area 6: River and Swamp |
| 0.14.x | Year one complete, and the design lock |
| 0.15.x | Overhauls |
| 0.16.x | Polish: the friends' build, called "v1" |
| 1.0.0 | every phase done, the later regions included |

### 0.11.106 (2 January 2027): the map's first open

- The first time a computer ever opened the map it took about 0.12 seconds,
  while the graphics card got the paper's drawing ready. The game now does
  that as it starts, so the first open is as quick as the rest: about 0.05
  seconds in the exported game.

### 0.11.105 (2 January 2027): the folded map

- The map is a folded paper map on a wooden tabletop, with Mark's drawings.
  A region starts as blank paper, fills in with pencil as you survey, and
  turns to color once most of its places are mapped.
- The wheel turns between three views: the whole park, the region you're in,
  and close up. Names sit beside their own places, and your hat shows where
  you are without covering one.
- The job you follow has the only flag. A trail still to dig is marked with
  stakes, and the words that said "red flags" now say so.
- Trail travel is a small card that shows only when there's somewhere to walk
  to. The legend folds to a tab.
- It opens within a tenth of a second, in old games too. Nothing new is saved.

### 0.11.104 (1 January 2027): the spring story (Strange addition, piece 4)

- The first big story is in, in Lantern Meadows, from the second week of
  spring: three children in patched suits, and what they're building. It uses
  Mark's pictures throughout.
- It can be left at any time, and waits for the next spring.
- A favor can take any one of several things, and someone who isn't a
  townsperson can speak with their own portrait.
- The test player can follow a story: `python tools/run_tests.py bot_story`.

### 0.11.103 (1 January 2027): the big story shape (Strange addition, piece 3)

- Every big story has the same five steps: a hint in the park, a glimpse, a
  favor, a full-screen picture and a badge. Each comes once.
- All of it is optional. A story left at any step waits there until its season
  comes back, never holds anything up, and never starts on another's day or in
  the first days.
- Someone in town may hint at one in the day's chat line, only until it has
  been glimpsed.
- A scene can show one of Mark's pictures, full screen, cut to fit and never
  stretched. A story's badge keeps its secret until it's earned.
- There is no story in the game yet; the first is the next piece.

### 0.11.102 (1 January 2027): the Rocks page (Strange addition, piece 2)

- **The field guide has a new page, Rocks,** with 12 gray shapes, each with a hint about where to look.
- **Picking up stones, digging or breaking a boulder** now and then turns up a rock worth keeping. It goes on the page with its name, where you found it and a line of your own, and takes no room in the pack.
- **Where you look matters:** each rock has its own ground or region. Four can be found in Lantern Meadows.
- **Looking always pays off:** the 12th look in the right ground is certain to turn it up, and your looks are kept when you save.
- **A shelf for them** goes up at the station with your first one. All 12 earn a badge. No job, no coins, no deadline.
- The page comes from a table (`data/content/collections.json`), so birds and constellations can use it in M4.

### 0.11.101 (1 January 2027): your ranger, your look (Strange addition, piece 1)

- **Choose how your ranger looks** on the sign-in sheet, beside your name: two bodies, six skins, five hair styles, eight hair colors, and the ranger hat or none. They turn round in a small window while you choose. Or leave it alone and keep today's ranger.
- **Change it any time at the station,** from the pack's clothes page (Your looks). "As it was" brings back today's ranger.
- **It shows everywhere:** walking, waving, in the canoe, the truck and on the railcar, in every coat and hat, in town, and on the face by the clock.
- It changes nothing but looks. A game from before keeps its ranger exactly as it was.
- 34 of Mark's pictures from 1 January take the place of stand-ins: buildings he mended, the loose things at the newer places, and the camp pictures in gray weather, rain and snow.
- Saves are version 15 (the look).

### 0.11.100 (1 January 2027): days 4 to 21 of the playthrough (C1, notes #278 to #290)

- **The note board shows one note at a time,** each under a bold heading that says who it's from.
- **Two more cards that teach:** what to do with a visitor's question, and digging the gap in a trail with the shovel.
- **Places say how they are mapped:** where to stand, and to press X. A kit says what it is, where it waits, and to build it with the hammer.
- **A signpost at the fork by the station** says what lies each way.
- **Easier to see:** a long name fits on the "New idea" card, a survey's bar is gold and fills smoothly, fog is 15% more see-through, and the buttons on the Make and jobs pages sit above the drawn trees.
- **A kinder start:** 16 planks in the supply closet, and what was just delivered comes first in it.
- **Small things:** "Give a gift" in the talk row, a wet picture for a rainy night in the bedroll and mist for a foggy one, a reward card that keeps a place's secret, and the Chief names the river he means, only until you can cross it.
- Saves are as they were. Tests: `tests/test_beginner_01100.gd`.

### 0.11.99 (1 January 2027): what stopped a beginner (C1, notes #243 to #277)

- **A job says how.** Each first step says where to go and which key to press, on the clipboard and on the pinned note. A place to map says roughly how long a walk it is, and which way.
- **Cards that teach a thing when it matters,** once each, in a game's first two weeks: the two bars, the garden, rain, the evening, the town, a long walk, and traveling by trail.
- **What X does shows where you stand,** not only under the mouse: at the gate, and at every door in town, with the place's name and whether it's open.
- **A kinder first week:** seven dry days, and a few meals in the pantry.
- **Small things:** the wood box has its name, the notice board and a leaf heap are out of the way, a camp nobody slept in is packed up in the morning, the survey bar is thin and in sight, and the journal's words and a shop's buttons stay on their paper.
- **For the lab:** all 35 notes, sorted: `docs/Beginner Playthrough Notes.md`. Tests: `tests/test_beginner_0199.gd`.

### 0.11.98 (30 December 2026): what the year check found (M3 piece 7)

- **A notice post no longer takes X from what's nearer.** At one place on the railway the job couldn't be finished from most sides, because X kept opening the notice. A maple by another post had the same fault. And a tapped maple now says that X looks in its bucket.
- **The map goes on from where it brings you.** At some places it set you down just off the trail, and then offered nowhere to go.
- **For the lab:** the test player can play a whole year and into the next (`SR_GOLDEN_YEAR`), uses the map to travel, sets off for night work in time, and writes the day each region and place opened. Tests: `tests/test_year_check_01198.gd`.

### 0.11.97 (30 December 2026): a tool belt, and fewer keys (M3 piece 6, #192)

- **Tools hang on a belt.** Each has its own peg, always the same one, and takes no room in the pack. The lantern and the compass hang at the end and work by being there.
- **The item bar has two sides,** tools and pack. Q turns it over, and each side remembers what you last held. The pack page turns over with it.
- **X brings the right tool.** At a log, a boulder or brush, X clears it with the tool it needs, whatever is in your hand. It never fells a tree or digs.
- **The lantern lights itself** once it's dark.
- **Tab opens the menu** at the page you last looked at. The old page keys still work; the game just doesn't teach them any more. Skills are on the journal page, the version is on the Esc menu, and a Keys card there lists everything.
- Saves are version 14. A game from 0.11.57 on opens with its tools on the belt, and says so once.

### 0.11.96 (29 December 2026): mushroom patches, a fonder pet, two campgrounds and a trunk

- **Mushrooms grow in patches.** Three to five at the foot of a tree, pale caps with a dark edge, never hidden behind another tree. One press picks the patch: the ranger stoops and they come up one by one. Fewer places than before, about as many mushrooms. The morning after rain, patches come up beside trail you dug.
- **The pet tells you when it helps.** A line the first time in each way, then a mark over its head. From five hearts the dog digs things up on a walk and the cat brings home what visitors lost. At ten hearts there is a picture (a stand-in for now). Rain fills the bowl.
- **Nose Island and Birch Point are campgrounds.** Clear the pitches as part of opening them. On days campers come there are tents, people about, and a fire of an evening to warm at, cook on and hear a story by. They pay a little. The cave, the beach and the skating are as they were. A game with them open already has the campgrounds at once.
- **A storage trunk.** Made at the workbench, known from the start: set it down in the station or a shelter and it holds 20 kinds of thing. The Old trunk from the carpentry holds things too.
- Saves are version 13. Every game since 0.11.57 opens.

### 0.11.95 (29 December 2026): Mark's play notes, and two places cut

- **A trail that joins up says so.** Dig, clear or board the last gap and a chime plays: "Your trail joins up with the next stretch", or the name of the place it now reaches.
- **The pet stays with you.** It forgot it was walking along every night and every time a game was opened, and X in the field could send it home. Now it stays until you send it home, at its bed. In a game from before, ask it along once more.
- **Right-click answers question boxes,** choices and the naming cards, the same as left-click.
- **Two places are cut:** the waterfall north of the lake and the elves' post office. The elves are still here, with their doors at the foot of the big hollow tree. A game that had either place opens without it, and a sign that named one is on the ground nearby, to pick up.
- **Fixed from play:** the map's red dot is there again while someone is lost. The Old Bridge is called that everywhere, and its job says where to stand to mend it. The station's kitchen has the big cream range, so you can see it's been built.
- Saves are version 12, and games from 0.11.57 on open.

### 0.11.94 (29 December 2026): River and Swamp

- **The last of the six regions opens (M3 piece 5).** Six new places, and the two that moved in from the lake. Every region of the park now has its way in and its places.
- **Two ways in.** The high water in Lantern Meadows can be let down, with something the Northern Line gives you, and it takes a night. The last place in Skull Lake South opens it too, without that.
- **Two starts.** One on foot from the meadows, one by the river, where the canoe now lands. Each leads on by itself until the last place asks for both.
- **A bed in the swamp.** The spring flood gets in every year. It wants pumping out before you can sleep there, and what's in its locker stays dry.
- **A new fuel** that dries before it burns, and then burns more than twice as long as firewood in any stove.
- **The last place** takes three nights, in any weather and any season.
- The test player plays this region too. Stand-in pictures until Mark's sheets come. Saves are version 11, and games from 0.11.57 on open.

### 0.11.93 (28 December 2026): a real railway, and a reason to eat

- **The railway is laid again, two tiles wide, with Mark's own track.** Long level stretches, smooth curves, a proper bridge, a buffer at each end, and weeds on the part nobody has opened yet.
- **The railcar rides the rails.** Left and right drive it. It gathers speed, rolls to a stop, pumps its handle as it goes, and never leaves the track. When something stops it, it says what.
- **A proper meal the day before means you wake full.** Without one you wake at two thirds, and the morning says so. At a camp, or after passing out, it's a third less than before. The first three mornings are full whatever you ate, and there are always beans in the station's chest in the first week.
- Games from before open with everything they had: signs, camps and things put up on the new line are moved beside it, and trails to the old line are carried on to the new one.
- **Fixed from play:** the map's names no longer lie on top of each other or on the region badges, and a place's name shows when you point at it. The park's arch says "Ranger off" on your day off. Litter crews pick up all day, not only at night. Notices wait their turn instead of covering each other. A shop minding itself says so when you walk in. A place not open yet says why. An axe swung at a barrier says why it won't do. The journal's evening page no longer runs under its buttons. A big old tree that was drawn with its top cut off has its crown.

### 0.11.92 (28 December 2026): how to join a place to the trails

- A job that asks you to join a place to the park's trails now says how: dig with the shovel between the two red flags on your map, about so many tiles, side by side. It only said "Join it to the park's trails". The pinned note and the map say it in short.
- When the digging is done and something still blocks the trail, the job names it and the tool for it, a red flag marks it on the map, and an arrow stands over it. Before, the flags just vanished.
- The job's own flag no longer covers one of the two red ones.

### 0.11.91 (27 December 2026): nobody left on the wrong side of the river

- **Skull Lake South, step 6 of 6 (M3 piece 4): what the review and the test player found.**
- Its trails start at the river landing, and one joined to the landing now counts as joined to the park's. Before, the first place could never be opened, by canoe or on foot, so nothing after it could be either.
- With only the canoe to bring you back, you can't be stranded. When it's put away for the winter you come home with it, and if you wake up on the other side of the river from it, it's brought back.
- Quitting out on the last place, or paddling down the lower river, leaves you there. It used to put you in the station's bed.
- A game that had already opened one of the four places that moved isn't sent there, by a job, a lost visitor or trail travel, until that region is open.
- No look is taken from the lookout after dark. The clipboard's map shows where the first place's locker is.
- X by the radio in the lookout is the radio. The stove stood so close that it was often the stove.
- The test player can play the region, on foot and by canoe.

### 0.11.90 (27 December 2026): the way back over the river

- **Skull Lake South, step 5 of 6 (M3 piece 4).** Its last place waits until the other five are open; until then its notice says how many are. The two places that moved in don't count. It goes up in three spans, one a day, from ordinary planks, rope and nails, and after each you can walk out farther over the water.
- The canoe goes under it. The gate at its far end stays shut until River and Swamp is built.

### 0.11.89 (27 December 2026): somebody on watch, and somebody late

- **Skull Lake South, step 4 of 6 (M3 piece 4).** Its lookout still stands and needs somebody in it for one shift: four looks of an hour each, in one sitting, with anything seen called in on the radio. It has a bed.
- **Hikers stay out overnight.** They sign the register and sign back in. Now and then a party is late: go and look, and they leave a tip and a good word; leave them, and they walk out by themselves the next day, with nothing lost. Nobody sets out in winter.
- The map draws a circle where late hikers are waiting. New kind of job step: keep watch.

### 0.11.88 (27 December 2026): the first three places south of the lake

- **Skull Lake South, step 3 of 6 (M3 piece 4).** Its first place is a home to mend, with a bed and a locker to stock for whoever comes by. Its crossing is set by hand, and everything east lies beyond it. Its planting changes with every season after, and gives berries in the summers that follow.
- Each of them shows the next one on the map. Stand-in pictures until the art request. Save version 9: every game gets the new home, empty.

### 0.11.87 (27 December 2026): the land south of the lake, and two ways in

- **Skull Lake South, steps 1 and 2 of 6 (M3 piece 4).** Its clearings, old trails and river landing are laid, and its creek is too deep to wade but for one place. Nothing moved in the regions already open. Its places can't be opened yet.
- **Two ways in:** down the river past a chain of logs, or down the creek past the log jam. A hooked pole from the Northern Line's heavy work opens either one, and a game that has done that work finds the pole in the station chest.
- **The canoe can be built sooner:** by the old bridge, once the Northern Line is open. It can't land where a region is still shut.

### 0.11.86 (27 December 2026): the sites are spread more evenly

- **Four places moved (Mark, 27 December).** Skull Lake North had 19 of the park's 50 sites. Two of its optional places now stand in Skull Lake South and two in River and Swamp, which are both still to open: 15, 8 and 8 with the ones planned. Their creatures, jobs and rewards went with them. The seven on the main way and the three on the lake didn't move, and neither did anything else in the park.
- **Older games** keep a moved place they had opened. One they had only found is to be found again in its new region. Save version 8.

### 0.11.85 (27 December 2026): the railcar has its words, and the test player lights fires

- **The railcar's line on the reward card.** Opening Hollowpine's last place gives the railcar, and the card showed a code name for it. It now says how to ride. A test holds every such reward to having its words.
- **The test player keeps warm (Mark, 27 December).** It carries its bedroll and firewood, lights a fire when it's cold and no door is near, and sleeps by it when bed is too far. In a blizzard it goes indoors and waits. It also uses the right tool on every spot, answers what a sign names, keeps the supply shelf clear for orders, works on through a cold night, and leaves small jobs it has no way to do.

### 0.11.84 (27 December 2026): Skull Lake North leads you on (M3 piece 3)

- **One place after another.** The far bank used to put up to 16 jobs on the clipboard as soon as you crossed the river. Now one place shows, and each place you open shows the next. Its jobs come when you find their places, in any season.
- **Three new places.** A second home on the railway, which you mend and furnish yourself. The end of the line, where three heavy loads have to come by rail. And a last place that waits for the other six, and brings the south shore within a short walk.
- **The railway runs to the end.** Mend the line where the trail crosses it, and the railcar goes all the way. Heavy loads ride on its flatbed and can't be carried. What's on the flatbed counts for building when it's alongside, as a supply crate does.
- **The far south is shut,** on foot, by canoe and over the ice, and says so.
- **Older games open as they were.** Jobs already on the clipboard stay, the map shows what your opened places show now, and parts already earned are given back.
- Its places have stand-in pictures until Mark has played it.

### 0.11.83 (26 December 2026): the Northern Line at night, and over the river (M3 piece 2, parts 4 and 5 of 6)

- **The night place can be finished.** Its lamp burns oil, from the grocery or the catalog. The nights it burns add up, wherever you sleep; letting it run dry loses nothing.
- **Something comes in October**, on one night a year. If the line is cleared too late for it, it comes on the next full moon, that once.
- **The last place can be finished.** Its crossing joins the rails over the river, on foot and by railcar, and opens the far bank. A fallen tree is as far as the line goes for now.
- **The river says why.** On the Northern Line's bank, the water (or the thin ice in winter) says why there's no way over yet.
- **A door that is shut** in the rock says so. What's behind it is for later.
- **"You'll need" lists more.** A job whose rails take planks and nails, or whose lamp takes oil, now says so on its card.
- **The canoe goes under** the Old Bridge and the new crossing.
- **Nobody is left over the river.** An older game that stopped on the far bank before it opened wakes at the station.
- A check that everything placed on the land has its picture, so nothing shows as a pink square.

### 0.11.82 (26 December 2026): the Northern Line leads you on (M3 piece 2, parts 2 and 3 of 6)

- **Each place leads to the next.** Opening the region shows its first place and one hint in each region beyond it. Each place you open shows the next, and the last one waits until the other four are open. Its notice says how many are.
- **The first three places are there to do**, with stand-in pictures: rails to mend, a lookout to rebuild a part a day from its own fallen timber, and the rock to break off the line. The night place's lamp can be cleaned, and the last place's work is listed. Their nights and their crossing come in parts 4 and 5.
- **The far bank opens either way over**, by the Old Bridge or by the last place on this side. The 20 jobs that waited for the Old Bridge now wait for the far bank to be open.
- **Older games open.** Saves are version 6: each gets the new lookout, empty, and a game already in the region is shown its first place.
- A place's trail may now join the railway as well as a trail.

### 0.11.81 (26 December 2026): the Northern Line's land (M3 piece 2, part 1 of 6)

- **The Northern Line has places to go.** The clearings, the broken trails and a road from the old pine are on the land. Their jobs come in the next parts. Nothing moved in the other regions.
- **The line is blocked.** The railcar stops where rock has come down across the rails, and a line says why. A hammer breaks it up.
- **The river is a border.** Its summer ford and its winter ice are there only once the regions on both banks are open. The canoe can't land on a bank whose region is shut, and says so. Someone left behind a shut border by an older game wakes at the station.
- **The place on the far bank counts with Skull Lake North** (Mark, 26 December).
- **Mark's Art Request 50 pictures are in:** the ghost train, Carl, the badge and the region's emblem, cut by `tools/cut_ar50.py`. The emblem is on the map; the rest wait for their night.
- For the lab: a region built after games began is baked in its own step, after the forage is drawn (`tools/ring_lines.py` `bake_later`), so nothing already in the park moves.

### 0.11.80 (26 December 2026): the pinned note has its picture

- **Fixed: a pink square on the "On the station board" notice.** Its picture was never made. The notice now shows the job's own badge, like every other job notice.

### 0.11.79 (26 December 2026): the Hollowpine Woods lead you on (M3 piece 1)

- **The map shows where to go next in the Hollowpine Woods.** Opening the Old Fire Road marks the first place, and each place you open marks the next: a small circle with a vague name, or the real spot when you've seen it from a lookout.
- **The woods' last place waits for the other four.** Its notice says how many are open so far. A game that has already begun it carries on.
- **Fixed: the Charcoal Kiln's ash pit asked for firewood.** A later job's spot on the same tile took the press. It now appears only with its own job.
- **Fixed: the dig flags to the Charcoal Kiln and the lookout.** They marked a dig straight over the ridge and the river. They now mark the few tiles where the Kiln Track stops short of the Old Fire Road, and the job points at the Kiln Track.
- **Fixed: trail to dig with no flag on it.** Further into the woods, an old trail stopped two tiles short of the Kiln Track with nothing to show it, and one flag never came down.
- **Fixed: rewards lost to a full chest.** With a full pack and a full station chest, a job's reward, a gift or a parcel was gone, and one of them is needed to finish the woods. The chest now makes room. A game that lost a part a job needs gets it back.
- **Fixed: a book from the bookshop's people came twice, or not at all.** A second copy went to the chest when the pack had room, and nothing came when it was full.
- **A place opens only when its own job's work is done.** The last place can't be built and signed ahead of the others, and the lookout needs its aerial up. Places already open stay open.
- **Fixed: a night in the Fire Tower as winter came shut you in till spring.** The snow closed its trail and map travel with it. You now come down to the station ahead of the snow, and a game saved up there opens at the station.
- **Shut gates say why, and give nothing away.** The shortcut gate home opens from the woods once the last place is open.
- Older games open with everything they had, and their maps show what their opened places show now (save version 5).
- For the lab: `jobs.gd` split into four files (2,486 lines to under 1,500), and 14 more numbers moved to tuning.

### 0.11.78 (25 December 2026): a second park gets its own name

- **The naming card always offers a name you can use.** A name can only be used once, so if another park is already Dusk River Park, the card starts with "Dusk River Park 2", then 3 and so on. It can still be kept or typed over.
- A computer that has never saved a game no longer writes errors in the log at the title screen.

### 0.11.77 (25 December 2026): ten new sounds, and Dusk River Park

- **Mark's ten sounds are in** (Sound Request 2): the saw, a finished building, your ranger yawning, shivering, eating and waving, and a hello from everyone in Humdrum as a talk begins.
- **The park is Dusk River Park again.** Duskwood is the whole forest, as the title sign says (Mark, 25 Dec). The naming card on day one has "Dusk River Park" filled in, to keep or to type over. A park already named keeps its name.

### 0.11.76 (25 December 2026): ripe crops are saved, and the Duskwood sign

- **When the season turns, the garden's ripe crops go into the station chest** (Mark). If the chest is full they go into your backpack, and a morning line says what went where. Unripe crops still wither.
- A plant that gives more than one picking gives its last one, then withers.
- The garden's warnings near the end of a season say this now, in place of telling you to pick everything that day.
- **The title sign says "Welcome to Duskwood"**: Mark's new picture (Art Request 49), cut by `tools/cut_ar49.py`.

### 0.11.75 (25 December 2026): the park is Duskwood

Mark named the whole year-one park Duskwood.

- **The park is called Duskwood until you carve its sign,** where the game said Dusk River Park. The carving card starts from Duskwood too. A park already named keeps its name.
- The river, the landing and the book keep the name Dusk River. The title picture still says Dusk River Park until Mark redraws it (Art Request 49).

### 0.11.74 (25 December 2026): a fire keeps you warm

The test player passed out from cold 9 to 15 times a spring. Mark asked that the first days teach what to do about it.

- **The first job ends by lighting the station stove.** Once the wood is stacked, a line says to press X at the stove, and that the red bar is your warmth. A stove lit earlier counts.
- **The first time your red bar drops in the park,** a line says the bedroll and one firewood make a fire anywhere, or that the bedroll is in the station chest. It comes once, well before the first warning.
- **The first cold warning says what you can do now:** with the bedroll and firewood in your pack, press C to light a fire. Otherwise, find a fire or go inside.
- **After passing out from cold,** the morning note names the bedroll and one firewood too.
- How fast you get cold hasn't changed.

### 0.11.73 (25 December 2026): Mark's ten notes from his spring

Mark played 0.11.72 from day 1 into summer; these are his tracker items #216 to #225.

- **Picnics happen at the picnic tables** (#218). Families were having theirs on the gate they came in by, which looked like a crowd stuck there.
- **Campers stay in their tents until half an hour before they leave** (#222), then stand by their own tent, not in a heap on the path.
- **No litter falls on the road to town** (#221), where reaching for it walked you out of the park. An older game's is swept from there.
- **A pet along with you never takes the press** (#224): X does what's in front of you, and only sends the pet home when there's nothing else.
- **The garden warns you** (#223) three days before the season ends and on its last day, and when you plant something that can't ripen in time. Plants still wither when the season turns.
- **A night in the bedroll has its own picture** (#217), by the campfire, and a night shows one kind of weather: no stars over rain, no pink dawn before a gray morning. Gray, rainy and snowy camps are stand-ins until Mark draws them.
- **Full hearts say what's next** (#225): the Social page tells what the last two hearts are for.
- **The gate:** the old gate is gone (#219), Closed today hangs under the park's name, the name sits in the middle of its board (#216), and the bathroom stands clear of the arch (#220).
- Parties are "a family of 3", not "3 a family".

### 0.11.72 (25 December 2026): a build for friends (M2 piece 9)

For the friends' spring (`docs/Friends' Spring Spec.md`, approved by Mark 25 December).

- **The friends' build** has no F1 panel and no Playtest start on the title. The lab's own build keeps both.
- **F9 in the friends' build** saves one file in Downloads for the friend to send to Mark: the picture, what they wrote, the save, the last events and the game's log, with the computer's folder names taken out. Nothing goes over the network. `python -I tools/tracker/read_report.py <file.zip> --from NAME` puts it on the tracker.
- **Continue lists your parks** when this computer has more than one (part of #215), the last played first, with the day each has reached. With one park it opens at once, as before.
- **A page for friends**, `docs/playtest/friends_start_here.pdf`: opening the game, the keys, saving, F9, and the cozy sheet at the end.
- **Mark's art for the gate and the night** (Art Request 48): the arch in summer and in snow, its lantern, and the ranger's window on a clear, rainy or snowy night and at dawn. The arch is wider than the stand-in, and a long park name is cut small enough to stay on its board.
- **The old bridge can be mapped where the map's mark is:** X at the gap maps it and says why it's shut. Before, only a post 15 tiles back counted, and nothing said so. The Player Bot found it.
- The Player Bot reads places marked from a lookout, and goes indoors to a job's furniture.

### 0.11.71 (24 December 2026): the polish pass (M2 piece 8)

Mark's play notes of 24 December, so a friend's first week has no rough edges.

- **The first day** opens with the Chief on the radio, and closes with a word from them about what you did.
- **An arch stands over the road at the park gate** (#206), with the park's name on it once you carve the sign, snow in winter and a lantern at night. The first time you walk in from town, the view stops on it for a moment.
- **Fewer loose stones** (#207): about a fifth as many, spread out, and none on a trail.
- **Messages all read the same way** (#208): short, no brackets, "2 of 5", "Press X". The data check fails on one that isn't.
- **Letters from home** (#209): press C on the letter to read it. In the Log they have a heading of their own.
- **The Hum Stones** (#210): a wrong stone only sounds wrong, and the ones you got right stay. Once you have the tune, one press plays it all, once a night.
- **The stove takes wood** from your backpack, then the wood box, then the chest (#211).
- **Night between the days** (#212): the room darkens, a window shows that night's weather and moon, and morning comes up. About four seconds; any key skips it. Passing out has a shorter one.
- **Two warnings before you pass out** (#213), for energy, warmth and the hour, and the bar flashes at the last. When you pass out hasn't changed.
- **Fast travel** (#214) shows the station and the nearest four places, with the rest behind "More places".
- **Custodians** (#204) also pick up the litter around what they look after, and one with nothing to do takes on what is nearest the gate.
- The arch and the night pictures are the lab's stand-ins until Art Request 48.
- **Under the hood:** two new files, `overnight_screen.gd` and `gate_arch.gd`, both named in the spec. Saves are as they were.

### 0.11.70 (24 December 2026): one screen stack (M2 piece 7, O6b)

- **Every screen closes the same way**: Esc, or the key that opened it. Esc closes only the one on top. The backpack and the map also close with N, a chest with the X that opened it.
- **A key pressed over a menu does nothing in the park.** Before, one or two could slip through to the world.
- **Esc closes a long note at once**; X still turns its pages. On a card with a text box, one Esc closes it, not two.
- In a shop and the catalog, Q turns the tabs or the place orders go. The labels said E too, but E has always closed the sheet.
- The pause menu says what is true: the game saves when you sleep, and when you quit.
- **Under the hood:** `screen_stack.gd` is the one owner of which screen is open (D7), and every key goes down one path. The talk box and the pause menu have files of their own, and `main.gd` is down from 1,553 lines to under 1,000; `check_rules.py` now holds it under 1,300. Five rules that sat in screens moved to the systems that own them: when the pet is offered, how fast a pastime passes, what a shop or the catalog will sell and for how much, a full pack, and what closing a journal page does. Saves are as they were.

### 0.11.69 (24 December 2026): sound sliders, and places for the next sounds

Mark's notes on 0.11.68.

- **Music and Sound are sliders** in Options, not buttons. A loudness chosen before carries over, and letting go of the Sound slider plays a sound so you can hear it.
- **Every sound is 10% quieter.** The music is as it was.
- **The first morning has its own music**, `meadow-first-day.wav`, once, before Across the Wildflowers.
- **Ten more sounds have their places**, silent until Mark's files come: the saw, a finished building, the ranger (tired, cold, eating, a hello) and four wordless hellos for the townsfolk. `docs/audio/sound_request_02.md` asks for them.
- The polish pass is specced in `docs/Polish Pass Spec.md` and waits for Mark's yes. The one-page cozy sheet for friends is `docs/playtest/friends_cozy_sheet.pdf`.

### 0.11.68 (24 December 2026): one game, not two, part two: sound (M2 piece 6, #189, #185)

- **The game has sounds.** Footsteps by the ground under your boots (grass, trail, cobbles, boards, shallow water), the axe, shovel and hammer, picking things up, water, doors, the gate, sheets opening, coins, and a job finished. Mark made all 20 from Sound Request 1. `data/content/sounds.json` says which plays for what; a sound whose file isn't there is silent.
- **One quiet sound under the music**: birds by day, the street in town, crickets at night, rain, wind in winter and snow, and running water when you're near it. None indoors.
- **Options has a Sound setting** beside Music.
- **The old music is out (#185).** Ranger Station Morning and Trail Through the Pines are retired to `docs/audio/retired/`, and Snowbound Ridge plays only on winter days outdoors. Mark's three new pieces are in: **The Owl's Late Watch** at night, **Embers on the Hearth** indoors, **Lanterns at the Edge** at a festival. The title plays Across the Wildflowers. Each piece has its own loudness number, so none jumps out.
- The bicycle on Main Street stands by itself, without a square of fence behind it.
- `tests/support/listen_sounds.gd` records what the running game plays and prints how loud each sound is, since the lab can't hear.

### 0.11.67 (23 December 2026): one game, not two, part one: the look and the gate (M2 piece 6, #189)

- **One grass.** The town stands on the park's own grass. 123 town pictures had their lime recoloured, shade for shade, by `tools/town_green.py`; Mark's originals are kept in `art/raw/town_lime/`. The town's maples are green in spring and summer, like the park's.
- **One arrival.** Walking into Humdrum brings up the same wooden sign as a region.
- **One map.** Humdrum is marked at the gate on the park's map, and in town X switches between the two maps. The town's plan fits the paper now, and no name covers another.
- **The pet comes too.** A pet that is along follows you through the gate and down the streets, waits outside shops, and keeps up on a trail. X gives it its pat in town.
- **Sound Request 1** for Mark: `docs/audio/sound_request_01.md`, for part two.

### 0.11.66 (23 December 2026): green trees in spring, and Art Request 47 (M2 piece 5, Mark's answers)

- The maples, birches and aspens are green in spring and summer. Their red and gold is kept for autumn and winter. A row in `art_variety` can name the green picture of any version.
- The Bird Blind's log is full after three days in the hide, not five (Mark). A game that already has three or four finishes it at its next visit.
- The map's dig flags follow the old trail to a site: they stand at the next gap to dig. The Trout Pool's stood on the wrong bank of the river, and the Bird Blind's were off the trail too. Brush on the trail is not flagged as a gap.
- Art Request 47 is in: one pair of wheel ruts down the middle of the cart trail where it runs straight, barer patches on the faint path, and a drowned trail post, drift and reeds in the high water. Cut by `tools/cut_ar47.py`, which matches Mark's earth and water to the game's.

### 0.11.65 (23 December 2026): a journal that doesn't repeat, and the park code split (M2 piece 5, part 5b)

- The evening journal takes a line you haven't read before one you have, and in spring none comes back within 28 days (#184). In the other seasons a long run of quiet days can still bring one back: they have no quiet lines of their own yet. A moment with nothing new to say gives way to another. 78 new draft lines, most for what happens every day in spring, and some for a quiet day.
- The journal no longer writes "Saw a a site at dawn today": only a creature you can say "a" before is a sighting. Nor does it write about rain that hasn't fallen yet.
- `park.gd` is split, with no change to play: the visitors are `park_visitors.gd` (`park.visitors`) and the staff, cards, letters and weekly report are `park_office.gd` (`park.office`). Its numbers moved to tuning. The save keeps its shape. `check_rules.py` holds all three under 1,500 lines.
- Art Request 47 (`docs/art/art_request_47_spring_park.md`): the cart trail, the faint path and the high water.
- The Player Bot finishes Lantern Meadows for the first time: it follows the map's hints, digs round trees, sleeps in the nearest bed, orders what a repair needs and can do the Bird Blind and the Hum Stones. What it found about a first spring: `docs/First Spring Pace.md`.

### 0.11.64 (23 December 2026): regions that open, sites that lead to sites (M2 piece 5, part 5a)

- The park is six regions, opened one after another: Lantern Meadows, the Hollowpine Woods, the Northern Line, then the last three in any order. The game says "region" everywhere, never "area" (Mark's region rules, 23 Dec).
- Each Lantern Meadows site shows where to go next. The two lookouts, the Scenic Outlook and the Static Tower, put places on the map at their real spot, by name; the others give one small circle with a vague name. The first survey shows two places, and Kettle Pond waits for the Old Cabin.
- Every border of Lantern Meadows has a barrier that says why it's shut: the chained gate, a fallen tree, high water, the washed-out bridge. The fallen tree goes once the Northern Line is open. The bridge can't be mended before then either, in any game: mended early, it used up the irons the railcar needs.
- The map shades closed regions and shows nothing in them; opened ones have their name and a dashed border.
- Fast travel lists the station, every site you've opened in this region, and the first one you opened in each other region. The bridge's end is off the list.
- Saves are version 4. A game from 0.11.57 on keeps every region and site it had open (two real 0.11.63 saves in the tests).
- Changing the map no longer moves forage around the park: `region.json`'s `forage_draw` names the changed tiles, and every other spot stays where it was.

### 0.11.63 (23 December 2026): birthdays come first, and Wren's new faces

- On their birthday, Bev and Sol say so before anything else, once. A favor, thanks or news that was waiting comes after it, the same day (Mark, 23 Dec).
- Wren's four faces are Mark's new ones (Art Request 46): dark curls, a leaf in her hair and the yellow apron she wears in town, on the same cream as the others. `tools/cut_ar46.py` cuts them.
- Specced, not built: the park in spring (`docs/Park in Spring Spec.md`), with Mark's region rules.

### 0.11.62 (23 December 2026): the review's fixes, and the talk code split (M2 piece 4, t4 and t5)

From the review of 0.11.61:

- When someone thanks you, passes on news or asks a favor in place of their daily line, that line is kept for another day. It used to count as heard.
- A line about someone's shop is said only in their own shop, not in one they're visiting.
- In a heart scene, the box you answer in shows whoever spoke last. A line of description has no name over it.
- The tests now finish every spring favor of the four and check its pay, and start each scene in its real place and hour.

The split:

- No change to play. `talking.gd` goes from 2,170 lines to 1,373, with no function over 60; the rule scans hold it there. The town's news and Gazette, the park visitors' talk, the welcome and first meetings, and the Humdrum Hour have files of their own. Its last bare numbers are in tuning.
- The save keeps its shape.
- Every face, sprite and scene picture of the four was looked at in play. Wren's four faces are asked for in Art Request 46.

### 0.11.61 (23 December 2026): something new to say all spring (M2 piece 4, t1 to t3)

- **New before old.** Anyone in town says a line you've never heard before one you have, unless it's a festival or someone's birthday. A spring of daily talks with Wren, Marge, Bev or Sol repeats nothing (tested in five games; lines used to come round again from day 9).
- **51 new spring lines** for the four, written from Mark's voice sheets: spring, rain, days off, Lantern Night, and Bev's and Sol's birthdays. They're drafts for Mark to read.
- **Marge has a spring favor**, asked from 1 heart: two coils of rope.
- **The answers in heart scenes work with X.** They used to open as a full-screen list where X did nothing. Now the question is asked in the talk box, with the person's face and one answer already picked. A scene's lines sit low on the screen, so you can see the people in it.
- The last six lines that said "dollars" say coins, and the money scan now catches the word.

### 0.11.60 (23 December 2026): coins you can read (M2 piece 3, O6a, #183)

- Money is coins everywhere (D13). On screens it is a coin and a number, "4,750"; in sentences it is "1 coin" or "4,750 coins", the townsfolk's lines too. "Gold", "g" and "$" are gone. No price, wage or reward changed.
- The tag round a number is wide enough that Mark's sprig no longer covers the last digit: the pack, shops, the catalog, the Ranger's Log.
- Long names go on to a second line and the card or tile grows to hold them: shop goods, the crafting list, jobs on the clipboard, rewards, items needed, trail travel, the pinned job's note and the finished card.
- Going down a long list with S or W keeps the chosen job or recipe in view.
- The words had run past their tiles because each was sized before it got its small print. They are measured on the real screens now, by `tests/test_o6_coins.gd`.
- A new rule scan fails if any line calls money gold or g.
- A job finished before this build keeps the words saved with it ("40 gold") on the clipboard's Done page.

### 0.11.59 (22 December 2026): the magical firsts (M2 piece 2, #193)

- The first time something truly strange happens, a short scene plays before the finishing card or the "new sketch" message: a few seconds, one line, any key to go on. There are seven in a first spring, among them the last stone and the first look at Gord. Each plays once in a game. One still waiting when you quit plays when you come back.
- The scenes are built from the art already in the game. The clock stops and messages wait while one is up.
- In a game already under way, a moment that has passed stays passed; the others still play.
- Pressing a key twice as the first night's picture fades no longer ends it twice.
- What comes up by itself when play is free (scenes, journal pages, finishing cards, map changes) moved out of `main.gd` into `scripts/ui/up_next.gd`. The save keeps its shape.

### 0.11.58 (22 December 2026): M2's first fixes (#196, #198)

- **#196:** a campground built in any season brings its creature the next morning. It used to come only in spring, and only once a jackalope had been sketched, so a campground built after spring waited for year two. The big summer campground counts too. What the creature loves can now be had all year, so its job can be finished in any season. A game already past spring gets it the morning after loading.
- **#198:** opening the Scenic Outlook marks the Trout Pool, the Picnic Terraces and the Hum Stones roughly on the map. Opening the Old Cabin marks Kettle Pond and the Bird Blind. They are rumor circles: the places are still to be found.
- Nothing about the save changed.

### 0.11.57 (22 December 2026): the review of O5 (M1)

- A separate read-only review of all of O5 (0.11.53 to 0.11.56) found four things, fixed here with a test for each that could go wrong in play.
- **Fixed:** hired staff and visitor types were not checked on loading, so taking one out of the game would have caused errors in a save that had them. Staff, their role, job applicants, visitors, their oddballs, and the places parties, badgers, signs and plans name are checked now. A search for a lost party that was let go ends.
- **Fixed:** Continue missed some missing parts of a damaged save (this week's park numbers and today's wellbeing), since the title's game has not begun. It names them now.
- A cabin's rooms are a part a save must have, not one filled in without a word. The load_fallbacks scan also catches that way of writing it.
- Every sample save loads as in 0.11.56.

### 0.11.56 (22 December 2026): O5 piece s4, ids checked and the pattern for later (M1)

- On loading, an item, job, building, person, book, piece of clothing or place the game no longer has is left out, and the events log (F9) names it. The rest of the save loads. An item's slot is left empty, so nothing beside it moves.
- Where a save holds ids is one table in the save system (`ID_PLACES`), used once before anything loads. The checks four systems made for themselves, without a word in the log, are gone.
- The next change to the save has its pattern: a numbered step in `SaveSystem.steps`. A test takes the version 3 save through a made-up version 4, and another fails if a version has no step or no sample save.
- The year-one simulation fails if a load ever lets go of something the game still has.
- O5 is built; next its review and check build.

### 0.11.55 (22 December 2026): O5 piece s3, loading reads plainly (M1)

- Loading a save reads each part it must have, with no made-up value when one is missing (about 400 of those are gone). A save missing a part is refused before anything changes, and the title names the part: "This save is missing a part: clock.day"
- Each system sets its own starting values for a new game, instead of loading an empty save.
- **Fixed:** F1's fresh start over a game under way kept the old game's chests, repairs and stove fires. The buildings now start anew too.
- A save file stores 3 as 3.0. Making whole numbers whole again is done in one place now, the save system, instead of six.
- A new rule scan, load_fallbacks, is held at zero. Numbers in code: 638 to 634.
- A save made in 0.11.53 or 0.11.54 opens as before: every system's variables were compared with 0.11.54's after a new game and after loading each sample save.

### 0.11.54 (22 December 2026): O5 piece s2, the old saves let go (M1)

- The rest of the code that only patched saves from older builds is deleted, with its four lines of text: the split station's rearranging, the walled-off check, regrown trees over dug trail, the town ledger's repair, stuck parcels and stale lost things, the old flag stores, the postcard queue and the "While you were away" card.
- **Fixed:** Playtest start on the title stopped on an error before the sign-in sheet. It opens again.
- The playtest start plays First Days through (the pine, the sign, the storm mess, the mayor, the gate survey) instead of the opening from before it, so it is a game like a player's. The first-week limit on the clipboard applies there too.
- The opening from before First Days is now only in the tests (`TestCase.old_opening`).
- A save made in 0.11.53 opens as before.
- Tests: `tests/test_o5_saves.gd` finds no old-save code, comment or text left. A test presses the title's Playtest start. Tests that only loaded old saves are gone; #168 and #169 are now tested by playing the favors.

### 0.11.53 (22 December 2026): O5 piece s1, the version 3 save (M1)

- **Saves are version 3, the fresh start** (D5). A save from before is not opened: Continue says "This save is from an older test build. Start a new game?", and the old file is left alone.
- Each system saves its own block under its own name, `place` and `facts` among them, and meeting people and slow time are inside the talk's block. `GameSession.LOAD_ORDER` is the one list of what loads and in which order.
- While a save loads, nothing is announced and nothing outside a system changes. The world is made to match once, afterwards, in a fixed order (`_after_load`).
- What only mended old saves on load is gone: the year's catch-up, the stuck favors, the dock put up by mistake, the jobs worked out for a save without any, and the old memory stores.
- **Fixed:** the "First canoe trip" and "First drive on cart trail" badges were only ever given by loading a save. The first trip gives them now. The key at the Halt was put in its room again on every load (not seen in play).
- All 35 sample saves held the same state after loading as they did in 0.11.52.
- Tests: `tests/test_o5_load.gd` (eight new). Nine tests that only covered old saves went with it.

### 0.11.52 (22 December 2026): the friends list, closest first; the O2 check build (M1)

- **The People page is sorted by friendship** (tracker #186): the closest friend is at the top, and the order moves as friendships do. Friends who are level stay in the order they had before.
- This is the check build for O2, One Place: everything since 0.11.47.
- From the review of O2: getting into a cart, canoe or railcar whose ground has since closed (a flooded ford) puts the ranger in it where it lies, not at the station; the rule scan also catches a script writing what Place holds; and the old-save test checks the ranger is where the save left them.
- Tests: one new in `tests/test_social_calendar.gd`, one in `tests/test_o2_place.gd`.

### 0.11.51 (22 December 2026): O2 piece p4: the world sweep (M1)

The last piece of O2, One Place (D4). Only tests changed; the game plays the same.

- **A test now goes through every map and door** in Place's registry: in, out and in again. Wherever the ranger lands, their whole body is clear, they can take a step, and the door they came by is in reach.
- **Every bed** can be reached from where the ranger wakes and from every door, and so can every way out.
- **Swept twice:** as a new game, and with the station fully built and a workbench in every room that takes one.
- **A new building or room is swept by itself,** because the test reads the registry and not a list.
- It found no faults: 29 maps, 30 ways in. It is shown to catch a walled-off bed, a blocked doorway and a room with no door on the street.
- Tests: `tests/test_o2_world_sweep.gd` (4).

### 0.11.50 (21 December 2026): O2 piece p3: everything asks Place (M1)

Where the ranger is now has one owner and one copy (D4). No change to play is meant.

- **The nine old fields are gone** (`location`, `outdoor_pos`, `interior_pos`, `town_pos`, `in_town`, `town_inside`, `_near_place`, `door_in`, `vehicles.riding`). `session.place` holds the ranger's map, spot, facing and what they ride, and every script asks it.
- **Clear questions:** `building()`, `town_room()`, `in_town()`, `pos()`. `park_pos()` is where the park has the ranger: at a building's door while they're inside, at the gate while they're in town. Before, that was whatever spot was last written.
- **What is on screen comes from the map registry:** `main.gd`'s hand-written branch is now `show_place()`, which shows the view the registry names.
- **The door you go in by** is worked out from where the ranger stands, not remembered from the last look.
- **Saves are still version 2** and saves from earlier builds still open.
- **The rule scan** is now `place_fields`: no script may name an old field. A fixed zero.
- **The tests move the ranger through Place too,** with one helper, `TestCase.put`.
- GameSession is down to 1,396 lines.
- Tests: `tests/test_o2_p3.gd` (5: the old fields are gone, Place's questions in all four kinds of place, a save from each, an old muddled save, the side door).

### 0.11.49 (21 December 2026): O2 piece p2: every move goes through Place (M1)

One owner moves the ranger, and every move is announced once (D4). Play is meant to feel the same; the small differences are listed below.

- **Every way to move calls `session.place.travel`:** doors, the park gate, town rooms, trail travel, the wisps, the lift, the canoe, cart and railcar, waking at camp, a rescue, and the debug panel. Walking and riding call `step`. The five systems that wrote the position themselves no longer do.
- **What follows from a move listens for it** (`place_changed`): a survey stops, the trail tracker starts again, the jobs check again, the events log has it, the pet notices. `location_changed`, `town_changed` and `traveled` are gone. Before, trail travel, camp, vehicles and the lift told nobody.
- **"What if the ranger stood here"** is a question Place answers (`as_if`); the hover hints and the town check used to move the ranger and put them back.
- **A new rule scan, `place_writes`,** fails if any script but Place writes where the ranger is. It is a fixed zero, like D1 and D2.
- **Small differences:** a survey stops when the ranger travels or boards a vehicle; a rescue puts the ranger in bed before the night passes, and from town it is one move; park hints no longer show under the mouse in town; leaving town or a building by any way puts down what was being carried round the station.
- GameSession is down to 1,434 lines.
- Tests: `tests/test_o2_place.gd` (13: the ranger is moved every way, and each way is announced exactly once).

### 0.11.48 (21 December 2026): O2 piece p1: the Place and the map registry (M1)

O2 begins (D4: one Place owns where the ranger is). Nothing changes in play.

- **A new owner, `session.place`** (`scripts/core/place.gd`). It answers where the ranger is: `here()` ({map, pos, facing, riding}), `outdoors()`, `in_town()`, `room()` and `tile()`. These are right in town too: `tile()` in town is the town tile, not the park gate's.
- **The map registry** lists every map from the tables that hold them: the park, the 8 buildings (structures), the town, and the 19 town rooms (town_interiors). Each map has its kind, its view, its spawn and its doors, and no list is kept by hand.
- **One move, `travel(to, via)`.** It goes from anywhere to anywhere: out of the room or the town the ranger is in, then in. A spot that can't be stood on becomes the map's spawn, and a shut building refuses. Every move is announced once, as `place_changed(from, to, via)`.
- Piece p1 reads the old position fields and moves through the old move functions. In p2 every move comes through `travel`; in p3 the fields go.
- Tests: `tests/test_o2_p1.gd` (7: the registry lists every map, the maps name their doors, Place answers in all four kinds of place, travel announces once over a nine-leg route, a move on the same map, the spawn check, refusals).

### 0.11.47 (21 December 2026): O4c piece c3: no character names in code (M1)

Nothing changes in play: everyone does what they did. What changed is how the code knows who does what.

- **The people table says what is special about someone.** Each townsfolk row may carry `flags`: the mayor, the child, who keeps the post office counter, who reads fortunes, who knows the ranger's name at a first meeting, and so on (17 flags; the table's note lists them). The code asks `Town.who(flag)` and `Town.marked(person, flag)` and never writes a person's id. The old `child` field became a flag.
- **A new rule scan, names in code** (`check_rules.py`), reads every script outside `scripts/debug` for a townsperson's id in a string. It was 71 lines and is 0, held at zero like D1 and D2.
- **The town's three flag stores are facts.** `talking.flags`, the heart events' flags and `festivals.done` now live in `session.facts` as `talk:`, `heart:` and `fest:` facts. An older save's lists are brought in when it loads, every flag kept.
- One text id was renamed (`tt_errand_agnes` to `tt_errand_returned`); the Midsummer bonfire's list asks whether a thing can be given at all, as before, without naming whose taste it reads.
- Tests: `tests/test_o4_c3.gd` (5: the scan reads 0, every flag asked about is held, the flags stand for the old names, the stores are facts, an old save's flags load). Five older tests now read the flags through their owners.

### 0.11.46 (21 December 2026): O4c piece c2: odd things witnessed (M1)

Odd things follow D11. Three things change in play:

- **At most one odd thing a day in town.** Before, every odd thing whose moment it was could appear, one after another, as the ranger walked about. Out in the park they are as before.
- **Townsfolk never say odd things.** Their strange sides, which a deep enough company scene used to bring out, are off; the scene ends on its own ending. The rows wait in the table.
- **Gus's mystery pieces are no longer held back** (T15): once a mystery has begun, his "!" line is ready, as everyone else's is. Before, he held it for days after being asked, and nothing then gave it.

- `weird` is the Oddities owner, outside talk: talk no longer tells it about each chat, nor asks it for anything odd to say. `witness` holds the one-a-day rule (tuning `weird.town_per_day`, 1) and says whether the thing was seen.
- Every odd thing has a place condition naming a real place (a test checks each one).
- The dependency check ran first: no favor, job or heart event needs the strange sides; every mystery piece can still be found (the 0.11.7 mystery test passes).
- Gone: `strange_side`, `spend_piece`, `has_odd`, `gus_line`, `on_talk`, the `sides` and `gus_later` stores (an older save's are let go), tuning `weird.gus_days`, and Gus's two pieces' `after_talk` flag in `spoiler_talk`.
- Tests: `tests/test_o4_c2.gd` (7, one per D11 rule and T15). The strange-sides test now checks they're off; the mystery test no longer waits for Gus.

### 0.11.45 (21 December 2026): O4c piece c1: friendship from one list (M1)

Friendship now comes only from D12's list, at D12's amounts. Three things change in play:

- **A station visit pays 40** (it paid 20), once a day. The visit is a plan in the ledger, kept as it happens.
- **A first meeting pays once:** 20 between the day's chat and the introduction (it paid both, 40).
- **Postcards are switched off and parked:** Dot's counter no longer offers to send one. Sites still give their cards, to keep; a card an older save had already posted arrives and is pinned up, for no friendship.

Also: a lent book coming back (lending was already out of reach in play) and the old doorstep-gift thanks (nothing calls it) give no friendship. Hester's errands pay through the favor reward's verb, at their own amounts (unchanged).

- Town owns friendship: `town.befriend(person, source)` is the one way it grows. Fixed amounts are in tuning `friendship.paid` (chat 20, introduction 20, station visit 40, invitation 30); `friendship.carried` lists the sources that bring their own amount (a gift by taste, a favor's reward, a festival's and a heart event's own). A source off the list adds nothing and is reported.
- The townsperson's invitation (30) and the station visit (40) are kept through the ledger (`keep_invite`, `keep_visit`).
- Gone from tuning: `friendship.talk_points`, `meet.intro_points`, `people.invite_points`, `host_points`, `gift_points`, `slow.card_liked`, `card_loved`, `spend_points`, `trip_points`, `pastimes.lend_points`, `lend_points_loved`. Gone from code: the postcard sending path at Dot's counter.
- An older save: everyone already met counts as introduced (`town.introduced`).
- Tests: `tests/test_o4_c1.gd` (9), D12's check among them: it lists every call that adds friendship and compares it with the record. The tests of lent books, doorstep gifts, postcards and the chat's tuning now check D12's amounts.

### 0.11.44 (21 December 2026): O4b piece b3: what is shown and what it changes (M1)

No change to play: the talk is moved and rebuilt, and says and does the same. All of O4b is built.

- Talk runs through three files: the Talk owner (`talking.gd`), the Ledger (who and when) and Convo (what is shown). `meeting.gd` and `slow_time.gd` are folded into the Talk owner (`session.meet` and `session.slow` are now `session.talking`), and TownVisit's talk part moved in too (TownVisit keeps the gate, rooms, doors and shop lists). The save keeps version 2's layout: meeting people and slow time keep their own blocks, now written and read by the Talk owner.
- Each choice in the row is an action in O3a's language (`convo.do_of`), carried out by its owner through the one Actions reader: eleven `talk_*` verbs (the Talk owner's eight, TownVisit's Shop, the Bookshop's errand and skill book), listed in `tools/action_verbs.json`.
- The gift flow is written once, through Give…: the held-item path keeps only Gord's food and a job's thing for someone who isn't a townsperson, and no person is named in it. The ranger's name is swapped for "Ranger" in one place.
- D6: the talk's own numbers moved to tuning (`slow.depth_hearts`, `depth_most`, `pip_trip_margin`, `crumb_tiles`, `crumbs_kept`, `friend_behind`, `hour_news_days`, `hour_news_most`); numbers in code 674 to 652.
- Tests: `tests/test_o4_b3.gd` (7). The talk tests now call `session.talking` where they called `meet`, `slow` and `visit`; what they check is unchanged.

### 0.11.43 (21 December 2026): O4b piece b2: what can be offered (M1)

One thing changes in play: when someone has already talked with the ranger today, their short "again" lines come round in turn and don't repeat until every other one that fits has been said. Before, the same line could come back on the next talk. Wave balloons follow the same rule.

- Each person's list (favor ask, mystery piece, thanks, reminder, news, the day's chat) is built once per talk, when the talk begins, by the ledger (`begin_talk`, `top_item`). Its order is data (tuning `talk.list_order`); a test counts one build per talk.
- One line picker, `ledger.pick_line`, with one "don't repeat" rule (tuning `talk.line_rest_days`: a line rests a week unless nothing else fits). Town's day line and fallback lines, "again" lines and balloons all use it; Town keeps only how high a line stands (`Town.line_score`).
- One memory of what was said: `ledger.said`. `town.heard`, `talking.heard`, `talking.asked`, `talking.told`, `ledger.told_items` and `ledger.knowledge` are gone; an older save moves them in.
- One invitation system: a friend's invitation is a plan in the ledger (`invite:<kind>`, holding nobody in town). People keeps no invitations of its own; an older save's open ones move in.
- Tests: `tests/test_o4_b2.gd` (8).

### 0.11.42 (21 December 2026): O4b piece b1: who is here (M1)

One thing changes in play: a shop's hours on its door are today's real hours. On a stormy day the door says the shop closes early, as it does; before, it showed the usual hours while the shop stood shut (a test found 384 such half-hours in a stormy week). Also, as Mark asked (21 Dec), the last places that still called the Historical Society a library say so now: the town map's label, some scene narration, the mayor's parcel note, a hint and one Gazette headline. Old things keep the word (1958 paper stock, a book written long ago).

- One reader of a person's day: `Town.stop_in` and `Town.open_in` (static, so the content checker reads the same). TownCheck's `stop_at`, `_stops` and `open_at`, and the Ledger's own keeper loop in `why_not`, are gone.
- Today's hours shown come from the one answer, the same reader as "is it open" (`Town.hours`); `Town.out_for_now` tells a short gap (a keeper out for a while) from closing.
- One "plan here now" check: `ledger.plan_at` with one window (`_held_at`). `plan_holding` is gone; `town.plan_here`, `ledger.meet_now` and where people are all read it.
- One nearest-person finder: `Town.person_near` outdoors, in a room or facing (the wave). `Shops.person_near` and the wave's own list walk are gone; tuning `meet.wave_facing`.
- One wave: the park visitors' wave moves from Talking to the wave's owner (`meeting`).
- Tests: `tests/test_o4_b1.gd` (6, each failing first), and a library-wording test in `test_o4_a3.gd`.

### 0.11.41 (21 December 2026): O4a piece a3: the talk bugs Mark has seen (M1)

Three bugs from Mark's play tests, each with a test that failed first.

- #200: Hester's delivery favor can be done. At her meeting time she wasn't in the room: a keeper a meeting holds in their own shut shop was left out of it (`shops.people_in`), so the ranger found an empty shop until the meeting ran out. She is there now. Her row also finds the meeting by asking the ledger which of the person's meetings is here and now (`ledger.meeting_now_with`), not by looking at only their first open favor.
- #177: her after-closing evening is in her flat, over the shop, at 7:30 pm, like her other evenings (it was in the shut shop at 7:00). X at the shop's door at that time takes the ranger up the stair. Old saves with the meeting already booked in the shop still work.
- #181: Agnes no longer talks about the library (it's the Historical Society): her two lines, the card she gives on meeting (now a reading room card) and Teo's line about it.

### 0.11.40 (20 December 2026): O4a piece a2: the half-overridden talk rules, fixed (M1)

Talk plays as before, with two small changes. A name that starts with "The" no longer doubles it ("You map the Hum Stones.", Mark's question 1). Again lines now turn to evening at 6 pm, like every other line (they used 5:30).

- T2: a favor's "talk to" step has its own path (`talking.favor_talk`). It ticks the step and gives what the exchange gives, and is no longer an Ask about: asks aren't counted toward mysteries. Ask about's last code (`talking.ask`, its answer picker and memory), the unread "asked twice" start and the dead odd-thing talk lines are deleted (D9's check lists them).
- T13: working out a person's list never erases "my note came down" (fixed in 0.11.6); a test now holds it.
- T27: one source for who keeps a shop, `places.keepers` (`town_places.keeper` deleted). The wave, shop hours, postcards, the wiki and the shop-hand job all read it.
- T23: one evening, in tuning (`town.afternoon_minute`, `town.evening_minute`), for every line and again line. Balloon lines are wave answers only (58 retired rows gone), and nine unread tuning values are gone.
- New tests in `tests/test_o4_a2.gd`, each failing first. The favor and mystery tests still pass. Numbers in code 692 to 686.

### 0.11.39 (20 December 2026): O4a piece a1: the old talk rules' leftovers retired (D9) (M1)

Talk plays as before, with one change: a plan that can't happen (a storm, a closed day) now moves itself to the next good day and leaves a note, instead of waiting for an answer nothing could give (T6). Only plans from older saves can still hit it.

- Deleted, as D9 asks (retired code is not kept for tests): the six-choice talk menu and the long Ask list (T1), Tell about (T3), asking from the notebook's Topics page (T4), "Got a minute?" and invitations from talk (T5), the stuck moved-plan answer (T6), the introduction's personal question and the taste it seeded for Hester (T10), the four "walking over" tuning values (T11), the news sign's day (T12), memory lines (T16), call balloons (T21), the three-choice cap and the retired talk kinds in the choice screen (T22), and the old queue order (T24).
- Four tables nothing read are gone (`ranger_memory`, `overheard_chatter`, `invite_first`, `row_choices`: 113 tables to 109), and eight tuning values nothing read.
- D9's check: `tests/test_o4_retired_talk.gd` lists every retired function, field, table, tuning value and talk kind, and finds none left (it failed first). The old tests of retired rules were changed or deleted, not kept; three old support scripts for retired screens deleted.
- Kept, because Town Talk uses them: a favor's question in the talk row, Spend time scenes and park trips (company favors), stories (the Humdrum Hour). Rule scans: numbers in code 702 to 692.

### 0.11.38 (20 December 2026): a held site job's notice says it waits (#199) (M1)

- **#199** (Mark said yes, 20 Dec): when the first week's cap holds a site's job, the site's notice post says so: "Your clipboard is full this first week. This job comes once one of yours is done, or on day 8." Once it arrives, the line goes.
- Found while testing: a held job given once there was room stayed on the held list. `FirstDays.hold_back` now drops it.
- A test in `tests/test_first_days.gd` that failed first.

### 0.11.37 (20 December 2026): the Hum Stones can be mapped (#197, a blocker) (M1)

- **#197:** inside the ring of Hum Stones a stone was nearly always within reach, so X struck it, and only about six tiles mapped the site: "Open the Hum Stones" could never finish. Now, while a site is still to map or ready to declare open, X does that before striking a stone; its notice post still wins where the post is nearer. The prompt says what X will do, with a new line "X: read the notice". Once the site is mapped, the stones take X again (`regions.notice_for_x`, `regions.hum_stone_for_x`).
- Two tests in `tests/test_regions.gd`: X on the map marker maps each Lantern Meadows site by day and on a rainy night; inside the ring, the prompt and X map the stones (it failed first: 26 places said "strike the stone").
- **#199** ("at the trout pool and have not got the job") is not a bug: the First Days Spec's first-week cap holds a fifth open job until day 8 or until a slot frees, and the Trout Pool's job was held (the stuck Hum Stones job filled one of the four slots).
- Full run: 1060 passed, 0 failed; year one 0 problems in both ways to play.

### 0.11.36 (20 December 2026): O3c piece c4: D1 at zero, no system writes another's fields; all of O3 built (M1)

No change to play.

- The 97 writes into other systems' fields now go through functions of the field's owner (D1): the park's letters, cards, morning lines and events (`add_letter`, `add_card`, `add_morning_line`, `take_morning_lines`, `add_event`), Wellbeing's morning lines and days off, Needs' Phase 7 multipliers, the town's people and who the ranger has met (`mark_met`, `clear_people`, `stand`, `face`), the talk's last line, the ledger's thanks and waits, the clock's date and pause, and about twenty small ones (`favors.give_cubby_key`, `jobs.forget`, `structures.stoves_out`, `weather.set_block` and others). The bell's energy and the hot spring's warmth now use Needs' own `add_energy` and `add_warmth`, which clamp the same way and also tell the HUD.
- `tools/check_rules.py`: D1 is now a fixed zero, like D2: one write into another system's field fails the commit, naming the line (checked by planting one).
- Rule scans: **0, 0, 0, 702**. With this, every piece of O3 is built: GameSession went from 7,519 lines to 1,485, the condition, fact and action languages are one each (D3), and D1 and D2 read zero.

### 0.11.35 (20 December 2026): O3c piece c3: D2 at zero, no borrowed signals (M1)

No change to play.

- Every signal sent on another object now goes through its owner (D2). The 349 found by the scan: 254 messages became the session's `tell`, 41 notes `show_note`, and the session's other signals its helpers (`ask_choice`, `land_changed_at`, `speak`, `dressed`, `open_storage`, `ask_confirm` and the rest); the six deferred messages likewise (`g.tell.call_deferred`). The other owners' own signals got small owner functions: `mark_changed()` on Structures, Park, Far sites, Ground and Inventory, `jobs.mark_spots_changed()`, `travel.mark_traveled()`, `first.ask_naming()`; a wisp lantern's arrival calls `room_changed()`.
- `tools/check_rules.py`: the borrowed-signal scan also counts `.emit.call_deferred(`, and D2 is now a fixed zero, not a ratchet: one borrowed signal anywhere fails the commit, naming the line (checked by planting one).
- Rule scans: 97, 0, 0, 702.

### 0.11.34 (20 December 2026): O3c piece c2: starting and loading by parts; GameSession under 1,500 lines (M1)

No change to play; saves are the same (version 2's layout, key for key).

- Starting, loading and saving hand each system its own part. `to_dict` takes every system that saves itself whole from one table (`SAVED_PARTS`, save key to system) and adds the few keys GameSession or a moved owner writes (the camp, the felled trees, the sites, the finds, the bench boxes and piles each come from their owner now). `from_dict` loads in the same order as before, in four steps (where the ranger is; the pack, buildings, map and land; the jobs and the townsfolk; the living park, far bank, year and regions). `new_game` starts the systems in the same order, a list at a time.
- Collapse, rescue and sleep moved to **Rest** (`scripts/needs/rest.gd`, `session.rest`), which owns `collapsed` and `evening_journal`. The answers to what the game asks moved to the owners they serve, and each owner registers its own (`register_answers()`, as Creatures, Far sites, Regions and Year now do for theirs too); Phase 7's ranger side (reading a book, pastimes, a day off, the work's time) joined HomeLife. `_init` and `move()` were split into steps.
- GameSession: 2,158 lines to 1,485, no function over 60 lines. `tools/check_rules.py` now holds both limits (it fails the commit if GameSession reaches 1,500 lines or a function in it passes 60), with a self-test that a long function is caught. Rule scans: owner writes 98 to 97, the rest unchanged (349, 0, 702).
- `tests/test_o3c_ranger_work.gd`: the save keeps every key of version 2's layout, and a save loaded and saved again comes out the same.

### 0.11.33 (20 December 2026): O3c piece c1 done: the rest of the ranger's work to its owners (M1)

No change to play.

- GameSession's remaining ranger work moved out: the town visit (the gate, rooms, talking, gifts, waving) to **TownVisit** (`scripts/town/town_visit.gd`), the boards and the post office to **Boards** (`scripts/town/boards.gd`), X and the item in hand (the interact handlers, using, eating, hammering, the radio and stove) to **Hands** (`scripts/game/hands.gd`), the ranger's park work (litter, cans, bathrooms, fire rings, placing park things, the catalog, the staff board) to **ParkWork** (`scripts/park/park_work.gd`; Park itself is untouched, as O3 leaves it), and Phase 4b's life to **HomeLife** (`scripts/game/home_life.gd`). 594 calls in 147 files were repointed; GameSession went from 4,590 to 2,158 lines. What is left: the clock, starting and loading, the frame and ten-minute steps, collapse and sleep, buildings, and the routers' answers (c2 next).
- The moved code tells the views through small GameSession helpers (`ask_confirm`, `ask_list`, `speak`, `tool_hit`, `town_moved`, `dressed` and others), so no signal is borrowed that wasn't before; Talking gains `take_gazette()`. Rule scans unchanged in total (98, 349, 0, 702).
- `tests/test_o3c_ranger_work.gd` checks the whole of c1 (every section and its key functions gone from GameSession, all eleven owners on the session); the two O3b structure tests now look for `interact()` in Hands and for kinds asked through the helpers.

### 0.11.32 (20 December 2026): O3c piece c1, first half: the ranger's outdoor work to its owners; #179 and #180 (M1)

Two held bugs fixed (the thing Mark feels after O3c is #180); otherwise no change to play.

- **#180, the signs list:** putting up a sign no longer offers a place that a sign standing nearby (within 8 tiles, tuning `signs.same_place_tiles`) already names; a sign to the same place from another junction still can be made. When every place known already has a sign here, the ranger is told so instead of an empty list. New `tests/test_180_signs_list.gd` (failed first).
- **#179, the Old Cabin chimney flag:** the chimney nest's job spot stood on the cabin's roof tiles, where the cabin's picture is drawn over it; it now stands beside the cabin on the chimney's side. New `tests/test_179_chimney_flag.gd` (failed first) checks every outdoor job spot against every building's picture, so no flag can hide again.
- GameSession's outdoor ranger work moved to its owners: signs and markers to **Signs** (`scripts/world/signs.gd`), sites and the Site Jobs Rework to **Sites** (`scripts/game/sites.gd`), hidden things to **Finds**, surveys and mapping to **Surveys** (`scripts/map/surveys.gd`), camp to **Camping**, and things on the ground to **Ground** (`scripts/items/ground.gd`). 592 calls in 107 files were repointed; GameSession went from 5,733 to about 4,600 lines. Each owner loads its own part of a save, Camping and Ground send their own redraw signals, and the Year's wandering signs, the jobs' spots and landmarks go through owner functions. Rule scans: owner writes 100 to 98, borrowed signals 350 to 349. New `tests/test_o3c_ranger_work.gd` (3 tests).

### 0.11.31 (20 December 2026): O3b piece b4: ranger work moves to its owners (M1)

No change to play.

- GameSession's ranger-work sections moved to the systems that own them (`session.<system>`): chopping, clearing obstacles, digging trail and boardwalk to **Land** (`scripts/world/land.gd`, `session.land`); trail travel to **TrailTravel** (`scripts/game/travel.gd`, `session.travel`); crafting, the workbench box, kits, the pack frame, recipes and ideas to **Crafting** (`scripts/items/crafting.gd`, `session.crafting`); foraging, digging up and the compass's trembling to **Forage**; the Skills page and specialties to **Skills**. 84 functions and their state moved; 410 calls in 87 files were repointed. GameSession is about 1,400 lines shorter (7,127 to 5,733).
- The moved systems say things through GameSession's functions rather than sending its signals (`tell`, `land_changed_at`, `ask_choice`, `open_storage`, `show_note`, `room_changed`), and the save and new-game code hands each system its own part (`crafting.pack_from_dict`, `travel.visits_from_dict` and others). The rule scans: owner writes 103 to 100, borrowed signals and numbers in code unchanged in total (350, 702). Ten numbers (tile neighbourhoods) and one borrowed signal moved with their code into the new files, so those files' counts were written to the ratchet.
- New `tests/test_o3_ranger_work.gd` (4 tests; failed first): the sections are gone from GameSession, each owner is on the session, the work runs through its owner, and a game let go of is freed. The new owners hold the game weakly, as Park and Vehicles do; holding it strongly made the first full run run out of memory, and the last test catches that (checked by putting a strong hold back: it fails). System map rows 21, 22, 24, 29 and 37 name the new owners.

### 0.11.30 (20 December 2026): O3b piece b3: the debug tools in one place (M1)

No change to play.

- **DebugTools** (`scripts/debug/debug_tools.gd`, `session.debug`): GameSession's 55 `debug_` functions (the clock, weather and needs tools, the park's, Phase 4b's and 5b's) moved out, renamed without the prefix (`session.debug.skip_day()`). The F1 panel, the play-test start and the tests use it; 1,021 calls in 154 files were repointed. GameSession is 631 lines shorter (7,755 to 7,124).
- The rule scans went down: owner writes 147 to 103, borrowed signals 357 to 350, numbers in code 717 to 702. That is because the debug tools wrote into other systems freely and now live in `scripts/debug/`, which the scans have always left out as lab tooling, not because those writes were fixed.
- New `tests/test_o3_debug_tools.gd` (4 tests; failed first): no `debug_` function left in GameSession, the tools work through the facade, the F1 panel uses it, and its +day and Clock x10 press through it. Checked by hand in the real game (`tests/support/screenshots_0130.gd`): F1 opens, +day, Set hour and Reveal map work, no errors.

### 0.11.29 (20 December 2026): O3b piece b2: answers go straight to their owner (M1)

No change to play.

- **Choices as requests** (`scripts/core/choices.gd`): a question's kind (`gift:rosa`, `favask:gus:cedar`, `fest:wish`) is read as a request `{kind, verb, arg}`, and its answer goes to the one handler its owner registered, looked up by the verb exactly. Three registries: `session.choices` (33 verbs), `session.lists` (11, each with what it shows and its title) and `session.confirms` (15 yes/no questions).
- `answer_choice`, `answer_list`, `answer_confirm`, `list_options` and `list_title` route on no prefix now; each is a few lines (`answer_choice` was 154, `answer_list` 111). Creatures, far sites, regions, the year, food, the pet and the gate camp answer their own; the rest are handlers in GameSession until their sections move (b4, c1).
- New `tests/test_o3_choices.gd` (7 tests): no prefix routing (failed first on 0.11.28), a kind read as a request, every verb names its owner, every kind asked anywhere in the scripts has an owner to answer it, and choices, lists and yes/no answers reach their owners. System map row 101. The numbers-in-code scan went down, 738 to 717.

### 0.11.28 (20 December 2026): O3b piece b1: X asks a registry; the knit cap can be worn (#178) (M1)

The first piece of O3b, with the held bug Mark asked for in it.

- **The knit cap (#178):** the knitted hat that comes as a gift was a keepsake, so it couldn't be worn. It is a hat now: X with it in hand (or a drop on the hat peg) puts it on, it adds 1 warmth like the wool toque (its tag says so), and the ranger is drawn in a cap (the toque's picture until it has its own). New `tests/test_178_knit_cap.gd` (2 tests; failed first).
- **What X does outdoors is a registry** (`scripts/core/interacts.gd`, `session.interacts`): 26 handlers, each with a name and an owner, asked in today's order; the first that takes the press wins. `interact()` went from 206 lines to 10. The year, the regions, the creatures and the far bank register their own `interact`; the rest are handlers in GameSession until their sections move to their owners (b4, c1). No change to what X does.
- New `tests/test_o3_interacts.gd` (4 tests): `interact()` under 60 lines, the order held, the first handler wins (a door before the pet), X at the station door goes in. System map row 100.

### 0.11.27 (19 December 2026): the bigger packs add a good step again (#195) (M1)

The one thing Mark will feel after O3a (his answer to the O3 spec's question 1).

- With the pack at 24 slots (0.11.12), the pack frame's 27 added only 3. The packs now go 24, 32, 40: the frame adds 8 (it first added 9) and the expedition pack 8 more. 40 is the belt and three full rows, the most the pack screen holds.
- The Outfitters' lines say the new sizes ("the pack holds 32", "40").
- New `tests/test_tuning_195.gd` (3 tests; failed first at 27): each bigger pack adds 8 or more, the biggest fits the screen, and the shop's lines show the tuned sizes. `tests/test_packs_camp_096.gd` read 27 and 36 as fixed numbers; it now reads the tuned sizes.

### 0.11.26 (19 December 2026): O3a piece a4: heart events read Conditions (M1)

The last piece of O3a. No change to play.

- **One condition per event:** each heart event now says what it asks for in one `when` condition, read by `session.conditions`. Before, eight fields (weather, weekday, dating, season, the first and last day, romancing, a flag) were read one by one in `heart_events.conditions_ok`, which is gone.
- **New heads, each registered by its owner:**
  - the town: `wet`, `weekday`;
  - the heart events: `dating`, `romancing`, `heart_flag`;
  - the festivals: `festival_day`;
  - the session: `season_day_from`, `season_day_to`.
- 16 event rows reworded. A festival-day event keeps its marker (it alone breaks into a festival) and now also asks for one in its `when`.
- **Proof the meaning held:** a probe checked every event in 672 states (every day of every season, wet or dry, dating or not, every flag, flirting back or not) on the old code and on the new; the two came out identical.
- New `tests/test_o3_heart_conditions.gd` (3 tests, failed first). The heart events' reachability test from M0 now reads the weekday and the weather from `when`.

### 0.11.25 (19 December 2026): O3a piece a3: one action language (M1)

The third piece of O3, D3's actions. No change to play.

- **One reader**, `scripts/core/actions.gd` (`session.actions`), does what a row causes: a list of actions, each `{"kind": verb, ...fields}`. Each owner registers its verbs and the fields each needs; today that is the jobs, which own the reward card.
- **What moved:**
  - the rewards of every job, favor, template, creature job and hidden job (`jobs._give` now hands each one to the actions, with no `match` of its own);
  - what a job sets going when it appears (`on_add`);
  - the hidden extras' effects (`_give_more` removed).
- **Rows reworded:** 25 `on_add` rows (24 jobs, 1 noticeable) became lists of actions (`mark_rumor`, `litter`) with the same meaning. The Winter's Mess tuning test reads the new shape.
- **Checked every commit:**
  - the data check parses every action in the 8 action fields (marked in `tools/content_rules.json`) against the verbs in `tools/action_verbs.json`, naming an unknown verb or a missing field by table and row; its self-test plants bad actions;
  - `tests/test_o3_actions.gd` (6 tests) holds that list to the code.

### 0.11.24 (19 December 2026): O3a piece a2: one Facts store (M1)

The second piece of O3, D3's world memory. No change to play.

- **One store**, `scripts/core/facts.gd` (`session.facts`), keeps the small facts: a name and a value (true, a day, or a count). Each fact is still written only by the system that owns it (D1).
- **Three private stores moved in:** `jobs.flags`, `year.flags` and `creatures.facts`, keys unchanged. The town's three stores join in O4, when talk is rebuilt (Mark's answer to question 2).
- **Saves:** facts are saved in their own `facts` block. A save from 0.11.23 or earlier is moved over by one upgrade step in the save system (`SaveSystem._stores_to_facts`), so it loads with every flag kept. The save version stays 2; O5 brings version 3.
- New `tests/test_o3_facts.gd` (5 tests, failed first), including an old save made from the 0.11.22 fixture with a flag in each of the three stores. Six older tests now set their facts through the store.
- Owner writes (D1) went from 152 to 147.
- The first full run caught one read of the old year store in the game itself: the year book's sightings page (`book_screen.gd`). It now reads Facts.

### 0.11.23 (19 December 2026): O3a piece a1: one Conditions reader (M1)

The first piece of O3 (`docs/O3 Split GameSession Spec.md`), D3's condition language. No change to play.

- **One reader**, `scripts/core/conditions.gd` (`session.conditions`), reads every condition: atoms joined by `and` and `or`, `not:` to turn one round. It knows no rules of its own. Each system registers the heads it owns (`register_conditions` in jobs, first days, the town, talking, weird, pastimes, creatures and far sites; the session registers the clock, weather, sites and map heads).
- **Five readers removed:** `jobs.cond`, `far.shows`, `talking._cond`, `weird.detail_on` and `archive._unlocked`. `creatures.cond` and `far.cond` became the handlers of their own `creature:` and `far:` heads.
- **A few rows reworded so they read the one language with the same meaning:**
  - 3 town details: a list such as `season:spring summer` became `season:spring or season:summer`;
  - 5 research topics: `site:` became `site_open:`, and `mapped:` became `landmark_mapped:`;
  - 4 topics: talk's `site_found:` on a landmark (mapped, or its site open) became `landmark_known:`, because the jobs' `site_found:` means only "found".
- **Checked every commit:**
  - the data check parses every condition in the 14 condition fields (marked in `tools/content_rules.json`) and tuning's `town.opens_when`, against the heads in `tools/condition_heads.json`, naming any unknown head by table and row;
  - `tests/test_o3_conditions.gd` (failed first) holds that list equal to the heads the code registers.
- Noon and the wet weathers moved to tuning (`time.noon_minute`, `weather.wet`). Numbers in code went from 752 to 738.
- The first full run caught a leak: the condition handlers held each finished game, so the test run ran out of memory. `GameSession.release()` now lets them go, and a test (failed first) checks that a released game is freed.

### 0.11.22 (19 December 2026): tuning #190 and #191: an easier first spring, a wilder forest (M1)

Mark's "one thing he'll feel" after O1 (`docs/Tuning 190-191 Spec.md`).

- **#190, early upkeep small and easy.**
  - Winter's Mess drops 8 litter, not 16, and asks for 7.
  - A litter job comes up at 8 pieces, not 5.
  - In the first spring, bathrooms wear, and visitors drop litter, at half the rate (`upkeep.first_spring_share`). From summer on, both are as before.
- **#191, quieter near home, wilder further in.**
  - The station is chosen as a home's landmark a fifth as often as the others (`wildlife.anchor_weights`).
  - Moose and bears never make a home within 50 tiles of it.
  - Homes are sought 48 tiles round a landmark, up from 34.
  - Over 7 mornings, homes within 40 tiles of the station went from 22 of 182 to 4 of 182. The Static Tower's surroundings went from 3 to 24.
- Proved by `tests/test_tuning_190_191.gd` (it failed first).
- Two older tests adjusted: the bathroom wear test now runs in summer, and the season-turn test accepts the same template job drawn afresh in the new season (with no litter job at 5 pieces, the outlook's missing bench is asked for again).

### 0.11.21 (18 December 2026): O1 piece 7: a rule for every table (M1)

The last piece of O1. No change to play.

- **Every table has a rule** in `tools/content_rules.json`. A rule lists each field's kinds, whether every row needs it, and the table it points at (141 references, such as `topics.book` to `ranger_books`). The data check now reports "113 of 113 tables checked by their rules", up from 58 tables, and fails on:
  - a table with no rule;
  - a field the rule doesn't know;
  - a missing required field;
  - a wrong kind;
  - a reference to a missing row.

  The rules were drafted from today's rows and are edited by hand from now on (`--draft-rule <table>` starts one for a new table).
- Proved by `check_data.py --self-test` (each kind of mistake, plus a new site missing its job row, named by table) and by one mistake of each kind planted in real tables, each caught and then put back.
- **`docs/How to add content.md`**: where content lives, how to check it, and the tables a new site needs.
- **Fifteen table notes** no longer say "written by tools/gen_…, do not edit by hand"; they say "Edited here (D8)". Only the notes changed.
- **The O1 snapshot is removed**, as the spec planned. The rules guard the tables now.

### 0.11.20 (18 December 2026): O1 piece 6: the system map check (M1)

The system map test Mark moved from M0 to M1. No change to play.

- **`tools/check_system_map.py`**, in every full run, checks that:
  - every file a row of `docs/SYSTEM_MAP.md` names exists (a path, a file name, or a pattern like `tools/cut_ar*.py`);
  - every script in `scripts/` and every tool in `tools/` is on some row (one tool is excused, with its reason);
  - the map's table count matches `data/content/`.

  It has a self-test.
- **It failed first:** the map as signed off on 17 Dec had 43 problems: names deleted in O1, 17 screens and views it described but didn't name, 25 tools, and the table count. The rows are corrected: 77, 82, 86 to 89, 91, 92, 95 and the counts.

### 0.11.19 (18 December 2026): O1 piece 5: words in code to zero (M1)

D6's text half is done: the rule scan's words in code went from **42 to 0**. No change to what a player reads.

- **Player words** moved to the text table: the ranger's and park's name defaults, the naming card's "Dusk River", "the pet" and "a friend". The mayor's "Mayor Pruitt" is now a `called` field on his townsfolk row (`GameSession.town_called()`), so the code no longer has a special case for him.
- **The lab's own words** (debug replies, F1 reports, the events log's outcomes, content errors) moved into a new table, `lab_text`, word for word as they were, read with `ContentDB.lab(id)`. It isn't player text, so it stays out of the text table and the wiki.
- **A typed line break** inside a string in `main.gd` is now `\n`. The scan had been misreading it as words.
- Proved by `tests/test_o1_content.gd` (the defaults, a lab line and the mayor read as before) and `tools/check_rules.py` (words in code 0).

### 0.11.18 (18 December 2026): O1 piece 4: data out of code (M1)

Data that lived in scripts now lives in data files, edited where it lives (D8). No change to play.

- **World object types:** ring two's and ring three's 10 object types moved from `ring_two.py` and `ring_three.py` into `data/world/region.json`. The world bake is byte for byte the same (the bake check, the ring one check and the area walls all pass).
- **The town layout:** `tools/bake_town.py` is retired, and `data/world/town.json` is edited where it lives. Rebaked first, it came out byte for byte the same as the stored file, so nothing was lost. The retired-scripts guard now refuses `bake_town.py` too.
- **Room furniture:** the station's loose floorboard, which `game_session.gd` placed, is now a row in `spoiler_year`. The room comes out exactly as before (`tests/test_o1_content.gd`).
- **Invitation timing:** friends' invitations (hours, length, meal, place) moved from `People.INVITE_KINDS` into a new table, `friend_invites`, with the same values (`tests/test_o1_content.gd`). Numbers in code went from 759 to 752.

### 0.11.17 (18 December 2026): O1 piece 3: content mistakes stop a debug boot (M1)

- **A debug build stops at once on a content mistake**, with a message naming each table and row (for example "table fortune row 23 has duplicate id intro"). It shows a box in a window, and in a headless run it just quits (exit 1). Release builds are unchanged.
- Content mistakes it catches: a file that doesn't parse, a table with no rows, a row with no id, and a duplicate id. Broken references between tables come with the data-check rules in piece 7.
- Proved by `tests/test_o1_content.gd` (a broken scratch folder) and by a real boot with one table broken for a moment and then restored: exit 1 with the message. Sound content boots as before.

### 0.11.16 (18 December 2026): O1 piece 2: tables from the folder (M1)

- **The game and the data check find content tables from `data/content/`**: every `.json` file there is a table, so a new table is a new file, with no list to keep. The two hand-kept lists (111 and 58 tables) are gone.
- The data check now loads all 111 tables (9,585 rows) for its id rules; the per-table rules still cover the same tables until piece 7.
- Proved by `tests/test_o1_content.gd` (a scratch folder with an unlisted table loads; the game loads exactly the files on disk), `check_data.py --self-test`, and an exported pack, which found 111 tables with no errors.

### 0.11.15 (18 December 2026): O1 piece 1: the generator chain is gone (M1)

The first piece of O1, One Content Pipeline (`docs/O1 One Content Pipeline Spec.md`). Content is now edited in its table (D8). No change to play.

- **Deleted:** the 39 old `tools/gen_*.py` scripts and their two line modules (git keeps their history). Only `gen_wiki.py` stays; it only reads.
- **A guard:** `tools/check_retired_scripts.py` now fails if any `gen_*.py` but `gen_wiki.py` comes back (every commit and full run; it has a self-test).
- **The area shapes** for the area walls and their check are read from `park_areas.json`, not from a script; the world bake is byte for byte the same.
- **The O1 content snapshot:** a hash of every table and the tuning file. Until O1 ends, any change fails the data check unless it is accepted by name.

### 0.11.14 (18 December 2026): M0 signed off; the status page fixed and checked (M1)

Mark signed off M0 on 18 Dec, and M1, Foundation, begins (`docs/M1 Foundation.md`); the system map test moved to M1, built alongside O1. No change to play.

- **The status page showed no "you are here" after the step 7 update.** The road read a milestone's status only when it was exactly "now", so "now: waiting for Mark's sign-off" drew M0 as later. The page now reads the first word, and the server wasn't running; it was started again.
- **A check that STATUS.md still draws the page** (`python -I tools/status/server.py --check`): the road must be there with exactly one milestone now and known statuses, the gate and step tables must read, and the page must draw. It runs on every commit (`.githooks/pre-commit`) and at the end of every lab turn (the Stop hook blocks until it's fixed). Shown to catch five planted breaks.

### 0.11.13 (18 December 2026): step 5 done: the Stop hook (M0)

The last piece of the safety net: the lab can't report "done" while the tests fail. No change to play.

- **The Stop hook** (`tools/stop_check.py`, set up in `.claude/settings.json`): when the lab is about to end its turn, it reads the last test run. If that run failed on exactly the files on disk, the stop is blocked and the lab is told which tests failed: fix them, or say plainly that they fail. If the game files changed since the last run, the stop goes ahead with a note that the work hasn't been tested yet. It never runs the tests itself, and it blocks a stop only once, so the lab can't be trapped.
- **Its self-test** runs in every full run (`python -I tools/stop_check.py --self-test`, 8 cases), and it was shown to block on a planted failing run and let the second stop go.

### 0.11.12 (18 December 2026): step 6 done: every built phase signed off, the first tuning batch, a stuck site fixed (M0)

Mark's decisions of 18 Dec: Phases 3, 4, 5, 5b, 6, 6b, 6c, Region Development (phase one) and the Site Jobs Rework are done for what he has played, each signed off once its checks pass. They all pass, so step 6 is done (10 of 10, with 2b in 0.11.11).

- **The first tuning batch** (Mark's yes): the pack holds 24 things, not 18 (old saves grow to 24), and window glass stacks to 20, not 6. Written at the top of the content chain (`tools/gen_site_jobs.py`, `m0_tuning`).
- **A blocker found and fixed: a far-bank site could never open.** The new site test found that one site's spot sits in a ring of fen five tiles deep. Fen could be neither dug nor boardwalked, and trail must come within four tiles, so the site could never be joined by trail. Boardwalks now go on fen as well as bog and shallows (tracker #194; the test failed first).
- **Phase 4's checks** (`tests/test_m0_phase4.gd`): every romance goes from the bouquet to dating, with its tenth-heart event ready; every station upgrade can be bought at the carpenter's, is built after its days and shows in the station.
- **Phase 5 and 5b's checks** (`tests/test_m0_creatures.gd`): each of the nine creatures is met through its own trigger and settled, every step done through the creature's own handlers, and its hours near and paw hearts earned a day at a time (no fact or point set by hand). The year-one simulation now also checks every aurora night shows after dusk (two or three a year, one in winter) and every dated calendar event comes on its day.
- **The Phase 6 group's check** (`tests/test_m0_sites.gd`): in one park with every gate open, trail can be laid from the station to all 27 land sites, and each is found at its door, mapped with X, joined by trail, repaired, signed and declared open; the three islands are found over winter's ice.
- **The tracker:** Mark's answers filed: two tuning items (trash and early wear; animals at the gate and in the forest) and two ideas (a tool belt for M1; a short scene before each big magical first, for M2).

### 0.11.11 (18 December 2026): Mark's two play-test blockers fixed, Phase 2b signed off, and the tracker split into four queues (M0)

Each fix had a test that failed first; nothing else in the game changed.

- **The bunting favor can be finished.** With a parcel favor and the bunting both waiting at the post office, one pickup ticked both: the bunting never reached the pack, nothing waited on Dot's counter any more (so X there talked to the mayor), and the mayor could never be given it. Each pickup now ticks only its own favor, and a thing whose pickup was ticked but which the ranger has nowhere (an old save) waits on the counter again, so stuck saves recover. Fixed in `jobs.gd` (`collect_waiting`) and `collect_parcel`; proved by two new tests in `tests/test_favors.gd`.
- **Dug trail no longer disappears.** A chopped tree grew back after 7 days even where trail had been dug over its stump, covering the trail and blocking it (so a trail toward a site came apart). Trees no longer regrow under dug trail or boardwalk, and on loading, any tree standing on dug trail is taken off it again, so trail lost this way comes back in old saves. Fixed in `game_session.gd`; proved by two new tests in `tests/test_camp_and_jobs.gd`.
- **Phase 2b signed off** (Mark's decision): done for foraging, crafting and skills. For the magic slot, `tests/test_m0_2b_magic.gd` shows that in a new game's spring the Player Bot can walk to a magical ingredient from the station with no gate opened (three seeds), take it, and make its changed recipe at the workbench; the year-one simulation covers the rest of the year. First of the ten phases in step 6.
- **The tracker has four queues** (M0's rule): Bugs (ranked by severity, with a new Blocker level), Tuning, Polish and Ideas (parked), as tabs with each queue's rule. Mark's play-test notes are in as items; #174 is closed (fixed in 0.11.6); the next item number no longer repeats #174.

### 0.11.10 (18 December 2026): the safety net: a year-one simulation, save round trips, rule scans, and a check that blocks a broken commit (M0 step 5)

No change to how the game plays. Each check was shown to fail on a fault planted on purpose.

- **The year-one simulation** (`tests/test_year_one.gd`, `tests/support/year_sim.gd`): a new game runs a whole year (112 days) on the real clock, in both ways to play, the ranger waiting indoors at the station. Every ten game minutes it checks the clock only moves forward, the town (each shop open only with its keeper in, everyone where they may be), the weather (a known kind the season allows), money and needs; every night that sleep moves on one day and leaves a whole save; every festival is on its day; and at each season's end the save comes back the same through JSON. About 40 seconds a year. Every M1 overhaul must pass it. The last result is on the status page.
- **Save round trips and old saves** (`tests/test_save_round_trip.gd`): a lived-in game through a real file, a new game, a day played on from a save equal to the day played straight through, broken and too-new saves failing with their message and never written over, the newest park continued with its name, and an old-save fixture made by the Player Bot (`tests/fixtures/saves/v2.json`, the end of First Days) that loads, comes back the same and plays on. The new-game smoke test now also checks that closing the window saves. A broken save no longer prints an engine error as well as its message.
- **Rule scans** (`tools/check_rules.py`, in the full run and every commit): D1 writes into another system's fields, D2 signals sent on another object, D6 words and numbers in code. Today's code breaks these in many places (M1 moves them), so each is a ratchet: `tests/rule_baseline.json` holds today's count per file, and a scan fails if any count goes up.
- **A broken commit is blocked** (`.githooks/pre-commit`, `tools/commit_check.py`): every commit runs the data check, the rule scans and the retired-scripts guard; a commit that changes the game also needs a full test run that passed on exactly the files being committed.
- **Step 6 widened** (Mark, 18 Dec): every built phase never signed off is closed or cut: 2b, 3, 4, 5, 5b, 6, 6b, 6c, Region Development (phase one) and the Site Jobs Rework.

### 0.11.9 (17 December 2026): the catalog can send an order to a site (Mark's answer)

A test failed first; nothing else changed.

- **Send to.** Choosing where a catalog order goes, a found site's supply crate instead of the station shelf, was added in 0.11.3 but no sheet ever showed it, so orders always went to the station. Once a site has been found, the catalog sheet now has a **Send to** stamp naming where orders go; it and Q/E step through the station and each found site. A line sent to a site shows the carrying fee (+10) and the Order stamp counts it; kits still go to their pad. The order arrives in that site's crate at 6:00, as the Site Jobs Rework planned. Fixed in `shop_sheet.gd`; three new lines of text at the top of the content chain (`gen_site_jobs.py`). Proved by `test_m0_new_game.gd`'s send-to test, which failed on 0.11.8.

### 0.11.8 (17 December 2026): two new-game blockers fixed, a whole save always on disk, and a new-game smoke test (M0 step 5)

Each fix had a test that failed first; nothing else changed.

- **Blocker A: the way to play was blank** (Mark's new game). After the name, the two cards (A full life, Just the job) weren't drawn, nor were the day off and season after them, so Return had to be pressed through blank screens (and picked A full life with the usual day off and season). **Broken in 0.11.6 by the lab's own M0 fix 2:** the cards were drawn only while the name line still had focus, and Return takes it away. Checked by running the new test on older builds: it passes on 0.11.5 and 0.11.2. Fixed in `sign_in_sheet.gd`.
- **Blocker B: the catalog.** Two faults. (1) Once any site has been found, the catalog sheet showed an empty table: the "send it to" line added by the Site Jobs Rework has no catalog row, and the sheet stopped with a script error. Passes on 0.11.2, fails from 0.11.3. Fixed in `shop_sheet.gd`. (2) Before the storm mess is cleared, the catalog said "Get the station shipshape first", the first job First Days retired. The words date from 0.5.0 and went stale in 0.10.25, when First Days moved the catalog's opening to Clear the Storm Mess. Both catalog lines now name that job (changed at the top of the content chain, `gen_site_jobs.py`).
- **Nothing else waits on a retired job.** Get the Station Shipshape is the only retired job. Its three site rumors come from Survey the Gate Area on day 2, its station spots only show while it's active, and every unlock and every "after job" condition comes from a job a new game reaches. A test now checks this every run.
- **The new-game smoke test** (`tests/test_m0_new_game.gd`): from the title screen through the real screens with the keyboard, in both ways to play; the Player Bot plays the first morning (to Clear the Storm Mess); then every menu is opened and closed with its key, and the catalog with its lines drawn. Any script error fails it. It fails on 0.11.7.
- **A whole save is always on disk** (Mark's answer of 17 Dec). Saving used to delete the old save, then rename the new one into its place, so a crash between the two left no save. Now the new save is written beside the old one, the old one is moved aside, the new one into place, and only then is the old one removed. If the game stops part way through, the next look for the save (the title sign, Continue, loading) puts it back: the new save if it was written whole, otherwise the old one. `test_m0_fixes.gd` sets up a save cut off mid-swap (it failed before the fix). No change to the save's shape.
- Mark's answers recorded: O5 (save v3) comes after O3 and O2 (`docs/M1_order_proposal.md`); D5 now says there is one fresh start, at v3, once only, and from then on every save upgrades through numbered steps, with a sample v3 save kept as a test fixture.

### 0.11.7 (17 December 2026): every mystery piece can be found (M0 fix 6)

Mark's fix 6: each mystery piece checked against today's talk rules, with a test per piece (`tests/test_m0_mysteries.gd`, which drives the path a player takes). Counts only here; the pieces are spoilers.

- **Before:** 15 of 25 pieces could be found. 10 couldn't, 3 of them key pieces, so one of the three mysteries could never begin or end. They came only from Ask…, which Town Talk turned off, from a talk that isn't offered any more, or from Gus's line, which was never said.
- **Now: 25 of 25.** The mystery that couldn't begin now begins when an odd thing is seen. Seven pieces are now said as someone's **"!" opening line** once their mystery has begun: two of them need a few hearts first (as the deeper talk they came from did), and **Gus says his a few days after he's asked** (a talk with him while the mystery is open). The "!" sign goes up for them, and a favor someone is asking for still comes first.
- A test checks that every piece has its own test, so a new piece can't slip in untested.
- Content from the top of the chain (`tools/gen_site_jobs.py`, rows marked `_m0_edit`); five new opening lines, written from the pieces' own notes.

### 0.11.6 (17 December 2026): M0 step 4: the decisions, and five blocker and safety fixes

Mark's step 4 review: the system map is signed off, and his decisions are written as records D1 to D13 in `docs/decisions/`. `CLAUDE.md` is shorter and points at them. Each fix below had a test that failed first; nothing else changed.

- **A plain chat could stop half way** (found by fix 2). Talking to someone through a shop counter's Talk stamp, with nothing else to say, opened no talk and didn't count as the day's chat: a typed-list mistake stopped it. The old runner had excused the error by name. Fixed (`test_m0_fixes: test_a_plain_chat_at_the_counter_opens`).
- **Dropping in town** (fix 4, P1). An item dropped on the town street or in a town room landed in a pile at the park gate. Now the town has nowhere to put things down, as rooms in the park already work: "There's no room to put that down." (`test_town_drop_stays_out_of_the_park`).
- **"My note came down"** (fix 5, T13). The talk list is worked out more than once per talk, and the first look used the line up before it was said. It now waits until it has been told (`test_note_came_down_waits_until_told`).
- **Test holes closed** (fix 2, P7). No test is excused by name any more (`tests/known_failures.json` is gone; tracker #174 is done). Several of the 12 excused tests had stopped at an error and passed without running their later checks; each now runs to the end. Five tests of talk rules that Town Talk turned off were removed (each with a note saying why). Three tests that passed when their setup was missing now fail. The two broad noise filters are narrowed (`leaked` to Godot's exact exit line; `Parse JSON failed` to the one test that feeds a broken save), and the import step's exit code and errors are checked.
- **Dangerous scripts refused** (fix 3, P8). `gen_6b.py`, `gen_6c.py`, `gen_6c_text.py` and `gen_0117.py` now refuse to run (exit code 3); `tools/check_retired_scripts.py` proves it on a copy, in every test run. The README no longer tells anyone to run them, and names `gen_site_jobs.py` as the top of the content chain.
- `docs/M1_order_proposal.md`: how O1 to O6 map onto the decisions, as the M1 order of work (for step 7).

### 0.11.5 (17 December 2026): a blocker fixed: the bouquet can be given again

- **The bouquet** (M0 blocker, T20 in `docs/M0_problems_found.md`, Mark's answer 10). Since Town Talk, an item used on a townsperson starts a talk, and Give… left the bouquet out, so romance couldn't start. The bouquet now shows under Give… (past the weekly gift limit, since it isn't a weekly gift) and is accepted only at 8 hearts, as before. Nothing else changed.
- A new test (`test_town_talk: test_bouquet_through_give`) failed first and passes now; a screenshot of Give… with the bouquet (`tests/support/screenshots_0115.gd`).
- `STATUS.md`: Mark's answers 7 to 10, a pillar for every spec, and the specs that live only in the repository.

### 0.11.4 (17 December 2026): M0 begins: the freeze, STATUS.md and the status page

- **The freeze (M0 step 1).** No new features until Mark signs off M0, Stabilize and Map. Parked: Talking and Favors (unbuilt parts), Town Engine, First Days, Dialog Rework and Town Talk. Blocker bugs only.
- **`STATUS.md`** at the top of the repository, and a **read-only status page** on the home network (port 8090) that shows it, starting by itself at log-on (`tools/status/`).
- The page draws where we are: the milestones, the M0 gate as a bar and its seven steps (Mark's ask, 17 Dec).
- `tools/run_tests.py` writes the last run's counts to `tracker_data/last_test_run.json` for the page.
- No change to the game.

### 0.11.3 (16 December 2026): the Site Jobs Rework, with Mark's Art Request 45, and the Old Fire Road play test (#170–#173)

- **Shorter site jobs** (`docs/Site Jobs Rework Spec.md`, approved 16 Dec). No pack step, no separate "find" (mapping it finds it), and no "open" step: a place opens by itself once all its work is done. Most site jobs go from seven steps to four.
- **Supplies to the site.** At the catalog, "Deliver to" sends an order to any site you've found (for a $10 fee). Next morning a supply crate waits by its notice post. Repairs nearby take from it, and X opens it.
- **Hollowpine builds toward the railcar.** Each site gives a piece: kiln iron (Charcoal Kiln), cedar decking (Cedar Knob), the pump lever (Sap Camp) and lamp glass (Star Tarn). At Hollowpine Halt you build the railcar from all four, then ride the line east. The Halt's job comes as soon as you find the Halt (#170), and its railcar step shows how many pieces you have.
- **Kiln iron: your choice.** The kiln's first set goes to the Old Bridge or the railcar. A second burn (6 firewood, two days) makes the other.
- **The railcar** rides the railbed at cart speed, and has a flatbed for 16 stacks.
- **The railway (#171):** a gravel bed two tiles deep on each side of the track, and a timber platform at the Halt.
- **Mark's Art Request 45:** the railcar in pieces and mended, the supply crate, three gravel looks, and the three pieces (`tools/cut_ar45.py`).
- **Trail travel (#172):** the station, every open place in the area you're in, and the open place nearest the station in each other area.
- **Too much trash (#173):** after you pick up 25 litter in 3 days, the Chief suggests hiring a trail crew. A hired crew also does one ordinary repair a morning where a supply crate holds what it needs.
- Old saves load, but their half-done site jobs aren't converted: start a new game.

### 0.11.2 (16 December 2026): the Player Bot, and the found keys fixed (#168, #169)

- **The found keys (#168, #169).** Keys found for one person no longer turn up for someone else, two people can't lose the same thing at once, and a favor that's done forgets its found thing. So no more two sets of keys in the pack, and no job left on the board after it's done.
- **The Player Bot** (`docs/Player Bot Spec.md`, approved 16 Dec). A bot plays from New game through the game's own verbs (walk, X, C, eat, sleep, answer). It plays First Days, then works through Lantern Meadows: it has opened the Outlook, the Old Cabin, the pond trail and Kettle Pond so far. After each run it writes a playthrough log. It runs only on demand: `python tools/run_tests.py golden` or `... styles` (`--seeds 3`). When it fails it leaves a dump, and F1's new **Load test failure** button opens it.
- **The events log.** The last 200 moments (travel, job steps, talks, choices, saves, sleeps, collapses) now ride along with every F9 report.
- **The test runner fails on any error line** in the Godot log, not only on failed tests (`tests/known_noise.txt` lists the harmless ones). It found hidden script errors in 12 older tests, listed under tracker #174 until they were fixed in 0.11.6, when the list was removed.
- **Found by the bot:**
  - X at the town gate could pick up stones instead of opening the gate, every time. The gate now comes first.
  - The job card's needs list threw an error for a single chest.

### 0.11.1 (16 December 2026): Mark's music for each area and the town (Music Request 1)

- Six new pieces from Mark, each playing out of doors by day in its own place: Across the Wildflowers (Lantern Meadows), Dawn Beneath the Pines (the Hollowpine Woods), Rails Through the Canopy (the Northern Line), Cattails in the Current (River and Swamp), Sunken Stone Ritual (Skull Lake) and Afternoon at the Village Square (Humdrum's streets).
- Winter, night and indoors keep their pieces and come first. Trail Through the Pines plays anywhere else. The music fades across as you cross into an area (`data/content/music.json` "area" rows, `scripts/audio/music.gd`).
- This is music ahead of Phase 7 so Mark can try it while he plays. The rest of the request (night, aurora, spring, autumn, cabin, festival) goes in when it comes back.

### 0.11.0 (15 December 2026): the Hollowpine Woods (Area 2), with Mark's Art Request 44

- **Five new sites** past the fire road gate, each with its notice post and its own kind of job (`docs/Hollowpine Woods Spec.md`):
  - **The Charcoal Kiln:** shore it up, rake the ash pit for the burners' ledger (a page in the Log), and put up the history sign. It gives the old bridge irons, so Mend the bridge now waits for the kiln (the bridge gate, step 2).
  - **Cedar Knob Fire Tower:** a new cedar tower with a bed in the cab. Take the aerial wire from its trunk and call the Chief. After that, "Report in" at any fire tower's radio reads back what you've finished since your last report.
  - **The Sugarbush Sap Camp:** mend the shack and tap four sugar maples, in any season. Every spring, Sugaring Off: a bucket a day from each maple while the sap runs (the first 14 days), then 4 buckets and 6 firewood boil down to 2 jars of maple syrup over three hours.
  - **The Star Tarn:** on a clear night (9 pm to 4 am, not at full moon) the pool shows stars that aren't in the sky. Copy one page of the chart a night, five in all.
  - **Hollowpine Halt**, the last job: mend the roof and platform, light the waiting-room stove, take the key from behind the ticket window, and unlock the Rail Gate. The Northern Line is reached at once. The waiting-room bench is a bed.
- **Trails:** old trails with gaps to dig between the sites, and three easy fixes from the Chief: the Kiln Track, the rest of the Old Fire Road, and the Station Road down to the Bird Blind. The Station Road's gate opens only from the woods' side.
- **The walls get gates:** the Rail Gate (to the Northern Line) and the Station Road gate stand in gaps kept open through the rock (`tools/ring_lines.py` "gaps"; `tools/check_area_walls.py` now proves each gate opens only its own way).
- Content: `tools/gen_hollowpine.py` tops the chain (one script for the area; since 0.11.3 `gen_site_jobs.py` is the top). Art: `tools/cut_ar44.py`. Tests: `tests/test_hollowpine.gd`.

### 0.10.54 (15 December 2026): the areas are walled off, a quarter less mess, old trails to the blind and the pool (#165, #166, #167)

- **#167, one area at a time:** the Old Fire Road's gate now stands in the cut through the rocks, and it's solid until you unlock it. A band of rock runs along every border between Lantern Meadows, the Hollowpine Woods, the Northern Line and River and Swamp, so the gate is the only way north. Lantern Meadows keeps a corridor along the cart trail past the logging camp to the bridge. The far bank is still a visit (the ford, canoe and ice cross). A save left standing in an area that isn't open yet wakes at the station. This replaces the Region Development Spec's "nothing is walled off" (`tools/ring_lines.py`, region.json "area_walls"; `tools/check_area_walls.py` walks the map and proves it). In winter the frozen river still reaches the Northern Line's and River and Swamp's banks: both are empty until they're built.
- **#166, a quarter less mess:** visitors drop litter 37.5% of the time (was 50%), troll badgers come 37.5% of the time (was 50%), and a tipped can spills 4 pieces (was 6).
- **#165, partial trails:** the last ranger's old trail runs from the pond trail to the Meadow Bird Blind, and from the main trail down the creek to the Trout Pool, each with two gaps to dig.
- Visitors' trail network now rebuilds when the gate opens or shuts. Forage can't land in a pocket shut inside a wall. Like any rebake, this one reshuffles where forage grows.

### 0.10.53 (14 December 2026): the bird blind opens, and the Old Fire Road gets through the rock (#163, #164)

- **#164, the Old Fire Road ran into rock:** just north of the gate, a ridge of solid rock crosses the whole park, and the line that lays the road skipped rock tiles, so the road stopped dead at a wall. The road now cuts through the ridge (11 tiles, `tools/ring_lines.py`). Saves get the cut when they load.
- **#163, the Meadow Bird Blind wouldn't open:** the badgers had dug holes in the trail (one right outside the station door), and each hole counted as a break. Everything past it stopped counting as joined to the station, so "Join it to the park's trails" never ticked, even with a trail dug all the way to the hide. X then said only "The bird log is full". A badgers' hole is now still the trail when sites are joined: a hole to fill, not a break. Saves with holes in their trails count as joined again; the holes are still there to fill.
- Forage spots keep clear of the new sites' pieces (the Hum Stones, notice posts, the bird hide, the anglers' dock), so the rebake for #164 couldn't put wildflowers under a Hum Stone (`tools/bake_forage.py`). Like any rebake, it reshuffles where forage grows.
- The hide's bird log says "A sparrow goes past the slot" (it was "Some sparrows goes").

### 0.10.52 (14 December 2026): the bridge waits for the Hollowpine Woods

- **Mend the bridge comes later:** finding the broken Old Bridge is still a Lantern Meadows job, but the Chief only sends the job to mend it once the Old Fire Road is open and the Hollowpine Woods are reached. When Stage 2 is built it will need the old bridge irons from the Charcoal Kiln (H2) instead.
- **The far bank's jobs wait for the bridge:** the summer ford, the winter ice and the canoe still cross, and nothing over there is walled off, but finding a far-bank site no longer puts its job on the clipboard. Sites found early bring their jobs in the day the bridge is mended. This changes the Region Development Spec's answer 2 ("the far bank is open early"). Saves that already have the bridge or its jobs keep them.

### 0.10.51 (14 December 2026): Lantern Meadows play test fixes (#160-#162)

- **#161, Bev's window stones:** Bev wouldn't take the three stones. Her row only offered favor things (keys, parcels), and Give leaves out anything a job wants, so ordinary things like stones had no way in. Her row now offers "Bev, I brought the stones." Any favor that asks for an ordinary thing works the same way.
- **#160, the badgers' stone at the gate:** the stone sits among the litter the badgers knock about, and it took X from a wide circle, so picking up litter kept showing the stone's line. While the stone has nothing to ask, litter, stone piles and forage come first. The stone takes X only close up, and it has its own prompt ("X: look at the badgers' stone").
- **#162, Set hour (F1):** typing an hour and pressing Set hour did nothing, because the debug buttons don't take focus and the number was never applied. Every number box is applied before a debug button acts.
- The Hum Stone prompt reads "X: strike the stone", like every other X prompt.

### 0.10.50 (13 December 2026): the data check runs clean again

- No change in the game. `tools/check_data.py` had fallen behind the More Food build (0.10.21), so the full test run ended "TESTS FAILED" even with every game test passing. A food with no foods row is allowed again when the game has a use for it: a box that opens (the dozen cookies, the whole pie) or a staple for cooking that some recipe uses (rice, pasta, potatoes, ramen packets, the s'mores kit). "letter" is now a valid way to learn a recipe: the family's parcel teaches pancakes, chicken noodle soup and potato hash one letter at a time.

### 0.10.49 (13 December 2026): Lantern Meadows play test fixes (#156-#159)

- **#156, the Hum Stones:** the hammer strikes a stone now, as X does (Mark tried the hammer and nothing happened). The stone beside the notice post was taking X as "read the notice"; the nearer of the two takes it now. A "Strike the stone" prompt by each stone, the job step says how ("press X at each stone, or strike it with the hammer"), and a quiet stone says to come back on a rainy night after dark.
- **#158, the Picnic Terraces:** the wall and the tables had no picture until built, so there was nothing to find: anything to build with no picture yet (the terraces, the anglers' dock, the far bank's pieces) now has a job flag where it goes. The notice says the steps are a good walk south of the Outlook (Mark was at the Outlook's catalog pad), and the steps say "at the flag by the notice post" and that X builds it with the hammer in the pack.
- **#157, Hester's after-closing favor:** a missed appointment, picked up at its own time and place, booked the next day ("We missed each other! How about tomorrow at 7:00 pm?") while you stood in the shop at 7:00 pm. It starts there and then now ("There you are, right on time.") with the Spend time choice on her row. Today still counts until half an hour after a company favor's time.
- **#159, jobs after the bridge:** the far bank's jobs coming with the bridge are as agreed in the spec (they keep their place in the story), but nothing said so. Every park job card now says its area ("In: Skull Lake North"), and when the bridge is mended the Chief radios that the far bank's jobs hold nothing up, and that opening Lantern Meadows' four sites gets you the Old Fire Road key. With #156 and #158 fixed, that road is open again.
- `tools/gen_fixes_01049.py` now tops the content chain (rows tagged "_fx49").

### 0.10.48 (10 December 2026): Region Development, phase one (Stage 0 and Lantern Meadows)

- **Mark's answers** in `docs/Region Development Spec.md`: all suggestions accepted, the orchard (L2) cut (31 sites), the Trout Pool is the visitors' pool, the full ghost train with Carl the conductor written into N4 for Area 3. Art Request 43 (`docs/art/art_request_43_lantern_meadows.md`): Mark's sheet came the same day and is in (`tools/cut_ar43.py`, 29 pictures: notice post, supply locker and crate, railbed tiles, tamarack, terrace wall, anglers' sign, bird blind and its vignette, the Hum Stones by day and glowing, the fire road gate and key). The tamarack's gold and bare looks and the overgrown railbed are cut for later.
- **The park map rebuilt:** the swamp about half its old size, its east part and north edge now dry Tamarack Woods (new tamarack trees); the river south of the bend and the lake's outlet creek bend gently; the Northern Line's railbed laid across the north and on over the far bank (new railbed ground), stopping at the river for the trestle; the Old Fire Road from the station yard north along the west fence to the railway, with deadfall across it (`tools/ring_lines.py`, `region.json` "lines").
- **Six areas** in order (`park_areas.json`, `scripts/game/regions.gd`): Lantern Meadows (with Kettle Pond and Static Tower now), the Hollowpine Woods, the Northern Line, River and Swamp, Skull Lake North and Skull Lake South, with their banners and map names. An area's last job opens the next; nothing is walled off.
- **Groundwork:** a new site's first job is on a notice post at the site and joins the clipboard when the site is found; a note board in every shelter, with the station's notes; a weekly supply drop of planks and nails into every open shelter's chest (and the station's); a cart bed (4 slots) and a canoe dry bag (2), from X at the parked vehicle.
- **Lantern Meadows' new sites** (`tools/gen_regions.py`, top of the content chain): the Picnic Terraces (wall them up, set out tables; day visitors), the Trout Pool (an anglers' dock; anglers pay), the Meadow Bird Blind (rebuild the hide, keep the bird log five days; birders), the Hum Stones (strange: on a rainy night strike them lowest to highest). A site can't be declared open until its own pieces are built. Then the last job, **the Old Fire Road**: the key under the flat stone by the Old Cabin, unlock the gate, clear the first stretch, and the Hollowpine Woods are reached.
- Small things found on the way: wild roses beside the meadow trail out of the station (rose hips in winter, so a winter walk there finds something); X's hint at a post says "declare it open" even with forage beside it, as X does.
- Tests: `tests/test_regions.gd`; the three-areas test now checks the six. Screenshots: `tests/support/screenshots_regions.gd`. The baked map with the six areas and new sites: `docs/region_phase_one_map.png`.

### 0.10.47 (10 December 2026): the Region Development Spec (proposal)

- No change in the game. `docs/Region Development Spec.md` and `docs/region_development_map.png`: the park in six areas (Lantern Meadows, Hollowpine Woods, the Northern Line, Skull Lake North, Skull Lake South, River and Swamp), 32 new sites with one job type each, every bed kept (12, at least one per area), each area's last job leading to the next, jobs opened and handed in where you are, a short swamp boardwalk instead of a loop, and build stages. 19 sites cut from the Locations Proposal, with reasons.

### 0.10.46 (10 December 2026): locations map, rivers with bends

- No change in the game. The locations proposal map shows the Dusk River, the outlet creek and the Lantern Meadows stream with gentle bends (a preview for when the park map is rebuilt); the crossings sit on the new course.

### 0.10.45 (10 December 2026): locations proposal, later notes

- No change in the game. `docs/Locations Proposal.md` adds: 12 indoor beds (Hemlock Siding's station house now sleeps), jobs started and handed in where you are (site signs, shelter boards, fire tower radio, supply caches), storage on the cart, canoe and handcar, more trail ideas, and the Hollow Mountain Cave entrance (51) in the north ridge for late in development. Getting back to town is left open for Mark.

### 0.10.44 (10 December 2026): locations proposal, second pass

- No change in the game. `docs/Locations Proposal.md` and its map now hold 50 new sites (22 now, 72 with them), after Mark's notes on the first pass: the abandoned Northern Line railway across the north, with two stations (Hollowpine Halt, Hemlock Siding) and the Rickety Trestle over the river; three new fire towers; four more ways over deep water (two footbridges, a beaver dam, a cable ferry on Skull Lake); the swamp cut to about half, its east part becoming Tamarack Woods; four more strange places; 10 more partial trails and 8 easy-fix old trails. Proposal only; nothing built.

### 0.10.43 (10 December 2026): the content chain runs clean again

- No change in the game. Running the whole content chain (`python -I tools/gen_fixes_01042.py`) now gives the committed files again: the Town Engine step no longer counts the Dialog Rework answers as small talk, and `text.json` keeps the rows in the order the chain writes them (same rows, new order). Later generators can chain again; `--no-chain` is no longer needed.

### 0.10.42 (9 December 2026): tracker fixes #151-#154, and a locations proposal

- **#151:** going into a house (a knock, or Hester's stair from the closed shop) no longer also says "it's too early or too late to knock".
- **#152:** a company favor's meeting after hours (Hester's delivery at 7 pm) no longer opens the shop. The door lets the ranger in ("You're expected"), and the sign doesn't say open. Other plans still hold their place open, as the Town Engine Spec says.
- **#153:** a Spend-time or trip favor ends in the person's company, so no thank-you is left waiting for later. A heart scene with someone doesn't start on the evening you spent with them; it waits for another day.
- **#154:** litter picked up on a day off still counts for its job (Spruce Up the Gate). The job finishes on the next working day, since the litter is gone either way.
- **#155:** `docs/Locations Proposal.md` and `docs/locations_proposal_map.png` propose 30 new sites in the empty north-west, swamp, south of the Outlook and Old Cabin, and south Skull Lake Country, with new partial trails. Proposal only; nothing built.
- `tools/gen_fixes_01042.py` adds the one new line (run with `--no-chain`; see the note in the commit).
- `tests/test_fixes_01042.gd` replays each item from Mark's own saves.

### 0.10.41 (9 December 2026): the Ranger Wiki

The Ranger Wiki Spec (`docs/Ranger Wiki Spec.md`), all three stages, with the five suggested answers:

- **`tools/gen_wiki.py`** builds 746 static pages into `wiki/` in about three seconds, from the game's own data, text and sprites. Nothing is typed in twice.
- **Pages:** every item (food, tools, crops and seeds, gifts, furniture, clothing, the ranger's books), recipe, animal and bird, creature, townsperson and the grocery clerk, shop and building, park site, festival, job and favor, library book and skill. Each has a wood-plate info box and sections such as where to get it, what it's used in, gift reactions, weekly schedule, shop hours and stock, steps and rewards. Forage and site pages have a map.
- **List pages** (sortable), a four-season **calendar**, and a front page with the year in Humdrum, what's new since the last build and a **Rebuild the wiki** button.
- **Spoilers** are labelled by kind (magic, creatures, heart events, the last ranger, hidden finds, year, talk, noticed jobs, fortunes) and shut until clicked. Spoiler pages stay out of lists and search unless **Show all spoilers** is on; a link to one from an open page sits inside its own small spoiler bar.
- **The tracker** serves it at `/wiki`, linked from the tracker and the Dev page. Restart the tracker once to pick up the route.
- **`tools/check_wiki.py`** (now part of `tools/run_tests.py`): every row of 37 content files has a page; no spoiler name, text or link shows outside a spoiler block; every link works; a new content file must be added to the wiki or knowingly left out. The far bank's magic sites and the sprites stay open, because the game names them openly in park jobs and item text.
- Optional short notes go in `docs/wiki_notes.json` (none yet).

### 0.10.40 (9 December 2026): the Ranger Wiki Spec

`docs/Ranger Wiki Spec.md`: a reference wiki of everything in the game, run from this machine. One script (`tools/gen_wiki.py`) builds it from the game data, and the tracker serves it at `/wiki`. It has one page per item, food, person, place, festival, job and more, with info boxes, list pages, a calendar and search. Spoilers are labelled by kind, shut by default, and checked for leaks by a test. It rebuilds in seconds as one step of every commit. Three build stages (0.10.41 to 0.10.43); five questions with suggested answers. No game changes.

### 0.10.39 (8 December 2026): the Town Talk Spec

Mark's Town Talk Spec (`docs/Town Talk Spec.md`), all five stages. Talk is one path again, with no switches:

- **One list per person** drives both the sign and the first thing they say: a favor to ask, thanks, a favor reminder, big news, then their chat. One thing a day; nothing told twice. The only sign is "!", and only for a favor to ask. X and C on a person do the same thing.
- **The row, four at most:** the favor step (highlighted), one place choice (Shop at their counter, Research with Agnes, Esme's reading), Give… (never highlighted), Bye (highlighted when there's no favor step). Hester's errands are her favor step.
- **Give…** reads "Give Rosa…", with "Never mind" first and highlighted; no favor, tool or job items, and it leaves the row at the week's limit.
- **The wave:** they wait 20 minutes where they stand; someone due at work waves and keeps walking ("Opening up at …, come by!"). No friendship. Nobody walks over.
- **First meetings** cut short still count. Dot introduces herself, and gives the cubby key, only at her post office counter.
- **The grocery's own clerk is back:** Mrs. Ferreira, with her 0.9.6 pictures and her own old lines, not a townsperson (no hearts or favors). Her day opens the grocery; talking to her gives a line, then Shop and Bye. Dot works only at the post office (she still lives over the grocery). Art Request 42 asks for Dot's new look (`docs/art/art_request_42_dot_new_look.md`).
- **Closing time:** Shop leaves the row once the shop is shut; with no step to do there, the keeper says when and where to find them.
- **Company favors** (Rosa, Teo, Esme, Hester, Marge, Pip, Sol) book their own appointment when taken. The card and the clipboard name the time and place. There, the favor step plays the scene; park trips meet at the gate and walk to the forest edge (Pip in the morning). A storm moves it with a note and a short line, and no sign. A missed one is offered again at the next talk. The scene adds no friendship of its own.
- **Friendship** comes from the chat (20 once a day), gifts, favors, a station visit, and an introduction (20). Handing over a favor item and Hester's book chat no longer add any of their own.
- **Teaching:** the "!" tip (once) and the six-line How to talk page, word for word. The words under the name are gone.
- **Removed:** the `talk.simple` switch and the code behind it; Ask… and Tell…; Spend time and invitations from talk; overheard chatter; people walking over; the personal question; the news "..." sign; waves giving friendship. `tools/gen_town_talk.py` tops the content chain (it replaces `gen_simple_talk.py`). `tests/test_town_talk.gd` replays #146 to #150 and the seven company favors.

### 0.10.38 (8 December 2026): Simple Talk

Talking to townsfolk was still too much: Bev had a "..." and talked about a cat nobody had mentioned (one of the "something odd" lines, written for inside a shop). So it is pared right back, like a cozy farm game:

- **One sign, "!"**: they have a favor for you, or you can finish a favor step with them now. No "...", no other signs.
- **X: one thing a day.** A favor to ask (then its card), else a thank-you, else a reminder of the favor you're doing for them, else big news, else their ordinary chat. Talking once a day is what makes friends; a second talk is a short line.
- **The row:** the favor step, Shop (at their counter), Give…, Bye. Agnes keeps "Research something".
- **Switched off, not deleted:** odd things, the news queue, Ask…, Spend time (walks, plans, stories), waves doing anything, people walking over, overheard chatter, the personal question after a first meeting. Tuning `talk.simple = false` brings it all back, so pieces can return one at a time.
- The first meeting, favors, gifts, shops, heart events and festivals are unchanged. The sign tip and the How to talk page say the new rules.
- `tools/gen_simple_talk.py` tops the content chain. `tests/test_simple_talk.gd` replays the #147 save.

### 0.10.37 (8 December 2026): the "!" sign

Mark's `sign_need` is in: a gold "!" on the same white balloon as the "..." news sign, so the two signs match. It replaces the stand-in "!" emote over heads and on the How to talk page. His drawing is kept as `art/raw/raw_sign_need.png`; `tools/cut_sign_need.py` draws the "!" onto the news balloon in his gold (his big grid was too uneven to shrink cleanly).

### 0.10.36 (8 December 2026): the Townsfolk Talk Spec

`docs/Townsfolk Talk Spec.md`, approved with all its suggested answers, built in one go. Talking to the people of Humdrum now comes down to five rules (the Town screen has them on a new **How to talk** page):

1. **X talks to anyone, always.** It never gives what's in hand. C on a person gives nothing either; it says to use Give….
2. **A "!" means they need you:** a favor to ask, a favor step you can finish with them now, or a thank-you. Only a "!" walks over to you.
3. **A "..." means they have something to tell you:** big news (a site opened, a lost party found), something odd, or a plan that has to move. Small gossip comes out in an ordinary chat and raises no sign. Whatever the sign promised comes first, all at once; then it comes down.
4. **The row is the same every time:** the favor step (highlighted), Shop at their counter, Ask…, Give…, Spend time (with Walk together, Make a plan and Tell them about… inside), Bye. X at a shop counter talks to the keeper; Shop opens the counter's list. Agnes's research is in Ask….
5. **Every favor is a card** (its name and whose it is, their note, the steps, the rewards), the same in person, on the town board and in a letter, with "I'll do it" or "Not now". Taking one says "New favor: Settle It. First: Ask Marge about the flood." The first favor each person asks comes at 1 heart.

Also:

- **Signs:** the basket, heart, purple "?" and gift parcel are gone. "!" stands in with the "!" emote until Mark's `sign_need` comes. The words under a name say why ("has a favor to ask", "about your favor", "has news for you").
- **First meeting:** who they are and where to find them ("You'll usually find Bev at Gifts & Notions."), one choice (what they call you), their welcome. Their personal question waits for a later talk. The first meeting ever shows the tip about the signs.
- **Waves (F)** earn a little friendship once a day; nobody stops and waits after one (Pip still sprints over).
- `tools/gen_talk_spec.py` tops the content chain. `tests/support/screenshots_talk_spec.gd` shows the signs, the card, the row and the How to talk page.

### 0.10.35 (8 December 2026): signs first, all at once (tracker #147)

A sign over someone's head now means "I have something to tell you", and it comes first. Press X and they say everything they have in one go, most important first: a favor to ask, thanks, anything odd they've seen, then news. Then the sign comes down. Before, it was one thing per conversation (Town Engine), so a "..." turned into a "?" and back again and the favor waited behind the gossip.

- The sign shows the most important thing they have: a "?" (something odd) comes before "..." (news).
- Hester's "Books are restless in {season}" now says the season.
- `tests/support/probe_signs_once.gd` replays a report's save and talks to everyone with a sign.

### 0.10.34 (8 December 2026): what the signs mean (tracker #147)

The first time you walk up to someone with a sign over their head, a tip says what each sign means and to press X: a basket for a favor, "..." for news, a heart for a thank-you, "?" for something odd. The words under their name are a little clearer ("has news for you"). `tools/gen_fixes_01033.py` now tops the content chain.

### 0.10.33 (8 December 2026): the "..." comes down (tracker #147)

The "..." (news) sign never came down: every time you talked, there was one more piece of news, so it looked as if nothing happened. Now someone tells you one piece of news a day, and then the sign comes down (or changes to whatever else they have, such as a "?") until tomorrow. This carries over a save.

### 0.10.32 (8 December 2026): favor reminders (tracker #146)

Bev's "..." sign was news, not a favor: her favor, Settle It, was already on the clipboard, and people ask one at a time. Two fixes came out of it:

- Nobody gossips to someone about themselves any more. Bev had been telling you she heard you did *Bev* a favor.
- Talk to someone whose favor you're doing, and once a day they remind you what it was, in their own words ("Any luck with that favor? Settle It.").

### 0.10.31 (7 December 2026): eating out (tracker #140, Art Request 41)

Mark's six pictures are in (`tools/cut_ar41.py`). A meal or a drink bought to eat here at the Percolator, Casa Luna or Moose & Beaver now plays as a vignette, for an hour, the same as an hour's shower (`pastimes.eat_out_minutes`), with a small lift to Heart and lines that drift up while you eat. Takeaways play nothing.

- The Percolator: coffee and a cinnamon roll in the window in the morning; out on the bench across from the green on a fine afternoon; cocoa by the snowy window in winter or bad weather.
- Casa Luna: soup at lunch, supper under the papel picado from 4 pm.
- Moose & Beaver: a burger in the booth by day, the booth at night after dark.

### 0.10.30 (7 December 2026): Art Request 41, eating out (tracker #140)

`docs/art/art_request_41_eating_out.md`: six vignettes for a meal or drink taken inside the Percolator, Casa Luna or Moose & Beaver (and one for the bench outside), with four questions and the lab's suggested answers. Tracker #139 closed: fixed by the Dialog Rework in 0.10.27.

### 0.10.29 (7 December 2026): favors, passing out in town, and more (tracker #141-#145)

Lab probes `tests/support/probe_favor_talk.gd`, `probe_room_people.gd` and `probe_town_collapse.gd` replay the reports' saves.

- **A favor is asked before a gift is given (#141, #143).** Holding something giftable, a click on someone gave it at once, so a waiting favor (the basket) or anything else over their head never came up. Now someone with a sign up is talked to first, with either button, once a day; after that a click gives the gift. "Talk" from a shop counter's menu always talks.
- **No one else's "Anything else?" (#144).** One left over from an earlier talk (Bev) came up after Spend time with Hester. It now goes when a talk starts or ends.
- **Passing out in town (#142).** The ranger was put in the station bed but left "in town", and the screen errored every frame. Now they're carried home through the gate; a save stuck that way loads in the bed.
- **The campground's bathroom (#145).** The second bathroom kit at the gate is the Gate Campground's own: it's offered once the campground is ordered, and named "for the gate campground".
- Ghost stories and children's books had no name in the notebook ("wb_genre_ghost_story"); book titles keep their capitals in "Bought ...".

### 0.10.28 (7 December 2026): messages on time (tracker #138, #142)

Lab probe `tests/support/probe_msg_timing.gd` plays a day in the real game frame by frame and logs when each line was said and when it showed. Seven lines at once used to show the last one first, lose two, and bring one up 16 s late; job news landed after the ranger had walked out.

- **One feed for the message plate and the job toasts.** Lines show in the order they were said; a new one never cuts in.
- **Up to three lines at once** on the plate (and three toasts). When more wait, a line that has been up 2.5 s makes room. Seven at once now all show within 6 s, in order.
- **Nothing shown late somewhere else.** A line still waiting when you leave the room, shop or town is let go, and so is one waiting more than 20 game minutes (job toasts: 30, and they still show after you step out).
- **Held under a talk.** While someone is talking, the plate steps aside and the toasts stop counting down; lines said during the talk show the moment it ends. A line you'd already read before the talk doesn't come back.
- **Jobs catch up before a talk.** Entering or leaving a building, a shop or town checks the jobs at once, and so does starting a talk, so "step done" comes before anyone speaks.
- F9 reports now carry the last 30 lines and what became of each (shown, or let go and why). New `messages` section in tuning.

### 0.10.27 (6 December 2026): the Dialog Rework

All four stages of Mark's `docs/Dialog Rework Spec.md`. No new art.

- **The box and the row.** Right-click someone and they speak first: one line types into a box with their portrait, name and hearts. Under it, a row of at most three choices: the favor or job action first, then **Ask about…**, then one situational choice (Tell, Got a minute?, Invite…, Research) or **Bye**. Exactly one choice is always highlighted; the move keys move it, and a press picks it. Answers come back to the row; only Bye, a gift, a finished Got a minute?, an invitation made, cancel or walking off ends a talk.
- **Ask about…** has three lines: the best topic, "Seen anything odd lately?" and "Something else…", which opens the notebook's Topics page to pick from.
- **Replies** have two answers, the light one first and highlighted (never the romantic one). Introductions keep two answers each.
- **One real chat a day.** Later talks the same day get a short "again" line and give nothing.
- **Gifts by holding.** Hold something giftable near someone and a little parcel shows over their head; right-click gives it, and they answer in the box. Tools and things a job or favor needs never count. A gift doesn't use up the day's chat.
- **Got a minute?** Free: they say yes and the box fades into the scene, with two responses per beat. Busy: they name a time, with "See you then" or "Another time".
- **Invite…** offers up to three activities; they suggest the time, with "Sounds good" or "Another day".
- **Balloons.** Wave answers, passing hellos, "Ranger!" calls and "Later, then" (when you walk off from someone who came over) float in speech balloons over heads. The box never opens by itself.
- **Overheard chatter.** Pairs and groups standing together outdoors trade 2–4 balloon lines when you're within about 6 tiles, once per group per game hour.
- New tables: `row_choices`, `again_lines`, `balloon_lines`, `overheard_chatter`, `invite_first`, and a `dialog` section in tuning. `tools/gen_dialog.py` now tops the content chain.

### 0.10.26 (6 December 2026): tracker fixes #135, #136 and #137

- **#135:** the station's messy desk, dusty shelf and heap of boots are gone (they were the old opening's dusting), and so is the "Desk's a mess" job. That frees up room in the station.
- **#136:** the trash bucket in the station is gone. The first trash can for the storm-mess job now waits in the supply closet.
- **#137:** Survey the Gate Area flags all three spots, on the ground and on the map, each with a circle showing how close is close enough. Each flag comes down once its spot is surveyed.
- Fixed in the 0.10.25 notes: the park sign is carved from the Make sheet (K), anywhere, not only at the workbench.
- An older save still on Get the Station Shipshape keeps its pieces.

### 0.10.25 (6 December 2026): First Days

All five stages of Mark's `docs/First Days Spec.md`, with his Art Request 40 pictures. AR40 came back with no answers, so the lab's suggested answers stand. Mark drew the sealed sheet himself.

- **Saving.** The game saves when you quit to the title, quit the game or close the window. Continue picks the most recent save and shows a quiet resume card: the park's name, the day, and the job you were on. A collapse still costs the evening and the rescue fee, but everything done that day stays done, and the game saves on waking.
- **Day 1.** One job at a time, pinned, with a light helping hand:
  - Firewood: follow a faint path out east to a downed pine, cut it in four (sawdust, then the root plate), and stack twelve in the station's wood box. The box fills in four pictures, and the kindling basket fills too.
  - The park sign: carve the good board from the Make sheet (K). A carving card asks for the park's name, starting from "Dusk River", and the sign goes up by the station path. The name is used everywhere the game said "Dusk River Park", and each park now has its own save file.
  - The storm mess: branches and leaves round the yard. Clearing them opens the town.
- **The afternoon.** Meet the Mayor at the gate. For the first week the clipboard holds at most four jobs; more wait their turn, and the clipboard says they can wait.
- **Night one.** The first sleep plays a short scene once. A collapse on night one moves it to the next sleep. (What it shows is kept for players to find.)
- **Day 2.** Survey the Gate Area (three points), which brings in the first rumors and the first real choice. Spring upkeep jobs start on day 3. Days 1 and 2 are never a day off.
- The old opening (Get the Station Shipshape) now applies only to old saves and tests.
- `tools/gen_first_days.py` now tops the content chain; `tools/cut_ar40.py` cuts the AR40 sheets.

### 0.10.24 (6 December 2026): the First Days spec and Art Request 40

Mark's `docs/First Days Spec.md`, worked out from the simulated cozy-player reviews of 0.10.23 (`docs/reviews/`): outside first, strange soon, stop anytime. It rebuilds the first two days (a guided day-1 chain of firewood, the park sign and the storm mess; meeting the mayor; a night-one vignette; surveying the gate area on day 2), caps the clipboard at four jobs in the first week, lets the player name the park, and adds save on quit with no rollback on collapse.

`docs/art/art_request_40_first_days.md` asks for its pictures in five sheets:
- the downed tree, its cut stages, the root plate and a faint path;
- the station wood box at four fill levels, kindling, and the good board;
- the park sign with a plain band for the name, and the carving card;
- the storm branches and leaves;
- one sealed sheet for night one, which the lab suggests drawing itself so it stays a surprise.

There are seven questions with suggested answers. The build starts when the sheets come back. No game changes in this version.

### 0.10.23 (6 December 2026): tracker fixes #129, #131 and #134

- **#129, messages spilling past their paper:** the message plate's height came from a guess at the line count, and the label could wrap one more line than the guess, so a last word sat below the paper. The plate is now as tall as the lines the label really wraps into (`scripts/ui/hud.gd`). A test runs every message line through it.
- **#131, a dock built by mistake:** a new piece's marker (a dock, a woodshed, the boardwalk, the telescope, the loop trail, the far bathroom) showed from day one, so X near the pond built the dock before any job wanted it. Now a new piece only shows once its job is given; X asks "Build ... here? It takes ..." before using anything; litter in reach is picked up first. In old saves, a piece built before its job is taken down and its things go back in the pack (`scripts/game/jobs.gd`, `game_session.gd`).
- **#134, visitors piled at the entrance:** parties stopping at the same place, or setting off together, were drawn on one spot. Each stopped party now gets its own patch of open ground, its members stand in a wider ring, and parties walking together walk one behind the other (`scripts/park/park_view.gd`). Drawing only: where visitors go is unchanged.
- **Found while fixing:** the five new-piece jobs had no reward line (the card showed a code word); the job arrows over brush could log a drawing error every frame far out on the map.

Content from `tools/gen_fixes_01023.py` (now top of the content chain, rows tagged `_fx23`). Tests: `tests/test_fixes_01023.gd` (7); Mark's saves #131 and #134 added to `tests/fixtures`.

### 0.10.22 (5 December 2026): the Town Engine

Built from Mark's `docs/Town Engine Spec.md`, all four stages. No new art. Content from `tools/gen_town_engine.py` (now top of the content chain, rows tagged `_te`).

**Checks first** (`scripts/town/town_check.gd`):
- a content checker run by the tests before every build: places, people and facts exist; every routine stop is somewhere that person may be at that hour; every shop has a keeper who opens it; lines that name a time, weather or season carry the check; every person has safe fallback lines;
- a town simulation: days in every season and weather, every 10 minutes, every person: body, map and "where" lines agree, shops are open exactly when a keeper is in them, nobody is anywhere forbidden; every invitation for every person happens or is moved;
- a guard report (`user://guard_report.json`) of anything the live guard caught, and the F9 report now carries the last line and why it won; F1 has a "Why?" view.

**Where people are** (`scripts/town/town.gd`, `scripts/town/ledger.gd`):
- one answer for where anyone is, in a fixed order: plan, wait, weather, their day, fallback; the map, Who's Who, "where" lines, bodies and shop doors all read it;
- shops have no hours table: a shop is open when its keeper is at work in it (`places`, reworked `routines` by weekday); door signs read the hours from the keeper's days;
- nobody is placed inside a shut building they don't belong to; Pip is home by 16:30 and never in the park; a storm that shuts the shops sends people home;
- people walk a path network that keeps to the walks and off walls (`path_network`); off screen they are simply where they should be; a stuck walker retries once, then is moved out of view and reported;
- plans live in the town ledger: the invite menu offers only days that work, a booked plan holds its person and keeps its place open, and plans are checked each morning and an hour before; one that can't happen is brought to you (a heart sign, or a note at the station) with a new day to take or let go.

**What people say**:
- people know only what they saw, heard on the grapevine (over a day or two) or were told; private things never spread; big moments stay fresh a season;
- lines whose moment doesn't fit never play (the live guard swaps in safe small talk);
- one thing per conversation: what someone has to tell you waits in a short queue; the sign over their head is its top item and comes first; then "Anything else?" or "See you later"; nothing is told twice, and small news that waits past its week leaves quietly.

**Save repair**: old saves' plans move into the ledger and are re-checked, everything that already happened counts as heard, and everyone is placed at their answer.

Lab calls: Town Hall is the mayor's (Dot keeps the grocery, and works the post counter on Mondays when the grocery is shut); shops shut for festivals; the path network is worked out from the town's walks rather than hand-placed; the F9 report box is the flag key.

### 0.10.21 (5 December 2026): the Gate Campground and More Food

Built from Mark's two specs with his Art Request 39 sheets. AR39's suggested answers were used.

**Gate Campground** (`scripts/park/gate_camp.gd`, content from `tools/gen_gate_food.py`):
- a six-tent campground in the entrance clearing's north-west corner, with a spur trail and its own bathroom; built from the site kit like other pads;
- campers come in the afternoon, stay one or two nights, stand by their tents by day, sit round the fire in the evening and go into their tents in quiet hours;
- the fire is lit on evenings when campers are in; the ranger can sit with them for stories, tunes or chat, and in summer there's a sing-along about once a week;
- upkeep: a woodpile to keep stocked and ash to clear after busy weekends, both as clipboard jobs, plus a notice board with the camp's news;
- lit tents and lanterns glow at night (the night-glow limit went from 8 to 16).

**More Food** (`scripts/game/food.gd`, content from `tools/gen_food.py`):
- a 40-slot pantry cupboard in the station from day one; cooking in the station uses it first, leftovers go in it and you can pack a lunch from it; groceries can be sent up to it when your pack is full (they arrive by 18:00);
- the Corner Grocery adds a deli (sandwiches and a soup of the day), heat-up meals, staples for cooking, ramen and cup noodles, snacks and s'mores kits; staple prices came down;
- the Percolator is now the Percolator Café & Bakery: morning bakes that sell out, all-day treats, seasonal bakes, whole pies and cookie boxes;
- Casa Luna opens at 8 with breakfast, has a bigger menu and Rosa's daily special;
- six campfire recipes from the start, and eight stove recipes learned from cards, letters, Rosa and Wren; campers share a plate at the gate fire.

Fixes found while building: the station pantry sits clear of the table, a store with more slots than the wall holds draws them smaller, and the ID strip stops short of a tall store. Tests: `tests/test_gate_campground.gd` (16) and `tests/test_more_food.gd` (22); older tests updated where the specs changed things on purpose (Rosa's morning, pantry size, heat-up meals). Screenshots in `docs/status/01021_shots/`.

### 0.10.20 (5 December 2026): Art Request 39 for the Gate Campground and More Food

Mark sent two specs: `docs/Gate Campground Spec.md`, a campground in the north-west corner of the entrance clearing with campers, a fire to sit at and a woodpile to keep stocked, and `docs/More Food Spec.md`, which adds a station pantry, a grocery deli, a bakery at the Percolator, a bigger Casa Luna menu and campfire cooking.

`docs/art/art_request_39_gate_campground_more_food.md` asks for their pictures in five sheets:
- the gate campground: the corner, tents, pump, woodpile, notice board, lantern and a fireside picture;
- the pantry cupboard, the grocery deli and shelves, and the Percolator's bakery case;
- food icons for the grocery;
- food icons for the Percolator and Casa Luna, including the eight on today's menus that have no icon yet;
- campfire cooking, campfire meals and the new stove recipes.

There are seven questions with suggested answers. The build starts when the sheets come back. No game changes in this version.

### 0.10.19 (5 December 2026): Hester and Books, all four stages

Mark's Hester and Books spec (`docs/Hester and Books Spec.md`), built with his Art Request 38 sheets (`tools/cut_ar38.py` cuts 79 pictures). Content comes from `tools/gen_hester.py`, which now tops the content chain (it runs `gen_talk.py` first). Code is in `scripts/town/bookshop.gd` (`session.quill`) and `scripts/town/archive.gd` (`session.archive`).

- **The move:**
  - Quill & Cobweb is on Main Street by the square. The Percolator, Casa Luna and the outfitters moved a little east to make room.
  - Hester Quill is the fourteenth townsperson, with a flat up the creaky stair. She's open 10:00 to 19:00 and closed Sundays, and her window stays lit till midnight.
  - The library is now the Humdrum Historical Society: archive shelves, map drawers, framed maps and a Gazette item. The grocery no longer sells books.
- **Who else read it:**
  - Forty books at Hester's, eight on the shelves each week, changing on Mondays.
  - Hester's Pick follows the ranger's taste and costs 25% more. A Miss Pennywhistle volume is held for the ranger each season. Finished books sell back at a quarter of their price.
  - Skill books are never sold: Hester says who has one, and they give it.
  - Every book has 2 or 3 readers (Pip only children's books). Hester names them. Telling a reader about the book gives 30 friendship once, with a back-and-forth if they hated it or argue, and sometimes a loan. Three book chats bring the book club nudge.
- **Research:**
  - Agnes's Research… takes one question at a time, and the folder is ready the next morning.
  - 29 folders with old photographs go on a new Research page in the Log. Some add pieces to the town's mysteries, and some point to unfound sites in words only.
  - Six old maps add old names to the ranger's map, only on ground already walked.
  - Reading in the reading room rests a little.
- **Hester's heart:**
  - Romance stages: her patter slips at 4 hearts and goes quiet once dating.
  - Her oddities, mischief, hints that come true, her strange side and five story beats, including the shop's key. These are in the spoiler tables only.

Tests: `tests/test_hester_books.gd` covers the spec's 20 tests and more. Old saves load with Hester at 0 hearts and no research.

### 0.10.18 (5 December 2026): Art Request 38 for Hester and Books

Mark's Hester and Books spec is in `docs/Hester and Books Spec.md`. Hester Quill opens Quill & Cobweb, a bookshop on Main Street, and becomes the fourteenth townsperson. The library becomes the Humdrum Historical Society, where Agnes researches things for the ranger.

`docs/art/art_request_38_hester_and_books.md` asks for its pictures in six sheets:
- Hester and Margin the cat;
- Quill & Cobweb outside;
- the shop inside, and Hester's flat;
- the Historical Society and six old maps;
- the Research page and twelve old photographs;
- new book covers, two pictures and town details.

There are six questions with suggested answers. The build starts when the sheets come back. No game changes in this version.

### 0.10.17 (4 December 2026): fixes from the Talking and Favors play test

Mark's tracker items #107 to #128 (and #102 to #106, fixed in 0.10.11, now marked). The lab replayed Mark's saves to find each cause; `tests/test_tracker_0117.gd` checks them.
- **Favor questions are in the talk menu (#106, #112, #127).** The steps worked, but Bev's Ask list had 40 rows and a look-alike topic. "Ask about the missing weathervane" now sits at the top of the person's talk menu, in green.
- **A short Ask list (#117):** favor questions, the three usual questions and things mentioned, then a row each for places, people and odd things.
- **A small talk box (#122):** along the bottom, a third the size, their picture on the left and the choices in two columns on the right.
- **Messages (#115, #121, #124)** sit on cream paper, wrap onto two lines and stay up longer.
- **Festivals (#113):** time runs on; arriving says what to do, and the activity ends with what's left. Stepping out and back in rejoins it.
- **In the right place (#107, #108, #110):** Rosa's and Wren's "sit down" first lines are only said in their shops; Rosa spends her mornings at the grocery, not on Main Street.
- **The mayor (#111)** can be talked to across his desk: indoors, talking reaches across a desk or counter.
- **Full pack (#109):** a meal made with a full pack asks whether to eat it now; it waits in the workbench box otherwise. Nothing made is lost: with no box, it goes on the ground.
- **Drinks (#114):** food and drink can be had in town with C; drinks say "C: drink".
- **The gate (#119):** after the first visit, walking into it goes to town.
- **The face by the clock (#120)** is half as big again; **balloons (#123, #128)** are drawn full size, and the name tag says what one means.
- **Visitors' questions (#124):** they say they have one; X by them hears it.
- **Watering (#125):** the thirsty note says how, and where to buy a can.
- **Doors (#118)** fade from black.
- **The ranger bake-off is settled:** the game's own ranger (A) stays. The F1 switch is removed; the bake-off's files stay in `art/bakeoff/ranger/` for reference.
- Not built yet: #116 (more food, a bookstore) and #126 (a campground) are new features and need a short spec.

### 0.10.16 (4 December 2026): the ranger bake-off

Three versions of the ranger's walk sheet, side by side, with nothing in play changed. The results, scores and pictures are in `art/bakeoff/ranger/README.md`.
- **A** is today's ranger, unchanged.
- **B** is the original ChatGPT sheet cleaned by a new grid-finding mode of the cleanup tool (`--mode grid`; the old mode stays the default). It finds ChatGPT's own big pixels, takes one colour from the middle of each, then closes outline gaps and removes stray pixels.
- **C** is drawn by Claude pixel by pixel at 16 by 32, from text grids kept for hand edits.
- **Debug switch:** F1 panel, "Ranger art: A / B / C". It starts on A and is removed once a winner is picked.
- 5 new tests (size, palette, feet, the switch); `art/raw/` and `art/final/` unchanged.

### 0.10.15 (3 December 2026): Art Request 37 in: Talking and Favors' pictures

Mark's nine AR37 sheets, cut by `tools/cut_ar37.py` into 108 pictures, all in the game, with all five suggested answers taken:
- **Dot Fairweather** has her own walk sheet and portraits (a navy cardigan, half-moon glasses, a pencil in her bun).
- **The post office** has a sorting desk, mail sacks, a parcel shelf and scales. Waiting parcels sit on the counter in three sizes. Outside stand a red post box and the parcel cubby.
- **The ranger waves** (F) with Mark's two-frame wave, and townsfolk wave back with the wave emote.
- **The four head signs:** news, a favor, a thank-you, something odd.
- **The town board** is the cork board on posts, with the notes pinned up in each writer's pin colour.
- **The Who's Who map and welcome tokens** are on the People screen, and the Gazette's page heads its tab.
- **Mark's quarter, half and three-quarter hearts**, and a new locked heart.
- **Fourteen Spend time pictures** stand behind the talk while you spend time with someone. The Humdrum Hour has its picture by the radio.
- **Postcards** for every site and festival, pinned up in townsfolk's rooms. New icons for the camp radio, wild mint, cedar, bunting, the weathervane and the copper fox.
- **A pencil label** under each rumor's name on the map. The rumor circles from stage 3 are now drawn on the map too; before this they were never shown.
- **Small town details** come and go with the day, the weather and the season (a bicycle, a puddle after rain, raked leaves in autumn), and a few in the shops.

Tests: `tests/test_art_ar37.gd` (3 tests).

### 0.10.14 (3 December 2026): Art Request 37 for Talking and Favors

`docs/art/art_request_37_talking_favors.md` asks for the pictures the Talking and Favors spec needs, in eight sheets:
- Dot Fairweather and the post office;
- waving and the four head signs;
- the Who's Who and the welcome tokens;
- the cork boards, the Topics page and the Gazette;
- hearts filled by quarters;
- fourteen Spend time pictures;
- postcards, the Humdrum Hour and the new items;
- a sheet of ordinary town details.

Everything is already in the game with placeholders, so each piece goes in as it comes back. Five questions with suggested answers. No game changes in this version.

### 0.10.13 (3 December 2026): Talking and Favors, stages 4 and 5: slow time and the weird

The last two stages of Mark's Talking and Favors spec. Full notes in `docs/status/talking_stages_1_5_status.md`.

**Slow time** (`scripts/town/slow_time.gd`):
- **Spend time with…** Someone free says yes; someone working names a time and place.
  - The talk comes in beats: listen, ask more, share, or lighten it up. Each person warms to some more than others.
  - It goes deeper with hearts, at their best setting, on a day off and on the first snow.
  - Once per person a day.
- **Invitations** from 2 hearts: supper, coffee, a creek walk, fishing or the square's bench. There's a reminder that morning; a missed plan is met kindly.
- **Park trips** from 6 hearts: a friend walks behind you on the trail to a site. Pip goes only to the forest edge and is home before dusk.
- **Postcards** from every site and festival, sent through Dot and pinned up in their rooms. Up to eight; the oldest goes in a drawer.
- **The Humdrum Hour:** Fridays 7 to 8 pm on any radio, a new 80g camp radio included. Call in from the tower and the whole town hears at once.
- **The 26 favors reworked:** 13 errands, 7 asking around and 6 company, two per person. The old ones are kept only so favors under way can finish.

**The weird** (`scripts/town/weird.gd`): small oddities that become topics, a strange side for each townsperson, three town mysteries built from pieces, and odd Gazette items and Hour calls. All are spoiler rows (`data/content/spoiler_talk.json`), from the local spoiler file; none appear in status notes or sample lines.

Tests: `tests/test_talking_s45.gd` (12 tests, one plays all 26 favors to the end on a working day and a day off), plus a secrecy test.

### 0.10.12 (3 December 2026): Talking and Favors, stages 2 and 3: meeting people and talking

The second and third stages of Mark's Talking and Favors spec. Full notes in `docs/status/talking_stages_1_5_status.md`.

**Meeting people** (`scripts/town/meeting.gd`):
- **F waves.** Whoever you face, up to about half a screen away, answers in character and waits about 20 minutes. Visitors in the park wave back.
- **People come to you.** A sign over someone's head means news, a favor, a thank-you or something odd. If you're near and not busy, they walk over and say your name, never while a menu, talk or card is open. Friends wave first, and close friends come over.
- **The welcome.** On the first walk into Humdrum, Mayor Pruitt is waiting, and gives the Who's Who: a new page on the People screen, filled in as you meet people, with where each usually is at this hour.
- **Introductions.** Each first meeting asks your name (first name or "Ranger") and one small question they remember. Most people give a welcome token.
- **The town is glad of the park**, in lines that follow its growth.
- **Weather moods.** Rain crowds the Percolator. Fog makes people quieter and stranger. The first snow makes everyone sentimental. A clear summer evening keeps people outdoors. A storm closes the shops early.

**Talking** (`scripts/town/talking.gd`):
- **Talking opens a small choice:** Chat, Ask about…, Tell about…, Give…, plus any favor thing to hand over. A chat can end with a quick two-choice reply.
- **Topics** collect on the People screen.
- **Ask about** works on anyone and any topic, each in their own voice. Three questions are always there. A favor's talk steps are asked about: the step ticks on screen ("Wren's Rumor Run · 1 of 3").
- **Tell about.** Park stories and the ranger's own life. Telling the right person gives a little friendship and sometimes a new topic.
- **The grapevine.** Public deeds spread over a day or two, and Bev gets them wrong. People remember your introduction answers.
- **Rumors that narrow.** Each account of a place draws a labeled circle on the map, sized by how reliable the teller is. Overlaps narrow, never below 6 tiles.
- **The Humdrum Gazette** comes on Sundays, in the mailbox and on the town board, and keeps its back issues.
- **Park visitors** sometimes come over with one ranger question. A good week earns a line in the Chief's report.

All the new lines are drafts from `docs/Townsfolk Voice Sheets.md`, written by `tools/gen_talk.py`; `docs/status/talking_sample_lines.md` has 30 of them to check. Tests: `tests/test_talking_s23.gd` (14 tests).

### 0.10.11 (3 December 2026): Talking and Favors, stage 1: make it work

Mark's Talking and Favors spec (`docs/Talking and Favors Spec.md`, with `docs/Townsfolk Voice Sheets.md`) replaces the lab's draft. This is its first stage, which fixes everything broken with favors (tracker #102 to #106) before anything new is added:
- **Favors work fully on a day off**, rewards and all. Only park jobs wait.
- **Nothing is taken for nothing.** A thing leaves the pack only if a favor's step really counts for it; otherwise the person says why and the ranger keeps it. A favor thing (a parcel, someone's keys) can't be sold, given as an ordinary gift, or dropped outdoors.
- **One way to talk.** The shop counter's Talk stamp goes the same way as talking anywhere else, so favor steps, first names and journal moments all count there. With a favor thing in the pack, talking opens with it: "Teo, I found your keys!"
- **Dot Fairweather, postmistress.** Humdrum's Dot moves from the grocery to the post office, behind its counter on weekdays 9 to 4, and keeps the corner grocery downstairs on an honour jar. Parcels wait as boxes on her counter, picked up with X, and a full pack says so. Outside hours they wait in a parcel cubby by the door; Dot gives its key when you first meet her.
- **Lost things glint** when you're near and are picked up like rocks, with a "+1". A lost thing is out in the park as soon as its note goes up, so it can be found first ("Someone's keys"); give it back and the favor joins already part-done. In the pack, favor things say whose they are: "Teo's keys, for Teo".
- **Take it or Leave it.** The town board's notes are read one at a time. A note left stays up about a week; then its writer takes it down and is kind about it. The mailbox's favor letters, the Chief's upkeep and trail jobs on the station note board (left, they stay until the season turns), and the lost party on the radio are all Take it or Leave it too. In person, "Not now" still leaves an ask open for a week.
- **One favor per person.** While someone waits on one favor, none of their other notes go up and they don't ask for another ("Once you're done with that, I've got another thing"). The board gets about a note a day (two on a rainy one), up to four.
- **Everything at the station is in reach.** Inside the station, or any cabin or tower, every chest, the workbench's box and the supply shelf count for cooking, making, a spot's needs and a job's "You'll need", without moving anything. A book on the shelf is read where it sits.
- **Hearts drawn the same everywhere,** never as numbers: ten slots (a romance candidate's 9 and 10 locked until dating), the next one filled by quarters, the same row in the talk box and on the People page. Rewards say what they're worth in words ("about half a heart with Teo") beside a heart filled to match. A heart that fills while talking fills as the talk closes.
- **Mark's games are mended on load.** Favor things taken without the favor moving go back in the station chest, with a note, and lost things left in piles the old way glint instead. Mark's four saves from #102 to #105 are now test files, and every stuck favor in them can be finished.

Tests: `tests/test_talking_s1.gd` (12 tests). The older tests keep jobs and favors joining as they come.

### 0.10.10 (3 December 2026): a draft spec for talking and favors

From Mark's 0.10.9 tracker items (#102 to #106), about townsfolk favors, talking and hearts. The lab loaded Mark's saved games and found the causes:
- on a day off, favor steps never count, and handing over an item takes it anyway;
- talking at a shop counter skips favor steps;
- asking someone something gives an ordinary line;
- a parcel can vanish with a full pack;
- hearts read differently on the talk box, the People page and reward cards;
- reading the board takes every favor at once.

`docs/Talking and Favors Spec (draft).md` sets out these findings and a first proposal (favors on the day off, one way to talk, favor exchanges or a small topic system, giving and collecting, fewer and clearer favors, hearts the same everywhere, repairing current saves, and the tests). Every design choice is marked **Mark to decide**. Mark is reworking it; the lab builds from his version. No game changes in this version.

### 0.10.9 (2 December 2026): Phase 7d, Moose & Beaver, and all of Phase 7

Built from `docs/Moose & Beaver Spec.md` with Mark's Art Request 36 sheets, taking all six suggested answers. Details and what to test: `docs/status/phase_7d_status.md`.

- **Moose & Beaver**, a friendly roadside restaurant at the east end of Humdrum's main road, open every hour of every day. By night its neon and gold windows are the brightest light on that edge of town. Mark's carved statue of Murray and Bev stands outside.
- **Lorraine** (day) and **Desmond** (night) at the counter, with their own lines and faces. They aren't townsfolk, so they have no hearts. After three late visits, Desmond asks **"The usual?"**
- **The cheapest food in the game**, eaten here or taken away: poutine, rotisserie chicken, tourtière, soup, breakfasts until 11, beaver tails and other treats, and a special each season. Proper meals count for Body; treats don't.
- **Seasonal gifts:** four per season, one with a proper meal at most once a day, never a duplicate, shown on a **collector's shelf** at the station. Missed ones come back next year, and a full set unlocks nothing.
- The tip jar, a buyable mug, a storm-night line, winter's steamed windows and parkas, a booth to pass time in (**T**) with Mark's window-booth picture, and regulars (Gus, Marge and Nell, Sol).
- Tools: `tools/cut_ar36.py`, `tools/gen_7d.py`. Tests: `tests/test_moose_beaver_7d.gd`.

### 0.10.8 (2 December 2026): Moose & Beaver joins Phase 7, and Art Request 36

Mark's Moose & Beaver spec (`docs/Moose & Beaver Spec.md`) becomes the last part of Phase 7, stage **7d**: a friendly roadside restaurant at the east end of Humdrum's main road, open 24 hours, with the cheapest proper meals in the game, two counter people, a night cook who learns your usual, and four seasonal sets of collectible gifts for a shelf at the station.

- **Art Request 36** (`docs/art/art_request_36_moose_beaver.md`) asks for what it needs in six sheets: the building by day and night and the mascot statue; the inside; the two counter people and Murray and Bev; fourteen menu icons with the to-go bag and the mug; the sixteen gifts and their shelf; the four promotion posters and a night-time booth vignette.
- Building waits for the art. No game changes in this version.

### 0.10.7 (1 December 2026): fixes from the first night of Phase 7 testing

Tracker #81 to #101, from Mark's evening of play.

- **Passing time works.** T's list opened a second "how long?" list that closed at once, so nothing ever started (#89, #90). It now stays up, and the quiet-time picture shows a bar for how much of the time has gone.
- **Reading a bought book:** hold it and press C, then choose how long (#82, #91). The reading picture shows the book's title and a bookmark bar; stopping says how far in you are, in words. A finished book says so.
- **A word about T** the first evening you come home (#83).
- **Hearts come sooner** (half the points per heart), and talking says how close the next heart is, in words: "a little way", "halfway", "nearly" (#86, #101).
- **The journal always has something to say** (#98, #100): lines can come back after three days rather than a week, and if every line has been used lately, the oldest is used again. Mapping a place and opening a site now count as moments for it.
- **The meals lines match the day** (#81): the check-in's "eating badly lately" lines are no longer used on an evening after a proper supper (one said "beans from the tin" after tamales at Casa Luna), and the journal's own line tells no meals apart from a missed lunch.
- **The garden:** planting now says to water each day (C with the watering can) or let the rain do it; a morning word when crops went thirsty; watered soil looks darker; and a square marks the soil the seeds, can or shovel will work on (#88, #97).
- **The rain shell** goes on by itself when it rains and comes off when it stops, back to the coat you had on (#87).
- **Messages** sit on a wooden sign, stay up longer for longer messages, and queue rather than replace each other (#92).
- **The shop** says when the backpack has no room, and won't sell until there is (#85).
- **Animals** stay out of the fenced garden (#99).
- **Dot's berries favour** waits for summer, when berries can be picked (#94).
- **Shop-counter lines** ("The good tables are by the window") are only said in the shop (#95).
- **Closed shops and empty homes are dark at night**; open ones and homes with someone in still glow (#96).
- **On a day off** in A full life, work is set aside but the whole park is open to walk and forage in; no more turning back at the gate (#93).
- Station windows in rain (#84): in testing they do turn grey with rain streaks, by day; the small sky-blue squares beside them are paintings. Asked Mark which he saw.
- Tests: `tests/test_tracker_0107.gd`.

### 0.10.6 (1 December 2026): the way to play, made a clear choice

From the first play test of Phase 7: the choice of how to play was easy to miss, and skipping meals seemed to do nothing.

- **The way to play is its own step.** After the name, two big cards: *A full life* and *Just the job*, each saying what it means (click one, or arrow keys and Enter). A full life then asks for the usual day off and a favourite season, with a note that both can change later. Esc goes back a step. (In 0.10.0 to 0.10.5 this was a line on the sign-in sheet that didn't look clickable.)
- **A day without proper meals is noticed.** In A full life, the evening journal now opens with a gentle line about it ("Didn't stop for lunch today."), as the voice guide has it: the journal and check-in only, never a pop-up. Skipping meals still never causes hunger or collapse; a pattern of it clouds Body over a few days.
- Tests: `tests/test_choice_0106.gd`.

### 0.10.5 (1 December 2026): Phase 7c, the people, and all of Phase 7

Built from the Phase 7 spec's stage three and its spoiler addendum (all suggestions taken), with Mark's Art Request 35 sheets. Details without spoilers, and what to test: `docs/status/phase_7c_status.md`. With this, all three stages of Phase 7 are built.

- **Kindness both ways:** surprises from townsfolk (on the porch, made for you, in passing; more from closer friends; some when they notice), **invitations** (supper, cards, a walk, fishing, shooting stars, a partner's picnic on the day off) taken up with T, missed plans met with understanding, things left on a friend's step (C at their door), friends had over on the porch.
- **First names** from close friends, and from everyone on the day off; **the book club** on the green.
- **Letters** from the Chief and from home, parcels, writing home; the family's sayings in the weekly quotes.
- **The pet** (play, walks, the cat's own pictures, a greeting at the door), **staff** days off and care, **visitor** thank-you cards.
- **Memories of what helped**, **the season page**, **the ranger's year** in the yearly review, rare moments.
- Mark's near-square vignettes are framed on a mat. Content from `tools/gen_7c.py` and `tools/lines_7c.py` (44 kindness rows, 37 letters, 121 new lines). Tests: `tests/test_people_7c.gd`.

### 0.10.4 (1 December 2026): Art Request 35 for Phase 7c

- `docs/art/art_request_35_phase_7c.md`: only what Art Request 33 didn't cover for stage three, the people. N1 is eight more vignettes: three for the cat (the pet vignettes only showed the dog), a walk with a friend, the porch at dusk with a friend, a fishing invitation, a picnic for two and the book club. N2 is a thank-you card, a family recipe card, a birthday card and the picture for the yearly review's "The ranger's year".
- No game changes. 7c is built once the sheets come back.

### 0.10.3 (1 December 2026): Phase 7b, the pleasures

Built from the Phase 7 spec's stage two (all suggestions taken) with Mark's Art Request 33 K3 to K5 and Art Request 34 sheets. Details and what to test: `docs/status/phase_7b_status.md`.

- **Passing time (T):** thirteen quiet activities, each with its own places, hours and seasons (reading, sitting a while, sitting quietly, a nap, stretching, swimming, skating, snowshoeing, a wash, birds, sketching, stars, the garden). Mark's 24 vignettes fill the screen with one moving touch while the clock runs on; Esc stops, Enter skips. Longer isn't better past a point.
- **Books:** eighteen invented books, read a chapter an hour; skill books help once, cookbooks teach. **Lending** to townsfolk, whose tastes slip out in talk. **The little free library box** for campgrounds.
- **Hobbies** found by trying and noticed by the journal; **the evening journal** before bed, with earlier pages to read back; **the slow day**, always warned, never two in a row; **cooking with time**, and six new dishes from cookbooks and townsfolk; **the handbook** in the journal; job **completion lines**.
- 230 new draft lines (`tools/lines_7b.py`) and the content from `tools/gen_7b.py`; `tools/cut_ar33.py` cuts AR33's K3 to K5 and AR34. Tests: `tests/test_pleasures_7b.gd`. F1 has a Phase 7b row (low spell, slow day now, pass time).

### 0.10.2 (1 December 2026): the Dev page

- The tracker has a **Dev page** at `/dev` (http://192.168.50.209:8080/dev), linked from its front page. It shows how the game is coming along: what's happening now and next, the plan phase by phase with each stage's status, how many versions were built each day, the latest build's screenshots, and every version from this history. It checks for changes every minute.
- The plan is in `docs/dev_plan.json`, and the lab updates it with every build. The version list is read from this README.
- No game changes.

### 0.10.1 (1 December 2026): Art Request 34 for Phase 7b

- `docs/art/art_request_34_phase_7b.md`: only what Art Request 33 didn't cover for stage two. M1 is eight more vignettes (birdwatching, sketching, stargazing, gardening, skating, snowshoeing, the nap, the slow day). M2 is three hobby items and six new home-cooked dishes.
- The lab's proposed hobbies are birdwatching, sketching, photography, gardening, stargazing, cooking and reading: all from what the game already does. Whittling, fishing and an instrument are left for later.
- No game changes. 7b is built once the sheets come back.

### 0.10.0 (30 November 2026): Phase 7a, A full life, stage one

Built from `docs/Phase 7 Spec.md` and Mark's `docs/Phase 7 Voice Guide.md` (all suggestions taken), with his Art Request 33 sheets K1 and K2. Details, the impact survey and what to test: `docs/status/phase_7a_status.md`.

- **Two ways to play,** chosen on the sign-in sheet with the usual day off and a favourite season: A full life (the default) or Just the job (today's game, plus a "well fed" meal buff). Switching takes effect next week. Old saves play Just the job.
- **Body, Mind and Heart** over a rolling week, worked out on waking and at one o'clock; **the face** beside the clock (Mark's five); **How I'm doing** on Mark's notebook spread (H, the face, or the new eighth menu patch). No numbers anywhere.
- **Sleep and meals:** bedtime, length and where; meals told apart from snacks; the **packed lunch** (a sandwich and an apple). Collapse counts as a poor night, rescue unchanged.
- **The week:** the weekly page from week two (Mark's seasonal pictures, a quote, the week looked back on, the day off to choose, something to carry). **The day off:** the clipboard stamped, no jobs, the park beyond home closed to the ranger, the CLOSED TODAY sign and no visitors unless staff cover. Festival weeks offer the festival day or the day after.
- **Bright and stormy sides:** Body's energy cap, Mind's work speed and fresh focus, Heart's gift tips.
- 276 draft lines and 30 quotes (`tools/gen_7a_lines.py`); `tools/sample_lines.py` makes the 30-line sample sheet; `tools/cut_ar33.py` cuts AR33. Tests: `tests/test_full_life_7a.gd`, and `python tools/run_tests.py --mode full` runs the whole suite in A full life.
- **Fix (tests):** every test game stayed in memory (about 24 MB each, held by its own signal links), and the full run had begun to crash near the end. The runner now lets each file's games go (`GameSession.release_all`); `tests/support/probe_memory.gd` measures it.

### 0.9.18 (30 November 2026): the Phase 7 spec and Art Request 33

- `docs/Phase 7 Spec.md`: Mark's spec for Phase 7, A full life (Body, Mind and Heart, the day off, the weekly page, quiet activities, books, the journal, kindness both ways). It comes before Year one polish, which becomes Phase 8. Its spoiler addendum is in `docs/spoilers/` (not in git).
- `docs/art/art_request_33_phase_7.md`: the art for it, in five sheets: K1 the face and the check-in page, K2 the weekly page pictures, K3 sixteen vignettes, K4 the handbook and the journal, K5 things to hold, give and find. Only what the game doesn't have already.
- No game changes. Building starts with the spec's step zero: the impact survey and the voice guide, for Mark to approve.

### 0.9.17 (30 November 2026): all of Phase 6c, the year

Built in one go from `docs/Phase 6c Spec.md` (all eight answers approved) and Mark's Art Request 32 sheets, with his AR28 G8 sheet. The spec's seven builds (0.9.17 to 0.9.23) came together as this one; it is the 6c play test build.

- **The three mysteries,** each with a page in the Log's new Mysteries tab, its clues as they're found, and a done stamp:
  - The last ranger: nine journal pages, glinting in the four shelters and at five places on the far bank. Eight open Nose Island's steps down to a landing.
  - The lighthouse keeper: the radio's second station, the Teeth's tune and Right Eye's logbook (now a page more each week of winter). Then a signal lamp by Static Tower, made at a workbench, to answer the light.
  - The wandering signs: from summer, with six signs up, one turns overnight each week. X turns it back and finds a clue. Then ask the badgers, then the right creature. An elf stamp keeps a sign put.
- **Cabins and towers as homes:** the Old Cabin, Static Tower, the Hollow Giant and Hemlock Tower are furnished like the station, each keeping its own furniture. The second home is where you slept most in 14 nights (the Log says which). The something magical arrives once a certain site is settled.
- **Park status:** a ribbon on the Log's front page, five steps. Each brings the Chief's letter, a quarter more visitors and something in Humdrum: a postcard rack, a Saturday stall that pays better for forage, the Fairweather B&B with Ottoline (no hearts in year one), and the park bus at the gate twice a day.
- **The yearly review:** on winter 28's evening, at the station, the Chief's letter with five stamps from "A start" to "Outstanding". It comes every winter and keeps each stamp's best. A framed postcard for each stamp at Fine work or better.
- **Twelve badges** for the far bank and the year, with Mark's G8 pictures. Canoe, cart and Nose Island badges are given to older saves.
- **The hidden things** (in the spoiler notes) and Bigfoot's glimpse in deep winter.
- **Fix:** 0.9.15's "leave the square?" at a festival never took its answer, and X stopped working after it. Any question the game waits on now gets its answer.
- **New tools:** `tools/gen_6c.py` and `tools/gen_6c_text.py` write 6c's rows (both retired in 0.11.6: never run); `tools/cut_ar32.py` cuts G8 and AR32. F1 has a Phase 6c row (pages, a wandering sign, the review, status, settle a creature, midsummer, Bigfoot, the midwinter shadow).

### 0.9.16 (30 November 2026): the Phase 6c spec and Art Request 32

- `docs/Phase 6c Spec.md`: the year. The three mysteries, cabins and towers as homes, park status and Humdrum's four additions, the yearly review, the twelve badges, the hidden things and Bigfoot's glimpse. Builds 0.9.17 to 0.9.23; Phase 6 ends at 0.10.0. Eight questions with suggested answers.
- `docs/art/art_request_32_phase_6c.md`: only what AR28 didn't cover, in four sheets (J1 mysteries, J2 home pieces, J3 Humdrum grows, J4 small odd things).

### 0.9.15 (29 November 2026): tracker fixes #72 to #80 from the 0.9.8 play test

- #77: every site with no building (the landing, the logging camp, the far bank's sites) maps, and is declared open, with X at its spot or by its landmark. X there now comes before the far bank's stalls, doors and creatures, which took the press.
- #79: Lantern Night starts on spring 20 at 7 pm in the square (checked in a test). A step out of the square ended it at once and jumped the clock to 11 pm; now it asks first.
- #80: the broken cart, and any other spot a job's next step wants fixed, has the gold arrow over it.
- #78: litter never lands within a few tiles of a door; old litter by doors is cleared on load.
- #74: firewood or wood that won't fit in a full backpack lands in a pile at your feet.
- #72: the calendar says what's on the day under the mouse, festivals with their hours.
- #73: by day, windows show the weather: grey, rain, snow or fog in the glass.
- #75: the title screen's buttons hang higher, just under the sign.
- #76: no pencil: mapping needs only the map and compass, and old saves drop it.

### 0.9.14 (29 November 2026): Phase 6b, wave 4: the islands on the ice, and the 6b play test build

Built to `docs/Phase 6b Spec.md`, section 5. Wave 4's jobs reach the clipboard from the 1st of winter. All fifteen far-bank sites are now in.

- **Right Eye Island:** a small lighthouse whose light turns every night (Mark's four beam frames; his first frame with the beam taken out for day). The door is unlocked: X reads the keeper's logbook, which settles the site, and the logbook goes in the pack. Once open, ice walks to the lighthouse earn in winter.
- **Nose Island:** the cave mouth and its old steps. For now they "go down further than your lantern reaches". The way down comes in 6c.
- **Both are reached over the ice** (from winter 7) or by canoe. Their signs can stand anywhere near them.
- `tools/gen_6b.py 4` now writes every wave (retired in 0.11.6: never run). Tests cover each site opening, wave timing, and each creature, shelter and small thing.

### 0.9.13 (29 November 2026): Phase 6b, wave 3: autumn and the stranger sites

Built to `docs/Phase 6b Spec.md`, section 4. Wave 3's jobs reach the clipboard from the 1st of autumn.

- **The Sprite Market:** an empty fairy ring by day. At night the caps glow and three stalls open.
  - The sprites' job: visit at night, bring three odd things, an hour near them on three nights, two paw hearts.
  - Once they're settled, each stall trades one odd thing a night (a button, an odd sock, a bottle cap, a lost mitten) for one of six sprite goods, which change with the moon.
- **Raccoon Camp:** tents, the misspelled RACOON TOWN sign, the raccoons and their mayor at dusk and night.
  - Their job: meet the mayor, an hour near them twice, then choose one of three deals: a leftovers bin, a bottle-cap toll, or calling it Racoon Town.
  - Keep the deal two weeks running.
  - Like the badgers, they get no stamp.
- **The Elf Post Office:**
  - The elves' job: find the doors at dusk, leave a letter, an hour near them three times, mend the smallest hinge (1 nail), then promise to keep their secret.
  - Then every open shelter gets an elf mailbox. Post up to three things to another shelter and they're in its chest by morning.
- **The Ring of Nine:**
  - The four turning days are the 14th of each season.
  - At dawn on one of them, at the ring, the tall stone's shadow points somewhere. X there to find what it points to.
  - Dawn tours run on those days.
- **The Teeth:**
  - Seven standing stones on the lake's south shore, glowing on aurora nights.
  - Touch the stones in the order they light, half the tune a night. The wrong stone starts that half again.
  - The whole tune settles the site. Aurora viewings earn.

### 0.9.12 (29 November 2026): screenshots on the tracker, and F9 reports

- The tracker takes screenshots: paste (Ctrl+V), drop or pick them when adding or editing an item. They show as thumbnails; click one to see it full size.
- F9 in the game (debug builds) opens a small report box, drawn like the area signs. Type what happened, Enter, optional notes, Enter: it goes onto the tracker as a new item with the screen as it was, when and where it happened, and a copy of the save, so the lab can load the exact spot. Escape cancels. If the tracker can't be reached, the report is kept in the game's user folder under `reports`.

### 0.9.11 (29 November 2026): Phase 6b, wave 2: summer on the far bank

Built to `docs/Phase 6b Spec.md`, section 3. Wave 2's jobs reach the clipboard from the 1st of summer.

- **Birch Point:** raise the old swim raft (planks and rope). Umbrellas go up in summer, and a skating sign once the lake freezes. Day visitors come in summer and winter.
- **Jawbone Campground:** mend the bathroom. The park's biggest campground (closed in winter) earns camping permits.
- **Hemlock Tower:** a second fire tower with a stone base, a bunk and the lake's radio. X at the radio gives the lake's forecast: when it freezes, when the ice is safe, the melt, wind on the lake.
- **Left Eye Island and the bears:**
  - Odd days are the bears' and even days the visitors'.
  - The bears' job: watch at two different hours, an hour near them on three dawns, work out what they want (X at the spring), then put up the timetable (2 planks).
  - In winter they sleep in their den, and a soak in the spring warms the ranger right through.
  - It's reached by canoe or over the ice: an island's reach step is done once it's found, and its sign can stand anywhere near it.
- **Upfalls** (on the river above the bridge): after dark, X at the falls lifts you to the ledge, and X again floats you down. The first time, the ledge's view maps the river to the north, and there's a heron feather in the nest.
- **Wisp Fen and the wisps:** the wisps' job ends with a wisp lantern on each of the three fen pools. Wisp lanterns are made anywhere: a pane of glass and a pine-resin candle make three.
- **Lost visitors:** now and then in summer and autumn, at dusk, a visitor on the far bank wanders off and sits on a log. Find them for a tip. Once the wisps are settled, they lead them back at night.
- The islands are cleared round their spots, and the guide has sheets for the new creatures.

### 0.9.10 (29 November 2026): Phase 6b, wave 1: the Hollow Giant and the Beaver Ponds

Built to `docs/Phase 6b Spec.md` (all eight suggested answers approved), with Mark's AR28 sheets G4 to G7 and his Art Request 31 sheets, all cut by `tools/cut_ar31.py`. 6b comes one build per wave: 0.9.10 to 0.9.13.

- **The far bank's sites are placed.** `tools/ring_three.py` clears a spot for each of the fifteen, builds the Hollow Giant and Hemlock Tower into the land, and lays the Teeth's arc. `tools/gen_6b.py` writes each wave's sites, opening jobs, spots, creatures and text from one description (retired in 0.11.6: never run).
- **Waves.** A wave's opening jobs reach the clipboard from its season once the bridge is mended. Finding a site earlier always puts its job up.
- **The Hollow Giant** (north woods): mend the round door and the window, sweep it out, and it's a shelter. It has a round room with a bed, a stove and a pantry chest.
- **The Beaver Ponds**: two ponds, the dam and two lodges, and beavers by day (new in the guide). Building the boardwalk is the repair step. Once open, it earns wildlife tours from spring to autumn.
- **Open far-bank sites earn each morning** ("The far bank earned..."), through the park's own income lines.
- **The new pieces at old sites**, each a small job:
  - Kettle Pond's fishing dock earns fishing permits.
  - The Scenic Outlook's coin telescope earns a coin a look. X at it marks a far site you haven't found on the map.
  - The Old Cabin's woodshed and tent pads bring a few campers.
  - Static Tower's tuning dial picks up a second, very quiet station.
  - Gord's Meadow loop trail is only offered if Gord's stamp is hint or public.
- **New module:** `scripts/game/far_sites.gd` (the far bank's rules), drawn by `scripts/world/far_view.gd`.
- **Debug (F1):** go to or open any far site; set dawn, day, dusk or night; make a visitor lost; jump to a turning day.
- **Tests:** `tests/test_far_sites_6b.gd`. `tools/check_data.py` now accepts recipes learned from cards and from the garden (it had been flagging them since 0.9.6).

### 0.9.9 (29 November 2026): the Phase 6b spec and Art Request 31

No game changes. `docs/Phase 6b Spec.md` fills in the middle of Phase 6: the fifteen far-bank sites still to build, in four waves (0.9.10 to 0.9.17), the five new creatures, the new pieces at old sites, and eight questions with suggested answers. `docs/art/art_request_31_phase_6b.md` asks Mark only for what AR28 didn't cover: the Hollow Giant's and Hemlock Tower's insides, a few site pieces, the sprites' goods and two kinds of visitor.

### 0.9.8 (28 November 2026): tracker fixes from the 0.9.7 play test

Mark's tracker items #66 to #71.

- **#66, the station's inside doorway:** now a gap four tiles tall, as in the Stardew picture, so walking between the halves is easy. Nothing can be placed in it.
- **#67, animals:** the binoculars and the camera always logged animals, but nothing said so. Now the first time each day an animal not yet in the field guide is close by, a line says how to log it, and where the binoculars are if they're still in the station chest.
- **#68, the logging camp:** it has no door or post, so there was nowhere to declare it open. X at its spot now maps it, then declares it open once it's ready. The river landing works the same way.
- **#69, the sawmill and the bridge:**
  - The bridge's mend spot was in the middle of the river, out of hammer reach. It's on the near bank now.
  - A repair now says what it takes and what you're short. When it's done it says what it used.
  - The hint names the materials too.
- **#70, the square's corners:** the flower beds drew a grass rim on the cobbles. They're now wooden planters standing on the cobbles.
- **#71, the parcel:** favors from the board had their person filled in for their steps but not their rewards, so finishing one stopped with an error and nothing was paid. Fixed for every board favor.

### 0.9.7 (28 November 2026): park patrons and oddballs

Built to `docs/Improvements Spec.md`, section 2, with Mark's Art Request 30 patrons and oddballs.

- **Whole patrons:** visitors are now Mark's 18 patrons, not people put together from parts. Each kind of party draws from its own people:
  - **Day hikers:** a backpacker, an older couple with poles, a runner, a birdwatcher, a photographer, and a hiker in an all-terrain wheelchair.
  - **Families:** a mum, and a dad with a baby carrier, with kids in rain boots or with a butterfly net.
  - **Campers:** a folding chair or a guitar.
  - **Anglers** in waders.
  - **Tour groups:** a guide with her flag.
  - **Scouts and summer camp:** their leader with a clipboard.
  - Parts-built people still fill in where a pool runs out.
- **Oddballs:** at most once a week, one of Mark's eight oddballs wanders in alone, by day: the banana suit, the knight, the ball gown, the dinosaur, the wizard, the beekeeper, the lost man in a tuxedo, and the mime.
  - Walk within 8 tiles of one and it's seen ("Well. That's the wizard. Nobody in town will believe this.").
  - Each leaves one card in the suggestion box.
  - They're strange, but not magic.
- **"Seen in the park":** a new section on the Log's badges page, with a polaroid for each oddball seen. Seeing all eight earns **Nothing Surprises Me Anymore**.
- **Tests:** `tests/test_patrons_097.gd` has 2 new tests. One badger test now counts only the gate's badgers, as it says: changed visitor luck had let a second badger turn up at the outlook.

### 0.9.6 (28 November 2026): the grocery, the wood shop's move, the packs and the big campground

This is 0.9.5 and 0.9.6 together: the grocery's recipe cards and the Outfitters' packs share the same new shop code. It's built to `docs/Improvements Spec.md`, sections 4 to 7, with Mark's Art Request 30 pictures.

- **Dot's grocery:** Ferreira's Grocery stands in the wood shop's old spot at the east end of Main Street. It's open 8 a.m. to 6 p.m. and closed Mondays, with fridges, a produce stand and Dot's counter inside.
  - **Dot Ferreira** is a new townsperson, cheerful and nosy, with everything the others have:
    - 20 everyday lines and one for each festival
    - her own walks, gift tastes and a birthday (autumn 3)
    - two favors (berries for her pies, and restocking the shelves)
    - four heart events
  - **What it sells:** eight ingredients (flour, eggs, milk, butter, sugar, oats, cheese and honey), all the seeds in their seasons, and **recipe cards** at $25 each. A card is learned the moment it's bought and isn't sold again.
  - **Six new dishes**, cooked at a fire, the woodstove or the range: pancakes, oat porridge, bannock, wild omelette, berry pie and mushroom toast.
  - Dot also buys forage and crops.
- **The Outfitters** no longer sells seeds, but keeps the watering can, the clothes and the gear.
- **The wood shop** moved down to the town hall's street, onto the lot east of the town hall. It's the same Gus and the same orders. The town was re-baked.
- **The packs:** the Outfitters sells the **pack frame** for $400 (27 slots, the same as the made one) and, once you have a frame, the **expedition pack** for $1,500 (36 slots). Both are worn rather than carried, and are saved.
- **The Gate Meadow Campground:** on the 1st of summer, every year until it's built, the Chief offers it in a letter. It's a 12 × 6 pad on the open meadow at the north of the gate area, by the trail north.
  - $2,500 and 15 hammer actions.
  - Campers are three times as likely to choose it, and stay 2 to 5 nights.
  - A new **summer camp** comes in summer only: 8 to 10 kids and a counsellor for six nights, paying $300 for the week.
  - It's closed in winter, with Mark's snowed-in picture.
- **Mark's campground scene** was a full picture with sky, so its arch, tents, fire ring and benches are cut out and laid on the pad. The green pump went with the grass and is left out.
- **Tests:** `tests/test_town_095.gd` and `tests/test_packs_camp_096.gd` have 6 new tests.

### 0.9.4 (28 November 2026): the ranger's name, and the park's named areas

Built to `docs/Improvements Spec.md`, section 1, with Mark's Art Request 30 pictures. All suggested answers were approved.

- **The sign-in sheet:** after New Game (and the playtest start), you sign the park's sheet with the ranger's name, up to 16 letters. Enter goes on once there's a name, and Esc goes back to the title. The name is saved and can't be changed. A save from before has no name and reads as before.
- **Where the name shows:**
  - The Chief's weekly report and his notes ("WEEKLY REPORT for Ranger Robin").
  - A few townsfolk lines, and four new lines that friends say once the hearts are up.
  - The Pack sheet ("Ranger Robin, Dusk River Park").
- **Named areas:** the park's three big areas are named, with their borders the rings' own:
  - **Lantern Meadows:** the entrance.
  - **The Hollowpine Woods:** the huge first forest, out to the Dusk River.
  - **Skull Lake Country:** the far bank.
- **The banner:** walking into an area shows its name on Mark's hanging trail sign for a few seconds, at most once an hour for each area. It never shows over a menu.
- **The map:** each area has Mark's emblem, with its name underneath.
- **Fix:** the job's bin in the station moved off the living half's rug.
- **Code:** `scripts/ui/sign_in_sheet.gd` and `scripts/world/areas.gd` are new. Any text can now use `{ranger}` and `{ranger_title}`. `tests/test_names_094.gd` has 3 new tests.

### 0.9.3 (28 November 2026): the split station

Built to `docs/Split Station Spec.md`, with Mark's Art Request 29 sheet. All six suggested answers were approved.

- **One room, two halves:** the station is now 22 × 11 tiles, with an inside wall at x 8 and an open doorway through it.
  - **The living half (left):** the bed, a nightstand whose lamp is lit at night, the table and chairs, the woodstove, and its own chest (12 slots, starting empty).
  - **The station half (right):** the radio, note board, supply closet (the old supply shelf, renamed) and employee board along the back wall, then the desk, the workbench and the station chest, a green park footlocker that holds the starting tools.
- **Two doors:** outside, the living wing on the station's left has its own door, and each door leads into its own half. The front door hasn't moved, so the yard trail and mailbox stay put.
- **Station upgrades:**
  - The kitchen's range takes the woodstove's place, and the pantry stands by the inside wall.
  - The second room is now **a bigger office**: the station half grows 8 tiles to the right, with a window, a bookcase and the reading chair. Outside, the building is 4 tiles wider.
- **The kiosk and the suggestion box** moved east of the station, past the mailbox and the bigger office.
- **Decorating:** nothing can go in the inside wall or its doorway, and both doors must stay reachable.
- **Old saves:** the station's own pieces go to their new places, and placed furniture keeps its spot if it fits; anything else moves to the nearest clear spot. A note says the station's been rearranged.
- **The jobs' small things** in the station (papers, shelf, boots, bin) moved to fit.
- **Art:** `tools/cut_ar30.py` cuts Mark's AR29 sheet and all three AR30 sheets. The AR30 pictures are used from 0.9.4 on. `tests/test_split_station_093.gd` has 6 new tests.

### 0.9.2 (28 November 2026): the improvements spec and Art Request 30

No change to the game. All the split station's suggested answers were approved, and Mark's split station sheet is saved as `art/raw/raw_ar29_split_station.png`.

- **`docs/Improvements Spec.md`:**
  - The ranger's name, and names for the park's three areas, with banners and map lettering.
  - Whole-person art for park patrons, plus oddballs and their Log page.
  - The kiosk moved east of the station.
  - A big summer campground north of the station.
  - A grocery run by Dot Ferreira, with ingredients and six recipes.
  - The wood shop moved to the town hall's street.
  - The pack frame and an expedition pack (36 slots) at the Outfitters.
- **`docs/art/art_request_30_improvements.md`:** five sheets.
- **Building:** all of it, the split station first, starts once Mark's sheets arrive.

### 0.9.1 (28 November 2026): the split station spec and Art Request 29

No change to the game. A small plan, written before play testing 5b and 6a starts.

- **`docs/Split Station Spec.md`:** the station gets a living half on its left (bed, nightstand, table and chair, woodstove, a chest) with its own door, and a doorway through the wall to the station half (radio, note board, supply closet, employee board, desk, workbench, a second chest). Still one room on one screen. The kitchen and second-room upgrades are reworked to fit. Six questions, each with a suggested answer.
- **`docs/art/art_request_29_split_station.md`:** one sheet: the station outside with its wing, the nightstand, the supply closet, a park footlocker, and the inside wall.
- **`docs/art/split_station_mock.png`:** a rough view from the game's own art, drawn by `tools/mock_split_station.py`.

### 0.9.0 (27 November 2026): Phase 6a, the far bank

The first part of Phase 6 (`docs/Phase 6 Spec.md`, sections 1 to 3), with Mark's Art Request 28 sheets G1 to G3 cut by `tools/cut_ar28.py`. Mark plays 5b and 6a together.

- **The far bank:** a third ring of the forest, baked by `tools/ring_three.py`. East of the Dusk River and the mire, out to about 1,460 tiles from the gate. The river runs on into **Skull Lake**, skull-shaped, with Left Eye, Right Eye and Nose islands; a creek drains its jaw south. Hemlock in the north woods, birches along the shore, a bald hill for the Ring of Nine later.
- **Troll Badger Bridge:** a new job, Mend the bridge (12 planks, 6 nails), after Find the bridge. Mended, it's the only way across. The toll box on the far end takes a snack a day for the badgers below (a little friendship); cross without paying and one clears its throat.
- **Seasons change the land:** the spring melt floods the fords for a week (from the second year); summer's low water opens a ford on the river; Skull Lake freezes from the 7th of winter, so the islands can be walked to; the river's ice crossing from the 14th; the high trails (the tower steps, the far bank's hill) snow in all winter, with "trail closed" signs.
- **Dusk River Landing:** find, map, mend the boathouse, join, sign, open. Then **build the canoe** (6 planks, 2 rope). X by it to paddle, X to step ashore. Fast downstream, slow upstream, no upstream at all in the melt, put away for winter.
- **The Old Logging Camp:** east of Static Tower on the old road. Mend the sawmill, take the old planks, then **fix the cart** (a repair kit, 2 rope). It drives only on cart trail, three times walking speed: the old logging road to start with, and any trail widened with the shovel.
- **F1:** mend the bridge, canoe at the landing, cart at the camp, spring melt, summer low water, lake frozen.
- `tests/test_far_bank_6a.gd`; screenshots `tests/support/screenshots_6a.gd` in `docs/status/0900_shots/`.

### 0.8.8 (27 November 2026): the Phase 6 spec and Art Request 28

No change to the game. The plan for the whole forest, written ahead of Phase 5's sign-off at the designer's request.

- **`docs/Phase 6 Spec.md`:** the far bank of the Dusk River and Skull Lake; seasons that change the land; the canoe and the cart; **eighteen new sites** (nine ordinary, nine magical or mysterious, among them a stone circle, the Ring of Nine, and Wisp Fen) in four seasonal waves, plus new pieces at five old sites; five new creatures; the three mysteries; cabins and towers as homes; the yearly review and park status; twelve badges. Nine questions, each with a suggested answer. Builds from 0.9.0 once Phase 5 is signed off.
- **`docs/art/art_request_28_phase_6.md`:** eight sheets, in build order.

### 0.8.7 (27 November 2026): Mark's Samhain costumes and sweets

- **Costumes:** Mark's ghost, witch and skeleton sheets replace the stand-ins. They're cut a little wider than a person (20 x 32 frames) and centred, so the cape and sheet can flare. Teo and Marge are skeletons now.
- **Sweets:** Mark's handful of wrapped sweets is the backpack icon.
- The male cardinal stays on its own for now.

### 0.8.6 (27 November 2026): a new festival year, and birds

Mark's Art Request 27 sheets, cut by `tools/cut_ar27.py`.

- **The festival year:**
  - **Spring 20: Lantern Night**, moved from summer, with jars of pussy willow.
  - **Summer 14: Midsummer**, new. Mark's wicker moose (a moose-headed giant) stands in the square; tuck something into it for luck and it burns, then Agnes tells her yearly story. Everyone, the ranger too, wears a flower crown. The prize is a little wicker moose.
  - **Autumn 28: Samhain**, new. Carve a pumpkin with one of five faces; a pumpkin you grew yourself wins Best Pumpkin (the rosette and 100g), and you keep your jack-o'-lantern either way. Bob for apples, and take sweets from the three bowls. The town is in costume.
  - **Winter 18: the Big Foot Supper**, moved from autumn, in the snow with braziers and lit spruces.
  - The Thaw Fair and the Long Night are retired. New lines for every townsperson at Midsummer and Samhain.
- **Birds:** crows, barred owls, blue jays and cardinals, with a starry crow and a three-eyed owl now and then among their cousins (their stars and eyes glow). Birds fly over anything when they move, and one that flies off sometimes leaves a feather to pick up. The field guide has a Birds tab.
- **Stand-ins:** the costume sheets weren't on the sheets, so ghosts and witch hats are made from each person's own picture for now; skeletons wait for Mark's sheet.
- `tests/test_birds_and_festivals_086.gd`; screenshots `tests/support/screenshots_086.gd`.

### 0.8.5 (27 November 2026): Art Request 27, new festivals and birds

No change to the game. The pictures for two changes, coded once the art is back.

- **`docs/art/art_request_27_festivals_and_birds.md`:** a new festival year (Lantern Night in spring, Midsummer with the wicker moose in summer, Samhain in autumn, the Big Foot Supper in winter) and six birds: the crow, owl, blue jay and cardinal, the magic crow and the magic owl, with sketches, a Birds tab and feathers.

### 0.8.4 (26 November 2026): Phase 5b, Gord and the night

The second half of Phase 5 (`docs/Phase 5b Spec.md`), built in one go on Mark's answers (all seven suggested answers approved), with his Art Request 25 Part B and Art Request 26 pictures.

- **Creatures** (`scripts/living/creatures.gd`, `data/content/creatures.json`):
  - The troll badgers, the jackalopes, the magic deer and Gord each have five paw hearts.
  - Hold a food and press X by one to give it: loved, liked, eaten politely or sniffed at. Once a day each; what each thinks is learned and shown in the guide.
  - An hour near one at its hour, without startling it, counts once a day. Friendship never goes down.
  - At one paw heart it lets you walk slowly right up to it; the last step of its job wants two.
- **Creature jobs**, a sixth job type in violet (`data/content/creature_jobs.json`): steps in order, each with its map circle.
  - **The troll badgers:** after a place's third bit of mischief, watch them, sit with them, agree terms at their stone, and leave the offering the right way. No more mischief there; the deal can be renegotiated as the park grows.
  - **The jackalopes:** in spring they dig into the campground. Find what they love, lay a trail to a meadow of their own over five evenings, wait for them at dusk, fill the old burrows.
  - **The magic deer:** from the first autumn it comes to the yard at night. Its clues lead to something it misses.
  - **Gord:** a moose with a wristwatch in the meadow by the tower road. On a full moon he's a man who'd like a coffee. Three full moons: meet him, bring the coat and practise, then walk him to the Percolator, which Wren keeps open late.
- **Secret, hint or public:** chosen with Mark's stamps when a creature is settled, changed at the station's note board one step a season. Hint brings cryptid hunters; public brings more visitors and a shyer creature; secret creatures leave gifts. The Chief writes. The Log has a Creatures page.
- **The moon:** full on the 7th and 21st of every season, on the calendar and beside the clock at night, a big moon in the sky. Cousins are out twice as often.
- **Calendar events** show once heard of (from Esme, a chat, or the guide).
- **Aurora nights:** two or three a year, one in winter, never forecast. Esme's Sky card the day before is the only hint. The sky fills with green and violet ribbons and every strange cousin is out.
- **The second pet:** from the first winter the other animal waits on a cabin step. Both live at the station; X at the one at home swaps which comes along.
- **Badges:** the guide's and the creatures' ten, in the Log.
- **Debug (F1):** next full moon, aurora tonight, set paw hearts, next creature step, second pet, hear all events.
- **Art:** `tools/cut_ar25b_26.py` cuts Mark's Part B and Art Request 26 sheets.
- Tests: `tests/test_phase5b.gd`. Screenshots: `docs/status/0804_shots/` (`tests/support/screenshots_5b.gd`).

### 0.8.3 (26 November 2026): the Phase 5b spec and Art Request 26

No change to the game. The plan for the second half of Phase 5.

- **`docs/Phase 5b Spec.md`:** creature friendship with paw hearts, the creature job type and its step kinds, the troll badgers' deal, the jackalopes coaxed, the magic deer's wish, the secret, hint or public choice, two full moons a season, calendar events, Gord's three full moons, aurora nights, the second pet and the last badges. It ends with seven questions, each with a suggested answer, and the build order (0.8.4 to 0.8.13).
- **`docs/art/art_request_26_phase_5b.md`:** the few pictures 5b needs beyond Art Request 25 Part B, in three sheets.

### 0.8.2 (26 November 2026): the pet waits for summer, and out of the doorway

- **The pet comes in summer.** The Chief's letter offering a dog or a cat now comes from the first summer (`pet.offer_from_season`), not on the first morning (`Pet.offer_due`).
- **Out of the doorway.** The pet's bed and water bowl were right by the station door, so X patted the pet and never went in. They're now round the east side of the station, past the mailbox (`pet.home_from_mailbox`, `pet.bowl_from_mailbox`). And X at any door always goes in, even with the pet along and sitting by it.
- Tests: `tests/test_phase5a.gd` (the pet comes in summer; the pet never keeps you out).

### 0.8.1 (26 November 2026): mapping at a better pace

Surveying was far too slow: at one or two surveys a day the forest would take well over a year to map. Tuned so one or two surveys a day map about 95% of the forest by late summer or early fall (`data/tuning/tuning.json`, `map`).

- **Bigger, quicker surveys.** A survey reaches 50 tiles (was 12) and takes 20 minutes (was 30). Surveying 2 makes it 10 minutes (was 20); Surveying 3 adds 10 tiles (was 2), so 60, and the Cartographer half again, 90.
- **Further views.** The scenic outlook reaches 90 tiles (was 40) and the fire tower 160 (was 90). The ranger station starts with 40 tiles mapped (was 20), and mapping a site maps twice the ground round it.
- **Lookouts.** A survey at the broken bridge or on the Kettle Pond beach reaches 60 tiles (`map.lookouts`, `GameSession.on_lookout`).
- **Walking a trail maps it.** On a trail the ground 4 tiles either side is mapped as you go, unless the weather hides the marker. Off the trail you still leave only the trace, so you can still get lost.
- Tests: `tests/test_map.gd` (the trail strip, a lookout), the survey and perk tests follow the new numbers. A best-case check: with every trail walked and the views taken, 75 well-placed surveys map about 95%.

### 0.8.0 (26 November 2026): Phase 5a, out in the woods

The first half of Phase 5 (`docs/Phase 5 Spec.md`), with Mark's Art Request 25 pictures (Part A).

- **Animals** (`scripts/living/wildlife.gd`, `data/content/animals.json`):
  - Rabbits, red squirrels, hedgehogs, raccoons, badgers, deer, moose and black bears.
  - Each kind has its ground, its hours (dawn, day, dusk, night), its seasons and how many at once. Each morning picks a few home places for each kind.
  - They wander, eat and rest. Come closer than a kind's shy distance and one moves off and is gone for a while. A bear doesn't; it looks at you.
  - **Shift** walks slowly: half speed, and animals let you twice as near.
- **Strange cousins:**
  - Now and then a jackalope is among the rabbits at dusk, or a magic deer among the deer, its antlers glowing after dark.
  - The park's troll badgers count for the guide when seen.
- **Binoculars and camera:**
  - The last ranger's binoculars wait in the station's chest. Looking through them shows the view twice as far, through Mark's two lenses, and sketches any animal you rest on for a moment.
  - The camera is sold at the outfitters. It photographs the nearest animal in front of you. An animal eating or resting makes a good photo, with a gold star.
  - With no animal in the frame, a photo of a site at dawn, dusk, at night, or in fog, rain or snow fills the guide's third page.
- **The field guide** (G, and on the Tab ring; `scripts/ui/guide_screen.gd`):
  - A sheet with three pages: Animals, Strange cousins, and Places and nights.
  - Entries go from silhouette to sketch to photo. Chips show when and where each is out. An unknown cousin's chips are its hint.
  - Every five entries the Chief writes, with a little money.
- **Lore**, the fifth skill:
  - It grows by sketching, photographing and petting.
  - Perks: animals let you a quarter nearer; the guide says where each lives today; cousins are out more often.
  - Specialties at level 5: Naturalist and Whisperer.
- **Night:**
  - Moonflowers open on meadows after dark, one pick a night each.
  - For each site open, a short path of glowing stones leads to glowing moss with a glowcap in it, every few nights.
  - Fireflies drift over water on summer nights.
- **A pet** (`scripts/living/pet.gd`):
  - The Chief's letter offers a dog (Biscuit) or a cat (Soot). Saves from before get the letter too.
  - The pet waits by the station door, beside its water bowl. X pets it once a day, then tells it to come along or stay. Treats from the outfitters help.
  - The dog barks near hidden finds and says which way a lost party went.
  - The cat makes animals trusting (shy distances halved), lets the lantern reach further at night, and stares at a strange cousin nearby.
- **Art:** `tools/cut_ar25.py` cuts Mark's sheets. Every animal gets one scale for all its frames. The binocular lenses are cleared, and the sketches keep their pencil lines.
- Tests: `tests/test_phase5a.gd`. Screenshots: `docs/status/080_shots/` (`tests/support/screenshots_080.gd`).

### 0.7.20 (25 November 2026): Mark's tracker, #46 to #65

Fixes for everything Mark logged on 0.7.19.

- **Jobs and signs:**
  - The ford sign job no longer gives a second blank sign (#47); it pays 25 instead.
  - Putting down a sign, cairn or park thing now says whether it counts for a job, is too far (and by how much), or points to the wrong place (#61).
  - The pinned job's map flag has a circle showing how close is close enough for put-down steps (#55).
  - "Ready for crowds" names the busiest place and keeps it, so the cans have a place to go (#62).
  - The sign question says where you are, and each place says which way it lies (#54). Signs to places in the west now point west.
  - Stock delivered for a job is used up when the job is done, so it can't be taken back out (#59).
- **Tools:**
  - X at a spot that wants a tool (the old bench at the outlook) uses the tool from the pack, or says which tool it wants (#48).
  - The hammer takes down a sign or cairn in reach, not only the one straight ahead (#56).
- **Favours and friends:**
  - Handing something to someone with a matching favour on the board takes the favour on, instead of giving it away as a gift (#60).
  - Handing over counts as talking for the day, and the Town sheet shows how far it is to the next heart (#63).
  - Someone who just had a lost thing found doesn't lose another for a season (#65).
- **The cabin and the station:**
  - The cabin chest opens while guests have the cabin, so it can be stocked (#57).
  - The station has a small wood stove, so preserves can be made before the kitchen (#64).
- **Menus:**
  - Cards are chosen by a click, not by passing the mouse over them (#49).
  - Long notes come a page at a time (X for more). The last ranger's notes can be read again on the Log's letters page (#50).
  - The catalog is a sheet like the shops, with what's on order stacked beside the goods (#51).
  - Worn things show their warmth beside their names, not as a chip floating on the wall (#52).
  - A sale from the gift shelf says so (#53).
  - Right click splits a stack in two (#58).
- **Phase 5 is specced:** `docs/Phase 5 Spec.md` (creatures and night, in two halves) and its pictures in `docs/art/art_request_25_phase_5.md`.
- **#46 (rain inside):** no rain, fog or weather tint is drawn in any room, the station, cabins or town rooms. It couldn't be made to happen here, so Mark is asked which room it was.

### 0.7.19 (24 November 2026): the Log, the shops, and no more tags

The cozy UI plan's last step. Every menu page is now a sheet on the jobs clipboard, at one size, and nothing floats over the world.

- **The Log** (was the Book, B; `scripts/ui/book_screen.gd`). Picture tabs turn its pages, and Q and E turn them too:
  - **Park:** the day as picture tiles (visitors, parties, arriving, sites open, badgers, staff, the cabin, the sky now), the park's ID card with the wallet and what's been earned, and each facility with its state.
  - **Ledger:** the wallet, the week so far as little stacks of coins, then today, this week and last week, each source a chip in green or red.
  - **Cards and letters:** index cards and envelopes in the list; the chosen one large, on Mark's card or stationery.
  - **Notebook:** sticky notes, each with a doodle for what it's about. The chosen note is shown large. Strange notes are on purple paper. Notes now carry their kind (strange, badger, found, story, heart), saved with them.
  - **Badges:** as before, on the board.
- **Shops** (`scripts/ui/shop_sheet.gd`, `ShopSheet`):
  - Walking into a shop opens its sheet, with Mark's sign on the clip and Buy and Sell tabs.
  - Goods are cards with their price; what's gone for the day wears his "sold out" stamp.
  - The chosen one shows what it does as chips and its price, with stamps to buy, or to eat here and take away at the cafés.
  - Sell lists what the shop would buy from your pack, and what it pays.
  - Talk, the catalog and Gus's station work are stamps that hand on to what they did before.
- **The world has no tags** (`scripts/ui/hud.gd`):
  - The name over what you face, the hover hint and the item-bar hint are now one fixed **action chip** (Mark's) just above the item bar, with the key as a key cap.
  - **New ideas** come as Mark's toast card at the top right instead of the "You can make something new!" talk box, and play goes on.
- **Jobs:**
  - Mark's tree clip.
  - Pin and Show on map are his stamps.
  - The keys along the foot are key caps.
  - Long job names wrap in a smaller hand instead of being cut off.
- **Tab** (and Shift+Tab) flips between the menu's sheets: Pack, Jobs, Map, Town, Make, Log. Each sheet's foot says so.
- Tests: `tests/test_cozy_sheets_0719.gd`. Screenshots: `tests/support/screenshots_0719.gd`, `docs/status/0719_shots/`.

### 0.7.18 (24 November 2026): a tidier gear wall

- The clothes' warmth chip sits beside "Spare pegs" and says "+1 warmth", so it no longer covers the boots' name or runs off the paper.
- The label strip's hint, with nothing pointed at, is one short line: "Point at anything."

### 0.7.17 (24 November 2026): the Pack, Map and Town sheets

The cozy UI plan's second step: three more pages moved onto the jobs clipboard, at its size.

- **Pack** (`scripts/ui/inventory_screen.gd`):
  - The hip belt and the pack are on the left, the gear wall on the right, as before but on the board. When a chest, the shelf or the pantry is open, its slots take the gear wall's place.
  - **The item tag is gone.** A **label strip** (Mark's) along the foot shows whatever you point at, at once: its picture, name, kind, its facts as chips (energy, warmth when eaten or worn, what it sells for), and its line. With nothing pointed at, it shows the park, the day, the wallet and what you've earned (the old ID card's job).
  - Repack, Drop and the bin are Mark's round stamps; Drop and the bin still take a dragged stack.
  - The clothes' warmth is a chip on the gear wall.
- **Map** (`scripts/ui/map_screen.gd`):
  - The map sits in a window on the paper's left, no bigger than the board. It still pans with the walking keys and zooms with the wheel.
  - **Trail travel** is a column of picture cards on the right: each place's map picture, its name, and a boot with the hours. Click one to walk there.
  - The legend is a row of icons under the map instead of a box over it. The compass and "% mapped" sit above.
- **Town** (`scripts/ui/social_screen.gd`), with People and Calendar tabs:
  - **People:** a card for everyone met, with their face and hearts. The chosen one in full: Mark's portrait, the hearts (and a sweetheart's heart), and chips for their birthday, talked today, the week's gifts and where they are now.
  - Tiles for what they **love** and **like**, with "?" for each one not found yet. A sweetheart has a **Just friends** stamp.
  - **Calendar:** the season on the paper, with today, birthdays and the festival.
- **Gifts are remembered.** Giving something teaches the ranger how that person felt about it (`Town.gifts_known`, saved), which fills in the Loves and Likes tiles.
- Every sheet has its clip picture and key caps along the foot.
- Tests: `tests/test_cozy_sheets_0717.gd`. Screenshots: `tests/support/screenshots_0717.gd`, `docs/status/0717_shots/`.

### 0.7.16 (24 November 2026): Mark's Art Request 24, and Wren

Mark's sheets for the cozy UI, and his redrawn Wren and worn coat.

- **Art Request 24**: 107 pieces from eight sheets, in `art/final/`:
  - the picture mount, label strip, picture tabs, round stamps (with their hover and pressed looks), key caps, mouse buttons, chip, toast card and mapped bar;
  - 16 fact icons, 13 verb icons, 4 stations and 6 kinds, and 5 town icons;
  - the logbook's pieces: stat pictures, the ID card, cards, envelopes, stationery, sticky notes, doodles and sky tiles;
  - the six shop signs, "sold out", and a clip for each sheet.
- **How they were cut:** the sheets are large drafts with names written under each piece. `tools/prep_ar24.py` clears the cream background and the grid lines, finds each piece by its row (`tools/ar24_boxes.json`), and `tools/art_cleanup.py` cuts them as usual. The red tile came as a wide bar rather than a square, so the tinted stand-in stays.
- **The Make sheet uses them:**
  - The stamps are Mark's round rubber stamps, with the action's icon in them and the word beside.
  - The chips sit on his chip, and the tabs on his paper tabs.
  - The keys are his key caps, and the big picture sits in his mount.
  - Stations and kinds have their own pictures, food shows Mark's energy and warmth icons, and the hammer clip shows which sheet you're on.
  - The have/need numbers stay on a plain dark badge in the look of his, because his 10 × 6 picture can't stretch round "12/3" and stay readable.
- **Wren's portraits**, redrawn to match her sprite (dark skin, black curly hair), are in the talk box at last.
- **Marge's coat, worn**, is Mark's own layer now (`art/raw/raw_ar23_marge_coat_layer.png`), in place of the recoloured wool coat.

### 0.7.15 (24 November 2026): the Make sheet

The first step of the cozy UI plan (`docs/ui/cozy_ui_plan.md`): the shared clipboard sheet, and crafting built on it.

- **The sheet** (`scripts/ui/sheet.gd`, `Sheet`): the jobs clipboard's board, paper and layout as a base every page will use. It has picture tabs, a list of picture cards under coloured ribbons, a detail side with the big picture in a mount, chips (an icon and a few words), tiles with have/need badges (gold when you have enough, red when short), stamps for actions, and key caps along the foot. Pieces from Art Request 24 are used when they arrive; until then each has a drawn stand-in.
- **Make** (`scripts/ui/make_sheet.gd`, `MakeSheet`) replaces the crafting, workbench and cooking lists:
  - **Tabs:** All, Hands, Bench and Fire.
  - **Cards:** grouped under Trail and park, Workshop, Food, Gifts and Refits. A dot on each says *ready*, *short* or where it's made.
  - **Detail:** where it's made and how long it takes, what it needs as tiles, what it makes, and what it does (food shows its energy and warmth).
  - **Stamps:** **Make**, and **Make N** when you have enough for several.
  - **At a fire**, a stamp adds firewood. **At a workbench**, a stamp opens the bench's box.
  - Pointing at a card shows it at once; nothing floats.
- Opened from the menu's Make patch, K, a workbench or a fire. Q and E turn its tabs, W and S move down the list, X makes.
- Tests: `tests/test_make_sheet.gd`. Screenshots: `tests/support/screenshots_0715.gd`.

### 0.7.14 (24 November 2026): the cozy UI plan

No change to the game itself: the plan for the menus, and the art it needs.

- **The plan** (`docs/ui/cozy_ui_plan.md`): one clipboard, many sheets. Every page (Pack, Jobs, Map, Town, Make, Log, the shops, the chest) becomes a sheet on the jobs clipboard, at its size, laid out the jobs way: picture cards on the left, the chosen one on the right with ribbons, picture tiles and stamps. The floating tags go: a label strip on the Pack sheet, an action chip above the item bar, and a toast card for new ideas. Book becomes Log. To be built over 0.7.15 to 0.7.17.
- **Art Request 24** (`docs/art/art_request_24_cozy_ui.md`): the icons, key caps, stamps, logbook stationery, doodles and clips the plan needs. Sent to Mark.
- **Mockups** of nine sheets, made from the game's art, on a design canvas.
- `tests/support/screenshots_ui_review.gd` shoots every menu page as it is now.

### 0.7.13 (24 November 2026): Mark's Art Request 23

Mark's sheets for the last pieces of 4b, cut with `tools/art_cleanup.py` (raw sheets `art/raw/raw_ar23_*.png`) and dropped in, with copies in `art/placeholder/`.

- **The judge's sash, worn.** `tools/cut_ar23_wear.py` lays Mark's sash across the ranger's chest on the facing-down frames (`ranger_wear_sash`). The ranger wears it at the Big Foot Supper (`Festivals.overlay()`), and it comes off when the festival ends.
- **Scaffolding** (`building_station_scaffold`) over the station while Gus's crew works, centred on the station.
- **A sweetheart's heart** (`ui_heart_sweet`) on the People page. "Dating" now sits on the birthday line, out from under the page's banner.
- **Nine keepsakes** replace their stand-ins: six backpack items and three pieces for the station (`art_wanted` became `icon` or `sprite`).
- **Marge's coat, worn.** It came back as whole ranger figures facing down rather than a layer, so `tools/cut_ar23_wear.py` recolours the wool coat's layer in the browns of Mark's coat (`ranger_wear_marge_coat`).
- **Wren's portraits are held back.** They show light skin and brown wavy hair, while Wren's sprite has dark skin and black curly hair. Mark is asked which way to go; the talk box keeps the crop of her sprite until then.
- `tests/support/screenshots_ar23.gd` shoots all of it.

### 0.7.12 (23 November 2026): Phase 4b, a life there

The rest of Phase 4: heart events and romance, the fortune teller, the four festivals, the station as a home, and the garden. The building of Phase 4 is now done; next is the 4b play test. Status note: `docs/status/0712_status.md`. Screenshots: `docs/status/0712_shots/`. The next art request: `docs/art/art_request_23_life_there.md`.

- **Heart events** (`scripts/town/heart_events.gd`, `HeartEvents`; scripts in `data/content/spoiler_heart_events.json`).
  - 52 short scenes from the spoiler addendum's outlines.
  - Each starts when the ranger walks into its place in its hours with the hearts, after the person's earlier ones. It plays once and can't be missed for good.
  - **ScenePlayer** (`scripts/ui/scene_player.gd`) plays them in whichever view the ranger is in: people walk, turn, show an emote bubble (Art Request 21's `emote_*`), speak in the talk box with their portrait, pause and ask for choices.
- **Romance.**
  - A 200g bouquet (Gifts & Notions), given with C at 8 hearts, starts dating Wren, Teo, Nell or Sol. Dating lifts the cap to 10 hearts and opens their 10-heart event and their own lines.
  - Sweethearts sometimes leave a gift in the station's mailbox.
  - Click a sweetheart on the People page for "just friends"; the hearts stay. Marge, the mayor and Rosa notice two at once.
  - Pip is never part of it: a test checks, and lists Pip's lines and events.
- **Esme's readings** (`scripts/town/fortune.gd`, `FortuneScreen`).
  - At her caravan from 6 pm, 10g, once a day, on her velvet cloth.
  - **The Sky** is the weather two days ahead, worked out the way the weather will really draw it, so it's always right.
  - **The Path** draws a big circle (`map_fortune_path`) round an unmapped landmark or a find, never past the river.
  - **The Heart** gives a loved gift, a birthday within the week, or where someone will be tomorrow.
  - Free when there's nothing left to tell.
- **Festivals** (`scripts/town/festivals.gd`; layouts and stalls in `data/content/festivals.json`).
  - The square is dressed all day, with Art Request 21's pieces.
  - Walking in during the hours starts the festival: everyone at their spot, a festival line each, and the clock stops until you walk out. Then it jumps to the end time.
  - The Grand Display, the Lantern Walk, the Big Foot look-alike contest (suits and all) with the supper, and the Long Night's bonfire with one of five stories from Agnes, a new one each year, into the notebook.
  - Prizes go to the station. The stall's stock changes in even years. Park visitors double on a festival weekend and rise the week before.
- **The station** (`scripts/game/home.gd`, `Home`).
  - Gus takes orders for **Shipshape** (warmer inside, `building_station_shipshape`), **a proper kitchen** (a cooking range that cooks without a fire, and a 24-slot pantry for food) and **a second room** (the room grows to 21 tiles wide with a window and a reading chair; outside, `building_station_two_rooms`, and the mailbox moves along).
  - Three days each, in order.
- **Decorating.**
  - 45 pieces sold, 3 prizes, 6 keepsakes, 6 wallpapers and 6 floors (`data/content/furniture.json`). Hold one and press C: floor pieces stand in front of the ranger, pictures hang on the back wall, and rugs lie under things.
  - A faint outline shows green or red first. C with an empty hand picks a piece up, or lifts the bed, chest, workbench or kitchen to move them (never out of the station).
  - Nothing may block the way from the door to anything used (`Home.way_problem`).
- **The garden** (`scripts/game/garden.gd`, `GardenView`).
  - A fenced 6 x 6 plot behind the station. The shovel digs, seeds go in by hand (nine, sold in season at the outfitters), and the watering can or the rain waters.
  - Crops grow on watered days only, never die, wither at the season's turn and rest under snow in winter. Three regrow.
  - The first harvests teach tomato soup, pumpkin pie and garden salad. Crops sell at Gifts & Notions and make good gifts.
- **Debug (F1).** Set hearts, put someone where their routine has them, play a heart event (only with "show spoilers"), start a festival, finish an upgrade, grow the garden a day, set the weekday.
- **Fixes.**
  - Rain and snow no longer fall inside the town's shops and houses.
  - Money in the new text reads in gold.
- Mark's Part B art that had only been cut is now copied into `art/placeholder/` too, so every picture the game names exists.
- **Tests.** `tests/test_heart_events_4b.gd` and `tests/test_life_4b.gd`, 34 in all. Three older tests were updated: festival weekends count in the visitor check, the library's archive book, and Marge's coat, which is a gift and not sold.

### 0.7.11 (23 November 2026): Mark's gear wall art

- **Art Request 22 is in** (`art/raw/raw_ar22_G1_patches.png` to `G4_textures.png`, cut by `tools/art_manifest.json`). It brings the six scout patches (`ui_patch_*`, 24 x 24, drawn pixel for pixel, the open page's lifted with a gold ring) and the ID photo's dusk backdrop (`ui_portrait_backdrop`). It also brings the peg, hanger, boot mat, belt buckles, card clip and the Leave No Trace bin (`ui_gear_*`), and tiling textures for the wall boards, the pack canvas and the belt webbing (`ui_wall_boards`, `ui_pack_canvas`, `ui_belt_webbing`).
- Each piece replaces what was drawn in code. The code drawing stays as a fallback if a picture is missing.
- Screenshots: `docs/status/0711_shots/`.

### 0.7.10 (23 November 2026): the gear wall

The designer found 0.7.9's menu too close to Stardew Valley, so the pack page is now our own: **the gear wall at the trailhead.** Everything works as before (the same slots, keys, dragging and cards); only the look and where things live changed.

- **The pack page** (`scripts/ui/inventory_screen.gd`, rebuilt again) is a wall of boards with three things hung on it:
  - **The park ID card**, clipped to the wall: the ranger's photo at dusk (`RangerPortrait`) with the park patch (`title_emblem`) stamped on its corner, the park, the funds, everything earned and the date.
  - **The pack, opened.** The hip belt's ten pockets are the item bar, numbered with their keys and buckled at each end, over the main compartment's stitched canvas. Under it: **Repack** (tidies the compartment, `Inventory.sort_from`), Drop and the **Leave No Trace bin**.
  - **The gear wall.** The hat hangs on a peg, the coat on a hanger, and the boots stand on a mat, each named beside it. Spare clothes hang on a rail of pegs below. Drag clothes onto the hat, coat or boots to wear them, or onto the spare pegs to hang them out of the pack (`GameSession.hang_up`). Click a spare piece to put it on.
  - A chest or the shelf opens as a crate under the pack.
- **The Ranger page is folded in**: the gear wall does its job. R now opens the pack, like E. `ranger_screen.gd` is gone.
- **Scout patches for tabs** (`scripts/ui/menu_tabs.gd`): round stitched patches, one colour each: Pack, Jobs, Map, Town, Make, Book. The open page's patch is bigger, with gold stitching.
- **Item tags** (`scripts/ui/item_tip.gd`): a paper tag with a brass-ringed hole hangs from the pointer on a bit of twine, with the kind stamped in red like a specimen label.
- **Art Request 22, revised** (`docs/art/art_request_22_game_menu.md`): the patches, the photo backdrop, the pegs, hanger, mat, buckle, clip and bin, and optional textures. It replaces the first version.
- Screenshots: `docs/status/0710_shots/` (`tests/support/screenshots_079.gd`).

### 0.7.9 (23 November 2026): the game menu made over

- **One game menu with picture tabs.** Backpack, Ranger, Jobs, Map, People, Crafting and Book each have a tab along the top edge of whichever page is open (`scripts/ui/menu_tabs.gd`, `Main.open_tab`). Each page still has its own key.
- **The backpack page** (`scripts/ui/inventory_screen.gd`, rebuilt):
  - Mark's slot tiles, with the item bar's row numbered with its keys and the held slot in gold.
  - Below a rule, the ranger's half. The ranger stands in a little window on the park at dusk, wearing what they wear (`scripts/ui/ranger_portrait.gd`). The hat, coat and boots are in slots beside them: drag clothes onto a slot to wear them, or click one for the Ranger page. Alongside are the park's name, the wallet, everything earned so far (`Money.earned`, new and saved), the clothes' warmth and the date.
  - Beside the page: a trash can, a sort button and Drop. Sort tidies the backpack below the item bar (`Inventory.sort_from`).
  - With a chest or the shelf open, its slots take the ranger's place.
- **Item cards.** Pointing at an item shows a card with its picture, name and kind, what it's for, what eating it does, which slot it's worn in, and what a shop pays for it (`scripts/ui/item_tip.gd`). Every item now has a line of its own (`item_desc_*`, `kind_*`).
- **The Ranger page moves to R.** C was already "use the held item", so 0.7.8's C for the Ranger page took that away. R is free.
- The map's percent and lost lines sit left of the tabs, and its trail travel list sits a little lower.
- **Art Request 22** (`docs/art/art_request_22_game_menu.md`): the tab pictures, the ranger's window backdrop, a coin and a sort button, to replace today's stand-ins. Nothing waits on it.
- Tests: `tests/test_game_menu_079.gd`. Screenshots: `docs/status/079_shots/` (`tests/support/screenshots_079.gd`).

### 0.7.8 (23 November 2026): Mark's lunchtime tracker reports on 0.7.7

- **The mailbox is off the path** (tracker #42): it stands against the station's right-hand wall now (`GameSession.mailbox_pos`), and opens from a step further away.
- **The catalog shows what's on order** (#43, #44): today's orders, and anything waiting for room on the supply shelf, are listed greyed at the top of the catalog (`Park.ordered_lines`).
- **The Ranger page, on C** (#45): the hat, coat and boots worn, each with what it does, and everything added up (`scripts/ui/ranger_screen.gd`). Clothes not being worn are kept as spare clothes (`Wardrobe.spare`, saved): they take no room in the backpack. Click one to put it on; what comes off joins them, so a full backpack no longer stops a change of clothes. Clothes bought in town go straight there.
- **Slower version numbers**: see "How the numbers go" above. The middle number moves only when a phase is finished.
- Tests: `tests/test_tracker_078.gd`, and `test_clothing` now expects taken-off clothes in the spare clothes. Screenshots: `docs/status/078_shots/` (`tests/support/screenshots_078.gd`).

### 0.7.7 (23 November 2026): Mark's portraits

- **Portraits in the talk box.** Mark's optional portraits (`art/raw/raw_portraits_*.png`), cut to 64 x 64 in four moods each: neutral, happy, sad, surprised (`portrait_<id>_<mood>`). The talk box shows the speaker's portrait on the left, in the mood the line calls for (`Town.mood_of`: happy at a first meeting and in friendship lines, surprised at news from the park), and the asker's when a favor is asked. Without a portrait it shows a big crop of the person's sprite head.
- **Wren's portrait waits.** Mark's sheet for Wren is "a provisional ranger design" (his note), not Wren's look, so it is kept in `art/raw/` but not used; the talk box shows her sprite's face until it's redrawn.
- Tests: `tests/test_portraits.gd`; screenshots: `docs/status/077_shots/` (`tests/support/screenshots_077.gd`).

### 0.7.6 (23 November 2026): Townsfolk Favors

Phase 4, 4a step 7: Townsfolk Favors are the jobs system's fifth live type (`data/content/town_favors.json`, `scripts/town/favors.gd`). Status note: `docs/status/076_status.md`; screenshots: `docs/status/076_shots/` (`tests/support/screenshots_076.gd`); tests: `tests/test_favors.gd`.

- **24 hand-written favors,** two for each townsperson, and **five templates** (a forage wish, something hot, a parcel, a lost thing, a hand at a shop). Every favor gives friendship with whoever asked, as well as its other rewards.
- **Three ways in:** notes pinned on the town notice board (read it to take them all; the board is kept at three template favors each morning), asked in person (after someone's line, Y "I'll see what I can do" or N "Not now", which leaves it on offer for a week), and letters in the station's new mailbox beside the door (its red flag is up when a letter waits).
- **New step kinds:** hand something to a townsperson (with C, as a gift is given; not counted as a gift, and something only shown is handed back), talk to someone, collect a parcel at the post office, an hour helping at a shop during its hours, and find a lost thing put out on a trail near a mark on the map. A favor's steps count in order. A survey step can want a clear day or to be done before dusk. New conditions: `met:`, `hearts:person:n`, `town_open`. New rewards: friendship and a recipe.

### 0.7.5 (23 November 2026): the houses' insides

- **The eight houses** have insides (`data/content/town_interiors.json`), dressed with Art Request 21's home set and each household's own pieces: the Pelletiers' gear wall, Bev's curio cabinet and snow globes, Agnes's books, typewriter and cat, the mayor's portrait and trophies, Pip's cryptid posters and toy chest, the Mendozas' family table and chillies, Gus's log bed and tool wall, Sol's easel and window seat. Three new walls and floors from B8 are used too.
- **Knocking:** X at a house's door lets the ranger in when someone who lives there is home, between 8:00 and 21:00 (tuning `town.visit_from`, `visit_until`); they stand inside, to talk to and give gifts as anywhere. When it gets late, or the last of them goes out, they see the ranger to the door. Otherwise the door says nobody's home, or that it's too early or late to knock. Tests: `tests/test_houses.gd`; screenshots: `docs/status/075_shots/` (`tests/support/screenshots_075.gd`).

### 0.7.4 (23 November 2026): Art Request 21 in, the townsfolk, clothing, and the People page

Mark sent every sheet of Art Request 21 (`art/raw/raw_ar21_*.png`). Status note: `docs/status/074_status.md`; screenshots: `docs/status/074_shots/` (`tests/support/screenshots_074.gd`).

- **All of Art Request 21 is cut** (224 pieces by `tools/art_cleanup.py`, the rest by `tools/cut_ar21_people.py`): the home set and each household's pieces, the Social page, calendar, mailbox and favor pieces, emotes, romance, Esme's cards, all four festivals' pieces, the station's upgrades and 30 decorating pieces with three walls and floors, and the garden with nine crops and their seeds. New in the cleanup: a "scale" so a sheet's pieces (a crop's stages, a fire's frames) keep one size; light backgrounds cleared from inside drawn cards ("bg_seeds"); and a sheet's own colours kept on pixel and final-say sheets. One stand-in: Mark drew no picked pumpkin, so `item_pumpkin` is cut from the grown plant.
- **The townsfolk in their own sprites.** All eleven besides Wren, and the Big Foot costume, cut by `tools/cut_ar21_people.py`: every frame of a person at one scale, feet on one row, heads lined up, so the walk holds still.
- **Clothing** (Phase 4, 4a step 6; `scripts/game/wardrobe.gd`, `data/content/clothing.json`). The ranger wears a hat, a coat and boots; the starting three give the old +1 warmth. The outfitters sells the wool toque, rain shell (half the rain's chill), wool coat, down parka (+3, 5% slower), waterproof boots (no slowdown in shallows and bog) and insulated boots, and the big bedroll (5% more rest at camp). Put clothes on by using them, or by dragging them onto Put on in the backpack, which also says what's worn. Mark's garments are fitted over the ranger's own frames, and a new hat takes the ranger's hat off. Tests: `tests/test_clothing.gd`.
- **The People page and the calendar** (Phase 4, 4a step 4), on O; Q and E turn between them (`scripts/ui/social_screen.gd`). Everyone met, with face, hearts (locked past a romance's cap), birthday, talked today and gifts this week; and the season's calendar with today, every birthday and the festival day (`data/content/festivals.json`). Tests: `tests/test_social_calendar.gd`.
- **The playtest start** no longer opens on a stack of old "done" cards, and its map shows what was seen along the trails.

### 0.7.3 (23 November 2026): a playtest start

- **Playtest start** on the title screen of playtest (debug) builds: a new game in which Get the Station Shipshape is done and the old cabin, the scenic outlook, Kettle Pond and the static tower are open. It is all done in the world as a ranger would: the trail dug out to each site (Reopen the Pond Trail and both halves of the Stake Trail with it), the cabin and the tower repaired, a sign at each, each site found, mapped and opened. It starts the next morning with the road to town open (`GameSession.debug_sites_open_start`). Test: `tests/test_playtest_start.gd`.
- `ParkHelpers.open_route` moved into the game as `GameSession.debug_open_route`, so the playtest start and the tests dig trail the same way.

### 0.7.2 (23 November 2026): Art Request 21, the rest of Phase 4

- **Art Request 21** (`docs/art/art_request_21_rest_of_phase_4.md`): every picture the rest of Phase 4 needs. Part A (4a, wanted first) asks for the eleven townsfolk walk sheets, six clothing overlays for the ranger with their icons, the eight houses' insides, and the Social page, calendar, mailbox and favor pieces. Part B (4b) asks for emote bubbles, romance items, the fortune teller's cards, the four festivals' pieces, the station's upgrades with 30 decorating pieces and three walls and floors, and the garden's plot, nine crops and seeds. Portraits are an optional last section. No game changes.

### 0.7.1 (23 November 2026): Mark's Art Request 20

Mark's touch-ups for tracker #36. Tests in `tests/test_art_request_20.gd`; pictures from `tests/support/screenshots_071.gd`.

- **The pads are roped off.** A staked-out pad now has one of Mark's flagged stakes at each corner, with his red-and-white flagging tape between them, a piece per tile along each edge (`ParkView._rope_pad`). The tape is cut from the straight middle of each run Mark drew, so it repeats. The tower's lookout keeps its single stake by the door.
- **Calmer floors.** Mark's plank floor in the station, the cabin and the tower, and his warm boards with their two variants in the shops. `tools/cut_ar20_floors.py` cuts the big tiles to 16 x 16 and keeps each seam a single pixel wide, which a plain shrink would lose. The lab's stand-in calm copies from 0.7.0 are gone.
- **The catalog desk** is Mark's new one: an open catalog, a telephone, an order pad and a plant.
- The art cleanup now keeps a sheet's own colours ("keep_colors") on pixel sheets and on sheets that have the final say, so the tape stays red and the flag orange.

### 0.7.0 (22 November 2026): Mark's tracker reports on 0.6.8

Fixes for tracker #28 to #41. Tests in `tests/test_tracker_070.gd`; pictures from `tests/support/screenshots_070.gd`.

- **#37, full screen.** The game starts full screen, drawn at 4 times on a 1920 x 1080 screen. Before, its 1920 x 1080 window didn't fit with a title bar, so it dropped to 3 times with black borders. F11 or Options switches to a window, sized to the biggest whole scale that fits (`Settings.apply_window`).
- **#28, the title sky** is one clear blue, without the bands.
- **#29, The Sign in the Ford.** A sign counts from its tile's middle, with half a tile to spare, and anywhere within 8 tiles of the ford (was 6).
- **#34, the tower's trail.** The tower's "join it to the station" step needs trail all the way from the station. It now names the first job still to do on that way (Stake Trail East, then West, then the pond trail), not a finished one. With all of them done, the gap still to dig is marked on the map.
- **#30, the Percolator's hours.** It shuts on Wednesdays. Its door now says so ("closed Wed"), and on a Wednesday it says "closed all day".
- **#31, burnt trees** in the burn can be chopped, for one more firewood than a green tree (`axe.firewood_extra`).
- **#32, hot soup** warms by 35 (was 15). Eating anything now says what it gave, for example "(+35 warmth, +70 energy)".
- **#33, spring snow** is rare: 15% of first-week rain (was half). Autumn's last week is unchanged.
- **#38, the finishing card** is larger, stretched as a nine-patch so Mark's corners, bolts and leaves stay as drawn. Every word sits on the paper, clear of the leaves, the bolts and the DONE stamp.
- **#39, hover tags and toasts.** A tag's words start past its string hole. Toasts lose the coloured stripe at their start, are as long as their words, and clip anything longer.
- **#40, the purple square** was the "new job" reward's missing icon. It now uses the clipboard note, and a test checks every reward icon.
- **#41, the map in town** shows a plan of Humdrum: its streets, the creek, every building named, and where you are.
- **#36, graphics.** The interior floors are calmer copies at half contrast, without the nail heads (`tools/calm_floors.gd`, `*_calm.png`). Art Request 20 (`docs/art/art_request_20_touch_ups.md`) asks Mark for the pad flags, the floors and the catalog desk.

### 0.6.9 (22 November 2026): town fixes

- **The creek's bends.** Inner corners are now made from the two side tiles that meet there (`tools/cut_town_ground.gd`): the lawn is a small nub in the corner with the sand rim running round it, so where Dusk Creek steps up or down the shore turns a corner instead of showing a square of grass. The cobbles' and gravel's inner corners are made the same way.
- **The Percolator's windows glow at night,** and Casa Luna's glass glows rather than its turquoise frames. Their glass is darker than Art Request 19's pale blue, so `town_look.window_glass.pictures` gives each its window boxes and light range.
- **Bigger yard fences.** The picket fence, hedge, stone wall and their ends are cut half as big again (the picket 36 x 27), so they lose the speckle and stand taller. The runs are spaced by the new widths, the hedge and wall overlapping by 2 pixels so they have no gaps.
- New tests in `tests/test_town_fixes_069.gd`; screenshots from `tests/support/screenshots_069.gd`.

### 0.6.8 (22 November 2026): Mark's new music

- Mark's three new pieces replace the old ones: **Ranger Station Morning** (title screen and indoors), **Trail Through the Pines** (outdoors by day) and **Snowbound Ridge** (winter, and outdoors at night). The MP3s are in `audio/music/`, named in `data/content/music.json`; the MIDI copies he sent are not used. Hearthlight, Pine Path and Lanterns in Snow are gone.

### 0.6.7 (22 November 2026): Mark's town, and the road opens later

- **Mark's Art Request 19 in Humdrum.** Every building but the Percolator and Casa Luna is Mark's: the four Main Street shops, Town Hall, the bandstand, Esme's caravan and the eight houses. Cut by `tools/art_cleanup.py` (manifest entries for `raw_ar19_*.png`); the ground sheet by `tools/cut_town_ground.gd`, which also makes the inner corners Mark's sheet lacked, flipped middles, and the lawn in Mark's grass colours (`town_grass_*`).
- **Grounds meet with edges** (`town_look.edges` in tuning): cobbles, gravel, flower beds, the square's paving and the creek's banks take a side, corner or inner corner where they meet another ground.
- **The town re-laid** (`tools/bake_town.py`): the square's paved half with the compass mosaic, a wandering creek with shallows, reeds, stones and lily pads, backyards with fence, hedge or wall behind the north houses, mailboxes, bushes in clumps, tufts and wildflowers, the willow by the caravan, a two-deep forest edge, and Main Street's signpost, chalk board, planters and crates. No building or door moved; the bandstand is six tiles wide to fit its picture.
- **Night and seasons:** window glass glows warm at night, drawn above the night's tint (`town_look.window_glass`); streetlamps and winter string lights swap to their lit pictures; crabapple blossom and petals in spring, bunting in summer, leaves and pumpkins in autumn, lights in winter.
- **The road to town opens later.** A new game starts with it closed ("ROAD CLOSED FOR REPAIRS"); it opens the morning after Get the Station Shipshape is done, or on day 4, with a letter from the chief (`town.opens_when`, new condition `day_at_least`). Old saves have it open; the debug panel still goes to town.
- Tests: `tests/test_town_gate_067.gd`, `tests/test_town_art_067.gd`. Screenshots: `docs/status/067_shots/` (`tests/support/screenshots_067.gd`). Status note: `docs/status/067_status.md`.

### 0.6.6 (22 November 2026): Art Request 19, the town

- **Art Request 19** (`docs/art/art_request_19_town.md`), written from Mark's three Stardew town pictures (in `ref/stardew_town/`, not in git): eight sheets covering the fifteen stand-in buildings, ground edges, street furniture, greenery, yards and seasonal touches. Pictures of the town as it looks now are in `docs/art/ar19_town_today/`, taken with `tests/support/screenshots_town_today.gd`. No game changes.

### 0.6.5 (22 November 2026): F12 screenshots

- **F12** saves what's on screen to the Downloads folder, named with the game and the date and time ("Strange Ranger 2026-11-22 10-05-56.png"); two in one second get " (2)". It works anywhere, the title screen included, and says where it went. Without a Downloads folder it saves to the game's user folder. Code: `scripts/core/screenshot.gd`; test: `tests/test_screenshot_065.gd`.

### 0.6.4 (22 November 2026): Mark's fixed interior pieces

- Mark's second version of Art Request 18's counters and shop-pieces sheets, and a new wall piece, `raw_ar18_post_pigeonholes.png`.
- **The Town Hall** has the post office counter again, now just its brass grille (48 x 32), with the pigeonholes on the wall behind: the mayor shows behind his counter.
- **The Outfitters** has the new coat display; the shop-pieces sheet now comes on a transparent background, so it cuts cleanly.
- **The Percolator's menu board** shows its chalk cup, drawn bolder.
- Screenshots: `docs/status/064_shots/`. Still waiting on code: the room's edge piece and the window light shaft.

### 0.6.3 (22 November 2026): Mark's Art Request 18 in the shops

- **Art Request 18:** Mark's four interior sheets (`art/raw/raw_ar18_*.png`) cut into 40 pieces: warm floorboards and a checker floor, plank, brick and wallpaper walls, windows by day and night, a doormat, four counters, the bookcase and goods shelf, each shop's own pieces, rugs, plants, an armchair and wall pictures. They keep their own colours (`keep_colors`), since the palette turned the honey floor salmon.
- **The seven shops re-dressed** with them: a wall and floor for each shop, windows, plants in the corners, rugs marking each area, a doormat at every door. Screenshots: `docs/status/063_shots/`.
- `InteriorView` draws a wall picture as tall as the whole wall as one strip a column, and mixes a room's `floor_alts` so the boards don't repeat.
- Not used yet: the room's edge piece and the light shaft (sheet 1), the coat display (white left inside the rack), and the post office counter, whose pigeonholes hide the mayor behind it. The Town Hall uses the plain counter until then.

### 0.6.2 (22 November 2026): Phase 4, the shops

From `docs/Phase 4 Spec.md`, 4a step 5 (notes for Mark: `docs/status/062_status.md`).

- **Shop insides:** X at an open shop's door goes in; at closing time the keeper sees the ranger out. Seven rooms in `data/content/town_interiors.json`, laid out to the Interior Art Guide and Mark's Stardew pictures, drawn by the same `InteriorView` as the park's buildings. Keepers stand behind their counters; townsfolk visiting a shop are inside at its guest spots, and can be talked to and given gifts.
- **Buying and selling:** X at the counter: talk, buy, sell (Gifts & Notions), or the catalog (post office). `data/content/shops.json` holds what each sells and buys; tuning `shops`. Café and restaurant dishes are eaten here or taken away. Coffee walks 10% faster for two hours. While a keeper is out, an honour jar still takes money.
- **The library:** ten books (`data/content/books.json`); four teach a recipe.
- **Art Request 18** (`docs/art/art_request_18_interiors.md`): the interior sheets, from Mark's Stardew reference pictures. Stand-ins for the counter, goods shelf, bookcase and eight menu items.
- Code: `scripts/town/shops.gd`; the session's `town_inside`. Tests: `tests/test_shops_062.gd` (rooms laid out well, hours, buying and selling exactly, coffee, books, saves).

### 0.6.1 (22 November 2026): tracker #26 and #27

- **#26, the pond could never be found:** its landmark is mid-water, more than the find radius from any shore. A site is now found near its landmark or its door. Test: every site is found from its door.
- **#26, the burn's brush:** what an active job still wants cleared (brush, trunks, branches) gets a small bobbing gold arrow over it (`Jobs.clear_marks()`, tuning `look.job_marks`), since the gap brush looked like the scenery bushes.
- **#27, crowded insides:** the station and the tower are laid out like the old cabin, using Mark's new bed, chest, workbench and supply shelf in the station. Zones, a clear way from the door, nothing on the rug, a free tile in front of each piece. The station's coat rack became a wall hook, and the tower's wardrobe went. Test: no overlaps, everything reachable. New interior art waits for Mark's reference pictures.

### 0.6.0 (21 November 2026): Phase 4, first pass: Humdrum

From `docs/Phase 4 Spec.md`, 4a steps 1 to 4 (notes for Mark: `docs/status/060_status.md`).

- **Humdrum** (`scripts/town/`, `tools/bake_town.py`, `data/world/town.json`): X at the park gate leads into town, walking east along the road leads back. While in town the park keeps the ranger at its gate, so weather, warmth and the clock carry on. Main Street, the square with its bandstand and notice board, two lanes, Dusk Creek and its footbridge, eight houses, the shops, the library, Town Hall and the caravan. Streetlamps glow at night. Mark's Percolator, Casa Luna, town ground and Wren; lab stand-ins for the rest.
- **Named days:** day 1 of each season is a Monday; the clock shows the day; the Chief's report falls on Sundays.
- **Twelve townsfolk** (`townsfolk`, `routines`, `town_places`): homes, birthdays, a routine per day with rain and weekday exceptions, walking between places along paths; keepers at their open shops' doors, everyone inside at home.
- **Talking and friendship** (`dialogue`, `spoiler_dialogue`, tuning `friendship`): one line a day, none repeated within a week, lines about what was done in the park, heart lines; 20 points for talking once a day; hearts never go down; romance candidates stop at 8 hearts until dating.
- **Gifts** (`gift_tastes`): loved, liked, neutral, disliked and hated, two a week plus a birthday gift worth eight times.
- Debug panel: Town, and +1 heart all.

### 0.5.4 (21 November 2026): the graphics refresh, first pass

From Mark's Graphics Polish request and Interior Art Guide (`docs/art/`).

- **The old cabin** is laid out to the guide's plan, with Mark's new bed, stove (cold and lit), and chest (`art/raw/raw_int_furniture_big_01.png`; his workbench, desk and supply shelf are cut too, ready for the station and tower). The piece the ranger faces indoors shows its name: "Wood stove", "Chest".
- **Hits:** when the axe, saw, shovel or hammer lands, the ranger holds still a few frames, chips of wood, leaves, dirt or stone burst out, and brush and trunks jolt a pixel. A felled tree tips away in pixel steps and fades.
- **Signs of life:** standing still, the ranger breathes, rising a pixel and settling.
- **Depth:** buildings fade while the ranger walks behind them.
- **Fog and snow** drift over the world as pale patches, two layers at different speeds.
- **Options** has Motion and Weather effects switches.
- **The art audit** (`tools/art_audit.py`, `docs/art/art_audit.md`): every finished picture measured and ranked, with ready-to-paste prompts for the ten most worth redoing.
- `tools/art_cleanup.py`: `bg` clears a painted checkerboard or a glow; `keep_colors` keeps a sheet's own colours where the palette has no near match (people, cobbles). Phase 4's first art is cut: The Percolator, Casa Luna, Wren and the town ground.
- `tools/make_placeholders.py` runs again (it stopped on the plain ground tiles from 0.5.1).

### 0.5.3 (21 November 2026): the station's furniture, and water that moves

- **The station's furniture** (Art Request 17, sheet 5): Mark sent it again on a plain background (`art/raw/ar17_station_plain.png`). The bed, stove (cold and lit), workbench, catalog desk, radio, shelf, staff board, note board, chest, logbook desk and door are all his now. The wooden pieces take the game's wood browns, and the staff board's cork its tan.
- **Water:** open water sways its ripple marks and catches a small glint, and where water meets land a wet-sand rim and a foam line run along the shore, lapping in and out. Made in the game from its own palette (`look.water` in tuning), after the feel of the picture Mark sent. Not where water meets boards.
- `tools/art_cleanup.py`: boxes can be cleared from a cell before the cut (`erase`: the bed's cell also holds a wall picture and a hat hook), and recolouring touches only pictures cut in the same run, so re-cutting one sheet no longer darkens another's.

### 0.5.2 (21 November 2026): Art Request 17, the flat pieces redrawn

- **Art Request 17** (`docs/art/art_request_17_park_things.md`): Mark's redrawn park facilities (the gate's kiosk, suggestion box and bathroom, the bathroom with a badger inside, the picnic area, the outlook sign, the pad stakes and kit crates), the campground and the fishing dock, the small park things (bench, picnic table, trash cans, fire rings, litter, the rent sign, the trail marker, the camp bedroll, the job flag), the backpack icons for things put down plus the radio valve, painted stone and window glass, and four versions of dug earth.
- The station furniture sheet came back drawn against a log wall, which can't be cut away from the pieces, so the station keeps its furniture until it's redrawn on a plain background.
- `tools/art_cleanup.py`: a newer sheet can have the final say over an older pixel-for-pixel one of the same name (`final_say`), and the bathroom and crates take the game's wood browns (`recolor_map`).
- The tracker page shows a fixed item's version, what was changed and how to check it (`fix` and `check` fields).

### 0.5.1 (21 November 2026): Mark's art and music, and the tracker's jobs fixes

Art Request 16 and the first music are in, and every 0.5.0 tracker report the lab could reach is fixed.

- **Art Request 16** (`docs/art/art_request_16_rooms_trees_water.md`), cut from Mark's eight sheets by `tools/art_cleanup.py` (now able to clear the background cell by cell inside drawn grid lines, cut hand-placed cells, and recolor a piece to the game's own colours): the 26 item icons that were stand-ins; furniture for the rooms (a trunk, cupboards, a wardrobe, pantry shelves, a bunk bed, a cabin bed, a map table, a table and chairs, a coat rack, a lamp unlit and lit, a window with curtains by day and night); five new trees (birch, spruce, maple, aspen, old cedar) and an old and a young version of each of today's four; plain ground tiles in today's colours, shown on about three tiles in four, with the scattered details a third as common; a wooden frame and six tab icons. The bog tile came out broken and is left out. The water waits on Mark's picture.
- **Rooms one tile bigger** each way (tracker #21) and furnished: the cabin and the tower each get their own bed and a trunk, and the furniture to make them lived in. Decor is passed by when X looks for the bed or chest beside it.
- **Light at night:** an open building's windows glow warm from outside; inside, the room dims and lamps and a lit stove light it; the curtains show a night sky.
- **Music:** Mark's Ranger Station Morning (title and indoors), Trail Through the Pines (outdoors by day) and Snowbound Ridge (winter, and outdoors at night), crossfading as you go (`scripts/audio/music.gd`, `data/content/music.json`). Options: Music Off, Quiet, Medium or Loud.
- **The jobs look in other screens:** the backpack, the book, the workbench and cooking lists, the pause menu, Options and dialogs sit in the wooden frame, with tab pictures.
- **Tracker fixes:** template jobs now fill a blank inside a place ("place:{site_id}"), so trash cans and benches count at the outlook and the cabin (#16, #24); the pond trail's brush is part of its clearing step, and old paths join the cabin to the pond trail, the pond to the stakes and the steps to the tower door, so the pond and tower trail jobs finish (#19, #23); a site counts as joined within 4 tiles of its spot; X at a landmark still to map comes before forage beside it, so the pond's cairn maps (#25); a step always walks out of something put down on the ranger (#12, #14); the hammer packs up a camp (#20) and its taking-down is in the hints and messages (#18); signs and things try the tiles beside the faced one (#17); Show on map rings the step and names it, and goes to the rumor for a place not found yet (#22). The book's hint says B.
- New tests: `tests/test_tracker_051.gd`, `tests/test_audio_and_art16.gd`; screenshots: `tests/support/screenshots_051.gd`; lab probes `tests/support/probe_tracker.gd` and `probe_trails.gd`.

### 0.5.0 (19 November 2026): the jobs rebuild

The jobs system is rebuilt to the designer's Jobs Spec (`docs/jobs_spec.md`), with Mark's jobs art.

- **One jobs module** (`scripts/game/jobs.gd`) decides what a job is. Jobs are data: hand-written jobs (`jobs.json`), template jobs filled from the park (`job_templates.json`), five job types with givers, colors and icons (`job_types.json`, `givers.json`), typed steps (`job_steps.json`) and reward kinds (`rewards.json`). Steps are worked out from the world; a step that stays done is recorded once; a job finishes the moment its last step is done and stays finished. Five signals: job added, step done, step undone, job done, job retired. This is tracker #10, brought forward from Phase 4.
- **A new opening.** A new game offers only Get the Station Shipshape: tidy three spots in the station, clear a branch on the trail, set the trash can out by the gate. Finishing it gives rumors of the cabin, the outlook and the pond, the supply catalog, and two jobs nearer home: five jobs of three kinds to choose from.
- **Rewards for every job**, shown before starting and given on a finishing card: rumors, trail travel, map sketches, catalog unlocks, follow-on jobs, journal pages, supplies, gold and experience. Something already had is swapped for gold.
- **Trail travel is a reward** for opening a joined site (tracker #15). The "arrive twice" rule is gone, and travel counts trail within 3 tiles of a door.
- **Short trail jobs.** The pond trail, the last ranger's old path beside the stakes across the burn, and the old road are now old trail with gaps of no more than a screen (30 tiles), so the tower is a day's work, not a week's.
- **The clipboard** (J): Current, Noticed and Done tabs, the list grouped under a ribbon per type, and the chosen job in full: from, note, what you'll need (with where to get it), steps (the next one highlighted, counts, links), rewards. Nothing runs off the paper; long lists scroll.
- **The pinned note** in the top left shows the pinned job (or the one last worked on) and its next step; click it to open the clipboard. **Toasts** for new jobs, steps done or broken, and counts at each quarter. **Finishing cards** with a DONE stamp, then the map opens on what changed. A season's card on the first morning of a season.
- **Map markers:** the pinned job's next step gets a flag in its type's color, other jobs a dot; hover one for its name and step. Show on map (M) from the clipboard.
- **Seasons:** untouched template jobs and the ended season's jobs retire at the turn; started jobs stay. Template jobs keep each type topped up each morning. A template job someone else does finishes on its own at half pay.
- **The suggestion box:** a card that asks for something offers "Take this on", which adds it as a Visitor Request (replacing pinning). The radio's lost party is a Visitor Request.
- **Older saves** are converted: every job is worked out from the world, those already done are finished and paid, and one "While you were away..." card lists them. Opened, joined sites get trail travel.
- Options: Show pinned job, and Show unlocks on the map. B opens the book; its Jobs page is replaced by the clipboard.
- Debug panel: list jobs, finish or reset one, draw a template, notice everything (spoilers only), turn the season.
- New tests: `tests/test_jobs_system.gd`; screenshots: `tests/support/screenshots_jobs.gd`.

### 0.4.10 (18 November 2026): the outlook and pond can open

- The scenic outlook and the kettle pond, which have no building, can now be declared open: once every step is done, X at the outlook's post or the pond's cairn asks to open it, and the hover hint says so. Before, X there only ever said the place's name.
- A site with no building counts as joined to the station's trail when that trail comes within 3 tiles of its spot (`sites.spot_reach_tiles`). The outlook's spot sat 3 tiles from the end of its trail, so it never counted as joined and its two flags sat by the post whatever was dug. Its trail already reaches it in a new game.
- When a site's trail joins the station's, the game says so ("The Kettle Pond is joined to the station's trail! Its flags are off the map."), and says so again if it comes apart. The job step now says trail tiles must touch side by side, not just at the corners.
- The steps for a site with no building say to press X at its marker (a post or a cairn).

### 0.4.9 (18 November 2026): jobs that follow you

- The Jobs page works on the site the ranger last found, mapped or reached, and remembers it in the save. Before, it always showed the first site in the list, so at the scenic outlook it said the tower.
- Every thing to bring, and every "handy to have", says where to get it: "(in the Ranger Station's chest)", "(on the Ranger Station's supply shelf)", "(make it at a workbench)", "(order it from the catalog at the station)" or "(gather it outdoors)". It never points into a building still locked. The bedroll, axe and shovel start in the station's chest, as the Phase 2 spec has it; only the saw is at the cabin.

### 0.4.8 (18 November 2026): Mark's new start screen and cursors

- A new start screen from Mark (Art Request 11, redrawn): detailed mountains, a pine ridge, the Dusk River meadow framed by trees, a carved "Welcome to Dusk River Park" sign that carries the park's emblem, and a script "Strange Ranger" logo. The menu's words are cream with a dark edge, to read over the plank's grain.
- Mark's cursors (Art Request 15): the pointer, and the pointer with a green plus over forage in reach. He drew them large; `tools/art_cleanup.py` shrinks them to 24 x 24 with the point in the top-left pixel (new `anchor: "top_left"` and `edge_ok` cell options in `tools/art_manifest.json`).

### 0.4.7 (18 November 2026): the tracker's first list

- **Jobs as steps** (tracker #2, #3). Every site found, or offered on the note board, is one job with its steps in order: gather what to bring (counted for every step still to do: materials, hammer, shovel, a sign), find, map, join to the trail, repair part by part, sign, open. The book's Jobs page shows the job being worked on in full, the others in a line each with their next step, and what's done.
- **Dig flags on the map** (#2). Where a site's trail still has to be joined to the station's, a red flag marks each end of the gap, with dashes between.
- **The workshop** (#4). Each recipe says what it is for; recipes not learned yet are hidden again, and learning one pops up "You can make something new!"; each workbench has its own 10-slot box (`storage.bench_slots`): what's in it counts for making, and made things go in it when the backpack is full.
- **Waking in the tower** (#5). The ranger woke half inside the radio and couldn't take a step; now every bed wakes the ranger on the nearest clear spot.
- **Why you passed out** (#6). The wake-up note says whether it was cold, hunger or staying out too late, and what to do next time.
- **Options screen** (#7). Esc, then Options. Hover tips can show for the first week of a game (the default, `ui.hover_tip_days`), always, or never; kept on this computer for every game.
- **Forage with the mouse** (#8). A stand-in cursor (`tools/cursor_placeholders.py`) shows a plus over forage in reach; either click picks it, by the same rules as X.

### 0.4.6 (17 November 2026): Art Requests 11 to 14 are in

- Mark's park look art replaces the stand-ins: the title screen's four drifting layers, entrance sign, emblem, logo, lantern, fireflies and hanging menu planks; the ranger's kit (paper panels, plank buttons, red and blue book tabs, paper tags, the clock sign, the wallet patch and the item-bar pegs); the map's compass, star, site pictograms, legend frame, parchment for unexplored land and lettering; and every badge.
- Cut by `tools/art_cleanup.py` from Mark's exact coordinates (`box` cells in `tools/art_manifest.json`); the raw sheets are in `art/raw/ar11_*` to `ar14_*`.
- Where a sheet left a gap, the game fills it: disabled buttons fade the normal plank (the fourth plank state sits under the wallet patch on the sheet), skill patches get gold pips for their level (the three levels are drawn alike), and the legend uses only its frame's border.
- Every piece falls back to the drawn stand-in if its picture is missing.

### 0.4.5 (17 November 2026): the park look

- The title screen is the entrance to Dusk River Park at dusk: a banded sky, mountains and pines drifting slowly, the Dusk River, fog and fireflies, "STRANGE RANGER" in poster letters, and a routed-wood sign with the compass-and-eye emblem and a lantern, the menu hanging under it on planks.
- Every screen wears the ranger's kit: field-book paper panels, plank buttons, the clock on a wooden sign, the wallet as a green patch, wooden pegs for the item bar and paper tags for hover hints (`scripts/ui/kit_style.gd`).
- The map is a park poster: flat bright land colours, red stars at mapped landmarks, a compass rose, a legend and the park's name. The map now always paints in full the first time it opens.
- A Badges page in the book: skill patches, specialty shields, and strange badges that never say what earns them.
- All drawn in code as stand-ins until Art Requests 11 to 14 (`docs/art/art_requests_11_to_14_park_look.md`). The world keeps its bright colours.

### 0.4.4 (17 November 2026)

- The X and C hints show on hover instead of always: point the mouse at a thing (a building, the note board, a pad, forage) and a small tooltip says what X does there; point at an item-bar slot and it names the item and says what C does with it here. Clicking a slot holds that item. The green and red square for placing things stays.

### 0.4.3 (17 November 2026)

- Smooth walking again. In 0.4.2 the new hint line and "?" marks asked several times a second whether each site was joined to the station by trail, and each answer walked the whole trail: once sites were mapped, the game stalled about half a second at a time. One search from the station now answers for every site, and is kept until the land changes (a dig, boardwalk, clearing, a chopped tree or a badger's hole).

### 0.4.2 (17 November 2026): the Phase 2b feedback

- A hint line over the item bar always says what X and C do where you stand, or why C won't work there. A square on the faced tile shows where boardwalk, signs, markers, park things and the shovel can go: green yes, red no.
- A "?" floats over anything with something new: the note board (and the station door), a delivery on the supply shelf, new suggestion cards, a site ready to open, a kit waiting at its pad.
- The book's Jobs page starts with **Next:**, the one next thing to do at each site found.
- Money is in gold coins, not dollars.
- The map opens by itself when a survey finishes.
- The crafting page (K) lists every recipe known, greyed with where it is made, and the ones not learned yet with how to learn them. Cooking lists its recipes the same way.
- Signs go on or beside a trail (`signs.beside_trail_tiles`), can name any site found, and say whether they count for it.
- X gathers every forage spot close by at once (`forage.pick_radius_tiles`).
- Stacks are about three times bigger. In the backpack, drag stacks between slots, chests and shelves; drag onto Drop to put them on the ground (X picks them up) or onto Trash to throw them away. Tools can't be trashed.
- Trail travel: once you have arrived at a place twice and a trail joins it, the map lists it; click to walk there in one go. The time passes and it tires you as walking does (`travel` in the tuning file).
- The gift shelf and the suggestion box say how they work when opened.
- Art Request 10 asks for a "?" mark, a dropped bundle and a gold coin.

### 0.4.1 (17 November 2026)

- Art Requests 08 and 09 are in: Mark's visitors (a body and nine layers the game colours), the troll badger, the kiosk, bathroom, picnic area, campground, fishing dock, suggestion box, lookout sign, pad stakes and kit crates, benches, trash cans, picnic tables, fire rings, litter, dug earth, ten icons including the gift goods, and the station's catalog desk and staff board.
- Visitors' hair and hats sit a pixel higher than drawn so they clear the eyes (`look.visitor_layer_lift` in the tuning file).

### 0.4.0 (17 November 2026): Phase 3, the park runs

- Money: a wallet beside the clock, starting at $500, with $250 from the Chief every seventh day. A supply catalog on the station desk replaces the free shelf: orders arrive at 6:00 the next morning. A rescue costs 10% of the wallet, up to $250.
- Visitors: six kinds (day hikers, families, campers, anglers, tour groups and scout troops) arrive at the gate, walk only on trail to sites that are ready, and go home. How many come depends on the sites, their facilities and mess, the season, the day of the week, the weather and last week's mood. At most 80 at once.
- The old cabin and the outlook are now sites, and so is one more place further out, so visitors have somewhere to go.
- Facilities at set pads: bathrooms, picnic areas, campgrounds, a fishing dock and a tower lookout. Order a kit, build it with the hammer, take it down for half back. The kiosk and suggestion box stand at the gate.
- Benches, trash cans, picnic tables and fire rings can be put down near a trail.
- The old cabin can be rented out with the sign by its door.
- Income from entrance fees, camping, tours, fishing permits, gear rental, park maps, cabin rent and a gift shelf with five new gift goods.
- Upkeep: bathrooms get dirty, trash cans fill, litter gets dropped. Mess draws troll badgers, who tip cans, nap in bathrooms, raid picnics and dig holes in the trail.
- Staff: custodians and trail crew, hired at the staff board in the station.
- A suggestion box of visitors' cards, lost parties to find in fog, and letters from the Chief: a weekly report, praise and the odd grumble.
- J opens the ranger's book: jobs, the park today, the ledger, cards, letters and a notebook.
- The debug panel has the park's tools.

### 0.3.2 (17 November 2026)

- Art Request 07 is in: the forage on the ground is Mark's new art, 24 x 24 with outlines and soft shadows, so it stands out from the grass and forest floor. Bigger berries and rose hips on bushes, and a new sparkle.
- The art cleanup tool can keep a drawn shadow's see-through pixels (`soft`) or leave them out (`drop_soft`).

### 0.3.1 (17 November 2026)

- The version number is on the title screen and in the debug panel; V shows it in play.
- Escape opens a pause menu (resume, quit to title, quit game) instead of the backpack. E still opens the backpack; Escape still closes any open screen.
- The backpack has 1.5 times the slots: 18, and 27 with the pack frame.
- The item bar along the bottom shows only the first 10 slots, each marked with its number key (1 to 9, then 0). The backpack screen lays out 10 to a row, so its top row is the item bar.
- Waking at camp packs up the bedroll and puts out the fire.
- Calmer ground: the grass, forest floor and tall grass tiles have fewer small marks, and ground details that look like forage are gone.
- Art Request 07: a spec for bigger, brighter forage on the ground.

### 0.3.0 (16 November 2026): Phase 2b, living out there

- Foraging: 11 kinds of ordinary forage by season, weather and hour, plus 3 magical ingredients.
- Crafting anywhere, at a workbench or at a fire, with ideas that teach recipes, and three magic refits.
- Things to place: cairns, boardwalk, a workbench kit, the pack frame.
- Four skills with perks and a specialty at level 5.
- Art Request 05: new ground, soft edges, walls, floors and furniture.

### 0.2.1 (15 November 2026): Art and fixes after phase 2a

- Art Requests 02 and 03 are in, with a brighter palette.
- Debug panel: repair or undo every step of the fire tower at once.

### 0.2.0 (15 November 2026): Phase 2a, the forest region

- The whole forest region, with ring two baked around ring one (save version 2).
- Shovel, saw, clearing and digging trail; the workbench, signs and trail markers.
- Sites to open, the fire tower and its radio, the tower survey, rumors and hidden things.

### 0.1.1 (15 November 2026): After the first play

- Sharp text, a clear first day and a mapped home area.
- Camping, chopping trees, the cabin job and a cabin hint.
- Lighter spring mornings and a kinder rescue note.
- Art Request 01 and the forest palette.

### 0.1.0 (15 November 2026): Phase one, bedrock

- The game scene, world and movement.
- Time, light, weather, energy and warmth.
- Buildings, saving and the map.
- The art cleanup tool and the playthrough tests.
