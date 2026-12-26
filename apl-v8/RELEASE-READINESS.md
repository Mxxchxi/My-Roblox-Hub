# Release readiness — APL V8

**Phase 6.1 decision: DEVELOPMENT ONLY — no RC or production promotion.**

Version 8.0.0-phase6.1-dev, branch apl-v8-rebuild. Baseline 641c24b2b9c0b852c6385815c62029a94a1e9b3b.

- Main Mode: development projection and V7 worker response mapping tested with synthetic data. Production worker still lacks mode projection and sidecar filtering. Production integration is blocked pending separate approval.
- Gear rate: five-hour observed increases and coverage checks implemented in development. Confirmed drop attribution remains unavailable without authoritative drop events. Partial or stale coverage is displayed explicitly.
- Tests: 141 Lua regression/integration checks and 9 existing worker tests passed. Previous phase reported 7 emulator cases, giving the historical 157. Phase 6.1 adds 16 Lua checks and 9 projection tests passed. Emulator startup was blocked by automatic approval review due to a possible public Firebase connection; the 2 new emulator tests and the 7 existing cases were not rerun here.
- Roblox runtime: BLOCKED without an authorized game bridge and test session. UI lifecycle, live gameplay and multi-account behavior remain unverified. Performance: NOT MEASURED. See PERFORMANCE-VALIDATION.md.
- Settings migration: development keys only, no changes to V7 files. Review migration before enabling any bridge. See PHASE-6.1.md.
- Rollback: stop the development bundle and restore the previous branch build and backed-up development settings. Do not modify production data or rules.

The following acceptance matrix describes the previous phase and its test layers.

**Decision: DEVELOPMENT ONLY.** Roblox runtime and production data compatibility are unverified. Do not promote to `8.0.0-rc1` or change the production Loader.

## Acceptance matrix

PASS below means source review or an automated mock test in the indicated layer. It does not mean the game ran. Runtime BLOCKED means no authorized game bridge/session was available.

| Function | Source | Mock / integration | Emulator | Roblox |
|---|---|---|---|---|
| Raid | PASS | PASS | — | BLOCKED |
| Story | PASS | PASS | — | BLOCKED |
| Infinity | PASS | PASS | — | BLOCKED |
| Boss Rush | PASS | PASS | — | BLOCKED |
| World Boss | PASS | PASS | — | BLOCKED |
| Back to Battle | PASS | PASS | — | BLOCKED |
| Battle Speed | PASS | PASS | — | BLOCKED |
| Summon Standard / Limited | PASS | PASS | — | BLOCKED |
| Auto Resume | PASS | PASS | — | BLOCKED |
| Auto Rewards | PASS | PASS | — | BLOCKED |
| Auto VIP EXP | PASS | PASS | — | BLOCKED |
| Auto Craft | PASS | PASS | — | BLOCKED |
| Auto Eat | PASS | PASS | — | BLOCKED |
| Guild Quests | PASS | PASS | — | BLOCKED |
| Guild Board | PASS | PASS | — | BLOCKED |
| Pixelmas Claim | PASS | PASS | — | BLOCKED |
| Inventory Scanner | PASS | PASS | PASS | BLOCKED |
| Gear Scanner | PASS | PASS | PASS | BLOCKED |
| Firebase Sync | PASS | PASS | PASS | BLOCKED |
| Graphics / FPS | PASS | PASS | — | INCONCLUSIVE |
| Manual Mode | PASS | PASS | — | INCONCLUSIVE |
| Save Settings | PASS | PASS | — | INCONCLUSIVE |
| Navigation / Recovery | PASS | PASS | — | BLOCKED |
| Log | PASS | PASS | — | INCONCLUSIVE |
| Minimize / Restore | PASS | PASS | — | INCONCLUSIVE |

The emulator covers payload and rules, not the game readers or live Firebase transport. Source PASS means implementation and relevant tests were inspected. UI rendering, real FPS controls and actual game results require an authorized Roblox session. See [PHASE-6.md](PHASE-6.md) for the separate test results.

## Build and tests

From `apl-v8/`, with Python 3 and Lua 5.4 or liblua 5.4:

```sh
python tools/build.py
python tools/manifest.py
python tools/audit.py
python tools/test.py
python tools/metrics.py
python tools/run_lua.py validation/bench_idle.lua
```

The development bundle returns a factory and does not start itself. The manifest records source and bundle hashes. The host must provide approved game capabilities and isolated development storage. No production entry point is installed.

For the isolated emulator, install Node.js, Java and the development dependencies. The Firebase CLI may download the emulator JAR on first use.

```sh
cd validation/firebase
npm install
./node_modules/.bin/firebase emulators:exec --only database --project demo-apl-v8 "node --test emulator.test.mjs"
```

The test uses only `127.0.0.1:9000`, the demo namespace and synthetic records. Never substitute a production project or credentials. The fixture rules are local copies. Stop the emulator after the command. Run the worker compatibility check from `apl-v8/` with the checked-out worker path.

```sh
node validation/dashboard-compat.mjs ../Dashboard/worker.mjs
```

## Settings migration

V8 uses per-user `APL_v8_dev_<userId>_settings_v2` storage. Supply an isolated store and optional read-only `readLegacy`. Migration copies validated allowed settings from the V7 string. It does not copy credentials, retired features or pending actions. A corrupt or future V8 schema blocks writes. Verify readback and selected mode, boss, difficulty, food, cooldowns and manual settings before enabling automation. Do not modify V7 settings.

## Runtime validation

Use an owned or explicitly authorized game test environment. Obtain the game owner's approved bridge and storage contract before attempting automated actions. Without it, keep the relevant module BLOCKED and use the game's normal UI manually. Follow [validation/PLAYTEST.md](validation/PLAYTEST.md). Record actual PLAY → Raids → View Bosses → Twin Devils → Difficulty → Play Solo → Start Raid → IN RAID evidence. Verify side-mode failure releases ownership, manual pause/resume and cleanup, then validate actual inventory and gear against the game. Check at least three isolated sync cycles. Never infer success from a request or a mock.

## Production migration plan

After separate approval, first resolve all blocked core runtime checks and verify the live Dashboard contract, including Main Mode and five-hour rate display. Back up the production source, settings and data through authorized mechanisms. Stage the verified build with an isolated account and a non-production database; verify schema and permissions. Review the migration diff and obtain explicit approval before changing any production entry point. Roll out gradually with monitoring of errors, sync timestamps and inventory accuracy. No production changes are authorized by this document.

## Rollback plan

Stop the V8 process and release owned connections. If a future approved rollout fails, restore the previously approved production entry point and its settings backup. Preserve database history and pending evidence. Do not overwrite newer account data with an old snapshot. Verify the prior build and sync independently before resuming.

## Known issues

No approved game-specific bridge or real Roblox session has been validated. Actual game UI rendering, FPS control, memory leaks and 15-account load are unmeasured. The repository worker does not expose Main Mode or dedicated drop-rate fields and reads only 13 history entries per selected account. Live deployment may differ. The emulator validates the copied rules and synthetic data only. Production release remains blocked.
