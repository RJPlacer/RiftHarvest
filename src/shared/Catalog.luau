--!strict
local Catalog = {
	Version = 1,
	Capacity = 60,
	Races = {
		Elf = {
			Health = 90,
			Speed = 18,
			Power = 18,
			Mana = 120,
			Strength = 8,
			Agility = 14,
			Intellect = 12,
			Vitality = 9,
			Homeland = "Elderweald",
			Ability = "Verdant Renewal",
		},
		Dwarf = {
			Health = 130,
			Speed = 14,
			Power = 22,
			Mana = 70,
			Strength = 14,
			Agility = 7,
			Intellect = 8,
			Vitality = 13,
			Homeland = "Stonewake",
			Ability = "Stoneguard",
		},
	},
	Items = { Nature_Common = true, Earth_Common = true, Void_Rare = true },
	AttackRange = 10,
	InteractionRange = 12,
	AttackCooldown = 0.65,
	AbilityCooldown = 12,
	NodeCooldown = 20,
	RiftCost = 3,
}
return table.freeze(Catalog)
