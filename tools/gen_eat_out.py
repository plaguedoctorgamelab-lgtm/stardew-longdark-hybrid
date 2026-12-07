"""0.10.31, eating out (tracker #140, Art Request 41), content side. Runs
tools/gen_fixes_01029.py first (unless --no-chain), then adds:

- the "eat_out" pastime: a meal or a drink taken in at the Percolator,
  Casa Luna or Moose & Beaver plays as a vignette for an hour, like an
  hour's shower (Pastimes.begin_meal; never offered in the pastimes menu);
- the lines that drift up while eating at each, and a few for after.

Rows it adds carry "_eo". Running it again gives the same files.

Run: python -I tools/gen_eat_out.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.31"

ACTIVITY = {
    "id": "eat_out", "threads": {"heart": 0.15, "body": 0.05}, "full": 60, "places": ["eatery"], "social": True,
    "vignettes": {"any": "eat_percolator_morning"}, "drift": "eat_percolator",
}

DRIFT = {
    "eat_percolator": [
        "Wren tops up your mug without asking.",
        "The bell over the door rings, and someone stamps their boots on the mat.",
        "The espresso machine hisses like it has opinions.",
        "Somebody at the next table is doing the crossword in pen.",
        "A tray of something fresh comes out of the back, and the whole room looks up.",
        "Outside, the street goes about its morning without you, for once.",
    ],
    "eat_casa_luna": [
        "Rosa sets down a little dish you didn't order. \"For the road,\" she says. You aren't on the road.",
        "Something sizzles in the kitchen, and the smell gets there before the sound.",
        "Teo sweeps past with a tray held very carefully.",
        "The papel picado stirs when the door opens.",
        "The radio in the kitchen plays a song Rosa sings along to, half a beat ahead.",
        "You find you've slowed down. Nobody here eats in a hurry.",
    ],
    "eat_moose_beaver": [
        "The jukebox changes its mind and plays something else.",
        "The moose over the counter watches your fries with interest.",
        "Somebody at the counter tells the same fishing story for the third time.",
        "The float fizzes quietly to itself.",
        "The booth's vinyl squeaks every time you lean back. It's sort of nice.",
        "Late on, the room gets quiet in the way only diners do.",
    ],
}

AFTER = [
    "You leave a little more on the table than you meant to.",
    "You head back out, warm all the way through.",
    "Full, and in no hurry at all.",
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
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_fixes_01029.py")])
    acts = load("wellbeing_activities")
    acts["rows"] = [r for r in acts["rows"] if r.get("id") != "eat_out"] + [dict(ACTIVITY, _eo=TAG)]
    save("wellbeing_activities", acts)
    lines = load("wellbeing_lines")
    rows = [r for r in lines["rows"] if r.get("_eo") != TAG]
    for slot, texts in DRIFT.items():
        for i, text in enumerate(texts):
            rows.append({"id": "drift.%s.%d" % (slot, i + 1), "kind": "drift", "slot": slot, "text": text, "draft": True, "_eo": TAG})
    for i, text in enumerate(AFTER):
        rows.append({"id": "after.eat_out.%d" % (i + 1), "kind": "after", "slot": "eat_out", "text": text, "draft": True, "_eo": TAG})
    lines["rows"] = rows
    save("wellbeing_lines", lines)
    text = load("text")
    text["rows"] = [r for r in text["rows"] if r.get("_eo") != TAG] + [{"id": "pt_eat_out", "text": "Eat out", "_eo": TAG}]
    save("text", text)


if __name__ == "__main__":
    main()
