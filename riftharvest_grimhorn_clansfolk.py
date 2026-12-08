#!/usr/bin/env python3
"""Update 13: Grimhorn clansfolk and diegetic interaction stations.
Run from C:\\RiftHarvest after Update 12. No Git writes, remote access, or save changes.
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
highlands = 'src/server/Highlands.luau'
settlement = 'src/server/GrimhornSettlement.luau'
module = 'src/server/GrimhornClansfolk.luau'
doc = 'docs/WILDLANDS.md'
if not (root / '.git').exists() or not all((root / p).is_file() for p in [highlands, settlement, doc]):
    sys.exit('Run from RiftHarvest after the settlement update. No files changed.')
if (root / module).exists():
    sys.exit('GrimhornClansfolk already exists. No files changed.')
old = {p: (root / p).read_text(encoding='utf-8') for p in [highlands, doc]}
new = dict(old)

def replace(a, b):
    if new[highlands].count(a) != 1:
        sys.exit(f'Highlands anchor missing or ambiguous: {a[:100]!r}. No files changed.')
    new[highlands] = new[highlands].replace(a, b, 1)

if 'local settlement = Settlement.build(region, World)' not in old[highlands]:
    sys.exit('Update 12 settlement integration not found. No files changed.')
replace('local Highlands = {}', 'local Clansfolk = require(script.Parent.GrimhornClansfolk)\nlocal Highlands = {}')
replace('\treturn {\n\t\tgate = gate,', '''\t-- Existing gameplay anchors stay registered; the clansfolk are presentation only.
\tClansfolk.build(region, {
\t\tmentor = world.mentors.Barbarian,
\t\tforge = world.forges.Barbarian,
\t\thearth = hearth,
\t\trefinery = refinery,
\t\tseed = seed,
\t\tstable = stable,
\t\ttrough = trough,
\t})
\treturn {
\t\tgate = gate,''')
new[module] = r'''-- Original low-poly Nordic clansfolk. No Humanoids, physics, AI or new remote actions.
-- Non-queryable, non-colliding figures cannot block an existing server proximity raycast.
local Scenery = require(script.Parent.Scenery)
local Clansfolk = {}
local leather = Color3.fromRGB(88, 61, 42)
local dark = Color3.fromRGB(48, 41, 35)
local fur = Color3.fromRGB(168, 152, 120)
local iron = Color3.fromRGB(96, 106, 110)
local bronze = Color3.fromRGB(172, 137, 74)
local bone = Color3.fromRGB(223, 211, 176)
local wood = Color3.fromRGB(110, 76, 49)
local cloth = Enum.Material.Fabric
local metal = Enum.Material.Metal
local smooth = Enum.Material.SmoothPlastic

local function figure(parent, name, at, yaw, style, tunic, skin, hair)
    local model = Instance.new("Model")
    model.Name, model.Parent = name, parent
    local origin = CFrame.new(at) * CFrame.Angles(0, math.rad(yaw), 0)
    local function p(label, x, y, z, sx, sy, sz, tint, material, angle, shape)
        local part = Scenery.part(model, label, Vector3.new(sx, sy, sz),
            origin * CFrame.new(x, y, z) * (angle or CFrame.identity), tint, material, false, shape)
        part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
        return part
    end
    local function rod(label, a, b, width, tint, material)
        local mid = (a + b) / 2
        local length = (b - a).Magnitude
        local part = Scenery.part(model, label, Vector3.new(width, width, length),
            origin * CFrame.lookAt(mid, b), tint, material, false)
        part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
        return part
    end
    local function badge(x, y, z)
        p("Bronze brooch", x, y, z, 0.31, 0.31, 0.1, bronze, metal, CFrame.Angles(0, math.pi / 2, 0))
    end
    -- Each figure stands on two booted legs, not a floating interaction cube.
    for _, side in { -1, 1 } do
        p("Leather boot", side * 0.49, 0.32, -0.11, 0.79, 0.64, 1.02, dark, cloth)
        p("Wool trousers", side * 0.49, 1.14, 0, 0.76, 1.24, 0.78, leather, cloth)
        p("Boot cuff", side * 0.49, 0.67, 0, 0.84, 0.24, 0.87, fur, cloth)
        p("Trouser binding", side * 0.49, 1.0, -0.4, 0.73, 0.13, 0.09, dark, cloth)
    end
    p("Heavy tunic", 0, 2.6, 0, 1.85, 1.83, 1.04, tunic, cloth)
    p("Tunic skirt", 0, 1.68, 0, 1.92, 0.55, 1.12, tunic:Lerp(dark, 0.15), cloth)
    p("Leather belt", 0, 2.08, 0, 1.94, 0.26, 1.1, dark, cloth)
    p("Belt buckle", 0, 2.08, -0.59, 0.4, 0.29, 0.12, bronze, metal)
    p("Belt pouch", 0.81, 1.82, -0.42, 0.48, 0.55, 0.39, leather, cloth)
    p("Neck", 0, 3.62, 0, 0.52, 0.45, 0.52, skin, smooth)
    p("Head", 0, 4.18, -0.01, 1.09, 1.1, 1.0, skin, smooth, nil, Enum.PartType.Ball)
    p("Hair cap", 0, 4.48, 0.12, 1.12, 0.69, 1.01, hair, cloth, nil, Enum.PartType.Ball)
    for _, side in { -1, 1 } do
        p("Ear", side * 0.52, 4.13, 0, 0.18, 0.27, 0.22, skin, smooth, nil, Enum.PartType.Ball)
        p("Eye", side * 0.2, 4.21, -0.465, 0.12, 0.10, 0.055, dark, smooth)
        p("Brow", side * 0.2, 4.35, -0.44, 0.23, 0.09, 0.09, hair, cloth)
        p("Hair lock", side * 0.47, 4.06, 0.18, 0.23, 0.88, 0.48, hair, cloth)
        local tilt = CFrame.Angles(0, 0, side * 0.14)
        p("Sleeve", side * 1.14, 2.88, 0, 0.65, 1.22, 0.74, tunic, cloth, tilt)
        p("Wrist bracer", side * 1.28, 2.17, -0.03, 0.54, 0.61, 0.59, leather, cloth)
        p("Bracer band", side * 1.28, 2.34, -0.34, 0.56, 0.12, 0.08, bronze, metal)
        p("Hand", side * 1.28, 1.78, -0.05, 0.45, 0.45, 0.46, skin, smooth, nil, Enum.PartType.Ball)
        p("Fur shoulder", side * 0.86, 3.39, 0, 0.86, 0.48, 1.16, fur, cloth, tilt, Enum.PartType.Ball)
    end
    p("Nose", 0, 4.07, -0.50, 0.17, 0.25, 0.22, skin, smooth)
    p("Crossed leather strap", 0, 2.85, -0.55, 0.19, 1.57, 0.1, leather, cloth, CFrame.Angles(0, 0, -0.61))
    badge(-0.63, 3.32, -0.54)
    if style == "Mentor" or style == "Smith" or style == "Keeper" then
        p("Beard", 0, 3.82, -0.36, 0.76, 0.62, 0.39, hair, cloth, nil, Enum.PartType.Ball)
        for _, side in { -1, 1 } do
            p("Braided beard", side * 0.22, 3.52, -0.42, 0.2, 0.56, 0.22, hair, cloth, CFrame.Angles(0, 0, side * 0.12))
            p("Beard tie", side * 0.22, 3.34, -0.43, 0.23, 0.13, 0.24, bronze, metal)
        end
    end
    if style == "Mentor" then
        p("Iron war helm", 0, 4.61, 0, 1.25, 0.57, 1.16, iron, metal, nil, Enum.PartType.Ball)
        p("Helmet brow band", 0, 4.45, -0.52, 1.08, 0.18, 0.15, bronze, metal)
        for _, side in { -1, 1 } do
            rod("Horn root", Vector3.new(side * 0.55, 4.65, 0), Vector3.new(side * 0.96, 4.78, 0), 0.31, bone, smooth)
            rod("Horn curve", Vector3.new(side * 0.96, 4.78, 0), Vector3.new(side * 1.16, 5.17, 0.04), 0.21, bone, smooth)
            rod("Horn tip", Vector3.new(side * 1.16, 5.17, 0.04), Vector3.new(side * 1.18, 5.38, 0.07), 0.11, bone, smooth)
        end
        p("Clan cloak", 0, 2.47, 0.64, 1.58, 2.35, 0.20, Color3.fromRGB(109, 44, 39), cloth, CFrame.Angles(-0.10, 0, 0))
        p("Ceremonial axe haft", 1.44, 1.85, -0.38, 0.18, 3.0, 0.18, wood, Enum.Material.Wood)
        p("Ceremonial axe head", 1.44, 3.16, -0.38, 0.83, 0.66, 0.2, iron, metal)
    elseif style == "Smith" then
        p("Forge apron", 0, 2.25, -0.59, 1.36, 2.1, 0.12, dark, cloth)
        p("Smith hammer handle", 1.28, 1.62, -0.30, 0.17, 0.91, 0.17, wood, Enum.Material.Wood)
        p("Smith hammer head", 1.28, 2.06, -0.30, 0.57, 0.28, 0.32, iron, metal)
    elseif style == "Refiner" then
        p("Refiner mantle", 0, 3.4, 0.54, 1.71, 0.65, 0.22, Color3.fromRGB(69, 115, 113), cloth)
        p("Copper focus", 0.0, 3.05, -0.7, 0.33, 0.33, 0.23, bronze, metal)
        p("Focus gem", 0, 3.05, -0.86, 0.18, 0.18, 0.18, Color3.fromRGB(110, 216, 200), Enum.Material.Neon, nil, Enum.PartType.Ball)
    elseif style == "Cook" then
        p("Linen cook apron", 0, 2.15, -0.58, 1.33, 1.94, 0.13, Color3.fromRGB(205, 185, 142), cloth)
        p("Wooden spoon", 1.28, 1.65, -0.38, 0.15, 1.12, 0.15, wood, Enum.Material.Wood)
        p("Spoon bowl", 1.28, 2.24, -0.38, 0.32, 0.37, 0.15, wood, Enum.Material.Wood, nil, Enum.PartType.Ball)
    elseif style == "Seed" then
        p("Linen seed bag", 1.25, 1.48, -0.29, 0.74, 0.86, 0.61, bone, cloth, nil, Enum.PartType.Ball)
        p("Seed bag tie", 1.25, 1.84, -0.29, 0.36, 0.13, 0.36, leather, cloth)
    else
        p("Trail staff", 1.42, 2.05, -0.38, 0.18, 4.0, 0.18, wood, Enum.Material.Wood)
    end
    return model
end

local function caption(anchor, name, role, oldBlock)
    -- Keep the exact anchor Instance and name: all existing prompt bindings and action checks use it.
    if oldBlock then
        anchor.Transparency = 1
        anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
        anchor.Size = Vector3.new(0.8, 0.8, 0.8)
        anchor.Position += Vector3.new(0, 1.15, 0)
    end
    local gui = anchor:FindFirstChildOfClass("BillboardGui")
    if gui then
        gui.MaxDistance = 34
        gui.StudsOffset = Vector3.new(0, 3.15, 0)
        local label = gui:FindFirstChildOfClass("TextLabel")
        if label then
            label.Text = name .. "\n" .. role
            label.TextSize = 18
        end
    end
end

function Clansfolk.build(parent, stations)
    local group = Instance.new("Folder")
    group.Name, group.Parent = "Grimhorn Clansfolk", parent
    -- Figure feet match the existing hall/barn floors (0.84) and the outside site pads (0.15).
    -- Use existing station positions, but place figures just beside them rather than on the ray target.
    local entries = {
        { anchor = stations.mentor, name = "Hrothgar", role = "Clansworn mentor", style = "Mentor", base = 0.15, dx = -1.8, dz = 0, yaw = 0, tunic = Color3.fromRGB(116, 53, 44), skin = Color3.fromRGB(188, 142, 111), hair = Color3.fromRGB(88, 61, 43), oldBlock = true },
        { anchor = stations.forge, name = "Brenna", role = "Clan blacksmith", style = "Smith", base = 0.84, dx = 0, dz = 2, yaw = 0, tunic = Color3.fromRGB(96, 80, 62), skin = Color3.fromRGB(171, 126, 97), hair = Color3.fromRGB(77, 52, 37), oldBlock = false },
        { anchor = stations.hearth, name = "Sigrid", role = "Hearth cook", style = "Cook", base = 0.84, dx = 1.5, dz = -2.4, yaw = 90, tunic = Color3.fromRGB(115, 108, 67), skin = Color3.fromRGB(205, 159, 123), hair = Color3.fromRGB(135, 91, 50), oldBlock = false },
        { anchor = stations.refinery, name = "Eirik", role = "Mana refiner", style = "Refiner", base = 0.84, dx = -1.3, dz = -2.1, yaw = -90, tunic = Color3.fromRGB(63, 100, 111), skin = Color3.fromRGB(179, 137, 110), hair = Color3.fromRGB(68, 54, 45), oldBlock = false },
        { anchor = stations.seed, name = "Astrid", role = "Oat seed keeper", style = "Seed", base = 0.84, dx = -2.1, dz = -1.7, yaw = 180, tunic = Color3.fromRGB(133, 108, 59), skin = Color3.fromRGB(211, 169, 139), hair = Color3.fromRGB(107, 66, 40), oldBlock = false },
        { anchor = stations.stable, name = "Torvald", role = "Trail stable keeper", style = "Keeper", base = 0.15, dx = 2.8, dz = 0.6, yaw = 180, tunic = Color3.fromRGB(85, 100, 77), skin = Color3.fromRGB(159, 116, 88), hair = Color3.fromRGB(80, 59, 41), oldBlock = true },
        { anchor = stations.trough, name = "Runa", role = "Crag goat keeper", style = "Herder", base = 0, dx = -2.2, dz = 0.4, yaw = 0, tunic = Color3.fromRGB(103, 79, 111), skin = Color3.fromRGB(195, 151, 119), hair = Color3.fromRGB(60, 47, 39), oldBlock = true },
    }
    for _, entry in entries do
        local anchor = entry.anchor
        local at = Vector3.new(anchor.Position.X + entry.dx, entry.base, anchor.Position.Z + entry.dz)
        figure(group, entry.name .. " | " .. entry.role, at, entry.yaw, entry.style, entry.tunic, entry.skin, entry.hair)
        caption(anchor, entry.name, entry.role, entry.oldBlock)
    end
end
return Clansfolk
'''
# Give the smith a clean-shaven look and keep the mentor/keeper beards.
new[module] = new[module].replace('style == "Mentor" or style == "Smith" or style == "Keeper"', 'style == "Mentor" or style == "Keeper"')
new[doc] += '''\n\n### Update 13 — Grimhorn clansfolk\n\nSeven named stationary, original Nordic-inspired low-poly figures identify the existing mentor, forge, hearth, refinery, oat seed rack, trail stable and goat feeding post. The existing registered interaction objects and server actions are preserved. Three old solid marker blocks become invisible, non-queryable prompt anchors. Labels have shorter visibility range. Figures are non-colliding, non-queryable, anchored scenery; no dialogue, AI, animation, shared inventory, rewards or save migration is added. Studio acceptance: inspect each figure and verify its station prompt, role selection, forging, cooking, refining, seed gathering, stable and goat care, and check paths and WorldAudit.\n'''
if args.dry_run:
    for p in new:
        print(('Would update: ' if p in old else 'Would create: ') + p)
    print('All local anchors matched. No files changed.')
    sys.exit(0)
formatter = root / '.tools' / ('stylua.exe' if sys.platform == 'win32' else 'stylua')
if not formatter.is_file():
    sys.exit(f'StyLua missing: {formatter}. No files changed.')
backup = root / '.git' / 'riftharvest-patch-backups' / ('clansfolk-' + datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
backup.mkdir(parents=True)
for p in old:
    (backup / p).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(root / p, backup / p)
try:
    for p, content in new.items():
        (root / p).write_text(content, encoding='utf-8', newline='\n')
    subprocess.run([str(formatter), highlands, module], cwd=root, check=True)
except BaseException:
    for p in old:
        shutil.copy2(backup / p, root / p)
    (root / module).unlink(missing_ok=True)
    print('Patch failed; originals restored.', file=sys.stderr)
    raise
for p in new:
    print(('Updated: ' if p in old else 'Created: ') + p)
print('Backup:', backup)
print('Run python scripts/check.py, then test all seven existing interactions in Studio. No commit or push performed.')
