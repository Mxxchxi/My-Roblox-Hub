# Phase 2.1 validation report

Baseline: `33349fab98ffcd2595d2f7fb8ff11da0d2fee984` on `apl-v8-rebuild`. Application version remains `8.0.0-phase2`. Validation kit version 2.1.

## Executed locally

- PASS: Lua 5.4 syntax and module tests.
- PASS: Core 15/15 and Play 21/21 mock tests.
- PASS: validation kit unit checks, including rejection of mock PASS/FAIL, evidence requirement and snapshot allowlisting.
- PASS: build dependency graph checks. No production files were changed.

These are source and simulated tests. No Roblox client or authorized game bridge was available.

## Runtime results

| Check | Runtime | Reason |
|---|---|---|
| Core Foundation | INCONCLUSIVE | Studio client not run |
| UI and Settings | INCONCLUSIVE | UI rendering and persistent dev store not tested |
| Manual Mode | INCONCLUSIVE | Menu timing not observed |
| Raid | BLOCKED | No verified game bridge; manual UI not tested |
| Story | BLOCKED | No verified game bridge |
| Infinity | BLOCKED | No verified game bridge |
| Boss Rush | BLOCKED | No verified game bridge or observed result |
| World Boss | BLOCKED | No verified game bridge |
| Battle Speed | BLOCKED | No verified game capability |
| Cleanup | INCONCLUSIVE | Runtime connections and UI not observed |

No runtime FAIL was observed because runtime testing did not run. No runtime PASS is claimed. The official public sources reviewed do not provide an Anime Pixel Legends integration contract. This does not prove that no private game-owner interface exists.

## Handoff

Follow [PLAYTEST.md](PLAYTEST.md) in an authorized Studio place, and use [manual-game-worksheet.md](manual-game-worksheet.md) for the published game's normal UI. Record actual evidence separately for manual game operation and V8 integration. Do not begin Phase 3 based solely on the mock results.
