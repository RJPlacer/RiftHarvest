local Scenery = require(script.Parent.Scenery)
local Seraph = require(script.Parent.SeraphSculpture)
local Church = {}
local Sanctuary = require(script.Parent.OriginsSanctuary)
local slate = Color3.fromRGB(72, 80, 91)
local stone = Color3.fromRGB(103, 109, 111)
local worn = Color3.fromRGB(151, 151, 135)
local timber = Color3.fromRGB(67, 46, 32)

local function block(group, name, center, size, shade, solid, material, rotation, shape)
	return Scenery.part(
		group,
		name,
		size,
		CFrame.new(center) * (rotation or CFrame.identity),
		shade,
		material or Enum.Material.Cobblestone,
		solid,
		shape
	)
end

local function cylinder(group, name, p, height, radius, shade, solid)
	return block(
		group,
		name,
		p,
		Vector3.new(height, radius * 2, radius * 2),
		shade,
		solid,
		Enum.Material.Limestone,
		CFrame.Angles(0, 0, math.pi / 2),
		Enum.PartType.Cylinder
	)
end

local function line(group, name, a, b, width, depth, shade, material)
	local midpoint = (a + b) / 2
	return Scenery.part(
		group,
		name,
		Vector3.new(width, depth, (a - b).Magnitude + width * 0.23),
		CFrame.lookAt(midpoint, b),
		shade,
		material or Enum.Material.Limestone,
		false
	)
end

local function pointedArch(group, center, halfWidth, rise, thickness, shade, axis)
	local function point(x, y)
		return center + (if axis == "Side" then Vector3.new(0, y, x) else Vector3.new(x, y, 0))
	end
	for _, side in { -1, 1 } do
		local previous = point(side * halfWidth, 0)
		for i = 1, 5 do
			local t = i / 5
			local nextPoint = point(side * halfWidth * (1 - t ^ 1.58), rise * (1 - (1 - t) ^ 1.4))
			line(group, "Pointed Gothic rib", previous, nextPoint, thickness, thickness * 1.3, shade)
			previous = nextPoint
		end
	end
end

local glass = {
	Color3.fromRGB(100, 173, 190),
	Color3.fromRGB(100, 127, 185),
	Color3.fromRGB(221, 165, 93),
	Color3.fromRGB(143, 90, 150),
	Color3.fromRGB(110, 165, 130),
}
local function glassWindow(group, center, sideFacing, scale)
	local function flat(u, y)
		return center + (if sideFacing then Vector3.new(0, y, u) else Vector3.new(u, y, 0)) * scale
	end
	local function pane(w, h)
		return (if sideFacing then Vector3.new(0.15, h, w) else Vector3.new(w, h, 0.15)) * scale
	end
	for column = -2, 2 do
		local height = 4 - math.abs(column)
		for row = 1, height do
			local position = flat(column * 0.91, (row - 0.5) * 1.65)
			local tint = glass[(row * 2 + column * 3) % #glass + 1]
			local window =
				block(group, "Stained glass pane", position, pane(0.8, 1.51), tint, false, Enum.Material.Neon)
			window.Transparency = 0.14
		end
		block(
			group,
			"Stone window mullion",
			flat(column * 0.91 + 0.45, height * 0.825),
			pane(0.15, height * 1.65 + 0.14),
			stone,
			false,
			Enum.Material.Limestone
		)
	end
	block(group, "Gothic sill", flat(0, 0), pane(5.05, 0.32), worn, false, Enum.Material.Limestone)
	pointedArch(
		group,
		flat(0, 3.15),
		2.42 * scale,
		3.95 * scale,
		0.44 * scale,
		worn,
		if sideFacing then "Side" else "Front"
	)
end

local function warmLight(group, at)
	local sconce = block(
		group,
		"Nave candle holder",
		at,
		Vector3.new(0.85, 0.25, 0.85),
		timber,
		false,
		Enum.Material.Wood
	)
	local fire = block(
		group,
		"Nave candle",
		at + Vector3.new(0, 0.31, 0),
		Vector3.new(0.25, 0.52, 0.25),
		Color3.fromRGB(255, 184, 106),
		false,
		Enum.Material.Neon
	)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = fire.Color, 16, 1.7, sconce
end

-- Expanded Origins nave v17.1. The entrance remains at Z=16; extend north into the court.
function Church.build(parent, churchOffset)
	local nave = Instance.new("Folder")
	nave.Name, nave.Parent = "Church of Origins", parent
	local function p(name, x, y, z, w, h, d, shade, solid, material, rotation)
		return block(nave, name, Vector3.new(x, y, z), Vector3.new(w, h, d), shade, solid, material, rotation)
	end
	-- The existing court raises this entire model by 5.2 studs after construction.
	-- Excavate only the extended church footprint; the masonry foundation supports it.
	-- Excavate at the destination, never the former central road.
	workspace.Terrain:FillBlock(
		CFrame.new(Vector3.new(0, 2, -20) + (churchOffset or Vector3.zero)),
		Vector3.new(44, 12, 76),
		Enum.Material.Air
	)
	p("Nave floor", 0, 0.17, -20.5, 44, 0.8, 74, stone, true, Enum.Material.Slate)
	for row = 0, 23 do
		for col = -6, 6 do
			local aisle = math.abs(col) <= 1
			local shade = if aisle
				then worn:Lerp(stone, 0.16 + (row + col) % 3 * 0.08)
				else stone:Lerp(worn, 0.14 + (row + col) % 4 * 0.07)
			local tile = p(
				if aisle then "Processional marble flagstone" else "Nave slate flagstone",
				col * 3.3,
				0.61,
				14.4 - row * 3.08,
				3.24,
				0.08,
				3.02,
				shade,
				false,
				if aisle then Enum.Material.Marble else Enum.Material.Slate
			)
			tile.CastShadow = false
		end
	end
	p("Church entrance sill", 0, 0.44, 16, 10.6, 0.26, 1.2, worn, true, Enum.Material.Slate)
	-- Six deep window bays, high stone walls and a real central aisle.
	for _, side in { -1, 1 } do
		local x = side * 21.2
		p("Church portal foundation", side * 13.75, 8.25, 15, 16.5, 15.4, 2.4, stone, true)
		p("Church facade buttress", side * 20.2, 15.5, 15.8, 3.3, 30, 3.7, slate, true)
		p("Tower belt", side * 20.2, 30.2, 15.8, 3.8, 0.8, 4.2, worn, true, Enum.Material.Limestone)
		local tip = Vector3.new(side * 20.2, 40.5 + side * 0.8, 15.8)
		for _, axis in { Vector3.xAxis, Vector3.zAxis } do
			for _, slant in { -1, 1 } do
				line(
					nave,
					"Bell tower spire",
					Vector3.new(tip.X, 30.6, tip.Z) + axis * slant * 1.6,
					tip,
					0.85,
					0.88,
					slate
				)
			end
		end
		for _, z in { 8, -4, -16, -28, -40, -52 } do
			if side == -1 and z == 8 then
				for _, edge in { -1, 1 } do
					p("Bell stair doorway jamb", x, 4.3, z + edge * 4.65, 1.9, 7.5, 2.75, stone, true)
				end
				p("Bell stair doorway lintel", x, 7.7, z, 1.9, 0.7, 6.6, stone, true)
			else
				p("Nave masonry wall", x, 4.3, z, 1.9, 7.5, 12.05, stone, true)
			end
			p("Clerestory stone", x, 22.4, z, 1.9, 7.5, 12.05, slate, true)
			for _, edge in { -1, 1 } do
				p("Tall lancet jamb", x, 13.4, z + edge * 4.68, 1.95, 11, 2.7, stone, true)
			end
			glassWindow(nave, Vector3.new(x - side * 1.03, 8, z), true, 1.42)
			local columnX = side * 17.7
			cylinder(nave, "Nave column", Vector3.new(columnX, 10.3, z), 19.3, 0.83, worn, true)
			cylinder(nave, "Column base", Vector3.new(columnX, 1.04, z), 0.94, 1.2, stone, true)
			cylinder(nave, "Column capital", Vector3.new(columnX, 19.8, z), 0.7, 1.27, worn, true)
			for i = 1, 4 do
				local angle = i * math.pi / 2 + 0.38
				cylinder(
					nave,
					"Fluted column detail",
					Vector3.new(columnX + 0.69 * math.cos(angle), 10.4, z + 0.69 * math.sin(angle)),
					17.7,
					0.14,
					worn:Lerp(stone, 0.2),
					false
				)
			end
			if not (side == -1 and (z == 8 or z == -4)) then
				p("Exterior flying buttress foot", side * 24, 4.6, z + 2, 2.3, 8.1, 2.5, slate, true)
				line(
					nave,
					"Flying church buttress",
					Vector3.new(side * 24, 8.6, z + 2),
					Vector3.new(x, 20.2, z + 2),
					1.4,
					2,
					stone
				)
			end
			-- Decorative continuous longitudinal stone course.
			if not (side == -1 and z == 8) then
				p(
					"Interior dado course",
					x - side * 1.07,
					6.9,
					z,
					0.24,
					0.48,
					12,
					worn,
					false,
					Enum.Material.Limestone
				)
			end
		end
		-- Two continuous roof slopes; no open seams across the nave.
		p(
			"Sloping slate roof",
			side * 11.2,
			32.5,
			-20.5,
			26.7,
			1.0,
			76,
			slate,
			true,
			Enum.Material.Slate,
			CFrame.Angles(0, 0, -side * math.atan(13 / 22.4))
		)
		-- Six rows of substantial pews facing the sanctuary (negative Z).
		for row = 1, 6 do
			local z = 9 - (row - 1) * 5
			local cx = side * 9.7
			local pewShade = timber:Lerp(stone, 0.04 * (row % 3))
			p("Oak pew seat", cx, 1.72, z, 10.4, 0.32, 2.0, pewShade, true, Enum.Material.WoodPlanks)
			p("Oak pew back", cx, 2.42, z + 0.86, 10.4, 1.35, 0.33, pewShade, true, Enum.Material.WoodPlanks)
			for _, offset in { -4.75, 0, 4.75 } do
				p("Pew pedestal", cx + offset, 1.12, z, 0.36, 1.1, 1.8, timber, true, Enum.Material.Wood)
			end
			for _, offset in { -5.15, 5.15 } do
				p(
					"Carved pew end",
					cx + offset,
					1.93,
					z + 0.12,
					0.28,
					2.65,
					2.35,
					timber,
					true,
					Enum.Material.Wood
				)
				p(
					"Pew end molding",
					cx + offset,
					3.3,
					z + 0.12,
					0.42,
					0.18,
					2.42,
					worn:Lerp(timber, 0.65),
					false,
					Enum.Material.Wood
				)
			end
		end
	end
	p("Church entrance entablature", 0, 21, 15, 11.3, 10, 2.4, stone, true)
	for _, band in { 0, 0.8 } do
		pointedArch(nave, Vector3.new(0, 7.2, 16.28 + band * 0.2), 5.5 + band, 8.6 + band, 0.65, worn)
	end
	glassWindow(nave, Vector3.new(0, 17.6, 16.25), false, 1)
	-- Transverse pointed ribs remain well above the walking space.
	for _, z in { 8, -4, -16, -28, -40, -52 } do
		pointedArch(nave, Vector3.new(0, 19.8, z), 17.7, 16.0, 0.72, worn)
	end
	p("Roof ridge beam", 0, 39, -20.5, 0.95, 1, 76, slate, true, Enum.Material.Slate)
	-- Close the triangular gables with overlapping courses beneath the roof planes.
	for _, z in { 15, -56.6 } do
		for i = 0, 9 do
			local h = 1.3
			local y = 26 + (i + 0.5) * h
			local width = math.max(1, 44.8 * (1 - i / 10))
			p(
				"Gable masonry course",
				0,
				y,
				z,
				width,
				h + 0.035,
				1.65,
				stone:Lerp(slate, (i % 3) * 0.08),
				true
			)
		end
	end
	for _, side in { -1, 1 } do
		p("Apse masonry", side * 13.5, 13.3, -56.6, 17, 25.5, 1.8, stone, true)
	end
	p("Chancel window base", 0, 4.3, -56.6, 10.2, 7.5, 1.8, stone, true)
	p("Chancel end stone", 0, 23, -56.6, 10.2, 6.0, 1.8, slate, true)
	glassWindow(nave, Vector3.new(0, 8, -55.62), false, 1.85)
	-- The sanctuary occupies the last 31 studs. A solid dais carries the existing altar.
	p("Raised sanctuary floor", 0, 1.77, -42, 41.8, 2.4, 31, stone, true, Enum.Material.Slate)
	for i = 1, 6 do
		local rise = 2.4 * i / 6
		local z = -26.5 + (6 - i + 0.5) * 1.02
		p(
			"Sanctuary stair",
			0,
			0.57 + rise / 2,
			z,
			41.6,
			rise,
			1.05,
			worn:Lerp(stone, 0.24),
			true,
			Enum.Material.Slate
		)
		p(
			"Sanctuary stair nosing",
			0,
			0.59 + rise,
			z + 0.42,
			41.4,
			0.035,
			0.15,
			worn,
			false,
			Enum.Material.Limestone
		)
	end
	-- Side niches are decorative, leaving the altar approach unobstructed.
	for _, side in { -1, 1 } do
		local x = side * 13.6
		p("Side shrine plinth", x, 3.42, -51.8, 6.8, 0.9, 4.4, stone, true, Enum.Material.Limestone)
		p("Side shrine table", x, 4.58, -52, 6.1, 0.52, 2.75, worn, true, Enum.Material.Marble)
		for _, edge in { -1, 1 } do
			p(
				"Side shrine support",
				x + edge * 2.4,
				4.08,
				-52,
				0.6,
				0.95,
				1.1,
				stone,
				true,
				Enum.Material.Limestone
			)
		end
		pointedArch(nave, Vector3.new(x, 8, -54.9), 3.25, 5.8, 0.52, worn)
		warmLight(nave, Vector3.new(x, 4.92, -52))
	end
	local glow =
		p("Chancel reflected light", 0, 13, -49, 0.3, 0.3, 0.3, glass[1], false, Enum.Material.SmoothPlastic)
	glow.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Parent = Color3.fromRGB(169, 207, 236), 2.4, 28, glow
	Seraph.build(nave, Vector3.new(0, 4.45, -51))
	Sanctuary.interior(nave)
	return nave
end

return Church
