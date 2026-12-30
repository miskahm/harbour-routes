# Routes for Sailfish OS

Record runs, walks, rides and hikes on your phone. Routes uses GPS, stores workouts locally and works without an account or a network connection.

[Latest published aarch64 RPM](https://github.com/miskahm/harbour-routes/releases/latest) · [Offline maps](#offline-maps) · [Connect Oura](#connect-oura)

The screenshots and instructions below show the 0.5.0 source build. The published RPM may be older.

<p>
  <img src="screenshots/dashboard.png" width="240" alt="Weekly distance, activity selector and workout history">
  <img src="screenshots/session.png" width="240" alt="Paused run with distance, pace, active time and resume or save actions">
  <img src="screenshots/workout.png" width="240" alt="Saved run with a route, kilometre splits and Oura summary">
</p>

- **Record from the home screen.** Pick an activity, then start, pause or resume it from the Sailfish cover. Runs begin with a three-second countdown.
- **Follow your route.** See distance, active time and average pace or cycling speed. Tap the map to pan, zoom or follow your position.
- **Listen for milestones.** Open **Sounds** to choose 1, 5 or 10 km alerts, or switch them off. One chime marks an ordinary kilometre, two mark multiples of five and three mark multiples of ten.
- **Review your progress.** Compare eight weeks of training by sport, check kilometre splits, revisit personal records or export a GPX file.
- **Connect [Oura for Sailfish OS](https://github.com/miskahm/harbour-oura).** View steps and sleep alongside your workout and see recorded workouts in Oura.

<p>
  <img src="screenshots/map.png" width="240" alt="Full-screen offline map of a sample run around Töölönlahti in Helsinki">
  <img src="screenshots/progress.png" width="240" alt="Eight weeks of running and personal records">
  <img src="screenshots/oura.png" width="240" alt="Daily ring summaries shared with Routes">
</p>

<details>
<summary>Offline maps, sounds and home screen cover</summary>

<p>
  <img src="screenshots/maps.png" width="240" alt="Searchable Mapsforge downloads filtered to Europe">
  <img src="screenshots/sounds.png" width="240" alt="Workout cues and distance alerts">
  <img src="screenshots/cover.png" width="170" alt="Home screen cover showing weekly totals and the selected activity">
</p>
</details>

Screenshots use synthetic workouts and ring data. Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright).

## First workout

Install an [RPM](https://github.com/miskahm/harbour-routes/releases/latest) or [build the current version](BUILDING.md) for Sailfish OS 5.2 aarch64. Routes was built with Qt 5.6 and Silica and tested on Jolla Phone 2.

1. Enable positioning and allow **Location** for tracking, **Audio** for playback and **Documents** for GPX export and optional Oura sharing.
2. Select an activity and press **Start**, or use the cover play action. For runs, recording starts at **Go**. Wait for GPS accuracy to appear before setting off.
3. Keep the app open while recording. You can minimise it and turn off the screen. If the process stops, reopen Routes to recover the session paused.
4. Choose **Pause → Save**. Open the activity from history to review the route or export it. A session without GPS points saves time only.

## Offline maps

Open **Maps** in the bottom row, search for a country or region and tap **Download**. Use **Show** to browse by region or see only installed maps. The catalogue includes all 416 files in the [Mapsforge v5 directory](https://download.mapsforge.org/maps/v5/) as of 30 December 2026. **World overview** shows coastlines at wide zoom levels. Download a regional map for streets.

You can cancel a download or remove a map without deleting workouts. Maps installed in earlier versions remain available. The public 0.1.0 release still uses [manual Finland installation](https://github.com/miskahm/harbour-routes/tree/v0.1.0#offline-maps).

The phone downloads [Mapsforge maps](https://download.mapsforge.org/) directly over HTTPS from the Esslingen mirror. No computer or tunnel is needed. Wi-Fi is recommended for large downloads. Allow **Internet** for the connection and keep Routes open during the transfer. After installation, the map follows your position automatically and works offline. Outside the installed regions you can still record, review and export your track.

## Connect Oura

Requires [Oura 0.3.0 or later](https://github.com/miskahm/harbour-oura/releases/latest) and Documents access in both apps. Sharing is manual and works on the same phone.

| Direction | Share | View |
| --- | --- | --- |
| Routes → Oura | In Routes, choose **Oura → Share workouts**. | In Oura, open **Routes** at the bottom of the dashboard to see sport, date, start time, duration and distance. |
| Oura → Routes | In Oura, sync your ring, then choose **Routes → Share ring data**. | In Routes, open **Oura** for steps, active calories and sleep scores. Open a workout to see steps and sleep for that date. |

Each share replaces the sending app's snapshot. Share again after changes or deletions. **Refresh** reads the latest file. **Remove file** deletes the snapshot published by the current app. Oura excludes demo data and keeps workouts separate from ring totals to avoid double counting.

## Privacy

Only a manual map download makes a network request. The mirror sees your IP address and the requested map. Routes sends no GPS points, workouts or ring data to the map server. Sailfish positioning services follow your system settings.

- **Private history** lives in `~/.local/share/harbour-routes/harbour-routes/routes.db`.
- **Shared summaries** live in `Documents/Routes/workouts-v1.json` and `Documents/Routes/oura-v1.json`. These plaintext files exclude GPS points, ring keys and raw ring events. Other apps with Documents access can read them.
- **GPX exports** in the same folder include precise coordinates and timestamps. Deleting a workout leaves existing exports and snapshots in place.

## Development and licensing

See [Building and testing](BUILDING.md) for SDK setup, tests and map conversion. The app is [MIT licensed](LICENSE) and reuses interface components from [harbour-oura](https://github.com/miskahm/harbour-oura). Maps use [OpenStreetMap data](https://www.openstreetmap.org/copyright) and are distributed under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).
