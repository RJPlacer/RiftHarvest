-- Run from this project: luau tests/economy.spec.luau
local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Economy")(Config)
local Rules = require("../src/shared/Rules")
local count = 0
local function check(name, run)
	run()
	count += 1
	print("PASS " .. name)
end
local function equal(actual, expected)
	assert(actual == expected, "expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

check("new profiles do not share balances", function()
	local a, b = Economy.new(), Economy.new()
	Economy.gather(a, 16, false)
	equal(a.Energy, 2); equal(b.Energy, 0); equal(a.Coins, 0)
end)
check("gather is bounded by tank space", function()
	local p = Economy.new(); p.Energy = 19
	equal(Economy.gather(p, 16, false), 1); equal(p.Energy, 20)
	equal(Economy.gather(p, 16, true), 0); equal(p.Energy, 20)
end)
check("last node unit cannot be duplicated", function()
	local a, b, remaining = Economy.new(), Economy.new(), 1
	remaining -= Economy.gather(a, remaining, false)
	remaining -= Economy.gather(b, remaining, false)
	equal(a.Energy + b.Energy, 1); equal(remaining, 0)
end)
check("pulse doubles extraction with ordinary capacity limits", function()
	local p = Economy.new()
	equal(Economy.gather(p, 16, true), 4)
	p.ToolLevel = 4
	equal(Economy.gather(p, 16, true), 16); equal(p.Energy, 20)
end)
check("sell consumes energy exactly once", function()
	local p = Economy.new(); p.Energy = 20
	equal(Economy.sell(p), 60); equal(p.Energy, 0)
	equal(Economy.sell(p), 0); equal(p.Coins, 60); equal(p.TotalSold, 20)
end)
check("unaffordable purchase leaves profile unchanged", function()
	local p = Economy.new(); p.Coins = 59
	local ok = Economy.buy(p, "Tool")
	equal(ok, false); equal(p.Coins, 59); equal(p.ToolLevel, 1)
end)
check("exact cost buys one tier and changes gathering", function()
	local p = Economy.new(); p.Coins = 60
	equal(Economy.buy(p, "Tool"), true); equal(p.Coins, 0); equal(p.ToolLevel, 2)
	equal(Economy.gather(p, 16, false), 4)
	equal(Economy.buy(p, "Tool"), false); equal(p.ToolLevel, 2)
end)
check("bag upgrade preserves carried energy", function()
	local p = Economy.new(); p.Coins = 90; p.Energy = 20
	equal(Economy.buy(p, "Bag"), true); equal(p.BagLevel, 2)
	equal(p.Energy, 20); equal(p.Coins, 0); equal(Economy.gather(p, 16, false), 2)
end)
check("unknown upgrade cannot spend or grant coins", function()
	local p = Economy.new(); p.Coins = 500
	equal(Economy.buy(p, "Coins"), false); equal(p.Coins, 500)
end)
check("maxed tiers cannot charge again", function()
	local p = Economy.new(); p.ToolLevel = #Config.Tools; p.BagLevel = #Config.Bags; p.Coins = 10000
	equal(Economy.buy(p, "Tool"), false); equal(Economy.buy(p, "Bag"), false); equal(p.Coins, 10000)
end)
check("all progression costs match advertised balance", function()
	local p = Economy.new(); p.Coins = 1950
	for _ = 2, #Config.Tools do equal(Economy.buy(p, "Tool"), true) end
	for _ = 2, #Config.Bags do equal(Economy.buy(p, "Bag"), true) end
	equal(p.Coins, 0); equal(p.ToolLevel, 4); equal(p.BagLevel, 4)
end)
check("repeated valid cycles conserve currency and energy", function()
	local p, harvested = Economy.new(), 0
	for step = 1, 200 do
		local gained = Economy.gather(p, 16, step % 3 == 0)
		harvested += gained
		assert(p.Energy <= Config.Bags[p.BagLevel].Capacity and p.Energy >= 0)
		if step % 7 == 0 then Economy.sell(p) end
	end
	Economy.sell(p)
	equal(p.Coins, harvested * Config.SellPrice); equal(p.TotalSold, harvested)
end)
check("cooldown covers all nodes with one action key", function()
	local times = {}
	equal(Rules.allow(times, "Gather", 0, 0.45), true)
	equal(Rules.allow(times, "Gather", 0.2, 0.45), false)
	equal(Rules.allow(times, "Gather", 0.45, 0.45), true)
end)
check("rejected spam does not extend cooldown", function()
	local times = {}
	Rules.allow(times, "Sell", 10, 0.3)
	for i = 1, 29 do equal(Rules.allow(times, "Sell", 10 + i / 100, 0.3), false) end
	equal(Rules.allow(times, "Sell", 10.31, 0.3), true)
end)
check("players and unrelated action keys have independent cooldowns", function()
	local a, b = {}, {}
	equal(Rules.allow(a, "Gather", 0, 0.45), true)
	equal(Rules.allow(a, "Station", 0, 0.3), true)
	equal(Rules.allow(b, "Gather", 0, 0.45), true)
end)
check("distance rejects out of range, NaN, infinity, and negative values", function()
	equal(Rules.inRange(12, 12), true); equal(Rules.inRange(12.01, 12), false)
	equal(Rules.inRange(0 / 0, 12), false); equal(Rules.inRange(math.huge, 12), false)
	equal(Rules.inRange(-1, 12), false)
end)
check("pulse has exact start, end, and repeat boundaries", function()
	local active, seconds = Rules.pulse(0, 45, 10)
	equal(active, false); equal(seconds, 35)
	active, seconds = Rules.pulse(35, 45, 10)
	equal(active, true); equal(seconds, 10)
	active, seconds = Rules.pulse(44.9, 45, 10)
	equal(active, true); equal(seconds, 1)
	active, seconds = Rules.pulse(45, 45, 10)
	equal(active, false); equal(seconds, 35)
	active = Rules.pulse(80, 45, 10); equal(active, true)
end)
print("Economy and rules: " .. count .. " tests passed.")
