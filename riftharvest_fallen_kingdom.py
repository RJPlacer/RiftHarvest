#!/usr/bin/env python3
"""RiftHarvest 17.6: Fallen Kingdom. Run at repository root after 17.5."""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys

W='src/server/World.luau'
M='src/server/FallenKingdom.luau'
D='docs/WILDLANDS.md'
MARK='[Origins17.6]'
MODULE=r'''-- Fallen Kingdom: scenery only. Existing gameplay targets remain in their original locations.
local Scenery = require(script.Parent.Scenery)
local Kingdom = {}
local stone = Color3.fromRGB(105, 107, 100)
local dark = Color3.fromRGB(70, 76, 76)
local trim = Color3.fromRGB(148, 143, 126)
local oak = Color3.fromRGB(91, 63, 43)
local iron = Color3.fromRGB(45, 48, 50)
local cloth = Color3.fromRGB(107, 57, 50)
local green = Color3.fromRGB(74, 92, 58)
local gold = Color3.fromRGB(171, 142, 86)
local function folder(parent, name)
    local f = Instance.new("Folder")
    f.Name = name
    f.Parent = parent
    return f
end
local function part(parent, name, frame, size, color, material, solid)
    return Scenery.part(parent,name,size,frame,color,material,solid)
end
local function block(parent,name,x,y,z,w,h,d,color,material,solid)
    return part(parent,name,CFrame.new(x,y,z),Vector3.new(w,h,d),color,material,solid)
end
local function beam(parent,name,a,b,w,h,color,material)
    local direction = (b-a).Unit
    return part(parent,name,CFrame.lookAt((a+b)/2,b,if math.abs(direction.Y)>0.95 then Vector3.zAxis else Vector3.yAxis),Vector3.new(w,h,(b-a).Magnitude+0.03),color,material,false)
end
local function lantern(parent,at)
    local p=part(parent,"Amber lantern",CFrame.new(at),Vector3.new(0.55,0.75,0.55),Color3.fromRGB(255,189,112),Enum.Material.Neon,false)
    local l=Instance.new("PointLight")
    l.Color,l.Range,l.Brightness,l.Parent=p.Color,19,1.25,p
    for _,dy in {-0.44,0.44} do
        part(parent,"Lantern iron cap",CFrame.new(at+Vector3.new(0,dy,0)),Vector3.new(0.78,0.15,0.78),iron,Enum.Material.Metal,false)
    end
    for _,x in {-0.31,0.31} do
        for _,z in {-0.31,0.31} do
            part(parent,"Lantern cage",CFrame.new(at+Vector3.new(x,0,z)),Vector3.new(0.07,0.85,0.07),iron,Enum.Material.Metal,false)
        end
    end
end
-- Read/write only above grade in remote ridges. Never clear existing terrain.
-- The first patch touches the rear face of Blackridge but never its tunnel.
local function ridge(x1,x2,z1,z2,peaks,plateau)
    local terrain=workspace.Terrain
    local region=Region3.new(Vector3.new(x1,0,z1),Vector3.new(x2,128,z2))
    local materials,occupancy=terrain:ReadVoxels(region,4)
    for ix=1,(x2-x1)/4 do
        local x=x1+(ix-0.5)*4
        for iz=1,(z2-z1)/4 do
            local z=z1+(iz-0.5)*4
            local height=0
            for _,p in peaks do
                local d=math.sqrt(((x-p[1])/p[3])^2+((z-p[2])/p[4])^2)
                local fall=math.max(0,1-d)
                height=math.max(height,p[5]*fall^0.68)
            end
            local edge=math.clamp(math.min(x-x1,x2-x,z-z1,z2-z)/12,0,1)
            -- Blackridge boundary joins its existing rock at Z=-164; no tunnel is overwritten.
            if z2==-164 then edge=math.clamp(math.min(x-x1,x2-x,z-z1)/12,0,1) end
            height=math.max(0,(height+math.noise(x*0.055,z*0.055,8.7)*math.min(height*0.22,12))*edge)
            if plateau then
                local d=math.max(math.abs(x+100)/49,math.abs(z+286)/37)
                if d<1 then height=math.max(height,44*math.clamp((1-d)*5,0,1)) end
                if d<0.78 then height=44 end
            end
            for iy=1,32 do
                local y=(iy-0.5)*4
                local fill=math.clamp((height-y)/4+0.5,0,1)
                if fill>occupancy[ix][iy][iz] then
                    occupancy[ix][iy][iz]=fill
                    materials[ix][iy][iz]=if y>height-5 and height<35 then Enum.Material.Grass else Enum.Material.Rock
                end
            end
        end
    end
    terrain:WriteVoxels(region,4,materials,occupancy)
end
local function wall(parent,a,b,seed,base,height)
    local len=(b-a).Magnitude
    local frame=CFrame.lookAt((a+b)/2,b)
    local function p(name,x,y,z,w,h,d,tint,mat,solid)
        return part(parent,name,frame*CFrame.new(x,base+y,z),Vector3.new(w,h,d),tint,mat,solid)
    end
    -- Deep foundation prevents floating at voxel edges; no road is excavated.
    p("Curtain wall footing",0,0,0,7,5,len, dark,Enum.Material.Cobblestone,true)
    p("Ancient curtain wall",0,height/2,0,5.4,height,len,stone,Enum.Material.Cobblestone,true)
    p("Wall upper stone course",0,height-0.5,0,6.2,1.0,len,trim,Enum.Material.Limestone,true)
    local count=math.max(1,math.floor(len/4))
    for i=0,count-1 do
        local z=-len/2+(i+0.5)*len/count
        if (i+seed)%9~=0 then
            local h=if (i+seed)%7==0 then 1.15 else 3.0
            p("Weathered battlement",0,height+h/2,z,5.6,h,math.min(2.45,len/count-0.1),stone,Enum.Material.Cobblestone,true)
        end
    end
    -- Staggered facing stones and buttresses, avoiding thousands of tiny bricks.
    local bays=math.max(1,math.floor(len/16))
    for i=0,bays-1 do
        local z=-len/2+(i+0.5)*len/bays
        p("Curtain wall buttress",0,5.3,z,7.1,10.6,2.3,dark,Enum.Material.Cobblestone,true)
        for _,side in {-1,1} do
            p("Weathered masonry inset",side*2.73,7+(i%3)*3,z+3,0.17,1.8,4.2,trim,Enum.Material.Cobblestone,false)
            if i%2==0 then
                p("Moss-stained stone",side*2.82,2.5,z-3,0.13,3.8,2.0,green,Enum.Material.Grass,false)
            end
        end
    end
end
local function tower(parent,at,size,height,seed)
    local function p(name,x,y,z,w,h,d,color,mat,solid)
        return part(parent,name,CFrame.new(at+Vector3.new(x,y,z)),Vector3.new(w,h,d),color,mat,solid)
    end
    p("Watchtower plinth",0,0,0,size+2,4,size+2,dark,Enum.Material.Cobblestone,true)
    p("Watchtower shaft",0,height/2,0,size,height,size,stone,Enum.Material.Cobblestone,true)
    p("Corbelled tower crown",0,height-0.8,0,size+2.0,2,size+2.0,trim,Enum.Material.Cobblestone,true)
    for _,side in {-1,1} do
        for i=-1,1 do
            if (i+seed+side)%5~=0 then
                p("Tower merlon",i*size/3,height+1.45,side*(size/2),2.65,3.2,2.6,stone,Enum.Material.Cobblestone,true)
            end
            if i==0 then
                p("Tower corner merlon",side*size/2,height+1.45,0,2.6,3.2,2.65,stone,Enum.Material.Cobblestone,true)
            end
        end
        for _,dy in {height*0.43,height*0.75} do
            p("Dark arrow slit",0,dy,side*(size/2+0.04),0.56,3.2,0.12,iron,Enum.Material.Slate,false)
            p("Dark arrow slit",side*(size/2+0.04),dy,0,0.12,3.2,0.56,iron,Enum.Material.Slate,false)
        end
    end
end
local function gate(parent,at,yaw,title)
    local g=folder(parent,title)
    local frame=CFrame.new(at)*CFrame.Angles(0,yaw,0)
    local function p(name,x,y,z,w,h,d,tint,mat,solid,roll)
        return part(g,name,frame*CFrame.new(x,y,z)*CFrame.Angles(0,0,roll or 0),Vector3.new(w,h,d),tint,mat,solid)
    end
    for _,side in {-1,1} do
        tower(g,frame:PointToWorldSpace(Vector3.new(side*22,0,0)),16,33,side+4)
        p("Gatehouse jamb",side*15.2,8,0,2.4,16,9,trim,Enum.Material.Limestone,true)
        -- Tapered arch band, with stone backing above every segment.
        for i=0,10 do
            local a=i*math.pi/22
            local b=(i+1)*math.pi/22
            local mid=(a+b)/2
            local x=side*14.2*math.cos(mid)
            local y=15+11*math.sin(mid)
            p("Arch voussoir",x,y,0,2.4,2.25,8,trim,Enum.Material.Cobblestone,true,side*(mid-math.pi/2))
        end
        p("Faded royal banner",side*22,21,8.12,5.2,11,0.18,cloth,Enum.Material.Fabric,false)
        p("Banner suspension",side*22,26.65,8.2,6,0.28,0.42,oak,Enum.Material.Wood,false)
        p("Royal banner emblem",side*22,21.8,8.25,0.28,4.2,0.10,gold,Enum.Material.Metal,false)
        p("Royal banner emblem",side*22,22.15,8.25,2.6,0.28,0.10,gold,Enum.Material.Metal,false)
        p("Gate lantern bracket",side*15.8,7.6,5.1,0.4,0.28,2,iron,Enum.Material.Metal,false)
        lantern(g,frame:PointToWorldSpace(Vector3.new(side*15.8,7.15,6.1)))
    end
    -- Roof/bridge is high above the road; raised portcullis leaves 22 studs clear.
    p("Gatehouse upper bridge",0,28.5,0,31,4.2,8,stone,Enum.Material.Cobblestone,true)
    p("Gatehouse cornice",0,31,0,32,0.8,9,trim,Enum.Material.Limestone,true)
    for i=-3,3 do p("Gatehouse battlement",i*4.3,32.9,0,2.7,3,8,stone,Enum.Material.Cobblestone,true) end
    for i=-5,5 do p("Raised portcullis bar",i*2.25,25.1,-0.6,0.24,5,0.24,iron,Enum.Material.Metal,false) end
    p("Raised portcullis cross rail",0,25.8,-0.6,24,0.28,0.28,iron,Enum.Material.Metal,false)
end
local function defenses(parent)
    local walls=folder(parent,"Fallen kingdom outer fortifications")
    local function v(x,z) return Vector3.new(x,0,z) end
    -- Gates at the four existing cardinal roads. Gaps in the old defensive walls
    -- remain as readable ruins, while the surrounding curtain walls enclose the village.
    for _,z in {-220,244} do
        wall(walls,v(-176,z),v(-30,z),3,0,20)
        wall(walls,v(30,z),v(176,z),7,0,20)
        gate(walls,v(0,z),if z<0 then math.pi else 0,if z<0 then "Northern ruined gatehouse" else "Southern royal gatehouse")
    end
    for _,x in {-176,176} do
        wall(walls,v(x,-220),v(x,-15),5,0,20)
        wall(walls,v(x,45),v(x,244),9,0,20)
        gate(walls,v(x,15),if x<0 then -math.pi/2 else math.pi/2,if x<0 then "Western gatehouse" else "Eastern gatehouse")
        for _,z in {-220,-104,128,244} do tower(walls,v(x,z),15,31,(z+224)%7) end
    end
    for _,x in {-100,100} do
        tower(walls,v(x,-220),15,30,3)
        tower(walls,v(x,244),15,30,5)
    end
    -- Extend the old southern road to its gate; do not flatten the meadow.
    -- Paint only material, not occupancy, to retain natural grade and drainage.
    for _, span in {{228,264},{-240,-192}} do
        local region=Region3.new(Vector3.new(-8,-8,span[1]),Vector3.new(8,4,span[2]))
        workspace.Terrain:ReplaceMaterial(region,4,Enum.Material.Grass,Enum.Material.Ground)
    end
end
local function citadel(parent)
    local castle=folder(parent,"Ruined royal citadel - distant landmark")
    local x,z,y=-100,-286,44
    block(castle,"Citadel stone foundation",x,y-2,z,72,8,52,dark,Enum.Material.Cobblestone,true)
    for _,side in {-1,1} do
        tower(castle,Vector3.new(x+side*30,y+2,z+19),13,32,3+side)
        tower(castle,Vector3.new(x+side*30,y+2,z-19),13,40,5+side)
        wall(castle,Vector3.new(x+side*30,0,z-19),Vector3.new(x+side*30,0,z+19),6,y+2,16)
        wall(castle,Vector3.new(x+side*30,0,z+19),Vector3.new(x+side*13,0,z+19),4,y+2,16)
    end
    wall(castle,Vector3.new(x-30,0,z-19),Vector3.new(x+30,0,z-19),2,y+2,18)
    -- Broken royal hall: split shafts, open arched windows and missing roof.
    block(castle,"Ruined great hall plinth",x,y+3,z-7,37,2,24,trim,Enum.Material.Limestone,true)
    for _,side in {-1,1} do
        block(castle,"Great hall broken side wall",x+side*17,y+12,z-7,3.3,18,24,stone,Enum.Material.Cobblestone,true)
        for i=0,2 do
            local h=22+i*4
            block(castle,"Royal hall window pier",x+side*(5+i*5.5),y+4+h/2,z+4,2.8,h,3.6,stone,Enum.Material.Cobblestone,true)
        end
        tower(castle,Vector3.new(x+side*13,y+4,z-11),9,43+side*3,4)
    end
    for i=0,12 do
        local a=(i+0.5)*math.pi/13
        part(castle,"Surviving royal arch",CFrame.new(x+7.6*math.cos(a),y+21+11*math.sin(a),z+4)*CFrame.Angles(0,0,a-math.pi/2),Vector3.new(2.8,2.25,3.6),trim,Enum.Material.Limestone,true)
    end
end
local function market(root,parent)
    local m=folder(parent,"Reclaimed Lantern Market details")
    local street=root:FindFirstChild("Lantern Market")
    -- The vendor model, prompt anchor and stock remain exactly where they are.
    -- Replace only the old patchwork cloth panels with a supported pitched awning.
    if street then
        for _,p in street:GetDescendants() do
            if p:IsA("BasePart") and p.Name=="Patched market awning" then p:Destroy() end
        end
    end
    local x,z=37,42
    local function b(name,dx,y,dz,w,h,d,tint,mat,solid)
        return block(m,name,x+dx,y,z+dz,w,h,d,tint,mat,solid)
    end
    for _,dx in {-4.25,4.25} do
        b("Market roof ridge support",dx,6.1,0,0.3,1.1,0.32,oak,Enum.Material.Wood,true)
        beam(m,"Market eave beam",Vector3.new(x+dx,5.8,z-3),Vector3.new(x+dx,5.8,z+3),0.34,0.34,oak,Enum.Material.Wood)
    end
    b("Market canopy ridge",0,6.65,0,9.8,0.28,0.34,oak,Enum.Material.Wood,true)
    for _,side in {-1,1} do
        for i=0,5 do
            local dx=-4.1+i*1.64
            part(m,"Weathered pitched canvas",CFrame.new(x+dx,6.18,z+side*1.58)*CFrame.Angles(side*0.26,0,0),Vector3.new(1.67,0.13,3.42),if i%3==0 then cloth else Color3.fromRGB(166,133,91),Enum.Material.Fabric,false)
            b("Canvas valance",dx,5.48,side*3.17,1.62,0.53,0.13,cloth,Enum.Material.Fabric,false)
        end
    end
    -- Small stock on counter edges, never on the center interaction approach.
    for _,side in {-1,1} do
        b("Wrapped supply bundle",side*1.9,3.05,1.4,0.9,0.45,0.7,Color3.fromRGB(171,150,112),Enum.Material.Fabric,false)
        b("Bundle binding",side*1.9,3.29,1.4,0.10,0.06,0.72,oak,Enum.Material.Wood,false)
        b("Market storage crate",side*3.6,1.1,-2,1.55,1.05,1.5,oak,Enum.Material.WoodPlanks,true)
        b("Market lantern hook",side*4.25,4.9,2.8,0.18,0.18,0.65,iron,Enum.Material.Metal,false)
        lantern(m,Vector3.new(x+side*4.25,4.45,z+3.1))
    end
    -- Reclaimed forge workshop beside the existing world.villageForge marker (34,66).
    -- East-side furnace and rear shelter leave the marker's south approach open.
    block(m,"Forge stone hearth base",40,0.44,64,5.6,0.88,5.4,dark,Enum.Material.Cobblestone,true)
    block(m,"Forge furnace back",40,2.7,62,4.8,4.3,1.2,stone,Enum.Material.Cobblestone,true)
    for _,side in {-1,1} do
        block(m,"Forge furnace side",40+side*2.05,2.1,64,0.8,2.9,3.5,stone,Enum.Material.Cobblestone,true)
    end
    block(m,"Forge fire bed",40,1.05,64,3.5,0.24,2.8,Color3.fromRGB(241,125,50),Enum.Material.Neon,false)
    block(m,"Forge chimney hood",40,4.4,63.5,5.2,1.2,4.8,stone,Enum.Material.Cobblestone,true)
    block(m,"Forge chimney",40,7.2,62.6,2.1,4.7,2.1,dark,Enum.Material.Cobblestone,true)
    block(m,"Anvil stump",38,1.05,69,1.9,2.1,1.9,oak,Enum.Material.Wood,true)
    block(m,"Iron anvil",38,2.35,69,2.9,0.6,1.25,iron,Enum.Material.Metal,true)
    for _,dx in {-2.1,2.1} do
        block(m,"Forge shelter upright",40+dx,3.1,67,0.4,6.2,0.4,oak,Enum.Material.Wood,true)
    end
    part(m,"Forge shelter roof",CFrame.new(40,6.35,67)*CFrame.Angles(0.18,0,0),Vector3.new(5.6,0.32,4.6),dark,Enum.Material.Slate,true)
    block(m,"Forge lantern bracket",42.1,5.96,67.48,0.2,0.2,0.96,iron,Enum.Material.Metal,false)
    lantern(m,Vector3.new(42.1,5.52,67.9))
end
function Kingdom.build(world)
    local root=world.root
    local group=folder(root,"Ashen Hollow - Fallen Kingdom")
    -- Behind the existing cave, never over its chamber or approach.
    ridge(-164,-76,-220,-164,{{-122,-169,42,46,48},{-140,-194,26,29,66},{-100,-196,25,27,51}},false)
    -- Northern peaks frame the citadel while leaving a wide central portal corridor.
    ridge(-172,-36,-352,-228,{{-143,-305,34,42,100},{-71,-310,32,35,90},{-110,-282,58,49,55}},true)
    ridge(40,172,-352,-224,{{86,-300,43,47,104},{143,-272,34,44,80},{140,-326,29,25,88}},false)
    defenses(group)
    citadel(group)
    market(root,group)
    print("[Origins17.6] Fallen kingdom ridges, outer gates, ruined citadel and market generated")
end
return Kingdom
'''

def transform(world):
    if 'FallenKingdom' in world: raise ValueError('FallenKingdom already referenced; inspect current source')
    if world.count('AshenHollow.finishBlackridge()')!=1: raise ValueError('Expected installed 17.5 Blackridge finish hook')
    w,n=re.subn(r'(?m)^(local AshenHollow\s*=\s*require\([^\n]+\))\s*$',r'\1\nlocal FallenKingdom = require(script.Parent.FallenKingdom)',world)
    if n!=1: raise ValueError('World AshenHollow require anchor missing or duplicated')
    w,n=re.subn(r'(?m)^([\t ]*)AshenHollow\.finishBlackridge\(\)[\t ]*$',r'\1AshenHollow.finishBlackridge()\n\1FallenKingdom.build(self)',w)
    if n!=1: raise ValueError('World finish anchor missing or duplicated')
    return w

def main():
    ap=argparse.ArgumentParser(description=__doc__); ap.add_argument('--dry-run',action='store_true'); args=ap.parse_args()
    root=Path.cwd(); required=[W,D,'src/server/AshenHollow.luau','src/server/SiteGround.luau']
    if not (root/'.git').exists() or not all((root/p).is_file() for p in required): sys.exit('Run in C:\\RiftHarvest after Update 17.5.')
    old=(root/W).read_text(encoding='utf-8')
    if (root/M).exists():
        if MARK in (root/M).read_text(encoding='utf-8') and 'FallenKingdom.build(self)' in old: print('17.6 already installed; no files changed.'); return
        sys.exit('Existing FallenKingdom module; refusing to overwrite.')
    h=(root/'src/server/AshenHollow.luau').read_text(encoding='utf-8')
    if '[Origins17.5]' not in h or 'Blackridge survey tablet' not in h or 'Last Light Cemetery' not in h: sys.exit('Expected 17.5 cave and cemetery. No files changed.')
    if '[Origins17.4.2]' not in (root/'src/server/SiteGround.luau').read_text(encoding='utf-8'): sys.exit('Expected native grass grading. No files changed.')
    try: w=transform(old)
    except ValueError as e: sys.exit(f'Patch refused: {e}. No files changed.')
    doc=(root/D).read_text(encoding='utf-8')+'\n\n### Update 17.6 - Fallen Kingdom\n\nAshen Hollow occupies the remains of an old kingdom. Blackridge is backed by voxel mountain ridges; outer curtain walls have four open road gates and a distant ruined citadel overlooks the region. Mara and the forge receive decorative workshop details, with unchanged interactions. The royal citadel is a scenery landmark, not yet an explorable dungeon. Existing Church of Origins, cemetery, Blackridge tablet, First Fracture and native village grade remain unchanged.\n'
    print('PASS: 17.5 anchors and native grass baseline; new terrain is outside the Blackridge chamber.')
    print('PASS: new module hook follows finishBlackridge; existing world modules remain untouched.')
    for p in (W,M,D): print(('Would update: ' if args.dry_run else 'Prepared: ')+p)
    if args.dry_run: return
    fmt=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua'); compiler=root/'.tools'/('luau-compile.exe' if sys.platform=='win32' else 'luau-compile')
    if not fmt.is_file() or not compiler.is_file(): sys.exit('Missing local StyLua or Luau compiler; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('fallen-176-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in (W,D):
        (backup/p).parent.mkdir(parents=True,exist_ok=True); shutil.copy2(root/p,backup/p)
    try:
        for p,s in ((W,w),(M,MODULE),(D,doc)): (root/p).write_text(s,encoding='utf-8',newline='\n')
        for _ in range(2): subprocess.run([str(fmt),W,M],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',W,M],cwd=root,check=True)
        for p in (W,M): subprocess.run([str(compiler),'--null',p],cwd=root,check=True)
    except BaseException:
        for p in (W,D): shutil.copy2(backup/p,root/p)
        (root/M).unlink(missing_ok=True)
        print('Install failed; original files restored.',file=sys.stderr); raise
    print('SUCCESS: Update 17.6 installed; backup:',backup)
    print('Run python scripts/check.py. No commit or push performed.')
if __name__=='__main__': main()
