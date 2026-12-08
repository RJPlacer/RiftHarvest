-- Update 17.2: original procedural architectural details; no external assets.
local Scenery = require(script.Parent.Scenery)
local Sanctuary = {}
local stone = Color3.fromRGB(112, 114, 108)
local pale = Color3.fromRGB(169, 162, 144)
local slate = Color3.fromRGB(62, 72, 80)
local wood = Color3.fromRGB(76, 53, 37)
local iron = Color3.fromRGB(54, 49, 44)
local bronze = Color3.fromRGB(142, 104, 58)
local gold = Color3.fromRGB(200, 156, 86)
local flame = Color3.fromRGB(255, 194, 117)
local green = Color3.fromRGB(66, 99, 52)
local function part(parent, name, at, size, color, material, solid, rotation, shape)
	return Scenery.part(
		parent,
		name,
		size,
		CFrame.new(at) * (rotation or CFrame.identity),
		color,
		material,
		solid,
		shape
	)
end
local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name, f.Parent = name, parent
	return f
end
local function beam(parent, name, a, b, w, d, tint, material)
	return Scenery.part(
		parent,
		name,
		Vector3.new(w, d, (b - a).Magnitude + 0.03),
		CFrame.lookAt(
			(a + b) / 2,
			b,
			if math.abs((b - a).Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
		),
		tint,
		material,
		false
	)
end
local function drum(parent, name, at, h, diameter, color, material, solid)
	return part(
		parent,
		name,
		at,
		Vector3.new(h, diameter, diameter),
		color,
		material,
		solid,
		CFrame.Angles(0, 0, math.pi / 2),
		Enum.PartType.Cylinder
	)
end
local function light(parent, name, at, range, brightness)
	local glass = part(parent, name, at, Vector3.new(0.52, 0.75, 0.52), flame, Enum.Material.Neon, false)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = flame, range, brightness, false, glass
	for _, y in { -0.45, 0.45 } do
		part(
			parent,
			"Lantern cap",
			at + Vector3.new(0, y, 0),
			Vector3.new(0.78, 0.15, 0.78),
			iron,
			Enum.Material.Metal,
			false
		)
	end
	for _, x in { -0.32, 0.32 } do
		for _, z in { -0.32, 0.32 } do
			part(
				parent,
				"Lantern cage",
				at + Vector3.new(x, 0, z),
				Vector3.new(0.08, 0.85, 0.08),
				iron,
				Enum.Material.Metal,
				false
			)
		end
	end
end
local function arch(parent, name, center, radius, rise, thickness, tint, sideWall)
	local function point(a)
		local u = radius * math.cos(a)
		local y = rise * math.sin(a)
		return center + (if sideWall then Vector3.new(0, y, u) else Vector3.new(u, y, 0))
	end
	for i = 0, 11 do
		beam(
			parent,
			name,
			point(i * math.pi / 12),
			point((i + 1) * math.pi / 12),
			thickness,
			thickness,
			tint,
			Enum.Material.Limestone
		)
	end
end
local function ring(parent, name, center, radius, thickness, height, tint)
	for i = 0, 19 do
		local a, b = i * math.pi / 10, (i + 1) * math.pi / 10
		local p = center + Vector3.new(radius * math.cos(a), 0, radius * math.sin(a))
		local q = center + Vector3.new(radius * math.cos(b), 0, radius * math.sin(b))
		beam(parent, name, p, q, thickness, height, tint, Enum.Material.Metal)
	end
end
local function chandelier(parent, z)
	local center = Vector3.new(0, 20.8, z)
	beam(
		parent,
		"Chandelier suspension",
		center + Vector3.new(0, 0.7, 0),
		Vector3.new(0, 39.0, z),
		0.16,
		0.16,
		iron,
		Enum.Material.Metal
	)
	ring(parent, "Forged chandelier ring", center, 3.2, 0.23, 0.35, bronze)
	ring(parent, "Inner chandelier ring", center, 1.15, 0.18, 0.25, bronze)
	for i = 0, 7 do
		local a = i * math.pi / 4
		local v = Vector3.new(math.cos(a), 0, math.sin(a))
		local outer = center + v * 3.2
		beam(parent, "Chandelier spoke", center + v * 1.05, outer, 0.16, 0.19, bronze, Enum.Material.Metal)
		drum(
			parent,
			"Candle cup",
			outer + Vector3.new(0, 0.26, 0),
			0.16,
			0.72,
			gold,
			Enum.Material.Metal,
			false
		)
		part(
			parent,
			"Wax candle",
			outer + Vector3.new(0, 0.66, 0),
			Vector3.new(0.25, 0.65, 0.25),
			pale,
			Enum.Material.SmoothPlastic,
			false
		)
		local wick = part(
			parent,
			"Candle flame",
			outer + Vector3.new(0, 1.1, 0),
			Vector3.new(0.16, 0.35, 0.16),
			flame,
			Enum.Material.Neon,
			false,
			nil,
			Enum.PartType.Ball
		)
		if i % 2 == 0 then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = flame, 24, 0.75, wick
		end
		if i % 2 == 0 then
			beam(
				parent,
				"Chandelier brace",
				outer,
				center + Vector3.new(0, 3.4, 0),
				0.1,
				0.1,
				iron,
				Enum.Material.Metal
			)
		end
	end
end
local function bellTower(parent)
	local tower = folder(parent, "Bourdon bell tower")
	-- Build in the original bell coordinate frame, then translate the complete tower.
	local z = -66
	local floor = 0.57
	local top = floor + 42
	local function masonry(name, x, y, dz, w, h, d)
		return part(
			tower,
			name,
			Vector3.new(x, y, z + dz),
			Vector3.new(w, h, d),
			stone,
			Enum.Material.Cobblestone,
			true
		)
	end
	local function deck(name, x, y, dz, w, d)
		return part(
			tower,
			name,
			Vector3.new(x, y - 0.25, z + dz),
			Vector3.new(w, 0.5, d),
			pale,
			Enum.Material.Limestone,
			true
		)
	end
	local function rail(a, b)
		Scenery.part(
			tower,
			"Belfry guard rail",
			Vector3.new(0.24, 0.24, (b - a).Magnitude + 0.08),
			CFrame.lookAt((a + b) / 2, b),
			iron,
			Enum.Material.Metal,
			true
		)
	end
	local function fence(x1, z1, x2, z2, y)
		local a = Vector3.new(x1, y, z + z1)
		local b = Vector3.new(x2, y, z + z2)
		local n = math.max(1, math.ceil((b - a).Magnitude / 1.35))
		for i = 0, n do
			local at = a:Lerp(b, i / n)
			part(
				tower,
				"Belfry safety baluster",
				at + Vector3.new(0, 1.5, 0),
				Vector3.new(0.18, 3, 0.18),
				iron,
				Enum.Material.Metal,
				true
			)
		end
		rail(a + Vector3.new(0, 2.85, 0), b + Vector3.new(0, 2.85, 0))
		rail(a + Vector3.new(0, 1.5, 0), b + Vector3.new(0, 1.5, 0))
	end
	-- Hollow 20x20 shaft; the east doorway joins the nave, and the south doorway
	-- opens directly onto the terrace. Both reach the bottom landing.
	deck("Bell tower entrance floor", 0, floor, 0, 20, 20)
	masonry("Tower west wall", -9.35, (floor + top) / 2, 0, 1.3, 42, 20)
	masonry("Tower north wall", 0, (floor + top) / 2, -9.35, 17.4, 42, 1.3)
	for _, side in { -1, 1 } do
		masonry("Tower side doorway jamb", 9.35, floor + 3.6, side * 6.7, 1.3, 7.2, 6.6)
	end
	masonry("Tower east upper wall", 9.35, (floor + 7.2 + top) / 2, 0, 1.3, 42 - 7.2, 20)
	masonry("Tower front doorway left jamb", -8.5, floor + 3.6, 9.35, 3, 7.2, 1.3)
	masonry("Tower front doorway right jamb", 4.5, floor + 3.6, 9.35, 11, 7.2, 1.3)
	masonry("Tower front upper wall", 0, (floor + 7.2 + top) / 2, 9.35, 17.4, 42 - 7.2, 1.3)
	-- A continuous 6-flight switchback: 14 risers of 0.5 per flight, 7-stud rise.
	-- End landings are 3.1 studs deep and the paired flights have 14 studs of pitch clearance.
	for flight = 1, 6 do
		local side = if flight % 2 == 1 then -1 else 1
		local direction = side
		local cx = side * 4.35
		local startY = floor + (flight - 1) * 7
		for step = 1, 14 do
			local dz = direction * (-5.6 + (step - 0.5) * 0.8)
			local y = startY + step * 0.5
			deck("Bourdon stair tread", cx, y, dz, 7.65, 0.84)
			-- Central handrail is collidable, with posts on the stair edge.
			if step % 2 == 0 or step == 1 then
				part(
					tower,
					"Stair handrail post",
					Vector3.new(side * 0.53, y + 1.25, z + dz),
					Vector3.new(0.18, 2.5, 0.18),
					iron,
					Enum.Material.Metal,
					true
				)
			end
		end
		rail(
			Vector3.new(side * 0.53, startY + 2.5, z - direction * 5.6),
			Vector3.new(side * 0.53, startY + 9.5, z + direction * 5.6)
		)
		local landingY = startY + 7
		deck("Bourdon switchback landing", 0, landingY, direction * 7.15, 17.4, 3.14)
		local lampZ = direction * 8.5
		part(
			tower,
			"Tower lantern bracket",
			Vector3.new(-8.1, landingY + 2.65, z + lampZ),
			Vector3.new(1.1, 0.18, 0.18),
			iron,
			Enum.Material.Metal,
			false
		)
		light(tower, "Tower stair lantern", Vector3.new(-7.65, landingY + 2.12, z + lampZ), 12, 0.9)
	end
	-- Belfry deck deliberately leaves the final right-hand flight open.
	-- The penultimate flight below the left deck retains 6.5 studs of clearance.
	deck("Belfry west viewing deck", -4.2, top, 0, 9, 11.2)
	deck("Belfry east perimeter deck", 8.25, top, 0, 0.9, 11.2)
	deck("Belfry north viewing deck", 0, top, -7.15, 17.4, 3.14)
	fence(0.3, -5.6, 0.3, 5.6, top)
	fence(0.3, -5.6, 7.8, -5.6, top)
	fence(7.8, -5.6, 7.8, 5.6, top)
	-- Outer parapets prevent falling through the four open belfry arches.
	for _, side in { -1, 1 } do
		masonry("Belfry parapet", 0, top + 0.65, side * 9.35, 20, 1.3, 1.3)
		masonry("Belfry parapet", side * 9.35, top + 0.65, 0, 1.3, 1.3, 17.4)
		fence(-8.1, side * 8.55, 8.1, side * 8.55, top + 1.3)
		fence(side * 8.55, -8.1, side * 8.55, 8.1, top + 1.3)
		for _, dz in { -8.65, 8.65 } do
			masonry("Belfry pier", side * 8.65, 49.9, dz, 2.7, 15, 2.7)
		end
		arch(tower, "Belfry stone arch", Vector3.new(side * 8.65, 50, z), 7.3, 6.3, 0.95, pale, true)
		arch(tower, "Belfry stone arch", Vector3.new(0, 50, z + side * 8.65), 7.3, 6.3, 0.95, pale, false)
		-- Cornices are perimeter strips rather than solid slabs across the stairwell.
		for _, y in { 12, 26, 42.4 } do
			part(
				tower,
				"Tower perimeter cornice",
				Vector3.new(side * 9.65, y, z),
				Vector3.new(1.7, 0.55, 21),
				pale,
				Enum.Material.Limestone,
				false
			)
			part(
				tower,
				"Tower perimeter cornice",
				Vector3.new(0, y, z + side * 9.65),
				Vector3.new(20, 0.55, 1.7),
				pale,
				Enum.Material.Limestone,
				false
			)
		end
	end
	masonry("Bell tower eaves", 0, 57.6, 0, 21, 1.0, 21)
	for _, side in { -1, 1 } do
		part(
			tower,
			"Belfry pitched roof",
			Vector3.new(side * 5.3, 61.2, z),
			Vector3.new(12.7, 0.75, 22),
			slate,
			Enum.Material.Slate,
			true,
			CFrame.Angles(0, 0, -side * math.atan(6.4 / 10.6))
		)
	end
	part(
		tower,
		"Belfry ridge",
		Vector3.new(0, 64.4, z),
		Vector3.new(0.9, 0.85, 22),
		slate,
		Enum.Material.Slate,
		true
	)
	part(
		tower,
		"Bourdon oak headstock",
		Vector3.new(0, 54.9, z),
		Vector3.new(19.5, 0.95, 1.15),
		wood,
		Enum.Material.Wood,
		true
	)
	for _, side in { -1, 1 } do
		part(
			tower,
			"Bell headstock bearing beam",
			Vector3.new(side * 8.65, 54.6, z),
			Vector3.new(1.3, 0.8, 18.5),
			wood,
			Enum.Material.Wood,
			true
		)
	end
	-- Hollow bell skin: overlapping tapered bronze bands, open mouth and hanging clapper.
	local profile = {
		{ 0, 4.25 },
		{ 0.48, 4.03 },
		{ 1.25, 3.38 },
		{ 2.4, 2.65 },
		{ 4.3, 2.38 },
		{ 5.65, 2.02 },
		{
			6.15,
			1.13,
		},
		{
			6.55,
			0.65,
		},
	}
	local base = 45.6
	for j = 1, #profile - 1 do
		local a, b = profile[j], profile[j + 1]
		for i = 0, 23 do
			local t = (i + 0.5) * 2 * math.pi / 24
			local direction = Vector3.new(math.cos(t), 0, math.sin(t))
			local low = Vector3.new(0, base + a[1], z) + direction * a[2]
			local high = Vector3.new(0, base + b[1], z) + direction * b[2]
			local tangent = Vector3.new(-math.sin(t), 0, math.cos(t))
			local up = (high - low).Unit
			local cf = CFrame.fromMatrix((low + high) / 2, tangent, up)
			local width = 2 * math.max(a[2], b[2]) * math.tan(math.pi / 24) + 0.035
			Scenery.part(
				tower,
				"Cast bronze bourdon shell",
				Vector3.new(width, (high - low).Magnitude + 0.055, 0.18),
				cf,
				bronze:Lerp(gold, 0.06 * (j % 3)),
				Enum.Material.Metal,
				false
			)
		end
	end
	ring(tower, "Bourdon mouth lip", Vector3.new(0, base + 0.08, z), 4.25, 0.38, 0.32, gold)
	ring(tower, "Bourdon inscription band", Vector3.new(0, base + 1.16, z), 3.48, 0.22, 0.24, gold)
	drum(tower, "Bell crown", Vector3.new(0, 52.25, z), 0.65, 1.8, bronze, Enum.Material.Metal, false)
	part(
		tower,
		"Bell suspension pin",
		Vector3.new(0, 53.55, z),
		Vector3.new(0.55, 2.4, 0.55),
		iron,
		Enum.Material.Metal,
		false
	)
	part(
		tower,
		"Bourdon clapper rod",
		Vector3.new(0, 48.4, z),
		Vector3.new(0.28, 6.8, 0.28),
		iron,
		Enum.Material.Metal,
		false
	)
	part(
		tower,
		"Bourdon clapper",
		Vector3.new(0, 45.15, z),
		Vector3.new(1.1, 1.35, 1.1),
		iron,
		Enum.Material.Metal,
		false,
		nil,
		Enum.PartType.Ball
	)
	for _, child in tower:GetDescendants() do
		if child:IsA("BasePart") then
			child.CFrame += Vector3.new(-32, 0, 74)
		end
	end
end
function Sanctuary.interior(nave)
	local decor = folder(nave, "Finished nave and lighting")
	-- Fill the two rectangular holes above the facade side masonry.
	for _, side in { -1, 1 } do
		part(
			decor,
			"Upper facade masonry",
			Vector3.new(side * 13.75, 20.96, 15),
			Vector3.new(16.5, 10.03, 2.4),
			stone,
			Enum.Material.Cobblestone,
			true
		)
		-- Stepped masonry spandrels close the rectangular doorway corners without blocking its arch.
		for row = 0, 15 do
			local y = 7.2 + (row + 0.5) * 0.55
			local t = 1 - math.max(0, 1 - (y - 7.2) / 8.6) ^ (1 / 1.4)
			local opening = 5.5 * (1 - t ^ 1.58) + 0.20
			local width = math.max(0.05, 5.5 - opening)
			if width > 0.08 then
				part(
					decor,
					"Portal masonry spandrel",
					Vector3.new(side * (opening + width / 2), y, 15),
					Vector3.new(width, 0.56, 2.35),
					stone,
					Enum.Material.Cobblestone,
					true
				)
			end
		end
		-- Wall-mounted entry lanterns, brackets join the facade instead of floating in air.
		local at = Vector3.new(side * 10.2, 7.0, 17.0)
		beam(
			decor,
			"Entry lantern wall bracket",
			Vector3.new(at.X, 7.65, 16.1),
			Vector3.new(at.X, 7.65, 17),
			0.18,
			0.18,
			iron,
			Enum.Material.Metal
		)
		beam(
			decor,
			"Lantern hanger",
			at + Vector3.new(0, 0.4, 0),
			at + Vector3.new(0, 0.65, 0),
			0.12,
			0.12,
			iron,
			Enum.Material.Metal
		)
		light(decor, "Church entry lantern", at, 22, 1.8)
		for _, z in { 8, -4, -16, -28, -40, -52 } do
			-- Solid backing and blue glass fill the residual clerestory gaps; original pane mosaics remain visible from inside.
			local x = side * 21.2
			part(
				decor,
				"Lancet upper infill",
				Vector3.new(x, 18.4, z),
				Vector3.new(1.9, 0.62, 6.75),
				stone,
				Enum.Material.Cobblestone,
				true
			)
			part(
				decor,
				"Lancet sill infill",
				Vector3.new(x, 8.14, z),
				Vector3.new(1.9, 0.28, 6.75),
				stone,
				Enum.Material.Cobblestone,
				true
			)
			local panel = part(
				decor,
				"Blue lancet glazing",
				Vector3.new(x, 13.35, z),
				Vector3.new(0.22, 10.2, 6.68),
				Color3.fromRGB(52, 90, 139),
				Enum.Material.Glass,
				true
			)
			panel.Transparency = 0.18
			part(
				decor,
				"Lancet inner molding",
				Vector3.new(x - side * 1.08, 8.05, z),
				Vector3.new(0.34, 0.48, 7.3),
				pale,
				Enum.Material.Limestone,
				false
			)
			-- Longitudinal arcade springing between existing columns; open below.
			if z > -52 then
				arch(
					decor,
					"Longitudinal arcade",
					Vector3.new(side * 17.7, 19.8, z - 6),
					6,
					6.0,
					0.7,
					pale,
					true
				)
			end
			local sconce = Vector3.new(side * 16.35, 8.1, z)
			beam(
				decor,
				"Column sconce bracket",
				Vector3.new(side * 17.7, 8.65, z),
				Vector3.new(side * 16.35, 8.55, z),
				0.18,
				0.18,
				bronze,
				Enum.Material.Metal
			)
			light(decor, "Column lantern", sconce, 17, 1.15)
		end
		part(
			decor,
			"Interior upper stone band",
			Vector3.new(side * 20.05, 25.7, -20.5),
			Vector3.new(0.45, 0.8, 73),
			pale,
			Enum.Material.Limestone,
			false
		)
	end
	for _, z in { 2, -22, -45 } do
		chandelier(decor, z)
	end
	bellTower(decor)
end
local function shrub(parent, at, scale, index)
	for j = 0, 4 do
		local a = j * math.pi * 0.4
		local size = Vector3.new(2.1, 1.8, 2.1) * scale
		local p = part(
			parent,
			"Garden shrub",
			at + Vector3.new(math.cos(a) * 0.75 * scale, 0.8 * scale, math.sin(a) * 0.75 * scale),
			size,
			green:Lerp(Color3.fromRGB(101, 125, 64), ((index + j) % 4) * 0.13),
			Enum.Material.Grass,
			false,
			nil,
			Enum.PartType.Ball
		)
		p.CastShadow = true
	end
	for j = 0, 3 do
		local a = j * math.pi / 2 + index
		part(
			parent,
			"Pale garden blossom",
			at + Vector3.new(math.cos(a) * scale, 1.45 * scale, math.sin(a) * scale),
			Vector3.new(0.36, 0.32, 0.36),
			Color3.fromRGB(232, 224, 192),
			Enum.Material.SmoothPlastic,
			false,
			nil,
			Enum.PartType.Ball
		)
	end
end
-- A level masonry terrace, independent of the voxel terrain underneath.
function Sanctuary.terrace(parent)
	local terrace = folder(parent, "Raised Origins church terrace")
	local front = 24
	local rise = 5.7
	part(
		terrace,
		"Continuous stone plinth",
		Vector3.new(0, 0.5, -20),
		Vector3.new(88, 9.4, 88),
		stone,
		Enum.Material.Cobblestone,
		true
	)
	part(
		terrace,
		"Level terrace coping",
		Vector3.new(0, 5.45, -20),
		Vector3.new(88, 0.5, 88),
		pale,
		Enum.Material.Limestone,
		true
	)
	-- Horizontal trim bands emphasize that the base is one rectangular platform.
	for _, side in { -1, 1 } do
		for _, y in { 0.45, 3.0, 5.05 } do
			part(
				terrace,
				"Terrace side ashlar trim",
				Vector3.new(side * 44.08, y, -20),
				Vector3.new(0.18, 0.36, 88),
				slate,
				Enum.Material.Slate,
				false
			)
			part(
				terrace,
				"Terrace end ashlar trim",
				Vector3.new(0, y, -20 + side * 44.08),
				Vector3.new(88, 0.36, 0.18),
				slate,
				Enum.Material.Slate,
				false
			)
		end
	end
	-- Steps descend to the garden path; the top is flush with the coping.
	for i = 1, 12 do
		local h = rise * i / 12
		local dz = front + (12 - i + 0.5) * 1.1
		part(
			terrace,
			"Broad church entrance stair",
			Vector3.new(0, h / 2, dz),
			Vector3.new(14, h, 1.14),
			stone,
			Enum.Material.Cobblestone,
			true
		)
		part(
			terrace,
			"Church stair nosing",
			Vector3.new(0, h + 0.015, dz + 0.42),
			Vector3.new(13.9, 0.03, 0.19),
			pale,
			Enum.Material.Limestone,
			false
		)
	end
	-- Two continuous low balustrades frame the stair rather than obstruct its center.
	for _, side in { -1, 1 } do
		for i = 1, 12 do
			local h = rise * i / 12
			local dz = front + (12 - i + 0.5) * 1.1
			part(
				terrace,
				"Stair cheek wall",
				Vector3.new(side * 7.6, (h + 0.7) / 2, dz),
				Vector3.new(1.2, h + 0.7, 1.14),
				stone,
				Enum.Material.Cobblestone,
				true
			)
		end
	end
	-- Edge rails leave the entire central approach and tower doorway open.
	for _, span in { { -31, -8.3 }, { 8.3, 31 } } do
		part(
			terrace,
			"Front terrace parapet",
			Vector3.new((span[1] + span[2]) / 2, 6.38, 23.5),
			Vector3.new(span[2] - span[1], 1.36, 0.8),
			stone,
			Enum.Material.Cobblestone,
			true
		)
	end
	-- Side/back coping is guarded; no railing runs through either doorway.
end

function Sanctuary.garden(parent)
	local garden = folder(parent, "Church forecourt garden")
	-- The final protected ground pass levels the forecourt under these surfaces.
	for _, side in { -1, 1 } do
		part(
			garden,
			"Garden lawn",
			Vector3.new(side * 20.1, 0.23, 37),
			Vector3.new(23.5, 0.18, 21.2),
			green,
			Enum.Material.Grass,
			true
		)
	end
	part(
		garden,
		"Processional path foundation",
		Vector3.new(0, 0.13, 60.6),
		Vector3.new(15, 0.4, 46.8),
		stone,
		Enum.Material.Cobblestone,
		true
	)
	-- Taller churchyard enclosure; existing market and chapel side routes stay open.
	for _, side in { -1, 1 } do
		local x = side * 9.0
		part(
			garden,
			"Gate masonry post",
			Vector3.new(x, 4.4, 47),
			Vector3.new(2.4, 8.8, 2.4),
			stone,
			Enum.Material.Cobblestone,
			true
		)
		part(
			garden,
			"Gate pier cap",
			Vector3.new(x, 8.95, 47),
			Vector3.new(2.9, 0.55, 2.9),
			pale,
			Enum.Material.Limestone,
			true
		)
		part(
			garden,
			"Gate pier footing",
			Vector3.new(x, 0.65, 47),
			Vector3.new(2.9, 1.3, 2.9),
			slate,
			Enum.Material.Slate,
			true
		)
		beam(
			garden,
			"Gate lantern bracket",
			Vector3.new(x, 6.9, 48.0),
			Vector3.new(x, 6.9, 49.15),
			0.2,
			0.2,
			iron,
			Enum.Material.Metal
		)
		part(
			garden,
			"Gate lantern hanger",
			Vector3.new(x, 6.66, 49.15),
			Vector3.new(0.15, 0.55, 0.15),
			iron,
			Enum.Material.Metal,
			false
		)
		light(garden, "Gate lantern", Vector3.new(x, 6.05, 49.15), 20, 1.6)
		-- Tall open oak leaves stay parallel to the path, outside the 14-stud aisle.
		for j = 0, 8 do
			local height = 6.2 + 0.65 * math.sin(j * math.pi / 8)
			part(
				garden,
				"Open oak gate slat",
				Vector3.new(side * 7.65, height / 2 + 0.15, 46 - j * 0.67),
				Vector3.new(0.28, height, 0.4),
				wood,
				Enum.Material.Wood,
				true
			)
		end
		for _, y in { 0.85, 3.0, 5.65 } do
			part(
				garden,
				"Gate cross rail",
				Vector3.new(side * 7.65, y, 43.32),
				Vector3.new(0.38, 0.32, 5.8),
				wood,
				Enum.Material.Wood,
				true
			)
		end
		part(
			garden,
			"Gate hinge upright",
			Vector3.new(side * 7.65, 3.3, 46.3),
			Vector3.new(0.5, 6.6, 0.52),
			iron,
			Enum.Material.Metal,
			true
		)
		-- 3.1-stud masonry base and 3-stud pickets, for a six-stud enclosure.
		part(
			garden,
			"Churchyard masonry wall",
			Vector3.new(side * 20.4, 1.55, 47),
			Vector3.new(20.4, 3.1, 1.35),
			stone,
			Enum.Material.Cobblestone,
			true
		)
		part(
			garden,
			"Garden wall coping",
			Vector3.new(side * 20.4, 3.24, 47),
			Vector3.new(20.5, 0.28, 1.65),
			pale,
			Enum.Material.Limestone,
			true
		)
		for i = 0, 16 do
			part(
				garden,
				"Oak garden picket",
				Vector3.new(side * (10.8 + i * 1.2), 4.8, 47),
				Vector3.new(0.23, 3.0, 0.32),
				wood,
				Enum.Material.Wood,
				true
			)
		end
		for _, y in { 3.85, 5.65 } do
			part(
				garden,
				"Garden fence rail",
				Vector3.new(side * 20.4, y, 47),
				Vector3.new(20.4, 0.24, 0.35),
				wood,
				Enum.Material.Wood,
				true
			)
		end
		part(
			garden,
			"End garden pier",
			Vector3.new(side * 31, 3.35, 47),
			Vector3.new(2.0, 6.7, 2.0),
			stone,
			Enum.Material.Cobblestone,
			true
		)
		part(
			garden,
			"End garden pier cap",
			Vector3.new(side * 31, 6.85, 47),
			Vector3.new(2.5, 0.35, 2.5),
			pale,
			Enum.Material.Limestone,
			true
		)
		for _, z in { 31, 40 } do
			local at = Vector3.new(side * 8.5, 0.15, z)
			part(
				garden,
				"Path lamp stone plinth",
				at + Vector3.new(0, 0.9, 0),
				Vector3.new(0.95, 1.8, 0.95),
				stone,
				Enum.Material.Cobblestone,
				true
			)
			part(
				garden,
				"Path lamp cap",
				at + Vector3.new(0, 1.88, 0),
				Vector3.new(1.24, 0.22, 1.24),
				pale,
				Enum.Material.Limestone,
				true
			)
			light(garden, "Grounded path lantern", at + Vector3.new(0, 2.48, 0), 15, 1.25)
		end
		-- Raised soil beds, distinct from the main stone processional path.
		part(
			garden,
			"Garden soil bed",
			Vector3.new(side * 18.6, 0.23, 34.8),
			Vector3.new(13, 0.46, 6.2),
			Color3.fromRGB(82, 75, 50),
			Enum.Material.Ground,
			true
		)
		for i = 0, 3 do
			shrub(garden, Vector3.new(side * (13.6 + i * 3.2), 0.48, 34.8), 0.88, i)
		end
		shrub(garden, Vector3.new(side * 11.8, 0.15, 49.8), 0.9, 3)
		Scenery.tree(garden, Vector3.new(side * 27, 0.32, 30.5), 0.85, 1)
		local bx = side * 21
		part(
			garden,
			"Garden bench seat",
			Vector3.new(bx, 1.48, 41),
			Vector3.new(6.2, 0.26, 1.5),
			wood,
			Enum.Material.WoodPlanks,
			true
		)
		part(
			garden,
			"Garden bench back",
			Vector3.new(bx, 2.25, 41.65),
			Vector3.new(6.2, 0.9, 0.23),
			wood,
			Enum.Material.WoodPlanks,
			true
		)
		for _, dx in { -2.4, 2.4 } do
			part(
				garden,
				"Garden bench leg",
				Vector3.new(bx + dx, 0.8, 41),
				Vector3.new(0.5, 1.4, 1.12),
				wood,
				Enum.Material.Wood,
				true
			)
		end
	end
end

-- The churchyard wraps the whole terrace and front garden. The front gate stays
-- open; the market and chapel are outside the enclosure. All railings are solid.
function Sanctuary.enclosure(parent)
	local boundary = folder(parent, "Complete churchyard enclosure")
	local function run(a, b, base)
		local length = (b - a).Magnitude
		local direction = (b - a).Unit
		local frame = CFrame.lookAt((a + b) / 2, b)
		local function pieceAt(name, offset, size, tint, material)
			return Scenery.part(boundary, name, size, frame * CFrame.new(offset), tint, material, true)
		end
		pieceAt(
			"Churchyard boundary masonry",
			Vector3.new(0, base + 1.55, 0),
			Vector3.new(1.35, 3.1, length),
			stone,
			Enum.Material.Cobblestone
		)
		pieceAt(
			"Churchyard boundary coping",
			Vector3.new(0, base + 3.24, 0),
			Vector3.new(1.65, 0.28, length),
			pale,
			Enum.Material.Limestone
		)
		for _, y in { 3.85, 5.65 } do
			pieceAt(
				"Churchyard boundary oak rail",
				Vector3.new(0, base + y, 0),
				Vector3.new(0.35, 0.24, length),
				wood,
				Enum.Material.Wood
			)
		end
		local count = math.max(1, math.ceil(length / 1.15))
		for i = 0, count do
			local at = a + direction * (length * i / count)
			part(
				boundary,
				"Churchyard boundary picket",
				at + Vector3.new(0, base + 4.8, 0),
				Vector3.new(0.28, 3, 0.28),
				wood,
				Enum.Material.Wood,
				true
			)
		end
		local spans = math.max(1, math.ceil(length / 12))
		for i = 1, spans - 1 do
			local at = a + direction * (length * i / spans)
			part(
				boundary,
				"Churchyard boundary pier",
				at + Vector3.new(0, base + 3.35, 0),
				Vector3.new(1.7, 6.7, 1.7),
				stone,
				Enum.Material.Cobblestone,
				true
			)
			part(
				boundary,
				"Churchyard boundary pier cap",
				at + Vector3.new(0, base + 6.85, 0),
				Vector3.new(2.05, 0.35, 2.05),
				pale,
				Enum.Material.Limestone,
				true
			)
		end
	end
	local function point(x, z)
		return Vector3.new(x, 0, z)
	end
	-- High perimeter on the level terrace, set just inside its edge; the front
	-- returns end at the garden-side walls. The central 14-stud stairs stay clear.
	for _, side in { -1, 1 } do
		run(point(side * 43.1, -63.1), point(side * 43.1, 23.1), 5.7)
		run(point(side * 43.1, 23.1), point(side * 31, 23.1), 5.7)
		-- The garden side is at ground level. Its end meets the solid raised
		-- terrace retaining wall; no gap from the lawn into the road.
		run(point(side * 31, 24), point(side * 31, 47), 0.15)
	end
	run(point(-43.1, -63.1), point(43.1, -63.1), 5.7)
	-- Existing tall gate and front fence are preserved, rather than duplicated.
end

return Sanctuary
