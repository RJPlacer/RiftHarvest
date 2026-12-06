# Chapter I verification

## Automated and isolated Studio checks

Run `python scripts/check.py` from `C:\RiftHarvest`. It checks StyLua formatting, Selene lint, shared Luau types, all script compilation, Roblox-aware type analysis and the Rojo build. It also compares every embedded script with the source.

The current automated run passed **94 checks** (32 core, 16 stamina, 35 GameService with an engine adapter and 11 DataService with a mock store). Coverage includes malformed request rejection, race and role assignment, visibility and distance rules, shared resource contention, equipment ownership, crafting, rift admission before payment, duplicate reward prevention, profile migration and persistence failure handling.

`scripts/studio_geometry_smoke.luau` passed in Roblox Studio RunScript mode against the rebuilt place. It verified scenery counts, monster visuals and health, a real Blockcast, obstacle-aware monster movement, recoverable drops with ownership checks, and two server journeys. Elf Mage and Dwarf Warrior each selected a race and style, transited to the homeland, defeated a guard, harvested materials, crafted and equipped a blade, used a ration, defeated the Sentinel, received a reward and passed profile decoding. The harness stages characters and combat time in edit mode with real Roblox geometry and simulated player/remote wrappers. It does not exercise normal inputs, actual replication, cloud saving, or unassisted balance.

To reproduce the isolated check use Studio CLI with `--task RunScript --localPlaceFile <absolute place path> --runScriptFile <absolute probe path> --outputFile <absolute log path> --quitAfterExecution`. Use `RIFT_ENGINE_SMOKE_COMPLETE` in the log as the success marker. [Roblox Studio CLI](https://create.roblox.com/docs/studio/cli)

## Studio solo and device acceptance

1. Press Play in the local place. Check client/server Output, Ashen Hollow spawn, walkable cottage entrances, lore and the altar prompt. Choose Elf and Dwarf in separate sessions. Inspect the appearance and select a different role each time, including Archer.
2. Test all attack and skill controls with real input. Confirm windup cues, hits, stamina costs, cooldown, recovery, wall obstruction and respawn. Test touch controls on portrait and landscape phone layouts and controller focus/navigation.
3. Clear a guard, contest node cooldowns, craft a tool and a blade, use a ration and camp, drop an item, recover it once and observe expiration. Check equipment and recipes in the journal.
4. Enter the First Fracture with three common stones. Check timed challenges and strong boss strikes. Complete both victory and retreat paths. Repeat after the cooldown. Check lighting, effects, readability and avatar appearance in R6 and R15.

## Two-client acceptance

The isolated `scripts/studio_onboarding_smoke.luau` probe passed with a Roblox local server and two real clients. Both clients loaded the HUD and respective profile snapshots, then sent real remote requests to choose ancestry, cross to the homeland and select a starter role. The harness positions avatars for those steps. Run it through the same Studio CLI task and look for `RIFT_LIVE_ONBOARDING true two clients onboarded`.

Use Studio's local server and two clients. Choose different ancestries and roles. Gather the same node simultaneously, verify inventory isolation, and enter the same First Fracture. Verify one boss, one offering per entrant, clear late-entry feedback, one reward per eligible survivor, no drops recovered by other players and correct cleanup on disconnect. Review network/CPU cost and visual effects from both clients.

## Private cloud persistence acceptance

The adapter remains disabled in the local place. For a separately authorized published private test experience, use an isolated test store and enable Studio API access for that experience. Verify actual join → play → leave → rejoin, concurrent leases, UpdateAsync retries, autosave and shutdown, corrupt or future profiles, network failures and request throttling. Keep the portable build in session mode. [Roblox data stores](https://create.roblox.com/docs/cloud-services/data-stores)

## Asset and performance acceptance

The world contains 2,365 static parts, 77 trees, 240 flowers, eight cottages, two ponds and five butterfly anchors. Streaming is configured. Scenery part counts and ray/collision behavior were checked in isolation. Frame time, memory and bandwidth budgets are pending measurements on desktop and mobile with multiple clients.

Inspect the modular Blender kit under `assets`. Check orientation, scale, pivots, collisions and material slots in a local test place before replacing any procedural modules. Creature poses and spell effects are procedural. Ambient audio and finished animation assets are future work.
