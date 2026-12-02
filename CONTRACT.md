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
  List<int>? segmentMin; // minutes between consecutive stops (infoboard ETAs);
                         // set = runs only in the listed direction,
                         // null = rideMinPerSegment per stop, either direction
}
const List<BusRoute> shuttleRoutes;     // UM shuttles, Mon–Fri
const List<BusRoute> feederRoutes;      // RapidKL feeders, daily
const Map<String, String> stopAliases;  // ids sharing one physical stop, e.g. 'kk3' -> 'kk7';
                                        // the planner plans from/to the shared stop

class UmRules {
  shuttleDays = [1..5];                 // DateTime.weekday, Mon–Fri
  breakStart = '12:30'; breakEnd = '14:30';
  transferBufferMin = 5;
  rideMinPerSegment = 4;                // routes without segmentMin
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
  Walk? walkFrom;      // planTrip only: walk from the start place to the first stop
  Walk? walkTo;        // planTrip only: walk from the last stop to the destination
}                      // legs is empty for a walk-only trip (walkTo holds the walk)

// Door to door: each end may be a stop id or a place id (lib/data/places.dart).
// Tries each place's 3 closest stops, adds the walks, ranks by total minutes
// (walks included), and offers a walk-only trip under 1.2 km. With arriveBy,
// returns the single latest-leaving trip, like plan().
List<Journey> Planner.planTrip(String fromId, String toId, DateTime when,
    {DateTime? arriveBy});

class Walk {           // a walk at either end of a trip
  String fromId, toId; // stop or place ids
  int minutes, metres;
  DateTime startTime;
  List<String> steps;  // turn-by-turn, e.g. 'Turn left onto Lingkungan Budi for 120 m'
  List<double> path;   // flat [lat, lng, ...] along the footpaths
  bool estimated;      // true = no baked footpath, straight-line estimate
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
(double, double)? Planner.coords(String id);        // stop or place lat/lng
String Planner.name(String id);                     // stop or place name
ServiceState Planner.serviceState(DateTime when);   // running | breakWindow | weekend
Journey? Planner.latestDeparture(String toId, DateTime byWhen, {String? fromId});
```

## 3. UI obligations

- Treat `lib/data/` and `lib/engine/` as read-only.
- Render from the shapes above; never recompute ETAs.
- Take route colours from `BusRoute.color`; don't hard-code them.

## 4. Acceptance journeys

`test/engine_test.dart` (Dev A): direct route, one transfer via UM Central, Friday 1 PM break fallback, Sunday fallback, plus the hardening cases.
