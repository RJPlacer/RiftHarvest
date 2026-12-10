-- Isolated B1.1 exhibit. Never loaded by the live game or accepted kingdom place.
local Kit = require(script.Parent.MasonryKit)
local Lighting = game:GetService("Lighting")
local exhibit = Instance.new("Model")
exhibit.Name = "B1.1 Masonry Workshop"
exhibit.Parent = workspace
local function block(name, pos, size, color, material)
	local p = Instance.new("Part")
	p.Name, p.Position, p.Size = name, pos, size
	p.Color, p.Material, p.Anchored = color, material, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = exhibit
	return p
end
local floor = block(
	"Inspection courtyard",
	Vector3.new(0, -0.5, 0),
	Vector3.new(144, 1, 88),
	Color3.fromRGB(119, 116, 106),
	Enum.Material.Cobblestone
)
local spawn = Instance.new("SpawnLocation")
spawn.Name = "Workshop arrival"
spawn.Size, spawn.Position = Vector3.new(8, 0.4, 8), Vector3.new(0, 0.2, 26)
spawn.Anchored, spawn.Neutral = true, true
spawn.Duration = 0
spawn.Color = Color3.fromRGB(105, 110, 106)
spawn.Material = Enum.Material.Slate
spawn.Parent = exhibit
local function label(name, pos)
	local p = block(name, pos, Vector3.new(1, 1, 1), Color3.fromRGB(0, 0, 0), Enum.Material.SmoothPlastic)
	p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch = 1, false, false, false
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.AlwaysOnTop, gui.MaxDistance = UDim2.fromOffset(230, 52), false, 44
	gui.Parent = p
	local txt = Instance.new("TextLabel")
	txt.Size, txt.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	txt.Font, txt.TextSize, txt.TextColor3 = Enum.Font.GothamMedium, 19, Color3.fromRGB(247, 235, 211)
	txt.TextStrokeTransparency, txt.Text = 0.15, name
	txt.TextWrapped = true
	txt.Parent = gui
end
Kit.wall(exhibit, CFrame.new(-45, 0, -13), 28, 13, 2.4, 190101)
Kit.cornice(exhibit, CFrame.new(-45, 13.4, -13), 28, 1.1, 3.2)
label("01 / Weathered ashlar", Vector3.new(-45, 15, -11))
Kit.wall(exhibit, CFrame.new(45, 0, -13), 30, 17, 3, 190102)
for _, x in { 34, 56 } do
	Kit.buttress(exhibit, CFrame.new(x, 0, -11.5), 4.0, 15.6, 6.0)
end
Kit.cornice(exhibit, CFrame.new(45, 17.4, -13), 30, 1.6, 4.2)
label("03 / Tapered buttresses", Vector3.new(45, 19, -11))
for _, x in { -10, 0, 10 } do
	Kit.column(exhibit, CFrame.new(x, 0, -13), 12, 2.5)
end
-- Physical lintel supports the decorative profiled entablature.
block(
	"Stone lintel core",
	Vector3.new(0, 12.65, -13),
	Vector3.new(24, 1.3, 2.25),
	Color3.fromRGB(116, 112, 103),
	Enum.Material.Limestone
)
Kit.cornice(exhibit, CFrame.new(0, 12.65, -13), 24, 1.5, 3.8)
label("02 / Clustered stone piers", Vector3.new(0, 15, -11))
-- A floor-level collision check, not a substitute for walking around the samples.
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { exhibit }
params.RespectCanCollide = true
local failures = 0
for _, x in { -45, -20, 20, 45 } do
	for _, z in { 20, 30, -30 } do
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
print(string.format("[Origins19.0-B1.1] Courtyard floor probe failures: %d/12", failures))
