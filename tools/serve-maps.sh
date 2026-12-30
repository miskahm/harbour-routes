#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
phone=${1:?Usage: tools/serve-maps.sh phone [directory]}
python3 tools/catalogue.py "${2:-build/regions}" --serve &
server=$!
trap 'kill "$server" 2>/dev/null || true' EXIT
ssh -i "${SSH_KEY:-$HOME/.ssh/id_ed25519}" -o BatchMode=yes -o ExitOnForwardFailure=yes \
    -o ServerAliveInterval=30 -o ServerAliveCountMax=3 -NT -R 127.0.0.1:38764:127.0.0.1:38764 "$phone" &
tunnel=$!
trap 'kill "$server" "$tunnel" 2>/dev/null || true' EXIT
wait -n "$server" "$tunnel"
