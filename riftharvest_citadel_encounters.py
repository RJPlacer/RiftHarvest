"""RiftHarvest 18.1: bounded citadel encounters; apply from repository root."""
import argparse
from datetime import datetime
from pathlib import Path
import shutil
import subprocess
import sys

MARK = '[Origins18.1]'
F = Path('src/server/FallenKingdom.luau')
M = Path('src/server/MonsterService.luau')
G = Path('src/server/GameService.luau')
D = Path('docs/WILDLANDS.md')
REGISTER = r'''
-- [Origins18.1] Register ordinary enemies only after the citadel is built.
-- The existing guard spawning path handles combat, death and respawn.
local function registerCitadelEncounters(world, group)
	local castle = assert(group:FindFirstChild("Accessible royal citadel"))
	local floorRay = RaycastParams.new()
	floorRay.FilterType = Enum.RaycastFilterType.Include
	floorRay.FilterDescendantsInstances = { castle }
	floorRay.RespectCanCollide = true
	local terrainRay = RaycastParams.new()
	terrainRay.FilterType = Enum.RaycastFilterType.Include
	terrainRay.FilterDescendantsInstances = { workspace.Terrain }
	terrainRay.IgnoreWater = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { world.root }
	local encounters = {
		{ kind = "Fallen Royal Guard", x = -74, y = 46, z = -306 },
		{ kind = "Throne Hall Revenant", x = -98, y = 46, z = -306 },
		{ kind = "Dungeon Gaoler", x = -119, y = 35, z = -307 },
		{ kind = "Crypt Watcher", x = -101, y = 35, z = -307 },
	}
	local count = 0
	for _, site in encounters do
		local ground = Vector3.new(site.x, site.y, site.z)
		local hit = workspace:Raycast(ground + Vector3.new(0, 0.4, 0), Vector3.new(0, -0.8, 0), floorRay)
		local clear = hit ~= nil and math.abs(hit.Position.Y - site.y) < 0.12
		local rock = workspace:Raycast(ground + Vector3.new(0, 7.2, 0), Vector3.new(0, -7.1, 0), terrainRay)
		if rock then
			clear = false
		end
		for _, obj in workspace:GetPartBoundsInBox(CFrame.new(ground + Vector3.new(0, 3.65, 0)), Vector3.new(4.4, 7, 4.4), overlap) do
			if obj.CanCollide then
				clear = false
				break
			end
		end
		if clear then
			table.insert(world.guards, {
				position = ground + Vector3.new(0, 3.15, 0),
				kind = site.kind,
				citadel = true,
			})
			count += 1
		else
			warn("[Origins18.1] Skipped obstructed encounter:", site.kind, ground)
		end
	end
	world.root:SetAttribute("CitadelEncounterCount", count)
	local report = string.format("[Origins18.1] Citadel encounters registered: %d/%d", count, #encounters)
	if count == #encounters then
		print(report)
	else
		warn(report)
	end
end

'''
SUPPORT = r'''
-- [Origins18.1] Flat-level citadel enemies must stay on their own floor.
local function citadelStepAllowed(world, m, at)
	if (at - m.home).Magnitude > 10.5 then
		return false
	end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { world.root }
	ray.RespectCanCollide = true
	local ground = m.home.Y - 3.15
	for _, offset in { Vector3.zero, Vector3.new(-1.6, 0, -1.6), Vector3.new(-1.6, 0, 1.6), Vector3.new(1.6, 0, -1.6), Vector3.new(1.6, 0, 1.6) } do
		local hit = workspace:Raycast(at + offset, Vector3.new(0, -4.5, 0), ray)
		if not hit or math.abs(hit.Position.Y - ground) > 0.15 then
			return false
		end
		if hit.Instance.Name ~= "Citadel flagstone terrace" and hit.Instance.Name ~= "Underground flagstone floor" then
			return false
		end
	end
	return true
end

'''
DOC = '''\n## Update 18.1 — Citadel enemy encounters\n\nFour ordinary, awakened-player encounters are registered after geometry generation: Fallen Royal Guard (east courtyard), Throne Hall Revenant (great hall), Dungeon Gaoler (prison), and Crypt Watcher (crypt). Obstructed spawn points are skipped and reported. They use the existing 65 HP, 12 base damage, windup, mitigation, 22-second respawn, and normal XP/role XP/coin/RiftHide reward rules. Citadel enemies have a bounded home radius and same-level line-of-sight acquisition; movement requires support from the original terrace or underground floor. No new boss, loot item, quest, persistence field, or terrain change is introduced.\n\nStudio: verify `[Origins18.1] Citadel encounters registered: 4/4`. Test each enemy as an awakened character, dodge/block, kill and wait for respawn; verify enemies do not attack through floors, fall from terraces, or alter existing rift encounters.\n'''

def replace(s, old, new):
    if s.count(old) != 1:
        raise ValueError('Expected exactly one anchor: ' + old[:160])
    return s.replace(old, new, 1)

def transform(files):
    f, m, g = (files[p] for p in (F, M, G))
    if any(MARK in v for v in (f, m, g)) or '## Update 18.1 — Citadel enemy encounters' in files[D]:
        raise ValueError('Update 18.1 already present (or partially installed); no files changed.')
    for anchor in ('[Origins17.12]', '"Accessible royal citadel"', '"Citadel flagstone terrace"', '"Underground flagstone floor"'):
        if anchor not in f:
            raise ValueError('Missing 17.12 prerequisite: ' + anchor)
    f = replace(f, 'function Kingdom.build(world)', REGISTER + 'function Kingdom.build(world)')
    f = replace(f, '\tauditCitadel(root, group)\n', '\tauditCitadel(root, group)\n\tregisterCitadelEncounters(world, group)\n')
    m = replace(m, 'function MonsterService:spawn(position, boss, kind, rift, hunt)', 'function MonsterService:spawn(position, boss, kind, rift, hunt, citadel)')
    m = replace(m, '\t\thunt = hunt == true,', '\t\thunt = hunt == true,\n\t\tcitadel = citadel == true,')
    m = replace(m, '\tmodel:SetAttribute("Health", m.hp)\n\tmodel:SetAttribute("MaxHealth", m.max)', '\tmodel:SetAttribute("Health", m.hp)\n\tmodel:SetAttribute("MaxHealth", m.max)\n\tif m.citadel then\n\t\tmodel:SetAttribute("CitadelEncounter", true)\n\tend')
    m = replace(m, 'function MonsterService:move(m, direction, distance, character)', SUPPORT + 'function MonsterService:move(m, direction, distance, character)')
    m = replace(m, 'local size = Vector3.new(m.part.Size.X * 0.8, 2.5, m.part.Size.Z * 0.8)', 'local size = if m.citadel then Vector3.new(3.6, 5.8, 3.6) else Vector3.new(m.part.Size.X * 0.8, 2.5, m.part.Size.Z * 0.8)')
    m = replace(m, '\t\tif not workspace:Blockcast(CFrame.new(origin), size, step, params) then\n\t\t\tlocal nextPosition = origin + step', '\t\tlocal nextPosition = origin + step\n\t\tif (not m.citadel or citadelStepAllowed(self.world, m, nextPosition)) and not workspace:Blockcast(CFrame.new(origin), size, step, params) then')
    m = replace(m, 'local target, dist = nil, 28', 'local target, dist = nil, if m.citadel then 14 else 28')
    m = replace(m, 'if d < dist then\n\t\t\t\t\ttarget, dist = player, d', 'if d < dist and (not m.citadel or (math.abs(r.Position.Y - m.home.Y) <= 3.5 and (r.Position - m.home).Magnitude <= 14 and World.visible(c, m.model, m.part.Position))) then\n\t\t\t\t\ttarget, dist = player, d')
    m = replace(m, 'and (not m.rift or pending.player:GetAttribute("InRift"))\n', 'and (not m.rift or pending.player:GetAttribute("InRift"))\n\t\t\t\tand (not m.citadel or (pending.player:GetAttribute("Awakened") and math.abs(r.Position.Y - m.home.Y) <= 3.5 and (r.Position - m.home).Magnitude <= 16))\n')
    g = replace(g, 'self.monsters:spawn(g.position, false, g.kind, false, g.hunt)', 'self.monsters:spawn(g.position, false, g.kind, false, g.hunt, g.citadel)')
    g = replace(g, 'self:send(killer, "Wretch defeated. Harvest its exposed mana stones before it reforms.")', 'if m.citadel then\n\t\t\tself:send(killer, "Citadel enemy defeated. You earned experience and coin.")\n\t\telse\n\t\t\tself:send(killer, "Wretch defeated. Harvest its exposed mana stones before it reforms.")\n\t\tend')
    return {F: f, M: m, G: g, D: files[D] + DOC}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    root = Path.cwd()
    paths = (F, M, G, D)
    if not (root / '.git').is_dir() or not all(p.is_file() for p in paths):
        sys.exit(r'Run inside C:\RiftHarvest after Update 17.12.')
    try:
        changed = transform({p: p.read_text(encoding='utf-8') for p in paths})
    except ValueError as exc:
        sys.exit(str(exc))
    print('PASS: Update 17.12 and exact combat source anchors found.')
    for p in paths:
        print(('Would update: ' if args.dry_run else 'Prepared: ') + str(p))
    if args.dry_run:
        return
    def exe(name):
        return root / '.tools' / (name + ('.exe' if sys.platform == 'win32' else ''))
    fmt, compiler, linter = map(exe, ('stylua', 'luau-compile', 'selene'))
    if not all(p.is_file() for p in (fmt, compiler, linter)):
        sys.exit('Missing validation tools; no files changed.')
    backup = root / '.git' / 'riftharvest-patch-backups' / ('citadel-encounters-181-' + datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup / p).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(p, backup / p)
    try:
        for p, source in changed.items():
            p.write_text(source, encoding='utf-8', newline='\n')
        luau = [str(p) for p in (F, M, G)]
        for _ in range(2):
            subprocess.run([str(fmt), *luau], cwd=root, check=True)
        subprocess.run([str(fmt), '--check', *luau], cwd=root, check=True)
        for p in luau:
            subprocess.run([str(compiler), '--null', p], cwd=root, check=True)
        subprocess.run([str(linter), 'src'], cwd=root, check=True)
    except BaseException:
        for p in paths:
            shutil.copy2(backup / p, p)
        print('Installation failed; original files restored.', file=sys.stderr)
        raise
    print('SUCCESS: Update 18.1 installed; backup:', backup)
    print('Run python scripts/check.py and inspect all four encounters in Studio. No commit or push performed.')

if __name__ == '__main__':
    main()
