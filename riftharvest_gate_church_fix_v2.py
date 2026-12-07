#!/usr/bin/env python3
"""RiftHarvest corrective update 10.1. Run from project root after gate_church_fix.py.
Preserves uncommitted Update 9/10 changes. No network or Git writes.
"""
from pathlib import Path
from datetime import datetime
import argparse, shutil, subprocess, sys, textwrap

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true')
args = parser.parse_args()
root = Path.cwd()
paths = ['src/server/ChapterEnvironment.luau','src/server/OriginsChurch.luau','src/server/AshenHollow.luau','docs/WILDLANDS.md']
if not all((root / p).is_file() for p in paths):
    sys.exit('Run from C:\\RiftHarvest with the previous patch applied.')
old = {p:(root/p).read_text(encoding='utf-8') for p in paths}
new = old.copy()

def replace(p, a, b):
    if new[p].count(a) != 1:
        raise SystemExit(f'{p}: expected one anchor, got {new[p].count(a)}. No files changed.')
    new[p] = new[p].replace(a,b,1)

def region(p, a, b, code):
    s = new[p]
    if s.count(a) != 1 or s.count(b) != 1:
        raise SystemExit(f'{p}: expected unique anchors. No files changed.')
    start = s.index(a)
    end = s.index(b, start + len(a))
    new[p] = s[:start] + textwrap.indent(textwrap.dedent(code).strip(), '\t') + '\n' + s[end:]

p = paths[0]
# Remove the premature altar block AND the flawed gate geometry in one operation.
# The previous patch was formatted by StyLua; the comment and marker are stable.
region(p, '\t-- Reworked Ancestral Gate: broader stone portal in the meadow, plus a church floor pass.', '\tworld.villageForge = marker(', r'''
    -- The gate uses local X for width, Y for height and Z for depth.
    local gateCenter = Vector3.new(44, 0, 120)
    local gateFrame = CFrame.lookAt(gateCenter, gateCenter + Vector3.new(-1, 0, 0))
    local gate = Instance.new("Model")
    gate.Name, gate.Parent = "Ancestral Gate Clearing", root
    local stone = Color3.fromRGB(126, 129, 120)
    local pale = Color3.fromRGB(161, 163, 153)
    local aged = Color3.fromRGB(93, 100, 92)
    local function gatePiece(name, offset, size, color, material, solid, rotation)
        local cf = gateFrame * CFrame.new(offset) * (rotation or CFrame.identity)
        local part = World.part(gate, name, size, cf.Position, color, material)
        part.CFrame = cf
        part.CanCollide, part.CanQuery = solid == true, solid == true
        return part
    end
    Scenery.disk(gate, "Weathered waygate paving", gateCenter + Vector3.new(0, 0.25, 0), 11, 10, aged, Enum.Material.Slate)
    local path = World.part(gate, "Meadow waygate path", Vector3.new(31, 0.12, 6.5), Vector3.new(22, 0.24, 120), Color3.fromRGB(115, 102, 80), Enum.Material.Ground)
    path.CanCollide, path.CanQuery = false, false
    -- Broad threshold and three shallow steps on the road-facing side (-Z).
    gatePiece("Waygate stone platform", Vector3.new(0, 0.36, 0), Vector3.new(14.6, 0.72, 7.4), stone, Enum.Material.Slate, true)
    for i = 1, 3 do
        local rise = i * 0.18
        gatePiece("Worn entrance step", Vector3.new(0, rise / 2, -7.1 + i * 1.05), Vector3.new(9.2, rise, 1.12), pale, Enum.Material.Slate, true)
    end
    -- Tall, layered piers and masonry courses. The walk-through opening stays clear.
    for _, side in { -1, 1 } do
        local x = side * 4.85
        gatePiece("Carved pier plinth", Vector3.new(x, 1.08, 0), Vector3.new(3.65, 0.72, 3.7), aged, Enum.Material.Cobblestone, true)
        gatePiece("Pier base molding", Vector3.new(x, 1.55, 0), Vector3.new(3.18, 0.42, 3.25), pale, Enum.Material.Slate, true)
        gatePiece("Ancient stone pier", Vector3.new(x, 4.65, 0), Vector3.new(2.7, 5.8, 2.8), stone, Enum.Material.Cobblestone, true)
        for i = 1, 4 do
            gatePiece("Pier masonry joint", Vector3.new(x, 1.76 + i * 1.12, -1.41), Vector3.new(2.7, 0.045, 0.035), aged, Enum.Material.Slate, false)
        end
        for _, trim in { -1, 1 } do
            gatePiece("Carved vertical pilaster", Vector3.new(x + trim * 0.82, 4.66, -1.54), Vector3.new(0.31, 5.42, 0.34), pale, Enum.Material.Slate, false)
        end
        gatePiece("Pier capital", Vector3.new(x, 7.64, 0), Vector3.new(3.3, 0.48, 3.35), pale, Enum.Material.Slate, true)
        gatePiece("Outer buttress", Vector3.new(side * 6.5, 3.7, 0.33), Vector3.new(1.12, 5.2, 3.25), aged, Enum.Material.Cobblestone, true)
        gatePiece("Buttress coping", Vector3.new(side * 6.5, 6.5, 0.33), Vector3.new(1.55, 0.42, 3.65), pale, Enum.Material.Slate, true)
        gatePiece("Waygate lantern pedestal", Vector3.new(side * 7.65, 0.66, -5.6), Vector3.new(1.2, 1.32, 1.2), aged, Enum.Material.Slate, true)
        local flame = gatePiece("Waygate lantern", Vector3.new(side * 7.65, 1.69, -5.6), Vector3.new(0.62, 0.74, 0.62), Color3.fromRGB(151, 227, 203), Enum.Material.Neon, false)
        local light = Instance.new("PointLight")
        light.Color, light.Brightness, light.Range, light.Parent = flame.Color, 1.35, 19, flame
    end
    -- Segmented round arch, rather than a single straight lintel.
    local radius, spring = 4.85, 7.85
    for i = 0, 12 do
        local angle = i * math.pi / 12
        local x, y = math.cos(angle) * radius, spring + math.sin(angle) * radius
        local rotation = CFrame.Angles(0, 0, angle - math.pi / 2)
        local keystone = i == 6
        gatePiece(if keystone then "Carved arch keystone" else "Ancient arch voussoir", Vector3.new(x, y, 0), Vector3.new(1.38, if keystone then 1.9 else 1.36, 2.7), if i % 3 == 0 then pale else stone, Enum.Material.Cobblestone, true, rotation)
        gatePiece("Arch relief border", Vector3.new(x, y, -1.43), Vector3.new(1.36, 0.48, 0.23), pale, Enum.Material.Slate, false, rotation)
    end
    local medallion = gatePiece("Ancestral carved seal", Vector3.new(0, 12.68, -1.58), Vector3.new(0.32, 1.8, 1.8), aged, Enum.Material.Slate, false, CFrame.Angles(0, math.pi / 2, 0))
    medallion.Shape = Enum.PartType.Cylinder
    gatePiece("Waygate rune", Vector3.new(0, 12.68, -1.78), Vector3.new(0.82, 0.82, 0.13), Color3.fromRGB(136, 210, 170), Enum.Material.Neon, false, CFrame.Angles(0, 0, math.pi / 4))
    -- Keep the same server interaction reference; approach center remains unobstructed.
    world.originGate = gatePiece("Ancestral Gate", Vector3.new(0, 2.8, -1.8), Vector3.new(1, 1, 1), pale, Enum.Material.Slate, false)
    world.originGate.Transparency = 1
    World.label(world.originGate, "ANCESTRAL GATE\nTravel to your homeland")
    local guide = box("Ancestral Gate trail sign", 10, 1.8, 116.5, 1.1, 3.6, 1.1, bronze, Enum.Material.Wood)
    guide.CanCollide, guide.CanQuery = false, false
    World.label(guide, "ANCESTRAL GATE\nFollow the east footpath")
''')

p = paths[1]
# Floor construction occurs at the actual church, AFTER meadow generation.
region(p, '\tblock(\n\t\tnave,\n\t\t"Nave floor",', '\tfor _, side in { -1, 1 } do\n\t\tblock(\n\t\t\tnave,\n\t\t\t"Church portal foundation",', r'''
    -- Excavate only the interior footprint. Terrain uses a 4-stud voxel grid.
    -- The castle court is already supported by its solid foundation beneath this floor.
    -- Leave the surrounding meadow, ditch and all other terrain unchanged.
    workspace.Terrain:FillBlock(CFrame.new(0, 2, -6), Vector3.new(32, 12, 44), Enum.Material.Air)
    block(
        nave,
        "Nave floor",
        Vector3.new(0, 0.17, -6.8),
        Vector3.new(29.5, 0.8, 45),
        stone,
        true,
        Enum.Material.Slate
    )
    -- All tiles lie on one solid floor, with narrow mortar joints and no collision seams.
    for row = 0, 14 do
        for col = -4, 4 do
            local isAisle = math.abs(col) <= 1
            local shade = if isAisle then worn:Lerp(stone, 0.14 + (row + col) % 3 * 0.06) else stone:Lerp(worn, 0.23 + (row + col) % 4 * 0.065)
            local tile = block(
                nave,
                if isAisle then "Processional marble flagstone" else "Nave slate flagstone",
                Vector3.new(col * 3.22, 0.61, -27.8 + row * 3),
                Vector3.new(3.16, 0.08, 2.94),
                shade,
                false,
                if isAisle then Enum.Material.Marble else Enum.Material.Slate
            )
            tile.CastShadow = false
        end
    end
    -- Short stone sill transitions from the lower courtyard to the new level floor.
    block(nave, "Church entrance sill", Vector3.new(0, 0.23, 16), Vector3.new(8.6, 0.46, 1.6), worn, true, Enum.Material.Slate)
''')

p = paths[2]
replace(p, '\tworld.altar = piece(root, "Altar of Origins", 0, 1.9, 0, 8.5, 2.6, 5, slate, Enum.Material.Marble, true)', '''\tpiece(church, "Altar stone pedestal", 0, 1.9, 0, 8.5, 2.6, 5, slate, Enum.Material.Marble, true)
\t-- Put the prompt and server raycast target in the aisle, not inside solid masonry.
\tworld.altar = piece(root, "Altar of Origins", 0, 2.8, 4.65, 1, 1, 1, slate, Enum.Material.Marble, false)
\tworld.altar.Transparency = 1''')

p = paths[3]
marker = '### Update 10 — Gate redesign and church floor fix'
if new[p].count(marker) != 1:
    sys.exit('Update 10 documentation anchor missing; no files changed.')
# Replace only the exact prior patch's paragraph, preserving any following notes.
replace(p, 'The Ancestral Gate now uses a broader stepped stone-portal design in the meadow rather than the temporary lintel-only version. The Church of Origins receives a cleared interior, a tiled nave floor, an altar dais and a larger awakening trigger to prevent the altar interaction from being buried by terrain changes. Re-test race selection, the prompt at the altar, the south-to-east footpath to the gate, and all homeland transfers in Studio before committing.', 'The Ancestral Gate is an outdoor stone arch with layered piers, a clear opening and shallow steps. The Church of Origins clears terrain from the nave during church construction and uses a single level collision floor with decorative marble and slate tiles. The visible altar remains solid; its separate invisible interaction anchor sits in the aisle, preserving server-side range and line-of-sight validation. Retest the awakening menu, appearance selection, gate travel and church floor in Studio before committing.')

if args.dry_run:
    for p in paths: print('Would update:', p)
    print('All anchors matched. No files changed.')
    sys.exit(0)
formatter = root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
if not formatter.is_file(): sys.exit(f'Formatter missing: {formatter}. No files changed.')
backup = root/'.git'/'riftharvest-patch-backups'/('gate-church-v2-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for p in paths:
    dest = backup/p
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(root/p,dest)
try:
    for p in paths:
        (root/p).write_text(new[p],encoding='utf-8',newline='\n')
        print('Updated:',p)
    subprocess.run([str(formatter),*[p for p in paths if p.endswith('.luau')]],cwd=root,check=True)
except BaseException:
    for p in paths: shutil.copy2(backup/p,root/p)
    print('Patch or formatter failed; files restored.',file=sys.stderr)
    raise
print('Backup:',backup)
print('Applied locally. Run Selene and the complete check suite before opening Roblox Studio.')
