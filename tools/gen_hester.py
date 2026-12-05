"""Writes the Hester and Books spec's content (docs/Hester and Books
Spec.md) on top of everything before it: runs tools/gen_talk.py first (the
top of the content chain until now), then adds or updates:
- stage 1, the move: Hester Quill and Quill & Cobweb (her row, home, hours,
  routine, gifts, voice, introduction, Spend time), the library renamed the
  Humdrum Historical Society (its room re-dressed, the Gazette item), the
  grocery's book shelf turned back into groceries;
- stage 2, who else read it: forty books at Hester's (the Phase 7 books she
  sells, and new ones), their readers and how they felt, book topics and
  book stories, Hester's Pick lines;
- stage 3, research: research topics, folders, mystery pieces, old maps;
- stage 4, Hester's heart: her oddities, strange side and five story beats
  (from tools/gen_hester_spoilers.py, into the spoiler tables).
Rows it adds carry "_hb"; running it again gives the same files.

Run: python -I tools/gen_hester.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TUNING = os.path.join(ROOT, "data", "tuning", "tuning.json")
TAG = "0.10.19"
sys.path.insert(0, HERE)
import gen_hester_books as B  # noqa: E402
import gen_hester_lines as H  # noqa: E402
import gen_hester_research as R  # noqa: E402
import gen_hester_spoilers as S  # noqa: E402

GENRE_ICON = {"ghost_story": "item_book_ghost_story", "childrens": "item_book_childrens"}
GENRE_NAMES = {"mystery": "mystery", "ghost_story": "ghost story", "romance": "romance", "adventure": "adventure", "poetry": "poems",
               "folk_tales": "folk tales", "nature": "nature book", "local_history": "local history", "cookbook": "cookbook",
               "how_to": "how-to book", "childrens": "children's book"}


def load(name):
    return json.load(open(os.path.join(CONTENT, name + ".json"), encoding="utf-8"))


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")


def upsert(name, rows, note=None):
    p = os.path.join(CONTENT, name + ".json")
    d = load(name) if os.path.exists(p) else {"note": note or "", "rows": []}
    if note:
        d["note"] = note
    by = {r["id"]: i for i, r in enumerate(d["rows"])}
    for r in rows:
        r = dict(r, _hb=TAG)
        if r["id"] in by:
            d["rows"][by[r["id"]]] = r
        else:
            d["rows"].append(r)
            by[r["id"]] = len(d["rows"]) - 1
    save(name, d)


def text(m):
    upsert("text", [{"id": k, "text": v} for k, v in m.items()])


def price_of(genre, volume=0):
    if volume:
        return B.PENNY
    return B.PRICE.get(genre, B.NOVEL)


# --- stage 1: the move ----------------------------------------------------------------------

QC_ROOM = {
    "size": [13, 10], "floor": "interior_boards_warm", "wall": "interior_wall_paper", "trim": "interior_trim", "wall_height": 3,
    "entry": [6, 8], "floor_alts": ["interior_boards_warm_alt_1", "interior_boards_warm_alt_2"],
    "decor": [{"sprite": "int_qc_cobweb_corner", "pos": [0.1, 0.4]}, {"sprite": "interior_picture_pine", "pos": [6.5, 1]},
              {"sprite": "int_qc_cobweb_corner", "pos": [11.9, 0.4]}],
    "rugs": [{"sprite": "interior_rug_large", "pos": [5, 6]}, {"sprite": "interior_doormat", "pos": [6, 8]}],
    "furniture": [
        {"id": "shelf_1", "kind": "decor", "pos": [0, 3], "size": [3, 1], "sprite": "int_qc_tall_shelf"},
        {"id": "ladder", "kind": "decor", "pos": [3, 3], "size": [1, 1], "sprite": "int_qc_ladder"},
        {"id": "shelf_2", "kind": "decor", "pos": [4, 3], "size": [3, 1], "sprite": "int_qc_tall_shelf_b"},
        {"id": "shelf_3", "kind": "decor", "pos": [7, 3], "size": [3, 1], "sprite": "int_qc_tall_shelf"},
        {"id": "stair", "kind": "stair", "pos": [10, 3], "size": [2, 1], "sprite": "int_qc_stair"},
        {"id": "counter", "kind": "counter", "pos": [5, 5], "size": [3, 1], "sprite": "int_qc_counter"},
        {"id": "bay", "kind": "decor", "pos": [0, 6], "size": [3, 1], "sprite": "int_qc_bay_window", "fog_sprite": "int_qc_bay_window_fog"},
        {"id": "chair", "kind": "decor", "pos": [10, 6], "size": [2, 1], "sprite": "int_qc_reading_chair"},
        {"id": "display", "kind": "decor", "pos": [8, 7], "size": [2, 1], "sprite": "int_qc_display_table"},
        {"id": "candles", "kind": "decor", "pos": [12, 8], "size": [1, 1], "sprite": "int_qc_candles"},
        {"id": "door", "kind": "exit", "pos": [6, 9], "size": [1, 1], "sprite": "furniture_door"},
    ],
    "keeper_at": [6, 4], "guest_spots": [[3, 7], [10, 8]],
    "note": "Hester and Books spec: Quill & Cobweb. Shelves to the ceiling with the rolling ladder, the counter with the ledger and candles, the bay window seat, the reading chair, the creaky stair up to Hester's flat.",
}
FLAT_ROOM = {
    "size": [9, 8], "floor": "interior_boards_warm", "wall": "interior_wall_planks", "trim": "interior_trim", "wall_height": 3,
    "entry": [4, 6], "floor_alts": ["interior_boards_warm_alt_1", "interior_boards_warm_alt_2"],
    "decor": [{"sprite": "int_hf_window", "pos": [3.5, 0.4]}, {"sprite": "int_qc_cobweb_corner", "pos": [7.9, 0.4]}],
    "rugs": [{"sprite": "interior_doormat", "pos": [4, 6]}],
    "furniture": [
        {"id": "bed", "kind": "decor", "pos": [0, 3], "size": [3, 2], "sprite": "int_hf_bed"},
        {"id": "stove", "kind": "decor", "pos": [7, 3], "size": [2, 1], "sprite": "int_hf_stove"},
        {"id": "books", "kind": "decor", "pos": [5, 3], "size": [1, 1], "sprite": "int_hf_book_stacks"},
        {"id": "armchair", "kind": "decor", "pos": [6, 5], "size": [2, 1], "sprite": "int_hf_armchair"},
        {"id": "door", "kind": "exit", "pos": [4, 7], "size": [1, 1], "sprite": "furniture_door"},
    ],
    "guest_spots": [[5, 6], [2, 5]],
    "note": "Hester and Books spec: Hester's flat over the shop. Small and cluttered: the brass bed, books for tables, the window over Main Street, the stove and kettle.",
}
SOCIETY_FURNITURE = {
    "shelves_1": "int_hs_archive_shelf", "shelves_2": "int_hs_archive_shelf", "shelves_3": "int_hs_archive_shelf", "shelves_4": "int_hs_archive_shelf",
    "counter": "int_hs_desk",
}
SOCIETY_EXTRA = [
    {"id": "drawers", "kind": "map_drawers", "pos": [8, 7], "size": [3, 1], "sprite": "int_hs_map_drawers"},
    {"id": "case", "kind": "decor", "pos": [5, 8], "size": [3, 1], "sprite": "int_hs_display_case"},
]
SOCIETY_DECOR = [{"sprite": "int_hs_photos_wall", "pos": [6.5, 0.9]}, {"sprite": "int_map_survey_1902", "pos": [0.8, 0.9]},
                 {"sprite": "int_map_hiking_club", "pos": [2.6, 0.9]}, {"sprite": "int_map_fire", "pos": [10.6, 0.9]},
                 {"sprite": "int_map_fishing", "pos": [12.4, 0.9]}]

TEXT_S1 = {
    "town_hester_up": "Hester comes down the creaky stair and lets you in. \"Come up, darling. Mind the fourth step. It has opinions.\"",
    "town_stair_up": "The stair goes up to Hester's flat. It creaks just looking at it.",
    "town_stair_shut": "The stair goes up to Hester's flat. Not now: she's in the shop, or out.",
    "shop_hester_pick": "Hester's Pick: {name}",
    "shop_hester_penny": "Held for you: {name}",
    "shop_hester_back": "\"For the shelf by the stairs.\" Hester takes {item} back for {price}g.",
    "shop_hester_pick_line": "Hester wraps it in brown paper and black string. \"{line}\"",
    "shop_hester_new": "\"A delivery came,\" Hester says. You didn't see a delivery. Nobody ever does.",
    "shop_no_skill": "\"No skill books here, darling. Those are found and given. {pointer}\"",
    "hb_buy_title": "Quill & Cobweb's shelves",
    "hb_skill_given": "{name} gives you {book}. \"{line}\"",
    "hb_ask_skill": "Ask about {book}",
    "msg_borrowed_back": "You give {book} back to {name}. \"{line}\"",
    "hb_borrow_back_line": "Keep it as long as you need. No, that's long enough. Thank you.",
    "hb_lent_you": "\"Here, take this. You'll like it.\" {name} lends you {book}.",
    "hb_club_nudge": "\"You've talked books with three people now. The book club meets on the green on rest days, darling. Bring opinions.\"",
    "hb_borrowed": "Borrowed from {name}",
    "hb_tell_book": "{book}",
    "hb_no_reader": "\"{book}? Haven't read it. Is it good?\"",
    "hb_hester_names_rest": "Hester leans on the counter. \"{book}? Who else read it? Darling, where do I start.\"",
    "hb_readers_note": "Read by: {names}",
    "hb_reader_unknown": "someone Hester hasn't named",
    "topic_kind_book": "Books",
    "story_book": "{book}",
    "fx_book": "a {genre}",
    "hb_owned": "on your shelf",
    "hb_menu_skill": "Ask about skill books",
    "fv_hester_candles": "Candles for the shop",
    "fvnote_hester_candles": "WANTED: candles. Any. Several. The shop has gone through its stock again, darling. Don't ask how. Bring three to the counter. H. Quill",
    "fvs_hester_candles_0": "Bring Hester 3 pine resin candles",
    "fv_hester_delivery": "Help with the delivery",
    "fvnote_hester_delivery": "Hester would love company shelving the week's delivery after closing. Mostly company. Some shelving.",
    "fvs_help_hester": "Spend time with Hester after closing",
}


def stage_1():
    upsert("townsfolk", [dict(H.TOWNSFOLK)])
    upsert("town_places", [dict(p) for p in H.PLACES])
    d = load("town_places")
    for r in d["rows"]:
        if r["id"] == "library":
            r.update({"name": "Humdrum Historical Society", "_hb": TAG})
    save("town_places", d)
    d = load("townsfolk")
    for r in d["rows"]:
        if r["id"] == "agnes":
            r.update({"role": "Keeps the Historical Society", "_hb": TAG})
    save("townsfolk", d)
    upsert("routines", [dict({"id": "hester"}, **H.ROUTINE)])
    ghost = ["book_" + b["id"] for b in B.NEW if b["genre"] == "ghost_story"]
    upsert("gift_tastes", [{"id": "hester", "love": ghost + H.GIFTS["love"][1:], "like": H.GIFTS["like"], "dislike": H.GIFTS["dislike"],
                            "hate": H.GIFTS["hate"], "books": {"ghost_story": "love", "any": "like"}}])
    upsert("talk_people", [{"id": "hester", "reliable": H.RELIABLE}])
    upsert("reader_tastes", [dict({"id": "hester"}, **H.READER)])
    # Her introduction.
    tx = {"intro_q_hester": H.INTRO_Q, "intro_name_hester": H.ASK_NAME, "intro_tk_hester": H.TOKEN["name"], "intro_tkt_hester": H.TOKEN["text"],
          "meet_wave_hester": H.WAVE, "ta_none_hester": H.TA_NONE, "ta_again_hester": H.TA_AGAIN, "tell_react_hester": H.TELL_REACT}
    ans = []
    for aid, label, reply in H.INTRO_A:
        ans.append({"id": aid, "label": "intro_a_hester_" + aid, "reply": "intro_r_hester_" + aid})
        tx["intro_a_hester_" + aid] = label
        tx["intro_r_hester_" + aid] = "\"%s\"" % reply
    upsert("introductions", [{"id": "hester", "question": "intro_q_hester", "answers": ans, "ask_name": "intro_name_hester",
                              "token": {"name": "intro_tk_hester", "text": "intro_tkt_hester", "icon": "token_spare"}}])
    # Her lines, and the town's.
    lines = []
    for ln in H.LINES:
        r = dict(ln)
        r["speaker"] = "hester"
        lines.append(r)
    for ln in H.HESTER_ON:
        lines.append(dict(ln, speaker="hester"))
    for ln in H.AGNES:
        lines.append(dict(ln, speaker="agnes"))
    for ln in H.LYLE:
        lines.append(dict(ln, speaker="lyle"))
    for k, (line, replies) in enumerate(H.CHATS):
        lines.append({"id": "tf_chat_hester_%d" % k, "speaker": "hester", "text": line, "patter": True,
                      "replies": [{"label": a, "answer": b} for a, b in replies]})
    for k, (line, replies) in enumerate(H.ROMANCE_CHATS):
        lines.append({"id": "hb_chat_hester_r%d" % k, "speaker": "hester", "text": line, "min_hearts": 4, "max_hearts": 7, "not_dating": True,
                      "replies": [{"label": a, "answer": b, "sets": c} for a, b, c in replies]})
    for who, line in H.NOTICE:
        lines.append({"id": "hb_notice_%s" % who, "speaker": who, "text": line, "partner": "hester"})
    pid, ev, line = H.GLAD
    lines.append({"id": "tf_glad_hester_0", "speaker": pid, "event": ev, "text": line})
    lines.append({"id": "tf_fog_hester", "speaker": "hester", "weather": "fog", "text": H.FOG})
    lines.append({"id": "tf_snow_hester", "speaker": "hester", "weather": "first_snow", "text": H.SNOW})
    lines.append({"id": "tf_summer_eve_hester", "speaker": "hester", "weather": "summer_evening", "text": H.SUMMER})
    upsert("dialogue", lines)
    # Topics: Hester as a person, and the town's answers about her.
    upsert("topics", [{"id": "p_hester", "kind": "person", "name": "topic_p_hester", "cond": "met:hester"}])
    tx["topic_p_hester"] = "Hester"
    answers = []
    for topic, said in H.ANSWERS.items():
        for k, line in enumerate(said):
            answers.append({"id": "hb_ta_hester_%s_%d" % (topic, k), "person": "hester", "topic": topic, "text": "\"%s\"" % line, "rumor": False})
    for who, line in H.ABOUT.items():
        answers.append({"id": "hb_ta_%s_p_hester" % who, "person": who, "topic": "p_hester", "text": "\"%s\"" % line, "rumor": False})
    upsert("topic_answers", answers)
    upsert("ranger_memory", [{"id": i, "person": "hester", "needs": n, "text": t} for i, n, t in H.MEMORY])
    sp = dict({"id": "hester"}, **H.SPEND)
    upsert("spend_time", [sp])
    # The Historical Society's room, and Quill & Cobweb's and the flat.
    d = load("town_interiors")
    have = {r["id"] for r in d["rows"]}
    for r in d["rows"]:
        if r["id"] == "library":
            inner = r["interior"]
            for f in inner["furniture"]:
                if f["id"] in SOCIETY_FURNITURE:
                    f["sprite"] = SOCIETY_FURNITURE[f["id"]]
            inner["furniture"] = [f for f in inner["furniture"] if f["id"] not in {x["id"] for x in SOCIETY_EXTRA}] + [dict(x) for x in SOCIETY_EXTRA]
            inner["decor"] = [x for x in inner["decor"] if x["sprite"] not in ("interior_picture_pine",) and not x["sprite"].startswith(("int_map_", "int_hs_"))] + [dict(x) for x in SOCIETY_DECOR]
            inner["note"] = "Hester and Books spec: the Humdrum Historical Society. The old shelves hold archive boxes; map drawers, framed maps and photographs, Agnes's desk, the reading room's two tables."
            r["_hb"] = TAG
    save("town_interiors", d)
    upsert("town_interiors", [{"id": "quill_cobweb", "interior": QC_ROOM}, {"id": "hester_flat", "interior": FLAT_ROOM}])
    # The library's shelves are the archive now; the grocery's book shelf is groceries.
    d = load("shops")
    for r in d["rows"]:
        if r["id"] == "grocery":
            r["sells"] = [it for it in r["sells"] if not str(it["item"]).startswith("book_")]
            r["_hb"] = TAG
    save("shops", d)
    upsert("shops", [{"id": "quill_cobweb", "sells": [], "hester": True, "note": "Hester and Books spec: the stock is worked out each week (scripts/town/bookshop.gd); buys back finished books."}])
    tx["books_title"] = "The archive's shelves"
    upsert("gazette", [{"id": "gz_hb_rename", "kind": "special", "text": H.GAZETTE}])
    # Her two favors, like everyone's; her kindnesses on the porch.
    upsert("town_favors", [
        {"id": "hester_candles", "type": "townsfolk", "giver": "townsfolk", "from": "hester", "offer": "board", "appears": "met:hester", "name": "fv_hester_candles",
         "note": "fvnote_hester_candles", "size": "small", "season": "until_done", "kind": "errand",
         "steps": [{"kind": "give_to", "label": "fvs_hester_candles_0", "person": "hester", "item": "pine_resin_candle", "n": 3}],
         "rewards": [{"kind": "friendship", "person": "hester", "n": 120}, {"kind": "money", "n": 30}]},
        {"id": "hester_delivery", "type": "townsfolk", "giver": "townsfolk", "from": "hester", "offer": "ask", "appears": "met:hester and hearts:hester:1",
         "name": "fv_hester_delivery", "note": "fvnote_hester_delivery", "size": "small", "season": "until_done", "kind": "company",
         "steps": [{"kind": "spend", "label": "fvs_help_hester", "person": "hester"}],
         "rewards": [{"kind": "friendship", "person": "hester", "n": 200}, {"kind": "money", "n": 20}]},
    ])
    upsert("people_kindness", [
        {"id": "hester_1", "person": "hester", "kind": "porch", "note": "For reading by. Not one candle. Several. H.", "spoiler": True, "item": "pine_resin_candle", "count": 2},
        {"id": "hester_2", "person": "hester", "kind": "passing", "note": "Hester has set a book aside for you behind the counter, wrapped in brown paper and black string.", "spoiler": True},
        {"id": "hester_invite", "person": "hester", "kind": "invite", "invite": "stars", "spoiler": True},
    ])
    upsert("town_details", [
        {"id": "room_hb_margin_window", "sprite": "margin_sit", "room": "quill_cobweb", "pos": [1.5, 6.2], "when": "dry"},
        {"id": "room_hb_margin_chair", "sprite": "margin_sleep", "room": "quill_cobweb", "pos": [10.6, 6.3], "when": "weather:rain storm snow fog"},
        {"id": "room_hb_flat_candle", "sprite": "det_candle_in_window", "room": "hester_flat", "pos": [3.0, 3.0], "when": "always"},
        {"id": "hb_chalk", "sprite": "det_chalkboard_purple", "place": "percolator", "offset": [1.6, 0.3], "when": "odd:hq_chalk"},
    ])
    tx.update(TEXT_S1)
    text(tx)
    # Hester's mailbox gifts once dating, and her tuning.
    t = json.load(open(TUNING, encoding="utf-8"))
    t["romance"]["gifts"]["hester"] = ["pine_resin_candle", "pressed_flower_card", "rose_hip_tea"]
    if "agnes:hester" not in t["talk"]["close_pairs"]:
        t["talk"]["close_pairs"].append("agnes:hester")
    t["hester"] = {
        "note": "Hester and Books spec, Data and tuning (scripts/town/bookshop.gd and archive.gd).",
        "shelf_books": 8, "stock_day": "mon", "spooky_per_week": 3,
        "prices": {"novel": B.NOVEL, "short": 12, "pennywhistle": B.PENNY},
        "pick_markup": 0.25, "buy_back_share": 0.25,
        "book_chat_points": 30, "loan_chance": 0.25, "chats_before_club": 3,
        "research_at_once": 1, "research_ready_minute": 360,
        "reading_room_energy": 3, "reading_room_minutes": 10,
        "hint_days": [2, 7], "hints_per_week": 1, "mischief_chance": 0.12,
        "taste_finished_weight": 1.0, "taste_intro_weight": 2.0,
        "returned_points": 10, "unread_points": 30,
    }
    with open(TUNING, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(t, indent=2, ensure_ascii=False) + "\n")


# --- stage 2: who else read it ------------------------------------------------------------------

def stage_2():
    d = load("ranger_books")
    by = {r["id"]: r for r in d["rows"]}
    readers = {}
    for bid, rs in B.OLD.items():
        r = by[bid]
        r.update({"price": price_of(r["genre"]), "sold_at_hester": True, "_hb": TAG})
        readers[bid] = rs
    for bid, (who, pointer, give) in B.SKILL_KEEPERS.items():
        r = by[bid]
        r.update({"sold_at_hester": False, "keeper": who, "_hb": TAG})
    for b in B.NEW:
        row = {"id": b["id"], "title": b["title"], "genre": b["genre"], "chapters": b["chapters"], "reflection": b["reflection"],
               "item": "book_" + b["id"], "price": price_of(b["genre"], b.get("volume", 0)), "sold_at_hester": True}
        if b.get("children"):
            row["for_children"] = True
        if b.get("volume"):
            row.update({"series": "pennywhistle", "volume": b["volume"], "season": b["season"]})
        if b["id"] in by:
            by[b["id"]].clear()
            by[b["id"]].update(row, _hb=TAG)
        else:
            d["rows"].append(dict(row, _hb=TAG))
        readers[b["id"]] = b["readers"]
    d["note"] = d["note"].split(" Hester and Books")[0] + " Hester and Books spec (0.10.19): price, sold_at_hester (skill books never are: keeper gives them), for_children (Pip reads only these), series/volume/season (Pennywhistle). Written by tools/gen_7b.py and tools/gen_hester.py."
    save("ranger_books", d)
    # Items for the new books.
    items, tx = [], {}
    for b in B.NEW:
        icon = "item_book_pennywhistle_%d" % b["volume"] if b.get("volume") else GENRE_ICON.get(b["genre"], "item_book_" + b["genre"])
        items.append({"id": "book_" + b["id"], "name": "item_book_" + b["id"], "kind": "book", "stack": 1, "icon": icon, "sell": 0})
        tx["item_book_" + b["id"]] = b["title"]
        tx["item_desc_book_" + b["id"]] = "A %s from Quill & Cobweb, read a chapter at a sitting (T). Someone in town has read it too." % GENRE_NAMES[b["genre"]]
    for iid, (name, desc, kind, icon) in S.ITEMS.items():
        items.append({"id": iid, "name": "item_" + iid, "kind": kind, "stack": 1, "icon": icon})
        tx["item_" + iid] = name
        tx["item_desc_" + iid] = desc
    upsert("items", items)
    # Readers.
    rows = []
    for bid, rs in readers.items():
        for k, (who, feel, gossip, reply, ex) in enumerate(rs):
            r = {"id": "br_%s_%s" % (bid, who), "book": bid, "person": who, "feeling": feel, "gossip": gossip, "reply": reply}
            if ex:
                r["exchange"] = [{"label": a, "answer": b} for a, b in ex]
            rows.append(r)
    upsert("book_readers", rows, "Hester and Books spec: who in town has read each book, how they felt (loved, hated, cried, argues, twice, unfinished), Hester's gossip naming them, their reply when told about it, and a two-reply exchange for those who hated it or argue. Pip reads only children's books. Drafts by the lab (tools/gen_hester_books.py).")
    # Book topics and stories, one per book.
    topics, stories = [], []
    for bid in readers:
        topics.append({"id": "bk_" + bid, "kind": "book", "name": "topic_bk_" + bid, "cond": "book_done:" + bid, "book": bid})
        tx["topic_bk_" + bid] = "the book %s" % (by[bid]["title"] if bid in by else next(b["title"] for b in B.NEW if b["id"] == bid))
        stories.append({"id": "st_bk_" + bid, "name": "story_bk_" + bid, "cond": "book_done:" + bid, "cares": [r[0] for r in readers[bid]], "reacts": {}, "gives": {}, "topic": "", "book": bid, "public": False})
        tx["story_bk_" + bid] = "finishing %s" % (by[bid]["title"] if bid in by else next(b["title"] for b in B.NEW if b["id"] == bid))
    upsert("topics", topics)
    upsert("stories", stories)
    upsert("hester_stock_rules", [
        {"id": "weights", "genres": {"mystery": 1.0, "ghost_story": 1.0, "romance": 1.0, "adventure": 1.0, "poetry": 1.0, "folk_tales": 1.0,
                                     "nature": 1.0, "local_history": 1.0, "cookbook": 1.0, "how_to": 1.0, "childrens": 1.0},
         "spooky": ["mystery", "ghost_story"]},
        {"id": "pennywhistle", "volumes": {str(b["volume"]): {"book": b["id"], "season": b["season"]} for b in B.NEW if b.get("volume")}},
        {"id": "intro_taste", "answers": {"mysteries": "mystery", "spooky": "ghost_story", "lie_there": "poetry"}},
    ], "Hester and Books spec: the weekly eight (genre weights, the spooky genres, about three a week), when each Pennywhistle volume arrives (its season, year one; held for the ranger), and the genre her introduction answer seeds.")
    # Book chats spread like any news; Bev gets the ending wrong.
    upsert("grapevine", [{"id": "book_chat", "lines": {
        "any": "\"I hear you and {who} have been talking books. {book}, was it? I'll have to read it.\"",
        "bev": "\"Don't tell anyone, but I heard you told {who} the ending of {book}. It was the butler. It's always the butler.\"",
        "hester": "\"{who} tells me you two had a proper talk about {book}. I'm thrilled. I'm jealous. Mostly thrilled.\"",
        "wren": "\"You and {who}, talking {book} on Main Street. I saw. I see everything from that window, love.\""}}])
    for g, line in H.PICK_LINES.items():
        tx["hb_pick_" + g] = line
    for f, line in H.AFTER_CHAT.items():
        tx["hb_after_" + f] = "\"%s\"" % line
    for bid, (who, pointer, give) in B.SKILL_KEEPERS.items():
        tx["hb_pointer_" + bid] = pointer
        tx["hb_give_" + bid] = give
    text(tx)


# --- stage 3: research ------------------------------------------------------------------------------

def stage_3():
    tx = dict(R.TEXT)
    topics = []
    for tid, name in R.NEW_TOPIC_NAMES.items():
        topics.append({"id": tid, "kind": "research", "name": "topic_" + tid, "cond": "given"})
        tx["topic_" + tid] = name
    upsert("topics", topics)
    upsert("research_topics", [{"id": t, "unlock": u, "folder": f} for t, u, f in R.TOPICS],
           "Hester and Books spec: what Agnes can look into. unlock: always, topic:<notebook topic>, site:<site open>, mapped:<landmark mapped>; folder: the folder it gives, or \"\" (\"The archive is silent on that, for now\").")
    rows = []
    for fid, title, photo, paras, note, adds in R.FOLDERS:
        rows.append({"id": fid, "title": title, "photo": "photo_" + photo, "text": paras, "note": note, "adds": adds})
    upsert("research_folders", rows, "Hester and Books spec: Agnes's folders. adds: history, piece:<mystery piece> or pointer:<landmark> (words only, never a map marker). Drafts by the lab (tools/gen_hester_research.py).")
    maps = []
    for mid, title, desc, labels in R.MAPS:
        maps.append({"id": mid, "title": title, "desc": desc, "sprite": "int_map_" + mid, "big": "map_big_" + mid,
                     "labels": [{"text": t, "at": lm, "offset": off} for t, lm, off in labels]})
    upsert("old_maps", maps, "Hester and Books spec: the framed maps at the Historical Society, studied once at the map drawers. Each label is an old name drawn near a landmark (+ offset in tiles), shown only where the ranger's map is already revealed.")
    text(tx)
    # The pieces research hands the town's mysteries (none is a key piece).
    upsert("spoiler_talk", [{"id": pid, "kind": "piece", "mystery": m, "key": False, "source": {"kind": "research", "folder": fid}, "note": note}
                            for pid, m, fid, note in R.PIECES])


# --- stage 4: Hester's heart (spoilers) -------------------------------------------------------------

def stage_4():
    rows, tx, answers = [], {}, []
    for o in S.ODDITIES:
        r = {"id": o["id"], "kind": "oddity", "text": o["text"], "where": o["where"], "topic": o["topic"], "hint": o["hint"]}
        for k in ("chance", "weather", "from", "to", "weekday", "needs", "once"):
            if k in o:
                r[k] = o[k]
        rows.append(r)
        if o["topic"] != "odd_hat":
            tx["topic_" + o["topic"]] = o["name"]
        if o.get("answer"):
            answers.append({"id": "hb_ta_hester_%s" % o["topic"], "person": "hester", "topic": o["topic"], "text": "\"%s\"" % o["answer"], "rumor": False})
        if o.get("lyle"):
            answers.append({"id": "hb_ta_lyle_%s" % o["id"], "person": "lyle", "topic": o["topic"], "text": "\"%s\"" % o["lyle"], "rumor": False})
    rows.append({"id": "side_hester", "kind": "side", "person": "hester", "hint": S.SIDE["hint"], "reveal": S.SIDE["reveal"]})
    for hid, line, how, effect in S.HINTS:
        rows.append({"id": "hint_" + hid, "kind": "hester_hint", "line": line, "how": how, "effect": effect})
    upsert("spoiler_talk", rows)
    upsert("topics", [{"id": o["topic"], "kind": "odd", "name": "topic_" + o["topic"], "cond": "given"} for o in S.ODDITIES if o["topic"] != "odd_hat"])
    upsert("topic_answers", answers)
    beats = []
    for b in S.BEATS:
        r = dict(b)
        r["person"] = "hester"
        beats.append(r)
    upsert("spoiler_heart_events", beats)
    for k, v in S.HINT_TEXT.items():
        tx["hq_hint_" + k] = v
    tx.update(S.TEXT)
    upsert("spoiler_text", [{"id": k, "text": v} for k, v in tx.items() if k.startswith(("hq_",))])
    text({k: v for k, v in tx.items() if not k.startswith("hq_")})


def main():
    if "--no-chain" not in sys.argv:
        subprocess.run([sys.executable, "-I", os.path.join(HERE, "gen_talk.py")], check=True)
    stage_1()
    stage_2()
    stage_3()
    stage_4()
    print("Hester and Books content written")


if __name__ == "__main__":
    main()
