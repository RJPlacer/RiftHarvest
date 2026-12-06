# Verification and acceptance

## Local automated checks

Run `python scripts/check.py` from the canonical project folder. The runner fails on formatting, lint, type, compile, assertion, build or embedded-source mismatch errors. Fixtures splice the actual service source into small adapters; they do not recreate its transaction code. They do not run Roblox physics, rendering, replication, persistence services or real prompts.

Test suites cover profile validation/capacity, finite ranges, payload shapes, cooldowns, ancestry immutability, homeland routing, guarded/depleted gathering, shared node competition, server attack damage, line-of-sight rejection, offering consumption, repeated entry/victory, racial healing, save-session freeze, atomic lease acquisition, stale-owner rejection, snapshot cloning, reconnect and save failures. Roblox API type analysis is nonstrict for engine-facing modules and strict for the pure shared modules; dynamic require paths and mock APIs limit what it proves.

## Studio solo acceptance — NOT RUN

1. Open the generated chapter place, Play as a character, inspect client and server Output for errors. Confirm `[RiftHarvest] Chapter I: The Awakening initialized. Cloud saves: false`.
2. Arrive at Ashen Hollow. Check eight boarded cottages, altar/standing stones, navigable roads and no falling through floors.
3. Use the altar. Check selection scrolls on small screens. Choose Elf, inspect ears/scales, health 90, speed 18, Warrior and derived attributes; confirm Elderweald spawn. A second race selection must be refused. In a fresh session repeat as Dwarf: Stonewake, beard clasp, health 130, speed 14.
4. Enter the infested homeland region. Verify Wretch chase/leash, red windup, damage, evasion, player attack range/line of sight and cooldown. Walk behind obstacles to confirm no through-wall hits. Check Elf heal and Dwarf ward duration/cooldown.
5. Verify stones cannot be gathered while a Wretch is nearby. Kill it, gather all three, confirm pack increment and shared reformation at 20 seconds. Confirm Wretch respawns after 22 seconds and a transparent corpse does not obstruct gathering rays.
6. Return through the homeland waystone. Reach the gate. Refuse entry with fewer than three common stones. Accept exactly three, consume them once, send the player into the arena and start a Sentinel with 180 HP.
7. Win: award exactly one Void_Rare, 100 XP and one RiftWin, then return to village. Defeat the next Sentinel only after a new paid offering. Verify no repeated/double rewards.
8. Fail: die, retreat, disconnect or wait out 120 seconds. Verify arena cleanup, offering loss, no win reward, 20-second cooldown and safe next encounter. Reset character both in and outside the arena; preserve pack/ancestry, clear ward and rift enrollment.
9. Stop Play and start again. Confirm default session data resets and no DataStore calls or API-access prompts occur.

## Two-client acceptance — NOT RUN

Use Studio's server + two player clients. Choose different ancestries. Gather the same node nearly simultaneously: grant only one stone during the shared depletion period. Check per-player inventory separation. Attack the same monster and enter one shared rift: see one boss and one offering per entrant. Confirm a nonparticipant cannot damage the Sentinel or receive a reward. Exercise mid-combat disconnect, late entry, victory with a dead player and all participants leaving. Confirm no stale participants, orphan bosses, repeated reward or lost inventory. Observe effects and snapshots on both clients, not just the server view.

## Phone, controller and performance acceptance — NOT RUN

Emulate a narrow portrait phone and a landscape phone/tablet. Verify topbar/device safe areas, scrollable ancestry dialog, legible HUD, HUD collapse, reachable Strike/Ancestry buttons, native prompt taps and unobstructed default movement/jump controls. Test actual touch and gamepad navigation as well as emulation. Check no locked keyboard-only step. Profile server step and memory with multiple players, streamed regions and repeated encounters; record real frame time/network budgets before increasing map/content size. Monster limb poses, sword swings, skills and impact effects now have procedural visuals; their appearance and timing still need a complete visual playthrough. Sound remains future work.

## Cloud-save acceptance — BLOCKED / DISABLED

Do not turn on cloud saving against a production experience. A separate private test experience, suitable Roblox login/permissions and explicit authorization are required before publishing a private cloud-test copy. No such publishing was performed here.

In that isolated test copy, choose a unique test store and enable the adapter only for the test. Validate real join/leave/rejoin, concurrent sessions, lease expiry, UpdateAsync callback retries, corrupted/future profiles, request-budget throttling, network failures, shutdown under load, rapid leave/rejoin and a killed server. Ensure an uncertain load never creates a blank writable profile; an old owner never overwrites the new owner's save. Current behavior deliberately disconnects on save failure; add tested retry/recovery UX and operational restore procedures before production. Return cloud saves to disabled in the portable local prototype.

## Asset acceptance — EXPORTS CREATED; STUDIO IMPORT NOT RUN

Inspect `assets/Modular-Kit-Preview.png`, the `.blend` source and six FBX files. Counts/dimensions are in `manifest.json`. Import a module with Studio's 3D importer into a local/private test file. Verify intended dimensions, orientation, ground pivot, material slots and collision fidelity; repeat copies on a grid. Replace procedural geometry only after that check. No external asset IDs are embedded in the runtime.

## Scenery and stamina update acceptance

The isolated Studio geometry check passed: 2,272 world parts, 74 trees, 240 flowers, 2 ponds, 8 houses, 6 nodes, 5 butterfly anchors, detailed Wretch/Sentinel creation, monster health updates and a real Blockcast against world obstacles. This is not a full gameplay certification.

In Play, verify butterflies flutter near meadows, flower/grass placement leaves roads clear, cottage doors are passable, windows are boarded, ponds show reeds/lilies, and monsters telegraph attacks with a red core/ring. Press F to see a sword swing/crescent and impact, Q for heal or ward, and Shift/Ctrl (B / touch Dodge) while moving to dodge. Observe a 30-point stamina spend, cooldown, delayed regeneration, exhaustion rejection, wall clipping protection, evade timing, and cleanup on death/teleport. Confirm dodging never restores health or grants item rewards. Repeat at a narrow cottage doorway and near the arena wall. Client visual effects must not block rays or collision.

The isolated geometry probe is reproducible with Studio CLI using `--task RunScript --localPlaceFile <absolute chapter place path> --runScriptFile <absolute scripts/studio_geometry_smoke.luau path> --outputFile <absolute local log path> --quitAfterExecution`. Run it in a separate local instance. The probe constructs temporary geometry, checks it, and exits without saving/publishing the place.
