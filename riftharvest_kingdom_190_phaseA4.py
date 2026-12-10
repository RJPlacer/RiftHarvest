#!/usr/bin/env python3
"""RiftHarvest 19.0-A4: bounded cemetery vegetation, weathering and route diagnostics."""
from pathlib import Path
import argparse
import datetime
import json
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

BASE = 'b2f74189749d3a8c25c7b5fe7fddbc94d74aa257'
CEM = Path('src/server/LastLightCemetery.luau')
KINGDOM = Path('src/server/FallenKingdomReborn.luau')
CRYPT = Path('src/server/LastLightCrypt.luau')
NEW = Path('src/server/LastLightLandscape.luau')
PROJECT = Path('kingdom-preview.project.json')
DOC = Path('docs/WILDLANDS.md')
MARK = '[Origins19.0-A4]'
LANDSCAPE = '-- [Origins19.0-A4] Grounded, bounded landscape details for the existing cemetery.\nlocal Scenery = require(script.Parent.Scenery)\nlocal Landscape = {}\nlocal origin = Vector3.new(-650, 0, -1065)\nlocal grass = Color3.fromRGB(85, 105, 59)\nlocal fern = Color3.fromRGB(65, 88, 47)\nlocal lichen = Color3.fromRGB(106, 118, 75)\nlocal stone = Color3.fromRGB(112, 114, 107)\nlocal pale = Color3.fromRGB(146, 143, 129)\nlocal dark = Color3.fromRGB(63, 70, 62)\n\nfunction Landscape.build(parent)\n    local details = Instance.new("Folder")\n    details.Name, details.Parent = "Last Light weathered gardens", parent\n    local rng = Random.new(190004)\n    local count, clusters, skipped = 0, 0, 0\n    local function part(name, at, size, tint, material, solid, rotation: CFrame?, shape: Enum.PartType?)\n        local obj = Scenery.part(details, name, size, CFrame.new(origin + at) * (rotation or CFrame.identity), tint, material, solid, shape)\n        if not solid then\n            obj.CastShadow = false\n        end\n        count += 1\n        return obj\n    end\n    local function leaf(name, a, b, width, tint)\n        local delta = b - a\n        local up = if math.abs(delta.Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis\n        local wedge = Instance.new("WedgePart")\n        wedge.Name = name\n        wedge.Size = Vector3.new(width, 0.09, delta.Magnitude)\n        wedge.CFrame = CFrame.lookAt(origin + (a + b) / 2, origin + b, up)\n        wedge.Anchored, wedge.CanCollide, wedge.CanQuery, wedge.CanTouch = true, false, false, false\n        wedge.CastShadow = false\n        wedge.Color, wedge.Material, wedge.Parent = tint, Enum.Material.Grass, details\n        count += 1\n    end\n    local ray = RaycastParams.new()\n    ray.FilterType = Enum.RaycastFilterType.Include\n    ray.FilterDescendantsInstances = { parent }\n    ray.RespectCanCollide = true\n    local overlap = OverlapParams.new()\n    overlap.FilterType = Enum.RaycastFilterType.Include\n    overlap.FilterDescendantsInstances = { parent }\n    local function ground(x, z)\n        local hit = workspace:Raycast(origin + Vector3.new(x, 6, z), Vector3.new(0, -7, 0), ray)\n        if not hit then return nil end\n        if hit.Instance.Name ~= "Raised burial garden" and hit.Instance.Name ~= "Cemetery supported ground" then\n            return nil\n        end\n        return hit.Position.Y - origin.Y\n    end\n    local function vacant(x, y, z, width, height)\n        for _, obj in workspace:GetPartBoundsInBox(CFrame.new(origin + Vector3.new(x, y + height / 2, z)), Vector3.new(width, height, width), overlap) do\n            if obj.CanCollide and obj.Name ~= "Raised burial garden" and obj.Name ~= "Cemetery supported ground" then\n                return false\n            end\n        end\n        return true\n    end\n    local function pocket(x, z, kind)\n        local y = ground(x, z)\n        if not y or not vacant(x, y, z, 3.7, 1.8) then\n            skipped += 1\n            return\n        end\n        clusters += 1\n        -- Small rooted hummocks vary garden elevations, while the original floor supports walking.\n        -- These are cosmetic, not new terrain voxels or additional collision surfaces.\n        local radius = rng:NextNumber(2.1, 3.1)\n        part("Rooted moss hummock", Vector3.new(x, y - 0.12, z), Vector3.new(radius, 0.62, radius * 0.83), grass:Lerp(lichen, rng:NextNumber(0, 0.4)), Enum.Material.Grass, false, nil, Enum.PartType.Ball)\n        local base = Vector3.new(x, y + 0.19, z)\n        for i = 1, 5 do\n            local angle = i * 2.4 + rng:NextNumber(-0.25, 0.25)\n            local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))\n            local a = base + radial * rng:NextNumber(0, 0.35)\n            local b = a + radial * rng:NextNumber(0.4, 0.75) + Vector3.new(0, rng:NextNumber(0.45, 0.95), 0)\n            leaf("Tapered meadow grass", a, b, rng:NextNumber(0.12, 0.23), grass:Lerp(lichen, rng:NextNumber(0, 0.5)))\n        end\n        if kind == 1 then\n            for i = 1, 5 do\n                local a = i * math.pi * 2 / 5 + z * 0.1\n                local radial = Vector3.new(math.cos(a), 0, math.sin(a))\n                local tip = base + radial * 1.02 + Vector3.new(0, 0.63, 0)\n                leaf("Arching fern frond", base, tip, 0.38, fern:Lerp(grass, (i % 3) * 0.17))\n            end\n        elseif kind == 2 then\n            for _ = 1, 3 do\n                local dx, dz = rng:NextNumber(-0.55, 0.55), rng:NextNumber(-0.55, 0.55)\n                local h = rng:NextNumber(0.22, 0.39)\n                local pt = Vector3.new(x + dx, y + 0.14, z + dz)\n                part("Rooted mushroom stem", pt + Vector3.new(0, h / 2, 0), Vector3.new(0.12, h, 0.12), pale, Enum.Material.SmoothPlastic, false)\n                part("Woodland mushroom cap", pt + Vector3.new(0, h, 0), Vector3.new(0.42, 0.21, 0.42), Color3.fromRGB(136, 83, 65), Enum.Material.SmoothPlastic, false, nil, Enum.PartType.Ball)\n            end\n        else\n            for i = 1, 3 do\n                local a = i * 2.4\n                local at = base + Vector3.new(math.cos(a) * 0.48, 0.32, math.sin(a) * 0.48)\n                part("Low leafy groundcover", at, Vector3.new(0.95, 0.8, 0.88), fern:Lerp(lichen, i * 0.12), Enum.Material.LeafyGrass, false, nil, Enum.PartType.Ball)\n            end\n        end\n    end\n    -- Pockets between grave rows, well outside the central and transverse paths.\n    for _, side in { -1, 1 } do\n        for _, z in { -22, 20 } do\n            for i, x in { 22.5, 35.5, 48.5 } do\n                pocket(side * x, z, i)\n            end\n        end\n        -- Outer planting belt between the side aisle (x=54..60) and the boundary (x=70).\n        for i, z in { -42, -18, -9, 15, 24, 48 } do\n            pocket(side * 65.7, z, 1 + i % 3)\n        end\n    end\n    -- Two surviving cemetery yews frame the entrance courts. Rounded foliage sits on\n    -- tapered cylindrical branches; no trunk is allowed in a path or on a grave.\n    local function tree(x, z)\n        local y = ground(x, z)\n        if not y or not vacant(x, y, z, 3.8, 9) then\n            skipped += 1\n            return\n        end\n        local bark = Color3.fromRGB(76, 65, 49)\n        local function branch(name, a, b, diameter, solid)\n            local delta = b - a\n            local up = if math.abs(delta.Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis\n            local cf = CFrame.lookAt((a + b) / 2, b, up).Rotation * CFrame.Angles(0, math.pi / 2, 0)\n            part(name, (a + b) / 2, Vector3.new(delta.Magnitude, diameter, diameter), bark, Enum.Material.Wood, solid, cf, Enum.PartType.Cylinder)\n        end\n        local base = Vector3.new(x, y, z)\n        local fork = base + Vector3.new(math.sign(x) * 0.5, 7.1, -0.35)\n        local crown = fork + Vector3.new(-math.sign(x) * 0.65, 5.8, 0.5)\n        branch("Rooted yew trunk", base - Vector3.new(0, 0.12, 0), fork, 1.55, true)\n        branch("Upper yew trunk", fork, crown, 0.93, false)\n        for i = 1, 5 do\n            local a = i * 2.4 + x * 0.1\n            local direction = Vector3.new(math.cos(a), 0, math.sin(a))\n            branch("Exposed yew root", base + Vector3.new(0, 0.45, 0), base + direction * 2.15, 0.36, false)\n            local start = fork + Vector3.new(0, i * 0.48, 0)\n            local tip = start + direction * (2.8 + i % 2 * 0.85) + Vector3.new(0, 1.9, 0)\n            branch("Tapered yew bough", start, tip, 0.47, false)\n            for j = 1, 2 do\n                local at = tip + direction * ((j - 1) * 0.78) + Vector3.new(0, 0.4 + j * 0.48, 0)\n                part("Irregular yew canopy", at, Vector3.new(4.4 - j * 0.45, 2.6, 3.3), fern:Lerp(lichen, rng:NextNumber(0.05, 0.33)), Enum.Material.LeafyGrass, false, CFrame.Angles(0.12 * j, a, 0), Enum.PartType.Ball)\n            end\n        end\n        part("Yew crown foliage", crown, Vector3.new(4.6, 3.4, 4.1), fern, Enum.Material.LeafyGrass, false, nil, Enum.PartType.Ball)\n    end\n    for _, side in { -1, 1 } do tree(side * 59, 56) end\n    -- Staggered flagstone faces above the existing walkable road; no new colliders.\n    -- Two alternate row layouts, with joints kept inside x=-3.8..3.8.\n    for row = 0, 30 do\n        local z = -56.5 + row * 4\n        local edges = if row % 2 == 0 then { -3.8, -1.28, 1.25, 3.8 } else { -3.8, -2.52, 0, 2.52, 3.8 }\n        for j = 1, #edges - 1 do\n            local x1, x2 = edges[j], edges[j + 1]\n            part("Individual worn flagstone face", Vector3.new((x1 + x2) / 2, 0.81, z), Vector3.new(x2 - x1 - 0.1, 0.045, 3.87), stone:Lerp(pale, rng:NextNumber(0.03, 0.43)), Enum.Material.Slate, false)\n        end\n        if row % 4 == 2 then\n            part("Moss in recessed paving joint", Vector3.new(if row % 2 == 0 then -1.28 else 0, 0.835, z + 1.65), Vector3.new(0.11, 0.018, 0.57), lichen, Enum.Material.Grass, false)\n        end\n    end\n    -- Weathering is attached to actual outer side-wall faces of the two mausoleums.\n    -- The wall centers are +/-30 +/-8.2, width 1.6: outside faces are at +/-39.\n    for _, side in { -1, 1 } do\n        local x = side * 39.025\n        for i = 1, 5 do\n            local z = -61 + i * 1.95\n            part("Damp masonry discoloration", Vector3.new(x, 1.55 + i % 3 * 0.26, z), Vector3.new(0.065, 0.52 + i % 3 * 0.19, 0.7 + i % 2 * 0.35), dark:Lerp(lichen, i * 0.075), Enum.Material.Limestone, false, nil, Enum.PartType.Ball)\n        end\n        -- A short branching fracture follows the wall surface, not the doorway.\n        local points = { Vector3.new(x, 7.5, -59.1), Vector3.new(x, 6.7, -58.6), Vector3.new(x, 5.9, -59.0), Vector3.new(x, 4.9, -58.45), Vector3.new(x, 4.3, -58.7) }\n        for j = 1, #points - 1 do\n            local a, b = points[j], points[j + 1]\n            local line = Scenery.part(details, "Weathered stone fracture", Vector3.new(0.05, 0.075, (b - a).Magnitude + 0.04), CFrame.lookAt(origin + (a + b) / 2, origin + b), dark, Enum.Material.Slate, false)\n            line.CastShadow = false\n            count += 1\n        end\n        for i = 1, 6 do\n            local y = 9.0 - i * 0.68\n            local z = -62 + math.sin(i * 0.75) * 0.65\n            part("Trailing ivy on shaded masonry", Vector3.new(x + side * 0.07, y, z), Vector3.new(0.24, 0.72, 0.58), fern:Lerp(lichen, (i % 3) * 0.14), Enum.Material.LeafyGrass, false, nil, Enum.PartType.Ball)\n        end\n    end\n    details:SetAttribute("LandscapeDetailParts", count)\n    details:SetAttribute("PlantingClusters", clusters)\n    details:SetAttribute("SkippedPlantingPockets", skipped)\n    parent:SetAttribute("LandscapeRevision", "19.0-A4")\n    print(string.format("[Origins19.0-A4] planted=%d skipped=%d detailParts=%d", clusters, skipped, count))\nend\n\n-- Studio audit includes the actual crypt after it is built; never changes gameplay.\nfunction Landscape.audit(parent)\n    if not game:GetService("RunService"):IsStudio() then return end\n    local ray = RaycastParams.new()\n    ray.FilterType = Enum.RaycastFilterType.Include\n    local worldRoot = parent.Parent or parent\n    ray.FilterDescendantsInstances = { worldRoot, workspace.Terrain }\n    ray.RespectCanCollide = true\n    local overlap = OverlapParams.new()\n    overlap.FilterType = Enum.RaycastFilterType.Include\n    overlap.FilterDescendantsInstances = { worldRoot }\n    local samples, issues = 0, 0\n    local function probe(x, y, z, depth)\n        samples += 1\n        local at = origin + Vector3.new(x, y, z)\n        local hit = workspace:Raycast(at + Vector3.new(0, 0.3, 0), Vector3.new(0, -0.65, 0), ray)\n        local clear = hit ~= nil and math.abs(hit.Position.Y - at.Y) < 0.18\n        for _, obj in workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, 3.2, 0)), Vector3.new(2.4, 5.7, depth), overlap) do\n            if obj.CanCollide then clear = false; break end\n        end\n        local overhead = workspace:Raycast(at + Vector3.new(0, 0.4, 0), Vector3.new(0, 5.6, 0), ray)\n        if overhead then clear = false end\n        if not clear then\n            issues += 1\n            if issues <= 10 then warn("[Origins19.0-A4] Route obstruction", at) end\n        end\n    end\n    for z = 64, -74, -2 do probe(0, 0.78, z, 0.65) end\n    for i = 1, 28 do probe(0, 0.78 - 14.78 * i / 28, -76 - (i - 0.5), 0.4) end\n    for z = -108, -140, -4 do probe(0, -14, z, 0.65) end\n    parent:SetAttribute("A4RouteSamples", samples)\n    parent:SetAttribute("A4RouteIssues", issues)\n    print(string.format("[Origins19.0-A4] Cemetery and crypt route samples clear: %d/%d; manual playtest required", samples - issues, samples))\nend\nreturn Landscape\n'
DOC_TEXT = '''\n\n## 19.0 Phase A4 — Last Light weathered gardens\n\n[Origins19.0-A4] Adds bounded, ray-grounded planting pockets between existing grave rows and in the perimeter belt, with low moss hummocks, grass blades, ferns, mushrooms, leafy groundcover and two candidate surviving yews. The existing burial courts remain the collision surface; this pass does not sculpt native terrain or replace A2 meshes. Adds staggered flagstone faces to the central path and damp stains, ivy and fracture seams attached to mausoleum exterior masonry. Keeps the rear crypt opening and A3 stairs unchanged. Final Studio-only route diagnostics sample the cemetery and crypt after the full preview finishes generation, using floor rays, headroom rays and a clearance box. These are diagnostic probes, not a player traversal or mobile benchmark. No production gameplay or region relocation changes.\n'''


def run(root, *args):
    print('>', ' '.join(map(str, args)), flush=True)
    subprocess.run([str(x) for x in args], cwd=root, check=True)


def normalize(data):
    return data.decode('utf-8').replace('\r\n', '\n')


def once(source, old, new):
    n = source.count(old)
    if n != 1:
        raise RuntimeError(f'Expected exactly one anchor, found {n}: {old!r}')
    return source.replace(old, new, 1)


def rewrite_cemetery(source):
    if MARK in source or 'LastLightLandscape' in source:
        raise RuntimeError('A4 already present or incompatible cemetery source')
    for anchor in ('CemeteryRevision", "19.0-A2"', 'CryptRevision", "19.0-A3"',
                   'boundary(-70, -66, -7, -66)', 'boundary(7, -66, 70, -66)'):
        if anchor not in source:
            raise RuntimeError(f'A2/A3 prerequisite missing: {anchor}')
    source = once(source, 'local Crypt = require(script.Parent.LastLightCrypt)',
                  'local Crypt = require(script.Parent.LastLightCrypt)\nlocal Landscape = require(script.Parent.LastLightLandscape)')
    source = once(source, '\tCrypt.build(parent)\n', '\tCrypt.build(parent)\n\tLandscape.build(parent)\n')
    return source


def rewrite_kingdom(source):
    if MARK in source or 'LastLightLandscape' in source:
        raise RuntimeError('A4 already present or incompatible kingdom source')
    source = once(source, 'local Cemetery = require(script.Parent.LastLightCemetery)',
                  'local Cemetery = require(script.Parent.LastLightCemetery)\nlocal CemeteryLandscape = require(script.Parent.LastLightLandscape)')
    source = once(source, 'root:SetAttribute("DevelopmentStage", "19.0-A1 cemetery and wall access preview")',
                  'root:SetAttribute("DevelopmentStage", "19.0-A4 cemetery landscape preview")')
    source = once(source, '\troot:SetAttribute("ResidentialCount", n)',
                  '\t-- [Origins19.0-A4] Audit only after all geometry and inspection markers exist.\n\tlocal cemeteryRoot = root:FindFirstChild("Last Light Cemetery")\n\tif cemeteryRoot then\n\t\tCemeteryLandscape.audit(cemeteryRoot)\n\tend\n\troot:SetAttribute("ResidentialCount", n)')
    return source


def write(root, updates):
    for path, data in updates.items():
        target = root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)


def baseline_check(root, path):
    baseline = subprocess.check_output(['git', 'show', f'{BASE}:{path.as_posix()}'], cwd=root)
    current = (root / path).read_bytes()
    if normalize(baseline) != normalize(current):
        raise RuntimeError(f'{path} differs from the verified A2-A3 baseline. Preserve your edits and rebase this patch; no files changed.')
    return current


def script_paths(value):
    if isinstance(value, dict):
        path = value.get('$path')
        if isinstance(path, str) and path.endswith('.luau'):
            yield path
        for item in value.values():
            yield from script_paths(item)


def preview_build(root, tools, project, output):
    (root / output).parent.mkdir(parents=True, exist_ok=True)
    run(root, tools / 'rojo.exe', 'build', PROJECT, '-o', output)
    embedded = [(x.text or '').strip() for x in ET.parse(root / output).findall('.//*[@name="Source"]')]
    paths = list(script_paths(project['tree']))
    if len(paths) != len(embedded):
        raise RuntimeError(f'Preview source count mismatch: {len(paths)} mappings, {len(embedded)} embedded')
    for path in paths:
        if (root / path).read_text(encoding='utf-8').strip() not in embedded:
            raise RuntimeError(f'Missing embedded source: {path}')
    print('PASS: all preview scripts embedded exactly.')


def self_test():
    # Pure layout checks; not Roblox physics, asset or rendering tests.
    pockets = [(s*x, z) for s in (-1, 1) for z in (-22, 20) for x in (22.5, 35.5, 48.5)]
    pockets += [(s*65.7, z) for s in (-1, 1) for z in (-42, -18, -9, 15, 24, 48)]
    assert len(pockets) == 24
    for x, z in pockets:
        assert abs(x) - 1.85 > 5 and abs(x) + 1.85 < 70
        assert -64 < z - 1.85 and z + 1.85 < 64
        if abs(x) < 54:
            assert abs(x) + 1.85 < 54
            assert -40 < z - 1.85 < z + 1.85 < -4 or 3 < z - 1.85 < z + 1.85 < 37
        else:
            assert abs(x) - 1.85 > 60
    for row in range(31):
        z = -56.5 + row*4
        assert -61 < z - 3.87/2 < z + 3.87/2 < 68
        edges = [-3.8, -1.28, 1.25, 3.8] if row % 2 == 0 else [-3.8, -2.52, 0, 2.52, 3.8]
        assert all(b-a > 0.1 for a,b in zip(edges, edges[1:]))
    assert 0 < 14.78/28 < 0.6
    assert abs(0.78 - 14.78 + 14) < 1e-8
    assert -1065 - 144 > -1230 + 14
    c = '''local Crypt = require(script.Parent.LastLightCrypt)
\tboundary(-70, -66, -7, -66)
\tboundary(7, -66, 70, -66)
\tparent:SetAttribute("CemeteryRevision", "19.0-A2")
\tCrypt.build(parent)
\tparent:SetAttribute("CryptRevision", "19.0-A3")'''
    assert 'Crypt.build(parent)\n\tLandscape.build(parent)' in rewrite_cemetery(c)
    k = '''local Cemetery = require(script.Parent.LastLightCemetery)
\troot:SetAttribute("DevelopmentStage", "19.0-A1 cemetery and wall access preview")
\troot:SetAttribute("ResidentialCount", n)'''
    assert 'CemeteryLandscape.audit(cemeteryRoot)' in rewrite_kingdom(k)
    for f, value in [(rewrite_cemetery, c), (rewrite_kingdom, k)]:
        try:
            f(f(value))
        except RuntimeError:
            pass
        else:
            raise AssertionError('duplicate patch was not rejected')
    print('PASS: 24 reserved planting locations, flagstone bounds, inherited staircase math, patch anchor fixtures and duplicate prevention.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true')
    parser.add_argument('--self-test', action='store_true')
    args = parser.parse_args()
    self_test()
    if args.self_test:
        return
    root = Path.cwd().resolve()
    tools = root / '.tools'
    run(root, 'git', 'merge-base', '--is-ancestor', BASE, 'HEAD')
    if (root / NEW).exists():
        raise RuntimeError(f'{NEW} already exists; no overwrite')
    originals = {p: baseline_check(root, p) for p in (CEM, KINGDOM, PROJECT)}
    baseline_check(root, CRYPT)
    originals[DOC] = (root / DOC).read_bytes()
    if MARK.encode() in originals[DOC] or b'[Origins19.0-A3]' not in originals[DOC]:
        raise RuntimeError('Missing A3 documentation or A4 already installed')
    project = json.loads(originals[PROJECT])
    mapping = project['tree']['ServerScriptService']['KingdomPreview']
    for name, path in [('LastLightCemetery', CEM), ('LastLightCrypt', CRYPT), ('FallenKingdomReborn', KINGDOM)]:
        if mapping.get(name, {}).get('$path') != path.as_posix():
            raise RuntimeError(f'Unexpected preview mapping: {name}')
    client = project['tree']['StarterPlayer']['StarterPlayerScripts']
    for name, path in [('CemeteryArt', 'preview/kingdom-art/CemeteryArt.client.luau'), ('CemeteryMeshData', 'preview/kingdom-art/CemeteryMeshData.luau')]:
        if client.get(name, {}).get('$path') != path or not (root / path).is_file():
            raise RuntimeError(f'A2 client mapping missing: {name}')
    if 'LastLightLandscape' in mapping:
        raise RuntimeError('A4 mapping already exists')
    mapping['LastLightLandscape'] = {'$path': NEW.as_posix()}
    updates = {
        CEM: rewrite_cemetery(normalize(originals[CEM])).encode('utf-8'),
        KINGDOM: rewrite_kingdom(normalize(originals[KINGDOM])).encode('utf-8'),
        NEW: LANDSCAPE.encode('utf-8'),
        PROJECT: (json.dumps(project, indent=2) + '\n').encode('utf-8'),
        DOC: originals[DOC] + DOC_TEXT.encode('utf-8'),
    }
    for p in updates:
        print('Would update:' if args.dry_run else 'Prepared:', p)
    for name in ('stylua.exe', 'selene.exe', 'luau-compile.exe', 'rojo.exe'):
        if not (tools / name).is_file():
            raise RuntimeError(f'Missing local tool: {tools / name}')
    with tempfile.TemporaryDirectory(prefix='rift-a4-') as td:
        tmp = Path(td)
        for d in ('src', 'tests', 'preview'):
            shutil.copytree(root / d, tmp / d)
        for f in root.iterdir():
            if f.is_file() and (f.suffix in ('.toml', '.yaml', '.yml', '.json') or f.name == '.luaurc'):
                shutil.copy2(f, tmp / f.name)
        write(tmp, updates)
        run(tmp, tools / 'stylua.exe', CEM, KINGDOM, NEW)
        run(tmp, tools / 'stylua.exe', '--check', 'src', 'tests', 'preview/kingdom', 'preview/kingdom-art')
        for folder in ('src', 'preview/kingdom', 'preview/kingdom-art'):
            run(tmp, tools / 'selene.exe', folder)
        for p in (CEM, KINGDOM, NEW):
            run(tmp, tools / 'luau-compile.exe', '--null', p)
        preview_build(tmp, tools, project, Path('build/preview.rbxlx'))
        formatted = {p: (tmp / p).read_bytes() for p in updates}
    if args.dry_run:
        print('PASS: isolated formatting, lint, changed-module compilation and preview embedding. No project source modified. Full project checks run during installation.')
        return
    if any((root / p).read_bytes() != b for p, b in originals.items()) or (root / NEW).exists():
        raise RuntimeError('Source changed during validation; installation aborted')
    backup = root / '.git/riftharvest-patch-backups' / ('190-A4-' + datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    backup.mkdir(parents=True, exist_ok=False)
    write(backup, originals)
    try:
        write(root, formatted)
        for path, data in formatted.items():
            if (root / path).read_bytes() != data:
                raise RuntimeError(f'Installed bytes differ: {path}')
        run(root, sys.executable, 'scripts/check.py')
        preview_build(root, tools, project, Path('build/RiftHarvest-Kingdom190-PhaseA4.rbxlx'))
    except BaseException:
        write(root, originals)
        (root / NEW).unlink(missing_ok=True)
        print('Installation failed; original source restored. Generated artifacts may need rebuilding.', file=sys.stderr)
        raise
    print('SUCCESS: Phase A4 installed. Studio traversal, rendering and visual acceptance remain pending. Backup:', backup)


if __name__ == '__main__':
    main()
