-- B1.1: reusable architectural profiles. Frames use local X along walls, Y up.
-- Decorative mesh overlays never own collision; structural geometry remains server-side.
local Kit = {}
local CollectionService = game:GetService("CollectionService")
local stone = Color3.fromRGB(130, 125, 115)
local trim = Color3.fromRGB(160, 151, 136)
local mortar = Color3.fromRGB(89, 85, 78)
local palette = {
	Color3.fromRGB(127, 123, 113),
	Color3.fromRGB(145, 136, 120),
	Color3.fromRGB(116, 116, 109),
	Color3.fromRGB(157, 147, 132),
	Color3.fromRGB(122, 119, 110),
	Color3.fromRGB(139, 127, 113),
}
local kinds = { "Ashlar", "AshlarChipped", "AshlarWorn", "AshlarRough" }
local function part(parent, name, frame, size, color, material, solid)
	local p = Instance.new("Part")
	p.Name = name
	p.CFrame, p.Size = frame, size
	p.Color, p.Material = color, material
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, solid, false, solid
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function group(parent, name)
	local m = Instance.new("Model")
	m.Name, m.Parent = name, parent
	return m
end
local function core(parent, name, frame, size, color)
	return part(parent, name, frame, size, color, Enum.Material.Limestone, true)
end
local function hiddenCore(parent, name, frame, size)
	local p = core(parent, name, frame, size, stone)
	p.Transparency, p.CastShadow = 1, false
end
local function art(parent, kind, frame, size, color)
	local p = part(parent, kind .. " fallback", frame, size, color, Enum.Material.Limestone, false)
	p:SetAttribute("MasonryKind", kind)
	CollectionService:AddTag(p, "RiftMasonryB1")
	return p
end
-- Jittered joints with a minimum end-block width. Each course covers the same span.
local function facing(parent, frame, width, height, depth, rng, both)
	local rows = math.max(1, math.floor(height / 1.28 + 0.5))
	local h = height / rows
	local nominal = math.max(1, math.floor(width / 3.05 + 0.5))
	local pitch = width / nominal
	for row = 0, rows - 1 do
		local cuts = { -width / 2 }
		local offset = if row % 2 == 0 then 0 else pitch / 2
		for i = 0, nominal - 1 do
			local x = -width / 2 + i * pitch + offset
			if x > -width / 2 + pitch * 0.24 and x < width / 2 - pitch * 0.24 then
				table.insert(cuts, x + rng:NextNumber(-0.12, 0.12) * pitch)
			end
		end
		table.insert(cuts, width / 2)
		for i = 1, #cuts - 1 do
			local w = cuts[i + 1] - cuts[i]
			local x, y = (cuts[i + 1] + cuts[i]) / 2, (row + 0.5) * h
			local color = palette[rng:NextInteger(1, #palette)]:Lerp(mortar, rng:NextNumber(0, 0.13))
			local kind = kinds[rng:NextInteger(1, #kinds)]
			local relief = rng:NextNumber(0.23, 0.43)
			local size = Vector3.new(w - math.min(0.09, w * 0.12), h - 0.08, relief)
			art(parent, kind, frame * CFrame.new(x, y, depth / 2 + relief * 0.18), size, color)
			if both then
				art(
					parent,
					kind,
					frame * CFrame.new(x, y, -depth / 2 - relief * 0.18) * CFrame.Angles(0, math.pi, 0),
					size,
					color
				)
			end
		end
	end
end
-- Load-spreading stepped stone footing, datum at underside. Native structural courses.
function Kit.foundation(parent, frame, width, height, depth)
	assert(width >= 1 and height >= 0.3 and depth >= 0.6, "Invalid foundation dimensions")
	local model = group(parent, "Stepped masonry foundation")
	local rng = Random.new(190711)
	local levels = { { 0, 0.48, 1, 1 }, { 0.48, 0.80, 0.96, 0.87 }, { 0.80, 1, 0.92, 0.77 } }
	for _, level in levels do
		local y0, y1 = height * level[1], height * level[2]
		local w, d = width * level[3], depth * level[4]
		local h = y1 - y0
		local base = frame * CFrame.new(0, y0, 0)
		core(
			model,
			"Load spreading stone course",
			base * CFrame.new(0, h / 2, 0),
			Vector3.new(w, h, d),
			stone:Lerp(trim, level[1] * 0.5)
		)
		if h >= 0.20 then
			facing(model, base, w, h, d, rng, true)
		end
	end
	return model
end
function Kit.wall(parent, frame, width, height, thickness, seed, finished)
	assert(width >= 4 and height >= 2 and thickness >= 1, "Invalid wall dimensions")
	local m = group(parent, "Irregular coursed ashlar wall")
	core(
		m,
		"Continuous mortar and structural wall",
		frame * CFrame.new(0, height / 2, 0),
		Vector3.new(width, height, thickness),
		mortar
	)
	if finished and height >= 4 then
		local b = math.min(1.2, height * 0.14)
		local c = math.min(0.52, height * 0.08)
		Kit.foundation(m, frame, width + 0.48, b, thickness + 0.8)
		facing(m, frame * CFrame.new(0, b, 0), width, height - b - c, thickness, Random.new(seed), true)
		core(
			m,
			"Projecting coping lower course",
			frame * CFrame.new(0, height - c * 0.72, 0),
			Vector3.new(width + 0.20, c * 0.55, thickness + 0.40),
			stone
		)
		core(
			m,
			"Projecting coping cap",
			frame * CFrame.new(0, height - c * 0.22, 0),
			Vector3.new(width + 0.42, c * 0.44, thickness + 0.60),
			trim
		)
		m:SetAttribute("FinishedMasonry", true)
	else
		facing(m, frame, width, height, thickness, Random.new(seed), true)
	end
	return m
end
-- Clustered octagonal pier with a continuous base, shafts, neck ring and carved capital.
function Kit.column(parent, frame, height, diameter, finished)
	assert(height >= 4 and diameter > 0.5, "Invalid column dimensions")
	local m = group(parent, "Clustered Gothic stone pier")
	local b, c = height * 0.15, height * 0.18
	local shaft = height - b - c
	if finished then
		Kit.foundation(m, frame, diameter * 1.80, b, diameter * 1.80)
		local rng = Random.new(190712)
		local shaftFrame = frame * CFrame.new(0, b, 0)
		core(
			m,
			"Load-bearing pier shaft",
			shaftFrame * CFrame.new(0, shaft / 2, 0),
			Vector3.new(diameter, shaft, diameter),
			mortar
		)
		for _, angle in { 0, math.pi / 2, math.pi, math.pi * 1.5 } do
			local face = shaftFrame * CFrame.Angles(0, angle, 0)
			facing(m, face, diameter, shaft, diameter, rng, false)
			for _, side in { -1, 1 } do
				core(
					m,
					"Pier engaged edge rib",
					face * CFrame.new(side * diameter * 0.40, shaft / 2, diameter * 0.57),
					Vector3.new(diameter * 0.15, shaft, diameter * 0.19),
					trim
				)
			end
		end
		for _, level in { { 0, 0.27, 1.30 }, { 0.27, 0.70, 1.52 }, { 0.70, 1, 1.78 } } do
			local h = c * (level[2] - level[1])
			core(
				m,
				"Layered load-bearing capital",
				frame * CFrame.new(0, b + shaft + c * level[1] + h / 2, 0),
				Vector3.new(diameter * level[3], h, diameter * level[3]),
				trim
			)
		end
		m:SetAttribute("FinishedMasonry", true)
		return m
	end
	hiddenCore(
		m,
		"Pier central collision",
		frame * CFrame.new(0, height / 2, 0),
		Vector3.new(diameter * 0.88, height, diameter * 0.88)
	)
	hiddenCore(
		m,
		"Pier base collision",
		frame * CFrame.new(0, b * 0.26, 0),
		Vector3.new(diameter * 1.72, b * 0.52, diameter * 1.72)
	)
	art(m, "Plinth", frame * CFrame.new(0, b / 2, 0), Vector3.new(diameter * 1.82, b, diameter * 1.82), trim)
	art(m, "Column", frame * CFrame.new(0, b + shaft / 2, 0), Vector3.new(diameter, shaft, diameter), stone)
	for _, angle in { 0, math.pi / 2, math.pi, math.pi * 1.5 } do
		local offset = Vector3.new(math.cos(angle) * diameter * 0.47, 0, math.sin(angle) * diameter * 0.47)
		local d = diameter * 0.38
		art(
			m,
			"Column",
			frame * CFrame.new(offset + Vector3.new(0, b + shaft / 2, 0)),
			Vector3.new(d, shaft, d),
			stone:Lerp(trim, 0.15)
		)
		hiddenCore(
			m,
			"Engaged shaft collision",
			frame * CFrame.new(offset + Vector3.new(0, b + shaft / 2, 0)),
			Vector3.new(d * 0.65, shaft, d * 0.65)
		)
	end
	art(
		m,
		"NeckRing",
		frame * CFrame.new(0, b + shaft - 0.02, 0),
		Vector3.new(diameter * 1.4, c * 0.23, diameter * 1.4),
		trim
	)
	art(
		m,
		"Capital",
		frame * CFrame.new(0, height - c / 2, 0),
		Vector3.new(diameter * 1.82, c, diameter * 1.82),
		trim
	)
	return m
end
function Kit.buttress(parent, frame, width, height, depth, finished)
	assert(width >= 1 and height >= 4 and depth >= 1, "Invalid buttress dimensions")
	local m = group(parent, "Tapered stepped buttress")
	local stages = { { 0, 0.32, 1, 1 }, { 0.32, 0.65, 0.72, 0.85 }, { 0.65, 1, 0.43, 0.69 } }
	local rng = Random.new(190111)
	if finished then
		Kit.foundation(
			m,
			frame * CFrame.new(0, 0, depth / 2),
			width + 0.65,
			math.min(0.9, height * 0.12),
			depth + 0.65
		)
		m:SetAttribute("FinishedMasonry", true)
	end
	for _, s in stages do
		local y0, y1, d, w = s[1] * height, s[2] * height, s[3] * depth, s[4] * width
		local h = y1 - y0
		local base = frame * CFrame.new(0, y0, d / 2)
		core(m, "Buttress masonry", base * CFrame.new(0, h / 2, 0), Vector3.new(w, h, d), mortar)
		facing(m, base, w, h, d, rng, false)
		for _, side in { -1, 1 } do
			facing(m, base * CFrame.Angles(0, side * math.pi / 2, 0), d, h, w, rng, false)
		end
		local capH = math.min(0.95, h * 0.22)
		if finished then
			core(
				m,
				"Buttress projecting shoulder cap",
				frame * CFrame.new(0, y1 - capH / 2, d / 2),
				Vector3.new(w + 0.35, capH, d + 0.25),
				trim
			)
		else
			art(
				m,
				"Weathering",
				frame * CFrame.new(0, y1 + capH / 2 - 0.08, d / 2),
				Vector3.new(w + 0.35, capH, d + 0.25),
				trim
			)
		end
	end
	return m
end
function Kit.cornice(parent, frame, width, height, depth)
	assert(width > 0 and height > 0 and depth > 0, "Invalid cornice dimensions")
	local m = group(parent, "Deep profiled stone cornice")
	local n = math.max(1, math.ceil(width / 4))
	local w = width / n
	for i = 1, n do
		art(
			m,
			"Cornice",
			frame * CFrame.new(-width / 2 + (i - 0.5) * w, 0, 0),
			Vector3.new(w - 0.035, height, depth),
			trim
		)
	end
	return m
end
return Kit
