local CollectionService = game:GetService("CollectionService")
local Plan = require(script.Parent.RegionalE1Plan)
local Profile = require(script.Parent.RegionalTerrainProfile)
local Woodland = require(script.Parent.RegionalE2Plan)
local Works = {}

local bark = Color3.fromRGB(91, 70, 49)
local exposed = Color3.fromRGB(160, 128, 85)
local moss = Color3.fromRGB(75, 100, 47)
local palettes = {
	Riverwood = { Color3.fromRGB(75, 105, 59), Color3.fromRGB(104, 132, 69), Color3.fromRGB(119, 139, 76) },
	Oak = { Color3.fromRGB(62, 88, 43), Color3.fromRGB(93, 121, 55), Color3.fromRGB(126, 143, 75) },
	["Scots pine"] = { Color3.fromRGB(45, 74, 53), Color3.fromRGB(60, 92, 65), Color3.fromRGB(78, 107, 71) },
}

local function model(parent, name)
	local group = Instance.new("Model")
	group.Name = name
	group.Parent = parent
	return group
end

local function part(parent, name, frame, size, color, material, shape, solid, shadows)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = frame
	p.Color = color
	p.Material = material
	p.Shape = shape
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.CastShadow = shadows
	p.Parent = parent
	return p
end

local function beam(parent, name, a, b, diameter, color, solid)
	local run = b - a
	local axis = run.Unit
	local reference = if math.abs(axis.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
	local back = axis:Cross(reference).Unit
	local up = back:Cross(axis).Unit
	return part(
		parent,
		name,
		CFrame.fromMatrix((a + b) / 2, axis, up, back),
		Vector3.new(run.Magnitude, diameter, diameter),
		color,
		Enum.Material.Wood,
		Enum.PartType.Cylinder,
		solid,
		true
	)
end

local function leaves(parent, center, size, color)
	return part(
		parent,
		"Irregular foliage cluster",
		CFrame.new(center),
		size,
		color,
		Enum.Material.Grass,
		Enum.PartType.Ball,
		false,
		true
	)
end

local function ground(params, field, x, z)
	local c = field.column(x, z)
	if c.water then
		return nil
	end
	local hit = workspace:Raycast(Vector3.new(x, c.height + 10, z), Vector3.new(0, -20, 0), params)
	if
		hit
		and hit.Material ~= Enum.Material.Water
		and math.abs(hit.Position.Y - c.height) <= 3.6
		and hit.Normal.Y >= 0.67
	then
		return hit.Position
	end
	return nil
end

local function offset(site, distance, angle, height)
	return Vector3.new(math.cos(angle + site.yaw) * distance, height, math.sin(angle + site.yaw) * distance)
end

local function tree(parent, site, base, params, field)
	local group = model(parent, site.species)
	local h = site.height
	local pine = site.species == "Scots pine"
	local colors = palettes[site.species]
	local diameter = if pine then 1.25 else 1.75
	local bend = offset(site, 0.55, 0, h * 0.48)
	local shoulder = base + bend
	local tip = base + offset(site, 0.9, 0, h * 0.88)
	local trunk = beam(group, "Living trunk", base - Vector3.new(0, 0.38, 0), shoulder, diameter, bark, true)
	beam(group, "Tapered upper trunk", shoulder - Vector3.new(0, 0.2, 0), tip, diameter * 0.65, bark, false)
	group.PrimaryPart = trunk
	group:SetAttribute("Species", site.species)
	group:SetAttribute("RootPosition", base)
	group:SetAttribute("ReplacesE1Tree", site.replace)
	group:SetAttribute("GatherItem", "Riverwood")
	group:SetAttribute("GatherKind", "Wood")
	group:SetAttribute("Cooldown", 25)
	group:SetAttribute("Personal", true)
	group:SetAttribute(
		"ResourceNodeId",
		string.format("E2-tree-%d-%d", math.round(site.x * 10), math.round(site.z * 10))
	)
	CollectionService:AddTag(group, "RiftHarvestE2Resource")
	-- Exposed root flares follow measured terrain rather than floating on slopes.
	for i = 1, 5 do
		local delta = offset(site, 2.0 + Woodland.random01(site.x, site.z, i) * 1.1, i * 2 * math.pi / 5, 0)
		local edge = ground(params, field, base.X + delta.X, base.Z + delta.Z)
		if edge then
			local origin = base + Vector3.new(0, 0.62, 0)
			local finish = edge - Vector3.new(0, 0.10, 0)
			beam(group, "Exposed anchored root", origin, finish, diameter * 0.32, bark, false)
		end
	end
	local branches = if pine then 7 else 6
	for i = 1, branches do
		local angle = i * 2.39996
		local t = (i - 1) / (branches - 1)
		local start = base + offset(site, 0.6, 0, h * (0.47 + 0.33 * t))
		local spread = if pine
			then 3.7 * (1 - 0.68 * t)
			else 3.25 + Woodland.random01(site.x, site.z, 20 + i) * 0.9
		local finish = start + offset(site, spread, angle, if pine then 0.45 else 1.8)
		beam(group, "Branch", start, finish, diameter * (0.28 - 0.10 * t), bark, false)
		local width = if pine then 3.9 * (1 - 0.47 * t) else 4.7
		leaves(group, finish, Vector3.new(width, if pine then 2.0 else 3.5, width * 0.82), colors[1 + i % 3])
		if not pine then
			local twig = finish + offset(site, 1.15, angle + 0.65, 1.0)
			beam(group, "Forked bough", finish, twig, 0.24, bark, false)
			leaves(group, twig, Vector3.new(3.2, 2.6, 3.6), colors[1 + (i + 1) % 3])
		end
	end
	leaves(
		group,
		tip + Vector3.new(0, 0.7, 0),
		Vector3.new(if pine then 2.9 else 5.2, 4.3, if pine then 2.8 else 4.8),
		colors[2]
	)
	return group
end

local function understory(parent, site, params, field)
	local made = 0
	for i = 1, 3 do
		local delta = offset(site, 4.0 + Woodland.random01(site.x, site.z, 30 + i) * 1.5, i * 2.1, 0)
		local x, z = site.x + delta.X, site.z + delta.Z
		if Woodland.safe(Plan, field, x, z, 1.1) then
			local p = ground(params, field, x, z)
			if p then
				for n = 1, 5 do
					local direction = offset(site, 0.82, n * 1.2566, 0.82 + (n % 2) * 0.23)
					local blade = p + direction / 2
					local frame = CFrame.lookAt(blade, p + direction) * CFrame.Angles(math.pi / 2, 0, 0)
					part(
						parent,
						"Fern frond",
						frame,
						Vector3.new(0.31, direction.Magnitude, 0.09),
						moss,
						Enum.Material.Grass,
						Enum.PartType.Block,
						false,
						false
					)
				end
				made += 1
			end
		end
	end
	-- A modest cluster of capped fungi on the shady woodland floor.
	if Woodland.random01(site.x, site.z, 51) > 0.54 then
		local delta = offset(site, 2.3, 1.7, 0)
		local x, z = site.x + delta.X, site.z + delta.Z
		local p = ground(params, field, x, z)
		if p and Woodland.safe(Plan, field, x, z, 0.8) then
			for i = 1, 3 do
				local origin = p + offset(site, 0.25 * i, i * 2, 0)
				local foot = ground(params, field, origin.X, origin.Z)
				if foot then
					local top = Vector3.new(origin.X, foot.Y + 0.32 + i * 0.08, origin.Z)
					local fungus = model(parent, "Woodland mushroom")
					beam(fungus, "Mushroom stem", foot, top, 0.13, Color3.fromRGB(195, 179, 142), false).CastShadow =
						false
					part(
						fungus,
						"Mushroom cap",
						CFrame.new(top),
						Vector3.new(0.65, 0.26, 0.60),
						Color3.fromRGB(139, 89, 49),
						Enum.Material.SmoothPlastic,
						Enum.PartType.Ball,
						false,
						false
					)
				end
			end
		end
	end
	return made
end

local function deadwood(parent, site, params, field)
	local delta = offset(site, 6, 1.9, 0)
	local startX, startZ = site.x + delta.X, site.z + delta.Z
	local endDelta = offset(site, 5.5, 0.6, 0)
	local endX, endZ = startX + endDelta.X, startZ + endDelta.Z
	local a = ground(params, field, startX, startZ)
	local b = ground(params, field, endX, endZ)
	if
		not a
		or not b
		or not Woodland.safe(Plan, field, startX, startZ, 1.3)
		or not Woodland.safe(Plan, field, endX, endZ, 1.3)
	then
		return false
	end
	local mid = ground(params, field, (startX + endX) / 2, (startZ + endZ) / 2)
	if not mid or math.abs(mid.Y - (a.Y + b.Y) / 2) > 0.5 then
		return false
	end
	local group = model(parent, "Decaying fallen log")
	local lift = Vector3.new(0, 0.55, 0)
	local left, right = a + lift, b + lift
	beam(group, "Fallen timber", left, right, 1.22, bark, false)
	local axis = (right - left).Unit
	beam(group, "Exposed end grain", right - axis * 0.06, right + axis * 0.025, 1.07, exposed, false)
	beam(
		group,
		"Broken branch stub",
		(left + right) / 2,
		(left + right) / 2 + Vector3.new(0.37, 1.1, 0),
		0.31,
		bark,
		false
	)
	leaves(group, (left + right) / 2 + Vector3.new(0, 0.56, 0), Vector3.new(1.8, 0.22, 1.1), moss).CastShadow =
		false
	return true
end

-- Reuse the existing Iron/Ore, Riverwood/Wood conventions. No rewards or profile mutations here.
local function ironSeams(parent, field, params)
	local gallery = model(parent, "Western mine iron seams")
	local count = 0
	for i, x in { -316, -329, -343, -351 } do
		local z = if i == 1 then 1215 elseif i == 2 then 1222 else 1227
		local floorY, ceiling = field.caveAt(x, z)
		if floorY and ceiling and ceiling - floorY > 9 then
			for _, side in { -1, 1 } do
				local origin = Vector3.new(x, floorY + 3.1, z)
				local hit = workspace:Raycast(origin, Vector3.new(0, 0, side * 15), params)
				if hit and hit.Distance >= 6.1 and math.abs(hit.Normal.Y) < 0.65 then
					local group = model(gallery, "Exposed iron seam")
					local center = hit.Position + hit.Normal * 0.05
					local frame = CFrame.lookAt(center, center + hit.Normal)
					local seam = part(
						group,
						"Iron bearing rock",
						frame,
						Vector3.new(2.3, 1.5, 0.8),
						Color3.fromRGB(100, 86, 76),
						Enum.Material.Rock,
						Enum.PartType.Block,
						false,
						true
					)
					seam.CanQuery = true
					group.PrimaryPart = seam
					for n = 1, 5 do
						local oreFrame = frame * CFrame.new((n - 3) * 0.36, math.sin(n * 1.9) * 0.34, -0.40)
						part(
							group,
							"Rust coloured iron nodule",
							oreFrame,
							Vector3.new(0.49, 0.37, 0.25),
							Color3.fromRGB(163, 102 + n * 4, 67),
							Enum.Material.Slate,
							Enum.PartType.Ball,
							false,
							false
						)
					end
					group:SetAttribute("ResourceNodeId", string.format("E2-iron-%d-%d", i, side))
					group:SetAttribute("GatherItem", "Iron")
					group:SetAttribute("GatherKind", "Ore")
					group:SetAttribute("Cooldown", 35)
					group:SetAttribute("Personal", true)
					group:SetAttribute("CaveClearance", hit.Distance)
					CollectionService:AddTag(group, "RiftHarvestE2Resource")
					if i % 2 == 1 and side == 1 then
						local lantern = part(
							group,
							"Mine survey lantern",
							frame * CFrame.new(1.6, 1.4, -0.6),
							Vector3.new(0.48, 0.72, 0.48),
							Color3.fromRGB(228, 183, 99),
							Enum.Material.Neon,
							Enum.PartType.Block,
							false,
							false
						)
						local light = Instance.new("PointLight")
						light.Color = Color3.fromRGB(255, 206, 136)
						light.Range = 12
						light.Brightness = 1.2
						light.Shadows = false
						light.Parent = lantern
					end
					count += 1
				end
			end
		end
	end
	return count
end

local function riverMargin(parent, field, params)
	local group = model(parent, "Riverbank grass and sedge")
	local count = 0
	for x = -170, -14, 7 do
		for _, side in { -1, 1 } do
			for distance = 12, 31, 5 do
				local z = 967 + side * distance
				local c = field.column(x, z)
				if
					not c.water
					and c.height >= Plan.WaterY - 0.1
					and c.height <= Plan.WaterY + 5.5
					and c.roadEdge > 10
					and c.caveWidth == 0
				then
					local base = ground(params, field, x, z)
					if base then
						for n = 1, 4 do
							local direction = Vector3.new(
								math.sin(n * 1.9) * 0.35,
								0.95 + n * 0.12,
								math.cos(n * 1.9) * 0.35
							)
							local frame = CFrame.lookAt(base + direction / 2, base + direction)
								* CFrame.Angles(math.pi / 2, 0, 0)
							part(
								group,
								"Bank sedge blade",
								frame,
								Vector3.new(0.13, direction.Magnitude, 0.09),
								Color3.fromRGB(110, 124, 64),
								Enum.Material.Grass,
								Enum.PartType.Block,
								false,
								false
							)
						end
						count += 1
						if count >= 30 then
							return count
						end
						break
					end
				end
			end
		end
	end
	return count
end

function Works.nodes(root)
	local nodes = {}
	for _, item in CollectionService:GetTagged("RiftHarvestE2Resource") do
		if item:IsA("Model") and item:IsDescendantOf(root) then
			local id = item:GetAttribute("ResourceNodeId")
			assert(id and item.PrimaryPart and not nodes[id], "Invalid or duplicate E2 resource")
			nodes[id] = {
				part = item.PrimaryPart,
				item = item:GetAttribute("GatherItem"),
				gatherKind = item:GetAttribute("GatherKind"),
				cooldown = item:GetAttribute("Cooldown"),
				personal = true,
				safe = true,
				ready = 0,
			}
		end
	end
	return nodes
end

function Works.build(region)
	local started = os.clock()
	assert(not region.Model:FindFirstChild("E2 Woodland and Resources"), "E2 was already generated")
	local original = region.Model:FindFirstChild("Woodland and wetland vegetation")
	assert(original, "E2 requires E1 vegetation")
	local root = model(region.Model, "E2 Woodland and Resources")
	local trees = model(root, "Living trees")
	local floor = model(root, "Woodland floor")
	local field = region.Profile
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = true
	local oldTrees = Profile.trees(Plan, field)
	local sites = Woodland.sites(Plan, field, oldTrees)
	local trunks, crowns = {}, {}
	for _, item in original:GetChildren() do
		if item:IsA("BasePart") then
			if item.Name == "Tree trunk" then
				table.insert(trunks, item)
			elseif item.Name == "Native tree crown" then
				table.insert(crowns, item)
			end
		end
	end
	local upgraded, added, ferns, logs, removed = 0, 0, 0, 0, 0
	for i, site in sites do
		local base = ground(params, field, site.x, site.z)
		local originalTrunk = nil
		local originalCrowns = {}
		if site.replace then
			for _, trunk in trunks do
				if
					trunk.Parent and (trunk.Position.X - site.x) ^ 2 + (trunk.Position.Z - site.z) ^ 2 < 0.1
				then
					originalTrunk = trunk
					break
				end
			end
			for _, crown in crowns do
				if
					crown.Parent
					and (crown.Position.X - site.x) ^ 2 + (crown.Position.Z - site.z) ^ 2 < 1.6 ^ 2
				then
					table.insert(originalCrowns, crown)
				end
			end
		end
		if base and (not site.replace or (originalTrunk and #originalCrowns == 3)) then
			tree(trees, site, base, params, field)
			if originalTrunk then
				originalTrunk:Destroy()
				for _, crown in originalCrowns do
					crown:Destroy()
				end
				removed += 4
				upgraded += 1
			else
				added += 1
			end
			ferns += understory(floor, site, params, field)
			if i % 7 == 0 and deadwood(floor, site, params, field) then
				logs += 1
			end
		end
		if i % 8 == 0 then
			task.wait()
		end
	end
	local iron = ironSeams(root, field, params)
	local river = riverMargin(root, field, params)
	root:SetAttribute("IronSeams", iron)
	root:SetAttribute("RiverbankClumps", river)
	local parts = 0
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			parts += 1
		end
	end
	root:SetAttribute("UpgradedTrees", upgraded)
	root:SetAttribute("NewTrees", added)
	root:SetAttribute("RemovedE1Parts", removed)
	root:SetAttribute("FernClumps", ferns)
	root:SetAttribute("FallenLogs", logs)
	root:SetAttribute("PartCount", parts)
	root:SetAttribute("BuildSeconds", os.clock() - started)
	print(
		string.format(
			"[E2 WOODLAND] upgraded=%d new=%d ferns=%d logs=%d parts=%d removed=%d build=%.2fs",
			upgraded,
			added,
			ferns,
			logs,
			parts,
			removed,
			os.clock() - started
		)
	)
	return root
end

return Works
