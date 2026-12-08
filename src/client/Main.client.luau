local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet")
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Catalog)
local modules = script.Parent:WaitForChild("ClientModules")
require(modules:WaitForChild("ClansfolkLife")).start(player)
require(modules:WaitForChild("ArrivalCamera")).bind(player, net:WaitForChild("ArrivalView"))
require(modules:WaitForChild("Effects")).start(net:WaitForChild("Effect"))
local setQuiet = require(modules:WaitForChild("Ambient")).start()
local setWeather = require(modules:WaitForChild("WeatherEffects")).start()
local homelandTint = Instance.new("ColorCorrectionEffect")
homelandTint.Name = "Local homeland colors"
homelandTint.Enabled = false
homelandTint.Parent = Lighting
local gui = Instance.new("ScreenGui")
gui.Name = "AwakeningUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local Profile = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Profile)
local backpack
local function request(action, arg)
	net.Request:FireServer(action, arg)
end
local journal = require(modules:WaitForChild("Journal")).new(gui, request, Profile, function()
	if backpack then
		backpack.close()
	end
end)

local ink = Color3.fromRGB(25, 30, 29)
local parchment = Color3.fromRGB(232, 222, 196)
local function text(parent, content, height)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -24, 0, height)
	l.BackgroundTransparency = 1
	l.Text = content
	l.TextColor3 = parchment
	l.TextSize = 16
	l.Font = Enum.Font.Garamond
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end
local hudHeight = 285
local hud = Instance.new("Frame")
hud.Size = UDim2.new(0.34, 0, 0, hudHeight)
hud.Position = UDim2.fromOffset(12, 10)
hud.BackgroundColor3 = ink
hud.BackgroundTransparency = 0.12
hud.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MinSize = Vector2.new(190, 285)
limit.MaxSize = Vector2.new(320, 285)
limit.Parent = hud
local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingTop = UDim.new(0, 9)
padding.Parent = hud
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.Parent = hud
text(hud, "RIFTHARVEST  /  THE AWAKENING", 26)
local identity = text(hud, "An unawakened traveler", 24)
local health = text(hud, "Health --", 22)
local staminaText = text(hud, "Stamina -- / -- | Shift: dodge", 20)
staminaText.Name = "StaminaStatus"
local staminaTrack = Instance.new("Frame")
staminaTrack.Size = UDim2.new(1, -24, 0, 5)
staminaTrack.BackgroundColor3 = Color3.fromRGB(53, 64, 54)
staminaTrack.BorderSizePixel = 0
staminaTrack.Parent = hud
local staminaFill = Instance.new("Frame")
staminaFill.Size = UDim2.fromScale(1, 1)
staminaFill.BackgroundColor3 = Color3.fromRGB(162, 196, 117)
staminaFill.BorderSizePixel = 0
staminaFill.Parent = staminaTrack
local objective = text(hud, "Approach the altar and awaken your ancestry.", 52)
local pack = text(hud, "Mana stones 0 / 60", 38)
local survival = text(hud, "Mana -- | Hunger --", 20)
local weather = text(hud, "", 18)
weather.Name = "WeatherStatus"
weather.TextSize = 14
weather.TextColor3 = Color3.fromRGB(183, 211, 230)
weather.Visible = false
local mode = text(hud, "Session only - resets on exit", 20)
mode.TextColor3 = Color3.fromRGB(186, 183, 166)
mode.TextSize = 13
local toggle = Instance.new("TextButton")
toggle.Size = UDim2.fromOffset(80, 28)
toggle.Position = UDim2.new(1, -92, 0, 12)
toggle.Text = "HUD -"
toggle.TextColor3 = parchment
toggle.BackgroundColor3 = ink
toggle.Parent = gui
toggle.Activated:Connect(function()
	hud.Visible = not hud.Visible
	toggle.Text = if hud.Visible then "HUD -" else "HUD +"
end)
local notice = Instance.new("TextLabel")
notice.Size = UDim2.new(0.84, 0, 0, 54)
notice.Position = UDim2.new(0.08, 0, 1, -152)
notice.BackgroundColor3 = ink
notice.BackgroundTransparency = 0.2
notice.TextColor3 = parchment
notice.TextSize = 17
notice.Font = Enum.Font.Garamond
notice.TextWrapped = true
notice.Text =
	"WASD / thumbstick to move. E / tap to interact. F / Strike: attack. H / Sheathe: stow. Q / Ancestry: skill. Shift / Dodge: evade (30 stamina)."
notice.Parent = gui
local selection = Instance.new("Frame")
selection.Size = UDim2.fromScale(0.9, 0.8)
selection.Position = UDim2.fromScale(0.05, 0.1)
selection.BackgroundColor3 = ink
selection.Visible = false
selection.ZIndex = 5
selection.Parent = gui
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.fromScale(1, 1)
scroll.BackgroundTransparency = 1
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.ScrollBarThickness = 6
scroll.ZIndex = 6
scroll.Parent = selection
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 16)
pad.PaddingTop = UDim.new(0, 16)
pad.Parent = scroll
local flow = Instance.new("UIListLayout")
flow.Padding = UDim.new(0, 12)
flow.Parent = scroll
text(scroll, "THE ALTAR REMEMBERS YOU", 32).ZIndex = 7
text(scroll, "The Keeper of Origins awaits your choice. Your ancestry remains with this character.", 54).ZIndex =
	7
for _, race in Catalog.RaceOrder do
	local stats = Catalog.Races[race]
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -32, 0, if race == "Vampire" or race == "Ghoul" then 115 else 100)
	button.ZIndex = 7
	button.BackgroundColor3 = if race == "Elf"
		then Color3.fromRGB(47, 80, 60)
		elseif race == "Dwarf" then Color3.fromRGB(87, 70, 47)
		elseif race == "Vampire" then Color3.fromRGB(86, 44, 68)
		elseif race == "Ghoul" then Color3.fromRGB(53, 75, 74)
		else Color3.fromRGB(93, 58, 49)
	button.TextColor3 = parchment
	button.TextSize = 18
	button.Font = Enum.Font.Garamond
	button.TextWrapped = true
	button.Text = race
		.. " | "
		.. stats.Homeland
		.. "\nHP "
		.. stats.Health
		.. "   Power "
		.. stats.Power
		.. "   Mana "
		.. stats.Mana
		.. "\n"
		.. stats.Ability
		.. " - "
		.. Catalog.AbilityDescription[race]
	button.Parent = scroll
	button.Activated:Connect(function()
		net.Request:FireServer("ChooseRace", race)
		selection.Visible = false
	end)
end
local close = Instance.new("TextButton")
close.Size = UDim2.new(1, -32, 0, 44)
close.Text = "Return to the hollow"
close.ZIndex = 7
close.BackgroundColor3 = Color3.fromRGB(54, 58, 55)
close.TextColor3 = parchment
close.Parent = scroll
close.Activated:Connect(function()
	selection.Visible = false
end)
backpack = require(modules:WaitForChild("Backpack")).new(gui, request, Profile, Catalog, function()
	journal.close()
end, function()
	return selection.Visible or journal.isOpen()
end)
journal.onVisibilityChanged(backpack.refreshVisibility)
selection:GetPropertyChangedSignal("Visible"):Connect(function()
	if selection.Visible then
		backpack.close()
		journal.close()
	end
	backpack.refreshVisibility()
end)
local keys = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6,
}
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() or selection.Visible then
		return
	end
	if input.KeyCode == Enum.KeyCode.B then
		backpack.toggle()
	elseif input.KeyCode == Enum.KeyCode.J then
		journal.toggle("Journal")
	elseif input.KeyCode == Enum.KeyCode.C then
		journal.toggle("Character")
	elseif input.KeyCode == Enum.KeyCode.K then
		journal.toggle("Professions")
	elseif keys[input.KeyCode] then
		backpack.quick(keys[input.KeyCode])
	end
end)
local awakened = false
local mounted = false
local roleSkills = {
	Cleric = { action = "Grace", title = "Grace" },
	Assassin = { action = "VeilStep", title = "Veil Step" },
}
local boundSkill
local function dismount(_, state)
	if state == Enum.UserInputState.Begin then
		net.Request:FireServer("Stable", "Dismount")
	end
	return Enum.ContextActionResult.Sink
end
local function action(name, state)
	if
		state ~= Enum.UserInputState.Begin
		or selection.Visible
		or journal.isOpen()
		or backpack.isOpen()
		or not awakened
	then
		return Enum.ContextActionResult.Pass
	end
	if name == "Dodge" then
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local direction = "Forward"
		if h and root and h.MoveDirection.Magnitude > 0.1 then
			local forward = h.MoveDirection:Dot(root.CFrame.LookVector)
			local right = h.MoveDirection:Dot(root.CFrame.RightVector)
			direction = if math.abs(right) > math.abs(forward)
				then (if right > 0 then "Right" else "Left")
				elseif forward < 0 then "Back"
				else "Forward"
		end
		net.Request:FireServer("Dodge", direction)
	else
		net.Request:FireServer(
			if name == "Strike"
				then "Attack"
				elseif name == "Guard" then "Block"
				elseif name == "Ancestry" then "Ability"
				else name
		)
	end
	return Enum.ContextActionResult.Sink
end
ContextActionService:BindAction("Strike", action, true, Enum.KeyCode.F, Enum.KeyCode.ButtonR2)
ContextActionService:BindAction("Ancestry", action, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonL2)
ContextActionService:BindAction(
	"Dodge",
	action,
	true,
	Enum.KeyCode.LeftShift,
	Enum.KeyCode.LeftControl,
	Enum.KeyCode.ButtonB
)
ContextActionService:BindAction("Guard", action, true, Enum.KeyCode.G, Enum.KeyCode.ButtonL1)
ContextActionService:BindAction("Sheathe", action, true, Enum.KeyCode.H)
ContextActionService:SetTitle("Sheathe", "Sheathe")
ContextActionService:SetPosition("Sheathe", UDim2.new(1, -105, 1, -410))
ContextActionService:SetTitle("Guard", "Guard")
ContextActionService:SetPosition("Guard", UDim2.new(1, -200, 1, -280))
ContextActionService:SetTitle("Dodge", "Dodge")
ContextActionService:SetPosition("Dodge", UDim2.new(1, -105, 1, -280))
ContextActionService:SetTitle("Strike", "Strike")
ContextActionService:SetTitle("Ancestry", "Ancestry")
ContextActionService:SetPosition("Strike", UDim2.new(1, -105, 1, -190))
ContextActionService:SetPosition("Ancestry", UDim2.new(1, -200, 1, -190))
local function healthUpdate()
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if h then
		health.Text = string.format("Health %d / %d", math.ceil(h.Health), h.MaxHealth)
	end
end
local function character(c)
	local h = c:WaitForChild("Humanoid")
	h.HealthChanged:Connect(healthUpdate)
	healthUpdate()
end
player.CharacterAdded:Connect(character)
if player.Character then
	task.spawn(character, player.Character)
end
net.Snapshot.OnClientEvent:Connect(function(s)
	setQuiet(s.Quiet)
	setWeather(s.Weather, s.WeatherCovered)
	local warm = s.WarmSeconds > 0
	local showWeather = s.WeatherSeconds > 0 or s.Drenched or warm
	if weather.Visible ~= showWeather then
		weather.Visible = showWeather
		local height = if showWeather then hudHeight + 22 else hudHeight
		hud.Size = UDim2.new(0.34, 0, 0, height)
		limit.MinSize = Vector2.new(190, height)
		limit.MaxSize = Vector2.new(320, height)
	end
	weather.Text = if s.Drenched
		then (if s.WeatherCovered or warm then "Drenched | Drying" else "Drenched | Hunger rises")
		elseif warm then (if s.WeatherSeconds > 0 then s.Weather .. " | " else "")
			.. "Warm "
			.. s.WarmSeconds
			.. "s"
		else s.Weather .. (if s.WeatherCovered then " | Sheltered" else "")
	local ashenHollow = s.Region == "AshenHollow"
	homelandTint.Enabled = ashenHollow or s.Region == "Nocthar" or s.Region == "Marsh"
	homelandTint.TintColor = if s.Region == "Nocthar"
		then Color3.fromRGB(220, 199, 231)
		elseif s.Region == "Marsh" then Color3.fromRGB(197, 226, 209)
		else Color3.fromRGB(218, 228, 238)
	homelandTint.Contrast = if s.Region == "Nocthar" then 0.1 elseif ashenHollow then 0.067 else 0.02
	homelandTint.Saturation = if ashenHollow then -0.22 else 0
	homelandTint.Brightness = if ashenHollow then 0.035 else 0
	awakened = s.Race ~= ""
	if s.Mounted ~= mounted then
		mounted = s.Mounted
		if mounted then
			ContextActionService:BindAction("Dismount", dismount, true, Enum.KeyCode.X, Enum.KeyCode.ButtonY)
			ContextActionService:SetTitle("Dismount", "Dismount")
			ContextActionService:SetPosition("Dismount", UDim2.new(1, -105, 1, -345))
		else
			ContextActionService:UnbindAction("Dismount")
		end
	end
	local skill = if s.Mounted then nil else roleSkills[s.Role]
	if skill ~= boundSkill then
		if boundSkill then
			ContextActionService:UnbindAction(boundSkill.action)
		end
		boundSkill = skill
		if skill then
			ContextActionService:BindAction(skill.action, action, true, Enum.KeyCode.R, Enum.KeyCode.ButtonR1)
			ContextActionService:SetTitle(skill.action, skill.title)
			ContextActionService:SetPosition(skill.action, UDim2.new(1, -200, 1, -345))
		end
	end
	journal.update(s)
	backpack.update(s)
	survival.Text =
		string.format("Mana %d/%d | Hunger %d%%", math.floor(s.Mana), s.Stats.Mana or 0, math.floor(s.Hunger))
	identity.Text = if awakened
		then s.Race .. " / " .. (if s.Role == "" then "Wayfarer" else s.Role) .. " / XP " .. s.XP
		else "An unawakened traveler"
	local inv = s.Inventory
	pack.Text = string.format(
		"Bag [B] %d/60 | Nature %d | Earth %d | Void %d",
		s.Count,
		inv.Nature_Common or 0,
		inv.Earth_Common or 0,
		inv.Void_Rare or 0
	)
	mode.Text = s.SaveMode
	local value, maximum = s.Stamina or 0, s.MaxStamina or 1
	if mounted then
		value, maximum = s.MountStamina, 100
	end
	staminaText.Text = if mounted
		then string.format("Ram stamina %d/100 | X: dismount", math.floor(value))
		elseif s.VeilStrikeSeconds > 0 then string.format(
			"Stamina %d/%d | Veil strike %ds",
			math.floor(value),
			maximum,
			s.VeilStrikeSeconds
		)
		else string.format("Stamina %d/%d | Dodge 30", math.floor(value), maximum)
	staminaFill.Size = UDim2.fromScale(math.clamp(value / maximum, 0, 1), 1)
	staminaFill.BackgroundColor3 = if value >= 30
		then Color3.fromRGB(162, 196, 117)
		else Color3.fromRGB(198, 126, 93)
	objective.Text = if not awakened
		then "Read inscriptions or approach the Altar of Origins."
		elseif
			not s.Arrived
		then "Choose a circlet at the altar, then follow the south road to the Ancestral Gate in the east meadow."
		elseif s.Role == "" then "Speak to the homeland mentor and choose a combat role."
		elseif s.InRift then "Sentinel "
			.. s.BossHealth
			.. " HP / "
			.. s.RiftSeconds
			.. "s. Evade red attacks!"
		elseif s.RiftWins > 0 then "The first fracture is sealed. Explore and prepare for the next chapter."
		elseif
			(inv.Nature_Common or 0) + (inv.Earth_Common or 0) >= 3
		then "Return via the homeland waystone. Follow the north road to the Fractured Gate."
		else "Follow the trail to the corrupted stones. F: attack / Q: ancestry / G: guard."
	if s.Message ~= "" then
		notice.Text = s.Message
	end
	if s.Choose then
		selection.Visible = true
	end
	healthUpdate()
end)
net.Request:FireServer("Sync")
