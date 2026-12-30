# Routes for Sailfish OS

Native Qt 5.6 / Silica GPS recorder for Jolla Phone 2 (Sailfish 5.2 aarch64). The app requests Location, Documents and Audio. Audio is used only for playback. It has no network client or account. Sailfish can use its own positioning services according to system settings.

![Dashboard, progress and cover with synthetic data](screenshots/routes.png)

## Record

1. Enable positioning, open Routes and choose Run, Walk, Ride or Hike. Start outdoors. A new run counts down 3, 2, 1. Cancel from the app or cover to stop before recording. The timer and GPS start at Go. Walk, Ride, Hike and Resume start immediately. Wait for GPS accuracy to appear before setting off.
2. Tap the map to expand. Drag to pan, use +/− to zoom, and tap Follow to centre again. The white dot marks the start and orange marks the most recent point. An approximate location can centre the map before a usable fix arrives.
3. Keep the app open. On the home screen, tap the cover play action to start the selected sport (Run by default). The same action pauses and resumes that session. Open Routes to save or discard it. Routes requests CPU keepalive while recording and releases it on pause. Closing the process stops recording. A recovered session opens paused.
4. Pause and Save to review the route, kilometre splits and averages. A session without GPS points saves time only. Tap an activity in history to reopen its route or export timestamped GPX 1.1. Use Progress for weekly distances, longest sessions and fastest average over at least 1 km by sport.

Use **Workout sounds** to turn the countdown beeps and start, pause, resume and save cues on or off. The preference persists across launches. The visual countdown works when muted.

With **Workout sounds** enabled, choose **Distance alerts** for all activity types. The default is every kilometre. Choose 5 km or 10 km for fewer alerts, or Off to keep just the countdown and workout controls. Ordinary kilometres play one chime, multiples of 5 play two and multiples of 10 play three. Routes remembers the interval. Only newly crossed milestones trigger sounds, including after a pause or recovery.

The database is `~/.local/share/harbour-routes/harbour-routes/routes.db`. Accepted fixes and time are committed together. Without new points the timer is checkpointed every ten seconds. Fixes older than 15 seconds, fixes with unknown accuracy or uncertainty over 40 m, small jitter and unlikely speeds are filtered. A pause or gap over 30 seconds starts a separate GPX segment. GPS drift can still affect distance. The map shows streets, paths and selected features, without routing or turn instructions.

## Oura exchange

Install harbour-oura 0.3.0 from the sibling oura_sailfish project. Grant Documents to both apps.

- In Routes open **Oura sync → Share workouts**. Open **Routes** at the bottom of Oura to see date, start time, sport, metres and active time.
- Sync a real ring in Oura, then open **Routes → Share ring data**. In Routes open **Oura sync** to see available steps, active calories and sleep scores. Workout details show the matching day's context. Sleep uses the wake date when available.
- Each share replaces a local snapshot. Refresh reads the other app's latest file. Share again after additions or deletions. **Remove my file** removes the publishing app's snapshot. Demo ring data is excluded. Ring totals and workouts stay separate to avoid counting the same activity twice.

The files are `Documents/Routes/workouts-v1.json` and `oura-v1.json`. Both are plaintext and readable by apps with Documents access. They exclude track points, ring keys and raw ring events. GPX exports in the same folder contain precise locations and timestamps. Deleting a recording leaves exported files in place.

## Build and test

Use the persistent Sailfish SDK Podman container named sfbuild with the SailfishOS-5.2.0.15-aarch64 target. The build script stages a clean source tree in a temporary SDK directory. The Oura build uses its existing prebuilt aarch64 helper.

```sh
./build.sh
./build.sh ../oura_sailfish
./tests/run.sh
```

Install the two RPMs from dist on the phone with rpm -Uvh. Host tests use Qt 5 Core, Sql, moc and the SQLite driver. With both packages installed, `tests/phone.sh jolla2` uses root SSH and a private mount namespace to exercise the installed QML with isolated databases and Documents. It activates positioning briefly, triggers workout sounds and removes the temporary data. The phone's audio policy may play the cues even when the test requests the null sink. Inspect QA lines for the saved and reopened point count, page loads and sync. The harness launches as defaultuser outside SailJail.

## Offline map

The map is a separate local data file. This installation uses [Geofabrik's Finland extract](https://download.geofabrik.de/europe/finland.html), © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), under the [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/). The generated atlas is derived data under ODbL. The app code is MIT. Keep the attribution and licence with any map redistribution.

To regenerate with Qt 5 Gui, libosmium, protozero, Boost headers and zlib on Linux, run the commands below. The converter reads nodes and ways, skips multipolygon assembly and omits some large land and water fills. At very wide zoom levels only the track is shown. Outside the installed region GPS recording and GPX still work. Another regional PBF can be converted under the same filename.

```sh
mkdir -p build/maps
curl -fL https://download.geofabrik.de/europe/finland-latest.osm.pbf -o build/maps/finland.osm.pbf
tools/atlas.sh build/maps/finland.osm.pbf build/maps/finland.atlas
tests/render.sh   # optional preview with host Qt 6 Quick
scp -O build/maps/finland.atlas jolla2:/tmp/finland.atlas
ssh jolla2 'd=/home/defaultuser/.local/share/harbour-routes/harbour-routes
runuser -u defaultuser -- mkdir -p "$d" &&
install -o defaultuser -g defaultuser -m 600 /tmp/finland.atlas "$d/finland.atlas" &&
rm /tmp/finland.atlas'
```

Close Routes before replacing its atlas. Reinstalling the RPM retains the map and database.
