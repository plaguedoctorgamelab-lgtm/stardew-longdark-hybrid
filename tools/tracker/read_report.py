"""Puts a friend's report file on the tracker (M2 piece 9).

F9 in the friends' build saves "Strange Ranger report <date>.zip" to their
Downloads folder, and they send it on. This reads one and posts it to the
tracker on this computer, as F9 does in the lab's builds: the picture, what
happened, the game's state with the save, and the log.

Run:   python -I tools/tracker/read_report.py <file.zip> [--from NAME]
Test:  python -I tools/tracker/read_report.py --self-test

A friend's file is untrusted. It is read in memory and nothing in it is
unpacked to disk or run; only the three names below are looked at, each with
a size limit, and anything else is refused in plain words.
"""

import argparse
import base64
import io
import json
import lzma
import os
import sys
import threading
import urllib.request
import zipfile
import zlib
from http.server import BaseHTTPRequestHandler, HTTPServer

TRACKER = "http://127.0.0.1:%d" % int(os.environ.get("TRACKER_PORT", "8080"))
LIMITS = {"report.json": 20 * 1048576, "shot.png": 10 * 1048576, "log.txt": 2 * 1048576}
PNG = b"\x89PNG\r\n\x1a\n"


class Refused(Exception):
    pass


def read(source):
    """The report in a zip (a path or an open file), as the tracker takes it."""
    parts = {}
    try:
        with zipfile.ZipFile(source) as z:
            for name, most in LIMITS.items():
                if name not in z.namelist():
                    continue
                with z.open(name) as f:
                    data = f.read(most + 1)   # the size the zip claims isn't believed
                if len(data) > most:
                    raise Refused("%s in it is too big" % name)
                parts[name] = data
    except (zipfile.BadZipFile, zlib.error, lzma.LZMAError, EOFError, OSError, RuntimeError, NotImplementedError) as e:
        raise Refused("the file is damaged or isn't a zip (%s)" % e)
    if "report.json" not in parts:
        raise Refused("it has no report.json, so it isn't a report from the game")
    try:
        d = _plain(json.loads(parts["report.json"].decode("utf-8")))
    except (ValueError, RecursionError):
        raise Refused("its report.json can't be read")
    if not isinstance(d, dict) or not isinstance(d.get("state"), dict) or not str(d.get("title") or "").strip():
        raise Refused("its report.json isn't a report from the game")
    png = parts.get("shot.png", b"")
    if png and not png.startswith(PNG):
        raise Refused("its picture isn't a PNG")
    state = dict(d["state"])
    state["log"] = parts.get("log.txt", b"").decode("utf-8", "replace")
    return {"title": str(d["title"])[:300], "notes": str(d.get("notes") or "")[:2000],
            "png": base64.b64encode(png).decode("ascii"), "state": state}


def _plain(v):
    """The same, without half characters, which can't be written to a file."""
    return json.loads(json.dumps(v, ensure_ascii=False).encode("utf-8", "replace").decode("utf-8"))


def post(report, who="", tracker=TRACKER):
    body = json.dumps(dict(report, who=_plain(who))).encode("utf-8")
    req = urllib.request.Request(tracker + "/api/report", data=body, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.loads(r.read().decode("utf-8"))


def _zip(parts):
    b = io.BytesIO()
    with zipfile.ZipFile(b, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in parts.items():
            z.writestr(name, data)
    return b.getvalue()


def self_test():
    got = []

    class Fake(BaseHTTPRequestHandler):
        def do_POST(self):
            got.append((self.path, json.loads(self.rfile.read(int(self.headers["Content-Length"])))))
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b'{"id": 7}')

        def log_message(self, *a):
            pass

    srv = HTTPServer(("127.0.0.1", 0), Fake)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    good = {"report.json": json.dumps({"title": "Lost hat", "notes": "red", "state": {"when": "Day 3", "save": {"version": 4}}}),
            "shot.png": PNG + b"x", "log.txt": "a line"}
    bad = []
    item = post(read(io.BytesIO(_zip(good))), "Sam", "http://127.0.0.1:%d" % srv.server_port)
    path, body = got[0]
    if not (item["id"] == 7 and path == "/api/report" and body["title"] == "Lost hat" and body["who"] == "Sam"
            and body["state"]["save"] == {"version": 4} and body["state"]["log"] == "a line" and base64.b64decode(body["png"]) == PNG + b"x"):
        bad.append("a good report arrives whole")
    odd = read(io.BytesIO(_zip({"report.json": '{"title": "a\\ud800b", "state": {"x": "\\udfff"}}'})))
    try:
        json.dumps(odd, ensure_ascii=False).encode("utf-8")
    except UnicodeEncodeError:
        bad.append("half characters are taken out")
    whole = _zip(good)
    for what, data in {
        "not a zip": b"hello", "cut short": whole[:len(whole) // 2], "no report": _zip({"log.txt": "x"}),
        "broken json": _zip({"report.json": "{"}), "another json": _zip({"report.json": "[1]"}),
        "a false picture": _zip(dict(good, **{"shot.png": b"MZ"})), "too big": _zip(dict(good, **{"log.txt": b"0" * (LIMITS["log.txt"] + 1)})),
    }.items():
        try:
            read(io.BytesIO(data))
            bad.append(what + " is refused")
        except Refused:
            pass
    srv.shutdown()
    print("report reader self-test %s" % ("passed" if not bad else "FAILED: %s" % bad))
    return 0 if not bad else 1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("file", nargs="?")
    ap.add_argument("--from", dest="who", default="", help="who sent it")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    sys.stdout.reconfigure(errors="replace")
    if a.self_test:
        return self_test()
    if not a.file:
        ap.error("which file?")
    try:
        report = read(a.file)
    except Refused as e:
        print("Not put on the tracker: %s." % e)
        return 1
    try:
        item = post(report, a.who)
    except OSError as e:
        print("The report is fine, but the tracker didn't answer (%s). Is it running?" % e)
        return 1
    print("On the tracker as #%s: %s" % (item.get("id"), report["title"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
