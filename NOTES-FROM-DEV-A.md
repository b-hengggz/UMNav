# Note for Dev B — read before pulling latest main

From Dev A (engine track), Day 2 morning. Two things for you: **what's new** and
**what's still on your side**.

## What's new on main (from `a/engine-hardening`)

`js/engine.js` hardened in two ways — **no contract changes**, so nothing you
call differently:

1. **Break-window guard.** Buses never board inside 12:30–14:30 anymore.
   A journey queried at 12:29 with the next departure at 12:40 now waits until
   the 14:30 departure. `waitMin` on the leg reflects the real wait, so your
   clock-time rendering stays correct automatically.
2. **Arrive-by search window widened** from 3 hours to a full day + buffer.
   `plan(from, to, when, { arriveBy: earlyMorning })` can now return a journey
   departing the previous service evening (e.g. "reach Engineering by 07:10
   Tuesday" finds Monday 22:00). `latestDeparture(toId, byWhen)` unchanged.

Tests: `node tests/engine.test.js` → **30 passed, 0 failed** (new hardening
cases included).

## Still on your side (found during today's smoke test)

I loaded the app at localhost:8123 in a browser. Routes page renders all 6
shuttle routes from `UM_DATA` correctly — but:

1. **`planJourney` in `app.js` is still a stub.** Submitting the search form
   shows "Routing engine not loaded yet — Dev A's stub hasn't landed." That
   message is stale: `UM_ENGINE.plan()` has been live since PR #2 and passes
   all acceptance tests. This is the single blocking integration item.
   The return shape per CONTRACT.md §2: ranked array of
   `{ legs: [{ route, boardStop, alightStop, waitMin, rideMin, startTime }],
     totalMin, notice?, fallback? }`. Render `notice` in your banner slot,
   badge `fallback` journeys (they use RapidKL feeders).
2. **Stale banner texts** now that `UM_DATA` exists:
   - Routes page: "Example routes only until UM_DATA lands."
   - "View stops" button: "Stop detail coming with UM_DATA (Dev A's data file)."
   Both can be removed or replaced with real data (headway/hours are in
   `UM_DATA.routes[i]`: `headwayMin`, `firstBus`, `lastBus` — nice for the pitch).
3. **FROM/TO comboboxes** should populate from `UM_DATA.stops` and store the
   **stop ID** (not the name) into `state.fromId`/`state.toId` — `plan()`
   takes IDs like `"kk3"`, `"facultyEngineering"`.
4. Remember the demo time simulator: pass the simulated `Date` as `when` —
   the engine handles break/weekend fallback from it.

## Integration checklist (Day 2-end smoke, from the plan §5)

- KK3 → Pantai Permai: one transfer via UM Central
- Faculty of Engineering → KK5: direct, AB-vs-BA comparison visible
- Simulated Friday 1:00 PM and Sunday: RapidKL fallback + notice banner
- One "arrive by 9:00 AM" query: latest-departure recommendation
- UI verified at 375px width

Ping me in chat if you need any engine tweak — don't edit `engine.js`/`data.js`
directly (AGENTS.md §1).
