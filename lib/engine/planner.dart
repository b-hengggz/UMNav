// UMNav routing engine (Dev A) — pure functions, no widget imports.
// Interface mirrors CONTRACT.md §2: plan(from, to, when, arriveBy).

import '../data/routes.dart';
import '../data/stops.dart';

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

class Journey {
  final List<Leg> legs;
  final int totalMin;
  final String? notice;
  final bool fallback; // true when any leg uses a RapidKL feeder due to break/weekend
  const Journey(this.legs, this.totalMin, {this.notice, this.fallback = false});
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

  // Ordered slice of route stops from board to alight following the loop direction.
  // Loop routes are traversable both directions: pick the shorter way around.
  // Returns null when the route cannot serve the pair.
  static List<String>? _segmentsOnRoute(BusRoute route, String fromId, String toId) {
    final seq = route.stops;
    final i = seq.indexOf(fromId);
    final j = seq.indexOf(toId);
    if (i == -1 || j == -1 || i == j) return null;

    if (route.loop) {
      final n = seq.length - 1; // last element repeats the origin on closed loops
      final fwd = (j - i + n) % n;
      final back = (i - j + n) % n;
      final goForward = fwd <= back;
      final count = goForward ? fwd : back;
      var idx = i;
      final out = <String>[];
      for (var k = 0; k < count; k++) {
        idx = goForward ? (idx + 1) % n : (idx - 1 + n) % n;
        out.add(seq[idx]);
      }
      return out;
    }
    if (j < i) return null; // linear route, wrong direction
    return seq.sublist(i + 1, j + 1);
  }

  // Wait minutes until the next departure at [when], respecting service hours.
  // Buses pause 12:30–14:30: a departure that would land inside the break window
  // is pushed to the first departure after the break ends.
  static int? _waitMinutes(BusRoute route, DateTime when) {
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
      final segs = _segmentsOnRoute(route, fromId, toId);
      if (segs == null) continue;
      final wait = _waitMinutes(route, when);
      if (wait == null) continue;
      final start = when.add(Duration(minutes: wait));
      final ride = segs.length * _rideMin;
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
      final reach = <String, List<String>>{};
      for (final s in r1.stops) {
        if (s != fromId) {
          final segs = _segmentsOnRoute(r1, fromId, s);
          if (segs != null) reach[s] = segs;
        }
      }
      final wait1 = _waitMinutes(r1, when);
      if (wait1 == null) continue;

      for (var b = 0; b < services.length; b++) {
        if (a == b) continue;
        final r2 = services[b];
        for (final mid in reach.keys) {
          final segs2 = _segmentsOnRoute(r2, mid, toId);
          if (segs2 == null) continue;
          final ride1 = reach[mid]!.length * _rideMin;
          final arrival = wait1 + ride1 + _buffer;
          final wait2 =
              _waitMinutes(r2, when.add(Duration(minutes: arrival)));
          if (wait2 == null) continue;
          final ride2 = segs2.length * _rideMin;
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
    if (!stops.containsKey(fromId) ||
        !stops.containsKey(toId) ||
        fromId == toId) {
      return [];
    }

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
        final wSegs = winner.rideMin ~/ _rideMin;
        final lSegs = loser[0].legs[0].rideMin ~/ _rideMin;
        final existing = unique[0].notice;
        unique[0] = Journey(unique[0].legs, unique[0].totalMin,
            notice: (existing != null ? '$existing ' : '') +
                '${winner.route} is the shorter way: $wSegs stops vs $lSegs on ${loser[0].legs[0].route}.',
            fallback: unique[0].fallback);
      }
    }

    return unique.take(5).toList();
  }

  // Arrive-by mode: latest departure such that arrival ≤ byWhen.
  static Journey? latestDeparture(String toId, DateTime byWhen,
      {String? fromId}) {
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
