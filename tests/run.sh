#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for h in tracker exchange; do moc src/$h.h -o "$tmp/$h.cpp"; done
g++ -std=c++14 -fPIC -Isrc tests/check.cpp src/tracker.cpp "$tmp"/*.cpp $(pkg-config --cflags --libs Qt5Sql Qt5Core) -o "$tmp/check"
"$tmp/check"
echo "Tracker, milestone sounds, storage, GPX and summary sync passed"
