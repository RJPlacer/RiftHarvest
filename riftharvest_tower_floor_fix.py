#!/usr/bin/env python3
"""RiftHarvest 17.8.3.6: repair buried tower flagstones. Requires 17.8.3.5."""
import argparse
import re
import shutil
import subprocess
import sys
from datetime import datetime
from pathlib import Path

M = 'src/server/FallenKingdom.luau'
D = 'docs/WILDLANDS.md'
MARK = '[Origins17.8.3.6]'

FLOOR = '''-- [Origins17.8.3.6] A deep solid slab keeps the existing Y=0.5 threshold.
    p("Bastion ground flagstones", 0, -1.75, 0, 26, 4.5, 26, trim, Enum.Material.Cobblestone, true)'''
CLEAR = '''local clearance = Region3.new(at + Vector3.new(-13, -4, -13), at + Vector3.new(13, 36, 13)):ExpandToGrid(4)
    local materials, occupancy = terrain:ReadVoxels(clearance, 4)
    local origin = clearance.CFrame.Position - clearance.Size / 2
    for i, column in ipairs(materials) do
        local x = origin.X + (i - 0.5) * 4
        for j, row in ipairs(column) do
            for k, _ in ipairs(row) do
                local z = origin.Z + (k - 0.5) * 4
                if j > 1 then
                    materials[i][j][k] = Enum.Material.Air
                    occupancy[i][j][k] = 0
                elseif math.abs(x - at.X) <= 13 and math.abs(z - at.Z) <= 13 then
                    -- Lower the occupied layer underneath the slab. Keep deep terrain
                    -- and the columns centered outside the tower unchanged.
                    if occupancy[i][j][k] > 0 then
                        occupancy[i][j][k] = math.min(occupancy[i][j][k], 0.15)
                    end
                end
            end
        end
    end
    terrain:WriteVoxels(clearance, 4, materials, occupancy)'''
AUDIT = '''-- [Origins17.8.3.6] Sample the actual floor and terrain independently after generation.
local function auditTowerFloors(root, defensesFolder)
    local total, clear = 0, 0
    local terrainParams = RaycastParams.new()
    terrainParams.FilterType = Enum.RaycastFilterType.Include
    terrainParams.FilterDescendantsInstances = { workspace.Terrain }
    local floorParams = RaycastParams.new()
    floorParams.FilterType = Enum.RaycastFilterType.Include
    for _, obj in defensesFolder:GetDescendants() do
        if obj:IsA("BasePart") and obj.Name == "Bastion ground flagstones" then
            total += 1
            floorParams.FilterDescendantsInstances = { obj }
            local top = obj.Position.Y + obj.Size.Y / 2
            local ok = obj.CanCollide and obj.CanQuery and math.abs(top - 0.5) < 0.01
            for _, dx in { -8, 0, 8 } do
                for _, dz in { -8, 0, 8 } do
                    local start = Vector3.new(obj.Position.X + dx, top + 3, obj.Position.Z + dz)
                    local down = Vector3.new(0, -12, 0)
                    local slab = workspace:Raycast(start, down, floorParams)
                    local terrain = workspace:Raycast(start, down, terrainParams)
                    if not slab or slab.Instance ~= obj or math.abs(slab.Position.Y - top) > 0.05
                        or (terrain and terrain.Position.Y >= top - 0.15) then
                        ok = false
                        warn("[Origins17.8.3.6] Floor sample obstructed", obj.Position, dx, dz,
                            if terrain then terrain.Position.Y else "no terrain hit")
                    end
                end
            end
            obj:SetAttribute("FloorSurfaceClear", ok)
            if ok then clear += 1 end
        end
    end
    root:SetAttribute("FortressClearStoneFloors", clear)
    local report = string.format("[Origins17.8.3.6] Clear stone floors: %d/%d (expected 20)", clear, total)
    if clear == 20 and total == 20 then print(report) else warn(report) end
end

'''

def transform(source):
    if MARK in source:
        raise ValueError('17.8.3.6 already installed')
    if not all(x in source for x in ('[Origins17.8.3.3]', '[Origins17.8.3.5]', 'ipairs(materials)', 'auditFortress(')):
        raise ValueError('Expected the installed 17.8.3.5 source')
    match = re.search(r'(?ms)^local function towerInterior\(parent,\s*at,\s*entranceSide\).*?(?=^local function walkTower\()', source)
    if not match:
        raise ValueError('Tower function not found; no changes made')
    body = match.group()
    body, n = re.subn(r'floor\(\s*"Bastion ground flagstones"\s*,\s*-13\s*,\s*13\s*,\s*-13\s*,\s*13\s*,\s*0\.5\s*\)', lambda _: FLOOR, body)
    if n != 1:
        raise ValueError(f'Expected exactly one original flagstone floor, found {n}')
    pat = r'(?s)local clearance\s*=\s*Region3\.new\(\s*at\s*\+\s*Vector3\.new\(-13,\s*0,\s*-13\)\s*,\s*at\s*\+\s*Vector3\.new\(13,\s*36,\s*13\)\s*\)\s*:ExpandToGrid\(4\).*?terrain:WriteVoxels\(clearance,\s*4,\s*materials,\s*occupancy\)'
    body, n = re.subn(pat, lambda _: CLEAR, body)
    if n != 1:
        raise ValueError(f'Expected one original voxel clearance, found {n}')
    source = source[:match.start()] + body + source[match.end():]
    anchor = 'function Kingdom.build(world)'
    if source.count(anchor) != 1:
        raise ValueError('World build function not found')
    source = source.replace(anchor, AUDIT + anchor)
    pat = r'(?m)^([ \t]*)auditFortress\(root,\s*assert\(group:FindFirstChild\("Fallen kingdom outer fortifications"\)\)\)[ \t]*$'
    source, n = re.subn(pat, lambda m: m.group() + '\n' + m.group(1) + 'auditTowerFloors(root, assert(group:FindFirstChild("Fallen kingdom outer fortifications")))', source)
    if n != 1:
        raise ValueError('Expected final fortress audit invocation')
    return source

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    root = Path.cwd()
    paths = (M, D)
    if not (root / '.git').is_dir() or not all((root / p).is_file() for p in paths):
        sys.exit('Run from C:\\RiftHarvest')
    original = {p: (root / p).read_text(encoding='utf-8') for p in paths}
    try:
        new = {M: transform(original[M]), D: original[D] + '\n\n### Update 17.8.3.6 — tower stone floors\n\nDeepened all bastion floor slabs without changing the Y=0.5 threshold. Lowered the near-surface terrain below the slab and added a nine-point terrain/floor raycast audit per tower. Preserves stairs, roof openings, exterior approaches and other terrain.\n'}
    except ValueError as error:
        sys.exit(str(error))
    print('PASS: 17.8.3.5 tower floor and voxel clearance anchors found.')
    for p in paths:
        print(('Would update: ' if args.dry_run else 'Prepared: ') + p)
    if args.dry_run:
        return
    def exe(name):
        return root / '.tools' / (name + ('.exe' if sys.platform == 'win32' else ''))
    fmt, compiler, linter = map(exe, ('stylua', 'luau-compile', 'selene'))
    if not all(p.is_file() for p in (fmt, compiler, linter)):
        sys.exit('Missing local validation tools; no files changed.')
    backup = root / '.git' / 'riftharvest-patch-backups' / ('tower-floor-17836-' + datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup / p).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(root / p, backup / p)
    try:
        for p in paths:
            (root / p).write_text(new[p], encoding='utf-8', newline='\n')
        for _ in range(2):
            subprocess.run([str(fmt), M], cwd=root, check=True)
        subprocess.run([str(fmt), '--check', M], cwd=root, check=True)
        subprocess.run([str(compiler), '--null', M], cwd=root, check=True)
        subprocess.run([str(linter), 'src'], cwd=root, check=True)
    except BaseException:
        for p in paths:
            shutil.copy2(backup / p, root / p)
        print('Installation failed; original files restored.', file=sys.stderr)
        raise
    print('SUCCESS: Update 17.8.3.6 installed; backup:', backup)
    print('Run full checks, rebuild and inspect the new floor audit. No commit or push performed.')

if __name__ == '__main__':
    main()
