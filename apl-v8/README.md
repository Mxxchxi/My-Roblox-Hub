# APL V8.0 development — Phase 1

This directory is isolated from the production entry point. It contains the Core Foundation only. No game automation, Firebase writes or production UI integration is included.

## Build and test

Run from this directory with Python 3 and Lua 5.4 (or liblua 5.4 on Linux).

```sh
python tools/build.py
python tools/test.py
python tools/metrics.py
```

The build produces `dist/AnimePixelLegendsCore.dev.lua`. It returns a factory. The build checks the static module graph for cycles and unreachable modules. Lua tests cover the core using injected host capabilities. Roblox UI and game behavior require separate authorized runtime verification.

## Integration

The game owner can integrate the bundle in a permitted client environment. Obtain the returned module through the game's approved module loading mechanism. Call `Entry.new` with a numeric user ID, the player's PlayerGui as `parent`, and optional approved capabilities. Then call `app:start()` and `app:stop()` for lifecycle control. A second start is rejected until stopped.

Optional `store` provides plain functions `read(key)`, `write(key, text)`, and `readLegacy(userId)`. Reads return text or nil for a missing record, and return nil plus an error on failure. Writes return true only on success. The host must isolate this store to development. The adapter supplies JSON encoding. Without a store, settings stay in memory and saving is reported unavailable. Legacy access is read-only and must be explicitly provided. The V8 key is `APL_v8_dev_<userId>_settings_v2`.

Provide `menuOpen()` returning true, false, or nil when game UI state is unknown. The default adapter detects Roblox menus and focused text fields only; it returns unknown otherwise. Unknown state blocks future automation. `allowGraphics=true` permits an attempt to set and read back Roblox quality. Optional `setFps(value)` must use a game-approved capability and return `confirmed` or `requested`. No FPS API is assumed. No input injection or network endpoints are used.

Only Settings and Log are operational in Phase 1. Other sidebar entries reserve the agreed layout and report their unimplemented state. Manual timer and minimize state are shared by both views. Copy Log selects the log text for the user to copy using the platform shortcut.

## Source layout

- `src/core/` contains configuration, migration, settings, lifecycle, scheduler, manual state, navigation ownership, logging and graphics capabilities.
- `src/ui/` contains the single dark Roblox view.
- `src/adapters/` contains the explicit Roblox host adapter.
- `src/app.lua` and `src/entry.lua` compose the core and expose the factory.
- `tests/` contains host-independent tests.
- `tools/` contains build, test and lexical metric tools.
