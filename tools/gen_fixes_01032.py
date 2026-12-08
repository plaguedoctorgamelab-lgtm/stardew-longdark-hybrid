"""0.10.32, tracker #146 (Bev had news, not a favor; nothing said what her
open favor was). Runs tools/gen_eat_out.py first (unless --no-chain), then adds:

- fv_remind: someone whose favor you're doing reminds you of it, once a day.

Rows it adds carry "_fx32". Running it again gives the same files.

Run: python -I tools/gen_fixes_01032.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.32"

TEXT = [
    {"id": "fv_remind", "text": "{name} leans in. \"Any luck with that favor? {favor}.\" {note}"},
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
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_eat_out.py")])
    text = load("text")
    text["rows"] = [r for r in text["rows"] if r.get("_fx32") != TAG] + [dict(r, _fx32=TAG) for r in TEXT]
    save("text", text)


if __name__ == "__main__":
    main()
