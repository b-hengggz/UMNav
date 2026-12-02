# Bum (UMNav) — UM campus shuttle trip planner

A Flutter mobile app for Universiti Malaya students. Pick where you are and where you're going, and Bum ranks the journeys (direct, or one transfer via UM Central) with clock times, waits and the total ETA.

UM shuttles run Mon–Fri and pause 12:30–14:30 for lunch and prayers. During the break and at weekends the planner falls back to the RapidKL feeders (T789, T815) and says so in a banner. A time simulator pill lets you show that live at any hour.

No backend and no API keys: stops, routes and rules ship inside the app.

## Download the app

Grab the latest Android APK from [the Releases page](https://github.com/b-hengggz/UMNav/releases/latest):

1. Download `UMNav-<version>.apk` to your phone.
2. Tap the APK and allow "install unknown apps" for your browser/file manager when Android asks.
3. Open the APK to install, then launch **umnav**.

The release build is signed with the debug key, so it installs without any setup. Internet is only needed for the 3D map tiles; the offline campus map works without it.

## Run it

Needs the Flutter SDK (stable, Dart ≥ 3.14).

```
flutter pub get
flutter run            # pick an Android/iOS device or emulator
flutter test           # engine + UI tests
flutter analyze
```

`flutter run -d chrome` and `-d windows` also work for quick checks on a laptop.

## What's in the app

- **Get started → Sign in (mock) → Plan trip / Bus routes / Saved**, with a bottom nav.
- **Plan trip**: FROM/TO search over stops, swap, optional arrive-by time, recent searches, ranked journey cards with a leg-by-leg timeline, and a star to save a trip.
- **Journey map**: on Android, iOS and web, a tilted 3D map (MapLibre with the free OpenFreeMap style) that flies in and draws the route along the roads. Offline, or on Windows, it falls back to a flat map using the campus tiles bundled in `assets/tiles/`.
- **Bus routes**: every shuttle and feeder with its stops, headway and hours.

## Repo layout

```
lib/
  data/        stops, routes, rules, road shapes, bundled tile index (Dev A)
  engine/      planner.dart — routing + ETA engine, pure Dart (Dev A)
  state/       app_state.dart — search inputs, demo clock, results, saved (Dev B)
  ui/          theme, shared widgets, screens, journey card and maps (Dev B)
  main.dart
test/          engine, arrive-by, map and UI flow tests
assets/tiles/  offline OpenStreetMap tiles for campus
tools/         Python scripts that regenerate data (tiles, road shapes, places)
android/ ios/  mobile targets
web/ windows/  extra targets for quick previews (web serves MapLibre from web/maplibre/)
```

Read [`AGENTS.md`](AGENTS.md) before changing code, and [`CONTRACT.md`](CONTRACT.md) for the engine ↔ UI interface.

## Demo checklist (from the hackathon brief)

- KK3 → Pantai Permai: one-transfer journey via UM Central.
- Faculty of Engineering → KK5: direct route, AB vs BA.
- Time pill on Fri 1:00 PM and Sunday: RapidKL fallback with the notice banner.
- One "arrive by 9:00 AM" query: latest departure with clock times.
- Hand-check two ETAs: wait + ride (+ transfer buffer + ride).

## Regenerating data

```
python tools/fetch_campus_tiles.py   # assets/tiles/ + lib/data/bundled_tiles.dart
python tools/fetch_road_shapes.py    # lib/data/road_shapes.dart
python tools/fetch_places.py         # tools/places_candidates.json (raw, needs curation)
```
