local Plan = require(script.Parent.CityPlan)
local Streets = require(script.Parent.CityStreetPlan)

local Works = {}
local stone = Color3.fromRGB(133, 126, 110)
local trim = Color3.fromRGB(163, 150, 125)
local timber = Color3.fromRGB(97, 70, 48)
local iron = Color3.fromRGB(69, 62, 53)
local bronze = Color3.fromRGB(143, 111, 65)
local water = Color3.fromRGB(117, 165, 166)

function Works.terrain()
	local roadStyles = {
		axis = { Color3.fromRGB(145, 137, 123), Enum.Material.Cobblestone },
		street = { Color3.fromRGB(131, 124, 108), Enum.Material.Cobblestone },
		service = { Color3.fromRGB(132, 121, 103), Enum.Material.Pebble },
		lane = { Color3.fromRGB(120, 111, 90), Enum.Material.Ground },
		verge = { Color3.fromRGB(112, 129, 92), Enum.Material.Grass },
	}
	local edgeStone = { trim, Enum.Material.Limestone }
	local courtStone = { Color3.fromRGB(146, 134, 114), Enum.Material.Pavement }
	local drainageStone = { Color3.fromRGB(112, 106, 90), Enum.Material.Slate }
	local surfaces = {}
	local function surface(name, bounds, style, priority, height)
		table.insert(
			surfaces,
			{ name = name, bounds = bounds, style = style, priority = priority, height = height }
		)
	end

	for _, section in Streets.Channel do
		surface(section.name, section.bounds, drainageStone, 10, function(z)
			return Streets.invert(section, z)
		end)
	end
	for _, x in { 221.4, 228 } do
		surface("Stone ditch rim", Plan.rect(x, x + 0.6, 398, 539), edgeStone, 3)
	end
	surface("Drain crossing approach", Streets.CrossingApproach, roadStyles.lane, 2.5)
	for _, site in Plan.Sites do
		if site.entry then
			surface(site.name .. " threshold", Plan.accessBounds(site.entry), roadStyles.service, 1.5)
		end
	end
	surface("Public cistern court paving", Streets.Court, courtStone, 3)
	-- Flush stone courses accent the edges while leaving the entire approved widths clear.
	for _, side in { { -11, -10.25 }, { 10.25, 11 } } do
		surface("Royal road edging", Plan.rect(side[1], side[2], 135, 584), edgeStone, 5.5)
	end
	for _, x in { -29, 28 } do
		surface("Market border course", Plan.rect(x, x + 1, 410, 463), edgeStone, 6.5)
	end
	for _, z in { 411, 461 } do
		surface("Market border setts", Plan.rect(-28, 28, z, z + 0.8), edgeStone, 6.5)
	end
	return {
		RoadStyles = roadStyles,
		MarketStyle = courtStone,
		Surfaces = surfaces,
		CompletedSites = Streets.CompletedSites,
	}
end

local function model(parent, name, purpose)
	local result = Instance.new("Model")
	result.Name = name
	result:SetAttribute("Purpose", purpose)
	result.Parent = parent
	return result
end

local function part(parent, name, size, frame, color, material, solid)
	local result = Instance.new("Part")
	result.Name = name
	result.Size = size
	result.CFrame = frame
	result.Material = material
	result.Color = color
	result.Anchored = true
	result.CanCollide = solid
	result.CanQuery = solid
	result.CanTouch = false
	result.CastShadow = solid
	result.TopSurface = Enum.SurfaceType.Smooth
	result.BottomSurface = Enum.SurfaceType.Smooth
	result.Parent = parent
	return result
end

local function box(parent, name, x, y, z, width, height, depth, color, material, solid)
	return part(
		parent,
		name,
		Vector3.new(width, height, depth),
		CFrame.new(x, y, z),
		color,
		material,
		solid ~= false
	)
end

local function bar(parent, name, a, b, width, height, color, material, solid)
	return part(
		parent,
		name,
		Vector3.new(width, height, (b - a).Magnitude),
		CFrame.lookAt((a + b) / 2, b),
		color,
		material,
		solid
	)
end

local function guard(parent, x1, z1, x2, z2, postSpacing)
	local length = Vector2.new(x2 - x1, z2 - z1).Magnitude
	local count = math.ceil(length / postSpacing)
	for i = 0, count do
		local x = x1 + (x2 - x1) * i / count
		local z = z1 + (z2 - z1) * i / count
		local y = Plan.grade(z)
		box(parent, "Stone post socket", x, y + 0.15, z, 0.82, 0.3, 0.82, trim, Enum.Material.Limestone)
		box(parent, "Oak guard post", x, y + 1.25, z, 0.36, 2.5, 0.36, timber, Enum.Material.Wood)
	end
	for _, offset in { 1.05, 2.24 } do
		local a = Vector3.new(x1, Plan.grade(z1) + offset, z1)
		local b = Vector3.new(x2, Plan.grade(z2) + offset, z2)
		bar(parent, "Guard rail", a, b, 0.24, 0.23, timber, Enum.Material.Wood, true)
	end
end

local function waterworks(parent)
	local bridge = model(parent, "Ditch maintenance crossing", "Foot access to both ditch banks")
	local bounds = Streets.Crossing
	local x, z = (bounds.x1 + bounds.x2) / 2, (bounds.z1 + bounds.z2) / 2
	local y = Plan.grade(z)
	local span = bounds.x2 - bounds.x1
	local count = 10
	local depth = (bounds.z2 - bounds.z1) / count
	for i = 1, count do
		local shade = timber:Lerp(trim, (i % 3) * 0.045)
		box(
			bridge,
			"Oak deck board",
			x,
			y - 0.1,
			bounds.z1 + depth * (i - 0.5),
			span,
			0.2,
			depth,
			shade,
			Enum.Material.WoodPlanks
		)
	end
	for _, offset in { -2.15, 0, 2.15 } do
		box(
			bridge,
			"Bank-to-bank deck joist",
			x,
			y - 0.35,
			z + offset,
			span + 0.7,
			0.3,
			0.25,
			timber,
			Enum.Material.Wood
		)
	end
	for _, railZ in { bounds.z1 + 0.2, bounds.z2 - 0.2 } do
		guard(bridge, bounds.x1 - 0.38, railZ, bounds.x2 + 0.38, railZ, 4)
	end

	local walls = model(
		parent,
		"Settling basin guards",
		"Protect the maintenance approach and the deep side of the settling pit"
	)
	guard(walls, 188, 538.65, 219.5, 538.65, 6)
	guard(walls, 187.65, 539.3, 187.65, 547.7, 5)
	guard(walls, 188, 548.4, 210.3, 548.4, 6)
	guard(walls, 217.7, 548.4, 219.5, 548.4, 5)

	local culvert =
		model(parent, "Southern covered culvert", "Carry the outfall below the future wall alignment")
	local cover = Streets.CulvertCap
	x, z = (cover.x1 + cover.x2) / 2, (cover.z1 + cover.z2) / 2
	y = Plan.grade(z)
	local capLength = (cover.z2 - cover.z1) / 4
	for i = 1, 4 do
		box(
			culvert,
			"Culvert capstone",
			x,
			y - 0.23,
			cover.z1 + capLength * (i - 0.5),
			cover.x2 - cover.x1,
			0.46,
			capLength,
			trim,
			Enum.Material.Limestone
		)
	end
	-- End jambs dress the cut banks. The six-stud lane under the cap remains open.
	for _, endZ in { cover.z1, cover.z2 } do
		for _, side in { -1, 1 } do
			box(
				culvert,
				"Stone mouth jamb",
				x + side * 3.2,
				y - 0.72,
				endZ,
				0.4,
				1.44,
				0.65,
				stone,
				Enum.Material.Cobblestone
			)
		end
	end
	return bridge, culvert
end

local function cistern(parent)
	local facility = model(parent, "Public cistern", "A raised public water store feeding a draw trough")
	local x, z = Streets.Cistern.x, Streets.Cistern.z
	local y = Plan.grade(z)
	box(
		facility,
		"Reservoir stone footing",
		x,
		y + 0.22,
		z - 1.2,
		8.7,
		0.44,
		6.6,
		trim,
		Enum.Material.Limestone
	)
	box(facility, "Sealed reservoir", x, y + 2.05, z - 1.2, 8, 3.65, 6, stone, Enum.Material.Cobblestone)
	box(facility, "Reservoir coping", x, y + 4, z - 1.2, 8.4, 0.26, 6.4, trim, Enum.Material.Limestone)
	box(
		facility,
		"Iron-banded inspection lid",
		x,
		y + 4.19,
		z - 1.45,
		3.15,
		0.13,
		2.4,
		timber,
		Enum.Material.WoodPlanks
	)
	for _, offset in { -1, 1 } do
		box(
			facility,
			"Inspection lid strap",
			x + offset,
			y + 4.28,
			z - 1.45,
			0.12,
			0.045,
			2.35,
			iron,
			Enum.Material.Metal
		)
	end

	box(facility, "Trough floor", x, y + 0.35, z + 3.75, 7.1, 0.7, 4.1, stone, Enum.Material.Limestone)
	for _, side in { -1, 1 } do
		box(
			facility,
			"Trough long rim",
			x,
			y + 0.98,
			z + 3.75 + side * 1.8,
			7.1,
			0.56,
			0.5,
			trim,
			Enum.Material.Limestone
		)
		box(
			facility,
			"Trough end rim",
			x + side * 3.3,
			y + 0.98,
			z + 3.75,
			0.5,
			0.56,
			3.1,
			trim,
			Enum.Material.Limestone
		)
	end
	local troughWater = box(
		facility,
		"Water in trough",
		x,
		y + 0.79,
		z + 3.75,
		6.04,
		0.12,
		3.04,
		water,
		Enum.Material.Glass,
		false
	)
	troughWater.Transparency = 0.23

	box(
		facility,
		"Bronze spout escutcheon",
		x,
		y + 2.4,
		z + 1.83,
		0.85,
		0.85,
		0.15,
		bronze,
		Enum.Material.Metal,
		false
	)
	box(facility, "Draw spout", x, y + 2.34, z + 2.4, 0.29, 0.26, 1.18, bronze, Enum.Material.Metal, false)
	box(facility, "Spout lip", x, y + 2.22, z + 2.97, 0.35, 0.18, 0.19, bronze, Enum.Material.Metal, false)
	local stream = bar(
		facility,
		"Draw stream",
		Vector3.new(x, y + 2.13, z + 2.99),
		Vector3.new(x, y + 0.86, z + 3.36),
		0.12,
		0.12,
		water,
		Enum.Material.Glass,
		false
	)

	local handle =
		box(facility, "Tap handle", x, y + 2.59, z + 2, 0.61, 0.13, 0.18, bronze, Enum.Material.Metal, false)
	local closed = handle.CFrame
	local anchor = box(
		facility,
		"Draw position",
		x,
		y + 1.6,
		z + 5.8,
		0.2,
		0.2,
		0.2,
		stone,
		Enum.Material.SmoothPlastic,
		false
	)
	anchor.Transparency = 1
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Draw water"
	prompt.ObjectText = "Public cistern"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 7
	prompt.Parent = anchor

	local function setDrawing(drawing)
		facility:SetAttribute("Drawing", drawing)
		prompt.Enabled = not drawing
		stream.Transparency = if drawing then 0.18 else 1
		handle.CFrame = if drawing then closed * CFrame.Angles(0, math.pi / 2, 0) else closed
	end
	setDrawing(false)
	prompt.Triggered:Connect(function()
		if facility:GetAttribute("Drawing") then
			return
		end
		setDrawing(true)
		task.delay(4, function()
			setDrawing(false)
		end)
	end)
	return facility
end

local function lantern(parent, location)
	local x, z = location.x, location.z
	local y = Plan.grade(z)
	local lamp =
		model(parent, location.name, "Light the decision point after dusk without obstructing the street")
	box(lamp, "Stone lamp socket", x, y + 0.23, z, 0.94, 0.46, 0.94, trim, Enum.Material.Limestone)
	box(lamp, "Oak lamp post", x, y + 3, z, 0.34, 6, 0.34, timber, Enum.Material.Wood)
	box(lamp, "Iron lamp bracket", x + 0.43, y + 5.9, z, 1.05, 0.16, 0.15, iron, Enum.Material.Metal, false)
	local glass = box(
		lamp,
		"Amber lantern glass",
		x + 0.86,
		y + 5.25,
		z,
		0.47,
		0.65,
		0.47,
		Color3.fromRGB(243, 192, 116),
		Enum.Material.Glass,
		false
	)
	glass.Transparency = 0.23
	for _, offset in { -0.39, 0.38 } do
		box(
			lamp,
			"Wrought lantern cap",
			x + 0.86,
			y + 5.25 + offset,
			z,
			0.61,
			0.13,
			0.61,
			iron,
			Enum.Material.Metal,
			false
		)
	end
	for _, dx in { -0.24, 0.24 } do
		for _, dz in { -0.24, 0.24 } do
			box(
				lamp,
				"Wrought lantern frame",
				x + 0.86 + dx,
				y + 5.25,
				z + dz,
				0.055,
				0.69,
				0.055,
				iron,
				Enum.Material.Metal,
				false
			)
		end
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 190, 104)
	glow.Range = 15
	glow.Brightness = 1.45
	glow.Parent = glass
	return glow
end

function Works.build(root)
	local infrastructure = model(root, "Vaeltharyn public works", "Roadside facilities and drainage")
	local bridge, culvert = waterworks(infrastructure)
	local publicCistern = cistern(infrastructure)

	local hitch = model(infrastructure, "Market hitch rail", "Tie pack animals beside the east market stalls")
	local x, z = Streets.Hitch.x, Streets.Hitch.z
	local y = Plan.grade(z)
	for _, offset in { -2.25, 2.25 } do
		box(
			hitch,
			"Hitch stone socket",
			x,
			y + 0.21,
			z + offset,
			0.9,
			0.42,
			0.9,
			trim,
			Enum.Material.Limestone
		)
		box(hitch, "Hitch support", x, y + 1.3, z + offset, 0.43, 2.6, 0.43, timber, Enum.Material.Wood)
	end
	box(hitch, "Pack animal rail", x, y + 2.35, z, 0.33, 0.35, 5.25, timber, Enum.Material.Wood)

	local lights = {}
	for _, location in Streets.Lanterns do
		table.insert(lights, lantern(infrastructure, location))
	end
	local lighting = game:GetService("Lighting")
	local function updateLights()
		local hour = lighting.ClockTime
		for _, light in lights do
			light.Enabled = hour < 6 or hour >= 18
		end
	end
	local lightClock = lighting:GetPropertyChangedSignal("ClockTime"):Connect(updateLights)
	infrastructure.Destroying:Connect(function()
		lightClock:Disconnect()
	end)
	updateLights()
	return {
		Root = infrastructure,
		Bridge = bridge,
		Culvert = culvert,
		Cistern = publicCistern,
		Lights = lights,
	}
end

return Works
