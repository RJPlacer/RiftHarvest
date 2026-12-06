# RiftHarvest — The Fractured World of Vaeltharyn
## Chapter I: The Awakening

An original medieval fantasy survival MMORPG in early development. This chapter is a **graybox vertical-slice candidate**, with locally tested rules and server services. It has **not completed a Roblox Studio playthrough**. No game, asset, purchase, or GitHub repository was published.

The existing RiftHarvest project was adapted in place. `legacy/town-v2/` preserves the old runnable simulator prototype, and Git commit `f0f2cc7` preserves the original source. The simulator loop is not part of the new chapter.

### Open the chapter

Open `build/RiftHarvest-Awakening.rbxlx` in Roblox Studio. Use **Test / Play (F5)** to spawn a character. The world is built on the server at runtime, so the edit viewport starts empty. No Rojo connection, asset upload, cloud API access, or publishing is required to try the local place.

1. You awaken in abandoned **Ashen Hollow**. Walk to the **Altar of Awakening** and use its prompt (E / tap / gamepad X).
2. Choose **Elf** or **Dwarf**. You start as a Warrior. Elf arrives in **Elderweald**; Dwarf arrives in **Stonewake**. Ancestry is permanent for this profile. In the default local mode, leaving the session resets that profile.
3. Follow the homeland north to the glowing mana stones. Defeat the purple **Rift-touched Wretch** using **F**, the touch **Strike** button, or gamepad R2. You strike the closest living monster within 10 studs and clear line of sight. Attack cooldown: 0.65 seconds. There are no player damage targets.
4. Monsters turn red 0.85 seconds before a melee hit. Move out of reach to evade. **Q / Ancestry / gamepad L2** uses your racial ability: Elf restores 35 HP; Dwarf resists 70% of incoming monster damage for 5 seconds. Ability cooldown: 12 seconds.
5. Harvest three **Nature_Common** or **Earth_Common** stones using their prompts. Nodes deplete for 20 seconds across all players. A nearby living monster blocks gathering. Your pack holds 60 stones total.
6. Use your homeland waystone to return to the village. Follow the central road north to the **Fractured Gate**. Its prompt consumes three common stones and sends you into the fracture.
7. Defeat the **Fracture Sentinel** within 120 seconds, alone or with other players who enter. Surviving enrolled players in the arena receive one **Void_Rare** stone and 100 XP. The encounter resets after victory, failure, or the last participant leaving. Death and retreat consume the entry offering. No ordinary inventory is lost on death in this chapter.
8. Your ancestry and pack survive character death; stopping Play or leaving resets everything in default session-only mode.

### Scenery and combat update

The world now spans **980 x 900 studs**, with eight timber-and-plaster cottages, 74 layered trees, 240 wildflowers, two shallow decorative ponds with reeds/lilies, meadow grass, rocks, distant crags and client-animated butterflies. Monsters now have assembled bodies, glowing cores, health bars and procedural limb poses. The player carries an original sword, with local swing arcs, impact sparks, healing motes, a Stoneguard barrier and dodge afterimages.

**Dodge:** hold a movement direction and press **Shift / Ctrl**, touch **Dodge**, or gamepad **B**. It costs **30 stamina**, moves up to **14 studs**, has a **0.8-second cooldown**, and grants a **0.22-second monster evade window**. Agility sets capacity (`80 + 3*Agility`: Elf 122, Dwarf 101); Vitality sets regeneration (`12 + 0.5*Vitality` per second) after a 1.25-second delay. Dodge requires solid ground and uses server-side swept collision checks. Stamina is a transient combat resource and resets on character death.

The scenery/monster geometry and a real Blockcast were verified in an isolated Studio script. Full visual, dodge-physics, two-player and phone/controller playthroughs remain pending. The ponds are shallow visual features; swimming has not been implemented.

### Local development

The canonical working folder is now `C:\RiftHarvest`. Open it with `RiftHarvest.code-workspace`. The source, Git history, tools, assets, and unfinished scenery/dodge update were migrated together. Local tools live in ignored `.tools/`; no system PATH changes are required.

```powershell
python scripts/check.py
.\.tools\rojo.exe serve default.project.json --address 127.0.0.1
```

For live sync, open the generated place, connect the Rojo 7 Studio plugin to `localhost:34872`, review the proposed changes, then accept. Rojo owns the mapped scripts. Save source files in VS Code and restart Play to rerun server initialization. Source changes do not update an already-open standalone place unless Rojo is connected or you reopen a rebuilt file.

VS Code includes a **RiftHarvest: check and build** task and a local-only Rojo serve task. `rokit.toml` pins tool versions for future toolchain installs. Rokit itself is available at `.tools/rokit.exe`; it has not been installed into a global PATH. `scripts/setup_tools.py` can restore portable tools on another Windows x64 machine, using official release URLs.

### Architecture

| Location | Responsibility |
|---|---|
| `src/shared/Catalog.luau` | Ancestry stats, ability names, item registry, timing constants |
| `src/shared/Profile.luau` | Validated profile schema, pack capacity, ancestry and entry transactions |
| `src/shared/Rules.luau`, `Lease.luau` | Request validation, cooldowns, finite ranges, atomic session ownership |
| `src/server/World.luau` | Ashen Hollow ruins, altar, two habitats, stones, portal, arena |
| `src/server/Appearance.luau` | Original ancestry attachments, R15 scale hooks, derived stat attributes |
| `src/server/GameService.luau` | Authoritative commands, prompts, inventory, co-op rift lifecycle and rewards |
| `src/server/MonsterService.luau` | Server-controlled graybox monsters, leashing, telegraphs, damage and respawn |
| `src/server/DataService.luau` | In-memory profiles; gated cloud adapter with atomic leases and shutdown saving |
| `src/server/Settings.luau` | Cloud saving stays disabled by default |
| `src/server/Main.server.luau` | Composition, player lifecycle, autosave/shutdown wiring |
| `src/client/Main.client.luau` | Race selection, compact collapsible HUD, touch/gamepad controls, feedback |
| `assets/` | Six original low-poly Blender modules, FBX exports, manifest and rendered preview |
| `tests/` | Tests of real rule, gameplay and save-service source with explicit engine adapters |
| `docs/DESIGN.md`, `docs/TESTING.md` | Full future vision and Studio acceptance checklist |

Clients send bounded intentions, not damage values, prices, item counts, or reward amounts. The server validates ancestry, living character, distance, line of sight, timing, enrolled rift participants and shared depletion. Character movement remains Roblox client-controlled; this is not a complete anti-cheat system or production economy.

### Code navigation

Graphify is installed locally as a separate development tool. See `docs/GRAPHIFY.md`; `python scripts/graphify.py build` refreshes the code map without AI services.

### Smaller development output

RTK OSS is available through `python scripts/rtk.py`, with project-local history and telemetry disabled. Use `python scripts/rtk.py test python scripts/check.py` for condensed check output and `python scripts/rtk.py gain --project` for measured estimates. See `docs/RTK.md`.

### Saving and assets

Default **EnableCloudSaves=false** makes no DataStore calls. The cloud adapter is implemented and tested with a mock store, but it has not been verified against Roblox cloud services. It rejects unsupported/corrupt profiles, refuses a second active lease, clones save snapshots, and freezes/kicks on uncertain save ownership/failure. Lease duration is 180 seconds and autosave runs every 45 seconds. A crash can lose changes since the last successful save. Production needs migration, retry/recovery, load and failure testing first.

Only after a separate private test experience is authorized should cloud testing be configured. Use a dedicated test store; keep production data isolated. See `docs/TESTING.md`.

Blender modules are original grayboxes: wall, doorway, floor, timber, altar and mana shard (188 triangles total). They are **not uploaded or imported into the place**. The current game uses script-built primitive grayboxes so it stays self-contained. Import and check scale, pivots, collision hulls and mobile budgets before replacing those primitives. `assets/manifest.json` records counts and dimensions.

The chapter is the foundation for an MMORPG, not a finished MMO. Level scaling, survival, crafting, trading, housing, PvP and cross-server progression are planned in `docs/DESIGN.md`.
