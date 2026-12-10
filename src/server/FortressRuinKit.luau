-- C8: deterministic, non-destructive-to-source deterioration of a newly built C7 scene.
-- All new fragments and vegetation are anchored, noncolliding and excluded from route raycasts.
local Kit = {}
local stone = Color3.fromRGB(113, 108, 96)
local slate = Color3.fromRGB(67, 71, 68)
local oak = Color3.fromRGB(73, 53, 37)
local moss = Color3.fromRGB(69, 92, 45)
local clay = Color3.fromRGB(128, 75, 49)
local function decorative(parent, name, cf, size, tint, material)
	local obj = Instance.new("Part")
	obj.Name, obj.CFrame, obj.Size = name, cf, size
	obj.Anchored, obj.CanCollide, obj.CanTouch, obj.CanQuery = true, false, false, false
	obj.Color, obj.Material = tint, material
	obj.TopSurface, obj.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	obj.Parent = parent
	return obj
end
local function snapshot(parent)
	local list = {}
	for _, obj in parent:GetDescendants() do
		if obj:IsA("BasePart") then
			table.insert(list, obj)
		end
	end
	return list
end
local function inArea(pos, area)
	return pos.X >= area[1] and pos.X <= area[2] and pos.Z >= area[3] and pos.Z <= area[4]
end
local function hash(pos)
	return math.abs(math.floor(pos.X * 11 + pos.Y * 17 + pos.Z * 23))
end
local function weather(obj, amount)
	if
		obj.Transparency < 0.95
		and obj.Material ~= Enum.Material.Neon
		and obj.Material ~= Enum.Material.Glass
	then
		obj.Color = obj.Color:Lerp(Color3.fromRGB(74, 75, 61), amount)
	end
end
-- Split a rectangular roof piece around a rectangular world-XZ opening.
-- The C5/C6 pitched decks and courses have local X/Z aligned to world X/Z
-- (sometimes swapped or reversed); Y is their thickness, not the sloped run.
local function cutRoof(obj, area)
	local cf, size = obj.CFrame, obj.Size
	local right, back = cf.RightVector, cf.ZVector
	local function range(axis)
		local low, high, center, factor
		if math.abs(axis.X) > math.abs(axis.Z) then
			low, high, center, factor = area[1], area[2], cf.Position.X, axis.X
		else
			low, high, center, factor = area[3], area[4], cf.Position.Z, axis.Z
		end
		if math.abs(factor) < 0.1 then
			return nil, nil
		end
		local a, b = (low - center) / factor, (high - center) / factor
		return math.min(a, b), math.max(a, b)
	end
	local x0, x1 = range(right)
	local z0, z1 = range(back)
	if not x0 or not x1 or not z0 or not z1 then
		return false
	end
	local hx, hz = size.X / 2, size.Z / 2
	x0, x1 = math.max(-hx, x0), math.min(hx, x1)
	z0, z1 = math.max(-hz, z0), math.min(hz, z1)
	if x1 - x0 < 0.015 or z1 - z0 < 0.015 then
		return false
	end
	local function fragment(a, b, c, d)
		if b - a < 0.06 or d - c < 0.06 then
			return
		end
		local copy = obj:Clone()
		copy.Name = obj.Name .. " - surviving edge"
		copy.Size = Vector3.new(b - a, size.Y, d - c)
		copy.CFrame = cf * CFrame.new((a + b) / 2, 0, (c + d) / 2)
		copy.Parent = obj.Parent
	end
	fragment(-hx, x0, -hz, hz)
	fragment(x1, hx, -hz, hz)
	fragment(x0, x1, -hz, z0)
	fragment(x0, x1, z1, hz)
	obj:Destroy()
	return true
end
local function roofName(name)
	return name:find("Slate roof deck", 1, true) ~= nil
		or name:find("Continuous slate roof deck", 1, true) ~= nil
		or name:find("Overlapping slate course", 1, true) ~= nil
		or name:find("Overlapping slate tile", 1, true) ~= nil
		or name:find("Oak roof rafter", 1, true) ~= nil
		or name:find("Roof rafter", 1, true) ~= nil
end
local function collapse(parent, areas)
	local count = 0
	for _, area in areas do
		for _, obj in snapshot(parent) do
			if roofName(obj.Name) and cutRoof(obj, area) then
				count += 1
			end
		end
	end
	return count
end
local function scatter(parent, rng, x, y, z, count, tint, material, name, radius)
	for _ = 1, count do
		local dx, dz = rng:NextNumber(-radius, radius), rng:NextNumber(-radius, radius)
		local w, d = rng:NextNumber(0.32, 1.15), rng:NextNumber(0.35, 1.25)
		local cast = RaycastParams.new()
		cast.RespectCanCollide = true
		local hit = workspace:Raycast(Vector3.new(x + dx, y + 0.45, z + dz), Vector3.new(0, -0.7, 0), cast)
		if hit and math.abs(hit.Position.Y - y) < 0.16 then
			local chip = decorative(
				parent,
				name,
				CFrame.new(x + dx, hit.Position.Y + 0.07, z + dz)
					* CFrame.Angles(0, rng:NextNumber(-math.pi, math.pi), 0),
				Vector3.new(w, 0.14, d),
				tint,
				material
			)
			if material == Enum.Material.Glass then
				chip.Transparency = 0.35
			end
		end
	end
end
local function splinter(parent, a, b, width, tint, material, name)
	if (b - a).Magnitude < 0.05 then
		return
	end
	decorative(
		parent,
		name,
		CFrame.lookAt((a + b) / 2, b),
		Vector3.new(width, width, (b - a).Magnitude),
		tint,
		material
	)
end
local function mossPatch(parent, rng, center, normal, count)
	local tangent = Vector3.new(normal.Z, 0, -normal.X)
	for _ = 1, count do
		local p = center + tangent * rng:NextNumber(-1.4, 1.4) + Vector3.yAxis * rng:NextNumber(-0.35, 0.35)
		local cf = CFrame.lookAt(p, p + normal)
		decorative(
			parent,
			"Damp moss patch",
			cf,
			Vector3.new(rng:NextNumber(0.2, 0.7), rng:NextNumber(0.16, 0.45), 0.055),
			moss:Lerp(stone, rng:NextNumber(0, 0.35)),
			Enum.Material.Grass
		)
	end
end
local function ivy(parent, rng, start, normal, height)
	local tangent = Vector3.new(normal.Z, 0, -normal.X)
	local last = start
	for i = 1, math.floor(height / 0.55) do
		local p = start + Vector3.yAxis * (i * 0.55) + tangent * (math.sin(i * 0.85) * 0.35)
		splinter(parent, last, p, 0.08, oak, Enum.Material.Wood, "Ivy stem")
		for _, side in { -1, 1 } do
			local leaf = p + tangent * side * 0.23 + normal * 0.09
			decorative(
				parent,
				"Ivy leaf",
				CFrame.lookAt(leaf, leaf + normal) * CFrame.Angles(0, 0, side * rng:NextNumber(0.25, 0.9)),
				Vector3.new(0.31, 0.44, 0.065),
				moss:Lerp(Color3.fromRGB(104, 123, 57), rng:NextNumber(0, 0.6)),
				Enum.Material.Grass
			)
		end
		last = p
	end
end
local function stoneWear(parent, rng, areas, strength)
	local count = 0
	for _, obj in snapshot(parent) do
		if obj.Material == Enum.Material.Limestone or obj.Material == Enum.Material.Cobblestone then
			weather(obj, strength * 0.4)
			if
				obj:GetAttribute("MasonryKind")
				or obj.Name == "Dressed ashlar facing"
				or obj.Name == "Parapet ashlar facing"
			then
				for _, area in areas do
					if inArea(obj.Position, area) and hash(obj.Position) % 9 == 0 and not obj.CanCollide then
						-- Only facing blocks, never structural cores. Recessed patches expose the mortar behind.
						obj.Size = Vector3.new(obj.Size.X * 0.68, obj.Size.Y * 0.78, obj.Size.Z * 0.68)
						obj.Color = obj.Color:Lerp(stone, 0.65)
						if rng:NextInteger(1, 3) == 1 then
							obj.Transparency = 1
							obj.CastShadow = false
						end
						count += 1
						break
					end
				end
			end
		end
	end
	return count
end
local function brokenMerlons(parent)
	local count = 0
	for _, obj in snapshot(parent) do
		local p = obj.Position
		if
			(obj.Name == "Defensive merlon" or obj.Name == "Merlon cap")
			and (
				(p.Z < -90 and p.X > -80 and p.X < -53)
				or (p.X > 104 and p.Z > 43 and p.Z < 66)
				or (p.Y > 27 and p.X < -105 and p.Z < -95)
			)
		then
			obj:Destroy()
			count += 1
		end
	end
	return count
end
local function brokenWindows(parent, decor, rng)
	local count = 0
	for _, obj in snapshot(parent) do
		local p = obj.Position
		if
			(obj.Name == "Fitted glass pane" and p.X > 5 and p.Z < -59 and hash(p) % 13 < 5)
			or (obj.Name == "Leaded window glass" and (p.X < -45 or p.Z < -17) and hash(p) % 3 == 0)
		then
			-- Retain the original safety collision even when the visible glazing is shattered.
			obj.Transparency, obj.CastShadow, obj.Reflectance = 1, false, 0
			count += 1
			if count % 6 == 1 then
				local shard = decorative(
					decor,
					"Broken leaded glass fragment",
					obj.CFrame * CFrame.new(0, -obj.Size.Y * 0.33, 0),
					Vector3.new(math.max(0.05, obj.Size.X * 0.8), obj.Size.Y * 0.28, 0.07),
					Color3.fromRGB(140, 170, 162),
					Enum.Material.Glass
				)
				shard.Transparency = 0.35
				shard.Reflectance = 0.06
			end
		elseif obj.Name == "Diamond lead came" and p.X > 5 and p.Z < -59 and hash(p) % 5 == 0 then
			obj:Destroy()
		end
	end
	-- Glass fragments in a room-side pile, not a blocking window or door.
	scatter(
		decor,
		rng,
		10,
		6.02,
		-81,
		12,
		Color3.fromRGB(142, 159, 147),
		Enum.Material.Glass,
		"Fallen glass",
		1.2
	)
	return count
end
local function furnishings(parent, decor, rng)
	local count = 0
	for _, obj in snapshot(parent) do
		local name, p = obj.Name, obj.Position
		if name == "Royal standard" then
			-- Leave a short torn remnant on the original crossbar, not a floating banner.
			local old = obj.Size.Y
			obj.Size = Vector3.new(obj.Size.X * 0.76, old * 0.46, obj.Size.Z)
			obj.CFrame *= CFrame.new(0, old * 0.27, 0)
			weather(obj, 0.45)
			count += 1
		elseif name == "Standard emblem" or name == "Throne crest" then
			if name == "Standard emblem" then
				obj:Destroy()
			else
				weather(obj, 0.45)
			end
		elseif
			name == "Wool blanket"
			or name == "Wool coverlet"
			or name == "Canopy"
			or name == "Linen pillow"
			or name == "Pillow"
		then
			if hash(p) % 3 ~= 0 then
				obj.Size = Vector3.new(obj.Size.X * 0.72, obj.Size.Y, obj.Size.Z * 0.63)
				weather(obj, 0.5)
				count += 1
			end
		elseif
			name == "Bench seat"
			or name == "Guard bench seat"
			or name == "Guard bench top"
			or name == "Oak bench seat"
		then
			if hash(p) % 3 == 0 then
				-- Leave legs; the broken end is absent rather than a texture-only crack.
				local alongX = obj.Size.X >= obj.Size.Z
				local delta = if alongX
					then Vector3.new(obj.Size.X * 0.17, 0, 0)
					else Vector3.new(0, 0, obj.Size.Z * 0.17)
				obj.Size = if alongX
					then Vector3.new(obj.Size.X * 0.66, obj.Size.Y, obj.Size.Z)
					else Vector3.new(obj.Size.X, obj.Size.Y, obj.Size.Z * 0.66)
				obj.CFrame *= CFrame.new(-delta)
				weather(obj, 0.45)
				count += 1
			end
		elseif
			name == "Stored practice spear shaft"
			or name == "Spear shaft"
			or name == "Iron spear head"
			or name == "Bound ledger"
			or name == "Earthenware jar"
			or name == "Jar neck"
			or name == "Preparation bowl"
		then
			if hash(p) % 3 ~= 0 then
				obj:Destroy()
				count += 1
			end
		elseif
			name == "Provision crate"
			or name == "Barrel body"
			or name == "Oak water barrel"
			or name == "Carved throne back"
			or name == "Throne seat"
			or name == "Guard desk"
			or name == "Oak plank top"
			or name == "Equipment chest"
			or name == "Oak chest"
		then
			weather(obj, 0.5)
			if name == "Provision crate" or name == "Oak plank top" or name == "Carved throne back" then
				local face = obj.CFrame * CFrame.new(0, obj.Size.Y * 0.48, obj.Size.Z * 0.5 + 0.025)
				decorative(
					decor,
					"Split weathered timber",
					face * CFrame.Angles(0, 0, 0.28),
					Vector3.new(obj.Size.X * 0.52, 0.065, 0.045),
					Color3.fromRGB(41, 33, 27),
					Enum.Material.Wood
				)
			end
			count += 1
		end
	end
	scatter(decor, rng, 78, 0.02, 38, 14, clay, Enum.Material.Slate, "Broken kitchen pottery", 1.3)
	scatter(decor, rng, 73, 0.02, -23, 10, oak, Enum.Material.Wood, "Broken crate staves", 1.6)
	scatter(decor, rng, 18, -13.98, -49, 8, stone, Enum.Material.Limestone, "Fallen cellar chips", 0.8)
	return count
end
local function ancestral(parent, x, y, z, scale)
	local anchor = decorative(
		parent,
		"Ancestral stone",
		CFrame.new(x, y + 0.28 + scale * 0.65, z) * CFrame.Angles(0, 0.35, 0),
		Vector3.new(scale * 0.65, scale * 1.3, scale * 0.55),
		Color3.fromRGB(74, 142, 157),
		Enum.Material.Neon
	)
	local base = decorative(
		parent,
		"Ancestral stone socket",
		CFrame.new(x, y + 0.14, z),
		Vector3.new(scale * 1.05, 0.28, scale * 0.92),
		stone,
		Enum.Material.Slate
	)
	base.CastShadow = true
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(106, 207, 220), 17, 1.6
	light.Parent = anchor
	return anchor
end
function Kit.apply(root, defenses, towers, gatehouse, citadel, service, underground)
	local decor = Instance.new("Folder")
	decor.Name = "C8 Weathering and ancestral remnants"
	decor.Parent = root
	local rng = Random.new(190800)
	local barracksAreas = { { -77, -69, 36, 42 }, { -74, -69, 34, 36 } }
	local storesAreas = { { 70, 78, -26, -19 }, { 73, 78, -19, -17 } }
	local hallAreas = { { 7, 14, -81, -75 }, { 10, 14, -75, -73 } }
	local cuts = collapse(service.Barracks, barracksAreas)
		+ collapse(service.Stores, storesAreas)
		+ collapse(citadel, hallAreas)
	local missing = brokenMerlons(defenses) + brokenMerlons(towers)
	local chips = stoneWear(defenses, rng, { { -85, -50, -103, -90 }, { 105, 116, 35, 72 } }, 0.4)
	chips += stoneWear(towers, rng, { { -126, -90, -115, -80 }, { 95, 126, 85, 116 } }, 0.42)
	chips += stoneWear(gatehouse, rng, { { -43, -17, 63, 105 }, { 18, 43, 63, 105 } }, 0.24)
	chips += stoneWear(citadel, rng, { { 5, 38, -91, -60 } }, 0.34)
	chips += stoneWear(service.Barracks, rng, { { -84, -44, 36, 45 } }, 0.45)
	chips += stoneWear(service.Stores, rng, { { 44, 84, -29, -17 } }, 0.45)
	chips += stoneWear(service.Armory, rng, { { -84, -44, -28, 5 } }, 0.18)
	chips += stoneWear(service.Kitchens, rng, { { 44, 86, 13, 44 } }, 0.24)
	chips += stoneWear(underground, rng, { { -43, 43, -75, 36 } }, 0.42)
	local panes = brokenWindows(root, decor, rng)
	local damaged = furnishings(root, decor, rng)
	-- Debris lies under the corresponding roof opening or at a wall's foot.
	scatter(decor, rng, -73, 0.02, 39, 24, slate, Enum.Material.Slate, "Fallen barracks slate", 2.1)
	scatter(decor, rng, 74, 0.02, -23, 24, slate, Enum.Material.Slate, "Fallen storehouse slate", 2)
	scatter(decor, rng, 11, 6.02, -79, 22, slate, Enum.Material.Slate, "Fallen hall slate", 1.6)
	splinter(
		decor,
		Vector3.new(-75, 0.18, 38),
		Vector3.new(-70, 0.18, 40),
		0.34,
		oak,
		Enum.Material.Wood,
		"Fallen barracks rafter"
	)
	splinter(
		decor,
		Vector3.new(71, 0.18, -24),
		Vector3.new(77, 0.18, -22),
		0.35,
		oak,
		Enum.Material.Wood,
		"Fallen storehouse rafter"
	)
	splinter(
		decor,
		Vector3.new(9, 6.18, -80),
		Vector3.new(13, 6.18, -76),
		0.37,
		oak,
		Enum.Material.Wood,
		"Fallen hall rafter"
	)
	scatter(decor, rng, -67, 0.02, -104, 19, stone, Enum.Material.Limestone, "Fallen battlement masonry", 2.7)
	scatter(decor, rng, 114, 0.02, 54, 18, stone, Enum.Material.Limestone, "Fallen battlement masonry", 2.4)
	-- Moisture and sunlight determine growth. No vines in the sealed underground network.
	for _, x in { -75, -59, 51 } do
		ivy(decor, rng, Vector3.new(x, 0.35, -100.5), Vector3.new(0, 0, -1), 7.5)
		mossPatch(decor, rng, Vector3.new(x, 0.55, -100.5), Vector3.new(0, 0, -1), 13)
	end
	for _, z in { 40, 63 } do
		ivy(decor, rng, Vector3.new(112.6, 0.4, z), Vector3.xAxis, 8)
	end
	ivy(decor, rng, Vector3.new(-78, 0.35, 44.0), Vector3.zAxis, 6.4)
	ivy(decor, rng, Vector3.new(77, 0.35, -28.0), -Vector3.zAxis, 5.8)
	for _, z in { -74, -56, -18 } do
		mossPatch(decor, rng, Vector3.new(3.5, -12.8, z), -Vector3.xAxis, 12)
	end
	-- Soot on the inside of both chimney mouths, with a functional fire still available.
	for _, entry in { { -21, 18.4, -86.39, Vector3.zAxis }, { 84.5, 4.1, 19, -Vector3.xAxis } } do
		local pos, normal = Vector3.new(entry[1], entry[2], entry[3]), entry[4]
		decorative(
			decor,
			"Old hearth soot",
			CFrame.lookAt(pos, pos + normal),
			Vector3.new(2.3, 1.35, 0.035),
			Color3.fromRGB(49, 43, 36),
			Enum.Material.Slate
		)
	end
	-- Small light sources outside the main route, not new interactable portal mechanics.
	ancestral(decor, -10, 2.4, 19, 1.1)
	ancestral(decor, 10, 2.4, 19, 1.1)
	ancestral(decor, -36, 0, -32, 0.9)
	ancestral(decor, 36, 0, -32, 0.9)
	ancestral(decor, -3, -14, -72, 0.8)
	ancestral(decor, 3, -14, -109, 0.8)
	local stats = {
		roofPieces = cuts,
		missingMerlons = missing,
		chippedFacing = chips,
		brokenPanes = panes,
		damagedFurnishings = damaged,
		stones = 6,
		decor = decor,
	}
	for key, value in stats do
		if type(value) == "number" then
			decor:SetAttribute(key, value)
		end
	end
	return stats
end
return Kit
