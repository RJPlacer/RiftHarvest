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
bad.Version = 99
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
local legacy = Profile.decode({
	Version = 1,
	Race = "Dwarf",
	Role = "Warrior",
	XP = 20,
	RiftWins = 0,
	Inventory = {
		Earth_Common = 4,
	},
})
check(
	legacy ~= nil and legacy.Version == 7 and legacy.Arrived and legacy.Inventory.Earth_Common == 4,
	"v1 profile preserves progress and role"
)
local artisan = Profile.new()
Profile.add(artisan, "Iron", 2)
check(
	not Profile.craft(artisan, "IronBlade") and artisan.Inventory.Iron == 2,
	"invalid forge transaction spends nothing"
)
Profile.add(artisan, "RiftHide", 1)
check(Profile.craft(artisan, "IronBlade") and Profile.equip(artisan, "IronBlade"), "forge and equip a weapon")
check(not Profile.add(artisan, "IronBlade", 1), "unique equipment cannot duplicate")
Profile.add(artisan, "Essence", 1)
check(
	Profile.craft(artisan, "HardenedBlade")
		and artisan.Equipment.Weapon == nil
		and artisan.Inventory.IronBlade == nil,
	"upgrade consumes and unequips existing gear"
)
check(Profile.decode(artisan) ~= nil, "expanded profile round-trips")
artisan.Equipment.Armor = "WardCoat"
check(Profile.decode(artisan) == nil, "reject equipment without ownership")
local old: any = Profile.new()
old.Version, old.Wildlands = 2, nil
old.Race, old.Role, old.Arrived = "Elf", "Archer", true
old.Inventory, old.Equipment = { IronBlade = 1, Void_Rare = 2 }, { Weapon = "IronBlade" }
old.XP, old.ForgeXP, old.RiftWins = 340, 75, 2
local upgraded = Profile.decode(old)
check(
	upgraded ~= nil
		and upgraded.Version == 7
		and upgraded.Inventory.Void_Rare == 2
		and upgraded.Equipment.Weapon == "IronBlade"
		and upgraded.Role == "Archer"
		and upgraded.XP == 340
		and upgraded.ForgeXP == 75
		and upgraded.RiftWins == 2
		and upgraded.Wildlands.FarmerXP == 0,
	"v2 migration preserves Chapter I gear, skills and rift rewards"
)
local grower = Profile.new()
check(
	Profile.choose(grower, "Barbarian") and not Profile.choose(grower, "Elf"),
	"Barbarian creation preserves ancestry lock"
)
Profile.add(grower, "HighlandSeed", 1)
Profile.farm(grower, "Plant", 100)
Profile.farm(grower, "Harvest", 10000)
check(grower.Wildlands.Planted and not grower.Inventory.HighlandOats, "unwatered crop cannot grow")
Profile.add(grower, "Nature_Common", 1)
check(
	not Profile.craft(grower, "Growth", "Refinery") and grower.Inventory.Nature_Common == 1,
	"missing fusion ingredient spends nothing"
)
Profile.add(grower, "Earth_Common", 1)
check(
	not Profile.craft(grower, "Growth")
		and Profile.craft(grower, "Growth", "Refinery")
		and grower.Inventory.GrowthEssence == 1
		and not grower.Inventory.Nature_Common
		and not grower.Inventory.Earth_Common,
	"fusion consumes the exact inputs at its configured station"
)
Profile.farm(grower, "Enrich", 110)
Profile.farm(grower, "Water", 115)
Profile.farm(grower, "Water", 120)
local resumed = assert(Profile.decode(grower))
local stage, remaining = Profile.cropStatus(resumed, 154)
check(
	stage == "Growing" and remaining == 1 and resumed.Wildlands.WateredAt == 115,
	"growth and enrichment survive serialization without extending timer on repeat water"
)
check(Profile.add(resumed, "Iron", 58), "fill pack to exercise blocked harvest")
Profile.farm(resumed, "Harvest", 10000)
check(
	resumed.Wildlands.Planted and resumed.Wildlands.FarmerXP == 0 and not resumed.Inventory.HighlandOats,
	"full pack leaves ready crop intact"
)
Profile.remove(resumed, "Iron", 4)
Profile.farm(resumed, "Harvest", 10000)
Profile.farm(resumed, "Harvest", 10000)
check(
	resumed.Inventory.HighlandOats == 4
		and resumed.Inventory.HighlandSeed == 1
		and resumed.Wildlands.FarmerXP == 10
		and not resumed.Wildlands.Planted,
	"offline catch-up produces precisely one enriched harvest"
)
check(
	Profile.craft(resumed, "Porridge", "Hearth")
		and resumed.Inventory.OatPorridge == 1
		and resumed.Inventory.HighlandOats == 2,
	"porridge uses two oats"
)
resumed.Wildlands.WateredAt = -5
check(Profile.decode(resumed) == nil, "invalid saved crop timestamp rejected")
local farmLegacy: any = Profile.new()
farmLegacy.Version = 3
farmLegacy.Wildlands.FarmerXP = 65
farmLegacy.Wildlands.FishingXP = nil
farmLegacy.Wildlands.GrowthKnown = true
local migrated = assert(Profile.decode(farmLegacy))
check(
	migrated.Version == 7
		and migrated.Wildlands.FarmerXP == 65
		and migrated.Wildlands.GrowthKnown
		and migrated.Wildlands.FishingXP == 0,
	"v3 farm and discovery progress survive fishing migration"
)
Profile.add(migrated, "SylvarisRecurve", 1)
migrated.Role = "Warrior"
check(not Profile.equip(migrated, "SylvarisRecurve"), "crafted bow requires Archer role")
migrated.Role = "Archer"
check(Profile.equip(migrated, "SylvarisRecurve"), "compatible Archer equips crafted bow")
migrated.Wildlands.GoatTrust = 3
check(assert(Profile.decode(migrated)).Wildlands.GoatTrust == 3, "companion trust round trips")
migrated.Wildlands.GoatTrust = 4
check(not Profile.decode(migrated), "companion trust outside valid bounds is rejected")
local previousWildlands: any = Profile.new()
previousWildlands.Version = 4
previousWildlands.Wildlands.HunterXP = nil
previousWildlands.Wildlands.TrailRam = nil
previousWildlands.Wildlands.FishingXP = 70
previousWildlands.Wildlands.GoatTrust = 3
local huntingProfile = assert(Profile.decode(previousWildlands))
check(
	huntingProfile.Wildlands.FishingXP == 70
		and huntingProfile.Wildlands.GoatTrust == 3
		and huntingProfile.Wildlands.HunterXP == 0
		and not huntingProfile.Wildlands.TrailRam,
	"v4 migration preserves fishing and goat bond"
)
Profile.add(huntingProfile, "Iron", 59)
check(
	not Profile.harvestDeer(huntingProfile)
		and not huntingProfile.Inventory.Venison
		and huntingProfile.Wildlands.HunterXP == 0,
	"deer shares are atomic when a pack is nearly full"
)
Profile.remove(huntingProfile, "Iron", 3)
check(
	Profile.harvestDeer(huntingProfile)
		and huntingProfile.Inventory.Venison == 1
		and huntingProfile.Inventory.DeerHide == 1
		and huntingProfile.Wildlands.HunterXP == 10,
	"one harvest grants meat, hide and Hunter XP"
)
Profile.add(huntingProfile, "Riverwood", 2)
check(
	Profile.craft(huntingProfile, "TrailSaddle") and Profile.fitSaddle(huntingProfile),
	"hide and riverwood craft a saddle and unlock the ram"
)
Profile.add(huntingProfile, "TrailSaddle", 1)
check(
	not Profile.fitSaddle(huntingProfile)
		and huntingProfile.Inventory.TrailSaddle == 1
		and assert(Profile.decode(huntingProfile)).Wildlands.TrailRam,
	"ram ownership persists without consuming a second saddle"
)
local earlier: any = Profile.new()
earlier.Version = 5
earlier.Wildlands.HunterXP, earlier.Wildlands.TrailRam = 80, true
earlier.Wildlands.NoctharQuest, earlier.Wildlands.MarshQuest = nil, nil
earlier.Wildlands.HerbalXP, earlier.Wildlands.AbyssKnown = nil, nil
local modern = assert(Profile.decode(earlier))
check(
	modern.Version == 7
		and modern.Wildlands.TrailRam
		and modern.Wildlands.HunterXP == 80
		and modern.Wildlands.NoctharQuest == 0,
	"v5 preserves trail ram and Hunter XP when opening the new homelands"
)
check(
	Profile.choose(modern, "Vampire") and not Profile.choose(modern, "Ghoul"),
	"new ancestral choices preserve the ancestry lock"
)
check(
	Profile.regionalQuest(modern, "Nocthar") == "Started"
		and Profile.regionalQuest(modern, "Nocthar") == "NeedsStone",
	"regional quest starts and checks its own offering"
)
Profile.add(modern, "Crimson_Common", 1)
check(
	Profile.regionalQuest(modern, "Nocthar") == "Reward"
		and Profile.regionalQuest(modern, "Nocthar") == "Complete"
		and modern.XP == 50
		and modern.Currency == 6
		and modern.Wildlands.MarshQuest == 0,
	"quest consumes one offering and rewards once, independent of another homeland"
)
Profile.add(modern, "Crimson_Common", 1)
Profile.add(modern, "Void_Common", 1)
check(
	not Profile.craft(modern, "AbyssalBlood")
		and Profile.craft(modern, "AbyssalBlood", "VeilStill")
		and modern.Inventory.AbyssalBlood == 1,
	"Crimson and Void fuse only at a veil still"
)
local cleric = Profile.new()
assert(Profile.choose(cleric, "Elf"))
cleric.Arrived, cleric.Role = true, "Cleric"
assert(Profile.add(cleric, "Iron", 4) and Profile.add(cleric, "Essence", 2))
check(
	Profile.craft(cleric, "DawnboundCrozier")
		and not Profile.craft(cleric, "DawnboundCrozier")
		and cleric.Inventory.Iron == 2
		and cleric.Inventory.Essence == 1,
	"crafting a unique crozier consumes one exact set of forge materials"
)
cleric.Role = "Mage"
check(not Profile.equip(cleric, "DawnboundCrozier"), "other roles cannot equip a Cleric focus")
cleric.Role, cleric.RoleXP = "Cleric", 120
assert(Profile.equip(cleric, "DawnboundCrozier"))
local unlocked = assert(Profile.decode(cleric))
check(
	unlocked.Role == "Cleric" and unlocked.RoleXP == 120 and unlocked.Equipment.Weapon == "DawnboundCrozier",
	"Cleric, mastery and equipped crozier survive profile reload"
)
check(
	Rules.validAction("Grace", nil) and not Rules.validAction("Grace", 1234),
	"heal requests cannot name a target"
)
local assassin = Profile.new()
assert(Profile.choose(assassin, "Ghoul"))
assassin.Role, assassin.Arrived, assassin.RoleXP = "Assassin", true, 240
assert(
	Profile.add(assassin, "Iron", 2)
		and Profile.add(assassin, "Essence", 1)
		and Profile.add(assassin, "RiftHide", 1)
)
check(
	Profile.craft(assassin, "GloamsteelDirk")
		and not Profile.craft(assassin, "GloamsteelDirk")
		and assassin.Inventory.Iron == 1
		and not assassin.Inventory.Essence
		and not assassin.Inventory.RiftHide,
	"an Assassin upgrade uses the exact recipe once"
)
assert(Profile.equip(assassin, "GloamsteelDirk"))
local reloadedAssassin = assert(Profile.decode(assassin))
check(
	reloadedAssassin.Role == "Assassin"
		and reloadedAssassin.RoleXP == 240
		and reloadedAssassin.Equipment.Weapon == "GloamsteelDirk",
	"Assassin, rank progress and worn blade survive profile decoding"
)
assassin.Role = "Warrior"
check(not Profile.equip(assassin, "GloamsteelDirk"), "a Warrior cannot equip an Assassin blade")
check(
	Rules.validAction("VeilStep", nil) and not Rules.validAction("VeilStep", { Distance = 100 }),
	"Veil Step does not take user-supplied movement"
)
local lastVersion: any = Profile.new()
lastVersion.Version = 6
lastVersion.Wildlands.CookXP = nil
lastVersion.Wildlands.FarmerXP = 42
lastVersion.Wildlands.MarshQuest = 2
lastVersion.Wildlands.HerbalXP = 60
lastVersion.Wildlands.AbyssKnown = true
local chef = assert(Profile.decode(lastVersion))
check(
	chef.Version == 7
		and chef.Wildlands.CookXP == 0
		and chef.Wildlands.FarmerXP == 42
		and chef.Wildlands.MarshQuest == 2
		and chef.Wildlands.HerbalXP == 60
		and chef.Wildlands.AbyssKnown,
	"v6 saves preserve professions and regional discoveries when Cook XP is added"
)
local invalidCook = Profile.new()
invalidCook.Wildlands.CookXP = -1
check(Profile.decode(invalidCook) == nil, "v7 rejects corrupt cooking progression")
assert(Profile.add(chef, "HighlandOats", 13) and Profile.add(chef, "RiverPerch", 2))
local made, reason = Profile.craft(chef, "CopperfinChowder", "Hearth")
check(
	not made
		and reason == "Requires Cook rank 1."
		and chef.Inventory.RiverPerch == 2
		and chef.Wildlands.CookXP == 0,
	"locked recipe keeps ingredients and Cook XP unchanged"
)
for _ = 1, 3 do
	assert(Profile.craft(chef, "Porridge", "Hearth"))
end
check(
	chef.Wildlands.CookXP == 30 and Profile.cookRank(chef.Wildlands.CookXP) == 1,
	"three basic meals unlock cook rank one"
)
check(
	not Profile.craft(chef, "CopperfinChowder") and chef.Wildlands.CookXP == 30,
	"forge cannot prepare a ranked hearth meal"
)
for _ = 1, 2 do
	assert(Profile.craft(chef, "CopperfinChowder", "Hearth"))
end
check(
	chef.Wildlands.CookXP == 60 and chef.Inventory.CopperfinChowder == 2 and not chef.Inventory.RiverPerch,
	"two chowders consume the fish and award their exact XP"
)
check(
	not Profile.craft(chef, "CopperfinChowder", "Hearth") and chef.Wildlands.CookXP == 60,
	"missing ingredients grant no Cook XP"
)
assert(Profile.add(chef, "Venison", 1) and Profile.add(chef, "Herbs", 1))
check(
	not Profile.craft(chef, "WayleafStew", "Hearth") and chef.Inventory.Venison == 1,
	"rank one cannot prepare the rank two stew"
)
for _ = 1, 2 do
	assert(Profile.craft(chef, "Porridge", "Hearth"))
end
assert(Profile.craft(chef, "WayleafStew", "Hearth"))
local cookedProfile = assert(Profile.decode(chef))
check(
	cookedProfile.Wildlands.CookXP == 100
		and cookedProfile.Inventory.WayleafStew == 1
		and not cookedProfile.Inventory.Venison,
	"stew unlocks at 80 XP, consumes its ingredients and survives profile reload"
)

local veteran = Profile.new()
veteran.Wildlands.FarmerXP = Profile.FarmerBonusXP
veteran.Wildlands.Planted, veteran.Wildlands.Enriched, veteran.Wildlands.WateredAt = true, true, 100
assert(Profile.add(veteran, "Iron", 55))
Profile.farm(veteran, "Harvest", 160)
check(
	veteran.Wildlands.Planted and not veteran.Inventory.HighlandOats,
	"full pack keeps a mastery harvest ready"
)
assert(Profile.remove(veteran, "Iron", 1))
Profile.farm(veteran, "Harvest", 160)
check(
	veteran.Inventory.HighlandOats == 5
		and veteran.Inventory.HighlandSeed == 1
		and not veteran.Wildlands.Planted
		and veteran.Wildlands.FarmerXP == 40,
	"mastery stacks with enrichment and still awards exactly one seed"
)
local tailor = Profile.new()
assert(Profile.choose(tailor, "Elf"))
assert(
	Profile.add(tailor, "GrowthEssence", 1)
		and Profile.add(tailor, "Iron", 1)
		and Profile.add(tailor, "WardCoat", 1)
)
assert(Profile.equip(tailor, "WardCoat"))
tailor.ForgeXP = 29
local inlayMade, inlayReason = Profile.craft(tailor, "BriarInlay", "Refinery")
check(
	not inlayMade and inlayReason == "Requires Blacksmith rank 1." and tailor.Inventory.GrowthEssence == 1,
	"Blacksmith rank gate preserves inlay materials"
)
tailor.ForgeXP = 30
check(
	not Profile.craft(tailor, "BriarInlay")
		and Profile.craft(tailor, "BriarInlay", "Refinery")
		and tailor.Inventory.BriarInlay == 1
		and not tailor.Inventory.GrowthEssence
		and not tailor.Inventory.Iron,
	"Briar inlay consumes Growth Essence and iron only at the refinery"
)
assert(Profile.craft(tailor, "BriarWardCoat"))
check(
	not tailor.Inventory.WardCoat
		and not tailor.Inventory.BriarInlay
		and tailor.Inventory.BriarWardCoat == 1
		and tailor.Equipment.Armor == "BriarWardCoat",
	"upgrading a worn Ward Coat replaces it in the same armor slot"
)
assert(Profile.add(tailor, "WardCoat", 1) and Profile.add(tailor, "BriarInlay", 1))
check(
	not Profile.craft(tailor, "BriarWardCoat")
		and tailor.Inventory.WardCoat == 1
		and tailor.Inventory.BriarInlay == 1,
	"duplicate unique armor preserves the spare coat and inlay"
)
assert(
	Profile.add(tailor, "Crimson_Common", 1)
		and Profile.add(tailor, "Void_Common", 1)
		and Profile.add(tailor, "Essence", 1)
)
local gloamMade, herbalistReason = Profile.craft(tailor, "GloamInlay", "VeilStill")
check(
	not gloamMade and herbalistReason == "Requires Herbalist rank 1." and tailor.Inventory.Crimson_Common == 1,
	"Herbalist rank gate protects the Crimson and Void inputs"
)
tailor.Wildlands.HerbalXP = 20
assert(Profile.craft(tailor, "GloamInlay", "VeilStill"))
local coatMade, forgeReason = Profile.craft(tailor, "GloamWardCoat")
check(
	not coatMade and forgeReason == "Requires Blacksmith rank 2." and tailor.Inventory.GloamInlay == 1,
	"Gloam armor keeps its inlay until Blacksmith rank two"
)
tailor.ForgeXP = 70
assert(Profile.craft(tailor, "GloamWardCoat"))
check(
	tailor.Equipment.Armor == "BriarWardCoat" and tailor.Inventory.GloamWardCoat == 1,
	"upgrading a spare base coat leaves other worn armor equipped"
)
assert(Profile.equip(tailor, "GloamWardCoat"))
local warded = assert(Profile.decode(tailor))
check(
	warded.Version == 7
		and warded.Equipment.Armor == "GloamWardCoat"
		and warded.ForgeXP == 70
		and warded.Wildlands.HerbalXP == 20,
	"the new gear and existing profession XP survive a profile round trip"
)
local apothecary = Profile.new()
assert(Profile.add(apothecary, "Herbs", 2) and Profile.add(apothecary, "Bogreed", 1))
check(
	not Profile.craft(apothecary, "WayleafRemedy", "Hearth")
		and apothecary.Inventory.Herbs == 2
		and apothecary.Inventory.Bogreed == 1,
	"remedy requires the correct station without consuming inputs"
)
check(
	Profile.craft(apothecary, "WayleafRemedy", "VeilStill")
		and apothecary.Inventory.WayleafRemedy == 1
		and not apothecary.Inventory.Herbs
		and not apothecary.Inventory.Bogreed,
	"remedy consumes ingredients and produces one item"
)
assert(Profile.add(apothecary, "Nightleaf", 2) and Profile.add(apothecary, "Essence", 1))
apothecary.Wildlands.HerbalXP = 19
local elixirMade, elixirReason = Profile.craft(apothecary, "NightleafElixir", "VeilStill")
check(
	not elixirMade
		and elixirReason == "Requires Herbalist rank 1."
		and apothecary.Inventory.Nightleaf == 2
		and apothecary.Inventory.Essence == 1,
	"elixir mastery gate preserves both ingredients"
)
apothecary.Wildlands.HerbalXP = 20
check(
	Profile.craft(apothecary, "NightleafElixir", "VeilStill")
		and not Profile.craft(apothecary, "NightleafElixir", "VeilStill")
		and apothecary.Inventory.NightleafElixir == 1,
	"elixir is crafted once and cannot be duplicated without materials"
)
local brewed = assert(Profile.decode(apothecary))
check(
	brewed.Inventory.WayleafRemedy == 1 and brewed.Inventory.NightleafElixir == 1,
	"new alchemy items survive the existing profile schema round trip"
)
local stormSmith = Profile.new()
assert(Profile.choose(stormSmith, "Barbarian"))
stormSmith.Role = "Mage"
assert(Profile.add(stormSmith, "Earth_Common", 1) and Profile.add(stormSmith, "Storm_Common", 1))
check(
	not Profile.craft(stormSmith, "Magnetism") and stormSmith.Inventory.Storm_Common == 1,
	"Magnetism requires a refinery"
)
check(
	Profile.craft(stormSmith, "Magnetism", "Refinery")
		and stormSmith.Inventory.MagnetismEssence == 1
		and not stormSmith.Inventory.Earth_Common
		and not stormSmith.Inventory.Storm_Common,
	"Magnetism consumes one Earth and one Storm stone"
)
check(
	not Profile.craft(stormSmith, "Magnetism", "Refinery") and stormSmith.Inventory.MagnetismEssence == 1,
	"fusion cannot duplicate without materials"
)
assert(Profile.add(stormSmith, "GrimhornFocus", 1) and Profile.add(stormSmith, "Iron", 1))
assert(Profile.equip(stormSmith, "GrimhornFocus"))
stormSmith.ForgeXP = 69
check(
	not Profile.craft(stormSmith, "MagnetizedStormstaff")
		and stormSmith.Inventory.GrimhornFocus == 1
		and stormSmith.Inventory.MagnetismEssence == 1,
	"Stormstaff upgrade requires Blacksmith rank two"
)
stormSmith.ForgeXP = 70
check(
	Profile.craft(stormSmith, "MagnetizedStormstaff")
		and stormSmith.Equipment.Weapon == "MagnetizedStormstaff"
		and not stormSmith.Inventory.GrimhornFocus
		and not stormSmith.Inventory.MagnetismEssence
		and not stormSmith.Inventory.Iron,
	"Stormstaff upgrade consumes materials and preserves equipped slot"
)
local reloadedStorm = assert(Profile.decode(stormSmith))
check(
	reloadedStorm.Version == 7 and reloadedStorm.Equipment.Weapon == "MagnetizedStormstaff",
	"Storm equipment survives the existing profile schema"
)
local nonMage = Profile.new()
nonMage.Role = "Warrior"
assert(Profile.add(nonMage, "MagnetizedStormstaff", 1))
check(not Profile.equip(nonMage, "MagnetizedStormstaff"), "Stormstaff remains Mage-only")
local InventoryView = require("../src/shared/InventoryView")
local bag = Profile.new()
assert(Profile.add(bag, "Iron", 3))
assert(Profile.add(bag, "Ration", 2))
assert(Profile.add(bag, "Nature_Common", 1))
assert(Profile.add(bag, "GrimhornFocus", 1))
check(
	InventoryView.category(Profile.Items.Iron) == "Materials"
		and InventoryView.category(Profile.Items.Nature_Common) == "Energy"
		and InventoryView.category(Profile.Items.Ration) == "Food",
	"backpack category mapping"
)
local results = InventoryView.list(bag.Inventory, Profile.Items, "Materials", "iron", "Name")
check(#results == 1 and results[1] == "Iron", "backpack combines category and plain text search")
results = InventoryView.list(bag.Inventory, Profile.Items, "All", "%", "Name")
check(#results == 0, "search treats pattern characters literally")
results = InventoryView.list(bag.Inventory, Profile.Items, "All", "", "Quantity")
check(results[1] == "Iron" and results[2] == "Ration", "backpack sorts by descending quantity")
results = InventoryView.list(bag.Inventory, Profile.Items, "All", "", "Rarity")
check(results[1] == "GrimhornFocus", "backpack sorts higher rarity first")
local quickSlots: { [number]: string } = {}
check(
	InventoryView.assign(quickSlots, 1, "Ration", bag.Inventory, Profile.Items, "Mage")
		and quickSlots[1] == "Ration",
	"hotbar assigns an owned consumable"
)
check(
	InventoryView.assign(quickSlots, 2, "Ration", bag.Inventory, Profile.Items, "Mage")
		and quickSlots[1] == nil
		and quickSlots[2] == "Ration",
	"hotbar moves an item without duplicate slots"
)
check(
	not InventoryView.assign(quickSlots, 7, "Ration", bag.Inventory, Profile.Items, "Mage")
		and not InventoryView.assign(quickSlots, 3, "Iron", bag.Inventory, Profile.Items, "Mage"),
	"hotbar refuses invalid slots and materials"
)
check(
	InventoryView.action("GrimhornFocus", bag.Inventory, Profile.Items, "Warrior") == nil
		and InventoryView.action("GrimhornFocus", bag.Inventory, Profile.Items, "Mage") == "Equip",
	"hotbar respects equipment role restrictions"
)
assert(Profile.remove(bag, "Ration", 2))
check(
	InventoryView.action("Ration", bag.Inventory, Profile.Items, "Mage") == nil,
	"empty hotbar assignment cannot request item use"
)
check(
	InventoryView.sameMap({ Iron = 3 }, { Iron = 3 })
		and not InventoryView.sameMap({ Iron = 3 }, { Ration = 3 }),
	"backpack detects same-count inventory changes"
)
local assignedFirst =
	InventoryView.assign(quickSlots, 4, "GrimhornFocus", bag.Inventory, Profile.Items, "Mage")

local assignedAgain =
	InventoryView.assign(quickSlots, 4, "GrimhornFocus", bag.Inventory, Profile.Items, "Mage")

check(
	assignedFirst and assignedAgain and quickSlots[4] == nil,
	"assigning the same hotbar slot again clears it"
)
check(Rules.nextSwordStep(nil, nil, 10) == 1, "Warrior begins with a horizontal slash")
check(
	Rules.nextSwordStep(1, 10, 10.7) == 2 and Rules.nextSwordStep(2, 10.7, 11.4) == 3,
	"Warrior sequence advances through overhead and thrust"
)
check(
	Rules.nextSwordStep(3, 10, 10.7) == 1 and Rules.nextSwordStep(2, 10, 12) == 1,
	"Warrior sequence wraps and resets after idle"
)
local parryFactor, consumedParry = Rules.guardMultiplier(10.65, 10.20, 10.1, false)
check(parryFactor == 0.15 and consumedParry, "timed physical parry reduces damage and consumes the window")
local lateGuard, lateConsumed = Rules.guardMultiplier(10.65, 10.20, 10.3, false)
check(lateGuard == 0.35 and not lateConsumed, "late guard retains ordinary damage reduction")
local magicGuard, magicConsumed = Rules.guardMultiplier(10.65, 10.20, 10.1, true)
check(magicGuard == 0.35 and not magicConsumed, "magical damage cannot consume the physical parry")
local expiredGuard, expiredConsumed = Rules.guardMultiplier(10.65, 10.20, 10.7, false)
check(expiredGuard == 1 and not expiredConsumed, "expired guard provides no damage reduction")
check(
	Rules.validAction("Sheathe", nil) and not Rules.validAction("Sheathe", "Weapon"),
	"sheathe accepts no client weapon or damage payload"
)
print(string.format("%d core checks passed", count))
