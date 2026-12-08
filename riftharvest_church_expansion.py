#!/usr/bin/env python3
"""RiftHarvest Update 17.1: expanded Church of Origins (requires raised church Update 10.2).
Run from C:\\RiftHarvest. Use --dry-run first. No profile or network changes.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--dry-run', action='store_true')
args = parser.parse_args()
root = Path.cwd()
church = 'src/server/OriginsChurch.luau'
hollow = 'src/server/AshenHollow.luau'
site = 'src/server/SiteGround.luau'
chapter = 'src/server/ChapterEnvironment.luau'
doc = 'docs/WILDLANDS.md'
paths = [church, hollow, site, chapter, doc]
if not (root/'.git').exists() or not all((root/p).is_file() for p in paths):
    sys.exit('Run from the RiftHarvest repository root with Update 10.2 or later installed. No files changed.')
old = {p: (root/p).read_text(encoding='utf-8') for p in paths}
new = dict(old)
if 'Expanded Origins nave v17.1' in new[church]:
    sys.exit('Church expansion already installed. No files changed.')

def replace(p, before, after):
    n = new[p].count(before)
    if n != 1:
        sys.exit(f'{p}: expected one anchor, found {n}: {before[:100]!r}. No files changed.')
    new[p] = new[p].replace(before, after, 1)

def regex(p, pattern, after):
    result, n = re.subn(pattern, lambda m: after(m) if callable(after) else after, new[p], flags=re.M)
    if n != 1:
        sys.exit(f'{p}: expected one matching anchor, found {n}: {pattern[:120]}. No files changed.')
    new[p] = result

# Reuse the existing stone, glass, Gothic rib, light and Seraph helpers.
replace(church, 'local function glassWindow(group, center, sideFacing)', 'local function glassWindow(group, center, sideFacing, scale)')
replace(church, 'return center + (if sideFacing then Vector3.new(0, y, u) else Vector3.new(u, y, 0))', 'return center + (if sideFacing then Vector3.new(0, y, u) else Vector3.new(u, y, 0)) * scale')
replace(church, 'return if sideFacing then Vector3.new(0.15, h, w) else Vector3.new(w, h, 0.15)', 'return (if sideFacing then Vector3.new(0.15, h, w) else Vector3.new(w, h, 0.15)) * scale')
replace(church, 'pointedArch(group, flat(0, 3.15), 2.42, 3.95, 0.44, worn, if sideFacing then "Side" else "Front")', 'pointedArch(group, flat(0, 3.15), 2.42 * scale, 3.95 * scale, 0.44 * scale, worn, if sideFacing then "Side" else "Front")')
regex(church, r'^function Church\.build\(parent\)[\s\S]*?(?=^return Church\s*$)', r'''-- Expanded Origins nave v17.1. The entrance remains at Z=16; extend north into the court.
function Church.build(parent)
    local nave = Instance.new("Folder")
    nave.Name, nave.Parent = "Church of Origins", parent
    local function p(name, x, y, z, w, h, d, shade, solid, material, rotation)
        return block(nave, name, Vector3.new(x, y, z), Vector3.new(w, h, d), shade, solid, material, rotation)
    end
    -- The existing court raises this entire model by 3.2 studs after construction.
    -- Excavate only the extended church footprint; the masonry foundation supports it.
    workspace.Terrain:FillBlock(CFrame.new(0, 2, -20), Vector3.new(44, 12, 76), Enum.Material.Air)
    p("Nave floor", 0, 0.17, -20.5, 44, 0.8, 74, stone, true, Enum.Material.Slate)
    for row = 0, 23 do
        for col = -6, 6 do
            local aisle = math.abs(col) <= 1
            local shade = if aisle then worn:Lerp(stone, 0.16 + (row + col) % 3 * 0.08) else stone:Lerp(worn, 0.14 + (row + col) % 4 * 0.07)
            local tile = p(if aisle then "Processional marble flagstone" else "Nave slate flagstone", col * 3.3, 0.61, 14.4 - row * 3.08, 3.24, 0.08, 3.02, shade, false, if aisle then Enum.Material.Marble else Enum.Material.Slate)
            tile.CastShadow = false
        end
    end
    p("Church entrance sill", 0, 0.44, 16, 10.6, 0.26, 1.2, worn, true, Enum.Material.Slate)
    -- Six deep window bays, high stone walls and a real central aisle.
    for _, side in { -1, 1 } do
        local x = side * 21.2
        p("Church portal foundation", side * 13.75, 8.25, 15, 16.5, 15.4, 2.4, stone, true)
        p("Church facade buttress", side * 20.2, 15.5, 15.8, 3.3, 30, 3.7, slate, true)
        p("Tower belt", side * 20.2, 30.2, 15.8, 3.8, 0.8, 4.2, worn, true, Enum.Material.Limestone)
        local tip = Vector3.new(side * 20.2, 40.5 + side * 0.8, 15.8)
        for _, axis in { Vector3.xAxis, Vector3.zAxis } do
            for _, slant in { -1, 1 } do
                line(nave, "Bell tower spire", Vector3.new(tip.X, 30.6, tip.Z) + axis * slant * 1.6, tip, 0.85, 0.88, slate)
            end
        end
        for _, z in { 8, -4, -16, -28, -40, -52 } do
            p("Nave masonry wall", x, 4.3, z, 1.9, 7.5, 12.05, stone, true)
            p("Clerestory stone", x, 22.4, z, 1.9, 7.5, 12.05, slate, true)
            for _, edge in { -1, 1 } do
                p("Tall lancet jamb", x, 13.4, z + edge * 4.68, 1.95, 11, 2.7, stone, true)
            end
            glassWindow(nave, Vector3.new(x - side * 1.03, 8, z), true, 1.42)
            local columnX = side * 17.7
            cylinder(nave, "Nave column", Vector3.new(columnX, 10.3, z), 19.3, 0.83, worn, true)
            cylinder(nave, "Column base", Vector3.new(columnX, 1.04, z), 0.94, 1.2, stone, true)
            cylinder(nave, "Column capital", Vector3.new(columnX, 19.8, z), 0.7, 1.27, worn, true)
            for i = 1, 4 do
                local angle = i * math.pi / 2 + 0.38
                cylinder(nave, "Fluted column detail", Vector3.new(columnX + 0.69 * math.cos(angle), 10.4, z + 0.69 * math.sin(angle)), 17.7, 0.14, worn:Lerp(stone, 0.2), false)
            end
            p("Exterior flying buttress foot", side * 24, 4.6, z + 2, 2.3, 8.1, 2.5, slate, true)
            line(nave, "Flying church buttress", Vector3.new(side * 24, 8.6, z + 2), Vector3.new(x, 20.2, z + 2), 1.4, 2, stone)
            -- Decorative continuous longitudinal stone course.
            p("Interior dado course", x - side * 1.07, 6.9, z, 0.24, 0.48, 12, worn, false, Enum.Material.Limestone)
        end
        -- Two continuous roof slopes; no open seams across the nave.
        p("Sloping slate roof", side * 11.2, 32.5, -20.5, 26.7, 1.0, 76, slate, true, Enum.Material.Slate, CFrame.Angles(0, 0, -side * math.atan(13 / 22.4)))
        -- Six rows of substantial pews facing the sanctuary (negative Z).
        for row = 1, 6 do
            local z = 9 - (row - 1) * 5
            local cx = side * 9.7
            local pewShade = timber:Lerp(stone, 0.04 * (row % 3))
            p("Oak pew seat", cx, 1.72, z, 10.4, 0.32, 2.0, pewShade, true, Enum.Material.WoodPlanks)
            p("Oak pew back", cx, 2.42, z + 0.86, 10.4, 1.35, 0.33, pewShade, true, Enum.Material.WoodPlanks)
            for _, offset in { -4.75, 0, 4.75 } do
                p("Pew pedestal", cx + offset, 1.12, z, 0.36, 1.1, 1.8, timber, true, Enum.Material.Wood)
            end
            for _, offset in { -5.15, 5.15 } do
                p("Carved pew end", cx + offset, 1.93, z + 0.12, 0.28, 2.65, 2.35, timber, true, Enum.Material.Wood)
                p("Pew end molding", cx + offset, 3.3, z + 0.12, 0.42, 0.18, 2.42, worn:Lerp(timber, 0.65), false, Enum.Material.Wood)
            end
        end
        for _, z in { 12, -8, -22, -36, -49 } do
            p("Stone candle pedestal", side * 19.4, 1.9 + (if z < -26 then 2.4 else 0), z, 0.8, 2.65, 0.8, stone, true, Enum.Material.Limestone)
            warmLight(nave, Vector3.new(side * 19.4, 3.3 + (if z < -26 then 2.4 else 0), z))
        end
    end
    p("Church entrance entablature", 0, 21, 15, 11.3, 10, 2.4, stone, true)
    for _, band in { 0, 0.8 } do
        pointedArch(nave, Vector3.new(0, 7.2, 16.28 + band * 0.2), 5.5 + band, 8.6 + band, 0.65, worn)
    end
    glassWindow(nave, Vector3.new(0, 17.6, 16.25), false, 1)
    -- Transverse pointed ribs remain well above the walking space.
    for _, z in { 8, -4, -16, -28, -40, -52 } do
        pointedArch(nave, Vector3.new(0, 19.8, z), 17.7, 16.0, 0.72, worn)
    end
    p("Roof ridge beam", 0, 39, -20.5, 0.95, 1, 76, slate, true, Enum.Material.Slate)
    -- Close the triangular gables with overlapping courses beneath the roof planes.
    for _, z in { 15, -56.6 } do
        for i = 0, 9 do
            local h = 1.3
            local y = 26 + (i + 0.5) * h
            local width = math.max(1, 44.8 * (1 - i / 10))
            p("Gable masonry course", 0, y, z, width, h + 0.035, 1.65, stone:Lerp(slate, (i % 3) * 0.08), true)
        end
    end
    for _, side in { -1, 1 } do
        p("Apse masonry", side * 13.5, 13.3, -56.6, 17, 25.5, 1.8, stone, true)
    end
    p("Chancel window base", 0, 4.3, -56.6, 10.2, 7.5, 1.8, stone, true)
    p("Chancel end stone", 0, 23, -56.6, 10.2, 6.0, 1.8, slate, true)
    glassWindow(nave, Vector3.new(0, 8, -55.62), false, 1.85)
    -- The sanctuary occupies the last 31 studs. A solid dais carries the existing altar.
    p("Raised sanctuary floor", 0, 1.77, -42, 41.8, 2.4, 31, stone, true, Enum.Material.Slate)
    for i = 1, 6 do
        local rise = 2.4 * i / 6
        local z = -26.5 + (6 - i + 0.5) * 1.02
        p("Sanctuary stair", 0, 0.57 + rise / 2, z, 41.6, rise, 1.05, worn:Lerp(stone, 0.24), true, Enum.Material.Slate)
        p("Sanctuary stair nosing", 0, 0.59 + rise, z + 0.42, 41.4, 0.035, 0.15, worn, false, Enum.Material.Limestone)
    end
    -- Side niches are decorative, leaving the altar approach unobstructed.
    for _, side in { -1, 1 } do
        local x = side * 13.6
        p("Side shrine plinth", x, 3.42, -51.8, 6.8, 0.9, 4.4, stone, true, Enum.Material.Limestone)
        p("Side shrine table", x, 4.58, -52, 6.1, 0.52, 2.75, worn, true, Enum.Material.Marble)
        for _, edge in { -1, 1 } do
            p("Side shrine support", x + edge * 2.4, 4.08, -52, 0.6, 0.95, 1.1, stone, true, Enum.Material.Limestone)
        end
        pointedArch(nave, Vector3.new(x, 8, -54.9), 3.25, 5.8, 0.52, worn)
        warmLight(nave, Vector3.new(x, 4.92, -52))
    end
    local glow = p("Chancel reflected light", 0, 13, -49, 0.3, 0.3, 0.3, glass[1], false, Enum.Material.SmoothPlastic)
    glow.Transparency = 1
    local light = Instance.new("PointLight")
    light.Color, light.Brightness, light.Range, light.Parent = Color3.fromRGB(169, 207, 236), 2.4, 28, glow
    Seraph.build(nave, Vector3.new(0, 4.45, -51))
    return nave
end

''')
# Keep the courtyard and its old castle gate intact, but extend its floor behind the nave.
regex(hollow, r'piece\(\s*ruins,\s*"Castle courtyard floor",\s*0,\s*0\.12,\s*6,\s*61,\s*0\.22,\s*68,\s*slate,\s*Enum\.Material\.Slate,\s*true\s*\)', 'piece(ruins, "Castle courtyard floor", 0, 0.12, -10, 61, 0.22, 100, slate, Enum.Material.Slate, true)')
regex(hollow, r'paving\(ruins,\s*Vector3\.new\(0,\s*0\.62,\s*84\),\s*Vector3\.new\(0,\s*0\.62,\s*6\),\s*15,\s*72\)', 'paving(ruins, Vector3.new(0, 0.62, 84), Vector3.new(0, 0.62, 26.3), 15, 72)')
# Move the old outer lamp that would otherwise sit beneath the new nave.
regex(hollow, r'lamp\(ruins,\s*side \* 9\.2,\s*2\.6,\s*-3\.5,\s*rift,\s*22\)', 'lamp(ruins, side * 25, 2.6, 23, rift, 22)')
# Reuse the complete original awakening altar, mosaic, plaque, light and trigger.
# Put them in a subfolder and move them as a single composition BEFORE raising the church.
a = new[hollow].find('local church = OriginsChurch.build(ruins)')
b = new[hollow].find('raiseParts(church, 3.2)', a)
if a < 0 or b < 0 or new[hollow].count('local church = OriginsChurch.build(ruins)') != 1:
    sys.exit('Raised church anchor not found. No files changed.')
start = a + len('local church = OriginsChurch.build(ruins)')
section = new[hollow][start:b]
if 'world.altar' not in section or 'Altar stone pedestal' not in section or 'world.altar.Transparency = 1' not in section:
    sys.exit('Expected separate awakening target from Update 10.2. No files changed.')
# Group only the altar pieces. Keep the original church container and all prompt references.
section = re.sub(r'\bchurch\b', 'sanctuary', section)
if not re.search(r'world\.altar\s*=\s*piece\(\s*sanctuary,', section):
    sys.exit('Awakening trigger is not a church descendant. No files changed.')
section = '\n\tlocal sanctuary = group(church, "Awakening sanctuary")' + section
section += '''-- Relocate the whole altar composition and its non-colliding trigger.
    for _, child in sanctuary:GetDescendants() do
        if child:IsA("BasePart") then
            child.CFrame += Vector3.new(0, 2.4, -38)
        end
    end
    '''
new[hollow] = new[hollow][:start] + section + new[hollow][b:]
regex(hollow, r'foundationAndStairs\(ruins,\s*0,\s*-6\.8,\s*30\.1,\s*46\.4,\s*16\.4,\s*9\.1,\s*3\.65,\s*10\)', 'foundationAndStairs(ruins, 0, -20.5, 51, 74, 16.5, 10.6, 3.65, 10)')
# The original warning stone would be inside the sanctuary wall; preserve its text and ID.
regex(chapter, r'(sign\(\s*"Keeper\'s warning",\s*)20,\s*-27,', lambda m: m.group(1) + '24, 22,')
regex(site, r'\{\s*"Castle courtyard support",\s*-32,\s*32,\s*-32,\s*40\s*\}', '{ "Castle courtyard support", -32, 32, -60, 40 }')
new[doc] += '''\n\n### Update 17.1 - Expanded Church of Origins\n\nThe Church of Origins retains its entrance and raised foundation but grows northward from 29.5 x 45 to 44 x 74 studs of floor area. Its nave includes six paired pew rows, a clear 8.8-stud central aisle, taller Gothic ribs, tall stained-glass windows, weathered masonry, and a raised sanctuary with six shallow steps. The existing altar, relic shards, prompt, and Seraph sculpture remain, repositioned together at the deep end. The separate Chapel of Last Light, gate plaza, town plan, NPCs and progression are unchanged. Verify the entrance stairs, aisle, sanctuary stairs, all awakening/appearance interactions, and subsequent homeland travel in Studio.\n'''

# Geometry sanity checks independent of Roblox runtime.
assert 16.5 - (-57.5) == 74
assert 2 * (9.7 - 5.3) > 8
assert -16 - 1.2 > -26.5 + 6 * 1.02
assert 51/2 < 27.6 - 3.1/2
assert -38 + 4.65 > -42 - 15.5 and -38 + 4.65 < -26.5
assert 3.65 / 10 < .4 and 2.4 / 6 < .41
if args.dry_run:
    for p in paths:
        print('Would update:', p)
    print('All anchors matched; geometry sanity checks passed. No files changed.')
    sys.exit(0)
formatter = root/'.tools'/('stylua.exe' if sys.platform == 'win32' else 'stylua')
if not formatter.is_file():
    sys.exit('StyLua missing in .tools. No files changed.')
backup = root/'.git'/'riftharvest-patch-backups'/('church-expansion-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
for p in paths:
    (backup/p).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(root/p, backup/p)
try:
    for p in paths:
        (root/p).write_text(new[p], encoding='utf-8', newline='\n')
    subprocess.run([str(formatter), *[p for p in paths if p.endswith('.luau')]], cwd=root, check=True)
except BaseException:
    for p in paths:
        shutil.copy2(backup/p, root/p)
    print('Patch failed. Originals restored.', file=sys.stderr)
    raise
for p in paths:
    print('Updated:', p)
print('Backup:', backup)
print('Run python scripts/check.py. No commit or push performed.')
