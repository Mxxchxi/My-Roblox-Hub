# APL V8.0 — Phase 6 Integration & Release Validation

Development build `8.0.0-phase6-dev`. Base `c7b67d3f48d6d3d1dc70aa563b1f9056555f85bf` on `apl-v8-rebuild`. Production remains unchanged. RC1 is withheld because Roblox runtime validation is blocked.

## Audit and changes

The active dependency graph has 42 reachable modules. The build rejects cycles and unreachable modules. The named-local-function scan found no unreferenced candidates. This is a lexical check, not a proof of all unused variables or branches. Reviewed the scheduler, lifecycle, UI connections, manual gate, data readers, journals and navigation ownership. No new background task or frame connection was introduced.

The 16 retired features remain absent from the active module graph and UI. Crest Token is an inventory item, not a Crest automation module. The legacy migration parser reads an allowlist only. The V7 backup and existing Dashboard fields remain intact.

Changes include a game-owner attestation gate for the Play adapter, use of the configured side-mode retry duration, and a guard against sending old pending data after a failed later scan. Integration tests, validation tools and release documentation were added. The gate does not establish that a game owner has provided an approved API.

## Test layers

| Layer | Result | Scope |
|---|---|---|
| Source | PASS | Lua syntax, dependency graph, generated build, lexical checks |
| Existing Lua tests | PASS 127/127 | Core 15, Play 21, Summon 26, Supporting 32, Data 33 |
| Dashboard worker | PASS 9/9 | Existing worker tests, isolated local copy |
| Integration mocks | PASS 14/14 | Lifecycle, manual gate, navigation, failures, data and multi-account isolation |
| Firebase Emulator | PASS 7/7 | Real local RTDB emulator, copied rules, synthetic Lua payload |
| Worker compatibility | PASS | Synthetic Lua payload through existing worker with intercepted fetch |
| Roblox runtime | BLOCKED | No game-owner bridge or authorized live session |
| Live Dashboard and production Firebase | INCONCLUSIVE | No production writes or deployment |

The original regression count is 136 including the 9 worker cases. The 14 integration and 7 emulator cases are additional. Validation kit unit checks also pass. Emulator validation uses a demo project and a fixed loopback endpoint. The rules fixture is a byte-for-byte copy of `Dashboard/database.rules.json` at the base commit, blob `0b8934a176e77101d1ce5ab98f34e237f8cd17a6`. It is not a production rules deployment.

The emulator verifies combined Inventory/Gear writes, server timestamps, denied unauthenticated and reader writes (HTTP 401), atomic rejection, size and field validation, retained legacy fields, account separation and three consecutive replacement snapshots. HTTP 403, timeouts, pending and bounded retry are covered by mocks. Production authorization and actual game scans remain unverified.

## Dashboard findings

The existing worker returns account name, seen time, items and gear. Synthetic payloads were accepted by its read path, and the existing image-matching tests passed. The worker at the base commit does not expose Main Mode or dedicated drop-rate fields in its data response. Its per-account history query requests the latest 13 entries. At 15-minute intervals those entries span about three hours, so a full five-hour rate is unverified. The source preserves unrelated fields, but does not establish live UI parity. No Dashboard files were changed.

## Source comparison

| Active Lua metric | V7.9.83 | V8 development |
|---|---:|---:|
| Lines | 9,374 | 2,383 |
| Bytes | 475,181 | 114,778 |
| Source modules | 1 monolithic file | 42 |
| Function tokens | 439 | 249 |
| Connect call sites | 84 | 2 |
| task.spawn/defer/delay sites | 3 | 0 |

Metrics are lexical, from `tools/metrics.py`, and exclude tests and the generated bundle. A call site can create many runtime connections. Neither worker count nor CPU usage can be inferred from these counts.

## Performance

A synthetic idle Lua run used 15 app instances and 30,000 frames per instance. Startup CPU time was 0.0018 s. Each 10,000-frame batch took 0.1542, 0.1397 and 0.1458 CPU seconds. Post-GC Lua heap was 550.9, 551.0 and 551.1 KiB, from 519.5 KiB before the run. All 15 simulated frame connections were released after stop. These numbers are environment-specific and do not measure Roblox, network or GUI load.

V7 versus V8 Roblox CPU, RAM, startup, frame time, memory growth, live connections and sustained multi-account performance are NOT MEASURED. No percentage reduction is claimed. Run the same authorized client, account, window size and graphics settings for both builds before production consideration.

## Reproduction

See [RELEASE-READINESS.md](RELEASE-READINESS.md) for build, emulator, manual validation, migration and rollback steps. No production changes or Phase 6 merge to main were made.
