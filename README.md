# RiftHarvest — The Fractured World of Vaeltharyn

## Chapter II — The Wildlands

RiftHarvest is an original Roblox medieval fantasy survival MMORPG in development. The local build includes Grimhorn Highlands, Nocthar Vale, and the Hollow Marshes. The Wildlands adds farming, fishing, hunting, cooking, temporary camps, companions, riding, herbalism, elemental fusion, and regional weather. It also includes the Chapter I opening and First Fracture. See [the Wildlands guide](docs/WILDLANDS.md) and [Chapter I acceptance](docs/TESTING.md).

### Open the local build

Open `build/RiftHarvest-Wildlands.rbxlx` in Roblox Studio and choose **Test → Play** (F5). The world is created when the server starts, so the edit viewport is initially empty. Local profiles survive character death during Play and reset when the session ends. Rojo sync is optional for opening the built place.

To try the Wildlands first, choose **Barbarian** at the Altar of Origins and use the Ancestral Gate. After visiting their homeland, Elf and Dwarf characters can reach the valley from the **Grimhorn trail marker** near the old well. Gather oat seed at the terrace or riverwood along the riverbank. The clan hearth prepares food, fishing rods, and trail camp kits. Collect a Nature and an Earth mana stone to try Growth Essence at the copper refinery. Rain waters planted oats when it starts, and storms improve the odds of catching copperfin perch. Take shelter at the longhouse or a campfire to dry off.

To ride, choose a role and hunt a Windstep deer past the game trail sign. Dress the remains, gather two riverwood, and forge a Trail Saddle. Fit it at the **Grimhorn trail stable** beside the longhouse, then choose **Ride**. Use movement controls to steer and **X**, gamepad **Y**, or the **Dismount** touch button to return the ram. Stop moving to recover mount stamina.

Choose **Vampire** or **Ghoul** at the Altar of Origins and use the Ancestral Gate to awaken in Nocthar Vale or the Hollow Marshes. Existing ancestries can visit either region from the trail markers south of Ashen Hollow after their first homeland arrival. Speak to the keeper for a local request and the mentor to choose a combat role. The veil still shows regional remedies, Crimson–Void fusion, and the mana-recovery tradeoff before you craft.

Choose **Cleric** at your homeland mentor to use a back-stowed crozier. **Strike** casts Radiance, and **R**, gamepad **RB**, or **Grace** on touch casts healing on you and up to two nearby wounded allies. Forge a Dawnbound Crozier from two Iron Ingots and one Refined Essence for more magic power.

Choose **Assassin** for a fast dagger and **Veil Step**. Press **R**, gamepad **RB**, or tap **Veil Step** to evade forward using 30 stamina. Land a monster hit within four seconds to spend the damage bonus. At a forge, craft a Gloamsteel Dirk for more physical power.

Open **Journal → Professions** to see Cook ranks and other profession XP. Cook three basic meals at Grimhorn's clan hearth or a pitched campfire to unlock Copperfin Chowder. The chowder restores hunger and keeps you dry in rain for a minute. At 30 Farmer XP, each harvest yields one extra oat.

Craft to earn Blacksmith XP, then upgrade a Ward Coat with an elemental inlay. Make Briar Inlay at the Grimhorn refinery for physical defense and rain protection, or learn Gloam Inlay at a veil still for magic resistance with slower mana recovery. The Journal lists ingredients and rank requirements.

Gather ore, timber and herbs to earn Mining, Woodcutting and Botany XP. **Mastery (K)** shows Apprentice at 50 XP (+1 yield) and Journeyman at 150 XP (+2 yield). Specialist tools are crafted at a forge and equipped in **Bag > Tools**; see [Update 7 details](docs/WILDLANDS.md#update-7---gathering-mastery-and-iron-refinement).

### The Awakening route

1. Explore **Ashen Hollow** and use the **Altar of Origins** prompt (E, tap, or gamepad X). Choose Elf or Dwarf and optionally change your circlet finish.
2. Use the **Ancestral Gate**, a stone arch beside the altar. The gate remains usable when you return to Ashen Hollow, including after a death. An Elf travels to **Sylvaris Forest** and a Dwarf travels to **Irondeep Mountains**. Speak to the homeland mentor to select Warrior, Archer, Mage, Cleric, or Assassin.
3. Follow the homeland trail to the corrupted stones. Press **F** or **Strike** to attack a nearby visible foe. Your starter weapon is assigned when you choose a role. Warriors and Assassins draw their blades from the waist, Archers draw bows from the back, and Mages and Clerics draw their focuses from the back. Each ancestry has its own designs and gives +3 power when using a matching weapon. Weapons return to their mount after a short idle period.
4. Move away when the monster telegraphs. **Shift/Ctrl** or **Dodge** costs 30 stamina. **G** or **Guard** costs 12 stamina. **Q** or **Ancestry** heals the Elf or briefly wards the Dwarf.
5. Collect mana stones after defeating the guard. The Journal shows inventory, stats, equipment, recipes and consumables. Equip the Starter Gatherer Kit, mine two Iron Ore and collect hide for the Iron Blade. Smelt the ore into ingots at a forge, then craft the blade. Equipment forging gives Blacksmith experience; smelting gives none. Rest at a hearth or use a trail ration before continuing.
6. Return to Ashen Hollow through the homeland waystone and head north to the **First Fracture**. Offer three common stones. Finish before the shared timer expires and use the retreat portal if needed. Guardian victory awards a rare Void stone, Rift Core, experience and currency and returns enrolled survivors to Ashen Hollow.

### Local development

The working project is `C:\RiftHarvest`. Open `RiftHarvest.code-workspace` in VS Code. Project-local tools reside in `.tools`.

```powershell
python scripts/rtk.py test python scripts/check.py
.\.tools\rojo.exe serve default.project.json --address 127.0.0.1
```

To sync changes, connect the Rojo 7 Studio plugin to `localhost:34872`, review the proposed changes and confirm. Restart Play to rebuild the world. Alternatively, rerun the checks and reopen the built place. See [tool setup](docs/TOOLCHAIN.md), [Graphify](docs/GRAPHIFY.md) and [RTK](docs/RTK.md).

### Source layout

| Location | Responsibility |
|---|---|
| `src/shared` | Race, role and item definitions, profile schema and migrations, rule and lease checks, stamina math |
| `src/server/World.luau`, `ChapterEnvironment.luau`, `Scenery.luau` | World geometry, scenery, landmarks, trails and resources |
| `src/server/GameService.luau`, `JourneyService.luau` | Authoritative commands, pack drops, stats, crafting, prompts and expedition lifecycle |
| `src/server/MonsterService.luau`, `MonsterVisual.luau`, `DodgeService.luau` | Pursuit, obstruction checks, telegraphs, fight effects and stamina-based movement |
| `src/server/DataService.luau`, `Settings.luau` | Session profiles and gated cloud adapter |
| `src/client` | Responsive HUD and journal, input, visual effects and local butterflies |
| `assets` | Original Blender source, six low-poly FBX exports and their manifest |
| `docs/DESIGN.md`, `docs/TESTING.md` | Future chapter scope and acceptance |
| `legacy/town-v2` | Archived simulator prototype |

The place uses local procedural graybox scenery and creature visuals. The Blender modules are available for import and scale/collision verification. Cloud saving is disabled by default. A separately authorized private test experience is required to verify Roblox DataStore persistence. The packaged place is for local testing.
