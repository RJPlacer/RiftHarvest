-- C5: functional royal citadel. +Z is south; terrace surface is Y=6.
local Kit = {}
local stone = Color3.fromRGB(144, 137, 125)
local trim = Color3.fromRGB(181, 169, 147)
local oak = Color3.fromRGB(92, 61, 40)
local iron = Color3.fromRGB(65, 60, 52)
local burgundy = Color3.fromRGB(111, 39, 43)
local gold = Color3.fromRGB(188, 153, 78)
local tile = Color3.fromRGB(77, 83, 86)
local function model(parent, name, purpose)
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Purpose", purpose)
	m.Parent = parent
	return m
end
local function piece(parent, name, cf, size, shade, material, solid)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, cf
	p.Color, p.Material = shade, material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, solid, solid, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function box(parent, name, x, y, z, w, h, d, shade, mat, solid)
	return piece(parent, name, CFrame.new(x, y, z), Vector3.new(w, h, d), shade, mat, solid)
end
local function beam(parent, name, a, b, w, d, shade, mat, solid)
	return piece(
		parent,
		name,
		CFrame.lookAt((a + b) / 2, b),
		Vector3.new(w, d, (b - a).Magnitude),
		shade,
		mat,
		solid
	)
end
local function rail(parent, x, z0, z1, y)
	for _, z in { z0, z1 } do
		box(parent, "Oak newel", x, y + 1.55, z, 0.32, 3.1, 0.32, oak, Enum.Material.Wood, true)
	end
	for _, h in { 0.45, 2.85 } do
		beam(
			parent,
			"Guard rail",
			Vector3.new(x, y + h, z0),
			Vector3.new(x, y + h, z1),
			0.22,
			0.27,
			oak,
			Enum.Material.Wood,
			true
		)
	end
	local n = math.ceil(math.abs(z1 - z0) / 1.1)
	for i = 1, n - 1 do
		local z = z0 + (z1 - z0) * i / n
		box(parent, "Baluster", x, y + 1.55, z, 0.16, 2.55, 0.16, oak, Enum.Material.Wood, true)
	end
end
local function bench(parent, x, y, z, w, d)
	box(parent, "Oak bench seat", x, y + 1.55, z, w, 0.30, d, oak, Enum.Material.WoodPlanks, true)
	for _, s in { -1, 1 } do
		box(
			parent,
			"Bench trestle",
			x + s * (w / 2 - 0.45),
			y + 0.72,
			z,
			0.45,
			1.44,
			d * 0.8,
			oak,
			Enum.Material.Wood,
			true
		)
	end
end
local function tableTop(parent, x, y, z, w, d)
	box(parent, "Oak tabletop", x, y + 2.65, z, w, 0.35, d, oak, Enum.Material.WoodPlanks, true)
	for _, s in { -1, 1 } do
		box(
			parent,
			"Table trestle",
			x,
			y + 1.22,
			z + s * (d / 2 - 0.45),
			w * 0.8,
			2.44,
			0.4,
			oak,
			Enum.Material.Wood,
			true
		)
	end
end
local function chest(parent, x, y, z)
	box(parent, "Storage chest", x, y + 0.8, z, 2.8, 1.6, 1.5, oak, Enum.Material.WoodPlanks, true)
	box(parent, "Chest lid", x, y + 1.67, z, 2.95, 0.18, 1.6, oak, Enum.Material.Wood, true)
	for _, s in { -1, 1 } do
		box(
			parent,
			"Iron binding",
			x + s * 0.95,
			y + 1.78,
			z,
			0.12,
			0.08,
			1.62,
			iron,
			Enum.Material.Metal,
			false
		)
	end
end
local function lantern(parent, x, y, z)
	local p = box(parent, "Lantern", x, y, z, 0.5, 0.8, 0.5, gold, Enum.Material.Glass, false)
	p.Transparency = 0.18
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 201, 135)
	light.Range, light.Brightness, light.Shadows = 19, 1.15, true
	light.Parent = p
	box(parent, "Lantern bracket", x, y + 0.55, z, 0.85, 0.18, 0.75, iron, Enum.Material.Metal, false)
end
function Kit.build(parent, masonry, opening)
	local citadel = model(parent, "C5 Royal Citadel", "Royal audiences, private residence and administration")
	local hall = model(citadel, "Great Hall", "Public ceremonial reception")
	local royal = model(citadel, "Royal Wing", "Private antechamber and sleeping chamber")
	local council = model(citadel, "Council Wing", "Council meetings and records archive")
	local shell = model(citadel, "Gothic enclosure", "Load-bearing masonry and weather protection")
	local floorY, upperY = 6, 16
	-- Interior first. Existing terrace is the ground floor; all finishes are noncolliding.
	box(hall, "Ceremonial carpet", 0, 6.025, -71, 8, 0.05, 20, burgundy, Enum.Material.Fabric, false)
	for _, s in { -1, 1 } do
		box(hall, "Carpet border", s * 3.85, 6.055, -71, 0.12, 0.02, 20, gold, Enum.Material.Fabric, false)
		for _, z in { -69.5, -76.5 } do
			bench(hall, s * 7.5, floorY, z, 4.4, 1.55)
		end
	end
	for i = 1, 3 do
		local h = i * 0.4
		box(
			hall,
			"Royal dais step",
			0,
			floorY + h / 2,
			-80.8 - i * 1.3,
			13,
			h,
			1.3,
			trim,
			Enum.Material.Limestone,
			true
		)
	end
	box(hall, "Royal dais platform", 0, 6.6, -85.6, 13, 1.2, 3.1, trim, Enum.Material.Limestone, true)
	box(hall, "Throne pedestal", 0, 7.4, -85.5, 3.6, 0.4, 2.4, oak, Enum.Material.Wood, true)
	box(hall, "Throne seat", 0, 9, -85.5, 2.6, 0.4, 1.9, burgundy, Enum.Material.Fabric, true)
	box(hall, "Throne base", 0, 8.2, -85.5, 2.6, 1.2, 1.9, oak, Enum.Material.Wood, true)
	box(hall, "Carved throne back", 0, 10.65, -86.25, 2.8, 3.6, 0.38, oak, Enum.Material.Wood, true)
	box(hall, "Throne crest", 0, 12.55, -86.25, 3.15, 0.35, 0.48, gold, Enum.Material.Metal, false)
	for _, s in { -1, 1 } do
		box(hall, "Throne arm", s * 1.2, 9.55, -85.5, 0.32, 0.85, 1.9, oak, Enum.Material.Wood, true)
		box(hall, "Royal standard", s * 8, 20, -86.15, 3.4, 7, 0.10, burgundy, Enum.Material.Fabric, false)
		box(hall, "Standard crossbar", s * 8, 23.7, -86.15, 4, 0.18, 0.18, gold, Enum.Material.Metal, false)
		box(hall, "Standard emblem", s * 8, 20.6, -86.06, 0.65, 2, 0.08, gold, Enum.Material.Metal, false)
		for _, z in { -64, -78 } do
			lantern(hall, s * 15.9, 12, z)
		end
	end
	-- Separate circulation for private occupants and public administration.
	-- Stairs occupy outer 5.6 studs; clear side aisle and five-stud rear landing.
	for _, s in { -1, 1 } do
		local wing = if s == -1 then royal else council
		local x = s * 33.5
		local function deck(name, cx, cz, w, d)
			box(wing, name, s * cx, upperY - 0.28, cz, w, 0.56, d, oak, Enum.Material.WoodPlanks, true)
		end
		deck("Upper chamber deck", 24.25, -74, 12.3, 25.2)
		deck("Upper front deck", 33.75, -64.05, 6.7, 4.9)
		deck("Upper rear landing", 33.75, -84.55, 6.7, 5.7)
		for _, z in { -65.5, -72, -78.5, -85 } do
			box(wing, "Floor joist", s * 24.25, 15.3, z, 12.3, 0.55, 0.42, oak, Enum.Material.Wood, true)
		end
		box(
			wing,
			"Stairwell bearing girder",
			s * 30.2,
			15.1,
			-74,
			0.65,
			0.75,
			25.2,
			oak,
			Enum.Material.Wood,
			true
		)
		for _, z in { -62.2, -74.5, -85.9 } do
			box(wing, "Girder support post", s * 30.2, 10.5, z, 0.55, 9, 0.55, oak, Enum.Material.Wood, true)
		end
		for step = 1, 20 do
			local top = floorY + step * 0.5
			local z = -66.5 - (step - 0.5) * 0.8
			box(
				wing,
				"Stone stair tread",
				x,
				(top + floorY) / 2,
				z,
				5.6,
				top - floorY,
				0.8,
				stone,
				Enum.Material.Limestone,
				true
			)
		end
		local inner = s * 30.55
		beam(
			wing,
			"Sloping oak handrail",
			Vector3.new(inner, 9, -66.5),
			Vector3.new(inner, 19, -82.5),
			0.26,
			0.26,
			oak,
			Enum.Material.Wood,
			true
		)
		for _, step in { 0, 5, 10, 15, 20 } do
			box(
				wing,
				"Stair rail post",
				inner,
				6 + step * 0.5 + 1.5,
				-66.5 - step * 0.8,
				0.24,
				3,
				0.24,
				oak,
				Enum.Material.Wood,
				true
			)
		end
		rail(wing, inner, -66.5, -82.5, upperY)
		beam(
			wing,
			"Front stairwell guard",
			Vector3.new(s * 30.55, 18.9, -66.5),
			Vector3.new(s * 36.95, 18.9, -66.5),
			0.26,
			0.26,
			oak,
			Enum.Material.Wood,
			true
		)
		-- A solid low rail prevents walking into the aperture from the front deck.
		box(
			wing,
			"Front stairwell balustrade",
			s * 33.75,
			17.45,
			-66.5,
			6.4,
			2.9,
			0.18,
			oak,
			Enum.Material.Wood,
			true
		)
		for _, z in { -64, -85 } do
			lantern(wing, s * 19, 12, z)
			lantern(wing, s * 19, 21.5, z)
		end
	end
	-- Private ground antechamber and upper bedroom.
	bench(royal, -22.5, 6, -76, 4, 1.8)
	chest(royal, -22.5, 6, -83.5)
	box(royal, "Canopied bed frame", -21.5, 17, -76, 4, 2, 6, oak, Enum.Material.Wood, true)
	box(royal, "Mattress", -21.5, 18.15, -76, 3.75, 0.35, 5.8, trim, Enum.Material.Fabric, true)
	box(royal, "Wool coverlet", -21.5, 18.38, -75, 3.8, 0.15, 3.6, burgundy, Enum.Material.Fabric, false)
	box(royal, "Pillow", -21.5, 18.45, -78, 2.8, 0.25, 0.85, trim, Enum.Material.Fabric, false)
	for _, dx in { -1.85, 1.85 } do
		for _, dz in { -2.8, 2.8 } do
			box(
				royal,
				"Canopy post",
				-21.5 + dx,
				19.8,
				-76 + dz,
				0.25,
				7.6,
				0.25,
				oak,
				Enum.Material.Wood,
				true
			)
		end
	end
	box(royal, "Canopy", -21.5, 23.65, -76, 4.3, 0.18, 6.2, burgundy, Enum.Material.Fabric, false)
	chest(royal, -21.5, 16, -68.5)
	tableTop(royal, -21.5, 16, -65.3, 3.4, 1.8)
	-- Council table is offset from the entry/stair aisle; archive is upstairs.
	tableTop(council, 22.3, 6, -76, 3.6, 8)
	for _, z in { -78.7, -75.9, -73.1 } do
		bench(council, 25.2, 6, z, 1.35, 1.6)
		box(council, "Council seat back", 25.8, 7.9, z, 0.22, 2.1, 1.6, oak, Enum.Material.Wood, true)
	end
	box(council, "Council map", 22.3, 8.86, -76, 2.2, 0.04, 3.3, trim, Enum.Material.Fabric, false)
	for _, z in { -81, -75, -69 } do
		box(council, "Archive backing", 19, 19, z, 0.35, 6, 3.2, oak, Enum.Material.Wood, true)
		for _, y in { 16.35, 18.1, 19.85, 21.6 } do
			box(council, "Archive shelf", 19.6, y, z, 1.5, 0.2, 3.2, oak, Enum.Material.Wood, true)
			for j = 1, 5 do
				box(
					council,
					"Bound ledger",
					19.65,
					y + 0.48,
					z - 1.3 + j * 0.43,
					0.8,
					0.76,
					0.32,
					if j % 2 == 0 then burgundy else oak,
					Enum.Material.SmoothPlastic,
					false
				)
			end
		end
	end
	tableTop(council, 22.8, 16, -65, 3.2, 1.8)
	-- Shell follows the room openings. Stone strips close the area ABOVE each pointed profile.
	local seed = 195000
	local function band(frame, a, b, low, high, depth)
		if b - a < 0.02 or high - low < 0.02 then
			return
		end
		seed += 1
		local cf = frame * CFrame.new((a + b) / 2, low, 0)
		if b - a >= 4 and high - low >= 2 then
			masonry.wall(shell, cf, b - a, high - low, depth, seed, false)
		else
			piece(
				shell,
				"Cut ashlar infill",
				cf * CFrame.new(0, (high - low) / 2, 0),
				Vector3.new(b - a, high - low, depth),
				stone,
				Enum.Material.Limestone,
				true
			)
		end
	end
	local function facade(frame, a, b, top, openings)
		local cursor = a
		for _, o in openings do
			local center, span, sill, spring, kind = o[1], o[2], o[3], o[4], o[5]
			local half = span / 2
			local lo, hi = center - half, center + half
			band(frame, cursor, lo, 0, top, 1.6)
			band(frame, lo, hi, 0, sill, 1.6)
			local f = frame * CFrame.new(center, 0, 0)
			if kind == "window" then
				opening.window(shell, f, span, sill, spring, 1.6)
			elseif kind == "door" then
				opening.door(shell, f, span, spring, 1.6)
			else
				opening.arch(shell, f * CFrame.new(0, sill, 0), span, spring, 1.6)
			end
			for j = 0, 23 do
				local x0 = -half + j * span / 24
				local x1 = x0 + span / 24
				local nearest = if x0 <= 0 and x1 >= 0 then 0 else math.min(math.abs(x0), math.abs(x1))
				local h = sill + spring + math.sqrt(math.max(0, span ^ 2 - (half + nearest) ^ 2)) + 0.04
				band(frame, center + x0, center + x1, h, top, 1.6)
			end
			cursor = hi
		end
		band(frame, cursor, b, 0, top, 1.6)
	end
	-- Central front and rear: lower entry and tall glazed lancets beside it.
	facade(
		CFrame.new(0, 6, -60.8),
		-17.4,
		17.4,
		23,
		{ { -12.2, 4.2, 5.5, 8, "window" }, { 0, 10, 0, 8, "arch" }, { 12.2, 4.2, 5.5, 8, "window" } }
	)
	facade(CFrame.new(0, 6, -87.2), -17.4, 17.4, 23, { { 0, 6, 9, 7, "window" } })
	for _, s in { -1, 1 } do
		local cx = s * 27.3
		-- Front entry, upper light above the entry, side/rear windows serve actual rooms.
		facade(CFrame.new(cx, 6, -60.8), -9.9, 9.9, 10, { { -s * 2.2, 7.6, 0, 3.2, "arch" } })
		facade(CFrame.new(cx, 16, -60.8), -9.9, 9.9, 11, { { -s * 2.2, 4.2, 2.2, 4, "window" } })
		local rear = CFrame.new(cx, 6, -87.2)
		if s == -1 then
			facade(rear, -9.9, 4.8, 21, { { 0, 5.6, 11.6, 3.4, "window" } })
			band(rear, 4.8, 7.8, 0, 10, 1.6)
			band(rear, 4.8, 7.8, 13, 21, 1.6)
			band(rear, 7.8, 9.9, 0, 21, 1.6)
		else
			facade(rear, -9.9, 9.9, 21, { { -s * 2.2, 5.6, 11.6, 3.4, "window" } })
		end
		local sideFrame = CFrame.new(s * 37.2, 6, -74) * CFrame.Angles(0, math.pi / 2, 0)
		facade(sideFrame, -12.4, 12.4, 21, { { -7, 4, 11.6, 4, "window" }, { 6, 4, 11.6, 4, "window" } })
		local dividingFrame = CFrame.new(s * 17.4, 6, -74) * CFrame.Angles(0, math.pi / 2, 0)
		-- Side doors link hall to wing and swing into hall on west, into council aisle on east.
		facade(dividingFrame, -12.4, 12.4, 23, { { -5.8, 6, 0, 4.1, "door" } })
		-- Exterior engaged buttresses stay inside the accepted terrace footprint (x=+/-39).
		for _, z in { -64, -84 } do
			masonry.buttress(
				shell,
				CFrame.new(s * 38, 6, z) * CFrame.Angles(0, s * math.pi / 2, 0),
				2.4,
				16,
				1,
				true
			)
		end
	end
	-- Bedroom hearth feeds a hollow rear stack; the roof ends in front of the shaft.
	local hearth = model(royal, "Royal hearth and chimney", "Bedroom heating with open rear flue")
	local hx, hz = -21, -89.5
	box(hearth, "Chimney footing", hx, 6.4, hz, 4.6, 0.8, 3, stone, Enum.Material.Limestone, true)
	box(hearth, "Lower chimney breast", hx, 11.4, hz, 4.1, 9.2, 2.8, stone, Enum.Material.Limestone, true)
	for _, s in { -1, 1 } do
		box(
			hearth,
			"Firebox side",
			hx + s * 1.8,
			17.5,
			-87.9,
			0.6,
			3,
			4,
			stone,
			Enum.Material.Limestone,
			true
		)
		box(
			hearth,
			"Hollow stack side",
			hx + s * 1.65,
			27,
			hz,
			0.6,
			16,
			2.8,
			stone,
			Enum.Material.Limestone,
			true
		)
	end
	box(hearth, "Firebox rear", hx, 17.5, -90.65, 4.2, 3, 0.5, stone, Enum.Material.Limestone, true)
	for _, z in { -88.3, -90.7 } do
		box(hearth, "Hollow stack wall", hx, 27, z, 2.7, 16, 0.45, stone, Enum.Material.Limestone, true)
	end
	box(hearth, "Mantel", hx, 19.25, -85.95, 4.7, 0.5, 1.1, trim, Enum.Material.Limestone, true)
	box(hearth, "Hearth slab", hx, 16.13, -85.7, 4.6, 0.26, 2.4, trim, Enum.Material.Limestone, true)
	for _, s in { -1, 1 } do
		box(
			hearth,
			"Open crown side",
			hx + s * 1.7,
			35.2,
			hz,
			0.7,
			0.4,
			3.3,
			trim,
			Enum.Material.Limestone,
			true
		)
		box(
			hearth,
			"Open crown end",
			hx,
			35.2,
			hz + s * 1.35,
			2.7,
			0.4,
			0.55,
			trim,
			Enum.Material.Limestone,
			true
		)
	end
	local fuel = box(hearth, "Logs", hx, 16.48, -87.15, 1.6, 0.45, 0.7, oak, Enum.Material.Wood, false)
	local flame = Instance.new("Fire")
	flame.Size, flame.Heat = 2.6, 3
	flame.Enabled = false
	flame.Parent = fuel
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = Color3.fromRGB(255, 164, 89), 14, 1.5
	glow.Enabled = false
	glow.Parent = fuel
	local outlet =
		box(hearth, "Smoke outlet", hx, 35.5, hz, 0.2, 0.2, 0.2, stone, Enum.Material.SmoothPlastic, false)
	outlet.Transparency = 1
	local smoke = Instance.new("Smoke")
	smoke.Color, smoke.Size, smoke.Opacity, smoke.RiseVelocity = Color3.fromRGB(155, 151, 143), 1.8, 0.25, 3
	smoke.Enabled = false
	smoke.Parent = outlet
	local control = box(
		hearth,
		"Hearth interaction",
		hx,
		18,
		-84.1,
		0.2,
		0.2,
		0.2,
		stone,
		Enum.Material.SmoothPlastic,
		false
	)
	control.Transparency = 1
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText, prompt.MaxActivationDistance = "Royal hearth", "Light fire", 7
	prompt.Parent = control
	prompt.Triggered:Connect(function()
		flame.Enabled = not flame.Enabled
		glow.Enabled, smoke.Enabled = flame.Enabled, flame.Enabled
		prompt.ActionText = if flame.Enabled then "Extinguish" else "Light fire"
	end)
	-- Pointed transverse ribs stand on real jambs, with high oak roof framing above.
	for _, z in { -65.5, -74, -82.5 } do
		opening.arch(hall, CFrame.new(0, 6, z), 19, 8, 0.85)
		for _, s in { -1, 1 } do
			masonry.column(hall, CFrame.new(s * 11.2, 6, z), 8, 1.25, true)
		end
	end
	local function roof(cx, half, eave, ridge)
		local rise = ridge - eave
		for _, s in { -1, 1 } do
			local a = Vector3.new(cx, eave + rise, -74)
			local b = Vector3.new(cx + s * (half + 0.45), eave - rise * 0.45 / half, -74)
			local delta = b - a
			local rot = math.atan2(delta.Y, delta.X)
			local center = (a + b) / 2
			piece(
				shell,
				"Slate roof deck",
				CFrame.new(center) * CFrame.Angles(0, 0, rot),
				Vector3.new(delta.Magnitude, 0.45, 28.4),
				tile,
				Enum.Material.Slate,
				true
			)
			for i = 1, 7 do
				local t = (i - 0.5) / 7
				local p = a:Lerp(b, t) + Vector3.new(0, 0.33, 0)
				piece(
					shell,
					"Overlapping slate course",
					CFrame.new(p) * CFrame.Angles(0, 0, rot),
					Vector3.new(delta.Magnitude / 7 + 0.12, 0.16, 28.5),
					tile:Lerp(stone, (i % 3) * 0.08),
					Enum.Material.Slate,
					false
				)
			end
			for _, z in { -60.2, -87.8 } do
				for j = 0, 15 do
					local x0 = half * j / 16
					local x1 = half * (j + 1) / 16
					local h = rise * (1 - (x0 + x1) / (2 * half))
					box(
						shell,
						"Gable ashlar",
						cx + s * (x0 + x1) / 2,
						eave + h / 2,
						z,
						half / 16,
						h,
						1.25,
						stone,
						Enum.Material.Limestone,
						true
					)
				end
				beam(
					shell,
					"Gable rake trim",
					Vector3.new(cx, ridge, z),
					Vector3.new(cx + s * (half + 0.45), b.Y, z),
					0.35,
					0.36,
					trim,
					Enum.Material.Limestone,
					false
				)
			end
			for _, z in { -64, -72, -80, -86 } do
				beam(
					shell,
					"Oak roof rafter",
					Vector3.new(cx, ridge - 0.55, z),
					Vector3.new(cx + s * half, eave - 0.55, z),
					0.42,
					0.48,
					oak,
					Enum.Material.Wood,
					true
				)
			end
		end
		box(shell, "Ridge cap", cx, ridge + 0.24, -74, 0.75, 0.46, 28.7, trim, Enum.Material.Slate, true)
	end
	roof(0, 17.4, 29, 37)
	roof(-27.3, 9.9, 27, 32)
	roof(27.3, 9.9, 27, 32)
	citadel:SetAttribute("TerraceElevation", 6)
	citadel:SetAttribute("UpperFloorElevation", 16)
	return citadel
end
return Kit
