"""Strange Ranger's tracker: bugs and feature requests, and the latest build.

A small web page served from this computer to the home network. Anyone on
the network can open it, add a bug or a feature request, set its priority,
version and status, and download the latest playtest zip.

Run:   python tools/tracker/server.py            (or start_tracker.bat)
Then:  open the address it prints, from any device on the network.

Uses only Python's standard library. The list is kept in
tracker_data/items.json at the project root (not in git), with a backup of
the previous copy beside it each time it changes.

Screenshots (pasted or picked on the page) go in tracker_data/shots, named
<item id>_<n>.png. The game's F9 report (debug builds) posts to /api/report:
a title, notes, a screenshot and the game's state with a copy of the save.
The state goes in tracker_data/reports/<item id>.json.

The Dev page (/dev) shows how the game is coming along: the plan in
docs/dev_plan.json (kept up to date by the lab), every version from the
README's version history, and the newest build's screenshots.

The Ranger Wiki (/wiki) is static pages in wiki/, built by tools/gen_wiki.py
from the game data; POST /wiki/rebuild builds it again.
"""

import base64
import json
import os
import re
import socket
import sys
import threading
import time
from datetime import datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DATA_DIR = os.path.join(ROOT, "tracker_data")
DATA = os.path.join(DATA_DIR, "items.json")
ZIP = os.path.join(ROOT, "export", "StrangeRanger.zip")
BUILD_INFO = os.path.join(ROOT, "export", "build_info.json")
PAGE = os.path.join(os.path.dirname(__file__), "page.html")
PORT = int(os.environ.get("TRACKER_PORT", "8080"))
SHOTS = os.path.join(DATA_DIR, "shots")
REPORTS = os.path.join(DATA_DIR, "reports")
IMAGE_TYPES = {"png": "image/png", "jpg": "image/jpeg", "gif": "image/gif", "webp": "image/webp"}
MAX_SHOT = 15 * 1048576     # one picture
MAX_REPORT = 40 * 1048576   # a game report: picture, state and save

# M0 (18 Dec 2026): the four queues, each with its own rule. "feature" was the
# old second kind; old items keep it as history but new ones can't take it.
KINDS = ["bug", "tuning", "polish", "idea"]
OLD_KINDS = ["feature"]
QUEUE_RULES = {
    "bug": "Ranked by severity; blockers interrupt everything",
    "tuning": "Numbers only, in the tuning file; batched weekly",
    "polish": "Batched after its feature's milestone",
    "idea": "Parked by default; promoted only at a milestone boundary, by cutting something of equal size",
}
PRIORITIES = ["blocker", "high", "medium", "low"]
STATUSES = ["open", "in progress", "fixed", "won't fix"]
FIELDS = {"title", "kind", "priority", "status", "version", "fixed_in", "notes", "who", "fix", "check"}
# fix: what the lab changed; check: how to test that it is fixed.

_lock = threading.Lock()


def project_version():
    try:
        text = open(os.path.join(ROOT, "project.godot"), encoding="utf-8").read()
        m = re.search(r'config/version="([^"]+)"', text)
        return m.group(1) if m else ""
    except OSError:
        return ""


DEV_PAGE = os.path.join(os.path.dirname(__file__), "dev.html")
DEV_PLAN = os.path.join(ROOT, "docs", "dev_plan.json")
STATUS_DIR = os.path.join(ROOT, "docs", "status")
WIKI_DIR = os.path.join(ROOT, "wiki")
WIKI_GEN = os.path.join(ROOT, "tools", "gen_wiki.py")
WIKI_TYPES = {"html": "text/html; charset=utf-8", "css": "text/css; charset=utf-8", "js": "text/javascript; charset=utf-8",
              "json": "application/json; charset=utf-8", "png": "image/png"}
_wiki_lock = threading.Lock()


def build_wiki():
    """Runs tools/gen_wiki.py (the Ranger Wiki, see docs/Ranger Wiki Spec.md)."""
    import subprocess
    with _wiki_lock:
        subprocess.run([sys.executable, WIKI_GEN], cwd=ROOT, check=False)


def dev_history():
    """Every version in the README's version history, newest first:
    {version, date, title, lines}."""
    try:
        text = open(os.path.join(ROOT, "README.md"), encoding="utf-8").read()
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
        for name in os.listdir(STATUS_DIR):
            d = os.path.join(STATUS_DIR, name)
            if os.path.isdir(d) and name.endswith("shots"):
                pngs = sorted(f for f in os.listdir(d) if f.lower().endswith(".png"))
                if pngs and (best is None or os.path.getmtime(d) > best[0]):
                    best = (os.path.getmtime(d), name, pngs)
    except OSError:
        pass
    return {"folder": best[1], "files": best[2]} if best else {"folder": "", "files": []}


def load():
    if not os.path.exists(DATA):
        return {"next_id": 1, "items": []}
    with open(DATA, encoding="utf-8") as f:
        return json.load(f)


def save(d):
    os.makedirs(DATA_DIR, exist_ok=True)
    if os.path.exists(DATA):
        os.replace(DATA, DATA + ".bak")
    tmp = DATA + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
    os.replace(tmp, DATA)


def clean(fields, base=None):
    """Keeps only known fields, trimmed, with choices held to their lists."""
    out = dict(base or {})
    for k, v in fields.items():
        if k not in FIELDS:
            continue
        v = str(v).strip()[:4000]
        if k == "kind" and v not in KINDS and not (v in OLD_KINDS and (base or {}).get("kind") == v):
            continue
        if k == "priority" and v not in PRIORITIES:
            continue
        if k == "status" and v not in STATUSES:
            continue
        out[k] = v
    return out


def image_ext(data):
    """The picture's file type from its first bytes, or "" if it isn't one."""
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        return "png"
    if data[:3] == b"\xff\xd8\xff":
        return "jpg"
    if data[:6] in (b"GIF87a", b"GIF89a"):
        return "gif"
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "webp"
    return ""


def add_shot(item, data, ext):
    """Saves a picture for `item` (a dict in the list) and records its name."""
    os.makedirs(SHOTS, exist_ok=True)
    shots = item.setdefault("shots", [])
    n = 1
    while True:
        name = "%d_%d.%s" % (item["id"], n, ext)
        if name not in shots and not os.path.exists(os.path.join(SHOTS, name)):
            break
        n += 1
    with open(os.path.join(SHOTS, name), "wb") as f:
        f.write(data)
    shots.append(name)
    return name


def state_summary(st):
    """One line saying when and where the game was, for the item's notes."""
    if not isinstance(st, dict):
        return ""
    bits = []
    for k in ("when", "weather"):
        if st.get(k):
            bits.append(str(st[k]))
    where = str(st.get("where") or "")
    if st.get("tile"):
        where += (" " if where else "") + "(tile %s)" % st["tile"]
    if where:
        bits.append(where)
    if st.get("jobs"):
        bits.append("jobs: " + ", ".join(str(j) for j in st["jobs"]))
    return " · ".join(bits)


def build_info():
    """The latest zip: its version, when it was built, and its size."""
    if not os.path.exists(ZIP):
        return {"available": False}
    info = {"available": True, "size_mb": round(os.path.getsize(ZIP) / 1048576, 1),
            "built": datetime.fromtimestamp(os.path.getmtime(ZIP)).strftime("%d %b %Y, %H:%M"),
            "version": ""}
    try:
        with open(BUILD_INFO, encoding="utf-8") as f:
            info.update(json.load(f))
    except (OSError, ValueError):
        pass
    return info


def lan_address():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("10.255.255.255", 1))  # no packet is sent; this picks the network card
        return s.getsockname()[0]
    except OSError:
        return "127.0.0.1"
    finally:
        s.close()


class Handler(BaseHTTPRequestHandler):
    server_version = "Tracker/1"

    def log_message(self, fmt, *args):
        sys.stdout.write("%s  %s\n" % (time.strftime("%H:%M:%S"), fmt % args))

    def _send(self, code, body, ctype="application/json; charset=utf-8", extra=None):
        data = body if isinstance(body, bytes) else body.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        for k, v in (extra or {}).items():
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(data)

    def _json(self, code, obj):
        self._send(code, json.dumps(obj, ensure_ascii=False))

    def _raw(self, limit):
        n = int(self.headers.get("Content-Length") or 0)
        if n > limit:
            raise ValueError("too large")
        data = b""
        while len(data) < n:
            chunk = self.rfile.read(n - len(data))
            if not chunk:
                break
            data += chunk
        return data

    def _body(self, limit=100000):
        return json.loads(self._raw(limit) or b"{}")

    def _file(self, folder, name, ctype):
        path = os.path.join(folder, name)
        if not re.fullmatch(r"[\w.-]+", name) or not os.path.isfile(path):
            self._send(404, "Not found", "text/plain")
            return
        with open(path, "rb") as f:
            self._send(200, f.read(), ctype)

    def do_GET(self):
        path = urlparse(self.path).path
        if path in ("/", "/index.html"):
            self._send(200, open(PAGE, encoding="utf-8").read(), "text/html; charset=utf-8")
        elif path == "/dev":
            self._send(200, open(DEV_PAGE, encoding="utf-8").read(), "text/html; charset=utf-8")
        elif path == "/api/dev":
            try:
                plan = json.load(open(DEV_PLAN, encoding="utf-8"))
            except (OSError, ValueError):
                plan = {}
            self._json(200, {"version": project_version(), "build": build_info(), "plan": plan,
                             "history": dev_history(), "shots": dev_shots()})
        elif path.startswith("/devshots/"):
            parts = path[len("/devshots/"):].split("/")
            if len(parts) == 2 and re.fullmatch(r"[\w.-]+", parts[0]) and parts[0].endswith("shots"):
                self._file(os.path.join(STATUS_DIR, parts[0]), parts[1], IMAGE_TYPES.get(parts[1].rsplit(".", 1)[-1].lower(), "application/octet-stream"))
            else:
                self._send(404, "Not found", "text/plain")
        elif path == "/wiki" or path.startswith("/wiki/"):
            self._wiki(path)
        elif path == "/api/items":
            with _lock:
                d = load()
            self._json(200, {"items": d["items"], "version": project_version(), "build": build_info(),
                             "choices": {"kind": KINDS, "priority": PRIORITIES, "status": STATUSES},
                             "rules": QUEUE_RULES})
        elif path.startswith("/shots/"):
            name = path[len("/shots/"):]
            self._file(SHOTS, name, IMAGE_TYPES.get(name.rsplit(".", 1)[-1].lower(), "application/octet-stream"))
        elif path.startswith("/reports/"):
            self._file(REPORTS, path[len("/reports/"):], "application/json; charset=utf-8")
        elif path == "/download":
            if not os.path.exists(ZIP):
                self._send(404, "No build yet.", "text/plain")
                return
            v = build_info().get("version") or project_version()
            name = "StrangeRanger-%s.zip" % v if v else "StrangeRanger.zip"
            self.send_response(200)
            self.send_header("Content-Type", "application/zip")
            self.send_header("Content-Length", str(os.path.getsize(ZIP)))
            self.send_header("Content-Disposition", 'attachment; filename="%s"' % name)
            self.end_headers()
            with open(ZIP, "rb") as f:
                while True:
                    chunk = f.read(1 << 20)
                    if not chunk:
                        break
                    self.wfile.write(chunk)
        else:
            self._send(404, "Not found", "text/plain")

    def _wiki(self, path):
        if path == "/wiki":
            self._send(301, "", "text/plain", {"Location": "/wiki/"})
            return
        rel = path[len("/wiki/"):] or "index.html"
        if rel.endswith("/"):
            rel += "index.html"
        if not os.path.exists(os.path.join(WIKI_DIR, "index.html")):
            build_wiki()
        full = os.path.normpath(os.path.join(WIKI_DIR, *rel.split("/")))
        if not full.startswith(WIKI_DIR + os.sep) or not os.path.isfile(full):
            self._send(404, "Not found", "text/plain")
            return
        with open(full, "rb") as f:
            self._send(200, f.read(), WIKI_TYPES.get(full.rsplit(".", 1)[-1].lower(), "application/octet-stream"))

    def do_POST(self):
        path = urlparse(self.path).path
        if path == "/wiki/rebuild":
            build_wiki()
            self._send(303, "", "text/plain", {"Location": "/wiki/"})
            return
        m = re.fullmatch(r"/api/items/(\d+)/shots", path)
        if m:
            self._post_shot(int(m.group(1)))
            return
        if path == "/api/report":
            self._post_report()
            return
        if path != "/api/items":
            self._send(404, "Not found", "text/plain")
            return
        try:
            fields = self._body()
        except ValueError:
            self._json(400, {"error": "bad request"})
            return
        item = clean(fields, {"kind": "bug", "priority": "medium", "status": "open",
                              "version": project_version(), "fixed_in": "", "notes": "", "who": "", "fix": "", "check": ""})
        if not item.get("title"):
            self._json(400, {"error": "a title is needed"})
            return
        with _lock:
            d = load()
            now = datetime.now().strftime("%Y-%m-%d %H:%M")
            item.update({"id": d["next_id"], "created": now, "updated": now})
            d["next_id"] += 1
            d["items"].append(item)
            save(d)
        self._json(200, item)

    def _post_shot(self, item_id):
        """A picture for an item, sent as the raw image."""
        try:
            data = self._raw(MAX_SHOT)
        except ValueError:
            self._json(413, {"error": "that picture is too big (15 MB at most)"})
            return
        ext = image_ext(data)
        if not ext:
            self._json(400, {"error": "that isn't a picture"})
            return
        with _lock:
            d = load()
            for it in d["items"]:
                if it["id"] == item_id:
                    name = add_shot(it, data, ext)
                    it["updated"] = datetime.now().strftime("%Y-%m-%d %H:%M")
                    save(d)
                    self._json(200, {"shot": name, "item": it})
                    return
        self._json(404, {"error": "no such item"})

    def _post_report(self):
        """The game's F9 report: a new item with its picture and state."""
        try:
            body = self._body(MAX_REPORT)
        except ValueError:
            self._json(400, {"error": "bad request"})
            return
        try:
            png = base64.b64decode(str(body.get("png") or ""))
        except ValueError:
            png = b""
        st = body.get("state") if isinstance(body.get("state"), dict) else {}
        summary = state_summary(st)
        notes = str(body.get("notes") or "").strip()
        fields = {"title": body.get("title") or "Report from the game", "kind": body.get("kind") or "bug",
                  "priority": body.get("priority") or "medium", "who": body.get("who") or "",
                  "version": str(st.get("version") or project_version()),
                  "notes": (notes + "\n\n" if notes else "") + ("In the game: " + summary if summary else "")}
        item = clean(fields, {"kind": "bug", "priority": "medium", "status": "open",
                              "version": project_version(), "fixed_in": "", "notes": "", "who": "", "fix": "", "check": ""})
        with _lock:
            d = load()
            now = datetime.now().strftime("%Y-%m-%d %H:%M")
            item.update({"id": d["next_id"], "created": now, "updated": now, "from_game": True})
            d["next_id"] += 1
            if image_ext(png):
                add_shot(item, png, image_ext(png))
            if st:
                os.makedirs(REPORTS, exist_ok=True)
                name = "%d.json" % item["id"]
                with open(os.path.join(REPORTS, name), "w", encoding="utf-8") as f:
                    json.dump(st, f, ensure_ascii=False)
                item["report"] = name
            d["items"].append(item)
            save(d)
        self._json(200, item)

    def do_PUT(self):
        m = re.fullmatch(r"/api/items/(\d+)", urlparse(self.path).path)
        if not m:
            self._send(404, "Not found", "text/plain")
            return
        try:
            fields = self._body()
        except ValueError:
            self._json(400, {"error": "bad request"})
            return
        with _lock:
            d = load()
            for i, it in enumerate(d["items"]):
                if it["id"] == int(m.group(1)):
                    new = clean(fields, it)
                    if not new.get("title"):
                        self._json(400, {"error": "a title is needed"})
                        return
                    new["updated"] = datetime.now().strftime("%Y-%m-%d %H:%M")
                    d["items"][i] = new
                    save(d)
                    self._json(200, new)
                    return
        self._json(404, {"error": "no such item"})

    def do_DELETE(self):
        ms = re.fullmatch(r"/api/items/(\d+)/shots/([\w.-]+)", urlparse(self.path).path)
        if ms:
            with _lock:
                d = load()
                for it in d["items"]:
                    if it["id"] == int(ms.group(1)) and ms.group(2) in it.get("shots", []):
                        it["shots"].remove(ms.group(2))
                        save(d)  # the file stays in tracker_data/shots, just in case
                        self._json(200, {"ok": True, "item": it})
                        return
            self._json(404, {"error": "no such picture"})
            return
        m = re.fullmatch(r"/api/items/(\d+)", urlparse(self.path).path)
        if not m:
            self._send(404, "Not found", "text/plain")
            return
        with _lock:
            d = load()
            before = len(d["items"])
            d["items"] = [it for it in d["items"] if it["id"] != int(m.group(1))]
            if len(d["items"]) == before:
                self._json(404, {"error": "no such item"})
                return
            save(d)
        self._json(200, {"ok": True})


def main():
    srv = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    sys.stdout.reconfigure(line_buffering=True)
    print("Strange Ranger tracker")
    print("  on this computer:  http://localhost:%d" % PORT)
    print("  on the network:    http://%s:%d" % (lan_address(), PORT))
    print("  list kept in:      %s" % DATA)
    print("Ctrl+C to stop.")
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
