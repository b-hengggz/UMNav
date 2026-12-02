#!/usr/bin/env python3
"""One-time tooling: fetch road geometry between consecutive stops on every
route in the Flutter app and save it as Dart data, so the journey map draws
lines that follow the roads instead of straight stop-to-stop lines.

Reads stops and routes from umnav/lib/data/stops.dart and routes.dart, asks
the public OSRM demo server (driving profile) for each consecutive stop pair,
sanity-checks the result, and writes umnav/lib/data/road_shapes.dart.

The app never calls OSRM itself: the shapes are baked in, so the map works
offline. A pair that is missing or rejected here is drawn as a straight line.

Sanity checks (stop coordinates are approximate):
  * a stop that OSRM had to snap more than SNAP_MAX_M metres to reach a road
    is reported, and its pair is skipped;
  * a road path more than DETOUR_MAX times (and DETOUR_SLACK_M metres
    longer than) the straight-line distance is reported and skipped (usually a one-way system or a wrong-side snap).
Review the printed report before committing the generated file.

Usage:  python tools/fetch_road_shapes.py
        python tools/fetch_road_shapes.py --osrm https://my-osrm-host
Requires: only the Python stdlib (urllib) — no dependencies.
"""

import argparse
import json
import math
import re
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "umnav" / "lib" / "data"
OUT = DATA / "road_shapes.dart"

OSRM_DEFAULT = "https://router.project-osrm.org"
SNAP_MAX_M = 120
DETOUR_MAX = 2.5
DETOUR_SLACK_M = 1500  # short hops on one-way loops may detour a little
SIMPLIFY_M = 4.0  # Douglas-Peucker tolerance; keeps the file small


def parse_stops():
    src = (DATA / "stops.dart").read_text(encoding="utf-8")
    pat = re.compile(r"Stop\('(\w+)',\s*'[^']*',\s*([\d.]+),\s*([\d.]+)")
    return {m[1]: (float(m[2]), float(m[3])) for m in pat.finditer(src)}


def parse_routes():
    src = (DATA / "routes.dart").read_text(encoding="utf-8")
    pat = re.compile(r"BusRoute\('(\w+)',\s*'[^']*',\s*\w+,\s*\[([^\]]*)\]", re.S)
    return {m[1]: re.findall(r"'(\w+)'", m[2]) for m in pat.finditer(src)}


def metres(a, b):
    lat1, lng1 = map(math.radians, a)
    lat2, lng2 = map(math.radians, b)
    h = (math.sin((lat2 - lat1) / 2) ** 2
         + math.cos(lat1) * math.cos(lat2) * math.sin((lng2 - lng1) / 2) ** 2)
    return 2 * 6371000 * math.asin(math.sqrt(h))


def simplify(pts, tol):
    """Douglas-Peucker on (lat, lng) points, tolerance in metres."""
    if len(pts) < 3:
        return pts

    def off(p, a, b):
        # perpendicular distance in a local flat projection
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


def fetch(osrm, a, b):
    url = (f"{osrm}/route/v1/driving/{a[1]},{a[0]};{b[1]},{b[0]}"
           "?overview=full&geometries=geojson")
    req = urllib.request.Request(url, headers={"User-Agent": "umnav-tools/1.0"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--osrm", default=OSRM_DEFAULT)
    args = ap.parse_args()

    stops = parse_stops()
    routes = parse_routes()
    pairs = []
    for seq in routes.values():
        for a, b in zip(seq, seq[1:]):
            if a != b and (a, b) not in pairs:
                pairs.append((a, b))
    # loop routes listed without the closing stop also wrap round
    for seq in routes.values():
        if seq and seq[0] != seq[-1] and (seq[-1], seq[0]) not in pairs:
            pairs.append((seq[-1], seq[0]))

    shapes, problems = {}, []
    for a, b in pairs:
        if a not in stops or b not in stops:
            problems.append(f"{a}>{b}: stop has no coordinates")
            continue
        pa, pb = stops[a], stops[b]
        try:
            res = fetch(args.osrm, pa, pb)
        except Exception as e:  # network, HTTP or JSON error
            problems.append(f"{a}>{b}: request failed ({e})")
            continue
        time.sleep(1)  # be polite to the public demo server
        if res.get("code") != "Ok" or not res.get("routes"):
            problems.append(f"{a}>{b}: OSRM said {res.get('code')}")
            continue
        snaps = [round(w.get("distance", 0)) for w in res.get("waypoints", [])]
        if any(s > SNAP_MAX_M for s in snaps):
            problems.append(f"{a}>{b}: stop {snaps} m from the nearest road, skipped")
            continue
        straight = metres(pa, pb)
        road = res["routes"][0]["distance"]
        if road > DETOUR_MAX * straight and road - straight > DETOUR_SLACK_M:
            problems.append(f"{a}>{b}: road {road:.0f} m vs straight {straight:.0f} m, skipped")
            continue
        line = [(lat, lng) for lng, lat in res["routes"][0]["geometry"]["coordinates"]]
        # start and end exactly on the stop markers
        line = [pa] + line + [pb]
        line = simplify(line, SIMPLIFY_M)
        shapes[f"{a}>{b}"] = line
        print(f"ok  {a}>{b}: {len(line)} pts, road {road:.0f} m, "
              f"straight {straight:.0f} m, snap {snaps} m")

    if not shapes:
        print("No shapes fetched; leaving the existing file alone.")
        for p in problems:
            print("  " + p)
        return 1

    out = [
        "// GENERATED by tools/fetch_road_shapes.py from OpenStreetMap data via",
        "// OSRM (© OpenStreetMap contributors, ODbL). Do not edit by hand:",
        "// re-run the script after changing stops or routes.",
        "//",
        "// Key 'fromStopId>toStopId' -> road path as flat [lat, lng, lat, lng, ...],",
        "// starting and ending on the two stops. A pair missing here is drawn as",
        "// a straight line.",
        "",
        "// dart format off",
        "const roadShapes = <String, List<double>>{",
    ]
    for key, line in shapes.items():
        flat = ", ".join(f"{lat:.5f}, {lng:.5f}" for lat, lng in line)
        out.append(f"  '{key}': [{flat}],")
    out.append("};")
    out.append("// dart format on")
    OUT.write_text("\n".join(out) + "\n", encoding="utf-8")

    print(f"\nwrote {OUT.relative_to(ROOT)}: {len(shapes)}/{len(pairs)} pairs")
    if problems:
        print("\nCheck these (drawn as straight lines):")
        for p in problems:
            print("  " + p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
