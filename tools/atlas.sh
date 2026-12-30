#!/bin/bash
set -eu
mkdir -p build/maps
g++ -O3 -std=c++17 -fPIC -Ibuild/maps/usr/include tools/atlas.cpp -o build/maps/atlas $(pkg-config --cflags --libs Qt5Gui) -lz -pthread
build/maps/atlas "$1" "$2"
