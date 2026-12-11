local Players = game:GetService("Players")
local City = require(script.Parent.CityPlan)
local Plan = require(script.Parent.CityDefensesPlan)
local Build = require(script.Parent.CityBuildKit)
local Interior = require(script.Parent.InteriorKit)

local Works = {}
local stone, trim, iron = Build.Stone, Build.Trim, Build.Iron
local rock, metal = Enum.Material.Limestone, Enum.Material.Metal
local identity = CFrame.identity
local h = Plan.WallHeight

local function stoneBox(parent, name, x, y, z, w, height, d, tint)
	return Build.box(parent, identity, name, x, y, z, w, height, d, tint or stone, rock)
end

local function ledge(parent, name, x, z0, z1, height0, height1, width, thickness, tint)
	local pitch = -math.atan2(height1 - height0, z1 - z0)
	local length = math.sqrt((z1 - z0) ^ 2 + (height1 - height0) ^ 2)
	return Build.part(
		parent,
		name,
		CFrame.new(x, (height0 + height1) / 2, (z0 + z1) / 2) * CFrame.Angles(pitch, 0, 0),
		Vector3.new(width, thickness, length),
		tint,
		rock,
		true
	)
end

local function slopeCore(parent, x, a, b, top0, top1, width)
	local minimum = math.min(top0, top1)
	local rise = math.abs(top1 - top0)
	if rise <= 0 then
		return
	end
	local wedge = Instance.new("WedgePart")
	wedge.Name, wedge.Material, wedge.Color = "Continuous sloping wall walk", rock, stone
	wedge.Anchored, wedge.CanTouch = true, false
	wedge.Size = Vector3.new(width, rise, b - a)
	wedge.CFrame = CFrame.new(x, minimum + rise / 2, (a + b) / 2)
		* CFrame.Angles(0, if top1 > top0 then 0 else math.pi, 0)
	wedge.Parent = parent
end

local function curtain(parent, x)
	local lane = Build.model(parent, if x < 0 then "West curtain walk" else "East curtain walk")
	for j = 2, #Plan.WallNodes do
		local a, b = Plan.WallNodes[j - 1], Plan.WallNodes[j]
		local y0, y1 = City.grade(a), City.grade(b)
		local bottom = math.min(y0, y1) - 0.7
		local top0, top1 = y0 + h, y1 + h
		local minTop = math.min(top0, top1)
		stoneBox(lane, "Curtain core", x, (bottom + minTop) / 2, (a + b) / 2, 8.15, minTop - bottom, b - a)
		slopeCore(lane, x, a, b, top0, top1, 8.15)
		for _, side in { -1, 1 } do
			ledge(lane, "Curtain dressed course", x + side * 4.06, a, b, y0 + 5.1, y1 + 5.1, 0.2, 0.31, trim)
			local shoulderJunction = a == 151 and b == 159 and side * x < 0
			if not shoulderJunction then
				ledge(
					lane,
					"Curtain parapet",
					x + side * 3.78,
					a,
					b,
					top0 + 0.87,
					top1 + 0.87,
					0.65,
					1.83,
					trim
				)
			end
		end
	end
	for z = 163, 536, 12 do
		local y = City.grade(z)
		local side = if x < 0 then -1 else 1
		stoneBox(lane, "Dressed bearing buttress", x + side * 4.25, y + 3.15, z, 1.25, 6.9, 2.6)
		stoneBox(lane, "Exterior merlon", x + side * 3.77, y + h + 2.24, z, 0.76, 1.18, 3.5, trim)
	end
end

local function parapets(parent, left, right, y, z)
	if right <= left then
		return
	end
	stoneBox(parent, "Walk parapet", (left + right) / 2, y + 0.92, z, right - left, 1.84, 0.58, trim)
end

local function shoulder(parent, left, right, terminal)
	local z0, z1 = 151, 159
	local x, width = (left + right) / 2, right - left
	local top0, top1 = City.grade(z0) + h, City.grade(z1) + h
	stoneBox(parent, "Northern shoulder bearing wall", x, (top0 - 0.24) / 2, 155, width, top0 + 0.24, z1 - z0)
	slopeCore(parent, x, z0, z1, top0, top1, width)
	parapets(parent, left, right, top0, z0 + 0.24)
	parapets(parent, left, right, top1, z1 - 0.24)
	ledge(
		parent,
		"Protected shoulder termination",
		terminal,
		z0,
		z1,
		top0 + 0.93,
		top1 + 0.93,
		0.48,
		1.84,
		trim
	)
end

local function southSpan(parent, left, right, northRail)
	stoneBox(parent, "South curtain bearing wall", (left + right) / 2, -5, Plan.SouthZ, right - left, h, 10)
	if northRail then
		parapets(parent, left, right, 0, 551.34)
	end
	parapets(parent, left, right, 0, 560.66)
	for x = left + 4.5, right - 1, 11 do
		stoneBox(parent, "Southern merlon", x, 2.22, 560.66, 3.35, 1.0, 0.7, trim)
	end
end

local function gatehouse(parent)
	local station = Build.model(parent, "South Gate")
	local half = Plan.PassageWidth / 2
	local gateZ, grade = Plan.GateZ, Plan.SouthGrade
	for _, side in { -1, 1 } do
		stoneBox(station, "Gatehouse pier", side * (half + 2), -5, Plan.SouthZ, 4, h, 10, trim)
		stoneBox(station, "Iron slot jamb footing", side * (half + 0.36), -8.96, gateZ, 0.45, 2.08, 1.4)
		Build.box(
			station,
			identity,
			"Lattice guide",
			side * (half + 0.06),
			0,
			gateZ,
			0.27,
			20,
			0.76,
			iron,
			metal
		)
	end
	Build.slab(
		station,
		identity,
		"Deep gatehouse lintel and deck",
		-15,
		15,
		553.85,
		561,
		0,
		0.96,
		stone,
		rock
	)
	parapets(station, -15, 15, 0, 554.14)
	parapets(station, -15, 15, 0, 560.66)
	Build.box(
		station,
		identity,
		"Winch crossbar",
		0,
		10.0,
		gateZ,
		24.2,
		0.60,
		0.86,
		Build.Timber,
		Enum.Material.Wood
	)
	Build.box(station, identity, "Winding drum", 0, 9.75, gateZ, 4.4, 1.2, 1.2, iron, metal).Shape =
		Enum.PartType.Cylinder

	local leaf = Build.model(station, "Sliding iron grille")
	local barrier =
		Build.box(leaf, identity, "Gate collision plane", 0, grade + 4.25, gateZ, 22, 8.5, 0.26, iron, metal)
	barrier.Transparency, barrier.CastShadow = 1, false
	for i = -9, 9 do
		Build.box(
			leaf,
			identity,
			"Iron vertical bar",
			i * 1.18,
			grade + 4.25,
			gateZ,
			0.16,
			8.5,
			0.20,
			iron,
			metal,
			false
		)
	end
	for _, y in { 0.4, 3.6, 7.95 } do
		Build.box(
			leaf,
			identity,
			"Iron lattice crossband",
			0,
			grade + y,
			gateZ,
			22,
			0.24,
			0.25,
			iron,
			metal,
			false
		)
	end
	local positions = {}
	for _, bar in leaf:GetChildren() do
		positions[bar] = bar.CFrame
	end
	local controls = {}
	local overlaps = OverlapParams.new()
	overlaps.FilterType = Enum.RaycastFilterType.Include
	overlaps.MaxParts = 1
	local open = true

	local function setOpen(value)
		if not value then
			local occupants = {}
			for _, player in Players:GetPlayers() do
				if player.Character then
					table.insert(occupants, player.Character)
				end
			end
			overlaps.FilterDescendantsInstances = occupants
			if
				#occupants > 0
				and #workspace:GetPartBoundsInBox(
						CFrame.new(0, grade + 4.55, gateZ),
						Vector3.new(22.5, 9.4, 3.1),
						overlaps
					)
					> 0
			then
				return false
			end
		end
		open = value
		for part, closed in positions do
			part.CFrame = closed + Vector3.new(0, if value then Plan.Lift else 0, 0)
		end
		station:SetAttribute("Open", value)
		for _, p in controls do
			p.ActionText = if value then "Lower gate" else "Raise gate"
		end
		return true
	end
	for i, loc in { Vector3.new(13.0, -7, 547.6), Vector3.new(-13.0, -7, 563) } do
		local control = Build.part(
			station,
			"Gate operating post " .. i,
			CFrame.new(loc),
			Vector3.new(0.21, 0.21, 0.21),
			iron,
			metal,
			false
		)
		control.Transparency, control.CastShadow = 1, false
		local p = Instance.new("ProximityPrompt")
		p.ObjectText, p.RequiresLineOfSight, p.MaxActivationDistance = "South Gate winch", false, 8
		p.Parent = control
		p.Triggered:Connect(function()
			setOpen(not open)
		end)
		table.insert(controls, p)
	end
	setOpen(true)
	return { Model = station, Leaf = leaf, Barrier = barrier, Controls = controls, SetOpen = setOpen }
end

local function sentry(parent)
	local bay = Build.model(parent, "Sentry shelter")
	for _, x in { 15.52, 26.48 } do
		stoneBox(bay, "Guard bay sidewall", x, -5, Plan.SouthZ, 1.04, 10, 10)
	end
	stoneBox(bay, "Guard bay rear wall", 21, -5, 560.5, 10, 10, 1)
	Build.slab(bay, identity, "Sentry shelter roof and walk", 15, 27, 551, 561, 0, 0.7, stone, rock)
	parapets(bay, 15, 27, 0, 551.34)
	parapets(bay, 15, 27, 0, 560.66)
	Interior.bench(bay, CFrame.new(24.6, -10, 557))
	Build.lamp(bay, CFrame.new(16.66, -3.5, 555), Vector3.new(-0.72, 0.35, 0))
	return bay
end

function Works.addPaths(terrain)
	for _, name in Plan.Completed do
		terrain.CompletedSites[name] = true
	end
end

function Works.build(root)
	local walls = Build.model(root, "Vaeltharyn city defenses")
	curtain(walls, Plan.WestX)
	curtain(walls, Plan.EastX)
	shoulder(walls, Plan.WestX, -165.2, -165.5)
	shoulder(walls, 153.2, Plan.EastX, 153.5)
	southSpan(walls, -238, -15, false)
	parapets(walls, -228, -27.25, 0, 551.34)
	parapets(walls, -20.75, -15, 0, 551.34)
	southSpan(walls, 27, 211, true)
	southSpan(walls, 217, 242, false)
	parapets(walls, 217, 232, 0, 551.34)
	-- Build from the cap elevation upward. The D2 culvert cross-section stays open below it.
	southSpan(walls, 211, 217, true)
	local staircase = Plan.Stair
	local startY = City.grade(staircase.fromZ)
	stoneBox(
		walls,
		"Patrol stair foundation",
		staircase.x,
		(startY - 10) / 2,
		(staircase.fromZ + staircase.toZ) / 2,
		staircase.width,
		startY + 10,
		staircase.toZ - staircase.fromZ
	)
	Build.stair(
		walls,
		identity,
		"South curtain patrol stair",
		Vector3.new(staircase.x, startY, staircase.fromZ),
		Vector3.new(staircase.x, 0, staircase.toZ),
		staircase.width,
		staircase.steps
	)
	Build.slab(
		walls,
		identity,
		"South curtain stair landing",
		-27,
		-21,
		staircase.toZ,
		551,
		0,
		0.55,
		stone,
		rock
	)
	return { Model = walls, Gate = gatehouse(walls), Sentry = sentry(walls) }
end

return Works
