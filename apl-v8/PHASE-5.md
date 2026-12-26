# APL V8.0 Phase 5 — Data & Dashboard

Version: 8.0.0-phase5. Development branch: apl-v8-rebuild. Baseline: 150c9e9fb14305635ee40c8c5dd61b334da55d24 (Phase 4).

## Implementation

Inventory and Gear readers accept only fresh, complete, account-matched evidence from an explicitly supplied approved bridge. Inventory requires verified quantities for all 14 tracked items; missing is never zero. Gear preserves duplicate instances, validates assets and optional IDs, and compares additions, removals, updates and unchanged rows. Without a stable UID, changes are reported as removal/addition. An identified row cannot lose previously verified fields. Unconfirmed snapshots retain the last good data.

The central scheduler drives 15-minute inventory and sync intervals by default. Pending snapshots are stored per account using an isolated atomic store, revalidated before sending and retained on failure. Transient errors permit at most three attempts with 30s/120s delays. Permission failures stop retries; explicit retry requires fresh evidence when stale. No extra workers or frame connections were added. Scan, successful scan, successful sync and error timestamps are separate.

## Compatibility

Reviewed the existing dashboard worker, rules and V7.9.83 payload. The development payload follows the legacy multipath PATCH shape: accounts/<name>/seen, items/<name> with v/t, gear as JSON containing at and bag.count/rows, and history inventory slots. Existing image matching remains the dashboard's responsibility. No loadout, pet, beast, trade or main-mode fields are written. No production data or rules are modified.

The transport accepts only an explicitly marked mock or loopback emulator adapter. HTTP 200 acknowledges the submitted scope only. HTTP 401/403 does not count as success. A token refresh is allowed once for explicit emulator token-expiry evidence. Actual authorization and server readback still require integration testing.

## Verification

| Check | Result |
|---|---|
| Core | PASS 15/15 |
| Play | PASS 21/21 |
| Summon mocks | PASS 26/26 |
| Supporting mocks | PASS 32/32 |
| Data mocks | PASS 33/33 |
| Lua syntax, development bundle, validation kit | PASS |
| Existing dashboard worker tests, isolated local copy | PASS 9/9 |
| Firebase emulator and deployed rules | BLOCKED, no emulator session used |
| Roblox game data and UI | BLOCKED, no approved live bridge or game session supplied |
| Live dashboard and multi-account performance | INCONCLUSIVE, no production writes or runtime measurements |

Dashboard tests validate the existing worker independently. Compatibility is based on source/schema review and mock payload tests. These results do not establish live Firebase acceptance or real inventory accuracy.

## Source metrics

| Active Lua source | Phase 4 | Phase 5 |
|---|---:|---:|
| Modules | 33 | 41 |
| Lines | 1,801 | 2,369 |
| Bytes | 86,140 | 113,986 |
| Function tokens | 206 | 248 |
| Connection call sites | 2 | 2 |
| task.spawn/defer/delay sites | 0 | 0 |

Counts use tools/metrics.py and exclude tests, documentation and generated bundles. Call sites are not runtime worker measurements.

## Remaining work

An authorized game-owner reader must provide real complete snapshots and an isolated development store and transport. Verify the emulator rules, readback, actual game inventory, image matching and sustained multi-account behavior before any production proposal. No production integration has been enabled. Phase 6 has not started.
