local FortressWorld = require(script.Parent.FortressWorld)
local CityWorld = require(script.Parent.CityWorld)
local Acceptance = require(script.Parent.CityMasterplanAcceptance)

-- C9's scenery probes look at the workspace while the fortress is assembling.
-- Finish fixed-origin C9 construction before adding any city parts.
local fortress = FortressWorld.build({ optimize = true, preview = false })
if fortress.Failed ~= 0 then
	warn(string.format("[D1 FAIL] FortressRegression | %d C9 probes failed", fortress.Failed))
	print("[D1 RESULT] 0 PASS / 1 FAIL")
	error("D1 requires a passing C9 fortress")
end

local root = Instance.new("Model")
root.Name = "Vaeltharyn City Master Plan"
root.Parent = workspace
local city = CityWorld.build(root)
local failed = Acceptance.run(root, city, fortress)
root:SetAttribute("D1Ready", failed == 0)
assert(failed == 0, "D1 preview acceptance checks failed")
