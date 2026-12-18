"""Strange Ranger status page (M0: Stabilize and Map).

A read-only web page that shows STATUS.md to any device on the home network.
It has no buttons and accepts no changes: only GET is answered. Each request
reads STATUS.md and the last test run again, so the page is always current,
and the page reloads itself every three minutes.

    python tools/status/server.py          (port 8090, or STATUS_PORT)

Started by itself at log-on by tools/status/start_status_hidden.vbs, which a
shortcut in the Windows Startup folder runs.

Spoiler-safe: any line naming a spoiler file, the spoilers folder or a
spoiler row is left out of the page, the same rule as the status emails.
"""

import html
import json
import os
import re
import socket
import sys
from datetime import datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
STATUS = os.path.join(ROOT, "STATUS.md")
LAST_RUN = os.path.join(ROOT, "tracker_data", "last_test_run.json")
LAST_YEAR = os.path.join(ROOT, "tracker_data", "last_year_sim.json")
PORT = int(os.environ.get("STATUS_PORT", "8090"))
REFRESH_S = 180

SPOILER_RE = re.compile(r"spoiler", re.IGNORECASE)
DOTS = {"(green)": "green", "(amber)": "amber", "(red)": "red"}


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


def checkbox(text):
    """'[x] ...' passes (green), '[ ] ...' not yet (red), '[~] ...' partly (amber)."""
    m = re.match(r"\[( |x|X|~)\]\s*(.*)", text)
    if not m:
        return inline(text)
    cls = {"x": "green", "X": "green", "~": "amber", " ": "red"}[m.group(1)]
    return '<span class="dot %s"></span>%s' % (cls, inline(m.group(2)))


def render(md):
    out = []
    lines = [l for l in md.splitlines() if not SPOILER_RE.search(l)]
    i = 0
    in_list = False

    def close_list():
        nonlocal in_list
        if in_list:
            out.append("</ul>")
            in_list = False

    while i < len(lines):
        line = lines[i].rstrip()
        if line.startswith("|") and i + 1 < len(lines) and re.match(r"^\|[\s:|-]+\|$", lines[i + 1].strip()):
            close_list()
            head = [c.strip() for c in line.strip("|").split("|")]
            out.append("<table><tr>%s</tr>" % "".join("<th>%s</th>" % inline(c) for c in head))
            i += 2
            while i < len(lines) and lines[i].startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                out.append("<tr>%s</tr>" % "".join("<td>%s</td>" % checkbox(c) for c in cells))
                i += 1
            out.append("</table>")
            continue
        m = re.match(r"^(#{1,4})\s+(.*)", line)
        if m:
            close_list()
            n = len(m.group(1))
            out.append("<h%d>%s</h%d>" % (n, inline(m.group(2)), n))
        elif re.match(r"^\s*([-*]|\d+\.)\s+", line):
            if not in_list:
                out.append("<ul>")
                in_list = True
            item = re.sub(r"^\s*([-*])\s+", "", line)
            out.append("<li>%s</li>" % checkbox(item))
        elif line.strip() == "":
            close_list()
        elif line.startswith(">"):
            close_list()
            out.append('<p class="note">%s</p>' % inline(line.lstrip("> ")))
        else:
            close_list()
            out.append("<p>%s</p>" % inline(line))
        i += 1
    close_list()
    return "\n".join(out)


GRAPHIC_SECTIONS = ("The road", "M0 steps")
STATUSES = ("done", "now", "next", "later")
GATE_MARKS = ("[x]", "[~]", "[ ]")


def status_word(text):
    """'now: waiting for sign-off' -> 'now'. The first word decides; anything else reads as later."""
    m = re.match(r"\s*([A-Za-z]+)", text or "")
    w = m.group(1).lower() if m else ""
    return w if w in STATUSES else "later"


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


def strip_sections(md, names):
    keep, skip = [], False
    for line in md.splitlines():
        m = re.match(r"^##\s+(.*)", line)
        if m:
            skip = m.group(1).strip() in names
        if not skip:
            keep.append(line)
    return "\n".join(keep)


def graphic_html(md):
    """The picture at the top: the road of milestones, the current milestone's
    gate as a bar, and its steps as a row of signs. All drawn from STATUS.md."""
    sec = sections(md)
    road = table_rows(sec.get("The road", []))
    steps = table_rows(sec.get("M0 steps", []))
    gate_key = next((k for k in sec if k.startswith("Milestone gate")), None)
    gate = [r[0] for r in table_rows(sec.get(gate_key, []))] if gate_key else []
    if not road and not steps and not gate:
        return ""
    out = ['<section class="road">']
    if road:
        out.append("<h2>Where we are</h2><div class=\"track\">")
        for i, r in enumerate(road):
            name = r[0]
            status = r[1] if len(r) > 1 else ""
            prog = r[2] if len(r) > 2 else ""
            code, _, title = name.partition(" ")
            cls = status_word(status)
            here = '<div class="here">you are here</div>' if cls == "now" else ""
            out.append('<div class="stop %s">%s<div class="node">%s</div><div class="lbl">%s</div><div class="sub">%s</div></div>'
                       % (cls, here, html.escape(code), html.escape(title), html.escape(prog or status)))
            if i < len(road) - 1:
                out.append('<div class="rail %s"></div>' % ("done" if cls == "done" else ""))
        out.append("</div>")
    if gate:
        n_ok = sum(1 for g in gate if g.lower() == "[x]")
        n_part = sum(1 for g in gate if g == "[~]")
        segs = "".join('<span class="seg %s"></span>' % ("green" if g.lower() == "[x]" else "amber" if g == "[~]" else "grey") for g in sorted(gate, key=lambda g: 0 if g.lower() == "[x]" else 1 if g == "[~]" else 2))
        out.append('<h3>The M0 gate: %d of %d pass, %d partly, %d to go</h3><div class="bar">%s</div>'
                   % (n_ok, len(gate), n_part, len(gate) - n_ok - n_part, segs))
    if steps:
        out.append('<h3>The seven steps of M0</h3><div class="steps">')
        for r in steps:
            num, name = r[0], r[1] if len(r) > 1 else ""
            cls = status_word(r[2] if len(r) > 2 else "")
            mark = {"done": "&#10003; done", "now": "&#9654; now", "next": "next"}.get(cls, "later")
            out.append('<div class="step %s"><b>%s</b> %s<span>%s</span></div>' % (cls, html.escape(num), html.escape(name), mark))
        out.append("</div>")
        done = sum(1 for r in steps if len(r) > 2 and status_word(r[2]) == "done")
        out.append('<p class="note">%d of %d steps done. The gate bar counts the sign-off items; a step can be done while its gate item still waits for review.</p>' % (done, len(steps)))
    out.append("</section>")
    return "\n".join(out)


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
            name, m.get("days", "?"), len(m.get("festivals", [])), m.get("round_trips", "?"), m.get("problems", "?")))
    when = max((m.get("finished", "") for m in r.values() if isinstance(m, dict)), default="?")
    text = "Last year-one simulation %s: %s" % (when.replace("T", " ")[:16], "; ".join(parts))
    return '<div class="run"><span class="dot %s"></span>%s</div>' % ("green" if ok and parts else "red", html.escape(text))


PAGE = """<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="refresh" content="%(refresh)d">
<title>Strange Ranger status</title>
<style>
body{font-family:Georgia,serif;background:#f4efe3;color:#2b2a26;margin:0;padding:1rem;line-height:1.45}
main{max-width:60rem;margin:auto;background:#fffdf7;padding:1rem 1.5rem;border:1px solid #d8cfb8;border-radius:6px}
h1{margin-top:.2rem;color:#3d5a3a}h2{border-bottom:2px solid #c9bd9c;padding-bottom:.2rem;color:#3d5a3a;margin-top:1.6rem}
table{border-collapse:collapse;width:100%%;margin:.5rem 0;font-size:.95rem}
th,td{border:1px solid #d8cfb8;padding:.35rem .5rem;text-align:left;vertical-align:top}th{background:#efe7d3}
code{background:#efe7d3;padding:0 .25rem;border-radius:3px;font-size:.9em}
ul{padding-left:1.2rem}li{margin:.3rem 0;list-style:none}
.dot{display:inline-block;width:.8rem;height:.8rem;border-radius:50%%;margin-right:.4rem;vertical-align:-.05rem;border:1px solid #0003}
.green{background:#3f9b48}.amber{background:#e0a526}.red{background:#c63d32}
.run{background:#efe7d3;padding:.5rem .7rem;border-radius:4px;margin:.6rem 0}
.road{background:#f1ead8;border:1px solid #d8cfb8;border-radius:6px;padding:.4rem 1rem 1rem;margin:1rem 0}
.road h2{border:none;margin-top:.6rem}.road h3{margin:1.1rem 0 .4rem;font-size:1rem;color:#3d5a3a}
.track{display:flex;align-items:flex-start;padding-top:1.4rem;overflow-x:auto}
.stop{flex:0 0 6.2rem;text-align:center;position:relative}
.node{width:3rem;height:3rem;line-height:3rem;margin:auto;border-radius:50%%;font-weight:bold;background:#ddd6c4;color:#6b6553;border:3px solid #c9bd9c}
.stop.done .node{background:#3f9b48;color:#fff;border-color:#2d7334}
.stop.now .node{background:#e0a526;color:#fff;border-color:#b07e14;box-shadow:0 0 0 5px #e0a52655}
.stop.next .node{background:#fffdf7;color:#3d5a3a;border-color:#3d5a3a;border-style:dashed}
.lbl{font-size:.85rem;margin-top:.35rem;line-height:1.15}.sub{font-size:.75rem;color:#8a836e}
.here{position:absolute;top:-1.4rem;left:0;right:0;font-size:.72rem;color:#b07e14;font-weight:bold;text-transform:uppercase}
.rail{flex:1 1 1rem;min-width:.8rem;height:4px;background:#c9bd9c;margin-top:1.5rem}.rail.done{background:#3f9b48}
.bar{display:flex;gap:4px}.seg{flex:1;height:1.1rem;border-radius:3px}.seg.grey{background:#ddd6c4}
.steps{display:flex;flex-wrap:wrap;gap:6px}
.step{flex:1 1 5.4rem;padding:.45rem .6rem;border-radius:4px;background:#ddd6c4;color:#6b6553;font-size:.88rem}
.step span{display:block;font-size:.75rem;margin-top:.15rem}
.step.done{background:#3f9b48;color:#fff}.step.now{background:#e0a526;color:#fff}
.step.next{background:#fffdf7;color:#3d5a3a;border:2px dashed #3d5a3a}
@media (max-width:600px){.track{flex-wrap:wrap;row-gap:1.8rem;overflow:visible}.rail{display:none}.stop{flex:0 0 33%%}}
.note{color:#6b6553;font-style:italic}footer{color:#8a836e;font-size:.85rem;margin-top:1.5rem}
</style></head><body><main>
%(body)s
<h2>Last test run</h2>
%(run)s
<footer>Read-only page, shown from STATUS.md in the lab's repository. Read %(now)s; reloads every %(mins)d minutes.</footer>
</main></body></html>"""


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path.split("?")[0] not in ("/", "/index.html"):
            self.send_error(404)
            return
        try:
            with open(STATUS, encoding="utf-8") as f:
                md = f.read()
            body = render(strip_sections(md, GRAPHIC_SECTIONS))
            pic = graphic_html(md)
            # the picture goes right after the title and its first paragraph
            cut = body.find("<h2>")
            body = body[:cut] + pic + body[cut:] if cut >= 0 else pic + body
        except OSError:
            body = "<h1>Strange Ranger status</h1><p>STATUS.md is missing.</p>"
        page = PAGE % {"refresh": REFRESH_S, "body": body, "run": last_run_html(),
                       "now": datetime.now().strftime("%d %b %Y %H:%M"), "mins": REFRESH_S // 60}
        data = page.encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _refuse(self):
        self.send_error(405, "This page is read-only")

    do_POST = do_PUT = do_DELETE = do_PATCH = _refuse

    def log_message(self, *args):
        pass   # quiet, and safe under pythonw (no console)


def check(md):
    """What would make the page wrong or blank, as a list of problems (empty = fine).
    Run after every STATUS.md change: by the commit hook and the lab's Stop hook
    (python -I tools/status/server.py --check)."""
    problems = []
    try:
        body = render(strip_sections(md, GRAPHIC_SECTIONS))
        pic = graphic_html(md)
    except Exception as e:  # the page would fail to draw
        return ["the page fails to draw: %s: %s" % (type(e).__name__, e)]
    sec = sections(md)
    if not md.lstrip().startswith("# "):
        problems.append("STATUS.md must start with its '# ' title")
    if not table_rows(sec.get("At a glance", [])):
        problems.append("the 'At a glance' table is missing or empty")
    road = table_rows(sec.get("The road", []))
    if not road:
        problems.append("'The road' table is missing or empty, so the page draws no road")
    for r in road:
        st = r[1] if len(r) > 1 else ""
        if not re.match(r"\s*(%s)\b" % "|".join(STATUSES), st, re.I):
            problems.append("road row '%s': status '%s' must start with one of %s" % (r[0], st, ", ".join(STATUSES)))
    n_now = sum(1 for r in road if len(r) > 1 and status_word(r[1]) == "now")
    if road and n_now != 1:
        problems.append("the road must have exactly one milestone marked now (it has %d), or nothing shows 'you are here'" % n_now)
    gate_key = next((k for k in sec if k.startswith("Milestone gate")), None)
    gate = table_rows(sec.get(gate_key, [])) if gate_key else []
    if not gate:
        problems.append("the 'Milestone gate' table is missing or empty, so the page draws no gate bar")
    for r in gate:
        if r[0].lower() not in GATE_MARKS:
            problems.append("gate row '%s': its first cell must be one of %s" % ((r[1] if len(r) > 1 else r[0])[:50], " ".join(GATE_MARKS)))
    for r in table_rows(sec.get("M0 steps", [])):
        st = r[2] if len(r) > 2 else ""
        if not re.match(r"\s*(%s)\b" % "|".join(STATUSES), st, re.I):
            problems.append("step %s: status '%s' must start with one of %s" % (r[0], st, ", ".join(STATUSES)))
    if "<h2>" not in body:
        problems.append("the page has no sections ('## ' headings)")
    return problems


def main():
    srv = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    if sys.stdout:
        print("Strange Ranger status page")
        print("  on this computer:  http://localhost:%d" % PORT)
        print("  on the network:    http://%s:%d" % (lan_address(), PORT))
    srv.serve_forever()


if __name__ == "__main__":
    if "--check" in sys.argv:
        with open(STATUS, encoding="utf-8") as f:
            found = check(f.read())
        for p in found:
            print("status page check FAILED: " + p)
        if not found:
            print("status page check passed")
        sys.exit(1 if found else 0)
    main()
