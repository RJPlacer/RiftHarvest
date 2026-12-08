--!strict
local Profile = {}
local version = 9
Profile.GatherThresholds = table.freeze({ 50, 150 })
Profile.GatherXP = 5
local gatherProfessions: { [string]: string } = { Ore = "Mining", Wood = "Woodcutting", Herb = "Botany" }
Profile.GatherProfessions = table.freeze(gatherProfessions)
Profile.CookThresholds = table.freeze({ 30, 80 })
Profile.BlacksmithThresholds = table.freeze({ 30, 70 })
Profile.HerbalistThresholds = table.freeze({ 20 })
Profile.FarmerBonusXP = 30
type Item = {
	Name: string,
	Kind: string,
	Quality: string,
	Description: string,
	Element: string?,
	Purity: number?,
	Energy: number?,
	Corruption: number?,
	Slot: string?,
	WeaponStyle: string?,
	ShieldCompatible: boolean?,
	Power: number?,
	Defense: number?,
	Resistance: number?,
	ArmorStyle: string?,
	ArmorAffinity: { Races: { [string]: boolean }, Defense: number?, Resistance: number? }?,
	RainExposure: number?,
	ManaRecovery: number?,
	Unique: boolean?,
	Bound: boolean?,
	Ancestry: string?,
	Role: string?,
	Mining: { Tool: string, Rank: number }?,
	Meal: { Hunger: number, Health: number, Warmth: number?, Mana: number? }?,
}
type Recipe = {
	Item: string,
	Cost: { [string]: number },
	Station: string?,
	CookXP: number?,
	CookRank: number?,
	BlacksmithRank: number?,
	HerbalistRank: number?,
	Upgrades: string?,
	Smelting: boolean?,
}
local items: { [string]: Item } = {
	Nature_Common = {
		Name = "Nature Mana Stone",
		Kind = "Mana Stone",
		Element = "Nature",
		Quality = "Common",
		Purity = 70,
		Energy = 10,
		Corruption = 4,
		Description = "Offer at a rift or refine at a forge.",
	},
	Earth_Common = {
		Name = "Earth Mana Stone",
		Kind = "Mana Stone",
		Element = "Earth",
		Quality = "Common",
		Purity = 70,
		Energy = 10,
		Corruption = 4,
		Description = "Offer at a rift or refine at a forge.",
	},
	Void_Rare = {
		Name = "Void Mana Stone",
		Kind = "Mana Stone",
		Element = "Void",
		Quality = "Rare",
		Purity = 82,
		Energy = 30,
		Corruption = 18,
		Description = "A crystal left by a rift guardian.",
	},
	RiftCore = {
		Name = "Awakened Rift Core",
		Kind = "Rift Core",
		Element = "Void",
		Quality = "Rare",
		Purity = 85,
		Energy = 45,
		Corruption = 12,
		Description = "Proof that you survived the First Fracture.",
	},
	Essence = {
		Name = "Refined Essence",
		Kind = "Raw Essence",
		Quality = "Uncommon",
		Energy = 15,
		Description = "Concentrated energy for forging.",
	},
	RiftHide = {
		Name = "Rift Hide",
		Kind = "Resource",
		Quality = "Common",
		Description = "Salvaged material for crafting.",
	},
	Iron = {
		Name = "Iron Ore",
		Kind = "Resource",
		Quality = "Common",
		Description = "Raw ore from local rock seams. Smelt one ore into one Iron Ingot at a forge before crafting equipment.",
	},
	IronIngot = {
		Name = "Iron Ingot",
		Kind = "Resource",
		Quality = "Common",
		Description = "Refined iron for equipment and tools. Smelt Iron Ore at any forge; smelting grants no Blacksmith XP.",
	},
	MithrilOre = {
		Name = "Mithril Ore",
		Kind = "Resource",
		Quality = "Rare",
		Mining = { Tool = "TemperedMiningPick", Rank = 1 },
		Description = "Found in Irondeep's Lower Gallery. Requires Apprentice Mining and an equipped Tempered Mining Pick. Each seam yields one ore. Smelt it at a forge.",
	},
	MithrilIngot = {
		Name = "Mithril Ingot",
		Kind = "Resource",
		Quality = "Rare",
		Description = "Refined Mithril for a Mithril Ward Coat.",
	},
	Herbs = {
		Name = "Wayleaf",
		Kind = "Resource",
		Quality = "Common",
		Description = "A hardy herb that grows near old camps.",
	},
	Ration = {
		Name = "Trail Ration",
		Kind = "Food",
		Quality = "Common",
		Description = "Restores 40 hunger and 8 health.",
		Meal = { Hunger = 40, Health = 8 },
	},
	Tonic = {
		Name = "Wayleaf Tonic",
		Kind = "Food",
		Quality = "Common",
		Description = "Restores health and mana.",
	},
	IronBlade = {
		Name = "Iron Blade",
		ShieldCompatible = true,
		Kind = "Weapon",
		Quality = "Uncommon",
		Slot = "Weapon",
		Power = 5,
		Unique = true,
		Description = "Adds physical damage.",
	},
	HardenedBlade = {
		Name = "Hardened Blade",
		ShieldCompatible = true,
		Kind = "Weapon",
		Quality = "Rare",
		Slot = "Weapon",
		Power = 9,
		Unique = true,
		Description = "An essence-forged improvement to the Iron Blade.",
	},
	GrimhornBattleaxe = {
		Name = "Grimhorn Battleaxe",
		Kind = "Weapon",
		Quality = "Rare",
		Slot = "Weapon",
		WeaponStyle = "Battleaxe",
		Role = "Warrior",
		Ancestry = "Barbarian",
		Power = 8,
		Unique = true,
		Description = "Heavy two-handed axe. Adds 8 physical power. Cannot pair with a shield.",
	},
	IronHatchet = {
		Name = "Iron War Axe",
		Kind = "Weapon",
		Quality = "Uncommon",
		Slot = "Weapon",
		WeaponStyle = "Hatchet",
		ShieldCompatible = true,
		Role = "Warrior",
		Power = 5,
		Unique = true,
		Description = "One-handed axe. Adds 5 physical power. Compatible with shields.",
	},
	RoundShield = {
		Name = "Ironbound Round Shield",
		Kind = "Armor",
		Quality = "Uncommon",
		Slot = "Offhand",
		Role = "Warrior",
		Unique = true,
		Description = "Equip with a crafted one-handed sword or war axe. G raises a short guard reducing physical damage by 80% after defense; replaces timed parry.",
	},
	WardCoat = {
		Name = "Ward Coat",
		Kind = "Armor",
		Quality = "Uncommon",
		Slot = "Armor",
		Defense = 4,
		Unique = true,
		Description = "Reduces incoming damage.",
	},
	BriarInlay = {
		Name = "Briar Inlay",
		Kind = "Armor Inlay",
		Quality = "Uncommon",
		Element = "Nature / Earth",
		Description = "A stable inlay for a Briar Ward Coat.",
	},
	GloamInlay = {
		Name = "Gloam Inlay",
		Kind = "Armor Inlay",
		Quality = "Uncommon",
		Element = "Crimson / Void",
		Description = "A concentrated inlay for a Gloam Ward Coat. The finished coat slows natural mana recovery.",
	},
	BriarWardCoat = {
		Name = "Briar Ward Coat",
		Kind = "Armor",
		Quality = "Rare",
		Slot = "Armor",
		Defense = 6,
		Unique = true,
		ArmorStyle = "Briar",
		ArmorAffinity = { Races = { Elf = true, Dwarf = true, Barbarian = true }, Defense = 1 },
		RainExposure = 0.65,
		Description = "6 Defense and 35% slower soaking in rain. Elves, Dwarves, and Barbarians gain 1 extra Defense.",
	},
	GloamWardCoat = {
		Name = "Gloam Ward Coat",
		Kind = "Armor",
		Quality = "Rare",
		Slot = "Armor",
		Defense = 4,
		Resistance = 5,
		Unique = true,
		ArmorStyle = "Gloam",
		ArmorAffinity = { Races = { Vampire = true, Ghoul = true }, Resistance = 2 },
		ManaRecovery = 0.75,
		Description = "4 Defense and 5 Resistance. Vampires and Ghouls gain 2 extra Resistance. Natural mana recovery falls to 3 per second.",
	},
	MithrilWardCoat = {
		Name = "Mithril Ward Coat",
		Kind = "Armor",
		Quality = "Rare",
		Slot = "Armor",
		Defense = 5,
		Resistance = 3,
		Unique = true,
		ArmorStyle = "Mithril",
		Description = "5 Defense and 3 Resistance. A silver blue coat lined with Irondeep Mithril.",
	},
	GathererKit = {
		Name = "Starter Gatherer Kit",
		Kind = "Tool",
		Quality = "Common",
		Slot = "Tool",
		Unique = true,
		Bound = true,
		Description = "Bound starter hatchet, pick and herb knife. Equip to chop trees, mine ore, cut herbs and extract mana crystals. Uses no pack capacity.",
	},
	MiningPick = {
		Name = "Mining Pick",
		Kind = "Tool",
		Quality = "Uncommon",
		Slot = "Tool",
		Unique = true,
		Description = "An improved mining tool. Mine two iron ore per deposit; also extracts mana crystals. Switch to the Gatherer Kit for trees and herbs.",
	},
	ForesterHatchet = {
		Name = "Forester Hatchet",
		Kind = "Tool",
		Quality = "Uncommon",
		Slot = "Tool",
		Unique = true,
		Description = "Equip to harvest 3 Riverwood before Woodcutting mastery bonuses. For trees only.",
	},
	HerbalistKnife = {
		Name = "Herbalist Knife",
		Kind = "Tool",
		Quality = "Uncommon",
		Slot = "Tool",
		Unique = true,
		Description = "Equip to harvest 3 herbs before Botany mastery bonuses. For herbs only.",
	},
	TemperedMiningPick = {
		Name = "Tempered Mining Pick",
		Kind = "Tool",
		Quality = "Rare",
		Slot = "Tool",
		Unique = true,
		Description = "Equip to mine 3 ore before Mining mastery bonuses. Also extracts one mana crystal; crystals grant no gathering XP.",
	},
	HighlandSeed = {
		Name = "Highland Oat Seed",
		Kind = "Seed",
		Quality = "Common",
		Description = "Plant at the Grimhorn terraces.",
		Bound = true,
	},
	HighlandOats = {
		Name = "Highland Oats",
		Kind = "Resource",
		Quality = "Common",
		Description = "Bring two handfuls to the clan hearth for porridge.",
	},
	OatPorridge = {
		Name = "Highland Porridge",
		Kind = "Food",
		Quality = "Common",
		Description = "Restores 55 hunger and 8 health.",
		Meal = { Hunger = 55, Health = 8 },
	},
	Storm_Common = {
		Name = "Storm Mana Stone",
		Kind = "Mana Stone",
		Element = "Storm",
		Quality = "Common",
		Purity = 68,
		Energy = 12,
		Corruption = 8,
		Description = "Harvested from the guarded Storm Scar in Grimhorn.",
	},
	MagnetismEssence = {
		Name = "Magnetism Essence",
		Kind = "Raw Essence",
		Element = "Earth / Storm",
		Quality = "Uncommon",
		Purity = 69,
		Energy = 18,
		Corruption = 6,
		Description = "A stable Earth and Storm fusion used to enhance a Grimhorn Stormstaff.",
	},
	GrowthEssence = {
		Name = "Growth Essence",
		Kind = "Raw Essence",
		Element = "Growth",
		Quality = "Uncommon",
		Purity = 70,
		Energy = 15,
		Corruption = 0,
		Description = "Stable Nature and Earth fusion. Enriches one crop before watering.",
	},
	SylvarisRecurve = {
		Name = "Silverleaf Recurve",
		Kind = "Weapon",
		Quality = "Uncommon",
		Slot = "Weapon",
		Unique = true,
		Role = "Archer",
		Ancestry = "Elf",
		Power = 5,
		Description = "An Archer bow. Elves gain an additional 3 physical power.",
	},
	IrondeepEdge = {
		Name = "Irondeep Runeblade",
		ShieldCompatible = true,
		Kind = "Weapon",
		Quality = "Uncommon",
		Slot = "Weapon",
		Unique = true,
		Role = "Warrior",
		Ancestry = "Dwarf",
		Power = 5,
		Description = "A Warrior blade. Dwarves gain an additional 3 physical power.",
	},
	GrimhornFocus = {
		Name = "Grimhorn Stormstaff",
		Kind = "Weapon",
		Quality = "Uncommon",
		Slot = "Weapon",
		Unique = true,
		Role = "Mage",
		Ancestry = "Barbarian",
		Power = 5,
		Description = "A Mage staff. Barbarians gain an additional 3 magic power.",
	},
	MagnetizedStormstaff = {
		Name = "Magnetized Stormstaff",
		Kind = "Weapon",
		Quality = "Rare",
		Element = "Earth / Storm",
		Slot = "Weapon",
		Unique = true,
		Role = "Mage",
		Ancestry = "Barbarian",
		Power = 8,
		Description = "A Mage focus with 8 magic power. Barbarians retain their 3-point ancestral bonus.",
	},
	DawnboundCrozier = {
		Name = "Dawnbound Crozier",
		Kind = "Weapon",
		Quality = "Uncommon",
		Slot = "Weapon",
		Unique = true,
		Role = "Cleric",
		Power = 5,
		Description = "A Cleric focus that adds 5 magic power and retains your ancestry's design and affinity.",
	},
	GloamsteelDirk = {
		Name = "Gloamsteel Dirk",
		Kind = "Weapon",
		Quality = "Uncommon",
		Slot = "Weapon",
		Unique = true,
		Role = "Assassin",
		Power = 5,
		Description = "An Assassin blade. Adds 5 physical power and keeps your ancestry's design and affinity.",
	},
	Riverwood = {
		Name = "Riverwood",
		Kind = "Resource",
		Quality = "Common",
		Description = "Dry branches for rods and camping kits.",
	},
	FishingRod = {
		Name = "Riverwood Rod",
		Kind = "Tool",
		Quality = "Common",
		Slot = "Tool",
		Unique = true,
		Description = "Equip to fish from the Grimhorn river dock.",
	},
	HighlandTrout = {
		Name = "Highland Trout",
		Kind = "Ingredient",
		Quality = "Common",
		Description = "Cook at a hearth or campfire.",
	},
	RiverPerch = {
		Name = "Copperfin Perch",
		Kind = "Ingredient",
		Quality = "Uncommon",
		Description = "An uncommon Grimhorn river catch.",
	},
	GrilledFish = {
		Name = "Grilled River Fish",
		Kind = "Food",
		Quality = "Common",
		Description = "Restores 48 hunger and 8 health.",
		Meal = { Hunger = 48, Health = 8 },
	},
	CampKit = {
		Name = "Trail Camp Kit",
		Kind = "Tool",
		Quality = "Common",
		Description = "Set up a temporary camp at the Grimhorn riverside clearing.",
	},
	Venison = {
		Name = "Highland Venison",
		Kind = "Ingredient",
		Quality = "Common",
		Description = "Gathered from a hunted deer. Grill it at a hearth or campfire.",
	},
	DeerHide = {
		Name = "Highland Deer Hide",
		Kind = "Resource",
		Quality = "Common",
		Description = "A hunter's material for leatherwork and saddle making.",
	},
	TrailSaddle = {
		Name = "Trail Saddle",
		Kind = "Tool",
		Quality = "Uncommon",
		Unique = true,
		Description = "Fit once at the Grimhorn stable to acquire a trail ram.",
	},
	GrilledVenison = {
		Name = "Grilled Venison",
		Kind = "Food",
		Quality = "Common",
		Description = "Restores 60 hunger and 8 health.",
		Meal = { Hunger = 60, Health = 8 },
	},
	CopperfinChowder = {
		Name = "Copperfin Chowder",
		Kind = "Food",
		Quality = "Uncommon",
		Description = "Restores 70 hunger and 12 health. Keeps you dry in rain for 60 seconds.",
		Meal = { Hunger = 70, Health = 12, Warmth = 60 },
	},
	WayleafStew = {
		Name = "Wayleaf Venison Stew",
		Kind = "Food",
		Quality = "Uncommon",
		Description = "Restores 85 hunger and 25 health.",
		Meal = { Hunger = 85, Health = 25 },
	},
	Crimson_Common = {
		Name = "Crimson Mana Stone",
		Kind = "Mana Stone",
		Element = "Crimson",
		Quality = "Common",
		Purity = 68,
		Energy = 12,
		Corruption = 8,
		Description = "Harvested in Nocthar Vault. Combine with Void at a veil still.",
	},
	Void_Common = {
		Name = "Void Mana Stone",
		Kind = "Mana Stone",
		Element = "Void",
		Quality = "Common",
		Purity = 62,
		Energy = 12,
		Corruption = 16,
		Description = "Harvested beneath the marsh ruins. Combine with Crimson at a veil still.",
	},
	Nightleaf = {
		Name = "Nightleaf",
		Kind = "Herb",
		Quality = "Common",
		Description = "A dark red herb from the Nocthar orchard.",
	},
	Bogreed = {
		Name = "Silver Bogreed",
		Kind = "Herb",
		Quality = "Common",
		Description = "A marsh reed used to make Veil Tonic.",
	},
	WayleafRemedy = {
		Name = "Wayleaf Remedy",
		Kind = "Food",
		Quality = "Uncommon",
		Description = "Restores 35 health without restoring hunger.",
		Meal = { Hunger = 0, Health = 35 },
	},
	NightleafElixir = {
		Name = "Nightleaf Elixir",
		Kind = "Food",
		Quality = "Uncommon",
		Description = "Restores 45 mana without clearing existing magical backlash.",
		Meal = { Hunger = 0, Health = 0, Mana = 45 },
	},
	VeilTonic = {
		Name = "Veil Tonic",
		Kind = "Food",
		Quality = "Uncommon",
		Description = "Clears magical backlash and protects against marsh miasma for 50 seconds.",
	},
	AbyssalBlood = {
		Name = "Abyssal Blood",
		Kind = "Food",
		Element = "Crimson / Void",
		Quality = "Uncommon",
		Purity = 65,
		Energy = 30,
		Corruption = 24,
		Description = "Restores 30 mana. Backlash stops natural mana recovery for 12 seconds.",
	},
}
Profile.Items = table.freeze(items)
local recipes: { [string]: Recipe } = {
	SmeltIron = { Item = "IronIngot", Cost = { Iron = 1 }, Smelting = true },
	SmeltMithril = { Item = "MithrilIngot", Cost = { MithrilOre = 1 }, Smelting = true },
	MithrilWardCoat = {
		Item = "MithrilWardCoat",
		Cost = { WardCoat = 1, MithrilIngot = 2 },
		BlacksmithRank = 2,
		Upgrades = "WardCoat",
	},
	ForesterHatchet = {
		Item = "ForesterHatchet",
		Cost = { IronIngot = 2, Riverwood = 2 },
		BlacksmithRank = 1,
	},
	HerbalistKnife = { Item = "HerbalistKnife", Cost = { IronIngot = 1, Riverwood = 1 }, BlacksmithRank = 1 },
	TemperedMiningPick = {
		Item = "TemperedMiningPick",
		Cost = { MiningPick = 1, IronIngot = 2, Riverwood = 1 },
		BlacksmithRank = 2,
		Upgrades = "MiningPick",
	},
	RefineNature = { Item = "Essence", Cost = { Nature_Common = 2 } },
	RefineEarth = { Item = "Essence", Cost = { Earth_Common = 2 } },
	IronBlade = { Item = "IronBlade", Cost = { IronIngot = 2, RiftHide = 1 } },
	HardenedBlade = { Item = "HardenedBlade", Cost = { IronBlade = 1, Essence = 1 } },
	WardCoat = { Item = "WardCoat", Cost = { RiftHide = 2, IronIngot = 1 } },
	GrimhornBattleaxe = {
		Item = "GrimhornBattleaxe",
		Cost = { IronIngot = 3, Riverwood = 2, Earth_Common = 1 },
		BlacksmithRank = 1,
	},
	IronHatchet = { Item = "IronHatchet", Cost = { IronIngot = 2, Riverwood = 1 } },
	RoundShield = { Item = "RoundShield", Cost = { IronIngot = 1, Riverwood = 3, RiftHide = 1 } },
	BriarWardCoat = {
		Item = "BriarWardCoat",
		Cost = { WardCoat = 1, BriarInlay = 1 },
		BlacksmithRank = 1,
		Upgrades = "WardCoat",
	},
	GloamWardCoat = {
		Item = "GloamWardCoat",
		Cost = { WardCoat = 1, GloamInlay = 1 },
		BlacksmithRank = 2,
		Upgrades = "WardCoat",
	},
	MiningPick = { Item = "MiningPick", Cost = { IronIngot = 2 } },
	Tonic = { Item = "Tonic", Cost = { Herbs = 2 } },
	Ration = { Item = "Ration", Cost = { Herbs = 1 } },
	Porridge = { Item = "OatPorridge", Cost = { HighlandOats = 2 }, Station = "Hearth", CookXP = 10 },
	Growth = { Item = "GrowthEssence", Cost = { Nature_Common = 1, Earth_Common = 1 }, Station = "Refinery" },
	Magnetism = {
		Item = "MagnetismEssence",
		Cost = { Earth_Common = 1, Storm_Common = 1 },
		Station = "Refinery",
	},
	MagnetizedStormstaff = {
		Item = "MagnetizedStormstaff",
		Cost = { GrimhornFocus = 1, MagnetismEssence = 1, IronIngot = 1 },
		BlacksmithRank = 2,
		Upgrades = "GrimhornFocus",
	},
	BriarInlay = {
		Item = "BriarInlay",
		Cost = { GrowthEssence = 1, IronIngot = 1 },
		Station = "Refinery",
		BlacksmithRank = 1,
	},
	GloamInlay = {
		Item = "GloamInlay",
		Cost = { Crimson_Common = 1, Void_Common = 1, Essence = 1 },
		Station = "VeilStill",
		HerbalistRank = 1,
	},
	SylvarisRecurve = { Item = "SylvarisRecurve", Cost = { IronIngot = 1, Nature_Common = 1, RiftHide = 1 } },
	IrondeepEdge = { Item = "IrondeepEdge", Cost = { IronIngot = 2, Earth_Common = 1 } },
	GrimhornFocus = { Item = "GrimhornFocus", Cost = { IronIngot = 1, Earth_Common = 1, RiftHide = 1 } },
	DawnboundCrozier = { Item = "DawnboundCrozier", Cost = { IronIngot = 2, Essence = 1 } },
	GloamsteelDirk = { Item = "GloamsteelDirk", Cost = { IronIngot = 1, Essence = 1, RiftHide = 1 } },
	FishingRod = { Item = "FishingRod", Cost = { Riverwood = 2 }, Station = "Hearth" },
	CampKit = { Item = "CampKit", Cost = { Riverwood = 3 }, Station = "Hearth" },
	GrilledTrout = { Item = "GrilledFish", Cost = { HighlandTrout = 1 }, Station = "Hearth", CookXP = 10 },
	GrilledPerch = { Item = "GrilledFish", Cost = { RiverPerch = 1 }, Station = "Hearth", CookXP = 10 },
	GrillVenison = { Item = "GrilledVenison", Cost = { Venison = 1 }, Station = "Hearth", CookXP = 10 },
	CopperfinChowder = {
		Item = "CopperfinChowder",
		Cost = { RiverPerch = 1, HighlandOats = 1 },
		Station = "Hearth",
		CookXP = 15,
		CookRank = 1,
	},
	WayleafStew = {
		Item = "WayleafStew",
		Cost = { Venison = 1, Herbs = 1, HighlandOats = 1 },
		Station = "Hearth",
		CookXP = 20,
		CookRank = 2,
	},
	TrailSaddle = { Item = "TrailSaddle", Cost = { DeerHide = 1, Riverwood = 2 } },
	WayleafRemedy = { Item = "WayleafRemedy", Cost = { Herbs = 2, Bogreed = 1 }, Station = "VeilStill" },
	NightleafElixir = {
		Item = "NightleafElixir",
		Cost = { Nightleaf = 2, Essence = 1 },
		Station = "VeilStill",
		HerbalistRank = 1,
	},
	VeilTonic = { Item = "VeilTonic", Cost = { Nightleaf = 1, Bogreed = 1 }, Station = "VeilStill" },
	AbyssalBlood = {
		Item = "AbyssalBlood",
		Cost = { Crimson_Common = 1, Void_Common = 1 },
		Station = "VeilStill",
	},
}
Profile.Recipes = table.freeze(recipes)
Profile.CookingRecipes = table.freeze({
	"Porridge",
	"GrilledTrout",
	"GrilledPerch",
	"GrillVenison",
	"CopperfinChowder",
	"WayleafStew",
})
local styles: { [string]: boolean } = { Ash = true, Moss = true, Copper = true }
local roles: { [string]: boolean } =
	{ Warrior = true, Archer = true, Mage = true, Cleric = true, Assassin = true }
Profile.Styles = table.freeze(styles)
Profile.Roles = table.freeze(roles)
local races: { [string]: boolean } =
	{ Elf = true, Dwarf = true, Barbarian = true, Vampire = true, Ghoul = true }
export type Wildlands = {
	MiningXP: number,
	WoodcuttingXP: number,
	BotanyXP: number,
	FarmerXP: number,
	CookXP: number,
	FishingXP: number,
	GoatTrust: number,
	HunterXP: number,
	TrailRam: boolean,
	NoctharQuest: number,
	MarshQuest: number,
	HerbalXP: number,
	AbyssKnown: boolean,
	Ridge: boolean,
	GrowthKnown: boolean,
	Planted: boolean,
	WateredAt: number,
	Enriched: boolean,
}
export type ClanCommission = {
	Speaker: string,
	Title: string,
	Request: string,
	Item: string?,
	Amount: number,
	Coins: number,
	XP: number,
}
local commissions: { [string]: ClanCommission } = {
	ClanHrothgar = {
		Speaker = "Hrothgar",
		Title = "The Old Watch",
		Request = "Visit the Old Watch cairn in the southern Highlands and examine its inscription. Return with your report.",
		Amount = 0,
		Coins = 8,
		XP = 45,
	},
	ClanBrenna = {
		Speaker = "Brenna",
		Title = "Iron for the Clan",
		Request = "Bring three Iron Ingots for repairs to the clan's equipment.",
		Item = "IronIngot",
		Amount = 3,
		Coins = 12,
		XP = 40,
	},
	ClanEirik = {
		Speaker = "Eirik",
		Title = "The Fractured Earth",
		Request = "Deliver two common Earth Mana Stones. The infested ridge is guarded; prepare before you venture there.",
		Item = "Earth_Common",
		Amount = 2,
		Coins = 10,
		XP = 40,
	},
	ClanSigrid = {
		Speaker = "Sigrid",
		Title = "A Meal for the Watch",
		Request = "Bring one Grilled River Fish for the evening watch.",
		Item = "GrilledFish",
		Amount = 1,
		Coins = 6,
		XP = 25,
	},
	ClanAstrid = {
		Speaker = "Astrid",
		Title = "Winter Provisions",
		Request = "Deliver four Highland Oats to replenish the barn.",
		Item = "HighlandOats",
		Amount = 4,
		Coins = 8,
		XP = 35,
	},
	ClanTorvald = {
		Speaker = "Torvald",
		Title = "Trail Harness Repairs",
		Request = "Bring two Highland Deer Hides to repair the trail ram harnesses.",
		Item = "DeerHide",
		Amount = 2,
		Coins = 10,
		XP = 35,
	},
	ClanRuna = {
		Speaker = "Runa",
		Title = "Herbs for the Herd",
		Request = "Collect three Wayleaf for the goat keeper's supplies.",
		Item = "Herbs",
		Amount = 3,
		Coins = 6,
		XP = 25,
	},
}
for _, quest in commissions do
	table.freeze(quest)
end
Profile.ClanQuests = table.freeze(commissions)
Profile.ClanQuestOrder = table.freeze({
	"ClanHrothgar",
	"ClanBrenna",
	"ClanEirik",
	"ClanSigrid",
	"ClanAstrid",
	"ClanTorvald",
	"ClanRuna",
})
export type Data = {
	Version: number,
	Race: string,
	Role: string,
	XP: number,
	RiftWins: number,
	Inventory: { [string]: number },
	Equipment: { [string]: string? },
	Appearance: string,
	Arrived: boolean,
	ForgeXP: number,
	RoleXP: number,
	Currency: number,
	Quest: number,
	Quiet: boolean,
	Wildlands: Wildlands,
	ClanQuestProgress: { [string]: number },
}
function Profile.new(): Data
	return {
		Version = version,
		Race = "",
		Role = "",
		XP = 0,
		RiftWins = 0,
		Inventory = {},
		Equipment = {},
		Appearance = "Ash",
		Arrived = false,
		ForgeXP = 0,
		RoleXP = 0,
		Currency = 0,
		Quest = 0,
		Quiet = false,
		ClanQuestProgress = {},
		Wildlands = {
			MiningXP = 0,
			WoodcuttingXP = 0,
			BotanyXP = 0,
			FarmerXP = 0,
			CookXP = 0,
			FishingXP = 0,
			GoatTrust = 0,
			HunterXP = 0,
			TrailRam = false,
			NoctharQuest = 0,
			MarshQuest = 0,
			HerbalXP = 0,
			AbyssKnown = false,
			Ridge = false,
			GrowthKnown = false,
			Planted = false,
			WateredAt = 0,
			Enriched = false,
		},
	}
end
local function validCount(n: any, maximum: number): boolean
	return type(n) == "number" and n >= 0 and n <= maximum and n % 1 == 0
end
function Profile.decode(raw: any): Data?
	if type(raw) ~= "table" or not validCount(raw.Version, version) or raw.Version < 1 then
		return nil
	end
	if raw.Race ~= "" and (type(raw.Race) ~= "string" or not races[raw.Race]) then
		return nil
	end
	if raw.Role ~= "" and not (type(raw.Role) == "string" and Profile.Roles[raw.Role]) then
		return nil
	end
	local out = Profile.new()
	out.Race, out.Role = raw.Race, raw.Role
	if raw.Version == 1 then
		out.Arrived = out.Race ~= ""
		if not out.Arrived then
			out.Role = ""
		end
	else
		if
			type(raw.Arrived) ~= "boolean"
			or type(raw.Quiet) ~= "boolean"
			or type(raw.Appearance) ~= "string"
			or not Profile.Styles[raw.Appearance]
		then
			return nil
		end
		for _, key in { "ForgeXP", "RoleXP", "Currency", "Quest" } do
			if not validCount(raw[key], 100000000) then
				return nil
			end
		end
		out.Arrived, out.Quiet, out.Appearance = raw.Arrived, raw.Quiet, raw.Appearance
		out.ForgeXP, out.RoleXP, out.Currency, out.Quest = raw.ForgeXP, raw.RoleXP, raw.Currency, raw.Quest
	end
	for _, key in { "XP", "RiftWins" } do
		local n = raw[key]
		if type(n) ~= "number" or n ~= n or n < 0 or n > 100000000 or n % 1 ~= 0 then
			return nil
		end
	end
	out.XP, out.RiftWins = raw.XP, raw.RiftWins
	if type(raw.Inventory) ~= "table" then
		return nil
	end
	for key, amount in raw.Inventory do
		local item = if type(key) == "string" then Profile.Items[key] else nil
		if not item then
			return nil
		end
		if not validCount(amount, if item.Unique then 1 else 60) then
			return nil
		end
		out.Inventory[key] = amount
	end
	if Profile.count(out) > 60 then
		return nil
	end
	if raw.Version >= 2 then
		if type(raw.Equipment) ~= "table" then
			return nil
		end
		for slot, id in raw.Equipment do
			local item = if type(id) == "string" then Profile.Items[id] else nil
			if not item or item.Slot ~= slot or (out.Inventory[id] or 0) < 1 then
				return nil
			end
			out.Equipment[slot] = id
		end
	end
	if out.Equipment.Offhand and not Profile.shield(out) then
		return nil
	end
	if raw.Version >= 3 then
		local data = raw.Wildlands
		if
			type(data) ~= "table"
			or not validCount(data.FarmerXP, 100000000)
			or (raw.Version >= 4 and not validCount(data.FishingXP, 100000000))
			or (raw.Version >= 4 and not validCount(data.GoatTrust, 3))
			or (raw.Version >= 5 and (not validCount(data.HunterXP, 100000000) or type(data.TrailRam) ~= "boolean"))
			or (raw.Version >= 6 and (not validCount(data.NoctharQuest, 2) or not validCount(
				data.MarshQuest,
				2
			) or not validCount(data.HerbalXP, 100000000) or type(data.AbyssKnown) ~= "boolean"))
			or (raw.Version >= 7 and not validCount(data.CookXP, 100000000))
			or (raw.Version >= 8 and (not validCount(data.MiningXP, 100000000) or not validCount(
				data.WoodcuttingXP,
				100000000
			) or not validCount(data.BotanyXP, 100000000)))
			or not validCount(data.WateredAt, 253402300799)
			or type(data.Ridge) ~= "boolean"
			or type(data.GrowthKnown) ~= "boolean"
			or type(data.Planted) ~= "boolean"
			or type(data.Enriched) ~= "boolean"
			or (not data.Planted and (data.WateredAt ~= 0 or data.Enriched))
		then
			return nil
		end
		out.Wildlands = {
			MiningXP = if raw.Version >= 8 then data.MiningXP else 0,
			WoodcuttingXP = if raw.Version >= 8 then data.WoodcuttingXP else 0,
			BotanyXP = if raw.Version >= 8 then data.BotanyXP else 0,
			FarmerXP = data.FarmerXP,
			CookXP = if raw.Version >= 7 then data.CookXP else 0,
			FishingXP = if raw.Version >= 4 then data.FishingXP else 0,
			GoatTrust = if raw.Version >= 4 then data.GoatTrust else 0,
			HunterXP = if raw.Version >= 5 then data.HunterXP else 0,
			TrailRam = raw.Version >= 5 and data.TrailRam,
			NoctharQuest = if raw.Version >= 6 then data.NoctharQuest else 0,
			MarshQuest = if raw.Version >= 6 then data.MarshQuest else 0,
			HerbalXP = if raw.Version >= 6 then data.HerbalXP else 0,
			AbyssKnown = raw.Version >= 6 and data.AbyssKnown,
			Ridge = data.Ridge,
			GrowthKnown = data.GrowthKnown,
			Planted = data.Planted,
			WateredAt = data.WateredAt,
			Enriched = data.Enriched,
		}
	end
	-- Version 8 and earlier migrate to an empty commission ledger.
	if raw.Version >= 9 then
		if type(raw.ClanQuestProgress) ~= "table" then
			return nil
		end
		for id, stage in raw.ClanQuestProgress do
			if type(id) ~= "string" or not commissions[id] or not validCount(stage, 2) then
				return nil
			end
			if stage > 0 then
				out.ClanQuestProgress[id] = stage
			end
		end
	end
	return out
end
function Profile.harvestDeer(data: Data): boolean
	if Profile.count(data) > 58 then
		return false
	end
	Profile.add(data, "Venison", 1)
	Profile.add(data, "DeerHide", 1)
	data.Wildlands.HunterXP = math.min(100000000, data.Wildlands.HunterXP + 10)
	return true
end
function Profile.regionalQuest(data: Data, region: string): string
	if region ~= "Nocthar" and region ~= "Marsh" then
		return "Unknown"
	end
	local nocthar = region == "Nocthar"
	local w = data.Wildlands
	local progress = if nocthar then w.NoctharQuest else w.MarshQuest
	if progress == 0 then
		if nocthar then
			w.NoctharQuest = 1
		else
			w.MarshQuest = 1
		end
		return "Started"
	elseif progress == 2 then
		return "Complete"
	end
	if not Profile.remove(data, if nocthar then "Crimson_Common" else "Void_Common", 1) then
		return "NeedsStone"
	end
	if nocthar then
		w.NoctharQuest = 2
	else
		w.MarshQuest = 2
	end
	data.XP = math.min(100000000, data.XP + 50)
	data.Currency = math.min(100000000, data.Currency + 6)
	return "Reward"
end
function Profile.fitSaddle(data: Data): boolean
	if data.Wildlands.TrailRam or not Profile.remove(data, "TrailSaddle", 1) then
		return false
	end
	data.Wildlands.TrailRam = true
	return true
end
function Profile.count(data: Data): number
	local count = 0
	for id, amount in data.Inventory do
		-- A bound utility kit is not part of the ordinary carrying limit.
		if id ~= "GathererKit" then
			count += amount
		end
	end
	return count
end
function Profile.add(data: Data, item: string, amount: number): boolean
	local definition = Profile.Items[item]
	if not definition or (definition.Unique and (data.Inventory[item] or 0) + amount > 1) then
		return false
	end
	if
		amount ~= amount
		or amount % 1 ~= 0
		or amount < 1
		or amount > 60
		or Profile.count(data) + (if item == "GathererKit" then 0 else amount) > 60
	then
		return false
	end
	data.Inventory[item] = (data.Inventory[item] or 0) + amount
	return true
end
function Profile.ensureGathererKit(data: Data): boolean
	if not data.Arrived or (data.Inventory.GathererKit or 0) > 0 then
		return false
	end
	if not Profile.add(data, "GathererKit", 1) then
		return false
	end
	-- Never replace an existing fishing rod or upgraded pick.
	if not data.Equipment.Tool then
		data.Equipment.Tool = "GathererKit"
	end
	return true
end

-- Ore, trees and herb plants advance gathering mastery.
local function gatherXP(data: Data, kind: string): number
	return if kind == "Ore"
		then data.Wildlands.MiningXP
		elseif kind == "Wood" then data.Wildlands.WoodcuttingXP
		elseif kind == "Herb" then data.Wildlands.BotanyXP
		else 0
end
function Profile.awardGatherXP(data: Data, kind: string): string?
	local profession = Profile.GatherProfessions[kind]
	local xp = math.min(100000000, gatherXP(data, kind) + Profile.GatherXP)
	if kind == "Ore" then
		data.Wildlands.MiningXP = xp
	elseif kind == "Wood" then
		data.Wildlands.WoodcuttingXP = xp
	elseif kind == "Herb" then
		data.Wildlands.BotanyXP = xp
	end
	return profession
end

function Profile.gatherYield(data: Data, kind: string, item: string?): (number, string?)
	local tool = data.Equipment.Tool
	local material = if item then Profile.Items[item] else nil
	local mining = material and material.Mining
	if material and mining then
		if tool ~= mining.Tool or (data.Inventory[mining.Tool] or 0) < 1 then
			return 0, "Equip a " .. Profile.Items[mining.Tool].Name .. " to mine " .. material.Name .. "."
		end
		local requiredXP = Profile.GatherThresholds[mining.Rank]
		if data.Wildlands.MiningXP < requiredXP then
			return 0,
				material.Name .. " requires Mining rank " .. mining.Rank .. " (" .. requiredXP .. " XP)."
		end
		return 1, nil
	end
	if not tool or (data.Inventory[tool] or 0) < 1 then
		return 0, nil
	end
	local base = 0
	if tool == "GathererKit" then
		if kind == "Wood" or kind == "Herb" then
			base = 2
		elseif kind == "Ore" or kind == "Crystal" then
			base = 1
		end
	elseif tool == "MiningPick" or tool == "TemperedMiningPick" then
		if kind == "Ore" then
			base = if tool == "TemperedMiningPick" then 3 else 2
		elseif kind == "Crystal" then
			base = 1
		end
	elseif
		(tool == "ForesterHatchet" and kind == "Wood") or (tool == "HerbalistKnife" and kind == "Herb")
	then
		base = 3
	end
	local profession = Profile.GatherProfessions[kind]
	if base > 0 and profession then
		base += Profile.rank(gatherXP(data, kind), Profile.GatherThresholds)
	end
	return base, nil
end

function Profile.remove(data: Data, id: string, amount: number): boolean
	if
		id == "GathererKit"
		or not validCount(amount, 60)
		or amount == 0
		or (data.Inventory[id] or 0) < amount
	then
		return false
	end
	local left = data.Inventory[id] - amount
	if left > 0 then
		data.Inventory[id] = left
	else
		data.Inventory[id] = nil
	end
	local item = Profile.Items[id]
	if left == 0 and item and item.Slot and data.Equipment[item.Slot] == id then
		data.Equipment[item.Slot] = nil
		if item.Slot == "Weapon" then
			data.Equipment.Offhand = nil
		end
	end
	return true
end
function Profile.shield(data: Data): Item?
	local weapon = Profile.Items[data.Equipment.Weapon or ""]
	local shield = Profile.Items[data.Equipment.Offhand or ""]
	if
		data.Role == "Warrior"
		and weapon
		and weapon.ShieldCompatible
		and (not weapon.Role or weapon.Role == data.Role)
		and (data.Inventory[data.Equipment.Weapon or ""] or 0) > 0
		and shield
		and shield.Slot == "Offhand"
		and (data.Inventory[data.Equipment.Offhand or ""] or 0) > 0
	then
		return shield
	end
	return nil
end
function Profile.equip(data: Data, id: string): boolean
	local item = Profile.Items[id]
	if
		not item
		or not item.Slot
		or (data.Inventory[id] or 0) < 1
		or (item.Role and item.Role ~= data.Role)
	then
		return false
	end
	if data.Equipment[item.Slot] == id then
		data.Equipment[item.Slot] = nil
	else
		if item.Slot == "Offhand" then
			local weapon = Profile.Items[data.Equipment.Weapon or ""]
			if
				data.Role ~= "Warrior"
				or not weapon
				or not weapon.ShieldCompatible
				or (weapon.Role and weapon.Role ~= data.Role)
				or (data.Inventory[data.Equipment.Weapon or ""] or 0) < 1
			then
				return false
			end
		end
		data.Equipment[item.Slot] = id
	end
	if item.Slot == "Weapon" and not Profile.shield(data) then
		data.Equipment.Offhand = nil
	end
	return true
end
function Profile.rank(xp: number, thresholds: { number }): number
	local rank = 0
	for _, threshold in thresholds do
		if xp < threshold then
			break
		end
		rank += 1
	end
	return rank
end
function Profile.cookRank(xp: number): number
	return Profile.rank(xp, Profile.CookThresholds)
end
function Profile.armor(data: Data): Item?
	return Profile.Items[data.Equipment.Armor or ""]
end
function Profile.recipeLock(recipe: Recipe, forgeXP: number, herbalXP: number, cookXP: number): string?
	if recipe.CookRank and Profile.cookRank(cookXP) < recipe.CookRank then
		return "Requires Cook rank " .. recipe.CookRank .. "."
	end
	if
		recipe.BlacksmithRank
		and Profile.rank(forgeXP, Profile.BlacksmithThresholds) < recipe.BlacksmithRank
	then
		return "Requires Blacksmith rank " .. recipe.BlacksmithRank .. "."
	end
	if
		recipe.HerbalistRank
		and Profile.rank(herbalXP, Profile.HerbalistThresholds) < recipe.HerbalistRank
	then
		return "Requires Herbalist rank " .. recipe.HerbalistRank .. "."
	end
	return nil
end
function Profile.perchChance(xp: number): number
	return 20 + math.min(20, math.floor(xp / 25))
end
function Profile.craft(data: Data, id: string, station: string?): (boolean, string?)
	local recipe = Profile.Recipes[id]
	if not recipe or recipe.Station ~= station then
		return false, nil
	end
	local locked = Profile.recipeLock(recipe, data.ForgeXP, data.Wildlands.HerbalXP, data.Wildlands.CookXP)
	if locked then
		return false, locked
	end
	local output = Profile.Items[recipe.Item]
	if output.Unique and (data.Inventory[recipe.Item] or 0) > 0 then
		return false, nil
	end
	for material, amount in recipe.Cost do
		if (data.Inventory[material] or 0) < amount then
			return false, nil
		end
	end
	local inheritedSlot = if output.Slot
			and recipe.Upgrades
			and data.Equipment[output.Slot] == recipe.Upgrades
		then output.Slot
		else nil
	local previousOffhand = data.Equipment.Offhand
	for material, amount in recipe.Cost do
		Profile.remove(data, material, amount)
	end
	local made = Profile.add(data, recipe.Item, 1)
	if made and inheritedSlot then
		data.Equipment[inheritedSlot] = recipe.Item
		if inheritedSlot == "Weapon" and previousOffhand and output.ShieldCompatible then
			data.Equipment.Offhand = previousOffhand
			if not Profile.shield(data) then
				data.Equipment.Offhand = nil
			end
		end
	end
	if made and recipe.CookXP then
		local progress = data.Wildlands
		progress.CookXP = math.min(100000000, progress.CookXP + recipe.CookXP)
	end
	return made, nil
end
function Profile.choose(data: Data, race: string): boolean
	if data.Race ~= "" or not races[race] then
		return false
	end
	data.Race = race
	return true
end
function Profile.cropStatus(data: Data, now: number): (string, number)
	local plot = data.Wildlands
	if not plot.Planted then
		return "Empty", 0
	end
	if plot.WateredAt == 0 then
		return "Needs water", 0
	end
	local duration = if plot.Enriched then 40 else 70
	local remaining = math.clamp(plot.WateredAt + duration - now, 0, duration)
	return if remaining > 0 then "Growing" else "Ready", remaining
end
function Profile.waterCrop(data: Data, now: number): boolean
	local plot = data.Wildlands
	if not plot.Planted or plot.WateredAt ~= 0 or not validCount(now, 253402300799) or now <= 0 then
		return false
	end
	plot.WateredAt = now
	return true
end
function Profile.farm(data: Data, action: string, now: number): string
	local plot = data.Wildlands
	local stage = Profile.cropStatus(data, now)
	if action == "Plant" and stage == "Empty" then
		if not Profile.remove(data, "HighlandSeed", 1) then
			return "Gather oat seed at the seed rack first."
		end
		plot.Planted = true
		return "Seed planted. Water it when ready."
	elseif action == "Enrich" and stage == "Needs water" and not plot.Enriched then
		if not Profile.remove(data, "GrowthEssence", 1) then
			return "Refine Growth Essence in the longhouse."
		end
		plot.Enriched = true
		return "Soil enriched. Water it to start growth."
	elseif action == "Water" and Profile.waterCrop(data, now) then
		return "Watered. Your oats will grow even while you are away."
	elseif action == "Harvest" and stage == "Ready" then
		local yield = if plot.Enriched then 4 else 3
		if plot.FarmerXP >= Profile.FarmerBonusXP then
			yield += 1
		end
		if Profile.count(data) + yield + 1 > 60 then
			return "Make room for the oats and seed in your pack."
		end
		Profile.add(data, "HighlandOats", yield)
		Profile.add(data, "HighlandSeed", 1)
		plot.Planted, plot.Enriched, plot.WateredAt = false, false, 0
		plot.FarmerXP = math.min(100000000, plot.FarmerXP + 10)
		return "Harvested " .. yield .. " oats and one seed. Farmer XP +10."
	end
	return "Your plot is " .. string.lower(stage) .. "."
end
function Profile.spendEntry(data: Data): boolean
	local nature, earth = data.Inventory.Nature_Common or 0, data.Inventory.Earth_Common or 0
	if nature + earth < 3 then
		return false
	end
	local used = math.min(3, nature)
	data.Inventory.Nature_Common = nature - used
	data.Inventory.Earth_Common = earth - (3 - used)
	return true
end

export type MarketOffer = { Shop: string, Item: string, Price: number, Buy: boolean }
local marketShops: { [string]: string } = {
	MarketGeneral = "Leif | General supplies",
	MarketGear = "Freya | Equipment trader",
	MarketFood = "Solveig | Food supplier",
}
Profile.MarketShops = table.freeze(marketShops)
local marketOffers: { [string]: MarketOffer } = {
	BuyWood = { Shop = "MarketGeneral", Item = "Riverwood", Price = 3, Buy = true },
	BuyOre = { Shop = "MarketGeneral", Item = "Iron", Price = 3, Buy = true },
	BuyHerbs = { Shop = "MarketGeneral", Item = "Herbs", Price = 3, Buy = true },
	SellWood = { Shop = "MarketGeneral", Item = "Riverwood", Price = 1, Buy = false },
	SellOre = { Shop = "MarketGeneral", Item = "Iron", Price = 1, Buy = false },
	SellHerbs = { Shop = "MarketGeneral", Item = "Herbs", Price = 1, Buy = false },
	SellRiftHide = { Shop = "MarketGeneral", Item = "RiftHide", Price = 1, Buy = false },
	SellDeerHide = { Shop = "MarketGeneral", Item = "DeerHide", Price = 3, Buy = false },
	BuyPick = { Shop = "MarketGear", Item = "MiningPick", Price = 12, Buy = true },
	BuyRod = { Shop = "MarketGear", Item = "FishingRod", Price = 10, Buy = true },
	BuyCampKit = { Shop = "MarketGear", Item = "CampKit", Price = 8, Buy = true },
	BuyRation = { Shop = "MarketFood", Item = "Ration", Price = 2, Buy = true },
	BuyPorridge = { Shop = "MarketFood", Item = "OatPorridge", Price = 5, Buy = true },
	BuyFishMeal = { Shop = "MarketFood", Item = "GrilledFish", Price = 5, Buy = true },
	SellOats = { Shop = "MarketFood", Item = "HighlandOats", Price = 1, Buy = false },
	SellTrout = { Shop = "MarketFood", Item = "HighlandTrout", Price = 2, Buy = false },
	SellPerch = { Shop = "MarketFood", Item = "RiverPerch", Price = 3, Buy = false },
	SellVenison = { Shop = "MarketFood", Item = "Venison", Price = 2, Buy = false },
}
for _, offer in marketOffers do
	table.freeze(offer)
end
Profile.MarketOffers = table.freeze(marketOffers)

function Profile.marketTrade(data: Data, offerId: string): (boolean, string)
	local offer = Profile.MarketOffers[offerId]
	if not data.Arrived or not offer then
		return false, "Trade unavailable."
	end
	local item = Profile.Items[offer.Item]
	if not item or item.Bound then
		return false, "That item cannot be traded."
	end
	local price = offer.Price
	if offer.Buy then
		if data.Currency < price then
			return false, "Not enough coins."
		end
		if item.Unique and (data.Inventory[offer.Item] or 0) > 0 then
			return false, "You already own this equipment."
		end
		if not Profile.add(data, offer.Item, 1) then
			return false, "Make room in your bag."
		end
		data.Currency -= price
		return true, "Bought " .. item.Name .. " for " .. price .. " coins."
	end
	-- Equipment and bound items are never liquidated; do not change equipped slots.
	if item.Slot or item.Unique then
		return false, "This item cannot be sold."
	end
	if data.Currency > 100000000 - price then
		return false, "Your coin purse is full."
	end
	if not Profile.remove(data, offer.Item, 1) then
		return false, "You do not have that item."
	end
	data.Currency += price
	return true, "Sold " .. item.Name .. " for " .. price .. " coins."
end
-- States: absent/0 = available, 1 = accepted, 2 = completed. Trust derives from completion.
function Profile.clanCommission(data: Data, id: string, command: string): (boolean, string)
	local quest = commissions[id]
	if not quest or not data.Arrived then
		return false, "Commission unavailable."
	end
	local stage = data.ClanQuestProgress[id] or 0
	if stage == 2 then
		return false, "This commission is already complete. " .. quest.Speaker .. " trusts you."
	end
	if command == "Accept" then
		if stage ~= 0 then
			return false, "Commission already accepted."
		end
		data.ClanQuestProgress[id] = 1
		return true, "Commission accepted: " .. quest.Title
	end
	if command ~= "Complete" or stage ~= 1 then
		return false, "Accept the commission first."
	end
	if data.Currency > 100000000 - quest.Coins then
		return false, "Your coin purse is full."
	end
	local item = quest.Item
	if item then
		if not Profile.remove(data, item, quest.Amount) then
			return false, "Bring the required supplies first."
		end
	elseif not data.Wildlands.Ridge then
		return false, "Examine the Old Watch cairn first."
	end
	-- No yield or remote calls between debit and reward. Only the server invokes this for gameplay.
	data.ClanQuestProgress[id] = 2
	data.Currency += quest.Coins
	data.XP = math.min(100000000, data.XP + quest.XP)
	return true,
		"Commission complete! +"
			.. quest.Coins
			.. " coins, +"
			.. quest.XP
			.. " XP. "
			.. quest.Speaker
			.. " now trusts you."
end
return table.freeze(Profile)
