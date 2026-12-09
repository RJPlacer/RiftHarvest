-- Fallen Kingdom: scenery only. Existing gameplay targets remain in their original locations.
local Scenery = require(script.Parent.Scenery)
local Kingdom = {}
local stone = Color3.fromRGB(105, 107, 100)
local dark = Color3.fromRGB(70, 76, 76)
local trim = Color3.fromRGB(148, 143, 126)
local oak = Color3.fromRGB(91, 63, 43)
local iron = Color3.fromRGB(45, 48, 50)
local cloth = Color3.fromRGB(107, 57, 50)
local gold = Color3.fromRGB(171, 142, 86)
local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function part(parent, name, frame, size, color, material, solid)
	return Scenery.part(parent, name, size, frame, color, material, solid)
end
local function block(parent, name, x, y, z, w, h, d, color, material, solid)
	return part(parent, name, CFrame.new(x, y, z), Vector3.new(w, h, d), color, material, solid)
end
local function beam(parent, name, a, b, w, h, color, material)
	local direction = (b - a).Unit
	return part(
		parent,
		name,
		CFrame.lookAt((a + b) / 2, b, if math.abs(direction.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis),
		Vector3.new(w, h, (b - a).Magnitude + 0.03),
		color,
		material,
		false
	)
end
local function lantern(parent, at, lightRange, brightness)
	local p = part(
		parent,
		"Amber lantern",
		CFrame.new(at),
		Vector3.new(0.55, 0.75, 0.55),
		Color3.fromRGB(255, 189, 112),
		Enum.Material.Neon,
		false
	)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = p.Color, lightRange or 19, brightness or 1.25, p
	for _, dy in { -0.44, 0.44 } do
		part(
			parent,
			"Lantern iron cap",
			CFrame.new(at + Vector3.new(0, dy, 0)),
			Vector3.new(0.78, 0.15, 0.78),
			iron,
			Enum.Material.Metal,
			false
		)
	end
	for _, x in { -0.31, 0.31 } do
		for _, z in { -0.31, 0.31 } do
			part(
				parent,
				"Lantern cage",
				CFrame.new(at + Vector3.new(x, 0, z)),
				Vector3.new(0.07, 0.85, 0.07),
				iron,
				Enum.Material.Metal,
				false
			)
		end
	end
end
-- Read/write only above grade in remote ridges. Never clear existing terrain.
-- The first patch touches the rear face of Blackridge but never its tunnel.
local function ridge(x1, x2, z1, z2, peaks, plateau)
	local terrain = workspace.Terrain
	local region = Region3.new(Vector3.new(x1, 0, z1), Vector3.new(x2, 128, z2))
	local materials, occupancy = terrain:ReadVoxels(region, 4)
	for ix = 1, (x2 - x1) / 4 do
		local x = x1 + (ix - 0.5) * 4
		for iz = 1, (z2 - z1) / 4 do
			local z = z1 + (iz - 0.5) * 4
			local height = 0
			for _, p in peaks do
				local d = math.sqrt(((x - p[1]) / p[3]) ^ 2 + ((z - p[2]) / p[4]) ^ 2)
				local fall = math.max(0, 1 - d)
				height = math.max(height, p[5] * fall ^ 0.68)
			end
			local edge = math.clamp(math.min(x - x1, x2 - x, z - z1, z2 - z) / 12, 0, 1)
			-- Blackridge boundary joins its existing rock at Z=-164; no tunnel is overwritten.
			if z2 == -164 then
				edge = math.clamp(math.min(x - x1, x2 - x, z - z1) / 12, 0, 1)
			end
			height = math.max(
				0,
				(height + math.noise(x * 0.055, z * 0.055, 8.7) * math.min(height * 0.22, 12)) * edge
			)
			if plateau then
				local d = math.max(math.abs(x + 100) / 49, math.abs(z + 286) / 37)
				if d < 1 then
					height = math.max(height, 44 * math.clamp((1 - d) * 5, 0, 1))
				end
				if d < 0.78 then
					height = 44
				end
			end
			for iy = 1, 32 do
				local y = (iy - 0.5) * 4
				local fill = math.clamp((height - y) / 4 + 0.5, 0, 1)
				if fill > occupancy[ix][iy][iz] then
					occupancy[ix][iy][iz] = fill
					materials[ix][iy][iz] = if y > height - 5 and height < 35
						then Enum.Material.Grass
						else Enum.Material.Rock
				end
			end
		end
	end
	terrain:WriteVoxels(region, 4, materials, occupancy)
end
-- Outer defenses: accessible ramparts and hollow bastions.

local halfTower = 13
local function masonry(parent, name, x, y, z, w, h, d, tint)
	return block(parent, name, x, y, z, w, h, d, tint, Enum.Material.Cobblestone, true)
end
-- A continuous solid deck, with parapets at the edges rather than across the walk.
local function rampart(parent, a, b, seed)
	local len = (b - a).Magnitude
	assert(len > 0, "Rampart segment must have positive length")
	local frame = CFrame.lookAt((a + b) / 2, b)
	local function p(name, x, y, z, w, h, d, tint, mat, solid)
		return part(parent, name, frame * CFrame.new(x, y, z), Vector3.new(w, h, d), tint, mat, solid)
	end
	p("Battered wall foundation", 0, 1, 0, 16, 6, len, dark, Enum.Material.Cobblestone, true)
	p("Receding masonry base", 0, 4.5, 0, 14, 5, len, stone, Enum.Material.Cobblestone, true)
	p("Thick curtain wall", 0, 14.5, 0, 12, 19, len, stone, Enum.Material.Cobblestone, true)
	p("Continuous rampart deck", 0, 23.5, 0, 12, 1, len, trim, Enum.Material.Cobblestone, true)
	-- Split the parapet precisely at each stair landing; all other sections are protected.
	local count = math.ceil(len / 3)
	local step = len / count
	for i = 0, count - 1 do
		local localZ = -len / 2 + (i + 0.5) * step
		for _, side in { -1, 1 } do
			local edge = frame:PointToWorldSpace(Vector3.new(side * 5.35, 0, localZ))
			local onSide = math.abs(a.X - b.X) < 0.01 and math.abs(a.X) == 176
			local inner = onSide and math.abs(edge.X) < 176
			local function parapet(lo, hi)
				local span = hi - lo
				if span < 0.01 then
					return
				end
				local mid = (lo + hi) / 2
				p(
					"Rampart edge parapet",
					side * 5.35,
					25.35,
					mid,
					1.3,
					2.7,
					span,
					stone,
					Enum.Material.Cobblestone,
					true
				)
				if span >= 1.5 and (i + seed) % 2 == 0 and (i + seed) % 13 ~= 0 then
					p(
						"Weathered merlon",
						side * 5.35,
						27.35,
						mid,
						1.45,
						1.3,
						math.min(2.5, span),
						trim,
						Enum.Material.Cobblestone,
						true
					)
				end
			end
			local lo, hi = localZ - step / 2, localZ + step / 2
			if inner then
				local intervals = { { lo, hi } }
				for _, landingZ in { -32, 206 } do
					local c = frame:PointToObjectSpace(Vector3.new(a.X, 0, landingZ)).Z
					local remaining = {}
					for _, span in intervals do
						if span[1] < c - 3 then
							table.insert(remaining, { span[1], math.min(span[2], c - 3) })
						end
						if span[2] > c + 3 then
							table.insert(remaining, { math.max(span[1], c + 3), span[2] })
						end
					end
					intervals = remaining
				end
				for _, span in intervals do
					parapet(span[1], span[2])
				end
			else
				parapet(lo, hi)
			end
		end
	end
	-- Projecting corbels and a narrow exterior stone course suggest the old machicolations.
	local bays = math.max(1, math.floor(len / 6))
	for i = 0, bays - 1 do
		local z = -len / 2 + (i + 0.5) * len / bays
		p("Rampart corbel", -6.4, 21.1, z, 2.0, 2.6, 1.5, dark, Enum.Material.Cobblestone, false)
		p("Rampart corbel", 6.4, 21.1, z, 2.0, 2.6, 1.5, dark, Enum.Material.Cobblestone, false)
		if i % 3 == 0 then
			p(
				"Weathered wall facing",
				-6.04,
				9 + (i % 4) * 2,
				z,
				0.15,
				2.1,
				3.8,
				trim,
				Enum.Material.Cobblestone,
				false
			)
			p(
				"Weathered wall facing",
				6.04,
				9 + (i % 4) * 2,
				z,
				0.15,
				2.1,
				3.8,
				trim,
				Enum.Material.Cobblestone,
				false
			)
		end
	end
end
-- Square projecting bastions. The roof is a continuous lookout at the same level as the curtain walls.
-- The lower shell contains stair flights and guard levels.
-- [Origins17.8.2] Three alternating stair flights inside the existing 26-stud bastion.
-- Local +Z faces the existing ground entrance. Roof remains at Y=24.
-- [Origins17.8.2] [Origins17.8.3-hotfix] Three alternating stair flights inside the existing 26-stud bastion.
-- Local +Z faces the existing ground entrance. Roof remains at Y=24.
-- [Origins17.8.3.1] Revised bastion geometry, wide landings and verified ground.
-- Local +Z faces the existing ground entrance. Roof remains at Y=24.
-- [Origins17.8.3.1] Revised bastion geometry, wide landings and verified ground.
-- [Origins17.8.3.3] Stairwell faces the outer side; the linked roof routes stay clear.
-- Local +X points outward and local -X faces the original ground entrance.
local function towerInterior(parent, at, entranceSide)
	local room = folder(parent, "Bastion stairs and guardrooms")
	room:SetAttribute("FortressRevision", "17.8.3.1")
	room:SetAttribute("FortressRoofRevision", "17.8.3.3")
	local yaw = ({ -math.pi / 2, math.pi, math.pi / 2, 0 })[entranceSide]
	local frame = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	local function p(name, x, y, z, w, h, d, tint, mat, solid)
		return part(room, name, frame * CFrame.new(x, y, z), Vector3.new(w, h, d), tint, mat, solid)
	end
	local function floor(name, x1, x2, z1, z2, y)
		p(
			name,
			(x1 + x2) / 2,
			y - 0.5,
			(z1 + z2) / 2,
			x2 - x1,
			1,
			z2 - z1,
			trim,
			Enum.Material.Cobblestone,
			true
		)
	end
	local function guard(name, x1, z1, x2, z2, y)
		local a = frame:PointToWorldSpace(Vector3.new(x1, y + 1.25, z1))
		local b = frame:PointToWorldSpace(Vector3.new(x2, y + 1.25, z2))
		part(
			room,
			name,
			CFrame.lookAt((a + b) / 2, b),
			Vector3.new(0.28, 2.5, (b - a).Magnitude),
			stone,
			Enum.Material.Cobblestone,
			true
		)
	end
	-- Ground flagstones cover the entire foundation, including the door threshold.
	-- [Origins17.8.3.6] A deep solid slab keeps the existing Y=0.5 threshold.
	p("Bastion ground flagstones", 0, -1.75, 0, 26, 4.5, 26, trim, Enum.Material.Cobblestone, true)
	-- Remove only native grass decoration and above-grade terrain inside this tower.
	local terrain = workspace.Terrain
	local groundRegion = Region3.new(at + Vector3.new(-15, -8, -15), at + Vector3.new(15, 4, 15))
		:ExpandToGrid(4)
	terrain:ReplaceMaterial(groundRegion, 4, Enum.Material.Grass, Enum.Material.Ground)
	local clearance = Region3.new(at + Vector3.new(-13, -4, -13), at + Vector3.new(13, 36, 13))
		:ExpandToGrid(4)
	local materials, occupancy = terrain:ReadVoxels(clearance, 4)
	local origin = clearance.CFrame.Position - clearance.Size / 2
	for i, column in ipairs(materials) do
		local x = origin.X + (i - 0.5) * 4
		for j, row in ipairs(column) do
			for k, _ in ipairs(row) do
				local z = origin.Z + (k - 0.5) * 4
				if j > 1 then
					materials[i][j][k] = Enum.Material.Air
					occupancy[i][j][k] = 0
				elseif math.abs(x - at.X) <= 13 and math.abs(z - at.Z) <= 13 then
					-- Lower the occupied layer underneath the slab. Keep deep terrain
					-- and the columns centered outside the tower unchanged.
					if occupancy[i][j][k] > 0 then
						occupancy[i][j][k] = math.min(occupancy[i][j][k], 0.15)
					end
				end
			end
		end
	end
	terrain:WriteVoxels(clearance, 4, materials, occupancy)
	-- Deck in four rectangles: a genuine stairwell opening, not a noncollidable roof.
	-- The main roof and all four edge connections retain their original 26x26 footprint.
	floor("Bastion lookout deck", -13, 2.9, -13, 13, 24)
	floor("Bastion lookout deck", 9.5, 13, -13, 13, 24)
	floor("Bastion lookout deck", 2.9, 9.5, -13, -5.6, 24)
	floor("Bastion lookout deck", 2.9, 9.5, 5.6, 13, 24)
	guard("Roof stairwell edge", 2.9, -5.6, 2.9, 5.6, 24)
	guard("Roof stairwell edge", 9.5, -5.6, 9.5, 5.6, 24)
	guard("Roof stairwell edge", 2.9, 5.6, 9.5, 5.6, 24)
	-- No guard across the north/rear stair arrival at local Z=-5.6.
	-- First flight ends at the rear Y=8 landing; second ends at front Y=16.
	-- Each flight is 16 treads, 0.5 rise and 0.7 run, with 5.2 clear width before rails.
	for flight = 1, 3 do
		local x = ({ 0, -6.2, 6.2 })[flight]
		local base = (flight - 1) * 8
		local direction = if flight == 2 then 1 else -1
		local start = -direction * 5.6
		for i = 1, 16 do
			local top = base + i * 0.5
			local z = start + direction * (i - 0.5) * 0.7
			p(
				"Internal stone stair tread",
				x,
				top - 0.25,
				z,
				5.2,
				0.5,
				0.72,
				stone,
				Enum.Material.Cobblestone,
				true
			)
		end
		for _, side in { -1, 1 } do
			local railX = x + side * 2.42
			local first = if flight == 1 then 4 else 1
			local postSteps = if flight == 1 then { 4, 8, 12, 16 } else { 1, 5, 9, 13, 16 }
			local a = frame:PointToWorldSpace(
				Vector3.new(railX, base + first * 0.5 + 1.4, start + direction * (first - 0.5) * 0.7)
			)
			local b = frame:PointToWorldSpace(
				Vector3.new(railX, base + 16 * 0.5 + 1.4, start + direction * 15.5 * 0.7)
			)
			part(
				room,
				"Stair handrail",
				CFrame.lookAt((a + b) / 2, b),
				Vector3.new(0.28, 0.4, (b - a).Magnitude),
				oak,
				Enum.Material.Wood,
				true
			)
			for _, n in ipairs(postSteps) do
				p(
					"Stair railing post",
					railX,
					base + n * 0.5 + 0.75,
					start + direction * (n - 0.5) * 0.7,
					0.28,
					1.5,
					0.28,
					oak,
					Enum.Material.Wood,
					true
				)
			end
		end
	end
	-- First flight is in the middle; the second flight is on the entrance side.
	-- Its underside is at least seven studs above ground, leaving the doorway approach clear.
	-- Rear landing connects both flights and the outer guardroom.
	floor("Lower guard landing", -10.4, 10.4, -10.4, -5.6, 8)
	floor("Lower guardroom floor", 3.2, 10.4, -5.6, 5.6, 8)
	guard("Lower guardroom parapet", 3.2, -5.6, 3.2, 5.6, 8)
	guard("Lower guardroom parapet", 3.2, 5.6, 10.4, 5.6, 8)
	guard("Lower landing edge", -10.4, -5.6, -8.8, -5.6, 8)
	guard("Lower landing edge", -3.6, -5.6, -2.6, -5.6, 8)
	guard("Lower landing edge", 2.6, -5.6, 3.2, -5.6, 8)
	-- The upper guardroom is over the central first flight. The front landing
	-- connects the left second flight, the middle guardroom and the right final flight.
	floor("Upper guard landing", -10.4, 10.4, 5.6, 10.4, 16)
	floor("Upper guardroom floor", -3.2, 3.2, -5.6, 5.6, 16)
	guard("Upper guardroom parapet", -3.2, -5.6, -3.2, 5.6, 16)
	guard("Upper guardroom parapet", 3.2, -5.6, 3.2, 5.6, 16)
	guard("Upper guardroom parapet", -3.2, -5.6, 3.2, -5.6, 16)
	guard("Upper landing edge", -10.4, 5.6, -8.8, 5.6, 16)
	guard("Upper landing edge", -3.6, 5.6, -3.2, 5.6, 16)
	guard("Upper landing edge", 3.2, 5.6, 3.6, 5.6, 16)
	guard("Upper landing edge", 8.8, 5.6, 10.4, 5.6, 16)
	local function towerLamp(x, y, z)
		local fixture = folder(room, "Bastion wall lantern")
		lantern(fixture, frame:PointToWorldSpace(Vector3.new(x, y, z)), 8, 0.55)
		local light = fixture:FindFirstChildWhichIsA("PointLight", true)
		if light then
			light.Shadows = true
		end
	end
	-- Furniture is against the sides, away from stairs, landings and doors.
	for _, level in { { 8, 9.35 }, { 16, -2.25 } } do
		local y, x = level[1], level[2]
		p("Abandoned guard bench", x, y + 0.7, 1.8, 1.35, 1.4, 3.1, oak, Enum.Material.WoodPlanks, false)
		p("Weathered supply crate", x, y + 0.9, -2.5, 1.5, 1.8, 1.6, oak, Enum.Material.WoodPlanks, false)
		for _, dz in { -3.1, -1.9 } do
			p("Crate iron strap", x, y + 1.02, dz, 1.56, 1.85, 0.12, iron, Enum.Material.Metal, false)
		end
		if y == 16 then
			towerLamp(0, y + 3.5, 9.9)
		else
			towerLamp(x, y + 3.5, 3.7)
		end
	end
	-- One ground lamp beside the doorway, not beneath any flight.
	towerLamp(9.6, 3.5, 9.4)
end

local function walkTower(parent, at, links, entranceSide, entranceOffset, seed)
	local t = folder(parent, "Hollow bastion and accessible lookout")
	local x, z = at.X, at.Z
	local function p(name, dx, y, dz, w, h, d, tint)
		return masonry(t, name, x + dx, y, z + dz, w, h, d, tint)
	end
	p("Bastion foundation", 0, -0.9, 0, 26, 2.3, 26, dark)
	towerInterior(t, at, entranceSide)
	-- Sides ordered N, E, S, W. Local along coordinate is X for N/S and Z for E/W.
	for index = 1, 4 do
		local alongX = index == 1 or index == 3
		local side = if index == 1 or index == 4 then -1 else 1
		local function face(name, along, y, length, h, tint, thickness, edge)
			if alongX then
				p(name, along, y, side * edge, length, h, thickness, tint)
			else
				p(name, side * edge, y, along, thickness, h, length, tint)
			end
		end
		if index == entranceSide then
			local lo, hi = entranceOffset - 2.8, entranceOffset + 2.8
			local left, right = lo + halfTower, halfTower - hi
			face("Bastion entrance side", (-halfTower + lo) / 2, 11.4, left, 22.8, stone, 2.6, 11.7)
			face("Bastion entrance side", (hi + halfTower) / 2, 11.4, right, 22.8, stone, 2.6, 11.7)
			face("Bastion door lintel and wall", entranceOffset, 15.4, 5.6, 14.8, stone, 2.6, 11.7)
		else
			-- Narrow arrow slits at both internal guard levels.
			for _, band in { { 0, 9.2 }, { 11.8, 17.2 }, { 19.8, 22.8 } } do
				face(
					"Hollow bastion stone shell",
					0,
					(band[1] + band[2]) / 2,
					26,
					band[2] - band[1],
					stone,
					2.6,
					11.7
				)
			end
			for _, y in { 10.5, 18.5 } do
				for _, edge in { -1, 1 } do
					face("Arrow slit masonry jamb", edge * 6.7, y, 12.6, 2.6, stone, 2.6, 11.7)
				end
			end
		end
		-- A wall connection has a full 12-stud opening in the lookout parapet.
		for i = -5, 5 do
			local along = i * 2.35
			if not links[index] or math.abs(along) > 6.8 then
				face("Lookout parapet", along, 25.35, 2.37, 2.7, stone, 1.3, 12.35)
				if (i + index + seed) % 2 == 0 then
					face("Bastion crown merlon", along, 28.0, 1.9, 2.6, trim, 1.65, 12.2)
				end
			end
		end
	end

	-- Verify the four-stud-wide central roof lane to every linked side. The stairwell
	-- stays outside these lanes. Query only this tower's generated collidable parts.
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { t }
	local directions =
		{ Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0) }
	local clear = true
	for index, direction in ipairs(directions) do
		if links[index] then
			local center = at + direction * 6.5 + Vector3.new(0, 27.1, 0)
			local cf = CFrame.lookAt(center, center + direction)
			for _, hit in workspace:GetPartBoundsInBox(cf, Vector3.new(4, 6, 13), params) do
				if hit.CanCollide then
					clear = false
					warn("[Origins17.8.3.3] Roof lane obstruction", at, index, hit.Name)
				end
			end
		end
	end
	t:SetAttribute("RoofLaneClear", clear)
end

-- [Origins17.8.4] Low exterior gatehouses: preserve the original Y=24 bridge and towers.
local function buildBentGate(g, frame)
	local annex = folder(g, "Bent entrance and guardroom")
	annex:SetAttribute("GatehouseRevision", "17.8.4")
	local function p(name, x, y, z, w, h, d, tint, material, solid, roll)
		return part(
			annex,
			name,
			frame * CFrame.new(x, y, z) * CFrame.Angles(0, 0, roll or 0),
			Vector3.new(w, h, d),
			tint,
			material,
			solid
		)
	end
	local function masonryLocal(name, x, y, z, w, h, d, tint)
		return p(name, x, y, z, w, h, d, tint, Enum.Material.Cobblestone, true)
	end
	-- Clear grid-aligned terrain only beneath the new pavements. No generic voxel iteration.
	-- The connector sits between tower footprints; the annex begins 3 studs beyond them.
	local function pavement(name, x1, x2, z1, z2, coverGrid)
		local a = frame:PointToWorldSpace(Vector3.new(x1, 0, z1))
		local b = frame:PointToWorldSpace(Vector3.new(x2, 0, z2))
		local lo = Vector3.new(math.min(a.X, b.X), -4, math.min(a.Z, b.Z))
		local hi = Vector3.new(math.max(a.X, b.X), 16, math.max(a.Z, b.Z))
		-- Cardinal rotations can introduce tiny floating point errors at voxel boundaries.
		lo = Vector3.new(math.round(lo.X * 10) / 10, lo.Y, math.round(lo.Z * 10) / 10)
		hi = Vector3.new(math.round(hi.X * 10) / 10, hi.Y, math.round(hi.Z * 10) / 10)
		local terrain = workspace.Terrain
		local region = Region3.new(lo, hi):ExpandToGrid(4)
		local ground = Region3.new(Vector3.new(lo.X, -8, lo.Z), Vector3.new(hi.X, 0, hi.Z)):ExpandToGrid(4)
		terrain:ReplaceMaterial(ground, 4, Enum.Material.Grass, Enum.Material.Ground)
		terrain:FillBlock(region.CFrame, region.Size, Enum.Material.Air)
		if coverGrid then
			local center = region.CFrame.Position
			block(
				annex,
				name,
				center.X,
				-1.75,
				center.Z,
				region.Size.X,
				4.5,
				region.Size.Z,
				trim,
				Enum.Material.Cobblestone,
				true
			)
		else
			masonryLocal(name, (x1 + x2) / 2, -1.75, (z1 + z2) / 2, x2 - x1, 4.5, z2 - z1, trim)
		end
	end
	pavement("Gate passage stone foundation", -8.8, 8.8, -12, 16, false)
	pavement("Gatehouse paved forecourt", -20, 20, 16, 44, true)
	-- The outer portal is offset west in local coordinates. From the original road,
	-- follow the forecourt to X=-10, then turn right at Z=21 into the original arch.
	local function xWall(name, x1, x2, z)
		masonryLocal(name, (x1 + x2) / 2, 6.5, z, x2 - x1, 12, 1.5, stone)
	end
	local function zWall(name, x, z1, z2)
		masonryLocal(name, x, 6.5, (z1 + z2) / 2, 1.5, 12, z2 - z1, stone)
	end
	zWall("Gatehouse exterior side wall", -19.25, 16, 36)
	zWall("Gatehouse exterior side wall", 19.25, 16, 36)
	xWall("Offset entry masonry", -20, -14.5, 35.25)
	xWall("Offset entry masonry", -5.5, 20, 35.25)
	masonryLocal("Offset doorway lintel", -10, 10.5, 35.25, 9, 4, 1.5, trim)
	xWall("Gatehouse rear masonry", -20, -7.5, 16.75)
	xWall("Gatehouse rear masonry", 7.5, 20, 16.75)
	masonryLocal("Inner doorway lintel", 0, 10.5, 16.75, 15, 4, 1.5, trim)
	zWall("Bent passage dividing wall", -4, 25.5, 35)
	-- Join annex to the original gate jambs. Prevent a narrow side bypass around the bend.
	for _, side in { -1, 1 } do
		zWall("Gate connector return wall", side * 8.15, 5, 16.75)
	end
	-- One separate guardroom per gate, with a 7-stud clear doorway off the cross passage.
	zWall("Guardroom partition", 6.5, 16.75, 18)
	zWall("Guardroom partition", 6.5, 25, 35)
	masonryLocal("Guardroom doorway lintel", 6.5, 10.5, 21.5, 1.5, 4, 7, trim)
	-- The lower ceiling does not reach the original 24-stud wall walk.
	masonryLocal("Gatehouse stone ceiling", 0, 13.5, 26, 40, 1.6, 20, dark)
	masonryLocal("Gate connector ceiling", 0, 13.5, 10.5, 18, 1.6, 11, dark)
	-- Decorative voussoirs and ribs leave the walking envelope completely clear.
	for _, z in { 35.95, 32, 28.5 } do
		for i = 0, 11 do
			local a = (i + 0.5) * math.pi / 12
			p(
				"Vaulted stone rib",
				-10 + 4.5 * math.cos(a),
				7.8 + 4.5 * math.sin(a),
				z,
				1.3,
				1.15,
				0.55,
				trim,
				Enum.Material.Limestone,
				false,
				a - math.pi / 2
			)
		end
	end
	-- [Origins18.2.3] Continuous piers support the two interior arch ribs.
	for _, z in { 32, 28.5 } do
		for _, x in { -14.5, -5.5 } do
			p("Vault rib pilaster", x, 4.15, z, 0.65, 7.3, 0.8, trim, Enum.Material.Limestone, false)
			p("Vault rib spring capital", x, 7.65, z, 0.85, 0.45, 0.9, trim, Enum.Material.Limestone, false)
		end
	end
	for _, x in { -14.7, -5.3 } do
		p("Offset portal stone jamb", x, 4.2, 36.03, 0.65, 7.4, 0.35, trim, Enum.Material.Limestone, false)
	end
	-- Raised iron grate remains a scenic object high above the walkable portal.
	for i = -2, 2 do
		p(
			"Raised outer grate bar",
			-10 + i * 1.5,
			10.2,
			34.4,
			0.18,
			2,
			0.18,
			iron,
			Enum.Material.Metal,
			false
		)
	end
	p("Raised outer grate rail", -10, 10.6, 34.4, 7, 0.25, 0.22, iron, Enum.Material.Metal, false)
	-- Wall-mounted lights only, with a single fixture in each zone.
	for _, light in { { -18.1, 5.8, 28 }, { 5.35, 5.8, 27 }, { 18.1, 5.8, 30 } } do
		local x, y, z = light[1], light[2], light[3]
		p("Gate lantern wall bracket", x, y + 0.45, z, 0.8, 0.18, 0.25, iron, Enum.Material.Metal, false)
		lantern(annex, frame:PointToWorldSpace(Vector3.new(x, y, z)), 10, 0.55)
	end
	p("Abandoned guard bench", 17, 1.25, 25, 1.3, 1.5, 4, oak, Enum.Material.WoodPlanks, false)
	p("Guard supply crate", 16, 1.4, 32, 2, 1.8, 2, oak, Enum.Material.WoodPlanks, false)
	p("Guardroom faded banner", 18.39, 8, 24, 0.1, 4, 3, cloth, Enum.Material.Fabric, false)
	g:SetAttribute("GatehouseRevision", "17.8.4")
	g:SetAttribute("GatehouseFrame", frame)
end

-- [Origins17.8.5] Gate-local ditches preserve the neighboring ancestral sites and citadel ridges.

-- [Origins17.8.5.1] One connected perimeter ditch, widened around each offset gate.
local moatRects = {
	{ -228, -196, -256, -92 },
	{ -228, -192, -92, -80 },
	{ -200, -192, -80, -20 },
	{ -236, -192, -20, -12 },
	{ -236, -224, -12, 44 },
	{ -236, -208, 44, 56 },
	{ -228, -196, 56, 296 },
	{ 196, 228, -256, -24 },
	{ 208, 236, -24, -12 },
	{ 224, 236, -12, 44 },
	{ 208, 236, 44, 56 },
	{ 196, 228, 56, 296 },
	{ -228, -40, -256, -240 },
	{ 40, 228, -256, -240 },
	{ -40, -24, -284, -248 },
	{ 24, 40, -284, -248 },
	{ -24, 24, -296, -268 },
	{ -228, -40, 264, 296 },
	{ 40, 228, 264, 296 },
	{ -40, -24, 276, 312 },
	{ 24, 40, 276, 312 },
	{ -24, 24, 292, 320 },
}
local function moatOverlaps(x1, x2, z1, z2)
	for _, r in moatRects do
		if x2 > r[1] and x1 < r[2] and z2 > r[3] and z1 < r[4] then
			return true
		end
	end
	return false
end
local function moatCell(x, z)
	return moatOverlaps(x, x + 4, z, z + 4)
end
local function buildGateMoat(g, frame)
	local m = folder(g, "Moat and lowered drawbridge")
	local sideGate = math.abs(frame.Position.X) > 100
	local nearZ, farZ = 48, if sideGate then 60 else 76
	local offset = -10 -- actual offset outer portal in buildBentGate
	local function p(name, x, y, z, w, h, d, tint, mat, solid)
		return part(m, name, frame * CFrame.new(x, y, z), Vector3.new(w, h, d), tint, mat, solid)
	end
	local function apron(x1, x2, z1, z2)
		local a = frame:PointToWorldSpace(Vector3.new(x1, -4, z1))
		local b = frame:PointToWorldSpace(Vector3.new(x2, 4, z2))
		local function snap(v)
			return math.round(v * 100) / 100
		end
		local region = Region3.new(
			Vector3.new(snap(math.min(a.X, b.X)), -4, snap(math.min(a.Z, b.Z))),
			Vector3.new(snap(math.max(a.X, b.X)), 4, snap(math.max(a.Z, b.Z)))
		):ExpandToGrid(4)
		workspace.Terrain:FillBlock(region.CFrame, region.Size, Enum.Material.Air)
		block(
			m,
			"Drawbridge stone approach",
			region.CFrame.Position.X,
			-1.75,
			region.CFrame.Position.Z,
			region.Size.X,
			4.5,
			region.Size.Z,
			trim,
			Enum.Material.Cobblestone,
			true
		)
	end
	apron(-20, 0, 44, nearZ)
	apron(-16, -4, farZ, farZ + 4)
	apron(-16, 8, farZ + 4, farZ + 16)
	local length = farZ - nearZ + 0.12
	local count = math.ceil(length / 1.4)
	local pitch = length / count
	for i = 1, count do
		p(
			"Lowered drawbridge plank",
			offset,
			0.05,
			nearZ - 0.06 + (i - 0.5) * pitch,
			18,
			0.9,
			pitch + 0.012,
			oak:Lerp(trim, (i % 3) * 0.06),
			Enum.Material.WoodPlanks,
			true
		)
	end
	for _, side in { -1, 1 } do
		local x = offset + side * 8.65
		p(
			"Drawbridge longitudinal beam",
			offset + side * 6,
			-0.95,
			(nearZ + farZ) / 2,
			1.4,
			1.1,
			length,
			oak,
			Enum.Material.Wood,
			true
		)
		p(
			"Drawbridge side rail",
			x,
			2.1,
			(nearZ + farZ) / 2,
			0.35,
			0.45,
			length,
			oak,
			Enum.Material.Wood,
			true
		)
		for i = 0, math.ceil(length / 4) do
			local z = nearZ + (farZ - nearZ) * i / math.ceil(length / 4)
			p("Drawbridge rail post", x, 1.25, z, 0.4, 2.5, 0.4, oak, Enum.Material.Wood, true)
		end
		-- Chain is decorative and anchored to a stone pier outside the approach lane.
		p(
			"Drawbridge chain pier",
			offset + side * 9.5,
			4,
			nearZ - 2,
			1.1,
			8,
			1.1,
			stone,
			Enum.Material.Cobblestone,
			true
		)
		beam(
			m,
			"Lowered drawbridge chain",
			frame:PointToWorldSpace(Vector3.new(offset + side * 9.5, 8, nearZ - 2)),
			frame:PointToWorldSpace(Vector3.new(offset + side * 9.5, 1, farZ - 1)),
			0.16,
			0.16,
			iron,
			Enum.Material.Metal
		)
	end
	m:SetAttribute("MoatRevision", "17.8.5.1")
	m:SetAttribute("MoatFrame", frame)
	m:SetAttribute("MoatNearZ", nearZ)
	m:SetAttribute("MoatFarZ", farZ)
end

-- Carve the union of the grid rectangles, not independent ponds. Merge adjacent cells
-- into strips; no ReadVoxels table iteration and no edits outside the trench.
local function buildPerimeterMoat(root, fortifications)
	local m = folder(fortifications, "Connected perimeter moat")
	local terrain = workspace.Terrain
	local function fill(x1, x2, z1, z2, y1, y2, mat)
		terrain:FillBlock(
			CFrame.new((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2),
			Vector3.new(x2 - x1, y2 - y1, z2 - z1),
			mat
		)
	end
	local count = 0
	for z = -296, 316, 4 do
		local x = -236
		while x < 236 do
			if moatCell(x, z) then
				local a = x
				repeat
					x += 4
				until x >= 236 or not moatCell(x, z)
				count += (x - a) / 4
				-- Northern terrain is a dry rock cut at the mountain margin. Other
				-- segments stay below grade and receive native terrain water.
				fill(a, x, z, z + 4, -12, if z < -240 then 128 else 4, Enum.Material.Air)
				fill(a, x, z, z + 4, -16, -12, Enum.Material.Rock)
				if z >= -240 then
					fill(a, x, z, z + 4, -12, -4, Enum.Material.Water)
				end
			else
				x += 4
			end
		end
	end
	-- Continuous dressed masonry on the exposed trench faces. Merge consecutive
	-- boundary cells in both axes to avoid hundreds of short retaining parts.
	local function bank(x, z, w, d)
		masonry(m, "Moat retaining wall", x, -6, z, w, 12, d, stone)
		masonry(m, "Moat stepped coping", x, -0.45, z, w + 0.3, 0.9, d + 0.3, trim)
	end
	for x = -236, 236, 4 do
		for _, side in { -1, 1 } do
			local z = -296
			local function edge(zz)
				return moatCell(if side < 0 then x else x - 4, zz)
					and not moatCell(if side < 0 then x - 4 else x, zz)
			end
			while z < 320 do
				if edge(z) then
					local a = z
					repeat
						z += 4
					until z >= 320 or not edge(z)
					bank(x - side * 0.65, (a + z) / 2, 1.3, z - a)
				else
					z += 4
				end
			end
		end
	end
	for z = -296, 320, 4 do
		for _, side in { -1, 1 } do
			local x = -236
			local function edge(xx)
				return moatCell(xx, if side < 0 then z else z - 4)
					and not moatCell(xx, if side < 0 then z - 4 else z)
			end
			while x < 236 do
				if edge(x) then
					local a = x
					repeat
						x += 4
					until x >= 236 or not edge(x)
					bank((a + x) / 2, z - side * 0.65, x - a, 1.3)
				else
					x += 4
				end
			end
		end
	end
	-- Maintenance stairs run parallel to the outer bank, with the final tread
	-- at grade. No parapet crosses the top exit. Eight exits spread around ring.
	local function escape(at, yaw)
		local frame = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
		for i = 1, 24 do
			local top = -12 + i * 0.5
			part(
				m,
				"Integrated moat escape stair",
				frame * CFrame.new(0, (-12 + top) / 2, (i - 0.5) * 0.9),
				Vector3.new(6, top + 12, 0.92),
				trim,
				Enum.Material.Cobblestone,
				true
			)
		end
		part(
			m,
			"Moat escape landing",
			frame * CFrame.new(0, -0.3, 23.1),
			Vector3.new(6, 0.6, 3),
			trim,
			Enum.Material.Cobblestone,
			true
		)
	end
	for _, x in { -224, 224 } do
		escape(Vector3.new(x, 0, -164), 0)
		escape(Vector3.new(x, 0, 176), 0)
	end
	-- Dry exits are outside the mountain ridges, on the inner lip.
	escape(Vector3.new(-208, 0, -244), math.pi / 2)
	escape(Vector3.new(184, 0, -244), math.pi / 2)
	escape(Vector3.new(-100, 0, 292), math.pi / 2)
	escape(Vector3.new(78, 0, 292), math.pi / 2)
	-- SiteGround's colliding road supports are not terrain. Split only the
	-- grid-aligned flush support slabs intersecting the trench, leaving every
	-- other protected building support unchanged.
	local supports = root:FindFirstChild("Protected site foundations")
	if supports then
		for _, obj in supports:GetChildren() do
			if obj:IsA("BasePart") and obj.Name == "Flush site support" then
				local x1 = math.round((obj.Position.X - obj.Size.X / 2) / 4) * 4
				local x2 = math.round((obj.Position.X + obj.Size.X / 2) / 4) * 4
				local z1 = math.round((obj.Position.Z - obj.Size.Z / 2) / 4) * 4
				local z2 = math.round((obj.Position.Z + obj.Size.Z / 2) / 4) * 4
				if moatOverlaps(x1, x2, z1, z2) then
					for z = z1, z2 - 4, 4 do
						local x = x1
						while x < x2 do
							if not moatCell(x, z) then
								local a = x
								repeat
									x += 4
								until x >= x2 or moatCell(x, z)
								local clone = obj:Clone()
								clone.Size = Vector3.new(x - a, obj.Size.Y, 4)
								clone.CFrame = CFrame.new((a + x) / 2, obj.Position.Y, z + 2)
								clone.Parent = supports
							else
								x += 4
							end
						end
					end
					obj:Destroy()
				end
			end
		end
	end
	-- The long, noncolliding road overlays would otherwise float across water.
	-- Split only the known road decoration along its original longitudinal axis.
	-- Existing gameplay anchors and colliding structures are never deleted.
	for _, obj in root:GetChildren() do
		if obj:IsA("BasePart") and (obj.Name == "Worn dirt road" or obj.Name == "Wagon rut") then
			local length = obj.Size.Z
			local n = math.max(1, math.ceil(length / 0.5))
			local step = length / n
			local function wetAt(i)
				local v = obj.CFrame:PointToWorldSpace(Vector3.new(0, 0, -length / 2 + (i - 0.5) * step))
				local margin = if obj.Name == "Worn dirt road" then obj.Size.X / 2 else obj.Size.Y / 2
				return moatOverlaps(v.X - margin, v.X + margin, v.Z - margin, v.Z + margin)
			end
			local affected = false
			for i = 1, n do
				if wetAt(i) then
					affected = true
					break
				end
			end
			if affected then
				local i = 1
				while i <= n do
					if not wetAt(i) then
						local a = i
						repeat
							i += 1
						until i > n or wetAt(i)
						local clone = obj:Clone()
						clone.Size = Vector3.new(obj.Size.X, obj.Size.Y, (i - a) * step)
						clone.CFrame = obj.CFrame * CFrame.new(0, 0, -length / 2 + ((a + i - 2) / 2) * step)
						clone.Parent = root
					else
						i += 1
					end
				end
				obj:Destroy()
			end
		elseif
			obj:IsA("BasePart")
			and (obj.Name == "Elf ancestral clearing" or obj.Name == "Dwarf ancestral clearing")
		then
			-- These are flat scenic discs that otherwise cover the trench at Y=0.18.
			-- Preserve all shrines, paths, resources, and actual terrain beneath them.
			obj.Transparency = 1
		end
	end
	m:SetAttribute("MoatRevision", "17.8.5.1")
	root:SetAttribute("ConnectedMoatCells", count)
	print("[Origins17.8.5.1] Connected perimeter moat cells:", count)
end

local function auditGateMoats(root, fortifications)
	local total, clear = 0, 0
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { root }
	local terrainParams = RaycastParams.new()
	terrainParams.FilterType = Enum.RaycastFilterType.Include
	terrainParams.FilterDescendantsInstances = { workspace.Terrain }
	terrainParams.IgnoreWater = true
	for _, gate in fortifications:GetChildren() do
		local m = gate:FindFirstChild("Moat and lowered drawbridge")
		if m then
			total += 1
			local frame = m:GetAttribute("MoatFrame")
			local farZ = m:GetAttribute("MoatFarZ")
			local floorParams = RaycastParams.new()
			floorParams.FilterType = Enum.RaycastFilterType.Include
			floorParams.FilterDescendantsInstances = { gate }
			local ok = true
			local function sample(x, z)
				for _, hit in
					workspace:GetPartBoundsInBox(
						frame * CFrame.new(x, 3.65, z),
						Vector3.new(4.4, 6, 4.4),
						overlap
					)
				do
					if hit.CanCollide then
						if ok then
							warn("[Origins17.8.5.1] Crossing obstruction", gate.Name, x, z, hit.Name)
						end
						ok = false
					end
				end
				local start = frame:PointToWorldSpace(Vector3.new(x, 1, z))
				local hit = workspace:Raycast(start, Vector3.new(0, -4, 0), floorParams)
				local ground =
					workspace:Raycast(start + Vector3.new(0, 5, 0), Vector3.new(0, -10, 0), terrainParams)
				if
					not hit
					or math.abs(hit.Position.Y - 0.5) > 0.1
					or (ground and ground.Position.Y >= 0.35)
				then
					if ok then
						warn("[Origins17.8.5.1] Crossing floor obstruction", gate.Name, x, z)
					end
					ok = false
				end
			end
			for z = 38, farZ + 10 do
				sample(-10, z)
			end
			for x = -10, 0 do
				sample(x, farZ + 10)
			end
			m:SetAttribute("CrossingClear", ok)
			if ok then
				clear += 1
			end
			print("[Origins17.8.5.1] Offset crossing", gate.Name, if ok then "CLEAR" else "BLOCKED")
		end
	end
	root:SetAttribute("MoatCrossingCount", total)
	root:SetAttribute("MoatClearCrossingCount", clear)
	local report =
		string.format("[Origins17.8.5.1] Offset drawbridges clear: %d/%d (expected 4)", clear, total)
	if clear == 4 and total == 4 then
		print(report)
	else
		warn(report)
	end
end

local function walkGate(parent, at, yaw, title)
	local g = folder(parent, title)
	local frame = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	local function p(name, x, y, z, w, h, d, tint, mat, solid, roll)
		return part(
			g,
			name,
			frame * CFrame.new(x, y, z) * CFrame.Angles(0, 0, roll or 0),
			Vector3.new(w, h, d),
			tint,
			mat,
			solid
		)
	end
	-- Tower positions are the same as 17.6. The bridge joins their decks at Y=24.
	p("Traversable gatehouse bridge", 0, 22.5, 0, 18, 3, 12, stone, Enum.Material.Cobblestone, true)
	for _, side in { -1, 1 } do
		p("Bridge parapet", 0, 25.35, side * 5.35, 18, 2.7, 1.3, stone, Enum.Material.Cobblestone, true)
		for i = -2, 2 do
			p(
				"Bridge merlon",
				i * 3.6,
				27.35,
				side * 5.35,
				2.2,
				1.3,
				1.45,
				trim,
				Enum.Material.Cobblestone,
				true
			)
		end
		-- Arch band on both faces; a full-height open passage remains underneath.
		for i = 0, 11 do
			local a = (i + 0.5) * math.pi / 12
			local ax = 8.7 * math.cos(a)
			local ay = 10 + 8.7 * math.sin(a)
			p(
				"Gate arch voussoir",
				ax,
				ay,
				side * 4.7,
				2.2,
				2.1,
				2.6,
				trim,
				Enum.Material.Cobblestone,
				true,
				a - math.pi / 2
			)
			local top = ay + 1.1
			if top < 21 then
				p(
					"Arch spandrel",
					ax,
					(top + 21) / 2,
					side * 4.7,
					2.4,
					21 - top,
					2.6,
					stone,
					Enum.Material.Cobblestone,
					true
				)
			end
		end
		p("Gate arch jamb", side * 8.25, 5, 0, 1.5, 10, 10, trim, Enum.Material.Limestone, true)
		p("Faded royal banner", side * 22, 15.5, 13.12, 5, 9, 0.18, cloth, Enum.Material.Fabric, false)
		p("Royal banner emblem", side * 22, 16, 13.25, 0.28, 4, 0.1, gold, Enum.Material.Metal, false)
		p("Royal banner emblem", side * 22, 16.2, 13.25, 2.6, 0.28, 0.1, gold, Enum.Material.Metal, false)
		lantern(g, frame:PointToWorldSpace(Vector3.new(side * 10, 6, 6.4)))
	end
	for i = -3, 3 do
		p("Raised portcullis bar", i * 2.1, 19.9, 0, 0.22, 2.2, 0.22, iron, Enum.Material.Metal, false)
	end
	p("Raised portcullis cross rail", 0, 20.4, 0, 15, 0.25, 0.25, iron, Enum.Material.Metal, false)
	buildBentGate(g, frame)
	buildGateMoat(g, frame)
end
-- [Origins17.8.3.5] Exterior stairs with clear ground-level circulation.
local function wallStairs(parent, side, startZ)
	local s = folder(parent, "Ground to rampart stone stair")
	local x = side * 160
	local endZ = startZ + 48
	local run = 40 / 48
	local footZ = endZ - 40
	local landingZ = endZ + 3
	-- Keep the original parapet opening at the upper landing. Shorten the lower run
	-- to leave a free corridor between the stair approach and the neighboring tower.
	local terrain = workspace.Terrain
	local lo = math.min(side * 152, side * 172)
	local hi = math.max(side * 152, side * 172)
	local ground = Region3.new(Vector3.new(lo, -8, footZ - 10), Vector3.new(hi, 4, endZ + 6)):ExpandToGrid(4)
	terrain:ReplaceMaterial(ground, 4, Enum.Material.Grass, Enum.Material.Ground)
	local clearance = Region3.new(Vector3.new(lo, 0, footZ - 10), Vector3.new(hi, 4, endZ + 6))
		:ExpandToGrid(4)
	terrain:FillBlock(clearance.CFrame, clearance.Size, Enum.Material.Air)
	masonry(s, "Paved stair entrance", x, -1.75, footZ - 5, 10, 4.5, 10, trim)
	local paved = Region3.new(Vector3.new(x - 4, -4, footZ - 10), Vector3.new(x + 4, 4, endZ)):ExpandToGrid(4)
	terrain:ReplaceMaterial(paved, 4, Enum.Material.Grass, Enum.Material.Ground)
	for i = 1, 48 do
		local top = i * 0.5
		masonry(
			s,
			"Stone stair tread",
			x,
			(top - 4) / 2,
			footZ + (i - 0.5) * run,
			8,
			top + 4,
			run + 0.02,
			stone
		)
	end
	-- 22-stud bridge spans from stair to existing 12-stud wall deck.
	masonry(s, "Connected stair landing", side * 166, 23.5, landingZ, 22, 1, 6, trim)
	masonry(s, "Landing end guard", side * 162.5, 25.35, landingZ + 2.65, 15, 2.7, 0.7, stone)
	masonry(s, "Landing inner guard", side * 155.35, 25.35, landingZ, 0.7, 2.7, 6, stone)
	for _, edge in { -1, 1 } do
		for i = 1, 48 do
			local top = i * 0.5
			local z = footZ + (i - 0.5) * run
			local guardTop = top + 2.3
			masonry(
				s,
				"Stone stair side rail",
				x + edge * 4.2,
				(guardTop - 4) / 2,
				z,
				0.65,
				guardTop + 4,
				run + 0.015,
				trim
			)
		end
	end
	-- No freestanding posts or low lights in the walking area. Attach a small,
	-- noncolliding bracket to the inner wall face, well above head level.
	local lampZ = footZ - 3
	block(
		s,
		"Stair wall lantern bracket",
		side * 169.65,
		8.15,
		lampZ,
		1.3,
		0.22,
		0.24,
		iron,
		Enum.Material.Metal,
		false
	)
	lantern(s, Vector3.new(side * 168.9, 7.55, lampZ), 14, 0.65)
	s:SetAttribute("ExteriorStairRevision", "17.8.3.5")
	-- Check the actual collision volume over the paved approach, excluding the
	-- ground and the first tread. Include neighboring tower and wall geometry.
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { parent }
	local clear = true
	for _, hit in workspace:GetPartBoundsInBox(CFrame.new(x, 3.6, footZ - 5), Vector3.new(7.5, 6, 9), params) do
		if hit.CanCollide then
			clear = false
			warn("[Origins17.8.3.5] Approach obstruction", side, startZ, hit.Name)
		end
	end
	s:SetAttribute("ExteriorApproachClear", clear)
	print("[Origins17.8.3.5] Exterior stair approach", side, startZ, if clear then "CLEAR" else "BLOCKED")
end
local function defenses(parent)
	local walls = folder(parent, "Fallen kingdom outer fortifications")
	local function v(x, z)
		return Vector3.new(x, 0, z)
	end
	-- These axes match Update 17.6, including all four existing cardinal roads.
	for _, z in { -220, 244 } do
		local nodes = { -176, -100, -22, 22, 100, 176 }
		for i = 1, #nodes - 1 do
			if i ~= 3 then
				rampart(walls, v(nodes[i] + halfTower, z), v(nodes[i + 1] - halfTower, z), i)
			end
		end
		for i = 2, #nodes - 1 do
			walkTower(walls, v(nodes[i], z), { false, true, false, true }, if z < 0 then 3 else 1, 0, i)
		end
		walkGate(
			walls,
			v(0, z),
			if z < 0 then math.pi else 0,
			if z < 0 then "Northern ruined gatehouse" else "Southern royal gatehouse"
		)
	end
	for _, x in { -176, 176 } do
		local nodes = { -220, -104, -7, 37, 128, 244 }
		for i = 1, #nodes - 1 do
			if i ~= 3 then
				rampart(walls, v(x, nodes[i] + halfTower), v(x, nodes[i + 1] - halfTower), i + 3)
			end
		end
		for i, z in nodes do
			local links = { i > 1, false, i < #nodes, false }
			local inward = if x < 0 then 2 else 4
			if i == 1 or i == #nodes then
				links[inward] = true
			end
			local offset = if i == 1 then 9.5 elseif i == #nodes then -9.5 else 0
			walkTower(walls, v(x, z), links, inward, offset, i)
		end
		walkGate(
			walls,
			v(x, 15),
			if x < 0 then -math.pi / 2 else math.pi / 2,
			if x < 0 then "Western gatehouse" else "Eastern gatehouse"
		)
		wallStairs(walls, if x < 0 then -1 else 1, -83)
		wallStairs(walls, if x < 0 then -1 else 1, 155)
	end
	-- Retain the previous material-only road extensions, no height edits.
	for _, span in { { 228, 264 }, { -240, -192 } } do
		local region = Region3.new(Vector3.new(-8, -8, span[1]), Vector3.new(8, 4, span[2]))
		workspace.Terrain:ReplaceMaterial(region, 4, Enum.Material.Grass, Enum.Material.Ground)
	end
	print(
		"[Origins17.8.1] Four stairs, connected outer ramparts, hollow bastions and four traversable gate bridges generated"
	)
end

-- [Origins17.9] Royal citadel: the northern drawbridge remains unchanged.
-- Approach goes west from its outer apron, then climbs two switchback flights.

-- [Origins17.10] Build within the verified 17.9 terrace; no terrain or moat edits.
local function buildCitadelInteriors(root, castle)
	local rooms = folder(castle, "Explorable royal castle")
	local function b(name, x1, x2, z1, z2, y1, y2, tint)
		return masonry(
			rooms,
			name,
			(x1 + x2) / 2,
			(y1 + y2) / 2,
			(z1 + z2) / 2,
			x2 - x1,
			y2 - y1,
			z2 - z1,
			tint
		)
	end
	local function guard(x1, z1, x2, z2, y)
		local a, bp = Vector3.new(x1, y + 1.25, z1), Vector3.new(x2, y + 1.25, z2)
		part(
			rooms,
			"Citadel battlement parapet",
			CFrame.lookAt((a + bp) / 2, bp),
			Vector3.new(0.55, 2.5, (bp - a).Magnitude),
			stone,
			Enum.Material.Cobblestone,
			true
		)
	end
	local function deck(x1, x2, z1, z2)
		b("Citadel curtain wall", x1, x2, z1, z2, 46, 61, stone)
		b("Citadel battlement deck", x1, x2, z1, z2, 61, 62, trim)
	end
	-- Join corner tower roofs with six-stud curtain walks; leave tower rooms hollow.
	deck(-132, -68, -334, -328)
	deck(-132, -68, -276, -270)
	deck(-142, -136, -324, -280)
	deck(-64, -58, -324, -313)
	deck(-64, -58, -299, -280)
	b("Citadel open east gate lintel", -64, -58, -313, -299, 58, 61, stone)
	b("Citadel east gate battlement", -64, -58, -313, -299, 61, 62, trim)
	for _, x in { -139, -61 } do
		for _, z in { -331, -273 } do
			local sx = if x < -100 then -1 else 1
			local sz = if z < -300 then -1 else 1
			-- Curtain walls occupy the middle six studs of each connecting face.
			-- An L-shaped courtyard corner opening avoids both solid curtain ends.
			local function span(a, c)
				return math.min(a, c), math.max(a, c)
			end
			local ox1, ox2 = span(x + sx * 5.6, x + sx * 7)
			local ix1, ix2 = span(x - sx * 5.6, x - sx * 7)
			b("Citadel guard tower outer side", ox1, ox2, z - 7, z + 7, 46, 61, stone)
			local za, zb = span(z + sz * 7, z - sz * 3.05)
			local zc, zd = span(z - sz * 3.05, z - sz * 7)
			b("Citadel guard tower inner side", ix1, ix2, za, zb, 46, 61, stone)
			b("Citadel corner door lintel", ix1, ix2, zc, zd, 54, 61, trim)
			local outerZ = z + sz * 6.3
			b("Citadel guard tower outer wall", x - 7, x + 7, outerZ - 0.7, outerZ + 0.7, 46, 61, stone)
			local doorZ = z - sz * 6.3
			local xa, xb = span(x + sx * 7, x - sx * 3.05)
			local xc, xd = span(x - sx * 3.05, x - sx * 7)
			b("Citadel guard tower doorway pier", xa, xb, doorZ - 0.7, doorZ + 0.7, 46, 61, stone)
			b("Citadel guard tower doorway lintel", xc, xd, doorZ - 0.7, doorZ + 0.7, 54, 61, trim)
			b("Citadel tower lookout floor", x - 7, x + 7, z - 7, z + 7, 61, 62, trim)
			-- Guard all exposed edges, with six-stud gaps precisely at curtain joins.
			guard(x - 6.7, z + sz * 6.7, x + 6.7, z + sz * 6.7, 62)
			guard(x + sx * 6.7, z - 6.7, x + sx * 6.7, z + 6.7, 62)
			for _, side in { -1, 1 } do
				guard(x + side * 3, z - sz * 6.7, x + side * 6.7, z - sz * 6.7, 62)
				guard(x - sx * 6.7, z + side * 3, x - sx * 6.7, z + side * 6.7, 62)
			end
			for i = -1, 1 do
				b(
					"Citadel tower crown merlon",
					x + i * 4 - 1,
					x + i * 4 + 1,
					z + sz * 6.7 - 0.65,
					z + sz * 6.7 + 0.65,
					64.5,
					66,
					trim
				)
			end
			-- Benches and lanterns are outside the six-stud entry lane.
			b(
				"Guardroom stone bench",
				math.min(x + sx * 5.2, x + sx * 3.6),
				math.max(x + sx * 5.2, x + sx * 3.6),
				z - 3.8,
				z + 3.8,
				46,
				47.15,
				trim
			)
			lantern(rooms, Vector3.new(x + sx * 4.8, 53, z), 11, 0.55)
		end
	end
	guard(-132, -333.7, -68, -333.7, 62)
	guard(-132, -328.3, -68, -328.3, 62)
	guard(-132, -270.3, -68, -270.3, 62)
	guard(-132, -275.7, -94, -275.7, 62)
	guard(-88, -275.7, -68, -275.7, 62)
	guard(-141.7, -324, -141.7, -280, 62)
	guard(-136.3, -324, -136.3, -280, 62)
	guard(-58.3, -324, -58.3, -280, 62)
	guard(-63.7, -324, -63.7, -280, 62)
	-- A straight 32-tread stair in the southern courtyard rises from Y=46 to 62.
	-- The southern hall facade stops at Z=-291, leaving the stair clear.
	for i = 1, 32 do
		local top = 46 + i * 0.5
		local x = -126 + (i - 0.5)
		b("Citadel battlement stair tread", x - 0.5, x + 0.5, -287, -279, 46, top, stone)
	end
	for _, z in { -287.35, -278.65 } do
		local a, bp = Vector3.new(-126, 47.3, z), Vector3.new(-94, 63.3, z)
		part(
			rooms,
			"Citadel stair guard",
			CFrame.lookAt((a + bp) / 2, bp),
			Vector3.new(0.7, 2.5, (bp - a).Magnitude),
			trim,
			Enum.Material.Cobblestone,
			true
		)
	end
	b("Citadel stair landing", -94, -88, -287, -276, 61, 62, trim)
	guard(-94, -286.7, -88, -286.7, 62)
	guard(-88.3, -287, -88.3, -276, 62)
	guard(-93.7, -279, -93.7, -276, 62)
	-- Hall has a 10-stud through passage on Z=-306, preserving the 17.9 audit route.
	local hall = folder(rooms, "Royal great hall and side chambers")
	local function h(name, x1, x2, z1, z2, y1, y2, tint, mat, solid)
		return block(
			hall,
			name,
			(x1 + x2) / 2,
			(y1 + y2) / 2,
			(z1 + z2) / 2,
			x2 - x1,
			y2 - y1,
			z2 - z1,
			tint,
			mat or Enum.Material.Cobblestone,
			solid ~= false
		)
	end
	local function hw(name, x1, x2, z1, z2, y1, y2)
		return h(name, x1, x2, z1, z2, y1, y2, stone)
	end
	hw("Royal hall north wall", -131, -83, -321, -319.5, 46, 60)
	hw("Royal hall south wall", -131, -83, -292.5, -291, 46, 60)
	for _, x in { -130.25, -83.75 } do
		hw("Royal hall entrance pier", x - 0.75, x + 0.75, -319.5, -311, 46, 60)
		hw("Royal hall entrance pier", x - 0.75, x + 0.75, -301, -292.5, 46, 60)
		hw("Royal hall high door lintel", x - 0.75, x + 0.75, -311, -301, 55, 60)
	end
	-- Two western rooms; enter from the central aisle, not through the walls.
	for _, z in { -318, -294 } do
		local a = if z < -306 then -319.5 else -301
		local c = if z < -306 then -311 else -292.5
		hw("Royal chamber partition", -114, -112.5, a, c, 46, 56)
		local face = if z < -306 then -311.75 else -300.25
		hw("Royal chamber doorway pier", -129.5, -125, face - 0.75, face + 0.75, 46, 56)
		hw("Royal chamber doorway pier", -119, -114, face - 0.75, face + 0.75, 46, 56)
		hw("Royal chamber lintel", -125, -119, face - 0.75, face + 0.75, 54, 56)
		hw("Royal chamber roof", -129.5, -112.5, a, c, 56, 57)
	end
	-- Throne at the north end of the hall, central east-west lane stays empty.
	h("Royal throne dais", -108, -94, -318.5, -314, 46, 46.5, trim)
	h("Ancient throne seat", -103, -99, -318, -315.5, 46.5, 48.2, dark)
	h("Ancient throne high back", -103, -99, -318.6, -317.8, 48.2, 53, trim)
	for _, x in { -103.4, -98.6 } do
		h("Ancient throne arm", x - 0.35, x + 0.35, -318, -315.4, 48.2, 49.4, trim)
	end
	-- Original heraldry, a narrow carpet, and partial roof beams high overhead.
	h("Faded royal carpet", -105, -97, -314, -309, 46.01, 46.055, cloth, Enum.Material.Fabric, false)
	for _, x in { -109, -90 } do
		h(
			"Great hall surviving roof beam",
			x - 0.45,
			x + 0.45,
			-319.5,
			-292.5,
			58.5,
			59.6,
			oak,
			Enum.Material.Wood,
			true
		)
		lantern(hall, Vector3.new(x, 53.2, -318.7), 12, 0.7)
	end
	for _, z in { -319.35, -292.65 } do
		h(
			"Royal hall faded standard",
			-89,
			-85,
			z - 0.08,
			z + 0.08,
			50,
			56,
			cloth,
			Enum.Material.Fabric,
			false
		)
		h(
			"Royal hall gold emblem",
			-87.2,
			-86.8,
			z - 0.12,
			z + 0.12,
			51.5,
			54.5,
			gold,
			Enum.Material.Metal,
			false
		)
	end
	-- North chamber: bed and writing desk. South chamber: storage and armory racks.
	h("Royal chamber bed frame", -129, -125.5, -319, -314, 46, 47.1, oak, Enum.Material.Wood, true)
	h("Royal chamber mattress", -128.8, -125.7, -318.8, -314.2, 47.1, 47.5, cloth, Enum.Material.Fabric, true)
	h("Royal chamber writing desk", -118, -114.5, -319, -317.2, 46, 48.2, oak, Enum.Material.Wood, true)
	h("Armory storage chest", -129, -126, -296, -293.1, 46, 48, oak, Enum.Material.Wood, true)
	h("Armory weapon rack", -118, -114.5, -294.4, -293.2, 46, 49.5, oak, Enum.Material.Wood, true)
	lantern(hall, Vector3.new(-117, 52, -318.4), 10, 0.6)
	lantern(hall, Vector3.new(-117, 52, -293.5), 10, 0.6)
	rooms:SetAttribute("CitadelInteriorRevision", "17.10")
	-- Probe actual walkable geometry; no spawning or gameplay changes on failure.
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { castle }
	ray.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { root }
	local samples, issues = 0, 0
	local function sample(x, y, z, w, d)
		samples += 1
		local hit = workspace:Raycast(Vector3.new(x, y + 0.2, z), Vector3.new(0, -0.45, 0), ray)
		local ok = hit and math.abs(hit.Position.Y - y) < 0.09
		for _, obj in workspace:GetPartBoundsInBox(CFrame.new(x, y + 3.2, z), Vector3.new(w, 5.2, d), overlap) do
			if obj.CanCollide then
				ok = false
				break
			end
		end
		if not ok then
			issues += 1
			if issues <= 12 then
				warn("[Origins17.10] Interior route obstruction", x, y, z)
			end
		end
	end
	for x = -130, -54, 4 do
		sample(x, 46, -306, 3.8, 3.8)
	end
	for _, x in { -139, -61 } do
		for _, z in { -331, -273 } do
			local sign = if z < -300 then 1 else -1
			local inward = if x < -100 then 1 else -1
			sample(x, 46, z, 3.6, 3.6)
			sample(x + inward * 3.2, 46, z + sign * 3.2, 3.2, 3.2)
			sample(x + inward * 5.05, 46, z + sign * 5.5, 3.2, 3.2)
			sample(x + inward * 5.05, 46, z + sign * 7.6, 3.2, 3.2)
			sample(x, 62, z, 3.6, 3.6)
		end
	end
	for _, z in { -331, -273 } do
		for x = -139, -61, 3 do
			sample(x, 62, z, 3.6, 3.6)
		end
	end
	for _, x in { -139, -61 } do
		for z = -331, -273, 3 do
			sample(x, 62, z, 3.6, 3.6)
		end
	end
	for i = 1, 32 do
		sample(-126 + i - 0.5, 46 + i * 0.5, -283, 0.32, 3.6)
	end
	for z = -283, -273, 2 do
		sample(-91, 62, z, 3.6, 3.6)
	end
	for _, z in { -315, -297 } do
		sample(-122, 46, z, 3.6, 3.6)
	end
	root:SetAttribute("CitadelInteriorSamples", samples)
	root:SetAttribute("CitadelInteriorObstructions", issues)
	local report = string.format(
		"[Origins17.10] Castle interior and battlement routes: %d/%d samples clear",
		samples - issues,
		samples
	)
	if issues == 0 then
		print(report)
	else
		warn(report)
	end
end

-- [Origins17.11] Bounded chambers inside the existing terrace foundation.
local function buildCitadelUnderground(root, castle)
	local below = folder(castle, "Royal dungeon and ancestral crypt")
	local function b(name, x1, x2, z1, z2, y1, y2, tint)
		return masonry(
			below,
			name,
			(x1 + x2) / 2,
			(y1 + y2) / 2,
			(z1 + z2) / 2,
			x2 - x1,
			y2 - y1,
			z2 - z1,
			tint
		)
	end
	local function p(name, x1, x2, z1, z2, y1, y2, tint, mat, solid)
		return block(
			below,
			name,
			(x1 + x2) / 2,
			(y1 + y2) / 2,
			(z1 + z2) / 2,
			x2 - x1,
			y2 - y1,
			z2 - z1,
			tint,
			mat,
			solid
		)
	end
	local function guard(x1, z1, x2, z2)
		local a = Vector3.new(x1, 47.25, z1)
		local c = Vector3.new(x2, 47.25, z2)
		part(
			below,
			"Crypt entrance parapet",
			CFrame.lookAt((a + c) / 2, c),
			Vector3.new(0.6, 2.5, (c - a).Magnitude),
			trim,
			Enum.Material.Cobblestone,
			true
		)
	end
	-- Original terrace: X=-148..-52, Z=-340..-264, Y=46.
	-- Excavation is strictly inside it, away from the moat and mountain perimeter.
	-- Leave at least four studs of original foundation on every side.
	local region = Region3.new(Vector3.new(-136, 32, -328), Vector3.new(-64, 48, -264))
	workspace.Terrain:FillBlock(region.CFrame, region.Size, Enum.Material.Air)
	b("Citadel foundation base", -148, -52, -340, -264, -4, 32, dark)
	b("Citadel west foundation pier", -148, -132, -340, -264, 32, 45, dark)
	b("Citadel east foundation pier", -68, -52, -340, -264, 32, 45, dark)
	b("Citadel north foundation pier", -132, -68, -340, -324, 32, 45, dark)
	b("Citadel south foundation pier", -132, -68, -268, -264, 32, 45, dark)
	b("Underground flagstone floor", -132, -68, -324, -268, 32, 35, trim)
	-- Ceiling and terrace slabs are complementary rectangles around the stair shaft.
	-- The main Z=-306 walking route is never opened or lowered.
	local function cap(x1, x2, z1, z2, overVault)
		if overVault then
			b("Citadel vault ceiling", x1, x2, z1, z2, 43, 45, dark)
		end
		b("Citadel flagstone terrace", x1, x2, z1, z2, 45, 46, trim)
	end
	cap(-148, -132, -340, -264, false)
	cap(-68, -52, -340, -264, false)
	cap(-132, -68, -340, -324, false)
	cap(-132, -68, -268, -264, false)
	cap(-132, -80, -324, -268, true)
	cap(-80, -68, -324, -300, true)
	cap(-80, -68, -276, -268, true)
	-- Open shaft: X=-80..-68, Z=-300..-276. Stairs run south from the courtyard.
	-- 22 half-stud drops, final tread is the underground floor itself.
	for i = 1, 21 do
		local top = 46 - i * 0.5
		local z = -300 + i - 0.5
		b("Underground stone stair tread", -80, -68, z - 0.5, z + 0.5, 35, top, stone)
	end
	guard(-80.3, -300, -80.3, -276)
	guard(-67.7, -300, -67.7, -276)
	-- South end borders the existing curtain wall; the guard is above the shaft only.
	guard(-80.3, -276, -67.7, -276)
	for _, x in { -79.35, -68.65 } do
		local a = Vector3.new(x, 46.9, -299.5)
		local c = Vector3.new(x, 36.9, -279.5)
		part(
			below,
			"Underground stair handrail",
			CFrame.lookAt((a + c) / 2, c),
			Vector3.new(0.35, 0.4, (c - a).Magnitude),
			oak,
			Enum.Material.Wood,
			false
		)
		for _, n in { 1, 6, 11, 16, 21 } do
			local top = 46 - n * 0.5
			p(
				"Underground rail support",
				x - 0.16,
				x + 0.16,
				-300 + n - 0.66,
				-300 + n - 0.34,
				top,
				top + 1.5,
				oak,
				Enum.Material.Wood,
				false
			)
		end
	end
	-- Hallway along the south side stays open; the shaft discharges into it.
	-- Two separate north-facing chambers, each with a six-stud doorway.
	b("Dungeon crypt dividing wall", -112, -110, -324, -284, 35, 43, stone)
	b("Crypt east dividing wall", -92, -90, -324, -284, 35, 43, stone)
	local function entrance(x1, x2, door)
		b("Underground chamber doorway pier", x1, door - 3.75, -286, -284, 35, 43, stone)
		b("Underground chamber doorway pier", door + 3.75, x2, -286, -284, 35, 43, stone)
		b("Underground arched lintel", door - 3.75, door + 3.75, -286, -284, 42, 43, trim)
	end
	entrance(-132, -112, -122)
	entrance(-110, -92, -101)
	-- Prison room: two visibly open cell doors; no moving doors or traps yet.
	for _, z in { -316, -304 } do
		b("Dungeon cell partition", -132, -124, z - 0.5, z + 0.5, 35, 43, stone)
	end
	for _, z in { -320, -318, -310, -308, -298, -296 } do
		p(
			"Ancient iron cell bar",
			-124.2,
			-123.8,
			z - 0.15,
			z + 0.15,
			35,
			42,
			iron,
			Enum.Material.Metal,
			true
		)
	end
	p("Cell grille upper rail", -124.2, -123.8, -324, -290, 42, 42.3, iron, Enum.Material.Metal, true)
	for _, z in { -320, -310, -298 } do
		b("Dungeon cell stone bench", -131, -129, z - 1.4, z + 1.4, 35, 36, trim)
	end
	-- Crypt: sarcophagi against the west/east sides, an open central aisle.
	for _, x in { -107, -95 } do
		for _, z in { -318, -307, -295 } do
			b("Royal sarcophagus base", x - 1.7, x + 1.7, z - 2.8, z + 2.8, 35, 36.4, dark)
			b("Royal sarcophagus carved lid", x - 1.9, x + 1.9, z - 3, z + 3, 36.4, 37.1, trim)
		end
	end
	-- Vault ribs are safely above the walking envelope.
	for _, z in { -320, -308, -296 } do
		b("Crypt ceiling cross rib", -110, -92, z - 0.45, z + 0.45, 42.3, 43, trim)
	end
	for _, at in
		{
			Vector3.new(-130.8, 40, -291),
			Vector3.new(-113.2, 40, -310),
			Vector3.new(-109.2, 40, -312),
			Vector3.new(-93.2, 40, -296),
			Vector3.new(-86, 40, -269.2),
			Vector3.new(-113, 40, -269.2),
			Vector3.new(-85, 41.4, -279),
		}
	do
		lantern(below, at, 13, 0.65)
	end
	-- Ceiling-mounted pendant: the old fixture floated alongside the open stair shaft.
	p(
		"Crypt landing lantern hanger",
		-85.08,
		-84.92,
		-279.08,
		-278.92,
		41.9,
		43,
		iron,
		Enum.Material.Metal,
		false
	)
	below:SetAttribute("CitadelUndergroundRevision", "17.11")
	-- Check the actual stair surfaces and dungeon/crypt navigation lanes.
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { below }
	ray.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { root }
	local terrainRay = RaycastParams.new()
	terrainRay.FilterType = Enum.RaycastFilterType.Include
	terrainRay.FilterDescendantsInstances = { workspace.Terrain }
	terrainRay.IgnoreWater = true
	local samples, issues = 0, 0
	local function sample(x, y, z, w, d)
		samples += 1
		local hit = workspace:Raycast(Vector3.new(x, y + 0.2, z), Vector3.new(0, -0.5, 0), ray)
		local ok = hit and math.abs(hit.Position.Y - y) < 0.1
		for _, obj in workspace:GetPartBoundsInBox(CFrame.new(x, y + 3.2, z), Vector3.new(w, 5.2, d), overlap) do
			if obj.CanCollide then
				ok = false
				break
			end
		end
		local rock = workspace:Raycast(Vector3.new(x, y + 5.8, z), Vector3.new(0, -5.7, 0), terrainRay)
		if rock then
			ok = false
		end
		if not ok then
			issues += 1
			if issues <= 12 then
				warn("[Origins17.11] Underground route obstruction", x, y, z)
			end
		end
	end
	for i = 1, 22 do
		sample(-74, 46 - i * 0.5, -300 + i - 0.5, 3.8, 0.3)
	end
	for x = -126, -74, 4 do
		sample(x, 35, -273, 3.8, 3.8)
	end
	for _, x in { -122, -101 } do
		for z = -317, -273, 4 do
			sample(x, 35, z, 3.2, 3.2)
		end
	end
	root:SetAttribute("CitadelUndergroundSamples", samples)
	root:SetAttribute("CitadelUndergroundObstructions", issues)
	local report =
		string.format("[Origins17.11] Underground routes: %d/%d samples clear", samples - issues, samples)
	if issues == 0 then
		print(report)
	else
		warn(report)
	end
end

local function citadel(root, parent)
	local castle = folder(parent, "Accessible royal citadel")
	local terrain = workspace.Terrain
	local function clear(x1, x2, z1, z2, bottom)
		local region = Region3.new(Vector3.new(x1, bottom, z1), Vector3.new(x2, 128, z2))
		terrain:FillBlock(region.CFrame, region.Size, Enum.Material.Air)
	end
	-- All boxes are grid aligned. None intersects moatRects or the cave.
	-- The original apron spans X=-8..16, Z=-312..-300 at Y=0.5.
	clear(-24, -8, -312, -300, -4)
	clear(-24, -8, -360, -312, -4)
	clear(-40, -24, -360, -312, -4)
	clear(-40, -8, -368, -360, -4)
	clear(-40, -8, -360, -356, -4)
	clear(-52, -24, -312, -296, 36)
	-- Reserve only the buildable mountain shelf, preserving the peaks outside it.
	clear(-148, -52, -340, -264, 40)
	local function box(name, x1, x2, z1, z2, bottom, top, tint)
		return masonry(
			castle,
			name,
			(x1 + x2) / 2,
			(bottom + top) / 2,
			(z1 + z2) / 2,
			x2 - x1,
			top - bottom,
			z2 - z1,
			tint
		)
	end
	local function rail(x1, z1, x2, z2, y)
		local a = Vector3.new(x1, y + 1.25, z1)
		local b = Vector3.new(x2, y + 1.25, z2)
		part(
			castle,
			"Citadel safety parapet",
			CFrame.lookAt((a + b) / 2, b),
			Vector3.new(0.65, 2.5, (b - a).Magnitude),
			stone,
			Enum.Material.Cobblestone,
			true
		)
	end
	box("Citadel lower paved approach", -24, -8, -312, -300, -4, 0.5, trim)
	-- Two flights share a wide landing at Y=23. No wall or rail spans an exit.
	local function flight(x, startZ, direction, n, base)
		for i = 1, n do
			local top = base + i * 0.5
			local z = startZ + direction * (i - 0.5)
			masonry(castle, "Royal ascent stone tread", x, (top - 4) / 2, z, 8, top + 4, 1.02, stone)
		end
		for _, side in { -1, 1 } do
			for i = 1, n do
				local top = base + i * 0.5
				local z = startZ + direction * (i - 0.5)
				local guardTop = top + 2.5
				masonry(
					castle,
					"Royal ascent stair guard",
					x + side * 4.35,
					(guardTop - 4) / 2,
					z,
					0.7,
					guardTop + 4,
					1.015,
					trim
				)
			end
		end
	end
	flight(-16, -312, -1, 45, 0.5)
	box("Royal ascent switchback landing", -37, -11, -365, -357, -4, 23, trim)
	rail(-36.65, -365, -11.35, -365, 23)
	rail(-36.65, -365, -36.65, -357, 23)
	rail(-11.35, -365, -11.35, -357, 23)
	rail(-27.65, -357, -20.35, -357, 23)
	flight(-32, -357, 1, 46, 23)
	box("Royal ascent upper approach", -52, -27, -311, -299, 44, 46, trim)
	for _, x in { -47, -33 } do
		box("Royal ascent bridge pier", x - 2.5, x + 2.5, -309, -301, -4, 44, dark)
	end
	rail(-44, -299.35, -27, -299.35, 46)
	rail(-27.35, -299.35, -27.35, -311, 46)
	rail(-44, -310.65, -36.35, -310.65, 46)
	-- Continuous load-bearing stone terrace. Flat stone surface is Y=46.

	buildCitadelUnderground(root, castle)
	buildCitadelInteriors(root, castle)
	-- [Origins18.2.5] Expanded royal platform; keep the previous hall and crypt
	-- operational during the phased rebuild. All new slabs finish at Y=46.
	-- Clear terrain only above the future foundation; the moat lies farther south.
	local expansionBounds = {
		{ -244, -44, -424, -340 },
		{ -244, -148, -340, -264 },
		{ -52, -44, -340, -311 },
		{ -52, -44, -299, -264 },
	}
	for _, bounds in expansionBounds do
		-- Terrain resolution is four studs. Snap only Z for the narrow bypass
		-- next to the existing bridge; the bridge floor remains untouched.
		local minZ = math.floor(bounds[3] / 4) * 4
		local maxZ = math.ceil(bounds[4] / 4) * 4
		clear(bounds[1], bounds[2], minZ, maxZ, 40)
		box("Expanded citadel foundation", bounds[1], bounds[2], bounds[3], bounds[4], -4, 45, dark)
		box("Expanded citadel flagstone terrace", bounds[1], bounds[2], bounds[3], bounds[4], 45, 46, trim)
	end
	-- Continuous perimeter protection, leaving the existing eastern bridge open.
	-- The former west/north curtain walls and parapets remain as temporary inner
	-- barriers; the new courtyard is reached via the eight-stud eastern bypass.
	rail(-243.65, -423.65, -44.35, -423.65, 46)
	rail(-243.65, -423.65, -243.65, -264.35, 46)
	rail(-243.65, -264.35, -147.5, -264.35, 46)
	rail(-52.5, -264.35, -44.35, -264.35, 46)
	rail(-44.35, -423.65, -44.35, -311, 46)
	rail(-44.35, -299, -44.35, -264.35, 46)
	castle:SetAttribute("RoyalExpansionRevision", "18.2.5")
	castle:SetAttribute("RoyalFootprintWidth", 200)
	castle:SetAttribute("RoyalFootprintDepth", 160)

	-- Guard exposed deck edges, leaving only the aligned east gate bridge.
	rail(-147.5, -339.5, -52.5, -339.5, 46)
	rail(-147.5, -264.5, -52.5, -264.5, 46)
	rail(-147.5, -339.5, -147.5, -264.5, 46)
	rail(-52.5, -339.5, -52.5, -311, 46)
	rail(-52.5, -299, -52.5, -264.5, 46)
	-- Only decorative landscape trees within the new reserved footprints.
	local scenery = root:FindFirstChild("Living landscape")
	if scenery then
		for _, obj in scenery:GetDescendants() do
			if
				obj.Parent
				and obj:IsA("Model")
				and (obj.Name == "Silverleaf tree" or obj.Name == "Old meadow oak")
			then
				local cf, size = obj:GetBoundingBox()
				local r = math.sqrt(size.X ^ 2 + size.Z ^ 2) / 2
				local x, z = cf.Position.X, cf.Position.Z
				local function hits(x1, x2, z1, z2)
					return x + r > x1 and x - r < x2 and z + r > z1 and z - r < z2
				end
				if hits(-244, -44, -424, -264) or hits(-40, 16, -368, -299) then
					obj:Destroy()
				end
			end
		end
	end
	castle:SetAttribute("CitadelRevision", "17.9")
end

local function auditCitadel(root, parent)
	local castle = assert(parent:FindFirstChild("Accessible royal citadel"))
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { castle }
	ray.RespectCanCollide = true
	local terrainRay = RaycastParams.new()
	terrainRay.FilterType = Enum.RaycastFilterType.Include
	terrainRay.FilterDescendantsInstances = { workspace.Terrain }
	terrainRay.IgnoreWater = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { root }
	local samples, issues = 0, 0
	local function sample(x, y, z, depth)
		samples += 1
		local hit = workspace:Raycast(Vector3.new(x, y + 0.25, z), Vector3.new(0, -0.65, 0), ray)
		local good = hit and math.abs(hit.Position.Y - y) < 0.08
		local ground =
			workspace:Raycast(Vector3.new(x, 132, z), Vector3.new(0, y - 132 + 0.12, 0), terrainRay)
		if ground then
			good = false
		end
		for _, obj in
			workspace:GetPartBoundsInBox(CFrame.new(x, y + 3.2, z), Vector3.new(3.8, 5.2, depth), overlap)
		do
			if obj.CanCollide then
				good = false
				break
			end
		end
		if not good then
			issues += 1
			if issues <= 12 then
				warn("[Origins17.9] Citadel route obstruction", x, y, z)
			end
		end
	end
	for x = -22, -10, 2 do
		sample(x, 0.5, -306, 3.8)
	end
	for i = 1, 45 do
		sample(-16, 0.5 + i * 0.5, -312 - (i - 0.5), 0.35)
	end
	for x = -32, -16, 2 do
		sample(x, 23, -361, 3.8)
	end
	for i = 1, 46 do
		sample(-32, 23 + i * 0.5, -357 + (i - 0.5), 0.35)
	end
	for x = -48, -30, 2 do
		sample(x, 46, -306, 3.8)
	end
	for x = -130, -54, 4 do
		sample(x, 46, -306, 3.8)
	end
	root:SetAttribute("CitadelRouteSamples", samples)
	root:SetAttribute("CitadelRouteObstructions", issues)
	local report =
		string.format("[Origins17.9] Citadel route: %d/%d samples clear", samples - issues, samples)
	if issues == 0 then
		print(report)
	else
		warn(report)
	end
end

local function market(root, parent)
	local m = folder(parent, "Reclaimed Lantern Market details")
	local street = root:FindFirstChild("Lantern Market")
	-- The vendor model, prompt anchor and stock remain exactly where they are.
	-- Replace only the old patchwork cloth panels with a supported pitched awning.
	if street then
		for _, p in street:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Patched market awning" then
				p:Destroy()
			end
		end
	end
	local x, z = 37, 42
	local function b(name, dx, y, dz, w, h, d, tint, mat, solid)
		return block(m, name, x + dx, y, z + dz, w, h, d, tint, mat, solid)
	end
	for _, dx in { -4.25, 4.25 } do
		b("Market roof ridge support", dx, 6.1, 0, 0.3, 1.1, 0.32, oak, Enum.Material.Wood, true)
		beam(
			m,
			"Market eave beam",
			Vector3.new(x + dx, 5.8, z - 3),
			Vector3.new(x + dx, 5.8, z + 3),
			0.34,
			0.34,
			oak,
			Enum.Material.Wood
		)
	end
	b("Market canopy ridge", 0, 6.65, 0, 9.8, 0.28, 0.34, oak, Enum.Material.Wood, true)
	for _, side in { -1, 1 } do
		for i = 0, 5 do
			local dx = -4.1 + i * 1.64
			part(
				m,
				"Weathered pitched canvas",
				CFrame.new(x + dx, 6.18, z + side * 1.58) * CFrame.Angles(side * 0.26, 0, 0),
				Vector3.new(1.67, 0.13, 3.42),
				if i % 3 == 0 then cloth else Color3.fromRGB(166, 133, 91),
				Enum.Material.Fabric,
				false
			)
			b("Canvas valance", dx, 5.48, side * 3.17, 1.62, 0.53, 0.13, cloth, Enum.Material.Fabric, false)
		end
	end
	-- Small stock on counter edges, never on the center interaction approach.
	for _, side in { -1, 1 } do
		b(
			"Wrapped supply bundle",
			side * 1.9,
			3.05,
			1.4,
			0.9,
			0.45,
			0.7,
			Color3.fromRGB(171, 150, 112),
			Enum.Material.Fabric,
			false
		)
		b("Bundle binding", side * 1.9, 3.29, 1.4, 0.10, 0.06, 0.72, oak, Enum.Material.Wood, false)
		b("Market storage crate", side * 3.6, 1.1, -2, 1.55, 1.05, 1.5, oak, Enum.Material.WoodPlanks, true)
		b("Market lantern hook", side * 4.25, 4.9, 2.8, 0.18, 0.18, 0.65, iron, Enum.Material.Metal, false)
		lantern(m, Vector3.new(x + side * 4.25, 4.45, z + 3.1))
	end
	-- Reclaimed forge workshop beside the existing world.villageForge marker (34,66).
	-- East-side furnace and rear shelter leave the marker's south approach open.
	block(m, "Forge stone hearth base", 40, 0.44, 64, 5.6, 0.88, 5.4, dark, Enum.Material.Cobblestone, true)
	block(m, "Forge furnace back", 40, 2.7, 62, 4.8, 4.3, 1.2, stone, Enum.Material.Cobblestone, true)
	for _, side in { -1, 1 } do
		block(
			m,
			"Forge furnace side",
			40 + side * 2.05,
			2.1,
			64,
			0.8,
			2.9,
			3.5,
			stone,
			Enum.Material.Cobblestone,
			true
		)
	end
	block(
		m,
		"Forge fire bed",
		40,
		1.05,
		64,
		3.5,
		0.24,
		2.8,
		Color3.fromRGB(241, 125, 50),
		Enum.Material.Neon,
		false
	)
	block(m, "Forge chimney hood", 40, 4.4, 63.5, 5.2, 1.2, 4.8, stone, Enum.Material.Cobblestone, true)
	block(m, "Forge chimney", 40, 7.2, 62.6, 2.1, 4.7, 2.1, dark, Enum.Material.Cobblestone, true)
	block(m, "Anvil stump", 38, 1.05, 69, 1.9, 2.1, 1.9, oak, Enum.Material.Wood, true)
	block(m, "Iron anvil", 38, 2.35, 69, 2.9, 0.6, 1.25, iron, Enum.Material.Metal, true)
	for _, dx in { -2.1, 2.1 } do
		block(m, "Forge shelter upright", 40 + dx, 3.1, 67, 0.4, 6.2, 0.4, oak, Enum.Material.Wood, true)
	end
	part(
		m,
		"Forge shelter roof",
		CFrame.new(40, 6.35, 67) * CFrame.Angles(0.18, 0, 0),
		Vector3.new(5.6, 0.32, 4.6),
		dark,
		Enum.Material.Slate,
		true
	)
	block(m, "Forge lantern bracket", 42.1, 5.96, 67.48, 0.2, 0.2, 0.96, iron, Enum.Material.Metal, false)
	lantern(m, Vector3.new(42.1, 5.52, 67.9))
end
-- Remove complete decorative trees, not individual branches or registered resources.
-- The narrow clearance strips match the current outer walls and external stair flights.
local function clearFortressVegetation(root)
	local function intersects(cf, size)
		local p = cf.Position
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local hx = (math.abs(r.X) * size.X + math.abs(u.X) * size.Y + math.abs(l.X) * size.Z) / 2
		local hz = (math.abs(r.Z) * size.X + math.abs(u.Z) * size.Y + math.abs(l.Z) * size.Z) / 2
		local hy = (math.abs(r.Y) * size.X + math.abs(u.Y) * size.Y + math.abs(l.Y) * size.Z) / 2
		if p.Y - hy > 32 or p.Y + hy < 0 then
			return false
		end
		local function overlap(x1, x2, z1, z2)
			return p.X + hx >= x1 and p.X - hx <= x2 and p.Z + hz >= z1 and p.Z - hz <= z2
		end
		return overlap(-190, -162, -234, 258)
			or overlap(162, 190, -234, 258)
			or overlap(-190, 190, -234, -206)
			or overlap(-190, 190, 230, 258)
			or overlap(-172, -152, -92, -27)
			or overlap(152, 172, -92, -27)
			or overlap(-172, -152, 144, 211)
			or overlap(152, 172, 144, 211)
			-- The new low gatehouses extend outward beyond the existing wall strips.
			or overlap(-24, 24, -264, -232)
			or overlap(-24, 24, 256, 288)
			or overlap(-220, -188, -9, 39)
			or overlap(188, 220, -9, 39)
			-- Remove decorative vegetation intersecting the new local moats only.
			or overlap(-32, 32, -296, -264)
			or overlap(-32, 32, 288, 320)
			or overlap(-240, -220, -8, 38)
			or overlap(220, 240, -8, 38)
			or moatOverlaps(p.X - hx, p.X + hx, p.Z - hz, p.Z + hz)
	end
	local count = 0
	for _, obj in root:GetDescendants() do
		if
			obj.Parent
			and obj:IsA("Model")
			and (obj.Name == "Silverleaf tree" or obj.Name == "Old meadow oak")
		then
			local cf, size = obj:GetBoundingBox()
			if intersects(cf, size) then
				obj:Destroy()
				count += 1
			end
		elseif
			obj.Parent
			and obj:IsA("BasePart")
			and (
				obj.Name == "Meadow grass blade"
				or obj.Name == "Wildflower stem"
				or obj.Name == "Meadow blossom"
				or obj.Name == "Pollen heart"
			)
		then
			if intersects(obj.CFrame, obj.Size) then
				obj:Destroy()
			end
		end
	end
	print("[Origins17.8.3-hotfix] Decorative trees cleared from outer defenses:", count)
end

-- Runtime evidence from the generated world, not just the source file.
local function auditFortress(root, defensesFolder)
	local towers, floors, treads, lamps, grassVoxels = 0, 0, 0, 0, 0
	for _, obj in defensesFolder:GetDescendants() do
		if obj:IsA("Folder") and obj:GetAttribute("FortressRevision") == "17.8.3.1" then
			towers += 1
			local floorPart = obj:FindFirstChild("Bastion ground flagstones")
			if floorPart and floorPart:IsA("BasePart") and floorPart.CanCollide then
				floors += 1
				local at = floorPart.Position
				local region = Region3.new(at + Vector3.new(-8, -4, -8), at + Vector3.new(8, 4, 8))
					:ExpandToGrid(4)
				local materials, occupancy = workspace.Terrain:ReadVoxels(region, 4)
				for i, column in ipairs(materials) do
					for j, row in ipairs(column) do
						for k, material in ipairs(row) do
							if material == Enum.Material.Grass and occupancy[i][j][k] > 0 then
								grassVoxels += 1
							end
						end
					end
				end
			end
			for _, child in obj:GetChildren() do
				if child.Name == "Internal stone stair tread" then
					treads += 1
				end
				if child.Name == "Bastion wall lantern" then
					lamps += 1
				end
			end
		end
	end
	root:SetAttribute("FortressRevision", "17.8.3.1")
	root:SetAttribute("FortressTowerCount", towers)
	root:SetAttribute("FortressStoneFloorCount", floors)
	root:SetAttribute("FortressGrassVoxelCount", grassVoxels)
	local report = string.format(
		"[Origins17.8.3.1] towers=%d floors=%d stairs=%d lamps=%d grassVoxels=%d",
		towers,
		floors,
		treads,
		lamps,
		grassVoxels
	)
	if towers == 20 and floors == 20 and treads == 960 and lamps == 60 and grassVoxels == 0 then
		print(report)
	else
		warn(report)
	end
end

-- [Origins17.8.3.6] Sample the actual floor and terrain independently after generation.
local function auditTowerFloors(root, defensesFolder)
	local total, clear = 0, 0
	local terrainParams = RaycastParams.new()
	terrainParams.FilterType = Enum.RaycastFilterType.Include
	terrainParams.FilterDescendantsInstances = { workspace.Terrain }
	local floorParams = RaycastParams.new()
	floorParams.FilterType = Enum.RaycastFilterType.Include
	for _, obj in defensesFolder:GetDescendants() do
		if obj:IsA("BasePart") and obj.Name == "Bastion ground flagstones" then
			total += 1
			floorParams.FilterDescendantsInstances = { obj }
			local top = obj.Position.Y + obj.Size.Y / 2
			local ok = obj.CanCollide and obj.CanQuery and math.abs(top - 0.5) < 0.01
			for _, dx in { -8, 0, 8 } do
				for _, dz in { -8, 0, 8 } do
					local start = Vector3.new(obj.Position.X + dx, top + 3, obj.Position.Z + dz)
					local down = Vector3.new(0, -12, 0)
					local slab = workspace:Raycast(start, down, floorParams)
					local terrain = workspace:Raycast(start, down, terrainParams)
					if
						not slab
						or slab.Instance ~= obj
						or math.abs(slab.Position.Y - top) > 0.05
						or (terrain and terrain.Position.Y >= top - 0.15)
					then
						ok = false
						warn(
							"[Origins17.8.3.6] Floor sample obstructed",
							obj.Position,
							dx,
							dz,
							if terrain then terrain.Position.Y else "no terrain hit"
						)
					end
				end
			end
			obj:SetAttribute("FloorSurfaceClear", ok)
			if ok then
				clear += 1
			end
		end
	end
	root:SetAttribute("FortressClearStoneFloors", clear)
	local report = string.format("[Origins17.8.3.6] Clear stone floors: %d/%d (expected 20)", clear, total)
	if clear == 20 and total == 20 then
		print(report)
	else
		warn(report)
	end
end

-- [Origins17.8.4] Inspect actual generated route geometry after all scenery is built.
local function auditBentGates(root, defensesFolder)
	local total, clear = 0, 0
	local overlaps = OverlapParams.new()
	overlaps.FilterType = Enum.RaycastFilterType.Include
	overlaps.FilterDescendantsInstances = { root }
	local terrainParams = RaycastParams.new()
	terrainParams.FilterType = Enum.RaycastFilterType.Include
	terrainParams.FilterDescendantsInstances = { workspace.Terrain }
	for _, gate in defensesFolder:GetChildren() do
		if gate:GetAttribute("GatehouseRevision") == "17.8.4" then
			total += 1
			local frame = gate:GetAttribute("GatehouseFrame")
			local floorParams = RaycastParams.new()
			floorParams.FilterType = Enum.RaycastFilterType.Include
			floorParams.FilterDescendantsInstances = { gate }
			local ok = true
			local function sample(x, z)
				local center = frame * CFrame.new(x, 3.65, z)
				for _, hit in workspace:GetPartBoundsInBox(center, Vector3.new(4.4, 6, 4.4), overlaps) do
					if hit.CanCollide then
						if ok then
							warn("[Origins17.8.4] Gate route obstruction", gate.Name, x, z, hit:GetFullName())
						end
						ok = false
					end
				end
				local start = frame:PointToWorldSpace(Vector3.new(x, 0.9, z))
				local floorHit = workspace:Raycast(start, Vector3.new(0, -6, 0), floorParams)
				local terrainHit =
					workspace:Raycast(start + Vector3.new(0, 5, 0), Vector3.new(0, -14, 0), terrainParams)
				if
					not floorHit
					or math.abs(floorHit.Position.Y - 0.5) > 0.08
					or (terrainHit and terrainHit.Position.Y >= 0.35)
				then
					if ok then
						warn("[Origins17.8.4] Gate floor obstruction", gate.Name, x, z)
					end
					ok = false
				end
			end
			-- Main road -> offset outer portal -> cross passage -> original inner arch.
			-- Include the branch into the accessible guardroom.
			for _, route in
				{
					{ { 0, 42 }, { -10, 42 }, { -10, 21 }, { 0, 21 }, { 0, -10 } },
					{ { 0, 21 }, { 12, 21 }, { 12, 30 } },
				}
			do
				for i = 1, #route - 1 do
					local a, b = route[i], route[i + 1]
					local steps = math.max(1, math.ceil(math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)))
					for j = 0, steps do
						local t = j / steps
						sample(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
					end
				end
			end
			gate:SetAttribute("GatehouseRouteClear", ok)
			if ok then
				clear += 1
			end
			print("[Origins17.8.4]", gate.Name, if ok then "CLEAR" else "BLOCKED")
		end
	end
	root:SetAttribute("BentGatehouseCount", total)
	root:SetAttribute("BentGatehouseClearCount", clear)
	local report =
		string.format("[Origins17.8.4] Bent gatehouse routes clear: %d/%d (expected 4)", clear, total)
	if total == 4 and clear == 4 then
		print(report)
	else
		warn(report)
	end
end

-- [Origins17.8.6] Inner ward: preserve the north road and leave the citadel ridge untouched.
local function buildInnerWard(root, group)
	local ward = folder(group, "Raised inner royal ward")
	local terrain = workspace.Terrain
	local function stoneBox(name, x1, x2, z1, z2, bottom, top, tint)
		return masonry(
			ward,
			name,
			(x1 + x2) / 2,
			(bottom + top) / 2,
			(z1 + z2) / 2,
			x2 - x1,
			top - bottom,
			z2 - z1,
			tint
		)
	end
	local function floor(name, x1, x2, z1, z2, y)
		return stoneBox(name, x1, x2, z1, z2, y - 1, y, trim)
	end
	local function rail(x1, z1, x2, z2, y, name)
		local a = Vector3.new(x1, y + 1.25, z1)
		local b = Vector3.new(x2, y + 1.25, z2)
		part(
			ward,
			name,
			CFrame.lookAt((a + b) / 2, b),
			Vector3.new(0.5, 2.5, (b - a).Magnitude),
			stone,
			Enum.Material.Cobblestone,
			true
		)
	end
	local function deck(x1, x2, z1, z2)
		stoneBox("Inner curtain masonry", x1, x2, z1, z2, -3, 43, stone)
		floor("Inner rampart deck", x1, x2, z1, z2, 44)
	end
	-- New stone street is at the established 0.5-stud tower threshold. It remains
	-- straight, open and at ground level between the two terraces.
	local roadRegion = Region3.new(Vector3.new(-8, -4, -204), Vector3.new(8, 4, -84))
	terrain:FillBlock(roadRegion.CFrame, roadRegion.Size, Enum.Material.Air)
	stoneBox("Inner ward paved royal road", -8, 8, -204, -84, -4, 0.5, trim)
	-- Four solid corner bastions serve as walkable lookouts (no false interior doors).
	for _, x in { -64, 64 } do
		for _, z in { -192, -96 } do
			deck(x - 8, x + 8, z - 8, z + 8)
		end
		deck(x - 6, x + 6, -184, -104)
	end
	-- Full 20-stud portals; bridges at the same height as the side walls.
	for _, z in { -192, -96 } do
		deck(-56, -10, z - 6, z + 6)
		deck(10, 56, z - 6, z + 6)
		stoneBox("Inner gate bridge lintel", -10, 10, z - 6, z + 6, 38, 43, stone)
		floor("Inner gate walkable bridge", -10, 10, z - 6, z + 6, 44)
		-- Fill the space above the arched opening without obstructing the ground road.
		stoneBox("Inner gate upper masonry", -10, 10, z - 6, z + 6, 20, 38, stone)
		for i = 0, 19 do
			local x = -10 + i + 0.5
			local edge = math.max(0, math.abs(x) - 0.5)
			local bottom = 9 + math.sqrt(math.max(0, 9.5 ^ 2 - edge ^ 2))
			stoneBox("Inner gate arch spandrel", x - 0.5, x + 0.5, z - 6, z + 6, bottom, 20, stone)
		end
		-- Decorative arch stones sit on the faces, clear of the central road.
		for _, side in { -1, 1 } do
			for i = 0, 10 do
				local angle = (i + 0.5) * math.pi / 11
				part(
					ward,
					"Inner gate arch stone",
					CFrame.new(9.5 * math.cos(angle), 9 + 9.5 * math.sin(angle), z + side * 6.12)
						* CFrame.Angles(0, 0, angle - math.pi / 2),
					Vector3.new(2.6, 1.5, 0.55),
					trim,
					Enum.Material.Limestone,
					false
				)
			end
			for _, x in { -10.6, 10.6 } do
				lantern(ward, Vector3.new(x, 6.7, z + side * 6.8), 12, 0.65)
			end
		end
	end
	-- Outer guards form a continuous ring, inner guards leave openings for the stair bridges.
	for _, z in { -197.35, -90.65 } do
		rail(-69.35, z, 69.35, z, 44, "Inner outer parapet")
		for i = -15, 15 do
			masonry(ward, "Inner wall merlon", i * 4.4, 47.15, z, 2.4, 1.3, 1.1, trim)
		end
	end
	for _, side in { -1, 1 } do
		local x = side * 69.35
		rail(x, -197.35, x, -90.65, 44, "Inner outer parapet")
		for i = 0, 23 do
			masonry(ward, "Inner wall merlon", x, 47.15, -194 + i * 4.4, 1.1, 1.3, 2.4, trim)
		end
		x = side * 58.65
		rail(x, -186.65, x, -177, 44, "Inner courtyard parapet")
		rail(x, -169.8, x, -101.35, 44, "Inner courtyard parapet")
	end
	for _, z in { -186.65, -101.35 } do
		rail(-58.65, z, 58.65, z, 44, "Inner courtyard parapet")
	end
	-- Raised courts and two-stage stairs. Shared local side coordinates keep both
	-- halves identical without moving the church, cave, moat or existing gatehouses.
	local function sideBox(side, name, a, b, z1, z2, bottom, top, tint)
		return stoneBox(
			name,
			math.min(side * a, side * b),
			math.max(side * a, side * b),
			z1,
			z2,
			bottom,
			top,
			tint
		)
	end
	for _, side in { -1, 1 } do
		sideBox(side, "Raised royal terrace", 28, 54, -178, -112, -3, 11, stone)
		sideBox(side, "Royal terrace flagstones", 28, 54, -178, -112, 11, 12, trim)
		-- Lower stair: starts at x=8.8, clear of the 16-stud north road.
		sideBox(side, "Terrace stair approach", 8, 8.8, -148, -140, -2, 0.5, trim)
		local x1, x2 = math.min(side * 8, side * 28), math.max(side * 8, side * 28)
		local pad = Region3.new(Vector3.new(x1, -4, -152), Vector3.new(x2, 4, -136))
		terrain:FillBlock(pad.CFrame, pad.Size, Enum.Material.Air)
		sideBox(side, "Terrace stair paved foundation", 8, 28, -152, -136, -4, 0.25, trim)
		for i = 1, 24 do
			local a = 8.8 + (i - 1) * 0.8
			sideBox(side, "Lower terrace stair tread", a, a + 0.82, -148, -140, -2, i * 0.5, stone)
		end
		for _, z in { -147.7, -140.3 } do
			local a = Vector3.new(side * 9.2, 1.9, z)
			local b = Vector3.new(side * 27.6, 13.4, z)
			part(
				ward,
				"Lower terrace stair rail",
				CFrame.lookAt((a + b) / 2, b),
				Vector3.new(0.36, 0.4, (b - a).Magnitude),
				oak,
				Enum.Material.Wood,
				true
			)
			for _, n in { 1, 5, 9, 13, 17, 21, 24 } do
				local x = side * (8.8 + (n - 0.5) * 0.8)
				masonry(ward, "Lower terrace rail post", x, n * 0.5 + 0.7, z, 0.3, 1.4, 0.3, dark)
			end
		end
		-- Terrace edge protection, with an opening at the arrival of the lower stairs.
		rail(side * 28.35, -178, side * 28.35, -148.5, 12, "Terrace balustrade")
		rail(side * 28.35, -139.5, side * 28.35, -112, 12, "Terrace balustrade")
		rail(side * 53.65, -178, side * 53.65, -112, 12, "Terrace balustrade")
		for _, z in { -177.65, -112.35 } do
			rail(side * 28.35, z, side * 53.65, z, 12, "Terrace balustrade")
		end
		-- Upper stair: 64 half-stud steps on top of terrace. Starts at Y=12,
		-- finishes at Y=44 (12 + 64*0.5).
		local x = side * 46
		for i = 1, 64 do
			local top = 12 + i * 0.5
			local z = -116 - (i - 0.5) * 0.85
			masonry(ward, "Upper ward stair tread", x, (12 + top) / 2, z, 8, top - 12, 0.87, stone)
		end
		for _, edge in { -1, 1 } do
			local rx = x + edge * 3.75
			local a = Vector3.new(rx, 13.9, -116.425)
			local b = Vector3.new(rx, 45.4, -169.975)
			part(
				ward,
				"Upper ward stair rail",
				CFrame.lookAt((a + b) / 2, b),
				Vector3.new(0.36, 0.7, (b - a).Magnitude),
				oak,
				Enum.Material.Wood,
				true
			)
			for _, n in { 1, 9, 17, 25, 33, 41, 49, 57, 64 } do
				masonry(
					ward,
					"Upper stair rail post",
					rx,
					12 + n * 0.5 + 0.75,
					-116 - (n - 0.5) * 0.85,
					0.32,
					1.5,
					0.32,
					dark
				)
			end
		end
		-- Deck ends at the inner parapet opening: no rail across the turn onto the wall.
		sideBox(side, "Upper ward stair bridge", 42, 58, -177, -170.4, 43, 44, trim)
		rail(side * 42.25, -176.75, side * 57.75, -176.75, 44, "Upper landing guard")
		rail(side * 42.25, -176.75, side * 42.25, -170.4, 44, "Upper landing guard")
		rail(side * 50.3, -170.65, side * 57.75, -170.65, 44, "Upper landing guard")
		-- Mount lights on terrace masonry, not in stair approaches.
		for _, z in { -160, -124 } do
			lantern(ward, Vector3.new(side * 27.4, 6.5, z), 12, 0.6)
		end
		-- Buttresses face the court; decoration stays outside the open road and stairs.
		for _, z in { -172, -156, -132, -116 } do
			sideBox(side, "Terrace masonry buttress", 26, 28, z - 1, z + 1, -1, 8, dark)
		end
	end
	-- Only decorative foliage from the existing landscape is cleared where new
	-- geometry stands. Registered resource models, quest markers and NPCs are untouched.
	local scenery = root:FindFirstChild("Living landscape")
	if scenery then
		local function overlaps(x1, x2, z1, z2)
			if z2 <= -204 or z1 >= -84 or x2 <= -74 or x1 >= 74 then
				return false
			end
			return (x2 > -8 and x1 < 8)
				or (z2 > -200 and z1 < -184)
				or (z2 > -104 and z1 < -88)
				or (x2 > 26 and x1 < 74)
				or (x2 > -74 and x1 < -26)
				or (z2 > -149 and z1 < -139)
		end
		for _, obj in scenery:GetDescendants() do
			if
				obj.Parent
				and obj:IsA("Model")
				and (obj.Name == "Silverleaf tree" or obj.Name == "Old meadow oak")
			then
				local cf, size = obj:GetBoundingBox()
				-- A conservative horizontal radius also covers rotated foliage.
				local r = math.sqrt(size.X ^ 2 + size.Z ^ 2) / 2
				if overlaps(cf.X - r, cf.X + r, cf.Z - r, cf.Z + r) then
					obj:Destroy()
				end
			elseif
				obj.Parent
				and obj:IsA("BasePart")
				and (
					obj.Name == "Meadow grass blade"
					or obj.Name == "Wildflower stem"
					or obj.Name == "Meadow blossom"
					or obj.Name == "Pollen heart"
				)
			then
				local p = obj.Position
				if overlaps(p.X - 1, p.X + 1, p.Z - 1, p.Z + 1) then
					obj:Destroy()
				end
			end
		end
	end
	-- Sample real floors and collision volumes. This is a diagnostic, not a
	-- substitute for player testing. It never stops generation on a failed sample.
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { root }
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { ward }
	ray.RespectCanCollide = true
	local terrainRay = RaycastParams.new()
	terrainRay.FilterType = Enum.RaycastFilterType.Include
	terrainRay.FilterDescendantsInstances = { terrain }
	terrainRay.IgnoreWater = true
	local samples, issues = 0, 0
	local function sample(x, y, z, width, depth)
		samples += 1
		local hit = workspace:Raycast(Vector3.new(x, y + 0.65, z), Vector3.new(0, -1.4, 0), ray)
		local good = hit and math.abs(hit.Position.Y - y) < 0.12
		local terrainHit = workspace:Raycast(Vector3.new(x, y + 5, z), Vector3.new(0, -5.1, 0), terrainRay)
		if terrainHit and terrainHit.Position.Y > y + 0.05 then
			good = false
		end
		for _, obstruction in
			workspace:GetPartBoundsInBox(CFrame.new(x, y + 3.5, z), Vector3.new(width, 5.4, depth), overlap)
		do
			if obstruction.CanCollide then
				good = false
				break
			end
		end
		if not good then
			issues += 1
			if issues <= 12 then
				warn("[Origins17.8.6] Inner ward sample obstruction", x, y, z)
			end
		end
	end
	for z = -202, -86, 4 do
		sample(0, 0.5, z, 4, 4)
	end
	for x = -64, 64, 4 do
		sample(x, 44, -192, 4, 4)
		sample(x, 44, -96, 4, 4)
	end
	for _, side in { -1, 1 } do
		for z = -192, -96, 4 do
			sample(side * 64, 44, z, 4, 4)
		end
		for i = 1, 24 do
			sample(side * (8.8 + (i - 0.5) * 0.8), i * 0.5, -144, 0.35, 3.6)
		end
		for i = 1, 64 do
			sample(side * 46, 12 + i * 0.5, -116 - (i - 0.5) * 0.85, 3.6, 0.35)
		end
		for a = 46, 64, 2 do
			sample(side * a, 44, -173.4, 3.6, 3.6)
		end
	end
	ward:SetAttribute("InnerWardRevision", "17.8.6")
	root:SetAttribute("InnerWardSamples", samples)
	root:SetAttribute("InnerWardObstructions", issues)
	local report =
		string.format("[Origins17.8.6] Inner ward clearance: %d/%d samples clear", samples - issues, samples)
	if issues == 0 then
		print(report)
	else
		warn(report)
	end
end

-- [Origins17.8.7] Non-colliding architectural details; never modify traversal geometry.
local function detailRoyalFortifications(root, group)
	local outer = assert(group:FindFirstChild("Fallen kingdom outer fortifications"))
	local ward = assert(group:FindFirstChild("Raised inner royal ward"))
	local moat = assert(outer:FindFirstChild("Connected perimeter moat"))
	local details = folder(group, "Weathered royal fortification details")
	local aged = Color3.fromRGB(89, 91, 83)
	local pale = Color3.fromRGB(158, 153, 137)
	local moss = Color3.fromRGB(62, 77, 52)
	local wet = Color3.fromRGB(57, 70, 66)
	local faded = Color3.fromRGB(94, 46, 42)
	local heraldry = Color3.fromRGB(167, 136, 79)
	local recolored, fixtures, banners, stains, accents = 0, 0, 0, 0, 0
	local function cosmetic(name, cf, size, tint, material)
		local p = part(details, name, cf, size, tint, material, false)
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.CastShadow = false
		return p
	end
	-- Spatially deterministic palette: no global Random state or geometry changes.
	local function variation(p)
		local v = p.Position
		return (math.noise(v.X * 0.075, v.Y * 0.11, v.Z * 0.075) + 1) / 2
	end
	local allowed = {
		["Thick curtain wall"] = true,
		["Battered wall foundation"] = true,
		["Receding masonry base"] = true,
		["Hollow bastion stone shell"] = true,
		["Bastion entrance side"] = true,
		["Bastion door lintel and wall"] = true,
		["Rampart edge parapet"] = true,
		["Lookout parapet"] = true,
		["Weathered merlon"] = true,
		["Bastion crown merlon"] = true,
		["Inner curtain masonry"] = true,
		["Inner wall merlon"] = true,
		["Inner outer parapet"] = true,
		["Inner courtyard parapet"] = true,
		["Terrace masonry buttress"] = true,
		["Gatehouse exterior side wall"] = true,
		["Offset entry masonry"] = true,
		["Gatehouse rear masonry"] = true,
		["Gate arch jamb"] = true,
		["Gate arch voussoir"] = true,
		["Inner gate arch spandrel"] = true,
		["Moat retaining wall"] = true,
		["Moat stepped coping"] = true,
	}
	for _, structure in { outer, ward } do
		for _, obj in structure:GetDescendants() do
			if obj:IsA("BasePart") and allowed[obj.Name] then
				local n = variation(obj)
				obj.Color = obj.Color:Lerp(if n < 0.48 then aged else pale, 0.12 + math.abs(n - 0.5) * 0.32)
				recolored += 1
			elseif obj:IsA("PointLight") then
				-- Keep the current number and placement of fixtures. Slightly soften
				-- the light color instead of adding more overlapping lamps.
				obj.Color = obj.Color:Lerp(Color3.fromRGB(224, 170, 112), 0.18)
				fixtures += 1
			end
		end
	end
	-- Wall-mounted, split-tail royal standards with raised heraldic insignia.
	-- Local positive Z faces out from the supporting masonry; no part touches a floor.
	local function standard(frame, width, height)
		local function p(name, x, y, z, w, h, d, c, mat)
			return cosmetic(name, frame * CFrame.new(x, y, z), Vector3.new(w, h, d), c, mat)
		end
		p(
			"Royal standard iron rod",
			0,
			height / 2 + 0.18,
			0.25,
			width + 0.85,
			0.16,
			0.16,
			iron,
			Enum.Material.Metal
		)
		p("Faded royal cloth", 0, 0, 0.19, width, height - 1.0, 0.12, faded, Enum.Material.Fabric)
		for _, side in { -1, 1 } do
			p(
				"Frayed standard tail",
				side * width * 0.27,
				-height / 2 + 0.15,
				0.19,
				width * 0.44,
				1.0 + side * 0.18,
				0.12,
				faded:Lerp(aged, 0.08 + side * 0.03),
				Enum.Material.Fabric
			)
			p(
				"Worn gold cloth edging",
				side * (width / 2 - 0.19),
				0,
				0.27,
				0.13,
				height - 1.1,
				0.035,
				heraldry,
				Enum.Material.Fabric
			)
			p(
				"Royal banner rod finial",
				side * (width / 2 + 0.42),
				height / 2 + 0.18,
				0.25,
				0.22,
				0.28,
				0.25,
				heraldry,
				Enum.Material.Metal
			)
		end
		-- Original symbolic emblem: a broken diamond above a vertical gold stem.
		cosmetic(
			"Royal fractured diamond",
			frame * CFrame.new(0, 0.8, 0.29) * CFrame.Angles(0, 0, math.pi / 4),
			Vector3.new(width * 0.38, width * 0.38, 0.035),
			heraldry,
			Enum.Material.Fabric
		)
		cosmetic(
			"Royal fractured diamond inset",
			frame * CFrame.new(0, 0.8, 0.32) * CFrame.Angles(0, 0, math.pi / 4),
			Vector3.new(width * 0.22, width * 0.22, 0.035),
			faded,
			Enum.Material.Fabric
		)
		p("Royal emblem stem", 0, -0.9, 0.29, 0.22, height * 0.30, 0.04, heraldry, Enum.Material.Fabric)
		banners += 1
	end
	-- Inner gate wings: actual front faces are Z=-198 and -90. The banners
	-- sit 34 studs away from the road, below the decks and above head height.
	for _, x in { -34, 34 } do
		standard(CFrame.new(x, 30, -198.04) * CFrame.Angles(0, math.pi, 0), 4.4, 8.4)
		standard(CFrame.new(x, 30, -89.96), 4.4, 8.4)
	end
	-- Bent gate front wall is local Z=36; X=9 is on the broad solid right wing,
	-- well clear of the offset doorway at X=-10. No new lights or floor props.
	for _, gate in outer:GetChildren() do
		if gate:GetAttribute("GatehouseRevision") == "17.8.4" then
			local frame = gate:GetAttribute("GatehouseFrame")
			if typeof(frame) == "CFrame" then
				standard(frame * CFrame.new(9, 8.9, 36.04), 2.7, 4.8)
			end
		end
	end
	-- Irregular stone repairs and fracture scars on the outer faces of the new
	-- ward. Thin inlays only, no missing structural masonry or collision changes.
	for _, face in { -1, 1 } do
		local z = if face < 0 then -198.055 else -89.945
		local yaw = if face < 0 then math.pi else 0
		for _, x in { -47, -21, 21, 47 } do
			local frame = CFrame.new(x, 18 + (math.abs(x) % 4), z) * CFrame.Angles(0, yaw, 0)
			for j = 1, 3 do
				local dx = (j - 2) * 1.35
				cosmetic(
					"Ancient repaired stone course",
					frame * CFrame.new(dx, j * 0.6, 0.02),
					Vector3.new(1.2 + j * 0.35, 0.48, 0.09),
					aged:Lerp(pale, j * 0.12),
					Enum.Material.Cobblestone
				)
				accents += 1
			end
			cosmetic(
				"Weathered fracture seam",
				frame * CFrame.new(0, -2, 0.03) * CFrame.Angles(0, 0, face * 0.37),
				Vector3.new(0.12, 3.4, 0.08),
				aged,
				Enum.Material.Slate
			)
			accents += 1
		end
	end
	-- Moat details follow the actual generated retaining walls. Only the exposed
	-- wet face gets waterline staining; don't decorate the coping or the stairs.
	for _, bank in moat:GetChildren() do
		if bank:IsA("BasePart") and bank.Name == "Moat retaining wall" then
			local v, s = bank.Position, bank.Size
			local alongZ = s.Z > s.X
			local length = if alongZ then s.Z else s.X
			local thickness = if alongZ then s.X else s.Z
			local count = math.min(8, math.max(1, math.floor(length / 12)))
			for _, side in { -1, 1 } do
				for i = 1, count do
					local along = -length / 2 + (i - 0.5) * length / count
					local normal = side * (thickness / 2 + 0.06)
					local x = v.X + (if alongZ then normal else along)
					local z = v.Z + (if alongZ then along else normal)
					local testX = x + (if alongZ then side * 0.8 else 0)
					local testZ = z + (if alongZ then 0 else side * 0.8)
					if z >= -240 and moatCell(math.floor(testX / 4) * 4, math.floor(testZ / 4) * 4) then
						local span = math.min(3.5, length / count * 0.52)
						local size = if alongZ
							then Vector3.new(0.12, 0.75, span)
							else Vector3.new(span, 0.75, 0.12)
						cosmetic(
							"Moat waterline weathering",
							CFrame.new(x, -3.8 + (i % 3) * 0.16, z),
							size,
							wet:Lerp(moss, (i % 4) * 0.12),
							Enum.Material.Slate
						)
						stains += 1
					end
				end
			end
		end
	end
	-- Audit every new cosmetic part. Existing collision, terrain and navigation
	-- are deliberately left unchanged. Do not assert and interrupt world startup.
	local count, unsafe = 0, 0
	for _, obj in details:GetChildren() do
		if obj:IsA("BasePart") then
			count += 1
			if obj.CanCollide or obj.CanQuery or obj.CanTouch then
				unsafe += 1
			end
		end
	end
	details:SetAttribute("RoyalDetailsRevision", "17.8.7")
	root:SetAttribute("RoyalDetailParts", count)
	root:SetAttribute("RoyalDetailUnsafeParts", unsafe)
	local report = string.format(
		"[Origins17.8.7] weathered=%d lights=%d banners=%d masonryAccents=%d waterline=%d detailParts=%d unsafe=%d",
		recolored,
		fixtures,
		banners,
		accents,
		stains,
		count,
		unsafe
	)
	if unsafe == 0 and banners == 8 and stains > 0 then
		print(report)
	else
		warn(report)
	end
end

-- [Origins17.12] Architectural atmosphere only. Preserve every collision surface.
local function detailCitadelEnvironment(root, group)
	local castle = assert(group:FindFirstChild("Accessible royal citadel"))
	local rooms = assert(castle:FindFirstChild("Explorable royal castle"))
	local below = assert(castle:FindFirstChild("Royal dungeon and ancestral crypt"))
	local details = folder(castle, "Citadel heritage and weathering details")
	local aged = Color3.fromRGB(81, 85, 78)
	local pale = Color3.fromRGB(153, 150, 136)
	local moss = Color3.fromRGB(66, 77, 54)
	local faded = Color3.fromRGB(91, 43, 45)
	local bronze = Color3.fromRGB(153, 119, 68)
	local darkInk = Color3.fromRGB(60, 63, 58)
	local weathered, accents, banners, tombs, signs, lights = 0, 0, 0, 0, 0, 0
	local function cosmetic(name, cf, size, shade, material)
		local p = part(details, name, cf, size, shade, material, false)
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.CastShadow = false
		return p
	end
	-- Limit color variation to walls and historic objects, not treads or floors.
	local palette = {
		["Citadel curtain wall"] = true,
		["Citadel guard tower outer side"] = true,
		["Citadel guard tower outer wall"] = true,
		["Citadel guard tower inner side"] = true,
		["Citadel tower crown merlon"] = true,
		["Citadel west foundation pier"] = true,
		["Citadel east foundation pier"] = true,
		["Citadel north foundation pier"] = true,
		["Citadel south foundation pier"] = true,
		["Royal hall north wall"] = true,
		["Royal hall south wall"] = true,
		["Royal hall entrance pier"] = true,
		["Royal chamber partition"] = true,
		["Dungeon crypt dividing wall"] = true,
		["Crypt east dividing wall"] = true,
		["Dungeon cell partition"] = true,
		["Royal sarcophagus base"] = true,
		["Royal sarcophagus carved lid"] = true,
		["Ancient throne high back"] = true,
	}
	local faces = {
		["Citadel curtain wall"] = true,
		["Citadel guard tower outer side"] = true,
		["Citadel guard tower outer wall"] = true,
		["Royal hall north wall"] = true,
		["Royal hall south wall"] = true,
		["Dungeon crypt dividing wall"] = true,
		["Crypt east dividing wall"] = true,
	}
	-- Snapshot descendants so newly created details are not processed twice.
	for _, obj in castle:GetDescendants() do
		if obj:IsA("BasePart") then
			if palette[obj.Name] then
				local v = obj.Position
				local n = (math.noise(v.X * 0.12, v.Y * 0.17, v.Z * 0.12) + 1) / 2
				obj.Color = obj.Color:Lerp(if n < 0.5 then aged else pale, 0.12 + math.abs(n - 0.5) * 0.35)
				weathered += 1
			end
			if faces[obj.Name] and obj.Size.Y >= 7 then
				-- Local face transforms: accents remain on actual solid wall parts,
				-- not imaginary wall runs across an opening.
				local alongX = obj.Size.X >= obj.Size.Z
				local span = if alongX then obj.Size.X else obj.Size.Z
				local thick = if alongX then obj.Size.Z else obj.Size.X
				if span >= 5 then
					for _, side in { -1, 1 } do
						local face = obj.CFrame
						if alongX then
							face *= CFrame.new(0, 0, side * (thick / 2 + 0.035))
						else
							face *= CFrame.new(side * (thick / 2 + 0.035), 0, 0) * CFrame.Angles(
								0,
								math.pi / 2,
								0
							)
						end
						local n = math.clamp(math.floor(span / 9), 1, 5)
						for i = 1, n do
							local x = -span / 2 + (i - 0.5) * span / n
							local y = -obj.Size.Y / 2 + 2.7 + (i % 3) * 0.55
							cosmetic(
								"Weathered masonry inset",
								face * CFrame.new(x, y, 0),
								Vector3.new(math.min(2.4, span / n * 0.6), 0.45, 0.06),
								aged,
								Enum.Material.Cobblestone
							)
							cosmetic(
								"Citadel moss-stained masonry",
								face * CFrame.new(x + 0.35, y - 0.65, 0),
								Vector3.new(math.min(1.4, span / n * 0.45), 0.7, 0.065),
								moss,
								Enum.Material.Slate
							)
							accents += 2
							-- Fine fractured seams, high on a solid face.
							if i % 2 == 1 then
								cosmetic(
									"Citadel old fracture seam",
									face * CFrame.new(x, 0.6, 0) * CFrame.Angles(0, 0, 0.34),
									Vector3.new(0.075, 1.65, 0.07),
									darkInk,
									Enum.Material.Slate
								)
								accents += 1
							end
						end
					end
				end
			elseif obj.Name == "Royal sarcophagus carved lid" then
				-- Original fractured-diamond insignia on the actual stone lid.
				local top = obj.CFrame * CFrame.new(0, obj.Size.Y / 2 + 0.025, 0)
				cosmetic(
					"Crypt royal burial seal",
					top * CFrame.Angles(0, math.pi / 4, 0),
					Vector3.new(0.9, 0.05, 0.9),
					bronze,
					Enum.Material.Metal
				)
				cosmetic(
					"Crypt burial seal inlay",
					top * CFrame.new(0, 0.035, 0) * CFrame.Angles(0, math.pi / 4, 0),
					Vector3.new(0.4, 0.025, 0.4),
					darkInk,
					Enum.Material.Slate
				)
				for _, z in { -1.5, 1.5 } do
					cosmetic(
						"Crypt carved inscription band",
						top * CFrame.new(0, 0, z),
						Vector3.new(2.25, 0.05, 0.12),
						aged,
						Enum.Material.Slate
					)
				end
				tombs += 1
			end
		elseif obj:IsA("PointLight") and (obj:IsDescendantOf(rooms) or obj:IsDescendantOf(below)) then
			-- Keep existing range and never reduce brightness. No new point lights.
			obj.Color = obj.Color:Lerp(Color3.fromRGB(255, 199, 126), 0.20)
			lights += 1
		end
	end
	-- Cloth standards are attached to the actual north/south tower exterior
	-- faces (Z=-338/-266) and hall walls; never cross an entry or stair lane.
	local function standard(x, y, z, side, width, height)
		local cf = CFrame.new(x, y, z)
		cosmetic(
			"Citadel faded royal standard",
			cf,
			Vector3.new(width, height, 0.10),
			faded,
			Enum.Material.Fabric
		)
		for _, edge in { -1, 1 } do
			cosmetic(
				"Royal standard stitched border",
				cf * CFrame.new(edge * (width / 2 - 0.12), 0, side * 0.065),
				Vector3.new(0.09, height - 0.18, 0.035),
				bronze,
				Enum.Material.Fabric
			)
		end
		cosmetic(
			"Royal standard fractured diamond",
			cf * CFrame.new(0, 0.15, side * 0.075) * CFrame.Angles(0, 0, math.pi / 4),
			Vector3.new(width * 0.34, width * 0.34, 0.04),
			bronze,
			Enum.Material.Metal
		)
		cosmetic(
			"Royal standard diamond split",
			cf * CFrame.new(0, 0.15, side * 0.105) * CFrame.Angles(0, 0, -0.25),
			Vector3.new(0.08, width * 0.55, 0.035),
			faded,
			Enum.Material.Fabric
		)
		cosmetic(
			"Royal standard hanging rod",
			cf * CFrame.new(0, height / 2 + 0.12, side * 0.06),
			Vector3.new(width + 0.5, 0.16, 0.16),
			oak,
			Enum.Material.Wood
		)
		banners += 1
	end
	for _, x in { -139, -61 } do
		standard(x, 55, -338.08, -1, 3.6, 6.2)
		standard(x, 55, -265.92, 1, 3.6, 6.2)
	end
	standard(-98, 54, -319.39, 1, 3.4, 5.2)
	standard(-98, 54, -292.61, -1, 3.4, 5.2)
	-- A physical lintel relief for each underground chamber. High on the
	-- southern face, not a new gate, signpost, or colliding interaction.
	for _, x in { -122, -101 } do
		local cf = CFrame.new(x, 42.25, -283.94)
		cosmetic(
			"Underground chamber carved plaque",
			cf,
			Vector3.new(2.8, 0.55, 0.10),
			aged,
			Enum.Material.Limestone
		)
		cosmetic(
			"Underground chamber bronze mark",
			cf * CFrame.new(0, 0, 0.07) * CFrame.Angles(0, 0, math.pi / 4),
			Vector3.new(0.29, 0.29, 0.045),
			bronze,
			Enum.Material.Metal
		)
		signs += 1
	end
	-- All newly generated objects must be excluded from physical interactions
	-- and queries, including existing route audits run after this function.
	local count, unsafe = 0, 0
	for _, obj in details:GetChildren() do
		if obj:IsA("BasePart") then
			count += 1
			if obj.CanCollide or obj.CanTouch or obj.CanQuery then
				unsafe += 1
			end
		end
	end
	details:SetAttribute("CitadelEnvironmentRevision", "17.12")
	root:SetAttribute("CitadelEnvironmentalDetailParts", count)
	root:SetAttribute("CitadelEnvironmentalUnsafeParts", unsafe)
	local report = string.format(
		"[Origins17.12] weathered=%d masonryAccents=%d banners=%d tombSeals=%d plaques=%d lanterns=%d details=%d unsafe=%d",
		weathered,
		accents,
		banners,
		tombs,
		signs,
		lights,
		count,
		unsafe
	)
	if
		unsafe == 0
		and weathered > 0
		and accents > 0
		and banners == 6
		and tombs == 6
		and signs == 2
		and lights > 0
	then
		print(report)
	else
		warn(report)
	end
end

-- [Origins18.1] Register ordinary enemies only after the citadel is built.
-- The existing guard spawning path handles combat, death and respawn.
local function registerCitadelEncounters(world, group)
	local castle = assert(group:FindFirstChild("Accessible royal citadel"))
	local floorRay = RaycastParams.new()
	floorRay.FilterType = Enum.RaycastFilterType.Include
	floorRay.FilterDescendantsInstances = { castle }
	floorRay.RespectCanCollide = true
	local terrainRay = RaycastParams.new()
	terrainRay.FilterType = Enum.RaycastFilterType.Include
	terrainRay.FilterDescendantsInstances = { workspace.Terrain }
	terrainRay.IgnoreWater = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { world.root }
	local encounters = {
		{ kind = "Fallen Royal Guard", x = -74, y = 46, z = -306 },
		{ kind = "Throne Hall Revenant", x = -98, y = 46, z = -306 },
		{ kind = "Dungeon Gaoler", x = -119, y = 35, z = -307 },
		{ kind = "Crypt Watcher", x = -101, y = 35, z = -307 },
	}
	local count = 0
	for _, site in encounters do
		local ground = Vector3.new(site.x, site.y, site.z)
		local hit = workspace:Raycast(ground + Vector3.new(0, 0.4, 0), Vector3.new(0, -0.8, 0), floorRay)
		local clear = hit ~= nil and math.abs(hit.Position.Y - site.y) < 0.12
		local rock = workspace:Raycast(ground + Vector3.new(0, 7.2, 0), Vector3.new(0, -7.1, 0), terrainRay)
		if rock then
			clear = false
		end
		for _, obj in
			workspace:GetPartBoundsInBox(
				CFrame.new(ground + Vector3.new(0, 3.65, 0)),
				Vector3.new(4.4, 7, 4.4),
				overlap
			)
		do
			if obj.CanCollide then
				clear = false
				break
			end
		end
		if clear then
			table.insert(world.guards, {
				position = ground + Vector3.new(0, 3.15, 0),
				kind = site.kind,
				citadel = true,
			})
			count += 1
		else
			warn("[Origins18.1] Skipped obstructed encounter:", site.kind, ground)
		end
	end
	world.root:SetAttribute("CitadelEncounterCount", count)
	local report = string.format("[Origins18.1] Citadel encounters registered: %d/%d", count, #encounters)
	if count == #encounters then
		print(report)
	else
		warn(report)
	end
end

-- [Origins18.2.5] Sample the real bridge/bypass/courtyard surface after building.
local function auditRoyalExpansion(root, group)
	local castle = assert(group:FindFirstChild("Accessible royal citadel"))
	local floorRay = RaycastParams.new()
	floorRay.FilterType = Enum.RaycastFilterType.Include
	floorRay.FilterDescendantsInstances = { castle }
	floorRay.RespectCanCollide = true
	local terrainRay = RaycastParams.new()
	terrainRay.FilterType = Enum.RaycastFilterType.Include
	terrainRay.FilterDescendantsInstances = { workspace.Terrain }
	terrainRay.IgnoreWater = true
	local overlaps = OverlapParams.new()
	overlaps.FilterType = Enum.RaycastFilterType.Include
	overlaps.FilterDescendantsInstances = { root }
	local samples, issues = 0, 0
	local function sample(x, z)
		samples += 1
		local point = Vector3.new(x, 46, z)
		local hit = workspace:Raycast(point + Vector3.new(0, 0.4, 0), Vector3.new(0, -0.8, 0), floorRay)
		local rock = workspace:Raycast(point + Vector3.new(0, 6, 0), Vector3.new(0, -5.85, 0), terrainRay)
		local good = hit ~= nil and math.abs(hit.Position.Y - 46) < 0.1 and not rock
		for _, obj in workspace:GetPartBoundsInBox(CFrame.new(x, 49.5, z), Vector3.new(4, 5.8, 4), overlaps) do
			if obj.CanCollide then
				good = false
				break
			end
		end
		if not good then
			issues += 1
			if issues <= 12 then
				warn("[Origins18.2.5] Expansion route obstruction", x, z)
			end
		end
	end
	for x = -40, -48, -4 do
		sample(x, -306)
	end
	for z = -306, -378, -4 do
		sample(-48, z)
	end
	for x = -48, -236, -4 do
		sample(x, -378)
	end
	for z = -378, -274, 4 do
		sample(-236, z)
	end
	for z = -306, -274, 4 do
		sample(-48, z)
	end
	root:SetAttribute("RoyalExpansionSamples", samples)
	root:SetAttribute("RoyalExpansionObstructions", issues)
	local report = string.format(
		"[Origins18.2.5] Expanded courtyard routes: %d/%d samples clear",
		samples - issues,
		samples
	)
	if issues == 0 then
		print(report)
	else
		warn(report)
	end
end

function Kingdom.build(world)
	local root = world.root
	local group = folder(root, "Ashen Hollow - Fallen Kingdom")
	-- Behind the existing cave, never over its chamber or approach.
	ridge(
		-164,
		-76,
		-220,
		-164,
		{ { -122, -169, 42, 46, 48 }, { -140, -194, 26, 29, 66 }, { -100, -196, 25, 27, 51 } },
		false
	)
	-- Northern peaks frame the citadel while leaving a wide central portal corridor.
	ridge(
		-172,
		-36,
		-352,
		-228,
		{ { -143, -305, 34, 42, 100 }, { -71, -310, 32, 35, 90 }, { -110, -282, 58, 49, 55 } },
		true
	)
	ridge(
		40,
		172,
		-352,
		-224,
		{ { 86, -300, 43, 47, 104 }, { 143, -272, 34, 44, 80 }, { 140, -326, 29, 25, 88 } },
		false
	)
	defenses(group)
	market(root, group)
	buildPerimeterMoat(root, assert(group:FindFirstChild("Fallen kingdom outer fortifications")))
	buildInnerWard(root, group)
	citadel(root, group)
	clearFortressVegetation(root)
	detailRoyalFortifications(root, group)
	detailCitadelEnvironment(root, group)
	auditCitadel(root, group)
	auditRoyalExpansion(root, group)
	registerCitadelEncounters(world, group)
	auditFortress(root, assert(group:FindFirstChild("Fallen kingdom outer fortifications")))
	auditTowerFloors(root, assert(group:FindFirstChild("Fallen kingdom outer fortifications")))
	local total, clear = 0, 0
	local fortifications = assert(group:FindFirstChild("Fallen kingdom outer fortifications"))
	auditBentGates(root, fortifications)
	auditGateMoats(root, fortifications)
	for _, obj in fortifications:GetChildren() do
		if obj:GetAttribute("RoofLaneClear") ~= nil then
			total += 1
			if obj:GetAttribute("RoofLaneClear") then
				clear += 1
			end
		end
	end
	local message = string.format("[Origins17.8.3.3] Clear central roof lanes: %d/%d towers", clear, total)
	if total == 20 and clear == 20 then
		print(message)
	else
		warn(message)
	end

	print("[Origins17.6] Fallen kingdom ridges, outer gates, ruined citadel and market generated")
end
return Kingdom
