-- Final world placement pass. No changes to profiles, recipes or node IDs.
local Scenery = require(script.Parent.Scenery)
local HollowPlan = require(script.Parent.HollowPlan)
local RunService = game:GetService("RunService")
local Settlement = require(script.Parent.GrimhornSettlement)
local SiteGround = {}
local stone = Color3.fromRGB(104, 108, 104)
local trim = Color3.fromRGB(155, 158, 146)
local dark = Color3.fromRGB(76, 83, 81)
local dirt = Color3.fromRGB(110, 99, 77)

-- Protect actual built footprints from voxel interpolation and terrain grass.
-- A flush, embedded support surface replaces only the upper terrain within each footprint.
-- Coordinates are aligned to the four-stud voxel grid so the outside ground stays intact.
-- Update 17.4.1: native terrain on a common grade. Grass must be Terrain,
-- not a Grass-material BasePart, for Roblox's grass decoration to render.
-- Update 17.4.2: terrain density and structural foundations share one datum.
-- Solid site supports finish at Y=0.15. Keep the actual grass/ground surface
-- just below that datum, rather than assuming FillBlock's nominal top is its
-- smoothed collision surface. The same density is used for both materials.
local function writeGrade(x1, x2, z1, z2, material, top)
	local bottom, ceiling = -12, 8
	local region = Region3.new(Vector3.new(x1, bottom, z1), Vector3.new(x2, ceiling, z2))
	local nx, ny, nz = (x2 - x1) / 4, (ceiling - bottom) / 4, (z2 - z1) / 4
	local materials, occupancy = {}, {}
	for x = 1, nx do
		local mColumn, oColumn = {}, {}
		materials[x], occupancy[x] = mColumn, oColumn
		for y = 1, ny do
			local fill = math.clamp((top - (bottom + (y - 1) * 4)) / 4, 0, 1)
			mColumn[y] = table.create(nz, if fill > 0 then material else Enum.Material.Air)
			oColumn[y] = table.create(nz, fill)
		end
	end
	workspace.Terrain:WriteVoxels(region, 4, materials, occupancy)
end

local function gradeRay()
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { workspace.Terrain }
	ray.IgnoreWater = true
	return ray
end

local function gradeHeight(ray, x, z)
	local hit = workspace:Raycast(Vector3.new(x, 12, z), Vector3.new(0, -28, 0), ray)
	return if hit then hit.Position.Y else nil
end

local gradeTop = -2
local function calibrateGrade()
	-- This flat test patch is within the village meadow, well away from the
	-- pond and ditch. Restore its original voxels before the real grade pass.
	local terrain = workspace.Terrain
	local region = Region3.new(Vector3.new(-112, -12, 40), Vector3.new(-88, 8, 64))
	local oldMaterials, oldOccupancy = terrain:ReadVoxels(region, 4)
	local ray = gradeRay()
	local target = -0.12
	local low, high = -6, 0
	local best, bestError = -2, math.huge
	local ok, failure = pcall(function()
		for _ = 1, 8 do
			local candidate = (low + high) / 2
			writeGrade(-112, -88, 40, 64, Enum.Material.Ground, candidate)
			local actual = gradeHeight(ray, -100, 52)
			if actual then
				local err = math.abs(actual - target)
				if actual <= 0.04 and err < bestError then
					best, bestError = candidate, err
				end
				if actual > target then
					high = candidate
				else
					low = candidate
				end
			else
				low = candidate
			end
		end
	end)
	terrain:WriteVoxels(region, 4, oldMaterials, oldOccupancy)
	if ok and bestError < math.huge then
		gradeTop = best
		print(
			string.format(
				"[Origins17.4.2] Native ground grade calibrated: voxel top %.3f, measured error %.3f",
				gradeTop,
				bestError
			)
		)
	else
		gradeTop = -2
		warn(
			"[Origins17.4.2] Terrain calibration unavailable; using conservative density. "
				.. tostring(failure)
		)
	end
end

local function terrainGrade(x1, x2, z1, z2, material)
	writeGrade(x1, x2, z1, z2, material, gradeTop)
end

-- Measure the resulting terrain at building and road sites, not at elevated
-- floor parts. Reports deviations without modifying the player or structures.
local function auditVillageGrade()
	if not RunService:IsStudio() then
		return
	end
	local ray = gradeRay()
	local checked, issues = 0, 0
	local function probe(x, z, name)
		checked += 1
		local y = gradeHeight(ray, x, z)
		if not y or y > 0.12 or y < -0.8 then
			issues += 1
			warn(string.format("[Origins17.4.2] Grade deviation: %s at (%g,%g): %s", name, x, z, tostring(y)))
		end
	end
	for i, home in HollowPlan.Houses do
		probe(home[1], home[2], "Cottage " .. i)
	end
	probe(37, 42, "Mara stall")
	probe(HollowPlan.ChurchX, HollowPlan.ChurchZ + 58, "Church approach")
	probe(HollowPlan.ChurchX, HollowPlan.ChurchZ, "Church foundation")
	probe(-73, 106, "West residential road")
	probe(-100, 52, "Meadow")
	print(string.format("[Origins17.4.2] Village terrain probes: %d checked, %d warnings", checked, issues))
end

local function level(parent, name, x1, x2, z1, z2, material, color, keepTerrain)
	x1, z1 = math.floor(x1 / 4) * 4, math.floor(z1 / 4) * 4
	x2, z2 = math.ceil(x2 / 4) * 4, math.ceil(z2 / 4) * 4
	local x, z = (x1 + x2) / 2, (z1 + z2) / 2
	if keepTerrain then
		terrainGrade(x1, x2, z1, z2, material)
	else
		workspace.Terrain:FillBlock(CFrame.new(x, 2, z), Vector3.new(x2 - x1, 12, z2 - z1), Enum.Material.Air)
	end
	return Scenery.part(
		parent,
		name,
		Vector3.new(x2 - x1, 4.15, z2 - z1),
		CFrame.new(x, -1.925, z),
		color,
		material,
		true
	)
end

local function portal(parent, world, World, race, former)
	local pos = if race == "Barbarian"
		then Settlement.GateCenter
		else Vector3.new(former.Position.X, 0, former.Position.Z)
	local front = if race == "Barbarian" then Vector3.new(0, 0, 1) else Vector3.new(0, 0, -1)
	local frame = CFrame.lookAt(pos, pos + front)
	local group = Instance.new("Model")
	group.Name, group.Parent = race .. " Return Gate", parent
	former:Destroy()
	if race == "Barbarian" then
		Settlement.gatePlaza(group, pos)
	end
	local function block(name, offset, size, shade, material, solid, rotation)
		return Scenery.part(
			group,
			name,
			size,
			frame * CFrame.new(offset) * (rotation or CFrame.identity),
			shade,
			material,
			solid
		)
	end
	block(
		"Return gate foundation",
		Vector3.new(0, 0.23, 0),
		Vector3.new(12.0, 0.46, 7.8),
		dark,
		Enum.Material.Slate,
		true
	)
	for i = 1, 3 do
		local rise = i * 0.15
		block(
			"Return gate step",
			Vector3.new(0, rise / 2, -6.3 + i * 0.78),
			Vector3.new(7.7, rise, 0.82),
			trim,
			Enum.Material.Slate,
			true
		)
	end
	for _, side in { -1, 1 } do
		local x = side * 4.05
		block(
			"Return gate plinth",
			Vector3.new(x, 0.8, 0),
			Vector3.new(2.8, 0.68, 2.8),
			trim,
			Enum.Material.Slate,
			true
		)
		block(
			"Return gate pier",
			Vector3.new(x, 3.65, 0),
			Vector3.new(2.25, 5.1, 2.3),
			stone,
			Enum.Material.Cobblestone,
			true
		)
		block(
			"Return gate capital",
			Vector3.new(x, 6.32, 0),
			Vector3.new(2.7, 0.45, 2.7),
			trim,
			Enum.Material.Slate,
			true
		)
		for i = 1, 3 do
			block(
				"Masonry joint",
				Vector3.new(x, 1.35 + i * 1.12, -1.16),
				Vector3.new(2.25, 0.06, 0.06),
				dark,
				Enum.Material.Slate,
				false
			)
		end
		block(
			"Return lantern pedestal",
			Vector3.new(side * 5.35, 0.82, -2.8),
			Vector3.new(1.1, 1.64, 1.1),
			dark,
			Enum.Material.Slate,
			true
		)
		local flame = block(
			"Return gate lantern",
			Vector3.new(side * 5.35, 1.9, -2.8),
			Vector3.new(0.55, 0.6, 0.55),
			Color3.fromRGB(136, 221, 201),
			Enum.Material.Neon,
			false
		)
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range, light.Parent = flame.Color, 1.2, 15, flame
	end
	for i = 0, 12 do
		local a = i * math.pi / 12
		block(
			if i == 6 then "Return gate keystone" else "Return gate arch stone",
			Vector3.new(math.cos(a) * 4.05, 6.5 + math.sin(a) * 4.05, 0),
			Vector3.new(1.19, if i == 6 then 1.5 else 1.1, 2.25),
			if i % 3 == 0 then trim else stone,
			Enum.Material.Cobblestone,
			true,
			CFrame.Angles(0, 0, a - math.pi / 2)
		)
	end
	-- Decorative portal membrane cannot block movement or line-of-sight validation.
	local veil = block(
		"Waygate veil",
		Vector3.new(0, 3.6, 0.1),
		Vector3.new(5.3, 5.8, 0.10),
		Color3.fromRGB(85, 177, 170),
		Enum.Material.ForceField,
		false
	)
	veil.Transparency = 0.76
	local seal = block(
		"Return gate rune",
		Vector3.new(0, 10.47, -1.26),
		Vector3.new(0.76, 0.76, 0.13),
		Color3.fromRGB(133, 229, 204),
		Enum.Material.Neon,
		false,
		CFrame.Angles(0, 0, math.pi / 4)
	)
	seal.CastShadow = false
	-- The old solid block was the prompt target; terrain or masonry could occlude its center.
	-- Use an unobstructed point ahead of the arch, retaining the existing server range/LOS checks.
	local anchor = block(
		"Return to Ashen Hollow",
		Vector3.new(0, 3.0, -3.0),
		Vector3.new(1, 1, 1),
		trim,
		Enum.Material.Slate,
		false
	)
	anchor.Transparency = 1
	World.label(anchor, "RETURN TO ASHEN HOLLOW")
	world.returnPads[race] = anchor
	world.returnApproaches[race] = (frame * CFrame.new(0, 3.0, -7.1)).Position
end

local function audit(world)
	if not RunService:IsStudio() then
		return
	end
	local terrain = workspace.Terrain
	local checked, issues = 0, 0
	local function target(part, name)
		if not part then
			return
		end
		checked += 1

		local pos = part.Position
		local cell = Region3.new(pos - Vector3.new(0.02, 0.02, 0.02), pos + Vector3.new(0.02, 0.02, 0.02))
			:ExpandToGrid(4)
		local materials, occupancy = terrain:ReadVoxels(cell, 4)
		local at = cell.CFrame.Position - cell.Size / 2
		local ix = math.floor((pos.X - at.X) / 4) + 1
		local iy = math.floor((pos.Y - at.Y) / 4) + 1
		local iz = math.floor((pos.Z - at.Z) / 4) + 1
		local material = materials[ix][iy][iz]
		if
			material ~= Enum.Material.Air
			and material ~= Enum.Material.Water
			and occupancy[ix][iy][iz] > 0.85
		then
			issues += 1
			warn("[WorldAudit] Target is in a mostly solid terrain voxel: " .. name)
		end
	end
	target(world.altar, "Altar of Origins")
	target(world.originGate, "Ancestral Gate")
	target(world.villageForge, "Hollow Forge")
	target(world.merchant, "Lantern Market merchant")
	target(world.portal, "First Fracture entry")
	target(world.exit, "First Fracture exit")
	for race, part in world.returnPads do
		target(part, race .. " return gate")
	end
	for race, part in world.mentors do
		target(part, race .. " mentor")
	end
	for race, part in world.forges do
		target(part, race .. " forge")
	end
	for i, part in world.rests do
		target(part, "Rest station " .. i)
	end
	for id, node in world.nodes do
		target(node.part, "Resource " .. id)
	end
	for i, clue in world.clues do
		target(clue.part, "Inscription " .. i)
	end
	for _, key in { "seed", "field", "watch", "dock", "trough", "stable", "hearth", "refinery", "gate" } do
		target(world.highlands[key], "Grimhorn " .. key)
	end
	for i, site in world.highlands.campSites do
		target(site, "Grimhorn camp " .. i)
	end
	for region, realm in world.darkHomelands do
		for _, key in { "route", "record", "still" } do
			target(realm[key], region .. " " .. key)
		end
	end
	local function approach(part, at, name)
		checked += 1
		local ray = RaycastParams.new()
		ray.FilterType = Enum.RaycastFilterType.Exclude
		ray.FilterDescendantsInstances = { part }
		ray.IgnoreWater = true
		local hit = workspace:Raycast(at, part.Position - at, ray)
		if hit then
			issues += 1
			warn("[WorldAudit] Blocked approach: " .. name .. " by " .. hit.Instance:GetFullName())
		end
	end
	for race, part in world.returnPads do
		approach(part, world.returnApproaches[race], race .. " return gate")
	end
	approach(world.altar, world.altar.Position + Vector3.new(0, 0, 5), "Altar of Origins")
	approach(world.originGate, world.originGate.Position + Vector3.new(0, 0, 5), "Ancestral Gate")
	print(
		string.format(
			"[WorldAudit] %d placement / approach probes; %d warning(s). Studio traversal still required.",
			checked,
			issues
		)
	)
end

function SiteGround.build(world, World)
	calibrateGrade()
	-- Grid-aligned local terrain at the new church site and lane. The precinct
	-- is outside the normal village scan; do not excavate the moat or pond.
	terrainGrade(-384, -288, 76, 236, Enum.Material.Ground)
	terrainGrade(-280, -264, 12, 236, Enum.Material.Ground)
	terrainGrade(-336, -264, 220, 236, Enum.Material.Ground)
	local parent = Instance.new("Folder")
	parent.Name, parent.Parent = "Protected site foundations", world.root
	-- Built footprints only. Do not fill the defensive ditch, ponds, open meadows or rivers.
	-- These pads end at Y=0.15, below the original slabs, tiles and raised floors.
	local sites = {
		{ "Former church royal approach", -8, 8, -92, 84 },
		{ "Central crossroad", -58, 48, 8, 22 },
		{ "Chapel and front stair support", -70, -46, -32, 8 },
		{ "Market approach", 28, 48, 36, 52 },
		{ "Forge and cart approach", 12, 40, 60, 76 },
		{ "Mara house support", 52, 72, 48, 68 },
		{ "Watch house support", 96, 128, -60, -32 },
		{ "Blackridge cavern floor support", -140, -94, -148, -92 },
		{ "Grimhorn longhouse support", 4, 44, 540, 572 },
		{ "Grimhorn oat barn", -40, -16, 520, 544 },
		{ "Grimhorn upper oat fields", -40, -8, 544, 572 },
		{ "Grimhorn lower oat field", -24, -8, 576, 604 },
		{ "Grimhorn gate stair landing", -8, 8, 524, 536 },
		{ "Grimhorn north sleeping lodges", 58, 118, 520, 550 },
		{ "Grimhorn communal yard", 72, 100, 548, 560 },
		{ "Grimhorn arrival support", -16, 12, 520, 552 },
		{ "Grimhorn stable support", 44, 72, 560, 584 },
		{ "Grimhorn upper camp approach", -40, -32, 604, 616 },
		{ "Grimhorn lower camp approach", -40, -28, 640, 652 },

		{ "Irondeep mine and lower gallery support", 292, 324, -108, -12 },

		{ "Irondeep outdoor return landing", 252, 268, 32, 48 },
		{ "Grimhorn vendor row support", 8, 24, 580, 624 },
	}
	-- Union the grid footprints first so intersecting foundations never produce coplanar faces.
	local cells = {}
	local function reserve(x1, x2, z1, z2)
		for z = math.floor(z1 / 4), math.ceil(z2 / 4) - 1 do
			cells[z] = cells[z] or {}
			for x = math.floor(x1 / 4), math.ceil(x2 / 4) - 1 do
				cells[z][x] = "ground"
			end
		end
	end
	for _, site in sites do
		reserve(site[2], site[3], site[4], site[5])
	end

	-- A shared plan keeps the real streets and house footprints clear of voxel grass.
	for _, home in HollowPlan.Houses do
		local x1, x2, z1, z2 = HollowPlan.houseBounds(home)
		reserve(x1, x2, z1, z2)
	end
	for _, street in HollowPlan.Roads do
		local w = street[5] / 2
		-- The watch path begins east of the ditch; none of these streets spans its opening.
		reserve(
			math.min(street[1], street[3]) - w,
			math.max(street[1], street[3]) + w,
			math.min(street[2], street[4]) - w,
			math.max(street[2], street[4]) + w
		)
	end
	reserve(-8, 8, 80, 228)
	reserve(-8, 8, -192, -88)
	-- The plaza is circular, but its flush ground support also covers the three stair approaches.
	reserve(HollowPlan.PlazaX - 34, HollowPlan.PlazaX + 34, HollowPlan.PlazaZ - 34, HollowPlan.PlazaZ + 34)

	-- Protect the four arterial road surfaces from terrain grass. These are
	-- the actual World.build road extents from Update 17.4, plus the old north
	-- route. Reserve only the road widths; leave adjacent meadow as grass.
	reserve(-290, -58, 7.5, 22.5)
	reserve(48, 290, 7.5, 22.5)
	reserve(-7, 7, -190, -92)
	-- Existing site/road cells retain their flush support, but no longer
	-- excavate an air trench in this surface zone. Other cells stay native grass.
	local function meadow(x1, x2, z1, z2)
		for z = math.floor(z1 / 4), math.ceil(z2 / 4) - 1 do
			cells[z] = cells[z] or {}
			for x = math.floor(x1 / 4), math.ceil(x2 / 4) - 1 do
				-- Keep the same exclusions used by 17.4 for the defensive ditch
				-- and the irregular east pond. No fill is applied to these cells.
				local ditch = x >= 17 and x < 22 and z >= -15 and z < -2
				local pond = x >= 22 and z >= 20 and z < 36
				if not ditch and not pond then
					cells[z][x] = if cells[z][x] == "ground" or cells[z][x] == "villageGround"
						then "villageGround"
						else "grass"
				end
			end
		end
	end
	meadow(-120, 144, -92, 228)
	meadow(-292, -120, 4, 28)
	meadow(144, 292, 4, 28)
	meadow(-12, 12, -192, -92)
	local grassCells, gradeCells = 0, 0

	reserve(-92, -86, -36, 12)
	reserve(-100, -96, -32, 0)
	reserve(-80, -76, -32, 0)
	reserve(-96, -82, -48, -34)
	-- Reclassify these new reserves inside the already graded meadow, rather than excavating.
	for z = math.floor(-48 / 4), math.ceil(12 / 4) - 1 do
		for x = math.floor(-104 / 4), math.ceil(-74 / 4) - 1 do
			if cells[z] and cells[z][x] == "ground" then
				cells[z][x] = "villageGround"
			end
		end
	end
	-- Coalesce only adjacent cells with the same surface material.
	for z = -40, 180 do
		for x = -90, 90 do
			if cells[z] and cells[z][x] then
				local surface = cells[z][x]
				local endX, endZ = x + 1, z + 1
				while cells[z][endX] == surface do
					endX += 1
				end
				while cells[endZ] do
					local full = true
					for cx = x, endX - 1 do
						if cells[endZ][cx] ~= surface then
							full = false
							break
						end
					end
					if not full then
						break
					end
					endZ += 1
				end
				for cz = z, endZ - 1 do
					for cx = x, endX - 1 do
						cells[cz][cx] = nil
					end
				end
				if surface == "grass" then
					-- Restore native grass in the entire rectangle. No BasePart
					-- covers the grass and no neighboring voids are carved.
					terrainGrade(x * 4, endX * 4, z * 4, endZ * 4, Enum.Material.Grass)
					grassCells += (endX - x) * (endZ - z)
				else
					local village = surface == "villageGround"
					level(
						parent,
						"Flush site support",
						x * 4,
						endX * 4,
						z * 4,
						endZ * 4,
						Enum.Material.Ground,
						dirt,
						village
					)
					if village then
						gradeCells += (endX - x) * (endZ - z)
					end
				end
			end
		end
	end
	print(
		string.format(
			"[Origins17.4.1] Native grass restored: %d cells; level protected road/site cells: %d",
			grassCells,
			gradeCells
		)
	)
	-- [Origins18.2.2] Remote woodland grade and disjoint protected pads.
	terrainGrade(-504, -284, -10160, -9904, Enum.Material.Grass)
	level(parent, "Sylvaris remote site support", -388, -372, -10108, -9952, Enum.Material.Ground, dirt, true)
	level(
		parent,
		"Sylvaris remote site support",
		-352,
		-324,
		-10072,
		-10024,
		Enum.Material.Ground,
		dirt,
		true
	)
	level(
		parent,
		"Sylvaris remote site support",
		-372,
		-332,
		-10024,
		-10016,
		Enum.Material.Ground,
		dirt,
		true
	)
	level(parent, "Sylvaris remote site support", -400, -388, -9988, -9952, Enum.Material.Ground, dirt, true)
	level(parent, "Sylvaris remote site support", -372, -360, -9988, -9952, Enum.Material.Ground, dirt, true)
	level(parent, "Sylvaris remote site support", -424, -400, -9980, -9972, Enum.Material.Ground, dirt, true)
	auditVillageGrade()
	-- The old rectangular return blocks are now arches in all five regions.
	local gates = Instance.new("Folder")
	gates.Name, gates.Parent = "Homeland return gates", world.root
	world.returnApproaches = {}
	for race, former in world.returnPads do
		portal(gates, world, World, race, former)
	end
	-- Arrive outdoors on the original waygate footpath, never in the raised church.
	world.hollowReturn = Vector3.new(HollowPlan.PlazaX, HollowPlan.PlazaHeight + 3.5, HollowPlan.PlazaZ + 13)
	world.hollowReturnFacing = Vector3.new(0, 0, -1)
	audit(world)
end
return SiteGround
