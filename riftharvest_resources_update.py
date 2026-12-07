"""RiftHarvest: renewable regional resources and starter gathering tools.
Run from the repository root. Existing equipment edits are preserved with
--allow-local-changes. All anchors validated before writing; rollback on formatter failure.
"""
from pathlib import Path
from datetime import datetime
import subprocess
import sys

root = Path.cwd()
changes = {}
new_files = set()

def read(path):
    if path not in changes:
        changes[path] = (root / path).read_text(encoding='utf-8')
    return changes[path]

def replace(path, old, new):
    data = read(path)
    if data.count(old) != 1:
        raise ValueError(f'{path}: expected one anchor, found {data.count(old)}: {old[:110]!r}. No files written.')
    changes[path] = data.replace(old, new, 1)

def create(path, content):
    if (root / path).exists():
        raise ValueError(f'{path} already exists. No files written.')
    new_files.add(path)
    changes[path] = content

p = 'src/shared/Profile.luau'
replace(p, '\tMiningPick = {\n', '''\tGathererKit = {
		Name = "Starter Gatherer Kit",
		Kind = "Tool",
		Quality = "Common",
		Slot = "Tool",
		Unique = true,
		Bound = true,
		Description = "Bound starter hatchet, pick and herb knife. Equip to chop trees, mine ore, cut herbs and extract mana crystals. Uses no pack capacity.",
	},
	MiningPick = {
''')
replace(p, '\t\tName = "Bog Iron",', '\t\tName = "Iron Ore",')
replace(p, 'Ore recovered along the old mining trails.', 'Common forge-grade ore mined from local rock seams. Each homeland has its own source.')
replace(p, 'Adds one ore to iron deposits while equipped.', 'An improved mining tool. Mine two iron ore per deposit; also extracts mana crystals. Switch to the Gatherer Kit for trees and herbs.')
replace(p, '''	for _, amount in data.Inventory do
		count += amount
	end
	return count
end
function Profile.add''', '''	for id, amount in data.Inventory do
		-- A bound utility kit is not part of the ordinary carrying limit.
		if id ~= "GathererKit" then
			count += amount
		end
	end
	return count
end
function Profile.add''')
replace(p, 'or Profile.count(data) + amount > 60', 'or Profile.count(data) + (if item == "GathererKit" then 0 else amount) > 60')
replace(p, 'function Profile.remove(data: Data, id: string, amount: number): boolean\n', '''function Profile.ensureGathererKit(data: Data): boolean
	if not data.Arrived or (data.Inventory.GathererKit or 0) > 0 then
		return false
	end
	if not Profile.add(data, "GathererKit", 1) then
		return false
	end
	-- Never replace an existing fishing rod or upgraded pick.
	if not data.Equipment.Tool then
		data.Equipment.Tool = "GathererKit"
	end
	return true
end

function Profile.gatherYield(data: Data, kind: string): number
	local tool = data.Equipment.Tool
	if not tool or (data.Inventory[tool] or 0) < 1 then
		return 0
	end
	if tool == "GathererKit" then
		if kind == "Wood" or kind == "Herb" then
			return 2
		elseif kind == "Ore" or kind == "Crystal" then
			return 1
		end
	elseif tool == "MiningPick" then
		if kind == "Ore" then
			return 2
		elseif kind == "Crystal" then
			return 1
		end
	end
	return 0
end

function Profile.remove(data: Data, id: string, amount: number): boolean
''')
# Bound starter kit is never a consumable or crafting ingredient, and cannot be removed.
replace(p, 'if not validCount(amount, 60) or amount == 0 or (data.Inventory[id] or 0) < amount then', 'if id == "GathererKit" or not validCount(amount, 60) or amount == 0 or (data.Inventory[id] or 0) < amount then')

p = 'src/server/World.luau'
replace(p, 'local DarkHomelands = require(script.Parent.DarkHomelands)', 'local DarkHomelands = require(script.Parent.DarkHomelands)\nlocal Resources = require(script.Parent.ResourceLandscape)')
replace(p, '\tself.darkHomelands = DarkHomelands.build(self, World)\n\treturn self', '\tself.darkHomelands = DarkHomelands.build(self, World)\n\tResources.build(self, World)\n\treturn self')

p = 'src/server/ChapterEnvironment.luau'
replace(p, '''		node(race .. "Herbs", x - 14, -19, "Herbs")
		node(race .. "Iron", x + 21, -44, "Iron")
''', '')
replace(p, '''	for _, x in { 301, 315 } do
		box("Irondeep gallery wall", x, 5, -38, 5, 10, 36, slate, Enum.Material.Rock)
	end
	box("Irondeep passage ceiling", 308, 10, -38, 19, 3, 36, slate, Enum.Material.Rock)
''', '\t-- The expanded Irondeep mine is built by ResourceLandscape.\n')
p = 'src/server/Highlands.luau'
replace(p, '''	for index, z in { 570, 595, 624 } do
		local drift =
			block("Riverwood branches", -41 + index, 0.55, z, 2.3, 0.9, 1.3, timber, Enum.Material.Wood)
		drift.CanCollide = false
		drift.CanQuery = false
		world.nodes["Riverwood" .. index] = { part = drift, item = "Riverwood", ready = 0, safe = true }
	end
''', '\t-- Harvestable woodland is built by ResourceLandscape.\n')
p = 'src/server/DarkHomelands.luau'
replace(p, '''		node(
			if dusk then "Nightleaf patch" else "Silver bogreed patch",
			if dusk then -18 else 13,
			1,
			theme.herb,
			true
		)
''', '\t\t-- Regional herb beds are built by ResourceLandscape.\n')
# Remove now-unused palette fields (plain table keys are safe but no need to retain them).
replace(p, '\t\therb = "Nightleaf",\n', '')
replace(p, '\t\therb = "Bogreed",\n', '')

create('src/server/ResourceLandscape.luau', '''-- Renewable, accessible resources in all five free homelands.
local Resources = {}
local stone = Color3.fromRGB(83, 89, 88)
local oreColor = Color3.fromRGB(146, 112, 81)
local bark = Color3.fromRGB(95, 70, 46)
local leaf = Color3.fromRGB(85, 122, 75)
type Region = {
	id: string,
	name: string,
	mine: Vector3,
	wood: Vector3,
	herbs: Vector3,
	tree: string,
	mineName: string,
	vein: string,
	leaf: Color3,
	special: string?,
	specialAt: Vector3?,
}
local regions: { Region } = {
	{ id = "Elf", name = "Sylvaris", mine = Vector3.new(-218, 0, -48), wood = Vector3.new(-295, 0, 10), herbs = Vector3.new(-281, 0, -24), tree = "Silverleaf timber tree", mineName = "Sylvaris rootstone quarry", vein = "Rootstone iron seam", leaf = Color3.fromRGB(101, 145, 90) },
	{ id = "Dwarf", name = "Irondeep", mine = Vector3.new(308, 0, -38), wood = Vector3.new(229, 0, 6), herbs = Vector3.new(239, 0, -35), tree = "Irondeep pine", mineName = "Irondeep ore gallery", vein = "Mountain iron seam", leaf = Color3.fromRGB(73, 106, 77) },
	{ id = "Barbarian", name = "Grimhorn", mine = Vector3.new(57, 0, 639), wood = Vector3.new(-27, 0, 592), herbs = Vector3.new(-13, 0, 611), tree = "Highland riverwood tree", mineName = "Grimhorn iron mine", vein = "Highland iron seam", leaf = Color3.fromRGB(119, 135, 66) },
	{ id = "Vampire", name = "Nocthar", mine = Vector3.new(-600, 0, -24), wood = Vector3.new(-694, 0, 36), herbs = Vector3.new(-669, 0, -22), tree = "Crimson orchard tree", mineName = "Nocthar redstone mine", vein = "Redstone iron seam", leaf = Color3.fromRGB(119, 53, 70), special = "Nightleaf", specialAt = Vector3.new(-667, 0, -9) },
	{ id = "Ghoul", name = "Hollow Marshes", mine = Vector3.new(705, 0, 36), wood = Vector3.new(594, 0, 45), herbs = Vector3.new(673, 0, 51), tree = "Marsh willow", mineName = "Hollow Marshes raised iron gallery", vein = "Bog-iron seam", leaf = Color3.fromRGB(96, 119, 64), special = "Bogreed", specialAt = Vector3.new(674, 0, 10) },
}

function Resources.build(world, World)
	local parent = Instance.new("Folder")
	parent.Name = "Renewable resource sites"
	parent.Parent = world.root
	local function block(group, name, size, at, color, material, solid)
		local p = World.part(group, name, size, at, color, material)
		p.CanCollide = solid == true
		p.CanQuery = solid == true
		return p
	end
	local function register(id, part, item, kind, seconds)
		assert(not world.nodes[id], "Duplicate resource id: " .. id)
		world.nodes[id] = { part = part, item = item, ready = 0, safe = true, personal = true, gatherKind = kind, cooldown = seconds }
	end
	local function sign(group, text, at)
		local p = block(group, text, Vector3.new(2, 2.8, 0.6), at + Vector3.new(0, 1.4, 0), bark, Enum.Material.WoodPlanks, false)
		World.label(p, text)
	end
	local function tree(group, region, index, at)
		-- Lower trunk is the interaction target, not a loose pickup or canopy.
		local trunk = block(group, region.tree, Vector3.new(1.8, 4.6, 1.8), at + Vector3.new(0, 2.3, 0), bark, Enum.Material.Wood, true)
		local height = 11 + index % 3
		block(group, "Upper trunk", Vector3.new(1.35, height - 4.6, 1.35), at + Vector3.new(0, (height + 4.6) / 2, 0), bark, Enum.Material.Wood, true)
		for _, side in { -1, 1 } do
			local branch = block(group, "Branch", Vector3.new(0.9, 4.8, 0.9), at + Vector3.new(side * 1.6, height - 2.2, 0), bark, Enum.Material.Wood, false)
			branch.CFrame *= CFrame.Angles(0, 0, side * -0.75)
			local crown = block(group, "Canopy", Vector3.new(6.4, 5.2, 6.4), at + Vector3.new(side * 2.2, height, 0), region.leaf or leaf, Enum.Material.Grass, false)
			crown.Shape = Enum.PartType.Ball
		end
		local top = block(group, "Crown", Vector3.new(6.4, 5.6, 6.4), at + Vector3.new(0, height + 2.4, 0), region.leaf or leaf, Enum.Material.Grass, false)
		top.Shape = Enum.PartType.Ball
		register(region.id .. "Wood" .. index, trunk, "Riverwood", "Wood", 25)
	end
	local function herb(group, region, index, at, item)
		local tint = if item == "Nightleaf" then Color3.fromRGB(124, 77, 141) elseif item == "Bogreed" then Color3.fromRGB(159, 179, 160) else Color3.fromRGB(103, 158, 83)
		local name = if item == "Nightleaf" then "Nightleaf" elseif item == "Bogreed" then "Silver bogreed" else "Wayleaf"
		local stem = block(group, name .. " plant", Vector3.new(0.35, 1.7, 0.35), at + Vector3.new(0, 0.85, 0), tint, Enum.Material.Grass, false)
		for j = 1, 5 do
			local angle = j * math.pi * 2 / 5
			local blade = block(group, name .. " leaf", Vector3.new(0.3, 1.35, 0.7), at + Vector3.new(math.cos(angle) * 0.6, 0.6 + (j % 2) * 0.35, math.sin(angle) * 0.6), tint, Enum.Material.Grass, false)
			blade.CFrame *= CFrame.Angles(0, -angle, -0.72)
		end
		register(region.id .. item .. index, stem, item, "Herb", 25)
	end
	local function mine(group, region)
		local c = region.mine
		-- Open entrance at positive Z, walkable floor, no hidden teleport.
		for _, side in { -1, 1 } do
			block(group, "Mine rock wall", Vector3.new(3.4, 10, 40), c + Vector3.new(side * 10, 5, 0), stone, Enum.Material.Rock, true)
			for i = 1, 4 do
				local z = -13 + (i - 1) * 8
				local seam = block(group, region.vein, Vector3.new(0.9, 2.8, 3.2), c + Vector3.new(side * 8.05, 2.7, z), oreColor, Enum.Material.Metal, false)
				for j = 1, 3 do
					local nugget = block(group, "Exposed iron band", Vector3.new(0.35, 0.36, 1.0), seam.Position + Vector3.new(-side * 0.52, (j - 2) * 0.75, (j - 2) * 0.6), Color3.fromRGB(188, 160, 116), Enum.Material.Metal, false)
					nugget.CFrame *= CFrame.Angles(0.2, 0, j * 0.17)
				end
				register(region.id .. "Ore" .. (if side < 0 then i else i + 4), seam, "Iron", "Ore", 35)
			end
		end
		block(group, "Mine back wall", Vector3.new(20, 10, 3), c + Vector3.new(0, 5, -20), stone, Enum.Material.Rock, true)
		block(group, "Stone mine roof", Vector3.new(23.4, 3, 41), c + Vector3.new(0, 11.5, 0), stone, Enum.Material.Rock, true)
		block(group, "Packed mine floor", Vector3.new(17, 0.18, 40), c + Vector3.new(0, 0.09, 0), Color3.fromRGB(116, 100, 81), Enum.Material.Ground, false)
		for _, z in { -12, 3, 17 } do
			for _, side in { -1, 1 } do
				block(group, "Timber mine support", Vector3.new(0.7, 9, 0.7), c + Vector3.new(side * 7, 4.5, z), bark, Enum.Material.Wood, true)
			end
			block(group, "Timber roof brace", Vector3.new(15, 0.8, 0.8), c + Vector3.new(0, 8.8, z), bark, Enum.Material.Wood, true)
			local lamp = block(group, "Mine lantern", Vector3.new(0.5, 0.75, 0.5), c + Vector3.new(0, 7.9, z), Color3.fromRGB(255, 201, 120), Enum.Material.Neon, false)
			local light = Instance.new("PointLight")
			light.Color = lamp.Color
			light.Range = 16
			light.Brightness = 1.8
			light.Parent = lamp
		end
		sign(group, region.mineName .. "\\nMine iron with your kit", c + Vector3.new(-5, 0, 23))
	end
	for _, region in regions do
		local group = Instance.new("Folder")
		group.Name = region.name .. " resources"
		group.Parent = parent
		mine(group, region)
		for i = 1, 8 do
			local x = ((i - 1) % 4 - 1.5) * 8
			local z = if i <= 4 then -7 else 7
			tree(group, region, i, region.wood + Vector3.new(x, 0, z))
		end
		sign(group, region.name .. " woodland\\nChop Riverwood", region.wood + Vector3.new(0, 0, 13))
		for i = 1, 6 do
			herb(group, region, i, region.herbs + Vector3.new(((i - 1) % 3 - 1) * 3.5, 0, if i <= 3 then -2.5 else 2.5), "Herbs")
		end
		if region.special and region.specialAt then
			for i = 1, 4 do
				herb(group, region, i, region.specialAt + Vector3.new(((i - 1) % 2 - 0.5) * 4, 0, if i <= 2 then -2 else 2), region.special)
			end
		end
	end
	-- Existing mana deposits retain their guard, rift and shared-depletion logic.
	-- Every real world node is explicitly classified; no pickup-only bypass.
	for _, node in world.nodes do
		if not node.gatherKind then
			node.gatherKind = "Crystal"
		end
	end
end
return Resources
''')

p = 'src/server/GameService.luau'
replace(p, '\tlocal p = session.data\n\tlocal stamina = self.dodge:state(player, p.Race, os.clock())', '''	local p = session.data
	if not session.closing and Profile.ensureGathererKit(p) then
		message = (message and message ~= "" and message .. " " or "") .. "Starter Gatherer Kit issued. Equip it from Backpack > Tools to gather."
	end
	local stamina = self.dodge:state(player, p.Race, os.clock())''')
replace(p, '''		if now < node.ready then
			self:send(player, "This resource is replenishing.")
			return
		end
''', '''		local personalReady: { [string]: number }? = nil
		if node.personal then
			s.gatherReady = s.gatherReady or {}
			personalReady = s.gatherReady
		end
		local ready = if personalReady then personalReady[arg] or 0 else node.ready
		if now < ready then
			self:send(player, "This resource replenishes for you in " .. math.ceil(ready - now) .. "s.")
			return
		end
		if node.gatherKind and not World.visible(player.Character, node.part, node.part.Position) then
			self:send(player, "Move into reach of the exposed resource.")
			return
		end
''')
replace(p, '\t\tlocal amount = if node.item == "Iron" and p.Equipment.Tool == "MiningPick" then 2 else 1', '''		-- Real landscape nodes require a compatible owned, equipped gathering tool.
		local amount = if node.gatherKind then Profile.gatherYield(p, node.gatherKind) else (if node.item == "Iron" and p.Equipment.Tool == "MiningPick" then 2 else 1)
		if amount <= 0 then
			self:send(player, "Equip your Starter Gatherer Kit in Backpack > Tools. A Mining Pick also works for ore and crystals.")
			return
		end''')
replace(p, '''		node.ready = now + Catalog.NodeCooldown
		node.part.Transparency = 0.75
		self:send(player, "Harvested " .. amount .. " " .. Profile.Items[node.item].Name .. ".")''', '''		if personalReady then
			personalReady[arg] = now + (node.cooldown or Catalog.NodeCooldown)
		else
			node.ready = now + Catalog.NodeCooldown
			node.part.Transparency = 0.75
		end
		if node.gatherKind then
			-- Cancel any earlier attack windup before showing the tool.
			s.attackEpoch = (s.attackEpoch or 0) + 1
			s.swordStep, s.swordLast = nil, nil
			Weapons.stow(player.Character)
			self.net.Effect:FireAllClients("Gather" .. node.gatherKind, root.CFrame, player.Character, node.part.Position)
		end
		self:send(player, "Harvested " .. amount .. " " .. Profile.Items[node.item].Name .. ".")''')
replace(p, '''		local verb = if Profile.Items[node.item].Kind == "Mana Stone" then "Harvest " else "Gather "
		World.prompt(node.part, verb .. Profile.Items[node.item].Name, function(p)
			self:handle(p, "Gather", id)
		end)''', '''		local verb = if node.gatherKind == "Wood" then "Chop " elseif node.gatherKind == "Ore" then "Mine " elseif node.gatherKind == "Herb" then "Cut " elseif node.gatherKind == "Crystal" then "Extract " elseif Profile.Items[node.item].Kind == "Mana Stone" then "Harvest " else "Gather "
		local prompt = World.prompt(node.part, verb .. Profile.Items[node.item].Name, function(p)
			self:handle(p, "Gather", id)
		end)
		if node.gatherKind then
			prompt.HoldDuration = if node.gatherKind == "Herb" then 0.7 else 1.1
			prompt.RequiresLineOfSight = true
		end''')

p = 'src/client/modules/CombatPose.luau'
replace(p, 'local tracks = {\n', '''local tracks = {
	GatherSwing = {
		{ 0, {} },
		{ 0.12, { right = angles(143, 12, 20), rightElbow = angles(48, 0, 0), left = angles(41, 0, -20), core = angles(-8, -19, 0) } },
		{ 0.25, { right = angles(75, -12, -7), rightElbow = angles(10, 0, 0), left = angles(33, 0, -12), core = angles(19, 14, 0) } },
		{ 0.40, { right = angles(62, -9, -4), core = angles(12, 6, 0) } },
		{ 0.60, {} },
	},
	GatherCut = {
		{ 0, {} },
		{ 0.13, { right = angles(34, 18, -12), rightElbow = angles(60, 0, 0), left = angles(38, 0, -14), core = angles(20, -9, 0) } },
		{ 0.30, { right = angles(60, -30, -16), rightElbow = angles(24, 0, 0), core = angles(23, 8, 0) } },
		{ 0.55, {} },
	},
''')

p = 'src/client/modules/Effects.luau'
replace(p, 'function Effects.play(kind, cf, character, destination)\n', '''local function gatheringTool(character, kind)
	if not character or not character.Parent then
		return
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local old = character:FindFirstChild("LocalGatheringTool")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "LocalGatheringTool"
	model.Parent = character
	local base = hand.CFrame * CFrame.new(0, -hand.Size.Y * 0.5, -0.18) * CFrame.Angles(-0.4, 0, -0.2)
	local function held(name, size, offset, color, material)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = base * offset
		p.Color = color
		p.Material = material
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = p
		weld.Parent = p
	end
	local timber = Color3.fromRGB(107, 76, 46)
	local metal = Color3.fromRGB(170, 177, 183)
	local cut = kind == "GatherHerb"
	held("Tool handle", Vector3.new(0.2, if cut then 0.5 else 1.65, 0.2), CFrame.new(0, if cut then 0.05 else 0.58, 0), timber, Enum.Material.Wood)
	if cut then
		held("Herb knife blade", Vector3.new(0.23, 0.65, 0.09), CFrame.new(0, 0.55, 0), metal, Enum.Material.Metal)
	elseif kind == "GatherWood" then
		held("Hatchet head", Vector3.new(0.9, 0.65, 0.22), CFrame.new(0.37, 1.33, 0), metal, Enum.Material.Metal)
	else
		held("Pick head", Vector3.new(1.35, 0.23, 0.24), CFrame.new(0, 1.32, 0), metal, Enum.Material.Metal)
		for _, side in { -1, 1 } do
			held("Pick point", Vector3.new(0.49, 0.18, 0.19), CFrame.new(side * 0.75, 1.20, 0) * CFrame.Angles(0, 0, side * -0.58), metal, Enum.Material.Metal)
		end
	end
	Debris:AddItem(model, 0.62)
end

function Effects.play(kind, cf, character, destination)
''')
replace(p, '''	if kind == "Prepare" then
		CombatPose.play(character, destination)''', '''	if kind == "GatherWood" or kind == "GatherOre" or kind == "GatherHerb" or kind == "GatherCrystal" then
		gatheringTool(character, kind)
		CombatPose.play(character, if kind == "GatherHerb" then "GatherCut" else "GatherSwing")
		if typeof(destination) == "Vector3" then
			local tint = if kind == "GatherWood" then Color3.fromRGB(185, 139, 87) elseif kind == "GatherHerb" then green else Color3.fromRGB(190, 188, 172)
			task.delay(0.20, function()
				motes(CFrame.new(destination), tint, 5, 1.1)
			end)
		end
	elseif kind == "Prepare" then
		CombatPose.play(character, destination)''')

p = 'tests/core.spec.luau'
replace(p, 'print(string.format("%d core checks passed", count))', '''do
	local gatherer = Profile.new()
	assert(Profile.choose(gatherer, "Barbarian"))
	check(not Profile.ensureGathererKit(gatherer), "starter kit waits for homeland arrival")
	gatherer.Arrived = true
	assert(Profile.add(gatherer, "Iron", 60))
	check(Profile.ensureGathererKit(gatherer) and gatherer.Inventory.GathererKit == 1 and Profile.count(gatherer) == 60 and gatherer.Equipment.Tool == "GathererKit", "full backpack receives bound starter kit without losing resources")
	check(not Profile.ensureGathererKit(gatherer) and not Profile.remove(gatherer, "GathererKit", 1), "kit cannot be duplicated or consumed")
	check(Profile.gatherYield(gatherer, "Wood") == 2 and Profile.gatherYield(gatherer, "Ore") == 1 and Profile.gatherYield(gatherer, "Herb") == 2 and Profile.gatherYield(gatherer, "Crystal") == 1, "starter kit supports all four gathering types")
	assert(Profile.equip(gatherer, "GathererKit"))
	check(Profile.gatherYield(gatherer, "Ore") == 0 and not Profile.ensureGathererKit(gatherer), "unequipped kit does not authorize gathering or auto-equip again")
	local savedGatherer = assert(Profile.decode(gatherer))
	check(savedGatherer.Inventory.GathererKit == 1 and not savedGatherer.Equipment.Tool and Profile.count(savedGatherer) == 60, "kit and unequipped state survive save round trip")
	assert(Profile.remove(gatherer, "Iron", 2))
	assert(Profile.add(gatherer, "MiningPick", 1))
	assert(Profile.equip(gatherer, "MiningPick"))
	check(Profile.gatherYield(gatherer, "Ore") == 2 and Profile.gatherYield(gatherer, "Wood") == 0, "upgraded pick improves ore but cannot chop wood")
	local veteran = Profile.new()
	assert(Profile.choose(veteran, "Elf"))
	veteran.Arrived = true
	assert(Profile.add(veteran, "FishingRod", 1))
	assert(Profile.equip(veteran, "FishingRod"))
	check(Profile.ensureGathererKit(veteran) and veteran.Equipment.Tool == "FishingRod" and Profile.gatherYield(veteran, "Herb") == 0, "existing equipped tools survive starter kit grant")
end
print(string.format("%d core checks passed", count))''')
p = 'tests/game.fixture.luau'
replace(p, 'print(string.format("%d GameService checks passed (mock engine)", n))', '''do
	local ore = { part = { Position = root.Position, Transparency = 0 }, item = "Iron", ready = 0, safe = true, personal = true, gatherKind = "Ore", cooldown = 35 }
	world.nodes.RegionalTestOre = ore
	s.data.Inventory = {}
	s.data.Equipment = {}
	s.data.Arrived = true
	s.gatherReady = nil
	assert(Profile.ensureGathererKit(s.data))
	assert(Profile.equip(s.data, "GathererKit"))
	World.visible = function() return true end
	request("Gather", "RegionalTestOre")
	check(not s.data.Inventory.Iron and (not s.gatherReady or not s.gatherReady.RegionalTestOre), "regional ore refuses an unequipped gathering kit without cooldown")
	assert(Profile.equip(s.data, "GathererKit"))
	World.visible = function() return false end
	request("Gather", "RegionalTestOre")
	check(not s.data.Inventory.Iron, "regional resource cannot be gathered through a wall")
	World.visible = function() return true end
	request("Gather", "RegionalTestOre")
	check(s.data.Inventory.Iron == 1 and ore.ready == 0 and ore.part.Transparency == 0 and s.gatherReady.RegionalTestOre > now, "regional ore uses personal depletion and stays visible to other players")
	request("Gather", "RegionalTestOre")
	check(s.data.Inventory.Iron == 1, "same player cannot bypass the personal resource cooldown")
	s2.data.Inventory = {}
	s2.data.Equipment = {}
	s2.data.Arrived = true
	s2.gatherReady = nil
	assert(Profile.ensureGathererKit(s2.data))
	now += 1
	g:handle(p2, "Gather", "RegionalTestOre")
	check(s2.data.Inventory.Iron == 1 and s.data.Inventory.Iron == 1, "two players can mine the same ordinary seam independently")
	now += 35
	request("Gather", "RegionalTestOre")
	check(s.data.Inventory.Iron == 2, "ordinary ore regenerates for each player")
	assert(Profile.add(s.data, "MiningPick", 1))
	assert(Profile.equip(s.data, "MiningPick"))
	now += 35
	request("Gather", "RegionalTestOre")
	check(s.data.Inventory.Iron == 4, "server grants upgraded mining yield from owned equipped pick")
	local wood = { part = { Position = root.Position, Transparency = 0 }, item = "Riverwood", ready = 0, safe = true, personal = true, gatherKind = "Wood", cooldown = 25 }
	world.nodes.RegionalTestWood = wood
	request("Gather", "RegionalTestWood")
	check(not s.data.Inventory.Riverwood, "mining pick cannot be used to chop trees")
	assert(Profile.equip(s.data, "GathererKit"))
	request("Gather", "RegionalTestWood")
	check(s.data.Inventory.Riverwood == 2 and effects[#effects] == "GatherWood", "tree harvest awards timber and announces gathering movement")
end
print(string.format("%d GameService checks passed (mock engine)", n))''')
p = 'docs/WILDLANDS.md'
changes[p] = read(p).rstrip() + '''\n\n### Renewable resources and gathering tools\n\nAll five homelands have a signed local iron mine (8 exposed wall seams), a woodland (8 harvestable tree trunks) and 6 Wayleaf plants. Nocthar and Hollow Marshes additionally have 4 regional herbs apiece. Ore from each regional seam uses the existing Iron item ID, displayed as Iron Ore, so all existing forge recipes and old inventories remain compatible. Riverwood is harvested from standing trees, not loose branches. Mines are walk-in procedural structures with roof, walls, exposed veins, wooden braces and lamps.\n\nOn arrival or next snapshot, existing and new characters receive one bound Starter Gatherer Kit (not counted against the 60-item carrying limit), automatically equipped if the Tool slot was empty. Unequipping it persists. An equipped, owned kit permits wood (2), herbs (2), ore (1) and mana crystals (1); the existing crafted Mining Pick provides ore (2) and crystal (1) only. Fishing rods do not authorize gathering. Prompts use Chop/Mine/Cut/Extract and short holds; the server checks proximity, line of sight, tool ownership, cooldown, guard, capacity and rift participation. Ordinary wood/herb nodes replenish per player after 25 seconds and iron after 35 seconds; trees and seams remain visible to everyone. Guarded mana crystals retain shared depletion and existing guard requirements. Personal timers are server-session scoped, not persisted across reconnects; prompts are not a server-measured timed mini-game. Temporary visible tool models and gathering poses play on successful collection. Trees are renewable and do not physically fall yet.\n\nGrimhorn mine: (57, 639) X/Z, entrance south/positive Z near (57, 662). Grimhorn woodland: (-27, 592). Test terrain clearance, walking routes and prompt visibility in every homeland, particularly the darker regions; verify two simultaneous Studio players can independently gather one ordinary vein, and one player cannot repeatedly harvest it before the cooldown. These checks supplement the mock-engine tests; procedural geometry and animations need actual Studio playtesting.\n'''

if not (root / 'default.project.json').is_file():
    sys.exit('Run this updater from the RiftHarvest repository root.')
formatter = root / '.tools' / 'stylua.exe'
if not formatter.is_file():
    sys.exit('Missing .tools/stylua.exe. No files written.')
dirty = subprocess.check_output(['git', 'status', '--porcelain', '--', *changes], cwd=root, text=True)
if dirty.strip() and '--allow-local-changes' not in sys.argv:
    sys.exit('Affected files have local changes. Review them first. To preserve and patch your verified equipment changes, re-run with --allow-local-changes.\n' + dirty)
originals = {p: (root / p).read_bytes() for p in changes if p not in new_files}
# Keep a recoverable backup outside tracked project source (under .git).
git_dir = Path(subprocess.check_output(['git', 'rev-parse', '--absolute-git-dir'], cwd=root, text=True).strip())
backup = git_dir / 'riftharvest-patch-backups' / ('resources-' + datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for p, data in originals.items():
    dest = backup / p
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(data)
try:
    for p, content in changes.items():
        (root / p).write_text(content, encoding='utf-8')
    subprocess.run([str(formatter), *[p for p in changes if p.endswith('.luau')]], cwd=root, check=True)
except BaseException:
    for p, data in originals.items():
        (root / p).write_bytes(data)
    for p in new_files:
        (root / p).unlink(missing_ok=True)
    raise
for p in changes:
    print(('Created: ' if p in new_files else 'Updated: ') + p)
print('Backup:', backup)
print('Applied locally. Run python scripts/check.py and Studio playtests. No commit or push performed.')
