"""Stage 5 tables for tools/gen_talk.py: THE WEIRD. SPOILERS.
From docs/spoilers/talking_SPOILERS_addendum.md. Everything here becomes
spoiler rows (table spoiler_talk, and rows marked "spoiler") that never
appear in status emails, sample sheets, commit messages or debug screens.
"""

# Small oddities: id -> dict(text seen, where, conditions, topic name,
# townsfolk answers {person: line}, hint for the weathervane).
# where: town, near:<place>, room:<place>, cat, board, mailbox, home_cards,
# intro, park_storm. from/to: minutes; weather; weekday (0 Monday); chance.
ODDITIES = {
    "clock": dict(text="The town clock on Town Hall says four minutes past. Your watch says it's on the hour. Everyone on Main Street is setting their watches by the clock.",
                  where="near:town_hall", topic="the four-minute clock", hint="the town clock",
                  answers={"lyle": "Humdrum time, Ranger. Perfectly standard.", "gus": "... Mechanism's perfect.", "dot": "Post goes by the town clock. Always has."}),
    "hat": dict(text="The mayor's hat sits on the square's bench, all by itself. No mayor anywhere.", where="near:square_bench", **{"from": 360, "to": 480}, chance=0.25,
                topic="the mayor's hat", hint="the square's bench",
                answers={"lyle": "It likes an early start.", "bev": "He leaves it there to keep his seat. Obviously.", "wren": "The hat's an early riser. The mayor isn't."}),
    "private_rain": dict(text="A light rain is falling on Sol's house. Only on Sol's house. The rest of the lane is dry.", where="near:house_arden", dry=True, chance=0.2,
                         topic="the rain on Sol's house", hint="Sol's house",
                         answers={"sol": "It's good for the roses. I don't have roses.", "marge": "Microclimate.", "esme": "It's fond of Sol. Who isn't?"}),
    "backward_creek": dict(text="Dusk Creek is flowing the other way. Quite calmly, as if it does this all the time.", where="near:creek_bridge", weekday=6, **{"from": 360, "to": 420},
                           topic="the backward creek", hint="the creek at dawn",
                           answers={"teo": "Sunday. It goes back to check on something.", "agnes": "Every Sunday at dawn since records began. Folder 3.", "pip": "It FORGOT something!"}),
    "bandstand_note": dict(text="The empty bandstand plays one low note, and the square goes still for a moment.", where="near:bandstand_front", **{"from": 1140, "to": 1200},
                           topic="the bandstand's note", hint="the bandstand at dusk",
                           answers={"agnes": "B flat. It always has been.", "lyle": "A fine local custom.", "teo": "B flat. I tune to it."}),
    "town_cat": dict(text="A grey cat nobody owns is curled on a chair here, as if she pays rent. There's a saucer out for her.", where="cat",
                     topic="the town cat", hint="whichever shop the cat's in",
                     answers={"rosa": "Mondays she's with Gus. She knows we're closed.", "gus": "... Mondays.", "bev": "She's mine on Thursdays. Don't tell her that."}),
    "wandering_book": dict(text="A library book, A Short History of Nothing in Particular, is on a shelf where it wasn't yesterday.", where="room:library",
                           topic="the wandering book", hint="the library",
                           answers={"agnes": "It's browsing.", "pip": "It's looking for a good reader. Probably me."}),
    "extra_plank": dict(text="You count the footbridge's planks: 23 from the town side. Crossing back, you count 24.", where="near:creek_bridge",
                        topic="the footbridge's planks", hint="the footbridge",
                        answers={"gus": "... Counted it myself. Both times right.", "teo": "I count them when I can't sleep. It's comforting. Mostly."}),
    "first_lamp": dict(text="The streetlamp outside the post office lights first, a good minute before the others.", where="near:town_hall", **{"from": 1080, "to": 1140},
                       topic="the first lamp", hint="the post office's lamp",
                       answers={"dot": "It waits up for the late post.", "lyle": "Civic punctuality, Ranger."}),
    "early_cups": dict(text="A row of cups is already set on the Percolator's counter, one for each regular. One has your name on it.", where="room:percolator", **{"from": 300, "to": 660},
                       topic="Wren's early cups", hint="the Percolator in the morning",
                       answers={"wren": "You were coming. Weren't you?", "bev": "She's never wrong. It's unnerving. I love it."}),
    "snow_upward": dict(text="For a moment, the snowflakes past the square's lamps drift up instead of down. Then they fall as usual.", where="near:square_green", first_snow=True, **{"from": 1080, "to": 1200},
                        topic="the snow going up", hint="the square on the first snow",
                        answers={"lyle": "Settling in. It does that.", "esme": "It forgot which way for a moment. Haven't we all."}),
    "snow_globe": dict(text="Back in town you hear that the snow globe in the gift shop window snowed all by itself during the storm.", where="room:gifts", weather=["storm", "blizzard"],
                       topic="Bev's snow globe", hint="the gift shop's window",
                       answers={"bev": "Isn't it gorgeous? I bought it from a man who said it was nothing special.", "agnes": "Bev's snow globe. I've stopped asking."}),
    "leaning_willow": dict(text="The willow by Esme's caravan is leaning, ever so slightly, toward you.", where="near:caravan", **{"from": 1020, "to": 1320},
                           topic="the leaning willow", hint="the willow by the caravan",
                           answers={"esme": "It's polite.", "sol": "It leans toward whoever's about to visit. I've painted it both ways."}),
    "warm_bench": dict(text="You sit on the square's bench. It's warm, though there's been no sun on it.", where="near:square_bench",
                       topic="the warm bench", hint="the square's bench",
                       answers={"marge": "Good bench.", "lyle": "The finest bench in the county.", "pip": "It's a SUN BENCH."}),
    "vane_rooftop": dict(text="In the fog, you'd swear the bandstand's missing weathervane is sitting on a rooftop, pointing toward the park gate.", where="town", weather=["fog"], **{"from": 300, "to": 720},
                         needs="mystery:a", topic="the weathervane on the rooftops", hint="",
                         answers={"pip": "It's MIGRATING.", "bev": "That's the collector's car, love. Parked on the roof. Obviously."}),
    "thank_you": dict(text="Pinned among the notes is one in nobody's handwriting: \"Thank you, Ranger.\"", where="board", needs="kindness", chance=0.2,
                      topic="the thank-you notes", hint="the town board",
                      answers={"dot": "Not one of mine. Lovely hand, though.", "wren": "Somebody's noticed you. Somebody always does, here."}),
    "fog_walkers": dict(text="Faint footprints appear in the dew along Main Street, at an easy walking pace, then fade. There's nobody there. It feels rather companionable.", where="near:main_street", weather=["fog"], **{"from": 1020, "to": 1080},
                        topic="the fog walkers", hint="Main Street in the fog",
                        answers={"lyle": "The evening constitutional. Very healthy.", "agnes": "Folder 7. 'Visitors, foggy evenings.' Nobody is ever named."}),
    "mailbox_leaf": dict(text="The mailbox flag is up. Inside: one pressed leaf from the park. No note.", where="mailbox", chance=0.1,
                         topic="the pressed leaf", hint="your mailbox",
                         answers={"dot": "Nothing came through me.", "esme": "Somebody's saying hello. The park has manners."}),
    "postcard_swap": dict(text="Your postcard on the wall looks a little different from how you remember it. There's a figure on the path that wasn't there. Nobody else notices.", where="home_cards", needs="cards:10", once=True,
                          topic="the changed postcard", hint="",
                          answers={"sol": "That's how it really looks, isn't it? I knew it."}),
    "name_trick": dict(text="Esme said your name before you told her. Nobody seems to find that strange.", where="intro", once=True,
                       topic="how Esme knew your name", hint="",
                       answers={"wren": "Well, she would.", "bev": "Well, she would, love.", "esme": "You told me. You just hadn't yet."}),
}

# Strange sides: person -> (hint at depth 2 or 3, reveal at depth 4, topic).
SIDES = {
    "wren": ("Wren sets down a cup in front of the empty stool just before the door opens and Gus walks in. She doesn't look up.",
             "\"I knew you'd sit there. I always know who's coming in, and what they'll want. Never been wrong. It's handy for stock.\" She shrugs. \"I don't mind. It's nice, knowing.\"",
             "Wren's knowing"),
    "rosa": ("Rosa glances at the spice shelf before she says what's on tomorrow, as if checking.",
             "\"Watch the jars.\" While you talk, the spice jars shuffle, very slightly, into a new order. \"They tell me tomorrow's specials. I just cook what they say. When the cinnamon's in front, it's churros.\"",
             "Rosa's spice jars"),
    "teo": ("The night Teo hums on the footbridge, the creek goes silent under him.",
            "Teo plays. The creek goes quiet and listens; in the moonlight, the fish line up below the bridge. \"It always does that. It means they're bad, right? The songs?\" You can tell him the opposite.",
            "the creek that listens"),
    "marge": ("\"Real mountains are the ones you can't find twice,\" Marge says, and won't explain.",
              "Marge stops and hands you a small stone from her pocket. It's cold, colder than the day. \"From the top of a mountain that isn't on any map. Climbed it once. Couldn't find it again.\" She takes it back.",
              "Marge's cold stone"),
    "nell": ("Nell has chalk on her hands first thing in the morning, before the shop's even open.",
             "\"I climb in my sleep. Some mornings I wake up up here, on the roof. Best sleep I ever get.\" She laughs. \"That's why it's my place.\"",
             "Nell's sleep-climbing"),
    "agnes": ("\"The archive is silent on that, for now,\" Agnes says, and her eyes go, just once, to a folder marked 0.",
              "Agnes shows you folder 0, closed. \"It's always one entry ahead. A single card, in my hand, about something you haven't done yet. I've never read it, on principle. I file it each morning.\" If you ask to see it, she says no, kindly.",
              "folder 0"),
    "bev": ("Bev's wrong versions of the news keep almost happening, a week later, somewhere nearby.",
            "\"I'm not wrong, love. I'm early.\" She pours more tea. \"Twelve hikers on a cliff, I said. Twelve ducklings on a ledge by the pond, a week on. You'll see.\"",
            "Bev being early"),
    "gus": ("In the workshop, Gus holds a plank to his ear before he cuts it.",
            "Gus hands you a plank. \"... Listen.\" You hold it to your ear. A soft creak, like an answer. \"... That one wants to be a chair. That one doesn't.\"",
            "wood that answers"),
    "sol": ("There's a painting of the pond in Sol's stack with a glow in it, though Sol's never been.",
            "Sol shows you their park paintings, made from photographs. A light at the pond. A figure at the outlook. You've seen both, really there. \"That's really there,\" you say, and Sol goes quiet and happy.",
            "Sol's paintings"),
    "lyle": ("\"You should have seen where I came from,\" the mayor says. \"No. You shouldn't.\"",
             "\"I was mayor of somewhere else once, briefly. Somewhere much stranger. I came here because it's restful.\" He never names it. He seems relieved to have told someone.",
             "where the mayor came from"),
    "esme": ("If you ask Agnes about Esme, she mentions a festival photo from 1951 with a gap in it.",
             "\"I was there. Look, there's my lantern.\" In the old photo, the lantern hangs in the air at hand height, beside an empty space. Esme finds it very funny.",
             "the empty space in the photo"),
    "pip": ("One drawing in Pip's cryptid log is oddly specific: long ears, antlers, and a smug expression.",
            "Pip shows you the whole log, Grandma's binding and all. Every drawing is a creature nobody's found. One of them, with long ears and little antlers, looks exactly like something you're going to meet. Pip just draws. Grandma pins the best ones on the fridge.",
            "Pip's cryptid log"),
    "dot": ("In the sorting room there's a drawer marked \"Early\".",
            "Dot opens the drawer marked \"Early\". \"Some letters arrive before they're written. I keep them here and deliver each on its day. Never once peeked.\" One envelope is addressed to you, dated next spring. \"I'll deliver it then.\"",
            "the Early drawer"),
}

# Mysteries: id -> topic name.
MYSTERIES = {"a": "the weathervane", "b": "the four minutes", "c": "the letter nobody sent"}

# Pieces: (id, mystery, key, source, note in the ranger's own words,
# what Gus says when he answers late, starts the mystery).
PIECES = [
    ("a1", "a", True, {"kind": "favor", "favor": "lyle_weathervane"}, "The weathervane was on the bandstand Friday night and gone Saturday. No sign of a ladder.", "", True),
    ("a2", "a", False, {"kind": "ask", "person": "bev", "topic": "weathervane"}, "Bev saw a collector's car from the city. (Bev also saw a man fly, once.)", "", False),
    ("a3", "a", True, {"kind": "odd", "odd": "vane_rooftop"}, "In the fog I saw it on a rooftop, pointing toward the park gate.", "", False),
    ("a4", "a", False, {"kind": "ask", "person": "pip", "topic": "weathervane"}, "Pip says it's migrating. Pip drew a circle on my map. Probably wrong. Possibly not.", "", False),
    ("a5", "a", True, {"kind": "gazette", "item": "gz_fox"}, "The Gazette: \"FOUND: one copper fox, on the Percolator roof. LOST again by noon.\"", "", False),
    ("a6", "a", False, {"kind": "ask", "person": "gus", "topic": "weathervane"}, "Gus: the pegs were pulled out. From the inside.", "\"... Weathervane. Pegs pulled out. From the inside.\"", False),
    ("a7", "a", True, {"kind": "find", "item": "weathervane"}, "It was on the Static Tower's roof, pointing at the station.", "", False),
    ("b1", "b", True, {"kind": "ask", "person": "agnes", "topic": "odd_clock"}, "Agnes: the clock has been four minutes ahead since the winter of 1931, the night of the first Long Night bonfire.", "", False),
    ("b2", "b", False, {"kind": "ask", "person": "gus", "topic": "odd_clock"}, "Gus: the mechanism's perfect. The clock's right. The town's wrong.", "\"... Clock. Mechanism's perfect. Clock's right. Town's wrong.\"", False),
    ("b3", "b", True, {"kind": "spend", "person": "dot", "depth": 2}, "Dot: letters posted on the Long Night are always postmarked four minutes before they were posted.", "", False),
    ("b4", "b", False, {"kind": "ask", "person": "esme", "topic": "odd_clock"}, "Esme: it isn't fast. Everything else is slow.", "", False),
    ("b5", "b", False, {"kind": "hour", "call": "call_time"}, "On the Hour, a caller asked what time it is in Humdrum, properly. Wren said four minutes to.", "", False),
    ("b6", "b", True, {"kind": "spend", "person": "lyle", "depth": 3}, "The mayor's grandmother called the Long Night \"when the town catches up with itself\".", "", False),
    ("c1", "c", True, {"kind": "favor", "favor": "dot_return_to_sender"}, "The smudged letter is on paper the library stopped stocking long ago, and its postmark is next month.", "", True),
    ("c2", "c", False, {"kind": "ask", "person": "agnes", "topic": "the_letter"}, "Agnes knows the paper: old library stock, gone since 1958. Not whose it is.", "", False),
    ("c3", "c", True, {"kind": "ask", "person": "sol", "topic": "the_letter"}, "Sol went quiet over the letter. \"It smells like pine. I'd like to know what pine smells like out there.\"", "", False),
    ("c4", "c", False, {"kind": "ask", "person": "bev", "topic": "the_letter"}, "Bev says it's a love letter, to her, probably.", "", False),
    ("c5", "c", False, {"kind": "ask", "person": "pip", "topic": "the_letter"}, "Pip says a cryptid wrote it. Cryptids have excellent handwriting.", "", False),
    ("c6", "c", True, {"kind": "reading"}, "Esme's Heart card: \"Someone by the creek is waiting to be asked twice.\"", "", False),
]

# How each mystery begins when it isn't begun by a favor: asking about a
# topic this many times.
STARTS = {"odd_clock": ("b", 2)}

# The mystery favors' exchanges (their asking steps), in voice.
MYSTERY_TALK = [
    ("lyle_weathervane", 0, "bev", "weathervane", "\"Stolen, love. A collector from the city. I saw his car. Well, I saw a car.\"", ""),
    ("lyle_weathervane", 1, "pip", "weathervane", "\"It's MIGRATING. Like birds. But copper.\" Pip draws a very confident circle on your map.", ""),
    ("lyle_weathervane", 2, "gus", "weathervane", "\"... Hm.\" Gus goes back to sanding. He'll say more, in a few days.", ""),
    ("dot_return_to_sender", 0, "agnes", "the_letter", "\"Old library stock. We ran out in 1958.\" She hands it back carefully. \"Not whose. Just when.\"", ""),
    ("dot_return_to_sender", 1, "bev", "the_letter", "\"A love letter, obviously. To me, probably.\"", ""),
    ("dot_return_to_sender", 2, "sol", "the_letter", "Sol turns the envelope over and goes very quiet. \"It smells like pine. I'd like to know what pine smells like out there.\"", ""),
    ("dot_return_to_sender", 3, "dot", "the_letter",
     "\"Sol, then.\" Dot smiles. \"Well. Deliver it yourself, Ranger. It's yours to take.\" She hands you the letter.", ""),
]

# Finals: favor done or a moment -> text (and what it opens).
FINALS = {
    "final_lyle_weathervane": dict(mystery="a", person="lyle", gives="copper_fox", text="The mayor reinstalls the copper fox on the bandstand himself, on a ladder he insists is perfectly safe. \"Back where it belongs. Perfectly ordinary.\" The fox turns, just slightly, toward the park."),
    "final_dot_return_to_sender": dict(mystery="c", person="sol", opens="sol_edge",
                                       text="You give Sol the letter. They read it alone, by the creek, for a long time. Then they fold it into their coat. \"Will you take me to the edge of the park? I think I'd like to go.\""),
    "final_long_night": dict(mystery="b", person="agnes",
                             text="The town clock strikes midnight four minutes early. For four minutes the square is lit by older lanterns, the shopfronts wear older names, and round an old bonfire stand people who look very like the townsfolk's grandparents, laughing. It's warm, and friendly. Then midnight strikes properly, and it's just the square, and someone says it was a lovely four minutes.",
                             solved="The four minutes make sense now, in your notebook, in your own words. Agnes will want your account for folder 9."),
}

# Odd Gazette items. "needs": printed only when; "after": once the oddity's seen.
GAZETTE_ODD = [
    ("gz_fox", "FOUND: one copper fox, on the Percolator roof. LOST again by noon.", "mystery:a", ""),
    ("gz_shadow", "LOST: one shadow, medium, answers to nothing. Last seen near the footbridge at noon.", "", ""),
    ("gz_clock", "FOR SALE: a clock that is exactly right. No reasonable offer refused.", "", ""),
    ("gz_bflat", "LETTERS: \"Sir, I write again to complain that the bandstand's B flat is a semitone sharp on Tuesdays.\" Yours, A. Thistlewood", "", ""),
    ("gz_creek", "NOTICE: the creek will run as usual this Sunday, except at dawn.", "", ""),
    ("gz_bench", "WANTED: someone to sit on the warm bench and report back. No experience needed.", "", ""),
    ("gz_leaf", "LOST AND FOUND: one pressed leaf, from the park, left in a station mailbox. Owner may collect from wherever they left it.", "", "mailbox_leaf"),
    ("gz_cat", "COUNCIL NEWS: the town cat's schedule is unchanged. Gus's Mondays remain Gus's.", "", ""),
    ("gz_thanks", "PERSONAL: \"To whoever keeps leaving thank-you notes on the board: you're welcome.\" The Ranger?", "", "thank_you"),
]

# Odd Hour calls. at_tower: what's heard instead when the ranger is at the tower.
CALLS = [
    ("call_time", "A caller asks Wren what time it is in Humdrum, properly. \"Four minutes to,\" Wren says. The line goes quiet.", ""),
    ("call_creek", "A caller with a very small voice requests a song for the creek. \"Sweet,\" says Wren. \"That one's for the creek.\"", ""),
    ("call_weather", "A caller gives tomorrow's weather, exactly, and hangs up before Marge can.", ""),
    ("call_tower", "\"Lovely to hear from the tower again,\" Wren says to a caller who doesn't give a name.",
     "The tower radio goes silent for a moment. Then, through the speaker, a voice you almost know says, \"Goodnight, Ranger.\" Warm. Unhurried. Gone."),
    ("call_eating", "A caller asks after the new ranger. \"Are they eating?\" Wren: \"Rosa says yes.\" Nobody says who called.", ""),
]

TEXT_S5 = {
    "wd_piece": "In your notebook: {line}",
    "wd_clicked": "The pieces of {name} line up in your notebook. Something is ready to happen.",
    "wd_vane": "On the bandstand, the copper fox has turned to point toward {toward}. Nobody remarks on it.",
    "topic_kind_odd": "Odd things",
}
