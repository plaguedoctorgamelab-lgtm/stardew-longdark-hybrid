"""0.10.42, tracker #151-#154. Runs tools/gen_town_talk.py first (unless
--no-chain), then adds:

- town_meet_in: the line for going into a shut shop where someone waits
  for a booked meeting (#152: Hester's delivery after closing).

Rows it adds carry "_fx42". Running it again gives the same files.

Run: python -I tools/gen_fixes_01042.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.42"

TEXT = [
    {"id": "town_meet_in", "text": "{name}: shut for the night, but the door's on the latch. You're expected."},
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
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_town_talk.py")])
    text = load("text")
    text["rows"] = [r for r in text["rows"] if r.get("_fx42") != TAG] + [dict(r, _fx42=TAG) for r in TEXT]
    save("text", text)


if __name__ == "__main__":
    main()
