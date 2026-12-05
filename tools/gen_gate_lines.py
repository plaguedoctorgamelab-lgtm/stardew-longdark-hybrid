"""The Gate Campground's words, drafted by the lab: campfire_lines (12
stories, 6 tunes, chat and the sing-along) and the camp's text. Used by
tools/gen_gate_food.py."""

STORIES = [
    "A camper tells of the summer her uncle hung the food bag so high in a tree that nobody, bear or person, ever got it down. \"It's still up there, they say. Full of marshmallows.\"",
    "A camper swears the loon on the lake laughed at him for missing the same fish three times. \"Not a call. A laugh. I know the difference.\"",
    "One of them tells of a tent pitched in the dark on a slope. \"We woke up four feet from where we went to sleep. Still in the tent. Still zipped.\"",
    "A camper tells the old one about the hiker who followed a cairn all afternoon, then found out it was three kids stacking rocks ahead of him. Everyone has heard it. Everyone laughs anyway.",
    "A camper tells of the night the raccoons opened a cooler with a latch, took exactly one hot dog each, and closed it again. \"Polite. That's what got me.\"",
    "A camper's grandad, she says, could tell the weather by his knee. \"Wrong once in forty years, and he blamed the knee.\"",
    "One of them tells of the canoe trip where the map blew into the lake on the first morning. \"Best trip we ever had. We just went where the water went.\"",
    "A camper tells, very slowly, about a sound outside the tent that went on for an hour. It turns out to have been his own sleeping bag zip in the wind. He still won't say it wasn't scary.",
    "A camper tells of a moose that stood in the middle of the road for twenty minutes. \"We waited. It waited. Then it left like it had somewhere to be.\"",
    "One of them tells of burning the pancakes so badly on a camp stove that the smoke brought a ranger. \"A different ranger. Not you. Probably.\"",
    "A camper tells of the first time she saw the stars away from town, and had to sit down because there were too many of them.",
    "A camper tells of the trail sign that said two miles for three hours straight. \"Every sign. Two miles. I think about it still.\"",
]

TUNES = [
    "Someone strums a slow tune on a guitar, the kind everybody half knows. Nobody sings, and that's fine.",
    "A camper plays a jig on a tin whistle, too fast, and then again slower when nobody can clap along.",
    "A soft guitar tune drifts round the fire. The camper keeps losing the last chord and going back for it.",
    "Somebody hums an old lullaby, and one by one the others hum it too.",
    "A camper plays a harmonica, badly and happily. A dog somewhere joins in.",
    "Someone picks out a song about a river on the guitar. The fire pops in the quiet bits, as if it knows the song.",
]

CHAT = [
    "The campers argue, kindly, about the right way to toast a marshmallow. Golden, says one. On fire, says another.",
    "A camper asks how long you've been the ranger out here. They nod at the answer like it means something.",
    "Someone passes round a bag of trail mix with all the chocolate already picked out.",
    "The campers trade the best thing they saw today. One says a heron. One says the outlook. One says lunch.",
    "A camper asks what the weather will do tomorrow. You give your best guess, and they trust it more than you do.",
    "The fire settles with a sigh, and for a while nobody says anything at all.",
    "A camper says they came for one night and are already planning next summer.",
    "Somebody's kid asks if rangers sleep. The parents shush them. You say: sometimes.",
    "The campers compare blisters, proudly.",
    "A camper points out a satellite crossing the sky, and everyone watches it until it's gone.",
]

SING = [
    "Tonight is the sing-along. Every camper at the gate is round the fire, singing loud and not quite together.",
    "The sing-along goes round the fire: one song each, and nobody is allowed to say they can't sing.",
    "A camper starts a round, and it falls apart on the third go, and everyone laughs and starts again.",
    "The sing-along winds down to one guitar and a few tired voices, and then just the fire.",
]

LINES = ([{"id": "cf_story_%02d" % (i + 1), "kind": "story", "text": t} for i, t in enumerate(STORIES)]
         + [{"id": "cf_tune_%02d" % (i + 1), "kind": "tune", "text": t} for i, t in enumerate(TUNES)]
         + [{"id": "cf_chat_%02d" % (i + 1), "kind": "chat", "text": t} for i, t in enumerate(CHAT)]
         + [{"id": "cf_sing_%02d" % (i + 1), "kind": "sing", "text": t} for i, t in enumerate(SING)])

TEXT = {
    "hint_x_gate_fire": "X: the camp fire",
    "hint_x_gate_woodpile": "X: the woodpile",
    "hint_x_gate_board": "X: read the campground board",
    "hint_x_gate_pump": "X: the water pump",
    "hint_x_gate_before": "X: an old fire ring",
    "gc_before": "Mown grass and the stones of an old fire ring, half sunk in the turf. People camped here once. A campground kit would fit nicely.",
    "gc_fire_title": "The camp fire",
    "gc_sit": "Sit at the fire",
    "gc_cook": "Cook something",
    "gc_light": "Light the fire (1 firewood from the pile)",
    "gc_ash": "Clear the ash",
    "gc_leave": "Leave it",
    "msg_gc_lit": "You light the fire. The campers' faces turn towards it.",
    "msg_gc_lit_alone": "You light the fire. It crackles away in the empty camp.",
    "msg_gc_quiet": "Quiet hours. The fire stays out until morning.",
    "msg_gc_no_wood": "The woodpile is empty. Bring firewood.",
    "msg_gc_ash_first": "The fire ring is choked with ash. Clear it first.",
    "msg_gc_ash_cleared": "You shovel out the ash and lay the stones straight. Ready for tonight.",
    "msg_gc_stocked": "You stack {n} firewood on the pile. It holds {have} of {most} now.",
    "msg_gc_pile_full": "The woodpile is full.",
    "msg_gc_need_firewood": "The woodpile has {have} of {most}. Bring firewood to stack it.",
    "msg_gc_pump": "You work the pump handle. Cold, clean water gushes out. The campers fill their pots here.",
    "msg_gc_sit_none": "Nobody's at the fire tonight.",
    "msg_gc_sing_tonight": "The campers at the gate are planning a sing-along tonight.",
    "gc_board": "GATE CAMPGROUND\n\nQuiet hours: 22:00 to 07:00. Fires out, lanterns low.\nTomorrow: {forecast}\nWoodpile: {wood}\nTents up tonight: {tents} of 6\n\nPark news: {news}",
    "gc_wood_full": "full",
    "gc_wood_some": "about half",
    "gc_wood_low": "low",
    "gc_wood_empty": "empty",
    "gc_news_none": "a quiet week",
    "gc_news_visitors": "{n} visitors this week so far",
    "gc_report_first": "Campers at the gate, at last. The Chief",
    "pt_sit_gate_fire": "Sit at the camp fire",
    "jtn_gate_woodpile": "Stock the Gate Woodpile",
    "jtnote_gate_woodpile_0": "The woodpile at the gate campground is getting low. Campers like a fire. The Chief",
    "jtnote_gate_woodpile_1": "Firewood for the gate campground, please. They burned through it last night.",
    "jtnote_gate_woodpile_2": "The gate campers asked about wood for tonight's fire.",
    "js_t_gate_woodpile": "Fill the woodpile at the gate campground",
    "jt_kind_stock_woodpile": "Stock the woodpile",
    "jtn_gate_ash": "Clear the Gate Fire Ring",
    "jtnote_gate_ash_0": "A busy weekend at the gate campground. The fire ring needs the ash cleared. The Chief",
    "jtnote_gate_ash_1": "The gate fire ring is full of ash after the weekend.",
    "js_t_gate_ash": "Clear the ash from the gate fire ring",
    "jt_kind_clear_ash": "Clear the ash",
}
