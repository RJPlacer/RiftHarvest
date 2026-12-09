"""RiftHarvest 18.2: room-local citadel patrols and enemy balance."""
import argparse
from datetime import datetime
from pathlib import Path
import re
import shutil
import subprocess
import sys

MARK = '[Origins18.2]'
F = Path('src/server/FallenKingdom.luau')
M = Path('src/server/MonsterService.luau')
G = Path('src/server/GameService.luau')
D = Path('docs/WILDLANDS.md')
PROFILES = r'''-- [Origins18.2] Existing combat service, distinct encounter profiles.
-- Routes are local offsets from the validated 18.1 spawn positions.
-- Each waypoint remains on the same level and is checked by citadelStepAllowed.
local CITADEL_PROFILES = {
    ["Fallen Royal Guard"] = {
        health = 80, damage = 13, speed = 9, cooldown = 2.4, windup = 0.9, respawn = 30,
        patrol = { Vector3.new(-3, 0, 0), Vector3.new(3, 0, 0), Vector3.zero },
    },
    ["Throne Hall Revenant"] = {
        health = 95, damage = 16, speed = 8, cooldown = 2.6, windup = 1, respawn = 36,
        patrol = { Vector3.new(-5, 0, 0), Vector3.new(4, 0, 0), Vector3.zero },
    },
    ["Dungeon Gaoler"] = {
        health = 110, damage = 18, speed = 6.5, cooldown = 3, windup = 1.2, respawn = 40,
        patrol = { Vector3.new(0, 0, -4), Vector3.new(0, 0, 4), Vector3.zero },
    },
    ["Crypt Watcher"] = {
        health = 75, damage = 11, speed = 11, cooldown = 1.9, windup = 0.75, respawn = 28,
        patrol = { Vector3.new(0, 0, -5), Vector3.new(0, 0, 5), Vector3.zero },
    },
}

'''
PATROL = r'''-- A chase takes priority over patrols. Return home before restarting the route.
-- A blocked waypoint is skipped after four seconds rather than forcing movement.
-- All steps reuse the existing collision sweep and supported-floor checks.
local function patrolCitadel(service, m, dt, now)
    local profile = m.citadelProfile
    if now < m.patrolWait then
        return false
    end
    local destination = if m.citadelReturning then m.home else m.home + profile.patrol[m.patrolIndex]
    local delta = (destination - m.part.Position) * Vector3.new(1, 0, 1)
    if delta.Magnitude <= 0.35 then
        if m.citadelReturning then
            m.citadelReturning = false
            m.patrolIndex = 1
        else
            m.patrolIndex = m.patrolIndex % #profile.patrol + 1
        end
        m.patrolDeadline = nil
        m.patrolWait = now + 0.7
        return false
    end
    m.patrolDeadline = m.patrolDeadline or now + 4
    if now >= m.patrolDeadline then
        if not m.citadelReturning then
            m.patrolIndex = m.patrolIndex % #profile.patrol + 1
        end
        m.patrolDeadline = nil
        m.patrolWait = now + 0.6
        return false
    end
    return service:move(m, delta.Unit, math.min(delta.Magnitude, dt * 3.5, 0.8))
end

'''
DOC = """
## Update 18.2 — Citadel patrols and combat balance

Citadel encounters use room-local patrols (3.5 studs/s), existing same-level sight checks and bounded floor-supported movement. A chase interrupts a patrol; the enemy attempts to return to its spawn before restarting. Blocked patrol waypoints time out, never teleport. A blocked return is retried. Existing rewards and rift, hunt and overworld encounters are unchanged.

| Enemy | HP | Base damage | Chase speed (studs/s) | Attack interval (s) | Windup (s) | Respawn (s) |
|---|---:|---:|---:|---:|---:|---:|
| Fallen Royal Guard | 80 | 13 | 9 | 2.4 | 0.9 | 30 |
| Throne Hall Revenant | 95 | 16 | 8 | 2.6 | 1.0 | 36 |
| Dungeon Gaoler | 110 | 18 | 6.5 | 3.0 | 1.2 | 40 |
| Crypt Watcher | 75 | 11 | 11 | 1.9 | 0.75 | 28 |

Studio: watch the patrols without entering aggro range. Test chase interruption, home return, blocking/dodging, enemy health and respawn, and compare a normal overworld enemy. Combat values are initial tuning, not playtested difficulty targets. No navigation mesh or new enemy model is added.
"""

# Match whitespace independently of StyLua's line wrapping. Fail closed if an anchor is ambiguous.
def swap(s, old, new):
    pat = r'\s+'.join(re.escape(piece) for piece in old.split())
    matches = list(re.finditer(pat, s))
    if len(matches) != 1:
        raise ValueError(f'Expected exactly one source anchor, found {len(matches)}: {old[:160]}')
    a, b = matches[0].span()
    return s[:a] + new + s[b:]


def transform(files):
    f, m, g, d = (files[p] for p in (F, M, G, D))
    if MARK in m or '## Update 18.2' in d:
        raise ValueError('Update 18.2 is already installed or partially installed; no files changed.')
    if '[Origins18.1]' not in f or '[Origins18.1]' not in m or 'g.citadel' not in g:
        raise ValueError('Update 18.1 is required; no files changed.')
    m = swap(m, 'function MonsterService:spawn(position, boss, kind, rift, hunt, citadel)', PROFILES + 'function MonsterService:spawn(position, boss, kind, rift, hunt, citadel)')
    m = swap(m, 'local health = if boss then 180 elseif hunt then 52 else 65', 'local profile = if citadel then CITADEL_PROFILES[model.Name] else nil\n\tlocal health = if profile then profile.health elseif boss then 180 elseif hunt then 52 else 65')
    m = swap(m, 'citadel = citadel == true,', 'citadel = citadel == true,\n\t\tcitadelProfile = profile,\n\t\tpatrolIndex = 1,\n\t\tpatrolWait = 0,\n\t\tcitadelReturning = false,')
    m = swap(m, 'function MonsterService:damage(m, amount, player)', PATROL + 'function MonsterService:damage(m, amount, player)')
    m = swap(m, 'task.delay(if m.hunt then 50 else 22, function()', 'task.delay(if m.citadelProfile then m.citadelProfile.respawn elseif m.hunt then 50 else 22, function()')
    m = swap(m, 'm.ready = 0\n\t\t\t\tm.part.Transparency = 1', 'm.ready = 0\n\t\t\t\tm.patrolIndex = 1\n\t\t\t\tm.patrolWait = 0\n\t\t\t\tm.patrolDeadline = nil\n\t\t\t\tm.citadelReturning = false\n\t\t\t\tm.part.Transparency = 1')
    m = swap(m, 'local damage = if strong then 33 elseif m.boss then 22 else 12', 'local damage = if m.citadelProfile then m.citadelProfile.damage elseif strong then 33 elseif m.boss then 22 else 12')
    m = swap(m, 'if target and not m.pending then\n\t\t\tlocal r = target.Character.HumanoidRootPart', 'local patrolMoving = false\n\t\tif target and m.citadelProfile then\n\t\t\tm.citadelReturning = true\n\t\t\tm.patrolDeadline = nil\n\t\t\tm.patrolWait = 0\n\t\tend\n\t\tif target and not m.pending then\n\t\t\tlocal r = target.Character.HumanoidRootPart')
    m = swap(m, 'm.pending = { player = target, at = now + (if strong then 1.15 else 0.85), strong = strong }', 'm.pending = { player = target, at = now + (if m.citadelProfile then m.citadelProfile.windup elseif strong then 1.15 else 0.85), strong = strong }')
    m = swap(m, 'm.ready = now + 2.2', 'm.ready = now + (if m.citadelProfile then m.citadelProfile.cooldown else 2.2)')
    m = swap(m, 'math.min(delta.Magnitude, dt * (if m.boss then 8 else 10)),', 'if m.citadelProfile then math.min(delta.Magnitude, dt * m.citadelProfile.speed, 0.8) else math.min(delta.Magnitude, dt * (if m.boss then 8 else 10)),')
    m = swap(m, 'elseif not target and not m.pending then\n\t\t\tlocal delta = m.home - m.part.Position', 'elseif not target and not m.pending and m.citadelProfile then\n\t\t\tpatrolMoving = patrolCitadel(self, m, dt, now)\n\t\telseif not target and not m.pending then\n\t\t\tlocal delta = m.home - m.part.Position')
    m = swap(m, 'Visual.pose(m, now, target ~= nil and dist > 5)', 'Visual.pose(m, now, patrolMoving or (target ~= nil and dist > 5))')
    return {M: m, D: d + DOC}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    root = Path.cwd()
    paths = (M, D)
    required = (F, M, G, D)
    if not (root / '.git').is_dir() or not all(p.is_file() for p in required):
        sys.exit(r'Run inside C:\RiftHarvest after Update 18.1.')
    try:
        changed = transform({p: p.read_text(encoding='utf-8') for p in required})
    except ValueError as exc:
        sys.exit(str(exc))
    print('PASS: Update 18.1 and exact combat source anchors found.')
    for p in paths:
        print(('Would update: ' if args.dry_run else 'Prepared: ') + str(p))
    if args.dry_run:
        return
    def exe(name):
        return root / '.tools' / (name + ('.exe' if sys.platform == 'win32' else ''))
    fmt, compiler, linter = map(exe, ('stylua', 'luau-compile', 'selene'))
    if not all(p.is_file() for p in (fmt, compiler, linter)):
        sys.exit('Missing validation tools; no files changed.')
    backup = root / '.git' / 'riftharvest-patch-backups' / ('citadel-patrols-182-' + datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup / p).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(p, backup / p)
    try:
        for p, source in changed.items():
            p.write_text(source, encoding='utf-8', newline='\n')
        luau = [str(M)]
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
    print('SUCCESS: Update 18.2 installed; backup:', backup)
    print('Run python scripts/check.py and inspect patrols and combat in Studio. No commit or push performed.')

if __name__ == '__main__':
    main()
