# APL V8.0 Phase 2 — Play System

Version `8.0.0-phase2`. Development branch `apl-v8-rebuild` only. Production Loader, main, Firebase rules and Dashboard are unchanged. No Phase 3 modules are included.

## Implementation

The Play controller uses the existing central scheduler and navigation ownership. Raid, Story and Infinity are mutually exclusive settings. Boss Rush and World Boss are side modes and require explicit readiness and an idle battle state. Back to Battle requires an observed paused battle and explicit availability. Battle Speed requires a supported speed and confirms the actual speed. Settings preserve main mode, boss, difficulty and story selection. Side failure deferrals are persisted in the isolated V8 settings.

The Play page exposes settings, observed battle, task, request status, cooldowns and error reason. The existing dark theme, manual controls and minimize behavior remain. No Element Rush or DPS Dummy code is imported.

## PLAY regression review

The V7.9.83 backup has `playOpener` at line 5524, `rewardPress` at 5065, `rushPress` at 5493, `playTarget` at 5612 and `raidStep` at 7575. The opener resolves HUD controls and uses signal dispatch in the legacy press path. Dispatch alone does not establish that the destination opened. The old signal-dispatch mechanism is not part of this rebuild. The new bridge separates submitted requests from fresh observed evidence and blocks when no approved capability is available. The historical V7.9.73 runtime log demonstrates a past success, but does not establish a currently supported API.

## Source metrics

| Metric | Phase 1 | Phase 2 |
|---|---:|---:|
| Active Lua files / modules | 13 | 21 |
| Lines | 658 | 1,074 |
| Bytes | 27,891 | 48,608 |
| Function declarations and expressions | 85 | 134 |
| Connection call sites | 2 | 2 |
| task.spawn/defer/delay sites | 0 | 0 |

Counts use the lexical metric tool on `src/` only. Generated bundle, tests, tools and historical backup are excluded. Connection sites are not runtime connection counts.

## Verification

| Area | Mock / source | Roblox runtime |
|---|---|---|
| Raid, including boss and difficulty evidence | PASS | BLOCKED |
| Story world and stage | PASS | BLOCKED |
| Infinity exclusivity | PASS | BLOCKED |
| Boss Rush completion and retry separation | PASS | BLOCKED |
| World Boss readiness and retry | PASS | BLOCKED |
| Battle Speed and Back to Battle | PASS | BLOCKED |
| Manual Mode and ownership | PASS | INCONCLUSIVE |
| Cleanup and lifecycle | PASS | INCONCLUSIVE |
| Core regression | PASS, 15 tests | INCONCLUSIVE |

21 Play tests and 15 Core tests pass under Lua 5.4. The build checks module reachability and cycles. These tests use a simulated bridge. No Roblox game session or approved game bridge was available. Actual PLAY → Raids → View Bosses → boss → Difficulty → Play Solo → Start Raid → IN RAID remains unverified. UI rendering, real game status and multi-account resource use require an authorized runtime test. The bridge contract is documented in README.md. Missing capabilities remain Blocked, with no synthetic input fallback.
