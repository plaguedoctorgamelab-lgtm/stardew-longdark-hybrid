"""Writes Phase 7c's content from tools/lines_7c.py:
- data/content/people_kindness.json (the surprise kindnesses; spoiler);
- data/content/ranger_letters.json (the Chief's and family letters; spoiler);
- the new items, foods and text (added once);
- then tools/gen_7b.py, which writes the activities and, through
  gen_7a_lines.py, the lines and quotes.

Run: python -I tools/gen_7c.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lines_7c as L  # noqa: E402
from gen_7b import add_rows, table  # noqa: E402

TAG = "0.10.5"

# New things to hold: (id, name, kind, food row or None, description)
THINGS = [
    ("loaf", "Loaf of bread", "food", {"energy": 45, "warmth": 0}, "A round loaf. Good with anything."),
    ("jam_jar", "Jar of jam", "food", {"energy": 30, "warmth": 0}, "Homemade, with a gingham lid."),
    ("cookies_note", "Plate of cookies", "food", {"energy": 35, "warmth": 0}, "Under a cloth, with a note."),
    ("cocoa_tin", "Tin of cocoa", "food", {"energy": 10, "warmth": 30}, "The good kind. Makes a mug of something warm."),
    ("wildflower_bunch", "Bunch of wildflowers", "keepsake", None, "Tied with string. Somebody thought of you."),
    ("knitted_scarf", "Knitted scarf", "keepsake", None, "Striped, warm, and made for you."),
    ("knitted_hat", "Knitted hat", "keepsake", None, "With a bobble. Made with love, if not with symmetry."),
    ("wool_socks", "Wool socks", "keepsake", None, "Thick and warm. You'll be glad of them."),
    ("walking_stick", "Walking stick", "keepsake", None, "Carved by hand. It wants walking with."),
    ("thank_you_card", "Thank-you card", "keepsake", None, "From a visitor, with a tent drawn on the front."),
    ("recipe_card_family", "Family recipe card", "keepsake", None, "Grandma's handwriting, and a historic stain."),
    ("birthday_card", "Birthday card", "keepsake", None, "With a little cake on the front."),
    ("letter_home", "Letter from home", "keepsake", None, "Mom and Dad's handwriting. Read and reread."),
]


def main():
    rows = []
    for person, ks in L.KINDNESS.items():
        for i, (kind, item, count, note, notice, season) in enumerate(ks):
            r = {"id": "%s_%d" % (person, i + 1), "person": person, "kind": kind, "note": note, "spoiler": True}
            if item:
                r["item"] = item
                r["count"] = count
            if notice:
                r["notice"] = True
            if season:
                r["season"] = season
            rows.append(r)
        rows.append({"id": person + "_invite", "person": person, "kind": "invite", "invite": L.INVITES[person], "spoiler": True})
    table("people_kindness", "Phase 7c: the surprise kindnesses, person by person (spoiler: never sampled). kind: porch, made, passing, invite. notice: only when they've noticed the ranger is low. Written by tools/gen_7c.py.", rows)
    letters = []
    for k, texts in L.CHIEF.items():
        for i, t in enumerate(texts):
            r = {"id": "chief_%s_%d" % (k, i + 1), "from": "chief", "kind": k, "text": t, "spoiler": True}
            if k == "parcel":
                r["items"] = L.CHIEF_PARCEL_ITEMS[i]
            letters.append(r)
    for k in ("season", "birthday"):
        for i, t in enumerate(L.FAMILY[k]):
            letters.append({"id": "family_%s_%d" % (k, i + 1), "from": "family", "kind": k, "text": t, "spoiler": True})
    for k, t in L.FAMILY["news"].items():
        letters.append({"id": "family_news_" + k, "from": "family", "kind": "news", "news": k, "text": t, "spoiler": True})
    for i, (item, t) in enumerate(L.FAMILY["parcel"]):
        letters.append({"id": "family_parcel_%d" % (i + 1), "from": "family", "kind": "parcel", "items": [item], "text": t, "spoiler": True})
    for k, texts in L.YEAR.items():
        for i, t in enumerate(texts):
            letters.append({"id": "year_%s_%d" % (k, i + 1), "from": "chief", "kind": "year_" + k, "text": t, "spoiler": True})
    table("ranger_letters", "Phase 7c: letters from the Chief and from home, and the yearly review's new section (spoiler: never sampled). Written by tools/gen_7c.py.", letters)

    items, foods, text = [], [], []
    for iid, name, kind, food, desc in THINGS:
        items.append({"id": iid, "name": "item_" + iid, "kind": kind, "stack": 5, "icon": "item_" + iid})
        text.append({"id": "item_" + iid, "text": name})
        text.append({"id": "item_desc_" + iid, "text": desc})
        if food:
            foods.append(dict({"id": iid, "item": iid}, **food))
    text.append({"id": "kind_keepsake", "text": "Keepsake"})
    text.append({"id": "chief_sign", "text": L.CHIEF_SIGN})
    text.append({"id": "family_sign", "text": L.FAMILY_SIGN})
    for aid, (phrase, aim) in L.PHRASES.items():
        text.append({"id": "pt_phrase_" + aid, "text": phrase})
        text.append({"id": "pt_aim_" + aid, "text": aim})
    for k in L.INVITE_KINDS:
        text.append({"id": "pt_invite_" + k, "text": {"supper": "Supper with {name}", "cards": "Cards with {name}", "walk": "A walk with {name}",
                     "fishing": "Fishing with {name}", "stars": "Shooting stars with {name}", "picnic": "A picnic with {name}"}[k]})
    for k, v in {"pt_book_club": "The book club, on the green", "pt_have_friend_over": "Have {name} over", "pt_pet_play": "Play with {pet}",
                 "pt_pet_walk": "Walk {pet}", "pt_write_home": "Write home", "pt_invite": "An invitation",
                 "pt_why_pet": "no pet yet", "pt_why_dog": "needs a dog", "pt_why_friend": "a good friend first",
                 "pt_left_gift": "You leave the {item} on {name}'s step.", "pt_porch_gift": "There's something on the porch.",
                 "pt_porch_take": "From {name}:", "pt_letter_home": "A letter from home is on the desk.",
                 "pt_wrote_home": "You write home, and seal the envelope.",
                 "wb_season_title": "A new season", "wb_season_last": "Last season", "wb_season_aim": "Something I'd like to do more of this season:",
                 "wb_season_none": "Nothing in particular", "wb_year_title": "The ranger's year", "wb_btn_season_done": "Begin",
                 "wb_memory_try": "Pass some time (T)"}.items():
        text.append({"id": k, "text": v})
    n = add_rows("items", items) + add_rows("foods", foods) + add_rows("text", text)
    print("added %d rows" % n)
    subprocess.run([sys.executable, "-I", os.path.join(HERE, "gen_7b.py")], check=True)


if __name__ == "__main__":
    main()
