#!/usr/bin/env python3
"""RiftHarvest 18.2.10 combined royal mountain stronghold update.
Requires the fixed 18.2.5 source checkpoint (3f6d79a); supports the optional 18.2.5.1 mountain pass.
Run from the repository root. Dry run does not modify source. Installation runs all project checks.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys, tempfile
M=Path('src/server/FallenKingdom.luau')
R=Path('src/server/RoyalStronghold.luau')
D=Path('docs/WILDLANDS.md')

ROYAL = r'''-- [Origins18.2.10] Complete royal stronghold on the 18.2.5 terrace.
local Scenery = require(script.Parent.Scenery)
local Royal = {}
local stone = Color3.fromRGB(105, 108, 105)
local dark = Color3.fromRGB(66, 73, 75)
local trim = Color3.fromRGB(150, 144, 127)
local oak = Color3.fromRGB(82, 53, 37)
local iron = Color3.fromRGB(53, 56, 59)
local gold = Color3.fromRGB(174, 143, 80)
local red = Color3.fromRGB(112, 37, 43)
local cobble = Enum.Material.Cobblestone
local function folder(parent, name)
    local f = Instance.new("Folder")
    f.Name, f.Parent = name, parent
    return f
end
local function piece(parent, name, cf, size, color, material, solid)
    local p = Scenery.part(parent, name, size, cf, color, material, solid)
    if not solid then
        p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
        p.CastShadow = false
    end
    return p
end
local function box(parent, name, x1, x2, z1, z2, y1, y2, color, material: Enum.Material?, solid: boolean?)
    assert(x2 > x1 and z2 > z1 and y2 > y1, name)
    return piece(parent, name, CFrame.new((x1+x2)/2, (y1+y2)/2, (z1+z2)/2),
        Vector3.new(x2-x1, y2-y1, z2-z1), color, material or cobble, solid ~= false)
end
local function beam(parent, name, a, b, width, height, color, material, solid)
    return piece(parent, name, CFrame.lookAt((a+b)/2, b), Vector3.new(width,height,(b-a).Magnitude), color, material, solid)
end
local function lamp(parent, x, y, z, range, mountX: number?, mountZ: number?, ceiling: number?)
    local p = box(parent,"Royal amber lantern",x-0.4,x+0.4,z-0.4,z+0.4,y-0.5,y+0.5,Color3.fromRGB(255,203,135),Enum.Material.Neon,false)
    local l = Instance.new("PointLight")
    l.Color,l.Range,l.Brightness,l.Parent = p.Color,range,1.4,p
    for _, dy in {-0.57,0.57} do
        box(parent,"Lantern cap",x-0.53,x+0.53,z-0.53,z+0.53,y+dy-0.08,y+dy+0.08,iron,Enum.Material.Metal,false)
    end
    if mountX or mountZ then
        local at=Vector3.new(x,y+0.63,z)
        local offset=Vector3.new(mountX or 0,0,mountZ or 0)
        beam(parent,"Forged lantern wall bracket",at,at+offset,0.17,0.17,iron,Enum.Material.Metal,false)
    elseif ceiling and ceiling > y+0.65 then
        box(parent,"Lantern suspension rod",x-0.07,x+0.07,z-0.07,z+0.07,y+0.65,ceiling,iron,Enum.Material.Metal,false)
    end
end
local function railing(parent, x1,z1,x2,z2,y)
    beam(parent,"Stone safety parapet",Vector3.new(x1,y+1.5,z1),Vector3.new(x2,y+1.5,z2),0.7,3,trim,cobble,true)
end
local function banner(parent,x,z,y)
    box(parent,"Royal crimson standard",x-2.8,x+2.8,z-0.08,z+0.08,y,y+10,red,Enum.Material.Fabric,false)
    for _, dx in {-2.6,2.6} do
        box(parent,"Standard gold border",x+dx-0.10,x+dx+0.10,z-0.11,z+0.11,y+0.2,y+9.8,gold,Enum.Material.Metal,false)
    end
    piece(parent,"Fractured diamond",CFrame.new(x,y+5,z+0.12)*CFrame.Angles(0,0,math.pi/4),Vector3.new(2.2,2.2,0.12),gold,Enum.Material.Metal,false)
    box(parent,"Standard rod",x-3.2,x+3.2,z-0.15,z+0.15,y+10,y+10.3,oak,Enum.Material.Wood,false)
end

local function foundation(castle)
    local f = folder(castle,"Load bearing royal undercroft foundation")
    -- Excavate the full footprint, not the adjacent moat or eastern ascent.
    local r = Region3.new(Vector3.new(-244,-4,-424),Vector3.new(-44,128,-264))
    workspace.Terrain:FillBlock(r.CFrame,r.Size,Enum.Material.Air)
    box(f,"Royal foundation bedrock plinth",-244,-44,-424,-264,-4,24,dark)
    box(f,"Underground flagstone floor",-232,-56,-412,-272,24,26,trim)
    for _, bounds in {{-244,-232,-424,-264},{-56,-44,-424,-264},{-232,-56,-424,-412},{-232,-56,-272,-264}} do
        box(f,"Massive retaining foundation",bounds[1],bounds[2],bounds[3],bounds[4],24,43,dark)
    end
    -- Roof slab covers the complete 200x160 footprint except the stair shaft.
    for _, bounds in {{-244,-204,-424,-264},{-160,-44,-424,-264},{-204,-160,-424,-318},{-204,-160,-304,-264}} do
        box(f,"Royal undercroft load bearing ceiling",bounds[1],bounds[2],bounds[3],bounds[4],43,45,dark)
        box(f,"Citadel flagstone terrace",bounds[1],bounds[2],bounds[3],bounds[4],45,46,trim)
    end
    -- A low stone edge at the platform drop. Gate opening faces the old bridge.
    railing(f,-243.65,-423.65,-44.35,-423.65,46)
    railing(f,-243.65,-423.65,-243.65,-264.35,46)
    railing(f,-243.65,-264.35,-44.35,-264.35,46)
    railing(f,-44.35,-423.65,-44.35,-312,46)
    railing(f,-44.35,-300,-44.35,-264.35,46)
    return f
end

local function tower(castle,cx,cz,sx,sz)
    local t = folder(castle,"Royal corner bastion "..tostring(cx).." "..tostring(cz))
    local function b(name,x1,x2,z1,z2,y1,y2,color,material: Enum.Material?,solid: boolean?)
        return box(t,name,cx+x1,cx+x2,cz+z1,cz+z2,y1,y2,color,material,solid)
    end
    -- 28x28 outer shell; the 24-stud internal chamber has a central stair shaft.
    local function face(axis,side,opening,doorSide)
        local function panel(a,c,y1,y2)
            if axis == "x" then
                local x = side*13
                b("Bastion stone wall",x-1,x+1,a,c,y1,y2,stone)
            else
                local z = side*13
                b("Bastion stone wall",a,c,z-1,z+1,y1,y2,stone)
            end
        end
        if opening then
            -- Ground doors offset toward the courtyard, never into solid curtain walls.
            local low = if doorSide > 0 then 5.3 else -11.7
            local high = if doorSide > 0 then 11.7 else -5.3
            panel(-14,low,46,56)
            panel(high,14,46,56)
            panel(-14,14,56,74)
            panel(-14,-4,74,84)
            panel(4,14,74,84)
            panel(-14,14,84,88)
        else
            -- Tall arrow slits on exterior faces at both upper levels.
            panel(-14,-1.1,46,88)
            panel(1.1,14,46,88)
            panel(-1.1,1.1,46,63)
            panel(-1.1,1.1,68,77)
            panel(-1.1,1.1,82,88)
        end
    end
    for _, side in {-1,1} do
        face("x",side,side==sx,sz)
        face("z",side,side==sz,sx)
    end
    for _, y in {60,74,88} do
        for _, r in {{-14,-7.6,-14,14},{7.6,14,-14,14},{-7.6,7.6,-14,-7.6},{-7.6,7.6,6.0,14}} do
            b("Bastion level flagstones",r[1],r[2],r[3],r[4],y-1,y,trim)
        end
        railing(t,cx-7.65,cz-7.6,cx-7.65,cz+6.0,y)
        railing(t,cx+7.65,cz-7.6,cx+7.65,cz+6.0,y)
        railing(t,cx-7.6,cz-7.6,cx+7.6,cz-7.6,y)
    end
    for _, base in {46,60,74} do
        for flight=1,2 do
            local x = if flight == 1 then -4 else 4
            local startZ = if flight == 1 then 6.0 else -3.1
            local direction = if flight == 1 then -1 else 1
            local riseBase = base+(flight-1)*7
            for i=1,14 do
                local top = riseBase+i*0.5
                local z = startZ+direction*(i-0.5)*0.65
                b("Bastion switchback stair tread",x-3.4,x+3.4,z-0.326,z+0.326,top-0.5,top,stone)
            end
            for _, edge in {-1,1} do
                local railX=cx+x+edge*3.2
                local a=Vector3.new(railX,riseBase+0.5+1.45,cz+startZ+direction*0.325)
                local c=Vector3.new(railX,riseBase+7+1.45,cz+startZ+direction*8.775)
                beam(t,"Oak stair handrail",a,c,0.25,0.3,oak,Enum.Material.Wood,true)
                for _, n in {1,5,9,14} do
                    local top=riseBase+n*0.5
                    local z=startZ+direction*(n-0.5)*0.65
                    b("Tread mounted oak post",x+edge*3.2-0.14,x+edge*3.2+0.14,z-0.14,z+0.14,top,top+1.55,oak,Enum.Material.Wood,true)
                end
            end
        end
        b("Bastion switchback landing",-7.6,7.6,-7.6,-3.1,base+6,base+7,trim)
        railing(t,cx-7.6,cz-7.3,cx+7.6,cz-7.3,base+7)
        railing(t,cx-7.35,cz-7.3,cx-7.35,cz-3.1,base+7)
        railing(t,cx+7.35,cz-7.3,cx+7.35,cz-3.1,base+7)
        lamp(t,cx-10.8,base+5,cz-8,16,-1.35,0)
        lamp(t,cx+10.8,base+11,cz+8,16,1.35,0)
    end
    -- Roof has perimeter battlements and a protected stair opening.
    railing(t,cx-7.6,cz+6.0,cx,cz+6.0,88)
    for _, side in {-1,1} do
        local edge=side*13
        b("Bastion roof parapet",-14,14,edge-1,edge+1,88,91,stone)
        b("Bastion roof parapet",edge-1,edge+1,-12,12,88,91,stone)
        for n=-10,10,5 do
            b("Bastion merlon",n-1.4,n+1.4,edge-1,edge+1,91,93,trim)
            b("Bastion merlon",edge-1,edge+1,n-1.4,n+1.4,91,93,trim)
        end
    end
    t:SetAttribute("RoyalTowerFloors",3)
end

local function curtains(castle)
    local f=folder(castle,"Royal curtain walls and connected ramparts")
    local function horizontal(z)
        box(f,"Royal curtain wall",-214,-74,z-5,z+5,46,74,stone)
        for _, edge in {-1,1} do
            box(f,"Continuous wallwalk parapet",-214,-74,z+edge*4.5-0.5,z+edge*4.5+0.5,74,77,trim)
            for x=-208,-80,8 do
                box(f,"Royal curtain merlon",x-1.8,x+1.8,z+edge*4.5-0.5,z+edge*4.5+0.5,77,79,stone)
            end
        end
    end
    local function vertical(x,z1,z2)
        box(f,"Royal curtain wall",x-5,x+5,z1,z2,46,74,stone)
        for _, edge in {-1,1} do
            box(f,"Continuous wallwalk parapet",x+edge*4.5-0.5,x+edge*4.5+0.5,z1,z2,74,77,trim)
            for z=z1+4,z2-4,8 do
                box(f,"Royal curtain merlon",x+edge*4.5-0.5,x+edge*4.5+0.5,z-1.8,z+1.8,77,79,stone)
            end
        end
    end
    horizontal(-408)
    horizontal(-280)
    vertical(-228,-394,-294)
    vertical(-60,-394,-350)
    vertical(-60,-296,-294)
    for _, x in {-228,-60} do
        for _, z in {-408,-280} do
            tower(castle,x,z,if x==-228 then 1 else -1,if z==-408 then 1 else -1)
        end
    end
end

local function gatehouse(castle)
    local g=folder(castle,"Defended eastern royal gatehouse")
    local function b(name,x1,x2,z1,z2,y1,y2,color,material: Enum.Material?,solid: boolean?)
        return box(g,name,x1,x2,z1,z2,y1,y2,color,material,solid)
    end
    -- Outer opening at Z=-306; offset inner portal at Z=-326.
    b("Gate outer north jamb",-47,-44,-350,-312,46,74,stone)
    b("Gate outer south jamb",-47,-44,-300,-296,46,74,stone)
    b("Gate outer lintel",-47,-44,-312,-300,59,74,stone)
    b("Gate inner north jamb",-86,-83,-350,-332,46,74,stone)
    b("Gate inner south jamb",-86,-83,-320,-296,46,74,stone)
    b("Gate inner lintel",-86,-83,-332,-320,59,74,stone)
    b("Gatehouse north wall",-83,-47,-350,-348,46,74,stone)
    b("Gatehouse south wall",-83,-47,-298,-296,46,74,stone)
    -- Two serviceable guardrooms, entrances from the bent passage.
    b("North guardroom partition",-83,-80,-348,-334,46,58,stone)
    b("North guardroom door jamb",-83,-80,-334,-332,46,58,stone)
    b("North guardroom south wall",-80,-78,-334,-332,46,58,stone)
    b("North guardroom south wall",-70,-47,-334,-332,46,58,stone)
    b("North guardroom door lintel",-78,-70,-334,-332,54,58,trim)
    b("East guardroom west wall",-65,-63,-332,-314,46,58,stone)
    b("East guardroom south jamb",-63,-58,-314,-312,46,58,stone)
    b("East guardroom south jamb",-50,-47,-314,-312,46,58,stone)
    b("East guardroom door lintel",-58,-50,-314,-312,54,58,trim)
    b("North guardroom supported ceiling",-83,-47,-348,-332,58,59,trim)
    b("East guardroom supported ceiling",-65,-47,-332,-312,58,59,trim)
    b("Guardroom oak bench",-79,-69,-347,-345,46,48,oak,Enum.Material.Wood,true)
    b("Guardroom weapon rack",-62,-60,-328,-318,46,51,oak,Enum.Material.Wood,true)
    for _, x in {-78,-52} do lamp(g,x,52,-299.3,18,0,1.4) end
    lamp(g,-75,52,-346.8,18,0,-1.3)
    lamp(g,-48.2,52,-324,18,1.3,0)
    lamp(g,-81.8,52,-319,18,-1.3,0)
    -- Raised portcullises: clear headroom, visual evidence of a guarded entrance.
    for _, gate in {{-45.3,-306},{-84.5,-326}} do
        for i=-5,5 do
            b("Raised iron portcullis bar",gate[1]-0.22,gate[1]+0.22,gate[2]+i-0.12,gate[2]+i+0.12,57,68,iron,Enum.Material.Metal,false)
        end
        b("Raised iron portcullis crossbar",gate[1]-0.25,gate[1]+0.25,gate[2]-5.5,gate[2]+5.5,59,59.3,iron,Enum.Material.Metal,false)
    end
    b("Gatehouse rampart deck",-86,-44,-350,-296,72,74,trim)
    railing(g,-85.6,-350,-85.6,-296,74)
    railing(g,-44.4,-350,-44.4,-296,74)
    for _, z in {-349.6,-296.4} do
        railing(g,-85.6,z,-65,z,74)
        railing(g,-55,z,-44.4,z,74)
    end
    for z=-344,-304,8 do
        b("Gatehouse battlement",-45.2,-44,z-1.5,z+1.5,77,79,stone)
    end
end

local function throneHall(castle)
    local h=folder(castle,"Grand roofed royal throne hall")
    local function b(name,x1,x2,z1,z2,y1,y2,color,material: Enum.Material?,solid: boolean?)
        return box(h,name,x1,x2,z1,z2,y1,y2,color,material,solid)
    end
    -- 100 x 56 footprint, 28-stud eaves, full pitched slate roof.
    local glassColors={Color3.fromRGB(91,138,167),Color3.fromRGB(137,91,158),Color3.fromRGB(213,172,91)}
    local function window(x1,x2,z1,z2,axis)
        local span=if axis=="x" then x2-x1 else z2-z1
        for i=1,3 do
            local a=(i-1)*span/3
            local c=i*span/3
            local glass
            if axis=="x" then
                glass=b("Tall royal stained window",x1+a+0.06,x1+c-0.06,z1,z2,54,70,glassColors[i],Enum.Material.Glass,true)
            else
                glass=b("Tall royal stained window",x1,x2,z1+a+0.06,z1+c-0.06,54,70,glassColors[i],Enum.Material.Glass,true)
            end
            glass.Transparency=0.32
        end
        b("Window carved sill",x1-0.25,x2+0.25,z1-0.25,z2+0.25,53.4,54,trim)
        b("Window carved lintel",x1-0.25,x2+0.25,z1-0.25,z2+0.25,70,70.6,trim)
    end
    -- Segmented side walls leave actual window openings, not painted-over masonry.
    for _, x in {-200,-102} do
        local cursor=-390
        for _, z in {-380,-362,-344} do
            b("Hall side pier",x-1,x+1,cursor,z-3.5,46,74,stone)
            b("Hall window lower wall",x-1,x+1,z-3.5,z+3.5,46,54,stone)
            b("Hall window upper wall",x-1,x+1,z-3.5,z+3.5,70,74,stone)
            window(x-0.22,x+0.22,z-3.5,z+3.5,"z")
            cursor=z+3.5
        end
        b("Hall side pier",x-1,x+1,cursor,-334,46,74,stone)
    end
    -- North wall: three tall windows above the throne, central opening in south.
    local cursor=-199
    for _, x in {-181,-151,-121} do
        b("Throne end wall",cursor,x-5,-390,-388,46,74,stone)
        b("Throne window lower wall",x-5,x+5,-390,-388,46,54,stone)
        b("Throne window upper wall",x-5,x+5,-390,-388,70,74,stone)
        window(x-5,x+5,-389.2,-388.8,"x")
        cursor=x+5
    end
    b("Throne end wall",cursor,-103,-390,-388,46,74,stone)
    b("Hall entrance west wall",-199,-158,-336,-334,46,74,stone)
    b("Hall entrance east wall",-144,-103,-336,-334,46,74,stone)
    b("Grand entrance lintel",-158,-144,-336,-334,62,74,trim)
    -- Stone columns and visible timber trusses support the roof.
    for _, z in {-380,-368,-356,-344} do
        for _, x in {-183,-119} do
            b("Great hall column plinth",x-2,x+2,z-2,z+2,46,47,trim)
            b("Great hall column",x-1.45,x+1.45,z-1.45,z+1.45,47,72,stone)
            b("Great hall column capital",x-2,x+2,z-2,z+2,72,73,trim)
            lamp(h,x,54,z+2.15,24,0,-0.85)
        end
        b("Supported oak roof tie beam",-199,-103,z-0.6,z+0.6,72.5,74,oak,Enum.Material.Wood,true)
        for _, side in {-1,1} do
            beam(h,"Oak principal roof rafter",Vector3.new(-151+side*49,74,z),Vector3.new(-151,90,z),1.2,1.2,oak,Enum.Material.Wood,true)
        end
    end
    local angle=math.atan(16/50)
    local length=math.sqrt(50^2+16^2)
    for _, side in {-1,1} do
        piece(h,"Complete pitched slate roof",CFrame.new(-151+side*25,82,-362)*CFrame.Angles(0,0,-side*angle),
            Vector3.new(length+2,1.8,59),dark,Enum.Material.Slate,true)
    end
    b("Slate ridge coping",-152,-150,-391.5,-332.5,90,91.2,trim,Enum.Material.Slate,true)
    -- Stepped gable fill closes both roof ends; every band meets the sloping roof.
    for _, z in {-389,-335} do
        for i=0,15 do
            local half=50*(1-i/16)
            b("Solid gable masonry",-151-half,-151+half,z-1,z+1,74+i,75+i,stone)
        end
    end
    -- Wide crimson runner, gold borders and a grand elevated throne dais.
    b("Grand crimson carpet",-159,-143,-378,-337,46.01,46.07,red,Enum.Material.Fabric,false)
    for _, x in {-158.65,-143.35} do
        b("Carpet gold border",x-0.15,x+0.15,-377.8,-337.2,46.07,46.12,gold,Enum.Material.Fabric,false)
    end
    for i=1,3 do
        b("Throne dais step",-163,-139,-378-i*1.2,-378-(i-1)*1.2,46,46+i*0.5,trim)
    end
    b("Royal throne dais",-165,-137,-387,-381.6,46,47.5,trim)
    b("Throne pedestal",-155,-147,-386,-382.2,47.5,48.5,dark)
    b("Royal throne seat",-154,-148,-385.8,-382.7,48.5,50,red,Enum.Material.Fabric,true)
    b("High carved throne back",-154.4,-147.6,-386,-385.1,49,57,gold,Enum.Material.Metal,true)
    b("Throne back crimson upholstery",-153.6,-148.4,-385.1,-384.8,50,56,red,Enum.Material.Fabric,false)
    for _, x in {-154.6,-147.4} do
        b("Royal throne armrest",x-0.55,x+0.55,-385.5,-382.5,49.6,51.4,gold,Enum.Material.Metal,true)
    end
    for _, x in {-190,-171,-131,-112} do banner(h,x,-387.7,56) end
    for _, x in {-180,-122} do lamp(h,x,58,-387,24,0,-1.1) end
    h:SetAttribute("ThroneHallRoofed",true)
end

local function underground(castle)
    local d=folder(castle,"Expanded royal prison and ancestral undercroft")
    local function b(name,x1,x2,z1,z2,y1,y2,color,material: Enum.Material?,solid: boolean?)
        return box(d,name,x1,x2,z1,z2,y1,y2,color,material,solid)
    end
    -- 20-stud descent across the courtyard, not through the southern curtain wall.
    -- Shaft X=-204..-160, Z=-318..-304. Enter at the east; exit below to the west.
    for i=1,39 do
        local x=-160-(i-0.5)
        local top=46-i*0.5
        b("Undercroft broad stone stair",x-0.5,x+0.5,-318,-304,26,top,stone)
    end
    railing(d,-204,-318.3,-160,-318.3,46)
    railing(d,-204,-303.7,-160,-303.7,46)
    railing(d,-204.3,-318.3,-204.3,-303.7,46)
    for _, z in {-317.3,-304.7} do
        beam(d,"Undercroft stair oak rail",Vector3.new(-160.5,47,z),Vector3.new(-198.5,28,z),0.35,0.35,oak,Enum.Material.Wood,true)
        for _, n in {1,9,17,25,33,39} do
            local top=46-n*0.5
            local x=-160-(n-0.5)
            b("Undercroft rail support",x-0.16,x+0.16,z-0.16,z+0.16,top,top+1.4,oak,Enum.Material.Wood,true)
        end
    end
    -- Load-bearing columns sit outside the principal 14+ stud corridors.
    for _, x in {-179,-123} do
        for _, z in {-397,-377,-357,-337,-297} do
            b("Undercroft pier plinth",x-2.5,x+2.5,z-2.5,z+2.5,26,27,trim)
            b("Undercroft load bearing pier",x-1.8,x+1.8,z-1.8,z+1.8,27,41,stone)
            b("Undercroft pier capital",x-2.5,x+2.5,z-2.5,z+2.5,41,43,trim)
            lamp(d,x,34,z+2.8,23,0,-1.1)
        end
    end
    -- Wide central nave with overhead stone ribs spanning between piers.
    for _, z in {-397,-377,-357,-337,-297} do
        for i=0,15 do
            local a=math.pi*i/16
            local c=math.pi*(i+1)/16
            local p=Vector3.new(-151+28*math.cos(a),39+3.6*math.sin(a),z)
            local q=Vector3.new(-151+28*math.cos(c),39+3.6*math.sin(c),z)
            beam(d,"Shallow masonry vault rib",p,q,1.5,1.1,trim,cobble,true)
        end
    end
    -- Prison: six open cells along the west wall; wide patrol aisle inside.
    b("Prison east north wall",-206,-204,-394,-374,26,43,stone)
    b("Prison east south wall",-206,-204,-358,-338,26,43,stone)
    b("Prison entrance lintel",-206,-204,-374,-358,38,43,trim)
    b("Prison north wall",-232,-206,-394,-392,26,43,stone)
    b("Prison south wall",-232,-206,-340,-338,26,43,stone)
    for i=0,5 do
        local z=-391+i*8.3
        b("Prison cell dividing wall",-232,-222,z,z+0.7,26,41,stone)
        for _, dz in {1.6,2.7,6.8,7.8} do
            b("Ancient iron cell bar",-222.1,-221.8,z+dz-0.12,z+dz+0.12,26,39,iron,Enum.Material.Metal,true)
        end
        b("Cell iron crossbar",-222.15,-221.75,z+0.7,z+8.2,38.5,39,iron,Enum.Material.Metal,true)
        b("Cell sleeping ledge",-231,-226,z+1.2,z+5.6,26,27.6,trim)
    end
    lamp(d,-207,34,-366,22,nil,nil,43)
    -- Royal crypt: large central chamber with open doorway and six tombs.
    b("Crypt west north partition",-116,-114,-404,-378,26,43,stone)
    b("Crypt west south partition",-116,-114,-362,-344,26,43,stone)
    b("Crypt arched entrance lintel",-116,-114,-378,-362,38,43,trim)
    b("Crypt north wall",-114,-56,-404,-402,26,43,stone)
    b("Crypt south wall",-114,-56,-346,-344,26,43,stone)
    for _, x in {-106,-67} do
        for _, z in {-392,-374,-356} do
            b("Royal sarcophagus plinth",x-3.4,x+3.4,z-4.3,z+4.3,26,26.7,trim)
            b("Royal stone sarcophagus",x-2.8,x+2.8,z-3.8,z+3.8,26.7,29.3,stone)
            b("Carved sarcophagus lid",x-3,x+3,z-4,z+4,29.3,29.9,trim)
            piece(d,"Royal burial seal",CFrame.new(x,29.96,z)*CFrame.Angles(0,math.pi/4,0),Vector3.new(1.4,0.12,1.4),gold,Enum.Material.Metal,false)
            lamp(d,x,34,z+5,18,nil,nil,43)
        end
    end
    -- Open service hall and storage at the far south, away from the stairs.
    for i=0,3 do
        local x=-106+i*12
        b("Undercroft storage chest",x-2,x+2,-285,-281,26,28.3,oak,Enum.Material.WoodPlanks,true)
    end
    d:SetAttribute("UndercroftFloor",26)
    d:SetAttribute("UndercroftClearHeight",17)
end

local function courtyard(castle)
    local c=folder(castle,"Royal court furnishings and wayfinding")
    -- Low memorial off the processional aisle; clear all major walking routes.
    box(c,"Royal court memorial plinth",-137,-125,-305,-297,46,46.5,trim)
    box(c,"Royal court memorial pedestal",-134,-128,-303,-299,46.5,48,stone)
    box(c,"Weathered memorial obelisk",-132.3,-129.7,-302.4,-299.6,48,54,trim)
    piece(c,"Memorial fractured diamond",CFrame.new(-131,54.8,-301)*CFrame.Angles(0,0,math.pi/4),Vector3.new(1.5,1.5,0.65),gold,Enum.Material.Metal,false)
    for _, x in {-172,-115} do
        box(c,"Stone courtyard bench",x-3,x+3,-289,-287,46,47.2,trim)
        lamp(c,x,51,-286.2,18,0,1.3)
    end
end

function Royal.audit(root,castle)
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={castle}
    ray.RespectCanCollide=true
    local terrainRay=RaycastParams.new()
    terrainRay.FilterType=Enum.RaycastFilterType.Include
    terrainRay.FilterDescendantsInstances={workspace.Terrain}
    terrainRay.IgnoreWater=true
    local overlaps=OverlapParams.new()
    overlaps.FilterType=Enum.RaycastFilterType.Include
    overlaps.FilterDescendantsInstances={root}
    local samples,issues=0,0
    local function sample(x,y,z,depth: number?,stepX: boolean?)
        samples+=1
        local at=Vector3.new(x,y,z)
        local hit=workspace:Raycast(at+Vector3.new(0,0.4,0),Vector3.new(0,-0.8,0),ray)
        local rock=workspace:Raycast(at+Vector3.new(0,6,0),Vector3.new(0,-5.8,0),terrainRay)
        local ok=hit~=nil and math.abs(hit.Position.Y-y)<0.15 and not rock
        for _, obj in workspace:GetPartBoundsInBox(CFrame.new(x,y+3.4,z),Vector3.new(if stepX then depth or 0.3 else 3.8,5.8,if stepX then 3.8 else depth or 3.8),overlaps) do
            if obj.CanCollide then ok=false; break end
        end
        if not ok then
            issues+=1
            if issues<=16 then warn("[Origins18.2.10] Route obstruction",x,y,z) end
        end
    end
    for x=-42,-74,-4 do sample(x,46,-306) end
    for z=-306,-326,-4 do sample(-74,46,z) end
    for x=-74,-151,-4 do sample(x,46,-326) end
    for z=-326,-374,-4 do sample(-151,46,z) end
    sample(-156,46,-311)
    for i=1,39 do sample(-160-(i-0.5),46-i*0.5,-311,0.3,true) end
    sample(-202,26,-311)
    for z=-311,-327,-4 do sample(-202,26,z) end
    for x=-202,-154,4 do sample(x,26,-327) end
    for z=-324,-396,-4 do sample(-151,26,z) end
    for x=-216,-88,4 do sample(x,26,-366) end
    for _, z in {-408,-280} do
        for x=-210,-78,6 do sample(x,74,z) end
    end
    for z=-392,-296,6 do sample(-228,74,z) end
    for z=-392,-296,6 do sample(-60,74,z) end
    sample(-74,46,-333)
    sample(-74,46,-341)
    sample(-54,46,-313)
    sample(-54,46,-321)
    for _, cx in {-228,-60} do
        for _, cz in {-408,-280} do
            for _, base in {46,60,74} do
                sample(cx-4,base,cz+8.5)
                for i=1,14 do
                    sample(cx-4,base+i*0.5,cz+6-(i-0.5)*0.65,0.25)
                    sample(cx+4,base+7+i*0.5,cz-3.1+(i-0.5)*0.65,0.25)
                end
                sample(cx,base+7,cz-5.3,2.6)
                sample(cx+4,base+14,cz+8.5)
            end
            for _, side in {-1,1} do
                sample(cx+side*10,74,cz-9.7)
                sample(cx+side*10,74,cz)
            end
        end
    end
    for _, z in {-381,-369,-357,-345} do
        samples+=1
        local roof=workspace:Raycast(Vector3.new(-151,64,z),Vector3.new(0,34,0),ray)
        if not roof then
            issues+=1
            warn("[Origins18.2.10] Missing throne hall roof",z)
        end
    end
    root:SetAttribute("RoyalStrongholdSamples",samples)
    root:SetAttribute("RoyalStrongholdObstructions",issues)
    local report=string.format("[Origins18.2.10] Royal stronghold routes: %d/%d clear",samples-issues,samples)
    if issues==0 then print(report) else warn(report) end
end

function Royal.build(castle)
    foundation(castle)
    underground(castle)
    curtains(castle)
    gatehouse(castle)
    throneHall(castle)
    courtyard(castle)
    castle:SetAttribute("RoyalFootprintWidth",200)
    castle:SetAttribute("RoyalFootprintDepth",160)
    castle:SetAttribute("RoyalTowerCount",4)
    castle:SetAttribute("RoyalStrongholdRevision","18.2.10")
end
return Royal
'''

MOUNTAIN = r'''
-- [Origins18.2.5.1] A mountain-backed citadel: all new terrain stays outside
-- X=-244..-44, Z=-424..-264 and outside the existing moat/approach.
local function buildRoyalMountainRunoff(root, kingdom)
    local terrain = workspace.Terrain
    local landscape = folder(kingdom, "Royal mountain shoulders and drainage")
    local function sculpt(x1, x2, z1, z2, north)
        local region = Region3.new(Vector3.new(x1, 0, z1), Vector3.new(x2, 128, z2))
        local mats, density = terrain:ReadVoxels(region, 4)
        local columns = 0
        for ix = 1, (x2 - x1) / 4 do
            local x = x1 + (ix - 0.5) * 4
            for iz = 1, (z2 - z1) / 4 do
                local z = z1 + (iz - 0.5) * 4
                -- Smooth irregular profiles. Near the foundation the top remains
                -- below Y=46; tall peaks are set back from future ramparts.
                local away = if north then -424 - z else -244 - x
                local width = if north then 64 else 80
                local along = if north
                    then math.clamp(math.min(x - x1, x2 - x) / 24, 0, 1)
                    else math.clamp((z2 - z) / 28, 0, 1)
                local peak = if north then 104 else 76
                local profile = 30 + (peak - 30) * math.sin(math.pi * math.clamp(away / width, 0, 1)) ^ 1.25
                local edge = math.clamp((width - away) / 20, 0, 1)
                local coarse = math.noise(x * 0.037, z * 0.037, 19.7) * 22
                local rough = math.noise(x * 0.11, z * 0.11, 6.3) * 9
                local height = math.clamp((profile + coarse + rough) * along * edge, 0, 116)
                if away < 12 then height = math.min(height, 30 + away * 0.7) end
                local soil = math.noise(x * 0.075, z * 0.075, 41.2)
                local changed = false
                for iy = 1, 32 do
                    local y = (iy - 1) * 4
                    local fill = math.clamp((height - y) / 4, 0, 1)
                    -- Additive: do not erase existing ridge rock or water.
                    if fill > density[ix][iy][iz] and mats[ix][iy][iz] ~= Enum.Material.Water then
                        density[ix][iy][iz] = fill
                        mats[ix][iy][iz] = if y >= height - 8 and height < 64 and soil > -0.18
                            then (if soil > 0.2 and height < 28 then Enum.Material.Grass else Enum.Material.Ground)
                            else Enum.Material.Rock
                        changed = true
                    end
                end
                if changed then columns += 1 end
            end
        end
        terrain:WriteVoxels(region, 4, mats, density)
        return columns
    end
    -- Adjacent, nonoverlapping four-stud aligned terrain volumes. The west
    -- shoulder fades out before the northern moat. No terrain is added east.
    local northColumns = sculpt(-324, -44, -488, -424, true)
    local westColumns = sculpt(-324, -244, -424, -264, false)
    -- Batter the exposed southern foundation face, without occupying the moat
    -- (nearest trench begins at Z=-256) or changing the top walking surface.
    for x = -234, -162, 18 do
        masonry(landscape, "Mountain retaining buttress base", x, 7, -262, 6, 22, 4, dark)
        masonry(landscape, "Mountain retaining buttress middle", x, 22, -263, 5, 12, 3, stone)
        masonry(landscape, "Mountain retaining buttress cap", x, 30, -263.5, 4, 4, 2, trim)
    end

    -- Wet channels remain native Terrain water. Visual foam uses local particle
    -- simulation, no per-frame server loops or collision/current forces.
    local flow = folder(landscape, "Mountain-fed moat surface flow")
    local waterRay = RaycastParams.new()
    waterRay.FilterType = Enum.RaycastFilterType.Include
    waterRay.FilterDescendantsInstances = { terrain }
    waterRay.IgnoreWater = false
    local function waterAt(x, z)
        local hit = workspace:Raycast(Vector3.new(x, 20, z), Vector3.new(0, -36, 0), waterRay)
        if hit and hit.Material == Enum.Material.Water then return hit.Position.Y end
        return nil
    end
    local function emitterAt(name, at, direction, speed, rate, size)
        local anchor = part(flow, name, CFrame.lookAt(at, at + direction), Vector3.new(0.2, 0.2, 0.2),
            Color3.fromRGB(208, 237, 229), Enum.Material.SmoothPlastic, false)
        anchor.Transparency = 1
        anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = false, false, false
        anchor.CastShadow = false
        local attachment = Instance.new("Attachment")
        attachment.Parent = anchor
        local foam = Instance.new("ParticleEmitter")
        foam.Name = "Directional runoff foam"
        foam.Texture = "rbxasset://textures/particles/smoke_main.dds"
        foam.EmissionDirection = Enum.NormalId.Front
        foam.Speed = NumberRange.new(speed * 0.85, speed * 1.15)
        foam.Lifetime = NumberRange.new(1.15, 1.8)
        foam.Rate = rate
        foam.SpreadAngle = Vector2.new(7, 7)
        foam.LightEmission = 0.35
        foam.LightInfluence = 0.45
        foam.Color = ColorSequence.new(Color3.fromRGB(207, 234, 228), Color3.fromRGB(154, 197, 195))
        foam.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, size * 0.65),
            NumberSequenceKeypoint.new(0.55, size), NumberSequenceKeypoint.new(1, size * 1.35)})
        foam.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.18, 0.35), NumberSequenceKeypoint.new(0.72, 0.58),
            NumberSequenceKeypoint.new(1, 1)})
        foam.Parent = attachment
        return foam
    end
    local stations, skipped = 0, 0
    local function current(x, z, dx, dz)
        local y = waterAt(x, z)
        -- Keep particles inside the actual wet channel, even near a bend or
        -- a terrain obstruction. Check the downstream end of the short trail.
        local nextY = waterAt(x + dx * 9, z + dz * 9)
        if not y or not nextY or math.abs(y - nextY) > 0.8 then
            skipped += 1
            return
        end
        emitterAt("Moat current marker", Vector3.new(x, y + 0.28, z), Vector3.new(dx, 0, dz), 4.5, 5, 1.6)
        stations += 1
    end
    -- Both mountain-side feeds flow south. Use the actual narrower west reach
    -- and offset gate bulges, not an imaginary straight line through the banks.
    for z = -224, -112, 28 do current(-212, z, 0, 1) end
    for z = -72, -44, 14 do current(-196, z, 0, 1) end
    for z = -8, 20, 14 do current(-230, z, 0, 1) end
    for z = -224, -56, 28 do current(212, z, 0, 1) end
    for z = -8, 20, 14 do current(230, z, 0, 1) end
    for _, x in { -212, 212 } do
        for z = 68, 264, 28 do current(x, z, 0, 1) end
    end
    -- The southern arms converge toward two drainage outlets, away from the
    -- southern drawbridge and maintenance stair landings.
    for x = -208, -166, 14 do current(x, 280, 1, 0) end
    for x = -124, -54, 14 do current(x, 280, -1, 0) end
    for x = 208, 166, -14 do current(x, 280, -1, 0) end
    for x = 124, 54, -14 do current(x, 280, 1, 0) end
    -- Stone-bank inlets: visible short cascades fall from grade into the
    -- wet channel. Their sheets and spray are decorative, not solid geometry.
    local falls = 0
    for _, side in { -1, 1 } do
        local x, z = side * 212, -224
        local y = waterAt(x, z)
        if y then
            -- Outer bank at |X|=228. Slope the sheet inward from the lip.
            local lip = Vector3.new(side * 226.9, -0.35, z)
            local foot = Vector3.new(side * 219, y + 0.12, z)
            local direction = (foot - lip).Unit
            local sheet = part(flow, "Cascading mountain runoff", CFrame.lookAt((lip + foot) / 2, foot),
                Vector3.new(3.2, 0.12, (foot - lip).Magnitude), Color3.fromRGB(91, 165, 173), Enum.Material.Glass, false)
            sheet.Transparency = 0.28
            sheet.CanCollide, sheet.CanTouch, sheet.CanQuery = false, false, false
            sheet.CastShadow = false
            emitterAt("Mountain sluice spray", lip, direction, 6, 10, 1.5)
            emitterAt("Cascade impact foam", foot + Vector3.new(0, 0.2, 0), Vector3.new(0, 0, 1), 3.1, 11, 2.0)
            falls += 1
        end
    end
    -- Outlet grilles sit on the inner face of the southern retaining bank.
    -- They imply subsurface drainage; no unverified excavation beyond the moat.
    local outlets = 0
    for _, x in { -148, 148 } do
        local y = waterAt(x, 291)
        if y then
            local grate = block(flow, "Recessed runoff outlet", x, y - 0.9, 294.62, 5.6, 2.6, 0.18, dark, Enum.Material.Slate, false)
            grate.CanQuery, grate.CanTouch = false, false
            for i = -2, 2 do
                local bar = block(flow, "Outlet iron grille", x + i * 0.94, y - 0.9, 294.48, 0.17, 2.6, 0.14, iron, Enum.Material.Metal, false)
                bar.CanQuery, bar.CanTouch = false, false
            end
            emitterAt("Outlet surface current", Vector3.new(x, y + 0.25, 286), Vector3.new(0, 0, 1), 3.5, 7, 1.8)
            outlets += 1
        end
    end
    landscape:SetAttribute("MountainRunoffRevision", "18.2.5.1")
    root:SetAttribute("RoyalMountainColumns", northColumns + westColumns)
    root:SetAttribute("MoatFlowStations", stations)
    root:SetAttribute("MoatRunoffCascades", falls)
    root:SetAttribute("MoatDrainOutlets", outlets)
    local report = string.format("[Origins18.2.5.1] Mountain columns=%d flowStations=%d skipped=%d cascades=%d outlets=%d",
        northColumns + westColumns, stations, skipped, falls, outlets)
    if northColumns > 0 and westColumns > 0 and stations > 0 and falls == 2 and outlets == 2 then
        print(report)
    else
        warn(report)
    end
end

'''
DOC = '''\n\n## Update 18.2.10 — Royal Mountain Stronghold (18.2.5.1–18.2.10)\n\nReplaces the temporary 18.2.5 castle geometry with a single coordinated 200 × 160-stud citadel at Y=46. The existing eastern grand ascent, outer fortress, connected moat footprint, Church of Origins and remote Sylvaris are retained. Mountain shoulders are sculpted outside the north and west terrace boundaries; the wet moat clears protruding terrain and has directional foam, decorative cascades and implied drainage outlets, not physical current. Four 28 × 28-stud hollow bastions contain three levels at Y=46/60/74 and roof lookouts at Y=88, joined by 10-stud-wide curtain decks at Y=74 (clear walking width approximately eight studs). Offset ground doors avoid the solid curtain walls. The 42 × 54-stud defended gatehouse has a bent passage, two guardrooms, raised decorative portcullises and connected battlements. The 100 × 56-stud throne hall has a complete pitched roof, supported timber trusses, stained windows, crimson runner and throne dais. The 176 × 140-stud undercroft has a floor at Y=26, ceiling at Y=43, a 14-stud-wide staircase from the courtyard, structural piers, six open cells and six ancestral tombs. Existing encounter profiles and rewards are retained, spawn coordinates are updated and a second royal guard protects the inner approach. The old citadel room, environmental and expansion audits are replaced with a combined route/roof audit; the existing ascent audit remains. No new boss, loot system, quests or save schema changes. Actual Studio traversal and combat testing is required before accepting the geometry.\n'''


def replace_one(s, old, new):
    if s.count(old) != 1:
        raise ValueError(f'Expected exactly one anchor ({s.count(old)} found): {old[:100]}')
    return s.replace(old, new, 1)


def cut(s, start, end, replacement=''):
    if s.count(start) != 1 or s.count(end) != 1:
        raise ValueError(f'Unexpected source range: {start[:80]} / {end[:80]}')
    a=s.index(start); b=s.index(end,a+len(start))
    return s[:a]+replacement+s[b:]


def transform(s):
    if '[Origins18.2.10]' in s or 'RoyalStronghold.build(castle)' in s:
        raise ValueError('18.2.10 already installed. No changes made.')
    if '[Origins18.2.5]' not in s or '[Origins18.2.3]' not in s:
        raise ValueError('Requires the fixed 18.2.5 checkpoint. No changes made.')
    has_mountain='local function buildRoyalMountainRunoff(' in s
    s=replace_one(s,'local Scenery = require(script.Parent.Scenery)',
        'local Scenery = require(script.Parent.Scenery)\nlocal RoyalStronghold = require(script.Parent.RoyalStronghold)')
    s=cut(s,'-- [Origins17.10] Build within the verified 17.9 terrace;', 'local function citadel(root, parent)')
    # Keep the existing two-flight grand ascent. Remove the old small castle,
    # dungeon, terrace extension slabs and their obsolete inner parapets.
    s=cut(s,'-- Continuous load-bearing stone terrace. Flat stone surface is Y=46.',
        '-- Only decorative landscape trees within the new reserved footprints.',
        '-- [Origins18.2.10] Build the complete new fortress and undercroft.\n\tRoyalStronghold.build(castle)\n\t')
    s=replace_one(s,'box("Royal ascent upper approach", -52, -27, -311, -299, 44, 46, trim)',
        'box("Royal ascent upper approach", -44, -27, -311, -299, 44, 46, trim)')
    a=s.index('local function auditCitadel('); b=s.index('local function market(',a)
    audit=s[a:b]
    audit,n=re.subn(r'\n\tfor x = -130, -54, 4 do\s*sample\(x, 46, -306, 3\.8\)\s*end','',audit)
    if n!=1: raise ValueError('Old castle-specific ascent audit route not found.')
    s=s[:a]+audit+s[b:]
    s=cut(s,'-- [Origins17.12] Architectural atmosphere only.', '-- [Origins18.1] Register ordinary enemies')
    end='-- [Origins18.2.5.1] A mountain-backed citadel:' if has_mountain else 'function Kingdom.build(world)'
    s=cut(s,'-- [Origins18.2.5] Sample the real bridge/bypass/courtyard surface after building.',end)
    # The existing MonsterService recognises these names, uses the same profiles
    # and rewards, and permits movement on the two existing floor part names.
    s=replace_one(s,'{ kind = "Fallen Royal Guard", x = -74, y = 46, z = -306 },',
        '{ kind = "Fallen Royal Guard", x = -74, y = 46, z = -306 },\n\t\t{ kind = "Fallen Royal Guard", x = -98, y = 46, z = -326 },')
    s=replace_one(s,'{ kind = "Throne Hall Revenant", x = -98, y = 46, z = -306 },',
        '{ kind = "Throne Hall Revenant", x = -151, y = 46, z = -360 },')
    s=replace_one(s,'{ kind = "Dungeon Gaoler", x = -119, y = 35, z = -307 },',
        '{ kind = "Dungeon Gaoler", x = -214, y = 26, z = -366 },')
    s=replace_one(s,'{ kind = "Crypt Watcher", x = -101, y = 35, z = -307 },',
        '{ kind = "Crypt Watcher", x = -88, y = 26, z = -368 },')
    # Remove only calls to the retired audits/decorators, not outer defenses.
    s=replace_one(s,'\tdetailCitadelEnvironment(root, group)\n','')
    s=replace_one(s,'\tauditRoyalExpansion(root, group)\n','')
    if not has_mountain:
        s,n=re.subn(r'if\s+z\s*<\s*-240\s+then\s+128\s+else\s+4(?=\s*,\s*Enum\.Material\.Air)',
            'if z < -240 then 128 else 16',s)
        if n!=1: raise ValueError('Wet moat excavation anchor not found.')
        s=replace_one(s,'function Kingdom.build(world)',MOUNTAIN+'\nfunction Kingdom.build(world)')
        s=replace_one(s,'\tauditCitadel(root, group)\n','\tbuildRoyalMountainRunoff(root, group)\n\tauditCitadel(root, group)\n')
    s=replace_one(s,'\tregisterCitadelEncounters(world, group)\n',
        '\tRoyalStronghold.audit(root, assert(group:FindFirstChild("Accessible royal citadel")))\n\tregisterCitadelEncounters(world, group)\n')
    for old in ('buildCitadelInteriors(', 'buildCitadelUnderground(', 'detailCitadelEnvironment(', 'auditRoyalExpansion('):
        if old in s: raise ValueError('Retired generator still present: '+old)
    return s


def geometry_check():
    def cells(r):
        return {(x,z) for x in range(r[0],r[1]) for z in range(r[2],r[3])}
    footprint=(-244,-44,-424,-264)
    shaft=(-204,-160,-318,-304)
    cap=((-244,-204,-424,-264),(-160,-44,-424,-264),(-204,-160,-424,-318),(-204,-160,-304,-264))
    area=set()
    for r in cap:
        c=cells(r); assert not area&c; area|=c
    assert area|cells(shaft)==cells(footprint) and not area&cells(shaft)
    assert len(area)==32000-616
    def overlap(a,b): return a[0]<b[1] and a[1]>b[0] and a[2]<b[3] and a[3]>b[2]
    towers=[(x-14,x+14,z-14,z+14) for x in (-228,-60) for z in (-408,-280)]
    hall=(-201,-101,-390,-334); gate=(-86,-44,-350,-296)
    for i,r in enumerate(towers):
        assert cells(r)<=cells(footprint)
        assert all(not overlap(r,k) for k in towers[i+1:]+[hall,gate,shaft])
    assert not overlap(hall,gate) and not overlap(hall,shaft) and not overlap(gate,shaft)
    # Gatehouse bend and entrance are clear of the two guardroom partitions.
    gates=[(-47,-44,-350,-312),(-47,-44,-300,-296),(-86,-83,-350,-332),(-86,-83,-320,-296),(-65,-63,-332,-314),(-83,-47,-298,-296),(-83,-47,-350,-348),(-80,-78,-334,-332),(-70,-47,-334,-332)]
    route=[(x,-306) for x in range(-44,-75,-1)]+[(-74,z) for z in range(-306,-327,-1)]+[(x,-326) for x in range(-74,-100,-1)]
    assert all(not overlap((x-1.9,x+1.9,z-1.9,z+1.9),r) for x,z in route for r in gates)
    assert abs(14*.65-9.1)<1e-6 and 14*.5*2==14
    assert 12-7.6-.35>=4 and 7.6-3.1-.35>=4
    assert 46-40*.5==26 and 43-26==17
    mountains=[(-324,-44,-488,-424),(-324,-244,-424,-264)]
    moat=[(-228,-196,-256,-92),(-228,-40,-256,-240),(-40,-24,-284,-248),(-24,24,-296,-268)]
    assert all(not overlap(m, r) for m in mountains for r in [footprint,*moat,(-40,16,-368,-299)])
    assert -260 < -256
    return len(area), len(route)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run',action='store_true',help='Format, compile and lint candidate files without modifying source.')
    args=parser.parse_args()
    root=Path.cwd().resolve()
    if not (root/'.git').exists() or not all((root/p).is_file() for p in (M,D,Path('scripts/check.py'))):
        sys.exit(r'Run from C:\RiftHarvest. No files changed.')
    if (root/R).exists(): sys.exit('RoyalStronghold.luau already exists. Refusing to overwrite it.')
    try:
        area,points=geometry_check()
        source=transform((root/M).read_text(encoding='utf-8'))
    except (ValueError,AssertionError) as e:
        sys.exit(f'Cannot prepare update: {e}')
    print(f'PASS: {area} square-stud deck + 616-stud stair opening; {points} gate-route points; tower, mountain and moat footprint checks.',flush=True)
    def tool(name): return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt,compile_luau,lint=map(tool,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compile_luau,lint)):
        sys.exit('Missing local validation tools. No source changed.')
    candidates={M:source,R:ROYAL}
    def config_for(p):
        for parent in [(root/p).parent,*((root/p).parent.parents)]:
            for name in ('stylua.toml','.stylua.toml'):
                cfg=parent/name
                if cfg.is_file(): return ['--config-path',str(cfg)]
            if parent==root: break
        return []
    def format_checked(path,extra):
        for _ in range(2): subprocess.run([str(fmt),*extra,str(path)],cwd=root,check=True)
        subprocess.run([str(fmt),*extra,'--check',str(path)],cwd=root,check=True)
    with tempfile.TemporaryDirectory(prefix='riftharvest-18210-') as tmp:
        for p,value in candidates.items():
            temp=Path(tmp)/p.name
            temp.write_text(value,encoding='utf-8',newline='\n')
            format_checked(temp,config_for(p))
            subprocess.run([str(compile_luau),'--null',str(temp)],cwd=root,check=True)
            subprocess.run([str(lint),str(temp)],cwd=root,check=True)
    print('PASS: candidate StyLua, Luau compilation and Selene.',flush=True)
    if args.dry_run:
        print('Would update:',M,D,'\nWould create:',R)
        print('Dry run complete; source unchanged. Full project checks run during installation.')
        return
    backup=root/'.git'/'riftharvest-patch-backups'/('royal-stronghold-18210-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in (M,D):
        (backup/p).parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(root/p,backup/p)
    try:
        for p,value in candidates.items():
            (root/p).write_text(value,encoding='utf-8',newline='\n')
            format_checked(root/p,[])
        with (root/D).open('a',encoding='utf-8',newline='\n') as out: out.write(DOC)
        subprocess.run([sys.executable,'scripts/check.py'],cwd=root,check=True)
    except BaseException:
        for p in (M,D): shutil.copy2(backup/p,root/p)
        (root/R).unlink(missing_ok=True)
        print('Installation failed; original source and documentation restored. Rebuild only after a successful install.',file=sys.stderr,flush=True)
        raise
    print('SUCCESS: Update 18.2.10 installed. Backup:',backup)
    print('PASS: full project checks. Verify the Studio route audit and gameplay before committing.')


if __name__=='__main__': main()
