#!/usr/bin/env python3
"""Serve build/web locally with gzip, like a production static host."""
import argparse
import gzip
import http.server
import os
import socketserver
from functools import partial

COMPRESSIBLE = {".html", ".js", ".wasm", ".pck", ".json", ".css", ".svg"}


class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        super().end_headers()

    def send_head(self):
        path = self.translate_path(self.path)
        ext = os.path.splitext(path)[1].lower()
        accepts_gzip = "gzip" in self.headers.get("Accept-Encoding", "")
        if os.path.isfile(path) and accepts_gzip and ext in COMPRESSIBLE:
            with open(path, "rb") as f:
                body = gzip.compress(f.read(), compresslevel=6)
            self.send_response(200)
            self.send_header("Content-Type", self.guess_type(path))
            self.send_header("Content-Encoding", "gzip")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Vary", "Accept-Encoding")
            self.end_headers()
            if self.command != "HEAD":   # HEAD responses carry headers only
                self.wfile.write(body)
            return None
        return super().send_head()

    def log_message(self, fmt, *args):
        if os.environ.get("HH_SERVE_LOG"):
            super().log_message(fmt, *args)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8080)
    ap.add_argument("--bind", default="127.0.0.1")
    ap.add_argument("--root", default="build/web")
    args = ap.parse_args()
    ROOT = os.path.abspath(args.root)
    socketserver.ThreadingTCPServer.allow_reuse_address = True
    with socketserver.ThreadingTCPServer(
        (args.bind, args.port), partial(Handler, directory=ROOT)
    ) as httpd:
        print(f"serving {ROOT} with gzip at http://{args.bind}:{args.port}/", flush=True)
        httpd.serve_forever()
