local Profile = require("../src/shared/Profile")
local Lease = require("../src/shared/Lease")
local Settings = { EnableCloudSaves = true, StoreName = "TEST", LeaseSeconds = 180, SaveInterval = 45 }
local serial = 0
local HttpService = {
	GenerateGUID = function()
		serial += 1
		return "session" .. serial
	end,
}
local stored = nil
local fail = false
local calls = 0
local store = {
	UpdateAsync = function(_, key, callback)
		calls += 1
		assert(key == "u_1")
		if fail then
			error("network unavailable")
		end
		local result = callback(stored)
		if result then
			stored = result
		end
		return result
	end,
}
local game = {
	GetService = function()
		return {
			GetDataStore = function()
				return store
			end,
		}
	end,
}
local os = {
	time = function()
		return 1000
	end,
	clock = function()
		return 1
	end,
}
local task = { wait = function() end }
local DataService = (function()
	--[[SOURCE]]
end)()
local n = 0
local function check(ok, name)
	assert(ok, name)
	n += 1
	print("PASS " .. name)
end
local function player()
	return {
		UserId = 1,
		Parent = true,
		Kick = function(self, message)
			self.kicked = message
		end,
	}
end
local p = player()
local service = DataService.new()
local s = service:load(p)
check(s ~= nil and Lease.owns(stored, s.token), "atomic profile creation and session acquisition")
local rival = DataService.new()
local p2 = player()
check(rival:load(p2) == nil and rival.sessions[p2] == nil, "active lease prevents second server load")
Profile.choose(s.data, "Dwarf")
Profile.add(s.data, "Earth_Common", 3)
check(
	service:save(p, false) and stored.Data.Race == "Dwarf" and stored.Data.Inventory.Earth_Common == 3,
	"save real service snapshot"
)
Profile.add(s.data, "Earth_Common", 1)
check(stored.Data.Inventory.Earth_Common == 3, "in-flight save snapshot isolated")
service:close(p)
check(stored.Lock == nil and service.sessions[p] == nil, "close saves latest data and releases lock")
local nextSession = rival:load(p2)
check(nextSession ~= nil and nextSession.data.Inventory.Earth_Common == 4, "reconnect reloads saved profile")
stored.Lock = { Token = "new-owner", Expires = 9999 }
local oldData = stored.Data
check(
	not rival:save(p2, false) and stored.Data == oldData and nextSession.closing and p2.kicked ~= nil,
	"stale owner cannot overwrite; progression freezes"
)
stored = { Data = { Version = 99 }, Lock = nil }
local corrupt = DataService.new()
local p3 = player()
check(
	corrupt:load(p3) == nil and stored.Data.Version == 99,
	"unsupported profile never overwritten with defaults"
)
stored = nil
fail = true
check(
	corrupt:load(p3) == nil and corrupt.sessions[p3] == nil,
	"load failure never becomes blank writable profile"
)
fail = false
stored = nil
local p4 = player()
local s4 = corrupt:load(p4)
fail = true
check(
	not corrupt:save(p4, false) and s4.closing and p4.kicked ~= nil,
	"network save failure freezes and disconnects"
)
fail = false
do
	local oldProfile = Profile.new()
	oldProfile.Version = 7
	oldProfile.Race, oldProfile.Arrived = "Barbarian", true
	oldProfile.Inventory = { Iron = 8, IronBlade = 1 }
	oldProfile.Equipment = { Weapon = "IronBlade" }
	oldProfile.ForgeXP, oldProfile.Wildlands.CookXP = 35, 42
	oldProfile.Wildlands.MiningXP, oldProfile.Wildlands.WoodcuttingXP, oldProfile.Wildlands.BotanyXP =
		nil, nil, nil
	stored = { Data = oldProfile, Lock = nil }
	local migratedService = DataService.new()
	local veteranPlayer = player()
	local veteranSession = assert(migratedService:load(veteranPlayer))
	check(
		veteranSession.data.Version == 8
			and veteranSession.data.Inventory.Iron == 8
			and veteranSession.data.Equipment.Weapon == "IronBlade"
			and veteranSession.data.ForgeXP == 35
			and veteranSession.data.Wildlands.CookXP == 42
			and veteranSession.data.Wildlands.MiningXP == 0,
		"DataService acquires a v7 record and migrates without losing inventory or progress"
	)
	veteranSession.data.Wildlands.MiningXP, veteranSession.data.Wildlands.WoodcuttingXP, veteranSession.data.Wildlands.BotanyXP =
		155, 50, 15
	migratedService:close(veteranPlayer)
	local reopenedService = DataService.new()
	local reopened = assert(reopenedService:load(player()))
	check(
		reopened.data.Wildlands.MiningXP == 155
			and reopened.data.Wildlands.WoodcuttingXP == 50
			and reopened.data.Wildlands.BotanyXP == 15
			and reopened.data.Inventory.Iron == 8,
		"DataService save release and reconnect preserve all three gathering professions"
	)
	stored = { Data = Profile.new(), Lock = nil }
	stored.Data.Wildlands.BotanyXP = -5
	local invalidRecord = stored
	check(
		DataService.new():load(player()) == nil
			and stored == invalidRecord
			and stored.Data.Wildlands.BotanyXP == -5,
		"corrupt v8 gathering XP cannot be overwritten with a blank profile"
	)
end

Settings.EnableCloudSaves = false
local before = calls
local localService = DataService.new()
local p5 = player()
local localSession = localService:load(p5)
Profile.choose(localSession.data, "Elf")
localService:close(p5)
check(calls == before and localService.sessions[p5] == nil, "default local mode makes no DataStore calls")
print(string.format("%d DataService checks passed (mock cloud)", n))
