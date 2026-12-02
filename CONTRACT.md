# CONTRACT.md — engine ↔ UI interface

The boundary between Dev A (data + engine) and Dev B (UI). Any change here needs a yes from both developers and lands in the same PR as the code.

## 1. Data (`lib/data/`)

```dart
// stops.dart
enum StopType { hub, college, faculty, transit, offcampus }
class Stop { String id; String name; double lat; double lng; StopType type; }
const Map<String, Stop> stops;          // keyed by stop id, e.g. 'umCentral', 'kk3'

// routes.dart
class BusRoute {
  String id;            // badge text, e.g. 'AB', 'T789'
  String name;          // 'Route AB (Clockwise)'
  bool loop;
  List<String> stops;   // ordered stop ids, direction of travel
  int headwayMin;
  String firstBus, lastBus;   // 'HH:mm'
  String color;         // '#rrggbb', used for badges and map lines
}
const List<BusRoute> shuttleRoutes;     // UM shuttles, Mon–Fri
const List<BusRoute> feederRoutes;      // RapidKL feeders, daily

class UmRules {
  shuttleDays = [1..5];                 // DateTime.weekday, Mon–Fri
  breakStart = '12:30'; breakEnd = '14:30';
  transferBufferMin = 5;
  rideMinPerSegment = 4;
}
```

Stop IDs are fixed once agreed. Adding a stop is fine; renaming or removing one needs both yeses.

## 2. Engine (`lib/engine/planner.dart`)

```dart
List<Journey> Planner.plan(String fromId, String toId, DateTime when,
    {DateTime? arriveBy});

class Journey {
  List<Leg> legs;
  int totalMin;
  String? notice;      // banner text, e.g. break or weekend fallback
  bool fallback;       // true when a leg uses a RapidKL feeder
}

class Leg {
  String route;        // route or feeder id
  String? boardStop;   // stop id (null only on "last departure" notices)
  String alightStop;
  int waitMin;
  int rideMin;
  DateTime startTime;  // when this leg boards
}
```

- Returns journeys ranked best first, or `[]` when there is none.
- `when` may be simulated (the time pill); the engine never reads the real clock itself.
- Pure: no Flutter imports, no I/O. Same inputs, same outputs.
- Handles service state itself and swaps in feeder legs with a `notice`.

Stable helpers:

```dart
ServiceState Planner.serviceState(DateTime when);   // running | breakWindow | weekend
Journey? Planner.latestDeparture(String toId, DateTime byWhen, {String? fromId});
```

## 3. UI obligations

- Treat `lib/data/` and `lib/engine/` as read-only.
- Render from the shapes above; never recompute ETAs.
- Take route colours from `BusRoute.color`; don't hard-code them.

## 4. Acceptance journeys

`test/engine_test.dart` (Dev A): direct route, one transfer via UM Central, Friday 1 PM break fallback, Sunday fallback, plus the hardening cases.
