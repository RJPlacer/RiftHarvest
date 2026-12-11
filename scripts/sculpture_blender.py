"""Blender 4.2+ review scene for the S1 source meshes."""

import bpy
from mathutils import Vector

from sculpture_models import STONE


def linear_srgb(channel):
    s = channel / 255
    return s / 12.92 if s <= .04045 else ((s + .055) / 1.055)**2.4


def material(key, rgb):
    m = bpy.data.materials.new(key.replace("_", " ").title())
    m.diffuse_color = (*map(linear_srgb, rgb), 1)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    links = m.node_tree.links
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .82
    coordinates = nodes.new("ShaderNodeTexCoord")
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 19
    noise.inputs["Detail"].default_value = 4
    links.new(coordinates.outputs["Object"], noise.inputs["Vector"])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = tuple(c*.64 for c in m.diffuse_color[:3]) + (1,)
    ramp.color_ramp.elements[1].color = tuple(c*1.22 for c in m.diffuse_color[:3]) + (1,)
    links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], shader.inputs["Base Color"])
    grain = nodes.new("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value = 117
    grain.inputs["Detail"].default_value = 3
    links.new(coordinates.outputs["Object"], grain.inputs["Vector"])
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = .24
    bump.inputs["Distance"].default_value = .013
    links.new(grain.outputs["Fac"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    return m


def look_at(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()


def write_blender_scene(models, output, render):
    if bpy.app.version < (4, 2, 0):
        raise RuntimeError("S1 needs Blender 4.2 or newer")
    output.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    mats = {key: material(key, rgb) for key, (rgb, _) in STONE.items()}
    offsets = {"Knight": -2.60, "Guardian": -.64, "Seraph": 2.11}
    for key, surfaces in models.items():
        collection = bpy.data.collections.new(key)
        scene.collection.children.link(collection)
        for source, points, normals in surfaces:
            mesh = bpy.data.meshes.new(f"{key} {source.name}")
            mesh.from_pydata(points, [], source.triangles)
            mesh.update()
            for face in mesh.polygons:
                face.use_smooth = True
            mesh.normals_split_custom_set_from_vertices(normals)
            mesh.materials.append(mats[source.material])
            object_ = bpy.data.objects.new(mesh.name, mesh)
            object_.location.x = offsets[key]
            collection.objects.link(object_)

    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -.008))
    floor = bpy.context.object
    floor.name = "Review floor"
    floor.data.materials.append(material("review charcoal", (53, 60, 61)))
    bpy.ops.object.camera_add(location=(.75, -11.5, 3.20))
    camera = bpy.context.object
    look_at(camera, (.42, 0, 1.13))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 8.3
    scene.camera = camera
    for name, position, watts, size, rgb in (
        ("Warm key", (-3.6, -4.0, 6.2), 1900, 4.1, (1, .88, .73)),
        ("Cool fill", (4.0, -2.0, 3.8), 780, 3.6, (.71, .83, 1)),
        ("Rim", (1, 3.0, 5.1), 1990, 3.5, (.78, .85, 1)),
    ):
        bpy.ops.object.light_add(type="AREA", location=position)
        lamp = bpy.context.object
        lamp.name = name
        lamp.data.energy, lamp.data.shape, lamp.data.size = watts, "DISK", size
        lamp.data.color = rgb
        look_at(lamp, (0, 0, 1.0))

    if scene.world is None:
        scene.world = bpy.data.worlds.new("Workshop ambient")
    scene.world.color = (.19, .19, .19)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 32
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 1600, 750
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(output / "RiftHarvest-SculptureS1.png")
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(output / "RiftHarvest-SculptureS1.blend"))
    if render:
        bpy.ops.render.render(write_still=True)
    print(f"[S1 BLENDER] Review scene written by Blender {bpy.app.version_string}")
