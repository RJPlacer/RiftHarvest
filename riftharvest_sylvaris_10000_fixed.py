"""RiftHarvest 18.2.2: move Sylvaris to a remote woodland 10,000 studs north.
Supports original 17.12/18.2 layout or the installed 18.2.1 relocation.
Run in the local RiftHarvest repo; fail closed, back up, and lint before accepting.
"""
import argparse
from datetime import datetime
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

MARK = '[Origins18.2.1]'
W = Path('src/server/World.luau')
E = Path('src/server/ChapterEnvironment.luau')
R = Path('src/server/ResourceLandscape.luau')
S = Path('src/server/SiteGround.luau')
A = Path('src/server/AshenHollow.luau')
D = Path('docs/WILDLANDS.md')
PATHS = (W,E,R,S,A,D)


def replace(s, old, new):
    # Match the exact text with whitespace tolerance; never guess a missing anchor.
    pat = r'\s+'.join(re.escape(t) for t in old.split())
    matches = list(re.finditer(pat, s))
    if len(matches) != 1:
        raise ValueError(f'Expected one anchor, got {len(matches)}: {old[:130]}')
    m = matches[0]
    return s[:m.start()] + new + s[m.end():]

GROVE = r'''-- [Origins18.2.1] Sylvaris has its own remote woodland, not a bridge-side camp.
	-- Trails lead to the original gathering sites; the ancestral gate still teleports
	-- to self.homes.Elf and the return gate remains bound to self.returnPads.Elf.
	road(root, Vector3.new(-380, 0.35, -376), Vector3.new(-419, 0.35, -376), 8)
	road(root, Vector3.new(-380, 0.35, -420), Vector3.new(-338, 0.35, -420), 8)
	local woodland = Instance.new("Folder")
	woodland.Name, woodland.Parent = "Sylvaris Woodland", root
	local sign = World.part(woodland, "Sylvaris woodland marker", Vector3.new(6, 4, 1.2),
		Vector3.new(-391, 2, -366), Color3.fromRGB(104, 121, 99), Enum.Material.Slate)
	World.label(sign, "SYLVARIS WOODLAND")
	-- Decorative border trees are outside the spawn, trails, river and resource footprints.
	for _, x in { -467, -453, -310, -304 } do
		for i = 1, 5 do
			local z = -510 + i * 29
			Scenery.tree(woodland, Vector3.new(x + (i % 2) * 3, 0, z), 0.85 + (i % 3) * 0.14, 1)
		end
	end
	CentralFracture.build(self, World)'''

AUDIT = r'''FallenKingdom.build(self)
	-- Check that the actual interaction references moved together. Never alter saved IDs.
	local moved, expected = 0, 30
	local function sylvarisCheck(at)
		if at and at.X >= -480 and at.X <= -300 and at.Z >= -540 and at.Z <= -330 then
			moved += 1
		end
	end
	sylvarisCheck(self.homes.Elf)
	for _, target in { self.returnPads.Elf, self.mentors.Elf, self.forges.Elf } do
		if target then
			sylvarisCheck(target.Position)
		end
	end
	for i = 1, 3 do
		local node = self.nodes["Elf" .. i]
		if node then sylvarisCheck(node.part.Position) end
	end
	for id, node in self.nodes do
		if string.match(id, "^ElfOre%d+$") or string.match(id, "^ElfWood%d+$") or string.match(id, "^ElfHerbs%d+$") then
			sylvarisCheck(node.part.Position)
		end
	end
	-- The guard and existing resource ids are also logged; actual traversal is a Studio test.
	for _, guard in self.guards do
		if guard.kind == "Forest Wraith" then sylvarisCheck(guard.position) end
	end
	root:SetAttribute("SylvarisRelocationChecked", moved)
	local report = string.format("[Origins18.2.1] Sylvaris relocation: %d/%d registered locations in woodland", moved, expected)
	if moved == expected then print(report) else warn(report) end'''

DOC = '''\n\n## Update 18.2.1 — Remote Sylvaris Woodland\n\nSylvaris is relocated by (-120, 0, -400) studs from its original homeland coordinates. Elf arrival is now (-380, 5, -372), with the return gate, role mentor, forge, hearth, nature stones, Forest Wraith, quarry, timber, herbs, river and local wildlife translated together. Its original resource and race IDs remain unchanged. The existing Ancestral Gate continues to provide travel to the homeland. The western fortress drawbridge remains a normal exterior road crossing; no moat or castle geometry is edited. The old mine and return-pad foundation reservations are replaced, not duplicated. Native terrain and new short local trails support the remote woodland. Studio: test Elf arrival and return, mentor/forge interaction, all resource sites, and the now-empty former bridge-side camp.\n'''


def transform_near(files):
    w,e,r,s,a,d = (files[p] for p in PATHS)
    if MARK in w or '## Update 18.2.1' in d:
        raise ValueError('Relocation already installed or partially installed; no files changed.')
    w = replace(w, 'Elf = Vector3.new(-260, 5, 28)', 'Elf = Vector3.new(-380, 5, -372)')
    w = replace(w, 'local elf = race == "Elf"\n\t\tScenery.disk(', 'local elf = race == "Elf"\n\t\tlocal dz = pos.Z - 28\n\t\tif not elf then\n\t\tScenery.disk(')
    w = replace(w, 'road(root, Vector3.new(pos.X, 0.35, 38), Vector3.new(pos.X, 0.35, -104), 9)', 'end\n\t\troad(root, Vector3.new(pos.X, 0.35, 38 + dz), Vector3.new(pos.X, 0.35, -104 + dz), 9)')
    for old,new in [
        ('Vector3.new(pos.X, 3, 41)', 'Vector3.new(pos.X, 3, 41 + dz)'),
        ('Vector3.new(pos.X + side * 34, 0, 36)', 'Vector3.new(pos.X + side * 34, 0, 36 + dz)'),
        ('Vector3.new(pos.X + (i - 2) * 16, 2.8, -82 - i % 2 * 14)', 'Vector3.new(pos.X + (i - 2) * 16, 2.8, -82 - i % 2 * 14 + dz)'),
        ('Vector3.new(pos.X, 3, -100)', 'Vector3.new(pos.X, 3, -100 + dz)'),
        ('SYLVARIS FOREST', 'SYLVARIS WOODLAND'),
        ('CentralFracture.build(self, World)', GROVE),
        ('FallenKingdom.build(self)', AUDIT),
    ]: w = replace(w,old,new)
    # The Dwarf clearing no longer needs a conditional palette inside the non-Elf branch.
    w = replace(w, 'if elf then Color3.fromRGB(102, 125, 79) else Color3.fromRGB(130, 123, 100)', 'Color3.fromRGB(130, 123, 100)')
    w = replace(w, 'if elf then Enum.Material.Grass else Enum.Material.Ground', 'Enum.Material.Ground')
    e = replace(e, 'local x = home.X', 'local x = home.X\n\t\tlocal dz = home.Z - 28')
    e = replace(e, 'x + 6,\n\t\t\t20,', 'x + 6,\n\t\t\t20 + dz,')
    e = replace(e, 'marker("Homeland forge", x + 16, 17, bronze)', 'marker("Homeland forge", x + 16, 17 + dz, bronze)')
    e = replace(e, 'camp(x - 13, 35)', 'camp(x - 13, 35 + dz)')
    for old,new in [
        ('box("Sylvaris river", -314, 0.3, -8,', 'box("Sylvaris river", -434, 0.3, -408,'),
        ('box("Waterfall rock", -314, 6, -51,', 'box("Waterfall rock", -434, 6, -451,'),
        ('"Sylvaris waterfall",\n\t\t-314,\n\t\t5.8,\n\t\t-46,', '"Sylvaris waterfall",\n\t\t-434,\n\t\t5.8,\n\t\t-446,'),
        ('{ -297, -303 }', '{ -417, -423 }'),
        ('Vector3.new(x, 0.65, 14)', 'Vector3.new(x, 0.65, -386)'),
        ('Vector3.new(-286 + i * 4, 0, -55)', 'Vector3.new(-406 + i * 4, 0, -455)'),
    ]: e = replace(e,old,new)
    for old,new in [
        ('Vector3.new(-218, 0, -48)', 'Vector3.new(-338, 0, -448)'),
        ('Vector3.new(-295, 0, 10)', 'Vector3.new(-415, 0, -390)'),
        ('Vector3.new(-281, 0, -24)', 'Vector3.new(-401, 0, -424)'),
    ]: r = replace(r,old,new)
    s = replace(s, '{ "Sylvaris mine floor support", -232, -204, -72, -24 }', '{ "Sylvaris mine floor support", -352, -324, -472, -424 }')
    s = replace(s, '{ "Sylvaris outdoor return landing", -268, -252, 32, 48 },', '''{ "Sylvaris outdoor return landing", -388, -372, -368, -352 },
		{ "Sylvaris main woodland trail", -388, -372, -508, -352 },
		{ "Sylvaris timber trail", -424, -376, -380, -372 },
		{ "Sylvaris quarry trail", -384, -332, -424, -416 },
		{ "Sylvaris arrival clearing", -400, -360, -388, -352 },''')
    s = replace(s, 'for z = -40, 180 do\n\t\tfor x = -90, 90 do', 'for z = -140, 180 do\n\t\tfor x = -125, 90 do')
    a = replace(a, '{ -232, -204, -72, -24 }', '{ -352, -324, -472, -424 }')
    return dict(zip(PATHS,(w,e,r,s,a,d+DOC)))



FAR_MARK = '[Origins18.2.2]'
# Keep the already planned local X layout; move every local Z coordinate -9600
# from 18.2.1 (a total of -10000 from the original homeland).
SHIFT = -9600
ISLAND = (-504, -284, -10160, -9904)
SITES = [
    ('Sylvaris mine floor support', -352, -324, -472, -424),
    ('Sylvaris outdoor return landing', -388, -372, -368, -352),
    ('Sylvaris main woodland trail', -388, -372, -508, -352),
    ('Sylvaris timber trail', -424, -376, -380, -372),
    ('Sylvaris quarry trail', -384, -332, -424, -416),
    ('Sylvaris arrival clearing', -400, -360, -388, -352),
]

def shift_z_tokens(s, values):
    # Called ONLY on the known woodland sections or explicitly named coordinates.
    return re.sub(r'(?<![\w.])-(?:'+ '|'.join(str(-v) for v in sorted(set(values), key=lambda n: -len(str(n)))) +r')(?![\w.])',
                  lambda m: str(int(m.group()) + SHIFT), s)

def remote_pads():
    # Union the pads on the 4-stud grid and coalesce rows. Avoid overlapping
    # slabs and avoid extending the general SiteGround scanning loop 10k studs.
    cells=set()
    for _,x1,x2,z1,z2 in SITES:
        assert all(v%4==0 for v in (x1,x2,z1,z2))
        for z in range(z1+SHIFT,z2+SHIFT,4):
            for x in range(x1,x2,4): cells.add((x,z))
    rects=[]
    while cells:
        x,z=min(cells,key=lambda p:(p[1],p[0]))
        x2=x+4
        while (x2,z) in cells: x2+=4
        z2=z+4
        while all((u,z2) in cells for u in range(x,x2,4)): z2+=4
        for v in range(z,z2,4):
            for u in range(x,x2,4): cells.remove((u,v))
        rects.append((x,x2,z,z2))
    return rects

FAR_DOC = '''

## Update 18.2.2 — Remote Sylvaris homeland

Sylvaris now occupies its own 220 by 256 stud native-terrain island, centered near (-380, 0, -9972). The entire original homeland is translated by (-120, 0, -10000) studs, including Elf arrival, return gate, mentor, forge, hearth, nature stones, Forest Wraith, quarry, timber, herbs, river and local wildlife. Existing resource IDs and Ancestral Gate travel remain unchanged. Only the destination region is built; no road or terrain strip connects it to Ashen Hollow. Protected ground is graded locally using the existing SiteGround helpers, with no expanded global scan. Test both long-distance teleports in Studio with StreamingEnabled, then gathering and role selection. The old bridge-side homeland is not generated. Other homelands and fortress geometry are unchanged.
'''

def transform(files):
    if any(FAR_MARK in files[p] for p in PATHS) or '## Update 18.2.2' in files[D]:
        raise ValueError('18.2.2 already installed or partially installed; no files changed.')
    if MARK not in files[W]:
        files = transform_near(files)
    w,e,r,s,a,d = (files[p] for p in PATHS)
    # Verify that 18.2.1 source is actually present in all the affected files.
    w = replace(w, 'Elf = Vector3.new(-380, 5, -372)', 'Elf = Vector3.new(-380, 5, -9972)')
    # Change only the known local woodland block, not unrelated positions.
    start = w.index('-- [Origins18.2.1] Sylvaris has its own remote woodland')
    end = w.index('CentralFracture.build(self, World)', start)
    grove=w[start:end]
    for old in (-376,-420,-366,-510):
        if not re.search(r'(?<![\w.])'+str(old)+r'(?![\w.])',grove):
            raise ValueError(f'Missing woodland coordinate {old}')
    w=w[:start]+shift_z_tokens(grove,[-376,-420,-366,-510]).replace(MARK,FAR_MARK)+w[end:]
    w=replace(w,'at.Z >= -540 and at.Z <= -330','at.Z >= -10140 and at.Z <= -9930')
    w=w.replace('[Origins18.2.1] Sylvaris relocation:', '[Origins18.2.2] Sylvaris relocation:')
    for old,new in [
        ('box("Sylvaris river", -434, 0.3, -408,','box("Sylvaris river", -434, 0.3, -10008,'),
        ('box("Waterfall rock", -434, 6, -451,','box("Waterfall rock", -434, 6, -10051,'),
        ('"Sylvaris waterfall",\n\t\t-434,\n\t\t5.8,\n\t\t-446,','"Sylvaris waterfall",\n\t\t-434,\n\t\t5.8,\n\t\t-10046,'),
        ('Vector3.new(x, 0.65, -386)','Vector3.new(x, 0.65, -9986)'),
        ('Vector3.new(-406 + i * 4, 0, -455)','Vector3.new(-406 + i * 4, 0, -10055)'),
    ]: e=replace(e,old,new)
    for old,new in [
        ('Vector3.new(-338, 0, -448)','Vector3.new(-338, 0, -10048)'),
        ('Vector3.new(-415, 0, -390)','Vector3.new(-415, 0, -9990)'),
        ('Vector3.new(-401, 0, -424)','Vector3.new(-401, 0, -10024)'),
    ]: r=replace(r,old,new)
    for name,x1,x2,z1,z2 in SITES:
        # Remove each near-site reserve, including its comma. Whitespace may be formatted.
        s=replace(s, '{ "%s", %d, %d, %d, %d },' % (name,x1,x2,z1,z2), '')
    s=replace(s,'for z = -140, 180 do\n\t\tfor x = -125, 90 do','for z = -40, 180 do\n\t\tfor x = -90, 90 do')
    # Reject a malformed table before writing any source files. The earlier installer
    # inserted a trailing comma without consuming the original row's delimiter.
    site_start = s.index('local sites = {')
    site_end = s.index('-- Union the grid footprints', site_start)
    sites = s[site_start:site_end]
    if re.search(r',\s*,|^\s*,', sites, flags=re.MULTILINE):
        raise ValueError('Invalid SiteGround sites table: orphaned comma; no files changed.')
    # SiteGround's grade calibration runs earlier; the remote island and its
    # pad union are processed once, before the return gates and placement audit.
    pads=['-- [Origins18.2.2] Remote woodland grade and disjoint protected pads.',
          'terrainGrade(-504, -284, -10160, -9904, Enum.Material.Grass)']
    for x1,x2,z1,z2 in remote_pads():
        pads.append(f'level(parent, "Sylvaris remote site support", {x1}, {x2}, {z1}, {z2}, Enum.Material.Ground, dirt, true)')
    pads.append('auditVillageGrade()')
    anchor='\n\tauditVillageGrade()\n'
    if s.count(anchor)!=1: raise ValueError('Missing unique SiteGround audit call')
    s=s.replace(anchor,'\n\t'+'\n\t'.join(pads)+'\n',1)
    a=replace(a,'{ -352, -324, -472, -424 },','')
    a=replace(a,'ground(-492, 68, -552, 352, Enum.Material.Grass)',
              'ground(-492, 68, -552, 352, Enum.Material.Grass)\n\t-- Remote Sylvaris terrain only; no 10,000-stud connecting slab.\n\tground(-504, -284, -10160, -9904, Enum.Material.Grass)')
    # Retain the previous changelog entry as historical context, append the new one.
    if '## Update 18.2.1' not in d: raise ValueError('Missing 18.2.1 documentation anchor')
    return dict(zip(PATHS,(w,e,r,s,a,d+FAR_DOC)))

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
    for p in PATHS:
        print(('Would update: ' if args.dry_run else 'Prepared: ')+str(p))
    def tool(n): return root/'.tools'/(n+('.exe' if sys.platform=='win32' else ''))
    fmt,compile_,lint=map(tool,('stylua','luau-compile','selene'))
    if not all(x.is_file() for x in (fmt,compile_,lint)):
        sys.exit('Missing validation tools; no files changed.')
    if args.dry_run:
        # StyLua parses every transformed source. Compile the temporary files as well.
        # No project files or Git state are touched by this preview.
        with tempfile.TemporaryDirectory(prefix='riftharvest-sylvaris-') as directory:
            for p, src in changed.items():
                if p.suffix != '.luau':
                    continue
                candidate = Path(directory) / p.name
                candidate.write_text(src, encoding='utf-8', newline='\n')
                subprocess.run([str(fmt), str(candidate)], cwd=root, check=True)
                subprocess.run([str(compile_), '--null', str(candidate)], cwd=root, check=True)
        print('PASS: dry-run Luau formatting and compilation; no project files changed.')
        return
    backup=root/'.git'/'riftharvest-patch-backups'/('sylvaris-1822-fixed-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in PATHS:
        (backup/p).parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(p,backup/p)
    try:
        for p,src in changed.items(): p.write_text(src,encoding='utf-8',newline='\n')
        luau=[str(p) for p in PATHS if p.suffix=='.luau']
        for _ in range(2): subprocess.run([str(fmt),*luau],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',*luau],cwd=root,check=True)
        for p in luau: subprocess.run([str(compile_),'--null',p],cwd=root,check=True)
        subprocess.run([str(lint),'src'],cwd=root,check=True)
    except BaseException:
        for p in PATHS: shutil.copy2(backup/p,p)
        print('Installation failed; original files restored.',file=sys.stderr)
        raise
    print('SUCCESS: Sylvaris relocation 18.2.2 installed; backup:',backup)
    print('Run python scripts/check.py and test Elf travel in Studio. No commit or push performed.')

if __name__=='__main__': main()
