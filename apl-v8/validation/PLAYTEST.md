# Phase 2.1 Runtime Validation

## Scope and evidence

The Phase 2 application remains `8.0.0-phase2`. This kit is separate from the application bundle and does not issue game commands. No Roblox runtime or approved Anime Pixel Legends bridge was available during preparation. All runtime outcomes are therefore **INCONCLUSIVE** or **BLOCKED** until a person performs the tests.

The validation panel runs only in a Studio client. Use it in a place you own or are authorized to test. Studio tests of a separate place do not establish behavior in Anime Pixel Legends. For the published game, use its normal UI and the manual worksheet. Do not inject code into the game or bypass restrictions.

## Studio setup

1. In an authorized Studio test place, create two ModuleScripts in ReplicatedStorage named `APLCoreDev` and `RuntimeValidation`. Set their Source to the contents of `dist/AnimePixelLegendsCore.dev.lua` and `validation/RuntimeValidation.lua` respectively.
2. Add a LocalScript in StarterPlayerScripts. Require the modules and create the app with the local player's PlayerGui. The following example is for an otherwise empty owned test place. It has no game bridge or persistent store.

```lua
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local Entry = require(ReplicatedStorage:WaitForChild("APLCoreDev"))
local Validation = require(ReplicatedStorage:WaitForChild("RuntimeValidation"))
local app = Entry.new({
    userId = "1", -- isolated Studio test key; no production store
    parent = gui,
    menuOpen = function() return false end, -- empty test place only
})
assert(app:start())
local panel = Validation.mount(gui, app)
-- When ending the test, call panel.close() and app:stop().
```

3. Use Test (F5) in Studio. Check the client Output and UI. Use Snapshot to capture the current in-memory state and Report to select the JSON for copying. Enter the actual observation or reason before selecting a result. Close the panel when finished and stop the app. Studio Stop also ends the session. Settings persistence requires an explicitly supplied development store; the example does not test persistence across sessions.
4. For menu-close timing, supply the owned game's real menu state through `menuOpen`; the constant above cannot validate menu transitions. For Play testing, supply an approved game integration and read-only `observe` to `Validation.mount(gui, app, observe)` only if the game owner provides it. Do not substitute simulated observations for game evidence. Without a bridge, Play is Blocked.

Roblox Studio testing modes are documented at https://create.roblox.com/docs/studio/testing-modes . Studio is not a means to access another developer's game source.

## Published game manual checks

Use the normal Roblox client. Record the game build/date, device, steps, actual result and whether the observation was manual. Fill in `manual-game-worksheet.md`. The game UI path can be tested manually. This alone does not verify V8's bridge or its automated navigation. Do not mark bridge integration PASS without a supported integration and observed matching game state.

For PLAY regression, distinguish (a) manual PLAY cannot open, (b) manual PLAY opens but no approved bridge exists, and (c) the game opens but the observer cannot identify the destination. Record the visible panel and actual battle separately. Do not infer entry from a request log.

## Result definitions

- PASS requires an actual observation and a description of the tested behavior.
- FAIL requires an observed discrepancy and evidence.
- BLOCKED means a required permission, bridge, feature or environment is unavailable.
- INCONCLUSIVE means not run, incomplete or insufficient evidence.

The panel records operator attestations, not independent proof. A snapshot is supporting evidence and never marks a case PASS. Mock sessions cannot record PASS or FAIL. Reports remain in memory until copied; no network or production writes occur.
