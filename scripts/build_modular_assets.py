"""Original graybox kit authored locally in Blender. No uploads or paid assets."""
import bpy, math, json
from pathlib import Path
from mathutils import Vector

OUT=Path(__file__).resolve().parents[1]/'assets'
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
for d in list(bpy.data.materials): bpy.data.materials.remove(d)
def material(name,color):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF'); bs.inputs['Base Color'].default_value=(*color,1); bs.inputs['Roughness'].default_value=.85
    return m
stone=material('Ash slate',(.26,.29,.28))
wood=material('Weathered oak',(.20,.14,.095))
crystal=material('Verdant mana',(.18,.59,.36))
gold=material('Ancient bronze',(.47,.32,.12))
modules={}
def cube(name,pos,size,mat):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
    ob=bpy.context.object; ob.name=name; ob.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    ob.data.materials.append(mat)
    return ob
def build(name,parts):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in parts: ob.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.join()
    ob=bpy.context.object; ob.name=name
    # Each module is grounded and centered at its reusable snapping origin.
    bpy.context.scene.cursor.location=(0,0,0); bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    modules[name]=ob
    return ob
build('Wall_4x4',[cube('Slate infill',(0,0,2),(4,.4,4),stone),cube('Left post',(-1.8,-.05,2),(.35,.55,4.2),wood),cube('Right post',(1.8,-.05,2),(.35,.55,4.2),wood),cube('Top rail',(0,-.05,3.8),(4,.55,.35),wood)])
build('Doorway_4x4',[cube('Left pier',(-1.55,0,2),(.9,.6,4),stone),cube('Right pier',(1.55,0,2),(.9,.6,4),stone),cube('Lintel',(0,0,3.6),(4,.8,.8),wood)])
build('Floor_4x4',[cube('Floor',(0,0,.15),(4,4,.3),stone)])
build('Timber_4',[cube('Beam',(0,0,2),(.4,.4,4),wood)])
parts=[cube('Altar plinth',(0,0,.2),(3,2.4,.4),stone),cube('Altar base',(0,0,.8),(2.4,1.8,1),stone),cube('Offering slab',(0,0,1.45),(3,2.2,.3),stone)]
for x in [-1.05,1.05]: parts.append(cube('Bronze inlay',(x,0,1.62),(.12,1.7,.04),gold))
build('Awakening_Altar',parts)
bpy.ops.mesh.primitive_cone_add(vertices=6,radius1=.55,radius2=0,depth=1.8,location=(0,0,1.5))
tip=bpy.context.object; tip.data.materials.append(crystal)
bpy.ops.mesh.primitive_cone_add(vertices=6,radius1=0,radius2=.55,depth=1.2,location=(0,0,.6))
base=bpy.context.object; base.data.materials.append(crystal)
build('Mana_Shard',[tip,base])
manifest=[]
for name,ob in modules.items():
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active=ob
    bpy.ops.export_scene.fbx(filepath=str(OUT/(name+'.fbx')),use_selection=True,object_types={'MESH'},add_leaf_bones=False,axis_forward='-Z',axis_up='Y',bake_anim=False)
    manifest.append({'name':name,'triangles':sum(len(p.vertices)-2 for p in ob.data.polygons),'vertices':len(ob.data.vertices),'dimensions_blender_units':list(ob.dimensions),'pivot':'ground center','file':name+'.fbx'})
# Arrange the reusable source modules for review only. Per-module exports remain at origin.
for i,(name,ob) in enumerate(modules.items()): ob.location=((i%3)*6-6,(i//3)*6-3,0)
floor=cube('Preview ground',(0,0,-.2),(24,22,.2),material('Backdrop',(.10,.13,.14)))
for i,name in enumerate(modules):
    bpy.ops.object.text_add(location=((i%3)*6-8,(i//3)*6-5.3,.02))
    t=bpy.context.object; t.name='Preview label '+name; t.data.body=name.replace('_',' '); t.data.size=.38; t.data.materials.append(gold)
bpy.ops.object.camera_add(location=(16,-24,24)); camera=bpy.context.object
camera.rotation_euler=(Vector((0,0,1.5))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type='ORTHO'; camera.data.ortho_scale=24; bpy.context.scene.camera=camera
for location,energy,size in [((2,-6,15),2200,10),((-12,3,10),1600,9)]:
    bpy.ops.object.light_add(type='AREA',location=location); light=bpy.context.object; light.data.energy=energy; light.data.shape='DISK'; light.data.size=size
    light.rotation_euler=(Vector((0,0,0))-light.location).to_track_quat('-Z','Y').to_euler()
scene=bpy.context.scene; scene.render.engine='CYCLES'; scene.cycles.samples=24
scene.render.resolution_x=1400; scene.render.resolution_y=1000; scene.render.resolution_percentage=100
scene.world.color=(.25,.25,.25); scene.view_settings.view_transform='AgX'
scene.render.image_settings.file_format='PNG'; scene.render.filepath=str(OUT/'Modular-Kit-Preview.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Ashen-Hollow-Modular-Kit.blend'))
(OUT/'manifest.json').write_text(json.dumps({'authoring':'Original RiftHarvest graybox kit; generated in Blender 5.3','modules':manifest,'runtime_status':'Not uploaded/imported into Roblox. Runtime uses original primitive grayboxes. Verify scale and collisions in Studio before substitution.'},indent=2))
bpy.ops.render.render(write_still=True)
print('RIFTHARVEST_ASSET_KIT_COMPLETE',len(modules),sum(m['triangles'] for m in manifest))
