#!/bin/bash
set -eu
mkdir -p build/maps
qtflags="$(pkg-config --cflags --libs Qt5Gui)"
read -r -a qt <<< "$qtflags"
g++ -O3 -std=c++17 -fPIC -Ibuild/maps/usr/include tools/atlas.cpp -o build/maps/atlas "${qt[@]}" -lz -pthread
build/maps/atlas "$1" "$2"
