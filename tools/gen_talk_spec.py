"""0.10.36+, the Townsfolk Talk Spec (docs/Townsfolk Talk Spec.md), content
side. Runs tools/gen_fixes_01033.py first (unless --no-chain), then:

- the words under a name for each reason a sign is up (two signs now: "!"
  and "...");
- the one-time tip about the signs;
- the row's buttons, the favor card and the first meeting's words;
- the first favor each person asks comes at 1 heart.

Rows it adds or changes carry "_ts". Running it again gives the same files.

Run: python -I tools/gen_talk_spec.py
"""
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.36"

# New rows, and rows whose words change.
TEXT = {
    # Under the name: what the sign means.
    "sign_means_favor_ask": "has a favor to ask",
    "sign_means_favor_step": "about your favor",
    "sign_means_thanks": "wants to thank you",
    "sign_means_plan": "needs to change your plans",
    "sign_means_odd": "has seen something odd",
    "sign_means_news": "has news for you",
    "tip_signs": "Talk to anyone with X. A \"!\" over someone's head means they need you: a favor, or a thank-you. A \"...\" means they have news.",
    # The row (section 3).
    "ts_shop": "Shop",
    "ts_ask": "Ask…",
    "ts_give": "Give…",
    "ts_spend": "Spend time",
    "ts_walk": "Walk together",
    "ts_plan": "Make a plan",
    "ts_back": "Back",
    "ts_research": "Research something",
    "ts_give_how": "To give {name} something, talk to them (X) and choose Give….",
    # The favor card (section 4).
    "ts_card_head": "{name}  ·  for {who}",
    "ts_new_favor": "New favor: {favor}. First: {step}.",
    "ts_new_favor_plain": "New favor: {favor}. It's on your clipboard.",
    "dr_favor_yes": "I'll do it",
    "fv_take_or_leave": "Y: I'll do it      N: Not now",
    # The first meeting (section 6).
    "ts_find_me": "You'll usually find {name} at {place}.",
    # The Town screen's How to talk page (section 8).
    "town_tab_howto": "How to talk",
    "ts_howto_title": "Talking to townsfolk",
    "ts_howto_need": "\"!\" They need you: a favor to ask, a favor you can finish with them now, or a thank-you.",
    "ts_howto_news": "\"...\" They have something to tell you: news, something odd, or a change of plans. Once a day.",
    "ts_howto_1": "1. X talks to anyone, always. Whatever their sign promised comes first.",
    "ts_howto_2": "2. Then the row: the favor step (named as on your clipboard), Shop at their counter, Ask…, Give…, Spend time, Bye.",
    "ts_howto_3": "3. Gifts go through Give… in a talk. Nothing is ever given by accident.",
    "ts_howto_4": "4. Every favor shows as a card: what, for whom, the steps and the reward. I'll do it, or Not now.",
    "ts_howto_5": "5. Your clipboard says what you owe whom, and they'll remind you when you talk.",
}


def first_favors_at_one_heart():
    """Section 4: the first favor each person asks in person comes at 1 heart
    instead of 2 (bigger ones stay at 3 and 6)."""
    favs = load("town_favors")
    lowest = {}
    for r in favs["rows"]:
        if r.get("offer") != "ask":
            continue
        m = re.search(r"hearts:%s:(\d+)" % re.escape(r["from"]), str(r.get("appears", "")))
        n = int(m.group(1)) if m else 0
        if r["from"] not in lowest or n < lowest[r["from"]][0]:
            lowest[r["from"]] = (n, r["id"])
    for r in favs["rows"]:
        for who, (n, fid) in lowest.items():
            if r["id"] == fid and n == 2:
                r["appears"] = str(r["appears"]).replace("hearts:%s:2" % who, "hearts:%s:1" % who)
                r["_ts"] = TAG
    save("town_favors", favs)


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def put_text(rows, texts):
    have = {r["id"]: r for r in rows}
    for k, v in texts.items():
        if k in have:
            have[k]["text"] = v
            have[k]["_ts"] = TAG
        else:
            rows.append({"id": k, "text": v, "_ts": TAG})


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_fixes_01033.py")])
    # Tuning: a wave earns a little friendship, once a day (section 7).
    tp = os.path.join(ROOT, "data", "tuning", "tuning.json")
    with open(tp, encoding="utf-8") as f:
        raw = f.read()
    tn = json.loads(raw)
    tn["meet"]["wave_points"] = 2
    note = " wave_points: friendship for a wave, once a day each (Townsfolk Talk Spec; only Pip waits after a wave, and only someone with a \"!\" comes over)."
    if "wave_points:" not in tn["meet"]["_note"]:
        tn["meet"]["_note"] += note
    indent = 1 if raw.startswith("{\n \"") else 2
    with open(tp, "w", encoding="utf-8", newline="\n") as f:
        json.dump(tn, f, indent=indent, ensure_ascii=False)
        f.write("\n")

    text = load("text")
    put_text(text["rows"], TEXT)
    save("text", text)
    first_favors_at_one_heart()


if __name__ == "__main__":
    main()
