local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "GrimhornArrivalClientProbe"
client.Source = [==[
local player = game:GetService("Players").LocalPlayer
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 35)
local probe = net:WaitForChild("GrimhornArrivalProbe", 35)
local latest, arrival, arrivedAt
net.Snapshot.OnClientEvent:Connect(function(s) latest = s end)
net.ArrivalView.OnClientEvent:Connect(function(_, heading)
	arrival, arrivedAt = heading, os.clock()
end)
local nextRequest = 0
probe:FireServer("Ready")
while true do
	task.wait(0.1)
	local phase = player:GetAttribute("GrimhornArrivalPhase")
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not latest then continue end
	if phase == "Altar" and latest.Race == "" and os.clock() > nextRequest then
		nextRequest = os.clock() + 0.7
		net.Request:FireServer("ChooseRace", "Barbarian")
	elseif phase == "Gate" and not latest.Arrived and os.clock() > nextRequest then
		nextRequest = os.clock() + 0.7
		local camera = workspace.CurrentCamera
		local pivot = root.Position + Vector3.new(0, 1.5, 0)
		camera.CFrame = CFrame.lookAt(pivot + Vector3.new(0, 2, 12), pivot)
		camera.Focus = CFrame.new(pivot)
		net.Request:FireServer("Homeland")
	end
	if latest.Arrived and root.Position.Z > 504 and arrival and os.clock() - arrivedAt > 0.55 then
		local look = workspace.CurrentCamera.CFrame.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z).Unit
		local dot = flatLook:Dot(arrival)
		if dot > 0.82 and root.CFrame.LookVector:Dot(arrival) > 0.92 then
			probe:FireServer("Passed", dot)
			return
		end
		probe:FireServer("WrongFacing", dot)
	end
end
]==]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts
local scriptMain = game:GetService("ServerScriptService").RiftServer.Main
scriptMain.Source ..= [==[
local studio = game:GetService("StudioTestService")
if studio:GetTestArgs() ~= "grimhorn arrival" then return end
local probe = Instance.new("RemoteEvent")
probe.Name, probe.Parent = "GrimhornArrivalProbe", net
local progress = {}
probe.OnServerEvent:Connect(function(p, marker, dot)
	progress[p] = marker
	if marker == "Passed" then
		assert(gameService.data.sessions[p].data.Race == "Barbarian")
		studio:EndTest("Grimhorn avatar and camera face the clan on arrival")
	elseif marker == "WrongFacing" and type(dot) == "number" then
		p:SetAttribute("GrimhornCameraDot", dot)
	end
end)
task.spawn(function()
	local deadline = os.clock() + 110
	while os.clock() < deadline do
		task.wait(0.16)
		for _, p in Players:GetPlayers() do
			local session = gameService.data.sessions[p]
			local root = gameService:body(p)
			if not session or not root or p:GetAttribute("Awakened") == nil then continue end
			local phase = p:GetAttribute("GrimhornArrivalPhase")
			if progress[p] == "Ready" and not phase then
				p:SetAttribute("GrimhornArrivalPhase", "Altar")
				gameService:teleport(p, gameService.world.altar.Position + Vector3.new(0, 2, 6))
			elseif phase == "Altar" and session.data.Race == "Barbarian" then
				p:SetAttribute("GrimhornArrivalPhase", "Gate")
				gameService:teleport(p, gameService.world.originGate.Position + Vector3.new(0, 2, 5))
			end
		end
	end
	local p = Players:GetPlayers()[1]
	studio:EndTest("Failed: " .. (p and tostring(p:GetAttribute("GrimhornArrivalPhase")) .. " camera dot " .. tostring(p:GetAttribute("GrimhornCameraDot")) or "no client joined"))
end)
]==]
local result = studio:ExecuteMultiplayerTestAsync(1, "grimhorn arrival")
print("RIFT_GRIMHORN_LIVE_ARRIVAL", result)
assert(result == "Grimhorn avatar and camera face the clan on arrival", result)
