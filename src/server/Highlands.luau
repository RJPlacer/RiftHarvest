local Players = game:GetService("Players")
local Scenery = require(script.Parent.Scenery)
local Highlands = {}

local stone = Color3.fromRGB(97, 96, 100)
local timber = Color3.fromRGB(112, 77, 49)
local copper = Color3.fromRGB(161, 99, 64)
local wheat = Color3.fromRGB(202, 151, 67)

function Highlands.build(world, World)
	local region = Instance.new("Model")
	region.Name = "Grimhorn Highlands"
	region.Parent = world.root
	local function block(name, x, y, z, sx, sy, sz, color, material)
		return World.part(region, name, Vector3.new(sx, sy, sz), Vector3.new(x, y, z), color, material)
	end
	local function marker(name, x, y, z, label)
		local p = block(name, x, y, z, 2.6, 3, 2, copper, Enum.Material.WoodPlanks)
		World.label(p, label)
		return p
	end
	-- The continuous valley ground is constructed in Landscape.build.
	block("Grimhorn trail", 0, 0.15, 628, 11, 0.3, 216, Color3.fromRGB(117, 97, 76), Enum.Material.Ground)

	-- The alpine ridges and river are constructed by GrimhornTerrain after the base landscape.
	-- Keep the bridge at the original crossing, but span the wider river and both banks.
	for i = 1, 65 do
		block(
			"Highland bridge plank",
			-135 + i * 1.46,
			0.6,
			574,
			1.51,
			0.35,
			7,
			timber,
			Enum.Material.WoodPlanks
		)
	end
	for _, side in { -1, 1 } do
		for i = 0, 12 do
			block(
				"Highland bridge rail post",
				-133 + i * 7.6,
				1.8,
				574 + side * 3.22,
				0.34,
				2.3,
				0.34,
				timber,
				Enum.Material.Wood
			)
		end
		block(
			"Highland bridge handrail",
			-87.4,
			2.65,
			574 + side * 3.22,
			93,
			0.22,
			0.27,
			timber,
			Enum.Material.Wood
		)
		for _, x in { -120, -104, -88, -72, -56 } do
			block(
				"Highland bridge timber pile",
				x,
				-4.4,
				574 + side * 2.65,
				0.85,
				9.65,
				0.85,
				timber,
				Enum.Material.Wood
			)
		end
	end
	-- Open-sided clan longhouse. Stations and the path stay accessible from both ends.
	block("Longhouse foundation", 24, 0.2, 555, 34, 0.4, 27, stone, Enum.Material.Cobblestone)
	for _, x in { 8, 40 } do
		for _, z in { 543, 555, 567 } do
			block("Longhouse post", x, 4, z, 1.45, 8, 1.45, timber, Enum.Material.Wood)
		end
		local roof = block(
			"Split-log roof",
			if x == 8 then 16 else 32,
			9,
			555,
			18.6,
			1,
			31,
			timber,
			Enum.Material.WoodPlanks
		)
		roof.CFrame *= CFrame.Angles(0, 0, if x == 8 then 0.38 else -0.38)
	end
	block("Longhouse ridge beam", 24, 12.3, 555, 1.5, 1.25, 31, timber, Enum.Material.Wood)
	for _, x in { 11, 37 } do
		block("Clan pennant", x, 5.6, 541, 2, 3.2, 0.18, Color3.fromRGB(68, 91, 105), Enum.Material.Fabric)
		block("Lantern", x, 4.4, 542, 0.55, 0.85, 0.55, wheat, Enum.Material.Neon).CanCollide = false
	end
	local hearth = marker("Clan hearth", 16, 1.6, 556, "CLAN HEARTH\nCook a meal")
	block("Covered coals", 16, 3.2, 556, 1.1, 0.22, 1, wheat, Enum.Material.Neon).CanQuery = false
	local refinery = marker("Copper refinery", 34, 1.6, 556, "MANA REFINERY")
	local vessel = block(
		"Refinement vessel",
		34,
		3.75,
		556,
		1.45,
		1.4,
		1.45,
		Color3.fromRGB(124, 198, 147),
		Enum.Material.Glass
	)
	vessel.Shape = Enum.PartType.Ball
	vessel.CanCollide = false
	vessel.CanQuery = false

	for i = 1, 3 do
		local x = -17 - i * 7
		block("Terrace retaining wall", x, 0.25, 555, 0.8, 0.75, 23, stone, Enum.Material.Cobblestone)
		block(
			"Oat terrace",
			x + 3,
			0.22,
			555,
			5.8,
			0.45,
			22,
			Color3.fromRGB(88, 65, 47),
			Enum.Material.Ground
		)
		for j = 1, 10 do
			local stalk = block(
				"Seed oats",
				x + 1.8 + (j % 3),
				0.95,
				545 + j * 1.9,
				0.18,
				1.2,
				0.18,
				wheat,
				Enum.Material.Grass
			)
			stalk.CanCollide = false
			stalk.CanQuery = false
		end
	end
	local field = marker("Personal terrace plots", -20, 1.65, 555, "OAT TERRACES\nPlant, tend, or harvest")
	local seed = marker("Clan seed rack", -19, 1.55, 540, "HIGHLAND OAT SEED")
	local watch = marker("Weathered watch cairn", -8, 1.55, 644, "THE OLD WATCH")
	local dock = marker("Grimhorn fishing dock", -49, 1.55, 585, "RIVER FISHING")
	local trough = marker("Crag goat feeding post", 28, 1.55, 590, "CRAG GOATS\nTaming and companion care")

	block("Goat trough", 29, 0.48, 587, 3.8, 0.96, 1.8, timber, Enum.Material.WoodPlanks)
	-- Fence only the far and east sides so pets and players have generous open approaches.
	for i = 0, 6 do
		block("Pasture fence post", 57, 1.3, 587 + i * 6, 0.35, 2.6, 0.35, timber, Enum.Material.Wood)
	end
	for _, height in { 0.8, 1.85 } do
		block("Pasture rail", 57, height, 605, 0.25, 0.23, 36, timber, Enum.Material.Wood)
	end
	for i = 0, 5 do
		block("Pasture fence post", 27 + i * 6, 1.3, 623, 0.35, 2.6, 0.35, timber, Enum.Material.Wood)
	end
	-- Leave the west side open for wandering goats.
	for _, height in { 0.8, 1.85 } do
		block("Pasture rail", 42, height, 623, 30, 0.23, 0.25, timber, Enum.Material.Wood)
	end
	local stable = marker("Grimhorn trail stable", 48, 1.6, 576, "TRAIL STABLE\nFit saddles and ride")
	block("Stable canopy", 58, 5.25, 568, 21, 0.55, 12, timber, Enum.Material.WoodPlanks)
	for _, x in { 49, 58, 67 } do
		for _, z in { 563, 573 } do
			block("Split timber stable post", x, 2.5, z, 0.7, 5, 0.7, timber, Enum.Material.Wood)
		end
	end
	block("Feed manger", 64, 1, 565, 5.4, 2, 1.8, wheat, Enum.Material.WoodPlanks)
	table.insert(world.clues, {
		part = marker("Windstep game trail", 19, 1.55, 627, "WINDSTEP GAME TRAIL"),
		text = "Windstep deer flee when approached. Gather venison and hide after a hunt. Use hide and riverwood to forge a trail saddle.",
	})

	-- Preserve the fishing station identity while extending its physical pier.
	block("Dock approach boards", -49, 0.31, 585, 12, 0.62, 7, timber, Enum.Material.WoodPlanks)
	for i = 1, 22 do
		block(
			"Extended fishing pier plank",
			-54 - i * 1.22,
			0.57,
			585,
			1.27,
			0.32,
			7.8,
			timber,
			Enum.Material.WoodPlanks
		)
	end
	for _, side in { -1, 1 } do
		for _, x in { -58, -68, -79 } do
			block("Fishing pier pile", x, -3, 585 + side * 3.35, 0.65, 9.1, 0.65, timber, Enum.Material.Wood)
		end
	end
	-- Move the actual interaction marker along with its label to the middle of the new pier.
	dock.Position = Vector3.new(-65, 2.05, 585)
	dock.CanCollide, dock.CanQuery = false, false
	dock.Transparency = 1
	for _, x in { -53, -76 } do
		block("River lantern post", x, 2.3, 581.8, 0.42, 4.2, 0.42, timber, Enum.Material.Wood)
		local lamp = block("River lantern", x, 4.45, 581.8, 0.65, 0.7, 0.65, wheat, Enum.Material.Neon)
		lamp.CanCollide, lamp.CanQuery = false, false
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent =
			Color3.fromRGB(255, 191, 117), 25, 2.1, lamp
	end
	local campSites = {
		marker("Upper riverside clearing", -36, 1.55, 610, "CAMP CLEARING"),
		marker("Lower riverside clearing", -33, 1.55, 645, "CAMP CLEARING"),
	}
	-- Harvestable woodland is built by ResourceLandscape.
	for _, x in { -8, 8 } do
		local pillar = block("Shattered ridge arch", x, 4, 716, 4, 9, 4, stone, Enum.Material.Slate)
		pillar.CFrame *= CFrame.Angles(0, 0, x * 0.017)
	end
	local scar =
		block("Storm scar", 0, 4.5, 716, 1, 7, 0.4, Color3.fromRGB(145, 105, 181), Enum.Material.Neon)
	scar.CanCollide = false
	scar.CanQuery = false
	local deposit = block(
		"Infested Earth stone",
		4,
		2.2,
		696,
		1.8,
		4,
		1.8,
		Color3.fromRGB(224, 174, 85),
		Enum.Material.Neon
	)
	deposit.CanCollide = false
	deposit.CanQuery = false
	world.nodes.GrimhornEarth = { part = deposit, item = "Earth_Common", ready = 0 }
	-- The existing Rift Stalker is within the server's 24-stud guard radius of both nodes.
	local stormDeposit = block(
		"Infested Storm stone",
		-4,
		2.2,
		696,
		1.8,
		4,
		1.8,
		Color3.fromRGB(126, 206, 255),
		Enum.Material.Neon
	)
	stormDeposit.CFrame *= CFrame.Angles(0, 0.4, -0.2)
	stormDeposit.CanCollide = false
	stormDeposit.CanQuery = false
	world.nodes.GrimhornStorm = { part = stormDeposit, item = "Storm_Common", ready = 0 }
	table.insert(world.guards, { position = Vector3.new(4, 3, 685), kind = "Grimhorn Rift Stalker" })
	for _, at in { Vector3.new(38, 2.3, 655), Vector3.new(-26, 2.3, 662) } do
		table.insert(world.guards, { position = at, kind = "Windstep deer", hunt = true })
	end

	world.homes.Barbarian = Vector3.new(0, 5, 534)
	world.homeFacing.Barbarian = Vector3.new(9, 0, 16).Unit
	world.returnPads.Barbarian = marker("Grimhorn waystone", -7, 1.55, 526, "RETURN TO ASHEN HOLLOW")
	world.mentors.Barbarian = marker("Clansworn mentor", 7, 1.55, 539, "CHOOSE YOUR ROLE")
	for _, point in { Vector3.new(-4.9, 0, 538), Vector3.new(10.7, 0, 540), Vector3.new(-4.9, 0, 551) } do
		block("Trail lantern post", point.X, 2.05, point.Z, 0.44, 4.1, 0.44, timber, Enum.Material.Wood)
		local lantern =
			block("Clan trail lantern", point.X, 4.25, point.Z, 0.72, 0.65, 0.72, wheat, Enum.Material.Neon)
		lantern.CanCollide, lantern.CanQuery = false, false
		local glow = Instance.new("PointLight")
		glow.Color, glow.Brightness, glow.Range, glow.Parent =
			Color3.fromRGB(255, 183, 105), 1.85, 19, lantern
	end
	world.forges.Barbarian = marker("Clan forge", 23, 1.55, 566, "CLAN FORGE")
	table.insert(world.rests, marker("Clansworn rest bench", -6, 1.55, 545, "REST BENCH"))
	-- Offset the travel stone from existing village lanes and interaction prompts.
	local gate = World.part(
		world.root,
		"Grimhorn trail marker",
		Vector3.new(3, 4, 2),
		Vector3.new(-10, 2, 124),
		copper
	)
	World.label(gate, "GRIMHORN HIGHLANDS\nTravel to the clan valley")

	local goat = Instance.new("Model")
	goat.Name = "Crag goat"
	goat.Parent = region
	local home = Vector3.new(40, 0, 605)
	local function animalPart(name, offset, size, color, shape)
		return Scenery.part(
			goat,
			name,
			size,
			CFrame.new(home + offset),
			color,
			Enum.Material.Fabric,
			false,
			shape
		)
	end
	local fleece = Color3.fromRGB(157, 148, 126)
	local dark = Color3.fromRGB(86, 74, 61)
	goat.PrimaryPart =
		animalPart("Body", Vector3.new(0, 1.7, 0), Vector3.new(1.6, 1.6, 2.9), fleece, Enum.PartType.Ball)
	animalPart("Head", Vector3.new(0, 2.1, -1.45), Vector3.new(0.95, 1, 0.95), dark, Enum.PartType.Ball)
	for _, sign in { -1, 1 } do
		local horn =
			animalPart("Horn", Vector3.new(sign * 0.37, 2.72, -1.15), Vector3.new(0.2, 0.8, 0.22), fleece)
		horn.CFrame *= CFrame.Angles(-0.63, 0, sign * -0.38)
		for _, z in { -0.85, 0.85 } do
			animalPart("Leg", Vector3.new(sign * 0.52, 0.65, z), Vector3.new(0.32, 1.35, 0.38), dark)
		end
	end
	return {
		gate = gate,
		field = field,
		seed = seed,
		hearth = hearth,
		refinery = refinery,
		watch = watch,
		dock = dock,
		trough = trough,
		stable = stable,
		campSites = campSites,
		goat = goat,
		goatHome = home + Vector3.new(0, 1.7, 0),
	}
end

function Highlands.buildCamp(root, site, World)
	local model = Instance.new("Model")
	model.Name = "Riverside trail camp"
	model.Parent = root
	local at = Vector3.new(site.Position.X + 4.4, 0, site.Position.Z)
	local canvas = Color3.fromRGB(140, 118, 77)
	for _, side in { -1, 1 } do
		local roof = World.part(
			model,
			"Canvas shelter",
			Vector3.new(2.8, 0.12, 4.2),
			at + Vector3.new(side * 1.05, 1.55, -1.9),
			canvas,
			Enum.Material.Fabric
		)
		roof.CFrame *= CFrame.Angles(0, 0, -side * 0.63)
		roof.CanCollide = false
		roof.CanQuery = false
	end
	local embers = World.part(
		model,
		"Covered campfire",
		Vector3.new(1.1, 0.32, 1.1),
		at + Vector3.new(-0.6, 0.18, 1.5),
		wheat,
		Enum.Material.Neon
	)
	embers.CanCollide = false
	embers.CanQuery = false
	local light = Instance.new("PointLight")
	light.Color = wheat
	light.Range = 11
	light.Parent = embers
	return model, embers.Position
end

function Highlands.moveGoat(region, elapsed, now)
	local current = region.goat:GetPivot().Position
	local nearest, distance = nil, 90
	for _, player in Players:GetPlayers() do
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if root then
			local d = (root.Position - current).Magnitude
			if d < distance then
				nearest, distance = root.Position, d
			end
		end
	end
	if not nearest then
		return
	end
	local home = region.goatHome
	local target = home + Vector3.new(math.sin(now * 0.15) * 7, 0, math.cos(now * 0.15) * 10)
	local speed = 2.2
	if distance < 11 then
		local away = (current - nearest) * Vector3.new(1, 0, 1)
		if away.Magnitude > 0.05 then
			local desired = current + away.Unit * 8 - home
			target = home + Vector3.new(math.clamp(desired.X, -10, 10), 0, math.clamp(desired.Z, -15, 15))
			speed = 6.5
		end
	end
	local delta = target - current
	if delta.Magnitude > 0.05 then
		local nextPosition = current + delta.Unit * math.min(delta.Magnitude, speed * elapsed)
		region.goat:PivotTo(CFrame.lookAt(nextPosition, nextPosition + delta.Unit))
	end
end
return Highlands
