task.wait(3)
local server = game:GetService("ServerScriptService"):WaitForChild("RiftServer", 20)
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 20)
local Profile = require(shared.Profile)
local Region = require(server.RegionService)
local world = require(server.World).build()
local data = { sessions = {}, cloud = false }
local snapshots = {}
local net = {
	Snapshot = {
		FireClient = function(_, p, s)
			snapshots[p] = s
		end,
	},
	Effect = { FireAllClients = function() end },
}
local service = require(server.GameService).new(world, data, net)
local function run(race, id, stone, herb, guardName)
	local c = Instance.new("Model")
	c.Parent = workspace
	local root = Instance.new("Part")
	root.Name, root.Anchored, root.Parent = "HumanoidRootPart", true, c
	c.PrimaryPart = root
	local human = Instance.new("Humanoid")
	human.Parent = c
	local p = { Character = c, Parent = true, attrs = {} }
	function p:SetAttribute(key, value)
		self.attrs[key] = value
	end
	function p:GetAttribute(key)
		return self.attrs[key]
	end
	local profile = Profile.new()
	data.sessions[p] = { data = profile }
	local function near(part)
		c:PivotTo(CFrame.new(part.Position + Vector3.new(0, 2, 6)))
		assert(service:near(p, part), "blocked approach to " .. part.Name)
	end
	local function action(name, arg)
		service.times[p] = {}
		service:handle(p, name, arg)
	end
	local realm = world.darkHomelands[id]
	near(world.altar)
	action("ChooseRace", race)
	assert(profile.Race == race)
	near(world.originGate)
	action("Homeland")
	assert(profile.Arrived and snapshots[p].Region == id)
	near(world.mentors[race])
	action("Role", "Warrior")
	assert(profile.Role == "Warrior")
	near(realm.record)
	action("Region", id .. "Lore")
	assert((if id == "Nocthar" then profile.Wildlands.NoctharQuest else profile.Wildlands.MarshQuest) == 1)
	local guard
	for _, m in service.monsters.monsters do
		if m.model.Name == guardName then
			guard = m
			break
		end
	end
	assert(guard)
	near(guard.part)
	human.Health = 35
	if race == "Ghoul" then
		Profile.add(profile, "Essence", 1)
		action("Ability")
		assert(human.Health == 65 and not profile.Inventory.Essence)
	else
		action("Ability")
	end
	for _ = 1, 5 do
		action("Attack")
		task.wait(0.35)
		if guard.dead then
			break
		end
	end
	assert(guard.dead, "guard survived")
	if race == "Vampire" then
		assert(human.Health > 35 and human.Health <= 59)
	end
	for key, node in world.nodes do
		if node.item == stone or node.item == herb then
			near(node.part)
			action("Gather", key)
		end
	end
	assert(profile.Inventory[stone] == 3 and profile.Inventory[herb] == 1)
	near(realm.record)
	action("Region", id .. "Lore")
	action("Region", id .. "Lore")
	assert(
		profile.Currency == 8 and profile.Inventory[stone] == 2,
		"keeper paid twice or consumed an extra stone"
	)
	Profile.add(profile, if id == "Nocthar" then "Void_Common" else "Crimson_Common", 1)
	Profile.add(profile, if id == "Nocthar" then "Bogreed" else "Nightleaf", 1)
	near(realm.still)
	action("Region", "FuseAbyss")
	action("Region", "BrewVeil")
	assert(profile.Wildlands.AbyssKnown and profile.Wildlands.HerbalXP == 20)
	if race == "Ghoul" then
		c:PivotTo(CFrame.new(realm.pools[1].Position + Vector3.new(0, 2.55, 0)))
		local before = human.Health
		Region.step(service, os.clock())
		assert(human.Health == before - 1, "ambient hazard or Ghoul resistance failed")
		action("Use", "VeilTonic")
		Region.step(service, os.clock())
		assert(human.Health == before - 1, "Veil Tonic did not ward the pool")
	end
	local restored = assert(Profile.decode(profile))
	assert(restored.Wildlands.AbyssKnown and restored.Role == "Warrior")
	near(world.returnPads[race])
	action("Region", id .. "Return")
	assert(root.Position.Z == 23)
	local other = world.darkHomelands[if id == "Nocthar" then "Marsh" else "Nocthar"]
	near(other.route)
	action("Region", if id == "Nocthar" then "Marsh" else "Nocthar")
	assert(root.Position.X == world.homes[other.race].X and profile.Race == race)
	service:remove(p)
	c:Destroy()
	data.sessions[p] = nil
	print("RIFT_HOMELAND_PASS", race, id)
end
local ok, detail = xpcall(function()
	run("Vampire", "Nocthar", "Crimson_Common", "Nightleaf", "Crimson Vault Wraith")
	run("Ghoul", "Marsh", "Void_Common", "Bogreed", "Hollow Marsh Wretch")
end, debug.traceback)
if not ok then
	print("RIFT_HOMELANDS_FAILED", detail)
	error(detail)
end
print("RIFT_HOMELANDS_SMOKE_COMPLETE")
