local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

if not RunService:IsStudio() then
	return
end

local includeHead = script.Name == "HeadReview"

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "AngelFaceReview"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.Parent = playerGui

local choices = Instance.new("Frame")
choices.AnchorPoint = Vector2.new(0.5, 1)
choices.Position = UDim2.new(0.5, 0, 1, -22)
choices.Size = UDim2.new(0.94, 0, 0, 38)
choices.BackgroundTransparency = 1
choices.Parent = gui

local size = Instance.new("UISizeConstraint")
size.MaxSize = Vector2.new(if includeHead then 416 else 309, 38)
size.Parent = choices

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.Padding = UDim.new(0, 8)
layout.Parent = choices

local stage = Instance.new("Folder")
stage.Name = "Angel Face Review"
stage.Parent = workspace

local backdrop = Instance.new("Part")
backdrop.Anchored = true
backdrop.CanCollide = false
backdrop.CanQuery = false
backdrop.CanTouch = false
backdrop.CastShadow = false
backdrop.Size = Vector3.new(32, 26, 0.2)
backdrop.Color = Color3.fromRGB(33, 34, 39)
backdrop.Material = Enum.Material.SmoothPlastic
backdrop.Parent = stage

local center = Vector3.new(0, 6, 0)
local target = center + Vector3.new(0, if includeHead then -0.60 else -0.10, 0)
local camera = workspace.CurrentCamera
while not camera do
	workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
	camera = workspace.CurrentCamera
end

local angles = {
	{ "1  Front", Enum.KeyCode.One, 0 },
	{ "2  Three-quarter", Enum.KeyCode.Two, -32 },
	{ "3  Profile", Enum.KeyCode.Three, -90 },
}
if includeHead then
	table.insert(angles, { "4  Rear", Enum.KeyCode.Four, 180 })
end
local buttons = {}

local function setCamera(index)
	local angle = math.rad(angles[index][3])
	local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
	-- Increase camera distance when the phone canvas is narrower than the face.
	local viewport = camera.ViewportSize
	local aspect = viewport.X / math.max(1, viewport.Y)
	local distance = (if includeHead then 13.25 else 10.25) * math.max(1, 0.83 / math.max(0.1, aspect))
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 27
	camera.CFrame = CFrame.lookAt(target + direction * distance, target)
	local position = target - direction * 6
	backdrop.CFrame = CFrame.lookAt(position, position + direction)
	for i, button in buttons do
		button.BackgroundColor3 = if i == index
			then Color3.fromRGB(109, 94, 70)
			else Color3.fromRGB(46, 46, 51)
	end
end

local selected = 1
local function selectAngle(index)
	selected = index
	setCamera(selected)
end

for index, view in angles do
	local button = Instance.new("TextButton")
	button.Name = view[1]
	button.Size = UDim2.new(1 / #angles, -8, 1, 0)
	button.BorderSizePixel = 0
	button.TextColor3 = Color3.fromRGB(246, 239, 227)
	button.TextSize = 13
	button.Font = Enum.Font.GothamMedium
	button.Text = view[1]
	button.Parent = choices
	button.Activated:Connect(function()
		selectAngle(index)
	end)
	buttons[index] = button
end
UserInputService.InputBegan:Connect(function(input, captured)
	if not captured then
		for index, view in angles do
			if input.KeyCode == view[2] then
				selectAngle(index)
				break
			end
		end
	end
end)
camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	setCamera(selected)
end)
setCamera(selected)

Lighting.Ambient = Color3.fromRGB(107, 98, 86)
Lighting.OutdoorAmbient = Color3.fromRGB(134, 128, 121)
Lighting.Brightness = 1.7
Lighting.ClockTime = 14
Lighting.GeographicLatitude = 49

local function lamp(offset, brightness, tint)
	local source = Instance.new("Part")
	source.Anchored = true
	source.CanCollide = false
	source.CanQuery = false
	source.CanTouch = false
	source.Transparency = 1
	source.Position = center + offset
	source.Parent = stage
	local point = Instance.new("PointLight")
	point.Color = tint
	point.Brightness = brightness
	point.Range = 17
	point.Parent = source
end

lamp(Vector3.new(-4, 5, 4), 3, Color3.fromRGB(255, 239, 216))
lamp(Vector3.new(4, 1, 2), 0.75, Color3.fromRGB(222, 233, 255))

local renderer = require(script.Parent:WaitForChild("SculptureRenderer"))
local specs
if includeHead then
	specs = require(script.Parent:WaitForChild("HeadData"))
else
	specs = { require(script.Parent:WaitForChild("FaceData")) }
end

local renderFailure = false
for _, spec in specs do
	local ok, part, mesh = pcall(renderer.create, spec, CFrame.new(center), true)
	if ok then
		part.Parent = stage
		stage.Destroying:Once(function()
			mesh:Destroy()
		end)
		print(string.format("[ANGEL REVIEW] %s, %d triangles", spec.name, spec.triangles))
	else
		warn("[ANGEL REVIEW] " .. spec.name .. ": " .. tostring(part))
		renderFailure = true
	end
end

if renderFailure then
	local message = Instance.new("TextLabel")
	message.AnchorPoint = Vector2.new(0.5, 0.5)
	message.Position = UDim2.fromScale(0.5, 0.5)
	message.Size = UDim2.fromScale(0.85, 0.10)
	message.BackgroundTransparency = 1
	message.TextColor3 = Color3.fromRGB(255, 238, 219)
	message.TextWrapped = true
	message.Text = "A review mesh could not load. See Studio Output."
	message.Parent = gui
end
