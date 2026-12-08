#!/usr/bin/env python3
"""Update 16.1: Ashen Hollow streets, centered Ancestral plaza, vendor foundations.
Run from C:\\RiftHarvest after Update 16. No changes to player data or trading rules.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true')
args = parser.parse_args()
root = Path.cwd()
world='src/server/World.luau'
scenery='src/server/Scenery.luau'
site='src/server/SiteGround.luau'
chapter='src/server/ChapterEnvironment.luau'
hollow='src/server/AshenHollow.luau'
market='src/server/GrimhornMarket.luau'
doc='docs/WILDLANDS.md'
plan='src/server/HollowPlan.luau'
paths=[world,scenery,site,chapter,hollow,market,doc]
if not (root/'.git').exists() or not all((root/p).is_file() for p in paths):
    sys.exit('Run from the RiftHarvest repository root after Update 16. No files changed.')
if (root/plan).exists():
    sys.exit('HollowPlan already exists. Refusing duplicate install. No files changed.')
old={p:(root/p).read_text(encoding='utf-8') for p in paths}
new=dict(old)

def replace(p,a,b):
    if new[p].count(a)!=1:
        sys.exit(f'{p}: expected one exact anchor {a[:100]!r}; found {new[p].count(a)}. No files changed.')
    new[p]=new[p].replace(a,b,1)

def regex(p,pattern,replacement):
    s,n=re.subn(pattern,lambda m: replacement(m) if callable(replacement) else replacement,new[p],flags=re.M)
    if n!=1:
        sys.exit(f'{p}: expected one matching anchor, got {n}: {pattern[:120]}. No files changed.')
    new[p]=s

# The same plan drives house placement, protected footprints, and scenery exclusion.
new[plan]=r'''-- Ashen Hollow's street plan. X/Z coordinates; +Z leads south toward Grimhorn.
-- Cottages are 30x24 studs before rotation; roofs extend slightly farther.
local Plan = {}
Plan.Houses = {
    { -97, 106, -90 }, { -49, 106, 90 },
    { -97, 151, -90 }, { -49, 151, 90 },
    { -97, 196, -90 }, { -49, 196, 90 },
    { 54, 202, -90 }, { 102, 202, 90 },
}
-- Each street has a purpose: residential, chapel, market, plaza or eastern district.
-- { x1, z1, x2, z2, width }; all segments are axis-aligned.
Plan.Roads = {
    { -73, 15, -73, 218, 10 },
    { -73, 40, -58, 40, 7 },
    { -58, 23, -58, 40, 7 },
    { -73, 82, 0, 82, 8 },
    { -73, 128, 0, 128, 8 },
    { 0, 120, 22, 120, 11 },
    { 0, 82, 48, 82, 8 },
    { 48, -92, 48, 82, 8 },
    { 0, -92, 48, -92, 8 },
    { 44, 82, 44, 98, 8 },
    { 48, 76, 62, 76, 6 },
    { 62, 65, 62, 76, 5 },
    { 44, 142, 44, 174, 8 },
    { 0, 174, 78, 174, 10 },
    { 78, 174, 78, 222, 10 },
    { 104, -35, 112, -35, 6 },
    { 0, 110, -17, 110, 6 },
    -- Short paths align with all eight front doors.
    { -73, 106, -82, 106, 5 }, { -73, 106, -64, 106, 5 },
    { -73, 151, -82, 151, 5 }, { -73, 151, -64, 151, 5 },
    { -73, 196, -82, 196, 5 }, { -73, 196, -64, 196, 5 },
    { 78, 202, 69, 202, 5 }, { 78, 202, 87, 202, 5 },
}
Plan.PlazaX, Plan.PlazaZ = 44, 120
Plan.PlazaRadius = 22
Plan.PlazaHeight = 1.2

local function inRect(x, z, x1, x2, z1, z2, margin)
    return x >= x1 - margin and x <= x2 + margin and z >= z1 - margin and z <= z2 + margin
end

function Plan.reserved(x, z, margin)
    for _, home in Plan.Houses do
        if inRect(x, z, home[1] - 16, home[1] + 16, home[2] - 18, home[2] + 18, margin) then
            return true
        end
    end
    for _, street in Plan.Roads do
        local w = street[5] / 2
        if inRect(x, z, math.min(street[1], street[3]) - w, math.max(street[1], street[3]) + w, math.min(street[2], street[4]) - w, math.max(street[2], street[4]) + w, margin) then
            return true
        end
    end
    return (x - Plan.PlazaX)^2 + (z - Plan.PlazaZ)^2 <= (28 + margin)^2
        or inRect(x, z, -8, 8, 80, 228, margin)
        or inRect(x, z, 28, 72, 36, 68, margin)
end
return Plan
'''
# Consistent facing: the existing cottage doorway points local -Z.
replace(world,'local Scenery = require(script.Parent.Scenery)','local Scenery = require(script.Parent.Scenery)\nlocal HollowPlan = require(script.Parent.HollowPlan)')
regex(world,r'(?m)^\s*for i, site in\s*\{\s*\{\s*-52,\s*-53,\s*15\s*\},[\s\S]*?\bScenery\.house\(root,\s*Vector3\.new\(site\[1\],\s*0,\s*site\[2\]\),\s*site\[3\],\s*i\)\s*\n\s*end',r'''
    -- Streets are built before the cottages; every cottage faces its local street.
    for _, street in HollowPlan.Roads do
        road(root, Vector3.new(street[1], 0.34, street[2]), Vector3.new(street[3], 0.34, street[4]), street[5])
    end
    for i, home in HollowPlan.Houses do
        Scenery.house(root, Vector3.new(home[1], 0, home[2]), home[3], i)
    end''')
replace(world,'road(root, Vector3.new(0, 0.28, 130), Vector3.new(0, 0.28, -190), 14)',r'''road(root, Vector3.new(0, 0.28, 228), Vector3.new(0, 0.28, 82), 14)
    road(root, Vector3.new(0, 0.28, -92), Vector3.new(0, 0.28, -190), 14)''')
replace(world,'road(root, Vector3.new(-290, 0.25, 15), Vector3.new(290, 0.25, 15), 15)',r'''road(root, Vector3.new(-290, 0.25, 15), Vector3.new(-34, 0.25, 15), 15)
    road(root, Vector3.new(34, 0.25, 15), Vector3.new(290, 0.25, 15), 15)''')

# Don't let random forest clutter block the new streets or house interiors.
replace(scenery,'local Scenery = {}','local HollowPlan = require(script.Parent.HollowPlan)\nlocal Scenery = {}')
regex(scenery,r'block\(\s*"Oak floor",\s*Vector3\.new\(27,\s*0\.25,\s*21\),\s*Vector3\.new\(0,\s*0\.7,\s*0\),\s*oak,\s*Enum\.Material\.WoodPlanks,\s*true\s*\)',r'''block("Oak floor", Vector3.new(27, 0.25, 21), Vector3.new(0, 0.7, 0), oak, Enum.Material.WoodPlanks, true)
    block("Outer cottage doorstep", Vector3.new(6.5, 0.32, 1.6), Vector3.new(0, 0.16, -14.35), slate, Enum.Material.Slate, true)
    block("Inner cottage doorstep", Vector3.new(6.5, 0.62, 1.6), Vector3.new(0, 0.31, -12.95), slate, Enum.Material.Slate, true)''')
replace(scenery,'local function reserved(x, z, margin)','local function reserved(x, z, margin)\n\t\tif HollowPlan.reserved(x, z, margin) then\n\t\t\treturn true\n\t\tend')
regex(scenery,r'(?m)^\s*Scenery\.tree\(\s*root,\s*Vector3\.new\(side \* random:NextNumber\(110, 400\), 0, random:NextNumber\(195, 285\)\),\s*random:NextNumber\(0\.9, 1\.6\),\s*i % 2 \+ 1\s*\)',r'''
        local at = Vector3.new(side * random:NextNumber(110, 400), 0, random:NextNumber(195, 285))
        local scale = random:NextNumber(0.9, 1.6)
        if not reserved(at.X, at.Z, 8) then
            Scenery.tree(root, at, scale, i % 2 + 1)
        end''')

# Protect the actual house/road footprints, not the former abandoned locations.
replace(site,'local Scenery = require(script.Parent.Scenery)','local Scenery = require(script.Parent.Scenery)\nlocal HollowPlan = require(script.Parent.HollowPlan)')
regex(site,r'(?m)^\s*-- Footings of the eight pre-existing rotated cottages\.[\s\S]*?(?=^\s*-- Coalesce cells)',r'''
    -- A shared plan keeps the real streets and house footprints clear of voxel grass.
    for _, home in HollowPlan.Houses do
        reserve(home[1] - 16, home[1] + 16, home[2] - 18, home[2] + 18)
    end
    for _, street in HollowPlan.Roads do
        local w = street[5] / 2
        -- The watch path begins east of the ditch; none of these streets spans its opening.
        reserve(math.min(street[1], street[3]) - w, math.max(street[1], street[3]) + w,
            math.min(street[2], street[4]) - w, math.max(street[2], street[4]) + w)
    end
    reserve(-8, 8, 80, 228)
    reserve(-8, 8, -192, -88)
    -- The plaza is circular, but its flush ground support also covers the three stair approaches.
    reserve(12, 72, 88, 152)
''')
regex(site,r'\{\s*"Mara house support"[^}]*\}', '{ "Mara house support", 52, 72, 48, 68 }')
regex(site,r'\{\s*"Market approach"[^}]*\}', '{ "Market approach", 28, 48, 36, 52 }')
regex(site,r'\{\s*"Ancestral waygate and footpath support"[^}]*\}', '{ "Grimhorn vendor row support", 8, 24, 580, 624 }')
# Landing remains outside the arch and at normal character height over the new paving.
regex(site,r'world\.hollowReturn\s*=\s*Vector3\.new\(30,\s*4\.5,\s*120\)', 'world.hollowReturn = Vector3.new(30, 5.2, 120)')

# Build the plaza around the actual arch center, preserving its original prompt Instance.
replace(chapter,'local Scenery = require(script.Parent.Scenery)','local Scenery = require(script.Parent.Scenery)\nlocal HollowPlan = require(script.Parent.HollowPlan)')
regex(chapter,r'local gateCenter = Vector3\.new\(44,\s*0,\s*120\)', 'local gateCenter = Vector3.new(HollowPlan.PlazaX, HollowPlan.PlazaHeight, HollowPlan.PlazaZ)')
regex(chapter,r'(?m)^\s*Scenery\.disk\(\s*gate,\s*"Weathered waygate paving",[\s\S]*?path\.CanCollide,\s*path\.CanQuery\s*=\s*false,\s*false',r'''
    -- The whole arch is centered on a solid 44-stud diameter circular stone plaza.
    local plaza = gatePiece("Ancestral circular plaza", Vector3.new(0, -0.7, 0), Vector3.new(1.4, HollowPlan.PlazaRadius * 2, HollowPlan.PlazaRadius * 2), aged, Enum.Material.Cobblestone, true, CFrame.Angles(0, 0, math.pi / 2))
    plaza.Shape = Enum.PartType.Cylinder
    local paving = gatePiece("Ancestral plaza flagstone surface", Vector3.new(0, 0.035, 0), Vector3.new(0.07, 42.7, 42.7), stone, Enum.Material.Slate, false, CFrame.Angles(0, 0, math.pi / 2))
    paving.Shape = Enum.PartType.Cylinder
    -- Segmented decorative ring leaves the center and all entrances free of obstructions.
    for i = 0, 47 do
        local a = i * math.pi / 24
        gatePiece("Plaza carved perimeter stone", Vector3.new(math.cos(a) * 19.7, 0.10, math.sin(a) * 19.7), Vector3.new(2.48, 0.05, 1.65), if i % 4 == 0 then pale else aged, Enum.Material.Slate, false, CFrame.Angles(0, math.pi / 2 - a, 0))
    end
    -- West entrance joins the imperial road; north and south join the market and east district.
    for _, yaw in { 0, math.pi / 2, -math.pi / 2 } do
        local rotation = CFrame.Angles(0, yaw, 0)
        for i = 1, 6 do
            local rise = (HollowPlan.PlazaHeight - 0.15) * i / 6
            local distance = 21.65 + (6 - i) * 1.03
            local offset = rotation:VectorToWorldSpace(Vector3.new(0, 0.15 + rise / 2 - HollowPlan.PlazaHeight, -distance))
            gatePiece("Plaza entrance stair", offset, Vector3.new(12, rise, 1.12), pale, Enum.Material.Slate, true, rotation)
        end
    end''')
regex(chapter,r'local rise = i \* 0\.18', 'local rise = i * 0.24')
regex(chapter,r'-7\.1\s*\+\s*i\s*\*\s*1\.05', '-7.0 + i * 1.0')
regex(chapter,r'box\(\s*"Ancestral Gate trail sign",\s*10,\s*1\.8,\s*116\.5,', 'box("Ancestral Gate trail sign", 10, 1.8, 111.8,')

# Separate Mara's house from the stall, and give the actual vendor a proper raised floor.
replace(hollow,'townHouse(street, "Mara\'s two-story house", 54, 52, false)','townHouse(street, "Mara\'s two-story house", 62, 57, false)')
replace(hollow,'local name, x, z = "Mara the Wayfarer", 37, 42',r'''local name, x, z = "Mara the Wayfarer", 37, 42
    piece(street, "Market masonry foundation", x, 0.18, z, 10.6, 0.84, 8, slate, Enum.Material.Cobblestone, true)
    piece(street, "Market entry stair", x, 0.18, z + 4.55, 7, 0.36, 1.25, ash, Enum.Material.Slate, true)''')
# Shift individual parts at construction time, not after starting the face/hood tweens.
for name,xexpr,y,new_y in [('Traveler coat','x','2.19','2.79'),('Face','x','3.67','4.27'),('Wayfarer hood','x','4','4.6'),('Boot','x + side * 0.36','0.62','1.22'),('Coat sleeve','x + side * 0.99','2.14','2.74')]:
    xp=r'\s*'.join(re.escape(q) for q in xexpr.split())
    regex(hollow,r'(piece\(\s*merchant,\s*"'+re.escape(name)+r'",\s*'+xp+r',\s*)'+re.escape(y)+r'(\s*,)',lambda m,v=new_y:m.group(1)+v+m.group(2))
regex(hollow,r'(world\.merchant\s*=\s*piece\(\s*root,\s*name,\s*x,\s*)3\.05(\s*,)',lambda m:m.group(1)+'3.65'+m.group(2))
# Remove old cottage-only material patches from the base terrain; new sites are reserved by the plan.
for coords in ['-72, -32, -76, -32','32, 68, -88, -44','-96, -52, 24, 68','36, 80, -4, 40','-76, -32, 56, 96','32, 76, 56, 96','-116, -76, 128, 172','72, 116, 140, 180']:
    pattern=r'(?m)^[ \t]*\{\s*'+r'\s*,\s*'.join(re.escape(v.strip()) for v in coords.split(','))+r'\s*\},[ \t]*\n'
    regex(hollow,pattern,'')

# Grimhorn vendors are also raised as an entire stall, not just a visible head or prompt.
replace(market,'local origin = Vector3.new(15.5, 0, entry.z)','local origin = Vector3.new(15.5, 0.55, entry.z)')
regex(market,r'piece\(\s*"Stone stall foundation",\s*0,\s*0\.18,\s*0,\s*9,\s*0\.36,\s*10,\s*stone,\s*Enum\.Material\.Cobblestone,\s*true\s*\)', 'piece("Stone stall foundation", 0, -0.22, 0, 9, 1.16, 10, stone, Enum.Material.Cobblestone, true)')
regex(market,r'piece\(\s*"Entry step",\s*-5\.05,\s*0\.13,\s*0,\s*1\.1,\s*0\.26,\s*7,\s*stone,\s*Enum\.Material\.Slate,\s*true\s*\)',r'''for i = 1, 3 do
            local rise = 0.32 * i
            piece("Market entry step", -7.8 + i, 0.15 + rise / 2 - origin.Y, 0, 1.1, rise, 7, stone, Enum.Material.Slate, true)
        end''')

new[doc]+='''\n\n### Update 16.1 - Ashen Hollow street plan and grounded vendors\n\nThe starting village now uses one shared plan for eight original cottages, road connections and terrain/scenery exclusions. Six cottages face the western residential lane; two face the eastern lane. The southern imperial road reaches both districts, a new market approach and the Ancestral Gate plaza. The existing raised churches, ditch, bridge, ponds and gameplay targets remain. The Ancestral arch is centered on a 44-stud diameter solid stone plaza, 1.2 studs above the original plane, with a carved ring and three stair entrances. Mara's house is separated from her stall; her entire visible figure stands on a raised masonry floor. Grimhorn's three merchant stalls receive protected terrain support, deeper foundations and three entry steps, with their existing vendors and prompt anchors moving together. No price, inventory, quest, race or save changes. Verify all roads, cottage interiors, awakening/appearance, gate travel and return, Mara and all three clan markets in Studio.\n'''

if args.dry_run:
    for p in new: print(('Would update: ' if p in old else 'Would create: ')+p)
    print('All local anchors matched. No files changed.')
    sys.exit(0)
formatter=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
if not formatter.is_file(): sys.exit('StyLua is missing. No files changed.')
backup=root/'.git'/'riftharvest-patch-backups'/('ashen-hollow-layout-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for p in old:
    (backup/p).parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(root/p,backup/p)
try:
    for p,c in new.items(): (root/p).write_text(c,encoding='utf-8',newline='\n')
    subprocess.run([str(formatter),*[p for p in new if p.endswith('.luau')]],cwd=root,check=True)
except BaseException:
    for p in old: shutil.copy2(backup/p,root/p)
    (root/plan).unlink(missing_ok=True)
    print('Patch failed: originals restored.',file=sys.stderr)
    raise
for p in new: print(('Updated: ' if p in old else 'Created: ')+p)
print('Backup:',backup)
print('Run python scripts/check.py. No commit or push performed.')
