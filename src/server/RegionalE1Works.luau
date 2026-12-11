local Build = require(script.Parent.CityBuildKit)
local Plan = require(script.Parent.RegionalE1Plan)
local Profile = require(script.Parent.RegionalTerrainProfile)
local TerrainWriter = require(script.Parent.RegionalTerrainWriter)
local Works = {}

local identity = CFrame.identity
local hardwood = Color3.fromRGB(96, 72, 51)
local timber = Enum.Material.Wood
local stone = Color3.fromRGB(124, 121, 111)

local function furthestSouth(part)
	local basis, half = part.CFrame, part.Size / 2
	return basis.Z
		+ math.abs(basis.RightVector.Z) * half.X
		+ math.abs(basis.UpVector.Z) * half.Y
		+ math.abs(basis.LookVector.Z) * half.Z
end

function Works.protect(city, fortress)
	local verified = 0
	for _, root in { city, fortress } do
		for _, item in root:GetDescendants() do
			if item:IsA("BasePart") and (item.CanCollide or item.CanQuery or item.Transparency < 1) then
				assert(
					furthestSouth(item) <= Plan.Join.z + 0.01,
					"E1 overlaps accepted geometry: " .. item:GetFullName()
				)
				verified += 1
			end
		end
	end
	return verified
end

local function crossings(parent, field)
	local group = Build.model(parent, "South road and river crossing")
	local join, bridge = Plan.Join, Plan.Bridge
	Build.slab(
		group,
		identity,
		"Croft seam wearing surface",
		join.x - join.width / 2,
		join.x + join.width / 2,
		join.z,
		join.apronEnd,
		join.y,
		0.32,
		Color3.fromRGB(142, 123, 93),
		Enum.Material.Ground
	)

	local half = bridge.width / 2
	local left, right = bridge.x - half, bridge.x + half
	for _, z in { bridge.z1 + 4.4, bridge.z2 - 4.4 } do
		local foot = math.min(field.column(bridge.x, z).height - 0.85, bridge.y - 1.1)
		Build.box(
			group,
			identity,
			"Bridge masonry abutment",
			bridge.x,
			(foot + bridge.y - 0.34) / 2,
			z,
			bridge.width - 1,
			bridge.y - 0.34 - foot,
			4.1,
			stone,
			Enum.Material.Cobblestone
		)
	end
	for _, z in { 946.5, 976.5 } do
		for _, offset in { -5.6, 5.6 } do
			local x = bridge.x + offset
			local foot = field.column(x, z).height - 0.9
			local top = bridge.y - 0.85
			Build.box(
				group,
				identity,
				"River pier footing",
				x,
				foot + 0.9,
				z,
				4.1,
				1.8,
				4.6,
				stone,
				Enum.Material.Cobblestone
			)
			Build.box(
				group,
				identity,
				"Stone river pier",
				x,
				(foot + top) / 2,
				z,
				2.9,
				top - foot,
				3.35,
				stone,
				Enum.Material.Limestone
			)
		end
		Build.box(
			group,
			identity,
			"Bridge bearer",
			bridge.x,
			bridge.y - 0.75,
			z,
			bridge.width - 0.85,
			0.55,
			0.62,
			hardwood,
			timber
		)
	end
	for _, offset in { -7.4, -2.45, 2.45, 7.4 } do
		local x = bridge.x + offset
		Build.slab(
			group,
			identity,
			"Long bridge stringer",
			x - 0.32,
			x + 0.32,
			bridge.z1,
			bridge.z2,
			bridge.y - 0.32,
			0.49,
			hardwood,
			timber
		)
	end
	for z = bridge.z1, bridge.z2 - 0.1, 2.2 do
		Build.slab(
			group,
			identity,
			"Bridge decking",
			left,
			right,
			z,
			math.min(z + 2.2, bridge.z2),
			bridge.y,
			0.32,
			Color3.fromRGB(140, 109, 76),
			Enum.Material.WoodPlanks
		)
	end
	for _, x in { left + 0.33, right - 0.33 } do
		Build.rail(
			group,
			identity,
			Vector3.new(x, bridge.y, bridge.z1 + 0.27),
			Vector3.new(x, bridge.y, bridge.z2 - 0.27)
		)
	end
	return group
end

local function groundAt(params, x, z, start)
	local ray = workspace:Raycast(Vector3.new(x, start, z), Vector3.new(0, -180, 0), params)
	return if ray then ray.Position.Y else nil
end

local function directionSign(parent, x, z, y, title)
	local frame = CFrame.new(x, y, z)
	Build.box(parent, frame, "Trail marker post", 0, 2.0, 0, 0.25, 4, 0.25, hardwood, timber, false)
	local board =
		Build.box(parent, frame, "Trail signboard", 0, 3.68, -0.18, 3.25, 0.91, 0.20, hardwood, timber, false)
	local label = Instance.new("BillboardGui")
	label.Size, label.StudsOffset = UDim2.fromOffset(205, 37), Vector3.new(0, 1.16, 0)
	label.MaxDistance = 58
	label.Parent = board
	local text = Instance.new("TextLabel")
	text.Size, text.BackgroundTransparency = UDim2.fromScale(1, 1), 0.23
	text.BackgroundColor3, text.TextColor3 = Color3.fromRGB(52, 46, 36), Color3.fromRGB(244, 225, 179)
	text.Text, text.Font, text.TextSize = title, Enum.Font.GothamMedium, 13
	text.TextWrapped = true
	text.Parent = label
end

local function planningMarkers(parent, field, ground)
	local group = Build.model(parent, "Regional wayfinding and reservations")
	for _, sign in Plan.Signs do
		local x, z = sign[1], sign[2]
		local expected = field.column(x, z).height
		local y = groundAt(ground, x, z, expected + 10)
		if y then
			directionSign(group, x, z, y, sign[3])
		end
	end
	local ironX, ironZ = -347, 1221
	local floor, ceiling = field.caveAt(ironX, ironZ)
	if floor and ceiling then
		local y = groundAt(ground, ironX, ironZ, (floor + ceiling) / 2)
		if y then
			directionSign(group, ironX, ironZ, y, "Western mine\nIron seam reservation")
		end
	end
	for _, zone in Plan.Zones do
		local entry = Instance.new("Folder")
		entry.Name = zone.name
		entry:SetAttribute("MinXZ", Vector2.new(zone.x1, zone.z1))
		entry:SetAttribute("MaxXZ", Vector2.new(zone.x2, zone.z2))
		entry:SetAttribute("DifficultyTier", zone.tier)
		entry:SetAttribute("FutureUse", zone.use)
		entry.Parent = group
	end
	return group
end

local function landscapeProps(root, field, ground)
	local scenery = Build.model(root, "Woodland and wetland vegetation")
	local placed = 0
	local fir = Color3.fromRGB(68, 94, 62)
	local leaf = Color3.fromRGB(104, 122, 72)
	for _, plot in Profile.trees(Plan, field) do
		local sample = field.column(plot.x, plot.z)
		local y = groundAt(ground, plot.x, plot.z, sample.height + 10)
		if y and math.abs(y - sample.height) <= 3.6 then
			local f = CFrame.new(plot.x, y, plot.z) * CFrame.Angles(0, plot.yaw, 0)
			local h = plot.height
			local trunk = Build.box(
				scenery,
				f * CFrame.Angles(0, 0, math.pi / 2),
				"Tree trunk",
				h * 0.29 - 0.14,
				0,
				0,
				h * 0.58 + 0.28,
				0.86 + h * 0.022,
				0.86 + h * 0.022,
				hardwood,
				timber
			)
			trunk.Shape = Enum.PartType.Cylinder
			for n = 0, 2 do
				local size = if plot.pine then (0.59 - n * 0.132) * h else (0.53 - n * 0.075) * h
				local color = if plot.pine then fir:Lerp(leaf, n * 0.13) else leaf:Lerp(fir, n * 0.12)
				local crown = Build.box(
					scenery,
					f,
					"Native tree crown",
					(n - 1) * 0.26,
					h * (0.54 + 0.16 * n),
					math.sin(n + plot.yaw) * 0.58,
					size,
					h * 0.37,
					size * 0.87,
					color,
					Enum.Material.Grass,
					false
				)
				crown.Shape = Enum.PartType.Ball
			end
			placed += 1
		end
	end

	local reedCount = 0
	for i = 0, 63 do
		local a = i * math.pi * 2 / 64
		local radius = 1.0 + 0.135 * math.sin(i * 2.13)
		local x = Plan.Lake.x + math.cos(a) * Plan.Lake.rx * radius
		local z = Plan.Lake.z + math.sin(a) * Plan.Lake.rz * radius
		local sample = field.column(x, z)
		if sample.roadEdge > 8 and sample.shore > -10 and sample.shore < 7 then
			local y = groundAt(ground, x, z, sample.height + 8)
			if y and y > Plan.WaterY - 2.3 and y < Plan.WaterY + 4.1 then
				for n = 1, 4 do
					local angle = (n - 2.5) * 0.16
					local f = CFrame.new(x + n * 0.2, y + 0.78 + n * 0.10, z + n * 0.17)
						* CFrame.Angles(0, a, angle)
					Build.part(
						scenery,
						"Wetland reed blade",
						f,
						Vector3.new(0.10, 1.72 + n * 0.20, 0.13),
						Color3.fromRGB(139, 143, 76),
						Enum.Material.Grass,
						false
					).CastShadow =
						false
				end
				reedCount += 1
			end
		end
	end
	return placed, reedCount
end

function Works.build(parent, city, fortress)
	assert(not parent:FindFirstChild("E1 Southwild Region"), "E1 is already allocated")
	local protected = Works.protect(city, fortress)
	local region = Build.model(parent, "E1 Southwild Region")
	region:SetAttribute("Seed", Plan.Seed)
	region:SetAttribute("TerrainReady", false)
	region:SetAttribute("BoundsMin", Vector3.new(Plan.Bounds.x1, Plan.Bounds.y1, Plan.Bounds.z1))
	region:SetAttribute("BoundsMax", Vector3.new(Plan.Bounds.x2, Plan.Bounds.y2, Plan.Bounds.z2))
	region:SetAttribute("AcceptedPartsChecked", protected)
	local started = os.clock()
	local terrain = workspace.Terrain
	local field = Profile.create(Plan)
	local stats = TerrainWriter.write(terrain, Plan, field)
	local crossingsModel = crossings(region, field)
	local query = RaycastParams.new()
	query.FilterType = Enum.RaycastFilterType.Include
	query.FilterDescendantsInstances = { terrain }
	query.IgnoreWater = true
	planningMarkers(region, field, query)
	local trees, reeds = landscapeProps(region, field, query)
	region:SetAttribute("ChunkCount", stats.Chunks)
	region:SetAttribute("VoxelCount", stats.Voxels)
	region:SetAttribute("TreeCount", trees)
	region:SetAttribute("ReedClumps", reeds)
	region:SetAttribute("TerrainReady", true)
	print(
		string.format(
			"[E1 TERRAIN] chunks=%d voxels=%d trees=%d reed clumps=%d build=%.2fs",
			stats.Chunks,
			stats.Voxels,
			trees,
			reeds,
			os.clock() - started
		)
	)
	return { Model = region, Crossings = crossingsModel, Profile = field }
end

return Works
