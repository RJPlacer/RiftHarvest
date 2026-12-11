local City = require(script.Parent.CityPlan)
local Plan = require(script.Parent.CityMarketPlan)

local Acceptance = {}

local function bounds(part)
	local cf, half = part.CFrame, part.Size / 2
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local x = math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z
	local z = math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z
	return City.rect(cf.X - x, cf.X + x, cf.Z - z, cf.Z + z)
end

function Acceptance.run(root, city, market, earlierFailures)
	local report = Instance.new("Folder")
	report.Name = "MarketReport"
	report.Parent = root
	local passed, failed, samples = 0, 0, 0
	local function check(name, ok, detail)
		report:SetAttribute(name, ok)
		if ok then
			passed += 1
		else
			failed += 1
			warn(string.format("[D4 FAIL] %s | %s", name, detail))
		end
	end
	check("EarlierPhaseRegression", earlierFailures == 0, "C9 and D1–D3 must pass")
	check("StallsBuilt", #market.Stalls == #Plan.Stalls, "One stall per planned merchant use")

	local parcels = {}
	for _, site in City.Sites do
		parcels[site.name] = site.bounds
	end
	local function envelope(record, parcel, keepAislesClear)
		for _, item in record.Model:GetDescendants() do
			if item:IsA("BasePart") then
				if not item.Anchored then
					return false, item:GetFullName()
				end
				-- Invisible, nonphysical door controls belong in their approach lanes.
				if not item.CanCollide and item.Transparency == 1 then
					continue
				end
				local b = bounds(item)
				if
					not City.contains(parcel, b.x1 + 0.02, b.z1 + 0.02)
					or not City.contains(parcel, b.x2 - 0.02, b.z2 - 0.02)
				then
					return false, item:GetFullName()
				end
				if keepAislesClear then
					for _, aisle in Plan.Aisles do
						if City.overlaps(b, aisle) then
							return false, item:GetFullName()
						end
					end
				end
			end
		end
		return true, record.Model.Name
	end
	for i, stall in market.Stalls do
		local ok, detail = envelope(stall, City.Market, true)
		check("StallEnvelope" .. i, ok, detail)
	end
	for _, name in { "Inn", "Hall", "Stable" } do
		local record = market[name]
		local ok, detail = envelope(record, parcels[record.Plot.site], false)
		check(name .. "Envelope", ok, detail)
		check(
			name .. "Roof",
			record.Roof:GetAttribute("RoofTileCount") > 0,
			"A supported shingled roof is required"
		)
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.RespectCanCollide = true
	local function at(frame, x, y, z)
		samples += 1
		local p = frame:PointToWorldSpace(Vector3.new(x, y, z))
		local origin = p + Vector3.new(0, 0.14, 0)
		local floorHit = workspace:Raycast(origin, Vector3.new(0, -0.30, 0), params)
		local above = workspace:Raycast(origin, Vector3.new(0, 7.86, 0), params)
		return floorHit ~= nil
			and math.abs(floorHit.Position.Y - p.Y) <= 0.065
			and (above == nil or above.Position.Y >= p.Y + 8 - 0.002)
	end
	local function line(frame, y, x1, z1, x2, z2, halfWidth)
		local delta = Vector2.new(x2 - x1, z2 - z1)
		local normal = Vector2.new(-delta.Y, delta.X).Unit
		local count = math.ceil(delta.Magnitude / 1.5)
		local clear = true
		for i = 0, count do
			for _, side in { -1, 0, 1 } do
				local sample = Vector2.new(x1, z1) + delta * (i / count) + normal * (side * halfWidth)
				local supported = at(frame, sample.X, y, sample.Y)
				clear = clear and supported
			end
		end
		return clear
	end

	params.FilterDescendantsInstances = { city.Ground, market.Model }
	local grade = City.grade(436)
	check("TradeAxis", line(CFrame.identity, grade, 0, 409, 0, 464, 10.3), "North–south market crossing")
	check("CrossStreet", line(CFrame.identity, grade, -34, 436, 34, 436, 6.2), "East–west market crossing")
	check(
		"WestStallFrontage",
		line(CFrame.identity, grade, -15, 414, -15, 459, 0.9),
		"Orchard and pottery customer aisle"
	)
	check(
		"EastStallFrontage",
		line(CFrame.identity, grade, 15, 414, 15, 425, 0.9),
		"Cloth sellers' customer aisle"
	)
	check("StableYard", line(CFrame.identity, grade, -126, 465, -92, 465, 1.65), "Service street to stable")
	check(
		"LoadingCourt",
		line(CFrame.identity, grade, 101.5, 462, 138, 462, 2.4),
		"Cart staging to service street"
	)
	check(
		"HallApproach",
		line(CFrame.identity, grade, 64.5, 436, 64.5, 452.3, 2.4),
		"Public cross street to weigh house"
	)
	check(
		"InnApproach",
		line(CFrame.identity, grade, -60, 436, -60, 452.7, 2.2),
		"Public cross street to inn"
	)

	local inn, hall, stable = market.Inn, market.Hall, market.Stable
	params.FilterDescendantsInstances = { hall.Model }
	check("TradeRoom", line(hall.Frame, Plan.Floor, -11.5, -7.6, -11.5, 0.5, 1.65), "Public entrance to hall")
	check(
		"Stockroom",
		line(hall.Frame, Plan.Floor, -11.5, 0.5, 21.1, 0.5, 2.4),
		"Clear receiving passage into stockroom"
	)
	params.FilterDescendantsInstances = { stable.Model }
	for i, x in { -2.6, 2.6 } do
		check(
			"StableBay" .. i,
			line(stable.Frame, Plan.Floor, x, 3.9, x, -1.2, 1.2),
			"Open standing room and feed access"
		)
	end

	params.FilterDescendantsInstances = { inn.Model }
	check("CommonRoom", line(inn.Frame, Plan.Floor, 8.5, -7.4, 8.5, 5.0, 1.0), "Front door to common room")
	check(
		"Kitchen",
		line(inn.Frame, Plan.Floor, -10.25, 7.4, -10.25, 1.15, 1.35),
		"Service door to hearth aisle"
	)
	check(
		"StairApproach",
		line(inn.Frame, Plan.Floor, 8.3, -4.6, 1.85, -4.6, 1.35),
		"Common room to the first tread"
	)
	local stair = Plan.Stair
	local treadClear = true
	for i = 1, stair.steps do
		local x = stair.fromX + (stair.toX - stair.fromX) * (i - 0.5) / stair.steps
		local y = Plan.Floor + (Plan.LodgingFloor - Plan.Floor) * i / stair.steps
		for _, offset in { -2.1, 0, 2.1 } do
			local supported = at(inn.Frame, x, y, stair.z + offset)
			treadClear = treadClear and supported
		end
	end
	check("InnTreads", treadClear, "Every stair tread requires support and eight studs of clearance")
	check(
		"UpperLanding",
		line(inn.Frame, Plan.LodgingFloor, -13.3, -4.6, -13.3, 0.7, 1.4),
		"Supported turning landing"
	)
	check(
		"LodgingGallery",
		line(inn.Frame, Plan.LodgingFloor, -13.3, 0.75, Plan.Lodging.dividerX - 1.55, 0.75, 1.35),
		"Landing to both guest doors"
	)
	check(
		"WestGuestRoom",
		line(inn.Frame, Plan.LodgingFloor, -9.4, 5.5, 1.8, 5.5, 1.5),
		"Three-stud walking lane across the west room to the bed"
	)
	check(
		"EastGuestRoom",
		line(inn.Frame, Plan.LodgingFloor, 8.05, 0.75, 13.9, 0.75, 1.6)
			and line(inn.Frame, Plan.LodgingFloor, 9.8, 1.9, 9.8, 6.85, 1.15),
		"Clear turning and bedside space in the east room"
	)
	local flue = inn.FlueFrame:PointToWorldSpace(Vector3.new(0, 8.25, -2.72))
	local top = inn.Plot.eave + inn.Plot.rise + 1.5
	local hit = workspace:Raycast(flue, Vector3.new(0, top - 8.25, 0), params)
	check(
		"OpenHearthFlue",
		hit == nil and inn.Hearth:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil,
		"Functional hearth connected to a clear exterior flue"
	)

	check(
		"DoorCount",
		#inn.Doors == 4 and #hall.Doors == 2,
		"Two inn entrances, two guest doors and two merchant entries"
	)
	for _, record in { inn, hall } do
		for _, door in record.Doors do
			local name = door.Model.Name:gsub("%W", "")
			local prompts, interiorPrompts, galleryPrompts = 0, 0, 0
			for _, item in door.Model:GetDescendants() do
				if item:IsA("ProximityPrompt") and item.Enabled then
					prompts += 1
					local anchor = item.Parent :: BasePart
					local side = door.Frame:PointToObjectSpace(anchor.Position).Z
					if side > 0 then
						interiorPrompts += 1
					elseif side < 0 then
						galleryPrompts += 1
					end
				end
			end
			params.FilterDescendantsInstances = { door.Model }
			local start = door.Frame:PointToWorldSpace(Vector3.new(0, 3, -2))
			local blocked = workspace:Raycast(start, door.Frame.ZVector * 4, params) ~= nil
			check(
				name,
				prompts == 2 and blocked and door.Model:GetAttribute("Open") == false,
				"Closed leaf blocks passage and has a prompt on each side"
			)
			if door.SetOpen then
				local opened = door.SetOpen(true)
				local panelClear = workspace:Raycast(start, door.Frame.ZVector * 4, params) == nil
				params.FilterDescendantsInstances = { inn.Model }
				local exitClear = line(door.Frame, 0, 0, 2.25, 0, -1.55, 2.0)
				local closed = door.SetOpen(false)
				check(
					name .. "Exit",
					opened
						and panelClear
						and exitClear
						and closed
						and interiorPrompts == 1
						and galleryPrompts == 1,
					"Door opens from the room and clears a four-stud exit across the threshold"
				)
			end
		end
	end

	report:SetAttribute("Passed", passed)
	report:SetAttribute("Failed", failed)
	report:SetAttribute("FloorSamples", samples)
	print(
		string.format(
			"[D4 RESULT] %d PASS / %d FAIL (%d floor and clearance samples)",
			passed,
			failed,
			samples
		)
	)
	return failed
end

return Acceptance
