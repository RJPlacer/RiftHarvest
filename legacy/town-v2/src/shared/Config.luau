--!strict
-- Balance lives here. Currency and rewards are always calculated on the server.
return table.freeze({
	SellPrice = 3,
	GatherCooldown = 0.45,
	ActionCooldown = 0.3,
	RemoteCooldown = 0.12,
	InteractDistance = 12,
	NodeEnergy = 16,
	NodeRespawnSeconds = 8,
	PulsePeriod = 45, -- Includes the active window; first pulse starts at second 35.
	PulseDuration = 10,
	TownProjects = {
		{ Title = "Restore clean water", Need = 20, Why = "The storm damaged the pump. Refine energy to get water flowing again." },
		{ Title = "Reopen the clinic", Need = 40, Why = "The clinic needs power and repairs before it can care for residents." },
		{ Title = "Repair the homes", Need = 60, Why = "Families need safe homes. Your energy deliveries fund the repairs." },
		{ Title = "Reconnect the town", Need = 80, Why = "Rebuild the bridge so the stranded residents can return from camp." },
	},
	Tools = {
		{ Name = "Starter siphon", Power = 2, Cost = 0 },
		{ Name = "Copper siphon", Power = 4, Cost = 60 },
		{ Name = "Prism siphon", Power = 7, Cost = 180 },
		{ Name = "Rift siphon", Power = 12, Cost = 540 },
	},
	Bags = {
		{ Name = "Pocket tank", Capacity = 20, Cost = 0 },
		{ Name = "Field tank", Capacity = 40, Cost = 90 },
		{ Name = "Prism tank", Capacity = 75, Cost = 270 },
		{ Name = "Rift tank", Capacity = 120, Cost = 810 },
	},
})
