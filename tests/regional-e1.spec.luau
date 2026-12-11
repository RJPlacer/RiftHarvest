local Plan = require("../src/server/RegionalE1Plan")
local Profile = require("../src/server/RegionalTerrainProfile")
local City = require("../src/server/CityPlan")
local Crofts = require("../src/server/CityOutskirtsPlan")
local Stream = require("../src/server/CityStreetPlan")

local field = Profile.create(Plan)
local bounds = Plan.Bounds
assert(bounds.z1 == Crofts.EndZ and Plan.Join.z == Crofts.EndZ, "New terrain writes begin at the croft edge")
assert(
	Plan.Join.y == Crofts.Grade + 0.02 and Plan.Join.width == Crofts.Road.x2 - Crofts.Road.x1,
	"E1 meets the existing road datum and width"
)
for _, edge in bounds do
	assert(edge % Plan.Cell == 0, "Terrain envelope is aligned to the Roblox voxel lattice")
end
assert(Plan.Cell == 4 and Plan.Chunk % Plan.Cell == 0, "Chunks preserve native grid spacing")
assert(not City.overlaps(bounds, City.Fortress), "Terrain protects the cellar and northern escape reserve")
for _, old in City.Ground do
	assert(not City.overlaps(bounds, old), "Terrain protects the accepted city surface")
end
for _, channel in Stream.Channel do
	assert(not City.overlaps(bounds, channel.bounds), "Terrain protects the city drainage")
end

for _, dx in { -3, 0, 3 } do
	for _, dz in { -3, 0, 3 } do
		local junction = Plan.Junction
		local sample = field.column(junction.x + dx, junction.z + dz)
		assert(
			not sample.water and sample.roadEdge < 0 and math.abs(sample.height - junction.y) < 1,
			"Inspection spawn needs a dry and level footprint at the road junction"
		)
	end
end

local routeSamples = 0
for _, route in Plan.Routes do
	for i = 2, #route.points do
		local a, b = route.points[i - 1], route.points[i]
		local dx, dz = b.x - a.x, b.z - a.z
		local len = math.sqrt(dx * dx + dz * dz)
		assert(len > 0 and math.abs(b.y - a.y) / len <= 0.17, route.name .. " has a manageable grade")
		local count = math.ceil(len / 4)
		for j = 0, count do
			for _, side in { -1, 0, 1 } do
				local t, shoulder = j / count, (route.halfWidth - 1.3) * side
				local x, z = a.x + dx * t - dz / len * shoulder, a.z + dz * t + dx / len * shoulder
				local expected = a.y + (b.y - a.y) * t
				local sample = field.column(x, z)
				assert(
					x >= bounds.x1 and x <= bounds.x2 and z >= bounds.z1 - 2 and z <= bounds.z2,
					route.name .. " stays inside the usable allocation"
				)
				local bridge = math.abs(x - Plan.Bridge.x) <= Plan.Bridge.width / 2
					and z >= Plan.Bridge.z1
					and z <= Plan.Bridge.z2
				assert(bridge or not sample.water, route.name .. " stays dry outside the bridge")
				assert(
					bridge or math.abs(sample.height - expected) < 1.25,
					string.format(
						"%s is off its grade near %.1f, %.1f: %.2f expected %.2f",
						route.name,
						x,
						z,
						sample.height,
						expected
					)
				)
				routeSamples += 1
			end
		end
	end
end

local caveSamples = 0
for i = 2, #Plan.Cave.points do
	local a, b = Plan.Cave.points[i - 1], Plan.Cave.points[i]
	local dx, dz = b.x - a.x, b.z - a.z
	local len = math.sqrt(dx * dx + dz * dz)
	local n = math.ceil(len / 2.5)
	for j = 0, n do
		for _, edge in { -3, 0, 3 } do
			local t = j / n
			local x = a.x + dx * t - dz / len * edge
			local z = a.z + dz * t + dx / len * edge
			local sample = field.column(x, z)
			assert(
				sample.caveFloor and sample.caveCeiling and sample.caveWidth > 0.99,
				"Cave has width for two avatars"
			)
			assert(sample.caveCeiling - sample.caveFloor > 11, "Cave cut leaves continuous headroom")
			assert(
				not sample.water and sample.height + 1.1 >= sample.caveFloor,
				string.format(
					"Cave floor stays dry and supported near %.1f, %.1f (grade %.1f)",
					x,
					z,
					sample.height
				)
			)
			local _, base = Profile.voxel(sample, sample.caveFloor - Plan.Cell, Plan.Cell)
			local _, air = Profile.voxel(sample, sample.caveFloor + 4, Plan.Cell)
			assert(base > 0.6 and air < 0.1, "Mine raster has stone below and an open bore above")
			caveSamples += 1
		end
	end
end
local cap = field.column(-340, 1225)
assert(cap.caveCeiling and cap.height > cap.caveCeiling + 9, "Natural terrain carries a solid mine cap")

local waterSamples = 0
for _, p in { { -88, 961 }, { 210, 1092 }, { 350, 1118 } } do
	local c = field.column(p[1], p[2])
	assert(
		c.water == Plan.WaterY and c.height <= Plan.WaterY - Plan.Cell,
		"River, lake and outlet have sufficient water depth"
	)
	local _, solid, liquid = Profile.voxel(c, Plan.WaterY - Plan.Cell, Plan.Cell)
	assert(solid == 0 and liquid >= 0.98, "Water channel fills a full cell above the bed")
	waterSamples += 1
end

local highest, lowest = -math.huge, math.huge
for z = bounds.z1, bounds.z2, 8 do
	for x = bounds.x1, bounds.x2, 8 do
		local sample = field.column(x, z)
		assert(
			sample.height >= bounds.y1 + Plan.Cell and sample.height <= bounds.y2 - Plan.Cell,
			"Natural terrain stays inside the Y envelope"
		)
		highest, lowest = math.max(highest, sample.height), math.min(lowest, sample.height)
		if x == bounds.x1 or x == bounds.x2 or z == bounds.z2 then
			assert(sample.height < -22, "Terrain tapers toward distant outer edges")
		end
	end
end
assert(highest >= 73 and lowest <= -30, "Region has significant mountain and valley relief")

local placements = Profile.trees(Plan, field)
local again = Profile.trees(Plan, Profile.create(Plan))
assert(
	#placements >= 45 and #placements <= Plan.TreeBudget and #placements == #again,
	"Bounded and repeatable trees"
)
for i, tree in placements do
	assert(
		tree.x == again[i].x
			and tree.z == again[i].z
			and tree.height == again[i].height
			and tree.yaw == again[i].yaw,
		"Tree samples repeat for identical seeds"
	)
	local c = field.column(tree.x, tree.z)
	assert(
		c.roadEdge > 9 and not c.water and c.caveWidth == 0,
		"Trees respect the road, water and cave buffers"
	)
end
for _, zone in Plan.Zones do
	assert(
		City.contains(bounds, zone.x1, zone.z1) and City.contains(bounds, zone.x2, zone.z2),
		zone.name .. " fits the region"
	)
	assert(zone.tier >= 1 and zone.tier <= 4, zone.name .. " has a valid regional tier")
end
print(
	string.format(
		"PASS: E1 %d route, %d mine, %d water samples, %d tree sites; terrain %.1f to %.1f studs",
		routeSamples,
		caveSamples,
		waterSamples,
		#placements,
		lowest,
		highest
	)
)
