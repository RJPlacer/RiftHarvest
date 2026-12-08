#!/usr/bin/env python3
"""RiftHarvest 17.3: raised church terrace, taller gate and accessible front belfry.
Run from the repository root. Dry run validates all source anchors without writing.
Requires the 17.2.1 sanctuary (commit f7fc5a4 or compatible).
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys

SAN = 'src/server/OriginsSanctuary.luau'
CH = 'src/server/OriginsChurch.luau'
HOL = 'src/server/AshenHollow.luau'
SITE = 'src/server/SiteGround.luau'
PLAN = 'src/server/HollowPlan.luau'
DOC = 'docs/WILDLANDS.md'
MARK = '[Origins17.3]'

TOWER = '''local function bellTower(parent)
    local tower = folder(parent, "Bourdon bell tower")
    -- Build in the original bell coordinate frame, then translate the complete tower.
    local z = -66
    local floor = 0.57
    local top = floor + 42
    local function masonry(name, x, y, dz, w, h, d)
        return part(tower, name, Vector3.new(x,y,z+dz), Vector3.new(w,h,d), stone, Enum.Material.Cobblestone, true)
    end
    local function deck(name, x, y, dz, w, d)
        return part(tower,name,Vector3.new(x,y-0.25,z+dz),Vector3.new(w,0.5,d),pale,Enum.Material.Limestone,true)
    end
    local function rail(a, b)
        Scenery.part(tower,"Belfry guard rail",Vector3.new(0.24,0.24,(b-a).Magnitude+0.08),CFrame.lookAt((a+b)/2,b),iron,Enum.Material.Metal,true)
    end
    local function fence(x1, z1, x2, z2, y)
        local a = Vector3.new(x1,y,z+z1)
        local b = Vector3.new(x2,y,z+z2)
        local n = math.max(1,math.ceil((b-a).Magnitude/1.35))
        for i=0,n do
            local at=a:Lerp(b,i/n)
            part(tower,"Belfry safety baluster",at+Vector3.new(0,1.5,0),Vector3.new(0.18,3,0.18),iron,Enum.Material.Metal,true)
        end
        rail(a+Vector3.new(0,2.85,0),b+Vector3.new(0,2.85,0))
        rail(a+Vector3.new(0,1.5,0),b+Vector3.new(0,1.5,0))
    end
    -- Hollow 20x20 shaft; the east doorway joins the nave, and the south doorway
    -- opens directly onto the terrace. Both reach the bottom landing.
    deck("Bell tower entrance floor",0,floor,0,20,20)
    masonry("Tower west wall",-9.35,(floor+top)/2,0,1.3,42,20)
    masonry("Tower north wall",0,(floor+top)/2,-9.35,17.4,42,1.3)
    for _, side in {-1,1} do
        masonry("Tower side doorway jamb",9.35,floor+3.6,side*6.7,1.3,7.2,6.6)
    end
    masonry("Tower east upper wall",9.35,(floor+7.2+top)/2,0,1.3,42-7.2,20)
    masonry("Tower front doorway left jamb",-8.5,floor+3.6,9.35,3,7.2,1.3)
    masonry("Tower front doorway right jamb",4.5,floor+3.6,9.35,11,7.2,1.3)
    masonry("Tower front upper wall",0,(floor+7.2+top)/2,9.35,17.4,42-7.2,1.3)
    -- A continuous 6-flight switchback: 14 risers of 0.5 per flight, 7-stud rise.
    -- End landings are 3.1 studs deep and the paired flights have 14 studs of pitch clearance.
    for flight=1,6 do
        local side=if flight%2==1 then -1 else 1
        local direction=side
        local cx=side*4.35
        local startY=floor+(flight-1)*7
        for step=1,14 do
            local dz=direction*(-5.6+(step-0.5)*0.8)
            local y=startY+step*0.5
            deck("Bourdon stair tread",cx,y,dz,7.65,0.84)
            -- Central handrail is collidable, with posts on the stair edge.
            if step%2==0 or step==1 then
                part(tower,"Stair handrail post",Vector3.new(side*0.53,y+1.25,z+dz),Vector3.new(0.18,2.5,0.18),iron,Enum.Material.Metal,true)
            end
        end
        rail(Vector3.new(side*0.53,startY+2.5,z-direction*5.6),Vector3.new(side*0.53,startY+9.5,z+direction*5.6))
        local landingY=startY+7
        deck("Bourdon switchback landing",0,landingY,direction*7.15,17.4,3.14)
        local lampZ=direction*8.5
        part(tower,"Tower lantern bracket",Vector3.new(-8.1,landingY+2.65,z+lampZ),Vector3.new(1.1,0.18,0.18),iron,Enum.Material.Metal,false)
        light(tower,"Tower stair lantern",Vector3.new(-7.65,landingY+2.12,z+lampZ),12,0.9)
    end
    -- Belfry deck deliberately leaves the final right-hand flight open.
    -- The penultimate flight below the left deck retains 6.5 studs of clearance.
    deck("Belfry west viewing deck",-4.2,top,0,9,11.2)
    deck("Belfry east perimeter deck",8.25,top,0,0.9,11.2)
    deck("Belfry north viewing deck",0,top,-7.15,17.4,3.14)
    fence(0.3,-5.6,0.3,5.6,top)
    fence(0.3,-5.6,7.8,-5.6,top)
    fence(7.8,-5.6,7.8,5.6,top)
    -- Outer parapets prevent falling through the four open belfry arches.
    for _, side in {-1,1} do
        masonry("Belfry parapet",0,top+0.65,side*9.35,20,1.3,1.3)
        masonry("Belfry parapet",side*9.35,top+0.65,0,1.3,1.3,17.4)
        fence(-8.1,side*8.55,8.1,side*8.55,top+1.3)
        fence(side*8.55,-8.1,side*8.55,8.1,top+1.3)
        for _, dz in {-8.65,8.65} do
            masonry("Belfry pier",side*8.65,49.9,dz,2.7,15,2.7)
        end
        arch(tower,"Belfry stone arch",Vector3.new(side*8.65,50,z),7.3,6.3,0.95,pale,true)
        arch(tower,"Belfry stone arch",Vector3.new(0,50,z+side*8.65),7.3,6.3,0.95,pale,false)
        -- Cornices are perimeter strips rather than solid slabs across the stairwell.
        for _, y in {12,26,42.4} do
            part(tower,"Tower perimeter cornice",Vector3.new(side*9.65,y,z),Vector3.new(1.7,0.55,21),pale,Enum.Material.Limestone,false)
            part(tower,"Tower perimeter cornice",Vector3.new(0,y,z+side*9.65),Vector3.new(20,0.55,1.7),pale,Enum.Material.Limestone,false)
        end
    end
    masonry("Bell tower eaves",0,57.6,0,21,1.0,21)
    for _, side in {-1,1} do
        part(tower,"Belfry pitched roof",Vector3.new(side*5.3,61.2,z),Vector3.new(12.7,0.75,22),slate,Enum.Material.Slate,true,CFrame.Angles(0,0,-side*math.atan(6.4/10.6)))
    end
    part(tower,"Belfry ridge",Vector3.new(0,64.4,z),Vector3.new(0.9,0.85,22),slate,Enum.Material.Slate,true)
    part(tower,"Bourdon oak headstock",Vector3.new(0,54.9,z),Vector3.new(19.5,0.95,1.15),wood,Enum.Material.Wood,true)
    -- Hollow bell skin: overlapping tapered bronze bands, open mouth and hanging clapper.
'''
# Headstock needs physical support across the open sides, not floating between the piers.
TOWER = TOWER.replace('    -- Hollow bell skin:', '''    for _, side in {-1,1} do
        part(tower,"Bell headstock bearing beam",Vector3.new(side*8.65,54.6,z),Vector3.new(1.3,0.8,18.5),wood,Enum.Material.Wood,true)
    end
    -- Hollow bell skin:''')

TERRACE = '''-- A level masonry terrace, independent of the voxel terrain underneath.
function Sanctuary.terrace(parent)
    local terrace = folder(parent,"Raised Origins church terrace")
    local front = 24
    local rise = 5.7
    part(terrace,"Continuous stone plinth",Vector3.new(0,0.5,-20),Vector3.new(88,9.4,88),stone,Enum.Material.Cobblestone,true)
    part(terrace,"Level terrace coping",Vector3.new(0,5.45,-20),Vector3.new(88,0.5,88),pale,Enum.Material.Limestone,true)
    -- Horizontal trim bands emphasize that the base is one rectangular platform.
    for _, side in {-1,1} do
        for _, y in {0.45,3.0,5.05} do
            part(terrace,"Terrace side ashlar trim",Vector3.new(side*44.08,y,-20),Vector3.new(0.18,0.36,88),slate,Enum.Material.Slate,false)
            part(terrace,"Terrace end ashlar trim",Vector3.new(0,y,-20+side*44.08),Vector3.new(88,0.36,0.18),slate,Enum.Material.Slate,false)
        end
    end
    -- Steps descend to the garden path; the top is flush with the coping.
    for i=1,12 do
        local h=rise*i/12
        local dz=front+(12-i+0.5)*1.1
        part(terrace,"Broad church entrance stair",Vector3.new(0,h/2,dz),Vector3.new(14,h,1.14),stone,Enum.Material.Cobblestone,true)
        part(terrace,"Church stair nosing",Vector3.new(0,h+0.015,dz+0.42),Vector3.new(13.9,0.03,0.19),pale,Enum.Material.Limestone,false)
    end
    -- Two continuous low balustrades frame the stair rather than obstruct its center.
    for _, side in {-1,1} do
        for i=1,12 do
            local h=rise*i/12
            local dz=front+(12-i+0.5)*1.1
            part(terrace,"Stair cheek wall",Vector3.new(side*7.6,(h+0.7)/2,dz),Vector3.new(1.2,h+0.7,1.14),stone,Enum.Material.Cobblestone,true)
        end
        -- Edge rails leave the entire central approach and tower doorway open.
        for _, span in {{-44,-8.3},{8.3,44}} do
            part(terrace,"Front terrace parapet",Vector3.new((span[1]+span[2])/2,6.38,23.5),Vector3.new(span[2]-span[1],1.36,0.8),stone,Enum.Material.Cobblestone,true)
        end
    end
    -- Side/back coping is guarded; no railing runs through either doorway.
    for _, side in {-1,1} do
        part(terrace,"Side terrace parapet",Vector3.new(side*43.6,6.38,-20),Vector3.new(0.8,1.36,88),stone,Enum.Material.Cobblestone,true)
    end
    part(terrace,"Rear terrace parapet",Vector3.new(0,6.38,-63.6),Vector3.new(88,1.36,0.8),stone,Enum.Material.Cobblestone,true)
end

'''
# Avoid constructing the front parapet twice; it is independent of the stair cheeks.
TERRACE = TERRACE.replace('''        -- Edge rails leave the entire central approach and tower doorway open.
        for _, span in {{-44,-8.3},{8.3,44}} do
            part(terrace,"Front terrace parapet",Vector3.new((span[1]+span[2])/2,6.38,23.5),Vector3.new(span[2]-span[1],1.36,0.8),stone,Enum.Material.Cobblestone,true)
        end
    end''','''    end
    -- Edge rails leave the entire central approach and tower doorway open.
    for _, span in {{-44,-8.3},{8.3,44}} do
        part(terrace,"Front terrace parapet",Vector3.new((span[1]+span[2])/2,6.38,23.5),Vector3.new(span[2]-span[1],1.36,0.8),stone,Enum.Material.Cobblestone,true)
    end''')

GATE = '''    -- Taller churchyard enclosure; existing market and chapel side routes stay open.
    for _, side in {-1,1} do
        local x=side*9.0
        part(garden,"Gate masonry post",Vector3.new(x,4.4,47),Vector3.new(2.4,8.8,2.4),stone,Enum.Material.Cobblestone,true)
        part(garden,"Gate pier cap",Vector3.new(x,8.95,47),Vector3.new(2.9,0.55,2.9),pale,Enum.Material.Limestone,true)
        part(garden,"Gate pier footing",Vector3.new(x,0.65,47),Vector3.new(2.9,1.3,2.9),slate,Enum.Material.Slate,true)
        beam(garden,"Gate lantern bracket",Vector3.new(x,6.9,48.0),Vector3.new(x,6.9,49.15),0.2,0.2,iron,Enum.Material.Metal)
        part(garden,"Gate lantern hanger",Vector3.new(x,6.66,49.15),Vector3.new(0.15,0.55,0.15),iron,Enum.Material.Metal,false)
        light(garden,"Gate lantern",Vector3.new(x,6.05,49.15),20,1.6)
        -- Tall open oak leaves stay parallel to the path, outside the 14-stud aisle.
        for j=0,8 do
            local height=6.2+0.65*math.sin(j*math.pi/8)
            part(garden,"Open oak gate slat",Vector3.new(side*7.65,height/2+0.15,46-j*0.67),Vector3.new(0.28,height,0.4),wood,Enum.Material.Wood,true)
        end
        for _, y in {0.85,3.0,5.65} do
            part(garden,"Gate cross rail",Vector3.new(side*7.65,y,43.32),Vector3.new(0.38,0.32,5.8),wood,Enum.Material.Wood,true)
        end
        part(garden,"Gate hinge upright",Vector3.new(side*7.65,3.3,46.3),Vector3.new(0.5,6.6,0.52),iron,Enum.Material.Metal,true)
        -- 3.1-stud masonry base and 3-stud pickets, for a six-stud enclosure.
        part(garden,"Churchyard masonry wall",Vector3.new(side*20.4,1.55,47),Vector3.new(20.4,3.1,1.35),stone,Enum.Material.Cobblestone,true)
        part(garden,"Garden wall coping",Vector3.new(side*20.4,3.24,47),Vector3.new(20.5,0.28,1.65),pale,Enum.Material.Limestone,true)
        for i=0,16 do
            part(garden,"Oak garden picket",Vector3.new(side*(10.8+i*1.2),4.8,47),Vector3.new(0.23,3.0,0.32),wood,Enum.Material.Wood,true)
        end
        for _, y in {3.85,5.65} do
            part(garden,"Garden fence rail",Vector3.new(side*20.4,y,47),Vector3.new(20.4,0.24,0.35),wood,Enum.Material.Wood,true)
        end
        part(garden,"End garden pier",Vector3.new(side*31,3.35,47),Vector3.new(2.0,6.7,2.0),stone,Enum.Material.Cobblestone,true)
        part(garden,"End garden pier cap",Vector3.new(side*31,6.85,47),Vector3.new(2.5,0.35,2.5),pale,Enum.Material.Limestone,true)
'''


def once(s, pattern, replacement):
    out, n = re.subn(pattern, lambda m: replacement(m) if callable(replacement) else replacement, s, flags=re.M)
    if n != 1:
        raise ValueError(f'Expected one source match, got {n}: {pattern[:100]}')
    return out


def transform(old):
    s,c,h,g,p,d = (old[x] for x in (SAN,CH,HOL,SITE,PLAN,DOC))
    if MARK in h:
        raise ValueError('Update 17.3 is already installed.')
    if '[Origins17.2.1]' not in h or 'Expanded Origins nave v17.1' not in c:
        raise ValueError('Expected Update 17.2.1 / expanded church. Check current source.')
    s = once(s,r'^local function bellTower\(parent\)[\s\S]*?^[ \t]*-- Hollow bell skin:[^\n]*\n',TOWER)
    # Preserve the existing hollow bronze bell, including clapper and inscription rings.
    s = once(s,r'^end\n(?=function Sanctuary\.interior\(nave\))','''    for _, child in tower:GetDescendants() do
        if child:IsA("BasePart") then
            child.CFrame += Vector3.new(-32,0,74)
        end
    end
end
''')
    s = once(s,r'^function Sanctuary\.garden\(parent\)',TERRACE+'function Sanctuary.garden(parent)')
    s = once(s,r'^[ \t]*-- Low front fence[^\n]*\n[\s\S]*?(?=^[ \t]*for _, z in \{\s*31,\s*40\s*\} do)',GATE)
    s = once(s,r'Vector3\.new\(0,\s*0\.13,\s*55\.15\)', 'Vector3.new(0, 0.13, 60.6)')
    s = once(s,r'Vector3\.new\(15,\s*0\.4,\s*57\.7\)', 'Vector3.new(15, 0.4, 46.8)')
    # Provide a real left-side nave doorway, without deleting the column/window above it.
    c = once(c,r'^[ \t]*p\("Nave masonry wall",\s*x,\s*4\.3,\s*z,\s*1\.9,\s*7\.5,\s*12\.05,\s*stone,\s*true\)', '''            if side == -1 and z == 8 then
                for _, edge in {-1,1} do
                    p("Bell stair doorway jamb",x,4.3,z+edge*4.65,1.9,7.5,2.75,stone,true)
                end
                p("Bell stair doorway lintel",x,7.7,z,1.9,0.7,6.6,stone,true)
            else
                p("Nave masonry wall",x,4.3,z,1.9,7.5,12.05,stone,true)
            end''')
    # The new tower occupies the first two west buttress sites. Remove both there.
    c = once(c,r'^[ \t]*p\("Exterior flying buttress foot"[\s\S]*?(?=^[ \t]*-- Decorative continuous longitudinal stone course\.)',lambda m:'            if not (side == -1 and (z == 8 or z == -4)) then\n'+m.group(0)+'            end\n')
    # Remove the decorative low dado crossing the new opening (not the other bays).
    c = once(c,r'^[ \t]*p\(\s*"Interior dado course",[\s\S]*?^[ \t]*\)\s*\n',lambda m:'            if not (side == -1 and z == 8) then\n'+m.group(0)+'            end\n')
    c = c.replace('raises this entire model by 3.2 studs', 'raises this entire model by 5.2 studs')
    # The tower is now attached to the west wall; leave the other facade buttress and spire alone.
    h = once(h,r'raiseParts\(church,\s*3\.2\)', 'raiseParts(church, 5.2)')
    h = once(h,r'foundationAndStairs\(ruins,\s*0,\s*-20\.5,\s*51,\s*74,\s*16\.5,\s*10\.6,\s*3\.65,\s*10\)', 'Sanctuary.terrace(ruins)')
    h = once(h,r'Vector3\.new\(0,\s*0\.40,\s*26\.3\)', 'Vector3.new(0, 0.40, 37.2)')
    h = once(h,r'\[Origins17\.2\.1\] Church garden, sanctuary and bourdon generated',MARK+' raised terrace, taller gate and accessible front belfry generated')
    g = once(g,r'\{\s*"Castle courtyard support"\s*,[^}]+\}', '{ "Castle courtyard support", -48, 48, -68, 40 }')
    g = once(g,r'^[ \t]*\{\s*"Bourdon tower ground"\s*,[^}]+\},\s*\n','')
    p = once(p,r'or inRect\(x,\s*z,\s*28,\s*72,\s*36,\s*68,\s*margin\)', 'or inRect(x, z, 28, 72, 36, 68, margin)\n        or inRect(x, z, -44, 44, -64, 52, margin)')
    d += '\n\n### Update 17.3 - raised Origins terrace and accessible bourdon\n\nThe Church of Origins now uses an 88 x 88 stud continuous masonry terrace, twelve broad entrance steps and a taller churchyard gate. The existing bronze bourdon moves into a hollow front-left tower, with six switchback flights, 84 treads, landings and safety rails. The bell is decorative; no sound asset or ringing action was introduced. Existing awakening and altar logic remain unchanged.\n'
    assert 'Bell tower masonry shaft' not in s
    assert 'Vector3.new(-32,0,74)' in s
    assert s.count('function Sanctuary.terrace(')==1 and h.count('Sanctuary.terrace(ruins)')==1
    assert h.count('Sanctuary.garden(ruins)')==1 and c.count('Sanctuary.interior(nave)')==1
    assert 'world.altar.Transparency = 1' in h and 'raiseParts(church, 5.2)' in h
    assert 'Cast bronze bourdon shell' in s
    return dict(zip((SAN,CH,HOL,SITE,PLAN,DOC),(s,c,h,g,p,d)))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run',action='store_true')
    args=parser.parse_args()
    root=Path.cwd()
    paths=(SAN,CH,HOL,SITE,PLAN,DOC)
    if not (root/'.git').exists() or not all((root/x).is_file() for x in paths):
        sys.exit('Run from C:\\RiftHarvest with Update 17.2.1 installed. No files changed.')
    old={x:(root/x).read_text(encoding='utf-8') for x in paths}
    try: new=transform(old)
    except (ValueError,AssertionError) as exc: sys.exit(f'Patch refused: {exc}. No files changed.')
    print('PASS: source anchors, single terrace, front belfry, preserved altar and bell shell.')
    for x in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+x)
    if args.dry_run: return
    formatter=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
    if not formatter.is_file(): sys.exit('StyLua missing; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('church-173-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for x in paths:
        (backup/x).parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(root/x,backup/x)
    try:
        for x in paths: (root/x).write_text(new[x],encoding='utf-8',newline='\n')
        sources=[x for x in paths if x.endswith('.luau')]
        subprocess.run([str(formatter),*sources],cwd=root,check=True)
        # A second pass handles nested table wrapping, which caused the prior build failure.
        subprocess.run([str(formatter),*sources],cwd=root,check=True)
        subprocess.run([str(formatter),'--check',*sources],cwd=root,check=True)
        compiler=root/'.tools'/('luau-compile.exe' if sys.platform=='win32' else 'luau-compile')
        if compiler.is_file():
            for x in sources: subprocess.run([str(compiler),'--null',x],cwd=root,check=True)
        written=(root/HOL).read_text(encoding='utf-8')
        assert MARK in written and written.count('Sanctuary.terrace(ruins)')==1
    except BaseException:
        for x in paths: shutil.copy2(backup/x,root/x)
        print('Patch failed; original files restored.',file=sys.stderr)
        raise
    print('SUCCESS: Update 17.3 installed. Backup:',backup)
    print('Run python scripts/check.py before rebuilding. No commit or push performed.')

if __name__=='__main__': main()
