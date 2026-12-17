"""Runs every automated test from one command and exits with pass or fail.

1. The data check (tables, ids, references).
2. The bake check: baking twice gives identical chunks, matching the ones in
   the repository.
3. The Ranger Wiki: rebuilt, then checked (tools/check_wiki.py).
4. The Godot tests, headless, with no window. Any SCRIPT ERROR, ERROR:,
   Parse Error or push_error line in their output fails the run, unless
   tests/known_noise.txt lists it (Player Bot Spec, Stage 1).

On demand only (never in a plain run): `run_tests.py golden` plays the
golden path, `run_tests.py styles` the three play styles (tests/bot/).

Run: python tools/run_tests.py [--godot PATH] [--mode job|full] [filter]
--mode full starts every test's new game in A full life (Phase 7).
The Godot path can also be set with the GODOT environment variable.
"""
import argparse
import re
import filecmp
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.dirname(os.path.abspath(__file__))
DEFAULT_GODOT = r"C:\Godot\Godot_v4.7.2-stable_win64_console.exe"


def bake_check():
    a = tempfile.mkdtemp(prefix="bake_a_")
    b = tempfile.mkdtemp(prefix="bake_b_")
    try:
        for d in (a, b):
            r = subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "bake_world.py"), "--out", d, "--quiet"])
            if r.returncode != 0:
                print("bake check FAILED: the bake reported problems")
                return False
        names = sorted(os.listdir(os.path.join(a, "chunks")))
        same, diff, err = filecmp.cmpfiles(os.path.join(a, "chunks"), os.path.join(b, "chunks"), names, shallow=False)
        if diff or err or not all(filecmp.cmp(os.path.join(a, f), os.path.join(b, f), shallow=False) for f in ("world.json", "forage.json")):
            print("bake check FAILED: two bakes differ:", diff, err)
            return False
        repo = os.path.join(ROOT, "data", "world")
        same, diff, err = filecmp.cmpfiles(os.path.join(a, "chunks"), os.path.join(repo, "chunks"), names, shallow=False)
        if diff or err or not all(filecmp.cmp(os.path.join(a, f), os.path.join(repo, f), shallow=False) for f in ("world.json", "forage.json")):
            print("bake check FAILED: the stored chunks are out of date; run python tools/bake_world.py", diff[:5], err[:5])
            return False
        print("bake check passed: two bakes identical, %d chunks match the repository" % len(names))
        return True
    finally:
        shutil.rmtree(a, ignore_errors=True)
        shutil.rmtree(b, ignore_errors=True)


def ring_one_check():
    """Ring one must come out of the region bake exactly as phase one built
    it, except for the tiles listed as changed on purpose where ring two
    joins it."""
    sys.path.insert(0, TOOLS)
    import bake_world as bw
    with open(bw.LAYOUT, encoding="utf-8") as f:
        L = json.load(f)
    with open(bw.STRUCTURES, encoding="utf-8") as f:
        structures = {r["id"]: r for r in json.load(f)["rows"]}
    r1 = bw.bake_ring_one(L, structures)
    world_dir = os.path.join(ROOT, "data", "world")
    with open(os.path.join(world_dir, "world.json"), encoding="utf-8") as f:
        meta = json.load(f)
    ox, oy = meta["ring_one_offset"]
    edits = {tuple(t) for t in meta["ring_one_edits"]}
    codes = bw.GROUND_CODES
    cs = meta["chunk_size"]
    wrong = []
    objs = {}
    for cy in range(oy // cs, (oy + r1["H"]) // cs):
        for cx in range(ox // cs, (ox + r1["W"]) // cs):
            with open(os.path.join(world_dir, "chunks", "c_%d_%d.json" % (cx, cy)), encoding="utf-8") as f:
                c = json.load(f)
            for ly in range(cs):
                for lx in range(cs):
                    x, y = cx * cs + lx, cy * cs + ly
                    if (x, y) in edits:
                        continue
                    if c["ground"][ly][lx] != codes[r1["ground"][y - oy][x - ox]] or (c["solid"][ly][lx] == "1") != r1["solid"][y - oy][x - ox]:
                        wrong.append((x, y))
            for lx, ly, k in c["objects"]:
                objs[(cx * cs + lx, cy * cs + ly)] = k
    for (x, y), k in r1["objects"].items():
        t = (x + ox, y + oy)
        if t not in edits and objs.get(t) != k:
            wrong.append(t)
    for t, k in objs.items():
        if t not in edits and r1["objects"].get((t[0] - ox, t[1] - oy)) != k:
            wrong.append(t)
    if wrong:
        print("ring one check FAILED: %d tiles differ from phase one, first %s" % (len(wrong), wrong[:3]))
        return False
    print("ring one check passed: unchanged apart from %d tiles where ring two joins it" % len(edits))
    return True


ERROR_RE = re.compile(r"SCRIPT ERROR|^\s*ERROR:|Parse Error|push_error")


def load_noise(path=None):
    """tests/known_noise.txt: one regex a line, its reason after " # "."""
    path = path or os.path.join(ROOT, "tests", "known_noise.txt")
    out = []
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            for line in f:
                line = line.rstrip("\n")
                if not line.strip() or line.lstrip().startswith("#"):
                    continue
                out.append(re.compile(line.split(" # ")[0]))
    return out


def scan_output(text, noise):
    """Prints the run's lines without the noise and the RUN markers, and
    returns the error lines as (test, line)."""
    errors = []
    current = "(before any test)"
    for line in text.splitlines():
        if line.startswith("  RUN  "):
            current = line[7:].strip()
            continue
        if not line.strip() or any(n.search(line) for n in noise):
            continue
        print(line)
        if ERROR_RE.search(line):
            errors.append((current, line.strip()))
    return errors


def load_known():
    """tests/known_failures.json: {test: entry}. Each entry names a tracker item."""
    path = os.path.join(ROOT, "tests", "known_failures.json")
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as f:
        return {e["test"]: e for e in json.load(f) if isinstance(e, dict) and e.get("test")}


def scan_self_test():
    """The error scan catches a planted error line, and lets noise and the
    RUN markers through (Player Bot Spec acceptance line 1)."""
    import io
    import contextlib
    noise = load_noise()
    planted = "  RUN  test_x:test_y\nSCRIPT ERROR: planted\nObjectDB instances leaked at exit\n"
    with contextlib.redirect_stdout(io.StringIO()):
        errs = scan_output(planted, noise)
    ok = errs == [("test_x:test_y", "SCRIPT ERROR: planted")]
    print("error scan self-test %s" % ("passed" if ok else "FAILED: %s" % errs))
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--godot", default=os.environ.get("GODOT", DEFAULT_GODOT))
    ap.add_argument("filter", nargs="?", default="")
    ap.add_argument("--mode", choices=["job", "full"], default="job", help="the way to play new test games start in (Phase 7: every test runs in both)")
    ap.add_argument("--seeds", type=int, default=0, help="golden/styles: how many seeds (default 1)")
    ap.add_argument("--goals", type=int, default=0, help="golden/styles: stop after this many goals")
    args = ap.parse_args()
    ok = True
    ok &= scan_self_test()

    print("== data check")
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_data.py")]).returncode == 0
    print("== bake check")
    ok &= bake_check()
    ok &= ring_one_check()
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_area_walls.py")]).returncode == 0
    print("== wiki check")
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_wiki.py"), "--build"]).returncode == 0
    print("== godot tests")
    subprocess.run([args.godot, "--headless", "--path", ROOT, "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
    cmd = [args.godot, "--headless", "--path", ROOT, "-s", "tests/run_tests.gd"]
    if args.filter:
        cmd += ["--", args.filter]
    env = dict(os.environ, SR_MODE=args.mode)
    if args.seeds:
        env["SR_GOLDEN_SEEDS"] = str(args.seeds)
    if args.goals:
        env["SR_GOLDEN_GOALS"] = str(args.goals)
    print("   (new games start in %s)" % ("A full life" if args.mode == "full" else "Just the job"))
    r = subprocess.run(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace", timeout=6 * 3600 if args.filter in ("golden", "styles") else 2400)
    errors = scan_output(r.stdout, load_noise())
    ok &= r.returncode == 0
    known = load_known()
    known_errs = [e for e in errors if e[0] in known]
    errors = [e for e in errors if e[0] not in known]
    if known_errs:
        print("== %d error line(s) from known failures (not failing the run):" % len(known_errs))
        for test in sorted(set(t for t, _ in known_errs)):
            print("   KNOWN  %s  (tracker #%s)" % (test, known[test].get("tracker_id", "?")))
    if errors:
        print("== %d error line(s) in the log (add a line to tests/known_noise.txt only if it isn't a real error):" % len(errors))
        for test, line in errors:
            print("   %s: %s" % (test, line))
        ok = False
    print("== ALL TESTS PASSED" if ok else "== TESTS FAILED")
    write_last_run(ok, r.stdout, args.filter)
    sys.exit(0 if ok else 1)


def write_last_run(ok, godot_out, filt):
    """tracker_data/last_test_run.json, for the status page (M0). Local only."""
    m = re.search(r"(\d+) passed, (\d+) failed", godot_out or "")
    fails = re.findall(r"^FAILED: (.+)$", godot_out or "", re.M)
    rec = {"ok": bool(ok), "passed": int(m.group(1)) if m else None, "failed": int(m.group(2)) if m else None,
           "failures": fails, "filter": filt, "finished": time.strftime("%d %b %Y %H:%M")}
    try:
        os.makedirs(os.path.join(ROOT, "tracker_data"), exist_ok=True)
        with open(os.path.join(ROOT, "tracker_data", "last_test_run.json"), "w", encoding="utf-8") as f:
            json.dump(rec, f, indent=1)
    except OSError as e:
        print("(could not write the last test run for the status page: %s)" % e)


if __name__ == "__main__":
    main()
