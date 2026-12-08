#!/usr/bin/env python3
"""RiftHarvest 17.8.1: walkable outer fortress. Run in repo root after 17.7."""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys
M='src/server/FallenKingdom.luau'
W='src/server/World.luau'
D='docs/WILDLANDS.md'
MARK='[Origins17.8.1]'
PATCH=r'''-- Outer defenses: the royal citadel still uses the original wall/tower helpers.
local walkY = 24
local halfTower = 13
local function masonry(parent, name, x, y, z, w, h, d, tint)
    return block(parent, name, x, y, z, w, h, d, tint, Enum.Material.Cobblestone, true)
end
-- A continuous solid deck, with parapets at the edges rather than across the walk.
local function rampart(parent, a, b, seed)
    local len = (b-a).Magnitude
    assert(len>0, "Rampart segment must have positive length")
    local frame = CFrame.lookAt((a+b)/2,b)
    local function p(name,x,y,z,w,h,d,tint,mat,solid)
        return part(parent,name,frame*CFrame.new(x,y,z),Vector3.new(w,h,d),tint,mat,solid)
    end
    p("Battered wall foundation",0,1,0,16,6,len,dark,Enum.Material.Cobblestone,true)
    p("Receding masonry base",0,4.5,0,14,5,len,stone,Enum.Material.Cobblestone,true)
    p("Thick curtain wall",0,14.5,0,12,19,len,stone,Enum.Material.Cobblestone,true)
    p("Continuous rampart deck",0,23.5,0,12,1,len,trim,Enum.Material.Cobblestone,true)
    -- Split the parapet precisely at each stair landing; all other sections are protected.
    local count = math.ceil(len/3)
    local step = len/count
    for i=0,count-1 do
        local localZ = -len/2+(i+0.5)*step
        for _,side in {-1,1} do
            local edge = frame:PointToWorldSpace(Vector3.new(side*5.35,0,localZ))
            local onSide = math.abs(a.X-b.X)<0.01 and math.abs(a.X)==176
            local inner = onSide and math.abs(edge.X)<176
            local function parapet(lo,hi)
                local span=hi-lo
                if span<0.01 then return end
                local mid=(lo+hi)/2
                p("Rampart edge parapet",side*5.35,25.35,mid,1.3,2.7,span,stone,Enum.Material.Cobblestone,true)
                if span>=1.5 and (i+seed)%2==0 and (i+seed)%13~=0 then
                    p("Weathered merlon",side*5.35,27.35,mid,1.45,1.3,math.min(2.5,span),trim,Enum.Material.Cobblestone,true)
                end
            end
            local lo,hi=localZ-step/2,localZ+step/2
            if inner then
                local intervals={{lo,hi}}
                for _,landingZ in {-32,206} do
                    local c=frame:PointToObjectSpace(Vector3.new(a.X,0,landingZ)).Z
                    local remaining={}
                    for _,span in intervals do
                        if span[1]<c-3 then table.insert(remaining,{span[1],math.min(span[2],c-3)}) end
                        if span[2]>c+3 then table.insert(remaining,{math.max(span[1],c+3),span[2]}) end
                    end
                    intervals=remaining
                end
                for _,span in intervals do parapet(span[1],span[2]) end
            else
                parapet(lo,hi)
            end
        end
    end
    -- Projecting corbels and a narrow exterior stone course suggest the old machicolations.
    local bays=math.max(1,math.floor(len/6))
    for i=0,bays-1 do
        local z=-len/2+(i+0.5)*len/bays
        p("Rampart corbel",-6.4,21.1,z,2.0,2.6,1.5,dark,Enum.Material.Cobblestone,false)
        p("Rampart corbel",6.4,21.1,z,2.0,2.6,1.5,dark,Enum.Material.Cobblestone,false)
        if i%3==0 then
            p("Weathered wall facing",-6.04,9+(i%4)*2,z,0.15,2.1,3.8,trim,Enum.Material.Cobblestone,false)
            p("Weathered wall facing",6.04,9+(i%4)*2,z,0.15,2.1,3.8,trim,Enum.Material.Cobblestone,false)
        end
    end
end
-- Square projecting bastions. The roof is a continuous lookout at the same level as the curtain walls.
-- The lower shell is hollow; internal floors/stairs are reserved for phase 17.8.2.
local function walkTower(parent, at, links, entranceSide, entranceOffset, seed)
    local t=folder(parent,"Hollow bastion and accessible lookout")
    local x,z=at.X,at.Z
    local function p(name,dx,y,dz,w,h,d,tint)
        return masonry(t,name,x+dx,y,z+dz,w,h,d,tint)
    end
    p("Bastion foundation",0,-0.9,0,26,2.3,26,dark)
    p("Bastion lookout deck",0,23.4,0,26,1.2,26,trim)
    -- Sides ordered N, E, S, W. Local along coordinate is X for N/S and Z for E/W.
    for index=1,4 do
        local alongX=index==1 or index==3
        local side=if index==1 or index==4 then -1 else 1
        local function face(name,along,y,length,h,tint,thickness,edge)
            if alongX then
                p(name,along,y,side*edge,length,h,thickness,tint)
            else
                p(name,side*edge,y,along,thickness,h,length,tint)
            end
        end
        if index==entranceSide then
            local lo,hi=entranceOffset-2.8,entranceOffset+2.8
            local left,right=lo+halfTower,halfTower-hi
            face("Bastion entrance side",(-halfTower+lo)/2,11.4,left,22.8,stone,2.6,11.7)
            face("Bastion entrance side",(hi+halfTower)/2,11.4,right,22.8,stone,2.6,11.7)
            face("Bastion door lintel and wall",entranceOffset,15.4,5.6,14.8,stone,2.6,11.7)
        else
            face("Hollow bastion stone shell",0,11.4,26,22.8,stone,2.6,11.7)
        end
        -- A wall connection has a full 12-stud opening in the lookout parapet.
        for i=-5,5 do
            local along=i*2.35
            if not links[index] or math.abs(along)>6.8 then
                face("Lookout parapet",along,25.35,2.37,2.7,stone,1.3,12.35)
                if (i+index+seed)%2==0 then
                    face("Bastion crown merlon",along,28.0,1.9,2.6,trim,1.65,12.2)
                end
            end
        end
    end
    lantern(t,at+Vector3.new(0,4,0))
    -- Keep the lookout open: no solid roof or central battlements obstruct the deck.
end
local function walkGate(parent, at, yaw, title)
    local g=folder(parent,title)
    local frame=CFrame.new(at)*CFrame.Angles(0,yaw,0)
    local function p(name,x,y,z,w,h,d,tint,mat,solid,roll)
        return part(g,name,frame*CFrame.new(x,y,z)*CFrame.Angles(0,0,roll or 0),Vector3.new(w,h,d),tint,mat,solid)
    end
    -- Tower positions are the same as 17.6. The bridge joins their decks at Y=24.
    p("Traversable gatehouse bridge",0,22.5,0,18,3,12,stone,Enum.Material.Cobblestone,true)
    for _,side in {-1,1} do
        p("Bridge parapet",0,25.35,side*5.35,18,2.7,1.3,stone,Enum.Material.Cobblestone,true)
        for i=-2,2 do
            p("Bridge merlon",i*3.6,27.35,side*5.35,2.2,1.3,1.45,trim,Enum.Material.Cobblestone,true)
        end
        -- Arch band on both faces; a full-height open passage remains underneath.
        for i=0,11 do
            local a=(i+0.5)*math.pi/12
            local ax=8.7*math.cos(a)
            local ay=10+8.7*math.sin(a)
            p("Gate arch voussoir",ax,ay,side*4.7,2.2,2.1,2.6,trim,Enum.Material.Cobblestone,true,a-math.pi/2)
            local top=ay+1.1
            if top<21 then
                p("Arch spandrel",ax,(top+21)/2,side*4.7,2.4,21-top,2.6,stone,Enum.Material.Cobblestone,true)
            end
        end
        p("Gate arch jamb",side*8.25,5,0,1.5,10,10,trim,Enum.Material.Limestone,true)
        p("Faded royal banner",side*22,15.5,13.12,5,9,0.18,cloth,Enum.Material.Fabric,false)
        p("Royal banner emblem",side*22,16,13.25,0.28,4,0.1,gold,Enum.Material.Metal,false)
        p("Royal banner emblem",side*22,16.2,13.25,2.6,0.28,0.1,gold,Enum.Material.Metal,false)
        lantern(g,frame:PointToWorldSpace(Vector3.new(side*10,6,6.4)))
    end
    for i=-3,3 do
        p("Raised portcullis bar",i*2.1,19.9,0,0.22,2.2,0.22,iron,Enum.Material.Metal,false)
    end
    p("Raised portcullis cross rail",0,20.4,0,15,0.25,0.25,iron,Enum.Material.Metal,false)
end
local function wallStairs(parent, side, startZ)
    local s=folder(parent,"Ground to rampart stone stair")
    local x=side*166
    -- 48 treads: half-stud rise, one-stud run. Support extends below existing grade.
    for i=1,48 do
        local top=i*0.5
        masonry(s,"Stone stair tread",x,(top-0.9)/2,startZ+i-0.5,8,top+0.9,1.02,stone)
    end
    local endZ=startZ+48
    local landingZ=endZ+3
    masonry(s,"Connected stair landing",side*169.5,23.5,landingZ,15,1,6,trim)
    masonry(s,"Landing end guard",side*166,25.35,landingZ+2.65,8,2.7,0.7,stone)
    masonry(s,"Landing inner guard",side*162.35,25.35,landingZ,0.7,2.7,6,stone)
    -- Sloping rail on both sides, outside the walking width. End before the turn onto the wall.
    for _,edge in {-1,1} do
        local a=Vector3.new(x+edge*4.2,1.8,startZ)
        local b=Vector3.new(x+edge*4.2,25.8,endZ)
        local cf=CFrame.lookAt((a+b)/2,b)
        part(s,"Stone stair side rail",cf,Vector3.new(0.65,1.5,(b-a).Magnitude),trim,Enum.Material.Cobblestone,true)
        for i=0,6 do
            local z=startZ+i*7.5
            masonry(s,"Stair rail support",x+edge*4.2,i*3.75+0.85,z,0.65,1.7,0.65,stone)
        end
    end
    lantern(s,Vector3.new(x-side*4.8,3,startZ+1))
end
local function defenses(parent)
    local walls=folder(parent,"Fallen kingdom outer fortifications")
    local function v(x,z) return Vector3.new(x,0,z) end
    -- These axes match Update 17.6, including all four existing cardinal roads.
    for _,z in {-220,244} do
        local nodes={-176,-100,-22,22,100,176}
        for i=1,#nodes-1 do
            if i~=3 then rampart(walls,v(nodes[i]+halfTower,z),v(nodes[i+1]-halfTower,z),i) end
        end
        for i=2,#nodes-1 do
            walkTower(walls,v(nodes[i],z),{false,true,false,true},if z<0 then 3 else 1,0,i)
        end
        walkGate(walls,v(0,z),if z<0 then math.pi else 0,if z<0 then "Northern ruined gatehouse" else "Southern royal gatehouse")
    end
    for _,x in {-176,176} do
        local nodes={-220,-104,-7,37,128,244}
        for i=1,#nodes-1 do
            if i~=3 then rampart(walls,v(x,nodes[i]+halfTower),v(x,nodes[i+1]-halfTower),i+3) end
        end
        for i,z in nodes do
            local links={i>1,false,i<#nodes,false}
            local inward=if x<0 then 2 else 4
            if i==1 or i==#nodes then links[inward]=true end
            local offset=if i==1 then 9.5 elseif i==#nodes then -9.5 else 0
            walkTower(walls,v(x,z),links,inward,offset,i)
        end
        walkGate(walls,v(x,15),if x<0 then -math.pi/2 else math.pi/2,if x<0 then "Western gatehouse" else "Eastern gatehouse")
        wallStairs(walls,if x<0 then -1 else 1,-83)
        wallStairs(walls,if x<0 then -1 else 1,155)
    end
    -- Retain the previous material-only road extensions, no height edits.
    for _,span in {{228,264},{-240,-192}} do
        local region=Region3.new(Vector3.new(-8,-8,span[1]),Vector3.new(8,4,span[2]))
        workspace.Terrain:ReplaceMaterial(region,4,Enum.Material.Grass,Enum.Material.Ground)
    end
    print("[Origins17.8.1] Four stairs, connected outer ramparts, hollow bastions and four traversable gate bridges generated")
end

'''

def transform(src):
    if MARK in src: raise ValueError('17.8.1 already installed')
    if '[Origins17.6]' not in src: raise ValueError('Expected 17.6 FallenKingdom source')
    match=re.search(r'(?ms)^local function gate\(parent,\s*at,\s*yaw,\s*title\).*?(?=^local function citadel\(parent\))',src)
    if not match or len(re.findall(r'(?m)^local function defenses\(parent\)',src))!=1:
        raise ValueError('Expected original outer gate/defenses functions; refusing to overwrite a modified fortress')
    for token in ('-220','244','-176','176','Raised portcullis','Fallen kingdom outer fortifications'):
        if token not in match.group(): raise ValueError('Original defense anchor missing: '+token)
    return src[:match.start()]+PATCH+src[match.end():]

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--dry-run',action='store_true');args=p.parse_args()
    root=Path.cwd(); paths=(M,D)
    required=(M,D,W,'src/server/CentralFracture.luau')
    missing=[p for p in required if not (root/p).is_file()]
    if not (root/'.git').exists() or missing: sys.exit('Run in C:\\RiftHarvest after 17.7. Missing: '+', '.join(missing))
    old=(root/M).read_text(encoding='utf-8'); world=(root/W).read_text(encoding='utf-8')
    if 'FallenKingdom.build(self)' not in world or 'CentralFracture.build(self, World)' not in world: sys.exit('17.6/17.7 world hooks missing; no files changed.')
    if MARK in old: print('Update 17.8.1 already installed; no files changed.');return
    try: new=transform(old)
    except ValueError as e: sys.exit(str(e)+'; no files changed.')
    doc=(root/D).read_text(encoding='utf-8')+'\n\n### Update 17.8.1 - Accessible outer ramparts\n\nOuter defenses retain the four 17.6 gate coordinates. Curtain walls have 24-stud-high continuous decks, edge parapets, corbels and 16-stud foundations. Four 48-tread stairs connect the meadow to the ramparts and all four gate bridges and bastion lookout decks. Bastion lower shells are hollow with ground entrances, but multistory tower interiors, bent gate passages, moats and the explorable citadel are later phases. No new terrain elevation, gameplay mechanics, or church/cave/plaza changes.\n'
    print('PASS: 17.6/17.7 hooks and original fortress anchors found.')
    print('PASS: only outer defense functions replaced; original citadel, ridges, market and portal code retained.')
    for path in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+path)
    if args.dry_run: return
    fmt=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
    compiler=root/'.tools'/('luau-compile.exe' if sys.platform=='win32' else 'luau-compile')
    if not fmt.is_file() or not compiler.is_file(): sys.exit('Missing local StyLua or Luau compiler; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('ramparts-1781-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for path in paths:
        (backup/path).parent.mkdir(parents=True,exist_ok=True);shutil.copy2(root/path,backup/path)
    try:
        (root/M).write_text(new,encoding='utf-8',newline='\n');(root/D).write_text(doc,encoding='utf-8',newline='\n')
        for _ in range(2): subprocess.run([str(fmt),M],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',M],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',M],cwd=root,check=True)
    except BaseException:
        for path in paths: shutil.copy2(backup/path,root/path)
        print('Install failed; original files restored.',file=sys.stderr);raise
    print('SUCCESS: Update 17.8.1 installed; backup:',backup)
    print('Run python scripts/check.py and rebuild in a new Studio file. No commit or push performed.')
if __name__=='__main__':main()
