-- Original modular geometry. Decorative pieces never block combat rays or movement.
local HollowPlan = require(script.Parent.HollowPlan)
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
	-- [Origins17.8.3.1] Keep decorative trunks AND crowns clear of fortress geometry.
	-- Conservative horizontal radius includes all branches; resource trees use a separate builder.
	local radius = 12 * scale
	local function overlaps(x1, x2, z1, z2)
		return pos.X + radius >= x1 and pos.X - radius <= x2 and pos.Z + radius >= z1 and pos.Z - radius <= z2
	end
	if
		pos.Y < 36
		and pos.Y > -12
		and (
			overlaps(-190, -162, -234, 258)
			or overlaps(162, 190, -234, 258)
			or overlaps(-190, 190, -234, -206)
			or overlaps(-190, 190, 230, 258)
			or overlaps(-172, -152, -92, -27)
			or overlaps(152, 172, -92, -27)
			or overlaps(-172, -152, 144, 211)
			or overlaps(152, 172, 144, 211)
		)
	then
		return
	end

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
	local terrain = workspace.Terrain
	local region = Region3.new(
		Vector3.new(pos.X - rx - 12, -12, pos.Z - rz - 12),
		Vector3.new(pos.X + rx + 12, 4, pos.Z + rz + 12)
	):ExpandToGrid(4)
	local corner = region.CFrame.Position - region.Size / 2
	local nx, ny, nz = region.Size.X / 4, region.Size.Y / 4, region.Size.Z / 4
	local materials, occupancies = terrain:ReadVoxels(region, 4)
	-- An irregular elliptical basin, with a gently rising shoreline at Y=0.
	-- A terrain voxel has one material, so partial ground cells form the bank;
	-- fully excavated cells above the sediment are filled with actual water.
	local function radius(x, z)
		local dx, dz = (x - pos.X) / rx, (z - pos.Z) / rz
		local theta = math.atan2(dz, dx)
		return math.sqrt(dx * dx + dz * dz)
			/ (1 + 0.075 * math.sin(theta * 3 + 0.5) + 0.045 * math.cos(theta * 5))
	end
	for ix = 1, nx do
		local x = corner.X + (ix - 0.5) * 4
		for iy = 1, ny do
			local bottom = corner.Y + (iy - 1) * 4
			for iz = 1, nz do
				local z = corner.Z + (iz - 0.5) * 4
				local r = radius(x, z)
				-- Preserve the pre-existing road/materials outside the organic shoreline.
				if r < 1.15 then
					local slope = math.clamp((1.15 - r) / 0.34, 0, 1)
					local bed = -4 * slope - 1.5 * math.clamp((0.81 - r) / 0.81, 0, 1)
					local fill = math.clamp((bed - bottom) / 4, 0, 1)
					local material = Enum.Material.Air
					if fill > 0 then
						material = if r > 1.02 then Enum.Material.Grass else Enum.Material.Ground
					elseif r < 0.91 and bottom < -0.3 then
						material = Enum.Material.Water
						fill = math.clamp((-0.3 - bottom) / 4, 0, 1)
					end
					materials[ix][iy][iz], occupancies[ix][iy][iz] = material, fill
				end
			end
		end
	end
	terrain:WriteVoxels(region, 4, materials, occupancies)
	-- Irregular shore decoration; no artificial ring or floating lily-pad parts.
	for i = 1, 14 do
		local angle = i * 2.399963
		local spread = 1.11 + 0.06 * math.sin(i * 4.2)
		local edge = pos + Vector3.new(math.cos(angle) * rx * spread, 0, math.sin(angle) * rz * spread)
		if i % 3 == 0 then
			Scenery.rock(parent, edge, 0.45 + i % 4 * 0.16, angle)
		else
			for j = 1, 3 do
				local reed = edge + Vector3.new(j * 0.27, 0, j * 0.24)
				local height = 0.8 + (i + j) % 5 * 0.21
				local stem = Scenery.part(
					parent,
					"Shore reed",
					Vector3.new(0.09, height, 0.1),
					CFrame.new(reed + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, angle, (j - 2) * 0.13),
					sage,
					Enum.Material.Grass,
					false
				)
				stem.CastShadow = false
			end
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
		"Outer cottage doorstep",
		Vector3.new(6.5, 0.32, 1.6),
		Vector3.new(0, 0.16, -14.35),
		slate,
		Enum.Material.Slate,
		true
	)
	block(
		"Inner cottage doorstep",
		Vector3.new(6.5, 0.62, 1.6),
		Vector3.new(0, 0.31, -12.95),
		slate,
		Enum.Material.Slate,
		true
	)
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
	Scenery.pond(root, Vector3.new(-337, 0, 46), 24, 16)
	-- Reserve the ponds, waygate clearing and trail from random solid scenery.
	local function reserved(x, z, margin)
		if HollowPlan.reserved(x, z, margin) then
			return true
		end
		local function pond(cx, cz, rx, rz)
			return ((x - cx) / (rx * 1.18 + margin)) ^ 2 + ((z - cz) / (rz * 1.18 + margin)) ^ 2 < 1
		end
		return pond(123, 113, 29, 23)
			or pond(-337, 46, 24, 16)
			or (x - 44) ^ 2 + (z - 120) ^ 2 < (15 + margin) ^ 2
			or (x > -margin and x < 44 + margin and math.abs(z - 120) < 5 + margin)
	end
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
			local scale = random:NextNumber(0.72, 1.22)
			if not reserved(at.X, at.Z, 5) then
				Scenery.tree(root, at, scale, if at.X < 0 then 1 else 2)
			end
		end
	end
	for i = 1, 18 do
		local side = if i % 2 == 0 then -1 else 1

		local at = Vector3.new(side * random:NextNumber(110, 400), 0, random:NextNumber(195, 285))
		local scale = random:NextNumber(0.9, 1.6)
		if not reserved(at.X, at.Z, 8) then
			Scenery.tree(root, at, scale, i % 2 + 1)
		end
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
			local at = cluster + Vector3.new(random:NextNumber(-22, 22), 0.25, random:NextNumber(-20, 20))
			if not reserved(at.X, at.Z, 1) then
				Scenery.flowers(root, at, i + math.floor(math.abs(cluster.X)))
			end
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
		if
			math.abs(x) > 85
			and math.abs(z - 15) > 18
			and not inIrondeepMine(x, z, 0.8)
			and not reserved(x, z, 1)
		then
			Scenery.grass(root, Vector3.new(x, 0.2, z), i)
		end
	end
	for i = 1, 44 do
		local x = if i % 2 == 0 then random:NextNumber(185, 350) else random:NextNumber(-400, -365)
		local z = random:NextNumber(-160, 170)
		if math.abs(z - 15) > 22 and not (x > 220 and x < 300 and z < 0 and z > -125) then
			local scale = random:NextNumber(0.5, 2.2)
			-- Reserve the Irondeep mine footprint, with room for the largest scattered rocks.
			if not inIrondeepMine(x, z, 5) and not reserved(x, z, 5) then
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
