-- Stages movement only. Race, role, gate and visitor actions use the game's remotes.
local studio = game:GetService("StudioTestService")
local client = Instance.new("LocalScript")
client.Name = "DarkHomelandProbeClient"
client.Source = [==[
local p = game:GetService("Players").LocalPlayer
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local probe = net:WaitForChild("DarkHomelandProbe", 25)
local gui = p:WaitForChild("PlayerGui"):WaitForChild("AwakeningUI", 25)
assert(gui)
local vampire = p.Name == "Player1"
local race = if vampire then "Vampire" else "Ghoul"
local home = if vampire then "Nocthar" else "Marsh"
local foreign = if vampire then "Marsh" else "Nocthar"
local s
net.Snapshot.OnClientEvent:Connect(function(value) s = value end)
while true do
	task.wait(0.45)
	if not s then continue end
	probe:FireServer("Ready")
	local phase = p:GetAttribute("DarkHomelandPhase")
	if phase == "Altar" and s.Race == "" then net.Request:FireServer("ChooseRace", race)
	elseif phase == "Gate" and s.Race == race and not s.Arrived then net.Request:FireServer("Homeland")
	elseif phase == "Mentor" and s.Role == "" then net.Request:FireServer("Role", "Mage")
	elseif phase == "Mentor" and s.Role == "Mage" and s.Region == home then
		local c = p.Character
		local features = c and c:FindFirstChild("RacialFeatures")
		local tint = game:GetService("Lighting"):FindFirstChild("Local homeland colors")
		if features and features:FindFirstChild("RiftStaffGrip") and features:GetAttribute("WeaponName") == (if vampire then "Nightspire Staff" else "Drowned Lantern")
			and tint and tint.Enabled then probe:FireServer("Home") end
	elseif phase == "Return" then net.Request:FireServer("Region", home .. "Return")
	elseif phase == "Visit" and s.Region ~= foreign then net.Request:FireServer("Region", foreign)
	elseif phase == "Visit" and s.Race == race and s.Region == foreign then probe:FireServer("Visited") end
end
]==]
client.Parent = game:GetService("StarterPlayer").StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "DarkHomelandProbeServer"
server.Source = [==[
local studio = game:GetService("StudioTestService")
if studio:GetTestArgs() ~= "dark homelands" then return end
local net = game:GetService("ReplicatedStorage"):WaitForChild("RiftNet", 25)
local test = Instance.new("RemoteEvent")
test.Name, test.Parent = "DarkHomelandProbe", net
local flags = {}
test.OnServerEvent:Connect(function(p, key)
	flags[p] = flags[p] or {}
	flags[p][key] = true
end)
local players = game:GetService("Players")
local function near(p, obj, side)
	if not obj then return end
	p.Character:PivotTo(CFrame.new(obj.Position + Vector3.new(side or 0, 2, 6)))
end
local deadline = os.clock() + 80
while os.clock() < deadline do
	task.wait(0.19)
	local world = workspace:FindFirstChild("Vaeltharyn")
	if not world then continue end
	local completed = 0
	for _, p in players:GetPlayers() do
		local status = flags[p]
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not (status and status.Ready and root) then continue end
		local vampire = p.Name == "Player1"
		local inHome = if vampire then root.Position.X < -500 else root.Position.X > 500
		local phase = p:GetAttribute("DarkHomelandPhase")
		if not phase then
			near(p, world:FindFirstChild("Altar of Origins"), if vampire then -2 else 2)
			p:SetAttribute("DarkHomelandPhase", "Altar")
		elseif phase == "Altar" and p:GetAttribute("Awakened") then
			near(p, world:FindFirstChild("Ancestral Gate"), if vampire then -2 else 2)
			p:SetAttribute("DarkHomelandPhase", "Gate")
		elseif phase == "Gate" and inHome then
			near(p, world:FindFirstChild(if vampire then "Nocthar nightwarden" else "Hollow reedwarden", true))
			p:SetAttribute("DarkHomelandPhase", "Mentor")
		elseif phase == "Mentor" and status.Home then
			near(p, world:FindFirstChild(if vampire then "Nocthar waystone" else "Hollow Marshes waystone", true))
			p:SetAttribute("DarkHomelandPhase", "Return")
		elseif phase == "Return" and math.abs(root.Position.X) < 100 then
			near(p, world:FindFirstChild(if vampire then "Hollow Marshes trail marker" else "Nocthar trail marker"))
			p:SetAttribute("DarkHomelandPhase", "Visit")
		elseif phase == "Visit" and status.Visited then
			completed += 1
		end
	end
	if completed == 2 then studio:EndTest("both ancestries, loadouts and reciprocal homeland visits passed"); return end
end
local state = {}
for _, p in players:GetPlayers() do table.insert(state, p.Name .. "=" .. tostring(p:GetAttribute("DarkHomelandPhase"))) end
studio:EndTest(table.concat(state, ", "))
]==]
server.Parent = game:GetService("ServerScriptService")
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "dark homelands")
end)
print("RIFT_LIVE_HOMELANDS", ok, result)
assert(
	ok and result == "both ancestries, loadouts and reciprocal homeland visits passed",
	"Live homeland probe failed"
)
