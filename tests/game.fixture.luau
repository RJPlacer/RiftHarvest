-- Executes the actual GameService source with minimal engine adapters.
local Profile = require("../src/shared/Profile")
local Rules = require("../src/shared/Rules")
local Catalog = require("../src/shared/Catalog")
local V = {}
V.__index = function(self, key)
	if key == "Magnitude" then
		return math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z)
	end
	if key == "X" or key == "Y" or key == "Z" then
		return self[string.lower(key)]
	end
	return V[key]
end
V.__sub = function(a, b)
	return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, V)
end
V.__add = function(a, b)
	return setmetatable({ x = a.x + b.x, y = a.y + b.y, z = a.z + b.z }, V)
end
V.__mul = function(a, b)
	return setmetatable({ x = a.x * b.x, y = a.y * b.y, z = a.z * b.z }, V)
end
local Vector3 = {
	new = function(x, y, z)
		return setmetatable({ x = x, y = y, z = z }, V)
	end,
}
local CFrame = {
	new = function(p)
		return p
	end,
}
local now = 0
local holdAttack = false
local pendingAttack
local campExpiry
local remainsExpiry
local task = {
	delay = function(duration, fn)
		if duration == 180 then
			campExpiry = fn
		elseif duration == 40 then
			remainsExpiry = fn
		elseif holdAttack then
			pendingAttack = fn
		else
			fn()
		end
	end,
}
local os = {
	clock = function()
		return now
	end,
	time = function()
		return 1800000000 + math.floor(now)
	end,
}
local World = {
	visible = function()
		return true
	end,
	part = function(_, _, _, at)
		return {
			Position = at,
			SetAttribute = function() end,
			Destroy = function(self)
				self.Removed = true
			end,
		}
	end,
	prompt = function() end,
}
local Enum = { Material = { Fabric = "Fabric" }, HumanoidRigType = { R6 = "R6" } }
Enum.RaycastFilterType = { Include = "Include" }
local RaycastParams = {
	new = function()
		return {}
	end,
}
local hasRoof = false
local workspace = {
	Raycast = function()
		return if hasRoof then {} else nil
	end,
}
local Color3 = { fromRGB = function() end }
local CollectionService = { AddTag = function() end, RemoveTag = function() end }
local Wildlife = {
	ram = function()
		return {
			Destroy = function(self)
				self.Removed = true
			end,
		}
	end,
}
local Appearance = { apply = function() end, armor = function() end }
local Weapons = { stow = function() end, draw = function() end, nock = function() end }
local Highlands = {
	buildCamp = function()
		return {
			Destroy = function(self)
				self.Removed = true
			end,
		}, Vector3.new(0, 0, 0)
	end,
}
local MonsterService = {
	new = function()
		return {}
	end,
}
local Stamina = require("../src/shared/Stamina")
local dodgeStates = {}
local dodge = { active = {} }
function dodge:state(player, race, time)
	local key = player
	local entry = dodgeStates[key]
	if not entry or entry.race ~= race then
		local stat = Catalog.Races[race]
		entry = {
			race = race,
			state = Stamina.new(if stat then stat.Agility else 0, if stat then stat.Vitality else 0, time),
		}
		dodgeStates[key] = entry
	end
	Stamina.update(entry.state, time)
	return entry.state
end
function dodge:cancel() end
function dodge:reset(p)
	dodgeStates[p] = nil
end
function dodge:start(p, race, _, time)
	return Stamina.spend(self:state(p, race, time), time)
end
local Lighting = { ClockTime = 21 }
local Region = (function()
	--[[REGION]]
end)()
local Weather = (function()
	--[[WEATHER]]
end)()
local Journey = (function()
	--[[JOURNEY]]
end)()
local Wildlands = (function()
	--[[WILDLANDS]]
end)()
local Hunting = (function()
	--[[HUNTING]]
end)()
local Mount = (function()
	--[[MOUNT]]
end)()
local Cleric = (function()
	--[[CLERIC]]
end)()
local Assassin = (function()
	--[[ASSASSIN]]
end)()
local GameService = (function()
	--[[SOURCE]]
end)()
local n = 0
local function check(ok, name)
	assert(ok, name)
	n += 1
	print("PASS " .. name)
end
local root = { Position = Vector3.new(0, 0, 0), CFrame = { Position = Vector3.new(0, 0, 0) } }
local human = { Health = 100, MaxHealth = 100, Parent = true, HipHeight = 2, JumpPower = 50, JumpHeight = 7 }
local player = { Parent = true, attributes = {} }
player.Character = {
	FindFirstChild = function()
		return root
	end,
	FindFirstChildOfClass = function()
		return human
	end,
	PivotTo = function(_, p)
		root.Position = p
	end,
}
function player:SetAttribute(k, v)
	self.attributes[k] = v
end
function player:GetAttribute(k)
	return self.attributes[k]
end
local s = { data = Profile.new(), closing = false }
local node = { part = { Position = Vector3.new(0, 0, 0) }, item = "Nature_Common", ready = 0 }
local world = {
	altar = { Position = Vector3.new(0, 0, 0) },
	originGate = { Position = Vector3.new(0, 0, 0) },
	mentors = { Elf = { Position = Vector3.new(50, 0, 0) }, Dwarf = { Position = Vector3.new(60, 0, 0) } },
	forges = {},
	villageForge = { Position = Vector3.new(0, 0, 0) },
	homes = { Elf = Vector3.new(50, 0, 0), Dwarf = Vector3.new(60, 0, 0) },
	nodes = { Elf1 = node },
	portal = { Position = Vector3.new(0, 0, 0) },
	returnPads = {},
	arena = Vector3.new(0, 0, 0),
}
local sent = {}
local effects = {}
local net = {
	Effect = {
		FireAllClients = function(_, kind)
			table.insert(effects, kind)
		end,
	},
	Snapshot = {
		FireClient = function(_, _, message)
			table.insert(sent, message)
		end,
	},
}
local m = { dead = false, hp = 65, model = { Name = "Wretch" }, part = { Position = Vector3.new(0, 0, 0) } }
local blocked = false
local damages = 0
local monsters = {
	nearest = function(_, _, range)
		return if blocked or range == 10 then m else nil
	end,
	damage = function(_, _, amount)
		damages += amount
	end,
	spawn = function()
		return m
	end,
}
local g = setmetatable({
	dodge = dodge,
	random = {
		NextInteger = function()
			return 100
		end,
	},
	world = world,
	data = { sessions = { [player] = s }, cloud = false },
	net = net,
	times = {},
	participants = {},
	monsters = monsters,
	riftUntil = 0,
	weatherStarted = now,
	cooldown = 0,
}, GameService)
local function request(action, arg)
	now += 1
	g:handle(player, action, arg)
end
request("ChooseRace", "Demon")
check(s.data.Race == "", "premium and unknown race refused")
root.Position = Vector3.new(100, 0, 0)
request("ChooseRace", "Elf")
check(s.data.Race == "", "distant altar refused")
root.Position = Vector3.new(0, 0, 0)
request("ChooseRace", "Elf")
check(
	s.data.Race == "Elf" and root.Position.x == 0 and not s.data.Arrived,
	"altar opens customization without teleport"
)
request("Style", "Moss")
check(s.data.Appearance == "Moss", "appearance changes at altar")
request("Homeland")
check(
	s.data.Arrived and root.Position.x == 50 and s.data.Inventory.Ration == 2,
	"gate sends ancestry to homeland with provisions"
)
request("Role", "Warrior")
check(s.data.Role == "Warrior", "homeland mentor assigns starter role")
Profile.remove(s.data, "Ration", 2)
root.Position = Vector3.new(0, 0, 0)
request("ChooseRace", "Dwarf")
check(s.data.Race == "Elf", "race cannot be changed")
blocked = true
request("Gather", "Elf1")
check(Profile.count(s.data) == 0, "guard blocks harvesting")
blocked = false
request("Gather", "Elf1")
check(Profile.count(s.data) == 1 and node.ready > now, "registered node grants server amount")
request("Gather", "Elf1")
check(Profile.count(s.data) == 1, "depleted shared node cannot duplicate")
request("Gather", "fabricated")
check(Profile.count(s.data) == 1, "unknown node refused")
node.ready = 0
root.Position = Vector3.new(100, 0, 0)
request("Gather", "Elf1")
check(Profile.count(s.data) == 1, "distant gather refused")
root.Position = Vector3.new(0, 0, 0)
human.Health = 0
request("Attack")
check(damages == 0, "dead attacker refused")
human.Health = 100
request("Attack")
local first = damages
g:handle(player, "Attack")
check(first == 21 and damages == first, "server ancestral weapon damage and spam throttle")
request("Attack", { Damage = 999 })
check(damages == first, "fabricated damage refused")
local before = Profile.count(s.data)
request("EnterRift")
check(Profile.count(s.data) == before and not g.participants[player], "insufficient offering preserves pack")
Profile.add(s.data, "Earth_Common", 2)
request("EnterRift")
check(
	Profile.count(s.data) == 0 and g.participants[player] and g.boss == m,
	"entry consumes exact cost and enrolls player"
)
Profile.add(s.data, "Earth_Common", 3)
request("EnterRift")
check(Profile.count(s.data) == 3, "duplicate entry refused")
human.Health = 50
request("Ability")
check(human.Health == 85, "Elf ability uses server healing")
now += 0.2
g:handle(player, "Ability")
check(human.Health == 85, "ability cooldown")
s.closing = true
node.ready = 0
request("Gather", "Elf1")
check(Profile.count(s.data) == 3, "closing save session freezes progression")
s.closing = false
monsters.remove = function() end
local wins = s.data.RiftWins
g:finishRift(true)
check(
	s.data.RiftWins == wins + 1 and s.data.Inventory.Void_Rare == 1 and not g.participants[player],
	"rift victory rewards and clears participants"
)
g:finishRift(true)
check(
	s.data.RiftWins == wins + 1 and s.data.Inventory.Void_Rare == 1,
	"repeated victory cannot duplicate rewards"
)
local p2 =
	{ Parent = true, Character = player.Character, SetAttribute = player.SetAttribute, attributes = {} }
local s2 = { data = Profile.new(), closing = false }
Profile.choose(s2.data, "Dwarf")
s2.data.Arrived = true
s2.data.Role = "Warrior"
g.data.sessions[p2] = s2
node.ready = 0
now += 30
g:handle(player, "Gather", "Elf1")
now += 1
g:handle(p2, "Gather", "Elf1")
check(Profile.count(s2.data) == 0, "two players share node depletion; no duplicate harvest")
local before = damages
World.visible = function()
	return false
end
request("Attack")
check(damages == before, "line of sight blocks melee through walls")
local state = dodge:state(player, "Elf", now)
local beforeStamina = state.Value
request("Dodge", "Right")
check(
	state.Value == beforeStamina - 30 and effects[#effects] == "Dodge",
	"game route spends stamina before broadcasting accepted dodge"
)
local effectCount = #effects
now += 0.2
g:handle(player, "Dodge", "Right")
check(
	state.Value == beforeStamina - 30 and #effects == effectCount,
	"rejected dodge has no VFX or extra spend"
)
request("Dodge", { Distance = 999 })
check(state.Value == beforeStamina - 30, "client-provided dodge distance rejected")
human.Health = 0
local beforeDead = state.Value
request("Dodge", "Left")
check(state.Value == beforeDead, "dead player cannot dodge")
human.Health = 100
check(
	table.find(effects, "Strike") ~= nil and table.find(effects, "Heal") ~= nil,
	"strike and racial effects are server-announced"
)
s.data = Profile.new()
s.data.Race, s.data.Role, s.data.Arrived = "Elf", "Mage", true
Profile.add(s.data, "Earth_Common", 3)
World.visible = function()
	return true
end
root.Position = world.portal.Position
g.participants = {}
g.cooldown = 0
g.boss = m
g.riftUntil = now + 2
request("EnterRift")
check(
	Profile.count(s.data) == 3 and not g.participants[player],
	"closing rift rejects entry without spending stones"
)
g.riftUntil = now + 47
request("EnterRift")
check(
	g.participants[player]
		and Profile.count(s.data) == 0
		and sent[#sent].RiftSeconds == 46
		and string.find(sent[#sent].Message, "46 seconds", 1, true) ~= nil,
	"late accepted entry reports true remaining time"
)
g.participants = {}
root.Position = world.villageForge.Position
Profile.add(s.data, "IronIngot", 2)
Profile.add(s.data, "RiftHide", 1)
root.Position = Vector3.new(100, 0, 0)
request("Craft", "IronBlade")
check((s.data.Inventory.IronIngot or 0) == 2, "remote forge request cannot spend materials from afar")
root.Position = world.villageForge.Position
request("Craft", "IronBlade")
check(
	s.data.Inventory.IronBlade == 1 and s.data.ForgeXP == 10,
	"forge endpoint grants item and profession XP"
)
request("Equip", "IronBlade")
check(s.data.Equipment.Weapon == "IronBlade", "equipment endpoint validates ownership")
root.Position = world.originGate.Position
s.data.Inventory.Ration = nil
request("Homeland")
check(
	root.Position.x == world.homes.Elf.x and s.data.Role == "Mage" and not s.data.Inventory.Ration,
	"return through ancestral gate preserves role without reissuing rations"
)
s.data.Role = "Warrior"
root.Position = node.part.Position
holdAttack = true
local damageBeforeWindup = damages
request("Attack")
check(
	pendingAttack ~= nil and damages == damageBeforeWindup and effects[#effects] == "Prepare",
	"attack prepares before damage"
)
human.Health = 0
pendingAttack()
human.Health = 100
check(damages == damageBeforeWindup, "death cancels windup")
request("Attack")
root.Position = Vector3.new(80, 0, 0)
pendingAttack()
check(damages == damageBeforeWindup, "leaving the attack origin cancels windup")
holdAttack = false
local function at(x)
	return { Position = Vector3.new(x, 0, 0) }
end
world.homes.Barbarian = Vector3.new(210, 0, 0)
world.returnPads.Barbarian = at(210)
world.highlands = {
	gate = at(10),
	seed = at(220),
	field = at(240),
	hearth = at(260),
	refinery = at(280),
	watch = at(310),
	dock = at(320),
	campSites = { at(340), at(360) },
}
local highlands = world.highlands
highlands.trough = at(380)
root.Position = Vector3.new(90, 0, 0)
request("Wildlands", "Travel")
check(root.Position.x == 90, "distant Grimhorn travel refused")
root.Position = highlands.gate.Position
request("Wildlands", "Travel")
check(root.Position.x == 210, "Chapter I Elf can visit Grimhorn")
root.Position = highlands.seed.Position
request("Wildlands", "Seed")
request("Wildlands", "Seed")
check(s.data.Inventory.HighlandSeed == 1, "seed rack replacement does not duplicate seeds")
request("Wildlands", "Plant")
check(not s.data.Wildlands.Planted, "cannot plant remotely from the seed rack")
root.Position = highlands.field.Position
request("Wildlands", "Plant")
request("Wildlands", "Water")
request("Wildlands", "Harvest")
check(
	s.data.Wildlands.Planted and not s.data.Inventory.HighlandOats,
	"farm endpoint rejects premature harvest"
)
now += 71
request("Wildlands", "Harvest")
check(
	s.data.Inventory.HighlandOats == 3 and s.data.Wildlands.FarmerXP == 10,
	"normal crop harvest grants Farmer XP"
)
root.Position = highlands.hearth.Position
request("Wildlands", "Porridge")
local vitals = Journey.vitals(s, now)
vitals.Hunger = 10
request("Use", "OatPorridge")
check(not s.data.Inventory.OatPorridge and vitals.Hunger > 64, "cooked porridge restores hunger")
root.Position = highlands.watch.Position
local xp = s.data.XP
request("Wildlands", "Watch")
request("Wildlands", "Watch")
check(s.data.Wildlands.Ridge and s.data.XP == xp + 15, "landmark discovery XP granted once")
root.Position = world.highlands.dock.Position
request("Wildlands", "Cast")
check(not s.fishing, "fishing requires equipped rod")
Profile.add(s.data, "Riverwood", 5)
root.Position = world.highlands.hearth.Position
request("Wildlands", "FishingRod")
request("Wildlands", "CampKit")
request("Equip", "FishingRod")
check(
	s.data.Equipment.Tool == "FishingRod" and s.data.Inventory.CampKit == 1,
	"gathered materials craft a rod and camp kit"
)
root.Position = world.highlands.dock.Position
request("Wildlands", "Cast")
request("Wildlands", "Reel")
check(not s.fishing and s.data.Wildlands.FishingXP == 0, "early reel ends cast without a reward")
request("Wildlands", "Cast")
now = s.fishing.BiteAt
request("Wildlands", "Reel")
request("Wildlands", "Reel")
check(
	(s.data.Inventory.HighlandTrout or 0) + (s.data.Inventory.RiverPerch or 0) == 1
		and s.data.Wildlands.FishingXP == 10,
	"one on-time reel rewards exactly one fish and Fishing XP"
)
root.Position = world.highlands.campSites[1].Position
request("Wildlands", "Camp1")
request("Wildlands", "Pitch")
check(
	g.camps[player] and not s.data.Inventory.CampKit,
	"authorized clearing consumes one kit and pitches camp"
)
local otherCamp = world.highlands.campSites[2]
Profile.add(s.data, "CampKit", 1)
root.Position = otherCamp.Position
request("Wildlands", "Camp2")
request("Wildlands", "Pitch")
check(g.camps[player].site ~= otherCamp and s.data.Inventory.CampKit == 1, "one live camp per player")
campExpiry()
check(not g.camps[player], "camp expires and frees the clearing")
Profile.add(s.data, "HighlandOats", 4)
request("Wildlands", "FeedGoat")
check(s.data.Wildlands.GoatTrust == 0, "goat feeding requires the nearby trough")
root.Position = highlands.trough.Position
request("Wildlands", "FeedGoat")
local oatsAfterFeed = s.data.Inventory.HighlandOats
request("Wildlands", "FeedGoat")
check(
	s.data.Wildlands.GoatTrust == 1 and oatsAfterFeed == s.data.Inventory.HighlandOats,
	"goat bond consumes oats and throttles repeat feeds"
)
s.data.Role = "Archer"
Profile.add(s.data, "SylvarisRecurve", 1)
Profile.equip(s.data, "SylvarisRecurve")
local affinity = Journey.stats(s.data)
s.data.Race = "Dwarf"
local other = Journey.stats(s.data)
check(
	affinity.WeaponName == "Silverleaf Recurve" and affinity.WeaponSynergy == 3 and other.WeaponSynergy == 0,
	"weapon affinity boosts only its matching ancestry"
)
s.data.Race = "Elf"
local position = Vector3.new(40, 2, 655)
local hunter =
	{ hunt = true, max = 52, part = { Position = position }, contributors = { [player] = 32, [p2] = 20 } }
g:onMonsterDeath(hunter, player)
local remainsId = tostring(g.nextRemainsId)
request("HarvestRemains", remainsId)
check(s.data.Wildlands.HunterXP == 0, "distant remains claim refused")
root.Position = position
request("HarvestRemains", remainsId)
request("HarvestRemains", remainsId)
check(
	s.data.Wildlands.HunterXP == 10 and s.data.Inventory.Venison == 1 and g.remains[remainsId],
	"first hunter cannot claim again or consume the other hunter's share"
)
now += 1
g:handle(p2, "HarvestRemains", remainsId)
check(
	s2.data.Wildlands.HunterXP == 10 and not g.remains[remainsId],
	"second contributor gets a separate share"
)
g:onMonsterDeath(hunter, player)
remainsId = tostring(g.nextRemainsId)
remainsExpiry()
check(not g.remains[remainsId], "remains expire with shares unclaimed")
world.highlands.stable = { Position = Vector3.new(48, 1, 576) }
world.forges.Barbarian = { Position = Vector3.new(24, 1, 566) }
Profile.add(s.data, "Riverwood", 2)
root.Position = world.forges.Barbarian.Position
request("Craft", "TrailSaddle")
check(
	s.data.Inventory.TrailSaddle == 1 and s.data.Race == "Elf",
	"visiting Elf can craft at Grimhorn's public forge"
)
request("Stable", "Fit")
check(not s.data.Wildlands.TrailRam, "saddle fitting requires the stable")
root.Position = world.highlands.stable.Position
request("Stable", "Ride")
check(not g.mounts, "stable refuses a player without a registered mount")
request("Stable", "Fit")
request("Stable", "Ride")
check(
	s.data.Wildlands.TrailRam and g.mounts[player] and human.HipHeight == 3.45 and human.JumpPower == 0,
	"owned ram mounts the player"
)
local beforeMountedAttack = #effects
request("Attack")
check(#effects == beforeMountedAttack, "mounted rider cannot begin an attack")
root.AssemblyLinearVelocity = Vector3.new(20, 0, 0)
Mount.step(g, 1)
check(
	g.mounts[player].stamina == 91 and human.WalkSpeed == Catalog.Races.Elf.Speed + 7,
	"moving ram drains stamina and raises travel speed"
)
root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
Mount.step(g, 1)
check(g.mounts[player].stamina == 100, "standing ram recovers stamina")
root.Position = Vector3.new(0, 2, 480)
Mount.step(g, 0.1)
check(
	not g.mounts[player]
		and human.HipHeight == 2
		and human.JumpPower == 50
		and human.WalkSpeed == Catalog.Races.Elf.Speed,
	"leaving valley returns mount and restores locomotion"
)
root.Position = world.returnPads.Barbarian.Position
World.visible = function()
	return false
end
local blockedGatePosition = root.Position
request("Wildlands", "Leave")
check(root.Position == blockedGatePosition, "return gate rejects an obstructed approach")
World.visible = function()
	return true
end
root.Position = Vector3.new(10000, 4, 10000)
request("Wildlands", "Leave")
check(root.Position.z == 10000, "return gate rejects an out-of-range request")
root.Position = world.returnPads.Barbarian.Position
world.hollowReturn = Vector3.new(30, 4.5, 120)
request("Wildlands", "Leave")
check(
	root.Position.x == 30 and root.Position.z == 120,
	"visiting Elf returns to the outdoor Ashen Hollow landing"
)
world.hollowReturn = nil
root.Position = world.returnPads.Barbarian.Position
request("Wildlands", "Leave")
check(root.Position.z == 23, "legacy return destination remains available to fixtures")
world.homes.Vampire = Vector3.new(-650, 5, 48)
world.returnPads.Vampire = { Position = Vector3.new(-658, 2, 55) }
world.darkHomelands = {
	Nocthar = {
		race = "Vampire",
		name = "Nocthar Vale",
		route = at(20),
		still = at(-641),
		record = at(-659),
		center = -650,
	},
	Marsh = {
		race = "Ghoul",
		name = "The Hollow Marshes",
		route = at(-20),
		still = at(660),
		record = at(640),
		center = 650,
	},
}
root.Position = world.highlands.dock.Position
request("Region", "Nocthar")
check(root.Position.x ~= -650, "remote visit cannot bypass trail proximity")
root.Position = world.darkHomelands.Nocthar.route.Position
request("Region", "Nocthar")
check(root.Position.x == -650, "visiting Elf can travel to Nocthar")
Profile.add(s.data, "Crimson_Common", 1)
Profile.add(s.data, "Void_Common", 1)
request("Region", "FuseAbyss")
check(not s.data.Inventory.AbyssalBlood, "remote fusion cannot bypass veil-still proximity")
root.Position = world.darkHomelands.Nocthar.still.Position
request("Region", "FuseAbyss")
check(
	s.data.Inventory.AbyssalBlood == 1 and s.data.Wildlands.AbyssKnown and s.data.Wildlands.HerbalXP == 10,
	"regional fusion grants a discovered recipe and herbalism XP"
)
Journey.vitals(s, now).Mana = 5
request("Use", "AbyssalBlood")
local afterDrink = s.vitals.Mana
check(
	Journey.vitals(s, now + 3).Mana == afterDrink and afterDrink >= 35,
	"fusion restores mana with no regeneration during backlash"
)
Profile.add(s.data, "VeilTonic", 1)
now += 4
request("Use", "VeilTonic")
check(
	(s.miasmaWardUntil or 0) > now and not s.vitals.BacklashUntil,
	"veil tonic clears backlash and sets a marsh ward"
)
check(
	Region.miasmaDamage("Ghoul", false) == 1
		and Region.miasmaDamage("Elf", false) == 4
		and Region.miasmaDamage("Elf", true) == 0,
	"marsh miasma accounts for ancestry and temporary ward"
)
check(
	Region.vampirePower(12, false) == 0.90
		and Region.vampirePower(12, true) == 1
		and Region.vampirePower(21, false) == 1.08,
	"Vampire attack modifiers distinguish daylight, shade and night"
)
s.data.Race, s.data.Role = "Vampire", "Warrior"
s.vitals = nil
root.Position = node.part.Position
human.Health = 35
request("Ability")
request("Attack")
check(
	human.Health > 35 and human.Health <= 59 and s.vitals.DrainLeft < 24,
	"Vampire attack heals through active Crimson Drain"
)
s.data.Race = "Ghoul"
s.vitals = nil
now += 13
human.Health = 35
request("Ability")
check(human.Health == 35, "Ghoul ability requires Refined Essence")
Profile.add(s.data, "Essence", 1)
request("Ability")
check(
	human.Health == 65 and not s.data.Inventory.Essence,
	"Ghoul consumes essence and heals without a failed-use cooldown"
)
local valley = Vector3.new(0, 3, 610)
local marsh = Vector3.new(650, 3, 40)
local village = Vector3.new(0, 3, 0)
now = math.ceil(now)
g.weatherStarted = now
local sky, seconds = Weather.at(g, valley, now)
check(
	sky == "Clear"
		and seconds == 100
		and Weather.at(g, marsh, now) == "Mist"
		and Weather.at(g, village, now) == "Clear",
	"weather schedule resolves independently for valley, marsh and village"
)
check(
	Weather.at(g, valley, now + 100) == "Rain"
		and Weather.at(g, valley, now + 240) == "Storm"
		and Weather.at(g, valley, now + 295) == "Clear",
	"weather changes phases at the boundary and wraps"
)
s.data.Wildlands.Planted = true
s.data.Wildlands.Enriched = true
s2.data.Wildlands.Planted = true
s2.closing = true
root.Position = valley
now += 100
Weather.step(g, now)
local rainWateredAt = s.data.Wildlands.WateredAt
check(
	rainWateredAt == os.time() and s.data.Wildlands.Enriched and s2.data.Wildlands.WateredAt == 0,
	"rain waters planted oats and preserves enrichment; closed sessions are untouched"
)
for _ = 1, 4 do
	now += 1
	Weather.step(g, now)
end
check(
	s.wetness == 60 and not s.weatherCovered and s.data.Wildlands.WateredAt == rainWateredAt,
	"the same shower builds exposure without restarting the crop timer"
)
local hungerBefore = Journey.vitals(s, now).Hunger
check(hungerBefore - Journey.vitals(s, now + 1).Hunger > 0.2, "drenched players lose more hunger")
hasRoof = true
now += 1
Weather.step(g, now)
check(s.wetness == 35 and s.weatherCovered, "overhead cover dries exposure")
hasRoof = false
g.camps = { [p2] = { warmth = valley, model = { Parent = true } } }
now += 1
Weather.step(g, now)
check(s.wetness == 10 and s.weatherCovered, "a shared campfire shelters nearby players")
g.camps = {}
root.Position = village
now += 1
Weather.step(g, now)
check(s.wetness == 0 and not s.weatherCovered, "exposure wears off away from rainy regions")

highlands.dock.Position = valley
root.Position = valley
g.random.NextInteger = function(_, min)
	return if min == 22 then 22 else 30
end
g.weatherStarted = now - 290
local beforePerch = s.data.Inventory.RiverPerch or 0
request("Wildlands", "Cast")
check(s.fishing and s.fishing.InStorm, "cast remembers a storm on the dock")
g.weatherStarted = now -- clear by the time the player reels
now = s.fishing.BiteAt
request("Wildlands", "Reel")
check((s.data.Inventory.RiverPerch or 0) == beforePerch + 1, "storm catch bonus lasts through the same cast")
request("Wildlands", "Cast")
check(s.fishing and not s.fishing.InStorm, "a later clear-weather cast gets normal odds")
now = s.fishing.BiteAt
request("Wildlands", "Reel")
check(
	(s.data.Inventory.RiverPerch or 0) == beforePerch + 1,
	"normal odds do not award a perch at the storm-only roll"
)
s.data.Role, s.data.Race = "Mage", "Elf"
s.vitals = nil
human.Health = 54
request("Grace")
check(human.Health == 54 and not s.graceReady, "another role cannot cast Grace")
s.data.Role = ""
root.Position = world.mentors.Dwarf.Position + Vector3.new(19, 0, 0)
request("Role", "Cleric")
check(s.data.Role == "", "Cleric cannot be selected away from the mentor")
root.Position = world.mentors.Elf.Position
request("Role", "Cleric")
check(
	s.data.Role == "Cleric" and Journey.stats(s.data).WeaponName == "Dewlight Crozier",
	"mentor unlocks a racial Cleric starter"
)
request("Role", "Warrior")
check(s.data.Role == "Cleric", "a selected Cleric role cannot be overwritten")
g.data.sessions[p2] = nil
s.data.RoleXP = 120
local stats = Journey.stats(s.data)
check(
	stats.GracePower == 35 and stats.RoleRank == 1 and stats.WeaponSynergy == 3,
	"Wisdom and role rank increase Cleric healing"
)
assert(Profile.add(s.data, "DawnboundCrozier", 1))
request("Equip", "DawnboundCrozier")
local upgraded = Journey.stats(s.data)
check(
	upgraded.WeaponName == "Dawnbound Crozier"
		and upgraded.Magic == stats.Magic + 5
		and upgraded.WeaponSynergy == 3
		and upgraded.Physical == stats.Physical,
	"forged crozier adds magic and keeps ancestral affinity"
)
m.rift, m.boss = false, false
monsters.nearest = function(_, _, _, valid)
	return if valid(m) then m else nil
end
local previousDamage = damages
Journey.vitals(s, now).Mana = 120
request("Attack")
check(
	damages - previousDamage == math.floor(upgraded.Magic * 0.95 + 0.5) and s.vitals.Mana == 112,
	"radiance uses magic and spends its own mana cost"
)
local function target(id, health, offset)
	local theirRoot = { Position = root.Position + Vector3.new(offset, 0, 0) }
	local theirHumanoid = { Health = health, MaxHealth = 100 }
	local ally = {
		UserId = id,
		Parent = true,
		Character = {
			FindFirstChild = function()
				return theirRoot
			end,
			FindFirstChildOfClass = function()
				return theirHumanoid
			end,
		},
	}
	local profile = Profile.new()
	assert(Profile.choose(profile, "Dwarf"))
	profile.Arrived, profile.Role = true, "Warrior"
	g.data.sessions[ally] = { data = profile }
	return ally, theirHumanoid
end
local _, injured = target(101, 14, 4)
local _, wounded = target(102, 44, 6)
local _, mild = target(103, 75, 8)
local blockedAlly, hidden = target(104, 10, 8)
local riftAlly, riftHealth = target(105, 10, 7)
local _, distant = target(106, 10, 25)
local _, fallen = target(107, 0, 9)
local newcomer, newHealth = target(108, 10, 7)
g.data.sessions[newcomer].data.Arrived = false
g.participants[riftAlly] = true
World.visible = function(_, receiver)
	return receiver ~= blockedAlly.Character
end

s.vitals.Mana, s.vitals.BacklashUntil = 20, now + 40
request("Grace")
check(
	not s.graceReady and human.Health == 54 and injured.Health == 14,
	"low mana refuses Grace without spending a cast"
)
s.vitals.Mana = 60
g:handle(player, "Grace", blockedAlly.UserId)
check(not s.graceReady and s.vitals.Mana == 60, "fabricated target is rejected before casting")
human.Health = 80
request("Grace")
check(
	human.Health == 100 and injured.Health == 49 and wounded.Health == 79 and s.vitals.Mana == 36,
	"Grace heals the caster and two most injured allies, capped at maximum health"
)
check(
	hidden.Health == 10
		and riftHealth.Health == 10
		and distant.Health == 10
		and fallen.Health == 0
		and newHealth.Health == 10
		and mild.Health == 75,
	"Grace excludes blocked, out-of-range, dead, unawakened and other-arena targets"
)
request("Grace")
check(s.vitals.Mana == 36 and injured.Health == 49, "Grace cooldown stops repeated healing and mana spending")
now += Catalog.Grace.Cooldown
injured.Health, wounded.Health, mild.Health = 100, 100, 100
local ready = s.graceReady
request("Grace")
check(s.graceReady == ready and s.vitals.Mana == 36, "an empty heal keeps both mana and cooldown")
s.vitals.BacklashUntil = nil
local spell = Catalog.VeilStep
request("VeilStep")
check(not s.veilReady, "Cleric cannot use the Assassin skill")
s.data.Role = ""
root.Position = world.mentors.Elf.Position
request("Role", "Assassin")
check(
	s.data.Role == "Assassin" and Journey.stats(s.data).WeaponName == "Thornleaf Dirk",
	"mentor issues a racial Assassin starter"
)
s.data.RoleXP = 240
local baseAssassin = Journey.stats(s.data)
assert(Profile.add(s.data, "GloamsteelDirk", 1))
request("Equip", "GloamsteelDirk")
local assassinStats = Journey.stats(s.data)
check(
	assassinStats.Physical == baseAssassin.Physical + 5
		and assassinStats.WeaponSynergy == 3
		and assassinStats.WeaponName == "Gloamsteel Dirk"
		and assassinStats.VeilStrikeBonus == 40,
	"role rank boosts Veil strikes and the forged dagger adds physical power"
)
local stam = g.dodge:state(player, s.data.Race, now)
stam.Value, stam.LastSpend = 15, now
request("VeilStep")
check(
	not s.veilReady and not s.veilStrikeUntil and stam.Value == 15,
	"low stamina refuses Veil Step without spending a cooldown"
)

stam.Value = stam.Maximum
local dodgeStart = g.dodge.start
g.dodge.start = function()
	return false, "Blocked"
end
request("VeilStep")
check(
	not s.veilReady and not s.veilStrikeUntil and stam.Value == stam.Maximum,
	"blocked Veil Step preserves stamina and cooldown"
)
g.dodge.start = dodgeStart
g:handle(player, "VeilStep", "Back")
check(not s.veilReady, "client cannot pick an unsupported Veil Step direction")

request("Dodge", "Back")
s.veilReady = nil
now += 0.16
g:handle(player, "VeilStep")
check(
	not s.veilReady and stam.Value == stam.Maximum - Stamina.Cost,
	"Veil Step shares the normal dodge recovery"
)
stam.Value = stam.Maximum
request("VeilStep")
check(
	s.veilReady == now + spell.Cooldown
		and s.veilStrikeUntil == now + spell.Window
		and stam.Value == stam.Maximum - Stamina.Cost
		and effects[#effects] == "VeilStep",
	"accepted Veil Step uses normal stamina and opens one timed bonus"
)
local window = s.veilStrikeUntil
local attack = Catalog.Roles.Assassin
s.vitals.Hunger = 90
local normalDamage = math.floor(assassinStats.Physical * attack.Power + 0.5)
local expectedVeilDamage = math.floor(assassinStats.Physical * attack.Power * 1.4 + 0.5)

local previousAttack = damages
World.visible = function()
	return false
end
request("Attack")
check(
	s.veilStrikeUntil == window and damages == previousAttack,
	"a wall or miss does not consume the empowered strike"
)
World.visible = function()
	return true
end
m.hunt = true
request("Attack")
check(
	s.veilStrikeUntil == window and damages - previousAttack == normalDamage,
	"hunting ignores the bonus and leaves the window intact"
)
m.hunt = false
previousAttack = damages
request("Attack")
check(
	not s.veilStrikeUntil and damages - previousAttack == expectedVeilDamage,
	"only the first valid monster hit consumes the bonus"
)
previousAttack = damages
request("Attack")
check(damages - previousAttack == normalDamage, "follow-up attacks use normal dagger damage")

local cooldown = s.veilReady
request("VeilStep")
check(
	s.veilReady == cooldown and not s.veilStrikeUntil,
	"the role cooldown prevents repeated Veil Step even after a hit"
)
now += spell.Cooldown
request("VeilStep")
now += spell.Window
previousAttack = damages
request("Attack")
check(
	damages - previousAttack == normalDamage and sent[#sent].VeilStrikeSeconds == 0,
	"the expired window no longer empowers hits or the HUD"
)

now += spell.Cooldown
request("VeilStep")
local activeCooldown = s.veilReady
g:teleport(player, world.homes.Elf)
check(
	not s.veilStrikeUntil and s.veilReady == activeCooldown,
	"travel clears the hit bonus but keeps the cooldown"
)

now += spell.Cooldown
holdAttack = true
request("Attack")
local oldStrike = pendingAttack
request("VeilStep")
previousAttack = damages
oldStrike()
check(
	damages == previousAttack and s.veilStrikeUntil > now,
	"an older attack windup cannot take a newly primed Veil strike"
)
holdAttack = false
s.data.Role = ""
s.data.Wildlands.CookXP = 0
s.data.Inventory = { HighlandOats = 8, HighlandTrout = 2, RiverPerch = 1, CampKit = 1 }
root.Position = village
request("Wildlands", "Porridge")
check(
	s.data.Wildlands.CookXP == 0 and s.data.Inventory.HighlandOats == 8,
	"remote kitchen requests cannot award Cook XP"
)
root.Position = world.highlands.hearth.Position
request("Wildlands", "CopperfinChowder")
check(
	sent[#sent].Message == "Requires Cook rank 1." and s.data.Inventory.RiverPerch == 1,
	"hearth reports why a recipe is locked"
)
request("Wildlands", "Porridge")
request("Wildlands", "GrilledTrout")
root.Position = world.highlands.campSites[1].Position
request("Wildlands", "Camp1")
request("Wildlands", "GrilledTrout")
check(s.data.Wildlands.CookXP == 20 and s.data.Inventory.HighlandTrout == 1, "an empty clearing cannot cook")
request("Wildlands", "Pitch")
request("Wildlands", "GrilledTrout")
check(
	s.data.Wildlands.CookXP == 30 and s.data.Inventory.GrilledFish == 2 and sent[#sent].Panel == "Camp",
	"campfire cooking gains mastery even before choosing a combat role"
)
request("Wildlands", "CopperfinChowder")
check(
	s.data.Wildlands.CookXP == 45
		and s.data.Inventory.CopperfinChowder == 1
		and not s.data.Inventory.RiverPerch,
	"an owned camp can prepare a newly unlocked recipe"
)
campExpiry()
root.Position = valley
g.weatherStarted = now - 120
s.wetness = 90
s.vitals.Hunger, human.Health = 10, 40
request("Use", "CopperfinChowder")
check(
	not s.data.Inventory.CopperfinChowder
		and s.vitals.Hunger > 79
		and human.Health == 52
		and sent[#sent].WarmSeconds == 60,
	"chowder restores hunger and health and exposes a timed warmth status"
)
Weather.step(g, now)
check(
	s.wetness < 90 and not s.weatherCovered,
	"meal warmth dries the player in open rain while rain visuals stay active"
)
s.mealWarmUntil = now
local priorWetness = s.wetness
now += 1
Weather.step(g, now)
check(s.wetness > priorWetness, "rain can soak the player once meal warmth expires")
s.data.Inventory =
	{ WardCoat = 1, GrowthEssence = 1, IronIngot = 1, Crimson_Common = 1, Void_Common = 1, Essence = 1 }
s.data.Equipment.Armor = nil
s.data.ForgeXP = 30
s.data.Wildlands.HerbalXP = 20
local wornVisual
Appearance.armor = function(_, item)
	wornVisual = item and item.ArmorStyle
end
request("Equip", "WardCoat")
root.Position = village
request("Wildlands", "BriarInlay")
check(
	not s.data.Inventory.BriarInlay and s.data.Inventory.GrowthEssence == 1,
	"refinery crafting cannot be requested remotely"
)
root.Position = world.highlands.refinery.Position
request("Wildlands", "BriarInlay")
request("Craft", "BriarWardCoat")
check(
	s.data.Inventory.BriarInlay == 1
		and not s.data.Inventory.BriarWardCoat
		and s.data.Equipment.Armor == "WardCoat",
	"the refinery supplies the inlay and the forge supplies the coat"
)
root.Position = world.villageForge.Position
request("Craft", "BriarWardCoat")
check(
	wornVisual == "Briar"
		and s.data.Equipment.Armor == "BriarWardCoat"
		and s.data.ForgeXP == 40
		and sent[#sent].Stats.Defense == 8
		and sent[#sent].Stats.ArmorAffinity == "+1 Defense",
	"forging worn armor applies the Briar visual and matched ancestry bonus"
)
root.Position = valley
g.weatherStarted = now - 120
g.lastWeatherTick = now - 1
s.wetness = 0
Weather.step(g, now)
check(
	math.abs(s.wetness - 6.5) < 0.001 and not s.weatherCovered,
	"Briar armor slows soaking without granting shelter"
)
request("Equip", "BriarWardCoat")
check(
	not wornVisual and not s.data.Equipment.Armor and sent[#sent].Stats.Defense == 1,
	"unequipping removes the visual, defense, and ancestry bonus"
)
Weather.step(g, now)
check(math.abs(s.wetness - 16.5) < 0.001, "rain exposure returns to normal when Briar armor is removed")

root.Position = world.darkHomelands.Marsh.still.Position
request("Region", "GloamInlay")
check(
	s.data.Inventory.GloamInlay == 1 and s.data.Wildlands.HerbalXP == 30,
	"a Gloam inlay grants Herbalist XP at the veil still"
)
s.data.ForgeXP = 70
assert(Profile.add(s.data, "WardCoat", 1))
request("Equip", "WardCoat")
root.Position = world.villageForge.Position
request("Craft", "GloamWardCoat")
local elfStats = sent[#sent].Stats
check(
	wornVisual == "Gloam" and elfStats.Resistance == 9 and not elfStats.ArmorAffinity,
	"Gloam has base magic resistance on an outside ancestry"
)
s.data.Race = "Ghoul"
s.vitals.Mana, s.vitals.Updated, s.vitals.BacklashUntil = 20, now, nil
now += 1
g:send(player)
check(
	sent[#sent].Stats.Resistance == 10
		and sent[#sent].Stats.ArmorAffinity == "+2 Resistance"
		and s.vitals.Mana == 23,
	"Ghoul Gloam affinity and 3 mana per second are applied together"
)
request("Equip", "GloamWardCoat")
now += 1
g:send(player)
check(
	s.vitals.Mana == 30 and not sent[#sent].Stats.ArmorName,
	"removing Gloam settles elapsed recovery before restoring normal regeneration"
)
-- Storm resource and crafting use the same authoritative paths as existing nodes.
s.data.Inventory = { Earth_Common = 1 }
s.data.Equipment.Weapon = nil
s.data.Race, s.data.Role, s.data.Arrived = "Barbarian", "Mage", true
local stormNode = { part = { Position = Vector3.new(4, 3, 696) }, item = "Storm_Common", ready = 0 }
world.nodes.GrimhornStorm = stormNode
root.Position = stormNode.part.Position
monsters.nearest = function()
	return m
end
request("Gather", "GrimhornStorm")
check(not s.data.Inventory.Storm_Common and stormNode.ready == 0, "living guard blocks Storm harvesting")
monsters.nearest = function()
	return nil
end
request("Gather", "GrimhornStorm")
request("Gather", "GrimhornStorm")
check(
	s.data.Inventory.Storm_Common == 1 and stormNode.ready > now,
	"Storm harvest shares the existing node cooldown"
)
root.Position = village
request("Wildlands", "Magnetism")
check(
	s.data.Inventory.Storm_Common == 1 and not s.data.Inventory.MagnetismEssence,
	"remote Magnetism fusion spends nothing"
)
root.Position = world.highlands.refinery.Position
request("Wildlands", "Magnetism")
check(
	s.data.Inventory.MagnetismEssence == 1 and not s.data.Inventory.Storm_Common,
	"nearby refinery produces Magnetism"
)
assert(Profile.add(s.data, "GrimhornFocus", 1) and Profile.add(s.data, "IronIngot", 1))
s.data.ForgeXP = 70
assert(Profile.equip(s.data, "GrimhornFocus"))
local beforeStormMagic = Journey.stats(s.data).Magic
root.Position = world.villageForge.Position
request("Craft", "MagnetizedStormstaff")
check(
	s.data.Equipment.Weapon == "MagnetizedStormstaff" and Journey.stats(s.data).Magic == beforeStormMagic + 3,
	"forge equips the upgraded Stormstaff and increases magic power by three"
)
-- Actual server attack routing and manual sheathe cancellation.
s.data.Role = "Warrior"
s.data.Equipment.Weapon = nil
s.swordStep, s.swordLast = nil, nil
holdAttack = true
request("Attack")
local sheathedWindup = pendingAttack
local beforeSheatheEffects = #effects
request("Sheathe")
sheathedWindup()
check(
	s.swordStep == nil and #effects == beforeSheatheEffects,
	"sheathe cancels a pending attack and resets the sequence"
)
holdAttack = false
request("Attack")
check(s.swordStep == 1 and effects[#effects] == "Strike", "server selects the first sword strike")
request("Attack")
request("Attack")
check(s.swordStep == 3 and effects[#effects] == "Thrust", "server routes the third attack to thrust effects")
now += 2
request("Attack")
check(s.swordStep == 1 and effects[#effects] == "Strike", "idle sword sequence resets to the first strike")
do
	root.Position = world.villageForge.Position
	s.data.Inventory = { IronIngot = 6, Riverwood = 6, RiftHide = 1, Earth_Common = 1 }
	s.data.Equipment = {}
	s.data.Role, s.data.Race = "Warrior", "Barbarian"
	s.data.ForgeXP = 30
	request("Craft", "RoundShield")
	request("Craft", "IronHatchet")
	request("Craft", "GrimhornBattleaxe")
	check(
		s.data.Inventory.RoundShield == 1
			and s.data.Inventory.IronHatchet == 1
			and s.data.Inventory.GrimhornBattleaxe == 1,
		"forge makes shield and both axe types"
	)
	request("Equip", "RoundShield")
	check(not s.data.Equipment.Offhand, "server refuses shield without compatible weapon")
	request("Equip", "IronHatchet")
	request("Equip", "RoundShield")
	check(s.data.Equipment.Offhand == "RoundShield", "server equips shield with one-handed axe")
	request("Equip", "GrimhornBattleaxe")
	check(
		s.data.Equipment.Weapon == "GrimhornBattleaxe"
			and not s.data.Equipment.Offhand
			and s.data.Inventory.RoundShield == 1,
		"server switches to heavy axe without losing shield"
	)
end
do
	local ore = {
		part = { Position = root.Position, Transparency = 0 },
		item = "Iron",
		ready = 0,
		safe = true,
		personal = true,
		gatherKind = "Ore",
		cooldown = 35,
	}
	world.nodes.RegionalTestOre = ore
	s.data.Inventory = {}
	s.data.Equipment = {}
	s.data.Arrived = true
	s.gatherReady = nil
	assert(Profile.ensureGathererKit(s.data))
	assert(Profile.equip(s.data, "GathererKit"))
	World.visible = function()
		return true
	end
	request("Gather", "RegionalTestOre")
	check(
		not s.data.Inventory.Iron and (not s.gatherReady or not s.gatherReady.RegionalTestOre),
		"regional ore refuses an unequipped gathering kit without cooldown"
	)
	assert(Profile.equip(s.data, "GathererKit"))
	World.visible = function()
		return false
	end
	request("Gather", "RegionalTestOre")
	check(not s.data.Inventory.Iron, "regional resource cannot be gathered through a wall")
	World.visible = function()
		return true
	end
	request("Gather", "RegionalTestOre")
	check(
		s.data.Inventory.Iron == 1
			and ore.ready == 0
			and ore.part.Transparency == 0
			and s.gatherReady.RegionalTestOre > now,
		"regional ore uses personal depletion and stays visible to other players"
	)
	request("Gather", "RegionalTestOre")
	check(s.data.Inventory.Iron == 1, "same player cannot bypass the personal resource cooldown")
	s2.closing = false
	g.data.sessions[p2] = s2

	s2.data.Inventory = {}
	s2.data.Equipment = {}
	s2.data.Arrived = true
	s2.gatherReady = nil
	assert(Profile.ensureGathererKit(s2.data))
	now += 1
	g:handle(p2, "Gather", "RegionalTestOre")
	check(
		s2.data.Inventory.Iron == 1 and s.data.Inventory.Iron == 1,
		"two players can mine the same ordinary seam independently"
	)
	now += 35
	request("Gather", "RegionalTestOre")
	check(s.data.Inventory.Iron == 2, "ordinary ore regenerates for each player")
	assert(Profile.add(s.data, "MiningPick", 1))
	assert(Profile.equip(s.data, "MiningPick"))
	now += 35
	request("Gather", "RegionalTestOre")
	check(s.data.Inventory.Iron == 4, "server grants upgraded mining yield from owned equipped pick")
	local wood = {
		part = { Position = root.Position, Transparency = 0 },
		item = "Riverwood",
		ready = 0,
		safe = true,
		personal = true,
		gatherKind = "Wood",
		cooldown = 25,
	}
	world.nodes.RegionalTestWood = wood
	request("Gather", "RegionalTestWood")
	check(not s.data.Inventory.Riverwood, "mining pick cannot be used to chop trees")
	assert(Profile.equip(s.data, "GathererKit"))
	request("Gather", "RegionalTestWood")
	check(
		s.data.Inventory.Riverwood == 2 and effects[#effects] == "GatherWood",
		"tree harvest awards timber and announces gathering movement"
	)
end
do
	g.participants = {}
	s.data.Inventory, s.data.Equipment = {}, {}
	s.data.Arrived, s.data.Race = true, "Dwarf"
	s.data.ForgeXP = 29
	assert(Profile.add(s.data, "Iron", 2))
	root.Position = Vector3.new(100, 0, 0)
	request("Craft", "SmeltIron")
	check(
		s.data.Inventory.Iron == 2 and not s.data.Inventory.IronIngot and s.data.ForgeXP == 29,
		"remote smelting cannot spend ore or grant mastery"
	)
	root.Position = world.villageForge.Position
	request("Craft", "SmeltIron")
	check(
		s.data.Inventory.Iron == 1 and s.data.Inventory.IronIngot == 1 and s.data.ForgeXP == 29,
		"forge smelts exactly one ingot without Dwarf Blacksmith XP or unlocking rank one"
	)
	s.data.Race = "Barbarian"
	request("Craft", "SmeltIron")
	check(
		not s.data.Inventory.Iron and s.data.Inventory.IronIngot == 2 and s.data.ForgeXP == 29,
		"repeated smelting grants no Blacksmith XP for other ancestries"
	)
	request("Craft", "SmeltIron")
	check(
		s.data.Inventory.IronIngot == 2 and s.data.ForgeXP == 29,
		"smelting without ore grants no item or XP"
	)
	s.data.Race = "Dwarf"
	assert(Profile.add(s.data, "RiftHide", 1))
	request("Craft", "IronBlade")
	check(
		s.data.Inventory.IronBlade == 1 and not s.data.Inventory.IronIngot and s.data.ForgeXP == 44,
		"equipment forging with ingots still grants the Dwarf Blacksmith bonus"
	)

	local ore = world.nodes.RegionalTestOre
	root.Position = ore.part.Position
	s.data.Inventory, s.data.Equipment = {}, {}
	assert(Profile.ensureGathererKit(s.data))
	s.data.Wildlands.MiningXP, s.data.Wildlands.WoodcuttingXP, s.data.Wildlands.BotanyXP = 45, 0, 0
	s.gatherReady = {}
	request("Gather", "RegionalTestOre")
	check(
		s.data.Inventory.Iron == 1
			and s.data.Wildlands.MiningXP == 50
			and sent[#sent].MiningXP == 50
			and sent[#sent].WoodcuttingXP == 0
			and sent[#sent].BotanyXP == 0,
		"accepted ore harvest awards 5 Mining XP and replicates all mastery counters"
	)
	request("Gather", "RegionalTestOre")
	check(
		s.data.Inventory.Iron == 1 and s.data.Wildlands.MiningXP == 50,
		"personal cooldown blocks both resources and mastery XP"
	)
	now += 35
	request("Gather", "RegionalTestOre")
	check(
		s.data.Inventory.Iron == 3 and s.data.Wildlands.MiningXP == 55,
		"next harvest uses the newly unlocked Apprentice yield"
	)
	now += 35
	World.visible = function()
		return false
	end
	request("Gather", "RegionalTestOre")
	check(s.data.Wildlands.MiningXP == 55, "blocked line of sight grants no mastery XP")
	World.visible = function()
		return true
	end
	s.data.Inventory = { GathererKit = 1, Iron = 60 }
	request("Gather", "RegionalTestOre")
	check(
		s.data.Inventory.Iron == 60
			and s.data.Wildlands.MiningXP == 55
			and s.gatherReady.RegionalTestOre <= now,
		"full pack grants no XP and does not deplete an available seam"
	)
	s.data.Inventory = { GathererKit = 1 }
	assert(Profile.equip(s.data, "GathererKit"))
	request("Gather", "RegionalTestOre")
	check(
		s.data.Wildlands.MiningXP == 55 and not s.data.Inventory.Iron,
		"unequipped tool grants no resources or mastery XP"
	)
	assert(Profile.equip(s.data, "GathererKit"))
	s.data.Wildlands.MiningXP = 145
	request("Gather", "RegionalTestOre")
	check(
		s.data.Inventory.Iron == 2 and s.data.Wildlands.MiningXP == 150,
		"harvest crossing Journeyman threshold uses its starting rank"
	)
	now += 35
	assert(Profile.add(s.data, "TemperedMiningPick", 1) and Profile.equip(s.data, "TemperedMiningPick"))
	request("Gather", "RegionalTestOre")
	check(
		s.data.Inventory.Iron == 7 and s.data.Wildlands.MiningXP == 155,
		"Journeyman with tempered pick mines five ore but gains only five XP"
	)

	local wood = world.nodes.RegionalTestWood
	root.Position = wood.part.Position
	assert(Profile.add(s.data, "ForesterHatchet", 1) and Profile.equip(s.data, "ForesterHatchet"))
	s.gatherReady.RegionalTestWood = nil
	request("Gather", "RegionalTestWood")
	check(
		s.data.Inventory.Riverwood == 3
			and s.data.Wildlands.WoodcuttingXP == 5
			and s.data.Wildlands.MiningXP == 155,
		"specialist tree harvest advances only Woodcutting"
	)
	local herb = {
		part = { Position = root.Position, Transparency = 0 },
		item = "Nightleaf",
		ready = 0,
		safe = true,
		personal = true,
		gatherKind = "Herb",
		cooldown = 25,
	}
	world.nodes.MasteryHerb = herb
	assert(Profile.add(s.data, "HerbalistKnife", 1) and Profile.equip(s.data, "HerbalistKnife"))
	local herbalBefore = s.data.Wildlands.HerbalXP
	request("Gather", "MasteryHerb")
	check(
		s.data.Inventory.Nightleaf == 3
			and s.data.Wildlands.BotanyXP == 5
			and s.data.Wildlands.HerbalXP == herbalBefore,
		"regional herb harvest trains Botany independently of Herbalism"
	)
	local crystal = {
		part = { Position = root.Position, Transparency = 0 },
		item = "Earth_Common",
		ready = 0,
		safe = true,
		gatherKind = "Crystal",
	}
	world.nodes.MasteryCrystal = crystal
	assert(Profile.equip(s.data, "TemperedMiningPick"))
	request("Gather", "MasteryCrystal")
	check(
		s.data.Inventory.Earth_Common == 1 and s.data.Wildlands.MiningXP == 155,
		"guarded-resource extraction grants no Mining mastery or bonus crystals"
	)
end

do
	g.participants = {}
	s.data.Inventory, s.data.Equipment = {}, {}
	s.data.Arrived, s.data.Race = true, "Dwarf"
	s.data.ForgeXP, s.data.Wildlands.MiningXP = 69, 49
	s.gatherReady = {}
	assert(Profile.ensureGathererKit(s.data))
	assert(Profile.add(s.data, "TemperedMiningPick", 1) and Profile.add(s.data, "MiningPick", 1))
	root.Position = world.nodes.RegionalTestOre.part.Position
	world.nodes.IrondeepMithril1 = {
		part = { Position = root.Position, Transparency = 0 },
		item = "MithrilOre",
		ready = 0,
		safe = true,
		personal = true,
		gatherKind = "Ore",
		cooldown = 90,
	}
	assert(Profile.equip(s.data, "MiningPick"))
	request("Gather", "IrondeepMithril1")
	check(
		not s.data.Inventory.MithrilOre
			and not s.gatherReady.IrondeepMithril1
			and s.data.Wildlands.MiningXP == 49
			and sent[#sent].Message:find("Tempered Mining Pick", 1, true),
		"owning an unequipped tempered pick cannot mine Mithril"
	)
	assert(Profile.equip(s.data, "TemperedMiningPick"))
	request("Gather", "IrondeepMithril1")
	check(
		not s.data.Inventory.MithrilOre
			and not s.gatherReady.IrondeepMithril1
			and s.data.Wildlands.MiningXP == 49
			and sent[#sent].Message:find("50 XP", 1, true),
		"49 Mining XP cannot mine Mithril even with a tempered pick"
	)
	s.data.Wildlands.MiningXP = 50
	request("Gather", "IrondeepMithril1")
	check(
		s.data.Inventory.MithrilOre == 1
			and s.data.Wildlands.MiningXP == 55
			and s.gatherReady.IrondeepMithril1 == now + 90
			and world.nodes.IrondeepMithril1.ready == 0,
		"Apprentice Mithril harvest yields one ore and five XP with a personal cooldown"
	)
	request("Gather", "IrondeepMithril1")
	check(
		s.data.Inventory.MithrilOre == 1 and s.data.Wildlands.MiningXP == 55,
		"Mithril cooldown blocks repeat rewards"
	)
	s.data.Wildlands.MiningXP = 150
	now += 90
	request("Gather", "IrondeepMithril1")
	check(
		s.data.Inventory.MithrilOre == 2 and s.data.Wildlands.MiningXP == 155,
		"Journeyman Mining preserves fixed Mithril yield after renewal"
	)

	root.Position = world.villageForge.Position
	for _ = 1, 2 do
		request("Craft", "SmeltMithril")
	end
	check(
		s.data.Inventory.MithrilIngot == 2 and not s.data.Inventory.MithrilOre and s.data.ForgeXP == 69,
		"Mithril smelting uses the forge and grants no Blacksmith XP"
	)
	assert(Profile.add(s.data, "WardCoat", 1) and Profile.equip(s.data, "WardCoat"))
	request("Craft", "MithrilWardCoat")
	check(
		s.data.Inventory.MithrilIngot == 2 and s.data.Equipment.Armor == "WardCoat",
		"locked Mithril coat recipe preserves the base coat and ingots"
	)
	s.data.ForgeXP = 70
	local before = Journey.stats(s.data)
	request("Craft", "MithrilWardCoat")
	local after = sent[#sent].Stats
	local restored = assert(Profile.decode(s.data))
	check(
		s.data.Equipment.Armor == "MithrilWardCoat"
			and not s.data.Inventory.WardCoat
			and not s.data.Inventory.MithrilIngot
			and s.data.ForgeXP == 85
			and after.Defense == before.Defense + 1
			and after.Resistance == before.Resistance + 3
			and restored.Equipment.Armor == "MithrilWardCoat",
		"Mithril upgrade keeps armor equipped, applies stats, and survives reload"
	)
end

do
	g.participants = {}
	s.data.Inventory, s.data.Equipment, s.data.Currency = { RiftHide = 1 }, {}, 1
	s.data.Arrived = true
	world.merchant = { Position = world.villageForge.Position }
	root.Position = Vector3.new(100, 0, 0)
	request("Trade", "SellHide")
	check(s.data.Inventory.RiftHide == 1 and s.data.Currency == 1, "Mara refuses remote inventory trades")
	root.Position = world.merchant.Position
	request("Trade", "BuyRation")
	check(not s.data.Inventory.Ration and s.data.Currency == 1, "Mara refuses a purchase without enough coin")
	request("Trade", "SellHide")
	check(
		not s.data.Inventory.RiftHide and s.data.Currency == 2 and sent[#sent].Panel == "Merchant",
		"Mara buys one hide for one coin and updates her menu"
	)
	request("Trade", "SellHide")
	check(s.data.Currency == 2, "Mara awards no coin for an unowned hide")
	assert(Profile.add(s.data, "Iron", 60))
	request("Trade", "BuyRation")
	check(s.data.Currency == 2 and not s.data.Inventory.Ration, "a full pack preserves coin at the merchant")
	assert(Profile.remove(s.data, "Iron", 1))
	request("Trade", "BuyRation")
	check(
		s.data.Inventory.Ration == 1 and s.data.Currency == 0 and sent[#sent].Currency == 0,
		"Mara delivers one ration for exactly two coins"
	)
	check(
		not Rules.validAction("Trade", "SetCurrency") and not Rules.validAction("Trade", 99),
		"merchant accepts only the two explicit trade commands"
	)
end

do
	g.participants = {}
	s.data.Arrived = true
	s.data.Inventory, s.data.Equipment, s.data.Currency = {}, {}, 10
	world.clanMarkets = { MarketGeneral = at(400), MarketFood = at(440), MarketGear = at(480) }
	World.visible = function()
		return true
	end
	root.Position = world.clanMarkets.MarketGeneral.Position
	request("ClanTrade", "OpenMarketGeneral")
	check(sent[#sent].Panel == "MarketGeneral", "market counter opens its own panel")
	request("ClanTrade", "BuyRation")
	check(s.data.Currency == 10 and not s.data.Inventory.Ration, "wrong shop cannot execute food purchase")
	request("ClanTrade", "BuyOre")
	check(
		s.data.Currency == 7 and s.data.Inventory.Iron == 1 and sent[#sent].Panel == "MarketGeneral",
		"local market trades at server price"
	)
	World.visible = function()
		return false
	end
	request("ClanTrade", "SellOre")
	check(s.data.Currency == 7 and s.data.Inventory.Iron == 1, "market rejects blocked line of sight")
	World.visible = function()
		return true
	end
	root.Position = world.clanMarkets.MarketFood.Position
	request("ClanTrade", "BuyRation")
	check(s.data.Currency == 5 and s.data.Inventory.Ration == 1, "food vendor sells one ration")
	g.participants[player] = true
	request("ClanTrade", "BuyRation")
	check(s.data.Currency == 5 and s.data.Inventory.Ration == 1, "active rift blocks trade")
	g.participants = {}
	root.Position = at(800).Position
	request("ClanTrade", "BuyPick")
	check(s.data.Currency == 5 and not s.data.Inventory.MiningPick, "remote counter cannot trade")
end
do
	g.participants = {}
	s.data = Profile.new()
	assert(Profile.choose(s.data, "Barbarian"))
	s.data.Arrived, s.data.Role = true, "Warrior"
	assert(Profile.add(s.data, "HighlandOats", 4))
	world.highlands.seed = at(200)
	root.Position = at(800).Position
	request("ClanQuest", "Accept:ClanAstrid")
	check(not s.data.ClanQuestProgress.ClanAstrid, "remote quest request blocked")
	root.Position = world.highlands.seed.Position
	World.visible = function()
		return true
	end
	request("ClanQuest", "Open:ClanAstrid")
	check(sent[#sent].Panel == "ClanAstrid", "local commission opens panel")
	request("ClanQuest", "Accept:ClanAstrid")
	check(s.data.ClanQuestProgress.ClanAstrid == 1, "local quest accepted")
	World.visible = function()
		return false
	end
	request("ClanQuest", "Complete:ClanAstrid")
	check(s.data.Currency == 0 and s.data.Inventory.HighlandOats == 4, "blocked sight rejects quest delivery")
	World.visible = function()
		return true
	end
	g.participants[player] = true
	request("ClanQuest", "Complete:ClanAstrid")
	check(s.data.Currency == 0, "active rift rejects commission")
	g.participants = {}
	request("ClanQuest", "Complete:ClanAstrid")
	check(
		s.data.Currency == 8 and s.data.ClanQuestProgress.ClanAstrid == 2,
		"local accepted commission pays reward"
	)
	request("ClanQuest", "Complete:ClanAstrid")
	check(s.data.Currency == 8, "duplicate network completion cannot pay twice")
end
print(string.format("%d GameService checks passed (mock engine)", n))
