-- Seeds ingredients and stages the rain clock in a temporary Studio session.
local studio = game:GetService("StudioTestService")
local main = game:GetService("ServerScriptService").RiftServer.Main
main.Source ..= [==[
if game:GetService("StudioTestService"):GetTestArgs() == "profession cooking" then
	local setup = Instance.new("BindableFunction")
	setup.Name = "ProfessionProbeSetup"
	setup.OnInvoke = function(player, stage)
		if stage == "Rain" then
			gameService.weatherStarted = os.clock() - 110
			return
		end
		local s = gameService.data.sessions[player]
		if not s or not s.data.Arrived then return false end
		local Profile = require(game:GetService("ReplicatedStorage").Shared.Profile)
		assert(Profile.add(s.data, "HighlandOats", if player.Name == "Player1" then 8 else 2))
		assert(Profile.add(s.data, "RiverPerch", 1))
		return true
	end
	setup.Parent = script.Parent
end
]==]
local client = Instance.new("LocalScript")
client.Name = "ProfessionProbeClient"
client.Source = [==[
local player = game:GetService("Players").LocalPlayer
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = net:WaitForChild("ProfessionProbe", 25)
local ui = player:WaitForChild("PlayerGui"):WaitForChild("AwakeningUI", 25)
local cook = player.Name == "Player1"
local snapshot
local sawLock = false
net.Snapshot.OnClientEvent:Connect(function(s)
	snapshot = s
	if s.Message == "Requires Cook rank 1." then sawLock = true end
end)
local function wild(action) net.Request:FireServer("Wildlands", action) end
local function hasLabel(title)
	for _, obj in ui:GetDescendants() do
		if obj:IsA("TextLabel") and obj.Text == title then return true end
	end
	return false
end
local weather = ui:FindFirstChild("WeatherStatus", true)
local rain = workspace:WaitForChild("Local rainfall", 20):WaitForChild("Rain streaks", 20)
while true do
	task.wait(0.4)
	local s = snapshot
	if not s then continue end
	probe:FireServer("Ready")
	local phase = player:GetAttribute("ProfessionPhase")
	if phase == "Altar" and s.Race == "" then
		net.Request:FireServer("ChooseRace", "Barbarian")
	elseif phase == "Gate" and not s.Arrived then
		net.Request:FireServer("Homeland")
	elseif phase == "Cook" and cook then
		if s.CookXP < 30 then
			wild("Porridge")
		elseif not s.Inventory.CopperfinChowder then
			wild("CopperfinChowder")
		elseif s.CookXP == 45 and s.Role == "" and hasLabel("Cook rank 1 | 45/80 XP") then
			probe:FireServer("Cooked")
		end
	elseif phase == "Cook" then
		if sawLock and s.CookXP == 0 and s.Inventory.RiverPerch == 1 and s.Inventory.HighlandOats == 2
			and hasLabel("Copperfin Chowder | Requires Cook rank 1") then
			probe:FireServer("Independent")
		else
			wild("CopperfinChowder")
		end
	elseif phase == "Rain" then
		if cook and s.Inventory.CopperfinChowder then
			net.Request:FireServer("Use", "CopperfinChowder")
		elseif cook and s.WarmSeconds > 0 and not s.Drenched and rain.Enabled and weather.Text:find("Warm", 1, true) then
			probe:FireServer("Warm")
		elseif not cook and s.WarmSeconds == 0 and s.Drenched and rain.Enabled then
			probe:FireServer("Wet")
		end
	end
end
]==]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts

local server = Instance.new("Script")
server.Name = "ProfessionProbeServer"
server.Source = [==[
local studio = game:GetService("StudioTestService")
if studio:GetTestArgs() ~= "profession cooking" then return end
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local setup = game:GetService("ServerScriptService").RiftServer:WaitForChild("ProfessionProbeSetup", 25)
local probe = Instance.new("RemoteEvent")
probe.Name, probe.Parent = "ProfessionProbe", net
local seen = {}
probe.OnServerEvent:Connect(function(p, flag)
	seen[p] = seen[p] or {}
	seen[p][flag] = true
end)
local function near(p, marker, side)
	p.Character:PivotTo(CFrame.new(marker.Position + Vector3.new(side, 2, 6)))
end
local players = game:GetService("Players")
local world = workspace:WaitForChild("Vaeltharyn", 25)
local highlands = world:WaitForChild("Grimhorn Highlands")
local sawRain = false
local deadline = os.clock() + 65
while os.clock() < deadline do
	task.wait(0.24)
	local cook, other = players:FindFirstChild("Player1"), players:FindFirstChild("Player2")
	if not (cook and other) then continue end
	for _, p in { cook, other } do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not (root and seen[p] and seen[p].Ready) then continue end
		local phase = p:GetAttribute("ProfessionPhase")
		local side = if p == cook then 2 else -2
		if not phase then
			near(p, world["Altar of Origins"], side)
			p:SetAttribute("ProfessionPhase", "Altar")
		elseif phase == "Altar" and p:GetAttribute("Awakened") then
			near(p, world["Ancestral Gate"], side)
			p:SetAttribute("ProfessionPhase", "Gate")
		elseif phase == "Gate" and root.Position.Z > 504 then
			near(p, highlands["Clan hearth"], side)
			assert(setup:Invoke(p, "Ingredients"))
			p:SetAttribute("ProfessionPhase", "Cook")
		end
	end
	local first, second = seen[cook], seen[other]
	if not (first and second and first.Cooked and second.Independent) then continue end
	if not sawRain then
		sawRain = true
		setup:Invoke(cook, "Rain")
		cook.Character:PivotTo(CFrame.new(-4, 4, 610))
		other.Character:PivotTo(CFrame.new(4, 4, 610))
		cook:SetAttribute("ProfessionPhase", "Rain")
		other:SetAttribute("ProfessionPhase", "Rain")
	elseif first.Warm and second.Wet then
		studio:EndTest("independent Cook XP, recipe lock, local rain and warmth passed")
		return
	end
end
local state = {}
for _, player in players:GetPlayers() do
	table.insert(state, player.Name .. "=" .. tostring(player:GetAttribute("ProfessionPhase")))
end
studio:EndTest(table.concat(state, ", "))
]==]
server.Parent = game:GetService("ServerScriptService")
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "profession cooking")
end)
print("RIFT_PROFESSIONS_LIVE", ok, result)
assert(ok and result == "independent Cook XP, recipe lock, local rain and warmth passed", result)
