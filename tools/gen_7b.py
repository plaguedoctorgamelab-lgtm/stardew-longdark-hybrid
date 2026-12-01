"""Writes Phase 7b's content from tools/lines_7b.py:
- data/content/wellbeing_activities.json, ranger_books.json, hobbies.json,
  reader_tastes.json (new tables);
- the new items, foods, recipes, shop stock, the free library box and its
  text (added once; running again changes nothing);
- the lines, by running tools/gen_7a_lines.py (which merges lines_7b).

Run: python -I tools/gen_7b.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lines_7b as L  # noqa: E402

ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.3"


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")


def table(name, note, rows):
    save(name, {"note": note, "rows": rows})


def add_rows(name, rows):
    d = load(name)
    have = {r["id"] for r in d["rows"]}
    n = 0
    for r in rows:
        if r["id"] not in have:
            d["rows"].append(dict(r, _7b=TAG))
            n += 1
    save(name, d)
    return n


def main():
    table("wellbeing_activities", "Phase 7b's quiet activities (passing time). threads: each thread's lift for a full day's worth; full: minutes for that (more adds nothing). places: where it can be done. vignettes: place -> picture ('any' for the rest). Written by tools/gen_7b.py (and 7c's from tools/lines_7c.py).", L.ACTIVITIES + __import__("lines_7c").ACTIVITIES)
    books = []
    for bid, title, genre, chapters, reflection, skill, teaches in L.BOOKS:
        r = {"id": bid, "title": title, "genre": genre, "chapters": chapters, "reflection": reflection, "item": "book_" + bid}
        if skill:
            r["skill"] = skill
        if teaches:
            r["teaches"] = teaches
        books.append(r)
    table("ranger_books", "Phase 7b: the ranger's own books, all invented. Read a chapter an hour; finishing gives the reflection. skill: helps that skill once; teaches: a recipe. Written by tools/gen_7b.py.", books)
    table("hobbies", "Phase 7b: hobbies found by trying (no levels). person: the word the journal uses. Written by tools/gen_7b.py.",
          [{"id": h, "person": L.HOBBY_PEOPLE[h]} for h in L.HOBBIES])
    table("reader_tastes", "Phase 7b: the kinds of book each townsperson loves, and how they let it slip. Written by tools/gen_7b.py.",
          [{"id": p, "loves": loves, "line": line} for p, (loves, line) in L.TASTES.items()])

    items, foods, recipes, text, sells = [], [], [], [], {"grocery": [], "outfitters": []}
    for b in books:
        items.append({"id": b["item"], "name": "item_" + b["item"], "kind": "book", "stack": 1, "icon": "item_book_" + b["genre"], "sell": 0})
        text.append({"id": "item_" + b["item"], "text": b["title"]})
        text.append({"id": "item_desc_" + b["item"], "text": "A %s, read a chapter at a sitting (T). Lend it to someone who'd love it." % L.GENRE_WORDS[b["genre"]]})
        sells["grocery"].append({"item": b["item"], "price": 14})
    for hid, name, price in [("sketchbook", "Sketchbook", 18), ("bird_list", "Bird list", 6), ("star_chart", "Star chart", 12)]:
        items.append({"id": hid, "name": "item_" + hid, "kind": "tool", "stack": 1, "icon": "item_" + hid, "sell": 0})
        text.append({"id": "item_" + hid, "text": name})
        text.append({"id": "item_desc_" + hid, "text": L.HOBBY_ITEM_DESC[hid]})
        sells["outfitters"].append({"item": hid, "price": price})
    for rid, inputs, energy, warmth, meal, teacher in L.NEW_RECIPES:
        items.append({"id": rid, "name": "item_" + rid, "kind": "food", "stack": 10, "icon": "item_" + rid})
        f = {"id": rid, "item": rid, "energy": energy, "warmth": warmth, "cooked": True}
        if meal:
            f["meal"] = True
        foods.append(f)
        recipes.append({"id": rid, "name": "recipe_" + rid, "station": "fire", "inputs": inputs, "result": {"item": rid, "count": 1}, "learned": "book" if teacher.startswith("book:") else "person", "teacher": teacher.split(":")[1]})
        text.append({"id": "item_" + rid, "text": L.RECIPE_NAMES[rid]})
        text.append({"id": "recipe_" + rid, "text": L.RECIPE_NAMES[rid]})
        text.append({"id": "recipe_use_" + rid, "text": L.RECIPE_USES[rid]})
    for person, line in L.TEACH_LINES.items():
        text.append({"id": "wb_teach_" + person, "text": line})
    # The little free library box: made at a workbench, put up by a campground.
    items.append({"id": "free_library", "name": "item_free_library", "kind": "park_thing", "stack": 2, "icon": "obj_free_library"})
    text.append({"id": "item_free_library", "text": "Little free library"})
    text.append({"id": "item_desc_free_library", "text": "Put it up by a campground. Visitors leave books in it, and swap them."})
    text.append({"id": "kind_book", "text": "Book"})
    text.append({"id": "recipe_free_library", "text": "Little free library"})
    text.append({"id": "recipe_use_free_library", "text": "A book box for a campground: visitors swap books"})
    recipes.append({"id": "free_library", "name": "recipe_free_library", "station": "workbench", "inputs": {"planks": 2, "nails": 2}, "result": {"item": "free_library", "count": 1}, "learned": "start"})
    for genre, word in L.GENRE_WORDS.items():
        text.append({"id": "wb_genre_" + genre, "text": word})
    for page, title, words in L.HANDBOOK:
        text.append({"id": "wb_hb_%s_title" % page, "text": title})
        text.append({"id": "wb_hb_%s_text" % page, "text": words})
    n = add_rows("items", items) + add_rows("foods", foods) + add_rows("recipes", recipes) + add_rows("text", text)
    n += add_rows("placeables", [{"id": "free_library", "item": "free_library", "sprite": "obj_free_library", "effect": "library", "solid": True}])
    shops = load("shops")
    for r in shops["rows"]:
        have = {s["item"] for s in r["sells"]}
        for s in sells.get(r["id"], []):
            if s["item"] not in have:
                r["sells"].append(s)
                n += 1
    save("shops", shops)
    print("added %d rows" % n)
    subprocess.run([sys.executable, "-I", os.path.join(HERE, "gen_7a_lines.py")], check=True)


if __name__ == "__main__":
    main()
