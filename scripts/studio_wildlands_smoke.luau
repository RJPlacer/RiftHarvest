-- RunScript probe. These adapters are inserted in the temporary Studio test session only.
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "GrimhornSmokeClient"
client.Source = [==[
local player = game:GetService("Players").LocalPlayer
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 20)
local progress = net:WaitForChild("GrimhornProbe", 20)
local ui = player:WaitForChild("PlayerGui"):WaitForChild("AwakeningUI", 20)
assert(ui)
local grower = player.Name == "Player1"
local race = if grower then "Barbarian" else "Elf"
local snapshot
net.Snapshot.OnClientEvent:Connect(function(s) snapshot = s end)

local function wild(action)
	net.Request:FireServer("Wildlands", action)
end
local function hasLabel(content)
	for _, child in ui:GetDescendants() do
		if child:IsA("TextLabel") and child.Text == content then return true end
	end
	return false
end
local opened = false
local deadline = os.clock() + 130
while os.clock() < deadline do
	task.wait(0.55)
	local s = snapshot
	if not s or s.SaveMode ~= "Session only - resets on exit" then continue end
	progress:FireServer("HUD")
	local stage = player:GetAttribute("GrimhornProbeStage")
	if stage == "Altar" and s.Race == "" then
		net.Request:FireServer("ChooseRace", race)
	elseif stage == "Gate" and s.Race == race and not s.Arrived then
		net.Request:FireServer("Homeland")
	elseif stage == "Mentor" then
		if s.Role == "" then
			net.Request:FireServer("Role", "Warrior")
		elseif s.Role == "Warrior" then progress:FireServer("Role") end
	elseif stage == "Trail" then
		wild("Travel")
	elseif stage == "Seed" then
		if s.Inventory.HighlandSeed == 1 then progress:FireServer("Seed") else wild("Seed") end
	elseif stage == "Field" and grower then
		if not opened then wild("Field"); opened = true
		elseif s.CropStage == "Empty" and s.FarmerXP == 0 then wild("Plant")
		elseif s.CropStage == "Needs water" then wild("Water")
		elseif s.CropStage == "Ready" then wild("Harvest")
		elseif s.FarmerXP == 10 and s.Inventory.HighlandOats == 3 and hasLabel("Grimhorn oat terrace") then
			progress:FireServer("Harvest")
		end
	elseif stage == "Field" then
		wild("Field")
		if s.CropStage == "Empty" and s.FarmerXP == 0 and not s.Inventory.HighlandOats and hasLabel("Grimhorn oat terrace") then
			progress:FireServer("Independent")
		end
	elseif stage == "Cook" then
		if s.Inventory.OatPorridge == 1 and s.Inventory.HighlandOats == 1 and hasLabel("Highland Porridge\n2 oats  |  Restores 55 hunger") then
			progress:FireServer("Cook")
		else wild("Porridge") end
	end
end
]==]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts

local server = Instance.new("Script")
server.Name = "GrimhornSmokeServer"
server.Source = [==[
local studio = game:GetService("StudioTestService")
if studio:GetTestArgs() ~= "Grimhorn" then return end
local players = game:GetService("Players")
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 20)
local probe = Instance.new("RemoteEvent")
probe.Name = "GrimhornProbe"
probe.Parent = net
local seen = {}
probe.OnServerEvent:Connect(function(p, step)
	seen[p] = seen[p] or {}
	seen[p][step] = true
end)
local deadline = os.clock() + 145
while os.clock() < deadline do
	task.wait(0.22)
	local world = workspace:FindFirstChild("Vaeltharyn")
	local region = world and world:FindFirstChild("Grimhorn Highlands")
	if not region then continue end
	local growerDone, visitorDone = false, false
	for _, p in players:GetPlayers() do
		local progress = seen[p]
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local h = character and character:FindFirstChildOfClass("Humanoid")
		if not (progress and progress.HUD and root and h and h.Health > 0) then continue end
		local grower = p.Name == "Player1"
		local stage = p:GetAttribute("GrimhornProbeStage")
		local nextStage, marker
		if not stage then nextStage, marker = "Altar", world:FindFirstChild("Altar of Origins")
		elseif stage == "Altar" and p:GetAttribute("Awakened") then nextStage, marker = "Gate", world:FindFirstChild("Ancestral Gate")
		elseif stage == "Gate" and grower and root.Position.Z > 500 then nextStage, marker = "Mentor", region:FindFirstChild("Clansworn mentor")
		elseif stage == "Gate" and not grower and root.Position.X < -200 then nextStage, marker = "Trail", world:FindFirstChild("Grimhorn trail marker")
		elseif stage == "Mentor" and progress.Role then nextStage, marker = "Seed", region:FindFirstChild("Clan seed rack")
		elseif stage == "Seed" and progress.Seed or stage == "Trail" and root.Position.Z > 500 then
			nextStage, marker = "Field", region:FindFirstChild("Personal terrace plots")
		elseif stage == "Field" and grower and progress.Harvest then nextStage, marker = "Cook", region:FindFirstChild("Clan hearth") end
		if marker then
			local side = if nextStage == "Mentor" then 0 elseif grower then 2 else -2
			character:PivotTo(CFrame.new(marker.Position + Vector3.new(side, 2, 6)))
			p:SetAttribute("GrimhornProbeStage", nextStage)
		end
		if grower then growerDone = progress.Cook == true else visitorDone = progress.Independent == true end
	end
	if growerDone and visitorDone then
		studio:EndTest("crop harvested and cooked; visitor plot independent")
		return
	end
end
local state = {}
for _, p in players:GetPlayers() do
	table.insert(state, p.Name .. "=" .. tostring(p:GetAttribute("GrimhornProbeStage")))
end
studio:EndTest(table.concat(state, ", "))
]==]
server.Parent = game:GetService("ServerScriptService")

local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "Grimhorn")
end)
print("RIFT_LIVE_GRIMHORN", ok, result)
assert(ok and result == "crop harvested and cooked; visitor plot independent", "Grimhorn live smoke failed")
