# Rift Harvest — playable simulator starter

A rift storm damaged a small town. Gather crystal energy, deliver it to the refinery for repair wages, and restore water, the clinic, homes, and a bridge. Everyone in the server contributes to the same visible rebuilding project. A rift pulse doubles extraction for 10 seconds every 45 seconds.

**Version 2:** compact side HUD, fewer floating labels, and a four-project town-rebuilding chapter. See `UPDATE-v2.md` for the story and a short playtest.

**Start here:** open `RiftHarvest.rbxlx` in Roblox Studio, then press **F5 / Test**. The world is built when the server starts, so an empty viewport before testing is expected. This file contains all game scripts; Rojo, Python, Blender, and VS Code are not required to play it.

**Progress is session-only.** Personal balances survive character death but reset on leaving. The shared town lasts for this server; a fresh server or stopped test resets it. This starter has no saving, purchases with Robux, pets, trading, or extra worlds. Complete the Studio checks in `TESTING.md` before sharing it as a playable release.

## Windows setup — Studio only

1. If Studio is missing, install it from [Roblox Creator Hub](https://create.roblox.com/docs/studio/setup), then sign in with your Roblox account.
2. Extract the downloaded project ZIP into a normal folder first. In Studio, use **Open from File** to open `RiftHarvest.rbxlx`.
3. Open the **Explorer** and **Output** panels from Studio's window/view controls. Press **F5** in **Test** mode, rather than Run mode, to spawn an avatar.
4. Move with WASD. At a mint crystal, use the on-screen Gather prompt (**E** on keyboard; tap the prompt on touch; **X** on a gamepad). Each activation gathers once. Move among crystals when they recharge.
5. Carry 20 energy to the **gold refinery** near spawn. Use its prompt or the HUD's **Sell** button while close to it. A full initial tank sells for 60 coins.
6. Go to the **blue workshop**, use its prompt or **Upgrades**, and buy the **Copper siphon** for 60 coins. It gathers 4 energy instead of 2. Upgrade buttons also work with touch.
7. Wait for the purple pulse, which begins 35 seconds after server startup. Gathering doubles during its 10-second active window.
8. Keep delivering energy: the pump is restored at 20 total energy, clinic at 60, homes at 120, and bridge at 200. The bridge opens and residents return home. Expand **TOWN MISSION +** for the current reason and objective.
9. Stop the test to return to editing. Save a local copy after any edits. No API access or publishing is needed for the basic loop.

If an old version is open in Studio, save custom edits separately, close that place, and reopen the updated file before testing. Changes to the file on disk do not update an already open place.

The island, prompts, and HUD are procedural prototypes. Nothing is downloaded at runtime and no external assets, paid items, plugins, or API keys are used.

## Optional — web-development-style workflow with Rojo

Use this route to edit Luau in VS Code or another editor and sync into Studio. Rojo is optional and is not assumed to be installed.

1. Install Rojo 7 using its [official Windows/VS Code instructions](https://rojo.space/docs/v7/getting-started/installation/). You need both the Rojo server and its matching Studio plugin. The VS Code extension does **not** add the CLI to PATH.
2. Open this project folder in your editor. If using the CLI, verify `rojo --version`. A portable download also works: replace `rojo` below with its executable's full path.
3. From PowerShell in this folder:

   ```powershell
   rojo build default.project.json -o RiftHarvest.rbxlx
   rojo serve default.project.json
   ```

4. Open the built `RiftHarvest.rbxlx` in Studio. In the Rojo plugin, connect to `localhost:34872`. Review the sync changes and accept them for this starter place.
5. Edit a file under `src/`, save it, then restart the playtest. The source files are authoritative for the Rojo-managed scripts. Studio-only code edits are not copied back to disk and may be replaced by the next sync/build.
6. After editing, rerun `rojo build` to update the standalone place file. Merely saving source files does not rebuild that file.

Built with Rojo 7.7.1. The project uses standard Rojo 7 mappings and contains no package dependencies.

## Where things live

| File | What to change |
| --- | --- |
| `src/shared/Config.luau` | Prices, extraction power, tank capacities, timers, interaction range |
| `src/shared/Economy.luau` | Pure gathering, selling, and upgrade rules |
| `src/shared/Rules.luau` | Cooldowns, finite distance check, pulse timing |
| `src/shared/Town.luau` | Shared rebuilding milestones and objective descriptions |
| `src/server/Main.server.luau` | Server-owned player state, validated actions, node depletion/respawn |
| `src/server/World.luau` | Island geometry, stations, crystal placement, prompts |
| `src/client/Main.client.luau` | HUD, upgrade panel, pulse countdown, server requests |
| `tests/economy.spec.luau` | Tests of the actual economy and rules modules |
| `GAME_PLAN.md` | MVP, balance, milestones, Blender handoff |
| `TESTING.md` | Automated checks and step-by-step Studio acceptance tests |

Studio hierarchy: `ReplicatedStorage/Shared` holds the four shared ModuleScripts; `ServerScriptService/RiftServer` holds `Main` (Script) and `World` (ModuleScript); `StarterPlayer/StarterPlayerScripts/RiftClient` is a LocalScript. During play, the server adds `Workspace/RiftWorld` and `ReplicatedStorage/RiftNet`.

Think of the server scripts as your web backend, the LocalScript as a browser interface, and RemoteEvents as requests. The client can ask to gather or buy; it cannot choose prices, rewards, or balances. Shared modules are replicated for display, but server and client execute separate copies.

## Troubleshooting

- **Empty scene before Play:** expected; `World.build` runs on the server. Use Test/F5 to create the island and avatar.
- **No HUD:** inspect Output on both client and server; verify the source containers above. Use Test rather than Run.
- **Sell/upgrade refused:** stand within 12 studs of the appropriate station with a living character. Wait briefly between actions.
- **Crystal says Recharging:** it is shared by the server's players; it returns 8 seconds after depletion.
- **Progress reset:** expected when leaving/stopping. Saving is a later milestone, not a broken DataStore configuration.
- **Studio world edits disappear on Stop:** runtime objects are temporary. Adjust `World.luau` or replace the procedural map in a later iteration.
- **Rojo not recognized:** install its CLI or use the VS Code extension's server controls; see the official installation page above.

## Before publishing

Finish the manual tests, add persistent profiles with session locking, and test reconnects and save failures. Publish a separate private test experience first. This prototype validates server-side actions but is not a complete anti-cheat system: Roblox character movement still needs a movement/teleport validation strategy before competitive progression or a valuable economy.

Keep Studio access to live production data stores disabled. If saving is added, test it in a separate published test experience, as explained in [Roblox's data-store guidance](https://create.roblox.com/docs/cloud-services/data-stores). No DataStore setting is needed for this starter.

References: [Rojo project format](https://rojo.space/docs/v7/project-format/), [Roblox client/server security](https://create.roblox.com/docs/scripting/security/client-server-boundary), [Studio testing modes](https://create.roblox.com/docs/studio/testing-modes).
