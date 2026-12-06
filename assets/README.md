# Original Ashen Hollow graybox kit

Open `Ashen-Hollow-Modular-Kit.blend` in Blender. Six reusable modules: wall, doorway, floor, timber, awakening altar, mana shard. FBX files were exported individually at their grounded origins before arranging the preview scene. The manifest records actual mesh counts (188 triangles total) and dimensions.

Meshes intentionally use simple flat material slots without textures, rigs, animation or external dependencies. The .blend includes a review ground, labels, lights and camera; those review objects are not included in the individual exports. Adjacent cuboid pieces overlap at joints; production meshes can consolidate interior faces and add controlled bevels later. No subdivision modifiers or high-poly sculpting are used.

The scripted Roblox world uses primitive equivalents. None of these meshes has been uploaded/imported or assigned an asset ID. Verify import scale, up/forward axes, ground pivots, collision hulls, material slots, ownership and mobile budgets before substitution. In this source scene one Blender unit is an authoring grid unit; do not assume the Studio importer maps it to exactly one stud without measuring.
