-- Stages supplies, profile XP and avatar positions in the temporary local Studio test.
local studio = game:GetService("StudioTestService")
local main = game:GetService("ServerScriptService").RiftServer.Main
main.Source ..= [==[
if game:GetService("StudioTestService"):GetTestArgs() == "ward coat upgrade" then
	local setup = Instance.new("BindableFunction")
	setup.Name = "WardCoatProbeSetup"
	setup.OnInvoke = function(player, phase)
		local profile = gameService.data.sessions[player].data
		if phase == "Forge" then return gameService.world.villageForge end
		local Profile = require(game:GetService("ReplicatedStorage").Shared.Profile)
		assert(Profile.add(profile, "WardCoat", 1))
		if player.Name == "Player1" then
			profile.ForgeXP = 30
			assert(Profile.add(profile, "GrowthEssence", 1) and Profile.add(profile, "IronIngot", 1))
			return gameService.world.highlands.refinery
		end
		profile.ForgeXP = 70
		profile.Wildlands.HerbalXP = 20
		assert(Profile.add(profile, "Crimson_Common", 1) and Profile.add(profile, "Void_Common", 1))
		assert(Profile.add(profile, "Essence", 1))
		return gameService.world.darkHomelands.Marsh.still
	end
	setup.Parent = script.Parent
end
]==]
local client = Instance.new("LocalScript")
client.Name = "WardCoatProbeClient"
client.Source = [==[
local player = game:GetService("Players").LocalPlayer
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = net:WaitForChild("WardCoatProbe", 25)
local gui = player:WaitForChild("PlayerGui"):WaitForChild("AwakeningUI", 25)
local briar = player.Name == "Player1"
local race = if briar then "Elf" else "Ghoul"
local style = if briar then "Briar" else "Gloam"
local inlay = style .. "Inlay"
local upgrade = style .. "WardCoat"
local name = style .. " Ward Coat"
local snapshot
net.Snapshot.OnClientEvent:Connect(function(s) snapshot = s end)
local function hasText(text)
	for _, object in gui:GetDescendants() do
		if object:IsA("TextLabel") and object.Text == text then return true end
	end
	return false
end
local function action(name, arg) net.Request:FireServer(name, arg) end
local finished = false
while true do
	task.wait(0.4)
	local s, c = snapshot, player.Character
	if not s or not c then continue end
	probe:FireServer("Ready")
	local phase = player:GetAttribute("ArmorProbePhase")
	if phase == "Altar" and s.Race == "" then
		action("ChooseRace", race)
	elseif phase == "Gate" and not s.Arrived then
		action("Homeland")
	elseif phase == "Inlay" then
		if not s.Equipment.Armor then action("Equip", "WardCoat")
		elseif not s.Inventory[inlay] then action(if briar then "Wildlands" else "Region", inlay)
		elseif s.Equipment.Armor == "WardCoat" and s.Inventory[inlay] == 1 then probe:FireServer("Inlay") end
	elseif phase == "Forge" then
		local decoration = c:FindFirstChild("ArmorFeatures")
		if not s.Inventory[upgrade] then
			action("Craft", upgrade)
		elseif not finished then
			local expected = if briar then "+1 Defense" else "+2 Resistance"
			local rank = if briar then "Blacksmith rank 1 | 40/70 XP" else "Blacksmith rank 2 | 80 XP"
			if s.Stats.ArmorAffinity == expected and s.Stats.ArmorName == name
				and s.Equipment.Armor == upgrade and not s.Inventory.WardCoat and not s.Inventory[inlay]
				and decoration and decoration:GetAttribute("ArmorName") == name and hasText(rank) then
				finished = true
				action("Equip", upgrade)
			end
		elseif not s.Equipment.Armor and not decoration and not s.Stats.ArmorAffinity then
			probe:FireServer("Passed")
		end
	end
end
]==]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts

local server = Instance.new("Script")
server.Name = "WardCoatProbeServer"
server.Source = [==[
local studio = game:GetService("StudioTestService")
if studio:GetTestArgs() ~= "ward coat upgrade" then return end
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local setup = game:GetService("ServerScriptService").RiftServer:WaitForChild("WardCoatProbeSetup", 25)
local probe = Instance.new("RemoteEvent")
probe.Name, probe.Parent = "WardCoatProbe", net
local seen = {}
probe.OnServerEvent:Connect(function(p, flag)
	seen[p] = seen[p] or {}
	seen[p][flag] = true
end)
local function move(p, marker, side, phase)
	p.Character:PivotTo(CFrame.new(marker.Position + Vector3.new(side, 2, 6)))
	p:SetAttribute("ArmorProbePhase", phase)
end
local players = game:GetService("Players")
local world = workspace:WaitForChild("Vaeltharyn", 25)
local deadline = os.clock() + 65
while os.clock() < deadline do
	task.wait(0.22)
	local done = 0
	for _, p in players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local status = seen[p]
		if not (root and status and status.Ready) then continue end
		local phase = p:GetAttribute("ArmorProbePhase")
		local side = if p.Name == "Player1" then -2 else 2
		if not phase then
			move(p, world["Altar of Origins"], side, "Altar")
		elseif phase == "Altar" and p:GetAttribute("Awakened") then
			move(p, world["Ancestral Gate"], side, "Gate")
		elseif phase == "Gate" and math.abs(root.Position.X) > 200 then
			move(p, setup:Invoke(p, "Seed"), 0, "Inlay")
		elseif phase == "Inlay" and status.Inlay then
			move(p, setup:Invoke(p, "Forge"), side, "Forge")
		elseif phase == "Forge" and status.Passed then
			done += 1
		end
	end
	if done == 2 then
		studio:EndTest("both inlays, ancestry bonuses and armor visuals passed")
		return
	end
end
local phases = {}
for _, player in players:GetPlayers() do
	table.insert(phases, player.Name .. "=" .. tostring(player:GetAttribute("ArmorProbePhase")))
end
studio:EndTest(table.concat(phases, ", "))
]==]
server.Parent = game:GetService("ServerScriptService")
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "ward coat upgrade")
end)
print("RIFT_ARMOR_LIVE", ok, result)
assert(ok and result == "both inlays, ancestry bonuses and armor visuals passed", result)
