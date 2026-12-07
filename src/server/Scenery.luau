-- Original modular geometry. Decorative pieces never block combat rays or movement.
local Scenery = {}
local CollectionService = game:GetService("CollectionService")
local oak = Color3.fromRGB(79, 60, 43)
local slate = Color3.fromRGB(98, 107, 102)
local sage = Color3.fromRGB(81, 113, 66)
local cream = Color3.fromRGB(171, 163, 131)
function Scenery.part(parent, name, size, cf, color, material, solid, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.CanTouch = false
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
function Scenery.beam(parent, name, a, b, width, color, solid)
	return Scenery.part(
		parent,
		name,
		Vector3.new(width, width, (b - a).Magnitude),
		CFrame.lookAt((a + b) / 2, b),
		color,
		Enum.Material.Wood,
		solid
	)
end
function Scenery.disk(parent, name, pos, rx, rz, color, material)
	return Scenery.part(
		parent,
		name,
		Vector3.new(0.16, rx * 2, rz * 2),
		CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		material,
		false,
		Enum.PartType.Cylinder
	)
end
function Scenery.tree(parent, pos, scale, variant)
	local m = Instance.new("Model")
	m.Name = if variant == 1 then "Silverleaf tree" else "Old meadow oak"
	m.Parent = parent
	local height = (if variant == 1 then 16.5 else 13.8) * scale
	local tint = if variant == 1 then Color3.fromRGB(104, 133, 77) else Color3.fromRGB(79, 107, 53)
	local phase = (pos.X + pos.Z) * 0.41
	Scenery.part(
		m,
		"Weathered trunk",
		Vector3.new(height, 1.55 * scale, 1.55 * scale),
		CFrame.new(pos + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, 1.53),
		oak,
		Enum.Material.Wood,
		true,
		Enum.PartType.Cylinder
	)
	for i = 1, 4 do
		local angle = phase + i * 2.4
		local spread = (3.7 + i % 3 * 0.65) * scale
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local tip = pos + direction * spread + Vector3.new(0, height * (0.62 + i * 0.085), 0)
		Scenery.beam(
			m,
			"Forked bough",
			pos + Vector3.new(0, height * (0.44 + i * 0.055), 0),
			tip,
			(0.74 - i * 0.069) * scale,
			oak,
			false
		)
		for cluster = 1, 2 do
			local ref = tip
				+ direction * (cluster - 1) * scale * 1.55
				+ Vector3.new(0, (2.45 - cluster * 0.48) * scale, 0)
			local shade = tint:Lerp(
				if cluster == 1 then Color3.fromRGB(42, 71, 38) else Color3.fromRGB(143, 153, 79),
				0.16 + i % 3 * 0.11
			)
			local size = Vector3.new(8.2 - cluster * 1.6, 5.8 - cluster * 0.5, 5.5 - cluster * 0.48) * scale
			Scenery.part(
				m,
				"Layered foliage",
				size,
				CFrame.new(ref) * CFrame.Angles(0.17 * cluster, -angle, 0.12 * i),
				shade,
				Enum.Material.LeafyGrass,
				false,
				Enum.PartType.Ball
			)
		end
	end
	Scenery.part(
		m,
		"Crown",
		Vector3.new(6.9, 6.2, 6.1) * scale,
		CFrame.new(pos + Vector3.new(0.38 * scale, height + 2.5 * scale, 0)),
		tint,
		Enum.Material.LeafyGrass,
		false,
		Enum.PartType.Ball
	)
end
function Scenery.rock(parent, pos, scale, turn)
	local p = Scenery.part(
		parent,
		"Mossy fieldstone",
		Vector3.new(4, 2.9, 3) * scale,
		CFrame.new(pos + Vector3.new(0, scale, 0)) * CFrame.Angles(0, turn, 0.12),
		slate,
		Enum.Material.Rock,
		scale > 1.3,
		Enum.PartType.Ball
	)
	if scale > 1 then
		Scenery.part(
			parent,
			"Moss cap",
			Vector3.new(2.8, 0.25, 2) * scale,
			CFrame.new(p.Position + Vector3.new(0, 1.15 * scale, 0)) * CFrame.Angles(0, turn, 0),
			sage,
			Enum.Material.Grass,
			false,
			Enum.PartType.Ball
		)
	end
end
function Scenery.flowers(parent, pos, seed)
	local random = Random.new(seed)
	local colors = {
		Color3.fromRGB(237, 201, 94),
		Color3.fromRGB(186, 144, 193),
		Color3.fromRGB(237, 215, 186),
		Color3.fromRGB(202, 122, 139),
	}
	for i = 1, 3 do
		local offset = Vector3.new(random:NextNumber(-1.8, 1.8), 0, random:NextNumber(-1.8, 1.8))
		local height = random:NextNumber(0.7, 1.3)
		Scenery.part(
			parent,
			"Wildflower stem",
			Vector3.new(0.07, height, 0.07),
			CFrame.new(pos + offset + Vector3.new(0, height / 2, 0)),
			sage,
			Enum.Material.Grass,
			false
		)
		local at = pos + offset + Vector3.new(0, height, 0)
		Scenery.part(
			parent,
			"Meadow blossom",
			Vector3.new(0.65, 0.14, 0.65),
			CFrame.new(at) * CFrame.Angles(0, i, 0),
			colors[seed % #colors + 1],
			Enum.Material.SmoothPlastic,
			false,
			Enum.PartType.Ball
		)
		Scenery.part(
			parent,
			"Pollen heart",
			Vector3.new(0.2, 0.18, 0.2),
			CFrame.new(at + Vector3.new(0, 0.09, 0)),
			Color3.fromRGB(241, 189, 72),
			Enum.Material.SmoothPlastic,
			false,
			Enum.PartType.Ball
		)
	end
end
function Scenery.grass(parent, pos, seed)
	for i = 1, 3 do
		local p = Scenery.part(
			parent,
			"Meadow grass blade",
			Vector3.new(0.16, 0.65 + (seed % 4) * 0.12, 0.65),
			CFrame.new(pos + Vector3.new((i - 2) * 0.24, 0.4, 0))
				* CFrame.Angles(0, i * 1.4, math.rad((i - 2) * 18)),
			Color3.fromRGB(85 + seed % 20, 116 + seed % 20, 61),
			Enum.Material.Grass,
			false
		)
		p.CastShadow = false
	end
end
function Scenery.pond(parent, pos, rx, rz)
	Scenery.disk(
		parent,
		"Pond gravel shore",
		pos + Vector3.new(0, 0.18, 0),
		rx + 3,
		rz + 3,
		Color3.fromRGB(113, 114, 89),
		Enum.Material.Pebble
	)
	local water = Scenery.disk(
		parent,
		"Shallow pond water",
		pos + Vector3.new(0, 0.35, 0),
		rx,
		rz,
		Color3.fromRGB(72, 143, 143),
		Enum.Material.Glass
	)
	water.Transparency = 0.25
	water.Reflectance = 0.16
	for i = 1, 12 do
		local a = i * math.pi / 6
		local edge = pos + Vector3.new(math.cos(a) * (rx + 1), 0, math.sin(a) * (rz + 1))
		Scenery.rock(parent, edge, 0.6 + i % 3 * 0.2, a)
		if i % 2 == 0 then
			for j = 1, 3 do
				local reed = edge + Vector3.new(j * 0.3, 0, j * 0.2)
				Scenery.part(
					parent,
					"Pond reed",
					Vector3.new(0.1, 2.3, 0.1),
					CFrame.new(reed + Vector3.new(0, 1.15, 0)) * CFrame.Angles(0, 0, 0.12 * j),
					sage,
					Enum.Material.Grass,
					false
				)
				Scenery.part(
					parent,
					"Reed head",
					Vector3.new(0.24, 0.6, 0.24),
					CFrame.new(reed + Vector3.new(0.25 * j, 2.3, 0)),
					oak,
					Enum.Material.Wood,
					false
				)
			end
		end
	end
	for i = 1, 5 do
		local at = pos + Vector3.new(math.sin(i * 2) * rx * 0.55, 0.48, math.cos(i * 2) * rz * 0.5)
		Scenery.disk(parent, "Lily pad", at, 1.1, 0.9, Color3.fromRGB(80, 128, 71), Enum.Material.Grass)
		if i % 2 == 0 then
			Scenery.part(
				parent,
				"Water lily",
				Vector3.new(0.7, 0.4, 0.7),
				CFrame.new(at + Vector3.new(0, 0.2, 0)),
				Color3.fromRGB(226, 190, 193),
				Enum.Material.SmoothPlastic,
				false,
				Enum.PartType.Ball
			)
		end
	end
end
function Scenery.house(parent, position, turn, variant)
	local model = Instance.new("Model")
	model.Name = if variant % 2 == 0 then "Abandoned apothecary" else "Ashen timber cottage"
	model.Parent = parent
	local origin = CFrame.new(position) * CFrame.Angles(0, math.rad(turn), 0)
	local function block(name, size, pos, color, mat, solid, rotation)
		return Scenery.part(
			model,
			name,
			size,
			origin * CFrame.new(pos) * (rotation or CFrame.identity),
			color,
			mat,
			solid
		)
	end
	block(
		"Stone footing",
		Vector3.new(30, 0.6, 24),
		Vector3.new(0, 0.3, 0),
		slate,
		Enum.Material.Cobblestone,
		true
	)
	block("Oak floor", Vector3.new(27, 0.25, 21), Vector3.new(0, 0.7, 0), oak, Enum.Material.WoodPlanks, true)
	block(
		"Back plaster",
		Vector3.new(28, 9, 0.8),
		Vector3.new(0, 5.1, 10.5),
		cream,
		Enum.Material.Plaster,
		true
	)
	for _, side in { -1, 1 } do
		block(
			"Side plaster",
			Vector3.new(0.8, 9, 22),
			Vector3.new(side * 13.5, 5.1, 0),
			cream,
			Enum.Material.Plaster,
			true
		)
		block(
			"Door side",
			Vector3.new(10.5, 9, 0.8),
			Vector3.new(side * 8.75, 5.1, -10.5),
			cream,
			Enum.Material.Plaster,
			true
		)
		for _, z in { -10.6, 0, 10.6 } do
			block(
				"Structural oak",
				Vector3.new(0.8, 10, 0.9),
				Vector3.new(side * 13.7, 5.5, z),
				oak,
				Enum.Material.Wood,
				true
			)
		end
		block(
			"Eaves beam",
			Vector3.new(1, 0.8, 24),
			Vector3.new(side * 13.5, 10, 0),
			oak,
			Enum.Material.Wood,
			false
		)
		block(
			"Dark window",
			Vector3.new(4.6, 3.6, 0.15),
			Vector3.new(side * 8.8, 6, -11),
			Color3.fromRGB(35, 44, 39),
			Enum.Material.SmoothPlastic,
			false
		)
		for _, sign in { -1, 1 } do
			block(
				"Crossed window board",
				Vector3.new(5.4, 0.45, 0.25),
				Vector3.new(side * 8.8, 6, -11.2),
				oak,
				Enum.Material.Wood,
				false,
				CFrame.Angles(0, 0, sign * 0.5)
			)
		end
		block(
			"Clay shingle roof",
			Vector3.new(19, 0.8, 26),
			Vector3.new(side * 7.5, 14.4, 0),
			if variant % 2 == 0 then Color3.fromRGB(103, 100, 82) else Color3.fromRGB(118, 73, 55),
			Enum.Material.Slate,
			true,
			CFrame.Angles(0, 0, side * -0.59)
		)
		Scenery.beam(
			model,
			"Gable truss",
			origin:PointToWorldSpace(Vector3.new(side * 13.5, 10, -11)),
			origin:PointToWorldSpace(Vector3.new(0, 19.6, -11)),
			0.65,
			oak,
			false
		)
		Scenery.beam(
			model,
			"Diagonal timber",
			origin:PointToWorldSpace(Vector3.new(side * 13.5, 1, -11.1)),
			origin:PointToWorldSpace(Vector3.new(side * 3.7, 9.5, -11.1)),
			0.4,
			oak,
			false
		)
	end
	block("Door lintel", Vector3.new(7, 1.5, 1.3), Vector3.new(0, 9.4, -10.5), oak, Enum.Material.Wood, true)
	block("Roof ridge", Vector3.new(1, 1, 27), Vector3.new(0, 19.7, 0), oak, Enum.Material.Wood, false)
	block(
		"Leaning door",
		Vector3.new(3, 7.2, 0.3),
		Vector3.new(3, 4.2, -8),
		Color3.fromRGB(96, 77, 49),
		Enum.Material.WoodPlanks,
		true,
		CFrame.Angles(0, -0.8, 0.12)
	)
	block("Chimney", Vector3.new(3.4, 12, 3.4), Vector3.new(8.5, 13, 6), slate, Enum.Material.Brick, true)
	block("Chimney cap", Vector3.new(4, 0.7, 4), Vector3.new(8.5, 19.2, 6), slate, Enum.Material.Slate, false)
	block(
		"Broken table",
		Vector3.new(6, 0.5, 3),
		Vector3.new(-6, 3.1, 4),
		oak,
		Enum.Material.WoodPlanks,
		true,
		CFrame.Angles(0, 0, 0.08)
	)
	for _, x in { -8, -4 } do
		block(
			"Table trestle",
			Vector3.new(0.45, 2.4, 2.3),
			Vector3.new(x, 1.8, 4),
			oak,
			Enum.Material.Wood,
			true
		)
	end
	block(
		"Crate",
		Vector3.new(2.8, 2.8, 2.8),
		Vector3.new(8, 2.1, -4),
		Color3.fromRGB(113, 88, 59),
		Enum.Material.WoodPlanks,
		true
	)
	local lantern = block(
		"Old lantern glass",
		Vector3.new(0.6, 1, 0.6),
		Vector3.new(-3.6, 7, -11.5),
		Color3.fromRGB(242, 184, 88),
		Enum.Material.Neon,
		false
	)
	local light = Instance.new("PointLight")
	light.Color = lantern.Color
	light.Range = 11
	light.Brightness = 0.65
	light.Shadows = false
	light.Parent = lantern
	block(
		"Lantern cap",
		Vector3.new(0.9, 0.2, 0.9),
		Vector3.new(-3.6, 7.6, -11.5),
		oak,
		Enum.Material.Metal,
		false
	)
	for i = 1, 3 do
		Scenery.grass(model, origin:PointToWorldSpace(Vector3.new(-10 + i * 5, 0.75, -7 + i)), i)
	end
end
function Scenery.dress(parent)
	local root = Instance.new("Folder")
	root.Name = "Living landscape"
	root.Parent = parent
	local random = Random.new(70317)
	local function inIrondeepMine(x, z, margin)
		return math.abs(x - 308) < 14 + margin and z > -107 - margin and z < -15 + margin
	end
	Scenery.pond(root, Vector3.new(123, 0, 113), 29, 23)
	Scenery.pond(root, Vector3.new(-337, 0, 40), 24, 20)
	-- Hand-placed clusters leave the altar, roads, spawn, mana nodes and arena readable.
	for _, cluster in
		{
			Vector3.new(-128, 0, 115),
			Vector3.new(176, 0, 126),
			Vector3.new(-333, 0, -75),
			Vector3.new(-190, 0, 100),
			Vector3.new(335, 0, 104),
			Vector3.new(118, 0, -100),
		}
	do
		for _ = 1, 9 do
			local at = cluster + Vector3.new(random:NextNumber(-42, 42), 0, random:NextNumber(-38, 38))
			Scenery.tree(root, at, random:NextNumber(0.72, 1.22), if at.X < 0 then 1 else 2)
		end
	end
	for i = 1, 18 do
		local side = if i % 2 == 0 then -1 else 1
		Scenery.tree(
			root,
			Vector3.new(side * random:NextNumber(110, 400), 0, random:NextNumber(195, 285)),
			random:NextNumber(0.9, 1.6),
			i % 2 + 1
		)
	end
	for _, cluster in
		{
			Vector3.new(-110, 0, 95),
			Vector3.new(90, 0, 115),
			Vector3.new(-305, 0, 85),
			Vector3.new(225, 0, 75),
			Vector3.new(95, 0, -60),
		}
	do
		for i = 1, 16 do
			Scenery.flowers(
				root,
				cluster + Vector3.new(random:NextNumber(-22, 22), 0.25, random:NextNumber(-20, 20)),
				i + math.floor(math.abs(cluster.X))
			)
		end
		local anchor = Scenery.part(
			root,
			"Butterfly meadow",
			Vector3.new(0.2, 0.2, 0.2),
			CFrame.new(cluster + Vector3.new(0, 3.5, 0)),
			sage,
			Enum.Material.SmoothPlastic,
			false
		)
		anchor.Transparency = 1
		CollectionService:AddTag(anchor, "RiftButterflyAnchor")
	end
	for i = 1, 135 do
		local x, z = random:NextNumber(-380, 380), random:NextNumber(-160, 230)
		if math.abs(x) > 85 and math.abs(z - 15) > 18 and not inIrondeepMine(x, z, 0.8) then
			Scenery.grass(root, Vector3.new(x, 0.2, z), i)
		end
	end
	for i = 1, 44 do
		local x = if i % 2 == 0 then random:NextNumber(185, 350) else random:NextNumber(-400, -365)
		local z = random:NextNumber(-160, 170)
		if math.abs(z - 15) > 22 and not (x > 220 and x < 300 and z < 0 and z > -125) then
			local scale = random:NextNumber(0.5, 2.2)
			-- Reserve the Irondeep mine footprint, with room for the largest scattered rocks.
			if not inIrondeepMine(x, z, 5) then
				Scenery.rock(root, Vector3.new(x, 0, z), scale, i)
			end
		end
	end
	for i = 1, 18 do
		local x = -445 + (i - 1) * 53
		Scenery.part(
			root,
			"Distant crag",
			Vector3.new(65, random:NextNumber(50, 95), 56),
			CFrame.new(x, 14, -500) * CFrame.Angles(0, i, 0.15),
			Color3.fromRGB(81, 91, 86),
			Enum.Material.Rock,
			true,
			Enum.PartType.Ball
		)
	end
	for _, side in { -1, 1 } do
		for i = 1, 9 do
			Scenery.part(
				root,
				"Boundary hill",
				Vector3.new(65, 35 + i % 3 * 10, 90),
				CFrame.new(side * 465, 4, 220 - i * 67),
				Color3.fromRGB(76, 91, 67),
				Enum.Material.Grass,
				true,
				Enum.PartType.Ball
			)
		end
	end
	return root
end
return Scenery
