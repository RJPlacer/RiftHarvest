--!nonstrict
-- Presentation and intent only. All meaningful changes happen on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Rules = require(ReplicatedStorage.Shared.Rules)
local player = Players.LocalPlayer
local net = ReplicatedStorage:WaitForChild("RiftNet")
local action = net:WaitForChild("Action")
local feedback = net:WaitForChild("Feedback")
local snapshot = nil
local lastMessage = 0
local missionExpanded = false
local relayout = function() end

local colors = {
	Panel = Color3.fromRGB(18, 29, 42),
	Text = Color3.fromRGB(239, 247, 255),
	Muted = Color3.fromRGB(171, 193, 209),
	Mint = Color3.fromRGB(111, 240, 215),
	Blue = Color3.fromRGB(124, 166, 255),
	Gold = Color3.fromRGB(255, 196, 101),
}
local function create(className, props, parent)
	local object = Instance.new(className)
	for key, value in props do object[key] = value end
	object.Parent = parent
	return object
end
local function round(object, radius)
	create("UICorner", { CornerRadius = UDim.new(0, radius or 10) }, object)
end
local function text(parent, value, position, size, color, fontSize)
	return create("TextLabel", {
		BackgroundTransparency = 1, Text = value, Position = position, Size = size,
		Font = Enum.Font.GothamMedium, TextSize = fontSize or 15,
		TextColor3 = color or colors.Text, TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}, parent)
end
local function button(parent, value, position, size, color, callback)
	local object = create("TextButton", {
		Text = value, Position = position, Size = size, BackgroundColor3 = color,
		TextColor3 = colors.Panel, TextSize = 14, TextWrapped = true,
		Font = Enum.Font.GothamBold, AutoButtonColor = true,
	}, parent)
	round(object, 8)
	object.Activated:Connect(callback)
	return object
end

local gui = create("ScreenGui", { Name = "RiftHUD", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local hud = create("Frame", {
	Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(264, 156),
	BackgroundColor3 = colors.Panel, BackgroundTransparency = 0.04, BorderSizePixel = 0,
}, gui)
round(hud)
text(hud, "RIFT / REBUILD", UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 24), colors.Mint, 18)
local coinsLabel = text(hud, "Connecting...", UDim2.fromOffset(12, 36), UDim2.fromOffset(110, 22), colors.Gold, 16)
local tankLabel = text(hud, "Tank 0 / 20", UDim2.fromOffset(124, 36), UDim2.fromOffset(128, 22), colors.Text, 14)
local track = create("Frame", { Position = UDim2.fromOffset(12, 64), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = Color3.fromRGB(44, 63, 79), BorderSizePixel = 0 }, hud)
round(track, 5)
local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = colors.Mint, BorderSizePixel = 0 }, track)
round(fill, 5)
local toolLabel = text(hud, "Starter siphon / 2 per gather", UDim2.fromOffset(12, 78), UDim2.new(1, -24, 0, 18), colors.Muted, 12)
local pulseLabel = text(hud, "Next pulse...", UDim2.fromOffset(12, 100), UDim2.new(1, -24, 0, 18), colors.Blue, 12)
-- Feedback stays inside the side HUD. No persistent screen-center notices.
local statusLabel = text(hud, "Session progress only", UDim2.fromOffset(12, 121), UDim2.new(1, -24, 0, 29), colors.Muted, 12)
local mission = create("Frame", { Size = UDim2.fromOffset(264, 96), Position = UDim2.fromOffset(12, 176), BackgroundColor3 = colors.Panel, BackgroundTransparency = 0.04, BorderSizePixel = 0 }, gui)
round(mission)
local missionToggle = button(mission, "TOWN MISSION  +", UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 24), colors.Muted, function()
	missionExpanded = not missionExpanded
	relayout()
end)
local missionTitle = text(mission, "Restore clean water", UDim2.fromOffset(12, 38), UDim2.new(1, -24, 0, 22), colors.Text, 15)
local missionProgress = text(mission, "Refine energy at gold / 0 of 20", UDim2.fromOffset(12, 64), UDim2.new(1, -24, 0, 22), colors.Gold, 12)
local missionWhy = text(mission, "A rift storm damaged the town. Help its residents rebuild.", UDim2.fromOffset(12, 94), UDim2.new(1, -24, 0, 64), colors.Muted, 13)
missionWhy.Visible = false
local missionFooter = text(mission, "Shared town / session progress only", UDim2.fromOffset(12, 162), UDim2.new(1, -24, 0, 20), colors.Muted, 11)
missionFooter.Visible = false

local dock = create("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -16), Size = UDim2.fromOffset(230, 54), BackgroundTransparency = 1 }, gui)
button(dock, "Sell", UDim2.fromOffset(0, 0), UDim2.fromOffset(106, 48), colors.Gold, function() action:FireServer("Sell") end)
button(dock, "Upgrades", UDim2.fromOffset(114, 0), UDim2.fromOffset(116, 48), colors.Blue, function() action:FireServer("OpenShop") end)

local shop = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(330, 264), BackgroundColor3 = colors.Panel,
	BorderSizePixel = 0, Visible = false, ZIndex = 5,
}, gui)
round(shop)
text(shop, "WORKSHOP", UDim2.fromOffset(16, 10), UDim2.fromOffset(235, 28), colors.Blue, 20)
button(shop, "X", UDim2.new(1, -46, 0, 8), UDim2.fromOffset(34, 34), colors.Muted, function() shop.Visible = false end)
text(shop, "Purchase while standing beside the blue station.", UDim2.fromOffset(16, 48), UDim2.new(1, -32, 0, 38), colors.Muted, 13)
local toolButton = button(shop, "Loading...", UDim2.fromOffset(16, 94), UDim2.new(1, -32, 0, 60), colors.Mint, function() action:FireServer("BuyTool") end)
local bagButton = button(shop, "Loading...", UDim2.fromOffset(16, 164), UDim2.new(1, -32, 0, 60), colors.Blue, function() action:FireServer("BuyBag") end)
text(shop, "Session prototype / purchases use earned coins", UDim2.fromOffset(16, 232), UDim2.new(1, -32, 0, 20), colors.Muted, 11)

local function render()
	if not snapshot then return end
	local tool, bag = Config.Tools[snapshot.ToolLevel], Config.Bags[snapshot.BagLevel]
	coinsLabel.Text = tostring(snapshot.Coins) .. " coins"
	tankLabel.Text = if snapshot.Energy == bag.Capacity then "FULL / " .. bag.Capacity else "Tank " .. snapshot.Energy .. " / " .. bag.Capacity
	TweenService:Create(fill, TweenInfo.new(0.15), { Size = UDim2.fromScale(snapshot.Energy / bag.Capacity, 1) }):Play()
	toolLabel.Text = tool.Name .. " / " .. tool.Power .. " per gather"
	local nextTool, nextBag = Config.Tools[snapshot.ToolLevel + 1], Config.Bags[snapshot.BagLevel + 1]
	toolButton.Text = if nextTool then nextTool.Name .. " / " .. nextTool.Cost .. " coins\n" .. nextTool.Power .. " energy per gather" else "Siphon fully upgraded"
	bagButton.Text = if nextBag then nextBag.Name .. " / " .. nextBag.Cost .. " coins\n" .. nextBag.Capacity .. " energy capacity" else "Tank fully upgraded"
	toolButton.Active, toolButton.AutoButtonColor = nextTool ~= nil, nextTool ~= nil
	bagButton.Active, bagButton.AutoButtonColor = nextBag ~= nil, nextBag ~= nil
	local town = snapshot.Town
	if town then
		missionTitle.Text = town.Title
		missionProgress.Text = if town.Finished then "4 of 4 repairs / bridge open" else "Refine energy at gold / " .. town.Current .. " of " .. town.Target
		missionWhy.Text = town.Why
	end
end
feedback.OnClientEvent:Connect(function(data, message, openShop)
	snapshot = data
	render()
	-- Energy gains are already visible in the tank meter; avoid a message per tap.
	if message and string.sub(message, 1, 1) ~= "+" then
		statusLabel.Text = message; statusLabel.Visible = true; lastMessage = os.clock()
	end
	if openShop then shop.Visible = true end
end)

local cameraConnection = nil
local function layout()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local viewport = camera.ViewportSize
	local narrow = viewport.X < 720
	local short = viewport.Y < 500
	local scale = math.min(1, (viewport.X - 24) / 264, if short then 0.78 else 1)
	local hudScale = hud:FindFirstChildOfClass("UIScale") or create("UIScale", {}, hud)
	hudScale.Scale = scale
	local missionScale = mission:FindFirstChildOfClass("UIScale") or create("UIScale", {}, mission)
	missionScale.Scale = scale
	mission.Position = UDim2.fromOffset(12, 12 + 156 * scale + 8)
	mission.Size = UDim2.fromOffset(264, if missionExpanded then 190 else 96)
	missionWhy.Visible = missionExpanded
	missionFooter.Visible = missionExpanded
	missionToggle.Text = if missionExpanded then "TOWN MISSION  -" else "TOWN MISSION  +"
	-- Opening the shop is deliberate; hide the HUD behind it on small screens.
	hud.Visible = not shop.Visible or not narrow
	mission.Visible = not shop.Visible
	local shopScale = shop:FindFirstChildOfClass("UIScale") or create("UIScale", {}, shop)
	shopScale.Scale = math.min(1, (viewport.X - 28) / 330, (viewport.Y - 70) / 264)
	-- Keep these above Roblox's default touch jump control.
	dock.Position = UDim2.new(1, -14, 1, if narrow or short then -158 else -16)
end
relayout = layout
local function watchCamera()
	if cameraConnection then cameraConnection:Disconnect() end
	local camera = workspace.CurrentCamera
	if camera then cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
	layout()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
shop:GetPropertyChangedSignal("Visible"):Connect(layout)
watchCamera()

-- Retry handshake until a snapshot arrives (including with simulated latency).
task.spawn(function()
	while not snapshot do action:FireServer("Sync"); task.wait(1.2) end
end)
task.spawn(function()
	while gui.Parent do
		local active, seconds = Rules.pulse(workspace:GetServerTimeNow() - net:GetAttribute("PulseEpoch"), Config.PulsePeriod, Config.PulseDuration)
		pulseLabel.Text = if active then "PULSE ACTIVE / 2x gather / " .. seconds .. "s" else "Next rift pulse in " .. seconds .. "s"
		pulseLabel.TextColor3 = if active then colors.Mint else colors.Blue
		if os.clock() - lastMessage > 3.5 then
			statusLabel.Visible = snapshot ~= nil and snapshot.Energy == Config.Bags[snapshot.BagLevel].Capacity
			statusLabel.Text = "Tank full / deliver at the gold refinery"
		end
		task.wait(0.2)
	end
end)
