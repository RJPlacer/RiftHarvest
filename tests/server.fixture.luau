-- The runner injects the actual Main.server.luau into this isolated service mock.
-- This checks server decisions, not Roblox engine rendering/input/replication.
local NativeConfig = require("../src/shared/Config")
local NativeEconomy = require("../src/shared/Economy")
local NativeRules = require("../src/shared/Rules")
local NativeTown = require("../src/shared/Town")
local count = 0
local function equal(actual, expected)
	assert(actual == expected, "expected " .. tostring(expected) .. ", got " .. tostring(actual))
end
local function check(name, run)
	run(); count += 1; print("PASS server / " .. name)
end
local function signal()
	local callbacks = {}
	return {
		Connect = function(_, callback) table.insert(callbacks, callback) end,
		Fire = function(_, ...) for _, callback in callbacks do callback(...) end end,
	}
end
local function position(x)
	return setmetatable({ X = x }, { __sub = function(a, b) return { Magnitude = math.abs(a.X - b.X) } end })
end
local function boot()
	local now, spawned = 0, {}
	local created = {}
	local Instance = {}
	function Instance.new(class)
		local object = { _instance = true, ClassName = class, Attributes = {}, OnServerEvent = signal(), Received = {} }
		function object:SetAttribute(key, value) self.Attributes[key] = value end
		function object:GetAttribute(key) return self.Attributes[key] end
		function object:FireClient(player, data, message, open) self.Received[player] = { Data = data, Message = message, Open = open } end
		table.insert(created, object)
		return object
	end
	local function typeof(value)
		return if type(value) == "table" and value._instance then "Instance" else type(value)
	end
	local workspace = { GetServerTimeNow = function() return now end }
	local os = { clock = function() return now end }
	local Color3 = { fromRGB = function(r, g, b) return { r, g, b } end }
	local task = {
		spawn = function(callback)
			local thread = coroutine.create(callback)
			table.insert(spawned, thread)
			local ok, err = coroutine.resume(thread); assert(ok, err)
		end,
		wait = function() coroutine.yield() end,
	}
	local function player(name)
		local root = { Position = position(0), IsA = function(_, class) return class == "BasePart" end }
		local human = { Health = 100 }
		local character = {
			FindFirstChildOfClass = function(_, class) return if class == "Humanoid" then human else nil end,
			FindFirstChild = function(_, child) return if child == "HumanoidRootPart" then root else nil end,
		}
		return { Name = name, Character = character, Root = root, Human = human }
	end
	local a, b = player("A"), player("B")
	local Players = { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return { a, b } end }
	local ReplicatedStorage = { Shared = { Config = "Config", Economy = "Economy", Rules = "Rules", Town = "Town" } }
	local game = { GetService = function(_, name) return if name == "Players" then Players else ReplicatedStorage end }
	local script = { Parent = { World = "World" } }
	local world = { Nodes = {}, NodeByPart = {}, Sell = { Position = position(20) }, Shop = { Position = position(40) }, SellPrompt = { Triggered = signal() }, ShopPrompt = { Triggered = signal() }, Rift = {}, RiftLabel = {} }
	for _ = 1, 2 do
		local part = { _instance = true, Position = position(0) }
		local node = { Part = part, Remaining = 16, ReadyAt = 0, Prompt = { Triggered = signal() } }
		table.insert(world.Nodes, node); world.NodeByPart[part] = node
	end
	local WorldMock = {
		build = function() return world end,
		updateNode = function(node, pulse) node.Prompt.Enabled = node.Remaining > 0; node.Pulse = pulse end,
		updateTown = function(_, completed) world.Repaired = completed end,
	}
	local modules = { Config = NativeConfig, Economy = NativeEconomy, Rules = NativeRules, Town = NativeTown, World = WorldMock }
	local function require(key) return modules[key] end
	--[[SERVER_SOURCE]]
	local remote, response
	for _, object in created do
		if object.Name == "Action" then remote = object end
		if object.Name == "Feedback" then response = object end
	end
	local env = { A = a, B = b, World = world, Players = Players }
	function env.time(value) now = value end
	function env.request(who, name, target) remote.OnServerEvent:Fire(who, name, target) end
	function env.data(who)
		now += 1.1; env.request(who, "Sync")
		return response.Received[who].Data
	end
	function env.latest(who) return response.Received[who] and response.Received[who].Data end
	function env.tick(value)
		now = value
		for _, thread in spawned do local ok, err = coroutine.resume(thread); assert(ok, err) end
	end
	return env
end

check("malformed and unknown remote payloads are ignored", function()
	local e = boot()
	e.time(1); e.request(e.A, {})
	e.time(2); e.request(e.A, "GiveCoins", 999999)
	e.time(3); e.request(e.A, "Gather", { Name = "fake" })
	e.time(4); e.request(e.A, "Gather", { _instance = true })
	local data = e.data(e.A); equal(data.Energy, 0); equal(data.Coins, 0)
end)
check("registered nodes still require proximity", function()
	local e = boot(); e.A.Root.Position = position(100)
	e.time(1); e.request(e.A, "Gather", e.World.Nodes[1].Part)
	equal(e.data(e.A).Energy, 0); equal(e.World.Nodes[1].Remaining, 16)
end)
check("dead characters cannot use nodes or stations", function()
	local e = boot(); e.A.Human.Health = 0
	e.time(1); e.World.Nodes[1].Prompt.Triggered:Fire(e.A)
	e.A.Root.Position = position(20); e.time(2); e.request(e.A, "Sell")
	e.A.Root.Position = position(40); e.time(3); e.request(e.A, "BuyTool", -999)
	local data = e.data(e.A); equal(data.Energy, 0); equal(data.Coins, 0); equal(data.ToolLevel, 1)
end)
check("switching nodes cannot bypass extraction cooldown", function()
	local e = boot()
	e.time(1); e.request(e.A, "Gather", e.World.Nodes[1].Part)
	e.time(1.13); e.request(e.A, "Gather", e.World.Nodes[2].Part)
	e.time(1.46); e.request(e.A, "Gather", e.World.Nodes[2].Part)
	equal(e.data(e.A).Energy, 4)
end)
check("prompt and remote routes share extraction cooldown", function()
	local e = boot()
	e.time(1); e.World.Nodes[1].Prompt.Triggered:Fire(e.A)
	e.time(1.2); e.request(e.A, "Gather", e.World.Nodes[2].Part)
	e.time(1.3); e.World.Nodes[2].Prompt.Triggered:Fire(e.A)
	e.time(1.46); e.World.Nodes[2].Prompt.Triggered:Fire(e.A)
	equal(e.data(e.A).Energy, 4)
end)
check("two players cannot both receive the last unit", function()
	local e = boot(); local node = e.World.Nodes[1]; node.Remaining = 1
	e.time(1); node.Prompt.Triggered:Fire(e.A); node.Prompt.Triggered:Fire(e.B)
	equal(e.data(e.A).Energy + e.data(e.B).Energy, 1)
	equal(node.Remaining, 0); equal(node.Prompt.Enabled, false)
end)
check("selling, upgrades, and player isolation use server balances", function()
	local e = boot()
	for step = 1, 10 do
		e.time(step * 0.5)
		e.request(e.A, "Gather", e.World.Nodes[if step <= 8 then 1 else 2].Part)
	end
	e.time(6); e.request(e.A, "Sell") -- Too far from refinery.
	equal(e.data(e.A).Energy, 20); equal(e.data(e.A).Coins, 0)
	e.A.Root.Position = position(20); e.time(10); e.request(e.A, "Sell")
	e.time(10.4); e.request(e.A, "Sell")
	equal(e.data(e.A).Coins, 60); equal(e.data(e.A).Energy, 0)
	e.time(14); e.request(e.A, "BuyTool", -999) -- Too far from workshop.
	equal(e.data(e.A).ToolLevel, 1)
	e.A.Root.Position = position(40); e.time(16); e.request(e.A, "BuyTool", -999)
	local data = e.data(e.A); equal(data.ToolLevel, 2); equal(data.Coins, 0)
	e.time(18); e.request(e.A, "BuyTool") -- Insufficient funds.
	equal(e.data(e.A).ToolLevel, 2)
	equal(e.data(e.B).Coins, 0); equal(e.data(e.B).ToolLevel, 1)
end)
check("depleted nodes return only when their timer expires", function()
	local e = boot(); local node = e.World.Nodes[1]; node.Remaining = 2
	e.time(1); node.Prompt.Triggered:Fire(e.A)
	e.tick(8.99); equal(node.Remaining, 0); equal(node.Prompt.Enabled, false)
	e.tick(9); equal(node.Remaining, 16); equal(node.Prompt.Enabled, true)
end)
check("server uses pulse timing for rewards", function()
	local e = boot()
	e.tick(35); e.request(e.A, "Gather", e.World.Nodes[1].Part)
	equal(e.data(e.A).Energy, 4)
	e.tick(45.1); e.request(e.A, "Gather", e.World.Nodes[1].Part)
	equal(e.data(e.A).Energy, 6)
end)
check("leaving clears the session and rejoin starts fresh", function()
	local e = boot(); e.time(1); e.World.Nodes[1].Prompt.Triggered:Fire(e.A)
	equal(e.data(e.A).Energy, 2)
	e.Players.PlayerRemoving:Fire(e.A)
	e.time(3); e.request(e.A, "Gather", e.World.Nodes[1].Part)
	equal(e.World.Nodes[1].Remaining, 14)
	e.Players.PlayerAdded:Fire(e.A)
	equal(e.data(e.A).Energy, 0)
end)
check("refinery sales advance the shared town exactly once", function()
	local e = boot()
	for step = 1, 10 do
		e.time(step * 0.5); e.request(e.A, "Gather", e.World.Nodes[if step <= 8 then 1 else 2].Part)
	end
	e.A.Root.Position = position(20); e.time(7); e.request(e.A, "Sell")
	equal(e.latest(e.A).Town.Completed, 1); equal(e.latest(e.B).Town.Completed, 1)
	equal(e.latest(e.A).Coins, 60); equal(e.latest(e.B).Coins, 0)
	equal(e.World.Repaired, 1)
	e.time(8); e.request(e.A, "Sell")
	equal(e.latest(e.A).Town.Current, 0); equal(e.latest(e.A).Town.Completed, 1)
end)
check("gathering and rejected sales cannot progress the town", function()
	local e = boot(); e.time(1); e.request(e.A, "Gather", e.World.Nodes[1].Part)
	e.time(2); e.request(e.A, "Sell")
	equal(e.data(e.A).Town.Current, 0)
	e.A.Root.Position = position(20); e.time(4); e.request(e.A, "Sell")
	equal(e.latest(e.A).Town.Current, 2); equal(e.latest(e.B).Town.Current, 2)
end)
check("client cannot supply a town contribution amount", function()
	local e = boot(); e.A.Root.Position = position(20)
	e.time(1); e.request(e.A, "Sell", 999999)
	equal(e.latest(e.A).Town.Current, 0); equal(e.World.Repaired, 0)
end)
check("rejoining does not erase the server's town", function()
	local e = boot(); e.time(1); e.World.Nodes[1].Prompt.Triggered:Fire(e.A)
	e.A.Root.Position = position(20); e.time(2); e.request(e.A, "Sell")
	e.Players.PlayerRemoving:Fire(e.A); e.Players.PlayerAdded:Fire(e.A)
	local data = e.data(e.A); equal(data.Energy, 0); equal(data.Coins, 0); equal(data.Town.Current, 2)
end)
print("Server integration (mock services): " .. count .. " tests passed.")
