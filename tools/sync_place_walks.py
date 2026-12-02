#!/usr/bin/env python3
"""Keep the search hint in places.dart ("4 min walk from KK1") in step with
the footpath walks the trip planner uses.

For each place, picks the served stop (one on any route) with the shortest
baked walk 'placeId>stopId' in lib/data/walks.dart, and rewrites that
place's nearestStop and walkMin. Places with no baked walk keep their
straight-line values. Re-run after tools/fetch_walks.py.

Usage:  python tools/sync_place_walks.py
"""

import re
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / "lib" / "data"


def main():
    routes = (DATA / "routes.dart").read_text(encoding="utf-8")
    served = set()
    for m in re.finditer(r"BusRoute\('\w+',\s*'[^']*',\s*\w+,\s*\[([^\]]*)\]", routes, re.S):
        served.update(re.findall(r"'(\w+)'", m[1]))

    walks = {}
    wsrc = (DATA / "walks.dart").read_text(encoding="utf-8")
    for m in re.finditer(r"^  '(\w+)>(\w+)': WalkPath\((\d+), (\d+),", wsrc, re.M):
        place, stop, metres, mins = m[1], m[2], int(m[3]), int(m[4])
        if stop in served:
            best = walks.get(place)
            if best is None or (mins, metres) < best[1:]:
                walks[place] = (stop, mins, metres)

    path = DATA / "places.dart"
    src = path.read_text(encoding="utf-8")
    changed = 0

    def fix(m):
        nonlocal changed
        pid = m[2]
        if pid not in walks:
            return m[0]
        stop, mins, _ = walks[pid]
        new = f"{m[1]}'{stop}', {mins})"
        if new != m[0]:
            changed += 1
        return new

    src = re.sub(r"(Place\('(\w+)',.*?,\s*[\d.]+,\s*[\d.]+,\s*)'\w+',\s*\d+\)", fix, src)
    path.write_text(src, encoding="utf-8")
    print(f"updated {changed} places from footpath walks ({len(walks)} have one)")


if __name__ == "__main__":
    main()
