local Scenery = require(script.Parent.Scenery)
local OriginsChurch = require(script.Parent.OriginsChurch)
local Sanctuary = require(script.Parent.OriginsSanctuary)
local HollowPlan = require(script.Parent.HollowPlan)
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Hollow = {}
Hollow.Arrival = Vector3.new(HollowPlan.ChurchX, 4.5, HollowPlan.ChurchZ + 58)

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
	-- Remote Sylvaris terrain only; no 10,000-stud connecting slab.
	ground(-504, -284, -10160, -9904, Enum.Material.Grass)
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
	paving(ruins, Vector3.new(0, 0.40, 84), Vector3.new(0, 0.40, 37.2), 15, 72)
	local churchOffset = Vector3.new(HollowPlan.ChurchX, 0, HollowPlan.ChurchZ)
	local church = OriginsChurch.build(ruins, churchOffset)
	local sanctuary = group(church, "Awakening sanctuary")
	Scenery.disk(sanctuary, "Split altar mosaic", Vector3.new(0, 0.62, 0), 14, 11, ash, Enum.Material.Slate)
	for i = 0, 11 do
		local rad = math.pi * i / 6
		piece(
			sanctuary,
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
	piece(sanctuary, "Altar stone pedestal", 0, 1.9, 0, 8.5, 2.6, 5, slate, Enum.Material.Marble, true)
	-- Put the prompt and server raycast target in the aisle, not inside solid masonry.
	world.altar =
		piece(sanctuary, "Altar of Origins", 0, 2.8, 4.65, 1, 1, 1, slate, Enum.Material.Marble, false)
	world.altar.Transparency = 1
	piece(
		sanctuary,
		"Altar reliquary slab",
		0,
		3.32,
		-0.2,
		11.3,
		0.63,
		6.45,
		pale,
		Enum.Material.Marble,
		true
	)
	seam(sanctuary, "Split mosaic", {
		Vector3.new(5, 0.77, 6),
		Vector3.new(3.8, 0.77, 4.7),
		Vector3.new(5.3, 0.77, 3.5),
		Vector3.new(4, 0.77, 2.2),
	}, 0.12, slate)
	for i = 1, 3 do
		local shard = piece(
			sanctuary,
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
	plaque(sanctuary, 0, 2.27, 2.63, "ALTAR OF ORIGINS")
	-- Elevate the complete Gothic nave, including altar, statue, windows and prompt.
	-- Relocate the whole altar composition and its non-colliding trigger.
	for _, child in sanctuary:GetDescendants() do
		if child:IsA("BasePart") then
			child.CFrame += Vector3.new(0, 2.4, -38)
		end
	end
	raiseParts(church, 5.2)
	Sanctuary.terrace(ruins)
	Sanctuary.garden(ruins)
	Sanctuary.enclosure(ruins)
	-- Move every part, including the existing altar interaction reference,
	-- nave, terrace, garden, enclosure and the processional paving together.
	for _, child in ruins:GetDescendants() do
		if child:IsA("BasePart") then
			child.CFrame += churchOffset
		end
	end
	ruins:SetAttribute("ChurchPrecinctRevision", "18.2.4")
	print("[Origins18.2.4] Church relocated", churchOffset, "altar", world.altar.Position)
	print("[Origins17.4] level village grade and complete churchyard enclosure generated")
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

-- Last Light Cemetery: separate from the chapel interior and Blackridge Cavern.
local function cemetery(parent)
	local yard = group(parent, "Last Light Cemetery")
	local metal = Color3.fromRGB(48, 52, 54)
	local moss = Color3.fromRGB(77, 97, 58)
	local function at(name, x, y, z, w, h, d, tint, mat, solid, roll)
		return piece(yard, name, x, y, z, w, h, d, tint, mat, solid, 0, 0, roll)
	end
	local function fence(a, b)
		local len = (b - a).Magnitude
		local frame = CFrame.lookAt((a + b) / 2, b)
		local function rail(name, y, w, h, tint, mat)
			Scenery.part(yard, name, Vector3.new(w, h, len), frame * CFrame.new(0, y, 0), tint, mat, true)
		end
		rail("Cemetery stone boundary", 0.85, 1.25, 1.7, slate, Enum.Material.Cobblestone)
		rail("Cemetery coping", 1.8, 1.6, 0.25, pale, Enum.Material.Limestone)
		for _, y in { 2.35, 4.75 } do
			rail("Wrought iron horizontal rail", y, 0.19, 0.24, metal, Enum.Material.Metal)
		end
		local count = math.ceil(len / 1.05)
		for i = 0, count do
			local pos = a:Lerp(b, i / count)
			at("Iron cemetery picket", pos.X, 3.65, pos.Z, 0.18, 3.55, 0.18, metal, Enum.Material.Metal, true)
			at(
				"Iron spear finial",
				pos.X,
				5.48,
				pos.Z,
				0.38,
				0.38,
				0.26,
				metal,
				Enum.Material.Metal,
				false,
				math.pi / 4
			)
		end
		local bays = math.ceil(len / 12)
		for i = 0, bays do
			local pos = a:Lerp(b, i / bays)
			at(
				"Cemetery masonry pier",
				pos.X,
				2.85,
				pos.Z,
				1.65,
				5.7,
				1.65,
				ash,
				Enum.Material.Cobblestone,
				true
			)
			at("Pier cap", pos.X, 5.85, pos.Z, 2, 0.35, 2, pale, Enum.Material.Limestone, true)
		end
	end
	local function point(x, z)
		return Vector3.new(x, 0, z)
	end
	fence(point(-106, 5), point(-106, -48))
	fence(point(-106, -48), point(-72, -48))
	fence(point(-72, -48), point(-72, 5))
	fence(point(-106, 5), point(-95, 5))
	fence(point(-83, 5), point(-72, 5))
	-- Gate faces the western arterial road, not the cavern.
	arch(yard, "Last Light cemetery arch", -89, 5, 5.7, 7.5, 2.1, 1.35)
	plaque(yard, -89, 13.05, 6.15, "LAST LIGHT CEMETERY")
	for _, side in { -1, 1 } do
		local x = -89 + side * 5.7
		at("Gate lantern mounting bracket", x, 4.9, 6.1, 0.3, 0.22, 1.35, timber, Enum.Material.Metal, false)
		lamp(yard, x, 4.85, 6.85, Color3.fromRGB(255, 184, 100), 15)
		for j = 0, 5 do
			local z = 3.7 - j * 0.75
			at("Open iron gate leaf", x, 2.8, z, 0.18, 5.1, 0.19, metal, Enum.Material.Metal, true)
			at("Gate spear", x, 5.45, z, 0.28, 0.4, 0.28, metal, Enum.Material.Metal, false, math.pi / 4)
		end
		for _, y in { 0.65, 4.5 } do
			at("Open gate rail", x, y, 1.82, 0.23, 0.24, 4.3, metal, Enum.Material.Metal, true)
		end
	end
	-- Rows flank a six-stud central walkway; every plot has an exposed masonry base.
	for _, side in { -1, 1 } do
		for row = 1, 4 do
			local x = if side < 0 then -98 else -78
			local z = -4 - (row - 1) * 8
			at("Grave masonry footing", x, 0.30, z, 3.8, 0.7, 5.8, slate, Enum.Material.Cobblestone, true)
			at("Raised grave slab", x, 0.89, z, 3.65, 0.5, 4.9, ash, Enum.Material.Slate, true)
			local headZ = z - 2.2
			if row % 2 == 0 then
				at(
					"Stone cross upright",
					x,
					2.55,
					headZ,
					0.58,
					3.1,
					0.56,
					pale,
					Enum.Material.Limestone,
					true
				)
				at("Stone cross arms", x, 3.08, headZ, 2.15, 0.54, 0.56, pale, Enum.Material.Limestone, true)
			else
				at("Weathered headstone", x, 2.2, headZ, 2.0, 2.4, 0.65, ash, Enum.Material.Slate, true)
				at("Headstone crown", x, 3.43, headZ, 1.45, 0.4, 0.65, pale, Enum.Material.Limestone, false)
				local marker = at(
					"Grave inscription",
					x,
					2.2,
					headZ + 0.36,
					1.65,
					0.75,
					0.12,
					slate,
					Enum.Material.Slate,
					false
				)
				local face = Instance.new("SurfaceGui")
				face.Face, face.SizingMode, face.PixelsPerStud =
					Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 45
				face.LightInfluence, face.MaxDistance, face.Parent = 0.5, 35, marker
				local lettering = Instance.new("TextLabel")
				lettering.Size, lettering.BackgroundTransparency, lettering.TextScaled =
					UDim2.fromScale(1, 1), 1, true
				lettering.Text, lettering.Font, lettering.TextColor3, lettering.Parent =
					"R.I.P.", Enum.Font.Garamond, pale, face
			end
			if row % 2 == 1 then
				at(
					"Moss at grave foot",
					x + 1.48,
					1.18,
					z + 1.6,
					0.56,
					0.10,
					0.75,
					moss,
					Enum.Material.Grass,
					false
				)
			end
		end
	end
	-- Sealed memorial mausoleum; no new crypt quest or teleport interaction.
	at("Mausoleum plinth", -89, 0.6, -41, 13, 1.2, 10, slate, Enum.Material.Cobblestone, true)
	at("Mausoleum body", -89, 5.3, -41.8, 11, 8.2, 7.0, ash, Enum.Material.Limestone, true)
	at("Sealed crypt door", -89, 4.25, -38.25, 4.1, 6.1, 0.24, slate, Enum.Material.Slate, true)
	for _, side in { -1, 1 } do
		at(
			"Mausoleum pilaster",
			-89 + side * 4.3,
			5.15,
			-37.95,
			1.1,
			7.9,
			1.05,
			pale,
			Enum.Material.Limestone,
			true
		)
	end
	for i = 1, 3 do
		at(
			"Mausoleum cornice",
			-89,
			9.45 + i * 0.28,
			-41.8,
			12.2 + i * 0.35,
			0.3,
			8.4 + i * 0.25,
			pale,
			Enum.Material.Limestone,
			true
		)
		local h = i * 0.4
		at("Crypt stair", -89, h / 2, -35.9 + (3 - i) * 0.75, 5.5, h, 0.82, ash, Enum.Material.Slate, true)
	end
	at("Mausoleum cross upright", -89, 10.9, -37.65, 0.38, 2.25, 0.38, pale, Enum.Material.Limestone, false)
	at("Mausoleum cross arms", -89, 11.15, -37.65, 1.55, 0.36, 0.38, pale, Enum.Material.Limestone, false)
	for _, side in { -1, 1 } do
		for _, z in { -9, -29 } do
			local x = -89 + side * 4.4
			at("Memorial lamp pedestal", x, 1.05, z, 1.15, 2.1, 1.15, slate, Enum.Material.Cobblestone, true)
			lamp(yard, x, 2.46, z, Color3.fromRGB(255, 184, 100), 13)
		end
		Scenery.tree(yard, Vector3.new(-89 + side * 13.3, 0, -34), 0.62, 1)
	end
	paving(yard, Vector3.new(-89, 0.48, 10), Vector3.new(-89, 0.48, -34), 6, 1775)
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

	cemetery(root)
	paving(church, Vector3.new(0, 0.55, 54), Vector3.new(-58, 0.55, 54), 6, 246)
	paving(church, Vector3.new(-58, 0.5, 54), Vector3.new(-58, 0.5, 5), 5.6, 269)
end

local function buildCavern(root, world)
	local cave = group(root, "Blackridge Cavern")
	local x, front = -117, -94
	local rock = Color3.fromRGB(67, 70, 74)
	-- Low, continuous solid stone floor; all mine details are above this datum.
	piece(cave, "Blackridge packed floor", x, 0.15, -119.5, 32, 0.60, 55, earth, Enum.Material.Slate, true)
	for i = 0, 3 do
		local z = front - i * 13
		for _, side in { -1, 1 } do
			local px = x + side * 10.6
			piece(cave, "Mine timber post", px, 5.45, z, 1.15, 10.0, 1.15, timber, Enum.Material.Wood, true)
			piece(
				cave,
				"Timber stone footing",
				px,
				0.55,
				z,
				1.7,
				0.9,
				1.7,
				slate,
				Enum.Material.Cobblestone,
				true
			)
			seam(
				cave,
				"Timber knee brace",
				{ Vector3.new(px, 7.2, z), Vector3.new(x + side * 7.8, 10.2, z) },
				0.72,
				timber,
				Enum.Material.Wood
			)
			piece(
				cave,
				"Iron bolt plate",
				px,
				9.9,
				z + 0.62,
				0.85,
				0.85,
				0.12,
				rock,
				Enum.Material.Metal,
				false
			)
			piece(
				cave,
				"Support lantern shelf",
				px - side * 0.75,
				5.1,
				z + 0.25,
				1.35,
				0.22,
				0.95,
				timber,
				Enum.Material.Wood,
				false
			)
			if i % 2 == 0 or side == 1 then
				lamp(cave, px - side * 0.75, 5.48, z + 0.25, Color3.fromRGB(249, 176, 99), 19)
			end
		end
		piece(cave, "Mine overhead beam", x, 10.45, z, 22.5, 1.2, 1.35, timber, Enum.Material.Wood, true)
	end
	for i = 0, 8 do
		piece(
			cave,
			"Entrance boardwalk plank",
			x,
			0.48,
			front + 4 - i * 0.9,
			15,
			0.24,
			0.86,
			timber,
			Enum.Material.WoodPlanks,
			true
		)
	end
	-- Decorative rails run to the west of the clear central walking route.
	for i = 0, 24 do
		piece(
			cave,
			"Track sleeper",
			x - 5,
			0.49,
			front + 5 - i * 2.0,
			4.3,
			0.15,
			0.44,
			timber,
			Enum.Material.Wood,
			false
		)
	end
	for _, side in { -1, 1 } do
		piece(
			cave,
			"Mine rail",
			x - 5 + side * 1.35,
			0.64,
			front - 19,
			0.16,
			0.16,
			49,
			rock,
			Enum.Material.Metal,
			false
		)
	end
	local cartX, cartZ = x - 5, front - 12
	piece(cave, "Abandoned minecart bed", cartX, 1.32, cartZ, 3.3, 0.35, 4.3, rock, Enum.Material.Metal, true)
	for _, side in { -1, 1 } do
		piece(
			cave,
			"Minecart side",
			cartX + side * 1.53,
			2.05,
			cartZ,
			0.24,
			1.45,
			4.3,
			rock,
			Enum.Material.Metal,
			true
		)
		piece(
			cave,
			"Minecart end",
			cartX,
			2.05,
			cartZ + side * 2.02,
			3.3,
			1.45,
			0.24,
			rock,
			Enum.Material.Metal,
			true
		)
		for _, dz in { -1.35, 1.35 } do
			piece(
				cave,
				"Minecart wheel",
				cartX + side * 1.58,
				0.93,
				cartZ + dz,
				0.32,
				1.12,
				1.12,
				slate,
				Enum.Material.Metal,
				false,
				0,
				0,
				0,
				Enum.PartType.Cylinder
			)
		end
	end
	for i = 1, 6 do
		piece(
			cave,
			"Decorative cart rock",
			cartX + (i % 2 - 0.5) * 1.25,
			1.85,
			cartZ - 1.2 + math.floor((i - 1) / 2) * 1.1,
			1.15,
			0.85,
			1.15,
			rock,
			Enum.Material.Rock,
			false,
			0.17 * i,
			0.24 * i,
			0.15
		)
	end
	for _, side in { -1, 1 } do
		for i = 1, 3 do
			local z = front - 6 - i * 12
			local px = x + side * 11.8
			piece(
				cave,
				"Rock outcrop",
				px,
				1.5,
				z,
				4,
				3.1,
				5,
				rock,
				Enum.Material.Rock,
				true,
				0.13,
				side * i * 0.3,
				side * 0.19
			)
			for j = 1, 3 do
				piece(
					cave,
					"Inert violet crystal",
					px - side * 1.8,
					1.0 + j * 0.38,
					z + j * 0.55,
					0.58,
					1.3 + j * 0.45,
					0.58,
					Color3.fromRGB(160, 99, 220),
					Enum.Material.Neon,
					false,
					0.15 * j,
					0.3 * j,
					side * 0.24
				)
			end
		end
	end
	for _, side in { -1, 1 } do
		local px = x + side * 12.6
		piece(
			cave,
			"Mining supply crate",
			px,
			0.95,
			front + 2,
			2.0,
			1.6,
			2.0,
			timber,
			Enum.Material.WoodPlanks,
			true
		)
		for _, angle in { -0.75, 0.75 } do
			piece(
				cave,
				"Crate diagonal",
				px,
				0.95,
				front + 3.02,
				0.18,
				2.0,
				0.12,
				pale,
				Enum.Material.Wood,
				false,
				0,
				0,
				angle
			)
		end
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
	plaque(cave, x, 11.0, front + 0.75, "BLACKRIDGE CAVERN")
end

-- Generate a localized voxel rock ridge after site grading, not a rectangular Part shell.
-- The lower terrain and all other regions remain untouched.
function Hollow.finishBlackridge()
	local terrain = workspace.Terrain
	local x1, x2, z1, z2 = -156, -80, -164, -84
	local top = 40
	local region = Region3.new(Vector3.new(x1, 0, z1), Vector3.new(x2, top, z2))
	local materials, occupancy = terrain:ReadVoxels(region, 4)
	for ix = 1, (x2 - x1) / 4 do
		local x = x1 + (ix - 0.5) * 4
		for iz = 1, (z2 - z1) / 4 do
			local z = z1 + (iz - 0.5) * 4
			local dx, dz = x + 117, z + 125
			local radius = (dx / 34) ^ 2 + (dz / 40) ^ 2
			local ridge = math.max(0, 1 - radius)
			local height = 32 * ridge ^ 0.68 + math.noise(x * 0.075, z * 0.075, 17.5) * 5 * ridge
			local tunnelWidth = 15 + math.noise(z * 0.09, 13.7) * 2
			local tunnelRoof = 16 + math.noise(z * 0.08, 19.3) * 2
			for iy = 1, top / 4 do
				local y = (iy - 0.5) * 4
				local outer = math.clamp((height - y) / 4 + 0.5, 0, 1)
				if radius >= 1 then
					outer = 0
				end
				-- Carve the chamber through the south face. The middle 18 studs
				-- have a tall unobstructed ceiling and the survey tablet remains reachable.
				if z >= -148 then
					local inner = (dx / tunnelWidth) ^ 2 + (y / tunnelRoof) ^ 2
					if inner < 1 then
						outer = 0
					end
				end
				if outer > 0 then
					materials[ix][iy][iz] = Enum.Material.Rock
					occupancy[ix][iy][iz] = outer
				elseif iy > 1 or (z >= -148 and math.abs(dx) < 15 and z <= -92) then
					materials[ix][iy][iz] = Enum.Material.Air
					occupancy[ix][iy][iz] = 0
				end
			end
		end
	end
	terrain:WriteVoxels(region, 4, materials, occupancy)
	print("[Origins17.5] Blackridge terrain ridge and independent Last Light Cemetery generated")
end

local function market(root, world)
	local street = group(root, "Lantern Market")
	townHouse(street, "Mara's two-story house", 62, 57, false)
	townHouse(street, "Abandoned two-story watch house", 112, -46, true)
	paving(street, Vector3.new(0, 0.46, 54), Vector3.new(37, 0.46, 54), 7.2, 881)
	paving(street, Vector3.new(37, 0.46, 54), Vector3.new(37, 0.46, 47), 6, 882)
	local name, x, z = "Mara the Wayfarer", 37, 42
	piece(
		street,
		"Market masonry foundation",
		x,
		0.18,
		z,
		10.6,
		0.84,
		8,
		slate,
		Enum.Material.Cobblestone,
		true
	)
	piece(street, "Market entry stair", x, 0.18, z + 4.55, 7, 0.36, 1.25, ash, Enum.Material.Slate, true)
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
	piece(merchant, "Traveler coat", x, 2.79, z - 0.15, 1.68, 2.15, 0.72, wool, Enum.Material.Fabric)
	local face = piece(
		merchant,
		"Face",
		x,
		4.27,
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
		4.6,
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
			1.22,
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
			2.74,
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
	world.merchant = piece(root, name, x, 3.65, z + 3.5, 1.25, 1, 0.5, timber, Enum.Material.Wood)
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
