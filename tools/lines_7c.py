"""Phase 7c's content (the people), written by the lab from the spec and the
spoiler addendum. Rows marked spoiler stay out of the sample sheets.
Merged by tools/gen_7c.py. Voice: plain, warm, a little wry; never
worried, never disappointed, no guilt, no numbers.
"""

# Lines shown in play (merged into wellbeing_lines). Spoiler kinds are
# marked in SPOILER_KINDS.
LINES = {
    # Townsfolk on the ranger's day off, and close friends any day.
    "greet": {
        "day_off": [
            "\"{ranger}! A day off? Good for you.\"",
            "\"Look who's out of uniform. Morning, {ranger}.\"",
            "\"{ranger}! Nice to see you with nowhere to be.\"",
            "\"Day off, {ranger}? Don't let anyone hand you a clipboard.\"",
            "\"Well, if it isn't {ranger}, off duty.\"",
            "\"{ranger}. You look rested. Suits you.\"",
        ],
        "close": [
            "\"There you are, {ranger}.\"",
            "\"Hello, {ranger}.\"",
            "\"{ranger}! Just the person.\"",
            "\"Morning, {ranger}.\"",
        ],
    },
    # Missed plans: understanding, never hurt. Townsfolk voice.
    "missed": {
        "supper": [
            "\"We figured you got caught out there. Saved you a plate.\"",
            "\"No harm done. The stew's better on the second day anyway.\"",
            "\"Thought you might be stuck behind the weather. Glad you're back.\"",
        ],
        "cards": [
            "\"We played without you. You'd have won, probably.\"",
            "\"No cards last night? Next time. I'll deal you a good hand.\"",
        ],
        "walk": [
            "\"I went the long way anyway. It was nice. Next time, with you.\"",
            "\"Busy week? Come by whenever suits.\"",
        ],
        "fishing": [
            "\"Fish weren't biting anyway. Another morning.\"",
            "\"I kept your spot on the dock warm. There'll be other times.\"",
        ],
        "stars": [
            "\"Clouded over half the night anyway. We'll try again.\"",
            "\"We missed you, but there'll be other nights.\"",
        ],
        "picnic": [
            "\"I sat by the lake anyway. It was nice. Next time, with you.\"",
            "\"I heard the day ran away from you. Another day off, then.\"",
        ],
        "book_club": [
            "\"We saved the best argument for when you're there.\"",
            "\"You didn't miss much. Someone still hasn't finished the book.\"",
        ],
    },
    # Invitations, as they arrive (narrator).
    "invite": {
        "supper": ["{name} has asked you to supper this evening.", "A note from {name}: supper tonight, if you're free.", "{name} would like you over for supper this evening."],
        "cards": ["{name} wonders if you'd like a game of cards this evening.", "A note from {name}: cards tonight, bring nothing."],
        "walk": ["{name} asks if you'd walk out with them this afternoon.", "A note from {name}: a walk this afternoon, if you're about."],
        "fishing": ["{name} asks if you'd like to go fishing this afternoon.", "A note from {name}: \"Fishing, later? I've a spare rod.\""],
        "stars": ["{name} says there should be shooting stars tonight, from the town green.", "A note from {name}: meteor shower tonight, on the green."],
        "picnic": ["{name} wonders if you'd share your day off with a picnic by the lake.", "A note from {name}: \"A picnic? Your day off, our lake.\""],
    },
    # When the ranger left something on someone's step.
    "thanks": {
        "any": [
            "\"Was that you, with the {item} on my step? Thank you.\"",
            "\"Those {item} made my whole day. Don't think I don't know who.\"",
            "\"Somebody left me {item}. I have my suspicions.\"",
            "\"The {item} on my step. That was kind.\"",
            "\"Thank you for the {item}. It's the little things.\"",
        ],
    },
    # After having a friend over on the porch.
    "host": {
        "any": ["{name} heads home in the last of the light.", "You wave {name} off down the road.", "The porch is quiet again, in a nice way."],
    },
    # Memories of what helped (check-in page, first person).
    "memory": {
        "read": ["Last time I felt this way, an afternoon with a book helped. Maybe read for a while?", "A good book helped before. Might again."],
        "sit_while": ["When I was this tired before, a long sit by the water set me right.", "Sitting a while helped, last time."],
        "sit_quietly": ["Ten quiet minutes helped, last time. Worth a try.", "Sitting quietly helped before."],
        "swim": ["A swim set me right last time.", "The lake helped, last time."],
        "walk": ["A walk with someone helped before.", "Last time, getting out with a friend helped."],
        "friend": ["Supper with {friend} helped last time. Maybe drop by?", "Seeing {friend} helped before."],
        "stargaze": ["Last time, a night under the stars helped.", "The stars helped before."],
        "garden_time": ["Pottering in the garden helped last time.", "Getting my hands in the dirt helped before."],
        "nap": ["A proper nap helped, last time.", "Sleep helped before. It usually does."],
        "pet_play": ["Playing with {pet} helped last time.", "{pet} helped, last time. {pet} usually does."],
    },
    # The seasonal check-in page.
    "season": {
        "helped": [
            "Most of all, {what} helped this {season}.",
            "Looking back, it was {what} that did me good.",
            "This {season} it was {what}, more than anything.",
        ],
        "aim_did": [
            "I said I'd {aim} more this {season}, and I did.",
            "I meant to {aim} more this {season}. I managed it, too.",
        ],
        "aim_not": [
            "I meant to {aim} more this {season}. There's always next time.",
            "Didn't {aim} as much as I hoped. The {season} was busy. That's alright.",
        ],
        "quiet": ["A quiet {season}, mostly. That's alright.", "A busy {season}. The next one can be gentler."],
    },
    # Staff.
    "staff": {
        "tired": [
            "{name} catches your eye. \"Go home, we'll finish up here.\"",
            "\"You look done in,\" says {name}. \"Go on, we've got it.\"",
            "{name} takes the toolbag off you. \"Home. Now. Nicely.\"",
        ],
    },
    # Visitors.
    "visitor": {
        "card": [
            "There's a thank-you card in the suggestion box, with a tent drawn on it.",
            "A visitor left a card in the box: \"Best trip ever. Thank you, Ranger.\"",
            "A child's card in the suggestion box: a sun, a tent, and a very tall ranger.",
        ],
    },
    # Visitors noticing the work, when a job finishes.
    "completion_meaning": {
        "any": [
            "A family stops to thank you for the new bench.",
            "That family said it was their best trip ever. Worth it.",
            "A hiker nods as they pass. \"Nice work, Ranger.\"",
        ],
    },
    # The pet.
    "pet": {
        "greet": ["{pet} meets you at the door.", "{pet} is very glad you're home.", "{pet} has been waiting by the door, by the look of it."],
        "bed": ["{pet} slept at the foot of the bed again.", "You wake with {pet} warm against your feet."],
        "after_play": ["{pet} flops down, very pleased with the whole business.", "{pet} would happily go again."],
    },
}

LINES["journal"] = {
    "gift_received": ["Found something on the porch from {friend}.", "{friend} left me something. Just because."],
    "book_club": ["Book club on the green. Someone still hadn't finished the book.", "Talked books on the green all afternoon."],
    "wrote_home": ["Wrote home. Kept it short. Mostly about the lake.", "Wrote to Mom and Dad."],
    # 0.10.6/0.10.7: a day without proper meals, noticed gently in the
    # journal. Never saying what was eaten (tracker #81).
    "meals_missed": [
        "Didn't stop for lunch today.",
        "Lunch never quite happened today.",
        "Too busy for lunch today. Tomorrow I'll stop.",
    ],
    "meals_none": [
        "Lived on snacks today. The stove's been feeling left out.",
        "No proper meal today. Tomorrow, something hot.",
        "Ate on the move all day, and not much of it.",
    ],
    "mapped": ["Mapped {place} today. The map's getting fuller.", "Put {place} on the map.", "{place} is on the map now."],
    "site_opened": ["Opened {place} today. Visitors will be glad.", "{place} is open again. It looks like itself.", "Got {place} open. Good day's work."],
}

# Kinds whose rows are spoilers (the surprises).
SPOILER_KINDS = {"rare", "porch", "pet_rare", "last_ranger", "year"}

LINES_SPOILER = {
    "rare": {
        "fav_first_winter": ["First snow! Your favorite. The whole meadow's gone quiet and new."],
        "fav_first_summer": ["The first proper swimming day. Your favorite season, at its best."],
        "fav_first_spring": ["First flowers by the trail! Your favorite season, starting properly."],
        "fav_first_autumn": ["The first turning leaves. Your favorite season, right on time."],
        "good_year": ["A whole year of early nights and good company. You can feel it in your bones."],
        "hundred_moments": ["The journal's getting full. A lot of small good things, written down."],
        "sit_water": ["A heron lands close, closer than they ever come, and stays a long while.", "For a moment the whole lake is pink and gold, and nobody else is here to see it."],
        "sit_night": ["The aurora, faint and green, right over the water. Lucky.", "An owl lands on the branch above you and looks down, unbothered."],
        "fresh_after_chief": ["You feel sharper than you have in weeks. The Chief knew what they were doing."],
    },
    "pet_rare": {
        "any": [
            "{pet} brings you a perfectly round grey stone, and seems very proud of it.",
            "{pet} falls asleep halfway through playing, mid-pounce.",
            "{pet} drops a single blue feather at your feet. Where from, you couldn't say.",
        ],
    },
    "last_ranger": {
        "bench": ["\"The last ranger used to sit on that bench by the lake,\" Wren says. \"Same one you like.\" Then she changes the subject."],
        "book": ["Inside the cover, in tidy pencil: a name you don't know, and a pressed fern. Someone loved this book before you."],
    },
}

# The surprise kindnesses, person by person. kind: porch (left on the porch
# with a note), made (made for the ranger), passing (a small act, a line
# only), remember (marks the favourite season's first day).
# notice: only when they've noticed the ranger is low. season: only then.
KINDNESS = {
    "wren": [
        ("porch", "cinnamon_rolls", 2, "Made too many. Thought of you. W.", False, ""),
        ("porch", "muffin", 2, "The good ones, before the regulars got to them. W.", False, ""),
        ("porch", "hot_chocolate", 1, "For the cold walk home. W.", True, "winter"),
        ("passing", "", 0, "Wren saved you the last cinnamon roll. It's wrapped on the counter with your name on it.", False, ""),
    ],
    "rosa": [
        ("porch", "tamales", 2, "Still warm if you're quick. Rosa.", False, ""),
        ("porch", "pozole", 1, "Soup for a long week. Rosa.", True, ""),
        ("porch", "wildflower_bunch", 1, "From the window boxes. They were showing off. R.", False, "summer"),
    ],
    "teo": [
        ("porch", "bean_chili", 1, "Low and slow, like I said. Teo.", False, ""),
        ("porch", "churros", 2, "Practice batch. Be honest. T.", False, ""),
    ],
    "marge": [
        ("made", "wool_socks", 1, "These are the good ones. Don't tell the customers. Marge.", False, "autumn"),
        ("made", "walking_stick", 1, "Nell found this in the back. It wants walking with. M.", False, ""),
        ("passing", "", 0, "Someone has already shovelled the station path. The boot prints look like Marge's.", False, "winter"),
    ],
    "nell": [
        ("made", "knitted_hat", 1, "Practice knitting. The bobble is on purpose. Nell.", False, "winter"),
        ("porch", "wildflower_bunch", 1, "Picked these on my way past. Nell.", False, "spring"),
    ],
    "agnes": [
        ("porch", "book_tales_from_the_dusk_river", 1, "Overdue, and nobody's asking for it back. Agnes.", False, ""),
        ("porch", "book_small_hours", 1, "I thought of you on page twelve. A.", True, ""),
    ],
    "bev": [
        ("made", "knitted_scarf", 1, "First frost tonight. Wrap up. Bev.", False, "winter"),
        ("porch", "jam_jar", 1, "Strawberry. The good batch. Bev.", False, ""),
        ("porch", "cookies_note", 1, "Biscuits for a long week. No need to return the plate. Bev.", True, ""),
    ],
    "gus": [
        ("made", "walking_stick", 1, "Had a bit of ash left over. Seemed a shame. Gus.", False, ""),
        ("passing", "", 0, "The porch step that wobbled doesn't any more. A curl of fresh shaving says Gus was here.", False, ""),
    ],
    "sol": [
        ("porch", "wildflower_bunch", 1, "Painted these, then thought you should have the real ones. Sol.", False, ""),
        ("porch", "loaf", 1, "Baked when I should have been painting. Sol.", True, ""),
    ],
    "lyle": [
        ("porch", "jam_jar", 1, "On behalf of a grateful town. Personally, also. L. Pruitt.", False, ""),
        ("passing", "", 0, "A memo from the Mayor's office, under the door: \"Well done. That is all.\"", False, ""),
    ],
    "esme": [
        ("porch", "rose_hip_tea", 2, "The cards said you'd want this. Esme.", True, ""),
        ("passing", "", 0, "A single tarot card is tucked in the door frame: the Star. Esme's handwriting on the back: \"Keep this one.\"", False, ""),
    ],
    "pip": [
        ("porch", "cookies_note", 1, "I made these for the ranger. That's you. From Pip.", False, ""),
        ("porch", "wildflower_bunch", 1, "For the station. Pip.", False, "spring"),
    ],
    "dot": [
        ("porch", "loaf", 1, "Day-old is the best for toast. Dot.", False, ""),
        ("porch", "apple", 4, "Bruised, but they've got a lot of life in them. Like the rest of us. Dot.", True, ""),
    ],
}

# Who invites the ranger to what, and the vignette and hours for each.
INVITES = {"wren": "cards", "rosa": "supper", "teo": "fishing", "marge": "walk", "nell": "stars", "agnes": "walk", "bev": "supper",
           "gus": "fishing", "sol": "walk", "lyle": "supper", "esme": "stars", "pip": "fishing", "dot": "supper"}
INVITE_KINDS = {
    # kind: (vignette, from, to, minutes, meal, place)
    "supper": ("supper_friend", 1020, 1260, 90, True, "town"),
    "cards": ("supper_friend", 1080, 1320, 90, False, "town"),
    "walk": ("walk_friend", 780, 1080, 60, False, "town"),
    "fishing": ("fishing_invite", 900, 1170, 90, False, "water"),
    "stars": ("stargaze", 1260, 1500, 60, False, "town"),
    "picnic": ("picnic_two", 660, 960, 90, True, "water"),
}

# The Chief: one sign-off, always the same.
CHIEF_SIGN = "Keep the kettle on,\nThe Chief"
CHIEF = {
    "welcome": ["Welcome to Dusk River, Ranger {ranger}.\n\nThe station's yours. The radio works when it feels like it, the stove is good, and the roof only leaks over the boots. The park needs a great deal doing; you'll find the clipboard by the door.\n\nLook after yourself out there. The last ranger forgot to, sometimes.\n\nThere's a handbook in your journal. Read it or don't. I wrote half of it."],
    "season_spring": ["Spring. The park wakes up whether we're ready or not. Visitors will follow the thaw, so keep an eye on the trails.\n\nAnd you? Write and tell me how you're keeping. Properly, not the official version."],
    "season_summer": ["Summer's here. Busy months: more visitors, longer days, more ways to wear yourself thin.\n\nTake the long evenings. That's what they're for. How are you doing?"],
    "season_autumn": ["Autumn. The visitors thin out and the colours come in. My favourite season, not that anyone asked.\n\nHow are you keeping? Eat something hot."],
    "season_winter": ["Winter. The park goes quiet, and some of the sites close. Spend more time in town; that's not slacking, that's sense.\n\nHow are you doing out there? Keep warm."],
    "days_off": ["You took your day off nearly every week this season. That's rarer than you'd think. Good."],
    "care": ["Just a note. No reports needed.\n\nThe work will keep. Eat something warm, see someone, sleep. In that order, if you can.", "Thinking of the station today. The stove does better if you sit by it now and then. So do rangers."],
    "extra_off": ["Take tomorrow. I've arranged cover.\n\nDon't argue. The park will be fine. Go and do nothing in particular."],
    "good_weeks": ["Your reports have sounded like someone who sleeps. Keep it up.", "Six good weeks in a row. I noticed. That's all."],
    "parcel": ["Something for the cupboard. Cocoa's the good kind. Don't share it with the badgers.", "A book from my own shelf. It's been read by better rangers than either of us. Pass it on when you're done.", "Socks. Good wool. You'll thank me in February."],
}
CHIEF_PARCEL_ITEMS = [["cocoa_tin"], ["book_the_old_park_service"], ["wool_socks"]]

FAMILY_SIGN = "Love,\nMom and Dad"
FAMILY = {
    "season": [
        "Dear {ranger},\n\nThe garden here is doing its best. Your father has opinions about the tomatoes. {news}\n\nWrite when you can. No need for anything long.",
        "Dear {ranger},\n\nIt rained all week here, so we read your last letter twice. {news}\n\nWe think of you out there with all those trees.",
        "Dear {ranger},\n\nYour father found your old canoe paddle in the garage and got very quiet for a minute. {news}\n\nAll our love to the park.",
        "Dear {ranger},\n\nThe neighbour's dog still waits by our gate in the mornings, like yours used to. {news}\n\nKeep warm, eat well, you know the rest.",
    ],
    "birthday": ["Dear {ranger},\n\nHappy birthday, from both of us. We'd send a cake but it would arrive as crumbs. There's a card instead.\n\nYour father says to tell you you were born on a day very like this one.",
                 "Dear {ranger},\n\nHappy birthday. We lit a candle at supper and sang, badly. The cat left the room."],
    "news": {
        "site": "So the park has a new place open. Your father wants a map with an X on it.",
        "friend": "You mention {friend} a lot. We're glad you've a friend there.",
        "hobby": "So you're a {hobby} now. Your grandmother would have liked that.",
        "festival": "The {festival} sounds wonderful. Did you dance? Your father says you won't tell us.",
        "pet": "Give {pet} a scratch from us.",
        "heron": "Your father wants to know if the heron is still on the lake.",
        "none": "Tell us about your lake. You used to swim in ours till your lips went blue.",
    },
    "parcel": [
        ("knitted_hat", "Your mother knitted a hat. It's not lopsided, it's 'characterful'."),
        ("recipe_card_family", "Grandma's pancake recipe, on the old card. Mind the stain, it's historic."),
        ("book_north_by_canoe", "A book from your old shelf. You read it under the covers with a torch, we know you did."),
    ],
}

# Family sayings for the weekly quotes, after the first family letter.
FAMILY_SAYINGS = [
    ("Mom always said", "Put the kettle on first. Then decide."),
    ("Dad always said", "Leave every campsite better than you found it."),
    ("Mom always said", "Nobody ever regretted an early night."),
    ("Dad always said", "If you can't fix it, sit with it a minute. Then fix it."),
    ("Mom always said", "Wear the hat. Your ears will thank you."),
    ("Dad always said", "A good walk sorts most things out."),
    ("Mom always said", "Eat something green. A pickle doesn't count."),
    ("Dad always said", "The fish don't care what time you got up."),
    ("Mom always said", "Call someone. They're probably wondering about you too."),
    ("Dad always said", "Measure twice. Then have a sandwich."),
    ("Mom always said", "Rain's just weather. Go anyway."),
    ("Dad always said", "There's always time for pie."),
]

# The yearly review's new section, the Chief's words (spoiler).
YEAR = {
    "open": ["And now the other review. The one that isn't about the park."],
    "days_off_most": ["You took your day off nearly every week this year. That's rarer than you'd think."],
    "days_off_some": ["You took your days off more often than not. Do it more next year."],
    "friends": ["You've friends in Humdrum now. I hear things."],
    "hobby": ["Someone tells me you've taken up {hobby}. Good. Every ranger needs something that isn't the park."],
    "close_good": ["The park grew well, and so did you."],
    "close_plain": ["The park did well. Next year, let it do well with you in it a bit more."],
}

# Activities 7c adds: invitations, the book club, the pet, writing home,
# having a friend over.
ACTIVITIES = [
    {"id": "invite", "threads": {"heart": 0.35, "mind": 0.05}, "full": 60, "places": ["town", "water", "porch", "home"], "social": True,
     "vignettes": {"any": "supper_friend"}, "drift": "town", "touch": {"supper_friend": "lamp", "walk_friend": "leaves", "fishing_invite": "ripples", "stargaze": "stars", "picnic_two": "ripples"}},
    {"id": "book_club", "threads": {"heart": 0.3, "mind": 0.1}, "full": 60, "places": ["town"], "social": True, "from": 840, "to": 1020,
     "vignettes": {"any": "book_club"}, "drift": "town", "touch": {"book_club": "bunting"}},
    {"id": "have_friend_over", "threads": {"heart": 0.3}, "full": 60, "places": ["porch", "home"], "social": True, "from": 1020, "to": 1290,
     "vignettes": {"any": "porch_two"}, "drift": "porch", "touch": {"porch_two": "fireflies"}},
    {"id": "pet_play", "threads": {"heart": 0.2, "mind": 0.05}, "full": 30, "places": ["home", "porch", "meadow"], "needs": "pet",
     "vignettes": {"any": "pet_play"}, "drift": "pet", "touch": {"pet_play": "tail", "cat_play": "tail"}},
    {"id": "pet_walk", "threads": {"heart": 0.15, "body": 0.1}, "full": 60, "places": ["outdoors", "meadow", "porch", "water"], "needs": "dog", "exercise": True, "nature": True,
     "vignettes": {"any": "pet_walk"}, "drift": "pet", "touch": {"pet_walk": "leaves"}},
    {"id": "write_home", "threads": {"heart": 0.25}, "full": 30, "places": ["home"],
     "vignettes": {"any": "letters"}, "drift": "writing", "touch": {"letters": "lamp"}},
]

MORE_DRIFT = {
    "pet": ["{pet} brings the ball back, very pleased with themselves.", "{pet} has decided your lap is theirs now.", "{pet} chases a leaf with total commitment.", "{pet} sneezes, then looks at you as if it was your fault."],
    "writing": ["You chew the end of the pencil, thinking what to say.", "You decide not to mention the bear. Or maybe just a little.", "You cross a word out, then write it back in.", "The lamp hums. The page fills slowly."],
}

# A phrase for each activity, for the season page and memories.
PHRASES = {
    "read": ("afternoons with a book", "read"), "sit_while": ("sitting by the water", "sit by the water"),
    "sit_quietly": ("a few quiet minutes", "sit quietly"), "nap": ("the odd nap", "nap"), "stretch": ("morning stretches", "stretch"),
    "swim": ("swimming", "swim"), "skate": ("skating", "skate"), "snowshoe": ("snowshoeing", "snowshoe"), "wash": ("a hot wash", "wash up"),
    "birdwatch": ("the birds", "watch the birds"), "sketch": ("sketching", "sketch"), "stargaze": ("the stars", "look at the stars"),
    "garden_time": ("the garden", "potter in the garden"), "invite": ("time with friends", "see friends"),
    "book_club": ("the book club", "go to the book club"), "have_friend_over": ("friends on the porch", "have friends over"),
    "pet_play": ("playing with the pet", "play with the pet"), "pet_walk": ("walks with the dog", "walk the dog"),
    "write_home": ("writing home", "write home"),
}
