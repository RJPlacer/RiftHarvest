local Scenery = require(script.Parent.Scenery)
local HollowPlan = require(script.Parent.HollowPlan)
local Environment = {}
function Environment.build(world, World)
	local root = world.root
	local slate = Color3.fromRGB(101, 105, 100)
	local bronze = Color3.fromRGB(181, 145, 89)
	local wood = Color3.fromRGB(97, 73, 49)
	local function box(name, x, y, z, sx, sy, sz, color, material)
		return World.part(root, name, Vector3.new(sx, sy, sz), Vector3.new(x, y, z), color, material)
	end
	local function marker(name, x, z, color)
		return box(name, x, 2, z, 3, 4, 2, color)
	end
	local function sign(name, x, z, description)
		table.insert(world.clues, { part = marker(name, x, z, slate), text = description })
	end
	local function camp(x, z)
		local hearth = box("Wayfarer hearth", x, 0.7, z, 4, 1.4, 4, slate, Enum.Material.Cobblestone)
		local ember = box("Banked fire", x, 1.5, z, 2, 0.25, 2, bronze, Enum.Material.Neon)
		ember.CanCollide = false
		ember.CanQuery = false
		table.insert(world.rests, hearth)
	end
	local function node(id, x, z, item, rift)
		local part = box(
			if item == "Herbs" then "Wayleaf" elseif item == "Iron" then "Bog iron" else "Rift crystal",
			x,
			if rift then 2.4 else 1.4,
			z,
			2.5,
			2,
			2.5,
			if item == "Iron" then slate else Color3.fromRGB(119, 176, 135)
		)
		part.CanCollide = false
		part.CanQuery = false
		world.nodes[id] = { part = part, item = item, ready = 0, safe = true, rift = rift }
	end
	world.clues, world.rests, world.mentors, world.forges = {}, {}, {}, {}

	-- The gate uses local X for width, Y for height and Z for depth.
	local gateCenter = Vector3.new(HollowPlan.PlazaX, HollowPlan.PlazaHeight, HollowPlan.PlazaZ)
	local gateFrame = CFrame.lookAt(gateCenter, gateCenter + Vector3.new(0, 0, 1))
	local gate = Instance.new("Model")
	gate.Name, gate.Parent = "Ancestral Gate Clearing", root
	local stone = Color3.fromRGB(126, 129, 120)
	local pale = Color3.fromRGB(161, 163, 153)
	local aged = Color3.fromRGB(93, 100, 92)
	local function gatePiece(name, offset, size, color, material, solid, rotation)
		local cf = gateFrame * CFrame.new(offset) * (rotation or CFrame.identity)
		local part = World.part(gate, name, size, cf.Position, color, material)
		part.CFrame = cf
		part.CanCollide, part.CanQuery = solid == true, solid == true
		return part
	end

	-- The whole arch is centered on a solid 44-stud diameter circular stone plaza.
	local plaza = gatePiece(
		"Ancestral circular plaza",
		Vector3.new(0, -HollowPlan.PlazaHeight / 2, 0),
		Vector3.new(HollowPlan.PlazaHeight, HollowPlan.PlazaRadius * 2, HollowPlan.PlazaRadius * 2),
		aged,
		Enum.Material.Cobblestone,
		true,
		CFrame.Angles(0, 0, math.pi / 2)
	)
	plaza.Shape = Enum.PartType.Cylinder
	local paving = gatePiece(
		"Ancestral plaza flagstone surface",
		Vector3.new(0, 0.035, 0),
		Vector3.new(0.07, 42.7, 42.7),
		stone,
		Enum.Material.Slate,
		false,
		CFrame.Angles(0, 0, math.pi / 2)
	)
	paving.Shape = Enum.PartType.Cylinder
	-- Segmented decorative ring leaves the center and all entrances free of obstructions.
	for i = 0, 47 do
		local a = i * math.pi / 24
		gatePiece(
			"Plaza carved perimeter stone",
			Vector3.new(math.cos(a) * 19.7, 0.10, math.sin(a) * 19.7),
			Vector3.new(2.48, 0.05, 1.65),
			if i % 4 == 0 then pale else aged,
			Enum.Material.Slate,
			false,
			CFrame.Angles(0, math.pi / 2 - a, 0)
		)
	end
	-- [Origins18.2.12] Four real stairs: 8 rises from the road surface to Y=6.
	for _, yaw in { 0, math.pi / 2, math.pi, -math.pi / 2 } do
		local rotation = CFrame.Angles(0, yaw, 0)
		for i = 1, 8 do
			local rise = (HollowPlan.PlazaHeight - 0.36) * i / 8
			local distance = 20.5 + (8 - i) * 1.6
			local offset = rotation:VectorToWorldSpace(
				Vector3.new(0, 0.34 + rise / 2 - HollowPlan.PlazaHeight, -distance)
			)
			gatePiece(
				"Plaza entrance stair",
				offset,
				Vector3.new(12, rise, 1.6),
				pale,
				Enum.Material.Cobblestone,
				true,
				rotation
			)
		end
	end
	-- Broad threshold and three shallow steps on the road-facing side (-Z).
	gatePiece(
		"Waygate stone platform",
		Vector3.new(0, 0.36, 0),
		Vector3.new(14.6, 0.72, 7.4),
		stone,
		Enum.Material.Slate,
		true
	)
	for i = 1, 3 do
		local rise = i * 0.24
		gatePiece(
			"Worn entrance step",
			Vector3.new(0, rise / 2, -7.0 + i * 1.0),
			Vector3.new(9.2, rise, 1.12),
			pale,
			Enum.Material.Slate,
			true
		)
	end
	-- Tall, layered piers and masonry courses. The walk-through opening stays clear.
	for _, side in { -1, 1 } do
		local x = side * 4.85
		gatePiece(
			"Carved pier plinth",
			Vector3.new(x, 1.08, 0),
			Vector3.new(3.65, 0.72, 3.7),
			aged,
			Enum.Material.Cobblestone,
			true
		)
		gatePiece(
			"Pier base molding",
			Vector3.new(x, 1.55, 0),
			Vector3.new(3.18, 0.42, 3.25),
			pale,
			Enum.Material.Slate,
			true
		)
		gatePiece(
			"Ancient stone pier",
			Vector3.new(x, 4.65, 0),
			Vector3.new(2.7, 5.8, 2.8),
			stone,
			Enum.Material.Cobblestone,
			true
		)
		for i = 1, 4 do
			gatePiece(
				"Pier masonry joint",
				Vector3.new(x, 1.76 + i * 1.12, -1.41),
				Vector3.new(2.7, 0.045, 0.035),
				aged,
				Enum.Material.Slate,
				false
			)
		end
		for _, trim in { -1, 1 } do
			gatePiece(
				"Carved vertical pilaster",
				Vector3.new(x + trim * 0.82, 4.66, -1.54),
				Vector3.new(0.31, 5.42, 0.34),
				pale,
				Enum.Material.Slate,
				false
			)
		end
		gatePiece(
			"Pier capital",
			Vector3.new(x, 7.64, 0),
			Vector3.new(3.3, 0.48, 3.35),
			pale,
			Enum.Material.Slate,
			true
		)
		gatePiece(
			"Outer buttress",
			Vector3.new(side * 6.5, 3.7, 0.33),
			Vector3.new(1.12, 5.2, 3.25),
			aged,
			Enum.Material.Cobblestone,
			true
		)
		gatePiece(
			"Buttress coping",
			Vector3.new(side * 6.5, 6.5, 0.33),
			Vector3.new(1.55, 0.42, 3.65),
			pale,
			Enum.Material.Slate,
			true
		)
		gatePiece(
			"Waygate lantern pedestal",
			Vector3.new(side * 7.65, 0.66, -5.6),
			Vector3.new(1.2, 1.32, 1.2),
			aged,
			Enum.Material.Slate,
			true
		)
		local flame = gatePiece(
			"Waygate lantern",
			Vector3.new(side * 7.65, 1.69, -5.6),
			Vector3.new(0.62, 0.74, 0.62),
			Color3.fromRGB(151, 227, 203),
			Enum.Material.Neon,
			false
		)
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range, light.Parent = flame.Color, 1.35, 19, flame
	end
	-- Segmented round arch, rather than a single straight lintel.
	local radius, spring = 4.85, 7.85
	for i = 0, 12 do
		local angle = i * math.pi / 12
		local x, y = math.cos(angle) * radius, spring + math.sin(angle) * radius
		local rotation = CFrame.Angles(0, 0, angle - math.pi / 2)
		local keystone = i == 6
		gatePiece(
			if keystone then "Carved arch keystone" else "Ancient arch voussoir",
			Vector3.new(x, y, 0),
			Vector3.new(1.38, if keystone then 1.9 else 1.36, 2.7),
			if i % 3 == 0 then pale else stone,
			Enum.Material.Cobblestone,
			true,
			rotation
		)
		gatePiece(
			"Arch relief border",
			Vector3.new(x, y, -1.43),
			Vector3.new(1.36, 0.48, 0.23),
			pale,
			Enum.Material.Slate,
			false,
			rotation
		)
	end
	local medallion = gatePiece(
		"Ancestral carved seal",
		Vector3.new(0, 12.68, -1.58),
		Vector3.new(0.32, 1.8, 1.8),
		aged,
		Enum.Material.Slate,
		false,
		CFrame.Angles(0, math.pi / 2, 0)
	)
	medallion.Shape = Enum.PartType.Cylinder
	gatePiece(
		"Waygate rune",
		Vector3.new(0, 12.68, -1.78),
		Vector3.new(0.82, 0.82, 0.13),
		Color3.fromRGB(136, 210, 170),
		Enum.Material.Neon,
		false,
		CFrame.Angles(0, 0, math.pi / 4)
	)
	-- Keep the same server interaction reference; approach center remains unobstructed.
	world.originGate = gatePiece(
		"Ancestral Gate",
		Vector3.new(0, 2.8, -1.8),
		Vector3.new(1, 1, 1),
		pale,
		Enum.Material.Slate,
		false
	)
	world.originGate.Transparency = 1
	World.label(world.originGate, "ANCESTRAL GATE\nTravel to your homeland")
	local churchSign =
		box("Church precinct trail sign", -282, 1.8, 17, 1.1, 3.6, 1.1, bronze, Enum.Material.Wood)
	churchSign.CanCollide, churchSign.CanQuery = false, false
	World.label(churchSign, "CHURCH OF ORIGINS\nFollow the southern side road")
	local citySign = box(
		"Kingdom trail sign",
		HollowPlan.ChurchX + 10,
		1.8,
		HollowPlan.ChurchZ + 76,
		1.1,
		3.6,
		1.1,
		bronze,
		Enum.Material.Wood
	)
	citySign.CanCollide, citySign.CanQuery = false, false
	World.label(citySign, "ASHEN HOLLOW\nEast to the road, then north to the western gate")
	local guide = box("Ancestral Gate trail sign", 11, 1.8, 49, 1.1, 3.6, 1.1, bronze, Enum.Material.Wood)
	guide.CanCollide, guide.CanQuery = false, false
	World.label(guide, "ANCESTRAL GATE\nFollow the north royal road")
	world.villageForge = marker("Abandoned blacksmith forge", 34, 66, bronze)
	World.label(world.villageForge, "HOLLOW FORGE")
	sign(
		"Broken town register",
		HollowPlan.ChurchX + 9,
		HollowPlan.ChurchZ + 53,
		"The Great Fracture split Vaeltharyn. The last wardens carried survivors to the Altar of Origins."
	)
	sign(
		"Keeper's warning",
		34,
		26,
		"The rifts took our roads and gave us their stones. Offer three to cross the First Fracture."
	)
	sign(
		"Market ledger",
		-30,
		65,
		"The market closed the day the sky cracked. Mara has set her lantern out again. The forge still answers to a steady hand."
	)
	for i = 1, 5 do
		box(
			"Broken defensive wall",
			-100 + i * 14,
			2.5,
			-81,
			10,
			4 + i % 2 * 3,
			4,
			slate,
			Enum.Material.Cobblestone
		)
		box("Abandoned furrow", 112 + i * 4, 0.25, 57, 2.3, 0.5, 23, wood, Enum.Material.Ground)
	end
	box("Watchtower plinth", -91, 1, -67, 13, 2, 13, slate, Enum.Material.Cobblestone)
	for _, x in { -96, -86 } do
		box("Ruined watchtower pier", x, 6.5, -70, 3, 11, 4, slate, Enum.Material.Cobblestone)
	end
	box("Broken watch platform", -91, 10, -70, 14, 1, 5, wood, Enum.Material.WoodPlanks)
	for _, x in { -37, -26 } do
		box("Market counter", x, 1.5, 73, 7, 3, 3, wood, Enum.Material.WoodPlanks)
		box("Market posts", x - 3, 3, 75, 0.5, 6, 0.5, wood, Enum.Material.Wood)
		box("Faded canvas awning", x, 6, 73, 8, 0.25, 5, Color3.fromRGB(142, 108, 83), Enum.Material.Fabric)
	end
	camp(17, 53)
	for race, home in world.homes do
		local x = home.X
		local dz = home.Z - 28
		world.mentors[race] = marker(
			if race == "Elf" then "Sylvaris trail mentor" else "Irondeep guild mentor",
			x + 6,
			20 + dz,
			bronze
		)
		World.label(world.mentors[race], "CHOOSE YOUR ROLE")
		world.forges[race] = marker("Homeland forge", x + 16, 17 + dz, bronze)
		camp(x - 13, 35 + dz)
	end
	-- Shallow river and falls are scenery pieces and leave the starter path open.
	local river = box(
		"Sylvaris river",
		-434,
		0.3,
		-10008,
		11,
		0.24,
		91,
		Color3.fromRGB(65, 125, 137),
		Enum.Material.Glass
	)
	river.CanCollide = false
	river.CanQuery = false
	box("Waterfall rock", -434, 6, -10051, 15, 12, 8, slate, Enum.Material.Rock)
	local falls = box(
		"Sylvaris waterfall",
		-434,
		5.8,
		-10046,
		9,
		11.5,
		0.45,
		Color3.fromRGB(114, 168, 177),
		Enum.Material.Glass
	)
	falls.CanCollide = false
	falls.CanQuery = false
	-- The expanded Irondeep mine is built by ResourceLandscape.
	box("Fracture spur", 11, 3, -400, 5, 6, 12, Color3.fromRGB(75, 63, 86), Enum.Material.Rock)
	node("RiftCrystal", -22, -411, "Nature_Common", true)
	for _, x in { -417, -423 } do
		local russet = Color3.fromRGB(154, 130, 98)
		local at = Vector3.new(x, 0.65, -9986)
		Scenery.part(
			root,
			"Sylvaris hare",
			Vector3.new(1.6, 1, 0.85),
			CFrame.new(at),
			russet,
			nil,
			false,
			Enum.PartType.Ball
		)
		Scenery.part(
			root,
			"Hare head",
			Vector3.new(0.65, 0.7, 0.65),
			CFrame.new(at + Vector3.new(0.75, 0.22, 0)),
			russet,
			nil,
			false,
			Enum.PartType.Ball
		)
		for _, z in { -0.13, 0.13 } do
			Scenery.part(
				root,
				"Hare ear",
				Vector3.new(0.18, 0.72, 0.18),
				CFrame.new(at + Vector3.new(0.72, 0.75, z)),
				russet,
				nil,
				false
			)
		end
	end
	for i = 1, 3 do
		Scenery.tree(root, Vector3.new(-406 + i * 4, 0, -10055), 1.1, 1)
	end
end
return Environment
