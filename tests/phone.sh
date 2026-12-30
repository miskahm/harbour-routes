#!/bin/bash
# Runs unpacked QML over the installed packages in a private mount namespace.
set -euo pipefail
phone_ssh() { command ssh -o BatchMode=yes -i "${SSH_KEY:-$HOME/.ssh/id_ed25519}" "$@"; }
phone_scp() { command scp -o BatchMode=yes -i "${SSH_KEY:-$HOME/.ssh/id_ed25519}" "$@"; }
rpm=${2:-}
if [[ -n $rpm ]]; then rpm=$(realpath "$rpm"); fi
cd "$(dirname "$0")"
host=${1:?Usage: tests/phone.sh root@phone}
remote=$(phone_ssh "$host" 'mktemp -d /tmp/routes-test.XXXXXXXX')
[[ $remote =~ ^/tmp/routes-test\.[A-Za-z0-9]+$ ]]
dir=$(mktemp -d)
trap 'rm -rf "$dir"; phone_ssh "$host" "rm -rf $remote"' EXIT
sqlite3 "$dir/routes.db" <<'SQL'
CREATE TABLE workouts(id INTEGER PRIMARY KEY AUTOINCREMENT, sport TEXT, started INTEGER, ms INTEGER DEFAULT 0, meters REAL DEFAULT 0, saved INTEGER DEFAULT 0);
CREATE TABLE fixes(workout INTEGER, stamp INTEGER, lat REAL, lon REAL, segment INTEGER, ms INTEGER, meters REAL, PRIMARY KEY(workout,stamp));
INSERT INTO workouts VALUES(1,'Run',1798620000000,400000,1100,1);
INSERT INTO fixes VALUES(1,1798620000000,60.17,24.94,1,0,0),(1,1798620200000,60.175,24.942,0,200000,560),(1,1798620400000,60.18,24.94,0,400000,1100);
SQL
cp probe.qmlpart "$dir/"
if [[ ${MAP_TEST:-0} == 1 ]]; then sed -i 's/downloadTest: false/downloadTest: true/' "$dir/probe.qmlpart"; fi
if [[ -n $rpm ]]; then
    bsdtar -xf "$rpm" -C "$dir" ./usr/bin/harbour-routes ./usr/share/harbour-routes/qml
    phone_scp -O -r "$dir/usr" "$host:$remote/"
fi
phone_scp -O "$dir/routes.db" "$dir/probe.qmlpart" "$host:$remote/"
phone_ssh "$host" "cd $remote && unshare -m --propagation private bash -s" <<'REMOTE'
set -eu
chmod 755 .
base=$PWD
mkdir -p data/harbour-routes/harbour-routes docs
mv routes.db data/harbour-routes/harbour-routes/
chown -R defaultuser:defaultuser data docs
atlas=/home/defaultuser/.local/share/harbour-routes/harbour-routes/finland.atlas
if [ -f "$atlas" ]; then ln -s "$atlas" data/harbour-routes/harbour-routes/; fi
mount --bind "$base/docs" /home/defaultuser/Documents
if [ -d usr ]; then
    mount --bind "$base/usr/bin/harbour-routes" /usr/bin/harbour-routes
    mount --bind "$base/usr/share/harbour-routes/qml" /usr/share/harbour-routes/qml
fi
for name in harbour-routes harbour-oura; do
    cp -R /usr/share/$name/qml "$name"
    if [ "$name" = harbour-routes ]; then
        sed -i '/id: root/a\    function pressAction() { action.triggered() }
            /objectName: "recordAction"/a\            id: action' "$name/CoverPage.qml"
    fi
    sed -i '$d' "$name/$name.qml"
    cat probe.qmlpart >> "$name/$name.qml"
    echo '}' >> "$name/$name.qml"
    mount --bind "$base/$name" /usr/share/$name/qml
done
for name in harbour-routes harbour-oura harbour-routes; do
    runuser -u defaultuser -- env PULSE_SINK=sink.null QT_LOGGING_RULES="qml.debug=true;qt.qml.warning=true;default.warning=true" HOME=/home/defaultuser XDG_DATA_HOME="$base/data" XDG_RUNTIME_DIR=/run/user/100000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/100000/dbus/user_bus_socket WAYLAND_DISPLAY=../../display/wayland-0 QT_QPA_PLATFORM=wayland sh -c 'echo $$ > "$XDG_DATA_HOME/test.pid"; exec "$1"' probe /usr/bin/$name >"$base/out" 2>&1 &
    pid=$!
    (sleep 240; kill "$pid" 2>/dev/null || true) </dev/null >/dev/null 2>&1 &
    guard=$!
    wait "$pid" || { head -4 "$base/out"; exit 1; }
    kill "$guard" 2>/dev/null || true
    journalctl -b "_PID=$(cat data/test.pid)" --no-pager >>"$base/out"
    grep -oE 'ROUTES_GPS (true|false)' "$base/out" || true
    if grep -E 'ROUTES_TEST_FAILED|Invalid alias reference|ReferenceError|TypeError|SyntaxError|is not a type' "$base/out"; then exit 1; fi
    if [ "$name" = harbour-routes ]; then
        test -s docs/Routes/route-1-*.gpx
        mv docs/Routes/route-1-*.gpx "$base/checked.gpx"
        test -s docs/Routes/workouts-v1.json
    else
        test -s docs/Routes/oura-v1.json
        sed -i 's/expectRing: false/expectRing: true/' harbour-routes/harbour-routes.qml
    fi
    echo "$name probe passed"
done
REMOTE
