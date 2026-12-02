#!/usr/bin/env python3
"""One-time tooling: bake walking directions between every campus place and
its nearest bus stops, so the trip planner can add the walk at each end of a
journey ("ride AB to KK1, then walk 9 min to Padang C") with no internet.

Reads stops from lib/data/stops.dart and places from lib/data/places.dart,
asks the FOSSGIS OSRM foot-routing server (OpenStreetMap footpaths) for the
route in both directions (place -> stop for the first walk, stop -> place for
the last walk) to the CANDIDATES nearest stops within MAX_STRAIGHT_M, and
writes lib/data/walks.dart: minutes, metres, the path and turn-by-turn steps.

Usage:  python tools/fetch_walks.py
Requires: only the Python stdlib (urllib). Takes a few minutes.
"""

import json
import math
import re
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "lib" / "data"
OUT = DATA / "walks.dart"
OSRM = "https://routing.openstreetmap.de/routed-foot"
CANDIDATES = 3
MAX_STRAIGHT_M = 1500
SNAP_MAX_M = 150
SIMPLIFY_M = 3.0
WALK_M_PER_MIN = 80  # ~4.8 km/h, matches places.dart
WORKERS = 4


def parse(src, pat):
    return {m[1]: (float(m[2]), float(m[3])) for m in re.finditer(pat, src)}


def metres(a, b):
    lat1, lng1 = map(math.radians, a)
    lat2, lng2 = map(math.radians, b)
    h = (math.sin((lat2 - lat1) / 2) ** 2
         + math.cos(lat1) * math.cos(lat2) * math.sin((lng2 - lng1) / 2) ** 2)
    return 2 * 6371000 * math.asin(math.sqrt(h))


def simplify(pts, tol):
    if len(pts) < 3:
        return pts

    def off(p, a, b):
        k = math.cos(math.radians(a[0]))
        ax, ay, bx, by = a[1] * k, a[0], b[1] * k, b[0]
        px, py = p[1] * k, p[0]
        dx, dy = bx - ax, by - ay
        if dx == dy == 0:
            return metres(p, a)
        t = max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
        return math.hypot(px - ax - t * dx, py - ay - t * dy) * 111320

    keep = [False] * len(pts)
    keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        i, j = stack.pop()
        best, idx = 0, -1
        for k in range(i + 1, j):
            d = off(pts[k], pts[i], pts[j])
            if d > best:
                best, idx = d, k
        if best > tol:
            keep[idx] = True
            stack += [(i, idx), (idx, j)]
    return [p for p, k in zip(pts, keep) if k]


DIRS = ["north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"]


def step_text(s, dest_name):
    m = s["maneuver"]
    typ, mod = m.get("type", ""), m.get("modifier", "")
    road = s.get("name") or "the path"
    dist = round(s.get("distance", 0) / 10) * 10
    if typ == "depart":
        head = DIRS[round(m.get("bearing_after", 0) / 45) % 8]
        return f"Head {head} on {road}" + (f" for {dist} m" if dist else "")
    if typ == "arrive":
        return f"Arrive at {dest_name}"
    if mod in ("straight", "") or typ in ("new name", "continue") and mod == "straight":
        verb = "Continue"
    elif mod == "uturn":
        verb = "Turn around"
    else:
        verb = ("Turn " if typ != "fork" else "Keep ") + mod.replace("slight ", "slightly ").replace("sharp ", "sharp ")
    return f"{verb} onto {road}" + (f" for {dist} m" if dist else "")


def merge_steps(steps):
    """Drop jogs under 20 m between the first and last step (a footpath
    kink, not a real turn) and repeated lines."""
    out = []
    for i, t in enumerate(steps):
        m = re.search(r" for (\d+) m$", t)
        if 0 < i < len(steps) - 1 and (not m or int(m[1]) < 20) and not t.startswith("Arrive"):
            continue
        if out and t == out[-1]:
            continue
        out.append(t)
    return out


def fetch(a, b):
    url = (f"{OSRM}/route/v1/foot/{a[1]},{a[0]};{b[1]},{b[0]}"
           "?overview=full&geometries=geojson&steps=true")
    req = urllib.request.Request(url, headers={"User-Agent": "umnav-tools/1.0"})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.load(r)
        except Exception:
            time.sleep(2 ** attempt)
    raise RuntimeError("request failed")


def main():
    stops = parse((DATA / "stops.dart").read_text(encoding="utf-8"),
                  r"Stop\('(\w+)',\s*'[^']*',\s*([\d.]+),\s*([\d.]+)")
    psrc = (DATA / "places.dart").read_text(encoding="utf-8")
    pat = re.compile(r"Place\('(\w+)', '((?:[^'\\]|\\.)*)', '(?:[^'\\]|\\.)*', "
                     r"PlaceCategory\.\w+, ([\d.]+), ([\d.]+)")
    places = {m[1]: (m[2].replace("\\'", "'"), (float(m[3]), float(m[4])))
              for m in pat.finditer(psrc)}
    stop_names = {m[1]: m[2] for m in re.finditer(r"Stop\('(\w+)',\s*'([^']*)'",
                                                   (DATA / "stops.dart").read_text())}

    jobs = []
    for pid, (pname, pp) in places.items():
        near = sorted(stops, key=lambda s: metres(pp, stops[s]))
        near = [s for s in near if metres(pp, stops[s]) <= MAX_STRAIGHT_M][:CANDIDATES]
        for sid in near:
            jobs.append((pp, stops[sid], f"{pid}>{sid}", stop_names[sid] + " bus stop"))
            jobs.append((stops[sid], pp, f"{sid}>{pid}", pname))

    def run(job):
        a, b, key, dest = job
        try:
            return job, fetch(a, b), None
        except Exception as e:
            return job, None, str(e)

    walks, problems = {}, []
    # a few requests at a time: polite to the shared server, ~5 minutes total
    with ThreadPoolExecutor(max_workers=WORKERS) as pool:
        for n, (job, res, err) in enumerate(pool.map(run, jobs), 1):
            a, b, key, dest = job
            if err or res.get("code") != "Ok" or not res.get("routes"):
                problems.append(f"{key}: {err or res.get('code')}")
                continue
            snaps = [round(w.get("distance", 0)) for w in res.get("waypoints", [])]
            if any(s > SNAP_MAX_M for s in snaps):
                problems.append(f"{key}: {snaps} m from a path, skipped")
                continue
            rt = res["routes"][0]
            dist = rt["distance"] + sum(snaps)
            line = [(lat, lng) for lng, lat in rt["geometry"]["coordinates"]]
            line = simplify([a] + line + [b], SIMPLIFY_M)
            steps = merge_steps([step_text(s, dest) for s in rt["legs"][0]["steps"]])
            walks[key] = (round(dist), max(1, math.ceil(dist / WALK_M_PER_MIN)), line, steps)
            if n % 50 == 0:
                print(f"{n}/{len(jobs)}", flush=True)
    walks = dict(sorted(walks.items()))

    esc = lambda s: s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$")
    out = [
        "// GENERATED by tools/fetch_walks.py from OpenStreetMap footpaths via the",
        "// FOSSGIS OSRM foot router (© OpenStreetMap contributors, ODbL).",
        "// Do not edit by hand: re-run the script after changing stops or places.",
        "//",
        "// Key 'placeId>stopId' (walk to the bus) or 'stopId>placeId' (walk from",
        "// the bus). Minutes assume 80 m/min.",
        "",
        "class WalkPath {",
        "  final int metres;",
        "  final int minutes;",
        "  final List<double> path; // flat [lat, lng, lat, lng, ...]",
        "  final List<String> steps; // turn-by-turn, first to last",
        "  const WalkPath(this.metres, this.minutes, this.path, this.steps);",
        "}",
        "",
        "// dart format off",
        "const walkPaths = <String, WalkPath>{",
    ]
    for key, (m, mins, line, steps) in walks.items():
        flat = ", ".join(f"{lat:.5f}, {lng:.5f}" for lat, lng in line)
        st = ", ".join(f"'{esc(s)}'" for s in steps)
        out.append(f"  '{key}': WalkPath({m}, {mins}, [{flat}], [{st}]),")
    out += ["};", "// dart format on", ""]
    OUT.write_text("\n".join(out), encoding="utf-8")
    print(f"\nwrote {OUT.relative_to(ROOT)}: {len(walks)} walks")
    for p in problems:
        print("  " + p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
