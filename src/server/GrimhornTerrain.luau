-- The Grimhorn valley uses a single continuous heightfield and excavated terrain water.
-- No player data, resource IDs or gameplay rules are defined in this module.
local Scenery = require(script.Parent.Scenery)
local RunService = game:GetService("RunService")
local Highlands = {}
Highlands.MineCenter = Vector3.new(116, 0, 656)

function Highlands.caveWidth(z: number): number
	return 16 + 2.5 * math.sin(z * 0.14 + 0.7) + 1.5 * math.cos(z * 0.08)
end
function Highlands.caveOffset(z: number): number
	return 3.1 * math.sin(z * 0.09)
end
local function riverCenter(z: number): number
	return -91 + 4 * math.sin((z - 574) / 27)
end
local function riverWidth(z: number): number
	local taper = math.clamp(math.min(z - 512, 820 - z) / 20, 0, 1)
	return (23 + 7 * (0.5 + 0.5 * math.sin(z * 0.035))) * taper
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function peak(
	x: number,
	z: number,
	cx: number,
	cz: number,
	sx: number,
	sz: number,
	height: number
): number
	return height * math.exp(-((x - cx) / sx) ^ 2 - ((z - cz) / sz) ^ 2)
end
local peaks = {
	{ -190, 553, 35, 54, 88 },
	{ -214, 622, 43, 48, 112 },
	{ -174, 698, 28, 47, 70 },
	{ -215, 782, 40, 67, 120 },
	{ 193, 553, 38, 42, 85 },
	{ 211, 620, 32, 49, 122 },
	{ 185, 703, 42, 43, 98 },
	{ 217, 796, 39, 55, 116 },
	{ -123, 848, 52, 42, 75 },
	{ -27, 860, 51, 34, 105 },
	{ 69, 850, 43, 37, 92 },
}
local function heightAt(x: number, z: number): number
	local edge = math.max(smooth((math.abs(x) - 135) / 51), smooth((z - 770) / 55))
	local ridge = 0
	for _, p in peaks do
		ridge = math.max(ridge, peak(x, z, p[1], p[2], p[3], p[4], p[5]))
	end
	local relief = math.noise(x / 17, z / 21, 0.43) * 12 + math.noise(x / 6, z / 9, 0.71) * 5
	local h = math.max(0, edge * (ridge + relief + 5))
	-- Keep the existing clan, farm, trails and resource layout flat. A separate rocky hill
	-- contains the new cave on the eastern side, beyond the pasture and former square mine.
	local c = Highlands.MineCenter
	local d = ((x - c.X - 5) / 36) ^ 2 + ((z - c.Z + 8) / 48) ^ 2
	local hill = math.max(0, 1 - d) ^ 0.72 * 39
	if hill > 0 then
		h = math.max(h, hill + math.noise(x / 10, z / 11, 0.21) * math.min(hill / 4, 3.8))
	end
	return math.clamp(h, 0, 128)
end
local function groundHeight(x: number, z: number, h: number): (number, boolean)
	local width = riverWidth(z)
	local distance = math.abs(x - riverCenter(z))
	if width > 0 and distance < width + 8 then
		local bank = smooth((width + 8 - distance) / 10)
		return -9 * bank, true
	end
	return h, false
end

function Highlands.build(world)
	local terrain = workspace.Terrain
	-- Chunked 4-stud WriteVoxels. The old Grimhorn terrain is overwritten only in this region;
	-- the connecting meadow north of Z=504 and every other homeland remain unchanged.
	for x0 = -240, 239, 48 do
		for z0 = 504, 887, 48 do
			local region = Region3.new(Vector3.new(x0, -16, z0), Vector3.new(x0 + 48, 136, z0 + 48))
			local materials, occupancy = terrain:ReadVoxels(region, 4)
			for ix = 1, 12 do
				local x = x0 + (ix - 0.5) * 4
				for iz = 1, 12 do
					local z = z0 + (iz - 0.5) * 4
					local height = heightAt(x, z)
					local bed, river = groundHeight(x, z, height)
					local c = Highlands.MineCenter
					local cz = z - c.Z
					local dx = x - c.X - Highlands.caveOffset(cz)
					local cave = cz >= -34 and cz <= 39 and math.abs(dx) < Highlands.caveWidth(cz) + 3
					-- Irregular barrel-like arch: wide lower chamber, curved top and varied height.
					local width = Highlands.caveWidth(cz)
					local roof = 17.5 + 2.5 * math.sin(cz * 0.13) + 1.1 * math.cos(cz * 0.31)
					local arch = roof * math.sqrt(math.max(0, 1 - (dx / width) ^ 2))
					local trail = math.abs(x) <= 8 and z < 770
					for iy = 1, 38 do
						local bottom = -16 + (iy - 1) * 4
						local fill = math.clamp((bed - bottom) / 4, 0, 1)
						local material = Enum.Material.Air
						if fill > 0 then
							material = if river
								then Enum.Material.Ground
								elseif height > 65 then Enum.Material.Rock
								elseif height > 24 then Enum.Material.Slate
								elseif trail or cave then Enum.Material.Ground
								else Enum.Material.Grass
							-- Patches of snow near the highest ridges, not solid white walls.
							if
								height > 80
								and bottom > height - 8
								and math.noise(x / 14, z / 19, 1.7) > -0.1
							then
								material = Enum.Material.Snow
							end
							if cave and bottom >= 0 then
								local open = math.clamp((arch - bottom) / 4, 0, 1)
								fill = math.max(0, fill - open)
								material = if fill > 0 then Enum.Material.Rock else Enum.Material.Air
							end
						elseif river and bottom < -0.8 and bed <= bottom then
							material = Enum.Material.Water
							fill = math.clamp((-0.8 - bottom) / 4, 0, 1)
						end
						materials[ix][iy][iz], occupancy[ix][iy][iz] = material, fill
					end
				end
			end
			terrain:WriteVoxels(region, 4, materials, occupancy)
			-- Bound temporary voxel allocation with small chunks.
			-- World.build finishes before GameService binds its gameplay prompts.
		end
	end
	local scenery = Instance.new("Folder")
	scenery.Name, scenery.Parent = "Grimhorn alpine landscape", world.root
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { terrain }
	ray.IgnoreWater = false
	local function surface(x, z)
		return workspace:Raycast(Vector3.new(x, 150, z), Vector3.new(0, -180, 0), ray)
	end
	local function pine(x, z, scale, seed)
		local hit = surface(x, z)
		if not hit or hit.Material == Enum.Material.Water or hit.Normal.Y < 0.62 then
			return
		end
		local at = hit.Position
		local model = Instance.new("Model")
		model.Name, model.Parent = "Highland mountain pine", scenery
		local height = 16 * scale
		local trunk = Scenery.part(
			model,
			"Pine trunk",
			Vector3.new(height, 1.05 * scale, 1.05 * scale),
			CFrame.new(at + Vector3.new(0, height / 2 - 0.35, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color3.fromRGB(81, 67, 49),
			Enum.Material.Wood,
			true,
			Enum.PartType.Cylinder
		)
		trunk.CastShadow = true
		-- Overlapping tapered tiers from wedge pairs, rather than spherical foliage.
		for tier = 1, 4 do
			local radius = (4.8 - tier * 0.68) * scale
			local y = (4 + tier * 2.5) * scale
			local h = (5.6 - tier * 0.24) * scale
			for j = 1, 4 do
				local angle = j * math.pi / 2 + seed * 0.17 + tier * 0.31
				local wedge = Instance.new("WedgePart")
				wedge.Name = "Pine bough"
				wedge.Size = Vector3.new(radius * 1.45, h, radius)
				wedge.CFrame = CFrame.new(at + Vector3.new(0, y, 0))
					* CFrame.Angles(0, angle, 0)
					* CFrame.new(0, 0, -radius * 0.43)
				wedge.Color = Color3.fromRGB(45 + tier * 7, 75 + tier * 6, 49 + tier * 4)
				wedge.Material = Enum.Material.LeafyGrass
				wedge.Anchored, wedge.CanCollide, wedge.CanQuery, wedge.CanTouch = true, false, false, false
				wedge.Parent = model
			end
		end
	end
	-- Pine clusters at the foothills, never in the village, resource grove, mine entrance or river.
	local random = Random.new(13271)
	for _, side in { -1, 1 } do
		for i = 1, 28 do
			local x = side * random:NextNumber(146, 192)
			local z = random:NextNumber(528, 820)
			pine(x, z, random:NextNumber(0.78, 1.24), i)
		end
	end
	for i = 1, 12 do
		pine(-139 + i * 22, 801 + math.sin(i * 2) * 10, 0.9 + (i % 3) * 0.13, i)
	end
	-- Discrete gravel and stone on dry banks, leaving the bridge, fishing pier and camp approaches clear.
	for i = 1, 18 do
		local z = 527 + i * 14
		local x = riverCenter(z) - riverWidth(z) - 8
		local hit = surface(x, z)
		if hit and hit.Material ~= Enum.Material.Water and math.abs(z - 574) > 9 then
			Scenery.rock(scenery, hit.Position, 0.65 + i % 3 * 0.25, i * 0.7)
		end
	end
	if RunService:IsStudio() then
		local sample = surface(riverCenter(585), 585)
		if not sample or sample.Material ~= Enum.Material.Water then
			warn("[WorldAudit] Grimhorn river water probe did not hit water")
		else
			print("[WorldAudit] Grimhorn river water probe passed")
		end
		local c = Highlands.MineCenter
		local caveRay = RaycastParams.new()
		caveRay.FilterType = Enum.RaycastFilterType.Include
		caveRay.FilterDescendantsInstances = { terrain }
		for _, z in { -23, -12, -1, 10, 26 } do
			local at = c + Vector3.new(Highlands.caveOffset(z), 3, z)
			local roof = workspace:Raycast(at, Vector3.new(0, 40, 0), caveRay)
			local floor = workspace:Raycast(at, Vector3.new(0, -12, 0), caveRay)
			if not floor or (roof and roof.Position.Y < 11) then
				warn("[WorldAudit] Grimhorn cavern clearance requires inspection at Z=" .. tostring(at.Z))
			end
		end
		for i = 1, 8 do
			local node = world.nodes["BarbarianOre" .. i]
			if node then
				local pos = node.part.Position
				local side = if i <= 4 then -1 else 1
				local start = pos - Vector3.new(side * 6, 0, 0)
				local hit = workspace:Raycast(start, pos - start, caveRay)
				if hit then
					warn("[WorldAudit] Grimhorn ore approach obstructed: " .. i)
				end
			else
				warn("[WorldAudit] Missing Grimhorn ore node: " .. i)
			end
		end
	end
end
return Highlands
