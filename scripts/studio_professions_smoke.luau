-- Stages inventory and time so rank gates, a real hearth and a real camp can be exercised.
task.wait(2)
local folder = game:GetService("ServerScriptService"):WaitForChild("RiftServer")
local Profile = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Profile)
local World = require(folder.World)
local Weather = require(folder.WeatherService)
local world = World.build()
local snapshots = {}
local data = { sessions = {}, cloud = false }
local service = require(folder.GameService).new(world, data, {
	Snapshot = {
		FireClient = function(_, p, snapshot)
			snapshots[p] = snapshot
		end,
	},
	Effect = { FireAllClients = function() end },
})
local c = Instance.new("Model")
local root = Instance.new("Part")
root.Name, root.Anchored, root.Parent = "HumanoidRootPart", true, c
c.PrimaryPart = root
local human = Instance.new("Humanoid")
human.Parent = c
c.Parent = workspace
local player = { Character = c, Parent = true, attrs = {} }
function player:SetAttribute(key, value)
	self.attrs[key] = value
end
function player:GetAttribute(key)
	return self.attrs[key]
end
local p = Profile.new()
assert(Profile.choose(p, "Barbarian"))
p.Arrived = true
local session = { data = p }
data.sessions[player] = session
local valley = world.highlands
local function request(action, arg)
	service.times[player] = {}
	service:handle(player, action, arg)
end
local function near(part)
	c:PivotTo(CFrame.new(part.Position + Vector3.new(0, 2, 6)))
	assert(service:near(player, part), "approach is blocked at " .. part.Name)
end

near(valley.field)
p.Wildlands.FarmerXP = 30
p.Wildlands.Planted, p.Wildlands.Enriched, p.Wildlands.WateredAt = true, true, os.time() - 75
request("Wildlands", "Harvest")
assert(p.Inventory.HighlandOats == 5 and p.Inventory.HighlandSeed == 1 and p.Wildlands.FarmerXP == 40)
assert(Profile.add(p, "HighlandOats", 13) and Profile.add(p, "RiverPerch", 2))
assert(Profile.add(p, "Venison", 1) and Profile.add(p, "Herbs", 1) and Profile.add(p, "CampKit", 1))
request("Wildlands", "Porridge")
assert(p.Wildlands.CookXP == 0, "remote cooking changed progress")
near(valley.hearth)
request("Wildlands", "CopperfinChowder")
assert(snapshots[player].Message == "Requires Cook rank 1." and p.Inventory.RiverPerch == 2)
for _ = 1, 3 do
	request("Wildlands", "Porridge")
end
assert(p.Wildlands.CookXP == 30 and p.Role == "")
request("Wildlands", "CopperfinChowder")
assert(p.Wildlands.CookXP == 45 and p.Inventory.CopperfinChowder == 1)

near(valley.campSites[1])
request("Wildlands", "Camp1")
request("Wildlands", "Pitch")
request("Wildlands", "WayleafStew")
assert(snapshots[player].Message == "Requires Cook rank 2." and p.Inventory.Venison == 1)
request("Wildlands", "CopperfinChowder")
request("Wildlands", "Porridge")
request("Wildlands", "Porridge")
request("Wildlands", "WayleafStew")
assert(p.Wildlands.CookXP == 100 and p.Inventory.WayleafStew == 1 and snapshots[player].Panel == "Camp")

c:PivotTo(CFrame.new(2, 4, 610))
local now = os.clock()
service.weatherStarted = now - 120
session.wetness = 90
human.Health = 40
request("Use", "CopperfinChowder")
Weather.step(service, os.clock())
service:send(player)
assert(snapshots[player].Weather == "Rain" and not snapshots[player].WeatherCovered)
assert(session.wetness < 90 and snapshots[player].WarmSeconds > 0 and human.Health == 52)
session.mealWarmUntil = now
local dry = session.wetness
Weather.step(service, os.clock() + 1)
assert(session.wetness > dry)
local restored = assert(Profile.decode(p))
assert(restored.Version == 7 and restored.Wildlands.CookXP == 100 and restored.Inventory.WayleafStew == 1)
service:remove(player)
c:Destroy()
world.root:Destroy()
print("RIFT_PROFESSIONS_ENGINE_COMPLETE")
