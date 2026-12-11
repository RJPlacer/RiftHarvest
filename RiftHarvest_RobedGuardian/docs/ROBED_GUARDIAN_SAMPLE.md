# Last Light Robed Guardian — prototype 02

Original code-generated sculpture inspired by the supplied third reference (standing robed religious figure). Not a scan or an exact recreation. Y-up, front -Z, bottom at zero. Height 7.576 studs. One connected closed mesh, 9,497 vertices, 18,998 triangles. The generator uses a scalar field, smooth unions, hollow hood, carved folds and topology-preserving simplification. Face and hand anatomy remain stylized. No texture or UV maps included; the preview uses Roblox limestone material. A lower-detail production model should be developed before large-scale placement.

## Quick preview (no Python packages required)
Copy the contents of this package into E:\RiftHarvest, retaining folder structure. The mesh data are already baked. This separate preview does not load the city or cemetery, nor change accepted phases.

```powershell
cd E:\RiftHarvest
New-Item -ItemType Directory -Force outputs | Out-Null
.\.tools\rojo.exe build robed-guardian.project.json -o outputs/RiftHarvest-RobedGuardian.rbxlx
if ($LASTEXITCODE -ne 0) { throw "Rojo build failed" }
start .\outputs\RiftHarvest-RobedGuardian.rbxlx
```

Press Play. The client constructs the visible mesh via EditableMesh and uses separate anchored server collision proxies. Check Output for [ROBED GUARDIAN] PASS or FAIL. If permissions or memory budgets prevent runtime creation, import the provided OBJ in Studio (check import axis and scale). No publishing is performed by the scripts.

## Regenerate only if needed

```powershell
python -m pip install -r tools/procedural/requirements-robed-guardian.txt
python tools/procedural/generate_robed_guardian.py
```

The mesh generator and baked mesh passed generation and topology checks in the authoring environment. The actual OBJ was rendered and inspected. Rojo build, Roblox EditableMesh behavior, materials, collisions and visual acceptance have not been tested in Studio. Review local git status before merging; do not overwrite unrelated files. No changes to main game source are required for this preview.
