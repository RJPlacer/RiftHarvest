-- [Origins19.0-A4] Grounded, bounded landscape details for the existing cemetery.
local Scenery = require(script.Parent.Scenery)
local Landscape = {}
local origin = Vector3.new(-650, 0, -1065)
local grass = Color3.fromRGB(85, 105, 59)
local fern = Color3.fromRGB(65, 88, 47)
local lichen = Color3.fromRGB(106, 118, 75)
local stone = Color3.fromRGB(112, 114, 107)
local pale = Color3.fromRGB(146, 143, 129)
local dark = Color3.fromRGB(63, 70, 62)

function Landscape.build(parent)
	local details = Instance.new("Folder")
	details.Name, details.Parent = "Last Light weathered gardens", parent
	local rng = Random.new(190004)
	local count, clusters, skipped = 0, 0, 0
	local function part(name, at, size, tint, material, solid, rotation: CFrame?, shape: Enum.PartType?)
		local obj = Scenery.part(
			details,
			name,
			size,
			CFrame.new(origin + at) * (rotation or CFrame.identity),
			tint,
			material,
			solid,
			shape
		)
		if not solid then
			obj.CastShadow = false
		end
		count += 1
		return obj
	end
	local function leaf(name, a, b, width, tint)
		local delta = b - a
		local up = if math.abs(delta.Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
		local wedge = Instance.new("WedgePart")
		wedge.Name = name
		wedge.Size = Vector3.new(width, 0.09, delta.Magnitude)
		wedge.CFrame = CFrame.lookAt(origin + (a + b) / 2, origin + b, up)
		wedge.Anchored, wedge.CanCollide, wedge.CanQuery, wedge.CanTouch = true, false, false, false
		wedge.CastShadow = false
		wedge.Color, wedge.Material, wedge.Parent = tint, Enum.Material.Grass, details
		count += 1
	end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { parent }
	ray.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { parent }
	local function ground(x, z)
		local hit = workspace:Raycast(origin + Vector3.new(x, 6, z), Vector3.new(0, -7, 0), ray)
		if not hit then
			return nil
		end
		if
			hit.Instance.Name ~= "Raised burial garden"
			and hit.Instance.Name ~= "Cemetery supported ground"
		then
			return nil
		end
		return hit.Position.Y - origin.Y
	end
	local function vacant(x, y, z, width, height)
		for _, obj in
			workspace:GetPartBoundsInBox(
				CFrame.new(origin + Vector3.new(x, y + height / 2, z)),
				Vector3.new(width, height, width),
				overlap
			)
		do
			if
				obj.CanCollide
				and obj.Name ~= "Raised burial garden"
				and obj.Name ~= "Cemetery supported ground"
			then
				return false
			end
		end
		return true
	end
	local function pocket(x, z, kind)
		local y = ground(x, z)
		if not y or not vacant(x, y, z, 3.7, 1.8) then
			skipped += 1
			return
		end
		clusters += 1
		-- Small rooted hummocks vary garden elevations, while the original floor supports walking.
		-- These are cosmetic, not new terrain voxels or additional collision surfaces.
		local radius = rng:NextNumber(2.1, 3.1)
		part(
			"Rooted moss hummock",
			Vector3.new(x, y - 0.12, z),
			Vector3.new(radius, 0.62, radius * 0.83),
			grass:Lerp(lichen, rng:NextNumber(0, 0.4)),
			Enum.Material.Grass,
			false,
			nil,
			Enum.PartType.Ball
		)
		local base = Vector3.new(x, y + 0.19, z)
		for i = 1, 5 do
			local angle = i * 2.4 + rng:NextNumber(-0.25, 0.25)
			local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local a = base + radial * rng:NextNumber(0, 0.35)
			local b = a + radial * rng:NextNumber(0.4, 0.75) + Vector3.new(0, rng:NextNumber(0.45, 0.95), 0)
			leaf(
				"Tapered meadow grass",
				a,
				b,
				rng:NextNumber(0.12, 0.23),
				grass:Lerp(lichen, rng:NextNumber(0, 0.5))
			)
		end
		if kind == 1 then
			for i = 1, 5 do
				local a = i * math.pi * 2 / 5 + z * 0.1
				local radial = Vector3.new(math.cos(a), 0, math.sin(a))
				local tip = base + radial * 1.02 + Vector3.new(0, 0.63, 0)
				leaf("Arching fern frond", base, tip, 0.38, fern:Lerp(grass, (i % 3) * 0.17))
			end
		elseif kind == 2 then
			for _ = 1, 3 do
				local dx, dz = rng:NextNumber(-0.55, 0.55), rng:NextNumber(-0.55, 0.55)
				local h = rng:NextNumber(0.22, 0.39)
				local pt = Vector3.new(x + dx, y + 0.14, z + dz)
				part(
					"Rooted mushroom stem",
					pt + Vector3.new(0, h / 2, 0),
					Vector3.new(0.12, h, 0.12),
					pale,
					Enum.Material.SmoothPlastic,
					false
				)
				part(
					"Woodland mushroom cap",
					pt + Vector3.new(0, h, 0),
					Vector3.new(0.42, 0.21, 0.42),
					Color3.fromRGB(136, 83, 65),
					Enum.Material.SmoothPlastic,
					false,
					nil,
					Enum.PartType.Ball
				)
			end
		else
			for i = 1, 3 do
				local a = i * 2.4
				local at = base + Vector3.new(math.cos(a) * 0.48, 0.32, math.sin(a) * 0.48)
				part(
					"Low leafy groundcover",
					at,
					Vector3.new(0.95, 0.8, 0.88),
					fern:Lerp(lichen, i * 0.12),
					Enum.Material.LeafyGrass,
					false,
					nil,
					Enum.PartType.Ball
				)
			end
		end
	end
	-- Pockets between grave rows, well outside the central and transverse paths.
	for _, side in { -1, 1 } do
		for _, z in { -22, 20 } do
			for i, x in { 22.5, 35.5, 48.5 } do
				pocket(side * x, z, i)
			end
		end
		-- Outer planting belt between the side aisle (x=54..60) and the boundary (x=70).
		for i, z in { -42, -18, -9, 15, 24, 48 } do
			pocket(side * 65.7, z, 1 + i % 3)
		end
	end
	-- Two surviving cemetery yews frame the entrance courts. Rounded foliage sits on
	-- tapered cylindrical branches; no trunk is allowed in a path or on a grave.
	local function tree(x, z)
		local y = ground(x, z)
		if not y or not vacant(x, y, z, 3.8, 9) then
			skipped += 1
			return
		end
		local bark = Color3.fromRGB(76, 65, 49)
		local function branch(name, a, b, diameter, solid)
			local delta = b - a
			local up = if math.abs(delta.Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
			local cf = CFrame.lookAt((a + b) / 2, b, up).Rotation * CFrame.Angles(0, math.pi / 2, 0)
			part(
				name,
				(a + b) / 2,
				Vector3.new(delta.Magnitude, diameter, diameter),
				bark,
				Enum.Material.Wood,
				solid,
				cf,
				Enum.PartType.Cylinder
			)
		end
		local base = Vector3.new(x, y, z)
		local fork = base + Vector3.new(math.sign(x) * 0.5, 7.1, -0.35)
		local crown = fork + Vector3.new(-math.sign(x) * 0.65, 5.8, 0.5)
		branch("Rooted yew trunk", base - Vector3.new(0, 0.12, 0), fork, 1.55, true)
		branch("Upper yew trunk", fork, crown, 0.93, false)
		for i = 1, 5 do
			local a = i * 2.4 + x * 0.1
			local direction = Vector3.new(math.cos(a), 0, math.sin(a))
			branch("Exposed yew root", base + Vector3.new(0, 0.45, 0), base + direction * 2.15, 0.36, false)
			local start = fork + Vector3.new(0, i * 0.48, 0)
			local tip = start + direction * (2.8 + i % 2 * 0.85) + Vector3.new(0, 1.9, 0)
			branch("Tapered yew bough", start, tip, 0.47, false)
			for j = 1, 2 do
				local at = tip + direction * ((j - 1) * 0.78) + Vector3.new(0, 0.4 + j * 0.48, 0)
				part(
					"Irregular yew canopy",
					at,
					Vector3.new(4.4 - j * 0.45, 2.6, 3.3),
					fern:Lerp(lichen, rng:NextNumber(0.05, 0.33)),
					Enum.Material.LeafyGrass,
					false,
					CFrame.Angles(0.12 * j, a, 0),
					Enum.PartType.Ball
				)
			end
		end
		part(
			"Yew crown foliage",
			crown,
			Vector3.new(4.6, 3.4, 4.1),
			fern,
			Enum.Material.LeafyGrass,
			false,
			nil,
			Enum.PartType.Ball
		)
	end
	for _, side in { -1, 1 } do
		tree(side * 59, 56)
	end
	-- Staggered flagstone faces above the existing walkable road; no new colliders.
	-- Two alternate row layouts, with joints kept inside x=-3.8..3.8.
	for row = 0, 30 do
		local z = -56.5 + row * 4
		local edges = if row % 2 == 0 then { -3.8, -1.28, 1.25, 3.8 } else { -3.8, -2.52, 0, 2.52, 3.8 }
		for j = 1, #edges - 1 do
			local x1, x2 = edges[j], edges[j + 1]
			part(
				"Individual worn flagstone face",
				Vector3.new((x1 + x2) / 2, 0.81, z),
				Vector3.new(x2 - x1 - 0.1, 0.045, 3.87),
				stone:Lerp(pale, rng:NextNumber(0.03, 0.43)),
				Enum.Material.Slate,
				false
			)
		end
		if row % 4 == 2 then
			part(
				"Moss in recessed paving joint",
				Vector3.new(if row % 2 == 0 then -1.28 else 0, 0.835, z + 1.65),
				Vector3.new(0.11, 0.018, 0.57),
				lichen,
				Enum.Material.Grass,
				false
			)
		end
	end
	-- Weathering is attached to actual outer side-wall faces of the two mausoleums.
	-- The wall centers are +/-30 +/-8.2, width 1.6: outside faces are at +/-39.
	for _, side in { -1, 1 } do
		local x = side * 39.025
		for i = 1, 5 do
			local z = -61 + i * 1.95
			part(
				"Damp masonry discoloration",
				Vector3.new(x, 1.55 + i % 3 * 0.26, z),
				Vector3.new(0.065, 0.52 + i % 3 * 0.19, 0.7 + i % 2 * 0.35),
				dark:Lerp(lichen, i * 0.075),
				Enum.Material.Limestone,
				false,
				nil,
				Enum.PartType.Ball
			)
		end
		-- A short branching fracture follows the wall surface, not the doorway.
		local points = {
			Vector3.new(x, 7.5, -59.1),
			Vector3.new(x, 6.7, -58.6),
			Vector3.new(x, 5.9, -59.0),
			Vector3.new(x, 4.9, -58.45),
			Vector3.new(x, 4.3, -58.7),
		}
		for j = 1, #points - 1 do
			local a, b = points[j], points[j + 1]
			local line = Scenery.part(
				details,
				"Weathered stone fracture",
				Vector3.new(0.05, 0.075, (b - a).Magnitude + 0.04),
				CFrame.lookAt(origin + (a + b) / 2, origin + b),
				dark,
				Enum.Material.Slate,
				false
			)
			line.CastShadow = false
			count += 1
		end
		for i = 1, 6 do
			local y = 9.0 - i * 0.68
			local z = -62 + math.sin(i * 0.75) * 0.65
			part(
				"Trailing ivy on shaded masonry",
				Vector3.new(x + side * 0.07, y, z),
				Vector3.new(0.24, 0.72, 0.58),
				fern:Lerp(lichen, (i % 3) * 0.14),
				Enum.Material.LeafyGrass,
				false,
				nil,
				Enum.PartType.Ball
			)
		end
	end
	details:SetAttribute("LandscapeDetailParts", count)
	details:SetAttribute("PlantingClusters", clusters)
	details:SetAttribute("SkippedPlantingPockets", skipped)
	parent:SetAttribute("LandscapeRevision", "19.0-A4")
	print(string.format("[Origins19.0-A4] planted=%d skipped=%d detailParts=%d", clusters, skipped, count))
end

-- Studio audit includes the actual crypt after it is built; never changes gameplay.
-- [Origins19.0-A5] Connect the 0.78-stud cemetery path to the 1.4-stud royal road.
-- The road begins at local Z=68. Keep the step within the last 1.2 studs of the path.
function Landscape.finish(parent)
	local root = parent.Parent or parent
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root, workspace.Terrain }
	params.RespectCanCollide = true
	local function surface(x, z)
		return workspace:Raycast(origin + Vector3.new(x, 5, z), Vector3.new(0, -6, 0), params)
	end
	local inside = surface(0, 65.8)
	local outside = surface(0, 69)
	if
		inside
		and outside
		and math.abs(inside.Position.Y - 0.78) < 0.12
		and math.abs(outside.Position.Y - 1.4) < 0.12
	then
		local top = (inside.Position.Y + outside.Position.Y) / 2
		local bottom = inside.Position.Y - 0.02
		local step = Scenery.part(
			parent,
			"Cemetery road transition step",
			Vector3.new(10, top - bottom, 1.2),
			CFrame.new(origin + Vector3.new(0, (top + bottom) / 2, 67.4)),
			stone,
			Enum.Material.Cobblestone,
			true
		)
		step:SetAttribute("A5Transition", true)
		parent:SetAttribute("A5EntranceTransition", true)
	else
		parent:SetAttribute("A5EntranceTransition", false)
		warn("[Origins19.0-A5] Entrance grades differ from expected path/road; no step added")
	end
	-- Check the actual player route through both the entrance and rear crypt approach.
	-- The floor ray checks walkable elevation; the overhead ray checks centerline headroom.
	-- A4 continues to check the full path and stair clearance boxes.
	local samples, issues = 0, 0
	local function probe(x, z, expected)
		samples += 1
		local hit = surface(x, z)
		local clear = hit ~= nil and math.abs(hit.Position.Y - expected) < 0.18
		if clear and hit then
			local overhead =
				workspace:Raycast(hit.Position + Vector3.new(0, 0.15, 0), Vector3.new(0, 5.6, 0), params)
			clear = overhead == nil
		end
		if not clear then
			issues += 1
			warn(
				"[Origins19.0-A5] Entrance or approach needs inspection",
				origin + Vector3.new(x, expected, z)
			)
		end
	end
	for _, x in { -3, 0, 3 } do
		probe(x, 65.8, 0.78)
		probe(x, 67.4, 1.09)
		probe(x, 69, 1.4)
		probe(x, -63, 0.78)
		probe(x, -70, 0.78)
	end
	parent:SetAttribute("A5ApproachSamples", samples)
	parent:SetAttribute("A5ApproachIssues", issues)
	print(
		string.format(
			"[Origins19.0-A5] Entrance/rear approach clear: %d/%d (static probes only)",
			samples - issues,
			samples
		)
	)
end

function Landscape.audit(parent)
	if not game:GetService("RunService"):IsStudio() then
		return
	end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	local worldRoot = parent.Parent or parent
	ray.FilterDescendantsInstances = { worldRoot, workspace.Terrain }
	ray.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { worldRoot }
	local samples, issues = 0, 0
	local function probe(x, y, z, depth)
		samples += 1
		local at = origin + Vector3.new(x, y, z)
		local hit = workspace:Raycast(at + Vector3.new(0, 0.3, 0), Vector3.new(0, -0.65, 0), ray)
		local clear = hit ~= nil and math.abs(hit.Position.Y - at.Y) < 0.18
		for _, obj in
			workspace:GetPartBoundsInBox(
				CFrame.new(at + Vector3.new(0, 3.2, 0)),
				Vector3.new(2.4, 5.7, depth),
				overlap
			)
		do
			if obj.CanCollide then
				clear = false
				break
			end
		end
		local overhead = workspace:Raycast(at + Vector3.new(0, 0.4, 0), Vector3.new(0, 5.6, 0), ray)
		if overhead then
			clear = false
		end
		if not clear then
			issues += 1
			if issues <= 10 then
				warn("[Origins19.0-A4] Route obstruction", at)
			end
		end
	end
	for z = 64, -74, -2 do
		probe(0, 0.78, z, 0.65)
	end
	for i = 1, 28 do
		probe(0, 0.78 - 14.78 * i / 28, -76 - (i - 0.5), 0.4)
	end
	for z = -108, -140, -4 do
		probe(0, -14, z, 0.65)
	end
	parent:SetAttribute("A4RouteSamples", samples)
	parent:SetAttribute("A4RouteIssues", issues)
	print(
		string.format(
			"[Origins19.0-A4] Cemetery and crypt route samples clear: %d/%d; manual playtest required",
			samples - issues,
			samples
		)
	)
end
return Landscape
