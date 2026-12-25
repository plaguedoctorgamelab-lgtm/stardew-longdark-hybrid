# The Friends' Spring (M2, piece 9)

**Approved by Mark, 25 Dec 2026:** yes to questions 1 to 5, and his own bar for question 6 (below). Written the same day, checked on 0.11.71.

- **Pillars:** all five. This piece is the test of whether they come through.
- **Milestone:** M2 Vertical Season, the last piece.
- **Goal:** Mark and at least two friends play spring from day 1 to day 28, tell us how it was, and the lab fixes what got in their way.
- **Estimate:** **3.75 lab days**, plus the time people need to play. The lab stops and asks at 5.5.

## How long it takes to play

A full day, 6:00 am to 2:00 am, is 14 minutes. A whole spring is at most about 6.5 hours of running clock; reading and menus may add to that, and early nights take some off. Two weeks gives a friend about half an hour a day.

## What the lab found

| # | Today | Why it matters for a friend |
|---|---|---|
| 1 | The build is the lab's own. F1 opens the debug panel, and the title offers "Playtest start", which opens four places at once | One key press can spoil or break their game |
| 2 | F9 sends a report to the tracker at an address that only works on the lab's home network. Anywhere else it waits up to 10 seconds, then says to add a picture to the tracker by hand | A friend's report never reaches us |
| 3 | Continue opens only the park played last. A friend who starts a new game can't get back to an older one, though its file is kept (#215, parked) | Friends may hold long games from 0.11.57 on |
| 4 | Nine pictures are still the lab's stand-ins: three of the gate, four of the night, the berries and an indoor trim. Ten sounds are silent | The gate asks for final art and sound |
| 5 | The Player Bot's last games were on 0.11.65, before the changes to the Bird Blind, the stones and the nights | Nobody has played a whole spring on today's game |

## The pieces

| # | Piece | What is in it | Days |
|---|---|---|---|
| f1 | A build for friends | No F1 and no Playtest start. F9 stays, in a friend's words: "Tell the ranger station what happened". It puts one file in Downloads for them to send to Mark, with the picture, the save, the last events and the game's log. The lab gets a small tool that puts such a file on the tracker. Mark's own build keeps F1, and its F9 still goes straight to the tracker | 1 |
| f2 | A dry run | The Player Bot plays spring on this build, three games, with every stop looked into. Then an older game from 0.11.57 is opened and played on for a few days | 0.75 |
| f3 | One page for friends | How to open the game (Windows may warn about it, because it isn't signed), the keys, F9, how to send a report, and the cozy sheet at the end. No spoilers | 0.25 |
| | *Friends play* | Two weeks. Blockers are fixed as they come, each in its own build that opens their game | |
| f1b | A list of parks | Continue shows the parks on this computer when there is more than one, the last played first (part of #215) | 0.5 |
| f4 | One round of fixes | The answers and reports go in one list, sorted with Mark: fix now, or later. Only what is marked "now" is built | 0.75 |
| | Check builds | Read-only review and full run, before friends get it and after the fixes | 0.5 |

One round means one. Anything still open after it goes to the queues, unless it blocks the gate.

## What comes back, and what passes

| | From | Passes when |
|---|---|---|
| Spring played, day 1 to day 28 | Mark and at least two friends | No blocker is left open |
| The cozy sheet, `docs/playtest/friends_cozy_sheet.pdf` | The same people | An average of 8 or more across all sheets, and no sheet below 6. Anyone below 6 is asked again once the lab has fixed what they named (Mark, 25 Dec) |
| The three questions on it | Friends | They say they wanted "one more day" |

## Systems used

From `docs/SYSTEM_MAP.md`; no new system.

- F9: `scripts/debug/report_box.gd`. Downloads folder: found the way F12's pictures find it (`screenshot.gd`).
- F1 and the title: `main.gd` asks `DebugTools.on()`. The friends' build is the lab's export with a "friends" mark on it, not a release export as first planned: it runs on the engine everything has been tested and played on, and its log says where an error was.
- Reports onto the tracker: a script beside `tools/tracker/server.py`. A friend's file is treated as untrusted: it is only read, never run.
- No change to what is saved.

## Done when

| # | Given, when, then | Shown by |
|---|---|---|
| 1 | Given the friends' build, then the title has no Playtest start and F1 does nothing | a new `test_friends_build.gd`, and the exported build started once |
| 2 | Given the friends' build, when F9 is sent, then one file is in Downloads with the picture, save, events and log, and nothing goes over the network | `test_friends_build.gd` |
| 3 | Given that file, when the lab's tool reads it, then the tracker has a new item with its picture and save; a damaged file is refused in plain words | the tool's self-test, in the full run |
| 4 | Given a report, then it holds no folder path from the friend's computer | `test_friends_build.gd` |
| 5 | Given three bot games, then each reaches day 28 of spring, and every stop on the way is explained or fixed | the bot's log |
| 6 | Every sample save opens, and year one plays through with 0 problems both ways | the full run |
| 7 | Given two parks, when Continue is pressed, then both are listed, the last played first, and either opens; given one, it opens at once | `test_friends_build.gd`, screenshot |
| 8 | Mark and two friends finish spring, and the table above passes | their sheets |

## Out of scope

New places, people or features. Summer. A signed build or a store page. The game sending anything on its own.

## Before friends get it (Mark, 25 Dec)

"Confirm the screen stack (O6b) and the polish pass are both in." They are: the screen stack in 0.11.70, the polish pass in 0.11.71. The friends' build is made from a later version, so it holds both.

## Questions

Mark: yes to 1 to 5. For 6: an average of 8 or more, no single sheet below 6.

1. **Who, and how long?** Suggested: you and two or three friends, two weeks from the day they get it.
2. **New game or their old one?** Suggested: everyone starts new. The first week is what changed most.
3. **Friends' older games.** Suggested: bring in the small part of #215, a list of parks under Continue, so nobody loses a long game. It takes half a lab day. By your rule something the same size comes out, so the round of fixes would go from 1.25 days to 0.75 and the total stays 3.75.
4. **When do friends get it?** Suggested: once you've played 0.11.71 and Art Request 48 is in. The sounds can follow. The lab builds f1 to f3 meanwhile.
5. **Who sends it?** Suggested: you send friends the build and the page, and their reports come to you. You forward them to the lab.
6. **What does 8 out of 10 mean?** Suggested: every sheet scores 8 or more, not the average. If one doesn't, the lab fixes what that person named and asks them again.
