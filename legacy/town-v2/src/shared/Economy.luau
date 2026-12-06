--!strict
-- A pure module: inject Config so these exact rules can also run in the Luau CLI.
export type Profile = {
	Coins: number,
	Energy: number,
	ToolLevel: number,
	BagLevel: number,
	TotalSold: number,
}
type Settings = {
	SellPrice: number,
	Tools: { { Name: string, Power: number, Cost: number } },
	Bags: { { Name: string, Capacity: number, Cost: number } },
}

return function(config: Settings)
	local Economy = {}

	function Economy.new(): Profile
		return { Coins = 0, Energy = 0, ToolLevel = 1, BagLevel = 1, TotalSold = 0 }
	end

	function Economy.gather(profile: Profile, remaining: number, pulse: boolean): number
		local space = config.Bags[profile.BagLevel].Capacity - profile.Energy
		local power = config.Tools[profile.ToolLevel].Power * (if pulse then 2 else 1)
		local gained = math.max(0, math.min(space, remaining, power))
		profile.Energy += gained
		return gained
	end

	function Economy.sell(profile: Profile): number
		local earned = profile.Energy * config.SellPrice
		profile.TotalSold += profile.Energy
		profile.Energy = 0
		profile.Coins += earned
		return earned
	end

	function Economy.buy(profile: Profile, kind: string): (boolean, string)
		local nextLevel: number
		local cost: number
		local name: string
		if kind == "Tool" then
			nextLevel = profile.ToolLevel + 1
			local nextTool = config.Tools[nextLevel]
			if not nextTool then return false, "Siphon already maxed!" end
			cost, name = nextTool.Cost, nextTool.Name
		elseif kind == "Bag" then
			nextLevel = profile.BagLevel + 1
			local nextBag = config.Bags[nextLevel]
			if not nextBag then return false, "Tank already maxed!" end
			cost, name = nextBag.Cost, nextBag.Name
		else
			return false, "Unknown upgrade."
		end
		if profile.Coins < cost then return false, "Need " .. tostring(cost - profile.Coins) .. " more coins." end
		profile.Coins -= cost
		if kind == "Tool" then profile.ToolLevel = nextLevel else profile.BagLevel = nextLevel end
		return true, "Bought " .. name .. "!"
	end

	return table.freeze(Economy)
end
