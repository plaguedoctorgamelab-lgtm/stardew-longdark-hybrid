"""Phase 7b's lines, merged into data/content/wellbeing_lines.json by
tools/gen_7a_lines.py. The same voice guide: plain, warm, a little wry; no
numbers, no orders, no guilt. Drafts for the designer to sample.
"""

LINES = {
    # Short lines that float up during a vignette, about one each game half
    # hour. Second person, present tense, never about wellbeing directly.
    "drift": {
        "water": [
            "A heron lands on the far shore.",
            "Mist lifts off the water.",
            "A fish jumps, and the rings spread out to nothing.",
            "The wind changes, and the lake turns from silver to blue.",
            "A loon calls somewhere out of sight.",
            "Two ducks argue about something, then forget it.",
            "The water laps at the stones, patient as anything.",
            "A dragonfly lands on your boot, thinks better of it.",
        ],
        "meadow": [
            "A chipmunk inspects your boot and leaves, unimpressed.",
            "The grass ripples like something is running through it. Only the wind.",
            "Somewhere, a woodpecker is hard at work.",
            "A bee works the clover, one flower at a time.",
            "A cloud the shape of a moose drifts over.",
            "The smell of warm grass and pine.",
        ],
        "porch": [
            "The porch boards creak as they cool.",
            "A jay lands on the rail and looks you over.",
            "The light slides slowly across the meadow.",
            "Somebody's dog barks, far off down the road.",
            "The wind chimes find a tune, then lose it.",
        ],
        "reading": [
            "You lose track of the page you were on.",
            "The stove ticks as it cools.",
            "One more chapter. Then maybe one more.",
            "You turn a page and the story turns with it.",
            "You read the same line twice, because it was good.",
            "Somewhere in the book, it starts to rain.",
        ],
        "quiet": [
            "The wind in the pines.",
            "Your shoulders drop a little.",
            "In, and out.",
            "A bird, somewhere. Then quiet again.",
            "Your hands rest open on your knees.",
        ],
        "nap": [
            "The fire settles with a soft crack.",
            "Somewhere a clock you don't own is ticking.",
            "The book slips a little on your chest.",
        ],
        "wash": [
            "The water runs hot, then hotter.",
            "Steam fogs the little window.",
            "Somewhere under the trail dust, there you are.",
        ],
        "swim": [
            "The cold water takes your breath away, then gives it back.",
            "You float, and the sky is all there is.",
            "A minnow nibbles your toe and darts off.",
            "The sun is warm on your face, the lake cool on your back.",
        ],
        "winter": [
            "Your breath makes little clouds in the morning air.",
            "Snow slides off a branch with a soft hush.",
            "The ice sings, a long low note, somewhere out in the middle.",
            "A chickadee follows you a while, curious.",
            "The cold makes your cheeks burn, in a good way.",
        ],
        "garden": [
            "A worm surfaces, offended, and goes back down.",
            "The seedlings lean toward the light.",
            "A butterfly checks every flower, twice.",
            "Your knees are muddy. The garden doesn't mind.",
        ],
        "birds": [
            "A flash of red in the alders. Gone before you're sure.",
            "Two notes, again and again, from somewhere high up.",
            "A bird lands close, cocks its head at you, and leaves.",
            "The binoculars find a nest you'd walked past a dozen times.",
        ],
        "sketch": [
            "The heron holds still for you. Good heron.",
            "You rub out a line and try again.",
            "The pencil finds the shape of the far bank.",
            "The water won't sit still for its portrait.",
        ],
        "stars": [
            "The stars come out one at a time, then all at once.",
            "A satellite crawls across the sky, minding its business.",
            "A shooting star. You almost missed it.",
            "The Milky Way spills across the sky like flour.",
            "An owl calls, and another answers.",
        ],
        "town": [
            "Someone laughs over by the bandstand.",
            "The smell of coffee drifts from the Percolator.",
            "A kid runs past with a kite that won't go up.",
            "Bunting stirs in the breeze.",
        ],
        "camp": [
            "The fire pops and sends up a spark.",
            "An owl calls, and another answers.",
            "The stars come out one at a time, then all at once.",
            "Something small rustles past in the dark. Probably small.",
        ],
    },
    # A short narrator line when a quiet activity ends (sometimes silent).
    "after": {
        "read": ["You mark your page and close the book.", "You come back to the room slowly, the way you do after a good chapter.", "The story will keep till next time."],
        "sit_while": ["That was a good sit.", "You get up slowly, not quite ready to.", "The view will be there next time too."],
        "sit_quietly": ["You open your eyes. Everything's where you left it.", "A little lighter than when you sat down.", "Quiet, and then a little more quiet."],
        "nap": ["Twenty minutes in the armchair. You feel almost human.", "You wake from the nap with the book still open on your chest.", "A good nap. The afternoon looks brighter."],
        "stretch": ["Everything creaks, then everything's fine.", "Loosened up and ready.", "You feel taller. You probably aren't."],
        "swim": ["You come out of the lake tingling all over.", "Wet hair, warm sun, nowhere to be.", "That swim was a good idea."],
        "skate": ["Pink-cheeked and pleased with yourself.", "You only fell over once. Well, twice.", "The ice holds a hundred loops behind you."],
        "snowshoe": ["Your legs know they've been somewhere.", "A long white quiet, and you in it.", "Back with snow in your boot tops and a grin."],
        "wash": ["A hot shower after a long trip. The best thing.", "Clean, warm, and smelling faintly of pine soap.", "You feel like a new ranger. A damp one."],
        "birdwatch": ["You lower the binoculars with a happy sigh.", "Some birds came, some didn't. All good.", "You add a little tick to the list."],
        "sketch": ["The sketch isn't bad. The heron might disagree.", "Another page filled.", "Not perfect, but it's yours."],
        "stargaze": ["Your neck is stiff and your head is full of stars.", "The sky was very big tonight.", "You fold the blanket, still looking up."],
        "garden_time": ["The garden looks loved.", "Dirt under your nails and a full watering can.", "The seedlings seem pleased. Hard to tell with seedlings."],
    },
    # A short line when a job finishes (A full life only), by Mind.
    "completion": {
        "bright": [
            "Done already. You're in the swing of it today.",
            "That went well. You stand back and admire it a moment.",
            "Easy work on a good day.",
            "Good, honest work. It shows.",
            "You whistle as you pack up the tools.",
        ],
        "neutral": [
            "Done. One less thing.",
            "Good enough to last the season.",
            "You wipe your hands on your trousers. Next.",
            "That's that.",
            "Another one off the clipboard.",
        ],
        "flat": [
            "Finished. Didn't feel much about it.",
            "Done, though your mind was somewhere else the whole time.",
            "You finish, and stare at it for a moment, then move on.",
            "It's done. You're not sure where the last hour went.",
        ],
        "fresh": [
            "Quick work. The rest did you good.",
            "You're sharper than you were last week.",
            "That flew by. Rested hands work faster.",
        ],
    },
    # Hobbies, found by trying: the journal notices, then they deepen.
    "hobby_notice": {
        "birdwatching": ["I think I'm becoming a bit of a birdwatcher.", "I keep bringing the binoculars, just in case. That's a hobby now, apparently."],
        "sketching": ["I think I'm turning into someone who sketches.", "The sketchbook's filling up. I might be an artist. A small one."],
        "photography": ["I take a lot of pictures these days. On purpose, even.", "I think I've got the photography bug."],
        "gardening": ["I think the garden's become my thing.", "I check on the seedlings before the coffee now. That's a gardener, isn't it."],
        "stargazing": ["I keep finding reasons to be up after dark. Stargazer, I suppose.", "I know a few constellations by name now. Proud of that."],
        "cooking": ["I think I actually like cooking now.", "The station kitchen's starting to feel like mine."],
        "reading": ["I'm reading more than I have in years.", "There's always a book on the go now. Good."],
    },
    "hobby_deepen": {
        "birdwatching": ["A bird I couldn't name a month ago. I can now.", "Heard it before I saw it. Knew it straight away.", "The bird list's getting longer.", "Spotted one I'd been hoping for."],
        "sketching": ["The sketches are getting better. Even the trees look like trees.", "Drew the heron. It looks like a heron this time.", "Filled a whole page and liked most of it."],
        "photography": ["Got the light just right for once.", "A picture worth keeping.", "Waited for the moment, and it came."],
        "gardening": ["The garden's doing better than ever.", "Learned which bed gets the morning sun.", "Something's coming up that I don't remember planting. Exciting."],
        "stargazing": ["Found a constellation by myself tonight.", "The star chart's soft at the folds now.", "Picked out a planet. Pretty sure it was a planet."],
        "cooking": ["Made something without the recipe. It worked.", "Got the seasoning right first time.", "Cooked for one and it felt like a treat."],
        "reading": ["Another book finished. The shelf's filling up.", "Reading a bit every evening now.", "I read the end slowly so it would last."],
    },
    # The slow day.
    "slow": {
        "wake": [
            "You don't feel up to much today. That's allowed.",
            "It's nearly eleven. The day can start slowly.",
            "A slow sort of day. Nothing needs doing that can't wait.",
            "The clipboard can stay on its nail today.",
            "You wake late, and let yourself.",
            "Today's for small things: tea, the porch, a book maybe.",
        ],
        "pet": [
            "Your {pet} has decided you need company today.",
            "{pet} curls up against your feet and stays there.",
            "{pet} won't leave your side this morning. Fair enough.",
            "{pet} brings you a toy, then decides your lap is better.",
        ],
        "after": [
            "Yesterday was gentle. It helped.",
            "A quiet day did what quiet days do.",
            "You feel more like yourself this morning.",
            "Rested. Properly rested.",
        ],
    },
    # Books.
    "book": {
        "done": ["Finished {book}. I'll miss it.", "Closed {book} on the last page and sat a while.", "{book}: done. What a good one.", "Finished {book}. Already want someone to talk to about it."],
        "loved": [
            "{name} hands back {book} with a grin. \"Couldn't put it down.\"",
            "{name} is still talking about {book}. \"How did you know?\"",
            "\"{book} kept me up till all hours,\" says {name}. \"Thank you.\"",
            "{name} gives {book} back like a treasure. \"Have you got another?\"",
        ],
        "liked": [
            "{name} gives back {book}. \"That was nice. Thanks for thinking of me.\"",
            "\"{book} was good,\" says {name}. \"Not my usual, but good.\"",
            "{name} returns {book} with a bookmark still in it. \"I enjoyed it.\"",
        ],
        "library_new": [
            "Someone's left a new book in the free library.",
            "A book's turned up in the little library box. A visitor's, probably.",
        ],
    },
    # The evening journal: moments offered before bed, first person.
    "journal": {
        "water": ["The lake was very still today.", "Sat by the water a while. Should do that more.", "The heron came back to the lake."],
        "view": ["The view from the outlook was clear all the way to the ridge.", "Watched the light change over the valley."],
        "meadow": ["The meadow was full of bees.", "Lay in the grass and watched the clouds go over."],
        "birds": ["Saw a {creature} today.", "Watched a {creature} for longer than I meant to."],
        "stars": ["The stars were out properly tonight.", "Saw a shooting star. Made a wish. Not telling."],
        "rain": ["Rain all day. The stove kept me company.", "Listened to the rain on the roof."],
        "snow": ["Snow all day. Everything went quiet.", "The first snow I've had time to watch."],
        "friend_meal": ["Ate supper with {friend}.", "{friend} and I talked over lunch till the plates were cold."],
        "talk": ["Good talk with {friend} today.", "{friend} laughed at my terrible joke. Twice."],
        "gift": ["Gave {friend} something they liked. Their face.", "Made {friend}'s day, I think."],
        "lent": ["Lent {book} to {friend}. I think they'll love it.", "{friend} has {book} now. Can't wait to hear."],
        "festival": ["The {festival}. What a day.", "The whole town at the {festival}."],
        "job": ["Finished {job}.", "{job}: done, and done properly."],
        "book_done": ["Finished {book}. I'll miss it.", "Got to the end of {book}."],
        "wash": ["That hot shower after a long trip.", "Washed the trail off. Bliss."],
        "swim": ["Swam in the lake. Cold, then perfect."],
        "skate": ["Skated on the lake. Fell over once. Worth it."],
        "meal_made": ["Made {meal} and it actually worked.", "Cooked {meal} from scratch. Not bad at all."],
        "hobby": ["I think I'm becoming a bit of a {hobby_person}."],
        "garden": ["The garden's coming along.", "Got my hands in the dirt today."],
        "hard": ["Didn't do much today. The tea was good, though.", "A quiet day. That's alright.", "Not much to say about today. Tomorrow's new."],
    },
}

# Who in Humdrum loves which kind of book, and how they let it slip.
TASTES = {
    "wren": (["mystery", "poetry"], "I can't resist a good mystery. Don't tell me the ending."),
    "rosa": (["romance", "cookbook"], "Give me a love story and a quiet evening, and I'm happy."),
    "teo": (["adventure", "cookbook"], "Anything with a map in the front. That's my kind of book."),
    "marge": (["how_to", "adventure"], "Books that teach you to do something. Novels make me fidget."),
    "nell": (["romance", "folk_tales"], "I like the old stories. Foxes and wishes and all that."),
    "agnes": (["local_history", "poetry"], "Local history, every time. You'd be amazed what Humdrum got up to."),
    "bev": (["mystery", "romance"], "A whodunit with a bit of romance. Perfect."),
    "gus": (["how_to", "local_history"], "Something practical. I like learning how things were built."),
    "sol": (["poetry", "nature"], "Poems, mostly. And anything about birds."),
    "lyle": (["local_history", "mystery"], "Town histories. Strictly professional interest, of course."),
    "esme": (["folk_tales", "poetry"], "Old tales. The truer the better, if you know what I mean."),
    "pip": (["adventure", "nature"], "Adventure books! Ones with rangers in."),
    "dot": (["cookbook", "mystery"], "Cookbooks. I read them like novels."),
}

GENRE_WORDS = {"mystery": "mystery", "romance": "love story", "adventure": "adventure", "poetry": "book of poems",
               "folk_tales": "book of folk tales", "nature": "nature book", "local_history": "local history",
               "cookbook": "cookbook", "how_to": "how-to book"}

# The ranger's own books: invented, read a chapter at a sitting.
# (id, title, genre, chapters, reflection, skill, teaches)
BOOKS = [
    ("the_lighthouse_ledger", "The Lighthouse Ledger", "mystery", 5, "The keeper did it. I should have known from chapter two.", "", ""),
    ("murder_at_moose_lodge", "Murder at Moose Lodge", "mystery", 4, "Nobody at Moose Lodge was who they said. Least of all the moose.", "", ""),
    ("letters_to_a_lighthouse", "Letters to a Lighthouse", "romance", 4, "They found each other in the end. I may have cheered.", "", ""),
    ("the_ferryman_s_daughter", "The Ferryman's Daughter", "romance", 5, "A slow, sweet book. I'll think about the last page for a while.", "", ""),
    ("north_by_canoe", "North by Canoe", "adventure", 5, "Three hundred miles of river and one very stubborn cook.", "", ""),
    ("the_last_fire_tower", "The Last Fire Tower", "adventure", 4, "A storm, a tower and a radio that wouldn't quit. Good stuff.", "", ""),
    ("small_hours", "Small Hours", "poetry", 3, "Short poems about mornings. A few of them stuck.", "", ""),
    ("rain_on_tin", "Rain on Tin", "poetry", 3, "I read the one about the kettle twice.", "", ""),
    ("the_fox_who_kept_time", "The Fox Who Kept Time", "folk_tales", 4, "Old stories, and the fox always wins. Fair enough.", "", ""),
    ("tales_from_the_dusk_river", "Tales from the Dusk River", "folk_tales", 4, "Half of these I'd swear happened here.", "", ""),
    ("a_field_guide_to_small_things", "A Field Guide to Small Things", "nature", 4, "I'll never look at moss the same way.", "foraging", ""),
    ("trees_of_the_north_woods", "Trees of the North Woods", "nature", 5, "Turns out I'd been calling half the trees by the wrong name.", "lore", ""),
    ("humdrum_before_the_railway", "Humdrum Before the Railway", "local_history", 4, "Humdrum was very nearly called Grumble. I'm glad it isn't.", "surveying", ""),
    ("the_old_park_service", "The Old Park Service", "local_history", 4, "Rangers have been doing this a long time. Nice to know.", "trailcraft", ""),
    ("one_pot_suppers", "One-Pot Suppers", "cookbook", 3, "Everything in one pot, and the pot does the work.", "", "hearty_stew"),
    ("the_orchard_kitchen", "The Orchard Kitchen", "cookbook", 3, "Apples, it turns out, go with everything.", "", "apple_crisp"),
    ("trail_building_by_hand", "Trail Building by Hand", "how_to", 4, "A dozen tricks for laying trail I wish I'd known last spring.", "trailcraft", ""),
    ("the_handy_woodworker", "The Handy Woodworker", "how_to", 4, "Measure twice, cut once. Now I know why.", "woodcraft", ""),
]

# Quiet activities. threads: share of a full lift for each thread; full:
# minutes for the full effect in a day (more adds nothing).
# places: home, shelter, porch, water, view, meadow, outdoors, town, garden, camp, ice, bath.
# vignettes: place -> picture, or "any".
ACTIVITIES = [
    {"id": "read", "threads": {"mind": 0.25}, "full": 60, "places": ["home", "shelter", "porch", "town", "camp", "water", "meadow", "view"], "needs": "book",
     "vignettes": {"home": "read_stove", "shelter": "read_stove", "camp": "campfire", "any": "porch"}, "drift": "reading", "touch": {"read_stove": "fire", "campfire": "fire", "porch": "leaves"}, "hobby": "reading"},
    {"id": "sit_while", "threads": {"mind": 0.2}, "full": 60, "places": ["porch", "water", "view", "meadow", "town", "camp", "home"], "nature": True,
     "vignettes": {"porch": "porch", "water": "lakeshore", "view": "meadow", "meadow": "meadow", "town": "town_green", "camp": "campfire", "home": "winter_window"},
     "drift_by_place": {"porch": "porch", "water": "water", "view": "meadow", "meadow": "meadow", "town": "town", "camp": "camp", "home": "winter"},
     "touch": {"porch": "leaves", "lakeshore": "ripples", "meadow": "grass", "town_green": "bunting", "campfire": "fire", "winter_window": "snow"}},
    {"id": "sit_quietly", "threads": {"mind": 0.35}, "full": 20, "places": ["home", "shelter", "porch", "water", "view", "meadow", "camp", "outdoors"], "nature": True,
     "vignettes": {"any": "sit_quietly"}, "drift": "quiet", "touch": {"sit_quietly": "breath"}},
    {"id": "nap", "threads": {"body": 0.1}, "full": 30, "places": ["home", "shelter"], "from": 660, "to": 1020,
     "vignettes": {"any": "nap"}, "drift": "nap", "touch": {"nap": "fire"}},
    {"id": "stretch", "threads": {"body": 0.15}, "full": 20, "places": ["porch", "home", "meadow", "camp"], "to": 660, "exercise": True,
     "vignettes": {"any": "stretch"}, "drift": "porch", "touch": {"stretch": "mist"}},
    {"id": "swim", "threads": {"body": 0.2, "mind": 0.1}, "full": 30, "places": ["water"], "seasons": ["summer"], "exercise": True, "wash": True, "warm_weather": True,
     "vignettes": {"any": "swim"}, "drift": "swim", "touch": {"swim": "ripples"}},
    {"id": "skate", "threads": {"body": 0.2, "mind": 0.1}, "full": 30, "places": ["ice"], "seasons": ["winter"], "exercise": True, "nature": True,
     "vignettes": {"any": "skate"}, "drift": "winter", "touch": {"skate": "snow"}},
    {"id": "snowshoe", "threads": {"body": 0.2, "mind": 0.1}, "full": 60, "places": ["outdoors", "meadow", "view", "water"], "seasons": ["winter"], "exercise": True, "nature": True,
     "vignettes": {"any": "snowshoe"}, "drift": "winter", "touch": {"snowshoe": "snow"}},
    {"id": "wash", "threads": {"body": 0.15}, "full": 20, "places": ["home", "shelter", "bath"], "wash": True,
     "vignettes": {"any": "shower"}, "drift": "wash", "touch": {"shower": "steam"}},
    {"id": "birdwatch", "threads": {"mind": 0.2}, "full": 60, "places": ["outdoors", "meadow", "water", "view", "porch"], "needs": "binoculars", "from": 300, "to": 1200, "nature": True,
     "vignettes": {"any": "birdwatch"}, "drift": "birds", "touch": {"birdwatch": "leaves"}, "hobby": "birdwatching"},
    {"id": "sketch", "threads": {"mind": 0.2}, "full": 60, "places": ["water", "view", "meadow", "porch", "outdoors"], "needs": "sketchbook", "from": 360, "to": 1260, "nature": True,
     "vignettes": {"any": "sketch"}, "drift": "sketch", "touch": {"sketch": "ripples"}, "hobby": "sketching"},
    {"id": "stargaze", "threads": {"mind": 0.25}, "full": 60, "places": ["view", "meadow", "outdoors", "water", "porch", "camp"], "night": True, "clear_sky": True, "nature": True,
     "vignettes": {"any": "stargaze"}, "drift": "stars", "touch": {"stargaze": "stars"}, "hobby": "stargazing"},
    {"id": "garden_time", "threads": {"body": 0.1, "mind": 0.15}, "full": 60, "places": ["garden"], "seasons": ["spring", "summer", "autumn"], "from": 360, "to": 1200,
     "vignettes": {"any": "garden"}, "drift": "garden", "touch": {"garden": "butterfly"}, "hobby": "gardening"},
]

HOBBIES = ["birdwatching", "sketching", "photography", "gardening", "stargazing", "cooking", "reading"]
HOBBY_PEOPLE = {"birdwatching": "birdwatcher", "sketching": "sketcher", "photography": "photographer", "gardening": "gardener",
                "stargazing": "stargazer", "cooking": "cook", "reading": "reader"}

HANDBOOK = [
    ("welcome", "From the Chief",
     "Welcome to the park service. You'll find the work hard and the hours odd, and you'll love most of it. This little book is about the rest of you: the part that has to keep going all year. Read it when you like. Keep it in your pack."),
    ("body", "Your body",
     "Sleep is the first tool in the kit. Most rangers find that going to bed at about the same time each night does them more good than any one long lie-in. Eat proper meals, hot ones when you can; a packed lunch on a log is a proper meal. Walking keeps you going; a swim, a skate or a stretch on the porch keeps you glad of it. A hot wash after a long trip is worth the walk home."),
    ("mind", "Your mind",
     "Nobody can work every day and stay sharp. Take your day off, and take it properly. Most rangers find that a little time by the water, a few times a week, does them good. So does a book, a hobby kept up, or ten quiet minutes doing nothing at all. Stop at the views. That's what they're for."),
    ("heart", "Your heart",
     "A park is lonely work if you let it be. See people. Eat with them when you can. Lend a book, leave some berries on a step, write home. You'll find the town is glad of you, and you of it."),
    ("low_day", "On a low day",
     "Eat something warm. Step outside, even for a minute. See someone, or let someone see you. Go easy on yourself: the park will keep. And know that it passes. It always does."),
    ("day_off", "Why we insist on the day off",
     "The park service has learned this the long way: rangers who rest are rangers who last. The trails don't mind waiting a day. You'll come back to them quicker for it, and see them better too."),
]

NEW_RECIPES = [
    # id, inputs, energy, warmth, meal, teacher (book or person)
    ("hearty_stew", {"kale": 1, "squash": 1, "wild_onion": 1}, 100, 40, True, "book:one_pot_suppers"),
    ("corn_chowder", {"corn": 2, "milk": 1}, 90, 35, True, "person:dot"),
    ("bean_chili", {"beans": 2, "tomato": 1}, 110, 30, True, "person:teo"),
    ("apple_crisp", {"apple": 2, "oats": 1, "butter": 1}, 60, 10, False, "book:the_orchard_kitchen"),
    ("wild_rice_soup", {"mushrooms": 2, "wild_onion": 1, "kale": 1}, 90, 40, True, "person:agnes"),
    ("cinnamon_rolls", {"flour": 1, "butter": 1, "sugar": 1}, 50, 5, False, "person:wren"),
]
RECIPE_NAMES = {"hearty_stew": "Hearty stew", "corn_chowder": "Corn chowder", "bean_chili": "Bean chili", "apple_crisp": "Apple crisp",
                "wild_rice_soup": "Wild rice soup", "cinnamon_rolls": "Cinnamon rolls"}
RECIPE_USES = {"hearty_stew": "A thick, warming supper", "corn_chowder": "A creamy soup for a cold evening", "bean_chili": "A filling supper with some kick",
               "apple_crisp": "A sweet treat, warm from the pan", "wild_rice_soup": "A nourishing bowl for a long day", "cinnamon_rolls": "A treat for a slow morning"}
TEACH_LINES = {
    "dot": "Dot writes out her corn chowder recipe on the back of a receipt. \"Don't skimp on the milk.\"",
    "teo": "Teo shows you his bean chili, start to finish. \"Low and slow. That's the secret.\"",
    "agnes": "Agnes copies her mother's wild rice soup from a card in a library book. \"It's been waiting for someone.\"",
    "wren": "Wren slips you her cinnamon roll recipe. \"Not a word to the regulars.\"",
}

HOBBY_ITEM_DESC = {
    "sketchbook": "For sketching (T) by the water, at a view or in the meadow.",
    "bird_list": "A little list to tick off the birds you see.",
    "star_chart": "The night sky, mapped. For clear nights at the outlook.",
}
