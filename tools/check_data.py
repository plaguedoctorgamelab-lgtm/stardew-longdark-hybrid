"""Checks the content tables and tuning file from outside the game.

Confirms every table loads, every id is unique, every reference points at a
real row, and every text id used exists. Exits 1 on any problem.
Run: python tools/check_data.py
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "data", "content")
def table_names(content_dir=None):
    """The tables are the .json files in data/content/, sorted (O1, D8): a new
    table is a new file, with no list to keep. The game reads them the same way
    (ContentDB.table_names in scripts/core/content.gd)."""
    d = content_dir or CONTENT
    return sorted(f[:-5] for f in os.listdir(d) if f.endswith(".json"))


# O1 (M1): while the content pipeline is rebuilt, no table may change by accident.
# The snapshot holds a hash of every content table and the tuning file, taken at
# the start of O1. A piece that moves data in on purpose (piece 4) updates the
# hashes of the tables it names: python -I tools/check_data.py --accept <table> ...
# The snapshot is removed when O1 ends (docs/O1 One Content Pipeline Spec.md).
SNAPSHOT = os.path.join(ROOT, "tests", "fixtures", "o1_content_snapshot.json")


def content_hashes():
    import hashlib
    out = {}
    files = [(f[:-5], os.path.join(CONTENT, f)) for f in os.listdir(CONTENT) if f.endswith(".json")]
    files.append(("tuning", os.path.join(ROOT, "data", "tuning", "tuning.json")))
    for name, path in sorted(files):
        with open(path, encoding="utf-8") as f:
            canon = json.dumps(json.load(f), sort_keys=True, ensure_ascii=False)
        out[name] = hashlib.sha256(canon.encode("utf-8")).hexdigest()[:16]
    return out


def snapshot_problems():
    if not os.path.exists(SNAPSHOT):
        return []
    with open(SNAPSHOT, encoding="utf-8") as f:
        snap = json.load(f)["tables"]
    now = content_hashes()
    out = []
    for t in sorted(set(snap) | set(now)):
        if snap.get(t) != now.get(t):
            what = "is new" if t not in snap else "is gone" if t not in now else "changed"
            out.append("O1 snapshot: table %s %s since the start of O1 (if on purpose: --accept %s)" % (t, what, t))
    return out


def write_snapshot(accept=None):
    now = content_hashes()
    if accept is not None and os.path.exists(SNAPSHOT):
        with open(SNAPSHOT, encoding="utf-8") as f:
            snap = json.load(f)
        for t in accept:
            if t in now:
                snap["tables"][t] = now[t]
            else:
                snap["tables"].pop(t, None)
    else:
        snap = {"note": "O1: hashes of every content table and tuning at the start of O1 (tools/check_data.py). Removed when O1 ends.", "tables": now}
    os.makedirs(os.path.dirname(SNAPSHOT), exist_ok=True)
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump(snap, f, indent=1, sort_keys=True)
        f.write("\n")


def main():
    if "--self-test" in sys.argv:
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            for n in ("text", "o1_new_table"):
                with open(os.path.join(d, n + ".json"), "w", encoding="utf-8") as f:
                    json.dump({"rows": [{"id": "a"}]}, f)
            open(os.path.join(d, "notes.txt"), "w").close()
            ok = table_names(d) == ["o1_new_table", "text"]
        print("data check self-test: %s" % ("passed" if ok else "FAILED: a new table file is not found from the folder"))
        sys.exit(0 if ok else 1)
    if "--snapshot" in sys.argv:
        write_snapshot()
        print("O1 snapshot written: %d tables" % len(content_hashes()))
        return
    if "--accept" in sys.argv:
        names = sys.argv[sys.argv.index("--accept") + 1:]
        write_snapshot(accept=names)
        print("O1 snapshot: accepted %s" % ", ".join(names))
        return
    problems = snapshot_problems()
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
        for n in r["pictures"] + r.get("details", []):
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

    if problems:
        for p in problems:
            print("DATA PROBLEM:", p)
        sys.exit(1)
    print("data check passed: %d tables, %d rows" % (len(data), sum(len(v) for v in data.values())))


if __name__ == "__main__":
    main()
