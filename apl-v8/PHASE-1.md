# APL V8.0 Phase 1 — Core Foundation

Development branch `apl-v8-rebuild` only. Version `8.0.0-phase1`. Production entry, Loader, Dashboard, Firebase rules and data are unchanged. The V7.9.83 backup remains in `docs/apl-v8/backup/`.

## Scope

Implemented configuration and validation, isolated settings and V7 read-only migration, lifecycle ownership, one central frame connection and scheduler, manual mode, navigation ownership, bounded logs, graphics capability handling, dark UI and minimize/restore. Play and supporting modules have not been implemented. The sidebar labels reserve their future locations.

## Source metrics

| Metric | V7.9.83 original | V8 active source |
|---|---:|---:|
| Lua source files | 1 | 13 |
| Lines | 9,374 | 658 |
| Bytes | 475,181 | 27,891 |
| Function declarations/expressions | 439 | 85 |
| Static require sites | 0 | 13 |
| Connection call sites | 84 | 2 |
| task.spawn/defer/delay call sites | 3 | 0 |

Metrics compare the original game script with the Phase 1 source under `src/`. The generated bundle, tests, tools and historical backup are excluded. Function and call-site counts are lexical counts, not live runtime counts. UI connection helpers create multiple owned connections at runtime. The V8 scheduler is driven by one host frame connection and creates no independent worker. Use `tools/metrics.py <baseline.lua>` to reproduce the comparison.

## Removed from active V8

All 16 requested feature groups are absent from the V8 source, scheduler and UI. The old production source and backup remain intact. Shared concepts are retained only as core interfaces or reserved settings for selected future modules.

| Removed feature | Shared responsibility retained |
|---|---|
| Element Rush | Navigation ownership |
| DPS Dummy | None |
| Pity Monitor | Summon safety must be verified in Phase 3; no pity implementation is carried over |
| Discord Secret Alert | None |
| Auto Codes | None |
| Guild Boss | Shared guild navigation for future Quests/Board |
| Pixelmas Raid | Claim-only settings |
| Pixelmas Quests | Claim-only settings |
| Crests | Inventory identity concepts reserved for future data work |
| Level Up Review | None |
| Awaken Review | None |
| Equipped Team | Gear identity handling to be designed in Phase 5 |
| Pet / Beast | None |
| Trade Metadata | Inventory snapshot ownership to be designed in Phase 5 |
| Overview | Settings and Log pages |
| Theme Selector | Single fixed dark palette |

No original feature implementation is copied into V8. In particular, no retired timers, workers, event handlers or settings are imported. No game data or Firebase fields are deleted. The 25 selected features are the target scope for Phases 1–5, and are not all implemented in Phase 1.

## Settings and lifecycle

V8 uses a separate per-user key `APL_v8_dev_<userId>_settings_v2`. Migration reads an explicitly supplied V7 string and copies only allowlisted retained preferences. Legacy settings are never written. Unknown/corrupt V8 schema blocks writes. Failed writes or readback mismatches retain pending changes. Production storage is never connected by default.

Manual mode defaults to 5 minutes, extension adds 5 minutes, and menu close starts a 3-second idle delay. Unknown game menu state stays blocked. Navigation leases require matching evidence and are released on stop or manual pause. The scheduler does not catch up in bursts and disables failed tasks. Graphics and FPS report unsupported unless an approved host capability is provided.

## Verification

- PASS: 15 host-independent Lua 5.4 tests, including migration, invalid settings, write failures, ownership, scheduler, manual timing, lifecycle and bundle loading.
- PASS: static module graph, cycle and reachability checks during build; Lua syntax checked for all source and bundle with liblua 5.4.
- INCONCLUSIVE: Roblox UI rendering, actual game menu detection, graphics/FPS support and multi-account CPU/RAM measurements require authorized runtime testing.
- BLOCKED for this phase: Play, supporting modules, Firebase sync and Dashboard integration. No production writes or runtime success claims.

## Next phase

Review Phase 1 before approving Phase 2. Play integration requires a game-approved interface or manual confirmation where none exists.
