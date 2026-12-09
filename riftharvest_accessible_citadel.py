"""RiftHarvest 17.9 — Accessible royal citadel foundations.
Based on main commit 8d53d4ac. Run from C:\\RiftHarvest; --dry-run never writes.
"""
from pathlib import Path
from datetime import datetime
import argparse, shutil, subprocess, sys
M=Path('src/server/FallenKingdom.luau')
D=Path('docs/WILDLANDS.md')
MARK='[Origins17.9]'
BUILD=r'''
-- [Origins17.9] Royal citadel: the northern drawbridge remains unchanged.
-- Approach goes west from its outer apron, then climbs two switchback flights.
local function citadel(root, parent)
    local castle = folder(parent, "Accessible royal citadel")
    local terrain = workspace.Terrain
    local function clear(x1,x2,z1,z2,bottom)
        local region = Region3.new(Vector3.new(x1,bottom,z1),Vector3.new(x2,128,z2))
        terrain:FillBlock(region.CFrame,region.Size,Enum.Material.Air)
    end
    -- All boxes are grid aligned. None intersects moatRects or the cave.
    -- The original apron spans X=-8..16, Z=-312..-300 at Y=0.5.
    clear(-24,-8,-312,-300,-4)
    clear(-24,-8,-360,-312,-4)
    clear(-40,-24,-360,-312,-4)
    clear(-40,-8,-368,-360,-4)
    clear(-40,-8,-360,-356,-4)
    clear(-52,-24,-312,-296,36)
    -- Reserve only the buildable mountain shelf, preserving the peaks outside it.
    clear(-148,-52,-340,-264,40)
    local function box(name,x1,x2,z1,z2,bottom,top,tint)
        return masonry(castle,name,(x1+x2)/2,(bottom+top)/2,(z1+z2)/2,x2-x1,top-bottom,z2-z1,tint)
    end
    local function rail(x1,z1,x2,z2,y)
        local a=Vector3.new(x1,y+1.25,z1)
        local b=Vector3.new(x2,y+1.25,z2)
        part(castle,"Citadel safety parapet",CFrame.lookAt((a+b)/2,b),Vector3.new(0.65,2.5,(b-a).Magnitude),stone,Enum.Material.Cobblestone,true)
    end
    box("Citadel lower paved approach",-24,-8,-312,-300,-4,0.5,trim)
    -- Two flights share a wide landing at Y=23. No wall or rail spans an exit.
    local function flight(x,startZ,direction,n,base)
        for i=1,n do
            local top=base+i*0.5
            local z=startZ+direction*(i-0.5)
            masonry(castle,"Royal ascent stone tread",x,(top-4)/2,z,8,top+4,1.02,stone)
        end
        for _, side in {-1,1} do
            local a=Vector3.new(x+side*4.35,base+1.3,startZ)
            local b=Vector3.new(x+side*4.35,base+n*0.5+1.3,startZ+direction*n)
            part(castle,"Royal ascent stair guard",CFrame.lookAt((a+b)/2,b),Vector3.new(0.7,2.5,(b-a).Magnitude),trim,Enum.Material.Cobblestone,true)
        end
    end
    flight(-16,-312,-1,45,0.5)
    box("Royal ascent switchback landing",-37,-11,-365,-357,-4,23,trim)
    rail(-36.65,-365,-11.35,-365,23)
    rail(-36.65,-365,-36.65,-357,23)
    rail(-11.35,-365,-11.35,-357,23)
    rail(-27.65,-357,-20.35,-357,23)
    flight(-32,-357,1,46,23)
    box("Royal ascent upper approach",-52,-27,-311,-299,44,46,trim)
    for _, x in {-47,-33} do
        box("Royal ascent bridge pier",x-2.5,x+2.5,-309,-301,-4,44,dark)
    end
    rail(-52,-299.35,-27,-299.35,46)
    rail(-27.35,-299.35,-27.35,-311,46)
    rail(-52,-310.65,-36.35,-310.65,46)
    -- Continuous load-bearing stone terrace. Flat stone surface is Y=46.
    box("Citadel terrace foundation",-148,-52,-340,-264,-4,45,dark)
    box("Citadel flagstone terrace",-148,-52,-340,-264,45,46,trim)
    -- Retain a solid stone ruin silhouette on the outer edges. These four
    -- towers are deliberately landmarks until the 17.10 interior phase.
    for _, x in {-139,-61} do
        for _, z in {-331,-273} do
            tower(castle,Vector3.new(x,46,z),14,if z < -300 then 36 else 29,math.abs(x+z))
        end
    end
    wall(castle,Vector3.new(-139,0,-331),Vector3.new(-61,0,-331),2,46,16)
    wall(castle,Vector3.new(-139,0,-273),Vector3.new(-61,0,-273),3,46,13)
    wall(castle,Vector3.new(-139,0,-331),Vector3.new(-139,0,-273),4,46,16)
    -- East gate aligns exactly with the high approach. Fourteen studs wide.
    wall(castle,Vector3.new(-61,0,-331),Vector3.new(-61,0,-313),5,46,16)
    wall(castle,Vector3.new(-61,0,-299),Vector3.new(-61,0,-273),6,46,16)
    masonry(castle,"Citadel east gate lintel",-61,60,-306,7,4,14,stone)
    for _, z in {-313.4,-298.6} do
        masonry(castle,"Citadel gate dressed jamb",-60.8,52,z,7.3,12,0.8,trim)
        lantern(castle,Vector3.new(-56.9,55,z),12,0.7)
    end
    -- Keep the entire future hall footprint open, with a flush marked floor.
    -- No inaccessible decorative room shells or new gameplay interactions.
    local hall = folder(castle,"Future royal great hall foundation")
    hall:SetAttribute("PlannedInterior",true)
    for _, z in {-324,-288} do
        block(hall,"Great hall foundation outline",-109,46.025,z,52,0.05,0.45,stone,Enum.Material.Slate,false)
    end
    for _, x in {-135,-83} do
        block(hall,"Great hall foundation outline",x,46.025,-306,0.45,0.05,36,stone,Enum.Material.Slate,false)
    end
    -- Guard exposed deck edges, leaving only the aligned east gate bridge.
    rail(-147.5,-339.5,-52.5,-339.5,46)
    rail(-147.5,-264.5,-52.5,-264.5,46)
    rail(-147.5,-339.5,-147.5,-264.5,46)
    rail(-52.5,-339.5,-52.5,-311,46)
    rail(-52.5,-299,-52.5,-264.5,46)
    -- Only decorative landscape trees within the new reserved footprints.
    local scenery=root:FindFirstChild("Living landscape")
    if scenery then
        for _, obj in scenery:GetDescendants() do
            if obj.Parent and obj:IsA("Model") and (obj.Name=="Silverleaf tree" or obj.Name=="Old meadow oak") then
                local cf,size=obj:GetBoundingBox()
                local r=math.sqrt(size.X^2+size.Z^2)/2
                local x,z=cf.Position.X,cf.Position.Z
                local function hits(x1,x2,z1,z2)
                    return x+r>x1 and x-r<x2 and z+r>z1 and z-r<z2
                end
                if hits(-148,-52,-340,-264) or hits(-40,16,-368,-299) then obj:Destroy() end
            end
        end
    end
    castle:SetAttribute("CitadelRevision","17.9")
end

local function auditCitadel(root,parent)
    local castle=assert(parent:FindFirstChild("Accessible royal citadel"))
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={castle}
    ray.RespectCanCollide=true
    local terrainRay=RaycastParams.new()
    terrainRay.FilterType=Enum.RaycastFilterType.Include
    terrainRay.FilterDescendantsInstances={workspace.Terrain}
    terrainRay.IgnoreWater=true
    local overlap=OverlapParams.new()
    overlap.FilterType=Enum.RaycastFilterType.Include
    overlap.FilterDescendantsInstances={root}
    local samples,issues=0,0
    local function sample(x,y,z,depth)
        samples+=1
        local hit=workspace:Raycast(Vector3.new(x,y+0.25,z),Vector3.new(0,-0.65,0),ray)
        local good=hit and math.abs(hit.Position.Y-y)<0.08
        local ground=workspace:Raycast(Vector3.new(x,132,z),Vector3.new(0,y-132+0.12,0),terrainRay)
        if ground then good=false end
        for _, obj in workspace:GetPartBoundsInBox(CFrame.new(x,y+3.2,z),Vector3.new(3.8,5.2,depth),overlap) do
            if obj.CanCollide then good=false break end
        end
        if not good then
            issues+=1
            if issues<=12 then warn("[Origins17.9] Citadel route obstruction",x,y,z) end
        end
    end
    for x=-22,-10,2 do sample(x,0.5,-306,3.8) end
    for i=1,45 do sample(-16,0.5+i*0.5,-312-(i-0.5),0.35) end
    for x=-32,-16,2 do sample(x,23,-361,3.8) end
    for i=1,46 do sample(-32,23+i*0.5,-357+(i-0.5),0.35) end
    for x=-48,-30,2 do sample(x,46,-306,3.8) end
    for x=-130,-54,4 do sample(x,46,-306,3.8) end
    root:SetAttribute("CitadelRouteSamples",samples)
    root:SetAttribute("CitadelRouteObstructions",issues)
    local report=string.format("[Origins17.9] Citadel route: %d/%d samples clear",samples-issues,samples)
    if issues==0 then print(report) else warn(report) end
end

'''
DOC='''\n\n### Update 17.9 — Accessible royal citadel foundations\n\nReplaces the distant northern castle landmark with a 96×76-stud stone terrace at Y=46. A paved approach connects to the existing northern drawbridge's outer apron; two guarded switchback stair flights (45 and 46 treads) ascend to the east gate. The existing moat and inner ward are unchanged. The courtyard and marked great hall foundation are open; four solid perimeter tower landmarks and the outer ruin walls are not yet accessible interiors or ramparts. Terrain clearance is confined to the approach and the new mountain shelf. Runtime audits sample stair treads, landings and the central courtyard route. Studio movement testing is required before 17.10.\n'''

def transform(s):
    if MARK in s: raise ValueError('Update 17.9 already installed; no files changed.')
    for a in ('[Origins17.8.7]','local function buildPerimeterMoat(', 'local function buildInnerWard(', 'local function tower(', 'local function wall(', 'local function citadel(parent)', 'local function market(root, parent)', '"Ruined royal citadel - distant landmark"', 'local offset = -10'):
        if a not in s: raise ValueError('Missing prerequisite: '+a)
    a=s.index('local function citadel(parent)'); b=s.index('local function market(root, parent)',a)
    s=s[:a]+BUILD+s[b:]
    old='\tcitadel(group)'; after='\tbuildInnerWard(root, group)'
    if s.count(old)!=1 or s.count(after)!=1: raise ValueError('Unexpected build order; no files changed.')
    s=s.replace(old+'\n','',1).replace(after,after+'\n\tcitadel(root, group)',1)
    old='\tdetailRoyalFortifications(root, group)'
    if s.count(old)!=1: raise ValueError('Unexpected detail call count.')
    return s.replace(old,old+'\n\tauditCitadel(root, group)',1)

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--dry-run',action='store_true');args=p.parse_args()
    root=Path.cwd();paths=(M,D)
    if not (root/'.git').is_dir() or not all(f.is_file() for f in paths): sys.exit(r'Run from C:\RiftHarvest after 17.8.7.')
    try: changed={M:transform(M.read_text(encoding='utf-8')),D:D.read_text(encoding='utf-8')+DOC}
    except ValueError as exc: sys.exit(str(exc))
    print('PASS: 17.8.7 citadel, moat, inner ward and detail anchors found.')
    for f in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+str(f))
    if args.dry_run: return
    def exe(name):return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(f.is_file() for f in (fmt,compiler,linter)):sys.exit('Missing validation tools; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('citadel-179-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for f in paths:
        (backup/f).parent.mkdir(parents=True,exist_ok=True);shutil.copy2(f,backup/f)
    try:
        for f in paths:f.write_text(changed[f],encoding='utf-8',newline='\n')
        for _ in range(2):subprocess.run([str(fmt),str(M)],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',str(M)],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',str(M)],cwd=root,check=True)
        subprocess.run([str(linter),'src'],cwd=root,check=True)
    except BaseException:
        for f in paths:shutil.copy2(backup/f,f)
        print('Installation failed; original files restored.',file=sys.stderr);raise
    print('SUCCESS: Update 17.9 installed; backup:',backup)
    print('Run python scripts/check.py and inspect the citadel route in Studio. No commit or push performed.')

if __name__=='__main__':main()
