# Building and testing Routes

## Sailfish RPM

Use Podman and a Sailfish SDK container with the SailfishOS-5.2.0.15-aarch64 target. If you already have a container named `sfbuild` with that target, skip the create command.

```sh
podman create --name sfbuild -u 0:0 -e HOME=/home/mersdk \
  docker.io/coderus/sailfishos-platform-sdk sleep infinity
./build.sh
```

The script starts the container, stages a clean source tree under the SDK user's home, runs mb2 and copies the resulting RPM to `dist/`. Package dependencies are in [the RPM spec](rpm/harbour-routes.spec). The app can run without Oura or a map file.

## Tests

Run `./tests/run.sh` with Bash, g++, pkg-config, Qt 5 Core and SQL development files, moc and the SQLite driver. The tests use a temporary database and synthetic fixes to check countdown timing, kilometre alerts, distance filtering, recovery, GPX segments and summary exchange.

With both apps installed, run `./tests/phone.sh root@phone` using your phone's SSH address. The host needs sqlite3 and OpenSSH. The harness launches the installed apps as the phone user outside SailJail, using a private mount namespace, temporary databases and a temporary Documents directory. It briefly activates positioning and exercises audio cues that may be audible on the device. Inspect the QA log for page loads, cover actions, sync and matching saved and reopened point counts. This harness does not test SailJail permission prompts.

## Build a regional map

The converter needs a C++17 compiler, Qt 5 Gui development files, libosmium, protozero, Boost headers, zlib and pkg-config. Choose a regional OpenStreetMap PBF from [Geofabrik](https://download.geofabrik.de/). For example, to build Finland, run these commands from the repository root.

```sh
mkdir -p build/maps
curl -fL https://download.geofabrik.de/europe/finland-latest.osm.pbf -o build/maps/finland.osm.pbf
tools/atlas.sh build/maps/finland.osm.pbf build/maps/finland.atlas
```

Follow the [map installation instructions](README.md#offline-maps). The current app reads one file named `finland.atlas` even for another region. The converter reads nodes and ways, skips multipolygon assembly and omits some large land and water fills. At wide zoom levels only the track is shown. The app does not provide turn-by-turn directions.

The optional `tests/render.sh` uses Qt 6 Quick on the host to render a synthetic Helsinki track into `build/preview.png`. It expects moc at `/usr/lib/qt6/moc`.

The atlas is a derived database. Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), licensed under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Keep attribution and licence information with redistributed maps.
