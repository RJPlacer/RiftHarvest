local Scenery = require(script.Parent.Scenery)
local Seraph = require(script.Parent.SeraphSculpture)
local Church = {}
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
local function glassWindow(group, center, sideFacing)
	local function flat(u, y)
		return center + (if sideFacing then Vector3.new(0, y, u) else Vector3.new(u, y, 0))
	end
	local function pane(w, h)
		return if sideFacing then Vector3.new(0.15, h, w) else Vector3.new(w, h, 0.15)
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
	pointedArch(group, flat(0, 3.15), 2.42, 3.95, 0.44, worn, if sideFacing then "Side" else "Front")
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

function Church.build(parent)
	local nave = Instance.new("Folder")
	nave.Name, nave.Parent = "Church of Origins", parent
	-- Excavate only the interior footprint. Terrain uses a 4-stud voxel grid.
	-- The castle court is already supported by its solid foundation beneath this floor.
	-- Leave the surrounding meadow, ditch and all other terrain unchanged.
	workspace.Terrain:FillBlock(CFrame.new(0, 2, -6), Vector3.new(32, 12, 44), Enum.Material.Air)
	block(
		nave,
		"Nave floor",
		Vector3.new(0, 0.17, -6.8),
		Vector3.new(29.5, 0.8, 45),
		stone,
		true,
		Enum.Material.Slate
	)
	-- All tiles lie on one solid floor, with narrow mortar joints and no collision seams.
	for row = 0, 14 do
		for col = -4, 4 do
			local isAisle = math.abs(col) <= 1
			local shade = if isAisle
				then worn:Lerp(stone, 0.14 + (row + col) % 3 * 0.06)
				else stone:Lerp(worn, 0.23 + (row + col) % 4 * 0.065)
			local tile = block(
				nave,
				if isAisle then "Processional marble flagstone" else "Nave slate flagstone",
				Vector3.new(col * 3.22, 0.61, -27.8 + row * 3),
				Vector3.new(3.16, 0.08, 2.94),
				shade,
				false,
				if isAisle then Enum.Material.Marble else Enum.Material.Slate
			)
			tile.CastShadow = false
		end
	end
	-- Short stone sill transitions from the lower courtyard to the new level floor.
	block(
		nave,
		"Church entrance sill",
		Vector3.new(0, 0.23, 16),
		Vector3.new(8.6, 0.46, 1.6),
		worn,
		true,
		Enum.Material.Slate
	)
	for _, side in { -1, 1 } do
		block(
			nave,
			"Church portal foundation",
			Vector3.new(side * 10.4, 8.65, 14.3),
			Vector3.new(10.1, 17.3, 3.1),
			stone,
			true
		)
		block(
			nave,
			"Church facade buttress",
			Vector3.new(side * 13.9, 14, 15.9),
			Vector3.new(3.3, 28, 3.7),
			slate,
			true
		)
		block(
			nave,
			"Tower belt",
			Vector3.new(side * 13.9, 27.3, 15.9),
			Vector3.new(3.7, 0.8, 4.1),
			worn,
			true,
			Enum.Material.Limestone
		)
		local tip = Vector3.new(side * 13.9, 35.5 + side * 0.8, 15.9)
		for _, direction in { Vector3.xAxis, Vector3.zAxis } do
			for _, slant in { -1, 1 } do
				line(
					nave,
					"Bell tower spire",
					Vector3.new(tip.X, 27.7, tip.Z) + direction * slant * 1.6,
					tip,
					0.82,
					0.88,
					slate
				)
			end
		end
		for _, z in { 8, -2, -13, -23 } do
			local x = 14.9 * side
			-- The Ancestral Gate is outside; the nave no longer needs a travel passage.
			block(nave, "Nave masonry wall", Vector3.new(x, 4.7, z), Vector3.new(2, 9.4, 10.2), stone, true)
			block(
				nave,
				"Clerestory stone",
				Vector3.new(x, 17.4, z),
				Vector3.new(2.05, 6.1, 10.25),
				slate,
				true
			)
			for _, edge in { -1, 1 } do
				block(
					nave,
					"Lancet jamb",
					Vector3.new(x, 12.55, z + edge * 3.73),
					Vector3.new(2.07, 6.4, 2.8),
					stone,
					true
				)
			end
			glassWindow(nave, Vector3.new(x - side * 1.08, 9.3, z), true)
			local columnX = side * 8.5
			cylinder(nave, "Nave column", Vector3.new(columnX, 6.75, z), 12.8, 0.69, worn, true)
			cylinder(nave, "Column base", Vector3.new(columnX, 0.63, z), 0.74, 1.02, stone, true)
			cylinder(nave, "Column capital", Vector3.new(columnX, 12.56, z), 0.58, 1.09, worn, true)
			-- Flutes are carved vertical grooves and do not widen the physical column.
			for i = 1, 4 do
				local a = i * math.pi / 2 + 0.38
				cylinder(
					nave,
					"Fluted column detail",
					Vector3.new(columnX + 0.58 * math.cos(a), 6.7, z + 0.58 * math.sin(a)),
					10.8,
					0.12,
					worn:Lerp(stone, 0.22),
					false
				)
			end
			if z ~= 8 then
				block(
					nave,
					"Exterior flying buttress foot",
					Vector3.new(side * 17.1, 4, z + 2),
					Vector3.new(2.25, 8, 2.1),
					slate,
					true
				)
				line(
					nave,
					"Flying church buttress",
					Vector3.new(side * 17.1, 7.8, z + 2),
					Vector3.new(side * 14.9, 15.1, z + 2),
					1.3,
					1.9,
					stone
				)
			end
		end
		for _, z in { 6, -14 } do
			block(
				nave,
				"Sloping slate roof",
				Vector3.new(side * 7.6, 23.76, z),
				Vector3.new(17.65, 1.35, 20.7),
				slate,
				true,
				Enum.Material.Slate,
				CFrame.Angles(0, 0, -side * 0.48)
			)
		end
		for j = 1, 2 do
			local z = if j == 1 then 3 else -9
			block(
				nave,
				"Oak pew",
				Vector3.new(side * 4.8, 1.45, z),
				Vector3.new(4.25, 0.28, 1.27),
				timber,
				true,
				Enum.Material.WoodPlanks
			)
			block(
				nave,
				"Pew back",
				Vector3.new(side * 4.8, 2.04, z + 0.57),
				Vector3.new(4.25, 0.99, 0.24),
				timber,
				true,
				Enum.Material.WoodPlanks
			)
		end
		warmLight(nave, Vector3.new(side * 4.6, 3.25, -4.8))
		warmLight(nave, Vector3.new(side * 9.8, 4.1, 11.6))
	end
	block(
		nave,
		"Church entrance entablature",
		Vector3.new(0, 20.35, 14.3),
		Vector3.new(12, 10.3, 3.1),
		stone,
		true
	)
	for _, band in { 0, 0.9 } do
		pointedArch(nave, Vector3.new(0, 6.2, 16 + band * 0.2), 4.99 + band, 8.6 + band, 0.59, worn)
	end
	glassWindow(nave, Vector3.new(0, 17.08, 15.91), false)
	for _, z in { 8, -2, -13, -23 } do
		pointedArch(nave, Vector3.new(0, 12.7, z), 8.5, 12.25, 0.63, worn)
	end
	for _, side in { -1, 1 } do
		block(
			nave,
			"Apse masonry",
			Vector3.new(side * 9.45, 10, -28.05),
			Vector3.new(10.62, 20, 2.8),
			stone,
			true
		)
	end
	block(nave, "Chancel window base", Vector3.new(0, 4.5, -28.05), Vector3.new(10, 9, 2.8), stone, true)
	block(nave, "Chancel end stone", Vector3.new(0, 15.8, -29.1), Vector3.new(10, 15, 0.8), slate, true)
	glassWindow(nave, Vector3.new(0, 12.4, -27.42), false)
	local glow = block(
		nave,
		"Chancel reflected light",
		Vector3.new(0, 11, -24.5),
		Vector3.new(0.3, 0.3, 0.3),
		glass[1],
		false,
		Enum.Material.SmoothPlastic
	)
	glow.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Parent = Color3.fromRGB(169, 207, 236), 2.4, 24, glow
	Seraph.build(nave, Vector3.new(0, 2.05, -18.3))
	return nave
end

return Church
