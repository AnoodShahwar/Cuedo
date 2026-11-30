# Cuedo

[![CI](https://github.com/AnoodShahwar/cuedo/actions/workflows/ci.yml/badge.svg)](https://github.com/AnoodShahwar/cuedo/actions/workflows/ci.yml)

A location-based reminder app for Android, built with Flutter.

Save the places you go to. When you arrive at or leave one, Cuedo shows a notification that lists your own reminders for that place: "Fries" at McDonald's, "Bring the charger" when you leave home.

> Personal project, 2026. Built and tested on one phone (Tecno Spark 10 Pro, Android 13). See [Known limits](#known-limits) before you rely on it.

<!-- Add screenshots here. Suggested: Places, a place, Add place, an alert. -->
<!-- ![Places](docs/places.png) ![A place](docs/place.png) ![Add place](docs/add.png) -->

## What it does

- **Places:** pick a spot on an OpenStreetMap map, or search an address. Choose a name, icon, colour and radius (100, 200 or 500 m), and whether to alert on arrive, leave, or both.
- **Reminders per place:** checklist items and plain notes. An alert shows the unticked items and the notes.
- **Edit and delete:** change anything, including moving the pin. Long-press tiles to delete several at once.
- **Search your places** by name.
- **No duplicates:** place names are unique, and two places cannot sit within 30 m of each other.
- **Activity:** a history of real arrivals and departures, read from an on-device log.
- **Settings:** real permission, battery and GPS status, with buttons that fix each problem.

Saving places, reminders and alerts all work offline. The map pictures and address search need internet.

## How it detects arriving and leaving

Android geofences alone were not reliable on the test phone: some trips never fired, others fired late. So Cuedo uses two layers:

1. **Android geofences** (`native_geofence`), the system's own battery-friendly detection.
2. **A foreground service** (`flutter_foreground_task`) that reads GPS about once a minute and measures the distance to every place.

The second layer feeds a small, tested decision class, `PresenceTracker` (`lib/logic/presence_tracker.dart`):

- A place must be left by a 30 m margin before it counts as left.
- Two readings in a row must agree before an arrival or departure counts, which filters GPS jitter.
- The first reading for a place never alerts.
- Its state is saved to a file, so a service restart does not lose track of where you were (ignored if older than 1 hour).

Because both layers can notice the same event, an alert for the same place and event is skipped if one was shown in the last 10 minutes.

## Known limits

These come from real trips on one budget phone. I would rather list them than hide them.

- **Alerts are not instant.** With the watching service, a "leave" alert came 2 to 10 minutes after crossing the boundary, and an "arrive" alert 1 to 7 minutes after.
- **Checks can slip.** They run every 60 s when the phone is in use, but with the phone in a bag and mobile data and Wi-Fi off, gaps of 1 to 5 minutes, and once about 38 minutes, appeared. I did not find the cause.
- **No GPS indoors in some places** (22 timeouts in a row inside a mall). No location means no alert.
- **Android geofences were unreliable** on this phone, and battery settings changed the result a lot.
- **After a phone reboot,** the watching service does not restart until the app is opened once.
- **Reinstalling the app deletes all places.** There is no backup yet.
- **Android only.** No iOS version.
- **Address search covers Pakistan only** and depends on OpenStreetMap data, which is patchy for small shops.
- The duplicate-alert skip and the saved-state restore have unit tests for their logic, but I have not yet verified them over a long real trip.

## Tech

- Flutter / Dart (beta channel: Flutter 3.42, Dart 3.12)
- Local database: Drift (SQLite) with migrations (schema version 4)
- Map: `flutter_map` with OpenStreetMap tiles (no API key); search via Nominatim
- Background: `native_geofence`, `flutter_foreground_task`, `geolocator`
- Notifications: `flutter_local_notifications`
- Fonts: Bricolage Grotesque and DM Sans, bundled in the app

## Tests and CI

28 unit tests cover the arrive/leave decision logic, the activity log parser and the duplicate-place rules. GitHub Actions runs `flutter test` on every push.

```
flutter test
```

## Run it

You need Flutter and an Android phone or emulator.

```
flutter pub get
dart run build_runner build --force-jit
flutter run
```

For a real-world test, use `flutter run --release` and unplug the phone. Hot reload does not install anything on the phone.

Notes from this setup: `permission_handler` is pinned to 12.0.1 (13.x broke the build on this toolchain), and the project is built with Windows Developer Mode on.

## Roadmap (not in v1)

- Accounts and cloud backup, so reinstalling keeps your places
- Family sharing: family members send you a list that pops up when you reach the shop
- A GPS accuracy filter (ignore readings worse than about 100 m)
- Measuring battery use
- iOS

## Credits

Map data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors. Address search by [Nominatim](https://nominatim.org/).

Made by [Anood Shahwar](https://github.com/AnoodShahwar).