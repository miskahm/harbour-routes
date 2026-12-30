#!/usr/bin/env python3
"""Build a pinned local catalogue or serve only its listed atlas files."""
import argparse
import hashlib
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import shutil
import struct

COUNTRIES = "denmark estonia finland iceland latvia lithuania norway sweden".split()
MANIFEST = Path(__file__).resolve().parents[1] / "qml/maps.json"


def entry(path):
    with path.open("rb") as source:
        magic, count = struct.unpack(">II", source.read(8))
        if magic != 0x52544531 or not 0 < count <= 500000:
            raise ValueError(path)
        offset = 8 + count * 12
        for key, start, length in struct.iter_unpack(">III", source.read(count * 12)):
            if key >= 1 << 24 or start != offset or not 5 <= length <= 8388608:
                raise ValueError(path)
            offset += length
        if offset != path.stat().st_size:
            raise ValueError(path)
        source.seek(0)
        digest = hashlib.sha256()
        for block in iter(lambda: source.read(1 << 20), b""):
            digest.update(block)
    return dict(id=path.stem, name=path.stem.capitalize(), bytes=offset, sha256=digest.hexdigest())


def serve(directory, port):
    paths = {}
    for item in json.loads(MANIFEST.read_text()):
        name = item["id"]
        path = directory / (name + ".atlas")
        if name in COUNTRIES and path.is_file() and not path.is_symlink() and entry(path) == item:
            paths["/" + path.name] = path

    class Maps(BaseHTTPRequestHandler):
        def do_GET(self):
            path = paths.get(self.path)
            if path is None:
                self.send_error(404)
                return
            with path.open("rb") as source:
                self.send_response(200)
                self.send_header("Content-Type", "application/octet-stream")
                self.send_header("Content-Length", str(path.stat().st_size))
                self.end_headers()
                try:
                    shutil.copyfileobj(source, self.wfile, 128 * 1024)
                except (BrokenPipeError, ConnectionResetError):
                    pass

        def log_message(self, *args):
            pass

    if not paths:
        raise SystemExit("No matching maps found")
    with ThreadingHTTPServer(("127.0.0.1", port), Maps) as server:
        print("Serving", len(paths), "verified maps", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--serve", action="store_true")
    parser.add_argument("--port", type=int, default=38764)
    args = parser.parse_args()
    if args.serve:
        serve(args.directory, args.port)
    else:
        entries = [entry(args.directory / (name + ".atlas")) for name in COUNTRIES]
        MANIFEST.write_text(json.dumps(entries, indent=2) + "\n")
