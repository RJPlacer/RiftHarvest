local Players = game:GetService("Players")

local City = require(script.Parent.CityPlan)
local Plan = require(script.Parent.CityMarketPlan)
local Timber = require(script.Parent.TimberKit)
local Roof = require(script.Parent.RoofKit)
local Interior = require(script.Parent.InteriorKit)

local Market = {}
local oak = Color3.fromRGB(88, 61, 43)
local boards = Color3.fromRGB(119, 89, 63)
local stone = Color3.fromRGB(142, 132, 112)
local plaster = Color3.fromRGB(190, 174, 147)
local iron = Color3.fromRGB(66, 62, 55)
local brass = Color3.fromRGB(156, 126, 72)
local floor = Plan.Floor

local function model(parent, name)
	local result = Instance.new("Model")
	result.Name = name
	result.Parent = parent
	return result
end

local function part(parent, name, frame, size, tint, material, solid)
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size = name, frame, size
	p.Color, p.Material = tint, material
	p.Anchored, p.CanTouch = true, false
	p.CanCollide, p.CanQuery = solid, solid
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function wood(parent, frame, name, x, y, z, w, h, d)
	return part(
		parent,
		name,
		frame * CFrame.new(x, y, z),
		Vector3.new(w, h, d),
		oak,
		Enum.Material.Wood,
		true
	)
end

local function deck(parent, frame, name, x1, x2, z1, z2, top, thickness, masonry)
	return part(
		parent,
		name,
		frame * CFrame.new((x1 + x2) / 2, top - thickness / 2, (z1 + z2) / 2),
		Vector3.new(x2 - x1, thickness, z2 - z1),
		if masonry then stone else boards,
		if masonry then Enum.Material.Cobblestone else Enum.Material.WoodPlanks,
		true
	)
end

local function lantern(parent, frame, mount)
	Timber.beam(parent, frame, Vector3.new(0, 0.33, 0), mount, 0.11, 0.12, "Lantern hanger", false)
	local housing = part(
		parent,
		"Caged hall lantern",
		frame,
		Vector3.new(0.66, 0.8, 0.66),
		iron,
		Enum.Material.Metal,
		false
	)
	part(
		parent,
		"Lantern glass",
		frame,
		Vector3.new(0.69, 0.55, 0.69),
		Color3.fromRGB(212, 170, 99),
		Enum.Material.Glass,
		false
	).Transparency =
		0.28
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = Color3.fromRGB(255, 201, 133), 1.55, 17
	light.Parent = housing
end

local function sign(parent, frame, name, width, wallMounted)
	for _, side in { -1, 1 } do
		local x = side * width * 0.28
		local bracket = if wallMounted then Vector3.new(x, 0.64, 0.79) else Vector3.new(x, 0.87, -0.04)
		Timber.beam(parent, frame, Vector3.new(x, 0.49, 0), bracket, 0.13, 0.14, "Sign hanger", false)
	end
	local board = part(
		parent,
		"Hanging trade sign",
		frame,
		Vector3.new(width, 1.3, 0.18),
		oak,
		Enum.Material.Wood,
		false
	)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local surface = Instance.new("SurfaceGui")
		surface.Face, surface.PixelsPerStud = face, 42
		surface.Parent = board
		local text = Instance.new("TextLabel")
		text.Size, text.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		text.Text, text.Font = name, Enum.Font.Garamond
		text.TextColor3, text.TextScaled = Color3.fromRGB(242, 221, 172), true
		text.Parent = surface
	end
end

local function opening(kind, x, width, sill, top, name, turn, slide)
	return {
		kind = kind,
		x = x,
		width = width,
		sill = sill,
		top = top,
		name = name,
		turn = turn,
		slide = slide,
	}
end

local function lodgingDoor(parent, frame, cut)
	local door = model(parent, cut.name)
	local travel = (cut.width + 0.18) * cut.slide
	local panel = wood(door, frame, "Sliding oak leaf", 0, cut.top / 2, 0.62, cut.width + 0.1, cut.top, 0.22)
	panel.Material = Enum.Material.WoodPlanks
	wood(
		door,
		frame,
		"Sliding door track",
		travel / 2,
		cut.top + 0.16,
		0.62,
		cut.width + math.abs(travel) + 0.4,
		0.24,
		0.32
	)
	local handles, prompts = {}, {}
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.MaxParts = 1
	local closedFrame = panel.CFrame

	local function blockedThreshold()
		local characters = {}
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(characters, player.Character)
			end
		end
		overlap.FilterDescendantsInstances = characters
		local box = frame * CFrame.new(0, cut.top / 2, 0.62)
		return #characters > 0
			and #workspace:GetPartBoundsInBox(box, Vector3.new(cut.width + 0.2, cut.top, 1.6), overlap)
				> 0
	end

	local function setOpen(open)
		if not open and door:GetAttribute("Open") and blockedThreshold() then
			return false
		end
		panel.CFrame = closedFrame * CFrame.new(if open then travel else 0, 0, 0)
		panel.CanCollide, panel.CanQuery = not open, not open
		for side, handle in handles do
			handle.CFrame = panel.CFrame * CFrame.new(-cut.slide * (cut.width / 2 - 0.55), -0.65, side * 0.18)
		end
		for _, prompt in prompts do
			prompt.ActionText = if open then "Close door" else "Open door"
		end
		door:SetAttribute("Open", open)
		return true
	end

	for _, side in { -1, 1 } do
		handles[side] = part(
			door,
			"Forged sliding pull",
			closedFrame,
			Vector3.new(0.16, 0.5, 0.24),
			iron,
			Enum.Material.Metal,
			false
		)
		local anchor = part(
			door,
			"Guest door interaction anchor",
			frame * CFrame.new(0, 2.9, side * 1.6),
			Vector3.new(0.2, 0.2, 0.2),
			oak,
			Enum.Material.Wood,
			false
		)
		anchor.Transparency, anchor.CastShadow = 1, false
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = cut.name
		prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 5, false
		prompt.Parent = anchor
		prompt.Triggered:Connect(function()
			setOpen(not door:GetAttribute("Open"))
		end)
		table.insert(prompts, prompt)
	end
	setOpen(false)
	return { Model = door, Frame = frame, Width = cut.width, SetOpen = setOpen }
end

-- Segment the elevation at the midpoints between adjacent openings. Each bay
-- carries its own head and jambs through the same kit used by the east residences.
local function wall(record, frame, width, height, openings)
	local parent = record.Model
	if #openings == 0 then
		Timber.panel(parent, frame, width, height)
		return
	end
	local left = -width / 2
	for i, cut in openings do
		local nextCut = openings[i + 1]
		local right = if nextCut
			then (cut.x + cut.width / 2 + nextCut.x - nextCut.width / 2) / 2
			else width / 2
		local midpoint = (left + right) / 2
		local offset = cut.x - midpoint
		Timber.panel(parent, frame * CFrame.new(midpoint, 0, 0), right - left, height, {
			x1 = offset - cut.width / 2,
			x2 = offset + cut.width / 2,
			y1 = cut.sill,
			y2 = cut.top,
		})
		local at = frame * CFrame.new(cut.x, cut.sill, 0)
		if cut.slide then
			table.insert(record.Doors, lodgingDoor(parent, at, cut))
		elseif cut.kind == "door" then
			if cut.turn then
				at *= CFrame.Angles(0, math.pi, 0)
			end
			local door = Timber.door(parent, at, cut.width, cut.top)
			door.Name = cut.name
			for _, descendant in door:GetDescendants() do
				if descendant:IsA("ProximityPrompt") then
					descendant.ObjectText = cut.name
				end
			end
			table.insert(record.Doors, { Model = door, Frame = at, Width = cut.width })
		elseif cut.kind == "window" then
			local h = cut.top - cut.sill
			local window = Timber.window(parent, at, cut.width, h)
			part(
				window,
				"Leaded glass",
				at * CFrame.new(0, h / 2, 0),
				Vector3.new(cut.width, h, 0.07),
				Color3.fromRGB(154, 176, 163),
				Enum.Material.Glass,
				true
			).Transparency =
				0.5
		end
		left = right
	end
end

local function shell(record, material, seed)
	local p, f, b = record.Plot, record.Frame, record.Model
	local roof = Roof.gable(b, f, 2 * p.w, p.eave, p.d, -p.d, p.rise, material, true, seed)
	for _, side in { -1, 1 } do
		for i = 1, 24 do
			local fraction = (i - 0.5) / 24
			part(
				b,
				"Lime gable infill",
				f * CFrame.new(side * p.w, p.eave + p.rise * fraction, 0),
				Vector3.new(0.48, p.rise / 24 + 0.01, 2 * p.d * (1 - fraction)),
				plaster,
				Enum.Material.Concrete,
				true
			)
		end
	end
	return roof
end

local function building(parent, name, plot)
	local b = model(parent, name)
	b:SetAttribute("Parcel", plot.site)
	return { Model = b, Frame = CFrame.new(plot.x, City.grade(plot.z), plot.z), Plot = plot, Doors = {} }
end

local function groundFloor(record, paved)
	local p, b, f = record.Plot, record.Model, record.Frame
	deck(b, f, "Stone bearing plinth", -p.w - 0.15, p.w + 0.15, -p.d - 0.12, p.d + 0.12, 0.075, 0.58, true)
	deck(b, f, "Finished floor", -p.w, p.w, -p.d, p.d, floor, 0.105, paved)
end

local function stairAndLodging(record)
	local f, b, p = record.Frame, record.Model, record.Plot
	local stair = Plan.Stair
	local loft = Plan.LodgingFloor
	local rim = stair.z + stair.width / 2
	deck(b, f, "Six-stud stair turning landing", -p.w, stair.toX, -p.d, rim, loft, 0.36, false)
	deck(b, f, "Landing to south lodging gallery", -p.w, p.w, rim, p.d, loft, 0.36, false)
	deck(b, f, "East guest room floor", stair.fromX, p.w, -p.d, rim, loft, 0.36, false)
	for x = -15.5, 15.5, 2.2 do
		wood(b, f, "Lodging floor joist", x, loft - 0.53, (rim + p.d) / 2, 0.33, 0.35, p.d - rim)
	end
	wood(b, f, "Trimmed stair opening header", 0, loft - 0.54, rim + 0.22, 2 * p.w, 0.38, 0.43)
	local headerHeight = loft - 0.73 - floor
	for _, x in { -12.5, 6.7 } do
		wood(
			b,
			f,
			"Lodging header bearing post",
			x,
			floor + headerHeight / 2,
			rim + 0.22,
			0.5,
			headerHeight,
			0.5
		)
	end
	wood(b, f, "Landing girder", (stair.toX - p.w) / 2, loft - 0.54, stair.z, p.w + stair.toX, 0.38, 0.42)
	wood(b, f, "East floor edge girder", stair.fromX + 0.22, loft - 0.54, stair.z, 0.42, 0.38, stair.width)
	local run = (stair.fromX - stair.toX) / stair.steps
	local rise = (loft - floor) / stair.steps
	for i = 1, stair.steps do
		local height = i * rise
		wood(
			b,
			f,
			"Closed oak stair tread",
			stair.fromX - (i - 0.5) * run,
			floor + height / 2,
			stair.z,
			run,
			height,
			stair.width
		)
	end
	local function rail(x1, y1, z1, x2, y2, z2)
		Timber.beam(
			b,
			f,
			Vector3.new(x1, y1 + 2.65, z1),
			Vector3.new(x2, y2 + 2.65, z2),
			0.24,
			0.31,
			"Oak handrail",
			true
		)
		local count = math.ceil(Vector2.new(x2 - x1, z2 - z1).Magnitude / 1.25)
		for i = 0, count do
			local t = i / count
			wood(
				b,
				f,
				"Baluster",
				x1 + (x2 - x1) * t,
				y1 + (y2 - y1) * t + 1.28,
				z1 + (z2 - z1) * t,
				0.18,
				2.56,
				0.18
			)
		end
	end
	rail(stair.fromX, floor, rim - 0.16, stair.toX, loft, rim - 0.16)
	rail(stair.toX, loft, rim + 0.14, stair.fromX, loft, rim + 0.14)
	rail(stair.fromX + 0.14, loft, rim + 0.14, stair.fromX + 0.14, loft, -p.d + 0.4)
	-- The bearing north wall encloses the opposite side of the stair shaft.
	Timber.beam(
		b,
		f,
		Vector3.new(stair.fromX, floor + 2.65, -7.47),
		Vector3.new(stair.toX, loft + 2.65, -7.47),
		0.21,
		0.28,
		"Wall-mounted stair rail",
		true
	)

	local rooms = Plan.Lodging
	local westSpan = rooms.dividerX + p.w
	local westCenter = (rooms.dividerX - p.w) / 2
	wall(record, f * CFrame.new(westCenter, loft, rooms.westRoomZ), westSpan, 9.8, {
		opening("door", rooms.westDoorX - westCenter, rooms.doorWidth, 0, 8.55, "West guest room", false, -1),
	})
	wall(record, f * CFrame.new(rooms.dividerX, loft, 0) * CFrame.Angles(0, math.pi / 2, 0), 2 * p.d, 9.8, {
		opening("door", -rooms.eastDoorZ, rooms.doorWidth, 0, 8.55, "East guest room", false, 1),
	})

	Interior.bed(
		b,
		f * CFrame.new(-12.3, loft, 5.65) * CFrame.Angles(0, math.pi / 2, 0),
		Color3.fromRGB(116, 89, 68)
	)
	Interior.bed(
		b,
		f * CFrame.new(12.8, loft, 5.15) * CFrame.Angles(0, math.pi, 0),
		Color3.fromRGB(89, 107, 111)
	)
	Interior.chest(b, f * CFrame.new(3.55, loft, 7.05))
	Interior.shelf(b, f * CFrame.new(14.1, loft, -6.75))
	lantern(b, f * CFrame.new(-10.6, loft + 5.6, 2.7), Vector3.new(0, 0.55, 0.48))
	lantern(b, f * CFrame.new(6.3, loft + 5.6, 5.4), Vector3.new(-0.58, 0.55, 0))
end

local function inn(parent)
	local record = building(parent, "The Wayfarer's Rest", Plan.Inn)
	local f, b, p = record.Frame, record.Model, record.Plot
	local loft = Plan.LodgingFloor
	groundFloor(record, false)
	stairAndLodging(record)

	for _, side in { -1, 1 } do
		local z = side * p.d
		local low = f * CFrame.new(0, floor, z)
		local high = f * CFrame.new(0, loft, z)
		if side == -1 then
			wall(record, low, 2 * p.w, loft - floor, {
				opening("window", -6, 4.8, 3, 6.8),
				opening("door", 8.5, 5.6, 0, 8.55, "Inn public entrance", true),
			})
			wall(record, high, 2 * p.w, p.eave - loft, { opening("window", 10.6, 5.2, 2.45, 6.4) })
		else
			wall(record, low, 2 * p.w, loft - floor, {
				opening("door", -10.25, 5.2, 0, 8.55, "Inn kitchen door"),
				opening("window", 9, 5.2, 2.8, 6.65),
			})
			wall(record, high, 2 * p.w, p.eave - loft, {
				opening("window", -10.5, 4.4, 2.5, 6.3),
				opening("window", 2.15, 4.4, 2.5, 6.3),
			})
		end
	end
	local west = f * CFrame.new(-p.w, floor, 0) * CFrame.Angles(0, math.pi / 2, 0)
	local east = f * CFrame.new(p.w, floor, 0) * CFrame.Angles(0, math.pi / 2, 0)
	wall(record, west, 2 * p.d, p.eave - floor, { opening("hearth", -3.5, 6.3, 0, 5.62) })
	wall(record, east, 2 * p.d, loft - floor, { opening("window", 1.1, 4.7, 3.1, 7.6) })
	wall(record, east * CFrame.new(0, loft - floor, 0), 2 * p.d, p.eave - loft, {
		opening("window", 0.5, 4.5, 2.5, 6.7),
	})
	record.Roof = shell(record, "clay", 190410)
	record.FlueFrame = west * CFrame.new(-3.5, 0, 0)
	record.Hearth = Interior.hearth(b, record.FlueFrame, p.eave + p.rise + 1.2)
	record.Hearth.Name = "Inn kitchen hearth and flue"

	Interior.table(b, f * CFrame.new(-5.35, floor, 5.8))
	Interior.shelf(b, f * CFrame.new(-0.95, floor, 7.15))
	for _, x in { 3.4, 12.15 } do
		Interior.table(b, f * CFrame.new(x, floor, 4.85))
		Interior.bench(b, f * CFrame.new(x + 1.65, floor, 4.85))
	end
	lantern(b, f * CFrame.new(-5.2, 8.1, 2), Vector3.new(0, 2.16, 0))
	lantern(b, f * CFrame.new(9, 8.8, 1.4), Vector3.new(0, 1.46, 0))
	sign(b, f * CFrame.new(8.5, 9.45, -p.d - 0.75), "Wayfarer's Rest", 8.4, true)
	return record
end

local function merchantHall(parent)
	local record = building(parent, "Vaeltharyn Weigh House", Plan.Hall)
	local f, b, p = record.Frame, record.Model, record.Plot
	groundFloor(record, true)
	local function side(x)
		return f * CFrame.new(x, floor, 0) * CFrame.Angles(0, math.pi / 2, 0)
	end
	local wallHeight = p.eave - floor
	wall(record, f * CFrame.new(0, floor, -p.d), 2 * p.w, wallHeight, {
		opening("door", -11.5, 6, 0, 9.1, "Weigh house public entrance", true),
		opening("window", 0.1, 5.6, 3.3, 8.8),
		opening("window", 14.5, 4.2, 4.1, 8.5),
	})
	wall(record, f * CFrame.new(0, floor, p.d), 2 * p.w, wallHeight, {
		opening("window", -14.5, 6, 2.9, 8.5),
		opening("window", 0, 4.4, 3.4, 8.6),
		opening("window", 14.5, 3.9, 4.1, 8.4),
	})
	wall(record, side(p.w), 2 * p.d, wallHeight, {
		opening("door", -0.5, 7.6, 0, 9.3, "Stockroom cart door"),
	})
	wall(record, side(-p.w), 2 * p.d, wallHeight, { opening("window", -0.4, 5.25, 3.05, 8.6) })
	wall(record, side(7), 2 * p.d, wallHeight, { opening("passage", -0.5, 7.2, 0, 9.15) })
	record.Roof = shell(record, "slate", 190411)
	for _, x in { -15, 7, 16 } do
		wood(b, f, "Roof tie on bearing wall plates", x, p.eave - 0.35, 0, 0.54, 0.68, p.d * 2)
	end

	local scale = model(b, "Merchant balance and weights")
	local at = f * CFrame.new(-14.2, floor, 5.25) * CFrame.Angles(0, math.pi / 2, 0)
	Interior.table(scale, at)
	part(
		scale,
		"Balance column",
		at * CFrame.new(0, 3.62, 0),
		Vector3.new(0.17, 1.72, 0.17),
		brass,
		Enum.Material.Metal,
		false
	)
	part(
		scale,
		"Balance arm",
		at * CFrame.new(0, 4.43, 0),
		Vector3.new(0.16, 0.14, 2.75),
		brass,
		Enum.Material.Metal,
		false
	)
	for _, z in { -1.18, 1.18 } do
		part(
			scale,
			"Scale suspension",
			at * CFrame.new(0, 4, z),
			Vector3.new(0.06, 0.83, 0.06),
			iron,
			Enum.Material.Metal,
			false
		)
		part(
			scale,
			"Scale pan",
			at * CFrame.new(0, 3.54, z),
			Vector3.new(0.88, 0.10, 0.88),
			brass,
			Enum.Material.Metal,
			false
		)
	end
	Interior.table(b, f * CFrame.new(-2.5, floor, 5.5))
	part(
		b,
		"Clerk's open ledger",
		f * CFrame.new(-2.5, floor + 2.86, 5.5),
		Vector3.new(1.24, 0.12, 0.96),
		Color3.fromRGB(213, 197, 155),
		Enum.Material.Fabric,
		false
	)
	Interior.bench(b, f * CFrame.new(-4.2, floor, 5.5))
	for _, x in { 11, 17.6 } do
		Interior.shelf(b, f * CFrame.new(x, floor, -6.8))
		wood(b, f, "Sealed shipping crate", x, 0.9, 6.2, 3.3, 1.8, 2.1)
	end
	lantern(b, f * CFrame.new(-15, 8.7, -1.8), Vector3.new(0, 3.33, 0))
	lantern(b, f * CFrame.new(16, 8.7, 0.55), Vector3.new(0, 3.33, 0))
	sign(b, f * CFrame.new(-11.5, 10.3, -p.d - 0.75), "Weigh House", 8.0, true)
	return record
end

local function stable(parent)
	local record = building(parent, "Wayfarer's pack stable", Plan.Stable)
	local f, b, p = record.Frame, record.Model, record.Plot
	groundFloor(record, true)
	wall(record, f * CFrame.new(0, floor, -p.d), 2 * p.w, p.eave - floor, {})
	for _, x in { -p.w, 0, p.w } do
		deck(b, f, "Stone post pad", x - 0.4, x + 0.4, p.d - 0.45, p.d + 0.42, 0.24, 0.5, true)
		wood(b, f, "Front stable roof post", x, (p.eave + 0.24) / 2, p.d, 0.52, p.eave - 0.24, 0.55)
	end
	wood(b, f, "Stable wall plate", 0, p.eave - 0.24, p.d, p.w * 2 + 0.6, 0.48, 0.6)
	for _, x in { -p.w, 0, p.w } do
		wood(b, f, "Low stall division", x, 1.8, -0.85, 0.26, 3.24, 6.65)
	end
	for _, x in { -2.65, 2.65 } do
		wood(b, f, "Feed trough base", x, 0.9, -2.95, 3.35, 0.3, 1.5)
		for _, z in { -3.59, -2.31 } do
			wood(b, f, "Feed trough lip", x, 1.24, z, 3.35, 0.57, 0.15)
		end
	end
	record.Roof = shell(record, "wood", 190412)
	lantern(b, f * CFrame.new(0, 7.55, p.d - 0.2), Vector3.new(0, 0.99, 0))
	return record
end

local function stall(parent, plot)
	local b = model(parent, plot.name)
	local f = CFrame.new(plot.x, City.grade(plot.z), plot.z) * CFrame.Angles(0, plot.facing * math.pi / 2, 0)
	for _, x in { -4.1, 4.1 } do
		for _, z in { -2.55, 2.55 } do
			local height = if z < 0 then 8.85 else 8.4
			wood(b, f, "Awning bearing post", x, height / 2, z, 0.34, height, 0.34)
		end
		Timber.beam(
			b,
			f,
			Vector3.new(x, 8.85, -2.55),
			Vector3.new(x, 8.4, 2.55),
			0.27,
			0.28,
			"Pitch rafter",
			true
		)
	end
	for _, z in { -2.55, 2.55 } do
		wood(b, f, "Awning tie", 0, if z < 0 then 8.85 else 8.4, z, 8.5, 0.22, 0.22)
	end
	local cloth = Color3.fromRGB(table.unpack(plot.cloth))
	for i = -4, 4 do
		part(
			b,
			"Dyed canvas stripe",
			f * CFrame.new(i * 1.03, 8.71, 0) * CFrame.Angles(0.088, 0, 0),
			Vector3.new(1.035, 0.12, 6.45),
			if i % 2 == 0 then cloth else Color3.fromRGB(211, 185, 135),
			Enum.Material.Fabric,
			false
		)
	end
	wood(b, f, "Customer counter", 0, 2.73, 1.15, 6.9, 0.26, 1.65)
	for _, x in { -2.85, 2.85 } do
		wood(b, f, "Counter trestle", x, 1.29, 1.15, 0.36, 2.58, 1.3)
	end
	wood(b, f, "Covered stock chest", -2.65, 0.72, -1.55, 2.15, 1.44, 1.25)
	for i = -2, 2 do
		local y = if plot.stock == "pots" then 3.4 else 3.03
		local size = if plot.stock == "pots"
			then Vector3.new(0.61, 1.06, 0.61)
			else Vector3.new(0.88, 0.36, 0.78)
		local tint = if plot.stock == "fruit"
			then Color3.fromRGB(161 + i * 10, 84, 54)
			else cloth:Lerp(plaster, 0.1 * (i + 2))
		local stock = part(
			b,
			plot.stock,
			f * CFrame.new(i * 1.14, y, 1.13),
			size,
			tint,
			if plot.stock == "cloth" then Enum.Material.Fabric else Enum.Material.SmoothPlastic,
			false
		)
		if plot.stock == "fruit" then
			stock.Shape = Enum.PartType.Ball
		end
	end
	sign(b, f * CFrame.new(0, 7.54, 2.59), plot.name, 5.8)
	return { Model = b, Frame = f }
end

function Market.addPaths(terrain)
	local paving = { Color3.fromRGB(143, 132, 110), Enum.Material.Pavement }
	for _, route in Plan.Paths do
		table.insert(
			terrain.Surfaces,
			{ name = route.name, bounds = route.bounds, style = paving, priority = 2.7 }
		)
	end
	terrain.CompletedSites[Plan.Inn.site] = true
	terrain.CompletedSites[Plan.Hall.site] = true
end

function Market.build(parent)
	local ward = model(parent, "Market square, weigh house and inn")
	local stalls = {}
	for _, plot in Plan.Stalls do
		table.insert(stalls, stall(ward, plot))
	end
	return { Model = ward, Stalls = stalls, Inn = inn(ward), Hall = merchantHall(ward), Stable = stable(ward) }
end

return Market
