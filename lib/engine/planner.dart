// UMNav routing engine (Dev A) — pure functions, no widget imports.
// Interface mirrors CONTRACT.md §2: plan(from, to, when, arriveBy).

import 'dart:math' as math;

import '../data/place_walks.dart';
import '../data/places.dart';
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

  // All services: shuttles during "running", feeders otherwise (fallback mode).
  static List<BusRoute> _activeServices(ServiceState state) =>
      state == ServiceState.running ? shuttleRoutes : feederRoutes;

  /// The stop id the planner uses for [id]: ids that share a physical stop
  /// (stopAliases in routes.dart) map to the shared stop's id.
  static String canonical(String id) => stopAliases[id] ?? id;

  // Minutes for the gap from route.stops[k] to route.stops[k + 1].
  static int _gapMin(BusRoute route, int k) =>
      route.segmentMin?[k] ?? _rideMin;

  // The gaps (indices into route.stops) ridden from board to alight.
  // Timetabled routes (segmentMin set) run only in the listed direction,
  // wrapping round on loops. Other loops can be ridden either way: pick the
  // quicker way round. Returns null when the route cannot serve the pair.
  static List<int>? _gapsOnRoute(BusRoute route, String fromId, String toId) {
    final seq = route.stops;
    final i = seq.indexOf(fromId);
    final j = seq.indexOf(toId);
    if (i == -1 || j == -1 || i == j) return null;

    if (route.loop) {
      final n = seq.length - 1; // last element repeats the origin on closed loops
      if (route.segmentMin != null) {
        // A timetabled run starts and ends at its first stop (UM Central).
        // Riders get off there; they can't stay on into the next run, so a
        // ride never wraps past the end of the loop.
        final end = toId == seq.first ? n : j;
        if (end <= i) return null;
        return [for (var k = i; k < end; k++) k];
      }
      final fwd = [for (var k = 0; k < (j - i + n) % n; k++) (i + k) % n];
      final back = [for (var k = 1; k <= (i - j + n) % n; k++) (i - k + n) % n];
      int mins(List<int> g) => g.fold(0, (a, k) => a + _gapMin(route, k));
      return mins(fwd) <= mins(back) ? fwd : back;
    }
    if (j < i) return null; // linear route, wrong direction
    return [for (var k = i; k < j; k++) k];
  }

  // Ride minutes from board to alight (at least 1), or null.
  static int? _rideOnRoute(BusRoute route, String fromId, String toId) {
    final gaps = _gapsOnRoute(route, fromId, toId);
    if (gaps == null) return null;
    return math.max(1, gaps.fold<int>(0, (a, k) => a + _gapMin(route, k)));
  }

  // Minutes from the route's first stop to [stopId] on a timetabled route,
  // so the wait counts the bus's real arrival there. 0 otherwise.
  static int _offsetMin(BusRoute route, String stopId) {
    final seg = route.segmentMin;
    if (seg == null) return 0;
    final i = route.stops.indexOf(stopId);
    var m = 0;
    for (var k = 0; k < i; k++) {
      m += seg[k];
    }
    return m;
  }

  // Wait at [stopId] for the next bus on [route] passing it after [when].
  static int? _waitAt(BusRoute route, String stopId, DateTime when) =>
      _waitMinutes(
          route, when.subtract(Duration(minutes: _offsetMin(route, stopId))));

  // Wait minutes until the next departure at [when], respecting service hours.
  // Buses pause 12:30–14:30: a departure that would land inside the break window
  // is pushed to the first departure after the break ends.
  static int? _waitMinutes(BusRoute route, DateTime when) {
    final table = timetables[route.id];
    if (table != null) {
      // Published departure times: the first one at or after [when] that is
      // outside the break.
      final now = when.hour * 60 + when.minute + when.second / 60.0;
      for (final d in table) {
        final t = _minutesOfDay(d);
        if (t < now || (t >= _breakStart && t < _breakEnd)) continue;
        return (t - now).ceil();
      }
      return null; // past the last bus
    }
    final headway = route.headwayMin;
    final first = _minutesOfDay(route.firstBus);
    final last = _minutesOfDay(route.lastBus);
    final m = when.hour * 60 + when.minute + when.second / 60.0;

    if (m < first) return (first - m).ceil(); // waits for the first bus
    if (m > last) return null; // past service hours
    final elapsed = m - first;
    final intoCycle = elapsed % headway;
    var wait = (headway - intoCycle);
    if (wait == headway) wait = 0; // departures align exactly at first+headway
    final board = m + wait;
    if (board >= _breakStart && board < _breakEnd) {
      wait = (_breakEnd - m); // resume with the 14:30 departure
      if (m + wait > last) return null; // break runs past last bus
    }
    return wait.ceil();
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

  // Single-leg journeys when one route serves both stops.
  static List<Journey> _directJourneys(
      String fromId, String toId, DateTime when, ServiceState state) {
    final results = <Journey>[];
    for (final route in _activeServices(state)) {
      final ride = _rideOnRoute(route, fromId, toId);
      if (ride == null) continue;
      final wait = _waitAt(route, fromId, when);
      if (wait == null) continue;
      final start = when.add(Duration(minutes: wait));
      results.add(Journey(
        [_makeLeg(route, fromId, toId, wait, ride, start)],
        wait + ride,
        notice: _journeyNotice(state),
        fallback: state != ServiceState.running,
      ));
    }
    return results;
  }

  // One-transfer journeys via any shared stop (UM Central connects almost every line).
  static List<Journey> _transferJourneys(
      String fromId, String toId, DateTime when, ServiceState state) {
    final services = _activeServices(state);
    final results = <Journey>[];
    for (var a = 0; a < services.length; a++) {
      final r1 = services[a];
      // intermediate stops reachable from fromId on r1
      final reach = <String, int>{}; // stop -> ride minutes
      for (final s in r1.stops) {
        if (s != fromId) {
          final ride = _rideOnRoute(r1, fromId, s);
          if (ride != null) reach[s] = ride;
        }
      }
      final wait1 = _waitAt(r1, fromId, when);
      if (wait1 == null) continue;

      for (var b = 0; b < services.length; b++) {
        final r2 = services[b];
        for (final mid in reach.keys) {
          // Staying on the same route only makes sense at the end of a
          // timetabled loop: get off at UM Central, catch the next run.
          if (a == b && (r1.segmentMin == null || mid != r1.stops.first)) {
            continue;
          }
          final ride2 = _rideOnRoute(r2, mid, toId);
          if (ride2 == null) continue;
          final ride1 = reach[mid]!;
          final arrival = wait1 + ride1 + _buffer;
          final wait2 =
              _waitAt(r2, mid, when.add(Duration(minutes: arrival)));
          if (wait2 == null) continue;
          final total = arrival + wait2 + ride2;
          final start1 = when.add(Duration(minutes: wait1));
          final start2 = when.add(Duration(minutes: arrival + wait2));
          results.add(Journey(
            [
              _makeLeg(r1, fromId, mid, wait1, ride1, start1),
              _makeLeg(r2, mid, toId, wait2, ride2, start2),
            ],
            total,
            notice: _journeyNotice(state),
            fallback: state != ServiceState.running,
          ));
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
  static const int _candidateStops = 3;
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
      if (c == _hub || _metres(coords(c)!, coords(_hub)!) > walkOnlyMaxM) {
        return [c];
      }
      return [c, _hub];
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
  /// Includes a walk-only trip when the two ends are close.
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
            : plan(fs, ts, when,
                arriveBy: arriveBy.subtract(Duration(minutes: wtMin)));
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

    if (arriveBy != null) {
      // Like plan(): one answer, the latest you can leave and still make it.
      DateTime leave(Journey j) =>
          j.walkFrom?.startTime ??
          (j.legs.isEmpty ? j.walkTo!.startTime : j.legs.first.startTime);
      out.sort((x, y) => leave(y).compareTo(leave(x)));
      return out.take(1).toList();
    }
    out.sort((x, y) => x.totalMin.compareTo(y.totalMin));
    final seen = <String>{};
    return out
        .where((j) => seen.add([
              j.walkFrom?.toId,
              ...j.legs.map((l) => '${l.route}>${l.boardStop}>${l.alightStop}'),
              j.walkTo?.fromId,
            ].join('|')))
        .take(5)
        .toList();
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

    Journey? best;
    DateTime? bestArrive;
    // Search back from byWhen in 1-minute steps. Cover a full day plus buffer so
    // early-morning targets can find departures from the previous service evening.
    for (var m = 0; m < 24 * 60 + 180; m++) {
      final when = byWhen.subtract(Duration(minutes: m));
      final state = serviceState(when);
      final cands = [
        ..._directJourneys(fromId, toId, when, state),
        ..._transferJourneys(fromId, toId, when, state),
      ];
      for (final j in cands) {
        final lastLeg = j.legs.last;
        final arrive = lastLeg.startTime.add(Duration(minutes: lastLeg.rideMin));
        if (!arrive.isAfter(byWhen) &&
            (best == null || arrive.isAfter(bestArrive!))) {
          best = j;
          bestArrive = arrive;
        }
      }
      if (best != null && m > 0) break; // earliest (latest-departing) match found
    }
    return best;
  }
}
