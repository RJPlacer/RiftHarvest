local Scenery = require(script.Parent.Scenery)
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
	world.originGate = box("Ancestral Gate", 18, 2, 8, 2, 4, 1, bronze)
	world.originGate.Transparency = 1
	world.originGate.CanCollide = false
	world.originGate.CanQuery = false
	for _, x in { 13.6, 22.4 } do
		box("Ancestral Gate pillar", x, 3.65, 8, 1.35, 7.3, 2, slate, Enum.Material.Cobblestone)
	end
	box("Ancestral Gate lintel", 18, 7.55, 8, 10.4, 1.05, 2.3, slate, Enum.Material.Cobblestone)
	local sigil = box(
		"Ancestral Gate sigil",
		18,
		7.43,
		9.25,
		1.25,
		1.25,
		0.24,
		Color3.fromRGB(136, 210, 170),
		Enum.Material.Neon
	)
	sigil.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
	sigil.CanCollide = false
	sigil.CanQuery = false
	World.label(world.originGate, "ANCESTRAL GATE")
	local keeper =
		box("Keeper of Origins", -5, 5.5, -4, 1.7, 4, 1.5, Color3.fromRGB(128, 201, 176), Enum.Material.Neon)
	keeper.Transparency = 0.34
	keeper.CanCollide = false
	keeper.CanQuery = false
	local face = box("Keeper's mask", -5, 8, -4, 1.2, 1.2, 0.8, bronze, Enum.Material.Metal)
	face.CanCollide = false
	face.CanQuery = false
	World.label(face, "KEEPER OF ORIGINS")
	world.villageForge = marker("Abandoned blacksmith forge", 34, 66, bronze)
	World.label(world.villageForge, "HOLLOW FORGE")
	sign(
		"Broken town register",
		-16,
		30,
		"The Great Fracture split Vaeltharyn. The last wardens carried survivors to the Altar of Origins."
	)
	sign(
		"Keeper's warning",
		20,
		-27,
		"The rifts took our roads and gave us their stones. Offer three to cross the First Fracture."
	)
	sign(
		"Market ledger",
		-30,
		65,
		"The market closed on the day the sky cracked. The forge still answers to a steady hand."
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
	for i = 1, 12 do
		local p = box("Cobblestone path", -18 + i * 3, 0.2, 29, 2.6, 0.3, 4, slate, Enum.Material.Cobblestone)
		p.CanCollide = false
		p.CanQuery = false
	end
	camp(17, 53)
	for race, home in world.homes do
		local x = home.X
		world.mentors[race] = marker(
			if race == "Elf" then "Sylvaris trail mentor" else "Irondeep guild mentor",
			x + 6,
			20,
			bronze
		)
		World.label(world.mentors[race], "CHOOSE YOUR ROLE")
		world.forges[race] = marker("Homeland forge", x + 16, 17, bronze)
		camp(x - 13, 35)
		node(race .. "Herbs", x - 14, -19, "Herbs")
		node(race .. "Iron", x + 21, -44, "Iron")
	end
	-- Shallow river and falls are scenery pieces and leave the starter path open.
	local river =
		box("Sylvaris river", -314, 0.3, -8, 11, 0.24, 91, Color3.fromRGB(65, 125, 137), Enum.Material.Glass)
	river.CanCollide = false
	river.CanQuery = false
	box("Waterfall rock", -314, 6, -51, 15, 12, 8, slate, Enum.Material.Rock)
	local falls = box(
		"Sylvaris waterfall",
		-314,
		5.8,
		-46,
		9,
		11.5,
		0.45,
		Color3.fromRGB(114, 168, 177),
		Enum.Material.Glass
	)
	falls.CanCollide = false
	falls.CanQuery = false
	for _, x in { 301, 315 } do
		box("Irondeep gallery wall", x, 5, -38, 5, 10, 36, slate, Enum.Material.Rock)
	end
	box("Irondeep passage ceiling", 308, 10, -38, 19, 3, 36, slate, Enum.Material.Rock)
	box("Fracture spur", 11, 3, -400, 5, 6, 12, Color3.fromRGB(75, 63, 86), Enum.Material.Rock)
	node("RiftCrystal", -22, -411, "Nature_Common", true)
	for _, x in { -297, -303 } do
		local russet = Color3.fromRGB(154, 130, 98)
		local at = Vector3.new(x, 0.65, 14)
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
		Scenery.tree(root, Vector3.new(-286 + i * 4, 0, -55), 1.1, 1)
	end
end
return Environment
