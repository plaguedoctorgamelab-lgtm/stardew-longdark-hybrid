# Strange Ranger: status

The single source of truth for where the game stands. The lab rewrites it at the end of every session. Read-only page on the home network: **http://192.168.50.209:8090** (or **http://astroboy:8090**).

## At a glance

| | Now |
|---|---|
| Milestone | **M1: Foundation**, from 18 Dec 2026. **M0 signed off by Mark 18 Dec** |
| Overhaul | **O1 one content pipeline: done** (18 Dec, 0.11.15 to 0.11.21), in **4.5 of 5 lab days**. Tuning #190/#191 done (0.11.22). **O3 Split GameSession specced (19 Dec): estimate 17 lab days in three parts** (O3a D3 4.5, O3b routers 6, O3c the rest 6.5), each with its own time box. **Approved by Mark 19 Dec.** O3a done 19 Dec (2 of 4.5 lab days); its check build played by Mark 20 Dec: fine. **O3b built 20 Dec** (b1 to b4, 3.5 of 6 lab days); its check build 0.11.31 played by Mark 20 Dec: all four checks passed. **O3c started 20 Dec** (6.5 lab days; ask at 9.75): c1 done in 0.11.32 and 0.11.33 (eleven new owners; #179 and #180 fixed); c2 done in 0.11.34 (GameSession 1,485 lines); c3 done in 0.11.35 (D2 at zero); c4 done in 0.11.36 (D1 at zero). **O3 done** (9.5 of 17 lab days; check build 0.11.36 played by Mark 20 Dec: all five checks passed). **O4 One conversation pipeline specced 20 Dec: estimate 12 lab days in three parts** (O4a one rule set 3.5, O4b one pipeline 5, O4c friendship, odd things, no names in code 3.5); **approved by Mark 20 Dec**. #197 fixed as a blocker (0.11.37: the Hum Stones could not be mapped); #199 is the First Days cap, not a bug; a held site job's notice now says it waits (0.11.38, #199, Mark said yes). **O4a started 20 Dec** (3.5 lab days; ask at 5.25): a1 done in 0.11.39 (the old talk rules' leftovers deleted, D9; a test finds none left); a2 done in 0.11.40 (the half-overridden rules: a favor's talk step has its own path, one keeper source, one evening; the doubled "the" fixed); a3 done in 0.11.41 (#200 Hester's delivery can be done, #177 her evening in her flat, #181 no library talk). O4a built, 3 of 3.5 lab days; check build 0.11.41 emailed 21 Dec; Mark (21 Dec): start O4b, he plays the O4b build for both. **O4b started 21 Dec** (5 lab days; ask at 7.5): b1 done in 0.11.42 (one reader, one plan check, one finder, one wave; hours shown match the open sign); b2 done in 0.11.43 (one list per talk, one picker, one memory, one invitation system; again lines don't repeat); b3 done in 0.11.44 (talk in three files, row choices as actions, one gift flow). **O4b built, 3.5 of 5 lab days.** O4b check build 0.11.44 reviewed (read-only review: pass, 1093 passed) and emailed 21 Dec. Mark: not played yet, replays count as unchanged, start O4c (its check build covers everything since O3). O4c started 21 Dec (3.5 lab days): c1 done in 0.11.45 (friendship from D12's one list: station visit 40, a first meeting pays once, postcards parked); c2 done in 0.11.46 (odd things witnessed: one a day in town, townsfolk never say them, Gus's pieces not held); c3 done in 0.11.47 (no character names in code, 71 to 0, held at zero; the town's flags are facts). **O4 built, 2.5 of 3.5 lab days for O4c** (O4 8.5 of 12). O4c check build 0.11.47 reviewed (read-only review: pass, 1114 passed) and emailed 21 Dec. **O4 DONE 21 Dec** (8.5 of 12 lab days): Mark, "0.11.47: works". O6 moves to M2. **O2 and O5 specced together 21 Dec: estimate 9 lab days in two parts** (O2 One Place 4, O5 save version 3 5; `docs/O2 and O5 One Place and Save v3 Spec.md`), 5 questions with suggested answers; emailed 21 Dec. **Approved by Mark 21 Dec** (all five suggested answers). **O2 started 21 Dec** (4 lab days; ask at 6): p1 done in 0.11.48 (the Place and the map registry, one travel; 0.5 lab day); p2 done in 0.11.49 (every move goes through Place, announced once; 1.5 lab days); p3 done in 0.11.50 (everything asks Place, the nine old fields gone; 1 lab day); p4 done in 0.11.51 (the world sweep, no faults; 0.5 lab day). **O2 is built, 3.5 of 4 lab days.** #186 and the review's fixes in 0.11.52, the O2 check build; **O2 DONE 22 Dec** (3.5 of 4 lab days; "it works", passed on by the lab's user). **O5 started 22 Dec** (5 lab days; ask at 7.5): s1 done in 0.11.53 (the version 3 save, one load order, nothing announced while loading; 1 lab day); s2 done in 0.11.54 (the last old-save code let go; 0.5 lab day). Next s3 |
| Gate | M0 signed off with 6 of 7 passed; the seventh, the system map test, moved to M1 (Mark). M1's done list: `docs/M1 Foundation.md` |
| Build health | (green) Full run 22 Dec on 0.11.57: **1140 passed, 0 failed**; year one 0 problems in both ways to play. Rule scans at 0, numbers in code 634; GameSession 1,293 lines, no function over 60 |
| Work in M1 | Overhauls, each followed by one thing Mark will feel (a tuning batch, a held bug, or an M2 idea he picks) and a check build. Blockers any time. Other new features only when Mark asks |
| Build | 0.11.57 (22 Dec): the review of O5, its four findings fixed: hired staff and visitor types are checked on loading too, and Continue names every missing part of a damaged save. 0.11.56 (22 Dec): O5 piece s4, ids checked: a save naming an item, job, building or person the game no longer has loads without it, and the events log names it; the next save change has a tested numbered step to copy. **O5 is built.** 0.11.55 (22 Dec): O5 piece s3, loading reads plainly: a save missing a part is refused with the part named, each system sets its own new game, and saved whole numbers are fixed in one place (the load_fallbacks scan, a fixed zero). Fixed: F1's fresh start kept the old game's chests, repairs and stove fires. 0.11.54 (22 Dec): O5 piece s2, the old saves let go: no code, comment or text for saves from older builds is left, held by a test. Fixed: Playtest start on the title had stopped on an error; it opens again, with First Days played through. 0.11.53 (22 Dec): O5 piece s1, the version 3 save: each system saves its own block, one list says the load order, nothing is announced while loading. **Saves from before it don't open** (the fresh start Mark approved); they get a clear line. The first canoe and cart trips give their badges (they came only from loading a save). 0.11.52 (22 Dec): **the O2 check build.** The friends list is sorted by friendship (#186); getting into a vehicle on closed ground no longer sends the ranger to the station (from the review of O2). 0.11.51 (22 Dec): O2 piece p4, the world sweep: a test goes in and out of all 29 maps by all 30 ways in and checks every bed; no faults, no change to play. 0.11.50 (21 Dec): O2 piece p3, everything asks `session.place` where the ranger is; the nine old position fields are gone (the place_fields scan, a fixed zero); the view on screen comes from the map registry. 0.11.49 (21 Dec): O2 piece p2, every move goes through `session.place.travel` and is announced once; only Place writes where the ranger is (the place_writes scan, a fixed zero). 0.11.48 (21 Dec): O2 piece p1, the Place and the map registry: `session.place` answers where the ranger is; one travel moves and announces once. No change to play. 0.11.47 (21 Dec): O4c piece c3, no character names in code: who does what is a flag in the people table; the town's flags are facts. No change to play. All of O4 built. 0.11.46 (21 Dec): O4c piece c2, odd things witnessed (D11): at most one a day in town, townsfolk never say them, Gus's pieces not held. 0.11.45 (21 Dec): O4c piece c1, friendship from one list (D12): a station visit pays 40, a first meeting pays once, postcards parked. 0.11.44 (21 Dec): O4b piece b3, what is shown and what it changes: talk runs through three files; no change to play. All of O4b built. 0.11.43 (21 Dec): O4b piece b2, what can be offered. Again lines and wave balloons come round in turn, never the same twice running; friends' invitations are plans in the ledger. 0.11.42 (21 Dec): O4b piece b1, who is here. A shop's door shows today's real hours (a storm closes it early). The last library wording changed, as Mark asked. 0.11.41 (21 Dec): O4a piece a3, the talk bugs Mark has seen: Hester's delivery favor can be done (#200: she was missing from her shut shop at the meeting time), her evening is in her flat at 7:30 pm (#177), Agnes no longer talks about the library (#181). All of O4a built. 0.11.40 (20 Dec): O4a piece a2, the half-overridden talk rules fixed (T2, T13, T23, T27) and the doubled "the" (Mark's question 1). Again lines turn to evening at 6 pm like every other line (they used 5:30). 0.11.39 (20 Dec): O4a piece a1, the old talk rules' leftovers deleted (D9: six-choice menu, Ask list, Tell about, invitations from talk, memory lines, call balloons; four unread tables and eight unread tuning values). One change to play: a plan that can't happen moves itself to the next good day with a note. 0.11.38 (20 Dec): a site's notice post says when the first week's cap holds its job (#199). 0.11.37 (20 Dec): the Hum Stones can be mapped (#197, a blocker): inside the ring, X maps the site before striking a stone, and the prompt says so. 0.11.36 (20 Dec): O3c piece c4, D1 at zero: no system writes another's fields (97 to 0), held as a fixed zero. All of O3 built. No change to play. 0.11.35 (20 Dec): O3c piece c3, D2 at zero: every signal goes through its owner (349 to 0), held as a fixed zero by the rule scans. No change to play. 0.11.34 (20 Dec): O3c piece c2, starting and loading hand each system its own part (save layout unchanged); collapse and sleep to `session.rest`; each owner registers its own answers; GameSession 2,158 to 1,485 lines with no function over 60, held by a new check. No change to play. 0.11.33 (20 Dec): O3c piece c1 done, the rest of the ranger's work to its owners (`session.visit`, `boards`, `hands`, `park_work`, `home_life`; GameSession 4,590 to 2,158 lines). No change to play. 0.11.32 (20 Dec): O3c piece c1 first half, the outdoor ranger work to six owners (`session.signs`, `sites`, `finds`, `surveys`, `camping`, `ground`; GameSession 5,733 to 4,590 lines), and two held bugs: the signs list no longer offers a place a sign nearby already names (#180, the thing Mark feels after O3c), and the Old Cabin chimney flag is no longer hidden under the roof (#179). 0.11.31 (20 Dec): O3b piece b4, ranger work moves to its owners (`session.land`, `session.travel`, `session.crafting`, Forage and Skills; GameSession 7,127 to 5,733 lines). No change to play. 0.11.30 (20 Dec): O3b piece b3, the debug tools in one place (`session.debug`, used by F1 and the tests). No change to play. 0.11.29 (20 Dec): O3b piece b2, answers go straight to their owner (59 questions read as requests; no prefix routing). No change to play. 0.11.28 (20 Dec): O3b piece b1, what X does outdoors is a registry (`interact()` 206 lines to 10; no change to what X does), and the knit cap can be worn (#178), the held bug Mark asked for in b1. 0.11.27 (19 Dec): #195, the bigger packs add a good step again (24, 32, 40 slots), the thing Mark feels after O3a; the O3a check build. 0.11.26 (19 Dec): O3a piece a4, heart events read Conditions; all of O3a built. No change to play. 0.11.25: O3a piece a3, one action language. 0.11.24: O3a piece a2, one Facts store. 0.11.23: O3a piece a1, one Conditions reader. 0.11.22 (19 Dec): tuning #190 and #191, an easier first spring (half the wear and litter, less of Winter's Mess) and a wilder forest (fewer animal homes by the station, no moose or bear there). 0.11.21 (18 Dec): O1 piece 7, a rule for every table. 0.11.20: O1 piece 6, the system map check. 0.11.19: O1 piece 5, words in code 42 to 0. 0.11.18: O1 piece 4, data out of code. 0.11.17: O1 piece 3, a content mistake stops a debug boot. 0.11.16: O1 piece 2, tables found from the folder. 0.11.15: O1 piece 1, the generator chain deleted (D8). No change to play. 0.11.14 (18 Dec): M0 signed off; the status page fixed, and a check that it still draws on every commit and lab turn. No change to play. 0.11.13 (18 Dec): step 5 done, the Stop hook (the lab can't report "done" while the tests fail). No change to play. 0.11.12 (18 Dec): step 6 done (every built phase signed off once its checks passed), the first tuning batch (pack 24, window glass stacks 20), a stuck far-bank site fixed (boardwalks on fen). 0.11.11 (18 Dec): Mark's two play-test blockers fixed (the bunting favor; dug trail lost under regrowing trees), Phase 2b signed off, the tracker in four queues. 0.11.10 (18 Dec): the safety net: year-one simulation, save round trips, rule scans, commit check. No change to play. 0.11.9 (17 Dec): the catalog can send an order to a site (Mark's answer). 0.11.8: Mark's two new-game blockers fixed, a whole save always on disk, a new-game smoke test. 0.11.7: every mystery piece can be found. The last feature build was 0.11.3 |
| Last update | 22 Dec 2026 (0.11.57, the review of O5) |

## The road

The milestones proposed in the research report, settled at M0 step 7 (Mark, 18 Dec). M1's plan: `docs/M1 Foundation.md`.

| Milestone | Status | Progress |
|---|---|---|
| M0 Stabilize and map | done | signed off 18 Dec |
| M1 Foundation | now | O1 done, its tuning batch done (0.11.22); O3 done 20 Dec (9.5 of 17 lab days; Mark played the last check build 20 Dec: all five checks passed). **O4 done 21 Dec** (8.5 of 12 lab days; Mark: "0.11.47: works"). **O2 and O5 specced together 21 Dec: 9 lab days in two parts** (O2 4, O5 5); **approved by Mark 21 Dec**. O2 done 22 Dec; O5 under way. **O6 moves to M2** (Mark, 21 Dec). Order now: O1, O3, O4, then O2 with O5 |
| M2 Vertical season | later | O6 moved here from M1 (Mark, 21 Dec) |
| M3 Feature complete | later | |
| M4 Content complete | later | |
| M5 Release candidate | later | |

## M0 steps

| # | Step | Status |
|---|---|---|
| 1 | Freeze | done |
| 2 | Pillars | done |
| 3 | Inventory | done |
| 4 | Review the map | done |
| 5 | Safety net | done (18 Dec, 0.11.13) |
| 6 | Close or cut the 10 unsigned phases | done (10 of 10, 18 Dec) |
| 7 | Re-order into M1 | done (18 Dec, Mark's decisions) |

## Waiting on Mark

**His play of the O5 check build 0.11.57** (emailed 22 Dec), and three questions with suggested answers: (1) if it works, his friends can start long games: yes; (2) the lab writes a short plan with an estimate for what is left of M1 (four files over 1,500 lines: park, jobs, talking, main; the numbers-in-code list, 634 now): yes; (3) the lab updates D5's "Today" lines to version 3: yes. **Resume here:** his answers. Earlier: **The O2 check build 0.11.52 works, start O5** (22 Dec, passed on by the lab's user; no email reply). **Done:** O5 piece s1 in 0.11.53. O5 piece s2 in 0.11.54. O5 piece s3 in 0.11.55. O5 piece s4 in 0.11.56; O5 is built. Reviewed 22 Dec; its findings fixed in 0.11.57. The O5 check build is 0.11.57. Earlier: **Mark replied 21 Dec on the O2 and O5 spec:** "O2 and O5 approved, with your suggested answers to all five questions. Start O2." So: two parts, O2 then O5; version 2 saves don't open at v3; after O2 he feels #186 (the friends list sorted by friendship); friends start long games once he says the O5 check build works; O6's move noted in `docs/M1 Foundation.md` (done). **Done:** O2 piece p1 in 0.11.48. O2 pieces p2 in 0.11.49 and p3 in 0.11.50. O2 piece p4 in 0.11.51. #186 (the friends list) in 0.11.52, the O2 check build. Then Mark's play of 0.11.52, then O5 piece s1. Earlier: **his read of the O2 and O5 spec** (`docs/O2 and O5 One Place and Save v3 Spec.md`, emailed 21 Dec): 9 lab days in two parts, O2 One Place (4) then O5 save version 3 (5), each with a check build and one thing he feels. Five questions with suggested answers: (1) two parts, yes; (2) version 2 saves don't open at v3 (the one fresh start), yes; (3) after O2 he feels #186, the friends list sorted by friendship; (4) friends start long games once he says the O5 check build works; (5) the lab notes O6's move to M2 in `docs/M1 Foundation.md`. **Mark replied 21 Dec on 0.11.47:** "0.11.47: works. Yes to both suggested answers. O6 moves to M2. Spec O2 and O5 together with one estimate, since O5's fresh start should happen before my friends start long games." So: **O4 is done**; D11's "never said by townsfolk" covers odd things and strange sides, not mystery clues; the oddity that needs ten postcards stays parked with postcards (Ideas); O6 is M2's; **next the lab writes one spec and estimate for O2 and O5** and sends it to Mark before building. Earlier: Mark's play of the O4c check build 0.11.47 (emailed 21 Dec in the O4 thread), two questions with suggested answers. **Mark replied 21 Dec on 0.11.44:** "No time to play yet. Yes, the replays count as unchanged. Start O4c; I'll play the O4c check build, which will cover everything since O3." So O4c starts; its check build covers O3c onward (O4a, O4b, O4c). Nothing. **Mark approved O4 on 20 Dec:** "O4 approved, with your suggested answers to all four questions. Look at #197 and #199 first and fix them if they block play, then start O4a." So: the order is O1, O3, O4, O2, O5, O6; three parts with a check build and one thing he feels after each (as in the spec); #198 goes to the Ideas queue. **Done:** #197 fixed in 0.11.37 (a blocker); #199 (it was the Trout Pool, not Kettle Pond) is the First Days cap holding a fifth job, not a bug. Mark agreed (20 Dec) that the notice post should say when a site's job is held. The notice line is built (0.11.38). **Mark replied 20 Dec:** "Yes, fix 'the The' in the O4a build. Carry on with O4a." So the doubled "the" in "You map the The Hum Stones" is fixed in the O4a check build (with a2). **Done:** the "the The" fix is in 0.11.40 (a2). **Done:** a3 in 0.11.41 (#200, #177, #181); the O4a check build 0.11.41 exported and emailed 21 Dec. **Mark replied 21 Dec:** "No time to play today. Keep 7:30. You change the map label and the scene narration yourself (the scenes are spoilers for me). Start O4b; I'll play the next check build, which will cover O4a too." So: 7:30 pm kept; the lab rewords the map label and the heart-scene narration that still say library (in O4b, never described to Mark); the O4b check build covers O4a too. **Done:** O4b piece b1 in 0.11.42 (who is here; the door shows today's real hours; the library wording). **Resume here:** O4b piece b2 (what can be offered: one picker, one memory store, one invitation system).

## O3 plan

Estimate **17 lab days**, more than a week, so it is three parts, each timed on its own (stop and ask at half again over or past a week). Each piece ends with a full run that passed and a commit. **Approved by Mark 19 Dec** with the suggested answers (jobs, year and creatures flags join Facts now; today's condition syntax is D3's language; park, jobs and main stay out of O3), and **one thing he'll feel after each part** (a held bug or a tuning item), each part also ending in a check build. **O3a built 19 Dec. Lab days used: 2 of 4.5.** a1 done in 0.11.23 (one Conditions reader); a2 in 0.11.24 (one Facts store); a3 in 0.11.25 (one action language); a4 in 0.11.26 (heart events read Conditions). The thing Mark feels: #195, the packs go 24, 32, 40 (0.11.27). The check build (0.11.27, commit 7df4685) was exported and reported to Mark on 19 Dec; he played it 20 Dec (fine; packs kept). **O3b built 20 Dec. Lab days used: 3.5 of 6** (stop and ask at 9). b1 done in 0.11.28 (the interact registry, with #178 the knit cap); b2 in 0.11.29 (answers to their owners); b3 in 0.11.30 (DebugTools); b4 in 0.11.31 (ranger work part 1 to Land, TrailTravel, Crafting, Forage and Skills). The check build (0.11.31, commit d7037da) was exported and reported to Mark on 20 Dec, with the knit cap (#178) as the thing he feels. Mark played it 20 Dec: all four checks passed; go O3c with #180. **O3c built 20 Dec. Lab days used: 4 of 6.5** (stop and ask at 9.75). c1 done: first half in 0.11.32 (Signs, Sites, Finds, Surveys, Camping, Ground; #180 and #179), second half in 0.11.33 (TownVisit, Boards, Hands, ParkWork, HomeLife). c2 done in 0.11.34 (starting and loading by parts, Rest, answers registered by their owners; GameSession 1,485 lines, no function over 60, held by `check_rules.py`). c3 done in 0.11.35 (borrowed signals 349 to 0; D2 is now a fixed zero in the scans). c4 done in 0.11.36 (owner writes 97 to 0; D1 is now a fixed zero too). The check build (0.11.36, commit b158455) was exported and reported to Mark on 20 Dec, with the signs list (#180) as the thing he feels. Mark played it 20 Dec: all five checks passed; **O3 done**. He asked for O4 next if it is safe; it is, so the O4 spec and estimate come next.

| Part | Pieces | Estimate | Status |
|---|---|---|---|
| O3a Facts, Conditions, Actions (D3) | a1 one Conditions reader; a2 one Facts store; a3 one Actions language; a4 heart events on Conditions | 4.5 lab days | **done** 19 Dec in 2 lab days (0.11.23-0.11.27); check build played by Mark 20 Dec: fine |
| O3b GameSession's routers | b1 interact registry; b2 typed choices; b3 DebugTools; b4 ranger work part 1 (trail, crafting, foraging) | 6 lab days | **done** 20 Dec in 3.5 lab days (0.11.28-0.11.31); check build played by Mark 20 Dec: all four checks passed |
| O3c The rest, D1 and D2 to zero | c1 ranger work part 2 (signs, sites, park, boards); c2 load and save under 1,500 lines; c3 borrowed signals 357 to 0; c4 owner writes 152 to 0 | 6.5 lab days | **started 20 Dec**; c1 done (0.11.32 with #179 and #180, 0.11.33), c2 done (0.11.34), c3 done (0.11.35), c4 done (0.11.36); **built** in 4 lab days |

## O2 and O5 plan

Specced 21 Dec 2026 (`docs/O2 and O5 One Place and Save v3 Spec.md`), one estimate as Mark asked: **9 lab days**, more than a week, so two parts, each timed on its own (stop and ask at half again over or past a week), each ending with a check build and one thing Mark will feel. O2 first, so version 3 is cut once with the Place in it.

| Part | Pieces | Estimate | Thing Mark feels | Status |
|---|---|---|---|---|
| O2 One Place (D4) | p1 the Place owner and map registry, one `travel(place, via)`; p2 every move through it, one announcement each, "place writes" at zero; p3 every reader through Place, the nine fields gone; p4 the world sweep over the registry | 4 lab days (ask at 6) | #186 the friends list sorted by friendship | **started 21 Dec**: p1 done in 0.11.48 (0.5 lab day), p2 in 0.11.49 (1.5), p3 in 0.11.50 (1), p4 in 0.11.51 (0.5): **built**; #186 done in 0.11.52, the check build: works. **Done 22 Dec in 3.5 lab days** |
| O5 Save version 3 (D5) | s1 the v3 baseline cut once, nothing changes the world while loading; s2 old saves let go, v2 refused cleanly; s3 loading reads plainly, "load fallbacks" at zero; s4 ids checked on load, the numbered-step pattern | 5 lab days (ask at 7.5) | the fresh start: a new game at v3, never asked again | **started 22 Dec**: s1 done in 0.11.53 (1 lab day; old saves are refused from here on, and the version 2 upgrade went with it); s2 done in 0.11.54 (0.5); s3 done in 0.11.55 (0.5); s4 done in 0.11.56 (0.5): **built** in 2.5 lab days; reviewed, findings fixed in 0.11.57; check build 0.11.57 emailed 22 Dec (3 lab days used) |

## O4 plan

Specced 20 Dec 2026 (`docs/O4 One Conversation Pipeline Spec.md`). Estimate **12 lab days**, more than a week, so three parts like O3, each timed on its own (stop and ask at half again over or past a week), each ending with a check build and one thing Mark will feel. Builds D9, D11, D12 and finishes D3 for the town. **Approved by Mark 20 Dec** with all four suggested answers. First #197 and #199 (fixed as blockers if they block play), then O4a piece a1. Lab days used: 4 of 12 (O4a: 3 of 3.5; a1 done in 0.11.39, a2 in 0.11.40, a3 in 0.11.41; O4a built. O4b: 1 of 5; b1 done in 0.11.42).

| Part | Pieces | Estimate | Thing Mark feels | Status |
|---|---|---|---|---|
| O4a One rule set (D9) | a1 retire the overridden talk rules' leftovers; a2 fix the half-overridden ones (T2, T13, T23, T27); a3 the talk bugs he has seen | 3.5 lab days | #200 Hester's delivery, #177 her evening scene, #181 Agnes's library line | **built**: a1 done in 0.11.39 (1.5 lab days), a2 in 0.11.40 (1 lab day), a3 in 0.11.41 (0.5 lab day); check build 0.11.41 emailed 21 Dec |
| O4b One pipeline | b1 who is here (one reader, one plan check, one wave); b2 what can be offered (one list, one picker, one memory, one invitation system); b3 what is shown and what it changes (talk in about 3 files) | 5 lab days | the shop hours shown always match the open sign | **started**: b1 done in 0.11.42 (1 lab day; the hours match); b2 done in 0.11.43 (1 lab day); b3 done in 0.11.44 (1.5 lab days). **Built** |
| O4c Friendship, odd things, no names in code | c1 D12 friendship; c2 D11 odd things; c3 character ids in code 46 to 0, town flags into Facts | 3.5 lab days | D12's friendship amounts, D11's witnessed odd things | **done 21 Dec** (Mark: works): c1 done in 0.11.45 (1 lab day); c2 done in 0.11.46 (0.5 lab day); c3 done in 0.11.47 (1 lab day; the scan found 71 lines, not 46). **Built, 2.5 of 3.5** |

## O1 progress

O1 started 18 Dec 2026. **Lab days used: 4.5 of 5** (stop and ask Mark at 7.5). Each piece ends with a tested commit.

| # | Piece | Status |
|---|---|---|
| 1 | Delete the old scripts, and a guard | **done**, 0.11.15 (full run 997 passed, 0 failed) |
| 2 | Tables from the folder | **done**, 0.11.16 (full run 999 passed, 0 failed) |
| 3 | Content errors stop a debug boot | **done**, 0.11.17 (full run 1001 passed, 0 failed); broken references come with piece 7 |
| 4 | Data out of code | **done**, 0.11.18 (full run 1003 passed, 0 failed; year one 0 problems) |
| 5 | Words in code to zero | **done**, 0.11.19 (full run 1004 passed, 0 failed); the scan reads 0 |
| 6 | The system map check | **done**, 0.11.20 (full run 1004 passed, 0 failed); failed first on the old map (43 problems) |
| 7 | Data-check rules for the remaining tables | **done**, 0.11.21 (full run 1004 passed, 0 failed): 113 of 113 tables |

**O1 is done.** All seven pieces committed (0.11.15 to 0.11.21), each after a full run that passed. The read-only review passed (its full run: 1004 passed, 0 failed). The check build is exported (0.11.21, c92fd89): it finds all 113 tables with no errors and boots cleanly. Next: Mark's check-in, then O3's spec and estimate.

## Now and next

- **Now:** M1 Foundation. **O1 is done** (4.5 of 5 lab days). Mark said carry on (19 Dec): the #190/#191 tuning batch first (done, 0.11.22, `docs/Tuning 190-191 Spec.md`), then O3 (D3 first): specced and approved 19 Dec (`docs/O3 Split GameSession Spec.md`), 17 lab days in three parts, each ending with a check build and one thing Mark will feel. O3a is done and Mark has played its check build; O3b is built (b1 to b4) and its check build sent to Mark; O3c waits on his play. Same rules as O1: ordered pieces, a green commit after each, short reports. O1's pieces are in O1 progress above; the first time-box check-in with Mark is after O1. Each overhaul: a playable build, a passing year-one simulation, a check build for Mark, then one thing he'll feel before the next.
- **Done:** step 7 (18 Dec): Mark approved the order O1, O3 (D3 first), O2, O5, O4, O6 and decided every parked spec; `ROADMAP.md` retired (kept in `docs/retired/`).
- **Done:** step 5 (18 Dec): the save swap and the new-game smoke test (0.11.8); the year-one simulation, save round trips with an old-save fixture, rule scans and the commit check (0.11.10); the Stop hook (0.11.13).
- **Done:** step 6 (18 Dec), every built phase never signed off now signed off against its checks: 2b (0.11.11); 3, 4, 5, 5b, 6, 6b, 6c, Region Development (phase one) and the Site Jobs Rework (0.11.12).

## Milestone gate (M0, signed off by Mark 18 Dec)

| | Gate item | Evidence |
|---|---|---|
| [x] | The pillars are written, and every spec is tagged with the pillar it serves | Pillars and core loop in `docs/Game Bible.md` (Mark, 17 Dec); 17 specs tagged in `docs/M0 Stabilize and Map.md`, the other 14 in "Specs in the repository only" below (agreed 17 Dec) |
| [x] | The system map lists every system, and a test confirms the map and the game match | `docs/SYSTEM_MAP.md`, **signed off by Mark 17 Dec**; the map test, moved to M1, was built in O1 (0.11.20, `tools/check_system_map.py`, every full run). It failed first on the signed-off map (43 problems), and the rows were fixed |
| [x] | Every duplicate is merged or has a decision record | Mark's decisions D1 to D13 in `docs/decisions/` (17 Dec) cover the 24 problems in `docs/M0_problems_found.md`; most are built in M1 |
| [x] | Automatic checks run on every change and block a broken build: tests, content checker, save test, year-one simulation, rule scans | Since 0.11.10: every commit runs the data check, the rule scans and the retired-scripts guard, and a commit that changes the game needs a full run (`tools/run_tests.py`) that passed on exactly those files (`.githooks/pre-commit`). The full run holds the tests, the save round-trip tests, the year-one simulation and the new-game smoke test. Each was shown to fail on a planted fault. Since 0.11.13 a Stop hook (`tools/stop_check.py`) blocks the lab from ending its turn while the last run failed on the files on disk; shown to block on a planted failing run |
| [x] | Every built phase never signed off (2b, 3, 4, 5, 5b, 6, 6b, 6c, Region Development (phase one) and the Site Jobs Rework) marked done against the definition of done, or cut | Step 6, **10 of 10** signed off 18 Dec on Mark's decisions, each once its checks passed: 2b (`tests/test_m0_2b_magic.gd`); 3 (done, its tuning to the queue); 4 (`tests/test_m0_phase4.gd`: romance to dating, every station upgrade); 5 and 5b (`tests/test_m0_creatures.gd`: every creature met and settled; aurora nights and calendar events in the year-one simulation); 6, 6b, 6c, Region Development and the Site Jobs Rework (`tests/test_m0_sites.gd`: every site found and opened, which found and fixed #194; the year-one simulation) |
| [x] | The parked specs re-ordered into the M1 list | Step 7, Mark's decisions 18 Dec, recorded in `docs/M1 Foundation.md`: the order O1, O3 (D3 first), O2, O5, O4, O6; every parked spec decided; `ROADMAP.md` retired (kept in `docs/retired/`) |
| [x] | The status page is live and current | `tools/status/server.py`, port 8090, starts at log-on |

## Queues

Since 0.11.11 the tracker (port 8080) keeps the four queues as tabs, each with its rule. Counts are open items.

| Queue | Count | Top items |
|---|---|---|
| Bugs | 1 open, 0 blockers; #200, #177, #181 fixed (0.11.41); #197 fixed (0.11.37), #199 closed (as designed) | Fixed in 0.11.41: #200 Hester's delivery favor, #177 her evening in her flat, #181 Agnes's library lines; #180 the signs list never removes signs made (held until after M0, Mark 18 Dec; #179 and #180 come in O3c). Fixed: #178 the knit cap can be worn (0.11.28); #194 a far-bank site could never be joined by trail (0.11.12); #175 the bunting favor and #176 lost trail (0.11.11) |
| Tuning | 1 open, 4 done | #196 MUST FIX for M2: a campground built in year one brings its creature in year one. Done in 0.11.12: #182 the pack (24 slots, window glass stacks to 20). Done in 0.11.22: #190 an easier first spring; #191 fewer animals at the gate, more in the forest. Done in 0.11.27: #195 the packs go 24, 32, 40 |
| Polish | 4, and the Graphics Polish spec | #183 money hard to read (with D13's coins; Mark's reference picture); #184 nightly journal lines repeat; #185 the old jarring music tracks |
| Ideas (parked) | 5, and 3 older | #187 a postcard board (postcards themselves parked in 0.11.45, with the oddity that needs ten sent: it comes back with them, Mark 21 Dec); #188 what comes after dating (beyond v1); #189 park and town feel like two games (M2); #192 a tool belt (M1); #193 a short scene before each big magical first (M2). Older: the Northern Line spec; the Locations Proposal's unbuilt sites (#155) |

## Health

| Check | Result |
|---|---|
| Tests | (green) Full run 18 Dec on 0.11.14 (`python tools/run_tests.py`, 23 min): **997 passed, 0 failed**, ALL TESTS PASSED. Since 0.11.13 a Stop hook blocks the lab from ending its turn while the last run failed on the files on disk. A new-game smoke test runs every time (both ways to play, the first morning, every menu). Since 0.11.6 nothing is excused by name; the noise list holds only Godot's exact exit-report lines and one test's broken save |
| Data check | (green) Passed: 58 tables, 7,337 rows. Bake, area-wall and wiki checks passed (780 pages, 0 problems) |
| Year-one simulation | (green) 18 Dec on 0.11.12: a whole year (112 days) in both ways to play, **0 problems**; 4 of 4 festivals, 2 aurora nights (one in winter) and 3 of 3 dated calendar events on their days, 4 of 4 save round trips the same. About 40 s a year (`tests/test_year_one.gd`). The ranger waits at the station; the bot playing the year comes later |
| Architecture audit | (amber) First inventory 17 Dec: 96 systems, 24 problems. Reviewed and signed off by Mark 17 Dec; decisions D1 to D13. Most are built in M1 |
| Rule scans | (amber) Built 18 Dec (`tools/check_rules.py`), as a ratchet: none may go up. Today: D1 writes into another system 152, D2 signals sent for another object 357, D6 words in code **0** (O1, from 42), numbers in code 752 (from 759). M1 brings the rest down |

## Parked specs

Frozen on 17 Dec 2026; each decided by Mark at step 7 (18 Dec). Built code gets blocker fixes only until its overhaul.

| Spec | Built? | Decision (Mark, 18 Dec) |
|---|---|---|
| Town Talk Spec | Built (0.10.39) | **The** talk spec; O4 rebuilds talk to match it |
| Town Engine Spec | Built (0.10.22) | Retired as a spec; its job is D1 and D3 in O3 |
| Talking and Favors Spec | All five stages built (0.10.11 to 0.10.13) | Retired as a rule set; its content stays as data |
| Townsfolk Talk Spec, Dialog Rework Spec | Built (0.10.36, 0.10.27) | Retired; their code is deleted in O4 (D9) |
| First Days Spec | Built (0.10.25) | Kept as it is |
| Hester and Books, Moose & Beaver | Built (0.10.19, 0.10.9) | Kept, frozen until after M2 |
| Northern Line (Area 3), Region Development's later stages | Not written / not started | Revisited when M2 is planned |

## Specs in the repository only

Specs in `docs/` that aren't in the Design Documents. Worked out from Mark's tag table and the tabs he has sent, so it may need correcting. Step 4 decides where specs live from now on (one home only). Pillars from Mark's tags (question 8, agreed 17 Dec).

| Spec in `docs/` | Pillar | Build status |
|---|---|---|
| Phase 2b Spec | Big park · Weird | Built; **signed off 18 Dec** (Mark: done for foraging, crafting and skills; the magic slot proved in spring by a test) |
| Phase 5 Spec | Weird | Built (5a, 0.8.0; fixes 0.8.1, 0.8.2); **signed off 18 Dec** |
| Phase 5b Spec | Weird | Built (0.8.4); **signed off 18 Dec** |
| Phase 6 Spec | Big park | 6a built (0.9.0); **signed off 18 Dec** |
| Phase 6b Spec | Big park | Built (0.9.10 to 0.9.15); **signed off 18 Dec** |
| Phase 6c Spec | Big park · Weird | Built (0.9.17); **signed off 18 Dec** |
| Split Station Spec | Your day | Built (0.9.3) |
| Improvements Spec | Your day | Built (0.9.4 to 0.9.7) |
| Locations Proposal | Big park | A proposal; built as Region Development. #155 closed |
| Region Development Spec | Big park | Phase one built (0.10.48), **signed off 18 Dec**; later stages not started |
| Hollowpine Woods Spec | Big park | Built (0.11.0) |
| Site Jobs Rework Spec | Big park · Forgiving | Built (0.11.3); **signed off 18 Dec** for what Mark has played |
| Townsfolk Talk Spec | Neighbors | Built (0.10.36); parked, superseded by Town Talk |
| Player Bot Spec | Machinery | Built (0.11.2); safety-net work, built content only |
| Ranger Wiki Spec | Machinery | Built (0.10.41) |
| Phase Two Spec (draft) | | An early draft (15 Nov), replaced by Phase 2a and 2b |
| Talking and Favors Spec (draft) | | An early draft (3 Dec), replaced by the final spec |
| `jobs_spec.md`, `jobs_snapshot.md` | | The lab's notes for the Jobs Spec; not specs |
| Town Talk Systems Overview, Townsfolk Voice Sheets, Phase 7 Voice Guide | | Writing guides and an overview, not build specs |

## Recent changes

- 22 Dec: 0.11.54, O5 piece s2: the last old-save code is deleted, with its four text lines and the `v2.json` sample. 35 sample saves load to the same state as in 0.11.53. Fixed: the title's Playtest start (a test presses it now). Full run 1132 passed, 0 failed.

- 22 Dec: 0.11.53, O5 piece s1: the version 3 save. `GameSession.LOAD_ORDER` lists every block and its order; `_after_load` makes the world match once; version 2 saves are refused in plain words. 35 sample saves loaded to the same state as in 0.11.52. Fixed: the first canoe and cart badges, the Halt's key added again on each load. Full run 1144 passed, 0 failed.

- 22 Dec: 0.11.52, #186: the friends list has the closest friend first. From the read-only review of O2: a vehicle on closed ground is got into where it lies, the place_fields scan also catches writes of what Place holds, and the old-save test checks where the ranger is. Full run 1145 passed, 0 failed.

- 22 Dec: 0.11.51, O2 piece p4: `tests/test_o2_world_sweep.gd` goes over Place's map registry, every map, door and bed. No faults; only tests and docs changed. Full run 1143 passed, 0 failed.

- 21 Dec: 0.11.50, O2 piece p3: `session.place` holds where the ranger is and every script asks it; the nine old fields are gone; `show_place()` picks the view from the map registry; the tests move the ranger with `TestCase.put`. Saves stay version 2. No change to play meant. Full run 1139 passed, 0 failed.

- 21 Dec: 0.11.49, O2 piece p2: every way to move (doors, gate, trail, wisps, lift, vehicles, camp, rescue, debug) calls `session.place.travel`, announced once; surveys, the trail tracker, jobs, the events log and the pet listen. The place_writes scan holds it at zero. Small differences in play are in the README entry. Full run 1134 passed, 0 failed.

- 21 Dec: 0.11.48, O2 piece p1: `session.place` (`scripts/core/place.gd`), the map registry from the tables (park, 8 buildings, town, 19 town rooms), and one `travel(to, via)` that announces once. No change to play. Full run 1121 passed, 0 failed.

- 21 Dec: Mark approved O2 and O5 with all five suggested answers: "Start O2." O6's move to M2 noted in `docs/M1 Foundation.md`.

- 21 Dec: O2 and O5 specced together (`docs/O2 and O5 One Place and Save v3 Spec.md`): 9 lab days in two parts (O2 One Place 4, O5 save version 3 5), measured on 0.11.47 (9 position fields read in 526 lines and written from 12 files; 367 load fallbacks in 36 files; 54 old-save patches). Five questions with suggested answers.

- 21 Dec: Mark on 0.11.47: works, so **O4 is done** (8.5 of 12 lab days). Yes to both answers (D11 reading kept; the postcard oddity parked with postcards). O6 moves to M2. Next: one spec and estimate for O2 and O5 together.

- 21 Dec: 0.11.47, O4c piece c3: a names-in-code rule scan (71 lines named a townsperson, now 0, held at zero like D1 and D2); 17 flags in the people table read by `Town.who` / `Town.marked`; `talking.flags`, the heart events' flags and `festivals.done` moved into Facts, old saves' lists brought in. No change to play. Full run 1114 passed, 0 failed.

- 20 Dec: 0.11.38, #199 (Mark: yes): a site's notice post says when the first week's cap holds its job, and stops once it arrives. Found by its test: a held job given later stayed on the held list (fixed in `FirstDays.hold_back`). Full run 1061 passed, 0 failed; year one 0 problems.

- 20 Dec: 0.11.37, #197 fixed as a blocker: inside the ring of Hum Stones a stone took every X, so only about six tiles mapped the site and its job could never finish. Now X maps a site still to map before striking a stone; the notice post wins where nearer; the prompt says which. Two tests, one failed first (26 places). #199 is the First Days cap (its job was held), not a bug. Full run 1060 passed, 0 failed.

- 19 Dec: 0.11.27, #195 (the thing Mark feels after O3a): the packs go 24, 32, 40 (the frame was 27, the expedition pack 36); the shop says so. A test that failed first.

- 19 Dec: 0.11.26, O3a piece a4: heart events say what they ask for in one `when` condition; `heart_events.conditions_ok` removed; 16 rows reworded, the same in 672 states before and after. All of O3a built.

- 19 Dec: 0.11.25, O3a piece a3: one action language (`session.actions`); every reward, `on_add` and hidden-extra effect is an action; 25 `on_add` rows reworded; every action in 8 fields checked by the data check and a test.

- 19 Dec: 0.11.24, O3a piece a2: one Facts store (`session.facts`); `jobs.flags`, `year.flags` and `creatures.facts` moved in; facts saved in their own block, and older saves moved over by one upgrade step with every flag kept; owner writes 152 to 147.

- 19 Dec: 0.11.23, O3a piece a1: one Conditions reader (`session.conditions`); five readers removed; each system registers its own heads; 12 rows reworded to the one language with the same meaning; every condition in 14 fields checked by the data check and a test.

- 19 Dec: the O3 spec (`docs/O3 Split GameSession Spec.md`): GameSession 7,556 lines to under 1,500, D3 built first, D1 and D2 scans to zero. 17 lab days in three parts (O3a 4.5, O3b 6, O3c 6.5), each timed on its own; four questions to Mark.

- 19 Dec: 0.11.22, tuning #190 and #191 (Mark's "one thing he'll feel" after O1). First spring: bathroom wear and visitor litter at half; Winter's Mess drops 8, not 16; a litter job at 8 pieces, not 5. Animal homes: the station picked a fifth as often, no moose or bear within 50 tiles of it, homes spread 48 tiles round each landmark; near the station 22 of 182 homes became 4 of 182. A test that failed first; full run 1007 passed, 0 failed.

- 18 Dec: 0.11.12, step 6 done. Mark's decisions: 3, 4, 5, 5b, 6, 6b, 6c, Region Development and the Site Jobs Rework signed off once their checks passed, and they all pass (romance to dating and every station upgrade; every creature met and settled; aurora nights and calendar events in the year simulation; every site found and opened). The site test found a far-bank site that could never be joined by trail: boardwalks now go on fen (#194, a test that failed first). The first tuning batch: the pack holds 24, window glass stacks to 20. Mark's answers filed in the tracker (#190 to #193).

- 18 Dec: 0.11.11. Mark's play test: two blockers fixed, each with a test that failed first (the bunting favor could never finish when a parcel waited too; dug trail disappeared under trees growing back after 7 days; old saves recover both). Phase 2b signed off (a magical ingredient and its refit can be had in spring). The tracker split into four queues; Mark's notes filed; #174 closed.
- 18 Dec: **O1 done** (0.11.15 to 0.11.21, 4.5 of 5 lab days):
  - the generator chain deleted, with a guard;
  - tables found from the folder;
  - a content mistake stops a debug boot;
  - data out of code (object types, the town layout, the floorboard, invitation times);
  - words in code 42 to 0;
  - the system map check;
  - a rule for all 113 tables.

  The review passed, and the check build is exported.
- 18 Dec: O1 specced (`docs/O1 One Content Pipeline Spec.md`): estimate 5 lab days. The survey found the chain is a no-op today (run from its top, nothing in `data/` changed), so freezing the tables costs nothing; 40 generator scripts, the data check covering 58 of 111 tables, 42 words in code.
- 18 Dec: 0.11.14, **M0 signed off by Mark**; the system map test moves to M1, built alongside O1. The status page drew no "you are here" after the step 7 update (a road status of "now: waiting..." read as later); fixed, and a check now runs on every commit and at the end of every lab turn (`python -I tools/status/server.py --check`).
- 18 Dec: step 7 done (documents only, on 0.11.13): Mark's decisions recorded in `docs/M1 Foundation.md` (the proposal, renamed): M1 is now Foundation, with its done list; the order O1, O3, O2, O5, O4, O6, O3 and O4 musts; alternate each overhaul with something Mark will feel, a check build after each, time boxes shown here; every parked spec decided. `ROADMAP.md` retired to `docs/retired/`, a pointer left in its place.
- 18 Dec: 0.11.13, step 5 done: the Stop hook. When the lab is about to end its turn it reads the last test run; a run that failed on exactly the files on disk blocks the stop and names the failing tests; changed files bring a note that the work is untested. Its self-test runs in every full run.
- 18 Dec: 0.11.10, step 5: the year-one simulation (both ways to play, 0 problems), save round trips with a bot-made old-save fixture, rule scans for D1, D2 and D6 (a ratchet), and a commit check that blocks a broken commit. Step 6 widened by Mark to every built phase never signed off (ten).
- 17 Dec: 0.11.9. Mark's answer: the catalog sheet can send an order to a found site's crate (a Send to stamp, Q/E, the carrying fee shown). It was in the game since 0.11.3 but never reachable. A test failed first.
- 17 Dec: 0.11.8. Mark's two new-game blockers, each with a test that failed first: the way-to-play cards were blank (broken in 0.11.6 by the lab's fix 2); the catalog was an empty table once a site was found (broken in 0.11.3) and named the retired first job (stale since 0.10.25). Nothing else waits on a retired job (a test checks it). The new-game smoke test. The save swap: a whole save is always on disk. Mark's answers on saves recorded (O5 after O3 and O2; D5's one fresh start).
- 17 Dec: 0.11.7, fix 6: every mystery piece can be found. Before, 15 of 25 (one mystery could never begin); now 25 of 25, a test each. Seven pieces are now someone's "!" opening line; Gus's comes a few days after he's asked.
- 17 Dec: 0.11.6, M0 step 4 done. Mark signed off the system map; his decisions are records D1 to D13 (`docs/decisions/`); `CLAUDE.md` shortened. Fixes, each with a test that failed first: a plain chat at a shop counter opened no talk (found once the name excuses were removed); an item dropped in town landed at the park gate; "my note came down" was used up before it was said; four old scripts now refuse to run; no test is excused by name, three setup-less tests fail properly, the noise filters are narrowed and the import step is checked. `docs/M1_order_proposal.md` maps O1 to O6 onto the decisions.
- 17 Dec: 0.11.5, a blocker fixed (Mark's answer 10): the bouquet is given through Give…, accepted at 8 hearts, so romance can start again. A test proved it broken first. Mark's answers 7 to 10 in; every spec now has a pillar (gate item 1 passes); the repository-only specs are listed.
- 17 Dec: the inventory drafts gained Mark's two asks: 27 older talk rules under Town Talk (section 4 of the problems list) and a pillar on every map row. The bouquet can't be given (question 10).
- 17 Dec: Mark answered questions 1 to 6 and sent the pillars. Townsfolk Talk parked too; Mark's 0.11.3 play test goes ahead; #155 closed (the proposal was built as Region Development, nothing half-done); `ROADMAP.md` to fold into the milestone list then retire; `TESTING_PLAN.md` starts the safety net; 0.11.x through M0. Mark's current Game Bible, Roadmap, M0 tab and research report stored in `docs/`. The status page now draws the road.
- 17 Dec: M0 step 3, the inventory: draft system map and problems-found list, read-only (no change to the game).
- 17 Dec: M0 starts. The freeze is on; STATUS.md and this read-only status page are up (0.11.4, no change to the game).
- 17 Dec: UI style guide written from Mark's reference pictures (docs only).
- 16 Dec: 0.11.3, the Site Jobs Rework with Art Request 45 (#170 to #173).
