"""The 30-line sample sheet for each Phase 7 build's email (Voice Guide,
"Reviewing lines"): random draft lines, spoiler rows left out, as a table
with an empty Flag column for the designer.

Run: python -I tools/sample_lines.py <out.md> [seed]
"""
import json
import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

KIND = {
    "morning": "Morning", "morning_thread": "Morning, one thread", "fresh": "Morning, fresh focus",
    "warning": "Morning, before a slow day", "checkin": "Check-in", "trend": "Check-in, heading",
    "ahead": "Check-in, look ahead", "wake_place": "Waking", "collapse": "After collapsing",
    "meal": "Finishing a meal", "lookback": "Weekly look-back", "day_off": "Day off", "nudge": "Nudge",
}


def when(r):
    slot = r["slot"].replace(".", ", ").replace("_", " ")
    return slot if slot != "any" else ""


def main():
    out = sys.argv[1]
    seed = int(sys.argv[2]) if len(sys.argv) > 2 else 7
    with open(os.path.join(ROOT, "data", "content", "wellbeing_lines.json"), encoding="utf-8") as f:
        rows = [r for r in json.load(f)["rows"] if not r.get("spoiler")]
    pick = random.Random(seed).sample(rows, 30)
    lines = ["| # | Kind | When it shows | Line | Flag |", "| --- | --- | --- | --- | --- |"]
    for i, r in enumerate(pick):
        lines.append("| %d | %s | %s | %s |  |" % (i + 1, KIND.get(r["kind"], r["kind"]), when(r), r["text"].replace("|", "/")))
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("wrote 30 lines from %d" % len(rows))


if __name__ == "__main__":
    main()
