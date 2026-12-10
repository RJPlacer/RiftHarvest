local FortressWorld = require(script.Parent.FortressWorld)
local CityWorld = require(script.Parent.CityWorld)
local CityStreetWorks = require(script.Parent.CityStreetWorks)
local MasterplanAcceptance = require(script.Parent.CityMasterplanAcceptance)
local StreetAcceptance = require(script.Parent.CityStreetAcceptance)

local fortress = FortressWorld.build({ optimize = true, preview = false })
if fortress.Failed ~= 0 then
	warn(string.format("[D2 FAIL] FortressRegression | %d C9 probes failed", fortress.Failed))
	print("[D2 RESULT] 0 PASS / 1 FAIL")
	error("D2 requires a passing C9 fortress")
end

local root = Instance.new("Model")
root.Name = "Vaeltharyn Streets and Public Works"
root.Parent = workspace
local city = CityWorld.build(root, CityStreetWorks.terrain())
local works = CityStreetWorks.build(root)
local d1Failures = MasterplanAcceptance.run(root, city, fortress)
local d2Failures = StreetAcceptance.run(root, city, works, d1Failures)
local ready = d2Failures == 0
root:SetAttribute("D2Ready", ready)
assert(ready, "D2 preview acceptance checks failed")
