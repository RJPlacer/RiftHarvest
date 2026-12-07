"""RiftHarvest: Combat foundations, following the Backpack update.
Adds a three-move Warrior sequence, manual sheathe, timed parry, directional
full-body dodge and larger Barbarian Greatblade. Does not change save schema.
Review and commit existing Backpack changes before running. No git commit/push.
"""
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
if not (ROOT / 'default.project.json').is_file():
    ROOT = Path.cwd()

edits = {}
originals = {}

def replace(path, old, new):
    if path not in edits:
        originals[path] = (ROOT / path).read_bytes()
        edits[path] = originals[path].decode('utf-8').replace('\r\n', '\n')
    if edits[path].count(old) != 1:
        raise RuntimeError(f'{path}: expected one matching source block. No files written; check current version.')
    edits[path] = edits[path].replace(old, new, 1)

def plan():
    p = 'src/shared/Rules.luau'
    replace(p, 'function Rules.validAction(action: any, arg: any): boolean', '''-- Accepted attacks choose their move on the server, not from client payloads.
function Rules.nextSwordStep(previous: number?, last: number?, now: number): number
	if previous == nil or last == nil or now - last > 1.5 or now < last then
		return 1
	end
	return previous % 3 + 1
end

-- A successful physical parry consumes its short window, leaving normal guard.
function Rules.guardMultiplier(blockUntil: number, parryUntil: number?, now: number, magical: boolean): (number, boolean)
	if blockUntil <= now then
		return 1, false
	end
	if not magical and parryUntil ~= nil and parryUntil > now then
		return 0.15, true
	end
	return 0.35, false
end

function Rules.validAction(action: any, arg: any): boolean''')
    replace(p, '\t\t\tor action == "Block"\n', '\t\t\tor action == "Block"\n\t\t\tor action == "Sheathe"\n')

    p = 'src/server/GameService.luau'
    replace(p, '\t\treturn math.max(1, amount - (defense or 0)) * (if v.BlockUntil > now then 0.35 else 1)', '''		local multiplier, parried = Rules.guardMultiplier(v.BlockUntil, v.ParryUntil, now, magical)
		if parried then
			v.ParryUntil = nil
			local root = self:body(player)
			if root then
				self.net.Effect:FireAllClients("Parry", root.CFrame, player.Character)
			end
		end
		return math.max(1, amount - (defense or 0)) * multiplier''')
    replace(p, 'function GameService:releaseAttack(player, s, root, role)', 'function GameService:releaseAttack(player, s, root, role, strikePose)')
    replace(p, '\tself.net.Effect:FireAllClients(role.Effect, root.CFrame, player.Character, m and m.part.Position)', '\tself.net.Effect:FireAllClients(strikePose or role.Effect, root.CFrame, player.Character, m and m.part.Position)')
    replace(p, '\t\t\tself.net.Effect:FireAllClients("Dodge", root.CFrame, player.Character)', '\t\t\tself.net.Effect:FireAllClients("Dodge", root.CFrame, player.Character, arg)')
    replace(p, '\tif action == "Attack" then\n\t\tlocal role = Catalog.Roles[p.Role]', '''	if action == "Sheathe" then
		if p.Role == "" or not Rules.allow(times, "Sheathe", now, 0.3) then
			return
		end
		s.attackEpoch = (s.attackEpoch or 0) + 1
		s.swordStep, s.swordLast = nil, nil
		Weapons.stow(player.Character)
		self:send(player, "Weapon sheathed. Strike to draw it again.")
	elseif action == "Attack" then
		local role = Catalog.Roles[p.Role]''')
    replace(p, '\t\tlocal veilReady = s.veilReady\n\t\tself:drawWeapon', '''		local veilReady = s.veilReady
		local attackEpoch, equipped = s.attackEpoch, p.Equipment.Weapon
		local strikePose = role.Effect
		if roleId == "Warrior" then
			s.swordStep = Rules.nextSwordStep(s.swordStep, s.swordLast, now)
			s.swordLast = now
			strikePose = ({ "Strike", "Overhead", "Thrust" })[s.swordStep]
		end
		self:drawWeapon''')
    replace(p, '\t\tself.net.Effect:FireAllClients("Prepare", root.CFrame, character, role.Effect)', '\t\tself.net.Effect:FireAllClients("Prepare", root.CFrame, character, strikePose)')
    replace(p, '\t\t\t\tor s.veilReady ~= veilReady\n', '\t\t\t\tor s.veilReady ~= veilReady\n\t\t\t\tor s.attackEpoch ~= attackEpoch\n\t\t\t\tor s.data.Equipment.Weapon ~= equipped\n')
    replace(p, '\t\t\tself:releaseAttack(player, s, current, role)', '\t\t\tself:releaseAttack(player, s, current, role, strikePose)')
    replace(p, '\t\tsession.fishing = nil\n\t\tsession.weatherCovered = nil', '\t\tsession.fishing = nil\n\t\tsession.attackEpoch = (session.attackEpoch or 0) + 1\n\t\tsession.swordStep, session.swordLast = nil, nil\n\t\tif session.vitals then\n\t\t\tsession.vitals.ParryUntil = nil\n\t\t\tsession.vitals.BlockUntil = 0\n\t\tend\n\t\tsession.weatherCovered = nil')
    replace(p, '\tsession.vitals = nil\n\tsession.miasmaWardUntil = nil', '\tsession.vitals = nil\n\tsession.attackEpoch = (session.attackEpoch or 0) + 1\n\tsession.swordStep, session.swordLast = nil, nil\n\tsession.miasmaWardUntil = nil')

    p = 'src/server/JourneyService.luau'
    replace(p, '\t\tv.BlockUntil = now + 0.65\n\t\tlocal root = g:body(player)', '''		v.BlockUntil = now + 0.65
		v.ParryUntil = if p.Role == "Warrior" then now + 0.20 else nil
		local root = g:body(player)''')
    replace(p, '\t\tsay("Guard raised.")', '\t\tsay(if p.Role == "Warrior" then "Parry window open. Guard follows." else "Guard raised.")')

    p = 'src/server/Weapons.luau'
    replace(p, '\t\tblade = Vector3.new(0.47, 2.79, 0.17),', '\t\tblade = Vector3.new(0.66, 4.05, 0.23),')
    replace(p, '\tlocal waistWeapon = kind == "Sword" or kind == "Dagger"', '''	local greatblade = kind == "Sword" and ((equipped and equipped.Ancestry) or race) == "Barbarian"
	local waistWeapon = (kind == "Sword" and not greatblade) or kind == "Dagger"''')
    replace(p, '\tlocal stowOffset = if waistWeapon\n', '\tlocal stowOffset = if greatblade\n\t\tthen CFrame.new(0.15, -0.65, 0.5 * torso.Size.Z + 0.28) * CFrame.Angles(0, 0, -0.72)\n\t\telseif waistWeapon\n')
    replace(p, '\tlocal handle =\n\t\tpart("Rift" .. kind .. "Grip", Vector3.new(0.23, 0.72, 0.23), torso.CFrame * stowOffset, oak, wood)', '''	local handle = part(
		"Rift" .. kind .. "Grip",
		if greatblade then Vector3.new(0.27, 1.16, 0.27) else Vector3.new(0.23, 0.72, 0.23),
		torso.CFrame * stowOffset,
		oak,
		wood
	)''')
    replace(p, '\t\tfitted("Forged blade", style.blade, CFrame.new(0, 0.38 + style.blade.Y / 2, 0), silver, metal)', '''		local shoulder = if greatblade then 0.61 else 0.38
		fitted("Forged blade", style.blade, CFrame.new(0, shoulder + style.blade.Y / 2, 0), silver, metal)
		if greatblade then
			fitted("Greatblade fuller", Vector3.new(0.12, style.blade.Y * 0.83, 0.03), CFrame.new(0, shoulder + style.blade.Y * 0.45, -0.13), bronze, metal)
		end''')
    replace(p, '\t\t\tCFrame.new(0, 0.36, 0),\n\t\t\tbronze,', '\t\t\tCFrame.new(0, if greatblade then 0.59 else 0.36, 0),\n\t\t\tbronze,')
    replace(p, '\t\t\tCFrame.new(0, -0.37, 0),', '\t\t\tCFrame.new(0, if greatblade then -0.59 else -0.37, 0),')

    p = 'src/client/modules/CombatPose.luau'
    replace(p, '\tArrow = {\n', '''	Overhead = {
		{ 0, {} },
		{ 0.10, { right = angles(149, 8, 22), rightElbow = angles(52, 0, 0), left = angles(126, -12, -28), leftElbow = angles(35, 0, 0), core = angles(-13, -8, 0), grip = angles(-12, 0, 12), rightHip = angles(-16, 0, 8), leftHip = angles(14, 0, -6) } },
		{ 0.21, { right = angles(52, -8, -7), rightElbow = angles(10, 0, 0), left = angles(48, 8, -10), leftElbow = angles(15, 0, 0), core = angles(29, 3, 0), grip = angles(-56, 0, -4), rightHip = angles(28, 0, 8), leftHip = angles(-18, 0, -5), rightKnee = angles(-29, 0, 0) } },
		{ 0.37, { right = angles(37, -8, -5), left = angles(30, 8, -13), core = angles(15, 0, 0), grip = angles(-34, 0, -5) } },
		{ 0.60, {} },
	},
	Thrust = {
		{ 0, {} },
		{ 0.10, { right = angles(43, 25, 21), rightElbow = angles(76, 0, 0), left = angles(50, -16, -31), leftElbow = angles(46, 0, 0), core = angles(-7, 24, 0), grip = angles(-71, 0, 4), leftHip = angles(14, 0, -6), rightHip = angles(-16, 0, 6) } },
		{ 0.21, { right = angles(95, -12, -5), rightElbow = angles(2, 0, 0), left = angles(76, 9, -15), leftElbow = angles(12, 0, 0), core = angles(24, -19, 0), grip = angles(-88, 0, -4), rightHip = angles(44, 0, 4), rightKnee = angles(-34, 0, 0), leftHip = angles(-27, 0, -4) } },
		{ 0.36, { right = angles(67, -4, 8), rightElbow = angles(27, 0, 0), left = angles(46, 4, -21), core = angles(10, -8, 0), grip = angles(-67, 0, 0) } },
		{ 0.59, {} },
	},
	Arrow = {
''')
    replace(p, '''	Dodge = {
		{ 0, {} },
		{ 0.09, { core = angles(23, 0, 0), right = angles(25, -4, 7), left = angles(23, 4, -7) } },
		{ 0.32, {} },
	},''', '''	Dodge = {
		{ 0, {} },
		{ 0.055, { core = angles(24, 0, -5), right = angles(-32, 0, 15), left = angles(64, 0, -12), rightElbow = angles(55, 0, 0), leftElbow = angles(65, 0, 0), rightHip = angles(53, 0, 5), leftHip = angles(-32, 0, -4), rightKnee = angles(-72, 0, 0), leftKnee = angles(-18, 0, 0), rightAnkle = angles(20, 0, 0), leftAnkle = angles(-12, 0, 0) } },
		{ 0.145, { core = angles(34, 0, 6), right = angles(59, 0, 10), left = angles(-28, 0, -12), rightElbow = angles(62, 0, 0), leftElbow = angles(42, 0, 0), rightHip = angles(-38, 0, 5), leftHip = angles(51, 0, -5), rightKnee = angles(-18, 0, 0), leftKnee = angles(-67, 0, 0), leftAnkle = angles(20, 0, 0) } },
		{ 0.24, { core = angles(15, 0, 0), right = angles(25, 0, 9), left = angles(31, 0, -9), rightHip = angles(19, 0, 5), leftHip = angles(21, 0, -5), rightKnee = angles(-34, 0, 0), leftKnee = angles(-34, 0, 0) } },
		{ 0.36, {} },
	},
	DodgeBack = {
		{ 0, {} },
		{ 0.075, { core = angles(-16, 0, 0), right = angles(60, 0, 12), left = angles(48, 0, -13), rightElbow = angles(44, 0, 0), leftElbow = angles(45, 0, 0), rightHip = angles(-43, 0, 4), leftHip = angles(30, 0, -5), rightKnee = angles(-35, 0, 0), leftKnee = angles(-49, 0, 0) } },
		{ 0.17, { core = angles(-23, 0, 0), right = angles(24, 0, 18), left = angles(65, 0, -15), rightHip = angles(24, 0, 4), leftHip = angles(-46, 0, -4), rightKnee = angles(-54, 0, 0), leftKnee = angles(-24, 0, 0) } },
		{ 0.26, { core = angles(5, 0, 0), rightHip = angles(18, 0, 0), leftHip = angles(18, 0, 0), rightKnee = angles(-33, 0, 0), leftKnee = angles(-33, 0, 0) } },
		{ 0.36, {} },
	},
	DodgeLeft = {
		{ 0, {} },
		{ 0.08, { core = angles(12, 0, -24), right = angles(32, 0, 26), left = angles(45, 0, -40), rightElbow = angles(52, 0, 0), leftElbow = angles(34, 0, 0), rightHip = angles(20, 0, 22), leftHip = angles(-16, 0, -45), rightKnee = angles(-47, 0, 0), leftKnee = angles(-20, 0, 0) } },
		{ 0.19, { core = angles(16, 0, -18), right = angles(49, 0, 15), left = angles(27, 0, -28), rightHip = angles(-12, 0, 35), leftHip = angles(25, 0, -12), rightKnee = angles(-18, 0, 0), leftKnee = angles(-51, 0, 0) } },
		{ 0.36, {} },
	},
	DodgeRight = {
		{ 0, {} },
		{ 0.08, { core = angles(12, 0, 24), left = angles(32, 0, -26), right = angles(45, 0, 40), leftElbow = angles(52, 0, 0), rightElbow = angles(34, 0, 0), leftHip = angles(20, 0, -22), rightHip = angles(-16, 0, 45), leftKnee = angles(-47, 0, 0), rightKnee = angles(-20, 0, 0) } },
		{ 0.19, { core = angles(16, 0, 18), left = angles(49, 0, -15), right = angles(27, 0, 28), leftHip = angles(-12, 0, -35), rightHip = angles(25, 0, 12), leftKnee = angles(-18, 0, 0), rightKnee = angles(-51, 0, 0) } },
		{ 0.36, {} },
	},''')
    replace(p, '\tgrip = { "RiftGrip" },\n}', '''	grip = { "RiftGrip" },
	rightHip = { "RightHip", "Right Hip" },
	leftHip = { "LeftHip", "Left Hip" },
	rightKnee = { "RightKnee" },
	leftKnee = { "LeftKnee" },
	rightAnkle = { "RightAnkle" },
	leftAnkle = { "LeftAnkle" },
}''')
    # Do not freeze walking legs on unrelated upper-body attacks. Only bind joints used by the selected track.
    replace(p, '\tfor id, names in pairs(if mounted then mountedBones else boneNames) do\n\t\tfor _, name in names do', '''	for id, names in pairs(if mounted then mountedBones else boneNames) do
		local used = false
		for _, frame in frames do
			if frame[2][id] then
				used = true
				break
			end
		end
		if not used then
			continue
		end
		for _, name in names do''')

    p = 'src/client/modules/Effects.luau'
    replace(p, '\telseif kind == "Arrow" or kind == "Spell" or kind == "Radiance" then', '''	elseif kind == "Overhead" then
		local tint = Color3.fromRGB(239, 230, 188)
		for i = 1, 10 do
			local a = -0.95 + i * 0.19
			local at = cf * CFrame.new(0.18, 0.5 + math.sin(a) * 3, -math.cos(a) * 3.8) * CFrame.Angles(-a, 0, 0)
			local p = piece("Overhead arc", Vector3.new(0.16, 0.14, 0.85), at, tint, 0.24)
			tween(p, 0.22, { Transparency = 1 })
		end
	elseif kind == "Thrust" then
		local p = piece("Thrust trail", Vector3.new(0.12, 0.12, 4.1), cf * CFrame.new(0.2, 0.7, -2.8), Color3.fromRGB(239, 230, 188), 0.19)
		tween(p, 0.17, { Transparency = 1, Size = Vector3.new(0.04, 0.04, 0.8) })
	elseif kind == "Parry" then
		motes(cf * CFrame.new(0, 0.6, -1.8), Color3.fromRGB(250, 217, 135), 8, 1.5)
	elseif kind == "Arrow" or kind == "Spell" or kind == "Radiance" then''')
    replace(p, '\t\tCombatPose.play(character, "Dodge")', '''		local pose = if destination == "Back" then "DodgeBack"
			elseif destination == "Left" then "DodgeLeft"
			elseif destination == "Right" then "DodgeRight"
			else "Dodge"
		CombatPose.play(character, pose)''')

    p = 'src/client/Main.client.luau'
    replace(p, 'ContextActionService:BindAction("Guard", action, true, Enum.KeyCode.G, Enum.KeyCode.ButtonL1)', '''ContextActionService:BindAction("Guard", action, true, Enum.KeyCode.G, Enum.KeyCode.ButtonL1)
ContextActionService:BindAction("Sheathe", action, true, Enum.KeyCode.H)
ContextActionService:SetTitle("Sheathe", "Sheathe")
ContextActionService:SetPosition("Sheathe", UDim2.new(1, -105, 1, -410))''')
    replace(p, 'F / Strike to attack. Q / Ancestry: skill. Shift / Dodge: evade (30 stamina).', 'F / Strike: attack. H / Sheathe: stow. Q / Ancestry: skill. Shift / Dodge: evade (30 stamina).')

    p = 'tests/core.spec.luau'
    replace(p, 'print(string.format("%d core checks passed", count))', '''check(Rules.nextSwordStep(nil, nil, 10) == 1, "Warrior begins with a horizontal slash")
check(Rules.nextSwordStep(1, 10, 10.7) == 2 and Rules.nextSwordStep(2, 10.7, 11.4) == 3, "Warrior sequence advances through overhead and thrust")
check(Rules.nextSwordStep(3, 10, 10.7) == 1 and Rules.nextSwordStep(2, 10, 12) == 1, "Warrior sequence wraps and resets after idle")
local parryFactor, consumedParry = Rules.guardMultiplier(10.65, 10.20, 10.1, false)
check(parryFactor == 0.15 and consumedParry, "timed physical parry reduces damage and consumes the window")
local lateGuard, lateConsumed = Rules.guardMultiplier(10.65, 10.20, 10.3, false)
check(lateGuard == 0.35 and not lateConsumed, "late guard retains ordinary damage reduction")
local magicGuard, magicConsumed = Rules.guardMultiplier(10.65, 10.20, 10.1, true)
check(magicGuard == 0.35 and not magicConsumed, "magical damage cannot consume the physical parry")
local expiredGuard, expiredConsumed = Rules.guardMultiplier(10.65, 10.20, 10.7, false)
check(expiredGuard == 1 and not expiredConsumed, "expired guard provides no damage reduction")
check(Rules.validAction("Sheathe", nil) and not Rules.validAction("Sheathe", "Weapon"), "sheathe accepts no client weapon or damage payload")
print(string.format("%d core checks passed", count))''')

    p = 'tests/game.fixture.luau'
    replace(p, 'print(string.format("%d GameService checks passed (mock engine)", n))', '''-- Actual server attack routing and manual sheathe cancellation.
s.data.Role = "Warrior"
s.data.Equipment.Weapon = nil
s.swordStep, s.swordLast = nil, nil
holdAttack = true
request("Attack")
local sheathedWindup = pendingAttack
local beforeSheatheEffects = #effects
request("Sheathe")
sheathedWindup()
check(s.swordStep == nil and #effects == beforeSheatheEffects, "sheathe cancels a pending attack and resets the sequence")
holdAttack = false
request("Attack")
check(s.swordStep == 1 and effects[#effects] == "Strike", "server selects the first sword strike")
request("Attack")
request("Attack")
check(s.swordStep == 3 and effects[#effects] == "Thrust", "server routes the third attack to thrust effects")
now += 2
request("Attack")
check(s.swordStep == 1 and effects[#effects] == "Strike", "idle sword sequence resets to the first strike")
print(string.format("%d GameService checks passed (mock engine)", n))''')

    p = 'docs/WILDLANDS.md'
    originals[p] = (ROOT / p).read_bytes()
    doc = originals[p].decode('utf-8').replace('\r\n', '\n')
    if '## Combat foundations' in doc:
        raise RuntimeError('Combat foundations documentation already exists.')
    edits[p] = doc.rstrip() + '''\n\n## Combat foundations\n\nWarriors cycle through a horizontal slash, overhead slash and thrust on accepted attacks. The sequence resets after 1.5 seconds between attacks. Existing range, damage, stamina, cooldown and line-of-sight rules remain unchanged. H (or the touch Sheathe action) manually stows the weapon and invalidates a pending attack; strike to draw it again. Crafted gear can still be unequipped to the automatic ancestral starter, which is not a separate owned item. The Barbarian Greatblade is longer, has an extended handle and rests on the back when stowed. The current procedural joint poses approximate two-handed motions; true two-hand IK is not yet implemented.\n\nG retains the 12-stamina guard. Warriors gain a 0.20-second physical parry window within the existing 0.65-second guard; the first valid physical parry reduces post-defense damage to 15%, consumes the parry window, and shows feedback. Other guarded hits use the existing 35% multiplier. Direction-aware dodge poses include arm, torso, hip, knee and ankle movement where the rig has those joints; server distance, collision and evade duration are unchanged.\n\nAcceptance: test three consecutive strikes, idle reset, manual sheathe during windup, crafted weapon unequip fallback, Warrior parry timing and stamina, and dodge in four directions on R15 and R6. Inspect other roles, mounting, mobile controls, multiplayer replication and visual clipping. Shields, real unarmed inventory mode, axes/dual axes, tank role and authored animations remain separate work.\n'''


def main():
    if not (ROOT / '.git').exists() or not (ROOT / 'src/client/modules/Backpack.luau').is_file():
        raise RuntimeError('Open the RiftHarvest project with the Backpack update applied first.')
    plan()
    status = subprocess.check_output(['git', 'status', '--porcelain', '--', *edits], cwd=ROOT, text=True).strip()
    if status:
        raise RuntimeError('Affected files have uncommitted changes. Review and commit the Backpack update first.\n' + status)
    try:
        for name, contents in edits.items():
            (ROOT / name).write_bytes(contents.encode('utf-8'))
        formatter = ROOT / '.tools' / 'stylua.exe'
        if formatter.is_file():
            subprocess.run([str(formatter), *[n for n in edits if n.endswith('.luau')]], cwd=ROOT, check=True)
            print('StyLua formatting completed.')
        else:
            print('StyLua not found; run formatter before testing.')
    except Exception:
        for name, contents in originals.items():
            (ROOT / name).write_bytes(contents)
        raise
    for name in edits:
        print('Updated:', name)
    print('Applied locally. Run python scripts/check.py and playtest. No commit or push performed.')

if __name__ == '__main__':
    try:
        main()
    except (OSError, RuntimeError, subprocess.CalledProcessError) as exc:
        print('Update stopped:', exc, file=sys.stderr)
        sys.exit(1)
