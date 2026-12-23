# Magical Firsts (M2 piece 2, tracker #193)

**Specced 22 Dec 2026.** Mark's idea (18 Dec): "A short vignette before each major magical first's completion screen ... e.g. the final stone, the first sketch of Gord." He moved it up to piece 2 so there's something fun early.

- **Pillar:** Weird, cozy and unexplained.
- **Milestone:** M2 Vertical Season, piece 2.
- **Estimate:** **1.5 lab days.** The lab stops and asks Mark at 2.5.
- **Spoilers:** this file counts moments and names only the two Mark named himself. What each scene shows is in the lab's sealed notes.

## What the player sees

The first time something truly strange happens, the game stops for a breath. The screen fades to a small night, dusk or rain scene of that moment, a few things in it move, and one line of text appears under it. It lasts a few seconds, then any key carries on to what came before: the finishing card, or the "new sketch" message. Each scene plays once in a game, never again.

Nothing is explained. No scene gives a reward, asks a question or says what to do.

## The moments

Seven, all reachable in a first spring:

| Kind | How many |
|---|---|
| A site's puzzle solved for good (Mark's final stone) | 1 |
| A strange creature sketched or photographed for the first time (one is Gord) | 4 |
| A strange neighbor's first job finished, before its finishing card | 2 |

If a job asks a question as it finishes, the question comes first, then the scene, then the card.

Later magical firsts (summer to winter, Hollowpine, the far bank) are not in M2's slice. Each is one more row in the table when its season gets its turn.

## Systems used

| Part | Owner (system map) | What changes |
|---|---|---|
| Which scene is due, and that it plays once | First Days (48), which already owns the first night's picture | A short waiting list of scenes. "Already played" is a fact (D3), so what is saved keeps its shape |
| What starts one | Wildlife (56), Regions, Jobs' "job done" signal | Each tells First Days that it happened. They decide nothing about scenes |
| The scenes | A new table, `spoiler_first_scenes` (D8) | Ground, trees, who is in it, where they move, the light, the line |
| The screen | Cards and pictures (83): `first_scene_screen.gd`, built on `first_night_screen.gd` | It reuses the first night's fade, any-key and hint. A second file because the first draws one fixed picture and this one builds its picture from a table row |
| What comes up when play is free | `main.gd` | This block (journal pages, finishing cards, map changes) moves to `scripts/ui/up_next.gd`, and scenes go first in it. A new file because Mark's rule is that a piece touching `main.gd` splits what it touches |

The pictures are built from art Mark has already made. No new art is needed.

## Done when

| # | Given / when / then | Proof |
|---|---|---|
| 1 | Given a new game, when the last stone is struck right, then its scene is due once, and before the finishing card | `test_magical_firsts.gd` |
| 2 | Given a creature with a scene, when it is first sketched, or first photographed without a sketch, then its scene is due; a second look brings nothing | `test_magical_firsts.gd` |
| 3 | Given a neighbor's job with a scene, when it finishes, then the scene comes before the card | `test_magical_firsts.gd` |
| 4 | Given a scene has played, when the game is saved and loaded, then it never plays again | `test_magical_firsts.gd` |
| 5 | Given a 0.11.57 or 0.11.58 save where the moment is already past, when it loads, then no scene pops up | `test_magical_firsts.gd` |
| 6 | Every row's pictures, words and trigger exist | `test_magical_firsts.gd` and the data check |
| 7 | While a scene is up the clock stops, messages wait, and any key ends it after a breath; the finishing card follows | `test_magical_firsts.gd` |
| 8 | Year one plays through with 0 problems in both ways to play | `test_year_one` |

## Out of scope

- New pictures, sounds or music. Sound comes with piece 6.
- Replaying a scene from a menu.
- Moments outside the first spring, and other seasons' looks: a scene is drawn in spring colors even if its moment comes in winter.
- The rest of `main.gd`'s split, which goes with O6.

## Questions, with suggested answers

1. **The scenes are built from your existing sprites, enlarged, with small movements. Is that right, or would you rather draw full pictures for some?** Suggested: play these first. If one deserves a full picture, the lab adds it to the next art request.
2. **Are later firsts right to wait for their own season?** Suggested: yes.
