"""Checks the Ranger Wiki built by tools/gen_wiki.py (docs/Ranger Wiki Spec.md, Tests).

1. Coverage: every row of the content files below has a page or a list row.
2. No leaks: nothing from a spoiler shows outside a spoiler block.
3. Links: every link inside the wiki points to a page that exists.
4. Notes: every key in docs/wiki_notes.json is a real page.

Run: python tools/check_wiki.py [--build]   (exit code 1 on any failure)
"""
import html
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WIKI = os.path.join(ROOT, "wiki")
CONTENT = os.path.join(ROOT, "data", "content")

# Content files that need a page or a list row. Everything else in data/content
# is lines, tuning or engine data, listed in IGNORED so a new file is noticed.
COVERED = [
    "items", "foods", "recipes", "crops", "forage", "animals", "creatures", "spoiler_creatures",
    "townsfolk", "shops", "places", "town_places", "sites", "far_sites", "landmarks", "festivals",
    "calendar_events", "job_types", "jobs", "town_favors", "creature_jobs", "spoiler_jobs", "books",
    "ranger_books", "skills", "furniture", "clothing", "home_upgrades", "facilities", "catalog",
    "staff_people", "spoiler_finds", "spoiler_more", "spoiler_year", "spoiler_talk",
    "spoiler_heart_events", "spoiler_magic",
]
IGNORED = {
    "collections",  # the Rocks page: its hints are for the game to give
    "ranger_looks",  # how the ranger can look: chosen in the game, nothing to look up
    "again_lines", "art_variety", "badger_mischief", "balloon_lines", "book_readers", "campfire_lines",
    "chief_letters", "dialogue", "facts", "fallback_lines", "fortune", "gazette", "gift_tastes", "givers",
    "grapevine", "hester_stock_rules", "hobbies", "humdrum_hour", "ideas", "income_sources",
    "introductions", "invitations", "friend_invites", "lab_text", "job_spots", "job_steps", "job_templates",
    "magic_variants", "music", "sounds", "park_regions", "region_sites", "night_finds", "notes", "noticeables", "obstacles", "oddballs", "old_maps",
    "pads", "path_network", "people_kindness", "placeables", "ranger_letters",
    "reader_tastes", "research_folders", "research_topics", "rewards", "routines",
    "specialties", "spend_time", "spoiler_cards", "spoiler_dialogue", "spoiler_first_scenes", "spoiler_stories", "spoiler_job_spots",
    "spoiler_pads", "spoiler_text", "staff_roles", "stories", "structures", "suggestion_cards",
    "talk_people", "text", "topic_answers", "topics", "town_details", "town_interiors", "visitor_questions",
    "visitor_types", "weather_moods", "weather_odds", "weather_types", "weekly_quotes",
    "wellbeing_activities", "wellbeing_lines",
}


# Spoiler-page names the game itself shows openly (item descriptions and park
# job steps mention the sprites), so naming them outside a spoiler is fine.
OPEN_NAMES = {"The sprites", "Earn the sprites' trust"}


def rows(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        r = json.load(f).get("rows", [])
    return r if isinstance(r, list) else [dict(v, id=k) for k, v in r.items()]


def strip_spoilers(text):
    """Removes every <details class="spoiler..."> block, nested ones included."""
    out, i = [], 0
    pat = re.compile(r'<details class="spoiler[^"]*">|</?details\b[^>]*>')
    depth = 0
    for m in pat.finditer(text):
        tag = m.group(0)
        opening = not tag.startswith("</")
        if depth == 0:
            if opening and tag.startswith('<details class="spoiler'):
                out.append(text[i:m.start()])
                depth = 1
            continue
        depth += 1 if opening else -1
        if depth == 0:
            i = m.end()
    if depth == 0:
        out.append(text[i:])
    return "".join(out)


def visible_text(h):
    h = re.sub(r"<script.*?</script>|<style.*?</style>|<title>.*?</title>", " ", h, flags=re.S)
    return html.unescape(re.sub(r"<[^>]+>", " ", h))


def spoiler_strings():
    """Long text found only in spoiler files: lines, scene text, hidden-find texts."""
    out = set()

    def walk(v):
        if isinstance(v, str):
            if len(v) >= 30 and " " in v:
                out.add(v)
        elif isinstance(v, list):
            for x in v:
                walk(x)
        elif isinstance(v, dict):
            for k, x in v.items():
                if k != "note":
                    walk(x)

    for f in os.listdir(CONTENT):
        if f.startswith("spoiler_"):
            walk(rows(f[:-5]))
    return out


def main():
    if "--build" in sys.argv:
        subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gen_wiki.py")], check=True)
    with open(os.path.join(WIKI, "_manifest.json"), encoding="utf-8") as f:
        man = json.load(f)
    pages, cover = man["pages"], man["cover"]
    fails = []

    # 0. every content file is either covered or knowingly ignored
    for f in sorted(os.listdir(CONTENT)):
        n = f[:-5]
        if f.endswith(".json") and n not in COVERED and n not in IGNORED:
            fails.append(f"coverage: data/content/{f} is new; add it to the wiki or to IGNORED in tools/check_wiki.py")

    # 1. coverage
    for name in COVERED:
        for r in rows(name):
            key = f"{name}:{r['id']}"
            target = cover.get(key)
            if not target:
                fails.append(f"coverage: {key} has no page")
            elif target.split("#")[0] not in pages:
                fails.append(f"coverage: {key} points at missing {target}")

    # 2. leaks
    # A spoiler page that shares its title with an open page (a creature job
    # named after its site) gives nothing away by that name.
    sp_titles = {p["title"] for p in pages.values() if p.get("spoiler")} - OPEN_NAMES
    sp_titles -= {p["title"] for p in pages.values() if not p.get("spoiler")}
    open_titles = sorted({p["title"] for p in pages.values() if not p.get("spoiler")}, key=len, reverse=True)
    sp_urls = {u for u, p in pages.items() if p.get("spoiler")}
    sp_text = spoiler_strings()
    texts = {}
    for url, meta in pages.items():
        with open(os.path.join(WIKI, *url.split("/")), encoding="utf-8") as f:
            texts[url] = f.read()
    for url, meta in pages.items():
        if meta.get("spoiler"):
            continue
        shown = strip_spoilers(texts[url])
        for m in re.finditer(r'href="([^"#]+)', shown):
            tgt = os.path.normpath(os.path.join(os.path.dirname(url), m.group(1))).replace(os.sep, "/")
            if tgt in sp_urls:
                fails.append(f"leak: {url} links to spoiler page {tgt} outside a spoiler block")
        vis = visible_text(shown)
        for t in open_titles:
            if t not in sp_titles:
                vis = vis.replace(t, " ")
        for t in sp_titles:
            if len(t) > 3 and re.search(r"(?<![\w'])" + re.escape(t) + r"(?![\w'])", vis):
                fails.append(f"leak: {url} names spoiler page '{t}'")
        for s in sp_text:
            if s in vis:
                fails.append(f"leak: {url} shows spoiler text '{s[:50]}…'")

    # 3. links
    for url, h in texts.items():
        for m in re.finditer(r'(?:href|src)="([^"]+)"', h):
            v = m.group(1).split("#")[0]
            if not v or v.startswith(("/", "http", "mailto:")):
                continue
            tgt = os.path.normpath(os.path.join(WIKI, os.path.dirname(url), v))
            if not os.path.exists(tgt):
                fails.append(f"link: {url} -> {v} is missing")

    # 4. notes
    nf = os.path.join(ROOT, "docs", "wiki_notes.json")
    if os.path.exists(nf):
        with open(nf, encoding="utf-8") as f:
            for k in json.load(f):
                if not k.startswith("_") and k + ".html" not in pages:
                    fails.append(f"notes: docs/wiki_notes.json has '{k}', which is not a page")

    seen = set()
    fails = [x for x in fails if not (x in seen or seen.add(x))]
    for x in fails[:80]:
        print("FAIL", x)
    if len(fails) > 80:
        print(f"... and {len(fails) - 80} more")
    print(f"Ranger Wiki check: {len(pages)} pages, {len(cover)} rows covered, {len(fails)} problems")
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
