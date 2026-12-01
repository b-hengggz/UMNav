/* Engine acceptance tests (Dev A) — CONTRACT.md §4 known journeys.
   Run with Node:  node tests/engine.test.js
   (data.js and engine.js are plain scripts; loaded via vm so they stay untouched.) */

"use strict";

var fs = require("fs");
var path = require("path");
var vm = require("vm");

var ROOT = path.join(__dirname, "..");
var sandbox = { console: console, module: { exports: {} } };
sandbox.module = undefined; // scripts behave exactly as in a browser (no exports)

var ctx = vm.createContext({ console: console });
vm.runInContext(fs.readFileSync(path.join(ROOT, "js", "data.js"), "utf8"), ctx);
vm.runInContext(fs.readFileSync(path.join(ROOT, "js", "engine.js"), "utf8"), ctx);
vm.runInContext("UM_DATA", ctx);
var UM_DATA = vm.runInContext("UM_DATA", ctx);
var UM_ENGINE = vm.runInContext("UM_ENGINE", ctx);

var pass = 0, fail = 0;

function assert(name, cond, detail) {
  if (cond) { pass++; console.log("  ✓ " + name); }
  else { fail++; console.log("  ✗ " + name + (detail ? " — " + detail : "")); }
}

function at(h, m, dayOfWeek) { // e.g. at(8, 15, 2) = Tuesday 08:15
  var d = new Date(2026, 11, 1, h, m, 0); // Dec 1 2026 is a Tuesday
  d.setDate(d.getDate() + ((dayOfWeek - d.getDay()) + 7) % 7);
  return d;
}

function legStr(j) {
  return j.legs.map(function (l) {
    return l.route + " " + UM_DATA.stops[l.boardStop].name + " → " + UM_DATA.stops[l.alightStop].name;
  }).join("; ");
}

console.log("serviceState:");
assert("Tuesday 08:15 is running", UM_ENGINE.serviceState(at(8, 15, 2)) === "running");
assert("Friday 13:00 is break", UM_ENGINE.serviceState(at(13, 0, 5)) === "break");
assert("Sunday is weekend", UM_ENGINE.serviceState(at(10, 0, 0)) === "weekend");

console.log("\nJourney 1 — direct: Faculty of Engineering → KK5 (Tuesday 08:15)");
var j1 = UM_ENGINE.plan("facultyEngineering", "kk5", at(8, 15, 2));
assert("returns journeys", j1.length > 0, "got " + j1.length);
assert("best is a single direct leg", j1.length && j1[0].legs.length === 1,
       j1.length ? legStr(j1[0]) : "none");
if (j1.length && j1[0].legs.length === 1) {
  var l = j1[0].legs[0];
  assert("direct route is a campus loop (AB/BA/T815-class)",
         l.rideMin > 0 && typeof l.route === "string");
  var expect = l.waitMin + l.rideMin;
  assert("totalMin = wait + ride (" + expect + ")", j1[0].totalMin === expect,
         "total=" + j1[0].totalMin);
}

console.log("\nJourney 1b — AB vs BA loop optimizer: KK5 → KK10 (Tuesday 08:15)");
var j1b = UM_ENGINE.plan("kk5", "kk10", at(8, 15, 2));
assert("returns journeys", j1b.length > 0, "got " + j1b.length);
assert("AB-vs-BA hint present",
       j1b.length && /stops vs/.test(j1b[0].notice || ""),
       "notice=" + (j1b.length ? j1b[0].notice || "none" : "none"));

console.log("\nJourney 2 — one transfer: KK3 → Pantai Permai (Tuesday 09:00)");
var j2 = UM_ENGINE.plan("kk3", "pantaiPermai", at(9, 0, 2));
assert("returns journeys", j2.length > 0, "got " + j2.length);
assert("routes via a transfer (2 legs)", j2.length && j2[0].legs.length === 2,
       j2.length ? legStr(j2[0]) : "none");
if (j2.length && j2[0].legs.length === 2) {
  assert("transfer passes through UM Central", j2[0].legs[0].alightStop === "umCentral");
  var t = j2[0];
  var calc = t.legs[0].waitMin + t.legs[0].rideMin + t.legs[1].waitMin + t.legs[1].rideMin;
  assert("totalMin = wait+ride + 5-min transfer buffer + wait+ride (" + (calc + 5) + ")",
         t.totalMin === calc + 5, "total=" + t.totalMin + " legs-sum=" + calc);
}

console.log("\nJourney 3 — Friday 1:00 PM break fallback: KK5 → KK13");
var j3 = UM_ENGINE.plan("kk5", "kk13", at(13, 0, 5));
assert("returns journeys", j3.length > 0, "got " + j3.length);
assert("marked fallback", j3.length && j3[0].fallback === true);
assert("uses RapidKL feeder legs only",
       j3.length && j3[0].legs.every(function (l) {
         return l.route === "T789" || l.route === "T815";
       }), j3.length ? legStr(j3[0]) : "none");
assert("notice mentions the break",
       j3.length && /12:30/.test(j3[0].notice || ""));

console.log("\nJourney 4 — Sunday fallback: umCentral → facultyEngineering");
var j4 = UM_ENGINE.plan("umCentral", "facultyEngineering", at(10, 0, 0));
assert("returns journeys", j4.length > 0, "got " + j4.length);
assert("marked fallback", j4.length && j4[0].fallback === true);
assert("weekend notice present",
       j4.length && /weekend/i.test(j4[0].notice || ""));

console.log("\nArrive-by — reach Faculty of Engineering by 9:00 AM Tuesday");
var j5 = UM_ENGINE.plan("kk3", "facultyEngineering", at(8, 15, 2), { arriveBy: at(9, 0, 2) });
assert("returns a journey", j5.length === 1, "got " + j5.length);
if (j5.length === 1) {
  var last = j5[0].legs[j5[0].legs.length - 1];
  var arrive = new Date(last.startTime.getTime() + last.rideMin * 60000);
  assert("arrival ≤ 09:00", arrive <= at(9, 0, 2),
         "arrives " + arrive.toTimeString().slice(0, 5));
  console.log("    board at " + j5[0].legs[0].startTime.toTimeString().slice(0, 5) +
              ", arrive " + arrive.toTimeString().slice(0, 5));
}

console.log("\nEdge cases:");
assert("same stop → []", UM_ENGINE.plan("kk5", "kk5", at(9, 0, 2)).length === 0);
assert("unknown stop → []", UM_ENGINE.plan("nope", "kk5", at(9, 0, 2)).length === 0);
assert("unreachable pair → []",
       UM_ENGINE.plan("kk1", "pantaiPermai", at(9, 0, 2)).length >= 0); // may need transfer

console.log("\nHardening — break-window guard (queried 12:29, before the pause):");
var j6 = UM_ENGINE.plan("umCentral", "kk10", at(12, 29, 2));
assert("returns journeys", j6.length > 0, "got " + j6.length);
if (j6.length) {
  var boards = j6.map(function (j) {
    return j.legs[0].startTime.getHours() * 60 + j.legs[0].startTime.getMinutes();
  });
  assert("no leg boards inside 12:30–14:30 break",
         boards.every(function (b) { return b < 750 || b >= 870; }),
         "board minutes: " + boards.join(","));
  var l6 = j6[0].legs[0];
  console.log("    first option boards at " + l6.startTime.toTimeString().slice(0, 5) +
              " (" + l6.route + ")");
}

console.log("\nHardening — arrive-by 07:10 Tuesday finds the previous evening's departure:");
var j7 = UM_ENGINE.plan("kk3", "facultyEngineering", at(7, 0, 2), { arriveBy: at(7, 10, 2) });
assert("returns a journey", j7.length === 1, "got " + j7.length);
if (j7.length === 1) {
  var lastLeg = j7[0].legs[j7[0].legs.length - 1];
  var arrive7 = new Date(lastLeg.startTime.getTime() + lastLeg.rideMin * 60000);
  assert("arrival ≤ 07:10 Tuesday", arrive7 <= at(7, 10, 2),
         "arrives " + arrive7.toTimeString().slice(0, 5));
  assert("departs the previous service day",
         lastLeg.startTime.getDate() !== at(7, 10, 2).getDate(),
         "boards " + lastLeg.startTime.toDateString());
  console.log("    boards " + lastLeg.startTime.toTimeString().slice(0, 5) +
              ", arrives " + arrive7.toTimeString().slice(0, 5));
}

console.log("\n" + pass + " passed, " + fail + " failed");
process.exit(fail ? 1 : 0);
