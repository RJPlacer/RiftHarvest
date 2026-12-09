"""RiftHarvest 18.2.5: enlarge the royal citadel terrace, keeping existing rooms playable.
Run from C:\\RiftHarvest. Requires 18.2.3 cleanup and installed 18.2.4 church relocation.
Dry-run formats, compiles and lints the candidate without changing project files.
"""
import argparse
from datetime import datetime
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

M = Path('src/server/FallenKingdom.luau')
P = Path('src/server/HollowPlan.luau')
D = Path('docs/WILDLANDS.md')
MARK = '[Origins18.2.5]'

# All coordinates are X1, X2, Z1, Z2. These are complementary rectangles.
# The existing upper bridge occupies the omitted east strip at Z=-311..-299.
EXTENSIONS = ((-244,-44,-424,-340),(-244,-148,-340,-264),
              (-52,-44,-340,-311),(-52,-44,-299,-264))
OLD = (-148,-52,-340,-264)
BRIDGE_STRIP = (-52,-44,-311,-299)

BUILD = r'''
	-- [Origins18.2.5] Expanded royal platform; keep the previous hall and crypt
	-- operational during the phased rebuild. All new slabs finish at Y=46.
	-- Clear terrain only above the future foundation; the moat lies farther south.
	local expansionBounds = {
		{ -244, -44, -424, -340 },
		{ -244, -148, -340, -264 },
		{ -52, -44, -340, -311 },
		{ -52, -44, -299, -264 },
	}
	for _, bounds in expansionBounds do
		-- Terrain resolution is four studs. Snap only Z for the narrow bypass
		-- next to the existing bridge; the bridge floor remains untouched.
		local minZ = math.floor(bounds[3] / 4) * 4
		local maxZ = math.ceil(bounds[4] / 4) * 4
		clear(bounds[1], bounds[2], minZ, maxZ, 40)
		box("Expanded citadel foundation", bounds[1], bounds[2], bounds[3], bounds[4], -4, 45, dark)
		box("Expanded citadel flagstone terrace", bounds[1], bounds[2], bounds[3], bounds[4], 45, 46, trim)
	end
	-- Continuous perimeter protection, leaving the existing eastern bridge open.
	-- The former west/north curtain walls and parapets remain as temporary inner
	-- barriers; the new courtyard is reached via the eight-stud eastern bypass.
	rail(-243.65, -423.65, -44.35, -423.65, 46)
	rail(-243.65, -423.65, -243.65, -264.35, 46)
	rail(-243.65, -264.35, -147.5, -264.35, 46)
	rail(-52.5, -264.35, -44.35, -264.35, 46)
	rail(-44.35, -423.65, -44.35, -311, 46)
	rail(-44.35, -299, -44.35, -264.35, 46)
	castle:SetAttribute("RoyalExpansionRevision", "18.2.5")
	castle:SetAttribute("RoyalFootprintWidth", 200)
	castle:SetAttribute("RoyalFootprintDepth", 160)
'''

AUDIT = r'''
-- [Origins18.2.5] Sample the real bridge/bypass/courtyard surface after building.
local function auditRoyalExpansion(root, group)
	local castle = assert(group:FindFirstChild("Accessible royal citadel"))
	local floorRay = RaycastParams.new()
	floorRay.FilterType = Enum.RaycastFilterType.Include
	floorRay.FilterDescendantsInstances = { castle }
	floorRay.RespectCanCollide = true
	local terrainRay = RaycastParams.new()
	terrainRay.FilterType = Enum.RaycastFilterType.Include
	terrainRay.FilterDescendantsInstances = { workspace.Terrain }
	terrainRay.IgnoreWater = true
	local overlaps = OverlapParams.new()
	overlaps.FilterType = Enum.RaycastFilterType.Include
	overlaps.FilterDescendantsInstances = { root }
	local samples, issues = 0, 0
	local function sample(x, z)
		samples += 1
		local point = Vector3.new(x, 46, z)
		local hit = workspace:Raycast(point + Vector3.new(0, 0.4, 0), Vector3.new(0, -0.8, 0), floorRay)
		local rock = workspace:Raycast(point + Vector3.new(0, 6, 0), Vector3.new(0, -5.85, 0), terrainRay)
		local good = hit ~= nil and math.abs(hit.Position.Y - 46) < 0.1 and not rock
		for _, obj in workspace:GetPartBoundsInBox(CFrame.new(x, 49.5, z), Vector3.new(4, 5.8, 4), overlaps) do
			if obj.CanCollide then
				good = false
				break
			end
		end
		if not good then
			issues += 1
			if issues <= 12 then warn("[Origins18.2.5] Expansion route obstruction", x, z) end
		end
	end
	for x = -40, -48, -4 do sample(x, -306) end
	for z = -306, -378, -4 do sample(-48, z) end
	for x = -48, -236, -4 do sample(x, -378) end
	for z = -378, -274, 4 do sample(-236, z) end
	for z = -306, -274, 4 do sample(-48, z) end
	root:SetAttribute("RoyalExpansionSamples", samples)
	root:SetAttribute("RoyalExpansionObstructions", issues)
	local report = string.format("[Origins18.2.5] Expanded courtyard routes: %d/%d samples clear", samples - issues, samples)
	if issues == 0 then print(report) else warn(report) end
end

'''
DOC = '''\n\n## Update 18.2.5 — Enlarged royal fortress foundations and courtyard\n\nThe royal platform expands from 96 × 76 studs (X=-148..-52, Z=-340..-264) to 200 × 160 studs (X=-244..-44, Z=-424..-264), at the same Y=46 walking level. New complementary foundation and deck slabs extend north and west; the existing eastern approach fills the small gap in the eight-stud bypass. Outer safety parapets protect the new terrace. The old castle, underground rooms, existing four enemy encounters and stairs remain operational during this foundation phase. The enlarged north courtyard connects to the bridge via the east bypass and wraps around to the west terrace. New terrain cuts are north of the moat and do not touch the remote church or Sylvaris. Future phases replace the old curtain walls, towers, hall and dungeon as one coordinated plan; no new tower interiors, throne room or enlarged dungeon are claimed in this phase. Verify the route audit and traversal in Studio.\n'''


def one(source, old, new):
    # Match the same tokens in both formatted and unformatted candidates.
    pattern = r'\s*'.join(re.escape(t) for t in re.findall(r'\w+|[^\w\s]', old))
    matches = list(re.finditer(pattern, source))
    if len(matches) != 1:
        raise ValueError(f'Expected one source anchor, found {len(matches)}: {old[:100]}')
    match = matches[0]
    return source[:match.start()] + new + source[match.end():]


def check_geometry():
    def cells(rect):
        x1,x2,z1,z2 = rect
        return {(x,z) for x in range(x1,x2) for z in range(z1,z2)}
    occupied = set()
    for rect in (OLD, BRIDGE_STRIP, *EXTENSIONS):
        region = cells(rect)
        assert not occupied & region, 'Overlapping deck rectangles'
        occupied |= region
    assert occupied == cells((-244,-44,-424,-264)), 'Deck footprint has gaps'
    assert len(occupied) == 32000
    # Northern moat rectangles at the west and central spans end at Z=-240
    # or -248; the deeper northern gate trench at Z=-296 is at X=-24..24.
    moat = ((-228,-196,-256,-92),(-228,-40,-256,-240),(-40,-24,-284,-248),(-24,24,-296,-268))
    for x1,x2,z1,z2 in EXTENSIONS:
        for a,b,c,d in moat:
            assert not (x1<b and x2>a and z1<d and z2>c), 'Expansion intersects moat'
    return len(occupied)


def transform(source):
    if MARK in source: raise ValueError('18.2.5 already installed; no files changed.')
    for anchor in ('[Origins18.2.3]', '[Origins17.12]', 'local function buildCitadelUnderground(', 'local function registerCitadelEncounters('):
        if anchor not in source: raise ValueError('Missing prerequisite: '+anchor)
    a = source.index('local function citadel(root, parent)')
    b = source.index('local function auditCitadel(', a)
    section = source[a:b]
    # Open the two short sections of bridge parapet that would block access to
    # the new eastern bypass. The outer portions remain protected.
    section = one(section,'rail(-52, -299.35, -27, -299.35, 46)','rail(-44, -299.35, -27, -299.35, 46)')
    section = one(section,'rail(-52, -310.65, -36.35, -310.65, 46)','rail(-44, -310.65, -36.35, -310.65, 46)')
    section = one(section,'buildCitadelInteriors(root, castle)','buildCitadelInteriors(root, castle)'+BUILD)
    section = one(section,'hits(-148, -52, -340, -264) or hits(-40, 16, -368, -299)', 'hits(-244, -44, -424, -264) or hits(-40, 16, -368, -299)')
    source = source[:a]+section+source[b:]
    source = one(source,'function Kingdom.build(world)',AUDIT+'function Kingdom.build(world)')
    source = one(source,'auditCitadel(root, group)\n\tregisterCitadelEncounters(world, group)', 'auditCitadel(root, group)\n\tauditRoyalExpansion(root, group)\n\tregisterCitadelEncounters(world, group)')
    return source


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    root = Path.cwd()
    if not (root/'.git').exists() or not all(p.is_file() for p in (M,P,D)):
        sys.exit(r'Run from C:\RiftHarvest. No files changed.')
    if '[Origins18.2.4]' not in P.read_text(encoding='utf-8'):
        sys.exit('Install the corrected church precinct (18.2.4) first. No files changed.')
    try:
        area = check_geometry()
        candidate_source = transform(M.read_text(encoding='utf-8'))
    except (ValueError, AssertionError) as exc:
        sys.exit(str(exc))
    print(f'PASS: nonoverlapping {area} square-stud platform; moat footprint clear.')
    def tool(name): return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt, compiler, lint = map(tool, ('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,lint)):
        sys.exit('Missing local validation tools; no files changed.')
    with tempfile.TemporaryDirectory(prefix='riftharvest-1825-') as tmp:
        candidate = Path(tmp)/M.name
        candidate.write_text(candidate_source,encoding='utf-8',newline='\n')
        for _ in range(2): subprocess.run([str(fmt),str(candidate)],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',str(candidate)],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',str(candidate)],cwd=root,check=True)
        subprocess.run([str(lint),str(candidate)],cwd=root,check=True)
        candidate_source = candidate.read_text(encoding='utf-8')
    print('PASS: candidate formatting, Luau compilation and Selene.')
    if args.dry_run:
        print('Would update:', M, D)
        print('Dry run complete; no project files changed.')
        return
    backup = root/'.git'/'riftharvest-patch-backups'/('royal-foundation-1825-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in (M,D):
        (backup/p).parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(p,backup/p)
    try:
        M.write_text(candidate_source,encoding='utf-8',newline='\n')
        with D.open('a',encoding='utf-8',newline='\n') as out: out.write(DOC)
        subprocess.run([str(fmt),'--check','src','tests'],cwd=root,check=True)
        subprocess.run([str(lint),'src'],cwd=root,check=True)
    except BaseException:
        for p in (M,D): shutil.copy2(backup/p,p)
        print('Installation failed; original files restored.',file=sys.stderr)
        raise
    print('SUCCESS: Update 18.2.5 installed; backup:',backup)
    print('Run python scripts/check.py and inspect the expanded terrace in Studio. No commit or push performed.')

if __name__=='__main__': main()
