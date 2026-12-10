-- C8.1: visual deterioration after C8, before the retained route checks.
-- No changes to doors, prompts, stair geometry, breastwork, floors or flues.
local Kit = {}
local rock = Color3.fromRGB(99, 94, 82)
local dark = Color3.fromRGB(53, 48, 39)
local wood = Color3.fromRGB(76, 51, 33)
local green = Color3.fromRGB(65, 103, 43)
local leafColor = Color3.fromRGB(108, 138, 54)
local glassColor = Color3.fromRGB(166, 198, 190)
local function detail(parent, name, cf, size, tint, material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, cf
	p.Color, p.Material = tint, material
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CastShadow = false
	p.Parent = parent
	return p
end
local function beam(parent, name, a, b, width, tint, material)
	if (b - a).Magnitude < 0.04 then
		return
	end
	detail(
		parent,
		name,
		CFrame.lookAt((a + b) / 2, b),
		Vector3.new(width, width, (b - a).Magnitude),
		tint,
		material
	)
end
local function parts(parent)
	local result = {}
	for _, p in parent:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(result, p)
		end
	end
	return result
end
local function hide(p)
	p.Transparency, p.CastShadow, p.Reflectance = 1, false, 0
end
local function mark(pos)
	return math.abs(math.floor(pos.X * 13 + pos.Z * 19 + pos.Y * 7))
end
local function fragment(decor, p, name, x, y, z, w, h, d, tint)
	return detail(decor, name, p.CFrame * CFrame.new(x, y, z), Vector3.new(w, h, d), tint, p.Material)
end
local function ruinedMerlons(parent, decor, rng)
	local changed = 0
	for _, p in parts(parent) do
		local pos = p.Position
		-- Broad but localized breaches: north curtain, east curtain, west curtain,
		-- south-west section and outward-facing tower crowns. Never cut breastwork.
		local zone = (pos.Z < -98 and pos.X > -88 and pos.X < -39)
			or (pos.X > 110 and pos.Z > 18 and pos.Z < 73)
			or (pos.X < -110 and pos.Z > -57 and pos.Z < -20)
			or (pos.Z > 98 and pos.X > -88 and pos.X < -57)
			or (pos.Y > 27 and ((pos.X < -109 and pos.Z < -94) or (pos.X > 109 and pos.Z > 95)))
		if zone and (p.Name == "Defensive merlon" or p.Name == "Merlon cap") then
			if p.Name == "Defensive merlon" then
				local s = p.Size
				local alongX = s.X >= s.Z
				local length = if alongX then s.X else s.Z
				local side = if mark(pos) % 2 == 0 then 1 else -1
				if mark(pos) % 3 ~= 0 then
					-- Three irregular broken remnants seated at the original base.
					for j = 1, 3 do
						local h = rng:NextNumber(0.25, 0.95)
						local along = side * (j - 2) * length / 3
						local x, z = if alongX then along else 0, if alongX then 0 else along
						local w, d =
							if alongX then length / 3 - 0.035 else s.X,
							if alongX then s.Z else length / 3 - 0.035
						fragment(
							decor,
							p,
							"Fractured merlon stump",
							x,
							-s.Y / 2 + h / 2,
							z,
							w,
							h,
							d,
							rock:Lerp(p.Color, 0.35)
						)
					end
				end
				changed += 1
			end
			p:Destroy()
		end
	end
	return changed
end
local function floorScatter(decor, rng, center, count, radius, tint, material, name)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local added = 0
	for _ = 1, count do
		local offset = Vector3.new(rng:NextNumber(-radius, radius), 0, rng:NextNumber(-radius, radius))
		local at = center + offset
		local hit = workspace:Raycast(at + Vector3.new(0, 0.55, 0), Vector3.new(0, -1.05, 0), params)
		if hit and hit.Normal.Y > 0.9 and math.abs(hit.Position.Y - center.Y) < 0.22 then
			local sz = Vector3.new(
				rng:NextNumber(0.25, 1.05),
				rng:NextNumber(0.12, 0.32),
				rng:NextNumber(0.25, 0.85)
			)
			local cf = CFrame.new(hit.Position + Vector3.yAxis * sz.Y / 2)
				* CFrame.Angles(0, rng:NextNumber(-math.pi, math.pi), 0)
			local p = detail(decor, name, cf, sz, tint:Lerp(dark, rng:NextNumber(0, 0.3)), material)
			if material == Enum.Material.Glass then
				p.Transparency = 0.22
			end
			added += 1
		end
	end
	return added
end
local function shatter(decor, citadel, service, rng)
	local damaged, fragments = 0, 0
	for _, group in citadel:GetDescendants() do
		if group.Name == "Leaded Gothic glazing" then
			local panes = {}
			for _, p in group:GetChildren() do
				if p:IsA("BasePart") and p.Name == "Fitted glass pane" then
					table.insert(panes, p)
				end
			end
			if #panes > 0 then
				local first = panes[1]
				local center = Vector3.zero
				for _, p in panes do
					center += p.Position
				end
				center /= #panes
				-- Break the east wing and great hall front/rear glazing visibly, not random strips.
				if center.X > 10 or math.abs(center.X) < 3 then
					local axis = first.CFrame.RightVector
					local minX, maxX = math.huge, -math.huge
					for _, p in panes do
						local x = (p.Position - center):Dot(axis)
						minX, maxX = math.min(minX, x), math.max(maxX, x)
					end
					for _, p in panes do
						local fraction = ((p.Position - center):Dot(axis) - minX)
							/ math.max(0.01, maxX - minX)
						if fraction > 0.16 and fraction < 0.84 then
							local s = p.Size
							hide(p)
							damaged += 1
							-- A ragged sill edge and occasional hanging upper slivers reveal a large contiguous opening.
							local bottom = s.Y * (0.08 + 0.16 * math.abs(math.sin(fraction * 27)))
							local low = fragment(
								decor,
								p,
								"Jagged Gothic glass at sill",
								0,
								-s.Y / 2 + bottom / 2,
								0,
								s.X,
								bottom,
								0.075,
								glassColor
							)
							low.Transparency = 0.27
							fragments += 1
							if fraction < 0.32 or fraction > 0.71 then
								local top = s.Y * (0.13 + 0.16 * math.abs(math.cos(fraction * 25)))
								local high = fragment(
									decor,
									p,
									"Hanging Gothic glass shard",
									0,
									s.Y / 2 - top / 2,
									0,
									s.X,
									top,
									0.075,
									glassColor
								)
								high.Transparency = 0.31
								fragments += 1
							end
						end
					end
					for _, p in group:GetChildren() do
						if p:IsA("BasePart") and p.Name == "Diamond lead came" then
							local f = ((p.Position - center):Dot(axis) - minX) / math.max(0.01, maxX - minX)
							if f > 0.13 and f < 0.87 then
								p:Destroy()
							end
						end
					end
				end
			end
		end
	end
	for _, building in { service.Barracks, service.Stores, service.Kitchens } do
		for _, p in parts(building) do
			local pos = p.Position
			if p.Name == "Leaded window glass" and (pos.Z > 20 or building == service.Stores) then
				hide(p)
				damaged += 1
				local s = p.Size
				for j = 1, 7 do
					local h = s.Y * rng:NextNumber(0.08, 0.33)
					local shard = fragment(
						decor,
						p,
						"Shattered service window edge",
						(j - 4) * s.X / 7,
						-s.Y / 2 + h / 2,
						0,
						s.X / 7,
						h,
						0.07,
						glassColor
					)
					shard.Transparency = 0.25
					fragments += 1
				end
			elseif p.Name == "Window horizontal lead bar" and (pos.Z > 20 or building == service.Stores) then
				p:Destroy()
			end
		end
	end
	return damaged, fragments
end
local function brokenFurniture(decor, parent, rng)
	local changed = 0
	for _, p in parts(parent) do
		local name = p.Name
		local s = p.Size
		if
			(
				name == "Oak bench seat"
				or name == "Bench seat"
				or name == "Guard bench seat"
				or name == "Guard bench top"
				or name == "Oak tabletop"
				or name == "Oak plank top"
				or name == "Rack shelf"
				or name == "Archive shelf"
				or name == "Headboard"
			) and mark(p.Position) % 3 ~= 1
		then
			local alongX = s.X >= s.Z
			local length = if alongX then s.X else s.Z
			hide(p) -- keep existing collision and inventory/count assumptions
			for j = 1, 4 do
				if j ~= 3 then
					local a = (j - 2.5) * length / 4
					local x, z = if alongX then a else 0, if alongX then 0 else a
					local w, d = if alongX then length * 0.22 else s.X, if alongX then s.Z else length * 0.22
					local cf = p.CFrame
						* CFrame.new(x, 0, z)
						* CFrame.Angles(0, if j == 4 then 0.12 else 0, if j == 4 and alongX then -0.12 else 0)
					detail(
						decor,
						"Split furniture board",
						cf,
						Vector3.new(w, s.Y, d),
						wood:Lerp(p.Color, 0.35),
						Enum.Material.WoodPlanks
					)
				end
			end
			changed += 1
		elseif name == "Carved throne back" or name == "Council seat back" then
			if name == "Carved throne back" or mark(p.Position) % 2 == 0 then
				hide(p)
				local h = s.Y * 0.58
				fragment(decor, p, "Splintered seat back", 0, -s.Y / 2 + h / 2, 0, s.X, h, s.Z, wood)
				fragment(
					decor,
					p,
					"Broken backrest edge",
					-s.X * 0.32,
					s.Y * 0.14,
					0,
					s.X * 0.25,
					s.Y * 0.4,
					s.Z,
					wood
				)
				changed += 1
			end
		elseif name == "Straw mattress" or name == "Mattress" then
			if mark(p.Position) % 2 == 0 or name == "Mattress" then
				hide(p)
				local shade = Color3.fromRGB(125, 112, 76)
				fragment(
					decor,
					p,
					"Torn straw mattress",
					0,
					0,
					-s.Z * 0.16,
					s.X * 0.92,
					s.Y,
					s.Z * 0.58,
					shade
				)
				for j = 1, 5 do
					fragment(
						decor,
						p,
						"Exposed straw tuft",
						(j - 3) * s.X * 0.14,
						-s.Y * 0.2,
						s.Z * 0.16,
						0.1,
						0.09,
						s.Z * rng:NextNumber(0.11, 0.25),
						shade
					)
				end
				changed += 1
			end
		elseif name == "Provision crate" and p.Position.Y > 2 then
			-- Only damage upper crates, so intact upper crates never float above a missing base.
			hide(p)
			for _, x in { -1, 1 } do
				fragment(
					decor,
					p,
					"Broken crate upright",
					x * s.X * 0.43,
					0,
					-s.Z * 0.43,
					0.16,
					s.Y,
					0.16,
					wood
				)
				fragment(
					decor,
					p,
					"Split crate side",
					x * s.X * 0.45,
					-s.Y * 0.2,
					0,
					0.12,
					s.Y * 0.54,
					s.Z * 0.92,
					wood
				)
			end
			fragment(decor, p, "Crate bottom remnant", 0, -s.Y * 0.43, 0, s.X, 0.15, s.Z, wood)
			changed += 1
		elseif name == "Wool blanket" or name == "Wool coverlet" or name == "Canopy" then
			if mark(p.Position) % 2 == 0 then
				hide(p)
				fragment(
					decor,
					p,
					"Tattered textile remnant",
					0,
					0,
					-s.Z * 0.24,
					s.X * 0.82,
					s.Y,
					s.Z * 0.4,
					p.Color:Lerp(dark, 0.45)
				)
				changed += 1
			end
		end
	end
	return changed
end
local function growth(decor, rng, sites)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local vines, patches = 0, 0
	for _, site in sites do
		local base, normal, height = site[1], site[2], site[3]
		local tangent = Vector3.new(normal.Z, 0, -normal.X)
		local last = nil
		-- Every ivy segment is tested against a solid stone face before adding leaves.
		for i = 0, math.floor(height / 0.55) do
			local target = base + Vector3.yAxis * (i * 0.55 + 0.35) + tangent * (math.sin(i * 0.6) * 0.65)
			local hit = workspace:Raycast(target + normal * 2, -normal * 4, params)
			if
				hit
				and hit.Normal:Dot(normal) > 0.8
				and (
					hit.Instance.Material == Enum.Material.Limestone
					or hit.Instance.Material == Enum.Material.Cobblestone
					or hit.Instance.Material == Enum.Material.Slate
				)
			then
				local at = hit.Position + normal * 0.13
				if last then
					beam(decor, "Attached ivy stem", last, at, 0.09, wood, Enum.Material.Wood)
				end
				for _, side in { -1, 1 } do
					local leaf = at + tangent * side * 0.3 + normal * 0.07
					detail(
						decor,
						"Broad ivy leaf",
						CFrame.lookAt(leaf, leaf + normal)
							* CFrame.Angles(0, 0, side * rng:NextNumber(0.3, 0.8)),
						Vector3.new(0.55, 0.68, 0.09),
						green:Lerp(leafColor, rng:NextNumber(0, 0.8)),
						Enum.Material.Grass
					)
				end
				last = at
				vines += 1
			else
				last = nil
			end
		end
		-- Moss skirt and branching ground weeds require actual ground contact.
		for _ = 1, 5 do
			local at = base + normal * rng:NextNumber(0.65, 2.15) + tangent * rng:NextNumber(-1.8, 1.8)
			local hit = workspace:Raycast(at + Vector3.yAxis * 0.7, Vector3.new(0, -1.35, 0), params)
			if hit and hit.Normal.Y > 0.85 and math.abs(hit.Position.Y - base.Y) < 0.3 then
				local ground = hit.Position
				detail(
					decor,
					"Grounded moss mat",
					CFrame.new(ground + Vector3.yAxis * 0.035),
					Vector3.new(rng:NextNumber(0.55, 1.5), 0.07, rng:NextNumber(0.45, 1.3)),
					green:Lerp(dark, 0.17),
					Enum.Material.Grass
				)
				for j = 1, 3 do
					local tip = ground
						+ Vector3.new(
							rng:NextNumber(-0.35, 0.35),
							rng:NextNumber(0.45, 1.15),
							rng:NextNumber(-0.35, 0.35)
						)
					beam(
						decor,
						"Wild grass blade",
						ground,
						tip,
						0.10,
						green:Lerp(leafColor, j * 0.2),
						Enum.Material.Grass
					)
				end
				patches += 1
			end
		end
	end
	return vines, patches
end
local function scarWalls(decor, rng, sites)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local count = 0
	for _, site in sites do
		local base, normal = site[1], site[2]
		local tangent = Vector3.new(normal.Z, 0, -normal.X)
		local last = nil
		for i = 0, 6 do
			local target = base + Vector3.yAxis * (i * 0.7) + tangent * math.sin(i * 1.5) * 0.5
			local hit = workspace:Raycast(target + normal * 2, -normal * 4, params)
			if hit and hit.Normal:Dot(normal) > 0.8 and hit.Instance.Material == Enum.Material.Limestone then
				-- Extra offset clears the shallow non-queryable stone veneer.
				local at = hit.Position + normal * 0.23
				if last then
					beam(decor, "Open-looking masonry fissure", last, at, 0.12, dark, Enum.Material.Slate)
					beam(
						decor,
						"Chipped fissure branch",
						at,
						at + tangent * rng:NextNumber(-0.65, 0.65) + Vector3.yAxis * 0.38,
						0.085,
						dark,
						Enum.Material.Slate
					)
					count += 1
				end
				last = at
			else
				last = nil
			end
		end
	end
	return count
end
function Kit.apply(root, defenses, towers, citadel, service, gatehouse, underground)
	local decor = Instance.new("Folder")
	decor.Name = "C8.1 Advanced abandonment details"
	decor.Parent = root
	local rng = Random.new(190810)
	local merlons = ruinedMerlons(defenses, decor, rng) + ruinedMerlons(towers, decor, rng)
	local panes, glassShards = shatter(decor, citadel, service, rng)
	local furniture = 0
	for _, area in
		{
			citadel,
			service.Barracks,
			service.Armory,
			service.Kitchens,
			service.Stores,
			towers,
			gatehouse,
			underground,
		}
	do
		furniture += brokenFurniture(decor, area, rng)
	end
	local rubble = 0
	for _, center in
		{
			Vector3.new(-62, 0, -102.6),
			Vector3.new(114, 0, 48),
			Vector3.new(-114, 0, -39),
			Vector3.new(-73, 0, 102.5),
			Vector3.new(-73, 0, 39),
			Vector3.new(74, 0, -23),
			Vector3.new(11, 6, -79),
		}
	do
		rubble += floorScatter(
			decor,
			rng,
			center,
			23,
			2.4,
			rock,
			Enum.Material.Slate,
			"Collapsed stone or roofing debris"
		)
	end
	for _, center in
		{ Vector3.new(-74, 0, 40), Vector3.new(72, 0, -23), Vector3.new(11, 6, -78), Vector3.new(76, 0, 38) }
	do
		rubble += floorScatter(
			decor,
			rng,
			center,
			12,
			1.6,
			wood,
			Enum.Material.WoodPlanks,
			"Fallen splintered furniture"
		)
	end
	for _, center in
		{
			Vector3.new(-73, 0, 40),
			Vector3.new(74, 0, -24),
			Vector3.new(12, 6, -63),
			Vector3.new(24, 16, -85),
		}
	do
		rubble += floorScatter(
			decor,
			rng,
			center,
			10,
			1.15,
			glassColor,
			Enum.Material.Glass,
			"Fallen glazing shard"
		)
	end
	local sites = {}
	for _, x in { -86, -72, -55, -30, 27, 55, 78 } do
		table.insert(sites, { Vector3.new(x, 0, -100), -Vector3.zAxis, 10.5 })
	end
	for _, side in { -1, 1 } do
		for _, z in { -68, -42, -15, 12, 38, 65 } do
			table.insert(sites, { Vector3.new(side * 112, 0, z), Vector3.xAxis * side, 9.5 })
		end
		for _, z in { -96, 96 } do
			table.insert(sites, { Vector3.new(side * 124, 0, z + 5), Vector3.xAxis * side, 17 })
		end
	end
	for _, entry in
		{
			{ -78, 44, 1 },
			{ -56, 44, 1 },
			{ -78, 12, -1 },
			{ 74, -28, -1 },
			{ 57, -28, -1 },
			{ 76, 44, 1 },
			{
				54,
				44,
				1,
			},
		}
	do
		table.insert(sites, { Vector3.new(entry[1], 0, entry[2]), Vector3.zAxis * entry[3], 7.5 })
	end
	for _, x in { -32, 32 } do
		table.insert(sites, { Vector3.new(x, 6, -87.9), -Vector3.zAxis, 13 })
	end
	local vines, patches = growth(decor, rng, sites)
	local cracks = scarWalls(decor, rng, {
		{ Vector3.new(-67, 2, -100), -Vector3.zAxis },
		{ Vector3.new(112, 3, 52), Vector3.xAxis },
		{ Vector3.new(-112, 3, -40), -Vector3.xAxis },
		{ Vector3.new(-124, 9, -90), -Vector3.xAxis },
		{ Vector3.new(124, 8, 102), Vector3.xAxis },
		{ Vector3.new(-78, 1, 44), Vector3.zAxis },
		{ Vector3.new(77, 1, -28), -Vector3.zAxis },
	})
	local stats = {
		merlons = merlons,
		panes = panes,
		glassShards = glassShards,
		furniture = furniture,
		vines = vines,
		patches = patches,
		rubble = rubble,
		cracks = cracks,
		decor = decor,
	}
	for key, value in stats do
		if type(value) == "number" then
			decor:SetAttribute(key, value)
		end
	end
	return stats
end
return Kit
