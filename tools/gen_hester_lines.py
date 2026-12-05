"""Hester Quill's lines, and the town's about her (Hester and Books spec,
Hester Quill, Quill & Cobweb). Drafts by the lab from her voice sheet in the
spec; play finds the ones that don't work. Read by tools/gen_hester.py.

Her voice: quick, theatrical, delighted; leans on the counter and lowers her
voice for gossip; calls everyone "darling" or a pet name of her own; flirts
as easily as breathing, most outrageously with the mayor and Agnes; never
unkind; never says whether she's a witch; never flirts with Pip.
"""

TOWNSFOLK = {"id": "hester", "name": "Hester Quill", "age": "40s", "role": "Runs Quill & Cobweb, the bookshop", "home": "hester_flat",
             "romance": True, "birthday": {"season": 2, "day": 21}, "sprite": "npc_hester",
             "look": {"skin": [236, 196, 164], "hair": [70, 44, 36], "shirt": [40, 30, 36], "pants": [40, 30, 36], "hat": ""}}

PLACES = [
    {"id": "quill_cobweb", "name": "Quill & Cobweb", "keeper": "hester", "open": 600, "close": 1140, "closed": ["sun"], "kind": "shop"},
    {"id": "hester_flat", "name": "Hester's flat, over the shop", "kind": "home"},
]

ROUTINE = {
    "default": [[0, "hester_flat"], [585, "quill_cobweb"], [1150, "hester_flat"]],
    "sun": [[0, "hester_flat"], [660, "square_bench"], [780, "percolator"], [870, "creek_path"], [990, "hester_flat"]],
}

GIFTS = {"love": ["book_ghost_story_any", "pine_resin_candle", "deco_candles", "pressed_flower_card", "wildflowers"],
         "like": ["coffee", "rose_hip_tea", "hot_chocolate", "mushrooms", "berries"],
         "dislike": ["firewood", "planks", "rope"], "hate": ["nails"]}

RELIABLE = {"town": "small", "odd": "medium", "park": "large"}
READER = {"loves": ["ghost_story", "mystery"], "line": "Ghost stories, darling. And anything with a corpse in the library. Professional interest."}

INTRO_Q = "Now. What do you read when you can't sleep, darling?"
INTRO_A = [
    ("mysteries", "Mysteries", "A whodunit. Of course. You've the look of someone who reads the last page first. Don't deny it."),
    ("spooky", "Something spooky", "Oh, a kindred spirit. I'll find you something that creaks."),
    ("lie_there", "I just lie there", "Then you need poems. Short ones. You'll be asleep by the fourth. That's a compliment to the poems."),
]
ASK_NAME = "And what shall I call you? Your name, darling, or 'Ranger', like a uniform?"
TOKEN = {"name": "A crow bookmark", "text": "A black ribbon bookmark with a little brass crow on the end. \"For whatever you're reading. It'll keep your place. It's very loyal.\""}
WAVE = "Hester waggles her fingers at you, rings flashing."

# Lines. Keys: text, and any of time, season, weather, min_hearts, max_hearts,
# romancing (True/False), dating, at_work, festival, patter (a "darling"
# line, set aside once the patter slips), mood, intro.
LINES = [
    dict(id="hester_intro", intro=True, at_work=True, text="A customer! An actual one, with boots. I'm Hester. Quill & Cobweb, books for every hour you can't sleep. That's Margin on the till. She bites accountants."),
    dict(id="hester_intro_out", intro=True, text="You're the new ranger. Everyone's said so, twice. Hester Quill, the bookshop, two doors down from the square. Come in when it's raining. Books are better in the rain."),
    dict(id="hester_01", patter=True, text="{ranger}. You came back. I knew you would; the bell told me."),
    dict(id="hester_02", patter=True, at_work=True, text="Lean in, darling. Closer. No, that's too close, Margin's watching. Bev's been at the shortbread again."),
    dict(id="hester_03", patter=True, text="You've the look of someone who reads in the bath. Don't answer that. I'll imagine it."),
    dict(id="hester_04", at_work=True, text="Every book on that shelf has been read at least once by someone who cried. The trick is not to ask which."),
    dict(id="hester_05", patter=True, text="I set your book aside. It waited. Books are very patient. I'm less so."),
    dict(id="hester_06", at_work=True, text="Candles? A few. Twenty. Thirty. One stops counting. It's a bookshop, darling, not an accountant's."),
    dict(id="hester_07", text="I heard you camped out in that storm. Bev says you wrestled the wind. I said you'd have won."),
    dict(id="hester_08", text="Lyle came in asking for 'something ordinary'. I gave him a ghost story. He'll be up all night. Good for him."),
    dict(id="hester_09", text="Aggie and I have been friends for longer than either of us admits. She disapproves of me magnificently. It's the nicest thing anyone does."),
    dict(id="hester_10", time="morning", patter=True, text="Morning, darling. Margin's sulking. Someone bought her favorite book."),
    dict(id="hester_11", time="evening", text="The window's lit till midnight whether I'm in or not. People like to know a bookshop's awake."),
    dict(id="hester_12", time="afternoon", at_work=True, text="Afternoons are for browsing. Mornings are for buying. Evenings are for regretting what you didn't buy. Here, take a morning."),
    dict(id="hester_13", season="spring", text="Spring. Everyone wants romance novels and seed catalogues. Sometimes in that order."),
    dict(id="hester_14", season="summer", text="Summer's terrible for ghost stories. Too much light. I sell them anyway. People like a shiver in a heatwave."),
    dict(id="hester_15", season="autumn", text="Autumn. Books are restless in autumn. Everyone knows that. Mine shuffle about on the shelves something awful."),
    dict(id="hester_16", season="winter", text="Winter's my season, darling. Long nights, short days, and nobody leaves a bookshop in a snowstorm."),
    dict(id="hester_17", weather="rain", patter=True, text="Rain! Come in, come in, drip on the mat, not the poetry. The poetry's delicate."),
    dict(id="hester_18", weather="fog", text="Fog. Lovely. The whole town goes soft at the edges. Good for business, and for atmosphere. Mostly atmosphere."),
    dict(id="hester_19", text="Gossip is just history that hasn't been filed yet. Don't tell Agnes I said that. Do tell her. She'll go pink."),
    dict(id="hester_20", text="Gus reads the end of a book first to see if the furniture survives. I respect that."),
    dict(id="hester_21", min_hearts=2, patter=True, text="I keep a chair by the stove for regulars. It's yours now. Margin's furious."),
    dict(id="hester_22", min_hearts=3, patter=True, text="Tell me something about the park nobody else knows. I'll put it in a book one day and pretend I made it up."),
    # 4 to 5 hearts: she starts a line and doesn't finish it.
    dict(id="hester_r4_1", min_hearts=4, max_hearts=5, mood="flustered", text="You know, you're the only one who ever... Margin. Margin, get off the ledger. Sorry. What was I saying? Nothing."),
    dict(id="hester_r4_2", min_hearts=4, max_hearts=5, mood="flustered", text="I was thinking last night about how you... well. Never mind. Margin says I think too much. Margin's right, for a cat."),
    dict(id="hester_r4_3", min_hearts=4, max_hearts=5, text="If you ever wanted to come by after closing, I'd... the kettle's always... Margin likes company. That's all."),
    # 6 to 7 hearts, romancing: flustered, no pet names, the ranger's name.
    dict(id="hester_r6_1", min_hearts=6, max_hearts=7, romancing=True, mood="flustered", text="{ranger}. Hello. I put a book aside for you. You didn't ask. I did it anyway. It's on the counter, it's... it's a good one."),
    dict(id="hester_r6_2", min_hearts=6, max_hearts=7, romancing=True, mood="flustered", text="I had a very clever thing to say when you came in. It's gone. You've a way of doing that. Making things go."),
    dict(id="hester_r6_3", min_hearts=6, max_hearts=7, romancing=True, mood="flustered", text="{ranger}, sit. Please. No, not that chair. That one. That's the good one. I saved it."),
    # 6 to 7 hearts, not romancing: warm and easy, the flirting a running joke.
    dict(id="hester_f6_1", min_hearts=6, max_hearts=7, romancing=False, text="There's my favorite customer. Don't tell Lyle. He thinks it's him. I let him think it."),
    dict(id="hester_f6_2", min_hearts=6, max_hearts=7, romancing=False, text="Darling, you look like a week in the woods. I mean that as the highest possible compliment. Sit. Tea."),
    dict(id="hester_f6_3", min_hearts=6, max_hearts=7, romancing=False, text="I told Bev we're having a scandalous affair. She's told everyone. Nobody believes her. It's perfect."),
    # Dating: the patter is gone, with the ranger only.
    dict(id="hester_d_1", dating=True, text="Hello, you. No speeches. I just like it when you come in."),
    dict(id="hester_d_2", dating=True, text="I read the first chapter of something new last night and thought, they'll like this. And then I didn't sell it to anyone. It's yours."),
    dict(id="hester_d_3", dating=True, text="Lyle says I've gone quiet. I haven't gone quiet. I've just stopped performing for one person. It's restful."),
    dict(id="hester_d_4", dating=True, mood="happy", text="Margin's started sleeping on your side of the counter. She's decided about you. So have I."),
    # Festivals.
    dict(id="hester_fest_lantern", festival="lantern_night", text="A lantern for every book I didn't sell this year. That's a lot of lanterns, darling. Help me carry."),
    dict(id="hester_fest_midsummer", festival="midsummer", text="Midsummer. The one night I don't light a candle. The sun does it for me."),
    dict(id="hester_fest_samhain", festival="samhain", text="I'm dressed as a witch. What do you mean, 'what's different'? The hat, darling. The hat is different."),
    dict(id="hester_fest_bigfoot", festival="big_foot_supper", text="I judged the Bigfoot contest once. I gave it to Gus. He wasn't entered. He was just standing there."),
]

CHATS = [
    ("Margin's sulking. Someone bought her favorite book.", [("Which one?", "The one with the drowned bishop. She has taste."), ("Poor Margin", "Don't pity her. She'll take advantage.")]),
    ("Do you believe in ghosts, darling?", [("Yes", "Good. They believe in you."), ("No", "That's all right. They're very forgiving.")]),
    ("Lyle's hat is taller this week. Isn't it? Tell me it is.", [("It is", "I knew it. Nobody believes me."), ("It isn't", "Then I'm going mad, which would explain a great deal.")]),
]
# From 4 hearts: a line that asks something back. Flirting back is romancing.
ROMANCE_CHATS = [
    ("If someone handsome brought me a candle, darling, I'd simply faint. Hypothetically.", [("Flirt back", "Oh. Well. Hypothetically, I'd... Margin, stop looking at me.", "romancing"), ("Laugh it off", "Good. Laugh. That's what I'm here for.", "friends")]),
    ("Do you ever read the last page first? I do. With people, I mean. I like to know how they end.", [("How do I end?", "Here, I hope. Somewhere near here.", "romancing"), ("That's cheating", "It's efficient, darling. Efficient.", "friends")]),
]

ANSWERS = {
    "q_how": ["Thriving, darling. Margin's thriving. The candles are thriving. I'm merely fabulous.", "Tired, if I'm honest. I read until three. The book won. They always win."],
    "q_good": ["My shop, obviously. Then the Percolator, then the creek at dusk. In that order. Write it down.", "The bench by the creek on a foggy evening. Bring a ghost story. Bring me."],
    "q_odd": ["Odd? In Humdrum? Never. Everything here is perfectly ordinary, Lyle says so, and Lyle's hat is never wrong.", "My shelves rearrange themselves now and then. Books are restless. Everyone knows that."],
    "t_park": ["New customers who've been somewhere. Nothing sells a ghost story like a long walk home in the dark.", "I've never been past the gate. I like it as a rumor. You'll tell me what's out there, won't you?"],
    "t_town": ["Humdrum's the most gossipy town on earth that insists nothing ever happens. I adore it.", "Everyone here has a secret, darling. Mine's that I don't have one. Nobody believes me."],
    "t_last_ranger": ["The last ranger? Bought one book a year. Always the same one. I'll not say which. Some things a bookseller keeps.", "Mm. Ask Agnes. She'll have a folder. Ask Esme, she'll have a look. Ask me, I'll have a cup of tea and say nothing."],
    "t_chief": ["The Chief's never set foot in my shop. I have a book set aside for him anyway. One day."],
    "creek": ["The creek at dusk is the best reading light in town. The pages go gold, then grey, then you have to guess the ending."],
    "percolator": ["Wren's coffee is the only thing keeping this town upright. I've told her so. She knows."],
    "p_wren": ["Wren knows everyone's order and everyone's troubles. She finishes my sentences. Usually better than I would."],
    "p_rosa": ["Rosa fed me for a month when I first came. Wouldn't take a penny. I gave her every cookbook I own. She hated all of them."],
    "p_teo": ["Teo buys poetry and hides it in cookbooks so Rosa won't see. Rosa sees. Rosa buys him more poetry."],
    "p_marge": ["Marge reads one book a year and has opinions about it for the other eleven months. I respect the dedication."],
    "p_nell": ["Nell buys maps of places she says she's going. Every month a new place. She's still here, bless her."],
    "p_agnes": ["Aggie, darling. My oldest friend and sternest critic. She thinks I'm a bad influence. I'm a wonderful influence."],
    "p_bev": ["Bev's the second-best gossip in town. She gets it wrong, but with such conviction."],
    "p_gus": ["Gus reads the end first to see if the furniture survives. Says nothing. Buys another. A perfect customer."],
    "p_sol": ["Sol buys books for the covers and reads them for the colors. They're always right about the colors."],
    "p_lyle": ["Lyle, darling. Handsome, upright, utterly ordinary. I've been flirting with him for years. He hasn't noticed. I adore him."],
    "p_esme": ["Esme and I have an understanding. I don't read her fortune and she doesn't read my books. It works beautifully."],
    "p_pip": ["Pip's my best customer under four foot. Bigfoot books, cryptid books, anything with a map. Pays in pennies. Proudly."],
    "p_dot": ["Dot delivers my books and never once reads the titles through the paper. That's integrity. I'd peek."],
}
TA_NONE = "Ask me something I can gossip about, darling. That's my whole skill."
TA_AGAIN = "You asked me that today already. I'll tell you again tomorrow, embroidered."

# What the town says about her (topic p_hester).
ABOUT = {
    "wren": "Hester? Love her. She sends half her customers here for coffee and the other half here for gossip.",
    "rosa": "Hester eats like a bird and talks like a parrot. I feed her anyway. Somebody has to.",
    "teo": "Hester gave me a book of poems once. Didn't say anything. Just left it on the counter with my name on it. She... she just knows.",
    "marge": "Bookshop woman. Candles everywhere. Fire hazard. Good books though.",
    "nell": "Hester's great. She's the only one who doesn't ask when I'm leaving. She asks where.",
    "agnes": "Hester Quill is an excellent bookseller, a dreadful influence and my oldest friend. Don't tell her the last part.",
    "bev": "Don't tell anyone, but Hester's a witch. Probably. Or a duchess. One of those.",
    "gus": "... Hester. Good shelves. Hm. Wobbly stair.",
    "sol": "Hester's shop is all ambers and violets. I could paint it a hundred times. I've tried twice.",
    "lyle": "Miss Quill is a credit to Main Street. A thoroughly ordinary bookseller. Thoroughly. Why do you ask? Has she said something?",
    "esme": "Hester knows which book a person needs. I know which road. We don't compare notes. It would spoil it.",
    "pip": "Hester's shop has a CAT and the cat is BLACK and it sits on books and Hester says the cat can read!! Is that true?? I think it's true.",
    "dot": "Hester's parcels always come wrapped in brown paper with black string. (Humming.) Very tidy. I approve.",
}

# Agnes at the Historical Society, and the double act.
AGNES = [
    dict(id="agnes_hs_1", at_work=True, text="The Humdrum Historical Society. It has a ring to it. No overdue books. No overdue anything. Only the past, which is never late."),
    dict(id="agnes_hs_2", at_work=True, text="Ask me to look into something. The archive likes a question. It's been waiting decades for a decent one."),
    dict(id="agnes_hs_3", at_work=True, text="Nothing leaves the building. It lives here. You may visit it. That is the arrangement."),
    dict(id="agnes_hs_4", text="If you must read novels, she has them. Two doors down from the square. Mind the cat."),
    dict(id="agnes_hs_5", text="Hester sent you? Of course she did. She thinks history is gossip that got lucky. She's not entirely wrong."),
]
HESTER_ON = [
    dict(id="hester_lyle_1", text="Lyle, you handsome thing. Is that a new hat? It's taller. Suspiciously taller. (The mayor clears his throat and goes pink.)"),
    dict(id="hester_agnes_1", text="Aggie, darling, you've gone pink. (Agnes, from across the square: \"I have done no such thing.\")"),
    dict(id="hester_agnes_2", text="Agnes will know who built that. Ask her. She'll have a folder and a look on her face."),
]
LYLE = [dict(id="lyle_hester_1", text="Miss Quill paid me a compliment on Tuesday. About the hat. I've been wearing it more. For civic reasons.")]

# When dating Hester: the town notices.
NOTICE = [
    ("wren", "You and Hester! Oh, love, I'm thrilled. I knew. I always know. Coffee's on me for a week."),
    ("agnes", "Well. I suppose someone had to. (She looks pleased.)"),
    ("bev", "Don't tell anyone, but I predicted this. I predict everything."),
]

GLAD = ("hester", "site:kettle_pond", "Kettle Pond! Somebody came in asking for a book about ponds. I didn't have one. I've ordered six.")
FOG = "Fog. The window shows the shop back to itself. Lovely. Come and look."
SNOW = "First snow. I'll light the window candles early. Someone always needs to see a lit window on the first snow."
SUMMER = "Summer evenings are too light for reading. I sit on the step and watch Main Street instead. It's a better book."

SPEND = {
    "place": "hester_flat", "after": 1150, "likes": ["lighten", "listen"], "trips": ["kettle_pond"], "busy_days": [],
    "openers": ["\"After hours. My favorite hours. Sit. Margin, move.\"",
                "Hester lights one candle on the counter and blows out the rest. \"There. Now it's a conversation.\"",
                "\"Ask me something nobody asks. I dare you.\"",
                "Hester is quiet a long time, which isn't like her. \"Can I tell you something without the patter?\""],
    "reacts": {"listen": "Hester talks, then stops, surprised you're still listening. \"Nobody lets me finish. You let me finish.\"",
               "ask": "\"A question! About me? Oh, I'll answer anything. Within reason. Within my reason.\"",
               "share": "\"Tell me more. No, more. I collect stories. Yours are better than most of my stock.\"",
               "lighten": "Hester laughs, properly, head back, and Margin leaves in protest."},
    "endings": ["\"Off you go. Mind the step, it creaks. It's meant to.\" She hands you a bookmark.",
                "\"That was nice. Don't tell Bev. She'll think we're having an affair. Let her think it.\"",
                "\"You're a good listener. It's rarer than first editions.\"",
                "\"Thank you for staying. Nobody stays.\" She doesn't say it as a joke."],
    "later": "\"I'm on the till, darling! After closing, come up. The stair creaks; that's how I'll know.\"",
    "missed": "\"Never mind. I read three chapters instead. Not one of them was as good as you'd have been.\"",
    "card": "\"Your {card} is on the shelf by the stairs. Customers keep trying to buy it.\"",
}
INVITATION = {"id": "after_hours", "name": "inv_after_hours", "place": "quill_cobweb", "at": 1170, "hearts": 2}
INV_TEXT = "A book and a pot of tea after closing"
TELL_REACT = "Oh, tell it slowly, darling. I want every word. I'll steal three of them."
MEMORY = [
    ("hm_mysteries", "answer:mysteries", "You read mysteries to fall asleep. I still think that's backwards. I've set one aside for you anyway."),
    ("hm_spooky", "answer:spooky", "My fellow spooky reader. I've a new one that creaks. You'll love it."),
    ("hm_lie_there", "answer:lie_there", "Did the poems help? You don't have to answer. You look rested. Mostly."),
]

# Hester's Pick: a line about it, by genre (some lines are more than they
# seem; those are in the spoiler file).
PICK_LINES = {
    "mystery": "This one has a twist I didn't see coming. And I always see them coming.",
    "ghost_story": "Read it by candlelight. Not one candle. Several. Trust me.",
    "romance": "Two fools who should have spoken sooner. Familiar, darling? No? Well.",
    "adventure": "For when you're tired of your own adventures. Someone else's, for a change.",
    "poetry": "Short. Read one at bedtime. Not two. Two's greedy.",
    "folk_tales": "Old stories. Older than they look. The fox one is true, I'm almost sure.",
    "nature": "Very slow, very lovely. Like you, darling, when you've been in the woods.",
    "local_history": "Aggie hated it, which means it's good.",
    "cookbook": "Rosa will disapprove. Make the soup anyway.",
    "how_to": "Useful. I'm told. I've never been useful in my life.",
    "childrens": "Don't laugh. It's the best book on the shelf.",
}

# What she says when the ranger tells her about a book chat (by feeling).
AFTER_CHAT = {
    "loved": "{name} loved it? Of course they did. I picked it for them in my head the day it came in.",
    "hated": "{name} hated it? Oh, wonderful. A good hate is worth ten polite likes. Tell me everything.",
    "cried": "{name} cried? I knew it. Don't tell them I knew it. Do tell them. No, don't.",
    "argues": "{name} argued with you? About the ending? Darling, that's the best review a book can get.",
    "twice": "{name} read it twice? Then I'll order three more. Twice is a sign.",
    "unfinished": "{name} never finished it? Some books wait. They're patient. I'll leave it on the shelf by the stairs.",
}

GAZETTE = "LIBRARY RENAMED. Books Move Two Doors Down. Agnes Satisfied. The Humdrum Public Library is now the Humdrum Historical Society: archive, old maps and the reading room, no books to take home. Novels are to be had at Quill & Cobweb on Main Street, Miss H. Quill proprietor, open from this week."
