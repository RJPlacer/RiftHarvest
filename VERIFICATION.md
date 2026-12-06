# RiftHarvest verification — 6 December 2026

## Tool verification

Studio 0.749.0.7491426, Blender 5.3.0, VS Code 1.149.0 and Git 2.47.1.windows.1 are installed. Rojo 7.7.1 and Luau 0.749 were reused. Portable Rokit 1.2.0, StyLua 2.6.0, Selene 0.33.0 and Luau LSP 1.70.1 were added. Rojo's local Studio plugin and the Rojo/Luau LSP/StyLua/Selene VS Code extensions were installed. Detailed paths and limits are in `docs/TOOLCHAIN.md`.

## Foundation and build checks

| Check | Actual result |
|---|---|
| Pure rules/profile/lease suite | **25 passed**, official Luau CLI |
| Actual GameService with mocked engine objects | **22 passed** |
| Actual DataService with mocked cloud store | **11 passed** |
| Total automated assertions | **58 passed** |
| StyLua formatting | Passed |
| Selene on 12 game scripts | 0 errors, 0 warnings, 0 parse errors |
| Luau strict analysis of pure shared modules/tests | Passed |
| Luau compilation of all 12 game scripts | Passed |
| Luau LSP / Roblox definitions / Rojo sourcemap analysis | Passed; nonstrict engine modules, no diagnostics |
| Rojo chapter place and sourcemap build | Passed |
| Built XML, all 12 embedded sources, classes and names | Match source / expected mappings |
| JSON config and helper Python syntax | Passed |
| Local Rojo server API smoke check | HTTP 200, MessagePack response identifies 7.7.1; temporary server stopped |
| Original Blender kit | Six FBX modules, 188 total triangles; .blend saved and PNG rendered/inspected |
| Git whitespace check | Passed |

The LSP CLI reports a watcher-registration warning because it is a one-shot check, not an editor client; automatic watching was not part of that check. Compilation/type analysis does not execute Roblox engine APIs.

## Roblox engine checks

Studio was launched and its window returned. Computer Use was then stopped by physical Escape. **No chapter engine playthrough was completed**. Roblox login state is unverified. Solo gameplay, two-client replication, prompts, R6/R15 appearance, streamed regions, collision/physics, phone rendering and controller usability remain pending. `docs/TESTING.md` provides reproducible acceptance steps. The previous simulator's playability is not evidence that this new chapter works in Studio.

The mock fixtures execute actual service source and validate transactions/state boundaries. They replace Roblox services and do not prove engine behavior, rendering, network replication, physics or real cloud persistence. Monster pursuit is a simple open-space graybox controller, not production pathfinding. Full movement anti-cheat, item transactions, production save recovery and MMO load testing remain future work.

## Persistence and publication checks

Cloud saving is implemented behind `EnableCloudSaves=false`; default runs make no DataStore calls. Cloud lease/load/save/failure decisions passed mock tests only. No real cloud save, private or public experience publication, asset upload, GitHub push, paid installation, trial or purchase occurred. The optional Blender Bridge subscription blocker was avoided by using installed local Blender; no paid dependency is necessary for this chapter.
