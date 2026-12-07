local root = game:GetService("ServerScriptService"):WaitForChild("RiftServer")
local World = require(root.World)
local Profile = require(game:GetService("ReplicatedStorage").Shared.Profile)
assert(not require(root.Settings).EnableCloudSaves)
local world = World.build()
local data = { sessions = {}, cloud = false }
local snapshots = {}
local gameService = require(root.GameService).new(world, data, {
	Snapshot = {
		FireClient = function(_, player, snapshot)
			snapshots[player] = snapshot
		end,
	},
	Effect = { FireAllClients = function() end },
})
local char = Instance.new("Model", workspace)
local part = Instance.new("Part", char)
part.Size = Vector3.new(2, 2, 1)
part.Name, part.Anchored, char.PrimaryPart = "HumanoidRootPart", true, part
Instance.new("Humanoid", char)
local player = { Parent = true, Character = char, attributes = {} }
function player:SetAttribute(key, value)
	self.attributes[key] = value
end
function player:GetAttribute(key)
	return self.attributes[key]
end
local function act(action, arg)
	gameService.times[player] = {}
	gameService:handle(player, action, arg)
end
local function move(node, offset)
	char:PivotTo(CFrame.new(node.Position + offset))
	assert(gameService:near(player, node), "unreachable from supplied test position")
end
for _, race in { "Elf", "Dwarf", "Barbarian", "Vampire", "Ghoul" } do
	local profile = Profile.new()
	assert(Profile.choose(profile, race))
	profile.Arrived, profile.Role = true, "Warrior"
	assert(Profile.ensureGathererKit(profile))
	data.sessions[player] = { data = profile }
	for seam = 1, 8 do
		local seamId = race .. "Ore" .. seam
		local seamPart = assert(world.nodes[seamId]).part
		local across = if seam <= 4 then 6 else -6
		char:PivotTo(CFrame.new(seamPart.Position + Vector3.new(across, 1, 0)))
		assert(
			gameService:near(player, seamPart),
			seamId .. " straight approach blocked from the mine interior"
		)
	end
	local id = race .. "Ore2"
	local ore = assert(world.nodes[id]).part
	char:PivotTo(CFrame.new(ore.Position + Vector3.new(-5, 1, 0)))
	assert(not World.visible(char, ore, ore.Position), race .. " outside-wall ray unexpectedly clear")
	act("Gather", id)
	assert(
		not profile.Inventory.Iron and profile.Wildlands.MiningXP == 0,
		race .. " mine wall failed to block ore"
	)
	move(ore, Vector3.new(6, 1, 0))
	act("Gather", id)
	assert(
		profile.Inventory.Iron == 1 and profile.Wildlands.MiningXP == 5,
		race
			.. " accessible seam failed: "
			.. (snapshots[player] and snapshots[player].Message or "missing snapshot")
	)
	local forge = assert(world.forges[race])
	move(forge, Vector3.new(0, 2, 5))
	act("Craft", "SmeltIron")
	assert(
		profile.Inventory.IronIngot == 1 and not profile.Inventory.Iron and profile.ForgeXP == 0,
		race .. " forge failed to smelt normally"
	)
	print("RIFT_U7_ENGINE_PASS", race)
end
local p = data.sessions[player].data
p.ForgeXP = 30
assert(Profile.add(p, "IronIngot", 2) and Profile.add(p, "Riverwood", 4))
act("Craft", "ForesterHatchet")
act("Craft", "HerbalistKnife")
assert(p.Inventory.ForesterHatchet == 1 and p.Inventory.HerbalistKnife == 1)
act("Equip", "ForesterHatchet")
local wood = world.nodes.GhoulWood1.part
move(wood, Vector3.new(0, 1, 5))
act("Gather", "GhoulWood1")
assert(p.Inventory.Riverwood == 4 and p.Wildlands.WoodcuttingXP == 5, "Forester Hatchet live geometry failed")
act("Equip", "HerbalistKnife")
local herb = world.nodes.GhoulBogreed1.part
move(herb, Vector3.new(0, 1, 5))
act("Gather", "GhoulBogreed1")
assert(
	p.Inventory.Bogreed == 3 and p.Wildlands.BotanyXP == 5 and p.Wildlands.HerbalXP == 0,
	"Herbalist Knife live geometry failed"
)
print("RIFT_U7_ENGINE_COMPLETE")

local visitor = Profile.new()
assert(Profile.choose(visitor, "Elf"))
visitor.Arrived, visitor.Role = true, "Warrior"
visitor.Wildlands.MiningXP = 49
visitor.ForgeXP = 70
assert(Profile.ensureGathererKit(visitor))
assert(Profile.add(visitor, "TemperedMiningPick", 1) and Profile.add(visitor, "WardCoat", 1))
assert(Profile.equip(visitor, "WardCoat"))
data.sessions[player] = { data = visitor }
local torso = Instance.new("Part", char)
torso.Name, torso.Anchored, torso.CFrame = "Torso", true, part.CFrame

local entrance = Vector3.new(308, 3, -15)
local chamber = Vector3.new(308, 3, -93)
local trail = Vector3.new(269, 3, -15)
local walk = RaycastParams.new()
walk.FilterType = Enum.RaycastFilterType.Exclude
walk.FilterDescendantsInstances = { char }
walk.RespectCanCollide = true
for _, section in { { trail, entrance }, { entrance, chamber } } do
	local from, to = section[1], section[2]
	local obstruction = workspace:Blockcast(CFrame.new(from), Vector3.new(3, 4.5, 2), to - from, walk)
	assert(
		not obstruction,
		"walk to Irondeep Lower Gallery is blocked by " .. (obstruction and obstruction.Instance.Name or "")
	)
end

local first = world.nodes.IrondeepMithril1
local second = world.nodes.IrondeepMithril2
assert(first.item == "MithrilOre" and second.item == "MithrilOre" and first.personal and second.personal)
char:PivotTo(CFrame.new(first.part.Position + Vector3.new(-5, 1, 0)))
assert(not World.visible(char, first.part, first.part.Position), "outside wall must block the Mithril seam")
act("Gather", "IrondeepMithril1")
assert(not visitor.Inventory.MithrilOre and visitor.Wildlands.MiningXP == 49)
move(first.part, Vector3.new(6, 1, 0))
act("Gather", "IrondeepMithril1")
assert(not visitor.Inventory.MithrilOre and snapshots[player].Message:find("Tempered Mining Pick", 1, true))
assert(Profile.equip(visitor, "TemperedMiningPick"))
act("Gather", "IrondeepMithril1")
assert(not visitor.Inventory.MithrilOre and snapshots[player].Message:find("50 XP", 1, true))
visitor.Wildlands.MiningXP = 50
act("Gather", "IrondeepMithril1")
assert(visitor.Inventory.MithrilOre == 1 and visitor.Wildlands.MiningXP == 55)
act("Gather", "IrondeepMithril1")
assert(visitor.Inventory.MithrilOre == 1 and snapshots[player].Message:find("replenishes", 1, true))
move(second.part, Vector3.new(-6, 1, 0))
act("Gather", "IrondeepMithril2")
assert(visitor.Inventory.MithrilOre == 2 and visitor.Wildlands.MiningXP == 60)
print("RIFT_U8_GALLERY_AND_MITHRIL_PASS")

move(world.forges.Dwarf, Vector3.new(0, 2, 5))
for _ = 1, 2 do
	act("Craft", "SmeltMithril")
end
assert(visitor.Inventory.MithrilIngot == 2 and not visitor.Inventory.MithrilOre and visitor.ForgeXP == 70)
act("Craft", "MithrilWardCoat")
assert(
	visitor.Equipment.Armor == "MithrilWardCoat"
		and visitor.ForgeXP == 80
		and not visitor.Inventory.MithrilIngot
)
assert(char.ArmorFeatures:GetAttribute("ArmorName") == "Mithril Ward Coat")
assert(Profile.decode(visitor).Equipment.Armor == "MithrilWardCoat")
print("RIFT_U8_SMELTING_AND_COAT_PASS")

char:Destroy()
world.root:Destroy()
print("RIFT_U8_ENGINE_COMPLETE")
