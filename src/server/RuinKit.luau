-- B6: damage an existing B5.1 residence, not an unrelated ruin shell.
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
local cuts = { { 8, 10.5, 5, 9.4 }, { 10.5, 13.4, 4.2, 10.8 }, { 13.4, 15.5, 5.4, 9.5 } }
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
	house.Name = "Abandoned Wealden residence / failed right roof bay"
	house:SetAttribute("RuinRevision", "19.0-B6")
	house:SetAttribute("RemovedShingles", removed)
	house:SetAttribute("RoofOpeningProbeFailures", blocked)
	print(
		string.format(
			"[Origins19.0-B6] %d missing shingles, %d split roof members, %d/3 blocked roof opening probes",
			removed,
			splitCount,
			blocked
		)
	)
	return house
end
return Kit
