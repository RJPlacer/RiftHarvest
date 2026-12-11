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

local fortress = FortressWorld.build({ optimize = true, preview = false })
if fortress.Failed ~= 0 then
	warn(string.format("[D5 FAIL] FortressRegression | %d C9 probes failed", fortress.Failed))
	print("[D5 RESULT] 0 PASS / 1 FAIL")
	error("D5 requires a passing C9 fortress")
end

local root = Instance.new("Model")
root.Name = "Vaeltharyn Workshop Ward"
root.Parent = workspace
local terrain = Roadworks.terrain()
Houses.addPaths(terrain)
Market.addPaths(terrain)
Workshops.addPaths(terrain)
local city = CityWorld.build(root, terrain)
local amenities = Roadworks.build(root)
local houses = Houses.build(root)
local market = Market.build(root)
local workshops = Workshops.build(root)
local d1Failures = MasterplanAcceptance.run(root, city, fortress)
local d2Failures = StreetAcceptance.run(root, city, amenities, d1Failures)
local d3Failures = ResidenceAcceptance.run(root, city, houses, d2Failures)
local d4Failures = MarketAcceptance.run(root, city, market, d1Failures + d2Failures + d3Failures)
local failed =
	WorkshopAcceptance.run(root, city, workshops, d1Failures + d2Failures + d3Failures + d4Failures)
root:SetAttribute("D5Ready", failed == 0)
assert(failed == 0, "D5 preview acceptance checks failed")
