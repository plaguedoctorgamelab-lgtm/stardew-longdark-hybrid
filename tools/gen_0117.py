"""The words for 0.10.17's tracker fixes (#107-#128): the talk menu's
favor questions and the shorter Ask list, festivals where time runs on, a
meal made with a full pack, drinks, the visitor's question, watering, and
what the balloons over people mean. Rows are upserted into
data/content/text.json, tagged _tf 0.10.17.

Run: python tools/gen_0117.py
"""
# RETIRED (M0 fix 3, decision D8, 17 Dec 2026): this script sits outside the
# content chain and would undo later work if run. It refuses to run. Its rows
# are now maintained by the chain (see memory for the chain top) until the
# chain retires in M1.
import sys as _sys
print("%s is retired (M0, decision D8): it would undo later work. Not run." % __file__.replace("\\", "/").rsplit("/", 1)[-1])
_sys.exit(3)

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEXT = os.path.join(ROOT, "data", "content", "text.json")
TAG = "0.10.17"

ROWS = {
    # Talking (#112, #117).
    "talk_favor_ask": "Ask about {name}",
    "ask_more_place": "Places…  ({n})",
    "ask_more_person": "People…  ({n})",
    "ask_more_odd": "Odd things…  ({n})",
    "ask_title_place": "Ask {name} about a place",
    "ask_title_person": "Ask {name} about someone",
    "ask_title_odd": "Ask {name} about something odd",
    # The balloons (#123, #128).
    "sign_means_basket": "has a favor to ask",
    "sign_means_bubble": "has news",
    "sign_means_heart": "wants to thank you",
    "sign_means_question": "has seen something odd",
    # Festivals (#113): time runs on now.
    "fest_start": "{name}! The whole town is here, till {time}.",
    "fest_start_again": "Back at {name}. It runs till {time}.",
    "fest_left": "You step away from {name}. It goes on till {time}: walk back into the square to join in again.",
    "fest_end": "{name} is over for the year. It's {time}.",
    "fest_leave_confirm": "Leave {name} for now? It goes on till {time}, and you can come back.",
    "fest_whats_next": "That's your part done. Stay as long as you like: talk to anyone here, or try the stall. {name} runs till {time}; walk out of the square when you're ready.",
    "fest_how_lantern_night": "Press X at the lantern post in the middle of the square to light a lantern and make a wish. Talk to anyone, or try the stall.",
    "fest_how_midsummer": "Press X at the wicker moose to tuck something in for luck. Talk to anyone, or try the stall.",
    "fest_how_samhain": "Press X at the carving table to carve a pumpkin, at the apple tub to bob for apples, and at the bowls for sweets.",
    "fest_how_big_foot_supper": "Press X at the bench in front of the Bigfoots to judge the look-alike contest, and at the supper table to eat.",
    # A meal made with a full pack (#109).
    "msg_crafted_to_box": "Your backpack is full, so the {item} went in the workbench box.",
    "cook_full_title": "Your backpack is full. The {item}?",
    "cook_full_eat": "Eat the {item} now",
    "cook_full_drink": "Drink the {item} now",
    "cook_full_leave": "Leave it in the workbench box",
    # Drinks (#114).
    "hint_c_drink": "C: drink",
    "msg_drank": "You drink the {item}.",
    # A visitor's question (#124).
    "vis_has_question": "{party} have a question for you. Press X near them.",
    # Watering (#125).
    "garden_how_water": "Hold the watering can and press C facing each crop. Rain waters them too.",
    "garden_get_can": "You'll need a watering can: Humdrum Outfitters sells one. Rain waters them too.",
}


def main():
    with open(TEXT, encoding="utf-8") as f:
        d = json.load(f)
    by = {r["id"]: i for i, r in enumerate(d["rows"])}
    for k, v in ROWS.items():
        if k in by:
            r = d["rows"][by[k]]
            r["text"] = v
            r["_tf"] = TAG
            r.pop("placeholder", None)
        else:
            d["rows"].append({"id": k, "text": v, "_tf": TAG})
    with open(TEXT, "w", encoding="utf-8") as f:
        f.write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
    print("upserted %d text rows" % len(ROWS))


if __name__ == "__main__":
    main()
