local Plan = require("../src/server/CityPlan")
local Streets = require("../src/server/CityStreetPlan")

local function enclosed(outer, inner)
	return Plan.contains(outer, inner.x1, inner.z1) and Plan.contains(outer, inner.x2, inner.z2)
end

local sites = {}
for _, site in Plan.Sites do
	sites[site.name] = site.bounds
end
assert(enclosed(sites["Public cistern court"], Streets.Court), "Cistern must remain in its own reservation")
assert(Plan.contains(Streets.Court, Streets.Cistern.x, Streets.Cistern.z), "Draw point outside public court")
assert(Plan.contains(Plan.Market, Streets.Hitch.x, Streets.Hitch.z), "Hitch rail outside market")
for _, road in Plan.Roads do
	local bounds = Plan.roadBounds(road)
	assert(not Plan.contains(bounds, Streets.Hitch.x, Streets.Hitch.z), "Hitch rail intrudes on a road")
	for _, light in Streets.Lanterns do
		assert(not Plan.contains(bounds, light.x, light.z), "A lamp is in the carriageway: " .. light.name)
	end
end

for index, section in Streets.Channel do
	local bounds = section.bounds
	assert(enclosed(Plan.Ground[1], bounds), "Drain outside approved city terrain")
	assert(not Plan.overlaps(Plan.Fortress, bounds), "Drain approaches the fortress reserve")
	assert(not Plan.overlaps(sites["Public cistern court"], bounds), "Runoff approaches the cistern")
	assert(
		section.upstream > section.downstream and section.downstream > -18,
		"Invalid invert: " .. section.name
	)
	assert(
		section.upstream < Plan.grade(bounds.z1) and section.downstream < Plan.grade(bounds.z2),
		"Drain floor must stay below grade: " .. section.name
	)
	for _, road in Plan.Roads do
		assert(not Plan.overlaps(Plan.roadBounds(road), bounds), "Open drain cuts an existing road")
	end
	for i = index + 1, #Streets.Channel do
		assert(not Plan.overlaps(bounds, Streets.Channel[i].bounds), "Drainage sections overlap")
	end
	local nextSection = Streets.Channel[index + 1]
	if nextSection then
		local nextBounds = nextSection.bounds
		local southJoin = bounds.z2 == nextBounds.z1
			and math.min(bounds.x2, nextBounds.x2) > math.max(bounds.x1, nextBounds.x1)
		if southJoin then
			assert(section.downstream >= nextSection.upstream, "Uphill southward drain join")
		else
			local enterZ = (bounds.z1 + bounds.z2) / 2
			assert(
				bounds.x1 == nextBounds.x2
					and enterZ >= nextBounds.z1
					and enterZ <= nextBounds.z2
					and Streets.invert(section, enterZ) > Streets.invert(nextSection, enterZ),
				"Basin inlet must turn onto a lower invert"
			)
		end
	end
end

local ditch = Streets.Channel[1].bounds
local deck = Streets.Crossing
assert(deck.x1 == ditch.x1 and deck.x2 == ditch.x2 and enclosed(ditch, deck), "Deck must span the ditch")
assert(
	Streets.CrossingApproach.x2 == deck.x1
		and Plan.contains(Streets.CrossingApproach, Plan.Nodes.Workshop.x, Plan.Nodes.Workshop.z),
	"Western landing must connect to the D1 road"
)
assert(
	enclosed(sites["South wall east of gate"], Streets.CulvertCap),
	"Culvert must pass beneath the reserved wall"
)
print("PASS D2 public sites, retained circulation, contiguous downhill drainage and crossing envelopes")
