-- Uses native stations and avatar torsos while staging recipe ingredients and XP.
task.wait(2)
local folder = game:GetService("ServerScriptService"):WaitForChild("RiftServer")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Profile = require(shared.Profile)
local World = require(folder.World)
local Journey = require(folder.JourneyService)
local Weather = require(folder.WeatherService)
local world = World.build()
local snapshots = {}
local data = { sessions = {}, cloud = false }
local service = require(folder.GameService).new(world, data, {
	Snapshot = {
		FireClient = function(_, p, status)
			snapshots[p] = status
		end,
	},
	Effect = { FireAllClients = function() end },
})

local function smith(race, torsoName)
	local c = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name, root.Anchored, root.Parent = "HumanoidRootPart", true, c
	c.PrimaryPart = root
	local torso = Instance.new("Part")
	torso.Name, torso.Size, torso.Anchored, torso.CanCollide, torso.CanQuery =
		torsoName, Vector3.new(2, 2, 1), true, false, false
	torso.Parent = c
	local human = Instance.new("Humanoid")
	human.Parent = c
	c.Parent = workspace
	local player = { Character = c, Parent = true, attrs = {} }
	function player:SetAttribute(k, v)
		self.attrs[k] = v
	end
	function player:GetAttribute(k)
		return self.attrs[k]
	end
	local profile = Profile.new()
	assert(Profile.choose(profile, race))
	profile.Arrived = true
	local session = { data = profile }
	data.sessions[player] = session
	local function action(name, arg)
		service.times[player] = {}
		service:handle(player, name, arg)
	end
	local function near(part)
		c:PivotTo(CFrame.new(part.Position + Vector3.new(0, 2, 6)))
		assert(service:near(player, part), "blocked approach to " .. part.Name)
	end
	local function visual(name)
		local armor = c:FindFirstChild("ArmorFeatures")
		assert(armor and armor:GetAttribute("ArmorName") == name and #armor:GetChildren() == 5)
		for _, part in armor:GetChildren() do
			assert(
				part.WeldConstraint.Part0 == torso
					and part.Massless
					and not part.CanCollide
					and not part.CanQuery
			)
		end
	end
	return player, session, c, action, near, visual
end

local elf, briar, first, doBriar, nearBriar, briarVisual = smith("Elf", "Torso")
briar.data.ForgeXP = 20
assert(Profile.add(briar.data, "GrowthEssence", 1) and Profile.add(briar.data, "IronIngot", 2))
assert(Profile.add(briar.data, "RiftHide", 2))
nearBriar(world.highlands.refinery)
doBriar("Wildlands", "BriarInlay")
assert(snapshots[elf].Message == "Requires Blacksmith rank 1." and briar.data.Inventory.GrowthEssence == 1)
nearBriar(world.villageForge)
doBriar("Craft", "WardCoat")
doBriar("Equip", "WardCoat")
assert(briar.data.ForgeXP == 30 and briar.data.Equipment.Armor == "WardCoat")
nearBriar(world.highlands.refinery)
doBriar("Wildlands", "BriarInlay")
nearBriar(world.villageForge)
doBriar("Craft", "BriarWardCoat")
assert(briar.data.Equipment.Armor == "BriarWardCoat" and snapshots[elf].Stats.Defense == 8)
briarVisual("Briar Ward Coat")
first:PivotTo(CFrame.new(2, 4, 610))
local now = os.clock()
service.weatherStarted = now - 115
service.lastWeatherTick = now - 1
Weather.step(service, now)
assert(math.abs(briar.wetness - 6.5) < 0.01 and not briar.weatherCovered)
doBriar("Equip", "BriarWardCoat")
assert(not first:FindFirstChild("ArmorFeatures") and snapshots[elf].Stats.Defense == 1)
data.sessions[elf] = nil
first:Destroy()
print("RIFT_BRIAR_ARMOR_PASS")

local ghoul, gloam, second, doGloam, nearGloam, gloamVisual = smith("Ghoul", "UpperTorso")
gloam.data.ForgeXP = 60
gloam.data.Wildlands.HerbalXP = 10
for _, item in { "Nightleaf", "Bogreed", "Void_Common", "Crimson_Common", "Essence", "WardCoat", "Herbs" } do
	assert(Profile.add(gloam.data, item, 1))
end
nearGloam(world.darkHomelands.Marsh.still)
doGloam("Region", "GloamInlay")
assert(snapshots[ghoul].Message == "Requires Herbalist rank 1." and gloam.data.Inventory.Void_Common == 1)
doGloam("Region", "BrewVeil")
doGloam("Region", "GloamInlay")
nearGloam(world.villageForge)
doGloam("Equip", "WardCoat")
doGloam("Craft", "GloamWardCoat")
assert(snapshots[ghoul].Message == "Requires Blacksmith rank 2." and gloam.data.Inventory.GloamInlay == 1)
doGloam("Craft", "Ration")
doGloam("Craft", "GloamWardCoat")
assert(gloam.data.Equipment.Armor == "GloamWardCoat" and snapshots[ghoul].Stats.Resistance == 10)
gloamVisual("Gloam Ward Coat")
now = os.clock()
gloam.vitals.Mana, gloam.vitals.Updated = 15, now - 1
assert(Journey.vitals(gloam, now).Mana == 18)
assert(Profile.decode(gloam.data).Equipment.Armor == "GloamWardCoat")
second:Destroy()
world.root:Destroy()
print("RIFT_GLOAM_ARMOR_PASS")
print("RIFT_ARMOR_ENGINE_COMPLETE")
