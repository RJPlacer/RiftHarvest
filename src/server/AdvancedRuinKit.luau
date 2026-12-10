-- B6.1: advanced deterioration derived from the intact B5.1 residence.
-- +Z is the front. Local damage is tied to a failed front roof bay over the right room.
local Kit = {}
local soil = Color3.fromRGB(83, 79, 61)
local moss = Color3.fromRGB(76, 91, 51)
local oak = Color3.fromRGB(91, 72, 52)
local clay = Color3.fromRGB(116, 75, 54)
local function part(parent, name, cf, size, tint, material)
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size = name, cf, size
	p.Color, p.Material = tint, material
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- In front-slope coordinates, each strip has a different upslope/downhill fracture edge.
local cuts = {
	{ -4.5, -2.5, 3.8, 6.4 },
	{ -2.5, -0.8, 4.6, 6.0 },
	{ 8, 10.3, 5.0, 10.5 },
	{ 10.3, 12.7, 3.6, 13.0 },
	{ 12.7, 15.4, 3.2, 14.2 },
	{ 15.4, 17.5, 5.0, 12.8 },
}
local function overlap(a, b, c, d)
	return math.min(b, d) - math.max(a, c) > 0.001
end
local function piece(p, parent, slope, a, b, c, d, normal)
	if b - a <= 0.001 or d - c <= 0.001 then
		return
	end
	local q = p:Clone()
	q.Size = Vector3.new(b - a, p.Size.Y, d - c)
	q.CFrame = slope * CFrame.new((a + b) / 2, normal, (c + d) / 2)
	q.Name = "Surviving " .. p.Name
	q.Parent = parent
end
local function split(p, slope)
	local v = slope:PointToObjectSpace(p.Position)
	local x0, x1 = v.X - p.Size.X / 2, v.X + p.Size.X / 2
	local d0, d1 = v.Z - p.Size.Z / 2, v.Z + p.Size.Z / 2
	local cursor = x0
	for _, band in cuts do
		local a, b = math.max(x0, band[1]), math.min(x1, band[2])
		if b > a then
			piece(p, p.Parent, slope, cursor, a, d0, d1, v.Y)
			piece(p, p.Parent, slope, a, b, d0, math.min(d1, band[3]), v.Y)
			piece(p, p.Parent, slope, a, b, math.max(d0, band[4]), d1, v.Y)
			cursor = b
		end
	end
	piece(p, p.Parent, slope, cursor, x1, d0, d1, v.Y)
	p:Destroy()
end
-- Split a plaster panel in its own XY plane. Stepped fracture edges expose real laths.
local function wallPiece(p, a, b, c, d)
	if b - a < 0.02 or d - c < 0.02 then
		return
	end
	local q = p:Clone()
	q.Name = "Surviving plaster fragment"
	q.Size = Vector3.new(b - a, d - c, p.Size.Z)
	q.CFrame = p.CFrame * CFrame.new((a + b) / 2, (c + d) / 2, 0)
	q.Parent = p.Parent
end
local function line(parent, name, a, b, width, tint, material)
	if (b - a).Magnitude < 0.025 then
		return
	end
	part(
		parent,
		name,
		CFrame.lookAt((a + b) / 2, b),
		Vector3.new(width, width, (b - a).Magnitude),
		tint,
		material
	)
end
local function plasterDamage(p, detail, rng)
	local w, h = p.Size.X / 2, p.Size.Y / 2
	local cx = rng:NextNumber(-w * 0.22, w * 0.22)
	local cy = -h * 0.22
	local dx, dy = math.min(w * 0.66, 1.05), math.min(h * 0.66, 1.15)
	local bands = {
		{ cx - dx, cx - dx * 0.55, cy - dy * 0.45, cy + dy * 0.55 },
		{ cx - dx * 0.55, cx + dx * 0.3, cy - dy, cy + dy },
		{ cx + dx * 0.3, cx + dx, cy - dy * 0.68, cy + dy * 0.35 },
	}
	local cursor = -w
	for _, band in bands do
		local a, b, c, d = table.unpack(band)
		wallPiece(p, cursor, a, -h, h)
		wallPiece(p, a, b, -h, c)
		wallPiece(p, a, b, d, h)
		for j = 0, math.floor((d - c) / 0.23) do
			local y = c + 0.08 + j * 0.23
			if y < d - 0.04 then
				local lath = part(
					detail,
					"Exposed wooden lath",
					p.CFrame * CFrame.new((a + b) / 2, y, 0),
					Vector3.new(b - a + 0.035, 0.105, 0.13),
					oak:Lerp(soil, rng:NextNumber(0, 0.45)),
					Enum.Material.Wood
				)
				lath.CanCollide, lath.CanQuery = true, true
			end
		end
		cursor = b
	end
	wallPiece(p, cursor, w, -h, h)
	-- Fractures run outward on both faces; use narrow, non-colliding geometry.
	for _, side in { -1, 1 } do
		local z = side * (p.Size.Z / 2 + 0.012)
		for _, sign in { -1, 1 } do
			local a = Vector3.new(cx, cy + sign * dy, z)
			local b = Vector3.new(cx + dx * 0.25, math.clamp(a.Y + sign * 0.24, -h + 0.04, h - 0.04), z)
			local c = Vector3.new(
				math.clamp(b.X + dx * 0.48, -w + 0.04, w - 0.04),
				math.clamp(b.Y + sign * 0.3, -h + 0.04, h - 0.04),
				z
			)
			local d = Vector3.new(
				math.clamp(c.X - dx * 0.2, -w + 0.04, w - 0.04),
				math.clamp(c.Y + sign * 0.28, -h + 0.04, h - 0.04),
				z
			)
			for _, seg in { { a, b }, { b, c }, { c, d } } do
				line(
					detail,
					"Plaster fracture",
					p.CFrame:PointToWorldSpace(seg[1]),
					p.CFrame:PointToWorldSpace(seg[2]),
					0.032,
					Color3.fromRGB(78, 67, 53),
					Enum.Material.Concrete
				)
			end
		end
	end
	p:Destroy()
end
local function advanced(house, frame, hearth, roof, debris, rng)
	local detail = Instance.new("Model")
	detail.Name, detail.Parent = "B6.1 / structural decay and household remains", house
	local walls, windows, floorCuts, brokenPots = 0, 0, 0, 0
	local panels = {}
	local zoneCounts = { front = 0, side = 0, rear = 0 }
	for _, p in house:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Lime plaster infill" and p.Size.X >= 1.8 and p.Size.Y >= 1.6 then
			local v = frame:PointToObjectSpace(p.Position)
			if (v.X > 8 and v.Y > 2) or (v.X < -8 and v.Z > 5) or (v.Z < -12 and math.abs(v.X) > 4) then
				table.insert(panels, p)
			end
		end
	end
	-- Stable spatial selection: damage distributed across front, side and rear panels.
	for _, p in panels do
		local v = frame:PointToObjectSpace(p.Position)
		local front = v.Z > 5 and math.abs(v.X) < 17.8
		local side = math.abs(v.X) > 17.8
		local rear = v.Z < -12
		local zone = if side then "side" elseif rear then "rear" elseif front then "front" else nil
		if zone and zoneCounts[zone] < 7 and rng:NextNumber() < 0.78 then
			plasterDamage(p, detail, rng)
			zoneCounts[zone] += 1
			walls += 1
		end
	end
	-- Retain structural jambs and the original window fall protection. Break visible mullions.
	for _, window in house:GetChildren() do
		if window.Name == "Timber mullioned window" then
			local members = {}
			for _, p in window:GetChildren() do
				if p:IsA("BasePart") and p.Name == "Carved mullion" then
					table.insert(members, p)
				end
			end
			if #members == 3 then
				local v = frame:PointToObjectSpace(members[2].Position)
				if math.abs(v.X) > 7 and (v.Z > 5 or v.X > 0) then
					local p = members[2]
					for _, sign in { -1, 1 } do
						local q = p:Clone()
						q.Name = "Broken mullion stump"
						q.Size = Vector3.new(p.Size.X, p.Size.Y * 0.23, p.Size.Z)
						q.CFrame = p.CFrame * CFrame.new(0, sign * p.Size.Y * 0.385, 0)
						q.Parent = window
					end
					p:Destroy()
					if v.X > 8 and v.Y > 9 then
						members[1]:Destroy()
					end
					windows += 1
				end
			end
		end
	end
	-- Actual floorboard gaps in the right bay under the leak, away from stair/gallery probes.
	local floor =
		assert(house:FindFirstChild("Continuous right chamber floor"), "Right chamber floor missing")
	assert(floor:IsA("BasePart"), "Expected floor part")
	local f = floor.CFrame
	local function floorPiece(a, b, c, d)
		if b - a < 0.02 or d - c < 0.02 then
			return
		end
		local q = floor:Clone()
		q.Name = "Surviving right floorboards"
		q.Size = Vector3.new(b - a, floor.Size.Y, d - c)
		q.CFrame = frame * CFrame.new((a + b) / 2, frame:PointToObjectSpace(f.Position).Y, (c + d) / 2)
		q.Parent = house
	end
	-- Hole: x 16.1..17.65, z 1.3..3.1; keep x <=15.8 continuous.
	floorPiece(6, 16.1, -13.2, 9.8)
	floorPiece(17.65, 18, -13.2, 9.8)
	floorPiece(16.1, 17.65, -13.2, 1.3)
	floorPiece(16.1, 17.65, 3.1, 9.8)
	-- Remaining short board ends and joist span the gap visibly but not invisibly.
	floorPiece(16.1, 16.45, 1.3, 2.55)
	floorPiece(17.25, 17.65, 2.05, 3.1)
	part(
		detail,
		"Exposed floor joist",
		frame * CFrame.new(16.875, 8.65, 2.3),
		Vector3.new(1.55, 0.28, 0.22),
		oak,
		Enum.Material.Wood
	)
	floor:Destroy()
	floorCuts += 1
	local groundFloor = assert(house:FindFirstChild("Continuous ground floor"), "Ground floor missing")
	assert(groundFloor:IsA("BasePart"), "Expected ground floor part")
	local function groundPiece(a, b, c, d)
		local q = groundFloor:Clone()
		q.Name = "Surviving ground floorboards"
		q.Size = Vector3.new(b - a, groundFloor.Size.Y, d - c)
		q.CFrame = frame
			* CFrame.new((a + b) / 2, frame:PointToObjectSpace(groundFloor.Position).Y, (c + d) / 2)
		q.Parent = house
	end
	-- A shallow rotten edge near the right wall; the meadow is below at y=0.
	groundPiece(-18, 16.15, -13.2, 8)
	groundPiece(17.55, 18, -13.2, 8)
	groundPiece(16.15, 17.55, -13.2, 4.4)
	groundPiece(16.15, 17.55, 6.25, 8)
	groundPiece(16.15, 16.5, 4.4, 5.25)
	groundFloor:Destroy()
	floorCuts += 1
	-- Worn stairs keep every walk surface and handrail; shallow cracks sit at tread edges.
	for _, p in house:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Open oak stair tread" then
			p.Color = p.Color:Lerp(soil, 0.30)
			local a =
				p.CFrame:PointToWorldSpace(Vector3.new(-p.Size.X / 2 + 0.16, p.Size.Y / 2 + 0.009, -0.12))
			local b = p.CFrame:PointToWorldSpace(Vector3.new(-p.Size.X / 2 + 0.9, p.Size.Y / 2 + 0.009, 0.08))
			line(detail, "Split stair edge", a, b, 0.035, oak:Lerp(soil, 0.7), Enum.Material.Wood)
		end
	end
	-- Split surface grain on the surviving posts, without weakening their collision.
	local marked = 0
	for _, p in house:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Principal post" and marked < 14 then
			local v = frame:PointToObjectSpace(p.Position)
			if v.X > 5 or v.Z > 5 then
				for _, face in { -1, 1 } do
					local z = face * (p.Size.Z / 2 + 0.012)
					local a = p.CFrame:PointToWorldSpace(Vector3.new(-0.07, -p.Size.Y * 0.32, z))
					local b = p.CFrame:PointToWorldSpace(Vector3.new(0.04, -p.Size.Y * 0.08, z))
					local c = p.CFrame:PointToWorldSpace(Vector3.new(-0.03, p.Size.Y * 0.12, z))
					line(
						detail,
						"Weather split in oak",
						a,
						b,
						0.035,
						Color3.fromRGB(47, 36, 29),
						Enum.Material.Wood
					)
					line(
						detail,
						"Weather split in oak",
						b,
						c,
						0.028,
						Color3.fromRGB(47, 36, 29),
						Enum.Material.Wood
					)
				end
				marked += 1
			end
		end
	end
	-- Worn pottery: remove whole jar and corresponding neck; leave fragments on the shelf.
	for _, shelf in house:GetDescendants() do
		if shelf.Name == "Pantry shelves and earthenware" then
			local jars, necks = {}, {}
			for _, p in shelf:GetChildren() do
				if p:IsA("BasePart") then
					if p.Name == "Clay storage jar" then
						table.insert(jars, p)
					end
					if p.Name == "Jar neck" then
						table.insert(necks, p)
					end
				end
			end
			for j, p in jars do
				if j % 3 == 1 then
					for _, neck in necks do
						if neck.Parent and (neck.Position - p.Position).Magnitude < 0.5 then
							neck:Destroy()
						end
					end
					for k = 1, 3 do
						part(
							detail,
							"Broken pottery shard",
							p.CFrame * CFrame.new((k - 2) * 0.17, -0.24, 0.1) * CFrame.Angles(0, k * 0.8, 0.2),
							Vector3.new(0.19, 0.12, 0.23),
							clay,
							Enum.Material.Slate
						)
					end
					p:Destroy()
					brokenPots += 1
				end
			end
		end
	end
	-- Split a bench seat into supported surviving pieces, leaving a missing central section.
	for _, p in house:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Bench seat" then
			local v = frame:PointToObjectSpace(p.Position)
			if v.X > 14 then
				for _, sign in { -1, 1 } do
					local q = p:Clone()
					q.Name = "Broken supported bench seat"
					q.Size = Vector3.new(p.Size.X, p.Size.Y, 1.4)
					q.CFrame = p.CFrame * CFrame.new(0, 0, sign * 1.2)
					q.Parent = p.Parent
				end
				part(
					detail,
					"Fallen bench plank",
					frame * CFrame.new(v.X, 0.82, v.Z + 0.7) * CFrame.Angles(0, 0.36, 0),
					Vector3.new(0.85, 0.17, 0.9),
					oak,
					Enum.Material.Wood
				)
				p:Destroy()
			end
		end
	end
	-- Soot and chipped facing on the cold hearth; preserve hollow masonry core.
	for _, p in hearth:GetChildren() do
		if p:IsA("BasePart") then
			if
				p.Name == "Hearth stone lintel"
				or p.Name == "Tapered open smoke chamber"
				or p.Name == "Hearth log"
			then
				p.Color = p.Color:Lerp(Color3.fromRGB(39, 35, 31), 0.47)
			elseif p.Name == "Chimney face stone" then
				p.Color = p.Color:Lerp(soil, rng:NextNumber(0.18, 0.56))
				if rng:NextNumber() < 0.17 then
					p:Destroy()
				end
			end
		end
	end
	for _, p in roof:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Overlapping roof shingle" then
			local v = frame:PointToObjectSpace(p.Position)
			if v.X > 7 or rng:NextNumber() < 0.13 then
				p.Color = p.Color:Lerp(moss, rng:NextNumber(0.20, 0.63))
				-- Slight tile displacement only; continuous surviving deck owns collision.
				if rng:NextNumber() < 0.12 then
					p.CFrame *= CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0.035, 0)
				end
			end
		end
	end
	-- Moisture evidence under the failed roof. Debris is grounded, not on player routes.
	for _ = 1, 28 do
		local x, z = rng:NextNumber(15.8, 17.5), rng:NextNumber(3.6, 5.4)
		part(
			debris,
			"Wet plaster and tile fragments / upper room",
			frame * CFrame.new(x, 9.48, z) * CFrame.Angles(0, rng:NextNumber(-2, 2), 0),
			Vector3.new(rng:NextNumber(0.15, 0.5), 0.12, rng:NextNumber(0.2, 0.6)),
			if rng:NextNumber() < 0.5 then clay else Color3.fromRGB(133, 122, 101),
			Enum.Material.Slate
		)
	end
	for _ = 1, 24 do
		local x, z = rng:NextNumber(16.0, 17.65), rng:NextNumber(1.1, 3.4)
		part(
			debris,
			"Fragments beneath damaged upper floor",
			frame * CFrame.new(x, 0.78, z) * CFrame.Angles(0, rng:NextNumber(-3, 3), 0),
			Vector3.new(rng:NextNumber(0.18, 0.55), 0.14, rng:NextNumber(0.25, 0.85)),
			oak:Lerp(clay, rng:NextNumber()),
			Enum.Material.Wood
		)
	end
	-- More exterior rubble follows the main failed roof bay, away from the door.
	for _ = 1, 32 do
		local x, z = rng:NextNumber(8.0, 18.5), rng:NextNumber(10.8, 16.0)
		part(
			debris,
			"Broken clay fragments at front eave",
			frame * CFrame.new(x, 0.09, z) * CFrame.Angles(0, rng:NextNumber(-3, 3), 0),
			Vector3.new(rng:NextNumber(0.3, 0.9), 0.16, rng:NextNumber(0.35, 0.95)),
			clay:Lerp(soil, rng:NextNumber(0.0, 0.45)),
			Enum.Material.Slate
		)
	end
	for _ = 1, 9 do
		local x, z = rng:NextNumber(13.5, 18.8), rng:NextNumber(10.9, 13.5)
		part(
			debris,
			"Fallen split timber at eave",
			frame * CFrame.new(x, 0.15, z) * CFrame.Angles(0, rng:NextNumber(-3, 3), 0),
			Vector3.new(0.24, 0.3, rng:NextNumber(0.9, 2.0)),
			oak,
			Enum.Material.Wood
		)
	end
	-- Two rooted vines follow the front wall and step out around the jetty.
	for _, side in { -1, 1 } do
		local prev = frame:PointToWorldSpace(Vector3.new(side * 17.9, 0.18, 8.36))
		for j = 1, 21 do
			local y = j * 0.66
			local z = if y < 9.1 then 8.36 else 10.16
			local at = frame:PointToWorldSpace(Vector3.new(side * 17.9 + math.sin(j * 0.8) * 0.2, y, z))
			line(detail, "Rooted ivy stem", prev, at, 0.065, moss:Lerp(soil, 0.45), Enum.Material.Wood)
			for _, leafSide in { -1, 1 } do
				local leaf = part(
					detail,
					"Ivy leaf",
					CFrame.new(at + frame.RightVector * leafSide * 0.23)
						* frame.Rotation
						* CFrame.Angles(0, 0, leafSide * 0.45),
					Vector3.new(0.31, 0.43, 0.105),
					moss:Lerp(Color3.fromRGB(111, 117, 64), rng:NextNumber()),
					Enum.Material.Grass
				)
				leaf.Shape = Enum.PartType.Ball
			end
			prev = at
		end
	end
	house:SetAttribute("DamagedPlasterPanels", walls)
	house:SetAttribute("DamagedWindows", windows)
	house:SetAttribute("DamagedFloorZones", floorCuts)
	house:SetAttribute("BrokenStorageJars", brokenPots)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { house }
	params.RespectCanCollide = true
	local failures, samples = 0, 0
	local function checkFloor(x, y, z)
		local hit = workspace:Raycast(
			frame:PointToWorldSpace(Vector3.new(x, y + 0.16, z)),
			-frame.UpVector * 0.4,
			params
		)
		samples += 1
		if not hit then
			failures += 1
		end
	end
	for _, z in { -9.8, -6.5, -2.5, 2.5, 5.0 } do
		checkFloor(0, 0.7, z)
	end
	for i = 1, 14 do
		local z = 3.0 - (i - 0.5) * 11.7 / 14
		local y = 0.7 + i * 8.7 / 14
		checkFloor(-14.5, y, z)
	end
	for _, x in { -10, -8, -5, 0, 5, 8, 10, 12.5 } do
		checkFloor(x, 9.4, 4.6)
	end
	local gapHit = workspace:Raycast(
		frame:PointToWorldSpace(Vector3.new(16.9, 9.56, 2.0)),
		-frame.UpVector * 0.8,
		params
	)
	house:SetAttribute("UpperFloorOpeningBlocked", gapHit ~= nil)
	house:SetAttribute("RuinRouteProbeFailures", failures)
	house:SetAttribute("RuinRouteProbeCount", samples)
	print(string.format("[Origins19.0-B6.1] preserved route floor probes: %d/%d failures", failures, samples))
	print(
		string.format(
			"[Origins19.0-B6.1] %d exposed-lath panels, %d damaged windows, %d floor gaps, %d broken jars",
			walls,
			windows,
			floorCuts,
			brokenPots
		)
	)
end

function Kit.abandon(house, frame, seed)
	assert(house:GetAttribute("TimberRevision") == "19.0-B5.1", "B6 requires the accepted B5.1 residence")
	assert(not house:GetAttribute("RuinRevision"), "Already damaged")
	local roof = assert(house:FindFirstChild("B4 medieval gable roof / clay"), "B5.1 roof not found")
	local hearth =
		assert(house:FindFirstChild("Connected rear hall fireplace and chimney"), "Hearth not found")
	local slope = frame * CFrame.new(0, 29.7, -1.7) * CFrame.Angles(math.pi / 4, 0, 0)
	local removed, splitCount = 0, 0
	for _, p in roof:GetChildren() do
		if p:IsA("BasePart") then
			local v = slope:PointToObjectSpace(p.Position)
			-- Only the front slope has parallel local axes. The rear roof is never modified.
			if p.CFrame.LookVector:Dot(slope.LookVector) > 0.999 then
				local x0, x1 = v.X - p.Size.X / 2, v.X + p.Size.X / 2
				local d0, d1 = v.Z - p.Size.Z / 2, v.Z + p.Size.Z / 2
				local hits = false
				for _, b in cuts do
					if overlap(x0, x1, b[1], b[2]) and overlap(d0, d1, b[3], b[4]) then
						hits = true
					end
				end
				if hits then
					if p.Name == "Overlapping roof shingle" then
						p:Destroy()
						removed += 1
					elseif p.Name == "Continuous structural roof deck" or p.Name == "Exposed oak rafter" then
						split(p, slope)
						splitCount += 1
					end
				end
			end
		end
	end
	assert(removed > 0 and splitCount >= 2, "Expected roof failure zone not generated")
	local tiles = roof:GetAttribute("RoofTileCount")
	if type(tiles) == "number" then
		roof:SetAttribute("RoofTileCount", tiles - removed)
		house:SetAttribute("RoofTileCount", tiles - removed)
	end
	-- No invisible collision slab remains over the hole. Verify a line normal to each strip.
	local roofParams = RaycastParams.new()
	roofParams.FilterType = Enum.RaycastFilterType.Include
	roofParams.FilterDescendantsInstances = { roof }
	roofParams.RespectCanCollide = true
	local blocked = 0
	for _, b in cuts do
		local origin = slope:PointToWorldSpace(Vector3.new((b[1] + b[2]) / 2, 2, (b[3] + b[4]) / 2))
		if workspace:Raycast(origin, -slope.UpVector * 4, roofParams) then
			blocked += 1
		end
	end
	-- Shut down the abandoned hearth; leave the working entrance intact for exploration.
	for _, object in hearth:GetDescendants() do
		if
			object:IsA("Fire")
			or object:IsA("Smoke")
			or object:IsA("PointLight")
			or object:IsA("ProximityPrompt")
		then
			object.Enabled = false
		end
	end
	hearth:SetAttribute("Lit", false)
	hearth:SetAttribute("Abandoned", true)
	local rng = Random.new(seed)
	for _, p in house:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local v = frame:PointToObjectSpace(p.Position)
			if p.Name == "Lime plaster infill" or p.Name == "Gable plaster infill" then
				local fade = if v.X > 6 then 0.36 else 0.17
				p.Color = p.Color:Lerp(soil, fade + rng:NextNumber(0, 0.12))
			elseif p.Material == Enum.Material.Wood or p.Material == Enum.Material.WoodPlanks then
				p.Color = p.Color:Lerp(soil, rng:NextNumber(0.11, 0.31))
			elseif p.Name == "Wool coverlet" or p.Name == "Linen mattress" or p.Name == "Linen pillow" then
				p.Color = p.Color:Lerp(soil, if v.X > 0 then 0.55 else 0.28)
			end
		end
	end
	-- Household contents remain legible; a few dishes are missing from the dining room.
	for _, p in house:GetDescendants() do
		if p.Name == "Earthenware dish" and p:IsA("BasePart") then
			local v = frame:PointToObjectSpace(p.Position)
			if v.X > 10 and v.Z > 0 then
				p:Destroy()
			end
		end
	end
	local debris = Instance.new("Model")
	debris.Name, debris.Parent = "Roof fall and weathering / localized evidence", house
	-- Debris follows the damaged right bay, not stairs, gallery or central passage.
	-- Small fragments are cosmetic; they do not produce invisible trip hazards.
	for _ = 1, 12 do
		local x, z = rng:NextNumber(11.0, 14.3), rng:NextNumber(1.6, 2.9)
		local width, depth = rng:NextNumber(0.3, 0.65), rng:NextNumber(0.4, 0.85)
		part(
			debris,
			"Fallen clay tile / upper right chamber",
			frame * CFrame.new(x, 9.49, z) * CFrame.Angles(0, rng:NextNumber(-math.pi, math.pi), 0),
			Vector3.new(width, 0.18, depth),
			clay:Lerp(soil, rng:NextNumber(0, 0.4)),
			Enum.Material.Slate
		)
	end
	for i = 1, 3 do
		local x, z = 12.2 + i * 0.55, 1.55 + i * 0.27
		part(
			debris,
			"Broken rafter fragment / upper right chamber",
			frame * CFrame.new(x, 9.58, z) * CFrame.Angles(0, 0.17 * i, 0),
			Vector3.new(0.35, 0.36, 1.5),
			oak,
			Enum.Material.Wood
		)
	end
	-- Tiles slid downslope and landed in the meadow below the damaged eave.
	for _ = 1, 18 do
		local x, z = rng:NextNumber(8.5, 17.2), rng:NextNumber(11.5, 14.5)
		part(
			debris,
			"Fallen roof tile / below front eave",
			frame * CFrame.new(x, 0.09, z) * CFrame.Angles(0, rng:NextNumber(-math.pi, math.pi), 0),
			Vector3.new(rng:NextNumber(0.35, 0.9), 0.18, rng:NextNumber(0.4, 1.05)),
			clay:Lerp(soil, rng:NextNumber(0, 0.4)),
			Enum.Material.Slate
		)
	end
	-- Low moss along damp rear foundation, rooted on the preview meadow. Avoid the entrance.
	for _ = 1, 24 do
		local x = rng:NextNumber(-17, 17)
		if math.abs(x) > 4 then
			local p = part(
				debris,
				"Damp foundation moss",
				frame * CFrame.new(x, 0.10, -13.95 - rng:NextNumber(0, 0.23)),
				Vector3.new(rng:NextNumber(0.45, 1.2), 0.2, rng:NextNumber(0.25, 0.55)),
				moss:Lerp(soil, rng:NextNumber(0, 0.3)),
				Enum.Material.Grass
			)
			p.Shape = Enum.PartType.Ball
		end
	end
	advanced(house, frame, hearth, roof, debris, rng)
	house.Name = "Severely abandoned Wealden residence / roof and wall failure"
	house:SetAttribute("RuinRevision", "19.0-B6.1")
	house:SetAttribute("RemovedShingles", removed)
	house:SetAttribute("RoofOpeningProbeFailures", blocked)
	print(
		string.format(
			"[Origins19.0-B6.1] %d missing shingles, %d split roof members, %d/%d blocked roof opening probes",
			removed,
			splitCount,
			blocked,
			#cuts
		)
	)
	return house
end
return Kit
