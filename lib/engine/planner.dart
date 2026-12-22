// UMNav routing engine (Dev A) — pure functions, no widget imports.
// Interface mirrors CONTRACT.md §2: plan(from, to, when, arriveBy).

import 'dart:math' as math;

import '../data/place_walks.dart';
import '../data/places.dart';
import '../data/rapidkl_times.dart';
import '../data/routes.dart';
import '../data/stops.dart';
import '../data/walks.dart';

enum ServiceState { running, breakWindow, weekend }

class Leg {
  final String route; // route or feeder id
  final String? boardStop; // stop id (null only for "last departure" notice journeys)
  final String alightStop; // stop id
  final int waitMin;
  final int rideMin;
  final DateTime startTime;
  const Leg(this.route, this.boardStop, this.alightStop, this.waitMin,
      this.rideMin, this.startTime);
}

// A walk at either end of a trip (CONTRACT.md §2). fromId/toId are stop or
// place ids. path is flat [lat, lng, ...]; steps are turn-by-turn lines.
class Walk {
  final String fromId;
  final String toId;
  final int minutes;
  final int metres;
  final DateTime startTime;
  final List<String> steps;
  final List<double> path;
  final bool estimated; // true when no footpath route was baked (straight line)
  const Walk(this.fromId, this.toId, this.minutes, this.metres, this.startTime,
      this.steps, this.path, {this.estimated = false});
}

class Journey {
  final List<Leg> legs; // empty for a walk-only trip (walkTo holds the walk)
  final int totalMin; // door to door, walks included
  final String? notice;
  final bool fallback; // true when any leg uses a RapidKL feeder due to break/weekend
  final Walk? walkFrom; // walk from the start place to the first stop
  final Walk? walkTo; // walk from the last stop to the destination place
  const Journey(this.legs, this.totalMin,
      {this.notice, this.fallback = false, this.walkFrom, this.walkTo});
}

class Planner {
  static const int _rideMin = UmRules.rideMinPerSegment;
  static const int _buffer = UmRules.transferBufferMin;
  static const int _breakStart = 12 * 60 + 30; // 12:30
  static const int _breakEnd = 14 * 60 + 30; // 14:30

  static String stopName(String id) => stops[id]?.name ?? id;

  static int _minutesOfDay(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  // ---------- Service state ----------

  static ServiceState serviceState(DateTime when) {
    if (!UmRules.shuttleDays.contains(when.weekday)) return ServiceState.weekend;
    final m = when.hour * 60 + when.minute;
    if (m >= _breakStart && m < _breakEnd) return ServiceState.breakWindow;
    return ServiceState.running;
  }

  // ---------- Route traversal ----------

  // Shuttles plus the feeders with published times while the shuttles run;
  // every feeder during the break and at weekends (fallback mode).
  static List<BusRoute> _activeServices(ServiceState state) =>
      state == ServiceState.running ? _weekdayServices : feederRoutes;

  static final List<BusRoute> _weekdayServices = [
    ...shuttleRoutes,
    for (final r in feederRoutes)
      if (publishedRuns.containsKey(r.id)) r,
  ];

  /// The stop id the planner uses for [id]: ids that share a physical stop
  /// (stopAliases in routes.dart) map to the shared stop's id.
  static String canonical(String id) => stopAliases[id] ?? id;

  // Every run of a timetabled route on a weekday or at the weekend: the
  // minute of the day it calls at each of route.stops, null where that run
  // does not call. Null for a route that only has a headway.
  static List<List<int?>>? _runs(BusRoute route, DateTime when) {
    final weekend = when.weekday > DateTime.friday;
    return _runCache.putIfAbsent((route.id, weekend), () {
      final published = publishedRuns[route.id];
      if (published != null) {
        return weekend ? published.weekend : published.weekday;
      }
      final table = timetables[route.id];
      return table == null ? null : _shuttleRuns(route, table);
    });
  }

  static final _runCache = <(String, bool), List<List<int?>>?>{};

  static List<List<int?>> _shuttleRuns(BusRoute route, List<String> table) {
    final offsets = [0]; // minutes from the first stop
    for (final gap in route.segmentMin!) {
      offsets.add(offsets.last + gap);
    }
    final early = route.stops.indexOf(earlyTripStart[route.id] ?? '');
    final runs = <List<int?>>[];
    for (var n = 0; n < table.length; n++) {
      final leaves = _minutesOfDay(table[n]);
      // Buses pause 12:30–14:30: no run starts inside the break.
      if (leaves >= _breakStart && leaves < _breakEnd) continue;
      final from = early != -1 && n < earlyTrips ? early : 0;
      runs.add([
        for (var k = 0; k < offsets.length; k++)
          k < from ? null : leaves + offsets[k] - offsets[from],
      ]);
    }
    return runs;
  }

  // The next ride from board to alight at [when] as (wait, ride) minutes, or
  // null when the route cannot serve the pair or has stopped for the day.
  // Timetabled buses run only in the listed direction, and riders get off at
  // the last stop: a ride never wraps into the next run.
  static (int, int)? _nextRide(
      BusRoute route, String fromId, String toId, DateTime when) {
    if (!route.stops.contains(fromId) || !route.stops.contains(toId)) {
      return null;
    }
    final now = when.hour * 60 + when.minute + when.second / 60.0;
    final runs = _runs(route, when);
    if (runs == null) {
      final ride = _headwayRide(route, fromId, toId);
      final wait = _headwayWait(route, now);
      return ride == null || wait == null ? null : (wait, ride);
    }
    int? board, alight;
    for (final run in runs) {
      // A bus can pass a stop twice in one run, so take the last boarding
      // before each arrival: the shortest ride.
      int? on;
      for (var k = 0; k < run.length; k++) {
        final at = run[k];
        if (at == null) continue;
        if (route.stops[k] == toId && on != null) {
          if (alight == null || at < alight || at == alight && on > board!) {
            board = on;
            alight = at;
          }
          break;
        }
        if (route.stops[k] == fromId && at >= now) on = at;
      }
    }
    if (board == null) return null;
    return ((board - now).ceil(), math.max(1, alight! - board));
  }

  // Ride minutes on a route with only a headway: loops can be ridden either
  // way, so take the quicker way round.
  static int? _headwayRide(BusRoute route, String fromId, String toId) {
    final i = route.stops.indexOf(fromId), j = route.stops.indexOf(toId);
    if (i == j) return null;
    if (!route.loop) return j < i ? null : (j - i) * _rideMin;
    final n = route.stops.length - 1; // last element repeats the origin
    return math.min((j - i + n) % n, (i - j + n) % n) * _rideMin;
  }

  // Wait on a route with only a headway. These are RapidKL feeders, which do
  // not stop for the UM lunch break.
  static int? _headwayWait(BusRoute route, double now) {
    final first = _minutesOfDay(route.firstBus);
    if (now < first) return (first - now).ceil(); // waits for the first bus
    if (now > _minutesOfDay(route.lastBus)) return null;
    final intoCycle = (now - first) % route.headwayMin;
    return intoCycle == 0 ? 0 : (route.headwayMin - intoCycle).ceil();
  }

  // ---------- Journey construction ----------

  static Leg _makeLeg(
          BusRoute route, String? board, String alight, num waitMin, int rideMin, DateTime start) =>
      Leg(route.id, board, alight, waitMin.round(), rideMin, start);

  static String? _journeyNotice(ServiceState state) {
    if (state == ServiceState.breakWindow) {
      return 'UM shuttles pause 12:30–14:30 for lunch & prayers — showing RapidKL feeder options.';
    }
    if (state == ServiceState.weekend) {
      return 'UM shuttles do not run on weekends — showing RapidKL feeder options.';
    }
    return null;
  }

  static bool _usesFeeder(List<Leg> legs) =>
      legs.any((l) => feederRoutes.any((r) => r.id == l.route));

  // Single-leg journeys when one route serves both stops.
  static List<Journey> _directJourneys(
      String fromId, String toId, DateTime when, ServiceState state) {
    final results = <Journey>[];
    for (final route in _activeServices(state)) {
      final next = _nextRide(route, fromId, toId, when);
      if (next == null) continue;
      final (wait, ride) = next;
      final legs = [
        _makeLeg(route, fromId, toId, wait, ride,
            when.add(Duration(minutes: wait)))
      ];
      results.add(Journey(legs, wait + ride,
          notice: _journeyNotice(state), fallback: _usesFeeder(legs)));
    }
    return results;
  }

  // One-transfer journeys via any shared stop (UM Central connects almost every line).
  static List<Journey> _transferJourneys(
      String fromId, String toId, DateTime when, ServiceState state) {
    final services = _activeServices(state);
    final results = <Journey>[];
    for (final r1 in services) {
      if (!r1.stops.contains(fromId)) continue;
      for (final mid in r1.stops.toSet()) {
        if (mid == fromId) continue;
        final onward = [
          for (final r2 in services)
            // Staying on the same route only makes sense at the end of a
            // timetabled loop: get off at its last stop, catch the next run.
            if ((r1 != r2 || r1.segmentMin != null && mid == r1.stops.first) &&
                r2.stops.contains(mid) &&
                r2.stops.contains(toId))
              r2
        ];
        if (onward.isEmpty) continue;
        final first = _nextRide(r1, fromId, mid, when);
        if (first == null) continue;
        final (wait1, ride1) = first;
        final arrival = wait1 + ride1 + _buffer;
        for (final r2 in onward) {
          final second = _nextRide(
              r2, mid, toId, when.add(Duration(minutes: arrival)));
          if (second == null) continue;
          final (wait2, ride2) = second;
          final legs = [
            _makeLeg(r1, fromId, mid, wait1, ride1,
                when.add(Duration(minutes: wait1))),
            _makeLeg(r2, mid, toId, wait2, ride2,
                when.add(Duration(minutes: arrival + wait2))),
          ];
          results.add(Journey(legs, arrival + wait2 + ride2,
              notice: _journeyNotice(state), fallback: _usesFeeder(legs)));
        }
      }
    }
    return results;
  }

  // ---------- Public API ----------

  static List<Journey> plan(String fromId, String toId, DateTime when,
      {DateTime? arriveBy}) {
    if (!stops.containsKey(fromId) || !stops.containsKey(toId)) return [];
    fromId = canonical(fromId);
    toId = canonical(toId);
    if (fromId == toId) return [];

    if (arriveBy != null) {
      final j = latestDeparture(toId, arriveBy, fromId: fromId);
      return j == null ? [] : [j];
    }

    final state = serviceState(when);
    final all = [
      ..._directJourneys(fromId, toId, when, state),
      ..._transferJourneys(fromId, toId, when, state),
    ];
    all.sort((x, y) => x.totalMin.compareTo(y.totalMin));

    // Deduplicate identical leg sequences (different service ids may both serve a pair).
    final seen = <String>{};
    var unique = all.where((j) {
      final key = j.legs
          .map((l) => '${l.route}>${l.boardStop}>${l.alightStop}')
          .join('|');
      return seen.add(key);
    }).toList();

    // AB-vs-BA hint: annotate the winning loop journey when both directions were direct.
    if (unique.length >= 2 &&
        unique[0].legs.length == 1 &&
        (unique[0].legs[0].route == 'AB' || unique[0].legs[0].route == 'BA')) {
      final winner = unique[0].legs[0];
      final loser = unique.where((j) =>
          j.legs.length == 1 &&
          j.legs[0].route != winner.route &&
          (j.legs[0].route == 'AB' || j.legs[0].route == 'BA')).toList();
      if (loser.isNotEmpty) {
        final existing = unique[0].notice;
        unique[0] = Journey(unique[0].legs, unique[0].totalMin,
            notice: (existing != null ? '$existing ' : '') +
                '${winner.route} is the quicker way: ${unique[0].totalMin} min vs ${loser[0].totalMin} min on ${loser[0].legs[0].route}.',
            fallback: unique[0].fallback);
      }
    }

    return unique.take(5).toList();
  }

  // ---------- Place-to-place trips (CONTRACT.md §2, planTrip) ----------

  static const int walkOnlyMaxM = 1200; // offer a walk-only trip below this
  static const int _candidateStops = 5;
  static const String _hub = 'umCentral';

  /// Lat/lng of a stop or place id, or null.
  static (double, double)? coords(String id) {
    final s = stops[id];
    if (s != null) return (s.lat, s.lng);
    final p = places[id];
    if (p != null) return (p.lat, p.lng);
    return null;
  }

  /// Display name of a stop or place id.
  static String name(String id) => stops[id]?.name ?? places[id]?.name ?? id;

  static double _metres((double, double) a, (double, double) b) {
    const r = 6371000.0;
    final p1 = a.$1 * math.pi / 180, p2 = b.$1 * math.pi / 180;
    final dp = p2 - p1, dl = (b.$2 - a.$2) * math.pi / 180;
    final h = math.sin(dp / 2) * math.sin(dp / 2) +
        math.cos(p1) * math.cos(p2) * math.sin(dl / 2) * math.sin(dl / 2);
    return 2 * r * math.asin(math.sqrt(h));
  }

  // A walk between two ids starting at [start]: the baked footpath route when
  // there is one, else a straight-line estimate (x1.3 path factor, 80 m/min).
  static Walk _walk(String fromId, String toId, DateTime start) {
    final baked = walkPaths['$fromId>$toId'];
    if (baked != null) {
      return Walk(fromId, toId, baked.minutes, baked.metres, start,
          baked.steps, baked.path);
    }
    // Walk-only trips between two places: baked one way, walked either way.
    final fwd = placeWalkPaths['$fromId>$toId'];
    final pw = fwd ?? placeWalkPaths['$toId>$fromId'];
    if (pw != null) {
      final (metres, flat) = pw;
      final path = fwd != null
          ? flat
          : [
              for (var i = flat.length - 2; i >= 0; i -= 2) ...[
                flat[i],
                flat[i + 1],
              ],
            ];
      return Walk(fromId, toId, math.max(1, (metres / 80).ceil()), metres,
          start, ['Walk about $metres m to ${name(toId)}'], path);
    }
    final a = coords(fromId)!, b = coords(toId)!;
    final m = (_metres(a, b) * 1.3).round();
    return Walk(fromId, toId, math.max(1, (m / 80).ceil()), m, start,
        ['Walk about $m m to ${name(toId)}'], [a.$1, a.$2, b.$1, b.$2],
        estimated: true);
  }

  static final Set<String> _served = {
    for (final r in [...shuttleRoutes, ...feederRoutes]) ...r.stops
  };

  // Stops to try for an end of the trip: the stop itself, or the place's
  // closest stops that a bus serves (baked walks first, then straight-line
  // nearest).
  static List<String> _endStops(String id, {required bool start}) {
    if (stops.containsKey(id)) {
      // Every UM run starts and ends at UM Central, so walking there can beat
      // waiting for the bus to come round (e.g. KK1 to KK10 in the evening).
      final c = canonical(id);
      return [
        c,
        if (c != _hub && _metres(coords(c)!, coords(_hub)!) <= walkOnlyMaxM)
          _hub,
        ...?nearbyStops[c],
      ];
    }
    final p = coords(id)!;
    final baked = <String>[
      for (final s in _served)
        if (walkPaths.containsKey(start ? '$id>$s' : '$s>$id')) s
    ];
    if (baked.isNotEmpty) {
      baked.sort((x, y) => walkPaths[start ? '$id>$x' : '$x>$id']!
          .minutes
          .compareTo(walkPaths[start ? '$id>$y' : '$y>$id']!.minutes));
      return baked.take(_candidateStops).toList();
    }
    final all = _served.toList()
      ..sort((x, y) => _metres(p, coords(x)!).compareTo(_metres(p, coords(y)!)));
    return all.take(_candidateStops).toList();
  }

  /// Door-to-door trips where each end is a stop id or a place id. Tries the
  /// closest stops to each place, adds the walks, and ranks by total minutes.
  /// Includes a walk-only trip when the two ends are close. Lists one trip per
  /// first bus: the quickest, or with [arriveBy] the latest that is on time.
  static List<Journey> planTrip(String fromId, String toId, DateTime when,
      {DateTime? arriveBy}) {
    if (coords(fromId) == null || coords(toId) == null || fromId == toId) {
      return [];
    }
    final out = <Journey>[];

    final straight = _metres(coords(fromId)!, coords(toId)!);
    if (straight <= walkOnlyMaxM) {
      final w0 = _walk(fromId, toId, when);
      final start = arriveBy == null
          ? when
          : arriveBy.subtract(Duration(minutes: w0.minutes));
      final w = _walk(fromId, toId, start);
      out.add(Journey(const [], w.minutes, walkTo: w));
    }

    for (final fs in _endStops(fromId, start: true)) {
      for (final ts in _endStops(toId, start: false)) {
        if (fs == ts) continue;
        final wf = fs == canonical(fromId) ? null : _walk(fromId, fs, when);
        final wfMin = wf?.minutes ?? 0;
        final wtProbe = ts == canonical(toId) ? null : _walk(ts, toId, when);
        final wtMin = wtProbe?.minutes ?? 0;
        final List<Journey> bus = arriveBy == null
            ? plan(fs, ts, when.add(Duration(minutes: wfMin)))
            : _latestPerBus(
                fs, ts, arriveBy.subtract(Duration(minutes: wtMin)));
        for (final j in bus) {
          if (j.legs.isEmpty || j.legs.first.boardStop == null) continue;
          final first = j.legs.first, last = j.legs.last;
          final arrive = last.startTime.add(Duration(minutes: last.rideMin));
          final walkStart = arriveBy == null
              ? when
              : first.startTime.subtract(Duration(minutes: wfMin));
          final total = arriveBy == null
              ? wfMin + j.totalMin + wtMin
              : arrive.difference(walkStart).inMinutes + wtMin;
          out.add(Journey(j.legs, total,
              notice: j.notice,
              fallback: j.fallback,
              walkFrom: wf == null ? null : _walk(fromId, fs, walkStart),
              walkTo: wtProbe == null ? null : _walk(ts, toId, arrive)));
        }
      }
    }

    if (arriveBy == null) {
      out.sort((x, y) => x.totalMin.compareTo(y.totalMin));
      return _onePerBus(out);
    }
    // Latest leaving first; between equals, the one that gets there sooner.
    out.sort((x, y) {
      final byLeave = _leaves(y).compareTo(_leaves(x));
      return byLeave != 0 ? byLeave : x.totalMin.compareTo(y.totalMin);
    });
    if (out.isEmpty) return out;
    final cutoff =
        _leaves(out.first).subtract(const Duration(minutes: _arriveBySpanMin));
    return _onePerBus(
        out.where((j) => !_leaves(j).isBefore(cutoff)).toList());
  }

  // When the rider sets off.
  static DateTime _leaves(Journey j) =>
      j.walkFrom?.startTime ??
      (j.legs.isEmpty ? j.walkTo!.startTime : j.legs.first.startTime);

  // The first (best) trip for each bus the rider would board, so the list
  // compares buses instead of repeating one from different stops or with
  // different transfers. A walk-only trip counts as its own kind.
  static List<Journey> _onePerBus(List<Journey> ranked) {
    final seen = <String?>{};
    return ranked
        .where((j) => seen.add(j.legs.firstOrNull?.route))
        .take(5)
        .toList();
  }

  // Arrive-by options leaving this much earlier than the latest are dropped.
  static const int _arriveBySpanMin = 60;

  // For each first bus, the latest trip that arrives by [byWhen], latest
  // first. Covers a full day plus a buffer so early-morning targets can find
  // departures from the previous service evening, then stops
  // [_arriveBySpanMin] before the latest trip found.
  static List<Journey> _latestPerBus(
      String fromId, String toId, DateTime byWhen) {
    final found = <String, Journey>{};
    var last = 24 * 60 + 180;
    for (var m = 0; m < last; m++) {
      final when = byWhen.subtract(Duration(minutes: m));
      final state = serviceState(when);
      final cands = [
        ..._directJourneys(fromId, toId, when, state),
        ..._transferJourneys(fromId, toId, when, state),
      ]..sort((x, y) => x.totalMin.compareTo(y.totalMin));
      for (final j in cands) {
        if (j.totalMin > m) break; // too late, as are the rest
        if (found.isEmpty) last = math.min(last, m + _arriveBySpanMin + 1);
        found.putIfAbsent(j.legs.first.route, () => j);
      }
    }
    return found.values.toList();
  }

  // Arrive-by mode: latest departure such that arrival ≤ byWhen.
  static Journey? latestDeparture(String toId, DateTime byWhen,
      {String? fromId}) {
    toId = canonical(toId);
    if (fromId != null) fromId = canonical(fromId);
    if (fromId == null) {
      // Without a start stop, report the last departure of the day toward toId.
      final st = serviceState(byWhen);
      for (final service in _activeServices(st)) {
        if (service.stops.contains(toId)) {
          return Journey(
            [Leg(service.id, null, toId, 0, 0, byWhen)],
            0,
            notice:
                'Last departure toward ${stopName(toId)} is within service hours shown on the route card.',
          );
        }
      }
      return null;
    }

    return _latestPerBus(fromId, toId, byWhen).firstOrNull;
  }
}
