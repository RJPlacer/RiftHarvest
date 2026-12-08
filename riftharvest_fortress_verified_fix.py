#!/usr/bin/env python3
"""RiftHarvest 17.8.3.1 — audited fortress geometry repair for committed 17.8.3."""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys
M='src/server/FallenKingdom.luau'
S='src/server/Scenery.luau'
W='src/server/World.luau'
D='docs/WILDLANDS.md'
MARK='[Origins17.8.3.1]'
INTERIOR = '-- [Origins17.8.3.1] Revised bastion geometry, wide landings and verified ground.\n-- Local +Z faces the existing ground entrance. Roof remains at Y=24.\nlocal function towerInterior(parent, at, entranceSide)\n    local room = folder(parent, "Bastion stairs and guardrooms")\n    room:SetAttribute("FortressRevision", "17.8.3.1")\n    local yaw = ({math.pi, math.pi/2, 0, -math.pi/2})[entranceSide]\n    local frame = CFrame.new(at) * CFrame.Angles(0, yaw, 0)\n    local function p(name,x,y,z,w,h,d,tint,mat,solid)\n        return part(room,name,frame*CFrame.new(x,y,z),Vector3.new(w,h,d),tint,mat,solid)\n    end\n    local function floor(name,x1,x2,z1,z2,y)\n        p(name,(x1+x2)/2,y-0.5,(z1+z2)/2,x2-x1,1,z2-z1,trim,Enum.Material.Cobblestone,true)\n    end\n    local function guard(name,x1,z1,x2,z2,y)\n        local a = frame:PointToWorldSpace(Vector3.new(x1,y+1.25,z1))\n        local b = frame:PointToWorldSpace(Vector3.new(x2,y+1.25,z2))\n        part(room,name,CFrame.lookAt((a+b)/2,b),Vector3.new(0.28,2.5,(b-a).Magnitude),stone,Enum.Material.Cobblestone,true)\n    end\n    -- Ground flagstones cover the entire foundation, including the door threshold.\n    floor("Bastion ground flagstones",-13,13,-13,13,0.5)\n    -- Remove only native grass decoration and above-grade terrain inside this tower.\n    local terrain=workspace.Terrain\n    local groundRegion=Region3.new(at+Vector3.new(-15,-8,-15),at+Vector3.new(15,4,15)):ExpandToGrid(4)\n    terrain:ReplaceMaterial(groundRegion,4,Enum.Material.Grass,Enum.Material.Ground)\n    local clearance=Region3.new(at+Vector3.new(-13,0,-13),at+Vector3.new(13,36,13)):ExpandToGrid(4)\n    local materials,occupancy=terrain:ReadVoxels(clearance,4)\n    for i,column in materials do\n        for j,row in column do\n            for k,_ in row do\n                materials[i][j][k]=Enum.Material.Air\n                occupancy[i][j][k]=0\n            end\n        end\n    end\n    terrain:WriteVoxels(clearance,4,materials,occupancy)\n    -- Deck in four rectangles: a genuine stairwell opening, not a noncollidable roof.\n    -- The main roof and all four edge connections retain their original 26x26 footprint.\n    floor("Bastion lookout deck",-13,2.9,-13,13,24)\n    floor("Bastion lookout deck",9.5,13,-13,13,24)\n    floor("Bastion lookout deck",2.9,9.5,-13,-5.6,24)\n    floor("Bastion lookout deck",2.9,9.5,5.6,13,24)\n    guard("Roof stairwell edge",2.9,-5.6,2.9,5.6,24)\n    guard("Roof stairwell edge",9.5,-5.6,9.5,5.6,24)\n    guard("Roof stairwell edge",2.9,5.6,9.5,5.6,24)\n    -- No guard across the north/rear stair arrival at local Z=-5.6.\n    -- First flight ends at the rear Y=8 landing; second ends at front Y=16.\n    -- Each flight is 16 treads, 0.5 rise and 0.7 run, with 5.2 clear width before rails.\n    for flight=1,3 do\n        local x = (flight-2)*6.2\n        local base = (flight-1)*8\n        local direction = if flight==2 then 1 else -1\n        local start = -direction*5.6\n        for i=1,16 do\n            local top = base+i*0.5\n            local z = start+direction*(i-0.5)*0.7\n            p("Internal stone stair tread",x,top-0.25,z,5.2,0.5,0.72,stone,Enum.Material.Cobblestone,true)\n        end\n        for _,side in {-1,1} do\n            local railX=x+side*2.75\n            local a=frame:PointToWorldSpace(Vector3.new(railX,base+1.65,start))\n            local b=frame:PointToWorldSpace(Vector3.new(railX,base+9.65,-start))\n            part(room,"Stair handrail",CFrame.lookAt((a+b)/2,b),Vector3.new(0.28,0.4,(b-a).Magnitude),oak,Enum.Material.Wood,true)\n            for i=1,4 do\n                local n=(i-1)*4+1\n                p("Stair railing post",railX,base+n*0.5+0.75,start+direction*(n-0.5)*0.7,0.28,1.5,0.28,oak,Enum.Material.Wood,true)\n            end\n        end\n    end\n    -- Rear landing and east-side guardroom, above unused ground space.\n    floor("Lower guard landing",-10.4,10.4,-10.4,-5.6,8)\n    floor("Lower guardroom floor",3.2,10.4,-5.6,5.6,8)\n    guard("Lower guardroom parapet",3.2,-5.6,3.2,5.6,8)\n    guard("Lower guardroom parapet",3.2,5.6,10.4,5.6,8)\n    guard("Lower landing edge",-10.4,-5.6,-8.8,-5.6,8)\n    guard("Lower landing edge",-3.6,-5.6,-2.6,-5.6,8)\n    guard("Lower landing edge",2.6,-5.6,3.2,-5.6,8)\n    -- Upper guardroom sits over the first flight; its rear ceiling clearance is seven studs.\n    floor("Upper guard landing",-10.4,10.4,5.6,10.4,16)\n    floor("Upper guardroom floor",-10.4,-3.2,-5.6,5.6,16)\n    guard("Upper guardroom parapet",-3.2,-5.6,-3.2,5.6,16)\n    guard("Upper guardroom parapet",-10.4,-5.6,-3.2,-5.6,16)\n    guard("Upper landing edge",-3.2,5.6,-2.6,5.6,16)\n    guard("Upper landing edge",2.6,5.6,3.6,5.6,16)\n    guard("Upper landing edge",8.8,5.6,10.4,5.6,16)\n    local function towerLamp(x,y,z)\n        local fixture=folder(room,"Bastion wall lantern")\n        lantern(fixture,frame:PointToWorldSpace(Vector3.new(x,y,z)),8,0.55)\n        local light=fixture:FindFirstChildWhichIsA("PointLight",true)\n        if light then light.Shadows=true end\n    end\n    -- Furniture is against the sides, away from stairs, landings and doors.\n    for _,level in {{8,9.35},{16,-9.35}} do\n        local y,x=level[1],level[2]\n        p("Abandoned guard bench",x,y+0.7,1.8,1.35,1.4,3.1,oak,Enum.Material.WoodPlanks,false)\n        p("Weathered supply crate",x,y+0.9,-2.5,1.5,1.8,1.6,oak,Enum.Material.WoodPlanks,false)\n        for _,dz in {-3.1,-1.9} do\n            p("Crate iron strap",x,y+1.02,dz,1.56,1.85,0.12,iron,Enum.Material.Metal,false)\n        end\n        towerLamp(x,y+3.5,3.7)\n    end\n    -- One ground lamp beside the doorway, not beneath any flight.\n    towerLamp(9.6,3.5,9.4)\nend\n\n'
AUDIT = '-- Runtime evidence from the generated world, not just the source file.\nlocal function auditFortress(root, defensesFolder)\n    local towers,floors,treads,lamps,grassVoxels=0,0,0,0,0\n    for _,obj in defensesFolder:GetDescendants() do\n        if obj:IsA("Folder") and obj:GetAttribute("FortressRevision")=="17.8.3.1" then\n            towers+=1\n            local floorPart=obj:FindFirstChild("Bastion ground flagstones")\n            if floorPart and floorPart:IsA("BasePart") and floorPart.CanCollide then\n                floors+=1\n                local at=floorPart.Position\n                local region=Region3.new(at+Vector3.new(-8,-4,-8),at+Vector3.new(8,4,8)):ExpandToGrid(4)\n                local materials,occupancy=workspace.Terrain:ReadVoxels(region,4)\n                for i,column in materials do\n                    for j,row in column do\n                        for k,material in row do\n                            if material==Enum.Material.Grass and occupancy[i][j][k]>0 then grassVoxels+=1 end\n                        end\n                    end\n                end\n            end\n            for _,child in obj:GetChildren() do\n                if child.Name=="Internal stone stair tread" then treads+=1 end\n                if child.Name=="Bastion wall lantern" then lamps+=1 end\n            end\n        end\n    end\n    root:SetAttribute("FortressRevision","17.8.3.1")\n    root:SetAttribute("FortressTowerCount",towers)\n    root:SetAttribute("FortressStoneFloorCount",floors)\n    root:SetAttribute("FortressGrassVoxelCount",grassVoxels)\n    local report=string.format("[Origins17.8.3.1] towers=%d floors=%d stairs=%d lamps=%d grassVoxels=%d",towers,floors,treads,lamps,grassVoxels)\n    if towers==20 and floors==20 and treads==960 and lamps==60 and grassVoxels==0 then\n        print(report)\n    else\n        warn(report)\n    end\nend\n\n'
EXCLUDE = '    -- [Origins17.8.3.1] Keep decorative trunks AND crowns clear of fortress geometry.\n    -- Conservative horizontal radius includes all branches; resource trees use a separate builder.\n    local radius=12*scale\n    local function overlaps(x1,x2,z1,z2)\n        return pos.X+radius>=x1 and pos.X-radius<=x2 and pos.Z+radius>=z1 and pos.Z-radius<=z2\n    end\n    if pos.Y<36 and pos.Y>-12 and (\n        overlaps(-190,-162,-234,258) or overlaps(162,190,-234,258)\n        or overlaps(-190,190,-234,-206) or overlaps(-190,190,230,258)\n        or overlaps(-172,-160,-85,-27) or overlaps(160,172,-85,-27)\n        or overlaps(-172,-160,153,211) or overlaps(160,172,153,211)\n    ) then return end\n'

def transform(kingdom, scenery, world):
    if MARK in kingdom or MARK in scenery: raise ValueError('17.8.3.1 already present or partly installed; inspect source before retrying')
    if '[Origins17.8.3-hotfix]' not in kingdom: raise ValueError('Expected committed 17.8.3 hotfix')
    if 'FallenKingdom.build(self)' not in world or world.index('SiteGround.build(self, World)')>world.index('FallenKingdom.build(self)'):
        raise ValueError('World order differs from reviewed 17.8.3')
    pat=r'(?ms)^local function towerInterior\(parent,\s*at,\s*entranceSide\).*?(?=^local function walkTower\()'
    m=re.search(pat,kingdom)
    if not m or not all(a in m.group() for a in ('Bastion ground flagstones','Lower guard landing','Upper guard landing','Roof stairwell edge','terrain:WriteVoxels')):
        raise ValueError('Expected reviewed 17.8.3 tower geometry')
    kingdom=kingdom[:m.start()]+INTERIOR+kingdom[m.end():]
    # Retain original cleanup as a second line of defense against intersecting decorations.
    a='function Kingdom.build(world)'
    if kingdom.count(a)!=1: raise ValueError('Kingdom build anchor missing')
    kingdom=kingdom.replace(a,AUDIT+a)
    a='clearFortressVegetation(root)\n'
    # Match invocation, never function declaration.
    kingdom,n=re.subn(r'(?m)^([ \t]*)clearFortressVegetation\(root\)[ \t]*$',r'\1clearFortressVegetation(root)\n\1auditFortress(root, assert(group:FindFirstChild("Fallen kingdom outer fortifications")))',kingdom)
    if n!=1: raise ValueError('Expected final vegetation cleanup call')
    a='function Scenery.tree(parent, pos, scale, variant)'
    if scenery.count(a)!=1: raise ValueError('Expected decorative tree builder')
    scenery=scenery.replace(a,a+'\n'+EXCLUDE)
    return kingdom,scenery

def main():
    ap=argparse.ArgumentParser(description=__doc__); ap.add_argument('--dry-run',action='store_true'); args=ap.parse_args()
    root=Path.cwd(); paths=(M,S,D)
    if not (root/'.git').exists() or not all((root/p).is_file() for p in (*paths,W)):
        sys.exit('Run from C:\\RiftHarvest after the 17.8.3 commit.')
    original={p:(root/p).read_text(encoding='utf-8') for p in paths}
    try: kingdom,scenery=transform(original[M],original[S],(root/W).read_text(encoding='utf-8'))
    except (ValueError,KeyError) as e: sys.exit(str(e)+'; no files changed.')
    new={M:kingdom,S:scenery,D:original[D]+'\n\n### Update 17.8.3.1 — audited fortress repair\n\nReworked 26-stud bastion stair flights and landings, four-piece roof with wide bypasses, full-footprint stone flooring and local terrain clearance, one shadowed wall lantern per level, and decorative tree spawn exclusion. Server reports tower, floor, stair, lamp and grass voxel counts. No quest or resource changes.\n'}
    print('PASS: reviewed 17.8.3 source anchors and world order found.')
    for p in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+p)
    if args.dry_run: return
    def exe(n): return root/'.tools'/(n+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)): sys.exit('Missing StyLua, Luau compiler or Selene; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('fortress-17831-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup/p).parent.mkdir(parents=True,exist_ok=True); shutil.copy2(root/p,backup/p)
    try:
        for p in paths: (root/p).write_text(new[p],encoding='utf-8',newline='\n')
        for _ in range(2): subprocess.run([str(fmt),M,S],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',M,S],cwd=root,check=True)
        for p in (M,S): subprocess.run([str(compiler),'--null',p],cwd=root,check=True)
        subprocess.run([str(linter),'src'],cwd=root,check=True)
    except BaseException:
        for p in paths: shutil.copy2(backup/p,root/p)
        print('Install failed; original files restored.',file=sys.stderr); raise
    print('SUCCESS: Update 17.8.3.1 installed; backup:',backup)
    print('Run python scripts/check.py; rebuild using a new filename. Verify the server audit. No commit or push performed.')
if __name__=='__main__': main()
