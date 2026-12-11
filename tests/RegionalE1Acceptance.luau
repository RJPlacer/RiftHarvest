local Plan = require(script.Parent.RegionalE1Plan)

local Checks = {}
local probes = {
	{ min = Vector3.new(-4, -16, -156), max = Vector3.new(4, 8, -144) },
	{ min = Vector3.new(-84, -20, 4), max = Vector3.new(-76, 4, 12) },
	{ min = Vector3.new(24, -20, -60), max = Vector3.new(32, -4, -56) },
	{ min = Vector3.new(208, -16, 552), max = Vector3.new(216, -4, 560) },
	{ min = Vector3.new(-8, -20, 736), max = Vector3.new(8, 4, 740) },
}

function Checks.snapshot(terrain)
	local cells = {}
	for _, probe in probes do
		local region = Region3.new(probe.min, probe.max)
		local materials, occupancy = terrain:ReadVoxels(region, Plan.Cell)
		for x = 1, materials.Size.X do
			for y = 1, materials.Size.Y do
				for z = 1, materials.Size.Z do
					table.insert(cells, materials[x][y][z])
					table.insert(cells, occupancy[x][y][z])
				end
			end
		end
	end
	return cells
end

function Checks.run(region, city, fortress, protected)
	local report = Instance.new("Folder")
	report.Name = "RegionalE1Report"
	report.Parent = region.Model
	local passed, failed, samples = 0, 0, 0
	local function check(name, ok, detail)
		report:SetAttribute(name, ok)
		if ok then
			passed += 1
		else
			failed += 1
			warn(string.format("[E1 FAIL] %s | %s", name, detail))
		end
	end

	local terrain = workspace.Terrain
	local after = Checks.snapshot(terrain)
	local identical = #protected == #after
	for i, value in protected do
		identical = identical and value == after[i]
	end
	check(
		"ProtectedTerrainCells",
		identical,
		"Native cells in the C7 shafts, escape, culvert and croft seam retained their state"
	)
	check(
		"InheritedCityReady",
		city:GetAttribute("D10Ready") == true and fortress.Name == "C9 Fallen Fortress",
		"D10 and the fixed C9 fortress must already pass"
	)
	local allocation = Plan.Bounds
	local total = (allocation.x2 - allocation.x1)
		* (allocation.z2 - allocation.z1)
		* (allocation.y2 - allocation.y1)
	check(
		"NativeTerrainReady",
		region.Model:GetAttribute("TerrainReady") == true
			and region.Model:GetAttribute("VoxelCount") == total / Plan.Cell ^ 3,
		"All regional voxels were allocated once"
	)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.RespectCanCollide = true
	params.IgnoreWater = true
	params.FilterDescendantsInstances = { terrain, region.Crossings, city }
	for _, z in { 737.6, 739.8, 740.2, 743.0, 755.5 } do
		local ok = true
		for _, x in { -8.55, 0, 8.55 } do
			local y = Plan.Join.y
			local hit = workspace:Raycast(Vector3.new(x, y + 0.74, z), Vector3.new(0, -1.49, 0), params)
			ok = ok and hit ~= nil and math.abs(hit.Position.Y - y) <= 0.12 and hit.Instance ~= terrain
		end
		check("CroftSeam" .. math.floor(z * 10), ok, "Exact-height supported road seam and full usable width")
	end

	params.FilterDescendantsInstances = { terrain, region.Model, city }
	local function walk(x, z, expected, underRoof)
		samples += 1
		local origin = Vector3.new(x, expected + (if underRoof then 6.0 else 5.2), z)
		local down = workspace:Raycast(origin, Vector3.new(0, -9.1, 0), params)
		if not down or math.abs(down.Position.Y - expected) > 2.8 or down.Normal.Y < 0.70 then
			return false
		end
		local ceiling =
			workspace:Raycast(down.Position + Vector3.new(0, 0.15, 0), Vector3.new(0, 7.73, 0), params)
		return ceiling == nil
	end

	local function route(points, clearance, underRoof)
		local okay, first = true, ""
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			local delta = Vector2.new(b.x - a.x, b.z - a.z)
			local normal = Vector2.new(-delta.Y, delta.X).Unit
			local count = math.ceil(delta.Magnitude / 5.6)
			for j = 0, count do
				local t = j / count
				for _, side in { -1, 0, 1 } do
					local p = Vector2.new(a.x, a.z) + delta * t + normal * side * clearance
					if not walk(p.X, p.Y, a.y + (b.y - a.y) * t, underRoof) then
						if okay then
							first = string.format(" near X=%.1f Z=%.1f", p.X, p.Y)
						end
						okay = false
					end
				end
			end
		end
		return okay, first
	end

	-- The city seam is checked separately above so this probe starts just south of that boundary.
	for i, trail in Plan.Routes do
		local points = table.clone(trail.points)
		if i == 1 then
			points[1] = { x = Plan.Join.x, z = Plan.Join.z + 0.25, y = Plan.Join.y }
		end
		local supported, position = route(points, trail.halfWidth - 1.65, false)
		check("RegionalRoute" .. i, supported, trail.name .. " needs support and headroom" .. position)
	end
	local mineOK, minePosition = route(Plan.Cave.points, 2.9, true)
	check("MineRoute", mineOK, "Walkable mine and return route" .. minePosition)
	params.FilterDescendantsInstances = { terrain }
	local roof = workspace:Raycast(Vector3.new(-340, 33, 1225), Vector3.new(0, 23, 0), params)
	check("SolidMineRoof", roof ~= nil, "The passage has a real hillside cap above the traversable void")

	params.IgnoreWater = false
	for i, p in { { -88, 961 }, { 210, 1092 }, { 350, 1118 } } do
		local hit =
			workspace:Raycast(Vector3.new(p[1], Plan.WaterY + 7, p[2]), Vector3.new(0, -15, 0), params)
		check(
			"WaterBody" .. i,
			hit ~= nil
				and hit.Material == Enum.Material.Water
				and math.abs(hit.Position.Y - Plan.WaterY) <= 2.8,
			"River, central lake and outlet share the planned water datum"
		)
	end
	local treeCount = region.Model:GetAttribute("TreeCount")
	check(
		"BoundedVegetation",
		treeCount >= 45 and treeCount <= Plan.TreeBudget,
		"Native woodland visible within the planned scenery budget"
	)
	check(
		"StreamingPreserved",
		workspace.StreamingEnabled
			and workspace.StreamingMinRadius == 64
			and workspace.StreamingTargetRadius == 192,
		"Same streaming radii as D10"
	)

	report:SetAttribute("Passed", passed)
	report:SetAttribute("Failed", failed)
	report:SetAttribute("RouteSamples", samples)
	print(string.format("[E1 RESULT] %d PASS / %d FAIL (%d route samples)", passed, failed, samples))
	return failed
end

return Checks
