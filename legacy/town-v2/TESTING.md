# Verification and Studio acceptance checks

## Automated checks

The included verification report records the checks run while creating this project. The following commands let you repeat them after changes.

Optional tools: official [Luau CLI binaries](https://github.com/luau-lang/luau/releases) and [Rojo 7](https://rojo.space/docs/v7/getting-started/installation/). Extract portable tools to a folder of your choice; installation is not required for opening the prebuilt place. The commands below assume the executables are on PATH. If they are not, use `& 'C:\path\to\luau.exe'` and equivalent full paths in PowerShell.

From the project folder:

```powershell
luau tests/economy.spec.luau tests/town.spec.luau
luau-analyze src/shared/Config.luau src/shared/Economy.luau src/shared/Rules.luau src/shared/Town.luau tests/economy.spec.luau tests/town.spec.luau tests/town.spec.luau
python tests/run_server_tests.py --luau luau
Get-ChildItem src -Recurse -Filter *.luau | ForEach-Object { luau-compile --null $_.FullName }
rojo build default.project.json -o RiftHarvest.rbxlx
```

The first command runs 25 tests (17 economy/rules and 8 town tests) against the actual shared modules: profile isolation, full tanks, shared reserve conservation, pulse bounds, selling once, upgrade costs, affordability, max tiers, repeated economy cycles, cooldowns, invalid distances, and pulse boundaries. The analyzer covers the four pure modules and their test files. Compilation covers all seven game scripts; it checks syntax, not the existence or behavior of Roblox engine APIs.

The optional Python 3 runner executes 14 server integration checks using an isolated mock of Roblox services and the actual server script. They exercise request validation, distance/death checks, shared prompt/remote cooldowns, two-player reserve conservation, purchases, respawn timing, pulse rewards, leave/rejoin behavior, and shared town contributions. They do not replace engine playtesting. The runner removes its generated temporary test file on exit.

## Studio solo test

Open `RiftHarvest.rbxlx` and select **Test**, then F5. Open Output and inspect client and server errors. Do not use Run/F8, which starts simulation without an avatar.

| Check | Action | Expected result |
| --- | --- | --- |
| Startup | Start Test | Island, 12 crystals, town, gold refinery, blue workshop, avatar, compact HUD and mission card; no red errors |
| Unobstructed view | Gather, sell, resize the window | No persistent center message; brief feedback stays inside the left HUD; distant crystal labels are hidden |
| Mission details | Toggle TOWN MISSION + | Story expands and collapses at the side; shop remains usable |
| Town repairs | Deliver 20, 60, 120, 200 cumulative energy | Pump, clinic, homes, bridge restore in order; mission advances; residents move home at completion |
| Bridge | Approach before/after final repair | Crossing blocks access before repair and is walkable afterward |
| Gather | Activate a nearby crystal prompt | Initially +2 energy outside pulse, +4 during pulse; zero coins |
| Range | Walk away from a crystal | Its prompt disappears; distant remote request cannot gather |
| Full tank | Continue until 20 energy | Meter says FULL; further gathering adds nothing |
| Refinery | Use Sell near the gold station | Tank empties; 20 energy yields 60 coins |
| Double sell | Sell again | Zero additional coins |
| Too poor | With fewer than 90 coins, try the Field tank | Message reports missing coins; tank level and balance unchanged |
| First upgrade | With 60 coins, buy Copper at workshop | Exactly 60 spent; normal extraction becomes 4 |
| Distant buy/sell | Use HUD buttons away from the stations | Clear move-closer message; no economy changes |
| Shared depletion | Empty a crystal | Prompt disables; label says Recharging; returns with 16 energy after 8 seconds |
| Pulse | Watch one complete 45-second cycle | Active from second 35 to second 45; HUD/portal match and extraction doubles |
| Death | Reset character after earning coins/energy | Respawn works; HUD and session balance remain |
| Max tiers | Earn and purchase all tiers | No further cost is charged; panel says fully upgraded |
| Leave | Stop Test and start again | Balance and equipment reset, as disclosed |

Avoid assuming every click yields exactly 2: node reserves, remaining tank space, tool tier, and pulse phase may reduce or increase an individual gather. Use the server feedback and meter to track the actual total.

## Two-client test

Select **Server & Clients** in Studio's testing controls, choose **2 clients**, and start. See [current Studio instructions](https://create.roblox.com/docs/studio/testing-modes) if the controls differ.

1. Move both avatars to the same fresh crystal. Alternate gathers, then activate prompts at nearly the same time. Together they must receive at most 16 energy before recharge.
2. After depletion, both clients must see the disabled crystal. Both should see it return after roughly 8 seconds.
3. Have player A sell and buy while B watches. B's inventory, coins, and equipment must stay unchanged. A's Coins value in the player list should update.
4. Watch a pulse from both windows. They must agree on its active state, allowing for small display latency.
5. Reset A's character, then end A's client session. B must continue gathering without server errors. There is no saved profile to restore when A rejoins.
6. Repeat with Studio network latency simulation enabled. Check that rapid or delayed actions never duplicate energy or charges. A delayed UI snapshot must not determine a price or reward.

## Request validation checks

Use these only in your own Studio playtest. Select the **client** context and open Studio's Command Bar. Check your UI and the server Output after each request. None should grant energy or coins.

```lua
local remote = game.ReplicatedStorage.RiftNet.Action
remote:FireServer("GiveCoins", 999999)
remote:FireServer("Gather", { Name = "pretend crystal" })
remote:FireServer("Gather", workspace.RiftWorld.Island)
remote:FireServer({})
```

Wait at least a second between checks so each tests validation rather than only the rate limiter. While far from all crystals, try a real registered crystal:

```lua
game.ReplicatedStorage.RiftNet.Action:FireServer("Gather", workspace.RiftWorld.Crystal_1)
```

While far from the workshop, try buying with a fabricated price. The distance check must reject it, and the server never uses that price:

```lua
game.ReplicatedStorage.RiftNet.Action:FireServer("BuyTool", -100000)
```

Test rapid requests near a crystal: at most one gather may succeed per 0.45 seconds across all nodes. Test while the character is dead: gather, sell, and upgrades must fail. Changing a client label or local Config table must not change server-owned balances.

## Device and interface checks

- Use Studio's **Device Simulator** for a narrow phone portrait view, phone landscape, and desktop.
- Verify tank/coins remain readable; the shop opens, closes, and fits; touch prompts and buttons respond; HUD buttons leave room for movement/jump controls.
- Verify messages do not obscure purchase choices. Resize the viewport during a test and after resetting the avatar.
- Check with keyboard/mouse and actual touch if available. Gamepad prompt binding is included, but full controller navigation is not claimed as tested.

## Release gate

All Studio checks are pending until run in Roblox Studio. Command-line tests cannot establish that spawning, rendering, input, replication, or actual engine ProximityPrompts work. Mark any failures with client/server Output, reproduction steps, and the device/test mode before making the prototype public.

## Version 2 cooperative checks

One player sells 20 energy while another watches: both see the pump restored and the clinic mission. Only the seller earns coins. Selling an empty tank, sending a fabricated amount, or selling out of range must add no town progress. Joining a server with existing repairs shows the current objective. Leaving resets personal balances but must not erase repairs for players who remain. A fresh server starts from zero. The town chapter requires 200 cumulative energy across all players.
