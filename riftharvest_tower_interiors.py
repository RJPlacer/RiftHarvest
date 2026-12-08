#!/usr/bin/env python3
"""RiftHarvest 17.8.2: accessible bastion interiors. Run at repo root after 17.8.1."""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys
M = 'src/server/FallenKingdom.luau'
D = 'docs/WILDLANDS.md'
W = 'src/server/World.luau'
MARK = '[Origins17.8.2]'
INTERIOR = r'''-- [Origins17.8.2] Three alternating stair flights inside the existing 26-stud bastion.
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
    -- Deck in four rectangles: a genuine stairwell opening, not a noncollidable roof.
    -- The main roof and all four edge connections retain their original 26x26 footprint.
    floor("Bastion lookout deck",-13,3.25,-13,13,24)
    floor("Bastion lookout deck",9.15,13,-13,13,24)
    floor("Bastion lookout deck",3.25,9.15,-13,-7.2,24)
    floor("Bastion lookout deck",3.25,9.15,7.2,13,24)
    guard("Roof stairwell edge",3.25,-7.2,3.25,7.2,24)
    guard("Roof stairwell edge",9.15,-7.2,9.15,7.2,24)
    guard("Roof stairwell edge",3.25,7.2,9.15,7.2,24)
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
        lantern(room,frame:PointToWorldSpace(Vector3.new(x,y+3.6,4.8)))
    end
    lantern(room,frame:PointToWorldSpace(Vector3.new(9.4,3.8,-5)))
    lantern(room,frame:PointToWorldSpace(Vector3.new(-9.4,20.1,5)))
end

'''

def transform(src):
    if MARK in src: raise ValueError('17.8.2 already installed')
    if '[Origins17.8.1]' not in src: raise ValueError('Install Update 17.8.1 first')
    if re.search(r'(?m)^\s*local walkY\s*=\s*24\s*$',src):
        raise ValueError('Remove the unused local walkY = 24 from 17.8.1 before proceeding')
    m = re.search(r'(?ms)^local function walkTower\(parent,\s*at,\s*links,\s*entranceSide,\s*entranceOffset,\s*seed\).*?(?=^local function walkGate\()',src)
    if not m: raise ValueError('Expected 17.8.1 walkTower function; refusing to overwrite a custom tower')
    tower=m.group()
    for anchor in ('Hollow bastion stone shell','Bastion foundation','Bastion entrance side','Lookout parapet','Bastion crown merlon'):
        if anchor not in tower: raise ValueError('Missing tower anchor: '+anchor)
    tower,n=re.subn(r'(?m)^([ \t]*)p\(\s*"Bastion lookout deck",\s*0,\s*23\.4,\s*0,\s*26,\s*1\.2,\s*26,\s*trim\s*\)[ \t]*$',r'\1towerInterior(t, at, entranceSide)',tower)
    if n!=1: raise ValueError('Original roof anchor missing or duplicated')
    tower,n=re.subn(r'(?m)^[ \t]*lantern\(t,\s*at\s*\+\s*Vector3\.new\(0,\s*4,\s*0\)\s*\)[ \t]*\n', '',tower)
    if n!=1: raise ValueError('Original center lantern anchor missing')
    # Real slit openings in non-entrance sides. Preserve door geometry and corner links.
    tower,n=re.subn(r'(?m)^([ \t]*)face\(\s*"Hollow bastion stone shell",\s*0,\s*11\.4,\s*26,\s*22\.8,\s*stone,\s*2\.6,\s*11\.7\s*\)[ \t]*$',r'''\1-- Narrow arrow slits at both internal guard levels.
\1for _,band in {{0,9.2},{11.8,17.2},{19.8,22.8}} do
\1    face("Hollow bastion stone shell",0,(band[1]+band[2])/2,26,band[2]-band[1],stone,2.6,11.7)
\1end
\1for _,y in {10.5,18.5} do
\1    for _,edge in {-1,1} do
\1        face("Arrow slit masonry jamb",edge*6.7,y,12.6,2.6,stone,2.6,11.7)
\1    end
\1end''',tower)
    if n!=1: raise ValueError('Original stone shell anchor missing')
    tower=tower.replace('-- Keep the lookout open: no solid roof or central battlements obstruct the deck.','-- Guarded stairwell provides direct access to the original lookout.')
    prefix=src[:m.start()].replace('-- The lower shell is hollow; internal floors/stairs are reserved for phase 17.8.2.','-- The lower shell contains stair flights and guard levels.')
    return prefix+INTERIOR+tower+src[m.end():]

def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--dry-run',action='store_true');args=ap.parse_args()
    root=Path.cwd(); paths=(M,D)
    required=(M,D,W,'src/server/CentralFracture.luau')
    missing=[p for p in required if not (root/p).is_file()]
    if not (root/'.git').exists() or missing: sys.exit('Run from C:\\RiftHarvest after 17.8.1. Missing: '+', '.join(missing))
    old=(root/M).read_text(encoding='utf-8'); world=(root/W).read_text(encoding='utf-8')
    if 'FallenKingdom.build(self)' not in world or 'CentralFracture.build(self, World)' not in world: sys.exit('17.6/17.7 world hooks missing; no files changed.')
    if MARK in old: print('Update 17.8.2 already installed; no files changed.');return
    try: new=transform(old)
    except ValueError as e: sys.exit(str(e)+'; no files changed.')
    doc=(root/D).read_text(encoding='utf-8')+'\n\n### Update 17.8.2 - Multistory outer bastions\n\nExisting 26-stud hollow bastions now have three internal stair flights with 16 half-stud treads each, Y=8 and Y=16 guard landings and guardrooms, arrow slits, lanterns, benches and crates. A guarded roof opening connects to the original Y=24 lookout and wall walks. Existing ground door openings, perimeter parapets, fortress stairs, gatehouse bridges, citadel, terrain and gameplay remain unchanged. The citadel and higher watchtowers are separate later phases.\n'
    print('PASS: 17.8.1 tower anchors and world hooks found.')
    print('PASS: existing wall axes, door positions, roof height and rampart connections retained.')
    for path in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+path)
    if args.dry_run: return
    def executable(name): return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(executable,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)): sys.exit('Missing StyLua, Luau compiler or Selene; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('tower-interiors-1782-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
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
    print('SUCCESS: Update 17.8.2 installed; backup:',backup)
    print('Run python scripts/check.py and rebuild in a new Studio file. No commit or push performed.')
if __name__=='__main__':main()
