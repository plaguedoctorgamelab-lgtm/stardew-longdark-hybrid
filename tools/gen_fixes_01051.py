"""0.10.51, tracker #160-#162. Runs tools/gen_fixes_01049.py first (unless
--no-chain), then adds:

- hint_x_badger_stone: the prompt at the badgers' stone (#160);
- hint_x_hum_stone again, now "X: strike the stone" like every other X
  prompt (it was written without the "X:" in 0.10.49).

Rows it adds carry "_fx51". Running it again gives the same files.

Run: python -I tools/gen_fixes_01051.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.51"

TEXT = [
    {"id": "hint_x_badger_stone", "text": "X: look at the badgers' stone"},
    {"id": "hint_x_badger_offer", "text": "X: leave the badgers their due"},
    {"id": "hint_x_hum_stone", "text": "X: strike the stone"},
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
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_fixes_01049.py")])
    text = load("text")
    ids = {r["id"] for r in TEXT}
    text["rows"] = [r for r in text["rows"] if r.get("_fx51") != TAG and r.get("id") not in ids] + [dict(r, _fx51=TAG) for r in TEXT]
    save("text", text)


if __name__ == "__main__":
    main()
