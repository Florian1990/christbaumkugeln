#!/usr/bin/env python3
"""Behaves like the parts of GitHub the updater uses, for tests without network.

fake_github.py PORT VERSION INSTALLER [--log FILE]
Token "good": fine. "blind": no access. "tampered": wrong checksum. Others: 401.
The file storage runs on PORT+1 and refuses requests that carry a token, as the real one does.
"""
import argparse
import hashlib
import json
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

args = argparse.ArgumentParser()
args.add_argument("port", type=int)
args.add_argument("version")
args.add_argument("installer")
args.add_argument("--log")
args = args.parse_args()
content = open(args.installer, "rb").read()
api, storage = f"http://127.0.0.1:{args.port}", f"http://127.0.0.1:{args.port + 1}"
repo = "/repos/Florian1990/christbumkugeln/releases"


class Handler(BaseHTTPRequestHandler):
    def answer(self, code, body=b"", **headers):
        if args.log:
            with open(args.log, "a") as log:
                log.write(f"{self.server.server_port} {self.path} {code} token={'Authorization' in self.headers}\n")
        self.send_response(code)
        for name, value in headers.items():
            self.send_header(name, value)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_):
        pass

    def do_GET(self):
        token = self.headers.get("Authorization", "").removeprefix("Bearer ")
        if self.server.server_port != args.port:
            return self.answer(400 if token else 200, b"" if token else content)
        if token == "blind":
            return self.answer(404)
        if token not in ("good", "tampered"):
            return self.answer(401)
        if self.path == repo + "/latest":
            digest = hashlib.sha256(content if token == "good" else b"other").hexdigest()
            assets = [{"name": "christbaumkugeln-linux.zip", "url": api + repo + "/assets/1", "size": 1, "digest": "sha256:00"},
                      {"name": "christbaumkugeln.msi", "url": api + repo + "/assets/2", "size": len(content), "digest": "sha256:" + digest}]
            return self.answer(200, json.dumps({"tag_name": "v" + args.version, "assets": assets}).encode())
        if self.path == repo + "/assets/2" and self.headers.get("Accept") == "application/octet-stream":
            return self.answer(302, Location=storage + "/file?signature=x")
        self.answer(404)


threading.Thread(target=ThreadingHTTPServer(("127.0.0.1", args.port + 1), Handler).serve_forever, daemon=True).start()
ThreadingHTTPServer(("127.0.0.1", args.port), Handler).serve_forever()
