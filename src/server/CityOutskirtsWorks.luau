local Plan = require(script.Parent.CityOutskirtsPlan)
local Build = require(script.Parent.CityBuildKit)
local Timber = require(script.Parent.TimberKit)
local Interior = require(script.Parent.InteriorKit)
local Roof = require(script.Parent.RoofKit)

local Works = {}
local oak, stone, trim = Build.Timber, Build.Stone, Build.Trim
local grass = Color3.fromRGB(113, 130, 89)
local soil = Color3.fromRGB(104, 80, 54)
local track = Color3.fromRGB(142, 123, 93)
local straw = Color3.fromRGB(184, 153, 79)
local rock, wood = Enum.Material.Cobblestone, Enum.Material.Wood
local floor = 0.16

local function deck(parent, name, b, color, material, height)
	return Build.slab(
		parent,
		CFrame.identity,
		name,
		b.x1,
		b.x2,
		b.z1,
		b.z2,
		Plan.Grade + height,
		0.26,
		color,
		material
	)
end

local function terrain(parent)
	local ground = Build.model(parent, "Fields and continuation of the south road")
	Build.slab(
		ground,
		CFrame.identity,
		"Supported lower apron",
		-Plan.EdgeX,
		Plan.EdgeX,
		Plan.Seam,
		Plan.EndZ,
		Plan.Grade,
		8,
		grass,
		Enum.Material.Grass
	)
	deck(ground, "Packed south trade road", Plan.Road, track, Enum.Material.Ground, 0.02)
	deck(ground, "Farm cross lane", Plan.CrossLane, track, Enum.Material.Ground, 0.025)
	for _, lane in Plan.Paths do
		deck(ground, "Farm frontage track", lane, track, Enum.Material.Pebble, 0.025)
	end
	local crops = Build.model(parent, "Crop strips and fallow land")
	local f = CFrame.new(0, Plan.Grade, 0)
	for i = 0, 5 do
		local x = 31 + i * 13.8
		local plot = { x1 = x - 3.2, x2 = x + 3.2, z1 = 676, z2 = 724 }
		deck(ground, "Tilled cultivation strip", plot, soil, Enum.Material.Ground, 0.03)
		for _, row in { -1.8, 0, 1.8 } do
			Build.box(
				crops,
				f,
				"Raised crop furrow",
				x + row,
				0.13,
				700,
				0.64,
				0.24,
				46,
				soil,
				Enum.Material.Ground,
				false
			)
			if i < 4 then
				for z = 679, 721, 3.15 do
					local color = if i % 2 == 0 then Color3.fromRGB(139, 143, 71) else straw
					local p = Build.box(
						crops,
						f * CFrame.new(x + row, 0.46, z),
						"Barley tufts",
						0,
						0,
						0,
						0.46,
						0.75,
						0.46,
						color,
						Enum.Material.Grass,
						false
					)
					p:SetAttribute("BudgetDecoration", true)
				end
			end
		end
	end
	return ground
end

local function panel(parent, at, width, height, x, span, sill, head, door)
	Timber.panel(parent, at, width, height, { x1 = x - span / 2, x2 = x + span / 2, y1 = sill, y2 = head })
	local frame = at * CFrame.new(x, sill, 0)
	if door then
		return Timber.door(parent, frame * CFrame.Angles(0, math.pi, 0), span, head)
	end
	Timber.window(parent, frame, span, head - sill)
	return nil
end

local function gableFill(parent, f, p)
	for _, face in { -1, 1 } do
		for i = 1, 23 do
			local t = (i - 0.5) / 23
			Build.box(
				parent,
				f,
				"Gable end infill",
				face * p.w,
				p.eave + p.rise * t,
				0,
				0.6,
				p.rise / 23 + 0.011,
				2 * p.d * (1 - t),
				stone,
				Enum.Material.Limestone
			)
		end
	end
end

local function farmHouse(parent)
	local home = Build.model(parent, "South croft farmhouse")
	local p = Plan.House
	local f = CFrame.new(p.x, Plan.Grade, p.z)
	Build.slab(
		home,
		f,
		"Croft fieldstone foundation",
		-p.w - 0.16,
		p.w + 0.16,
		-p.d - 0.12,
		p.d + 0.12,
		0.04,
		0.85,
		stone,
		rock
	)
	Build.slab(
		home,
		f,
		"Croft boarded floor",
		-p.w,
		p.w,
		-p.d,
		p.d,
		floor,
		0.12,
		oak,
		Enum.Material.WoodPlanks
	)
	local h = p.eave - floor
	local front = f * CFrame.new(0, floor, -p.d)
	local door = panel(home, front, 2 * p.w, h, 0, 6, 0, 8.6, true)
	door.Name = "Croft front door"
	local back = f * CFrame.new(0, floor, p.d)
	panel(home, back * CFrame.new(-6.35, 0, 0), 12.7, h, 0.2, 4.5, 3, 7.3, false)
	panel(home, back * CFrame.new(6.35, 0, 0), 12.7, h, 0, 3.85, 3.05, 7.3, false)
	local east = f * CFrame.new(p.w, floor, 0) * CFrame.Angles(0, math.pi / 2, 0)
	panel(home, east, 2 * p.d, h, -1.6, 4.1, 3.2, 7.25, false)
	local west = f * CFrame.new(-p.w, floor, 0) * CFrame.Angles(0, math.pi / 2, 0)
	Timber.panel(home, west, 2 * p.d, h, { x1 = -3.15, x2 = 3.15, y1 = 0, y2 = 5.62 })
	local fire = Interior.hearth(home, west, p.eave + p.rise + 0.7)
	local fireplacePrompt = fire:FindFirstChildWhichIsA("ProximityPrompt", true)
	fireplacePrompt.ObjectText = "Croft hearth"
	local divider = f * CFrame.new(3.5, floor, 0) * CFrame.Angles(0, math.pi / 2, 0)
	Timber.panel(home, divider, 2 * p.d, h, { x1 = -2.7, x2 = 2.7, y1 = 0, y2 = 8.8 })
	Interior.table(home, f * CFrame.new(-5.9, floor, 4.72))
	Interior.bench(home, f * CFrame.new(-7.55, floor, 4.72))
	Interior.bed(home, f * CFrame.new(9.65, floor, 4.75), Color3.fromRGB(107, 115, 79))
	Interior.shelf(home, f * CFrame.new(9.55, floor, -6.1))
	Interior.chest(home, f * CFrame.new(11.2, floor, 0.5))
	Build.lamp(home, f * CFrame.new(3.0, 7.9, 3.5), Vector3.new(0.57, 0.4, 0))
	Roof.gable(home, f, 2 * p.w, p.eave, p.d, -p.d, p.rise, "clay", true, 190824)
	gableFill(home, f, p)
	return { Model = home, Frame = f, Hearth = fire, FlueFrame = west, Door = door }
end

local function roofBays(parent, f, p)
	local slope = math.atan2(p.rise, p.d)
	local distance = (p.d + 0.95) / math.cos(slope)
	local weakBay
	for i = 1, 5 do
		local x1, x2 = -p.w + (i - 1) * 6, -p.w + i * 6
		if i == 1 then
			x1 -= 0.7
		elseif i == 5 then
			x2 += 0.7
		end
		for _, side in { -1, 1 } do
			local bay =
				Build.model(parent, if side < 0 then "North roof bay " .. i else "South roof bay " .. i)
			local at = f * CFrame.new((x1 + x2) / 2, p.eave + p.rise, 0) * CFrame.Angles(side * slope, 0, 0)
			Build.part(
				bay,
				"Continuous plank deck",
				at * CFrame.new(0, 0, side * distance / 2),
				Vector3.new(x2 - x1, 0.32, distance),
				oak,
				Enum.Material.WoodPlanks,
				true
			)
			for row = 1, 8 do
				local pitch = distance / 8
				Build.part(
					bay,
					"Lapped roof shingle course",
					at * CFrame.new(0, 0.24 + (8 - row) * 0.013, side * pitch * (row - 0.5)),
					Vector3.new(x2 - x1 - 0.026, 0.14, pitch + 0.14),
					oak:Lerp(trim, ((i * 2 + row) % 5) * 0.05),
					wood,
					false
				)
			end
			for _, offset in { -1.65, 1.65 } do
				Build.part(
					bay,
					"Roof rafter",
					at * CFrame.new(offset, -0.37, side * distance / 2),
					Vector3.new(0.29, 0.38, distance),
					oak,
					wood,
					false
				)
			end
			if i == 1 and side == -1 then
				weakBay = bay
			end
		end
	end
	return weakBay
end

local function threshingBarn(parent)
	local barn = Build.model(parent, "West threshing barn")
	local p = Plan.Barn
	local f = CFrame.new(p.x, Plan.Grade, p.z)
	Build.slab(
		barn,
		f,
		"Threshing floor on stone bearing course",
		-p.w,
		p.w,
		-p.d,
		p.d,
		floor,
		0.66,
		oak,
		Enum.Material.WoodPlanks
	)
	for _, z in { -p.d, p.d } do
		for _, x in { -9.5, 9.5 } do
			Timber.panel(barn, f * CFrame.new(x, floor, z), 11.0, p.eave - floor)
		end
		Build.box(barn, f, "Cart opening lintel", 0, p.eave - 0.53, z, 8.4, 1.0, 0.76, oak, wood)
	end
	for _, side in { -1, 1 } do
		Timber.panel(
			barn,
			f * CFrame.new(side * p.w, floor, 0) * CFrame.Angles(0, math.pi / 2, 0),
			2 * p.d,
			p.eave - floor
		)
	end
	gableFill(barn, f, p)
	for _, x in { -14.5, -6, 6, 14.5 } do
		Timber.beam(
			barn,
			f,
			Vector3.new(x, p.eave - 0.45, -p.d),
			Vector3.new(x, p.eave - 0.45, p.d),
			0.39,
			0.56,
			"Barn roof tie",
			true
		)
	end
	Timber.beam(
		barn,
		f,
		Vector3.new(-15, p.eave + p.rise - 0.55, 0),
		Vector3.new(15, p.eave + p.rise - 0.55, 0),
		0.49,
		0.49,
		"Continued ridge timber",
		true
	)
	for _, z in { -5.4, 0.4, 5.6 } do
		Build.box(barn, f, "Stacked oat straw", 11.4, 1.35, z, 3.7, 2.4, 2.7, straw, Enum.Material.Grass)
		for _, dx in { -1.02, 1.02 } do
			Build.box(
				barn,
				f,
				"Bale binding",
				11.4 + dx,
				2.59,
				z,
				0.11,
				0.09,
				2.75,
				oak,
				Enum.Material.Fabric,
				false
			)
		end
	end
	Interior.table(barn, f * CFrame.new(-10.6, floor, 4.4))
	Build.lamp(barn, f * CFrame.new(-14.4, 6.8, 4.7), Vector3.new(-0.61, 0.61, 0))
	return { Model = barn, Frame = f, CollapseBay = roofBays(barn, f, p) }
end

local function well(parent)
	local p = Plan.Well
	local frame = CFrame.new(p.x, Plan.Grade, p.z)
	local structure = Build.model(parent, "Farm well")
	Build.box(structure, frame, "Covered well basin", 0, 0.58, 0, 3.65, 1.16, 3.1, stone, rock)
	Build.box(
		structure,
		frame,
		"Dark cap and draw opening",
		0,
		1.22,
		0,
		3.4,
		0.12,
		2.8,
		Color3.fromRGB(72, 77, 67),
		Enum.Material.Slate
	)
	for _, side in { -1, 1 } do
		Build.box(structure, frame, "Windlass bearer", side * 1.8, 2.05, 0, 0.42, 4.1, 0.52, oak, wood)
	end
	Build.box(structure, frame, "Wooden windlass", 0, 3.26, 0, 3.92, 0.58, 0.58, oak, wood).Shape =
		Enum.PartType.Cylinder
end

local function orchard(parent)
	local group = Build.model(parent, "Orchard windbreak")
	for _, offset in { { -86, 653 }, { -92, 675 }, { -78, 690 }, { -93, 713 }, { 105, 645 }, { 112, 659 } } do
		local f = CFrame.new(offset[1], Plan.Grade, offset[2])
		Build.box(group, f, "Croft tree trunk", 0, 3.2, 0, 1.02, 6.4, 1.0, oak, wood)
		for n = -1, 1 do
			local leaf = Build.box(
				group,
				f,
				"Orchard canopy",
				n * 1.45,
				7.1 + (1 - math.abs(n)) * 1.18,
				n * 0.85,
				4.18,
				4.22,
				3.98,
				grass:Lerp(Color3.fromRGB(82, 103, 64), (n + 1) * 0.24),
				Enum.Material.Grass,
				false
			)
			leaf.Shape = Enum.PartType.Ball
		end
	end
end

function Works.build(root)
	local farmland = Build.model(root, "South crofts and field road")
	local ground = terrain(farmland)
	well(farmland)
	orchard(farmland)
	return { Model = farmland, Ground = ground, House = farmHouse(farmland), Barn = threshingBarn(farmland) }
end

return Works
