"""RiftHarvest 17.8.4: extend the four outer gates with accessible bent passages.
Run from repository root. --dry-run makes no changes. Local checks roll back on error.
"""
from pathlib import Path
from datetime import datetime
import argparse
import math
import re
import shutil
import subprocess
import sys

M = Path('src/server/FallenKingdom.luau')
D = Path('docs/WILDLANDS.md')
MARK = '[Origins17.8.4]'
BUILD = r'''
-- [Origins17.8.4] Low exterior gatehouses: preserve the original Y=24 bridge and towers.
local function buildBentGate(g, frame)
    local annex = folder(g, "Bent entrance and guardroom")
    annex:SetAttribute("GatehouseRevision", "17.8.4")
    local function p(name, x, y, z, w, h, d, tint, material, solid, roll)
        return part(annex, name, frame * CFrame.new(x, y, z) * CFrame.Angles(0, 0, roll or 0),
            Vector3.new(w, h, d), tint, material, solid)
    end
    local function masonryLocal(name, x, y, z, w, h, d, tint)
        return p(name, x, y, z, w, h, d, tint, Enum.Material.Cobblestone, true)
    end
    -- Clear grid-aligned terrain only beneath the new pavements. No generic voxel iteration.
    -- The connector sits between tower footprints; the annex begins 3 studs beyond them.
    local function pavement(name, x1, x2, z1, z2, coverGrid)
        local a = frame:PointToWorldSpace(Vector3.new(x1, 0, z1))
        local b = frame:PointToWorldSpace(Vector3.new(x2, 0, z2))
        local lo = Vector3.new(math.min(a.X, b.X), -4, math.min(a.Z, b.Z))
        local hi = Vector3.new(math.max(a.X, b.X), 16, math.max(a.Z, b.Z))
        -- Cardinal rotations can introduce tiny floating point errors at voxel boundaries.
        lo = Vector3.new(math.round(lo.X * 10) / 10, lo.Y, math.round(lo.Z * 10) / 10)
        hi = Vector3.new(math.round(hi.X * 10) / 10, hi.Y, math.round(hi.Z * 10) / 10)
        local terrain = workspace.Terrain
        local region = Region3.new(lo, hi):ExpandToGrid(4)
        local ground = Region3.new(Vector3.new(lo.X, -8, lo.Z), Vector3.new(hi.X, 0, hi.Z)):ExpandToGrid(4)
        terrain:ReplaceMaterial(ground, 4, Enum.Material.Grass, Enum.Material.Ground)
        terrain:FillBlock(region.CFrame, region.Size, Enum.Material.Air)
        if coverGrid then
            local center = region.CFrame.Position
            block(annex, name, center.X, -1.75, center.Z, region.Size.X, 4.5, region.Size.Z,
                trim, Enum.Material.Cobblestone, true)
        else
            masonryLocal(name, (x1+x2)/2, -1.75, (z1+z2)/2, x2-x1, 4.5, z2-z1, trim)
        end
    end
    pavement("Gate passage stone foundation", -8.8, 8.8, -12, 16, false)
    pavement("Gatehouse paved forecourt", -20, 20, 16, 44, true)
    -- The outer portal is offset west in local coordinates. From the original road,
    -- follow the forecourt to X=-10, then turn right at Z=21 into the original arch.
    local function xWall(name, x1, x2, z)
        masonryLocal(name, (x1+x2)/2, 6.5, z, x2-x1, 12, 1.5, stone)
    end
    local function zWall(name, x, z1, z2)
        masonryLocal(name, x, 6.5, (z1+z2)/2, 1.5, 12, z2-z1, stone)
    end
    zWall("Gatehouse exterior side wall", -19.25, 16, 36)
    zWall("Gatehouse exterior side wall", 19.25, 16, 36)
    xWall("Offset entry masonry", -20, -14.5, 35.25)
    xWall("Offset entry masonry", -5.5, 20, 35.25)
    masonryLocal("Offset doorway lintel", -10, 10.5, 35.25, 9, 4, 1.5, trim)
    xWall("Gatehouse rear masonry", -20, -7.5, 16.75)
    xWall("Gatehouse rear masonry", 7.5, 20, 16.75)
    masonryLocal("Inner doorway lintel", 0, 10.5, 16.75, 15, 4, 1.5, trim)
    zWall("Bent passage dividing wall", -4, 25.5, 35)
    -- Join annex to the original gate jambs. Prevent a narrow side bypass around the bend.
    for _, side in {-1, 1} do
        zWall("Gate connector return wall", side * 8.15, 5, 16.75)
    end
    -- One separate guardroom per gate, with a 7-stud clear doorway off the cross passage.
    zWall("Guardroom partition", 6.5, 16.75, 18)
    zWall("Guardroom partition", 6.5, 25, 35)
    masonryLocal("Guardroom doorway lintel", 6.5, 10.5, 21.5, 1.5, 4, 7, trim)
    -- The lower ceiling does not reach the original 24-stud wall walk.
    masonryLocal("Gatehouse stone ceiling", 0, 13.5, 26, 40, 1.6, 20, dark)
    masonryLocal("Gate connector ceiling", 0, 13.5, 10.5, 18, 1.6, 11, dark)
    -- Decorative voussoirs and ribs leave the walking envelope completely clear.
    for _, z in {35.95, 29, 23.5} do
        for i = 0, 11 do
            local a = (i + 0.5) * math.pi / 12
            p("Vaulted stone rib", -10 + 4.5 * math.cos(a), 7.8 + 4.5 * math.sin(a), z,
                1.3, 1.15, 0.55, trim, Enum.Material.Limestone, false, a - math.pi / 2)
        end
    end
    for _, x in {-14.7, -5.3} do
        p("Offset portal stone jamb", x, 4.2, 36.03, 0.65, 7.4, 0.35, trim, Enum.Material.Limestone, false)
    end
    -- Raised iron grate remains a scenic object high above the walkable portal.
    for i = -2, 2 do
        p("Raised outer grate bar", -10+i*1.5, 10.2, 34.4, 0.18, 2, 0.18, iron, Enum.Material.Metal, false)
    end
    p("Raised outer grate rail", -10, 10.6, 34.4, 7, 0.25, 0.22, iron, Enum.Material.Metal, false)
    -- Wall-mounted lights only, with a single fixture in each zone.
    for _, light in {{-18.1, 5.8, 28}, {5.35, 5.8, 27}, {18.1, 5.8, 30}} do
        local x, y, z = light[1], light[2], light[3]
        p("Gate lantern wall bracket", x, y+0.45, z, 0.8, 0.18, 0.25, iron, Enum.Material.Metal, false)
        lantern(annex, frame:PointToWorldSpace(Vector3.new(x, y, z)), 10, 0.55)
    end
    p("Abandoned guard bench", 17, 1.25, 25, 1.3, 1.5, 4, oak, Enum.Material.WoodPlanks, false)
    p("Guard supply crate", 16, 1.4, 32, 2, 1.8, 2, oak, Enum.Material.WoodPlanks, false)
    p("Guardroom faded banner", 18.39, 8, 24, 0.1, 4, 3, cloth, Enum.Material.Fabric, false)
    g:SetAttribute("GatehouseRevision", "17.8.4")
    g:SetAttribute("GatehouseFrame", frame)
end

'''
AUDIT = r'''
-- [Origins17.8.4] Inspect actual generated route geometry after all scenery is built.
local function auditBentGates(root, defensesFolder)
    local total, clear = 0, 0
    local overlaps = OverlapParams.new()
    overlaps.FilterType = Enum.RaycastFilterType.Include
    overlaps.FilterDescendantsInstances = {root}
    local terrainParams = RaycastParams.new()
    terrainParams.FilterType = Enum.RaycastFilterType.Include
    terrainParams.FilterDescendantsInstances = {workspace.Terrain}
    for _, gate in defensesFolder:GetChildren() do
        if gate:GetAttribute("GatehouseRevision") == "17.8.4" then
            total += 1
            local frame = gate:GetAttribute("GatehouseFrame")
            local floorParams = RaycastParams.new()
            floorParams.FilterType = Enum.RaycastFilterType.Include
            floorParams.FilterDescendantsInstances = {gate}
            local ok = true
            local function sample(x, z)
                local center = frame * CFrame.new(x, 3.65, z)
                for _, hit in workspace:GetPartBoundsInBox(center, Vector3.new(4.4, 6, 4.4), overlaps) do
                    if hit.CanCollide then
                        if ok then warn("[Origins17.8.4] Gate route obstruction", gate.Name, x, z, hit:GetFullName()) end
                        ok = false
                    end
                end
                local start = frame:PointToWorldSpace(Vector3.new(x, 0.9, z))
                local floorHit = workspace:Raycast(start, Vector3.new(0, -6, 0), floorParams)
                local terrainHit = workspace:Raycast(start + Vector3.new(0, 5, 0), Vector3.new(0, -14, 0), terrainParams)
                if not floorHit or math.abs(floorHit.Position.Y - 0.5) > 0.08
                    or (terrainHit and terrainHit.Position.Y >= 0.35) then
                    if ok then warn("[Origins17.8.4] Gate floor obstruction", gate.Name, x, z) end
                    ok = false
                end
            end
            -- Main road -> offset outer portal -> cross passage -> original inner arch.
            -- Include the branch into the accessible guardroom.
            for _, route in {
                {{0,42},{-10,42},{-10,21},{0,21},{0,-10}},
                {{0,21},{12,21},{12,30}},
            } do
                for i = 1, #route-1 do
                    local a, b = route[i], route[i+1]
                    local steps = math.max(1, math.ceil(math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)))
                    for j = 0, steps do
                        local t = j/steps
                        sample(a[1]+(b[1]-a[1])*t, a[2]+(b[2]-a[2])*t)
                    end
                end
            end
            gate:SetAttribute("GatehouseRouteClear", ok)
            if ok then clear += 1 end
            print("[Origins17.8.4]", gate.Name, if ok then "CLEAR" else "BLOCKED")
        end
    end
    root:SetAttribute("BentGatehouseCount", total)
    root:SetAttribute("BentGatehouseClearCount", clear)
    local report = string.format("[Origins17.8.4] Bent gatehouse routes clear: %d/%d (expected 4)", clear, total)
    if total == 4 and clear == 4 then print(report) else warn(report) end
end

'''

DOC = '''\n\n### Update 17.8.4 — Bent-entrance gatehouses\n\nAll four cardinal gates retain their existing Y=24 rampart bridges and tower interiors. Low exterior masonry gatehouses have an offset nine-stud entry, two right-angle passage turns, paved floors, an accessible guardroom, decorative vault ribs, raised grates and wall lights. Terrain clearance is limited to the new floor footprints; decorative vegetation intersecting these extensions is excluded from the final scenery. The original road alignment and portal gameplay remain unchanged; the route bends within each gatehouse forecourt. Server audit samples collision, floor support and terrain along both the through-route and guardroom branch. No moat, operating drawbridge, upper annex access or citadel change in this phase.\n'''


def replace_once(s, old, new):
    if s.count(old) != 1:
        raise ValueError(f'Expected exactly one anchor: {old[:110]!r}; found {s.count(old)}')
    return s.replace(old, new, 1)


def transform(s):
    if MARK in s:
        raise ValueError('Update 17.8.4 already installed; no files changed.')
    for anchor in ('[Origins17.8.3.6]', '[Origins17.8.3.5]', '[Origins17.8.3.3]', 'ipairs(materials)', 'local function auditTowerFloors('):
        if anchor not in s:
            raise ValueError(f'Expected confirmed fortress baseline; missing {anchor}')
    a = 'local function walkGate(parent, at, yaw, title)'
    s = replace_once(s, a, BUILD + a)
    a = '\tp("Raised portcullis cross rail", 0, 20.4, 0, 15, 0.25, 0.25, iron, Enum.Material.Metal, false)\nend'
    s = replace_once(s, a, a[:-3] + '\tbuildBentGate(g, frame)\nend')
    a = 'or overlap(152, 172, 144, 211)'
    s = replace_once(s, a, a + '''
            -- The new low gatehouses extend outward beyond the existing wall strips.
            or overlap(-24, 24, -264, -232)
            or overlap(-24, 24, 256, 288)
            or overlap(-220, -188, -9, 39)
            or overlap(188, 220, -9, 39)''')
    a = 'function Kingdom.build(world)'
    s = replace_once(s, a, AUDIT + a)
    a = '\tlocal fortifications = assert(group:FindFirstChild("Fallen kingdom outer fortifications"))'
    s = replace_once(s, a, a + '\n\tauditBentGates(root, fortifications)')
    return s


def geometry_test():
    # Independent 2D check of the specified solid walls against a 4.4-stud route envelope.
    # Heights and rotated Roblox geometry are checked separately by the runtime audit.
    walls = [(-20,-18.5,16,36),(18.5,20,16,36),(-20,-14.5,34.5,36),(-5.5,20,34.5,36),
             (-20,-7.5,16,17.5),(7.5,20,16,17.5),(-4.75,-3.25,25.5,35),
             (-8.9,-7.4,5,16.75),(7.4,8.9,5,16.75),
             (5.75,7.25,16.75,18),(5.75,7.25,25,35),
             (-9,-7.5,-5,5),(7.5,9,-5,5)]
    for route in [[(0,42),(-10,42),(-10,21),(0,21),(0,-10)],[(0,21),(12,21),(12,30)]]:
        for a,b in zip(route,route[1:]):
            steps = math.ceil(math.dist(a,b))
            for i in range(steps+1):
                t = i/steps
                x,z = (a[k]+(b[k]-a[k])*t for k in (0,1))
                assert not any(x+2.2>l and x-2.2<r and z+2.2>f and z-2.2<h for l,r,f,h in walls), (x,z)
                assert (-8.8 <= x <= 8.8 and -12 <= z <= 16) or (-20 <= x <= 20 and 16 <= z <= 44), (x,z)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    root = Path.cwd()
    paths = (M,D)
    if not (root/'.git').is_dir() or not all((root/p).is_file() for p in paths):
        sys.exit(r'Run from C:\RiftHarvest')
    geometry_test()
    original = {p:(root/p).read_text(encoding='utf-8') for p in paths}
    try:
        changed = {M:transform(original[M]), D:original[D]+DOC}
    except ValueError as e:
        sys.exit(str(e))
    print('PASS: confirmed tower/roof/floor anchors; original bridge geometry retained.')
    print('PASS: planned route and guardroom branch have a 4.4-stud clear horizontal envelope.')
    for p in paths:
        print(('Would update: ' if args.dry_run else 'Prepared: ')+str(p))
    if args.dry_run:
        return
    def exe(name):
        return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt, compiler, linter = map(exe,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)):
        sys.exit('Missing local validation tools; no files changed.')
    backup = root/'.git'/'riftharvest-patch-backups'/('bent-gates-1784-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup/p).parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(root/p,backup/p)
    try:
        for p in paths:
            (root/p).write_text(changed[p],encoding='utf-8',newline='\n')
        for _ in range(2):
            subprocess.run([str(fmt),str(M)],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',str(M)],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',str(M)],cwd=root,check=True)
        subprocess.run([str(linter),'src'],cwd=root,check=True)
    except BaseException:
        for p in paths:
            shutil.copy2(backup/p,root/p)
        print('Installation failed; original files restored.',file=sys.stderr)
        raise
    print('SUCCESS: Update 17.8.4 installed; backup:',backup)
    print('Run full checks and verify the gatehouse runtime audit. No commit or push performed.')

if __name__=='__main__':
    main()
