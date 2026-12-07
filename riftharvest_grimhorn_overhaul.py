#!/usr/bin/env python3
"""RiftHarvest Update 11: Grimhorn alpine valley, terrain river and crystal mine.
Requires local Updates 9, 10.1 and 10.2. Run from C:\\RiftHarvest.
No network, Git writes, publishing, or profile changes. Backups + dry run.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true')
args = parser.parse_args()
root = Path.cwd()
paths = ['src/server/Highlands.luau', 'src/server/ResourceLandscape.luau',
         'src/server/World.luau', 'src/server/SiteGround.luau',
         'src/server/WeatherService.luau', 'docs/WILDLANDS.md']
if not all((root/p).is_file() for p in paths) or not (root/'.git').exists():
    sys.exit('Run from the RiftHarvest repository root after applying Update 10.2.')
old = {p: (root/p).read_text(encoding='utf-8') for p in paths}
new = dict(old)
module = 'src/server/GrimhornTerrain.luau'
if (root/module).exists(): sys.exit('GrimhornTerrain already exists; no files changed.')

def replace(p, a, b):
    if new[p].count(a) != 1:
        sys.exit(f'{p}: expected one anchor, found {new[p].count(a)}. No files changed.')
    new[p] = new[p].replace(a, b, 1)

def segment(p, a, b, content):
    if new[p].count(a) != 1 or new[p].count(b) != 1:
        sys.exit(f'{p}: missing or ambiguous segment anchors. No files changed.')
    start = new[p].index(a)
    end = new[p].index(b, start + len(a))
    new[p] = new[p][:start] + content.rstrip() + '\n' + new[p][end:]

p = paths[0]
# The old wall loop and glass river are removed together. Do not move the clan quest stations.
segment(p, '\tfor _, side in { -1, 1 } do\n\t\tfor i = 1, 7 do', '\t-- Open-sided clan longhouse.', r'''
    -- The alpine ridges and river are constructed by GrimhornTerrain after the base landscape.
    -- Keep the bridge at the original crossing, but span the wider river and both banks.
    for i = 1, 65 do
        block("Highland bridge plank", -135 + i * 1.46, 0.6, 574, 1.51, 0.35, 7, timber, Enum.Material.WoodPlanks)
    end
    for _, side in { -1, 1 } do
        for i = 0, 12 do
            block("Highland bridge rail post", -133 + i * 7.6, 1.8, 574 + side * 3.22, 0.34, 2.3, 0.34, timber, Enum.Material.Wood)
        end
        block("Highland bridge handrail", -87.4, 2.65, 574 + side * 3.22, 93, 0.22, 0.27, timber, Enum.Material.Wood)
        for _, x in { -120, -104, -88, -72, -56 } do
            block("Highland bridge timber pile", x, -4.4, 574 + side * 2.65, 0.85, 9.65, 0.85, timber, Enum.Material.Wood)
        end
    end
''')
replace(p,'\tblock("Dock boards", -51, 0.31, 585, 8, 0.62, 7, timber, Enum.Material.WoodPlanks)',r'''
    -- Preserve the fishing station identity while extending its physical pier.
    block("Dock approach boards", -49, 0.31, 585, 12, 0.62, 7, timber, Enum.Material.WoodPlanks)
    for i = 1, 22 do
        block("Extended fishing pier plank", -54 - i * 1.22, 0.57, 585, 1.27, 0.32, 7.8, timber, Enum.Material.WoodPlanks)
    end
    for _, side in { -1, 1 } do
        for _, x in { -58, -68, -79 } do
            block("Fishing pier pile", x, -3, 585 + side * 3.35, 0.65, 9.1, 0.65, timber, Enum.Material.Wood)
        end
    end
    -- Move the actual interaction marker along with its label to the middle of the new pier.
    dock.Position = Vector3.new(-65, 2.05, 585)
    dock.CanCollide, dock.CanQuery = false, false
    dock.Transparency = 1
    for _, x in { -53, -76 } do
        block("River lantern post", x, 2.3, 581.8, 0.42, 4.2, 0.42, timber, Enum.Material.Wood)
        local lamp = block("River lantern", x, 4.45, 581.8, 0.65, 0.7, 0.65, wheat, Enum.Material.Neon)
        lamp.CanCollide, lamp.CanQuery = false, false
        local light = Instance.new("PointLight")
        light.Color, light.Range, light.Brightness, light.Parent = Color3.fromRGB(255, 191, 117), 25, 2.1, lamp
    end
'''.rstrip())
# A wider pasture with the same goat logic and feeding marker, sparse fences and shelter.
replace(p,'\tblock("Goat trough", 29, 0.48, 587, 3.8, 0.96, 1.8, timber, Enum.Material.WoodPlanks)',r'''
    block("Goat trough", 29, 0.48, 587, 3.8, 0.96, 1.8, timber, Enum.Material.WoodPlanks)
    -- Fence only the far and east sides so pets and players have generous open approaches.
    for i = 0, 6 do
        block("Pasture fence post", 57, 1.3, 587 + i * 6, 0.35, 2.6, 0.35, timber, Enum.Material.Wood)
    end
    for _, height in { 0.8, 1.85 } do
        block("Pasture rail", 57, height, 605, 0.25, 0.23, 36, timber, Enum.Material.Wood)
    end
    for i = 0, 5 do
        block("Pasture fence post", 27 + i * 6, 1.3, 623, 0.35, 2.6, 0.35, timber, Enum.Material.Wood)
    end
    -- Leave the west side open for wandering goats.
    for _, height in { 0.8, 1.85 } do
        block("Pasture rail", 42, height, 623, 30, 0.23, 0.25, timber, Enum.Material.Wood)
    end
'''.rstrip())

p=paths[1]
replace(p,'local Resources = {}','local GrimhornTerrain = require(script.Parent.GrimhornTerrain)\nlocal Resources = {}')
replace(p,'mine = Vector3.new(57, 0, 639),','mine = GrimhornTerrain.MineCenter,')
# Split the eight existing wood nodes into two groves without changing IDs.
replace(p,'\t\t\ttree(group, region, i, region.wood + Vector3.new(x, 0, z))',r'''
            if region.id == "Barbarian" then
                local offset = if i <= 4 then Vector3.new(if i % 2 == 0 then 3 else -15, 0, if i <= 2 then 3 else 33) else Vector3.new(60 + (i % 2) * 18, 0, if i <= 6 then 78 else 94)
                tree(group, region, i, region.wood + offset)
            else
                tree(group, region, i, region.wood + Vector3.new(x, 0, z))
            end'''.lstrip('\n'))
replace(p,'\t\tsign(group, region.name .. " woodland\\nChop Riverwood", region.wood + Vector3.new(0, 0, 13))',r'''
        sign(group, region.name .. " woodland\nChop Riverwood", region.wood + Vector3.new(0, 0, 13))
        if region.id == "Barbarian" then
            sign(group, "UPPER HIGHLAND GROVE\nChop Riverwood", Vector3.new(29, 0, 663))
        end'''.lstrip('\n'))
# Preserve IDs, actual ore item, cooldown and line-of-sight authority. This branch replaces only Grimhorn's square mine.
replace(p,'\tlocal function mine(group, region)\n\t\tlocal c = region.mine',r'''
    local function highlandMine(group, region)
        local c = region.mine
        local rock = Color3.fromRGB(72, 77, 90)
        local purple = Color3.fromRGB(192, 113, 224)
        -- Stone is generated as a true hollow terrain mountain. These parts supply visible ore,
        -- light and supports only; they never form a rectangular room or block a mining ray.
        for _, side in { -1, 1 } do
            for i = 1, 4 do
                local z = -23 + (i - 1) * 11
                local width = GrimhornTerrain.caveWidth(z)
                local centerX = GrimhornTerrain.caveOffset(z)
                local x = centerX + side * (width - 5)
                local seam = block(group, region.vein, Vector3.new(1, 2.7, 3.3), c + Vector3.new(x, 2.8, z), rock, Enum.Material.Rock, false)
                seam.Transparency = 1
                boulder(group, Vector3.new(4.8, 5.6, 6.4), CFrame.new(c + Vector3.new(x + side * 2.65, 2.2, z)) * CFrame.Angles(0.16, 0.3 * side, 0.18 * side), rock)
                for j = -2, 2 do
                    local ore = block(group, "Exposed highland iron vein", Vector3.new(0.38, 0.38 + (j % 3) * 0.12, 0.85 + (j % 2) * 0.4), seam.Position + Vector3.new(-side * 0.35, j * 0.44, j * 0.62), oreColor:Lerp(Color3.fromRGB(184, 161, 136), 0.35), Enum.Material.Metal, false)
                    ore.CFrame *= CFrame.Angles(j * 0.22, 0.18, side * 0.16)
                end
                register(region.id .. "Ore" .. (if side < 0 then i else i + 4), seam, "Iron", "Ore", 35)
            end
            -- Decorative crystal clusters are deliberately different from harvestable iron.
            -- No new rewards, mana nodes or progression shortcuts are introduced.
            for i, z in { -29, -8, 17 } do
                local x = GrimhornTerrain.caveOffset(z) + side * (GrimhornTerrain.caveWidth(z) - 5.8)
                for j = 1, 3 do
                    local crystal = block(group, "Inert violet crystal", Vector3.new(0.75 + j * 0.15, 1.9 + j * 0.55, 0.8 + j * 0.14), c + Vector3.new(x + side * 0.7, 1.2 + j * 0.4, z + (j - 2) * 1.25), purple:Lerp(Color3.fromRGB(229, 184, 247), j * 0.12), Enum.Material.Neon, false)
                    crystal.CFrame *= CFrame.Angles(0.18 * j, i * 0.6, side * (0.25 + j * 0.07))
                    if j == 2 then
                        local light = Instance.new("PointLight")
                        light.Color, light.Range, light.Brightness, light.Parent = purple, 17, 1.0, crystal
                    end
                end
            end
        end
        for _, z in { -18, 7, 26 } do
            local x = GrimhornTerrain.caveOffset(z)
            for _, side in { -1, 1 } do
                block(group, "Tall cavern timber support", Vector3.new(0.9, 11.5, 0.9), c + Vector3.new(x + side * 10, 5.75, z), bark, Enum.Material.Wood, true)
            end
            block(group, "Tall cavern crossbeam", Vector3.new(21, 0.9, 1), c + Vector3.new(x, 11.5, z), bark, Enum.Material.Wood, true)
            lantern(group, c + Vector3.new(x, 9.8, z), c.Y + 11.05)
        end
        sign(group, "GRIMHORN CRYSTAL CAVERN\\nIron seams are ready to mine", c + Vector3.new(-6, 0, 35))
    end
    local function mine(group, region)
        if region.id == "Barbarian" then
            highlandMine(group, region)
            return
        end
        local c = region.mine'''.lstrip('\n'))

p=paths[2]
replace(p,'local SiteGround = require(script.Parent.SiteGround)','local SiteGround = require(script.Parent.SiteGround)\nlocal GrimhornTerrain = require(script.Parent.GrimhornTerrain)')
replace(p,'\tLandscape.build(self)\n\tSiteGround.build(self, World)','\tLandscape.build(self)\n\tGrimhornTerrain.build(self)\n\tSiteGround.build(self, World)')

p=paths[3]
# Old dock and mine protection pads must not overwrite the newly excavated water/cavern.
for line in ['\t\t{ "Grimhorn dock approach", -48, -44, 580, 592 },','\t\t{ "Grimhorn mine floor support", 44, 72, 616, 664 },']:
    replace(p,line+'\n','')
# The old height-from-sky probe mistakes terrain ceilings for buried targets.
# Read the target's voxel, not the first roof encountered above it.
segment(p,'\t\tlocal pos = part.Position\n', '\n\tend\n\ttarget(world.altar', r'''
        local pos = part.Position
        local cell = Region3.new(pos - Vector3.new(0.02, 0.02, 0.02), pos + Vector3.new(0.02, 0.02, 0.02)):ExpandToGrid(4)
        local materials, occupancy = terrain:ReadVoxels(cell, 4)
        local at = cell.CFrame.Position - cell.Size / 2
        local ix = math.floor((pos.X - at.X) / 4) + 1
        local iy = math.floor((pos.Y - at.Y) / 4) + 1
        local iz = math.floor((pos.Z - at.Z) / 4) + 1
        local material = materials[ix][iy][iz]
        if material ~= Enum.Material.Air and material ~= Enum.Material.Water and occupancy[ix][iy][iz] > 0.85 then
            issues += 1
            warn("[WorldAudit] Target is in a mostly solid terrain voxel: " .. name)
        end''')
# No unused raycast params after switching the audit to voxel inspection.
replace(p,'\tlocal terrainParams = RaycastParams.new()\n\tterrainParams.FilterType = Enum.RaycastFilterType.Include\n\tterrainParams.FilterDescendantsInstances = { terrain }\n\tterrainParams.IgnoreWater = true\n','')

p=paths[4]
replace(p,'math.abs(position.X) <= 97 and position.Z >= 504 and position.Z <= 762','math.abs(position.X) <= 220 and position.Z >= 504 and position.Z <= 864')
replace(p,'params.FilterDescendantsInstances = { g.world.root }','params.FilterDescendantsInstances = { g.world.root, workspace.Terrain }')

# Standalone terrain generation. Uses no cloud assets or per-frame generation.
new[module]=r'''-- The Grimhorn valley uses a single continuous heightfield and excavated terrain water.
-- No player data, resource IDs or gameplay rules are defined in this module.
local Scenery = require(script.Parent.Scenery)
local RunService = game:GetService("RunService")
local Highlands = {}
Highlands.MineCenter = Vector3.new(116, 0, 656)

function Highlands.caveWidth(z: number): number
    return 16 + 2.5 * math.sin(z * 0.14 + 0.7) + 1.5 * math.cos(z * 0.08)
end
function Highlands.caveOffset(z: number): number
    return 3.1 * math.sin(z * 0.09)
end
local function riverCenter(z: number): number
    return -91 + 4 * math.sin((z - 574) / 27)
end
local function riverWidth(z: number): number
    local taper = math.clamp(math.min(z - 512, 820 - z) / 20, 0, 1)
    return (23 + 7 * (0.5 + 0.5 * math.sin(z * 0.035))) * taper
end
local function smooth(t: number): number
    t = math.clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end
local function peak(x: number, z: number, cx: number, cz: number, sx: number, sz: number, height: number): number
    return height * math.exp(-((x - cx) / sx) ^ 2 - ((z - cz) / sz) ^ 2)
end
local peaks = {
    { -190, 553, 35, 54, 88 }, { -214, 622, 43, 48, 112 },
    { -174, 698, 28, 47, 70 }, { -215, 782, 40, 67, 120 },
    { 193, 553, 38, 42, 85 }, { 211, 620, 32, 49, 122 },
    { 185, 703, 42, 43, 98 }, { 217, 796, 39, 55, 116 },
    { -123, 848, 52, 42, 75 }, { -27, 860, 51, 34, 105 }, { 69, 850, 43, 37, 92 },
}
local function heightAt(x: number, z: number): number
    local edge = math.max(smooth((math.abs(x) - 135) / 51), smooth((z - 770) / 55))
    local ridge = 0
    for _, p in peaks do ridge = math.max(ridge, peak(x, z, p[1], p[2], p[3], p[4], p[5])) end
    local relief = math.noise(x / 17, z / 21, 0.43) * 12 + math.noise(x / 6, z / 9, 0.71) * 5
    local h = math.max(0, edge * (ridge + relief + 5))
    -- Keep the existing clan, farm, trails and resource layout flat. A separate rocky hill
    -- contains the new cave on the eastern side, beyond the pasture and former square mine.
    local c = Highlands.MineCenter
    local d = ((x - c.X - 5) / 36) ^ 2 + ((z - c.Z + 8) / 48) ^ 2
    local hill = math.max(0, 1 - d) ^ 0.72 * 39
    if hill > 0 then h = math.max(h, hill + math.noise(x / 10, z / 11, 0.21) * math.min(hill / 4, 3.8)) end
    return math.clamp(h, 0, 128)
end
local function groundHeight(x: number, z: number, h: number): (number, boolean)
    local width = riverWidth(z)
    local distance = math.abs(x - riverCenter(z))
    if width > 0 and distance < width + 8 then
        local bank = smooth((width + 8 - distance) / 10)
        return -9 * bank, true
    end
    return h, false
end

function Highlands.build(world)
    local terrain = workspace.Terrain
    -- Chunked 4-stud WriteVoxels. The old Grimhorn terrain is overwritten only in this region;
    -- the connecting meadow north of Z=504 and every other homeland remain unchanged.
    for x0 = -240, 239, 48 do
        for z0 = 504, 887, 48 do
            local region = Region3.new(Vector3.new(x0, -16, z0), Vector3.new(x0 + 48, 136, z0 + 48))
            local materials, occupancy = terrain:ReadVoxels(region, 4)
            for ix = 1, 12 do
                local x = x0 + (ix - 0.5) * 4
                for iz = 1, 12 do
                    local z = z0 + (iz - 0.5) * 4
                    local height = heightAt(x, z)
                    local bed, river = groundHeight(x, z, height)
                    local c = Highlands.MineCenter
                    local cz = z - c.Z
                    local dx = x - c.X - Highlands.caveOffset(cz)
                    local cave = cz >= -34 and cz <= 39 and math.abs(dx) < Highlands.caveWidth(cz) + 3
                    -- Irregular barrel-like arch: wide lower chamber, curved top and varied height.
                    local width = Highlands.caveWidth(cz)
                    local roof = 17.5 + 2.5 * math.sin(cz * 0.13) + 1.1 * math.cos(cz * 0.31)
                    local arch = roof * math.sqrt(math.max(0, 1 - (dx / width) ^ 2))
                    local trail = math.abs(x) <= 8 and z < 770
                    for iy = 1, 38 do
                        local bottom = -16 + (iy - 1) * 4
                        local fill = math.clamp((bed - bottom) / 4, 0, 1)
                        local material = Enum.Material.Air
                        if fill > 0 then
                            material = if river then Enum.Material.Ground elseif height > 65 then Enum.Material.Rock elseif height > 24 then Enum.Material.Slate elseif trail or cave then Enum.Material.Ground else Enum.Material.Grass
                            -- Patches of snow near the highest ridges, not solid white walls.
                            if height > 80 and bottom > height - 8 and math.noise(x / 14, z / 19, 1.7) > -0.1 then
                                material = Enum.Material.Snow
                            end
                            if cave and bottom >= 0 then
                                local open = math.clamp((arch - bottom) / 4, 0, 1)
                                fill = math.max(0, fill - open)
                                material = if fill > 0 then Enum.Material.Rock else Enum.Material.Air
                            end
                        elseif river and bottom < -0.8 and bed <= bottom then
                            material = Enum.Material.Water
                            fill = math.clamp((-0.8 - bottom) / 4, 0, 1)
                        end
                        materials[ix][iy][iz], occupancy[ix][iy][iz] = material, fill
                    end
                end
            end
            terrain:WriteVoxels(region, 4, materials, occupancy)
            -- Bound temporary voxel allocation with small chunks.
            -- World.build finishes before GameService binds its gameplay prompts.
        end
    end
    local scenery = Instance.new("Folder")
    scenery.Name, scenery.Parent = "Grimhorn alpine landscape", world.root
    local ray = RaycastParams.new()
    ray.FilterType = Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances = { terrain }
    ray.IgnoreWater = false
    local function surface(x, z)
        return workspace:Raycast(Vector3.new(x, 150, z), Vector3.new(0, -180, 0), ray)
    end
    local function pine(x, z, scale, seed)
        local hit = surface(x, z)
        if not hit or hit.Material == Enum.Material.Water or hit.Normal.Y < 0.62 then return end
        local at = hit.Position
        local model = Instance.new("Model")
        model.Name, model.Parent = "Highland mountain pine", scenery
        local height = 16 * scale
        local trunk = Scenery.part(model, "Pine trunk", Vector3.new(height, 1.05 * scale, 1.05 * scale), CFrame.new(at + Vector3.new(0, height / 2 - 0.35, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(81, 67, 49), Enum.Material.Wood, true, Enum.PartType.Cylinder)
        trunk.CastShadow = true
        -- Overlapping tapered tiers from wedge pairs, rather than spherical foliage.
        for tier = 1, 4 do
            local radius = (4.8 - tier * 0.68) * scale
            local y = (4 + tier * 2.5) * scale
            local h = (5.6 - tier * 0.24) * scale
            for j = 1, 4 do
                local angle = j * math.pi / 2 + seed * 0.17 + tier * 0.31
                local wedge = Instance.new("WedgePart")
                wedge.Name = "Pine bough"
                wedge.Size = Vector3.new(radius * 1.45, h, radius)
                wedge.CFrame = CFrame.new(at + Vector3.new(0, y, 0)) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius * 0.43)
                wedge.Color = Color3.fromRGB(45 + tier * 7, 75 + tier * 6, 49 + tier * 4)
                wedge.Material = Enum.Material.LeafyGrass
                wedge.Anchored, wedge.CanCollide, wedge.CanQuery, wedge.CanTouch = true, false, false, false
                wedge.Parent = model
            end
        end
    end
    -- Pine clusters at the foothills, never in the village, resource grove, mine entrance or river.
    local random = Random.new(13271)
    for _, side in { -1, 1 } do
        for i = 1, 28 do
            local x = side * random:NextNumber(146, 192)
            local z = random:NextNumber(528, 820)
            pine(x, z, random:NextNumber(0.78, 1.24), i)
        end
    end
    for i = 1, 12 do
        pine(-139 + i * 22, 801 + math.sin(i * 2) * 10, 0.9 + (i % 3) * 0.13, i)
    end
    -- Discrete gravel and stone on dry banks, leaving the bridge, fishing pier and camp approaches clear.
    for i = 1, 18 do
        local z = 527 + i * 14
        local x = riverCenter(z) - riverWidth(z) - 8
        local hit = surface(x, z)
        if hit and hit.Material ~= Enum.Material.Water and math.abs(z - 574) > 9 then
            Scenery.rock(scenery, hit.Position, 0.65 + i % 3 * 0.25, i * 0.7)
        end
    end
    if RunService:IsStudio() then
        local sample = surface(riverCenter(585), 585)
        if not sample or sample.Material ~= Enum.Material.Water then
            warn("[WorldAudit] Grimhorn river water probe did not hit water")
        else
            print("[WorldAudit] Grimhorn river water probe passed")
        end
        local c = Highlands.MineCenter
        local caveRay = RaycastParams.new()
        caveRay.FilterType = Enum.RaycastFilterType.Include
        caveRay.FilterDescendantsInstances = { terrain }
        for _, z in { -23, -12, -1, 10, 26 } do
            local at = c + Vector3.new(Highlands.caveOffset(z), 3, z)
            local roof = workspace:Raycast(at, Vector3.new(0, 40, 0), caveRay)
            local floor = workspace:Raycast(at, Vector3.new(0, -12, 0), caveRay)
            if not floor or (roof and roof.Position.Y < 11) then
                warn("[WorldAudit] Grimhorn cavern clearance requires inspection at Z=" .. tostring(at.Z))
            end
        end
        for i = 1, 8 do
            local node = world.nodes["BarbarianOre" .. i]
            if node then
                local pos = node.part.Position
                local side = if i <= 4 then -1 else 1
                local start = pos - Vector3.new(side * 6, 0, 0)
                local hit = workspace:Raycast(start, pos - start, caveRay)
                if hit then warn("[WorldAudit] Grimhorn ore approach obstructed: " .. i) end
            else
                warn("[WorldAudit] Missing Grimhorn ore node: " .. i)
            end
        end
    end
end
return Highlands
'''

p=paths[5]
if '### Update 10.2' not in new[p]: sys.exit('Update 10.2 docs not found. No files changed.')
new[p]+='''\n\n### Update 11 — Grimhorn alpine valley and crystal cavern\n\nThe central Highlands settlement retains its existing roles, stations, quests and return gate. The valley terrain extends west/east and south, with noise-varied mountain ridges and patchy snow outside the playable core. A real terrain-water river replaces the submerged glass river; the wider bridge and fishing pier span the new channel. The fishing marker moves onto the pier and preserves its existing action. The old square Grimhorn mine is replaced by an eastern terrain cavern with eight existing iron-node IDs, tall supports, violet decorative crystals and lanterns. The other homelands and Irondeep lower gallery are unchanged. Riverwood locations are split into two groves. Weather recognizes the wider Highlands and terrain cave roofs. Mount range is intentionally unchanged until expanded traversal tests are available.\n\nStudio acceptance: verify the river water probe, swim across the channel, cross the bridge, fish from the pier, inspect the widened valley and mountain silhouette, walk to the cavern entrance (near X=116, Z=690), enter and mine all eight seams, check terrain shelter during rain, and inspect the return gate, mentor, hearth, terraces, pasture and camps. The approved concept art is a visual target; this procedural implementation does not include imported custom meshes, waterfalls or a branching cave network.\n'''

if args.dry_run:
    for p in new: print('Would update:' if p in old else 'Would create:',p)
    print('All source anchors matched; no files changed.')
    sys.exit(0)
formatter=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
if not formatter.is_file(): sys.exit(f'Formatter missing: {formatter}. No files changed.')
backup=root/'.git'/'riftharvest-patch-backups'/('grimhorn-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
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
    (root/module).unlink(missing_ok=True)
    print('Patch/formatter failed; original files restored.',file=sys.stderr)
    raise
print('Backup:',backup)
print('Applied locally. Run python scripts/check.py, then Studio; inspect [WorldAudit]. No commit/push performed.')
