"""M0 fix 3 (P8, decision D8): old generator scripts outside the content
chain would undo recent work if run. Each must refuse to run.

Runs every retired script from an empty copy of tools/ (never against the
real data) and checks it exits with code 3 and says it is retired.

    python -I tools/check_retired_scripts.py
"""
import os
import shutil
import subprocess
import sys
import tempfile

TOOLS = os.path.dirname(os.path.abspath(__file__))
RETIRED = ["gen_6b.py", "gen_6c.py", "gen_6c_text.py", "gen_0117.py"]


def main():
    bad = []
    with tempfile.TemporaryDirectory() as tmp:
        os.makedirs(os.path.join(tmp, "tools"))
        for name in RETIRED:
            src = os.path.join(TOOLS, name)
            if not os.path.exists(src):
                continue   # deleted is retired too
            dst = os.path.join(tmp, "tools", name)
            shutil.copy(src, dst)
            r = subprocess.run([sys.executable, "-I", dst], cwd=tmp, capture_output=True, text=True, timeout=60)
            if r.returncode != 3 or "retired" not in (r.stdout + r.stderr).lower():
                bad.append("%s ran (exit %d) instead of refusing" % (name, r.returncode))
    if bad:
        for b in bad:
            print("retired scripts: " + b)
        sys.exit(1)
    print("retired scripts: all %d refuse to run" % len(RETIRED))


if __name__ == "__main__":
    main()
