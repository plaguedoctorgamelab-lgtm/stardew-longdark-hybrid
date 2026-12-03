"""The long tables of lines for tools/gen_talk.py (Talking and Favors spec).
Every line is a draft, written from docs/Townsfolk Voice Sheets.md; play
finds the ones that don't work. Stages 2 and 3 add their tables here.
"""

# Dot Fairweather, the postmistress: precise, cheerful, tidy; hums between
# sentences; speaks in postal terms; never says what's in anyone's post.
DOT_LINES = {
    "dot_01": "You'll be the new ranger. Dot Fairweather, postmistress. Letters, parcels, stamps for every occasion. I keep the grocery downstairs too, on an honour jar.",
    "dot_02": "Morning! (Humming.) The first post's sorted. Lovely and tidy. I could weep.",
    "dot_03": "I know everyone's business from the envelopes alone, and I never tell a soul. That's the job, Ranger.",
    "dot_04": "Seed catalogs, spring's first post. Half the town orders radishes. Every year. Bless them.",
    "dot_05": "Summer post is all postcards. Wish you were here. Well, they are here. They post them to each other.",
    "dot_06": "Autumn's when the parcels get heavy. Jam, mostly. You can tell jam by the clink.",
    "dot_07": "Winter post comes late and leaves early. Like the light. I've a stamp for it somewhere.",
    "dot_08": "Rain's no trouble for the post. That's what the second envelope's for.",
    "dot_09": "Evening. The grocery's honour jar balanced to the penny again. This town, Ranger. This town.",
    "dot_10": "I've set aside the nicest stamps for your letters. The ones with the loons. Don't tell Bev.",
    "dot_11": "My mother ran the grocery and her mother before her. I took the post office as well. I like a thing that goes somewhere.",
    "dot_12": "First class, second class, and the Chief's class. His letters arrive exactly when they mean to.",
    "dot_13": "The mail truck's late again. I could set my watch by it if my watch were also late.",
    "dot_14": "Lovely hand, the Chief. Old-fashioned. Never smudges. I've opinions about his ink, but they're mine.",
    "dot_15": "A stamp is a small promise. This will get there. I like small promises. They add up.",
    "dot_16": "Esme posted a letter to herself and told me not to read the date. I never read the date. Signed for.",
    "dot_17": "Pip posted a drawing to a bigfoot. No address. I've filed it under 'pending'.",
    "dot_18": "Counter's dusted, stamps are squared, the scales are true. (Humming.) Now then. What can I do you for?",
    "dot_19": "Return to sender. Not you, Ranger. I'm practising my voice for it.",
    "dot_20": "Marge sends one postcard a year, every spring. Always to the same address. I've never once looked. I could tell you the postmark, but I won't.",
    "dot_fest_lantern": "I brought candles for everyone and forgot the matches. Signed, sealed, and unlit.",
    "dot_fest_midsummer": "Midsummer! The post office closes early and I don't mind a bit. (Humming.)",
    "dot_fest_samhain": "I'm a letter. Well, I'm wearing an envelope. Return to sender if found.",
    "dot_fest_bigfoot": "Big Foot Supper's the busiest night for postcards. Everyone wants to tell somebody they were there.",
}

# Tuning sections added by later stages: section -> dict.
TUNING = {}

# Stage functions, each called as stage(upsert, load, save, tag).
STAGES = []


# --- stage 2: meeting people ------------------------------------------------------------

# Each first meeting: the question (with two or three answers, each with a
# reply), and a welcome token for most. Lyle's comes at the welcome.
INTRODUCTIONS = {
    "wren": ("Coffee person or tea person? I won't judge. Much.",
             [("coffee", "Coffee", "Knew it. You've got the look. Back counter, every morning, I'll have it waiting."),
              ("tea", "Tea", "Tea. Lovely. I'll dust off the good pot, it's been sulking."),
              ("hot", "Whatever's hot", "A practical person. We'll get on, love.")],
             {"name": "A free coffee", "item": "coffee", "text": "Wren slides a cup across. \"First one's on the house. Don't tell anyone, they'll all want one.\""}),
    "rosa": ("When did you last eat something real?",
             [("morning", "This morning", "Good. Not good enough, but good."),
              ("yesterday", "Yesterday?", "Yesterday? Ay. Sit. Don't move."),
              ("define", "Define real", "Real is hot and on a plate and made by someone who loves you. So, here.")],
             {"name": "A plate from Rosa", "item": "tamales", "text": "Rosa puts a wrapped plate in your hands. \"Tamales. Eat them warm. Bring the plate back whenever.\""}),
    "teo": ("Do you, um. Do you listen to music out there? Or is it all, you know, birds?",
            [("birds", "Birds, mostly", "Birds are good. They don't, um. They don't mind if you get it wrong."),
             ("hum", "I hum", "Oh. Me too. Without noticing. Mom says I hum at the onions."),
             ("wind", "The wind's enough", "Yeah. Yeah, I get that. The wind's got good timing.")],
            None),
    "marge": ("Ever been up a real mountain?",
              [("yes", "Yes", "Good. Then you know to bring a layer."),
               ("not_yet", "Not yet", "Not yet's honest. We'll fix it."),
               ("hill", "Does a big hill count?", "Big hill counts. We start small.")],
              None),
    "nell": ("So what made you pick here? Out of everywhere?",
             [("park", "The park", "Huh. Fair. It's the best thing here. Don't tell Mom I said that."),
              ("job", "The job found me", "Lucky job. Mine just finds me behind a till."),
              ("deciding", "I'm still deciding", "Same. Let me know if you figure it out.")],
             None),
    "agnes": ("Did you know the last ranger?",
              [("no", "No", "No. Few did, properly. Odd thing to say. Still."),
               ("name", "Only the name", "The name is where the archive starts. It rarely ends there."),
               ("should", "Should I have?", "A good question. The archive is silent on that, for now.")],
              {"name": "A library card", "flag": "library_card", "text": "Agnes stamps a small card and hands it over. \"Your library card. Two weeks a book, and mind the corners.\""}),
    "bev": ("Now, is it true you sleep out there with the bears?",
            [("sometimes", "Sometimes", "I knew it! Wait till I tell everyone."),
             ("no_bears", "There are no bears", "That's what they want you to think, love."),
             ("not_saying", "I'm not saying", "Ooh. A mystery. I like you already.")],
            None),
    "gus": ("... You build?",
            [("a_bit", "A bit", "... Good."),
             ("not_yet", "Not yet", "... You will."),
             ("fix", "I fix things", "Hm. Better.")],
            None),
    "sol": ("What color is the lake, really? The photographs never agree.",
            [("green", "Green", "Green. I'd guessed blue. I'll mix both and see."),
             ("blue", "Blue", "Blue. Which blue, though? No, don't answer yet. Look again first."),
             ("changes", "It changes", "Of course it does. That's why the photographs argue.")],
            None),
    "lyle": ("Tell me, Ranger, are you the sort who likes a quiet life?",
             [("very", "Very", "Splendid! You'll fit right in. Nothing happens here, and we're very proud of it."),
              ("mostly", "Mostly", "Mostly is perfectly ordinary. We approve of mostly."),
              ("not_really", "Not really", "Ah. Well. The park's very lively, I'm told. And Humdrum will be here when you need a rest.")],
             None),
    "esme": ("Do you want to know the weather, or would you rather be surprised?",
             [("tell", "Tell me", "Rain on a Thursday. You'll be glad of it. Don't ask me which Thursday."),
              ("surprise", "Surprise me", "Good choice. You'd have chosen it anyway.")],
             None),
    "pip": ("Are you a REAL ranger? Have you seen anything? Like, anything anything?",
            [("lots", "Lots", "I KNEW it! You have to tell me everything. Not now. Later. But everything."),
             ("not_yet", "Not yet", "That's okay! It's early. Things hide at first. That's science."),
             ("cant_say", "I can't say", "Classified. Oh, that's SO good.")],
            {"name": "A Cryptid Sighting Form", "flag": "sighting_form", "text": "Pip hands you a folded sheet with boxes on it. \"A Cryptid Sighting Form. Fill in the boxes. Grandma helped with the boxes.\""}),
    "dot": ("Do you write back, Ranger, or are you a reader?",
            [("write", "I write back", "A correspondent! First class. I'll keep the nice stamps by."),
             ("read", "I read", "A reader. Nothing wrong with that. Somebody has to."),
             ("depends", "Depends who", "Depends who. Spoken like someone with good taste in post.")],
            {"name": "Your cubby key", "flag": "cubby_key", "text": "Dot presses a small brass key into your hand. \"Your cubby key. Outside hours, your parcels wait in there. Don't lose it, I've only the one spare.\""}),
}

ASK_NAME = {
    "wren": "\"And you are? Wait, don't tell me. You're the ranger. Which name do I put on your cup?\"",
    "rosa": "\"And what do I call you, mijo? Mija? What's your name?\"",
    "teo": "\"I'm, um. Teo. You probably knew that. What do I, um. What do I call you?\"",
    "marge": "\"Name?\"",
    "nell": "\"I'm Nell. What do people call you, when they're not calling you Ranger?\"",
    "agnes": "\"For the record, your name, please.\"",
    "bev": "\"And you're the ranger! Everyone says Ranger. What's your real name, love? I'll keep it a secret. I won't.\"",
    "gus": "\"... Name.\"",
    "sol": "\"What should I call you? Names have colors, a bit.\"",
    "lyle": "\"And whom do I have the pleasure of addressing?\"",
    "pip": "\"What's your name? Your REAL name. Rangers have code names, I know that.\"",
    "dot": "\"Name for the register, please. Postal habit.\"",
}

# What someone does when waved to, in character.
WAVES = {
    "pip": "Pip sees you and sprints over, arms going like windmills.",
    "marge": "Marge lifts two fingers without looking up.",
    "gus": "Gus nods slowly, and waits.",
    "wren": "Wren calls \"Be right with you!\" and finishes what she's doing first.",
    "rosa": "Rosa waves a tea towel at you like a flag.",
    "teo": "Teo half-waves, then waves properly, a bit late.",
    "nell": "Nell salutes, two fingers off the brow.",
    "agnes": "Agnes inclines her head, exactly one inch.",
    "bev": "Bev waves with both hands, and the shopping bag.",
    "sol": "Sol lifts a paint-stained hand and holds it there, as if measuring the light.",
    "lyle": "Mayor Pruitt raises his hat with ceremony.",
    "esme": "Esme was already waving.",
    "dot": "Dot waves an envelope, humming.",
}

# The town glad of the park: lines that follow the park's growth.
GLAD = [
    ("wren", "site:kettle_pond", "Weekend hikers in for coffee, and every one of them has a pond story. Best week the Percolator's had in years."),
    ("rosa", "site:kettle_pond", "Hikers at my tables, mijo. I need more chairs. I'm thinking a takeaway window. Don't tell Teo, he'll want to paint it."),
    ("bev", "site:old_cabin", "I've ordered park mugs. And magnets. And a tea towel with the cabin on it. It's going to be magnet-worthy, I can feel it."),
    ("lyle", "site:old_cabin", "Visitors, Ranger. Visitors! I'm planning a ribbon-cutting. A modest ribbon. An ordinary pair of scissors."),
    ("marge", "site:outlook", "Sold three pairs of boots this week. Somebody's finally using the park properly. You, mostly."),
    ("nell", "site:outlook", "People are coming here on purpose now. Humdrum. On purpose. I don't know what to do with that."),
    ("agnes", "site:static_tower", "The archive has new entries for the first time in years. I've had to buy a new folder. A new folder, Ranger."),
    ("gus", "site:old_cabin", "... Benches. Signs. A cabin roof. Proper work. Good."),
    ("dot", "site:kettle_pond", "Postcards! Proper ones, with proper stamps. Bev's posted eleven. To herself."),
    ("pip", "site:kettle_pond", "Everyone's going to the pond now. Which means more eyes. Which means MORE SIGHTINGS."),
    ("sol", "site:kettle_pond", "People come back from the pond and I ask them what color it was. Nobody agrees. I love that."),
    ("teo", "site:outlook", "It's busier in the kitchen now. Mom's happy. I'm, um. Happy for the noise. Nobody hears me practise."),
    ("esme", "site:static_tower", "The town's waking up. Towns do, now and then. It's been waiting for you. Oh, don't look like that. Parks wait."),
]

# Weather moods: each person's lines in fog (quieter, stranger), on the first
# snow (sentimental) and on a clear summer evening (lingering).
FOG = {
    "wren": "Fog days, the regulars come in quiet. I keep the radio low. Feels rude not to.",
    "rosa": "Fog. Good soup weather. Bad sauce weather. Don't ask me why, it just is.",
    "teo": "Everything sounds closer in fog. Like the town's whispering. That's probably just me.",
    "marge": "Fog. Stay on trail. Don't be clever.",
    "nell": "Fog makes the whole town look like it's somewhere else. I like it, honestly.",
    "agnes": "Fog. The archive's best visitors come in fog. Make of that what you will.",
    "bev": "Don't tell anyone, but fog's when the interesting things happen. I read that somewhere. Well, I heard it.",
    "gus": "... Wood swells in fog. Quiet day.",
    "sol": "Fog this morning. Everything went the color of milk.",
    "lyle": "A perfectly ordinary fog, Ranger. We have them often. Nothing to remark upon. Nothing at all.",
    "esme": "Fog is the town thinking out loud. Listen, if you like.",
    "pip": "Fog is the BEST time for cryptids. They think nobody can see them. But I can. Sort of.",
    "dot": "Fog days the post is quiet. Letters like to wait for clear weather. Sensible of them.",
}
SNOW = {
    "wren": "First snow. I always cry a little. Don't tell. Have a cocoa, it's on me.",
    "rosa": "First snow, mija. My mother used to make champurrado on the first snow. I still do.",
    "teo": "First snow. It makes everything quiet enough to hear yourself. I wrote something. Maybe.",
    "marge": "First snow. Nell used to catch it on her tongue. Still does, when she thinks I'm not looking.",
    "nell": "First snow always makes me think I'll stay. Then spring comes.",
    "agnes": "The first snow is recorded every year since 1931. It has never once been on time. I find that comforting.",
    "bev": "First snow! I've put the snow globes in the window. They always look so pleased with themselves.",
    "gus": "... First snow. Hm. Good year.",
    "sol": "First snow. The whole town turns into the paper before you paint on it.",
    "lyle": "The first snow, Ranger. Utterly ordinary. Utterly beautiful. Both at once, which is rare.",
    "esme": "First snow. Make a wish. No, the other one.",
    "pip": "FIRST SNOW! Tracks! Everything leaves tracks in snow! Even things that don't want to!",
    "dot": "First snow. The Christmas cards start tomorrow. I can feel it in the sorting bins.",
}
SUMMER_EVENING = {
    "wren": "Evenings like this, I prop the door open and nobody goes home.",
    "rosa": "Look at this evening. Sit with me a minute. The dishes will wait. Probably.",
    "marge": "Good evening for a walk. Light till nine.",
    "sol": "This light. Gold, but tired. Stand still a moment, will you?",
    "pip": "Grandma says I can stay out till the streetlights. The streetlights are SO slow tonight.",
    "lyle": "The square on a summer evening, Ranger. Has there ever been anything more ordinary? I think not.",
}

# Who goes where in each weather mood: routine overrides, between minutes.
MOODS = [
    {"id": "rain", "weather": ["rain"], "from": 600, "to": 960, "board_extra": 1,
     "places": {"marge": "percolator", "agnes": "percolator", "bev": "percolator", "gus": "percolator", "lyle": "percolator", "pip": "percolator"},
     "note": "Rain: everyone who can crowds into the Percolator; the best day for gossip. The keepers stay in their shops."},
    {"id": "storm", "weather": ["storm", "blizzard"], "from": 900, "to": 1260, "shops_close": 900,
     "places": {"wren": "percolator", "rosa": "percolator", "teo": "percolator", "marge": "percolator", "nell": "percolator", "agnes": "percolator", "bev": "percolator", "gus": "percolator", "sol": "percolator", "lyle": "percolator", "dot": "percolator"},
     "note": "Storm: shops close early, and whoever is out shelters together at the Percolator and gets talking."},
    {"id": "summer_evening", "weather": ["clear"], "season": "summer", "from": 1080, "to": 1260,
     "places": {"wren": "square_bench", "rosa": "square_green", "marge": "creek_path", "sol": "creek_path", "pip": "square_green", "lyle": "bandstand_front", "nell": "creek_path"},
     "note": "A clear summer evening: people linger outside, on the square and by the creek."},
    {"id": "fog", "weather": ["fog"], "places": {}, "note": "Fog: people speak quietly and say stranger things; more question-mark signs."},
    {"id": "first_snow", "weather": ["snow"], "first_snow": True, "places": {}, "note": "The first snow of winter: everyone goes sentimental."},
]

TEXT_S2 = {
    "meet_wave_any": "{name} waves back.",
    "meet_wave_nobody": "You wave. Nobody's near enough to see. A bird might have.",
    "meet_later": "\"Later!\" you call. {name} waves, and goes on.",
    "meet_came_over": "{name} comes over. \"{ranger}!\"",
    "meet_friend_waves": "{name} waves as you pass.",
    "meet_busy_wave": "{name} sees you're busy, and just waves.",
    "meet_ask_name": "\"And what do I call you?\"",
    "meet_name_first": "\"I'm {first}.\"",
    "meet_name_ranger": "\"Just Ranger is fine.\"",
    "meet_welcome_lyle": "A round man in a good hat hurries over, a little out of breath. He's been watching for you.\n\n\"Ranger! Lyle Pruitt, mayor. Welcome to Humdrum, the most ordinary town you'll ever have the pleasure of. And the park open again! Visitors! Customers! The first thing to happen here in years.\"",
    "meet_whos_who_given": "He presses a folded paper into your hands: a hand-drawn Who's Who, a sketch map of town with a blank frame for each resident. \"Fill it in as you go. No hurry. Nothing here ever is.\" It goes in your notebook.",
    "meet_whos_who_title": "Who's Who in Humdrum",
    "meet_whos_who_blank": "Not met yet",
    "meet_whos_who_none": "Mayor Pruitt will give you a Who's Who when you first walk into town.",
    "meet_token": "Welcome token: {token}",
    "where_until": "{name}, at {place} until {time}",
    "where_walking": "{name}, walking to {place}",
    "where_at": "{name}, at {place}",
}

TUNING_MEET = {
    "_note": "Talking and Favors spec, stage 2 (scripts/town/meeting.gd). wave_reach_tiles: how far a wave carries (about half a screen). wave_wait_minutes: how long someone waits after a wave, or after coming over. come_reach_tiles: how near someone with something to say walks over. busy_seconds: hurrying (not Shift) this long with no more than busy_free_slots free in the pack looks busy, and gets a wave instead. arrival_quiet_seconds: nobody comes over just as the ranger arrives. close_friend_hearts: close friends call the first name and come over. intro_points: friendship for an introduction.",
    "wave_reach_tiles": 15.0,
    "wave_wait_minutes": 20,
    "come_reach_tiles": 10.0,
    "busy_seconds": 3.0,
    "busy_free_slots": 2,
    "arrival_quiet_seconds": 8.0,
    "close_friend_hearts": 6,
    "intro_points": 20,
}
