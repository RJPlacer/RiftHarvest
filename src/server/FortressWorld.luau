-- C9 reusable single-fortress builder; accepted fixed world coordinates.
-- Keep the sibling kit modules mapped beside this ModuleScript.
local Performance = require(script.Parent.FortressPerformance)
local World = {}
function World.build(options)
	options = options or {}
	local optimize = options.optimize ~= false
	local preview = options.preview == true
	local mode = if optimize then "Optimized" else "Baseline"
	assert(
		not workspace:FindFirstChild("C9 Fallen Fortress"),
		"C9 fortress already exists at the fixed origin"
	)
	-- C8: fallen variant of the accepted C7 fortress.
	-- X east, +Z south. Surface elevations in studs.
	local Lighting = game:GetService("Lighting")
	local MasonryKit = require(script.Parent.MasonryKit)
	local generationStart = os.clock()
	local root = Instance.new("Model")
	root.Name = "C9 Fallen Fortress"
	root:SetAttribute("C9Mode", mode)
	root.Parent = workspace
	local function group(name)
		local model = Instance.new("Folder")
		model.Name = name
		model.Parent = root
		return model
	end
	local terrain = group("Ground and elevated platforms")
	local paths = group("Circulation markings")
	local rooms = group("Military and service buildings")
	local reserves = group("Future defensive structures - noncolliding")
	local defenses = group("Curtain walls and access")
	local signs = group("Purpose labels")
	local report = group("AcceptanceReport")
	local stone = Color3.fromRGB(131, 128, 117)
	local road = Color3.fromRGB(176, 159, 130)
	local gold = Color3.fromRGB(184, 151, 91)
	local function part(parent, name, x, y, z, w, h, d, color, material, solid)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = Vector3.new(w, h, d)
		p.Position = Vector3.new(x, y, z)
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
	local function paint(parent, name, x, y, z, w, d, color)
		return part(parent, name, x, y + 0.035, z, w, 0.07, d, color, Enum.Material.SmoothPlastic, false)
	end
	local function label(name, purpose, x, y, z)
		local p = part(signs, name, x, y, z, 0.2, 0.2, 0.2, stone, Enum.Material.SmoothPlastic, false)
		p.Transparency = 1
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(230, 58)
		gui.AlwaysOnTop = false
		gui.MaxDistance = 55
		gui.Parent = p
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.TextColor3 = Color3.fromRGB(255, 246, 219)
		text.TextStrokeTransparency = 0.2
		text.Font = Enum.Font.GothamMedium
		text.TextScaled = true
		text.Text = name .. "\n" .. purpose
		text.Parent = gui
	end
	local UndergroundKit = require(script.Parent.UndergroundKit)
	UndergroundKit.surface(terrain)
	-- Main routes stay at grade. Colored markings are noncolliding and not raycast targets.
	paint(paths, "South main approach", 0, 0, 76, 18, 80, road)
	paint(paths, "Courtyard north-south west bypass", -23, 0, 10, 12, 76, road)
	paint(paths, "Courtyard north-south east bypass", 23, 0, 10, 12, 76, road)
	paint(paths, "North cross passage", 0, 0, -28, 58, 10, road)
	paint(paths, "South cross passage", 0, 0, 36, 58, 10, road)
	paint(paths, "East service route", 36, 0, 8, 12, 76, road)
	paint(paths, "West service route", -36, 0, 8, 12, 76, road)
	paint(paths, "Citadel approach", 0, 0, -30, 20, 6, road)
	-- Four corner tower interiors replace the C3 tower reservations.
	-- Gatehouse reservation replaced with actual construction below.
	-- Build the four service interiors inside their existing C5 reservations.
	local service = require(script.Parent.ServiceKit).build(rooms, MasonryKit)
	-- Elevated ancestral plaza, independent of the main defensive road. Two exits.
	part(terrain, "Ancestral Gate platform", 0, 1.2, 19, 26, 2.4, 18, stone, Enum.Material.Slate, true)
	paint(reserves, "Future Ancestral Gate centerline", 0, 2.4, 19, 14, 2, gold)
	label("Ancestral Gate plaza", "Centered portal; gameplay hookup deferred", 0, 6, 19)
	local function stairs(name, x, startZ, direction, width, count, rise, run)
		for step = 1, count do
			local top = step * rise
			local center = startZ + direction * ((step - 0.5) * run)
			part(terrain, name, x, top / 2, center, width, top, run, stone, Enum.Material.Slate, true)
		end
	end
	stairs("Ancestral south step", 0, 35.5, -1, 14, 6, 0.4, 1.25)
	stairs("Ancestral north step", 0, 2.5, 1, 14, 6, 0.4, 1.25)
	-- Raised citadel with continuous terrace, clear forecourt and room entry routes.
	part(terrain, "Citadel terrace foundation", 0, 3, -70, 78, 6, 44, stone, Enum.Material.Slate, true)
	stairs("Citadel grand stair", 0, -33, -1, 20, 12, 0.5, 1.25)
	paint(paths, "Citadel forecourt", 0, 6, -54, 74, 12, gold)
	-- Secure stair is now adjacent to the east side of the terrace; no cuts to C5 rooms.
	-- A wall walk is a load-bearing wall top, not a floating platform.
	-- Outer bounds X +/-112, Z +/-100. North wall joins both side walls.
	-- South wall ends at X +/-42; gatehouse spans the central 84 studs.
	local WALL_TOP = 12
	local WALL_DEPTH = 8
	local trim = Color3.fromRGB(151, 143, 129)
	local iron = Color3.fromRGB(75, 70, 63)
	local function wallRun(name, frame, length, seed)
		local model = Instance.new("Model")
		model.Name = name
		model.Parent = defenses
		MasonryKit.wall(model, frame, length, WALL_TOP, WALL_DEPTH, seed, true)
		-- Continuous non-slip walking surface, inset so there is no projecting lip at joins.
		part(
			model,
			"Wall walk paving",
			frame.Position.X,
			WALL_TOP - 0.08,
			frame.Position.Z,
			if math.abs(frame.RightVector.X) < 0.5 then WALL_DEPTH else length,
			0.20,
			if math.abs(frame.RightVector.X) < 0.5 then length else WALL_DEPTH,
			stone,
			Enum.Material.Cobblestone,
			true
		)
		return model
	end
	wallRun("North curtain", CFrame.new(0, 0, -96), 184, 190201)
	wallRun("West curtain", CFrame.new(-108, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 160, 190202)
	wallRun("East curtain", CFrame.new(108, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 160, 190203)
	wallRun("Southwest curtain", CFrame.new(-67, 0, 96), 50, 190204)
	wallRun("Southeast curtain", CFrame.new(67, 0, 96), 50, 190205)
	-- Each parapet is seated on the walk, with a continuous solid breastwork.
	-- Merlons interrupt only the upper course, not the safety barrier.
	local function parapet(name, x1, z1, x2, z2, outer)
		local dx, dz = x2 - x1, z2 - z1
		local length = math.sqrt(dx * dx + dz * dz)
		local axis = Vector3.new(dx / length, 0, dz / length)
		local center = Vector3.new((x1 + x2) / 2, WALL_TOP, (z1 + z2) / 2)
		local cf = CFrame.fromMatrix(center, axis, Vector3.yAxis)
		local model = Instance.new("Model")
		model.Name = name
		model.Parent = defenses
		local h = if outer then 2.8 else 3.2
		local function piece(pieceName, localX, y, w, height, depth, color)
			local p = part(model, pieceName, 0, 0, 0, w, height, depth, color, Enum.Material.Limestone, true)
			p.CFrame = cf * CFrame.new(localX, y, 0)
			return p
		end
		piece("Solid parapet breastwork", 0, h / 2, length, h, 0.85, stone)
		piece("Parapet coping", 0, h - 0.12, length, 0.24, 1.02, trim)
		-- Ashlar joints are represented by shallow stone blocks; no collision ridges on walk.
		local n = math.ceil(length / 3.6)
		for row = 1, 2 do
			local pitch = length / n
			local cuts = { -length / 2 }
			for i = 1, n - 1 do
				table.insert(cuts, -length / 2 + (i - (row - 1) * 0.5) * pitch)
			end
			table.insert(cuts, length / 2)
			for i = 1, #cuts - 1 do
				local a, b = cuts[i], cuts[i + 1]
				for _, side in { -1, 1 } do
					local p = piece(
						"Parapet ashlar facing",
						(a + b) / 2,
						(row - 0.5) * h / 2,
						b - a - 0.05,
						h / 2 - 0.08,
						0.12,
						stone:Lerp(trim, (i % 3) * 0.12)
					)
					p.CFrame *= CFrame.new(0, 0, side * 0.44)
					p.CanCollide, p.CanQuery = false, false
				end
			end
		end
		if outer then
			local count = math.max(1, math.floor(length / 6))
			local pitch = length / count
			for i = 1, count do
				local x = -length / 2 + (i - 0.5) * pitch
				piece("Defensive merlon", x, h + 0.85, pitch * 0.60, 1.7, 0.85, stone)
				piece("Merlon cap", x, h + 1.66, pitch * 0.60 + 0.12, 0.22, 1.02, trim)
			end
		end
	end
	-- Wall walks terminate at actual tower doors; inner edge leaves stair access openings.
	parapet("North outer battlements", -92, -99.5, 92, -99.5, true)
	parapet("North inner safety parapet", -92, -92.5, 92, -92.5, false)
	for _, side in { -1, 1 } do
		parapet("Side outer battlements", side * 111.5, -80, side * 111.5, 80, true)
		parapet("Side inner north section", side * 104.5, -80, side * 104.5, -19.4, false)
		parapet("Side inner south section", side * 104.5, -12.9, side * 104.5, 80, false)
		parapet("South outer battlements", side * 42.6, 99.5, side * 92, 99.5, true)
		parapet("South inner safety parapet", side * 42.6, 92.5, side * 92, 92.5, false)
		-- Buttresses outside the wall distribute lateral loads; their backing meets the wall core.
		for _, z in { -65, -32, 0, 32, 65 } do
			MasonryKit.buttress(
				defenses,
				CFrame.new(side * 112, 0, z) * CFrame.Angles(0, side * math.pi / 2, 0),
				4.8,
				10,
				3.6,
				true
			)
		end
		for _, x in { 38, 76 } do
			if x == 76 then
				MasonryKit.buttress(defenses, CFrame.new(side * x, 0, 100), 4.8, 10, 3.6, true)
			end
			MasonryKit.buttress(
				defenses,
				CFrame.new(side * x, 0, -100) * CFrame.Angles(0, math.pi, 0),
				4.8,
				10,
				3.6,
				true
			)
		end
	end
	-- Stairs: 24 half-stud rises, 1.1-stud runs, 6-stud width. The final landing
	-- turns toward the wall through a real break in its inner parapet.
	local function railBetween(name, a, b)
		local delta = b - a
		local p = part(defenses, name, 0, 0, 0, 0.24, 0.24, delta.Magnitude, iron, Enum.Material.Metal, true)
		p.CFrame = CFrame.lookAt((a + b) / 2, b)
	end
	for _, side in { -1, 1 } do
		local x = side * 98
		for step = 1, 24 do
			local y = step * 0.5
			local z = 13.5 - (step - 0.5) * 1.1
			part(defenses, "Wall stair tread", x, y / 2, z, 6, y, 1.1, stone, Enum.Material.Limestone, true)
		end
		-- Full-depth stone landing and attached bridge; overlap at top ensures continuous collision.
		part(
			defenses,
			"Wall stair turning landing",
			x,
			6,
			-16.15,
			6,
			12,
			6.5,
			stone,
			Enum.Material.Limestone,
			true
		)
		part(
			defenses,
			"Wall walk connection",
			side * 104.5,
			6,
			-16.15,
			7,
			12,
			6.5,
			stone,
			Enum.Material.Limestone,
			true
		)
		for _, edge in { -1, 1 } do
			local rx = x + edge * 2.8
			railBetween("Sloping stair handrail", Vector3.new(rx, 3.6, 13.5), Vector3.new(rx, 15.1, -12.9))
			railBetween(
				"Intermediate stair guardrail",
				Vector3.new(rx, 1.9, 13.5),
				Vector3.new(rx, 13.6, -12.9)
			)
			for step = 1, 24, 2 do
				local y = step * 0.5
				local z = 13.5 - (step - 0.5) * 1.1
				part(
					defenses,
					"Stair handrail post",
					rx,
					y + 1.5,
					z,
					0.24,
					3,
					0.24,
					iron,
					Enum.Material.Metal,
					true
				)
			end
		end
		-- Guard the landing perimeter, but not the stair entry or exit to the wall walk.
		parapet("Landing courtyard edge", side * 95.45, -19.0, side * 95.45, -12.9, false)
		parapet("Landing north edge", side * 95.45, -19.0, side * 104.5, -19.0, false)
		parapet("Landing south bridge edge", side * 101.0, -13.3, side * 104.5, -13.3, false)
		label("Battlement access", "Stairs to wall walk and corner lookout", x, 4.5, 18)
	end
	-- C3 gatehouse: guardrooms flank a clear passage; upper floor contains a gate slot.
	local TweenService = game:GetService("TweenService")
	local gatehouse = group("Functional southern gatehouse")
	local mechanism = Instance.new("Model")
	mechanism.Name = "Moving portcullis"
	mechanism.Parent = gatehouse
	local oak = Color3.fromRGB(91, 62, 40)
	local darkIron = Color3.fromRGB(57, 55, 52)
	local function block(name, x, y, z, w, h, d, shade, material, solid)
		return part(gatehouse, name, x, y, z, w, h, d, shade, material, solid)
	end
	local function masonry(name, x, y, z, w, h, d, seed, rotate)
		local model = Instance.new("Model")
		model.Name = name
		model.Parent = gatehouse
		local frame = CFrame.new(x, y, z) * CFrame.Angles(0, rotate, 0)
		MasonryKit.wall(model, frame, w, h, d, seed, false)
	end
	-- Enclosure first follows the room and circulation footprint. Wing walls are 2 studs thick.
	for _, side in { -1, 1 } do
		local x = side * 27
		masonry("Guardroom southern wall", x, 0, 103, 30, 12, 2, 190301 + side, 0)
		masonry("Guardroom northern wall", x, 0, 65, 30, 12, 2, 190305 + side, 0)
		masonry("Guardroom exterior flank", side * 41, 0, 84, 36, 12, 2, 190309 + side, math.pi / 2)
		-- Entry faces the main passage: a 12-stud gap, from Z 78 to 90.
		masonry("Guardroom passage jamb north", side * 13, 0, 71.5, 13, 12, 2, 190313 + side, math.pi / 2)
		masonry("Guardroom passage jamb south", side * 13, 0, 96.5, 13, 12, 2, 190317 + side, math.pi / 2)
		block("Guardroom entry lintel", side * 13, 10.8, 84, 2, 2.4, 12, stone, Enum.Material.Limestone, true)
		-- Work bench and storage occupy the outer side, away from entry and stair.
		block("Guard bench top", side * 38, 2.0, 81, 2.4, 0.4, 6, oak, Enum.Material.WoodPlanks, true)
		for _, zz in { 79, 83 } do
			block("Guard bench leg", side * 38, 0.9, zz, 1.8, 1.8, 0.55, oak, Enum.Material.Wood, true)
		end
		block("Guard supply chest", side * 38, 1, 91, 2.6, 2, 3.6, oak, Enum.Material.WoodPlanks, true)
	end
	-- Upper floor top is exactly at the C2 wall-walk elevation, 12 studs.
	local function deck(name, x, z, w, d)
		block(name, x, 11.65, z, w, 0.7, d, trim, Enum.Material.Cobblestone, true)
	end
	deck("East guardroom upper deck", 27, 84, 30, 40)
	-- West stair aperture: X -36..-28, Z 71..98. Deck is split into four rectangles.
	deck("West deck inner walkway", -20, 84, 16, 40)
	deck("West deck outer strip", -39, 84, 6, 40)
	deck("West stair top landing", -32, 67.5, 8, 7)
	deck("West stair rear deck", -32, 101, 8, 6)
	-- Slot separates central floor into north and south sections; both wings bypass it.
	deck("Winch chamber north floor", 0, 79.65, 24, 31.3)
	deck("Winch chamber south floor", 0, 100.35, 24, 7.3)
	-- Walkable stair along the west guardroom, clear from the bench and entrance.
	for step = 1, 24 do
		local y = step * 0.5
		block(
			"Gatehouse stair tread",
			-32,
			y / 2,
			97 - (step - 0.5) * 1.1,
			6,
			y,
			1.1,
			stone,
			Enum.Material.Limestone,
			true
		)
	end
	block("Stair upper turning landing", -32, 6, 70, 6, 12, 1.2, stone, Enum.Material.Limestone, true)
	local function gateRail(name, a, b)
		local p = block(name, 0, 0, 0, 0.24, 0.24, (b - a).Magnitude, darkIron, Enum.Material.Metal, true)
		p.CFrame = CFrame.lookAt((a + b) / 2, b)
	end
	for _, xx in { -34.8, -29.2 } do
		gateRail("Gatehouse stair handrail", Vector3.new(xx, 3.2, 97), Vector3.new(xx, 15.2, 70.6))
		for step = 2, 24, 2 do
			block(
				"Gatehouse handrail support",
				xx,
				step * 0.5 + 1.5,
				97 - (step - 0.5) * 1.1,
				0.24,
				3,
				0.24,
				darkIron,
				Enum.Material.Metal,
				true
			)
		end
	end
	-- Solid guards at upper stair aperture, leaving the northern landing open.
	block("Stair aperture inner guard", -27.9, 13.5, 84.5, 0.35, 3, 27, stone, Enum.Material.Limestone, true)
	block("Stair aperture outer guard", -36.1, 13.5, 84.5, 0.35, 3, 27, stone, Enum.Material.Limestone, true)
	block("Stair aperture rear guard", -32, 13.5, 98, 8, 3, 0.35, stone, Enum.Material.Limestone, true)
	-- Upper enclosure: side doors open directly onto the C2 wall walks at Z 96.
	for _, side in { -1, 1 } do
		masonry("Gatehouse upper flank north", side * 41, 12, 77, 26, 13, 2, 190321 + side, math.pi / 2)
		masonry("Gatehouse upper flank south", side * 41, 12, 102, 4, 13, 2, 190325 + side, math.pi / 2)
		block("Wall-walk doorway header", side * 41, 22.5, 94, 2, 5, 8, stone, Enum.Material.Limestone, true)
	end
	-- Front and rear upper walls have two narrow light openings, not a sealed dark room.
	for _, zz in { 65, 103 } do
		for _, xx in { -33, 0, 33 } do
			local w = if xx == 0 then 42 else 12
			masonry("Upper gatehouse masonry", xx, 12, zz, w, 13, 2, 190330 + math.floor(xx + zz), 0)
		end
		for _, xx in { -24, 24 } do
			block("Upper slit sill", xx, 14, zz, 6, 4, 2, stone, Enum.Material.Limestone, true)
			block("Upper slit lintel", xx, 22.5, zz, 6, 5, 2, stone, Enum.Material.Limestone, true)
			block(
				"Upper slit left jamb",
				xx - 2.4,
				18.25,
				zz,
				1.2,
				4.5,
				2,
				stone,
				Enum.Material.Limestone,
				true
			)
			block(
				"Upper slit right jamb",
				xx + 2.4,
				18.25,
				zz,
				1.2,
				4.5,
				2,
				stone,
				Enum.Material.Limestone,
				true
			)
		end
	end
	for _, xx in { -15, 15 } do
		for _, zz in { 70, 101 } do
			block("Upper roof support pier", xx, 18.5, zz, 1.3, 13, 1.3, stone, Enum.Material.Limestone, true)
		end
		block("Longitudinal roof girder", xx, 24.0, 85.5, 1.3, 1, 33, oak, Enum.Material.Wood, true)
	end
	-- Roof is a supported flat timber ceiling with a stone protective cap.
	block("Gatehouse roof deck", 0, 25.5, 84, 84, 1, 40, stone, Enum.Material.Slate, true)
	for _, zz in { 68, 76, 84, 92, 100 } do
		block("Roof bearing beam", 0, 24.6, zz, 82, 0.8, 0.8, oak, Enum.Material.Wood, true)
	end
	-- Broad low segmental arch: rise is constrained by the operating floor above.
	for _, zz in { 65, 103 } do
		for j = 0, 23 do
			local a = -12 + j
			local b = a + 1
			local mid = (a + b) / 2
			local top = 9 + 2.2 * (1 - (mid / 12) ^ 2)
			block(
				"Segmental gateway stone",
				mid,
				(top + 12) / 2,
				zz,
				1.025,
				12 - top,
				2,
				stone,
				Enum.Material.Limestone,
				true
			)
		end
		block("Gateway crown course", 0, 11.8, zz, 26, 0.4, 2.4, trim, Enum.Material.Limestone, true)
	end
	-- Slot is one stud either side of gate plane. Recessed guides straddle its edges.
	for _, side in { -1, 1 } do
		for _, zz in { 95.35, 96.65 } do
			block(
				"Stone gate guide cheek",
				side * 12.45,
				12.3,
				zz,
				0.8,
				24.6,
				0.48,
				stone,
				Enum.Material.Limestone,
				true
			)
		end
		block(
			"Iron gate guide track",
			side * 12.6,
			12.3,
			96,
			0.3,
			24.6,
			0.7,
			darkIron,
			Enum.Material.Metal,
			true
		)
	end
	-- Slot guards prevent entry into the mechanism but leave walkways on both sides.
	for _, zz in { 95.0, 97.0 } do
		block("Mechanism safety rail", 0, 13.6, zz, 24, 0.3, 0.25, darkIron, Enum.Material.Metal, true)
		for _, xx in { -11, -6, 0, 6, 11 } do
			block("Mechanism safety post", xx, 12.9, zz, 0.25, 1.8, 0.25, darkIron, Enum.Material.Metal, true)
		end
	end
	-- Grid is rectangular because it retracts above the arch; moving bars and spikes share one travel value.
	local gatePieces = {}
	local function gridPart(name, x, y, w, h, d, shade, mat)
		local p = part(mechanism, name, x, y, 96, w, h, d, shade, mat, true)
		table.insert(gatePieces, { p = p, closed = p.CFrame })
		return p
	end
	local closedHeight = 11.5
	for i = 0, 12 do
		local x = -12 + i * 2
		gridPart("Iron-shod oak vertical bar", x, 6.0, 0.32, 11, 0.45, oak, Enum.Material.Wood)
		local tip = Instance.new("WedgePart")
		tip.Name = "Pointed iron shoe"
		tip.Size = Vector3.new(0.36, 0.65, 0.48)
		tip.CFrame = CFrame.new(x, 0.325, 96) * CFrame.Angles(math.pi, 0, 0)
		tip.Anchored = true
		tip.CanTouch = false
		tip.Color = darkIron
		tip.Material = Enum.Material.Metal
		tip.Parent = mechanism
		table.insert(gatePieces, { p = tip, closed = tip.CFrame })
	end
	for _, y in { 1.1, 3.5, 6.0, 8.5, 11.25 } do
		gridPart("Iron reinforced cross rail", 0, y, 24.4, 0.42, 0.68, darkIron, Enum.Material.Metal)
	end
	local barrier =
		gridPart("Closed gate collision panel", 0, 5.75, 24, 11.5, 0.30, darkIron, Enum.Material.Metal)
	barrier.Transparency = 1
	barrier.CastShadow = false
	local lift = 12.0
	local travel = Instance.new("NumberValue")
	travel.Name = "GateLift"
	travel.Value = lift
	travel.Parent = mechanism
	local chains = {}
	for _, xx in { -7, 7 } do
		local chain = block("Lifting chain", xx, 24, 96, 0.23, 1, 0.23, darkIron, Enum.Material.Metal, false)
		table.insert(chains, chain)
	end
	local drum = block("Winch winding drum", 0, 24.15, 96, 18, 0.65, 0.65, oak, Enum.Material.Wood, false)
	local wheel = block(
		"Winch operating crossbar",
		-9.8,
		23.4,
		96,
		0.24,
		2.5,
		0.35,
		darkIron,
		Enum.Material.Metal,
		false
	)
	-- Accessible waist-high hand crank, connected visually to winding shaft by vertical gearing.
	block("Winch support frame", -9.8, 18, 92, 0.8, 12, 0.8, oak, Enum.Material.Wood, true)
	local control =
		block("Protected winch handle", -8.8, 15, 92, 1.5, 0.4, 0.4, darkIron, Enum.Material.Metal, true)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Gatehouse winch"
	prompt.ActionText = "Lower gate"
	prompt.MaxActivationDistance = 6
	prompt.RequiresLineOfSight = true
	prompt.Parent = control
	block("Emergency lever pedestal", 17, 1.1, 82, 0.8, 2.2, 0.8, oak, Enum.Material.Wood, true)
	local emergency =
		block("Guardroom emergency lever", 17, 3, 82, 0.4, 1.2, 0.4, darkIron, Enum.Material.Metal, true)
	local backupPrompt = Instance.new("ProximityPrompt")
	backupPrompt.ObjectText = "Guardroom gate control"
	backupPrompt.ActionText = "Lower gate"
	backupPrompt.MaxActivationDistance = 5
	backupPrompt.RequiresLineOfSight = true
	backupPrompt.Parent = emergency
	local function updateGate()
		local v = travel.Value
		for _, entry in gatePieces do
			entry.p.CFrame = entry.closed + Vector3.new(0, v, 0)
		end
		for _, chain in chains do
			local bottom = closedHeight + v
			local height = math.max(0.15, 24.15 - bottom)
			chain.Size = Vector3.new(0.23, height, 0.23)
			chain.Position = Vector3.new(chain.Position.X, bottom + height / 2, 96)
		end
		drum.CFrame = CFrame.new(0, 24.15, 96) * CFrame.Angles(v * 0.8, 0, 0)
		wheel.CFrame = CFrame.new(-9.8, 23.4, 96) * CFrame.Angles(v * 0.8, 0, 0)
	end
	travel:GetPropertyChangedSignal("Value"):Connect(updateGate)
	local occupancy = OverlapParams.new()
	occupancy.FilterType = Enum.RaycastFilterType.Exclude
	occupancy.FilterDescendantsInstances = { root }
	local function occupied()
		for _, p in workspace:GetPartBoundsInBox(CFrame.new(0, 5.6, 96), Vector3.new(25, 11.2, 5), occupancy) do
			local model = p:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then
				return true
			end
		end
		return false
	end
	local busy = false
	local function setCollision(enabled)
		for _, entry in gatePieces do
			entry.p.CanCollide = enabled
			entry.p.CanQuery = enabled
		end
	end
	local function toggleGate()
		if busy then
			return
		end
		local closing = travel.Value > lift / 2
		if closing and occupied() then
			return
		end
		busy = true
		prompt.Enabled = false
		backupPrompt.Enabled = false
		setCollision(false)
		local goal = if closing then 0 else lift
		local tween = TweenService:Create(
			travel,
			TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ Value = goal }
		)
		tween:Play()
		while tween.PlaybackState == Enum.PlaybackState.Playing do
			if closing and occupied() then
				tween:Cancel()
				goal = lift
				local reopen = TweenService:Create(travel, TweenInfo.new(2), { Value = lift })
				reopen:Play()
				reopen.Completed:Wait()
				break
			end
			task.wait(0.05)
		end
		if goal == 0 and occupied() then
			goal = lift
		end
		travel.Value = goal
		updateGate()
		setCollision(true)
		local action = if goal == 0 then "Raise gate" else "Lower gate"
		prompt.ActionText = action
		backupPrompt.ActionText = action
		prompt.Enabled = true
		backupPrompt.Enabled = true
		busy = false
	end
	prompt.Triggered:Connect(toggleGate)
	backupPrompt.Triggered:Connect(toggleGate)
	updateGate()
	setCollision(true)
	label("South gatehouse", "Operating room above; guarded access via stairs", 0, 7, 59)

	-- C4: four corner towers. Local X and Z point outward from the courtyard.
	-- Interior geometry (circulation and furniture) is laid out before the masonry shell.
	local towers = group("Functional corner watchtowers")
	do
		local timber = Color3.fromRGB(102, 76, 52)
		local towerIron = Color3.fromRGB(67, 65, 60)
		local towerStone = Color3.fromRGB(145, 138, 123)
		local function buildTower(sx, sz, towerName, purpose, seed)
			local model = Instance.new("Model")
			model.Name, model.Parent = towerName, towers
			model:SetAttribute("Purpose", purpose)
			model:SetAttribute("WallWalkElevation", 12)
			model:SetAttribute("LookoutElevation", 24)
			local function world(u, y, v)
				return Vector3.new(sx * (108 + u), y, sz * (96 + v))
			end
			local function piece(name, u, y, v, w, h, d, shade, mat, solid)
				local pos = world(u, y, v)
				return part(model, name, pos.X, pos.Y, pos.Z, w, h, d, shade, mat, solid)
			end
			local function towerDeck(name, u, v, w, d, top)
				piece(name, u, top - 0.35, v, w, 0.7, d, towerStone, Enum.Material.Cobblestone, true)
			end
			local function beam(name, a, b, w, h, shade, mat)
				local center = (a + b) / 2
				local p =
					part(model, name, center.X, center.Y, center.Z, w, h, (b - a).Magnitude, shade, mat, true)
				p.CFrame = CFrame.lookAt(center, b)
			end
			local function rail(name, u1, v1, u2, v2, y)
				for _, offset in { 1.4, 2.9 } do
					beam(
						name,
						world(u1, y + offset, v1),
						world(u2, y + offset, v2),
						0.22,
						0.22,
						towerIron,
						Enum.Material.Metal
					)
				end
				local length = math.sqrt((u2 - u1) ^ 2 + (v2 - v1) ^ 2)
				local n = math.max(1, math.ceil(length / 3))
				for j = 0, n do
					local a = j / n
					piece(
						"Guardrail post",
						u1 + (u2 - u1) * a,
						y + 1.5,
						v1 + (v2 - v1) * a,
						0.22,
						3,
						0.22,
						towerIron,
						Enum.Material.Metal,
						true
					)
				end
			end
			-- Ground: service entry at U=-9; U<0 is the unobstructed guardroom/transfer aisle.
			-- Slab on grade, sunk flush, no threshold step.
			towerDeck("Ground guardroom paving", 0, 0, 32, 32, 0)
			for _, top in { 12, 24 } do
				-- Opening U=1..14.5, V=-8..11.2. Four slabs form a continuous safe floor around it.
				towerDeck("Transfer aisle deck", -7.5, 0, 17, 32, top)
				towerDeck("Outer bearing strip", 15.25, 0, 1.5, 32, top)
				towerDeck("Stair arrival and departure landing", 7.75, -12, 13.5, 8, top)
				towerDeck("Rear deck", 7.75, 13.6, 13.5, 4.8, top)
				-- Inner and rear aperture edges only; the south edge is the actual stair entrance/exit.
				rail("Stairwell inner guard", 1.15, -8, 1.15, 11.2, top)
				rail("Stairwell outer guard", 14.35, -8, 14.35, 11.2, top)
				rail("Stairwell rear guard", 1.15, 11.15, 14.35, 11.15, top)
				if top == 24 then
					rail("Unused upper flight edge guard", 1.15, -8, 7.1, -8, top)
				end
			end
			-- Switchback pairs. Each flight has 12 half-stud rises and 1.1-stud runs.
			-- First flight goes outward; second returns to the courtyard-facing landing.
			for _, base in { 0, 12 } do
				towerDeck("Six-stud half landing", 7.75, 8.2, 13.5, 6, base + 6)
				for _, flight in { { 4, -8, 1, 0 }, { 10.6, 5.2, -1, 6 } } do
					local u, startV, dir, startY = flight[1], flight[2], flight[3], base + flight[4]
					for step = 1, 12 do
						local v = startV + dir * (step - 0.5) * 1.1
						local y = startY + step * 0.5
						piece(
							"Tower stair tread",
							u,
							y - 0.22,
							v,
							5.6,
							0.44,
							1.1,
							timber,
							Enum.Material.WoodPlanks,
							true
						)
					end
					for _, edge in { -1, 1 } do
						local railU = u + edge * 2.62
						beam(
							"Load-bearing stair stringer",
							world(railU, startY - 0.18, startV),
							world(railU, startY + 5.82, startV + dir * 13.2),
							0.38,
							0.65,
							timber,
							Enum.Material.Wood
						)
						for _, offset in { 1.5, 3 } do
							beam(
								"Sloping stair rail",
								world(railU, startY + offset, startV),
								world(railU, startY + 6 + offset, startV + dir * 13.2),
								0.22,
								0.22,
								towerIron,
								Enum.Material.Metal
							)
						end
						for step = 2, 12, 2 do
							piece(
								"Stair rail support",
								railU,
								startY + step * 0.5 + 1.5,
								startV + dir * (step - 0.5) * 1.1,
								0.22,
								3,
								0.22,
								towerIron,
								Enum.Material.Metal,
								true
							)
						end
					end
				end
				rail("Half landing rear guard", 1.15, 11.1, 14.35, 11.1, base + 6)
				rail("Half landing inner guard", 1.15, 5.2, 1.15, 11.1, base + 6)
				rail("Half landing outer guard", 14.35, 5.2, 14.35, 11.1, base + 6)
			end
			-- Decks bear on walls and an interior timber girder supported at the edge of the aisle.
			for _, top in { 12, 24 } do
				piece(
					"Longitudinal floor girder",
					0.45,
					top - 0.95,
					0,
					0.8,
					0.8,
					28,
					timber,
					Enum.Material.Wood,
					true
				)
				for _, v in { -5.6, 12.5 } do
					piece(
						"Floor bearing post",
						0.45,
						top - 6.45,
						v,
						0.65,
						11.1,
						0.65,
						timber,
						Enum.Material.Wood,
						true
					)
				end
			end
			-- Mid-landing supported by masonry piers outside the stair clear widths.
			for _, u in { 1.2, 13.95 } do
				piece(
					"Landing bearing pier",
					u,
					8.8,
					10.7,
					0.65,
					17.6,
					0.65,
					towerStone,
					Enum.Material.Limestone,
					true
				)
			end
			-- Storage and work surfaces occupy the wall-side pockets, not the traffic aisle.
			for _, base in { 0, 12 } do
				piece(
					"Guard bench seat",
					-12.4,
					base + 1.9,
					5.8,
					2,
					0.35,
					5.2,
					timber,
					Enum.Material.WoodPlanks,
					true
				)
				for _, v in { 4.1, 7.5 } do
					piece(
						"Bench support",
						-12.4,
						base + 0.82,
						v,
						1.6,
						1.64,
						0.45,
						timber,
						Enum.Material.Wood,
						true
					)
				end
				piece(
					"Equipment chest",
					-11.9,
					base + 1,
					11,
					2.4,
					2,
					3.2,
					timber,
					Enum.Material.WoodPlanks,
					true
				)
				piece(
					"Chest iron band",
					-11.9,
					base + 2.04,
					11,
					2.5,
					0.08,
					0.24,
					towerIron,
					Enum.Material.Metal,
					false
				)
				piece(
					"Weapon rack upright",
					-12.9,
					base + 2.7,
					-5.8,
					0.45,
					5.4,
					0.45,
					timber,
					Enum.Material.Wood,
					true
				)
				piece(
					"Weapon rack upright",
					-12.9,
					base + 2.7,
					-2.8,
					0.45,
					5.4,
					0.45,
					timber,
					Enum.Material.Wood,
					true
				)
				piece(
					"Weapon rack crosspiece",
					-12.9,
					base + 3.1,
					-4.3,
					0.55,
					0.45,
					3.5,
					timber,
					Enum.Material.Wood,
					true
				)
				for j = 0, 2 do
					piece(
						"Stored practice spear shaft",
						-12.7,
						base + 2.5,
						-5.3 + j,
						0.12,
						4.6,
						0.12,
						timber,
						Enum.Material.Wood,
						false
					)
				end
				local lamp = piece(
					"Guard lantern housing",
					-13.4,
					base + 7.5,
					9,
					0.6,
					0.8,
					0.6,
					Color3.fromRGB(212, 161, 83),
					Enum.Material.Glass,
					false
				)
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(255, 196, 120)
				light.Range, light.Brightness = 14, 1.1
				light.Parent = lamp
			end
			-- Masonry wall bands: openings are omitted from actual solid wall geometry.
			-- Interior faces at local +/-14; external faces at +/-16. X-inner and Z-inner
			-- each receive a wall-walk doorway on level 12. Only Z-inner has a ground door.
			local segmentId = 0
			local function masonryBand(axis, edge, a, b, y0, y1)
				if b - a < 0.01 or y1 - y0 < 0.01 then
					return
				end
				local middle = (a + b) / 2
				local w, h = b - a, y1 - y0
				local pos = if axis == "X" then world(edge, y0, middle) else world(middle, y0, edge)
				local cf = CFrame.new(pos) * CFrame.Angles(0, if axis == "X" then math.pi / 2 else 0, 0)
				segmentId += 1
				if w >= 4 and h >= 2 then
					MasonryKit.wall(model, cf, w, h, 2, seed + segmentId, false)
				else
					if axis == "X" then
						piece(
							"Stone jamb or header",
							edge,
							(y0 + y1) / 2,
							middle,
							2,
							h,
							w,
							towerStone,
							Enum.Material.Limestone,
							true
						)
					else
						piece(
							"Stone jamb or header",
							middle,
							(y0 + y1) / 2,
							edge,
							w,
							h,
							2,
							towerStone,
							Enum.Material.Limestone,
							true
						)
					end
				end
			end
			local function wallWithOpening(axis, edge, lo, hi, y0, y1, a, b, bottom, top)
				masonryBand(axis, edge, lo, a, y0, y1)
				masonryBand(axis, edge, b, hi, y0, y1)
				masonryBand(axis, edge, a, b, y0, bottom)
				masonryBand(axis, edge, a, b, top, y1)
			end
			-- X walls run 28 studs between Z wall end faces. Z walls close the corners.
			masonryBand("X", -15, -14, 14, 0, 12)
			wallWithOpening("X", -15, -14, 14, 12, 24, -4, 4, 12, 21)
			wallWithOpening("Z", -15, -16, 16, 0, 12, -12, -6, 0, 9)
			wallWithOpening("Z", -15, -16, 16, 12, 24, -4, 4, 12, 21)
			for _, level in { 0, 12 } do
				wallWithOpening("X", 15, -14, 14, level, level + 12, -11.9, -10.1, level + 4.2, level + 8.2)
				wallWithOpening("Z", 15, -16, 16, level, level + 12, -0.9, 0.9, level + 4.2, level + 8.2)
			end
			-- Ground footing stays below grade. External projections terminate at the tower corners.
			for _, edge in { -15, 15 } do
				MasonryKit.foundation(model, CFrame.new(world(0, -0.8, edge)), 32, 0.8, 2.8)
				MasonryKit.foundation(
					model,
					CFrame.new(world(edge, -0.8, 0)) * CFrame.Angles(0, math.pi / 2, 0),
					28,
					0.8,
					2.8
				)
			end
			-- Visible external plinths explain the load-bearing base without obstructing entries.
			MasonryKit.foundation(model, CFrame.new(world(0, 0, 15)), 32, 0.8, 3.2)
			MasonryKit.foundation(
				model,
				CFrame.new(world(15, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0),
				28,
				0.8,
				3.2
			)
			-- Roof is the observation level. Breastwork protects every edge, with spaced merlons.
			for _, edge in { -15.4, 15.4 } do
				for _, axis in { "X", "Z" } do
					local function rooftop(name, along, y, w, h, d)
						if axis == "X" then
							piece(name, edge, y, along, d, h, w, towerStone, Enum.Material.Limestone, true)
						else
							piece(name, along, y, edge, w, h, d, towerStone, Enum.Material.Limestone, true)
						end
					end
					rooftop("Lookout breastwork", 0, 25.45, 32, 2.9, 1.2)
					rooftop("Lookout coping", 0, 26.9, 32, 0.3, 1.5)
					for j = 0, 5 do
						rooftop("Defensive merlon", -13.3 + j * 5.32, 27.85, 3.1, 1.7, 1.2)
						rooftop("Merlon cap", -13.3 + j * 5.32, 28.75, 3.35, 0.22, 1.45)
					end
				end
			end
			local marker = world(-8, 4, -7)
			label(towerName, purpose, marker.X, marker.Y, marker.Z)
		end
		buildTower(-1, -1, "Northwest watchtower", "Observe northwest approaches and citadel flank", 190401)
		buildTower(1, -1, "Northeast watchtower", "Observe northeast approaches and citadel flank", 190501)
		buildTower(-1, 1, "Southwest watchtower", "Watch southern approach and gate flank", 190601)
		buildTower(1, 1, "Southeast watchtower", "Watch southern approach and gate flank", 190701)
	end

	local citadel =
		require(script.Parent.CitadelKit).build(root, MasonryKit, require(script.Parent.OpeningKit))

	local underground = UndergroundKit.build(root)
	local ruinStats = require(script.Parent.FortressRuinKit).apply(
		root,
		defenses,
		towers,
		gatehouse,
		citadel,
		service,
		underground.root
	)
	local advancedStats = require(script.Parent.AdvancedFortressWear).apply(
		root,
		defenses,
		towers,
		citadel,
		service,
		gatehouse,
		underground.root
	)
	if preview then
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "South approach arrival"
		spawn.Size = Vector3.new(6, 0.2, 6)
		spawn.Position = Vector3.new(0, 0.1, 113)
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.CanQuery = false
		spawn.Parent = root
		Lighting.ClockTime = 14
		Lighting.Brightness = 2.5
		Lighting.Ambient = Color3.fromRGB(131, 124, 114)
		Lighting.OutdoorAmbient = Color3.fromRGB(160, 156, 146)
		-- Optional lighting inspection without changing the accepted route geometry.
		local inspectionAnchor = part(
			root,
			"Day and night inspection",
			-7,
			1.3,
			113,
			0.45,
			2.6,
			0.45,
			stone,
			Enum.Material.Slate,
			false
		)
		local nightPrompt = Instance.new("ProximityPrompt")
		nightPrompt.ObjectText, nightPrompt.ActionText = "Lighting inspection", "Switch to night"
		nightPrompt.MaxActivationDistance = 12
		nightPrompt.Parent = inspectionAnchor
		local nightMode = false
		nightPrompt.Triggered:Connect(function()
			nightMode = not nightMode
			Lighting.ClockTime = if nightMode then 0 else 14
			Lighting.Brightness = if nightMode then 1.6 else 2.5
			Lighting.Ambient = if nightMode
				then Color3.fromRGB(94, 98, 112)
				else Color3.fromRGB(131, 124, 114)
			Lighting.OutdoorAmbient = if nightMode
				then Color3.fromRGB(106, 115, 130)
				else Color3.fromRGB(160, 156, 146)
			nightPrompt.ActionText = if nightMode then "Switch to day" else "Switch to night"
		end)
	end
	local buildMs = (os.clock() - generationStart) * 1000
	local optimizationStart = os.clock()
	local profile = Performance.apply(root, citadel, optimize)
	local optimizationMs = (os.clock() - optimizationStart) * 1000
	-- Automated checks sample actual physical surfaces and standing headroom.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances =
		{ terrain, rooms, defenses, gatehouse, towers, citadel, underground.root }
	params.RespectCanCollide = true
	local passed, failed = 0, 0
	local function check(name, ok, detail)
		local v = Instance.new("StringValue")
		v.Name = name
		v.Value = (if ok then "PASS: " else "FAIL: ") .. detail
		v.Parent = report
		if ok then
			passed += 1
		else
			failed += 1
		end
		print("[C9] " .. name .. " | " .. v.Value)
	end
	local function sample(x, z, y)
		local hit = workspace:Raycast(Vector3.new(x, y + 2, z), Vector3.new(0, -4, 0), params)
		if not hit or math.abs(hit.Position.Y - y) > 0.12 then
			return false
		end
		-- Require eight studs above the floor. The ray starts above the floor
		-- and may hit the underside of a lintel at the clearance boundary.
		local overhead = workspace:Raycast(Vector3.new(x, y + 0.15, z), Vector3.new(0, 8, 0), params)
		return overhead == nil or overhead.Position.Y >= y + 8 - 0.002
	end
	local function route(name, x1, z1, x2, z2, y, halfWidth)
		local dx, dz = x2 - x1, z2 - z1
		local length = math.sqrt(dx * dx + dz * dz)
		local nx, nz = -dz / length, dx / length
		local count = math.max(1, math.ceil(length / 2))
		local tested, bad = 0, 0
		for i = 0, count do
			for _, offset in { -halfWidth, 0, halfWidth } do
				local t = i / count
				tested += 1
				if not sample(x1 + dx * t + nx * offset, z1 + dz * t + nz * offset, y) then
					bad += 1
				end
			end
		end
		check(name, bad == 0, string.format("%d/%d floor/headroom probes clear", tested - bad, tested))
	end
	route("SouthGateApproach", 0, 116, 0, 38, 0, 4)
	route("WestBypass", -23, 36, -23, -28, 0, 4)
	route("EastBypass", 23, 36, 23, -28, 0, 4)
	route("SouthCrossPassage", -36, 38, 36, 38, 0, 2)
	route("NorthCrossPassage", -36, -28, 36, -28, 0, 2)
	route("WestGuardroomEntry", -8, 84, -27, 84, 0, 3)
	route("EastGuardroomEntry", 8, 84, 27, 84, 0, 3)
	route("BarracksEntry", -36, 28, -64, 28, 0, 3)
	route("ArmoryEntry", -36, -12, -64, -12, 0, 3)
	route("KitchenEntry", 36, 28, 64, 28, 0, 3)
	route("StoresEntry", 36, -12, 64, -12, 0, 3)
	route("CitadelForecourt", -35, -54, 35, -54, 6, 3)
	route("ThroneHallEntry", 0, -54, 0, -73, 6, 3)
	route("RoyalChamberEntry", -25.1, -54, -25.1, -69, 6, 1.7)
	route("CouncilChamberEntry", 25.1, -54, 25.1, -69, 6, 1.7)
	local function stairCheck(name, startZ, direction, count, rise, run, edge)
		local bad = 0
		for i = 1, count do
			for _, x in { -edge, 0, edge } do
				if not sample(x, startZ + direction * ((i - 0.5) * run), i * rise) then
					bad += 1
				end
			end
		end
		check(name, bad == 0, string.format("%d/%d tread probes clear", count * 3 - bad, count * 3))
	end
	stairCheck("AncestralSouthStairs", 35.5, -1, 6, 0.4, 1.25, 5)
	stairCheck("AncestralNorthStairs", 2.5, 1, 6, 0.4, 1.25, 5)
	stairCheck("CitadelGrandStairs", -33, -1, 12, 0.5, 1.25, 8)
	route("AncestralPlatform", 0, 11, 0, 27, 2.4, 5)
	-- Sample the actual wall circuit and staircase clearances (not a substitute for avatar testing).
	route("NorthWallWalk", -93, -96, 93, -96, WALL_TOP, 2)
	route("WestWallWalk", -108, -81, -108, 81, WALL_TOP, 2)
	route("EastWallWalk", 108, -81, 108, 81, WALL_TOP, 2)
	route("SouthwestWallWalk", -93, 96, -45, 96, WALL_TOP, 2)
	route("SoutheastWallWalk", 93, 96, 45, 96, WALL_TOP, 2)
	for _, side in { -1, 1 } do
		local x = side * 98
		local tag = if side == -1 then "West" else "East"
		route(tag .. "WallStairApproach", x, 22, x, 14, 0, 2)
		local bad = 0
		for step = 1, 24 do
			for _, offset in { -2, 0, 2 } do
				if not sample(x + offset, 13.5 - (step - 0.5) * 1.1, step * 0.5) then
					bad += 1
				end
			end
		end
		check(tag .. "WallStairTreads", bad == 0, string.format("%d/72 tread probes clear", 72 - bad))
		route(tag .. "LandingToWalk", x, -16.15, side * 108, -16.15, WALL_TOP, 2)
	end
	local function barrierProbe(name, origin, direction)
		local hit = workspace:Raycast(origin, direction, params)
		check(name, hit ~= nil, if hit then "Solid barrier: " .. hit.Instance.Name else "Missing barrier")
	end
	barrierProbe("NorthOuterBarrier", Vector3.new(0, 13.2, -96), Vector3.new(0, 0, -6))
	barrierProbe("EastInnerBarrier", Vector3.new(108, 13.2, 30), Vector3.new(-6, 0, 0))
	-- Check actual gate position, new stairs, and wall-walk entrances while gate starts open.
	route("EastGatehouseConnection", 45, 96, 25, 96, 12, 1.5)
	route("WestGatehouseConnection", -45, 96, -39, 96, 12, 1.0)
	route("WestUpperBypass", -39, 96, -39, 100, 12, 0.5)
	route("WestRearUpperDeck", -39, 100, -20, 100, 12, 0.5)
	route("WinchChamberApproach", -20, 88, -3, 88, 12, 1.5)
	local stairBad = 0
	for step = 1, 24 do
		for _, offset in { -2, 0, 2 } do
			if not sample(-32 + offset, 97 - (step - 0.5) * 1.1, step * 0.5) then
				stairBad += 1
			end
		end
	end
	check("GatehouseStair", stairBad == 0, string.format("%d/72 treads clear", 72 - stairBad))
	check("GateStartsRaised", travel.Value == lift and lift >= 11.5, "Gate clears passage at start")
	check(
		"GateControls",
		prompt.Parent == control and backupPrompt.Parent == emergency,
		"Upper winch and guardroom lever exist"
	)
	check(
		"GateSlot",
		#gatePieces == 32 and barrier.Transparency == 1,
		"Moving grille and full closed collision panel"
	)
	-- C4 probes: three levels, both wall entries, the ground approach and all stair treads.
	do
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local prefix = (if sz == -1 then "North" else "South")
					.. (if sx == -1 then "west" else "east")
				local function towerRoute(suffix, u1, v1, u2, v2, y, halfWidth)
					route(
						prefix .. suffix,
						sx * (108 + u1),
						sz * (96 + v1),
						sx * (108 + u2),
						sz * (96 + v2),
						y,
						halfWidth
					)
				end
				towerRoute("GroundEntry", -9, -22, -9, -9, 0, 2)
				towerRoute("WallXEntry", -20, 0, -6, 0, 12, 2)
				towerRoute("WallZEntry", 0, -20, 0, -11, 12, 2)
				for _, base in { 0, 12 } do
					local level = tostring(base)
					towerRoute("StairApproach" .. level, -8, -11, 4, -11, base, 1.6)
					towerRoute("HalfLanding" .. level, 4, 8.2, 10.6, 8.2, base + 6, 1.5)
					towerRoute("StairExit" .. level, 10.6, -11, -6, -11, base + 12, 1.5)
					local towerBad = 0
					for _, flight in { { 4, -8, 1, 0 }, { 10.6, 5.2, -1, 6 } } do
						for step = 1, 12 do
							for _, offset in { -1.8, 0, 1.8 } do
								if
									not sample(
										sx * (108 + flight[1] + offset),
										sz * (96 + flight[2] + flight[3] * (step - 0.5) * 1.1),
										base + flight[4] + step * 0.5
									)
								then
									towerBad += 1
								end
							end
						end
					end
					check(
						prefix .. "Stairs" .. level,
						towerBad == 0,
						string.format("%d/72 tread probes clear", 72 - towerBad)
					)
				end
				towerRoute("LookoutAisle", -6, -11, -6, 11, 24, 2)
				towerRoute("UpperSlitApproach", 6, -11, 12.3, -11, 12, 1.25)
				local slitOrigin = Vector3.new(sx * 121.0, 18, sz * (96 - 11))
				local slitDirection = Vector3.new(sx * 5, 0, 0)
				local slitHit = workspace:Raycast(slitOrigin, slitDirection, params)
				check(prefix .. "ClearArrowSlit", slitHit == nil, "Ray through outward wall sightline")
				local roofEdge = workspace:Raycast(
					Vector3.new(sx * (108 - 7), 25.4, sz * (96 + 12)),
					Vector3.new(0, 0, sz * 6),
					params
				)
				check(prefix .. "RoofBarrier", roofEdge ~= nil, "Solid rooftop breastwork")
			end
		end
	end

	-- C5: preserve the C4 checks and add physical route probes for the citadel.
	do
		route("HallCentralAisle", 0, -63, 0, -79, 6, 3)
		for _, side in { -1, 1 } do
			local tag = if side == -1 then "Royal" else "Council"
			route(tag .. "StairApproach", side * 25.1, -64, side * 33.5, -64, 6, 1.2)
			route(tag .. "StairEntry", side * 33.5, -64, side * 33.5, -66.1, 6, 1.6)
			local bad = 0
			for step = 1, 20 do
				for _, offset in { -1.8, 0, 1.8 } do
					if not sample(side * 33.5 + offset, -66.5 - (step - 0.5) * 0.8, 6 + step * 0.5) then
						bad += 1
					end
				end
			end
			check(tag .. "StairTreads", bad == 0, string.format("%d/60 tread probes clear", 60 - bad))
			route(tag .. "UpperLanding", side * 33.5, -84.5, side * 27.5, -84.5, 16, 1)
			route(tag .. "UpperAisle", side * 27.5, -84.5, side * 27.5, -68, 16, 1.4)
		end
		local flueHit = workspace:Raycast(Vector3.new(-21, 19.4, -89.5), Vector3.new(0, 22, 0), params)
		check("RoyalOpenFlue", flueHit == nil, "Vertical smoke shaft remains open")
		local fireplace = citadel:FindFirstChild("Royal hearth and chimney", true)
		check(
			"RoyalHearthControl",
			fireplace ~= nil and fireplace:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil,
			"Bedroom fireplace interaction"
		)
	end

	-- C6: inspect actual floor, headroom, building coverage and interactive elements.
	do
		for _, entry in
			{ { "Barracks", -64, 28 }, { "Armory", -64, -12 }, { "Kitchens", 64, 28 }, { "Stores", 64, -12 } }
		do
			local name, x, z = entry[1], entry[2], entry[3]
			local sign = if x < 0 then 1 else -1
			route(name .. "MainAisle", x + sign * 12, z, x - sign * 12, z, 0, 3)
			for _, offset in { -4, 4 } do
				route(
					name .. "SideAisle" .. tostring(offset),
					x + sign * 11,
					z + offset,
					x - sign * 11,
					z + offset,
					0,
					0.8
				)
			end
			local roofHit = workspace:Raycast(Vector3.new(x, 20, z), Vector3.new(0, -5, 0), params)
			check(
				name .. "RoofCoverage",
				roofHit ~= nil and roofHit.Instance:IsDescendantOf(service[name]),
				"Roof above actual interior"
			)
		end
		local function countNamed(parent, name)
			local count = 0
			for _, obj in parent:GetDescendants() do
				if obj.Name == name then
					count += 1
				end
			end
			return count
		end
		local bunks = countNamed(service.Barracks, "Soldier's bunk")
		local chests = countNamed(service.Barracks, "Iron-bound supply chest")
		check(
			"BarracksAccommodation",
			bunks == 8 and chests == 8,
			string.format("%d beds and %d individual chests", bunks, chests)
		)
		local armory = service.Armory:FindFirstChild("Armory security doors")
		check(
			"ArmoryEntryInitiallyOpen",
			armory ~= nil
				and armory:GetAttribute("Open") == true
				and countNamed(armory, "Interaction anchor") == 2,
			"Open security doors and two controls"
		)
		route("ArmoryEquipmentApproach", -62, -12, -62, -22, 0, 1.5)
		route("KitchenHearthApproach", 76, 28, 76, 19, 0, 1.5)
		route("KitchenPrepApproach", 68, 28, 68, 21.8, 0, 1.25)
		route("KitchenServingApproach", 57, 28, 57, 34.2, 0, 1.25)
		local flue = workspace:Raycast(Vector3.new(86, 6, 19), Vector3.new(0, 16, 0), params)
		check("KitchenOpenFlue", flue == nil, "Unobstructed shaft above firebox")
		local hearth = service.Kitchens:FindFirstChild("Kitchen hearth and chimney")
		check(
			"KitchenHearthControl",
			hearth ~= nil and hearth:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil,
			"Cooking hearth has a fire control"
		)
		check(
			"StorehouseProvisions",
			countNamed(service.Stores, "Staved oak barrel") == 6
				and countNamed(service.Stores, "Provision crate") == 10,
			"Six barrels and ten crates"
		)
	end

	-- C7: preserve every earlier surface acceptance test and check the new network.
	do
		for _, stair in underground.stairs do
			local bad = 0
			for step = 1, 28 do
				for _, offset in { -2, 0, 2 } do
					local pos = (stair.frame * CFrame.new(offset, 0, -(step - 0.5) * 1.1)).Position
					if not sample(pos.X, pos.Z, -step * 0.5) then
						bad += 1
					end
				end
			end
			check(
				stair.name .. " Treads",
				bad == 0,
				string.format("%d/84 floor/headroom probes clear", 84 - bad)
			)
			local top = (stair.frame * CFrame.new(0, 0, 2)).Position
			check(stair.name .. " Surface approach", sample(top.X, top.Z, 0), "Continuous surface approach")
			local foot = (stair.frame * CFrame.new(0, 0, -33)).Position
			check(stair.name .. " Lower landing", sample(foot.X, foot.Z, -14), "Clear lower landing")
		end
		route("C7CrossCorridor", -49, 8, 49, 8, -14, 2)
		route("C7NorthTunnel", 0, 6, 0, -113, -14, 1.4)
		route("C7EscapeDoorApproach", 0, -113, 0, -119, -14, 1.4)
		route("C7TreasuryBranch", 2, -40, 47, -40, -14, 1.5)
		route("C7TreasuryEntrance", 28, -40, 28, -59, -14, 1.5)
		route("C7PrisonEntrance", -29, 8, -29, -24, -14, 1.4)
		route("C7CellarEntrance", 29, 8, 29, 35, -14, 1.5)
		check("C7FourCellGates", #underground.cellDoors == 4, "Four separately operable cell gates")
		for index, gate in underground.cellDoors do
			check(
				"C7CellGate" .. tostring(index),
				gate:GetAttribute("Open") == true
					and gate:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil,
				"Open gate and interaction prompt"
			)
		end
		check(
			"C7TreasuryDoor",
			underground.treasuryDoor:GetAttribute("Open") == true
				and underground.treasuryDoor:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil,
			"Operable treasury door"
		)
		check(
			"C7EscapeDoor",
			underground.exitDoor:GetAttribute("Open") == true
				and underground.exitDoor:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil,
			"Operable escape door"
		)
		local ceiling = workspace:Raycast(Vector3.new(0, -4, -80), Vector3.new(0, 3, 0), params)
		check(
			"C7SupportedTunnelCeiling",
			ceiling ~= nil and ceiling.Instance:IsDescendantOf(underground.root),
			"Solid overhead cellar ceiling"
		)
	end

	-- C8 checks run after the ruin transformation and every retained C7 route test.
	for _, hole in
		{
			{ "Barracks", -73, 39, 21, 11.3 },
			{ "Storehouse", 74, -23, 21, 11.3 },
			{ "GreatHall", 11, -79, 42, 26 },
		}
	do
		local tag, x, z, top, bottom = hole[1], hole[2], hole[3], hole[4], hole[5]
		local roofHit = workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, bottom - top, 0), params)
		check("C8RoofOpening" .. tag, roofHit == nil, "Actual open sky through selected roof bay")
	end
	check("C8RoofDamage", ruinStats.roofPieces > 0, string.format("%d roof piece cuts", ruinStats.roofPieces))
	check(
		"C8BattlementDamage",
		ruinStats.missingMerlons > 0,
		string.format("%d merlon and cap pieces removed", ruinStats.missingMerlons)
	)
	check(
		"C8MasonryWear",
		ruinStats.chippedFacing > 0,
		string.format("%d worn facing blocks", ruinStats.chippedFacing)
	)
	check(
		"C8BrokenGlazing",
		ruinStats.brokenPanes > 0,
		string.format("%d visibly broken pane strips", ruinStats.brokenPanes)
	)
	check(
		"C8Furnishings",
		ruinStats.damagedFurnishings > 0,
		string.format("%d damaged or missing furniture elements", ruinStats.damagedFurnishings)
	)
	local glowCount, decorSolid = 0, 0
	for _, obj in ruinStats.decor:GetDescendants() do
		if obj:IsA("PointLight") and obj.Enabled then
			glowCount += 1
		end
		if obj:IsA("BasePart") and (obj.CanCollide or obj.CanQuery or not obj.Anchored) then
			decorSolid += 1
		end
	end
	check(
		"C8AncestralStones",
		glowCount == ruinStats.stones and glowCount == 6,
		"Six active ancestral lights"
	)
	check("C8SafeDecoration", decorSolid == 0, "All added ruin decoration is anchored and noncolliding")
	local kitchenHearth = service.Kitchens:FindFirstChild("Kitchen hearth and chimney")
	local royalHearth = citadel:FindFirstChild("Royal hearth and chimney", true)
	local coldHearths = true
	for _, hearthModel in { kitchenHearth, royalHearth } do
		local fireEffect = hearthModel:FindFirstChildWhichIsA("Fire", true)
		if
			not fireEffect
			or fireEffect.Enabled
			or not hearthModel:FindFirstChildWhichIsA("ProximityPrompt", true)
		then
			coldHearths = false
		end
	end
	check("C8ColdHearths", coldHearths, "Both hearths start cold and have relight prompts")

	-- C8.1: verify visible changes were actually applied, not just requested.
	check(
		"C81MerlonDamage",
		advancedStats.merlons >= 8,
		string.format("%d additional merlons fractured or removed", advancedStats.merlons)
	)
	check(
		"C81BrokenGlazing",
		advancedStats.panes >= 16 and advancedStats.glassShards >= 16,
		string.format(
			"%d pane sections broken; %d surviving shards",
			advancedStats.panes,
			advancedStats.glassShards
		)
	)
	check(
		"C81BrokenFurniture",
		advancedStats.furniture >= 12,
		string.format("%d visibly damaged furnishing pieces", advancedStats.furniture)
	)
	check(
		"C81AttachedGrowth",
		advancedStats.vines >= 40 and advancedStats.patches >= 20,
		string.format(
			"%d wall-contact samples; %d grounded patches",
			advancedStats.vines,
			advancedStats.patches
		)
	)
	check(
		"C81WallFissures",
		advancedStats.cracks > 0,
		string.format("%d visible masonry fissure segments", advancedStats.cracks)
	)
	check(
		"C81LocalizedDebris",
		advancedStats.rubble > 0,
		string.format("%d grounded debris fragments", advancedStats.rubble)
	)
	local unsafeDetails, detailCount = 0, 0
	for _, obj in advancedStats.decor:GetDescendants() do
		if obj:IsA("BasePart") then
			detailCount += 1
			if obj.CanCollide or obj.CanQuery or obj.CanTouch or not obj.Anchored then
				unsafeDetails += 1
			end
		end
	end
	check(
		"C81SafeDetails",
		unsafeDetails == 0,
		string.format("%d new decorative parts; %d unsafe", detailCount, unsafeDetails)
	)
	report:SetAttribute("C81DecorativeParts", detailCount)

	-- C9 invariants: preserve every physical part and visible property audited by the pass.
	check(
		"C9GeometryUnchanged",
		profile.GeometryMismatches == 0
			and profile.Before.Parts == profile.After.Parts
			and profile.Before.Instances == profile.After.Instances,
		"No geometry, appearance, parent or instance changes in optimization"
	)
	check(
		"C9CollisionUnchanged",
		profile.Before.Collidable == profile.After.Collidable
			and profile.Before.Queryable == profile.After.Queryable
			and profile.After.Touchable <= profile.Before.Touchable,
		"Solid collision and raycast envelopes preserved"
	)
	check(
		"C9LightsPreserved",
		profile.Before.Lights == profile.After.Lights
			and profile.Before.EnabledLights == profile.After.EnabledLights
			and profile.Before.ShadowLights - profile.After.ShadowLights == profile.LightChanges,
		"Light counts and enabled states preserved"
	)
	check(
		"C9ShadowBudget",
		profile.After.InvisibleShadowParts <= profile.Before.InvisibleShadowParts
			and (not optimize or profile.LightChanges == 2),
		"Only invisible caster shadows and two selected Great Hall light shadows targeted"
	)
	check(
		"C9InteractionCount",
		profile.Before.Prompts == profile.After.Prompts,
		"All proximity prompts retained"
	)

	local parts, unanchored = 0, 0
	for _, obj in root:GetDescendants() do
		if obj:IsA("BasePart") then
			parts += 1
			if not obj.Anchored then
				unanchored += 1
			end
		end
	end
	check(
		"AnchoredBlockout",
		unanchored == 0,
		string.format("%d total parts; %d unanchored", parts, unanchored)
	)
	report:SetAttribute("Passed", passed)
	report:SetAttribute("Failed", failed)
	report:SetAttribute("Parts", parts)
	print(string.format("[C9 RESULT] %d PASS / %d FAIL", passed, failed))

	local profileFolder = Performance.publish(report, profile, mode, buildMs, optimizationMs)
	root:SetAttribute("C9Ready", true)
	if preview then
		Performance.sampleServer(profileFolder, mode)
	end
	return { Root = root, Report = report, Profile = profileFolder, Passed = passed, Failed = failed }
end
return World
