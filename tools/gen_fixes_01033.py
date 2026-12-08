"""0.10.33, tracker #147 (nothing told the player what the signs over
people's heads mean). Runs tools/gen_fixes_01032.py first (unless --no-chain),
then adds:

- tip_signs: shown once, the first time you walk up to someone with a sign;
- clearer words under the sign's name.

Rows it adds carry "_fx33". Running it again gives the same files.

Run: python -I tools/gen_fixes_01033.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.33"

TEXT = [
    {"id": "tip_signs", "text": "A sign over someone's head means they want a word. Press X to hear it. A basket: a favor to ask. \"...\": news to tell you. A heart: a thank-you. \"?\": something odd they've seen."},
]

WORDS = {
    "sign_means_basket": "has a favor to ask",
    "sign_means_bubble": "has news for you",
    "sign_means_heart": "wants to thank you",
    "sign_means_question": "has seen something odd",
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
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_fixes_01032.py")])
    text = load("text")
    text["rows"] = [r for r in text["rows"] if r.get("_fx33") != TAG] + [dict(r, _fx33=TAG) for r in TEXT]
    for r in text["rows"]:
        if r["id"] in WORDS:
            r["text"] = WORDS[r["id"]]
    save("text", text)


if __name__ == "__main__":
    main()
