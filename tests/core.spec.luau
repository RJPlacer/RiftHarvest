--!strict
local Profile = require("../src/shared/Profile")
local Rules = require("../src/shared/Rules")
local Lease = require("../src/shared/Lease")
local count = 0
local function check(ok: boolean, name: string)
	assert(ok, name)
	count += 1
	print("PASS " .. name)
end
local p = Profile.new()
local other = Profile.new()
check(Profile.choose(p, "Elf"), "valid ancestry")
check(
	not Profile.choose(p, "Dwarf") and not Profile.choose(other, "Demon"),
	"immutable ancestry / premium not exposed"
)
check(Profile.add(p, "Nature_Common", 3), "harvest")
check(Profile.spendEntry(p) and not Profile.spendEntry(p), "entry consumed once")
check(Profile.count(other) == 0, "player inventory isolation")
check(not Profile.add(p, "Coins", 1) and not Profile.add(p, "Void_Rare", 0 / 0), "unknown item and NaN")
check(not Profile.add(p, "Void_Rare", math.huge) and not Profile.add(p, "Void_Rare", -3), "invalid amount")
check(
	Profile.add(p, "Earth_Common", 60) and not Profile.add(p, "Nature_Common", 1),
	"capacity across item stacks"
)
check(Profile.spendEntry(p) and Profile.count(p) == 57, "mixed entry transaction")
local mixed = Profile.new()
Profile.add(mixed, "Nature_Common", 1)
Profile.add(mixed, "Earth_Common", 2)
check(Profile.spendEntry(mixed) and Profile.count(mixed) == 0, "mixed elements accepted")
local decoded = Profile.decode(p)
check(decoded ~= nil and decoded ~= p and decoded.Inventory ~= p.Inventory, "save snapshot cloned")
local bad = Profile.new()
bad.Version = 2
check(Profile.decode(bad) == nil, "future save version fails closed")
bad = Profile.new()
bad.Inventory.Nature_Common = 0 / 0
check(Profile.decode(bad) == nil, "corrupt inventory fails closed")
bad = Profile.new()
bad.Inventory.Nature_Common = 40
bad.Inventory.Earth_Common = 40
check(Profile.decode(bad) == nil, "corrupt total capacity")
check(
	not Rules.inRange(0 / 0, 10) and not Rules.inRange(math.huge, 10) and not Rules.inRange(-1, 10),
	"invalid distances"
)
check(Rules.inRange(10, 10) and not Rules.inRange(10.1, 10), "range boundary")
local times: { [string]: number } = {}
check(
	Rules.allow(times, "attack", 0, 1)
		and not Rules.allow(times, "attack", 0.1, 1)
		and Rules.allow(times, "attack", 1, 1),
	"cooldown boundary"
)
check(
	not Rules.validAction({}, nil) and not Rules.validAction("Attack", { Damage = 999 }),
	"malformed remote payload"
)
check(
	not Rules.validAction("ChooseRace", "Angel") and not Rules.validAction("Gather", string.rep("a", 100)),
	"unknown ancestry and bounded identifiers"
)
check(Rules.validAction("Attack", nil) and Rules.validAction("ChooseRace", "Dwarf"), "allowed commands")
check(Lease.canAcquire(nil, "one", 100), "new save lease")
local record = { Lock = { Token = "one", Expires = 200 } }
check(
	not Lease.canAcquire(record, "two", 100) and Lease.canAcquire(record, "one", 100),
	"reject concurrent server / same-token retry"
)
check(Lease.canAcquire(record, "two", 200), "expired lease takeover")
check(Lease.owns(record, "one") and not Lease.owns(record, "two"), "stale server cannot save")
check(
	not Lease.canAcquire({ Lock = { Token = "one", Expires = 0 / 0 } }, "two", 100),
	"corrupt lease fails closed"
)
print(string.format("%d core checks passed", count))
