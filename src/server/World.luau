local Scenery = require(script.Parent.Scenery)
local HollowPlan = require(script.Parent.HollowPlan)
local Environment = require(script.Parent.ChapterEnvironment)
local Highlands = require(script.Parent.Highlands)
local DarkHomelands = require(script.Parent.DarkHomelands)
local Resources = require(script.Parent.ResourceLandscape)
local AshenHollow = require(script.Parent.AshenHollow)
local FallenKingdom = require(script.Parent.FallenKingdom)
local CentralFracture = require(script.Parent.CentralFracture)
local Landscape = require(script.Parent.Landscape)
local SiteGround = require(script.Parent.SiteGround)
local GrimhornTerrain = require(script.Parent.GrimhornTerrain)
local GrimhornRoutines = require(script.Parent.GrimhornRoutines)
local GrimhornMarket = require(script.Parent.GrimhornMarket)
local World = {}
local stone = Color3.fromRGB(101, 108, 101)
function World.part(parent, name, size, position, color, material)
	return Scenery.part(
		parent,
		name,
		size,
		CFrame.new(position),
		color or stone,
		material or Enum.Material.Slate,
		true
	)
end
function World.label(p, text)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(230, 56)
	gui.StudsOffset = Vector3.new(0, 5, 0)
	gui.MaxDistance = 85
	gui.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = Color3.fromRGB(238, 230, 204)
	l.TextStrokeTransparency = 0.3
	l.Font = Enum.Font.Garamond
	l.TextSize = 21
	l.TextWrapped = true
	l.Parent = gui
end
function World.prompt(p, text, callback)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = text
	prompt.ObjectText = p.Name
	prompt.MaxActivationDistance = 10
	prompt.HoldDuration = 0.4
	prompt.RequiresLineOfSight = false
	prompt.Parent = p
	prompt.Triggered:Connect(callback)
	return prompt
end
local function road(root, a, b, width)
	local length = (b - a).Magnitude
	local frame = CFrame.lookAt((a + b) / 2, b)
	local p = World.part(
		root,
		"Worn dirt road",
		Vector3.new(width, 0.12, length),
		(a + b) / 2,
		Color3.fromRGB(118, 104, 83),
		Enum.Material.Ground
	)
	p.CFrame = frame
	p.CanCollide = false
	p.CanQuery = false
	local segments = math.max(1, math.floor(length / 45))
	local interval = length / segments
	for index = 1, segments do
		local center = (index - 0.5) * interval - length / 2
		for _, side in { -1, 1 } do
			if (index + side) % 4 ~= 0 then
				local offset = side * (width * 0.23 + 0.15 * math.sin(index * 2))
				local track = frame * CFrame.new(offset, 0.065 + side * 0.003, center + side * 2)
				Scenery.part(
					root,
					"Wagon rut",
					Vector3.new(0.015, width * 0.095, interval * (0.52 + 0.1 * (index % 3))),
					track * CFrame.Angles(0, 0, math.pi / 2),
					Color3.fromRGB(102, 91, 75),
					Enum.Material.Ground,
					false,
					Enum.PartType.Cylinder
				).CastShadow =
					false
			end
		end
	end
end
function World.build()
	assert(not workspace:FindFirstChild("Vaeltharyn"), "World already exists")
	local root = Instance.new("Folder")
	root.Name = "Vaeltharyn"
	root.Parent = workspace
	local self = {
		root = root,
		nodes = {},
		guards = {},
		homes = { Elf = Vector3.new(-380, 5, -9972), Dwarf = Vector3.new(260, 5, 28) },
		homeFacing = {},
		returnPads = {},
		mentors = {} :: { [string]: BasePart },
		forges = {} :: { [string]: BasePart },
		awakeningSpawn = AshenHollow.Arrival,
	}
	AshenHollow.ground(root)
	road(root, Vector3.new(-290, 0.25, 15), Vector3.new(-58, 0.25, 15), 15)
	road(root, Vector3.new(48, 0.25, 15), Vector3.new(290, 0.25, 15), 15)
	road(root, Vector3.new(0, 0.28, 228), Vector3.new(0, 0.28, 82), 14)
	road(root, Vector3.new(0, 0.28, -92), Vector3.new(0, 0.28, -190), 14)

	-- Streets are built before the cottages; every cottage faces its local street.
	for _, street in HollowPlan.Roads do
		road(
			root,
			Vector3.new(street[1], 0.34, street[2]),
			Vector3.new(street[3], 0.34, street[4]),
			street[5]
		)
	end
	for i, home in HollowPlan.Houses do
		Scenery.house(root, Vector3.new(home[1], 0, home[2]), home[3], i)
	end
	-- Roadside remnants and a covered well make the settlement legible from arrival.
	local well = World.part(
		root,
		"Village well",
		Vector3.new(2.5, 6, 6),
		Vector3.new(-23, 1.25, 110),
		stone,
		Enum.Material.Cobblestone
	)
	well.Shape = Enum.PartType.Cylinder
	well.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	for _, x in { -27, -19 } do
		World.part(
			root,
			"Well post",
			Vector3.new(0.6, 7, 0.6),
			Vector3.new(x, 3.5, 110),
			Color3.fromRGB(78, 58, 40),
			Enum.Material.Wood
		)
	end
	World.part(
		root,
		"Well canopy",
		Vector3.new(12, 0.7, 8),
		Vector3.new(-23, 7.5, 110),
		Color3.fromRGB(108, 77, 54),
		Enum.Material.WoodPlanks
	)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Ashen Hollow arrival"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(self.awakeningSpawn.X, 0.5, self.awakeningSpawn.Z)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 3
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Parent = root
	for race, pos in self.homes do
		local elf = race == "Elf"
		local dz = pos.Z - 28
		if not elf then
			Scenery.disk(
				root,
				race .. " ancestral clearing",
				Vector3.new(pos.X, 0.18, -20),
				86,
				112,
				Color3.fromRGB(130, 123, 100),
				Enum.Material.Ground
			)
		end
		road(root, Vector3.new(pos.X, 0.35, 38 + dz), Vector3.new(pos.X, 0.35, -104 + dz), 9)
		local shrine = World.part(
			root,
			if elf then "Sylvaris Forest waystone" else "Irondeep waystone",
			Vector3.new(3, 6, 3),
			Vector3.new(pos.X, 3, 41 + dz)
		)
		World.label(
			shrine,
			if elf
				then "SYLVARIS WOODLAND\nReturn to Ashen Hollow"
				else "IRONDEEP MOUNTAINS\nReturn to Ashen Hollow"
		)
		self.returnPads[race] = shrine
		for _, side in { -1, 1 } do
			if elf then
				Scenery.tree(root, Vector3.new(pos.X + side * 34, 0, 36 + dz), 1.6, 1)
			else
				World.part(
					root,
					"Irondeep gate",
					Vector3.new(7, 18, 8),
					Vector3.new(pos.X + side * 20, 9, 36),
					Color3.fromRGB(91, 96, 89),
					Enum.Material.Rock
				)
			end
		end
		if not elf then
			local forge = World.part(
				root,
				"Silent ancestral forge",
				Vector3.new(10, 3, 7),
				Vector3.new(pos.X + 31, 1.5, 3),
				Color3.fromRGB(77, 81, 77),
				Enum.Material.Cobblestone
			)
			World.part(
				root,
				"Forge embers",
				Vector3.new(4, 0.2, 3),
				forge.Position + Vector3.new(0, 1.7, 0),
				Color3.fromRGB(232, 141, 59),
				Enum.Material.Neon
			).CanCollide =
				false
		end
		for i = 1, 3 do
			local position = Vector3.new(pos.X + (i - 2) * 16, 2.8, -82 - i % 2 * 14 + dz)
			local node = World.part(
				root,
				if elf then "Nature mana stone" else "Earth mana stone",
				Vector3.new(2, 4.2, 2),
				position,
				if elf then Color3.fromRGB(113, 223, 158) else Color3.fromRGB(236, 177, 87),
				Enum.Material.Neon
			)
			node.CFrame *= CFrame.Angles(0, i, 0.3)
			node.CanCollide = false
			Scenery.rock(root, Vector3.new(position.X, 0, position.Z), 1.1, i)
			self.nodes[race .. i] =
				{ part = node, item = if elf then "Nature_Common" else "Earth_Common", ready = 0 }
		end
		table.insert(self.guards, {
			position = Vector3.new(pos.X, 3, -100 + dz),
			kind = if elf then "Forest Wraith" else "Stone Golem",
		})
	end
	-- [Origins18.2.2] Sylvaris has its own remote woodland, not a bridge-side camp.
	-- Trails lead to the original gathering sites; the ancestral gate still teleports
	-- to self.homes.Elf and the return gate remains bound to self.returnPads.Elf.
	road(root, Vector3.new(-380, 0.35, -9976), Vector3.new(-419, 0.35, -9976), 8)
	road(root, Vector3.new(-380, 0.35, -10020), Vector3.new(-338, 0.35, -10020), 8)
	local woodland = Instance.new("Folder")
	woodland.Name, woodland.Parent = "Sylvaris Woodland", root
	local sign = World.part(
		woodland,
		"Sylvaris woodland marker",
		Vector3.new(6, 4, 1.2),
		Vector3.new(-391, 2, -9966),
		Color3.fromRGB(104, 121, 99),
		Enum.Material.Slate
	)
	World.label(sign, "SYLVARIS WOODLAND")
	-- Decorative border trees are outside the spawn, trails, river and resource footprints.
	for _, x in { -467, -453, -310, -304 } do
		for i = 1, 5 do
			local z = -10110 + i * 29
			Scenery.tree(woodland, Vector3.new(x + (i % 2) * 3, 0, z), 0.85 + (i % 3) * 0.14, 1)
		end
	end
	CentralFracture.build(self, World)
	self.arena = Vector3.new(0, 4, -400)
	World.part(
		root,
		"Fracture floor",
		Vector3.new(88, 2, 76),
		Vector3.new(0, 0, -400),
		Color3.fromRGB(53, 51, 63)
	)
	for _, p in
		{
			{ 0, 10, -439, 90, 20, 3 },
			{ 0, 10, -361, 90, 20, 3 },
			{ -45, 10, -400, 3, 20, 80 },
			{
				45,
				10,
				-400,
				3,
				20,
				80,
			},
		}
	do
		World.part(root, "Fracture boundary", Vector3.new(p[4], p[5], p[6]), Vector3.new(p[1], p[2], p[3]))
	end
	for i = 1, 10 do
		local a = i * math.pi / 5
		Scenery.part(
			root,
			"Arena rune",
			Vector3.new(1.2, 0.15, 3),
			CFrame.new(math.cos(a) * 29, 1.1, -400 + math.sin(a) * 24) * CFrame.Angles(0, -a, 0),
			Color3.fromRGB(138, 98, 179),
			Enum.Material.Neon,
			false
		)
	end
	self.exit = World.part(
		root,
		"Fracture escape",
		Vector3.new(4, 7, 2),
		Vector3.new(0, 4, -368),
		Color3.fromRGB(108, 185, 185),
		Enum.Material.Neon
	)
	World.label(self.exit, "RETREAT\nOffering is consumed on entry")
	Scenery.dress(root)
	Environment.build(self, World)
	AshenHollow.build(self)
	self.highlands = Highlands.build(self, World)
	self.darkHomelands = DarkHomelands.build(self, World)
	Resources.build(self, World)
	Landscape.build(self)
	GrimhornTerrain.build(self)

	SiteGround.build(self, World)
	AshenHollow.finishBlackridge()
	FallenKingdom.build(self)
	-- Check that the actual interaction references moved together. Never alter saved IDs.
	local moved, expected = 0, 30
	local function sylvarisCheck(at)
		if at and at.X >= -480 and at.X <= -300 and at.Z >= -10140 and at.Z <= -9930 then
			moved += 1
		end
	end
	sylvarisCheck(self.homes.Elf)
	for _, target in { self.returnPads.Elf, self.mentors.Elf, self.forges.Elf } do
		if target then
			sylvarisCheck(target.Position)
		end
	end
	for i = 1, 3 do
		local node = self.nodes["Elf" .. i]
		if node then
			sylvarisCheck(node.part.Position)
		end
	end
	for id, node in self.nodes do
		if
			string.match(id, "^ElfOre%d+$")
			or string.match(id, "^ElfWood%d+$")
			or string.match(id, "^ElfHerbs%d+$")
		then
			sylvarisCheck(node.part.Position)
		end
	end
	-- The guard and existing resource ids are also logged; actual traversal is a Studio test.
	for _, guard in self.guards do
		if guard.kind == "Forest Wraith" then
			sylvarisCheck(guard.position)
		end
	end
	root:SetAttribute("SylvarisRelocationChecked", moved)
	local report = string.format(
		"[Origins18.2.2] Sylvaris relocation: %d/%d registered locations in woodland",
		moved,
		expected
	)
	if moved == expected then
		print(report)
	else
		warn(report)
	end
	CentralFracture.finish()
	self.clanMarkets = GrimhornMarket.build(self, World)
	GrimhornRoutines.start(self)
	return self
end
function World.visible(character, target, position)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, target }
	return workspace:Raycast(root.Position, position - root.Position, params) == nil
end
return World
