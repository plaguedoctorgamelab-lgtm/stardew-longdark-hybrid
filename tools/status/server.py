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
    return '<div class="run"><span class="dot %s"></span>%s</div>' % (cls, html.escape(text))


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
                body = render(f.read())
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


def main():
    srv = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    if sys.stdout:
        print("Strange Ranger status page")
        print("  on this computer:  http://localhost:%d" % PORT)
        print("  on the network:    http://%s:%d" % (lan_address(), PORT))
    srv.serve_forever()


if __name__ == "__main__":
    main()
