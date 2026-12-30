# Routes 0.3.0 and Oura 0.3.1 verification

This update supersedes the local server and Oura recommendations in the historical review below.

- Routes now downloads [Mapsforge](https://download.mapsforge.org/) v5 files over HTTPS on the phone. The SSH service was stopped before the test. A real Estonia download and confirmed deletion passed on Jolla Phone 2. Finland’s existing atlas remains installed. The host rendered Tallinn from a complete map and checked the seven other capitals with their real map headers and sampled tiles. The HTTP fixture covers failures, cancellation, redirects, changed content length, malformed headers and atomic installation. Both regular and sanitized tests passed.
- Oura links the Rust backend into its executable. A child process runs the CLI before Qt initialization. The static archive is regenerated with the lockfile during the build. The versioned external D-Bus dependency is gone. The embedded client now needs maintenance with app updates.
- Both RPMs passed Harbour validation, RPM lint and installed file checks. Both apps passed the isolated summary exchange test. The Rust suite passed 28 unit tests and host smoke checks. On the phone, a Bluetooth scan succeeded and the installed backend returned summaries and hourly heart rate from a synthetic database. No live pairing or ring sync was performed. The phone did not acquire an accurate GPS fix during the short tests. The device harness runs outside SailJail.

## Historical review of Routes 0.2.0

Reviewed on 30 December 2026 for Sailfish OS 5.2, aarch64. The scope covered Routes C++, QML, JavaScript, the map converter and transfer path, storage, permissions, desktop and RPM packaging, host tests and phone harness. Oura coverage was limited to the exchange, build design and RPM checks.

## Findings and changes

| Area | Finding and resolution |
| --- | --- |
| Map integrity | Downloads use a fixed loopback endpoint and a catalogue supplied by the RPM. The app streams into a temporary file, checks available space, validates size and SHA-256, then commits atomically. Cancellation, transfer failure and invalid responses preserve the old file. The server serves only verified map names. |
| Map rendering | The renderer now checks offsets, compressed and decoded sizes, feature names and vertex counts. It reloads indexes and invalidates cached backgrounds after changes. Overlapping border cells use the larger compressed cell, so some roads may be absent near borders. |
| Recording | A paused recording could be deleted through the generic delete method while its ID remained live. Only the explicit discard path can now delete it. Live maps avoid recurring database reads when no points changed. |
| Statistics | A long cycling step could cross two kilometre boundaries. The split calculation now interpolates every crossing. |
| Sharing | Routes rejects oversized files, non-regular files, symlinks and out-of-range timestamps. It filters implausible ring values and only returns known fields. Documents snapshots remain plaintext and unauthenticated. They are for display only. GPX files include location. |
| Packaging | The initial Harbour check rejected direct GeoClue and SQLite plugin dependencies. Both drivers are present on the test phone through the browser and system shell. The RPM now relies on those platform drivers. Check both on stripped-down images. The executable is stripped and the spec includes a URL. |
| Test reliability | The original device script printed logs without checking outcomes. It now checks cover actions, navigation, save and reopen, shared rows and GPX creation. It can stage a candidate RPM and download Estonia, exercise the confirmation dialog and remove the test copy. Test sessions mute cues. |

## Verification

- Normal and sanitized host tests passed, including SQLite recovery, GPS filtering, countdown, sound signals, milestones, GPX segments, summary validation and JavaScript statistics. The network fixture exercises success, concurrent requests, cancellation, bad size and digest, redirects, missing files and a disconnected server.
- Qt 6 offscreen rendering found map detail at all eight capitals and verified that clearing each map removes its background. This complements the Qt 5.6 device tests.
- The Jolla Phone 2 harness passed two Routes launches and one Oura 0.3.0 launch with isolated data. Estonia downloaded through the real tunnel and the confirmation dialog removed it. No accurate GPS fix arrived during either short session. The harness allows time-only recordings. Outdoor distance accuracy, extended screen-off recording, physical speaker output and the interactive SailJail grant flow remain unverified in this run.
- Clang static analysis of the host-buildable tracker, exchange tests, map downloader and renderer returned no diagnostics. ShellCheck passed. Gitleaks scanned the extracted RPM. These checks do not prove absence of defects.
- The 5.2.0.15 SDK produced an aarch64 RPM. RPM lint reported zero warnings and errors. The [official validator](https://github.com/sailfishos/sdk-harbour-rpmvalidator/tree/f4f085718c419cae10a1102f9e6b9894fcc25f29) passed. This covers [basic Harbour checks](https://docs.sailfishos.org/Develop/Apps/Harbour/). Store review is separate. The installed package passed RPM verification.

See [BUILDING.md](BUILDING.md) for reproduction. With the container and validator checkout available, run `tests/harbour.sh dist/harbour-routes-0.2.0-1.aarch64.rpm path/to/sdk-harbour-rpmvalidator`.

## Build recommendation

**Routes** should keep CMake and the RPM spec as its build definition. Use the regular SDK's `sfdk build` on developer machines and keep the Podman wrapper for the existing Platform SDK environment. The [Platform SDK documentation](https://docs.sailfishos.org/Tools/Platform_SDK/Building_Packages/) and [command map](https://docs.sailfishos.org/Tools/Platform_SDK/SDK_Platform_SDK_Command_Map/) identify `mb2 build` as the corresponding command. The container's `sfdk` is a compatibility shim. Only the mb2 path was run here. The wrapper now supports a configurable container and target. The community SDK image is unpinned, so pin its digest for reproducible CI.

**Oura** has a separate Rust BLE helper. Keep the modern cross-compiler for now. The configured aarch64 SDK repository lists Rust and Cargo 1.75.0. The vendored BlueZ library uses [Rust 2024](https://doc.rust-lang.org/edition-guide/rust-2024/index.html), which requires 1.85 or newer. Locked dependency metadata also lists Rust 1.89 for uuid. Moving the existing code directly to the target compiler would fail.

For a reproducible Oura build, pin the modern Rust toolchain, keep the target sysroot, use Cargo's locked mode without the current unlocked fallback, and make helper generation a tracked build prerequisite. A fresh build should fail if the required toolchain is missing. For Harbour distribution, the [validator rules](https://github.com/sailfishos/sdk-harbour-rpmvalidator/blob/f4f085718c419cae10a1102f9e6b9894fcc25f29/rpmvalidation.sh) permit private executables under `/usr/share/harbour-oura/libexec/`. Oura 0.3.0 currently installs under `/usr/libexec/harbour-oura/`. Its RPM also failed the versioned dependency check for `libdbus-1.so.3(LIBDBUS_1_3)(64bit)`. Check the actual linkage with the target toolchain and the validator maintainers before changing the BLE stack. Retest both pairing and sync after any packaging change. The Oura repository and installed package were left unchanged.
