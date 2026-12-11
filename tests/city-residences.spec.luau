local City = require("../src/server/CityPlan")
local Plan = require("../src/server/CityResidencePlan")

local function inside(outer, inner)
	return City.contains(outer, inner.x1, inner.z1) and City.contains(outer, inner.x2, inner.z2)
end

local sites = {}
for _, site in City.Sites do
	sites[site.name] = site
end
local envelopes, built = {}, {}
for _, house in Plan.Plots do
	local site = assert(sites[house.site], house.name .. " has no approved site")
	local envelope = City.rect(house.west, house.east, house.north, house.south)
	assert(inside(site.bounds, envelope), house.name .. " is outside its parcel")
	assert(
		inside(
			envelope,
			City.rect(
				house.x - house.halfWidth,
				house.x + house.halfWidth,
				house.z - house.halfDepth,
				house.z + house.halfDepth
			)
		),
		house.name .. " wall footprint is outside its envelope"
	)
	assert(not City.overlaps(City.Fortress, envelope), house.name .. " intrudes on the fortress")
	if house.use == "manor" then
		-- Rear wall to flue center, plus half the opening and the crown masonry.
		local crownNorth = house.z - house.halfDepth - 2.72 - (1.44 / 2 + 0.95)
		assert(envelope.z1 <= crownNorth, "Manor envelope must include the open chimney crowns")
	end
	assert(
		not City.overlaps(City.accessBounds(site.entry), envelope),
		house.name .. " obstructs its approved frontage"
	)
	for _, road in City.Roads do
		assert(not City.overlaps(City.roadBounds(road), envelope), house.name .. " intrudes on " .. road.name)
	end
	for _, other in envelopes do
		assert(not City.overlaps(other, envelope), house.name .. " overlaps another building envelope")
	end
	built[house.site] = true
	table.insert(envelopes, envelope)
end
for site in Plan.CompletedSites do
	assert(built[site], site .. " is marked built without a structure")
end
print("PASS D3 four residential envelopes in three D1 parcels without street or fortress encroachment")

local function sampledGrade(path)
	local bounds = path.bounds
	assert(bounds.x1 < bounds.x2 and bounds.z1 < bounds.z2, "Invalid yard path")
	assert(inside(sites[path.site].bounds, bounds), path.name .. " is outside its parcel")
	assert(City.grade(bounds.z1) == City.grade(bounds.z2), path.name .. " crosses a grade change")
end

for _, path in Plan.Paths do
	sampledGrade(path)
end
for _, siteName in { "West family houses", "East artisan homes", "Noble estate" } do
	local connected = false
	local entry = sites[siteName].entry
	for _, path in Plan.Paths do
		if path.site == siteName and City.contains(path.bounds, entry.x, entry.z) then
			connected = true
		end
	end
	assert(connected, "Public frontage misses the finished paths for " .. siteName)
end
print("PASS D3 paved yard paths reach all three D1 frontages at the accepted grade")

for _, data in { { Plan.ArtisanStair, 11, -12.5, -5.35 }, { Plan.ManorStair, 10.5, 4.4, 11.8 } } do
	local stair, depth, bearing, side = table.unpack(data)
	assert(stair.width >= 6, "Stair less than six studs wide")
	assert(depth - stair.fromZ >= 5, "Lower approach too short")
	assert(depth + stair.toZ >= 4.5, "Upper landing too short")
	assert((Plan.Loft - Plan.Floor) / stair.count <= 0.62, "Risers too tall")
	assert((stair.fromZ - stair.toZ) / stair.count >= 0.67, "Inadequate tread run")
	assert(stair.x - stair.width / 2 > bearing and stair.x + stair.width / 2 < side, "Stair hits framing")
	assert(Plan.Eave - Plan.Loft > 8.5 and Plan.Loft - Plan.Floor > 9, "Insufficient room heights")
end
print("PASS D3 stair widths, risers, room heights and both landings")
