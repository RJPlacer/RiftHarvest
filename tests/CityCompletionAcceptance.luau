local City = require(script.Parent.CityPlan)
local Cathedral = require(script.Parent.CityCathedralPlan)
local Checks = require(script.Parent.CityCompletionChecks)

local Test = {}
local world = CFrame.identity

local function begin(root, phase, name, earlier)
	local audit = Checks.new(root, phase, name)
	audit.Set("EarlierPhases", earlier == 0, "The inherited fortress and city results must pass")
	return audit
end

function Test.precinct(root, built, context, earlier)
	local result = built[6]
	local cathedral, cemetery = result.Cathedral, result.Cemetery
	local audit = begin(root, 6, "CathedralPrecinctReport", earlier)
	local fits, part = Checks.envelope(cathedral.Model, Cathedral.Cathedral)
	audit.Set("ReservedCathedralParcel", fits, "Cathedral piece outside parcel or unanchored: " .. part)
	fits, part = Checks.envelope(cemetery.Model, Cathedral.Cemetery)
	audit.Set("ReservedBurialParcel", fits, "Burial court piece outside parcel or unanchored: " .. part)
	audit.Set(
		"FittedCathedralDoors",
		Checks.prompts(cathedral.Door) == 2 and cathedral.Door:GetAttribute("Open") == false,
		"Controls on both cathedral approaches"
	)
	audit.Set(
		"StructuralRoof",
		cathedral.Roof:GetAttribute("RoofTileCount") > 0,
		"Tiled deck and supporting ribs"
	)
	audit.Set(
		"BurialRows",
		cemetery.Model:GetAttribute("Graves") >= 12,
		"Burials across both sides of the path"
	)
	audit.Params.FilterDescendantsInstances = { context.City.Ground, result.Model }
	local grade = City.grade(436)
	audit.Set(
		"ProcessionalCrossing",
		audit.Walk(world, -179, 420.85, -179, 492, 2.65, grade),
		"Cross street links the cathedral forecourt and burial rows"
	)
	audit.Set(
		"ChapelPath",
		audit.Walk(world, -179, 476, -191.5, 476, 1.65, grade),
		"Chapel approach spans the burial west court"
	)
	audit.Params.FilterDescendantsInstances = { cathedral.Model }
	local f, floor = cathedral.Frame, Cathedral.Nave.floor
	audit.Set(
		"SouthEntryToNave",
		audit.Walk(f, 5, 10.65, 5, 0.25, 1.95, floor),
		"Path from entry to the nave"
	)
	audit.Set(
		"NaveAisle",
		audit.Walk(f, -15.8, 0, 16.2, 0, 1.56, floor),
		"Both halves of the nave are walkable"
	)
	audit.Set(
		"SanctuaryDais",
		audit.Walk(f, 18.9, 0.2, 19.85, 0.2, 1.25, 1.05),
		"Stone steps reach the altar dais"
	)
	audit.Set(
		"SacristyConnection",
		audit.Walk(f, 9.25, -8.85, 18.9, -8.85, 1.55, floor),
		"Door-sized connection from the north aisle"
	)
	local c = Cathedral.Choir
	local stairClear = true
	for i = 1, c.steps do
		local x = c.stairFrom + (c.x2 - c.stairFrom) * (i - 0.5) / c.steps
		local y = floor + (c.y - floor) * i / c.steps
		for _, z in { c.stairZ - 1.9, c.stairZ, c.stairZ + 1.9 } do
			local tread = audit.Point(f, x, y, z)
			stairClear = stairClear and tread
		end
	end
	audit.Set("ChoirStair", stairClear, "All treads have support and clearance")
	audit.Set(
		"ChoirGallery",
		audit.Walk(f, -19.6, -8.65, -19.6, 3.6, 1.16, c.y),
		"Turning landing and choir path"
	)
	audit.Params.FilterDescendantsInstances = { cemetery.Chapel }
	audit.Set(
		"VigilChapel",
		audit.Walk(cemetery.Frame, 7.55, 0.1, -3.7, 0.1, 1.45, 0.16),
		"Open porch to vigil table"
	)
	return audit.Finish()
end

function Test.defenses(root, built, context, earlier)
	local Plan = require(script.Parent.CityDefensesPlan)
	local defense = built[7]
	local audit = begin(root, 7, "CityDefensesReport", earlier)
	local gate = defense.Gate
	audit.Set(
		"GateControls",
		#gate.Controls == 2 and gate.Model:GetAttribute("Open") == true,
		"Two approaches to the initially open gate"
	)
	audit.Params.FilterDescendantsInstances = { gate.Leaf }
	local closed = gate.SetOpen(false)
	local blocked = workspace:Raycast(Vector3.new(0, -6, 550.25), Vector3.new(0, 0, 4.5), audit.Params) ~= nil
	local reopened = gate.SetOpen(true)
	local clear = workspace:Raycast(Vector3.new(0, -6, 550.25), Vector3.new(0, 0, 4.5), audit.Params) == nil
	audit.Set(
		"GateCollisionCycle",
		closed and blocked and reopened and clear,
		"Grille blocks only the closed passage"
	)
	audit.Params.FilterDescendantsInstances = { context.City.Ground, defense.Model }
	audit.Set(
		"CartPassage",
		audit.Walk(world, 0, 545, 0, 568.5, 9.5, City.grade),
		"22-stud city axis remains open"
	)
	audit.Set(
		"SentryShelter",
		audit.Walk(world, 21.2, 549.3, 21.2, 556.5, 1.62, City.grade),
		"Covered space beyond gate pier"
	)
	audit.Params.FilterDescendantsInstances = { defense.Model }
	local function walkHeight(z)
		return City.grade(z) + Plan.WallHeight
	end
	for i, x in { Plan.WestX, Plan.EastX } do
		audit.Set(
			"SideCurtain" .. i,
			audit.Walk(world, x, 155, x, 550.4, 1.7, walkHeight),
			"Continuous graded side wall walk"
		)
	end
	audit.Set(
		"SouthCurtainLink",
		audit.Walk(world, -233, 557.3, 237, 557.3, 1.75, 0),
		"South deck crosses the gate and culvert"
	)
	audit.Set(
		"WestShoulder",
		audit.Walk(world, -233, 155, -168, 155, 1.42, walkHeight),
		"Shoulder connects without cutting escape brink"
	)
	audit.Set(
		"EastShoulder",
		audit.Walk(world, 237, 155, 156, 155, 1.42, walkHeight),
		"East shoulder joins its curtain"
	)
	local stair = Plan.Stair
	local low = City.grade(stair.fromZ)
	local clearTreads = true
	for i = 1, stair.steps do
		local z = stair.fromZ + (stair.toZ - stair.fromZ) * (i - 0.5) / stair.steps
		local y = low + (0 - low) * i / stair.steps
		for _, offset in { -1.9, 0, 1.9 } do
			local supported = audit.Point(world, stair.x + offset, y, z)
			clearTreads = clearTreads and supported
		end
	end
	audit.Set(
		"PatrolStair",
		clearTreads and audit.Walk(world, stair.x, 550.92, stair.x, 558.1, 1.32, 0),
		"Stair and opening lead to the south wall deck"
	)
	local culvert = workspace:Raycast(Vector3.new(214, -11.05, 550.2), Vector3.new(0, 0, 11.6), audit.Params)
	audit.Set("PreservedCulvert", culvert == nil, "South curtain has no masonry below the culvert cap")
	return audit.Finish()
end

function Test.outskirts(root, built, context, earlier)
	local Plan = require(script.Parent.CityOutskirtsPlan)
	local site = built[8]
	local audit = begin(root, 8, "CroftReport", earlier)
	audit.Params.FilterDescendantsInstances = { context.City.Ground, site.Model }
	audit.Set(
		"CityRoadSeam",
		audit.Walk(world, 0, 582, 0, 612, 8.4, Plan.Grade),
		"Continuous supported road into the outskirts"
	)
	audit.Set(
		"FarmCrossLane",
		audit.Walk(world, -78, 628, 78, 628, 2.85, Plan.Grade),
		"Farm tracks connect both sides"
	)
	audit.Set(
		"BarnForecourt",
		audit.Walk(world, -49, 628, -49, 646.85, 2.5, Plan.Grade),
		"Cross lane reaches the barn"
	)
	audit.Set(
		"CroftForecourt",
		audit.Walk(world, 49, 628, 49, 640.7, 2.5, Plan.Grade),
		"Cross lane reaches the farmhouse"
	)
	audit.Params.FilterDescendantsInstances = { site.House.Model }
	audit.Set(
		"CroftDoorControls",
		Checks.prompts(site.House.Door) == 2,
		"House entry can be controlled from both sides"
	)
	audit.Set(
		"CroftInterior",
		audit.Walk(site.House.Frame, 0, -7.55, 0, 0.15, 1.35, 0.16)
			and audit.Walk(site.House.Frame, 0, 0.15, 7.4, 0.15, 1.25, 0.16),
		"Door to living space and pantry division"
	)
	local flue = site.House.FlueFrame:PointToWorldSpace(Vector3.new(0, 8.25, -2.72))
	audit.Set(
		"WorkingCroftFlue",
		workspace:Raycast(flue, Vector3.new(0, 13, 0), audit.Params) == nil
			and site.House.Hearth:GetAttribute("OpenFlue") == true,
		"Hearth shaft is open above the roof"
	)
	audit.Params.FilterDescendantsInstances = { site.Barn.Model }
	audit.Set(
		"ThroughBarnAisle",
		audit.Walk(site.Barn.Frame, 0, -8.3, 0, 8.3, 2.55, 0.16),
		"Both cart openings remain connected"
	)
	local underRoof = site.Barn.Frame:PointToWorldSpace(Vector3.new(-12, 8, -5))
	audit.Set(
		"IntactBarnRoof",
		site.Barn.CollapseBay.Parent == site.Barn.Model
			and workspace:Raycast(underRoof, Vector3.new(0, 15, 0), audit.Params) ~= nil,
		"D8 starts with a complete roof"
	)
	return audit.Finish()
end

function Test.weathering(root, built, _, earlier)
	local weathering = built[9]
	local barn = weathering.Barn
	local audit = begin(root, 9, "WeatheringReport", earlier)
	audit.Params.FilterDescendantsInstances = { barn.Model, weathering.Model }
	local missing = barn.Frame:PointToWorldSpace(Vector3.new(-12, 8, -5))
	local retained = barn.Frame:PointToWorldSpace(Vector3.new(-5, 8, -5))
	audit.Set(
		"RoofTellsTheDamage",
		barn.Model:GetAttribute("LostRoofBay") == "North roof bay 1"
			and workspace:Raycast(missing, Vector3.new(0, 15, 0), audit.Params) == nil
			and workspace:Raycast(retained, Vector3.new(0, 15, 0), audit.Params) ~= nil,
		"An actual roof bay is open and the next bay is supported"
	)
	local nonblocking = true
	local traces = 0
	for _, part in weathering.Model:GetDescendants() do
		if part:IsA("BasePart") then
			traces += 1
			nonblocking = nonblocking and part.Anchored and not part.CanCollide and not part.CanQuery
		end
	end
	audit.Set(
		"AnchoredWeatherTraces",
		traces >= 12 and nonblocking,
		"Debris and damp traces do not block movement"
	)
	audit.Set(
		"WeatheredBarnRoute",
		audit.Walk(barn.Frame, 0, -8.3, 0, 8.3, 2.55, 0.16),
		"Damaged barn retains its handling aisle"
	)
	return audit.Finish()
end

function Test.integration(root, built, context, earlier)
	local audit = begin(root, 10, "VaeltharynIntegrationReport", earlier)
	local fortress = context.Fortress
	local compiled = built[10]
	local counts = compiled.Counts
	audit.Params.FilterDescendantsInstances = { root, fortress.Root }
	audit.Set(
		"CitySpine",
		audit.Walk(world, 0, 131.3, 0, 583.5, 1.65, City.grade),
		"Gate to market to the keep road"
	)
	audit.Set(
		"CroftToGate",
		audit.Walk(world, 0, 568.5, 0, 628.5, 2.5, City.grade),
		"South Gate links to the crofts"
	)
	audit.Set(
		"FortressContract",
		fortress.Failed == 0 and fortress.Passed > 0 and fortress.Root.Parent == workspace,
		"Accepted C9 is present at its original position"
	)
	audit.Set(
		"IntegrationOptimization",
		counts.CityBaseParts > 0
			and counts.CosmeticsEdited > 0
			and counts.ShadowCastersBefore > counts.ShadowCastersAfter
			and counts.TouchPartsBefore >= counts.TouchPartsAfter,
		"Cosmetic cost reduced without changing the route parts"
	)
	audit.Set(
		"StreamingEnabled",
		workspace.StreamingEnabled == true,
		"Preview retains C9 streaming configuration"
	)
	audit.Set("GateReady", compiled.Gate.Model:GetAttribute("Open") == true, "Main exit is open at spawn")
	return audit.Finish()
end

return Test
