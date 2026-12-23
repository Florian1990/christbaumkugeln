#!/usr/bin/env python3
"""Behaves like the parts of GitHub the updater uses, for tests without network.

fake_github.py PORT VERSION INSTALLER
http://127.0.0.1:PORT/<mode>/repos/...: mode "good", "tampered" (wrong checksum), "empty"
(nothing released) or "limited" (too many requests).
"""
import hashlib
import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

port, version, installer = int(sys.argv[1]), sys.argv[2], sys.argv[3]
content = open(installer, "rb").read()
base = f"http://127.0.0.1:{port}"


class Handler(BaseHTTPRequestHandler):
    def answer(self, code, body=b"", **headers):
        self.send_response(code)
        for name, value in headers.items():
            self.send_header(name, value)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_):
        pass

    def do_GET(self):
        mode, _, path = self.path[1:].partition("/")
        if mode == "limited":
            self.answer(403)
        elif mode in ("good", "tampered") and path == "repos/Florian1990/christbaumkugeln/releases/latest":
            digest = hashlib.sha256(content if mode == "good" else b"other").hexdigest()
            assets = [{"name": "game-linux.zip", "browser_download_url": base + "/none", "size": 1, "digest": "sha256:00"},
                      {"name": "game.msi", "browser_download_url": base + "/download", "size": len(content), "digest": "sha256:" + digest}]
            self.answer(200, json.dumps({"tag_name": "v" + version, "assets": assets}).encode())
        elif mode == "download":
            self.answer(302, Location=base + "/storage")
        elif mode == "storage":
            self.answer(200, content)
        else:
            self.answer(404)


ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
