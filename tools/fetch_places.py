#!/usr/bin/env python3
"""One-time tooling: fetch named campus places in the UM area from OpenStreetMap
via the Overpass API and emit candidate place entries for js/data.js.

Output is RAW candidates — a human must curate (drop noise, fix names, verify
servedBy) before anything lands in data.js. This script never ships with the
app (zero-build rule, same status as make_plan_pdf.py).

Usage:  python tools/fetch_places.py
        python tools/fetch_places.py --curate   # also compute servedBy/walkMinToStop
Requires: only the Python stdlib (urllib) — no dependencies.
"""

import json
import math
import sys
import urllib.request
from pathlib import Path

OVERPASS_URL = "https://overpass-api.de/api/interpreter"

# UM campus + immediate surroundings (matches the stop coordinates in data.js)
BBOX = "3.1050,101.6420,3.1350,101.6750"

# Bus stops already in js/data.js — used by --curate for nearest-stop math.
STOPS = {
    "umCentral": (3.12090, 101.65600),
    "lrtUniversiti": (3.12430, 101.64890),
    "mrtPhileo": (3.12510, 101.66760),
    "dewanTunkuCanselor": (3.12110, 101.65830),
    "pasum": (3.11660, 101.64930),
    "klGateway": (3.11770, 101.64830),
    "kk1": (3.12680, 101.65330),
    "kk3": (3.12830, 101.65430),
    "kk4": (3.12780, 101.65530),
    "kk5": (3.11480, 101.66000),
    "kk7": (3.12640, 101.65220),
    "kk8": (3.12490, 101.66180),
    "kk9": (3.11790, 101.66350),
    "kk10": (3.12530, 101.66300),
    "kk12": (3.11440, 101.65870),
    "kk13": (3.11330, 101.66920),
    "facultyEngineering": (3.12290, 101.65750),
    "internationalHouse": (3.11520, 101.65130),
    "happyMansion": (3.12190, 101.66430),
    "shellSek17": (3.12490, 101.67020),
    "ktmAngkasapuri": (3.12080, 101.64980),
    "pantaiPermai": (3.11430, 101.64570),
    "bangsarSouth": (3.11050, 101.65270),
    "mahsaAvenue": (3.12100, 101.66640),
}

# 80 m/min walking pace, ×1.3 path fudge (straight line underestimates real paths)
WALK_M_PER_MIN = 80
FUDGE = 1.3

QUERY = f"""
[out:json][timeout:60][bbox:{BBOX}];
(
  nwr["building"]["name"]["building"~"^(dormitory|college|university|school|civic|public)$"];
  nwr["amenity"~"^(university|college|library|school|place_of_worship|bus_station)$"]["name"];
  nwr["office"="educational_institution"]["name"];
  nwr["leisure"~"^(sports_centre|stadium|pitch|fitness_centre)$"]["name"];
);
out center tags;
"""


def haversine_m(lat1, lng1, lat2, lng2):
    r = 6371000
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp = math.radians(lat2 - lat1)
    dl = math.radians(lng2 - lng1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(a))


def slugify(name):
    keep = "".join(c if c.isalnum() else "_" for c in name.lower())
    return "_".join(p for p in keep.split("_") if p)[:40]


def fetch():
    import subprocess
    import time

    for attempt in range(4):
        result = subprocess.run(
            [
                "curl", "-s", "-w", "\n%{http_code}", "-A", "UMNav-fetch/1.0",
                OVERPASS_URL, "--data-urlencode", "data=" + QUERY,
            ],
            capture_output=True, text=True, timeout=120,
        )
        body, _, code = result.stdout.rpartition("\n")
        if code == "200":
            return json.loads(body)
        if code in ("502", "429", "504"):  # server busy — exponential backoff
            wait = 15 * (2 ** attempt)
            print(f"Overpass busy (HTTP {code}), retrying in {wait}s...")
            time.sleep(wait)
            continue
        raise RuntimeError(f"Overpass returned HTTP {code}: {body[:200]}")
    raise RuntimeError("Overpass unavailable after retries")


def center_of(el):
    if "lat" in el:
        return el["lat"], el["lon"]
    c = el.get("center") or {}
    return c.get("lat"), c.get("lon")


def main():
    curate = "--curate" in sys.argv
    data = fetch()
    seen = set()
    places = []
    for el in data.get("elements", []):
        tags = el.get("tags", {})
        name = tags.get("name", "").strip()
        lat, lng = center_of(el)
        if not name or lat is None or (name, round(lat, 5)) in seen:
            continue
        seen.add((name, round(lat, 5)))
        kind = (
            tags.get("building")
            or tags.get("amenity")
            or tags.get("leisure")
            or tags.get("office")
            or "?"
        )
        place = {"name": name, "lat": round(lat, 5), "lng": round(lng, 5), "kind": kind}
        if curate:
            ranked = sorted(
                (
                    (haversine_m(lat, lng, slat, slng), sid)
                    for sid, (slat, slng) in STOPS.items()
                ),
            )
            d, best = ranked[0]
            near = [(sid, int(dist)) for dist, sid in ranked[:3]]
            place["nearestStops"] = near
            place["servedBy"] = best
            place["walkMinToStop"] = math.ceil(int(d) / WALK_M_PER_MIN * FUDGE)
        places.append(place)

    places.sort(key=lambda p: p["name"].lower())
    out = Path(__file__).parent / "places_candidates.json"
    out.write_text(json.dumps(places, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"{len(places)} candidates -> {out}")
    for p in places[:80]:
        if curate:
            print(
                f"  {p['name'][:38]:38} {p['kind'][:12]:12} "
                f"-> {p['servedBy']:20} {p['walkMinToStop']:>2} min ({p['nearestStops'][0][1]}m)"
            )
        else:
            print(f"  {p['name'][:40]:40} {p['kind']}")


if __name__ == "__main__":
    main()
