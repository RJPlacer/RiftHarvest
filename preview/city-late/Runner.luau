local FortressWorld = require(script.Parent.FortressWorld)
local CityWorld = require(script.Parent.CityWorld)
local Roadworks = require(script.Parent.CityStreetWorks)
local Houses = require(script.Parent.CityResidenceWorks)
local Market = require(script.Parent.CityMarketWorks)
local Workshops = require(script.Parent.CityWorkshopWorks)
local MasterplanAcceptance = require(script.Parent.CityMasterplanAcceptance)
local StreetAcceptance = require(script.Parent.CityStreetAcceptance)
local ResidenceAcceptance = require(script.Parent.CityResidenceAcceptance)
local MarketAcceptance = require(script.Parent.CityMarketAcceptance)
local WorkshopAcceptance = require(script.Parent.CityWorkshopAcceptance)

local Preview = {}

function Preview.run(name, phases)
	local fortress = FortressWorld.build({ optimize = true, preview = false })
	assert(fortress.Failed == 0, "The accepted C9 fortress must pass before building the city")

	local root = Instance.new("Model")
	root.Name = name
	root.Parent = workspace
	local terrain = Roadworks.terrain()
	-- Start with a fresh reservation map so this preview cannot mutate the street plan.
	terrain.CompletedSites = table.clone(terrain.CompletedSites)
	Houses.addPaths(terrain)
	Market.addPaths(terrain)
	Workshops.addPaths(terrain)
	for _, phase in phases do
		if phase.Works.addPaths then
			phase.Works.addPaths(terrain)
		end
	end

	local city = CityWorld.build(root, terrain)
	local amenities = Roadworks.build(root)
	local houses = Houses.build(root)
	local market = Market.build(root)
	local workshops = Workshops.build(root)

	local built = {}
	local context = { City = city, Fortress = fortress }
	-- Recheck inherited roads with the new buildings installed. D8 is still intact here.
	for i = 1, math.min(#phases, 3) do
		built[i + 5] = phases[i].Works.build(root, built, context)
	end

	local d1 = MasterplanAcceptance.run(root, city, fortress)
	local d2 = StreetAcceptance.run(root, city, amenities, d1)
	local d3 = ResidenceAcceptance.run(root, city, houses, d1 + d2)
	local d4 = MarketAcceptance.run(root, city, market, d1 + d2 + d3)
	local d5 = WorkshopAcceptance.run(root, city, workshops, d1 + d2 + d3 + d4)
	local failures = d1 + d2 + d3 + d4 + d5
	for i, phase in phases do
		local number = i + 5
		if number >= 9 then
			built[number] = phase.Works.build(root, built, context)
		end
		failures += phase.Test(root, built, context, failures)
		root:SetAttribute("D" .. number .. "Ready", failures == 0)
	end
	assert(failures == 0, name .. " needs the corrections listed in Output")
end

return Preview
