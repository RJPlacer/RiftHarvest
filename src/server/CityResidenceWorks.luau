local City = require(script.Parent.CityPlan)
local Plan = require(script.Parent.CityResidencePlan)
local Timber = require(script.Parent.TimberKit)
local Interior = require(script.Parent.InteriorKit)
local Roof = require(script.Parent.RoofKit)

local Houses = {}
local oak = Color3.fromRGB(94, 67, 46)
local wornOak = Color3.fromRGB(127, 94, 65)
local sandstone = Color3.fromRGB(146, 138, 120)
local trim = Color3.fromRGB(170, 156, 132)
local plaster = Color3.fromRGB(197, 181, 150)
local iron = Color3.fromRGB(63, 60, 55)
local linen = Color3.fromRGB(195, 178, 141)

function Houses.addPaths(terrain)
	local gravel = { Color3.fromRGB(139, 124, 98), Enum.Material.Pebble }
	local paving = { Color3.fromRGB(148, 136, 116), Enum.Material.Pavement }
	for _, lane in Plan.Paths do
		table.insert(terrain.Surfaces, {
			name = lane.name,
			bounds = lane.bounds,
			priority = 2.25,
			style = lane.site == "Noble estate" and paving or gravel,
		})
	end
	for site in Plan.CompletedSites do
		terrain.CompletedSites[site] = true
	end
end

local function model(parent, name)
	local item = Instance.new("Model")
	item.Name = name
	item.Parent = parent
	return item
end

local function block(parent, frame, name, x, y, z, w, h, d, color, material, solid)
	local item = Instance.new("Part")
	item.Name = name
	item.CFrame = frame * CFrame.new(x, y, z)
	item.Size = Vector3.new(w, h, d)
	item.Color = color
	item.Material = material
	item.Anchored = true
	item.CanCollide = solid ~= false
	item.CanQuery = item.CanCollide
	item.CanTouch = false
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Parent = parent
	return item
end

local function wood(parent, frame, name, x, y, z, w, h, d, solid)
	return block(parent, frame, name, x, y, z, w, h, d, oak, Enum.Material.Wood, solid)
end

local function slab(parent, frame, name, x1, x2, z1, z2, top, thickness, color, material)
	return block(
		parent,
		frame,
		name,
		(x1 + x2) / 2,
		top - thickness / 2,
		(z1 + z2) / 2,
		x2 - x1,
		thickness,
		z2 - z1,
		color,
		material
	)
end

local function stairs(parent, frame, stair)
	local group = model(parent, "Six-stud oak staircase")
	local stepRun = (stair.fromZ - stair.toZ) / stair.count
	local stepRise = (Plan.Loft - Plan.Floor) / stair.count
	for index = 1, stair.count do
		local height = stepRise * index
		local z = stair.fromZ - (index - 0.5) * stepRun
		wood(
			group,
			frame,
			"Supported stair tread",
			stair.x,
			Plan.Floor + height / 2,
			z,
			stair.width,
			height,
			stepRun
		)
	end
	for _, side in { -1, 1 } do
		local x = stair.x + side * (stair.width / 2 - 0.06)
		Timber.beam(
			group,
			frame,
			Vector3.new(x, Plan.Floor + 2.55, stair.fromZ),
			Vector3.new(x, Plan.Loft + 2.55, stair.toZ),
			0.24,
			0.27,
			"Sloped handrail",
			true
		)
		for index = 0, 4 do
			local t = index / 4
			local top = Plan.Floor + (Plan.Loft - Plan.Floor) * t
			local z = stair.fromZ + (stair.toZ - stair.fromZ) * t
			wood(group, frame, "Stair rail post", x, top + 1.28, z, 0.2, 2.56, 0.2)
		end
	end
end

local function guard(parent, frame, x1, z1, x2, z2)
	Timber.beam(
		parent,
		frame,
		Vector3.new(x1, Plan.Loft + 2.55, z1),
		Vector3.new(x2, Plan.Loft + 2.55, z2),
		0.3,
		0.36,
		"Loft edge rail",
		true
	)
	local steps = math.ceil(Vector2.new(x2 - x1, z2 - z1).Magnitude / 1.55)
	for index = 0, steps do
		local t = index / steps
		wood(
			parent,
			frame,
			"Loft baluster",
			x1 + (x2 - x1) * t,
			Plan.Loft + 1.25,
			z1 + (z2 - z1) * t,
			0.21,
			2.5,
			0.21
		)
	end
end

local function floors(parent, frame, plot, stair, left, sideStart)
	local width, depth = plot.halfWidth, plot.halfDepth
	slab(
		parent,
		frame,
		"Stone bearing plinth",
		-width - 0.1,
		width + 0.1,
		-depth - 0.1,
		depth + 0.1,
		0.08,
		0.68,
		sandstone,
		Enum.Material.Cobblestone
	)
	slab(
		parent,
		frame,
		"Ground-floor boards",
		-width,
		width,
		-depth,
		depth,
		Plan.Floor,
		0.18,
		wornOak,
		Enum.Material.WoodPlanks
	)
	slab(
		parent,
		frame,
		"Rear turning landing",
		left,
		width,
		-depth,
		stair.toZ,
		Plan.Loft,
		0.38,
		wornOak,
		Enum.Material.WoodPlanks
	)
	slab(
		parent,
		frame,
		"Upper chamber boards",
		sideStart,
		width,
		stair.toZ,
		depth,
		Plan.Loft,
		0.38,
		wornOak,
		Enum.Material.WoodPlanks
	)

	-- Joists run from the hall-side header into the exterior bearing wall.
	for z = stair.toZ + 1.1, depth - 0.5, 2.2 do
		wood(
			parent,
			frame,
			"Upper chamber joist",
			(sideStart + width) / 2,
			Plan.Loft - 0.58,
			z,
			width - sideStart,
			0.45,
			0.32
		)
	end
	wood(
		parent,
		frame,
		"Upper chamber edge girder",
		sideStart + 0.1,
		Plan.Loft - 0.56,
		(depth + stair.toZ) / 2,
		0.42,
		0.58,
		depth - stair.toZ
	)
	for _, z in { stair.toZ + 0.48, depth - 0.56 } do
		local height = Plan.Loft - Plan.Floor - 0.58
		wood(
			parent,
			frame,
			"Load-bearing loft post",
			sideStart + 0.1,
			Plan.Floor + height / 2,
			z,
			0.42,
			height,
			0.44
		)
	end
	wood(
		parent,
		frame,
		"Landing bearer",
		(left + width) / 2,
		Plan.Loft - 0.58,
		stair.toZ - 0.24,
		width - left,
		0.45,
		0.46
	)
	guard(parent, frame, sideStart + 0.15, stair.toZ, sideStart + 0.15, depth - 0.32)
	stairs(parent, frame, stair)
end

local function opening(kind, width, bottom, top)
	return { kind = kind, width = width, bottom = bottom, top = top }
end

local function masonryBay(parent, frame, width, height, cut)
	local function filled(x1, x2, y1, y2)
		local w, h = x2 - x1, y2 - y1
		if w < 0.02 or h < 0.02 then
			return
		end
		block(
			parent,
			frame,
			"Ashlar bearing wall",
			(x1 + x2) / 2,
			(y1 + y2) / 2,
			0,
			w,
			h,
			1.05,
			sandstone,
			Enum.Material.Limestone
		)
		local rows = math.max(1, math.ceil(h / 1.25))
		local cols = math.max(1, math.ceil(w / 3.9))
		for row = 1, rows do
			for column = 1, cols do
				local tint = sandstone:Lerp(trim, ((row * 3 + column * 5) % 7) * 0.075)
				for _, side in { -1, 1 } do
					block(
						parent,
						frame,
						"Dressed stone facing",
						x1 + (column - 0.5) * w / cols,
						y1 + (row - 0.5) * h / rows,
						side * 0.535,
						w / cols - 0.025,
						h / rows - 0.03,
						0.05,
						tint,
						Enum.Material.Limestone,
						false
					)
				end
			end
		end
	end
	local half = width / 2
	if cut then
		local center = cut.width / 2
		filled(-half, -center, 0, height)
		filled(center, half, 0, height)
		filled(-center, center, 0, cut.bottom)
		filled(-center, center, cut.top, height)
		if cut.kind ~= "hearth" then
			block(
				parent,
				frame,
				"Dressed opening lintel",
				0,
				cut.top + 0.24,
				0,
				cut.width + 0.68,
				0.48,
				1.28,
				trim,
				Enum.Material.Limestone
			)
		end
	else
		filled(-half, half, 0, height)
	end
end

local function bay(record, parent, frame, width, height, cut, stone)
	if stone then
		masonryBay(parent, frame, width, height, cut)
	else
		local timberVoid
		if cut then
			timberVoid = { x1 = -cut.width / 2, x2 = cut.width / 2, y1 = cut.bottom, y2 = cut.top }
		end
		Timber.panel(parent, frame, width, height, timberVoid)
	end
	if cut and cut.kind == "door" then
		local door = Timber.door(parent, frame, cut.width, cut.top)
		for _, member in door:GetDescendants() do
			if member:IsA("ProximityPrompt") then
				member.ObjectText = record.Building.Name
			end
		end
		table.insert(record.Doors, { model = door, frame = frame })
	elseif cut and cut.kind == "window" then
		local heightInOpening = cut.top - cut.bottom
		local assembly =
			Timber.window(parent, frame * CFrame.new(0, cut.bottom, 0), cut.width, heightInOpening)
		local glass = block(
			assembly,
			frame,
			"Leaded glass",
			0,
			cut.bottom + heightInOpening / 2,
			-0.21,
			cut.width - 0.1,
			heightInOpening - 0.12,
			0.055,
			Color3.fromRGB(144, 168, 153),
			Enum.Material.Glass,
			false
		)
		glass.Transparency = 0.52
		table.insert(record.Windows, assembly)
	end
end

local function elevation(record, shell, z, y, top, bays, stone)
	for _, segment in bays do
		local x1, x2, cut = segment[1], segment[2], segment[3]
		bay(record, shell, record.Frame * CFrame.new((x1 + x2) / 2, y, z), x2 - x1, top - y, cut, stone)
	end
end

local function finishRoof(record, plot, rise, stone)
	local b, frame = record.Building, record.Frame
	local roof = Roof.gable(
		b,
		frame,
		2 * plot.halfWidth,
		Plan.Eave,
		plot.halfDepth,
		-plot.halfDepth,
		rise,
		plot.roof,
		true,
		plot.seed
	)
	record.Roof = roof
	local thickness, gableTint, gableMaterial = 0.48, plaster, Enum.Material.Concrete
	if stone then
		thickness, gableTint, gableMaterial = 1.05, sandstone, Enum.Material.Limestone
	end
	for _, side in { -1, 1 } do
		local x = side * plot.halfWidth
		for course = 1, 32 do
			local fraction = (course - 0.5) / 32
			block(
				b,
				frame,
				"Closed gable infill",
				x,
				Plan.Eave + rise * fraction,
				0,
				thickness,
				rise / 32 + 0.012,
				2 * plot.halfDepth * (1 - fraction),
				gableTint,
				gableMaterial
			)
		end
		for _, endSign in { -1, 1 } do
			Timber.beam(
				b,
				frame,
				Vector3.new(x, Plan.Eave, endSign * plot.halfDepth),
				Vector3.new(x, Plan.Eave + rise, 0),
				0.35,
				0.44,
				"Gable rake timber",
				false
			)
		end
		wood(b, frame, "Gable king post", x, Plan.Eave + rise / 2, 0, 0.37, rise, 0.42, false)
	end
end

local function addHearth(record, interior, x, back, rise)
	local frame = record.Frame * CFrame.new(x, Plan.Floor, back)
	local height = Plan.Eave + rise + 1.45 - Plan.Floor
	local installed = Interior.hearth(interior, frame, height)
	table.insert(record.Hearths, { model = installed, frame = frame, stack = height })
end

local function loom(parent, frame)
	local group = model(parent, "Standing wool loom")
	for _, x in { -1.7, 1.7 } do
		for _, z in { -0.78, 0.78 } do
			wood(group, frame, "Loom upright", x, 2.25, z, 0.25, 4.5, 0.25)
		end
	end
	for _, y in { 1.05, 4.16 } do
		wood(group, frame, "Warp beam", 0, y, 0, 3.6, 0.23, 0.26)
	end
	for i = 1, 16 do
		block(
			group,
			frame,
			"Tensioned warp thread",
			(i - 8.5) * 0.18,
			2.68,
			0,
			0.045,
			2.95,
			0.05,
			linen,
			Enum.Material.Fabric,
			false
		)
	end
	block(
		group,
		frame,
		"Cloth in progress",
		0,
		1.65,
		-0.04,
		2.72,
		1.03,
		0.055,
		Color3.fromRGB(114, 92, 127),
		Enum.Material.Fabric,
		false
	)
end

local function bindingPress(parent, frame)
	local group = model(parent, "Bookbinder's screw press")
	wood(group, frame, "Press bench", 0, 2.45, 0, 3.65, 0.28, 2.1)
	for _, x in { -1.4, 1.4 } do
		wood(group, frame, "Press legs", x, 1.18, 0, 0.38, 2.36, 1.7)
		wood(group, frame, "Press upright", x, 3.33, 0, 0.27, 1.63, 0.36)
	end
	wood(group, frame, "Press head", 0, 4.16, 0, 3.38, 0.26, 0.52)
	wood(group, frame, "Moving platen", 0, 3.05, 0, 1.76, 0.25, 1.12)
	block(group, frame, "Press screw", 0, 3.68, 0, 0.15, 1.48, 0.15, iron, Enum.Material.Metal, false)
	wood(group, frame, "Press handle", 0, 4.49, 0, 1.4, 0.12, 0.14, false)
	block(group, frame, "Folded signatures", 0, 2.75, 0, 1.22, 0.29, 0.82, linen, Enum.Material.Fabric, false)
end

local function artisan(record, plot)
	local b, frame = record.Building, record.Frame
	local inside = model(b, "Workshop and upper household")
	local rise = plot.rise
	floors(inside, frame, plot, Plan.ArtisanStair, -plot.halfWidth, -5.35)
	addHearth(record, inside, -1.55, -plot.halfDepth, rise)
	if plot.use == "weaver" then
		loom(inside, frame * CFrame.new(7.65, Plan.Floor, 1.3))
		Interior.shelf(inside, frame * CFrame.new(8.2, Plan.Floor, -8.7))
		Interior.bench(inside, frame * CFrame.new(9.8, Plan.Floor, 4.65) * CFrame.Angles(0, math.pi / 2, 0))
	else
		bindingPress(inside, frame * CFrame.new(7.15, Plan.Floor, -6.5))
		Interior.table(inside, frame * CFrame.new(8.6, Plan.Floor, 5.75) * CFrame.Angles(0, math.pi / 2, 0))
		Interior.shelf(inside, frame * CFrame.new(10.9, Plan.Floor, 0) * CFrame.Angles(0, math.pi / 2, 0))
	end
	Interior.bed(inside, frame * CFrame.new(8.6, Plan.Loft, 6.55), Color3.fromRGB(table.unpack(plot.bedding)))
	Interior.chest(inside, frame * CFrame.new(9.2, Plan.Loft, -6.7))

	local shell = model(b, "Oak frame and lime-plastered walls")
	local front, back = plot.halfDepth, -plot.halfDepth
	local low, loft, eave = Plan.Floor, Plan.Loft, Plan.Eave
	elevation(record, shell, front, low, loft, {
		{ -12.5, -4.8, opening("window", 2.65, 4.1, 6.8) },
		{ -4.8, 4.6, opening("door", 5.2, 0, 8.5) },
		{ 4.6, 12.5, opening("window", 4.9, 2.7, 6.4) },
	}, false)
	elevation(record, shell, front, loft, eave, {
		{ -12.5, -5.35 },
		{ -5.35, 12.5, opening("window", 5.8, 2.4, 6.2) },
	}, false)
	elevation(record, shell, back, low, loft, {
		{ -12.5, -5.1 },
		{ -5.1, 2, opening("hearth", 6.3, 0, 5.62) },
		{ 2, 12.5, opening("window", 5.3, 2.6, 6.5) },
	}, false)
	elevation(record, shell, back, loft, eave, {
		{ -12.5, -5.1, opening("window", 3.3, 2.7, 5.95) },
		{ -5.1, 12.5, opening("window", 4.6, 2.7, 6.1) },
	}, false)
	for _, side in { -1, 1 } do
		local wall = frame
			* CFrame.new(side * plot.halfWidth, low, 0)
			* CFrame.Angles(0, side * math.pi / 2, 0)
		local window
		if side == 1 then
			window = opening("window", 3.7, 2.55, 5.8)
		end
		bay(record, shell, wall, 2 * front, loft - low, window, false)
		bay(record, shell, wall * CFrame.new(0, loft - low, 0), 2 * front, eave - loft, nil, false)
	end
	finishRoof(record, plot, rise, false)
end

local function manor(record, plot)
	local b, frame = record.Building, record.Frame
	local inside = model(b, "Reception hall, kitchen and private chamber")
	local rise = plot.rise
	floors(inside, frame, plot, Plan.ManorStair, 4.4, 11.8)
	guard(inside, frame, 4.63, -10.12, 4.63, -5.87)
	guard(inside, frame, 4.63, -5.87, 5.32, -5.87)

	-- The service wall bears the north landing. The passage lines up with both south entries.
	local screens = frame * CFrame.new(4.4, Plan.Floor, -0.05) * CFrame.Angles(0, -math.pi / 2, 0)
	-- The bay's local horizontal coordinate runs south after this rotation.
	local function screenStrip(fromZ, toZ, bottom, top)
		block(
			inside,
			frame,
			"Stone service partition",
			4.4,
			(bottom + top) / 2,
			(fromZ + toZ) / 2,
			0.82,
			top - bottom,
			toZ - fromZ,
			sandstone,
			Enum.Material.Limestone
		)
	end
	screenStrip(-10.5, 3.85, Plan.Floor, Plan.Loft)
	screenStrip(9.95, 10.5, Plan.Floor, Plan.Loft)
	screenStrip(3.85, 9.95, Plan.Floor + 8.5, Plan.Loft)
	wood(inside, screens, "Passage lintel", 6.95, 8.65, 0, 6.65, 0.3, 0.96)

	-- A light upper partition leaves a six-stud opening off the stair landing.
	Timber.panel(
		inside,
		frame * CFrame.new(16.9, Plan.Loft, 0.6),
		10.2,
		9.55,
		{ x1 = -2.95, x2 = 2.95, y1 = 0, y2 = 8.45 }
	)

	addHearth(record, inside, -11.5, -plot.halfDepth, rise)
	addHearth(record, inside, 17, -plot.halfDepth, rise)
	for _, z in { -2.3, 2.0 } do
		Interior.table(inside, frame * CFrame.new(-15.2, Plan.Floor, z))
		for _, x in { -16.9, -13.5 } do
			Interior.bench(inside, frame * CFrame.new(x, Plan.Floor, z))
		end
	end
	Interior.chest(inside, frame * CFrame.new(-19.4, Plan.Floor, -6.35))
	Interior.table(inside, frame * CFrame.new(19.2, Plan.Floor, 0.35))
	Interior.shelf(inside, frame * CFrame.new(19.75, Plan.Floor, 5.35))
	Interior.bed(inside, frame * CFrame.new(18.95, Plan.Loft, 5.65), Color3.fromRGB(115, 54, 65))
	Interior.chest(inside, frame * CFrame.new(19.65, Plan.Loft, -7.75))
	Interior.table(inside, frame * CFrame.new(20.1, Plan.Loft, -2.65))
	Interior.bench(inside, frame * CFrame.new(-19.5, Plan.Floor, 6.55) * CFrame.Angles(0, math.pi / 2, 0))

	local shell = model(b, "Manor ashlar walls and window bays")
	local front, back = plot.halfDepth, -plot.halfDepth
	local low, loft, eave = Plan.Floor, Plan.Loft, Plan.Eave
	elevation(record, shell, front, low, loft, {
		{ -22, -13, opening("window", 5.35, 2.65, 7.55) },
		{ -13, -2, opening("door", 5.3, 0, 8.55) },
		{ -2, 4.4, opening("window", 3.5, 3.2, 7.45) },
		{ 4.4, 12 },
		{ 12, 22, opening("door", 5.2, 0, 8.5) },
	}, true)
	elevation(record, shell, front, loft, eave, {
		{ -22, -7, opening("window", 6.6, 1.8, 8.0) },
		{ -7, 4.4, opening("window", 5.2, 1.8, 8.0) },
		{ 4.4, 12 },
		{ 12, 22, opening("window", 5.3, 2.6, 6.7) },
	}, true)
	elevation(record, shell, back, low, loft, {
		{ -22, -16.5 },
		{ -16.5, -6.5, opening("hearth", 6.3, 0, 5.62) },
		{ -6.5, 12, opening("window", 4.1, 2.8, 6.6) },
		{ 12, 22, opening("hearth", 6.3, 0, 5.62) },
	}, true)
	elevation(record, shell, back, loft, eave, {
		{ -22, 4.4, opening("window", 5.9, 2.55, 7.3) },
		{ 4.4, 12, opening("window", 3.6, 2.75, 6.4) },
		{ 12, 22 },
	}, true)
	for _, side in { -1, 1 } do
		local wall = frame
			* CFrame.new(side * plot.halfWidth, low, 0)
			* CFrame.Angles(0, side * math.pi / 2, 0)
		bay(record, shell, wall, 2 * front, loft - low, opening("window", 4.7, 2.8, 6.65), true)
		bay(
			record,
			shell,
			wall * CFrame.new(0, loft - low, 0),
			2 * front,
			eave - loft,
			opening("window", side == -1 and 6.1 or 4.45, 2.2, 7.35),
			true
		)
	end
	finishRoof(record, plot, rise, true)
end

function Houses.build(parent)
	local district = model(parent, "Residential houses and Upper Ward manor")
	local result = {}
	for _, plot in Plan.Plots do
		local frame = CFrame.new(plot.x, City.grade(plot.z), plot.z)
		local building
		if plot.use == "family" then
			building = Timber.wealden(district, frame)
			building.Name = plot.name
		else
			building = model(district, plot.name)
		end
		building:SetAttribute("Parcel", plot.site)
		building:SetAttribute("HouseholdUse", plot.use)

		local record = {
			Building = building,
			Frame = frame,
			Plot = plot,
			Doors = {},
			Windows = {},
			Hearths = {},
		}
		if plot.use == "manor" then
			record.Stair = Plan.ManorStair
			manor(record, plot)
		elseif plot.use ~= "family" then
			record.Stair = Plan.ArtisanStair
			artisan(record, plot)
		end
		table.insert(result, record)
	end
	return result
end

return Houses
