#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/regions
for name in denmark estonia finland iceland latvia lithuania norway sweden; do
    path="build/regions/$name"
    if [[ -s $path.atlas ]]; then continue; fi
    url="https://download.geofabrik.de/europe/$name-latest.osm.pbf"
    curl -fsSL --retry 3 "$url.md5" -o "$path.md5"
    curl -fsSL --retry 3 "$url" -o "$path-latest.osm.pbf"
    (cd build/regions && md5sum -c "$name.md5")
    tools/atlas.sh "$path-latest.osm.pbf" "$path.atlas.tmp"
    mv "$path.atlas.tmp" "$path.atlas"
done
python3 tools/catalogue.py build/regions
