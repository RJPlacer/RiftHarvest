-- Uses live clients. Only the test place's clock and both test avatar positions are staged.
local studio = game:GetService("StudioTestService")
local main = game:GetService("ServerScriptService").RiftServer.Main
main.Source ..= "\ngameService.weatherStarted = os.clock() - 243\n"

local client = Instance.new("LocalScript")
client.Name = "WeatherProbeClient"
client.Source = [==[
local player = game:GetService("Players").LocalPlayer
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = net:WaitForChild("WeatherProbe", 25)
local gui = player:WaitForChild("PlayerGui"):WaitForChild("AwakeningUI", 25)
local weather = gui:FindFirstChild("WeatherStatus", true)
local lighting = game:GetService("Lighting")
local rain = workspace:WaitForChild("Local rainfall", 20):WaitForChild("Rain streaks", 20)
net.Snapshot.OnClientEvent:Connect(function(snapshot)
	task.defer(function()
		local phase = player:GetAttribute("WeatherPhase")
		if phase == "Open" then
			if snapshot.Weather == "Storm" and rain.Enabled and weather.Visible and lighting.FogEnd == 155 then
				probe:FireServer("Open")
			end
		elseif phase == "Roof" then
			if snapshot.Weather == "Storm" and snapshot.WeatherCovered and not rain.Enabled
				and weather.Text == "Storm | Sheltered" then
				probe:FireServer("Roof")
			end
		elseif phase == "Clear" or phase == "Village" then
			if snapshot.Weather == "Clear" and not rain.Enabled and not weather.Visible and lighting.FogEnd == 820 then
				probe:FireServer(phase)
			end
		end
	end)
end)
probe:FireServer("Ready")
]==]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts

local server = Instance.new("Script")
server.Name = "WeatherProbeServer"
server.Source = [==[
local studio = game:GetService("StudioTestService")
if studio:GetTestArgs() ~= "local weather" then return end
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = Instance.new("RemoteEvent")
probe.Name, probe.Parent = "WeatherProbe", net
local seen = {}
probe.OnServerEvent:Connect(function(p, flag)
	seen[p] = seen[p] or {}
	seen[p][flag] = true
end)
local players = game:GetService("Players")
local function move(p, phase, at)
	p.Character:PivotTo(CFrame.new(at))
	p:SetAttribute("WeatherPhase", phase)
end
local world = workspace:WaitForChild("Vaeltharyn", 28)
local altar = world:FindFirstChild("Altar of Origins")
local gate = world:FindFirstChild("Ancestral Gate")
local highlands = world:FindFirstChild("Grimhorn Highlands")
local hearth = highlands:FindFirstChild("Clan hearth")
local open = Vector3.new(2, 4, 610)
local sheltered = Vector3.new(29, 4, 555)
local deadline = os.clock() + 45
repeat
	task.wait(0.28)
	local complete = 0
	for _, p in players:GetPlayers() do
		if not (seen[p] and seen[p].Ready and p.Character and p.Character:FindFirstChild("HumanoidRootPart")) then
			continue
		end
		local phase = p:GetAttribute("WeatherPhase")
		if p.Name == "Player1" then
			if not phase then
				move(p, "Altar", altar.Position + Vector3.new(0, 2, 5))
			elseif phase == "Altar" and p:GetAttribute("Awakened") then
				move(p, "Gate", gate.Position + Vector3.new(0, 2, 5))
			elseif phase == "Gate" and p.Character.HumanoidRootPart.Position.Z > 504 then
				move(p, "Open", open)
			elseif phase == "Open" and seen[p].Open then
				move(p, "Roof", sheltered)
			elseif phase == "Roof" and seen[p].Roof then
				move(p, "Clear", Vector3.new(0, 5, 25))
			elseif phase == "Clear" and seen[p].Clear then
				complete += 1
			end
		elseif not phase then
			move(p, "Village", Vector3.new(0, 5, 24))
		elseif seen[p].Village then
			complete += 1
		end
	end
	if complete == 2 then
		studio:EndTest("local storm, roof and clear transitions passed with a dry village client")
		return
	end
until os.clock() >= deadline
local phases = {}
for _, p in players:GetPlayers() do
	table.insert(phases, p.Name .. "=" .. tostring(p:GetAttribute("WeatherPhase")))
end
studio:EndTest(table.concat(phases, ", "))
]==]
server.Parent = game:GetService("ServerScriptService")
-- Test avatar still crosses the ordinary ancestry gate through the same requests as a player.
client.Source = client.Source
	.. [==[
while true do
	task.wait(0.45)
	local phase = player:GetAttribute("WeatherPhase")
	if phase == "Altar" then
		net.Request:FireServer("ChooseRace", "Barbarian")
	elseif phase == "Gate" then
		net.Request:FireServer("Homeland")
	end
end
]==]
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "local weather")
end)
print("RIFT_WEATHER_LIVE", ok, result)
assert(ok and result == "local storm, roof and clear transitions passed with a dry village client", result)
