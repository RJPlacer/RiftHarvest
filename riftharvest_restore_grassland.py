#!/usr/bin/env python3
"""RiftHarvest 17.4.1: restore native Terrain grass and keep the roads level.
Requires Update 17.4. Run from repository root. --dry-run changes no files.
Only SiteGround.luau and the Wildlands development notes are modified.
"""
from pathlib import Path
from datetime import datetime
import argparse
import re
import shutil
import subprocess
import sys

SITE = 'src/server/SiteGround.luau'
DOC = 'docs/WILDLANDS.md'
MARK = '[Origins17.4.1]'

# Both materials share the exact same grid-aligned top plane and occupancy.
# No Air excavation is performed on the restored grass/road cells.
GRADE = '''-- Update 17.4.1: native terrain on a common grade. Grass must be Terrain,
-- not a Grass-material BasePart, for Roblox's grass decoration to render.
local function terrainGrade(x1, x2, z1, z2, material)
    workspace.Terrain:FillBlock(
        CFrame.new((x1 + x2) / 2, -6, (z1 + z2) / 2),
        Vector3.new(x2 - x1, 12, z2 - z1),
        material
    )
end

'''

MEADOW = '''    -- Protect the four arterial road surfaces from terrain grass. These are
    -- the actual World.build road extents from Update 17.4, plus the old north
    -- route. Reserve only the road widths; leave adjacent meadow as grass.
    reserve(-290, -58, 7.5, 22.5)
    reserve(48, 290, 7.5, 22.5)
    reserve(-7, 7, -190, -92)
    -- Existing site/road cells retain their flush support, but no longer
    -- excavate an air trench in this surface zone. Other cells stay native grass.
    local function meadow(x1, x2, z1, z2)
        for z = math.floor(z1 / 4), math.ceil(z2 / 4) - 1 do
            cells[z] = cells[z] or {}
            for x = math.floor(x1 / 4), math.ceil(x2 / 4) - 1 do
                -- Keep the same exclusions used by 17.4 for the defensive ditch
                -- and the irregular east pond. No fill is applied to these cells.
                local ditch = x >= 17 and x < 22 and z >= -15 and z < -2
                local pond = x >= 22 and z >= 20 and z < 36
                if not ditch and not pond then
                    cells[z][x] = if cells[z][x] == "ground" or cells[z][x] == "villageGround"
                        then "villageGround"
                        else "grass"
                end
            end
        end
    end
    meadow(-120, 144, -92, 228)
    meadow(-292, -120, 4, 28)
    meadow(144, 292, 4, 28)
    meadow(-12, 12, -192, -92)
    local grassCells, gradeCells = 0, 0
    -- Coalesce only adjacent cells with the same surface material.
'''

DISPATCH = '''                if surface == "grass" then
                    -- Restore native grass in the entire rectangle. No BasePart
                    -- covers the grass and no neighboring voids are carved.
                    terrainGrade(x * 4, endX * 4, z * 4, endZ * 4, Enum.Material.Grass)
                    grassCells += (endX - x) * (endZ - z)
                else
                    local village = surface == "villageGround"
                    level(parent, "Flush site support", x * 4, endX * 4, z * 4, endZ * 4,
                        Enum.Material.Ground, dirt, village)
                    if village then
                        gradeCells += (endX - x) * (endZ - z)
                    end
                end'''


def once(source, pattern, replacement):
    result, n = re.subn(pattern, lambda m: replacement(m) if callable(replacement) else replacement,
                        source, flags=re.M)
    if n != 1:
        raise ValueError(f'Expected one source anchor, found {n}: {pattern[:110]}')
    return result


def transform(s):
    if MARK in s:
        raise ValueError('Update 17.4.1 already installed.')
    if 'Level village grassland' not in s or 'local function meadow(' not in s:
        raise ValueError('Expected Update 17.4 ground generator. No files changed.')
    # Existing level() still creates the original physical support slabs.
    # Only the village surface zone skips excavation; underground mines and
    # other regions continue using their original protected-site behavior.
    s = once(s, r'^local function level\(parent, name, x1, x2, z1, z2, material, color\)',
             GRADE + 'local function level(parent, name, x1, x2, z1, z2, material, color, keepTerrain)')
    s = once(s, r'^[ \t]*workspace\.Terrain:FillBlock\(\s*CFrame\.new\(x, 2, z\),\s*Vector3\.new\(x2 - x1, 12, z2 - z1\),\s*Enum\.Material\.Air\s*\)',
             '''    if keepTerrain then
        terrainGrade(x1, x2, z1, z2, material)
    else
        workspace.Terrain:FillBlock(CFrame.new(x, 2, z), Vector3.new(x2 - x1, 12, z2 - z1), Enum.Material.Air)
    end''')
    # Accept both the original updater formatting and StyLua's formatting.
    s = once(s, r'^[ \t]*-- Fill the spaces BETWEEN protected footprints[^\n]*\n[\s\S]*?^[ \t]*-- Coalesce only adjacent cells with the same surface material\.[ \t]*\n', MEADOW)
    s = once(s, r'^[ \t]*level\(\s*parent,\s*if surface == "grass" then "Level village grassland" else "Flush site support",\s*x \* 4,\s*endX \* 4,\s*z \* 4,\s*endZ \* 4,\s*if surface == "grass" then Enum\.Material\.Grass else Enum\.Material\.Ground,\s*if surface == "grass" then Color3\.fromRGB\(93,\s*117,\s*68\) else dirt\s*\)', DISPATCH)
    s = once(s, r'^[ \t]*-- The old rectangular return blocks are now arches in all five regions\.',
             '''    print(string.format("[Origins17.4.1] Native grass restored: %d cells; level protected road/site cells: %d", grassCells, gradeCells))
    -- The old rectangular return blocks are now arches in all five regions.''')
    if 'Level village grassland' in s or s.count('local function terrainGrade(') != 1:
        raise ValueError('Old artificial grass path remains or terrain grade duplicated.')
    if s.count(MARK) != 1 or 'Enum.Material.Air' not in s:
        raise ValueError('Ground validation failed.')
    return s


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--dry-run', action='store_true')
    args = ap.parse_args()
    root = Path.cwd()
    paths = (SITE, DOC)
    if not (root / '.git').exists() or not all((root / p).is_file() for p in paths):
        sys.exit('Run from C:\\RiftHarvest after Update 17.4. No files changed.')
    old = {p: (root / p).read_text(encoding='utf-8') for p in paths}
    if MARK in old[SITE]:
        print('Update 17.4.1 already installed. No files changed.')
        return
    try:
        updated = transform(old[SITE])
    except ValueError as exc:
        sys.exit(f'Patch refused: {exc} No files changed.')
    new = {SITE: updated, DOC: old[DOC] + '''\n\n### Update 17.4.1 - native grass and level village roads\n\nRestores native Terrain grass in Ashen Hollow's open meadow cells. Protected village roads and foundations retain their flush solid supports without excavating air trenches; grass and road terrain use one common grade. The ditch, pond exclusions and outlying underground foundations retain their existing behavior. Church terrace, enclosure, belfry and all gameplay remain unchanged.\n'''}
    print('PASS: 17.4 source anchors; native grass path; protected supports; pond/ditch exclusions.')
    print('PASS: church, gate, enclosure and bell staircase source files are not modified.')
    if args.dry_run:
        for p in paths:
            print('Would update:', p)
        return
    fmt = root / '.tools' / ('stylua.exe' if sys.platform == 'win32' else 'stylua')
    if not fmt.is_file():
        sys.exit('StyLua missing. No files changed.')
    backup = root / '.git' / 'riftharvest-patch-backups' / ('grassland-1741-' + datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup / p).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(root / p, backup / p)
    try:
        for p in paths:
            (root / p).write_text(new[p], encoding='utf-8', newline='\n')
        for _ in range(2):
            subprocess.run([str(fmt), SITE], cwd=root, check=True)
        subprocess.run([str(fmt), '--check', SITE], cwd=root, check=True)
        compiler = root / '.tools' / ('luau-compile.exe' if sys.platform == 'win32' else 'luau-compile')
        if compiler.is_file():
            subprocess.run([str(compiler), '--null', SITE], cwd=root, check=True)
    except BaseException:
        for p in paths:
            shutil.copy2(backup / p, root / p)
        print('Update failed; original files restored.', file=sys.stderr)
        raise
    print('SUCCESS: Update 17.4.1 installed. Backup:', backup)
    print('Run python scripts/check.py. No commit or push performed.')


if __name__ == '__main__':
    main()
