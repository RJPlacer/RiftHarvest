# Chapter II — The Wildlands

## Grimhorn playable slice

The entrance is Ashen Hollow's Grimhorn trail marker on the south road near the old well. An awakened Elf or Dwarf can travel from it after reaching their homeland. A new Barbarian reaches Grimhorn through the Ancestral Gate. The return waystone works for all visiting ancestries. The forest, mountain and First Fracture routes share the same place and profile.

| Stop | What to try |
|---|---|
| Clansworn mentor | Assign Warrior, Archer, or Mage to a new Barbarian. Barbarian characters have 115 base health, 55 mana, slower hunger loss, and six seconds of 25% stronger physical attacks when Primal Rage is active. |
| Seed rack and terraces | Gather a seed, plant it, and water once. It matures in 70 seconds. Harvest gives three oats, a seed and 10 Farmer XP. A full pack leaves the crop ready for pickup. |
| Clan hearth | Cook two oats into a porridge that restores 55 hunger when used from the Journal. |
| The Old Watch | Read the cairn to record the landmark and gain one exploration reward. The trail continues to an Earth mana stone beside a Rift Stalker. |
| Copper refinery | Exchange one Nature stone and one Earth stone for Growth Essence and record the discovery. Use the essence on a planted crop before watering to reduce its growth time to 40 seconds and produce four oats. |

One native crag goat wanders a small sheltered area and flees nearby players. Its server update runs four times per second and moves the goat only when a player is within 90 studs. The runtime uses native parts and authored colors for the longhouse, rock escarpments, river, plots, and workshop. The two Blender props in `assets/grimhorn/` have ground-center pivots and separate FBX exports for a later import check.

## Architecture and profile compatibility

- `Highlands.luau` builds the region and the bounded goat behavior. `WildlandsService.luau` binds the region's world prompts to the existing command dispatcher.
- `Profile.luau` adds v3 fields for the personal plot, farming XP, landmark and fusion discovery. Migration accepts both Chapter I versions and preserves ancestry, roles, gear, currency, inventory and rift progress. The save service uses the existing store identifier and lease protocol.
- The plot stores one server-generated Unix timestamp when watered. On rehydrate it can mature at most once, grants no passive yields, and changes status when queried. In the portable build the save adapter remains disabled, so persistent offline growth is covered by timestamp and migration tests.
- Station requirements are part of the recipe data. The server checks the live character, distance and line of sight before transactions. Inventory, eligibility, yield and experience come from server state. A bound starter seed cannot be dropped to repeatedly extract free seeds from the rack.
- Journal panels display crop and recipe states using snapshots. World rows are shared scenery and the personal plot state appears in the Journal.

## Verification and remaining work

Run `python scripts/rtk.py test python scripts/check.py` from the RiftHarvest project. The build has 118 passing checks covering both Chapter I versions, crop maturation and repeat harvest prevention, full-pack recovery, ingredient use, station checks, approach distance, one-time discovery rewards, gate reuse and attack windup cancellation. The isolated Studio geometry and gameplay probe passed for the existing Elf/Mage and Dwarf/Warrior routes and the new Barbarian farming, fusion and travel route. It stages avatars, ingredients and elapsed growth time while using real Roblox geometry and server modules.

For Studio smoke testing, point the RunScript task at `build/RiftHarvest-Wildlands.rbxlx` and use `scripts/studio_geometry_smoke.luau` for the isolated engine route or `scripts/studio_wildlands_smoke.luau` for the two-client farm check. See [Studio acceptance](TESTING.md). Phone controls, unassisted exploration and real cloud save and rejoin need separate acceptance. The untouched Chapter I cloud gate also applies here.

The combat and travel probe in `scripts/studio_combat_travel_smoke.luau` passed with two real local clients. It verified the Elf Archer and Dwarf Warrior loadouts and client attack poses. Both avatars respawned automatically after death and used the Ancestral Gate again. The probe positions each avatar and sends the game's normal actions through its remote API.

This slice establishes the region and one connected livelihood. Fishing, camping, hunting and remains, taming and mounts, new professions and roles, Nocthar and the Hollow Marshes, an optional Human homeland, dynamic weather, and deeper instability are subsequent Chapter II milestones. Chapter III's rift escalation, Chapter IV's civilization and economy, and Chapter V's advanced races and endgame remain on the [roadmap](DESIGN.md).
