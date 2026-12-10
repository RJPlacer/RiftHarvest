local FortressWorld = require(script.Parent.FortressWorld)
local CityWorld = require(script.Parent.CityWorld)
local Roadworks = require(script.Parent.CityStreetWorks)
local Houses = require(script.Parent.CityResidenceWorks)
local MasterplanAcceptance = require(script.Parent.CityMasterplanAcceptance)
local StreetAcceptance = require(script.Parent.CityStreetAcceptance)
local ResidenceAcceptance = require(script.Parent.CityResidenceAcceptance)

local fortress = FortressWorld.build({ optimize = true, preview = false })
if fortress.Failed ~= 0 then
	warn(string.format("[D3 FAIL] FortressRegression | %d C9 probes failed", fortress.Failed))
	print("[D3 RESULT] 0 PASS / 1 FAIL")
	error("D3 requires a passing C9 fortress")
end

local root = Instance.new("Model")
root.Name = "Vaeltharyn Residential Districts"
root.Parent = workspace
local terrain = Roadworks.terrain()
Houses.addPaths(terrain)
local city = CityWorld.build(root, terrain)
local amenities = Roadworks.build(root)
local houses = Houses.build(root)
local d1Failures = MasterplanAcceptance.run(root, city, fortress)
local d2Failures = StreetAcceptance.run(root, city, amenities, d1Failures)
local failed = ResidenceAcceptance.run(root, city, houses, d2Failures)
root:SetAttribute("D3Ready", failed == 0)
assert(failed == 0, "D3 preview acceptance checks failed")
