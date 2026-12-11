# RiftHarvest limestone workshop

The original side-by-side concept establishes the left-to-right order, plinth height, poses and overall proportions. The turnarounds guide the rear silhouette and depth. The supplemental left-facing profiles settle the shield and book sides where the first sheets repeated a profile. The generated references disagree in small details, so the exports use one fixed pose per statue.

| Statue | Geometry checked against the references |
| --- | --- |
| Angel | Bowed head, upright clasped hands, layered robe, and folded wings joining at the shoulder blades with feather relief on both faces |
| Knight | Sword on the figure's right, shield on the left, offset planted feet, visor, star relief, and full rear cape |
| Mage | Deep hood, beard, staff on the figure's right, open book on the left, diagonal robe folds and a stone stem that supports the staff orb |

The lineup image depicts the meshes from a near-front camera at 15° azimuth and 3° elevation. These are estimated from the concept. The angle grid orders the figures as angel, knight and mage down the rows. Columns show front, one profile, rear and the opposite profile. Both images render the authored mesh geometry. These statues remain a first modeling pass. Stone texture, fine hand anatomy, chainmail, and garment edges are less detailed than in the concept.

## Authoring and validation

- The build read the CC0 MPFB2 MakeHuman base mesh and four local morph targets at revision **3dd4b202ab5c2f1ac47e391d89302e0258ca3803**. It applied the target displacements offline. The Blender extension and MakeHuman application were not executed.
- The build executed **geometry3luau a93cef1feb5bc66f40625c13647b653a70f5949e** through the local Luau CLI. It used MeshArrays, MeshAutoRepair, Reducer and DMesh3 validation on both extracted heads. Each repaired head was reduced to **1,302 vertices and 2,600 triangles** and passed closed-mesh validation.
- The existing RiftHarvest mesh helpers built the clothing, feather groups, armor and ceremonial props. Roblox export validates closed shells, triangle winding, finite coordinates and the packed mesh precision. Joins between deliberately overlapping shells stay editable.
- The local Roblox place reuses the existing workshop renderer, with narrower collision proxies configured for these plinths. It has no mapping to accepted world assets. Roblox Studio multiplayer, appearance, collision and simultaneous EditableMesh capacity still need an in-engine review.

## Open and rebuild

Open the standalone place in Studio and press **Play**. Expect three exhibits in the same order as the concept. Walk around the apron and check both sides of each statue. If the Studio client reaches the editable-mesh budget, the existing workshop displays one exhibit at a time through the Inspect prompt.

For Blender, extract the archive and keep the included MTL beside the three OBJ files. Import the files with **-Y Forward** and **Z Up**. The meshes use meters with their plinth bottom at zero. Each is centered at its own origin. To reproduce the lineup, place the angel at X = -1.65 m, knight at X = 0, and mage at X = +1.65 m.

Run these commands from the project root to rebuild the separate preview and comparison images. The MPFB2 and geometry3luau checkouts must be present under .tools/repositories.

> python scripts/build_limestone_workshop.py --render outputs/limestone-workshop  
> .\.tools\rojo.exe build limestone-workshop.project.json -o outputs/RiftHarvest-LimestoneWorkshop.rbxlx  
> python scripts/build_limestone_workshop.py --check --place outputs/RiftHarvest-LimestoneWorkshop.rbxlx

## Angel approval previews

The standalone face passed user review in Studio. The full-head preview reuses its brow, eye, nose, and lip targets with revised MPFB2 chin height and projection targets. Its 8,000-triangle anatomical mesh continues from the chin and jaw into the neck, with a level collar attachment. The head builder checks chin projection and the collar in addition to the packed mesh. The 13,440-triangle hair has a lower hairline, a recessed center part, and fuller waves. The 9,010-triangle crown follows the scalp and includes two temple rosettes. The assembled Angel_Head_and_Neck OBJ contains the head, hair, and wreath.

The standalone face and head previews share an anchored 64 × 64 stud floor, a neutral spawn, and four solid boundaries. Their Rojo builds passed checks for the embedded scripts, spawn support, and closed perimeter. Live Studio approval of the hair, crown, and revised room is pending.

Open the appropriate review place and press Play. Keys 1–3 select front, three-quarter, and profile views. The head review also has a rear view on key 4.

