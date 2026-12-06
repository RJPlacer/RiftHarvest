-- The test scripts are injected only into the temporary Studio test session.
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "CombatTravelSmokeClient"
client.Source = [==[
local player = game:GetService("Players").LocalPlayer
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = net:WaitForChild("CombatTravelProbe", 25)
assert(player:WaitForChild("PlayerGui"):WaitForChild("AwakeningUI", 25))
local archer = player.Name == "Player1"
local race, role, effect = if archer then "Elf" else "Dwarf", if archer then "Archer" else "Warrior", if archer then "Arrow" else "Strike"
local snapshot
net.Snapshot.OnClientEvent:Connect(function(s) snapshot = s end)
local moved, released, observedAngle, jointClass = false, false, 0, "missing"
local drawn, sawArrow = false, false
net.Effect.OnClientEvent:Connect(function(kind, _, actor, detail)
	if not actor or actor ~= player.Character then return end
	if kind == "Prepare" and detail == effect then
		local joint = if archer then actor:FindFirstChild("LeftShoulder", true) or actor:FindFirstChild("Left Shoulder", true)
			else actor:FindFirstChild("RightShoulder", true) or actor:FindFirstChild("Right Shoulder", true)
		jointClass = if joint then joint.ClassName else "missing"
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			local original = joint.Transform
			task.delay(0.155, function()
				local _, angle = (original:Inverse() * joint.Transform):ToAxisAngle()
				observedAngle = math.max(observedAngle, math.abs(angle))
				moved = moved or math.abs(angle) > 0.30
				local grip = actor:FindFirstChild("RiftGrip", true)
				local arrow = actor:FindFirstChild("Nocked arrow", true)
				if grip and grip.Part0 then
					local name = grip.Part0.Name
					drawn = drawn or name:find("Hand") ~= nil or name:find("Arm") ~= nil
				end
				sawArrow = sawArrow or (arrow ~= nil and arrow.Transparency == 0)
			end)
		end
	elseif kind == effect then
		released = true
	end
end)

local deadline = os.clock() + 65
while os.clock() < deadline do
	task.wait(0.45)
	local s, c = snapshot, player.Character
	if not s or not c then continue end
	probe:FireServer("HUD")
	local stage = player:GetAttribute("CombatTravelStage")
	if stage == "Altar" and s.Race == "" then
		net.Request:FireServer("ChooseRace", race)
	elseif stage == "Gate" and s.Race == race and not s.Arrived then
		if not c:FindFirstChild("RiftGrip", true) then
			probe:FireServer("OpeningLoadout")
			net.Request:FireServer("Homeland")
		end
	elseif stage == "Mentor" and s.Role == "" then
		probe:FireServer("Status", "role required")
		net.Request:FireServer("Role", role)
	elseif stage == "Mentor" and s.Role == role then
		local bow = c:FindFirstChild("RiftBowGrip", true)
		local blade = c:FindFirstChild("Forged blade", true)
		local grip = c:FindFirstChild("RiftGrip", true)
		local stowed = grip and grip.Part0 and grip.Part0.Name:find("Torso") ~= nil
		local correct = if archer then bow and not blade and c:FindFirstChild("Quiver", true) else blade and grip
		probe:FireServer("Status", string.format("role %s, weapon %s, %s pose %.2f, release %s, drawn %s, arrow %s, stowed %s", s.Role, tostring(not not correct), jointClass, observedAngle, tostring(released), tostring(drawn), tostring(sawArrow), tostring(stowed)))
		if correct and stowed and (s.Stats.WeaponSynergy or 0) == 3 then
			if moved and released and drawn and (not archer or sawArrow) then probe:FireServer("Attack")
			else net.Request:FireServer("Attack") end
		end
	elseif stage == "GateAgain" and s.Arrived and s.Role == role then
		local root = c:FindFirstChild("HumanoidRootPart")
		if root and math.abs(root.Position.X) < 50 then net.Request:FireServer("Homeland") end
	end
end
]==]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts

local server = Instance.new("Script")
server.Name = "CombatTravelSmokeServer"
server.Source = [==[
local studio = game:GetService("StudioTestService")
if studio:GetTestArgs() ~= "combat and travel" then return end
local players = game:GetService("Players")
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = Instance.new("RemoteEvent")
probe.Name = "CombatTravelProbe"
probe.Parent = net
local seen, firstCharacter = {}, {}
local deathAt, reloadRequested = {}, {}
probe.OnServerEvent:Connect(function(p, step, detail)
	seen[p] = seen[p] or {}
	seen[p][step] = detail or true
end)
local function near(character, marker, side)
	character:PivotTo(CFrame.new(marker.Position + Vector3.new(side or 0, 2, 6)))
end
local deadline = os.clock() + 85
while os.clock() < deadline do
	task.wait(0.2)
	local world = workspace:FindFirstChild("Vaeltharyn")
	if not world then continue end
	local count = 0
	for _, p in players:GetPlayers() do
		local progress = seen[p]
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local humanoid = c and c:FindFirstChildOfClass("Humanoid")
		if deathAt[p] and c == firstCharacter[p] and humanoid and humanoid.Health <= 0
			and not reloadRequested[p] and os.clock() - deathAt[p] > 12 then
			reloadRequested[p] = true
			task.spawn(function() p:LoadCharacterAsync() end)
		end
		if not (progress and progress.HUD and root and humanoid and humanoid.Health > 0) then continue end
		local stage = p:GetAttribute("CombatTravelStage")
		local elf = p.Name == "Player1"
		local inHome = if elf then root.Position.X < -200 else root.Position.X > 200
		if not stage then
			-- Start the second avatar on a different approach to the altar.
			local altar = world:FindFirstChild("Altar of Origins")
			c:PivotTo(CFrame.new(altar.Position + Vector3.new(if elf then -2 else 2, 2, 6)))
			p:SetAttribute("CombatTravelStage", "Altar")
		elseif stage == "Altar" and p:GetAttribute("Awakened") then
			near(c, world:FindFirstChild("Ancestral Gate"), if elf then -2 else 2)
			p:SetAttribute("CombatTravelStage", "Gate")
		elseif stage == "Gate" and progress.OpeningLoadout and inHome then
			near(c, world:FindFirstChild(if elf then "Sylvaris trail mentor" else "Irondeep guild mentor"))
			p:SetAttribute("CombatTravelStage", "Mentor")
		elseif stage == "Mentor" and progress.Attack then
			firstCharacter[p] = c
			deathAt[p] = os.clock()
			p:SetAttribute("CombatTravelStage", "Dead")
			humanoid.Health = 0
		elseif stage == "Dead" and c ~= firstCharacter[p] then
			-- Roblox may place the fresh avatar on the village SpawnLocation before the homeland hop.
			-- Gate reuse must work from Ashen Hollow in either case.
			near(c, world:FindFirstChild("Ancestral Gate"), if elf then -2 else 2)
			p:SetAttribute("CombatTravelStage", "GateAgain")
		elseif stage == "GateAgain" and inHome then
			p:SetAttribute("CombatTravelStage", "Passed")
		elseif stage == "Passed" then
			count += 1
		end
	end
	if count == 2 then
		local forced = 0
		for _ in reloadRequested do forced += 1 end
		studio:EndTest("two loadouts, poses and respawn journeys passed; forced respawns " .. forced)
		return
	end
end
local state = {}
for _, p in players:GetPlayers() do
	local progress = seen[p] or {}
	local c = p.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	table.insert(state, string.format("%s=%s (%s; replacement %s, health %s, X %s)", p.Name,
		tostring(p:GetAttribute("CombatTravelStage")), tostring(progress.Status), tostring(c ~= firstCharacter[p]),
		tostring(h and h.Health), tostring(root and math.floor(root.Position.X))))
end
studio:EndTest(table.concat(state, ", "))
]==]
server.Parent = game:GetService("ServerScriptService")

local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "combat and travel")
end)
print("RIFT_LIVE_COMBAT_TRAVEL", ok, result)
assert(
	ok
		and type(result) == "string"
		and result:find("two loadouts, poses and respawn journeys passed", 1, true) == 1,
	"Combat and travel smoke failed"
)
