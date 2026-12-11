local Timber = require(script.Parent.TimberKit)

local Kit = {}
Kit.Stone = Color3.fromRGB(143, 137, 120)
Kit.Trim = Color3.fromRGB(173, 159, 135)
Kit.Timber = Color3.fromRGB(92, 65, 43)
Kit.Iron = Color3.fromRGB(62, 61, 61)

function Kit.model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

function Kit.part(parent, name, frame, size, color, material, solid)
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size = name, frame, size
	p.Color, p.Material = color, material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, solid, solid, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function Kit.box(parent, frame, name, x, y, z, w, h, d, tint, material, solid)
	return Kit.part(
		parent,
		name,
		frame * CFrame.new(x, y, z),
		Vector3.new(w, h, d),
		tint,
		material,
		solid ~= false
	)
end

function Kit.slab(parent, frame, name, x1, x2, z1, z2, top, depth, tint, material)
	return Kit.box(
		parent,
		frame,
		name,
		(x1 + x2) / 2,
		top - depth / 2,
		(z1 + z2) / 2,
		x2 - x1,
		depth,
		z2 - z1,
		tint,
		material
	)
end

function Kit.rail(parent, frame, a, b)
	Timber.beam(
		parent,
		frame,
		a + Vector3.new(0, 2.65, 0),
		b + Vector3.new(0, 2.65, 0),
		0.22,
		0.31,
		"Oak safety handrail",
		true
	)
	local count = math.max(1, math.ceil((b - a).Magnitude / 1.6))
	for i = 0, count do
		local at = a:Lerp(b, i / count)
		Kit.box(
			parent,
			frame,
			"Oak baluster",
			at.X,
			at.Y + 1.32,
			at.Z,
			0.22,
			2.64,
			0.22,
			Kit.Timber,
			Enum.Material.Wood
		)
	end
end

function Kit.stair(parent, frame, name, start, finish, width, steps)
	local stairs = Kit.model(parent, name)
	local delta = (finish - start) / steps
	local alongX = math.abs(delta.X) > 0
	for i = 1, steps do
		local middle = start + delta * (i - 0.5)
		local height = delta.Y * i
		local w = if alongX then math.abs(delta.X) else width
		local d = if alongX then width else math.abs(delta.Z)
		Kit.box(
			stairs,
			frame,
			"Closed stair tread",
			middle.X,
			start.Y + height / 2,
			middle.Z,
			w,
			height,
			d,
			Kit.Stone,
			Enum.Material.Limestone
		)
	end
	for _, side in { -1, 1 } do
		local offset = (if alongX then Vector3.zAxis else Vector3.xAxis) * side * (width / 2 - 0.15)
		Kit.rail(stairs, frame, start + offset, finish + offset)
	end
	return stairs
end

function Kit.lamp(parent, frame, bracketEnd)
	Timber.beam(
		parent,
		frame,
		Vector3.new(0, 0.35, 0),
		bracketEnd,
		0.12,
		0.14,
		"Forged lantern hanger",
		false
	)
	local fixture = Kit.part(
		parent,
		"Amber lantern",
		frame,
		Vector3.new(0.55, 0.72, 0.55),
		Color3.fromRGB(183, 143, 78),
		Enum.Material.Glass,
		false
	)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 199, 134), 18, 1.65
	light.Parent = fixture
end

return Kit
