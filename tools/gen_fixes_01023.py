"""0.10.23 tracker fixes, content side. Runs tools/gen_town_engine.py first
(unless --no-chain), then adds the few new text rows the fixes need:

- #131: building a new piece (a dock, a woodshed) asks first; a piece built
  before its job was given is taken down in old saves, with its things
  handed back;
- the reward lines the new pieces' jobs were missing (found while testing).

Rows it adds carry "_fx23". Running it again gives the same files.

Run: python -I tools/gen_fixes_01023.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.23"
TEXT = {
    "fx_build_confirm": "{verb} {what} here? It takes {needs}.",
    # The new pieces' rewards had no line (found while testing #131).
    "jt_r_unlock_pond_dock": "The dock at Kettle Pond: anglers pay to fish from it",
    "jt_r_unlock_telescope": "The outlook's coin telescope",
    "jt_r_unlock_cabin_pads": "Tent pads at the Old Cabin",
    "jt_r_unlock_radio_dial": "The radio dial at Static Tower",
    "jt_r_unlock_gord_loop": "The loop trail at Gord's Meadow",
    "fx_piece_returned": "{what} went up before any job asked for it, so it's been taken down. Your {needs} are back in your pack.",
}


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_town_engine.py")])
    t = load("text")
    rows = [r for r in t["rows"] if r.get("_fx23") != TAG or r["id"] not in TEXT]
    ids = {r["id"] for r in rows}
    for k, v in TEXT.items():
        if k not in ids:
            rows.append({"id": k, "text": v, "_fx23": TAG})
    t["rows"] = rows
    save("text", t)


if __name__ == "__main__":
    main()
