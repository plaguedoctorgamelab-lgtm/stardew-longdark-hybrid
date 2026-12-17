# M0: Stabilize and Map

Dec 17, 2026 · @Mark

Before any new feature, the lab maps what’s really built, replaces bandaids with the shared systems, and puts automatic checks in place, so every later milestone is planned rather than reactive. This comes from the research report “Strategic workflow for Strange Ranger”.

## Goal and the freeze

The build has grown through a stream of feature specs, each written in reaction to play. Shared systems get patched around instead of used, fixes break other things, and phases 2b, 3 and 4 were never closed. M0 stops that and gives the game a map, a safety net and a plan.

**The freeze.** From now until M0 is signed off, the lab builds no new features. These specs are parked, unchanged, to be put in order at step 7:

- Talking and Favors Spec (any parts not yet built)
- Town Engine Spec
- First Days Spec
- Dialog Rework Spec
- Town Talk Spec

Blocker bugs (a crash, a lost save, a stuck favor) can still be fixed during M0. Everything else waits in its queue.

**M0 is done when** all of these are true:

- The game’s pillars are written, and every spec is tagged with the pillar it serves.
- The system map lists every system the game has, and a test confirms the map and the game match.
- Every duplicate found in the inventory is merged or has a decision record explaining why it stays.
- Automatic checks run on every change and block a broken build: tests, the content checker, the save test, the year-one simulation and the rule scans.
- Phases 2b, 3 and 4 are each marked done against the definition of done, or cut.
- The parked specs are re-ordered into the M1 list.
- The status page is live and current.

## The seven steps

| # | Step | Who | Produces |
| --- | --- | --- | --- |
| 1 | **Freeze.** The lab stops feature work and parks the specs above | Mark tells the lab | The parked list on the status page |
| 2 | **Pillars.** Three to five sentences on what the game must always feel like, and a one-line core loop. Every spec, built or parked, is tagged with a pillar | Mark and Claude | A Pillars section in the Game Bible |
| 3 | **Inventory.** A fresh lab session lists every system that exists: the file that owns it, the data it owns, what it saves, what it announces, and any duplicates, bypasses or hidden workarounds. Read-only, no fixes | The lab | A draft `docs/SYSTEM_MAP.md` and a “problems found” list |
| 4 | **Review the map.** Go through it in plain English, decide which duplicate to keep, and turn the Working Rules into 5 to 10 decision records (tuning file, data tables, Facts/Conditions/Actions, only the owner announces changes, versioned saves, region names in IDs) | Mark and Claude, then the lab merges | A signed-off map, `docs/decisions/`, and a short CLAUDE.md that points to them |
| 5 | **Safety net.** Tests that block broken builds, the content checker, the save round-trip, old-save tests, rule scans, the year-one simulation, a Stop hook so the lab can’t report “done” with failing tests, and a separate read-only reviewer | The lab | Test counts and the year-simulation result on the status page |
| 6 | **Close or cut 2b, 3 and 4.** Each is checked against the definition of done; what’s missing is finished, cut, or moved to a queue | Mark and Claude, then the lab | Every old phase marked done or cut |
| 7 | **Re-order the parked specs into M1.** Likely first: one Town Foundation spec for Facts, Conditions and Actions, so talking and favors become mostly data on top of it | Mark and Claude | The M1 list as pass/fail items |

Steps 1 and 2 can start at once. Steps 3 and 5 are the lab’s longest work and can run side by side.

### Four queues

From M0 on, the tracker keeps work in four separate queues, each with its own rule:

| Queue | Rule |
| --- | --- |
| Bugs | Ranked by severity; blockers interrupt everything |
| Tuning | Numbers only, in the tuning file; batched weekly |
| Polish | Batched after its feature’s milestone |
| Ideas | Parked by default; promoted only at a milestone boundary, by cutting something of equal size |

## Step 2 results: pillars and tags

**Done, 17 December 2026.** The pillars and core loop are proposed in the Game Bible.

**Pillars:** Your day, your whim · A big park you open by exploring it · Neighbors, not errands · Forgiving, always · Weird, cozy and unexplained.

**Core loop:** wake, check the weather, choose what today is for (exploring, the park or the town), come home tired, and sleep, with the park and the town a little more yours than yesterday.

| Spec | Pillar | Note for step 7 |
| --- | --- | --- |
| Phase One | Your day · Forgiving | Foundation |
| Phase 2a | Big park |  |
| Phase 2b | Big park · Weird | Open phase: close or cut in step 6 |
| Phase 3 | Big park | Open phase: close or cut in step 6 |
| Jobs Spec | Your day |  |
| First Days | Your day · Forgiving |  |
| Gate Campground | Big park · Neighbors |  |
| More Food | Forgiving |  |
| Phase 4 | Neighbors | Open phase: close or cut in step 6 |
| Talking and Favors | Neighbors |  |
| Town Talk | Neighbors | The one set of talk rules; supersedes Dialog Rework |
| Dialog Rework | Neighbors | Retire: superseded by Town Talk |
| Town Engine | None (machinery) | Fold into the Town Foundation (Facts, Conditions, Actions) |
| Hester and Books | Neighbors | Park until after the vertical season (adds a 14th townsperson) |
| Moose & Beaver | Neighbors (weak) | Park until after the vertical season |
| Phase 7 | Your day · Forgiving |  |
| Graphics Polish | None (look) | Polish queue |

**Balance between pillars.** Nine of these specs serve Neighbors. The inventory showed that Phases 5, 5b, 6, 6b and 6c also have specs in the repository (tagged Weird and Big park), so the strange side isn’t empty, but it has had less recent attention than the town. Step 7 weighs this when ordering M1.

## Step 3 and 4 results: inventory and decisions

**Step 3 done, 17 December 2026.** The lab’s read-only inventory produced `docs/SYSTEM_MAP.md` (about 85 systems, against 13 in CLAUDE.md) and `docs/M0_problems_found.md` (24 problems, plus 27 older talk rules still running under Town Talk). The headline: one hub file of 7,500 lines that every system reaches into, about 60 direct writes into other systems’ data, 350 signals sent by files that don’t own them, and the same facts kept in several places.

**Step 4 done, 17 December 2026.** Reviewed by Mark and Claude. The decisions:

### Fixes during the freeze

Each is proved with a failing test first, and nothing else changes.

| # | Fix | From |
| --- | --- | --- |
| 1 | The bouquet can be given under Give…, accepted at 8 hearts, so romance can start | T20 |
| 2 | Test holes closed: no failures excused by name, setup-less tests fail properly, narrower error filters, import step checked | P7 |
| 3 | Old generator scripts that would undo recent work refuse to run | P8 |
| 4 | An item dropped in town no longer lands at the park gate | P1 |
| 5 | The favor reminder no longer erases itself before it’s shown | T13 |
| 6 | Every mystery piece is reachable in play, with a test each; unreachable pieces move to a working source; Gus delivers his through his “!” line; Mark sees counts only | P4, T15 |

### Design calls

- **Odd things:** witnessed oddities stay, each with a place condition, at most one a day in town, seen by the ranger and never said by townsfolk. Townsfolk oddity lines stay off.
- **Friendship:** one owner (Town), one list, every amount in tuning: daily chat 20 (once a day), introduction 20 (no double pay), gifts by taste, favor rewards (Hester’s errands included), station visit 40 and a townsperson inviting the ranger 30 (both through the ledger), festivals and heart events by their own specs. Postcards are switched off and parked.
- **Money is coins:** a coin icon next to the number on screens, “coins” in sentences, one shared format. Prices keep their numbers.

### Decision records

Approved. Most are built in M1, but from now on every change moves toward them, never away. The lab writes each one in `docs/decisions/`.

| # | Decision |
| --- | --- |
| D1 | Every fact has one owner; others ask, never write |
| D2 | Only the owner sends its signals |
| D3 | Facts, Conditions, Actions: one world memory, one condition language, one action language, used by every table |
| D4 | One Place owns where the ranger is; every move goes through it and announces |
| D5 | Saves are versioned and upgraded in one place; each system saves its own block; fixed load order; save-load-compare test |
| D6 | Numbers in tuning, words in the text table, checked automatically |
| D7 | Rules live in systems, never in screens |
| D8 | Content is edited where it lives; the generator chain retires |
| D9 | Town Talk is the only talk rule set; retired talk code is deleted, not kept for tests |
| D10 | Specs have one home, the Design Documents; any task that conflicts with a decision record means stop and ask |

**Next:** the lab proposes how its ROADMAP.md overhauls (O1 to O6) map onto these decisions as the M1 order of work, for step 7, and carries on with the step 5 safety net. Then step 6: close or cut phases 2b, 3 and 4.

## The status page

Mark should be able to see where the game stands at a glance, without opening the repository or reading an email thread.

### STATUS.md

The lab keeps `STATUS.md` at the top of the repository and rewrites it at the end of every session. It is the single source of truth for status. It holds, in this order:

| Section | What it shows |
| --- | --- |
| At a glance | Current milestone, how many of its gate items pass (“M0: 3 of 7”), build health (green or red), and the date of the last update |
| Waiting on Mark | Questions and decisions, numbered, each with the lab’s suggested answer |
| Now and next | What the lab is working on, and the next two items |
| Milestone gate | Every item of the current milestone’s gate, ticked when it passes, with evidence (the test or file that proves it) |
| Queues | Counts for bugs (blockers flagged), tuning, polish and parked ideas, with the top three of each |
| Health | Tests passed and failed, the last year-one simulation result, the date of the last architecture audit, and any rule-scan warnings |
| Parked specs | The parked specs and where each now sits in the plan |
| Recent changes | The last five sessions, one line each |

The top block of STATUS.md (At a glance and Waiting on Mark) is pasted at the start of every status email.

### The web page

The lab computer serves a read-only web page that shows STATUS.md, so Mark can open it from any device on the home network.

- **What it shows:** STATUS.md, formatted for easy reading, with the At a glance block at the top and green, amber or red markers for build health and each gate item.
- **How it stays current:** the page is regenerated from STATUS.md and the latest test results whenever STATUS.md changes, and the page refreshes itself every few minutes.
- **Where:** a fixed address on the home network, such as the lab computer’s name and a port. The lab writes the exact address into STATUS.md and the first status email.
- **Read-only and local:** it shows information only, with no buttons that change the game or the repository. It is reachable only on the home network, never from the internet.
- **Simple:** a small built-in web server and a plain page, with nothing to sign in to. It starts by itself when the lab computer starts.
- **Spoiler-safe:** it never shows spoiler rows, spoiler file names or anything from `docs/spoilers/`, the same rule as the status emails.

This spec counts as the designer’s approval for the small web server the page needs, under the Working Rules’ “stop and ask” rule on adding outside tools. If the lab wants anything bigger than a built-in server, it asks first.
