#!/usr/bin/env python3
"""RiftHarvest 17.4: even village grade and complete churchyard enclosure.
Requires 17.3. Run from repository root. --dry-run makes no changes.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys

SAN='src/server/OriginsSanctuary.luau'
SITE='src/server/SiteGround.luau'
HOL='src/server/AshenHollow.luau'
WORLD='src/server/World.luau'
PLAN='src/server/HollowPlan.luau'
DOC='docs/WILDLANDS.md'
PATHS=(SAN,SITE,HOL,WORLD,PLAN,DOC)
MARK='[Origins17.4]'

ENCLOSURE=r'''
-- The churchyard wraps the whole terrace and front garden. The front gate stays
-- open; the market and chapel are outside the enclosure. All railings are solid.
function Sanctuary.enclosure(parent)
    local boundary = folder(parent,"Complete churchyard enclosure")
    local function run(a,b,base)
        local length=(b-a).Magnitude
        local direction=(b-a).Unit
        local frame=CFrame.lookAt((a+b)/2,b)
        local function pieceAt(name,offset,size,tint,material)
            return Scenery.part(boundary,name,size,frame*CFrame.new(offset),tint,material,true)
        end
        pieceAt("Churchyard boundary masonry",Vector3.new(0,base+1.55,0),Vector3.new(1.35,3.1,length),stone,Enum.Material.Cobblestone)
        pieceAt("Churchyard boundary coping",Vector3.new(0,base+3.24,0),Vector3.new(1.65,0.28,length),pale,Enum.Material.Limestone)
        for _, y in {3.85,5.65} do
            pieceAt("Churchyard boundary oak rail",Vector3.new(0,base+y,0),Vector3.new(0.35,0.24,length),wood,Enum.Material.Wood)
        end
        local count=math.max(1,math.ceil(length/1.15))
        for i=0,count do
            local at=a+direction*(length*i/count)
            part(boundary,"Churchyard boundary picket",at+Vector3.new(0,base+4.8,0),Vector3.new(0.28,3,0.28),wood,Enum.Material.Wood,true)
        end
        local spans=math.max(1,math.ceil(length/12))
        for i=1,spans-1 do
            local at=a+direction*(length*i/spans)
            part(boundary,"Churchyard boundary pier",at+Vector3.new(0,base+3.35,0),Vector3.new(1.7,6.7,1.7),stone,Enum.Material.Cobblestone,true)
            part(boundary,"Churchyard boundary pier cap",at+Vector3.new(0,base+6.85,0),Vector3.new(2.05,0.35,2.05),pale,Enum.Material.Limestone,true)
        end
    end
    local function point(x,z) return Vector3.new(x,0,z) end
    -- High perimeter on the level terrace, set just inside its edge; the front
    -- returns end at the garden-side walls. The central 14-stud stairs stay clear.
    for _, side in {-1,1} do
        run(point(side*43.1,-63.1),point(side*43.1,23.1),5.7)
        run(point(side*43.1,23.1),point(side*31,23.1),5.7)
        -- The garden side is at ground level. Its end meets the solid raised
        -- terrace retaining wall; no gap from the lawn into the road.
        run(point(side*31,24),point(side*31,47),0.15)
    end
    run(point(-43.1,-63.1),point(43.1,-63.1),5.7)
    -- Existing tall gate and front fence are preserved, rather than duplicated.
end
'''

# Build a continuous flat surface in the inhabited portion, instead of carving
# a trench for each road. Distinct grade-cell material keeps grass beside roads.
MEADOW=r'''
    -- Fill the spaces BETWEEN protected footprints at exactly the same grade.
    -- Deliberately avoid the defensive ditch, the east pond and Blackridge cave.
    local function meadow(x1,x2,z1,z2)
        for z=math.floor(z1/4),math.ceil(z2/4)-1 do
            cells[z]=cells[z] or {}
            for x=math.floor(x1/4),math.ceil(x2/4)-1 do
                local ditch=x>=17 and x<22 and z>=-15 and z< -2
                local pond=x>=22 and z>=20 and z<36
                if not ditch and not pond and not cells[z][x] then
                    cells[z][x]="grass"
                end
            end
        end
    end
    meadow(-120,144,-92,228)
    -- Shoulders along the two east/west approach roads outside the village core.
    meadow(-292,-120,4,28)
    meadow(144,292,4,28)
'''

def once(s, pat, repl):
    result,n=re.subn(pat,lambda m:repl(m) if callable(repl) else repl,s,flags=re.M)
    if n!=1: raise ValueError(f'Expected 1 anchor, got {n}: {pat[:130]}')
    return result

def transform(old):
    s,g,h,w,p,d=(old[x] for x in PATHS)
    if MARK in h: raise ValueError('Update 17.4 already installed')
    if '[Origins17.3]' not in h or 'function Sanctuary.terrace' not in s: raise ValueError('Install 17.3 first')
    # Remove the old named parapet calls with balanced parentheses, accepting
    # both formatted multiline and unformatted single-line source.
    def remove_call(source, name):
        pattern = r'^[ \t]*part\(\s*terrace,\s*"' + re.escape(name) + r'",'
        matches=list(re.finditer(pattern,source,re.M))
        if len(matches)!=1: raise ValueError(f'Expected exactly one {name} call')
        m=matches[0]; depth=1; pos=m.end()
        while pos<len(source) and depth:
            if source[pos]=='(': depth+=1
            elif source[pos]==')': depth-=1
            pos+=1
        if depth: raise ValueError(f'Unclosed call: {name}')
        return source[:m.start()]+source[pos:].lstrip(' \t').removeprefix('\n')
    s=remove_call(s,'Side terrace parapet')
    s=remove_call(s,'Rear terrace parapet')
    # The loop containing just the old side parapet is now empty.
    s=once(s,r'^[ \t]*for _, side in \{\s*-1,\s*1\s*\} do[ \t]*\n[ \t]*end[ \t]*\n','')
    # Keep the inner front terrace railing, but shorten its side sections so they
    # meet rather than overlap the tall perimeter returns at X=31.
    s=once(s,r'for _, span in \{\s*\{\s*-44,\s*-8\.3\s*\},\s*\{\s*8\.3,\s*44\s*\}\s*\} do','for _, span in {{-31,-8.3},{8.3,31}} do')
    s=once(s,r'^return Sanctuary\s*$',ENCLOSURE+'\nreturn Sanctuary\n')
    h=once(h,r'^[ \t]*Sanctuary\.garden\(ruins\)', '\tSanctuary.garden(ruins)\n\tSanctuary.enclosure(ruins)')
    h=once(h,r'\[Origins17\.3\][^"\n]*',MARK+' level village grade and complete churchyard enclosure generated')
    # Route chapel access outside the new enclosure instead of into its plinth.
    h=once(h,r'paving\(church,\s*Vector3\.new\(-15,\s*0\.55,\s*23\),\s*Vector3\.new\(-58,\s*0\.55,\s*23\),\s*6,\s*246\)', 'paving(church, Vector3.new(0, 0.55, 54), Vector3.new(-58, 0.55, 54), 6, 246)')
    h=once(h,r'paving\(church,\s*Vector3\.new\(-58,\s*0\.5,\s*23\),\s*Vector3\.new\(-58,\s*0\.5,\s*5\),\s*5\.6,\s*269\)', 'paving(church, Vector3.new(-58, 0.5, 54), Vector3.new(-58, 0.5, 5), 5.6, 269)')
    h=once(h,r'paving\(street,\s*Vector3\.new\(4,\s*0\.46,\s*48\),\s*Vector3\.new\(44,\s*0\.46,\s*48\),\s*7\.2,\s*881\)', 'paving(street, Vector3.new(0, 0.46, 54), Vector3.new(37, 0.46, 54), 7.2, 881)\n\tpaving(street, Vector3.new(37, 0.46, 54), Vector3.new(37, 0.46, 47), 6, 882)')
    # West/east approach roads must terminate outside the terrace, not in masonry.
    w=once(w,r'Vector3\.new\(-34,\s*0\.25,\s*15\)', 'Vector3.new(-58, 0.25, 15)')
    w=once(w,r'Vector3\.new\(34,\s*0\.25,\s*15\)', 'Vector3.new(48, 0.25, 15)')
    p=once(p,r'Plan\.Roads = \{','Plan.Roads = {\n    { -73, 54, 0, 54, 6 },\n    { -58, 5, -58, 54, 6 },\n    { 0, 54, 48, 54, 7 },\n    { 37, 47, 37, 54, 6 },\n')
    # Protect the entire lawn and street shoulders in a common grid. Road/site
    # cells take priority, so this does not overwrite existing structural supports.
    g=once(g,r'^[ \t]*-- Coalesce cells into nonoverlapping rectangles[^\n]*',MEADOW+'\n\t-- Coalesce only adjacent cells with the same surface material.')
    g=once(g,r'if cells\[z\] and cells\[z\]\[x\] then\s*\n\s*local endX, endZ', 'if cells[z] and cells[z][x] then\n                local surface = cells[z][x]\n                local endX, endZ')
    g=once(g,r'while cells\[z\]\[endX\] do','while cells[z][endX] == surface do')
    g=once(g,r'if not cells\[endZ\]\[cx\] then','if cells[endZ][cx] ~= surface then')
    g=once(g,r'"Flush site support",\s*x \* 4,\s*endX \* 4,\s*z \* 4,\s*endZ \* 4,\s*Enum\.Material\.Ground,\s*dirt', '''if surface == "grass" then "Level village grassland" else "Flush site support",
                    x * 4, endX * 4, z * 4, endZ * 4,
                    if surface == "grass" then Enum.Material.Grass else Enum.Material.Ground,
                    if surface == "grass" then Color3.fromRGB(93,117,68) else dirt''')
    # Use a uniform string value to keep strict inferred cell types consistent.
    g=once(g,r'cells\[z\]\[x\] = true','cells[z][x] = "ground"')
    d+='\n\n### Update 17.4 - continuous village grade and enclosed churchyard\n\nAshen Hollow street shoulders and lawns now share the same flat support elevation. The churchyard perimeter follows the raised terrace sides and rear, and the front garden sides join the existing gate fence. The chapel and market routes pass outside the enclosure. The existing belfry, stair flights and awakening altar are unchanged.\n'
    assert s.count('function Sanctuary.enclosure(')==1 and h.count('Sanctuary.enclosure(ruins)')==1
    assert 'raiseParts(church, 5.2)' in h and 'Bourdon stair tread' in s
    assert 'cells[z][x] = "ground"' in g and 'cells[z][x]="grass"' in g
    return dict(zip(PATHS,(s,g,h,w,p,d)))

def main():
    ap=argparse.ArgumentParser(description=__doc__); ap.add_argument('--dry-run',action='store_true'); args=ap.parse_args()
    root=Path.cwd()
    if not (root/'.git').exists() or not all((root/x).is_file() for x in PATHS): sys.exit('Run from C:\\RiftHarvest after Update 17.3. No files changed.')
    old={x:(root/x).read_text(encoding='utf-8') for x in PATHS}
    try: new=transform(old)
    except (ValueError,AssertionError) as exc: sys.exit(f'Patch refused: {exc}. No files changed.')
    print('PASS: source anchors, grade grid, complete enclosure, belfry and altar preserved.')
    for x in PATHS: print(('Would update: ' if args.dry_run else 'Prepared: ')+x)
    if args.dry_run: return
    fmt=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
    if not fmt.is_file(): sys.exit('StyLua missing. No files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('church-174-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for x in PATHS:
        (backup/x).parent.mkdir(parents=True,exist_ok=True); shutil.copy2(root/x,backup/x)
    try:
        for x in PATHS: (root/x).write_text(new[x],encoding='utf-8',newline='\n')
        src=[x for x in PATHS if x.endswith('.luau')]
        for _ in range(2): subprocess.run([str(fmt),*src],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',*src],cwd=root,check=True)
        compiler=root/'.tools'/('luau-compile.exe' if sys.platform=='win32' else 'luau-compile')
        if compiler.is_file():
            for x in src: subprocess.run([str(compiler),'--null',x],cwd=root,check=True)
    except BaseException:
        for x in PATHS: shutil.copy2(backup/x,root/x)
        print('Update failed; originals restored.',file=sys.stderr); raise
    print('SUCCESS: Update 17.4 installed. Backup:',backup)
    print('Run python scripts/check.py. No commit or push performed.')
if __name__=='__main__': main()
