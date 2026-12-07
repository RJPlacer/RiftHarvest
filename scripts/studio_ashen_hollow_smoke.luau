local server = game:GetService("ServerScriptService"):WaitForChild("RiftServer")
local Profile = require(game:GetService("ReplicatedStorage").Shared.Profile)
local World = require(server.World)
assert(not require(server.Settings).EnableCloudSaves)
local world = World.build()
local data = { cloud = false, sessions = {} }
local received
local service = require(server.GameService).new(world, data, {
	Snapshot = {
		FireClient = function(_, _, snapshot)
			received = snapshot
		end,
	},
	Effect = { FireAllClients = function() end },
})
local char = Instance.new("Model", workspace)
local root = Instance.new("Part", char)
root.Name, root.Anchored, char.PrimaryPart = "HumanoidRootPart", true, root
local humanoid = Instance.new("Humanoid", char)
local player = { Parent = true, Character = char, attrs = {} }
function player:SetAttribute(k, v)
	self.attrs[k] = v
end
function player:GetAttribute(k)
	return self.attrs[k]
end
local profile = Profile.new()
data.sessions[player] = { data = profile }
local ray = RaycastParams.new()
ray.FilterDescendantsInstances = { char }
ray.RespectCanCollide = true
local function clear(a, b, label)
	local hit = workspace:Blockcast(CFrame.new(a), Vector3.new(2.6, 4.3, 2.2), b - a, ray)
	assert(not hit, label .. " blocked by " .. (hit and hit.Instance.Name or ""))
end
local function near(target, offset)
	char:PivotTo(CFrame.new(target.Position + offset))
	assert(service:near(player, target), "unreachable interaction: " .. target.Name)
end
local function request(action, arg)
	service.times[player] = {}
	service:handle(player, action, arg)
end
local function parts(folder, label)
	local result = {}
	for _, item in folder:GetDescendants() do
		if item:IsA("BasePart") and item.Name == label then
			table.insert(result, item)
		end
	end
	return result
end

local castle = assert(world.root:FindFirstChild("Castle of Origins"))
local church = assert(castle:FindFirstChild("Church of Origins"))
local guardian = assert(church:FindFirstChild("The Broken Seraph"))
assert(#parts(guardian, "Stone wing feather") >= 14 and #parts(castle, "Jagged tower crack") >= 8)
assert(#parts(guardian, "Carved robe panel") >= 70 and #parts(guardian, "Joined prayer hands") == 2)
assert(#parts(church, "Nave column") == 8 and #parts(church, "Stained glass pane") >= 80)
assert(#parts(church, "Sloping slate roof") == 4 and #parts(castle, "Round curtain-wall tower") == 2)
local roof = workspace:Raycast(Vector3.new(4, 34, 0), Vector3.new(0, -32, 0), ray)
assert(
	roof and roof.Instance:IsDescendantOf(church) and roof.Position.Y > 21,
	"Altar must be inside the church roof"
)
assert(#parts(castle, "Old imperial flagstone") >= 36)
local origin = world.awakeningSpawn
assert(origin.Z == 58 and world.altar.Parent == world.root and world.originGate.Parent == world.root)
service:character(player, char)
assert((root.Position - origin).Magnitude < 0.1, "spawn does not face the new approach")
assert(root.CFrame.LookVector.Z < -0.9)
clear(Vector3.new(0, 3.2, 58), Vector3.new(0, 3.2, 7), "castle approach")
clear(Vector3.new(0, 3.2, 11), Vector3.new(18, 3.2, 13), "ancestral gate approach")
near(world.altar, Vector3.new(0, 2, 6))
request("ChooseRace", "Elf")
request("Style", "Moss")
assert(profile.Race == "Elf" and profile.Appearance == "Moss" and not profile.Arrived)
near(world.originGate, Vector3.new(0, 2, 5))
request("Homeland")
assert(profile.Arrived and root.Position.X == world.homes.Elf.X)
print("RIFT_ASHEN_AWAKENING_PASS")

local grimhorn = world.homes.Barbarian
local heading = world.homeFacing.Barbarian
assert(heading.Z > 0.8 and heading.X > 0.35, "Grimhorn arrival has to face toward the clan")
service:arriveHome(player, "Barbarian")
assert((root.Position - grimhorn).Magnitude < 0.1 and root.CFrame.LookVector:Dot(heading) > 0.99)
for z = 321, 537, 4 do
	local ground = workspace:Raycast(Vector3.new(0, 9, z), Vector3.new(0, -15, 0), ray)
	assert(ground and math.abs(ground.Position.Y) < 1.4, "missing or steep ground at Grimhorn trail Z " .. z)
end
clear(Vector3.new(0, 3.2, 321), Vector3.new(0, 3.2, 534), "continuous Grimhorn road")
assert(workspace.Terrain.Decoration and workspace.Terrain.GrassLength > 0.45)
local verge = workspace:Raycast(Vector3.new(48, 9, 426), Vector3.new(0, -15, 0), ray)
assert(verge and verge.Instance == workspace.Terrain and verge.Material == Enum.Material.Grass)
print("RIFT_GRIMHORN_LAND_AND_HEADING_PASS")

clear(Vector3.new(66, 3.2, -35), Vector3.new(91, 3.2, -35), "crossing the bridge")
local bed = workspace:Raycast(Vector3.new(78, 4, -52), Vector3.new(0, -13, 0), ray)
local deck = workspace:Raycast(Vector3.new(78, 4, -35), Vector3.new(0, -13, 0), ray)
assert(bed and bed.Instance.Name == "Sluice bed" and bed.Position.Y < -5.8)
assert(deck and deck.Instance.Name == "Stone bridge deck" and deck.Position.Y > 0)
assert(#parts(world.root["Old Sluice and Stone Bridge"], "Sluice escape step") == 16)
local market = world.root["Lantern Market"]
for _, name in { "Mara's two-story house", "Abandoned two-story watch house" } do
	local house = assert(market:FindFirstChild(name))
	local stairs = parts(house, "Loft staircase")
	table.sort(stairs, function(a, b)
		return a.Position.Y < b.Position.Y
	end)
	assert(#stairs == 15 and #parts(house, "Upper floor") == 1)
	local clearance = OverlapParams.new()
	clearance.RespectCanCollide = true
	clearance.FilterDescendantsInstances = { char }
	for index, step in stairs do
		if index > 1 then
			assert(step.Position.Y - stairs[index - 1].Position.Y < 0.45, "loft stair riser too high")
		end
		local air = workspace:GetPartBoundsInBox(
			step.CFrame * CFrame.new(0, 2.55, 0),
			Vector3.new(1.9, 4.2, 0.38),
			clearance
		)
		assert(#air == 0, name .. " step " .. index .. " blocked by " .. (air[1] and air[1].Name or ""))
	end
end
clear(Vector3.new(-44, 3.2, 23), Vector3.new(-58, 3.2, 23), "chapel road")
clear(Vector3.new(-58, 3.2, 23), Vector3.new(-58, 3.2, -14), "chapel entrance")
local chapel = world.root["Chapel of the Last Light and Graveyard"]
assert(#parts(chapel, "Weathered headstone") == 12)
clear(Vector3.new(-117, 3.2, -87), Vector3.new(-117, 3.2, -139), "Blackridge cavern")
assert(world.root["Blackridge Cavern"]:FindFirstChild("Blackridge survey tablet"))
print("RIFT_ASHEN_LANDMARKS_PASS")

near(world.merchant, Vector3.new(0, 1, 4))
profile.Currency = 1
assert(Profile.add(profile, "RiftHide", 1))
request("Trade", "SellHide")
assert(profile.Currency == 2 and not profile.Inventory.RiftHide and received.Panel == "Merchant")
local rations = profile.Inventory.Ration
request("Trade", "BuyRation")
assert(profile.Currency == 0 and profile.Inventory.Ration == rations + 1 and received.Currency == 0)
print("RIFT_ASHEN_MERCHANT_PASS")
local count, churchCount = 0, 0
for _, folder in
	{ castle, market, chapel, world.root["Blackridge Cavern"], world.root["Old Sluice and Stone Bridge"] }
do
	for _, node in folder:GetDescendants() do
		if node:IsA("BasePart") then
			if node:IsDescendantOf(church) then
				churchCount += 1
			else
				count += 1
			end
		end
	end
end
assert(count <= 560, "Ashen Hollow landmark budget exceeded: " .. count)
assert(churchCount <= 720, "Church and statue budget exceeded: " .. churchCount)
print("RIFT_ASHEN_ART_BUDGET", count, churchCount)
char:Destroy()
world.root:Destroy()
print("RIFT_ASHEN_ENGINE_COMPLETE")
