-- Stages movement and injuries. Both live players use the standard request and effect remotes.
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "ClericProbeClient"
client.Source = [==[
local player = game:GetService("Players").LocalPlayer
local controls = game:GetService("ContextActionService")
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = net:WaitForChild("ClericProbe", 25)
assert(player:WaitForChild("PlayerGui"):WaitForChild("AwakeningUI", 25))
local cleric = player.Name == "Player1"
local role = if cleric then "Cleric" else "Warrior"
local snapshot
net.Snapshot.OnClientEvent:Connect(function(s) snapshot = s end)
local radiance, radiancePose, graceVisual = false, false, false
net.Effect.OnClientEvent:Connect(function(kind, _, actor, detail)
	if kind == "Prepare" and detail == "Radiance" and actor == player.Character then
		local joint = actor:FindFirstChild("RightShoulder", true) or actor:FindFirstChild("Right Shoulder", true)
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			local base = joint.Transform
			task.delay(0.17, function()
				local _, angle = (base:Inverse() * joint.Transform):ToAxisAngle()
				radiancePose = radiancePose or math.abs(angle) > 0.25
			end)
		end
	elseif kind == "Radiance" and actor == player.Character then
		radiance = true
	elseif kind == "GraceCast" then
		task.wait(0.12)
		local effects = workspace:FindFirstChild("Local Rift Effects")
		graceVisual = effects and effects:FindFirstChild("Expanding sigil") ~= nil
	end
end)
local attacked = false
while true do
	task.wait(0.4)
	local s, c = snapshot, player.Character
	if not s or not c then continue end
	probe:FireServer("Ready")
	local phase = player:GetAttribute("ClericPhase")
	if phase == "Altar" and s.Race == "" then
		net.Request:FireServer("ChooseRace", "Elf")
	elseif phase == "Gate" and not s.Arrived then
		if not c:FindFirstChild("RiftGrip", true) then
			net.Request:FireServer("Homeland")
		end
	elseif phase == "Mentor" and s.Role == "" then
		net.Request:FireServer("Role", role)
	elseif phase == "Mentor" and s.Role == role then
		local bound = controls:GetBoundActionInfo("Grace")
		local features = c:FindFirstChild("RacialFeatures")
		local grip = features and features:FindFirstChild("RiftGrip", true)
		local isStowed = grip and grip.Part0 and grip.Part0.Name:find("Torso")
		local correctlyBound = (bound.inputTypes ~= nil) == cleric
		local correctGear = if cleric then features and features:FindFirstChild("Grace lantern") and s.Stats.WeaponName == "Dewlight Crozier"
			else features and features:FindFirstChild("Forged blade")
		if isStowed and correctlyBound and correctGear then probe:FireServer("Equipped") end
	elseif phase == "Radiance" and cleric then
		if not radiance or not radiancePose then
			if not attacked or os.clock() - attacked > 3.2 then
				attacked = os.clock()
				net.Request:FireServer("Attack")
			end
		else
			local grip = c:FindFirstChild("RiftGrip", true)
			if grip and grip.Part0 and grip.Part0.Name:find("Torso") then probe:FireServer("Radiance") end
		end
	elseif phase == "Heal" then
		local health = c:FindFirstChildOfClass("Humanoid")
		if graceVisual and health and health.Health >= 71 then probe:FireServer("Healed")
		elseif cleric and not graceVisual then net.Request:FireServer("Grace") end
	end
end
]==]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "ClericProbeServer"
server.Source = [==[
local studio = game:GetService("StudioTestService")
if studio:GetTestArgs() ~= "cleric support" then return end
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = Instance.new("RemoteEvent")
probe.Name, probe.Parent = "ClericProbe", net
local seen = {}
probe.OnServerEvent:Connect(function(p, flag)
	seen[p] = seen[p] or {}
	seen[p][flag] = true
end)
local function near(p, object, side)
	p.Character:PivotTo(CFrame.new(object.Position + Vector3.new(side, 2, 6)))
end
local players = game:GetService("Players")
local world = workspace:WaitForChild("Vaeltharyn", 25)
local altar = world:WaitForChild("Altar of Origins")
local gate = world:WaitForChild("Ancestral Gate")
local mentor = world:WaitForChild("Sylvaris trail mentor")
local startedHeal = false
local deadline = os.clock() + 65
while os.clock() < deadline do
	task.wait(0.22)
	local caster, ally = players:FindFirstChild("Player1"), players:FindFirstChild("Player2")
	if not (caster and ally) then continue end
	for _, p in { caster, ally } do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local flags = seen[p]
		if not (root and flags and flags.Ready) then continue end
		local side = if p == caster then -2 else 2
		local phase = p:GetAttribute("ClericPhase")
		if not phase then
			near(p, altar, side)
			p:SetAttribute("ClericPhase", "Altar")
		elseif phase == "Altar" and p:GetAttribute("Awakened") then
			near(p, gate, side)
			p:SetAttribute("ClericPhase", "Gate")
		elseif phase == "Gate" and root.Position.X < -200 then
			near(p, mentor, side)
			p:SetAttribute("ClericPhase", "Mentor")
		end
	end
	local first, second = seen[caster], seen[ally]
	if not (first and second and first.Equipped and second.Equipped) then continue end
	if caster:GetAttribute("ClericPhase") == "Mentor" then
		-- The woodland road by the waystone is clear and away from rift guards.
		local rendezvous = world["Sylvaris Forest waystone"].Position + Vector3.new(0, 2, -10)
		caster.Character:PivotTo(CFrame.new(rendezvous + Vector3.new(-3, 0, 0)))
		ally.Character:PivotTo(CFrame.new(rendezvous + Vector3.new(3, 0, 0)))
		caster:SetAttribute("ClericPhase", "Radiance")
	elseif first.Radiance and not startedHeal then
		startedHeal = true
		for _, p in { caster, ally } do
			p.Character.Humanoid.Health = 40
			p:SetAttribute("ClericPhase", "Heal")
		end
	elseif first.Healed and second.Healed then
		assert(caster.Character.Humanoid.Health >= 71 and ally.Character.Humanoid.Health >= 71)
		studio:EndTest("Cleric loadout, radiance pose, restow and ally healing passed")
		return
	end
end
local phases = {}
for _, p in players:GetPlayers() do
	table.insert(phases, p.Name .. "=" .. tostring(p:GetAttribute("ClericPhase")))
end
studio:EndTest(table.concat(phases, ", "))
]==]
server.Parent = game:GetService("ServerScriptService")
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "cleric support")
end)
print("RIFT_CLERIC_LIVE", ok, result)
assert(ok and result == "Cleric loadout, radiance pose, restow and ally healing passed", result)
