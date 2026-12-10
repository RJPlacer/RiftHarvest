-- C1: walkable purpose-first fortress blockout, not final architecture.
-- X east, +Z south. Surface elevations in studs.
local Lighting = game:GetService("Lighting")
local root = Instance.new("Model")
root.Name = "C1 Fortress Planning Workshop"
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
-- 216 x 192 defensive footprint; future walls/wall walks only reserved, not built.
for _, side in { -1, 1 } do
	paint(reserves, "Curtain wall and walk reservation", side * 108, 0, 0, 8, 192, stone)
	paint(reserves, "South curtain wall reservation", side * 61, 0, 96, 94, 8, stone)
	paint(reserves, "Wall access stair reserve", side * 94, 0, 0, 12, 24, blue)
	label("Wall stair reserve", "Future access to battlements", side * 94, 3.5, 0)
	for _, endSign in { -1, 1 } do
		paint(reserves, "Watchtower reservation", side * 96, 0, endSign * 84, 18, 18, blue)
		label("Watchtower", "Guardroom and upper lookout", side * 96, 3.5, endSign * 84)
	end
end
paint(reserves, "North curtain wall reservation", 0, 0, -96, 216, 8, stone)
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
room("West tower stair approach", "Reserve for C2/C4 vertical access", -96, -43, 16, 18, 0, "east", blue)
room("East tower stair approach", "Reserve for C2/C4 vertical access", 96, -43, 16, 18, 0, "west", blue)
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
params.FilterDescendantsInstances = { terrain, rooms }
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
	print("[C1] " .. name .. " | " .. v.Value)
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
print(string.format("[C1 RESULT] %d PASS / %d FAIL", passed, failed))
