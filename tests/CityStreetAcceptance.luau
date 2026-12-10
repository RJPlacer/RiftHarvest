local Plan = require(script.Parent.CityPlan)
local Streets = require(script.Parent.CityStreetPlan)

local Acceptance = {}

function Acceptance.run(root, city, works, masterplanFailures)
	local report = Instance.new("Folder")
	report.Name = "PublicWorksReport"
	report.Parent = root
	local passed, failed = 0, 0
	local function check(name, ok, detail)
		report:SetAttribute(name, ok)
		if ok then
			passed += 1
		else
			failed += 1
			warn(string.format("[D2 FAIL] %s | %s", name, detail))
		end
	end
	check(
		"MasterplanRegression",
		masterplanFailures == 0,
		"Retained D1 paths, reserve and fortress regression"
	)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root }
	params.RespectCanCollide = true

	local function floor(x, z, expectedY)
		local from = Vector3.new(x, expectedY + 0.6, z)
		local hit = workspace:Raycast(from, Vector3.new(0, -1.2, 0), params)
		return if hit and math.abs(hit.Position.Y - expectedY) <= 0.05 then hit.Instance else nil
	end

	for _, row in
		{
			{ "RoyalCobbling", 0, 159, Enum.Material.Cobblestone },
			{ "RoyalEdging", 10.5, 239, Enum.Material.Limestone },
			{ "UpperStreet", -85, 248, Enum.Material.Cobblestone },
			{ "MarketPaving", 17, 421, Enum.Material.Pavement },
			{ "WorkshopRoute", 181, 484, Enum.Material.Pebble },
			{ "WesternAlley", -163, 288, Enum.Material.Ground },
			{ "EasternAlley", 180, 288, Enum.Material.Ground },
			{ "CisternCourtPaving", 105, 416, Enum.Material.Pavement },
			{ "EscapeVerge", -156, -81, Enum.Material.Grass },
		}
	do
		local name, x, z, material = table.unpack(row)
		local hit = floor(x, z, Plan.grade(z))
		check(
			name,
			hit ~= nil and hit:IsDescendantOf(city.Ground) and hit.Material == material,
			string.format("Check %s at X=%s Z=%s", tostring(material), x, z)
		)
	end

	local drainParams = RaycastParams.new()
	drainParams.FilterType = Enum.RaycastFilterType.Include
	drainParams.FilterDescendantsInstances = { city.Ground }
	drainParams.RespectCanCollide = true
	local transects = 0
	for i, section in Streets.Channel do
		local bounds = section.bounds
		local x = (bounds.x1 + bounds.x2) / 2
		local good = true
		local lastY = math.huge
		for _, fraction in { 0.12, 0.5, 0.88 } do
			local z = bounds.z1 + fraction * (bounds.z2 - bounds.z1)
			local hit =
				workspace:Raycast(Vector3.new(x, Plan.grade(z) + 0.3, z), Vector3.new(0, -6, 0), drainParams)
			local expected = Streets.invert(section, z)
			good = good
				and hit ~= nil
				and hit.Instance.Material == Enum.Material.Slate
				and math.abs(hit.Position.Y - expected) <= 0.05
				and hit.Position.Y < lastY
			if hit then
				lastY = hit.Position.Y
			end
			transects += 1
		end
		check("DrainSection" .. i, good, section.name .. " must be recessed and fall toward the outfall")
	end

	local crossing = Streets.Crossing
	local bridgeClear = true
	for _, x in
		{
			crossing.x1 - 0.4,
			crossing.x1 + 0.8,
			(crossing.x1 + crossing.x2) / 2,
			crossing.x2 - 0.8,
			crossing.x2 + 0.4,
		}
	do
		for _, z in { 482.13, 484.28, 485.86 } do
			local y = Plan.grade(z)
			local support = floor(x, z, y)
			local owner = if x > crossing.x1 and x < crossing.x2 then works.Bridge else city.Ground
			bridgeClear = bridgeClear
				and support ~= nil
				and support:IsDescendantOf(owner)
				and workspace:Raycast(Vector3.new(x, y + 0.1, z), Vector3.new(0, 7.9, 0), params) == nil
		end
	end
	check("MaintenanceCrossing", bridgeClear, "Flush continuous deck, bank approaches and clear walking lane")

	local cap = Streets.CulvertCap
	local culvertClear = true
	for _, x in { cap.x1 + 0.6, (cap.x1 + cap.x2) / 2, cap.x2 - 0.6 } do
		local roof = floor(x, (cap.z1 + cap.z2) / 2 + 0.4, Plan.grade(cap.z1))
		local waterway = workspace:Raycast(
			Vector3.new(x, -11.18, cap.z1 - 0.4),
			Vector3.new(0, 0, cap.z2 - cap.z1 + 0.8),
			params
		)
		culvertClear = culvertClear and roof ~= nil and roof:IsDescendantOf(works.Culvert) and waterway == nil
	end
	check("OpenCulvert", culvertClear, "Cap slabs and a clear line through both mouths below grade")

	local prompt = works.Cistern:FindFirstChildWhichIsA("ProximityPrompt", true)
	local stream = works.Cistern:FindFirstChild("Draw stream")
	check(
		"WaterTapIdle",
		prompt ~= nil
			and prompt.Enabled
			and prompt.ActionText == "Draw water"
			and works.Cistern:GetAttribute("Drawing") == false
			and stream ~= nil
			and stream:IsA("BasePart")
			and stream.Transparency == 1,
		"Cistern tap starts ready with its stream hidden"
	)
	check(
		"WaterCourtAccess",
		floor(93, 421, Plan.grade(421)) ~= nil and floor(102, 413, Plan.grade(413)) ~= nil,
		"South approach and space beside the trough are walkable"
	)

	local lights = true
	local hour = game:GetService("Lighting").ClockTime
	for _, light in works.Lights do
		lights = lights and light.Enabled == (hour < 6 or hour >= 18)
	end
	check(
		"LanternSchedule",
		#works.Lights == #Streets.Lanterns and lights,
		"Street lights follow the preview clock and keep the north escape dark"
	)
	report:SetAttribute("ChannelSamples", transects)
	report:SetAttribute("Passed", passed)
	report:SetAttribute("Failed", failed)
	print(string.format("[D2 RESULT] %d PASS / %d FAIL (%d drainage samples)", passed, failed, transects))
	return failed
end

return Acceptance
