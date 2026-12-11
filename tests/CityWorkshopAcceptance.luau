local City = require(script.Parent.CityPlan)
local Plan = require(script.Parent.CityWorkshopPlan)

local Acceptance = {}

local function contained(part, parcel)
	local frame, h = part.CFrame, part.Size / 2
	local r, u, l = frame.RightVector, frame.UpVector, frame.LookVector
	local x = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z
	local z = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
	return City.contains(parcel, frame.X - x + 0.02, frame.Z - z + 0.02)
		and City.contains(parcel, frame.X + x - 0.02, frame.Z + z - 0.02)
end

function Acceptance.run(root, city, workshop, previousFailures)
	local report = Instance.new("Folder")
	report.Name = "WorkshopReport"
	report.Parent = root
	local passed, failed, samples = 0, 0, 0
	local function check(name, passedCheck, detail)
		report:SetAttribute(name, passedCheck)
		if passedCheck then
			passed += 1
		else
			failed += 1
			warn(string.format("[D5 FAIL] %s | %s", name, detail))
		end
	end

	check("EarlierPhaseRegression", previousFailures == 0, "C9 and D1-D4 should pass")
	local parcel
	for _, site in City.Sites do
		if site.name == Plan.Site then
			parcel = site.bounds
			break
		end
	end
	local fits, clipped = parcel ~= nil, ""
	for _, item in workshop.Model:GetDescendants() do
		if
			item:IsA("BasePart")
			and (
				not item.Anchored
				or ((item.CanCollide or item.Transparency < 1) and not contained(item, parcel))
			)
		then
			fits, clipped = false, item.Name
			break
		end
	end
	check("WorkshopParcel", fits, "Workshop piece outside parcel or unanchored: " .. clipped)
	check("ShingledRoof", workshop.Roof:GetAttribute("RoofTileCount") > 0, "Roof tiles above structural deck")
	check("TwoEntrances", #workshop.Doors == 2, "Smithy and joinery have independent doors")

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = { city.Ground, workshop.Model }
	local function route(frame, y, x1, z1, x2, z2, halfWidth)
		local delta = Vector2.new(x2 - x1, z2 - z1)
		local normal = Vector2.new(-delta.Y, delta.X).Unit
		local count = math.ceil(delta.Magnitude / 1.25)
		local clear = true
		for i = 0, count do
			for _, side in { -1, 0, 1 } do
				samples += 1
				local p = Vector2.new(x1, z1) + delta * (i / count) + normal * (side * halfWidth)
				local target = frame:PointToWorldSpace(Vector3.new(p.X, y, p.Y))
				local origin = target + Vector3.new(0, 0.14, 0)
				local down = workspace:Raycast(origin, Vector3.new(0, -0.32, 0), params)
				local up = workspace:Raycast(origin, Vector3.new(0, 7.86, 0), params)
				if
					not down
					or math.abs(down.Position.Y - target.Y) > 0.06
					or (up and up.Position.Y < target.Y + 8 - 0.002)
				then
					clear = false
				end
			end
		end
		return clear
	end
	local f = workshop.Frame
	local grade = City.grade(Plan.Z)
	check("CartCourt", route(CFrame.identity, grade, 194, 484, 194, 472.3, 2.65), "Service road to court")
	check(
		"CourtCrossing",
		route(CFrame.identity, grade, 179.2, 472.3, 204, 472.3, 1.05),
		"Court connects both bays"
	)
	check(
		"WaterApproach",
		route(CFrame.identity, grade, 185, 472.9, 178.65, 472.9, 0.75),
		"Clear approach to quench trough"
	)
	check(
		"SmithyApproach",
		route(f, Plan.Floor, Plan.ForgeDoorX, 7.4, Plan.ForgeDoorX, 2.55, 1.8),
		"Smithy door to anvil aisle"
	)
	check(
		"ForgeAisle",
		route(f, Plan.Floor, Plan.ForgeDoorX, 2.55, -11.2, 2.55, 1.3)
			and route(f, Plan.Floor, -11.2, 2.55, -11.2, -3.45, 1.2),
		"Three-point clearance around the anvil to the hearth"
	)
	check(
		"JoineryAisle",
		route(f, Plan.Floor, Plan.JoineryDoorX, 7.4, Plan.JoineryDoorX, -2.85, 1.85)
			and route(f, Plan.Floor, Plan.JoineryDoorX, -2.85, 12.6, -2.85, 0.72),
		"Door and access to the workbench"
	)

	for i, door in workshop.Doors do
		local count = 0
		for _, item in door.Model:GetDescendants() do
			if item:IsA("ProximityPrompt") and item.Enabled then
				count += 1
			end
		end
		params.FilterDescendantsInstances = { door.Model }
		local start = door.Frame:PointToWorldSpace(Vector3.new(0, 3, -2))
		local leaf = workspace:Raycast(start, door.Frame.ZVector * 4, params)
		check(
			"WorkshopDoor" .. i,
			count == 2 and leaf ~= nil and door.Model:GetAttribute("Open") == false,
			"Closed leaf and two approach controls"
		)
	end

	params.FilterDescendantsInstances = { workshop.Model }
	local dividerOrigin = f:PointToWorldSpace(Vector3.new(-1.4, 4.25, 1.4))
	check(
		"SolidFirePartition",
		workspace:Raycast(dividerOrigin, f.RightVector * 2.8, params) ~= nil,
		"Masonry divides the bays"
	)
	local forge = workshop.Forge
	local flueOrigin = forge.Frame:PointToWorldSpace(Vector3.new(0, 8.25, -2.72))
	check(
		"OpenForgeFlue",
		workspace:Raycast(flueOrigin, Vector3.new(0, Plan.Eave + Plan.Rise - 7, 0), params) == nil
			and forge.Hearth:GetAttribute("OpenFlue") == true,
		"Connected chimney shaft above the firebox"
	)
	check(
		"InitialForgeAction",
		forge.Controls.Heat.Enabled and not forge.Controls.Hammer.Enabled,
		"Only the first operation is available initially"
	)
	local transitioned = not forge.Act("Quench")
		and forge.Act("Heat")
		and forge.Controls.Hammer.Enabled
		and forge.Act("Hammer")
		and forge.Controls.Quench.Enabled
		and forge.Act("Quench")
		and forge.Model:GetAttribute("Stage") == "Finished"
		and forge.Controls.Clear.Enabled
	check("SharedFittingSequence", transitioned, "Heat, shape and quench use ordered shared state")
	check(
		"ResetFittingSequence",
		forge.Act("Clear") and forge.Model:GetAttribute("Stage") == "Idle",
		"Reset restores the demonstrator for the next player"
	)

	local vise = workshop.Vise
	local openAt = vise.Jaw.Position
	vise.SetClosed(true)
	check(
		"WorkingVise",
		vise.Model:GetAttribute("Clamped") == true
			and vise.Prompt.ActionText == "Release timber"
			and (vise.Jaw.Position - openAt).Magnitude > 0.3,
		"Vise jaw moves with its prompt"
	)
	vise.SetClosed(false)

	report:SetAttribute("Passed", passed)
	report:SetAttribute("Failed", failed)
	report:SetAttribute("RouteSamples", samples)
	print(string.format("[D5 RESULT] %d PASS / %d FAIL (%d circulation samples)", passed, failed, samples))
	return failed
end

return Acceptance
