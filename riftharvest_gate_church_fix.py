#!/usr/bin/env python3
"""RiftHarvest Update 10 — ancestral gate redesign and church floor/awakening fix.
Run from C:\\RiftHarvest. Safe local patcher with backups.
"""
from __future__ import annotations
from pathlib import Path
from datetime import datetime
import argparse
import shutil
import subprocess
import sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true', help='Validate anchors without changing files.')
args = parser.parse_args()
ROOT = Path.cwd()
if not (ROOT / 'src/server/ChapterEnvironment.luau').is_file():
    sys.exit('Run this script from the RiftHarvest repository root.')

paths = [
    'src/server/ChapterEnvironment.luau',
    'docs/WILDLANDS.md',
]
old = {p: (ROOT / p).read_text(encoding='utf-8') for p in paths if (ROOT / p).exists()}
new = dict(old)


def segment(path: str, start: str, end: str, after: str) -> None:
    source = new[path]
    if source.count(start) != 1 or source.count(end) != 1:
        raise RuntimeError(f'{path}: missing or ambiguous segment anchors. No files written.')
    a = source.index(start)
    b = source.index(end, a + len(start))
    new[path] = source[:a] + after.rstrip() + '\n' + source[b:]


def append_once(path: str, marker: str, block: str) -> None:
    if block.strip() in new[path]:
        return
    if marker not in new[path]:
        raise RuntimeError(f'{path}: missing append marker. No files written.')
    new[path] += block


chapter = 'src/server/ChapterEnvironment.luau'
start_anchor = '\t-- Southern meadow, east of the imperial road. The opening faces the main road.'
if start_anchor not in new[chapter]:
    start_anchor = '    -- Southern meadow, east of the imperial road. The opening faces the main road.'

segment(
    chapter,
    start_anchor,
    '\tworld.villageForge = marker(',
    r'''
    -- Reworked Ancestral Gate: broader stone portal in the meadow, plus a church floor pass.
    local terrain = workspace.Terrain
    if world.altar and world.altar:IsA("BasePart") then
        local altarPos = world.altar.Position
        -- Remove terrain that bled through the nave and reveal a clean walkable interior.
        terrain:FillBlock(CFrame.new(altarPos.X, 6, altarPos.Z + 4), Vector3.new(44, 18, 48), Enum.Material.Air)
        local floorCenter = Vector3.new(altarPos.X, 0.12, altarPos.Z + 4)
        local naveFloor = World.part(
            root,
            "Origins nave floor",
            Vector3.new(24, 0.24, 30),
            floorCenter,
            Color3.fromRGB(183, 176, 160),
            Enum.Material.Slate
        )
        naveFloor.CanCollide, naveFloor.CanQuery = true, true
        local chancel = World.part(
            root,
            "Origins chancel floor",
            Vector3.new(10, 0.24, 10),
            floorCenter + Vector3.new(0, 0, -12),
            Color3.fromRGB(176, 170, 154),
            Enum.Material.Slate
        )
        chancel.CanCollide, chancel.CanQuery = true, true
        for ix = -3, 3 do
            for iz = -5, 5 do
                local accent = if (ix + iz) % 2 == 0 then Color3.fromRGB(205, 198, 182) else Color3.fromRGB(164, 157, 142)
                local tile = World.part(
                    root,
                    "Origins church floor tile",
                    Vector3.new(3.15, 0.06, 2.42),
                    floorCenter + Vector3.new(ix * 3.18, 0.16, iz * 2.44),
                    accent,
                    Enum.Material.Slate
                )
                tile.CanCollide, tile.CanQuery = false, false
            end
        end
        local aisle = World.part(
            root,
            "Origins center aisle",
            Vector3.new(4.4, 0.08, 22),
            floorCenter + Vector3.new(0, 0.18, 0.8),
            Color3.fromRGB(132, 124, 111),
            Enum.Material.Cobblestone
        )
        aisle.CanCollide, aisle.CanQuery = false, false
        local altarDais = World.part(
            root,
            "Origins altar dais",
            Vector3.new(8.4, 0.62, 6.3),
            altarPos + Vector3.new(0, 0.31, 0),
            Color3.fromRGB(162, 156, 145),
            Enum.Material.Slate
        )
        altarDais.CanCollide, altarDais.CanQuery = true, true
        for step = 1, 3 do
            local stair = World.part(
                root,
                "Origins altar stair",
                Vector3.new(6.7 + step * 0.7, 0.18, 0.95),
                altarPos + Vector3.new(0, 0.08 + (3 - step) * 0.18, 3.05 + (step - 1) * 0.78),
                Color3.fromRGB(170, 163, 148),
                Enum.Material.Slate
            )
            stair.CanCollide, stair.CanQuery = true, true
        end
        -- Make the awakening interaction easier to trigger even after scenery changes.
        world.altar.CanCollide, world.altar.CanQuery = false, false
        world.altar.Transparency = 1
        world.altar.Size = Vector3.new(
            math.max(world.altar.Size.X, 6),
            math.max(world.altar.Size.Y, 4),
            math.max(world.altar.Size.Z, 6)
        )
        world.altar.Position = altarPos + Vector3.new(0, 0.9, 0)
    end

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

    local stone = Color3.fromRGB(170, 166, 156)
    local pale = Color3.fromRGB(206, 203, 196)
    local aged = Color3.fromRGB(133, 129, 120)
    Scenery.disk(gate, "Waygate meadow paving", gateCenter + Vector3.new(0, 0.14, 0), 14, 11, Color3.fromRGB(121, 112, 95), Enum.Material.Slate)
    local path = World.part(
        gate,
        "Meadow waygate path",
        Vector3.new(37, 0.12, 7.5),
        Vector3.new(20, 0.24, 120),
        Color3.fromRGB(117, 103, 82),
        Enum.Material.Ground
    )
    path.CanCollide, path.CanQuery = false, false

    for step = 0, 3 do
        local tread = gatePiece(
            "Waygate stair",
            Vector3.new(6.2 + step * 1.75, 0.18 + step * 0.22, 0),
            Vector3.new(6.2 - step * 0.6, 0.22, 8.4 - step * 0.55),
            stone,
            Enum.Material.Slate,
            true
        )
        tread.Material = Enum.Material.Slate
    end
    local apron = gatePiece("Waygate apron", Vector3.new(0, 0.56, 0), Vector3.new(10.8, 0.6, 8.8), stone, Enum.Material.Cobblestone, true)
    local approach = gatePiece("Waygate bridge", Vector3.new(3.2, 0.42, 0), Vector3.new(6.6, 0.26, 6.2), Color3.fromRGB(188, 183, 171), Enum.Material.Slate, true)
    approach.CanCollide, approach.CanQuery = true, true

    world.originGate = gatePiece("Ancestral Gate", Vector3.new(-0.2, 4.1, 0), Vector3.new(5.5, 8.1, 4.2), pale, Enum.Material.Slate, false)
    world.originGate.Transparency = 1

    for _, side in { -1, 1 } do
        gatePiece("Portal base", Vector3.new(-1.1, 1.2, side * 3.25), Vector3.new(2.1, 1.3, 2.1), stone, Enum.Material.Cobblestone, true)
        gatePiece("Outer pier", Vector3.new(-1.1, 5.3, side * 4.2), Vector3.new(2.1, 8.2, 2.1), stone, Enum.Material.Cobblestone, true)
        gatePiece("Inner pier", Vector3.new(-0.6, 4.9, side * 2.25), Vector3.new(1.45, 7.3, 1.55), pale, Enum.Material.Slate, true)
        gatePiece("Pier cap", Vector3.new(-0.5, 8.9, side * 4.2), Vector3.new(2.8, 0.7, 2.8), pale, Enum.Material.Slate, true)
        gatePiece("Pier cap inner", Vector3.new(-0.2, 8.2, side * 2.25), Vector3.new(1.9, 0.55, 1.9), pale, Enum.Material.Slate, true)
        local lanternBase = gatePiece("Waygate lantern base", Vector3.new(7.9, 0.82, side * 5.2), Vector3.new(1.5, 1.65, 1.5), aged, Enum.Material.Cobblestone, true)
        local flame = gatePiece("Waygate lantern", Vector3.new(7.9, 2.05, side * 5.2), Vector3.new(0.72, 0.92, 0.72), Color3.fromRGB(151, 227, 203), Enum.Material.Neon, false)
        lanternBase.CastShadow = true
        local light = Instance.new("PointLight")
        light.Color, light.Brightness, light.Range, light.Parent = flame.Color, 1.55, 18, flame
    end

    gatePiece("Ancestral Gate lintel", Vector3.new(-0.8, 9.55, 0), Vector3.new(2.2, 1.0, 11.2), stone, Enum.Material.Cobblestone, true)
    gatePiece("Ancestral Gate crown", Vector3.new(-0.3, 11.25, 0), Vector3.new(1.6, 0.82, 8.3), pale, Enum.Material.Slate, true)
    local ring = gatePiece("Ancestral Gate halo", Vector3.new(-1.25, 10.85, 0), Vector3.new(3.8, 0.58, 3.8), pale, Enum.Material.Slate, true)
    ring.Shape = Enum.PartType.Cylinder
    ring.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
    local glyph = gatePiece("Ancestral Gate sigil", Vector3.new(-1.7, 10.85, 0), Vector3.new(2.2, 0.18, 2.2), Color3.fromRGB(151, 225, 198), Enum.Material.Neon, false)
    glyph.Shape = Enum.PartType.Cylinder
    glyph.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
    for _, side in { -1, 1 } do
        gatePiece("Waygate shoulder", Vector3.new(-0.7, 8.2, side * 1.15), Vector3.new(1.2, 1.9, 1.2), pale, Enum.Material.Slate, true)
        gatePiece("Waygate arch brace", Vector3.new(-0.65, 7.45, side * 1.82), Vector3.new(1.0, 1.0, 1.0), stone, Enum.Material.Cobblestone, true)
    end
    local pad = gatePiece("Ancestral threshold", Vector3.new(-0.3, 1.14, 0), Vector3.new(3.9, 0.16, 4.7), Color3.fromRGB(195, 190, 182), Enum.Material.Slate, true)
    pad.CanCollide, pad.CanQuery = true, true
    World.label(world.originGate, "ANCESTRAL GATE\nTravel to your homeland")
    local guide = box("Ancestral Gate trail sign", 10, 1.8, 116.5, 1.1, 3.6, 1.1, bronze, Enum.Material.Wood)
    guide.CanCollide, guide.CanQuery = false, false
    World.label(guide, "ANCESTRAL GATE\nFollow the east footpath")
'''
)

notes = 'docs/WILDLANDS.md'
if notes in new:
    append_once(
        notes,
        'Update 9 — Gate clearing and continuous landscape',
        '\n\n### Update 10 — Gate redesign and church floor fix\n\nThe Ancestral Gate now uses a broader stepped stone-portal design in the meadow rather than the temporary lintel-only version. The Church of Origins receives a cleared interior, a tiled nave floor, an altar dais and a larger awakening trigger to prevent the altar interaction from being buried by terrain changes. Re-test race selection, the prompt at the altar, the south-to-east footpath to the gate, and all homeland transfers in Studio before committing.\n',
    )

if args.dry_run:
    for p in paths:
        if p in new:
            print('Would update:', p)
    print('All patch anchors matched. No files changed.')
    sys.exit(0)

backup_root = ROOT / '.git' / 'riftharvest-patch-backups' if (ROOT / '.git').exists() else ROOT / '.riftharvest-patch-backups'
backup = backup_root / ('gate-churchfix-' + datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
backup.mkdir(parents=True, exist_ok=True)
for p in new:
    dest = backup / p
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(ROOT / p, dest)

formatter = ROOT / '.tools' / ('stylua.exe' if sys.platform == 'win32' else 'stylua')
try:
    for p, content in new.items():
        (ROOT / p).write_text(content, encoding='utf-8', newline='\n')
        print('Updated:', p)
    if formatter.is_file():
        luau_paths = [str(ROOT / 'src/server/ChapterEnvironment.luau')]
        subprocess.run([str(formatter), *luau_paths], cwd=ROOT, check=True)
    else:
        print(f'Formatter not found: {formatter}. Skipping format.')
except BaseException:
    for p in new:
        shutil.copy2(backup / p, ROOT / p)
    print('Patch failed: originals restored.', file=sys.stderr)
    raise

print('Backup:', backup)
print('Applied locally. Run python scripts/rtk.py test python scripts/check.py, then test the altar and gate in Studio. No commit or push performed.')
