"""0.10.49, tracker #156-#159. Runs tools/gen_regions.py first (unless
--no-chain), then adds:

- tt_meet_now: a company favor that was missed, picked up at its own time
  and place, starts there and then (#157);
- hint_x_hum_stone: the prompt by a Hum Stone (#156);
- jt_area: the area on a job card, and the Chief's note when the bridge
  opens the far bank (#159).

Rows it adds carry "_fx49". Running it again gives the same files.

Run: python -I tools/gen_fixes_01049.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.49"

TEXT = [
    {"id": "tt_meet_now", "text": "There you are, right on time. Come in, come in."},
    {"id": "hint_x_hum_stone", "text": "Strike the stone"},
    {"id": "jt_area", "text": "In: {area}"},
    {"id": "rg_bridge_far_bank", "text": "The Chief, on the radio: \"Bridge is open? Good work. The far bank's jobs are on your clipboard now: take them as you like, they don't hold anything up. Lantern Meadows is still the main road. Open its four new sites (the Picnic Terraces, the Trout Pool, the Bird Blind and the Hum Stones) and I'll tell you where the Old Fire Road key is.\""},
]


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_regions.py")])
    text = load("text")
    text["rows"] = [r for r in text["rows"] if r.get("_fx49") != TAG] + [dict(r, _fx49=TAG) for r in TEXT]
    save("text", text)


if __name__ == "__main__":
    main()
