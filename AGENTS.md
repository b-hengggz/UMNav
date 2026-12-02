# AGENTS.md — team rules (Dev A, Dev B and their AI agents)

Read this before changing anything. If a rule here conflicts with what the user asks, the user wins, but say so in chat first.

## 1. Ownership

| Path | Owner | The other side may… |
|---|---|---|
| `lib/data/` (except `stop_labels.dart`), `lib/engine/`, `test/engine_test.dart`, `tools/` | **Dev A** | read; propose changes in a PR or chat |
| `lib/ui/`, `lib/state/`, `lib/main.dart`, `lib/data/stop_labels.dart`, UI tests, `assets/` | **Dev B** | read; propose changes in a PR or chat |
| `CONTRACT.md` | **Both**: changes need a yes from A and B | — |
| `AGENTS.md`, `README.md`, `pubspec.yaml`, platform folders | Either, with a heads-up in chat | — |

Don't edit files you don't own. Describe the change and let the owner make it.

## 2. The contract

UI and engine meet only at the API in [`CONTRACT.md`](CONTRACT.md) (`Planner.plan`, `Journey`, `Leg`, the stop and route data). Changing a signature, a return shape or a stop ID needs both developers to agree, and `CONTRACT.md` changes in the same PR.

## 3. Git

- One branch per task: `a/…` for Dev A, `b/…` for Dev B. Don't commit straight to `main`.
- Small commits, conventional messages with the owner: `feat(a): …`, `fix(b): …`, `docs: …`, `chore: …`.
- Merge through PRs. Keep diffs small and keep refactors apart from features.

## 4. Rules for AI agents

- **Stay in your lane**: only write in your owner's paths. Reading is always fine.
- **No silent contract changes**: stop and propose in chat instead.
- **No drive-by refactors** in files you don't own.
- **No new packages** in `pubspec.yaml` without a human's OK.
- **Run before saying done**: `flutter analyze` clean (no new issues) and `flutter test` passing. For UI changes, also check the screen on a phone-sized device or emulator. Report real output, never "should work".
- **Scope**: do what the task asks. Put other ideas in chat, not in the code.

## 5. Integration

- The engine is pure Dart: no Flutter imports, no I/O, no storage. Same inputs, same outputs.
- The UI never recomputes ETAs; it renders what `Planner.plan` returns.
- Route colours, break windows and other rules live in `lib/data/` and are read-only for the UI.

## 6. Definition of done

1. Works on a device or emulator and passes `flutter test`, with real output to show.
2. No edits outside your ownership.
3. PR with a conventional title.
4. `CONTRACT.md` untouched, or updated with both yeses.
