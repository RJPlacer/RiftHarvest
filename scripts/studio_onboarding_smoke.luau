local studio = game:GetService("StudioTestService")
local probe = Instance.new("LocalScript")
probe.Name = "LocalAcceptanceProbeClient"
probe.Source = [==[
local player = game:GetService("Players").LocalPlayer
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 20)
if not net then return end
local ready = net:WaitForChild("ProbeClientReady", 20)
local snapshot
net:WaitForChild("Snapshot").OnClientEvent:Connect(function(value) snapshot = value end)
local ui = player:WaitForChild("PlayerGui"):WaitForChild("AwakeningUI", 20)
assert(ui and ready)
local race = if player.Name == "Player1" then "Elf" else "Dwarf"
local deadline = os.clock() + 32
repeat
	task.wait(0.5)
	if snapshot and snapshot.SaveMode == "Session only - resets on exit" then
		ready:FireServer("HUD")
		local stage = player:GetAttribute("ProbeOnboardingStage")
		if stage == "Altar" and snapshot.Race == "" then
			net.Request:FireServer("ChooseRace", race)
		elseif stage == "Gate" and snapshot.Race == race and not snapshot.Arrived then
			net.Request:FireServer("Homeland")
		elseif stage == "Mentor" and snapshot.Arrived and snapshot.Role == "" then
			net.Request:FireServer("Role", if race == "Elf" then "Archer" else "Warrior")
		elseif snapshot.Role ~= "" then
			ready:FireServer("Role", snapshot.Race, snapshot.Role, snapshot.Inventory.Ration)
		end
	end
until os.clock() > deadline
]==]
probe.Parent = game:GetService("StarterPlayer").StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalAcceptanceProbeServer"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local args = studio:GetTestArgs()
if type(args) ~= "number" then return end
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 22)
local ready, completed = {}, {}
if net then
	local event = Instance.new("RemoteEvent")
	event.Name = "ProbeClientReady"
	event.Parent = net
	event.OnServerEvent:Connect(function(player, eventKind, race, role, rations)
		if eventKind == "HUD" then
			ready[player] = true
		elseif eventKind == "Role" and rations == 2 and player:GetAttribute("Awakened") then
			completed[player] = race .. " " .. role
		end
	end)
end
local deadline = os.clock() + 70
local members = game:GetService("Players")
while os.clock() < deadline do
	task.wait(0.2)
	local world = workspace:FindFirstChild("Vaeltharyn")
	if not world then continue end
	local count = 0
	for _, p in members:GetPlayers() do
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if completed[p] then count += 1; continue end
		if ready[p] and root and h and h.Health > 0 then
			local s = p:GetAttribute("ProbeOnboardingStage")
			local stage, location
			if not s then
				stage, location = "Altar", world:FindFirstChild("Altar of Origins")
			elseif s == "Altar" and p:GetAttribute("Awakened") then
				stage, location = "Gate", world:FindFirstChild("Ancestral Gate")
			elseif s == "Gate" and math.abs(root.Position.X) > 200 then
				stage, location = "Mentor", world:FindFirstChild(if root.Position.X < 0 then "Sylvaris trail mentor" else "Irondeep guild mentor")
			end
			if location then
				c:PivotTo(CFrame.new(location.Position + Vector3.new(0, 2, 6)))
				p:SetAttribute("ProbeOnboardingStage", stage)
			end
		end
	end
	if count == args then
		studio:EndTest("two clients onboarded")
		return
	end
end
local state = {}
for _, p in members:GetPlayers() do
	table.insert(state, p.Name .. "=" .. (completed[p] or p:GetAttribute("ProbeOnboardingStage") or (if ready[p] then "HUD" else "joined")))
end
studio:EndTest(table.concat(state, ", "))
]==]
server.Parent = game:GetService("ServerScriptService")
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, 2)
end)
print("RIFT_LIVE_ONBOARDING", ok, result)
assert(ok and result == "two clients onboarded", "Expected two local clients through race and role selection")
