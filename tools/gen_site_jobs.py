"""Site Jobs Rework (docs/Site Jobs Rework Spec.md), 0.11.3. The one gen
script for site jobs (tracker fixes for them go here too). Runs
tools/gen_hollowpine.py first (unless --no-chain), then:

- shortens every site job: no pack step, no separate find step (mapping
  finds it), no open step (a site opens by itself once all its work is done);
- gives each of Hollowpine's four sites a piece for the railcar;
- reworks Hollowpine Halt's job: it comes on finding the Halt, and builds
  the railcar from the four pieces;
- the kiln's iron is one set, wanted by the bridge and the railcar both: a
  second burn at the kiln makes the other;
- items and text.
- M0 fix 6 (0.11.7): every mystery piece reachable under Town Talk (see
  m0_mysteries at the bottom); M0 blocker B (0.11.8): the catalog's locked
  lines (m0_text).

Rows it writes carry "_sj"; rows of other scripts it changes carry
"_sj_edit". Running it again gives the same files.

Run: python -I tools/gen_site_jobs.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "_sj"
EDIT = "_sj_edit"
BUILD = "0.11.3"
AREA = "hollowpine_woods"

# Each Hollowpine site's piece for the railcar (the kiln's is its iron).
PIECES = {
    "open_cedar_knob": "cedar_decking",
    "open_sap_camp": "pump_lever",
    "open_star_tarn": "lamp_glass",
}
RAILCAR_NEEDS = {"bridge_irons": 1, "cedar_decking": 1, "pump_lever": 1, "lamp_glass": 1}

ITEMS = [
    {"id": "cedar_decking", "name": "Cedar decking", "desc": "Straight cedar boards from Cedar Knob's storeroom, cut for a railcar's deck long ago and never used."},
    {"id": "pump_lever", "name": "Pump lever", "desc": "A railcar's iron pump lever. The sugarers borrowed it to work their sap pump and never gave it back."},
    {"id": "lamp_glass", "name": "Lamp glass", "desc": "A thick round lens from the Star Tarn's shallows. In the dark it holds a little starlight."},
]

TEXT = {
    "js_railcar_hollowpine_halt": "Build the railcar in the freight shed: kiln iron, cedar decking, a pump lever and lamp glass",
    "fb_verb_halt_railcar": "build the railcar",
    "fb_done_halt_railcar": "The wheels turn, the lever pumps, and the lamp glows faintly. The railcar is ready to ride the line east.",
    "jn_kiln_burn": "A Second Burn",
    "jnote_kiln_burn": "The kiln's first iron is spoken for. Load it with firewood and seal it, and in two days it'll give another set: enough for the bridge or the railcar, whichever still needs it.",
    "js_kiln_burn_load": "Load the kiln with 6 firewood and seal it (X at the kiln)",
    "js_kiln_burn_open": "Two days later, open the kiln and take the iron (X at the kiln)",
    "fb_verb_kiln_burn_load": "load and seal the kiln",
    "fb_done_kiln_burn_load": "The kiln is sealed and smoking. Come back in two days.",
    "fb_verb_kiln_burn_open": "open the kiln",
    "fb_done_kiln_burn_open": "The kiln has cooled. Inside, a fresh set of iron straps and bolts.",
    "sj_piece_got": "A piece for the railcar: {item}. The Halt's job shows what's still missing.",
    "sj_site_opened": "{name} is open!",
    "fb_railcar_in": "You step onto the railcar and take the lever.",
    "fb_railcar_out": "You step down from the railcar.",
    "fb_railcar_rails": "The railcar only runs on the rails.",
    "sj_railcar_bed": "The railcar's flatbed",
    "ui_catalog_dest": "Deliver to: {place}  (change)",
    "ui_catalog_dest_title": "Where should the order go?",
    "ui_catalog_ordered_to": "{name}, to {place}",
    "msg_crate_arrived": "A supply crate is waiting at {place}.",
    "msg_crate_contents": "The supply crate holds {items}. Repairs nearby take from it.",
    "msg_crate_empty": "The supply crate is empty.",
    "sj_crate_title": "Supply crate at {place}",
    "msg_crate_took": "You take {items} from the crate.",
    "msg_crew_nudge": "A note from the Chief: \"That's a lot of litter you've picked up these last few days. You can't be everywhere. Hire a trail crew from the staff board in the station: they'll keep the trails tidy, and they'll do a repair for you where a supply crate has what it needs.\"",
    "msg_crew_repaired": "The trail crew did a repair at {place}.",
}

# Lines of other scripts this one rewrites.
REWRITE = {
    "item_bridge_irons": "Kiln iron",
    "item_desc_bridge_irons": "Iron straps and bolts from the charcoal kiln. The Old Bridge needs a set, and so does the railcar.",
    "jnote_open_hollowpine_halt": "The old railway halt. Mend its roof and platform, light the stove, and build the railcar in the freight shed from four pieces: iron from the kiln, decking from Cedar Knob, the pump lever from the Sap Camp and lamp glass from the Star Tarn. The key to the Rail Gate hangs behind the ticket window. Then ride the line east.",
    "staff_trail_crew_does": "Picks up litter along the trails, fills in badger diggings, clears one storm-fallen trunk a day, and does one repair a day where a supply crate holds what it needs.",
}


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def strip(d):
    d["rows"] = [r for r in d["rows"] if TAG not in r]
    return d


def tagged(r):
    r = dict(r)
    r[TAG] = BUILD
    return r


def is_site_job(r):
    return any(s.get("site") and s["kind"] in ("find", "map", "sign", "open", "settle") for s in r.get("steps", []))


def shorten(r):
    """The shorter site job: no pack, no find beside a map of the same site, no open."""
    mapped = {s.get("site") for s in r["steps"] if s["kind"] == "map"}
    out = []
    for s in r["steps"]:
        if s["kind"] in ("pack", "open"):
            continue
        if s["kind"] == "find" and s.get("site") and s["site"] in mapped:
            continue
        out.append(s)
    if out != r["steps"]:
        r["steps"] = out
        r[EDIT] = BUILD
    return r


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_hollowpine.py")])
    texts = dict(TEXT)

    def text(i, t):
        texts[i] = t
        return i

    jobs = strip(load("jobs"))
    spots = strip(load("job_spots"))
    items = strip(load("items"))

    n_short = 0
    for r in jobs["rows"]:
        if is_site_job(r):
            before = len(r["steps"])
            shorten(r)
            n_short += before != len(r["steps"])
        if r["id"] in PIECES:
            it = PIECES[r["id"]]
            if not any(w.get("kind") == "things" and it in w.get("items", {}) for w in r["rewards"]):
                r["rewards"].insert(0, {"kind": "things", "items": {it: 1}})
            r[EDIT] = BUILD
        if r["id"] == "open_hollowpine_halt":
            # #170: the Halt's job comes as soon as the Halt is found; the
            # railcar step waits for the four pieces, and shows how many.
            r["appears"] = "start_done and site_found:hollowpine_halt"
            steps = [s for s in r["steps"] if s.get("spot") != "halt_railcar"]
            at = next(i for i, s in enumerate(steps) if s.get("spot") == "halt_key")
            steps.insert(at, {"kind": "repair", "label": "js_railcar_hollowpine_halt", "spot": "halt_railcar"})
            r["steps"] = steps
            if not any(w.get("kind") == "unlock" and w.get("what") == "railcar" for w in r["rewards"]):
                r["rewards"].insert(0, {"kind": "unlock", "what": "railcar"})
            r[EDIT] = BUILD

    # The railcar, in pieces by the Halt's freight shed, on the rails.
    spots["rows"].append(tagged({"id": "halt_railcar", "where": "outdoor", "pos": "point:railcar:0", "size": [2, 1], "sprite": "obj_railcar_frame", "sprite_done": "",
                                 "action": "hammer", "needs": dict(RAILCAR_NEEDS), "count_needs": True,
                                 "verb": "fb_verb_halt_railcar", "done_text": "fb_done_halt_railcar", "minutes": 120}))
    # The second burn: the kiln's ash pit (done and gone by then) is its mouth.
    spots["rows"].append(tagged({"id": "kiln_burn_load", "where": "outdoor", "pos": [194, 1152], "size": [1, 1], "sprite": "obj_firepit", "sprite_done": "",
                                 "action": "x", "needs": {"firewood": 6}, "verb": "fb_verb_kiln_burn_load", "done_text": "fb_done_kiln_burn_load", "minutes": 30}))
    spots["rows"].append(tagged({"id": "kiln_burn_open", "where": "outdoor", "pos": [194, 1152], "size": [1, 1], "sprite": "obj_firepit", "sprite_done": "",
                                 "action": "x", "needs": {}, "gives": {"bridge_irons": 1}, "shows": "days_since:kiln_burn_load,2",
                                 "verb": "fb_verb_kiln_burn_open", "done_text": "fb_done_kiln_burn_open", "minutes": 15}))
    jobs["rows"].append(tagged({"id": "kiln_burn", "type": "exploring", "giver": "last_ranger", "name": "jn_kiln_burn", "note": "jnote_kiln_burn", "size": "small",
                                "appears": "job_done:open_charcoal_kiln and job_done:mend_bridge and not:spot_done:halt_railcar"
                                           " or job_done:open_charcoal_kiln and spot_done:halt_railcar and not:job_done:mend_bridge",
                                "steps": [{"kind": "repair", "label": "js_kiln_burn_load", "spot": "kiln_burn_load"},
                                          {"kind": "repair", "label": "js_kiln_burn_open", "spot": "kiln_burn_open"}],
                                "rewards": [{"kind": "xp", "skill": "woodcraft", "n": 40}],
                                "season": "until_done", "area": AREA}))

    for it in ITEMS:
        text("item_" + it["id"], it["name"])
        text("item_desc_" + it["id"], it["desc"])
        items["rows"].append(tagged({"id": it["id"], "name": "item_" + it["id"], "kind": "material", "stack": 1, "icon": "item_" + it["id"]}))

    # Mark's three gravel looks (Art Request 45), mixed like the railbed's.
    av = strip(load("art_variety"))
    av["rows"].append(tagged({"id": "ground_gravel", "pictures": ["ground_gravel", "ground_gravel_alt_1", "ground_gravel_alt_2"], "weights": [10, 4, 4]}))
    save("art_variety", av)

    t = load("text")
    t["rows"] = [r for r in t["rows"] if TAG not in r]
    have = {r["id"]: r for r in t["rows"]}
    for k, v in REWRITE.items():
        if k in have:
            have[k]["text"] = v
            have[k][EDIT] = BUILD
        else:
            t["rows"].append(tagged({"id": k, "text": v}))
    for k, v in texts.items():
        if k in have:
            sys.exit("gen_site_jobs: text %s is already in the game" % k)
        t["rows"].append(tagged({"id": k, "text": v}))
    for name, d in (("jobs", jobs), ("job_spots", spots), ("items", items), ("text", t)):
        save(name, d)
    print("site jobs: %d jobs shortened, %d text lines" % (n_short, len(texts) + len(REWRITE)))


# --- M0 fix 6 (0.11.7): every mystery piece reachable under Town Talk ---------------
# Ask… is off under Town Talk, so pieces that only came from asking move to a
# working source (Mark, M0 step 4): the second mystery begins when an odd
# thing is seen, and pieces once asked for are said as someone's "!" opening
# line once their mystery has begun (with a few hearts where they came from a
# deeper talk, and Gus's a few days after he is asked). Spoiler rows.
M0_EDIT = "_m0_edit"
M0_BUILD = "0.11.7"
M0_START_ODD = {"start_odd_clock": "clock"}
M0_OPENERS = {
    "piece_a6": ({"kind": "opener", "person": "gus", "topic": "weathervane", "after_talk": True}, None),
    "piece_b1": ({"kind": "opener", "person": "agnes"},
                 "\"That town clock of ours. Four minutes ahead since the winter of 1931, Ranger. The night of the first Long Night bonfire. I looked it up.\""),
    "piece_b2": ({"kind": "opener", "person": "gus", "topic": "odd_clock", "after_talk": True}, None),
    "piece_b3": ({"kind": "opener", "person": "dot", "hearts": 3},
                 "\"Funny thing. Letters posted on the Long Night always come out postmarked four minutes before they went in the box. Every year.\""),
    "piece_b4": ({"kind": "opener", "person": "esme"},
                 "\"The clock isn't fast, dear. Everything else is slow.\""),
    "piece_b6": ({"kind": "opener", "person": "lyle", "hearts": 6},
                 "\"My grandmother called the Long Night 'when the town catches up with itself'. I never did ask her what she meant.\""),
    "piece_c5": ({"kind": "opener", "person": "pip"},
                 "\"That letter? A cryptid wrote it. Cryptids have excellent handwriting. Everybody knows that.\""),
}


def m0_mysteries():
    d = load("spoiler_talk")
    have = {r["id"]: r for r in d["rows"]}
    for sid, odd in M0_START_ODD.items():
        have[sid]["odd"] = odd
        have[sid][M0_EDIT] = M0_BUILD
    for pid, (src, said) in M0_OPENERS.items():
        r = have[pid]
        r["source"] = src
        if said is not None:
            r["said"] = said
        r[M0_EDIT] = M0_BUILD
    save("spoiler_talk", d)
    print("M0 fix 6: %d pieces said as opening lines, %d mystery begun by an odd thing" % (len(M0_OPENERS), len(M0_START_ODD)))


# M0, 0.11.8 (Mark's blocker B, 17 Dec): First Days retired Get the Station
# Shipshape; the catalog opens when the storm mess is cleared, so its locked
# lines name that job, not the retired one.
M0_TEXT_BUILD = "0.11.8"
M0_TEXT = {
    "jt_catalog_locked": "The catalog's in a drawer under the storm mess. Clear the Storm Mess first.",
    "jt_lock_catalog": "the storm mess is cleared",
}


# Mark, 17 Dec: the catalog sheet can send an order to a found site's crate
# (the choice was in the game since 0.11.3, but no sheet ever showed it).
M0_SEND_BUILD = "0.11.9"
M0_SEND_TEXT = {
    "cat_send_to": "Send to {place}",
    "cat_key_send": "send to",
    "cat_site_fee": "+{n} to carry it out",
}


def m0_text():
    d = load("text")
    have = {r["id"]: r for r in d["rows"]}
    for k, v in M0_TEXT.items():
        have[k]["text"] = v
        have[k][M0_EDIT] = M0_TEXT_BUILD
    for k, v in M0_SEND_TEXT.items():
        if k not in have:
            have[k] = {"id": k}
            d["rows"].append(have[k])
        have[k]["text"] = v
        have[k][M0_EDIT] = M0_SEND_BUILD
    save("text", d)
    print("M0 blocker B: %d catalog lines name Clear the Storm Mess" % len(M0_TEXT))
    print("M0 send to site: %d catalog lines for the Send to stamp" % len(M0_SEND_TEXT))

# M0 tuning batch 1 (Mark, 18 Dec, answer 1 on tracker #182): the pack fills
# with tools (8 to 10 of 18 slots in his last 16 F9 reports), so the plain
# pack goes from 18 to 24 slots, and window glass stacks to 20 (was 6).
M0_TUNE_BUILD = "0.11.12"
M0_PACK_SLOTS = 24
M0_STACKS = {"window_glass": 20}
# M0 blocker (0.11.12, found by test_m0_sites): the Wisp Fen site's spot sits in
# a ring of fen five tiles deep; no trail could come within the four tiles
# that count as reached, so the site could never open. Boardwalks go on fen.
M0_BOARDWALK_ON_ADD = ["fen"]


def m0_tuning():
    tp = os.path.join(ROOT, "data", "tuning", "tuning.json")
    with open(tp, encoding="utf-8") as f:
        raw = f.read()
    tn = json.loads(raw)
    tn["storage"]["backpack_slots"] = M0_PACK_SLOTS
    for g in M0_BOARDWALK_ON_ADD:
        if g not in tn["trail"]["boardwalk_on"]:
            tn["trail"]["boardwalk_on"].append(g)
    indent = 1 if raw.startswith("{\n \"") else 2
    with open(tp, "w", encoding="utf-8", newline="\n") as f:
        json.dump(tn, f, indent=indent, ensure_ascii=False)
        f.write("\n")
    d = load("items")
    for r in d["rows"]:
        if r["id"] in M0_STACKS:
            r["stack"] = M0_STACKS[r["id"]]
            r[M0_EDIT] = M0_TUNE_BUILD
    save("items", d)
    print("M0 tuning batch 1: pack %d slots, %s" % (M0_PACK_SLOTS, ", ".join("%s stacks %d" % kv for kv in M0_STACKS.items())))


if __name__ == "__main__":
    main()
    m0_mysteries()
    m0_text()
    m0_tuning()
