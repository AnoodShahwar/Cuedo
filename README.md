# Cuedo

![Tests](https://github.com/AnoodShahwar/cuedo/actions/workflows/ci.yml/badge.svg)

Location-triggered reminders for Android, built with Flutter.

Save a place, and Cuedo alerts you when you arrive or leave, with your
reminders for that place in the alert. It works offline.

## How it works
- Places and reminders are stored on the phone with Drift (SQLite).
- Android geofences watch each place.
- A foreground service backs them up by measuring distance itself, because
  geofence events proved unreliable on budget Android phones.
- A small tested decision layer (`PresenceTracker`) turns raw distances into
  "arrived" and "left" alerts, with a margin and two-reading confirmation so
  GPS jitter doesn't cause false alerts.

## Built with
Flutter, Dart, Drift, native_geofence, flutter_foreground_task, flutter_map,
geolocator, flutter_local_notifications.

## Run the tests
    flutter test