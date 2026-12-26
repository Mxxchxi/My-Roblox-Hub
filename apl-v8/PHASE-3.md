# APL V8.0 Phase 3 — Summon

Version `8.0.0-phase3`, development branch `apl-v8-rebuild`. Production Loader, main, Firebase Rules and Dashboard are unchanged.

## Scope

Standard and Limited, x1/x10/x50, Blue Gems only, persisted selections and opt-in Auto Resume. The controller verifies readiness and price before requesting, then requires a matching game receipt. A per-account atomic journal protects against duplicate requests after interruption or restart. Unknown outcomes stay pending. The existing navigation owner and central scheduler are reused. Summon logic, the game-owner adapter and the view are separate.

No Pity Monitor, Discord Secret Alert or other retired modules were added. No Robux or Paid Gems purchases are implemented. If the game cannot supply an approved capability or atomic development storage, automatic requests are blocked. Manual use of the game's own interface remains available.

## Verification

| Check | Result |
|---|---|
| Core regression | PASS, 15 tests |
| Play regression | PASS, 21 tests |
| Summon mock tests | PASS, 26 tests |
| Runtime validation kit unit checks | PASS |
| Lua syntax and bundle build | PASS |
| Roblox Summon / Blue Gems / Auto Resume | BLOCKED, approved game bridge and development store unavailable |
| Roblox UI and multi-account runtime | INCONCLUSIVE, no authorized game session tested |
| Existing Play runtime | BLOCKED, unchanged from Phase 2.1 |

Mock tests cover the six banner/count combinations, invalid prices and currencies, insufficient balance, confirmation requirements, ownership, pending and rejected receipts, restart, storage failures and duplicate suppression. They do not establish that a game API exists.

## Source metrics

| Active `src/` metric | Phase 2.1 | Phase 3 |
|---|---:|---:|
| Lua modules | 21 | 25 |
| Lines | 1,074 | 1,337 |
| Bytes | 48,608 | 62,254 |
| Function tokens | 134 | 165 |
| Connection call sites | 2 | 2 |
| task.spawn/defer/delay sites | 0 | 0 |

Metrics exclude tests, documentation and generated bundles. Call sites are static counts, not measured runtime connections. The build checks reachable modules and cycles.

## Remaining work

An authorized game owner must supply and verify the bridge and atomic store described in README.md. Validate real prices, game-side idempotency, receipts, rejoin behavior, UI rendering and resource use in an authorized development session. Do not enable production integration on the strength of mock results. Phase 4 has not started.
