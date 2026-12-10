-- B7: independent architecture acceptance workshop. Native fallback geometry only.
local Masonry = require(script.Parent.MasonryKit)
local Opening = require(script.Parent.OpeningKit)
local Timber = require(script.Parent.TimberKit)
local Roof = require(script.Parent.RoofKit)
local Ruin = require(script.Parent.RuinKit)
local Advanced = require(script.Parent.AdvancedRuinKit)
local Lighting = game:GetService("Lighting")
local root = Instance.new("Model")
root.Name, root.Parent = "B7 Architecture Acceptance Workshop", workspace
local base = Instance.new("Part")
base.Name = "Inspection meadow"
base.Size, base.Position = Vector3.new(210, 2, 180), Vector3.new(0, -1, -15)
base.Color, base.Material = Color3.fromRGB(103, 117, 83), Enum.Material.Grass
base.Anchored, base.Parent = true, root
local spawn = Instance.new("SpawnLocation")
spawn.Name = "Workshop arrival"
spawn.Size, spawn.Position = Vector3.new(5, 0.2, 5), Vector3.new(0, 0.1, 35)
spawn.Duration, spawn.Anchored, spawn.Neutral = 0, true, true
spawn.Transparency, spawn.Parent = 1, root
Lighting.ClockTime, Lighting.Brightness = 14, 2.6
Lighting.Ambient = Color3.fromRGB(130, 123, 113)
Lighting.OutdoorAmbient = Color3.fromRGB(166, 160, 145)
local report = Instance.new("Folder")
report.Name, report.Parent = "AcceptanceReport", root
local passed, failed = 0, 0
local function check(name, result, detail)
	local value = Instance.new("StringValue")
	value.Name, value.Value, value.Parent =
		name, (if result then "PASS: " else "FAIL: ") .. tostring(detail), report
	if result then
		passed += 1
	else
		failed += 1
	end
	print("[B7] " .. name .. " | " .. value.Value)
end
local function attribute(model, key, expected, label)
	local actual = model:GetAttribute(key)
	check(
		label,
		actual == expected,
		string.format("%s actual=%s expected=%s", key, tostring(actual), tostring(expected))
	)
end
local function positive(model, key, label)
	local actual = model:GetAttribute(key)
	check(label, type(actual) == "number" and actual > 0, tostring(actual))
end
local function countNamed(model, name)
	local count = 0
	for _, obj in model:GetDescendants() do
		if obj:IsA("BasePart") and obj.Name == name then
			count += 1
		end
	end
	return count
end
local function countPrompts(model)
	local count = 0
	for _, obj in model:GetDescendants() do
		if obj:IsA("ProximityPrompt") and obj.Enabled then
			count += 1
		end
	end
	return count
end
local function inventory(model, label)
	local parts, solid, dynamic = 0, 0, 0
	for _, obj in model:GetDescendants() do
		if obj:IsA("BasePart") then
			parts += 1
			if obj.CanCollide then
				solid += 1
			end
			if not obj.Anchored then
				dynamic += 1
			end
		end
	end
	report:SetAttribute(label .. "Parts", parts)
	report:SetAttribute(label .. "Collidable", solid)
	check(
		label .. "Anchored",
		parts > 0 and dynamic == 0,
		string.format("parts=%d collidable=%d unanchored=%d", parts, solid, dynamic)
	)
	return parts
end
local function cast(model, origin, direction)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	params.RespectCanCollide = true
	return workspace:Raycast(origin, direction, params)
end
local function label(text, pos)
	local anchor = Instance.new("Part")
	anchor.Name, anchor.Size, anchor.Position = "Inspection label", Vector3.new(1, 1, 1), pos
	anchor.Anchored, anchor.Transparency, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch =
		true, 1, false, false, false
	anchor.Parent = root
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.AlwaysOnTop, gui.MaxDistance = UDim2.fromOffset(240, 42), false, 55
	gui.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.Text = UDim2.fromScale(1, 1), 1, text
	t.BackgroundColor3, t.TextColor3 = Color3.fromRGB(40, 36, 31), Color3.fromRGB(240, 232, 214)
	t.TextStrokeTransparency = 0.35
	t.TextScaled, t.Parent = true, gui
end
-- Three comparable houses, same plans, same facing, fixed seeds.
local intactFrame, basicFrame, advancedFrame = CFrame.new(-60, 0, 0), CFrame.identity, CFrame.new(60, 0, 0)
local intact = Timber.wealden(root, intactFrame)
local basic = Ruin.abandon(Timber.wealden(root, basicFrame), basicFrame, 190610)
local advanced = Advanced.abandon(Timber.wealden(root, advancedFrame), advancedFrame, 190610)
label("INTACT | B5.1", Vector3.new(-60, 4, 16))
label("ABANDONED | B6", Vector3.new(0, 4, 16))
label("ADVANCED RUIN | B6.1", Vector3.new(60, 4, 16))
attribute(intact, "TimberRevision", "19.0-B5.1", "IntactRevision")
positive(intact, "FloorProbeCount", "IntactProbeCoverage")
attribute(intact, "FloorProbeFailures", 0, "IntactFloor")
attribute(intact, "HeadroomProbeFailures", 0, "IntactHeadroom")
attribute(intact, "FlueProbeFailures", 0, "IntactFlue")
attribute(intact, "PrimaryStairCount", 1, "SingleStair")
check(
	"ActualStairTreads",
	countNamed(intact, "Open oak stair tread") == 14,
	countNamed(intact, "Open oak stair tread")
)
local gallery = intact:FindFirstChild("Connecting upper front gallery")
check(
	"Gallery",
	gallery ~= nil and gallery:IsA("BasePart") and gallery.CanCollide and gallery.Size.Z >= 4.79,
	"4.8-stud native gallery"
)
local hearth = intact:FindFirstChild("Connected rear hall fireplace and chimney")
check(
	"IntactHearth",
	hearth ~= nil and hearth:GetAttribute("Lit") == true and countPrompts(hearth) == 1,
	"Lit fireplace and enabled prompt"
)
local door = intact:FindFirstChild("Working oak entrance")
check(
	"HouseDoor",
	door ~= nil and countPrompts(door) == 2 and door:GetAttribute("Open") == false,
	"Two approach prompts and initially closed"
)
check(
	"IntactDoorCollision",
	cast(intact, intactFrame:PointToWorldSpace(Vector3.new(0, 3, 8)), -intactFrame.ZVector * 4) ~= nil,
	"Closed entrance blocks a ray"
)
for _, item in { { basic, "Basic", "19.0-B6" }, { advanced, "Advanced", "19.0-B6.1" } } do
	local model, prefix, revision = item[1], item[2], item[3]
	attribute(model, "RuinRevision", revision, prefix .. "Revision")
	positive(model, "RemovedShingles", prefix .. "ShingleDamage")
	attribute(model, "RoofOpeningProbeFailures", 0, prefix .. "RoofOpening")
	local h = model:FindFirstChild("Connected rear hall fireplace and chimney")
	check(
		prefix .. "ColdHearth",
		h ~= nil and h:GetAttribute("Lit") == false and countPrompts(h) == 0,
		"Cold hearth; interaction disabled"
	)
	local d = model:FindFirstChild("Working oak entrance")
	check(prefix .. "Entrance", d ~= nil and countPrompts(d) == 2, "Both entrance prompts remain")
	check(prefix .. "Stair", countNamed(model, "Open oak stair tread") == 14, "All 14 treads retained")
end
local basicRemoved, advancedRemoved =
	basic:GetAttribute("RemovedShingles"), advanced:GetAttribute("RemovedShingles")
check(
	"DamageProgression",
	type(basicRemoved) == "number" and type(advancedRemoved) == "number" and advancedRemoved > basicRemoved,
	tostring(basicRemoved) .. " -> " .. tostring(advancedRemoved)
)
positive(advanced, "DamagedPlasterPanels", "ExposedLaths")
positive(advanced, "DamagedWindows", "WindowDamage")
positive(advanced, "DamagedFloorZones", "FloorDamage")
positive(advanced, "BrokenStorageJars", "PotteryDamage")
attribute(advanced, "RuinRouteProbeCount", 27, "RuinProbeCoverage")
attribute(advanced, "RuinRouteProbeFailures", 0, "RuinRoute")
attribute(advanced, "UpperFloorOpeningBlocked", false, "ActualUpperFloorGap")
local intactParts = inventory(intact, "Intact")
inventory(basic, "Basic")
local advancedParts = inventory(advanced, "Advanced")
report:SetAttribute("AdvancedPartDelta", advancedParts - intactParts)
-- Component test fixtures, not complete buildings. No decorative client mesh allocation.
local fixtures = Instance.new("Model")
fixtures.Name, fixtures.Parent = "Native masonry and opening fixtures", root
local wall = Masonry.wall(fixtures, CFrame.new(-75, 0, -46), 18, 9, 2, 190701, true)
Masonry.column(fixtures, CFrame.new(-60, 0, -46), 10, 2, true)
Masonry.buttress(fixtures, CFrame.new(-51, 0, -46), 4, 10, 4, true)
Masonry.foundation(fixtures, CFrame.new(-41, 0, -46), 7, 1.3, 3)
local archFrame = CFrame.new(-25, 0, -46)
local arch = Opening.arch(fixtures, archFrame, 8, 7, 2)
local windowFrame = CFrame.new(-7, 0, -46)
local window = Opening.window(fixtures, windowFrame, 6, 2, 5, 2)
local doorFrame = CFrame.new(13, 0, -46)
local doubleDoor = Opening.door(fixtures, doorFrame, 8, 7, 2)
local gateFrame = CFrame.new(34, 0, -46)
local gate = Opening.portcullis(fixtures, gateFrame, 9, 9, 2)
label("MASONRY / GOTHIC FIXTURES", Vector3.new(-48, 1, -36))
label("DOORS / GATE — PRESS E", Vector3.new(24, 1, -36))
check(
	"WallCollision",
	cast(wall, Vector3.new(-75, 4, -42), Vector3.new(0, 0, -8)) ~= nil,
	"Wall core blocks passage"
)
check(
	"ArchPassage",
	cast(arch, archFrame.Position + Vector3.new(0, 3, 4), Vector3.new(0, 0, -8)) == nil,
	"Clear center of arch"
)
check(
	"WindowBarrier",
	cast(window, windowFrame.Position + Vector3.new(0, 4, 4), Vector3.new(0, 0, -8)) ~= nil,
	"Window retains player barrier"
)
check(
	"DoubleDoorClosed",
	doubleDoor:GetAttribute("Open") == false
		and countPrompts(doubleDoor) == 2
		and cast(doubleDoor, doorFrame.Position + Vector3.new(1, 3, 4), Vector3.new(0, 0, -8)) ~= nil,
	"Closed collision and both prompts"
)
check(
	"GateClosed",
	gate:GetAttribute("Open") == false
		and countPrompts(gate) == 1
		and cast(gate, gateFrame.Position + Vector3.new(0, 3, 4), Vector3.new(0, 0, -8)) ~= nil,
	"Closed gate collision and prompt"
)
attribute(wall, "FinishedMasonry", true, "FinishedWall")
check(
	"FoundationBearing",
	cast(wall, Vector3.new(-75, 2, -44.8), Vector3.new(0, -3, 0)) ~= nil,
	"Projecting footing bears at wall base"
)
attribute(window, "Glazed", true, "WindowGlazed")
check("GlassGeometry", countNamed(window, "Fitted glass pane") == 64, "64 clipped native glass strips")
check(
	"WindowUpperBarrier",
	cast(window, windowFrame.Position + Vector3.new(0.5, 10.3, 4), Vector3.new(0, 0, -8)) ~= nil,
	"Upper pointed glazing has collision"
)
attribute(doubleDoor, "FittedGothicDoor", true, "FittedGothicDoor")
check(
	"DoorUpperClosure",
	cast(doubleDoor, doorFrame.Position + Vector3.new(0.5, 12, 4), Vector3.new(0, 0, -8)) ~= nil,
	"Solid leaf fills pointed upper opening"
)
check(
	"DoorPlankCount",
	countNamed(doubleDoor, "Fitted oak plank") == 96,
	"Two fitted leaves, no rectangular backing"
)
inventory(fixtures, "Fixtures")
-- Compare equal roof dimensions and style; distant-mode courses should use fewer parts.
local detailed = Roof.gable(root, CFrame.new(-22, 0, -76), 18, 4, 6, -6, 6, "clay", true, 190702)
local simple = Roof.gable(root, CFrame.new(22, 0, -76), 18, 4, 6, -6, 6, "clay", false, 190702)
label("DETAILED ROOF SAMPLE", Vector3.new(-22, 4, -63))
label("SIMPLIFIED ROOF SAMPLE", Vector3.new(22, 4, -63))
local detailParts = inventory(detailed, "DetailedRoof")
local simpleParts = inventory(simple, "SimpleRoof")
check(
	"RoofDetailReduction",
	simpleParts < detailParts,
	string.format("%d -> %d parts", detailParts, simpleParts)
)
check(
	"RoofDeckPreserved",
	countNamed(detailed, "Continuous structural roof deck") == 2
		and countNamed(simple, "Continuous structural roof deck") == 2,
	"Two decks in both styles"
)
report:SetAttribute("Passed", passed)
report:SetAttribute("Failed", failed)
report:SetAttribute("ManualChecksRequired", true)
report:SetAttribute("AutomatedStatus", if failed == 0 then "PASS" else "FAIL")
root:SetAttribute("WorkshopReady", true)
print(
	string.format(
		"[B7 RESULT] %d PASS / %d FAIL. Manual interaction, traversal, mesh visuals and device performance still required.",
		passed,
		failed
	)
)
