-- Executes the actual GameService source with minimal engine adapters.
local Profile = require("../src/shared/Profile")
local Rules = require("../src/shared/Rules")
local Catalog = require("../src/shared/Catalog")
local V = {}
V.__index = function(self, key)
	if key == "Magnitude" then
		return math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z)
	end
	return V[key]
end
V.__sub = function(a, b)
	return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, V)
end
V.__add = function(a, b)
	return setmetatable({ x = a.x + b.x, y = a.y + b.y, z = a.z + b.z }, V)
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
local os = {
	clock = function()
		return now
	end,
}
local World = {
	visible = function()
		return true
	end,
}
local Appearance = { apply = function() end }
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
local human = { Health = 100, MaxHealth = 100 }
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
local s = { data = Profile.new(), closing = false }
local node = { part = { Position = Vector3.new(0, 0, 0) }, item = "Nature_Common", ready = 0 }
local world = {
	altar = { Position = Vector3.new(0, 0, 0) },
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
	world = world,
	data = { sessions = { [player] = s }, cloud = false },
	net = net,
	times = {},
	participants = {},
	monsters = monsters,
	riftUntil = 0,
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
check(s.data.Race == "Elf" and root.Position.x == 50, "altar race + homeland")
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
check(first == 18 and damages == first, "server damage and spam throttle")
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
print(string.format("%d GameService checks passed (mock engine)", n))
