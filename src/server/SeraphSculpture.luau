local Scenery = require(script.Parent.Scenery)
local Seraph = {}
local limestone = Color3.fromRGB(168, 169, 155)
local shade = Color3.fromRGB(111, 117, 108)
local stone = Enum.Material.Marble

local function fitted(group, name, position, size, tint, rotation)
	return Scenery.part(
		group,
		name,
		size,
		CFrame.new(position) * (rotation or CFrame.identity),
		tint,
		stone,
		false,
		Enum.PartType.Ball
	)
end

local function lengthwise(group, name, a, b, width, depth, tint)
	local center = (a + b) / 2
	return fitted(
		group,
		name,
		center,
		Vector3.new(width, (b - a).Magnitude + width * 0.36, depth),
		tint,
		CFrame.lookAt(center, b).Rotation * CFrame.Angles(math.pi / 2, 0, 0)
	)
end

-- Two shallow wedges form a connected triangular stone surface without requiring an uploaded mesh.
local function triangle(group, a, b, c, tint)
	local ab, ac, bc = b - a, c - a, c - b
	if ab:Dot(ab) > ac:Dot(ac) and ab:Dot(ab) > bc:Dot(bc) then
		c, a = a, c
	elseif ac:Dot(ac) > bc:Dot(bc) then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local outward = ac:Cross(ab)
	if outward.Magnitude < 0.006 then
		return
	end
	local right, back = outward.Unit, bc.Unit
	local up = back:Cross(right).Unit
	local height = math.abs(ab:Dot(up))
	local function half(at, x, z, distance)
		if distance < 0.045 then
			return
		end
		local wedge = Instance.new("WedgePart")
		wedge.Name = "Carved robe panel"
		wedge.Size = Vector3.new(0.095, height, distance)
		wedge.CFrame = CFrame.fromMatrix(at, x, up, z)
		wedge.Material, wedge.Color = stone, tint
		wedge.Anchored, wedge.CanCollide, wedge.CanQuery, wedge.CanTouch = true, false, false, false
		wedge.Parent = group
	end
	half((a + b) / 2, right, back, math.abs(ab:Dot(back)))
	half((a + c) / 2, -right, -back, math.abs(ac:Dot(back)))
end

local function robe(group, origin)
	local rings = {
		{ 0.45, 0.1, 1.05, 2.7, 2.8 },
		{ 2.12, 0.12, 1.28, 2.72, 2.67 },
		{ 4.04, -0.25, 1.08, 2.06, 1.73 },
		{ 6.33, -0.17, 0.48, 1.48, 1.23 },
		{ 8.44, 0, 0.31, 1.88, 1.21 },
		{ 9.72, 0, 0.49, 1.38, 0.94 },
	}
	local sides = 8
	local function point(level, i)
		local row = rings[level]
		local a = (i + 0.22) * (2 * math.pi / sides)
		local fold = 1 + 0.065 * math.sin(i * 3.1 + level * 0.31)
		return origin
			+ Vector3.new(row[2] + math.cos(a) * row[4] * fold, row[1], row[3] + math.sin(a) * row[5] * fold)
	end
	for level = 1, #rings - 1 do
		for i = 0, sides - 1 do
			local a, b, c, d =
				point(level, i), point(level, i + 1), point(level + 1, i), point(level + 1, i + 1)
			local color = limestone:Lerp(shade, 0.07 + 0.035 * ((i + level * 2) % 4))
			triangle(group, a, b, d, color)
			triangle(group, a, d, c, color)
		end
	end
	for i = -2, 2 do
		local x = i * 0.63
		lengthwise(
			group,
			"Draped limestone fold",
			origin + Vector3.new(x * 0.71 - 0.18, 5.95 + 0.1 * i, 1.72),
			origin + Vector3.new(x * 1.35, 1.13, 3.58 - math.abs(x) * 0.28),
			0.3 + math.abs(i) * 0.08,
			0.43,
			limestone:Lerp(shade, (i + 2) * 0.04)
		)
	end
	fitted(
		group,
		"Kneeling mantle",
		origin + Vector3.new(1.04, 1.92, 2.6),
		Vector3.new(2.95, 3.18, 3.29),
		limestone,
		CFrame.Angles(-0.44, 0.15, 0.12)
	)
end

function Seraph.build(parent, origin)
	local group = Instance.new("Model")
	group.Name, group.Parent = "The Broken Seraph", parent
	Scenery.part(
		group,
		"Carved seraph pedestal",
		Vector3.new(9.5, 1.5, 7.4),
		CFrame.new(origin - Vector3.new(0, 0.74, 0)),
		shade,
		Enum.Material.Slate,
		true
	)
	Scenery.part(
		group,
		"Pedestal upper trim",
		Vector3.new(10.1, 0.25, 7.8),
		CFrame.new(origin),
		limestone,
		stone,
		true
	)
	robe(group, origin)
	local function p(x, y, z)
		return origin + Vector3.new(x, y, z)
	end
	local shadow = limestone:Lerp(shade, 0.38)
	lengthwise(group, "Carved neck", p(0, 9.27, 0.82), p(0, 10.65, 1.23), 0.98, 0.93, limestone)
	fitted(
		group,
		"Bowed head",
		p(0, 11.28, 1.72),
		Vector3.new(2.42, 2.86, 2.27),
		shadow,
		CFrame.Angles(0.26, 0, 0.05)
	)
	fitted(
		group,
		"Downcast face",
		p(0, 11.18, 2.29),
		Vector3.new(1.76, 2.31, 1.56),
		limestone,
		CFrame.Angles(0.27, 0, 0.05)
	)
	fitted(
		group,
		"Carved nose",
		p(0, 10.94, 3.01),
		Vector3.new(0.32, 0.61, 0.38),
		limestone,
		CFrame.Angles(0.32, 0, 0)
	)
	fitted(group, "Carved mouth", p(0.03, 10.59, 2.95), Vector3.new(0.49, 0.11, 0.14), shadow)
	for _, side in { -1, 1 } do
		lengthwise(
			group,
			"Heavy carved sleeve",
			p(side * 1.74, 8.64, 0.56),
			p(side * 1.58, 7.27, 2.57),
			1.34,
			1.43,
			limestone
		)
		lengthwise(
			group,
			"Praying forearm",
			p(side * 1.58, 7.27, 2.57),
			p(side * 0.45, 8.54, 3.86),
			1.05,
			1.08,
			limestone
		)
		lengthwise(
			group,
			"Joined prayer hands",
			p(side * 0.27, 8.41, 3.82),
			p(side * 0.19, 9.56, 4.07),
			0.63,
			0.76,
			limestone
		)
		fitted(
			group,
			"Closed eyelid",
			p(side * 0.44, 11.21, 2.98),
			Vector3.new(0.43, 0.105, 0.14),
			shadow,
			CFrame.Angles(0.2, side * 0.27, side * -0.17)
		)
		for lock = 1, 3 do
			lengthwise(
				group,
				"Carved hair lock",
				p(side * (0.59 + lock * 0.14), 12.22 - lock * 0.37, 2.22 - lock * 0.22),
				p(side * (0.94 + lock * 0.16), 9.96 - lock * 0.12, 1.15 + lock * 0.23),
				0.56,
				0.68,
				shadow
			)
		end
		lengthwise(
			group,
			"Wing shoulder",
			p(side * 1.19, 8.45, -0.44),
			p(side * 7.68, 12.69, -0.91),
			2.8,
			1.51,
			shadow
		)
		for i = 1, 8 do
			local x, y = 1.45 + i * 0.96, 9.2 + i * 0.56
			lengthwise(
				group,
				"Stone wing feather",
				p(side * x, y, -0.78),
				p(side * (x + 0.67 + i * 0.11), y - 3.05 + i * 0.21, -0.44),
				1.78 - i * 0.046,
				0.8,
				limestone:Lerp(shade, 0.15 + (i % 3) * 0.05)
			)
		end
		for i = 1, 6 do
			local x, y = 1.27 + i * 0.93, 9.02 + i * 0.48
			lengthwise(
				group,
				"Layered covert feather",
				p(side * x, y, -0.07),
				p(side * (x + 0.73), y - 1.5, 0.02),
				1.31,
				0.69,
				limestone
			)
		end
	end
	return group
end

return Seraph
