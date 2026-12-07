-- The obstacle, floor and test monster exist only in this temporary Studio session.
local studio = game:GetService("StudioTestService")
local main = game:GetService("ServerScriptService").RiftServer.Main
main.Source ..= [==[
if game:GetService("StudioTestService"):GetTestArgs() == "assassin step" then
	local spawn = Instance.new("BindableFunction")
	spawn.Name = "AssassinProbeSpawn"
	spawn.OnInvoke = function(position)
		local m = gameService.monsters:spawn(position, false, "Dusk practice shade")
		m.ready = math.huge
		return m.model
	end
	spawn.Parent = script.Parent
end
]==]
local client = Instance.new("LocalScript")
client.Name = "AssassinProbeClient"
client.Source = [==[
local player = game:GetService("Players").LocalPlayer
local controls = game:GetService("ContextActionService")
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = net:WaitForChild("AssassinProbe", 25)
local gui = player:WaitForChild("PlayerGui"):WaitForChild("AwakeningUI", 25)
local snapshot, sawTrail, sawPose, sawVeilHit, sawRelease
net.Snapshot.OnClientEvent:Connect(function(s)
	snapshot = s
	if player:GetAttribute("AssassinPhase") == "Blocked" and s.Message == "There is no room to dodge that way."
		and s.Stamina == s.MaxStamina and s.VeilStrikeSeconds == 0 then
		probe:FireServer("Blocked")
	end
end)
net.Effect.OnClientEvent:Connect(function(kind, _, actor, detail)
	if kind == "VeilStep" and actor == player.Character then
		task.wait(0.14)
		local effects = workspace:FindFirstChild("Local Rift Effects")
		sawTrail = effects and effects:FindFirstChild("Veil afterimage") ~= nil
	elseif kind == "Prepare" and detail == "Dagger" and actor == player.Character then
		local joint = actor:FindFirstChild("RightShoulder", true) or actor:FindFirstChild("Right Shoulder", true)
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			local before = joint.Transform
			task.delay(0.11, function()
				local _, angle = (before:Inverse() * joint.Transform):ToAxisAngle()
				sawPose = sawPose or math.abs(angle) > 0.20
			end)
		end
	elseif kind == "VeilStrike" then
		sawVeilHit = true
	elseif kind == "Dagger" and actor == player.Character then
		sawRelease = true
	end
end)
local strikeAt
while true do
	task.wait(0.36)
	local s, c = snapshot, player.Character
	if not s or not c then continue end
	probe:FireServer("Ready")
	local phase = player:GetAttribute("AssassinPhase")
	if phase == "Altar" and s.Race == "" then
		net.Request:FireServer("ChooseRace", "Elf")
	elseif phase == "Gate" and not s.Arrived then
		if not c:FindFirstChild("RiftGrip", true) then net.Request:FireServer("Homeland") end
	elseif phase == "Mentor" and s.Role == "" then
		net.Request:FireServer("Role", "Assassin")
	elseif phase == "Mentor" and s.Role == "Assassin" then
		local grip = c:FindFirstChild("RiftGrip", true)
		local bound = controls:GetBoundActionInfo("VeilStep")
		if grip and grip.Part0 and grip.Part0.Name:find("Torso") and c:FindFirstChild("Dagger blade", true)
			and s.Stats.WeaponName == "Thornleaf Dirk" and bound.inputTypes then
			probe:FireServer("Equipped")
		end
	elseif phase == "Blocked" then
		net.Request:FireServer("VeilStep")
	elseif phase == "Open" then
		if sawTrail and s.VeilStrikeSeconds > 0 and s.Stamina >= s.MaxStamina - 30 and s.Stamina < s.MaxStamina - 24 then
			local label = gui:FindFirstChild("StaminaStatus", true)
			if label and label.Text:find("Veil ", 1, true) then probe:FireServer("Stepped") end
		elseif not sawTrail then
			net.Request:FireServer("VeilStep")
		end
	elseif phase == "Hit" then
		if not strikeAt or (not sawVeilHit and os.clock() - strikeAt > 0.8) then
			strikeAt = os.clock()
			net.Request:FireServer("Attack")
		elseif sawVeilHit and sawPose and sawRelease and s.VeilStrikeSeconds == 0 then
			local grip = c:FindFirstChild("RiftGrip", true)
			if grip and grip.Part0 and grip.Part0.Name:find("Torso") then probe:FireServer("Finished") end
		end
	end
end
]==]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "AssassinProbeServer"
server.Source = [==[
local studio = game:GetService("StudioTestService")
if studio:GetTestArgs() ~= "assassin step" then return end
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local spawn = game:GetService("ServerScriptService").RiftServer:WaitForChild("AssassinProbeSpawn", 25)
local probe = Instance.new("RemoteEvent")
probe.Name, probe.Parent = "AssassinProbe", net
local seen = {}
probe.OnServerEvent:Connect(function(_, flag) seen[flag] = true end)
local function block(name, size, position)
	local part = Instance.new("Part")
	part.Name, part.Size, part.Position, part.Anchored = name, size, position, true
	part.Parent = workspace
	return part
end
local start = Vector3.new(0, 84, 0)
block("Assassin probe floor", Vector3.new(75, 1, 42), Vector3.new(0, 80, 0))
local wall = block("Assassin probe wall", Vector3.new(1, 7, 7), start + Vector3.new(2.9, 0, 0))
local function near(p, object)
	p.Character:PivotTo(CFrame.new(object.Position + Vector3.new(0, 2, 6)))
end
local players = game:GetService("Players")
local world = workspace:WaitForChild("Vaeltharyn", 25)
local enemy
local deadline = os.clock() + 60
while os.clock() < deadline do
	task.wait(0.17)
	local p = players:FindFirstChild("Player1")
	local root = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not (root and seen.Ready) then continue end
	local phase = p:GetAttribute("AssassinPhase")
	if not phase then
		near(p, world["Altar of Origins"])
		p:SetAttribute("AssassinPhase", "Altar")
	elseif phase == "Altar" and p:GetAttribute("Awakened") then
		near(p, world["Ancestral Gate"])
		p:SetAttribute("AssassinPhase", "Gate")
	elseif phase == "Gate" and root.Position.X < -200 then
		near(p, world["Sylvaris trail mentor"])
		p:SetAttribute("AssassinPhase", "Mentor")
	elseif phase == "Mentor" and seen.Equipped then
		p.Character:PivotTo(CFrame.lookAt(start, start + Vector3.new(1, 0, 0)))
		p:SetAttribute("AssassinPhase", "Blocked")
	elseif phase == "Blocked" and seen.Blocked then
		assert(math.abs(root.Position.X) < 1)
		wall:Destroy()
		p:SetAttribute("AssassinPhase", "Open")
	elseif phase == "Open" and seen.Stepped and root.Position.X >= 9 then
		enemy = spawn:Invoke(root.Position + Vector3.new(5.5, 0, 0))
		p:SetAttribute("AssassinPhase", "Hit")
	elseif phase == "Hit" and seen.Finished then
		local lost = enemy:GetAttribute("MaxHealth") - enemy:GetAttribute("Health")
		assert(lost >= 20, "empowered hit did not land")
		studio:EndTest("Assassin loadout, wall collision, timed strike and restow passed")
		return
	end
end
local p = players:FindFirstChild("Player1")
studio:EndTest("last phase " .. tostring(p and p:GetAttribute("AssassinPhase")))
]==]
server.Parent = game:GetService("ServerScriptService")
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(1, "assassin step")
end)
print("RIFT_ASSASSIN_LIVE", ok, result)
assert(ok and result == "Assassin loadout, wall collision, timed strike and restow passed", result)
