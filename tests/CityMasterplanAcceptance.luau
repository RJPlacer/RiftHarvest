local Plan = require(script.Parent.CityPlan)

local Acceptance = {}

local function projectedBounds(part)
	local cf, half = part.CFrame, part.Size / 2
	local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector
	local x = math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z
	local z = math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z
	return Plan.rect(cf.X - x, cf.X + x, cf.Z - z, cf.Z + z)
end

function Acceptance.run(root, world, fortress)
	local report = Instance.new("Folder")
	report.Name = "AcceptanceReport"
	report.Parent = root
	local passed, failed = 0, 0
	local function check(name, ok, detail)
		report:SetAttribute(name, ok)
		if ok then
			passed += 1
		else
			failed += 1
			warn(string.format("[D1 FAIL] %s | %s", name, detail))
		end
	end

	check(
		"FortressRegression",
		fortress.Failed == 0 and fortress.Passed > 0 and fortress.Root:GetAttribute("C9Ready") == true,
		"Accepted FortressWorld probe results"
	)
	local c9Outside, cityInside, unanchored, unsafe, groundParts = 0, 0, 0, 0, 0
	local reserve = Plan.Fortress
	local epsilon = 0.002
	local inside =
		Plan.rect(reserve.x1 + epsilon, reserve.x2 - epsilon, reserve.z1 + epsilon, reserve.z2 - epsilon)
	local outside =
		Plan.rect(reserve.x1 - epsilon, reserve.x2 + epsilon, reserve.z1 - epsilon, reserve.z2 + epsilon)
	for _, object in fortress.Root:GetDescendants() do
		if object:IsA("BasePart") then
			local bounds = projectedBounds(object)
			if
				not (
					Plan.contains(outside, bounds.x1, bounds.z1)
					and Plan.contains(outside, bounds.x2, bounds.z2)
				)
			then
				c9Outside += 1
				warn(string.format("[D1 DETAIL] C9 part outside reserve: %s", object:GetFullName()))
			end
		end
	end
	for _, object in root:GetDescendants() do
		if object:IsA("BasePart") then
			if object:IsDescendantOf(world.Ground) then
				groundParts += 1
			end
			if Plan.overlaps(inside, projectedBounds(object)) then
				cityInside += 1
			end
			if not object.Anchored then
				unanchored += 1
			end
			if
				object:IsDescendantOf(world.Markers)
				and (object.CanCollide or object.CanQuery or object.CanTouch)
			then
				unsafe += 1
			end
		end
	end
	report:SetAttribute("CityGroundParts", groundParts)
	report:SetAttribute("FortressChecksPassed", fortress.Passed)
	check("CityClearOfFortress", cityInside == 0, string.format("%d city parts intrude", cityInside))
	check(
		"FortressFitsReservation",
		c9Outside == 0,
		string.format("%d parts outside C9 reservation", c9Outside)
	)
	check("Anchored", unanchored == 0, string.format("%d unanchored city parts", unanchored))
	check("MarkerSafety", unsafe == 0, string.format("%d interactive planning markers", unsafe))

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root, fortress.Root }
	params.RespectCanCollide = true
	local sampleCount = 0
	local function sample(x, z, grade, support)
		sampleCount += 1
		local point = Vector3.new(x, grade, z)
		local floor = workspace:Raycast(point + Vector3.new(0, 0.55, 0), Vector3.new(0, -1.1, 0), params)
		if
			not floor
			or math.abs(floor.Position.Y - grade) > 0.055
			or not floor.Instance:IsDescendantOf(support)
		then
			return false
		end
		return workspace:Raycast(point + Vector3.new(0, 0.09, 0), Vector3.new(0, 7.91, 0), params) == nil
	end

	local function route(name, a, b, width, support)
		local dx, dz = b.x - a.x, b.z - a.z
		local length = math.sqrt(dx * dx + dz * dz)
		local intervals = math.max(1, math.ceil(length / 3))
		local edge = math.max(0, width / 2 - 0.35)
		local misses, first = 0, ""
		for index = 0, intervals do
			for _, offset in { -edge, 0, edge } do
				local x = a.x + dx * index / intervals - dz * offset / length
				local z = a.z + dz * index / intervals + dx * offset / length
				if not sample(x, z, Plan.grade(z), support) then
					misses += 1
					if misses == 1 then
						first = string.format(" at X=%.2f Z=%.2f", x, z)
					end
				end
			end
		end
		check(name, misses == 0, string.format("%d floor/headroom misses%s", misses, first))
	end

	for index, segment in Plan.Roads do
		local a, b = Plan.Nodes[segment.from], Plan.Nodes[segment.to]
		if segment.from == "Keep" then
			a = { x = a.x, z = a.z + 0.05 }
		elseif segment.to == "NorthSeam" then
			b = { x = b.x, z = b.z - 0.05 }
		end
		route("Road" .. index, a, b, Plan.RoadClasses[segment.class].width, world.Ground)
	end
	for index, site in Plan.Sites do
		local e = site.entry
		if e then
			route("Entrance" .. index, { x = e.x, z = e.z }, { x = e.toX, z = e.toZ }, e.width, world.Ground)
		end
	end
	-- Sample both owners just off the joins. A ray exactly on a face boundary may hit either.
	route("KeepApproach", { x = 0, z = 111 }, { x = 0, z = 128.95 }, 16, fortress.Root)
	route("CityGateJoin", { x = 0, z = 129.05 }, { x = 0, z = 150 }, 16, world.Ground)
	local escape = Plan.EscapeLink
	route("EscapeScreenBypass", escape[1], escape[2], 4, fortress.Root)
	route("EscapeMeadowJoin", escape[2], { x = escape[3].x, z = -159.95 }, 4, fortress.Root)
	route("EscapeCityJoin", { x = escape[3].x, z = -160.05 }, { x = -13, z = -168 }, 8, world.Ground)
	for index, location in { { x = -25, z = 436 }, { x = 25, z = 436 }, { x = 0, z = 555 }, Plan.Spawn } do
		check(
			"PublicSurface" .. index,
			sample(location.x, location.z, Plan.grade(location.z), world.Ground),
			"Market square, gate or spawn floor/headroom"
		)
	end
	check(
		"Spawn",
		world.Spawn.Enabled and world.Spawn.Neutral and not world.Spawn.CanCollide,
		"Supported single neutral arrival off the trade axis"
	)
	report:SetAttribute("SurfaceSamples", sampleCount)
	report:SetAttribute("Passed", passed)
	report:SetAttribute("Failed", failed)
	print(
		string.format(
			"[D1 RESULT] %d PASS / %d FAIL (%d surface probes, %d city ground parts)",
			passed,
			failed,
			sampleCount,
			groundParts
		)
	)
	return failed
end

return Acceptance
