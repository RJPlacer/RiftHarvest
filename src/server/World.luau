--!nonstrict
-- Primitive-only graybox. Replace the visual shells with Blender meshes later.
local World = {}

local function part(parent, name, size, position, color, material)
	local object = Instance.new("Part")
	object.Name = name
	object.Size = size
	object.Position = position
	object.Anchored = true
	object.Color = color
	object.Material = material or Enum.Material.SmoothPlastic
	object.TopSurface = Enum.SurfaceType.Smooth
	object.BottomSurface = Enum.SurfaceType.Smooth
	object.Parent = parent
	return object
end

local function label(parent, text, offset, width, distance)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(width or 200, 52)
	billboard.StudsOffset = Vector3.new(0, offset or 4, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = distance or 32
	billboard.Parent = parent
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundColor3 = Color3.fromRGB(17, 27, 40)
	textLabel.BackgroundTransparency = 0.15
	textLabel.TextColor3 = Color3.fromRGB(240, 247, 255)
	textLabel.Font = Enum.Font.GothamSemibold
	textLabel.TextSize = 15
	textLabel.TextWrapped = true
	textLabel.Text = text
	textLabel.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = textLabel
	return textLabel
end

local function prompt(parent, action, name, key, config)
	local object = Instance.new("ProximityPrompt")
	object.ActionText = action
	object.ObjectText = name
	object.KeyboardKeyCode = key or Enum.KeyCode.E
	object.GamepadKeyCode = Enum.KeyCode.ButtonX
	object.MaxActivationDistance = config.InteractDistance - 1
	object.RequiresLineOfSight = false
	object.HoldDuration = 0.15
	object.Parent = parent
	return object
end

function World.build(config)
	local root = Instance.new("Folder")
	root.Name = "RiftWorld"
	root.Parent = workspace
	local ground = part(root, "Island", Vector3.new(144, 6, 128), Vector3.new(0, -3, -12), Color3.fromRGB(57, 93, 83), Enum.Material.Grass)
	part(root, "HubWalkway", Vector3.new(68, 0.15, 24), Vector3.new(0, 0.08, 20), Color3.fromRGB(42, 55, 67), Enum.Material.Slate)
	part(root, "HarvestPath", Vector3.new(12, 0.16, 65), Vector3.new(0, 0.09, -21), Color3.fromRGB(42, 55, 67), Enum.Material.Slate)
	for _, boundary in {
		{ Vector3.new(62, 3, 2), Vector3.new(-41, 1.5, -75) },
		{ Vector3.new(62, 3, 2), Vector3.new(41, 1.5, -75) },
		{ Vector3.new(144, 3, 2), Vector3.new(0, 1.5, 51) },
		{ Vector3.new(2, 3, 128), Vector3.new(-71, 1.5, -12) },
		{ Vector3.new(2, 3, 128), Vector3.new(71, 1.5, -12) },
	} do
		part(root, "Boundary", boundary[1], boundary[2], Color3.fromRGB(35, 55, 62), Enum.Material.Rock)
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "RiftSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(9, 0.4, 9)
	spawn.Position = Vector3.new(0, 0.3, 29)
	spawn.Color = Color3.fromRGB(102, 231, 204)
	spawn.Material = Enum.Material.Neon
	spawn.Parent = root
	local sell = part(root, "SellStation", Vector3.new(10, 2, 8), Vector3.new(-23, 1, 19), Color3.fromRGB(255, 196, 101))
	label(sell, "REFINERY\nPower the town / earn wages", 4)
	local sellPrompt = prompt(sell, "Deliver energy / earn coins", "Town refinery", nil, config)
	local shop = part(root, "UpgradeStation", Vector3.new(10, 2, 8), Vector3.new(23, 1, 19), Color3.fromRGB(124, 166, 255))
	label(shop, "WORKSHOP\nUse the upgrade buttons", 4)
	local shopPrompt = prompt(shop, "Open upgrades", "Workshop", nil, config)
	-- An upright, square portal frame gives the island a landmark without assets.
	for _, x in { -7, 7 } do
		part(root, "RiftPillar", Vector3.new(2, 18, 3), Vector3.new(x, 9, -64), Color3.fromRGB(38, 46, 69))
	end
	part(root, "RiftLintel", Vector3.new(16, 2, 3), Vector3.new(0, 18, -64), Color3.fromRGB(38, 46, 69))
	local rift = part(root, "Rift", Vector3.new(12, 15, 0.5), Vector3.new(0, 8, -64), Color3.fromRGB(108, 123, 255), Enum.Material.Neon)
	rift.CanCollide = false
	rift.Transparency = 0.4
	local riftLabel = label(rift, "RIFT PULSE\nGather twice as fast", 12, 240)
	-- Four visible public works. Every player in this server shares their state.
	local visuals = {}
	local function repairPart(stage, name, size, position, restoredColor, material)
		local object = part(root, name, size, position, Color3.fromRGB(76, 81, 87), Enum.Material.Slate)
		table.insert(visuals, { Part = object, Stage = stage, Color = restoredColor, Material = material or Enum.Material.SmoothPlastic })
		return object
	end
	local pump = repairPart(1, "WaterPump", Vector3.new(8, 4, 8), Vector3.new(-53, 2, 22), Color3.fromRGB(97, 192, 224))
	label(pump, "WATER PUMP", 5, 150, 24)
	local water = repairPart(1, "CleanWater", Vector3.new(5, 0.5, 5), Vector3.new(-53, 4.3, 22), Color3.fromRGB(100, 229, 255), Enum.Material.Neon)
	local clinic = repairPart(2, "Clinic", Vector3.new(14, 8, 11), Vector3.new(53, 4, 18), Color3.fromRGB(225, 236, 229))
	label(clinic, "TOWN CLINIC", 6, 150, 24)
	repairPart(2, "ClinicRoof", Vector3.new(16, 2, 13), Vector3.new(53, 9, 18), Color3.fromRGB(210, 105, 107))
	local cross = repairPart(2, "ClinicCrossVertical", Vector3.new(1, 4, 0.3), Vector3.new(53, 5, 12.35), Color3.fromRGB(255, 120, 130), Enum.Material.Neon)
	repairPart(2, "ClinicCrossHorizontal", Vector3.new(3, 1, 0.3), Vector3.new(53, 5, 12.35), Color3.fromRGB(255, 120, 130), Enum.Material.Neon)
	for _, z in { -11, -34 } do
		local home = repairPart(3, "TownHome", Vector3.new(12, 7, 12), Vector3.new(54, 3.5, z), Color3.fromRGB(216, 184, 135))
		repairPart(3, "HomeRoof", Vector3.new(14, 2, 14), Vector3.new(54, 8, z), Color3.fromRGB(112, 148, 175))
		repairPart(3, "HomeWindow", Vector3.new(0.3, 3, 3), Vector3.new(47.8, 4, z), Color3.fromRGB(255, 218, 134), Enum.Material.Neon)
		label(home, "RESIDENT HOMES", 6, 150, 24)
	end
	-- A real crossing becomes usable after the final repair.
	part(root, "ReturnCamp", Vector3.new(38, 4, 28), Vector3.new(0, -2, -104), Color3.fromRGB(69, 100, 84), Enum.Material.Grass)
	local bridge = repairPart(4, "RebuiltBridge", Vector3.new(12, 1, 28), Vector3.new(0, -0.1, -84), Color3.fromRGB(173, 137, 91), Enum.Material.WoodPlanks)
	visuals[#visuals].Bridge = true
	for _, x in { -6.5, 6.5 } do
		repairPart(4, "BridgeRail", Vector3.new(1, 3, 28), Vector3.new(x, 1.5, -84), Color3.fromRGB(139, 105, 76), Enum.Material.WoodPlanks)
		visuals[#visuals].Bridge = true
	end
	-- Prevent a premature jump across the broken bridge; removed on restoration.
	local barrier = part(root, "BrokenBridgeBarrier", Vector3.new(18, 22, 2), Vector3.new(0, 10, -74), Color3.fromRGB(120, 130, 144))
	barrier.Transparency = 1
	local residents = {}
	for index, x in { -10, 0, 10 } do
		local body = part(root, "ResidentBody", Vector3.new(2, 3, 1.5), Vector3.new(x, 2.5, -104), Color3.fromRGB(105, 145 + index * 15, 188))
		local head = part(root, "ResidentHead", Vector3.new(1.6, 1.6, 1.6), Vector3.new(x, 4.8, -104), Color3.fromRGB(235, 194, 157))
		local greeting = label(body, "Waiting to return home", 5, 155, 18)
		table.insert(residents, { Body = body, Head = head, Label = greeting, Camp = body.Position, Home = Vector3.new(44, 2.5, -index * 11) })
	end
	for _, source in { { pump, 1 }, { cross, 2 } } do
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 18, 1, Color3.fromRGB(195, 240, 255)
		light.Parent = source[1]
		table.insert(visuals, { Light = light, Stage = source[2] })
	end
	local nodes = {}
	local nodeByPart = {}
	for row = 1, 3 do
		for column = 1, 4 do
			local x, z = -60 + column * 24, 2 - row * 17
			local base = part(root, "CrystalBase", Vector3.new(8, 1, 8), Vector3.new(x, 0.5, z), Color3.fromRGB(40, 57, 68), Enum.Material.Slate)
			base.Shape = Enum.PartType.Cylinder
			base.Orientation = Vector3.new(0, 0, 90)
			-- Cylinder X is its length. Reorient a thin disk onto the ground.
			base.Size = Vector3.new(1, 8, 8)
			local crystal = part(root, "Crystal_" .. tostring(#nodes + 1), Vector3.new(3, 5, 3), Vector3.new(x, 3.2, z), Color3.fromRGB(111, 240, 215), Enum.Material.Neon)
			crystal.CFrame *= CFrame.Angles(0, math.rad(column * 23), math.rad(12))
			crystal.CanCollide = false
			local light = Instance.new("PointLight")
			light.Color = crystal.Color
			light.Brightness = 0.7
			light.Range = 12
			light.Parent = crystal
			local node = {
				Part = crystal,
				Prompt = prompt(crystal, "Gather", "Rift crystal", nil, config),
				Label = label(crystal, "16 energy", 4, 125, 18),
				Light = light,
				Remaining = config.NodeEnergy,
				ReadyAt = 0,
			}
			table.insert(nodes, node)
			nodeByPart[crystal] = node
		end
	end
	return { Root = root, Ground = ground, Nodes = nodes, NodeByPart = nodeByPart, Sell = sell, SellPrompt = sellPrompt, Shop = shop, ShopPrompt = shopPrompt, Rift = rift, RiftLabel = riftLabel, TownVisuals = visuals, BridgeBarrier = barrier, Residents = residents }
end

function World.updateTown(world, completed)
	for _, visual in world.TownVisuals do
		local restored = completed >= visual.Stage
		if visual.Part then
			visual.Part.Color = if restored then visual.Color else Color3.fromRGB(76, 81, 87)
			visual.Part.Material = if restored then visual.Material else Enum.Material.Slate
			if visual.Bridge then
				visual.Part.Transparency = if restored then 0 else 0.85
				visual.Part.CanCollide = restored
			end
		elseif visual.Light then visual.Light.Enabled = restored end
	end
	world.BridgeBarrier.CanCollide = completed < 4
	for _, resident in world.Residents do
		resident.Body.Position = if completed >= 4 then resident.Home else resident.Camp
		resident.Head.Position = resident.Body.Position + Vector3.new(0, 2.3, 0)
		resident.Label.Text = if completed >= 4 then "Home at last. Thank you!" else "Waiting to return home"
	end
end

function World.updateNode(node, pulse)
	local active = node.Remaining > 0
	node.Prompt.Enabled = active
	node.Part.Transparency = if active then 0.05 else 0.8
	node.Part.Color = if pulse then Color3.fromRGB(177, 146, 255) else Color3.fromRGB(111, 240, 215)
	node.Light.Color = node.Part.Color
	node.Light.Enabled = active
	node.Label.Text = if active then tostring(node.Remaining) .. " energy" else "Recharging..."
end

return World
