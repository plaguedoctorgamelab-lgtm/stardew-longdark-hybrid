"""Blocks a broken commit (M0 step 5). Run by the git hook .githooks/pre-commit
(git config core.hooksPath .githooks), or by hand: python -I tools/commit_check.py

1. The fast checks, every commit (seconds): the data check, the rule scans
   and the retired-scripts guard.
2. A commit that changes the game (anything but docs, notes, the wiki and the
   lab's own pages) also needs a full test run that PASSED on exactly the
   files being committed: tools/run_tests.py records a fingerprint of the
   files it tested, and it must match the files here now, with nothing in
   them left unstaged. Docs-only commits skip this. Because the run tests
   every game file on disk, nothing else may be left out of the commit
   either: no game file with unstaged changes, and no new game file not
   added (Godot's .uid and .import side files aside).

Never skip it with --no-verify (CLAUDE.md: never commit with failing tests).
"""
import hashlib
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "tools")
LAST_RUN = os.path.join(ROOT, "tracker_data", "last_test_run.json")
NOT_GAME = ("docs/", "wiki/", "tracker_data/", "tools/status/", "tools/tracker/", "export/", ".githooks/", "export_presets.cfg")


def _git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, encoding="utf-8", errors="replace").stdout


def is_game(path):
    return not path.startswith(NOT_GAME) and not path.endswith(".md")


def game_files():
    """Every file of the game git knows of, or could (not ignored), here."""
    out = _git("ls-files", "--cached", "--others", "--exclude-standard", "-z")
    return sorted(p for p in out.split("\0") if p and is_game(p) and os.path.isfile(os.path.join(ROOT, p)))


def fingerprint():
    """A hash of the game's files as they are on disk now."""
    files = game_files()
    blobs = subprocess.run(["git", "hash-object", "--stdin-paths"], cwd=ROOT, input="\n".join(files), stdout=subprocess.PIPE, text=True, encoding="utf-8").stdout.split()
    h = hashlib.sha256()
    for p, b in zip(files, blobs):
        h.update(("%s %s\n" % (p, b)).encode("utf-8"))
    return "%s:%d" % (h.hexdigest()[:20], len(files))


def main():
    ok = True
    for tool in ("check_data.py", "check_rules.py", "check_retired_scripts.py"):
        ok &= subprocess.run([sys.executable, "-I", os.path.join(TOOLS, tool)], cwd=ROOT).returncode == 0
    staged = [p for p in _git("diff", "--cached", "--name-only", "-z").split("\0") if p]
    game = [p for p in staged if is_game(p)]
    if not game:
        print("commit check: docs only, no test run needed")
    else:
        # The run tested every game file on disk, so the commit must hold
        # them all as they are: none changed but unstaged, none new but left out.
        unstaged = [p for p in _git("diff", "--name-only", "-z").split("\0") if p and is_game(p)]
        left_out = [p for p in _git("ls-files", "--others", "--exclude-standard", "-z").split("\0")
                    if p and is_game(p) and not p.endswith((".uid", ".import"))]
        if left_out:
            print("commit check FAILED: these new game files were tested but aren't in the commit (add them, or move them out):\n  " + "\n  ".join(left_out))
            ok = False
        run = {}
        if os.path.exists(LAST_RUN):
            with open(LAST_RUN, encoding="utf-8") as f:
                run = json.load(f)
        if unstaged:
            print("commit check FAILED: these have changes not staged, so what's committed isn't what was tested:\n  " + "\n  ".join(unstaged))
            ok = False
        elif not ok:
            pass
        elif not run.get("ok") or run.get("filter"):
            print("commit check FAILED: the last test run %s. Run python tools/run_tests.py (all of it) first." % (
                "was only part of the tests" if run.get("filter") else "did not pass" if run else "is not recorded"))
            ok = False
        elif run.get("fingerprint") != fingerprint():
            print("commit check FAILED: the game's files changed since the last full test run passed (%s). Run python tools/run_tests.py again." % run.get("finished", "?"))
            ok = False
        else:
            print("commit check: the full test run of %s passed on these files (%s passed)" % (run.get("finished", "?"), run.get("passed", "?")))
    if not ok:
        print("== COMMIT BLOCKED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
