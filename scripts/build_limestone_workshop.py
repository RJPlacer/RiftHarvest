"""Bake the reference statues from the local procedural tools into an isolated preview."""

import argparse
import gzip
from hashlib import sha256
import json
from pathlib import Path
import subprocess
import tempfile
import xml.etree.ElementTree as ET

from build_sculpture_assets import ROOT, MAX_FACES, bounds, encode_surface, mesh_luau, obj_surface
from sculpture_geometry import Surface
from sculpture_reference_models import LINEUP, PLINTH_HEIGHT, STONE_COLOR, make_models

REPOSITORIES = ROOT / ".tools" / "repositories"
MPFB = REPOSITORIES / "mpfb2"
GEOMETRY = REPOSITORIES / "geometry3luau"
ASSETS = ROOT / "assets" / "limestone-workshop"
PREVIEW = ROOT / "preview" / "limestone-workshop"
PROJECT = ROOT / "limestone-workshop.project.json"
ANATOMY = {
    "Angel": (("forehead/forehead-scale-vert-incr.target.gz", .18),
              ("chin/chin-height-decr.target.gz", .28)),
    "Mage": (("forehead/forehead-temple-decr.target.gz", .34),
             ("chin/chin-bones-incr.target.gz", .43)),
}
STUDIO = (
    ("Angel", "Limestone Angel", -10, (2.11, 7.05, 1.48)),
    ("Knight", "Limestone Knight", 0, (1.92, 6.50, 1.19)),
    ("Mage", "Limestone Mage", 10, (1.92, 6.90, 1.34)),
)


def revision(repository):
    return subprocess.check_output(["git", "-C", str(repository), "rev-parse", "HEAD"], text=True).strip()


def source_head(targets_by_head=ANATOMY, *, min_height=6.30):
    data = MPFB / "src" / "mpfb" / "data"
    vertices, region = [], []
    group = ""
    with (data / "3dobjs" / "base.obj").open(encoding="utf-8") as obj:
        for line in obj:
            fields = line.split()
            if not fields:
                continue
            prefix, *values = fields
            if prefix == "v":
                vertices.append(tuple(map(float, values)))
            elif prefix == "g":
                group = values[0]
            elif prefix == "f" and group == "body":
                face = tuple(int(token.split("/")[0])-1 for token in values)
                if all(vertices[i][1] > min_height for i in face):
                    region.extend((face[0], face[j], face[j+1]) for j in range(1,len(face)-1))
    indices = sorted({i for face in region for i in face})
    lookup = {index: i for i, index in enumerate(indices)}
    faces = [tuple(lookup[i] for i in face) for face in region]
    for name, targets in targets_by_head.items():
        shape = list(vertices)
        for path, weight in targets:
            with gzip.open(data / "targets" / path, "rt", encoding="utf-8") as target:
                for line in target:
                    values = line.split()
                    if not values or values[0].startswith("#"):
                        continue
                    raw, *delta = values
                    i = int(raw)
                    shape[i] = tuple(a+weight*float(b) for a,b in zip(shape[i],delta))
        yield name, (
            [(shape[i][0]*.104, (.55-shape[i][2])*.104, (shape[i][1]-7.40)*.104)
             for i in indices],
            faces,
        )


def long_string(value):
    marker = "="
    while "]" + marker + "]" in value:
        marker += "="
    return "[" + marker + "[\n" + value + "]" + marker + "]"


def geometry_cli(inputs, triangle_budget=2600):
    """Load the upstream source unmodified using a small Luau CLI ModuleScript adapter."""
    inputs = tuple(inputs)
    names = {name for name, _ in inputs}
    root = GEOMETRY / "src"
    modules = "\n".join(
        f'["{file.stem}"] = {long_string(file.read_text(encoding="utf-8"))},'
        for file in sorted(root.glob("*.luau"))
    )
    chunks = [
        f"local sources = {{\n{modules}\n}}",
        """
local root = {}
local cache = {}
function root:FindFirstChild(name)
    return self[name]
end
for name in sources do
    root[name] = {
        Name = name,
        Parent = root,
        IsA = function(_, className) return className == "ModuleScript" end,
    }
end
local function loadModule(module)
    local name = module.Name
    if not cache[name] then
        local run = assert(loadstring(sources[name], "@" .. name))
        local owner = if name == "init" then root else module
        setfenv(run, setmetatable({require = loadModule, script = owner}, {__index = getfenv(run)}))
        cache[name] = run()
    end
    return cache[name]
end
local g3 = loadModule(root.init)
local function cutAndClose(name, vertices, faces, triangleBudget)
    local mesh, info = g3.MeshArrays.FromArrays(vertices, faces, {nonManifold = "discard"})
    assert(info.failed == 0, name .. " import")
    local repair = g3.MeshAutoRepair.new(mesh)
    assert(repair:Apply(), name .. " repair")
    mesh = repair.Mesh
    assert(mesh:IsClosed() and mesh:CheckValidity(false), name .. " closed valid head")
    local reducer = g3.Reducer.new(mesh)
    reducer:ReduceToTriangleCount(triangleBudget)
    assert(mesh:IsClosed() and mesh:CheckValidity(false), name .. " reduced head")
    local result = g3.MeshArrays.ToArrays(mesh)
    print(name .. " " .. tostring(mesh:VertexCount()) .. " " .. tostring(mesh:TriangleCount()))
    for i = 1, #result.positions, 3 do
        print(string.format("v %.10f %.10f %.10f", result.positions[i], result.positions[i+1], result.positions[i+2]))
    end
    for i = 1, #result.triangles, 3 do
        print(string.format("f %d %d %d", result.triangles[i], result.triangles[i+1], result.triangles[i+2]))
    end
end
""",
    ]
    for name, (vertices, faces) in inputs:
        numbers = lambda rows: ",".join(str(value) for row in rows for value in row)
        chunks.append(f'cutAndClose("{name}", {{{numbers(vertices)}}}, {{{numbers(faces)}}}, {triangle_budget:d})')
    with tempfile.TemporaryDirectory() as scratch:
        harness = Path(scratch) / "sculpture_mesh_review.luau"
        harness.write_text("\n".join(chunks),encoding="utf-8")
        result = subprocess.run([ROOT / ".tools" / "luau.exe", harness], text=True,
                                capture_output=True, check=False)
        if result.returncode != 0:
            raise RuntimeError(result.stderr or result.stdout[-1800:])
    heads = {}
    for line in result.stdout.splitlines():
        tag, *values = line.split()
        if tag in names:
            print(f"[LIMESTONE ANATOMY] {tag}: {values[0]} vertices, {values[1]} triangles")
            vertices, faces = [], []
            heads[tag] = (vertices, faces)
        elif tag == "v":
            vertices.append(tuple(map(float,values)))
        elif tag == "f":
            faces.append(tuple(map(int,values)))
        else:
            raise ValueError(line)
    assert heads.keys() == names
    return heads


def split_groups(surfaces):
    for surface in surfaces:
        if len(surface.triangles) <= MAX_FACES:
            yield surface
            continue
        group_index = 1
        group = Surface(f"{surface.name} {group_index}", surface.material)
        for name, low, high, start, end in surface.pieces:
            if len(group.triangles) + end-start > MAX_FACES:
                yield group
                group_index += 1
                group = Surface(f"{surface.name} {group_index}", surface.material)
            offset, first = len(group.vertices), len(group.triangles)
            group.vertices.extend(surface.vertices[low:high])
            group.triangles.extend(tuple(i-low+offset for i in face) for face in surface.triangles[start:end])
            group.pieces.append((name,offset,len(group.vertices),first,len(group.triangles)))
        yield group


def compiled_art():
    sources = geometry_cli(source_head())
    models = make_models(sources)
    result, scenes = {}, {}
    report = {
        "MPFB2_data_revision": revision(MPFB),
        "geometry3luau_revision": revision(GEOMETRY),
        "MPFB2_morph_targets": ANATOMY,
        "geometry3luau_methods_executed": [
            "MeshArrays.FromArrays", "MeshAutoRepair.Apply", "Reducer.ReduceToTriangleCount",
            "DMesh3.IsClosed", "DMesh3.CheckValidity", "MeshArrays.ToArrays",
        ],
        "models": {},
    }
    data = ["-- Generated by scripts/build_limestone_workshop.py.", "return {"]
    materials = []
    for key, (rgb, _) in STONE_COLOR.items():
        parts = " ".join(f"{value/255:.5f}" for value in rgb)
        materials.extend((f"newmtl {key}", f"Kd {parts}", "Ks 0.02 0.02 0.02", "Ns 11", ""))
    result[ASSETS / "Limestone.mtl"] = "\n".join(materials)
    for key, _ in LINEUP:
        data.append(f"\t{key} = {{")
        lines, groups, scene = ["mtllib Limestone.mtl"], [], []
        offset = 1
        for surface in split_groups(models[key]):
            height = 0 if surface.name == "Plinth" else PLINTH_HEIGHT
            points = [(x,y,z+height) for x,y,z in surface.vertices]
            normals, packed_bounds, packed = encode_surface(surface, points)
            # Use the existing renderer layout while applying the shared limestone palette.
            luau = mesh_luau(surface, packed_bounds, packed)
            rgb, material = STONE_COLOR[surface.material]
            luau[2] = f'\t\t\tmaterial = "{material}",'
            luau[3] = "\t\t\tcolor = { " + ", ".join(map(str,rgb)) + " },"
            data.extend(luau)
            lines.extend(obj_surface(surface,points,normals,offset))
            offset += len(points)
            groups.append({
                "name":surface.name, "vertices":len(points), "triangles":len(surface.triangles),
                "closed_shells":len(surface.pieces), "payload_sha256":sha256(packed).hexdigest(),
            })
            scene.append((surface,points,normals))
        data.append("\t},")
        point_bounds = bounds([point for _, points, _ in scene for point in points])
        assert point_bounds[0][2] == 0
        assert all(maximum-minimum > 0.5 for minimum,maximum in zip(*point_bounds))
        assert any(
            any(abs(z-PLINTH_HEIGHT) < .0015 for _,_,z in points)
            for surface,points,_ in scene if surface.name != "Plinth"
        ), key
        if key != "Angel":
            wanted = "Grounded knight sword" if key == "Knight" else "Grounded staff"
            assert any(
                min(z for _,_,z in points[first:last]) == PLINTH_HEIGHT
                for surface,points,_ in scene for name,first,last,_,_ in surface.pieces if name == wanted
            ), wanted
        triangles = sum(group["triangles"] for group in groups)
        assert triangles < 40_000, (key,triangles)
        report["models"][key] = {"bounds_m":point_bounds,"groups":groups,"triangles":triangles}
        print(f"[LIMESTONE] {key}: {triangles:,} triangles, {len(groups)} groups")
        scenes[key] = scene
        result[ASSETS / f"{key}.obj"] = "\n".join(lines) + "\n"
    data.append("}")
    catalog = [
        "-- Generated by scripts/build_limestone_workshop.py.",
        "return {", f"\tPlinthHeight = {PLINTH_HEIGHT*5:.2f},",
        "\tPlinth = {", "\t\tFooting = Vector3.new(5.78, 0.645, 4.55),",
        "\t\tShaft = Vector3.new(4.63, 2.24, 3.63),", "\t},", "\tStatues = {",
    ]
    for key, title, x, (width,height,depth) in STUDIO:
        catalog.extend((
            "\t\t{", f'\t\t\tkey = "{key}",', f'\t\t\ttitle = "{title}",',
            f"\t\t\tx = {x},", f"\t\t\tbody = Vector3.new({width:.2f}, {height:.2f}, {depth:.2f}),", "\t\t},",
        ))
    catalog.extend(("\t},","}",""))
    result[PREVIEW / "SculptureCatalog.luau"] = "\n".join(catalog)
    result[PREVIEW / "SculptureMeshData.luau"] = "\n".join(data) + "\n"
    result[ASSETS / "manifest.json"] = json.dumps(report, indent=2) + "\n"
    return result, scenes


def verify_place(place):
    tree = json.loads(PROJECT.read_text(encoding="utf-8"))["tree"]
    expected = {
        name:(ROOT / member["$path"]).read_text(encoding="utf-8")
        for group in (tree["ReplicatedStorage"],tree["ServerScriptService"],
                      tree["StarterPlayer"]["StarterPlayerScripts"])
        for name,member in group.items()
    }
    actual = {}
    for item in ET.parse(place).findall(".//Item"):
        script = item.find("Properties/*[@name='Source']")
        if script is not None:
            actual[item.findtext("Properties/*[@name='Name']")] = script.text
    assert actual == expected, "Rojo preview source mappings differ"
    print(f"[LIMESTONE ROJO] {len(expected)} embedded scripts match")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--place", type=Path)
    parser.add_argument("--render", type=Path)
    args = parser.parse_args()
    files, scenes = compiled_art()
    for path, content in files.items():
        if args.check:
            assert path.read_text(encoding="utf-8") == content, path
        else:
            path.parent.mkdir(parents=True,exist_ok=True)
            path.write_text(content,encoding="utf-8",newline="\n")
    print(f"[LIMESTONE] {len(files)} files {'verified' if args.check else 'generated'}")
    if args.place:
        verify_place(args.place)
    if args.render:
        from render_limestone_workshop import render
        render(scenes,args.render)


if __name__ == "__main__":
    main()

