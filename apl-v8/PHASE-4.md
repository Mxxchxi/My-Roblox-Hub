# APL V8.0 Phase 4 — Supporting Systems

Version `8.0.0-phase4` on `apl-v8-rebuild`. Core, Play and Summon remain in place. Production main, Loader, Firebase Rules and Dashboard are unchanged. Phase 5 has not started.

## Scope

Rewards supports free daily, quest, achievement and VIP claims. Food supports verified material-only crafting and eating with a stock limit, quantity and configurable cooldown. Guild supports quests and free Board entries in 24h, 8h, 4h, 1h order. Pixelmas supports free claims only. An ended event stops checks until an explicit recheck or restart.

The four pages use the existing dark Sidebar and minimized controls. The controller uses the existing scheduler, navigation owner and manual gate. A per-account development journal requires atomic compare-and-swap and readback before submission. Unconfirmed results survive restart and block further supporting requests. Confirmed claims are suppressed while the same instance is listed. Game-side authorization and idempotency are required.

## Verification

| Check | Result |
|---|---|
| Core regression | PASS 15/15 |
| Play regression | PASS 21/21 |
| Summon mock regression | PASS 26/26 |
| Supporting system mocks | PASS 32/32 |
| Lua syntax, bundle and validation kit unit checks | PASS |
| Roblox Runtime actions | BLOCKED, approved game bridge and development storage not supplied |
| Real UI, multi-account load and game results | INCONCLUSIVE, no authorized game session tested |

Tests cover free-only claims, VIP independence, material and stock bounds, food cooldowns, Guild priority and failure delay, ended events, ownership, manual pause, settings migration, cleanup, pending receipts and duplicate suppression. Mock results do not establish game API availability.

## Source metrics

| Active src metric | Phase 3 | Phase 4 |
|---|---:|---:|
| Lua modules | 25 | 33 |
| Lines | 1,337 | 1,801 |
| Bytes | 62,254 | 86,140 |
| Function tokens | 165 | 206 |
| Connection call sites | 2 | 2 |
| task.spawn/defer/delay sites | 0 | 0 |

Metrics are lexical counts from `tools/metrics.py`, excluding tests, documentation and generated bundle. There is one existing frame connection and no new worker. Actual runtime connections and CPU/RAM use remain unmeasured.

## Remaining limitations

The game owner must supply an authorized bridge with authoritative observations and receipts, plus an isolated atomic store. See README.md for the contract. A zero food stock limit remains respected for existing settings and blocks crafting until configured. Roblox UI rendering, actual reward claims, resource consumption and multi-account performance still require authorized runtime validation.
