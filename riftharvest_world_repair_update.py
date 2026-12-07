#!/usr/bin/env python3
"""RiftHarvest Update 10.2: raised churches, return arches and site foundations.
Requires Updates 9 and 10.1 (gate_church_fix_v2). Run from C:\\RiftHarvest.
Preserves existing local modifications. Does not commit, push, publish or change saves.
"""
from pathlib import Path
from datetime import datetime
import argparse, shutil, subprocess, sys, textwrap

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true')
args = parser.parse_args()
root = Path.cwd()
paths = [
 'src/server/World.luau','src/server/AshenHollow.luau',
 'src/server/ResourceLandscape.luau','src/server/GameService.luau',
 'src/server/WildlandsService.luau','src/server/RegionService.luau',
 'tests/game.fixture.luau','docs/WILDLANDS.md',
]
if not all((root/p).is_file() for p in paths):
    sys.exit('Run from the RiftHarvest repository root with Updates 9 and 10.1 applied.')
old = {p:(root/p).read_text(encoding='utf-8') for p in paths}
new = dict(old)

def replace(p,a,b):
    if new[p].count(a)!=1:
        raise SystemExit(f'{p}: expected one exact anchor, found {new[p].count(a)}. No files changed.')
    new[p]=new[p].replace(a,b,1)

def before(p,anchor,code):
    replace(p,anchor,textwrap.dedent(code).strip()+'\n'+anchor)

# Verify dependencies from the previous local patch (not committed in f9045e4).
church_file=root/'src/server/OriginsChurch.luau'
if not church_file.is_file() or 'Processional marble flagstone' not in church_file.read_text(encoding='utf-8'):
    sys.exit('Update 10.1 tiled church is missing. Apply riftharvest_gate_church_fix_v2.py first.')
if 'The continuous valley ground is constructed in Landscape.build.' not in (root/'src/server/Highlands.luau').read_text(encoding='utf-8'):
    sys.exit('Update 9 terrain changes are missing. No files changed.')

# The entire chapel is translated as a group; prompt, lights and artwork move with it.
p=paths[1]
before(p,'local function bridge(root)',r'''
-- Lift a complete structure, including its interactive markers, without changing horizontal layout.
local function raiseParts(folder, height)
    for _, child in folder:GetDescendants() do
        if child:IsA("BasePart") then
            child.CFrame += Vector3.new(0, height, 0)
        end
    end
end

local function foundationAndStairs(parent, x, z, width, depth, front, stairWidth, rise, count)
    local foundationBottom = -4.2
    local foundationHeight = rise - foundationBottom
    piece(parent, "Raised church masonry foundation", x, foundationBottom + foundationHeight / 2, z, width, foundationHeight, depth, slate, Enum.Material.Cobblestone, true)
    -- Steps begin at the existing ground plane and finish at the doorway threshold.
    local run = 0.98
    for i = 1, count do
        local height = rise * i / count
        local stepZ = front + (count - i + 0.5) * run
        piece(parent, "Church entrance stair", x, height / 2, stepZ, stairWidth, height, run + 0.04, ash, Enum.Material.Slate, true)
        piece(parent, "Weathered stair nosing", x, height + 0.018, stepZ + run / 2 - 0.09, stairWidth, 0.035, 0.17, pale, Enum.Material.Slate, false)
    end
end
''')
# Helpers must be declared before court() uses them. Move them before court in the file.
a=new[p].index('-- Lift a complete structure')
b=new[p].index('local function bridge(root)',a)
helpers=new[p][a:b]
new[p]=new[p][:a]+new[p][b:]
replace(p,'local function court(root, world)',helpers+'\nlocal function court(root, world)')
# The invisible interaction point must be a descendant of the elevated church.
# The unique name is enough to select the existing invisible anchor even if StyLua wrapped it.
import re
pattern = r'(world\.altar\s*=\s*piece\(\s*)root(,\s*"Altar of Origins",\s*0,\s*2\.8,\s*4\.65,)'
new[p], n = re.subn(pattern, r'\g<1>church\g<2>', new[p])
if n != 1:
    sys.exit(f'{p}: previous altar anchor not found. No files changed.')
replace(p,'\tplaque(church, 0, 2.27, 2.63, "ALTAR OF ORIGINS")\nend',r'''
    plaque(church, 0, 2.27, 2.63, "ALTAR OF ORIGINS")
    -- Elevate the complete Gothic nave, including altar, statue, windows and prompt.
    raiseParts(church, 3.2)
    foundationAndStairs(ruins, 0, -6.8, 30.1, 46.4, 16.4, 9.1, 3.65, 10)
end'''.lstrip('\n'))
# Keep graves and paths on the natural ground; only raise the chapel building.
replace(p,'\tfor i = 1, 12 do\n\t\tlocal px = -80 + (i - 1) % 3 * 5.1',r'''
    -- A raised tiled ruin, independent of its ground-level graveyard.
    for row = 0, 8 do
        for col = -3, 3 do
            piece(church, "Chapel stone flagstone", x + col * 2.92, 0.52, z - 12 + row * 3, 2.86, 0.055, 2.94, ash:Lerp(pale, 0.12 + (row + col) % 3 * 0.13), Enum.Material.Slate, false)
        end
    end
    raiseParts(church, 2.5)
    foundationAndStairs(church, x, z, 21.6, 27.4, z + 13.7, 8.0, 2.98, 8)
    for i = 1, 12 do
        local px = -80 + (i - 1) % 3 * 5.1'''.lstrip('\n'))
replace(p,'Vector3.new(-58, 0.5, -2), 5.6, 269)', 'Vector3.new(-58, 0.5, 5), 5.6, 269)')

# Repair tree cylinder geometry: X-axis cylinders must rotate about Z only.
p=paths[2]
replace(p,'Vector3.new(4.6, 1.8, 1.8),\n\t\t\tat + Vector3.new(0, 2.3, 0),', 'Vector3.new(4.9, 1.8, 1.8),\n\t\t\tat + Vector3.new(0, 2.15, 0),')
replace(p,'Vector3.new(height - 4.6, 1.35, 1.35),\n\t\t\tat + Vector3.new(0, (height + 4.6) / 2, 0),','Vector3.new(height - 4.3, 1.35, 1.35),\n\t\t\tat + Vector3.new(0, (height + 4.3) / 2, 0),')
replace(p,'upper.CFrame *= CFrame.Angles(index * 0.7, 0, math.pi / 2 + 0.07 * (index % 3 - 1))','upper.CFrame *= CFrame.Angles(0, 0, math.pi / 2)')
# Use solid, level built mine floors; preserve the ore seam positions and IDs.
replace(p,'Vector3.new(17, 0.18, 40),\n\t\t\tc + Vector3.new(0, 0.09, 0),\n\t\t\tColor3.fromRGB(116, 100, 81),\n\t\t\tEnum.Material.Ground,\n\t\t\tfalse','Vector3.new(17, 0.48, 40),\n\t\t\tc + Vector3.new(0, 0, 0),\n\t\t\tColor3.fromRGB(116, 100, 81),\n\t\t\tEnum.Material.Ground,\n\t\t\ttrue')
replace(p,'Vector3.new(21, 0.16, 47),\n\t\t\tc + Vector3.new(0, 0.08, -44),\n\t\t\tColor3.fromRGB(91, 102, 109),\n\t\t\tEnum.Material.Slate,\n\t\t\tfalse','Vector3.new(21, 0.48, 47),\n\t\t\tc + Vector3.new(0, 0, -44),\n\t\t\tColor3.fromRGB(91, 102, 109),\n\t\t\tEnum.Material.Slate,\n\t\t\ttrue')

# Return through a common outdoor arrival instead of the old castle courtyard coordinate.
# The fallback preserves the headless test fixture and existing non-world callers.
p=paths[3]
before(p,'function GameService:arriveHome(player, race)',r'''
function GameService:returnToHollow(player)
    self:teleport(player, self.world.hollowReturn or Vector3.new(0, 5, 23), self.world.hollowReturnFacing)
end
''')
# Replace just the two old hub destinations, not the fallback inside the new method.
old_teleport='self:teleport(player, Vector3.new(0, 5, 23))'
if new[p].count(old_teleport)!=2:
    sys.exit(f'{p}: unexpected return destination count. No files changed.')
new[p]=new[p].replace(old_teleport,'self:returnToHollow(player)')
replace(p,'\t\t\tself:send(player, "You return to Ashen Hollow.")\n\t\tend\n\telseif action == "Drop" then','\t\t\tself:send(player, "You return to Ashen Hollow.")\n\t\telse\n\t\t\tself:send(player, "Approach the open side of the return gate; the route must be clear.")\n\t\tend\n\telseif action == "Drop" then')

p=paths[4]
replace(p,'\telseif action == "Leave" and g:near(player, g.world.returnPads.Barbarian) then\n\t\tg:teleport(player, Vector3.new(0, 5, 23))\n\t\tg:send(player, "You return to Ashen Hollow.")',r'''
    elseif action == "Leave" then
        if g:near(player, g.world.returnPads.Barbarian) then
            g:returnToHollow(player)
            g:send(player, "You return to Ashen Hollow.")
        else
            g:send(player, "Approach the open side of the Grimhorn return gate; the route must be clear.")
        end'''.lstrip('\n'))
p=paths[5]
replace(p,'\t\telseif route.kind == "Return" and p.Arrived and g:near(player, g.world.returnPads[realm.race]) then\n\t\t\tg:teleport(player, Vector3.new(0, 5, 23))\n\t\t\tg:send(player, "You return to Ashen Hollow.")',r'''
        elseif route.kind == "Return" then
            if p.Arrived and g:near(player, g.world.returnPads[realm.race]) then
                g:returnToHollow(player)
                g:send(player, "You return to Ashen Hollow.")
            else
                g:send(player, "Approach the open side of the return gate; the route must be clear.")
            end'''.lstrip('\n'))

# Add an explicit world placement pass, after every terrain generator has finished.
p=paths[0]
replace(p,'local Landscape = require(script.Parent.Landscape)','local Landscape = require(script.Parent.Landscape)\nlocal SiteGround = require(script.Parent.SiteGround)')
replace(p,'\tLandscape.build(self)\n\treturn self','\tLandscape.build(self)\n\tSiteGround.build(self, World)\n\treturn self')

new_file='src/server/SiteGround.luau'
if (root/new_file).exists(): sys.exit(f'{new_file} already exists. No files changed.')
new[new_file]=r'''-- Final world placement pass. No changes to profiles, recipes or node IDs.
local Scenery = require(script.Parent.Scenery)
local RunService = game:GetService("RunService")
local SiteGround = {}
local stone = Color3.fromRGB(104, 108, 104)
local trim = Color3.fromRGB(155, 158, 146)
local dark = Color3.fromRGB(76, 83, 81)
local dirt = Color3.fromRGB(110, 99, 77)

-- Protect actual built footprints from voxel interpolation and terrain grass.
-- A flush, embedded support surface replaces only the upper terrain within each footprint.
-- Coordinates are aligned to the four-stud voxel grid so the outside ground stays intact.
local function level(parent, name, x1, x2, z1, z2, material, color)
    x1, z1 = math.floor(x1 / 4) * 4, math.floor(z1 / 4) * 4
    x2, z2 = math.ceil(x2 / 4) * 4, math.ceil(z2 / 4) * 4
    local x, z = (x1 + x2) / 2, (z1 + z2) / 2
    workspace.Terrain:FillBlock(CFrame.new(x, 2, z), Vector3.new(x2 - x1, 12, z2 - z1), Enum.Material.Air)
    return Scenery.part(parent, name, Vector3.new(x2 - x1, 4.15, z2 - z1), CFrame.new(x, -1.925, z), color, material, true)
end

local function portal(parent, world, World, race, former)
    local pos = Vector3.new(former.Position.X, 0, former.Position.Z)
    local front = if race == "Barbarian" then Vector3.new(0, 0, 1) else Vector3.new(0, 0, -1)
    local frame = CFrame.lookAt(pos, pos + front)
    local group = Instance.new("Model")
    group.Name, group.Parent = race .. " Return Gate", parent
    former:Destroy()
    local function block(name, offset, size, shade, material, solid, rotation)
        return Scenery.part(group, name, size, frame * CFrame.new(offset) * (rotation or CFrame.identity), shade, material, solid)
    end
    block("Return gate foundation", Vector3.new(0, 0.23, 0), Vector3.new(12.0, 0.46, 7.8), dark, Enum.Material.Slate, true)
    for i = 1, 3 do
        local rise = i * 0.15
        block("Return gate step", Vector3.new(0, rise / 2, -6.3 + i * 0.78), Vector3.new(7.7, rise, 0.82), trim, Enum.Material.Slate, true)
    end
    for _, side in { -1, 1 } do
        local x = side * 4.05
        block("Return gate plinth", Vector3.new(x, 0.8, 0), Vector3.new(2.8, 0.68, 2.8), trim, Enum.Material.Slate, true)
        block("Return gate pier", Vector3.new(x, 3.65, 0), Vector3.new(2.25, 5.1, 2.3), stone, Enum.Material.Cobblestone, true)
        block("Return gate capital", Vector3.new(x, 6.32, 0), Vector3.new(2.7, 0.45, 2.7), trim, Enum.Material.Slate, true)
        for i = 1, 3 do
            block("Masonry joint", Vector3.new(x, 1.35 + i * 1.12, -1.16), Vector3.new(2.25, 0.06, 0.06), dark, Enum.Material.Slate, false)
        end
        block("Return lantern pedestal", Vector3.new(side * 5.35, 0.82, -2.8), Vector3.new(1.1, 1.64, 1.1), dark, Enum.Material.Slate, true)
        local flame = block("Return gate lantern", Vector3.new(side * 5.35, 1.9, -2.8), Vector3.new(0.55, 0.6, 0.55), Color3.fromRGB(136, 221, 201), Enum.Material.Neon, false)
        local light = Instance.new("PointLight")
        light.Color, light.Brightness, light.Range, light.Parent = flame.Color, 1.2, 15, flame
    end
    for i = 0, 12 do
        local a = i * math.pi / 12
        block(if i == 6 then "Return gate keystone" else "Return gate arch stone", Vector3.new(math.cos(a) * 4.05, 6.5 + math.sin(a) * 4.05, 0), Vector3.new(1.19, if i == 6 then 1.5 else 1.1, 2.25), if i % 3 == 0 then trim else stone, Enum.Material.Cobblestone, true, CFrame.Angles(0, 0, a - math.pi / 2))
    end
    -- Decorative portal membrane cannot block movement or line-of-sight validation.
    local veil = block("Waygate veil", Vector3.new(0, 3.6, 0.1), Vector3.new(5.3, 5.8, 0.10), Color3.fromRGB(85, 177, 170), Enum.Material.ForceField, false)
    veil.Transparency = 0.76
    local seal = block("Return gate rune", Vector3.new(0, 10.47, -1.26), Vector3.new(0.76, 0.76, 0.13), Color3.fromRGB(133, 229, 204), Enum.Material.Neon, false, CFrame.Angles(0, 0, math.pi / 4))
    seal.CastShadow = false
    -- The old solid block was the prompt target; terrain or masonry could occlude its center.
    -- Use an unobstructed point ahead of the arch, retaining the existing server range/LOS checks.
    local anchor = block("Return to Ashen Hollow", Vector3.new(0, 3.0, -3.0), Vector3.new(1, 1, 1), trim, Enum.Material.Slate, false)
    anchor.Transparency = 1
    World.label(anchor, "RETURN TO ASHEN HOLLOW")
    world.returnPads[race] = anchor
    world.returnApproaches[race] = (frame * CFrame.new(0, 3.0, -7.1)).Position
end

local function audit(world)
    if not RunService:IsStudio() then
        return
    end
    local terrain = workspace.Terrain
    local terrainParams = RaycastParams.new()
    terrainParams.FilterType = Enum.RaycastFilterType.Include
    terrainParams.FilterDescendantsInstances = { terrain }
    terrainParams.IgnoreWater = true
    local checked, issues = 0, 0
    local function target(part, name)
        if not part then return end
        checked += 1
        local pos = part.Position
        local hit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 36, pos.Z), Vector3.new(0, -72, 0), terrainParams)
        if hit and hit.Position.Y >= pos.Y - 0.05 then
            issues += 1
            warn(string.format("[WorldAudit] Terrain reaches %s at %.1f (target %.1f)", name, hit.Position.Y, pos.Y))
        end
    end
    target(world.altar, "Altar of Origins")
    target(world.originGate, "Ancestral Gate")
    target(world.villageForge, "Hollow Forge")
    target(world.merchant, "Lantern Market merchant")
    target(world.portal, "First Fracture entry")
    target(world.exit, "First Fracture exit")
    for race, part in world.returnPads do target(part, race .. " return gate") end
    for race, part in world.mentors do target(part, race .. " mentor") end
    for race, part in world.forges do target(part, race .. " forge") end
    for i, part in world.rests do target(part, "Rest station " .. i) end
    for id, node in world.nodes do target(node.part, "Resource " .. id) end
    for i, clue in world.clues do target(clue.part, "Inscription " .. i) end
    for _, key in { "seed", "field", "watch", "dock", "trough", "stable", "hearth", "refinery", "gate" } do
        target(world.highlands[key], "Grimhorn " .. key)
    end
    for i, site in world.highlands.campSites do target(site, "Grimhorn camp " .. i) end
    for region, realm in world.darkHomelands do
        for _, key in { "route", "record", "still" } do target(realm[key], region .. " " .. key) end
    end
    local function approach(part, at, name)
        checked += 1
        local ray = RaycastParams.new()
        ray.FilterType = Enum.RaycastFilterType.Exclude
        ray.FilterDescendantsInstances = { part }
        ray.IgnoreWater = true
        local hit = workspace:Raycast(at, part.Position - at, ray)
        if hit then
            issues += 1
            warn("[WorldAudit] Blocked approach: " .. name .. " by " .. hit.Instance:GetFullName())
        end
    end
    for race, part in world.returnPads do approach(part, world.returnApproaches[race], race .. " return gate") end
    approach(world.altar, world.altar.Position + Vector3.new(0, 0, 5), "Altar of Origins")
    approach(world.originGate, world.originGate.Position + Vector3.new(-5, 0, 0), "Ancestral Gate")
    print(string.format("[WorldAudit] %d placement / approach probes; %d warning(s). Studio traversal still required.", checked, issues))
end

function SiteGround.build(world, World)
    local parent = Instance.new("Folder")
    parent.Name, parent.Parent = "Protected site foundations", world.root
    -- Built footprints only. Do not fill the defensive ditch, ponds, open meadows or rivers.
    -- These pads end at Y=0.15, below the original slabs, tiles and raised floors.
    local sites = {
        { "Castle courtyard support", -32, 32, -32, 40 },
        { "Chapel and front stair support", -70, -46, -32, 8 },
        { "Market approach", 28, 44, 36, 48 },
        { "Forge and cart approach", 12, 40, 60, 76 },
        { "Mara house support", 40, 68, 40, 64 },
        { "Watch house support", 96, 128, -60, -32 },
        { "Blackridge cavern floor support", -140, -94, -148, -92 },
        { "Grimhorn longhouse support", 4, 44, 540, 572 },
        { "Grimhorn seed and terrace support", -40, -12, 536, 568 },
        { "Grimhorn arrival support", -16, 12, 520, 552 },
        { "Grimhorn stable support", 44, 72, 560, 584 },
        { "Grimhorn dock approach", -48, -44, 580, 592 },
        { "Grimhorn upper camp approach", -40, -32, 604, 616 },
        { "Grimhorn lower camp approach", -40, -28, 640, 652 },
        { "Grimhorn mine floor support", 44, 72, 616, 664 },
        { "Sylvaris mine floor support", -232, -204, -72, -24 },
        { "Irondeep mine and lower gallery support", 292, 324, -108, -12 },
        { "Grimhorn outdoor return landing", -16, 0, 520, 536 },
        { "Sylvaris outdoor return landing", -268, -252, 32, 48 },
        { "Irondeep outdoor return landing", 252, 268, 32, 48 },
        { "Ancestral waygate and footpath support", 8, 56, 108, 132 },
    }
    -- Union the grid footprints first so intersecting foundations never produce coplanar faces.
    local cells = {}
    local function reserve(x1, x2, z1, z2)
        for z = math.floor(z1 / 4), math.ceil(z2 / 4) - 1 do
            cells[z] = cells[z] or {}
            for x = math.floor(x1 / 4), math.ceil(x2 / 4) - 1 do
                cells[z][x] = true
            end
        end
    end
    for _, site in sites do
        reserve(site[2], site[3], site[4], site[5])
    end
    -- Footings of the eight pre-existing rotated cottages. Pad the building footprint,
    -- not the entire surrounding field. Skip the nearby pond's shoreline.
    for _, site in {
        { -52, -53 }, { 53, -65 }, { -73, 46 }, { 58, 17 },
        { -53, 76 }, { 53, 76 }, { -96, 151 }, { 95, 160 },
    } do
        local x, z = site[1], site[2]
        -- The cottage at (58,17) is beside the ditch; its lower Z limit remains outside it.
        local minZ = if x == 58 then -8 else z - 20
        reserve(x - 20, x + 20, minZ, z + 20)
    end
    -- Coalesce cells into nonoverlapping rectangles (far fewer parts than a voxel grid).
    for z = -40, 180 do
        for x = -90, 90 do
            if cells[z] and cells[z][x] then
                local endX, endZ = x + 1, z + 1
                while cells[z][endX] do endX += 1 end
                while cells[endZ] do
                    local full = true
                    for cx = x, endX - 1 do
                        if not cells[endZ][cx] then full = false break end
                    end
                    if not full then break end
                    endZ += 1
                end
                for cz = z, endZ - 1 do
                    for cx = x, endX - 1 do cells[cz][cx] = nil end
                end
                level(parent, "Flush site support", x * 4, endX * 4, z * 4, endZ * 4, Enum.Material.Ground, dirt)
            end
        end
    end
    -- The old rectangular return blocks are now arches in all five regions.
    local gates = Instance.new("Folder")
    gates.Name, gates.Parent = "Homeland return gates", world.root
    world.returnApproaches = {}
    for race, former in world.returnPads do
        portal(gates, world, World, race, former)
    end
    -- Arrive outdoors on the original waygate footpath, never in the raised church.
    world.hollowReturn = Vector3.new(30, 4.5, 120)
    world.hollowReturnFacing = Vector3.new(-1, 0, 0)
    audit(world)
end
return SiteGround
'''

# Exercise the new return route without relaxing line of sight or distance.
p=paths[6]
replace(p,'root.Position = world.returnPads.Barbarian.Position\nrequest("Wildlands", "Leave")\ncheck(root.Position.z == 23, "visiting Elf can use the Grimhorn return waystone")',r'''
root.Position = world.returnPads.Barbarian.Position
World.visible = function()
    return false
end
local blockedGatePosition = root.Position
request("Wildlands", "Leave")
check(root.Position == blockedGatePosition, "return gate rejects an obstructed approach")
World.visible = function()
    return true
end
root.Position = Vector3.new(10000, 4, 10000)
request("Wildlands", "Leave")
check(root.Position.z == 10000, "return gate rejects an out-of-range request")
root.Position = world.returnPads.Barbarian.Position
world.hollowReturn = Vector3.new(30, 4.5, 120)
request("Wildlands", "Leave")
check(root.Position.x == 30 and root.Position.z == 120, "visiting Elf returns to the outdoor Ashen Hollow landing")
world.hollowReturn = nil
root.Position = world.returnPads.Barbarian.Position
request("Wildlands", "Leave")
check(root.Position.z == 23, "legacy return destination remains available to fixtures")'''.strip())
p=paths[7]
if '### Update 10 — Gate redesign and church floor fix' not in new[p]:
    sys.exit('Update 10 documentation not found. No files changed.')
new[p]+='''\n\n### Update 10.2 — Raised churches and terrain integration\n\nBoth Ashen Hollow churches now stand on raised masonry foundations with accessible stone stairs. The main church's tiled floor, altar, invisible awakening target, stained glass and statue are elevated together; the Last Light chapel's memorial moves with its building, while graves remain at the original ground level. The final placement pass protects known castle, cottage, market, cavern, mine, clan, terrace, dock and gate footprints from terrain encroachment. It avoids deliberately filling the ponds and defensive ditch. Resource tree trunks now share a continuous vertical axis and mining floors are solid. All five homeland return gates have arch geometry and separate clear interaction targets, and return players to the open Ancestral Gate path. Existing range and line-of-sight validation remains in place. The Studio-only `[WorldAudit]` output reports terrain overlap on registered interactables and blocked portal/altar approach rays; it is not a substitute for traversal, rendering or multiplayer tests.\n\nStudio acceptance: walk up and down both churches; awaken and select a circlet; travel out and return through each of the five gates; test Grimhorn and Irondeep mine entrances, all ore seams and the lower Mithril gallery; inspect farms, hearths, stable, camps, river dock, cottage thresholds, ponds, bridge and defensive ditch, dark homeland stations, and resource-tree joins. Use actual Studio Output and report warnings before committing.\n'''

if args.dry_run:
    for p in new: print('Would update:',p)
    print('All source anchors matched. No files changed.')
    sys.exit(0)
formatter=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
if not formatter.is_file(): sys.exit(f'Formatter missing: {formatter}. No files changed.')
backup=root/'.git'/'riftharvest-patch-backups'/('world-repair-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for p in old:
    dest=backup/p
    dest.parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(root/p,dest)
try:
    for p,content in new.items():
        (root/p).write_text(content,encoding='utf-8',newline='\n')
        print('Updated:',p)
    subprocess.run([str(formatter),*[p for p in new if p.endswith('.luau')]],cwd=root,check=True)
except BaseException:
    for p in old: shutil.copy2(backup/p,root/p)
    (root/new_file).unlink(missing_ok=True)
    print('Patch or formatter failed; original files restored.',file=sys.stderr)
    raise
print('Backup:',backup)
print('Applied locally. Run python scripts/check.py for complete diagnostics, then inspect [WorldAudit] in Studio Output. No commit/push performed.')
