#!/usr/bin/env python3
"""RiftHarvest Phase A5: cemetery access correction and visual acceptance instrumentation."""
from pathlib import Path
import argparse, datetime, json, shutil, subprocess, sys, tempfile
import xml.etree.ElementTree as ET

LAND = Path('src/server/LastLightLandscape.luau')
KING = Path('src/server/FallenKingdomReborn.luau')
CLIENT = Path('preview/kingdom-art/CemeteryArt.client.luau')
CEM = Path('src/server/LastLightCemetery.luau')
CRYPT = Path('src/server/LastLightCrypt.luau')
PROJECT = Path('kingdom-preview.project.json')
DOC = Path('docs/WILDLANDS.md')
BASE = 'b2f74189749d3a8c25c7b5fe7fddbc94d74aa257'
MARK = '[Origins19.0-A5]'
OUT = Path('build/RiftHarvest-Kingdom190-PhaseA5.rbxlx')

FINISH = '''-- [Origins19.0-A5] Connect the 0.78-stud cemetery path to the 1.4-stud royal road.
-- The road begins at local Z=68. Keep the step within the last 1.2 studs of the path.
function Landscape.finish(parent)
    local root = parent.Parent or parent
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { root, workspace.Terrain }
    params.RespectCanCollide = true
    local function surface(x, z)
        return workspace:Raycast(origin + Vector3.new(x, 5, z), Vector3.new(0, -6, 0), params)
    end
    local inside = surface(0, 65.8)
    local outside = surface(0, 69)
    if inside and outside and math.abs(inside.Position.Y - 0.78) < 0.12 and math.abs(outside.Position.Y - 1.4) < 0.12 then
        local top = (inside.Position.Y + outside.Position.Y) / 2
        local bottom = inside.Position.Y - 0.02
        local step = Scenery.part(parent, "Cemetery road transition step", Vector3.new(10, top - bottom, 1.2), CFrame.new(origin + Vector3.new(0, (top + bottom) / 2, 67.4)), stone, Enum.Material.Cobblestone, true)
        step:SetAttribute("A5Transition", true)
        parent:SetAttribute("A5EntranceTransition", true)
    else
        parent:SetAttribute("A5EntranceTransition", false)
        warn("[Origins19.0-A5] Entrance grades differ from expected path/road; no step added")
    end
    -- Check the actual player route through both the entrance and rear crypt approach.
    -- The floor ray checks walkable elevation; the overhead ray checks centerline headroom.
    -- A4 continues to check the full path and stair clearance boxes.
    local samples, issues = 0, 0
    local function probe(x, z, expected)
        samples += 1
        local hit = surface(x, z)
        local clear = hit ~= nil and math.abs(hit.Position.Y - expected) < 0.18
        if clear and hit then
            local overhead = workspace:Raycast(hit.Position + Vector3.new(0, 0.15, 0), Vector3.new(0, 5.6, 0), params)
            clear = overhead == nil
        end
        if not clear then
            issues += 1
            warn("[Origins19.0-A5] Entrance or approach needs inspection", origin + Vector3.new(x, expected, z))
        end
    end
    for _, x in { -3, 0, 3 } do
        probe(x, 65.8, 0.78)
        probe(x, 67.4, 1.09)
        probe(x, 69, 1.4)
        probe(x, -63, 0.78)
        probe(x, -70, 0.78)
    end
    parent:SetAttribute("A5ApproachSamples", samples)
    parent:SetAttribute("A5ApproachIssues", issues)
    print(string.format("[Origins19.0-A5] Entrance/rear approach clear: %d/%d (static probes only)", samples - issues, samples))
end

'''
REPORT = '''-- [Origins19.0-A5] Report currently streamed models, not the whole server population.
local reportQueued = false
local function report()
    if reportQueued then
        return
    end
    reportQueued = true
    task.delay(2, function()
        reportQueued = false
        local visible, mesh, fallback = 0, 0, 0
        for _, model in CollectionService:GetTagged(tag) do
            if model:IsA("Model") and model:IsDescendantOf(workspace) then
                visible += 1
                local visual = live[model]
                if visual and visual.Parent == model then
                    mesh += 1
                else
                    fallback += 1
                end
            end
        end
        print(string.format("[Origins19.0-A5] Streamed cemetery models: %d | custom meshes: %d | native fallback: %d", visible, mesh, fallback))
    end)
end
'''
DOC_TEXT = '''\n\n## 19.0 Phase A5 — Cemetery approach and visual acceptance preparation\n\n[Origins19.0-A5] Adds a supported transition step only when the actual cemetery path and adjoining royal road match their expected grades (0.78 and 1.4 studs). Adds 15 static entrance/rear-approach probes; retains all A4 full-route diagnostics. Prevents duplicate client mesh attachment after a streaming wait and reports counts of currently streamed custom meshes versus native fallback. No new asset ID, world relocation, publishing or gameplay changes. Actual screenshots, manual traversal, mesh rendering and desktop/mobile performance acceptance remain outstanding.\n'''

def run(root, *args):
    print('>', ' '.join(map(str,args)), flush=True)
    subprocess.run([str(a) for a in args], cwd=root, check=True)

def once(s, old, new):
    if s.count(old) != 1:
        raise RuntimeError(f'Expected one source anchor: {old!r}; found {s.count(old)}')
    return s.replace(old, new, 1)

def read(data):
    return data.decode('utf-8').replace('\r\n','\n')

def patch_land(s):
    if MARK in s or 'function Landscape.audit(parent)' not in s or '[Origins19.0-A4]' not in s:
        raise RuntimeError('A4 landscape prerequisite missing or A5 already present')
    return once(s, 'function Landscape.audit(parent)', FINISH+'function Landscape.audit(parent)')

def patch_king(s):
    if MARK in s or '19.0-A4 cemetery landscape preview' not in s:
        raise RuntimeError('A4 kingdom prerequisite missing or A5 already present')
    s = once(s,'19.0-A4 cemetery landscape preview','19.0-A5 cemetery acceptance preparation')
    return once(s,'\t\tCemeteryLandscape.audit(cemeteryRoot)', '\t\t-- [Origins19.0-A5] Finish the entrance only after royal roads exist.\n\t\tCemeteryLandscape.finish(cemeteryRoot)\n\t\tCemeteryLandscape.audit(cemeteryRoot)')

def patch_client(s):
    if MARK in s:
        raise RuntimeError('A5 client already present')
    s=once(s, 'local function attach(model)', REPORT+'local function attach(model)')
    # WaitForChild may yield; another attachment can complete before this one resumes.
    s=once(s,'local name = model:GetAttribute("CemeteryMeshKind")','if live[model] or not model:IsDescendantOf(workspace) or not CollectionService:HasTag(model, tag) then\n\t\treturn\n\tend\n\tlocal name = model:GetAttribute("CemeteryMeshKind")')
    s=once(s,'task.defer(attach, model)','task.defer(function()\n\t\tattach(model)\n\t\treport()\n\tend)')
    s=once(s,'CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)\n','CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)\n\treport()\n')
    s=once(s,'for _, model in CollectionService:GetTagged(tag) do\n\tattach(model)\nend','for _, model in CollectionService:GetTagged(tag) do\n\tattach(model)\nend\nreport()')
    return s

def write(root, values):
    for p, data in values.items():
        dest=root/p;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)

def script_paths(value):
    if isinstance(value,dict):
        p=value.get('$path')
        if isinstance(p,str) and p.endswith('.luau'):yield p
        for item in value.values():yield from script_paths(item)

def build(root, tools, project, out):
    (root/out).parent.mkdir(parents=True,exist_ok=True)
    run(root,tools/'rojo.exe','build',PROJECT,'-o',out)
    embedded=[(x.text or '').strip() for x in ET.parse(root/out).findall('.//*[@name="Source"]')]
    paths=list(script_paths(project['tree']))
    assert len(paths)==len(embedded), 'Preview source count mismatch'
    for p in paths:
        assert (root/p).read_text(encoding='utf-8').strip() in embedded, f'Missing source: {p}'
    print('PASS: preview embedded sources match.')

def self_test():
    assert abs((.78+1.4)/2-1.09)<1e-8
    assert abs(67.4+1.2/2-68)<1e-8
    assert 0<1.09-.78<.6 and 0<1.4-1.09<.6
    assert 65.8<67.4-.6 and 69>68
    assert len([(x,z) for x in (-3,0,3) for z in (65.8,67.4,69,-63,-70)])==15
    assert 'Landscape.finish' in patch_land('[Origins19.0-A4]\nfunction Landscape.audit(parent)')
    assert 'CemeteryLandscape.finish' in patch_king('19.0-A4 cemetery landscape preview\n\t\tCemeteryLandscape.audit(cemeteryRoot)')
    fixture='local function attach(model)\nlocal name = model:GetAttribute("CemeteryMeshKind")\ntask.defer(attach, model)\nCollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)\nfor _, model in CollectionService:GetTagged(tag) do\n\tattach(model)\nend'
    patched=patch_client(fixture)
    assert MARK in patched and 'CollectionService:HasTag' in patched
    try:patch_client(patched)
    except RuntimeError:pass
    else:raise AssertionError('duplicate patch accepted')
    print('PASS: transition dimensions, approach sample count, patch anchors and duplicate prevention.')

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run',action='store_true');parser.add_argument('--self-test',action='store_true')
    args=parser.parse_args();self_test()
    if args.self_test:return
    root=Path.cwd().resolve();tools=root/'.tools'
    run(root,'git','merge-base','--is-ancestor',BASE,'HEAD')
    for name in ('stylua.exe','selene.exe','luau-compile.exe','rojo.exe'):
        if not (tools/name).is_file():raise RuntimeError(f'Missing tool: {tools/name}')
    for p in (LAND,KING,CLIENT,CEM,CRYPT,PROJECT,DOC):
        if not (root/p).is_file():raise RuntimeError(f'Missing prerequisite: {p}')
    originals={p:(root/p).read_bytes() for p in (LAND,KING,CLIENT,DOC)}
    if '[Origins19.0-A4]' not in read(originals[DOC]) or MARK in read(originals[DOC]):raise RuntimeError('A4 documentation missing or A5 installed')
    if 'Landscape.build(parent)' not in (root/CEM).read_text(encoding='utf-8'):raise RuntimeError('A4 cemetery hook missing')
    project=json.loads((root/PROJECT).read_bytes())
    paths=set(script_paths(project['tree']))
    if not all(p.as_posix() in paths for p in (LAND,KING,CLIENT,CEM,CRYPT)):raise RuntimeError('Preview mappings incomplete')
    updates={LAND:patch_land(read(originals[LAND])).encode(),KING:patch_king(read(originals[KING])).encode(),CLIENT:patch_client(read(originals[CLIENT])).encode(),DOC:originals[DOC]+DOC_TEXT.encode()}
    for p in updates:print('Would update:' if args.dry_run else 'Prepared:',p)
    with tempfile.TemporaryDirectory(prefix='rift-a5-') as td:
        tmp=Path(td)
        for d in ('src','tests','preview'):shutil.copytree(root/d,tmp/d)
        for f in root.iterdir():
            if f.is_file() and (f.suffix in ('.toml','.yaml','.yml','.json') or f.name=='.luaurc'):shutil.copy2(f,tmp/f.name)
        write(tmp,updates)
        run(tmp,tools/'stylua.exe',LAND,KING,CLIENT)
        run(tmp,tools/'stylua.exe','--check','src','tests','preview/kingdom','preview/kingdom-art')
        for folder in ('src','preview/kingdom','preview/kingdom-art'):run(tmp,tools/'selene.exe',folder)
        for p in (LAND,KING,CLIENT):run(tmp,tools/'luau-compile.exe','--null',p)
        build(tmp,tools,project,Path('build/preview.rbxlx'))
        formatted={p:(tmp/p).read_bytes() for p in updates}
    if args.dry_run:
        print('PASS: dry-run validation; source unchanged.');return
    if any((root/p).read_bytes()!=b for p,b in originals.items()):raise RuntimeError('Source changed during validation; aborted')
    backup=root/'.git/riftharvest-patch-backups'/('190-A5-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    backup.mkdir(parents=True,exist_ok=False);write(backup,originals)
    try:
        write(root,formatted)
        run(root,sys.executable,'scripts/check.py')
        build(root,tools,project,OUT)
    except BaseException:
        write(root,originals)
        print('Installation failed; original source restored. Rebuild generated outputs if needed.',file=sys.stderr);raise
    print('SUCCESS: A5 installed. Visual acceptance still requires Studio playtest. Backup:',backup)

if __name__=='__main__':main()
