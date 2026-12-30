# Building and testing Routes

## Sailfish RPM

With the regular [Sailfish SDK](https://docs.sailfishos.org/Tools/Platform_SDK/SDK_Platform_SDK_Command_Map/), choose an installed target and build from the repository root. Check the resulting RPM before submitting to Harbour.

```sh
sfdk config target=SailfishOS-5.2.0.15-aarch64
sfdk build
sfdk check -s harbour RPMS/harbour-routes-*.aarch64.rpm
```

### Container build

Use Podman and a Sailfish SDK container with the SailfishOS-5.2.0.15-aarch64 target. If you already have a container named `sfbuild` with that target, skip the create command.

```sh
podman create --name sfbuild -u 0:0 -e HOME=/home/mersdk \
  docker.io/coderus/sailfishos-platform-sdk sleep infinity
./build.sh
```

Set `SFBUILD_CONTAINER` and `SFBUILD_TARGET` to override those defaults. The script starts the container, stages a clean source tree under the SDK user's home, runs mb2 and copies the resulting RPM to `dist/`. Package dependencies are in [the RPM spec](rpm/harbour-routes.spec). The app can run without Oura or a map file.

## Tests

Run `./tests/run.sh` with Bash, g++, pkg-config, Qt 5 Core, Gui, Network and SQL development files, moc, Node.js and the SQLite driver. Set `SANITIZE=1` for AddressSanitizer and UndefinedBehaviorSanitizer. These tests use temporary storage, synthetic fixes, a local HTTP fixture and the actual JavaScript display functions.

With both apps installed, run `tests/phone.sh root@phone`. Optionally pass a candidate Routes RPM as the second argument. Set `MAP_TEST=1` to download Macau directly on the phone (about 2.3 MiB) and test removal. The host needs sqlite3, OpenSSH and bsdtar for RPM extraction. Set `SSH_KEY` to override the default Ed25519 key. The harness launches the apps as defaultuser in a private mount namespace, substitutes test data and Documents, mutes workout cues and briefly activates positioning. It fails on missing expected exports, broken assertions and QML errors. A live GPS fix is reported separately. This test runs outside SailJail.

## Phone downloads

The app requests the chosen map directly from the [Mapsforge mirror](https://ftp-stud.hs-esslingen.de/pub/Mirrors/download.mapsforge.org/maps/v5/) over HTTPS. The bundled catalogue gives approximate sizes. The transfer checks the live response length and available space, then verifies the Mapsforge header (versions 3 through 5), declared file length, bounding box and zoom intervals before atomic installation. Files can change upstream. The app relies on HTTPS for authenticity and does not pin a separate checksum. Retry an interrupted download from the start.

The app ships a snapshot of the worldwide catalogue so browsing and searching work offline. To refresh it for a new build, run `python3 tools/catalogue.py > build/maps.json`, compare against `qml/maps.json` and replace the bundled file. The script follows the mirror’s directory listings. It fetches no map payloads. Compare with `python3 tools/catalogue.py https://download.mapsforge.org/maps/v5/` to check for mirror lag. Review the expected counts in the host and phone tests when the listing changes.

The renderer reads visible ways and street names from the most detailed tile index. It skips POIs and inner polygon rings. The [format specification](https://github.com/mapsforge/mapsforge/blob/master/docs/Specification-Binary-Map-File.md) describes the coordinate and tag encodings. Run `tests/render.sh directory` with downloaded country files to exercise the renderer.

## Optional legacy atlas conversion

The converter needs a C++17 compiler, Qt 5 Gui development files, libosmium, protozero, Boost headers, zlib and pkg-config. Choose a regional OpenStreetMap PBF from [Geofabrik](https://download.geofabrik.de/). For example, to build Finland, run these commands from the repository root.

```sh
mkdir -p build/maps
curl -fL https://download.geofabrik.de/europe/finland-latest.osm.pbf -o build/maps/finland.osm.pbf
tools/atlas.sh build/maps/finland.osm.pbf build/maps/finland.atlas
```

The renderer also recognises custom `*.atlas` files in the private app data directory. Only catalogue entries have management controls. The converter reads nodes and ways, skips multipolygon assembly and omits some large land and water fills. At wide zoom levels only the track is shown. The app does not provide turn-by-turn directions.

The optional `tests/render.sh build/regions` uses Qt 6 Quick on the host to render a synthetic Helsinki track into `build/preview.png`. It also checks each available country at its capital, removes the temporary links and confirms cached streets disappear. It expects moc at `/usr/lib/qt6/moc`.

The atlas is a derived database. Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), licensed under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Keep attribution and licence information with redistributed maps.
