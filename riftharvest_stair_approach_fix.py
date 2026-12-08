#!/usr/bin/env python3
"""RiftHarvest 17.8.3.5: paved exterior stair approaches and clearance.
Requires 17.8.3.4; preserves the rooftop fix.
"""
import argparse, re, shutil, subprocess, sys
from pathlib import Path
from datetime import datetime
M='src/server/FallenKingdom.luau'
S='src/server/Scenery.luau'
D='docs/WILDLANDS.md'
MARK='[Origins17.8.3.5]'
STAIRS='''-- [Origins17.8.3.5] Exterior stairs with clear ground-level circulation.
local function wallStairs(parent, side, startZ)
    local s = folder(parent, "Ground to rampart stone stair")
    local x = side * 160
    local endZ = startZ + 48
    local run = 40 / 48
    local footZ = endZ - 40
    local landingZ = endZ + 3
    -- Keep the original parapet opening at the upper landing. Shorten the lower run
    -- to leave a free corridor between the stair approach and the neighboring tower.
    local terrain = workspace.Terrain
    local lo = math.min(side * 152, side * 172)
    local hi = math.max(side * 152, side * 172)
    local ground = Region3.new(Vector3.new(lo, -8, footZ - 10), Vector3.new(hi, 4, endZ + 6)):ExpandToGrid(4)
    terrain:ReplaceMaterial(ground, 4, Enum.Material.Grass, Enum.Material.Ground)
    local clearance = Region3.new(Vector3.new(lo, 0, footZ - 10), Vector3.new(hi, 4, endZ + 6)):ExpandToGrid(4)
    terrain:FillBlock(clearance.CFrame, clearance.Size, Enum.Material.Air)
    masonry(s, "Paved stair entrance", x, -0.375, footZ - 5, 10, 1.25, 10, trim)
    for i = 1, 48 do
        local top = i * 0.5
        masonry(s, "Stone stair tread", x, (top - 0.9) / 2, footZ + (i - 0.5) * run, 8, top + 0.9, run + 0.02, stone)
    end
    -- 22-stud bridge spans from stair to existing 12-stud wall deck.
    masonry(s, "Connected stair landing", side * 166, 23.5, landingZ, 22, 1, 6, trim)
    masonry(s, "Landing end guard", side * 162.5, 25.35, landingZ + 2.65, 15, 2.7, 0.7, stone)
    masonry(s, "Landing inner guard", side * 155.35, 25.35, landingZ, 0.7, 2.7, 6, stone)
    for _, edge in {-1, 1} do
        local a = Vector3.new(x + edge * 4.2, 1.8, footZ)
        local b = Vector3.new(x + edge * 4.2, 25.8, endZ)
        part(s, "Stone stair side rail", CFrame.lookAt((a + b) / 2, b), Vector3.new(0.65, 1.5, (b - a).Magnitude), trim, Enum.Material.Cobblestone, true)
        for i = 0, 6 do
            masonry(s, "Stair rail support", x + edge * 4.2, i * 3.75 + 0.85, footZ + i * 7.5 * run, 0.65, 1.7, 0.65, stone)
        end
    end
    -- No freestanding posts or low lights in the walking area. Attach a small,
    -- noncolliding bracket to the inner wall face, well above head level.
    local lampZ = footZ - 3
    block(s, "Stair wall lantern bracket", side * 169.65, 8.15, lampZ, 1.3, 0.22, 0.24, iron, Enum.Material.Metal, false)
    lantern(s, Vector3.new(side * 168.9, 7.55, lampZ), 14, 0.65)
    s:SetAttribute("ExteriorStairRevision", "17.8.3.5")
    -- Check the actual collision volume over the paved approach, excluding the
    -- ground and the first tread. Include neighboring tower and wall geometry.
    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = {parent}
    local clear = true
    for _, hit in workspace:GetPartBoundsInBox(CFrame.new(x, 3.6, footZ - 5), Vector3.new(7.5, 6, 9), params) do
        if hit.CanCollide then
            clear = false
            warn("[Origins17.8.3.5] Approach obstruction", side, startZ, hit.Name)
        end
    end
    s:SetAttribute("ExteriorApproachClear", clear)
    print("[Origins17.8.3.5] Exterior stair approach", side, startZ, if clear then "CLEAR" else "BLOCKED")
end
'''
# Extend the existing vegetation exclusions to the newly paved entrances.
SPANS=[('-172, -156, -92, -27','-172, -152, -92, -27'),('156, 172, -92, -27','152, 172, -92, -27'),('-172, -156, 144, 211','-172, -152, 144, 211'),('156, 172, 144, 211','152, 172, 144, 211')]
def expand(source, function):
    for old,new in SPANS:
        pattern=r'\b'+function+r'\(\s*'+r'\s*,\s*'.join(map(re.escape,old.split(', ')))+r'\s*\)'
        source,n=re.subn(pattern,lambda _: function+'('+new+')',source)
        if n!=1: raise ValueError(f'Expected one {function} exclusion: {old}, found {n}')
    return source

def transform(kingdom, scenery):
    if MARK in kingdom: raise ValueError('17.8.3.5 already installed')
    if '[Origins17.8.3.4]' not in kingdom or 'ipairs(materials)' not in kingdom: raise ValueError('Install 17.8.3.4 first')
    pat=r'(?ms)^-- \[Origins17\.8\.3\.4\][^\n]*\nlocal function wallStairs\(parent,\s*side,\s*startZ\).*?(?=^local function defenses\()'
    m=re.search(pat,kingdom)
    if not m or not all(a in m.group() for a in ('Stone stair tread','Connected stair landing','Stair rail support','lantern(s,')) or not re.search(r'local x\s*=\s*side\s*\*\s*163\.5\b',m.group()): raise ValueError('Unexpected exterior staircase source; no files changed')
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
    new={M:kingdom,S:scenery,D:original[D]+'\n\n### Update 17.8.3.5 — exterior stair approaches\n\nShortened the four exterior stair runs to 40 studs while preserving 24-stud rise and the existing landing locations. Moved the stair lanes inward to X=±160, removed freestanding lantern posts, mounted lights high on the wall, and added an approach collision audit. Existing tower interiors and gatehouses retained.\n'}
    print('PASS: 17.8.3.4 exterior stair anchors found.')
    for p in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+p)
    if args.dry_run: return
    def exe(n): return root/'.tools'/(n+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)): sys.exit('Missing local validation tools; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('exterior-stairs-17835-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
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
    print('SUCCESS: Update 17.8.3.5 installed; backup:',backup)
    print('Run full checks, rebuild and test all four exterior stairs. No commit or push performed.')
if __name__=='__main__': main()
