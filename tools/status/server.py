"""Strange Ranger's one status page (Mark, 23 Dec 2026): where the game stands,
for any device on the home network.

The top is drawn from STATUS.md: the road M0 to M5, the current milestone's
pieces, now and next, what waits on Mark, the last check build and the build's
health. From "So far" down it is the old "how it's coming along" page: every
version from the README, builds each day, the newest screenshots. The page's
look is tools/status/page.html. It is read-only: only GET is answered. Every
request reads the files again, and an open page checks for changes each minute.

    python tools/status/server.py               the page (port 8090, or STATUS_PORT)
    python tools/status/server.py --keep-up     the keeper: runs the page and starts it
                                                again if it stops or stops answering
    python -I tools/status/server.py --check    STATUS.md still draws the page
    python -I tools/status/server.py --live     the page is up and shows the files as they
                                                are now; starts it if it isn't
    python -I tools/status/server.py --self-test

The keeper starts at log-on (start_status_hidden.vbs, a shortcut in the Windows
Startup folder). The lab's Stop hook (tools/stop_check.py) runs the live check at
the end of every turn. The page restarts itself when this file changes. Starts and
stops are noted in tracker_data/status_page.log.

Spoiler-safe: any line of STATUS.md naming a spoiler is left out.
"""

import hashlib
import html
import json
import os
import re
import socket
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from datetime import datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
CODE = os.path.join(HERE, "server.py")
PAGE = os.path.join(HERE, "page.html")
STATUS = os.path.join(ROOT, "STATUS.md")
SHOTS_DIR = os.path.join(ROOT, "docs", "status")
PHASES = os.path.join(ROOT, "docs", "dev_plan.json")
BUILD = os.path.join(ROOT, "export", "build_info.json")
LAST_RUN = os.path.join(ROOT, "tracker_data", "last_test_run.json")
LAST_YEAR = os.path.join(ROOT, "tracker_data", "last_year_sim.json")
PORT = int(os.environ.get("STATUS_PORT", "8090"))
LOG = os.path.join(ROOT, "tracker_data", "status_page.log") if PORT == 8090 else os.devnull   # a test page keeps no log
LOCK_PORT = PORT + 10000   # held by the keeper, on this computer only: one keeper at a time
PORT_BUSY = 3              # the page's exit code when another one has the port

SPOILER_RE = re.compile(r"spoiler", re.IGNORECASE)
DOTS = {"(green)": "green", "(amber)": "amber", "(red)": "red"}
STATUSES = ("done", "now", "next", "later")
GATE_MARKS = ("[x]", "[~]", "[ ]")
MARK_WORDS = {"done": "done", "now": "now", "next": "to come", "later": "to come"}


def lan_address():
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("192.168.1.1", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except OSError:
        return "localhost"


def inline(text):
    """Escape, then bold, code, links and the colour markers."""
    t = html.escape(text, quote=False)
    t = re.sub(r"`([^`]+)`", r"<code>\1</code>", t)
    t = re.sub(r"\*\*([^*]+)\*\*", r"<b>\1</b>", t)
    t = re.sub(r"\*([^*\s][^*]*)\*", r"<i>\1</i>", t)
    t = re.sub(r"\[([^\]]+)\]\((https?://[^)\s]+)\)", r'<a href="\2">\1</a>', t)
    t = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", r"\1", t)   # repository links: text only
    for token, cls in DOTS.items():
        t = t.replace(token, '<span class="dot %s" title="%s"></span>' % (cls, cls))
    return t


def status_word(text):
    """'now: waiting for sign-off' -> 'now', '**done** in 0.11.58' -> 'done'; '' when the
    first word isn't one of STATUSES."""
    m = re.match(r"[\s*]*([A-Za-z]+)", text or "")
    w = m.group(1).lower() if m else ""
    return w if w in STATUSES else ""


def sections(md):
    """{heading: [lines]} for every '## ' section."""
    out, cur = {}, None
    for line in md.splitlines():
        m = re.match(r"^##\s+(.*)", line)
        if m:
            cur = m.group(1).strip()
            out[cur] = []
        elif cur:
            out[cur].append(line)
    return out


def table_rows(lines):
    rows = [l for l in lines if l.startswith("|")]
    return [[c.strip() for c in r.strip().strip("|").split("|")] for r in rows[2:]]


def dev_history():
    """Every version in the README's version history, newest first:
    {version, date, title, lines}."""
    try:
        with open(os.path.join(ROOT, "README.md"), encoding="utf-8") as f:
            text = f.read()
    except OSError:
        return []
    out = []
    cur = None
    for line in text.splitlines():
        m = re.match(r"### (\d+\.\d+\.\d+) \(([^)]*)\)+:?\s*(.*)", line)
        if m:
            cur = {"version": m.group(1), "date": m.group(2), "title": m.group(3).strip(), "lines": []}
            out.append(cur)
        elif line.startswith("## "):
            cur = None
        elif cur is not None and line.strip():
            cur["lines"].append(line.rstrip())
    return out


def dev_shots():
    """The newest folder of build screenshots in docs/status: {folder, files}."""
    best = None
    try:
        for name in os.listdir(SHOTS_DIR):
            d = os.path.join(SHOTS_DIR, name)
            if os.path.isdir(d) and name.endswith("shots"):
                pngs = sorted(f for f in os.listdir(d) if f.lower().endswith(".png"))
                if pngs and (best is None or os.path.getmtime(d) > best[0]):
                    best = (os.path.getmtime(d), name, pngs)
    except OSError:
        pass
    return {"folder": best[1], "files": best[2]} if best else {"folder": "", "files": []}


def last_run_html():
    if not os.path.exists(LAST_RUN):
        return '<div class="run"><span class="dot amber"></span>No test run recorded on this computer yet.</div>'
    try:
        with open(LAST_RUN, encoding="utf-8") as f:
            r = json.load(f)
    except (OSError, ValueError):
        return '<div class="run"><span class="dot amber"></span>The last test run file could not be read.</div>'
    cls = "green" if r.get("ok") else "red"
    text = "Last full test run %s: %s passed, %s failed%s" % (
        r.get("finished", "?"), r.get("passed", "?"), r.get("failed", "?"),
        "" if r.get("ok") else " (the run FAILED)")
    if r.get("filter"):
        text += " (only tests matching '%s')" % r["filter"]
    fails = [f for f in r.get("failures", []) if not SPOILER_RE.search(f)]
    if fails:
        text += ". Failing: " + ", ".join(fails[:10])
    return '<div class="run"><span class="dot %s"></span>%s</div>' % (cls, html.escape(text)) + last_year_html()


def last_year_html():
    """The last year-one simulation (tests/test_year_one.gd), one line. Counts only."""
    if not os.path.exists(LAST_YEAR):
        return '<div class="run"><span class="dot amber"></span>No year-one simulation recorded on this computer yet.</div>'
    try:
        with open(LAST_YEAR, encoding="utf-8") as f:
            r = json.load(f)
    except (OSError, ValueError):
        return '<div class="run"><span class="dot amber"></span>The last year-one simulation file could not be read.</div>'
    parts = []
    ok = True
    for mode, name in (("full", "A full life"), ("job", "Just the job")):
        m = r.get(mode)
        if not m:
            continue
        ok = ok and bool(m.get("ok"))
        parts.append("%s: %s days, %s festivals, %s save round trips, %s problems" % (
            name, *(int(n) if isinstance(n, float) else n for n in (m.get("days", "?"), len(m.get("festivals", [])), m.get("round_trips", "?"), m.get("problems", "?")))))
    when = max((m.get("finished", "") for m in r.values() if isinstance(m, dict)), default="?")
    text = "Last year-one simulation %s: %s" % (when.replace("T", " ")[:16], "; ".join(parts))
    return '<div class="run"><span class="dot %s"></span>%s</div>' % ("green" if ok and parts else "red", html.escape(text))


def read_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def project_version():
    try:
        with open(os.path.join(ROOT, "project.godot"), encoding="utf-8") as f:
            m = re.search(r'config/version="([^"]+)"', f.read())
        return m.group(1) if m else ""
    except OSError:
        return ""


def current(sec):
    """(the road's rows, the row marked now, its pieces' rows)."""
    road = table_rows(sec.get("The road", []))
    now = next((r for r in road if len(r) > 1 and status_word(r[1]) == "now"), [])
    code = now[0].split(" ")[0] if now else ""
    return road, now, table_rows(sec.get("%s pieces" % code, []))


def bullets(lines):
    """The section's '- ' lines, without the dash."""
    return [l[2:].strip() for l in lines if l.startswith("- ")]


def top_html(md):
    """Everything above "So far", drawn from STATUS.md and the last test runs."""
    md = "\n".join(l for l in md.splitlines() if not SPOILER_RE.search(l))
    md = re.sub(r"`docs/[^`]+`,? ?", "", md)   # file names are for the lab
    sec = sections(md)
    road, now, pieces = current(sec)
    out = ['<h2>The road</h2><div class="track">']
    for r in road:
        code, _, title = r[0].partition(" ")
        w = status_word(r[1])
        out.append('<div class="stop %s"><div class="node">%s</div><div class="lbl">%s</div><div class="mark">%s</div></div>' % (
            w, html.escape(code), html.escape(title), MARK_WORDS.get(w, "to come")))
    out.append("</div>")
    if now:
        n_done = sum(1 for p in pieces if status_word(p[-1]) == "done")
        out.append('<div class="open"><h3>%s: %d of %d pieces done</h3><ol class="pieces">' % (html.escape(now[0]), n_done, len(pieces)))
        for p in pieces:
            w = status_word(p[-1])
            out.append('<li class="%s"><span class="tick">%s</span><div><b>%s</b><span>%s</span></div><span class="mark">%s</span></li>' % (
                w, "&#10003;" if w == "done" else html.escape(p[0]), inline(p[1]), inline(p[2]), MARK_WORDS.get(w, "to come")))
        out.append("</ol></div>")
    out.append('<div class="nownext">%s</div>' % " ".join("<span>%s</span>" % inline(b) for b in bullets(sec.get("Now and next", []))[:2]))
    waiting = bullets(sec.get("Waiting on Mark", []))
    out.append("<h2>Waiting on Mark</h2><div class=\"card\">%s</div>" % (
        "<ul>%s</ul>" % "".join("<li>%s</li>" % inline(b) for b in waiting) if waiting else "Nothing right now."))
    out.append('<h2>The last check build</h2><div class="card"><ul>%s</ul></div>' % "".join(
        "<li>%s</li>" % inline(b) for b in bullets(sec.get("Last check build", []))))
    out.append('<h2>Build health</h2><div class="card">%s</div>' % last_run_html())
    return "\n".join(out)


def status_hash(md):
    return hashlib.sha256(md.encode("utf-8")).hexdigest()[:16]


def read_status():
    with open(STATUS, encoding="utf-8") as f:
        return f.read()


def dev_data():
    """What the page's script draws from "So far" down, and the top again for an open page."""
    phases = read_json(PHASES).get("phases", [])
    return {"version": project_version(), "build": read_json(BUILD), "history": dev_history(), "shots": dev_shots(),
            "phases_done": sum(1 for p in phases if p.get("status") == "done"), "top": top_html(read_status())}


def code_hash():
    with open(CODE, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()[:16]


STARTED_AS = code_hash()


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path.split("?")[0]
        try:
            if path in ("/", "/index.html"):
                md = read_status()
                with open(PAGE, encoding="utf-8") as f:
                    page = f.read()
                self._send(page.replace("<!--TOP-->", top_html(md)).replace("%STATUS%", status_hash(md)), "text/html; charset=utf-8")
            elif path == "/api/dev":
                self._send(json.dumps(dev_data(), ensure_ascii=False), "application/json; charset=utf-8")
            elif path == "/health":
                self._send(json.dumps({"pid": os.getpid(), "code": STARTED_AS}), "application/json; charset=utf-8")
            elif path.startswith("/devshots/"):
                self._shot(path[len("/devshots/"):].split("/"))
            else:
                self.send_error(404)
        except (OSError, ValueError, IndexError) as e:
            print("%s: %s: %s" % (path, type(e).__name__, e), flush=True) if sys.stdout else None
            self.send_error(500, "The page could not be drawn")

    def _shot(self, parts):
        ok = len(parts) == 2 and re.fullmatch(r"[\w.-]+shots", parts[0]) and re.fullmatch(r"[\w.-]+\.png", parts[1], re.I)
        path = os.path.join(SHOTS_DIR, *parts) if ok else ""
        if not ok or not os.path.isfile(path):
            self.send_error(404)
            return
        with open(path, "rb") as f:
            self._send(f.read(), "image/png")

    def _send(self, body, ctype):
        data = body if isinstance(body, bytes) else body.encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _refuse(self):
        self.send_error(405, "This page is read-only")

    do_POST = do_PUT = do_DELETE = do_PATCH = _refuse

    def log_message(self, *args):
        pass   # quiet, and safe under pythonw (no console)


class Server(ThreadingHTTPServer):
    # On Windows the default lets two servers share one port, and either may answer.
    allow_reuse_address = False


def check(md):
    """What would make the page wrong or blank, as a list of problems (empty = fine).
    Run after every STATUS.md change: by the commit hook and the lab's Stop hook
    (python -I tools/status/server.py --check)."""
    problems = []
    if not md.lstrip().startswith("# "):
        problems.append("STATUS.md must start with its '# ' title")
    sec = sections(md)
    if not table_rows(sec.get("At a glance", [])):
        problems.append("the 'At a glance' table is missing or empty")
    road, now, pieces = current(sec)
    if not road:
        problems.append("'The road' table is missing or empty, so the page draws no road")
    n_now = sum(1 for r in road if len(r) > 1 and status_word(r[1]) == "now")
    if road and n_now != 1:
        problems.append("the road must have exactly one milestone marked now (it has %d)" % n_now)
    for r in road:
        if len(r) < 2 or not status_word(r[1]):
            problems.append("road row '%s': its status must start with one of %s" % (r[0], ", ".join(STATUSES)))
    if now and not pieces:
        problems.append("the current milestone's table '## %s pieces' is missing or empty" % now[0].split(" ")[0])
    for p in pieces:
        if len(p) < 5 or not p[2] or not status_word(p[-1]):
            problems.append("piece '%s' needs a name, a few plain words, an estimate and a status starting with one of %s" % (
                (p[1] if len(p) > 1 else p[0])[:50], ", ".join(STATUSES)))
    line = bullets(sec.get("Now and next", []))[:2]
    if len(line) < 2 or not line[0].startswith("**Now:**") or not line[1].startswith("**Next:**"):
        problems.append("'Now and next' must start with a '- **Now:**' line and a '- **Next:**' line")
    if "Waiting on Mark" not in sec:
        problems.append("the 'Waiting on Mark' section is missing (it may be empty)")
    build = bullets(sec.get("Last check build", []))
    if len(build) < 2:
        problems.append("'Last check build' needs a line for the build and a line for what to play")
    exported = str(read_json(BUILD).get("version", ""))
    if build and exported and exported not in build[0]:
        problems.append("'Last check build' doesn't name the exported build, %s" % exported)
    gate_key = next((k for k in sec if k.startswith("Milestone gate")), None)
    gate = table_rows(sec.get(gate_key, [])) if gate_key else []
    if not gate:
        problems.append("the 'Milestone gate' table is missing or empty")
    for r in gate:
        if r[0].lower() not in GATE_MARKS:
            problems.append("gate row '%s': its first cell must be one of %s" % ((r[1] if len(r) > 1 else r[0])[:50], " ".join(GATE_MARKS)))
    if not problems:
        try:
            top_html(md)
        except Exception as e:  # the page would fail to draw
            problems.append("the page fails to draw: %s: %s" % (type(e).__name__, e))
    return problems


# --- keeping it up ------------------------------------------------------------------

def note(text):
    try:
        with open(LOG, "a", encoding="utf-8") as f:
            f.write("%s  %s\n" % (datetime.now().strftime("%Y-%m-%d %H:%M:%S"), text))
    except OSError:
        pass


def fetch(path, timeout=5):
    with urllib.request.urlopen("http://127.0.0.1:%d%s" % (PORT, path), timeout=timeout) as r:
        return r.read().decode("utf-8")


def answers():
    try:
        return json.loads(fetch("/health"))
    except (OSError, ValueError):
        return {}


def keeper_runs():
    try:
        socket.create_connection(("127.0.0.1", LOCK_PORT), timeout=2).close()
        return True
    except OSError:
        return False


def keep_up():
    """Runs the page and starts it again whenever it stops or stops answering."""
    lock = socket.socket()
    try:
        lock.bind(("127.0.0.1", LOCK_PORT))
        lock.listen(8)
    except OSError:
        return 0   # another keeper is at work
    def greet():   # take and close each caller, so keeper_runs() always gets an answer
        while True:
            try:
                lock.accept()[0].close()
            except OSError:
                time.sleep(1)
    threading.Thread(target=greet, daemon=True).start()
    note("keeper started (process %d)" % os.getpid())
    quick = 0
    while True:
        began = time.time()
        with open(LOG, "a", encoding="utf-8") as log:
            child = subprocess.Popen([sys.executable, CODE], cwd=ROOT, stdout=log, stderr=log)
        silent = 0
        while child.poll() is None:
            time.sleep(2)
            if time.time() - began > 10 and int(time.time()) % 30 < 2:
                silent = 0 if answers() else silent + 1
                if silent >= 3:
                    note("the page (process %d) stopped answering: restarting it" % child.pid)
                    child.kill()
                    child.wait()
        if child.returncode == PORT_BUSY:
            time.sleep(10)   # a page nobody keeps has the port: take over when it goes
            continue
        note("the page stopped (exit %s): starting it again" % child.returncode)
        quick = quick + 1 if time.time() - began < 20 else 0
        time.sleep(1 if quick < 5 else 30)


def start_keeper():
    """Starts the keeper on its own, so it outlives the program that asked."""
    exe = os.path.join(os.path.dirname(sys.executable), "pythonw.exe")
    line = '"%s" "%s" --keep-up' % (exe, CODE)
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    "Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{CommandLine='%s'; CurrentDirectory='%s'}" % (
                        line.replace("'", "''"), ROOT.replace("'", "''"))],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=20)


def live_problems():
    """Is the page up, kept up, and showing the files as they are now?"""
    if not answers():
        return ["the page on port %d does not answer" % PORT]
    out = []
    try:
        if answers().get("code") != code_hash():
            out.append("the page still runs older code")
        if 'content="%s"' % status_hash(read_status()) not in fetch("/"):
            out.append("the page doesn't show the latest STATUS.md")
        shown = json.loads(fetch("/api/dev", 10))["history"][:1]
        if shown != dev_history()[:1]:
            out.append("the page doesn't show the README's latest version")
    except (OSError, ValueError, KeyError) as e:
        out.append("the page answers with an error: %s" % e)
    if not keeper_runs():
        out.append("nothing keeps the page up (the keeper isn't running)")
    return out


def ensure_live(wait=20):
    """(what was wrong, what is still wrong). Starts the keeper when it isn't running."""
    first = live_problems()
    if not first:
        return [], []
    if not keeper_runs():
        start_keeper()
    end = time.time() + wait
    left = first
    while left and time.time() < end:
        time.sleep(1)
        left = live_problems()
    return first, left


def restart_on_change():
    """The page stops when its code changes, and the keeper starts the new one."""
    while True:
        time.sleep(2)
        try:
            if code_hash() != STARTED_AS:
                with open(CODE, encoding="utf-8") as f:
                    compile(f.read(), CODE, "exec")
                os._exit(0)
        except (OSError, SyntaxError, ValueError):
            pass   # half-written: look again


def main():
    try:
        srv = Server(("0.0.0.0", PORT), Handler)
    except OSError:
        return PORT_BUSY
    if sys.stdout:
        print("Strange Ranger status page: http://localhost:%d, on the network http://%s:%d" % (PORT, lan_address(), PORT), flush=True)
    threading.Thread(target=restart_on_change, daemon=True).start()
    srv.serve_forever()


def self_test():
    """The page on a spare port: it draws, refuses changes, and comes back when it stops."""
    global PORT, LOCK_PORT
    bad = []
    md = read_status()
    for name, broken in (("no road", md.replace("## The road", "## The roads")),
                         ("no pieces", re.sub(r"(?m)^## (\w+) pieces", r"## \1 parts", md)),
                         ("no now line", md.replace("- **Now:**", "- Now:")),
                         ("no check build", md.replace("## Last check build", "## Check build"))):
        if not check(broken):
            bad.append("check() misses a STATUS.md with %s" % name)
    if check(md):
        bad.append("check() on STATUS.md: %s" % "; ".join(check(md)))
    empty = re.sub(r"(## Waiting on Mark\n)(?:(?!## ).*\n)*", r"\1\n", md)
    if check(empty) or "Nothing right now." not in top_html(empty):
        bad.append("an empty 'Waiting on Mark' should be fine and say so")
    if "zzz" in top_html(md.replace("## Waiting on Mark\n", "## Waiting on Mark\n\n- spoiler zzz\n")):
        bad.append("a line naming a spoiler reached the page")
    PORT, LOCK_PORT = 18190, 28190
    env = dict(os.environ, STATUS_PORT=str(PORT))
    keeper = subprocess.Popen([sys.executable, CODE, "--keep-up"], env=env, cwd=ROOT)

    def until(ok, seconds=25):
        end = time.time() + seconds
        while time.time() < end:
            if ok():
                return True
            time.sleep(0.5)
        return False
    pid = 0
    try:
        if not until(lambda: not live_problems()):
            bad.append("the page did not come up: %s" % live_problems())
        else:
            pid = answers()["pid"]
            try:
                urllib.request.urlopen(urllib.request.Request("http://127.0.0.1:%d/" % PORT, data=b"x"), timeout=5)
                bad.append("the page took a change")
            except urllib.error.HTTPError as e:
                if e.code != 405:
                    bad.append("a change got %d, not 405" % e.code)
            if subprocess.run([sys.executable, CODE, "--keep-up"], env=env, cwd=ROOT, timeout=20).returncode != 0:
                bad.append("a second keeper should bow out")
            if subprocess.run([sys.executable, CODE], env=env, cwd=ROOT, timeout=20).returncode != PORT_BUSY:
                bad.append("a second page should find the port busy")
            os.kill(pid, 9)
            if not until(lambda: answers().get("pid", pid) != pid):
                bad.append("the page did not come back after it was stopped")
    finally:
        keeper.kill()
        keeper.wait()
        last = answers().get("pid")
        if last:
            os.kill(last, 9)
    for b in bad:
        print("status page self-test FAILED: " + b)
    if not bad:
        print("status page self-test passed: it draws, refuses changes, and came back by itself when stopped")
    return 1 if bad else 0


def run(args):
    if "--check" in args:
        found = check(read_status())
        for p in found:
            print("status page check FAILED: " + p)
        if not found:
            print("status page check passed")
        return 1 if found else 0
    if "--live" in args:
        was, left = ensure_live()
        print("status page: " + ("up and current" if not was else "was wrong (%s), %s" % ("; ".join(was), "still wrong: " + "; ".join(left) if left else "fixed")))
        return 1 if left else 0
    if "--self-test" in args:
        return self_test()
    if "--keep-up" in args:
        return keep_up()
    return main()


if __name__ == "__main__":
    sys.exit(run(sys.argv[1:]))
