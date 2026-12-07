"""RiftHarvest Chapter II: guarded alchemy expansion for baseline 74f08d7.
Run from C:\\RiftHarvest: python path\\to\\riftharvest_alchemy_update.py
No commits, pushes, cloud saves, or publication are performed.
"""
from pathlib import Path
import subprocess
import sys

ROOT = Path.cwd()
if not (ROOT / 'default.project.json').is_file() or not (ROOT / 'src/shared/Profile.luau').is_file():
    sys.exit('Open PowerShell in C:\\RiftHarvest before running this updater.')

# All replacements are staged in memory and validated before any file is written.
changes = {}

def replace(path, old, new):
    p = ROOT / path
    if p not in changes:
        raw = p.read_bytes()
        changes[p] = (raw, raw.decode('utf-8').replace('\r\n', '\n'))
    raw, text = changes[p]
    if text.count(old) != 1:
        sys.exit(f'STOP: expected one exact source anchor in {path}; found {text.count(old)}. No files changed.')
    changes[p] = (raw, text.replace(old, new, 1))

profile = 'src/shared/Profile.luau'
replace(profile,
    '\tMeal: { Hunger: number, Health: number, Warmth: number? }?,',
    '\tMeal: { Hunger: number, Health: number, Warmth: number?, Mana: number? }?,')
replace(profile,
    '\tVeilTonic = {\n\t\tName = "Veil Tonic",',
    '''\tWayleafRemedy = {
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
		Name = "Veil Tonic",''')
replace(profile,
    '\tVeilTonic = { Item = "VeilTonic", Cost = { Nightleaf = 1, Bogreed = 1 }, Station = "VeilStill" },',
    '''\tWayleafRemedy = { Item = "WayleafRemedy", Cost = { Herbs = 2, Bogreed = 1 }, Station = "VeilStill" },
	NightleafElixir = {
		Item = "NightleafElixir",
		Cost = { Nightleaf = 2, Essence = 1 },
		Station = "VeilStill",
		HerbalistRank = 1,
	},
	VeilTonic = { Item = "VeilTonic", Cost = { Nightleaf = 1, Bogreed = 1 }, Station = "VeilStill" },''')
replace('src/server/RegionService.luau',
    'local recipes = { BrewVeil = "VeilTonic", FuseAbyss = "AbyssalBlood", GloamInlay = "GloamInlay" }',
    '''local recipes = {
	BrewVeil = "VeilTonic",
	FuseAbyss = "AbyssalBlood",
	GloamInlay = "GloamInlay",
	BrewWayleaf = "WayleafRemedy",
	BrewNightleaf = "NightleafElixir",
}''')
replace('src/server/JourneyService.luau',
    '\t\t\tv.Hunger = math.min(Catalog.HungerMax, v.Hunger + meal.Hunger)\n\t\t\tif meal.Warmth then',
    '''\t\t\tv.Hunger = math.min(Catalog.HungerMax, v.Hunger + meal.Hunger)
			if meal.Mana then
				v.Mana = math.min(Catalog.Races[p.Race].Mana, v.Mana + meal.Mana)
			end
			if meal.Warmth then''')
replace('src/client/modules/Journal.luau',
    '\t\t\tinlayRecipe("GloamInlay", "Region")',
    '''\t\t\tlabel("Wayleaf Remedy | 2 Wayleaf + 1 Silver Bogreed | Restores 35 health.")
			choose("Brew Wayleaf Remedy", function()
				request("Region", "BrewWayleaf")
			end)
			label("Nightleaf Elixir | 2 Nightleaf + 1 Refined Essence | Herbalist rank 1 | Restores 45 mana.")
			choose("Brew Nightleaf Elixir", function()
				request("Region", "BrewNightleaf")
			end)
			inlayRecipe("GloamInlay", "Region")''')
replace('src/client/modules/Journal.luau',
    'Prepare remedies at a veil still. Rank 1 unlocks Gloam Inlay.',
    'Prepare remedies at a veil still. Rank 1 unlocks Nightleaf Elixir and Gloam Inlay.')
replace('tests/core.spec.luau',
    'print(string.format("%d core checks passed", count))',
    '''local apothecary = Profile.new()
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
print(string.format("%d core checks passed", count))''')
replace('docs/WILDLANDS.md',
    '## Elemental armor and smithing ranks',
    '''## Expanded herbalism — alchemy remedies

At either regional veil still, brew Wayleaf Remedy (2 Wayleaf + 1 Silver Bogreed; restores 35 health) or Nightleaf Elixir (2 Nightleaf + 1 Refined Essence; Herbalist rank 1; restores up to 45 mana). Each successful brew grants 10 Herbalism XP through the existing region service. Neither restores hunger or clears magical backlash. The elixir does not remove the natural regeneration penalty from Abyssal Blood. Use the items from the Journal pack. These values are initial balance proposals.

Verify the rank gate, material consumption, station distance, full-health/full-mana caps, cooldown and actual item use in Studio. Five additional core assertions cover recipe validation and profile round-trip; they must be run locally before reporting a pass.

## Elemental armor and smithing ranks''')

# Do not modify a file that the developer already has uncommitted changes in.
try:
    status = subprocess.run(['git','status','--porcelain','--', *[str(p.relative_to(ROOT)) for p in changes]], cwd=ROOT, check=True, capture_output=True, text=True)
except (FileNotFoundError, subprocess.CalledProcessError) as error:
    sys.exit(f'STOP: Git status could not be verified: {error}. No files changed.')
if status.stdout.strip():
    sys.exit('STOP: affected files have uncommitted changes. Review or commit those changes first. No files changed.\n' + status.stdout)

for p, (raw, text) in changes.items():
    newline = '\r\n' if b'\r\n' in raw else '\n'
    p.write_bytes(text.replace('\n', newline).encode('utf-8'))
    print('Updated:', p.relative_to(ROOT))
print('\nChanges applied locally. Review git diff, format with StyLua if needed, and run:')
print('  python scripts/rtk.py test python scripts/check.py')
print('Then test brewing and consumption in Roblox Studio. No commit or push performed.')
