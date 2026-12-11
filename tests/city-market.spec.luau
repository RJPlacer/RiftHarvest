local City = require("../src/server/CityPlan")
local Plan = require("../src/server/CityMarketPlan")
local Streets = require("../src/server/CityStreetPlan")

local lots = {}
for _, site in City.Sites do
	lots[site.name] = site.bounds
end

local function contains(outer, inner)
	return City.contains(outer, inner.x1, inner.z1) and City.contains(outer, inner.x2, inner.z2)
end

local function shell(site)
	-- RoofKit extends 1.3 studs at the gables and at most 1.6 at the eaves.
	return City.rect(
		site.x - site.w - 1.5,
		site.x + site.w + 1.5,
		site.z - site.d - 1.6,
		site.z + site.d + 1.6
	)
end

for _, plot in { Plan.Hall, Plan.Inn, Plan.Stable } do
	local roof = shell(plot)
	assert(contains(lots[plot.site], roof), plot.site .. " roof exceeds its approved parcel")
	assert(City.grade(roof.z1) == -4 and City.grade(roof.z2) == -4, "Building must bear on level ground")
	assert(not City.overlaps(roof, City.Fortress), "Building intersects fortress reservation")
end
assert(not City.overlaps(shell(Plan.Inn), shell(Plan.Stable)), "Stable and inn roofs overlap")

local carts = {}
for _, plot in Plan.Stalls do
	local stock = City.rect(plot.x - 3.25, plot.x + 3.25, plot.z - 4.75, plot.z + 4.75)
	assert(contains(City.Market, stock), plot.name .. " outside market square")
	for _, aisle in Plan.Aisles do
		assert(not City.overlaps(aisle, stock), plot.name .. " blocks the public crossing")
	end
	assert(
		not City.contains(stock, Streets.Hitch.x, Streets.Hitch.z),
		"Stall conflicts with D2 hitching rail"
	)
	for _, prior in carts do
		assert(not City.overlaps(stock, prior), "Stall envelopes overlap")
	end
	table.insert(carts, stock)
end

for _, route in Plan.Paths do
	assert(contains(City.Ground[1], route.bounds), route.name .. " outside city ground")
	assert(
		City.grade(route.bounds.z1) == -4 and City.grade(route.bounds.z2) == -4,
		route.name .. " is not level"
	)
	for _, channel in Streets.Channel do
		assert(not City.overlaps(route.bounds, channel.bounds), route.name .. " interrupts drainage")
	end
end
local stair = Plan.Stair
assert(stair.width >= 6 and stair.toX - -Plan.Inn.w >= 4.5, "Stair width or turning landing is too small")
assert((Plan.LodgingFloor - Plan.Floor) / stair.steps <= 0.7, "Inn steps are too high")
assert((stair.fromX - stair.toX) / stair.steps >= 0.75, "Inn treads are too shallow")
assert(Plan.Inn.eave - Plan.LodgingFloor >= 8, "The upstairs eave is too low")
print("PASS: D4 parcels, market crossing, service approaches, drainage and inn stair plan")

local rooms = Plan.Lodging
local inn = Plan.Inn
assert(rooms.doorWidth >= 5, "Both guest doorways must accommodate wide avatars")
assert(inn.w - rooms.dividerX >= 10, "East room must have ten studs of wall-to-wall width")
assert(
	inn.d - rooms.westRoomZ >= 5 and rooms.dividerX + inn.w >= 20,
	"West bed and circulation need separate space"
)
assert(rooms.westRoomZ - (stair.z + stair.width / 2) >= 4.5, "Room expansion must preserve the stair gallery")
print("PASS: D4 enlarged guest rooms, gallery and door width")
