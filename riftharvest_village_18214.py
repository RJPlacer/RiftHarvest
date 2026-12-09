#!/usr/bin/env python3
"""RiftHarvest 18.2.11-14. Run from repo root. Dry run never writes source."""
from pathlib import Path
import argparse, subprocess, sys, re, shutil, tempfile, datetime
BASE='ee777775d53bb46aac0d7127ff7df4bbafa4be8e'
MARK='[Origins18.2.14]'
VILLAGE=r'''-- [Origins18.2.14] Modular residential architecture and unified streets.
local Scenery = require(script.Parent.Scenery)
local Village = {}
local rock = Color3.fromRGB(105, 108, 100)
local foot = Color3.fromRGB(80, 82, 76)
local oak = Color3.fromRGB(78, 54, 39)
local plaster = Color3.fromRGB(164, 151, 121)
local slate = Color3.fromRGB(64, 70, 72)
local moss = Color3.fromRGB(74, 87, 58)
local wood = Enum.Material.WoodPlanks
local cobble = Enum.Material.Cobblestone
-- kind 1 cottage, 2 Wealden townhouse, 3 stone manor. damage 1/2/3.
function Village.house(parent, name, position, yaw, kind, damage, seed, compact: boolean?)
    local model = Instance.new("Model")
    model.Name, model.Parent = name, parent
    local frame = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw), 0)
    local w = if compact then 17 else ({20,28,40})[kind]
    local d = if compact then 14 else ({24,24,32})[kind]
    local a,b = w/2,d/2
    local floorY = 0.8
    local upper = kind ~= 1 and not compact and damage ~= 3
    local level = floorY + 12
    local eave = if upper then level + 11 else floorY + 12
    local rise = if compact then 7 else ({10,12,14})[kind]
    local bay = if kind == 3 then 12 else 8
    local rng = Random.new(seed)
    local wall = if kind == 3 then rock else plaster:Lerp(rock,rng:NextNumber(0,0.22))
    local mat = if kind == 3 then cobble else Enum.Material.Plaster
    local count = 0
    local function p(label,x,y,z,sx,sy,sz,color,material,solid,rot: CFrame?)
        assert(sx>0 and sy>0 and sz>0,label)
        local obj=Scenery.part(model,label,Vector3.new(sx,sy,sz),frame*CFrame.new(x,y,z)*(rot or CFrame.identity),color,material,solid)
        if not solid then obj.CastShadow=false end
        count+=1
        return obj
    end
    local function box(label,x1,x2,y1,y2,z1,z2,color,material,solid)
        if x2-x1<0.005 or y2-y1<0.005 or z2-z1<0.005 then return end
        p(label,(x1+x2)/2,(y1+y2)/2,(z1+z2)/2,x2-x1,y2-y1,z2-z1,color,material,solid)
    end
    local function line(label,x1,y1,z1,x2,y2,z2,width,color,solid)
        local from,to=Vector3.new(x1,y1,z1),Vector3.new(x2,y2,z2)
        local cf=CFrame.lookAt((from+to)/2,to,if math.abs((to-from).Unit.Y)>0.95 then Vector3.zAxis else Vector3.yAxis)
        local obj=Scenery.part(model,label,Vector3.new(width,width,(to-from).Magnitude),frame*cf,color,Enum.Material.Wood,solid)
        if not solid then obj.CastShadow=false end
        count+=1
    end
    box("Deep masonry footing",-a,a,-2,floorY,-b,b,foot,cobble,true)
    box("Raised oak floor",-a+0.6,a-0.6,floorY-0.12,floorY,-b+0.6,b-0.6,oak,wood,true)
    local front = -b + (if upper and kind==2 then 1.5 else 0)
    for i=1,2 do
        local h=floorY*i/2
        box("Stone entry tread",-3,3,0,h,-b-3+i,-b-2+i,rock,cobble,true)
    end
    -- Wall segments around actual openings, not opaque windows on solid walls.
    local function panel(x1,x2,y1,y2,z,opening,lo,hi)
        local thick=0.65
        if opening and lo>x1 and hi<x2 then
            box("Wall jamb",x1,lo,y1,y2,z-thick/2,z+thick/2,wall,mat,true)
            box("Wall jamb",hi,x2,y1,y2,z-thick/2,z+thick/2,wall,mat,true)
            local lintel=if opening=="door" then y1+8 else y1+6
            box("Wall lintel",lo,hi,lintel,y2,z-thick/2,z+thick/2,wall,mat,true)
            if opening=="window" then
                box("Window sill wall",lo,hi,y1,y1+3,z-thick/2,z+thick/2,wall,mat,true)
                box("Projecting stone sill",lo-0.25,hi+0.25,y1+2.8,y1+3,z-0.65,z+0.65,rock,cobble,false)
                box("Window mullion",(lo+hi)/2-0.12,(lo+hi)/2+0.12,y1+3,y1+6,z-0.2,z+0.2,oak,wood,false)
                if damage==1 then
                    local glass=p("Clouded window",(lo+hi)/2,y1+4.5,z,hi-lo,3,0.13,Color3.fromRGB(125,143,135),Enum.Material.Glass,false)
                    glass.Transparency=0.38
                end
            end
        else
            box("Wall panel",x1,x2,y1,y2,z-thick/2,z+thick/2,wall,mat,true)
        end
    end
    local function facade(x1,x2,y1,y2,z,door)
        local mid=(x1+x2)/2
        local half=if door then 2.4 else math.min(2,(x2-x1)*0.25)
        panel(x1,x2,y1,y2,z,if door then "door" else "window",mid-half,mid+half)
        if kind~=3 then
            for _, xx in {x1+0.2,x2-0.2} do
                box("Oak facade post",xx-0.17,xx+0.17,y1,y2,z-0.43,z-0.22,oak,wood,false)
            end
            box("Oak wall plate",x1,x2,y2-0.34,y2,z-0.47,z-0.21,oak,wood,false)
            if not door and x2-x1>4 then
                line("Diagonal timber brace",x1+0.3,y1+0.25,z-0.42,mid-half,y1+2.9,z-0.42,0.25,oak,false)
            end
        end
    end
    if damage==3 then
        -- Collapsed roof/lofts: low broken wall segments, no unreachable upper floors.
        facade(-a,-3,floorY,floorY+5,front,false)
        box("Broken front wall",3,a,floorY,floorY+3,front-0.33,front+0.33,wall,mat,true)
        box("Rear ruin",-a,a*0.25,floorY,floorY+7,b-0.65,b,wall,mat,true)
        box("Broken side",-a,-a+0.65,floorY,floorY+6,-b,b,wall,mat,true)
        box("Broken side",a-0.65,a,floorY,floorY+3,-b,b*0.25,wall,mat,true)
        for i=1,6 do
            p("Fallen masonry",rng:NextNumber(-a+1,-a+3),floorY+0.35,rng:NextNumber(-b+3,b-2),1.2,0.7,1.1,rock,cobble,false,CFrame.Angles(0,rng:NextNumber(-1,1),0))
        end
    else
        if upper then
            local inner=a-bay
            facade(-a,-inner,floorY,level,front,false)
            facade(-inner,inner,floorY,eave,front,true)
            facade(inner,a,floorY,level,front,false)
            facade(-a,-inner,level,eave,-b,false)
            facade(inner,a,level,eave,-b,false)
            -- Continuous eaves: jettied end bays with a recessed central hall.
            if kind==2 then
                box("Flying wall plate",-a,a,eave-0.5,eave,-b-0.15,-b+0.35,oak,wood,true)
                for _, x in {-inner,inner} do
                    line("Flying plate brace",x,eave-2.8,front,x,eave-0.25,-b,0.4,oak,false)
                    box("Jetty bressummer",x-0.25,x+0.25,level-0.6,level,-b,front,oak,wood,true)
                end
            end
        else
            facade(-a,-3,floorY,eave,front,false)
            facade(-3,3,floorY,eave,front,true)
            facade(3,a,floorY,eave,front,false)
        end
        -- Rear openings and end walls enclose the usable interior.
        panel(-a,0,floorY,eave,b-0.3,"window",-a*0.7,-a*0.3)
        panel(0,a,floorY,eave,b-0.3,"window",a*0.3,a*0.7)
        for _, s in {-1,1} do
            box("End wall",s*a-0.35,s*a+0.35,floorY,eave,-b,b,wall,mat,true)
        end
        if upper then
            local stairW=3.4
            local start=-b+2.0
            local finish=b-3.4
            local n=16
            local run=(finish-start)/n
            for _, s in {-1,1} do
                local outer=s*(a-0.55)
                local inner=s*(a-bay+0.15)
                local stairCenter=s*(a-2.5)
                local edge=s*(a-4.25)
                -- End bay bearing beam and two posts; hall remains double height.
                box("Loft bearing beam",inner-0.23,inner+0.23,level-0.8,level,-b+0.4,b-0.4,oak,wood,true)
                for _, zz in {-b+1,b-1} do
                    box("Loft load-bearing post",inner-0.32,inner+0.32,floorY,level-0.55,zz-0.32,zz+0.32,oak,wood,true)
                end
                box("End bay loft floor",math.min(inner,edge),math.max(inner,edge),level-0.55,level,-b+0.4,b-0.4,oak,wood,true)
                box("Loft rear landing",math.min(inner,outer),math.max(inner,outer),level-0.55,level,finish,b-0.4,oak,wood,true)
                for i=1,n do
                    local top=floorY+12*i/n
                    local z=start+(i-0.5)*run
                    box("Calculated stair tread",stairCenter-stairW/2,stairCenter+stairW/2,top-0.34,top,z-run/2,z+run/2,oak,wood,true)
                end
                line("Stair stringer",stairCenter-1.2,floorY-0.3,start,stairCenter-1.2,level-0.3,finish,0.45,oak,true)
                line("Stair stringer",stairCenter+1.2,floorY-0.3,start,stairCenter+1.2,level-0.3,finish,0.45,oak,true)
                line("Loft stairwell rail",edge,level+1.8,-b+0.5,edge,level+1.8,finish,0.27,oak,true)
                line("Open hall gallery rail",inner,level+1.8,-b+0.5,inner,level+1.8,b-0.4,0.3,oak,true)
                for z=-b+1,finish-0.4,3 do
                    box("Stairwell baluster",edge-0.11,edge+0.11,level,level+1.8,z-0.11,z+0.11,oak,wood,true)
                end
                for z=-b+1,b-1,3 do
                    box("Gallery baluster",inner-0.11,inner+0.11,level,level+1.8,z-0.11,z+0.11,oak,wood,true)
                end
                box("Loft bed",math.min(inner,edge)+0.3,math.max(inner,edge)-0.3,level,level+0.65,finish-4,finish-0.8,oak,wood,false)
            end
        end
        -- Roof slope and panel length derived from span and rise. Ridge runs along X.
        local span=b+1.15
        local angle=math.atan(rise/b)
        local length=span/math.cos(angle)
        local ridge=eave+rise
        for _, s in {-1,1} do
            local z=s*span/2
            local y=ridge-span*math.tan(angle)/2
            if damage==1 or s<0 then
                p("Pitched roof plane",0,y,z,w+2.2,0.48,length,slate,Enum.Material.Slate,true,CFrame.Angles(s*angle,0,0))
            else
                local section=(w+2.2)*0.33
                for _, x in {-(w+2.2-section)/2,(w+2.2-section)/2} do
                    p("Surviving slate roof",x,y,z,section,0.48,length,slate,Enum.Material.Slate,true,CFrame.Angles(s*angle,0,0))
                end
                for x=-a+1,a-1,4 do
                    line("Exposed rafter",x,ridge,0,x,eave,s*b,0.36,oak,false)
                end
            end
        end
        -- Gable infill courses follow the same roof equation.
        for _, s in {-1,1} do
            for i=0,math.ceil(rise*2)-1 do
                local y1=eave+i*0.5
                local y2=math.min(ridge,y1+0.5)
                local hz=b*(1-(y2-eave)/rise)
                if hz>0.05 then
                    box("Gable infill",s*a-0.31,s*a+0.31,y1,y2,-hz,hz,wall,mat,true)
                end
            end
        end
        box("Roof ridge timber",-a-1.1,a+1.1,ridge-0.12,ridge+0.25,-0.22,0.22,oak,wood,true)
        -- Chimney above a hearth at the side, outside the stair path.
        local cx=if upper then 0 else -a+2.3
        local cz=b-1.7
        box("Hearth base",cx-1.4,cx+1.4,floorY,floorY+0.45,cz-1.2,cz+1.0,rock,cobble,true)
        box("Hearth back",cx-1.4,cx+1.4,floorY,floorY+3.4,cz+0.55,cz+1.0,rock,cobble,true)
        for _, s in {-1,1} do
            box("Hearth jamb",cx+s*1.15-0.22,cx+s*1.15+0.22,floorY,floorY+3.4,cz-0.7,cz+0.55,rock,cobble,true)
        end
        box("Chimney stack",cx-1.1,cx+1.1,floorY+3.4,ridge+2.5,cz-0.65,cz+1.0,rock,cobble,true)
        box("Chimney coping",cx-1.35,cx+1.35,ridge+2.5,ridge+2.9,cz-0.9,cz+1.25,foot,cobble,true)
        box("Abandoned table",-1.5,1.5,floorY+1.9,floorY+2.1,0.8,2.4,oak,wood,false)
        for _, x in {-1.2,1.2} do
            box("Table leg",x-0.14,x+0.14,floorY,floorY+1.9,1.4,1.7,oak,wood,false)
        end
        box("Storage chest",a-2.9,a-1.1,floorY,floorY+1.1,b-3,b-1.8,oak,wood,false)
    end
    -- Sparse damp stains near base and beneath the eaves, away from doorways.
    for i=1,5 do
        local x=if i%2==0 then -a+0.5 else a-0.5
        local z=rng:NextNumber(-b+1,b-1)
        p("Low moss staining",x,0.45,z,0.14,0.28,rng:NextNumber(0.7,1.5),moss,Enum.Material.Ground,false)
    end
    model:SetAttribute("ResidentialType",kind)
    model:SetAttribute("Deterioration",damage)
    model:SetAttribute("GeneratedParts",count)
    model:SetAttribute("HouseWidth",w)
    model:SetAttribute("HouseDepth",d)
    model:SetAttribute("HouseFront",front)
    model:SetAttribute("HasLoft",upper)
    model.WorldPivot=frame
end

-- Union axis-aligned road rectangles to avoid overlapping/coplanar paving.
-- Outer bridge spans are deliberately omitted; their existing wooden decks stay intact.
function Village.roads(root, streets)
    local group=Instance.new("Folder")
    group.Name,group.Parent="Unified imperial cobblestone roads",root
    local rects, xs, zs = {}, {}, {}
    for _, r in streets do
        local half=r[5]/2
        local x1,x2,z1,z2=math.min(r[1],r[3]),math.max(r[1],r[3]),math.min(r[2],r[4]),math.max(r[2],r[4])
        if x1==x2 then x1-=half; x2+=half else z1-=half; z2+=half end
        table.insert(rects,{x1,x2,z1,z2})
        xs[x1],xs[x2],zs[z1],zs[z2]=true,true,true,true
    end
    local xList,zList={},{}
    for x in xs do table.insert(xList,x) end
    for z in zs do table.insert(zList,z) end
    table.sort(xList);table.sort(zList)
    local count=0
    for j=1,#zList-1 do
        local z1,z2=zList[j],zList[j+1]
        local z=(z1+z2)/2
        local startX: number?=nil
        for i=1,#xList do
            local inside=false
            if i<#xList then
                local x=(xList[i]+xList[i+1])/2
                for _, r in rects do
                    if x>r[1] and x<r[2] and z>r[3] and z<r[4] then inside=true;break end
                end
            end
            if inside and startX==nil then startX=xList[i] end
            if not inside and startX~=nil then
                local finish=xList[i]
                Scenery.part(group,"Imperial cobblestone surface",Vector3.new(finish-startX,0.26,z2-z1),CFrame.new((finish+startX)/2,0.21,z),rock,Enum.Material.Cobblestone,true)
                count+=1
                startX=nil
            end
        end
    end
    root:SetAttribute("ImperialRoadSlabs",count)
end
-- Studio-only surface/clearance probes after all world geometry exists.
function Village.audit(root)
    if not game:GetService("RunService"):IsStudio() then return end
    local floorRay=RaycastParams.new()
    floorRay.FilterType=Enum.RaycastFilterType.Include
    floorRay.FilterDescendantsInstances={root}
    floorRay.RespectCanCollide=true
    local overlaps=OverlapParams.new()
    overlaps.FilterType=Enum.RaycastFilterType.Include
    overlaps.FilterDescendantsInstances={root}
    local samples,issues=0,0
    local function probe(model,localPosition)
        samples+=1
        local at=model.WorldPivot:PointToWorldSpace(localPosition)
        local hit=workspace:Raycast(at+Vector3.new(0,0.3,0),Vector3.new(0,-0.6,0),floorRay)
        local clear=hit~=nil and math.abs(hit.Position.Y-at.Y)<0.15
        for _, item in workspace:GetPartBoundsInBox(CFrame.new(at+Vector3.new(0,3.05,0)),Vector3.new(2.5,5.6,0.8),overlaps) do
            if item.CanCollide then clear=false;break end
        end
        if not clear then
            issues+=1
            warn("[Origins18.2.14] Residential route obstruction",model.Name,at)
        end
    end
    for _, model in root:GetDescendants() do
        if model:IsA("Model") and model:GetAttribute("ResidentialType")~=nil then
            local front=model:GetAttribute("HouseFront")
            local w=model:GetAttribute("HouseWidth")
            local d=model:GetAttribute("HouseDepth")
            if typeof(front)=="number" and typeof(w)=="number" and typeof(d)=="number" then
                probe(model,Vector3.new(0,0.8,front+1.1))
                if model:GetAttribute("HasLoft")==true then
                    for _, side in {-1,1} do
                        probe(model,Vector3.new(side*(w/2-2.5),12.8,d/2-1.8))
                    end
                end
            end
        end
    end
    root:SetAttribute("ResidentialRouteSamples",samples)
    root:SetAttribute("ResidentialRouteObstructions",issues)
    print(string.format("[Origins18.2.14] Residential route probes: %d/%d clear; Studio traversal still required",samples-issues,samples))
end
return Village
''' 

LANTERNS=r'''-- [Origins18.2.11] Check actual stone/ceiling support after the shell exists.
local function mountLegacyLanterns(group)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = {group}
    params.RespectCanCollide = true
    local mounted, removed = 0, 0
    for _, obj in group:GetDescendants() do
        if obj:IsA("BasePart") and obj.Name == "Amber lantern" and obj.Parent then
            local at = obj.Position + Vector3.new(0,0.51,0)
            local best: Vector3? = nil
            local distance = 4.1
            for _, dir in {Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis,Vector3.yAxis} do
                local hit=workspace:Raycast(at,dir*4,params)
                if hit and hit.Distance>0.12 and hit.Distance<distance then
                    best=hit.Position
                    distance=hit.Distance
                end
            end
            if best then
                beam(obj.Parent,"Verified lantern mounting bracket",at,best,0.19,0.19,iron,Enum.Material.Metal)
                mounted+=1
            else
                -- Remove only this unsupported fixture's closely grouped non-solid cage/caps.
                for _, sibling in obj.Parent:GetChildren() do
                    if sibling:IsA("BasePart") and not sibling.CanCollide
                        and (sibling.Name=="Lantern cage" or sibling.Name=="Lantern iron cap")
                        and (sibling.Position-obj.Position).Magnitude<1.1 then
                        sibling:Destroy()
                    end
                end
                obj:Destroy()
                removed+=1
            end
        end
    end
    group:SetAttribute("SupportedLegacyLanterns",mounted)
    group:SetAttribute("UnsupportedLegacyLanternsRemoved",removed)
    print(string.format("[Origins18.2.11] Legacy lanterns mounted=%d unsupported removed=%d",mounted,removed))
end

'''

# The southern stairs ascend north toward a new matching parapet opening, not
# toward the neighboring tower. Keep all original load-bearing curtain walls.
STAIRS=r'''local function wallStairs(parent, side, startZ)
    local s=folder(parent,"Ground to rampart stone stair")
    local x=side*160
    local direction=if startZ>0 then -1 else 1
    local landingZ=if direction<0 then 150 else -32
    local endZ=landingZ-direction*3
    local footZ=endZ-direction*40
    local run=40/48
    local apron=footZ-direction*5
    local lowZ=math.min(apron-5,landingZ-3)
    local highZ=math.max(apron+5,landingZ+3)
    local lo,hi=math.min(side*152,side*172),math.max(side*152,side*172)
    local terrain=workspace.Terrain
    local ground=Region3.new(Vector3.new(lo,-8,lowZ),Vector3.new(hi,4,highZ)):ExpandToGrid(4)
    terrain:ReplaceMaterial(ground,4,Enum.Material.Grass,Enum.Material.Ground)
    local clearance=Region3.new(Vector3.new(lo,0,lowZ),Vector3.new(hi,4,highZ)):ExpandToGrid(4)
    terrain:FillBlock(clearance.CFrame,clearance.Size,Enum.Material.Air)
    masonry(s,"Paved stair entrance",x,-1.75,apron,10,4.5,10,trim)
    for i=1,48 do
        local top=i*0.5
        local z=footZ+direction*(i-0.5)*run
        masonry(s,"Stone stair tread",x,(top-4)/2,z,8,top+4,run+0.02,stone)
        for _, edge in {-1,1} do
            local guardTop=top+2.3
            masonry(s,"Stone stair side rail",x+edge*4.2,(guardTop-4)/2,z,0.65,guardTop+4,run+0.015,trim)
        end
    end
    -- A real supported turn landing, not a freestanding slab over empty ground.
    masonry(s,"Connected stair landing",side*166,23.5,landingZ,22,1,6,trim)
    masonry(s,"Landing masonry pier",side*166,9.75,landingZ,4,19.5,4,dark)
    masonry(s,"Landing pier capital",side*166,21.25,landingZ,7,3.5,5,trim)
    masonry(s,"Landing end guard",side*162.5,25.35,landingZ+direction*2.65,15,2.7,0.7,stone)
    masonry(s,"Landing inner guard",side*155.35,25.35,landingZ,0.7,2.7,6,stone)
    s:SetAttribute("ExteriorStairRevision","18.2.11")
    s:SetAttribute("StairAscentDirection",direction)
    local params=OverlapParams.new()
    params.FilterType=Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances={parent}
    local clear=true
    for _, hit in workspace:GetPartBoundsInBox(CFrame.new(x,3.6,apron),Vector3.new(7.5,6,8.8),params) do
        if hit.CanCollide then clear=false;warn("[Origins18.2.11] Approach obstruction",side,startZ,hit.Name) end
    end
    s:SetAttribute("ExteriorApproachClear",clear)
end

'''

DOC='''\n## Update 18.2.11–18.2.14 — Ashen Hollow medieval city redesign
- Southern outer-rampart stairs mirrored to face inward along the available wall run; matching parapet openings and supported turn landings. Legacy fortress lanterns are mounted to verified nearby solid geometry or removed when no support exists.
- Ancestral Gate is at (0, 15), with plaza top Y=6 and four eight-step approaches. The original interaction reference and return destination are preserved by relocation.
- Connected cobblestone roads use non-overlapping slabs; existing wooden drawbridges and distant homeland trails stay in place.
- Reusable residential generator: cottage (20×24), Wealden-inspired townhouse (28×24), stone manor (40×32), with weathered, partial and heavily ruined variants. Two constrained market sites use compact cottages. No commercial or military expansion is included in this patch.
- Studio acceptance: check all four stair exits, lamp brackets, four plaza approaches, gate/return prompts, house doors and lofts, roof junctions, and mobile performance. No claim of engine testing from source checks alone.
'''

def replace(s,old,new):
    if s.count(old)!=1: raise ValueError(f'Expected one anchor, found {s.count(old)}: {old[:120]}')
    return s.replace(old,new,1)
def between(s,a,b,new):
    if s.count(a)!=1 or s.count(b)!=1: raise ValueError(f'Range anchor mismatch: {a}, {b}')
    i=s.index(a); j=s.index(b,i+len(a)); return s[:i]+new+s[j:]

def transform(name,s):
    if name=='HollowPlan.luau':
        s=between(s,'Plan.Houses = {','-- Each street has a purpose:', '''-- [Origins18.2.14] x,z,yaw,kind,damage. Plots face the existing local lane.
Plan.Houses = {
    { -97, 106, -90, 1, 1 },
    { -49, 106, 90, 2, 1 },
    { -97, 151, -90, 3, 1 },
    { -49, 151, 90, 1, 3 },
    { -97, 196, -90, 2, 2 },
    { -49, 196, 90, 3, 2 },
    { 54, 202, -90, 2, 3 },
    { 102, 202, 90, 3, 3 },
}
function Plan.houseBounds(home)
    -- Existing houses face east/west; rotate width and depth into X/Z.
    local w=({20,28,40})[home[4]]
    local d=({24,24,32})[home[4]]
    return home[1]-d/2-2,home[1]+d/2+2,home[2]-w/2-2,home[2]+w/2+2
end
''')
        s=replace(s,'Plan.Roads = {','''Plan.Roads = {
    -- Preserve wooden bridges: paved arterials stop at their approaches.
    { -290, 15, -240, 15, 15 },
    { -192, 15, -58, 15, 15 },
    { 48, 15, 192, 15, 15 },
    { 240, 15, 290, 15, 15 },
    { 0, 82, 0, 228, 14 },
    { 0, -190, 0, -92, 14 },''')
        s=replace(s,'Plan.PlazaX, Plan.PlazaZ = 44, 120','Plan.PlazaX, Plan.PlazaZ = 0, 15')
        s=replace(s,'Plan.PlazaHeight = 1.2','Plan.PlazaHeight = 6')
        s=replace(s,'if inRect(x, z, home[1] - 16, home[1] + 16, home[2] - 18, home[2] + 18, margin) then','local x1,x2,z1,z2=Plan.houseBounds(home)\n\t\tif inRect(x,z,x1,x2,z1,z2,margin) then')
        s=replace(s,'(28 + margin) ^ 2','(36 + margin) ^ 2')
        for old,new in [
            ('{ -73, 106, -82, 106, 5 }','{ -73, 106, -85, 106, 5 }'),
            ('{ -73, 106, -64, 106, 5 }','{ -73, 106, -61, 106, 5 }'),
            ('{ -73, 151, -82, 151, 5 }','{ -73, 151, -81, 151, 5 }'),
            ('{ -73, 151, -64, 151, 5 }','{ -73, 151, -61, 151, 5 }'),
            ('{ -73, 196, -82, 196, 5 }','{ -73, 196, -85, 196, 5 }'),
            ('{ -73, 196, -64, 196, 5 }','{ -73, 196, -65, 196, 5 }'),
            ('{ 78, 202, 69, 202, 5 }','{ 78, 202, 66, 202, 5 }'),
            ('{ 78, 202, 87, 202, 5 }','{ 78, 202, 86, 202, 5 }'),
        ]: s=replace(s,old,new)
        return s
    if name=='World.luau':
        s=replace(s,'local Scenery = require(script.Parent.Scenery)','local Scenery = require(script.Parent.Scenery)\nlocal Village = require(script.Parent.MedievalVillage)')
        s=between(s,'\troad(root, Vector3.new(-290, 0.25, 15)','\t-- Roadside remnants and a covered well', '''\t-- [Origins18.2.13] Roads are united before generating buildings.
\tVillage.roads(root,HollowPlan.Roads)
\tfor i, home in HollowPlan.Houses do
\t\tVillage.house(root,({"Commoner cottage","Wealden townhouse","Stone manor"})[home[4]] .. " " .. i,Vector3.new(home[1],0,home[2]),home[3],home[4],home[5],1800+i)
\tend
''')
        s=replace(s,'\tFallenKingdom.build(self)','\tFallenKingdom.build(self)\n\tVillage.audit(root)')
        return s
    if name=='AshenHollow.luau':
        s=replace(s,'local Scenery = require(script.Parent.Scenery)','local Scenery = require(script.Parent.Scenery)\nlocal Village = require(script.Parent.MedievalVillage)')
        s=between(s,'local function townHouse(parent, name, x, z, vacant)','-- Last Light Cemetery:', '''local function townHouse(parent,name,x,z,vacant)
    -- Compact historic plots must not expand into the market or defensive ditch.
    Village.house(parent,name,Vector3.new(x,0,z),180,1,if vacant then 3 else 2,if vacant then 1910 else 1909,true)
end

''')
        s=replace(s,'"Mara\'s two-story house"','"Mara\'s weathered cottage"')
        s=replace(s,'"Abandoned two-story watch house"','"Ruined watch house"')
        return s
    if name=='ChapterEnvironment.luau':
        s=replace(s,'gateCenter + Vector3.new(-1, 0, 0)','gateCenter + Vector3.new(0, 0, 1)')
        s=replace(s,'Vector3.new(0, -0.7, 0),\n\t\tVector3.new(1.4, HollowPlan.PlazaRadius * 2, HollowPlan.PlazaRadius * 2)', 'Vector3.new(0, -HollowPlan.PlazaHeight / 2, 0),\n\t\tVector3.new(HollowPlan.PlazaHeight, HollowPlan.PlazaRadius * 2, HollowPlan.PlazaRadius * 2)')
        s=between(s,'\t-- West entrance joins the imperial road;','\t-- Broad threshold and three shallow steps', '''\t-- [Origins18.2.12] Four real stairs: 8 rises from the road surface to Y=6.
\tfor _, yaw in { 0, math.pi/2, math.pi, -math.pi/2 } do
\t\tlocal rotation=CFrame.Angles(0,yaw,0)
\t\tfor i=1,8 do
\t\t\tlocal rise=(HollowPlan.PlazaHeight-0.36)*i/8
\t\t\tlocal distance=20.5+(8-i)*1.6
\t\t\tlocal offset=rotation:VectorToWorldSpace(Vector3.new(0,0.34+rise/2-HollowPlan.PlazaHeight,-distance))
\t\t\tgatePiece("Plaza entrance stair",offset,Vector3.new(12,rise,1.6),pale,Enum.Material.Cobblestone,true,rotation)
\t\tend
\tend
''')
        s=replace(s,'local guide = box("Ancestral Gate trail sign", 10, 1.8, 111.8,','local guide = box("Ancestral Gate trail sign", 11, 1.8, 49,')
        s=replace(s,'Follow the east footpath','Follow the north royal road')
        s=replace(s,'"Keeper\'s warning",\n\t\t24,\n\t\t22,','"Keeper\'s warning",\n\t\t34,\n\t\t26,')
        return s
    if name=='SiteGround.luau':
        s=replace(s,'reserve(home[1] - 16, home[1] + 16, home[2] - 18, home[2] + 18)','local x1,x2,z1,z2=HollowPlan.houseBounds(home)\n\t\treserve(x1,x2,z1,z2)')
        s=replace(s,'reserve(12, 72, 88, 152)','reserve(HollowPlan.PlazaX-34,HollowPlan.PlazaX+34,HollowPlan.PlazaZ-34,HollowPlan.PlazaZ+34)')
        s=replace(s,'world.hollowReturn = Vector3.new(30, 5.2, 120)','world.hollowReturn = Vector3.new(HollowPlan.PlazaX, HollowPlan.PlazaHeight + 3.5, HollowPlan.PlazaZ + 13)')
        s=replace(s,'world.hollowReturnFacing = Vector3.new(-1, 0, 0)','world.hollowReturnFacing = Vector3.new(0, 0, -1)')
        s=replace(s,'world.originGate.Position + Vector3.new(-5, 0, 0)','world.originGate.Position + Vector3.new(0, 0, 5)')
        return s
    if name=='FallenKingdom.luau':
        s=replace(s,'for _, landingZ in { -32, 206 } do','for _, landingZ in { -32, 150 } do')
        s=between(s,'local function wallStairs(parent, side, startZ)','local function defenses(parent)',STAIRS)
        s=replace(s,'function Kingdom.build(world)',LANTERNS+'function Kingdom.build(world)')
        s=replace(s,'\tdetailRoyalFortifications(root, group)\n','\tdetailRoyalFortifications(root, group)\n\tmountLegacyLanterns(group)\n')
        return s
    raise ValueError(name)

def plan(root):
    paths=['HollowPlan.luau','World.luau','AshenHollow.luau','ChapterEnvironment.luau','SiteGround.luau','FallenKingdom.luau']
    royal=root/'src/server/RoyalStronghold.luau'
    if not royal.exists() or '[Origins18.2.10]' not in royal.read_text(encoding='utf-8'): raise ValueError('Update 18.2.10 must be installed first.')
    target=root/'src/server/MedievalVillage.luau'
    if target.exists(): raise ValueError('MedievalVillage already exists. Refusing duplicate installation.')
    out={}
    for name in paths:
        p=root/'src/server'/name
        out[p]=transform(name,p.read_text(encoding='utf-8'))
    out[target]=VILLAGE
    docs=root/'docs/WILDLANDS.md'
    out[docs]=docs.read_text(encoding='utf-8')+DOC
    return out

def run(root,*args):
    subprocess.run([str(a) for a in args],cwd=root,check=True)

def validate_temp(root, updates):
    # Format and compile in isolated tree using the actual project configuration.
    tools=root/'.tools'
    with tempfile.TemporaryDirectory(prefix='riftharvest-18214-') as td:
        temp=Path(td)
        shutil.copytree(root/'src',temp/'src')
        for f in root.iterdir():
            if f.is_file() and (f.suffix in ('.toml','.yml','.yaml') or f.name in ('.luaurc',)):
                shutil.copy2(f,temp/f.name)
        for path,body in updates.items():
            if path.suffix=='.luau':
                dest=temp/path.relative_to(root);dest.write_text(body,encoding='utf-8')
        luau=[p.relative_to(root) for p in updates if p.suffix=='.luau']
        for _ in range(2): run(temp,tools/'stylua.exe',*luau)
        run(temp,tools/'stylua.exe','--check',*luau)
        for p in luau: run(temp,tools/'luau-compile.exe','--null',p)
        run(temp,tools/'selene.exe','src')
        return {p:(temp/p.relative_to(root)).read_text(encoding='utf-8') if p.suffix=='.luau' else s for p,s in updates.items()}

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--dry-run',action='store_true');args=ap.parse_args()
    root=Path.cwd().resolve()
    if not (root/'default.project.json').is_file(): raise SystemExit('Run in C:\\RiftHarvest')
    updates=plan(root)
    for p in updates: print('Would update:' if args.dry_run else 'Prepared:',p.relative_to(root),flush=True)
    formatted=validate_temp(root,updates)
    if args.dry_run:
        print('PASS: isolated StyLua, Luau compilation and Selene. No repository source changed.');return
    backup=root/'.git/riftharvest-patch-backups'/('18214-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    originals={p:p.read_bytes() if p.exists() else None for p in formatted}
    for p,data in originals.items():
        if data is not None:
            dest=backup/p.relative_to(root);dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)
    try:
        for p,s in formatted.items(): p.write_text(s,encoding='utf-8')
        run(root,sys.executable,'scripts/check.py')
    except BaseException:
        for p,data in originals.items():
            if data is None: p.unlink(missing_ok=True)
            else: p.write_bytes(data)
        print('Installation failed; original source files restored. Generated build artifacts may need rebuilding.',file=sys.stderr)
        raise
    print('SUCCESS: Update 18.2.14 installed.\nPASS: full project checks.\nStudio inspection still required.')
    print('Source backup:',backup)
if __name__=='__main__': main()
