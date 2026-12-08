#!/usr/bin/env python3
"""RiftHarvest 17.8.3.3: orient roof stairwell out of linked wall walks.
Applies only after the 17.8.3.2 voxel iteration repair. No commit or push.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys
M='src/server/FallenKingdom.luau'
D='docs/WILDLANDS.md'
MARK='[Origins17.8.3.3]'
INTERIOR = '-- [Origins17.8.3.1] Revised bastion geometry, wide landings and verified ground.\n-- [Origins17.8.3.3] Stairwell faces the outer side; the linked roof routes stay clear.\n-- Local +X points outward and local -X faces the original ground entrance.\nlocal function towerInterior(parent, at, entranceSide)\n    local room = folder(parent, "Bastion stairs and guardrooms")\n    room:SetAttribute("FortressRevision", "17.8.3.1")\n    room:SetAttribute("FortressRoofRevision", "17.8.3.3")\n    local yaw = ({-math.pi/2, math.pi, math.pi/2, 0})[entranceSide]\n    local frame = CFrame.new(at) * CFrame.Angles(0, yaw, 0)\n    local function p(name,x,y,z,w,h,d,tint,mat,solid)\n        return part(room,name,frame*CFrame.new(x,y,z),Vector3.new(w,h,d),tint,mat,solid)\n    end\n    local function floor(name,x1,x2,z1,z2,y)\n        p(name,(x1+x2)/2,y-0.5,(z1+z2)/2,x2-x1,1,z2-z1,trim,Enum.Material.Cobblestone,true)\n    end\n    local function guard(name,x1,z1,x2,z2,y)\n        local a = frame:PointToWorldSpace(Vector3.new(x1,y+1.25,z1))\n        local b = frame:PointToWorldSpace(Vector3.new(x2,y+1.25,z2))\n        part(room,name,CFrame.lookAt((a+b)/2,b),Vector3.new(0.28,2.5,(b-a).Magnitude),stone,Enum.Material.Cobblestone,true)\n    end\n    -- Ground flagstones cover the entire foundation, including the door threshold.\n    floor("Bastion ground flagstones",-13,13,-13,13,0.5)\n    -- Remove only native grass decoration and above-grade terrain inside this tower.\n    local terrain=workspace.Terrain\n    local groundRegion=Region3.new(at+Vector3.new(-15,-8,-15),at+Vector3.new(15,4,15)):ExpandToGrid(4)\n    terrain:ReplaceMaterial(groundRegion,4,Enum.Material.Grass,Enum.Material.Ground)\n    local clearance=Region3.new(at+Vector3.new(-13,0,-13),at+Vector3.new(13,36,13)):ExpandToGrid(4)\n    local materials,occupancy=terrain:ReadVoxels(clearance,4)\n    for i,column in ipairs(materials) do\n        for j,row in ipairs(column) do\n            for k,_ in ipairs(row) do\n                materials[i][j][k]=Enum.Material.Air\n                occupancy[i][j][k]=0\n            end\n        end\n    end\n    terrain:WriteVoxels(clearance,4,materials,occupancy)\n    -- Deck in four rectangles: a genuine stairwell opening, not a noncollidable roof.\n    -- The main roof and all four edge connections retain their original 26x26 footprint.\n    floor("Bastion lookout deck",-13,2.9,-13,13,24)\n    floor("Bastion lookout deck",9.5,13,-13,13,24)\n    floor("Bastion lookout deck",2.9,9.5,-13,-5.6,24)\n    floor("Bastion lookout deck",2.9,9.5,5.6,13,24)\n    guard("Roof stairwell edge",2.9,-5.6,2.9,5.6,24)\n    guard("Roof stairwell edge",9.5,-5.6,9.5,5.6,24)\n    guard("Roof stairwell edge",2.9,5.6,9.5,5.6,24)\n    -- No guard across the north/rear stair arrival at local Z=-5.6.\n    -- First flight ends at the rear Y=8 landing; second ends at front Y=16.\n    -- Each flight is 16 treads, 0.5 rise and 0.7 run, with 5.2 clear width before rails.\n    for flight=1,3 do\n        local x = ({0,-6.2,6.2})[flight]\n        local base = (flight-1)*8\n        local direction = if flight==2 then 1 else -1\n        local start = -direction*5.6\n        for i=1,16 do\n            local top = base+i*0.5\n            local z = start+direction*(i-0.5)*0.7\n            p("Internal stone stair tread",x,top-0.25,z,5.2,0.5,0.72,stone,Enum.Material.Cobblestone,true)\n        end\n        for _,side in {-1,1} do\n            local railX=x+side*2.75\n            local a=frame:PointToWorldSpace(Vector3.new(railX,base+1.65,start))\n            local b=frame:PointToWorldSpace(Vector3.new(railX,base+9.65,-start))\n            part(room,"Stair handrail",CFrame.lookAt((a+b)/2,b),Vector3.new(0.28,0.4,(b-a).Magnitude),oak,Enum.Material.Wood,true)\n            for i=1,4 do\n                local n=(i-1)*4+1\n                p("Stair railing post",railX,base+n*0.5+0.75,start+direction*(n-0.5)*0.7,0.28,1.5,0.28,oak,Enum.Material.Wood,true)\n            end\n        end\n    end\n    -- First flight is in the middle; the second flight is on the entrance side.\n    -- Its underside is at least seven studs above ground, leaving the doorway approach clear.\n    -- Rear landing connects both flights and the outer guardroom.\n    floor("Lower guard landing",-10.4,10.4,-10.4,-5.6,8)\n    floor("Lower guardroom floor",3.2,10.4,-5.6,5.6,8)\n    guard("Lower guardroom parapet",3.2,-5.6,3.2,5.6,8)\n    guard("Lower guardroom parapet",3.2,5.6,10.4,5.6,8)\n    guard("Lower landing edge",-10.4,-5.6,-8.8,-5.6,8)\n    guard("Lower landing edge",-3.6,-5.6,-2.6,-5.6,8)\n    guard("Lower landing edge",2.6,-5.6,3.2,-5.6,8)\n    -- The upper guardroom is over the central first flight. The front landing\n    -- connects the left second flight, the middle guardroom and the right final flight.\n    floor("Upper guard landing",-10.4,10.4,5.6,10.4,16)\n    floor("Upper guardroom floor",-3.2,3.2,-5.6,5.6,16)\n    guard("Upper guardroom parapet",-3.2,-5.6,-3.2,5.6,16)\n    guard("Upper guardroom parapet",3.2,-5.6,3.2,5.6,16)\n    guard("Upper guardroom parapet",-3.2,-5.6,3.2,-5.6,16)\n    guard("Upper landing edge",-10.4,5.6,-8.8,5.6,16)\n    guard("Upper landing edge",-3.6,5.6,-3.2,5.6,16)\n    guard("Upper landing edge",3.2,5.6,3.6,5.6,16)\n    guard("Upper landing edge",8.8,5.6,10.4,5.6,16)\n    local function towerLamp(x,y,z)\n        local fixture=folder(room,"Bastion wall lantern")\n        lantern(fixture,frame:PointToWorldSpace(Vector3.new(x,y,z)),8,0.55)\n        local light=fixture:FindFirstChildWhichIsA("PointLight",true)\n        if light then light.Shadows=true end\n    end\n    -- Furniture is against the sides, away from stairs, landings and doors.\n    for _,level in {{8,9.35},{16,-2.25}} do\n        local y,x=level[1],level[2]\n        p("Abandoned guard bench",x,y+0.7,1.8,1.35,1.4,3.1,oak,Enum.Material.WoodPlanks,false)\n        p("Weathered supply crate",x,y+0.9,-2.5,1.5,1.8,1.6,oak,Enum.Material.WoodPlanks,false)\n        for _,dz in {-3.1,-1.9} do\n            p("Crate iron strap",x,y+1.02,dz,1.56,1.85,0.12,iron,Enum.Material.Metal,false)\n        end\n        if y==16 then\n            towerLamp(0,y+3.5,9.9)\n        else\n            towerLamp(x,y+3.5,3.7)\n        end\n    end\n    -- One ground lamp beside the doorway, not beneath any flight.\n    towerLamp(9.6,3.5,9.4)\nend\n\n'
AUDIT = '\n    -- Verify the four-stud-wide central roof lane to every linked side. The stairwell\n    -- stays outside these lanes. Query only this tower\'s generated collidable parts.\n    local params = OverlapParams.new()\n    params.FilterType = Enum.RaycastFilterType.Include\n    params.FilterDescendantsInstances = {t}\n    local directions = {Vector3.new(0,0,-1), Vector3.new(1,0,0), Vector3.new(0,0,1), Vector3.new(-1,0,0)}\n    local clear = true\n    for index, direction in ipairs(directions) do\n        if links[index] then\n            local center = at + direction*6.5 + Vector3.new(0,27.1,0)\n            local cf = CFrame.lookAt(center,center+direction)\n            for _, hit in workspace:GetPartBoundsInBox(cf,Vector3.new(4,6,13),params) do\n                if hit.CanCollide then\n                    clear=false\n                    warn("[Origins17.8.3.3] Roof lane obstruction",at,index,hit.Name)\n                end\n            end\n        end\n    end\n    t:SetAttribute("RoofLaneClear",clear)\n'

def transform(source):
    if MARK in source: raise ValueError('17.8.3.3 already installed')
    if '[Origins17.8.3.1]' not in source: raise ValueError('Expected 17.8.3.1/17.8.3.2')
    pat=r'(?ms)^local function towerInterior\(parent,\s*at,\s*entranceSide\).*?(?=^local function walkTower\()'
    m=re.search(pat,source)
    if not m or not all(a in m.group() for a in ('Bastion ground flagstones','Roof stairwell edge','Upper guardroom floor','ipairs(materials)','ipairs(column)','ipairs(row)')):
        raise ValueError('Expected the 17.8.3.2 corrected tower source; no files changed')
    if not re.search(r'for\s+\w+,\s*\w+\s+in\s+ipairs\(materials\)\s+do',source[m.end():]):
        raise ValueError('Expected corrected runtime audit voxel loop')
    source=source[:m.start()]+INTERIOR+source[m.end():]
    anchor='\t-- Guarded stairwell provides direct access to the original lookout.'
    # Support both formatted and unformatted whitespace.
    pat=r'(?m)^\s*-- Guarded stairwell provides direct access to the original lookout\.\s*\nend\s*\n(?=local function walkGate\()'
    source,n=re.subn(pat,lambda _: '\n'+AUDIT+'end\n',source)
    if n!=1: raise ValueError('Expected walkTower end anchor')
    pat=r'(?m)^([ \t]*)auditFortress\(root, assert\(group:FindFirstChild\("Fallen kingdom outer fortifications"\)\)\)[ \t]*$'
    report='\n    local total,clear=0,0\n    local fortifications=assert(group:FindFirstChild("Fallen kingdom outer fortifications"))\n    for _, obj in fortifications:GetChildren() do\n        if obj:GetAttribute("RoofLaneClear") ~= nil then\n            total+=1\n            if obj:GetAttribute("RoofLaneClear") then clear+=1 end\n        end\n    end\n    local message=string.format("[Origins17.8.3.3] Clear central roof lanes: %d/%d towers",clear,total)\n    if total==20 and clear==20 then print(message) else warn(message) end\n'
    source,n=re.subn(pat,lambda m:m.group()+report,source)
    if n!=1: raise ValueError('Expected audit invocation')
    return source

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--dry-run',action='store_true')
    args=ap.parse_args(); root=Path.cwd(); paths=(M,D)
    if not (root/'.git').is_dir() or not all((root/p).is_file() for p in paths):
        sys.exit('Run from C:\\RiftHarvest after Update 17.8.3.2')
    original={p:(root/p).read_text(encoding='utf-8') for p in paths}
    try: new={M:transform(original[M]),D:original[D]+'\n\n### Update 17.8.3.3 — unobstructed roof routes\n\nRotated bastion stairwells to the exterior side, keeping connected central rampart routes clear. Reordered the first two stair flights to retain ground access. Roof safety guards retained; per-tower central-lane collision audit added.\n'}
    except ValueError as e: sys.exit(str(e))
    print('PASS: 17.8.3.2 geometry and corrected voxel loops found.')
    for p in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+p)
    if args.dry_run: return
    def exe(n): return root/'.tools'/(n+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)): sys.exit('Missing local validation tools; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('roof-17833-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup/p).parent.mkdir(parents=True,exist_ok=True); shutil.copy2(root/p,backup/p)
    try:
        for p in paths: (root/p).write_text(new[p],encoding='utf-8',newline='\n')
        for _ in range(2): subprocess.run([str(fmt),M],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',M],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',M],cwd=root,check=True)
        subprocess.run([str(linter),'src'],cwd=root,check=True)
    except BaseException:
        for p in paths: shutil.copy2(backup/p,root/p)
        print('Install failed; original files restored.',file=sys.stderr); raise
    print('SUCCESS: Update 17.8.3.3 installed; backup:',backup)
    print('Run python scripts/check.py, build a new file, and inspect server audit. No commit or push performed.')
if __name__=='__main__': main()
