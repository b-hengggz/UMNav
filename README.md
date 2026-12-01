# UMNav — UM Campus Bus Route Planner

Destination-first trip planner for Universiti Malaya shuttles. Enter a start and destination, get ranked journey options (direct or one transfer via UM Central) with a step-by-step timeline and ETA. Shuttles pause 12:30–14:30 and run Mon–Fri only — during breaks and weekends, journeys automatically fall back to RapidKL feeders (T789/T815) with a visible notice. Includes a demo time simulator so judges can see the fallback logic live.

Fully static, zero-backend, zero-build web app. Deploys to GitHub Pages / Netlify as-is. Maps via Leaflet + OpenStreetMap (no API keys).

## Team & rules

Two-developer build with AI agents. **Read [`AGENTS.md`](AGENTS.md) before writing any code** — it defines file ownership, git discipline, and hard rules for both agents.

- **Dev A** owns `js/data.js`, `js/engine.js` — routing + ETA engine (pure functions, no DOM).
- **Dev B** owns `index.html`, `styles.css`, `js/app.js`, `js/map.js` — UI, search, results, map.

Both sides code against one agreed interface: [`CONTRACT.md`](CONTRACT.md). No signature or data-shape changes without sign-off from both developers.

## Running locally

No build step. Open `index.html` in a browser, or serve the folder:

```
npx serve .        # or: python -m http.server
```

## Repo layout

```
index.html          App shell (Dev B)
styles.css          Mobile-first dark theme (Dev B)
js/data.js          Stops, routes, schedules, UM rules (Dev A)
js/engine.js        Routing + ETA engine (Dev A)
js/app.js           UI state + rendering (Dev B)
js/map.js           Leaflet map + polylines (Dev B)
tests/engine.test.js  Four known-journey assertions (Dev A)
```

## Verification checklist (from the hackathon brief)

- KK3 → Pantai Permai: one-transfer journey via UM Central.
- Faculty of Engineering → KK5: direct route with AB-vs-BA comparison visible.
- Simulated Friday 1:00 PM and Sunday: RapidKL fallback with notice banner.
- One "arrive by 9:00 AM" query: latest-departure recommendation with clock times.
- Hand-check two ETAs against wait + ride + transfer + ride.
