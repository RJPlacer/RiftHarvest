local City = require(script.Parent.CityPlan)
local Plan = require(script.Parent.CityCathedralPlan)
local Build = require(script.Parent.CityBuildKit)
local Masonry = require(script.Parent.MasonryKit)
local Opening = require(script.Parent.OpeningKit)
local Timber = require(script.Parent.TimberKit)
local Interior = require(script.Parent.InteriorKit)
local Roof = require(script.Parent.RoofKit)

local Works = {}
local rock, cobble = Enum.Material.Limestone, Enum.Material.Cobblestone
local stone, trim, oak = Build.Stone, Build.Trim, Build.Timber
local nave = Plan.Nave

local function wall(parent, frame, width, y1, y2, thickness)
	if width <= 0.02 or y2 - y1 <= 0.02 then
		return
	end
	if width >= 4 and y2 - y1 >= 2 and thickness >= 1 then
		Masonry.wall(parent, frame * CFrame.new(0, y1, 0), width, y2 - y1, thickness, 190621, false)
	else
		Build.box(
			parent,
			frame,
			"Dressed spandrel",
			0,
			(y1 + y2) / 2,
			0,
			width,
			y2 - y1,
			thickness,
			stone,
			rock
		)
	end
end

-- Fill the wall behind each arch to the native opening profile.
local function pointedBay(parent, frame, width, height, span, sill, spring, door)
	local jamb = span / 2
	local shoulder = jamb + 0.12
	for _, side in { -1, 1 } do
		wall(
			parent,
			frame * CFrame.new(side * (width / 2 + shoulder) / 2, 0, 0),
			width / 2 - shoulder,
			0,
			height,
			1.22
		)
	end
	wall(parent, frame, 2 * shoulder, 0, sill, 1.22)
	local peak = sill + spring + jamb * math.sqrt(3)
	wall(parent, frame, 2 * shoulder, peak, height, 1.22)
	local strip = 2 * shoulder / 16
	for i = 1, 16 do
		local x = -shoulder + (i - 0.5) * strip
		local inner = math.max(0, math.abs(x) - strip / 2)
		local bottom = sill + spring + math.sqrt(math.max(0, (2 * jamb) ^ 2 - (jamb + inner) ^ 2))
		wall(parent, frame * CFrame.new(x, 0, 0), strip + 0.015, bottom, peak, 1.18)
	end
	if door then
		return Opening.door(parent, frame, span, spring, 1.35)
	end
	return Opening.window(parent, frame, span, sill, spring, 1.42)
end

local function gables(parent, frame, p, tint)
	for _, side in { -1, 1 } do
		for i = 1, 26 do
			local t = (i - 0.5) / 26
			Build.box(
				parent,
				frame,
				"Gable stone course",
				side * p.w,
				p.eave + p.rise * t,
				0,
				0.86,
				p.rise / 26 + 0.012,
				2 * p.d * (1 - t),
				tint,
				rock
			)
		end
	end
end

local function fittedStair(parent, frame)
	local c = Plan.Choir
	local stair = Build.stair(
		parent,
		frame,
		"Choir stair",
		Vector3.new(c.stairFrom, nave.floor, c.stairZ),
		Vector3.new(c.x2, c.y, c.stairZ),
		c.width,
		c.steps
	)
	Build.slab(
		parent,
		frame,
		"Choir gallery and landing",
		c.x1,
		c.x2,
		-nave.d,
		nave.d,
		c.y,
		0.38,
		oak,
		Enum.Material.WoodPlanks
	)
	for z = -10.7, 10.7, 2.6 do
		Timber.beam(
			parent,
			frame,
			Vector3.new(c.x1, c.y - 0.60, z),
			Vector3.new(c.x2, c.y - 0.60, z),
			0.31,
			0.40,
			"Choir joist from rear wall to arcade",
			true
		)
	end
	Timber.beam(
		parent,
		frame,
		Vector3.new(c.x2, c.y - 0.60, -11.9),
		Vector3.new(c.x2, c.y - 0.60, 11.9),
		0.44,
		0.41,
		"Gallery edge girder",
		true
	)
	for _, z in { -5.9, 5.9 } do
		Build.box(
			parent,
			frame,
			"Choir bearer on pier",
			c.x2,
			(c.y - 0.8) / 2,
			z,
			0.78,
			c.y - 0.8,
			0.78,
			stone,
			rock
		)
	end
	Build.rail(
		parent,
		frame,
		Vector3.new(c.x2, c.y, c.stairZ + c.width / 2 + 0.10),
		Vector3.new(c.x2, c.y, 11.5)
	)
	Build.rail(parent, frame, Vector3.new(-22.05, c.y, -4.15), Vector3.new(-22.05, c.y, 4.15))
	Interior.bench(parent, frame * CFrame.new(-20.9, c.y, 5.4) * CFrame.Angles(0, math.pi / 2, 0))
	return stair
end

local function cathedral(parent)
	local building = Build.model(parent, "Cathedral of the Vigil")
	local p = nave
	local f = CFrame.new(p.x, City.grade(p.z), p.z)
	local inside = Build.model(building, "Nave, sanctuary and choir")
	Build.slab(
		inside,
		f,
		"Load-spreading foundation",
		-p.w - 0.26,
		p.w + 0.26,
		-p.d - 0.18,
		p.d + 0.18,
		0.08,
		1.05,
		stone,
		cobble
	)
	Build.slab(
		inside,
		f,
		"Continuous nave paving",
		-p.w,
		p.w,
		-p.d,
		p.d,
		p.floor,
		0.1,
		trim,
		Enum.Material.Pavement
	)
	Build.slab(inside, f, "Sanctuary step", 16.8, p.w, -5.6, 5.6, 0.62, 0.44, trim, rock)
	Build.slab(inside, f, "Altar dais", 18.5, p.w, -5.1, 5.1, 1.05, 0.43, stone, rock)
	Build.box(inside, f, "Stone altar table", 21.1, 2.1, 0, 1.4, 2.1, 5.4, trim, rock)
	Build.box(inside, f, "Altar top", 21.1, 3.25, 0, 2.0, 0.25, 6.1, stone, rock)
	for _, dz in { -2.2, 2.2 } do
		Build.box(
			inside,
			f,
			"Altar candle",
			21.15,
			3.58,
			dz,
			0.13,
			0.45,
			0.13,
			Color3.fromRGB(224, 204, 158),
			Enum.Material.SmoothPlastic,
			false
		)
	end
	for _, x in { -10.8, -6.1, -1.5 } do
		for _, z in { -3.85, 3.85 } do
			Interior.bench(inside, f * CFrame.new(x, p.floor, z))
		end
	end
	for _, x in { -15.5, -7.2, 0.1, 11.9 } do
		for _, side in { -1, 1 } do
			Masonry.column(inside, f * CFrame.new(x, p.floor, side * 5.8), 13.6, 1.13, true)
			local rib = Vector3.new(x, 15.0, side * 11.8)
			local capital = Vector3.new(x, 13.75, side * 5.8)
			Timber.beam(inside, f, rib, capital, 0.68, 0.83, "Aisle brace to pier capital", true)
			Timber.beam(inside, f, capital, Vector3.new(x, 26.9, 0), 0.69, 0.82, "Rising nave roof rib", true)
		end
	end
	local sacristy = Build.model(building, "Sacristy and vestment store")
	local serviceWall = f * CFrame.new(18.35, p.floor, -5.7)
	wall(sacristy, serviceWall, 9.3, 0, 11.2, 0.92)
	local serviceFront = f * CFrame.new(13.7, p.floor, -8.85) * CFrame.Angles(0, math.pi / 2, 0)
	for _, side in { -1, 1 } do
		wall(sacristy, serviceFront * CFrame.new(side * 2.78, 0, 0), 0.74, 0, 11.2, 0.92)
	end
	wall(sacristy, serviceFront, 4.82, 8.85, 11.2, 0.92)
	Interior.chest(sacristy, f * CFrame.new(20.6, p.floor, -9.1))
	Interior.shelf(sacristy, f * CFrame.new(21, p.floor, -10.9))
	Build.lamp(sacristy, f * CFrame.new(18.5, 9.2, -6.4), Vector3.new(0, 0.45, 0.76))

	fittedStair(inside, f)
	for _, x in { -7.2, 11.9 } do
		Build.lamp(inside, f * CFrame.new(x, 11.2, 5.1), Vector3.new(0, 0.56, 0.72))
	end

	local shell = Build.model(building, "Buttressed cathedral shell")
	local front = f * CFrame.new(0, p.floor, p.d)
	local back = f * CFrame.new(0, p.floor, -p.d)
	local height = p.eave - p.floor
	for _, bay in { { -23, -11 }, { -11, -0.5 }, { 10.5, 23 } } do
		pointedBay(
			shell,
			front * CFrame.new((bay[1] + bay[2]) / 2, 0, 0),
			bay[2] - bay[1],
			height,
			4.25,
			4.8,
			4.5,
			false
		)
	end
	local doorFrame = front * CFrame.new(p.entry, 0, 0)
	local door = pointedBay(shell, doorFrame, 11, height, 7.4, 0, 8.0, true)
	door.Name = "Cathedral south doors"
	for x = -17.25, 17.25, 11.5 do
		pointedBay(shell, back * CFrame.new(x, 0, 0), 11.5, height, 4.25, 5.0, 4.5, false)
	end
	for _, x in { -22, -10.9, -0.5, 10.5, 22 } do
		for _, side in { -1, 1 } do
			local out = f
				* CFrame.new(x, -0.04, side * (p.d + 0.88))
				* CFrame.Angles(0, if side == 1 then 0 else math.pi, 0)
			Masonry.buttress(shell, out, 1.82, 14.35, 2.28, true)
		end
	end
	for _, side in { -1, 1 } do
		local gable = f * CFrame.new(side * p.w, p.floor, 0) * CFrame.Angles(0, math.pi / 2, 0)
		pointedBay(shell, gable, 2 * p.d, height, 6.1, if side == -1 then 10.1 else 4.75, 3.1, false)
	end
	local roof = Roof.gable(shell, f, 2 * p.w, p.eave, p.d, -p.d, p.rise, "slate", true, 190622)
	gables(shell, f, p, stone)
	-- The end wall carries a small open bellcote above the choir bay.
	for _, side in { -1, 1 } do
		Build.box(shell, f, "Bellcote spring pier", -p.w, 29.92, side * 1.52, 1.37, 5.22, 0.79, stone, rock)
		Timber.beam(
			shell,
			f,
			Vector3.new(-p.w, 32.4, side * 1.9),
			Vector3.new(-p.w, 34.2, 0),
			0.91,
			0.47,
			"Bellcote coping",
			true
		)
	end
	Timber.beam(
		shell,
		f,
		Vector3.new(-p.w, 32.4, -1.5),
		Vector3.new(-p.w, 32.4, 1.5),
		0.32,
		0.35,
		"Bell yoke",
		true
	)
	local bell = Build.box(
		shell,
		f,
		"Bronze choir bell",
		-p.w,
		31.5,
		0,
		1.07,
		1.42,
		1.11,
		Color3.fromRGB(142, 109, 67),
		Enum.Material.Metal,
		false
	)
	bell.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	bell.Shape = Enum.PartType.Cylinder
	return { Model = building, Frame = f, Door = door, DoorFrame = doorFrame, Roof = roof }
end

local function cemetery(parent)
	local court = Build.model(parent, "Vigil cemetery and chapel")
	local c = Plan.Chapel
	local f = CFrame.new(c.x, City.grade(c.z), c.z)
	local chapel = Build.model(court, "Hillside vigil chapel")
	Build.slab(chapel, f, "Vigil chapel plinth", -c.w, c.w, -c.d, c.d, 0.16, 0.7, stone, cobble)
	for _, side in { -1, 1 } do
		local at = f * CFrame.new(0, 0.16, side * c.d)
		pointedBay(chapel, at, 2 * c.w, c.eave - 0.16, 3.8, 3.3, 3.05, false)
	end
	local west = f * CFrame.new(-c.w, 0.16, 0) * CFrame.Angles(0, math.pi / 2, 0)
	wall(chapel, west, 2 * c.d, 0, c.eave - 0.16, 1.1)
	local east = f * CFrame.new(c.w, 0.16, 0) * CFrame.Angles(0, math.pi / 2, 0)
	for _, side in { -1, 1 } do
		wall(chapel, east * CFrame.new(side * 5.04, 0, 0), 3.92, 0, c.eave - 0.16, 1.16)
	end
	wall(chapel, east, 6.16, 8.8, c.eave - 0.16, 1.16)
	Opening.arch(chapel, east, 5.45, 5.25, 1.22)
	Interior.table(chapel, f * CFrame.new(-5.35, 0.16, 0))
	for _, z in { -4.4, 4.4 } do
		Interior.bench(chapel, f * CFrame.new(0.2, 0.16, z) * CFrame.Angles(0, math.pi / 2, 0))
	end
	Build.lamp(chapel, f * CFrame.new(-7.7, 6, 0), Vector3.new(-0.71, 0.52, 0))
	Roof.gable(chapel, f, 2 * c.w, c.eave, c.d, -c.d, c.rise, "slate", true, 190623)
	gables(chapel, f, c, stone)

	local count = 0
	for _, x in { -206, -196, -169, -159 } do
		local rows = if x < -190 then { 453.5, 462, 488.5 } else { 453.5, 464, 477, 488.5 }
		for _, z in rows do
			count += 1
			local g = CFrame.new(x, City.grade(z), z)
			local h = 1.22 + (count % 4) * 0.27
			Build.box(court, g, "Grave footing", 0, 0.13, 0, 2.7, 0.28, 4.05, trim, rock)
			Build.box(court, g, "Carved stone marker", 0, 0.22 + h / 2, -1.67, 1.35, h, 0.38, stone, rock)
			if count % 2 == 0 then
				Build.box(court, g, "Stone marker coping", 0, 0.26 + h, -1.67, 1.56, 0.16, 0.52, trim, rock)
			else
				Build.box(
					court,
					g,
					"Incised marker panel",
					0,
					0.45 + h / 2,
					-1.46,
					0.65,
					0.4,
					0.05,
					stone:Lerp(trim, 0.4),
					rock,
					false
				)
			end
		end
	end
	court:SetAttribute("Graves", count)
	return { Model = court, Chapel = chapel, Frame = f }
end

function Works.addPaths(terrain)
	for _, route in Plan.Paths do
		table.insert(terrain.Surfaces, {
			name = route.name,
			bounds = route.bounds,
			priority = 2.6,
			style = { Color3.fromRGB(160, 148, 127), Enum.Material.Pavement },
		})
	end
	terrain.CompletedSites["Cathedral"] = true
	terrain.CompletedSites["Cathedral burial ground"] = true
end

function Works.build(root)
	local precinct = Build.model(root, "Cathedral precinct")
	return { Model = precinct, Cathedral = cathedral(precinct), Cemetery = cemetery(precinct) }
end

return Works
