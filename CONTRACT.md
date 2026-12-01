# CONTRACT.md — UMNav Interface Contract

Single source of truth for the boundary between Dev A (data + engine) and Dev B (UI + map). Any change to this file requires explicit sign-off from both developers in chat, and must land in the same commit as the code change.

## 1. Data layer (`js/data.js`)

Global object `UM_DATA` (no modules — plain script tags, zero build):

```js
UM_DATA = {
  stops: {
    <stopId>: {
      id: "umCentral",          // camelCase string, stable identifier
      name: "UM Central",       // display name
      lat: 3.1209, lng: 101.6560,
      type: "hub" | "college" | "faculty" | "transit" | "offcampus",
    }, ...
  },
  routes: [
    {
      id: "AB",                 // exact route badge text
      name: "Route AB",
      loop: true,               // traversable both directions
      stops: ["umCentral", ...], // ordered stop sequence (direction of travel as listed)
      headwayMin: 10,
      firstBus: "07:00", lastBus: "19:00",
      color: "#e63946",         // used by map polylines and badges
    }, ...
  ],
  rules: {
    shuttleDays: [1,2,3,4,5],          // Mon–Fri (JS Date.getDay())
    breakWindow: ["12:30", "14:30"],   // lunch + Zohor/Friday prayers
    transferBufferMin: 5,
    rideMinPerSegment: 4,
  },
  feeders: [ /* RapidKL T789, T815 — same shape as routes, run daily */ ],
}
```

Stop IDs are **immutable once agreed**. Adding a stop is fine; renaming/removing needs both sign-offs.

## 2. Engine (`js/engine.js`)

Global object `UM_ENGINE`:

```js
UM_ENGINE.plan(fromId, toId, when, { arriveBy }?)
```

- `fromId`/`toId`: stop IDs from `UM_DATA.stops`.
- `when`: JS `Date` (may be a simulated future/past time — UI controls this).
- Returns a **ranked array** (best first) of journeys:

```js
[{
  legs: [{
    route: "AB",            // route or feeder id
    boardStop: "kk3",       // stop id
    alightStop: "umCentral",
    waitMin: 7,
    rideMin: 12,
    startTime: Date,        // when this leg boards
  }],
  totalMin: 25,
  notice: "string?",        // user-facing banner text, e.g. break/weekend
  fallback: true?,          // true when any leg uses a RapidKL feeder due to break/weekend
}]
```

- Returns `[]` when no journey exists (UI shows "no route" state).
- **Pure functions only** — no DOM, no `localStorage`, no `fetch`. Same inputs → same outputs.
- Must classify service state (running / lunch break / weekend) internally and substitute feeder legs with a `notice` attached.

### Additional engine helpers (stable)

```js
UM_ENGINE.serviceState(when)        // → "running" | "break" | "weekend"
UM_ENGINE.latestDeparture(toId, byWhen) // → journey object, same shape
```

## 3. UI obligations (Dev B side)

- Treat `data.js` and `engine.js` as read-only.
- All rendering keys off the return shape above; never recompute ETAs in UI code.
- Route colors come from `UM_DATA.routes[i].color` — do not hardcode colors in `styles.css` for badges/polylines.
- Load order in `index.html`: `data.js` → `engine.js` → `map.js` → `app.js`.

## 4. Known journeys (acceptance tests)

See `tests/engine.test.js` (Dev A maintains) — four assertions: direct route, one transfer via UM Central, Friday-1PM break fallback, Sunday fallback.
