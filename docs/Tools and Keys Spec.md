# Tools and Keys (M3 piece 6)

From the lab, 29 December 2026. **Mark said yes to all five questions on 30 December.** His one check: friends stay on 0.11.78.2 for their spring, so the belt reaches them when they move to a newer build.

- **Milestone:** M3 Feature Complete, piece 6. It holds your idea #192 (a tool belt) and "fewer keys", which you approved on 25 December (M3 plan, question 6).
- **Pillars:** Forgiving, always; Your day, your whim.
- **Estimate:** 2 lab days, as planned. The lab stops and asks at 3.
- **Systems it extends** (from the map): Items and storage (38), Hands, Guide (49), the item bar, the game menu, Saves. No new manager.

## Why

**Tools fill the pack.** In your last saved game, 9 of the first 11 places in the pack are tools. The item bar has 10 places, and one was free. So a sign, a sandwich or a handful of seeds means a trip into the pack.

**The keys are too many.** Five of the lab's reviewers said so in the first round. The ranger has 14 letter keys in the open: X, C, E, R, J, B, K, L, O, M, G, H, T and F, and V as well, which only shows the version. Nine of them open a page of the menu.

**Much of the "one book" is there already.** The pack, jobs, map, town, make, book, guide and journal have been pages of one menu, with patches along the top, for some time. What's missing is one key that opens it, and a game that teaches only that key.

## The short version

| Today | After |
|---|---|
| Tools sit in the pack | Tools hang on a belt of their own. The pack is for everything else |
| Find the axe on the bar, then press C at the log | Press X at the log. The right tool comes to hand by itself |
| Hold the lantern to see at night | The lantern hangs on the belt and lights itself |
| Nine keys for eight pages, and one for a skills notice | Tab opens the menu. The old keys still work |

**The keys a new ranger learns:** walk (W A S D), **X** do it, **C** use what's in hand, **Q** tools or pack, **Tab** the menu, **T** pass time, **F** wave, **Esc** back.

## A. The belt

Each tool has its own place on the belt, always the same one, so the hand learns it:

| Key | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 0 |
|---|---|---|---|---|---|---|---|---|---|---|
| Tool | Axe | Saw | Shovel | Hammer | Map | Bedroll | Watering can | Binoculars | Camera | Camp radio |

The lantern and the compass hang at the end. They have no key, because they work by being there.

The bar at the bottom has **two sides: tools and pack**. Q turns it over. Each side remembers what you last held.

- **A1.** Given a ranger who gets a tool in any way (found, made, bought, given), then it goes to its place on the belt and takes no room in the pack. *test_a_tool_goes_to_the_belt*
- **A2.** Given a full pack, when a tool is handed over, then it still fits. *test_a_tool_fits_with_a_full_pack*
- **A3.** Given the pack side of the bar, when Q is pressed, then the tools side shows, with the tool last held in hand. Q again brings the pack side back as it was. *test_q_turns_the_bar_over*
- **A4.** The number keys, the wheel and a click pick from the side that shows. A tool you don't have yet leaves an empty peg. *test_picking_on_each_side*
- **A5.** Given a better tool of the same kind (a bigger bedroll, a refitted lantern), then the better one is on the belt and the old one goes to the pack, to store as today. If the pack is full, the old one is set down beside the ranger, as anything is that doesn't fit. Nothing is lost. *test_a_better_tool_takes_the_peg*
- **A6.** Everything that asks "do you have the hammer?" finds it on the belt: jobs, repairs, surveys, camps, the garden, the shops. *test_the_belt_counts_as_carried, and the full run*
- **A7.** The compass still trembles near something buried, on its peg. *test_the_compass_trembles_on_the_belt*
- **A8.** Tools can't be dropped, sold or put in a chest from the belt, so none can be lost. *test_belt_tools_stay*

## B. The right tool by itself

X already does this at a job's own spots. Now it does it for anything in the way.

- **B1.** Given a fallen log, a boulder or brush in reach and the right tool on the belt, when X is pressed, then the ranger clears it with that tool, at the same cost in energy and time as today. *test_x_clears_with_the_right_tool*
- **B2.** Given the tool is missing, X says which one it needs. *test_x_says_which_tool*
- **B3.** Given something else X can do there (a person, a sign, something to pick up), then that comes first. *test_x_clears_last*
- **B4.** What you choose to do stays with C and the tool in hand: felling a standing tree, digging trail, surveying, making camp. So X can never fell a tree by accident. *test_x_never_fells_or_digs*
- **B5.** After X, the bar shows what it showed before. *test_the_hand_is_as_it_was*
- **B6.** Given a lantern on the belt, when it's dark, then it's lit, whatever is in hand. The glowcap lantern does its own work the same way. *test_the_lantern_lights_itself*

## C. One key for the menu

- **C1.** Given play with nothing open, when Tab is pressed, then the menu opens at the page last looked at, or at the jobs the first time. Tab turns the pages, as now, and Esc closes it. *test_tab_opens_the_menu*
- **C2.** The old page keys all still work, and each page's name shows its key for those who want it. *test_the_old_keys_still_work*
- **C3.** About 20 lines in the game name a page's key ("Press J to see it"). They name Tab and the page. Nothing teaches a page key any more. *test_no_line_teaches_a_page_key*
- **C4.** What L shows (skills) goes on the journal page, and what V shows (the version) on the Esc menu. Both keys still work, untaught. *test_skills_and_version_have_a_page*
- **C5.** The Esc menu has a **Keys** card: the eight above on one small page, then the old ones in a smaller list. *test_the_keys_card*
- **C6.** The first days bring in Tab and Q once each, when they're first needed. (A later line may still name X or C, so nobody has to remember.) *test_first_days_teach_one_key_at_a_time*

## Older games

Save version 14, with a step and a sample save. A game from 0.11.57 on opens with the tools from its pack on the belt and those places in the pack free. Tools in a chest or a trunk stay there until they're picked up. A second tool of the same kind stays in the pack. The first time, one line says where the tools went. *test_an_older_game_gets_its_belt, test_every_version_since_the_fresh_start_opens*

**What it does to the pack.** Packs stay 24, 32 and 40, as you settled in December. With the tools out, they hold about 9 more things by the time you have them all. The lab wouldn't make the packs smaller to match.

## Art

None needed to build it. The belt side of the bar uses the pegs you have. If you'd like to draw a strip of leather behind it, it would be one small picture, any time.

## Out of scope

A controller. Choosing your own keys. Tools that wear out or get better with use. Moving tools about on the belt. New tools.

## Questions

Suggested answers in brackets. The lab builds on those unless you say otherwise.

1. **Is the belt there from day one, or earned?** (From day one. It's there to make things easier, and the first week is when the pack is tightest.)
2. **The lantern lights itself at night?** It gives up a small choice, light or a tool in hand. (Yes. You could never work at night and see at the same time.)
3. **X clears logs, boulders and brush with the right tool, but never fells a tree or digs?** (Yes.)
4. **Q turns the bar over from pack to tools?** Q does nothing today when no page is open. (Yes.)
5. **Do the old page keys stay for good?** (Yes, untaught. You know them, and so do your friends.)
