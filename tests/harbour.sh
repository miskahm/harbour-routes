#!/bin/bash
# Run a checkout of the official validator in the existing Platform SDK.
set -euo pipefail
rpm=${1:?Usage: tests/harbour.sh package.rpm validator-checkout}
validator=${2:?Provide a checkout of sailfishos/sdk-harbour-rpmvalidator}
container=${SFBUILD_CONTAINER:-sfbuild}
name=$(basename "$rpm")
podman start "$container" >/dev/null
sdk() { podman exec -u mersdk "$container" "$@"; }
dir=$(sdk mktemp -d)
trap 'sdk rm -rf "$dir"' EXIT
tar -C "$validator" --exclude=.git -cf - . | podman exec -u mersdk -i "$container" tar -C "$dir" -xf -
podman exec -u mersdk -i "$container" tee "$dir/$name" <"$rpm" >/dev/null
podman exec -u mersdk -w "$dir" "$container" bash rpmvalidation.sh -c -g "$dir" "$name"
