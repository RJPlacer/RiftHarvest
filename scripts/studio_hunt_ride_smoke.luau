-- Real local client, with staged approaches so travel time does not dominate the run.
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "TrailRamSmokeClient"
client.Source = [==[
local player = game:GetService("Players").LocalPlayer
if player.Name ~= "Player1" then return end
local run = game:GetService("RunService")
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = net:WaitForChild("TrailRamProbe", 25)
local gui = player:WaitForChild("PlayerGui"):WaitForChild("AwakeningUI", 25)
assert(gui)
local s
net.Snapshot.OnClientEvent:Connect(function(snapshot) s = snapshot end)
local function request(action, value)
	net.Request:FireServer(action, value)
end
local moving = false
run:BindToRenderStep("TrailRamProbeMovement", Enum.RenderPriority.Input.Value + 5, function()
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h and moving then h:Move(Vector3.new(0, 0, 1), false) end
end)
local rode, sawHud = false, false
while true do
	task.wait(0.45)
	if not s then continue end
	probe:FireServer("HUD")
	local phase = player:GetAttribute("TrailProbePhase")
	if phase == "Altar" and s.Race == "" then
		request("ChooseRace", "Elf")
	elseif phase == "Gate" and s.Race == "Elf" and not s.Arrived then
		request("Homeland")
	elseif phase == "Mentor" then
		if s.Role == "" then request("Role", "Archer") else probe:FireServer("Role") end
	elseif phase == "Trail" then
		request("Wildlands", "Travel")
	elseif phase == "Hunt" then
		request("Attack")
	elseif phase == "Harvest" then
		if s.HunterXP == 10 and s.Inventory.DeerHide == 1 and s.Inventory.Venison == 1 then
			probe:FireServer("Share")
		else request("HarvestRemains", player:GetAttribute("TrailProbeRemains")) end
	elseif phase == "Gather1" or phase == "Gather2" then
		local n = if phase == "Gather1" then 1 else 2
		if (s.Inventory.Riverwood or 0) >= n then probe:FireServer(phase) else request("Gather", "Riverwood" .. n) end
	elseif phase == "Forge" then
		if s.Inventory.TrailSaddle == 1 then probe:FireServer("Saddle") else request("Craft", "TrailSaddle") end
	elseif phase == "Ride" then
		if not s.TrailRam then request("Stable", "Fit")
		elseif not s.Mounted and not rode then request("Stable", "Ride")
		elseif s.Mounted then
			local c = player.Character
			local ram = c and c:FindFirstChild("Grimhorn trail ram")
			if ram then
				moving = true
				for _, ui in gui:GetDescendants() do
					if ui:IsA("TextLabel") and ui.Text:find("Ram stamina", 1, true) then sawHud = true end
				end
				if s.MountStamina < 88 and sawHud then
					rode, moving = true, false
					local h = c:FindFirstChildOfClass("Humanoid")
					h:Move(Vector3.zero, false)
					request("Stable", "Dismount")
				end
			end
		elseif rode and sawHud then probe:FireServer("Rode") end
	end
end
]==]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts

local server = Instance.new("Script")
server.Name = "TrailRamSmokeServer"
server.Source = [==[
local studio = game:GetService("StudioTestService")
if studio:GetTestArgs() ~= "hunt ride" then return end
local players = game:GetService("Players")
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = Instance.new("RemoteEvent")
probe.Name = "TrailRamProbe"
probe.Parent = net
local seen = {}
probe.OnServerEvent:Connect(function(_, flag) seen[flag] = true end)
local function go(player, phase, point, facing)
	player.Character:PivotTo(if facing then CFrame.lookAt(point, facing) else CFrame.new(point))
	player:SetAttribute("TrailProbePhase", phase)
end
local function near(marker)
	return marker.Position + Vector3.new(0, 2, 6)
end
local deadline = os.clock() + 72
local rideStart, normalHip, normalJump
while os.clock() < deadline do
	task.wait(0.18)
	local player = players:FindFirstChild("Player1")
	local world = workspace:FindFirstChild("Vaeltharyn")
	if not (world and player and seen.HUD) then continue end
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not (root and h and h.Health > 0) then continue end
	local phase = player:GetAttribute("TrailProbePhase")
	if not phase then go(player, "Altar", near(world["Altar of Origins"]))
	elseif phase == "Altar" and player:GetAttribute("Awakened") then go(player, "Gate", near(world["Ancestral Gate"]))
	elseif phase == "Gate" and root.Position.X < -200 then go(player, "Mentor", near(world["Sylvaris trail mentor"]))
	elseif phase == "Mentor" and seen.Role then go(player, "Trail", near(world["Grimhorn trail marker"]))
	elseif phase == "Trail" and root.Position.Z > 500 then
		go(player, "Hunt", Vector3.new(58, 3.9, 679), Vector3.new(38, 3.9, 655))
	elseif phase == "Hunt" then
		local pile = world:FindFirstChild("Windstep tracks and remains")
		if pile then
			player:SetAttribute("TrailProbeRemains", pile:GetAttribute("HarvestId"))
			go(player, "Harvest", near(pile))
		end
	elseif phase == "Harvest" and seen.Share then go(player, "Gather1", Vector3.new(-40, 3.2, 576))
	elseif phase == "Gather1" and seen.Gather1 then go(player, "Gather2", Vector3.new(-39, 3.2, 601))
	elseif phase == "Gather2" and seen.Gather2 then go(player, "Forge", near(world:FindFirstChild("Clan forge", true)))
	elseif phase == "Forge" and seen.Saddle then
		rideStart = near(world:FindFirstChild("Grimhorn trail stable", true))
		normalHip, normalJump = h.HipHeight, h.JumpPower
		go(player, "Ride", rideStart)
	elseif phase == "Ride" and seen.Rode then
		assert(root.Position.Z > rideStart.Z + 12, "client did not move the mounted character")
		assert(not c:FindFirstChild("Grimhorn trail ram") and h.JumpPower == normalJump and h.HipHeight == normalHip,
			"dismount did not restore the normal avatar")
		studio:EndTest("hunt, harvest, saddle and live ride passed")
		return
	end
end
local p = players:FindFirstChild("Player1")
studio:EndTest("stopped at " .. tostring(p and p:GetAttribute("TrailProbePhase")))
]==]
server.Parent = game:GetService("ServerScriptService")

local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "hunt ride")
end)
print("RIFT_LIVE_HUNT_RIDE", ok, result)
assert(ok and result == "hunt, harvest, saddle and live ride passed", "Live hunt and ride probe failed")
