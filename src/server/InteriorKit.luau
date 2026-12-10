-- B5 interior-first furniture. Frame origin is the house ground reference; +Z faces front.
local Kit = {}
local oak = Color3.fromRGB(85, 59, 39)
local edge = Color3.fromRGB(125, 91, 60)
local iron = Color3.fromRGB(56, 54, 50)
local stone = Color3.fromRGB(125, 118, 105)
local trim = Color3.fromRGB(155, 144, 124)
local soot = Color3.fromRGB(56, 49, 43)
local function group(parent, name)
	local m = Instance.new("Model")
	m.Name, m.Parent = name, parent
	return m
end
local function part(parent, name, cf, size, color, material, solid)
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size = name, cf, size
	p.Color, p.Material = color, material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, solid, solid, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function wood(parent, name, cf, size, solid, tint)
	return part(parent, name, cf, size, tint or oak, Enum.Material.Wood, solid)
end
local function masonry(parent, name, cf, size, tint)
	return part(parent, name, cf, size, tint or stone, Enum.Material.Limestone, true)
end
-- Rear-facing exterior flue with interior-facing hearth; frame at the rear wall, floor height.
-- The firebox, overlapping tapered throat rings, shaft and crown have open interiors.
function Kit.hearth(parent, frame, stackHeight)
	assert(stackHeight > 12, "Invalid flue height")
	local m = group(parent, "Connected rear hall fireplace and chimney")
	local function block(name, x, y, z, w, h, d, tint)
		return masonry(m, name, frame * CFrame.new(x, y, z), Vector3.new(w, h, d), tint)
	end
	-- Foundation below the room's floor supports the exterior mass.
	block("Chimney footing", 0, -0.49, -1.65, 6.8, 0.98, 5.1, trim)
	block("Stone hearth slab", 0, 0.045, -0.55, 6.35, 0.09, 5.95, trim)
	for _, side in { -1, 1 } do
		block("Firebox side masonry", side * 2.58, 2.39, -1.05, 0.92, 4.6, 4.25)
		block("Carved fireplace jamb", side * 2.57, 2.39, 1.15, 1.05, 4.6, 0.44, trim)
	end
	block("Soot-darkened rear firebox", 0, 2.39, -3.34, 6.1, 4.6, 0.55, soot)
	-- A masonry lintel is supported by both jambs; the central fire opening is unobstructed.
	block("Hearth stone lintel", 0, 4.85, 1.03, 6.1, 0.5, 0.8, trim)
	block("Projecting stone mantel", 0, 5.42, 1.13, 6.5, 0.35, 1.0, trim)
	-- Four walls per course. Inner openings overlap from the firebox to the open shaft.
	local function ring(y0, y1, z, ix, iz, wall, tint, name)
		local h, y = y1 - y0, (y0 + y1) / 2
		local w, d = ix + 2 * wall, iz + 2 * wall
		for _, side in { -1, 1 } do
			block(name, side * (ix / 2 + wall / 2), y, z, wall, h, d, tint)
			block(name, 0, y, z + side * (iz / 2 + wall / 2), ix, h, wall, tint)
		end
		return w, d
	end
	for i = 1, 7 do
		local f = i / 7
		ring(
			4.69 + (i - 1) * 0.46,
			4.69 + i * 0.46,
			-1.10 - 1.62 * f,
			4.22 - 2.78 * f,
			4.0 - 2.56 * f,
			0.58,
			stone,
			"Tapered open smoke chamber"
		)
	end
	local shaftBase, z = 7.91, -2.72
	local courses = math.ceil((stackHeight - shaftBase) / 1.15)
	for i = 1, courses do
		local low = shaftBase + (i - 1) * (stackHeight - shaftBase) / courses
		local high = shaftBase + i * (stackHeight - shaftBase) / courses
		local tint = stone:Lerp(trim, (i % 4) * 0.06)
		ring(low, high, z, 1.44, 1.44, 0.63, tint, "Hollow chimney shaft course")
		-- Shallow irregular facing strips; no solid block closes the flue.
		for _, side in { -1, 1 } do
			for j = 1, 2 do
				local offset = (j - 1.5) * 1.32
				part(
					m,
					"Chimney face stone",
					frame * CFrame.new(side * 1.36, (low + high) / 2, z + offset),
					Vector3.new(0.08, high - low - 0.045, 1.27),
					tint:Lerp(trim, j * 0.07),
					Enum.Material.Limestone,
					false
				)
				part(
					m,
					"Chimney face stone",
					frame * CFrame.new(offset, (low + high) / 2, z + side * 1.36),
					Vector3.new(1.27, high - low - 0.045, 0.08),
					tint,
					Enum.Material.Limestone,
					false
				)
			end
		end
	end
	ring(stackHeight, stackHeight + 0.42, z, 1.44, 1.44, 0.95, trim, "Open chimney crown")
	-- Visible logs, glow and fire. No gameplay damage or cooking economy is introduced.
	for i = 1, 4 do
		local log = wood(
			m,
			"Hearth log",
			frame
				* CFrame.new((i % 2 - 0.5) * 0.55, 0.27 + math.floor((i - 1) / 2) * 0.24, -0.45)
				* CFrame.Angles(0, if i % 2 == 0 then 0.55 else -0.55, 0),
			Vector3.new(2.2, 0.38, 0.38),
			false,
			edge
		)
		log.Shape = Enum.PartType.Cylinder
	end
	local anchor = part(
		m,
		"Hearth effect anchor",
		frame * CFrame.new(0, 0.65, -0.45),
		Vector3.new(0.35, 0.35, 0.35),
		soot,
		Enum.Material.SmoothPlastic,
		false
	)
	anchor.Transparency, anchor.CastShadow = 1, false
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 4, 5
	fire.Color, fire.SecondaryColor = Color3.fromRGB(255, 175, 76), Color3.fromRGB(222, 77, 35)
	fire.Parent = anchor
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = Color3.fromRGB(255, 171, 92), 2.2, 19, true
	light.Parent = anchor
	local smokeAnchor = part(
		m,
		"Open flue smoke outlet",
		frame * CFrame.new(0, stackHeight + 0.65, z),
		Vector3.new(0.3, 0.3, 0.3),
		soot,
		Enum.Material.SmoothPlastic,
		false
	)
	smokeAnchor.Transparency, smokeAnchor.CastShadow = 1, false
	local smoke = Instance.new("Smoke")
	smoke.Color, smoke.Opacity, smoke.RiseVelocity, smoke.Size = Color3.fromRGB(147, 145, 139), 0.17, 5, 2.4
	smoke.Parent = smokeAnchor
	local control = part(
		m,
		"Hearth interaction anchor",
		frame * CFrame.new(0, 2.5, 3.5),
		Vector3.new(0.25, 0.25, 0.25),
		soot,
		Enum.Material.SmoothPlastic,
		false
	)
	control.Transparency, control.CastShadow = 1, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = "Hall hearth", "Extinguish fire"
	prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 7, false
	prompt.Parent = control
	local lit = true
	m:SetAttribute("Lit", lit)
	prompt.Triggered:Connect(function()
		lit = not lit
		fire.Enabled, light.Enabled, smoke.Enabled = lit, lit, lit
		prompt.ActionText = if lit then "Extinguish fire" else "Light fire"
		m:SetAttribute("Lit", lit)
	end)
	m:SetAttribute("OpenFlue", true)
	return m
end
-- All furniture uses a local floor-level frame and explicit native collision.
function Kit.table(parent, frame)
	local m = group(parent, "Oak trestle dining table")
	wood(m, "Table top", frame * CFrame.new(0, 2.65, 0), Vector3.new(2.25, 0.28, 4.0), true, edge)
	for _, z in { -1.48, 1.48 } do
		wood(m, "Trestle foot", frame * CFrame.new(0, 0.18, z), Vector3.new(1.8, 0.36, 0.44), true)
		wood(m, "Trestle upright", frame * CFrame.new(0, 1.32, z), Vector3.new(0.45, 2.0, 0.46), true)
		wood(m, "Trestle crosshead", frame * CFrame.new(0, 2.35, z), Vector3.new(1.85, 0.32, 0.45), true)
	end
	wood(m, "Long stretcher", frame * CFrame.new(0, 0.85, 0), Vector3.new(0.34, 0.38, 3.1), true)
	for _, z in { -1, 0.8 } do
		local bowl = part(
			m,
			"Earthenware dish",
			frame * CFrame.new(0, 2.88, z) * CFrame.Angles(0, 0, math.pi / 2),
			Vector3.new(0.12, 0.64, 0.64),
			Color3.fromRGB(143, 103, 70),
			Enum.Material.SmoothPlastic,
			false
		)
		bowl.Shape = Enum.PartType.Cylinder
	end
	return m
end
function Kit.bench(parent, frame)
	local m = group(parent, "Oak bench")
	wood(m, "Bench seat", frame * CFrame.new(0, 1.38, 0), Vector3.new(0.92, 0.24, 3.8), true, edge)
	for _, z in { -1.45, 1.45 } do
		wood(m, "Bench support", frame * CFrame.new(0, 0.63, z), Vector3.new(0.65, 1.26, 0.36), true)
	end
	wood(m, "Bench stretcher", frame * CFrame.new(0, 0.47, 0), Vector3.new(0.27, 0.32, 3.0), false)
	return m
end
function Kit.bed(parent, frame, tint)
	local m = group(parent, "Oak bed with linen and wool")
	for _, x in { -1.25, 1.25 } do
		for _, z in { -1.85, 1.85 } do
			wood(m, "Bed post", frame * CFrame.new(x, 0.75, z), Vector3.new(0.24, 1.5, 0.24), true)
		end
		wood(m, "Bed side rail", frame * CFrame.new(x, 0.68, 0), Vector3.new(0.22, 0.42, 3.8), true)
	end
	wood(m, "Bed headboard", frame * CFrame.new(0, 1.2, -1.91), Vector3.new(2.65, 1.12, 0.22), true, edge)
	wood(m, "Bed platform", frame * CFrame.new(0, 0.82, 0), Vector3.new(2.6, 0.24, 3.9), true)
	part(
		m,
		"Linen mattress",
		frame * CFrame.new(0, 1.1, 0),
		Vector3.new(2.48, 0.35, 3.7),
		Color3.fromRGB(192, 181, 157),
		Enum.Material.Fabric,
		true
	)
	part(
		m,
		"Wool coverlet",
		frame * CFrame.new(0, 1.32, 0.5),
		Vector3.new(2.52, 0.16, 2.63),
		tint,
		Enum.Material.Fabric,
		false
	)
	local pillow = part(
		m,
		"Linen pillow",
		frame * CFrame.new(0, 1.42, -1.33),
		Vector3.new(1.8, 0.37, 0.68),
		Color3.fromRGB(220, 209, 183),
		Enum.Material.Fabric,
		false
	)
	pillow.Shape = Enum.PartType.Ball
	return m
end
function Kit.chest(parent, frame)
	local m = group(parent, "Iron-bound oak storage chest")
	wood(m, "Chest body", frame * CFrame.new(0, 0.62, 0), Vector3.new(2.0, 1.24, 1.12), true)
	wood(m, "Chest lid", frame * CFrame.new(0, 1.34, 0), Vector3.new(2.14, 0.2, 1.23), true, edge)
	for _, x in { -0.7, 0.7 } do
		part(
			m,
			"Iron chest strap",
			frame * CFrame.new(x, 0.69, 0.58),
			Vector3.new(0.12, 1.35, 0.055),
			iron,
			Enum.Material.Metal,
			false
		)
		part(
			m,
			"Iron lid strap",
			frame * CFrame.new(x, 1.45, 0),
			Vector3.new(0.12, 0.055, 1.23),
			iron,
			Enum.Material.Metal,
			false
		)
	end
	part(
		m,
		"Chest lockplate",
		frame * CFrame.new(0, 1.01, 0.61),
		Vector3.new(0.28, 0.25, 0.08),
		iron,
		Enum.Material.Metal,
		false
	)
	return m
end
function Kit.shelf(parent, frame)
	local m = group(parent, "Pantry shelves and earthenware")
	for _, x in { -1.42, 1.42 } do
		wood(m, "Shelf side", frame * CFrame.new(x, 2.0, 0), Vector3.new(0.22, 4.0, 0.85), true)
	end
	for _, y in { 0.35, 1.65, 2.95 } do
		wood(m, "Pantry shelf", frame * CFrame.new(0, y, 0), Vector3.new(3.05, 0.18, 0.85), true, edge)
		for _, x in { -0.85, 0, 0.85 } do
			local pot = part(
				m,
				"Clay storage jar",
				frame * CFrame.new(x, y + 0.43, 0),
				Vector3.new(0.62, 0.66, 0.62),
				Color3.fromRGB(135 + math.floor((x + 1) * 12), 93, 62),
				Enum.Material.SmoothPlastic,
				false
			)
			pot.Shape = Enum.PartType.Ball
			local neck = part(
				m,
				"Jar neck",
				frame * CFrame.new(x, y + 0.75, 0) * CFrame.Angles(0, 0, math.pi / 2),
				Vector3.new(0.18, 0.33, 0.33),
				pot.Color,
				Enum.Material.SmoothPlastic,
				false
			)
			neck.Shape = Enum.PartType.Cylinder
		end
	end
	return m
end
function Kit.furnish(parent, frame, ground, upper)
	local m = group(parent, "B5.1 family residence / food, storage and sleeping")
	-- Right bay: food preparation beside the rear window; dining in the former stair bay.
	local worktop = Kit.table(m, frame * CFrame.new(13, ground, -9.7) * CFrame.Angles(0, math.pi / 2, 0))
	worktop.Name = "Food preparation table / rear daylight"
	Kit.shelf(m, frame * CFrame.new(17.05, ground, -5.9) * CFrame.Angles(0, -math.pi / 2, 0))
	Kit.table(m, frame * CFrame.new(13, ground, 0))
	Kit.bench(m, frame * CFrame.new(11, ground, 0))
	Kit.bench(m, frame * CFrame.new(15, ground, 0))
	-- Left bay: household storage, accessible behind the stair and outside its approaches.
	Kit.shelf(m, frame * CFrame.new(-7.85, ground, -11.85))
	Kit.chest(m, frame * CFrame.new(-15.4, ground, -12.1))
	-- Front sleeping alcoves are reached from the shared gallery; beds do not occupy its corridor.
	for _, side in { -1, 1 } do
		Kit.bed(
			m,
			frame * CFrame.new(side * 15.6, upper, 7.15),
			if side < 0 then Color3.fromRGB(97, 110, 75) else Color3.fromRGB(105, 65, 57)
		)
		Kit.chest(m, frame * CFrame.new(side * 11.35, upper, 8.6))
	end
	return m
end
return Kit
