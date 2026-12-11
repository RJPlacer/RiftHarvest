"""Build the face-only approval preview from the local MPFB2 targets."""

import argparse
from pathlib import Path
import xml.etree.ElementTree as ET

from build_limestone_workshop import geometry_cli, source_head
from build_sculpture_assets import ROOT, bounds, encode_surface, mesh_luau, obj_surface
from render_limestone_workshop import view, write_png
from sculpture_geometry import Surface, mix, sub
from sculpture_reference_models import STONE_COLOR, face

PREVIEW = ROOT / "preview" / "angel-face"
ASSETS = ROOT / "assets" / "angel-face"
OUTPUT = ROOT / "outputs"
SCULPT = "Angel"
TARGETS = {
    SCULPT: (
        ("macrodetails/caucasian-female-young.target.gz", .86),
        ("head/head-oval.target.gz", .24),
        ("nose/nose-greek-incr.target.gz", .25),
        ("nose/nose-scale-horiz-decr.target.gz", .21),
        ("nose/nose-nostrils-width-decr.target.gz", .24),
        ("chin/chin-height-decr.target.gz", .21),
        ("mouth/mouth-scale-horiz-decr.target.gz", .09),
        ("mouth/mouth-cupidsbow-incr.target.gz", .19),
        ("mouth/mouth-lowerlip-middle-up.target.gz", .34),
        ("mouth/mouth-upperlip-middle-down.target.gz", .18),
        ("mouth/mouth-lowerlip-volume-decr.target.gz", .36),
        ("expression/units/caucasian/mouth-compression.target.gz", .38),
        ("expression/units/caucasian/eye-left-closure.target.gz", 1.00),
        ("expression/units/caucasian/eye-right-closure.target.gz", 1.00),
    ),
}


def build_head():
    head = Surface("Angel face", "limestone")
    face(head, SCULPT, geometry_cli(source_head(TARGETS), triangle_budget=5400),
         (0, 0, 0), bow=13, size=3.2)
    center = mix(*bounds(head.vertices), .5)
    points = [sub(point, center) for point in head.vertices]
    normals, limits, raw = encode_surface(head, points)
    return head, points, normals, limits, raw


def render_angles(head, points, normals):
    width, height = 330, 480
    panels = [
        view({SCULPT: [(head, points, normals)]}, width, height, angle, 0, ((SCULPT, 0),),
             frame_height=1.02, target=(0, 0, 0), ground_shadow=False)
        for angle in (0, -32, -90)
    ]
    stride = width * 3
    picture = b"".join(
        b"".join(panel[row*stride:(row+1)*stride] for panel in panels)
        for row in range(height)
    )
    write_png(OUTPUT / "RiftHarvest_Angel_Face.png", width*len(panels), height, picture)


def check_place(place, *, include_head=False):
    expected = {
        "HeadReview" if include_head else "FaceReview": PREVIEW / "FaceReview.client.luau",
        "HeadData" if include_head else "FaceData": PREVIEW / ("HeadData.luau" if include_head else "FaceData.luau"),
        "SculptureRenderer": ROOT / "preview" / "sculpture-workshop" / "SculptureRenderer.luau",
    }
    sources = {}
    tree = ET.parse(place)
    for item in tree.findall(".//Item"):
        source = item.find("Properties/*[@name='Source']")
        if source is not None:
            sources[item.findtext("Properties/*[@name='Name']")] = source.text
    assert sources == {name: path.read_text(encoding="utf-8") for name, path in expected.items()}
    print(f"[ANGEL REVIEW] Rojo place matches all {len(expected)} source files")

    workspace = tree.find(".//Item[@class='Workspace']")
    room = next(item for item in workspace.findall("Item") if
                item.findtext("Properties/*[@name='Name']") == "AngelReviewRoom")
    room_parts = {item.findtext("Properties/*[@name='Name']"): item for item in room.findall("Item")}

    def collider(name, class_name):
        item = room_parts[name]
        assert item.attrib["class"] == class_name, name
        props = item.find("Properties")
        for flag in ("Anchored", "CanCollide"):
            assert props.findtext(f"bool[@name='{flag}']") == "true", name
        size = props.find("*[@name='size']")
        frame = props.find("*[@name='CFrame']")
        return props, tuple(float(frame.findtext(a)) for a in "XYZ"), tuple(float(size.findtext(a)) for a in "XYZ")

    _, floor_pos, floor_size = collider("Review Floor", "Part")
    spawn_props, spawn_pos, spawn_size = collider("Review Spawn", "SpawnLocation")
    assert spawn_props.findtext("bool[@name='Neutral']") == "true"
    floor_top = floor_pos[1] + floor_size[1]/2
    assert spawn_pos[1] - spawn_size[1]/2 == floor_top
    for axis in (0, 2):
        assert abs(spawn_pos[axis] - floor_pos[axis]) + spawn_size[axis]/2 + 8 < floor_size[axis]/2
    for i, (axis, sign) in enumerate(((0,-1),(0,1),(2,-1),(2,1)), 1):
        _, pos, size = collider(f"Review Boundary {i}", "Part")
        other = 2-axis
        assert pos[axis] + sign*size[axis]/2 == floor_pos[axis] + sign*floor_size[axis]/2
        assert size[other] == floor_size[other] and pos[other] == floor_pos[other]
        assert pos[1] - size[1]/2 == floor_top and size[1] >= 12
    print("[ANGEL REVIEW] Solid floor, supported neutral spawn, and all four room boundaries verified")


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--check", action="store_true")
    args.add_argument("--place", type=Path)
    args.add_argument("--render", action="store_true")
    options = args.parse_args()
    head, points, normals, limits, raw = build_head()
    spec = mesh_luau(head, limits, raw)
    rgb, material = STONE_COLOR[head.material]
    spec[2] = f'\t\t\tmaterial = "{material}",'
    spec[3] = "\t\t\tcolor = { " + ", ".join(map(str, rgb)) + " },"
    spec[0], spec[-1] = "return {", "}"
    obj = ["# RiftHarvest angel face review. Z up and -Y forward."]
    obj.extend(line for line in obj_surface(head, points, normals, 1)
               if not line.startswith("usemtl "))
    artifacts = {
        PREVIEW / "FaceData.luau": "\n".join(spec) + "\n",
        ASSETS / "Angel_Face.obj": "\n".join(obj) + "\n",
    }
    for path, content in artifacts.items():
        if options.check:
            assert path.read_text(encoding="utf-8") == content, path
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content, encoding="utf-8", newline="\n")
    print(f"[ANGEL FACE] {len(points):,} vertices, {len(head.triangles):,} triangles")
    if options.place:
        check_place(options.place)
    if options.render:
        OUTPUT.mkdir(parents=True, exist_ok=True)
        render_angles(head, points, normals)


if __name__ == "__main__":
    main()

