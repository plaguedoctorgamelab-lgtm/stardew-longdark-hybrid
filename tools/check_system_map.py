"""O1 (M1): the system map test. docs/SYSTEM_MAP.md must stay true to the code.

Checks that:
1. every file a map row names exists (a path, or a bare file name that is
   found exactly once under scripts/, tools/, data/ or tests/);
2. every script in scripts/ and every tool in tools/ is named in some row,
   or is on EXEMPT below with a reason;
3. the map's count of content tables matches data/content/.

Run on every full run (tools/run_tests.py).

    python -I tools/check_system_map.py [--self-test]
"""
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAP = os.path.join(ROOT, "docs", "SYSTEM_MAP.md")
FILE_RE = re.compile(r"`([\w./*-]+\.(?:gd|py|json|tscn|bat|vbs|cfg|txt))(?::[\d,-]+)?`")
LOOK_IN = ("scripts", "tools", "data", "tests", "scenes", ".githooks", "tracker_data", "export")
ROOT_FILES = ("export_presets.cfg", "project.godot")

# Scripts and tools that belong to no system, each with its reason.
EXEMPT = {
    "tools/sample_lines.py": "the lab's 30-line sample sheet for Mark's emails (Voice Guide); part of no system",
}


def repo_files():
    out = []
    for top in LOOK_IN:
        for p in glob.glob(os.path.join(ROOT, top, "**", "*"), recursive=True):
            if os.path.isfile(p) and "__pycache__" not in p:
                out.append(os.path.relpath(p, ROOT).replace("\\", "/"))
    out += [f for f in ROOT_FILES if os.path.exists(os.path.join(ROOT, f))]
    return out


def check(md, files, tables):
    problems = []
    rows = [l for l in md.splitlines() if re.match(r"^\| \d+ \|", l)]
    named = set()
    by_base = {}
    for f in files:
        by_base.setdefault(os.path.basename(f), []).append(f)
    for row in rows:
        num = row.split("|")[1].strip()
        for name in FILE_RE.findall(row):
            if "*" in name:
                import fnmatch
                hits = [f for f in files if fnmatch.fnmatch(f, name)]
                if not hits:
                    problems.append("row %s names %s, which matches nothing" % (num, name))
                named.update(hits)
                continue
            if "/" in name:
                if name not in files:
                    # a path may be given from inside its folder (data/world/region.json as region.json is bare)
                    hits = [f for f in files if f.endswith("/" + name)]
                    if len(hits) != 1:
                        problems.append("row %s names %s, which does not exist" % (num, name))
                        continue
                    name = hits[0]
                named.add(name)
            else:
                hits = by_base.get(name, [])
                if not hits:
                    problems.append("row %s names %s, which does not exist" % (num, name))
                named.update(hits)
    for f in files:
        if (f.startswith("scripts/") and f.endswith(".gd")) or (f.startswith("tools/") and f.endswith(".py")):
            if f not in named and f not in EXEMPT:
                problems.append("%s is on no row of the map (add it to its system's row, or to EXEMPT with a reason)" % f)
    m = re.search(r"(\d+) content tables", md)
    if not m:
        problems.append("the map gives no count of content tables")
    elif int(m.group(1)) != tables:
        problems.append("the map counts %s content tables; data/content/ has %d" % (m.group(1), tables))
    return problems


def main():
    files = repo_files()
    tables = len([f for f in os.listdir(os.path.join(ROOT, "data", "content")) if f.endswith(".json")])
    if "--self-test" in sys.argv:
        md = "There are 2 content tables.\n| 1 | **A** | `scripts/a.gd`, `gone.gd` |\n"
        got = check(md, ["scripts/a.gd", "scripts/b.gd"], 3)
        want = ["row 1 names gone.gd, which does not exist",
                "scripts/b.gd is on no row of the map (add it to its system's row, or to EXEMPT with a reason)",
                "the map counts 2 content tables; data/content/ has 3"]
        ok = got == want
        print("system map self-test: %s" % ("passed" if ok else "FAILED: %s" % got))
        sys.exit(0 if ok else 1)
    with open(MAP, encoding="utf-8") as f:
        md = f.read()
    problems = check(md, files, tables)
    for p in problems:
        print("system map: " + p)
    if problems:
        print("system map check FAILED: %d problems" % len(problems))
        sys.exit(1)
    print("system map check passed: every named file exists, every script and tool is on the map, %d tables" % tables)


if __name__ == "__main__":
    main()
