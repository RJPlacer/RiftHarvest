local Plan = require(script.Parent.CityResidencePlan)
local City = require(script.Parent.CityPlan)

local Acceptance = {}

local function horizontalBounds(part)
	local cf, half = part.CFrame, part.Size / 2
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local x = math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z
	local z = math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z
	return cf.X - x, cf.X + x, cf.Z - z, cf.Z + z
end

function Acceptance.run(root, world, houses, prerequisiteFailures)
	local report = Instance.new("Folder")
	report.Name = "ResidenceReport"
	report.Parent = root
	local passed, failed, samples = 0, 0, 0
	local function check(name, ok, detail)
		report:SetAttribute(name, ok)
		if ok then
			passed += 1
		else
			failed += 1
			warn(string.format("[D3 FAIL] %s | %s", name, detail))
		end
	end
	check("EarlierPhaseRegression", prerequisiteFailures == 0, "C9, D1 and D2 probes must pass")
	check(
		"BuildingCount",
		#houses == #Plan.Plots,
		"West hall house, two east work dwellings, Upper Ward manor"
	)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.RespectCanCollide = true
	local function stand(frame, x, y, z)
		samples += 1
		local p = frame:PointToWorldSpace(Vector3.new(x, y, z))
		local floor = workspace:Raycast(p + Vector3.new(0, 0.13, 0), Vector3.new(0, -0.26, 0), params)
		local overhead = workspace:Raycast(p + Vector3.new(0, 0.13, 0), Vector3.new(0, 7.87, 0), params)
		return floor ~= nil
			and math.abs(floor.Position.Y - p.Y) <= 0.06
			and (overhead == nil or overhead.Position.Y >= p.Y + 8 - 0.002)
	end

	local function walk(frame, y, route)
		local misses = 0
		local dx, dz = route[3] - route[1], route[4] - route[2]
		local length = math.sqrt(dx * dx + dz * dz)
		local count = math.max(1, math.ceil(length / 1.6))
		for i = 0, count do
			for _, offset in { -route[5], 0, route[5] } do
				local x = route[1] + dx * i / count - dz * offset / length
				local z = route[2] + dz * i / count + dx * offset / length
				if not stand(frame, x, y, z) then
					misses += 1
				end
			end
		end
		return misses
	end

	params.FilterDescendantsInstances = { world.Ground }
	for i, path in Plan.Paths do
		local b = path.bounds
		local x, z = (b.x1 + b.x2) / 2, (b.z1 + b.z2) / 2
		check(
			"Yard" .. i,
			stand(CFrame.identity, x, City.grade(z), z),
			path.name .. " requires bearing ground"
		)
	end

	local sites = {}
	for _, site in City.Sites do
		sites[site.name] = site.bounds
	end
	for index, record in houses do
		local plot, building = record.Plot, record.Building
		local prefix = "House" .. index
		local parcel = sites[plot.site]
		local outside, moving = 0, 0
		for _, part in building:GetDescendants() do
			if part:IsA("BasePart") then
				if not part.Anchored then
					moving += 1
				end
				if part.CanCollide or part.Transparency < 1 then
					local x1, x2, z1, z2 = horizontalBounds(part)
					if
						x1 < parcel.x1 - 0.02
						or x2 > parcel.x2 + 0.02
						or z1 < parcel.z1 - 0.02
						or z2 > parcel.z2 + 0.02
					then
						outside += 1
						warn(string.format("[D3 DETAIL] %s exceeds %s", part:GetFullName(), plot.site))
					end
				end
			end
		end
		check(
			prefix .. "Parcel",
			outside == 0 and moving == 0,
			string.format("%s: %d protruding or unanchored parts", building.Name, outside + moving)
		)
		params.FilterDescendantsInstances = { building }
		if plot.use == "family" then
			check(
				prefix .. "AcceptedInterior",
				building:GetAttribute("FloorProbeFailures") == 0
					and building:GetAttribute("HeadroomProbeFailures") == 0
					and building:GetAttribute("FlueProbeFailures") == 0
					and building:GetAttribute("PrimaryStairCount") == 1,
				"Reused Wealden hall, gallery, staircase and flue"
			)
			local door = building:FindFirstChild("Working oak entrance")
			check(
				prefix .. "Door",
				door ~= nil
					and door:GetAttribute("Open") == false
					and door:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil,
				"Original working family entrance"
			)
			continue
		end

		local stair = record.Stair
		local stairOK = true
		for i = 1, stair.count do
			local y = Plan.Floor + (Plan.Loft - Plan.Floor) * i / stair.count
			local z = stair.fromZ + (stair.toZ - stair.fromZ) * (i - 0.5) / stair.count
			for _, offset in { -2.1, 0, 2.1 } do
				local supported = stand(record.Frame, stair.x + offset, y, z)
				stairOK = stairOK and supported
			end
		end
		check(
			prefix .. "Stair",
			stairOK,
			building.Name .. " stair treads must have support and eight studs of headroom"
		)
		local manor = plot.use == "manor"
		local groundRoutes, upperRoutes
		if manor then
			groundRoutes = {
				{ -7.5, 8.1, -7.5, -7, 1.25 },
				{ -7.5, 7.8, 17, 7.8, 1.15 },
				{ 15.3, 6.6, 15.3, -6.1, 0.85 },
			}
			upperRoutes = {
				{ 8.5, -8, 15.2, -8, 1.12 },
				{ 15.2, -8, 15.2, 6.2, 0.95 },
			}
		else
			groundRoutes = {
				{ -0.1, 9.2, -0.1, -6.1, 1.1 },
				{ -0.1, 8.4, -8.7, 8.4, 1.12 },
				{ 2.2, 4.9, 2.2, -6.5, 0.95 },
			}
			upperRoutes = {
				{ -8.7, -8.6, 0.8, -8.6, 1.0 },
				{ 0.8, -8.6, 0.8, 7.4, 1.0 },
			}
		end
		local misses = 0
		for _, route in groundRoutes do
			misses += walk(record.Frame, Plan.Floor, route)
		end
		for _, route in upperRoutes do
			misses += walk(record.Frame, Plan.Loft, route)
		end
		check(
			prefix .. "Rooms",
			misses == 0,
			string.format("%s: %d blocked or unsupported circulation samples", building.Name, misses)
		)

		local doorCount = if manor then 2 else 1
		check(
			prefix .. "Envelope",
			#record.Doors == doorCount
				and #record.Windows >= 5
				and record.Roof:GetAttribute("RoofTileCount") > 0,
			"Fitted openings and a structural roof"
		)
		for doorIndex, door in record.Doors do
			local prompts = 0
			for _, item in door.model:GetDescendants() do
				if item:IsA("ProximityPrompt") and item.Enabled then
					prompts += 1
				end
			end
			params.FilterDescendantsInstances = { door.model }
			local hit = workspace:Raycast(
				door.frame:PointToWorldSpace(Vector3.new(0, 3, 2)),
				-door.frame.ZVector * 4,
				params
			)
			check(
				prefix .. "Door" .. doorIndex,
				prompts == 2 and hit ~= nil and door.model:GetAttribute("Open") == false,
				"Closed entrance blocks the threshold and provides a control on either side"
			)
		end

		params.FilterDescendantsInstances = { building }
		for hearthIndex, fireplace in record.Hearths do
			local base = fireplace.frame:PointToWorldSpace(Vector3.new(0, 8.25, -2.72))
			local flue = workspace:Raycast(base, fireplace.frame.UpVector * (fireplace.stack - 7.65), params)
			check(
				prefix .. "Flue" .. hearthIndex,
				flue == nil and fireplace.model:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil,
				"Open chimney shaft and enabled operation point"
			)
		end
	end

	report:SetAttribute("Passed", passed)
	report:SetAttribute("Failed", failed)
	report:SetAttribute("CirculationSamples", samples)
	print(
		string.format(
			"[D3 RESULT] %d PASS / %d FAIL (%d floor and clearance samples)",
			passed,
			failed,
			samples
		)
	)
	return failed
end

return Acceptance
