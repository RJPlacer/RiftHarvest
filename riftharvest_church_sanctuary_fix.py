#!/usr/bin/env python3
"""Update 17.2.1: repair missing Church of Origins exterior/sanctuary.
Works with the expanded 17.1 church, whether or not 17.2 was applied.
Run in C:\\RiftHarvest. --dry-run checks source without modifying it.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys

MODULE = '-- Update 17.2: original procedural architectural details; no external assets.\nlocal Scenery = require(script.Parent.Scenery)\nlocal Sanctuary = {}\nlocal stone = Color3.fromRGB(112, 114, 108)\nlocal pale = Color3.fromRGB(169, 162, 144)\nlocal slate = Color3.fromRGB(62, 72, 80)\nlocal wood = Color3.fromRGB(76, 53, 37)\nlocal iron = Color3.fromRGB(54, 49, 44)\nlocal bronze = Color3.fromRGB(142, 104, 58)\nlocal gold = Color3.fromRGB(200, 156, 86)\nlocal flame = Color3.fromRGB(255, 194, 117)\nlocal green = Color3.fromRGB(66, 99, 52)\nlocal function part(parent, name, at, size, color, material, solid, rotation, shape)\n    return Scenery.part(parent, name, size, CFrame.new(at) * (rotation or CFrame.identity), color, material, solid, shape)\nend\nlocal function folder(parent, name)\n    local f = Instance.new("Folder")\n    f.Name, f.Parent = name, parent\n    return f\nend\nlocal function beam(parent, name, a, b, w, d, tint, material)\n    return Scenery.part(parent, name, Vector3.new(w, d, (b-a).Magnitude + 0.03), CFrame.lookAt((a+b)/2, b, if math.abs((b-a).Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis), tint, material, false)\nend\nlocal function drum(parent, name, at, h, diameter, color, material, solid)\n    return part(parent, name, at, Vector3.new(h, diameter, diameter), color, material, solid, CFrame.Angles(0,0,math.pi/2), Enum.PartType.Cylinder)\nend\nlocal function light(parent, name, at, range, brightness)\n    local glass = part(parent, name, at, Vector3.new(0.52,0.75,0.52), flame, Enum.Material.Neon, false)\n    local l = Instance.new("PointLight")\n    l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = flame, range, brightness, false, glass\n    for _, y in {-0.45,0.45} do\n        part(parent,"Lantern cap",at+Vector3.new(0,y,0),Vector3.new(0.78,0.15,0.78),iron,Enum.Material.Metal,false)\n    end\n    for _, x in {-0.32,0.32} do\n        for _, z in {-0.32,0.32} do\n            part(parent,"Lantern cage",at+Vector3.new(x,0,z),Vector3.new(0.08,0.85,0.08),iron,Enum.Material.Metal,false)\n        end\n    end\nend\nlocal function arch(parent, name, center, radius, rise, thickness, tint, sideWall)\n    local function point(a)\n        local u = radius*math.cos(a)\n        local y = rise*math.sin(a)\n        return center + (if sideWall then Vector3.new(0,y,u) else Vector3.new(u,y,0))\n    end\n    for i=0,11 do\n        beam(parent,name,point(i*math.pi/12),point((i+1)*math.pi/12),thickness,thickness,tint,Enum.Material.Limestone)\n    end\nend\nlocal function ring(parent, name, center, radius, thickness, height, tint)\n    for i=0,19 do\n        local a,b = i*math.pi/10,(i+1)*math.pi/10\n        local p = center+Vector3.new(radius*math.cos(a),0,radius*math.sin(a))\n        local q = center+Vector3.new(radius*math.cos(b),0,radius*math.sin(b))\n        beam(parent,name,p,q,thickness,height,tint,Enum.Material.Metal)\n    end\nend\nlocal function chandelier(parent,z)\n    local center=Vector3.new(0,20.8,z)\n    beam(parent,"Chandelier suspension",center+Vector3.new(0,0.7,0),Vector3.new(0,39.0,z),0.16,0.16,iron,Enum.Material.Metal)\n    ring(parent,"Forged chandelier ring",center,3.2,0.23,0.35,bronze)\n    ring(parent,"Inner chandelier ring",center,1.15,0.18,0.25,bronze)\n    for i=0,7 do\n        local a=i*math.pi/4\n        local v=Vector3.new(math.cos(a),0,math.sin(a))\n        local outer=center+v*3.2\n        beam(parent,"Chandelier spoke",center+v*1.05,outer,0.16,0.19,bronze,Enum.Material.Metal)\n        drum(parent,"Candle cup",outer+Vector3.new(0,0.26,0),0.16,0.72,gold,Enum.Material.Metal,false)\n        part(parent,"Wax candle",outer+Vector3.new(0,0.66,0),Vector3.new(0.25,0.65,0.25),pale,Enum.Material.SmoothPlastic,false)\n        local wick=part(parent,"Candle flame",outer+Vector3.new(0,1.1,0),Vector3.new(0.16,0.35,0.16),flame,Enum.Material.Neon,false, nil, Enum.PartType.Ball)\n        if i%2==0 then\n            local l=Instance.new("PointLight")\n            l.Color,l.Range,l.Brightness,l.Parent=flame,24,0.75,wick\n        end\n        if i%2==0 then\n            beam(parent,"Chandelier brace",outer,center+Vector3.new(0,3.4,0),0.1,0.1,iron,Enum.Material.Metal)\n        end\n    end\nend\nlocal function bellTower(parent)\n    local tower=folder(parent,"Bourdon bell tower")\n    local z=-66\n    -- Shaft starts below the raised nave and stands on an independent masonry footing.\n    part(tower,"Bell tower footing",Vector3.new(0,-1.5,z),Vector3.new(15,4.4,15),stone,Enum.Material.Cobblestone,true)\n    part(tower,"Bell tower masonry shaft",Vector3.new(0,21,z),Vector3.new(13,42,13),stone,Enum.Material.Cobblestone,true)\n    for _, y in {12,26,41.8} do\n        part(tower,"Bell tower cornice",Vector3.new(0,y,z),Vector3.new(14,0.6,14),pale,Enum.Material.Limestone,true)\n    end\n    for _, x in {-5.75,5.75} do\n        for _, dz in {-5.75,5.75} do\n            part(tower,"Belfry pier",Vector3.new(x,49.5,z+dz),Vector3.new(2.2,15,2.2),stone,Enum.Material.Cobblestone,true)\n        end\n        arch(tower,"Belfry stone arch",Vector3.new(x,50,z),4.65,6.1,0.8,pale,true)\n    end\n    for _, dz in {-5.75,5.75} do\n        arch(tower,"Belfry stone arch",Vector3.new(0,50,z+dz),4.65,6.1,0.8,pale,false)\n    end\n    part(tower,"Bell tower eaves",Vector3.new(0,57.2,z),Vector3.new(15,1,15),slate,Enum.Material.Slate,true)\n    for _, side in {-1,1} do\n        part(tower,"Belfry pitched roof",Vector3.new(side*3.9,60.7,z),Vector3.new(10.9,0.75,15.6),slate,Enum.Material.Slate,true,CFrame.Angles(0,0,-side*0.73))\n    end\n    part(tower,"Belfry ridge",Vector3.new(0,64.4,z),Vector3.new(0.8,0.85,15.7),slate,Enum.Material.Slate,true)\n    part(tower,"Bourdon oak headstock",Vector3.new(0,54.9,z),Vector3.new(11.4,0.95,1.15),wood,Enum.Material.Wood,true)\n    -- Hollow bell skin: overlapping tapered bronze bands, open mouth and hanging clapper.\n    local profile={{0,4.25},{0.48,4.03},{1.25,3.38},{2.4,2.65},{4.3,2.38},{5.65,2.02},{6.15,1.13},{6.55,0.65}}\n    local base=45.6\n    for j=1,#profile-1 do\n        local a,b=profile[j],profile[j+1]\n        for i=0,23 do\n            local t=(i+0.5)*2*math.pi/24\n            local direction=Vector3.new(math.cos(t),0,math.sin(t))\n            local low=Vector3.new(0,base+a[1],z)+direction*a[2]\n            local high=Vector3.new(0,base+b[1],z)+direction*b[2]\n            local tangent=Vector3.new(-math.sin(t),0,math.cos(t))\n            local up=(high-low).Unit\n            local cf=CFrame.fromMatrix((low+high)/2,tangent,up)\n            local width=2*math.max(a[2],b[2])*math.tan(math.pi/24)+0.035\n            Scenery.part(tower,"Cast bronze bourdon shell",Vector3.new(width,(high-low).Magnitude+0.055,0.18),cf,bronze:Lerp(gold,0.06*(j%3)),Enum.Material.Metal,false)\n        end\n    end\n    ring(tower,"Bourdon mouth lip",Vector3.new(0,base+0.08,z),4.25,0.38,0.32,gold)\n    ring(tower,"Bourdon inscription band",Vector3.new(0,base+1.16,z),3.48,0.22,0.24,gold)\n    drum(tower,"Bell crown",Vector3.new(0,52.25,z),0.65,1.8,bronze,Enum.Material.Metal,false)\n    part(tower,"Bell suspension pin",Vector3.new(0,53.55,z),Vector3.new(0.55,2.4,0.55),iron,Enum.Material.Metal,false)\n    part(tower,"Bourdon clapper rod",Vector3.new(0,48.4,z),Vector3.new(0.28,6.8,0.28),iron,Enum.Material.Metal,false)\n    part(tower,"Bourdon clapper",Vector3.new(0,45.15,z),Vector3.new(1.1,1.35,1.1),iron,Enum.Material.Metal,false,nil,Enum.PartType.Ball)\nend\nfunction Sanctuary.interior(nave)\n    local decor=folder(nave,"Finished nave and lighting")\n    -- Fill the two rectangular holes above the facade side masonry.\n    for _, side in {-1,1} do\n        part(decor,"Upper facade masonry",Vector3.new(side*13.75,20.96,15),Vector3.new(16.5,10.03,2.4),stone,Enum.Material.Cobblestone,true)\n        -- Stepped masonry spandrels close the rectangular doorway corners without blocking its arch.\n        for row=0,15 do\n            local y=7.2+(row+0.5)*0.55\n            local t=1-math.max(0,1-(y-7.2)/8.6)^(1/1.4)\n            local opening=5.5*(1-t^1.58)+0.20\n            local width=math.max(0.05,5.5-opening)\n            if width>0.08 then\n                part(decor,"Portal masonry spandrel",Vector3.new(side*(opening+width/2),y,15),Vector3.new(width,0.56,2.35),stone,Enum.Material.Cobblestone,true)\n            end\n        end\n        -- Wall-mounted entry lanterns, brackets join the facade instead of floating in air.\n        local at=Vector3.new(side*10.2,7.0,17.0)\n        beam(decor,"Entry lantern wall bracket",Vector3.new(at.X,7.65,16.1),Vector3.new(at.X,7.65,17),0.18,0.18,iron,Enum.Material.Metal)\n        beam(decor,"Lantern hanger",at+Vector3.new(0,0.4,0),at+Vector3.new(0,0.65,0),0.12,0.12,iron,Enum.Material.Metal)\n        light(decor,"Church entry lantern",at,22,1.8)\n        for _, z in {8,-4,-16,-28,-40,-52} do\n            -- Solid backing and blue glass fill the residual clerestory gaps; original pane mosaics remain visible from inside.\n            local x=side*21.2\n            part(decor,"Lancet upper infill",Vector3.new(x,18.4,z),Vector3.new(1.9,0.62,6.75),stone,Enum.Material.Cobblestone,true)\n            part(decor,"Lancet sill infill",Vector3.new(x,8.14,z),Vector3.new(1.9,0.28,6.75),stone,Enum.Material.Cobblestone,true)\n            local panel=part(decor,"Blue lancet glazing",Vector3.new(x,13.35,z),Vector3.new(0.22,10.2,6.68),Color3.fromRGB(52,90,139),Enum.Material.Glass,true)\n            panel.Transparency=0.18\n            part(decor,"Lancet inner molding",Vector3.new(x-side*1.08,8.05,z),Vector3.new(0.34,0.48,7.3),pale,Enum.Material.Limestone,false)\n            -- Longitudinal arcade springing between existing columns; open below.\n            if z>-52 then\n                arch(decor,"Longitudinal arcade",Vector3.new(side*17.7,19.8,z-6),6,6.0,0.7,pale,true)\n            end\n            local sconce=Vector3.new(side*16.35,8.1,z)\n            beam(decor,"Column sconce bracket",Vector3.new(side*17.7,8.65,z),Vector3.new(side*16.35,8.55,z),0.18,0.18,bronze,Enum.Material.Metal)\n            light(decor,"Column lantern",sconce,17,1.15)\n        end\n        part(decor,"Interior upper stone band",Vector3.new(side*20.05,25.7,-20.5),Vector3.new(0.45,0.8,73),pale,Enum.Material.Limestone,false)\n    end\n    for _, z in {2,-22,-45} do chandelier(decor,z) end\n    bellTower(decor)\nend\nlocal function shrub(parent,at,scale,index)\n    for j=0,4 do\n        local a=j*math.pi*0.4\n        local size=Vector3.new(2.1,1.8,2.1)*scale\n        local p=part(parent,"Garden shrub",at+Vector3.new(math.cos(a)*0.75*scale,0.8*scale,math.sin(a)*0.75*scale),size,green:Lerp(Color3.fromRGB(101,125,64),((index+j)%4)*0.13),Enum.Material.Grass,false,nil,Enum.PartType.Ball)\n        p.CastShadow=true\n    end\n    for j=0,3 do\n        local a=j*math.pi/2+index\n        part(parent,"Pale garden blossom",at+Vector3.new(math.cos(a)*scale,1.45*scale,math.sin(a)*scale),Vector3.new(0.36,0.32,0.36),Color3.fromRGB(232,224,192),Enum.Material.SmoothPlastic,false,nil,Enum.PartType.Ball)\n    end\nend\nfunction Sanctuary.garden(parent)\n    local garden=folder(parent,"Church forecourt garden")\n    -- The final protected ground pass levels the forecourt under these surfaces.\n    for _, side in {-1,1} do\n        part(garden,"Garden lawn",Vector3.new(side*20.1,0.23,37),Vector3.new(23.5,0.18,21.2),green,Enum.Material.Grass,true)\n    end\n    part(garden,"Processional path foundation",Vector3.new(0,0.13,55.15),Vector3.new(15,0.4,57.7),stone,Enum.Material.Cobblestone,true)\n    -- Low front fence at Z=47; fourteen-stud open central gateway; no side walls across market or chapel paths.\n    for _, side in {-1,1} do\n        local x=side*8.0\n        part(garden,"Gate masonry post",Vector3.new(x,2.55,47),Vector3.new(1.8,5.1,1.8),stone,Enum.Material.Cobblestone,true)\n        part(garden,"Gate pier cap",Vector3.new(x,5.18,47),Vector3.new(2.3,0.45,2.3),pale,Enum.Material.Limestone,true)\n        beam(garden,"Gate lantern bracket",Vector3.new(x,4.2,47.8),Vector3.new(x,4.2,48.8),0.18,0.18,iron,Enum.Material.Metal)\n        light(garden,"Gate lantern",Vector3.new(x,3.73,48.8),20,1.6)\n        -- Open gate leaves run along the approach, not across its walking clearance.\n        for j=0,6 do\n            part(garden,"Open oak gate slat",Vector3.new(side*7.1,1.85,46-j*0.75),Vector3.new(0.2,3.5,0.25),wood,Enum.Material.Wood,true)\n        end\n        for _, y in {0.7,2.6} do\n            part(garden,"Gate cross rail",Vector3.new(side*7.1,y,43.75),Vector3.new(0.32,0.23,4.9),wood,Enum.Material.Wood,true)\n        end\n        part(garden,"Low garden wall",Vector3.new(side*19.8,0.85,47),Vector3.new(21.5,1.7,1.1),stone,Enum.Material.Cobblestone,true)\n        part(garden,"Garden wall coping",Vector3.new(side*19.8,1.8,47),Vector3.new(21.6,0.24,1.4),pale,Enum.Material.Limestone,true)\n        for i=0,17 do\n            part(garden,"Oak garden picket",Vector3.new(side*(9.5+i*1.2),2.65,47),Vector3.new(0.17,1.6,0.24),wood,Enum.Material.Wood,true)\n        end\n        for _, y in {2.24,3.12} do\n            part(garden,"Garden fence rail",Vector3.new(side*19.8,y,47),Vector3.new(21.1,0.18,0.25),wood,Enum.Material.Wood,true)\n        end\n        part(garden,"End garden pier",Vector3.new(side*31,1.9,47),Vector3.new(1.7,3.8,1.7),stone,Enum.Material.Cobblestone,true)\n        for _, z in {31,40} do\n            local at=Vector3.new(side*8.5,0.15,z)\n            part(garden,"Path lamp stone plinth",at+Vector3.new(0,0.9,0),Vector3.new(0.95,1.8,0.95),stone,Enum.Material.Cobblestone,true)\n            part(garden,"Path lamp cap",at+Vector3.new(0,1.88,0),Vector3.new(1.24,0.22,1.24),pale,Enum.Material.Limestone,true)\n            light(garden,"Grounded path lantern",at+Vector3.new(0,2.48,0),15,1.25)\n        end\n        -- Raised soil beds, distinct from the main stone processional path.\n        part(garden,"Garden soil bed",Vector3.new(side*18.6,0.23,34.8),Vector3.new(13,0.46,6.2),Color3.fromRGB(82,75,50),Enum.Material.Ground,true)\n        for i=0,3 do shrub(garden,Vector3.new(side*(13.6+i*3.2),0.48,34.8),0.88,i) end\n        shrub(garden,Vector3.new(side*11.8,0.15,49.8),0.9,3)\n        Scenery.tree(garden,Vector3.new(side*27,0.32,30.5),0.85,1)\n        local bx=side*21\n        part(garden,"Garden bench seat",Vector3.new(bx,1.48,41),Vector3.new(6.2,0.26,1.5),wood,Enum.Material.WoodPlanks,true)\n        part(garden,"Garden bench back",Vector3.new(bx,2.25,41.65),Vector3.new(6.2,0.9,0.23),wood,Enum.Material.WoodPlanks,true)\n        for _, dx in {-2.4,2.4} do\n            part(garden,"Garden bench leg",Vector3.new(bx+dx,0.8,41),Vector3.new(0.5,1.4,1.12),wood,Enum.Material.Wood,true)\n        end\n    end\nend\nreturn Sanctuary\n'

CHURCH = 'src/server/OriginsChurch.luau'
HOLLOW = 'src/server/AshenHollow.luau'
MODULE_PATH = 'src/server/OriginsSanctuary.luau'
SITE = 'src/server/SiteGround.luau'
DOC = 'docs/WILDLANDS.md'

def once(s, pattern, replacement):
    s, n = re.subn(pattern, lambda m: replacement(m) if callable(replacement) else replacement, s, flags=re.M)
    if n != 1:
        raise ValueError(f'Expected one match, found {n}: {pattern[:100]}')
    return s

def require_module(s, anchor):
    if re.search(r'^local Sanctuary\s*=\s*require\(script\.Parent\.OriginsSanctuary\)', s, re.M):
        return s
    return once(s, anchor, lambda m: m.group(0)+'\nlocal Sanctuary = require(script.Parent.OriginsSanctuary)')

def transform(old):
    new = dict(old)
    c, h, site = old[CHURCH], old[HOLLOW], old[SITE]
    if 'Expanded Origins nave v17.1' not in c or 'raiseParts(church, 3.2)' not in h:
        raise ValueError('Expanded raised church (17.1) not found. Do not apply to an older church.')
    c = require_module(c, r'^local Church = \{\}')
    if not re.search(r'Sanctuary\.interior\(nave\)', c):
        # Remove the older candle pedestal loop only if it exists. Side shrines stay.
        if '"Stone candle pedestal"' in c:
            c = once(c, r'\n[ \t]*for _, z in \{ 12, -8, -22, -36, -49 \} do[\s\S]*?\n[ \t]*end(?=\s*\n[ \t]*end\s*\n[ \t]*p\(\s*"Church entrance entablature")', '')
        c = once(c, r'^[ \t]*return nave[ \t]*$', '\tSanctuary.interior(nave)\n\treturn nave')
    h = require_module(h, r'^local OriginsChurch = require\(script\.Parent\.OriginsChurch\)')
    start = h.index('local function court(root, world)')
    end = h.index('local function bridge(root)', start)
    court = h[start:end]
    # Preserve the actual altar and foundation section verbatim, discard ALL old
    # forecourt constructors before Church.build, even if StyLua wrapped them.
    m = re.search(r'^[ \t]*local church\s*=\s*OriginsChurch\.build\(ruins\)', court, re.M)
    if not m:
        raise ValueError('Cannot locate church construction inside court')
    rest = court[m.start():]
    if 'world.altar' not in rest or 'raiseParts(church, 3.2)' not in rest or 'foundationAndStairs' not in rest:
        raise ValueError('Cannot verify existing awakening altar / stairs; nothing changed')
    rest = re.sub(r'^[ \t]*Sanctuary\.garden\(ruins\)[ \t]*\n', '', rest, flags=re.M)
    rest = re.sub(r'^[ \t]*print\("\[Origins17.2.1\].*?"\)[ \t]*\n', '', rest, flags=re.M)
    # The local function has one final end, after the existing church elevation and stairs.
    rest = once(rest, r'^end[ \t]*\n*\Z', '\tSanctuary.garden(ruins)\n\tprint("[Origins17.2.1] Church garden, sanctuary and bourdon generated")\nend\n\n')
    court = 'local function court(root, world)\n\tlocal ruins = group(root, "Castle of Origins")\n\tpaving(ruins, Vector3.new(0, 0.40, 84), Vector3.new(0, 0.40, 26.3), 15, 72)\n'+rest
    h = h[:start]+court+h[end:]
    # Protect the courtyard and approach from the later site-ground pass.
    site = once(site, r'\{\s*"Castle courtyard support"\s*,[^}]+\}', '{ "Castle courtyard support", -32, 32, -60, 24 }')
    if '"Church forecourt ground"' not in site:
        site = once(site, r'(\{\s*"Castle courtyard support"[^}]+\},)', lambda m: m.group(1)+'\n\t\t{ "Church forecourt ground", -32, 32, 24, 52 },\n\t\t{ "Church approach ground", -8, 8, 52, 84 },\n\t\t{ "Bourdon tower ground", -8, 8, -76, -60 },')
    # Fail closed if any old fortress constructor survived in this function.
    for name in ('Fallen great gate','Gatehouse tower','Round curtain-wall tower','Ruined nave wall','Broken battlement'):
        if name in court:
            raise ValueError(f'Old fortress constructor survived: {name}')
    assert court.count('Sanctuary.garden(ruins)') == 1
    assert c.count('Sanctuary.interior(nave)') == 1
    new[CHURCH], new[HOLLOW], new[SITE] = c, h, site
    new[MODULE_PATH] = MODULE+'\n' if not MODULE.endswith('\n') else MODULE
    if '### Update 17.2.1' not in old[DOC]:
        new[DOC] += '\n\n### Update 17.2.1 - verified church constructor repair\n\nReplaces the old fortress construction block with the garden approach, retains the awakening altar and stairs, and loads the sanctuary details and bourdon. Protects the new forecourt and tower footprints. Studio Output must show [Origins17.2.1] after server startup.\n'
    return new

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run',action='store_true')
    args=parser.parse_args()
    root=Path.cwd()
    required=[CHURCH,HOLLOW,SITE,DOC]
    if not (root/'.git').exists() or not all((root/p).is_file() for p in required):
        sys.exit('Run from C:\\RiftHarvest with Update 17.1. No files changed.')
    paths=required+([MODULE_PATH] if (root/MODULE_PATH).is_file() else [])
    old={p:(root/p).read_text(encoding='utf-8') for p in paths}
    try:
        new=transform(old)
    except (ValueError, AssertionError) as exc:
        sys.exit(f'Cannot apply safely: {exc}. No files changed.')
    print('PASS: old fortress constructors removed from court; altar/stairs preserved.')
    print('PASS: exactly one garden call and one sanctuary call; ground support present.')
    for p in new:
        print(('Would update: ' if args.dry_run else 'Prepared: ')+p)
    if args.dry_run: return
    formatter=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
    if not formatter.is_file(): sys.exit('StyLua missing. No files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('church-1721-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in old:
        (backup/p).parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(root/p,backup/p)
    try:
        for p,s in new.items(): (root/p).write_text(s,encoding='utf-8',newline='\n')
        subprocess.run([str(formatter),CHURCH,HOLLOW,SITE,MODULE_PATH],cwd=root,check=True)
        # Re-read actual on-disk source after formatting to confirm the fix.
        written=(root/HOLLOW).read_text(encoding='utf-8')
        court=written[written.index('local function court(root, world)'):written.index('local function bridge(root)')]
        assert 'Gatehouse tower' not in court and 'Fallen great gate' not in court
        assert 'Sanctuary.garden(ruins)' in court and '[Origins17.2.1]' in court
        assert 'Sanctuary.interior(nave)' in (root/CHURCH).read_text(encoding='utf-8')
    except BaseException:
        for p in old: shutil.copy2(backup/p,root/p)
        for p in new.keys()-old.keys(): (root/p).unlink(missing_ok=True)
        print('Patch failed; original files restored.',file=sys.stderr)
        raise
    print('SUCCESS: Update 17.2.1 installed. Backup:',backup)
    print('Run python scripts/check.py, then reopen the newly rebuilt place. No commit or push performed.')

if __name__=='__main__': main()
