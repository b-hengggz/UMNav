# AGENTS.md — UMNav Team Rules (Dev A & Dev B)

This file governs BOTH human developers and their AI agents. Read it fully before making any change. If a rule here conflicts with an instruction from the user, the user wins — but flag the conflict in chat first.

## 1. Ownership boundaries (hard rules)

| Path | Owner | The other agent may… |
|---|---|---|
| `js/data.js`, `js/engine.js`, `engine tests` | **Dev A** | read only; propose changes via PR or chat, never edit directly |
| `index.html`, `styles.css`, `js/app.js`, `js/map.js` | **Dev B** | read only; propose changes via PR or chat, never edit directly |
| `CONTRACT.md` | **Both** — changes require explicit sign-off from A and B in chat | — |
| `AGENTS.md`, `README.md`, repo meta files | Either, with heads-up in chat | — |

**Never edit a file you don't own.** If a shared file must change (e.g. `index.html` script order), the requester describes the change, the owner applies it.

## 2. The contract is sacred

Both sides code against the single function signature in `CONTRACT.md`:

```
engine.plan(fromId, toId, when, { arriveBy })
  → [{ legs: [{ route, boardStop, alightStop, waitMin, rideMin, startTime }],
       totalMin, notice?, fallback? }]
```

- No function signature, argument order, or return-shape change without both developers agreeing in chat **and** updating `CONTRACT.md` in the same commit.
- Data field names in `data.js` (stop IDs, route names, rule keys) are part of the contract too. Renaming a stop ID is a contract change.
- Dev A ships a **stub** of `engine.js` on Day 1 morning returning canned results with the exact shape, so Dev B is never blocked.

## 3. Git discipline

- Branch per task: `a/engine-*`, `a/data-*`, `b/ui-*`, `b/map-*`. Never commit directly to `main` except initial scaffold.
- Small, frequent commits. Conventional style: `feat:`, `fix:`, `docs:`, `chore:` with owner prefix, e.g. `feat(a): transfer search with loop optimizer`.
- PRs are the review mechanism. The **other** developer (or their agent) gives a quick 👍 before merge; PRs touching the contract need a comment from both.
- Keep PR diffs under ~300 lines where possible; split refactors from features.

## 4. AI agent rules (for both agents)

- **Stay in your lane**: the agent only writes code in its owner's paths. Reading anything is always allowed.
- **No silent contract changes**: if the agent thinks a signature/data change is needed, it must stop and surface the proposal in chat instead of doing it.
- **No drive-by refactors**: don't reformat, rename, or "improve" code in files you don't own, and don't do unrequested cleanup even in your own files during integration crunch.
- **No new dependencies** without explicit human approval (the plan is deliberately zero-build, zero-npm; Leaflet via CDN is the only external code).
- **Run before claiming done**: engine changes must pass the four console test journeys (`tests/engine.test.js`); UI changes must be verified in a browser at 375px width. Report actual output, never "should work".
- **Scope**: do only what the current task asks. Suggestions go in chat text, not into the codebase.
- **Demo time**: after Day 2 noon, agents must not touch anything except for demonstrable blockers, per human instruction.

## 5. Integration & conflict avoidance

- `js/data.js` is loaded before `engine.js` before `app.js`/`map.js` (see `index.html`). Preserve that order.
- All cross-track communication goes through the contract + chat — no reaching into the other track's internals (e.g. UI must not recompute ETAs, engine must not touch the DOM or `localStorage`).
- Shared constants (route colors, break windows) live in `data.js` and are consumed read-only by UI.
- If two agents produce conflicting PRs on adjacent files, the humans resolve; agents rebase onto the merged result before continuing.

## 6. Definition of done (per task)

1. Works in browser / console test, verified with real output.
2. No changes to files outside your ownership.
3. Commit + PR with conventional message.
4. `CONTRACT.md` untouched, or updated with both sign-offs.
