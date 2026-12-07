"""RiftHarvest equipment pass, based on commit 2562a4a. Run in repository root."""
from pathlib import Path
import subprocess
import sys

root = Path.cwd()
changes = {}

def read(path):
    if path not in changes:
        changes[path] = (root / path).read_text(encoding='utf-8')
    return changes[path]

def replace(path, old, new):
    data = read(path)
    if data.count(old) != 1:
        raise ValueError(f'{path}: expected one matching anchor, got {data.count(old)}: {old[:100]!r}')
    changes[path] = data.replace(old, new, 1)

p = 'src/shared/Profile.luau'
replace(p, '\tSlot: string?,', '\tSlot: string?,\n\tWeaponStyle: string?,\n\tShieldCompatible: boolean?,')
for name in ['Iron Blade', 'Hardened Blade', 'Irondeep Runeblade']:
    replace(p, f'\t\tName = "{name}",', f'\t\tName = "{name}",\n\t\tShieldCompatible = true,')
replace(p, '\tWardCoat = {\n\t\tName = "Ward Coat",', '''\tGrimhornBattleaxe = {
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
		Name = "Ward Coat",''')
replace(p, '\tWardCoat = { Item = "WardCoat", Cost = { RiftHide = 2, Iron = 1 } },', '''\tWardCoat = { Item = "WardCoat", Cost = { RiftHide = 2, Iron = 1 } },
	GrimhornBattleaxe = { Item = "GrimhornBattleaxe", Cost = { Iron = 3, Riverwood = 2, Earth_Common = 1 }, BlacksmithRank = 1 },
	IronHatchet = { Item = "IronHatchet", Cost = { Iron = 2, Riverwood = 1 } },
	RoundShield = { Item = "RoundShield", Cost = { Iron = 1, Riverwood = 3, RiftHide = 1 } },''')
replace(p, '\tif raw.Version >= 3 then\n\t\tlocal data = raw.Wildlands', '''\tif out.Equipment.Offhand and not Profile.shield(out) then
		return nil
	end
	if raw.Version >= 3 then
		local data = raw.Wildlands''')
replace(p, '\t\tdata.Equipment[item.Slot] = nil\n\tend\n\treturn true\nend\nfunction Profile.equip', '''\t\tdata.Equipment[item.Slot] = nil
		if item.Slot == "Weapon" then
			data.Equipment.Offhand = nil
		end
	end
	return true
end
function Profile.shield(data: Data): Item?
	local weapon = Profile.Items[data.Equipment.Weapon or ""]
	local shield = Profile.Items[data.Equipment.Offhand or ""]
	if data.Role == "Warrior" and weapon and weapon.ShieldCompatible and (not weapon.Role or weapon.Role == data.Role)
		and (data.Inventory[data.Equipment.Weapon or ""] or 0) > 0
		and shield and shield.Slot == "Offhand" and (data.Inventory[data.Equipment.Offhand or ""] or 0) > 0 then
		return shield
	end
	return nil
end
function Profile.equip''')
replace(p, '''\tif data.Equipment[item.Slot] == id then
		data.Equipment[item.Slot] = nil
	else
		data.Equipment[item.Slot] = id
	end
	return true
end
function Profile.rank''', '''\tif data.Equipment[item.Slot] == id then
		data.Equipment[item.Slot] = nil
	else
		if item.Slot == "Offhand" then
			local weapon = Profile.Items[data.Equipment.Weapon or ""]
			if data.Role ~= "Warrior" or not weapon or not weapon.ShieldCompatible or (weapon.Role and weapon.Role ~= data.Role)
				or (data.Inventory[data.Equipment.Weapon or ""] or 0) < 1 then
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
function Profile.rank''')
# Preserve an eligible offhand through an existing one-handed upgrade, but never an incompatible one.
replace(p, '\tfor material, amount in recipe.Cost do\n\t\tProfile.remove(data, material, amount)\n\tend', '''\tlocal previousOffhand = data.Equipment.Offhand
	for material, amount in recipe.Cost do
		Profile.remove(data, material, amount)
	end''')
replace(p, '\t\tdata.Equipment[inheritedSlot] = recipe.Item\n\tend', '''\t\tdata.Equipment[inheritedSlot] = recipe.Item
		if inheritedSlot == "Weapon" and previousOffhand and output.ShieldCompatible then
			data.Equipment.Offhand = previousOffhand
			if not Profile.shield(data) then
				data.Equipment.Offhand = nil
			end
		end
	end''')
p = 'src/shared/Rules.luau'
replace(p, '\tmagical: boolean\n): (number, boolean)', '\tmagical: boolean,\n\tshielded: boolean?\n): (number, boolean)')
replace(p, '\treturn 0.35, false\nend', '\treturn if shielded and not magical then 0.20 else 0.35, false\nend')
p = 'src/server/GameService.luau'
replace(p, 'Rules.guardMultiplier(v.BlockUntil, v.ParryUntil, now, magical)', 'Rules.guardMultiplier(v.BlockUntil, v.ParryUntil, now, magical, Profile.shield(session.data) ~= nil)')
replace(p, '\tlocal equippedWeapon = profile.Equipment.Weapon == id', '\tlocal equippedWeapon = profile.Equipment.Weapon == id or profile.Equipment.Offhand == id')
replace(p, '\t\tProfile.Items[p.Equipment.Weapon or ""]\n\t)', '\t\tProfile.Items[p.Equipment.Weapon or ""],\n\t\tProfile.shield(p)\n\t)')
replace(p, '\t\t\tProfile.Items[session.data.Equipment.Weapon or ""]\n\t\t)', '\t\t\tProfile.Items[session.data.Equipment.Weapon or ""],\n\t\t\tProfile.shield(session.data)\n\t\t)')
replace(p, '\t\t\tstrikePose = ({ "Strike", "Overhead", "Thrust" })[s.swordStep]', '''\t		local weapon = Profile.Items[equipped or ""]
			local axe = weapon and (weapon.WeaponStyle == "Battleaxe" or weapon.WeaponStyle == "Hatchet")
			strikePose = if axe then ({ "Strike", "Overhead", "Strike" })[s.swordStep] else ({ "Strike", "Overhead", "Thrust" })[s.swordStep]''')
p = 'src/server/JourneyService.luau'
replace(p, 'WeaponName = if weapon and (weapon.Ancestry or weapon.Role) then weapon.Name else starter,', 'WeaponName = if weapon and (weapon.Ancestry or weapon.Role or p.Role == "Warrior") then weapon.Name else starter,')
replace(p, '\t\t\tif item.Slot == "Weapon" then\n\t\t\t\tg:applyAppearance(player, h)', '''\t\t\tif item.Slot == "Weapon" or item.Slot == "Offhand" then
				s.attackEpoch = (s.attackEpoch or 0) + 1
				s.swordStep, s.swordLast = nil, nil
				v.BlockUntil, v.ParryUntil = 0, nil
				g:applyAppearance(player, h)''')
replace(p, '\t\telseif item and item.Role then\n\t\t\tsay("This weapon requires the " .. item.Role .. " role.")', '''\t\telseif item and item.Slot == "Offhand" then
			say("A shield requires Warrior and an equipped one-handed weapon.")
		elseif item and item.Role then
			say("This weapon requires the " .. item.Role .. " role.")''')
replace(p, '\t\tv.ParryUntil = if p.Role == "Warrior" then now + 0.20 else nil', '\t\tlocal shield = Profile.shield(p)\n\t\tv.ParryUntil = if p.Role == "Warrior" and not shield then now + 0.20 else nil')
replace(p, '\t\tg.net.Effect:FireAllClients("Prepare", root.CFrame, player.Character, "Guard")\n\t\tsay(if p.Role == "Warrior" then "Parry window open. Guard follows." else "Guard raised.")', '''\t\tg.net.Effect:FireAllClients("Prepare", root.CFrame, player.Character, if shield then "ShieldGuard" else "Guard")
		say(if shield then "Shield raised. Physical damage reduced by 80%." elseif p.Role == "Warrior" then "Parry window open. Guard follows." else "Guard raised.")''')
p = 'src/server/Appearance.luau'
replace(p, 'function Appearance.apply(character, race, stats, style, role, equipped)', 'function Appearance.apply(character, race, stats, style, role, equipped, shield)')
replace(p, 'Weapons.mount(character, folder, race, role, if equipped and equipped.Role ~= role then nil else equipped)', 'Weapons.mount(character, folder, race, role, if equipped and (equipped.Role == role or (not equipped.Role and role == "Warrior")) then equipped else nil, shield)')
p = 'src/server/Weapons.luau'
replace(p, 'function Weapons.mount(character, folder, race, role, equipped)', 'function Weapons.mount(character, folder, race, role, equipped, shield)')
replace(p, 'elseif role == "Warrior" then "Sword"', 'elseif role == "Warrior" then (if equipped and (equipped.WeaponStyle == "Battleaxe" or equipped.WeaponStyle == "Hatchet") then "Axe" else "Sword")')
replace(p, '\tlocal greatblade = kind == "Sword" and ((equipped and equipped.Ancestry) or race) == "Barbarian"', '''\tlocal greatblade = kind == "Sword" and not equipped and race == "Barbarian"
	local heavyAxe = kind == "Axe" and equipped and equipped.WeaponStyle == "Battleaxe"
	local heavy = greatblade or heavyAxe''')
replace(p, '\tlocal waistWeapon = (kind == "Sword" and not greatblade) or kind == "Dagger"', '\tlocal waistWeapon = ((kind == "Sword" or kind == "Axe") and not heavy) or kind == "Dagger"')
replace(p, 'if equipped and (equipped.Ancestry or equipped.Role)\n\t\t\tthen equipped.Name', 'if equipped\n\t\t\tthen equipped.Name')
replace(p, '\tlocal stowOffset = if greatblade', '\tlocal stowOffset = if heavy')
replace(p, 'if greatblade then Vector3.new(0.27, 1.16, 0.27) else Vector3.new(0.23, 0.72, 0.23)', 'if heavy then Vector3.new(0.27, 1.16, 0.27) else Vector3.new(0.23, 0.72, 0.23)')
replace(p, '\t\tlocal shoulder = if greatblade then 0.61 else 0.38\n\t\tfitted("Forged blade", style.blade, CFrame.new(0, shoulder + style.blade.Y / 2, 0), silver, metal)', '''\t\tlocal shoulder = if greatblade then 0.61 else 0.38
		local blade = if not greatblade and race == "Barbarian" then Vector3.new(0.42, 2.5, 0.18) else style.blade
		fitted("Forged blade", blade, CFrame.new(0, shoulder + blade.Y / 2, 0), silver, metal)''')
replace(p, '\telseif kind == "Dagger" then\n\t\tlocal length = style.daggerLength', '''\telseif kind == "Axe" then
		local length = if heavyAxe then 3.3 else 1.95
		local crown = length - 0.45
		fitted("Axe haft", Vector3.new(0.23, length, 0.23), CFrame.new(0, length / 2 - 0.42, 0), oak, wood)
		fitted("Axe collar", Vector3.new(0.36, 0.38, 0.36), CFrame.new(0, crown, 0), bronze, metal)
		for _, sideSign in (if heavyAxe then { -1, 1 } else { 1 }) do
			local width = if heavyAxe then 0.92 else 0.64
			fitted("Axe head", Vector3.new(width, if heavyAxe then 1.32 else 0.94, 0.24), CFrame.new(sideSign * width * 0.55, crown - 0.08, 0), silver, metal)
			fitted("Axe cutting edge", Vector3.new(0.12, if heavyAxe then 1.38 else 1.0, 0.27), CFrame.new(sideSign * width * 1.08, crown - 0.08, 0), Color3.fromRGB(222, 230, 235), metal)
		end
	elseif kind == "Dagger" then
		local length = style.daggerLength''')
replace(p, '\tlocal arrow = {}\n\tif kind == "Bow" then', '''\tif shield and equipped and equipped.ShieldCompatible and role == "Warrior" then
		local forearm = character:FindFirstChild("LeftLowerArm") or character:FindFirstChild("Left Arm")
		if forearm and forearm:IsA("BasePart") then
			local shieldAt = forearm.CFrame * CFrame.new(-0.18, -0.06, -0.38) * CFrame.Angles(0, math.pi / 2, 0)
			local function disk(name, size, shift, tint, material)
				local diskPart = part(name, size, shieldAt * CFrame.new(shift, 0, 0), tint, material, Enum.PartType.Cylinder)
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = forearm, diskPart
				weld.Parent = diskPart
			end
			disk("Shield iron rim", Vector3.new(0.21, 2.25, 2.25), 0, silver, metal)
			disk("Shield oak face", Vector3.new(0.25, 2.03, 2.03), 0, oak, wood)
			disk("Shield boss", Vector3.new(0.44, 0.58, 0.58), 0.13, bronze, metal)
		end
	end
	local arrow = {}
	if kind == "Bow" then''')
p = 'src/client/modules/CombatPose.luau'
replace(p, '\tGuard = {\n', '''\tShieldGuard = {
		{ 0, {} },
		{ 0.08, { left = angles(82, 18, -12), leftElbow = angles(75, 0, 0), right = angles(38, -22, 28), rightElbow = angles(39, 0, 0), core = angles(10, -12, 0), rightHip = angles(-15, 0, 6), leftHip = angles(24, 0, -5), leftKnee = angles(-28, 0, 0) } },
		{ 0.62, { left = angles(82, 18, -12), leftElbow = angles(75, 0, 0), right = angles(38, -22, 28), rightElbow = angles(39, 0, 0), core = angles(10, -12, 0), rightHip = angles(-15, 0, 6), leftHip = angles(24, 0, -5), leftKnee = angles(-28, 0, 0) } },
		{ 0.76, {} },
	},
	Guard = {
''')
p = 'src/client/modules/Journal.luau'
replace(p, 'for _, slot in { "Weapon", "Armor", "Tool" } do', 'for _, slot in { "Weapon", "Offhand", "Armor", "Tool" } do')
p = 'tests/core.spec.luau'
replace(p, 'print(string.format("%d core checks passed", count))', '''do
	local fighter = Profile.new()
	assert(Profile.choose(fighter, "Barbarian"))
	fighter.Role, fighter.Arrived = "Warrior", true
	assert(Profile.add(fighter, "RoundShield", 1))
	assert(Profile.add(fighter, "IronBlade", 1))
	assert(Profile.add(fighter, "GrimhornBattleaxe", 1))
	check(not Profile.equip(fighter, "RoundShield"), "shield refuses implicit starter and empty weapon slot")
	assert(Profile.equip(fighter, "IronBlade"))
	check(Profile.equip(fighter, "RoundShield") and Profile.shield(fighter) ~= nil, "one-handed sword accepts shield")
	local savedFighter = assert(Profile.decode(fighter))
	check(savedFighter.Equipment.Offhand == "RoundShield" and Profile.shield(savedFighter) ~= nil, "valid offhand survives save round trip")
	assert(Profile.equip(fighter, "GrimhornBattleaxe"))
	check(fighter.Equipment.Offhand == nil and fighter.Inventory.RoundShield == 1, "heavy weapon unequips shield without losing it")
	check(not Profile.equip(fighter, "RoundShield"), "two-handed axe rejects shield")
	fighter.Equipment.Offhand = "RoundShield"
	check(Profile.decode(fighter) == nil, "saved incompatible equipment rejected")
	fighter.Equipment.Offhand = nil
	assert(Profile.equip(fighter, "IronBlade"))
	assert(Profile.equip(fighter, "RoundShield"))
	assert(Profile.remove(fighter, "IronBlade", 1))
	check(fighter.Equipment.Offhand == nil and fighter.Inventory.RoundShield == 1, "removing main weapon clears offhand")
	local factor = Rules.guardMultiplier(2, nil, 1, false, true)
	local magicFactor = Rules.guardMultiplier(2, nil, 1, true, true)
	check(factor == 0.20 and magicFactor == 0.35, "shield improves physical guard only")
end
print(string.format("%d core checks passed", count))''')
p = 'tests/game.fixture.luau'
replace(p, 'print(string.format("%d GameService checks passed (mock engine)", n))', '''do
	root.Position = world.villageForge.Position
	s.data.Inventory = { Iron = 6, Riverwood = 6, RiftHide = 1, Earth_Common = 1 }
	s.data.Equipment = {}
	s.data.Role, s.data.Race = "Warrior", "Barbarian"
	s.data.ForgeXP = 30
	request("Craft", "RoundShield")
	request("Craft", "IronHatchet")
	request("Craft", "GrimhornBattleaxe")
	check(s.data.Inventory.RoundShield == 1 and s.data.Inventory.IronHatchet == 1 and s.data.Inventory.GrimhornBattleaxe == 1, "forge makes shield and both axe types")
	request("Equip", "RoundShield")
	check(not s.data.Equipment.Offhand, "server refuses shield without compatible weapon")
	request("Equip", "IronHatchet")
	request("Equip", "RoundShield")
	check(s.data.Equipment.Offhand == "RoundShield", "server equips shield with one-handed axe")
	request("Equip", "GrimhornBattleaxe")
	check(s.data.Equipment.Weapon == "GrimhornBattleaxe" and not s.data.Equipment.Offhand and s.data.Inventory.RoundShield == 1, "server switches to heavy axe without losing shield")
end
print(string.format("%d GameService checks passed (mock engine)", n))''')
p = 'docs/WILDLANDS.md'
changes[p] = read(p).rstrip() + '''\n\n### Equipment specialization — first pass\n\nCraft an Iron War Axe (2 Bog Iron, 1 Riverwood), Ironbound Round Shield (1 Bog Iron, 3 Riverwood, 1 Rift Hide), or Grimhorn Battleaxe (3 Bog Iron, 2 Riverwood, 1 common Earth stone; Blacksmith rank 1) at a forge. Warrior can equip a shield with Iron Blade, Hardened Blade, Irondeep Runeblade, or Iron War Axe. Heavy axe or removing the main weapon automatically unequips the shield without deleting it. G uses a 12-stamina shield guard for the normal 0.65-second guard window, reducing physical damage by 80% after defense; magic retains ordinary guard and shields replace timed parry. Axe attacks reuse slash and overhead animations. Starter weapons remain automatic; actual starter item migration, dual wield, two-handed IK, shield bash and tank specializations remain planned. New equipment uses the existing profile slot map; old game versions do not understand these new items.\n'''

# No files are written until every anchor and cleanliness check succeeds.
try:
    dirty = subprocess.check_output(['git', 'status', '--porcelain', '--', *changes], cwd=root, text=True)
    if dirty.strip():
        sys.exit('Affected files have uncommitted changes. Commit or review them first:\n' + dirty)
    formatter = root / '.tools' / 'stylua.exe'
    if not formatter.is_file():
        sys.exit('Missing .tools/stylua.exe; no files written.')
    originals = {path: (root / path).read_bytes() for path in changes}
    try:
        for path, content in changes.items():
            (root / path).write_text(content, encoding='utf-8')
        subprocess.run([str(formatter), *[path for path in changes if path.endswith('.luau')]], cwd=root, check=True)
    except BaseException:
        for path, content in originals.items():
            (root / path).write_bytes(content)
        raise
    for path in changes:
        print('Updated:', path)
    print('Applied locally. Run python scripts/check.py, then playtest. No commit or push performed.')
except (OSError, subprocess.CalledProcessError) as e:
    sys.exit(str(e))
