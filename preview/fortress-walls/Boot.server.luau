-- C2: C1 site plan plus accessible defensive wall circuit.
-- X east, +Z south. Surface elevations in studs.
local Lighting = game:GetService("Lighting")
local MasonryKit = require(script.Parent.MasonryKit)
local root = Instance.new("Model")
root.Name = "C2 Fortress Wall Workshop"
root.Parent = workspace
local function group(name)
	local model = Instance.new("Folder")
	model.Name = name
	model.Parent = root
	return model
end
local terrain = group("Ground and elevated platforms")
local paths = group("Circulation markings")
local rooms = group("Room footprints and low walls")
local reserves = group("Future defensive structures - noncolliding")
local defenses = group("Curtain walls and access")
local signs = group("Purpose labels")
local report = group("AcceptanceReport")
local stone = Color3.fromRGB(131, 128, 117)
local road = Color3.fromRGB(176, 159, 130)
local green = Color3.fromRGB(106, 128, 93)
local blue = Color3.fromRGB(99, 125, 153)
local gold = Color3.fromRGB(184, 151, 91)
local red = Color3.fromRGB(151, 103, 92)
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
part(terrain, "Meadow", 0, -1, 4, 264, 2, 250, green, Enum.Material.Grass, true)
-- Main routes stay at grade. Colored markings are noncolliding and not raycast targets.
paint(paths, "South main approach", 0, 0, 76, 18, 80, road)
paint(paths, "Courtyard north-south west bypass", -23, 0, 10, 12, 76, road)
paint(paths, "Courtyard north-south east bypass", 23, 0, 10, 12, 76, road)
paint(paths, "North cross passage", 0, 0, -28, 58, 10, road)
paint(paths, "South cross passage", 0, 0, 36, 58, 10, road)
paint(paths, "East service route", 36, 0, 8, 12, 76, road)
paint(paths, "West service route", -36, 0, 8, 12, 76, road)
paint(paths, "Citadel approach", 0, 0, -30, 20, 6, road)
-- C4 tower footprints retained inside corners; the wall circuit already turns each corner.
for _, side in { -1, 1 } do
	for _, endSign in { -1, 1 } do
		paint(reserves, "Watchtower reservation", side * 96, 0, endSign * 84, 18, 18, blue)
		label("Watchtower reserve", "Guardroom and upper lookout: C4", side * 96, 3.5, endSign * 84)
	end
end
paint(reserves, "Gatehouse central opening reserve", 0, 0, 84, 24, 24, gold)
label("South gatehouse", "Portcullis, doors and upper winch: C3", 0, 5, 88)
-- Room pads are outlined by low physical walls. The opening is cut on the side facing circulation.
local function room(name, purpose, x, z, w, d, y, side, color)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = rooms
	paint(model, "Reserved room floor", x, y, z, w, d, color)
	local wallH, t, opening = 2.2, 0.65, 9
	local function wall(cx, cz, width, depth)
		part(
			model,
			"Low plan wall",
			cx,
			y + wallH / 2,
			cz,
			width,
			wallH,
			depth,
			stone,
			Enum.Material.Slate,
			true
		)
	end
	for _, s in { -1, 1 } do
		local edge = if s == -1 then "north" else "south"
		if side == edge then
			local span = (w - opening) / 2
			wall(x - (w + opening) / 4, z + s * (d / 2 - t / 2), span, t)
			wall(x + (w + opening) / 4, z + s * (d / 2 - t / 2), span, t)
		else
			wall(x, z + s * (d / 2 - t / 2), w, t)
		end
		local lateral = if s == -1 then "west" else "east"
		if side == lateral then
			local span = (d - opening) / 2 - t
			wall(x + s * (w / 2 - t / 2), z - (d + opening) / 4 + t / 2, t, span)
			wall(x + s * (w / 2 - t / 2), z + (d + opening) / 4 - t / 2, t, span)
		else
			wall(x + s * (w / 2 - t / 2), z, t, d - 2 * t)
		end
	end
	model:SetAttribute("Purpose", purpose)
	model:SetAttribute("EntrySide", side)
	model:SetAttribute("EntryClearWidth", opening)
	label(name, purpose, x, y + 4.2, z)
end
room("West gate guardroom", "Inspect arrivals; future stair to winch", -27, 84, 24, 24, 0, "east", blue)
room("East gate guardroom", "Guard post and emergency controls", 27, 84, 24, 24, 0, "west", blue)
room("Barracks", "Sleeping and equipment near defenses", -64, 28, 40, 32, 0, "east", blue)
room("Armory", "Secure weapons near barracks", -64, -12, 40, 32, 0, "east", blue)
room("Kitchens", "Food preparation near service court", 64, 28, 40, 32, 0, "west", red)
room("Stores", "Food and supply delivery", 64, -12, 40, 32, 0, "west", red)
room("West tower stair approach", "Reserve for C4 tower access", -96, -43, 16, 18, 0, "east", blue)
room("East tower stair approach", "Reserve for C4 tower access", 96, -43, 16, 18, 0, "west", blue)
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
room("Throne hall", "Ceremonial reception on central axis", 0, -73.5, 40, 27, 6, "south", gold)
room("Royal chambers", "Private rooms west of hall", -30, -73.5, 16, 27, 6, "south", gold)
room("Council chamber", "Administration east of hall", 30, -73.5, 16, 27, 6, "south", gold)
paint(reserves, "Underground access reserve", 32, 6, -52, 9, 7, blue)
label("Underground access reserve", "Future stair to secure chambers; C7", 32, 10, -52)
-- A wall walk is a load-bearing wall top, not a floating platform.
-- Outer bounds X +/-112, Z +/-100. North wall joins both side walls.
-- South wall ends at X +/-12; C3 owns the 24-stud gate passage.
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
		if length == 184 then WALL_DEPTH else length,
		0.20,
		if length == 184 then length else WALL_DEPTH,
		stone,
		Enum.Material.Cobblestone,
		true
	)
	return model
end
wallRun("North curtain", CFrame.new(0, 0, -96), 224, 190201)
wallRun("West curtain", CFrame.new(-108, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 184, 190202)
wallRun("East curtain", CFrame.new(108, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 184, 190203)
wallRun("Southwest curtain", CFrame.new(-62, 0, 96), 100, 190204)
wallRun("Southeast curtain", CFrame.new(62, 0, 96), 100, 190205)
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
-- Outer edge wraps uninterrupted around the corners; inner edge leaves access openings.
parapet("North outer battlements", -111.5, -99.5, 111.5, -99.5, true)
parapet("North inner safety parapet", -103.5, -92.5, 103.5, -92.5, false)
for _, side in { -1, 1 } do
	parapet("Side outer battlements", side * 111.5, -99.5, side * 111.5, 99.5, true)
	parapet("Side inner north section", side * 104.5, -92.5, side * 104.5, -19.4, false)
	parapet("Side inner south section", side * 104.5, -12.9, side * 104.5, 92.5, false)
	parapet("South outer battlements", side * 12.6, 99.5, side * 111.5, 99.5, true)
	parapet("South inner safety parapet", side * 12.6, 92.5, side * 103.5, 92.5, false)
	parapet("Temporary gatehouse end barrier", side * 12.6, 92.5, side * 12.6, 99.5, false)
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
		MasonryKit.buttress(defenses, CFrame.new(side * x, 0, 100), 4.8, 10, 3.6, true)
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
		railBetween("Intermediate stair guardrail", Vector3.new(rx, 1.9, 13.5), Vector3.new(rx, 13.6, -12.9))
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
-- Automated checks sample actual physical surfaces and standing headroom.
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { terrain, rooms, defenses }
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
	print("[C2] " .. name .. " | " .. v.Value)
end
local function sample(x, z, y)
	local hit = workspace:Raycast(Vector3.new(x, y + 2, z), Vector3.new(0, -4, 0), params)
	if not hit or math.abs(hit.Position.Y - y) > 0.12 then
		return false
	end
	return workspace:Raycast(Vector3.new(x, y + 0.15, z), Vector3.new(0, 8, 0), params) == nil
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
route("RoyalChamberEntry", -30, -54, -30, -73, 6, 3)
route("CouncilChamberEntry", 30, -54, 30, -73, 6, 3)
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
route("NorthWallWalk", -108, -96, 108, -96, WALL_TOP, 2)
route("WestWallWalk", -108, -96, -108, 96, WALL_TOP, 2)
route("EastWallWalk", 108, -96, 108, 96, WALL_TOP, 2)
route("SouthwestWallWalk", -108, 96, -15, 96, WALL_TOP, 2)
route("SoutheastWallWalk", 108, 96, 15, 96, WALL_TOP, 2)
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
barrierProbe("SouthGateEndBarrier", Vector3.new(17, 13.2, 96), Vector3.new(-8, 0, 0))
local parts, unanchored = 0, 0
for _, obj in root:GetDescendants() do
	if obj:IsA("BasePart") then
		parts += 1
		if not obj.Anchored then
			unanchored += 1
		end
	end
end
check("AnchoredBlockout", unanchored == 0, string.format("%d total parts; %d unanchored", parts, unanchored))
report:SetAttribute("Passed", passed)
report:SetAttribute("Failed", failed)
report:SetAttribute("Parts", parts)
print(string.format("[C2 RESULT] %d PASS / %d FAIL", passed, failed))
