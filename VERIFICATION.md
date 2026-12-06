# Verification report

Checked on 5 December 2026. Tools were downloaded as portable official binaries into the build workspace; they are not required to open the delivered place and are not included in this project.

| Check | Result |
| --- | --- |
| Actual economy/rules unit tests | **17 passed**, official Luau 0.749 CLI |
| Actual server script with mocked Roblox services | **14 passed**, official Luau 0.749 CLI |
| Town progression unit tests | **8 passed**, official Luau 0.749 CLI |
| Type analysis of four pure shared modules and unit tests | **Passed**, no diagnostics |
| Compilation of all seven game source files | **Passed**, Luau compiler |
| Rojo project build | **Passed**, Rojo 7.7.1 produced `RiftHarvest.rbxlx` |
| Project JSON and built place XML | **Parsed successfully** |
| Embedded script classes, names, and content | **All seven match source files** |
| Original Studio playthrough | **User reported working** |
| Version 2 HUD, town repairs, and bridge playthrough | **Not run; pending** |
| Two-client replication and simultaneous prompt use in Studio | **Not run; pending** |
| Phone rendering, touch controls, and controller navigation | **Not run; pending** |

The server fixture executes `src/server/Main.server.luau` itself against simplified services. It does not duplicate its transaction logic. Checks cover malformed/unknown requests, registered targets outside range, dead characters, cooldowns across nodes and prompt/remote routes, two players competing for the last unit, distant selling/buying, server prices and affordability, player isolation, node recharge timing, pulse rewards, and session cleanup.

The fixture substitutes Roblox objects and world construction. It cannot validate real engine APIs, rendering, physics, ProximityPrompt delivery, character spawning, network replication, or UI layout. Use `TESTING.md` for those acceptance checks. The place is a built starter prototype, not a Studio-certified release.

Persistent saving is deliberately outside this MVP. No DataStore APIs are called. Personal balances reset on leaving; town repairs persist for this server only. A new server or stopped test resets the town. The prototype validates server-owned economy actions but does not include a complete movement/teleport anti-cheat strategy.

Version 2 adds cooperative town progress, visible public works, a bridge unlock, and compact side feedback. Additional checks cover threshold carryover, invalid contributions, completion caps, server isolation, sale-only progress, duplicate sales, synchronized player snapshots, fabricated amounts, and the shared town surviving a personal rejoin. New engine/UI behavior remains unverified until a Studio playtest.
