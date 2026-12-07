# RiftHarvest design record — 6 December 2026

## Identity and story

**RiftHarvest — The Fractured World of Vaeltharyn, Chapter I: The Awakening.** A stylized original medieval fantasy survival MMORPG. The old sell/upgrade simulator is retained only as an archived prototype. The signature loop is exploration, danger, energy, preparation, expedition and world change.

The player wakes among the abandoned ruins of Ashen Hollow. The altar remembers their ancestry and returns them to a habitat resonant with it. The first rifts have brought both monsters and the mana stones needed to survive. Every harvest strengthens civilization while drawing attention from deeper fractures. Players choose how to fight, live and contribute.

## Ancestries

| Race | Access concept | Habitat / identity | Status |
|---|---|---|---|
| Elf | Free | Sylvaris Forest; nature affinity, agile, Nature's Embrace | Chapter I |
| Dwarf | Free | Irondeep Mountains; earth affinity, hardy, Stoneheart | Chapter I |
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
| Mana capacity | 120 | 70 |
| Strength | 8 | 14 |
| Agility | 14 | 7 |
| Intellect | 12 | 8 |
| Vitality | 9 | 13 |

Combat uses derived stats for physical damage, magic, mitigation and critical hits. Agility and vitality affect stamina. Mage attacks spend regenerating mana. Appearance uses ear and clasp geometry, three circlet finishes and scaling hooks for R15 with an R6 attachment fallback. Art and rig validation is pending.

## Roles and professions

Chapter I offers **Warrior, Archer and Mage** at the homeland mentors and **Blacksmith** training at forges. Chapter II adds **Cleric** for radiant damage and co-op healing, and **Assassin** for close dagger combat and stamina-based Veil Step. Chapter II also includes **Farmer, Fisherman, Hunter, Cook, and Herbalist** progression through everyday activities. Cook ranks unlock recipes, and Farmer mastery increases harvest yield. Premium role concepts include **Berserker, Summoner, Gunner, Esper, Witch, Architect**. Combat roles and professions remain separate so an Elf archer can farm and a Dwarf warrior can smith. Architect can specialize in advanced construction while basic homes remain accessible to free characters.

## Mana stones and elemental synergies

Rifts introduce energies aligned to local habitats. Mana stones carry element, quality, quantity and, later, stable item identity for rare/custom equipment. Uses include weapons, magic, wards, cooking, crafting, farming, taming, building, transport and town services. Gather only where hazards create meaningful choices.

Candidate elements include **Nature, Earth, Infernal, Frost, Storm, Divine, Void, Astral, Crimson and Decay**. Planned qualities are Common, Uncommon, Rare, Epic, Legendary, Mythic and Primordial. Chapter I has Nature, Earth and Void stones, refined essence and the Awakened Rift Core. Two common stones refine into essence at a forge. The portal also accepts Nature and Earth stones as its offering.

Planned reactions should be data-defined and deterministic on the server: Nature + Earth -> growth/fortification; Frost + Storm -> conductive control; Divine + Void -> unstable purification; Infernal + Nature -> ignition with environmental costs. These are design proposals, not functioning reactions. Avoid multiplicative combinations that break combat, crafting or mobile effect budgets.

## Rift lifecycle and world growth

Chapter encounter: offer three common stones, enter the fracture, face a Riftling and Sentinel, earn rare loot and return. The shared arena runs for 120 seconds. Admission closes below 35 seconds of remaining time before charging an offering. Pursuit uses collision-aware steering. Full pathfinding, custom rigs, audio and additional dungeons remain planned. Future ranks are F, E, D, C, B, A, S, SS and EX.

Later lifecycle: dormant anomaly -> warning -> open fracture -> expedition/invasion -> resolution -> cooldown. Difficulty follows world age, regional population and a robust capped measure of average player strength, with minimum/maximum tiers. A few high-level players or alternate accounts must not force impossible enemies on newcomers. Starter regions remain protected. Publish the exact scaling and contribution rules after load tests.

Use multiple Roblox places as the world grows, with coherent ancestry/progression across regions and reserved dungeon servers where appropriate. Streaming is enabled in this chapter, but portal routes are local teleports, not TeleportService calls.

## Survival and civilization

Retain the full future scope: hunting and animals, food and hunger, wild camping, shelter, cooking, crops and farming, fishing, gathering, tools, crafting, blacksmithing, buildings and houses, settlements, taming, pets, mounts, stables, storage and community projects. Weather, seasons and biome hazards can reinforce travel and preparation. Town reconstruction should be a meaningful consequence of resource allocation and rift pressure, not the abandoned simulator's central sell loop.

Prototype these in small connected loops: food -> stamina recovery -> expedition; safe shelter -> respawn/preparation; resource -> recipe -> item -> repair. Housing needs plot ownership, server-side placement bounds, collision/rate limits, persistence quotas and permission checks before general free building.

## Economy, borrowing and PvP

Retain giving, taking with permissions, selling, trading, lending/borrowing and player enterprises. Use server-defined item registries, inventory revisions and atomic/idempotent transaction records. Future trade should escrow both sides, require final confirmation, handle disconnects, and avoid duplicating value across servers. Lending must define expiry, collateral, loss and offline behavior before implementation. Do not enable a valuable economy on the current prototype.

PvP is planned but disabled in this chapter. Before enabling it: opt-in/flagging, clear safe zones, new-player protection, duel/hostility rules, anti-grief measures, fair respawns, combat logging rules, movement validation and bounded loot loss. Keep PvE and paid ancestry balance under testing. Never let a client directly choose player damage or transfer inventory.

## Persistence and cross-server progression

Implemented foundation includes profile schema v2, migration from Chapter I v1, pack and equipment validation, in-memory default, gated DataStore adapter with UpdateAsync lease acquisition/renewal/release, autosave, retry, shutdown waits, stale-owner refusal and failure freeze. Cloud acceptance needs a private test experience. The old simulator's saves are outside the Chapter I schema.

Future global architecture: DataStoreService for durable checkpoints, MemoryStoreService for ephemeral coordination, MessagingService for notifications and TeleportService for region travel. Cross-server messages are hints, not durable truth. Keep versioned world epochs, idempotent contribution IDs, aggregate capped strength/contributions, batched updates, budget-aware retries, and recovery from duplicate/out-of-order events and server crashes. Never issue a global durable write for every combat hit. Audit valuable transactions. Establish restore and schema migration procedures before production.

## Chapter roadmap

| Chapter | Scope |
|---|---|
| **I — The Awakening** | Ashen Hollow, two homelands, starter roles, survival, Blacksmith crafting and the First Fracture. Complete the solo, co-op, device, persistence and performance gates in [verification](TESTING.md). |
| **II — The Wildlands** | New free races and homelands, farming, fishing, cooking, camping, taming, mounts and pets, more professions, crafting and elemental synergies. |
| **III — The Fracture** | Dynamic rifts, regional corruption, adaptive difficulty, invasions, higher ranks, cooperative raids and world bosses. |
| **IV — Civilization** | Housing, settlements, Ashen Hollow reconstruction, markets, secure trade and lending, guilds, reputation and protected PvP territories. |
| **V — Ascension** | Premium races and roles, racial evolution, advanced classes, kingdoms, territory wars, cross-server events and endgame progression. |
