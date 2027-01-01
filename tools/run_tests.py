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

Run: python tools/run_tests.py [--godot PATH] [--mode job|full] [--parts N] [filter]
--parts 3 runs the same tests in three Godots at once, each with its own
files and its own save folder; the run fails if any file is not accounted for.
--mode full starts every test's new game in A full life (Phase 7).
The Godot path can also be set with the GODOT environment variable.
"""
import argparse
import concurrent.futures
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
                pat = line.split(" # ")[0]
                # "@test_file:test_name regex" holds for that one test only
                # (M0 fix 2: noise is never excused across the whole run).
                scope = None
                if pat.startswith("@"):
                    scope, pat = pat[1:].split(" ", 1)
                out.append((scope, re.compile(pat)))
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
        if line.startswith("  FILE  "):
            continue
        if not line.strip() or any((sc is None or sc == current) and n.search(line) for sc, n in noise):
            continue
        print(line)
        if ERROR_RE.search(line):
            errors.append((current, line.strip()))
    return errors


def scan_self_test():
    """The error scan catches a planted error line, and lets noise and the
    RUN markers through (Player Bot Spec acceptance line 1)."""
    import io
    import contextlib
    noise = load_noise()
    # M0 fix 2: a scoped noise line holds only in its own test, and an
    # error that merely mentions "leaked" is still an error.
    planted = ("  RUN  test_x:test_y\nSCRIPT ERROR: planted\nWARNING: ObjectDB instances leaked at exit\n"
               "ERROR: Parse JSON failed elsewhere\nSCRIPT ERROR: a leaked handle\n"
               "ERROR: 8 RID allocations of type 'PN13RendererDummy14TextureStorage12DummyTextureE' were leaked at exit.\n"
               "  RUN  test_buildings:test_bad_saves_fail_clearly\nERROR: Parse JSON failed here\n")
    with contextlib.redirect_stdout(io.StringIO()):
        errs = scan_output(planted, noise)
    ok = errs == [("test_x:test_y", "SCRIPT ERROR: planted"), ("test_x:test_y", "ERROR: Parse JSON failed elsewhere"), ("test_x:test_y", "SCRIPT ERROR: a leaked handle")]
    print("error scan self-test %s" % ("passed" if ok else "FAILED: %s" % errs))
    return ok


TEST_TIMES = os.path.join(ROOT, "tracker_data", "test_times.json")


def test_files():
    """The files tests/run_tests.gd runs."""
    return sorted(f for d in ("tests", os.path.join("tests", "bot")) for f in os.listdir(os.path.join(ROOT, d))
                  if f.startswith("test_") and f.endswith(".gd"))


def split_files(files, times, parts):
    """Shares the files out, the longest first, each to the lightest part."""
    out = [[] for _ in range(parts)]
    load = [0] * parts
    for f in sorted(files, key=lambda f: (-times.get(f, 5000), f)):
        k = load.index(min(load))
        out[k].append(f)
        load[k] += times.get(f, 5000)
    return [p for p in out if p]


def file_times(text):
    """How long each file's tests took, in ms."""
    out = {}
    for f, ms in re.findall(r"^  (?:PASS)  (\w+):\w+  \((\d+) ms\)", text, re.M):
        out[f + ".gd"] = out.get(f + ".gd", 0) + int(ms)
    return out


def join_parts(results, files):
    """One result from the parts': (output, passed all). A part that stopped
    early, or a file no part finished, fails the run."""
    ok, passed, failed, text = True, 0, 0, ""
    for code, out in results:
        text += out + "\n"
        m = re.search(r"^(\d+) passed, (\d+) failed", out, re.M)
        ok &= code == 0 and m is not None
        if m:
            passed += int(m.group(1))
            failed += int(m.group(2))
    done = sorted(re.findall(r"^  FILE  (\S+)", text, re.M))
    if done != sorted(files):
        text += "ERROR: test files not finished once each: %s\n" % sorted(set(files) ^ set(done))
        ok = False
    text = re.sub(r"^(\d+ passed, \d+ failed)", r"part: \1", text, flags=re.M)
    return text + "\n%d passed, %d failed\n" % (passed, failed), ok


def parts_self_test():
    """Joining the parts: all well passes; a part that died or a file left out fails."""
    good = (0, "  PASS  test_a:test_x  (5 ms)\n  FILE  test_a.gd\n\n2 passed, 0 failed  (1 s)\n")
    more = (0, "  FILE  test_b.gd\n\n3 passed, 0 failed  (1 s)\n")
    both = ["test_a.gd", "test_b.gd"]
    text, ok = join_parts([good, more], both)
    fine = ok and re.search(r"^(\d+) passed, (\d+) failed", text, re.M).group(1) == "5"
    fine &= not join_parts([good], both)[1]
    fine &= not join_parts([good, (3221225477, "  FILE  test_b.gd\n")], both)[1]
    fine &= not join_parts([good, (1, "  FILE  test_b.gd\n\n3 passed, 1 failed\n")], both)[1]
    fine &= sorted(sum(split_files(both, {"test_a.gd": 9}, 2), [])) == both
    print("parts self-test %s" % ("passed" if fine else "FAILED"))
    return fine


def run_parts(cmd, env, parts):
    """The Godot tests in several Godots at once, each with its own user folder."""
    times = {}
    if os.path.exists(TEST_TIMES):
        with open(TEST_TIMES, encoding="utf-8") as f:
            times = json.load(f)
    files = test_files()
    home = tempfile.mkdtemp(prefix="sr_tests_")

    def one(job):
        n, names = job
        mine = dict(env, APPDATA=os.path.join(home, str(n)))
        os.makedirs(mine["APPDATA"])
        # Into a file, so a part that runs out of time still says where it was.
        log = os.path.join(home, "part_%d.txt" % n)
        with open(log, "w", encoding="utf-8") as f:
            try:
                code = subprocess.run(cmd + ["--", "files=" + ",".join(names)], env=mine, stdout=f, stderr=subprocess.STDOUT, timeout=5400).returncode   # three at once took 53 minutes each, 1 Jan
            except subprocess.TimeoutExpired:
                code = 124
        with open(log, encoding="utf-8", errors="replace") as f:
            out = f.read()
        if code == 124:
            out += "\nERROR: part %d ran out of time; the last test begun: %s\n" % (n + 1, (re.findall(r"^  RUN  (\S+)", out, re.M) or ["none"])[-1])
        return code, out
    try:
        with concurrent.futures.ThreadPoolExecutor(parts) as pool:
            results = list(pool.map(one, enumerate(split_files(files, times, parts))))
    finally:
        shutil.rmtree(home, ignore_errors=True)
    return join_parts(results, files)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--godot", default=os.environ.get("GODOT", DEFAULT_GODOT))
    ap.add_argument("filter", nargs="?", default="")
    ap.add_argument("--mode", choices=["job", "full"], default="job", help="the way to play new test games start in (Phase 7: every test runs in both)")
    ap.add_argument("--seeds", type=int, default=0, help="golden/styles: how many seeds (default 1)")
    ap.add_argument("--goals", type=int, default=0, help="golden/styles: stop after this many goals")
    ap.add_argument("--parts", type=int, default=1, choices=[1, 2, 3], help="how many Godots share the tests (whole runs only)")
    args = ap.parse_args()
    ok = True
    ok &= scan_self_test()
    ok &= parts_self_test()
    # M0 step 5: the files tested, for the commit check (tools/commit_check.py).
    import commit_check
    tested = commit_check.fingerprint()

    print("== data check")
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_data.py")]).returncode == 0
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_data.py"), "--self-test"]).returncode == 0
    print("== bake check")
    ok &= bake_check()
    ok &= ring_one_check()
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_area_walls.py")]).returncode == 0
    print("== rule scans")
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_rules.py")]).returncode == 0
    print("== retired scripts")
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_retired_scripts.py")]).returncode == 0
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_retired_scripts.py"), "--self-test"]).returncode == 0
    print("== system map")
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_system_map.py"), "--self-test"]).returncode == 0
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_system_map.py")]).returncode == 0
    print("== stop hook")
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "stop_check.py"), "--self-test"]).returncode == 0
    print("== report reader")
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "tracker", "read_report.py"), "--self-test"]).returncode == 0
    print("== wiki check")
    ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, "check_wiki.py"), "--build"]).returncode == 0
    print("== godot tests")
    # M0 fix 2: the import step is checked, not ignored: it must end
    # cleanly and print no errors.
    imp = subprocess.run([args.godot, "--headless", "--path", ROOT, "--import"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace", timeout=600)
    imp_errors = [l.strip() for l in imp.stdout.splitlines() if ERROR_RE.search(l) and not any(sc is None and n.search(l) for sc, n in load_noise())]
    if imp.returncode != 0 or imp_errors:
        print("== the import step failed (exit %d):" % imp.returncode)
        for l in imp_errors[:20]:
            print("   " + l)
        ok = False
    cmd = [args.godot, "--headless", "--path", ROOT, "-s", "tests/run_tests.gd"]
    if args.filter:
        cmd += ["--", args.filter]
    env = dict(os.environ, SR_MODE=args.mode)
    if args.seeds:
        env["SR_GOLDEN_SEEDS"] = str(args.seeds)
    if args.goals:
        env["SR_GOLDEN_GOALS"] = str(args.goals)
    print("   (new games start in %s)" % ("A full life" if args.mode == "full" else "Just the job"))
    if args.parts > 1 and not args.filter:
        godot_out, passed_all = run_parts(cmd, env, args.parts)
    else:
        r = subprocess.run(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace", timeout=6 * 3600 if args.filter in ("golden", "styles") else 3300)
        godot_out, passed_all = r.stdout, r.returncode == 0
    errors = scan_output(godot_out, load_noise())
    ok &= passed_all
    if not args.filter:
        os.makedirs(os.path.dirname(TEST_TIMES), exist_ok=True)
        with open(TEST_TIMES, "w", encoding="utf-8") as f:
            json.dump(file_times(godot_out), f, indent=1)
    if errors:
        print("== %d error line(s) in the log (add a line to tests/known_noise.txt only if it isn't a real error):" % len(errors))
        for test, line in errors:
            print("   %s: %s" % (test, line))
        ok = False
    print("== ALL TESTS PASSED" if ok else "== TESTS FAILED")
    # A file changed during the run: the run can't vouch for what's there now.
    if commit_check.fingerprint() != tested:
        print("   (the game's files changed during this run; the commit check will want another run)")
        tested = "changed during the run"
    write_last_run(ok, godot_out, args.filter, tested)
    sys.exit(0 if ok else 1)


def write_last_run(ok, godot_out, filt, tested=""):
    """tracker_data/last_test_run.json, for the status page (M0). Local only."""
    m = re.search(r"^(\d+) passed, (\d+) failed", godot_out or "", re.M)
    fails = re.findall(r"^FAILED: (.+)$", godot_out or "", re.M)
    rec = {"ok": bool(ok), "passed": int(m.group(1)) if m else None, "failed": int(m.group(2)) if m else None,
           "failures": fails, "filter": filt, "finished": time.strftime("%d %b %Y %H:%M"), "fingerprint": tested}
    try:
        os.makedirs(os.path.join(ROOT, "tracker_data"), exist_ok=True)
        with open(os.path.join(ROOT, "tracker_data", "last_test_run.json"), "w", encoding="utf-8") as f:
            json.dump(rec, f, indent=1)
    except OSError as e:
        print("(could not write the last test run for the status page: %s)" % e)


if __name__ == "__main__":
    main()
