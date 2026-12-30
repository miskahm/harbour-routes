#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
project=${1:-.}
name=$(basename "$project"/*.desktop .desktop)
podman start sfbuild >/dev/null
dir=$(podman exec sfbuild mktemp -d /home/mersdk/routes.XXXXXXXX)
trap 'podman exec sfbuild rm -rf "$dir"' EXIT
files=(src qml rpm icons CMakeLists.txt "$name.desktop" LICENSE)
if [[ $name == harbour-oura ]]; then files+=(prebuilt); fi
tar -C "$project" -cf - "${files[@]}" | podman exec -i sfbuild tar -C "$dir" -xf -
podman exec sfbuild chown -R mersdk:mersdk "$dir"
podman exec -w "$dir" -e SUDO_USER=mersdk -e HOME=/home/mersdk sfbuild mb2 -t SailfishOS-5.2.0.15-aarch64 build
mkdir -p dist
podman exec sfbuild sh -c "cd $dir/RPMS && tar -cf - $name-[0-9]*.aarch64.rpm" | tar -C dist -xf -
