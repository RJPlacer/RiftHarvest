local Plan = require("../src/server/CityPlan")

local function enclosed(outer, inner)
	return Plan.contains(outer, inner.x1, inner.z1) and Plan.contains(outer, inner.x2, inner.z2)
end

local function groundCovers(bounds)
	local area = 0
	for _, region in Plan.Ground do
		local width = math.max(0, math.min(bounds.x2, region.x2) - math.max(bounds.x1, region.x1))
		local depth = math.max(0, math.min(bounds.z2, region.z2) - math.max(bounds.z1, region.z1))
		area += width * depth
	end
	return area == (bounds.x2 - bounds.x1) * (bounds.z2 - bounds.z1)
end

for index, region in Plan.Ground do
	assert(region.x1 < region.x2 and region.z1 < region.z2, "Invalid ground bounds")
	assert(not Plan.overlaps(region, Plan.Fortress), "New terrain intrudes on C9")
	for other = index + 1, #Plan.Ground do
		assert(not Plan.overlaps(region, Plan.Ground[other]), "Terrain regions overlap")
	end
end
assert(Plan.Nodes.Keep.z == Plan.Fortress.z2 and Plan.Nodes.Keep.x == 0, "South gate alignment")
assert(Plan.Nodes.NorthSeam.z == Plan.Fortress.z1, "North approach alignment")
assert(Plan.grade(Plan.Fortress.z1) == 0 and Plan.grade(Plan.Fortress.z2) == 0, "Meadow grade")
for index = 2, #Plan.Grades do
	local a, b = Plan.Grades[index - 1], Plan.Grades[index]
	assert(b.z > a.z and math.abs(b.y - a.y) / (b.z - a.z) <= 1 / 7, "Grade transitions must be walkable")
end
print("PASS D1 ground boundaries, seam grades and slopes")

local roadByName, neighbors = {}, {}
for name in Plan.Nodes do
	neighbors[name] = {}
end
for _, road in Plan.Roads do
	local a, b = Plan.Nodes[road.from], Plan.Nodes[road.to]
	assert((a.x == b.x) ~= (a.z == b.z), "Road must follow one axis: " .. road.name)
	assert(not roadByName[road.name], "Duplicate road: " .. road.name)
	roadByName[road.name] = road
	table.insert(neighbors[road.from], road.to)
	table.insert(neighbors[road.to], road.from)
	local bounds = Plan.roadBounds(road)
	assert(
		groundCovers(bounds) and not Plan.overlaps(bounds, Plan.Fortress),
		"Road outside city ground: " .. road.name
	)
end

local visited = { Keep = true }
local queue = { "Keep" }
local nextIndex = 1
while nextIndex <= #queue do
	for _, neighbor in neighbors[queue[nextIndex]] do
		if not visited[neighbor] then
			visited[neighbor] = true
			table.insert(queue, neighbor)
		end
	end
	nextIndex += 1
end
for name in Plan.Nodes do
	assert(visited[name], "Disconnected node: " .. name)
end

local districts, useCount = {}, {}
for index, district in Plan.Districts do
	assert(visited[district.access], "District disconnected: " .. district.name)
	districts[district.name] = district
	useCount[district.name] = 0
	if district.bounds then
		assert(groundCovers(district.bounds), "District outside city ground: " .. district.name)
		for other = index + 1, #Plan.Districts do
			local bounds = Plan.Districts[other].bounds
			assert(not bounds or not Plan.overlaps(district.bounds, bounds), "District bounds overlap")
		end
	end
end
print("PASS D1 connected road graph and district access")

local names = {}
for index, site in Plan.Sites do
	local district = districts[site.district]
	local bounds = site.bounds
	assert(not names[site.name] and #site.purpose > 0 and district, "Incomplete or duplicate reservation")
	names[site.name] = true
	useCount[site.district] += 1
	assert(
		bounds.x1 < bounds.x2 and bounds.z1 < bounds.z2 and groundCovers(bounds),
		"Site outside city ground: " .. site.name
	)
	assert(not district.bounds or enclosed(district.bounds, bounds), "Site outside district: " .. site.name)
	for other = index + 1, #Plan.Sites do
		assert(not Plan.overlaps(bounds, Plan.Sites[other].bounds), "Site overlap: " .. site.name)
	end
	for _, road in Plan.Roads do
		local sharesStreet = site.kind == "Square" or (site.kind == "Gate" and road.class == "axis")
		assert(
			sharesStreet or not Plan.overlaps(bounds, Plan.roadBounds(road)),
			site.name .. " overlaps " .. road.name
		)
	end
	if site.kind == "Building" then
		assert(
			site.entry and bounds.x2 - bounds.x1 >= 18 and bounds.z2 - bounds.z1 >= 18,
			"Building envelope or access too small: " .. site.name
		)
		assert(
			Plan.grade(bounds.z1) == Plan.grade(bounds.z2),
			"Building plot straddles grade break: " .. site.name
		)
	end
	local e = site.entry
	if e then
		local entrance = Plan.accessBounds(e)
		local adjacentRoad = Plan.roadBounds(roadByName[e.road])
		assert((e.x == e.toX) ~= (e.z == e.toZ) and e.width >= 6, "Inadequate frontage: " .. site.name)
		assert(
			Plan.contains(bounds, e.x, e.z) and not Plan.overlaps(bounds, entrance),
			"Entrance not on plot edge: " .. site.name
		)
		local hx, hz = if e.x == e.toX then e.width / 2 else 0, if e.z == e.toZ then e.width / 2 else 0
		assert(
			Plan.contains(adjacentRoad, e.toX - hx, e.toZ - hz)
				and Plan.contains(adjacentRoad, e.toX + hx, e.toZ + hz),
			"Full entrance width does not reach its street: " .. site.name
		)
		assert(groundCovers(entrance), "Unsupported entrance corridor: " .. site.name)
		for _, other in Plan.Sites do
			assert(not Plan.overlaps(entrance, other.bounds), site.name .. " entrance crosses " .. other.name)
		end
	end
end
for name, count in useCount do
	assert(count > 0, "District has no reservations: " .. name)
end
print(string.format("PASS D1 %d reservation envelopes and frontages", #Plan.Sites))
