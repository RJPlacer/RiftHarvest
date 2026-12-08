#!/usr/bin/env python3
"""RiftHarvest Update 15: living Grimhorn routines and sleeping lodges.
Apply from C:\\RiftHarvest after Update 14. No remote or save writes.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true')
args=parser.parse_args()
root=Path.cwd()
server='src/server/GrimhornClansfolk.luau'
client='src/client/modules/ClansfolkLife.luau'
world='src/server/World.luau'
site='src/server/SiteGround.luau'
doc='docs/WILDLANDS.md'
test='tests/core.spec.luau'
module='src/server/GrimhornRoutines.luau'
schedule='src/shared/ClanSchedule.luau'
paths=[server,client,world,site,doc,test]
if not (root/'.git').exists() or not all((root/p).is_file() for p in paths):
    sys.exit('Run from the RiftHarvest root after installing Update 14. No files changed.')
if any((root/p).exists() for p in [module,schedule]):
    sys.exit('Routines or schedule module already exists. No files changed.')
old={p:(root/p).read_text(encoding='utf-8') for p in paths}
new=dict(old)
def replace(p,a,b):
    if new[p].count(a)!=1: sys.exit(f'{p}: missing or ambiguous anchor {a[:100]!r}. No files changed.')
    new[p]=new[p].replace(a,b,1)
def regex(p,a,b):
    s,n=re.subn(a,lambda _:b,new[p],flags=re.M)
    if n!=1: sys.exit(f'{p}: expected one anchor, found {n}: {a[:100]}. No files changed.')
    new[p]=s

# Store an immutable home frame and a server-controlled root on each original figure.
replace(server,'local function gesturePart(part, label, x, origin, style)', '''local function gesturePart(part, label, x, origin, style)
    local leg = label == "Leather boot" or label == "Wool trousers" or label == "Boot cuff" or label == "Trouser binding"''')
replace(server,'if not arm and not held then','if not arm and not held and not leg then')
replace(server,'origin * CFrame.new(side * 1.14, 3.38, 0)','origin * (if leg then CFrame.new(side * 0.49, 1.72, 0) else CFrame.new(side * 1.14, 3.38, 0))')
replace(server,'part:SetAttribute("ClanGestureStyle", style)','part:SetAttribute("ClanGestureStyle", if leg then "Leg" else style)')
regex(server,r'^\s*return model\s*\nend\s*\n\s*local function talkPrompt', '''
    local motion = Scenery.part(model, "ClanMotionRoot", Vector3.new(0.2, 0.2, 0.2), origin, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
    motion.Transparency = 1
    motion.CanCollide, motion.CanQuery, motion.CanTouch = false, false, false
    motion:SetAttribute("ClanHome", origin)
    motion:SetAttribute("ClanState", "Working")
    motion:SetAttribute("ClanOccupation", style)
    model.PrimaryPart = motion
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    return model
end

local function talkPrompt''')
replace(server,'prompt.Parent = head', '''prompt.Parent = head
    local sign = Instance.new("BillboardGui")
    sign.Name, sign.Size = "ClanNameplate", UDim2.fromOffset(160, 42)
    sign.StudsOffsetWorldSpace = Vector3.new(0, 1.8, 0)
    sign.MaxDistance = 28
    sign.Parent = head
    local title = Instance.new("TextLabel")
    title.Name, title.Size = "Status", UDim2.fromScale(1, 1)
    title.BackgroundTransparency, title.TextWrapped = 1, true
    title.Font, title.TextSize = Enum.Font.Garamond, 17
    title.TextColor3, title.TextStrokeTransparency = Color3.fromRGB(239, 222, 181), 0.3
    title.Text = entry.name .. "\\nWorking"
    title.Parent = sign
    local motion = model.PrimaryPart
    if motion then
        motion:SetAttribute("ClanName", entry.name)
    end''')
replace(server,'local function caption(anchor, name, role, oldBlock)','local function caption(anchor, role, oldBlock)')
replace(server,'label.Text = name .. "\\n" .. role','label.Text = role .. "\\nStation open"')
replace(server,'caption(anchor, entry.name, entry.role, entry.oldBlock)','caption(anchor, entry.role, entry.oldBlock)')

# Rebase all client animation pivots on the replicated moving root, not the original station.
replace(client,'local function gesture(style: string, side: number, t: number): CFrame','''local function gesture(style: string, side: number, t: number, state: string): CFrame
    if state == "Walking" then
        local stride = math.sin(t * 7.2) * side
        if style == "Leg" then
            return CFrame.Angles(stride * 0.29, 0, 0)
        end
        return CFrame.Angles(-stride * 0.25, 0, side * 0.025)
    end
    if style == "Leg" then
        return CFrame.identity
    end
    if state ~= "Working" then
        return CFrame.Angles(math.sin(t * 1.4 + side) * 0.035, 0, 0)
    end''')
regex(client,r'^\s*local clock = os\.clock\(\)[\s\S]*?(?=^\s*for item in moving do)', '''
        local clock = os.clock()
        local seen: { [BasePart]: boolean } = {}
        for _, item in CollectionService:GetTagged("RiftClanGesture") do
            if not item:IsA("BasePart") or not item:IsDescendantOf(workspace) then
                continue
            end
            local model = item.Parent
            local motion = model and model:FindFirstChild("ClanMotionRoot")
            if not motion or not motion:IsA("BasePart") then
                continue
            end
            local home = motion:GetAttribute("ClanHome")
            local rest, pivot = item:GetAttribute("ClanGestureRest"), item:GetAttribute("ClanGesturePivot")
            local side, style = item:GetAttribute("ClanGestureSide"), item:GetAttribute("ClanGestureStyle")
            local state = motion:GetAttribute("ClanState")
            if typeof(home) ~= "CFrame" or typeof(rest) ~= "CFrame" or typeof(pivot) ~= "CFrame" or type(side) ~= "number" or type(style) ~= "string" or type(state) ~= "string" then
                continue
            end
            seen[item] = true
            local currentRest = motion.CFrame * home:ToObjectSpace(rest)
            local currentPivot = motion.CFrame * home:ToObjectSpace(pivot)
            if position and (position - motion.Position).Magnitude < 65 then
                item.CFrame = currentPivot * gesture(style, side, clock + home.Position.X * 0.07, state) * currentPivot:ToObjectSpace(currentRest)
                moving[item] = true
            elseif moving[item] then
                item.CFrame = currentRest
                moving[item] = nil
            end
        end
''')
# Show activity on the conversation panel, but don't change the old menu or conversation actions.
replace(client,'title.Text, role.Text, words.Text = speaker, occupation, story.greeting','''local model = prompt.Parent and prompt.Parent.Parent
        local motion = model and model:FindFirstChild("ClanMotionRoot")
        local state = motion and motion:GetAttribute("ClanState")
        title.Text, role.Text, words.Text = speaker, occupation .. (if type(state) == "string" then "  |  " .. state else ""), story.greeting''')

replace(world,'local GrimhornTerrain = require(script.Parent.GrimhornTerrain)','local GrimhornTerrain = require(script.Parent.GrimhornTerrain)\nlocal GrimhornRoutines = require(script.Parent.GrimhornRoutines)')
replace(world,'SiteGround.build(self, World)','SiteGround.build(self, World)\n\tGrimhornRoutines.start(self)')
# Keep floors and stairs protected from terrain without altering the river or cave.
regex(site,r'^([ \t]*)\{\s*"Grimhorn gate stair landing"[^\n]*\},\s*$', '''        { "Grimhorn gate stair landing", -8, 8, 524, 536 },
        { "Grimhorn north sleeping lodges", 58, 118, 520, 550 },
        { "Grimhorn communal yard", 72, 100, 548, 560 },''')
new[schedule]='''--!strict
local Schedule = {}
export type Phase = "Working" | "Gathering" | "Resting"
function Schedule.phase(hour: number, offset: number): Phase
    local t = (hour - math.clamp(offset, 0, 0.75)) % 24
    if t >= 6 and t < 17 then
        return "Working"
    elseif t >= 17 and t < 20 then
        return "Gathering"
    end
    return "Resting"
end
return Schedule
'''
new[module]=r'''-- Server-authoritative cosmetic routines. Station interactions remain unchanged.
local Lighting = game:GetService("Lighting")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Schedule = require(ReplicatedStorage:WaitForChild("Shared").ClanSchedule)
local Scenery = require(script.Parent.Scenery)
local Routines = {}
local wood = Color3.fromRGB(105, 77, 54)
local dark = Color3.fromRGB(68, 48, 36)
local stone = Color3.fromRGB(101, 107, 106)
local slate = Color3.fromRGB(68, 82, 87)
local linen = Color3.fromRGB(193, 174, 138)
local red = Color3.fromRGB(121, 63, 49)
local function block(parent, name, at, size, color, material, solid, rotation)
    return Scenery.part(parent, name, size, CFrame.new(at) * (rotation or CFrame.identity), color, material, solid)
end
local function lamp(parent, at)
    local flame = block(parent, "Lodge lantern", at, Vector3.new(0.45, 0.65, 0.45), Color3.fromRGB(255, 186, 105), Enum.Material.Neon, false)
    local glow = Instance.new("PointLight")
    glow.Color, glow.Brightness, glow.Range, glow.Parent = flame.Color, 1.7, 19, flame
end
local function lodge(parent, x, count)
    local z = 533
    local model = Instance.new("Model")
    model.Name, model.Parent = "Grimhorn sleeping lodge", parent
    local function p(name, xx, yy, zz, sx, sy, sz, tint, material, solid, rotation)
        return block(model, name, Vector3.new(x + xx, yy, z + zz), Vector3.new(sx, sy, sz), tint, material, solid, rotation)
    end
    p("Lodge masonry footing", 0, 0.36, 0, 23, 0.72, 22, stone, Enum.Material.Cobblestone, true)
    p("Lodge plank floor", 0, 0.76, 0, 22, 0.08, 21.4, wood, Enum.Material.WoodPlanks, true)
    for i = 1, 2 do
        local h = i * 0.4
        p("Lodge entry step", 0, h / 2, 11 + (2 - i + 0.5) * 1.25, 7.8, h, 1.3, stone, Enum.Material.Slate, true)
    end
    for _, side in { -1, 1 } do
        p("Lodge sill", side * 11, 1.6, 0, 0.85, 1.6, 21.8, stone, Enum.Material.Cobblestone, true)
        p("Lodge upper wall", side * 11, 5.7, 0, 0.8, 2.4, 21.8, wood, Enum.Material.WoodPlanks, true)
        for _, zz in { -10, -3.5, 3.5, 10 } do
            p("Lodge oak frame", side * 11, 4, zz, 0.95, 6.4, 0.95, dark, Enum.Material.Wood, true)
        end
        for _, zz in { -6.8, 0, 6.8 } do
            p("Window sill", side * 11, 2.45, zz, 1.15, 0.22, 5.6, wood, Enum.Material.Wood, true)
            p("Window mullion", side * 11, 3.55, zz, 0.26, 2.05, 0.3, dark, Enum.Material.Wood, false)
        end
        p("Front gable wing", side * 7.5, 3.9, 10.65, 7, 6.2, 0.8, wood, Enum.Material.WoodPlanks, true)
        local rise, run = 7.8, 12.2
        p("Steep lodge roof", side * run / 2, 7.1 + rise / 2, 0, math.sqrt(run * run + rise * rise), 0.58, 24, slate, Enum.Material.Slate, true, CFrame.Angles(0, 0, -side * math.atan(rise / run)))
        for _, zz in { -11.7, 11.7 } do
            Scenery.beam(model, "Gable verge", Vector3.new(x + side * run, 7.1, z + zz), Vector3.new(x, 14.9, z + zz), 0.58, dark, true)
        end
        lamp(model, Vector3.new(x + side * 4.5, 4.9, z + 11.2))
    end
    p("Back wall", 0, 3.9, -10.65, 22.4, 6.2, 0.8, wood, Enum.Material.WoodPlanks, true)
    p("Door header", 0, 7, 10.65, 8.2, 0.8, 0.85, dark, Enum.Material.Wood, true)
    p("Ridge timber", 0, 15, 0, 0.8, 0.8, 24.5, dark, Enum.Material.Wood, true)
    -- Fill both high gables with stepped timber courses rather than leaving the attic open.
    for _, side in { -1, 1 } do
        for i = 0, 7 do
            local width = 22 * (1 - (i + 0.5) / 8)
            p("Gable plank course", 0, 7.1 + (i + 0.5) * 0.95, side * 10.65, width, 0.96, 0.65, wood, Enum.Material.WoodPlanks, true)
        end
    end
    lamp(model, Vector3.new(x, 5.9, z))
    local destinations = {}
    for i = 1, count do
        local side = if i % 2 == 0 then 1 else -1
        local zz = if i <= 2 then -4.7 else 3.3
        local bx = side * 7.6
        p("Bed timber frame", bx, 1.32, zz, 3.1, 0.85, 6.2, dark, Enum.Material.Wood, true)
        p("Bed mattress", bx, 1.84, zz, 2.85, 0.35, 5.9, linen, Enum.Material.Fabric, true)
        p("Wool bedcover", bx, 2.04, zz + 0.75, 2.9, 0.15, 4.2, red, Enum.Material.Fabric, false)
        p("Pillow", bx, 2.11, zz - 2.05, 2.2, 0.29, 1.1, linen, Enum.Material.Fabric, false)
        p("Bed headboard", bx, 2, zz - 3.08, 3.15, 1.9, 0.38, wood, Enum.Material.Wood, true)
        p("Personal foot chest", bx, 1.39, zz + 3.6, 2.6, 1.15, 0.95, wood, Enum.Material.WoodPlanks, true)
        table.insert(destinations, Vector3.new(x + side * 3.4, 0.80, z + zz))
    end
    return destinations
end

local function yard(parent)
    local at = Vector3.new(86, 0.15, 553)
    for i = 1, 10 do
        local a = i * math.pi * 2 / 10
        block(parent, "Common fire ring", at + Vector3.new(math.cos(a) * 1.5, 0.28, math.sin(a) * 1.5), Vector3.new(0.9, 0.56, 0.85), stone, Enum.Material.Rock, true)
    end
    local ember = block(parent, "Common hearth", at + Vector3.new(0, 0.3, 0), Vector3.new(1.8, 0.4, 1.8), Color3.fromRGB(230, 115, 50), Enum.Material.Neon, false)
    local fire = Instance.new("Fire")
    fire.Heat, fire.Size, fire.Parent = 4, 3, ember
    local glow = Instance.new("PointLight")
    glow.Color, glow.Range, glow.Brightness, glow.Parent = ember.Color, 23, 2.6, ember
    for _, side in { -1, 1 } do
        local x = side * 10
        block(parent, "Common bench seat", at + Vector3.new(x, 1.22, 0), Vector3.new(1.7, 0.3, 5.8), wood, Enum.Material.WoodPlanks, true)
        for _, zz in { -2, 2 } do
            block(parent, "Bench leg", at + Vector3.new(x, 0.55, zz), Vector3.new(0.8, 1.1, 0.7), dark, Enum.Material.Wood, true)
        end
    end
    return at
end

local function state(model: Model, root: BasePart, value: string)
    if root:GetAttribute("ClanState") == value then return end
    root:SetAttribute("ClanState", value)
    local head = model:FindFirstChild("Head")
    local sign = head and head:FindFirstChild("ClanNameplate")
    local label = sign and sign:FindFirstChild("Status")
    local name = root:GetAttribute("ClanName")
    if label and label:IsA("TextLabel") and type(name) == "string" then
        label.Text = name .. "\n" .. value
    end
end

local function move(model: Model, root: BasePart, goal: Vector3, params: RaycastParams, stillWanted: () -> boolean): boolean
    local path = PathfindingService:CreatePath({ AgentRadius = 1.6, AgentHeight = 5.3, AgentCanJump = false, WaypointSpacing = 4 })
    local ok = pcall(function()
        path:ComputeAsync(root.Position + Vector3.new(0, 2, 0), goal + Vector3.new(0, 2, 0))
    end)
    if not ok or path.Status ~= Enum.PathStatus.Success or not model.Parent or not stillWanted() then
        path:Destroy()
        return false
    end
    local points = path:GetWaypoints()
    path:Destroy()
    state(model, root, "Walking")
    local function advance(target: Vector3): boolean
        local deadline = os.clock() + 12
        while model.Parent and stillWanted() and os.clock() < deadline do
            local dt = math.min(task.wait(0.12), 0.2)
            if not model.Parent or not stillWanted() then return false end
            local from = root.Position
            local delta = (target - from) * Vector3.new(1, 0, 1)
            if delta.Magnitude <= 0.32 then return true end
            local direction = delta.Unit
            local step = direction * math.min(delta.Magnitude, dt * 4.2)
            local nextXZ = from + step
            -- Ground probe is local, never a ray from above a roof; reject deep water and cliffs.
            local floor = workspace:Raycast(nextXZ + Vector3.new(0, 1.25, 0), Vector3.new(0, -3.5, 0), params)
            if not floor or floor.Material == Enum.Material.Water or math.abs(floor.Position.Y - from.Y) > 1.05 then return false end
            local nextPos = Vector3.new(nextXZ.X, floor.Position.Y + 0.015, nextXZ.Z)
            local side = Vector3.new(-direction.Z, 0, direction.X)
            -- A short three-height, three-width clearance probe guards against furniture/walls.
            -- Other NPCs are non-queryable; they do not block this route.
            for _, height in { 1.2, 3, 4.75 } do
                for _, width in { -0.85, 0, 0.85 } do
                    local hit = workspace:Raycast(from + Vector3.new(0, height, 0) + side * width, nextPos - from + direction * 0.8, params)
                    if hit then return false end
                end
            end
            model:PivotTo(CFrame.lookAt(nextPos, nextPos + direction))
        end
        return false
    end
    for _, waypoint in points do
        if waypoint.Action == Enum.PathWaypointAction.Jump or not advance(waypoint.Position) then return false end
    end
    return advance(goal)
end

function Routines.start(world)
    local group = world.root:FindFirstChild("Grimhorn Clansfolk", true)
    if not group then return end
    local housing = Instance.new("Folder")
    housing.Name, housing.Parent = "Grimhorn clan quarters", world.root
    local beds = lodge(housing, 72, 4)
    for _, bed in lodge(housing, 104, 3) do table.insert(beds, bed) end
    local common = yard(housing)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { world.root, workspace.Terrain }
    params.RespectCanCollide = true
    params.IgnoreWater = false
    local order = { Mentor = 1, Smith = 2, Cook = 3, Refiner = 4, Seed = 5, Keeper = 6, Herder = 7 }
    -- Spawn after World.build returns, allowing pathfinding navigation data to initialize.
    for _, npc in group:GetChildren() do
        if not npc:IsA("Model") then continue end
        local root = npc.PrimaryPart
        if not root then continue end
        local style = root:GetAttribute("ClanOccupation")
        local home = root:GetAttribute("ClanHome")
        if type(style) ~= "string" or typeof(home) ~= "CFrame" then continue end
        local i = order[style]
        if not i then continue end
        local bed = beds[i]
        local angle = (i - 1) * 2 * math.pi / 7
        local meeting = common + Vector3.new(math.cos(angle) * 6.3, 0, math.sin(angle) * 6.3)
        local offset = (i - 1) * 0.11
        task.spawn(function()
            task.wait(4 + i * 0.4)
            while npc.Parent do
                local phase = Schedule.phase(Lighting.ClockTime, offset)
                local goal = if phase == "Working" then home.Position elseif phase == "Gathering" then meeting else bed
                local planar = (root.Position - goal) * Vector3.new(1, 0, 1)
                local reached = planar.Magnitude <= 0.65 and math.abs(root.Position.Y - goal.Y) <= 1.2
                if not reached then
                    reached = move(npc, root, goal, params, function()
                        return Schedule.phase(Lighting.ClockTime, offset) == phase
                    end)
                end
                if not npc.Parent then break end
                if reached then
                    if phase == "Working" then
                        npc:PivotTo(CFrame.new(root.Position) * home.Rotation)
                    elseif phase == "Gathering" then
                        npc:PivotTo(CFrame.lookAt(root.Position, Vector3.new(common.X, root.Position.Y, common.Z)))
                    end
                    state(npc, root, phase)
                    task.wait(3 + i * 0.1)
                else
                    -- Stay in the last safe spot; retry later rather than teleport through walls.
                    state(npc, root, "Waiting")
                    task.wait(10 + i * 0.5)
                end
            end
        end)
    end
end
return Routines
'''
# Do not repeatedly replicate an identical model CFrame while it is already at a destination.
new[module]=new[module].replace('if phase == "Working" then\n                        npc:PivotTo','if phase == "Working" and root:GetAttribute("ClanState") ~= phase then\n                        npc:PivotTo').replace('elseif phase == "Gathering" then\n                        npc:PivotTo','elseif phase == "Gathering" and root:GetAttribute("ClanState") ~= phase then\n                        npc:PivotTo')
# Unit checks for the shared schedule (not a simulation of Roblox navigation).
regex(test,r'^print\(string\.format\("%d core checks passed", count\)\)\s*$', '''do
    local ClanSchedule = require("../src/shared/ClanSchedule")
    check(ClanSchedule.phase(6, 0) == "Working", "clan schedule starts at dawn")
    check(ClanSchedule.phase(16.99, 0) == "Working", "clan schedule works through afternoon")
    check(ClanSchedule.phase(17, 0) == "Gathering", "clan schedule gathers in evening")
    check(ClanSchedule.phase(20, 0) == "Resting", "clan schedule rests at night")
    check(ClanSchedule.phase(0, 0) == "Resting", "clan schedule handles midnight")
    check(ClanSchedule.phase(6.1, 0.6) == "Resting", "staggered dawn departure")
    check(ClanSchedule.phase(6.61, 0.6) == "Working", "staggered work arrival phase")
    check(ClanSchedule.phase(17.2, 0.6) == "Working", "staggered evening departure")
end

print(string.format("%d core checks passed", count))
''')
new[doc]+='''\n\n### Update 15 — Grimhorn daily routines\n\nSeven existing clansfolk now use server-scheduled, pathfinding-driven cosmetic movement. Work hours are 06:00–17:00, communal gathering 17:00–20:00, and rest by assigned beds 20:00–06:00, staggered by up to 0.66 game hours. Two walk-in lodges contain seven beds and a common hearth yard. The original fixed E station anchors remain available at all times; T follows each moving figure. Client shoulder/leg gestures rebase onto each replicated motion root. If navigation or ground clearance fails, figures wait in place and retry; they never teleport through walls. No new rewards, player sleeping system, NPC inventory, dynamic economy or profile migration. NPCs stand quietly beside their beds rather than using a lying-down animation. Studio acceptance: inspect both lodges; move the server clock through day/evening/night; verify walks, stair and door clearance, T prompts, return to work, and all E stations during nighttime. Test two clients and inspect Output for errors.\n'''
if args.dry_run:
    for p in new: print(('Would update: ' if p in old else 'Would create: ')+p)
    print('All local anchors matched. No files changed.')
    sys.exit(0)
formatter=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
if not formatter.is_file(): sys.exit(f'StyLua missing: {formatter}. No files changed.')
backup=root/'.git'/'riftharvest-patch-backups'/('clan-routines-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
backup.mkdir(parents=True)
for p in old:
    (backup/p).parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(root/p,backup/p)
try:
    for p,c in new.items(): (root/p).write_text(c,encoding='utf-8',newline='\n')
    subprocess.run([str(formatter),*[p for p in new if p.endswith('.luau')]],cwd=root,check=True)
except BaseException:
    for p in old: shutil.copy2(backup/p,root/p)
    for p in [module,schedule]: (root/p).unlink(missing_ok=True)
    print('Patch failed; originals restored.',file=sys.stderr)
    raise
for p in new: print(('Updated: ' if p in old else 'Created: ')+p)
print('Backup:',backup)
print('Run python scripts/check.py. Test the schedule in Studio. No commit or push performed.')
