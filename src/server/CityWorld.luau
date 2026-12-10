local Plan = require(script.Parent.CityPlan)

local World = {}
local groundStyle = { Color3.fromRGB(106, 128, 93), Enum.Material.Grass }
local roadStyle = {
	axis = { Color3.fromRGB(158, 143, 113), Enum.Material.Ground },
	street = { Color3.fromRGB(140, 130, 108), Enum.Material.Ground },
	service = { Color3.fromRGB(130, 117, 93), Enum.Material.Ground },
	lane = { Color3.fromRGB(126, 118, 96), Enum.Material.Ground },
	verge = { Color3.fromRGB(112, 129, 92), Enum.Material.Grass },
}
local marketStyle = { Color3.fromRGB(157, 144, 119), Enum.Material.Ground }

local function folder(parent, name)
	local item = Instance.new("Folder")
	item.Name = name
	item.Parent = parent
	return item
end

local function finish(part, name, parent, size, frame, style, solid)
	part.Name = name
	part.Size = size
	part.CFrame = frame
	part.Color = style[1]
	part.Material = style[2]
	part.Anchored = true
	part.CanCollide = solid
	part.CanQuery = solid
	part.CanTouch = false
	part.CastShadow = solid
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function tile(parent, name, bounds, style, grade)
	local x = (bounds.x1 + bounds.x2) / 2
	local z = (bounds.z1 + bounds.z2) / 2
	local width, depth = bounds.x2 - bounds.x1, bounds.z2 - bounds.z1
	local a, b = grade(bounds.z1), grade(bounds.z2)
	local low, rise = math.min(a, b), math.abs(b - a)
	local bottom = -18
	finish(
		Instance.new("Part"),
		name,
		parent,
		Vector3.new(width, low - bottom, depth),
		CFrame.new(x, (low + bottom) / 2, z),
		style,
		true
	)
	if rise > 0 then
		-- Wedge rises toward local +Z. The horizontal base meets its underside.
		local frame = CFrame.new(x, low + rise / 2, z) * CFrame.Angles(0, if b > a then 0 else math.pi, 0)
		finish(
			Instance.new("WedgePart"),
			name .. " slope",
			parent,
			Vector3.new(width, rise, depth),
			frame,
			style,
			true
		)
	end
end

local function applyCuts(cuts, low, high, a, b)
	if a > low and a < high then
		cuts[a] = true
	end
	if b > low and b < high then
		cuts[b] = true
	end
end

local function sortedCuts(cuts)
	local result = {}
	for value in cuts do
		table.insert(result, value)
	end
	table.sort(result)
	return result
end

local function gradeGround(parent, region, surfaces)
	local zCuts = { [region.z1] = true, [region.z2] = true }
	for _, level in Plan.Grades do
		applyCuts(zCuts, region.z1, region.z2, level.z, level.z)
	end
	for _, surface in surfaces do
		local bounds = surface.bounds
		if Plan.overlaps(bounds, region) then
			applyCuts(zCuts, region.z1, region.z2, bounds.z1, bounds.z2)
		end
	end
	local zs = sortedCuts(zCuts)
	for j = 2, #zs do
		local row = Plan.rect(region.x1, region.x2, zs[j - 1], zs[j])
		local xCuts = { [row.x1] = true, [row.x2] = true }
		local active = {}
		for _, surface in surfaces do
			local bounds = surface.bounds
			if Plan.overlaps(bounds, row) then
				applyCuts(xCuts, row.x1, row.x2, bounds.x1, bounds.x2)
				table.insert(active, surface)
			end
		end
		local xs = sortedCuts(xCuts)
		for i = 2, #xs do
			local bounds = Plan.rect(xs[i - 1], xs[i], zs[j - 1], zs[j])
			local x, z = (bounds.x1 + bounds.x2) / 2, (bounds.z1 + bounds.z2) / 2
			local name, style, height = "Ground", groundStyle, Plan.grade
			for _, surface in active do
				if Plan.contains(surface.bounds, x, z) then
					name, style, height = surface.name, surface.style, surface.height or Plan.grade
					break
				end
			end
			tile(parent, name, bounds, style, height)
		end
	end
end

local function marker(parent, name, bounds, color)
	local cuts = { [bounds.z1] = true, [bounds.z2] = true }
	for _, level in Plan.Grades do
		applyCuts(cuts, bounds.z1, bounds.z2, level.z, level.z)
	end
	local zs = sortedCuts(cuts)
	for i = 2, #zs do
		local a, b = zs[i - 1], zs[i]
		local ay, by = Plan.grade(a), Plan.grade(b)
		local length = math.sqrt((b - a) ^ 2 + (by - ay) ^ 2)
		local frame = CFrame.new((bounds.x1 + bounds.x2) / 2, (ay + by) / 2 + 0.028, (a + b) / 2)
			* CFrame.Angles(-math.atan2(by - ay, b - a), 0, 0)
		finish(
			Instance.new("Part"),
			name,
			parent,
			Vector3.new(bounds.x2 - bounds.x1, 0.025, length),
			frame,
			{ color, Enum.Material.SmoothPlastic },
			false
		)
	end
end

local function outline(parent, bounds, color)
	local x1, x2, z1, z2 = bounds.x1, bounds.x2, bounds.z1, bounds.z2
	local w = 0.45
	marker(parent, "West boundary", Plan.rect(x1, x1 + w, z1, z2), color)
	marker(parent, "East boundary", Plan.rect(x2 - w, x2, z1, z2), color)
	marker(parent, "North boundary", Plan.rect(x1 + w, x2 - w, z1, z1 + w), color)
	marker(parent, "South boundary", Plan.rect(x1 + w, x2 - w, z2 - w, z2), color)
end

local function label(parent, site, color)
	local bounds = site.bounds
	local x = (bounds.x1 + bounds.x2) / 2
	local z = (bounds.z1 + bounds.z2) / 2
	local anchor = finish(
		Instance.new("Part"),
		"Planning label",
		parent,
		Vector3.new(0.2, 0.2, 0.2),
		CFrame.new(x, Plan.grade(z) + 2, z),
		{ color, Enum.Material.SmoothPlastic },
		false
	)
	anchor.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 46)
	gui.MaxDistance = 64
	gui.Parent = anchor
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundColor3 = Color3.fromRGB(31, 34, 31)
	title.BackgroundTransparency = 0.22
	title.TextColor3 = Color3.fromRGB(249, 242, 220)
	title.Font = Enum.Font.GothamMedium
	title.TextSize = 14
	title.TextWrapped = true
	title.Text = site.name .. "\n" .. (if site.kind == "Square" then "Public crossing" else "Reservation")
	title.Parent = gui
end

function World.build(root, works)
	works = works or {}
	local roadFinishes = works.RoadStyles or roadStyle
	local ground = folder(root, "Ground and streets")
	local markers = folder(root, "Planning reservations")
	local surfaces = {}
	for _, segment in Plan.Roads do
		table.insert(surfaces, {
			name = segment.name,
			style = roadFinishes[segment.class],
			bounds = Plan.roadBounds(segment),
			priority = Plan.RoadClasses[segment.class].priority,
		})
	end
	table.insert(surfaces, {
		name = "Market square",
		style = works.MarketStyle or marketStyle,
		bounds = Plan.Market,
		priority = 6,
	})
	for _, surface in works.Surfaces or {} do
		table.insert(surfaces, surface)
	end
	table.sort(surfaces, function(a, b)
		if a.priority == b.priority then
			return a.name < b.name
		end
		return a.priority > b.priority
	end)
	for _, region in Plan.Ground do
		gradeGround(ground, region, surfaces)
	end

	local districts = {}
	for _, district in Plan.Districts do
		local group = folder(markers, district.name)
		group:SetAttribute("RoadAccess", district.access)
		districts[district.name] = { group = group, color = Color3.fromRGB(table.unpack(district.color)) }
	end
	for _, site in Plan.Sites do
		if works.CompletedSites and works.CompletedSites[site.name] then
			continue
		end
		local district = districts[site.district]
		local reservation = folder(district.group, site.name)
		reservation:SetAttribute("Purpose", site.purpose)
		reservation:SetAttribute("Use", site.kind)
		outline(reservation, site.bounds, district.color)
		label(reservation, site, district.color)
		if site.entry then
			reservation:SetAttribute(
				"Frontage",
				Vector3.new(site.entry.x, Plan.grade(site.entry.z), site.entry.z)
			)
			marker(
				reservation,
				"Entrance approach",
				Plan.accessBounds(site.entry),
				district.color:Lerp(groundStyle[1], 0.45)
			)
		end
	end

	local spawn = Instance.new("SpawnLocation")
	local x, z = Plan.Spawn.x, Plan.Spawn.z
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	finish(
		spawn,
		"South road arrival",
		root,
		Vector3.new(7, 0.2, 7),
		CFrame.new(x, Plan.grade(z) + 0.1, z),
		groundStyle,
		false
	)
	return { Ground = ground, Markers = markers, Spawn = spawn }
end

return World
