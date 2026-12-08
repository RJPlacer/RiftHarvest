#!/usr/bin/env python3
"""Update 17.2 - Church garden, finished facade, sanctuary lighting and bourdon.
Requires Update 17.1. Run from C:\\RiftHarvest, with --dry-run first.
"""
import argparse, re, shutil, subprocess, sys
from pathlib import Path
from datetime import datetime
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('--dry-run',action='store_true')
args=ap.parse_args()
root=Path.cwd()
church='src/server/OriginsChurch.luau'
hollow='src/server/AshenHollow.luau'
module='src/server/OriginsSanctuary.luau'
doc='docs/WILDLANDS.md'
if not (root/'.git').exists() or not all((root/p).is_file() for p in (church,hollow,doc)):
    sys.exit('Run from the RiftHarvest repository root. No files changed.')
if (root/module).exists(): sys.exit('OriginsSanctuary already exists. No files changed.')
old={p:(root/p).read_text(encoding='utf-8') for p in (church,hollow,doc)}
new=dict(old)
if 'Expanded Origins nave v17.1' not in new[church]: sys.exit('Requires Church Expansion 17.1. No files changed.')
def replace(p,a,b):
    if new[p].count(a)!=1: sys.exit(f'{p}: expected one anchor: {a[:100]!r}. No files changed.')
    new[p]=new[p].replace(a,b,1)
def rx(p,pattern,replacement):
    s,n=re.subn(pattern,lambda m: replacement,new[p],flags=re.M)
    if n!=1: sys.exit(f'{p}: anchor matched {n} times: {pattern[:100]}. No files changed.')
    new[p]=s
replace(church,'local Church = {}','local Sanctuary = require(script.Parent.OriginsSanctuary)\nlocal Church = {}')
# Existing pews, floor, sanctuary and Seraph are unchanged. Replace floating candle holders and their stands.
rx(church,r'\n\s*for _, z in \{ 12, -8, -22, -36, -49 \} do\s*\n\s*p\(\s*"Stone candle pedestal",[\s\S]*?\n\s*end(?=\s*\n\s*end\s*\n\s*p\(\s*"Church entrance entablature")','')
replace(church,'\treturn nave\nend','\tSanctuary.interior(nave)\n\treturn nave\nend')
# Replace the two fortress towers, great arch, curtain walls and unsupported lamps as a group.
start=new[hollow].find('\tarch(ruins, "Fallen great gate"')
end=new[hollow].find('\tlocal church = OriginsChurch.build(ruins)',start)
if start<0 or end<0 or '"Gatehouse tower"' not in new[hollow][start:end] or '"Round curtain-wall tower"' not in new[hollow][start:end]:
    sys.exit('Original castle entrance anchors not found; no files changed.')
new[hollow]=new[hollow][:start]+new[hollow][end:]
# Remove the old broad paved court so garden beds can use real grass. Keep entrance path.
rx(hollow,r'(?m)^\s*piece\(\s*ruins,\s*"Castle courtyard floor",[\s\S]*?\)\s*\n(?=\s*paving\(ruins,)', '\n')
replace(hollow,'local OriginsChurch = require(script.Parent.OriginsChurch)','local OriginsChurch = require(script.Parent.OriginsChurch)\nlocal Sanctuary = require(script.Parent.OriginsSanctuary)')
# Lower the visual approach paving to the ground and make the garden path solid.
rx(hollow,r'paving\(ruins,\s*Vector3\.new\(0,\s*0\.62,\s*84\),\s*Vector3\.new\(0,\s*0\.62,\s*26\.3\),\s*15,\s*72\)', 'paving(ruins, Vector3.new(0, 0.34, 84), Vector3.new(0, 0.34, 26.3), 15, 72)')
# Place garden after elevation and foundation work; keep all original altar references.
rx(hollow,r'(?m)^\s*foundationAndStairs\(ruins,\s*0,\s*-20\.5,\s*51,\s*74,\s*16\.5,\s*10\.6,\s*3\.65,\s*10\)\s*$', '\n\tfoundationAndStairs(ruins, 0, -20.5, 51, 74, 16.5, 10.6, 3.65, 10)\n\tSanctuary.garden(ruins)')
new[module]=r'''-- Update 17.2: original procedural architectural details; no external assets.
local Scenery = require(script.Parent.Scenery)
local Sanctuary = {}
local stone = Color3.fromRGB(112, 114, 108)
local pale = Color3.fromRGB(169, 162, 144)
local slate = Color3.fromRGB(62, 72, 80)
local wood = Color3.fromRGB(76, 53, 37)
local iron = Color3.fromRGB(54, 49, 44)
local bronze = Color3.fromRGB(142, 104, 58)
local gold = Color3.fromRGB(200, 156, 86)
local flame = Color3.fromRGB(255, 194, 117)
local green = Color3.fromRGB(66, 99, 52)
local function part(parent, name, at, size, color, material, solid, rotation, shape)
    return Scenery.part(parent, name, size, CFrame.new(at) * (rotation or CFrame.identity), color, material, solid, shape)
end
local function folder(parent, name)
    local f = Instance.new("Folder")
    f.Name, f.Parent = name, parent
    return f
end
local function beam(parent, name, a, b, w, d, tint, material)
    return Scenery.part(parent, name, Vector3.new(w, d, (b-a).Magnitude + 0.03), CFrame.lookAt((a+b)/2, b, if math.abs((b-a).Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis), tint, material, false)
end
local function drum(parent, name, at, h, diameter, color, material, solid)
    return part(parent, name, at, Vector3.new(h, diameter, diameter), color, material, solid, CFrame.Angles(0,0,math.pi/2), Enum.PartType.Cylinder)
end
local function light(parent, name, at, range, brightness)
    local glass = part(parent, name, at, Vector3.new(0.52,0.75,0.52), flame, Enum.Material.Neon, false)
    local l = Instance.new("PointLight")
    l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = flame, range, brightness, false, glass
    for _, y in {-0.45,0.45} do
        part(parent,"Lantern cap",at+Vector3.new(0,y,0),Vector3.new(0.78,0.15,0.78),iron,Enum.Material.Metal,false)
    end
    for _, x in {-0.32,0.32} do
        for _, z in {-0.32,0.32} do
            part(parent,"Lantern cage",at+Vector3.new(x,0,z),Vector3.new(0.08,0.85,0.08),iron,Enum.Material.Metal,false)
        end
    end
end
local function arch(parent, name, center, radius, rise, thickness, tint, sideWall)
    local function point(a)
        local u = radius*math.cos(a)
        local y = rise*math.sin(a)
        return center + (if sideWall then Vector3.new(0,y,u) else Vector3.new(u,y,0))
    end
    for i=0,11 do
        beam(parent,name,point(i*math.pi/12),point((i+1)*math.pi/12),thickness,thickness,tint,Enum.Material.Limestone)
    end
end
local function ring(parent, name, center, radius, thickness, height, tint)
    for i=0,19 do
        local a,b = i*math.pi/10,(i+1)*math.pi/10
        local p = center+Vector3.new(radius*math.cos(a),0,radius*math.sin(a))
        local q = center+Vector3.new(radius*math.cos(b),0,radius*math.sin(b))
        beam(parent,name,p,q,thickness,height,tint,Enum.Material.Metal)
    end
end
local function chandelier(parent,z)
    local center=Vector3.new(0,20.8,z)
    beam(parent,"Chandelier suspension",center+Vector3.new(0,0.7,0),Vector3.new(0,39.0,z),0.16,0.16,iron,Enum.Material.Metal)
    ring(parent,"Forged chandelier ring",center,3.2,0.23,0.35,bronze)
    ring(parent,"Inner chandelier ring",center,1.15,0.18,0.25,bronze)
    for i=0,7 do
        local a=i*math.pi/4
        local v=Vector3.new(math.cos(a),0,math.sin(a))
        local outer=center+v*3.2
        beam(parent,"Chandelier spoke",center+v*1.05,outer,0.16,0.19,bronze,Enum.Material.Metal)
        drum(parent,"Candle cup",outer+Vector3.new(0,0.26,0),0.16,0.72,gold,Enum.Material.Metal,false)
        part(parent,"Wax candle",outer+Vector3.new(0,0.66,0),Vector3.new(0.25,0.65,0.25),pale,Enum.Material.SmoothPlastic,false)
        local wick=part(parent,"Candle flame",outer+Vector3.new(0,1.1,0),Vector3.new(0.16,0.35,0.16),flame,Enum.Material.Neon,false, nil, Enum.PartType.Ball)
        if i%2==0 then
            local l=Instance.new("PointLight")
            l.Color,l.Range,l.Brightness,l.Parent=flame,24,0.75,wick
        end
        if i%2==0 then
            beam(parent,"Chandelier brace",outer,center+Vector3.new(0,3.4,0),0.1,0.1,iron,Enum.Material.Metal)
        end
    end
end
local function bellTower(parent)
    local tower=folder(parent,"Bourdon bell tower")
    local z=-66
    -- Shaft starts below the raised nave and stands on an independent masonry footing.
    part(tower,"Bell tower footing",Vector3.new(0,-1.5,z),Vector3.new(15,4.4,15),stone,Enum.Material.Cobblestone,true)
    part(tower,"Bell tower masonry shaft",Vector3.new(0,21,z),Vector3.new(13,42,13),stone,Enum.Material.Cobblestone,true)
    for _, y in {12,26,41.8} do
        part(tower,"Bell tower cornice",Vector3.new(0,y,z),Vector3.new(14,0.6,14),pale,Enum.Material.Limestone,true)
    end
    for _, x in {-5.75,5.75} do
        for _, dz in {-5.75,5.75} do
            part(tower,"Belfry pier",Vector3.new(x,49.5,z+dz),Vector3.new(2.2,15,2.2),stone,Enum.Material.Cobblestone,true)
        end
        arch(tower,"Belfry stone arch",Vector3.new(x,50,z),4.65,6.1,0.8,pale,true)
    end
    for _, dz in {-5.75,5.75} do
        arch(tower,"Belfry stone arch",Vector3.new(0,50,z+dz),4.65,6.1,0.8,pale,false)
    end
    part(tower,"Bell tower eaves",Vector3.new(0,57.2,z),Vector3.new(15,1,15),slate,Enum.Material.Slate,true)
    for _, side in {-1,1} do
        part(tower,"Belfry pitched roof",Vector3.new(side*3.9,60.7,z),Vector3.new(10.9,0.75,15.6),slate,Enum.Material.Slate,true,CFrame.Angles(0,0,-side*0.73))
    end
    part(tower,"Belfry ridge",Vector3.new(0,64.4,z),Vector3.new(0.8,0.85,15.7),slate,Enum.Material.Slate,true)
    part(tower,"Bourdon oak headstock",Vector3.new(0,54.9,z),Vector3.new(11.4,0.95,1.15),wood,Enum.Material.Wood,true)
    -- Hollow bell skin: overlapping tapered bronze bands, open mouth and hanging clapper.
    local profile={{0,4.25},{0.48,4.03},{1.25,3.38},{2.4,2.65},{4.3,2.38},{5.65,2.02},{6.15,1.13},{6.55,0.65}}
    local base=45.6
    for j=1,#profile-1 do
        local a,b=profile[j],profile[j+1]
        for i=0,23 do
            local t=(i+0.5)*2*math.pi/24
            local direction=Vector3.new(math.cos(t),0,math.sin(t))
            local low=Vector3.new(0,base+a[1],z)+direction*a[2]
            local high=Vector3.new(0,base+b[1],z)+direction*b[2]
            local tangent=Vector3.new(-math.sin(t),0,math.cos(t))
            local up=(high-low).Unit
            local cf=CFrame.fromMatrix((low+high)/2,tangent,up)
            local width=2*math.max(a[2],b[2])*math.tan(math.pi/24)+0.035
            Scenery.part(tower,"Cast bronze bourdon shell",Vector3.new(width,(high-low).Magnitude+0.055,0.18),cf,bronze:Lerp(gold,0.06*(j%3)),Enum.Material.Metal,false)
        end
    end
    ring(tower,"Bourdon mouth lip",Vector3.new(0,base+0.08,z),4.25,0.38,0.32,gold)
    ring(tower,"Bourdon inscription band",Vector3.new(0,base+1.16,z),3.48,0.22,0.24,gold)
    drum(tower,"Bell crown",Vector3.new(0,52.25,z),0.65,1.8,bronze,Enum.Material.Metal,false)
    part(tower,"Bell suspension pin",Vector3.new(0,53.55,z),Vector3.new(0.55,2.4,0.55),iron,Enum.Material.Metal,false)
    part(tower,"Bourdon clapper rod",Vector3.new(0,48.4,z),Vector3.new(0.28,6.8,0.28),iron,Enum.Material.Metal,false)
    part(tower,"Bourdon clapper",Vector3.new(0,45.15,z),Vector3.new(1.1,1.35,1.1),iron,Enum.Material.Metal,false,nil,Enum.PartType.Ball)
end
function Sanctuary.interior(nave)
    local decor=folder(nave,"Finished nave and lighting")
    -- Fill the two rectangular holes above the facade side masonry.
    for _, side in {-1,1} do
        part(decor,"Upper facade masonry",Vector3.new(side*13.75,20.96,15),Vector3.new(16.5,10.03,2.4),stone,Enum.Material.Cobblestone,true)
        -- Stepped masonry spandrels close the rectangular doorway corners without blocking its arch.
        for row=0,15 do
            local y=7.2+(row+0.5)*0.55
            local t=1-math.max(0,1-(y-7.2)/8.6)^(1/1.4)
            local opening=5.5*(1-t^1.58)+0.20
            local width=math.max(0.05,5.5-opening)
            if width>0.08 then
                part(decor,"Portal masonry spandrel",Vector3.new(side*(opening+width/2),y,15),Vector3.new(width,0.56,2.35),stone,Enum.Material.Cobblestone,true)
            end
        end
        -- Wall-mounted entry lanterns, brackets join the facade instead of floating in air.
        local at=Vector3.new(side*10.2,7.0,17.0)
        beam(decor,"Entry lantern wall bracket",Vector3.new(at.X,7.65,16.1),Vector3.new(at.X,7.65,17),0.18,0.18,iron,Enum.Material.Metal)
        beam(decor,"Lantern hanger",at+Vector3.new(0,0.4,0),at+Vector3.new(0,0.65,0),0.12,0.12,iron,Enum.Material.Metal)
        light(decor,"Church entry lantern",at,22,1.8)
        for _, z in {8,-4,-16,-28,-40,-52} do
            -- Solid backing and blue glass fill the residual clerestory gaps; original pane mosaics remain visible from inside.
            local x=side*21.2
            part(decor,"Lancet upper infill",Vector3.new(x,18.4,z),Vector3.new(1.9,0.62,6.75),stone,Enum.Material.Cobblestone,true)
            part(decor,"Lancet sill infill",Vector3.new(x,8.14,z),Vector3.new(1.9,0.28,6.75),stone,Enum.Material.Cobblestone,true)
            local panel=part(decor,"Blue lancet glazing",Vector3.new(x,13.35,z),Vector3.new(0.22,10.2,6.68),Color3.fromRGB(52,90,139),Enum.Material.Glass,true)
            panel.Transparency=0.18
            part(decor,"Lancet inner molding",Vector3.new(x-side*1.08,8.05,z),Vector3.new(0.34,0.48,7.3),pale,Enum.Material.Limestone,false)
            -- Longitudinal arcade springing between existing columns; open below.
            if z>-52 then
                arch(decor,"Longitudinal arcade",Vector3.new(side*17.7,19.8,z-6),6,6.0,0.7,pale,true)
            end
            local sconce=Vector3.new(side*16.65,8.1,z)
            beam(decor,"Column sconce bracket",Vector3.new(side*17.7,8.65,z),Vector3.new(side*16.65,8.65,z),0.18,0.18,bronze,Enum.Material.Metal)
            light(decor,"Column lantern",sconce,17,1.15)
        end
        part(decor,"Interior upper stone band",Vector3.new(side*20.05,25.7,-20.5),Vector3.new(0.45,0.8,73),pale,Enum.Material.Limestone,false)
    end
    for _, z in {2,-22,-45} do chandelier(decor,z) end
    bellTower(decor)
end
local function shrub(parent,at,scale,index)
    for j=0,4 do
        local a=j*math.pi*0.4
        local size=Vector3.new(2.1,1.8,2.1)*scale
        local p=part(parent,"Garden shrub",at+Vector3.new(math.cos(a)*0.75*scale,0.8*scale,math.sin(a)*0.75*scale),size,green:Lerp(Color3.fromRGB(101,125,64),((index+j)%4)*0.13),Enum.Material.Grass,false,nil,Enum.PartType.Ball)
        p.CastShadow=true
    end
    for j=0,3 do
        local a=j*math.pi/2+index
        part(parent,"Pale garden blossom",at+Vector3.new(math.cos(a)*scale,1.45*scale,math.sin(a)*scale),Vector3.new(0.36,0.32,0.36),Color3.fromRGB(232,224,192),Enum.Material.SmoothPlastic,false,nil,Enum.PartType.Ball)
    end
end
function Sanctuary.garden(parent)
    local garden=folder(parent,"Church forecourt garden")
    part(garden,"Processional path foundation",Vector3.new(0,0.09,55.15),Vector3.new(15,0.4,57.7),stone,Enum.Material.Cobblestone,true)
    -- Low front fence at Z=47; fourteen-stud open central gateway; no side walls across market or chapel paths.
    for _, side in {-1,1} do
        local x=side*8.0
        part(garden,"Gate masonry post",Vector3.new(x,2.55,47),Vector3.new(1.8,5.1,1.8),stone,Enum.Material.Cobblestone,true)
        part(garden,"Gate pier cap",Vector3.new(x,5.18,47),Vector3.new(2.3,0.45,2.3),pale,Enum.Material.Limestone,true)
        beam(garden,"Gate lantern bracket",Vector3.new(x,4.2,47.8),Vector3.new(x,4.2,48.8),0.18,0.18,iron,Enum.Material.Metal)
        light(garden,"Gate lantern",Vector3.new(x,3.73,48.8),20,1.6)
        -- Open gate leaves run along the approach, not across its walking clearance.
        for j=0,6 do
            part(garden,"Open oak gate slat",Vector3.new(side*7.1,1.85,46-j*0.75),Vector3.new(0.2,3.5,0.25),wood,Enum.Material.Wood,true)
        end
        for _, y in {0.7,2.6} do
            part(garden,"Gate cross rail",Vector3.new(side*7.1,y,43.75),Vector3.new(0.32,0.23,4.9),wood,Enum.Material.Wood,true)
        end
        part(garden,"Low garden wall",Vector3.new(side*19.8,0.85,47),Vector3.new(21.5,1.7,1.1),stone,Enum.Material.Cobblestone,true)
        part(garden,"Garden wall coping",Vector3.new(side*19.8,1.8,47),Vector3.new(21.6,0.24,1.4),pale,Enum.Material.Limestone,true)
        for i=0,17 do
            part(garden,"Oak garden picket",Vector3.new(side*(9.5+i*1.2),2.65,47),Vector3.new(0.17,1.6,0.24),wood,Enum.Material.Wood,true)
        end
        for _, y in {2.24,3.12} do
            part(garden,"Garden fence rail",Vector3.new(side*19.8,y,47),Vector3.new(21.1,0.18,0.25),wood,Enum.Material.Wood,true)
        end
        part(garden,"End garden pier",Vector3.new(side*31,1.9,47),Vector3.new(1.7,3.8,1.7),stone,Enum.Material.Cobblestone,true)
        for _, z in {31,40} do
            local at=Vector3.new(side*8.5,0.15,z)
            part(garden,"Path lamp stone plinth",at+Vector3.new(0,0.9,0),Vector3.new(0.95,1.8,0.95),stone,Enum.Material.Cobblestone,true)
            part(garden,"Path lamp cap",at+Vector3.new(0,1.88,0),Vector3.new(1.24,0.22,1.24),pale,Enum.Material.Limestone,true)
            light(garden,"Grounded path lantern",at+Vector3.new(0,2.48,0),15,1.25)
        end
        -- Raised soil beds, distinct from the main stone processional path.
        part(garden,"Garden soil bed",Vector3.new(side*18.6,0.23,34.8),Vector3.new(13,0.46,6.2),Color3.fromRGB(82,75,50),Enum.Material.Ground,true)
        for i=0,3 do shrub(garden,Vector3.new(side*(13.6+i*3.2),0.48,34.8),0.88,i) end
        shrub(garden,Vector3.new(side*11.8,0.15,49.8),0.9,3)
        Scenery.tree(garden,Vector3.new(side*27,0.15,30.5),0.85,1)
        local bx=side*21
        part(garden,"Garden bench seat",Vector3.new(bx,1.48,41),Vector3.new(6.2,0.26,1.5),wood,Enum.Material.WoodPlanks,true)
        part(garden,"Garden bench back",Vector3.new(bx,2.25,41.65),Vector3.new(6.2,0.9,0.23),wood,Enum.Material.WoodPlanks,true)
        for _, dx in {-2.4,2.4} do
            part(garden,"Garden bench leg",Vector3.new(bx+dx,0.8,41),Vector3.new(0.5,1.4,1.12),wood,Enum.Material.Wood,true)
        end
    end
end
return Sanctuary
'''
new[doc]+='''\n\n### Update 17.2 - Church of Origins sanctuary and gardens\n\nRemoves the outer fortress gatehouse and curtain walls, retains the expanded church, altar and entrance stairs, closes facade masonry gaps, adds supported wall lanterns and three suspended chandeliers, longitudinal arcades and blue glazing. A low garden fence and open gate frame the path, with shrubs, trees and benches. A rear masonry belfry contains an original procedural hollow bronze bourdon with clapper; decorative only, no audio asset or ringing behavior. No quest, save or combat changes. Studio acceptance: check facade, stairs, altar line of sight, bell silhouette, garden access, market and chapel paths.\n'''
assert 7.1 - .2/2 > 5.3
assert 47-6*0.75 > 26.3
assert -66+7.5 < -57.5
if args.dry_run:
    for p in new: print('Would update:',p)
    print('Anchors and basic layout checks passed. No files changed.')
    sys.exit(0)
formatter=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
if not formatter.is_file(): sys.exit('StyLua missing. No files changed.')
backup=root/'.git'/'riftharvest-patch-backups'/('church-sanctuary-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for p in old:
    (backup/p).parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(root/p,backup/p)
try:
    for p,s in new.items(): (root/p).write_text(s,encoding='utf-8',newline='\n')
    subprocess.run([str(formatter),church,hollow,module],cwd=root,check=True)
except BaseException:
    for p in old: shutil.copy2(backup/p,root/p)
    (root/module).unlink(missing_ok=True)
    raise
print('Updated:',', '.join(new))
print('Backup:',backup)
print('Run python scripts/check.py. No commit or push performed.')
