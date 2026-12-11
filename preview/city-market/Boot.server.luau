local FortressWorld = require(script.Parent.FortressWorld)
local CityWorld = require(script.Parent.CityWorld)
local Roadworks = require(script.Parent.CityStreetWorks)
local Houses = require(script.Parent.CityResidenceWorks)
local Market = require(script.Parent.CityMarketWorks)
local MasterplanAcceptance = require(script.Parent.CityMasterplanAcceptance)
local StreetAcceptance = require(script.Parent.CityStreetAcceptance)
local ResidenceAcceptance = require(script.Parent.CityResidenceAcceptance)
local MarketAcceptance = require(script.Parent.CityMarketAcceptance)

local fortress = FortressWorld.build({ optimize = true, preview = false })
if fortress.Failed ~= 0 then
	warn(string.format("[D4 FAIL] FortressRegression | %d C9 probes failed", fortress.Failed))
	print("[D4 RESULT] 0 PASS / 1 FAIL")
	error("D4 requires a passing C9 fortress")
end

local root = Instance.new("Model")
root.Name = "Vaeltharyn Market Ward"
root.Parent = workspace
local terrain = Roadworks.terrain()
Houses.addPaths(terrain)
Market.addPaths(terrain)
local city = CityWorld.build(root, terrain)
local amenities = Roadworks.build(root)
local houses = Houses.build(root)
local market = Market.build(root)
local d1Failures = MasterplanAcceptance.run(root, city, fortress)
local d2Failures = StreetAcceptance.run(root, city, amenities, d1Failures)
local d3Failures = ResidenceAcceptance.run(root, city, houses, d2Failures)
local failed = MarketAcceptance.run(root, city, market, d1Failures + d2Failures + d3Failures)
root:SetAttribute("D4Ready", failed == 0)
assert(failed == 0, "D4 preview acceptance checks failed")
