"""Phase 6c's words: text.json for what the designer may read, spoiler_text
for the mysteries' answers and the hidden things. Rows tagged _6c; safe to
run again. Run after gen_6c.py: python -I tools/gen_6c_text.py
"""
# RETIRED (M0 fix 3, decision D8, 17 Dec 2026): this script sits outside the
# content chain and would undo later work if run. It refuses to run. Its rows
# are now maintained by the chain (see memory for the chain top) until the
# chain retires in M1.
import sys as _sys
print("%s is retired (M0, decision D8): it would undo later work. Not run." % __file__.replace("\\", "/").rsplit("/", 1)[-1])
_sys.exit(3)

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_6c as G  # noqa: E402

TEXT = {
    # items, recipes, the landing
    "item_thermos": "Washed thermos",
    "item_thermos_empty": "Thermos",
    "item_thermos_coffee": "Thermos of coffee",
    "item_signal_lamp": "Signal lamp",
    "item_elf_stamp": "Elf stamp",
    "item_old_tin": "Old biscuit tin",
    "item_old_badge": "Old ranger badge",
    "item_old_photo": "Old photo",
    "item_postcard_sites": "Postcard: the trailhead",
    "item_postcard_map": "Postcard: the map",
    "item_postcard_visitors": "Postcard: the picnic",
    "item_postcard_upkeep": "Postcard: the tidy camp",
    "item_postcard_wildlife": "Postcard: the moose",
    "item_desc_thermos": "Empty, and washed by somebody else. A keepsake.",
    "item_desc_thermos_empty": "A green steel thermos. Fill it with coffee to take somewhere cold.",
    "item_desc_thermos_coffee": "Hot coffee in a thermos, for a cold night somewhere.",
    "item_desc_signal_lamp": "A hand-cranked lamp on a tripod. Set it up beside Static Tower to signal across the lake.",
    "item_desc_elf_stamp": "A tiny wooden stamp. Stamp a sign with it, and it stays put.",
    "item_desc_old_tin": "A dented biscuit tin with a lake on the lid. A keepsake.",
    "item_desc_old_badge": "An old brass ranger badge, older than yours. A keepsake.",
    "item_desc_old_photo": "Two young rangers at Skull Lake, squinting into the sun. A keepsake.",
    "item_desc_postcard_sites": "A framed postcard from the Chief. Hang it on a wall.",
    "item_desc_postcard_map": "A framed postcard from the Chief. Hang it on a wall.",
    "item_desc_postcard_visitors": "A framed postcard from the Chief. Hang it on a wall.",
    "item_desc_postcard_upkeep": "A framed postcard from the Chief. Hang it on a wall.",
    "item_desc_postcard_wildlife": "A framed postcard from the Chief. Hang it on a wall.",
    "recipe_signal_lamp": "Signal lamp",
    "recipe_use_signal_lamp": "A lamp to signal across the lake from beside Static Tower.",
    "recipe_use_thermos_coffee": "Hot coffee to carry somewhere cold.",
    "recipe_thermos_coffee": "Fill the thermos with coffee",
    "structure_nose_landing": "The landing",
    # the mysteries, as the Log names them
    "book_mysteries": "Mysteries",
    "yr_mystery_ranger": "The last ranger",
    "yr_mystery_lighthouse": "The lighthouse keeper",
    "yr_mystery_signs": "The wandering signs",
    "yr_clue_logged": "A clue for {mystery}. It's in the Log.",
    "yr_page_found": "Journal page {n} of {of}.",
    "yr_cave_almost": "The steps go down further than your lantern reaches. With {n} of the last ranger's pages, you feel you're close to knowing where they lead.",
    "log_mystery_clues": "{n} of {of} found",
    "log_mystery_done": "Solved",
    "log_mystery_open": "Still a mystery",
    "log_page_missing": "A page still to find",
    "log_page_n": "Page {n}",
    "log_clue_missing": "A clue still to find",
    "log_lh_radio": "Static Tower's radio has a second, very quiet station that reads tomorrow's weather.",
    "log_lh_tune": "The Teeth play a tune of long and short notes.",
    "log_lh_logbook": "Right Eye's logbook is dated a day ahead.",
    "log_lh_answered": "You flashed the tune back.",
    "log_signs_none": "Signs sometimes point somewhere else by morning.",
    "log_signs_badgers": "The badgers say it wasn't them.",
    "log_sightings": "Odd sightings",
    "log_sighting_bigfoot": "A tall shape at the tree line, deep in winter. Footprints. ?",
    # the lighthouse: the signal lamp
    "yr_lamp_up": "The signal lamp is up beside Static Tower, pointed at the lake.",
    "yr_lamp_day": "The lamp is for after dark.",
    "yr_lamp_unsure": "You don't know what to say to the lighthouse yet. ({n} of 3 clues)",
    "yr_lamp_ask": "Flash the Teeth's tune back to the lighthouse?",
    # the wandering signs
    "yr_sign_wandered": "Somewhere in the park, a sign has wandered overnight.",
    "yr_sign_wandered_note": "A sign was pointing somewhere else this morning. Nobody saw it move.",
    "yr_sign_turned": "You turn the sign back the right way.",
    "yr_sign_stamped": "You stamp the sign post. It looks very settled.",
    "yr_sign_stamped_already": "This sign has the stamp already.",
    # status
    "yr_status_0": "Forgotten backwater",
    "yr_status_1": "Local secret",
    "yr_status_2": "Weekend favourite",
    "yr_status_3": "Regional gem",
    "yr_status_4": "Famous destination",
    "yr_status_up": "The park is now a {status}.",
    "log_status": "Park status",
    "log_status_next": "Next: {status}",
    "log_second_home": "Second home: {place}",
    "log_no_second_home": "No second home yet. Sleep in a cabin or tower to make one yours.",
    "yr_status_letter_1": "From the Chief\n\nPeople in Humdrum have started saying the park's name like it's a secret worth keeping. The general store has put up a postcard rack. Don't let it go to your head.\n\nThe Chief",
    "yr_status_letter_2": "From the Chief\n\nWord is out: the park is a weekend favourite. There's a Saturday stall in the square now, and they'll pay fair for what you forage. Expect more visitors on weekends.\n\nThe Chief",
    "yr_status_letter_3": "From the Chief\n\nA regional gem, the paper says. Someone new has moved to Humdrum to open a bed and breakfast: a mapmaker, of all things. More campers will be coming.\n\nThe Chief",
    "yr_status_letter_4": "From the Chief\n\nA famous destination. The town has bought a bus. It stops at the park gate twice a day, and it is very yellow. Well done, ranger.\n\nThe Chief",
    # the review
    "log_review": "The Chief's review",
    "log_review_none": "The Chief writes his review on the evening of winter 28.",
    "yr_review_open": "THE CHIEF'S REVIEW, year {year}\n\n{ranger},",
    "yr_review_ranger": "Ranger",
    "yr_review_line": "{stamp}: {level}.",
    "yr_stamp_sites": "Sites open",
    "yr_stamp_map": "Map complete",
    "yr_stamp_visitors": "Visitors happy",
    "yr_stamp_upkeep": "Upkeep",
    "yr_stamp_wildlife": "Wildlife and the strange",
    "yr_level_1": "A start",
    "yr_level_2": "Coming along",
    "yr_level_3": "Good work",
    "yr_level_4": "Fine work",
    "yr_level_5": "Outstanding",
    "yr_review_sites_1": "There's more park out there than we've opened. It'll keep.",
    "yr_review_sites_2": "A good many sites open. People notice.",
    "yr_review_sites_3": "I don't think I've seen this much of the park open at once.",
    "yr_review_map_1": "The map has a lot of white on it still.",
    "yr_review_map_2": "The map is filling in nicely.",
    "yr_review_map_3": "Your map is better than mine ever was.",
    "yr_review_visitors_1": "The visitors are patient with us. Let's give them reasons.",
    "yr_review_visitors_2": "Visitors are leaving happy, mostly.",
    "yr_review_visitors_3": "I keep getting letters from visitors. Nice ones.",
    "yr_review_upkeep_1": "Mind the litter.",
    "yr_review_upkeep_2": "The park is kept well.",
    "yr_review_upkeep_3": "Spotless. I checked.",
    "yr_review_wildlife_1": "Keep your eyes open out there.",
    "yr_review_wildlife_2": "You know the park's creatures better than most.",
    "yr_review_wildlife_3": "The park's creatures trust you. That's rare.",
    "yr_review_close": "Another year. Same time next winter.",
    "yr_review_sign": "The Chief",
    "yr_postcard_gift": "With it, a framed postcard: {what}. It's in the station chest.",
    "yr_bigfoot": "Something very tall moved at the tree line. When you look again, there are only footprints.",
    "yr_bigfoot_note": "In the snow on the far bank: footprints much too big. Something tall at the tree line. ?",
    # the far bank's badges
    "badges_far_bank": "The far bank and the year",
    "badge_tip_far_bank_found": "Every site on the far bank found",
    "badge_tip_skull_on_map": "The skull on the map",
    "badge_tip_first_canoe": "First canoe trip",
    "badge_tip_first_cart": "First drive on cart trail",
    "badge_tip_nose_on_ice": "Walked to Nose Island on the ice",
    "badge_tip_nine_pages": "All nine journal pages",
    "badge_tip_lighthouse_answered": "The lighthouse answered",
    "badge_tip_sign_stayed": "A sign that stayed",
    "badge_tip_four_shadows": "The Ring's four shadows read",
    "badge_tip_sprite_night": "A night at the Sprite Market",
    "badge_tip_five_star": "Five-star review stamp",
    "badge_tip_famous": "Famous destination",
    # Humdrum
    "town_postcards": "A rack of park postcards. Somebody has bought the moose.",
    "town_saturday_closed": "A market stall, shut up. A chalkboard says SATURDAYS.",
    "town_saturday": "The Saturday stall buys forage at a better price.",
    "town_bnb_sign": "FAIRWEATHER B&B. A compass rose is painted on the sign.",
    "park_bus_stop": "THE PARK BUS. Twice a day, from Humdrum.",
    "park_bus_here": "The Humdrummer is at the gate, letting visitors off.",
    "home_only_station": "Decorating is for the station and the shelters. Take it home.",
    "town_saturday_title": "The Saturday stall",
    "town_empty_house": "An empty blue house. The curtains are drawn and the garden's gone wild.",
    "town_saturday_none": "You have nothing the stall buys. Forage from the park, they say.",
    "town_ottoline_name": "Ottoline Fairweather",
    "town_ottoline_1": "Oh! The ranger. I'm Ottoline. I made maps for forty years, and then I retired, and then I read about your park in the paper and bought a house. Is your map really shaped like a skull? I must see it.",
    "town_ottoline_2": "How much of the park have you mapped now? About {percent} in a hundred? Splendid. Most people never finish anything.",
    "town_ottoline_3": "My guests ask me which way to go. I tell them: follow the ranger's signs. Unless they've wandered.",
    "town_ottoline_4": "I've put a compass rose on the sign. Old habit. A house ought to know which way it faces.",
    "town_ottoline_5": "A good map is a kind of promise, I always say. It says: this is here, and you can come back to it.",
}

SPOILER = {
    # the last ranger's journal
    "yr_page_1": "\"Day one. The Chief drove me to the gate, wished me luck, and didn't get out of the truck. I asked why. He said the park and he have an understanding. I said what kind. He said the kind where I don't come in. Then he drove off. Cheerful man.\" — H.",
    "yr_page_2": "\"The radio here picks up two stations. One is ours. The other is so quiet I thought I'd made it up. It reads the weather. It was right about Tuesday, which it read on Monday, which is normal, and about Wednesday, which it also read on Monday, which is not.\" — H.",
    "yr_page_3": "\"Built a room in the big hollow tree. It's warm. It smells like pencils. The badgers have been inside twice and rearranged the cups.\" — H.",
    "yr_page_4": "\"From this tower you can see the whole lake. It's shaped like a skull. I'm not sure it was, last year.\" — H.",
    "yr_page_5": "\"Somebody lit the lighthouse on Right Eye. Nobody lives there. I rowed out: the lamp was warm and the door was unlocked and the logbook was filled in for tomorrow.\" — H.",
    "yr_page_6": "\"From up here, at night, I can see the lighthouse flashing. Long, short, long. It's not random. It's pointed at Static Tower. It's pointed at me.\" — H.",
    "yr_page_7": "\"The stones on the south shore hum when the sky lights up. Long and short. The same as the lighthouse. Somebody is calling somebody.\" — H.",
    "yr_page_8": "\"The steps on Nose Island go down under the lake. I'm going to have a look. Just a look. If I'm not back for supper, don't worry, and don't send the Chief: he isn't allowed in anyway.\" — H.",
    "yr_page_9": "\"If you're reading this, you came the long way. Bring coffee.\" — H.",
    "yr_pages_eight": "The last ranger's pages all lead one way: down the steps on Nose Island.",
    "yr_mayor_has_page": "The mayor pats a folded paper under their bottle-cap crown. It looks like a journal page. They look at your empty hands, then pointedly at the camp's bottle caps.",
    # the landing
    "yr_step_cold": "The top step is cold and very quiet.",
    "yr_step_hint": "There's a ring on the step, the size of a cup. Someone used to sit here with something warm.",
    "yr_step_not_now": "Not now. Something says: a winter night.",
    "yr_thermos_left": "You set the thermos on the top step, and climb back up into the cold.",
    "yr_thermos_waiting": "The thermos waits on the step.",
    "yr_thermos_back": "On the top step of Nose Island, where you left it: your thermos, empty and washed. Tucked under it, a damp folded note.\n\n\"Better than mine.\"",
    "yr_step_quiet": "The step is quiet. Somewhere below, a kettle ticks as it cools.",
    # the lighthouse keeper
    "yr_logbook_4": "\"Snow tomorrow. The kind that stays.\"",
    "yr_logbook_5": "\"The lake will be solid by morning. The new ranger will walk out on it, I expect.\"",
    "yr_logbook_6": "\"Someone new in the tower. Waved the light. Nothing back yet.\"",
    "yr_logbook_7": "\"Clear and cold. The stones will sing tonight.\"",
    "yr_logbook_8": "\"Thermos would be nice.\"",
    "yr_logbook_9": "\"They'll answer soon. About time.\"",
    "yr_lamp_answered": "You crank the signal lamp and flash the Teeth's tune across the dark lake: long, short, long.\n\nOn Right Eye Island the lighthouse stops turning. Then it flashes back. Long, short, long.",
    "yr_radio_reply": "The radio in the station crackles, and the very quiet voice comes in between forecasts: \"Heard you. Kettle's on.\"",
    "yr_lamp_hello": "Across the lake, the lighthouse blinks once at you. Hello.",
    # the wandering signs
    "yr_sign_clue_1": "Caught on the sign post: a crumb of honey cake. Badgers don't bake.",
    "yr_sign_clue_2": "Tied round the post: one fine red thread.",
    "yr_sign_clue_3": "In the mud at the foot of the sign: a footprint the size of your thumbnail.",
    "yr_sign_clue_4": "A smudge of red ink on the post, like a stamp half-pressed.",
    "yr_sign_clue_5": "Tucked behind the sign: a letter with no stamp, addressed to \"The Hollow Giant, round the back\".",
    "yr_sign_clue_6": "On the back of a park brochure, a route drawn in tiny careful lines: from shelter to shelter, the quickest way.",
    "yr_badgers_asked": "You ask the badgers about the signs.\n\nThey deny it at once, proudly, at length, and then deny it again in case you missed it. It's clear they wish very much that they had done it.\n\nOne adds, helpfully: \"We can't reach that high anyway.\"",
    "yr_elves_confess": "You show the elves the thread, the cake crumb and the brochure.\n\nThe smallest door opens a crack. A very small voice explains: the signs pointed the long way round. The elves only turned them to the post routes, which are better.\n\nThey give you a tiny wooden stamp. \"A sign with this on it,\" says the voice, \"we leave alone.\"",
    "yr_done_note_ranger": "The last ranger's journal: done. They're fine. They like it there. They liked the coffee.",
    "yr_done_note_lighthouse": "The lighthouse answered. Somebody is keeping the light.",
    "yr_done_note_signs": "The wandering signs: it was the elves, turning them to their post routes. The badgers are disappointed.",
    # the Wisp Road
    "yr_wisp_road_found": "You hang the wisp lantern by the door. At once, little lights gather in it, then drift away toward the other shelters, and back.\n\nAt dusk, step into the glow of a lantern like this, and the wisps can take you to another one.",
    "yr_lantern_hung": "You hang the wisp lantern by the door.",
    "yr_lantern_quiet": "The lantern is quiet. The wisps only travel at dusk.",
    "yr_lantern_alone": "The wisps circle, and settle. There's no other lantern for them to go to yet.",
    "yr_wisp_title": "The wisps can take you to...",
    "yr_wisp_inside": "No thanks: go inside",
    "yr_wisp_arrived": "Green-gold lights spin round you, and then you're at {place}, a little dizzy.",
    # the year-one review's last line
    "yr_review_close_1": "That's year one. You've done the park proud.\n\nSay hello to the lighthouse for me.",
    # hidden things
    "yr_heron": "On the ledge stands a heron as big as a house, quite still in the moonlight. It looks at you for a long moment, and then back at the river.\n\nSol's painting was right.",
    "yr_floorboard": "One floorboard is loose. Under it: a dented biscuit tin. Inside, an old brass ranger badge, and a faded photo of two young rangers at Skull Lake, squinting into the sun.",
    "yr_floorboard_empty": "Just the loose board, and the dust where the tin was.",
    "yr_vane": "A copper fish on a spike, pointing at the lake. The wind's from somewhere else entirely.",
    "yr_vane_aurora": "The copper fish has turned nose-up to the north, though there's no wind. Tonight, or tomorrow night, the sky will light up there.",
    "yr_stall13": "There's a thirteenth stall tonight, draped in dark blue. On it: a glove, keys, a hair ribbon, a pencil... everything anyone lost this year. Your {item} is there. The stallholder hands it back and won't take anything for it.",
    "yr_stall13_again": "The thirteenth stall has nothing more of yours.",
    "yr_library_card": "Nell lowers her voice. \"One of the raccoons from the far bank has a library card. Before you ask: yes, it's legitimate. They return things on time, which is more than I can say for the mayor.\"",
    "yr_gord_moose": "\"That was a very large man made of sticks,\" says Gord. He holds his coffee in both hands. \"I am fine. Is it every year?\"",
}


def main():
    G.put("text", [{"id": k, "text": v} for k, v in TEXT.items()])
    G.put("spoiler_text", [{"id": k, "text": v} for k, v in SPOILER.items()])
    print("6c words written")


if __name__ == "__main__":
    main()
