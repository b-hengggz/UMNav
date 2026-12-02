# umnav

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Journey map

On Android, iOS and web the journey map is a tilted 3D map (MapLibre with the free OpenFreeMap style, no API key). It flies in to the journey, then the route draws itself along the roads with the camera following the bus. Replay runs it again.

With no internet, or on Windows, it falls back to the flat map with the campus tiles bundled in `assets/tiles/`. On web, MapLibre GL JS is served from `web/maplibre/` rather than a CDN.
