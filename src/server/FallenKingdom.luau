-- Fallen Kingdom: scenery only. Existing gameplay targets remain in their original locations.
local Scenery = require(script.Parent.Scenery)
local Kingdom = {}
local stone = Color3.fromRGB(105, 107, 100)
local dark = Color3.fromRGB(70, 76, 76)
local trim = Color3.fromRGB(148, 143, 126)
local oak = Color3.fromRGB(91, 63, 43)
local iron = Color3.fromRGB(45, 48, 50)
local cloth = Color3.fromRGB(107, 57, 50)
local green = Color3.fromRGB(74, 92, 58)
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
local function wall(parent, a, b, seed, base, height)
	local len = (b - a).Magnitude
	local frame = CFrame.lookAt((a + b) / 2, b)
	local function p(name, x, y, z, w, h, d, tint, mat, solid)
		return part(parent, name, frame * CFrame.new(x, base + y, z), Vector3.new(w, h, d), tint, mat, solid)
	end
	-- Deep foundation prevents floating at voxel edges; no road is excavated.
	p("Curtain wall footing", 0, 0, 0, 7, 5, len, dark, Enum.Material.Cobblestone, true)
	p("Ancient curtain wall", 0, height / 2, 0, 5.4, height, len, stone, Enum.Material.Cobblestone, true)
	p("Wall upper stone course", 0, height - 0.5, 0, 6.2, 1.0, len, trim, Enum.Material.Limestone, true)
	local count = math.max(1, math.floor(len / 4))
	for i = 0, count - 1 do
		local z = -len / 2 + (i + 0.5) * len / count
		if (i + seed) % 9 ~= 0 then
			local h = if (i + seed) % 7 == 0 then 1.15 else 3.0
			p(
				"Weathered battlement",
				0,
				height + h / 2,
				z,
				5.6,
				h,
				math.min(2.45, len / count - 0.1),
				stone,
				Enum.Material.Cobblestone,
				true
			)
		end
	end
	-- Staggered facing stones and buttresses, avoiding thousands of tiny bricks.
	local bays = math.max(1, math.floor(len / 16))
	for i = 0, bays - 1 do
		local z = -len / 2 + (i + 0.5) * len / bays
		p("Curtain wall buttress", 0, 5.3, z, 7.1, 10.6, 2.3, dark, Enum.Material.Cobblestone, true)
		for _, side in { -1, 1 } do
			p(
				"Weathered masonry inset",
				side * 2.73,
				7 + (i % 3) * 3,
				z + 3,
				0.17,
				1.8,
				4.2,
				trim,
				Enum.Material.Cobblestone,
				false
			)
			if i % 2 == 0 then
				p(
					"Moss-stained stone",
					side * 2.82,
					2.5,
					z - 3,
					0.13,
					3.8,
					2.0,
					green,
					Enum.Material.Grass,
					false
				)
			end
		end
	end
end
local function tower(parent, at, size, height, seed)
	local function p(name, x, y, z, w, h, d, color, mat, solid)
		return part(
			parent,
			name,
			CFrame.new(at + Vector3.new(x, y, z)),
			Vector3.new(w, h, d),
			color,
			mat,
			solid
		)
	end
	p("Watchtower plinth", 0, 0, 0, size + 2, 4, size + 2, dark, Enum.Material.Cobblestone, true)
	p("Watchtower shaft", 0, height / 2, 0, size, height, size, stone, Enum.Material.Cobblestone, true)
	p(
		"Corbelled tower crown",
		0,
		height - 0.8,
		0,
		size + 2.0,
		2,
		size + 2.0,
		trim,
		Enum.Material.Cobblestone,
		true
	)
	for _, side in { -1, 1 } do
		for i = -1, 1 do
			if (i + seed + side) % 5 ~= 0 then
				p(
					"Tower merlon",
					i * size / 3,
					height + 1.45,
					side * (size / 2),
					2.65,
					3.2,
					2.6,
					stone,
					Enum.Material.Cobblestone,
					true
				)
			end
			if i == 0 then
				p(
					"Tower corner merlon",
					side * size / 2,
					height + 1.45,
					0,
					2.6,
					3.2,
					2.65,
					stone,
					Enum.Material.Cobblestone,
					true
				)
			end
		end
		for _, dy in { height * 0.43, height * 0.75 } do
			p(
				"Dark arrow slit",
				0,
				dy,
				side * (size / 2 + 0.04),
				0.56,
				3.2,
				0.12,
				iron,
				Enum.Material.Slate,
				false
			)
			p(
				"Dark arrow slit",
				side * (size / 2 + 0.04),
				dy,
				0,
				0.12,
				3.2,
				0.56,
				iron,
				Enum.Material.Slate,
				false
			)
		end
	end
end
-- Outer defenses: the royal citadel still uses the original wall/tower helpers.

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
			local railX = x + side * 2.75
			local a = frame:PointToWorldSpace(Vector3.new(railX, base + 1.65, start))
			local b = frame:PointToWorldSpace(Vector3.new(railX, base + 9.65, -start))
			part(
				room,
				"Stair handrail",
				CFrame.lookAt((a + b) / 2, b),
				Vector3.new(0.28, 0.4, (b - a).Magnitude),
				oak,
				Enum.Material.Wood,
				true
			)
			for i = 1, 4 do
				local n = (i - 1) * 4 + 1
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
	masonry(s, "Paved stair entrance", x, -0.375, footZ - 5, 10, 1.25, 10, trim)
	for i = 1, 48 do
		local top = i * 0.5
		masonry(
			s,
			"Stone stair tread",
			x,
			(top - 0.9) / 2,
			footZ + (i - 0.5) * run,
			8,
			top + 0.9,
			run + 0.02,
			stone
		)
	end
	-- 22-stud bridge spans from stair to existing 12-stud wall deck.
	masonry(s, "Connected stair landing", side * 166, 23.5, landingZ, 22, 1, 6, trim)
	masonry(s, "Landing end guard", side * 162.5, 25.35, landingZ + 2.65, 15, 2.7, 0.7, stone)
	masonry(s, "Landing inner guard", side * 155.35, 25.35, landingZ, 0.7, 2.7, 6, stone)
	for _, edge in { -1, 1 } do
		local a = Vector3.new(x + edge * 4.2, 1.8, footZ)
		local b = Vector3.new(x + edge * 4.2, 25.8, endZ)
		part(
			s,
			"Stone stair side rail",
			CFrame.lookAt((a + b) / 2, b),
			Vector3.new(0.65, 1.5, (b - a).Magnitude),
			trim,
			Enum.Material.Cobblestone,
			true
		)
		for i = 0, 6 do
			masonry(
				s,
				"Stair rail support",
				x + edge * 4.2,
				i * 3.75 + 0.85,
				footZ + i * 7.5 * run,
				0.65,
				1.7,
				0.65,
				stone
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

local function citadel(parent)
	local castle = folder(parent, "Ruined royal citadel - distant landmark")
	local x, z, y = -100, -286, 44
	block(castle, "Citadel stone foundation", x, y - 2, z, 72, 8, 52, dark, Enum.Material.Cobblestone, true)
	for _, side in { -1, 1 } do
		tower(castle, Vector3.new(x + side * 30, y + 2, z + 19), 13, 32, 3 + side)
		tower(castle, Vector3.new(x + side * 30, y + 2, z - 19), 13, 40, 5 + side)
		wall(
			castle,
			Vector3.new(x + side * 30, 0, z - 19),
			Vector3.new(x + side * 30, 0, z + 19),
			6,
			y + 2,
			16
		)
		wall(
			castle,
			Vector3.new(x + side * 30, 0, z + 19),
			Vector3.new(x + side * 13, 0, z + 19),
			4,
			y + 2,
			16
		)
	end
	wall(castle, Vector3.new(x - 30, 0, z - 19), Vector3.new(x + 30, 0, z - 19), 2, y + 2, 18)
	-- Broken royal hall: split shafts, open arched windows and missing roof.
	block(castle, "Ruined great hall plinth", x, y + 3, z - 7, 37, 2, 24, trim, Enum.Material.Limestone, true)
	for _, side in { -1, 1 } do
		block(
			castle,
			"Great hall broken side wall",
			x + side * 17,
			y + 12,
			z - 7,
			3.3,
			18,
			24,
			stone,
			Enum.Material.Cobblestone,
			true
		)
		for i = 0, 2 do
			local h = 22 + i * 4
			block(
				castle,
				"Royal hall window pier",
				x + side * (5 + i * 5.5),
				y + 4 + h / 2,
				z + 4,
				2.8,
				h,
				3.6,
				stone,
				Enum.Material.Cobblestone,
				true
			)
		end
		tower(castle, Vector3.new(x + side * 13, y + 4, z - 11), 9, 43 + side * 3, 4)
	end
	for i = 0, 12 do
		local a = (i + 0.5) * math.pi / 13
		part(
			castle,
			"Surviving royal arch",
			CFrame.new(x + 7.6 * math.cos(a), y + 21 + 11 * math.sin(a), z + 4)
				* CFrame.Angles(0, 0, a - math.pi / 2),
			Vector3.new(2.8, 2.25, 3.6),
			trim,
			Enum.Material.Limestone,
			true
		)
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
	citadel(group)
	market(root, group)
	clearFortressVegetation(root)
	auditFortress(root, assert(group:FindFirstChild("Fallen kingdom outer fortifications")))
	auditTowerFloors(root, assert(group:FindFirstChild("Fallen kingdom outer fortifications")))
	local total, clear = 0, 0
	local fortifications = assert(group:FindFirstChild("Fallen kingdom outer fortifications"))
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
