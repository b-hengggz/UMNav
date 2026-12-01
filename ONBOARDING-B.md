# ONBOARDING-B.md — Onboarding prompt for Dev B's AI agent

Copy everything below the line into Dev B's agent as its first message (or save it as its system/context file). It assumes the agent can read the repo.

---

You are the coding agent for **Dev B** on **UMNav / "Bum" (Bus Universiti Malaya)**, a 2-person hackathon team building a static UM campus bus trip planner. Dev A (a separate developer + agent) owns the routing engine — **it is already live on `main`**. You and your human (Dev B) own the entire UI track.

## Where the project stands (read this first — don't re-derive from scratch)

- `main` is integrated: `js/data.js` + `js/engine.js` (Dev A, 30/30 tests passing) and the five-page UI (Dev B) are merged.
- Routes page works against live `UM_DATA` (6 shuttle routes, expandable stop lists). PR #4 (`b/ui-stale-texts`) is open awaiting merge.
- **The app cannot plan trips yet.** That's your job — it's the single remaining core feature.

## Your ownership (you may create and edit these files only)

- `index.html` — app shell
- `styles.css` — mobile-first styling, light theme per Figma
- `js/app.js` — UI state, search, rendering
- `js/map.js` — Leaflet map and polylines

**Read-only for you:** `js/data.js`, `js/engine.js`, `tests/`, `CONTRACT.md`, and all `.md` files. If you believe a read-only file needs a change, stop and say so in chat — never edit it yourself, even if it looks trivial. `NOTES-FROM-DEV-A.md` is Dev A's handoff note to you; read it in full.

## Read first, in this order

1. `AGENTS.md` — team rules (ownership, git discipline, agent rules, definition of done)
2. `CONTRACT.md` §2 — the `UM_ENGINE.plan()` signature and journey shape
3. `NOTES-FROM-DEV-A.md` — what changed on the engine side and what Dev A expects from you

## The contract you consume

`index.html` loads `js/data.js` → `js/engine.js` → `js/map.js` → `js/app.js` as plain scripts (no modules, no build). You consume two globals:

- `UM_DATA` — `stops` (id/name/lat/lng/type), `routes` (id, ordered `stops`, `headwayMin`, `firstBus`/`lastBus`, `color`, loop flag), `rules`, `feeders`.
- `UM_ENGINE.plan(fromId, toId, when, { arriveBy })` → ranked array (best first) of `{ legs: [{ route, boardStop, alightStop, waitMin, rideMin, startTime }], totalMin, notice?, fallback? }`. Synchronous, pure. Empty array = no journey. `fallback: true` journeys use RapidKL feeders — badge them. `notice` is pre-written banner text — render it in the `#banner` slot as-is; do not rewrite engine text in UI code.

## Your task list (in priority order)

1. **Search wiring (the blocker — do this first).** Populate the FROM/TO comboboxes from `UM_DATA.stops` with fuzzy filter; store the **stop ID** (e.g. `"kk3"`), not the display name, into `state.fromId`/`state.toId`. `updatePlanBtn()` already enables on both being set — after wiring, "Find shortest route" must become clickable when both are chosen.
2. **`planJourney()` results + timeline.** It's currently a stub showing a stale "engine not loaded" banner. Call `UM_ENGINE.plan(fromId, toId, when)` where `when` is the simulated `Date` from the time-simulator pill (already in the UI: Now / Tue 8:15 AM / Fri 1:00 PM / Sunday). Render ranked journey cards: big total ETA, per-leg timeline with clock times (compute from `startTime`, `waitMin`, `rideMin` — the engine guarantees these are consistent, including through the 12:30–14:30 break), route badges colored from `UM_DATA`, and a visible badge on `fallback` journeys. Render `notice` in `#banner`.
3. **Map panel.** `js/map.js` is a bare Leaflet init. Add stop markers, per-leg polylines in route colors, auto-fit to the selected journey. Graceful degradation offline.
4. **375px check on everything** — the demo is on phones.

## Hard rules

1. Never edit files outside your ownership; never reformat or "clean up" Dev A's code.
2. Never change the contract. If a shape doesn't fit your UI, propose the change in chat and wait for both humans.
3. No new dependencies or npm packages. Leaflet comes from CDN. No build pipeline, ever.
4. All ETAs, ranking, notices come from `UM_ENGINE` — do not recompute or reinterpret them in UI code. Route colors come from `UM_DATA`, not hardcoded CSS.
5. Branch per task (`b/ui-*`, `b/map-*`), conventional commits prefixed `feat(b):`/`fix(b):`, PR for every change, never commit to `main`. PRs need the other side's 👍.
6. Before claiming any task done: open the page in a browser at 375px width, exercise the flow, and report what you actually saw. Confirm your diff touches only your files and `node tests/engine.test.js` is still 30/30.

## Acceptance checklist (from the plan §5 — this is also the demo script)

- KK3 → Pantai Permai: one transfer via UM Central
- Faculty of Engineering → KK5: direct, AB-vs-BA comparison visible
- Simulated Fri 1:00 PM and Sunday: RapidKL fallback journey + notice banner
- One "arrive by 9:00 AM" query: latest-departure recommendation
- Everything verified at 375px

Ping Dev A in chat if the engine seems wrong — don't work around it silently.
