-- C7: real underground spaces, below the accepted C6 surface.
-- Coordinates are world-space: +Z south, grade Y=0, basement floor Y=-14.
local Kit = {}
local FLOOR = -14
local stone = Color3.fromRGB(110, 106, 98)
local trim = Color3.fromRGB(151, 143, 128)
local oak = Color3.fromRGB(91, 65, 45)
local iron = Color3.fromRGB(62, 61, 58)
local grass = Color3.fromRGB(106, 128, 93)
-- Each shaft descends from its surface end to its basement end.
local shafts = {
	{ name = "Military stair", x1 = -82, z1 = 8, x2 = -51.2, z2 = 8 },
	{ name = "Supply stair", x1 = 82, z1 = 8, x2 = 51.2, z2 = 8 },
	{ name = "Citadel secure stair", x1 = 80, z1 = -40, x2 = 49.2, z2 = -40 },
	{ name = "Northern escape stair", x1 = 0, z1 = -151, x2 = 0, z2 = -120.2 },
}
local chambers = {
	{ name = "Cross corridor", x1 = -51.2, x2 = 51.2, z1 = 4, z2 = 12 },
	{ name = "Main north corridor", x1 = -4, x2 = 4, z1 = -120.2, z2 = 4 },
	{ name = "Treasury approach", x1 = 4, x2 = 49.2, z1 = -44, z2 = -36 },
	{ name = "Royal treasury", x1 = 12, x2 = 44, z1 = -66, z2 = -44 },
	{ name = "Prison and guard station", x1 = -43, x2 = -15, z1 = -26, z2 = 4 },
	{ name = "Emergency provision cellar", x1 = 15, x2 = 43, z1 = 12, z2 = 38 },
}
local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local function part(parent, name, cf, size, color, material, solid)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function box(parent, name, x, y, z, w, h, d, color, material, solid)
	return part(parent, name, CFrame.new(x, y, z), Vector3.new(w, h, d), color, material, solid)
end
local function bounds(s)
	local eastWest = s.z1 == s.z2
	return {
		x1 = math.min(s.x1, s.x2) - (if eastWest then 0 else 3),
		x2 = math.max(s.x1, s.x2) + (if eastWest then 0 else 3),
		z1 = math.min(s.z1, s.z2) - (if eastWest then 3 else 0),
		z2 = math.max(s.z1, s.z2) + (if eastWest then 3 else 0),
	}
end
local function contains(r, x, z)
	return x > r.x1 and x < r.x2 and z > r.z1 and z < r.z2
end
local function axes(rects)
	local xs, zs = {}, {}
	local seenX, seenZ = {}, {}
	for _, r in rects do
		for _, x in { r.x1, r.x2 } do
			if not seenX[x] then
				seenX[x] = true
				table.insert(xs, x)
			end
		end
		for _, z in { r.z1, r.z2 } do
			if not seenZ[z] then
				seenZ[z] = true
				table.insert(zs, z)
			end
		end
	end
	table.sort(xs)
	table.sort(zs)
	return xs, zs
end
local function shaftAt(x, z)
	for _, s in shafts do
		if contains(bounds(s), x, z) then
			return true
		end
	end
	return false
end
-- Replace only the C6 meadow in the new preview. All accepted surface geometry stays in place.
function Kit.surface(parent)
	local region = { x1 = -132, x2 = 132, z1 = -160, z2 = 129 }
	local rects = { region }
	for _, s in shafts do
		table.insert(rects, bounds(s))
	end
	local xs, zs = axes(rects)
	for i = 1, #xs - 1 do
		for j = 1, #zs - 1 do
			local x, z = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2
			if not shaftAt(x, z) then
				box(
					parent,
					"Meadow above cellar",
					x,
					-1,
					z,
					xs[i + 1] - xs[i],
					2,
					zs[j + 1] - zs[j],
					grass,
					Enum.Material.Grass,
					true
				)
			end
		end
	end
end
local function lamp(parent, x, y, z)
	local p = box(parent, "Iron lantern", x, y, z, 0.45, 0.7, 0.45, iron, Enum.Material.Metal, false)
	local glow = box(
		parent,
		"Warm lantern glass",
		x,
		y,
		z,
		0.34,
		0.48,
		0.34,
		Color3.fromRGB(244, 183, 89),
		Enum.Material.Neon,
		false
	)
	local light = Instance.new("PointLight")
	light.Color = glow.Color
	light.Range = 22
	light.Brightness = 2.1
	light.Shadows = true
	light.Parent = p
end
local function masonryWall(parent, x1, z1, x2, z2, top)
	local dx, dz = x2 - x1, z2 - z1
	local length = math.sqrt(dx * dx + dz * dz)
	local height = top - FLOOR
	local frame = CFrame.fromMatrix(
		Vector3.new((x1 + x2) / 2, FLOOR, (z1 + z2) / 2),
		Vector3.new(dx / length, 0, dz / length),
		Vector3.yAxis
	)
	part(
		parent,
		"Load-bearing stone core",
		frame * CFrame.new(0, height / 2, 0),
		Vector3.new(length, height, 0.8),
		stone,
		Enum.Material.Limestone,
		true
	)
	local rows = math.ceil(height / 1.6)
	local count = math.max(1, math.ceil(length / 3.2))
	for row = 1, rows do
		local pitch = length / count
		local edges = { -length / 2 }
		for k = 1, count - 1 do
			table.insert(edges, -length / 2 + (k - (row % 2) * 0.5) * pitch)
		end
		table.insert(edges, length / 2)
		for k = 1, #edges - 1 do
			local a, b = edges[k], edges[k + 1]
			for _, side in { -1, 1 } do
				part(
					parent,
					"Dressed ashlar facing",
					frame * CFrame.new((a + b) / 2, (row - 0.5) * height / rows, side * 0.42),
					Vector3.new(b - a - 0.035, height / rows - 0.055, 0.13),
					stone:Lerp(trim, ((row + k) % 4) * 0.07),
					Enum.Material.Limestone,
					false
				)
			end
		end
	end
end
local function partition(parent, x, z1, z2, doorZ)
	-- Wall parallel to Z, with a six-stud real doorway and overhead lintel.
	masonryWall(parent, x, z1, x, doorZ - 3, -2.4)
	masonryWall(parent, x, doorZ + 3, x, z2, -2.4)
	box(parent, "Stone door lintel", x, FLOOR + 9.8, doorZ, 0.9, 3.6, 6, trim, Enum.Material.Limestone, true)
end
local function crossPartition(parent, z, x1, x2, doorX)
	masonryWall(parent, x1, z, doorX - 3, z, -2.4)
	masonryWall(parent, doorX + 3, z, x2, z, -2.4)
	box(parent, "Stone door lintel", doorX, FLOOR + 9.8, z, 6, 3.6, 0.9, trim, Enum.Material.Limestone, true)
end
-- Hinged doors swing into an intentionally empty bay, with two fixed controls.
-- A conservative character occupancy check prevents rotation through avatars.
local function door(parent, name, frame, barred, width)
	local result = model(parent, name)
	local leaf = model(result, "Hinged leaf")
	local h = 7.7
	local hinge = frame * CFrame.new(-width / 2, 0, 0)
	local function add(n, x, y, w, height, depth, color, material, solid)
		return part(
			leaf,
			n,
			hinge * CFrame.new(x, y, 0),
			Vector3.new(w, height, depth),
			color,
			material,
			solid
		)
	end
	if barred then
		for i = 0, 8 do
			add(
				"Iron vertical bar",
				0.12 + (width - 0.24) * i / 8,
				h / 2,
				0.16,
				h,
				0.22,
				iron,
				Enum.Material.Metal,
				true
			)
		end
		for _, y in { 0.18, 3.85, 7.5 } do
			add("Iron cross strap", width / 2, y, width, 0.23, 0.3, iron, Enum.Material.Metal, true)
		end
	else
		add("Solid oak door", width / 2, h / 2, width, h, 0.34, oak, Enum.Material.WoodPlanks, true)
		for _, y in { 1.1, 3.9, 6.6 } do
			add("Iron reinforcement", width / 2, y, width, 0.28, 0.43, iron, Enum.Material.Metal, false)
		end
	end
	add("Door pull", width - 0.45, 3.8, 0.22, 0.38, 0.58, iron, Enum.Material.Metal, false)
	local closed = {}
	for _, obj in leaf:GetChildren() do
		if obj:IsA("BasePart") then
			closed[obj] = hinge:ToObjectSpace(obj.CFrame)
		end
	end
	local opened = true
	local prompts = {}
	local function setOpen(state)
		local rotation = CFrame.Angles(0, if state then -math.pi / 2 else 0, 0)
		for obj, cf in closed do
			obj.CFrame = hinge * rotation * cf
		end
		opened = state
		result:SetAttribute("Open", state)
		for _, prompt in prompts do
			prompt.ActionText = if state then "Close" else "Open"
		end
	end
	local function occupied()
		local region = OverlapParams.new()
		region.FilterType = Enum.RaycastFilterType.Exclude
		region.FilterDescendantsInstances = { result }
		local sweep = hinge * CFrame.new(width / 2, h / 2, width / 2)
		for _, hit in workspace:GetPartBoundsInBox(sweep, Vector3.new(width + 1, h + 1, width + 1), region) do
			local character = hit:FindFirstAncestorOfClass("Model")
			if character and character:FindFirstChildOfClass("Humanoid") then
				return true
			end
		end
		return false
	end
	for _, side in { -1, 1 } do
		local anchor = part(
			result,
			"Fixed door control",
			frame * CFrame.new(width / 2 + 0.75, 3, side * 1.5),
			Vector3.new(0.2, 0.2, 0.2),
			iron,
			Enum.Material.SmoothPlastic,
			false
		)
		anchor.Transparency = 1
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = name
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.Parent = anchor
		table.insert(prompts, prompt)
		prompt.Triggered:Connect(function()
			if not occupied() then
				setOpen(not opened)
			end
		end)
	end
	setOpen(true)
	return result
end
local function chest(parent, x, z)
	local result = model(parent, "Iron-bound treasury chest")
	box(result, "Oak chest", x, FLOOR + 0.8, z, 3.6, 1.6, 2.1, oak, Enum.Material.WoodPlanks, true)
	for _, offset in { -1.25, 1.25 } do
		box(
			result,
			"Iron band",
			x + offset,
			FLOOR + 1.62,
			z,
			0.24,
			0.15,
			2.2,
			iron,
			Enum.Material.Metal,
			false
		)
	end
end
local function crate(parent, x, z)
	box(parent, "Provision crate", x, FLOOR + 1, z, 2.6, 2, 2.6, oak, Enum.Material.WoodPlanks, true)
	for _, offset in { -1, 1 } do
		box(
			parent,
			"Crate batten",
			x + offset,
			FLOOR + 1.05,
			z - 1.31,
			0.22,
			1.9,
			0.12,
			trim,
			Enum.Material.Wood,
			false
		)
	end
end
local function barrel(parent, x, z)
	local p = part(
		parent,
		"Oak water barrel",
		CFrame.new(x, FLOOR + 1.2, z) * CFrame.Angles(0, 0, math.pi / 2),
		Vector3.new(2.4, 2, 2),
		oak,
		Enum.Material.WoodPlanks,
		true
	)
	p.Shape = Enum.PartType.Cylinder
	for _, offset in { -0.8, 0.8 } do
		local band = part(
			parent,
			"Barrel iron hoop",
			p.CFrame * CFrame.new(offset, 0, 0),
			Vector3.new(0.16, 2.08, 2.08),
			iron,
			Enum.Material.Metal,
			false
		)
		band.Shape = Enum.PartType.Cylinder
	end
end
local function bench(parent, x, z)
	box(parent, "Oak bench seat", x, FLOOR + 1.35, z, 5, 0.25, 1.5, oak, Enum.Material.WoodPlanks, true)
	for _, offset in { -1.8, 1.8 } do
		box(parent, "Bench legs", x + offset, FLOOR + 0.65, z, 0.4, 1.3, 1.3, oak, Enum.Material.Wood, true)
	end
end
local function rib(parent, x, z, alongZ)
	-- Rib springers are seated on structural side walls, above eight studs of headroom.
	local frame = CFrame.new(x, FLOOR, z) * CFrame.Angles(0, if alongZ then 0 else math.pi / 2, 0)
	for _, side in { -1, 1 } do
		part(
			parent,
			"Rib springer",
			frame * CFrame.new(side * 3.45, 8.8, 0),
			Vector3.new(0.55, 1.6, 0.7),
			trim,
			Enum.Material.Limestone,
			true
		)
		local a = Vector3.new(side * 3.45, 9.45, 0)
		local b = Vector3.new(0, 11.2, 0)
		part(
			parent,
			"Pointed stone rib",
			frame * CFrame.lookAt((a + b) / 2, b),
			Vector3.new(0.55, 0.5, (b - a).Magnitude),
			trim,
			Enum.Material.Limestone,
			true
		)
	end
end
function Kit.build(parent)
	local root = model(parent, "C7 Underground network")
	local structure = model(root, "Structural cellars and corridors")
	local rects = {}
	for _, r in chambers do
		table.insert(rects, r)
	end
	for _, s in shafts do
		table.insert(rects, bounds(s))
	end
	local xs, zs = axes(rects)
	local function cell(x, z)
		if shaftAt(x, z) then
			return "shaft"
		end
		for _, r in chambers do
			if contains(r, x, z) then
				return "room"
			end
		end
		return nil
	end
	-- Grid union: no interior walls between adjoining floor cells; only exposed boundaries.
	for i = 1, #xs - 1 do
		for j = 1, #zs - 1 do
			local x1, x2, z1, z2 = xs[i], xs[i + 1], zs[j], zs[j + 1]
			local x, z = (x1 + x2) / 2, (z1 + z2) / 2
			local kind = cell(x, z)
			if kind then
				if kind == "room" then
					box(
						structure,
						"Stone cellar floor",
						x,
						FLOOR - 0.35,
						z,
						x2 - x1,
						0.7,
						z2 - z1,
						trim,
						Enum.Material.Cobblestone,
						true
					)
					box(
						structure,
						"Load-bearing cellar ceiling",
						x,
						-2.15,
						z,
						x2 - x1,
						0.5,
						z2 - z1,
						stone,
						Enum.Material.Limestone,
						true
					)
				end
				local top = if kind == "shaft" then 0 else -2.4
				-- At the surface end, the underground retaining wall can continue below grade,
				-- but does not protrude into the surface approach.
				if not cell(x1 - 0.01, z) then
					masonryWall(structure, x1, z1, x1, z2, top)
				end
				if not cell(x2 + 0.01, z) then
					masonryWall(structure, x2, z1, x2, z2, top)
				end
				if not cell(x, z1 - 0.01) then
					masonryWall(structure, x1, z1, x2, z1, top)
				end
				if not cell(x, z2 + 0.01) then
					masonryWall(structure, x1, z2, x2, z2, top)
				end
			end
		end
	end
	local stairsModel = model(root, "Four supported stairways")
	local routes = {}
	for _, s in shafts do
		local axis = Vector3.new(s.x2 - s.x1, 0, s.z2 - s.z1).Unit
		local start = Vector3.new(s.x1, 0, s.z1)
		local frame = CFrame.lookAt(start, start + axis)
		for step = 1, 28 do
			local top = -step * 0.5
			local height = top - (FLOOR - 0.7)
			part(
				stairsModel,
				s.name .. " stone tread",
				frame * CFrame.new(0, top - height / 2, -(step - 0.5) * 1.1),
				Vector3.new(6, height, 1.1),
				trim,
				Enum.Material.Cobblestone,
				true
			)
		end
		for _, side in { -1, 1 } do
			part(
				stairsModel,
				"Surface shaft parapet",
				frame * CFrame.new(side * 3.4, 1.55, -15.4),
				Vector3.new(0.6, 3.1, 30.8),
				stone,
				Enum.Material.Limestone,
				true
			)
		end
		part(
			stairsModel,
			"Lower shaft end parapet",
			frame * CFrame.new(0, 1.55, -31.15),
			Vector3.new(7.4, 3.1, 0.6),
			stone,
			Enum.Material.Limestone,
			true
		)
		local sign = part(
			stairsModel,
			"Surface stair marker",
			frame * CFrame.new(3.7, 3, -0.6),
			Vector3.new(0.2, 0.2, 0.2),
			iron,
			Enum.Material.SmoothPlastic,
			false
		)
		sign.Transparency = 1
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(200, 44)
		gui.MaxDistance = 38
		gui.Parent = sign
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.TextColor3 = Color3.fromRGB(255, 232, 186)
		text.TextStrokeTransparency = 0.25
		text.Font = Enum.Font.GothamMedium
		text.TextScaled = true
		text.Text = s.name
		text.Parent = gui
		for _, distance in { 6, 17, 27 } do
			local pos = (frame * CFrame.new(2.6, -distance / 2.2 + 3, -distance)).Position
			lamp(stairsModel, pos.X, pos.Y, pos.Z)
		end
		table.insert(routes, { name = s.name, frame = frame })
	end
	-- Cross corridor and north tunnel are deliberately kept clear of furnishings.
	for _, z in { -114, -102, -90, -78, -66, -54, -30, -18, -6 } do
		rib(structure, 0, z, true)
		lamp(structure, 2.8, -5.5, z)
	end
	for _, x in { -45, -33, -21, -9, 9, 21, 33, 45 } do
		rib(structure, x, 8, false)
		lamp(structure, x, -5.5, 10.8)
	end
	for _, x in { 10, 22, 34, 46 } do
		rib(structure, x, -40, false)
		lamp(structure, x, -5.5, -37.2)
	end
	local treasury = model(root, "Royal treasury")
	crossPartition(treasury, -44, 12, 44, 28)
	local treasuryDoor = door(
		treasury,
		"Treasury oak door",
		CFrame.new(28, FLOOR, -44) * CFrame.Angles(0, math.pi, 0),
		false,
		5.65
	)
	for _, x in { 17, 23, 33, 39 } do
		chest(treasury, x, -62)
	end
	for _, x in { 16, 40 } do
		lamp(treasury, x, -5.5, -53)
	end
	bench(treasury, 18, -49)
	local prison = model(root, "Prison and guard station")
	crossPartition(prison, 4, -43, -15, -29)
	-- Cell block: four individual cells, an eight-stud central aisle, and a guard desk near the entrance.
	local cellDoors = {}
	for _, side in { -1, 1 } do
		local wallX = -29 + side * 4.5
		for _, z in { -19, -7 } do
			partition(prison, wallX, if z == -19 then -26 else -13, if z == -19 then -13 else -1, z)
			local cf = CFrame.new(wallX, FLOOR, z)
				* CFrame.Angles(0, if side < 0 then -math.pi / 2 else math.pi / 2, 0)
			table.insert(cellDoors, door(prison, "Prison cell gate", cf, true, 5.65))
			bench(prison, -29 + side * 10, z)
		end
		local outerX = -29 + side * 14
		masonryWall(prison, wallX, -13, outerX, -13, -2.4)
		masonryWall(prison, wallX, -1, outerX, -1, -2.4)
	end
	box(prison, "Guard desk", -19.8, FLOOR + 1.5, 1, 4, 3, 2, oak, Enum.Material.WoodPlanks, true)
	lamp(prison, -29, -5.5, -20)
	lamp(prison, -29, -5.5, -6)
	lamp(prison, -24, -5.5, 1)
	local cellar = model(root, "Emergency provision cellar")
	crossPartition(cellar, 12, 15, 43, 29)
	for _, x in { 18, 22, 36, 40 } do
		for _, z in { 19, 25, 31, 35 } do
			if z < 30 then
				barrel(cellar, x, z)
			else
				crate(cellar, x, z)
			end
		end
	end
	for _, x in { 18, 40 } do
		lamp(cellar, x, -5.5, 23)
	end
	local escape = model(root, "Northern escape exit")
	-- A low offset screen hides the stair from direct view; it never blocks the approach.
	box(
		escape,
		"Weathered stone privacy screen",
		0,
		2,
		-156,
		12,
		4,
		1.2,
		stone,
		Enum.Material.Limestone,
		true
	)
	box(escape, "Screen coping", 0, 4.1, -156, 12.4, 0.3, 1.6, trim, Enum.Material.Limestone, true)
	local exitDoor = door(escape, "Escape passage oak door", CFrame.new(0, FLOOR, -116), false, 5.65)
	-- Door jambs close the bypass beside the leaf, leaving a genuine six-stud opening.
	for _, side in { -1, 1 } do
		box(
			escape,
			"Escape stone jamb",
			side * 3.5,
			FLOOR + 4,
			-116,
			1,
			8,
			0.9,
			stone,
			Enum.Material.Limestone,
			true
		)
	end
	box(escape, "Escape lintel", 0, FLOOR + 9.8, -116, 8, 3.6, 0.9, trim, Enum.Material.Limestone, true)
	return {
		root = root,
		stairs = routes,
		treasuryDoor = treasuryDoor,
		cellDoors = cellDoors,
		exitDoor = exitDoor,
	}
end
return Kit
