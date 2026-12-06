local World = {}
local stone, wood = Color3.fromRGB(91, 94, 92), Color3.fromRGB(76, 61, 48)
function World.part(parent, name, size, position, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = position
	p.Anchored = true
	p.Color = color or stone
	p.Material = material or Enum.Material.Slate
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
function World.label(p, text)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(230, 56)
	gui.StudsOffset = Vector3.new(0, 5, 0)
	gui.MaxDistance = 80
	gui.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = Color3.fromRGB(236, 226, 199)
	l.TextStrokeTransparency = 0.25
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
local function ruin(parent, x, z, turn)
	local model = Instance.new("Model")
	model.Name = "Abandoned homestead"
	model.Parent = parent
	local origin = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(turn), 0)
	local function block(name, size, pos, mat, col)
		local p = World.part(model, name, size, Vector3.zero, col, mat)
		p.CFrame = origin * CFrame.new(pos)
		return p
	end
	block("Foundation", Vector3.new(22, 1, 18), Vector3.new(0, 0.5, 0))
	block("Rear wall", Vector3.new(22, 10, 1), Vector3.new(0, 6, 8))
	block("Broken wall", Vector3.new(1, 6, 18), Vector3.new(-10.5, 4, 0))
	block("Door left", Vector3.new(7, 8, 1), Vector3.new(-7.5, 5, -8))
	block("Door right", Vector3.new(7, 8, 1), Vector3.new(7.5, 5, -8))
	for _, xv in { -10, 10 } do
		block("Timber upright", Vector3.new(0.8, 12, 0.8), Vector3.new(xv, 7, -8), Enum.Material.Wood, wood)
		block("Timber ridge", Vector3.new(1, 1, 18), Vector3.new(xv, 12, 0), Enum.Material.Wood, wood)
	end
	local roof = block(
		"Collapsed roof",
		Vector3.new(13, 0.7, 14),
		Vector3.new(2, 4, 2),
		Enum.Material.WoodPlanks,
		wood
	)
	roof.CFrame *= CFrame.Angles(0, 0, math.rad(-22))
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
		homes = {
			Elf = Vector3.new(-150, 5, 12),
			Dwarf = Vector3.new(150, 5, 12),
		},
	}
	World.part(
		root,
		"Ashlands",
		Vector3.new(430, 2, 360),
		Vector3.new(0, -1, -85),
		Color3.fromRGB(62, 70, 59),
		Enum.Material.Grass
	)
	World.part(
		root,
		"Old pilgrim road",
		Vector3.new(320, 0.15, 12),
		Vector3.new(0, 0.08, 15),
		Color3.fromRGB(114, 108, 91),
		Enum.Material.Ground
	)
	World.part(
		root,
		"Rift road",
		Vector3.new(12, 0.15, 155),
		Vector3.new(0, 0.1, -72),
		Color3.fromRGB(105, 99, 88),
		Enum.Material.Ground
	)
	for _, site in
		{ { -38, 5, 0 }, { 38, 5, 180 }, { -37, 48, 25 }, { 37, 48, 160 }, { -39, -40, 0 }, { 39, -40, 180 } }
	do
		ruin(root, site[1], site[2], site[3])
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Ashen Hollow arrival"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(0, 0.5, 34)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 3
	spawn.Transparency = 1
	spawn.Parent = root
	self.altar = World.part(root, "Altar of Awakening", Vector3.new(10, 3, 8), Vector3.new(0, 1.5, 0))
	World.label(self.altar, "ASHEN HOLLOW\nAltar of Awakening")
	for i = 1, 8 do
		local a = i * math.pi / 4
		World.part(
			root,
			"Fractured standing stone",
			Vector3.new(2, 6 + i % 3, 2),
			Vector3.new(math.cos(a) * 12, 3, math.sin(a) * 12)
		)
	end
	local ember = World.part(
		root,
		"Altar ember",
		Vector3.new(2, 3, 2),
		Vector3.new(0, 4, 0),
		Color3.fromRGB(159, 211, 183),
		Enum.Material.Neon
	)
	ember.CanCollide = false
	self.returnPads = {}
	for race, pos in self.homes do
		local elf = race == "Elf"
		local tint = if elf then Color3.fromRGB(69, 112, 79) else Color3.fromRGB(104, 89, 70)
		World.part(
			root,
			race .. " homeland",
			Vector3.new(86, 0.3, 110),
			Vector3.new(pos.X, 0.2, -20),
			tint,
			if elf then Enum.Material.Grass else Enum.Material.Rock
		)
		local shrine = World.part(
			root,
			if elf then "Elderweald waystone" else "Stonewake waystone",
			Vector3.new(5, 7, 4),
			Vector3.new(pos.X, 3.5, 22)
		)
		World.label(
			shrine,
			if elf then "ELDERWEALD\nReturn to Ashen Hollow" else "STONEWAKE\nReturn to Ashen Hollow"
		)
		self.returnPads[race] = shrine
		for i = 1, 9 do
			local x = pos.X + (if i % 2 == 0 then -32 else 32)
			local z = 26 - i * 10
			if elf then
				World.part(
					root,
					"Silverwood trunk",
					Vector3.new(3, 18, 3),
					Vector3.new(x, 9, z),
					wood,
					Enum.Material.Wood
				)
				local crown = World.part(
					root,
					"Silverwood crown",
					Vector3.new(15, 15, 15),
					Vector3.new(x, 21, z),
					tint,
					Enum.Material.Grass
				)
				crown.Shape = Enum.PartType.Ball
				crown.CanCollide = false
				crown.CanQuery = false
			else
				World.part(
					root,
					"Basalt outcrop",
					Vector3.new(10, 12 + i % 4 * 3, 10),
					Vector3.new(x, 5, z),
					stone
				)
			end
		end
		for i = 1, 3 do
			local position = Vector3.new(pos.X + (i - 2) * 16, 2, -47 - (i % 2) * 14)
			local id = race .. i
			local node = World.part(
				root,
				if elf then "Nature mana stone" else "Earth mana stone",
				Vector3.new(3, 5, 3),
				position,
				if elf then Color3.fromRGB(110, 213, 154) else Color3.fromRGB(232, 175, 86),
				Enum.Material.Neon
			)
			node.CFrame *= CFrame.Angles(0, 0, math.rad(20))
			node.CanCollide = false
			self.nodes[id] =
				{ part = node, item = if elf then "Nature_Common" else "Earth_Common", ready = 0 }
		end
		table.insert(self.guards, { position = Vector3.new(pos.X, 3, -65), kind = "Rift-touched Wretch" })
	end
	self.portal = World.part(
		root,
		"Fractured Gate",
		Vector3.new(12, 15, 2),
		Vector3.new(0, 7.5, -137),
		Color3.fromRGB(116, 84, 160),
		Enum.Material.Neon
	)
	self.portal.CanCollide = false
	World.label(self.portal, "THE FIRST FRACTURE\nOffer 3 common mana stones")
	for _, x in { -8, 8 } do
		World.part(root, "Gate pillar", Vector3.new(4, 20, 5), Vector3.new(x, 10, -137))
	end
	World.part(root, "Gate lintel", Vector3.new(20, 3, 5), Vector3.new(0, 20, -137))
	self.arena = Vector3.new(0, 4, -236)
	World.part(
		root,
		"Fracture floor",
		Vector3.new(88, 2, 76),
		Vector3.new(0, 0, -236),
		Color3.fromRGB(47, 43, 58)
	)
	for _, p in
		{
			{ 0, 10, -275, 90, 20, 3 },
			{ 0, 10, -197, 90, 20, 3 },
			{ -45, 10, -236, 3, 20, 80 },
			{
				45,
				10,
				-236,
				3,
				20,
				80,
			},
		}
	do
		World.part(root, "Fracture boundary", Vector3.new(p[4], p[5], p[6]), Vector3.new(p[1], p[2], p[3]))
	end
	self.exit = World.part(
		root,
		"Fracture escape",
		Vector3.new(5, 7, 3),
		Vector3.new(0, 4, -204),
		Color3.fromRGB(113, 165, 174),
		Enum.Material.Neon
	)
	World.label(self.exit, "RETREAT\nOffering is consumed on entry")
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
