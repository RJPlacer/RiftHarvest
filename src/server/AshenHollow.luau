local Scenery = require(script.Parent.Scenery)
local OriginsChurch = require(script.Parent.OriginsChurch)
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Hollow = {}
Hollow.Arrival = Vector3.new(0, 4.5, 58)

local slate = Color3.fromRGB(73, 78, 80)
local ash = Color3.fromRGB(98, 103, 98)
local pale = Color3.fromRGB(154, 157, 143)
local earth = Color3.fromRGB(76, 69, 57)
local timber = Color3.fromRGB(77, 55, 38)
local gold = Color3.fromRGB(150, 119, 74)
local rift = Color3.fromRGB(141, 211, 202)
local trench = { west = 69, east = 87, north = -58, south = -9, depth = 6 }

-- Leave a real opening in the meadow's collision surface for the old defensive ditch.

function Hollow.ground(root)
	local terrain = workspace.Terrain
	-- Terrain voxels use a four-stud grid. All flat ground ends at the same Y=0.
	-- Leave a slightly wider grid-aligned cutout for the existing ditch and bridge.
	local function ground(x1, x2, z1, z2, material)
		terrain:FillBlock(
			CFrame.new((x1 + x2) / 2, -6, (z1 + z2) / 2),
			Vector3.new(x2 - x1, 12, z2 - z1),
			material
		)
	end
	ground(-492, 68, -552, 352, Enum.Material.Grass)
	ground(88, 492, -552, 352, Enum.Material.Grass)
	ground(68, 88, -552, -60, Enum.Material.Grass)
	ground(68, 88, -8, 352, Enum.Material.Grass)
	-- Match the old ditch's exact non-voxel-aligned edge with narrow flush shoulders.
	-- The end strip keeps the last existing escape step connected to firm ground.
	for _, edge in
		{
			{ 67, 69, -58, -9 },
			{ 87, 89, -58, -9 },
			{ 68, 88, -61, -58 },
			{ 68, 88, -9, -6 },
		}
	do
		Scenery.part(
			root,
			"Flush ditch shoulder",
			Vector3.new(edge[2] - edge[1], 2, edge[4] - edge[3]),
			CFrame.new((edge[1] + edge[2]) / 2, -1.02, (edge[3] + edge[4]) / 2),
			ash,
			Enum.Material.Ground,
			true
		)
	end
	-- Keep churches, houses, roads and mines free of tall terrain decorations.
	-- These fills are level material changes, not raised platforms; none crosses the ditch.
	for _, area in
		{
			{ -96, 68, -84, 100 },
			{ 88, 144, -60, 84 },
			{ -292, 292, 8, 24 },
			{ -8, 8, -192, 132 },
			{ -144, -92, -152, -92 },
			{ -232, -204, -72, -24 },
			{ -72, -32, -76, -32 },
			{ 32, 68, -88, -44 },
			{ -96, -52, 24, 68 },
			{ 36, 80, -4, 40 },
			{ -76, -32, 56, 96 },
			{ 32, 76, 56, 96 },
			{ -116, -76, 128, 172 },
			{ 72, 116, 140, 180 },
			{ 292, 324, -108, -16 },
			{ 0, 56, 112, 128 },
			{ 32, 56, 108, 132 },
		}
	do
		ground(area[1], area[2], area[3], area[4], Enum.Material.Ground)
	end
end
local function group(parent, name)
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = name, parent
	return folder
end

local function piece(
	parent,
	name,
	x,
	y,
	z,
	width,
	height,
	depth,
	color,
	material,
	solid,
	pitch,
	yaw,
	roll,
	shape
)
	return Scenery.part(
		parent,
		name,
		Vector3.new(width, height, depth),
		CFrame.new(x, y, z) * CFrame.Angles(pitch or 0, yaw or 0, roll or 0),
		color or ash,
		material or Enum.Material.Cobblestone,
		solid,
		shape
	)
end

local function seam(parent, name, points, width, color, material)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		Scenery.part(
			parent,
			name,
			Vector3.new(width, width, (b - a).Magnitude + width),
			CFrame.lookAt((a + b) / 2, b),
			color,
			material or Enum.Material.Slate,
			false
		)
	end
end

local function lamp(parent, x, y, z, color, range)
	piece(parent, "Iron brazier", x, y - 0.25, z, 1.25, 0.35, 1.25, timber, Enum.Material.Metal)
	local flame = piece(parent, "Lamp ember", x, y, z, 0.62, 0.85, 0.62, color, Enum.Material.Neon)
	local point = Instance.new("PointLight")
	point.Color, point.Range, point.Brightness, point.Parent = color, range or 15, 2.4, flame
end

local function plaque(parent, x, y, z, title)
	local board = piece(parent, "Carved waymark", x, y, z, 8, 2, 0.26, slate, Enum.Material.Slate)
	local face = Instance.new("SurfaceGui")
	face.Face, face.SizingMode, face.PixelsPerStud =
		Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 45
	face.LightInfluence, face.MaxDistance, face.Parent = 0.5, 75, board
	local text = Instance.new("TextLabel")
	text.Size, text.BackgroundTransparency, text.TextScaled = UDim2.fromScale(1, 1), 1, true
	text.Text, text.Font, text.TextColor3, text.Parent =
		title, Enum.Font.Garamond, Color3.fromRGB(233, 216, 180), face
end

-- Angled voussoirs keep the opening visibly arched and the walking lane unobstructed.
local function arch(parent, name, x, z, radius, spring, depth, height)
	for _, side in { -1, 1 } do
		piece(parent, name .. " pier", x + side * radius, spring / 2, z, 2.8, spring, depth, slate, nil, true)
		piece(parent, "Pier footing", x + side * radius, 0.6, z, 3.4, 1.2, depth + 0.65, ash, nil, true)
	end
	local tangent = radius * math.pi / 12 + 0.12
	for i = 0, 12 do
		local angle = math.pi * i / 12
		local shade = if i % 3 == 1 then pale else ash
		piece(
			parent,
			if i == 6 then "Carved keystone" else "Arch stone",
			x + radius * math.cos(angle),
			spring + radius * math.sin(angle),
			z,
			tangent,
			height,
			depth,
			shade,
			nil,
			true,
			0,
			0,
			angle - math.pi / 2
		)
	end
end

-- Paves the route visually; the ground or bridge deck handles movement and raycasts.
local function paving(parent, a, b, width, seed)
	local random = Random.new(seed)
	local length = (b - a).Magnitude
	local columns = if width >= 10 then 3 else 2
	local rows = math.ceil(length / (if columns == 3 then 6.5 else 9))
	local stride = length / rows
	local tileWidth = width / columns
	local frame = CFrame.lookAt((a + b) / 2, b)
	local fill = math.max(0.16, a.Y - 0.03)
	Scenery.part(
		parent,
		"Compacted road bed",
		Vector3.new(width + 0.22, fill, length + 0.06),
		frame * CFrame.new(0, -0.04 - fill / 2, 0),
		earth,
		Enum.Material.Ground,
		false
	)
	for i = 1, rows do
		for col = 1, columns do
			local faded = random:NextNumber(0, 0.32)
			local offset = (i - 0.5) * stride - length / 2
			local across = (col - (columns + 1) / 2) * tileWidth
			local stagger = if col % 2 == 0 and i > 1 and i < rows then stride * 0.16 else 0
			Scenery.part(
				parent,
				"Old imperial flagstone",
				Vector3.new(tileWidth - 0.13, 0.12, stride - 0.14),
				frame
					* CFrame.new(across, 0, offset + stagger)
					* CFrame.Angles(0, random:NextNumber(-0.018, 0.018), 0),
				ash:Lerp(earth, faded),
				Enum.Material.Slate,
				false
			)
		end
	end
end

-- Lift a complete structure, including its interactive markers, without changing horizontal layout.
local function raiseParts(folder, height)
	for _, child in folder:GetDescendants() do
		if child:IsA("BasePart") then
			child.CFrame += Vector3.new(0, height, 0)
		end
	end
end

local function foundationAndStairs(parent, x, z, width, depth, front, stairWidth, rise, count)
	local foundationBottom = -4.2
	local foundationHeight = rise - foundationBottom
	piece(
		parent,
		"Raised church masonry foundation",
		x,
		foundationBottom + foundationHeight / 2,
		z,
		width,
		foundationHeight,
		depth,
		slate,
		Enum.Material.Cobblestone,
		true
	)
	-- Steps begin at the existing ground plane and finish at the doorway threshold.
	local run = 0.98
	for i = 1, count do
		local height = rise * i / count
		local stepZ = front + (count - i + 0.5) * run
		piece(
			parent,
			"Church entrance stair",
			x,
			height / 2,
			stepZ,
			stairWidth,
			height,
			run + 0.04,
			ash,
			Enum.Material.Slate,
			true
		)
		piece(
			parent,
			"Weathered stair nosing",
			x,
			height + 0.018,
			stepZ + run / 2 - 0.09,
			stairWidth,
			0.035,
			0.17,
			pale,
			Enum.Material.Slate,
			false
		)
	end
end

local function court(root, world)
	local ruins = group(root, "Castle of Origins")
	piece(ruins, "Castle courtyard floor", 0, 0.12, 6, 61, 0.22, 68, slate, Enum.Material.Slate, true)
	paving(ruins, Vector3.new(0, 0.62, 84), Vector3.new(0, 0.62, 6), 15, 72)
	arch(ruins, "Fallen great gate", 0, 36, 12, 11, 5, 3.2)
	plaque(ruins, 0, 23.5, 38.65, "CASTLE OF ORIGINS")
	for _, side in { -1, 1 } do
		local x = side * 24
		local height = if side < 0 then 37 else 30
		piece(ruins, "Gatehouse tower", x, height / 2, 36, 18, height, 17, slate, nil, true)
		piece(ruins, "Tower footing course", x, 1.45, 36, 19.4, 2.9, 18.3, ash, nil, true)
		piece(ruins, "Tower parapet course", x, height - 1.8, 36, 19.2, 1.2, 18.1, ash, nil, true)
		for i = 0, (if side < 0 then 3 else 2) do
			piece(
				ruins,
				"Broken battlement",
				x - 6.7 + i * 4.35,
				height + 1.15 - i % 2 * 0.5,
				43.5,
				2.8,
				3.3 - i % 2,
				2.35,
				ash,
				nil,
				true
			)
		end
		for i = 1, 3 do
			piece(
				ruins,
				"Narrow arrow slit",
				x + side * (i % 2 * 1.1),
				6.5 + i * 6,
				44.54,
				0.7,
				3.2,
				0.16,
				Color3.fromRGB(32, 35, 38),
				Enum.Material.Slate
			)
		end
		for course = 1, 9 do
			local t = (course % 2) * 1.75
			piece(
				ruins,
				"Raised ashlar course",
				x + side * (2.2 + t),
				2.3 + course * 2.6,
				44.58,
				4.1 + course % 3,
				1.5,
				0.52,
				ash:Lerp(slate, (course % 4) * 0.15),
				nil
			)
		end
		seam(ruins, "Jagged tower crack", {
			Vector3.new(x - side * 3.5, height - 1, 45.02),
			Vector3.new(x - side * 4.7, height - 7, 45.02),
			Vector3.new(x - side * 2.8, height - 11, 45.02),
			Vector3.new(x - side * 4.3, height - 15, 45.02),
			Vector3.new(x - side * 2.7, height - 21, 45.02),
		}, 0.23, Color3.fromRGB(29, 33, 36))
		local banner = piece(
			ruins,
			"Tattered gatehouse banner",
			x + side * 3.2,
			12.8,
			44.97,
			3,
			8.95,
			0.16,
			Color3.fromRGB(71, 44, 53),
			Enum.Material.Fabric,
			false,
			0,
			0,
			side * 0.09
		)
		piece(
			ruins,
			"Banner crossbar",
			banner.Position.X,
			17.3,
			44.96,
			4,
			0.22,
			0.35,
			gold,
			Enum.Material.Metal
		)
		piece(ruins, "Ruined nave wall", side * 30, 8, -3, 4.5, 16, 23, slate, nil, true)
		piece(ruins, "Ruined nave wall", side * 30, 12, -23, 4.5, 24, 16, ash, nil, true)
		for j = 1, 3 do
			local z = -8 - j * 6.4
			piece(ruins, "Nave buttress", side * 27.6, 5.6, z, 3.1, 11.2 + j, 2.5, pale, nil, true)
		end
		lamp(ruins, side * 9.2, 3, 30, Color3.fromRGB(255, 166, 88), 20)
		lamp(ruins, side * 9.2, 2.6, -3.5, rift, 22)
	end
	for _, side in { -1, 1 } do
		local x, z = side * 34.5, -28
		local height = if side < 0 then 25.5 else 32
		piece(
			ruins,
			"Round curtain-wall tower",
			x,
			height / 2,
			z,
			height,
			13.4,
			13.4,
			slate,
			nil,
			true,
			0,
			0,
			math.pi / 2,
			Enum.PartType.Cylinder
		)
		piece(
			ruins,
			"Round parapet collar",
			x,
			height - 0.55,
			z,
			1.3,
			14.25,
			14.25,
			ash,
			nil,
			true,
			0,
			0,
			math.pi / 2,
			Enum.PartType.Cylinder
		)
		for i = 0, 7 do
			if not (side < 0 and i % 3 == 2) then
				local a = i * math.pi / 4
				piece(
					ruins,
					"Round-tower battlement",
					x + math.cos(a) * 6.23,
					height + 0.9,
					z + math.sin(a) * 6.23,
					1.05,
					2.25,
					2.6,
					ash,
					nil,
					true,
					0,
					-a,
					0
				)
			end
		end
	end
	local church = OriginsChurch.build(ruins)
	Scenery.disk(church, "Split altar mosaic", Vector3.new(0, 0.62, 0), 14, 11, ash, Enum.Material.Slate)
	for i = 0, 11 do
		local rad = math.pi * i / 6
		piece(
			church,
			"Mosaic rim tessera",
			math.cos(rad) * 12,
			0.72,
			math.sin(rad) * 9.1,
			1.15,
			0.14,
			2.35,
			if i % 3 == 0 then gold else slate,
			Enum.Material.Slate,
			false,
			0,
			-rad,
			0
		)
	end
	piece(church, "Altar stone pedestal", 0, 1.9, 0, 8.5, 2.6, 5, slate, Enum.Material.Marble, true)
	-- Put the prompt and server raycast target in the aisle, not inside solid masonry.
	world.altar = piece(church, "Altar of Origins", 0, 2.8, 4.65, 1, 1, 1, slate, Enum.Material.Marble, false)
	world.altar.Transparency = 1
	piece(church, "Altar reliquary slab", 0, 3.32, -0.2, 11.3, 0.63, 6.45, pale, Enum.Material.Marble, true)
	seam(church, "Split mosaic", {
		Vector3.new(5, 0.77, 6),
		Vector3.new(3.8, 0.77, 4.7),
		Vector3.new(5.3, 0.77, 3.5),
		Vector3.new(4, 0.77, 2.2),
	}, 0.12, slate)
	for i = 1, 3 do
		local shard = piece(
			church,
			"Suspended altar shard",
			(i - 2) * 1.8,
			4.55 + (i % 2) * 0.55,
			-0.38,
			0.9,
			1.65 + (i % 2) * 0.5,
			0.88,
			rift:Lerp(pale, 0.2 * i),
			Enum.Material.Neon,
			false,
			0.22,
			0.63 * i,
			-0.28 + 0.22 * i
		)
		if i == 2 then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Parent = rift, 13, 1.05, shard
		end
	end
	plaque(church, 0, 2.27, 2.63, "ALTAR OF ORIGINS")
	-- Elevate the complete Gothic nave, including altar, statue, windows and prompt.
	raiseParts(church, 3.2)
	foundationAndStairs(ruins, 0, -6.8, 30.1, 46.4, 16.4, 9.1, 3.65, 10)
end

local function bridge(root)
	local works = group(root, "Old Sluice and Stone Bridge")
	local midpoint = (trench.west + trench.east) / 2
	local depth = trench.south - trench.north
	piece(
		works,
		"Sluice bed",
		midpoint,
		-trench.depth - 0.5,
		(trench.north + trench.south) / 2,
		18,
		1,
		depth + 0.1,
		earth,
		Enum.Material.Ground,
		true
	)
	for _, x in { trench.west + 0.4, trench.east - 0.4 } do
		piece(
			works,
			"Retaining stone",
			x,
			-3,
			(trench.north + trench.south) / 2,
			0.8,
			6,
			depth,
			slate,
			nil,
			true
		)
	end
	piece(works, "Sluice parapet", midpoint, -3, trench.north + 0.4, 18, 6, 0.8, ash, nil, true)
	local puddle = piece(
		works,
		"Stagnant water",
		midpoint - 3.4,
		-5.91,
		-47,
		6.3,
		0.1,
		13,
		Color3.fromRGB(48, 70, 66),
		Enum.Material.Glass
	)
	puddle.Transparency = 0.36
	for i = 1, 16 do
		local rise = i * 0.375
		piece(
			works,
			"Sluice escape step",
			midpoint,
			-6 + rise / 2,
			-27 + i * 1.1,
			6,
			rise,
			1.13,
			ash,
			nil,
			true
		)
	end
	piece(works, "Stone bridge deck", midpoint, -0.15, -35, 24, 0.74, 10, ash, nil, true)
	for _, side in { -1, 1 } do
		piece(works, "Bridge balustrade", midpoint, 1.37, -35 + side * 4.8, 23, 2.25, 0.7, slate, nil, true)
		for _, x in { 67, 88 } do
			piece(works, "Bridge newel", x, 1.55, -35 + side * 4.8, 1.4, 3.1, 1.25, pale, nil, true)
		end
		for i = 1, 7 do
			local theta = math.pi * i / 8
			piece(
				works,
				"Bridge arch stone",
				midpoint + math.cos(theta) * 8.2,
				-6.05 + math.sin(theta) * 4.8,
				-35 + side * 4.9,
				2.4,
				1.15,
				0.65,
				ash,
				nil,
				false,
				0,
				0,
				theta - math.pi / 2
			)
		end
	end
	paving(works, Vector3.new(43, 0.47, -35), Vector3.new(104, 0.47, -35), 7.5, 744)
end

local function townHouse(parent, name, x, z, vacant)
	local house = group(parent, name)
	local function add(label, dx, y, dz, w, h, d, tint, material, solid, roll)
		return piece(house, label, x + dx, y, z + dz, w, h, d, tint, material, solid, 0, 0, roll)
	end
	local plaster, plasterDark = Color3.fromRGB(133, 126, 107), Color3.fromRGB(103, 105, 96)
	add("House threshold", 0, 0.15, 0, 17.5, 0.28, 15, ash, nil, true)
	add("Stone rear wall", 0, 2.75, -7, 17, 5.5, 0.7, slate, nil, true)
	add("Plaster rear wall", 0, 8.3, -7, 17, 5.6, 0.65, plasterDark, Enum.Material.Plaster, true)
	for _, side in { -1, 1 } do
		add("Stone side wall", side * 8.2, 2.75, 0, 0.8, 5.5, 14, slate, nil, true)
		add("Plaster side wall", side * 8.2, 8.3, 0, 0.65, 5.6, 14, plaster, Enum.Material.Plaster, true)
		add("Stone door jamb", side * 5.4, 2.75, 7, 5.5, 5.5, 0.75, ash, nil, true)
		add("Front window reveal", side * 7, 8.35, 7, 2.4, 5.55, 0.65, plaster, Enum.Material.Plaster, true)
		add("Corner timber", side * 8.1, 8.32, 7.38, 0.47, 5.65, 0.38, timber, Enum.Material.Wood)
		add(
			"Diagonal timber brace",
			side * 5.9,
			8.27,
			7.39,
			0.42,
			5.8,
			0.36,
			timber,
			Enum.Material.Wood,
			false,
			side * 0.51
		)
		if not vacant or side < 0 then
			add(
				"Pitched slate roof",
				side * 4.26,
				12.68,
				0,
				10.35,
				0.6,
				15.2,
				Color3.fromRGB(58, 65, 67),
				Enum.Material.Slate,
				true,
				side * -0.40
			)
		end
	end
	add("Front gable panel", 0, 9.78, 7, 12.2, 2.87, 0.65, plaster, Enum.Material.Plaster, true)
	add("Front sill panel", 0, 6.2, 7, 12.2, 1.32, 0.65, plasterDark, Enum.Material.Plaster, true)
	add("Window divider", 0, 7.93, 7, 0.45, 2.4, 0.68, timber, Enum.Material.Wood, true)
	add("Door lintel", 0, 5.02, 7, 5.8, 0.8, 0.9, timber, Enum.Material.Wood, true)
	add("Upper floor", 1.7, 5.75, 0, 12.6, 0.44, 13.3, timber, Enum.Material.WoodPlanks, true)
	add("Stair landing", -6.1, 5.75, -5.4, 3.1, 0.44, 2.65, timber, Enum.Material.WoodPlanks, true)
	add("Loft handrail", -4.57, 6.9, 0.75, 0.28, 2, 9.55, timber, Enum.Material.Wood, true)
	for i = 1, 15 do
		local rise = i * 0.395
		add(
			"Loft staircase",
			-6.15,
			0.22 + rise - 0.12,
			5 - (i - 1) * 0.66,
			2.95,
			0.24,
			0.85,
			timber,
			Enum.Material.WoodPlanks,
			true
		)
	end
	for _, dx in { -2.75, 2.75 } do
		add("Window sill", dx, 7, 7.45, 4.75, 0.25, 0.65, timber, Enum.Material.Wood)
	end
	lamp(house, x + 1.8, 3, z + 5.9, Color3.fromRGB(255, 175, 96), 15)
end

local function chapel(root, world)
	local church = group(root, "Chapel of the Last Light and Graveyard")
	local x, z = -58, -17
	piece(church, "Chapel flagstone floor", x, 0.25, z, 21, 0.48, 27, ash, Enum.Material.Slate, true)
	arch(church, "Chapel entrance", x, z + 12.9, 5.1, 6.5, 2.7, 1.7)
	for _, side in { -1, 1 } do
		for i = 1, 3 do
			local wallZ = z + 9 - i * 7.2
			piece(
				church,
				"Broken chapel wall",
				x + side * 10.2,
				(5 + i * 1.1) / 2,
				wallZ,
				2,
				5 + i * 1.1,
				5.5,
				slate,
				nil,
				true
			)
		end
	end
	arch(church, "Shattered rose window", x, z - 13.2, 6.4, 10, 2.3, 2.1)
	piece(church, "Chapel altar", x, 1.65, z - 8.6, 6, 2.8, 3, pale, Enum.Material.Slate, true)
	lamp(church, x, 3.55, z - 8.7, Color3.fromRGB(251, 171, 89), 17)
	local inscription =
		piece(church, "Last Light memorial", x + 6.25, 1.7, z - 6, 1.3, 3.1, 0.65, pale, Enum.Material.Slate)
	table.insert(world.clues, {
		part = inscription,
		text = "We kept one light for the missing. The names on these stones belong to those still waiting for dawn.",
	})
	-- A raised tiled ruin, independent of its ground-level graveyard.
	for row = 0, 8 do
		for col = -3, 3 do
			piece(
				church,
				"Chapel stone flagstone",
				x + col * 2.92,
				0.52,
				z - 12 + row * 3,
				2.86,
				0.055,
				2.94,
				ash:Lerp(pale, 0.12 + (row + col) % 3 * 0.13),
				Enum.Material.Slate,
				false
			)
		end
	end
	raiseParts(church, 2.5)
	foundationAndStairs(church, x, z, 21.6, 27.4, z + 13.7, 8.0, 2.98, 8)
	for i = 1, 12 do
		local px = -80 + (i - 1) % 3 * 5.1
		local pz = -4 - math.floor((i - 1) / 3) * 5.3
		piece(
			church,
			"Grave mound",
			px,
			0.12,
			pz + 0.47,
			2.1,
			0.44,
			3.6,
			earth,
			Enum.Material.Ground,
			false,
			0,
			0,
			0,
			Enum.PartType.Ball
		)
		piece(
			church,
			"Weathered headstone",
			px,
			1.08,
			pz - 1.24,
			1.27,
			2.12 + i % 2 * 0.53,
			0.47,
			ash,
			Enum.Material.Slate,
			false,
			0.12 * (i % 2),
			i * 0.09,
			(i % 3 - 1) * 0.15
		)
	end
	paving(church, Vector3.new(-15, 0.55, 23), Vector3.new(-58, 0.55, 23), 6, 246)
	paving(church, Vector3.new(-58, 0.5, 23), Vector3.new(-58, 0.5, 5), 5.6, 269)
end

local function buildCavern(root, world)
	local cave = group(root, "Blackridge Cavern")
	local x, front = -117, -94
	local stone = Color3.fromRGB(61, 66, 70)
	for _, side in { -1, 1 } do
		piece(
			cave,
			"Blackridge wall",
			x + side * 21,
			10,
			front - 26,
			4,
			20,
			53,
			stone,
			Enum.Material.Rock,
			true
		)
		piece(
			cave,
			"Cavern entrance cliff",
			x + side * 16.5,
			10,
			front - 0.6,
			12,
			20,
			4,
			slate,
			Enum.Material.Rock,
			true
		)
		for i = 1, 5 do
			piece(
				cave,
				"Weathered mountainside",
				x + side * (21.5 + (i % 2) * 2.6),
				9 + i % 3,
				front - 3 - i * 9.2,
				15 + i * 1.7,
				27 + i * 1.9,
				19 + i % 3 * 4,
				stone:Lerp(ash, i * 0.06),
				Enum.Material.Rock,
				false,
				0.15,
				side * i * 0.37,
				side * 0.26,
				Enum.PartType.Ball
			)
		end
	end
	piece(cave, "Rock canopy", x, 21, front - 26, 46, 4, 53, stone, Enum.Material.Rock, true)
	for i = 1, 7 do
		piece(
			cave,
			"Broken ridge",
			x - 27 + i * 6.4,
			18 + (i % 3) * 2,
			front - 19 - (i % 3) * 8,
			24,
			25 + i % 3 * 4,
			34 + i % 2 * 5,
			stone:Lerp(ash, 0.1 + (i % 3) * 0.08),
			Enum.Material.Rock,
			false,
			i * 0.12,
			i * 0.31,
			i * 0.075,
			Enum.PartType.Ball
		)
	end
	piece(cave, "Blackridge end wall", x, 10, front - 53, 44, 20, 3, slate, Enum.Material.Rock, true)
	piece(
		cave,
		"Cavern floor",
		x,
		0.13,
		front - 25,
		36,
		0.21,
		51,
		Color3.fromRGB(73, 67, 61),
		Enum.Material.Slate,
		true
	)
	for i = 1, 4 do
		local side = if i % 2 == 0 then 1 else -1
		local cx, cz = x + side * (8.8 + i * 1.9), front - i * 10.1
		piece(
			cave,
			"Collapsed rock",
			cx,
			1.5,
			cz,
			7,
			4.2,
			6.5,
			ash,
			Enum.Material.Rock,
			false,
			0.28,
			i * 0.7,
			0.12,
			Enum.PartType.Ball
		)
		lamp(cave, cx - side * 2.1, 2.2, cz + 1.8, if i == 4 then rift else Color3.fromRGB(204, 143, 92), 18)
	end
	local tablet = piece(
		cave,
		"Blackridge survey tablet",
		x + 3.5,
		1.65,
		front - 46,
		2.4,
		3.1,
		0.54,
		pale,
		Enum.Material.Slate
	)
	table.insert(world.clues, {
		part = tablet,
		text = "The western survey ends here. The fault in the rock runs toward the First Fracture. We heard the stone move after sunset.",
	})
	plaque(cave, x, 8.5, front + 0.2, "BLACKRIDGE CAVERN")
	paving(cave, Vector3.new(-76, 0.4, -73), Vector3.new(x, 0.4, front + 4), 5.2, 19)
end

local function market(root, world)
	local street = group(root, "Lantern Market")
	townHouse(street, "Mara's two-story house", 54, 52, false)
	townHouse(street, "Abandoned two-story watch house", 112, -46, true)
	paving(street, Vector3.new(4, 0.46, 48), Vector3.new(44, 0.46, 48), 7.2, 881)
	local name, x, z = "Mara the Wayfarer", 37, 42
	for _, dx in { -4.25, 4.25 } do
		for _, dz in { -2.5, 2.5 } do
			piece(
				street,
				"Market stall post",
				x + dx,
				2.9,
				z + dz,
				0.35,
				5.8,
				0.35,
				timber,
				Enum.Material.Wood,
				true
			)
		end
	end
	for i = 0, 3 do
		piece(
			street,
			"Patched market awning",
			x - 3.5 + i * 2.3,
			5.83,
			z,
			2.36,
			0.19,
			6.2,
			if i % 2 == 0 then Color3.fromRGB(111, 87, 59) else Color3.fromRGB(91, 68, 61),
			Enum.Material.Fabric,
			false,
			-0.08
		)
	end
	piece(
		street,
		"Merchant counter",
		x,
		1.38,
		z + 1.45,
		5.1,
		2.65,
		1.65,
		timber,
		Enum.Material.WoodPlanks,
		true
	)
	piece(street, "Trade table edge", x, 2.68, z + 1.45, 5.5, 0.28, 1.9, ash, Enum.Material.WoodPlanks, true)
	lamp(street, x - 3.4, 3.75, z + 2.5, Color3.fromRGB(255, 188, 108), 18)
	local merchant = Instance.new("Model")
	merchant.Name, merchant.Parent = name, street
	local wool = Color3.fromRGB(73, 76, 98)
	piece(merchant, "Traveler coat", x, 2.19, z - 0.15, 1.68, 2.15, 0.72, wool, Enum.Material.Fabric)
	local face = piece(
		merchant,
		"Face",
		x,
		3.67,
		z - 0.06,
		1.03,
		1.12,
		0.98,
		Color3.fromRGB(180, 133, 99),
		Enum.Material.SmoothPlastic,
		false,
		0,
		0,
		0,
		Enum.PartType.Ball
	)
	local hood = piece(
		merchant,
		"Wayfarer hood",
		x,
		4,
		z - 0.33,
		1.3,
		1.08,
		0.97,
		wool,
		Enum.Material.Fabric,
		false,
		0,
		0,
		0,
		Enum.PartType.Ball
	)
	if RunService:IsRunning() then
		local movement = TweenInfo.new(3.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		for _, part in { face, hood } do
			TweenService:Create(part, movement, { CFrame = part.CFrame * CFrame.Angles(0.045, 0.11, -0.045) })
				:Play()
		end
	end
	for _, side in { -1, 1 } do
		piece(
			merchant,
			"Boot",
			x + side * 0.36,
			0.62,
			z - 0.1,
			0.58,
			1.24,
			0.76,
			timber,
			Enum.Material.Leather
		)
		piece(
			merchant,
			"Coat sleeve",
			x + side * 0.99,
			2.14,
			z + 0.14,
			0.53,
			1.65,
			0.52,
			wool,
			Enum.Material.Fabric,
			false,
			-0.33
		)
	end
	world.merchant = piece(root, name, x, 3.05, z + 3.5, 1.25, 1, 0.5, timber, Enum.Material.Wood)
	world.merchant.Transparency = 1
	plaque(street, x, 4.97, z + 2.8, "MARA'S PROVISIONS")
	local cart = group(street, "Wayfarer supply cart")
	local cx, cz = 21, 67
	piece(cart, "Timber cart bed", cx, 1.45, cz, 4.4, 0.45, 6, timber, Enum.Material.WoodPlanks, true)
	for _, dx in { -2.3, 2.3 } do
		piece(
			cart,
			"Cart sideboard",
			cx + dx * 0.86,
			2.14,
			cz,
			0.31,
			1.14,
			5.8,
			timber,
			Enum.Material.WoodPlanks
		)
		local wheel = piece(
			cart,
			"Iron-bound cart wheel",
			cx + dx,
			1.4,
			cz + 0.35,
			0.28,
			2.65,
			2.65,
			slate,
			Enum.Material.Metal,
			false,
			0,
			0,
			0,
			Enum.PartType.Cylinder
		)
		piece(
			cart,
			"Oak wheel hub",
			wheel.Position.X,
			wheel.Position.Y,
			wheel.Position.Z,
			0.43,
			2.2,
			2.2,
			timber,
			Enum.Material.WoodPlanks,
			false,
			0,
			0,
			0,
			Enum.PartType.Cylinder
		)
		piece(
			cart,
			"Cart drawbar",
			cx + dx * 0.64,
			1.55,
			cz + 4.15,
			0.27,
			0.3,
			3.6,
			timber,
			Enum.Material.Wood,
			false,
			-0.1
		)
	end
	for i = 1, 2 do
		piece(
			cart,
			"Supply crate",
			cx + i * 1.42 - 2.13,
			2.17,
			cz - 1.31,
			1.26,
			1,
			1.49,
			Color3.fromRGB(113, 84, 59),
			Enum.Material.WoodPlanks
		)
	end
end

function Hollow.build(world)
	local root = world.root
	court(root, world)
	market(root, world)
	chapel(root, world)
	bridge(root)
	buildCavern(root, world)
end
return Hollow
