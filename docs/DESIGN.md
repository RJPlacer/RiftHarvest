# RiftHarvest design record — 6 December 2026

## Identity and story

**RiftHarvest — The Fractured World of Vaeltharyn, Chapter I: The Awakening.** A stylized original medieval fantasy survival MMORPG. The old sell/upgrade simulator is retained only as an archived prototype. The signature loop is exploration, danger, energy, preparation, expedition and world change.

The player wakes among the abandoned ruins of Ashen Hollow. The altar remembers their ancestry and returns them to a habitat resonant with it. The first rifts have brought both monsters and the mana stones needed to survive. Every harvest strengthens civilization while drawing attention from deeper fractures. Players choose how to fight, live and contribute.

## Ancestries

| Race | Access concept | Habitat / identity | Status |
|---|---|---|---|
| Elf | Free | Elderweald; nature affinity, agile, Verdant Renewal | Implemented graybox |
| Dwarf | Free | Stonewake; earth affinity, hardy, Stoneguard | Implemented graybox |
| Barbarian | Free | Windswept highlands; physical resilience and endurance | Planned |
| Vampire | Free | Nocturnal courts; blood affinity and explicit daylight tradeoffs | Planned |
| Ghoul | Free | Blighted marshes; decay, scavenging and regeneration | Planned |
| Demon | Premium concept | Infernal territories; fire and infernal resonance | Planned; no products configured |
| Angel | Premium concept | Celestial sanctuaries; divine light and warding | Planned; no products configured |
| Spirit / Fairy | Premium concept | Astral groves; ethereal movement and support | Planned; no products configured |

Premium concepts retain distinctive starting distributions and abilities, with weaknesses and role tradeoffs. Exact commercial model, access, prices and balance require later decisions. No entitlement is trusted from a client; any future purchases require server verification and idempotent receipts. No Robux IDs, purchase prompts or payment code exist in this chapter. Free characters must retain meaningful gathering, building and progression paths.

Chapter stat proposals:

| Attribute | Elf | Dwarf |
|---|---:|---:|
| Health | 90 | 130 |
| Move speed | 18 | 14 |
| Strike power | 18 | 22 |
| Mana capacity (reserved) | 120 | 70 |
| Strength | 8 | 14 |
| Agility | 14 | 7 |
| Intellect | 12 | 8 |
| Vitality | 9 | 13 |

Health, speed, strike power and racial ability affect gameplay now. Other attributes are derived character hooks; mana spending and attribute scaling are not implemented. Appearance is original simple ear/clasp geometry plus optional R15 scaling, with an R6-compatible attachment fallback. Art/rig validation is pending.

## Roles and professions

Free combat roles: **Warrior, Archer, Mage, Cleric, Assassin**. Free professions: **Blacksmith, Farmer, Fisherman**. Premium role concepts: **Berserker, Summoner, Gunner, Esper, Witch, Architect**. This chapter starts everyone as **Warrior**; no other role is selectable yet. Combat role progression and learned professions should remain distinct so an Elf archer can farm or a Dwarf warrior can smith. Architect specializes in advanced construction without removing basic homes from free players. Keep original fantasy firearms and lore if Gunner is added.

## Mana stones and elemental synergies

Rifts introduce energies aligned to local habitats. Mana stones carry element, quality, quantity and, later, stable item identity for rare/custom equipment. Uses include weapons, magic, wards, cooking, crafting, farming, taming, building, transport and town services. Gather only where hazards create meaningful choices.

Candidate elements: **Nature, Earth, Infernal/Fire, Frost, Storm, Divine, Void, Astral, Blood, Decay**. Qualities: Common, Refined, Rare, Pristine, Mythic (provisional). Chapter items are Nature_Common, Earth_Common and Void_Rare. No sale station or coin grind is included.

Planned reactions should be data-defined and deterministic on the server: Nature + Earth -> growth/fortification; Frost + Storm -> conductive control; Divine + Void -> unstable purification; Infernal + Nature -> ignition with environmental costs. These are design proposals, not functioning reactions. Avoid multiplicative combinations that break combat, crafting or mobile effect budgets.

## Rift lifecycle and world growth

Chapter encounter: offer three common stones -> enter the bounded fracture -> evade and strike a Sentinel -> rare reward and return. It is one shared server arena with 120-second encounters, not an instanced dungeon service. Monsters use simple pursuit in open graybox spaces; navigation/pathfinding, animations, sound, hit reactions and dungeon variety remain future work.

Later lifecycle: dormant anomaly -> warning -> open fracture -> expedition/invasion -> resolution -> cooldown. Difficulty follows world age, regional population and a robust capped measure of average player strength, with minimum/maximum tiers. A few high-level players or alternate accounts must not force impossible enemies on newcomers. Starter regions remain protected. Publish the exact scaling and contribution rules after load tests.

Use multiple Roblox places as the world grows, with coherent ancestry/progression across regions and reserved dungeon servers where appropriate. Streaming is enabled in this chapter, but portal routes are local teleports, not TeleportService calls.

## Survival and civilization

Retain the full future scope: hunting and animals, food and hunger, wild camping, shelter, cooking, crops and farming, fishing, gathering, tools, crafting, blacksmithing, buildings and houses, settlements, taming, pets, mounts, stables, storage and community projects. Weather, seasons and biome hazards can reinforce travel and preparation. Town reconstruction should be a meaningful consequence of resource allocation and rift pressure, not the abandoned simulator's central sell loop.

Prototype these in small connected loops: food -> stamina recovery -> expedition; safe shelter -> respawn/preparation; resource -> recipe -> item -> repair. Housing needs plot ownership, server-side placement bounds, collision/rate limits, persistence quotas and permission checks before general free building.

## Economy, borrowing and PvP

Retain giving, taking with permissions, selling, trading, lending/borrowing and player enterprises. Use server-defined item registries, inventory revisions and atomic/idempotent transaction records. Future trade should escrow both sides, require final confirmation, handle disconnects, and avoid duplicating value across servers. Lending must define expiry, collateral, loss and offline behavior before implementation. Do not enable a valuable economy on the current prototype.

PvP is planned but disabled in this chapter. Before enabling it: opt-in/flagging, clear safe zones, new-player protection, duel/hostility rules, anti-grief measures, fair respawns, combat logging rules, movement validation and bounded loot loss. Keep PvE and paid ancestry balance under testing. Never let a client directly choose player damage or transfer inventory.

## Persistence and cross-server progression

Implemented foundation: profile schema v1, pack validation, per-player state, in-memory default, gated DataStore adapter with UpdateAsync lease acquisition/renewal/release, autosave, shutdown waits, stale-owner refusal and failure freeze. No cloud store has been accessed. Legacy simulator data has no implicit migration into this new profile.

Future global architecture: DataStoreService for durable checkpoints, MemoryStoreService for ephemeral coordination, MessagingService for notifications and TeleportService for region travel. Cross-server messages are hints, not durable truth. Keep versioned world epochs, idempotent contribution IDs, aggregate capped strength/contributions, batched updates, budget-aware retries, and recovery from duplicate/out-of-order events and server crashes. Never issue a global durable write for every combat hit. Audit valuable transactions. Establish restore and schema migration procedures before production.

## Delivery sequence

1. **Now:** foundation, two ancestries/habitats, server combat, energy pack, first fracture, responsive intent-based UI, portable tools and local checks.
2. **Next gate:** real Studio solo and two-client playthrough, R6/R15 appearance, phone/controller emulation, disconnect/rift cleanup, streaming/raycast checks, profiling and bug fixes. Import one original Blender module and verify scale/collisions.
3. **Persistence gate:** separately authorized private test experience, real cloud save tests, lease contention, crash/save failure recovery and migration. No public publishing at this gate.
4. **Survival gate:** food, camp, cooking, a resource recipe and equipment durability; role progression and spell/archery prototypes.
5. **Civilization gate:** professions, plots and building, taming/pets/stables, cooperative settlement rebuilding.
6. **Multiplayer scale gate:** trading/economy transactions, opt-in PvP safeguards, dynamic rifts and regional/cross-server progression. Benchmark server/player budgets before claiming MMO scale.
7. **Content/launch gate:** additional ancestries, balanced premium options, original assets/animations/audio, moderation/accessibility, onboarding, private load tests and explicit public-release authorization.
