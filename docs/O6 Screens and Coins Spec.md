# O6: Screens and Coins (M2 piece 3)

**Mark, 23 Dec 2026: "Do O6a (coins you can read) with your suggested answers. Skip O6b for now: take it off M2's list unless a bug needs it. After O6a, go straight to the four townsfolk."**

**O6a built 23 Dec in 0.11.60.** Mark, later on 23 Dec: "0.11.60 works ... Put O6b back into M2, as the piece just before my friends play spring." Its plan is below. Acceptance lines 1 to 4 and 10 are O6a's. Line 4 was proved by comparing the changed tables with 0.11.59's: only words differ. A job finished before 0.11.60 keeps its saved words ("40 gold").

- **Pillar:** Forgiving, always. Money you can read, and keys that do the same thing on every screen.
- **Milestone:** M2 Vertical Season, piece 3.
- **Decisions it builds:** D7 (rules live in systems, never in screens) and D13 (money is coins).
- **Also in it:** #183 (money is hard to read everywhere), and the reward tiles whose words run past the edge.
- **Estimate:** **6 lab days**, in two parts. Each part is timed on its own (the lab stops and asks at half again over) and ends with a check build.

## What is wrong today

Looked at in 0.11.59, 22 Dec:

- **Money runs into its own frame**, so the last digits are hard to read: the shop's price tags, "you have 4750", and the pack's "Funds" and "Earned".
- **Money is written three ways:** "40 gold", "10g" and a coin with a bare number. 55 lines of text say it in words.
- **Words run past their tiles** in the clipboard's rewards and job list, and in the shop's list.
- **Which screen is open is 21 separate yes/no flags** in `main.gd`. Every new screen has to be added to that list by hand.
- **Keys are one 217-line function** in `main.gd` that asks each screen in turn. The keys that close a screen differ from one screen to the next.
- **Some rules still sit in screens:** when the pet is offered, how passing time ticks, whether you can afford a thing in the shop, whether the pack is full, and what closing a journal page does.

## O6a: Coins you can read (2 lab days, ask at 3)

| Piece | What changes | Estimate |
|---|---|---|
| a1 One money format | One coin-and-number tag, used on every screen: the HUD, the pack, shops, the catalog, the ledger and rewards. One pair of text rows says money in sentences ("1 coin", "40 coins"). All 55 lines use it, the townsfolk's too. A new rule scan fails on "gold" or "g" for money | 1.5 |
| a2 Nothing runs past its edge | Tags and tiles size to their words. Long names wrap to a second line. A test opens each sheet with its longest words and measures them | 0.5 |

**What Mark will feel:** a coin and a clear number wherever there is money, and tiles that hold their words.

## O6b: One screen stack (4 lab days, ask at 6)

**Built 24 Dec in 0.11.70**, as planned below. One thing found on the way: E was written on two stamps (a shop's tabs, and where the catalog sends things) but has always closed those sheets first, so the labels now say Q.

| Piece | What changes | Estimate |
|---|---|---|
| b1 The stack | One owner knows which screens are open and which is on top. The clock's pause, held messages and "is a menu open" all ask it. The 21 flags go | 1.5 |
| b2 One input path | A key goes to the top screen, then to the world. Each screen says which keys it uses. The 217-line function goes | 1 |
| b3 Rules out of screens (D7) | The five rules above move to the systems that own them: Pet, Pastimes, Shops, the backpack, and People and Rest | 1 |
| b4 `main.gd` split | The talk box and the title and pause menus move out. `main.gd` ends under 1,300 lines, with no function over 60 | 0.5 |

**What Mark will feel:** Esc always closes the top screen, and so does the key that opened it, on every screen. No key reaches the game under a menu.

O6a comes first: it is the part you can see, it is small, and it does not need the stack.

## Systems used

| System (system map) | What changes |
|---|---|
| The screen host (2), `main.gd` | Shrinks. It builds the screens and hands them to the stack |
| Pick lists, cards and pictures (83), and the sheets | Each screen declares its keys. `sheet.gd` keeps the shared tags and tiles, and gets the money tag |
| The three choice routers (31) | Their lists of kinds in `main.gd` go. The routers were already rebuilt in O3 |
| Pet, Pastimes, Shops, backpack, People, Rest | Each gets back the rule that is its own |

**New files:** `scripts/ui/screen_stack.gd`, because the owner today is `main.gd` itself, which Mark's rule says to split when it is touched. The talk box and the title and pause menus get a file each for the same reason. `up_next.gd` (0.11.59) stays as it is and asks the stack whether play is free.

## Saves

Nothing about the save changes. Games from 0.11.57 on open as before.

## Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given any amount from 0 to 99,999, when a money tag is drawn on any screen, then every digit is inside its frame | `test_o6_coins.gd` |
| 2 | No line a player reads calls money "gold" or "g" | a new scan in `check_rules.py`, fixed at zero |
| 3 | Given the longest name, reward and job title in the game, when its sheet opens, then no words leave their tile | `test_o6_coins.gd` |
| 4 | Prices, wages and rewards are the same numbers as before | `test_o6_coins.gd` against 0.11.59's tables |
| 5 | Given each screen, when it is opened by its own key and closed by Esc, and again by the key that opened it, then nothing is left open and the clock runs | `test_o6_screens.gd`, with real key presses |
| 6 | Given any screen open, when a world key is pressed (use, interact, wave, a slot number), then nothing happens in the world | `test_o6_screens.gd` |
| 7 | Given two screens open, when Esc is pressed, then only the top one closes | `test_o6_screens.gd` |
| 8 | The five rules hold when the game runs with no screens at all | a test for each in `test_o6_rules.gd` |
| 9 | `main.gd` is under 1,300 lines with no function over 60 | `check_rules.py` |
| 10 | Every sample save opens, and year one plays through with 0 problems in both ways to play | the full run |

Each part ends with a read-only review and a full run that passed.

## Out of scope

- New screens, a new look for the sheets, or new art. The coin pictures already exist.
- Changing any price, wage or reward.
- Controller support and changing the keys.
- Splitting `park.gd`, `jobs.gd` and `talking.gd`. They go with the pieces that touch them.

## Questions, with suggested answers

1. **O6a (coins) before O6b (screens)?** Suggested: yes. You see something sooner, and neither needs the other.
2. **Do townsfolk say "coins" too?** Today Esme says "Ten gold, ranger" and "10g". Suggested: yes, coins everywhere, and only the money word in their lines changes.
3. **Is one rule for closing screens right:** Esc closes the top screen, and so does the key that opened it? Suggested: yes. E also keeps closing the sheets it closes today, so no habit breaks.
4. **Long words in a tile: a second line, or cut with "..."?** Suggested: a second line, and the tile grows. Nothing is hidden.
