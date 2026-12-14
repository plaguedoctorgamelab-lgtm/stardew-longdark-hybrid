"""0.10.52, the bridge gate. Runs tools/gen_fixes_01051.py first (unless
--no-chain), then:

- Mend the bridge waits for Hollowpine Woods: it appears once the Old Bridge
  is found AND the Old Fire Road is open (rg_fire_road). With Stage 2 it will
  wait for the Charcoal Kiln's bridge irons (H2) instead;
- the far bank's site jobs no longer come in just by finding a site (by the
  summer ford, the winter ice or the canoe): a found far site's job joins the
  clipboard once the bridge is mended. Nothing is walled off; the far bank
  can still be visited;
- text: the found-the-bridge note, and the Chief's fire-road note when the
  bridge is already found.

Jobs it changes carry "_bg". Running it again gives the same files.

Run: python -I tools/gen_bridge_gate.py
"""
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.52"

MEND_APPEARS = "job_done:find_bridge and job_done:rg_fire_road"

# Jobs the bridge itself opened, or found sites could bring in early.
BRIDGE_ONLY = {
    "open_landing": "job_done:mend_bridge",
    "open_hollow_giant": "job_done:mend_bridge",
    "open_beaver_ponds": "job_done:mend_bridge",
}

TEXT = [
    {"id": "jdone_find_bridge", "text": "The bridge is out: a gap you can't cross, and the old irons that held it are gone. That's beyond you for now, and that's all right."},
    {"id": "rg_fire_road_done_bridge", "text": "The Chief, on the radio: \"Road's open? Good work. Hollowpine Woods is next: the Old Fire Road runs north to it. And that bridge over the Dusk River: I've put it on your clipboard. Time we got the far bank back.\""},
]


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def gate_found(appears):
    """'far:wave:2 or site_found:x' -> 'far:wave:2 or site_found:x and job_done:mend_bridge'
    (the jobs' conditions: " or " splits first, then " and ")."""
    parts = []
    for part in appears.split(" or "):
        p = part.strip()
        if re.fullmatch(r"site_found:\w+", p):
            p += " and job_done:mend_bridge"
        parts.append(p)
    return " or ".join(parts)


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_fixes_01051.py")])
    jobs = load("jobs")
    seen = set()
    for r in jobs["rows"]:
        a = str(r.get("appears", ""))
        if r["id"] == "mend_bridge":
            r["appears"] = MEND_APPEARS
        elif r["id"] in BRIDGE_ONLY:
            r["appears"] = BRIDGE_ONLY[r["id"]]
        elif a.startswith("far:wave:") and "mend_bridge" not in a:
            r["appears"] = gate_found(a)
        else:
            continue
        r["_bg"] = TAG
        seen.add(r["id"])
    missing = ({"mend_bridge"} | set(BRIDGE_ONLY)) - seen
    if missing:
        sys.exit("gen_bridge_gate: jobs not found: %s" % sorted(missing))
    save("jobs", jobs)

    text = load("text")
    ids = {r["id"] for r in TEXT}
    text["rows"] = [r for r in text["rows"] if r.get("_bg") != TAG and r.get("id") not in ids] + [dict(r, _bg=TAG) for r in TEXT]
    save("text", text)


if __name__ == "__main__":
    main()
