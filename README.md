<p align="center">
  <img src="docs/banner.png" alt="Cuedo: reminders that show up where you need them" width="100%">
</p>

<p align="center">
  <a href="https://github.com/AnoodShahwar/Cuedo/releases/tag/v1.0.0"><img src="https://img.shields.io/badge/DOWNLOAD-APK%20v1.0.0-5CE0A8?style=for-the-badge&logo=android&logoColor=white" alt="Download APK"></a>
  <img src="https://img.shields.io/badge/PLATFORM-ANDROID-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android">
  <img src="https://img.shields.io/badge/BUILT%20WITH-FLUTTER-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/ALERTS-WORK%20OFFLINE-FFB547?style=for-the-badge" alt="Alerts work offline">
  <a href="https://github.com/AnoodShahwar/Cuedo/actions/workflows/ci.yml"><img src="https://github.com/AnoodShahwar/Cuedo/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
</p>

<h3 align="center">Your own checklist, at the exact place you need it. 📍</h3>

<p align="center">
  Save the places you go to and write what you need there. When you <b>arrive</b> or <b>leave</b>, Cuedo pops up your list:<br>
  <i>"Fries"</i> at McDonald's · <i>"ID card"</i> at university · <i>"Charger"</i> when you leave home.
</p>

---

## 🤔 Why Cuedo

You tell yourself "buy milk on the way back", then walk straight past the shop. A normal to-do list only helps if you open it at the right moment. Cuedo opens itself at the right moment: it watches for the place, not the clock.

> 🧪 A personal project, built and tested on one phone (Tecno Spark 10 Pro, Android 13). It is honest about what works and what doesn't: see [Honest limits](#-honest-limits).

## ✨ Features

| | Feature | What it does |
| --- | --- | --- |
| 📍 | **Places on a map** | Pick a spot on an OpenStreetMap map, or search an address. Choose a radius of 100, 200 or 500 m. |
| 🔔 | **Arrive and leave alerts** | Alert on arrive, leave, or both, for each place. |
| ✅ | **A list per place** | Checklist items and plain notes. The alert shows what you haven't ticked yet. |
| 🎨 | **Your own look** | Every place gets its own icon and colour, shown as tiles ("2 to bring"). |
| 🔎 | **Search and bulk delete** | Find a place by name. Long-press tiles to delete several at once. |
| 🚫 | **No duplicates** | Names are unique, and two places can't sit within 30 m of each other. |
| 🕘 | **Activity** | A history of real arrivals and departures, read from an on-device log. |
| 🛠️ | **Honest settings** | Real permission, battery and GPS status, with a button that fixes each problem. |
| 📴 | **Works offline** | Saving, lists and alerts need no internet. Only the map pictures and address search do. |

## 📱 Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/places.png" width="230" alt="Places"><br><sub><b>Your places</b></sub></td>
    <td align="center"><img src="docs/place.png" width="230" alt="A place"><br><sub><b>A place and its list</b></sub></td>
    <td align="center"><img src="docs/add-place.png" width="230" alt="Add place"><br><sub><b>Add a place, with search</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/alert.png" width="230" alt="An alert"><br><sub><b>The arrival alert</b></sub></td>
    <td align="center"><img src="docs/activity.png" width="230" alt="Activity"><br><sub><b>Activity</b></sub></td>
    <td align="center"><img src="docs/settings.png" width="230" alt="Settings"><br><sub><b>Settings and status</b></sub></td>
  </tr>
</table>

<!-- Demo video: add the link here once it is recorded, for example:
<p align="center"><a href="https://..."><b>▶ Watch the 30-second demo</b></a></p>
-->

## 🚶 How it works

```
 📍 Save a place   →   📝 Write your list   →   🚶 Go about your day   →   🔔 Cuedo shows your list
```

## 🧠 Under the hood

Android's own geofences were **not reliable enough** on the test phone: some trips never fired and others fired late. So Cuedo runs two detection layers side by side:

```
 Android geofence ──────────────────────┐
                                        ├──► alerted in the last 10 min? ──► yes: skip
 GPS check (~60 s) ──► PresenceTracker ─┘                                └──► no: 🔔 show your list
```

- **Layer 1: Android geofences** (`native_geofence`). The system's own, battery-friendly detection.
- **Layer 2: a foreground service** (`flutter_foreground_task`) that reads GPS about once a minute and measures the distance to every place.
- **`PresenceTracker`** (`lib/logic/presence_tracker.dart`) decides arrived or left. You must be 30 m past the edge to count as left, two readings in a row must agree (this filters GPS jitter), and the first reading for a place never alerts. Its state is saved to a file, so a service restart doesn't lose track of where you were.
- **Duplicate skip.** Both layers can notice the same event, so the same place and event is alerted only once in 10 minutes. The two layers run in separate isolates and can't share variables, so this check uses a small shared file.

## 💡 What I learned

- **Test on a real device.** Geofencing that looks fine in theory failed on a budget phone with an aggressive battery manager. That is the reason the fallback exists.
- **Keep decisions out of the plugins.** The arrive/leave and duplicate-place rules are plain Dart with no Android code, so they have fast unit tests.
- **Background code lives in other isolates.** Shared state has to go through the database or files.
- **Write the limits down.** Measured behaviour belongs in the README, not hidden.

## 🚧 Honest limits

These come from real trips on one budget phone. I'd rather list them than hide them.

- ⏱️ **Alerts aren't instant.** A "leave" alert came 2 to 10 minutes after crossing the boundary, an "arrive" alert 1 to 7 minutes after.
- 🕳️ **Checks can slip.** They run every 60 s when the phone is in use, but with the phone in a bag and data and Wi-Fi off, gaps of 1 to 5 minutes (once about 38) appeared. I didn't find the cause.
- 🏬 **No GPS indoors in some places** (22 timeouts in a row inside a mall). No location means no alert.
- 🔋 **Android geofences were unreliable** on this phone, and battery settings changed the result a lot.
- 🔄 **After a phone reboot,** the watching service doesn't restart until the app is opened once.
- 📌 **Saving a place while you stand inside it** fires an "arrived" alert straight away.
- 🗑️ **Reinstalling deletes all places.** There is no backup yet.
- 🌍 **Address search covers Pakistan only** and depends on OpenStreetMap data, which is patchy for small shops. The map itself works anywhere.
- 🤖 **Android only.** No iOS version.
- 🧪 The duplicate-alert skip and the saved-state restore have unit tests, but I haven't yet verified them over a long real trip.

## 🧰 Tech

| Area | What it uses |
| --- | --- |
| App | Flutter / Dart (beta channel: Flutter 3.42, Dart 3.12) |
| Local database | Drift (SQLite) with migrations, schema version 4 |
| Map and search | `flutter_map` with OpenStreetMap tiles (no API key), Nominatim for search |
| Background | `native_geofence`, `flutter_foreground_task`, `geolocator` |
| Notifications | `flutter_local_notifications` |
| Fonts | Bricolage Grotesque and DM Sans, bundled so they work offline |
| Tests and CI | `flutter_test`, GitHub Actions |

<details>
<summary><b>📁 Project layout</b></summary>

```
lib/
  main.dart                 app start, alert code, watching service
  watch_control.dart        start and stop the service
  data/database.dart        Drift tables, migrations, queries
  logic/                    pure Dart, unit tested
    presence_tracker.dart     arrived / left decisions
    duplicate_rules.dart      unique names, 30 m rule
    activity_parser.dart      reads the on-device log
  screens/                  places, place, add and edit place, activity, settings, setup
test/                       29 unit tests
```

</details>

## ✅ Tests and CI

29 unit tests cover the arrive/leave decisions, the activity log parser and the duplicate-place rules. GitHub Actions runs them on every push.

```
flutter test
```

## 🏃 Run it

You need Flutter and an Android phone or emulator.

```
flutter pub get
dart run build_runner build --force-jit
flutter run
```

For a real-world test, use `flutter run --release` and unplug the phone. Hot reload doesn't install anything on the phone.

Notes from this setup: `permission_handler` is pinned to 12.0.1 (13.x broke the build on this toolchain), and the project is built with Windows Developer Mode on.

## 🗺️ Next steps

- [ ] **Worldwide, location-aware search.** Ask for the user's location on first launch, start the map there, and bias address search to where they are, instead of Pakistan only
- [ ] Accounts and cloud backup, so reinstalling keeps your places
- [ ] Family sharing: family members send you a list that pops up when you reach the shop
- [ ] A GPS accuracy filter (ignore readings worse than about 100 m)
- [ ] Measuring battery use
- [ ] iOS

## 🙏 Credits

Map data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors. Address search by [Nominatim](https://nominatim.org/).

---

<p align="center">
  Made with 💛 by <a href="https://github.com/AnoodShahwar">@AnoodShahwar</a><br>
  <i>If Cuedo saved you from forgetting something, drop a ⭐ on the repo!</i>
</p>
