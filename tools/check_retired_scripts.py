"""D8 (content is edited where it lives): the content generator chain is
retired. O1 (18 Dec 2026, Mark's answer 3) deleted every tools/gen_*.py
except gen_wiki.py, which only reads content to build the Ranger Wiki.
Git keeps their history; a kept copy could be run by mistake and undo work.

This check fails if any generator script is back, so nothing can quietly
recreate one. Run on every commit (tools/commit_check.py) and in every full
run (tools/run_tests.py).

    python -I tools/check_retired_scripts.py
"""
import glob
import os
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
ALLOWED = {"gen_wiki.py"}
# Other writers retired in O1: their output is now edited where it lives.
RETIRED_ALSO = {"bake_town.py"}   # data/world/town.json


def found(tools_dir=TOOLS):
    return sorted(os.path.basename(p) for p in glob.glob(os.path.join(tools_dir, "*.py"))
                  if (os.path.basename(p).startswith("gen_") and os.path.basename(p) not in ALLOWED)
                  or os.path.basename(p) in RETIRED_ALSO)


def main():
    if "--self-test" in sys.argv:
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            for n in ("gen_wiki.py", "gen_regions.py", "bake_town.py", "bake_world.py"):
                open(os.path.join(d, n), "w").close()
            ok = found(d) == ["bake_town.py", "gen_regions.py"]
        print("retired scripts self-test: %s" % ("passed" if ok else "FAILED"))
        sys.exit(0 if ok else 1)
    back = found()
    if back:
        print("retired scripts FAILED: generator scripts are back (D8: edit content in its table): " + ", ".join(back))
        sys.exit(1)
    print("retired scripts: none (the generator chain is retired; only gen_wiki.py, which reads)")


if __name__ == "__main__":
    main()
