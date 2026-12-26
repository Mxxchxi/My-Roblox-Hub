# Phase 6.1 — development only

Baseline 641c24b2b9c0b852c6385815c62029a94a1e9b3b on apl-v8-rebuild.
Version 8.0.0-phase6.1-dev. Production, main, Loader and deployed rules remain untouched.

## Dashboard and data

The V7 worker exposes account name, seen, items and the gear JSON string. V7 stores selected Main Mode in the __pm__<UserId> sidecar as JSON with account, mode, boss, difficulty, stage, world and auto. The development projection joins by exact account name, excludes sidecars from account rows and accepts only Raid, Story, Infinity and OFF. Side modes never become the main mode. A missing or invalid selection is unknown. V8 sends this sidecar only when explicitly enabled with a development transport and verified settings.

V7 __gd__ ledgers contain observed signed changes, observation intervals and event IDs. V8 stores bounded verified snapshot counts in __v8g__<UserId>, without inventing drop events. The projection computes positive observed changes over a five-hour window ending at the latest scan, suppresses ambiguous replacements and rejects duplicate or invalid samples. Gaps over 30 minutes reset V8 coverage. An incomplete window is partial, and stale scans are marked stale. A rate is shown only for full coverage; changes across the window boundary are uncertain. A snapshot cannot establish whether a gain came from a drop, trade or another source. Confirmed drop rate remains unavailable without authoritative drop events. The existing V7 worker does not expose these fields and is unchanged. The local development projection is not a production rollout. Production integration requires a separately approved worker change and schema/security review.

## Development build

Run from apl-v8:

    python3 tools/build.py
    python3 tools/manifest.py
    python3 tools/audit.py
    python3 tools/test.py
    node --test validation/dashboard/projection.test.mjs
    node validation/dashboard-compat.mjs /path/to/checkout/Dashboard/worker.mjs
    node --test /path/to/checkout/Dashboard/worker.test.mjs
    node validation/dashboard/server.mjs

Open http://127.0.0.1:8787 for the clearly labeled synthetic fixture. The server binds to loopback. For an independently authorized local emulator, set FIREBASE_DATABASE_EMULATOR_HOST=127.0.0.1:9000 and APL_DEV_READER_TOKEN to a local demo reader token, then run the server with --emulator. The emulator namespace is fixed to demo-apl-v8-default-rtdb. Do not use production credentials. The Lua development bundle is dist/AnimePixelLegendsCore.dev.lua; its SHA-256 is in dist/version-manifest.json. The Git commit containing this bundle is the release identifier. No production Loader changes are required.

Use only an authorized Roblox development environment with supplied approved bridges and development storage. The bundle returns the app factory; without bridges, game actions remain BLOCKED. Enable modeSync only with an explicit development transport and verified local player identity. Firebase adapter accepts mock or loopback demo emulator transports only. Settings use APL_v8_dev_ keys; back up existing settings before migration. V7 settings remain unchanged. Start, stop, restart and verify one frame connection, no active navigation lease after stop, Manual pause/resume, saved settings and no duplicate workers. Check each Play, Summon and supporting action manually when no approved bridge is available. Do not interpret a request as completion.

## Emulator

The included validation/firebase suite targets the local demo project only. Install its pinned dependencies, review firebase.json and rules, and run in an authorized isolated environment:

    cd validation/firebase
    npm install
    firebase emulators:exec --only database --project demo-apl-v8 "node --test emulator.test.mjs"

The automated review blocked the emulator startup in this session due to a possible public Firebase connection. New emulator cases remain unverified. The earlier 7/7 is the previous phase result. No production writes were authorized or attempted by the test payloads.

## Operator validation checklist

1. Check out apl-v8-rebuild at the reported commit and verify the bundle SHA-256 against dist/version-manifest.json. Keep the production Loader and settings untouched.
2. Run the offline commands above. Open the loopback development dashboard and verify Raid, Story and OFF in the synthetic fixture; the projection tests also cover Infinity and side modes. Select a valid local demo emulator only after an isolated environment is approved.
3. In an owned or authorized Roblox Studio test place, follow validation/PLAYTEST.md. Load the development bundle as a ModuleScript, supply a development-only store and approved bridges if available. Verify UI navigation, selection persistence across restart, minimize/restore, Manual pause/extend/resume, and stop/start cleanup. Without a bridge, record BLOCKED for actual game actions.
4. With an approved game integration, change Raid boss and difficulty, Story world/stage, Infinity and OFF. Confirm mode selection independently of Boss Rush or World Boss. Observe scan and sync timestamps and compare actual inventories. Verify a failed scan retains prior data. Capture only sanitized logs, version and account identifiers.
5. For five-hour coverage, collect continuous verified samples or use the synthetic tests. A partial window must show no five-hour rate. For an actual drop rate, obtain authoritative drop events from the game; net inventory changes alone cannot establish their cause.
6. Follow PERFORMANCE-VALIDATION.md for one-account and multi-account measurements. Record PASS, FAIL, BLOCKED or INCONCLUSIVE with evidence for each case. Never treat a request log or a mock as proof of game entry.
