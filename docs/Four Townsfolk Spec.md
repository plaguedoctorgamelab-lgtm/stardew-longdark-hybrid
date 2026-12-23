# The Four Townsfolk (M2 piece 4)

**Specced and approved 23 Dec 2026 (yes to all four questions).** **Built 23 Dec** in 0.11.61 and 0.11.62 (t1 to t5), waiting for Mark to play it, with 51 new lines instead of about 45: a daily spring needed the extra ones.

- **Pillar:** Neighbors, not errands.
- **Milestone:** M2 Vertical Season, piece 4.
- **Who:** Wren, Marge, Bev and Sol.
- **Goal** (from the M2 plan): a spring of daily visits doesn't feel repeated, their spring scenes and favors play cleanly, their pictures are final, and Mark signs them off.
- **Estimate:** **4.5 lab days** (the lab stops and asks at 6.5), ending with a check build.

How talk works stays as `docs/Town Talk Spec.md` says. The one change to it is question 1, a proposal until Mark says yes.

## What a spring sounds like today

Measured 23 Dec on 0.11.60: one talk a day with each of them, at 11 am where they are, for 28 days, in three different games. Favors, town news and things done in the park were left out, so a real spring repeats a little less.

| | Different lines in 28 days | Repeats | First repeat |
|---|---|---|---|
| Wren | 18 to 19 | 9 to 10 | day 9 |
| Marge | 17 to 18 | 10 to 11 | day 9 or 10 |
| Bev | 17 to 18 | 10 to 11 | day 12 to 16 |
| Sol | 15 to 17 | 11 to 13 | day 12 to 16 |

Why:

- **An old line beats a new one.** Once a line has rested a week, a line about the weather, the hour or friendship is picked again before a plain line the player has never heard. Wren's day 9 is a repeat while four of her lines are still unheard.
- **There aren't enough lines.** Even with that fixed, Sol runs out first.
- **Spring is missing.** One line of the four's belongs to spring (Wren's rhubarb muffins). Each has one line for rain.
- **Nobody mentions a birthday.** Bev's and Sol's both fall in spring.
- **Marge has no early favor.** Wren, Bev and Sol each have one a new ranger can reach in spring. Marge's first comes at 6 hearts, with a tower to open.

A chat every day alone reaches 4 hearts by the end of spring. With two liked gifts a week it is about 7. So the scenes at 2 and 4 hearts, and often 6, belong to this season.

## The pieces

| Piece | What changes | Estimate |
|---|---|---|
| t1 New before old | A line you have never heard comes before one you have (question 1). A test plays a spring of daily visits with each of the four | 0.5 |
| t2 Spring lines | About 45 new lines from Mark's voice sheets: Wren 8, Marge 12, Bev 12, Sol 13. Spring, rain, their day off, the days before and after Lantern Night, and a birthday line for Bev and Sol | 1.5 |
| t3 Scenes and favors | Every scene up to 6 hearts and every spring favor played from start to finish on the real screens, and what is wrong fixed. One small spring favor for Marge (question 3) | 1 |
| t4 `talking.gd` split | The visitors' talk, the Gazette, the Humdrum Hour and the welcome move to files of their own. `talking.gd` goes from 2,170 lines to under 1,500, and its numbers go to tuning. No change to play | 1 |
| t5 Pictures and check build | Every face, sprite and scene picture looked at in play. Wren's portrait (question 4) goes in an art request | 0.5 |

**What Mark will feel:** a month of mornings at the Percolator where Wren keeps having something new to say.

## Systems used

| System (system map) | What changes |
|---|---|
| The ledger's one line picker | Never-heard lines first |
| Tables `dialogue`, `again_lines`, `town_favors`, `text` | New rows, by their existing rules |
| Talking | Split. New files only because Mark's rule says a file over 1,500 lines is split when it is touched |
| Heart events, favors | Fixes only |

Nothing about the save changes shape. Lines already heard are remembered in today's saves, so games from 0.11.57 on open and carry on.

## Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given a new game, when the ranger talks once a day to each of the four for all of spring, in five different games, then nobody says the same day's line twice | `test_four_townsfolk.gd` |
| 2 | Given someone with a line never heard that fits now, when they are talked to, then no line heard before is said | `test_four_townsfolk.gd` |
| 3 | Every new line that names a time, weather, season, day or person has the matching condition | the town check in the full run |
| 4 | Given Bev's or Sol's birthday, when they are talked to, then they mention it, and on no other day | `test_four_townsfolk.gd` |
| 5 | Given each spring favor of the four, when it is taken and its steps are done, then it finishes and pays | `test_four_townsfolk.gd` |
| 6 | Given each scene up to 6 hearts, when its hearts, place and hour are right, then it plays to its end and is not offered again | `test_four_townsfolk.gd` |
| 7 | `talking.gd` is under 1,500 lines with no function over 60 | `check_rules.py` |
| 8 | Every sample save opens, and year one plays through with 0 problems in both ways to play | the full run |
| 9 | Mark plays a spring week with the four and signs them off | Mark |

It ends with a read-only review and a full run that passed.

## Out of scope

- The other ten townsfolk. They get question 1's change, but no new lines.
- New ways to talk, new choices in the row, and everything on the Town Talk Spec's "off for now" list.
- Scenes at 8 and 10 hearts, dating, and other seasons.

## Questions, with suggested answers

1. **Should a line you have never heard come before one you have?** This changes how lines are picked, which the Town Talk Spec keeps from the Town Engine Spec. It retires nothing; festival lines still come first on the day; no favor, job or scene depends on the order. Suggested: yes, for everyone in town.
2. **May the lab write the 45 new lines from your voice sheets?** The Town Talk Spec left new lines out. They would be ordinary day's chat, marked as drafts, and you would hear them in play. Suggested: yes.
3. **One small spring favor for Marge?** She is the only one of the four without one a new ranger can reach. Suggested: yes, a short one for the Outfitters, asked from 1 heart like the others.
4. **Is Wren's portrait final?** Her four faces wear an olive field jacket, but in town she wears a yellow apron. They also have no backdrop, while Marge's, Bev's and Sol's have a cream one. Suggested: redraw her four faces in the apron, with the backdrop, in one small art request.
