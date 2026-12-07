"""RiftHarvest Chapter II: Storm and Magnetism. Run from C:\\RiftHarvest.
Target: main commit 1429db6 (Alchemy). No commit, push, or cloud changes.
"""
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
# Allow running the downloaded script from another directory.
if not (ROOT / 'default.project.json').is_file():
    ROOT = Path.cwd()

def git(*args):
    return subprocess.check_output(['git', *args], cwd=ROOT, text=True).strip()

edits = {}
def replace(path, old, new):
    if path not in edits:
        p = ROOT / path
        edits[path] = p.read_text(encoding='utf-8')
    src = edits[path]
    if src.count(old) != 1:
        raise RuntimeError(f'Expected exactly one original anchor in {path}; update not applied. Check your current commit.')
    edits[path] = src.replace(old, new, 1)

try:
    if not (ROOT / 'src/shared/Profile.luau').exists():
        raise RuntimeError('Run this script from the existing RiftHarvest project root.')
    base = git('rev-parse', 'HEAD')
    if not base.startswith('1429db6'):
        raise RuntimeError(f'Expected alchemy commit 1429db6, found {base[:12]}. No files changed.')
    p = 'src/shared/Profile.luau'
    replace(p, '\tGrowthEssence = {\n', '''\tStorm_Common = {
\t\tName = "Storm Mana Stone",
\t\tKind = "Mana Stone",
\t\tElement = "Storm",
\t\tQuality = "Common",
\t\tPurity = 68,
\t\tEnergy = 12,
\t\tCorruption = 8,
\t\tDescription = "Harvested from the guarded Storm Scar in Grimhorn.",
\t},
\tMagnetismEssence = {
\t\tName = "Magnetism Essence",
\t\tKind = "Raw Essence",
\t\tElement = "Earth / Storm",
\t\tQuality = "Uncommon",
\t\tPurity = 69,
\t\tEnergy = 18,
\t\tCorruption = 6,
\t\tDescription = "A stable Earth and Storm fusion used to enhance a Grimhorn Stormstaff.",
\t},
\tGrowthEssence = {
''')
    replace(p, '\tDawnboundCrozier = {\n', '''\tMagnetizedStormstaff = {
\t\tName = "Magnetized Stormstaff",
\t\tKind = "Weapon",
\t\tQuality = "Rare",
\t\tElement = "Earth / Storm",
\t\tSlot = "Weapon",
\t\tUnique = true,
\t\tRole = "Mage",
\t\tAncestry = "Barbarian",
\t\tPower = 8,
\t\tDescription = "A Mage focus with 8 magic power. Barbarians retain their 3-point ancestral bonus.",
\t},
\tDawnboundCrozier = {
''')
    replace(p, '\tGrowth = { Item = "GrowthEssence", Cost = { Nature_Common = 1, Earth_Common = 1 }, Station = "Refinery" },', '''\tGrowth = { Item = "GrowthEssence", Cost = { Nature_Common = 1, Earth_Common = 1 }, Station = "Refinery" },
\tMagnetism = {
\t\tItem = "MagnetismEssence",
\t\tCost = { Earth_Common = 1, Storm_Common = 1 },
\t\tStation = "Refinery",
\t},
\tMagnetizedStormstaff = {
\t\tItem = "MagnetizedStormstaff",
\t\tCost = { GrimhornFocus = 1, MagnetismEssence = 1, Iron = 1 },
\t\tBlacksmithRank = 2,
\t\tUpgrades = "GrimhornFocus",
\t},''')
    p = 'src/server/Highlands.luau'
    replace(p, '\tworld.nodes.GrimhornEarth = { part = deposit, item = "Earth_Common", ready = 0 }', '''\tworld.nodes.GrimhornEarth = { part = deposit, item = "Earth_Common", ready = 0 }
\t-- The existing Rift Stalker is within the server's 24-stud guard radius of both nodes.
\tlocal stormDeposit = block(
\t\t"Infested Storm stone", -4, 2.2, 696, 1.8, 4, 1.8,
\t\tColor3.fromRGB(126, 206, 255), Enum.Material.Neon
\t)
\tstormDeposit.CFrame *= CFrame.Angles(0, 0.4, -0.2)
\tstormDeposit.CanCollide = false
\tstormDeposit.CanQuery = false
\tworld.nodes.GrimhornStorm = { part = stormDeposit, item = "Storm_Common", ready = 0 }''')
    p = 'src/server/WildlandsService.luau'
    replace(p, 'Nature and Earth form stable Growth Essence.', 'Combine Nature and Earth for Growth, or Earth and Storm for Magnetism.')
    p = 'src/client/modules/Journal.luau'
    replace(p, '\t\t\t\tinlayRecipe("BriarInlay", "Wildlands")', '''\t\t\t\tinlayRecipe("Magnetism", "Wildlands")
\t\t\t\tinlayRecipe("BriarInlay", "Wildlands")''')
    replace(p, '\t\t\t\t\t\t.. item.Description\n\t\t\t\t)\n\t\t\t\tif item.Slot then', '''\t\t\t\t\t\t.. item.Description
\t\t\t\t)
\t\t\t\tif item.Element then
\t\t\t\t\tlabel("Element: " .. item.Element)
\t\t\t\tend
\t\t\t\tif item.Purity ~= nil and item.Energy ~= nil and item.Corruption ~= nil then
\t\t\t\t\tlabel(string.format("Purity %d | Energy %d | Corruption %d", item.Purity, item.Energy, item.Corruption))
\t\t\t\tend
\t\t\t\tif item.Slot then''')
    p = 'tests/core.spec.luau'
    replace(p, 'print(string.format("%d core checks passed", count))', '''local stormSmith = Profile.new()
assert(Profile.choose(stormSmith, "Barbarian"))
stormSmith.Role = "Mage"
assert(Profile.add(stormSmith, "Earth_Common", 1) and Profile.add(stormSmith, "Storm_Common", 1))
check(not Profile.craft(stormSmith, "Magnetism") and stormSmith.Inventory.Storm_Common == 1, "Magnetism requires a refinery")
check(Profile.craft(stormSmith, "Magnetism", "Refinery") and stormSmith.Inventory.MagnetismEssence == 1 and not stormSmith.Inventory.Earth_Common and not stormSmith.Inventory.Storm_Common, "Magnetism consumes one Earth and one Storm stone")
check(not Profile.craft(stormSmith, "Magnetism", "Refinery") and stormSmith.Inventory.MagnetismEssence == 1, "fusion cannot duplicate without materials")
assert(Profile.add(stormSmith, "GrimhornFocus", 1) and Profile.add(stormSmith, "Iron", 1))
assert(Profile.equip(stormSmith, "GrimhornFocus"))
stormSmith.ForgeXP = 69
check(not Profile.craft(stormSmith, "MagnetizedStormstaff") and stormSmith.Inventory.GrimhornFocus == 1 and stormSmith.Inventory.MagnetismEssence == 1, "Stormstaff upgrade requires Blacksmith rank two")
stormSmith.ForgeXP = 70
check(Profile.craft(stormSmith, "MagnetizedStormstaff") and stormSmith.Equipment.Weapon == "MagnetizedStormstaff" and not stormSmith.Inventory.GrimhornFocus and not stormSmith.Inventory.MagnetismEssence and not stormSmith.Inventory.Iron, "Stormstaff upgrade consumes materials and preserves equipped slot")
local reloadedStorm = assert(Profile.decode(stormSmith))
check(reloadedStorm.Version == 7 and reloadedStorm.Equipment.Weapon == "MagnetizedStormstaff", "Storm equipment survives the existing profile schema")
local nonMage = Profile.new()
nonMage.Role = "Warrior"
assert(Profile.add(nonMage, "MagnetizedStormstaff", 1))
check(not Profile.equip(nonMage, "MagnetizedStormstaff"), "Stormstaff remains Mage-only")
print(string.format("%d core checks passed", count))''')
    p = 'tests/game.fixture.luau'
    replace(p, 'print(string.format("%d GameService checks passed (mock engine)", n))', '''-- Storm resource and crafting use the same authoritative paths as existing nodes.
s.data.Inventory = { Earth_Common = 1 }
s.data.Equipment.Weapon = nil
s.data.Race, s.data.Role, s.data.Arrived = "Barbarian", "Mage", true
local stormNode = { part = { Position = Vector3.new(4, 3, 696) }, item = "Storm_Common", ready = 0 }
world.nodes.GrimhornStorm = stormNode
root.Position = stormNode.part.Position
monsters.nearest = function()
\treturn m
end
request("Gather", "GrimhornStorm")
check(not s.data.Inventory.Storm_Common and stormNode.ready == 0, "living guard blocks Storm harvesting")
monsters.nearest = function()
\treturn nil
end
request("Gather", "GrimhornStorm")
request("Gather", "GrimhornStorm")
check(s.data.Inventory.Storm_Common == 1 and stormNode.ready > now, "Storm harvest shares the existing node cooldown")
root.Position = village
request("Wildlands", "Magnetism")
check(s.data.Inventory.Storm_Common == 1 and not s.data.Inventory.MagnetismEssence, "remote Magnetism fusion spends nothing")
root.Position = world.highlands.refinery.Position
request("Wildlands", "Magnetism")
check(s.data.Inventory.MagnetismEssence == 1 and not s.data.Inventory.Storm_Common, "nearby refinery produces Magnetism")
assert(Profile.add(s.data, "GrimhornFocus", 1) and Profile.add(s.data, "Iron", 1))
s.data.ForgeXP = 70
assert(Profile.equip(s.data, "GrimhornFocus"))
local beforeStormMagic = Journey.stats(s.data).Magic
root.Position = world.villageForge.Position
request("Craft", "MagnetizedStormstaff")
check(s.data.Equipment.Weapon == "MagnetizedStormstaff" and Journey.stats(s.data).Magic == beforeStormMagic + 3, "forge equips the upgraded Stormstaff and increases magic power by three")
print(string.format("%d GameService checks passed (mock engine)", n))''')
    p = 'docs/WILDLANDS.md'
    replace(p, '## Elemental armor and smithing ranks', '''## Storm energy and Magnetism

The Storm Scar north of the Old Watch contains a blue Storm mana stone alongside the Earth deposit. The existing Grimhorn Rift Stalker guards both. The server checks proximity, nearby monsters, pack capacity and the shared 20-second node cooldown before granting a stone. Storm cannot substitute for the First Fracture's original Nature/Earth offering.

At the copper refinery, combine one Earth and one Storm mana stone to make one Magnetism Essence. At a forge, Blacksmith rank 2 (70 XP) unlocks the Magnetized Stormstaff: one Grimhorn Stormstaff, one Magnetism Essence and one Bog Iron. The upgraded Mage focus adds 8 magic power (three more than the original) and retains the Barbarian ancestry bonus. Upgrading an equipped staff replaces it in the same slot. Journal pack entries display elemental metadata where defined. Purity, energy and corruption are catalog properties, not a new dynamic instability simulation.

This update adds seven core and five mock-engine checks. Run the full test suite and verify both guarded deposits, refinement, equipment and Journal presentation in an unassisted Studio playthrough before marking the feature complete. The existing profile schema and local-only saving remain unchanged.

## Elemental armor and smithing ranks''')
    # Validate every path before writing any files. Ignore unrelated untracked updater files.
    dirty = git('status', '--porcelain', '--', *edits.keys())
    if dirty:
        raise RuntimeError('Affected files have uncommitted changes:\n' + dirty)
    originals = {path: (ROOT / path).read_bytes() for path in edits}
    try:
        for path, content in edits.items():
            (ROOT / path).write_text(content, encoding='utf-8', newline='\n')
            print('Updated:', path)
        formatter = ROOT / '.tools' / 'stylua.exe'
        if formatter.is_file():
            subprocess.run([str(formatter), *[p for p in edits if p.endswith('.luau')]], cwd=ROOT, check=True)
            print('StyLua formatting completed.')
        else:
            print('StyLua not found; format the modified Luau files manually.')
    except BaseException:
        for path, content in originals.items():
            (ROOT / path).write_bytes(content)
        raise
    print('\nApplied locally. Run: python scripts/check.py')
    print('Review git diff and playtest before committing. No commit or push performed.')
except (RuntimeError, OSError, subprocess.CalledProcessError) as error:
    print(f'Update stopped: {error}', file=sys.stderr)
    sys.exit(1)
