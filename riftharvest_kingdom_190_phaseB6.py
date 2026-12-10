"""Install RiftHarvest B6 as a separate, additive ruin comparison workshop."""
from pathlib import Path
import argparse
import os
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET

PAYLOAD = {'src/server/RuinKit.luau': '-- B6: damage an existing B5.1 residence, not an unrelated ruin shell.\n-- +Z is the front. Local damage is tied to a failed front roof bay over the right room.\nlocal Kit = {}\nlocal soil = Color3.fromRGB(83, 79, 61)\nlocal moss = Color3.fromRGB(76, 91, 51)\nlocal oak = Color3.fromRGB(91, 72, 52)\nlocal clay = Color3.fromRGB(116, 75, 54)\nlocal function part(parent, name, cf, size, tint, material)\n\tlocal p = Instance.new("Part")\n\tp.Name, p.CFrame, p.Size = name, cf, size\n\tp.Color, p.Material = tint, material\n\tp.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false\n\tp.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth\n\tp.Parent = parent\n\treturn p\nend\n-- In front-slope coordinates, each strip has a different upslope/downhill fracture edge.\nlocal cuts = {{8, 10.5, 5, 9.4}, {10.5, 13.4, 4.2, 10.8}, {13.4, 15.5, 5.4, 9.5}}\nlocal function overlap(a, b, c, d)\n\treturn math.min(b, d) - math.max(a, c) > 0.001\nend\nlocal function piece(p, parent, slope, a, b, c, d, normal)\n\tif b - a <= 0.001 or d - c <= 0.001 then return end\n\tlocal q = p:Clone()\n\tq.Size = Vector3.new(b - a, p.Size.Y, d - c)\n\tq.CFrame = slope * CFrame.new((a + b) / 2, normal, (c + d) / 2)\n\tq.Name = "Surviving " .. p.Name\n\tq.Parent = parent\nend\nlocal function split(p, slope)\n\tlocal v = slope:PointToObjectSpace(p.Position)\n\tlocal x0, x1 = v.X - p.Size.X / 2, v.X + p.Size.X / 2\n\tlocal d0, d1 = v.Z - p.Size.Z / 2, v.Z + p.Size.Z / 2\n\tlocal cursor = x0\n\tfor _, band in cuts do\n\t\tlocal a, b = math.max(x0, band[1]), math.min(x1, band[2])\n\t\tif b > a then\n\t\t\tpiece(p, p.Parent, slope, cursor, a, d0, d1, v.Y)\n\t\t\tpiece(p, p.Parent, slope, a, b, d0, math.min(d1, band[3]), v.Y)\n\t\t\tpiece(p, p.Parent, slope, a, b, math.max(d0, band[4]), d1, v.Y)\n\t\t\tcursor = b\n\t\tend\n\tend\n\tpiece(p, p.Parent, slope, cursor, x1, d0, d1, v.Y)\n\tp:Destroy()\nend\nfunction Kit.abandon(house, frame, seed)\n\tassert(house:GetAttribute("TimberRevision") == "19.0-B5.1", "B6 requires the accepted B5.1 residence")\n\tassert(not house:GetAttribute("RuinRevision"), "Already damaged")\n\tlocal roof = assert(house:FindFirstChild("B4 medieval gable roof / clay"), "B5.1 roof not found")\n\tlocal hearth = assert(house:FindFirstChild("Connected rear hall fireplace and chimney"), "Hearth not found")\n\tlocal slope = frame * CFrame.new(0, 29.7, -1.7) * CFrame.Angles(math.pi / 4, 0, 0)\n\tlocal removed, splitCount = 0, 0\n\tfor _, p in roof:GetChildren() do\n\t\tif p:IsA("BasePart") then\n\t\t\tlocal v = slope:PointToObjectSpace(p.Position)\n\t\t\t-- Only the front slope has parallel local axes. The rear roof is never modified.\n\t\t\tif p.CFrame.LookVector:Dot(slope.LookVector) > 0.999 then\n\t\t\t\tlocal x0, x1 = v.X - p.Size.X / 2, v.X + p.Size.X / 2\n\t\t\t\tlocal d0, d1 = v.Z - p.Size.Z / 2, v.Z + p.Size.Z / 2\n\t\t\t\tlocal hits = false\n\t\t\t\tfor _, b in cuts do\n\t\t\t\t\tif overlap(x0, x1, b[1], b[2]) and overlap(d0, d1, b[3], b[4]) then hits = true end\n\t\t\t\tend\n\t\t\t\tif hits then\n\t\t\t\t\tif p.Name == "Overlapping roof shingle" then\n\t\t\t\t\t\tp:Destroy()\n\t\t\t\t\t\tremoved += 1\n\t\t\t\t\telseif p.Name == "Continuous structural roof deck" or p.Name == "Exposed oak rafter" then\n\t\t\t\t\t\tsplit(p, slope)\n\t\t\t\t\t\tsplitCount += 1\n\t\t\t\t\tend\n\t\t\t\tend\n\t\t\tend\n\t\tend\n\tend\n\tassert(removed > 0 and splitCount >= 2, "Expected roof failure zone not generated")\n\tlocal tiles = roof:GetAttribute("RoofTileCount")\n\tif type(tiles) == "number" then\n\t\troof:SetAttribute("RoofTileCount", tiles - removed)\n\t\thouse:SetAttribute("RoofTileCount", tiles - removed)\n\tend\n\t-- No invisible collision slab remains over the hole. Verify a line normal to each strip.\n\tlocal roofParams = RaycastParams.new()\n\troofParams.FilterType = Enum.RaycastFilterType.Include\n\troofParams.FilterDescendantsInstances = {roof}\n\troofParams.RespectCanCollide = true\n\tlocal blocked = 0\n\tfor _, b in cuts do\n\t\tlocal origin = slope:PointToWorldSpace(Vector3.new((b[1] + b[2]) / 2, 2, (b[3] + b[4]) / 2))\n\t\tif workspace:Raycast(origin, -slope.UpVector * 4, roofParams) then blocked += 1 end\n\tend\n\t-- Shut down the abandoned hearth; leave the working entrance intact for exploration.\n\tfor _, object in hearth:GetDescendants() do\n\t\tif object:IsA("Fire") or object:IsA("Smoke") or object:IsA("PointLight") or object:IsA("ProximityPrompt") then\n\t\t\tobject.Enabled = false\n\t\tend\n\tend\n\thearth:SetAttribute("Lit", false)\n\thearth:SetAttribute("Abandoned", true)\n\tlocal rng = Random.new(seed)\n\tfor _, p in house:GetDescendants() do\n\t\tif p:IsA("BasePart") and p.Transparency < 1 then\n\t\t\tlocal v = frame:PointToObjectSpace(p.Position)\n\t\t\tif p.Name == "Lime plaster infill" or p.Name == "Gable plaster infill" then\n\t\t\t\tlocal fade = if v.X > 6 then 0.36 else 0.17\n\t\t\t\tp.Color = p.Color:Lerp(soil, fade + rng:NextNumber(0, 0.12))\n\t\t\telseif p.Material == Enum.Material.Wood or p.Material == Enum.Material.WoodPlanks then\n\t\t\t\tp.Color = p.Color:Lerp(soil, rng:NextNumber(0.11, 0.31))\n\t\t\telseif p.Name == "Wool coverlet" or p.Name == "Linen mattress" or p.Name == "Linen pillow" then\n\t\t\t\tp.Color = p.Color:Lerp(soil, if v.X > 0 then 0.55 else 0.28)\n\t\t\tend\n\t\tend\n\tend\n\t-- Household contents remain legible; a few dishes are missing from the dining room.\n\tfor _, p in house:GetDescendants() do\n\t\tif p.Name == "Earthenware dish" and p:IsA("BasePart") then\n\t\t\tlocal v = frame:PointToObjectSpace(p.Position)\n\t\t\tif v.X > 10 and v.Z > 0 then p:Destroy() end\n\t\tend\n\tend\n\tlocal debris = Instance.new("Model")\n\tdebris.Name, debris.Parent = "Roof fall and weathering / localized evidence", house\n\t-- Debris follows the damaged right bay, not stairs, gallery or central passage.\n\t-- Small fragments are cosmetic; they do not produce invisible trip hazards.\n\tfor i = 1, 12 do\n\t\tlocal x, z = rng:NextNumber(11.0, 14.3), rng:NextNumber(1.6, 2.9)\n\t\tlocal width, depth = rng:NextNumber(0.3, 0.65), rng:NextNumber(0.4, 0.85)\n\t\tpart(debris, "Fallen clay tile / upper right chamber", frame * CFrame.new(x, 9.49, z) * CFrame.Angles(0, rng:NextNumber(-math.pi, math.pi), 0), Vector3.new(width, 0.18, depth), clay:Lerp(soil, rng:NextNumber(0, 0.4)), Enum.Material.Slate)\n\tend\n\tfor i = 1, 3 do\n\t\tlocal x, z = 12.2 + i * 0.55, 1.55 + i * 0.27\n\t\tpart(debris, "Broken rafter fragment / upper right chamber", frame * CFrame.new(x, 9.58, z) * CFrame.Angles(0, 0.17 * i, 0), Vector3.new(0.35, 0.36, 1.5), oak, Enum.Material.Wood)\n\tend\n\t-- Tiles slid downslope and landed in the meadow below the damaged eave.\n\tfor i = 1, 18 do\n\t\tlocal x, z = rng:NextNumber(8.5, 17.2), rng:NextNumber(11.5, 14.5)\n\t\tpart(debris, "Fallen roof tile / below front eave", frame * CFrame.new(x, 0.09, z) * CFrame.Angles(0, rng:NextNumber(-math.pi, math.pi), 0), Vector3.new(rng:NextNumber(0.35, 0.9), 0.18, rng:NextNumber(0.4, 1.05)), clay:Lerp(soil, rng:NextNumber(0, 0.4)), Enum.Material.Slate)\n\tend\n\t-- Low moss along damp rear foundation, rooted on the preview meadow. Avoid the entrance.\n\tfor i = 1, 24 do\n\t\tlocal x = rng:NextNumber(-17, 17)\n\t\tif math.abs(x) > 4 then\n\t\t\tlocal p = part(debris, "Damp foundation moss", frame * CFrame.new(x, 0.10, -13.95 - rng:NextNumber(0, 0.23)), Vector3.new(rng:NextNumber(0.45, 1.2), 0.2, rng:NextNumber(0.25, 0.55)), moss:Lerp(soil, rng:NextNumber(0, 0.3)), Enum.Material.Grass)\n\t\t\tp.Shape = Enum.PartType.Ball\n\t\tend\n\tend\n\thouse.Name = "Abandoned Wealden residence / failed right roof bay"\n\thouse:SetAttribute("RuinRevision", "19.0-B6")\n\thouse:SetAttribute("RemovedShingles", removed)\n\thouse:SetAttribute("RoofOpeningProbeFailures", blocked)\n\tprint(string.format("[Origins19.0-B6] %d missing shingles, %d split roof members, %d/3 blocked roof opening probes", removed, splitCount, blocked))\n\treturn house\nend\nreturn Kit\n', 'preview/ruin/Boot.server.luau': '-- Separate comparison workshop; does not alter the live kingdom.\nlocal Timber = require(script.Parent.TimberKit)\nlocal Ruin = require(script.Parent.RuinKit)\nlocal Lighting = game:GetService("Lighting")\nlocal root = Instance.new("Model")\nroot.Name, root.Parent = "B6 Intact and Abandoned Wealden Workshop", workspace\nlocal base = Instance.new("Part")\nbase.Name = "Inspection meadow"\nbase.Size, base.Position = Vector3.new(150, 2, 100), Vector3.new(0, -1, 0)\nbase.Color, base.Material = Color3.fromRGB(103, 117, 83), Enum.Material.Grass\nbase.Anchored = true\nbase.TopSurface, base.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth\nbase.Parent = root\nlocal spawn = Instance.new("SpawnLocation")\nspawn.Name = "Comparison arrival"\nspawn.Size, spawn.Position = Vector3.new(5, 0.2, 5), Vector3.new(0, 0.1, 35)\nspawn.Duration, spawn.Anchored, spawn.Neutral = 0, true, true\nspawn.Transparency = 1\nspawn.Parent = root\nLighting.ClockTime, Lighting.Brightness = 14, 2.6\nLighting.Ambient = Color3.fromRGB(130, 123, 113)\nLighting.OutdoorAmbient = Color3.fromRGB(166, 160, 145)\nlocal intact = Timber.wealden(root, CFrame.new(-30, 0, 0))\nintact.Name = "Intact B5.1 family residence"\nlocal frame = CFrame.new(30, 0, 0)\nlocal damaged = Timber.wealden(root, frame)\nRuin.abandon(damaged, frame, 190600)\nroot:SetAttribute("WorkshopReady", true)\nprint("[Origins19.0-B6] Intact left; abandoned right. Walk both houses and inspect the roof opening.")\n', 'ruin-preview.project.json': '{\n  "name": "RiftHarvest - B6 Ruin Comparison",\n  "tree": {\n    "$className": "DataModel",\n    "Workspace": {\n      "$className": "Workspace",\n      "$properties": {\n        "StreamingEnabled": false\n      }\n    },\n    "ServerScriptService": {\n      "$className": "ServerScriptService",\n      "RuinWorkshop": {\n        "$className": "Folder",\n        "Boot": {\n          "$path": "preview/ruin/Boot.server.luau"\n        },\n        "TimberKit": {\n          "$path": "src/server/TimberKit.luau"\n        },\n        "MasonryKit": {\n          "$path": "src/server/MasonryKit.luau"\n        },\n        "RoofKit": {\n          "$path": "src/server/RoofKit.luau"\n        },\n        "InteriorKit": {\n          "$path": "src/server/InteriorKit.luau"\n        },\n        "RuinKit": {\n          "$path": "src/server/RuinKit.luau"\n        }\n      }\n    }\n  }\n}\n', 'docs/PHASE_B6_RUINS.md': '# Phase B6 — Purpose-driven ruined residence\n\nThe separate `ruin-preview.project.json` compares the accepted B5.1 family residence (left) with the same house after prolonged abandonment (right). The production kingdom and the B5.1 preview are unchanged. Design assumption: localized failure of the front-right roof bay after long neglect; no fire or attack is implied.\n\n- The roof opening removes shingles and divides the original collision deck and affected rafters. Three normal-direction raycasts inspect the opening. The intact roof and remaining structural frame are retained.\n- The former occupants are recognizable from the surviving beds, dining area, pantry and fireplace. Darker damp plaster and timber, missing dishes and nearby fallen roof debris indicate neglect.\n- The abandoned hearth is off and its interaction disabled. The main entrance remains usable. Small debris is intentionally non-colliding; structural floors, remaining roof, stairs and guards keep their original collision.\n- This is a single, moderately damaged residential variant, not a dynamic structural simulation. No randomized destruction of access routes or live gameplay economy is introduced. Severe ruins, other building types and terrain integration remain future work.\n\n## Acceptance in Studio\n1. Run both houses in Play mode. Inspect roof from above: the right-hand opening must show daylight through the deck, not a solid hidden surface. Output should report 0/3 blocked roof opening probes.\n2. Enter both homes, ascend the single stair and cross the gallery into both sleeping areas without jumping. Check camera clearance and railings.\n3. Confirm the intact hearth works, the ruined hearth stays off, and the chimney still corresponds to its firebox.\n4. Verify debris remains grounded and near the damaged roof bay; no obstructed doors, floating fragments, unsupported-looking roof sections or new runtime errors.\n5. Inspect part count before city integration. This workshop deliberately shows two full-detail houses; it is not a city performance benchmark.\n'}
DEPS = ('src/server/TimberKit.luau', 'src/server/MasonryKit.luau', 'src/server/RoofKit.luau', 'src/server/InteriorKit.luau')

def run(root, *args):
    print('>', subprocess.list2cmdline(list(map(str, args))), flush=True)
    subprocess.run(list(map(str, args)), cwd=root, check=True)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    root = Path(__file__).resolve().parent
    tools = root / '.tools'
    for name in ('stylua.exe', 'selene.exe', 'luau-compile.exe', 'rojo.exe'):
        if not (tools / name).is_file():
            raise RuntimeError(f'Missing {tools/name}')
    snapshots = {}
    for rel in DEPS:
        p = root / rel
        if not p.is_file():
            raise RuntimeError(f'Missing dependency: {rel}')
        snapshots[rel] = p.read_bytes()
    timber = snapshots[DEPS[0]].decode('utf-8-sig')
    roof = snapshots[DEPS[2]].decode('utf-8-sig')
    interior = snapshots[DEPS[3]].decode('utf-8-sig')
    for marker, source in [('19.0-B5.1', timber), ('Connecting upper front gallery', timber), ('Continuous structural roof deck', roof), ('Overlapping roof shingle', roof), ('Connected rear hall fireplace and chimney', interior)]:
        if marker not in source:
            raise RuntimeError(f'Incompatible dependency (missing {marker}); install accepted B5.1 first')
    for rel in PAYLOAD:
        p = root / rel
        snapshots[rel] = p.read_bytes() if p.is_file() else None
    with tempfile.TemporaryDirectory(prefix='riftharvest-b6-') as folder:
        tmp = Path(folder)
        for cfg in ('stylua.toml', '.stylua.toml', 'selene.toml', 'roblox.yml', 'roblox.yaml', '.luaurc'):
            if (root / cfg).is_file():
                shutil.copy2(root / cfg, tmp / cfg)
        for rel in DEPS:
            p = tmp / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_bytes(snapshots[rel])
        for rel, data in PAYLOAD.items():
            p = tmp / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(data, encoding='utf-8', newline='\n')
        luau = [tmp / rel for rel in PAYLOAD if rel.endswith('.luau')]
        run(tmp, tools / 'stylua.exe', *luau)
        run(tmp, tools / 'stylua.exe', '--check', *luau)
        changes = []
        for rel in PAYLOAD:
            actual, new = snapshots[rel], (tmp / rel).read_bytes()
            if actual is not None:
                if actual.replace(b'\r\n', b'\n') == new.replace(b'\r\n', b'\n'):
                    (tmp / rel).write_bytes(actual)
                    continue
                raise RuntimeError(f'Existing different file; refusing overwrite: {rel}')
            changes.append((rel, new))
            print('Would add:' if args.dry_run else 'Ready:', rel)
        run(root, tools / 'selene.exe', *luau)
        for p in luau + [tmp / rel for rel in DEPS]:
            run(tmp, tools / 'luau-compile.exe', '--null', p)
        run(tmp, tools / 'rojo.exe', 'build', 'ruin-preview.project.json', '-o', 'RuinB6.rbxlx')
        embedded = [(n.text or '').strip() for n in ET.parse(tmp / 'RuinB6.rbxlx').findall('.//*[@name="Source"]')]
        for p in luau + [tmp / rel for rel in DEPS]:
            if p.read_text(encoding='utf-8').strip() not in embedded:
                raise RuntimeError(f'Preview missing {p.name}')
        if args.dry_run:
            print('PASS: B6 validation and preview build; project unchanged.')
            return
        for rel, actual in snapshots.items():
            p = root / rel
            if (p.read_bytes() if p.is_file() else None) != actual:
                raise RuntimeError(f'File changed during validation: {rel}')
        written = []
        try:
            for rel, data in changes:
                p = root / rel
                p.parent.mkdir(parents=True, exist_ok=True)
                # Exclusive create: never overwrite an existing file, including concurrent edits.
                with p.open('xb') as f:
                    written.append(p)
                    f.write(data)
        except BaseException:
            for p in reversed(written):
                p.unlink(missing_ok=True)
            raise
        print(f'PASS: B6 added {len(written)} files; B5.1 and kingdom source unchanged.')

if __name__ == '__main__':
    main()
