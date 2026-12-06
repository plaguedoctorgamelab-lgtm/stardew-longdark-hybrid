"""Dialog Rework (docs/Dialog Rework Spec.md, built as 0.10.27), content side.
Runs tools/gen_first_days.py first (unless --no-chain), then:

- the new tables: row_choices (the situational slot and its priorities),
  again_lines (short second-talk lines), balloon_lines (wave answers,
  passing hellos, calls, "Later, then"), overheard_chatter (groups talking
  among themselves) and invite_first (the activities each person suggests
  first);
- extends spend_time (per beat, the two ways to respond), introductions
  (two answers, the light one first) and the chat lines' replies (the light
  one marked as the default);
- folds the "How are you?" and "What's good around here?" answers into chat
  lines (nothing is thrown away; Ask about no longer lists them);
- the rework's words, and the gift reactions said in the talk box.

Numbers live in data/tuning/tuning.json ("dialog"). Rows it adds carry
"_dr"; running it again gives the same files.

Run: python -I tools/gen_dialog.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.27"
PEOPLE = ["wren", "rosa", "teo", "marge", "nell", "agnes", "bev", "gus", "sol", "lyle", "esme", "pip", "dot", "hester"]


def load(name):
    path = os.path.join(CONTENT, name + ".json")
    if not os.path.exists(path):
        return {"note": "", "rows": []}
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def put_rows(table, rows, note=None):
    """Replaces this tool's rows in a table with `rows` (each tagged)."""
    d = load(table)
    if note is not None:
        d["note"] = note
    ids = {r["id"] for r in rows}
    keep = [r for r in d["rows"] if r.get("_dr") != TAG and r["id"] not in ids]
    for r in rows:
        r["_dr"] = TAG
    d["rows"] = keep + rows
    save(table, d)


# --- words -----------------------------------------------------------------------------

TEXT = {
    # The row.
    "dr_ask": "Ask about…",
    "dr_spend": "Got a minute?",
    "dr_invite": "Invite…",
    "dr_bye": "Bye",
    "dr_tell": "Tell {name} about {story}",
    "dr_report": "Here's what I found out",
    "dr_report_any": "That's just what I needed to know. Thank you.",
    "dr_favor_yes": "I'll see what I can do",
    "dr_favor_no": "Not now",
    "dr_favor_taken": "It's on your clipboard.",
    # Ask about.
    "dr_ask_topic": "Ask about {topic}",
    "dr_ask_odd": "Seen anything odd lately?",
    "dr_ask_else": "Something else…",
    "dr_ask_which": "Ask {name} about…",
    # Spend time.
    "dr_spend_yes_any": "Sure. Walk with me.",
    "dr_see_you_then": "See you then",
    "dr_another_time": "Another time",
    "dr_see_you": "Good. I'll look out for you.",
    "dr_spend_left": "You and {name} leave it there for today.",
    # Invitations.
    "dr_sounds_good": "Sounds good",
    "dr_another_day": "Another day",
    "dr_today": "Today",
    "dr_tomorrow": "Tomorrow",
    "dr_inv_suggest_any": "{day}? I'm free from {time}.",
    # Again, and balloons with nothing of their own.
    "dr_again_any": "Back again? Good.",
    "dr_balloon_wave": "Hello!",
    "dr_balloon_hello": "Morning, {ranger}.",
    "dr_balloon_busy": "Another time!",
    "dr_balloon_later": "Later, then.",
    # Favor things handed over.
    "dr_handed_any": "Oh, {ranger}. Thank you.",
    # Gifts, in the box.
    "dr_gift_love": "Oh! The {item}? I love it. Thank you.",
    "dr_gift_like": "The {item}. That's kind of you.",
    "dr_gift_neutral": "For me? Well. Thank you.",
    "dr_gift_dislike": "Oh. The {item}. That's... thoughtful.",
    "dr_gift_hate": "I'll find a place for it. Somewhere.",
    "dr_gift_birthday": "On my birthday? Oh, you. Thank you.",
    "dr_gift_limit": "You're spoiling me. Keep it for next week.",
    "dr_gift_no": "Oh, I couldn't take that.",
}

# Their own words where a line is theirs.
OWN = {
    "dr_spend_yes_wren": "Go on then. Back step, five minutes.",
    "dr_spend_yes_rosa": "Sit. I'll bring something.",
    "dr_spend_yes_teo": "Oh. Yeah. Okay. Walk with me?",
    "dr_spend_yes_marge": "Walk, then.",
    "dr_spend_yes_nell": "Finally, someone interesting. Come on.",
    "dr_spend_yes_agnes": "I can spare a minute. Possibly two.",
    "dr_spend_yes_bev": "Oh, have I got time for you.",
    "dr_spend_yes_gus": "... Sure.",
    "dr_spend_yes_sol": "Yes. Come and see the light.",
    "dr_spend_yes_lyle": "The mayor always has a minute. Come.",
    "dr_spend_yes_esme": "I thought you might ask. Come.",
    "dr_spend_yes_pip": "YES. Come on, come on!",
    "dr_spend_yes_dot": "Mail can wait. It usually does.",
    "dr_spend_yes_hester": "For you, darling, an hour. Sit.",
    "dr_inv_suggest_wren": "{day}? After close, about {time}. I'll save the window.",
    "dr_inv_suggest_rosa": "{day}. {time}. Come hungry.",
    "dr_inv_suggest_teo": "Um. {day}? Around {time}? If that's, yeah.",
    "dr_inv_suggest_marge": "{day}. {time}. Don't be late.",
    "dr_inv_suggest_nell": "{day}, {time}. Unless I've left town. Kidding.",
    "dr_inv_suggest_agnes": "{day} at {time}. I'll write it down.",
    "dr_inv_suggest_bev": "Ooh. {day}? {time}? I'll tell nobody.",
    "dr_inv_suggest_gus": "{day}. {time}.",
    "dr_inv_suggest_sol": "{day}, about {time}. The light's good then.",
    "dr_inv_suggest_lyle": "{day} at {time}. I'll clear my diary.",
    "dr_inv_suggest_esme": "{day}. {time}. I already knew you'd ask.",
    "dr_inv_suggest_pip": "{day}?! {time}! Don't forget!",
    "dr_inv_suggest_dot": "{day}, {time}. I close early then.",
    "dr_inv_suggest_hester": "{day} at {time}, darling. Wear something.",
    "dr_handed_teo": "You found them? I'd lose my head if it wasn't, well. Thanks.",
    "dr_handed_rosa": "Ay, {ranger}. You're an angel. Sit, eat something.",
    "dr_handed_wren": "You star. That's going on the board.",
    "dr_handed_marge": "Good. Thanks.",
    "dr_handed_nell": "No way. Thank you. Seriously.",
    "dr_handed_agnes": "Excellent. The record thanks you. So do I.",
    "dr_handed_bev": "Oh, you didn't! Wait till I tell everyone.",
    "dr_handed_gus": "... Thanks.",
    "dr_handed_sol": "Oh, lovely. Thank you, truly.",
    "dr_handed_lyle": "Splendid work, {ranger}. Splendid.",
    "dr_handed_esme": "Ah. Right on time.",
    "dr_handed_pip": "YOU FOUND IT! You're the BEST ranger!",
    "dr_handed_dot": "Signed, sealed, delivered. Thank you.",
    "dr_handed_hester": "Darling, you're a marvel. Thank you.",
    "dr_gift_love_wren": "For me? Oh, love. You've made my week.",
    "dr_gift_love_rosa": "Ay, cariño! This is perfect. Perfect!",
    "dr_gift_love_teo": "Is this... for me? Wow. Thank you.",
    "dr_gift_love_marge": "Hm. Good one. Thanks.",
    "dr_gift_love_nell": "Shut up. You actually listened. Thanks.",
    "dr_gift_love_agnes": "Now this is a gift worth filing. Thank you.",
    "dr_gift_love_bev": "Oh! Wait till I show everyone!",
    "dr_gift_love_gus": "... Oh. That's good. Thanks.",
    "dr_gift_love_sol": "Oh, the colour of it. Thank you.",
    "dr_gift_love_lyle": "Magnificent! Truly magnificent.",
    "dr_gift_love_esme": "Ah. You knew. Thank you.",
    "dr_gift_love_pip": "NO WAY. Is it mine? It's MINE!",
    "dr_gift_love_dot": "Well. That's going on the counter. Thank you.",
    "dr_gift_love_hester": "Darling. You shouldn't have. You absolutely should.",
}

# --- again lines: short second-talk lines, sometimes fitting the hour or weather -------

AGAIN = {
    "wren": [("Back already, love?", {}), ("Still here? I'll put you to work.", {}), ("Forget something? Happens to me hourly.", {}),
             ("Twice in one morning. I'm honoured.", {"time": "morning"}), ("Dry off before you drip on my floor.", {"weather": "rain"})],
    "rosa": [("You again? Good. Sit.", {}), ("Did you eat yet? Don't lie.", {}), ("Mijo, I'm busy, but I'm listening.", {}),
             ("In this rain? Come in, come in.", {"weather": "rain"})],
    "teo": [("Oh. Hey again.", {}), ("Hi. Still, um. Still here.", {}), ("Back so soon? That's nice, actually.", {}),
            ("Long day, huh.", {"time": "evening"})],
    "marge": [("Ranger.", {}), ("Again.", {}), ("Forget something?", {}), ("Still wet? Get a better jacket.", {"weather": "rain"})],
    "nell": [("You again. Not complaining.", {}), ("Back for more? Bold.", {}), ("Still bored here too, huh?", {}),
             ("Fog's making everyone weird today.", {"weather": "fog"})],
    "agnes": [("Back again. Curious.", {}), ("A second visit. I'll make a note.", {}), ("Yes? I'm listening, mostly.", {})],
    "bev": [("Back already? I knew you'd miss me.", {}), ("Oh, hello again! Anything new?", {}), ("Twice in a day! People will talk.", {}),
            ("My bones still ache in this fog.", {"weather": "fog"})],
    "gus": [("...", {}), ("Hm. Again.", {}), ("... Yeah?", {})],
    "sol": [("Hello again. The light's moved.", {}), ("You're back. Good.", {}), ("Still here? Me too.", {}),
            ("Evening already. Where'd it go?", {"time": "evening"})],
    "lyle": [("Ranger! Again! Splendid.", {}), ("Back so soon? Civic duty calls, I see.", {}), ("The mayor is always available. Briefly.", {})],
    "esme": [("I knew you'd come back.", {}), ("Again. Yes.", {}), ("You forgot nothing. Ask anyway.", {})],
    "pip": [("You're BACK!", {}), ("Hi again! Did you see anything yet?", {}), ("Again! This is the best day.", {})],
    "dot": [("Back again? No new mail yet.", {}), ("Still here, Ranger?", {}), ("Hello again. Mind the scales.", {})],
    "hester": [("Back so soon, darling? Flattering.", {}), ("Again? Margin will get jealous.", {}), ("Couldn't stay away. They never can.", {}),
               ("Rain's good for reading. Sit.", {"weather": "rain"})],
}

# --- balloons: one short line each, 30 characters at most ---------------------------------

BALLOONS = {
    "wren": {"wave": ["Be right with you!", "Morning, love!"], "hello": ["Morning, {ranger}!", "Usual's on, love!"], "busy": ["Later, love!"], "later": ["Later, then, love."]},
    "rosa": {"wave": ["Hola, {ranger}!", "Come eat later!"], "hello": ["Mijo! You're thin!", "Hola, {ranger}!"], "busy": ["Go, go! Later!"], "later": ["Later, then. Eat!"]},
    "teo": {"wave": ["Oh. Hey.", "Hi. Um, hi!"], "hello": ["Oh, hey {ranger}.", "Hi."], "busy": ["Oh. Later, maybe."], "later": ["Oh. Later, then."]},
    "marge": {"wave": ["Ranger.", "Mm."], "hello": ["Ranger.", "Dry boots?"], "busy": ["Later."], "later": ["Later, then."]},
    "nell": {"wave": ["Hey, you!", "Look who it is."], "hello": ["Hey, {ranger}.", "Been anywhere good?"], "busy": ["Go on, busy bee."], "later": ["Fine. Later, then."]},
    "agnes": {"wave": ["Good day.", "Ranger."], "hello": ["Good day, {ranger}.", "Ah. The ranger."], "busy": ["Another time."], "later": ["Later, then."]},
    "bev": {"wave": ["Yoo-hoo!", "Over here, dear!"], "hello": ["Morning, {ranger}!", "Have you heard?!"], "busy": ["Later, dear!"], "later": ["Well! Later, then."]},
    "gus": {"wave": ["...", "Hm."], "hello": ["Ranger.", "..."], "busy": ["..."], "later": ["Later."]},
    "sol": {"wave": ["Hello, hello.", "What a light today."], "hello": ["Hello, {ranger}.", "Lovely morning."], "busy": ["Another time."], "later": ["Later, then."]},
    "lyle": {"wave": ["Ranger! Splendid!", "Good day to you!"], "hello": ["Good day, {ranger}!", "Fine morning!"], "busy": ["Carry on, Ranger!"], "later": ["Later, then!"]},
    "esme": {"wave": ["I know, I know.", "There you are."], "hello": ["Hello, {ranger}.", "I was expecting you."], "busy": ["Go. I'll wait."], "later": ["Later, then."]},
    "pip": {"wave": ["HI RANGER!", "Ranger! Ranger!"], "hello": ["HI {ranger}!", "Seen any bigfoots?"], "busy": ["Bye! BYE!"], "later": ["Aw. Later, then!"],
            "call": ["RANGER!", "{ranger}! Over here!"]},
    "dot": {"wave": ["Morning!", "Nothing for you yet!"], "hello": ["Morning, {ranger}.", "Post's late again."], "busy": ["Later!"], "later": ["Later, then."]},
    "hester": {"wave": ["Darling!", "Yoo-hoo, darling!"], "hello": ["Darling, hello.", "There's my ranger."], "busy": ["Later, darling!"], "later": ["Later, then, darling."]},
}

# --- overheard chatter: groups that stand together, two to four short lines ---------------

CHATTER = [
    ("sol_lyle", ["sol", "lyle"], [
        ([("lyle", "The green looks well, Sol."), ("sol", "It's the light, Lyle."), ("lyle", "The light is civic too.")], {}),
        ([("sol", "Everything's grey today."), ("lyle", "Distinguished grey."), ("sol", "Ha. Yes, all right.")], {"weather": "fog"}),
        ([("lyle", "Rain on the square again."), ("sol", "It washes the colours."), ("lyle", "It washes my hat.")], {"weather": "rain"}),
    ]),
    ("marge_dot", ["marge", "dot"], [
        ([("dot", "Parcel for you, Marge."), ("marge", "Boots?"), ("dot", "Smells like boots.")], {}),
        ([("marge", "Snow by Friday."), ("dot", "The post won't like that."), ("marge", "Post's soft.")], {"season": "winter"}),
        ([("dot", "Busy at the park lately."), ("marge", "Good. Paths need feet."), ("dot", "And postcards.")], {}),
    ]),
    ("marge_gus", ["marge", "gus"], [
        ([("marge", "Gus."), ("gus", "Marge."), ("marge", "Bridge rail's loose."), ("gus", "... I know.")], {}),
        ([("gus", "Cedar's dry."), ("marge", "Good wood?"), ("gus", "... Yeah.")], {}),
    ]),
    ("green_three", ["sol", "lyle", "pip"], [
        ([("pip", "Mayor! Is bigfoot civic?"), ("lyle", "Er. Ask the ranger."), ("sol", "Ha!")], {}),
        ([("pip", "Sol, paint me a bear!"), ("sol", "A small one?"), ("pip", "A HUGE one!"), ("lyle", "Not on the bench.")], {}),
    ]),
    ("rosa_esme", ["rosa", "esme"], [
        ([("rosa", "You're not eating, Esme."), ("esme", "I ate yesterday."), ("rosa", "Ay. Come by tonight.")], {}),
        ([("esme", "Your onions will sell out."), ("rosa", "You saw that?"), ("esme", "I smelled it.")], {}),
    ]),
    ("lyle_hester", ["lyle", "hester"], [
        ([("hester", "New hat, Lyle?"), ("lyle", "The same hat, Hester."), ("hester", "Taller, though.")], {}),
        ([("lyle", "The park's doing well."), ("hester", "Thanks to the ranger."), ("lyle", "And the council.")], {}),
    ]),
    ("bev_pip", ["bev", "pip"], [
        ([("bev", "Pip, did you hear?"), ("pip", "Hear what?!"), ("bev", "I'll tell you later.")], {}),
        ([("pip", "Bev, is the ranger famous?"), ("bev", "Oh, very."), ("pip", "I KNEW it!")], {}),
    ]),
    ("bev_sol", ["bev", "sol"], [
        ([("bev", "Sol, the fog's in my bones."), ("sol", "It's in my paint."), ("bev", "Well, there you are.")], {"weather": "fog"}),
        ([("bev", "Painting anyone I know?"), ("sol", "Only the trees."), ("bev", "Pity.")], {}),
    ]),
    ("bev_lyle", ["bev", "lyle"], [
        ([("bev", "Is the bunting pink, Lyle?"), ("lyle", "Salmon."), ("bev", "It's pink.")], {}),
    ]),
    ("esme_hester", ["esme", "hester"], [
        ([("hester", "Read anything good, Esme?"), ("esme", "Your face."), ("hester", "Darling, rude.")], {}),
        ([("esme", "The willow says hello."), ("hester", "Tell it I'm busy.")], {}),
    ]),
    ("teo_nell", ["teo", "nell"], [
        ([("nell", "Play me something, Teo."), ("teo", "Here? Um. No."), ("nell", "Coward.")], {}),
        ([("teo", "Still leaving town?"), ("nell", "Someday."), ("teo", "Take me with you.")], {}),
    ]),
    ("wren_esme", ["wren", "esme"], [
        ([("wren", "Usual, Esme?"), ("esme", "You know it is."), ("wren", "I do, love.")], {}),
    ]),
    ("wren_gus", ["wren", "gus"], [
        ([("wren", "Black, two sugars?"), ("gus", "..."), ("wren", "Three. Got it.")], {}),
    ]),
    ("teo_pip", ["teo", "pip"], [
        ([("pip", "Teo! Is the creek haunted?"), ("teo", "It's just low notes."), ("pip", "HAUNTED notes.")], {}),
    ]),
    ("nell_pip", ["nell", "pip"], [
        ([("pip", "Nell, can you climb that?"), ("nell", "Obviously."), ("pip", "Do it NOW!")], {}),
    ]),
]

# --- the situational slot, by priority (content data, so play can reorder it) -------------

ROW_CHOICES = [
    {"id": "research_ready", "priority": 0, "note": "Agnes: a research folder is ready to collect"},
    {"id": "tell", "priority": 1, "note": "The freshest story this person cares about, not yet told them"},
    {"id": "research", "priority": 2, "note": "Agnes: ask for a research folder (her work comes before a chat; once one's asked for, Got a minute? shows)"},
    {"id": "spend", "priority": 3, "note": "Got a minute? (no Spend time with them today)"},
    {"id": "invite", "priority": 4, "note": "Invite…: 2 hearts or more, and they're off work or nearly"},
]

INVITE_FIRST = {
    "wren": ["coffee", "creek_walk", "bench"], "rosa": ["supper", "bench", "coffee"], "teo": ["fishing", "creek_walk", "supper"],
    "marge": ["creek_walk", "park_trip", "fishing"], "nell": ["park_trip", "creek_walk", "coffee"], "agnes": ["coffee", "bench", "creek_walk"],
    "bev": ["coffee", "bench", "supper"], "gus": ["fishing", "bench", "coffee"], "sol": ["creek_walk", "bench", "park_trip"],
    "lyle": ["bench", "supper", "coffee"], "esme": ["creek_walk", "bench", "coffee"], "pip": ["fishing", "park_trip", "creek_walk"],
    "dot": ["coffee", "bench", "supper"], "hester": ["supper", "coffee", "bench"],
}

# Introductions: two answers, the light one first (highlighted). The ones kept
# are those the ranger's memory lines and Hester's shelf already listen for.
INTRO_KEEP = {
    "wren": ["hot", "tea"], "rosa": ["define", "yesterday"], "teo": ["hum", "birds"], "marge": ["hill", "not_yet"],
    "nell": ["park", "deciding"], "agnes": ["name", "should"], "bev": ["not_saying", "no_bears"], "gus": ["a_bit", "fix"],
    "sol": ["changes", "green"], "lyle": ["mostly", "very"], "esme": ["surprise", "tell"], "pip": ["lots", "not_yet"],
    "dot": ["write", "read"], "hester": ["mysteries", "spooky"],
}

# Chat replies: the light, easygoing answer (never one that commits the ranger).
REPLY_DEFAULT = {
    "tf_chat_wren_0": "Just a stroll", "tf_chat_rosa_0": "Like a king", "tf_chat_teo_0": "Good luck", "tf_chat_marge_0": "Thanks",
    "tf_chat_nell_0": "She'd miss you", "tf_chat_agnes_0": "Really?", "tf_chat_bev_0": "Scandalous", "tf_chat_gus_0": "Smells good",
    "tf_chat_sol_0": "Lovely", "tf_chat_lyle_0": "Very tidy", "tf_chat_esme_0": "Me too", "tf_chat_pip_0": "Fair point",
    "tf_chat_dot_0": "Of course", "tf_chat_hester_0": "Poor Margin", "tf_chat_hester_1": "Yes", "tf_chat_hester_2": "It is",
    "hb_chat_hester_r0": "Laugh it off", "hb_chat_hester_r1": "That's cheating",
}

TUNING = {
    "_note": "Dialog Rework (scripts/town/convo.gd, 0.10.27). The row, Ask about, replies, Spend time beats and Invite never show more than 3 (fixed in code). text_cps: how fast a talk line types out; line_chars: the longest line in the box (longer text splits); fade_seconds: the Spend time scene fading in. balloon_chars, balloon_seconds, balloon_per_word: a balloon's length and time on screen. chatter_reach_tiles: how near the ranger hears a group; chatter_group_tiles: how close together they stand; chatter_repeat_minutes: once per group per game hour; chatter_gap_seconds: between its lines. walk_off_tiles: walking this far from someone who came over gets \"Later, then\". gift_reach_tiles: the gift icon shows within this (talk reach). invite_soon_minutes: \"nearly\" off work. never_gift: item kinds a right-click never gives.",
    "text_cps": 60.0,
    "line_chars": 90,
    "fade_seconds": 0.6,
    "balloon_chars": 30,
    "balloon_seconds": 3.0,
    "balloon_per_word": 0.2,
    "chatter_reach_tiles": 6.0,
    "chatter_group_tiles": 3.0,
    "chatter_repeat_minutes": 60,
    "chatter_gap_seconds": 2.2,
    "walk_off_tiles": 4.0,
    "gift_reach_tiles": 1.5,
    "invite_soon_minutes": 60,
    "never_gift": ["tool", "favor", "job", "kit", "group", "page", "placeable", "park_thing", "magic", "postcard"],
}


def check_len(text, most, where):
    filled = text.replace("{ranger}", "Ranger")
    if len(filled) > most:
        raise SystemExit("too long (%d > %d) in %s: %s" % (len(filled), most, where, text))


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_first_days.py")])

    # Tuning.
    tp = os.path.join(ROOT, "data", "tuning", "tuning.json")
    with open(tp, encoding="utf-8") as f:
        raw = f.read()
    tn = json.loads(raw)
    tn["dialog"] = TUNING
    indent = 1 if raw.startswith("{\n \"") else 2
    with open(tp, "w", encoding="utf-8", newline="\n") as f:
        json.dump(tn, f, indent=indent, ensure_ascii=False)
        f.write("\n")

    put_rows("row_choices", [dict(r) for r in ROW_CHOICES],
             "Dialog Rework: the situational choice in a conversation's row, lowest priority first; only the first that applies shows.")

    rows = []
    for p, lines in AGAIN.items():
        for i, (text, cond) in enumerate(lines):
            r = {"id": "again_%s_%d" % (p, i), "person": p, "text": text}
            r.update(cond)
            rows.append(r)
    put_rows("again_lines", rows, "Dialog Rework: a person's short line for every talk after the day's real chat. Conditions: time (morning, afternoon, evening), weather, season, where (indoors, outdoors).")

    rows = []
    for p, kinds in BALLOONS.items():
        for kind, lines in kinds.items():
            for i, text in enumerate(lines):
                check_len(text, TUNING["balloon_chars"], "balloon %s %s" % (p, kind))
                rows.append({"id": "bl_%s_%s_%d" % (p, kind, i), "person": p, "kind": kind, "text": text})
    put_rows("balloon_lines", rows, "Dialog Rework: quick lines in floating balloons. kind: wave (answering a wave), hello (a friend passing), busy (the ranger looks busy), later (the ranger walked off), call (coming over; else their name for the ranger).")

    rows = []
    for gid, who, variants in CHATTER:
        for i, (lines, cond) in enumerate(variants):
            for sp, text in lines:
                assert sp in who, (gid, sp)
                check_len(text, TUNING["balloon_chars"], "chatter %s" % gid)
            assert 2 <= len(lines) <= 4, gid
            r = {"id": "oc_%s_%d" % (gid, i), "group": gid, "people": who, "lines": [[sp, t] for sp, t in lines]}
            r.update(cond)
            rows.append(r)
    put_rows("overheard_chatter", rows, "Dialog Rework: people standing together talk among themselves in balloons when the ranger is near, once per group per game hour. people: the group (all must be out, standing close). Conditions as again_lines. spoiler: rows touching a mystery (none yet).")

    put_rows("invite_first", [{"id": p, "order": o} for p, o in INVITE_FIRST.items()],
             "Dialog Rework: the activities each person suggests first when invited (at most three are offered).")

    # Spend time: two ways to respond per beat, the favorite first.
    resp = ["listen", "ask", "share", "lighten"]
    d = load("spend_time")
    for r in d["rows"]:
        likes = r.get("likes") or ["listen"]
        others = [x for x in resp if x not in likes]
        r["beats"] = [[likes[0], others[0]], [likes[1] if len(likes) > 1 else likes[0], others[1 % len(others)]]]
    save("spend_time", d)

    # Introductions: two answers, the light one first.
    d = load("introductions")
    for r in d["rows"]:
        keep = INTRO_KEEP.get(r["id"])
        if not keep:
            continue
        old = r.get("answers_all") or r["answers"]
        r["answers_all"] = old
        by = {a["id"]: a for a in old}
        r["answers"] = [by[k] for k in keep]
    save("introductions", d)

    # Chat replies: the default marked, and first.
    d = load("dialogue")
    for r in d["rows"]:
        if r["id"] in REPLY_DEFAULT:
            want = REPLY_DEFAULT[r["id"]]
            reps = r["replies"]
            assert any(a["label"] == want for a in reps), r["id"]
            for a in reps:
                a.pop("default", None)
                if a["label"] == want:
                    a["default"] = True
            reps.sort(key=lambda a: 0 if a.get("default") else 1)
    d["rows"] = [r for r in d["rows"] if r.get("_dr") != TAG]
    # "How are you?" and "What's good around here?" become chat lines.
    ta = load("topic_answers")
    for r in ta["rows"]:
        if r["topic"] in ("q_how", "q_good") and "cond" not in r:
            d["rows"].append({"id": "dr_" + r["id"], "speaker": r["person"], "text": r["text"], "_dr": TAG})
    save("dialogue", d)

    # Words.
    t = load("text")
    have = {r["id"] for r in t["rows"]}
    t["rows"] = [r for r in t["rows"] if r.get("_dr") != TAG]
    for k, v in list(TEXT.items()) + list(OWN.items()):
        if k in have and not any(r["id"] == k for r in t["rows"]):
            pass
        t["rows"].append({"id": k, "text": v, "_dr": TAG})
    save("text", t)
    print("dialog rework content written")


if __name__ == "__main__":
    main()
