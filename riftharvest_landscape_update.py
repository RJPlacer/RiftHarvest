#!/usr/bin/env python3
"""RiftHarvest Update 9 — open-field gate, continuous terrain and natural ponds.
Designed for commit f9045e4. Run from C:\\RiftHarvest. No network or Git writes.
"""
from pathlib import Path
from datetime import datetime
import argparse
import re
import shutil
import subprocess
import sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true', help='Validate source anchors without changing files.')
args = parser.parse_args()
ROOT = Path.cwd()
if not (ROOT / 'src/server/AshenHollow.luau').is_file() or not (ROOT / 'scripts/check.py').is_file():
    sys.exit('Run this script from the RiftHarvest repository root.')

paths = [
    'src/server/AshenHollow.luau', 'src/server/ChapterEnvironment.luau',
    'src/server/OriginsChurch.luau', 'src/server/World.luau',
    'src/server/Scenery.luau', 'src/server/Landscape.luau',
    'src/server/Highlands.luau', 'src/server/GameService.luau',
    'src/client/Main.client.luau', 'docs/WILDLANDS.md',
]
old = {p: (ROOT / p).read_text(encoding='utf-8') for p in paths}
new = old.copy()

def replace(path, before, after):
    n = new[path].count(before)
    if n != 1:
        raise RuntimeError(f'{path}: expected one exact anchor, found {n}. No files written. Check your checkout.')
    new[path] = new[path].replace(before, after, 1)

def segment(path, start, end, after):
    source = new[path]
    if source.count(start) != 1 or source.count(end) != 1:
        raise RuntimeError(f'{path}: missing or ambiguous segment anchors. No files written.')
    a = source.index(start)
    b = source.index(end, a + len(start))
    new[path] = source[:a] + after.rstrip() + '\n' + source[b:]

# One underlying terrain surface instead of a Part with separately raised grass patches.
p = 'src/server/AshenHollow.luau'
segment(p, 'function Hollow.ground(root)', 'local function group(parent, name)', r'''
function Hollow.ground(root)
    local terrain = workspace.Terrain
    -- Terrain voxels use a four-stud grid. All flat ground ends at the same Y=0.
    -- Leave a slightly wider grid-aligned cutout for the existing ditch and bridge.
    local function ground(x1, x2, z1, z2, material)
        terrain:FillBlock(
            CFrame.new((x1 + x2) / 2, -6, (z1 + z2) / 2),
            Vector3.new(x2 - x1, 12, z2 - z1),
            material
        )
    end
    ground(-492, 68, -552, 352, Enum.Material.Grass)
    ground(88, 492, -552, 352, Enum.Material.Grass)
    ground(68, 88, -552, -60, Enum.Material.Grass)
    ground(68, 88, -8, 352, Enum.Material.Grass)
    -- Match the old ditch's exact non-voxel-aligned edge with narrow flush shoulders.
    -- The end strip keeps the last existing escape step connected to firm ground.
    for _, edge in {
        { 67, 69, -58, -9 },
        { 87, 89, -58, -9 },
        { 68, 88, -61, -58 },
        { 68, 88, -9, -6 },
    } do
        Scenery.part(root, "Flush ditch shoulder", Vector3.new(edge[2] - edge[1], 2, edge[4] - edge[3]), CFrame.new((edge[1] + edge[2]) / 2, -1.02, (edge[3] + edge[4]) / 2), ash, Enum.Material.Ground, true)
    end
    -- Keep churches, houses, roads and mines free of tall terrain decorations.
    -- These fills are level material changes, not raised platforms; none crosses the ditch.
    for _, area in {
        { -96, 68, -84, 100 },
        { 88, 144, -60, 84 },
        { -292, 292, 8, 24 },
        { -8, 8, -192, 132 },
        { -144, -92, -152, -92 },
        { -232, -204, -72, -24 },
        { -72, -32, -76, -32 },
        { 32, 68, -88, -44 },
        { -96, -52, 24, 68 },
        { 36, 80, -4, 40 },
        { -76, -32, 56, 96 },
        { 32, 76, 56, 96 },
        { -116, -76, 128, 172 },
        { 72, 116, 140, 180 },
        { 292, 324, -108, -16 },
        { 0, 56, 112, 128 },
        { 32, 56, 108, 132 },
    } do
        ground(area[1], area[2], area[3], area[4], Enum.Material.Ground)
    end
end

''')

# Remove the old artificial disk over the central ground.
p = 'src/server/World.luau'
replace(p, '''\tScenery.disk(
\t\troot,
\t\t"Old village commons",
\t\tVector3.new(0, 0.13, 26),
\t\t83,
\t\t102,
\t\tColor3.fromRGB(112, 106, 81),
\t\tEnum.Material.Ground
\t)\n''', '')

# Relocate all gate pieces together; keep the existing world.originGate interaction anchor.
p = 'src/server/ChapterEnvironment.luau'
segment(p, '\tworld.originGate = box("Ancestral Gate", 18, 2, 8, 2, 4, 1, bronze)', '\tworld.villageForge = marker(', r'''
    -- Southern meadow, east of the imperial road. The opening faces the main road.
    local gateCenter = Vector3.new(44, 0, 120)
    local gateFrame = CFrame.lookAt(gateCenter, gateCenter + Vector3.new(-1, 0, 0))
    local gate = Instance.new("Model")
    gate.Name, gate.Parent = "Ancestral Gate Clearing", root
    local function gatePiece(name, offset, size, color, material, solid)
        local cf = gateFrame * CFrame.new(offset)
        local part = World.part(gate, name, size, cf.Position, color, material)
        part.CFrame = cf
        part.CanCollide, part.CanQuery = solid == true, solid == true
        return part
    end
    -- Low flush stone plaza and a clear footpath, with no raised grassy slab.
    Scenery.disk(gate, "Weathered waygate paving", gateCenter + Vector3.new(0, 0.16, 0), 10.5, 10.5, slate, Enum.Material.Slate)
    local path = World.part(gate, "Meadow waygate path", Vector3.new(31, 0.12, 6.5), Vector3.new(22, 0.24, 120), Color3.fromRGB(115, 102, 80), Enum.Material.Ground)
    path.CanCollide, path.CanQuery = false, false
    world.originGate = gatePiece("Ancestral Gate", Vector3.new(0, 2, 0), Vector3.new(2, 4, 1), bronze, Enum.Material.Slate, false)
    world.originGate.Transparency = 1
    for _, side in { -1, 1 } do
        gatePiece("Waygate footing", Vector3.new(side * 4.6, 0.48, 0), Vector3.new(2.7, 0.96, 3.2), slate, Enum.Material.Cobblestone, true)
        gatePiece("Ancestral Gate pillar", Vector3.new(side * 4.6, 4.18, 0), Vector3.new(1.7, 7, 2.25), slate, Enum.Material.Cobblestone, true)
        gatePiece("Pillar capital", Vector3.new(side * 4.6, 7.83, 0), Vector3.new(2.5, 0.6, 2.9), bronze, Enum.Material.Slate, true)
        gatePiece("Waygate lantern base", Vector3.new(side * 7, 0.7, -5), Vector3.new(1.4, 1.4, 1.4), slate, Enum.Material.Cobblestone, true)
        local flame = gatePiece("Waygate lantern", Vector3.new(side * 7, 1.72, -5), Vector3.new(0.65, 0.72, 0.65), Color3.fromRGB(151, 229, 194), Enum.Material.Neon, false)
        local light = Instance.new("PointLight")
        light.Color, light.Brightness, light.Range, light.Parent = flame.Color, 1.45, 17, flame
    end
    gatePiece("Ancestral Gate lintel", Vector3.new(0, 8.3, 0), Vector3.new(11.6, 1.05, 2.7), slate, Enum.Material.Cobblestone, true)
    local sigil = gatePiece("Ancestral Gate sigil", Vector3.new(0, 8.2, -1.49), Vector3.new(1.3, 1.3, 0.24), Color3.fromRGB(136, 210, 170), Enum.Material.Neon, false)
    sigil.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
    World.label(world.originGate, "ANCESTRAL GATE\nTravel to your homeland")
    local guide = box("Ancestral Gate trail sign", 10, 1.7, 116.5, 1.1, 3.4, 1.1, bronze, Enum.Material.Wood)
    guide.CanCollide, guide.CanQuery = false, false
    World.label(guide, "ANCESTRAL GATE\nFollow the east footpath")
''')

# Restore the church wall where the old travel passage used to be.
p = 'src/server/OriginsChurch.luau'
replace(p, '''\t\t\t-- The first bay stays open at floor level for the ancestral gate beside the church.
\t\t\tif z ~= 8 then
\t\t\t\tblock(
\t\t\t\t\tnave,
\t\t\t\t\t"Nave masonry wall",
\t\t\t\t\tVector3.new(x, 4.7, z),
\t\t\t\t\tVector3.new(2, 9.4, 10.2),
\t\t\t\t\tstone,
\t\t\t\t\ttrue
\t\t\t\t)
\t\t\tend''', '''\t\t\t-- The Ancestral Gate is outside; the nave no longer needs a travel passage.
\t\t\tblock(
\t\t\t\tnave,
\t\t\t\t"Nave masonry wall",
\t\t\t\tVector3.new(x, 4.7, z),
\t\t\t\tVector3.new(2, 9.4, 10.2),
\t\t\t\tstone,
\t\t\t\ttrue
\t\t\t)''')
replace(p, '''\t\t\tif z ~= 8 then
\t\t\t\tglassWindow(nave, Vector3.new(x - side * 1.08, 9.3, z), true)
\t\t\tend''', '''\t\t\tglassWindow(nave, Vector3.new(x - side * 1.08, 9.3, z), true)''')

# Sculpt the pond inside the real terrain, rather than stacking two colored discs.
p = 'src/server/Scenery.luau'
segment(p, 'function Scenery.pond(parent, pos, rx, rz)', 'function Scenery.house(parent, position, turn, variant)', r'''
function Scenery.pond(parent, pos, rx, rz)
    local terrain = workspace.Terrain
    local region = Region3.new(
        Vector3.new(pos.X - rx - 12, -12, pos.Z - rz - 12),
        Vector3.new(pos.X + rx + 12, 4, pos.Z + rz + 12)
    ):ExpandToGrid(4)
    local corner = region.CFrame.Position - region.Size / 2
    local nx, ny, nz = region.Size.X / 4, region.Size.Y / 4, region.Size.Z / 4
    local materials, occupancies = terrain:ReadVoxels(region, 4)
    -- An irregular elliptical basin, with a gently rising shoreline at Y=0.
    -- A terrain voxel has one material, so partial ground cells form the bank;
    -- fully excavated cells above the sediment are filled with actual water.
    local function radius(x, z)
        local dx, dz = (x - pos.X) / rx, (z - pos.Z) / rz
        local theta = math.atan2(dz, dx)
        return math.sqrt(dx * dx + dz * dz) / (1 + 0.075 * math.sin(theta * 3 + 0.5) + 0.045 * math.cos(theta * 5))
    end
    for ix = 1, nx do
        local x = corner.X + (ix - 0.5) * 4
        for iy = 1, ny do
            local bottom = corner.Y + (iy - 1) * 4
            for iz = 1, nz do
                local z = corner.Z + (iz - 0.5) * 4
                local r = radius(x, z)
                -- Preserve the pre-existing road/materials outside the organic shoreline.
                if r < 1.15 then
                    local slope = math.clamp((1.15 - r) / 0.34, 0, 1)
                    local bed = -4 * slope - 1.5 * math.clamp((0.81 - r) / 0.81, 0, 1)
                    local fill = math.clamp((bed - bottom) / 4, 0, 1)
                    local material = Enum.Material.Air
                    if fill > 0 then
                        material = if r > 1.02 then Enum.Material.Grass else Enum.Material.Ground
                    elseif r < 0.91 and bottom < -0.3 then
                        material = Enum.Material.Water
                        fill = math.clamp((-0.3 - bottom) / 4, 0, 1)
                    end
                    materials[ix][iy][iz], occupancies[ix][iy][iz] = material, fill
                end
            end
        end
    end
    terrain:WriteVoxels(region, 4, materials, occupancies)
    -- Irregular shore decoration; no artificial ring or floating lily-pad parts.
    for i = 1, 14 do
        local angle = i * 2.399963
        local spread = 1.11 + 0.06 * math.sin(i * 4.2)
        local edge = pos + Vector3.new(math.cos(angle) * rx * spread, 0, math.sin(angle) * rz * spread)
        if i % 3 == 0 then
            Scenery.rock(parent, edge, 0.45 + i % 4 * 0.16, angle)
        else
            for j = 1, 3 do
                local reed = edge + Vector3.new(j * 0.27, 0, j * 0.24)
                local height = 0.8 + (i + j) % 5 * 0.21
                local stem = Scenery.part(parent, "Shore reed", Vector3.new(0.09, height, 0.1), CFrame.new(reed + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, angle, (j - 2) * 0.13), sage, Enum.Material.Grass, false)
                stem.CastShadow = false
            end
        end
    end
end
''')
replace(p, '''\tScenery.pond(root, Vector3.new(123, 0, 113), 29, 23)
\tScenery.pond(root, Vector3.new(-337, 0, 40), 24, 20)''', '''\tScenery.pond(root, Vector3.new(123, 0, 113), 29, 23)
\tScenery.pond(root, Vector3.new(-337, 0, 46), 24, 16)
\t-- Reserve the ponds, waygate clearing and trail from random solid scenery.
\tlocal function reserved(x, z, margin)
\t\tlocal function pond(cx, cz, rx, rz)
\t\t\treturn ((x - cx) / (rx * 1.18 + margin)) ^ 2 + ((z - cz) / (rz * 1.18 + margin)) ^ 2 < 1
\t\tend
\t\treturn pond(123, 113, 29, 23) or pond(-337, 46, 24, 16)
\t\t\tor (x - 44) ^ 2 + (z - 120) ^ 2 < (15 + margin) ^ 2
\t\t\tor (x > -margin and x < 44 + margin and math.abs(z - 120) < 5 + margin)
\tend''')
replace(p, '''\t\t\tScenery.tree(root, at, random:NextNumber(0.72, 1.22), if at.X < 0 then 1 else 2)''', '''\t\t\tlocal scale = random:NextNumber(0.72, 1.22)
\t\t\tif not reserved(at.X, at.Z, 5) then
\t\t\t\tScenery.tree(root, at, scale, if at.X < 0 then 1 else 2)
\t\t\tend''')
replace(p, '''\t\t\tScenery.flowers(
\t\t\t\troot,
\t\t\t\tcluster + Vector3.new(random:NextNumber(-22, 22), 0.25, random:NextNumber(-20, 20)),
\t\t\t\ti + math.floor(math.abs(cluster.X))
\t\t\t)''', '''\t\t\tlocal at = cluster + Vector3.new(random:NextNumber(-22, 22), 0.25, random:NextNumber(-20, 20))
\t\t\tif not reserved(at.X, at.Z, 1) then
\t\t\t\tScenery.flowers(root, at, i + math.floor(math.abs(cluster.X)))
\t\t\tend''')
replace(p, 'and not inIrondeepMine(x, z, 0.8) then', 'and not inIrondeepMine(x, z, 0.8) and not reserved(x, z, 1) then')
replace(p, 'if not inIrondeepMine(x, z, 5) then', 'if not inIrondeepMine(x, z, 5) and not reserved(x, z, 5) then')

# Remove Grimhorn's overlapping slab. The same level terrain continues through the valley.
p = 'src/server/Highlands.luau'
replace(p, '\tblock("Ochre valley", 0, -1, 633, 194, 2, 258, Color3.fromRGB(119, 115, 69), Enum.Material.Grass)', '\t-- The continuous valley ground is constructed in Landscape.build.')

p = 'src/server/Landscape.luau'
if 'Pick fields beyond buildings, paths and the bridge cutout for animated grass.' not in old[p]:
    raise RuntimeError('Unexpected Landscape source: no files written.')
new[p] = r'''local Scenery = require(script.Parent.Scenery)
local Landscape = {}

function Landscape.build(world)
    local terrain = workspace.Terrain
    local function level(x1, x2, z1, z2, material)
        terrain:FillBlock(CFrame.new((x1 + x2) / 2, -6, (z1 + z2) / 2), Vector3.new(x2 - x1, 12, z2 - z1), material)
    end
    -- The meadow ends at Z=352; the corridor and valley overlap, at the same elevation.
    level(-112, 112, 348, 512, Enum.Material.Grass)
    level(-100, 100, 504, 764, Enum.Material.Grass)
    level(-8, 8, 348, 756, Enum.Material.Ground)
    -- Keep the clan buildings, farm, river, mine and gathering routes flat.
    for _, area in {
        { -40, 72, 528, 580 },
        { -64, -44, 520, 736 },
        { 44, 72, 612, 664 },
    } do
        level(area[1], area[2], area[3], area[4], Enum.Material.Ground)
    end
    local grove = Instance.new("Folder")
    grove.Name, grove.Parent = "Grimhorn Foothills", world.root
    local ray = RaycastParams.new()
    ray.FilterType = Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances = { terrain }
    ray.IgnoreWater = true
    local function treeAt(x, z, scale, variant)
        local hit = workspace:Raycast(Vector3.new(x, 25, z), Vector3.new(0, -40, 0), ray)
        if hit then
            Scenery.tree(grove, hit.Position, scale, variant)
        end
    end
    -- Shallow overlapping domes sit on the same land surface, well away from the trail.
    -- Unlike rectangular FillBlock patches, they taper into the continuous meadow.
    for _, side in { -1, 1 } do
        for i = 1, 4 do
            local r = 29 + (i % 3) * 4
            local x = side * (72 + 5 * (i % 2))
            local z = 366 + i * 30 + side * 3
            terrain:FillBall(Vector3.new(x, -r + 3 + i % 2, z), r, Enum.Material.Grass)
        end
    end
    -- Raycast after forming all hills so trunks do not float or disappear in their slopes.
    for _, side in { -1, 1 } do
        for i = 1, 6 do
            local z = 361 + i * 22 + math.sin(i * 3) * 6
            local x = side * (37 + (i * 19) % 50)
            treeAt(x, z, 0.82 + (i % 4) * 0.13, i % 2 + 1)
        end
    end
    Scenery.part(grove, "Old Grimhorn road", Vector3.new(11.5, 0.18, 162), CFrame.new(0, 0.22, 431), Color3.fromRGB(119, 102, 77), Enum.Material.Ground, false)
end

return Landscape
'''

# Direct new players toward the church; update quest guidance to the relocated gate.
p = 'src/server/GameService.luau'
replace(p, '\t\tself:teleport(player, self.world.awakeningSpawn or Vector3.new(0, 5, 19))', '''\t\tself:teleport(
\t\t\tplayer,
\t\t\tself.world.awakeningSpawn or Vector3.new(0, 5, 19),
\t\t\tif self.world.awakeningSpawn then Vector3.new(0, 0, -1) else nil
\t\t)''')
replace(p, 'Choose a circlet, then cross the Ancestral Gate beside the altar.', 'Choose a circlet, then follow the road south to the Ancestral Gate in the east meadow.')
p = 'src/client/Main.client.luau'
replace(p, 'Choose a circlet at the altar, then cross the Ancestral Gate.', 'Choose a circlet at the altar, then follow the south road to the Ancestral Gate in the east meadow.')
p = 'docs/WILDLANDS.md'
replace(p, 'then take the Ancestral Gate on the east side of the courtyard.', 'then follow the south road to the open Ancestral Gate clearing in the east meadow (X=44, Z=120).')
new[p] += '''\n### Update 9 — Gate clearing and continuous landscape\n\nThe Ancestral Gate is a separate outdoor landmark approached by a footpath from the imperial road. The old church-side gate and travel opening are gone. New characters are oriented toward the church. The meadow and Grimhorn valley use continuous terrain at the same ground level instead of overlapping flat Parts and raised grass rectangles. The existing defensive ditch is retained as a grid-aligned terrain opening. Both decorative ponds are now irregular shallow terrain basins with terrain water; nearby random scenery is excluded from the water and gate path. Existing resource coordinates, gameplay rules, and save schema are unchanged.\n\nStudio acceptance: check the church entrance and altar, gate prompt from the road, all homeland arrivals, the defensive bridge and its escape steps, the actual water and its walkable shoreline, the Sylvaris road, Grimhorn approach, Irondeep mine and lower gallery, and the absence of terrain grass inside the principal structures. Inspect the new terrain boundaries, tree placement, rendering performance and Output in a live Studio session. This is a procedural terrain pass, not imported Blender mesh art.\n'''

# Validate every source anchor before modifying the project.
if args.dry_run:
    for p in paths:
        print('Would update:', p)
    print('All patch anchors matched. No files changed.')
    sys.exit(0)

# This patch is based on the clean f9045e4 checkout. Do not overwrite local edits.
status = subprocess.run(['git', 'status', '--porcelain', '--', *paths], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()
if status:
    sys.exit('Touched files have local changes. Commit/stash or review them first; this updater will not overwrite them:\n' + status)
formatter = ROOT / '.tools' / ('stylua.exe' if sys.platform == 'win32' else 'stylua')
if not formatter.is_file():
    sys.exit(f'Formatter not found: {formatter}. No files changed.')
backup = ROOT / '.git' / 'riftharvest-patch-backups' / ('landscape-' + datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for p in paths:
    dest = backup / p
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(ROOT / p, dest)
try:
    for p in paths:
        (ROOT / p).write_text(new[p], encoding='utf-8', newline='\n')
        print('Updated:', p)
    subprocess.run([str(formatter), *[p for p in paths if p.endswith('.luau')]], cwd=ROOT, check=True)
except BaseException:
    for p in paths:
        shutil.copy2(backup / p, ROOT / p)
    print('Patch/format failed: originals restored.', file=sys.stderr)
    raise
print('Backup:', backup)
print('Applied locally. Run python scripts/rtk.py test python scripts/check.py, then Studio. No commit or push performed.')
