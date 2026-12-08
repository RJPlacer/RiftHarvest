-- Update 17.7: The original First Fracture now stands in the public square.
-- All damage is historical scenery; no Explosion, damage or reward logic.
local Scenery = require(script.Parent.Scenery)
local Fracture = {}
local center = Vector3.new(0, 0, 94)
local radius = 18
local stone = Color3.fromRGB(92, 91, 84)
local dark = Color3.fromRGB(45, 42, 48)
local ash = Color3.fromRGB(116, 108, 96)
local rim = Color3.fromRGB(130, 126, 112)
local violet = Color3.fromRGB(145, 94, 192)
local function part(parent, name, offset, size, color, material, solid, rotation, shape)
	return Scenery.part(
		parent,
		name,
		size,
		CFrame.new(center + offset) * (rotation or CFrame.identity),
		color,
		material,
		solid,
		shape
	)
end
local function line(parent, name, a, b, width, color, material)
	return Scenery.part(
		parent,
		name,
		Vector3.new(width, 0.035, (b - a).Magnitude + 0.04),
		CFrame.lookAt(center + (a + b) / 2, center + b),
		color,
		material,
		false
	)
end
local function disk(parent, name, height, diameter, thickness, color, material, solid)
	return part(
		parent,
		name,
		Vector3.new(0, height, 0),
		Vector3.new(thickness, diameter, diameter),
		color,
		material,
		solid,
		CFrame.Angles(0, 0, math.pi / 2),
		Enum.PartType.Cylinder
	)
end
function Fracture.build(world, World)
	local plaza = Instance.new("Folder")
	plaza.Name, plaza.Parent = "First Fracture - shattered central plaza", world.root
	-- Low solid slab under the damaged paving: there are no fall-through holes.
	disk(plaza, "Fractured plaza structural base", 0.04, radius * 2, 0.72, dark, Enum.Material.Slate, true)
	disk(plaza, "Scorched stone impact zone", 0.43, 16.4, 0.10, dark, Enum.Material.Basalt, true)
	-- Small pavers separated by irregular seams; every tile rests on the continuous base.
	for ix = -4, 4 do
		for iz = -4, 4 do
			local x, z = ix * 3.5, iz * 3.5
			local distance = math.sqrt(x * x + z * z)
			if distance < 15.1 and distance > 8.8 then
				local hash = (ix * 31 + iz * 17) % 11
				if hash ~= 0 then
					part(
						plaza,
						"Shattered flagstone",
						Vector3.new(x, 0.46, z),
						Vector3.new(3.30, 0.14, 3.30),
						stone:Lerp(ash, hash / 15),
						Enum.Material.Cobblestone,
						true,
						CFrame.Angles(0, math.rad((hash - 5) * 0.7), 0)
					)
				end
			end
		end
	end
	-- Broken circular masonry border; cardinal openings preserve road access.
	for i = 0, 35 do
		local a = i * math.pi / 18
		if math.abs(math.sin(a)) > 0.31 and math.abs(math.cos(a)) > 0.31 and i % 7 ~= 0 then
			part(
				plaza,
				"Broken plaza rim",
				Vector3.new(16.7 * math.cos(a), 0.48, 16.7 * math.sin(a)),
				Vector3.new(1.3, 0.16, 2.65),
				rim,
				Enum.Material.Limestone,
				true,
				CFrame.Angles(0, -a, 0)
			)
		end
	end
	-- Radiating, branching cracks. These dark inlays never obstruct the avatar.
	for i = 0, 7 do
		local a = i * math.pi / 4 + 0.17
		local previous = Vector3.new(math.cos(a) * 3.9, 0.56, math.sin(a) * 3.9)
		for j = 1, 5 do
			local r = 3.9 + j * 2.55
			local turn = a + math.sin(i * 2 + j * 1.7) * 0.10
			local nextPoint = Vector3.new(math.cos(turn) * r, 0.56, math.sin(turn) * r)
			line(
				plaza,
				"Radial fracture scar",
				previous,
				nextPoint,
				0.23 - j * 0.022,
				dark,
				Enum.Material.Slate
			)
			if j == 2 or j == 4 then
				local fork = nextPoint
					+ Vector3.new(math.cos(turn + 0.7) * 2.0, 0, math.sin(turn + 0.7) * 2.0)
				line(plaza, "Branching hairline crack", nextPoint, fork, 0.08, dark, Enum.Material.Slate)
			end
			previous = nextPoint
		end
	end
	-- Two broken pillars flank the unchanged portal opening. The center is walkable.
	for _, side in { -1, 1 } do
		part(
			plaza,
			"Runic gate stone base",
			Vector3.new(side * 7.8, 0.85, 0),
			Vector3.new(4.4, 0.86, 5.1),
			dark,
			Enum.Material.Cobblestone,
			true
		)
		part(
			plaza,
			"Fractured lower gate pier",
			Vector3.new(side * 8, 5.2, 0),
			Vector3.new(3.8, 8.0, 3.9),
			stone,
			Enum.Material.Cobblestone,
			true
		)
		part(
			plaza,
			"Displaced upper gate pier",
			Vector3.new(side * 8.15, 13.5, 0),
			Vector3.new(3.65, 8.7, 3.7),
			ash,
			Enum.Material.Cobblestone,
			true,
			CFrame.Angles(0, 0, -side * 0.035)
		)
		part(
			plaza,
			"Broken gate capital",
			Vector3.new(side * 8.3, 18.15, 0),
			Vector3.new(4.2, 1.0, 4.2),
			rim,
			Enum.Material.Slate,
			true,
			CFrame.Angles(0, 0, side * 0.06)
		)
		for i = 1, 3 do
			part(
				plaza,
				"Ancient violet gate sigil",
				Vector3.new(side * 8, 3 + i * 4, 2.0),
				Vector3.new(0.8, 1.4, 0.10),
				violet,
				Enum.Material.Neon,
				false,
				CFrame.Angles(0, 0, math.pi / 4)
			)
		end
		-- The broken lintel is split in the middle; it does not block the entrance.
		part(
			plaza,
			"Shattered lintel half",
			Vector3.new(side * 4.9, 18.9, 0),
			Vector3.new(6.4, 2.0, 3.6),
			stone,
			Enum.Material.Cobblestone,
			true,
			CFrame.Angles(0, 0, side * 0.15)
		)
	end
	-- Same portal instance contract and existing GameService prompt binding.
	world.portal = World.part(
		plaza,
		"Fractured Gate",
		Vector3.new(10, 15, 1.2),
		center + Vector3.new(0, 8.0, 0),
		violet,
		Enum.Material.Neon
	)
	world.portal.Transparency = 0.30
	world.portal.CanCollide = false
	world.portal.CanQuery = false
	World.label(world.portal, "THE FIRST FRACTURE\nOffer 3 common mana stones")
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Parent = violet, 19, 1.5, world.portal
	-- Only the diagonal quadrants have tall debris. The north/south and east/west
	-- paths, both sides of the portal, and the ancestral trail remain clear.
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			for j = 1, 4 do
				local x = sx * (8.7 + j * 1.35)
				local z = sz * (7.0 + (j % 2) * 2.9)
				part(
					plaza,
					"Scattered fallen masonry",
					Vector3.new(x, 0.80 + (j % 3) * 0.23, z),
					Vector3.new(1.5 + j * 0.25, 0.7 + (j % 3) * 0.46, 1.9 + (j % 2) * 0.48),
					stone:Lerp(ash, j * 0.08),
					Enum.Material.Cobblestone,
					false,
					CFrame.Angles(j * 0.09, sx * j * 0.43, sz * j * 0.12)
				)
			end
			for j = 1, 2 do
				local x = sx * (11.4 + j * 1.7)
				local z = sz * (8.7 + j * 0.9)
				part(
					plaza,
					"Inert rift-glass shard",
					Vector3.new(x, 1.15, z),
					Vector3.new(0.55, 1.6 + j * 0.37, 0.62),
					violet,
					Enum.Material.Neon,
					false,
					CFrame.Angles(sz * 0.24, j * 0.63, sx * 0.31)
				)
			end
		end
	end
end
function Fracture.finish()
	-- Final visual-only ground pass after SiteGround and FallenKingdom. Never
	-- change occupancy, height, water, the ditch, or the surrounding meadow.
	local terrain = workspace.Terrain
	local region = Region3.new(Vector3.new(-24, -12, 72), Vector3.new(24, 8, 116))
	local materials, occupancy = terrain:ReadVoxels(region, 4)
	for ix = 1, 12 do
		for iz = 1, 11 do
			local x = -24 + (ix - 0.5) * 4
			local z = 72 + (iz - 0.5) * 4 - center.Z
			if x * x + z * z <= radius * radius then
				for iy = 1, 5 do
					if materials[ix][iy][iz] == Enum.Material.Grass then
						materials[ix][iy][iz] = Enum.Material.Ground
					end
				end
			end
		end
	end
	terrain:WriteVoxels(region, 4, materials, occupancy)
	print("[Origins17.7] Central First Fracture and historical blast plaza generated")
end
return Fracture
