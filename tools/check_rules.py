"""Rule scans (M0 step 5): the decision records' rules, checked in the code.

Today's code breaks some of these rules in many places; M1's overhauls move
them (D1/D2 in O3, D6 with each owner). So each scan works as a ratchet:
tests/rule_baseline.json holds the count per rule per file as it stands, and
the scan fails when any count goes UP, or a new file breaks a rule. A count
that goes down is reported, and --update writes the lower count back, so the
ratchet only ever tightens.

  D1  owner_writes     a write into another system's field, through the
                       session (s().park.deliver_to = ..., g.jobs.unlocks[k] = ...,
                       or park.orders.append(...) in game_session.gd)
  D2  foreign_emit     a signal sent on another object (x.sig.emit(...), or
                       x.sig.emit.call_deferred(...))
  D6  words_in_code    words the player may read, written in a script
                       rather than the text table
  D6  numbers_in_code  a number in a game script (not a screen) rather than
                       in data/tuning (0, 1, 2, -1, 0.5 and their floats aside;
                       drawing-only views aside)

  O4c names_in_code  a townsperson's id written in a script ("wren"): what is
                     special about someone is a flag in the people table
                     (townsfolk.flags), read through Town.who / Town.marked

  O2  place_fields   one of the nine fields that held where the ranger is
                     before Place did (outdoor_pos, in_town...), named in a
                     script, or a write of what Place holds (riding, facing,
                     at): ask session.place, and move with travel (D4)

  O5   load_fallbacks  a load that asks whether a save has a key, or gives a value
                       in case it hasn't: d.get("day", 0) or d.has("day") (or "day" in d["x"]) in a
                       from_dict. The save system has already refused a save
                       without its parts, so loading reads d["day"] (D5). Asking
                       the content or the owner's own fields is no fallback.
                       A new game never loads an empty save (from_dict({})), and
                       only the save system makes a save's numbers whole.

  (load_fallbacks is a fixed zero since O5 piece s3, place_fields since O2 piece p2, D2 since O3c piece c3, D1 since c4, and names_in_code since
  O4c piece c3: not ratchets.)
  D13  money_words     money called "gold", "dollars" or "g" ("40 gold", "{n}g", "%dg", "$%d"),
                       in the words of any content table or in a script: a
                       fixed zero since O6a. A row says "{n_coins}" and the
                       text function writes "40 coins"
  O3   session_size     game_session.gd, talking.gd (M2's four townsfolk) and the park's
                       three files (M2's park in spring)
                       stay under 1,500 lines with no function over 60 (O3c
                       piece c2): not a ratchet, a fixed limit

Not scanned: scripts/debug/ (the F1 panel and the report box are the lab's
tools and reach into systems on purpose), and TownCheck's reports (words for
the lab, not the player).

Run: python -I tools/check_rules.py [--update] [--list RULE]
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASELINE = os.path.join(ROOT, "tests", "rule_baseline.json")
RULES = ("owner_writes", "foreign_emit", "words_in_code", "numbers_in_code", "names_in_code", "place_fields", "load_fallbacks")
RECORD = {"owner_writes": "D1", "foreign_emit": "D2", "words_in_code": "D6", "numbers_in_code": "D6", "names_in_code": "O4c", "place_fields": "D4", "load_fallbacks": "D5"}


def townsfolk():
    """The people table's ids: a script may not name one (O4c piece c3)."""
    with open(os.path.join(ROOT, "data", "content", "townsfolk.json"), encoding="utf-8") as f:
        return {str(r["id"]) for r in json.load(f)["rows"]}


NAMES = townsfolk()

HANDLES = r"(?:s\(\)|g|gs|session|_s|game)"
SMALL = {"0", "1", "2", "-1", "0.0", "1.0", "2.0", "0.5", "-1.0", "0.25", "0.75"}
QUIET_CALLS = re.compile(r"\b(print|prints|printerr|push_error|push_warning|assert|log_event|print_debug|get_node|load|preload|has_method|connect|set_meta|get_meta|has_meta|is_action_pressed|is_action_released|is_action_just_pressed)\s*\(")


def systems():
    """The session's systems: GameSession's fields typed with a class of ours."""
    classes = set()
    for f in glob.glob(os.path.join(ROOT, "scripts", "**", "*.gd"), recursive=True):
        m = re.search(r"^class_name (\w+)", open(f, encoding="utf-8").read(), re.M)
        if m:
            classes.add(m.group(1))
    gs = open(os.path.join(ROOT, "scripts", "game", "game_session.gd"), encoding="utf-8").read()
    return sorted(n for n, t in re.findall(r"^var (\w+): (\w+)", gs, re.M) if t in classes and n not in ("tuning", "content"))


def split_line(line):
    """(code with strings blanked, [string literals]); comments dropped."""
    code, strings, i, n = [], [], 0, len(line)
    while i < n:
        c = line[i]
        if c == "#":
            break
        if c in "\"'":
            q = c
            if line.startswith(q * 3, i):
                return "".join(code), strings  # a docstring: skip the rest
            j = i + 1
            buf = []
            while j < n and line[j] != q:
                if line[j] == "\\" and j + 1 < n:
                    buf.append(line[j:j + 2])
                    j += 2
                    continue
                buf.append(line[j])
                j += 1
            strings.append("".join(buf))
            code.append(q + q)
            i = j + 1
            continue
        code.append(c)
        i += 1
    return "".join(code), strings


def scan_file(path, sysnames):
    rel = os.path.relpath(path, ROOT).replace("\\", "/")
    is_session = rel == "scripts/game/game_session.gd"
    is_screen = rel.startswith("scripts/ui/") or re.search(r"(_view|_sprite|/polish|/shadow|/hint_overlay)\.gd$", rel) is not None
    lab_words = rel == "scripts/town/town_check.gd"
    sysre = "(?:" + "|".join(map(re.escape, sysnames)) + ")"
    via = r"(?:%s\.)" % HANDLES + ("?" if is_session else "")
    write_re = re.compile(r"(?<![\w.])%s%s\.\w+(?:\[[^\]]*\])*\s*(?:=(?!=)|\+=|-=|\*=|/=)" % (via, sysre))
    mutate_re = re.compile(r"(?<![\w.])%s%s\.\w+\.(?:append|append_array|erase|clear|merge|push_back|push_front|pop_back|pop_front|remove_at|insert|sort|shuffle)\(" % (via, sysre))
    emit_re = re.compile(r"(?<![\w])([A-Za-z_][\w]*(?:\(\))?(?:\.[A-Za-z_]\w*(?:\(\))?)*)\.(\w+)\.emit(?:\.call_deferred)?\(")
    num_re = re.compile(r"(?<![\w.\]])(-?\d+\.\d+|-?\d+)(?![\w.])")
    words_re = re.compile(r"[A-Za-z][a-z']+[ ,.!?;:]+[A-Za-z][a-z']*")
    # The session's own names for them, and those that were nobody else's.
    place_re = re.compile(r"(?<![\w.])(?:%s|session\(\)|_s\.get_ref\(\))\.(?:location|in_town|facing|is_indoors|ranger_tile|ranger_pos)\b"
                          r"|(?<!place)\.riding\b|(?<!\w)(?:outdoor_pos|interior_pos|town_pos|town_inside|door_in|_near_place)\b"
                          r"|(?<!\w)place\.(?:riding|facing|at|maps|_\w+)\s*(?:=(?!=)|\+=|-=)" % HANDLES)
    found = {r: [] for r in RULES}
    found["load_fallbacks"] = ["%s:%d" % (rel, no) for no in load_fallbacks(open(path, encoding="utf-8").read())]
    for no, raw in enumerate(open(path, encoding="utf-8").read().splitlines(), 1):
        code, strings = split_line(raw)
        s = code.strip()
        if not s:
            continue
        where = "%s:%d" % (rel, no)
        if any(t in NAMES for t in strings):
            found["names_in_code"].append(where)
        if write_re.search(code) or mutate_re.search(code):
            found["owner_writes"].append(where)
        if place_re.search(code):
            found["place_fields"].append(where)
        for m in emit_re.finditer(code):
            if m.group(1) != "self":
                found["foreign_emit"].append(where)
        if strings and not lab_words and not QUIET_CALLS.search(code) and not s.startswith(("const ", "@")):
            for t in strings:
                if words_re.search(t) and not re.fullmatch(r"[\w./:%*-]+", t) and not t.startswith(("res://", "user://")):
                    found["words_in_code"].append(where)
                    break
        if not is_screen and not s.startswith(("const ", "@", "enum ", "class_name", "extends")) and not QUIET_CALLS.search(code):
            bare = re.sub(r"\b(Vector2i?|Color8?|Rect2i?)\([^)]*\)", "", code)
            bare = re.sub(r"\[\s*-?\d+\s*\]", "", bare)  # indexes: [3]
            for m in num_re.finditer(bare):
                if m.group(1) not in SMALL:
                    found["numbers_in_code"].append(where)
                    break
    return rel, found


LOADER = re.compile(r"^func \w*from_(?:dict|array)\w*\((\w+)")
# What a loader may ask .has( of: the content's tables, or the owner's own fields.
OWN_HAS = re.compile(r"(?<![\w.])(\w+)\.has\(")


def load_fallbacks(text):
    """The line numbers of save fallbacks: .get( in a loader, .has( on anything
    in it that came from the save, or an empty save loaded as a new game."""
    lines = text.split("\n")
    fields = {m.group(1) for m in re.finditer(r"^(?:static )?var (\w+)", text, re.M)} | {"content"}
    out, inside, holds = [], False, set()
    for no, raw in enumerate(lines, 1):
        code, _ = split_line(raw)
        if re.search(r"from_dict\(\{\s*\}\)|\"from_dict\", \{\s*\}", raw) and not raw.strip().startswith("#"):
            out.append(no)
        if raw and raw[0] not in "\t #":
            inside = LOADER.match(raw) is not None
        if not inside:
            continue
        if ".get(" in code and not re.search(r"\(get\(|(?<!\.)\bget\(", code):
            out.append(no)
        elif re.search(r"\b(?:if|elif|and|or|not|else)\b.*\bin \w+\[", code):
            out.append(no)
        elif ".has(" in code and any(n not in fields for n in OWN_HAS.findall(code) or ["?"]):
            out.append(no)
    return out


def scan():
    sysnames = systems()
    out = {r: {} for r in RULES}
    where = {r: [] for r in RULES}
    for path in sorted(glob.glob(os.path.join(ROOT, "scripts", "**", "*.gd"), recursive=True)):
        if os.path.relpath(path, ROOT).replace("\\", "/").startswith("scripts/debug/"):
            continue
        rel, found = scan_file(path, sysnames)
        for r in RULES:
            if found[r]:
                out[r][rel] = len(found[r])
                where[r].extend(found[r])
    return out, where


PLANTED = """extends RefCounted
func f() -> void:
	g.park.deliver_to = "kiln"
	g.message.emit(content.text("msg_ok"))
	label.text = "Welcome to the park, ranger"
	if wait > 45:
		pass
	var fine := g.park.deliver_to == "kiln"
	changed.emit()
	print("Some words for the lab")
	var n := 1
	if person == "wren":
		pass
	g.place.travel({"map": g.outdoor_pos}, "door")
	var still := g.place.in_town()
	session().place.riding = "cart"
	var on := g.place.riding == "cart"
func new_game() -> void:
	from_dict({})
var known := {}
func from_dict(d: Dictionary) -> void:
	day = int(d.get("day", 0))
	if d.has("week"):
		week = d["week"]
	if known.has("a") and content.has("jobs", "a"):
		day = int(d["day"])
	for e: Dictionary in d["rows"]:
		if e.has("n"):
			pass
		if "n" in d["rows"]:
			pass
func other(d: Dictionary) -> void:
	day = int(d.get("day", 0))
"""


SESSION = os.path.join(ROOT, "scripts", "game", "game_session.gd")
TALKING = os.path.join(ROOT, "scripts", "town", "talking.gd")
PARK = [os.path.join(ROOT, "scripts", "park", f) for f in ("park.gd", "park_visitors.gd", "park_office.gd")]
JOBS = [os.path.join(ROOT, "scripts", "game", f) for f in ("jobs.gd", "job_step_checks.gd", "job_templates.gd", "job_pages.gd")]
SESSION_MAX_LINES = 1500
SESSION_MAX_FUNC = 60
MAIN = os.path.join(ROOT, "scripts", "game", "main.gd")   # the screen host, split in O6b
MAIN_MAX_LINES = 1300


def func_lengths(text):
    """[(name, first line, length)] for each func: its header to its last indented line."""
    lines = text.split("\n")
    out = []
    for i, l in enumerate(lines):
        m = re.match(r"^(?:static )?func (\w+)", l)
        if not m:
            continue
        last = i
        for k in range(i + 1, len(lines)):
            if lines[k].strip() == "":
                continue
            if lines[k][0] not in "\t ":
                break
            last = k
        out.append((m.group(1), i + 1, last - i + 1))
    return out


# "gold" as a colour is fine: these are the rows that mean it (or a heart of gold).
GOLD_COLOUR = {"rock_name_fools_gold", "item_feather_magic_owl", "item_desc_feather_magic_owl", "yr_wisp_arrived", "tf_summer_eve_sol", "ta_wren_p_bev_82", "hb_ta_hester_creek_0", "morning.content.10", "rare.sit_water.2"}
MONEY_WORDS = re.compile(r"\bdollars?\b|(?:\d|\}|%d) ?g\b|\$(?:\d|\{|%d)|(?:\d|\}|%d|\b[Tt]en) gold\b")
ANY_GOLD = re.compile(r"\bgold\b", re.I)


def money_words():
    """Every line that calls money gold or g: [where: words]."""
    out = []

    def walk(v, where, row, key):
        if isinstance(v, str):
            if key != "note" and not key.startswith("_") and (MONEY_WORDS.search(v) or (row not in GOLD_COLOUR and " " in v and ANY_GOLD.search(v))):
                out.append("%s %s: %s" % (where, row, v[:70].replace("\n", " ")))
        elif isinstance(v, dict):
            for k, x in v.items():
                walk(x, where, str(v.get("id", row)), k)
        elif isinstance(v, list):
            for x in v:
                walk(x, where, row, key)

    for path in sorted(glob.glob(os.path.join(ROOT, "data", "content", "*.json"))):
        with open(path, encoding="utf-8") as f:
            walk(json.load(f).get("rows", []), os.path.basename(path), "", "")
    for path in sorted(glob.glob(os.path.join(ROOT, "scripts", "**", "*.gd"), recursive=True)):
        rel = os.path.relpath(path, ROOT).replace("\\", "/")
        if rel.startswith("scripts/debug/"):
            continue
        with open(path, encoding="utf-8") as f:
            for no, raw in enumerate(f, 1):
                if any(MONEY_WORDS.search(t) for t in split_line(raw)[1]):
                    out.append("%s:%d" % (rel, no))
    return out


def session_size(path=SESSION, most=SESSION_MAX_LINES):
    """What breaks the limits on a split file (GameSession since O3c, the Talk
    owner since M2's four townsfolk, main.gd since O6b): too many lines, or a long function."""
    name = os.path.basename(path)
    with open(path, encoding="utf-8") as f:
        text = f.read()
    problems = []
    n = text.count("\n") + (0 if text.endswith("\n") else 1)
    if n >= most:
        problems.append("%s is %d lines (under %d)" % (name, n, most))
    for fn, at, size in func_lengths(text):
        if size > SESSION_MAX_FUNC:
            problems.append("%s() at %s:%d is %d lines (at most %d)" % (fn, name, at, size, SESSION_MAX_FUNC))
    return problems


def self_test():
    """Each rule catches its planted line, and the clean lines pass."""
    import tempfile
    d = tempfile.mkdtemp()
    path = os.path.join(d, "planted.gd")
    with open(path, "w", encoding="utf-8") as f:
        f.write(PLANTED)
    _, found = scan_file(path, ["park", "jobs"])
    lines = {r: [int(w.rsplit(":", 1)[1]) for w in found[r]] for r in RULES}
    want = {"owner_writes": [3], "foreign_emit": [4], "words_in_code": [5], "numbers_in_code": [6], "names_in_code": [12], "place_fields": [14, 16], "load_fallbacks": [19, 22, 23, 28, 30]}
    if lines != want:
        print("rule scans self-test FAILED: found %s, wanted %s" % (lines, want))
        return False
    if not all(MONEY_WORDS.search(x) for x in ("40 gold", "{n}g", "$%d", "%dg", "Ten gold")) or MONEY_WORDS.search("{n_coins} for 3 good logs"):
        print("rule scans self-test FAILED: the money words check")
        return False
    long_body = "func a() -> void:\n" + "\tpass\n" * SESSION_MAX_FUNC + "\n\nfunc b() -> void:\n\tpass\n"
    big = os.path.join(d, "session.gd")
    with open(big, "w", encoding="utf-8") as f:
        f.write(long_body)
    if [p.split("(")[0] for p in session_size(big)] != ["a"]:
        print("rule scans self-test FAILED: the session size check missed a long function")
        return False
    return True


def main():
    args = sys.argv[1:]
    if not self_test():
        return 1
    counts, where = scan()
    if "--list" in args:
        rule = args[args.index("--list") + 1]
        print("\n".join(where[rule]))
        return 0
    base = {}
    if os.path.exists(BASELINE):
        with open(BASELINE, encoding="utf-8") as f:
            base = json.load(f).get("counts", {})
    worse, better = [], []
    for r in RULES:
        old = base.get(r, {})
        for rel, n in sorted(counts[r].items()):
            if n > int(old.get(rel, 0)):
                worse.append("%s (%s) %s: %d, was %d" % (r, RECORD[r], rel, n, int(old.get(rel, 0))))
        for rel, n in sorted(old.items()):
            if counts[r].get(rel, 0) < int(n):
                better.append("%s %s: %d, was %d" % (r, rel, counts[r].get(rel, 0), int(n)))
    totals = ", ".join("%s %s %d" % (RECORD[r], r, sum(counts[r].values())) for r in RULES)
    if "--update" in args:
        if worse and "--allow-worse" not in args:
            print("rule scans: not updating, these went up:\n  " + "\n  ".join(worse))
            return 1
        with open(BASELINE, "w", encoding="utf-8", newline="\n") as f:
            json.dump({"note": "The rule scans' ratchet (tools/check_rules.py): counts per rule per file. A count may only go down; --update writes it back once it has.",
                       "counts": counts}, f, indent=1, sort_keys=True)
            f.write("\n")
        print("rule scans: baseline written (%s)" % totals)
        return 0
    if better:
        print("rule scans: %d count(s) went down; run python -I tools/check_rules.py --update to tighten the ratchet:\n  %s" % (len(better), "\n  ".join(better[:10])))
    # D2 reached zero in O3c piece c3: from then on it is a fixed limit, not a ratchet.
    borrowed = where["foreign_emit"]
    if borrowed:
        print("rule scans FAILED: D2 is at zero since O3c c3, and a signal is sent on another object (call its owner's function, for a message the session's tell):\n  " + "\n  ".join(borrowed[:10]))
        return 1
    # D1 reached zero in O3c piece c4: likewise a fixed limit.
    writes = where["owner_writes"]
    if writes:
        print("rule scans FAILED: D1 is at zero since O3c c4, and a system writes another system's field (call a function of the field's owner):\n  " + "\n  ".join(writes[:10]))
        return 1
    # Money is coins (D13), one way of saying it since O6a: a fixed zero.
    gold = money_words()
    if gold:
        print("rule scans FAILED: %d line(s) call money gold or g (D13: money is coins; write {n_coins} in the row):\n  " % len(gold) + "\n  ".join(gold[:80]))
        return 1
    # Names in code reached zero in O4c piece c3: a fixed limit too.
    named = where["names_in_code"]
    if named:
        print("rule scans FAILED: a script names a townsperson (names in code is at zero since O4c c3; give them a flag in the people table and ask Town.who or Town.marked):\n  " + "\n  ".join(named[:10]))
        return 1
    # Where the ranger is, one owner since O2 piece p3 (D4): a fixed zero.
    named = where["place_fields"]
    if named:
        print("rule scans FAILED: a script names an old position field, or writes what Place holds (D4: ask session.place, and move the ranger with its travel):\n  " + "\n  ".join(named[:10]))
        return 1
    # Loading reads plainly since O5 piece s3 (D5): a fixed zero.
    named = where["load_fallbacks"]
    if named:
        print("rule scans FAILED: a load falls back when a save has no such key (D5: read d[\"key\"]; the save system refuses a save without it, and new_game sets its own values):\n  " + "\n  ".join(named[:10]))
        return 1
    size = [p for f in [SESSION, TALKING] + PARK for p in session_size(f)] + session_size(MAIN, MAIN_MAX_LINES) + [p for f in JOBS for p in session_size(f) if " lines (under " in p]
    if size:
        print("rule scans FAILED: a split file is over its limits:\n  " + "\n  ".join(size))
        return 1
    if worse:
        print("rule scans FAILED: a rule is broken in more places than before (see docs/decisions/):\n  " + "\n  ".join(worse))
        print("  To see where: python -I tools/check_rules.py --list <rule>")
        return 1
    print("rule scans passed (%s; none went up)" % totals)
    return 0


if __name__ == "__main__":
    sys.exit(main())
