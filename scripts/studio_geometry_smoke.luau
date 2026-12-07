task.wait(3)
local Http = game:GetService("HttpService")
local server = game:GetService("ServerScriptService"):WaitForChild("RiftServer", 20)
assert(server, "RiftServer missing from place")
local World = require(server.World)
local world = World.build()
local Weapons = require(server.Weapons)
for _, layout in { { "LeftHand", "RightHand" }, { "Left Arm", "Right Arm" } } do
	local character = Instance.new("Model", workspace)
	for i, name in layout do
		local limb = Instance.new("Part", character)
		limb.Name = name
		limb.Anchored = true
		limb.CFrame = CFrame.new(500, 8, i * 3)
	end
	local weapons = Instance.new("Folder", character)
	local torso = Instance.new("Part", character)
	torso.Name = if layout[1] == "LeftHand" then "UpperTorso" else "Torso"
	torso.Anchored = true
	torso.CFrame = CFrame.new(500, 8, 4)
	Weapons.mount(character, weapons, "Elf", "")
	assert(#weapons:GetChildren() == 0, "equipment appears before role choice")
	Weapons.mount(character, weapons, "Elf", "Archer")
	assert(weapons.RiftBowGrip.RiftGrip.Part0 == torso and weapons:FindFirstChild("Quiver"))
	Weapons.draw(character, true)
	assert(weapons.RiftBowGrip.RiftGrip.Part0.Name == layout[1] and weapons["Nocked arrow"].Transparency == 0)
	Weapons.nock(character, false)
	assert(weapons["Nocked arrow"].Transparency == 1)
	Weapons.stow(character)
	assert(weapons.RiftBowGrip.RiftGrip.Part0 == torso)
	weapons:ClearAllChildren()
	Weapons.mount(character, weapons, "Elf", "Warrior")
	local sword = weapons.RiftSwordGrip
	local elfBlade = weapons["Forged blade"].Size
	assert(sword.RiftGrip.Part0 == torso)
	Weapons.draw(character, false)
	assert(sword.RiftGrip.Part0.Name == layout[2] and sword.RiftGrip.C0.UpVector.Y > 0.5)
	weapons:ClearAllChildren()
	Weapons.mount(character, weapons, "Dwarf", "Warrior")
	assert(weapons["Forged blade"].Size ~= elfBlade)
	weapons:ClearAllChildren()
	Weapons.mount(character, weapons, "Dwarf", "Mage")
	assert(weapons.RiftStaffGrip.RiftGrip.Part0 == torso and weapons:FindFirstChild("Focus stone"))
	character:Destroy()
end
print("RIFT_WEAPON_MOUNTS_PASS")
local parts, flowers, trees, ponds, houses, highlandParts, homelandParts = 0, 0, 0, 0, 0, 0, 0
local region = world.root:FindFirstChild("Grimhorn Highlands")
assert(region, "Grimhorn Highlands missing")
local vale = assert(world.root:FindFirstChild("Nocthar Vale"))
local marsh = assert(world.root:FindFirstChild("The Hollow Marshes"))
for _, object in world.root:GetDescendants() do
	if object:IsDescendantOf(vale) or object:IsDescendantOf(marsh) then
		if object:IsA("BasePart") then
			homelandParts += 1
		end
		continue
	end
	if object:IsDescendantOf(region) then
		if object:IsA("BasePart") then
			highlandParts += 1
		end
		continue
	end
	if object:IsA("BasePart") then
		parts += 1
		if object.Name == "Meadow blossom" then
			flowers += 1
		end
		if object.Name == "Shallow pond water" then
			ponds += 1
		end
	elseif object:IsA("Model") then
		if object.Name == "Silverleaf tree" or object.Name == "Old meadow oak" then
			trees += 1
		end
		if object.Name == "Abandoned apothecary" or object.Name == "Ashen timber cottage" then
			houses += 1
		end
	end
end
assert(parts < 2600, "Scenery part budget exceeded: " .. parts)
assert(flowers == 240 and ponds == 2 and houses == 8 and trees >= 72, "Scenery features missing")
assert(world.root["Vaeltharyn meadow"].Size == Vector3.new(980, 2, 900))
assert(#game:GetService("CollectionService"):GetTagged("RiftButterflyAnchor") == 5)
assert(world.homes.Elf.X == -260 and world.homes.Dwarf.X == 260)
local spawn = world.root:FindFirstChild("Ashen Hollow arrival")
assert((world.highlands.gate.Position - spawn.Position).Magnitude > 85, "Grimhorn marker crowds the opening")
local count = 0
for _ in world.nodes do
	count += 1
end
print("RIFT_GEOMETRY_COUNTS", count, highlandParts, homelandParts)
assert(
	count == 23 and highlandParts < 250 and homelandParts < 220,
	"Regional geometry budget or node count changed"
)
assert(world.homes.Vampire.X == -650 and world.homes.Ghoul.X == 650)
print(
	"RIFT_ENGINE_GEOMETRY_PASS",
	Http:JSONEncode({
		parts = parts,
		flowers = flowers,
		trees = trees,
		ponds = ponds,
		houses = houses,
		nodes = count,
		highlandParts = highlandParts,
		homelandParts = homelandParts,
	})
)
local monsters = require(server.MonsterService).new(world, function() end, function() end)
local wretch = monsters:spawn(Vector3.new(-260, 3, -100), false)
local sentinel = monsters:spawn(Vector3.new(0, 6, -414), true)
assert(#wretch.visual.parts >= 18 and #sentinel.visual.parts >= 18)
monsters:step(0.1, os.clock())
monsters:damage(wretch, 18, nil)
assert(wretch.hp == 47 and wretch.model:GetAttribute("Health") == 47)
assert(wretch.part.Transparency == 1 and not wretch.part.CanCollide)
local hit = workspace:Blockcast(
	CFrame.new(0, 5, 20),
	Vector3.new(2.4, 3.4, 2.4),
	Vector3.new(0, 0, -30),
	RaycastParams.new()
)
assert(hit, "World Blockcast did not detect altar obstacles")
print("RIFT_ENGINE_MONSTER_AND_COLLISION_PASS")
local wall = World.part(world.root, "Probe wall", Vector3.new(2, 18, 32), Vector3.new(-257.5, 7, -100))
assert(not monsters:move(wretch, Vector3.xAxis, 16), "blocked monster moved through wall")
wall:Destroy()
assert(monsters:move(wretch, Vector3.xAxis, 3), "open-space monster movement did not run")
monsters:remove(wretch)
monsters:remove(sentinel)
print("RIFT_CHAPTER_OBSTACLE_PASS")

local Profile = require(game:GetService("ReplicatedStorage").Shared.Profile)
local Journey = require(server.JourneyService)
local data = { sessions = {}, cloud = false }
local snapshots = {}
local net = {
	Snapshot = {
		FireClient = function(_, player, value)
			snapshots[player] = value
		end,
	},
	Effect = { FireAllClients = function() end },
}
local service = require(server.GameService).new(world, data, net)
-- Studio edit-mode probe uses real Roblox models, geometry and server modules.
-- The lightweight player/remote adapter does not simulate network replication or UI.
local function run(race, role)
	local character = Instance.new("Model")
	character.Parent = workspace
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Anchored = true
	root.Parent = character
	character.PrimaryPart = root
	local humanoid = Instance.new("Humanoid")
	humanoid.Parent = character
	local player = { Parent = true, Character = character, attrs = {} }
	function player:SetAttribute(k, v)
		self.attrs[k] = v
	end
	function player:GetAttribute(k)
		return self.attrs[k]
	end
	local p = Profile.new()
	data.sessions[player] = { data = p }
	local function near(part)
		character:PivotTo(CFrame.new(part.Position + Vector3.new(0, 2, 6)))
	end
	local function action(name, value)
		service.times[player] = {}
		service:handle(player, name, value)
	end
	near(world.altar)
	action("ChooseRace", race)
	assert(p.Race == race and not p.Arrived, "race selection failed")
	action("Style", "Copper")
	assert(p.Appearance == "Copper")
	near(world.originGate)
	action("Homeland")
	assert(p.Arrived and math.abs(root.Position.X - world.homes[race].X) < 1)
	near(world.mentors[race])
	action("Role", role)
	assert(
		p.Role == role and snapshots[player].Stats.Affinity == (if race == "Elf" then "Nature" else "Earth")
	)
	local guard
	for _, m in service.monsters.monsters do
		if m.home.X == world.homes[race].X then
			guard = m
		end
	end
	character:PivotTo(CFrame.new(guard.home + Vector3.new(0, 0, 8)))
	for _ = 1, 6 do
		action("Attack")
		task.wait(0.4)
	end
	assert(guard.dead and p.Inventory.RiftHide == 1, "normal attacks failed")
	for i = 1, 3 do
		local node = world.nodes[race .. i]
		near(node.part)
		action("Gather", race .. i)
	end
	assert((p.Inventory.Nature_Common or 0) + (p.Inventory.Earth_Common or 0) == 3, "harvest failed")
	for i = 1, 2 do
		local id = race .. "Ore" .. i
		local node = assert(world.nodes[id], "regional ore seam missing")
		-- Approach from the mine interior, rather than through its outer wall.
		character:PivotTo(CFrame.new(node.part.Position + Vector3.new(6, 2, 0)))
		action("Gather", id)
	end
	assert(p.Inventory.Iron == 2 and p.Wildlands.MiningXP == 10, "mining with starter kit failed")
	near(world.forges[race])
	for _ = 1, 2 do
		action("Craft", "SmeltIron")
	end
	action("Craft", "IronBlade")
	action("Equip", "IronBlade")
	assert(p.Equipment.Weapon == "IronBlade" and p.ForgeXP > 0, "craft/equip failed")
	action("Use", "Ration")
	assert(p.Inventory.Ration == 1)
	character:PivotTo(CFrame.new(world.homes[race]))
	action("Drop", "Ration")
	local dropped = next(service.drops[player] or {})
	assert(dropped and not p.Inventory.Ration, "drop did not move item out of the pack")
	service:claimDrop({}, dropped)
	assert(dropped.Parent and not p.Inventory.Ration, "a different player could clear the drop")
	service:claimDrop(player, dropped)
	service:claimDrop(player, dropped)
	assert(p.Inventory.Ration == 1 and not dropped.Parent, "drop was not recovered exactly once")
	service.cooldown = 0
	near(world.portal)
	action("EnterRift")
	assert(service.participants[player] and service.boss and service.riftling, "rift entry failed")
	local boss = service.boss
	if role == "Mage" then
		Journey.vitals(data.sessions[player], os.clock()).Mana = 120
	end
	for _ = 1, 18 do
		if not service.boss then
			break
		end
		character:PivotTo(CFrame.new(boss.part.Position + Vector3.new(0, 0, 7)))
		action("Attack")
		task.wait(0.4)
		if role == "Mage" then
			Journey.vitals(data.sessions[player], os.clock()).Mana = 120
		end
	end
	assert(
		p.RiftWins == 1 and p.Inventory.RiftCore == 1 and not service.participants[player],
		("rift rewards/exit failed (%s, Guardian HP %d, wins %d, cores %d)"):format(
			role,
			boss.hp,
			p.RiftWins,
			p.Inventory.RiftCore or 0
		)
	)
	local restored = Profile.decode(p)
	assert(
		restored
			and restored.Inventory.RiftCore == 1
			and restored.Role == role
			and restored.Appearance == "Copper"
	)
	service:remove(player)
	data.sessions[player] = nil
	character:Destroy()
	print("RIFT_CHAPTER_JOURNEY_PASS", race, role)
end
local ok, detail = xpcall(function()
	run("Elf", "Mage")
	run("Dwarf", "Warrior")
	local character = Instance.new("Model")
	character.Parent = workspace
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = true
	root.Parent = character
	character.PrimaryPart = root
	Instance.new("Humanoid", character)
	local player = { Parent = true, Character = character, attrs = {} }
	function player:SetAttribute(k, v)
		self.attrs[k] = v
	end
	function player:GetAttribute(k)
		return self.attrs[k]
	end
	local profile = Profile.new()
	data.sessions[player] = { data = profile }
	local function near(part)
		character:PivotTo(CFrame.new(part.Position + Vector3.new(0, 2, 6)))
		assert(service:near(player, part), "blocked probe position at " .. part.Name)
	end
	local function action(name, value)
		service.times[player] = {}
		service:handle(player, name, value)
	end
	near(world.altar)
	action("ChooseRace", "Barbarian")
	near(world.originGate)
	action("Homeland")
	assert(profile.Race == "Barbarian" and profile.Arrived and root.Position.Z > 500)
	near(world.mentors.Barbarian)
	action("Role", "Warrior")
	action("Ability")
	assert(profile.Role == "Warrior" and player:GetAttribute("RageUntil") > os.clock())
	local highlands = world.highlands
	near(highlands.watch)
	action("Wildlands", "Watch")
	assert(profile.Wildlands.Ridge and profile.XP == 15)
	near(highlands.seed)
	action("Wildlands", "Seed")
	near(highlands.field)
	action("Wildlands", "Plant")
	assert(profile.Wildlands.Planted)
	Profile.add(profile, "Earth_Common", 1)
	Profile.add(profile, "Nature_Common", 1)
	near(highlands.refinery)
	action("Wildlands", "Growth")
	assert(profile.Wildlands.GrowthKnown and profile.Inventory.GrowthEssence == 1)
	near(highlands.field)
	action("Wildlands", "Enrich")
	action("Wildlands", "Water")
	assert(profile.Wildlands.Enriched and profile.Wildlands.WateredAt > 0)
	-- Stage elapsed time without making the command-line smoke wait for the crop.
	profile.Wildlands.WateredAt -= 41
	action("Wildlands", "Harvest")
	assert(profile.Wildlands.FarmerXP == 10 and profile.Inventory.HighlandOats == 4)
	near(highlands.hearth)
	action("Wildlands", "Porridge")
	assert(profile.Inventory.OatPorridge == 1 and profile.Inventory.HighlandOats == 2)
	for i = 1, 3 do
		local node = world.nodes["Riverwood" .. i]
		near(node.part)
		action("Gather", "Riverwood" .. i)
	end
	Profile.add(profile, "Riverwood", 2)
	near(highlands.hearth)
	action("Wildlands", "FishingRod")
	action("Wildlands", "CampKit")
	action("Equip", "FishingRod")
	assert(profile.Equipment.Tool == "FishingRod" and profile.Inventory.CampKit == 1)
	near(highlands.dock)
	action("Wildlands", "Cast")
	assert(snapshots[player].FishingState == "Waiting")
	local session = data.sessions[player]
	assert(session.fishing, "dock cast was not started")
	while os.clock() < session.fishing.BiteAt do
		task.wait(0.04)
	end
	action("Wildlands", "Reel")
	assert(profile.Wildlands.FishingXP == 10)
	near(highlands.campSites[1])
	action("Wildlands", "Camp1")
	action("Wildlands", "Pitch")
	assert(service.camps[player] and not profile.Inventory.CampKit)
	action("Wildlands", if profile.Inventory.HighlandTrout then "GrilledTrout" else "GrilledPerch")
	assert(profile.Inventory.GrilledFish == 1)
	action("Wildlands", "PackCamp")
	assert(not service.camps[player])
	print("RIFT_FISHING_AND_CAMP_PASS")
	Profile.add(profile, "HighlandOats", 4)
	near(highlands.trough)
	for _ = 1, 3 do
		session.nextGoatFeed = 0
		action("Wildlands", "FeedGoat")
	end
	assert(profile.Wildlands.GoatTrust == 3 and not profile.Inventory.HighlandOats)
	action("Wildlands", "CallGoat")
	local pet = service.companions[player]
	assert(pet and pet.following and pet.model.PrimaryPart)
	near(pet.model.PrimaryPart)
	action("Wildlands", "StayGoat")
	assert(not pet.following)
	action("Wildlands", "FollowGoat")
	assert(pet.following)
	action("Wildlands", "StableGoat")
	assert(not service.companions[player] and not pet.model.Parent)
	print("RIFT_GOAT_COMPANION_PASS")
	local deer
	for _, creature in service.monsters.monsters do
		if creature.hunt and creature.home.X > 0 then
			deer = creature
			break
		end
	end
	assert(deer and deer.model:FindFirstChild("Deer antler"))
	near(deer.part)
	for _ = 1, 4 do
		action("Attack")
		task.wait(0.3)
		if deer.dead then
			break
		end
	end
	assert(deer.dead and profile.Wildlands.HunterXP == 0, "hunt loot must require harvesting")
	local id = tostring(service.nextRemainsId)
	near(service.remains[id].part)
	action("HarvestRemains", id)
	action("HarvestRemains", id)
	assert(
		profile.Wildlands.HunterXP == 10
			and profile.Inventory.Venison == 1
			and profile.Inventory.DeerHide == 1
	)
	near(highlands.hearth)
	action("Wildlands", "GrillVenison")
	assert(profile.Inventory.GrilledVenison == 1)
	Profile.add(profile, "Riverwood", 2)
	near(world.forges.Barbarian)
	action("Craft", "TrailSaddle")
	assert(profile.Inventory.TrailSaddle == 1)
	near(highlands.stable)
	action("Stable", "Fit")
	action("Stable", "Ride")
	local ram = service.mounts[player]
	assert(ram and ram.model:FindFirstChild("Leather saddle") and profile.Wildlands.TrailRam)
	local Mount = require(server.MountService)
	Mount.step(service, 0.1)
	assert(ram.humanoid.WalkSpeed > ram.walkSpeed)
	action("Stable", "Dismount")
	assert(not service.mounts[player] and not ram.model.Parent and ram.humanoid.WalkSpeed == ram.walkSpeed)
	assert(assert(Profile.decode(profile)).Wildlands.TrailRam)
	print("RIFT_HUNT_AND_STABLE_PASS")
	assert(Profile.decode(profile).Wildlands.GrowthKnown)
	near(world.returnPads.Barbarian)
	action("Wildlands", "Leave")
	assert(root.Position.Z == 23)
	near(highlands.gate)
	action("Wildlands", "Travel")
	assert(root.Position.Z > 500)
	service:remove(player)
	data.sessions[player] = nil
	character:Destroy()
	print("RIFT_WILDLANDS_JOURNEY_PASS", highlandParts)
end, debug.traceback)
if not ok then
	print("RIFT_CHAPTER_JOURNEY_FAILED", detail)
	error(detail)
end
print("RIFT_ENGINE_SMOKE_COMPLETE")
