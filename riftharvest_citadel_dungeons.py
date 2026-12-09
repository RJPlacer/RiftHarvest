"""RiftHarvest 17.11 — Accessible underground royal dungeon and crypt.
Requires the corrected 17.10 installer. Run from C:\\RiftHarvest; --dry-run never writes.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys
M=Path('src/server/FallenKingdom.luau')
D=Path('docs/WILDLANDS.md')
MARK='[Origins17.11]'

BUILD=r"""
-- [Origins17.11] Bounded chambers inside the existing terrace foundation.
local function buildCitadelUnderground(root, castle)
    local below = folder(castle, "Royal dungeon and ancestral crypt")
    local function b(name,x1,x2,z1,z2,y1,y2,tint)
        return masonry(below,name,(x1+x2)/2,(y1+y2)/2,(z1+z2)/2,x2-x1,y2-y1,z2-z1,tint)
    end
    local function p(name,x1,x2,z1,z2,y1,y2,tint,mat,solid)
        return block(below,name,(x1+x2)/2,(y1+y2)/2,(z1+z2)/2,x2-x1,y2-y1,z2-z1,tint,mat,solid)
    end
    local function guard(x1,z1,x2,z2)
        local a = Vector3.new(x1,47.25,z1)
        local c = Vector3.new(x2,47.25,z2)
        part(below,"Crypt entrance parapet",CFrame.lookAt((a+c)/2,c),Vector3.new(0.6,2.5,(c-a).Magnitude),trim,Enum.Material.Cobblestone,true)
    end
    -- Original terrace: X=-148..-52, Z=-340..-264, Y=46.
    -- Excavation is strictly inside it, away from the moat and mountain perimeter.
    -- Leave at least four studs of original foundation on every side.
    local region = Region3.new(Vector3.new(-132,32,-324),Vector3.new(-68,48,-268))
    workspace.Terrain:FillBlock(region.CFrame,region.Size,Enum.Material.Air)
    b("Citadel foundation base",-148,-52,-340,-264,-4,32,dark)
    b("Citadel west foundation pier",-148,-132,-340,-264,32,45,dark)
    b("Citadel east foundation pier",-68,-52,-340,-264,32,45,dark)
    b("Citadel north foundation pier",-132,-68,-340,-324,32,45,dark)
    b("Citadel south foundation pier",-132,-68,-268,-264,32,45,dark)
    b("Underground flagstone floor",-132,-68,-324,-268,32,35,trim)
    -- Ceiling and terrace slabs are complementary rectangles around the stair shaft.
    -- The main Z=-306 walking route is never opened or lowered.
    local function cap(x1,x2,z1,z2,overVault)
        if overVault then b("Citadel vault ceiling",x1,x2,z1,z2,43,45,dark) end
        b("Citadel flagstone terrace",x1,x2,z1,z2,45,46,trim)
    end
    cap(-148,-132,-340,-264,false)
    cap(-68,-52,-340,-264,false)
    cap(-132,-68,-340,-324,false)
    cap(-132,-68,-268,-264,false)
    cap(-132,-80,-324,-268,true)
    cap(-80,-68,-324,-300,true)
    cap(-80,-68,-276,-268,true)
    -- Open shaft: X=-80..-68, Z=-300..-276. Stairs run south from the courtyard.
    -- 22 half-stud drops, final tread is the underground floor itself.
    for i=1,21 do
        local top=46-i*0.5
        local z=-300+i-0.5
        b("Underground stone stair tread",-80,-68,z-0.5,z+0.5,35,top,stone)
    end
    guard(-80.3,-300,-80.3,-276)
    guard(-67.7,-300,-67.7,-276)
    -- South end borders the existing curtain wall; the guard is above the shaft only.
    guard(-80.3,-276,-67.7,-276)
    for _, x in {-79.35,-68.65} do
        local a=Vector3.new(x,47.1,-300)
        local c=Vector3.new(x,36.1,-278)
        part(below,"Underground stair handrail",CFrame.lookAt((a+c)/2,c),Vector3.new(0.35,0.4,(c-a).Magnitude),oak,Enum.Material.Wood,false)
    end
    -- Hallway along the south side stays open; the shaft discharges into it.
    -- Two separate north-facing chambers, each with a six-stud doorway.
    b("Dungeon crypt dividing wall",-112,-110,-324,-284,35,43,stone)
    b("Crypt east dividing wall",-92,-90,-324,-284,35,43,stone)
    local function entrance(x1,x2,door)
        b("Underground chamber doorway pier",x1,door-3,-286,-284,35,43,stone)
        b("Underground chamber doorway pier",door+3,x2,-286,-284,35,43,stone)
        b("Underground arched lintel",door-3,door+3,-286,-284,41.5,43,trim)
    end
    entrance(-132,-112,-122)
    entrance(-110,-92,-101)
    -- Prison room: two visibly open cell doors; no moving doors or traps yet.
    for _, z in {-316,-304} do
        b("Dungeon cell partition",-132,-124,z-0.5,z+0.5,35,43,stone)
    end
    for _, z in {-320,-318,-310,-308,-298,-296} do
        p("Ancient iron cell bar",-124.2,-123.8,z-0.15,z+0.15,35,42,iron,Enum.Material.Metal,true)
    end
    p("Cell grille upper rail",-124.2,-123.8,-324,-290,42,42.3,iron,Enum.Material.Metal,true)
    for _, z in {-320,-310,-298} do
        b("Dungeon cell stone bench",-131,-129,z-1.4,z+1.4,35,36,trim)
    end
    -- Crypt: sarcophagi against the west/east sides, an open central aisle.
    for _, x in {-107,-95} do
        for _, z in {-318,-307,-295} do
            b("Royal sarcophagus base",x-1.7,x+1.7,z-2.8,z+2.8,35,36.4,dark)
            b("Royal sarcophagus carved lid",x-1.9,x+1.9,z-3,z+3,36.4,37.1,trim)
        end
    end
    -- Vault ribs are safely above the walking envelope.
    for _, z in {-320,-308,-296} do
        b("Crypt ceiling cross rib",-110,-92,z-0.45,z+0.45,42.3,43,trim)
    end
    for _, at in {Vector3.new(-130.8,40,-291),Vector3.new(-113.2,40,-310),Vector3.new(-109.2,40,-312),Vector3.new(-93.2,40,-296),Vector3.new(-86,40,-269.2),Vector3.new(-113,40,-269.2),Vector3.new(-81,40,-282)} do
        lantern(below,at,13,0.65)
    end
    below:SetAttribute("CitadelUndergroundRevision","17.11")
    -- Check the actual stair surfaces and dungeon/crypt navigation lanes.
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={below}
    ray.RespectCanCollide=true
    local overlap=OverlapParams.new()
    overlap.FilterType=Enum.RaycastFilterType.Include
    overlap.FilterDescendantsInstances={root}
    local terrainRay=RaycastParams.new()
    terrainRay.FilterType=Enum.RaycastFilterType.Include
    terrainRay.FilterDescendantsInstances={workspace.Terrain}
    terrainRay.IgnoreWater=true
    local samples,issues=0,0
    local function sample(x,y,z,w,d)
        samples+=1
        local hit=workspace:Raycast(Vector3.new(x,y+0.2,z),Vector3.new(0,-0.5,0),ray)
        local ok=hit and math.abs(hit.Position.Y-y)<0.1
        for _, obj in workspace:GetPartBoundsInBox(CFrame.new(x,y+3.2,z),Vector3.new(w,5.2,d),overlap) do
            if obj.CanCollide then ok=false break end
        end
        local rock=workspace:Raycast(Vector3.new(x,y+5.8,z),Vector3.new(0,-5.7,0),terrainRay)
        if rock then ok=false end
        if not ok then
            issues+=1
            if issues<=12 then warn("[Origins17.11] Underground route obstruction",x,y,z) end
        end
    end
    for i=1,22 do sample(-74,46-i*0.5,-300+i-0.5,3.8,0.3) end
    for x=-126,-74,4 do sample(x,35,-273,3.8,3.8) end
    for _, x in {-122,-101} do
        for z=-317,-273,4 do sample(x,35,z,3.2,3.2) end
    end
    root:SetAttribute("CitadelUndergroundSamples",samples)
    root:SetAttribute("CitadelUndergroundObstructions",issues)
    local report=string.format("[Origins17.11] Underground routes: %d/%d samples clear",samples-issues,samples)
    if issues==0 then print(report) else warn(report) end
end

"""
DOC="""\n\n### Update 17.11 — Underground dungeon and ancestral crypt\n\nHollow a bounded chamber in the existing royal terrace foundation, retaining the full base, surrounding stone piers, and a capped ceiling outside the courtyard stair shaft. A 22-step descent connects Y=46 to Y=35, with an eight-stud nominal ceiling height, open southern corridor, prison room, open cell gaps, six sarcophagi, and wall lanterns. Existing moat, ascent, great hall and ramparts remain unchanged. No combat encounters, loot, locked doors, traps or quests added. Runtime floor and clearance probes complement Studio testing.\n"""

def transform(s):
    if MARK in s: raise ValueError('Update 17.11 already installed; no files changed.')
    for anchor in ('[Origins17.10]', 'local function buildCitadelInteriors(', 'local function citadel(root, parent)', 'local function auditCitadel(', '"CitadelInteriorRevision"', '"CitadelRevision"', '"Accessible royal citadel"'):
        if anchor not in s: raise ValueError('Missing corrected 17.10 prerequisite: '+anchor)
    if re.search(r'^local function (wall|tower)\(',s,re.M): raise ValueError('Legacy helpers still present; install corrected 17.10 first.')
    pattern=r'(?m)^\s*box\(\s*"Citadel terrace foundation"\s*,\s*-148\s*,\s*-52\s*,\s*-340\s*,\s*-264\s*,\s*-4\s*,\s*45\s*,\s*dark\s*\)\s*\n\s*box\(\s*"Citadel flagstone terrace"\s*,\s*-148\s*,\s*-52\s*,\s*-340\s*,\s*-264\s*,\s*45\s*,\s*46\s*,\s*trim\s*\)'
    s,n=re.subn(pattern,'\n\tbuildCitadelUnderground(root, castle)',s)
    if n!=1: raise ValueError('Unexpected solid terrace geometry; no files changed.')
    anchor='local function citadel(root, parent)'
    if s.count(anchor)!=1: raise ValueError('Unexpected citadel definition count.')
    return s.replace(anchor,BUILD+'\n'+anchor,1)

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--dry-run',action='store_true');args=p.parse_args()
    root=Path.cwd();paths=(M,D)
    if not (root/'.git').is_dir() or not all(f.is_file() for f in paths): sys.exit(r'Run from C:\RiftHarvest after 17.10.')
    try: changed={M:transform(M.read_text(encoding='utf-8')),D:D.read_text(encoding='utf-8')+DOC}
    except ValueError as exc: sys.exit(str(exc))
    print('PASS: 17.10 citadel anchors found; bounded foundation and underground routes prepared.')
    for f in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+str(f))
    if args.dry_run: return
    def exe(name):return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(f.is_file() for f in (fmt,compiler,linter)):sys.exit('Missing validation tools; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('citadel-crypts-1711-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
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
    print('SUCCESS: Update 17.11 installed; backup:',backup)
    print('Run python scripts/check.py and inspect the underground dungeon and crypt in Studio. No commit or push performed.')

if __name__=='__main__':main()
