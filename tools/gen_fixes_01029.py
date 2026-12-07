"""0.10.29 tracker fixes, content side. Runs tools/gen_dialog.py first
(unless --no-chain), then:

- #145: the gate campground's own bathroom pad is offered once the
  campground is ordered ("after"), and the catalog names it "for the gate
  campground" ("place_text"), not "for the gate" like the first bathroom;
- the two book kinds that had no name (ghost stories and children's books
  showed as "wb_genre_ghost_story" in the notebook).

Rows it adds carry "_fx29". Running it again gives the same files.

Run: python -I tools/gen_fixes_01029.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.29"
TEXT = {
    "wb_genre_ghost_story": "ghost story",
    "wb_genre_childrens": "children's book",
    "place_gate_camp": "the gate campground",
}
PAD_FIX = {"gate_camp_bathroom": {"after": "gate_campground", "place_text": "place_gate_camp"}}


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_dialog.py")])
    t = load("text")
    rows = [r for r in t["rows"] if r.get("_fx29") != TAG or r["id"] not in TEXT]
    ids = {r["id"] for r in rows}
    for k, v in TEXT.items():
        if k not in ids:
            rows.append({"id": k, "text": v, "_fx29": TAG})
    t["rows"] = rows
    save("text", t)
    pads = load("pads")
    for r in pads["rows"]:
        if r["id"] in PAD_FIX:
            r.update(PAD_FIX[r["id"]])
            r["_fx29"] = TAG
    save("pads", pads)


if __name__ == "__main__":
    main()
