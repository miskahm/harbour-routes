#!/bin/bash
# Runs unpacked QML over the installed packages in a private mount namespace.
set -eu
cd "$(dirname "$0")"
host=${1:?Usage: tests/phone.sh root@phone}
remote=$(ssh "$host" 'mktemp -d /tmp/routes-test.XXXXXXXX')
[[ $remote =~ ^/tmp/routes-test\.[A-Za-z0-9]+$ ]]
dir=$(mktemp -d)
trap 'rm -rf "$dir"; ssh "$host" "rm -rf $remote"' EXIT
sqlite3 "$dir/routes.db" <<'SQL'
CREATE TABLE workouts(id INTEGER PRIMARY KEY AUTOINCREMENT, sport TEXT, started INTEGER, ms INTEGER DEFAULT 0, meters REAL DEFAULT 0, saved INTEGER DEFAULT 0);
CREATE TABLE fixes(workout INTEGER, stamp INTEGER, lat REAL, lon REAL, segment INTEGER, ms INTEGER, meters REAL, PRIMARY KEY(workout,stamp));
INSERT INTO workouts VALUES(1,'Run',1798620000000,400000,1100,1);
INSERT INTO fixes VALUES(1,1798620000000,60.17,24.94,1,0,0),(1,1798620200000,60.175,24.942,0,200000,560),(1,1798620400000,60.18,24.94,0,400000,1100);
SQL
scp -O "$dir/routes.db" probe.qmlpart "$host:$remote/"
ssh "$host" "cd $remote && unshare -m --propagation private bash -s" <<'REMOTE'
set -eu
chmod 755 .
base=$PWD
mkdir -p data/harbour-routes/harbour-routes docs
mv routes.db data/harbour-routes/harbour-routes/
chown -R defaultuser:defaultuser data docs
atlas=/home/defaultuser/.local/share/harbour-routes/harbour-routes/finland.atlas
if [ -f "$atlas" ]; then ln -s "$atlas" data/harbour-routes/harbour-routes/; fi
mount --bind "$base/docs" /home/defaultuser/Documents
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
    runuser -u defaultuser -- env PULSE_SINK=sink.null QT_LOGGING_RULES="qml.debug=true;qt.qml.warning=true;default.warning=true" HOME=/home/defaultuser XDG_DATA_HOME="$base/data" XDG_RUNTIME_DIR=/run/user/100000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/100000/dbus/user_bus_socket WAYLAND_DISPLAY=../../display/wayland-0 QT_QPA_PLATFORM=wayland /usr/bin/$name &
    pid=$!
    (sleep 36; kill "$pid" 2>/dev/null || true) &
    guard=$!
    wait "$pid"
    if [ "$name" = harbour-routes ]; then journalctl -b -t harbour-routes -n 55 --no-pager; fi
    kill "$guard" 2>/dev/null || true
done
ls docs/Routes
REMOTE
