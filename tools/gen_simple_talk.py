"""0.10.38, Simple Talk: talking pared right back (8 Dec 2026). Runs
tools/gen_talk_spec.py first (unless --no-chain), then:

- tuning talk.simple = true (false brings back everything the Townsfolk Talk
  Spec had: the "..." sign, odd things, Ask…, Spend time, waves, people
  walking over, chatter, the later question);
- the tip and the How to talk page for one sign and four rules.

Rows it adds carry "_st". Running it again gives the same files.

Run: python -I tools/gen_simple_talk.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.38"

TEXT = {
    "sts_tip": "Talk to anyone with X, once a day, to be friends. A \"!\" over someone's head means they have a favor for you.",
    "sts_howto_need": "\"!\" They have a favor for you, or you can finish one with them now.",
    "sts_howto_1": "1. X talks to anyone. Talking once a day makes you friends.",
    "sts_howto_2": "2. Each day they have one thing to say: a favor, a thank-you, a reminder, news, or just a chat.",
    "sts_howto_3": "3. Then: the favor step, Shop at their counter, Give…, or Bye.",
    "sts_howto_4": "4. A favor shows as a card: what, for whom, the steps and the reward. I'll do it, or Not now. Your clipboard keeps the list.",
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
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_talk_spec.py")])
    tp = os.path.join(ROOT, "data", "tuning", "tuning.json")
    with open(tp, encoding="utf-8") as f:
        raw = f.read()
    tn = json.loads(raw)
    tn["talk"]["simple"] = True
    note = " simple: Simple Talk (0.10.38): one \"!\" sign for favors, one line a day, a short row; false brings back the rest."
    if " simple:" not in tn["talk"]["_note"]:
        tn["talk"]["_note"] += note
    indent = 1 if raw.startswith("{\n \"") else 2
    with open(tp, "w", encoding="utf-8", newline="\n") as f:
        json.dump(tn, f, indent=indent, ensure_ascii=False)
        f.write("\n")

    text = load("text")
    have = {r["id"]: r for r in text["rows"]}
    for k, v in TEXT.items():
        if k in have:
            have[k]["text"] = v
            have[k]["_st"] = TAG
        else:
            text["rows"].append({"id": k, "text": v, "_st": TAG})
    save("text", text)


if __name__ == "__main__":
    main()
