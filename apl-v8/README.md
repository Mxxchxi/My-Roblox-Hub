# APL V8.0 development — Core and Play

Phase 2 adds Play controllers to the isolated development source. Production entry, Loader, Firebase and Dashboard remain untouched. No Summon, Food, Rewards, Guild or Firebase implementation is included.

## Build and test

From this directory, run `python tools/build.py` and `python tools/test.py`. Python 3 and Lua 5.4 or Linux liblua 5.4 are required. `python tools/metrics.py` reports lexical source metrics. The generated development bundle retains the filename `dist/AnimePixelLegendsCore.dev.lua` and now exports Core and Play. It returns a factory; it does not start automatically.

## Integration

The game owner can load the bundle through the game's approved module mechanism and call `Entry.new(options)`. Supply numeric `userId`, `parent` (PlayerGui), and optionally approved capabilities. Call `app:start()` and `app:stop()`. No game-specific automation API has been verified or bundled. Without a game bridge, Play is Blocked. This development code never injects input or invokes undocumented executor functions.

The optional `store` supplies plain functions `read(key)`, `write(key, text)`, and `readLegacy(userId)`. Reads return text or nil for missing data, and nil plus an error on failure. Writes return true only on success. The host must isolate storage to development. V8 uses `APL_v8_dev_<userId>_settings_v2`; legacy reads are optional and read-only. JSON encoding comes from Roblox HttpService's local codec. Without a store, changes remain in memory and saves are reported unavailable.

Provide `menuOpen()` returning true for user-owned menus, false when automation may continue, and nil when unknown. It must distinguish the game menus being navigated by an approved integration from menus owned by the user. The default adapter detects Roblox menus and text focus only and otherwise returns unknown. Unknown blocks automation. Optional `allowGraphics=true` permits a quality setting attempt; `setFps(value)` must be an approved capability returning confirmed or requested. No FPS capability is assumed.

## Play bridge

Supply `playBridge` only when the game provides an authorized integration. Its functions must be synchronous, bounded and must not yield. The bridge owns actual game interaction and must enforce game restrictions. No guessed UI paths, synthetic input or direct remote calls are supplied by this project.

- `observe()` returns a fresh, verified snapshot or nil when unknown. Required fields are `screen` and `battle`. Screens are closed, play, raids, bosses, raidDetail, difficulty, solo, raidConfirm, storyWorlds, storyStages, storyDetail, infinity, rush and worldBoss. Battles are none, raid, story, infinity, bossRush, worldBoss and paused.
- Observed menu fields include `boss`, `difficulty`, `world`, `stage`. Actual battle fields include `battleBoss`, `battleDifficulty`, `battleWorld`, `battleStage`, `battleId` and `speed`. Raid and Story completion of navigation requires matching actual battle target evidence.
- Explicit capabilities and readiness are `canNavigate`, `canReturnPlay`, `returnAvailable`, `rushReady`, `worldReady`, `canSpeed` and `supportedSpeeds` (numeric keys). Missing values do not authorize actions. Rush completion requires `rushResult="completed"` and `rushResultId` matching the previously observed `battleId`.
- Optional `request(name, args, snapshot)` returns `"requested"` only if the game-approved request was submitted. Return any other value for blocked. Submission never confirms success. The next observation must match the expected state. Without this function, Play gives a manual instruction when a known state is available.
- Action names are openPlay, openRaids, viewBosses, selectRaidBoss, openDifficulty, selectDifficulty, backToRaid, playSolo, startRaid, openStory, selectWorld, selectStage, startStory, openInfinity, startInfinity, openBossRush, startBossRush, openWorldBoss, startWorldBoss, backToBattle, setSpeed and returnPlay. Arguments are named in the relevant controller files.

The central scheduler drives Play at 0.5-second intervals using the existing frame connection. A request holds one navigation lease until verified, stopped or timed out. An unconfirmed main action is not retried on unchanged evidence; use Retry main navigation or change the game state manually. Side entry failures defer five minutes, allowing Main Mode to continue. Boss Rush's normal 65-minute cooldown is recorded only after a matching completion result. No side mode interrupts an active battle.

## Files

`src/core/` contains shared foundation modules. `src/play/` contains protocol, Raid, Story, Infinity, Boss Rush, World Boss, battle controls and the controller. `src/ui/` contains the dark view. `src/adapters/` contains the explicit host adapter. See [PHASE-2.md](PHASE-2.md) for verification and limitations.

## Runtime validation

Phase 2.1 provides a separate Studio-only validation panel and manual game worksheet under [validation/PLAYTEST.md](validation/PLAYTEST.md). See [validation/BRIDGE-AUDIT.md](validation/BRIDGE-AUDIT.md) for the bridge findings and runtime limitations. The panel does not issue game commands or turn mock results into runtime passes.
