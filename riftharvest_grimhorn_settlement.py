#!/usr/bin/env python3
"""RiftHarvest Update 12: Grimhorn Nordic settlement and elevated return plaza.
Run from C:\\RiftHarvest after the Grimhorn Woodland Landscape Update.
Uses the local source as baseline; no network, Git writes, publishing or save migration.
"""
from pathlib import Path
from datetime import datetime
import argparse
import re
import shutil
import subprocess
import sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true')
args = parser.parse_args()
root = Path.cwd()
paths = ['src/server/Highlands.luau', 'src/server/SiteGround.luau', 'docs/WILDLANDS.md']
module = 'src/server/GrimhornSettlement.luau'
if not (root / '.git').exists() or not all((root / p).is_file() for p in paths + ['src/server/GrimhornTerrain.luau']):
    sys.exit('Run from the RiftHarvest root with Update 11 installed.')
if (root / module).exists():
    sys.exit('GrimhornSettlement already exists. Nothing changed.')
old = {p: (root / p).read_text(encoding='utf-8') for p in paths}
new = dict(old)

def once(p, a, b):
    if new[p].count(a) != 1:
        sys.exit(f'{p}: expected 1 anchor, found {new[p].count(a)}: {a[:100]!r}. No files changed.')
    new[p] = new[p].replace(a, b, 1)

def pattern(p, a, b):
    result, n = re.subn(a, lambda _: b, new[p], flags=re.M)
    if n != 1:
        sys.exit(f'{p}: expected 1 matching anchor, found {n}: {a[:120]}. No files changed.')
    new[p] = result

p = paths[0]
if 'The alpine ridges and river are constructed by GrimhornTerrain' not in new[p]:
    sys.exit('Update 11 Highlands marker missing. No files changed.')
once(p, 'local Highlands = {}', 'local Settlement = require(script.Parent.GrimhornSettlement)\nlocal Highlands = {}')
# Only replace the old hall and oat terraces. Leave the new river, pier, animals, quests and caves intact.
pattern(p, r'^\s*-- Open-sided clan longhouse\.[\s\S]*?(?=^\s*local watch = marker\("Weathered watch cairn")', '''
    -- Nordic settlement: shared interactive stations, separate visual furniture.
    local settlement = Settlement.build(region, World)
    local hearth, refinery = settlement.hearth, settlement.refinery
    local field, seed = settlement.field, settlement.seed
''')
pattern(p, r'^\s*world\.forges\.Barbarian\s*=\s*marker\(\s*"Clan forge"[^\n]*\)\s*\n\s*table\.insert\(world\.rests,\s*marker\(\s*"Clansworn rest bench"[^\n]*\)\)', '''
    world.forges.Barbarian = settlement.forge
    table.insert(world.rests, settlement.rest)''')
# Relocate the arrival slightly south of the wider stair; still face the mentor and settlement.
pattern(p, r'world\.homes\.Barbarian\s*=\s*Vector3\.new\(0,\s*5,\s*534\)', 'world.homes.Barbarian = Vector3.new(0, 5, 536)')
# Make the stable shelter itself more convincing without moving its prompt or animal.
pattern(p, r'^\s*block\("Stable canopy",[\s\S]*?(?=^\s*block\("Feed manger",)', '''
    Settlement.stable(region)
''')

p = paths[1]
once(p, 'local SiteGround = {}', 'local Settlement = require(script.Parent.GrimhornSettlement)\nlocal SiteGround = {}')
pattern(p, r'local pos = Vector3\.new\(former\.Position\.X,\s*0,\s*former\.Position\.Z\)', 'local pos = if race == "Barbarian" then Settlement.GateCenter else Vector3.new(former.Position.X, 0, former.Position.Z)')
once(p, 'former:Destroy()', 'former:Destroy()\n    if race == "Barbarian" then\n        Settlement.gatePlaza(group, pos)\n    end')
# Remove the old field/landing pads and replace them with the actual new building/field footprints.
for name in ['Grimhorn seed and terrace support', 'Grimhorn outdoor return landing']:
    pattern(p, r'^\s*\{\s*"'+name+r'"[^}]+\},\s*\n', '\n')
pattern(p, r'\{\s*"Grimhorn longhouse support"[^}]+\},', '''{ "Grimhorn longhouse support", 4, 44, 540, 572 },
        { "Grimhorn oat barn", -40, -16, 520, 544 },
        { "Grimhorn upper oat fields", -40, -8, 544, 572 },
        { "Grimhorn lower oat field", -24, -8, 576, 604 },
        { "Grimhorn gate stair landing", -8, 8, 524, 536 },''')

new[module] = r'''-- Original Nordic-inspired modular geometry; constructed once before prompt binding.
-- The station references returned here are the original gameplay entry points.
local Scenery = require(script.Parent.Scenery)
local Settlement = {}
Settlement.GateCenter = Vector3.new(0, 3.2, 508)
local wood = Color3.fromRGB(101, 71, 48)
local darkWood = Color3.fromRGB(64, 46, 33)
local plank = Color3.fromRGB(143, 108, 73)
local stone = Color3.fromRGB(99, 104, 105)
local trim = Color3.fromRGB(151, 150, 140)
local slate = Color3.fromRGB(62, 75, 85)
local iron = Color3.fromRGB(73, 80, 83)
local gold = Color3.fromRGB(201, 159, 84)
local teal = Color3.fromRGB(105, 220, 198)
local red = Color3.fromRGB(111, 46, 40)
local soil = Color3.fromRGB(85, 63, 45)

local function model(parent, name)
    local group = Instance.new("Model")
    group.Name, group.Parent = name, parent
    return group
end
local function piece(parent, name, at, size, color, material, solid, rotation, shape)
    return Scenery.part(parent, name, size, CFrame.new(at) * (rotation or CFrame.identity), color, material, solid, shape)
end
local function beam(parent, name, a, b, width, shade, solid)
    return Scenery.beam(parent, name, a, b, width, shade, solid)
end
local function light(parent, name, at, color, range, brightness)
    local lamp = piece(parent, name, at, Vector3.new(0.46, 0.65, 0.46), color, Enum.Material.Neon, false)
    lamp.CastShadow = false
    local glow = Instance.new("PointLight")
    glow.Color, glow.Range, glow.Brightness, glow.Parent = color, range, brightness, lamp
    return lamp
end
local function lantern(parent, at)
    local flame = light(parent, "Lantern glass", at, Color3.fromRGB(255, 187, 106), 23, 2.1)
    for _, y in { -0.38, 0.38 } do
        piece(parent, "Lantern iron cap", at + Vector3.new(0, y, 0), Vector3.new(0.74, 0.14, 0.74), iron, Enum.Material.Metal, false)
    end
    for _, x in { -0.3, 0.3 } do
        for _, z in { -0.3, 0.3 } do
            piece(parent, "Lantern frame", at + Vector3.new(x, 0, z), Vector3.new(0.08, 0.8, 0.08), iron, Enum.Material.Metal, false)
        end
    end
    return flame
end
local function lanternPost(parent, at)
    piece(parent, "Timber lantern post", at + Vector3.new(0, 2.5, 0), Vector3.new(0.5, 5, 0.5), darkWood, Enum.Material.Wood, true)
    beam(parent, "Lantern arm", at + Vector3.new(0, 4.65, 0), at + Vector3.new(0, 4.65, 1.25), 0.28, wood, false)
    lantern(parent, at + Vector3.new(0, 4.05, 1.15))
end
local function target(parent, World, name, at, caption)
    local p = piece(parent, name, at, Vector3.new(0.8, 0.8, 0.8), wood, Enum.Material.SmoothPlastic, false)
    p.Transparency = 1
    World.label(p, caption)
    local gui = p:FindFirstChildOfClass("BillboardGui")
    if gui then
        gui.MaxDistance = 45
        gui.StudsOffset = Vector3.new(0, 2.3, 0)
    end
    return p
end
local function bench(parent, at, length)
    local group = model(parent, "Split-plank timber bench")
    for _, z in { -0.4, 0.4 } do
        piece(group, "Bench seat plank", at + Vector3.new(0, 1.35, z), Vector3.new(length, 0.24, 0.74), plank, Enum.Material.WoodPlanks, true)
    end
    for _, x in { -length * 0.34, length * 0.34 } do
        for _, z in { -0.48, 0.48 } do
            beam(group, "Splayed bench leg", at + Vector3.new(x, 0.12, z * 1.4), at + Vector3.new(x, 1.26, z), 0.32, darkWood, true)
        end
        piece(group, "Bench trestle", at + Vector3.new(x, 0.64, 0), Vector3.new(0.3, 0.26, 1.35), wood, Enum.Material.Wood, false)
    end
    piece(group, "Bench stretcher", at + Vector3.new(0, 0.6, 0), Vector3.new(length * 0.75, 0.25, 0.3), darkWood, Enum.Material.Wood, false)
end
local function tableTop(parent, at, width, depth)
    for i = 1, 4 do
        local z = -depth / 2 + (i - 0.5) * depth / 4
        piece(parent, "Workbench plank", at + Vector3.new(0, 2.65, z), Vector3.new(width, 0.3, depth / 4 - 0.045), plank, Enum.Material.WoodPlanks, true)
    end
    for _, x in { -width * 0.4, width * 0.4 } do
        for _, z in { -depth * 0.35, depth * 0.35 } do
            piece(parent, "Workbench leg", at + Vector3.new(x, 1.28, z), Vector3.new(0.43, 2.56, 0.43), darkWood, Enum.Material.Wood, true)
        end
    end
end
local function barrel(parent, at)
    piece(parent, "Coopered barrel", at + Vector3.new(0, 0.88, 0), Vector3.new(1.76, 1.42, 1.42), wood, Enum.Material.WoodPlanks, true, CFrame.Angles(0, 0, math.pi / 2), Enum.PartType.Cylinder)
    for _, y in { 0.35, 1.4 } do
        piece(parent, "Barrel iron hoop", at + Vector3.new(0, y, 0), Vector3.new(0.16, 1.52, 1.52), iron, Enum.Material.Metal, false, CFrame.Angles(0, 0, math.pi / 2), Enum.PartType.Cylinder)
    end
end
local function shield(parent, at)
    -- Cylinder axis along the wall normal; ornamental, never a pickup.
    local rot = CFrame.Angles(0, math.pi / 2, 0)
    piece(parent, "Round wall shield", at, Vector3.new(0.24, 2.45, 2.45), wood, Enum.Material.WoodPlanks, false, rot, Enum.PartType.Cylinder)
    piece(parent, "Shield iron boss", at + Vector3.new(0, 0, 0.18), Vector3.new(0.28, 0.78, 0.78), iron, Enum.Material.Metal, false, rot, Enum.PartType.Cylinder)
end

-- The roof spans the entire room; its geometry and ridge decorations follow the references.
local function roof(parent, x, z, halfWidth, halfDepth, eave, rise)
    local length = math.sqrt(halfWidth ^ 2 + rise ^ 2)
    local angle = math.atan2(rise, halfWidth)
    for _, side in { -1, 1 } do
        local rotation = CFrame.Angles(0, 0, -side * angle)
        local center = Vector3.new(x + side * halfWidth / 2, eave + rise / 2, z)
        piece(parent, "Steep slate roof", center, Vector3.new(length + 0.4, 0.75, halfDepth * 2), slate, Enum.Material.Slate, true, rotation)
        -- Raised overlapping courses break up the original large plain roof plane.
        for i = 1, 9 do
            local t = (i - 0.5) / 9
            local at = Vector3.new(x + side * halfWidth * t, eave + rise * (1 - t) + 0.42, z)
            piece(parent, "Slate roof course", at, Vector3.new(length / 9 + 0.09, 0.2, halfDepth * 2 + 0.06), slate:Lerp(stone, 0.08 + i % 3 * 0.05), Enum.Material.Slate, false, rotation)
        end
        for _, dz in { -halfDepth + 0.1, halfDepth - 0.1 } do
            beam(parent, "Carved gable rake", Vector3.new(x + side * (halfWidth + 0.3), eave - 0.15, z + dz), Vector3.new(x - side * 1.15, eave + rise + 1.1, z + dz), 0.73, darkWood, false)
        end
    end
    piece(parent, "Longhouse ridge timber", Vector3.new(x, eave + rise + 0.2, z), Vector3.new(0.95, 0.9, halfDepth * 2 + 0.7), darkWood, Enum.Material.Wood, true)
end
local function gable(parent, x, z, halfWidth, eave, rise)
    for i = 1, 12 do
        local t = (i - 0.5) / 12
        piece(parent, "Gable weatherboard", Vector3.new(x, eave + t * rise, z), Vector3.new(halfWidth * 2 * (1 - (i - 1) / 12), rise / 12 + 0.05, 0.55), wood:Lerp(darkWood, (i % 3) * 0.1), Enum.Material.WoodPlanks, true)
    end
    beam(parent, "Gable center post", Vector3.new(x, eave, z - 0.32), Vector3.new(x, eave + rise - 0.6, z - 0.32), 0.65, darkWood, false)
end
local function foundation(parent, at, width, depth)
    piece(parent, "Raised masonry footing", at + Vector3.new(0, 0.36, 0), Vector3.new(width, 0.72, depth), stone, Enum.Material.Cobblestone, true)
    piece(parent, "Timber floor", at + Vector3.new(0, 0.77, 0), Vector3.new(width - 0.3, 0.14, depth - 0.3), plank, Enum.Material.WoodPlanks, true)
    for i = 1, math.floor(depth / 2.4) do
        piece(parent, "Floor plank joint", at + Vector3.new(0, 0.85, -depth / 2 + i * 2.4), Vector3.new(width - 0.4, 0.02, 0.055), darkWood, Enum.Material.Wood, false)
    end
    for _, side in { -1, 1 } do
        for i = 1, 2 do
            local h = i * 0.42
            piece(parent, "Entrance stair", at + Vector3.new(0, h / 2, side * (depth / 2 + (2 - i + 0.5) * 1.05)), Vector3.new(8, h, 1.09), trim, Enum.Material.Slate, true)
        end
    end
end
local function hall(parent, World)
    local h = model(parent, "Grimhorn Clansworn Longhouse")
    local x, z = 24, 555
    foundation(h, Vector3.new(x, 0, z), 33, 28)
    -- Side masonry, timber framing and open windows. Both gable doors remain open.
    for _, side in { -1, 1 } do
        local sx = x + side * 16
        for _, pz in { z - 13, z - 4.5, z + 4.5, z + 13 } do
            piece(h, "Heavy oak frame", Vector3.new(sx, 4.9, pz), Vector3.new(1, 8.2, 1), darkWood, Enum.Material.Wood, true)
        end
        piece(h, "Longhouse stone lower wall", Vector3.new(sx, 2.25, z), Vector3.new(0.8, 2.82, 26), stone, Enum.Material.Cobblestone, true)
        piece(h, "Longhouse upper wall", Vector3.new(sx, 7.5, z), Vector3.new(0.8, 2.65, 26), wood, Enum.Material.WoodPlanks, true)
        for _, pz in { z - 8.7, z, z + 8.7 } do
            piece(h, "Window sill", Vector3.new(sx, 3.85, pz), Vector3.new(1.25, 0.28, 6.9), trim, Enum.Material.Slate, true)
            for _, offset in { -2.2, 0, 2.2 } do
                piece(h, "Window mullion", Vector3.new(sx, 5.1, pz + offset), Vector3.new(0.28, 2.3, 0.26), darkWood, Enum.Material.Wood, false)
            end
        end
    end
    for _, side in { -1, 1 } do
        local pz = z + side * 13.5
        for _, wing in { -1, 1 } do
            local px = x + wing * 10
            piece(h, "Gable stone wall", Vector3.new(px, 2.2, pz), Vector3.new(11.5, 2.75, 0.9), stone, Enum.Material.Cobblestone, true)
            piece(h, "Gable timber infill", Vector3.new(px, 5.85, pz), Vector3.new(11.5, 4.55, 0.85), wood, Enum.Material.WoodPlanks, true)
            beam(h, "Door jamb", Vector3.new(x + wing * 4.25, 0.85, pz), Vector3.new(x + wing * 4.25, 8.8, pz), 0.76, darkWood, true)
            piece(h, "Clan banner", Vector3.new(px, 6.1, pz + side * 0.55), Vector3.new(2.1, 3.6, 0.12), red, Enum.Material.Fabric, false)
            piece(h, "Banner bronze emblem", Vector3.new(px, 6.35, pz + side * 0.63), Vector3.new(0.85, 0.85, 0.04), gold, Enum.Material.Metal, false, CFrame.Angles(0, 0, math.pi / 4))
        end
        piece(h, "Open doorway header", Vector3.new(x, 8.3, pz), Vector3.new(9.4, 1.1, 1), darkWood, Enum.Material.Wood, true)
        gable(h, x, pz, 16, 9, 11.7)
        lantern(h, Vector3.new(x - 5.3, 5, pz + side * 0.9))
        lantern(h, Vector3.new(x + 5.3, 5, pz + side * 0.9))
    end
    roof(h, x, z, 18, 15.3, 9, 12.7)
    for _, pz in { z - 7, z + 7 } do
        beam(h, "Tie beam", Vector3.new(8.2, 8.5, pz), Vector3.new(39.8, 8.5, pz), 0.72, darkWood, true)
        for _, side in { -1, 1 } do
            beam(h, "Rafter", Vector3.new(x + side * 15.8, 8.6, pz), Vector3.new(x, 20.6, pz), 0.64, wood, true)
        end
        lantern(h, Vector3.new(x, 7.65, pz))
    end
    -- Central stone aisle and planked working bays; entrances stay completely clear.
    for i = 1, 9 do
        piece(h, "Central aisle flagstone", Vector3.new(x, 0.9, z - 13.5 + i * 2.7), Vector3.new(6.2, 0.08, 2.62), stone:Lerp(trim, i % 3 * 0.13), Enum.Material.Slate, false)
    end
    -- Cooking hearth: the target is in front of the masonry, not inside it.
    piece(h, "Hearth stone back", Vector3.new(11, 3.8, 549), Vector3.new(1.4, 6, 5.8), stone, Enum.Material.Cobblestone, true)
    for _, zz in { 546.5, 551.5 } do
        piece(h, "Hearth jamb", Vector3.new(12.8, 2.45, zz), Vector3.new(3, 3.2, 1.1), stone, Enum.Material.Cobblestone, true)
    end
    piece(h, "Hearth mantle", Vector3.new(12.8, 4.2, 549), Vector3.new(4, 0.55, 6), trim, Enum.Material.Slate, true)
    piece(h, "Stone chimney", Vector3.new(11.1, 14.7, 549), Vector3.new(2.8, 21.2, 3.25), stone, Enum.Material.Cobblestone, true)
    for i = 1, 3 do
        beam(h, "Hearth firewood", Vector3.new(12.0, 1.2, 548 + i * 0.46), Vector3.new(13.65, 1.48, 549.9 - i * 0.4), 0.33, darkWood, false)
    end
    local coals = light(h, "Hearth embers", Vector3.new(12.9, 1.55, 549), Color3.fromRGB(255, 134, 55), 19, 3)
    local flame = Instance.new("Fire")
    flame.Size, flame.Heat, flame.Parent = 3, 4, coals
    local hearth = target(h, World, "Clan hearth", Vector3.new(16.2, 3, 549), "CLAN HEARTH\nCook a meal")
    -- Workbench / copper refinery, glowing vessel and supporting tools.
    tableTop(h, Vector3.new(35.5, 0.85, 552), 5.8, 3.3)
    piece(h, "Refinery iron cradle", Vector3.new(35.5, 3.82, 552), Vector3.new(1.9, 0.35, 1.9), iron, Enum.Material.Metal, false)
    local orb = piece(h, "Refinement vessel", Vector3.new(35.5, 4.7, 552), Vector3.new(1.7, 1.7, 1.7), teal, Enum.Material.Neon, false, nil, Enum.PartType.Ball)
    local glow = Instance.new("PointLight")
    glow.Color, glow.Brightness, glow.Range, glow.Parent = teal, 1.4, 12, orb
    for _, side in { -1, 1 } do
        piece(h, "Copper retort pipe", Vector3.new(35.5 + side * 1.15, 4.45, 552), Vector3.new(0.26, 1.3, 0.26), gold, Enum.Material.Metal, false)
    end
    local refinery = target(h, World, "Copper refinery", Vector3.new(32, 3.2, 552), "MANA REFINERY")
    -- The forge's prompt remains the public forge used by existing crafting recipes.
    piece(h, "Forge anvil stump", Vector3.new(35.4, 1.86, 565), Vector3.new(2.0, 2.1, 2.1), wood, Enum.Material.Wood, true, CFrame.Angles(0, 0, math.pi / 2), Enum.PartType.Cylinder)
    piece(h, "Anvil foot", Vector3.new(35.4, 2.95, 565), Vector3.new(1.7, 0.3, 1.1), iron, Enum.Material.Metal, true)
    piece(h, "Anvil waist", Vector3.new(35.4, 3.26, 565), Vector3.new(1.08, 0.45, 0.8), iron, Enum.Material.Metal, true)
    piece(h, "Anvil face", Vector3.new(35.4, 3.6, 565), Vector3.new(2.6, 0.36, 1.12), iron, Enum.Material.Metal, true)
    piece(h, "Anvil horn", Vector3.new(37.05, 3.6, 565), Vector3.new(1.03, 0.54, 0.82), iron, Enum.Material.Metal, false, CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Wedge)
    local forge = target(h, World, "Clan forge", Vector3.new(32.5, 3.1, 565), "CLAN FORGE")
    -- Work tables, real plank benches and barrels occupy side bays, not the central aisle.
    tableTop(h, Vector3.new(14, 0.85, 562.5), 6.2, 3.2)
    bench(h, Vector3.new(14, 0.85, 565.1), 5.8)
    bench(h, Vector3.new(14, 0.85, 559.9), 5.8)
    barrel(h, Vector3.new(10, 0.85, 567))
    barrel(h, Vector3.new(38, 0.85, 558))
    shield(h, Vector3.new(13.5, 5.1, 540.95))
    shield(h, Vector3.new(34.5, 5.1, 540.95))
    return hearth, refinery, forge
end

local function oatBarn(parent, World)
    local b = model(parent, "Grimhorn Oat Barn")
    local x, z = -28, 530
    foundation(b, Vector3.new(x, 0, z), 20, 16)
    for _, side in { -1, 1 } do
        local sx = x + side * 9.6
        piece(b, "Barn stone sill", Vector3.new(sx, 1.45, z), Vector3.new(0.8, 1.25, 15.3), stone, Enum.Material.Cobblestone, true)
        piece(b, "Barn timber wall", Vector3.new(sx, 4.4, z), Vector3.new(0.65, 5, 15.3), wood, Enum.Material.WoodPlanks, true)
        for _, zz in { z - 7.5, z, z + 7.5 } do
            piece(b, "Barn structural post", Vector3.new(sx, 4, zz), Vector3.new(0.74, 6.4, 0.74), darkWood, Enum.Material.Wood, true)
        end
        local pz = z + side * 7.65
        for _, wing in { -1, 1 } do
            piece(b, "Barn door wing", Vector3.new(x + wing * 6.75, 3.95, pz), Vector3.new(5.6, 6.15, 0.7), wood, Enum.Material.WoodPlanks, true)
            beam(b, "Barn X brace", Vector3.new(x + wing * 4.3, 1.2, pz + side * 0.4), Vector3.new(x + wing * 9.2, 6.8, pz + side * 0.4), 0.31, darkWood, false)
        end
        piece(b, "Barn door header", Vector3.new(x, 7.05, pz), Vector3.new(8.1, 0.65, 0.82), darkWood, Enum.Material.Wood, true)
        gable(b, x, pz, 9.7, 7.4, 7.1)
        lantern(b, Vector3.new(x + side * 5, 5.4, z + 8.35))
    end
    roof(b, x, z, 11, 9, 7.4, 7.7)
    -- Storage props live in side bays, leaving a clear central route through both doors.
    for _, side in { -1, 1 } do
        for i = 1, (if side == 1 then 2 else 3) do
            local at = Vector3.new(x + side * 7, 1.4, z - 5 + i * 3)
            piece(b, "Bound oat bale", at, Vector3.new(3.0, 1.08, 2.2), gold:Lerp(wood, i * 0.06), Enum.Material.Grass, true)
            for _, band in { -0.65, 0.65 } do
                piece(b, "Oat bale binding", at + Vector3.new(band, 0.56, 0), Vector3.new(0.12, 0.055, 2.2), darkWood, Enum.Material.Fabric, false)
            end
        end
        barrel(b, Vector3.new(x + side * 6.2, 0.85, z - 5.8))
    end
    tableTop(b, Vector3.new(x + 5.9, 0.85, z + 3.8), 4.2, 2.5)
    piece(b, "Seed sack", Vector3.new(x + 5.9, 3.8, z + 3.8), Vector3.new(1.25, 1.25, 1.1), Color3.fromRGB(176, 151, 111), Enum.Material.Fabric, false, nil, Enum.PartType.Ball)
    return target(b, World, "Clan seed rack", Vector3.new(x + 2.8, 3, z + 3.8), "OAT BARN\nCollect oat seed")
end
local function oatFields(parent, World)
    local f = model(parent, "Separated Grimhorn Oat Fields")
    -- Two upper plots and one lower plot: each 11 x 20, seven-stud aisle between upper beds.
    for _, at in { Vector3.new(-33, 0, 558), Vector3.new(-15, 0, 558), Vector3.new(-15, 0, 589) } do
        piece(f, "Cultivated oat bed", at + Vector3.new(0, 0.24, 0), Vector3.new(11, 0.46, 20), soil, Enum.Material.Ground, true)
        for _, side in { -1, 1 } do
            piece(f, "Field stone edging", at + Vector3.new(side * 5.7, 0.32, 0), Vector3.new(0.55, 0.64, 20.6), stone, Enum.Material.Cobblestone, true)
            piece(f, "Field stone edging", at + Vector3.new(0, 0.32, side * 10.15), Vector3.new(11, 0.64, 0.55), stone, Enum.Material.Cobblestone, true)
        end
        for row = -2, 2 do
            piece(f, "Raised oat furrow", at + Vector3.new(row * 1.9, 0.48, 0), Vector3.new(0.85, 0.2, 18.9), soil:Lerp(wood, 0.16), Enum.Material.Ground, false)
            for i = 1, 8 do
                local p = at + Vector3.new(row * 1.9, 1.0, -9.25 + i * 2.05)
                piece(f, "Oat stalk", p, Vector3.new(0.10, 1.12, 0.10), gold, Enum.Material.Grass, false, CFrame.Angles(0, 0, (i % 3 - 1) * 0.12))
                piece(f, "Oat seed head", p + Vector3.new(0, 0.51, 0), Vector3.new(0.22, 0.46, 0.22), gold:Lerp(plank, 0.18), Enum.Material.Grass, false, nil, Enum.PartType.Ball)
            end
        end
    end
    for _, at in { Vector3.new(-24, 0.2, 558), Vector3.new(-15, 0.2, 574.5), Vector3.new(-24, 0.2, 545) } do
        piece(f, "Field gravel access", at, Vector3.new(6.4, 0.12, if at.Z == 558 then 20 else 10), trim:Lerp(soil, 0.6), Enum.Material.Ground, false)
    end
    return target(f, World, "Personal terrace plots", Vector3.new(-24, 2.8, 558), "OAT FIELDS\nPlant, tend or harvest")
end
local function restArea(parent, World)
    local r = model(parent, "Clansworn fireside seating")
    local at = Vector3.new(-7, 0.15, 544)
    bench(r, at, 5.6)
    for i = 1, 9 do
        local a = i * math.pi * 2 / 9
        piece(r, "Fire ring stone", Vector3.new(-7 + math.cos(a) * 1.3, 0.45, 540 + math.sin(a) * 1.3), Vector3.new(0.85, 0.55, 0.8), stone, Enum.Material.Rock, true, nil, Enum.PartType.Ball)
    end
    local ember = light(r, "Rest fire", Vector3.new(-7, 0.75, 540), Color3.fromRGB(255, 158, 65), 15, 2)
    local fire = Instance.new("Fire")
    fire.Size, fire.Heat, fire.Parent = 2.5, 3, ember
    return target(r, World, "Clansworn rest bench", Vector3.new(-7, 2.7, 542), "REST BY THE FIRE")
end
function Settlement.build(parent, World)
    local hearth, refinery, forge = hall(parent, World)
    local seed = oatBarn(parent, World)
    local field = oatFields(parent, World)
    local rest = restArea(parent, World)
    return { hearth = hearth, refinery = refinery, forge = forge, seed = seed, field = field, rest = rest }
end
function Settlement.stable(parent)
    local s = model(parent, "Nordic trail stable shelter")
    local x, z = 58, 568
    piece(s, "Stable stone foundation", Vector3.new(x, 0.2, z), Vector3.new(20.5, 0.4, 11.8), stone, Enum.Material.Cobblestone, true)
    for _, xx in { 49, 58, 67 } do
        for _, zz in { 563, 573 } do
            piece(s, "Stable timber post", Vector3.new(xx, 3.1, zz), Vector3.new(0.85, 5.8, 0.85), darkWood, Enum.Material.Wood, true)
        end
    end
    -- Wide open shelter front. Do not enclose the stable menu anchor or the goat path.
    roof(s, x, z, 10.5, 6.5, 6.2, 5.6)
    for _, zz in { 563, 573 } do
        beam(s, "Stable cross beam", Vector3.new(49, 5.8, zz), Vector3.new(67, 5.8, zz), 0.52, wood, true)
    end
    lantern(s, Vector3.new(49, 4.65, 573.5))
    lantern(s, Vector3.new(67, 4.65, 573.5))
end
function Settlement.gatePlaza(parent, pos)
    -- The gate is already a separate model. Raise its base frame, prompt and approach together.
    -- Solid cylinder axis is X before rotation; the top is exactly GateCenter.Y.
    local cylinder = CFrame.Angles(0, 0, math.pi / 2)
    local radius = 16
    local rise = pos.Y
    piece(parent, "Circular raised gate masonry", Vector3.new(pos.X, (rise - 3) / 2, pos.Z), Vector3.new(rise + 3, radius * 2, radius * 2), stone, Enum.Material.Cobblestone, true, cylinder, Enum.PartType.Cylinder)
    piece(parent, "Circular slate plaza paving", pos + Vector3.new(0, -0.12, 0), Vector3.new(0.24, 31.4, 31.4), slate, Enum.Material.Slate, true, cylinder, Enum.PartType.Cylinder)
    for i = 1, 36 do
        local a = i * math.pi * 2 / 36
        local at = pos + Vector3.new(math.cos(a) * 14.25, 0.055, math.sin(a) * 14.25)
        piece(parent, "Plaza ring paving", at, Vector3.new(2.4, 0.10, 1.2), trim, Enum.Material.Slate, false, CFrame.Angles(0, -a + math.pi / 2, 0))
    end
    -- Broad south stair, bottom at grade and upper tread overlapping the circular disk.
    -- Keep the bottom step ahead of the homeland spawn at Z=536.
    for i = 1, 8 do
        local h = rise * i / 8
        local z = pos.Z + radius - 1.35 + (8 - i + 0.5) * 1.45
        piece(parent, "Waygate broad entrance stair", Vector3.new(pos.X, h / 2, z), Vector3.new(11.6, h, 1.52), stone, Enum.Material.Cobblestone, true)
        piece(parent, "Stair slate nosing", Vector3.new(pos.X, h + 0.025, z + 0.52), Vector3.new(11.6, 0.05, 0.26), trim, Enum.Material.Slate, false)
    end
    for _, side in { -1, 1 } do
        for _, z in { pos.Z - 6, pos.Z + 5 } do
            local at = Vector3.new(pos.X + side * 11.7, pos.Y, z)
            piece(parent, "Plaza rune plinth", at + Vector3.new(0, 0.8, 0), Vector3.new(1.5, 1.6, 1.5), trim, Enum.Material.Slate, true)
            local gem = piece(parent, "Plaza rune lamp", at + Vector3.new(0, 2.0, 0), Vector3.new(0.72, 0.85, 0.72), teal, Enum.Material.Neon, false, CFrame.Angles(0.15, 0.75, 0.15))
            local glow = Instance.new("PointLight")
            glow.Color, glow.Range, glow.Brightness, glow.Parent = teal, 16, 1.4, gem
        end
        lanternPost(parent, Vector3.new(pos.X + side * 7, 0.15, pos.Z + 27.5))
    end
end
return Settlement
'''

# Roblox PartType has no Wedge member on all supported engine definitions; use a normal
# shaped metal horn here rather than requiring a new mesh or imported asset.
new[module] = new[module].replace(', Enum.PartType.Wedge)', ')')
p = paths[2]
new[p] += '''\n\n### Update 12 — Grimhorn Nordic settlement\n\nGrimhorn now has a steep-roof timber longhouse with masonry footings, open doors, walkable interior, functional hearth/refinery/forge targets, handcrafted tables and split-plank benches. A separate oat barn houses the existing seed interaction and decorative storage. Three separated 11-by-20 oat beds have a seven-stud central aisle and a wider southern approach. The plots remain personal; no new shared storage, crop yields or save fields are introduced. The existing stable has a Nordic roof and shelter. The Barbarian return gate is moved to its own raised circular stone plaza centered at (0, 3.2, 508), with a broad south stair and a clear arrival at (0, 5, 536). The other four homeland gates, river, bridge, pier, cave, gathering IDs and combat are unchanged.\n\nStudio acceptance: walk into both ends of the hall; test cooking, refinery, forge, rest, collecting seed, planting/watering/harvesting, and stable; inspect doors, benches, stair clearance and terrain under the barn and fields; walk up the return plaza and return to Ashen Hollow; travel back to Grimhorn and check facing/landing. Check [WorldAudit] output and verify previous fishing/mining flows. The reference artwork is an art direction, not imported meshes.\n'''

if args.dry_run:
    for p in new: print('Would update:' if p in old else 'Would create:', p)
    print('All local anchors matched. No files changed.')
    sys.exit(0)
backup = root / '.git' / 'riftharvest-patch-backups' / ('settlement-' + datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
backup.mkdir(parents=True)
for p in old:
    (backup / p).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(root / p, backup / p)
formatter = root / '.tools' / ('stylua.exe' if sys.platform == 'win32' else 'stylua')
try:
    for p, source in new.items():
        (root / p).write_text(source, encoding='utf-8', newline='\n')
    if not formatter.is_file():
        raise RuntimeError(f'StyLua missing: {formatter}')
    subprocess.run([str(formatter), *[p for p in new if p.endswith('.luau')]], cwd=root, check=True)
except BaseException:
    for p in old: shutil.copy2(backup / p, root / p)
    (root / module).unlink(missing_ok=True)
    print('Patch failed; originals restored.', file=sys.stderr)
    raise
for p in new: print('Updated:' if p in old else 'Created:', p)
print('Backup:', backup)
print('Run python scripts/check.py, then test the new build in Studio. No commit or push performed.')
