/* UMNav routing engine (Dev A) — pure functions, no DOM/localStorage/fetch.
   Interface per CONTRACT.md §2. */

var UM_ENGINE = (function () {
  "use strict";

  var RIDE_MIN = 4;   // baseline minutes per segment (rules.rideMinPerSegment)
  var BUFFER = 5;     // transfer buffer (rules.transferBufferMin)
  var BREAK_START = 12 * 60 + 30; // 12:30
  var BREAK_END = 14 * 60 + 30;   // 14:30

  function rules() { return UM_DATA.rules; }
  function stopName(id) {
    var s = UM_DATA.stops[id];
    return s ? s.name : id;
  }

  function minutesOfDay(hhmm) {
    var p = hhmm.split(":");
    return parseInt(p[0], 10) * 60 + parseInt(p[1], 10);
  }

  // ---------- Service state ----------

  function serviceState(when) {
    var day = when.getDay();
    if (rules().shuttleDays.indexOf(day) === -1) return "weekend";
    var m = when.getHours() * 60 + when.getMinutes();
    if (m >= BREAK_START && m < BREAK_END) return "break";
    return "running";
  }

  // ---------- Route traversal ----------

  // All services: shuttles during "running", feeders otherwise (fallback mode).
  function activeServices(when, state) {
    return state === "running" ? UM_DATA.routes : UM_DATA.feeders;
  }

  // Ordered slice of route stops from board to alight following the loop direction.
  // Loop routes are traversable both directions: pick the shorter way around.
  function segmentsOnRoute(route, fromId, toId) {
    var seq = route.stops;
    var i = seq.indexOf(fromId);
    var j = seq.indexOf(toId);
    if (i === -1 || j === -1 || i === j) return null;

    if (route.loop) {
      var n = seq.length - 1; // last element repeats the origin on closed loops
      var fwd = (j - i + n) % n;
      var back = (i - j + n) % n;
      var goForward = fwd <= back;
      var count = goForward ? fwd : back;
      var idx = i;
      var out = [];
      for (var k = 0; k < count; k++) {
        idx = goForward ? (idx + 1) % n : (idx - 1 + n) % n;
        out.push(seq[idx]);
      }
      return out;
    }
    if (j < i) return null; // linear route, wrong direction
    return seq.slice(i + 1, j + 1);
  }

  // Wait minutes until the next departure at `when`, respecting service hours.
  // Buses pause 12:30–14:30: a departure that would land inside the break window
  // is pushed to the first departure after the break ends.
  function waitMinutes(route, when) {
    var headway = route.headwayMin;
    var first = minutesOfDay(route.firstBus);
    var last = minutesOfDay(route.lastBus);
    var m = when.getHours() * 60 + when.getMinutes() + when.getSeconds() / 60;

    if (m < first) return first - m;             // waits for the first bus
    if (m > last) return null;                   // past service hours
    var elapsed = m - first;
    var intoCycle = elapsed % headway;
    var wait = headway - intoCycle;
    if (wait === headway) wait = 0;              // departures align exactly at first+headway
    var board = m + wait;
    if (board >= BREAK_START && board < BREAK_END) {
      wait = BREAK_END - m;                      // resume with the 14:30 departure
      if (m + wait > last) return null;          // break runs past last bus
    }
    return wait;
  }

  // ---------- Journey construction ----------

  function makeLeg(route, boardStop, alightStop, waitMin, rideMin, startTime) {
    return {
      route: route.id,
      boardStop: boardStop,
      alightStop: alightStop,
      waitMin: Math.round(waitMin),
      rideMin: rideMin,
      startTime: startTime,
    };
  }

  function journeyNotice(state) {
    if (state === "break") {
      return "UM shuttles pause 12:30–14:30 for lunch & prayers — showing RapidKL feeder options.";
    }
    if (state === "weekend") {
      return "UM shuttles do not run on weekends — showing RapidKL feeder options.";
    }
    return null;
  }

  // Single-leg journey when one route serves both stops.
  function directJourneys(fromId, toId, when, state) {
    var services = activeServices(when, state);
    var results = [];
    for (var i = 0; i < services.length; i++) {
      var route = services[i];
      var segs = segmentsOnRoute(route, fromId, toId);
      if (!segs) continue;
      var wait = waitMinutes(route, when);
      if (wait === null) continue;
      var start = new Date(when.getTime() + Math.round(wait) * 60000);
      results.push({
        legs: [makeLeg(route, fromId, toId, wait, segs.length * RIDE_MIN, start)],
        totalMin: Math.round(wait) + segs.length * RIDE_MIN,
        notice: journeyNotice(state) || undefined,
        fallback: state !== "running" ? true : undefined,
      });
    }
    return results;
  }

  // One-transfer journeys via any shared stop (UM Central connects almost every line).
  function transferJourneys(fromId, toId, when, state) {
    var services = activeServices(when, state);
    var results = [];
    for (var a = 0; a < services.length; a++) {
      var r1 = services[a];
      // intermediate stops reachable from fromId on r1
      var reach = {};
      for (var t = 0; t < r1.stops.length; t++) {
        if (r1.stops[t] !== fromId && segmentsOnRoute(r1, fromId, r1.stops[t])) {
          reach[r1.stops[t]] = segmentsOnRoute(r1, fromId, r1.stops[t]);
        }
      }
      var wait1 = waitMinutes(r1, when);
      if (wait1 === null) continue;

      for (var b = 0; b < services.length; b++) {
        if (a === b) continue;
        var r2 = services[b];
        for (var mid in reach) {
          if (!segmentsOnRoute(r2, mid, toId)) continue;
          var ride1 = reach[mid].length * RIDE_MIN;
          var arrival = Math.round(wait1) + ride1 + BUFFER;
          var wait2 = waitMinutes(r2, new Date(when.getTime() + arrival * 60000));
          if (wait2 === null) continue;
          var ride2 = segmentsOnRoute(r2, mid, toId).length * RIDE_MIN;
          var total = arrival + Math.round(wait2) + ride2;
          var start1 = new Date(when.getTime() + Math.round(wait1) * 60000);
          var start2 = new Date(when.getTime() + (arrival + Math.round(wait2)) * 60000);
          results.push({
            legs: [
              makeLeg(r1, fromId, mid, wait1, ride1, start1),
              makeLeg(r2, mid, toId, wait2, ride2, start2),
            ],
            totalMin: total,
            notice: journeyNotice(state) || undefined,
            fallback: state !== "running" ? true : undefined,
          });
        }
      }
    }
    return results;
  }

  // ---------- Public API ----------

  function plan(fromId, toId, when, opts) {
    opts = opts || {};
    if (!UM_DATA.stops[fromId] || !UM_DATA.stops[toId] || fromId === toId) return [];

    var state = serviceState(when);

    if (opts.arriveBy) {
      var j = latestDeparture(toId, opts.arriveBy, fromId);
      return j ? [j] : [];
    }

    var all = directJourneys(fromId, toId, when, state)
      .concat(transferJourneys(fromId, toId, when, state));
    all.sort(function (x, y) { return x.totalMin - y.totalMin; });

    // Deduplicate identical leg sequences (different service ids may both serve a pair).
    var seen = {};
    var unique = all.filter(function (j) {
      var key = j.legs.map(function (l) {
        return l.route + ">" + l.boardStop + ">" + l.alightStop;
      }).join("|");
      if (seen[key]) return false;
      seen[key] = true;
      return true;
    });

    // AB-vs-BA hint: annotate the winning loop journey when both directions were direct.
    if (unique.length >= 2 && unique[0].legs.length === 1 &&
        (unique[0].legs[0].route === "AB" || unique[0].legs[0].route === "BA")) {
      var winner = unique[0].legs[0];
      var loser = unique.filter(function (j) {
        return j.legs.length === 1 && j.legs[0].route !== winner.route &&
               (j.legs[0].route === "AB" || j.legs[0].route === "BA");
      })[0];
      if (loser) {
        var wSegs = winner.rideMin / RIDE_MIN;
        var lSegs = loser.legs[0].rideMin / RIDE_MIN;
        unique[0].notice = (unique[0].notice ? unique[0].notice + " " : "") +
          winner.route + " is the shorter way: " + wSegs + " stops vs " + lSegs + " on " + loser.legs[0].route + ".";
      }
    }

    return unique.slice(0, 5);
  }

  // Arrive-by mode: latest departure such that arrival ≤ byWhen.
  function latestDeparture(toId, byWhen, fromId) {
    var by = byWhen instanceof Date ? byWhen : new Date(byWhen);
    if (!fromId) {
      // Without a start stop, report the last departure of the day toward toId.
      var st = serviceState(by);
      var services = activeServices(by, st);
      for (var i = 0; i < services.length; i++) {
        if (services[i].stops.indexOf(toId) !== -1) {
          return {
            legs: [makeLeg(services[i], null, toId, 0, 0, new Date(by))],
            totalMin: 0,
            notice: "Last departure toward " + stopName(toId) + " is within service hours shown on the route card.",
          };
        }
      }
      return null;
    }

    var best = null;
    // Search back from byWhen in 1-minute steps. Cover a full day plus buffer so
    // early-morning targets can find departures from the previous service evening.
    for (var m = 0; m < 24 * 60 + 180; m++) {
      var when = new Date(by.getTime() - m * 60000);
      var state = serviceState(when);
      var cands = directJourneys(fromId, toId, when, state)
        .concat(transferJourneys(fromId, toId, when, state));
      for (var c = 0; c < cands.length; c++) {
        var j = cands[c];
        var lastLeg = j.legs[j.legs.length - 1];
        var arrive = lastLeg.startTime.getTime() + lastLeg.rideMin * 60000;
        if (arrive <= by.getTime() && (!best || arrive > best._arrive)) {
          best = j;
          best._arrive = arrive;
        }
      }
      if (best && m > 0) break; // earliest (latest-departing) match found
    }
    if (best) delete best._arrive;
    return best;
  }

  return {
    plan: plan,
    serviceState: serviceState,
    latestDeparture: latestDeparture,
  };
})();

/* Node test hook (no-op in browser where module is undefined). */
if (typeof module !== "undefined" && module.exports) {
  module.exports = { UM_DATA: UM_DATA, UM_ENGINE: UM_ENGINE };
}
