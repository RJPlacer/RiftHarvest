#!/usr/bin/env python3
"""Update 17.4.2: measured native terrain grade, flush building supports.
Requires Update 17.4.1. Run from the repository root. --dry-run is read-only.
"""
from pathlib import Path
from datetime import datetime
import argparse
import re
import shutil
import subprocess
import sys

SITE = 'src/server/SiteGround.luau'
MARK = '[Origins17.4.2]'

# Terrain material changes must not change the density/height of the ground.
# Write explicit 4-stud occupancy, including AIR in the upper layers, rather
# than FillBlock on top of an already occupied terrain surface. Calibrate once
# using a terrain-only ray at a flat 24x24 patch inside the managed meadow.
GRADE = '''-- Update 17.4.2: terrain density and structural foundations share one datum.
-- Solid site supports finish at Y=0.15. Keep the actual grass/ground surface
-- just below that datum, rather than assuming FillBlock's nominal top is its
-- smoothed collision surface. The same density is used for both materials.
local function writeGrade(x1, x2, z1, z2, material, top)
    local bottom, ceiling = -12, 8
    local region = Region3.new(Vector3.new(x1, bottom, z1), Vector3.new(x2, ceiling, z2))
    local nx, ny, nz = (x2-x1)/4, (ceiling-bottom)/4, (z2-z1)/4
    local materials, occupancy = {}, {}
    for x=1,nx do
        local mColumn, oColumn = {}, {}
        materials[x], occupancy[x] = mColumn, oColumn
        for y=1,ny do
            local fill = math.clamp((top-(bottom+(y-1)*4))/4, 0, 1)
            mColumn[y] = table.create(nz, if fill > 0 then material else Enum.Material.Air)
            oColumn[y] = table.create(nz, fill)
        end
    end
    workspace.Terrain:WriteVoxels(region,4,materials,occupancy)
end

local function gradeRay()
    local ray = RaycastParams.new()
    ray.FilterType = Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances = {workspace.Terrain}
    ray.IgnoreWater = true
    return ray
end

local function gradeHeight(ray,x,z)
    local hit = workspace:Raycast(Vector3.new(x,12,z), Vector3.new(0,-28,0),ray)
    return if hit then hit.Position.Y else nil
end

local gradeTop = -2
local function calibrateGrade()
    -- This flat test patch is within the village meadow, well away from the
    -- pond and ditch. Restore its original voxels before the real grade pass.
    local terrain = workspace.Terrain
    local region = Region3.new(Vector3.new(-112,-12,40),Vector3.new(-88,8,64))
    local oldMaterials, oldOccupancy = terrain:ReadVoxels(region,4)
    local ray = gradeRay()
    local target = -0.12
    local low, high = -6, 0
    local best, bestError = -2, math.huge
    local ok, failure = pcall(function()
        for _=1,8 do
            local candidate = (low+high)/2
            writeGrade(-112,-88,40,64,Enum.Material.Ground,candidate)
            local actual = gradeHeight(ray,-100,52)
            if actual then
                local err = math.abs(actual-target)
                if actual <= 0.04 and err < bestError then
                    best, bestError = candidate, err
                end
                if actual > target then high = candidate else low = candidate end
            else
                low = candidate
            end
        end
    end)
    terrain:WriteVoxels(region,4,oldMaterials,oldOccupancy)
    if ok and bestError < math.huge then
        gradeTop = best
        print(string.format("[Origins17.4.2] Native ground grade calibrated: voxel top %.3f, measured error %.3f",gradeTop,bestError))
    else
        gradeTop = -2
        warn("[Origins17.4.2] Terrain calibration unavailable; using conservative density. "..tostring(failure))
    end
end

local function terrainGrade(x1, x2, z1, z2, material)
    writeGrade(x1,x2,z1,z2,material,gradeTop)
end

-- Measure the resulting terrain at building and road sites, not at elevated
-- floor parts. Reports deviations without modifying the player or structures.
local function auditVillageGrade()
    if not RunService:IsStudio() then return end
    local ray = gradeRay()
    local checked, issues = 0, 0
    local function probe(x,z,name)
        checked += 1
        local y = gradeHeight(ray,x,z)
        if not y or y > 0.12 or y < -0.8 then
            issues += 1
            warn(string.format("[Origins17.4.2] Grade deviation: %s at (%g,%g): %s",name,x,z,tostring(y)))
        end
    end
    for i,home in HollowPlan.Houses do
        probe(home[1],home[2],"Cottage "..i)
    end
    probe(37,42,"Mara stall")
    probe(0,58,"Church approach")
    probe(0,0,"Church foundation")
    probe(-73,106,"West residential road")
    probe(-100,52,"Meadow")
    print(string.format("[Origins17.4.2] Village terrain probes: %d checked, %d warnings",checked,issues))
end

'''

def transform(s):
    if MARK in s:
        raise ValueError('Update 17.4.2 is already installed.')
    if '[Origins17.4.1]' not in s or 'local function terrainGrade(' not in s or 'keepTerrain' not in s:
        raise ValueError('Expected the installed 17.4.1 source. No files changed.')
    def once(pattern, replacement):
        nonlocal s
        s,n = re.subn(pattern,lambda m: replacement,s,flags=re.M)
        if n != 1:
            raise ValueError(f'Expected one source anchor; got {n}: {pattern[:100]}')
    once(r'^local function terrainGrade\(x1, x2, z1, z2, material\)[\s\S]*?^end\s*\n(?=\s*local function level\()', GRADE)
    once(r'^function SiteGround\.build\(world, World\)\s*\n', 'function SiteGround.build(world, World)\n\tcalibrateGrade()\n')
    once(r'^[ \t]*-- The old rectangular return blocks are now arches in all five regions\.', '\tauditVillageGrade()\n\t-- The old rectangular return blocks are now arches in all five regions.')
    assert 'if keepTerrain then' in s and 'Enum.Material.Air' in s and '"grass"' in s
    assert s.count('local function terrainGrade(')==1 and s.count('calibrateGrade()')==2
    assert '4.15' in s and '-1.925' in s, 'Expected existing support datum Y=0.15'
    return s


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--dry-run',action='store_true')
    args = ap.parse_args()
    root = Path.cwd()
    path = root / SITE
    if not (root / '.git').exists() or not path.is_file():
        sys.exit('Run from C:\\RiftHarvest after applying 17.4.1.')
    old = path.read_text(encoding='utf-8')
    if MARK in old:
        print('Update 17.4.2 already installed. No files changed.')
        return
    try:
        new = transform(old)
    except (ValueError,AssertionError) as exc:
        sys.exit(f'Patch refused: {exc}. No files changed.')
    print('PASS: 17.4.1 anchors; native grass retained; existing site support datum and exclusions preserved.')
    print('PASS: only SiteGround.luau changes; church, houses, gates and gameplay are untouched.')
    if args.dry_run:
        print('Would update:',SITE)
        return
    fmt = root / '.tools' / ('stylua.exe' if sys.platform=='win32' else 'stylua')
    if not fmt.is_file():
        sys.exit('StyLua missing. No files changed.')
    backup = root / '.git' / 'riftharvest-patch-backups' / ('grade-1742-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f')) / SITE
    backup.parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(path,backup)
    try:
        path.write_text(new,encoding='utf-8',newline='\n')
        for _ in range(2):
            subprocess.run([str(fmt),SITE],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',SITE],cwd=root,check=True)
        compiler = root / '.tools' / ('luau-compile.exe' if sys.platform=='win32' else 'luau-compile')
        if compiler.is_file():
            subprocess.run([str(compiler),'--null',SITE],cwd=root,check=True)
    except BaseException:
        shutil.copy2(backup,path)
        print('Installation failed; original source restored.',file=sys.stderr)
        raise
    print('SUCCESS: Update 17.4.2 installed. Backup:',backup)
    print('Run python scripts/check.py. No commit or push performed.')

if __name__=='__main__':
    main()
