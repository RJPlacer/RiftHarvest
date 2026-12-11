local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return
end

local catalog = require(ReplicatedStorage:WaitForChild("SculptureCatalog"))
local root = Instance.new("Folder")
root.Name = "Sculpture Workshop"

local function part(parent, name, at, size, tint, material, visible, collidable)
	local p = Instance.new("Part")
	p.Name, p.Position, p.Size = name, at, size
	p.Color, p.Material = tint, material
	p.Transparency = if visible then 0 else 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, collidable, collidable, false
	p.CastShadow = visible
	p.Parent = parent
	return p
end

part(
	root,
	"Workshop ground",
	Vector3.new(0, -0.55, 12),
	Vector3.new(112, 1.1, 68),
	Color3.fromRGB(83, 85, 80),
	Enum.Material.Ground,
	true,
	true
)
part(
	root,
	"Stone inspection apron",
	Vector3.new(0, 0, 1),
	Vector3.new(87, 0.2, 34),
	Color3.fromRGB(117, 111, 103),
	Enum.Material.Slate,
	true,
	true
)
local spawn = Instance.new("SpawnLocation")
spawn.Name = "Workshop arrival"
spawn.Position, spawn.Size = Vector3.new(0, 0.35, 24), Vector3.new(5, 0.5, 5)
spawn.Anchored, spawn.Neutral = true, true
spawn.Transparency, spawn.CanCollide, spawn.CanTouch = 1, false, false
spawn.CastShadow, spawn.CanQuery, spawn.Duration = false, false, 0
spawn.Parent = root

local function exhibitLabel(model, title, x)
	local post = part(
		model,
		"Label anchor",
		Vector3.new(x, 1.3, 4.5),
		Vector3.one,
		Color3.new(),
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	local sign = Instance.new("BillboardGui")
	sign.Name, sign.Size, sign.MaxDistance = "Exhibit", UDim2.fromOffset(226, 53), 56
	sign.Parent = post
	local plaque = Instance.new("Frame")
	plaque.Size = UDim2.fromScale(1, 1)
	plaque.BackgroundColor3, plaque.BorderSizePixel = Color3.fromRGB(30, 33, 31), 0
	plaque.Parent = sign
	local function label(name, content, y, size, color)
		local text = Instance.new("TextLabel")
		text.Name, text.Text, text.TextSize = name, content, size
		text.Font, text.TextColor3 = Enum.Font.GothamMedium, color
		text.Position, text.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, 25)
		text.BackgroundTransparency = 1
		text.Parent = plaque
	end
	label("Title", title, 4, 14, Color3.fromRGB(243, 232, 209))
	label("Status", "Building local mesh", 24, 11, Color3.fromRGB(195, 197, 184))
end

local probes = {}
local granite = Color3.fromRGB(106, 105, 102)
local plinth = catalog.Plinth
	or {
		Footing = Vector3.new(6.80, 0.41, 5.24),
		Shaft = Vector3.new(5.35, 2.24, 3.97),
	}
local shaftProbeX = plinth.Shaft.X / 2 - 0.225
local footingProbeX = (plinth.Shaft.X + plinth.Footing.X) / 4
for _, spec in catalog.Statues do
	local model = Instance.new("Model")
	model.Name, model.Parent = spec.key, root
	local base = Vector3.new(spec.x, 0.1, -5)
	local anchor = part(model, "Mesh origin", base, Vector3.one, granite, Enum.Material.Granite, false, false)
	model.PrimaryPart = anchor
	-- Native proxies remain inside the carved stone. Wings, fingertips and
	-- ceremonial implements are cosmetic and do not interrupt circulation.
	local sole = part(
		model,
		"Footing collision",
		base + Vector3.new(0, plinth.Footing.Y / 2, 0),
		plinth.Footing,
		granite,
		Enum.Material.Granite,
		false,
		true
	)
	local shaft = part(
		model,
		"Pedestal collision",
		base + Vector3.new(0, plinth.Shaft.Y / 2, 0),
		plinth.Shaft,
		granite,
		Enum.Material.Granite,
		false,
		true
	)
	local body = part(
		model,
		"Body collision",
		base + Vector3.new(0, catalog.PlinthHeight + spec.body.Y / 2, 0),
		spec.body,
		granite,
		Enum.Material.Granite,
		false,
		true
	)
	exhibitLabel(model, spec.title, spec.x)
	table.insert(probes, { body.Position + Vector3.new(0, 18, 0), body })
	table.insert(probes, { base + Vector3.new(shaftProbeX, 9, 0), shaft })
	table.insert(probes, { base + Vector3.new(footingProbeX, 9, 0), sole })
end

Lighting.ClockTime = 15.2
Lighting.GeographicLatitude = 38
Lighting.Brightness = 2.65
Lighting.Ambient = Color3.fromRGB(104, 105, 109)
Lighting.OutdoorAmbient = Color3.fromRGB(132, 132, 139)
root.Parent = workspace

local filter = RaycastParams.new()
filter.FilterType = Enum.RaycastFilterType.Include
filter.FilterDescendantsInstances = { root }
local failures = 0
for _, probe in probes do
	local hit = workspace:Raycast(probe[1], Vector3.new(0, -32, 0), filter)
	if not hit or hit.Instance ~= probe[2] then
		failures += 1
		warn("[S1 COLLISION] Raycast missed", probe[2]:GetFullName())
	end
end
print(string.format("[S1 COLLISION] %d passed, %d failed", #probes - failures, failures))
