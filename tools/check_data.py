"""Checks the content tables and tuning file from outside the game.

Confirms every table loads, every id is unique, every reference points at a
real row, and every text id used exists. Exits 1 on any problem.
Run: python tools/check_data.py
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "data", "content")
def table_names(content_dir=None):
    """The tables are the .json files in data/content/, sorted (O1, D8): a new
    table is a new file, with no list to keep. The game reads them the same way
    (ContentDB.table_names in scripts/core/content.gd)."""
    d = content_dir or CONTENT
    return sorted(f[:-5] for f in os.listdir(d) if f.endswith(".json"))


# O1 piece 7: every table has a rule in tools/content_rules.json. A rule names
# each field a row may have: its kinds (string, number, bool, list, object),
# whether every row must have it, and the table its values point at. "id" and
# fields starting with "_" (version tags) need no entry. A table with no rule,
# a field the rule doesn't know, a missing required field, a wrong kind or a
# reference to a missing row fails the check. Rules were drafted from the rows
# on 18 Dec 2026 and are edited by hand; --draft-rule <table> prints a starting
# rule for a new table.
RULES = os.path.join(ROOT, "tools", "content_rules.json")


def _kind(v):
    return {bool: "bool", int: "number", float: "number", str: "string", list: "list", dict: "object"}.get(type(v), "null")


def rule_problems(rules, data):
    """data: table -> {id: row}. Returns problems, one a line."""
    out = []
    ids = {t: set(rows) for t, rows in data.items()}
    for t in sorted(data):
        rule = rules.get(t)
        if rule is None:
            out.append("%s has no rule in tools/content_rules.json (start one with --draft-rule %s)" % (t, t))
            continue
        for rid, r in data[t].items():
            for k, v in r.items():
                if k == "id" or k.startswith("_"):
                    continue
                f = rule.get(k)
                if f is None:
                    out.append("%s/%s: field %s is not in its rule" % (t, rid, k))
                    continue
                if _kind(v) not in f["kinds"]:
                    out.append("%s/%s: %s is a %s, its rule says %s" % (t, rid, k, _kind(v), " or ".join(f["kinds"])))
                target = f.get("refers_to")
                if target:
                    vals = v if isinstance(v, list) else [v]
                    for x in vals:
                        if isinstance(x, str) and x and x not in ids.get(target, set()):
                            out.append("%s/%s: %s points at missing %s row '%s'" % (t, rid, k, target, x))
            for k, f in rule.items():
                if f.get("required") and k not in r:
                    out.append("%s/%s: has no %s, which its rule requires" % (t, rid, k))
    return out


HEADS = os.path.join(ROOT, "tools", "condition_heads.json")


def condition_problems(text, heads):
    """D3 (O3a a1): what is wrong with one condition: unknown heads, empty atoms."""
    out = []
    if not isinstance(text, str) or text.strip() == "":
        return out
    for part in text.split(" or "):
        for atom in part.split(" and "):
            a = atom.strip()
            while a.startswith("not:"):
                a = a[4:]
            if a == "":
                out.append("an empty atom in '%s'" % text)
                continue
            head = a.split(":", 1)[0]
            if head not in heads:
                out.append("unknown head '%s' in '%s'" % (head, text))
    return out


def rules_condition_problems(rules, data, heads):
    """Every field a rule marks "condition" (or "condition_in" for keys inside
    it) parses, named by table and row."""
    out = []
    for t in sorted(data):
        for k, f in rules.get(t, {}).items():
            inner = f.get("condition_in", [])
            if not f.get("condition") and not inner:
                continue
            for rid, r in data[t].items():
                if k not in r:
                    continue
                if f.get("condition"):
                    out += ["%s/%s %s: %s" % (t, rid, k, p) for p in condition_problems(r[k], heads)]
                vals = r[k] if isinstance(r[k], list) else [r[k]]
                for v in vals:
                    if isinstance(v, dict):
                        for ik in inner:
                            out += ["%s/%s %s.%s: %s" % (t, rid, k, ik, p) for p in condition_problems(v.get(ik, ""), heads)]
    return out


STORY_STEPS = ("hint", "glimpse", "favor", "picture")
# A townsperson hints at a story without noticing it is odd (Strange addition, line 12).
STORY_NEVER = re.compile(r"\b(odd|oddly|strange|strangely|weird|weirdly|mysterious|mystery|peculiar|spooky|eerie|haunted|ghosts?|magic|magical|creepy|uncanny)\b", re.I)


def story_problems(data):
    """The big stories: every step has its place and what it points at is
    there; the town's hint stops at the glimpse and never says it is odd."""
    out = []
    text, jobs = data.get("text", {}), data.get("creature_jobs", {})
    shown = {r.get("when"): r for r in data.get("spoiler_first_scenes", {}).values()}
    for sid, r in data.get("spoiler_stories", {}).items():
        for k in STORY_STEPS:
            part = r.get(k, {})
            if "near" not in part:
                out.append("spoiler_stories/%s %s: needs near" % (sid, k))
            if part.get("line", "") and part["line"] not in text:
                out.append("spoiler_stories/%s %s: line points at missing text '%s'" % (sid, k, part["line"]))
        if r.get("favor", {}).get("job") not in jobs:
            out.append("spoiler_stories/%s favor: no such creature job" % sid)
        elif jobs[r["favor"]["job"]].get("appears") != "never":
            out.append("spoiler_stories/%s favor: its job must appear never, only when asked" % sid)
        if "picture" not in shown.get("story:" + sid, {}):
            out.append("spoiler_stories/%s: no picture in spoiler_first_scenes" % sid)
        if "badge_tip_" + str(r.get("badge")) not in text:
            out.append("spoiler_stories/%s: its badge has no text" % sid)
    for pid, r in data.get("spoiler_first_scenes", {}).items():
        if "picture" not in r and not ("ground" in r and "light" in r and "things" in r):
            out.append("spoiler_first_scenes/%s: needs a picture, or ground, light and things" % pid)
        if "picture" in r and not any(os.path.exists(os.path.join(ROOT, "art", d, r["picture"] + ".png")) for d in ("final", "placeholder")):
            out.append("spoiler_first_scenes/%s: no picture %s" % (pid, r["picture"]))
    items = data.get("items", {})
    for sid, r in data.get("spoiler_stories", {}).items():
        said = [r.get("favor", {}).get("says", {})] + r.get("favor", {}).get("steps", [])
        for w in [x[k] for x in said if x for k in ("name", "text")] + r.get("after", {}).get("lines", []):
            if w not in text:
                out.append("spoiler_stories/%s: no text '%s'" % (sid, w))
        for k in ("takes", "gives"):
            if "after" in r and r["after"].get(k) not in items:
                out.append("spoiler_stories/%s after: no item '%s'" % (sid, r["after"].get(k)))
    for lid, r in data.get("spoiler_dialogue", {}).items():
        for sid in re.findall(r"story:([a-z0-9_]+):open", r.get("when", "")):
            if "not:story:%s:glimpse" % sid not in r["when"]:
                out.append("spoiler_dialogue/%s: a story's hint stops at the glimpse" % lid)
            if STORY_NEVER.search(r["text"]):
                out.append("spoiler_dialogue/%s: a story's hint never says it is odd" % lid)
    for t in ("spoiler_dialogue", "spoiler_first_scenes", "collections", "spoiler_stories"):
        for rid, r in data.get(t, {}).items():
            for sid, step in re.findall(r"story:([a-z0-9_]+)(?::([a-z0-9_]+))?", json.dumps(r)):
                if sid not in data.get("spoiler_stories", {}):
                    out.append("%s/%s: no story '%s'" % (t, rid, sid))
                if step not in STORY_STEPS + ("open", "due") and not (step == "" and t == "spoiler_first_scenes"):
                    out.append("%s/%s: story:%s has no step '%s'" % (t, rid, sid, step))
    return out


VERBS = os.path.join(ROOT, "tools", "action_verbs.json")


def action_problems(a, verbs):
    """D3 (O3a a3): what is wrong with one action: no kind, an unknown verb, a field it needs missing."""
    if not isinstance(a, dict) or "kind" not in a:
        return ["an action without a kind: %s" % json.dumps(a)]
    if a["kind"] not in verbs:
        return ["unknown verb '%s'" % a["kind"]]
    return ["%s needs a field '%s'" % (a["kind"], f) for f in verbs[a["kind"]]["needs"] if f not in a]


def rules_action_problems(rules, data, verbs):
    """Every field a rule marks "actions" is a list of actions that parse, named by table and row."""
    out = []
    for t in sorted(data):
        for k, f in rules.get(t, {}).items():
            if not f.get("actions"):
                continue
            for rid, r in data[t].items():
                if k not in r:
                    continue
                if not isinstance(r[k], list):
                    out.append("%s/%s %s: not a list of actions" % (t, rid, k))
                    continue
                out += ["%s/%s %s: %s" % (t, rid, k, p) for a in r[k] for p in action_problems(a, verbs)]
    return out


def draft_rule(t, data):
    """A starting rule for table t, read from its rows: kinds, required, and a
    reference wherever every value is an id of exactly one other table."""
    rows = list(data[t].values())
    ids = {u: set(r) for u, r in data.items()}
    out = {}
    for k in sorted({k for r in rows for k in r if k != "id" and not k.startswith("_")}):
        have = [r[k] for r in rows if k in r]
        e = {"kinds": sorted({_kind(v) for v in have})}
        if len(have) == len(rows):
            e["required"] = True
        vals = [x for v in have for x in (v if isinstance(v, list) else [v]) if isinstance(x, str) and x]
        given = [x for v in have for x in (v if isinstance(v, list) else [v]) if x not in ("", None)]
        if len(set(vals)) >= 2 and len(vals) == len(given):
            cands = [u for u in ids if u != t and all(x in ids[u] for x in vals)]
            if "text" in cands:
                cands = ["text"]
            if len(cands) == 1:
                e["refers_to"] = cands[0]
        out[k] = e
    return out


# Polish pass (M2): the game's own messages follow one set of rules: no
# brackets, counts read "2 of 5", and a key is always "press X" (a prompt over
# a thing starts with its key: "X: go in"). A message is a text said from the
# scripts (tell, show_note, a question) or one of these families. What people
# say, letters, the journal and labels on buttons are not messages.
MESSAGE_FAMILIES = ("msg_", "fd_hint_", "js_", "cjs_", "job_step_", "job_item", "job_part", "job_have", "next_", "hint_", "rg_h", "guide_binoculars", "fest_how_", "garden_how_",
                    "garden_planted", "garden_occ", "garden_wrong", "fd_r_", "fd_cut", "fd_need", "fd_name_", "fv_board_", "fv_mail_", "jt_spot_", "town_door_", "town_notice_")
MESSAGE_CALL = re.compile(r"\b(?:tell|ask_confirm|show_note|add_morning_line|_say_if|message\.emit)\(")
MESSAGE_KEY = re.compile(r"(?<![A-Za-z\"'.&])([B-HJ-Z])(?![A-Za-z'&-]|\.[A-Z])")


def said_ids(scripts_dir=None):
    """The text ids named in a line that says something to the player."""
    out = set()
    for d, _dirs, files in os.walk(scripts_dir or os.path.join(ROOT, "scripts")):
        for f in files:
            if f.endswith(".gd"):
                with open(os.path.join(d, f), encoding="utf-8") as fh:
                    for line in fh:
                        if MESSAGE_CALL.search(line):
                            out.update(re.findall(r'"([a-z][a-z0-9_]+)"', line))
    return out


def message_problems(texts, said):
    """texts: id -> row. Returns the messages that break the rules."""
    out = []
    for i, r in texts.items():
        t = r["text"]
        if not (i in said or i.startswith(MESSAGE_FAMILIES)):
            continue
        body = t[3:] if i.startswith("hint_") and re.match(r"[A-Z]: ", t) else t
        if re.search(r"[()\[\]]", body):
            out.append("text/%s: a message has no brackets: %s" % (i, t))
        if re.search(r"(\{\w+\}|\d)\s*/\s*(\{\w+\}|\d)", body):
            out.append("text/%s: a count reads '2 of 5': %s" % (i, t))
        for m in MESSAGE_KEY.finditer(body):
            if not re.search(r"[Pp]ress (?:[A-Z] or )?$", body[:m.start()]):
                out.append("text/%s: a key reads 'press %s': %s" % (i, m.group(1), t))
                break
    return out


def main():
    if "--draft-rule" in sys.argv:
        data = {}
        for t in table_names():
            with open(os.path.join(CONTENT, t + ".json"), encoding="utf-8") as f:
                data[t] = {r["id"]: r for r in json.load(f)["rows"]}
        print(json.dumps({t: draft_rule(t, data) for t in sys.argv[sys.argv.index("--draft-rule") + 1:]}, indent=1))
        return
    if "--self-test" in sys.argv:
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            for n in ("text", "o1_new_table"):
                with open(os.path.join(d, n + ".json"), "w", encoding="utf-8") as f:
                    json.dump({"rows": [{"id": "a"}]}, f)
            open(os.path.join(d, "notes.txt"), "w").close()
            ok = table_names(d) == ["o1_new_table", "text"]
        data = {"text": {"hi": {"id": "hi", "text": "Hi"}},
                "shelf": {"a": {"id": "a", "name": "hi", "n": 1}, "b": {"id": "b", "name": "gone", "n": "two", "odd": 1}, "c": {"id": "c", "_v": "0.1"}},
                "loose": {"x": {"id": "x"}}}
        rules = {"text": {"text": {"kinds": ["string"], "required": True}},
                 "shelf": {"name": {"kinds": ["string"], "required": True, "refers_to": "text"}, "n": {"kinds": ["number"]}}}
        got = rule_problems(rules, data)
        want = ["loose has no rule in tools/content_rules.json (start one with --draft-rule loose)",
                "shelf/b: field odd is not in its rule",
                "shelf/b: n is a string, its rule says number",
                "shelf/b: name points at missing text row 'gone'",
                "shelf/c: has no name, which its rule requires"]
        # Acceptance 11 (docs/How to add content.md): a new site missing one of
        # its rows is named, with the table it is missing from.
        with open(RULES, encoding="utf-8") as f:
            real = json.load(f)
        site = {"id": "o1_new_site", "code": "X1", "spot": [0, 0], "notice_at": [0, 0], "job": "open_o1_new_site", "props": [], "earn": None, "name": "landmark_o1_new_site"}
        sdata = {"region_sites": {"o1_new_site": site}, "jobs": {}, "text": {"landmark_o1_new_site": {"id": "landmark_o1_new_site", "text": "New Site"}}}
        got_site = rule_problems({"region_sites": real["region_sites"], "jobs": real["jobs"], "text": real["text"]}, sdata)
        if got_site != ["region_sites/o1_new_site: job points at missing jobs row 'open_o1_new_site'"]:
            print("data check self-test FAILED: a site missing its job gave %s" % got_site)
            got.append("site")
        # O3a a1: a planted unknown condition head is named by table and row.
        cdata = {"jobs": {"j": {"id": "j", "appears": "season:spring and frobnicate:x"}},
                 "far_sites": {"f": {"id": "f", "props": [{"shows": "not:never or bogus"}]}}}
        crules = {"jobs": {"appears": {"kinds": ["string"], "condition": True}},
                  "far_sites": {"props": {"kinds": ["list"], "condition_in": ["shows"]}}}
        cgot = rules_condition_problems(crules, cdata, {"season", "never"})
        cwant = ["far_sites/f props.shows: unknown head 'bogus' in 'not:never or bogus'",
                 "jobs/j appears: unknown head 'frobnicate' in 'season:spring and frobnicate:x'"]
        if cgot != cwant:
            print("data check self-test FAILED: conditions gave %s" % cgot)
            got.append("conditions")
        # O3a a3: planted bad actions are named by table and row.
        adata = {"jobs": {"j": {"id": "j", "rewards": [{"kind": "money", "n": 1}, {"kind": "frobnicate"}, {"kind": "xp", "n": 2}], "on_add": {"rumor": "x"}}}}
        arules = {"jobs": {"rewards": {"kinds": ["list"], "actions": True}, "on_add": {"kinds": ["list"], "actions": True}}}
        agot = rules_action_problems(arules, adata, {"money": {"needs": ["n"]}, "xp": {"needs": ["skill", "n"]}})
        awant = ["jobs/j rewards: unknown verb 'frobnicate'", "jobs/j rewards: xp needs a field 'skill'", "jobs/j on_add: not a list of actions"]
        if sorted(agot) != sorted(awant):
            print("data check self-test FAILED: actions gave %s" % agot)
            got.append("actions")
        # Polish pass: planted messages that break the wording rules are named.
        mtext = {i: {"text": t} for i, t in {
            "msg_a": "You eat it. (+4)", "msg_b": "The roof ({n}/4).", "msg_c": "Hold X to go on.",
            "msg_d": "Press X to go on. 2 of 5.", "hint_e": "X: go in", "said_f": "Open it with K.", "label_g": "Jobs (J)"}.items()}
        mgot = [m.split(":")[0] for m in message_problems(mtext, {"said_f"})]
        if mgot != ["text/msg_a", "text/msg_b", "text/msg_b", "text/msg_c", "text/said_f"]:
            print("data check self-test FAILED: messages gave %s" % mgot)
            got.append("messages")
        # Strange addition: planted mistakes in a story are named.
        step = {"near": 4}
        good = {"text": {"badge_tip_b": {}}, "creature_jobs": {"cj": {"appears": "never"}},
                "spoiler_first_scenes": {"p": {"when": "story:s", "picture": "vig_camp_rain"}},
                "spoiler_dialogue": {"d": {"when": "story:s:open and not:story:s:glimpse", "text": "Out of string again."}},
                "spoiler_stories": {"s": {"badge": "b", "hint": step, "glimpse": step, "favor": {"near": 4, "job": "cj"}, "picture": step}}}
        bad = {"text": {}, "creature_jobs": {}, "spoiler_first_scenes": {"p": {"when": "story:gone"}},
               "spoiler_dialogue": {"d": {"when": "story:s:open and not:story:s:glimps", "text": "How strange."}},
               "spoiler_stories": {"s": {"badge": "b", "hint": {"line": "no"}, "glimpse": step, "favor": step, "picture": step}}}
        sgot = (len(story_problems(good)), len(story_problems(bad)))
        if sgot != (0, 10):
            print("data check self-test FAILED: stories gave %s, %s" % (sgot, story_problems(good) + story_problems(bad)))
            got.append("stories")
        rules_ok = sorted(got) == sorted(want)
        if not rules_ok:
            print("data check self-test FAILED: rules found %s" % got)
        if not ok:
            print("data check self-test FAILED: a new table file is not found from the folder")
        print("data check self-test: %s" % ("passed" if ok and rules_ok else "FAILED"))
        sys.exit(0 if ok and rules_ok else 1)
    problems = []
    data = {}
    for t in table_names():
        path = os.path.join(CONTENT, t + ".json")
        try:
            with open(path, encoding="utf-8") as f:
                rows = json.load(f)["rows"]
        except Exception as e:  # noqa: BLE001 - report any load failure
            problems.append("%s does not load: %s" % (t, e))
            continue
        ids = {}
        for r in rows:
            rid = r.get("id")
            if not rid:
                problems.append("%s: row without id" % t)
            elif rid in ids:
                problems.append("%s: duplicate id %s" % (t, rid))
            elif rid != rid.lower() or " " in rid:
                problems.append("%s: id %s is not lowercase_with_underscores" % (t, rid))
            ids[rid] = r
        data[t] = ids
    try:
        with open(os.path.join(ROOT, "data", "tuning", "tuning.json"), encoding="utf-8") as f:
            json.load(f)
    except Exception as e:  # noqa: BLE001
        problems.append("tuning.json does not load: %s" % e)

    # The hidden things' text is kept apart but read like any other text.
    for rid, r in data.get("spoiler_text", {}).items():
        if rid in data.get("text", {}):
            problems.append("text %s is in both text tables" % rid)
        data.setdefault("text", {})[rid] = r

    def ref(table, rid, where):
        if rid not in data.get(table, {}):
            problems.append("%s points at missing %s row '%s'" % (where, table, rid))

    for r in data.get("items", {}).values():
        ref("text", r["name"], "items/%s name" % r["id"])
    for r in data.get("art_variety", {}).values():
        if len(r["pictures"]) != len(r["weights"]) or min(r["weights"]) <= 0:
            problems.append("art_variety/%s: one positive weight per picture" % r["id"])
        for n in r["pictures"] + r.get("details", []) + list(r.get("green", {}).values()):
            if not any(os.path.exists(os.path.join(ROOT, "art", d, n + ".png")) for d in ("final", "placeholder")):
                problems.append("art_variety/%s: no picture %s" % (r["id"], n))
    for r in data.get("structures", {}).values():
        inside = r.get("interior")
        if not inside:
            continue
        names = [inside[k] for k in ("floor", "wall", "wall_base", "trim") if k in inside]
        names += [d["sprite"] for d in inside.get("decor", []) + inside.get("rugs", []) + inside["furniture"]]
        for n in names:
            if not any(os.path.exists(os.path.join(ROOT, "art", d, n + ".png")) for d in ("final", "placeholder")):
                problems.append("structures/%s interior: no picture %s" % (r["id"], n))
        w, h = inside["size"]
        wh = inside.get("wall_height", 1)
        for f in inside["furniture"]:
            x, y = f["pos"]
            fw, fh = f["size"]
            if f["kind"] == "exit":
                if not (y == h - 1 and 0 < x < w - 1):
                    problems.append("structures/%s interior: the door must be in the bottom border" % r["id"])
            elif x < 1 or y < wh or x + fw > w - 1 or y + fh > h - 1:
                problems.append("structures/%s interior: %s is outside the floor" % (r["id"], f["id"]))
    for r in data.get("foods", {}).values():
        ref("items", r["item"], "foods/%s" % r["id"])
    for r in data.get("weather_types", {}).values():
        ref("text", r["name"], "weather_types/%s" % r["id"])
    weather_ids = set(data.get("weather_types", {}))
    for r in data.get("weather_odds", {}).values():
        for w in r["odds"]:
            ref("weather_types", w, "weather_odds/%s" % r["id"])
        missing = weather_ids - set(r["odds"])
        if missing:
            problems.append("weather_odds/%s lacks %s" % (r["id"], sorted(missing)))
        if abs(sum(r["odds"].values()) - 100) > 0.001:
            problems.append("weather_odds/%s does not add up to 100" % r["id"])
    for r in data.get("structures", {}).values():
        ref("text", r["name"], "structures/%s" % r["id"])
        for st in r["repair_steps"]:
            ref("text", st["name"], "structures/%s step %s" % (r["id"], st["id"]))
            for m in st["materials"]:
                ref("items", m, "structures/%s step %s" % (r["id"], st["id"]))
        for s in r.get("shelf_stock", []) + r.get("found_supplies", []):
            ref("items", s["item"], "structures/%s supplies" % r["id"])
        if "repair_tool" in r:
            ref("items", r["repair_tool"], "structures/%s repair_tool" % r["id"])
    for r in data.get("landmarks", {}).values():
        ref("text", r["name"], "landmarks/%s" % r["id"])
        ref("structures", r["id"], "landmarks/%s" % r["id"]) if r["kind"] == "cabin" else None

    for r in data.get("spoiler_finds", {}).values():
        ref("text", r["text"], "spoiler_finds/%s" % r["id"])
        for g in r.get("gives", []):
            ref("items", g["item"], "spoiler_finds/%s gives" % r["id"])
        if "item" in r:
            ref("items", r["item"], "spoiler_finds/%s item" % r["id"])
    for r in data.get("notes", {}).values():
        ref("text", r["text"], "notes/%s" % r["id"])
        ref("structures", r["at"], "notes/%s at" % r["id"])
        ref("structures", r["needs_open"], "notes/%s needs_open" % r["id"])
        for lm in r["rumors"]:
            ref("landmarks", lm, "notes/%s rumors" % r["id"])
    # Phase 3: the park.
    def pic(n, where):
        if not any(os.path.exists(os.path.join(ROOT, "art", d, n + ".png")) for d in ("final", "placeholder")):
            problems.append("%s: no picture %s" % (where, n))
    for r in data.get("facilities", {}).values():
        ref("text", r["name"], "facilities/%s name" % r["id"])
        pic(r["sprite"], "facilities/%s" % r["id"])
        if "sprite_badger" in r:
            pic(r["sprite_badger"], "facilities/%s" % r["id"])
    for t in ("pads", "spoiler_pads"):
        for r in data.get(t, {}).values():
            ref("facilities", r["facility"], "%s/%s facility" % (t, r["id"]))
            if r["site"] != "gate":
                ref("sites", r["site"], "%s/%s site" % (t, r["id"]))
    for r in data.get("placeables", {}).values():
        ref("items", r["item"], "placeables/%s item" % r["id"])
        for k in ("sprite", "sprite_full", "sprite_tipped", "sprite_lit"):
            if k in r:
                pic(r[k], "placeables/%s" % r["id"])
    for r in data.get("catalog", {}).values():
        ref("text", r["name"], "catalog/%s name" % r["id"])
        if r["kind"] == "kit":
            ref("facilities", r["facility"], "catalog/%s facility" % r["id"])
        else:
            ref("items", r["item"], "catalog/%s item" % r["id"])
        if int(r["price"]) <= 0:
            problems.append("catalog/%s: needs a price" % r["id"])
    for r in data.get("income_sources", {}).values():
        ref("text", r["name"], "income_sources/%s name" % r["id"])
    for r in data.get("visitor_types", {}).values():
        ref("text", r["name"], "visitor_types/%s name" % r["id"])
    for r in data.get("staff_roles", {}).values():
        ref("text", r["name"], "staff_roles/%s name" % r["id"])
    for r in data.get("staff_people", {}).values():
        for k in ("name", "line", "goodbye"):
            ref("text", r[k], "staff_people/%s %s" % (r["id"], k))
        ref("staff_roles", r["suits"], "staff_people/%s suits" % r["id"])
    for t in ("badger_mischief", "suggestion_cards", "chief_letters", "spoiler_cards"):
        for r in data.get(t, {}).values():
            ref("text", r["text"], "%s/%s text" % (t, r["id"]))
    for r in data.get("items", {}).values():
        if r.get("kind") == "gift" and int(r.get("sell", 0)) <= 0:
            problems.append("items/%s: a gift good needs a selling price" % r["id"])

    for r in data.get("sites", {}).values():
        ref("text", r["name"], "sites/%s" % r["id"])
        if r["structure"] != "":
            ref("structures", r["structure"], "sites/%s structure" % r["id"])
        elif "spot" not in r:
            problems.append("sites/%s: a site with no building needs a spot" % r["id"])
        ref("landmarks", r["landmark"], "sites/%s landmark" % r["id"])
    items = data.get("items", {})

    def pic(name, where):
        if not any(os.path.exists(os.path.join(ROOT, "art", d, name + ".png")) for d in ("final", "placeholder")):
            problems.append("%s: no picture %s" % (where, name))

    def effects(list_, where):
        for e in list_:
            if "key" not in e or sum(op in e for op in ("set", "add", "mult")) != 1:
                problems.append("%s: an effect needs a key and exactly one of set, add or mult" % where)

    for r in data.get("recipes", {}).values():
        ref("text", r["name"], "recipes/%s" % r["id"])
        for m in r["inputs"]:
            ref("items", m, "recipes/%s inputs" % r["id"])
        if r["station"] not in ("anywhere", "workbench", "fire"):
            problems.append("recipes/%s: station must be anywhere, workbench or fire" % r["id"])
        if r.get("learned") not in ("start", "skill", "idea", "garden", "card", "book", "person", "job", "letter"):
            problems.append("recipes/%s: learned must be start, skill, idea, garden, card, book, person, job or letter" % r["id"])
        if "tool" in r:
            ref("items", r["tool"], "recipes/%s tool" % r["id"])
        if "refit" in r:
            if not any(i.get("family") == r["refit"] for i in items.values()):
                problems.append("recipes/%s: no tool of family %s" % (r["id"], r["refit"]))
            if not any(v["recipe"] == r["id"] for v in data.get("magic_variants", {}).values()):
                problems.append("recipes/%s: a refit needs a magic_variants row" % r["id"])
        elif "item" in r["result"]:
            ref("items", r["result"]["item"], "recipes/%s result" % r["id"])
        elif r["result"].get("effect") not in ("pack_frame", "carve_sign"):
            problems.append("recipes/%s: result needs an item, the pack_frame effect or carve_sign" % r["id"])
    for r in data.get("magic_variants", {}).values():
        ref("recipes", r["recipe"], "magic_variants/%s recipe" % r["id"])
        ref("items", r["ingredient"], "magic_variants/%s ingredient" % r["id"])
        ref("items", r["result"], "magic_variants/%s result" % r["id"])
        if items.get(r["ingredient"], {}).get("kind") != "magic":
            problems.append("magic_variants/%s: %s is not a magical ingredient" % (r["id"], r["ingredient"]))
    taught = set()
    for r in data.get("ideas", {}).values():
        if "item" in r:
            ref("items", r["item"], "ideas/%s item" % r["id"])
        elif r.get("trigger") not in ("gift_shelf",):
            problems.append("ideas/%s: needs an item or a known trigger" % r["id"])
        ref("text", r["text"], "ideas/%s text" % r["id"])
        for rid in r["recipes"]:
            ref("recipes", rid, "ideas/%s recipes" % r["id"])
            taught.add(rid)
    seasons = {"spring", "summer", "autumn", "winter"}
    for r in data.get("forage", {}).values():
        ref("items", r["item"], "forage/%s item" % r["id"])
        src = r.get("source", "ground")
        if src not in ("ground", "object", "buried"):
            problems.append("forage/%s: source must be ground, object or buried" % r["id"])
        if src == "ground":
            pic(r["sprite"], "forage/%s" % r["id"])
        if "overlay" in r:
            pic(r["overlay"], "forage/%s overlay" % r["id"])
        if not set(r["seasons"]) <= seasons or not r["seasons"]:
            problems.append("forage/%s: seasons must be some of %s" % (r["id"], sorted(seasons)))
        if r.get("magic"):
            if items.get(r["item"], {}).get("kind") != "magic":
                problems.append("forage/%s: a magic row must give a magical ingredient" % r["id"])
            if r["id"] not in data.get("spoiler_magic", {}):
                problems.append("forage/%s: a magic row needs its places in spoiler_magic" % r["id"])
            ref("text", "find_" + r["item"], "forage/%s find" % r["id"])
        elif src == "ground":
            for k in ("where", "chance", "active_share", "bake_share"):
                if k not in r:
                    problems.append("forage/%s: a ground row needs %s" % (r["id"], k))
        elif src == "object" and not ("objects" in r and "refresh" in r):
            problems.append("forage/%s: an object row needs objects and refresh" % r["id"])
    for r in data.get("skills", {}).values():
        ref("text", r["name"], "skills/%s" % r["id"])
        for p in r["perks"]:
            ref("text", p["text"], "skills/%s perk %d" % (r["id"], p["level"]))
            effects(p.get("effects", []), "skills/%s perk %d" % (r["id"], p["level"]))
            for rid in p.get("recipes", []):
                ref("recipes", rid, "skills/%s perk %d" % (r["id"], p["level"]))
                taught.add(rid)
        n = sum(1 for sp in data.get("specialties", {}).values() if sp["skill"] == r["id"])
        if n != 2:
            problems.append("skills/%s: two specialties, found %d" % (r["id"], n))
    for r in data.get("specialties", {}).values():
        ref("skills", r["skill"], "specialties/%s" % r["id"])
        ref("text", r["name"], "specialties/%s" % r["id"])
        ref("text", r["desc"], "specialties/%s desc" % r["id"])
        effects(r["effects"], "specialties/%s" % r["id"])
    # Recipe cards are sold at the shops (0.9.6); garden recipes are learned
    # by harvesting a crop they use (scripts/game/garden.gd).
    for t in ("shops", "crops"):
        if t not in data:
            with open(os.path.join(CONTENT, t + ".json"), encoding="utf-8") as f:
                data[t] = {r["id"]: r for r in json.load(f)["rows"]}
    for shop in data["shops"].values():
        for row in shop.get("sells", []):
            if "learn" in row:
                taught.add(row["learn"])
    # First Days: a job's reward teaches a recipe (the park sign).
    with open(os.path.join(CONTENT, "jobs.json"), encoding="utf-8") as f:
        for j in json.load(f)["rows"]:
            for rw in j.get("rewards", []):
                if rw.get("kind") == "recipe":
                    taught.add(rw["recipe"])
    crops = {c.get("item", c["id"]) for c in data["crops"].values()}
    for r in data.get("recipes", {}).values():
        if r["learned"] == "garden" and any(m in crops for m in r["inputs"]):
            taught.add(r["id"])
    # Phase 7b: the ranger's own cookbooks teach a recipe; townsfolk teach
    # theirs at a few hearts (scripts/needs/pastimes.gd).
    with open(os.path.join(CONTENT, "ranger_books.json"), encoding="utf-8") as f:
        for b in json.load(f)["rows"]:
            if b.get("teaches"):
                taught.add(b["teaches"])
    with open(os.path.join(CONTENT, "townsfolk.json"), encoding="utf-8") as f:
        people = {r["id"] for r in json.load(f)["rows"]}
    for r in data.get("recipes", {}).values():
        if r["learned"] == "person" and r.get("teacher") in people:
            taught.add(r["id"])
        if r["learned"] == "book" and r["id"] not in taught:
            problems.append("recipes/%s: learned from a book, but no book teaches it" % r["id"])
    # More Food (0.10.21): the family's recipe card comes in a parcel, one
    # recipe a letter (scripts/needs/people.gd, _family_parcel).
    for rid in ("pancakes", "chicken_noodle_soup", "potato_hash"):
        if rid in data.get("recipes", {}):
            taught.add(rid)
    for r in data.get("recipes", {}).values():
        if r["learned"] == "letter" and r["id"] not in ("pancakes", "chicken_noodle_soup", "potato_hash"):
            problems.append("recipes/%s: learned by letter, but only the family parcel teaches by letter" % r["id"])
    for r in data.get("recipes", {}).values():
        if r["learned"] != "start" and r["id"] not in taught:
            problems.append("recipes/%s: learned by %s, but nothing teaches it" % (r["id"], r["learned"]))
    for r in items.values():
        if "family" in r and r["family"] not in items:
            problems.append("items/%s: family %s is not an item" % (r["id"], r["family"]))
        # A food with no foods row is a box that opens or a staple for
        # cooking (scripts/game/food.gd, before_eat): it must do one of those.
        if r["kind"] == "food" and r["id"] not in data.get("foods", {}) and "opens" not in r \
                and not any(r["id"] in rc["inputs"] for rc in data.get("recipes", {}).values()):
            problems.append("items/%s: a food needs a foods row, something it opens into, or a recipe that uses it" % r["id"])
        if r["kind"] == "placeable" and "sprite" in r:
            pic(r["sprite"], "items/%s" % r["id"])
        pic(r["icon"], "items/%s icon" % r["id"])
    for r in data.get("items", {}).values():
        for m in r.get("covers", {}):
            ref("items", m, "items/%s covers" % r["id"])
    for r in data.get("obstacles", {}).values():
        ref("text", r["name"], "obstacles/%s" % r["id"])
        ref("items", r["tool"], "obstacles/%s tool" % r["id"])
    # Jobs: every name, note and step label is text; every type, giver,
    # reward kind and step kind is a real row; handy things are items.
    texts_all = dict(data.get("text", {}))
    texts_all.update(data.get("spoiler_text", {}))
    for table in ("jobs", "spoiler_jobs", "town_favors"):
        for r in data.get(table, {}).values():
            if table == "town_favors":
                ref("townsfolk", r["from"], "town_favors/%s from" % r["id"])
                for st in r["steps"]:
                    for k in ("person",):
                        if k in st:
                            ref("townsfolk", st[k], "town_favors/%s step" % r["id"])
                    if "item" in st:
                        ref("items", st["item"], "town_favors/%s step" % r["id"])
                for rw in r["rewards"]:
                    if rw["kind"] == "friendship":
                        ref("townsfolk", rw["person"], "town_favors/%s reward" % r["id"])
                    if rw["kind"] == "recipe":
                        ref("recipes", rw["recipe"], "town_favors/%s reward" % r["id"])
            for k in ("name", "note"):
                if r[k] not in texts_all:
                    problems.append("%s/%s: no text %s" % (table, r["id"], r[k]))
            ref("job_types", r["type"], "%s/%s type" % (table, r["id"]))
            ref("givers", r.get("giver", data["job_types"][r["type"]]["giver"]) if r["type"] in data.get("job_types", {}) else r["type"], "%s/%s giver" % (table, r["id"]))
            for it in r.get("handy", []):
                ref("items", it, "%s/%s handy" % (table, r["id"]))
            for st in r["steps"]:
                ref("job_steps", st["kind"], "%s/%s step" % (table, r["id"]))
                if st["label"] not in texts_all:
                    problems.append("%s/%s: no text %s" % (table, r["id"], st["label"]))
                for how in ([st["how"], st["how"] + "_brief"] if "how" in st else []):
                    if how not in texts_all:
                        problems.append("%s/%s: no text %s" % (table, r["id"], how))
            for rw in r["rewards"]:
                ref("rewards", rw["kind"], "%s/%s reward" % (table, r["id"]))
                if rw["kind"] == "job" and rw["job"] not in data.get("jobs", {}):
                    problems.append("%s/%s: reward job %s is not a job" % (table, r["id"], rw["job"]))
                if rw["kind"] == "xp":
                    ref("skills", rw["skill"], "%s/%s reward" % (table, r["id"]))
            if r.get("more") and r["more"] not in data.get("spoiler_more", {}):
                problems.append("%s/%s: no something more %s" % (table, r["id"], r["more"]))
    for r in data.get("job_templates", {}).values():
        if r["name"] not in texts_all:
            problems.append("job_templates/%s: no text %s" % (r["id"], r["name"]))
        for n in r["notes"]:
            if n not in texts_all:
                problems.append("job_templates/%s: no text %s" % (r["id"], n))
        for st in r["steps"]:
            ref("job_steps", st["kind"], "job_templates/%s step" % r["id"])
    for r in data.get("noticeables", {}).values():
        if r["job"] not in data.get("spoiler_jobs", {}):
            problems.append("noticeables/%s: no job %s" % (r["id"], r["job"]))
    for r in data.get("structures", {}).values():
        for s in r.get("starting_chest", []):
            ref("items", s["item"], "structures/%s starting_chest" % r["id"])
    for r in data.get("landmarks", {}).values():
        if "hint" in r:
            ref("text", r["hint"]["text"], "landmarks/%s hint" % r["id"])

    # Phase 4, step 5: shops, their rooms and the library's books.
    for r in data.get("shops", {}).values():
        if r["id"] not in data.get("town_places", {}):
            problems.append("shops/%s: not a town place" % r["id"])
        for it in r.get("sells", []):
            ref("items", it["item"], "shops/%s sells" % r["id"])
            if it.get("here") and it["item"] not in data.get("foods", {}):
                problems.append("shops/%s: %s is eaten here but is not a food" % (r["id"], it["item"]))
        for it in r.get("buys", {}).get("prices", {}):
            ref("items", it, "shops/%s buys" % r["id"])
        if r["id"] not in data.get("town_interiors", {}):
            problems.append("shops/%s: no room in town_interiors" % r["id"])
    for r in data.get("town_interiors", {}).values():
        if r["id"] not in data.get("town_places", {}):
            problems.append("town_interiors/%s: not a town place" % r["id"])
    for r in data.get("books", {}).values():
        if r.get("teaches"):
            ref("recipes", r["teaches"], "books/%s teaches" % r["id"])

    # Every text id named in GDScript code must exist in the text table.
    import re
    pat = re.compile(r'text\("([a-z0-9_]+)"\s*[,)]')
    for dirpath, _, files in os.walk(os.path.join(ROOT, "scripts")):
        for fn in files:
            if fn.endswith(".gd"):
                with open(os.path.join(dirpath, fn), encoding="utf-8") as f:
                    for m in pat.finditer(f.read()):
                        ref("text", m.group(1), "scripts/%s" % fn)

    with open(RULES, encoding="utf-8") as f:
        rules = json.load(f)
    problems += rule_problems(rules, data)
    problems += story_problems(data)
    problems += message_problems(data.get("text", {}), said_ids())
    with open(HEADS, encoding="utf-8") as f:
        heads = set(json.load(f)["heads"])
    problems += rules_condition_problems(rules, data, heads)
    with open(os.path.join(ROOT, "data", "tuning", "tuning.json"), encoding="utf-8") as f:
        problems += ["tuning town.opens_when: %s" % p for p in condition_problems(json.load(f)["town"]["opens_when"], heads)]
    with open(VERBS, encoding="utf-8") as f:
        verbs = json.load(f)["verbs"]
    problems += rules_action_problems(rules, data, verbs)
    n_act = sum(1 for t in rules for f in rules[t].values() if f.get("actions"))
    n_cond = sum(1 for t in rules for f in rules[t].values() if f.get("condition") or f.get("condition_in"))
    for t in sorted(set(rules) - set(data)):
        problems.append("tools/content_rules.json has a rule for %s, which is not a table" % t)
    if problems:
        for p in problems:
            print("DATA PROBLEM:", p)
        sys.exit(1)
    print("data check passed: %d of %d tables checked by their rules, %d rows, %d condition fields and %d action fields parsed" % (len(set(rules) & set(data)), len(data), sum(len(v) for v in data.values()), n_cond, n_act))


if __name__ == "__main__":
    main()
