"""0.10.53, tracker #163. Runs tools/gen_bridge_gate.py first (unless
--no-chain), then adds:

- rg_bird_7: "A sparrow" (it was "Some sparrows", and the hide's line says
  "{bird} goes past the slot").

The game's half of #163 (a badgers' digging broke the trail join) is in
game_session.trail_ground_at.

Rows it adds carry "_fx53". Running it again gives the same files.

Run: python -I tools/gen_fixes_01053.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.53"

TEXT = [
    {"id": "rg_bird_7", "text": "A sparrow"},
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
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_bridge_gate.py")])
    text = load("text")
    ids = {r["id"] for r in TEXT}
    text["rows"] = [r for r in text["rows"] if r.get("_fx53") != TAG and r.get("id") not in ids] + [dict(r, _fx53=TAG) for r in TEXT]
    save("text", text)


if __name__ == "__main__":
    main()
