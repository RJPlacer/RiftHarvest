"""RiftHarvest 18.2.4 — Relocate the Church of Origins and reopen the royal approach.
Run from C:\\RiftHarvest. Preserves local gameplay and remote Sylvaris changes.
"""
import argparse
from datetime import datetime
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

MARK = '[Origins18.2.4]'
P = Path('src/server/HollowPlan.luau')
A = Path('src/server/AshenHollow.luau')
C = Path('src/server/OriginsChurch.luau')
S = Path('src/server/SiteGround.luau')
E = Path('src/server/ChapterEnvironment.luau')
D = Path('docs/WILDLANDS.md')
PATHS = (P,A,C,S,E,D)


def replace(s, old, new):
    pat = r'\s+'.join(re.escape(t) for t in old.split())
    matches = list(re.finditer(pat,s))
    if len(matches) != 1:
        raise ValueError(f'Expected one source anchor, found {len(matches)}: {old[:100]}')
    m = matches[0]
    return s[:m.start()] + new + s[m.end():]


def transform(files):
    if any(MARK in v for v in files.values()):
        raise ValueError('18.2.4 already or partially installed; no files changed.')
    p,a,c,s,e,d = (files[k] for k in PATHS)
    p = replace(p, 'local Plan = {}', '''local Plan = {}
-- [Origins18.2.4] Independent western church precinct, beyond the perimeter moat.
Plan.ChurchX, Plan.ChurchZ = -336, 144''')
    p = replace(p, 'Plan.Roads = {', '''Plan.Roads = {
    -- Reconnect the former church site to the northern and western royal roads.
    { 0, -92, 0, 82, 14 },
    { -58, 15, 48, 15, 14 },
    -- Western drawbridge road -> southbound side lane -> church forecourt.
    { -272, 15, -272, 228, 12 },
    { -336, 228, -272, 228, 12 },''')
    p = replace(p, 'function Plan.reserved(x, z, margin)', '''function Plan.reserved(x, z, margin)
    -- Extra canopy clearance on the precinct and its connecting lane.
    if inRect(x, z, Plan.ChurchX - 48, Plan.ChurchX + 48, Plan.ChurchZ - 68, Plan.ChurchZ + 88, margin + 12)
        or inRect(x, z, -278, -266, 15, 234, margin + 10)
        or inRect(x, z, -342, -266, 222, 234, margin + 10)
    then
        return true
    end''')
    # Maintain the old central clearing; its existing no-scenery reservation now
    # protects the open royal approach rather than a building.
    a = replace(a, 'local Sanctuary = require(script.Parent.OriginsSanctuary)', '''local Sanctuary = require(script.Parent.OriginsSanctuary)
local HollowPlan = require(script.Parent.HollowPlan)''')
    a = replace(a, 'Hollow.Arrival = Vector3.new(0, 4.5, 58)', 'Hollow.Arrival = Vector3.new(HollowPlan.ChurchX, 4.5, HollowPlan.ChurchZ + 58)')
    a = replace(a, 'local church = OriginsChurch.build(ruins)', '''local churchOffset = Vector3.new(HollowPlan.ChurchX, 0, HollowPlan.ChurchZ)
    local church = OriginsChurch.build(ruins, churchOffset)''')
    a = replace(a, 'Sanctuary.enclosure(ruins)', '''Sanctuary.enclosure(ruins)
    -- Move every part, including the existing altar interaction reference,
    -- nave, terrace, garden, enclosure and the processional paving together.
    for _, child in ruins:GetDescendants() do
        if child:IsA("BasePart") then
            child.CFrame += churchOffset
        end
    end
    ruins:SetAttribute("ChurchPrecinctRevision", "18.2.4")
    print("[Origins18.2.4] Church relocated", churchOffset, "altar", world.altar.Position)''')
    c = replace(c, 'function Church.build(parent)', 'function Church.build(parent, churchOffset)')
    c = replace(c, 'workspace.Terrain:FillBlock(CFrame.new(0, 2, -20), Vector3.new(44, 12, 76), Enum.Material.Air)', '''-- Excavate at the destination, never the former central road.
    workspace.Terrain:FillBlock(CFrame.new(Vector3.new(0, 2, -20) + (churchOffset or Vector3.zero)), Vector3.new(44, 12, 76), Enum.Material.Air)''')
    # Explicitly grade the western precinct beyond the normal scan boundary;
    # do not widen the global scan or touch the remote Sylvaris pad logic.
    s = replace(s, 'probe(0, 58, "Church approach")', 'probe(HollowPlan.ChurchX, HollowPlan.ChurchZ + 58, "Church approach")')
    s = replace(s, 'probe(0, 0, "Church foundation")', 'probe(HollowPlan.ChurchX, HollowPlan.ChurchZ, "Church foundation")')
    s = replace(s, '{ "Castle courtyard support", -48, 48, -68, 40 },\n\t\t{ "Church forecourt ground", -32, 32, 24, 52 },\n\t\t{ "Church approach ground", -8, 8, 52, 84 },', '''{ "Former church royal approach", -8, 8, -92, 84 },
        { "Central crossroad", -58, 48, 8, 22 },''')
    s = replace(s, 'calibrateGrade()\n\tlocal parent = Instance.new("Folder")', '''calibrateGrade()
    -- Grid-aligned local terrain at the new church site and lane. The precinct
    -- is outside the normal village scan; do not excavate the moat or pond.
    terrainGrade(-384, -288, 76, 236, Enum.Material.Ground)
    terrainGrade(-280, -264, 12, 236, Enum.Material.Ground)
    terrainGrade(-336, -264, 220, 236, Enum.Material.Ground)
    local parent = Instance.new("Folder")''')
    # Put the old register at the new forecourt, keeping its exact clue text/ID.
    e = replace(e, '"Broken town register",\n\t\t-16,\n\t\t30,', '"Broken town register",\n        HollowPlan.ChurchX + 9,\n        HollowPlan.ChurchZ + 53,')
    e = replace(e, 'local guide = box("Ancestral Gate trail sign", 10, 1.8, 111.8, 1.1, 3.6, 1.1, bronze, Enum.Material.Wood)', '''local churchSign = box("Church precinct trail sign", -282, 1.8, 17, 1.1, 3.6, 1.1, bronze, Enum.Material.Wood)
    churchSign.CanCollide, churchSign.CanQuery = false, false
    World.label(churchSign, "CHURCH OF ORIGINS\\nFollow the southern side road")
    local citySign = box("Kingdom trail sign", HollowPlan.ChurchX + 10, 1.8, HollowPlan.ChurchZ + 76, 1.1, 3.6, 1.1, bronze, Enum.Material.Wood)
    citySign.CanCollide, citySign.CanQuery = false, false
    World.label(citySign, "ASHEN HOLLOW\\nEast to the road, then north to the western gate")
    local guide = box("Ancestral Gate trail sign", 10, 1.8, 111.8, 1.1, 3.6, 1.1, bronze, Enum.Material.Wood)''')
    d += '''\n\n## Update 18.2.4 — Church of Origins precinct\n\n[Origins18.2.4] The church, altar, complete terrace, churchyard, enclosure and processional paving move together by (-336, 0, 144) studs. New players start at (-336, 4.5, 202). The western drawbridge road branches south at X=-272 and connects to the new church approach at Z=228. The old church site is an open north/south royal route and east/west crossroad. The Ancestral Gate, chapel, fortress, moats, citadel, Sylvaris and existing combat systems are unchanged. The existing altar and inscription interaction references are retained. Check arrival, awakening, the route through the western drawbridge, ancestral travel and the open central road in Studio.\n'''
    return dict(zip(PATHS,(p,a,c,s,e,d)))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run',action='store_true')
    args=parser.parse_args()
    root=Path.cwd()
    if not (root/'.git').exists() or not all(p.is_file() for p in PATHS):
        sys.exit(r'Run from C:\RiftHarvest. No files changed.')
    try:
        changed=transform({p:p.read_text(encoding='utf-8') for p in PATHS})
    except ValueError as exc:
        sys.exit(str(exc))
    for p in PATHS: print(('Would update: ' if args.dry_run else 'Prepared: ')+str(p))
    def tool(n): return root/'.tools'/(n+('.exe' if sys.platform=='win32' else ''))
    fmt,compile_,lint=map(tool,('stylua','luau-compile','selene'))
    if not all(x.is_file() for x in (fmt,compile_,lint)):
        sys.exit('Missing validation tools; no files changed.')
    luau=[p for p in PATHS if p.suffix=='.luau']
    if args.dry_run:
        with tempfile.TemporaryDirectory(prefix='riftharvest-church-') as directory:
            for p in luau:
                candidate=Path(directory)/p.name
                candidate.write_text(changed[p],encoding='utf-8',newline='\n')
                subprocess.run([str(fmt),str(candidate)],cwd=root,check=True)
                subprocess.run([str(compile_),'--null',str(candidate)],cwd=root,check=True)
        print('PASS: dry-run formatting and compilation; no project files changed.')
        return
    backup=root/'.git'/'riftharvest-patch-backups'/('church-1824-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in PATHS:
        (backup/p).parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(p,backup/p)
    try:
        for p,src in changed.items(): p.write_text(src,encoding='utf-8',newline='\n')
        for _ in range(2): subprocess.run([str(fmt),*map(str,luau)],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',*map(str,luau)],cwd=root,check=True)
        for p in luau: subprocess.run([str(compile_),'--null',str(p)],cwd=root,check=True)
        subprocess.run([str(lint),'src'],cwd=root,check=True)
    except BaseException:
        for p in PATHS: shutil.copy2(backup/p,p)
        print('Installation failed; original files restored.',file=sys.stderr)
        raise
    print('SUCCESS: Update 18.2.4 installed; backup:',backup)
    print('Run python scripts/check.py and test church arrival and western gate route in Studio. No commit or push performed.')

if __name__=='__main__': main()
