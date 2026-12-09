"""RiftHarvest 18.2.3: targeted fortress/citadel architectural cleanup.
Run from C:\\RiftHarvest. Dry-run parses and compiles a temporary candidate.
Requires 17.12 architecture. Preserves 18.1/18.2 combat and Sylvaris files.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys, tempfile

M = Path('src/server/FallenKingdom.luau')
D = Path('docs/WILDLANDS.md')
MARK = '[Origins18.2.3]'

def one(s, pattern, new, label):
    s, n = re.subn(pattern, lambda _: new, s, flags=re.S | re.M)
    if n != 1:
        raise ValueError(f'{label}: expected one source anchor, found {n}. No files changed.')
    return s

def literal(s, old, new, label):
    if s.count(old) != 1:
        raise ValueError(f'{label}: expected unique source anchor. No files changed.')
    return s.replace(old, new, 1)

def section(s, start, stop, fn):
    a=s.index(start); b=s.index(stop,a+len(start))
    return s[:a]+fn(s[a:b])+s[b:]

def tower(s):
    # Only trim the first flight's low end; all elevated flights keep guards.
    s=one(s,r'local railX\s*=\s*x\s*\+\s*side\s*\*\s*2\.75\s+local a\s*=\s*frame:PointToWorldSpace\(Vector3\.new\(railX,\s*base\s*\+\s*1\.65,\s*start\)\)\s+local b\s*=\s*frame:PointToWorldSpace\(Vector3\.new\(railX,\s*base\s*\+\s*9\.65,\s*-start\)\)', '''local railX = x + side * 2.42
            local first = if flight == 1 then 4 else 1
            local postSteps = if flight == 1 then {4, 8, 12, 16} else {1, 5, 9, 13, 16}
            local a = frame:PointToWorldSpace(Vector3.new(railX, base + first * 0.5 + 1.4, start + direction * (first - 0.5) * 0.7))
            local b = frame:PointToWorldSpace(Vector3.new(railX, base + 16 * 0.5 + 1.4, start + direction * 15.5 * 0.7))''','bastion rail endpoints')
    return one(s,r'for i\s*=\s*1,\s*4 do\s+local n\s*=\s*\(i\s*-\s*1\)\s*\*\s*4\s*\+\s*1','for _, n in ipairs(postSteps) do','bastion rail supports')

def gate(s):
    s=one(s,r'for _, z in \{\s*35\.95,\s*29,\s*23\.5\s*\} do','for _, z in {35.95, 32, 28.5} do','gate rib position')
    # All ribs remain in the straight leg, not across the turning junction.
    # Supports align with the original spring points and are decorative, not blocking.
    s=literal(s,'\n\tfor _, x in { -14.7, -5.3 } do','''
    -- [Origins18.2.3] Continuous piers support the two interior arch ribs.
    for _, z in {32, 28.5} do
        for _, x in {-14.5, -5.5} do
            p("Vault rib pilaster", x, 4.15, z, 0.65, 7.3, 0.8, trim, Enum.Material.Limestone, false)
            p("Vault rib spring capital", x, 7.65, z, 0.85, 0.45, 0.9, trim, Enum.Material.Limestone, false)
        end
    end
    for _, x in { -14.7, -5.3 } do''','gate pilasters')
    # No hanging light in the corridor: preserve the three wall-mounted lanterns.
    return s

def outer(s):
    # The stair run and top landing coordinates are unchanged. Deep stone support
    # covers the exact entry/stair footprint; only remove grass material in this strip.
    s=literal(s,'masonry(s, "Paved stair entrance", x, -0.375, footZ - 5, 10, 1.25, 10, trim)', '''masonry(s, "Paved stair entrance", x, -1.75, footZ - 5, 10, 4.5, 10, trim)
    local paved = Region3.new(Vector3.new(x - 4, -4, footZ - 10), Vector3.new(x + 4, 4, endZ)):ExpandToGrid(4)
    terrain:ReplaceMaterial(paved, 4, Enum.Material.Grass, Enum.Material.Ground)''','outer stair paving')
    s=literal(s,'(top - 0.9) / 2','(top - 4) / 2','outer stair foundations')
    s=literal(s,'top + 0.9,','top + 4,','outer stair foundation thickness')
    # Step-aligned stone parapets have no diagonal projections across landings.
    s=one(s,r'for _, edge in \{\s*-1,\s*1\s*\} do\s+local a = Vector3\.new\(x \+ edge \* 4\.2, 1\.8, footZ\).*?\n\tend\s*(?=-- No freestanding posts)', '''for _, edge in {-1, 1} do
        for i = 1, 48 do
            local top = i * 0.5
            local z = footZ + (i - 0.5) * run
            local guardTop = top + 2.3
            masonry(s, "Stone stair side rail", x + edge * 4.2, (guardTop - 4) / 2, z, 0.65, guardTop + 4, run + 0.015, trim)
        end
    end
    ''','outer stair guards')
    return s

def underground(s):
    s=literal(s,'Region3.new(Vector3.new(-132, 32, -324), Vector3.new(-68, 48, -268))','Region3.new(Vector3.new(-136, 32, -328), Vector3.new(-64, 48, -264))','underground clearance margin')
    # The existing concrete/stone foundation piers remain; extend the terrain
    # clearance four studs into them, to avoid voxel smoothing into the rooms.
    s=one(s,r'for _, x in \{\s*-79\.35,\s*-68\.65\s*\} do\s+local a\s*=\s*Vector3\.new\(x, 47\.1, -300\).*?\n\tend\s*(?=-- Hallway along the south side)', '''for _, x in {-79.35, -68.65} do
        local a = Vector3.new(x, 46.9, -299.5)
        local c = Vector3.new(x, 36.9, -279.5)
        part(below, "Underground stair handrail", CFrame.lookAt((a + c) / 2, c), Vector3.new(0.35, 0.4, (c - a).Magnitude), oak, Enum.Material.Wood, false)
        for _, n in {1, 6, 11, 16, 21} do
            local top = 46 - n * 0.5
            p("Underground rail support", x - 0.16, x + 0.16, -300 + n - 0.66, -300 + n - 0.34, top, top + 1.5, oak, Enum.Material.Wood, false)
        end
    end
    ''','crypt rails')
    # Widen the two chamber openings without moving the sarcophagi or spawns.
    s=literal(s,'door - 3, -286, -284, 35, 43, stone)','door - 3.75, -286, -284, 35, 43, stone)','crypt left pier')
    s=literal(s,'door + 3, x2, -286, -284, 35, 43, stone)','door + 3.75, x2, -286, -284, 35, 43, stone)','crypt right pier')
    s=literal(s,'door - 3, door + 3, -286, -284, 41.5, 43, trim)','door - 3.75, door + 3.75, -286, -284, 42, 43, trim)','crypt lintel')
    s=literal(s,'Vector3.new(-81, 40, -282),','Vector3.new(-85, 41.4, -279),','crypt landing lamp')
    s=literal(s,'below:SetAttribute("CitadelUndergroundRevision", "17.11")','''-- Ceiling-mounted pendant: the old fixture floated alongside the open stair shaft.
    p("Crypt landing lantern hanger", -85.08, -84.92, -279.08, -278.92, 41.9, 43, iron, Enum.Material.Metal, false)
    below:SetAttribute("CitadelUndergroundRevision", "17.11")''','crypt pendant mount')
    return s

def ascent(s):
    # Guard masonry stops at the actual tread boundary. Avoid sloped cuboids
    # projecting into the upper or lower landing and creating triangular gaps.
    return one(s,r'for _, side in \{\s*-1,\s*1\s*\} do\s+local a = Vector3\.new\(x \+ side \* 4\.35, base \+ 1\.3, startZ\).*?\n\t\tend\s*(?=\n\tend\s*\n\tflight\(-16)', '''for _, side in {-1, 1} do
            for i = 1, n do
                local top = base + i * 0.5
                local z = startZ + direction * (i - 0.5)
                local guardTop = top + 2.5
                masonry(castle, "Royal ascent stair guard", x + side * 4.35, (guardTop - 4) / 2, z, 0.7, guardTop + 4, 1.015, trim)
            end
        end''','royal ascent guards')

def ward(s):
    # Pave both lower approach strips without changing the central road or terraces.
    s=literal(s,'sideBox(side, "Terrace stair approach", 8, 8.8, -148, -140, -2, 0.5, trim)', '''sideBox(side, "Terrace stair approach", 8, 8.8, -148, -140, -2, 0.5, trim)
        local x1, x2 = math.min(side * 8, side * 28), math.max(side * 8, side * 28)
        local pad = Region3.new(Vector3.new(x1, -4, -152), Vector3.new(x2, 4, -136))
        terrain:FillBlock(pad.CFrame, pad.Size, Enum.Material.Air)
        sideBox(side, "Terrace stair paved foundation", 8, 28, -152, -136, -4, 0.25, trim)''','inner ward paved stair foundation')
    s=one(s,r'for _, z in \{\s*-148\.3,\s*-139\.7\s*\} do\s+local a = Vector3\.new\(side \* 9\.2, 2, z\).*?\n\t\tend\s*(?=-- Terrace edge protection)', '''for _, z in {-147.7, -140.3} do
            local a = Vector3.new(side * 9.2, 1.9, z)
            local b = Vector3.new(side * 27.6, 13.4, z)
            part(ward, "Lower terrace stair rail", CFrame.lookAt((a + b) / 2, b), Vector3.new(0.36, 0.4, (b - a).Magnitude), oak, Enum.Material.Wood, true)
            for _, n in {1, 5, 9, 13, 17, 21, 24} do
                local x = side * (8.8 + (n - 0.5) * 0.8)
                masonry(ward, "Lower terrace rail post", x, n * 0.5 + 0.7, z, 0.3, 1.4, 0.3, dark)
            end
        end
        ''','inner lower rail supports')
    s=literal(s,'local rx = x + edge * 4.24','local rx = x + edge * 3.75','upper stair post alignment')
    s=literal(s,'local a = Vector3.new(rx, 13.75, -116.425)','local a = Vector3.new(rx, 13.9, -116.425)','upper rail start height')
    s=literal(s,'local b = Vector3.new(rx, 45.5, -169.975)','local b = Vector3.new(rx, 45.4, -169.975)','upper rail end height')
    s=one(s,r'for i = 1, 8 do\s+local n = 1 \+ \(i - 1\) \* 8','for _, n in {1, 9, 17, 25, 33, 41, 49, 57, 64} do','upper final rail post')
    return s

# Bound each replacement to its own generator, leaving encounter code untouched.
def transform(s):
    if MARK in s: raise ValueError('18.2.3 already installed; no files changed.')
    for a in ('[Origins17.12]', '[Origins17.11]', '[Origins17.10]', '[Origins17.8.6]', '[Origins17.8.5.1]'):
        if a not in s: raise ValueError('Missing architecture prerequisite '+a)
    s=section(s,'local function towerInterior(', 'local function walkTower(', tower)
    s=section(s,'local function buildBentGate(', 'local moatRects =', gate)
    s=section(s,'local function wallStairs(', 'local function defenses(', outer)
    s=section(s,'local function buildCitadelUnderground(', 'local function citadel(', underground)
    s=section(s,'local function citadel(', 'local function auditCitadel(', ascent)
    s=section(s,'local function buildInnerWard(', 'local function detailRoyalFortifications(', ward)
    return s

DOC='''\n\n### Update 18.2.3 — Fortress and citadel architectural cleanup\n\nSupport the bastion and inner-ward handrails on actual stair treads, terminate low rails within the first flight, use step-aligned masonry guards on outer and royal ascent stairs, pave lower terrace approaches, support gatehouse arch ribs in the straight corridor, and widen underground chamber entrances. The crypt clearance is extended into the retained foundation piers to reduce voxel clipping; a landing lantern is attached to the vault ceiling. No combat changes or Sylvaris relocation changes. Studio traversal and existing route audits remain required.\n'''

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run',action='store_true'); args=parser.parse_args()
    root=Path.cwd(); paths=(M,D)
    if not (root/'.git').exists() or not all(p.is_file() for p in paths): sys.exit(r'Run from C:\RiftHarvest; no files changed.')
    try: changed={M:transform(M.read_text(encoding='utf-8')),D:D.read_text(encoding='utf-8')+DOC}
    except (ValueError, IndexError) as e: sys.exit(str(e))
    def tool(n): return root/'.tools'/(n+('.exe' if sys.platform=='win32' else ''))
    fmt, compiler, lint=map(tool,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,lint)): sys.exit('Missing validation tools; no files changed.')
    with tempfile.TemporaryDirectory(prefix='riftharvest-1823-') as tmp:
        candidate=Path(tmp)/M.name; candidate.write_text(changed[M],encoding='utf-8',newline='\n')
        for _ in range(2): subprocess.run([str(fmt),str(candidate)],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',str(candidate)],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',str(candidate)],cwd=root,check=True)
        changed[M]=candidate.read_text(encoding='utf-8')
    print('PASS: candidate formatting and Luau compilation.')
    if args.dry_run:
        print('Would update:', M, D); print('Dry run complete; no project files changed.'); return
    backup=root/'.git'/'riftharvest-patch-backups'/('fortress-design-1823-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup/p).parent.mkdir(parents=True,exist_ok=True); shutil.copy2(p,backup/p)
    try:
        for p,s in changed.items(): p.write_text(s,encoding='utf-8',newline='\n')
        subprocess.run([str(lint),'src'],cwd=root,check=True)
    except BaseException:
        for p in paths: shutil.copy2(backup/p,p)
        print('Installation failed; original files restored.',file=sys.stderr); raise
    print('SUCCESS: Update 18.2.3 installed; backup:',backup)
    print('Run python scripts/check.py and test Studio routes. No commit or push performed.')

if __name__=='__main__': main()
