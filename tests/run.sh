#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for h in tracker exchange maps; do moc src/$h.h -o "$tmp/$h.cpp"; done
flags=(-std=c++14 -Wall -Wextra -fPIC -Isrc)
if [[ ${SANITIZE:-0} == 1 ]]; then
    flags+=(-g "-fsanitize=address,undefined" -fno-omit-frame-pointer -fno-sanitize-recover=all)
fi
qtflags="$(pkg-config --cflags --libs Qt5Sql Qt5Core)"
read -r -a qt <<< "$qtflags"
g++ "${flags[@]}" tests/check.cpp src/tracker.cpp "$tmp"/{tracker,exchange}.cpp "${qt[@]}" -o "$tmp/check"
"$tmp/check"
echo "Tracker, milestone sounds, storage, GPX and summary sync passed"
qtflags="$(pkg-config --cflags --libs Qt5Network Qt5Gui)"
read -r -a qt <<< "$qtflags"
g++ "${flags[@]}" tests/maps.cpp src/maps.cpp src/mapsforge.cpp "$tmp/maps.cpp" "${qt[@]}" -o "$tmp/maps"
"$tmp/maps"
echo "Map downloads, failures, cancellation, replacement and removal passed"
node tests/format.js
