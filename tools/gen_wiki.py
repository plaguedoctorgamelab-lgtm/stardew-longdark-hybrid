"""Builds the Ranger Wiki: a static HTML reference of everything in the game.

Reads data/content, data/tuning and data/world (never writes to them) and
writes wiki/ (not in git). The tracker serves it at /wiki. Spoilers are
labelled by kind and sit inside <details class="spoiler"> blocks, shut by
default. See docs/Ranger Wiki Spec.md.

Run: python tools/gen_wiki.py            (standard library only)
"""
import html
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "wiki")
ART = os.path.join(ROOT, "art", "final")
CONTENT = os.path.join(ROOT, "data", "content")

SEASONS = ["Spring", "Summer", "Autumn", "Winter"]
SEASON_IX = {s.lower(): i for i, s in enumerate(SEASONS)}
DAYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
DAY_NAMES = {"mon": "Mon", "tue": "Tue", "wed": "Wed", "thu": "Thu", "fri": "Fri", "sat": "Sat", "sun": "Sun",
             "rain": "Rainy days"}


# ---------------------------------------------------------------- data

def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def rows(name):
    r = load(name).get("rows", [])
    return r if isinstance(r, list) else [dict(v, id=k) for k, v in r.items()]


def by_id(name):
    return {r["id"]: r for r in rows(name)}


TEXT = {r["id"]: r.get("text", "") for r in rows("text")}
SPOILER_TEXT = {r["id"]: r.get("text", "") for r in rows("spoiler_text")}
ALLTEXT = dict(TEXT)
ALLTEXT.update(SPOILER_TEXT)


def tx(key, default=None):
    if key in ALLTEXT and ALLTEXT[key]:
        return ALLTEXT[key]
    return default if default is not None else human(key)


def human(s):
    s = re.sub(r"^(item|deco|int|decor)_", "", str(s or ""))
    return s.replace("_", " ").strip().capitalize()


def esc(s):
    return html.escape(str(s), quote=True)


def clock(m):
    m = int(m) % 1440
    h, mm = divmod(m, 60)
    suf = "am" if h < 12 else "pm"
    h12 = h % 12 or 12
    return f"{h12}:{mm:02d} {suf}"


def version():
    with open(os.path.join(ROOT, "project.godot"), encoding="utf-8") as f:
        m = re.search(r'config/version="([^"]+)"', f.read())
    return m.group(1) if m else "?"


ITEMS = by_id("items")
FOODS = {r["item"]: r for r in rows("foods")}
RECIPES = by_id("recipes")
CROPS = by_id("crops")
FORAGE = by_id("forage")
ANIMALS = by_id("animals")
CREATURES = by_id("creatures")
SP_CREATURES = by_id("spoiler_creatures")
CREATURE_JOBS = by_id("creature_jobs")
TOWNSFOLK = by_id("townsfolk")
GIFTS = by_id("gift_tastes")
ROUTINES = by_id("routines")
SHOPS = by_id("shops")
PLACES = by_id("places")


def keeper_of(pid):
    """Who keeps a place: the places table's keepers (O4a a2, T27, the one source)."""
    k = (PLACES.get(pid) or {}).get("keepers") or []
    return k[0] if k else None
TOWN_PLACES = by_id("town_places")
SITES = by_id("sites")
FAR_SITES = by_id("far_sites")
LANDMARKS = by_id("landmarks")
FESTIVALS = by_id("festivals")
CAL_EVENTS = by_id("calendar_events")
JOB_TYPES = by_id("job_types")
JOBS = by_id("jobs")
FAVORS = by_id("town_favors")
SP_JOBS = by_id("spoiler_jobs")
BOOKS = by_id("books")
RANGER_BOOKS = {r["item"]: r for r in rows("ranger_books")}
SKILLS = by_id("skills")
FURNITURE = by_id("furniture")
CLOTHING = by_id("clothing")
UPGRADES = by_id("home_upgrades")
FACILITIES = by_id("facilities")
CATALOG = by_id("catalog")
IDEAS = by_id("ideas")
MAGIC_VARIANTS = by_id("magic_variants")
SPECIALTIES = by_id("specialties")
GIVERS = by_id("givers")
STAFF = by_id("staff_people")
SP_FINDS = by_id("spoiler_finds")
SP_MORE = by_id("spoiler_more")
SP_YEAR = by_id("spoiler_year")
SP_TALK = by_id("spoiler_talk")
SP_HEARTS = by_id("spoiler_heart_events")
SP_DIALOGUE = by_id("spoiler_dialogue")
SP_MAGIC = by_id("spoiler_magic")
with open(os.path.join(ROOT, "data", "tuning", "tuning.json"), encoding="utf-8") as f:
    TUNING = json.load(f)
with open(os.path.join(ROOT, "data", "world", "world.json"), encoding="utf-8") as f:
    WORLD = json.load(f)
with open(os.path.join(ROOT, "data", "world", "forage.json"), encoding="utf-8") as f:
    WORLD_FORAGE = json.load(f)

NOTES_FILE = os.path.join(ROOT, "docs", "wiki_notes.json")
NOTES = {}
if os.path.exists(NOTES_FILE):
    with open(NOTES_FILE, encoding="utf-8") as f:
        NOTES = {k: v for k, v in json.load(f).items() if not k.startswith("_")}


def person_name(pid):
    if pid in TOWNSFOLK:
        return TOWNSFOLK[pid]["name"]
    if pid == "grocer":
        return "Mrs. Ferreira"
    return human(pid)


def place_name(pid):
    p = PLACES.get(pid) or TOWN_PLACES.get(pid)
    if p and p.get("name"):
        return p["name"]
    return human(pid)


# ---------------------------------------------------------------- spoilers

def spoiler_items():
    """Magic ingredients, the refitted tools and anything made from them."""
    sp = {i for i, r in ITEMS.items() if r["kind"] == "magic" or r.get("refit")}
    sp |= set(SP_MAGIC)
    sp |= {r["after"]["gives"] for r in rows("spoiler_stories") if "after" in r}   # what a big story leaves
    sp |= {v["result"] for v in MAGIC_VARIANTS.values()}
    changed = True
    while changed:
        changed = False
        for r in RECIPES.values():
            res = (r.get("result") or {}).get("item")
            if res and res not in sp and any(k in sp for k in (r.get("inputs") or {})):
                sp.add(res)
                changed = True
    return sp


SPOILER_ITEMS = spoiler_items()
FIND_ITEMS = {i for i, r in ITEMS.items() if r.get("find")}


def animal_spoiler(a):
    if a["kind"] == "cousin" or a.get("cousin_of"):
        return "creatures"
    if a["kind"] == "place" and (a.get("when") == "never" or not TEXT.get(a.get("line", ""))):
        return "magic"
    return None


def recipe_spoiler(r):
    res = (r.get("result") or {}).get("item")
    if res in SPOILER_ITEMS or any(k in SPOILER_ITEMS for k in (r.get("inputs") or {})):
        return "magic"
    return None


def site_spoiler(sid):
    # The far bank's sites, magic ones included, are named openly by the
    # game's own jobs, so their pages are not spoilers.
    return None


# ---------------------------------------------------------------- pages

class Page:
    def __init__(self, url, title, kind, spoiler=None, icon=None, frame=None, search=""):
        self.url = url
        self.title = title
        self.kind = kind
        self.spoiler = spoiler
        self.icon = icon
        self.frame = frame
        self.search = search
        self.body = ""


PAGES = {}
COVER = {}   # "file:id" -> url (page or list anchor)


def reg(url, title, kind, spoiler=None, icon=None, frame=None, search=""):
    p = Page(url, title, kind, spoiler, icon, frame, search)
    PAGES[url] = p
    return p


def cover(file, rid, url):
    COVER[f"{file}:{rid}"] = url


def href(from_url, to_url):
    depth = from_url.count("/")
    return "../" * depth + to_url


class Ctx:
    """Rendering context: the page being written and whether we're inside a spoiler block."""

    def __init__(self, url, sp=False):
        self.url = url
        self.sp = sp

    def inside(self):
        return Ctx(self.url, True)


def link(ctx, url, label=None, icon=True):
    p = PAGES.get(url)
    if not p:
        return esc(label or url)
    lab = esc(label or p.title)
    ic = sprite_tag(ctx, p.icon, p.frame, small=True) if icon and p.icon else ""
    a = f'<a href="{href(ctx.url, url)}">{ic}{lab}</a>'
    if p.spoiler and not ctx.sp and not (PAGES.get(ctx.url) and PAGES[ctx.url].spoiler):
        return spoil_inline(p.spoiler, a)
    return a


def spoil_inline(kind, inner):
    return (f'<details class="spoiler inline"><summary>&#9888; Spoiler: {esc(kind)}</summary>'
            f'{inner}</details>')


def spoil_block(kind, inner, title=None):
    t = f" &middot; {esc(title)}" if title else ""
    return (f'<details class="spoiler"><summary>&#9888; Spoiler: {esc(kind)}{t}</summary>'
            f'<div class="sp-body">{inner}</div></details>')


def item_url(iid):
    return f"item/{iid}.html"


def ilink(ctx, iid, label=None, icon=True):
    if iid.startswith("group:"):
        g = iid[6:]
        return f'<a href="{href(ctx.url, "list/items.html")}#{esc(g)}">every {esc(g)} item</a>'
    url = item_url(iid)
    if url in PAGES:
        return link(ctx, url, label, icon)
    return esc(label or tx("item_" + iid, human(iid)))


def plink(ctx, pid):
    url = f"person/{pid}.html"
    return link(ctx, url) if url in PAGES else esc(person_name(pid))


def placelink(ctx, pid):
    url = f"place/{pid}.html"
    return link(ctx, url, icon=False) if url in PAGES else esc(place_name(pid))


def sitelink(ctx, sid):
    url = f"site/{sid}.html"
    return link(ctx, url, icon=False) if url in PAGES else esc(human(sid))


# ---------------------------------------------------------------- pictures

IMG_USED = set()
DIM_CACHE = {}


def png_dim(name):
    if name in DIM_CACHE:
        return DIM_CACHE[name]
    p = os.path.join(ART, name + ".png")
    d = None
    if os.path.exists(p):
        with open(p, "rb") as f:
            b = f.read(24)
        d = struct.unpack(">II", b[16:24])
    DIM_CACHE[name] = d
    return d


def sprite_tag(ctx, name, frame=None, small=False, big=False):
    if not name:
        return ""
    d = png_dim(name)
    if not d:
        return ""
    IMG_USED.add(name)
    w, h = d
    fw, fh = frame or (w, h)
    target = 24 if small else (144 if big else 96)
    scale = max(1, target // max(fw, fh)) if max(fw, fh) <= target else target / max(fw, fh)
    cls = "spr sm" if small else "spr"
    src = href(ctx.url, "img/" + name + ".png")
    if frame and (fw, fh) != (w, h):
        return (f'<span class="{cls}" style="width:{fw*scale:g}px;height:{fh*scale:g}px;'
                f'background-image:url(\'{src}\');background-size:{w*scale:g}px {h*scale:g}px"></span>')
    return f'<img class="{cls}" src="{src}" width="{w*scale:g}" height="{h*scale:g}" alt="">'


def tile_tag(title, small=False):
    c = "tile sm" if small else "tile"
    return f'<span class="{c}">{esc((title or "?")[0].upper())}</span>'


# ---------------------------------------------------------------- shared bits

def infobox(ctx, page, pairs, pic=None):
    rows_html = "".join(f"<tr><th>{esc(k)}</th><td>{v}</td></tr>" for k, v in pairs if v not in (None, "", []))
    pic = pic if pic is not None else (sprite_tag(ctx, page.icon, page.frame, big=True) or tile_tag(page.title))
    return (f'<aside class="infobox"><div class="ib-title">{esc(page.title)}</div>'
            f'<div class="ib-pic">{pic}</div><table>{rows_html}</table></aside>')


def section(title, inner):
    if not inner:
        return ""
    return f"<h2>{esc(title)}</h2>{inner}"


def ul(items):
    items = [i for i in items if i]
    return "<ul>" + "".join(f"<li>{i}</li>" for i in items) + "</ul>" if items else ""


def money(n):
    return f"${n:,}" if isinstance(n, (int, float)) else ""


def seasons_text(ss):
    if not ss:
        return ""
    ss = [s.capitalize() if isinstance(s, str) else SEASONS[s] for s in ss]
    return "All year" if len(ss) == 4 else ", ".join(ss)


def note_html(url):
    key = url[:-5]
    n = NOTES.get(key)
    if not n:
        return ""
    if isinstance(n, str):
        n = {"text": n}
    body = f'<p class="note">{esc(n["text"])}</p>'
    return spoil_block(n["spoiler"], body) if n.get("spoiler") else body


def world_map(ctx, points, label=""):
    if not points or not os.path.exists(os.path.join(OUT, "img", "map.png")):
        return ""
    x0, y0, x1, y1 = WORLD["baked_bounds"]
    W, H = x1 - x0, y1 - y0
    dots = "".join(f'<circle cx="{x - x0:g}" cy="{y - y0:g}" r="9"/>' for x, y in points[:400])
    src = href(ctx.url, "img/map.png")
    return (f'<figure class="map"><svg viewBox="0 0 {W} {H}" role="img">'
            f'<image href="{src}" width="{W}" height="{H}" style="image-rendering:pixelated"/>'
            f'<g class="dots">{dots}</g></svg><figcaption>{esc(label)}</figcaption></figure>')


def scene_html(steps):
    out = []
    for s in steps:
        if not isinstance(s, list) or not s:
            continue
        k = s[0]
        if k == "do" and len(s) > 1:
            out.append(f"<p class='do'>{esc(s[1])}</p>")
        elif k == "say" and len(s) > 2:
            out.append(f"<p class='say'><b>{esc(person_name(s[1]))}:</b> {esc(s[2])}</p>")
        elif k == "choice" and len(s) > 1:
            opts = [o[0] if isinstance(o, list) else str(o) for o in s[1]]
            out.append("<p class='choice'>Choice: " + " / ".join(esc(o) for o in opts) + "</p>")
            for o in s[1]:
                if isinstance(o, list) and len(o) > 1 and isinstance(o[1], list):
                    out.append("<div class='branch'>" + scene_html(o[1]) + "</div>")
    return "".join(out)


# ---------------------------------------------------------------- registry

def register_all():
    # items (everything in the backpack, food and clothing included)
    for iid, r in ITEMS.items():
        sp = None
        if iid in SPOILER_ITEMS:
            sp = "magic"
        elif iid in FIND_ITEMS:
            sp = "hidden finds"
        title = tx(r["name"], human(iid))
        reg(item_url(iid), title, "item", sp, r.get("icon"),
            search=f"{r['kind']} {iid}")
        cover("items", iid, item_url(iid))
    for iid in FOODS:
        cover("foods", FOODS[iid]["id"], item_url(iid))
    for cid, c in CROPS.items():
        cover("crops", cid, item_url(c["item"]))
    for fid, f in FORAGE.items():
        cover("forage", fid, item_url(f["item"]))
    for k, f in FURNITURE.items():
        cover("furniture", k, item_url(k))
    for k in CLOTHING:
        cover("clothing", k, item_url(k))
    for k, b in RANGER_BOOKS.items():
        cover("ranger_books", b["id"], item_url(k))
    for k, c in CATALOG.items():
        cover("catalog", k, item_url(c["item"]) if c.get("item") in ITEMS else "list/catalog.html")
    for k in SP_MAGIC:
        cover("spoiler_magic", k, item_url(k))

    for rid, r in RECIPES.items():
        res = (r.get("result") or {}).get("item")
        icon = ITEMS[res]["icon"] if res in ITEMS else None
        reg(f"recipe/{rid}.html", tx(r["name"], human(rid)), "recipe", recipe_spoiler(r), icon,
            search=f"recipe {r.get('station', '')}")
        cover("recipes", rid, f"recipe/{rid}.html")

    for aid, a in ANIMALS.items():
        if a["kind"] == "place":
            cover("animals", aid, "list/nature.html#nights")
            continue
        fr = a.get("frame")
        reg(f"animal/{aid}.html", tx(a.get("name", ""), human(aid)), "animal", animal_spoiler(a),
            a.get("sprite"), tuple(fr) if fr else None, search=a["kind"])
        cover("animals", aid, f"animal/{aid}.html")

    for cid, c in CREATURES.items():
        an = ANIMALS.get(c.get("animal"), {})
        fr = an.get("frame")
        reg(f"creature/{cid}.html", tx(c["name"], human(cid)), "creature", "creatures",
            an.get("sprite"), tuple(fr) if fr else None, search="creature")
        cover("creatures", cid, f"creature/{cid}.html")
        cover("spoiler_creatures", cid, f"creature/{cid}.html")

    for pid, p in TOWNSFOLK.items():
        reg(f"person/{pid}.html", p["name"], "person", None, p.get("sprite"), (16, 32),
            search=f"townsfolk {p.get('role', '')}")
        cover("townsfolk", pid, f"person/{pid}.html")
    reg("person/grocer.html", "Mrs. Ferreira", "person", None, "npc_grocer", (16, 32),
        search="grocery clerk")

    seen = set()
    for pid, p in list(PLACES.items()) + list(TOWN_PLACES.items()):
        if pid in seen:
            continue
        seen.add(pid)
        if p.get("kind") == "outdoor":
            cover("places", pid, "list/town.html#outdoors")
            continue
        reg(f"place/{pid}.html", place_name(pid), "place", None, None, search=f"town {p.get('kind', '')}")
    for pid in PLACES:
        if PLACES[pid].get("kind") != "outdoor":
            cover("places", pid, f"place/{pid}.html")
    for pid in TOWN_PLACES:
        cover("town_places", pid, f"place/{pid}.html")
    for sid in SHOPS:
        cover("shops", sid, f"place/{sid}.html")

    site_ids = list(SITES) + [k for k in LANDMARKS if k not in SITES and not any(
        s.get("landmark") == k for s in SITES.values())]
    for sid in site_ids:
        s = SITES.get(sid) or {}
        lm = LANDMARKS.get(s.get("landmark", sid), {})
        name = tx(s.get("name") or lm.get("name", ""), human(sid))
        reg(f"site/{sid}.html", name, "site", site_spoiler(sid), None, search="park site")
        if sid in SITES:
            cover("sites", sid, f"site/{sid}.html")
    for lid, lm in LANDMARKS.items():
        owner = next((s for s, r in SITES.items() if r.get("landmark") == lid), lid)
        cover("landmarks", lid, f"site/{owner}.html")
    for fid, f in FAR_SITES.items():
        if f"site/{fid}.html" in PAGES:
            cover("far_sites", fid, f"site/{fid}.html")
        else:
            cover("far_sites", fid, "list/sites.html#pieces")

    for fid, f in FESTIVALS.items():
        reg(f"festival/{fid}.html", tx(f["name"], human(fid)), "festival", None, None, search="festival")
        cover("festivals", fid, f"festival/{fid}.html")
    for eid in CAL_EVENTS:
        cover("calendar_events", eid, "calendar.html")

    for src, table, sp in (("jobs", JOBS, None), ("town_favors", FAVORS, None),
                           ("creature_jobs", CREATURE_JOBS, "creatures"), ("spoiler_jobs", SP_JOBS, "noticed jobs")):
        for jid, j in table.items():
            jt = JOB_TYPES.get(j.get("type"), {})
            reg(f"job/{jid}.html", tx(j.get("name", ""), human(jid)), "job", sp, jt.get("icon"),
                search=f"job {j.get('type', '')} {'favor' if src == 'town_favors' else ''}")
            cover(src, jid, f"job/{jid}.html")
    for t in JOB_TYPES:
        cover("job_types", t, "list/jobs.html#" + t)

    for bid, b in BOOKS.items():
        reg(f"book/{bid}.html", b["title"], "book", None, None, search="library book")
        cover("books", bid, f"book/{bid}.html")

    for sid, s in SKILLS.items():
        reg(f"skill/{sid}.html", tx(s["name"], human(sid)), "skill", None, None, search="skill")
        cover("skills", sid, f"skill/{sid}.html")

    for uid in UPGRADES:
        cover("home_upgrades", uid, "list/station.html#" + uid)
    for fid in FACILITIES:
        cover("facilities", fid, "list/station.html#facilities")

    reg("secret/finds.html", "Hidden finds", "secret", "hidden finds", search="finds")
    for k in SP_FINDS:
        cover("spoiler_finds", k, "secret/finds.html")
    for k in SP_MORE:
        cover("spoiler_more", k, "secret/finds.html")
    reg("secret/journal.html", "The last ranger's journal", "secret", "year", search="journal pages")
    for k in SP_YEAR:
        cover("spoiler_year", k, "secret/journal.html")
    reg("secret/oddities.html", "Town oddities", "secret", "talk", search="oddities mystery")
    for k in SP_TALK:
        cover("spoiler_talk", k, "secret/oddities.html")
    for k, h in SP_HEARTS.items():
        cover("spoiler_heart_events", k, f"person/{h['person']}.html")


# ---------------------------------------------------------------- reverse indexes

def build_indexes():
    idx = {"made_by": {}, "used_in": {}, "sold": {}, "buys": {}, "gift": {}, "favor": {},
           "upgrade": {}, "festival": {}, "catalog": {}, "eaten_by": {}, "teaches": {}}

    def add(k, iid, v):
        idx[k].setdefault(iid, []).append(v)

    for rid, r in RECIPES.items():
        res = (r.get("result") or {}).get("item")
        if res:
            add("made_by", res, rid)
        for i in (r.get("inputs") or {}):
            add("used_in", i, rid)
    for sid, s in SHOPS.items():
        for e in s.get("sells", []):
            add("sold", e["item"], (sid, e))
        b = s.get("buys")
        if isinstance(b, list):
            for e in b:
                add("buys", e["item"] if isinstance(e, dict) else e, (sid, e))
        elif isinstance(b, dict):
            for k, v in b.items():
                add("buys", k, (sid, v))
    for pid, g in GIFTS.items():
        for taste in ("love", "like", "dislike", "hate"):
            for i in g.get(taste, []):
                add("gift", i, (pid, taste))
    for fid, f in FAVORS.items():
        for st in f.get("steps", []):
            if st.get("item"):
                add("favor", st["item"], fid)
    for uid, u in UPGRADES.items():
        for i in (u.get("materials") or {}):
            add("upgrade", i, uid)
    for fid, f in FESTIVALS.items():
        for e in f.get("sells", []) + f.get("sells_alt", []):
            add("festival", e["item"], (fid, e.get("price")))
        if f.get("prize_item"):
            add("festival", f["prize_item"], (fid, "prize"))
    for cid, c in CATALOG.items():
        if c.get("item"):
            add("catalog", c["item"], c)
    for cid, c in SP_CREATURES.items():
        for taste in ("loves", "likes", "wont"):
            for i in c.get(taste, []):
                add("eaten_by", i, (cid, taste))
    for bid, b in BOOKS.items():
        if b.get("teaches"):
            add("teaches", b["teaches"], ("book", bid))
    for iid, b in RANGER_BOOKS.items():
        if b.get("teaches"):
            add("teaches", b["teaches"], ("item", iid))
    return idx


# ---------------------------------------------------------------- page writers

def render_item(p, iid, IDX):
    r = ITEMS[iid]
    ctx = Ctx(p.url)
    kind = r["kind"]
    pairs = [("Kind", esc(human(kind))), ("Stack", r.get("stack"))]
    if r.get("sell"):
        pairs.append(("Sells for", money(r["sell"])))
    body = ""
    desc = tx("item_desc_" + iid, "") or tx("item_use_" + iid, "")
    food = FOODS.get(iid)
    if food:
        pairs += [("Energy", food.get("energy")), ("Warmth", food.get("warmth") or None),
                  ("Meal", "Yes" if food.get("meal") else None),
                  ("Eaten", "Raw" if food.get("raw") else ("Cooked" if food.get("cooked") else None))]
    cl = CLOTHING.get(iid)
    if cl:
        pairs += [("Slot", esc(cl.get("slot", "").capitalize())), ("Warmth", cl.get("warmth")),
                  ("Price", money(cl.get("price")) if cl.get("price") else "Starting kit" if cl.get("start") else None),
                  ("Effect", esc(human(cl["effect"])) if cl.get("effect") else None)]
    fu = FURNITURE.get(iid)
    if fu:
        pairs += [("Placed on", esc(fu.get("place", ""))), ("Size", "&times;".join(str(x) for x in fu.get("size", []))),
                  ("Price", money(fu.get("price"))), ("Sold at", placelink(ctx, fu["sold"]) if fu.get("sold") else None)]
    rb = RANGER_BOOKS.get(iid)
    if rb:
        pairs += [("Genre", esc(rb.get("genre", "").capitalize())), ("Chapters", rb.get("chapters")),
                  ("Price", money(rb.get("price")))]
        desc = desc or f"One of the ranger's own books, read a chapter an hour."
    crop = next((c for c in CROPS.values() if c["item"] == iid), None)
    if crop:
        pairs += [("Season", esc(crop["season"].capitalize())), ("Days to ripen", crop["days"]),
                  ("Regrows", f"every {crop['regrow']} days" if crop.get("regrow") else "No"),
                  ("Seed", ilink(ctx, crop["seed"]))]
    seed_of = next((c for c in CROPS.values() if c.get("seed") == iid), None)
    if seed_of:
        pairs.append(("Grows into", ilink(ctx, seed_of["item"])))
    fo = next((f for f in FORAGE.values() if f["item"] == iid), None)
    if fo:
        pairs += [("Found", esc(human(fo.get("source", "")))), ("Seasons", seasons_text(fo.get("seasons")))]

    # where to get it
    get = []
    for sid, e in IDX["sold"].get(iid, []):
        extra = []
        if e.get("before"):
            extra.append(f"before {clock(e['before'])}")
        if e.get("here"):
            extra.append("eaten in or to go")
        get.append(f"{placelink(ctx, sid)}: {money(e.get('price'))}" + (f" ({', '.join(extra)})" if extra else ""))
    for c in IDX["catalog"].get(iid, []):
        get.append(f"The station catalog: {money(c.get('price'))} for {c.get('count', 1)}")
    for fid, price in IDX["festival"].get(iid, []):
        get.append(f"{link(ctx, f'festival/{fid}.html', icon=False)}: " + ("the prize" if price == "prize" else money(price)))
    for rid in IDX["made_by"].get(iid, []):
        get.append("Made with the recipe " + link(ctx, f"recipe/{rid}.html", icon=False))
    if crop:
        get.append(f"Grown in the garden from {ilink(ctx, crop['seed'])}")
    if fo:
        get.append(f"Gathered in the park ({seasons_text(fo.get('seasons'))})")
    if food and food.get("raw"):
        get.append("Eaten as picked")

    used = []
    for rid in IDX["used_in"].get(iid, []):
        n = RECIPES[rid]["inputs"][iid]
        used.append(f"{link(ctx, f'recipe/{rid}.html')} (&times;{n})")
    for fid in IDX["favor"].get(iid, []):
        used.append("The favor " + link(ctx, f"job/{fid}.html", icon=False))
    for uid in IDX["upgrade"].get(iid, []):
        used.append(f'Station upgrade: <a href="{href(p.url, "list/station.html")}#{uid}">{esc(human(uid))}</a>')
    for sid, e in IDX["buys"].get(iid, []):
        used.append(f"Bought by {placelink(ctx, sid)}")

    gifts = {}
    for pid, taste in IDX["gift"].get(iid, []):
        gifts.setdefault(taste, []).append(plink(ctx, pid) if pid != "_all" else "everyone")
    for pid, taste in IDX["gift"].get("group:" + kind, []):
        gifts.setdefault(taste, []).append((plink(ctx, pid) if pid != "_all" else "everyone") + f" (all {esc(kind)} items)")
    gift_rows = "".join(f"<tr><th>{t.capitalize()}s</th><td>{', '.join(gifts[t])}</td></tr>"
                        for t in ("love", "like", "dislike", "hate") if t in gifts)

    body += section("Where to get it", ul(get))
    body += section("Used in", ul(used))
    if gift_rows:
        body += section("Gift reactions", f"<table class='wt'>{gift_rows}</table>")
    if fo:
        pts = WORLD_FORAGE.get("spots", {}).get(fo["id"], [])
        if pts:
            body += section("Where it grows", world_map(ctx, pts, f"{len(pts)} spots where it can appear; a game uses some of them each season."))
    if iid in SPOILER_ITEMS:
        mv = next((m for m in MAGIC_VARIANTS.values() if m["result"] == iid or m["ingredient"] == iid), None)
        if mv:
            body += section("Refit", f"<p>{ilink(ctx, mv['ingredient'])} refits the tool into {ilink(ctx, mv['result'])}. {esc(re.sub(r'tuning [a-z_.]+', 'a few more', mv.get('changes', '')))}</p>")
        pts = WORLD_FORAGE.get("magic", {}).get(iid, [])
        if pts:
            body += section("Where it can be", world_map(ctx, pts, "Possible places; each game uses some of them."))
    eaten = IDX["eaten_by"].get(iid, [])
    if eaten:
        inner = ul(f"{link(ctx.inside(), f'creature/{c}.html')} {dict(loves='loves', likes='likes', wont='won’t eat')[t]} it"
                   for c, t in eaten)
        body += spoil_block("creatures", inner, "who eats it")
    for kind_, src in IDX["teaches"].get(iid, []):
        pass
    p.body = page_frame(p, infobox(ctx, p, pairs), desc, body)


def render_recipe(p, rid, IDX):
    r = RECIPES[rid]
    ctx = Ctx(p.url)
    res = r.get("result") or {}
    pairs = [("Makes", (ilink(ctx, res["item"]) + (f" &times;{res.get('count', 1)}" if res.get("count", 1) > 1 else ""))
              if res.get("item") else esc(human(r.get("effect", res.get("effect", ""))))),
             ("Station", esc(human(r.get("station", "")))),
             ("Tool", ilink(ctx, r["tool"]) if r.get("tool") else None),
             ("Once only", "Yes" if r.get("once") else None)]
    learned = r.get("learned")
    how = {"start": "Known from the start", "idea": "An idea, from picking something up",
           "card": "A recipe card", "person": "Taught by someone in town", "skill": "A skill level",
           "garden": "The garden", "book": "Reading a book", "letter": "A letter", "job": "A job"}.get(learned, human(learned))
    detail = []
    if learned == "idea":
        for i in IDEAS.values():
            if rid in i.get("recipes", []):
                if i.get("item"):
                    detail.append(f"Picking up {ilink(ctx, i['item'])}")
                else:
                    detail.append(esc(tx(i.get("text", ""), human(i.get("trigger", i["id"])))))
    if learned == "skill":
        for s in SKILLS.values():
            for pk in s.get("perks", []):
                if rid in pk.get("recipes", []):
                    detail.append(f"{link(ctx, f'skill/{s['id']}.html', icon=False)} level {pk['level']}")
    if learned == "card" and ("card_" + rid) in ITEMS:
        detail.append(f"The card {ilink(ctx, 'card_' + rid)}")
    for b in BOOKS.values():
        if b.get("teaches") == rid:
            detail.append("Reading " + link(ctx, f"book/{b['id']}.html", icon=False))
    for iid, b in RANGER_BOOKS.items():
        if b.get("teaches") == rid:
            detail.append("Reading " + ilink(ctx, iid))
    pairs.append(("Learned", esc(how)))
    ins = ul(f"{ilink(ctx, i)} &times;{n}" for i, n in (r.get("inputs") or {}).items())
    desc = tx("recipe_use_" + rid, "")
    body = section("Ingredients", ins) + section("How you learn it", ul(detail) or f"<p>{esc(how)}.</p>")
    p.body = page_frame(p, infobox(ctx, p, pairs), desc, body)


def render_animal(p, aid):
    a = ANIMALS[aid]
    ctx = Ctx(p.url)
    pairs = [("Kind", esc(a["kind"].capitalize())), ("Seasons", seasons_text(a.get("seasons"))),
             ("Hours", esc(", ".join(a.get("hours", [])))),
             ("Ground", esc(", ".join(human(g) for g in a.get("ground", [])))),
             ("Group", "–".join(str(x) for x in a.get("group", [])) if a.get("group") else None),
             ("Eats", ilink(ctx, a["eats"].replace("item_", "")) if a.get("eats") else None),
             ("Shy", f"moves off within {a['shy']:g} tiles" if a.get("shy") else "Not shy"),
             ("Cousin of", link(ctx, f"animal/{a['cousin_of']}.html") if a.get("cousin_of") else None)]
    desc = tx(a.get("line", ""), "")
    body = ""
    cous = [k for k, b in ANIMALS.items() if b.get("cousin_of") == aid]
    if cous:
        body += spoil_block("creatures", ul(link(ctx.inside(), f"animal/{k}.html") for k in cous), "its strange cousins")
    cr = [c for c, r in CREATURES.items() if r.get("animal") == aid]
    if cr:
        body += section("Creature", ul(link(ctx, f"creature/{c}.html") for c in cr))
    p.body = page_frame(p, infobox(ctx, p, pairs), desc, body)


def render_creature(p, cid):
    c = CREATURES[cid]
    s = SP_CREATURES.get(cid, {})
    ctx = Ctx(p.url, True)
    pairs = [("Guide entry", link(ctx, f"animal/{c['animal']}.html") if c.get("animal") else None),
             ("When settled", esc({"stay": "Stays put", "move": "Moves on"}.get(c.get("stays"), human(c.get("stays", ""))))),
             ("Job", link(ctx, f"job/{c['job']}.html", icon=False) if c.get("job") else None)]
    body = ""
    for t, lab in (("loves", "Loves"), ("likes", "Likes"), ("wont", "Won't eat")):
        if s.get(t):
            body += section(lab, ul(ilink(ctx, i) for i in s[t]))
    if s.get("offerings"):
        body += section("Offerings", ul((ilink(ctx, o['item']) + ': ' if o.get('item') else '') + esc(tx(o.get('label', ''), human(o.get('id', '')))) for o in s["offerings"]))
    desc = tx(ANIMALS.get(c.get("animal"), {}).get("line", ""), "")
    p.body = page_frame(p, infobox(ctx, p, pairs), desc, body)


def routine_rows(ctx, pid):
    r = ROUTINES.get(pid)
    if not r:
        return ""

    def fmt(stops):
        if len(stops) > 1 and stops[0][0] == 0:
            stops = stops[1:]
        return "; ".join(f"{clock(m)} {placelink(ctx, pl)} <i>({esc(a)})</i>" for m, pl, a in stops)

    out = []
    for d in DAYS:
        stops = r.get("days", {}).get(d)
        if stops:
            out.append(f"<tr><th>{DAY_NAMES[d]}</th><td>{fmt(stops)}</td></tr>")
    rain = [(d, st) for d, st in (r.get("rain") or {}).items() if st and st != r.get("days", {}).get(d)]
    html_ = f"<table class='wt'>{''.join(out)}</table>"
    if rain:
        html_ += "<h3>When it rains</h3><table class='wt'>" + "".join(
            f"<tr><th>{DAY_NAMES.get(d, d)}</th><td>{fmt(st)}</td></tr>" for d, st in rain) + "</table>"
    return html_


def keeper_hours(pid, place):
    r = ROUTINES.get(pid)
    if not r:
        return {}
    hours = {}
    for d in DAYS:
        stops = r.get("days", {}).get(d) or []
        spans = []
        for i, (m, pl, a) in enumerate(stops):
            if pl == place and a == "work":
                end = stops[i + 1][0] if i + 1 < len(stops) else 1440
                spans.append(f"{clock(m)}–{clock(end)}")
        hours[d] = ", ".join(spans) or "Closed"
    return hours


def render_person(p, pid):
    ctx = Ctx(p.url)
    t = TOWNSFOLK.get(pid)
    if not t:  # the grocery clerk
        pairs = [("Works at", placelink(ctx, "grocery")), ("Hearts", "None (not a townsperson)")]
        body = section("Weekly schedule", routine_rows(ctx, pid))
        p.body = page_frame(p, infobox(ctx, p, pairs, portrait(ctx, "grocer") or None),
                            "The Corner Grocery's own clerk. She opens the shop and runs the counter.", body)
        return
    bd = t.get("birthday") or {}
    work = [k for k in TOWN_PLACES if keeper_of(k) == pid]
    pairs = [("Age", esc(t.get("age", ""))), ("Role", esc(t.get("role", ""))),
             ("Works at", ", ".join(placelink(ctx, w) for w in work) or None),
             ("Home", placelink(ctx, t["home"]) if t.get("home") else None),
             ("Birthday", f'<a href="{href(p.url, "calendar.html")}">{SEASONS[bd["season"]]} {bd["day"]}</a>' if bd else None),
             ("Romance", "Yes" if t.get("romance") else "No")]
    g = GIFTS.get(pid, {})
    allg = GIFTS.get("_all", {})
    grow = []
    for taste in ("love", "like", "dislike", "hate"):
        items = g.get(taste, [])
        extra = [i for i in allg.get(taste, []) if i not in items]
        cells = ", ".join(ilink(ctx, i) for i in items)
        if extra:
            cells += (", " if cells else "") + "<span class='dim'>and, like everyone: " + ", ".join(ilink(ctx, i) for i in extra) + "</span>"
        grow.append(f"<tr><th>{taste.capitalize()}s</th><td>{cells or '<span class=dim>none</span>'}</td></tr>")
    body = section("Gifts", f"<table class='wt'>{''.join(grow)}</table><p class='dim'>Anything not listed is neutral.</p>")
    body += section("Weekly schedule", routine_rows(ctx, pid))
    favs = [f for f, r in FAVORS.items() if r.get("from") == pid]
    body += section("Favors", ul(link(ctx, f"job/{f}.html", icon=False) + f" <span class=dim>({esc(FAVORS[f].get('offer', ''))})</span>" for f in favs))
    he = sorted((h for h in SP_HEARTS.values() if h.get("person") == pid), key=lambda h: h.get("hearts", 0))
    if he:
        inner = ""
        for h in he:
            where = h.get("where", "")
            wn = place_name(where.split(":", 1)[1]) if ":" in where else human(where)
            inner += (f"<h3>{h.get('hearts')} hearts: {esc(wn)}, {clock(h.get('from', 0))}–{clock(h.get('to', 0))}</h3>"
                      f"<div class='scene'>{scene_html(h.get('steps', []))}</div>")
        body += spoil_block("heart events", inner)
    mem = [d for d in SP_DIALOGUE.values() if d.get("speaker") == pid]
    if mem:
        body += spoil_block("the last ranger", ul(f"<q>{esc(d['text'])}</q> <span class=dim>({d.get('min_hearts', 0)}+ hearts)</span>" for d in mem))
    p.body = page_frame(p, infobox(ctx, p, pairs, portrait(ctx, pid) or None), "", body)


def portrait(ctx, pid):
    for n in (f"portrait_{pid}_neutral", f"portrait_{pid}"):
        if png_dim(n):
            return sprite_tag(ctx, n, big=True)
    return ""


def render_place(p, pid):
    ctx = Ctx(p.url)
    pl = PLACES.get(pid, {})
    tp = TOWN_PLACES.get(pid, {})
    keeper = keeper_of(pid)
    kind = pl.get("kind") or tp.get("kind")
    shop = SHOPS.get(pid, {})
    pairs = [("Kind", esc(human(kind))), ("Keeper", plink(ctx, keeper) if keeper else None),
             ("Lives here", ", ".join(plink(ctx, r) for r in pl.get("residents", [])) or None),
             ("Open", "Always" if pl.get("always") else None),
             ("Eat in", f"{shop['here_minutes']} minutes" if shop.get("here_minutes") else None)]
    body = ""
    if keeper and not pl.get("always"):
        hrs = keeper_hours(keeper, pid)
        if hrs:
            body += section("Hours", "<table class='wt'>" + "".join(f"<tr><th>{DAY_NAMES[d]}</th><td>{esc(h)}</td></tr>" for d, h in hrs.items()) + "</table>"
                            "<p class='dim'>Open while the keeper is at work.</p>")
    if shop.get("sells"):
        rws = "".join(f"<tr><td>{ilink(ctx, e['item'])}</td><td>{money(e.get('price'))}</td>"
                      f"<td>{'before ' + clock(e['before']) if e.get('before') else ''}</td></tr>" for e in shop["sells"])
        body += section("Sells", f"<table class='list'><tr><th>Item</th><th>Price</th><th></th></tr>{rws}</table>")
    if shop.get("buys"):
        b = shop["buys"]
        lst = b if isinstance(b, list) else list(b)
        body += section("Buys", ul(ilink(ctx, e["item"] if isinstance(e, dict) else e) for e in lst))
    if shop.get("books"):
        body += section("Books", ul(link(ctx, f"book/{b}.html", icon=False) for b in BOOKS))
    if shop.get("catalog"):
        body += "<p>The counter takes catalog orders.</p>"
    deco = [k for k, f in FURNITURE.items() if f.get("sold") == pid]
    if deco:
        body += section("Furniture sold here", "<div class='gallery'>" + "".join(f"<div>{ilink(ctx, k)}</div>" for k in deco) + "</div>")
    if pid == "outfitters":
        body += section("Clothing", ul(ilink(ctx, k) + f" {money(c.get('price'))}" for k, c in CLOTHING.items() if c.get("price")))
    if pid == "carpentry":
        body += section("Station upgrades", ul(f'<a href="{href(p.url, "list/station.html")}#{k}">{esc(human(k))}</a> {money(u.get("price"))}' for k, u in UPGRADES.items()))
    who = [k for k, r in ROUTINES.items() if any(s[1] == pid for d in r.get("days", {}).values() for s in d)]
    body += section("Who you'll find here", ", ".join(plink(ctx, w) for w in who))
    p.body = page_frame(p, infobox(ctx, p, pairs), "", body)


def site_points(sid):
    s = SITES.get(sid, {})
    lm = s.get("landmark", sid)
    pos = WORLD.get("landmarks", {}).get(lm) or WORLD.get("landmarks", {}).get(sid)
    if not pos and sid in FAR_SITES:
        pos = FAR_SITES[sid].get("spot")
    return [pos] if pos else []


def render_site(p, sid):
    ctx = Ctx(p.url)
    s = SITES.get(sid, {})
    lm = LANDMARKS.get(s.get("landmark", sid), {})
    fs = FAR_SITES.get(sid, {})
    earn = fs.get("earn") or {}
    pairs = [("Kind", esc(human(lm.get("kind", "site")))),
             ("Side", "The far bank" if sid in FAR_SITES else "This side of the river"),
             ("Outlook", "Yes" if lm.get("outlook") else None),
             ("Earns from", esc(human(earn.get("source", ""))) + (f" ({seasons_text(earn.get('seasons'))})" if earn.get("seasons") else "") if earn else None),
             ("Rumor", esc(tx(lm["hint"]["text"], "")) if lm.get("hint") else None)]
    jobs = [j for j, r in JOBS.items() if any(st.get("site") == sid for st in r.get("steps", []))]
    body = section("Jobs here", ul(link(ctx, f"job/{j}.html", icon=False) for j in jobs))
    body += section("On the map", world_map(ctx, site_points(sid), ""))
    p.body = page_frame(p, infobox(ctx, p, pairs), "", body)


def render_festival(p, fid):
    f = FESTIVALS[fid]
    ctx = Ctx(p.url)
    pairs = [("When", f'<a href="{href(p.url, "calendar.html")}">{SEASONS[f["season"]]} {f["day"]}</a>'),
             ("Hours", f"{clock(f['start'])}–{clock(f['end'])}"), ("Where", "The town square"),
             ("Prize", ilink(ctx, f["prize_item"]) if f.get("prize_item") else None)]
    body = ""
    if f.get("sells"):
        body += section("The stall", ul(f"{ilink(ctx, e['item'])} {money(e.get('price'))}" for e in f["sells"]))
    if f.get("sells_alt"):
        body += section("Some years the stall has", ul(f"{ilink(ctx, e['item'])} {money(e.get('price'))}" for e in f["sells_alt"]))
    p.body = page_frame(p, infobox(ctx, p, pairs), "", body)


def reward_html(ctx, r):
    k = r.get("kind")
    if k == "money":
        return money(r.get("n"))
    if k == "xp":
        return f"{r.get('n')} {link(ctx, 'skill/' + r.get('skill', '') + '.html', icon=False)} experience"
    if k == "job":
        return "A new job: " + link(ctx, f"job/{r.get('job')}.html", icon=False)
    if k == "travel":
        return "Quick travel to " + sitelink(ctx, r.get("site"))
    if k == "rumor":
        return "A rumor of " + sitelink(ctx, next((s for s, v in SITES.items() if v.get("landmark") == r.get("landmark")), r.get("landmark")))
    if k == "sight":
        return "Seen from up here: " + sitelink(ctx, next((s for s, v in SITES.items() if v.get("landmark") == r.get("landmark")), r.get("landmark")))
    if k == "recipe":
        return "The recipe " + link(ctx, f"recipe/{r.get('recipe')}.html", icon=False)
    if k == "things":
        return ", ".join(f"{ilink(ctx, i)} &times;{n}" for i, n in (r.get("items") or r.get("things") or {}).items()) or "Things"
    return esc(human(k))


def render_job(p, jid):
    j = JOBS.get(jid) or FAVORS.get(jid) or CREATURE_JOBS.get(jid) or SP_JOBS.get(jid)
    ctx = Ctx(p.url, bool(p.spoiler))
    jt = JOB_TYPES.get(j.get("type"), {})
    giver = j.get("from")
    pairs = [("Type", f'<a href="{href(p.url, "list/jobs.html")}#{esc(j.get("type", ""))}">{esc(tx(jt.get("name", ""), human(j.get("type", ""))))}</a>'),
             ("From", plink(ctx, giver) if giver else esc(tx(GIVERS.get(j.get("giver"), {}).get("name", ""), human(j.get("giver", ""))))),
             ("Size", esc(j.get("size", "").capitalize())),
             ("Offered", esc({"board": "On the town notice board", "ask": "Asked in person", "mail": "By letter"}.get(j.get("offer"), "")) or None),
             ("Season", esc(human(j.get("season", ""))) if j.get("season") and j.get("season") != "until_done" else None),
             ("Handy", ", ".join(ilink(ctx, h) for h in j.get("handy", [])) or None)]
    steps = []
    for st in j.get("steps", []):
        lab = tx(st.get("label", ""), human(st.get("kind", "")))
        bits = []
        if st.get("item"):
            bits.append(ilink(ctx, st["item"]))
        if st.get("person"):
            bits.append(plink(ctx, st["person"]))
        steps.append(esc(lab) + (" &middot; " + ", ".join(bits) if bits else ""))
    body = section("Steps", "<ol>" + "".join(f"<li>{s}</li>" for s in steps) + "</ol>" if steps else "")
    body += section("Rewards", ul(reward_html(ctx, r) for r in j.get("rewards", [])))
    desc = tx(j.get("note", ""), "")
    p.body = page_frame(p, infobox(ctx, p, pairs), desc, body)


def render_book(p, bid):
    b = BOOKS[bid]
    ctx = Ctx(p.url)
    pairs = [("Where", placelink(ctx, "library")), ("Pages", len(b.get("pages", []))),
             ("Teaches", link(ctx, f"recipe/{b['teaches']}.html", icon=False) if b.get("teaches") else None)]
    body = section("Read it", "".join(f"<p class='page'>{esc(pg)}</p>" for pg in b.get("pages", [])))
    p.body = page_frame(p, infobox(ctx, p, pairs), "", body)


def render_skill(p, sid):
    s = SKILLS[sid]
    ctx = Ctx(p.url)
    lv = TUNING.get("skills", {}).get("xp_levels", [])
    saved = TUNING.get("skills", {}).get("energy_saved_per_level", 0)
    pairs = [("Levels", len(lv)), ("Energy saved", f"{saved*100:g}% a level"),
             ("Specialty at", f"level {TUNING.get('skills', {}).get('specialty_level')}")]
    xp = ul(f"{esc(human(k))}: {v} xp" for k, v in s.get("xp", {}).items())
    perks = {pk["level"]: pk for pk in s.get("perks", [])}
    rws = ""
    for i, need in enumerate(lv, 1):
        pk = perks.get(i)
        what = ""
        if pk:
            what = esc(tx(pk.get("text", ""), ""))
            if pk.get("recipes"):
                what += " (" + ", ".join(link(ctx, f"recipe/{r}.html", icon=False) for r in pk["recipes"]) + ")"
        rws += f"<tr><td>{i}</td><td>{need:,}</td><td>{what}</td></tr>"
    body = section("Experience from", xp)
    body += section("Levels", f"<table class='list'><tr><th>Level</th><th>Total xp</th><th>Unlocks</th></tr>{rws}</table>")
    sp = [x for x in SPECIALTIES.values() if x.get("skill") == sid]
    body += section("Specialties", ul(f"<b>{esc(tx(x['name'], human(x['id'])))}</b>: {esc(tx(x.get('desc', ''), ''))}" for x in sp))
    p.body = page_frame(p, infobox(ctx, p, pairs), "", body)


def render_secret_finds(p):
    ctx = Ctx(p.url, True)
    out = "<h2>Finds</h2>" + ul(f"<b>{esc(human(f['id']))}</b>: {esc(tx(f.get('text', ''), ''))}" for f in SP_FINDS.values())
    out += "<h2>Something more</h2>" + ul(f"<b>{esc(human(m['id'].replace('more_', '')))}</b>: {esc(tx(m.get('text', ''), ''))}" for m in SP_MORE.values())
    pts = [v for v in WORLD.get("finds", {}).values()]
    out += world_map(ctx, pts, "Where the finds are.")
    p.body = page_frame(p, "", "", out)


def render_secret_journal(p):
    rws = "".join(f"<tr><td>{r.get('n', '')}</td><td>{esc(human(r.get('kind', '')))}</td><td>{esc(place_name(r.get('where', '')) if r.get('where') in PLACES else human(r.get('where', '')))}</td></tr>"
                  for r in sorted(SP_YEAR.values(), key=lambda r: (r.get("kind", ""), r.get("n", 0))))
    p.body = page_frame(p, "", "Where each piece of the last ranger's year turns up.",
                        f"<table class='list'><tr><th>#</th><th>Kind</th><th>Where</th></tr>{rws}</table>")


def render_secret_oddities(p):
    groups = {}
    for r in SP_TALK.values():
        groups.setdefault(r.get("kind", "other"), []).append(r)
    out = ""
    for k, rs in groups.items():
        out += f"<h2>{esc(human(k))}</h2>" + ul(esc(r.get("text") or r.get("note") or tx(r.get("line", ""), human(r["id"]))) for r in rs)
    p.body = page_frame(p, "", "", out)


# ---------------------------------------------------------------- list pages

def table_list(ctx, urls, cols=None, anchor=None):
    """A sortable table of pages; spoiler pages go in a shut block below."""
    cols = cols or []
    vis = [u for u in urls if u in PAGES and not PAGES[u].spoiler]
    sp = [u for u in urls if u in PAGES and PAGES[u].spoiler]

    def tbl(us, c):
        head = "<tr><th>Name</th>" + "".join(f"<th>{esc(h)}</th>" for h, _ in cols) + "</tr>"
        rws = "".join("<tr><td>" + link(c, u) + "</td>" + "".join(f"<td>{f(u, c)}</td>" for _, f in cols) + "</tr>" for u in us)
        return f"<table class='list sortable'>{head}{rws}</table>"

    out = tbl(vis, ctx) if vis else ""
    if sp:
        kinds = sorted({PAGES[u].spoiler for u in sp})
        out += spoil_block(", ".join(kinds), tbl(sp, ctx.inside()), f"{len(sp)} more entr{'y' if len(sp) == 1 else 'ies'}")
    return out


def list_page(url, title, inner, desc=""):
    p = reg(url, title, "list")
    p.body = page_frame(p, "", desc, inner)
    return p


ITEM_GROUPS = [
    ("Tools", ["tool"]), ("Materials", ["material", "fuel", "placeable", "kit", "park_thing"]),
    ("Food", ["food"]), ("Crops and seeds", ["crop", "seed"]), ("Gifts and keepsakes", ["gift", "keepsake", "romance"]),
    ("Furniture and decor", ["furniture", "wallpaper", "flooring"]), ("Clothing", ["clothing"]),
    ("Books", ["book"]), ("Pages, cards and postcards", ["page", "postcard"]),
    ("Favor items", ["favor", "job", "group"]), ("Magic", ["magic"]),
]


def build_lists():
    ctx = Ctx("list/items.html")
    inner = ""
    for title, kinds in ITEM_GROUPS:
        urls = [item_url(i) for i, r in ITEMS.items() if r["kind"] in kinds]
        anchors = "".join(f'<a id="{k}"></a>' for k in kinds)
        inner += f"{anchors}<h2>{esc(title)}</h2>" + table_list(ctx, urls, [
            ("Kind", lambda u, c: esc(human(ITEMS[u[5:-5]]["kind"]))),
            ("Sells for", lambda u, c: money(ITEMS[u[5:-5]].get("sell")))])
    list_page("list/items.html", "Items", inner, "Everything that goes in the backpack.")

    ctx = Ctx("list/food.html")
    urls = [item_url(i) for i in ITEMS if i in FOODS or ITEMS[i]["kind"] == "food"]
    inner = table_list(ctx, urls, [("Energy", lambda u, c: FOODS.get(u[5:-5], {}).get("energy", "")),
                                   ("Warmth", lambda u, c: FOODS.get(u[5:-5], {}).get("warmth", "") or ""),
                                   ("Meal", lambda u, c: "Yes" if FOODS.get(u[5:-5], {}).get("meal") else "")])
    list_page("list/food.html", "Food", inner, "Everything you can eat, and what it gives.")

    ctx = Ctx("list/recipes.html")
    inner = ""
    for st in sorted({r.get("station", "") for r in RECIPES.values()}):
        inner += f"<h2>{esc(human(st))}</h2>" + table_list(ctx, [f"recipe/{k}.html" for k, r in RECIPES.items() if r.get("station") == st], [
            ("Ingredients", lambda u, c: ", ".join(ilink(c, i, icon=False) + f" &times;{n}" for i, n in (RECIPES[u[7:-5]].get("inputs") or {}).items())),
            ("Learned", lambda u, c: esc(human(RECIPES[u[7:-5]].get("learned", ""))))])
    list_page("list/recipes.html", "Recipes", inner)

    ctx = Ctx("list/nature.html")
    inner = "<h2>Crops</h2>" + table_list(ctx, [item_url(c["item"]) for c in CROPS.values()], [
        ("Season", lambda u, c: esc(next(x for x in CROPS.values() if x["item"] == u[5:-5])["season"].capitalize())),
        ("Days", lambda u, c: next(x for x in CROPS.values() if x["item"] == u[5:-5])["days"])])
    inner += "<h2>Forage</h2>" + table_list(ctx, [item_url(f["item"]) for f in FORAGE.values()], [
        ("Seasons", lambda u, c: seasons_text(next(x for x in FORAGE.values() if x["item"] == u[5:-5]).get("seasons")))])
    for k, title in (("animal", "Animals"), ("bird", "Birds"), ("cousin", "Strange cousins")):
        inner += f"<h2>{title}</h2>" if k != "cousin" else ""
        inner += table_list(ctx, [f"animal/{a}.html" for a, r in ANIMALS.items() if r["kind"] == k], [
            ("Seasons", lambda u, c: seasons_text(ANIMALS[u[7:-5]].get("seasons"))),
            ("Hours", lambda u, c: esc(", ".join(ANIMALS[u[7:-5]].get("hours", []))))])
    inner += table_list(ctx, [f"creature/{c}.html" for c in CREATURES])
    nights = [a for a in ANIMALS.values() if a["kind"] == "place"]
    vis = [a for a in nights if not animal_spoiler(a)]
    hid = [a for a in nights if animal_spoiler(a)]
    inner += '<h2 id="nights">Nights and places</h2>' + ul(f"<b>{esc(tx(a['name'], human(a['id'])))}</b>: {esc(tx(a.get('line', ''), ''))}" for a in vis)
    if hid:
        inner += spoil_block("magic", ul(f"<b>{esc(tx(a['name'], human(a['id'])))}</b>" for a in hid))
    list_page("list/nature.html", "Nature", inner, "Crops, forage, animals and birds.")

    ctx = Ctx("list/people.html")
    inner = table_list(ctx, [f"person/{p}.html" for p in TOWNSFOLK] + ["person/grocer.html"], [
        ("Role", lambda u, c: esc(TOWNSFOLK.get(u[7:-5], {}).get("role", "Grocery clerk"))),
        ("Birthday", lambda u, c: (lambda b: f"{SEASONS[b['season']]} {b['day']}" if b else "")(TOWNSFOLK.get(u[7:-5], {}).get("birthday")))])
    inner += "<h2 id='staff'>Seasonal staff</h2>" + ul(f"<b>{esc(tx(s['name'], human(s['id'])))}</b> ({esc(human(s.get('suits', '')))}): {esc(tx(s.get('line', ''), ''))}" for s in STAFF.values())
    for k in STAFF:
        cover("staff_people", k, "list/people.html#staff")
    list_page("list/people.html", "People", inner, "The people of Humdrum.")

    ctx = Ctx("list/town.html")
    urls = [u for u in PAGES if u.startswith("place/")]
    inner = table_list(ctx, urls, [("Kind", lambda u, c: esc(human((PLACES.get(u[6:-5]) or TOWN_PLACES.get(u[6:-5]) or {}).get("kind", "")))),
                                   ("Keeper", lambda u, c: (lambda k: plink(c, k) if k else "")(keeper_of(u[6:-5])))])
    inner += "<h2 id='outdoors'>Outdoors</h2>" + ul(esc(human(k)) for k, v in PLACES.items() if v.get("kind") == "outdoor")
    list_page("list/town.html", "Humdrum", inner, "The town's shops, homes and spots.")

    ctx = Ctx("list/sites.html")
    inner = table_list(ctx, [u for u in PAGES if u.startswith("site/")], [
        ("Side", lambda u, c: "Far bank" if u[5:-5] in FAR_SITES else "Near side")])
    pieces = [f for k, f in FAR_SITES.items() if f"site/{k}.html" not in PAGES]
    inner += "<h2 id='pieces'>Site improvements</h2>" + ul(esc(tx(f.get("name", ""), human(f["id"]))) for f in pieces)
    inner += "<h2>The park</h2>" + world_map(ctx, [p for s in SITES for p in site_points(s) if not site_spoiler(s)], "Sites on this side and the far bank.")
    list_page("list/sites.html", "Park sites", inner)

    ctx = Ctx("list/jobs.html")
    inner = ""
    for t, jt in sorted(JOB_TYPES.items(), key=lambda kv: kv[1].get("order", 9)):
        urls = [f"job/{j}.html" for j, r in list(JOBS.items()) + list(SP_JOBS.items()) if r.get("type") == t]
        inner += f"<h2 id='{t}'>{esc(tx(jt['name'], human(t)))}</h2>" + table_list(ctx, urls, [("Size", lambda u, c: esc(PAGES[u].search and (JOBS.get(u[4:-5]) or SP_JOBS.get(u[4:-5]) or {}).get("size", "")))])
    inner += "<h2 id='favors'>Townsfolk favors</h2>" + table_list(ctx, [f"job/{f}.html" for f in FAVORS], [
        ("From", lambda u, c: plink(c, FAVORS[u[4:-5]].get("from")))])
    inner += table_list(ctx, [f"job/{f}.html" for f in CREATURE_JOBS])
    list_page("list/jobs.html", "Jobs", inner)

    ctx = Ctx("list/books.html")
    inner = "<h2>The library</h2>" + table_list(ctx, [f"book/{b}.html" for b in BOOKS])
    inner += "<h2>The ranger's own books</h2>" + table_list(ctx, [item_url(i) for i in RANGER_BOOKS], [
        ("Genre", lambda u, c: esc(RANGER_BOOKS[u[5:-5]].get("genre", "").capitalize())),
        ("Price", lambda u, c: money(RANGER_BOOKS[u[5:-5]].get("price")))])
    list_page("list/books.html", "Books", inner)

    ctx = Ctx("list/skills.html")
    list_page("list/skills.html", "Skills", table_list(ctx, [f"skill/{s}.html" for s in SKILLS]))

    ctx = Ctx("list/furniture.html")
    inner = "<div class='gallery'>" + "".join(f"<div>{ilink(ctx, k)}<br><span class=dim>{money(f.get('price'))}</span></div>"
                                              for k, f in FURNITURE.items() if f"item/{k}.html" in PAGES and not PAGES[f'item/{k}.html'].spoiler) + "</div>"
    inner += "<h2>Clothing</h2><div class='gallery'>" + "".join(f"<div>{ilink(ctx, k)}<br><span class=dim>warmth {c.get('warmth')}</span></div>" for k, c in CLOTHING.items()) + "</div>"
    list_page("list/furniture.html", "Furniture and clothing", inner)

    ctx = Ctx("list/station.html")
    inner = "<h2>Station upgrades</h2>"
    for k, u in sorted(UPGRADES.items(), key=lambda kv: kv[1].get("order", 0)):
        mats = ", ".join(f"{ilink(ctx, i)} &times;{n}" for i, n in (u.get("materials") or {}).items())
        inner += f"<h3 id='{k}'>{esc(human(k))}</h3><p>{money(u.get('price'))}; {mats}. Ordered from {plink(ctx, 'gus')}, three days to build.</p>"
    inner += "<h2 id='facilities'>Park facilities</h2>" + "<table class='list'><tr><th>Facility</th><th>Price</th><th>Appeal</th></tr>" + "".join(
        f"<tr><td>{sprite_tag(ctx, f.get('sprite'), small=True)}{esc(tx(f['name'], human(k)))}</td><td>{money(f.get('price'))}</td><td>{f.get('appeal', '')}</td></tr>" for k, f in FACILITIES.items()) + "</table>"
    inner += "<h2 id='catalog'>The station catalog</h2>" + ul(f"{ilink(ctx, c['item']) if c.get('item') else esc(tx(c.get('name', ''), human(k)))}: {money(c.get('price'))}" + (f" for {c['count']}" if c.get("count", 1) > 1 else "") for k, c in CATALOG.items())
    list_page("list/station.html", "The station", inner, "Upgrades, park facilities and the supply catalog.")
    PAGES["list/catalog.html"] = PAGES["list/station.html"]

    ctx = Ctx("list/secrets.html")
    inner = "<p>Everything on this page is a spoiler.</p>" + spoil_block("hidden finds, year, talk", ul(link(ctx.inside(), u) for u in ("secret/finds.html", "secret/journal.html", "secret/oddities.html")))
    list_page("list/secrets.html", "Secrets", inner)


def build_calendar():
    p = reg("calendar.html", "Calendar", "list")
    ctx = Ctx(p.url)
    ev = {}
    for pid, t in TOWNSFOLK.items():
        b = t.get("birthday")
        if b:
            ev.setdefault((b["season"], b["day"]), []).append(("bday", plink(ctx, pid) + "'s birthday"))
    for fid, f in FESTIVALS.items():
        ev.setdefault((f["season"], f["day"]), []).append(("fest", link(ctx, f"festival/{fid}.html", icon=False)))
    for eid, e in CAL_EVENTS.items():
        if "season" in e:
            lab = esc(tx(e["name"], human(eid)))
            if e.get("creature") or e.get("heard") not in (None, "always"):
                lab = spoil_inline("creatures" if e.get("creature") else "fortunes", lab)
            ev.setdefault((e["season"], e["day"]), []).append(("ev", lab))
    days = TUNING.get("calendar", {}).get("days_per_season", 28)
    out = ""
    for s in range(4):
        cells = ""
        for d in range(1, days + 1):
            items = "".join(f"<div class='{c}'>{h}</div>" for c, h in ev.get((s, d), []))
            cells += f"<div class='day'><span class='n'>{d}</span>{items}</div>"
        out += f"<h2>{SEASONS[s]}</h2><div class='month'>{cells}</div>"
    floating = [e for e in CAL_EVENTS.values() if "season" not in e]
    def fl(e):
        lab = esc(tx(e["name"], human(e["id"]))) + f" <span class=dim>({esc(human(e.get('when', '')))})</span>"
        return spoil_inline("creatures", lab) if e.get("creature") else lab
    out += section("Events with no fixed day", ul(fl(e) for e in floating))
    p.body = page_frame(p, "", "Birthdays, festivals and events, season by season.", out)


# ---------------------------------------------------------------- frame

NAV = [("People", "list/people.html"), ("Humdrum", "list/town.html"), ("Park", "list/sites.html"),
       ("Nature", "list/nature.html"), ("Food", "list/food.html"), ("Recipes", "list/recipes.html"),
       ("Items", "list/items.html"), ("Jobs", "list/jobs.html"), ("Calendar", "calendar.html"),
       ("More", "index.html#more")]


def page_frame(p, infobox_html, desc, body):
    up = "../" * p.url.count("/")
    nav = "".join(f'<a href="{up}{u}">{esc(t)}</a>' for t, u in NAV)
    head_sp = ""
    content = (infobox_html + (f"<p class='lead'>{esc(desc)}</p>" if desc else "") + note_html(p.url) + body)
    if p.spoiler and p.kind not in ("list",):
        head_sp = (f'<details class="spoiler page"><summary>&#9888; Spoiler: {esc(p.spoiler)} &middot; this whole page'
                   f'</summary><div class="sp-body">{content}</div></details>')
        content = head_sp
        title = f"Spoiler: {p.spoiler}"
    else:
        title = p.title
    h1 = esc(p.title) if not p.spoiler else f"<span class='sp-title'>{esc(p.title)}</span><span class='sp-cover'>A spoiler page</span>"
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{esc(title)} &middot; Ranger Wiki</title><link rel="stylesheet" href="{up}wiki.css"></head>
<body data-root="{up}"><header class="top"><a class="brand" href="{up}index.html">Ranger Wiki</a>
<nav>{nav}</nav><input id="q" type="search" placeholder="Search" autocomplete="off">
<label class="spsw"><input type="checkbox" id="spall"> Show all spoilers</label><div id="res"></div></header>
<main><h1>{h1 if p.url != "index.html" else "Ranger Wiki"}</h1>{content}<div class="clear"></div></main>
<footer>Built from Strange Ranger {esc(VERSION)} on {esc(BUILT)} &middot; <a href="/">Tracker</a></footer>
<script src="{up}wiki.js"></script></body></html>"""


def build_index(new_pages):
    p = reg("index.html", "Home", "list")
    ctx = Ctx(p.url)
    cats = [("People", "list/people.html", "npc_wren", (16, 32)), ("Humdrum", "list/town.html", "town_bandstand", None),
            ("Park sites", "list/sites.html", "building_tower_repaired", None), ("Nature", "list/nature.html", "animal_rabbit", (16, 16)),
            ("Food", "list/food.html", "item_apple", None), ("Recipes", "list/recipes.html", "item_hot_soup", None),
            ("Items", "list/items.html", "item_hammer", None), ("Jobs", "list/jobs.html", "job_type_exploring", None),
            ("Calendar", "calendar.html", "fest_lantern_string", None), ("Books", "list/books.html", ITEMS.get("book_the_lighthouse_ledger", {}).get("icon"), None),
            ("Skills", "list/skills.html", "item_compass", None), ("Furniture and clothing", "list/furniture.html", "deco_rocking_chair", None),
            ("The station", "list/station.html", "building_station", None), ("Secrets", "list/secrets.html", None, None)]
    grid = "".join(f'<a class="cat" href="{u}">{sprite_tag(ctx, ic, fr) or tile_tag(t)}<span>{esc(t)}</span></a>' for t, u, ic, fr in cats)
    yr = ""
    for s in range(4):
        evs = [f"{link(ctx, f'festival/{k}.html', icon=False)} (day {f['day']})" for k, f in FESTIVALS.items() if f["season"] == s]
        bds = [f"{plink(ctx, k)} (day {t['birthday']['day']})" for k, t in TOWNSFOLK.items() if t.get("birthday", {}).get("season") == s]
        yr += f"<div class='season'><h3>{SEASONS[s]}</h3><p>{', '.join(evs)}</p><p class='dim'>Birthdays: {', '.join(bds) or 'none'}</p></div>"
    if new_pages is None:
        newl = "<p>This is the first build, so every page is new.</p>"
    elif not new_pages:
        newl = "<p class='dim'>No new pages since the last build.</p>"
    else:
        newl = ul(link(ctx, u) for u in sorted(new_pages)[:60])
    n = sum(1 for q in PAGES.values() if q.kind not in ("list",))
    body = (f"<p class='lead'>A reference for everything in Strange Ranger, built from the game's own data. "
            f"{n} pages. Spoilers are labelled by kind and stay shut until you open them.</p>"
            f"<form method='post' action='/wiki/rebuild' class='rebuild'><button>Rebuild the wiki</button>"
            f"<span class='dim'> Built from {esc(VERSION)} on {esc(BUILT)}</span></form>"
            f"<div class='cats' id='more'>{grid}</div>"
            f"<h2>The year in Humdrum</h2><div class='year'>{yr}</div>"
            f"<h2>New this version</h2>{newl}")
    p.body = page_frame(p, "", "", body)


CSS = r"""
:root{--paper:#f7f0de;--ink:#2b2118;--wood:#8a5a32;--wood2:#b77d45;--wood3:#e0b47a;--cream:#fff6dc;--leaf:#3f7a3a;--red:#b23a2a;--dim:#7a6a58}
*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:16px/1.5 system-ui,-apple-system,"Segoe UI",sans-serif}
a{color:#2f5f8a}a:hover{color:var(--leaf)}
header.top{position:sticky;top:0;z-index:5;display:flex;flex-wrap:wrap;gap:.4rem 1rem;align-items:center;padding:.5rem 1rem;background:var(--wood);border-bottom:4px solid #5c3a1e}
header .brand{font:700 1.25rem Georgia,serif;color:var(--cream);text-decoration:none;text-shadow:2px 2px 0 #4a2c14}
header nav{display:flex;flex-wrap:wrap;gap:.2rem .8rem}header nav a{color:var(--cream);text-decoration:none;font-weight:600}
header nav a:hover{text-decoration:underline;color:#fff}
#q{padding:.3rem .6rem;border:2px solid #5c3a1e;border-radius:6px;background:var(--cream);min-width:12rem}
.spsw{color:var(--cream);font-size:.85rem;white-space:nowrap}
#res{position:absolute;top:100%;right:1rem;width:min(26rem,92vw);background:#fffaf0;border:2px solid var(--wood);border-radius:6px;max-height:60vh;overflow:auto;display:none;box-shadow:0 6px 20px #0004}
#res a{display:block;padding:.35rem .7rem;text-decoration:none;border-bottom:1px solid #eadfc8}#res a:hover{background:#f3e6c9}#res small{color:var(--dim)}
main{max-width:64rem;margin:0 auto;padding:1rem 1.2rem 3rem}
h1{font:700 2rem Georgia,serif;margin:.5rem 0 1rem;border-bottom:3px solid var(--wood3)}
h2{font:700 1.35rem Georgia,serif;margin:1.6rem 0 .5rem;border-bottom:1px solid var(--wood3)}
h3{font:700 1.05rem Georgia,serif;margin:1rem 0 .3rem}
.lead{font-size:1.06rem}.dim{color:var(--dim)}.clear{clear:both}
.infobox{float:right;width:19rem;max-width:100%;margin:0 0 1rem 1.2rem;background:var(--wood2);border:4px solid var(--wood);border-radius:8px;box-shadow:inset 0 0 0 2px var(--wood3),3px 3px 0 #5c3a1e55;padding:.5rem}
.ib-title{font:700 1.15rem Georgia,serif;text-align:center;color:var(--cream);text-shadow:2px 2px 0 #4a2c14;padding:.2rem}
.ib-pic{background:var(--cream);border-radius:4px;text-align:center;padding:.6rem;margin:.3rem 0}
.infobox table{width:100%;border-collapse:collapse;background:var(--cream);border-radius:4px;font-size:.92rem}
.infobox th{text-align:left;padding:.25rem .5rem;width:40%;vertical-align:top;color:#5c3a1e}.infobox td{padding:.25rem .5rem}
.infobox tr+tr{border-top:1px solid #ead9b6}
img.spr,span.spr{image-rendering:pixelated;vertical-align:middle;display:inline-block;background-repeat:no-repeat}
.sm{margin-right:.3rem}
.tile{display:inline-flex;align-items:center;justify-content:center;width:96px;height:96px;background:var(--wood3);color:#5c3a1e;font:700 2.6rem Georgia,serif;border-radius:6px}
.tile.sm{width:24px;height:24px;font-size:.9rem}
table.list,table.wt{border-collapse:collapse;width:auto;max-width:100%;margin:.4rem 0;background:#fffaf0}
table.list th,table.list td,table.wt th,table.wt td{border:1px solid #e2d3b3;padding:.3rem .5rem;text-align:left;vertical-align:top}
table.list th{background:#ecdcb8;cursor:pointer}table.wt th{background:#f3e7cc;width:9rem}
details.spoiler{margin:.8rem 0;border:2px solid var(--red);border-radius:6px;background:#fff3ee}
details.spoiler>summary{cursor:pointer;background:var(--red);color:#fff;font-weight:700;padding:.4rem .7rem;list-style:none}
details.spoiler>summary::-webkit-details-marker{display:none}
details.spoiler .sp-body{padding:.3rem .9rem .8rem}
details.spoiler.inline{display:inline-block;margin:0 .2rem;border-width:1px;vertical-align:middle}
details.spoiler.inline>summary{display:inline;padding:.05rem .45rem;font-size:.8rem}
details.spoiler.inline[open]{padding-right:.4rem}
.sp-cover{display:inline}.sp-title{display:none}body.spall .sp-title{display:inline}body.spall .sp-cover{display:none}
.scene{background:#fffaf0;border-left:4px solid var(--wood3);padding:.2rem .8rem;margin-bottom:.6rem}.scene .do{font-style:italic}.branch{margin-left:1.2rem;border-left:2px dashed #d8c39c;padding-left:.6rem}
.cats{display:grid;grid-template-columns:repeat(auto-fill,minmax(9.5rem,1fr));gap:.7rem;margin:1rem 0}
.cat{display:flex;flex-direction:column;align-items:center;gap:.3rem;padding:.8rem;background:var(--wood2);border:3px solid var(--wood);border-radius:8px;color:var(--cream);font:700 1rem Georgia,serif;text-decoration:none;text-shadow:1px 1px 0 #4a2c14;text-align:center}
.cat:hover{background:var(--wood);color:#fff}.cat .spr,.cat .tile{max-height:96px}
.year{display:grid;grid-template-columns:repeat(auto-fill,minmax(14rem,1fr));gap:.6rem}.season{background:#fffaf0;border:1px solid #e2d3b3;border-radius:6px;padding:.2rem .8rem}
.month{display:grid;grid-template-columns:repeat(7,1fr);gap:3px}.day{background:#fffaf0;border:1px solid #e2d3b3;min-height:4.2rem;padding:.2rem;font-size:.8rem}
.day .n{color:var(--dim);font-weight:700}.day .fest{background:#e6f0d8;border-radius:3px;padding:0 .2rem}.day .bday{background:#f6e2d6;border-radius:3px;padding:0 .2rem}
.gallery{display:grid;grid-template-columns:repeat(auto-fill,minmax(9rem,1fr));gap:.5rem}.gallery>div{background:#fffaf0;border:1px solid #e2d3b3;border-radius:6px;padding:.4rem;text-align:center;font-size:.9rem}
figure.map{margin:.5rem 0}figure.map svg{width:100%;height:auto;border:3px solid var(--wood);border-radius:6px;background:#203}
figure.map .dots circle{fill:#ff3b6b;stroke:#fff;stroke-width:3}figcaption{font-size:.85rem;color:var(--dim)}
p.page{background:#fffaf0;border:1px solid #e2d3b3;padding:.5rem .8rem;font-family:Georgia,serif}
.rebuild button{background:var(--leaf);color:#fff;border:0;border-radius:6px;padding:.4rem .9rem;font-weight:700;cursor:pointer}
footer{text-align:center;color:var(--dim);font-size:.85rem;padding:1rem}
@media (max-width:700px){.infobox{float:none;width:100%;margin:0 0 1rem}#q{min-width:0;flex:1}.month{grid-template-columns:repeat(4,1fr)}}
"""

JS = r"""
(function(){
var root=document.body.dataset.root||"";var sw=document.getElementById("spall");
function apply(on){document.body.classList.toggle("spall",on);document.querySelectorAll("details.spoiler").forEach(function(d){d.open=on});}
var on=localStorage.getItem("sr_spoilers")==="1";sw.checked=on;if(on)apply(true);
sw.addEventListener("change",function(){localStorage.setItem("sr_spoilers",sw.checked?"1":"0");apply(sw.checked);});
var data=null,q=document.getElementById("q"),res=document.getElementById("res");
function load(cb){if(data)return cb();fetch(root+"search.json").then(function(r){return r.json()}).then(function(j){data=j;cb()});}
function esc(s){return s.replace(/[&<>"]/g,function(c){return{"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]})}
function run(){var t=q.value.trim().toLowerCase();if(!t){res.style.display="none";return}
load(function(){var sp=sw.checked,out=[],hid=0;data.forEach(function(e){var hit=e.t.toLowerCase().indexOf(t)>=0||(e.x&&e.x.toLowerCase().indexOf(t)>=0);
if(!hit)return;if(e.s&&!sp){hid++;return}out.push(e)});
out.sort(function(a,b){return (a.t.toLowerCase().indexOf(t))-(b.t.toLowerCase().indexOf(t))});
var h=out.slice(0,40).map(function(e){return '<a href="'+root+e.u+'">'+esc(e.t)+' <small>'+esc(e.k)+(e.s?' &middot; spoiler: '+esc(e.s):'')+'</small></a>'}).join("");
if(hid)h+='<a href="#" onclick="document.getElementById(\'spall\').click();return false"><small>'+hid+' spoiler result'+(hid>1?'s':'')+' hidden. Show all spoilers?</small></a>';
res.innerHTML=h||'<a><small>Nothing found</small></a>';res.style.display="block";});}
q.addEventListener("input",run);q.addEventListener("keydown",function(e){if(e.key==="Enter"){var a=res.querySelector("a[href]:not([href='#'])");if(a)location.href=a.href}});
document.addEventListener("click",function(e){if(!res.contains(e.target)&&e.target!==q)res.style.display="none"});
document.querySelectorAll("table.sortable").forEach(function(tb){var hs=tb.querySelectorAll("tr:first-child th");hs.forEach(function(th,i){th.addEventListener("click",function(){
var rows=Array.prototype.slice.call(tb.querySelectorAll("tr")).slice(1);var dir=th.dataset.d==="1"?-1:1;th.dataset.d=dir===1?"1":"0";
rows.sort(function(a,b){var x=a.children[i].innerText.replace(/[$,]/g,""),y=b.children[i].innerText.replace(/[$,]/g,"");var nx=parseFloat(x),ny=parseFloat(y);
if(!isNaN(nx)&&!isNaN(ny))return (nx-ny)*dir;return x.localeCompare(y)*dir});rows.forEach(function(r){tb.appendChild(r)});});});});
})();
"""


# ---------------------------------------------------------------- main

VERSION = version()
BUILT = time.strftime("%d %B %Y, %H:%M")


def main():
    t0 = time.time()
    manifest_path = os.path.join(OUT, "_manifest.json")
    old = None
    if os.path.exists(manifest_path):
        with open(manifest_path, encoding="utf-8") as f:
            old = json.load(f)
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(os.path.join(OUT, "img"))
    subprocess.run([sys.executable, os.path.join(ROOT, "tools", "preview_map.py"), os.path.join(OUT, "img", "map.png")],
                   check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    register_all()
    IDX = build_indexes()
    for url, p in list(PAGES.items()):
        kind, rid = p.kind, url.split("/", 1)[-1][:-5]
        if kind == "item":
            render_item(p, rid, IDX)
        elif kind == "recipe":
            render_recipe(p, rid, IDX)
        elif kind == "animal":
            render_animal(p, rid)
        elif kind == "creature":
            render_creature(p, rid)
        elif kind == "person":
            render_person(p, rid)
        elif kind == "place":
            render_place(p, rid)
        elif kind == "site":
            render_site(p, rid)
        elif kind == "festival":
            render_festival(p, rid)
        elif kind == "job":
            render_job(p, rid)
        elif kind == "book":
            render_book(p, rid)
        elif kind == "skill":
            render_skill(p, rid)
    render_secret_finds(PAGES["secret/finds.html"])
    render_secret_journal(PAGES["secret/journal.html"])
    render_secret_oddities(PAGES["secret/oddities.html"])
    build_lists()
    build_calendar()
    content_pages = sorted(u for u, p in PAGES.items() if p.kind != "list")
    new_pages = None if old is None else [u for u in content_pages if u not in old.get("pages", {})]
    build_index(new_pages)

    written = set()
    for url, p in PAGES.items():
        if url in written or not p.body:
            continue
        written.add(url)
        path = os.path.join(OUT, *url.split("/"))
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write(p.body)
    for name in IMG_USED:
        shutil.copyfile(os.path.join(ART, name + ".png"), os.path.join(OUT, "img", name + ".png"))
    with open(os.path.join(OUT, "wiki.css"), "w", encoding="utf-8") as f:
        f.write(CSS)
    with open(os.path.join(OUT, "wiki.js"), "w", encoding="utf-8") as f:
        f.write(JS)
    search = [{"t": p.title, "u": u, "k": p.kind, "s": p.spoiler, "x": p.search}
              for u, p in PAGES.items() if p.kind not in ("list",) and u in written]
    with open(os.path.join(OUT, "search.json"), "w", encoding="utf-8") as f:
        json.dump(search, f, ensure_ascii=False)
    man = {"version": VERSION, "built": BUILT,
           "pages": {u: {"title": PAGES[u].title, "spoiler": PAGES[u].spoiler, "kind": PAGES[u].kind} for u in sorted(written)},
           "cover": COVER}
    if old and old.get("version") == VERSION and old.get("prev_pages"):
        man["prev_pages"] = old["prev_pages"]
    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(man, f, ensure_ascii=False, indent=1)
    print(f"Ranger Wiki: {len(written)} pages, {len(IMG_USED)} pictures, {time.time() - t0:.1f}s -> wiki/")


if __name__ == "__main__":
    main()
