#!/usr/bin/env python3
"""RiftHarvest 17.8.3.4: paved exterior stair approaches and clearance.
Requires 17.8.3.2. Compatible with the separate 17.8.3.3 roof patch.
"""
import argparse, re, shutil, subprocess, sys
from pathlib import Path
from datetime import datetime
M='src/server/FallenKingdom.luau'
S='src/server/Scenery.luau'
D='docs/WILDLANDS.md'
MARK='[Origins17.8.3.4]'
STAIRS='''-- [Origins17.8.3.4] Paved exterior stair entrances; preserve surrounding meadow.
local function wallStairs(parent, side, startZ)
    local s = folder(parent, "Ground to rampart stone stair")
    local x = side * 163.5
    local endZ = startZ + 48
    local landingZ = endZ + 3
    -- Remove native grass in a local grid-aligned strip, leaving below-grade support intact.
    local terrain = workspace.Terrain
    local lo = math.min(side * 156, side * 172)
    local hi = math.max(side * 156, side * 172)
    local ground = Region3.new(Vector3.new(lo, -8, startZ - 8), Vector3.new(hi, 4, endZ + 6)):ExpandToGrid(4)
    terrain:ReplaceMaterial(ground, 4, Enum.Material.Grass, Enum.Material.Ground)
    local clearance = Region3.new(Vector3.new(lo, 0, startZ - 8), Vector3.new(hi, 4, endZ + 6)):ExpandToGrid(4)
    terrain:FillBlock(clearance.CFrame, clearance.Size, Enum.Material.Air)
    -- Paved entrance is flush with the first half-stud tread; lantern stays outside the walking lane.
    masonry(s, "Paved stair entrance", side * 164, -0.375, startZ - 4, 14, 1.25, 8, trim)
    for i = 1, 48 do
        local top = i * 0.5
        masonry(s, "Stone stair tread", x, (top - 0.9) / 2, startZ + i - 0.5, 8, top + 0.9, 1.02, stone)
    end
    -- Enlarged landing reaches the original wall deck and its six-stud parapet opening.
    masonry(s, "Connected stair landing", side * 168.75, 23.5, landingZ, 18.5, 1, 6, trim)
    masonry(s, "Landing end guard", side * 164.75, 25.35, landingZ + 2.65, 10.5, 2.7, 0.7, stone)
    masonry(s, "Landing inner guard", side * 159.85, 25.35, landingZ, 0.7, 2.7, 6, stone)
    for _, edge in {-1, 1} do
        local a = Vector3.new(x + edge * 4.2, 1.8, startZ)
        local b = Vector3.new(x + edge * 4.2, 25.8, endZ)
        part(s, "Stone stair side rail", CFrame.lookAt((a + b) / 2, b), Vector3.new(0.65, 1.5, (b - a).Magnitude), trim, Enum.Material.Cobblestone, true)
        for i = 0, 6 do
            masonry(s, "Stair rail support", x + edge * 4.2, i * 3.75 + 0.85, startZ + i * 7.5, 0.65, 1.7, 0.65, stone)
        end
    end
    local lampX, lampZ = side * 158.4, startZ - 3.5
    masonry(s, "Stair lantern plinth", lampX, 0.45, lampZ, 1.3, 0.4, 1.3, dark)
    block(s, "Stair lantern post", lampX, 2.35, lampZ, 0.35, 3.8, 0.35, iron, Enum.Material.Metal, true)
    lantern(s, Vector3.new(lampX, 4.7, lampZ), 12, 0.65)
    s:SetAttribute("ExteriorStairRevision", "17.8.3.4")
    print("[Origins17.8.3.4] Paved exterior staircase generated", side, startZ)
end
'''
# Extend the existing vegetation exclusions to the newly paved entrances.
SPANS=[('-172, -160, -85, -27','-172, -156, -92, -27'),('160, 172, -85, -27','156, 172, -92, -27'),('-172, -160, 153, 211','-172, -156, 144, 211'),('160, 172, 153, 211','156, 172, 144, 211')]
def expand(source, function):
    for old,new in SPANS:
        pattern=r'\b'+function+r'\(\s*'+r'\s*,\s*'.join(map(re.escape,old.split(', ')))+r'\s*\)'
        source,n=re.subn(pattern,lambda _: function+'('+new+')',source)
        if n!=1: raise ValueError(f'Expected one {function} exclusion: {old}, found {n}')
    return source

def transform(kingdom, scenery):
    if MARK in kingdom: raise ValueError('17.8.3.4 already installed')
    if '[Origins17.8.3.1]' not in kingdom or 'ipairs(materials)' not in kingdom or 'ipairs(column)' not in kingdom or 'ipairs(row)' not in kingdom: raise ValueError('Install 17.8.3.2 voxel iteration fix first')
    pat=r'(?ms)^local function wallStairs\(parent,\s*side,\s*startZ\).*?(?=^local function defenses\()'
    m=re.search(pat,kingdom)
    if not m or not all(a in m.group() for a in ('Stone stair tread','Connected stair landing','Stair rail support','lantern(s,')) or not re.search(r'local x\s*=\s*side\s*\*\s*166\b',m.group()): raise ValueError('Unexpected exterior staircase source; no files changed')
    kingdom=kingdom[:m.start()]+STAIRS+kingdom[m.end():]
    kingdom=expand(kingdom,'overlap')
    scenery=expand(scenery,'overlaps')
    return kingdom,scenery

def main():
    ap=argparse.ArgumentParser(description=__doc__); ap.add_argument('--dry-run',action='store_true'); args=ap.parse_args()
    root=Path.cwd(); paths=(M,S,D)
    if not (root/'.git').is_dir() or not all((root/p).is_file() for p in paths): sys.exit('Run from C:\\RiftHarvest')
    original={p:(root/p).read_text(encoding='utf-8') for p in paths}
    try: kingdom,scenery=transform(original[M],original[S])
    except ValueError as e: sys.exit(str(e))
    new={M:kingdom,S:scenery,D:original[D]+'\n\n### Update 17.8.3.4 — exterior stair approaches\n\nMoved all four exterior stair flights clear of the battered wall foundation, paved the approaches, cleared local native grass, widened the top landings, and mounted entry lanterns on posts. Existing tower interiors, gatehouses and surrounding meadow retained.\n'}
    print('PASS: exterior stair anchors and 17.8.3.2 voxel fix found.')
    for p in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+p)
    if args.dry_run: return
    def exe(n): return root/'.tools'/(n+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)): sys.exit('Missing local validation tools; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('exterior-stairs-17834-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup/p).parent.mkdir(parents=True,exist_ok=True); shutil.copy2(root/p,backup/p)
    try:
        for p in paths: (root/p).write_text(new[p],encoding='utf-8',newline='\n')
        for _ in range(2): subprocess.run([str(fmt),M,S],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',M,S],cwd=root,check=True)
        for p in (M,S): subprocess.run([str(compiler),'--null',p],cwd=root,check=True)
        subprocess.run([str(linter),'src'],cwd=root,check=True)
    except BaseException:
        for p in paths: shutil.copy2(backup/p,root/p)
        print('Installation failed; original files restored.',file=sys.stderr); raise
    print('SUCCESS: Update 17.8.3.4 installed; backup:',backup)
    print('Run full checks, rebuild and test all four exterior stairs. No commit or push performed.')
if __name__=='__main__': main()
