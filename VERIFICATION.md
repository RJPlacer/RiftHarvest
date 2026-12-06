# RiftHarvest verification — 6 December 2026

## Directory migration

The canonical working project is now **C:\RiftHarvest**. All 185 files in the former working folder were copied and checked by SHA-256, including Git history, tools, assets, source, tests and unfinished changes. The old working folder was removed only after verification and a successful check/build from the new directory. Supporting scripts and Studio-check evidence were recovered into ignored `work/`.

## Automated checks

| Check | Actual result |
|---|---|
| Pure rules/profile/lease suite | 25 passed |
| Stamina and dodge-request rules | 16 passed |
| Actual GameService with mocked engine objects | 27 passed |
| Actual DataService with mocked cloud store | 11 passed |
| Total assertions | **79 passed** |
| StyLua and Selene | Passed; 0 lint errors/warnings/parse errors |
| Official Luau compiler | All 18 game scripts compiled |
| Strict analysis of shared rules and tests | Passed |
| Luau LSP / Roblox definitions / Rojo sourcemap analysis | Passed; engine modules use nonstrict mode |
| Rojo build and XML verification | Passed; all 18 embedded sources match files |
| Git integrity and whitespace checks | Passed |
| Python helper/configuration syntax | Passed |

The one-shot LSP check emits a watcher-registration warning because it is not an editor client. Mock tests execute real service source, but do not substitute for real physics, networking or UI tests.

## Studio engine checks

An isolated Studio command-line script completed successfully using the documented RunScript task against the local chapter place. It verified:

- World construction: **2,272 parts, 74 trees, 240 flowers, 2 ponds, 8 houses and 6 energy nodes**.
- A 980 x 900 stud footprint, separate Elf/Dwarf homelands and five butterfly anchors.
- Detailed Wretch and Sentinel models, a monster step, damage and health attributes.
- A real engine Blockcast detecting world obstacles.

The expanded chapter's server initialization was also observed in a Studio play-session log with cloud saves disabled. **A complete gameplay/visual playthrough has not been completed.** Studio detected active manual input during UI inspection; its windows were left alone. Dodge movement/evade timing, sword/skill appearance, butterfly motion, two-client replication and phone/controller usability remain pending. See `docs/TESTING.md`.

The Blender village preview was rendered from the exact geometry exported by the successful Studio check. It is an art-review render, not a gameplay screenshot. The earlier six-module Blender source/FBX kit is preserved in `assets/`.

## Graphify development tool

The user-selected [Graphify repository](https://github.com/Graphify-Labs/graphify) is installed separately under ignored `.tools/`, version **0.9.127**, revision `0d369afe6710eb9dd22366fcca1ee28024083235`. RiftHarvest's own Git repository and history remain separate. No game remote is configured and nothing was pushed.

Local code-only extraction covered all 18 source files and generated **87 nodes, 144 edges and 9 communities**. A query and an explanation successfully traced dodge/stamina connections. AI backends and query logging are disabled by the project launcher. Graphify's Lua grammar only partially supports Luau: 12 files produced partial-extraction warnings and two data-only modules produced no symbols. The graph is advisory; Luau's own checks above pass independently. See `docs/GRAPHIFY.md`.

## Publication and persistence

Cloud saving remains disabled. Real cloud persistence, multiplayer load, movement anti-cheat and full gameplay certification remain future checks. No experience publication, asset upload, GitHub push, paid API use, trial or purchase was performed.
