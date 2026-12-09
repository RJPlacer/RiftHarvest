"""RiftHarvest 17.10 — Royal castle interiors and accessible battlements.
Corrected installer: removes obsolete 17.6 helpers and palette constant.
Run from C:\\RiftHarvest after installing Update 17.9. --dry-run never writes.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys
M=Path('src/server/FallenKingdom.luau')
D=Path('docs/WILDLANDS.md')
MARK='[Origins17.10]'
BUILD=r'''
-- [Origins17.10] Build within the verified 17.9 terrace; no terrain or moat edits.
local function buildCitadelInteriors(root, castle)
    local rooms = folder(castle, "Explorable royal castle")
    local function b(name,x1,x2,z1,z2,y1,y2,tint)
        return masonry(rooms,name,(x1+x2)/2,(y1+y2)/2,(z1+z2)/2,x2-x1,y2-y1,z2-z1,tint)
    end
    local function guard(x1,z1,x2,z2,y)
        local a,bp=Vector3.new(x1,y+1.25,z1),Vector3.new(x2,y+1.25,z2)
        part(rooms,"Citadel battlement parapet",CFrame.lookAt((a+bp)/2,bp),Vector3.new(0.55,2.5,(bp-a).Magnitude),stone,Enum.Material.Cobblestone,true)
    end
    local function deck(x1,x2,z1,z2)
        b("Citadel curtain wall",x1,x2,z1,z2,46,61,stone)
        b("Citadel battlement deck",x1,x2,z1,z2,61,62,trim)
    end
    -- Join corner tower roofs with six-stud curtain walks; leave tower rooms hollow.
    deck(-132,-68,-334,-328)
    deck(-132,-68,-276,-270)
    deck(-142,-136,-324,-280)
    deck(-64,-58,-324,-313)
    deck(-64,-58,-299,-280)
    b("Citadel open east gate lintel",-64,-58,-313,-299,58,61,stone)
    b("Citadel east gate battlement",-64,-58,-313,-299,61,62,trim)
    for _, x in {-139,-61} do
        for _, z in {-331,-273} do
            local sx=if x < -100 then -1 else 1
            local sz=if z < -300 then -1 else 1
            -- Curtain walls occupy the middle six studs of each connecting face.
            -- An L-shaped courtyard corner opening avoids both solid curtain ends.
            local function span(a,c)
                return math.min(a,c),math.max(a,c)
            end
            local ox1,ox2=span(x+sx*5.6,x+sx*7)
            local ix1,ix2=span(x-sx*5.6,x-sx*7)
            b("Citadel guard tower outer side",ox1,ox2,z-7,z+7,46,61,stone)
            local za,zb=span(z+sz*7,z-sz*3.05)
            local zc,zd=span(z-sz*3.05,z-sz*7)
            b("Citadel guard tower inner side",ix1,ix2,za,zb,46,61,stone)
            b("Citadel corner door lintel",ix1,ix2,zc,zd,54,61,trim)
            local outerZ=z+sz*6.3
            b("Citadel guard tower outer wall",x-7,x+7,outerZ-0.7,outerZ+0.7,46,61,stone)
            local doorZ=z-sz*6.3
            local xa,xb=span(x+sx*7,x-sx*3.05)
            local xc,xd=span(x-sx*3.05,x-sx*7)
            b("Citadel guard tower doorway pier",xa,xb,doorZ-0.7,doorZ+0.7,46,61,stone)
            b("Citadel guard tower doorway lintel",xc,xd,doorZ-0.7,doorZ+0.7,54,61,trim)
            b("Citadel tower lookout floor",x-7,x+7,z-7,z+7,61,62,trim)
            -- Guard all exposed edges, with six-stud gaps precisely at curtain joins.
            guard(x-6.7,z+sz*6.7,x+6.7,z+sz*6.7,62)
            guard(x+sx*6.7,z-6.7,x+sx*6.7,z+6.7,62)
            for _, side in {-1,1} do
                guard(x+side*3,z-sz*6.7,x+side*6.7,z-sz*6.7,62)
                guard(x-sx*6.7,z+side*3,x-sx*6.7,z+side*6.7,62)
            end
            for i=-1,1 do
                b("Citadel tower crown merlon",x+i*4-1,x+i*4+1,z+sz*6.7-0.65,z+sz*6.7+0.65,64.5,66,trim)
            end
            -- Benches and lanterns are outside the six-stud entry lane.
            b("Guardroom stone bench",math.min(x+sx*5.2,x+sx*3.6),math.max(x+sx*5.2,x+sx*3.6),z-3.8,z+3.8,46,47.15,trim)
            lantern(rooms,Vector3.new(x+sx*4.8,53,z),11,0.55)
        end
    end
    guard(-132,-333.7,-68,-333.7,62)
    guard(-132,-328.3,-68,-328.3,62)
    guard(-132,-270.3,-68,-270.3,62)
    guard(-132,-275.7,-94,-275.7,62)
    guard(-88,-275.7,-68,-275.7,62)
    guard(-141.7,-324,-141.7,-280,62)
    guard(-136.3,-324,-136.3,-280,62)
    guard(-58.3,-324,-58.3,-280,62)
    guard(-63.7,-324,-63.7,-280,62)
    -- A straight 32-tread stair in the southern courtyard rises from Y=46 to 62.
    -- The southern hall facade stops at Z=-291, leaving the stair clear.
    for i=1,32 do
        local top=46+i*0.5
        local x=-126+(i-0.5)
        b("Citadel battlement stair tread",x-0.5,x+0.5,-287,-279,46,top,stone)
    end
    for _, z in {-287.35,-278.65} do
        local a,bp=Vector3.new(-126,47.3,z),Vector3.new(-94,63.3,z)
        part(rooms,"Citadel stair guard",CFrame.lookAt((a+bp)/2,bp),Vector3.new(0.7,2.5,(bp-a).Magnitude),trim,Enum.Material.Cobblestone,true)
    end
    b("Citadel stair landing",-94,-88,-287,-276,61,62,trim)
    guard(-94,-286.7,-88,-286.7,62)
    guard(-88.3,-287,-88.3,-276,62)
    guard(-93.7,-279,-93.7,-276,62)
    -- Hall has a 10-stud through passage on Z=-306, preserving the 17.9 audit route.
    local hall=folder(rooms,"Royal great hall and side chambers")
    local function h(name,x1,x2,z1,z2,y1,y2,tint,mat,solid)
        return block(hall,name,(x1+x2)/2,(y1+y2)/2,(z1+z2)/2,x2-x1,y2-y1,z2-z1,tint,mat or Enum.Material.Cobblestone,solid~=false)
    end
    local function hw(name,x1,x2,z1,z2,y1,y2)
        return h(name,x1,x2,z1,z2,y1,y2,stone)
    end
    hw("Royal hall north wall",-131,-83,-321,-319.5,46,60)
    hw("Royal hall south wall",-131,-83,-292.5,-291,46,60)
    for _, x in {-130.25,-83.75} do
        hw("Royal hall entrance pier",x-0.75,x+0.75,-319.5,-311,46,60)
        hw("Royal hall entrance pier",x-0.75,x+0.75,-301,-292.5,46,60)
        hw("Royal hall high door lintel",x-0.75,x+0.75,-311,-301,55,60)
    end
    -- Two western rooms; enter from the central aisle, not through the walls.
    for _, z in {-318,-294} do
        local a=if z < -306 then -319.5 else -301
        local c=if z < -306 then -311 else -292.5
        hw("Royal chamber partition",-114,-112.5,a,c,46,56)
        local face=if z < -306 then -311.75 else -300.25
        hw("Royal chamber doorway pier",-129.5,-125,face-0.75,face+0.75,46,56)
        hw("Royal chamber doorway pier",-119,-114,face-0.75,face+0.75,46,56)
        hw("Royal chamber lintel",-125,-119,face-0.75,face+0.75,54,56)
        hw("Royal chamber roof",-129.5,-112.5,a,c,56,57)
    end
    -- Throne at the north end of the hall, central east-west lane stays empty.
    h("Royal throne dais",-108,-94,-318.5,-314,46,46.5,trim)
    h("Ancient throne seat",-103,-99,-318,-315.5,46.5,48.2,dark)
    h("Ancient throne high back",-103,-99,-318.6,-317.8,48.2,53,trim)
    for _, x in {-103.4,-98.6} do
        h("Ancient throne arm",x-0.35,x+0.35,-318,-315.4,48.2,49.4,trim)
    end
    -- Original heraldry, a narrow carpet, and partial roof beams high overhead.
    h("Faded royal carpet",-105,-97,-314,-309,46.01,46.055,cloth,Enum.Material.Fabric,false)
    for _, x in {-109,-90} do
        h("Great hall surviving roof beam",x-0.45,x+0.45,-319.5,-292.5,58.5,59.6,oak,Enum.Material.Wood,true)
        lantern(hall,Vector3.new(x,53.2,-318.7),12,0.7)
    end
    for _, z in {-319.35,-292.65} do
        h("Royal hall faded standard",-89,-85,z-0.08,z+0.08,50,56,cloth,Enum.Material.Fabric,false)
        h("Royal hall gold emblem",-87.2,-86.8,z-0.12,z+0.12,51.5,54.5,gold,Enum.Material.Metal,false)
    end
    -- North chamber: bed and writing desk. South chamber: storage and armory racks.
    h("Royal chamber bed frame",-129,-125.5,-319,-314,46,47.1,oak,Enum.Material.Wood,true)
    h("Royal chamber mattress",-128.8,-125.7,-318.8,-314.2,47.1,47.5,cloth,Enum.Material.Fabric,true)
    h("Royal chamber writing desk",-118,-114.5,-319,-317.2,46,48.2,oak,Enum.Material.Wood,true)
    h("Armory storage chest",-129,-126,-296,-293.1,46,48,oak,Enum.Material.Wood,true)
    h("Armory weapon rack",-118,-114.5,-294.4,-293.2,46,49.5,oak,Enum.Material.Wood,true)
    lantern(hall,Vector3.new(-117,52,-318.4),10,0.6)
    lantern(hall,Vector3.new(-117,52,-293.5),10,0.6)
    rooms:SetAttribute("CitadelInteriorRevision","17.10")
    -- Probe actual walkable geometry; no spawning or gameplay changes on failure.
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={castle}
    ray.RespectCanCollide=true
    local overlap=OverlapParams.new()
    overlap.FilterType=Enum.RaycastFilterType.Include
    overlap.FilterDescendantsInstances={root}
    local samples,issues=0,0
    local function sample(x,y,z,w,d)
        samples+=1
        local hit=workspace:Raycast(Vector3.new(x,y+0.2,z),Vector3.new(0,-0.45,0),ray)
        local ok=hit and math.abs(hit.Position.Y-y)<0.09
        for _, obj in workspace:GetPartBoundsInBox(CFrame.new(x,y+3.2,z),Vector3.new(w,5.2,d),overlap) do
            if obj.CanCollide then ok=false break end
        end
        if not ok then
            issues+=1
            if issues<=12 then warn("[Origins17.10] Interior route obstruction",x,y,z) end
        end
    end
    for x=-130,-54,4 do sample(x,46,-306,3.8,3.8) end
    for _, x in {-139,-61} do
        for _, z in {-331,-273} do
            local sign=if z < -300 then 1 else -1
            local inward=if x < -100 then 1 else -1
            sample(x,46,z,3.6,3.6)
            sample(x+inward*3.2,46,z+sign*3.2,3.2,3.2)
            sample(x+inward*5.05,46,z+sign*5.5,3.2,3.2)
            sample(x+inward*5.05,46,z+sign*7.6,3.2,3.2)
            sample(x,62,z,3.6,3.6)
        end
    end
    for _, z in {-331,-273} do
        for x=-139,-61,3 do sample(x,62,z,3.6,3.6) end
    end
    for _, x in {-139,-61} do
        for z=-331,-273,3 do sample(x,62,z,3.6,3.6) end
    end
    for i=1,32 do sample(-126+i-0.5,46+i*0.5,-283,0.32,3.6) end
    for z=-283,-273,2 do sample(-91,62,z,3.6,3.6) end
    for _, z in {-315,-297} do sample(-122,46,z,3.6,3.6) end
    root:SetAttribute("CitadelInteriorSamples",samples)
    root:SetAttribute("CitadelInteriorObstructions",issues)
    local report=string.format("[Origins17.10] Castle interior and battlement routes: %d/%d samples clear",samples-issues,samples)
    if issues==0 then print(report) else warn(report) end
end


'''
DOC='''\n\n### Update 17.10 — Royal castle interiors and accessible battlements\n\nWithin the 17.9 terrace, replace the solid landmark towers and marked hall footprint with four hollow guardrooms, connected Y=62 tower lookouts and curtain walks, a 32-tread courtyard stair, an open royal hall with throne dais, a furnished royal chamber and an armory storage room. Retain the Y=46 central east-west passage, east gate, existing approach, terrain, moat and ward. Roofs over side rooms are decorative and not accessible. No NPCs, loot, quests or underground excavation added. Runtime floor and clearance probes supplement Studio player testing.\n'''

def remove_legacy_helpers(source):
    # Top-level definitions in the StyLua-formatted module end at an
    # unindented `end`. Never remove a nested function or a live reference.
    for name in ('wall', 'tower'):
        pattern = rf'^local function {name}\([^\n]*\)\n[\s\S]*?^end[ \t]*\n'
        matches = list(re.finditer(pattern, source, re.MULTILINE))
        if len(matches) != 1:
            raise ValueError(f'Expected one legacy {name} helper; found {len(matches)}. No files changed.')
        match = matches[0]
        remainder = source[:match.start()] + source[match.end():]
        if re.search(rf'\b{name}\s*\(', remainder):
            raise ValueError(f'Legacy {name} still has a reference. No files changed.')
        source = remainder
    palette = r'^local green = Color3\.fromRGB\(74,\s*92,\s*58\)[ \t]*\n'
    source, count = re.subn(palette, '', source, flags=re.MULTILINE)
    if count != 1 or re.search(r'\bgreen\b', source):
        raise ValueError('Unexpected legacy green palette references; no files changed.')
    source = source.replace('-- Outer defenses: the royal citadel still uses the original wall/tower helpers.',
                            '-- Outer defenses: accessible ramparts and hollow bastions.', 1)
    return source

def transform(s):
    if MARK in s: raise ValueError('Update 17.10 already installed; no files changed.')
    anchors=('local function citadel(root, parent)', 'local function auditCitadel(root, parent)', 'castle:SetAttribute("CitadelRevision", "17.9")', '"Accessible royal citadel"', '"Citadel flagstone terrace"', '"Future royal great hall foundation"', '-- Retain a solid stone ruin silhouette on the outer edges.', '-- Guard exposed deck edges, leaving only the aligned east gate bridge.')
    for a in anchors:
        # Allow unformatted previous updater output as well as StyLua output.
        if a not in s and a.replace(', ', ',') not in s: raise ValueError('Missing prerequisite: '+a)
    a=s.index('-- Retain a solid stone ruin silhouette on the outer edges.')
    b=s.index('-- Guard exposed deck edges, leaving only the aligned east gate bridge.',a)
    s=s[:a]+'buildCitadelInteriors(root, castle)\n\t'+s[b:]
    anchor='local function citadel(root, parent)'
    if s.count(anchor)!=1: raise ValueError('Unexpected citadel function count.')
    return remove_legacy_helpers(s.replace(anchor,BUILD+'\n'+anchor,1))

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--dry-run',action='store_true');args=p.parse_args()
    root=Path.cwd();paths=(M,D)
    if not (root/'.git').is_dir() or not all(f.is_file() for f in paths): sys.exit(r'Run from C:\RiftHarvest after 17.9.')
    try: changed={M:transform(M.read_text(encoding='utf-8')),D:D.read_text(encoding='utf-8')+DOC}
    except ValueError as exc: sys.exit(str(exc))
    print('PASS: 17.9 anchors found; obsolete wall/tower helpers and green palette removed from proposed source.')
    for f in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+str(f))
    if args.dry_run: return
    def exe(name):return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(f.is_file() for f in (fmt,compiler,linter)):sys.exit('Missing validation tools; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('citadel-interiors-1710-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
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
    print('SUCCESS: Update 17.10 installed; backup:',backup)
    print('Run python scripts/check.py and inspect the castle interior and battlements in Studio. No commit or push performed.')

if __name__=='__main__':main()
