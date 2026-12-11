local Players = game:GetService("Players")

local Preview = require(script.Parent.CityLatePreview)
local Tests = require(script.Parent.CityCompletionAcceptance)
local Plan = require(script.Parent.RegionalE1Plan)
local Works = require(script.Parent.RegionalE1Works)
local Acceptance = require(script.Parent.RegionalE1Acceptance)
local WoodlandWorks = require(script.Parent.RegionalE2Works)
local WoodlandAcceptance = require(script.Parent.RegionalE2Acceptance)

local function setInspectionSpawn(region, city)
	local junction = Plan.Junction
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = true
	local ground =
		workspace:Raycast(Vector3.new(junction.x, junction.y + 6, junction.z), Vector3.new(0, -12, 0), params)
	assert(
		ground and math.abs(ground.Position.Y - junction.y) <= 2,
		"E1 junction needs a walkable spawn surface"
	)
	local citySpawn = city:FindFirstChild("South road arrival")
	assert(citySpawn and citySpawn:IsA("SpawnLocation"), "E1 requires the accepted city arrival")

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Southwild inspection arrival"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.CanTouch = false
	spawn.Transparency = 1
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(6, 0.2, 6)
	local position = ground.Position + Vector3.new(0, 0.1, 0)
	local woodland = Plan.WoodlandTrailhead
	spawn.CFrame = CFrame.lookAt(position, Vector3.new(woodland.x, position.Y, woodland.z))
	spawn.Parent = region
	citySpawn.Enabled = false
end

local function build()
	Preview.run("Vaeltharyn Integrated City", {
		{ Works = require(script.Parent.CityCathedralWorks), Test = Tests.precinct },
		{ Works = require(script.Parent.CityDefensesWorks), Test = Tests.defenses },
		{ Works = require(script.Parent.CityOutskirtsWorks), Test = Tests.outskirts },
		{ Works = require(script.Parent.CityWeathering), Test = Tests.weathering },
		{ Works = require(script.Parent.CityIntegration), Test = Tests.integration },
	})

	local city = workspace:FindFirstChild("Vaeltharyn Integrated City")
	local fortress = workspace:FindFirstChild("C9 Fallen Fortress")
	assert(city and fortress, "E1 depends on the integrated D10 city and the fixed C9 fortress")
	local protected = Acceptance.snapshot(workspace.Terrain)
	local region = Works.build(workspace, city, fortress)
	region.Model:SetAttribute("E1Ready", false)
	local woodland = WoodlandWorks.build(region)
	local failed = Acceptance.run(region, city, fortress, protected)
	assert(failed == 0, "E1 acceptance checks failed; see Output")
	local woodlandFailed = WoodlandAcceptance.run(woodland, region)
	assert(woodlandFailed == 0, "E2 acceptance checks failed; see Output")
	setInspectionSpawn(region.Model, city)
	woodland:SetAttribute("E2Ready", true)
	region.Model:SetAttribute("E1Ready", true)
	print("[E2 ARRIVAL] Southwild junction at X=-104, Z=1108. Woodland and mine to the west.")
end

-- Terrain builds in batches. Hold the first spawn until the inspection surface is ready.
Players.CharacterAutoLoads = false
local ok, problem = xpcall(build, debug.traceback)
local waiting = Players:GetPlayers()
Players.CharacterAutoLoads = true
for _, player in waiting do
	task.defer(function()
		if player.Parent == Players and not player.Character then
			player:LoadCharacterAsync()
		end
	end)
end
if not ok then
	error(problem, 0)
end
