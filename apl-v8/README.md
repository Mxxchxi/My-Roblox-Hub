## Phase 6.1 development validation

See [PHASE-6.1.md](PHASE-6.1.md) for the local dashboard projection, test commands and operator checklist. Performance remains unmeasured.

# APL V8.0 development — Core and data systems

Phase 5 adds isolated Inventory and Gear snapshots and development-only Firebase transport to the existing systems. Production entry, Loader, Firebase Rules and Dashboard remain untouched.

Phase 6 remains a development build. See [PHASE-6.md](PHASE-6.md) and [RELEASE-READINESS.md](RELEASE-READINESS.md) for integration results, emulator setup and release limitations.

## Build and test

From this directory, run `python tools/build.py` and `python tools/test.py`. Python 3 and Lua 5.4 or Linux liblua 5.4 are required. `python tools/metrics.py` reports lexical source metrics. The generated development bundle retains the filename `dist/AnimePixelLegendsCore.dev.lua` and now exports Core, Play, Summon supporting systems and Data. It returns a factory; it does not start automatically.

## Integration

The game owner can load the bundle through the game's approved module mechanism and call `Entry.new(options)`. Supply numeric `userId`, `parent` (PlayerGui), and optionally approved capabilities. Call `app:start()` and `app:stop()`. No game-specific automation API has been verified or bundled. Without a game bridge, Play is Blocked. This development code never injects input or invokes undocumented executor functions.

The optional `store` supplies plain functions `read(key)`, `write(key, text)`, and `readLegacy(userId)`. Reads return text or nil for missing data, and nil plus an error on failure. Writes return true only on success. The host must isolate storage to development. V8 uses `APL_v8_dev_<userId>_settings_v2`; legacy reads are optional and read-only. JSON encoding comes from Roblox HttpService's local codec. Without a store, changes remain in memory and saves are reported unavailable.

Provide `menuOpen()` returning true for user-owned menus, false when automation may continue, and nil when unknown. It must distinguish the game menus being navigated by an approved integration from menus owned by the user. The default adapter detects Roblox menus and text focus only and otherwise returns unknown. Unknown blocks automation. Optional `allowGraphics=true` permits a quality setting attempt; `setFps(value)` must be an approved capability returning confirmed or requested. No FPS capability is assumed.

## Play bridge

Supply `playBridge` with `approved=true` only when the game provides an authorized integration. Its functions must be synchronous, bounded and must not yield. The bridge owns actual game interaction and must enforce game restrictions. No guessed UI paths, synthetic input or direct remote calls are supplied by this project.

- `observe()` returns a fresh, verified snapshot or nil when unknown. Required fields are `screen` and `battle`. Screens are closed, play, raids, bosses, raidDetail, difficulty, solo, raidConfirm, storyWorlds, storyStages, storyDetail, infinity, rush and worldBoss. Battles are none, raid, story, infinity, bossRush, worldBoss and paused.
- Observed menu fields include `boss`, `difficulty`, `world`, `stage`. Actual battle fields include `battleBoss`, `battleDifficulty`, `battleWorld`, `battleStage`, `battleId` and `speed`. Raid and Story completion of navigation requires matching actual battle target evidence.
- Explicit capabilities and readiness are `canNavigate`, `canReturnPlay`, `returnAvailable`, `rushReady`, `worldReady`, `canSpeed` and `supportedSpeeds` (numeric keys). Missing values do not authorize actions. Rush completion requires `rushResult="completed"` and `rushResultId` matching the previously observed `battleId`.
- Optional `request(name, args, snapshot)` returns `"requested"` only if the game-approved request was submitted. Return any other value for blocked. Submission never confirms success. The next observation must match the expected state. Without this function, Play gives a manual instruction when a known state is available.
- Action names are openPlay, openRaids, viewBosses, selectRaidBoss, openDifficulty, selectDifficulty, backToRaid, playSolo, startRaid, openStory, selectWorld, selectStage, startStory, openInfinity, startInfinity, openBossRush, startBossRush, openWorldBoss, startWorldBoss, backToBattle, setSpeed and returnPlay. Arguments are named in the relevant controller files.

The central scheduler drives Play at 0.5-second intervals using the existing frame connection. A request holds one navigation lease until verified, stopped or timed out. An unconfirmed main action is not retried on unchanged evidence; use Retry main navigation or change the game state manually. Side entry failures defer five minutes, allowing Main Mode to continue. Boss Rush's normal 65-minute cooldown is recorded only after a matching completion result. No side mode interrupts an active battle.

## Summon bridge

The optional `summonBridge` must be supplied by the game owner, with `approved=true`, synchronous bounded `observe()` and `request(quote)` functions. The flag is an integration attestation, not a discovered game API. Without the capability, Summon is blocked and the user must use the game's own interface. No input injection, guessed endpoints or purchase actions are included.

A fresh observation supplies `ready`, `safeToSummon`, `canSummon`, `stateId`, integer `blueGems`, and `offers[Standard|Limited][1|10|50]`. An offer requires `allowed=true`, `requiresConfirmation=false`, `currency="BlueGems"` and a positive integer `cost`. Missing or unverified values block requests. A game that requires a confirmation must be operated manually.

The request receives `id`, `banner`, `size`, `currency`, `cost` and `stateId`. The game integration must enforce the quoted state, price, currency and idempotency key at its boundary, and return `"requested"` only on submission. A subsequent observation must contain a matching `result` with `id`, `banner`, `size`, `currency`, `status`, `spent` and, for completion, `balanceAfter`. Completion also requires a changed state ID. A rejection requires zero spent. A missing or mismatched result remains pending and is never resubmitted automatically.

Automatic requests additionally require a development-only store implementing atomic `compareAndSwap(key, expectedTextOrNil, newText)` returning true only on success. The journal is read back before submission. Ordinary read/write storage alone is insufficient. The journal survives restarts and prevents duplicate submissions across sessions sharing the store. An unresolved journal cannot be cleared from the UI. The integration owner must reconcile it against authoritative game records. Auto Summon defaults OFF. Auto Resume only arms it on a verified settings load when both options are enabled. The central scheduler drives the controller; no additional frame connection is created.

## Supporting systems bridge

Supply an approved game-owner `supportBridge` with `approved=true`, synchronous bounded `observe(group)` and `request(action)`. The integration must enforce permissions, current state, free-only actions, stock limits, material costs and idempotency at the game boundary. No game endpoints or input mechanisms are bundled. Without an approved bridge or atomic development store, requests are blocked.

Groups are `rewards`, `craft`, `eat`, `guild` and `pixelmas`. Each observation must be a fresh table with `ready=true`, `safe=true`, `complete=true` and a stable, game-derived `stateId` string. IDs must use letters, digits, underscores, dots, colons or hyphens. Unknown or incomplete state blocks actions. `safe` must establish that the game allows the operation now without interrupting a battle or a user-owned menu. During an active battle, `nonNavigating=true` is additionally required. Such requests release navigation ownership immediately after submission.

- Rewards and Guild use `offers` arrays. Each offer has a unique claim-instance `id`, `category`, `available=true`, `free=true`, and `requiresConfirmation=false`. Reward categories are daily, quest, achievement and vip. Guild categories are quest and board, with board `hours` of 24, 8, 4 or 1. IDs must identify a specific availability instance, not a reusable button.
- Pixelmas uses `available=true` and claim offers with `category="claim"`. An authoritative `ended=true` and state ID stops polling for the session. No raid or quest actions exist.
- Craft uses `food`, integer `stock`, `ingredients` quantities and a `recipe` with `allowed=true`, `requiresConfirmation=false`, `currency="Materials"`, positive `output`, `maxBatch` and a nonempty `ingredients` map of per-batch quantities. The controller caps batches by both stock and materials. A stock limit of zero blocks crafting.
- Eat uses `food`, integer `stock`, `maxEat`, `eatAllowed=true` and `requiresConfirmation=false`. It requires the configured quantity to be available.

A request contains `id`, `group`, `name`, `target`, `quantity` and `beforeState`. Return `"requested"` on submission. A later observation must contain `result` with matching id, name, target and quantity, `paid=false`, and status completed with a changed state ID, or rejected with `applied=0`. Unknown outcomes remain in the development journal until verified. Confirmed claim instances are suppressed while still listed. The bridge must enforce idempotency across sessions. No paid purchases are supported.

The existing scheduler drives the controller. Main Play and manual mode take priority. Guild failures defer five minutes, successful empty checks use 120 minutes by default, and Board priority is 24h, 8h, 4h, 1h. Food craft and eat have separate persisted due times using the configured 290-minute default. Rewards default to 300 minutes and Pixelmas checks to 15 minutes. Settings are isolated to V8. See [PHASE-4.md](PHASE-4.md).

## Data bridge and development transport

Supply `dataBridge` with `approved=true` and synchronous, bounded `inventoryReader()` and `gearReader()` functions from an authorized integration. Each must return fresh, complete game evidence with `complete=true`, `account` equal to the local player name and `userId` as the local player's numeric ID string. Inventory supplies an `items` map with all 14 exact names listed in `src/data/schema.lua`. Each value is a verified nonnegative integer or a table with `qty` and optional `icon`, `rarity`. Missing is unknown, not zero. Gear supplies `count` and a dense `rows` array of matching length. Rows support `item`, `icon`, `rarity`, `rank`, `pct`, `level`, `kind`, `uid` when known. At least a name or asset is required. Asset IDs must be verified strings, optionally with legacy atlas offsets. Do not fabricate UIDs. Anonymous duplicate rows are preserved as a multiset.

The isolated store must implement atomic `compareAndSwap` and readback as described above. Data uses a separate per-user development key. Supply `firebaseTransport={development=true, mode="mock", request=...}` or `mode="emulator"` with loopback `url`, a development `namespace`, and a `token(refresh)` function. The request callback receives method, URL, body and contentType and returns a response with numeric status. Explicit `tokenExpired=true` on an emulator 401 permits one refresh. Other 401/403 responses block retry. The callback must be bounded, synchronous and trusted; do not log URLs or tokens. The adapter accepts no production endpoint. A development transport flag is not proof of server isolation, so configure the mock or local emulator independently.

The legacy patch uses account seen, items and the gear JSON string plus inventory history slots. No loadout, pet, beast or trade fields are written. Existing dashboard image mapping and other fields remain untouched. See [PHASE-5.md](PHASE-5.md) for verification and limitations.

## Files

`src/core/` contains shared foundation modules. `src/play/` contains protocol, Raid, Story, Infinity, Boss Rush, World Boss, battle controls and the controller. `src/data/` contains snapshot and sync logic; `src/ui/` contains the dark view. `src/adapters/` contains the explicit host adapter. See [PHASE-2.md](PHASE-2.md), [PHASE-3.md](PHASE-3.md) and [PHASE-4.md](PHASE-4.md) for verification and limitations.

## Runtime validation

Phase 2.1 provides a separate Studio-only validation panel and manual game worksheet under [validation/PLAYTEST.md](validation/PLAYTEST.md). See [validation/BRIDGE-AUDIT.md](validation/BRIDGE-AUDIT.md) for the bridge findings and runtime limitations. The panel does not issue game commands or turn mock results into runtime passes.
