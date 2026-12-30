#!/bin/bash
set -eu
mkdir -p build
/usr/lib/qt6/moc src/mapview.h > build/moc_map.cpp
g++ -std=c++17 -fPIC -I. -Isrc tests/render.cpp src/mapview.cpp build/moc_map.cpp $(pkg-config --cflags --libs Qt6Quick) -o build/render
QT_QPA_PLATFORM=offscreen build/render build/maps/finland.atlas build/preview.png
