from pathlib import Path
import subprocess, json, xml.etree.ElementTree as ET
ROOT=Path(__file__).resolve().parents[1]
TOOLS=ROOT/'.tools'
def run(*args):
    subprocess.run([str(a) for a in args],cwd=ROOT,check=True)
run(TOOLS/'stylua.exe','--check','src','tests')
run(TOOLS/'selene.exe','src')
run(TOOLS/'luau-analyze.exe',*[str(p.relative_to(ROOT)) for p in (ROOT/'src/shared').glob('*.luau')], 'tests/core.spec.luau','tests/stamina.spec.luau')
for p in (ROOT/'src').rglob('*.luau'): run(TOOLS/'luau-compile.exe','--null',p)
run(TOOLS/'luau.exe','tests/core.spec.luau')
run(TOOLS/'luau.exe','tests/stamina.spec.luau')
source=(ROOT/'src/server/GameService.luau').read_text()
source=source[source.index('local GameService='):] if 'local GameService=' in source else source[source.index('local GameService ='):]
fixture=(ROOT/'tests/game.fixture.luau').read_text()
journey=(ROOT/'src/server/JourneyService.luau').read_text()
fixture=fixture.replace('--[[JOURNEY]]',journey[journey.index('local Journey ='):])
wildlands=(ROOT/'src/server/WildlandsService.luau').read_text()
fixture=fixture.replace('--[[WILDLANDS]]',wildlands[wildlands.index('local Wildlands ='):])
for module, binding in [('HuntingService', 'Hunting'), ('MountService', 'Mount'), ('RegionService', 'Region'), ('WeatherService', 'Weather'), ('ClericService', 'Cleric'), ('AssassinService', 'Assassin')]:
    service=(ROOT/f'src/server/{module}.luau').read_text()
    fixture=fixture.replace('--[['+binding.upper()+']]',service[service.index(f'local {binding} ='):])
generated=ROOT/'tests/.generated-game.luau'
try:
    generated.write_text(fixture.replace('--[[SOURCE]]',source))
    run(TOOLS/'luau.exe',generated)
finally: generated.unlink(missing_ok=True)
source=(ROOT/'src/server/DataService.luau').read_text()
source=source[source.index('local DataService ='):]
fixture=(ROOT/'tests/data.fixture.luau').read_text()
generated=ROOT/'tests/.generated-data.luau'
try:
    generated.write_text(fixture.replace('--[[SOURCE]]',source))
    run(TOOLS/'luau.exe',generated)
finally: generated.unlink(missing_ok=True)
(ROOT/'build').mkdir(exist_ok=True)
run(TOOLS/'rojo.exe','build','default.project.json','-o','build/RiftHarvest-Wildlands.rbxlx')
run(TOOLS/'rojo.exe','sourcemap','default.project.json','--output','sourcemap.json')
tree=ET.parse(ROOT/'build/RiftHarvest-Wildlands.rbxlx')
sources=[x.text or '' for x in tree.findall('.//*[@name="Source"]')]
for p in (ROOT/'src').rglob('*.luau'):
    assert p.read_text(encoding="utf-8").strip() in [s.strip() for s in sources], f'Build missing {p}'
assert len(sources)==len(list((ROOT/'src').rglob('*.luau')))
print('PASS: Rojo build, XML parse, all embedded scripts exactly match source')

run(TOOLS/"luau-lsp.exe","analyze","--platform=roblox","--definitions=.tools/roblox.d.luau","--sourcemap=sourcemap.json","src")

# Validate each isolated city preview and the dependency mappings it inherits.
def preview_tree(filename):
    return json.loads((ROOT / filename).read_text(encoding="utf-8"))["tree"]


def check_preview(project, output, spec, modules, inherited_modules):
    for name, mapping in inherited_modules.items():
        if name not in {"$className", "Boot"}:
            assert modules.get(name) == mapping, f"{project} changed accepted mapping for {name}"

    paths = {name: entry["$path"] for name, entry in modules.items() if name != "$className"}
    sources = [spec, *paths.values()]
    run(TOOLS / "stylua.exe", "--check", *sources)
    run(TOOLS / "selene.exe", *sources)
    for path in sources:
        run(TOOLS / "luau-compile.exe", "--null", path)
    run(TOOLS / "luau.exe", spec)

    place = ROOT / "outputs" / output
    run(TOOLS / "rojo.exe", "build", project, "-o", place)
    embedded = {}
    for item in ET.parse(place).findall(".//Item"):
        code = item.find("Properties/*[@name='Source']")
        if code is not None:
            name = item.findtext("Properties/*[@name='Name']")
            assert name not in embedded, f"Duplicate script {name} in {project}"
            embedded[name] = (code.text or "").strip()
    assert embedded == {
        name: (ROOT / path).read_text(encoding="utf-8").strip() for name, path in paths.items()
    }, f"{project} scripts differ from their exact source mappings"
    print(f"PASS: {project} Rojo build and exact source mappings")


(ROOT / "outputs").mkdir(exist_ok=True)
d1_project = "city-masterplan.project.json"
d2_project = "city-streets.project.json"
d3_project = "city-residences.project.json"
d4_project = "city-market.project.json"
d5_project = "city-workshops.project.json"
c9 = preview_tree("fortress-c9-optimized.project.json")
d1 = preview_tree(d1_project)
d2 = preview_tree(d2_project)
d3 = preview_tree(d3_project)
d4 = preview_tree(d4_project)
d5 = preview_tree(d5_project)
c9_modules = c9["ServerScriptService"]["FortressRuins"]
d1_modules = d1["ServerScriptService"]["CityMasterplan"]
d2_modules = d2["ServerScriptService"]["CityMasterplan"]
d3_modules = d3["ServerScriptService"]["CityMasterplan"]
d4_modules = d4["ServerScriptService"]["CityMasterplan"]
d5_modules = d5["ServerScriptService"]["CityMasterplan"]
assert d5["Workspace"] == d4["Workspace"] == d3["Workspace"] == d2["Workspace"] == d1["Workspace"] == c9["Workspace"], "City preview streaming settings changed"
assert d5["Lighting"] == d4["Lighting"] == d3["Lighting"] == d2["Lighting"] == d1["Lighting"], "City preview global lighting settings changed"
check_preview(d1_project, "RiftHarvest-CityD1.rbxlx", "tests/city-plan.spec.luau", d1_modules, c9_modules)
check_preview(d2_project, "RiftHarvest-CityD2.rbxlx", "tests/city-streets.spec.luau", d2_modules, d1_modules)
check_preview(d3_project, "RiftHarvest-CityD3.rbxlx", "tests/city-residences.spec.luau", d3_modules, d2_modules)
check_preview(d4_project, "RiftHarvest-CityD4.rbxlx", "tests/city-market.spec.luau", d4_modules, d3_modules)
check_preview(d5_project, "RiftHarvest-CityD5.rbxlx", "tests/city-workshops.spec.luau", d5_modules, d4_modules)

# Each later preview extends the preceding build with the same inherited mappings.
late_previews = (
    ("city-cathedral.project.json", "RiftHarvest-CityD6.rbxlx"),
    ("city-defenses.project.json", "RiftHarvest-CityD7.rbxlx"),
    ("city-outskirts.project.json", "RiftHarvest-CityD8.rbxlx"),
    ("city-weathered.project.json", "RiftHarvest-CityD9.rbxlx"),
    ("city-completion.project.json", "RiftHarvest-CityD10.rbxlx"),
)
prior_modules = d5_modules
for project_name, filename in late_previews:
    tree = preview_tree(project_name)
    assert tree["Workspace"] == d5["Workspace"], f"{project_name} changed the inherited streaming settings"
    assert tree["Lighting"] == d5["Lighting"], f"{project_name} changed the inherited lighting"
    modules = tree["ServerScriptService"]["CityMasterplan"]
    check_preview(project_name, filename, "tests/city-completion.spec.luau", modules, prior_modules)
    prior_modules = modules

# The regional preview inherits D10 in full and adds only its own modules.
regional_project = "regional-e1.project.json"
regional = preview_tree(regional_project)
completion = preview_tree("city-completion.project.json")
assert regional["Workspace"] == completion["Workspace"], "E1 changed accepted D10 workspace settings"
assert regional["Lighting"] == completion["Lighting"], "E1 changed accepted D10 lighting"
check_preview(
    regional_project,
    "RiftHarvest-RegionalE1.rbxlx",
    "tests/regional-e1.spec.luau",
    regional["ServerScriptService"]["CityMasterplan"],
    prior_modules,
)

# E2 retains all E1 mappings and settings, then adds the woodland resource preview.
woodland_project = "regional-e2.project.json"
woodland = preview_tree(woodland_project)
assert woodland["Workspace"] == regional["Workspace"], "E2 changed inherited streaming settings"
assert woodland["Lighting"] == regional["Lighting"], "E2 changed inherited lighting"
check_preview(
    woodland_project,
    "RiftHarvest-RegionalE2.rbxlx",
    "tests/regional-e2.spec.luau",
    woodland["ServerScriptService"]["CityMasterplan"],
    regional["ServerScriptService"]["CityMasterplan"],
)
