local Plan = require(script.Parent.RegionalE1Plan)
local Woodland = require(script.Parent.RegionalE2Plan)
local Works = require(script.Parent.RegionalE2Works)
local Checks = {}

function Checks.run(root, region)
	local report = Instance.new("Folder")
	report.Name = "RegionalE2Report"
	report.Parent = root
	local passed, failed = 0, 0
	local function check(name, ok)
		report:SetAttribute(name, ok)
		if ok then
			passed += 1
		else
			failed += 1
			warn("[E2 FAIL] " .. name)
		end
	end
	local upgrades = root:GetAttribute("UpgradedTrees")
	local added = root:GetAttribute("NewTrees")
	local ore = root:GetAttribute("IronSeams")
	check(
		"TreeBudget",
		upgrades + added > 0 and upgrades + added <= Woodland.TreeBudget and added <= Woodland.NewTreeBudget
	)
	check("ExactE1Replacement", root:GetAttribute("RemovedE1Parts") == upgrades * 4)
	check("PartBudget", root:GetAttribute("PartCount") <= Woodland.PartBudget)
	check(
		"E1Preserved",
		region.Model:GetAttribute("TerrainReady") == true
			and region.Model.RegionalE1Report:GetAttribute("Failed") == 0
	)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = true
	local anchorsOK, collisionOK = true, true
	local species = {}
	local treeCount = 0
	for _, group in root["Living trees"]:GetChildren() do
		local p = group:GetAttribute("RootPosition")
		local hit = workspace:Raycast(p + Vector3.new(0, 2, 0), Vector3.new(0, -4, 0), params)
		anchorsOK = anchorsOK
			and hit ~= nil
			and math.abs(hit.Position.Y - p.Y) < 0.25
			and Woodland.safe(Plan, region.Profile, p.X, p.Z, 4)
		species[group:GetAttribute("Species")] = true
		treeCount += 1
	end
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			collisionOK = collisionOK
				and item.Anchored
				and not item.CanTouch
				and (not item.CanCollide or item.Name == "Living trunk")
		end
	end
	local varieties = 0
	for _ in species do
		varieties += 1
	end
	check("GroundedTrees", anchorsOK and treeCount == upgrades + added)
	check("DecorativeCollision", collisionOK)
	check("SpeciesVariety", varieties >= 2)
	check("Undergrowth", root:GetAttribute("FernClumps") > 0)
	check("VisibleIronSeams", ore >= 2)
	local woodCount, oreCount, valid = 0, 0, true
	for _, node in Works.nodes(root) do
		if node.gatherKind == "Wood" then
			woodCount += 1
			valid = valid
				and node.item == "Riverwood"
				and node.cooldown == 25
				and node.part.Name == "Living trunk"
		elseif node.gatherKind == "Ore" then
			oreCount += 1
			valid = valid and node.item == "Iron" and node.cooldown == 35 and node.part.CanQuery
		else
			valid = false
		end
		valid = valid and node.personal and node.safe
	end
	check("CompatibleResourceDescriptors", valid and woodCount == treeCount and oreCount == ore)
	report:SetAttribute("Passed", passed)
	report:SetAttribute("Failed", failed)
	print(
		string.format(
			"[E2 RESULT] %d PASS / %d FAIL | Wood=%d Iron=%d varieties=%d",
			passed,
			failed,
			woodCount,
			oreCount,
			varieties
		)
	)
	return failed
end

return Checks
