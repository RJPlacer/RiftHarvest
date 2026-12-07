-- Isolated engine probe. Advances the weather clock while exercising the normal crop and camp actions.
task.wait(2)
local folder = game:GetService("ServerScriptService"):WaitForChild("RiftServer")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Weather = require(folder.WeatherService)
local World = require(folder.World)
local Profile = require(shared.Profile)
local world = World.build()
local snapshots = {}
local data = { sessions = {}, cloud = false }
local service = require(folder.GameService).new(world, data, {
	Snapshot = {
		FireClient = function(_, player, snapshot)
			snapshots[player] = snapshot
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
local player = { Character = c, Parent = true, attributes = {} }
function player:SetAttribute(key, value)
	self.attributes[key] = value
end
function player:GetAttribute(key)
	return self.attributes[key]
end
local p = Profile.new()
assert(Profile.choose(p, "Barbarian"))
p.Arrived = true
local session = { data = p }
data.sessions[player] = session
local valley = world.highlands
local function action(name)
	service.times[player] = {}
	service:handle(player, "Wildlands", name)
end
local function near(part)
	c:PivotTo(CFrame.new(part.Position + Vector3.new(0, 2, 6)))
	assert(service:near(player, part), "approach is blocked at " .. part.Name)
end
near(valley.seed)
action("Seed")
near(valley.field)
action("Plant")
assert(Profile.cropStatus(p, os.time()) == "Needs water")
local now = os.clock()
service.weatherStarted = now - 110
for tick = 0, 5 do
	Weather.step(service, now + tick)
end
assert(Profile.cropStatus(p, os.time()) == "Growing", "rain failed to start the crop")
assert(
	session.wetness >= Weather.DrenchedAt and not session.weatherCovered,
	"open terrace did not soak player"
)
local watered = p.Wildlands.WateredAt
c:PivotTo(CFrame.new(29, 4, 555))
for tick = 6, 9 do
	Weather.step(service, now + tick)
end
assert(session.wetness == 0 and session.weatherCovered, "longhouse roof failed to dry player")
assert(p.Wildlands.WateredAt == watered, "continuous rain reset crop")
assert(Profile.add(p, "CampKit", 1))
near(valley.campSites[1])
action("Camp1")
action("Pitch")
assert(service.camps[player], "camp was not pitched")
c:PivotTo(CFrame.new(service.camps[player].warmth + Vector3.new(0, 3, 0)))
session.wetness = 100
Weather.step(service, now + 10)
assert(session.weatherCovered and session.wetness == 75, "campfire failed to shelter player")
service:send(player)
assert(snapshots[player].Drenched and snapshots[player].WeatherCovered)
service:remove(player)
c:Destroy()
world.root:Destroy()
print("RIFT_WEATHER_ENGINE_COMPLETE")
