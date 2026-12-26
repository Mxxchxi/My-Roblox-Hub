# Bridge audit — Phase 2.1

## Repository findings

`src/adapters/roblox.lua` passes the caller's `playBridge` through to the host. It does not implement an Anime Pixel Legends observer or request API. `src/play/protocol.lua` validates the shape of a snapshot; `src/play/controller.lua` requires observation and holds an owned navigation lease for a submitted request. Missing observation is Blocked. A request returning `requested` is not confirmation. The controller checks the next observed state.

Without a game-provided bridge, the controllers and UI can be exercised in an owned Studio test place, and the normal game UI can be checked manually. The actual game-specific observation and authorized request capabilities remain unverified. The existing mock tests exercise controller logic only.

The V7.9.83 backup uses `firesignal` in its press path and resolves HUD buttons. That mechanism was not ported. Its historical success does not establish an approved current interface. No game UI path, remote endpoint or input injection is assumed.

## Public sources

- The [official experience page](https://www.roblox.com/games/127888232241302/Anime-Pixel-Legends) describes game features. No integration contract was found on that page.
- [Roblox support](https://en.help.roblox.com/hc/en-us/articles/56300668614548-Third-Party-Programs-and-Your-Roblox-Account) describes risks and restrictions for third-party programs that play games for users.
- [Studio testing modes](https://create.roblox.com/docs/studio/testing-modes) supports testing a developer's own experience. General Roblox client/server APIs do not grant permission to control another experience.

This is a limited public-source review. It cannot establish that the developer has no private authorized interface. A game-owner-provided integration and permission reference are needed to verify one.

## Validation status

| Area | Source / mock evidence | Runtime |
|---|---|---|
| Core Foundation | 15 existing tests | INCONCLUSIVE |
| UI and Settings | Source reviewed | INCONCLUSIVE |
| Manual Mode / ownership | Existing tests | INCONCLUSIVE |
| Raid / PLAY | Simulated transitions only | BLOCKED for scripted entry |
| Story | Simulated transitions only | BLOCKED |
| Infinity | Simulated transitions only | BLOCKED |
| Boss Rush | Simulated readiness and cooldown | BLOCKED |
| World Boss | Simulated readiness | BLOCKED |
| Battle Speed | Simulated capability checks | BLOCKED |
| Cleanup | Simulated lifecycle | INCONCLUSIVE |

No Roblox session was run during this audit. Run the steps in PLAYTEST.md and retain actual evidence before changing runtime outcomes. No production files or data are changed.
