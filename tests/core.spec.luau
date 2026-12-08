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
	legacy ~= nil and legacy.Version == 9 and legacy.Arrived and legacy.Inventory.Earth_Common == 4,
	"v1 profile preserves progress and role"
)
local artisan = Profile.new()
Profile.add(artisan, "IronIngot", 2)
check(
	not Profile.craft(artisan, "IronBlade") and artisan.Inventory.IronIngot == 2,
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
		and upgraded.Version == 9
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
	migrated.Version == 9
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
	modern.Version == 9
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
assert(Profile.add(cleric, "IronIngot", 4) and Profile.add(cleric, "Essence", 2))
check(
	Profile.craft(cleric, "DawnboundCrozier")
		and not Profile.craft(cleric, "DawnboundCrozier")
		and cleric.Inventory.IronIngot == 2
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
	Profile.add(assassin, "IronIngot", 2)
		and Profile.add(assassin, "Essence", 1)
		and Profile.add(assassin, "RiftHide", 1)
)
check(
	Profile.craft(assassin, "GloamsteelDirk")
		and not Profile.craft(assassin, "GloamsteelDirk")
		and assassin.Inventory.IronIngot == 1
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
	chef.Version == 9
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
		and Profile.add(tailor, "IronIngot", 1)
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
		and not tailor.Inventory.IronIngot,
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
	warded.Version == 9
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
assert(Profile.add(stormSmith, "GrimhornFocus", 1) and Profile.add(stormSmith, "IronIngot", 1))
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
		and not stormSmith.Inventory.IronIngot,
	"Stormstaff upgrade consumes materials and preserves equipped slot"
)
local reloadedStorm = assert(Profile.decode(stormSmith))
check(
	reloadedStorm.Version == 9 and reloadedStorm.Equipment.Weapon == "MagnetizedStormstaff",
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
do
	local fighter = Profile.new()
	assert(Profile.choose(fighter, "Barbarian"))
	fighter.Role, fighter.Arrived = "Warrior", true
	assert(Profile.add(fighter, "RoundShield", 1))
	assert(Profile.add(fighter, "IronBlade", 1))
	assert(Profile.add(fighter, "GrimhornBattleaxe", 1))
	check(not Profile.equip(fighter, "RoundShield"), "shield refuses implicit starter and empty weapon slot")
	assert(Profile.equip(fighter, "IronBlade"))
	check(
		Profile.equip(fighter, "RoundShield") and Profile.shield(fighter) ~= nil,
		"one-handed sword accepts shield"
	)
	local savedFighter = assert(Profile.decode(fighter))
	check(
		savedFighter.Equipment.Offhand == "RoundShield" and Profile.shield(savedFighter) ~= nil,
		"valid offhand survives save round trip"
	)
	assert(Profile.equip(fighter, "GrimhornBattleaxe"))
	check(
		fighter.Equipment.Offhand == nil and fighter.Inventory.RoundShield == 1,
		"heavy weapon unequips shield without losing it"
	)
	check(not Profile.equip(fighter, "RoundShield"), "two-handed axe rejects shield")
	fighter.Equipment.Offhand = "RoundShield"
	check(Profile.decode(fighter) == nil, "saved incompatible equipment rejected")
	fighter.Equipment.Offhand = nil
	assert(Profile.equip(fighter, "IronBlade"))
	assert(Profile.equip(fighter, "RoundShield"))
	assert(Profile.remove(fighter, "IronBlade", 1))
	check(
		fighter.Equipment.Offhand == nil and fighter.Inventory.RoundShield == 1,
		"removing main weapon clears offhand"
	)
	local factor = Rules.guardMultiplier(2, nil, 1, false, true)
	local magicFactor = Rules.guardMultiplier(2, nil, 1, true, true)
	check(factor == 0.20 and magicFactor == 0.35, "shield improves physical guard only")
end
do
	local gatherer = Profile.new()
	assert(Profile.choose(gatherer, "Barbarian"))
	check(not Profile.ensureGathererKit(gatherer), "starter kit waits for homeland arrival")
	gatherer.Arrived = true
	assert(Profile.add(gatherer, "Iron", 60))
	check(
		Profile.ensureGathererKit(gatherer)
			and gatherer.Inventory.GathererKit == 1
			and Profile.count(gatherer) == 60
			and gatherer.Equipment.Tool == "GathererKit",
		"full backpack receives bound starter kit without losing resources"
	)
	check(
		not Profile.ensureGathererKit(gatherer) and not Profile.remove(gatherer, "GathererKit", 1),
		"kit cannot be duplicated or consumed"
	)
	check(
		Profile.gatherYield(gatherer, "Wood") == 2
			and Profile.gatherYield(gatherer, "Ore") == 1
			and Profile.gatherYield(gatherer, "Herb") == 2
			and Profile.gatherYield(gatherer, "Crystal") == 1,
		"starter kit supports all four gathering types"
	)
	assert(Profile.equip(gatherer, "GathererKit"))
	check(
		Profile.gatherYield(gatherer, "Ore") == 0 and not Profile.ensureGathererKit(gatherer),
		"unequipped kit does not authorize gathering or auto-equip again"
	)
	local savedGatherer = assert(Profile.decode(gatherer))
	check(
		savedGatherer.Inventory.GathererKit == 1
			and not savedGatherer.Equipment.Tool
			and Profile.count(savedGatherer) == 60,
		"kit and unequipped state survive save round trip"
	)
	assert(Profile.remove(gatherer, "Iron", 2))
	assert(Profile.add(gatherer, "MiningPick", 1))
	assert(Profile.equip(gatherer, "MiningPick"))
	check(
		Profile.gatherYield(gatherer, "Ore") == 2 and Profile.gatherYield(gatherer, "Wood") == 0,
		"upgraded pick improves ore but cannot chop wood"
	)
	local veteranGatherer = Profile.new()
	assert(Profile.choose(veteranGatherer, "Elf"))
	veteranGatherer.Arrived = true

	assert(Profile.add(veteranGatherer, "FishingRod", 1))
	assert(Profile.equip(veteranGatherer, "FishingRod"))

	check(
		Profile.ensureGathererKit(veteranGatherer)
			and veteranGatherer.Equipment.Tool == "FishingRod"
			and Profile.gatherYield(veteranGatherer, "Herb") == 0,
		"existing equipped tools survive starter kit grant"
	)
end
do
	local previous: any = Profile.new()
	previous.Version = 7
	previous.Wildlands.MiningXP, previous.Wildlands.WoodcuttingXP, previous.Wildlands.BotanyXP = nil, nil, nil
	previous.Race, previous.Role, previous.Arrived = "Dwarf", "Warrior", true
	previous.ForgeXP, previous.XP, previous.Currency = 70, 234, 56
	previous.Wildlands.CookXP, previous.Wildlands.HerbalXP = 80, 25
	previous.Inventory = { Iron = 12, IronBlade = 1, MiningPick = 1 }
	previous.Equipment = { Weapon = "IronBlade", Tool = "MiningPick" }
	local migratedGatherer = assert(Profile.decode(previous))
	check(
		migratedGatherer.Version == 9
			and migratedGatherer.Wildlands.MiningXP == 0
			and migratedGatherer.Wildlands.WoodcuttingXP == 0
			and migratedGatherer.Wildlands.BotanyXP == 0,
		"v7 migrates to v8 with all three gathering professions at zero"
	)
	check(
		migratedGatherer.Inventory.Iron == 12
			and not migratedGatherer.Inventory.IronIngot
			and migratedGatherer.Equipment.Weapon == "IronBlade"
			and migratedGatherer.Equipment.Tool == "MiningPick"
			and migratedGatherer.ForgeXP == 70
			and migratedGatherer.XP == 234
			and migratedGatherer.Currency == 56
			and migratedGatherer.Wildlands.CookXP == 80
			and migratedGatherer.Wildlands.HerbalXP == 25,
		"migration preserves ore equipment currency and existing mastery without converting resources"
	)
	check(
		previous.Version == 7 and previous.Wildlands.MiningXP == nil and previous.Inventory.Iron == 12,
		"migration leaves its source record untouched"
	)
	migratedGatherer.Wildlands.MiningXP, migratedGatherer.Wildlands.WoodcuttingXP, migratedGatherer.Wildlands.BotanyXP =
		50, 150, 45
	local roundtrip = assert(Profile.decode(migratedGatherer))
	check(
		roundtrip.Wildlands.MiningXP == 50
			and roundtrip.Wildlands.WoodcuttingXP == 150
			and roundtrip.Wildlands.BotanyXP == 45,
		"all gathering XP survives v8 serialization"
	)
	for _, key in { "MiningXP", "WoodcuttingXP", "BotanyXP" } do
		for _, badXP in { -1, 0.5, 100000001, math.huge, 0 / 0, "50" } do
			local malformed: any = assert(Profile.decode(roundtrip))
			malformed.Wildlands[key] = badXP
			check(
				Profile.decode(malformed) == nil,
				"v8 rejects invalid " .. key .. " value " .. tostring(badXP)
			)
		end
		local missing: any = assert(Profile.decode(roundtrip))
		missing.Wildlands[key] = nil
		check(Profile.decode(missing) == nil, "v8 rejects missing " .. key)
	end
end

do
	local refined = Profile.new()
	assert(Profile.add(refined, "Iron", 60))
	check(
		not Profile.craft(refined, "SmeltIron", "Hearth") and refined.Inventory.Iron == 60,
		"smelting refuses another station without spending ore"
	)
	check(
		Profile.craft(refined, "SmeltIron")
			and refined.Inventory.Iron == 59
			and refined.Inventory.IronIngot == 1
			and Profile.count(refined) == 60,
		"smelting exchanges one ore for one ingot even in a full pack"
	)
	local rawOreCosts = 0
	for id, recipe in Profile.Recipes do
		if recipe.Cost.Iron then
			assert(id == "SmeltIron", "equipment recipe still consumes raw ore: " .. id)
			rawOreCosts += 1
		end
	end
	check(rawOreCosts == 1, "only the smelting recipe consumes raw ore")
	local rawSmith = Profile.new()
	assert(Profile.add(rawSmith, "Iron", 2) and Profile.add(rawSmith, "RiftHide", 1))
	check(
		not Profile.craft(rawSmith, "IronBlade")
			and rawSmith.Inventory.Iron == 2
			and rawSmith.Inventory.RiftHide == 1,
		"raw ore cannot bypass equipment refinement"
	)
	for _ = 1, 2 do
		assert(Profile.craft(rawSmith, "SmeltIron"))
	end
	check(
		Profile.craft(rawSmith, "IronBlade")
			and rawSmith.Inventory.IronBlade == 1
			and not rawSmith.Inventory.Iron
			and not rawSmith.Inventory.IronIngot
			and not rawSmith.Inventory.RiftHide,
		"ore smelts into the exact ingots needed to forge equipment"
	)
	check(
		not Profile.craft(rawSmith, "SmeltIron") and not rawSmith.Inventory.IronIngot,
		"missing ore cannot produce free ingots"
	)
end

do
	local specialist = Profile.new()
	specialist.Arrived = true
	assert(Profile.ensureGathererKit(specialist))
	for _, kind in { "Ore", "Wood", "Herb" } do
		local key = Profile.GatherProfessions[kind] .. "XP"
		local progress = specialist.Wildlands :: any
		for _, case in { { 0, 0 }, { 49, 0 }, { 50, 1 }, { 149, 1 }, { 150, 2 } } do
			progress[key] = case[1]
			check(
				Profile.gatherYield(specialist, kind) == (if kind == "Ore" then 1 else 2) + case[2],
				kind .. " yield respects mastery boundary " .. case[1]
			)
		end
	end
	check(
		Profile.gatherYield(specialist, "Crystal") == 1
			and Profile.awardGatherXP(specialist, "Crystal") == nil,
		"mana crystals grant neither mastery yield nor gathering XP"
	)
	specialist.Wildlands.MiningXP = 99999998
	Profile.awardGatherXP(specialist, "Ore")
	check(
		specialist.Wildlands.MiningXP == 100000000 and specialist.Wildlands.HerbalXP == 0,
		"gathering XP caps safely without changing Herbalism"
	)
	assert(
		Profile.add(specialist, "IronIngot", 5)
			and Profile.add(specialist, "Riverwood", 4)
			and Profile.add(specialist, "MiningPick", 1)
	)
	specialist.ForgeXP = 29
	check(
		not Profile.craft(specialist, "ForesterHatchet")
			and not Profile.craft(specialist, "HerbalistKnife")
			and specialist.Inventory.IronIngot == 5,
		"rank one specialist tools stay locked without spending materials"
	)
	specialist.ForgeXP = 30
	check(
		Profile.craft(specialist, "ForesterHatchet")
			and Profile.craft(specialist, "HerbalistKnife")
			and specialist.Inventory.IronIngot == 2
			and specialist.Inventory.Riverwood == 1,
		"rank one specialist tools consume their exact ingot and timber recipes"
	)
	assert(Profile.equip(specialist, "ForesterHatchet"))
	check(
		Profile.gatherYield(specialist, "Wood") == 5
			and Profile.gatherYield(specialist, "Ore") == 0
			and Profile.gatherYield(specialist, "Herb") == 0,
		"hatchet adds mastery only to wood"
	)
	assert(Profile.equip(specialist, "HerbalistKnife"))
	check(
		Profile.gatherYield(specialist, "Herb") == 5
			and Profile.gatherYield(specialist, "Wood") == 0
			and Profile.gatherYield(specialist, "Crystal") == 0,
		"knife adds Botany only to herbs"
	)
	assert(Profile.equip(specialist, "MiningPick"))
	specialist.ForgeXP = 69
	check(
		not Profile.craft(specialist, "TemperedMiningPick")
			and specialist.Equipment.Tool == "MiningPick"
			and specialist.Inventory.MiningPick == 1,
		"tempered pick remains rank two gated"
	)
	specialist.ForgeXP = 70
	check(
		Profile.craft(specialist, "TemperedMiningPick")
			and specialist.Equipment.Tool == "TemperedMiningPick"
			and not specialist.Inventory.MiningPick
			and not specialist.Inventory.IronIngot
			and not specialist.Inventory.Riverwood,
		"tempered pick consumes the old pick and inherits the equipped Tool slot"
	)
	local restoredTool = assert(Profile.decode(specialist))
	check(
		restoredTool.Equipment.Tool == "TemperedMiningPick"
			and Profile.gatherYield(restoredTool, "Ore") == 5
			and Profile.gatherYield(restoredTool, "Crystal") == 1
			and Profile.gatherYield(restoredTool, "Wood") == 0,
		"tempered pick ownership equipment and mastery survive reload"
	)
	assert(Profile.equip(specialist, "TemperedMiningPick"))
	check(Profile.gatherYield(specialist, "Ore") == 0, "owned specialist tool grants nothing when unequipped")
end

do
	local ClanSchedule = require("../src/shared/ClanSchedule")
	check(ClanSchedule.phase(6, 0) == "Working", "clan schedule starts at dawn")
	check(ClanSchedule.phase(16.99, 0) == "Working", "clan schedule works through afternoon")
	check(ClanSchedule.phase(17, 0) == "Gathering", "clan schedule gathers in evening")
	check(ClanSchedule.phase(20, 0) == "Resting", "clan schedule rests at night")
	check(ClanSchedule.phase(0, 0) == "Resting", "clan schedule handles midnight")
	check(ClanSchedule.phase(6.1, 0.6) == "Resting", "staggered dawn departure")
	check(ClanSchedule.phase(6.61, 0.6) == "Working", "staggered work arrival phase")
	check(ClanSchedule.phase(17.2, 0.6) == "Working", "staggered evening departure")
end

do
	local buyer = Profile.new()
	assert(Profile.choose(buyer, "Barbarian"))
	buyer.Arrived = true
	buyer.Currency = 20
	check(
		Profile.marketTrade(buyer, "BuyOre") == true and buyer.Currency == 17 and buyer.Inventory.Iron == 1,
		"market buys one ore for catalog price"
	)
	check(
		Profile.marketTrade(buyer, "SellOre") == true and buyer.Currency == 18 and not buyer.Inventory.Iron,
		"resale cannot generate purchase profit"
	)
	check(
		Profile.marketTrade(buyer, "SellOre") == false and buyer.Currency == 18,
		"market rejects unowned goods"
	)
	check(
		Profile.marketTrade(buyer, "BuyPick") == true
			and buyer.Currency == 6
			and buyer.Inventory.MiningPick == 1,
		"market sells a basic pick"
	)
	check(
		Profile.marketTrade(buyer, "BuyPick") == false and buyer.Currency == 6,
		"insufficient funds preserve balance"
	)
	buyer.Currency = 50
	check(
		Profile.marketTrade(buyer, "BuyPick") == false
			and buyer.Currency == 50
			and buyer.Inventory.MiningPick == 1,
		"unique tool cannot be bought twice"
	)
	check(
		Profile.marketTrade(buyer, "SellGathererKit") == false and buyer.Currency == 50,
		"unlisted bound equipment cannot be sold"
	)
	check(
		Profile.marketTrade(buyer, "SetCurrency") == false and buyer.Currency == 50,
		"unknown market offer refused"
	)
	assert(Profile.add(buyer, "Iron", 59))
	check(
		Profile.marketTrade(buyer, "BuyRation") == false
			and buyer.Currency == 50
			and not buyer.Inventory.Ration,
		"full pack does not consume money"
	)
	buyer.Currency = 100000000
	check(
		Profile.marketTrade(buyer, "SellOre") == false and buyer.Inventory.Iron == 59,
		"currency cap preserves sold item"
	)
	buyer.Arrived = false
	check(
		Profile.marketTrade(buyer, "SellOre") == false and buyer.Inventory.Iron == 59,
		"unarrived profile cannot trade"
	)
	check(
		Rules.validAction("ClanTrade", "BuyRation")
			and not Rules.validAction("ClanTrade", 42)
			and not Rules.validAction("ClanTrade", string.rep("x", 33)),
		"market request shape bounded"
	)
	buyer.Arrived = true
	local restored = assert(Profile.decode(buyer))
	check(
		restored.Currency == buyer.Currency and restored.Inventory.Iron == 59,
		"existing save fields persist market balances"
	)
end
do
	local q = Profile.new()
	assert(Profile.choose(q, "Barbarian"))
	check(not Profile.clanCommission(q, "ClanAstrid", "Accept"), "unarrived cannot accept commissions")
	q.Arrived = true
	check(not Profile.clanCommission(q, "Unknown", "Accept"), "unknown commission rejected")
	check(not Profile.clanCommission(q, "ClanAstrid", "Complete"), "must accept before turning in")
	check(Profile.clanCommission(q, "ClanAstrid", "Accept"), "commission accepted")
	check(not Profile.clanCommission(q, "ClanAstrid", "Accept"), "duplicate acceptance rejected")
	check(
		not Profile.clanCommission(q, "ClanAstrid", "Complete") and q.Currency == 0,
		"missing supplies pay no reward"
	)
	assert(Profile.add(q, "HighlandOats", 4))
	q.Currency = 100000000
	check(
		not Profile.clanCommission(q, "ClanAstrid", "Complete") and q.Inventory.HighlandOats == 4,
		"full purse preserves quest materials"
	)
	q.Currency = 0
	local resumed = assert(Profile.decode(q))
	check(resumed.ClanQuestProgress.ClanAstrid == 1, "accepted commission survives decoding")
	assert(Profile.clanCommission(resumed, "ClanAstrid", "Complete"))
	check(
		resumed.Currency == 8 and resumed.XP == 35 and not resumed.Inventory.HighlandOats,
		"quest consumes exact supplies and pays once"
	)
	check(
		not Profile.clanCommission(resumed, "ClanAstrid", "Complete") and resumed.Currency == 8,
		"completed commission cannot replay"
	)
	local restored = assert(Profile.decode(resumed))
	check(restored.ClanQuestProgress.ClanAstrid == 2, "trust survives decoding")
	assert(Profile.clanCommission(restored, "ClanHrothgar", "Accept"))
	check(
		not Profile.clanCommission(restored, "ClanHrothgar", "Complete"),
		"exploration quest requires discovery"
	)
	restored.Wildlands.Ridge = true
	check(
		Profile.clanCommission(restored, "ClanHrothgar", "Complete"),
		"exploration quest accepts existing discovery"
	)
	local legacy: any = Profile.new()
	legacy.Version, legacy.ClanQuestProgress = 8, nil
	local migrated = assert(Profile.decode(legacy))
	check(
		migrated.Version == 9 and next(migrated.ClanQuestProgress) == nil,
		"v8 migrates with empty quest ledger"
	)
	local invalid: any = Profile.new()
	invalid.ClanQuestProgress = { ClanAstrid = 3 }
	check(Profile.decode(invalid) == nil, "invalid commission stage rejected")
	invalid.ClanQuestProgress = { Unknown = 2 }
	check(Profile.decode(invalid) == nil, "unknown saved commission rejected")
	invalid.ClanQuestProgress = nil
	check(Profile.decode(invalid) == nil, "v9 requires commission ledger")
end
print(string.format("%d core checks passed", count))
