"""0.10.39+, Mark's Town Talk Spec (docs/Town Talk Spec.md). Runs
tools/gen_talk_spec.py first (unless --no-chain), then:

- tuning: the talk.simple switch is gone (no switches); talk.favor_hearts
  (no "!" before 1 heart); the wave's note says what it does now;
- the words the spec sets exactly: the tip and the How to talk page;
- the row's and the gift list's new labels, the "on my way" balloon.

Rows it adds carry "_tt". Running it again gives the same files.

Run: python -I tools/gen_town_talk.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.39"

TEXT = {
    # Teaching talk: exactly as the spec words them.
    "tt_tip": "! means someone would like to ask you a favor. Press F to wave, and they'll wait for you.",
    "tt_howto_1": "Press X to talk. People tell you the most important thing first.",
    "tt_howto_2": "A ! over someone means they'd like to ask you a favor.",
    "tt_howto_3": "Press F to wave from a distance. They'll stop and wait for you.",
    "tt_howto_4": "The highlighted choice is always safe to press.",
    "tt_howto_5": "To give a gift, talk to someone and choose Give…",
    "tt_howto_6": "Everyone has one real chat a day. Come back tomorrow for more.",
    # The row and giving.
    "tt_reading": "A reading",
    "tt_errand_agnes": "Here's the returned book",
    "tt_errand_friend": "A book for you, {name}",
    "tt_never_mind": "Never mind",
    "tt_give_title": "Give {name}…",
    # The wave: someone due at work keeps walking.
    "tt_on_my_way": "Opening up at {place}, come by!",
    # The grocery's own clerk again (stage 3): not a townsperson.
    "grocer_name": "Mrs. Ferreira",
    "grocer_greet": "Mrs. Ferreira looks up from the till. \"Flour to fiddleheads, ranger. Well, not fiddleheads.\"",
    # Closing time (stage 3).
    "tt_closing_where": "We're closed now. Find me at {place} {when}.",
    "tt_when_today": "later today, from {time}",
    "tt_when_tomorrow": "tomorrow from {time}",
    "tt_when_day": "on {day} from {time}",
    # Dot meets the ranger properly only at her own counter.
    "tt_dot_at_counter": "Oh, you're the new ranger! Come and find me at the post office counter, and I'll do this properly.",
    # Company favors (stage 4): the appointment.
    "tt_meet_when": "{place}, {day} at {time}",
    "tt_meet_card": "When: {when}.",
    "tt_meet_gate": "the park gate",
    "tt_where_casa_luna": "Casa Luna's kitchen",
    "tt_where_footbridge": "the creek footbridge",
    "tt_where_caravan": "Esme's caravan steps",
    "tt_where_quill": "Quill & Cobweb",
    "tt_meet_moved": "Note from {name}: the weather's turned. Same time {day}?",
    "tt_meet_again": "We missed each other! How about {when}?",
}

# Stage 3: the grocery's first clerk, back from 0.9.6 (her art is the old
# npc_dot and portrait_dot_* pictures, kept as npc_grocer and
# portrait_grocer_*). Her day is the grocery's hours as they stand.
GROCER_DAY = [[0, "grocery", "home"], [450, "grocery", "prep"], [480, "grocery", "work"], [1080, "grocery", "home"]]
GROCER_MON = [[0, "grocery", "home"]]
# Dot keeps only the post office (Lyle's hours, with him); Sunday off.
DOT_DAY = [[0, "grocery", "home"], [510, "town_hall", "prep"], [540, "town_hall", "work"], [960, "main_street", "out"], [1020, "square_bench", "out"], [1140, "grocery", "home"]]
DOT_SUN = [[0, "grocery", "home"], [600, "square_green", "out"], [780, "casa_luna", "out"], [900, "creek_path", "out"], [1080, "grocery", "home"]]
# Her own words, as they were before 0.10.11 (dot_02 to dot_fest_bigfoot);
# her introduction line is left out, as she has no introduction.
GROCER_LINES = [
 [
  "Morning! Eggs came in fresh. Gus bought six. Gus never buys six. Something's going on with Gus.",
  {
   "time": "morning"
  }
 ],
 [
  "I know everyone's shopping list in this town. Not on purpose. People just say them out loud.",
  {}
 ],
 [
  "Seeds are in! Radishes if you're impatient, rhubarb if you're a saint.",
  {
   "season": "spring"
  }
 ],
 [
  "Summer means tomatoes. Summer also means Lyle asking if the tomatoes are local. They're local, Lyle.",
  {
   "season": "summer"
  }
 ],
 [
  "Pumpkin season. I sell the seeds and then I buy the pumpkins back. It's a beautiful little circle.",
  {
   "season": "autumn"
  }
 ],
 [
  "Winter's for oatmeal. Honey on top. Don't let anyone tell you otherwise.",
  {
   "season": "winter"
  }
 ],
 [
  "Rain's good for business. Everyone suddenly remembers they're out of milk.",
  {
   "weather": "rain"
  }
 ],
 [
  "Pancakes for supper. Nobody can stop you. You're a grown ranger.",
  {
   "time": "evening"
  }
 ],
 [
  "I put a bit of extra honey by for you. Don't tell Wren, she'll want it for her tea.",
  {}
 ],
 [
  "My mother ran this shop, and her mother before. I'm the first one who likes the customers.",
  {}
 ],
 [
  "Bannock! Flour, butter, a hot pan. My grandad lived on it in the woods for a whole summer. Or so he said.",
  {}
 ],
 [
  "The milk truck's late again. I could set my watch by it if my watch were also late.",
  {}
 ],
 [
  "If you see Lyle, tell him the cheese is local. He'll ask. He always asks.",
  {}
 ],
 [
  "Oats are the most honest food. They don't pretend to be anything. Respect the oat.",
  {}
 ],
 [
  "Esme came in for eggs and told me I'd meet a tall stranger. Then Gus walked in. So.",
  {}
 ],
 [
  "Pip asked me if carrots can see in the dark. I said ask a carrot.",
  {}
 ],
 [
  "Shelves are full, till's balanced, floor's swept. Now I'm bored. Tell me something.",
  {
   "at_work": True
  }
 ],
 [
  "Sugar's on special. Not because I'm generous. Because the sack's split.",
  {}
 ],
 [
  "Marge buys one lemon every Friday. Just one. Fifteen years. I've never asked.",
  {}
 ],
 [
  "I brought candles for everyone and forgot matches. Sell me a match, ranger.",
  {
   "festival": "lantern_night"
  }
 ],
 [
  "Midsummer! I made forty pies. I'll be eating thirty of them.",
  {
   "festival": "midsummer"
  }
 ],
 [
  "I'm a pumpkin. Well, I'm wearing orange. It's close enough, it's Samhain.",
  {
   "festival": "samhain"
  }
 ],
 [
  "Big Foot Supper's the best night of the year for the grocery. Everyone's out of potatoes.",
  {
   "festival": "big_foot_supper"
  }
 ]
]


# Stage 4: where and when each company favor meets. Park trips meet at the
# gate in the morning and walk to the forest edge (Pip: before dusk, no
# further than the edge).
MEET = {
    "rosa_sunday_supper": {"place": "casa_luna", "at": 1260, "day": "sun", "where": "tt_where_casa_luna"},
    "teo_first_listener": {"place": "creek_bridge", "at": 1260, "where": "tt_where_footbridge"},
    "esme_cards": {"place": "caravan", "at": 1140, "where": "tt_where_caravan"},
    "hester_delivery": {"place": "quill_cobweb", "at": 1140, "where": "tt_where_quill"},
    "marge_old_route": {"place": "", "at": 540, "site": "forest_edge"},
    "pip_ranger_test": {"place": "", "at": 540, "site": "forest_edge"},
    "sol_edge": {"place": "", "at": 540, "site": "forest_edge"},
}

DAYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_talk_spec.py")])
    tp = os.path.join(ROOT, "data", "tuning", "tuning.json")
    with open(tp, encoding="utf-8") as f:
        raw = f.read()
    tn = json.loads(raw)
    talk = tn["talk"]
    talk.pop("simple", None)
    talk["favor_hearts"] = 1
    note = talk["_note"]
    cut = note.find(" simple: Simple Talk")
    if cut >= 0:
        note = note[:cut]
    if " favor_hearts:" not in note:
        note += " favor_hearts: no \"!\" (favor ask) before this many hearts (Town Talk Spec)."
    talk["_note"] = note
    meet = tn["meet"]
    meet.pop("wave_points", None)
    meet["_note"] = ("Town Talk Spec (scripts/town/meeting.gd). wave_reach_tiles: how far a wave carries (about half a screen). "
                     "wave_wait_minutes: how long someone waved to waits where they are; someone due at work within it waves back and keeps walking. "
                     "A wave gives no friendship. close_friend_hearts: close friends use the ranger's first name. intro_points: friendship for an introduction. "
                     "come_reach_tiles, busy_seconds, busy_free_slots and arrival_quiet_seconds are no longer read (nobody walks over).")
    indent = 1 if raw.startswith("{\n \"") else 2
    with open(tp, "w", encoding="utf-8", newline="\n") as f:
        json.dump(tn, f, indent=indent, ensure_ascii=False)
        f.write("\n")

    text = load("text")
    have = {r["id"]: r for r in text["rows"]}
    for k, v in TEXT.items():
        if k in have:
            have[k]["text"] = v
            have[k]["_tt"] = TAG
        else:
            text["rows"].append({"id": k, "text": v, "_tt": TAG})
    # Stage 4: the company favors name their own time and place.
    favs = load("town_favors")
    for r in favs["rows"]:
        if r["id"] in MEET:
            r["meet"] = MEET[r["id"]]
    save("town_favors", favs)

    # Stage 3: the grocery's clerk, and Dot at the post office only.
    places = load("places")
    for r in places["rows"]:
        if r["id"] == "grocery":
            r["keepers"] = ["grocer"]
            r["residents"] = ["dot", "grocer"]
            r["_tt"] = TAG
        if r["id"] == "town_hall":
            r["staff"] = ["dot"]
    save("places", places)
    tpl = load("town_places")
    for r in tpl["rows"]:
        if r["id"] == "grocery":
            r["keeper"] = "grocer"
            r["_tt"] = TAG
    save("town_places", tpl)
    rt = load("routines")
    rows = [r for r in rt["rows"] if r["id"] != "grocer"]
    for r in rows:
        if r["id"] == "dot":
            r["days"] = {d: [list(e) for e in (DOT_SUN if d == "sun" else DOT_DAY)] for d in DAYS}
            r.pop("rain", None)
            r["_tt"] = TAG
    rows.append({"id": "grocer", "_tt": TAG, "days": {d: [list(e) for e in (GROCER_MON if d == "mon" else GROCER_DAY)] for d in DAYS}})
    rt["rows"] = rows
    save("routines", rt)
    folk = load("townsfolk")
    for r in folk["rows"]:
        if r["id"] == "dot":
            r["role"] = "Postmistress"
            r["_tt"] = TAG
    save("townsfolk", folk)

    # Simple Talk's words are retired with it.
    text["rows"] = [r for r in text["rows"] if "_st" not in r and not r["id"].startswith("grocer_line_")]
    for i, (t, cond) in enumerate(GROCER_LINES):
        text["rows"].append(dict({"id": "grocer_line_%d" % i, "text": t, "_tt": TAG}, **cond))
    save("text", text)


if __name__ == "__main__":
    main()
