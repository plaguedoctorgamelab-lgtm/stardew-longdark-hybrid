"""The lab's Stop hook (M0 step 5): the lab can't report "done" with failing tests.

Claude Code runs this when the lab is about to end its turn (.claude/settings.json, hooks.Stop).
It reads the last test run (tracker_data/last_test_run.json, written by tools/run_tests.py) and
the game files on disk (the fingerprint tools/commit_check.py uses):

- The last run failed and the files are the ones it tested: the stop is blocked, and the lab is
  told which tests failed, to fix them or to say plainly that they fail.
- The game files changed since the last run: the stop goes ahead, with a note that the work on
  disk hasn't been tested yet.
- Otherwise (the last run passed on exactly these files, or there is no record): nothing.

First of all it checks that STATUS.md still draws the status page (tools/status/server.py,
check(); Mark, 18 Dec): if it doesn't, the stop is blocked with what is wrong, so the page
can't break silently. Then it checks that the page is up, kept up and shows the latest files
(ensure_live(); Mark, 23 Dec). A page that is down is started again, and the lab is told; the stop
is blocked only when it can't be put right.

It never runs the tests itself (a full run is about 25 minutes). It blocks once per stop: when
Claude Code says a Stop hook already blocked this stop (stop_hook_active), it lets it go, so the
lab can never be trapped. Any error lets the stop go too.

python -I tools/stop_check.py --self-test   checks the rules above (run by tools/run_tests.py).
"""
import json
import os
import sys
import tempfile

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
import commit_check  # noqa: E402
sys.path.insert(0, os.path.join(TOOLS, "status"))
import server as status_page  # noqa: E402


def decide(hook_input, last_run, current, status_problems=(), page=((), ())):
    """The hook's answer as a dict (empty = say nothing). last_run is the record or None;
    status_problems is what status_page.check() found in STATUS.md; page is what
    status_page.ensure_live() found wrong with the running page, and what is still wrong."""
    if hook_input.get("stop_hook_active"):
        return {}
    if status_problems:
        return {"decision": "block",
                "reason": "STATUS.md no longer draws the status page properly: %s. Fix STATUS.md "
                          "(python -I tools/status/server.py --check) before ending the turn."
                          % "; ".join(status_problems)}
    was, left = page
    if left:
        return {"decision": "block",
                "reason": "The status page is not right and could not be put right: %s. Fixing it comes first "
                          "(python -I tools/status/server.py --live; tracker_data/status_page.log)." % "; ".join(left)}
    out = tests_verdict(last_run, current)
    if was and "decision" not in out:
        told = "Stop check: the status page was wrong (%s) and has been put right." % "; ".join(was)
        out = {"systemMessage": " ".join([told] + [out[k] for k in ("systemMessage",) if k in out])}
    return out


def tests_verdict(last_run, current):
    """What the last test run says about ending the turn now."""
    if not last_run:
        return {}
    tested = last_run.get("fingerprint") or ""
    same = tested == current
    if not last_run.get("ok"):
        if same:
            fails = last_run.get("failures") or []
            what = ("; ".join(fails[:10]) + (" (and %d more)" % (len(fails) - 10) if len(fails) > 10 else "")) \
                if fails else "see the log of the last run (a check outside the Godot tests failed)"
            run = "python tools/run_tests.py" + (" " + last_run["filter"] if last_run.get("filter") else "")
            return {"decision": "block",
                    "reason": ("The last test run (%s, %s) FAILED on exactly the files on disk: %s. "
                               "Don't report this work as done. Fix the failures and run the tests again, "
                               "or tell the user plainly which tests fail and why.")
                              % (last_run.get("finished", "?"), run, what)}
        return {"systemMessage": "Stop check: the last test run failed, and the game files have changed since. "
                                 "This work hasn't been tested yet (python tools/run_tests.py)."}
    if not same:
        return {"systemMessage": "Stop check: the game files changed since the last test run that passed. "
                                 "This work hasn't been tested yet (python tools/run_tests.py)."}
    return {}


def read_last_run(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def main():
    try:
        raw = sys.stdin.read()
        hook_input = json.loads(raw) if raw.strip() else {}
        with open(status_page.STATUS, encoding="utf-8") as f:
            problems = status_page.check(f.read())
        out = decide(hook_input, read_last_run(commit_check.LAST_RUN), commit_check.fingerprint(), problems, status_page.ensure_live())
    except Exception as e:  # never trap the lab
        out = {"systemMessage": "Stop check could not run: %s" % e}
    if out:
        print(json.dumps(out))
    return 0


def self_test():
    fp = "abc:12"
    failed = {"ok": False, "failures": ["test_a.gd: x", "test_b.gd: y"], "filter": "", "finished": "18 Dec", "fingerprint": fp}
    passed = {"ok": True, "failures": [], "filter": "", "finished": "18 Dec", "fingerprint": fp}
    cases = [
        ("failing run on these files blocks", {}, failed, fp, lambda o: o.get("decision") == "block" and "test_a.gd" in o["reason"]),
        ("a stop already blocked once goes", {"stop_hook_active": True}, failed, fp, lambda o: o == {}),
        ("failing run, files changed: warn only", {}, failed, "zzz:1", lambda o: "decision" not in o and "systemMessage" in o),
        ("passing run on these files: nothing", {}, passed, fp, lambda o: o == {}),
        ("passing run, files changed: warn only", {}, passed, "zzz:1", lambda o: "decision" not in o and "systemMessage" in o),
        ("no record: nothing", {}, None, fp, lambda o: o == {}),
        ("failing filtered run names its filter", {}, dict(failed, filter="test_m0"), fp, lambda o: "run_tests.py test_m0" in o.get("reason", "")),
    ]
    cases = [c + ((),) for c in cases] + [
        ("a broken status page blocks", {}, passed, fp, lambda o: o.get("decision") == "block" and "road" in o["reason"], ["the road is empty"]),
        ("a broken status page, second stop goes", {"stop_hook_active": True}, passed, fp, lambda o: o == {}, ["the road is empty"]),
    ]
    page_down = (["the page does not answer"], ["the page does not answer"])
    page_back = (["the page does not answer"], [])
    cases = [c + (((), ()),) for c in cases] + [
        ("a page that stays down blocks", {}, passed, fp, lambda o: o.get("decision") == "block" and "does not answer" in o["reason"], (), page_down),
        ("a page put right is told", {}, passed, fp, lambda o: "decision" not in o and "put right" in o.get("systemMessage", ""), (), page_back),
        ("a page put right hides no failing tests", {}, failed, fp, lambda o: o.get("decision") == "block" and "test_a.gd" in o["reason"], (), page_back),
    ]
    bad = 0
    for name, hin, rec, cur, ok, sp, page in cases:
        out = decide(hin, rec, cur, sp, page)
        if not ok(out):
            bad += 1
            print("stop_check self-test FAILED: %s -> %s" % (name, out))
    # The real check finds a planted break in a copy of today's STATUS.md, and none in the file itself.
    with open(status_page.STATUS, encoding="utf-8") as f:
        md = f.read()
    if status_page.check(md) or not status_page.check(md.replace("## The road", "## The roads")):
        bad += 1
        print("stop_check self-test FAILED: the status page check should pass on STATUS.md and fail with no road")
    # A record that can't be read counts as no record.
    with tempfile.TemporaryDirectory() as d:
        p = os.path.join(d, "last.json")
        with open(p, "w", encoding="utf-8") as f:
            f.write("{not json")
        if read_last_run(p) is not None or read_last_run(os.path.join(d, "none.json")) is not None:
            bad += 1
            print("stop_check self-test FAILED: an unreadable record should read as None")
    if status_page.self_test():   # the page itself, on a spare port
        bad += 1
    print("stop_check self-test: %d of %d passed" % (len(cases) + 3 - bad, len(cases) + 3))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(self_test() if "--self-test" in sys.argv else main())
