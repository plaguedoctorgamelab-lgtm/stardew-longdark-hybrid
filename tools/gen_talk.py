"""Writes the Talking and Favors spec's content (docs/Talking and Favors
Spec.md, stages 1 to 3) on top of everything before it: runs tools/gen_7d.py
first, then adds or updates:
- stage 1, Make it work: Dot Fairweather the postmistress (the town's Dot,
  moved from the grocery to the post office), the boards' Take it or Leave
  it words, parcels and the cubby, favor things, hearts in words;
- stage 2, Meeting people: waves, signs, the welcome, the Who's Who,
  introductions and welcome tokens, the town glad of the park, weather
  moods (tools/gen_talk_lines.py holds the long tables of lines);
- stage 3, Talking: chat replies, topics, Ask about and Tell about, the
  grapevine, rumors that narrow, the Gazette and park visitors.
Rows it adds carry "_tf"; running it again gives the same files.
Lines are drafts in each person's voice from docs/Townsfolk Voice Sheets.md.

Run: python -I tools/gen_talk.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.11"
sys.path.insert(0, HERE)
import gen_talk_lines as L  # noqa: E402
import gen_talk_lines_s3 as L3  # noqa: E402
import gen_talk_lines_s4 as L4  # noqa: E402
import gen_talk_lines_s5 as L5  # noqa: E402


def load(name):
    return json.load(open(os.path.join(CONTENT, name + ".json"), encoding="utf-8"))


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")


def upsert(name, rows, note=None):
    """Replaces rows by id (or adds them), tagged _tf. A new table is made."""
    p = os.path.join(CONTENT, name + ".json")
    d = load(name) if os.path.exists(p) else {"note": note or "", "rows": []}
    if note:
        d["note"] = note
    by = {r["id"]: i for i, r in enumerate(d["rows"])}
    for r in rows:
        r = dict(r, _tf=TAG)
        if r["id"] in by:
            d["rows"][by[r["id"]]] = r
        else:
            d["rows"].append(r)
    save(name, d)


def text_rows(m):
    return [{"id": k, "text": v} for k, v in m.items()]


# --- stage 1: make it work ----------------------------------------------------------------

TEXT_S1 = {
    # The town board, read one note at a time.
    "fv_board_title": "The Humdrum notice board",
    "fv_board_empty": "Nothing new pinned up today. A thumbtack holds a corner of somebody's old lost-cat poster.",
    "fv_note_line": "{name}  ·  from {who}",
    "fv_note_head": "{name}\nfrom {who}",
    "fv_note_rewards": "For your trouble: {rewards}.",
    "fv_note_until": "Pinned up until the end of {season}.",
    "fv_take_or_leave": "Y: Take it      N: Leave it",
    "fv_note_left": "You leave the note where it is. It'll stay up a while.",
    "fv_taken_on": "On your clipboard: {name}",
    "fv_letter_head": "A letter from {who}: {name}",
    "fv_letter_left": "You fold the letter away. No harm in leaving it.",
    "fv_another_later": "\"Once you're done with {thing}, I've got another thing. No rush.\"",
    "fv_cubby_key_sent": "Dot sends a cubby key with it, so the parcel can be collected at any hour.",
    "fv_rw_money": "{n}g",
    "fv_rw_recipe": "a recipe",
    "fv_rw_rumor": "a rumor for the map",
    "fv_rw_thing": "something to keep",
    "fv_down_any": "\"My note? Oh, don't you worry. It sorted itself out.\"",
    "fv_down_next": "\"Next {season}!\"",
    "fv_down_wren": "\"That old note? I took it down, love. Someone's cousin sorted it. No harm done.\"",
    "fv_down_rosa": "\"My note? I found the onions myself, mija. Sit, you look hungry.\"",
    "fv_down_teo": "\"Oh, the note. I, um. It's fine. It sort of fixed itself. Mostly.\"",
    "fv_down_marge": "\"Took the note down. Sorted. Don't fuss.\"",
    "fv_down_nell": "\"I took my note down. Turns out I didn't need it. Turns out I don't need a lot of things.\"",
    "fv_down_agnes": "\"The note is retired, filed under 'resolved'. No harm done.\"",
    "fv_down_bev": "\"Oh, my note! Don't you worry. A man from the city sorted it. Well, a man. Well, I sorted it.\"",
    "fv_down_gus": "\"... Note's down. Fine.\"",
    "fv_down_sol": "\"I took the note down. The light changed, and so did what I wanted.\"",
    "fv_down_lyle": "\"The note has been withdrawn, Ranger. Matter closed. Perfectly ordinary.\"",
    "fv_down_esme": "\"I took it down. You knew you weren't going to, and that was right.\"",
    "fv_down_pip": "\"I took my note down! It's okay! Grandma helped instead!\"",
    "fv_down_dot": "\"Note's been returned to sender. That's me. No harm done.\"",
    # Favor things.
    "fv_thing_lost_keys": "keys",
    "fv_thing_song_notebook": "notebook",
    "fv_thing_lost_mitten": "mitten",
    "fv_thing_lost_locket": "locket",
    "fv_thing_lost_glasses": "glasses",
    "fv_label_someone": "Someone's {thing}",
    "fv_label_own": "{name}'s {thing}, for {name}",
    "fv_label_for": "{thing}, for {name}",
    "fv_not_mine": "\"That's {owner}'s, not mine.\" {name} hands it back.",
    "fv_not_yet": "{name} smiles. \"Not just yet. Hang on to it for me.\"",
    "fv_not_mine_someone": "\"Not mine, I'm afraid. Ask around?\"",
    "fv_repaired": "Some things you meant to hand over turned up in the chest.",
    "msg_no_room": "No room in your pack.",
    "msg_found_thing": "Found: {thing}.",
    "msg_favor_no_drop": "Better hang on to that. It belongs to someone.",
    # Talking: one way to talk, with favor things offered.
    "talk_title": "{name}",
    "talk_chat": "Chat",
    "talk_found_yours": "\"{name}, I found your {thing}!\"",
    "talk_yours": "\"{name}, are these yours?\" (Someone's {thing})",
    "talk_give_parcel": "\"{name}, a parcel for you.\"",
    "talk_give": "\"{name}, I brought the {item}.\"",
    # The post office.
    "po_one_for_you": "\"One for you, Ranger!\" Dot hums, and nods at the boxes on the counter.",
    "po_cubby_locked": "A parcel waits in the locked cubby by the door. Dot has a key for you, next time you see her.",
    "po_from_cubby": "You unlock the parcel cubby and take the parcel out.",
    "po_from_shelf": "Dot slides the parcel across the counter. \"Signed, sealed, and so forth.\"",
    "po_cubby_key": "Dot presses a small brass key into your hand. \"Your cubby key. Outside hours, your parcels wait in there. Don't lose it, I've only the one spare.\"",
    # The station board and the radio.
    "jt_station_board": "The station note board",
    "jt_offer_pinned": "On the station board: {name}",
    "jt_offer_line": "{name}",
    "jt_offer_head": "{name}\nfrom {who}",
    "jt_giver_chief_short": "the Chief",
    "jt_offer_lost": "Lost: {party}",
    "jt_lost_offer": "{party} haven't come back from {place}. Go and look for them?",
    "jt_lost_left": "You leave it. They'll find their own way to the gate by morning.",
    # Hearts, in words.
    "hr_gain_1": "a little friendship with {name}",
    "hr_gain_2": "about half a heart with {name}",
    "hr_gain_3": "about three quarters of a heart with {name}",
    "hr_gain_4": "a heart with {name}",
    "hr_gain_5": "a heart and a bit with {name}",
    "hr_gain_6": "a heart and a half with {name}",
    "hr_gain_7": "nearly two hearts with {name}",
    "hr_gain_8": "two hearts with {name}",
    "hr_gain_9": "two hearts and more with {name}",
    "hr_gain_many": "a great deal of friendship with {name}",
    "hr_filled": "A heart fills with {name}.",
}

TUNING_FAVORS = {
    "_note": "Talking and Favors spec, stage 1 (scripts/town/favors.gd). open_per_person: favors a person may have open at once. notes_per_day: new town-board notes each morning, rain_extra_notes more on a rainy one, never past board_max. note_days: a note left stays up this long. not_now_days: an in-person ask left with 'Not now' is not asked again for this long. down_days: a note taken down stays down this long. glint_tiles: how near a lost thing glints.",
    "open_per_person": 1,
    "notes_per_day": 1,
    "rain_extra_notes": 1,
    "board_max": 4,
    "note_days": 7,
    "not_now_days": 7,
    "down_days": 14,
    "glint_tiles": 3.0,
}

TUNING_SLOW = {
    "_note": "Talking and Favors spec, stage 4 (scripts/town/slow_time.gd). beats: choices in a Spend time; spend_points, trip_points: friendship for one; minutes_spend, minutes_trip: game minutes it takes; setting_reach_tiles: how near a best setting counts; invite_hearts: invitations from; plan_early, plan_late: minutes either side of a plan's time it can be kept; trip_arrive_tiles: how near the site a trip's talk begins; pip_home_by: Pip home before this minute; cards_pinned: postcards a person pins up; card_liked, card_loved: a postcard's friendship; hour_weekday (4 = Friday), hour_from, hour_to: the Humdrum Hour.",
    "beats": 2, "spend_points": 40, "trip_points": 60, "minutes_spend": 45, "minutes_trip": 60, "setting_reach_tiles": 5.0,
    "invite_hearts": 2, "plan_early": 30, "plan_late": 90, "trip_arrive_tiles": 6.0, "pip_home_by": 1080,
    "cards_pinned": 8, "card_liked": 45, "card_loved": 80, "hour_weekday": 4, "hour_from": 1140, "hour_to": 1200,
}

TUNING_WEIRD = {
    "_note": "Talking and Favors spec, stage 5 (scripts/town/weird.gd). Spoiler tuning; see docs/spoilers. near_tiles: how near an oddity is seen; cat_shops: where the town cat is each day, Monday first; gus_days: Gus answers this many days later; long_night_day, long_night_from: winter's day and minute; long_night_mystery, vane_mystery: their mysteries; gazette_chance, call_chance: odd items.",
    "near_tiles": 6.0, "cat_shops": ["carpentry", "casa_luna", "library", "gifts", "outfitters", "percolator", "town_hall"],
    "gus_days": 3, "long_night_day": 25, "long_night_from": 1436, "long_night_mystery": "b", "vane_mystery": "a",
    "gazette_chance": 0.5, "call_chance": 0.34,
}


# Dot Fairweather, the postmistress. She keeps the corner grocery below her
# flat too, on an honour jar while the post office is open.
DOT_ROUTINE = {
    "default": [[0, "grocery"], [510, "town_hall"], [960, "main_street"], [1020, "square_bench"], [1140, "grocery"]],
    "sat": [[0, "grocery"], [600, "square_green"], [780, "casa_luna"], [900, "creek_path"], [1080, "grocery"]],
    "sun": [[0, "grocery"], [660, "creek_path"], [780, "grocery"]],
}


def stage_1():
    upsert("text", text_rows(TEXT_S1))
    d = load("townsfolk")
    for r in d["rows"]:
        if r["id"] == "dot":
            r.update({"name": "Dot Fairweather", "age": "60s", "role": "Postmistress, and keeps the corner grocery",
                      "_tf": TAG})
    save("townsfolk", d)
    d = load("town_places")
    for r in d["rows"]:
        if r["id"] == "grocery":
            r.update({"name": "The Corner Grocery", "_tf": TAG})
        if r["id"] == "town_hall":
            r.update({"keeper": "dot", "_tf": TAG})
    save("town_places", d)
    d = load("routines")
    for r in d["rows"]:
        if r["id"] == "dot":
            for k in list(r.keys()):
                if k not in ("id",):
                    del r[k]
            r.update(DOT_ROUTINE)
            r["_tf"] = TAG
    save("routines", d)
    # Dot's lines, in her postmistress's voice.
    d = load("dialogue")
    by = {r["id"]: r for r in d["rows"]}
    for lid, line in L.DOT_LINES.items():
        r = by[lid]
        r["text"] = line
        r["_095"] = "Dot, the postmistress"
        r["_tf"] = TAG
    save("dialogue", d)


# --- stage 2: meeting people --------------------------------------------------------------

TOKEN_ICONS = {"wren": "token_coffee_voucher", "rosa": "token_plate", "agnes": "token_library_card", "pip": "token_sighting_form", "dot": "token_cubby_key"}

# Art Request 37: the post office's new furniture, and town details placed
# about town (place, offset in tiles, when they show).
POST_FURNITURE = [
    {"id": "sorting_desk", "kind": "decor", "pos": [2, 7], "size": [3, 1], "sprite": "int_post_sorting_desk"},
    {"id": "mail_sacks", "kind": "decor", "pos": [10, 8], "size": [2, 1], "sprite": "int_post_mail_sacks"},
    {"id": "parcel_shelf", "kind": "decor", "pos": [7, 3], "size": [3, 1], "sprite": "int_post_parcel_shelf"},
    {"id": "scales", "kind": "decor", "pos": [5, 7], "size": [1, 1], "sprite": "int_post_scales"},
]
POST_DECOR = []
TOWN_DETAILS = [
    ("post_box", "obj_post_box", "town_hall", [-1.5, 0.2], "always"),
    ("parcel_cubby", "obj_parcel_cubby", "town_hall", [-3.1, -0.2], "always"),
    ("bicycle", "det_bicycle", "grocery", [1.8, 0.4], "dry"),
    ("flower_box", "det_flower_box", "percolator", [-1.6, -0.2], "season:spring summer"),
    ("hopscotch", "det_hopscotch", "square_green", [-3.0, 2.0], "dry"),
    ("newspapers", "det_newspaper_bundle", "town_hall", [0.6, 0.6], "morning"),
    ("glove", "det_glove_on_fence", "lane_east", [0.5, 0.5], "season:winter"),
    ("puddle", "det_puddle", "main_street", [2.0, 1.0], "weather:rain storm"),
    ("leaves", "det_leaves_pile", "square_green", [3.0, 2.0], "season:autumn"),
    ("hat", "det_hat_on_bench", "square_bench", [0.0, 0.0], "odd:hat"),
    ("footprints", "det_footprints", "main_street", [-2.0, 0.5], "odd:fog_walkers"),
    ("raincloud", "det_small_raincloud", "house_arden", [0.0, -3.5], "odd:private_rain"),
    ("vane_roof", "det_weathervane_roof", "outfitters", [0.0, -5.0], "odd:vane_rooftop"),
]
ROOM_DETAILS = [
    ("snow_globe", "det_snow_globe", "gifts", [3, 3], "always"),
    ("book", "det_book_on_shelf", "library", [4, 3], "always"),
    ("cups", "det_cups_in_a_row", "percolator", [4, 4], "odd:early_cups"),
    ("cat", "det_grey_cat", "cat", [2, 6], "odd:town_cat"),
]


def stage_ar37():
    upsert("town_details", [{"id": i, "sprite": sp, "place": pl, "offset": off, "when": w} for i, sp, pl, off, w in TOWN_DETAILS]
           + [{"id": "room_" + i, "sprite": sp, "room": pl, "pos": pos, "when": w} for i, sp, pl, pos, w in ROOM_DETAILS],
           "Art Request 37: small details about town and in rooms. place and offset (tiles) or room and pos; when: always, dry, morning, season:<names>, weather:<ids>, or odd:<oddity> (only while that oddity is showing).")
    d = load("town_interiors")
    for r in d["rows"]:
        if r["id"] == "town_hall":
            inner = r["interior"]
            inner["furniture"] = [f for f in inner["furniture"] if f["id"] not in {p["id"] for p in POST_FURNITURE}] + [dict(f) for f in POST_FURNITURE]
            inner["decor"] = [x for x in inner.get("decor", []) if x["sprite"] != "int_post_parcel_shelf"]
            decor = inner["decor"]
            for dd in POST_DECOR:
                if not any(x["sprite"] == dd["sprite"] for x in decor):
                    decor.append(dict(dd))
            r["_tf"] = TAG
    save("town_interiors", d)


def stage_2():
    rows = []
    for pid, (question, answers, token) in L.INTRODUCTIONS.items():
        r = {"id": pid, "question": "intro_q_" + pid, "answers": []}
        if pid in L.ASK_NAME:
            r["ask_name"] = "intro_name_" + pid
        for aid, label, reply in answers:
            r["answers"].append({"id": aid, "label": "intro_a_%s_%s" % (pid, aid), "reply": "intro_r_%s_%s" % (pid, aid)})
        if token:
            tk = {"name": "intro_tk_" + pid, "text": "intro_tkt_" + pid, "icon": TOKEN_ICONS.get(pid, "token_spare")}
            for k in ("item", "flag"):
                if k in token:
                    tk[k] = token[k]
            r["token"] = tk
        rows.append(r)
    upsert("introductions", rows, "Talking and Favors spec, stage 2: each first meeting's question, its answers (each with a reply, remembered) and the welcome token most people give.")
    text = dict(L.TEXT_S2)
    for pid, (question, answers, token) in L.INTRODUCTIONS.items():
        text["intro_q_" + pid] = question
        for aid, label, reply in answers:
            text["intro_a_%s_%s" % (pid, aid)] = label
            text["intro_r_%s_%s" % (pid, aid)] = "\"%s\"" % reply if not reply.startswith(".") else reply
        if token:
            text["intro_tk_" + pid] = token["name"]
            text["intro_tkt_" + pid] = token["text"]
    for pid, line in L.ASK_NAME.items():
        text["intro_name_" + pid] = line
    for pid, line in L.WAVES.items():
        text["meet_wave_" + pid] = line
    upsert("text", text_rows(text))
    upsert("weather_moods", [dict(m) for m in L.MOODS], "Talking and Favors spec, stage 2: weather moods. places: who goes where between from and to (minutes) in that weather; shops_close: shops shut early; board_extra: more notes on the town board; first_snow: the first snow of winter only.")
    # Lines: the town glad of the park, and each weather mood's.
    lines = []
    for k, (pid, event, line) in enumerate(L.GLAD):
        lines.append({"id": "tf_glad_%s_%d" % (pid, k), "speaker": pid, "event": event, "text": line})
    for pid, line in L.FOG.items():
        lines.append({"id": "tf_fog_" + pid, "speaker": pid, "weather": "fog", "text": line})
    for pid, line in L.SNOW.items():
        lines.append({"id": "tf_snow_" + pid, "speaker": pid, "weather": "first_snow", "text": line})
    for pid, line in L.SUMMER_EVENING.items():
        lines.append({"id": "tf_summer_eve_" + pid, "speaker": pid, "weather": "summer_evening", "text": line})
    upsert("dialogue", lines)


# --- stage 3: talking -----------------------------------------------------------------------

def stage_3():
    upsert("talk_people", [{"id": p, "reliable": r} for p, r in L3.RELIABLE.items()],
           "Talking and Favors spec, stage 3: how reliable each person is about each kind of thing (small, medium or large rumor circles); 'other' for everything else.")
    topics, text = [], dict(L3.TEXT_S3)
    for tid, (kind, name, cond, note, lm, rkind) in L3.TOPICS.items():
        r = {"id": tid, "kind": kind, "name": "topic_" + tid, "cond": cond}
        text["topic_" + tid] = name
        if note:
            r["note"] = "topic_note_" + tid
            text["topic_note_" + tid] = note
        if lm:
            r["landmark"] = lm
        if rkind:
            r["rkind"] = rkind
        topics.append(r)
    upsert("topics", topics, "Talking and Favors spec, stage 3: the notebook's Topics. kind: place, person, odd, mentioned or always; cond: when it joins (always, met:, site_found:, rumor:, favor:, or a job condition; 'given' when an answer gives it); landmark: a place rumor circles are drawn round; rkind: the kind of thing, for how reliable people are.")
    answers = []
    for k, (pid, topic, line, gives, rumor) in enumerate(L3.ANSWERS):
        r = {"id": "ta_%s_%s_%d" % (pid, topic, k), "person": pid, "topic": topic, "text": line, "rumor": rumor}
        if gives:
            r["topic_gives"] = gives
        answers.append(r)
    for fid, step, pid, topic, line, nxt in L3.FAVOR_TALK:
        answers.append({"id": "tf_%s_%d" % (fid, step), "person": pid, "topic": topic, "favor": fid, "step": step, "text": line, "next": nxt, "rumor": True})
    upsert("topic_answers", answers, "Talking and Favors spec, stage 3: what people say when asked about a topic, in their own voice. favor and step: a favor's own exchange for that talk step. topic_gives: a topic it adds; rumor: whether it draws a rumor circle (place topics only).")
    stories = []
    for sid, name, cond, cares, reacts, gives, topic in L3.STORIES:
        stories.append({"id": sid, "name": "story_" + sid, "cond": cond, "cares": cares, "reacts": reacts, "gives": gives, "topic": topic})
        text["story_" + sid] = name
    upsert("stories", stories, "Talking and Favors spec, stage 3: stories the ranger tells. cond: what earns it (talk: ones are earned by the game); cares: who it means most to (friendship, once); reacts: their own lines; gives: a topic it gives them; topic: the place whose rumors it settles.")
    upsert("grapevine", [{"id": k, "lines": v} for k, v in L3.GRAPEVINE.items()],
           "Talking and Favors spec, stage 3: public happenings as people bring them up. lines by person, 'any' for the rest; close_<person>: when it was someone close to them who was helped.")
    upsert("ranger_memory", [{"id": i, "person": p, "needs": n, "text": t} for i, p, n, t in L3.MEMORY],
           "Talking and Favors spec, stage 3: what people remember of the ranger, said once. needs: answer:<id> (their introduction question) or told:<story>.")
    gz = [{"id": "gz_o_%d" % k, "kind": "ordinary", "text": t} for k, t in enumerate(L3.GAZETTE_ORDINARY)]
    gz += [{"id": "gz_c_%d" % k, "kind": "classified", "text": t} for k, t in enumerate(L3.GAZETTE_CLASSIFIED)]
    upsert("gazette", gz, "Talking and Favors spec, stage 3: the Humdrum Gazette's ordinary news and classifieds. (Odd items come with stage 5, from the spoiler file.)")
    vq = []
    for qid, q, needs, good in L3.VISITOR_QUESTIONS:
        vq.append({"id": qid, "question": "vq_q_" + qid, "needs": needs, "good": "vq_g_" + qid})
        text["vq_q_" + qid] = q
        text["vq_g_" + qid] = good
    upsert("visitor_questions", vq, "Talking and Favors spec, stage 3: a park visitor's one question. needs: what a good answer needs the ranger to know.")
    upsert("text", text_rows(text))
    # Chat lines with a quick reply.
    lines = []
    for pid, chats in L3.CHAT_REPLIES.items():
        for k, (line, replies) in enumerate(chats):
            lines.append({"id": "tf_chat_%s_%d" % (pid, k), "speaker": pid, "text": line,
                          "replies": [{"label": a, "answer": b} for a, b in replies]})
    upsert("dialogue", lines)
    # A favor's talk steps are asked about: each gets its topic.
    talk = {(f, st): t for f, st, p, t, a, b in L3.FAVOR_TALK}
    d = load("town_favors")
    for r in d["rows"]:
        for i, stp in enumerate(r["steps"]):
            if (r["id"], i) in talk:
                stp["topic"] = talk[(r["id"], i)]
                r["_tf"] = TAG
    save("town_favors", d)


# --- stage 4: slow time, and the 26 favors reworked ----------------------------------------

ITEMS_S4 = {
    "wild_mint": ("Wild mint", "A handful of wild mint from beside the trail. For Wren.", "favor", "item_wild_mint"),
    "cedar_bough": ("Cedar bough", "A fallen cedar bough, fragrant. For Gus.", "favor", "item_cedar_bough"),
    "bunting": ("Bunting", "A parcel of festival bunting for the square. Pink. Salmon, the mayor says.", "favor", "item_bunting"),
    "weathervane": ("Copper weathervane", "The bandstand's copper fox. For the mayor.", "favor", "item_weathervane"),
    "copper_fox": ("Small copper fox", "A small copper fox for the station mantel. It always seems to be facing somewhere interesting.", "keepsake", "item_copper_fox"),
    "camp_radio": ("Camp radio", "A small radio for nights out: the forecast, and the Humdrum Hour on Fridays.", "tool", "item_camp_radio"),
}
FIXED_TEXT = {"jt_kind_spend": "Spend time", "jt_kind_trip": "A park trip", "fvr_porch_chair": "A porch chair for the station"}


def stage_4():
    text = dict(L4.TEXT_S4)
    text.update(FIXED_TEXT)
    rows = []
    for pid, d in L4.SPEND.items():
        r = {"id": pid, "place": d["place"], "after": d["after"], "likes": d["likes"], "trips": d["trips"], "busy_days": d["busy"],
             "openers": d["openers"], "reacts": d["reacts"], "endings": d["endings"], "later": d["later"], "missed": d["missed"], "card": d["card"]}
        if "before" in d:
            r["before"] = d["before"]
        if "topic" in d:
            r["topic"] = d["topic"]
        rows.append(r)
    upsert("spend_time", rows, "Talking and Favors spec, stage 4: each person's Spend time. place/after/before: their best setting ('walking': anywhere outdoors); likes: the responses they warm to; openers and endings by depth (1 to 4); reacts by response; later: when busy; missed: a missed plan; card: a postcard pinned up; trips: park sites they'd walk to ('forest_edge' for Pip); busy_days: days they can't.")
    inv = []
    for iid, (name, place, at, food, hearts) in L4.INVITATIONS.items():
        r = {"id": iid, "name": "inv_" + iid, "place": place, "at": at, "hearts": hearts}
        text["inv_" + iid] = name
        if food:
            r["meal"] = True
            r["food"] = food
        inv.append(r)
    upsert("invitations", inv, "Talking and Favors spec, stage 4: what the ranger can invite someone to. at: the minute it starts; meal: a shared meal counts as a proper meal; hearts: from how many hearts.")
    upsert("humdrum_hour", [{"id": "hh_call_%d" % k, "kind": "call", "text": t} for k, t in enumerate(L4.HOUR_CALLS)],
           "Talking and Favors spec, stage 4: the Humdrum Hour's ordinary call-ins. (Odd calls are spoiler rows.)")
    # Items: postcards, favor finds, the camp radio.
    items, sites = [], {}
    for r in load("sites")["rows"]:
        sites[r["id"]] = r
    for k in L4.POSTCARDS:
        nm = k.replace("_", " ").title()
        items.append({"id": "pc_" + k, "name": "item_pc_" + k, "kind": "postcard", "stack": 5, "icon": "pc_" + k})
        text["item_pc_" + k] = "Postcard: " + nm
        text["item_desc_pc_" + k] = "A postcard of %s. Send it through Dot to someone in town." % nm
    for iid, (name, desc, kind, icon) in ITEMS_S4.items():
        items.append({"id": iid, "name": "item_" + iid, "kind": kind, "stack": 1, "icon": icon})
        text["item_" + iid] = name
        text["item_desc_" + iid] = desc
    upsert("items", items)
    d = load("shops")
    for r in d["rows"]:
        if r["id"] == "outfitters" and not any(e["item"] == "camp_radio" for e in r["sells"]):
            r["sells"].append({"item": "camp_radio", "price": 80})
            r["_tf"] = TAG
    save("shops", d)
    upsert("job_steps", [{"id": "spend", "stays_done": True, "label": "jt_kind_spend"}, {"id": "trip", "stays_done": True, "label": "jt_kind_trip"}])
    # The 26 favors reworked. The old ones stay, retired, so games under way
    # can still finish them; they're never offered again.
    d = load("town_favors")
    by = {r["id"]: r for r in d["rows"]}
    for r in d["rows"]:
        if r["id"] not in L4.FAVORS:
            r["retired"] = True
            r["_tf"] = TAG
    for fid, (who, name, offer, appears, kind, note, steps, rewards, any_order) in L4.FAVORS.items():
        out_steps = []
        for i, st in enumerate(steps):
            st = dict(st)
            lid = "fvs_%s_%d" % (fid, i)
            text[lid] = st["label"]
            st["label"] = lid
            out_steps.append(st)
        row = {"id": fid, "type": "townsfolk", "giver": "townsfolk", "from": who, "offer": offer, "appears": appears,
               "name": "fv_" + fid, "note": "fvnote_" + fid, "size": "small", "season": "until_done", "kind": kind,
               "steps": out_steps, "rewards": rewards, "_tf": TAG}
        if any_order:
            row["any_order"] = True
        # Agnes copies the page and gives it back.
        if fid == "agnes_archive":
            row["keep_items"] = True
        text["fv_" + fid] = name
        text["fvnote_" + fid] = note
        if fid in by:
            by[fid].clear()
            by[fid].update(row)
        else:
            d["rows"].append(row)
    save("town_favors", d)
    topics = []
    for tid, (kind, name, cond, note) in L4.FAVOR_TOPICS.items():
        topics.append({"id": tid, "kind": kind, "name": "topic_" + tid, "cond": cond, "note": "topic_note_" + tid, "rkind": "town"})
        text["topic_" + tid] = name
        text["topic_note_" + tid] = note
    upsert("topics", topics)
    answers = []
    for fid, step, pid, topic, line, nxt in L4.FAVOR_TALK + L4.KEEPER_TALK:
        answers.append({"id": "tf_%s_%d" % (fid, step), "person": pid, "topic": topic, "favor": fid, "step": step, "text": line, "next": nxt, "rumor": True})
    upsert("topic_answers", answers)
    upsert("text", text_rows(text))


# --- stage 5: the weird (SPOILERS: rows go to spoiler_talk) -----------------------------------

def stage_5():
    rows, text, topics, answers = [], dict(L5.TEXT_S5), [], []
    for oid, o in L5.ODDITIES.items():
        r = {"id": oid, "kind": "oddity", "text": o["text"], "where": o["where"], "topic": "odd_" + oid}
        for k in ("from", "to", "weather", "weekday", "chance", "dry", "first_snow", "needs", "once", "hint"):
            if k in o and o[k] != "":
                r[k] = o[k]
        rows.append(r)
        topics.append({"id": "odd_" + oid, "kind": "odd", "name": "topic_odd_" + oid, "cond": "given", "spoiler": True})
        text["topic_odd_" + oid] = o["topic"]
        for pid, line in o["answers"].items():
            answers.append({"id": "ta_odd_%s_%s" % (oid, pid), "person": pid, "topic": "odd_" + oid, "text": line, "rumor": False, "spoiler": True})
    for pid, (hint, reveal, topic) in L5.SIDES.items():
        rows.append({"id": "side_" + pid, "kind": "side", "person": pid, "hint": hint, "reveal": reveal})
        topics.append({"id": "odd_side_" + pid, "kind": "odd", "name": "topic_odd_side_" + pid, "cond": "given", "spoiler": True})
        text["topic_odd_side_" + pid] = topic
    for mid, name in L5.MYSTERIES.items():
        topics.append({"id": "odd_mystery_" + mid, "kind": "odd", "name": "topic_odd_mystery_" + mid, "cond": "given", "spoiler": True, "mystery": mid})
        text["topic_odd_mystery_" + mid] = name
    for pid, mys, key, src, note, said, starts in L5.PIECES:
        r = {"id": "piece_" + pid, "kind": "piece", "mystery": mys, "key": key, "source": src, "note": note}
        if said:
            r["said"] = said
        if starts:
            r["starts"] = True
        rows.append(r)
    for topic, (mys, times) in L5.STARTS.items():
        rows.append({"id": "start_" + topic, "kind": "start", "mystery": mys, "times": times})
    for fid, f in L5.FINALS.items():
        rows.append(dict({"id": fid, "kind": "final"}, **f))
    for gid, t, needs, after in L5.GAZETTE_ODD:
        r = {"id": gid, "kind": "gazette", "text": t}
        if needs:
            r["needs"] = needs
        if after:
            r["after"] = after
        rows.append(r)
    for cid, t, tower in L5.CALLS:
        r = {"id": cid, "kind": "call", "text": t}
        if tower:
            r["at_tower"] = tower
        rows.append(r)
    upsert("spoiler_talk", rows, "SPOILERS. Talking and Favors spec, stage 5 (scripts/town/weird.gd), from docs/spoilers/talking_SPOILERS_addendum.md: oddities, strange sides, mystery pieces, finals, odd Gazette items and odd Hour calls. Never shown in status emails, sample sheets or debug screens.")
    for fid, step, pid, topic, line, nxt in L5.MYSTERY_TALK:
        answers.append({"id": "tf_%s_%d" % (fid, step), "person": pid, "topic": topic, "favor": fid, "step": step, "text": line, "next": nxt, "rumor": False, "spoiler": True})
    upsert("topics", topics)
    upsert("topic_answers", answers)
    upsert("text", text_rows(text))


def main():
    subprocess.run([sys.executable, "-I", os.path.join(HERE, "gen_7d.py")], check=True)
    stage_1()
    stage_2()
    stage_3()
    stage_4()
    stage_5()
    stage_ar37()
    p = os.path.join(ROOT, "data", "tuning", "tuning.json")
    t = json.load(open(p, encoding="utf-8"))
    t["favors"] = TUNING_FAVORS
    t["meet"] = L.TUNING_MEET
    t["talk"] = L3.TUNING_TALK
    t["slow"] = TUNING_SLOW
    t["weird"] = TUNING_WEIRD
    for k, v in L.TUNING.items():
        t[k] = v
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(t, indent=2, ensure_ascii=False) + "\n")
    for stage in L.STAGES:
        stage(upsert, load, save, TAG)
    print("talking and favors content written")


if __name__ == "__main__":
    main()
