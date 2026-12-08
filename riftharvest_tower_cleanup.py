#!/usr/bin/env python3
"""RiftHarvest 17.8.3 hotfix: tower floors, lamps, stair clearance and vegetation."""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys
M = 'src/server/FallenKingdom.luau'
D = 'docs/WILDLANDS.md'
W = 'src/server/World.luau'
MARK = '[Origins17.8.3-hotfix]'
INTERIOR = r'''-- [Origins17.8.2] [Origins17.8.3-hotfix] Three alternating stair flights inside the existing 26-stud bastion.
-- Local +Z faces the existing ground entrance. Roof remains at Y=24.
local function towerInterior(parent, at, entranceSide)
    local room = folder(parent, "Bastion stairs and guardrooms")
    local yaw = ({math.pi, math.pi/2, 0, -math.pi/2})[entranceSide]
    local frame = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
    local function p(name,x,y,z,w,h,d,tint,mat,solid)
        return part(room,name,frame*CFrame.new(x,y,z),Vector3.new(w,h,d),tint,mat,solid)
    end
    local function floor(name,x1,x2,z1,z2,y)
        p(name,(x1+x2)/2,y-0.5,(z1+z2)/2,x2-x1,1,z2-z1,trim,Enum.Material.Cobblestone,true)
    end
    local function guard(name,x1,z1,x2,z2,y)
        local a = frame:PointToWorldSpace(Vector3.new(x1,y+1.25,z1))
        local b = frame:PointToWorldSpace(Vector3.new(x2,y+1.25,z2))
        part(room,name,CFrame.lookAt((a+b)/2,b),Vector3.new(0.28,2.5,(b-a).Magnitude),stone,Enum.Material.Cobblestone,true)
    end
    -- Ground flagstones cover the entire foundation, including the door threshold.
    floor("Bastion ground flagstones",-13,13,-13,13,0.5)
    -- Remove only native grass decoration and above-grade terrain inside this tower.
    local terrain=workspace.Terrain
    local groundRegion=Region3.new(at+Vector3.new(-13,-8,-13),at+Vector3.new(13,4,13)):ExpandToGrid(4)
    terrain:ReplaceMaterial(groundRegion,4,Enum.Material.Grass,Enum.Material.Ground)
    local clearance=Region3.new(at+Vector3.new(-10.4,0,-10.4),at+Vector3.new(10.4,32,10.4)):ExpandToGrid(4)
    local materials,occupancy=terrain:ReadVoxels(clearance,4)
    for i,column in materials do
        for j,row in column do
            for k,_ in row do
                materials[i][j][k]=Enum.Material.Air
                occupancy[i][j][k]=0
            end
        end
    end
    terrain:WriteVoxels(clearance,4,materials,occupancy)
    -- Deck in four rectangles: a genuine stairwell opening, not a noncollidable roof.
    -- The main roof and all four edge connections retain their original 26x26 footprint.
    floor("Bastion lookout deck",-13,2.9,-13,13,24)
    floor("Bastion lookout deck",9.5,13,-13,13,24)
    floor("Bastion lookout deck",2.9,9.5,-13,-7.2,24)
    floor("Bastion lookout deck",2.9,9.5,9.2,13,24)
    guard("Roof stairwell edge",2.9,-7.2,2.9,9.2,24)
    guard("Roof stairwell edge",9.5,-7.2,9.5,9.2,24)
    guard("Roof stairwell edge",2.9,9.2,9.5,9.2,24)
    -- No guard across the north/rear stair arrival at local Z=-7.2.
    -- First flight ends at the rear Y=8 landing; second ends at front Y=16.
    -- Each flight is 16 treads, 0.5 rise and 0.9 run, with 5.2 clear width before rails.
    for flight=1,3 do
        local x = (flight-2)*6.2
        local base = (flight-1)*8
        local direction = if flight==2 then 1 else -1
        local start = -direction*7.2
        for i=1,16 do
            local top = base+i*0.5
            local z = start+direction*(i-0.5)*0.9
            p("Internal stone stair tread",x,top-0.25,z,5.2,0.5,0.92,stone,Enum.Material.Cobblestone,true)
        end
        for _,side in {-1,1} do
            local railX=x+side*2.75
            local a=frame:PointToWorldSpace(Vector3.new(railX,base+1.65,start))
            local b=frame:PointToWorldSpace(Vector3.new(railX,base+9.65,-start))
            part(room,"Stair handrail",CFrame.lookAt((a+b)/2,b),Vector3.new(0.28,0.4,(b-a).Magnitude),oak,Enum.Material.Wood,true)
            for i=1,4 do
                local n=(i-1)*4+1
                p("Stair railing post",railX,base+n*0.5+0.75,start+direction*(n-0.5)*0.9,0.28,1.5,0.28,oak,Enum.Material.Wood,true)
            end
        end
    end
    -- Rear landing and east-side guardroom, above unused ground space.
    floor("Lower guard landing",-10.4,10.4,-10.4,-7.2,8)
    floor("Lower guardroom floor",3.2,10.4,-7.2,7.2,8)
    guard("Lower guardroom parapet",3.2,-7.2,3.2,7.2,8)
    guard("Lower guardroom parapet",3.2,7.2,10.4,7.2,8)
    guard("Lower landing edge",-10.4,-7.2,-8.8,-7.2,8)
    guard("Lower landing edge",-3.6,-7.2,-2.6,-7.2,8)
    guard("Lower landing edge",2.6,-7.2,3.2,-7.2,8)
    -- Upper guardroom sits over the first flight; its rear ceiling clearance is seven studs.
    floor("Upper guard landing",-10.4,10.4,7.2,10.4,16)
    floor("Upper guardroom floor",-10.4,-3.2,-7.2,7.2,16)
    guard("Upper guardroom parapet",-3.2,-7.2,-3.2,7.2,16)
    guard("Upper guardroom parapet",-10.4,-7.2,-3.2,-7.2,16)
    guard("Upper landing edge",-3.2,7.2,-2.6,7.2,16)
    guard("Upper landing edge",2.6,7.2,3.6,7.2,16)
    guard("Upper landing edge",8.8,7.2,10.4,7.2,16)
    -- Furniture is against the sides, away from stairs, landings and doors.
    for _,level in {{8,9.35},{16,-9.35}} do
        local y,x=level[1],level[2]
        p("Abandoned guard bench",x,y+0.7,1.8,1.35,1.4,3.1,oak,Enum.Material.WoodPlanks,false)
        p("Weathered supply crate",x,y+0.9,-2.5,1.5,1.8,1.6,oak,Enum.Material.WoodPlanks,false)
        for _,dz in {-3.1,-1.9} do
            p("Crate iron strap",x,y+1.02,dz,1.56,1.85,0.12,iron,Enum.Material.Metal,false)
        end
        lantern(room,frame:PointToWorldSpace(Vector3.new(x,y+3.6,4.8)),11,0.65)
    end
    -- One ground lamp beside the doorway, not beneath any flight.
    lantern(room,frame:PointToWorldSpace(Vector3.new(3.8,4.4,10)),10,0.65)
end

'''
CLEANUP = r'''-- Remove complete decorative trees, not individual branches or registered resources.
-- The narrow clearance strips match the current outer walls and external stair flights.
local function clearFortressVegetation(root)
    local function intersects(cf,size)
        local p=cf.Position
        local r,u,l=cf.RightVector,cf.UpVector,cf.LookVector
        local hx=(math.abs(r.X)*size.X+math.abs(u.X)*size.Y+math.abs(l.X)*size.Z)/2
        local hz=(math.abs(r.Z)*size.X+math.abs(u.Z)*size.Y+math.abs(l.Z)*size.Z)/2
        local hy=(math.abs(r.Y)*size.X+math.abs(u.Y)*size.Y+math.abs(l.Y)*size.Z)/2
        if p.Y-hy>32 or p.Y+hy<0 then return false end
        local function overlap(x1,x2,z1,z2)
            return p.X+hx>=x1 and p.X-hx<=x2 and p.Z+hz>=z1 and p.Z-hz<=z2
        end
        return overlap(-190,-162,-234,258) or overlap(162,190,-234,258)
            or overlap(-190,190,-234,-206) or overlap(-190,190,230,258)
            or overlap(-172,-160,-85,-27) or overlap(160,172,-85,-27)
            or overlap(-172,-160,153,211) or overlap(160,172,153,211)
    end
    local count=0
    for _,obj in root:GetDescendants() do
        if obj.Parent and obj:IsA("Model") and (obj.Name=="Silverleaf tree" or obj.Name=="Old meadow oak") then
            local cf,size=obj:GetBoundingBox()
            if intersects(cf,size) then
                obj:Destroy()
                count+=1
            end
        elseif obj.Parent and obj:IsA("BasePart") and (obj.Name=="Meadow grass blade" or obj.Name=="Wildflower stem" or obj.Name=="Meadow blossom" or obj.Name=="Pollen heart") then
            if intersects(obj.CFrame,obj.Size) then obj:Destroy() end
        end
    end
    print("[Origins17.8.3-hotfix] Decorative trees cleared from outer defenses:",count)
end

'''

def transform(src):
    if MARK in src: raise ValueError('Hotfix already installed')
    if '[Origins17.8.2]' not in src: raise ValueError('Install Update 17.8.2 first')
    m=re.search(r'(?ms)^local function towerInterior\(parent,\s*at,\s*entranceSide\).*?(?=^local function walkTower\()',src)
    if not m: raise ValueError('Expected 17.8.2 towerInterior function')
    for anchor in ('Bastion lookout deck','Internal stone stair tread','Roof stairwell edge','Lower guardroom floor','Upper guardroom floor','Abandoned guard bench'):
        if anchor not in m.group(): raise ValueError('Missing tower anchor: '+anchor)
    src=src[:m.start()]+INTERIOR+src[m.end():]
    src,n=re.subn(r'(?m)^local function lantern\(parent,\s*at\)\s*$', 'local function lantern(parent, at, lightRange, brightness)',src)
    if n!=1: raise ValueError('Expected lantern helper')
    src,n=re.subn(r'l\.Color,\s*l\.Range,\s*l\.Brightness,\s*l\.Parent\s*=\s*p\.Color,\s*19,\s*1\.25,\s*p', 'l.Color, l.Range, l.Brightness, l.Parent = p.Color, lightRange or 19, brightness or 1.25, p',src)
    if n!=1: raise ValueError('Expected lantern light properties')
    anchor='function Kingdom.build(world)'
    if src.count(anchor)!=1: raise ValueError('Expected Kingdom.build')
    src=src.replace(anchor,CLEANUP+anchor)
    src,n=re.subn(r'(?m)^([ \t]*)market\(root,\s*group\)[ \t]*$',r'\1market(root, group)\n\1clearFortressVegetation(root)',src)
    if n!=1: raise ValueError('Expected final market build anchor')
    return src

def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--dry-run',action='store_true');args=ap.parse_args()
    root=Path.cwd(); paths=(M,D)
    required=(M,D,W,'src/server/CentralFracture.luau')
    missing=[p for p in required if not (root/p).is_file()]
    if not (root/'.git').exists() or missing: sys.exit('Run from C:\\RiftHarvest after 17.8.2. Missing: '+', '.join(missing))
    old=(root/M).read_text(encoding='utf-8'); world=(root/W).read_text(encoding='utf-8')
    if 'FallenKingdom.build(self)' not in world or 'CentralFracture.build(self, World)' not in world: sys.exit('17.6/17.7 world hooks missing; no files changed.')
    if MARK in old: print('Update 17.8.3 hotfix already installed; no files changed.');return
    try: new=transform(old)
    except ValueError as e: sys.exit(str(e)+'; no files changed.')
    doc=(root/D).read_text(encoding='utf-8')+'\n\n### Update 17.8.3 hotfix - Outer bastion cleanup\n\nStone ground floors, local terrain grass removal and tower interior clearance, three separated low-intensity lamps per tower, wider roof stairwell, and narrow decorative vegetation exclusions along the existing outer defenses. No changes to registered resource trees, citadel, portal, wall axes or quests.\n'
    print('PASS: 17.8.2 tower anchors and world hooks found.')
    print('PASS: localized stone floors, light cleanup, roof clearance and decorative tree exclusions prepared.')
    for path in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+path)
    if args.dry_run: return
    def executable(name): return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(executable,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)): sys.exit('Missing StyLua, Luau compiler or Selene; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('tower-cleanup-1783-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for path in paths:
        (backup/path).parent.mkdir(parents=True,exist_ok=True);shutil.copy2(root/path,backup/path)
    try:
        (root/M).write_text(new,encoding='utf-8',newline='\n');(root/D).write_text(doc,encoding='utf-8',newline='\n')
        for _ in range(2): subprocess.run([str(fmt),M],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',M],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',M],cwd=root,check=True)
        subprocess.run([str(linter),'src'],cwd=root,check=True)
    except BaseException:
        for path in paths: shutil.copy2(backup/path,root/path)
        print('Install failed; original files restored.',file=sys.stderr);raise
    print('SUCCESS: Update 17.8.3 hotfix installed; backup:',backup)
    print('Run python scripts/check.py and rebuild in a new Studio file. No commit or push performed.')
if __name__=='__main__':main()
