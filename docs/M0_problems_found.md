# M0 Problems Found

**Reviewed by Mark, 17 December 2026 (M0 step 4).** Decided as fixes during the freeze (T20, P7, P8, P1's drop bug, T13, P4/T15's mystery pieces), three design calls and decision records D1 to D13 in [decisions/](decisions/README.md). The rest is built toward those records in M1.

Written 17 Dec 2026, read-only. Nothing was fixed. This is the list for step 4: Mark and Claude decide, problem by problem, which copy to keep. Each decision then gets a record in `docs/decisions/`. The system numbers (like "row 17") refer to [SYSTEM_MAP.md](SYSTEM_MAP.md).

**How to read each problem.**
- **What**: the problem in plain words.
- **Where**: file and line, so it can be checked.
- **Why it matters**: what goes wrong for the player or for future work.
- **How sure**: *Sure* means checked in the code. *Likely* means the code points that way but it wasn't seen happening in the game. *Guess* means worth a look but not proven.

The problems are ranked by how much harm they do: first, broken things and things that make new bugs likely; last, tidy-up.

**A few words used below:**
- **Duplicate**: two pieces of code doing one job. When they disagree, the player sees a bug.
- **Bypass**: one system reaching into another's private notes instead of asking it. The owner then can't keep its own rules.
- **Signal**: a shout one part of the game makes, such as "the day began". Other parts can listen.
- **Workaround**: code that quietly papers over a problem instead of fixing it.

## The top 10 at a glance

1. **No one owns "where the ranger is" (P1).** It is held in nine variables, the ranger moves in 17 different ways, and five files move the ranger directly. One likely bug: an item dropped inside a town shop lands on the park gate's ground.
2. **Anyone can shout on GameSession's notice board, and anyone can write in anyone's notebook (P2).** 23 files send about 350 of GameSession's signals, and about 60 places write straight into another system's data.
3. **Talk is 13 files with overlapping jobs (P3).** There are four ways to pick a line, four routine readers, three definitions of "evening", and two sources for who keeps a shop.
4. **Broken paths are hidden in the talk files (P4).** Invitations can't be reached in play. Gus never hands over his mystery pieces. A moved plan gets stuck. Reading the talk list deletes a reminder before it is shown.
5. **Five separate "progress" systems and seven "is it open?" checks (P5).** Jobs, sites, far sites, year and regions each track steps their own way. The income code is copied, and the list of shelters has a duplicate.
6. **The order of loading a save changes the result (P6).** Old-save job conversion runs before the systems it reads are loaded. `year.catch_up()` runs on every load.
7. **The test safety net has holes (P7).** 12 tests are excused as "known failures" by name. 3 tests pass when their setup is missing. Two error filters are too broad.
8. **Running one old generator script would undo recent work (P8).** `gen_6b.py` sits outside the chain and would wipe 0.11.3's changes to 15 jobs. Gen scripts also replace whole tuning sections.
9. **Save repair is spread over about 45 places (P9).** There are 39 "a save from before…" patches in the code, repair functions run on every load, and three systems crash on a missing key.
10. **Game rules live in the screens (P10).** The pet offer, the pause rule, the passing-time clock, item moves in the backpack and the shop's "can you buy" each sit in a view.

---

## 1. Harmful: makes bugs now, or makes new bugs likely

### P1. No one owns "where the ranger is"
- **What:** The ranger's place is spread over nine variables on GameSession: `location`, `outdoor_pos`, `interior_pos` (shared by park rooms and town rooms), `town_pos`, `in_town`, `town_inside`, `_near_place`, `door_in` and `vehicles.riding`. CLAUDE.md says five.
  - `is_indoors()` is false inside a town shop (`game_session.gd:789`).
  - `ranger_tile()` always uses the park position, even in town (`game_session.gd:836-838`).
  - 73 calls to `is_indoors()` have to be paired by hand with `not in_town`.
- **Where:** `game_session.gd:66-71`, `:184-198`, `:1630`. There are about 17 ways to move the ranger: walking (four modes), entering and leaving buildings, the gate, town rooms, the tracker #152 back door, collapse rescue, camp sleep, trail travel, vehicles, the far-site lift and wisp travel. Five other files write the position directly:
  - `vehicles.gd:209-250`
  - `far_sites.gd:557-560`
  - `year.gd:587-591`
  - `festivals.gd:166`
  - `guide.gd:127-139`, which swaps positions for a moment to work out a hint.
- **Why it matters:** Each move does a different set of follow-up jobs.
  - `travel_to` (`:4087`) and `camp_sleep` (`:3619`) send no `location_changed`. Listeners that don't hear the move include First Days, jobs' "check again" and the events log.
  - Only some moves reset the trail tracker or cancel a survey.
  - **Likely bug:** dropping an item while in a town shop makes a pile on the park gate's tile. `drop_slot` (`:4123-4146`) and `to_ground` (`:4105`) check `is_indoors()`, which is false in town, then use `ranger_tile()`, which is the gate. The player sees "dropped" (`inventory_screen.gd:351`).
  - **Guess:** the gate campfire may warm a ranger standing in town (`near_lit_fire`, `:3580`). Also, `_watch_for_finds` and `_watch_visits` run while in town (`:1250-1253`).
- **How sure:** the spread is Sure. The drop bug is Likely. The campfire is a Guess.
- **Already planned:** ROADMAP O2 (one `Place`).

### P2. GameSession's signals are a shared notice board anyone writes on, and systems write in each other's notebooks
- **What:** GameSession owns 40 signals, but 23 other files send them.
  - The count: 212 `g.message`, 37 `g.note_read`, 13 `g.choice_requested`, 4 `g.townsperson_spoke`, 4 `g.land_changed`, 4 `g.clothes_changed`, and others.
  - The heaviest senders: `far_sites.gd` 60, `year.gd` 47, `creatures.gd` 40, `regions.gd` 34.
  - Command: `grep -rnoE 'g\.[a-z_]+\.emit' scripts | cut -d: -f1 | sort | uniq -c`.
  - Files also send *other systems'* own signals: `year.gd:118,293,318,554` sends `far.changed`; `regions.gd:450` sends `jobs.spots_changed`; `gate_camp.gd:324,373,384` sends `park.changed`; `game_session.gd` sends `structures.changed` (`:6833` and others) and `first.naming_requested` (`:4414`).
  - On top of that, about 60 places write straight into another system's data. Examples:
    - `creatures.gd:464` sets energy, and `far_sites.gd:586` sets warmth, without going through Needs.
    - `wellbeing.gd` writes `needs.cap_mult` in 6 places, one of them during loading (`:1449`).
    - `bookshop.gd:597-607` changes the weather.
    - `favors.gd:540-544` edits the jobs list's private parts.
    - `first_days.gd:74-77` erases jobs.
    - `meeting.gd:65,172` writes the ledger's waits.
    - `people.gd:490,662` writes wellbeing's days off.
    - `pastimes.gd:628,749` writes people and wellbeing.
    - `game_session.gd` writes `jobs.flags`, `town.met`, `ledger.thanks_due`, `park.things`, and more (`:1285`, `:2481`, `:2721`, `:6584`).
  - There are also 14 calls into another system's private functions (`grep -rnE 'g\.[a-z_]+\._[a-z_]+' scripts`). Examples: `talking.gd:216` → `jobs._earlier_done`, and `fortune.gd:65` → `weather._main_weather`.
- **Why it matters:** When anyone can change anything, a system can't keep its own rules.
  - Setting energy directly skips Needs' limits and its "changed" signal.
  - The ledger's waits written by Meeting skip Town's cache, so a person's position can be stale (`town.gd:226`).
  - This is the "AI drift" Mark's research warned about: each new feature reached in rather than asking the owner.
- **How sure:** Sure.

### P3. Talk is 13 files with overlapping jobs
CLAUDE.md lists 8 talk files. Five more pick lines or store hearts: `people.gd`, `moose_beaver.gd`, `bookshop.gd`, `fortune.gd`, and `game_session.gd:1695-2534`. The duplicates inside:
- **Four ways to pick a line, each with its own "don't repeat" rule.** `Town.choose_line` uses a fixed 7 days (`town.gd:826`). `Talking._answer` uses tuning `talk.no_repeat_days` (`talking.gd:272`). Then there are `convo.again_line` and `balloon_line`, `talking.news_line`, `moose_beaver.line` and `game_session.grocer_line`. Sure.
- **Four routine readers ("where is this person at this hour").**
  - `Town.answer` (with plans, weather and waits)
  - `Town.routine_stop`
  - `TownCheck.stop_at/open_at` (`town_check.gd:180-205`)
  - `ledger.why_not` (`ledger.gd:151`)

  The shop hours on screen (`Town.hours`, `town.gd:170-187`) use the test-only reader and ignore storms and plans. Whether a shop is open (`is_open`) uses the real one. **The hours shown can disagree with whether the shop is open.** Sure.
- **"Evening" is defined three ways.** `convo.gd:192` starts it at 17:30. `town.gd:933` starts it at 18:00. `weird.gd:218` puts "morning" before 12:00. Lines and balloons can disagree between 17:30 and 18:00. Sure.
- **Two sources for who keeps a shop.** `places.keepers` drives `Town.is_open` (`town.gd:147`). `town_places.keeper` drives `Shops.keeper` (`shops.gd:65`) and three others. If the two tables disagree, the person at the counter and the open sign disagree. Likely.
- **Four "is a plan happening here now" checks with different time windows:** `ledger.plan_holding`, `ledger.meet_now` (`ledger.gd:547`), `Town.plan_here` (`town.gd:156`) and `slow.plan_here`. Sure.
- **Leftovers from earlier rebuilds kept alive.**
  - `meet.legacy_thanks` is copied into `ledger.thanks_due` on load (`game_session.gd:721`).
  - Slow Time's old plans are passed into the ledger (`ledger.gd:614-623`), and `SlowTime.plans` is now only a window onto the ledger's list (`slow_time.gd:27-29`).
  - Sure.
- **Memory is stored three or more times.** It sits in `talking.heard`, `talking.said`, `talking.told`, `town.heard`, `ledger.told_items` and `ledger.knowledge`. `ledger.knowledge` is never written in play: only a test calls `ledger.learn`. Two owners decide whether news is fresh (`talking.gd:478`, `ledger.gd:305`). Sure.
- **"Flags" are three stores.** `talking.flags` mixes story flags with Gazette keys. `heart_events.flags` is written by the bookshop. The first snow is tracked in both `talking.first_snow` and creatures. Sure.
- **Two "nearest person" finders and two wave systems:** `meeting.facing_person` versus `Town.person_near`, and `meeting.wave` versus `talking.wave_visitors`. Sure.
- **The gift flow is written twice.** `give_gift` (`game_session.gd:2451`) and `_give_to` (`:2781`) both hard-code "Mayor Pruitt". The ranger-name swap trick is also copied in `_talk_today` and `_chat` (`:1998-2004`, `:2325-2344`). Sure.
- **Hearts are kept in three places with three rule sets:**
  - townsfolk in `town.gd:33`
  - creatures in `creatures.gd:30`
  - the pet in `pet.gd:22`, capped by a bare `10`

  Gift history is split over `people.gd`, `town.gd:36-38` and `moose_beaver.gd:27`. Sure.
- **Already planned:** ROADMAP O4 (one talk pipeline).

### P4. Broken paths hidden inside the talk files
These look like features that work, but in play they can't be reached or they misbehave.
- **Invitations have no way in during play.** `slow.invite`, `invite_options`, `ask_time`, `book_later`, `keep`, `plan_here` and `game_session.invite_days` (`:2159`) are called only from tests (`tests/test_town_engine.gd:93-96`, `tests/test_talking_s45.gd:53-55`). The pick list still lists the "invite" and "invday" kinds (`choice_screen.gd:112`). Meanwhile the ledger still re-checks and moves plans every day. Sure, by grep across `scripts/`.
- **A moved plan gets stuck.** `ledger._move` sets a plan to "moving" (`ledger.gd:219`). The only code that answers it (`answer_move`) is test-only, and the plan is silently dropped the next morning (`slow_time.gd:305-309`). The ledger's own header (`:10-11`) promises this never happens. Sure.
- **Gus never hands over his mystery pieces.** Asking Gus saves `gus_later` and stops (`weird.gd:355-357`). `gus_line()` (`:362`) is the only code that delivers the piece, and nothing calls it. If a mystery needs that piece, it can't be solved. Sure that the call is missing; how bad it is depends on the spoiler data.
- **`_piece_from` always returns empty.** It shows the piece as a message, then returns "" (`weird.gd:315`). So `slow_time.finish` (`:202-204`) never adds the piece to the Spend-time text. Sure.
- **Reading the talk list deletes a reminder.** Building a person's talk list calls `favors.note_down_line`, which erases `taken_down[person]` (`favors.gd:391`, via `ledger.gd:425`). The list is built twice per talk (`game_session.gd:1946` and `:1989`), so "my note came down" can be used up before the player sees it. Sure.
- **More functions with no callers, leaving state that is written and never read:** `talking.told_news_today` (so `news_day` is write-only), `favors.put_out_lost`, `meeting.sign_reason`, `convo._one_default`, `bookshop.return_borrowed` (so borrowed books never come back) and `slow.missed_hour_line`. The old Talking menu (`talking.menu`, `ask_options`, `tell`, `tell_options`) and the "?" odd-sign chain (`talking.odd_lines`) are kept only for tests. Sure.

### P5. Five progress systems, seven "is it open?" checks
- **What:** Steps and progress are tracked five separate ways:
  - jobs: `spots_done`, `unlocks`, travel, counts (`jobs.gd`)
  - far sites: per-creature steps stored as creatures' facts (`far_sites.gd:67-74`, `:352-410`)
  - year: pages and clues (`year.gd:21-23`)
  - regions: reached areas, tarn pages, sap and hum counters (`regions.gd:123`)
  - structures: repair steps (`structures.gd:57-91`)

  Small facts sit in three stores: `jobs.flags`, `year.flags` and creatures' facts. Whether a place is open or reachable is asked seven ways:
  - `sites_open` and `site_reached` on GameSession
  - `structures.is_open`
  - `jobs.spot_open` and `jobs.travel_open`
  - `regions.is_reached` and `walled_off`
  - `far_sites._open_far_sites`
  - `world.is_blocked`
  - `vehicles.land_state`
- **Copies inside it:**
  - Region income (`regions.gd:604-631`) is a near line-for-line copy of far-site income (`far_sites.gd:1087-1148`). Only the far-site copy guards against paying twice in one day (`:1092`).
  - The shelter list is written out three times (`year.gd:16`, `far_sites.gd:786`, `year.gd:363`). At `year.gd:363`, "hollow_giant" ends up in the list twice, so the wandering sign favours it.
- **Why it matters:** Two checks can disagree. For example, `walled_off` depends on `is_reached`, while the walls themselves come from `sync_blocks` (which depends on `spots_done`). Each new site type adds a sixth way. This is also the "typed steps" work CLAUDE.md says Jobs owns.
- **How sure:** Sure for the duplication. The double-pay is a Guess (it only happens if morning runs twice). The shelter duplicate is Sure; that it's unintended is Likely.

### P6. The order of loading a save changes the result
- **Old-save job conversion runs too early.** `jobs.from_dict(…, older)` (`game_session.gd:714`) works jobs out from the world (`jobs.gd:242-262`). At that point the far bank, vehicles, year and regions haven't loaded yet; they load at `:741-746`. Steps that depend on them can be wrongly marked done or not done, and paid. Likely.
- **Loading jobs wakes regions before regions has loaded.** `jobs.from_dict` sends `spots_changed` (`jobs.gd:226`). `regions._on_spots` hears it (`regions.gd:160-168`) and can show "reached" or set a report day, all before `regions.from_dict` runs. Likely.
- **`year.catch_up()` runs on every load**, not just old ones (`game_session.gd:745`, `year.gd:1124`). The same is true of `favors.repair()` (`:765`), `jobs.sync_blocks()` (`:747`), `gate_camp.apply_ground` (`gate_camp.gd:127`) and `park.gd:364`, which changes the world's ground while loading. Sure.
- **Wellbeing changes Needs while loading** (`wellbeing.gd:1449`), so it depends on Needs loading first. Sure.
- **Why it matters:** A save can come back different from how it was left, and the fault moves whenever someone reorders `from_dict`. ROADMAP O5 (save v3) should fix the order once.

### P7. The test safety net has holes
- **12 tests are excused by name** in `tests/known_failures.json`, all tagged tracker #174 ("7 old tests", which now covers 12). The match is by test name only (`run_tests.gd:83`, `run_tests.py:198-199`), so *any new failure* in those 12 tests is also excused. The excused areas are the town engine (4), talking (4), choices (3) and badges (1). Sure.
- **3 tests pass when their setup is missing:** each does `t.check(true…); return` (`test_phase5b.gd:158`, `test_talking_s23.gd:122`, `test_talking_s1.gd:159`). Sure.
- **Error filters are too broad.** `tests/known_noise.txt` ignores any line containing `leaked` or `Parse JSON failed`, in every test. `Parse JSON failed` was meant for one broken-save test, so a real content-parse error elsewhere would be hidden (`run_tests.py:133`). Likely.
- **Godot's import step output is thrown away** and its exit code ignored (`run_tests.py:184`). Sure.

### P8. Running one old generator would undo recent work
- **`gen_6b.py` sits outside the chain.** It deletes and rewrites every row tagged `_6b` (`gen_6b.py:443`). 15 rows in `jobs.json` carry both `_6b` and `_sj_edit`, the 0.11.3 Site Jobs changes (checked with a short read-only Python count). The README still tells you to run it (`README.md:831`). `gen_6c.py` works the same way for furniture, items, recipes, structures, text and town_places. Sure.
- **`gen_0117.py` sits outside the chain** and would put back the old `sign_means_*` text that `gen_fixes_01033.py:27-30` fixed. Sure.
- **Gen scripts replace whole tuning sections:** `gen_talk.py:548-551` (favors, meet, talk, slow), `gen_hester.py:285` (hester) and `gen_dialog.py:348` (dialog). A hand-tuned number in those sections is lost on the next chain run. CLAUDE.md warns about rows but not about tuning. Sure.
- **Some tables are rewritten whole:** `gen_7a_lines` rewrites wellbeing_lines and weekly_quotes; `gen_7b` rewrites wellbeing_activities, ranger_books, hobbies and reader_tastes. Sure.
- **The docs are stale.** `README.md:201` says gen_hollowpine tops the chain; it is `gen_site_jobs.py`. `ROADMAP.md:29` says 19 scripts; the chain has 25 links. Sure.
- **Already planned:** ROADMAP O1 retires the chain.

### P9. Save repair is spread through the code
- **What:** There is one proper upgrade step (`save_system.gd:95`, version 1 → 2). Everything since then is patched inside each system's own loading code:
  - 39 comments that say "a save from before…" (`grep -rniE 'save (made )?from before|older save|old save' scripts | wc -l`), 12 of them in `game_session.gd`.
  - Repair functions: `favors.repair()` (`favors.gd:731`), `ledger._repair_knowledge` (checked on *every* `knows` call, `ledger.gd:295`, `:338`), `year.catch_up`, `first.legacy_start`, `home` LAYOUT<2 (`home.gd:575`), and the pencil purge (`game_session.gd:632`).
  - "Saved numbers come back as decimals" is fixed three different ways: `jobs.gd:197-209`, `year._whole` (`:1081`), and `creatures.gd:1243`.
  - 1,671 `.get(key, default)` guards (`grep -rcE '\.get\([^)]*,' scripts`). Many are fine, but in `from_dict` they hide which keys a save must have.
  - About 96 `== null` checks. Many guard systems the code itself says always exist (`talking.gd:601`, `town.gd:157,249`, `park.gd:158`, `wellbeing.gd:163`), which hides unclear set-up order.
- **The opposite problem:** `needs`, `clock`, `weather`, `structures` and `map_state` read keys with no guard, so a partial save crashes in those five places only.
- **Possible lost data:** `jobs` doesn't save `cards`; they are cleared on load (`jobs.gd:172`, `:221`), so a waiting season card may vanish on save and reload. Guess.
- **Why it matters:** No one can say what a valid save looks like, so ROADMAP O5 (save v3) has about 45 places to read first.
- **How sure:** Sure, except the cards (Guess).

### P10. Game rules live in the screens
- **`main.gd`:**
  - It decides when the pet is offered and sets `pet.offered` (`:1525-1527`).
  - It keeps its own list of confirm kinds; a new kind silently breaks, which has happened before (`:1232-1234`).
  - It pauses the clock while a menu is open (`:1498`) and decides the order of the season, year and weekly pages (`:1508-1513`).
  - It writes about 12 GameSession fields directly (for example `:423`, `:1024`, `:1192`, `:1349`, `:1540`).
- **`vignette_screen.gd:129-177`** runs the passing-time clock (`pastimes.tick()`) from the screen, so tests have to copy that loop.
- **`inventory_screen.gd:198-200`, `:471`, `:599-606`** moves items between inventories itself and decides "backpack full".
- **`journal_screen.gd:94-99`**: closing the page finishes a game step (`year_page_due = false`).
- **`shop_sheet.gd:176-187`** re-checks whether you can afford something instead of asking Shops, so the two can disagree.
- **`scene_player.gd:128,135`** runs heart-event effects from a view.
- **Why it matters:** The tests drive GameSession without screens, so these rules go untested, and a rule changed in one place stays old in the other.
- **How sure:** Sure. The shop disagreement is Likely.

---

## 2. Medium: costs time and invites mistakes

### P11. The data check covers only half the tables
`check_data.py` checks 57 of 111 tables; its own list stops at `town_favors` (`check_data.py:13`). The 54 newer tables get no reference check, for example "does this item id exist". Duplicate ids are still caught by `content.gd`. Sure.

### P12. The calendar is worked out in several places
- The weekday is worked out three ways: `clock.gd:50`, `town.gd:130` and `park.gd:98`. The park's version uses tuning `money.week_days`, so changing that number would split them.
- The moon, calendar events and auroras live in `creatures.gd` (`:120-190`, `:1136-1183`).
- `wildlife.gd:99` and `park.gd:867` read sunrise and sunset themselves instead of asking Daylight.
- The park keeps a second clock, `sim_day`/`sim_minute` (`park.gd:50-51`).
- **How sure:** Sure.

### P13. Things held outside the shared item box
`far_sites.post`, `food.deliveries` and `wardrobe.spare` hold items in their own lists, with no limits and no "changed" signal (`far_sites.gd:30`, `food.gd:26`, `wardrobe.gd:12`). The "pack, else the station chest" hand-over is copied six times, with two different spellings of the station: the literal `"ranger_station"` (`meeting.gd:231`, `slow_time.gd:441`, `heart_events.gd:213`) versus `Home.STATION` (`bookshop.gd:397`, `moose_beaver.gd:176`). Sure.

### P14. Messages reach the screen five ways
The five ways are:
- the HUD message plate (a feed with history)
- the job toasts (a second feed with its own tuning)
- HUD's own toast queue (no limit, no history, fixed 4 seconds, `hud.gd:54-57`, `:308-328`)
- balloons
- `main.gd`'s dialog box

`message_feed.gd:3` claims to be the one way. **Likely bug:** the pickup toast always shows the "new idea" heading (`hud.gd:325`, fed from `main.gd:155`). The debug panel also sends about 32 debug messages through the player's channel. Sure for the duplication; the wrong heading is Likely.

### P15. Debug code mixed into game rules
- `crew_repair` (`game_session.gd:7486`) is a real morning rule, called from `park.gd:2308`. It finishes repairs with `structures.debug_complete_step`.
- 55 `debug_*` functions sit inside GameSession, plus more in wellbeing, jobs and structures.
- The debug panel's "Load test failure" (`debug_panel.gd:86`, `:488-496`) loads a save without refreshing the views. A bot failure can then look like a different bug. Likely.
- The debug panel also writes state directly (`:68-69`, `:214`, `:313`, `:323`).
- **How sure:** Sure.

### P16. Very large files (line counts)
| File | Lines | What it mixes |
|---|---|---|
| `scripts/game/game_session.gd` | 7,519 | Wiring plus about 20 other systems' jobs (camp, chopping, land, travel, piles, crafting, signs, sites, surveys, forage, sleep, town talk, three routers, 55 debug functions) |
| `scripts/park/park.gd` | 2,776 | About ten park sub-jobs |
| `scripts/game/jobs.gd` | 2,676 | About 40 state fields; `check` is 131 lines and `candidates` 121 |
| `scripts/game/main.gd` | 1,573 | Screens plus rules (P10) |
| `scripts/needs/wellbeing.gd` | 1,470 | |
| `scripts/living/creatures.gd` | 1,251 | Creatures plus the moon and calendar |
| `scripts/game/far_sites.gd` | 1,234 | |
| `scripts/town/town.gd` | 1,170 | |
| `scripts/game/year.gd` | 1,137 | |
| `scripts/world/world_view.gd` | 1,125 | |

Command: `find scripts -name '*.gd' | xargs wc -l | sort -rn`. Already planned: ROADMAP O3 splits `game_session.gd`.

### P17. Numbers in code that belong in tuning
Rule numbers written straight into code, so Mark can't tune them. The worst clusters:
- **`regions.gd:24-36`.** The whole region system has no tuning: slot counts, 5 hide days, supply caps, 14 sap days, boil amounts and times, 4 maples. Also `17*60` at `:384`.
- **`year.gd`.** The page threshold 4 (`:200`), the status formula (`:269`), stall and B&B hours 480/960/1080 (`:645`, `:687`), and badge counts 9 and 4 (`:1060`, `:1066`).
- **`far_sites.gd`.** Reach distances 5-12 tiles and the 2-day lost-visitor limit (`:1090`).
- **`bookshop.gd`.** Hester's heart gates 2 and 6 (`:495`, `:525`, `:609`), a 50% hint chance (`:567`), the default price 20 (`:92`).
- **`creatures.gd`.** `minute >= 1080` (`:444`), the bell every third day (`:464`), `today() + 28` (`:981`).
- **`town.gd`.** The fixed 7-day no-repeat (`:826`) and Pip's curfew 720 (`:321`). `town_check.gd:122` has a different dusk for Pip (`17*60`).
- **`slow_time.gd`.** Depth thresholds 3/6 (`:137`, `:144`).
- **`game_session.gd`.** Gate reach 0.4/1.2/3.5 (`:1762`), the gate default `[2,1442]`, which also appears in `park.gd:76` and `creatures.gd:282`, and the floorboard at `[8,9]` (`:331`).
- **HUD timings.** Message life (`hud.gd:372`) and toast seconds (`:57`). `message_feed.gd:16-21` repeats the `messages.*` tuning values as fallbacks.
- **`world_data.gd:157`.** Which grounds are solid (`SOLID_GROUNDS`).

Sure (they are in code). Whether each one should be tunable is Mark's call.

### P18. Two kinds of drawing code and three kinds of screen
- `const TILE := 16` is written in 12 files.
- `world_view.gd:622-636` and `town_view.gd:174-200` pick ground tiles by different rules, so town and park ground can drift apart.
- Five pages use `Sheet`. `clipboard_screen.gd:15-17` copies Sheet's frame values by hand, and inventory, journal and map rebuild the frame too. `ChoiceScreen` is a third style, and `main.gd` builds a fourth set inline (dialog, pause, options; `:382-404`, `:485`, `:514`).
- `menu_open()` has to list 20 flags (`main.gd:978`).
- **How sure:** Sure. ROADMAP O6 (screen stack).

### P19. The content database is bypassed
`forage.gd:53` reads `data/world/forage.json` itself, using WorldData's private folder name. `town.gd:51` parses `town.json` with no check, so a bad file crashes. Sure.

---

## 3. Low: tidy-up for the overhaul phase

### P20. Special cases for one id, and tracker patch notes
- **The station's name is written out by hand about 40 times.** `"ranger_station"` appears 25 times in `game_session.gd` and more in jobs, far_sites, year, regions, guide and the town files, even though `Home.STATION` exists.
- **People's ids appear inside rules:**
  - "pip": `talking.gd:327`, `town.gd:316`, `slow_time.gd:376`
  - "lyle": `meeting.gd:168-180`
  - "gord": about 24 times in `creatures.gd`
  - "hester", "esme", "agnes", "wren", "gus", "rosa" and "teo"
- **Place ids appear inside rules:** "static_tower", "test_cabin" and "fallen_trunk" (`game_session.gd:3175`, `:3235`, `:3391`).
- **148 comments cite a tracker number or "(#NN)":** 48 in `game_session.gd` and 17 in `jobs.gd`. Each marks a patch made in place. They are a map of where workarounds are.
  - Command: `grep -rnoE 'tracker #[0-9]+|\(#[0-9]{2,3}\)' scripts | wc -l`.
- **How sure:** Sure.

### P21. Dead code, unused data, unused signals
- **Scripts:** `scripts/ui/ranger_portrait.gd` (85 lines) is used nowhere (checked by `grep -rn RangerPortrait`).
- **Functions never called** (checked by grep over `scripts/` and `tests/`; calls made by name as a string were not ruled out):
  - `game_session.gd`: `_gift_tip` (`:2379`), `craft_chest` (`:4223`), `learn_hint` (`:4546`)
  - `jobs.gd`: `note_down` (`:1547`), `take_card` (`:2251`)
  - `far_sites.gd`: `tune_half_end` (`:994`)
  - `park.gd`: `job_extra_lines` (`:2699`)
  - `wildlife.gd`: `flower_open` (`:667`)
  - `pastimes.gd`: `done_now`, `reading_share`
  - `wellbeing.gd`: `heart_tip`, `talk_short`
  - `art.gd`: `clear_cache`
  - `music.gd`: `current_file`
  - `choice_screen.gd`: `highlighted_id`
  - `map_screen.gd`: `_draw_legend_and_name`
  - `scene_player.gd`: `has_actor`
  - plus the talk functions in P4
- **Old paths left behind:**
  - The choice screen's workbench path (`choice_screen.gd:270-298`), replaced by MakeSheet.
  - The old three-area fallback in `areas.gd:16`, `:49-73`.
  - `game_session._on_ran_out`, which is an empty stub (`:1328`).
- **Content tables nothing reads:** `invite_first`, `overheard_chatter`, `row_choices` (from the Dialog Rework) and one spoiler table. All four are loaded on every start.
- **Signals nobody listens to:** 8 (see the System Map's signal summary).
- **How sure:** Sure for the grep results; Likely that they are truly dead.

### P22. Player-facing words written in code
Most text correctly goes through the `text` table (`grep` found only 8 English strings set directly, all in debug code). The exceptions the player can see:
- **Money is shown two ways.** It is `"$%d"` in `far_sites.gd:919,923,1108` and `regions.gd:610,619`, but `"%dg"` elsewhere (`year.gd:701`, `game_session.gd:6757`).
- **Names written into code:**
  - "Mayor Pruitt" (`game_session.gd:2455`, `:2822`)
  - "Ranger " + name (`:1593`)
  - "Dusk River Park" (`content.gd:75`, `first_days.gd:16`)
  - "Dusk River" (`naming_card.gd:97`)
- **Time and lists:** "am"/"pm" (`clock.gd:130-134`), and ", " list joins in jobs, far_sites and regions.
- **How sure:** Sure. This waits for Phase 7 polish, but the "$" versus "g" mix is a design question now.

### P23. Unseeded dice
`moose_beaver.gd:288` calls `rng.randomize()`, and `shops.gd:357` uses an unseeded roll. Everything else uses the save's seed. Replays and tests may not repeat. Likely.

### P24. One-off scripts and stray files
- **One-off tools:** 20 `tools/cut_ar*.py` (each used once) and about 85 one-off `tests/support/probe_*` and `screenshots_*` scripts.
- **Untracked files:** 81 untracked `.uid` files (`git status --porcelain tests/`). Two of them have no script left: `tests/support/probe_0117b.gd.uid` and `tests/_probe_ford.gd.uid`.
- **A tracked file with no source:** `tests/test_case.gd.uid` is tracked, but its script moved to `support/`.
- **Placeholder makers:** `region_placeholders.py` and `site_jobs_placeholders.py` are not run by `make_placeholders.py`, so a fresh placeholder build misses them.
- **How sure:** Sure. Low harm.

---

## 4. Older talk rules still running under Town Talk

Added 17 Dec at Mark's request. `docs/Town Talk Spec.md` (0.10.39) says it is the one set of talk rules. Its "Which document wins" table retires parts of five things:
- the Talking and Favors Spec
- the Town Engine Spec
- the Dialog Rework Spec
- the lab's Townsfolk Talk Spec (0.10.36)
- Simple Talk (0.10.38), together with the patches from 0.10.29 to 0.10.35

It also lists what stays "off for now". Each rule below was checked against today's code. The patches came from `git log --oneline`: 0.10.27 a339d2b, 0.10.28 132642f, 0.10.29 0c43c16, 0.10.32 f57e01b, 0.10.33 35e1a61, 0.10.34 a08af43, 0.10.35 298bcce, 0.10.36 3dbe4e3, 0.10.37 ec6dcad, 0.10.38 a312ec3, and Town Talk itself, 0.10.39 bc0acfe.

**Status words:**
- **Overridden:** Town Talk replaced it. Old code or data may be left behind, but it decides nothing in play.
- **Half:** Town Talk replaced the front of it, but old code underneath still shapes an outcome.
- **On its own:** the old rule still decides something, and Town Talk either says nothing about it or says the opposite.
- **[DR]:** the rule comes from the **Dialog Rework**, which Mark's tags say is to be retired. Most of the Dialog Rework's code lives in `scripts/town/convo.gd`, `scripts/ui/balloon_layer.gd`, the Topics page in `scripts/ui/social_screen.gd`, and the talk kinds in `scripts/ui/choice_screen.gd`.

**Totals:** 27 older rules found. 5 still decide something on their own (T7, T8, T9, T14, T26). 7 are half overridden (T2, T6, T15, T18, T20, T23, T27). 14 are fully overridden, though most leave code or data behind. 1 is kept by Town Talk but broken (T13). Of the 27, 4 come from the Dialog Rework (T4, T20, T21, T22), and a 5th (T23) is Dialog Rework code that Town Talk keeps.

### Still deciding on their own

| # | Older rule (from) | Where it still runs | Status | How sure |
|---|---|---|---|---|
| T7 | **Station visit** (Phase 7c "have a friend over"). Town Talk keeps the station invite but changes it: a visit is a plan in the ledger, a visit that can't happen leaves a note, and it pays 40 friendship. | `pastimes.gd:183-184`, `:291-292`; `people.gd:420-427`. It pays `people.host_points` = 20. `people.gd` never calls the ledger, so the visit doesn't hold the guest's time and leaves no note. | **On its own.** The old 7c rule still decides the amount and the timing. The spec asked the lab to report the value so Mark could choose. | Sure |
| T8 | **Townsfolk invite the ranger** (Phase 7c). Each morning a friend may invite the ranger to fishing, a picnic and so on, and accepting pays 30. | `people.gd:161` (`_invite`, every morning), `:311-344`, `:395-401` (`people.invite_points` 30). | **On its own.** It isn't on Town Talk's "What speaks" table or its five friendship sources. Whether Mark meant to retire it is unclear, because Town Talk's scope only covers talk. | Sure that it runs |
| T9 | **Postcards** (Talking and Favors, stage 4). Town Talk lists "postcard lines" as off for now. | Still reachable from the post office counter's list (`game_session.gd:6810-6812` → `send_postcard` `:2503`). Each card delivered pays friendship (`slow_time.gd:479`, `slow.card_loved`/`card_liked`). | **On its own.** Switched off in the spec, live in the game. | Sure |
| T14 | **Odd things** (Talking and Favors, stage 5, `weird.gd`). Town Talk: "odd things and Gus's weird line" are off for now, and when they return every odd line must carry a place condition. | The talk-side odd lines are dead (`talking.gd:599-630`, no callers). But `weird.update` runs every second while playing (`game_session.gd:962` → `weird.gd:60-75`). It "witnesses" oddities that fit the time, weather and place, posts them as messages, adds topics and gives mystery pieces (`weird.gd:141-156`). The same happens on entering a room (`game_session.gd:1845`), meeting Esme (`:2340`), and at the board, the mailbox, a reading and a favor's end. | **On its own.** Odd messages still appear in town. This is the same family as the "cat on the street" play-test bug. | Likely. Mark decides whether "odd things" in the spec meant only what townsfolk say, or these messages too |
| T26 | **Friendship from more than Town Talk's five sources.** The five are chat 20, gift, favor reward, station visit 40 and introduction 20 ("nothing else gives any"). | The five are in place: `town.gd:745`, `town.gd:1030`, `jobs.gd:1857`, `people.gd:426`, `meeting.gd:234`. Other sources still pay: Hester's errands (`bookshop.gd:682-687`), postcards (T9), townsfolk invitations (T8), and the station visit at 20, not 40 (T7). A first meeting pays both the chat's 20 (`_chat` → `town.talk`, `game_session.gd:2332`) and the introduction's 20 (`meeting.gd:234`). | **On its own.** Festival judging and heart-event steps also pay (`festivals.gd:394,420`, `heart_events.gd:195`), but Town Talk leaves those to their own specs. | Sure for the list. The first-meeting double pay is a Guess about what was intended |

### Half overridden: Town Talk on top, old rule underneath

| # | Older rule (from) | Where it still runs | Status | How sure |
|---|---|---|---|---|
| T2 | **Ask about** (Talking and Favors; also a Dialog Rework slot). Retired as a choice in talk. | A favor's "talk to" step that has a topic still shows as "Ask about X" in the row (`talking.gd:192-199` via `convo.gd:131`). Picking it runs the old `talking.ask` (`game_session.gd:2263-2266`), which first calls `weird.on_ask` (`talking.gd:228`). That counts asks toward starting mysteries and holds back Gus's pieces (T15). | **Half.** Town Talk allows a favor's own exchange in the row, but it arrives through the old Ask-about machinery, with Ask-about's side effects. | Sure |
| T6 | **Someone comes to tell you a plan moved** (Town Engine: "people coming to find you with a sign about a plan"). Town Talk: a moved plan leaves a note. | `ledger.recheck` runs every morning (`slow_time.gd:311`). `_move` marks the plan "moving", and posts a note only if the ranger is out of town (`ledger.gd:216-227`). The answer (`answer_move`) is test-only, and the plan is dropped the next morning (`slow_time.gd:305-309`). The header comment at `ledger.gd:199-200` still promises a heart sign. | **Half.** Company favors use Town Talk's own path (`check_meets`). This old path still runs for any other plan, which can now only come from an old save. | Sure |
| T15 | **Gus's weird line** (Talking and Favors, stage 5). Off in Town Talk. | Asking Gus a topic still saves `gus_later` and holds the piece back (`weird.gd:355-357`). The line that hands it over, `gus_line` (`:362`), is never called. | **Half.** The hold-back still runs and the delivery is off, so the piece is never given. | Sure |
| T18 | **Pastime moments and gift tips** (Phase 7b). Off in Town Talk. | Gift tips are dead (`_gift_tip`, `game_session.gd:2379`, no callers). But every gift still records a journal moment (`pastimes.moment("gift")`, `:2461`, `:2819`). | **Half.** It feeds the evening journal, not talk, so it's low harm. | Sure |
| T20 | **[DR] Gifts by holding an item.** Town Talk: C on a townsperson does what X does, and gifts go only through Give…. The bouquet is "given through Give… like any gift, accepted only at 8 hearts". | C now talks (`game_session.gd:2757-2760`). But the old held-item path, `_give_to` (`:2781-2830`), still holds three rules that can't be reached for townsfolk any more: **the bouquet** (`life.give_bouquet`), **lending a book** (`pastimes.lend`), and **taking a board favor by handing over its thing** (`favors.take_for`, tracker #60). Give… uses `town.give` instead (`:2451`), and the bouquet's kind, "romance", isn't in `town.giftable_kinds` (tuning), so it never shows under Give…. | **Half.** **Likely blocker:** in play no bouquet can be given, so dating can't begin. Book lending to townsfolk and its friendship are gone too. | Sure from reading the code (`grep -rn give_bouquet scripts` finds only `_give_to`); not seen in play |
| T23 | **[DR] Parts Town Talk keeps:** again lines, the two-answer reply, wave balloons, Spend-time beats for company-favor scenes. | `convo.gd:173-257`. The again line's own "evening" starts at 17:30 (`convo.gd:192`), but Town's line rule starts it at 18:00 (`town.gd:933`). Cancelling a scene still says the Dialog Rework's `dr_spend_left` (`game_session.gd:2047`). | **Half.** Town Talk owns these rules, but the code is still the Dialog Rework's, with its own time rule. These parts need a new home when the Dialog Rework is retired. | Sure |
| T27 | **Who keeps a shop** (Town Engine "shops open from their keepers", and the Town Talk wave rule "someone due at work doesn't stop"). | The wave's "due at work" reads `town_places.keeper` (`meeting.gd:79`), but shops open from `places.keepers` (`town.gd:147`). | **Half.** It's the same rule read from two tables (see P3). | Likely |

### Kept by Town Talk, but broken

| # | Rule | Where | Status | How sure |
|---|---|---|---|---|
| T13 | **Favor reminders** (0.10.32, kept by Town Talk), including "the note came down". | `ledger.gd:422-445`. Working out the list erases the "note came down" line (`favors.gd:391`), and the list is worked out twice per talk (`game_session.gd:1946`, `:1989`). | Kept, but can be used up before it's shown (P4). | Sure |

### Overridden: decides nothing now, but leaves things behind

| # | Older rule (from) | What is left behind | How sure |
|---|---|---|---|
| T1 | The six-choice talk menu (Talking and Favors) | `talking.menu`, `ask_options`, `tell_options` (`talking.gd:75`, `:156`, `:421`), kept for tests only | Sure |
| T3 | Tell about and stories (Talking and Favors) | `talking.tell` (`talking.gd:432-445`) has no caller in play. Its friendship (`talk.story_points`) can't be earned | Sure |
| T4 | **[DR]** Asking from the notebook's Topics page ("Something else…") | The signal `topics_for_asking` (`game_session.gd:42`) is never sent. Its wiring in `main.gd:148-150`, `social_screen.gd:18`, `:205-214`, and `ask_from_notebook` (`game_session.gd:2122`) can't be reached | Sure |
| T5 | Spend time and invitations from talk (Talking and Favors, Town Engine) | `slow.invite`, `invite_options`, `ask_time`, `book_later`, `keep` and `game_session.invite_days` (`:2159`) are called only by tests. The daily re-check still runs over old plans (see T6) | Sure |
| T10 | The personal question at introductions (Talking and Favors) | Only the name is asked now (`meeting.gd:195-210`). Old answers (`meet.answers`) are still saved (`meeting.gd:262`) and read by talking | Sure |
| T11 | People walking over to the ranger (Talking and Favors, Dialog Rework) | Gone. Four tuning values are left unread: `meet.come_reach_tiles`, `busy_seconds`, `busy_free_slots`, `arrival_quiet_seconds` (the tuning note says so) | Sure |
| T12 | The four signs (Talking and Favors); the "..." sign (0.10.36); the news sign coming down after one item (0.10.33); the old sign tip (0.10.34); "signs first, all at once" (0.10.35); "a sign is talked through before a held gift" (0.10.29) | One "!" worked out from the list (`meeting.gd:126-131`), and one tip (`game_session.gd:2429-2435`). Left behind: `talking.told_news_today` (`talking.gd:532`, no callers, so `news_day` is written and never read), and `_sign_heard` (`game_session.gd:213`, declared and never used) | Sure |
| T16 | Memory lines in talk (Talking and Favors) | `talking.memory_line` is test-only (`talking.gd:578`). A different memory line lives on in the wellbeing evening cues (`wellbeing.gd:1102`), outside talk | Likely |
| T17 | Missed-invitation and porch-gift thank-you lines (Phase 7c, "missed-plan lines" in the off list) | `people.on_talk` (`people.gd:289-304`) has no caller. Nothing replaced it: a gift left on a doorstep is never thanked and never pays friendship, and `missed` and `left_gifts` keep growing in the save | Sure |
| T19 | Borrowed books going back (Hester) | `bookshop.return_borrowed` (`bookshop.gd:404`) has no caller, so books Hester lends never come back | Sure |
| T21 | **[DR]** "Ranger!" calls, overheard chatter, passing hellos | Nothing makes them any more. Left behind: the balloon's `call` field (`convo.gd:25`, `:267`, `:288`), and the tables `overheard_chatter`, `invite_first` and `row_choices`, which are loaded at every start and never read | Sure |
| T22 | **[DR]** Three choices at most, the Ask-about slot, the situational slot | The row is Town Talk's four (`convo.gd:90-107`). Left behind: `MAX_CHOICES` and `_one_default` (`convo.gd:17`, `:111`, unused); 11 retired talk kinds in `choice_screen.gd:112-113` (ask, tell, invite, invday, askl, spendlater, invl, invok, move, spendm, intro_q); and the note "the talk row can hold up to five" (`:116`) | Sure |
| T24 | "Anything else?" and the old queue order (Town Engine) | Gone. `ledger.LIST_ORDER` (`ledger.gd:361`) describes the new order but is never read | Sure |
| T25 | The Simple Talk switch (`talk.simple`, 0.10.38) | Fully removed: no `simple` key in tuning, no `gen_simple_talk.py` (checked with grep and `ls tools`) | Sure |

**What to decide in step 4:**
- **T20, the bouquet.** This looks like a blocker under the freeze rules, because romance can't start.
- **T7 and T26, friendship numbers and sources.** Town Talk already asks Mark to choose the station-visit value.
- **T8, T9 and T14: retire or add?** Retire them, or add them to the "What speaks" table.
- **Where the Dialog Rework's kept parts go (T23)** before `convo.gd` is retired.

---

## What was checked, and how

- **Six read-only search passes** covered `scripts/town`, `game_session.gd` + `main.gd`, the rest of `scripts/game` + buildings/items/map, park/living/needs/time/core/save, ui/world/debug, and tools/tests/data.
- **Top claims checked again by hand:**
  - the talk-list reminder erase (`favors.gd:387-391`, `ledger.gd:425`)
  - invitations having only test callers (`grep -rn 'slow\.invite\|invite_options\|invite_days' scripts tests`)
  - `gus_line` having no callers
  - `_piece_from` returning ""
  - the town drop path (`game_session.gd:830-838`, `:4105-4146`)
  - the toast heading (`hud.gd:325`)
  - the 15 `_6b` + `_sj_edit` job rows
- **Not done:** no game was run, so every "Likely bug" above is from reading the code only. No spoiler file was opened. Spoiler tables are named, never described.
