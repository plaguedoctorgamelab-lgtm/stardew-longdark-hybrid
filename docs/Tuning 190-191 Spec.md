# Tuning batch #190 and #191 (M1, after O1)

Mark, 19 Dec: "Before O3, do the #190/#191 tuning batch I'll feel in play, then send me a build."

- **Pillar served:** a calm ranger's life. Early days feel small and easy, and the forest feels wild.
- **Milestone:** M1. It is the "one thing Mark will feel" after O1 (his answer 4, 18 Dec).
- **Estimate:** half a lab day.

## What is wrong today

**#190: too much trash, and damage and wear start too soon.** The first days hand out 22 pieces of litter round the gate: 6 for Spruce Up the Gate, then 16 for Winter's Mess on day 3. As soon as sites open, each bathroom loses 4 of its 100 per use, so it turns grubby after 15 uses. With spring's 3 parties a site a day, that is about two days. Each visitor without a can nearby drops litter 3 times in 8, and a litter job comes up at only 5 pieces.

**#191: too many animals at the gate, too few in the forest.** Animal homes are picked within 34 tiles of one of 9 landmarks, and the station, right by the gate, is one of them. A lab probe of 7 mornings found these homes within 40 tiles of the station:

- 23 of 182 homes in all (13%);
- 7 of them moose;
- 11 of them rabbits.

The forest is mostly empty between its landmarks.

## The change

| What | Owner | From | To |
|---|---|---|---|
| Winter's Mess litter (dropped / to pick up) | `jobs.json` winter_mess | 16 / 15 | 8 / 7 |
| A litter job comes up at | `jobs.litter_template_min` | 5 pieces | 8 pieces |
| Bathroom wear and visitor litter in the first spring | `upkeep.first_spring_share` (new), used in park.gd | x1 | x0.5 |
| How often each landmark is chosen for a home | `wildlife.anchor_weights` (new), used in wildlife.gd | all equal | station 0.2, the rest 1 |
| Kinds that never make a home near the station | `wildlife.wild_kinds` / `wildlife.quiet_tiles` (new) | none | moose and bear, within 50 tiles |
| How far round a landmark a home is sought | `wildlife.home_search_tiles` | 34 | 48 |

After the first spring, bathrooms and litter wear as they do today, so later seasons keep their work. The numbers live in tuning and content (D6, D8). The code change is one multiplier in park.gd and a weighted landmark pick in wildlife.gd, the systems that already own both.

## Acceptance

- Given a new game, when Winter's Mess comes, then it drops 8 litter and asks for 7 (test_tuning_190_191).
- Given the first spring, when visitors use a bathroom and drop trash, then wear and the litter chance are half of what they are in summer (test_tuning_190_191).
- Given 7 mornings, when homes are laid, then no more than 5% are within 40 tiles of the station, none of them moose or bear, and there are no fewer homes in all (test_tuning_190_191).
- The year-one simulation still passes with 0 problems (test_year_one), along with the full suite.

## Out of scope

#195 (the pack frame), M2's far-forest feel, and visitor numbers.
