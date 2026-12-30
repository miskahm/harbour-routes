#!/usr/bin/env python3
"""Regenerate the bundled catalogue from directory listings, without fetching map files."""
import json
import re
import sys
import urllib.request
from html import unescape

MIRROR = "https://ftp-stud.hs-esslingen.de/pub/Mirrors/download.mapsforge.org/maps/v5/"


def listing(base, folder=""):
    with urllib.request.urlopen(base + folder, timeout=30) as response:
        html = response.read().decode()
    count = 0
    for line in html.splitlines():
        match = re.search(r'<a href="([^"/?]+(?:/|\.map))">', line)
        if not match:
            continue
        name = match[1]
        if not re.fullmatch(r"[a-zA-Z0-9_-]+(?:/|\.map)", name):
            raise ValueError(name)
        count += 1
        path = folder + name
        if name.endswith("/"):
            yield from listing(base, path)
        else:
            text = unescape(re.sub("<[^>]+>", "", line)).strip()
            size = re.search(r"\s([0-9.]+)([KMGT]?)$", text)
            if not size:
                raise ValueError(text)
            yield dict(id=path[:-4], bytes=round(float(size[1]) * 1024 ** " KMGT".index(size[2] or " ")))
    if not count:
        raise ValueError("Empty directory " + folder)


if __name__ == "__main__":
    entries = sorted(listing(sys.argv[1] if len(sys.argv)>1 else MIRROR), key=lambda row: row["id"])
    print("[\n" + ",\n".join("  " + json.dumps(item) for item in entries) + "\n]")
