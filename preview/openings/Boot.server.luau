-- Isolated B2 workshop. The existing kingdom and cemetery are not loaded here.
local Kit = require(script.Parent.OpeningKit)
local Masonry = require(script.Parent.MasonryKit)
local Lighting = game:GetService("Lighting")
local exhibit = Instance.new("Model")
exhibit.Name, exhibit.Parent = "B2 Gothic Architecture Workshop", workspace
local function block(name, position, size, color, material, solid)
	local p = Instance.new("Part")
	p.Name, p.Position, p.Size = name, position, size
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, solid, solid, false
	p.Color, p.Material = color, material
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = exhibit
	return p
end
local gray = Color3.fromRGB(124, 119, 107)
local floor = block(
	"Workshop courtyard",
	Vector3.new(0, -0.5, 0),
	Vector3.new(180, 1, 100),
	gray,
	Enum.Material.Cobblestone,
	true
)
local spawn = Instance.new("SpawnLocation")
spawn.Name = "Workshop arrival"
spawn.Size, spawn.Position = Vector3.new(8, 0.4, 8), Vector3.new(0, 0.2, 34)
spawn.Duration = 0
spawn.Anchored, spawn.Neutral = true, true
spawn.Parent = exhibit
local function label(text, pos)
	local p = block("Station sign", pos, Vector3.new(1, 1, 1), gray, Enum.Material.Slate, false)
	p.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.MaxDistance, gui.AlwaysOnTop = UDim2.fromOffset(220, 48), 52, false
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	t.Text, t.Font, t.TextSize = text, Enum.Font.GothamMedium, 20
	t.TextColor3, t.TextStrokeTransparency = Color3.fromRGB(246, 232, 207), 0.15
	t.TextWrapped = true
	t.Parent = gui
end
exhibit:SetAttribute("CompletedStations", 0)
local stations = {
	{ x = -60, span = 8, spring = 8, name = "01 / Gothic pointed arch" },
	{ x = -20, span = 7, spring = 6, name = "02 / Quatrefoil window" },
	{ x = 20, span = 8, spring = 8, name = "03 / Oak double door" },
	{ x = 60, span = 9, spring = 10.4, name = "04 / Iron portcullis" },
}
for i, s in stations do
	local frame = CFrame.new(s.x, 0, -12)
	local sill = if i == 2 then 3 else 0
	local a = s.span / 2
	local half = 1.24 * a
	local wallH = if i == 4 then 22 else sill + s.spring + math.sqrt(2.24 ^ 2 - 1) * a + 0.45
	for _, side in { -1, 1 } do
		Masonry.wall(
			exhibit,
			frame * CFrame.new(side * (half + 2.5), 0, 0),
			5,
			wallH,
			2.1,
			190200 + i * 3 + side
		)
		Masonry.buttress(exhibit, frame * CFrame.new(side * (half + 3.5), 0, 1.05), 1.8, wallH * 0.7, 2.4)
	end
	if i == 1 then
		Kit.arch(exhibit, frame, s.span, s.spring, 2.1)
	elseif i == 2 then
		Masonry.wall(exhibit, frame, s.span + 2 * (half - a), sill, 2.1, 190220)
		Kit.window(exhibit, frame, s.span, sill, s.spring, 2.1)
	elseif i == 3 then
		Kit.door(exhibit, frame, s.span, s.spring, 2.1)
	else
		Kit.portcullis(exhibit, frame, s.span, 9, 2.1)
		-- Rear structural crossbar above the fully raised lattice, not across the walking opening.
		block(
			"Gate machinery header",
			Vector3.new(s.x, 21.25, -13.6),
			Vector3.new(2 * half + 0.3, 1.5, 1.1),
			gray,
			Enum.Material.Limestone,
			true
		)
	end
	label(s.name, Vector3.new(s.x, wallH + 1.8, -10))
	exhibit:SetAttribute("CompletedStations", i)
	print(string.format("[Origins19.0-B2.1] Station %d/4 ready: %s", i, s.name))
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { exhibit }
params.RespectCanCollide = true
local failures = 0
for _, x in { -60, -20, 20, 60 } do
	for _, z in { 14, 26, -25 } do
		local hit = workspace:Raycast(Vector3.new(x, 5, z), Vector3.new(0, -10, 0), params)
		if not hit or hit.Instance ~= floor then
			failures += 1
		end
	end
end
exhibit:SetAttribute("FloorProbeFailures", failures)
Lighting.ClockTime = 13.5
Lighting.Brightness = 2.6
Lighting.Ambient = Color3.fromRGB(112, 110, 108)
Lighting.OutdoorAmbient = Color3.fromRGB(155, 151, 148)
exhibit:SetAttribute("WorkshopReady", true)
print(
	string.format(
		"[Origins19.0-B2.1] Stations 4/4; floor probe failures: %d/12; inspect and operate doors and gate",
		failures
	)
)
