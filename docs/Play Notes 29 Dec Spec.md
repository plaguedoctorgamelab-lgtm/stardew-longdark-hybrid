# Play notes of 29 December: what gets built

From the lab, 29 December 2026. Mark said yes to all of it that evening. The reasons are in `docs/Play Notes 29 Dec Suggestions.md`.

**Milestone:** M3 (added from play). **Pillars:** Your day, your whim; A big park you open by exploring it. **Estimate:** 3 lab days (ask at 4.5). **Systems:** Forage (11 and its view), Pet (58), Far sites (50), Station and homes, Items and storage (38), Saves. No new manager: each part goes in the owner it has.

## A. Mushroom patches

- **A1.** Given a mushroom spot that has grown, when the ranger picks it, then one press gives three to five, and one line says how many. *test_a_patch_is_picked_in_one_press*
- **A2.** Over a whole autumn there are fewer places to find than before, and about as many mushrooms. *test_fewer_places_about_as_many_mushrooms*
- **A3.** Every patch is at the foot of a tree (within two tiles). *test_patches_are_by_trees*
- **A4.** The ranger stoops for about a second and the mushrooms come up one by one, each with its sound. Nothing can go wrong if the ranger walks off or the game is saved: they are in the pack from the press. *test_they_come_up_one_by_one*
- **A5.** The morning after rain, patches come up near trail the ranger dug, in any season but winter, and the first one met that day is worth a line. *test_rain_brings_patches_to_your_trails*
- **A6.** A full pack leaves what doesn't fit in the ground. *test_a_full_pack_leaves_the_rest*
- **A7.** The picture has a pale cap and a dark edge.

## B. The pet

- **B1.** The first time each kind of help happens, a line says what the pet is doing. After that a mark shows over the pet. *test_help_is_told_once_then_shown*
- **B2.** From five hearts, every few days, the dog digs something up on a walk, or the cat brings home a thing a visitor lost, and its owner sends a few coins. *test_hearts_bring_something*
- **B3.** At ten hearts there is one new picture, once. A stand-in until Mark draws it. *test_full_hearts_show_a_picture_once*
- **B4.** Rain fills the bowl. *test_rain_fills_the_bowl*

## C. Two campgrounds

- **C1.** Nose Island and Birch Point are opened as campgrounds: map it, clear the pitches, (raise the raft at Birch Point), join it to the trails (Birch Point), sign. *test_opening_a_campground*
- **C2.** Once open, campers come on some days in spring, summer and autumn: their tents stand, they are about, and they pay the camping fee. Nobody comes in winter. *test_campers_come_in_the_warm_seasons*
- **C3.** On those evenings, unless it rains, the fire is lit: it warms, you can cook and sit at it, and X hears a camper's story. *test_the_fire_of_an_evening*
- **C4.** The cave, the beach, the raft and the skating stay. *test_what_was_there_stays*
- **C5.** A game that had them open already has the campgrounds at once, with nothing to do again. *test_an_older_game_has_the_campgrounds*

## D. A storage trunk

- **D1.** A trunk is made at the workbench from planks and nails, known from the start. *test_a_trunk_is_made*
- **D2.** Set down in the station or a shelter you can furnish, X opens it, and it holds 20 kinds of thing. *test_a_trunk_holds_things*
- **D3.** A trunk with things in it can't be picked up, and says why. *test_a_full_trunk_stays_put*
- **D4.** What's in it is kept over saves, and counts when a job asks what the ranger owns. *test_a_trunk_is_saved_and_counted*
- **D5.** The Old trunk from the carpentry holds things too. *test_the_old_trunk_holds_things*

## Saves

Version 13, with a step and a sample save. *test_every_version_since_the_fresh_start_opens, test_an_older_game_has_the_campgrounds*

## Out of scope

Mark's winter pictures and the four festival vignettes, which came with his answer: kept as `art/raw/m4_winter_park.png` and `art/raw/m4_festival_vignettes.png` for M4. New art. Poisonous mushrooms. Any other campground.
