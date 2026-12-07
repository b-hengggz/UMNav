#!/usr/bin/env python3
"""Bake every walk the trip planner can show, routed on campus footpaths
locally (no routing server), so no walk is ever drawn as a straight line.

1. Downloads the campus paths and roads from OpenStreetMap once (Overpass),
   cached in tools/.cache/campus_osm.json. Pass --refresh to download again.
2. Builds a walking graph: every highway way a pedestrian may use (not
   motorways/trunk roads, not foot=no), largest connected piece only.
3. Joins each stop and place to the graph at its nearest few paths and
   keeps whichever join gives the shortest walk. A single nearest snap can
   land on a lane that only connects the long way round (the KK8/KK10 stop
   sits on such a lane, which made the walk to KK10 loop 100 m south).
4. Writes, with turn-by-turn steps from the path names:
   - lib/data/walks.dart: place <-> its CANDIDATES nearest stops, and
     stop <-> UM Central (the "walk to UM Central" option).
   - lib/data/place_walks.dart: place <-> place up to WALK_ONLY_M, one way
     (the planner reverses it), for walk-only trips.
5. Prints any walk still over DETOUR_REPORT times the straight line, so it
   can be checked on a map (usually a fence, river or highway in the way).

Usage:  python tools/build_walks.py [--refresh]
        then python tools/sync_place_walks.py
Requires: only the Python stdlib.
"""

import heapq
import json
import math
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "lib" / "data"
CACHE = Path(__file__).resolve().parent / ".cache" / "campus_osm.json"
BBOX = (3.097, 101.624, 3.143, 101.684)  # south, west, north, east
OVERPASS = [
    "https://overpass-api.de/api/interpreter",
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
]
NO_FOOT = {"motorway", "motorway_link", "trunk", "trunk_link", "construction",
           "proposed", "raceway", "bus_guideway"}
CANDIDATES = 3
MAX_STRAIGHT_M = 1500  # place -> stop candidates
HUB = "umCentral"
HUB_WALK_M = 1200
WALK_ONLY_M = 1200  # matches Planner.walkOnlyMaxM (places and stops)
SNAPS = 4  # nearby paths to try when joining a point to the graph
SNAP_MAX_M = 120
SIMPLIFY_M = 3.0
WALK_M_PER_MIN = 80
DETOUR_REPORT = 2.5
NEIGHBOUR_M = 100


def metres(a, b):
    lat1, lng1 = map(math.radians, a)
    lat2, lng2 = map(math.radians, b)
    h = (math.sin((lat2 - lat1) / 2) ** 2
         + math.cos(lat1) * math.cos(lat2) * math.sin((lng2 - lng1) / 2) ** 2)
    return 2 * 6371000 * math.asin(math.sqrt(h))


def bearing(a, b):
    k = math.cos(math.radians(a[0]))
    return math.degrees(math.atan2((b[1] - a[1]) * k, b[0] - a[0])) % 360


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


# ---------- OSM data ----------

def download():
    s, w, n, e = BBOX
    q = f'[out:json][timeout:120];way["highway"]({s},{w},{n},{e});(._;>;);out body;'
    body = urllib.parse.urlencode({"data": q}).encode()
    for url in OVERPASS:
        try:
            req = urllib.request.Request(url, data=body,
                                         headers={"User-Agent": "umnav-tools/1.0"})
            with urllib.request.urlopen(req, timeout=180) as r:
                raw = r.read()
            json.loads(raw)
            CACHE.parent.mkdir(exist_ok=True)
            CACHE.write_bytes(raw)
            print(f"downloaded {len(raw) // 1024} KB from {url}")
            return
        except Exception as ex:
            print(f"  {url}: {ex}")
    raise SystemExit("could not download OpenStreetMap data")


def build_graph():
    osm = json.loads(CACHE.read_text(encoding="utf-8"))
    nodes = {e["id"]: (e["lat"], e["lon"]) for e in osm["elements"] if e["type"] == "node"}
    adj = {}  # node -> [(node, metres, name)]
    for e in osm["elements"]:
        if e["type"] != "way":
            continue
        t = e.get("tags", {})
        if t.get("highway") in NO_FOOT or t.get("area") == "yes":
            continue
        if t.get("foot") == "no" or (t.get("access") == "no" and t.get("foot") not in ("yes", "designated")):
            continue
        name = t.get("name") or ""
        nd = [n for n in e["nodes"] if n in nodes]
        for a, b in zip(nd, nd[1:]):
            d = metres(nodes[a], nodes[b])
            adj.setdefault(a, []).append((b, d, name))
            adj.setdefault(b, []).append((a, d, name))
    # keep the largest connected piece
    seen, best = set(), set()
    for start in adj:
        if start in seen:
            continue
        comp, stack = {start}, [start]
        while stack:
            u = stack.pop()
            for v, _, _ in adj[u]:
                if v not in comp:
                    comp.add(v)
                    stack.append(v)
        seen |= comp
        if len(comp) > len(best):
            best = comp
    adj = {u: [x for x in vs if x[0] in best] for u, vs in adj.items() if u in best}
    return nodes, adj


# ---------- joining points to the graph ----------

class Grid:
    """Edges bucketed by ~100 m cells, for nearest-path lookups."""

    def __init__(self, nodes, adj):
        self.cells = {}
        for u, vs in adj.items():
            for v, _, name in vs:
                if u < v:
                    for c in self._cells_of(nodes[u], nodes[v]):
                        self.cells.setdefault(c, []).append((u, v, name))
        self.nodes = nodes

    @staticmethod
    def _cell(p):
        return (int(p[0] / 0.001), int(p[1] / 0.001))

    def _cells_of(self, a, b):
        (i0, j0), (i1, j1) = self._cell(a), self._cell(b)
        return [(i, j) for i in range(min(i0, i1), max(i0, i1) + 1)
                for j in range(min(j0, j1), max(j0, j1) + 1)]

    def nearest(self, p):
        """Up to SNAPS projections of p onto distinct nearby ways' edges,
        as (metres, u, v, point, name), nearest first."""
        ci, cj = self._cell(p)
        found = {}
        k = math.cos(math.radians(p[0]))
        for di in range(-2, 3):
            for dj in range(-2, 3):
                for u, v, name in self.cells.get((ci + di, cj + dj), []):
                    a, b = self.nodes[u], self.nodes[v]
                    ax, ay, bx, by = a[1] * k, a[0], b[1] * k, b[0]
                    px, py = p[1] * k, p[0]
                    dx, dy = bx - ax, by - ay
                    t = 0 if dx == dy == 0 else max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
                    q = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                    d = metres(p, q)
                    if d <= SNAP_MAX_M and (u, v) not in found:
                        found[(u, v)] = (d, u, v, q, name)
        out, used = [], []
        for c in sorted(found.values()):
            # distinct places to join: skip joins within 5 m of one already taken
            if all(metres(c[3], o[3]) > 5 for o in used):
                out.append(c)
                used.append(c)
            if len(out) == SNAPS:
                break
        return out


def dijkstra(adj, sources, limit):
    """sources: {node: (start metres, join index)}. Returns dist, prev."""
    dist, prev, heap = {}, {}, []
    for n, (d, j) in sources.items():
        if d < dist.get(n, math.inf):
            dist[n] = d
            prev[n] = ("start", j)
            heapq.heappush(heap, (d, n))
    while heap:
        d, u = heapq.heappop(heap)
        if d > dist[u] or d > limit:
            continue
        for v, w, name in adj.get(u, ()):
            nd = d + w
            if nd < dist.get(v, math.inf):
                dist[v] = nd
                prev[v] = (u, name)
                heapq.heappush(heap, (nd, v))
    return dist, prev


class Router:
    def __init__(self, nodes, adj):
        self.nodes, self.adj, self.grid = nodes, adj, Grid(nodes, adj)
        self._joins = {}
        self._trees = {}

    def joins(self, p):
        if p not in self._joins:
            self._joins[p] = self.grid.nearest(p)
        return self._joins[p]

    def tree(self, p, limit):
        """Shortest walks from point p to every graph node within limit."""
        key = (p, limit)
        if key not in self._trees:
            sources = {}
            for j, (d, u, v, q, _) in enumerate(self.joins(p)):
                for n in (u, v):
                    dd = d + metres(q, self.nodes[n])
                    if dd < sources.get(n, (math.inf,))[0]:
                        sources[n] = (dd, j)
            self._trees[key] = dijkstra(self.adj, sources, limit)
        return self._trees[key]

    def walk(self, a, b, limit):
        """(metres, path points, [(name, metres)] segments) or None."""
        r = self._walk(a, b, limit)
        st = metres(a, b)
        # Neighbours in one compound (two courts, a canteen and its college)
        # often have no mapped path between them, so the graph sends you out
        # to the road and back in. Under NEIGHBOUR_M, cross directly instead.
        if st <= NEIGHBOUR_M and (r is None or r[0] > DETOUR_REPORT * st):
            return st * 1.2, [a, b], [["", st, a, b, bearing(a, b), bearing(a, b)]]
        return r

    def _walk(self, a, b, limit):
        dist, prev = self.tree(a, limit)
        best = None
        for jb, (d, u, v, q, name) in enumerate(self.joins(b)):
            for n in (u, v):
                if n in dist:
                    total = dist[n] + metres(self.nodes[n], q) + d
                    if best is None or total < best[0]:
                        best = (total, n, q, name)
        if best is None:
            return None
        total, end, qb, last_name = best
        pts, names = [qb], [last_name]
        n = end
        while True:
            pts.append(self.nodes[n])
            p = prev[n]
            if p[0] == "start":
                ja = self.joins(a)[p[1]]
                pts.append(ja[3])
                names.append(ja[4])
                break
            names.append(p[1])
            n = p[0]
        pts.reverse()
        names.reverse()
        line = [a] + pts + [b]
        # segments: consecutive points with their path name
        segs = []
        for i, (p0, p1) in enumerate(zip(pts, pts[1:])):
            nm = names[i] if i < len(names) else ""
            d = metres(p0, p1)
            b = bearing(p0, p1) if d > 0.5 else None
            if segs and segs[-1][0] == nm:
                segs[-1][1] += d
                segs[-1][3] = p1
                if b is not None:
                    segs[-1][5] = b
                    segs[-1][4] = segs[-1][4] if segs[-1][4] is not None else b
            else:
                segs.append([nm, d, p0, p1, b, b])
        return total, line, segs


DIRS = ["north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"]


def steps_for(line, segs, dest):
    """Turn-by-turn lines from the named stretches of a walk."""
    out = []
    prev_b = None
    for i, (name, d, p0, p1, b_in, b_out) in enumerate(segs):
        road = name or "the path"
        dist = round(d / 10) * 10
        b = b_in if b_in is not None else bearing(p0, p1)
        if i == 0 or prev_b is None:
            out.append(f"Head {DIRS[round(b / 45) % 8]} on {road}" + (f" for {dist} m" if dist else ""))
        else:
            turn = (b - prev_b + 540) % 360 - 180
            if abs(turn) < 30:
                verb = "Continue"
            elif abs(turn) < 60:
                verb = "Turn slightly " + ("right" if turn > 0 else "left")
            elif abs(turn) < 150:
                verb = "Turn " + ("right" if turn > 0 else "left")
            else:
                verb = "Turn around"
            if dist >= 20 or i == len(segs) - 1:
                out.append(f"{verb} onto {road}" + (f" for {dist} m" if dist else ""))
        prev_b = b_out if b_out is not None else prev_b
    out.append(f"Arrive at {dest}")
    merged = []
    for t in out:
        if not merged or t != merged[-1]:
            merged.append(t)
    return merged


# ---------- main ----------

def main():
    if "--refresh" in sys.argv or not CACHE.exists():
        download()
    nodes, adj = build_graph()
    print(f"walking graph: {len(adj)} junctions")
    router = Router(nodes, adj)

    stops_src = (DATA / "stops.dart").read_text(encoding="utf-8")
    stops = {m[1]: (float(m[3]), float(m[4])) for m in
             re.finditer(r"Stop\('(\w+)',\s*'([^']*)',\s*([\d.]+),\s*([\d.]+)", stops_src)}
    stop_names = {m[1]: m[2] for m in re.finditer(r"Stop\('(\w+)',\s*'([^']*)'", stops_src)}
    psrc = (DATA / "places.dart").read_text(encoding="utf-8")
    pat = re.compile(r"Place\('(\w+)', '((?:[^'\\]|\\.)*)', '(?:[^'\\]|\\.)*', "
                     r"PlaceCategory\.\w+, ([\d.]+), ([\d.]+)")
    places = {m[1]: (m[2].replace("\\'", "'"), (float(m[3]), float(m[4])))
              for m in pat.finditer(psrc)}

    jobs = []  # (a, b, key, dest name, limit)
    for pid, (pname, pp) in places.items():
        near = sorted(stops, key=lambda s: metres(pp, stops[s]))
        near = [s for s in near if metres(pp, stops[s]) <= MAX_STRAIGHT_M][:CANDIDATES]
        for sid in near:
            jobs.append((pp, stops[sid], f"{pid}>{sid}", stop_names[sid] + " bus stop"))
            jobs.append((stops[sid], pp, f"{sid}>{pid}", pname))
    for sid, sp in stops.items():
        if sid != HUB and metres(sp, stops[HUB]) <= HUB_WALK_M:
            jobs.append((sp, stops[HUB], f"{sid}>{HUB}", stop_names[HUB] + " bus stop"))
            jobs.append((stops[HUB], sp, f"{HUB}>{sid}", stop_names[sid] + " bus stop"))

    walks, problems, detours = {}, [], []
    for a, b, key, dest in [j[:4] for j in jobs]:
        r = router.walk(a, b, 4 * MAX_STRAIGHT_M)
        if r is None:
            problems.append(f"{key}: no path near one end")
            continue
        dist, line, segs = r
        walks[key] = (round(dist), max(1, math.ceil(dist / WALK_M_PER_MIN)),
                      simplify(line, SIMPLIFY_M), steps_for(line, segs, dest))
        st = metres(a, b)
        if st > 40 and dist > DETOUR_REPORT * st:
            detours.append((round(dist / st, 1), key, round(dist), round(st)))
    walks = dict(sorted(walks.items()))

    # Walk-only trips can start or end at a stop as well as a place.
    points = {**{s: p for s, p in stops.items()}, **{p: v[1] for p, v in places.items()}}
    pids = sorted(points)
    pwalks = {}
    for i, x in enumerate(pids):
        for y in pids[i + 1:]:
            a, b = points[x], points[y]
            st = metres(a, b)
            if st > WALK_ONLY_M:
                continue
            r = router.walk(a, b, 4 * WALK_ONLY_M)
            if r is None:
                problems.append(f"{x}>{y}: no path near one end")
                continue
            dist, line, _ = r
            pwalks[f"{x}>{y}"] = (round(dist), simplify(line, SIMPLIFY_M))
            if st > 40 and dist > DETOUR_REPORT * st:
                detours.append((round(dist / st, 1), f"{x}>{y}", round(dist), round(st)))

    esc = lambda s: s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$")
    out = [
        "// GENERATED by tools/build_walks.py from OpenStreetMap footpaths",
        "// (© OpenStreetMap contributors, ODbL), routed locally.",
        "// Do not edit by hand: re-run the script after changing stops or places.",
        "//",
        "// Key 'placeId>stopId' (walk to the bus), 'stopId>placeId' (walk from",
        "// the bus) or 'stopId>umCentral' / 'umCentral>stopId'. Minutes assume",
        "// 80 m/min.",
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
    (DATA / "walks.dart").write_text("\n".join(out), encoding="utf-8")

    out = [
        "// GENERATED by tools/build_walks.py from OpenStreetMap footpaths",
        "// (© OpenStreetMap contributors, ODbL), routed locally.",
        "// Do not edit by hand: re-run the script after changing places.",
        "//",
        "// Footpaths for walk-only trips between two places, keyed 'a>b' with",
        "// a < b; the planner reverses the path for b to a. Each value is",
        "// metres, then the flat [lat, lng, ...] path.",
        "",
        "// dart format off",
        "const placeWalkPaths = <String, (int, List<double>)>{",
    ]
    for key, (m, line) in sorted(pwalks.items()):
        flat = ", ".join(f"{lat:.5f}, {lng:.5f}" for lat, lng in line)
        out.append(f"  '{key}': ({m}, [{flat}]),")
    out += ["};", "// dart format on", ""]
    (DATA / "place_walks.dart").write_text("\n".join(out), encoding="utf-8")

    print(f"wrote walks.dart: {len(walks)} walks, place_walks.dart: {len(pwalks)} walks")
    for p in problems:
        print("  problem " + p)
    detours.sort(reverse=True)
    print(f"{len(detours)} walks over {DETOUR_REPORT}x the straight line:")
    for d in detours[:40]:
        print("  ", d)
    return 0


if __name__ == "__main__":
    sys.exit(main())
