"""Build two original Grimhorn props in an isolated Blender session."""

import json
from pathlib import Path

import bpy
from mathutils import Vector


OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "grimhorn"
OUTPUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, rgb, metallic=0.0):
    asset = bpy.data.materials.new(name)
    asset.diffuse_color = (*rgb, 1)
    asset.use_nodes = True
    shader = asset.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = asset.diffuse_color
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = 0.55
    return asset


slate = material("Grimhorn slate", (0.27, 0.28, 0.31))
copper = material("Hammered copper", (0.54, 0.22, 0.12), 0.7)
iron = material("Dark iron", (0.12, 0.12, 0.14), 0.75)
essence = material("Green essence", (0.28, 0.61, 0.37))


def finish_piece(name, surface):
    piece = bpy.context.object
    piece.name = name
    piece.data.materials.append(surface)
    return piece


def box(name, at, size, surface):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    piece = finish_piece(name, surface)
    piece.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return piece


def taper(name, at, lower, upper, height, surface, sides=10):
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=lower, radius2=upper, depth=height, location=at)
    return finish_piece(name, surface)


def pipe(start, end):
    center, delta = (start + end) / 2, end - start
    piece = taper("Copper tube", center, 0.065, 0.065, delta.length, copper, 8)
    piece.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    return piece


watchstone = [
    box("Footing", (0, 0, 0.12), (1.85, 1.04, 0.24), slate),
    taper("Cairn pillar", (0, 0, 1.03), 0.7, 0.44, 1.82, slate, 5),
    taper("Copper cap", (0, 0, 2.01), 0.43, 0.26, 0.24, copper, 5),
]
for sign in (-1, 1):
    line = box("Direction inlay", (sign * 0.18, -0.51, 1.37), (0.48, 0.065, 0.095), copper)
    line.rotation_euler.y = sign * 0.58
    watchstone.append(line)

retort = [
    box("Refinery base", (0, 0, 0.1), (2.4, 1.05, 0.2), slate),
    taper("Iron burner", (-0.51, 0, 0.34), 0.48, 0.48, 0.28, iron),
    taper("Copper chamber", (-0.51, 0, 0.69), 0.35, 0.48, 0.42, copper),
    taper("Chamber shoulder", (-0.51, 0, 1.04), 0.48, 0.18, 0.28, copper),
    taper("Chamber collar", (-0.51, 0, 1.23), 0.18, 0.18, 0.12, iron),
    taper("Receiver stand", (0.64, 0, 0.29), 0.38, 0.32, 0.18, iron),
    taper("Essence receiver", (0.64, 0, 0.56), 0.27, 0.36, 0.36, essence),
    taper("Receiver shoulder", (0.64, 0, 0.87), 0.36, 0.12, 0.26, essence),
    taper("Receiver collar", (0.64, 0, 1.05), 0.12, 0.12, 0.1, iron),
]
joints = [Vector(v) for v in ((-0.51, 0, 1.28), (-0.51, 0, 1.65), (-0.26, 0, 1.81), (0.45, 0, 1.81), (0.64, 0, 1.6), (0.64, 0, 1.08))]
retort.extend(pipe(a, b) for a, b in zip(joints, joints[1:]))

modules = []
for name, pieces in (("Grimhorn_Watchstone", watchstone), ("Grimhorn_Retort", retort)):
    bpy.ops.object.select_all(action="DESELECT")
    for piece in pieces:
        piece.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    mesh = bpy.context.object
    mesh.name = name
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    filename = f"{name}.fbx"
    bpy.ops.export_scene.fbx(filepath=str(OUTPUT / filename), use_selection=True, object_types={"MESH"},
                             axis_forward="-Z", axis_up="Y", bake_anim=False, add_leaf_bones=False)
    modules.append({"file": filename, "triangles": sum(len(face.vertices) - 2 for face in mesh.data.polygons),
                    "dimensions_blender_units": [round(value, 3) for value in mesh.dimensions], "pivot": "ground center"})
    mesh.location.x = -2.2 if name.endswith("Watchstone") else 2.2

bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT / "Grimhorn_Props.blend"))
(OUTPUT / "manifest.json").write_text(json.dumps({"modules": modules, "runtime_status": "Studio uses native stand-ins. The FBX files have not been uploaded or imported."}, indent=2) + "\n", encoding="utf-8", newline="\n")
print("RIFT_GRIMHORN_ASSETS_COMPLETE", len(modules))
