#!/bin/bash
set -eu
mkdir -p build
/usr/lib/qt6/moc src/mapview.h > build/moc_map.cpp
qtflags="$(pkg-config --cflags --libs Qt6Quick)"
read -r -a qt <<< "$qtflags"
g++ -std=c++17 -fPIC -I. -Isrc tests/render.cpp src/mapview.cpp src/mapsforge.cpp build/moc_map.cpp "${qt[@]}" -lz -o build/render
QT_QPA_PLATFORM=offscreen build/render "${1:-build/maps}" build/preview.png
